/* TÜRK DAMASI KURALLARI (window.DamaKural) — ekran ve bilgisayar rakip aynı kuralı kullanır.
   Konum: {k: 64 karelik dizi, s: sıra}. Kare 0 sol üst, 63 sağ alt. w/W beyaz taş/dama (yukarı gider), b/B kırmızı taş/dama (aşağı gider).
   - Taş ileri ve yana bir kare gider; dama düz çizgide istediği kadar. Çapraz yok, taş geri gidemez.
   - Alma zorunlu; en çok taş alan yol seçilir. Alınan taş hemen kalkar. Aynı hamlede 180 derece dönülmez.
   - Taş son sıraya alarak varırsa taş olarak almaya devam eder, hamle bitince dama olur.
   - Hamlesi kalmayan kaybeder. Berabere: birer dama kalması, aynı konumun 3. kez gelmesi, 60 yarım hamle boyunca alma ve taş ilerletme olmaması. */
(function(){
const F=function(g){
'use strict';
const YON=[[-1,0],[0,1],[1,0],[0,-1]]; // yukarı, sağ, aşağı, sol
const renk=c=>c==='.'?-1:c==='w'||c==='W'?0:1,dama=c=>c==='W'||c==='B';
const bas=()=>({k:[...'........bbbbbbbbbbbbbbbb................wwwwwwwwwwwwwwww........'],s:0});
/* Bir taşın bütün alma yolları. yol: konduğu kareler, al: aldığı kareler */
function alma(k,q){const c=k[q],r=renk(c),D=dama(c),out=[];const t=k.slice();t[q]='.';
  (function git(y,x,geldi,yol,al){let vardi=false;
    for(let d=0;d<4;d++){if(geldi>=0&&d===(geldi+2)%4)continue;if(!D&&d===(r===0?2:0))continue;const[dy,dx]=YON[d];let a=y+dy,b=x+dx;
      if(D)while(a>=0&&b>=0&&a<8&&b<8&&t[a*8+b]==='.'){a+=dy;b+=dx}
      if(a<0||b<0||a>7||b>7)continue;const h=t[a*8+b];if(h==='.'||renk(h)===r)continue;let e=a+dy,f=b+dx;if(e<0||f<0||e>7||f>7||t[e*8+f]!=='.')continue;
      const v=a*8+b;t[v]='.';
      do{vardi=true;git(e,f,d,yol.concat(e*8+f),al.concat(v));e+=dy;f+=dx}while(D&&e>=0&&f>=0&&e<8&&f<8&&t[e*8+f]==='.');
      t[v]=h}
    if(!vardi&&al.length)out.push({a:q,yol,al})})(q>>3,q&7,-1,[],[]);
  return out}
function yasal(o){let en=0,al=[];const du=[],k=o.k;
  for(let q=0;q<64;q++){if(k[q]==='.'||renk(k[q])!==o.s)continue;for(const m of alma(k,q)){if(m.al.length>en){en=m.al.length;al=[]}if(m.al.length===en)al.push(m)}}
  if(en)return al;
  for(let q=0;q<64;q++){const c=k[q];if(c==='.'||renk(c)!==o.s)continue;const y=q>>3,x=q&7;
    for(let d=0;d<4;d++){if(!dama(c)&&d===(o.s===0?2:0))continue;const[dy,dx]=YON[d];let a=y+dy,b=x+dx;while(a>=0&&b>=0&&a<8&&b<8&&k[a*8+b]==='.'){du.push({a:q,yol:[a*8+b],al:[]});if(!dama(c))break;a+=dy;b+=dx}}}
  return du}
const son=m=>m.yol[m.yol.length-1];
function oyna(o,m){const k=o.k.slice(),v=son(m);let c=k[m.a];k[m.a]='.';for(const q of m.al)k[q]='.';if(c==='w'&&v<8)c='W';else if(c==='b'&&v>55)c='B';k[v]=c;return{k,s:1-o.s}}
const anahtar=o=>o.k.join('')+o.s;
/* gec: konumların listesi. null sürüyor; {k:0|1} kazanan, {k:-1,n} berabere */
function bitis(gec,sessiz){const o=gec[gec.length-1];if(!yasal(o).length)return{k:1-o.s,n:o.k.some(c=>renk(c)===o.s)?'kilit':'bitti'};const t=o.k.filter(c=>c!=='.');if(t.length===2&&t.every(dama)&&renk(t[0])!==renk(t[1]))return{k:-1,n:'dama'};
  const a=anahtar(o);if(gec.filter(p=>anahtar(p)===a).length>=3)return{k:-1,n:'tekrar'};if(sessiz>=60)return{k:-1,n:'sessiz'};return null}
/* Bilgisayar: alfa-beta, alma varken uzatır */
function puan(o){let p=0;for(let q=0;q<64;q++){const c=o.k[q];if(c==='.')continue;const y=q>>3,x=q&7;if(c==='w')p+=100+(6-y)*(6-y)*1.2+(x===0||x===7?3:0);else if(c==='b')p-=100+(y-1)*(y-1)*1.2+(x===0||x===7?3:0);else p+=c==='W'?460:-460}return o.s===0?p:-p}
function dusun(o,sev,sure){const L=yasal(o);if(L.length<2)return L[0]||null;const D=[2,4,9][sev],bit=Date.now()+(sure||700);let en=L[Math.floor(Math.random()*L.length)],kes=false;if(sev===0&&Math.random()<.22)return en;
  const ara=(p,d,a,b,u)=>{if(kes||(Date.now()>bit&&(kes=true)))return 0;const l=yasal(p);if(!l.length)return-90000+u;const al=l[0].al.length>0;if(d<=0&&(!al||u>18))return puan(p);if(!al)l.sort((x,y)=>(son(y)>>3)*(p.s?1:-1)-(son(x)>>3)*(p.s?1:-1));
    for(const m of l){const v=-ara(oyna(p,m),d-1,-b,-a,u+1);if(kes)return 0;if(v>a)a=v;if(a>=b)break}return a};
  let sira=L.map(m=>({m,v:0}));for(let d=1;d<=D;d++){let a=-1e6;const yeni=[];for(const x of sira){const v=-ara(oyna(o,x.m),d-1,-1e6,-(a-(sev===2?3:16)),1);if(kes)break;const w=v+(sev===2?Math.random()*2:Math.random()*14);yeni.push({m:x.m,v:w});if(v>a)a=v}if(kes)break;yeni.sort((x,y)=>y.v-x.v);sira=yeni;en=sira[0].m}
  return en}
g.DamaKural={bas,yasal,oyna,bitis,dusun,renk,dama,son,anahtar,alma};
};
const W=typeof window!=='undefined'?window:globalThis;F(W);
W.DamaKural.kaynak=F.toString(); // bilgisayar rakip Worker'da düşünür (ikili.js)
if(typeof module!=='undefined')module.exports=W.DamaKural;
})();
