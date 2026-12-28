/* 29.12.2026 · OKEY TAŞ HESABI (window.OKK; test: module.exports). sql/zz_20261229_okey.sql içindeki ok_yuz, ok_seri, ok_grup, ok_per, ok_cift, ok_yer ile AYNI kural.
   Karar sunucunundur; burası dizme yardımı, sayı göstergesi ve uyarılar içindir.
   Taş: 0-103 = kopya*52 + renk*13 + (sayı-1); 104, 105 sahte okey. Yüz: 0-51, okey -1. Renk: 0 kırmızı, 1 sarı, 2 mavi, 3 siyah. */
(function(){
'use strict';
const yuz=(t,f)=>t>=104?f:t%52===f?-1:t%52,sayi=y=>y%13+1,renk=y=>Math.floor(y/13),deger=l=>l.reduce((a,y)=>a+sayi(y),0);
function seri(x,f){const n=x.length;if(n<3||n>13)return null;const y=x.map(t=>yuz(t,f)),i=y.findIndex(v=>v>=0);if(i<0)return null;const c=renk(y[i]),s=sayi(y[i]);
  for(const b of s===1?[1-i,14-i]:[s-i]){if(b<1||b+n-1>14)continue;const r=x.map((_,k)=>c*13+(b+k-1)%13);if(y.every((v,k)=>v===-1||v===r[k]))return r}return null}
function grup(x,f){const n=x.length;if(n<3||n>4)return null;const y=x.map(t=>yuz(t,f)),d=[];let s=null;for(const v of y)if(v>=0){if(s===null)s=v%13;else if(s!==v%13)return null;if(d.includes(renk(v)))return null;d.push(renk(v))}
  if(s===null)return null;return y.map(v=>{if(v>=0)return v;const c=[0,1,2,3].find(g=>!d.includes(g));d.push(c);return c*13+s})}
function per(x,f){const a=seri(x,f),b=grup(x,f);if(!a&&!b)return null;return!b||a&&deger(a)>=deger(b)?{t:'s',x,y:a}:{t:'g',x,y:b}}
function cift(x,f){if(x.length!==2)return null;const a=yuz(x[0],f),b=yuz(x[1],f);if(a>=0&&b>=0&&a!==b)return null;const v=a>=0?a:b>=0?b:f;return{t:'c',x,y:[v,v]}}
/* Taş masadaki pere nereden girer: 0 başa, 1 sona, 2 okeyin yerine */
function yer(m,t,f){const r=[];if(m.t==='c')return r;const v=yuz(t,f),n=m.x.length,y=m.y;
  if(m.t==='s'){const c=renk(y[0]),b=sayi(y[0]),e=b+n-1;if(n<13){if(b>1&&(v===-1||v===y[0]-1))r.push(0);if(e<14&&(v===-1||v===c*13+e%13))r.push(1)}if(v>=0&&m.x.some((q,k)=>yuz(q,f)===-1&&y[k]===v))r.push(2);return r}
  const d=y.filter((_,k)=>yuz(m.x[k],f)>=0).map(renk);if(v===-1)return n<4?[1]:[];if(v%13!==y[0]%13||d.includes(renk(v)))return r;if(n<4)r.push(1);if(d.length<n)r.push(2);return r}
const islek=(masa,t,f)=>yuz(t,f)>=0&&masa.some(m=>yer(m,t,f).some(q=>q<2));
/* En iyi per dizilişi. mod 'n' en çok taş, 'v' en büyük sayı. Kesin sonuç: aday setler yüz sayılarıyla paketlenir (sınır 60.000 adım). */
function coz(el,f,mod){const q=Array.from({length:52},()=>[]),jk=[];for(const t of el){const v=yuz(t,f);v<0?jk.push(t):q[v].push(t)}const J=jk.length,A=[],var_=new Set();
  const ekle=(l,j)=>{const an=l.join(',');if(var_.has(an))return;var_.add(an);const g=l.length,vv=l._v;A.push({l:l.slice(),j,n:g,p:mod==='n'?g*100-j*40:vv*100-j})};
  for(let c=0;c<4;c++)for(let s=1;s<=12;s++){(function git(k,l,j,vv){const n=k-s;if(n>=3){l._v=vv;ekle(l,j)}if(n===5||k>14||k===14&&s===1)return;const y=c*13+(k-1)%13;if(q[y].length)git(k+1,[...l,y],j,vv+sayi(y));if(j<J)git(k+1,[...l,-1],j+1,vv+sayi(y))})(s,[],0,0)}
  for(let s=0;s<13;s++){const R=[0,1,2,3].filter(c=>q[c*13+s].length);for(let b=1;b<1<<R.length;b++){const l=R.filter((_,i)=>b>>i&1).map(c=>c*13+s);for(let j=0;j<=J;j++){const g=l.length+j;if(g<3||g>4)continue;const z=[...l,...Array(j).fill(-1)];z._v=g*(s+1);ekle(z,j)}}}
  A.sort((a,b)=>b.p-a.p||a.n-b.n);const say=q.map(x=>x.length);let kalJ=J,en=0,enS=[],ad=0;const sec=[];
  (function ara(k,p,kalan){if(p>en){en=p;enS=sec.slice()}for(;k<A.length;k++){if(++ad>60000||p+Math.floor(kalan/3)*A[k].p<=en)return;const a=A[k];if(a.j>kalJ||a.n>kalan)continue;let ol=true;const al=[];for(const y of a.l)if(y>=0){if(say[y]<1){ol=false;break}say[y]--;al.push(y)}
    if(ol){kalJ-=a.j;sec.push(a);ara(k,p+a.p,kalan-a.n);sec.pop();kalJ+=a.j}for(const y of al)say[y]++}})(0,0,el.length);
  const kop=q.map(x=>[...x]),kj=[...jk],g=enS.map(a=>a.l.map(y=>y<0?kj.pop():kop[y].pop())),ku=new Set(g.flat());return{g,n:ku.size,v:g.reduce((a,x)=>a+deger(per(x,f).y),0),kalan:el.filter(t=>!ku.has(t))}}
function ciftler(el,f){const m=new Map(),jk=[];for(const t of el){const v=yuz(t,f);v<0?jk.push(t):m.has(v)?m.get(v).push(t):m.set(v,[t])}const g=[],tk=[];for(const l of m.values()){for(let i=0;i+1<l.length;i+=2)g.push([l[i],l[i+1]]);if(l.length%2)tk.push(l[l.length-1])}
  tk.sort((a,b)=>sayi(yuz(b,f))-sayi(yuz(a,f)));while(jk.length&&tk.length)g.push([tk.shift(),jk.pop()]);if(jk.length===2)g.push([jk.pop(),jk.pop()]);const ku=new Set(g.flat());return{g,n:g.length,kalan:el.filter(t=>!ku.has(t))}}
/* Yan yana dizilmiş taşlardan (null = boşluk) perleri okur: {g:[[…]], v:sayı, n:taş} */
function oku(sira,f,cf){const son={g:[],v:0,n:0};let i=0;while(i<sira.length){while(i<sira.length&&sira[i]==null)i++;let j=i;while(j<sira.length&&sira[j]!=null)j++;const p=sira.slice(i,j),N=p.length,B=[{v:0,n:0,g:[]}];
    for(let e=1;e<=N;e++){let b=B[e-1];for(let s=cf?e-2:Math.max(0,e-13);s>=0&&s<=e-(cf?2:3);s++){const x=p.slice(s,e),r=cf?cift(x,f):per(x,f)||per([...x].reverse(),f);if(!r)continue;const v=cf?1:deger(r.y),o=B[s];if(o.v+v>b.v||o.v+v===b.v&&o.n+x.length>b.n)b={v:o.v+v,n:o.n+x.length,g:[...o.g,r.x]}}B[e]=b}
    const b=B[N];son.g.push(...b.g);son.v+=b.v;son.n+=b.n;i=j}return son}
/* Düz okey: 15 taşla bitiyor mu? {t, g, cift} | null. ter: atılmak istenen taş (varsa yalnız o denenir) */
function biter(el,f,ter){if(el.length!==15)return null;const d=ter!=null?[ter]:[...el].sort((a,b)=>(yuz(b,f)<0)-(yuz(a,f)<0)),gor=new Set();for(const t of d){const y=yuz(t,f);if(gor.has(y))continue;gor.add(y);const k=el.filter(x=>x!==t),c=ciftler(k,f);if(c.n===7)return{t,g:c.g,cift:true};const z=coz(k,f,'n');if(z.n===14)return{t,g:z.g,cift:false}}return null}
const OKK={yuz,sayi,renk,deger,seri,grup,per,cift,yer,islek,coz,ciftler,oku,biter};
if(typeof module!=='undefined'&&module.exports)module.exports=OKK;if(typeof window!=='undefined')window.OKK=OKK;
})();
