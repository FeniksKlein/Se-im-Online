/* AMİRAL BATTI KURALLARI (window.AmiralKural): 8x8 deniz, 5 gemi (4, 3, 3, 2, 2). Gemiler birbirine köşeden bile değmez.
   Vuran bir daha atar. Batan geminin çevresi kendiliğinden "boş" işaretlenir. */
(function(g){
'use strict';
const N=8,FILO=[{t:'4',n:4,ad:'Zırhlı'},{t:'3',n:3,ad:'Kruvazör'},{t:'d',n:3,ad:'Denizaltı'},{t:'2',n:2,ad:'Hücumbot'},{t:'2',n:2,ad:'Hücumbot'}];
const kareler=(i,q,dik)=>{const n=FILO[i].n,y=q>>3,x=q&7;if(dik?y+n>N:x+n>N)return null;return Array.from({length:n},(_,j)=>dik?q+j*N:q+j)};
const cevre=l=>{const s=new Set();for(const q of l)for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){const y=(q>>3)+a,x=(q&7)+b;if(y>=0&&x>=0&&y<N&&x<N)s.add(y*N+x)}return s};
/* gemiler: [{i,q,dik}] · uyar mı? (haric: kendisi) */
function uyar(gm,i,q,dik){const k=kareler(i,q,dik);if(!k)return false;const c=cevre(k);return!gm.some(o=>o.i!==i&&kareler(o.i,o.q,o.dik).some(z=>c.has(z)))}
function karistir(rnd=Math.random){for(;;){const gm=[];let ok=true;for(let i=0;i<FILO.length&&ok;i++){ok=false;for(let d=0;d<120;d++){const q=Math.floor(rnd()*64),dik=rnd()<.5;if(uyar(gm,i,q,dik)){gm.push({i,q,dik});ok=true;break}}}if(ok)return gm}}
const gecerli=gm=>gm.length===FILO.length&&new Set(gm.map(o=>o.i)).size===FILO.length&&gm.every(o=>FILO[o.i]&&kareler(o.i,o.q,o.dik))&&gm.every(o=>uyar(gm,o.i,o.q,o.dik));
/* iz: 64 kare; 0 bilinmiyor, 1 karavana, 2 isabet, 3 batan gemi, 4 kendiliğinden boş */
const yeniIz=()=>Array(64).fill(0);
function atis(gm,iz,q){if(iz[q])return null;const o=gm.find(z=>kareler(z.i,z.q,z.dik).includes(q));if(!o){iz[q]=1;return{s:'bos'}}iz[q]=2;const k=kareler(o.i,o.q,o.dik);if(k.some(z=>iz[z]!==2))return{s:'isabet'};for(const z of cevre(k))if(!iz[z])iz[z]=4;for(const z of k)iz[z]=3;return{s:'batti',g:o,bit:gm.every(z=>iz[z.q]===3)}}
/* Bilgisayar: yalnız kendi izine bakar (gizli gemileri görmez). Kalan gemilerin sığabileceği yerleri sayar. */
function nisan(iz,batan,zor=1,rnd=Math.random){const kal=FILO.map((_,i)=>i).filter(i=>!batan.includes(i)),p=Array(64).fill(0),is=[];for(let q=0;q<64;q++)if(iz[q]===2)is.push(q);
  for(const i of kal)for(let q=0;q<64;q++)for(const dik of[false,true]){const k=kareler(i,q,dik);if(!k||k.some(z=>iz[z]===1||iz[z]>2))continue;const v=k.filter(z=>iz[z]===2).length;if(is.length&&v<is.length)continue;for(const z of k)if(!iz[z])p[z]+=is.length?1+v*20:1}
  let l=[];const en=Math.max(...p);if(en<=0)l=p.map((_,q)=>q).filter(q=>!iz[q]);else{const es=is.length?en:en*(1-.45*(1-zor)-.08);l=p.map((_,q)=>q).filter(q=>p[q]>=es&&p[q]>0&&!iz[q])}return l[Math.floor(rnd()*l.length)]}
g.AmiralKural={N,FILO,kareler,cevre,uyar,karistir,gecerli,yeniIz,atis,nisan};
if(typeof module!=='undefined')module.exports=g.AmiralKural;
})(typeof window!=='undefined'?window:globalThis);
