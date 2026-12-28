/* 28.12.2026 · SATRANÇ MOTORU (window.SatrancMotor): kurallar, yazım ve bilgisayar rakip. Ekrandan bağımsızdır; kendi kaynağıyla ayrı iş parçacığında (Worker) da çalışır.
   Konum k: 64 harf ('.' boş, büyük = beyaz, küçük = siyah), 0 = a8 … 63 = h1. s: sıra 0 beyaz / 1 siyah. r: rok hakları 'KQkq' parçası. g: geçerken alma karesi (-1 yok).
   Sunucuda aynı kural SQL ile (oyun.str_*) yazılıdır; test/satranc_sunucu.js ikisini binlerce konumda karşılaştırır. Kural değişirse ikisi birlikte değişmeli. */
(function(kok){
'use strict';
function kur(){
const BAS='rnbqkbnrpppppppp................................PPPPPPPPRNBQKBNR';
const AT=[[-2,-1],[-2,1],[-1,-2],[-1,2],[1,-2],[1,2],[2,-1],[2,1]],SAH=[[-1,-1],[-1,0],[-1,1],[0,-1],[0,1],[1,-1],[1,0],[1,1]],CAP=[[-1,-1],[-1,1],[1,-1],[1,1]],DUZ=[[-1,0],[1,0],[0,-1],[0,1]];
/* iç gösterim: t[64] = 0 boş, 1..6 beyaz P N B R Q K, 9..14 siyah (|8) */
const HARF='.PNBRQK..pnbrqk',KOD={};for(let i=0;i<15;i++)if(HARF[i]!=='.')KOD[HARF[i]]=i;
const NA=[],SA=[],ISIN=[],PA=[[],[]];
for(let q=0;q<64;q++){const y=q>>3,x=q&7,ic=(a,b)=>a>=0&&a<8&&b>=0&&b<8;NA[q]=AT.filter(d=>ic(y+d[0],x+d[1])).map(d=>(y+d[0])*8+x+d[1]);SA[q]=SAH.filter(d=>ic(y+d[0],x+d[1])).map(d=>(y+d[0])*8+x+d[1]);
  ISIN[q]=[...CAP,...DUZ].map(d=>{const l=[];let a=y+d[0],b=x+d[1];while(ic(a,b)){l.push(a*8+b);a+=d[0];b+=d[1]}return l});
  /* PA[renk][q]: q karesini tehdit edebilecek o renkten piyonların kareleri */
  PA[0][q]=[[y+1,x-1],[y+1,x+1]].filter(d=>ic(...d)).map(d=>d[0]*8+d[1]);PA[1][q]=[[y-1,x-1],[y-1,x+1]].filter(d=>ic(...d)).map(d=>d[0]*8+d[1])}
const oku=o=>({t:Uint8Array.from(o.k,c=>KOD[c]||0),s:o.s,r:(o.r.includes('K')?1:0)|(o.r.includes('Q')?2:0)|(o.r.includes('k')?4:0)|(o.r.includes('q')?8:0),g:o.g});
const yaz=p=>({k:Array.from(p.t,c=>HARF[c]).join(''),s:p.s,r:(p.r&1?'K':'')+(p.r&2?'Q':'')+(p.r&4?'k':'')+(p.r&8?'q':''),g:p.g});
function tehdit(t,q,s){const R=s?8:0;let i,l,c;
  l=PA[s][q];for(i=0;i<l.length;i++)if(t[l[i]]===(1|R))return true;l=NA[q];for(i=0;i<l.length;i++)if(t[l[i]]===(2|R))return true;l=SA[q];for(i=0;i<l.length;i++)if(t[l[i]]===(6|R))return true;
  for(let d=0;d<8;d++){l=ISIN[q][d];for(i=0;i<l.length;i++){c=t[l[i]];if(c){if(c===(5|R)||c===((d<4?3:4)|R))return true;break}}}return false}
const sahYer=(t,s)=>t.indexOf(6|(s?8:0));
const sahMi=p=>tehdit(p.t,sahYer(p.t,p.s),1-p.s);
const ROKB=new Uint8Array(64).fill(15);ROKB[63]=14;ROKB[56]=13;ROKB[60]=12;ROKB[7]=11;ROKB[0]=7;ROKB[4]=3;
/* hamle: a | b<<6 | terfi<<12 (2 at 3 fil 4 kale 5 vezir). Sahte hamleler: şahı açıkta bırakan elenmemiştir. yal: yalnız alış ve terfi */
function sahte(p,yal){const t=p.t,s=p.s,R=s?8:0,L=[];
  for(let a=0;a<64;a++){const c=t[a];if(!c||(c&8)!==R)continue;const u=c&7,y=a>>3,x=a&7;let i,b,l;
    if(u===1){const i_=s?8:-8,son=s?6:1,ilk=s?1:6;b=a+i_;const T=b=>{if(y===son)L.push(a|b<<6|5<<12,a|b<<6|2<<12,a|b<<6|4<<12,a|b<<6|3<<12);else L.push(a|b<<6)};
      if(!t[b]){if(!yal||y===son)T(b);if(y===ilk&&!t[b+i_]&&!yal)L.push(a|(b+i_)<<6)}
      if(x>0&&(t[b-1]&&(t[b-1]&8)!==R||b-1===p.g))T(b-1);if(x<7&&(t[b+1]&&(t[b+1]&8)!==R||b+1===p.g))T(b+1);continue}
    if(u===2||u===6){l=(u===2?NA:SA)[a];for(i=0;i<l.length;i++){b=l[i];if(t[b]?(t[b]&8)!==R:!yal)L.push(a|b<<6)}
      if(u===6&&!yal){const k=s?p.r>>2:p.r,e=s?4:60;if(a===e){if(k&1&&!t[e+1]&&!t[e+2]&&!tehdit(t,e,1-s)&&!tehdit(t,e+1,1-s))L.push(a|(e+2)<<6);if(k&2&&!t[e-1]&&!t[e-2]&&!t[e-3]&&!tehdit(t,e,1-s)&&!tehdit(t,e-1,1-s))L.push(a|(e-2)<<6)}}continue}
    for(let d=u===4?4:0,D=u===3?4:8;d<D;d++){l=ISIN[a][d];for(i=0;i<l.length;i++){b=l[i];if(t[b]){if((t[b]&8)!==R)L.push(a|b<<6);break}if(!yal)L.push(a|b<<6)}}}
  return L}
/* Hamleyi yapar, geri alma kaydı döndürür */
function yap(p,h){const t=p.t,a=h&63,b=h>>6&63,z=h>>12,c=t[a],s=p.s,o={h,al:t[b],r:p.r,g:p.g,gc:-1};
  t[b]=z?z|(c&8):c;t[a]=0;if((c&7)===1&&b===p.g){o.gc=s?b-8:b+8;o.al=t[o.gc];t[o.gc]=0}
  if((c&7)===6&&(b-a===2||a-b===2)){if(b>a){t[b-1]=t[b+1];t[b+1]=0}else{t[b+1]=t[b-2];t[b-2]=0}}
  p.r&=ROKB[a]&ROKB[b];p.g=-1;
  /* geçerken alma karesi yalnız rakip piyon gerçekten yanındaysa yazılır (tekrar sayımı doğru olsun) */
  if((c&7)===1&&(b-a===16||a-b===16)){const m=(a+b)>>1,l=PA[1-s][m];for(let i=0;i<l.length;i++)if(t[l[i]]===(1|(s?0:8)))p.g=m}
  p.s=1-s;return o}
function geri(p,o){const t=p.t,h=o.h,a=h&63,b=h>>6&63;p.s=1-p.s;let c=t[b];if(h>>12)c=1|(c&8);t[a]=c;if(o.gc>=0){t[b]=0;t[o.gc]=o.al}else t[b]=o.al;
  if((c&7)===6&&(b-a===2||a-b===2)){if(b>a){t[b+1]=t[b-1];t[b-1]=0}else{t[b-2]=t[b+1];t[b+1]=0}}p.r=o.r;p.g=o.g}
function yasalP(p){const L=sahte(p),s=p.s;return L.filter(h=>{const o=yap(p,h),v=!tehdit(p.t,sahYer(p.t,s),1-s);geri(p,o);return v})}
/* ---- dış yüz: {a,b,z} hamleler ---- */
const TER='..nbrq',ac=h=>({a:h&63,b:h>>6&63,z:h>>12?TER[h>>12]:''}),kap=m=>m.a|m.b<<6|(m.z?TER.indexOf(m.z):0)<<12;
const yasal=o=>yasalP(oku(o)).map(ac);
function oyna(o,m){const p=oku(o);yap(p,kap(m));return yaz(p)}
const sah=o=>sahMi(oku(o)),sahKare=(o,s)=>sahYer(oku(o).t,s);
/* iki tarafın da mat edecek taşı yoksa: yalnız şah, şah+at, şah+fil, aynı renk filler */
function yetersiz(k){const l=k.replace(/[.kK]/g,'');if(!l)return true;if(l.length===1)return/[nNbB]/.test(l);if(/^[bB]+$/.test(l)){let r=-1;for(let i=0;i<64;i++)if(k[i]==='b'||k[i]==='B'){const q=(i+(i>>3))&1;if(r<0)r=q;else if(r!==q)return false}return true}return false}
const an=o=>o.k+o.s+o.r+o.g;
/* durum: '' sürüyor | mat | pat | yetersiz */
const durum=o=>{const p=oku(o);if(!yasalP(p).length)return sahMi(p)?'mat':'pat';return yetersiz(o.k)?'yetersiz':''};
const AD={p:'',n:'A',b:'F',r:'K',q:'V',k:'Ş'},kare=q=>'abcdefgh'[q&7]+(8-(q>>3));
/* Türkçe kısa yazım: Af3, exd5, O-O, e8=V, + şah, # mat */
function yazim(o,m){const p=oku(o),c=o.k[m.a],u=c.toLowerCase(),al=o.k[m.b]!=='.'||(u==='p'&&m.b===o.g);let y;
  if(u==='k'&&Math.abs(m.a-m.b)===2)y=m.b>m.a?'O-O':'O-O-O';
  else{let ek='';if(u==='p')ek=al?kare(m.a)[0]:'';else{const d=yasalP(p).map(ac).filter(x=>x.b===m.b&&x.a!==m.a&&o.k[x.a]===c);if(d.length)ek=!d.some(x=>(x.a&7)===(m.a&7))?kare(m.a)[0]:!d.some(x=>x.a>>3===m.a>>3)?kare(m.a)[1]:kare(m.a)}
    y=AD[u]+ek+(al?'x':'')+kare(m.b)+(m.z?'='+AD[m.z]:'')}
  const n=oyna(o,m),q=oku(n);if(sahMi(q))y+=yasalP(q).length?'+':'#';return y}
function say(o,d){const p=oku(o);const f=d=>{const L=yasalP(p);if(d===1)return L.length;let n=0;for(const h of L){const o=yap(p,h);n+=f(d-1);geri(p,o)}return n};return d?f(d):1}

/* ---- Bilgisayar rakip ---- */
const DEG=[0,100,320,335,500,950,0];
const YER=[null,
 [0,0,0,0,0,0,0,0,50,50,50,50,50,50,50,50,14,14,22,32,32,22,14,14,6,6,12,27,27,12,6,6,0,0,2,23,23,-4,0,0,4,-4,-8,2,2,-10,-4,4,4,8,8,-20,-20,10,10,5,0,0,0,0,0,0,0,0],
 [-50,-40,-30,-30,-30,-30,-40,-50,-40,-20,0,0,0,0,-20,-40,-30,0,12,16,16,12,0,-30,-30,5,16,22,22,16,5,-30,-30,0,15,20,20,15,0,-30,-30,5,12,14,14,12,5,-30,-40,-20,0,5,5,0,-20,-40,-50,-38,-30,-30,-30,-30,-38,-50],
 [-20,-10,-10,-10,-10,-10,-10,-20,-10,0,0,0,0,0,0,-10,-10,0,5,10,10,5,0,-10,-10,6,6,12,12,6,6,-10,-10,0,13,12,12,13,0,-10,-10,10,10,8,8,10,10,-10,-10,10,0,4,4,0,10,-10,-20,-10,-14,-10,-10,-14,-10,-20],
 [0,0,0,4,4,0,0,0,8,14,14,14,14,14,14,8,-5,0,0,0,0,0,0,-5,-5,0,0,0,0,0,0,-5,-5,0,0,0,0,0,0,-5,-5,0,0,0,0,0,0,-5,-5,0,0,2,2,0,0,-5,-2,0,4,9,9,6,0,-2],
 [-20,-10,-10,-5,-5,-10,-10,-20,-10,0,0,0,0,0,0,-10,-10,0,5,5,5,5,0,-10,-5,0,5,6,6,5,0,-5,-3,0,5,6,6,5,0,-5,-10,4,5,3,3,5,0,-10,-10,0,4,2,2,0,0,-10,-20,-10,-10,0,-5,-10,-10,-20],
 [-30,-40,-40,-50,-50,-40,-40,-30,-30,-40,-40,-50,-50,-40,-40,-30,-30,-40,-40,-50,-50,-40,-40,-30,-30,-40,-40,-50,-50,-40,-40,-30,-20,-30,-30,-40,-40,-30,-30,-20,-10,-20,-20,-24,-24,-20,-20,-10,16,16,-6,-12,-12,-6,18,16,16,30,14,-6,0,4,32,18]];
const SAHSON=[-50,-40,-30,-20,-20,-30,-40,-50,-30,-20,-10,0,0,-10,-20,-30,-30,-10,20,30,30,20,-10,-30,-30,-10,30,40,40,30,-10,-30,-30,-10,30,40,40,30,-10,-30,-30,-10,20,30,30,20,-10,-30,-30,-30,0,0,0,0,-30,-30,-50,-30,-30,-30,-30,-30,-30,-50];
const GEC=[0,120,75,45,25,14,10,0];
function deger(p){const t=p.t;let v=0,mg=0,mw=0,mb=0,fw=0,fb=0,sw=0,sb=0;const pw=[0,0,0,0,0,0,0,0,0,0],pb=pw.slice(),en=[9,9,9,9,9,9,9,9,9,9],ek=[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1];
  for(let q=0;q<64;q++){const c=t[q];if(!c)continue;const u=c&7,x=(q&7)+1,y=q>>3;if(u===1){if(c&8){pb[x]++;if(y<en[x])en[x]=y}else{pw[x]++;if(y>ek[x])ek[x]=y}}else if(u!==6){if(c&8)mb+=DEG[u];else mw+=DEG[u]}}
  const son=mw+mb<2700;
  for(let q=0;q<64;q++){const c=t[q];if(!c)continue;const u=c&7,b=c&8,i=b?q^56:q,x=(q&7)+1,y=q>>3;let w=DEG[u]+(u===6&&son?SAHSON[i]:YER[u][i]);
    if(u===1){const ben=b?pb:pw,rk=b?pw:pb;if(ben[x]>1)w-=12;if(!ben[x-1]&&!ben[x+1])w-=13;
      /* geçer piyon */ let gc=true;for(let z=x-1;z<=x+1;z++)if(b?ek[z]>y:en[z]<y&&rk[z])gc=false;if(gc)w+=GEC[b?7-y:y]*(son?1.3:.7)}
    else if(u===3){if(b)fb++;else fw++}
    else if(u===4){const ben=b?pb:pw,rk=b?pw:pb;if(!ben[x])w+=rk[x]?10:20}
    if(u===3||u===4||u===5){let n=0;const D=u===4?4:0,E=u===3?4:8;for(let d=D;d<E;d++){const l=ISIN[q][d];for(let k=0;k<l.length;k++){n++;if(t[l[k]])break}}w+=n*(u===5?1:u===4?2:3)}
    if(u===6&&!son){const ben=b?pb:pw;for(let z=Math.max(1,x-1);z<=Math.min(8,x+1);z++)if(!ben[z])w-=14}
    v+=b?-w:w}
  if(fw>1)v+=32;if(fb>1)v-=32;
  if(son&&Math.abs(v)>300){ /* oyun sonu: güçsüz şahı kenara sür, şahları yaklaştır */const g=v>0?1:0,z=sahYer(t,g),k=sahYer(t,1-g),y=z>>3,x=z&7,m=Math.max(3-y,y-4)+Math.max(3-x,x-4),u=Math.abs(y-(k>>3))+Math.abs(x-(k&7));const e=m*9+(14-u)*5;v+=v>0?e:-e}
  return Math.round(p.s?-v:v)+8}
const SON=30000;let DUR,DUG,TT,KILL,GEC2,YOL;
const imza=p=>String.fromCharCode.apply(null,p.t)+p.s+','+p.r+','+p.g;
function sirala(p,L,tt,ply){const t=p.t,K=KILL[ply]||[];const w=L.map(h=>{if(h===tt)return 1e9;const a=t[h&63]&7,b=t[h>>6&63]&7;if(b)return 1e6+DEG[b]*10-DEG[a];if(h>>12===5)return 9e5;if(h===K[0])return 8e5;if(h===K[1])return 7e5;return GEC2[h&4095]});
  return L.map((h,i)=>[h,w[i]]).sort((a,b)=>b[1]-a[1]).map(x=>x[0])}
const saat=()=>{if((++DUG&511)===0&&Date.now()>DUR)throw 0};
function sakin(p,a,b,ply){saat();const v=deger(p);if(v>=b)return b;if(v>a)a=v;const s=p.s;
  for(const h of sirala(p,sahte(p,true),0,ply)){if(!(h>>12)&&v+DEG[p.t[h>>6&63]&7]+180<a&&(p.t[h>>6&63]&7))continue;const o=yap(p,h);if(tehdit(p.t,sahYer(p.t,s),1-s)){geri(p,o);continue}let w;try{w=-sakin(p,-b,-a,ply+1)}finally{geri(p,o)}if(w>=b)return b;if(w>a)a=w}
  return a}
function ara(p,d,a,b,ply,nul){saat();const im=imza(p);if(ply&&YOL.has(im))return 0;const s=p.s,sh=tehdit(p.t,sahYer(p.t,s),1-s);if(sh&&ply<24)d++;if(d<=0)return sakin(p,a,b,ply);
  const e=TT.get(im);let tt=0;if(e){tt=e.h;if(ply&&e.d>=d){if(e.f===0)return e.v;if(e.f===1&&e.v>=b)return e.v;if(e.f===2&&e.v<=a)return e.v}}
  YOL.add(im);try{
  if(nul&&!sh&&d>2&&ply&&deger(p)>=b){let tas=0;for(let q=0;q<64;q++){const c=p.t[q];if(c&&(c&8)===(s?8:0)&&(c&7)>1&&(c&7)<6)tas++}if(tas>1){const g=p.g;p.s=1-s;p.g=-1;let v;try{v=-ara(p,d-3,-b,-b+1,ply+1,false)}finally{p.s=s;p.g=g}if(v>=b)return b}}
  let en=-1e9,eh=0,n=0,a0=a;
  for(const h of sirala(p,sahte(p),tt,ply)){const al=p.t[h>>6&63],o=yap(p,h);if(tehdit(p.t,sahYer(p.t,s),1-s)){geri(p,o);continue}n++;let v;
    try{if(n===1)v=-ara(p,d-1,-b,-a,ply+1,true);else{const k=d>2&&n>4&&!al&&!(h>>12)&&!sh?(n>12?2:1):0;v=-ara(p,d-1-k,-a-1,-a,ply+1,true);if(v>a&&(k||v<b))v=-ara(p,d-1,-b,-a,ply+1,true)}}finally{geri(p,o)}
    if(v>en){en=v;eh=h}if(v>a)a=v;if(a>=b){if(!al){const K=KILL[ply]||(KILL[ply]=[]);if(K[0]!==h){K[1]=K[0];K[0]=h}GEC2[h&4095]+=d*d}break}}
  if(!n)return sh?-SON+ply:0;if(TT.size>4e5)TT.clear();TT.set(im,{d,v:en,f:en>=b?1:en<=a0?2:0,h:eh});return en}finally{YOL.delete(im)}}
/* Açılış defteri: bilinen açılışların ilk hamleleri (Kalfa ve Usta buradan çeşitli oynar) */
let AC=null;function acilis(){if(AC)return AC;AC=new Map();const q=s=>(8-+s[1])*8+'abcdefgh'.indexOf(s[0]);
  for(const l of['e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1','e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3','e2e4 e7e5 g1f3 b8c6 d2d4 e5d4 f3d4 g8f6 b1c3','e2e4 e7e5 g1f3 g8f6 f3e5 d7d6 e5f3 f6e4','e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6','e2e4 c7c5 g1f3 b8c6 d2d4 c5d4 f3d4 g7g6','e2e4 e7e6 d2d4 d7d5 b1c3 g8f6','e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5','d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 f8e7','d2d4 d7d5 c2c4 c7c6 g1f3 g8f6 b1c3 e7e6','d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6','d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8','d2d4 g8f6 g1f3 d7d5 c1f4 e7e6 e2e3','d2d4 d7d5 c1f4 g8f6 e2e3 e7e6','c2c4 e7e5 b1c3 g8f6 g1f3 b8c6','g1f3 d7d5 g2g3 g8f6 f1g2 e7e6 e1g1']){
    let o={k:BAS,s:0,r:'KQkq',g:-1};for(const h of l.split(' ')){const m={a:q(h),b:q(h.slice(2)),z:''},i=an(o),c=AC.get(i)||[];if(!c.some(x=>x.a===m.a&&x.b===m.b))c.push(m);AC.set(i,c);o=oyna(o,m)}}
  return AC}
/* seviye 0 Çırak, 1 Kalfa, 2 Usta. gecmis: oynanmış konumların imzaları (an) — üstünken tekrar etmesin */
function sec(o,sv,ms,gecmis){const p=oku(o),L=yasalP(p);if(!L.length)return null;if(L.length===1)return{...ac(L[0]),d:0};
  if(sv){const c=acilis().get(an(o));if(c)return{...c[Math.floor(Math.random()*c.length)],d:0}}
  const AY=[{d:2,ms:300,ok:115,sap:.14},{d:3,ms:600,ok:34,sap:.03},{d:12,ms:ms||1100,ok:0,sap:0}][sv];
  TT=new Map();KILL=[];GEC2=new Float64Array(4096);YOL=new Set();DUG=0;DUR=Date.now()+AY.ms;const gec=new Set(gecmis||[]);
  if(AY.sap&&Math.random()<AY.sap){const h=L[Math.floor(Math.random()*L.length)];return{...ac(h),d:0}}
  let sira=sirala(p,L,0,0).map(h=>({h,v:0})),ed=0;
  try{for(let d=1;d<=AY.d;d++){const y=[];let a=-1e9;for(const x of sira){const o2=yap(p,x.h);let v;try{const tk=gec.has(an(yaz(p)));if(AY.ok)v=-ara(p,d-1,-1e9,1e9,1,true);else if(!y.length)v=-ara(p,d-1,-1e9,-a,1,true);else{v=-ara(p,d-1,-a-1,-a,1,true);if(v>a)v=-ara(p,d-1,-1e9,-a,1,true)}if(tk&&v>60)v-=Math.min(v-20,250)}finally{geri(p,o2)}
        y.push({h:x.h,v});if(v>a)a=v}
      y.sort((q,w)=>w.v-q.v);sira=y;ed=d;if(Math.abs(y[0].v)>SON-60)break}}catch(x){if(x!==0)throw x}
  if(AY.ok){for(const x of sira)x.v+=(Math.random()-.5)*2*AY.ok;sira.sort((q,w)=>w.v-q.v)}
  return{...ac(sira[0].h),v:sira[0].v,d:ed}}
return{BAS,ilk:()=>({k:BAS,s:0,r:'KQkq',g:-1}),yasal,oyna,sah,sahKare,durum,yetersiz,yazim,kare,an,say,sec}}
const M=kur();M.kaynak='('+kur+')()';
if(typeof module!=='undefined'&&module.exports)module.exports=M;else if(!kok.SatrancMotor)kok.SatrancMotor=M;
})(typeof window!=='undefined'?window:globalThis);
