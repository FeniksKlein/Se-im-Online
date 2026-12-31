/* =====================================================================
   28.12.2026 · KIRAATHANE: OYUNCULAR ARASI TAVLA (Ercan: "Paralı değil keyfi … Başla")
   - Toplum › Eğlence › Kıraathane. Sunucu: sql/zz_20261228_kiraathane.sql (kht_*). Ekran kendi gölge kökünde (shadow DOM)
     yaşar; oyunun stilleriyle karışmaz. window.KHT: ac, kapat, geri, varMi, ozet.
   - Zarı sunucu atar, hamleyi sunucu denetler, süreyi sunucu tutar. Buradaki Motor yalnız ışıklı taşları göstermek ve
     antrenman (bilgisayara karşı, tabloya yazılmaz) içindir. Kural değişirse SQL'deki tvl_* ile birlikte değişmeli:
     test/kiraathane_sunucu.js ikisini binlerce konumda karşılaştırır.
   - Kapalıyken (kht_ayar.acik=false) yalnız kht_deneme listesindekiler görür.
   - Masa sohbeti (31.12.2026): j.yazi yalnız iki oyuncuya gelir (sql/zz_20261229_masa_yazisma.sql, kht_masa_yaz). null ise (yönetim
     kapattıysa) düğme eski "Söz söyle" penceresini açar. Hazır söz hem sohbete yazılır hem kht_soz ile izleyicilere gider.
   - Canlı sinyal: 'yayin:kht:<masa>' ve 'yayin:kht:salon'. Bağlantı yoksa 3,5 sn'de bir sorar.
   ===================================================================== */
(function(){
'use strict';
if(window.KHT)return;
/* TAVLA MOTORU — kurallar ve bilgisayar rakip. Ekrandan bağımsızdır; sunucuya da aynen taşınabilir.
   Oyuncu 0 ve 1. "q" = oyuncunun kendi gözünden hane: 25 kırık taş, 24..1 haneler, 0 toplanmış. */
const Motor=(()=>{
  const ix=(o,q)=>o?24-q:q-1, isr=o=>o?-1:1;
  const yeni=()=>{const p=new Array(24).fill(0);
    for(const o of[0,1])for(const[q,n]of[[24,2],[13,5],[8,3],[6,5]])p[ix(o,q)]=isr(o)*n;
    return{p,bar:[0,0],off:[0,0]}};
  const kop=s=>({p:s.p.slice(),bar:s.bar.slice(),off:s.off.slice()});
  const say=(s,o,q)=>q===25?s.bar[o]:Math.max(0,s.p[ix(o,q)]*isr(o));   // o'nun q hanesindeki taşı
  const rakip=(s,o,q)=>Math.max(0,-s.p[ix(o,q)]*isr(o));                 // rakibin aynı hanedeki taşı
  const pip=(s,o)=>{let t=s.bar[o]*25;for(let q=1;q<25;q++)t+=q*say(s,o,q);return t};
  const evde=(s,o)=>{if(s.bar[o])return false;for(let q=7;q<25;q++)if(say(s,o,q))return false;return true};
  // Tek zarla yapılabilecek hamleler
  function tek(s,o,d){const r=[];
    if(s.bar[o]){const t=25-d;if(rakip(s,o,t)<2)r.push({f:25,t,d});return r}
    const ev=evde(s,o);let uz=0;if(ev)for(let q=6;q&&!uz;q--)if(say(s,o,q))uz=q;
    for(let f=24;f;f--){if(!say(s,o,f))continue;const t=f-d;
      if(t>0){if(rakip(s,o,t)<2)r.push({f,t,d})}
      else if(ev&&(t===0||f===uz))r.push({f,t:0,d})}
    return r}
  function oyna(s,o,m){const n=kop(s),i=isr(o);
    if(m.f===25)n.bar[o]--;else n.p[ix(o,m.f)]-=i;
    if(m.t===0)n.off[o]++;else{const k=ix(o,m.t);if(n.p[k]===-i){n.p[k]=0;n.bar[1-o]++}n.p[k]+=i}
    return n}
  const an=(s,o)=>s.p.join()+'|'+s.bar+'|'+s.off;
  const cik=(z,d)=>{const y=z.slice();y.splice(y.indexOf(d),1);return y};
  // Kalan zarlarla en çok kaç zar oynanabilir
  function derin(s,o,z,m=new Map()){if(!z.length)return 0;
    const k=z.length+':'+z[0]+':'+an(s,o);if(m.has(k))return m.get(k);let e=0;
    for(const d of new Set(z))for(const h of tek(s,o,d)){const v=1+derin(oyna(s,o,h),o,cik(z,d),m);if(v>e)e=v;if(e===z.length)break}
    m.set(k,e);return e}
  // Kurala uygun hamleler: iki zar da oynanabiliyorsa ikisi, yalnız biri oynanabiliyorsa büyüğü
  function yasal(s,o,z){const m=new Map(),D=derin(s,o,z,m);if(!D)return[];let r=[];
    for(const d of new Set(z))for(const h of tek(s,o,d))if(1+derin(oyna(s,o,h),o,cik(z,d),m)===D)r.push(h);
    if(D===1&&z.length===2&&z[0]!==z[1]){const b=Math.max(...z);if(r.some(h=>h.d===b))r=r.filter(h=>h.d===b)}
    return r}
  // Bütün tur sonuçları (tekrarsız)
  function turlar(s,o,z){const son=new Map(),gor=new Set();
    (function git(s,z,y){const k=z.join()+'|'+an(s,o);if(gor.has(k))return;gor.add(k);
      const L=yasal(s,o,z);if(!L.length){const a=an(s,o);if(!son.has(a))son.set(a,{s,y});return}
      for(const h of L)git(oyna(s,o,h),cik(z,h.d),y.concat(h))})(s,z,[]);
    return[...son.values()]}
  const zarlar=(a,b)=>a===b?[a,a,a,a]:[a,b];
  // ---- Değerlendirme ----
  function vurulma(s,o){ // rakibin, o'nun açık taşlarından birini vurma olasılığı ve beklenen kayıp
    const r=1-o,acik=[];for(let q=1;q<25;q++)if(say(s,o,q)===1)acik.push(q);if(!acik.length)return[0,0];
    const kay=[];if(s.bar[r])kay.push(25);for(let q=24;q;q--)if(say(s,r,q))kay.push(q);
    let n=0,kyp=0;
    for(let a=1;a<7;a++)for(let b=a;b<7;b++){const w=a===b?1:2;let en=0;
      for(const q of acik){const h=25-q;let v=false;
        for(const f of kay){const u=f-h;if(u<=0)continue;if(s.bar[r]&&f!==25&&s.bar[r]>1)continue;
          const bos=x=>x>0&&say(s,o,25-x)<2;
          if(a===b){for(let k=1;k<5&&!v;k++){if(!bos(f-a*k))break;if(a*k===u)v=true}}
          else if(u===a||u===b){v=!s.bar[r]||f===25||bos(25-(u===a?b:a))}
          else if(u===a+b&&(bos(f-a)||bos(f-b)))v=true;
          if(v)break}
        if(v)en=Math.max(en,25-q)}
      if(en){n+=w;kyp+=w*en}}
    return[n/36,kyp/36]}
  function deger(s,o){const r=1-o;
    if(s.off[o]===15)return s.off[r]?1000:1900;
    if(s.off[r]===15)return s.off[o]?-1000:-1900;
    const A=pip(s,o),B=pip(s,r);let ka=25,kb=25;
    if(!s.bar[o]){ka=24;while(ka&&!say(s,o,ka))ka--}if(!s.bar[r]){kb=24;while(kb&&!say(s,r,kb))kb--}
    if(ka+kb<25){ // temas bitti: yarış
      let v=(B-A)+7*(s.off[o]-s.off[r]);for(let q=1;q<7;q++)v-=.35*Math.max(0,say(s,o,q)-3);
      for(let q=7;q<25;q++)v-=.25*say(s,o,q)*(q-6);return v}
    const yan=(o,r,kr)=>{let v=0,dizi=0,uzun=0,ev=0;
      for(let q=1;q<25;q++){const n=say(s,o,q);
        if(n>1){ if(25-q<=kr||s.bar[r]){dizi++;uzun=Math.max(uzun,dizi)}
          v+=q<7?[0,1.5,2.5,4.5,6.5,7.5,6][q]:q<9?5:q<12?2.5:q>18?(q===20||q===21?6:3.5):1.5;if(q<7)ev++}
        else dizi=0;
        if(n>3)v-=1.1*(n-3);if(n===1&&q<4)v-=1.2}
      v+=[0,0,0,3,8,15,24][Math.min(6,uzun)];v+=s.bar[r]*(3+ev*ev*.9);return[v,ev]};
    const[va,ea]=yan(o,r,kb),[vb,eb]=yan(r,o,ka),[p,k]=vurulma(s,o);
    return .55*(B-A)+va-vb-k*.75-p*(3+eb*eb*.8)+3*(s.off[o]-s.off[r])}
  const RULO=[];for(let a=1;a<7;a++)for(let b=a;b<7;b++)RULO.push([a,b,a===b?1:2]);
  // seviye: 0 Çırak, 1 Kalfa, 2 Usta
  function sec(s,o,z,sv){let L=turlar(s,o,z).map(x=>({...x,v:deger(x.s,o)}));
    if(L.length<2)return L[0]?L[0].y:[];
    if(sv===0)for(const x of L)x.v+=(Math.random()-.5)*26;
    if(sv===1)for(const x of L)x.v+=(Math.random()-.5)*6;
    L.sort((a,b)=>b.v-a.v);
    if(sv===2){L=L.slice(0,7);const t0=Date.now();for(const x of L){let t=0;if(x.s.off[o]===15)return x.y;
      for(const[a,b,w]of RULO){let e=1e9;for(const y of turlar(x.s,1-o,zarlar(a,b)))e=Math.min(e,-deger(y.s,1-o));t+=w*e}
      x.w=t/36;if(Date.now()-t0>900)break}
      L=L.filter(x=>x.w!=null).sort((a,b)=>b.w-a.w)}
    return L[0].y}
  const AD={11:'Hep yek',22:'Dubara',33:'Dü se',44:'Dört cihar',55:'Dü beş',66:'Dü şeş',21:'İki bir',31:'Se yek',32:'Seba-i dü',41:'Cihar-ı yek',42:'Cihar-ı dü',43:'Cihar-ı se',51:'Penc-ü yek',52:'Penc-ü dü',53:'Penc-ü se',54:'Penc-ü cihar',61:'Şeş yek',62:'Şeş-i dü',63:'Şeş-i se',64:'Şeş-i cihar',65:'Şeş beş'};
  const ad=(a,b)=>AD[Math.max(a,b)*10+Math.min(a,b)];
  return{ix,yeni,kop,say,pip,evde,tek,oyna,yasal,turlar,zarlar,deger,sec,ad,derin}})();
const az=matchMedia('(prefers-reduced-motion:reduce)').matches,DPR=Math.min(2.5,devicePixelRatio||1);
const oku=(k,v)=>{try{return JSON.parse(localStorage.getItem(k))??v}catch{return v}},yaz=(k,v)=>{try{localStorage.setItem(k,JSON.stringify(v))}catch{}};
const CSS=`
:host{color-scheme:dark;--bg:#090C16;--panel:#121726;--panel2:#1A2033;--panel3:#273049;--line:rgba(255,255,255,.08);--txt:#F4F6FB;--txt2:#C6CCDC;--mut:#98A2BA;--ink:#6E56F8;--ink2:#A99BFF;--altin:#D9B45B;--altin2:#F1D48A;--al:#EF4349;--disp:"Kurul Display","Arial Narrow","Roboto Condensed",sans-serif}
*,*::before,*::after{box-sizing:border-box;min-width:0;-webkit-tap-highlight-color:transparent}
#govde{position:absolute;inset:0;padding:var(--safeT,0px) env(safe-area-inset-right,0px) var(--safeB,0px) env(safe-area-inset-left,0px);background:var(--bg);color:var(--txt);font:16px/1.5 -apple-system,BlinkMacSystemFont,"SF Pro Text",Inter,Roboto,"Segoe UI",system-ui,sans-serif;overflow:hidden}
h1,h2,h3,p{margin:0}h1,h2,h3,.d{font-family:var(--disp);font-weight:700;line-height:1.05}
button{font:inherit;color:inherit;background:none;border:0;padding:0;cursor:pointer;touch-action:manipulation}
button:focus-visible,label:has(:focus-visible){outline:2px solid var(--ink2);outline-offset:2px}
[hidden]{display:none!important}
.btn{min-height:52px;padding:0 22px;border-radius:14px;font-weight:650;font-size:17px;background:var(--panel2);border:1px solid var(--line);display:inline-flex;align-items:center;justify-content:center;gap:9px;transition:transform .12s,opacity .2s}
.btn:active{transform:scale(.97)}.btn:disabled{opacity:.38;cursor:default}
.btn.ana{background:linear-gradient(180deg,#7d67ff,#5f47ea);border-color:transparent;box-shadow:inset 0 1px 0 rgba(255,255,255,.28),0 10px 26px -12px #6E56F8}
.yuz{border-radius:50%;object-fit:cover;display:block;background:#d9d6d0}
svg.i{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:1.9;stroke-linecap:round;stroke-linejoin:round;flex:none}
@media (prefers-reduced-motion:reduce){*,*::before,*::after{animation:none!important;transition:none!important}}
#salon{height:100%;overflow-y:auto;overflow-x:clip}
.hero{position:relative;height:clamp(290px,45vh,430px);overflow:hidden;background:radial-gradient(90% 90% at 72% 20%,#2b2140 0,#151428 45%,var(--bg) 100%)}
.hero .sahne{position:absolute;inset:0;perspective:900px;perspective-origin:50% 0}
#hb{position:absolute;left:50%;top:-14%;width:max(600px,74vw);margin-left:calc(max(600px,74vw)*-.53);transform:rotateX(50deg) rotateZ(-21deg);border-radius:14px;box-shadow:-10px 26px 0 -2px #1d0f0a,-26px 60px 60px rgba(0,0,0,.75)}
.hero::after{content:"";position:absolute;inset:0;background:linear-gradient(180deg,rgba(9,12,22,.05) 35%,rgba(9,12,22,.82) 74%,var(--bg) 100%)}
.hero .y{position:absolute;z-index:2;left:0;right:0;bottom:6px;padding:0 20px;max-width:680px;margin:auto}
.hero h1{font-size:clamp(46px,13vw,68px)}.hero p{color:var(--txt2);margin-top:4px}
.ic{max-width:680px;margin:auto;padding:18px 20px 40px}
.sec{border:0;padding:0;margin:0 0 18px}.sec legend{padding:0;color:var(--mut);font-size:15px;margin-bottom:8px}
.uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}
.uc label{position:relative;border-radius:16px;background:var(--panel);border:1px solid var(--line);padding:12px 8px;text-align:center;cursor:pointer;min-height:52px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;transition:background .2s,border-color .2s}
.uc input{position:absolute;opacity:0;pointer-events:none}
.uc label:has(:checked){background:rgba(110,86,248,.2);border-color:var(--ink2)}
.uc b{font-family:var(--disp);font-size:20px;line-height:1.15}.uc small{font-size:13px;color:var(--mut);line-height:1.25}
.uc .yuz{width:60px;height:60px;margin-bottom:6px}
.git{display:grid;gap:10px;margin:4px 0 30px}.git .btn{width:100%;min-height:58px;font-size:18px}
.ic h2{font-size:26px;margin-bottom:4px}.not{color:var(--mut);font-size:14px;margin-bottom:10px}
.masa{display:grid;grid-template-columns:76px minmax(0,1fr) auto;gap:12px;align-items:center;padding:13px 0;border-top:1px solid var(--line)}
.masa .cift{display:flex}.masa .yuz,.masa .bos{width:44px;height:44px;border:2px solid var(--bg)}.masa .cift>*+*{margin-left:-12px}
.bos{border-radius:50%;background:var(--panel2);display:grid;place-items:center;color:var(--ink2);font-size:22px}
.masa b{display:block;font-weight:600;line-height:1.3}.masa small{color:var(--mut);font-size:14px}.masa .d{font-size:22px;color:var(--altin2)}
.defter{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));margin:26px 0 0;padding-top:18px;border-top:1px solid var(--line)}
.defter b{font-size:38px;display:block}.defter span{font-size:14px;color:var(--mut)}
.ust{flex-wrap:wrap}#bekS{flex:1 0 100%;order:9;margin:6px 0 0;padding:7px 12px;border-radius:12px;background:rgba(61,220,151,.13);color:#A9F3CF;font-size:14px;line-height:1.3;font-weight:600;text-align:center}#bekS i{display:inline-block;width:8px;height:8px;border-radius:50%;background:#3DDC97;margin-right:7px}#kopS{flex:1 0 100%;order:10;margin:6px 0 0;padding:7px 12px;border-radius:12px;background:rgba(255,179,92,.16);color:#FFD9A8;font-size:14px;line-height:1.3;font-weight:600;text-align:center}#kopS i{display:inline-block;width:8px;height:8px;border-radius:50%;background:#FFB35C;margin-right:7px}#kopS[hidden]{display:none}
#oyun{height:100%;display:grid;grid-template-rows:auto auto minmax(0,1fr) auto auto;max-width:760px;margin:auto;background:radial-gradient(120% 50% at 50% 45%,#1a1b30 0,transparent 70%)}
.ust{display:flex;align-items:center;gap:4px;padding:4px 6px}.ust h2{flex:1;text-align:center;font-size:19px;font-weight:400;color:var(--txt2)}
.ust button{width:44px;height:44px;display:grid;place-items:center;border-radius:12px;color:var(--txt2)}
.kisi{display:grid;grid-template-columns:52px minmax(0,1fr) auto auto;gap:12px;align-items:center;padding:6px 14px;position:relative}
.hal{width:52px;height:52px;border-radius:50%;padding:4px;background:conic-gradient(var(--h,var(--ink2)) calc(var(--s,0)*1%),var(--panel3) 0)}
.hal .yuz{width:44px;height:44px;border:2px solid var(--bg)}
.kisi b{display:flex;align-items:center;gap:7px;font-weight:650;font-size:17px;line-height:1.25}.kisi b::before{content:"";width:12px;height:12px;border-radius:50%;flex:none}
.kisi.sen b::before{background:radial-gradient(circle at 35% 30%,#fff,#d9c8a4)}.kisi.rkp b::before{background:radial-gradient(circle at 35% 30%,#e0525a,#7c1420)}
.kisi small{color:var(--mut);font-size:14px;white-space:nowrap}
.sayi{font-size:36px;min-width:26px;text-align:center}.pas{opacity:.62;transition:opacity .3s}
.soz{width:44px;height:44px;border-radius:12px;display:grid;place-items:center;color:var(--txt2);background:var(--panel)}
.balon{position:absolute;z-index:5;left:70px;background:#fff;color:#14182a;font-weight:600;font-size:15px;padding:7px 13px;border-radius:14px;opacity:0;transform:translateY(5px);transition:.22s;pointer-events:none}
.balon.ac{opacity:1;transform:none}.rkp .balon{top:52px;border-top-left-radius:3px}.sen .balon{bottom:54px;border-bottom-left-radius:3px}
#kap{position:relative;display:grid;place-items:center;padding:4px 0;overflow:hidden}
#tahta{display:block;touch-action:none;border-radius:12px;box-shadow:0 22px 40px -14px #000,0 3px 0 #24120b;user-select:none;-webkit-user-select:none}
.alt{display:grid;grid-template-columns:1fr 1.6fr;gap:10px;padding:8px 14px 14px}.alt .btn{padding:0 10px}
.alt.tek{grid-template-columns:1fr}
@media(orientation:landscape) and (max-height:560px){#oyun{max-width:none;grid-template:"u t r" auto "s t s2" 1fr "a t s2" auto/170px minmax(0,1fr) 170px}
.ust{grid-area:u}.kisi{grid-template-columns:52px 1fr;align-content:start}.kisi.rkp{grid-area:r}.kisi.sen{grid-area:s;align-content:end}#kap{grid-area:t}.alt{grid-area:a;grid-template-columns:1fr}.ust h2{font-size:0}.kisi small{white-space:normal}}
@media(max-height:620px) and (orientation:portrait){.kisi{padding-block:2px}.alt{padding-block:4px 8px}.btn{min-height:46px}}
.perde{position:fixed;inset:0;z-index:20;background:rgba(5,7,14,.66);display:grid;align-items:end;justify-items:center;animation:be .2s}
.kagit{width:100%;max-width:560px;max-height:88%;overflow-y:auto;background:var(--panel);border-radius:26px 26px 0 0;padding:26px 22px 24px;box-shadow:inset 0 1px 0 rgba(255,255,255,.1);animation:yu .32s cubic-bezier(.2,.8,.2,1)}
@media(min-width:620px){.perde{align-items:center}.kagit{border-radius:26px}}
@keyframes be{from{opacity:0}}@keyframes yu{from{transform:translateY(60px)}}
.kagit h2{font-size:40px}.kagit>p{color:var(--txt2);margin:6px 0 18px}.kagit .btn{width:100%;margin-top:10px}
.skr{display:grid;grid-template-columns:1fr auto 1fr;align-items:center;justify-items:center;gap:10px;margin:4px 0 16px}
.skr .yuz{width:72px;height:72px}.skr .d{font-size:58px;white-space:nowrap}.skr small{color:var(--mut);display:block;text-align:center;margin-top:4px}
.kagit dl{margin:14px 0 6px}.kagit dt{font-weight:650}.kagit dd{margin:2px 0 13px;color:var(--txt2);font-size:15.500px}
.sozler{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:14px}.sozler .btn{margin:0;font-size:15.500px;padding:0 8px;font-weight:500}
:host{all:initial}
#govde{color-scheme:dark}
button,input{font:inherit;color:inherit}
#canli{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
#tst{position:absolute;z-index:40;left:16px;right:16px;bottom:calc(26px + var(--safeB,0px));margin:auto;width:fit-content;max-width:480px;background:#fff;color:#14182a;font-weight:600;font-size:15px;padding:12px 18px;border-radius:14px;opacity:0;transform:translateY(10px);transition:.22s;pointer-events:none;text-align:center}#tst.ac{opacity:1;transform:none}
.yuz{overflow:hidden;display:grid;place-items:center;flex:none;background:linear-gradient(160deg,#5b6794,#39436b);color:#fff;font:700 20px/1 var(--disp)}.yuz img,.yuz svg{width:100%;height:auto;display:block;align-self:start}
#cik2{position:absolute;z-index:3;left:8px;top:6px;width:46px;height:46px;border-radius:14px;display:grid;place-items:center;background:rgba(9,12,22,.55)}
.git{grid-template-columns:1fr 1fr;margin:12px 0 26px}#hemen{grid-column:1/-1}
.sek{display:grid;grid-template-columns:1fr 1fr;border-bottom:1px solid var(--line);margin-bottom:6px}.sek button{min-height:50px;font:700 21px/1 var(--disp);color:var(--mut);border-bottom:3px solid transparent}.sek [aria-selected=true]{color:var(--txt);border-color:var(--ink2)}
.masa:first-child,.sr:first-child{border-top:0}.masa .btn{min-height:44px;padding:0 16px;font-size:16px;border-radius:12px}
.bosM{padding:26px 0;color:var(--txt2);text-align:center}.not{color:var(--mut);font-size:14px;margin:10px 0}
.cagri{display:flex;flex-wrap:wrap;align-items:center;gap:10px 12px;padding:14px;margin-bottom:12px;border-radius:18px;background:linear-gradient(120deg,#3a2218,#1d1420);border:1px solid rgba(217,180,91,.4)}.cagri>span:not(.yuz){flex:1 1 150px}.cagri b{display:block;line-height:1.25}.cagri small{color:#d5c6b4;font-size:14px}.cagri .yuz{width:44px;height:44px}.cagri .btn{min-height:46px;padding:0 18px;font-size:16px}
.uc.ince{margin:12px 0 4px}.uc.ince label{min-height:46px;padding:6px}.uc.ince b{font-size:17px}
.sr{display:grid;grid-template-columns:30px 42px minmax(0,1fr) auto;gap:10px;align-items:center;padding:11px 0;border-top:1px solid var(--line)}.sr .d{font-size:22px;color:var(--altin2)}.sr .d:first-child{color:var(--mut);text-align:center}.sr .yuz{width:42px;height:42px}.sr b{display:block;font-weight:600;line-height:1.3}.sr small{color:var(--mut);font-size:14px}.sr.ben{background:rgba(110,86,248,.16);box-shadow:0 0 0 100vmax rgba(110,86,248,.16);clip-path:inset(0 -8px round 12px)}
.defter{grid-template-columns:repeat(4,minmax(0,1fr))}.genis{width:100%;margin-top:22px}
#dnm{margin-top:30px;padding-top:18px;border-top:1px solid var(--line)}#dnm h2{font-size:26px}.dnmS{display:grid;gap:10px}
input:not([type=radio]){width:100%;min-height:50px;padding:0 14px;border-radius:14px;border:1px solid rgba(255,255,255,.2);background:#0c101d;font-size:16px;outline-offset:2px}input::placeholder{color:#8d97b0}
.kisiS{display:grid;grid-template-columns:44px minmax(0,1fr) auto;gap:12px;align-items:center;width:100%;min-height:62px;text-align:start;border-bottom:1px solid var(--line)}.kisiS .yuz{width:44px;height:44px}.kisiS b{display:block;line-height:1.25}.kisiS small{color:var(--mut);font-size:14px}.kisiS em{font-style:normal;font-weight:650;color:var(--ink2)}
.ust h2 small{font:400 14px/1 -apple-system,Roboto,sans-serif;color:var(--mut);margin-left:6px}
.skr .yuz{margin:auto;font-size:30px}.hal .yuz{border:2px solid var(--bg)}
#ilan{position:absolute;inset:0;margin:auto;width:fit-content;height:fit-content;text-align:center;padding:20px 34px;border-radius:22px;background:rgba(9,12,22,.9);box-shadow:0 0 0 1px rgba(217,180,91,.5),0 20px 50px #000;opacity:0;transform:scale(.92);transition:.25s;pointer-events:none}#ilan.ac{opacity:1;transform:none}#ilan b{display:block;font-size:34px;color:var(--altin2)}#ilan span{font:700 30px/1.3 var(--disp)}
#seyir{position:absolute;left:0;right:0;bottom:10px;margin:auto;width:fit-content;max-width:86%;background:rgba(9,12,22,.88);color:var(--txt2);font-size:14px;padding:6px 12px;border-radius:12px;opacity:0;transition:.25s;pointer-events:none}#seyir.ac{opacity:1}
#tst{bottom:auto;top:calc(12px + var(--safeT,0px));transform:translateY(-10px)}
.cagri>span:not(.yuz){flex:1 1 calc(100% - 60px)}.cagri .btn{flex:1}
.pas{opacity:1}.kisi>*:not(.balon){transition:opacity .3s}.kisi.pas>*:not(.balon){opacity:.62}
#syP{padding:4px 14px calc(8px + var(--safeB,0px));display:grid;gap:7px}#syT{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px}#syT button{height:44px;border-radius:13px;background:var(--panel);font-size:14px;font-weight:700;white-space:nowrap}#syT span{color:var(--altin2)}
#syL{height:92px;overflow-y:auto;font-size:15px;line-height:1.35;overscroll-behavior:contain;scrollbar-width:none;display:flex;flex-direction:column}#syL::-webkit-scrollbar{display:none}#syL button{display:block;width:100%;text-align:start;padding:3px 0;overflow-wrap:anywhere}#syL button:first-child{margin-top:auto}#syL b{color:var(--altin2);font-weight:650}#syL .bosM{padding:0;margin:auto;font-size:15px}
#syF{display:grid;grid-template-columns:1fr 48px;gap:7px}#syF input{min-height:46px}#syB{border-radius:14px;background:var(--panel);display:grid;place-items:center}#syP>p{font-size:13px;color:var(--mut);text-align:center;margin:0}
.syO{text-align:start;max-height:150px;overflow-y:auto;margin:0 0 14px;padding:12px 14px;border-radius:16px;background:rgba(255,255,255,.05);font-size:15px;line-height:1.45;color:var(--txt2);overflow-wrap:anywhere}.syO b{color:var(--txt)}
.soz{position:relative}.soz em{position:absolute;right:-4px;top:-4px;min-width:20px;height:20px;border-radius:10px;padding:0 5px;background:var(--al);color:#fff;font:800 13px/20px -apple-system,Roboto,sans-serif;text-align:center}
.rkp .balon.yz{top:3px;left:70px;right:56px;min-height:57px;display:flex;align-items:center;z-index:6;border-radius:3px 14px 14px 14px;padding:6px 12px;line-height:1.25;text-align:start;box-shadow:0 6px 18px rgba(0,0,0,.45)}.rkp .balon.yz span{display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:2;overflow:hidden;overflow-wrap:anywhere}.rkp .balon.yz.ac{pointer-events:auto;cursor:pointer}
.kagit.ms{display:flex;flex-direction:column;gap:10px;overflow:hidden;padding:14px 16px calc(12px + var(--safeB,0px))}.msK{display:flex;align-items:center;gap:8px}.msK h2{flex:1;font-size:25px}.msK button{width:44px;height:44px;border-radius:13px;background:var(--panel2);display:grid;place-items:center;flex:none}.msK .msr{flex:1;width:auto;background:#35C98A;color:#04231A;font-weight:750;font-size:15px;padding:0 8px}
#msL{flex:0 1 auto;height:38vh;min-height:56px;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;gap:7px;scrollbar-width:none}#msL::-webkit-scrollbar{display:none}#msL>*{flex:none}#msL>:first-child{margin-top:auto}#msL>p{margin:auto;color:var(--txt2);text-align:center}
#msL .mz{max-width:84%;align-self:flex-start;text-align:start;background:var(--panel3);border-radius:16px 16px 16px 5px;padding:8px 12px;min-width:44px;min-height:44px;font-size:16px;line-height:1.35;overflow-wrap:anywhere}#msL .mz b{display:block;font-size:14px;color:var(--altin2);font-weight:650}#msL .mz.bn{align-self:flex-end;background:#5f47ea;border-radius:16px 16px 5px 16px;min-height:0}
#msH{display:flex;gap:7px;overflow-x:auto;scrollbar-width:none;margin:0 -16px;padding:0 16px;flex:none}#msH::-webkit-scrollbar{display:none}#msH button{flex:none;height:44px;border-radius:13px;padding:0 14px;background:var(--panel2);border:1px solid var(--line);font-size:15px;font-weight:550;white-space:nowrap}
#msF{display:grid;grid-template-columns:minmax(0,1fr) 50px;gap:8px;flex:none}#msF button{border-radius:14px;background:linear-gradient(180deg,#7d67ff,#5f47ea);display:grid;place-items:center}.kagit.ms>#msN{margin:0;font-size:14px;color:var(--mut);text-align:center;flex:none}
.klv .perde{grid-template-rows:minmax(0,1fr)}.klv #msH,.klv .kagit.ms>#msN{display:none}.klv .kagit.ms{max-height:100%;height:380px;padding:10px 14px;border-radius:20px 20px 0 0}.klv #msL{height:auto;flex:1 1 0}
@media(orientation:landscape) and (max-height:560px){.rkp .balon.yz{top:62px;left:8px;right:8px}.rkp .balon.yz span{-webkit-line-clamp:4}.kagit.ms{max-height:96%}#msL{flex:1 1 0;height:auto}.kagit.ms>#msN{display:none}}
@media(max-height:700px) and (orientation:portrait){#syL{height:52px}#syP>p{display:none}}@media(orientation:landscape) and (max-height:560px){#syP{grid-area:a;padding:0 0 8px 8px}#syT{grid-template-columns:1fr 1fr}#syL,#syP>p{display:none}}
`;
const HTML=`<div id="govde"><main id="salon">
  <div class="hero"><div class="sahne"><canvas id="hb" aria-hidden="true"></canvas></div><button type="button" id="cik2" aria-label="Geri"><svg class="i"><path d="M14 5l-7 6 7 6"/></svg></button>
    <div class="y"><h1>Kıraathane</h1><p>Keyfine tavla. Bahis yok, para ve kıdem dağıtılmaz.</p></div></div>
  <div class="ic"><div id="gelen"></div>
    <div id="oynaB"><div class="uc">
      <label><input type="radio" name="hd" value="1"><b>Tek el</b><small>5-8 dakika</small></label>
      <label><input type="radio" name="hd" value="3" checked><b>3'lük</b><small>3 sayı alan</small></label>
      <label><input type="radio" name="hd" value="5"><b>5'lik</b><small>5 sayı alan</small></label></div>
    <div class="git"><button type="button" class="btn ana" id="hemen">Hemen oyna</button><button type="button" class="btn" id="davet">Davet et</button><button type="button" class="btn" id="antren">Antrenman</button></div></div>
    <div class="sek" role="tablist"><button type="button" role="tab" data-sek="masalar" aria-selected="true">Açık masalar</button><button type="button" role="tab" data-sek="usta" aria-selected="false">Ustalar</button></div>
    <div id="pM"><div id="masalar"><p class="bosM">Yükleniyor…</p></div></div>
    <div id="pU" hidden><div class="uc ince" id="srS"><label><input type="radio" name="sr" value="hafta" checked><b>Bu hafta</b></label><label><input type="radio" name="sr" value="tum"><b>Tüm zamanlar</b></label><label><input type="radio" name="sr" value="il"><b>İl ustaları</b></label></div><div id="srL"></div></div>
    <div class="defter" id="defter"></div>
    <button type="button" class="btn genis" id="kur1">Nasıl oynanır?</button>
    <div id="dnm" hidden><h2>Deneme</h2><p class="not" id="dnmL"></p><div class="dnmS"><input id="dnmK" placeholder="Kullanıcı adı" aria-label="Kullanıcı adı" autocomplete="off" autocapitalize="off"><button type="button" class="btn" id="dnmE">Denemeye ekle</button></div></div>
  </div></main>
<main id="oyun" hidden>
  <div class="ust"><button type="button" id="cik" aria-label="Salona dön"><svg class="i"><path d="M14 5l-7 6 7 6"/></svg></button><h2><span id="bas"></span> <small id="iz"></small></h2>
    <button type="button" id="ses" aria-label="Ses"><svg class="i"><path d="M3 9v5h4l5 4V5L7 9z"/><path class="ac" d="M15.5 8.5a4 4 0 010 6M18 6a8 8 0 010 11"/></svg></button>
    <button type="button" id="kur2" aria-label="Kurallar"><svg class="i"><circle cx="11" cy="11" r="9"/><path d="M8.600 8.600a2.500 2.500 0 114 2c-1 .7-1.600 1.200-1.600 2.200M11 15.800v.1"/></svg></button><p id="bekS" hidden><i></i>Odan açık, rakip bekleniyor</p><p id="kopS" role="status" hidden><i></i>Bağlantı koptu, masan duruyor. Yeniden bağlanılıyor</p></div>
  <div class="kisi rkp" id="k1"><div class="hal"><span class="yuz" id="ry"></span></div><div><b id="ra"></b><small id="rp"></small></div><i></i><span class="sayi d" id="s1">0</span><span class="balon" id="b1"></span></div>
  <div id="kap"><canvas id="tahta" role="img" aria-label="Tavla tahtası"></canvas><div id="ilan" aria-hidden="true"></div><div id="seyir"></div></div>
  <div class="kisi sen" id="k0"><div class="hal"><span class="yuz" id="by"></span></div><div><b id="ba">Sen</b><small id="bp"></small></div><button type="button" class="soz" id="soz" aria-label="Söz söyle"><svg class="i"><path d="M3 5h16v10H10l-4 4v-4H3z"/></svg><em id="sozN" hidden></em></button><span class="sayi d" id="s0">0</span><span class="balon" id="b0"></span></div>
  <div id="syP" hidden><div id="syT"></div><div id="syL" tabindex="0" aria-label="Seyirci sohbeti"></div><form id="syF"><input id="syG" maxlength="140" placeholder="Seyircilerle konuş" aria-label="Seyirci sohbetine yaz" autocomplete="off" enterkeyhint="send"><button type="submit" id="syB" aria-label="Gönder"><svg class="i"><path d="M4 11h14M12 5l6 6-6 6"/></svg></button></form><p>Maç bitene kadar oyuncular bu yazıları görmez</p></div>
  <div class="alt" id="alt"><button type="button" class="btn" id="geri">Geri al</button><button type="button" class="btn ana" id="ana">Zar at</button></div>
</main>
<div id="canli" role="status"></div><div id="tst" role="status"></div>
<div class="perde" id="perde" hidden><div class="kagit" id="kagit" role="dialog" aria-modal="true"></div></div></div>
`;
/* ---------- Doku: ceviz, abanoz, akçaağaç ---------- */
const tuval=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
const hs=(x,y)=>{let n=Math.imul(x,374761393)+Math.imul(y,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296};
const gr=(x,y)=>{const a=Math.floor(x),b=Math.floor(y),u=x-a,v=y-b,s=u*u*(3-2*u),t=v*v*(3-2*v);return(hs(a,b)*(1-s)+hs(a+1,b)*s)*(1-t)+(hs(a,b+1)*(1-s)+hs(a+1,b+1)*s)*t};
function agac(a,b,sk,tohum){const N=384,c=tuval(N,N),x=c.getContext('2d'),d=x.createImageData(N,N);
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){const u=i/N*sk+tohum,v=j/N;
    const eg=gr(u*1.3,v*2.2+tohum)*2.6+gr(u*3,v*5)*.5,hal=.5+.5*Math.sin((u*3.2+eg)*6.283);
    const lif=gr(u*46,v*7+tohum),goz=gr(u*110,v*16)>.8?.24:0;
    let t=.55*hal+.45*lif;t=t*t*(3-2*t);const k=1-goz,o=(j*N+i)*4;
    for(let q=0;q<3;q++)d.data[o+q]=(a[q]+(b[q]-a[q])*t)*k;d.data[o+3]=255}
  x.putImageData(d,0,0);return c}
let DOKU=null;const dokuKur=()=>DOKU??={ceviz:agac([64,33,20],[122,70,42],2.2,3),abanoz:agac([20,16,20],[37,30,35],3,11),akca:agac([150,108,62],[203,160,104],2,23),gul:agac([58,22,24],[96,40,38],2.4,37)};
const kapla=(x,t,X,Y,W,H,yan)=>{x.save();x.beginPath();x.rect(X,Y,W,H);x.clip();if(yan){x.translate(X,Y+H);x.rotate(-Math.PI/2);x.drawImage(t,0,0,H,Math.max(W,H*.5))}else x.drawImage(t,X,Y,Math.max(W,H*.6),H);x.restore()};

/* ---------- Tahtanın ölçüsü ---------- */
function olcu(W,H){const fs=W*.024,ft=Math.max(24,W*.068),bar=W*.074,pw=(W-2*fs-bar)/12,r=pw*.482,iy=ft,ih=H-2*ft;
  const uc=Math.min(ih*.415,r*13),yig=ih/2-r*.9;
  const kx=k=>{const c=k<12?11-k:k-12;return fs+(c+.5)*pw+(c>5?bar:0)};
  const tx=W/2+bar/2+4,tw=W-fs-tx-4;
  const yer=(k,i,n)=>{const s=Math.min(2*r,(yig-2*r)/Math.max(1,n-1)),y=r+1+i*s;return[kx(k),k<12?H-ft-y:ft+y]};
  const bary=(o,i,n)=>{const s=Math.min(2*r,(ih/2-3.4*r)/Math.max(1,n-1));return[W/2,o?H/2-r*1.900-i*s:H/2+r*1.900+i*s]};
  const top=(o,i)=>[tx+4+(i+.5)*(tw-8)/15,o?ft/2:H-ft/2];
  return{W,H,fs,ft,bar,pw,r,iy,ih,uc,kx,yer,bary,top,tx,tw}}
const yildiz=(x,X,Y,R,kol=8,ic=.7654,a0=0)=>{x.beginPath();for(let i=0;i<kol*2;i++){const a=a0+i*Math.PI/kol,q=i%2?R*ic:R;x[i?'lineTo':'moveTo'](X+q*Math.sin(a),Y-q*Math.cos(a))}x.closePath()};
const sedef=(x,X,Y,R)=>{const g=x.createLinearGradient(X-R,Y-R,X+R,Y+R);g.addColorStop(0,'#fbf6ee');g.addColorStop(.35,'#d5dfe6');g.addColorStop(.6,'#f3dfe2');g.addColorStop(1,'#cfe0d8');return g};
function tahtaCiz(x,g){const{W,H,fs,ft,bar,pw,uc}=g,A='#d9b45b';
  // çerçeve
  kapla(x,DOKU.ceviz,0,0,W,H,1);kapla(x,DOKU.ceviz,0,0,fs+1,H);kapla(x,DOKU.ceviz,W-fs-1,0,fs+1,H);
  let l=x.createLinearGradient(0,0,W*.5,H);l.addColorStop(0,'rgba(255,214,160,.30)');l.addColorStop(.4,'rgba(255,214,160,.04)');l.addColorStop(1,'rgba(0,0,0,.42)');x.fillStyle=l;x.fillRect(0,0,W,H);
  x.strokeStyle='rgba(255,226,184,.55)';x.lineWidth=1.2;x.strokeRect(.6,.6,W-1.2,H-1.2);
  // sol çerçevede sedef kakma
  for(const cy of[ft/2,H-ft/2]){const b=ft*.23,n=Math.floor((W/2-bar/2-fs-12)/(b*2.9)),bas=(fs+W/2-bar/2)/2-(n-1)*b*1.450;
    for(let i=0;i<n;i++){const X=bas+i*b*2.9;x.fillStyle=i%2?A:sedef(x,X,cy,b);
      if(i%2){x.beginPath();x.moveTo(X,cy-b*.62);x.lineTo(X+b*.62,cy);x.lineTo(X,cy+b*.62);x.lineTo(X-b*.62,cy);x.closePath()}else yildiz(x,X,cy,b*1.12);x.fill();x.strokeStyle='rgba(20,8,4,.55)';x.lineWidth=.6;x.stroke()}
    x.strokeStyle='rgba(217,180,91,.6)';x.lineWidth=.8;for(const s of[-1,1]){x.beginPath();x.moveTo(fs+3,cy+s*ft*.36);x.lineTo(W/2-bar/2-3,cy+s*ft*.36);x.stroke()}
    // toplama oluğu
    const ox=g.tx,ow=g.tw,oh=ft*.74,oy=cy-oh/2;x.beginPath();x.roundRect(ox,oy,ow,oh,5);x.fillStyle='#120a08';x.fill();
    l=x.createLinearGradient(0,oy,0,oy+oh);l.addColorStop(0,'rgba(0,0,0,.8)');l.addColorStop(.5,'rgba(70,36,22,.45)');l.addColorStop(1,'rgba(150,92,56,.35)');x.fillStyle=l;x.fill();x.strokeStyle='rgba(217,180,91,.45)';x.lineWidth=.8;x.stroke()}
  // iki kanat
  for(const s of[0,1]){const X=s?W/2+bar/2:fs,w=6*pw;
    kapla(x,DOKU.abanoz,X,ft,w,H-2*ft);
    l=x.createRadialGradient(X+w/2,H/2,0,X+w/2,H/2,Math.max(w,H)*.62);l.addColorStop(0,'rgba(120,98,170,.20)');l.addColorStop(1,'rgba(0,0,0,.35)');x.fillStyle=l;x.fillRect(X,ft,w,H-2*ft);
    // göbek motifi
    const mx=X+w/2,my=H/2,R=Math.min(w*.2,(H-2*ft-2*uc)*.62);x.save();x.globalAlpha=.5;x.strokeStyle=A;x.lineWidth=.9;
    yildiz(x,mx,my,R);x.stroke();yildiz(x,mx,my,R*.78);x.stroke();yildiz(x,mx,my,R*.4,8,.55);x.fillStyle=sedef(x,mx,my,R*.4);x.globalAlpha=.32;x.fill();x.globalAlpha=.5;x.stroke();
    for(let i=0;i<8;i++){const a=i*Math.PI/4;x.beginPath();x.moveTo(mx+Math.sin(a)*R*.4,my-Math.cos(a)*R*.4);x.lineTo(mx+Math.sin(a)*R*.78,my-Math.cos(a)*R*.78);x.stroke()}x.restore();
    for(let c=0;c<6;c++)for(const u of[0,1]){const cx=X+(c+.5)*pw,y0=u?ft:H-ft,y1=u?ft+uc:H-ft-uc,acik=(c+u)%2;
      x.save();x.beginPath();x.moveTo(cx-pw*.47,y0);x.lineTo(cx,y1);x.lineTo(cx+pw*.47,y0);x.closePath();x.save();x.clip();
      x.drawImage(acik?DOKU.akca:DOKU.gul,c*40+u*17,0,90,384,cx-pw/2,Math.min(y0,y1),pw,uc);
      l=x.createLinearGradient(cx-pw/2,0,cx+pw/2,0);l.addColorStop(0,'rgba(255,235,200,.18)');l.addColorStop(.5,'rgba(0,0,0,0)');l.addColorStop(1,'rgba(0,0,0,.28)');x.fillStyle=l;x.fillRect(cx-pw,ft,pw*2,H);
      x.restore();x.strokeStyle=acik?'rgba(60,32,14,.8)':'rgba(217,180,91,.62)';x.lineWidth=.9;x.stroke();
      x.beginPath();x.arc(cx,y1,1.900,0,7);x.fillStyle=A;x.fill();x.restore()}
    // iç gölge
    for(const[a,b,c,d]of[[X,ft,X,ft+13],[X,ft,X+11,ft],[X,H-ft,X,H-ft-7],[X+w,ft,X+w-7,ft]]){l=x.createLinearGradient(a,b,c,d);l.addColorStop(0,'rgba(0,0,0,.7)');l.addColorStop(1,'rgba(0,0,0,0)');x.fillStyle=l;x.fillRect(X,ft,w,H-2*ft)}
    x.strokeStyle='rgba(217,180,91,.75)';x.lineWidth=1.1;x.strokeRect(X-.5,ft-.5,w+1,H-2*ft+1)}
  // orta çıta ve menteşeler
  kapla(x,DOKU.ceviz,W/2-bar/2+1,ft-2,bar-2,H-2*ft+4);l=x.createLinearGradient(W/2-bar/2,0,W/2+bar/2,0);l.addColorStop(0,'rgba(255,220,170,.28)');l.addColorStop(.46,'rgba(0,0,0,0)');l.addColorStop(.5,'rgba(0,0,0,.75)');l.addColorStop(.54,'rgba(255,220,170,.18)');l.addColorStop(1,'rgba(0,0,0,.4)');x.fillStyle=l;x.fillRect(W/2-bar/2,0,bar,H);
  for(const y of[ft+16,H-ft-16]){const w=bar*.62,h=17;l=x.createLinearGradient(0,y-h/2,0,y+h/2);l.addColorStop(0,'#fbe7ad');l.addColorStop(.5,'#b98d38');l.addColorStop(1,'#6d4d18');x.beginPath();x.roundRect(W/2-w/2,y-h/2,w,h,3);x.fillStyle=l;x.fill();x.fillStyle='rgba(50,30,6,.7)';for(const s of[-1,1]){x.beginPath();x.arc(W/2+s*w*.27,y,1.500,0,7);x.fill()}}}

/* ---------- Taşlar ---------- */
function tasUret(r,o){const R=Math.ceil(r*DPR),c=tuval(R*2+4,R*2+4),x=c.getContext('2d'),m=R+2;
  const P=o?['#ea6a6c','#b5222f','#6b0e1a','#3f060e']:['#fffdf7','#efe3c9','#c9b48b','#8d7748'];
  const daire=(q,f)=>{x.beginPath();x.arc(m,m,q,0,7);x.fillStyle=f;x.fill()},rg=(q,s)=>{const g=x.createRadialGradient(m-R*.36,m-R*.42,R*.04,m,m,q);s.forEach(([a,b])=>g.addColorStop(a,b));return g};
  daire(R,rg(R*1.3,[[0,P[0]],[.45,P[1]],[.8,P[2]],[1,P[3]]]));
  const cg=(q,w,a,b)=>{const g=x.createLinearGradient(m-q,m-q,m+q,m+q);g.addColorStop(0,a);g.addColorStop(1,b);x.beginPath();x.arc(m,m,q,0,7);x.strokeStyle=g;x.lineWidth=w;x.stroke()};
  const k=o?'rgba(255,190,180,':'rgba(255,255,255,',d=o?'rgba(35,2,8,':'rgba(84,60,24,';
  cg(R*.955,R*.07,k+'.75)',d+'.55)');cg(R*.78,R*.075,d+'.55)',k+'.6)');cg(R*.70,R*.03,k+'.4)',d+'.3)');
  daire(R*.66,(()=>{const g=x.createLinearGradient(m-R*.5,m-R*.5,m+R*.5,m+R*.5);g.addColorStop(0,o?'#8a1522':'#d8c6a0');g.addColorStop(1,o?'#c93a44':'#fbf3e1');return g})());
  cg(R*.63,R*.03,d+'.4)',k+'.5)');
  yildiz(x,m,m,R*.36);const g=x.createLinearGradient(m-R*.3,m-R*.3,m+R*.3,m+R*.3);g.addColorStop(0,'#fbe6a6');g.addColorStop(.5,'#c79a42');g.addColorStop(1,'#84601f');x.fillStyle=g;x.fill();x.strokeStyle=d+'.6)';x.lineWidth=R*.03;x.stroke();
  yildiz(x,m,m,R*.17);x.fillStyle=o?'#8a1522':'#efe3c9';x.fill();
  x.save();x.beginPath();x.arc(m,m,R*.95,0,7);x.clip();x.beginPath();x.ellipse(m-R*.34,m-R*.52,R*.5,R*.26,-.6,0,7);const p=x.createRadialGradient(m-R*.34,m-R*.52,0,m-R*.34,m-R*.52,R*.5);p.addColorStop(0,o?'rgba(255,235,230,.5)':'rgba(255,255,255,.85)');p.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=p;x.fill();x.restore();
  return c}
function golgeUret(r){const R=Math.ceil(r*DPR*1.5),c=tuval(R*2,R*2),x=c.getContext('2d'),g=x.createRadialGradient(R,R,R*.45,R,R,R);g.addColorStop(0,'rgba(0,0,0,.72)');g.addColorStop(.5,'rgba(0,0,0,.36)');g.addColorStop(1,'rgba(0,0,0,0)');x.fillStyle=g;x.fillRect(0,0,R*2,R*2);return c}
const takim=g=>({t:[tasUret(g.r,0),tasUret(g.r,1)],g:golgeUret(g.r)});
const tas=(x,g,T,o,X,Y,yk=0)=>{const r=g.r*(1+yk*.2),q=r*1.5;x.globalAlpha=1-yk*.35;x.drawImage(T.g,X-q+2+yk*9,Y-q+3+yk*16,q*2,q*2);x.globalAlpha=1;x.drawImage(T.t[o],X-r,Y-r,r*2,r*2)};
const dilim=(x,g,o,i)=>{const[X,Y]=g.top(o,i),w=Math.min(11,(g.tw-8)/15-1),h=g.ft*.6,l=x.createLinearGradient(0,Y-h/2,0,Y+h/2);
  for(const[a,c]of o?[[0,'#7d1420'],[.25,'#e05a60'],[.6,'#a11d2a'],[1,'#4d0812']]:[[0,'#cbb68c'],[.25,'#fffaf0'],[.6,'#e6d7b6'],[1,'#94804f']])l.addColorStop(a,c);
  x.fillStyle=l;x.beginPath();x.roundRect(X-w/2,Y-h/2,w,h,2);x.fill();x.fillStyle='rgba(0,0,0,.25)';x.fillRect(X+w/2-1.4,Y-h/2+1,1.4,h-2)};
function taslar(x,g,T,s){for(let k=0;k<24;k++){const n=Math.abs(s.p[k]),o=s.p[k]<0?1:0;for(let i=0;i<n;i++){const[X,Y]=g.yer(k,i,n);tas(x,g,T,o,X,Y)}}
  for(const o of[0,1]){for(let i=0;i<s.bar[o];i++){const[X,Y]=g.bary(o,i,s.bar[o]);tas(x,g,T,o,X,Y)}for(let i=0;i<s.off[o];i++)dilim(x,g,o,i)}}

/* ---------- Zar: her karede gerçek üç boyutlu hesap ---------- */
const mul=(a,b)=>{const c=[];for(let i=0;i<3;i++)for(let j=0;j<3;j++)c.push(a[i*3]*b[j]+a[i*3+1]*b[3+j]+a[i*3+2]*b[6+j]);return c};
const dX=a=>{const c=Math.cos(a),s=Math.sin(a);return[1,0,0,0,c,-s,0,s,c]},dY=a=>{const c=Math.cos(a),s=Math.sin(a);return[c,0,s,0,1,0,-s,0,c]},dZ=a=>{const c=Math.cos(a),s=Math.sin(a);return[c,-s,0,s,c,0,0,0,1]};
const PI=Math.PI,YUZEY={1:dX(0),6:dX(PI),3:dY(-PI/2),4:dY(PI/2),2:dX(PI/2),5:dX(-PI/2)},EGIM=dX(.4);
const B=.23,NOK={1:[[0,0]],2:[[-B,-B],[B,B]],3:[[-B,-B],[0,0],[B,B]],4:[[-B,-B],[B,B],[-B,B],[B,-B]],5:[[-B,-B],[B,B],[-B,B],[B,-B],[0,0]],6:[[-B,-B],[-B,0],[-B,B],[B,-B],[B,0],[B,B]]};
function zarBoya(N,R,o){const c=tuval(N,N),x=c.getContext('2d'),im=x.createImageData(N,N),a=im.data,k=1.64/N,yr=.13,h=.5-yr;
  const ana=o?[186,32,46]:[250,243,228],nok=o?[255,240,222]:[28,24,44],L=[-.42,-.55,.72],Hv=[-.226,-.297,.928];
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){const X=(i+.5)*k-.82,Y=(j+.5)*k-.82,rr=X*X+Y*Y;if(rr>.6)continue;
    let z=Math.sqrt(.62-rr),en=9,px,py,pz,qx,qy,qz,d=1;
    for(let t=0;t<22;t++){px=R[0]*X+R[3]*Y+R[6]*z;py=R[1]*X+R[4]*Y+R[7]*z;pz=R[2]*X+R[5]*Y+R[8]*z;
      qx=Math.abs(px)-h;qy=Math.abs(py)-h;qz=Math.abs(pz)-h;const ux=qx>0?qx:0,uy=qy>0?qy:0,uz=qz>0?qz:0;
      d=Math.sqrt(ux*ux+uy*uy+uz*uz)+Math.min(Math.max(qx,qy,qz),0)-yr;if(d<en)en=d;if(d<.004||z<-.9)break;z-=d}
    const kap=d<.004?1:Math.max(0,1-en/k);if(kap<=0)continue;
    let nx=(qx>0?qx:0)*Math.sign(px),ny=(qy>0?qy:0)*Math.sign(py),nz=(qz>0?qz:0)*Math.sign(pz);const u=Math.hypot(nx,ny,nz)||1;nx/=u;ny/=u;nz/=u;
    const wx=R[0]*nx+R[1]*ny+R[2]*nz,wy=R[3]*nx+R[4]*ny+R[5]*nz,wz=R[6]*nx+R[7]*ny+R[8]*nz;
    const ax=Math.abs(px),ay=Math.abs(py),az=Math.abs(pz);let v,p,q;
    if(az>=ax&&az>=ay){v=pz>0?1:6;p=px;q=py}else if(ax>=ay){v=px>0?3:4;p=py;q=pz}else{v=py>0?2:5;p=px;q=pz}
    let m=0;const nr=v===1?.115:.082;for(const s of NOK[v]){const e=Math.hypot(p-s[0],q-s[1]);if(e<nr+k){m=Math.max(m,Math.min(1,(nr+k-e)/(k*1.8)))}}
    const dif=Math.max(0,wx*L[0]+wy*L[1]+wz*L[2]),sp=Math.pow(Math.max(0,wx*Hv[0]+wy*Hv[1]+wz*Hv[2]),46)*(1-m)*.55,is=.36+.76*dif,g=(j*N+i)*4;
    for(let t=0;t<3;t++)a[g+t]=Math.min(255,(ana[t]*(1-m)+nok[t]*m)*is+255*sp);a[g+3]=255*kap}
  x.putImageData(im,0,0);return c}
const zarDon=(v,yon,ac,ek)=>{let R=mul(dZ(yon),YUZEY[v]);if(ac)R=mul(mul(dZ(ek),mul(dX(ac),dZ(-ek))),R);return mul(EGIM,R)};

/* ---------- Ses ---------- */
let AC,sesli=oku('kht-ses',true);
const sesAc=()=>{if(!sesli)return;try{AC??=new(window.AudioContext||window.webkitAudioContext);if(AC.state==='suspended')AC.resume()}catch{}};
function tik(f=1500,g=.5,t=0,sur=.05){if(!sesli||!AC||AC.state!=='running')return;const b=AC.createBuffer(1,AC.sampleRate*sur,AC.sampleRate),d=b.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=(Math.random()*2-1)*Math.pow(1-i/d.length,5);
  const s=AC.createBufferSource(),q=AC.createBiquadFilter(),v=AC.createGain(),z=AC.currentTime+t;s.buffer=b;q.type='bandpass';q.frequency.value=f;q.Q.value=2.2;v.gain.value=g*2.4;s.connect(q).connect(v).connect(AC.destination);s.start(z);
  const o=AC.createOscillator(),w=AC.createGain();o.frequency.value=f*.27;w.gain.setValueAtTime(g*.3,z);w.gain.exponentialRampToValueAtTime(.001,z+sur*1.5);o.connect(w).connect(AC.destination);o.start(z);o.stop(z+sur*1.6)}
const zarSes=()=>{[0,.17,.31,.42,.5,.56,.61].forEach((t,i)=>{tik(2300+Math.random()*900,.5-i*.055,t,.035);tik(2600+Math.random()*900,.4-i*.05,t+.035,.03)})};
const ezgi=l=>{if(!sesli||!AC||AC.state!=='running')return;l.forEach((f,i)=>{const o=AC.createOscillator(),g=AC.createGain(),t=AC.currentTime+i*.13;o.type='triangle';o.frequency.value=f;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(.16,t+.02);g.gain.exponentialRampToValueAtTime(.001,t+.5);o.connect(g).connect(AC.destination);o.start(t);o.stop(t+.55)})};

/* ---------- Oyun durumu ---------- */
let kok=null,cv=null,cx=null,ro=null,saat=null,M=null,G=null,g=null,T=null,zemin=null,Z=[],uc=[],secili=null,hedef=new Map(),surukle=null,yazi=null,sira=0,mesgul=false,kirli=false;
const $=i=>kok&&kok.getElementById(i),esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const DUR=Symbol(),bekle=ms=>{const s=sira;return new Promise((r,j)=>setTimeout(()=>s===sira&&kok?r():j(DUR),az?Math.min(ms,250):ms))};
const hataM=x=>{const m=x&&x.message||String(x||'');try{return typeof hataCevir==='function'?hataCevir(m):m}catch{return m}};
const calis=f=>Promise.resolve(f).catch(x=>{if(x!==DUR){mesgul=false;bildir(hataM(x));console.error(x)}});
const rast=()=>{const b=new Uint8Array(1);do crypto.getRandomValues(b);while(b[0]>251);return b[0]%6+1};
const ciz=()=>{if(!kirli){kirli=true;requestAnimationFrame(kare)}};
const rpc=(f,a)=>API.rpc(f,a||{});
/* Ağ değişince asılı kalan istek ekranı kilitlemesin: 9 sn'de geçici hata sayılır, yeniden denenir (hamle p_n ile korunur, iki kez işlenmez). */
const rpcZ=(f,a)=>new Promise((r,j)=>{const z=setTimeout(()=>{const x=new Error('İnternet bağlantısı kurulamadı.');x.gecici=true;j(x)},9000);rpc(f,a).then(v=>{clearTimeout(z);r(v)},x=>{clearTimeout(z);j(x)})});
/* Bağlantı kopunca masa kapanmaz; şerit çıkar, süre bitene kadar yeniden bağlanılır. */
function kopuk(v){if(!M)return;M.kop=v?(M.kop||0)+1:0;const e=$('kopS');if(e)e.hidden=!v}
/* Süren maçın izi: uygulama yeniden açılırsa oyuncu kendiliğinden masasına döner. Maç sürerken mağazasız güncelleme de bekletilir. */
const izYaz=id=>yaz('kht-mac',id?{id,kad:benKad(),z:Date.now()}:null),ertele=v=>{try{window.SO_GUNCEL_ERTELE&&window.SO_GUNCEL_ERTELE(v)}catch{}};
function boy(){if($('oyun').hidden||!M)return;const k=$('kap'),w=k.clientWidth,h=k.clientHeight-8;if(w<50||h<80)return;
  let W=Math.min(w-8,h/1.02),H=Math.min(h,W*1.3);if(h<W*1.02)H=h;W=Math.floor(Math.min(W,680));H=Math.floor(Math.min(H,W*1.3));
  if(g&&g.W===W&&g.H===H)return;g=olcu(W,H);cv.width=W*DPR;cv.height=H*DPR;cv.style.width=W+'px';cv.style.height=H+'px';
  T=takim(g);zemin=tuval(cv.width,cv.height);const x=zemin.getContext('2d');x.scale(DPR,DPR);tahtaCiz(x,g);Z.forEach(zarYer);ciz()}
const zarBoy=()=>Math.min(g.pw*1.28,(g.ih-2*g.uc)*.62,46);
function zarYer(z){const b=zarBoy(),X=(z.o?g.fs+3*g.pw:g.W/2+g.bar/2+3*g.pw),a=Math.min(b*1.34,(6*g.pw-b*1.35)/Math.max(1,z.n-1));z.x=X+(z.i-(z.n-1)/2)*a;z.y=g.H/2+z.sap*b*.12;z.res=null}
const easeO=t=>1-Math.pow(1-t,3);
function kare(t){kirli=false;if(!g||!M||$('oyun').hidden)return;let hareket=false;const x=cx;x.setTransform(1,0,0,1,0,0);x.drawImage(zemin,0,0);x.setTransform(DPR,0,0,DPR,0,0);
  if(yazi){x.save();x.font='700 '+Math.round(Math.min(g.pw*1.05,38))+'px "Kurul Display",sans-serif';x.textAlign='center';x.textBaseline='middle';const X=yazi.o?g.W/2+g.bar/2+3*g.pw:g.fs+3*g.pw;const lg=x.createRadialGradient(X,g.H/2,4,X,g.H/2,g.pw*3);lg.addColorStop(0,'rgba(14,10,18,.94)');lg.addColorStop(.55,'rgba(14,10,18,.72)');lg.addColorStop(1,'rgba(14,10,18,0)');x.save();x.translate(0,g.H/2);x.scale(1,.42);x.translate(0,-g.H/2);x.fillStyle=lg;x.fillRect(X-g.pw*3,g.H/2-g.pw*3,g.pw*6,g.pw*6);x.restore();x.shadowColor='#000';x.shadowBlur=9;x.fillStyle='#f1d48a';x.fillText(yazi.m,X,g.H/2);x.fillText(yazi.m,X,g.H/2);x.restore()}
  // hedef haneler
  if(secili!=null)for(const q of hedef.keys()){x.save();if(q===0){x.beginPath();x.roundRect(g.tx-1,g.H-g.ft*.87,g.tw+2,g.ft*.74,6);x.fillStyle='rgba(139,115,255,.5)';x.shadowColor='#a99bff';x.shadowBlur=12;x.fill();x.strokeStyle='#cfc6ff';x.lineWidth=2;x.stroke()}
    else{const k=q-1,X=g.kx(k),a=k<12?g.H-g.ft:g.ft,b=k<12?a-g.uc:a+g.uc,l=x.createLinearGradient(0,a,0,b);l.addColorStop(0,'rgba(139,115,255,.95)');l.addColorStop(1,'rgba(139,115,255,.25)');x.beginPath();x.moveTo(X-g.pw*.47,a);x.lineTo(X,b);x.lineTo(X+g.pw*.47,a);x.closePath();x.fillStyle=l;x.fill();x.strokeStyle='#d6ceff';x.lineWidth=1.5;x.stroke()}x.restore()}
  const s=G,cek=surukle&&surukle.oyn;let gs=s;
  if(cek){gs=Motor.kop(s);if(secili===25)gs.bar[0]--;else gs.p[secili-1]--}
  taslar(x,g,T,gs);
  // oynanabilir taşların ışığı
  if(M.faz==='oyna'&&!mesgul&&!cek){const L=new Set(M.yas.map(h=>h.f));for(const q of L){const n=q===25?s.bar[0]:s.p[q-1];if(n<1)continue;const[X,Y]=q===25?g.bary(0,n-1,n):g.yer(q-1,n-1,n),e=q===secili;
      x.beginPath();x.arc(X,Y,g.r+(e?1.500:.2),0,7);x.strokeStyle=e?'#fff':'#a99bff';x.lineWidth=e?3:2;x.shadowColor='#8b73ff';x.shadowBlur=e?16:9;x.stroke();x.shadowBlur=0}}
  if(secili!=null&&!cek)for(const q of hedef.keys())if(q){const k=q-1,n=Math.max(0,s.p[k]),v=s.p[k]===-1,[X,Y]=g.yer(k,v?0:n,n+1);x.beginPath();x.arc(X,Y,g.r*.92,0,7);x.setLineDash([4,3]);x.lineWidth=1.800;x.strokeStyle='#fff';x.stroke();x.setLineDash([])}
  // zarlar
  const zb=zarBoy();for(const z of Z){let p=1,y=0,X=z.x,Yy=z.y,im;const b=zb*1.64;
    if(z.t0!=null){p=Math.min(1,(t-z.t0)/z.sur);if(p<0)p=0;const e=easeO(p);y=Math.abs(Math.cos(p*PI*2.5))*Math.pow(1-p,1.6)*zb*1.5;X=z.bx+(z.x-z.bx)*e;Yy=z.by+(z.y-z.by)*e;
      if(p<1){hareket=true;im=zarBoya(Math.round(b*Math.min(DPR,1.7)),zarDon(z.v,z.yon+(1-e)*2,(1-e)*z.tur,z.ek),z.o)}else z.t0=null}
    if(!im)im=z.res??=zarBoya(Math.round(b*DPR),zarDon(z.v,z.yon,0,0),z.o);
    const kul=z.kul;x.save();x.globalAlpha=kul?.3:1;const q=zb*(1.05+y/zb*.2);x.drawImage(T.g,X-q+4+y*.25,Yy-q+7+y*.4,q*2,q*2);x.drawImage(im,X-b/2,Yy-b/2-y,b,b);x.restore()}
  // uçan taşlar
  uc=uc.filter(u=>{const p=Math.min(1,Math.max(0,(t-u.t0)/u.sur)),e=p<.5?2*p*p:1-Math.pow(-2*p+2,2)/2;tas(x,g,T,u.o,u.a[0]+(u.b[0]-u.a[0])*e,u.a[1]+(u.b[1]-u.a[1])*e-Math.sin(p*PI)*u.y,Math.sin(p*PI));if(p>=1){u.bit();return false}hareket=true;return true});
  if(cek)tas(x,g,T,0,surukle.x,surukle.y,1);
  if(hareket||uc.length)ciz()}
const ucur=(o,a,b,sur,y=g.r)=>new Promise((r,j)=>{const s=sira;uc.push({o,a,b,y,sur:az?1:sur,t0:performance.now(),bit:()=>s===sira?r():j(DUR)});ciz()});
const sayYer=(s,o,q,ek)=>{if(q===25){const n=s.bar[o]+ek;return g.bary(o,n-1,n)}if(q===0)return g.top(o,s.off[o]+ek-1);const k=Motor.ix(o,q),v=s.p[k]*(o?-1:1),n=v<0?1:v+ek;return g.yer(k,n-1,Math.max(1,n))};
async function yurut(o,h,bas){const i=o?-1:1,a=bas||sayYer(G,o,h.f,0);if(!bas)tik(1100,.25);
  if(h.f===25)G.bar[o]--;else G.p[Motor.ix(o,h.f)]-=i;M.S=Motor.oyna(M.S,o,h);
  const b=sayYer(G,o,h.t,1);await ucur(o,a,b,bas?90:300,bas?0:g.r*1.200);
  if(h.t===0){G.off[o]++;tik(900,.5,0,.07)}else{const k=Motor.ix(o,h.t);let kir=false;if(G.p[k]===-i){G.p[k]=0;kir=true}G.p[k]+=i;tik(kir?1900:1450,kir?.8:.5);
    if(kir){soyle(o?'Taşın kırıldı':'Taşı kırdın');await ucur(1-o,b,sayYer(G,1-o,25,1),340,g.r*2);G.bar[1-o]++;tik(800,.4)}}
  panel();ciz()}


let bt=0;function bildir(m){const e=$('tst');if(!e)return;e.textContent=m;e.classList.add('ac');clearTimeout(bt);bt=setTimeout(()=>e.classList.remove('ac'),3600)}

/* ---------- Ortak tur parçaları (antrenman ve gerçek rakip) ---------- */
const soyle=m=>{const e=$('canli');if(e)e.textContent=m};
const net=()=>!!M&&M.mod==='net';
function panel(){if(!M||!G||!$('s0'))return;$('s0').textContent=M.skor[0];$('s1').textContent=M.skor[1];
  const p=o=>Motor.pip(G,o)+' hane'+(G.off[o]?' · '+G.off[o]+' toplandı':'');$('bp').textContent=p(0);$('rp').textContent=M.faz==='bekliyor'?'Masan açık, sıradaki oturan rakibin':p(1);
  $('k0').classList.toggle('pas',M.o!==0&&M.faz!=='bekliyor');$('k1').classList.toggle('pas',M.o!==1);
  const a=$('ana'),b=$('geri'),f=M.faz,iz=M.izle;$('alt').hidden=iz;$('syP').hidden=!iz||!M.j||!Array.isArray(M.j.seyirci)||M.faz==='bitti';if(iz)return;
  b.hidden=!(f==='oyna'||f==='onay'||f==='bekliyor');$('alt').classList.toggle('tek',b.hidden);b.textContent=f==='bekliyor'?'Masayı kapat':'Geri al';b.disabled=f!=='bekliyor'&&(!M.gec.length||mesgul);
  a.disabled=f!=='bekliyor'&&(mesgul||!(f==='zar'||f==='onay'));
  a.textContent=f==='bekliyor'?'Oyuncu davet et':f==='zar'?'Zar at':f==='onay'?'Hamleyi onayla':f==='oyna'?'Taşını oyna':f==='acilis'?'Açılış zarı atılıyor':f==='gele'?'Gele, oynayacak yer yok':f==='gonder'?'Hamlen gönderiliyor':M.oto?'Süre doldu, taşın oynatılıyor':'Sıra rakipte'}
const faz=f=>{M.faz=f;panel();ciz()};
function halka(){if(!$('k0'))return;for(const o of[0,1]){const e=$('k'+o).firstElementChild,v=M&&M.o===o&&!['acilis','bitti','bekliyor'].includes(M.faz)?M.sure/45*100:0;e.style.setProperty('--s',v);e.style.setProperty('--h',M&&M.sure<11?'var(--al)':'var(--ink2)')}}
function zarKoy(l,o,at){const now=performance.now();Z=l.map((v,i)=>{const z={v,o,i,n:l.length,sap:(i%2?1:-1)*.6,yon:(Math.random()-.5)*.7,ek:Math.random()*6,tur:9+Math.random()*4,sur:850+i*90};if(g)zarYer(z);if(at&&!az&&g){z.t0=now;z.bx=o?-30:g.W+30;z.by=o?g.H*.2:g.H*.86}return z});ciz()}
async function zarGoster(a,b,o){yazi=null;zarKoy([a,b],o,true);zarSes();await bekle(1020);
  if(a===b){const e=Z.map(z=>z.yon);zarKoy([a,a,a,a],o,false);Z.forEach((z,i)=>z.yon=e[i%2]+(i>1?.2:0))}yazi={m:Motor.ad(a,b),o};soyle((o?'Rakip: ':'Zarın: ')+yazi.m);ciz()}
const kullan=d=>{const i=M.z.indexOf(d);if(i>=0)M.z.splice(i,1);const z=Z.find(z=>!z.kul&&z.v===d);if(z)z.kul=true};
async function acilisZari(a,b){yazi=null;uc=[];zarKoy([a],0,true);const k=Z;zarKoy([b],1,true);Z=k.concat(Z);zarSes();await bekle(1500)}
async function acilisSonuc(a,b){Z=Z.filter(z=>z.o===(a>b?0:1));const y=yazi={m:(a>b?M.ad[0]==='Sen'?'Sen başlıyorsun':M.kisa[0]+' başlıyor':M.kisa[1]+' başlıyor'),o:a>b?1:0};ciz();await bekle(1300);if(yazi===y)yazi=null}
async function benZar(){if(M.faz!=='zar'||mesgul||M.izle)return;mesgul=true;panel();
  if(net()){M.zarN=M.n;await zarGoster(M.zr[0],M.zr[1],0)}else{M.zr=[rast(),rast()];await zarGoster(M.zr[0],M.zr[1],0)}
  M.z=Motor.zarlar(...M.zr);M.gec=[];M.yol=[];M.bas=Motor.kop(M.S);mesgul=false;return benDevam()}
function benDevam(){M.yas=Motor.yasal(M.S,0,M.z);secili=null;hedef=new Map();
  if(M.yas.length){if(M.yas.every(h=>h.f===25))sec(25);return faz('oyna')}
  return M.gec.length?faz('onay'):gele()}
function sec(q){secili=q;hedef=new Map();(function git(s,f,z,y){for(const h of Motor.yasal(s,0,z)){if(h.f!==f)continue;const n=y.concat(h);if(!hedef.has(h.t)||hedef.get(h.t).length>n.length)hedef.set(h.t,n);
    if(h.t){const r=z.slice();r.splice(r.indexOf(h.d),1);if(r.length)git(Motor.oyna(s,0,h),h.t,r,n)}}})(M.S,q,M.z,[]);ciz()}
async function benOyna(yol,bas){mesgul=true;secili=null;panel();for(const h of yol){M.gec.push({S:Motor.kop(M.S),z:M.z.slice(),y:M.yol.slice()});M.yol.push([h.f,h.d]);kullan(h.d);await yurut(0,h,bas);bas=null}
  mesgul=false;if(M.S.off[0]===15)return net()?gonder():elBitti(0);benDevam()}
function geriAl(){if(mesgul||!M.gec.length||!['oyna','onay'].includes(M.faz))return;const s=M.gec.pop();M.S=s.S;G=Motor.kop(s.S);M.z=s.z;M.yol=s.y;Z.forEach(z=>z.kul=true);for(const d of M.z){const z=Z.find(z=>z.kul&&z.v===d);if(z)z.kul=false}tik(1000,.3);benDevam()}
const onayla=()=>{if(M.faz!=='onay'||mesgul)return;return net()?gonder():(M.ih=0,tur(1))};

/* ---------- Antrenman: bilgisayara karşı, telefonda döner, tabloya yazılmaz ---------- */
async function gele(){faz('gele');yazi={m:'Gele',o:M.o};ciz();tik(300,.4,0,.12);await bekle(1500);if(!net())return tur(1-M.o)}
async function tur(o){M.o=o;M.zr=null;M.z=[];M.gec=[];M.yol=[];M.bas=Motor.kop(M.S);M.sure=45;M.oto=false;secili=null;halka();
  if(!o)return faz('zar');faz('rakip');await bekle(650);M.zr=[rast(),rast()];M.z=Motor.zarlar(...M.zr);await zarGoster(...M.zr,1);await bekle(450+Math.random()*500);
  const y=Motor.sec(M.S,1,M.z,M.sv);if(!y.length)return gele();for(const h of y){kullan(h.d);await yurut(1,h);await bekle(170)}
  return M.S.off[1]===15?elBitti(1):(await bekle(350),tur(0))}
async function sureDoldu(){M.ih++;M.oto=true;if(M.ih>=3)return macBitti(1,'Üç kez üst üste süren doldu.');secili=null;surukle=null;balon(0,'Süre doldu');mesgul=true;if(M.faz==='zar'){M.zr=[rast(),rast()];M.z=Motor.zarlar(...M.zr);await zarGoster(...M.zr,0)}faz('rakip');
  const y=Motor.sec(M.S,0,M.z,1);if(!y.length&&!M.gec.length){mesgul=false;return gele()}for(const h of y){kullan(h.d);await yurut(0,h);await bekle(150)}mesgul=false;return M.S.off[0]===15?elBitti(0):tur(1)}
async function elBasla(){sira++;uc=[];Z=[];yazi=null;secili=null;mesgul=false;M.S=Motor.yeni();G=Motor.kop(M.S);M.bas=M.S;M.o=-1;M.sure=45;M.gec=[];faz('acilis');halka();kapa();await bekle(350);
  let a,b;do{a=rast();b=rast();await acilisZari(a,b)}while(a===b);await acilisSonuc(a,b);return tur(a>b?0:1)}
function elBitti(o){const mars=!M.S.off[1-o];M.skor[o]+=mars?2:1;panel();if(M.skor[o]>=M.hd)return macBitti(o,mars?'Mars ile bitti.':'');M.faz='bitti';panel();halka();ezgi(o?[392,330]:[523,659,784]);
  sayfa(`<h2>${o?(mars?'Mars oldun':'Eli kaybettin'):(mars?'Mars yaptın':'Eli aldın')}</h2><p>${mars?'Mars iki sayı yazar. ':''}Maç ${M.hd} sayıda biter.</p>${skr()}`,[['Sonraki el',()=>calis(elBasla()),1],['Maçı bitir',()=>salon()]],1)}
function macBitti(o,n){sira++;mesgul=false;M.faz='bitti';panel();halka();ezgi(o?[392,330,262]:[523,659,784,1047]);const m=M;
  sayfa(`<h2>${o?'Maçı kaybettin':'Maçı kazandın'}</h2><p>${esc(n||'')} Bilgisayara karşı maçlar tabloya yazılmaz.</p>${skr()}`,[['Yeniden oyna',()=>antrenman(m.sv,m.hd,m.bekle),1],[m.bekle?'Odana dön':'Salona dön',()=>salon()]],1)}
/* bekle: odası rakip beklerken oynuyor (oyun_salonu.js odayı izler, biri oturunca gerçek masaya geçirir) */
function antrenman(sv,hd,bekle){sira++;M={mod:'bot',bekle:!!bekle,sv,hd,skor:[0,0],ih:0,sure:45,faz:'acilis',gec:[],yol:[],z:[],S:Motor.yeni(),o:-1,izle:false,ad:['Sen',BOT[sv].a],kisa:['Sen','Rakip'],kad:[benKad(),null]};G=Motor.kop(M.S);Z=[];masaAc();calis(elBasla())}
const skr=()=>`<div class="skr"><div>${yuzH(M.kad[0],M.ad[0])}<small>${esc(M.ad[0])}</small></div><span class="d">${M.skor[0]} – ${M.skor[1]}</span><div>${yuzH(M.kad[1],M.ad[1])}<small>${esc(M.ad[1])}</small></div></div>`;

/* ---------- Gerçek rakip: zar, hamle denetimi, süre ve sıra sunucudadır ----------
   Sunucu masanın son olaylarını (gunluk) numarasıyla (n) verir; ekran sırayla canlandırır, sonunda sunucunun konumuna yerleşir. */
const yon=o=>M.ben===1?1-o:o;
const cevir=k=>{if(!k||k.length<28)return Motor.yeni();const p=k.slice(0,24),b=k.slice(24);return M.ben===1?{p:p.map((_,i)=>-p[23-i]||0),bar:[b[1],b[0]],off:[b[3],b[2]]}:{p,bar:[b[0],b[1]],off:[b[2],b[3]]}};
function netAc(j){if(yeniMi()&&j.durum==='bekliyor'){KHT.kapat();return SALON.oda(j)}syI='';sira++;uc=[];Z=[];yazi=null;secili=null;mesgul=false;const iz=j.ben==null;
  M={mod:'net',id:j.id,hd:j.hedef,ben:iz?0:j.ben,izle:iz,skor:[0,0],sure:45,faz:'bekliyor',gec:[],yol:[],z:[],S:Motor.yeni(),o:-1,n:-1,j:null,sozZ:null,kur:-1,ad:['',''],kisa:['',''],kad:[null,null]};G=Motor.kop(M.S);M.kS=M.S;kimler(j);masaAc();netAl(j);kanalAc(j.id)}
function kimler(j){const x=[j.a,j.b],a=x[M.ben],b=x[1-M.ben];M.ad=[M.izle?a&&a.ad||'':'Sen',b?b.ad:'Rakip bekleniyor'];M.kad=[a&&a.kad,b&&b.kad];M.kisa=M.ad.map((t,i)=>i===0&&!M.izle?'Sen':t.split(' ')[0])}
function netAl(j){if(!net()||!j||j.id!==M.id)return;if(M.j&&(j.n<M.j.n||(M.j.durum!=='bekliyor'&&j.durum==='bekliyor')))return;const ilk=!M.j,eski=M.j&&M.j.b;M.j=j;M.son=performance.now()+(j.kalan||0)*1000;if(j.durum==='oyunda'&&!M.izle)izYaz(j.id);
  if(ilk||!eski!==!j.b){kimler(j);kisiYaz()}msGel();sozAl(j);seyirAl(j);$('iz').textContent=j.izleyen?j.izleyen+' izleyen':'';
  if(j.durum==='bekliyor'){M.o=-1;return faz('bekliyor')}
  if(j.durum==='iptal'){if(M.faz!=='bitti'){M.faz='bitti';sayfa('<h2>Masa kapandı</h2><p>Bir süre kimse oturmadığı için masa kapandı.</p>',[['Salona dön',()=>salon(),1]],1)}return}
  calis(netIsle())}
async function netIsle(){if(M.isl)return;const m=M;m.isl=true;try{for(;;){while(mesgul&&!m.anim)await bekle(60);const j=m.j,ye=j.gunluk.filter(x=>x.n>m.n);
    if(m.kur<0||ye.length>4||(ye[0]&&ye[0].n>m.n+1)||(document.hidden&&ye.length)||(!ye.length&&m.n!==j.n)){m.n=j.n;m.zarN=-1;await yerles(j);continue}
    if(!ye.length){if(m.kur===j.n)break;await yerles(j);continue}
    m.anim=true;mesgul=true;secili=null;surukle=null;panel();await girdi(ye[0]);m.n=ye[0].n;mesgul=false;m.anim=false}}finally{m.isl=false;m.anim=false}}
async function girdi(x){const o=yon(x.o);
  if(x.t==='el'){const z=M.ben===1?[x.z[1],x.z[0]]:x.z;M.kS=M.S=Motor.yeni();G=Motor.kop(M.S);M.o=-1;faz('acilis');halka();await acilisZari(z[0],z[1]);return acilisSonuc(z[0],z[1])}
  if(x.t==='h'){const benim=o===0&&!M.izle&&!x.oto&&M.gonderdi;if(o===0)M.gonderdi=false;
    if(!benim){M.S=Motor.kop(M.kS);G=Motor.kop(M.kS);M.o=o;M.oto=!!x.oto&&o===0&&!M.izle;M.faz='rakip';panel();if(x.oto)balon(o,'Süre doldu');
      if(M.zarN!==x.n-1)await zarGoster(x.z[0],x.z[1],o);M.z=Motor.zarlar(...x.z);Z.forEach(z=>z.kul=false);
      if(!x.h.length){yazi={m:'Gele',o};soyle('Gele');tik(300,.4,0,.12);ciz();await bekle(1300)}
      for(const[f,t,d]of x.h){kullan(d);await yurut(o,{f,t,d});await bekle(130)}}
    let s=M.kS;for(const[f,t,d]of x.h)s=Motor.oyna(s,o,{f,t,d});M.kS=s;M.S=Motor.kop(s);G=Motor.kop(s);panel();ciz();return}
  if(x.t==='bit'){M.skor=[x.skor[M.ben],x.skor[1-M.ben]];panel();if(Math.max(...M.skor)>=M.hd)return;ezgi(o?[392,330]:[523,659,784]);
    const e=$('ilan');e.innerHTML=`<b class="d">${M.izle?esc(M.kisa[o])+(x.mars?' mars yaptı':' eli aldı'):o?(x.mars?'Mars oldun':'Eli kaybettin'):x.mars?'Mars yaptın':'Eli aldın'}</b><span>${M.skor[0]} – ${M.skor[1]}</span>`;e.classList.add('ac');await bekle(2200);e.classList.remove('ac')}}
async function yerles(j){M.kur=j.n;M.kS=cevir(j.konum);M.S=Motor.kop(M.kS);G=Motor.kop(M.kS);M.bas=M.S;M.skor=[j.skor[M.ben],j.skor[1-M.ben]];M.gec=[];M.yol=[];M.oto=false;secili=null;surukle=null;mesgul=false;
  if(j.durum==='bitti')return netBitti(j);M.o=yon(j.sira);M.zr=j.zar;M.z=Motor.zarlar(...j.zar);M.faz1=performance.now();halka();
  if(M.o===0&&!M.izle){Z=Z.filter(z=>z.o===1);tik(1200,.35);tik(1600,.35,.12);return faz('zar')}
  faz('rakip');if(M.zarN!==j.n){M.zarN=j.n;await zarGoster(j.zar[0],j.zar[1],M.o)}}
async function gonder(){const m=M,h=m.yol.map(x=>x.slice()),n=m.n;mesgul=true;faz('gonder');m.gonderdi=true;
  for(let i=0;;i++){try{const j=await rpcZ('kht_oyna',{p_masa:m.id,p_n:n,p_hamle:h});if(M!==m||!kok)return;kopuk(0);mesgul=false;return netAl(j)}
    catch(x){if(M!==m||!kok)return;const gc=x&&x.gecici;if(gc)kopuk(1);if(gc&&m.son>performance.now()){await bekle(Math.min(700*(i+1),3000));continue}
      mesgul=false;m.gonderdi=false;if(!gc)bildir(hataM(x));m.kur=-1;m.n=-1;return tazele()}}}
let tz=false,tzS=0,tzN=0;
async function tazele(zorla){if(!net()||(tz&&zorla!==true))return;const m=M,no=++tzN;tz=true;tzS=performance.now();
  try{const j=await rpcZ('kht_masa',{p_masa:m.id});if(M===m&&kok){kopuk(0);netAl(j)}}
  catch(x){if(M===m&&kok&&no===tzN){if(x&&x.gecici||(!m.izle&&!/bulunamadı|izleyiciye kapalı|henüz açılmadı/i.test(hataM(x))))kopuk(1);else{bildir(hataM(x));if(!m.j)salon()}}}
  finally{if(no===tzN)tz=false}}
let kanal=null,bagli=false,kt=0;
function kanalKapat(){try{if(kanal)API.realtimeClient.removeChannel(kanal)}catch{}kanal=null;bagli=false;clearTimeout(kt)}
function kanalAc(ad){kanalKapat();let sb;try{sb=API.realtimeClient}catch{}if(!sb||typeof sb.channel!=='function')return;const an='yayin:kht:'+ad,ch=sb.channel('kht-'+ad+'-'+Math.random().toString(36).slice(2,8)),gec=()=>{clearTimeout(kt);kt=setTimeout(()=>net()?tazele():salonAl(),net()?60:600+Math.random()*1500)};
  ['INSERT','UPDATE'].forEach(v=>ch.on('postgres_changes',{event:v,schema:'public',table:'canli_sinyal',filter:'anahtar=eq.'+an},gec));kanal=ch;ch.subscribe(d=>{if(kanal===ch){const y=d==='SUBSCRIBED';if(y&&!bagli&&net())tazele();bagli=y}})}
function netBitti(j){kopuk(0);if(!M.izle)izYaz();ertele(false);M.faz='bitti';M.o=-1;panel();halka();const o=yon(j.kazanan),kay=o===1&&!M.izle,N={sure:M.izle?'Rakibin süresi üç kez doldu.':o?'Üç kez üst üste süren doldu.':'Rakibinin süresi üç kez üst üste doldu.',pes:M.izle?esc(M.kisa[1-o])+' masadan kalktı.':o?'Masadan kalktın.':'Rakibin masadan kalktı.',oyun:''}[j.neden]||'';
  ezgi(kay?[392,330,262]:[523,659,784,1047]);const rk=M.kad[1],hd=M.hd,p=M.izle?'':j.sayilir?(o?' Bu maçtan puan yok.':` Tabloya ${hd} puan yazıldı.`):' Bu maç tabloya yazılmadı; çok kısa sürdü ya da bugünkü üç maç hakkınız doldu.';
  sayfa(`<h2>${M.izle?esc(M.kisa[o])+' kazandı':o?'Maçı kaybettin':'Maçı kazandın'}</h2><p>${N}${p}</p>${skr()}${!M.izle&&j.seyirci&&j.seyirci.length?`<div class="syO"><b>İzleyenler ne dedi?</b><br>${syH(j.seyirci.slice(-12)).join('<br>')}</div>`:''}`,M.izle?[['Salona dön',()=>salon(),1]]:[['Rövanş iste',()=>calis(rovans(rk,hd)),1],['Salona dön',()=>salon()]],1)}
async function rovans(kad,hd){const iz=!M||!M.j||M.j.izlenir!==false;const s=await rpc('kht_salon'),d=(s.davet||[]).find(x=>x.kim&&x.kim.kad===kad);netAc(d?await rpc('kht_katil',{p_masa:d.masa}):yeniMi()?await rpc('kht_oda_ac',{p_hedef:hd,p_davetli:true,p_izlenir:iz,p_ad:'Rövanş'}).then(j=>rpc('kht_davet_et',{p_masa:j.id,p_kad:kad}).then(()=>rpc('kht_masa',{p_masa:j.id}))):await rpc('kht_ac',{p_hedef:hd,p_davetli:true,p_kad:kad}));bildir(d?'Rövanş başladı.':'Rakibine rövanş daveti gitti.')}
function sozAl(j){const l=j.soz||[],en=l.reduce((a,x)=>Math.max(a,+x.z),0);if(M.sozZ==null){M.sozZ=en;return}for(const x of l)if(+x.z>M.sozZ){if(x.o==null)seyirci(x);else if(!yazili()||!M.j.yazi.slice(-4).some(y=>y.k===x.o&&y.m===SOZ[x.k]))balon(yon(x.o),SOZ[x.k]||'')}M.sozZ=Math.max(M.sozZ,en)}
/* Seyirci sohbeti ve tepkiler: yazılar yalnız izleyenlere gelir; oyuncular maç bitince okur (sunucu ayırır). */
const TEP=['Alkış','Vay be','Güldüm','Çay ver'];let syI='';
const syH=l=>l.map(x=>`<b>${esc(x.ad)}</b> ${esc(x.m)}`);
function seyirAl(j){if(!M.izle||!Array.isArray(j.seyirci)||!$('syL'))return;const im=JSON.stringify([j.id,j.tepki,j.seyirci]);if(im===syI)return;syI=im;const L=$('syL'),dip=L.scrollHeight-L.scrollTop-L.clientHeight<40;
  $('syT').innerHTML=TEP.map((a,i)=>`<button type="button" data-tp="${i}">${a} <span>${(j.tepki||[])[i]||''}</span></button>`).join('');L.innerHTML=j.seyirci.length?syH(j.seyirci).map((h,i)=>`<button type="button" data-sy="${i}">${h}</button>`).join(''):'<p class="bosM">İlk sözü sen söyle.</p>';if(dip)L.scrollTop=1e6}
function syBas(x){const b=x.target.closest('button');if(!b||!net()||!M.j)return;const m=M;if(b.dataset.tp){const i=+b.dataset.tp;return rpc('kht_tepki',{p_masa:m.id,p_kod:i}).then(v=>{if(M===m&&v){m.j.tepki=v;seyirAl(m.j)}},e=>bildir(hataM(e)))}
  if(b.dataset.sy){const s=m.j.seyirci[+b.dataset.sy];if(!s||s.kad===benKad())return;return yaziSor(s,'seyirci sohbetinde')}}
function yaziSor(s,yer){const m=M,ned=[['hakaret','Hakaret, küfür'],['taciz','Taciz, tehdit'],['nefret','Nefret söylemi'],['spam','Spam, reklam']];
    sayfa(`<h2>${esc(s.ad)}</h2><p>“${esc(s.m)}”</p>`,[...ned.map(([k,a])=>['Şikâyet et: '+a,()=>rpc('sikayet_et',{p_tur:'oyuncu',p_id:null,p_kad:s.kad,p_neden:k,p_aciklama:'Oyun Salonu, tavla '+yer+' (masa '+m.id+') şunu yazdı: '+s.m}).then(()=>bildir('Şikâyetin yönetime gitti.'),e=>bildir(hataM(e)))]),['Bu oyuncuyu engelle',()=>rpc('engelle',{p_kad:s.kad}).then(()=>{bildir('Artık yazdıklarını görmezsin.');syI='';tazele(true)},e=>bildir(hataM(e)))],['Vazgeç']])}
function syYaz(x){x.preventDefault();const g=$('syG'),t=g.value.trim();if(!t||!net()||g.disabled)return;const m=M;$('syB').disabled=true;rpc('kht_seyirci_yaz',{p_masa:m.id,p_metin:t}).then(()=>{if(M!==m||!kok)return;g.value='';$('syL').scrollTop=1e6;return tazele()},e=>bildir(hataM(e))).finally(()=>{if($('syB'))$('syB').disabled=false})}
/* ---------- Masa sohbeti: yalnız iki oyuncu görür. Yeni yazı rakibin adının yerinde belirir, tahtanın önüne hiçbir şey gelmez. ---------- */
let msG=0,msI=0,msO=0,msY=false,msV=0,msH='';
const ZIL='<svg class="i"><path d="M5 15v-5a6 6 0 0112 0v5l2 2H3zM9 20h4"/></svg>',ZILY='<svg class="i"><path d="M5 15v-5a6 6 0 0112 0v5l2 2H3zM9 20h4M3 3l16 16"/></svg>';
const yazili=()=>net()&&!M.izle&&!!M.j&&Array.isArray(M.j.yazi);
const msOku=()=>{const s=M.j.yazi.reduce((a,m)=>Math.max(a,m.id),msG);if(s!==msG){msG=s;yaz('kht-ms',{m:M.id,g:s})}};
function msSayi(){const e=$('sozN'),b=$('soz');if(!e||!b)return;const v=yazili(),n=v?M.j.yazi.filter(m=>m.id>msG&&m.k!==M.ben).length:0;e.hidden=!n;e.textContent=n>9?'9+':n;b.setAttribute('aria-label',v?'Masa sohbeti'+(n?', '+n+' yeni yazı':''):'Söz söyle')}
function msGel(){if(yazili()){const son=M.j.yazi.reduce((a,m)=>Math.max(a,m.id),0);
    if(msO!==M.id){const s=oku('kht-ms',null);msO=M.id;msG=s&&s.m===M.id?s.g:0;msI=son}
    else{const y=M.j.yazi.filter(m=>m.id>msI&&m.k!==M.ben);msI=Math.max(msI,son);if($('msL'))msOku();else if(y.length&&!oku('kht-ms-sus',false)){const m=y[y.length-1];balon(1,m.m,true);soyle(M.kisa[1]+': '+m.m)}}}
  msCiz();msSayi()}
function msAc(){if(!yazili())return;msOku();msSayi();$('b1').classList.remove('ac');zorunlu=false;msH='';const sus=oku('kht-ms-sus',false)===true,K=$('kagit');K.className='kagit ms';
  K.innerHTML=`<div class="msK"><h2 id="msT">Masa sohbeti</h2><button type="button" class="msr" id="msR" hidden></button><button type="button" id="msS"></button><button type="button" id="msX" aria-label="Sohbeti kapat"><svg class="i"><path d="M5 5l12 12M17 5L5 17"/></svg></button></div><div id="msL" tabindex="0" aria-live="polite" aria-label="Yazılar"></div><div id="msH">${SOZ.map((s,i)=>`<button type="button" data-hz="${i}">${s}</button>`).join('')}</div><form id="msF"><input id="msM" maxlength="140" placeholder="Rakibine yaz" aria-label="Rakibine yaz" autocomplete="off" enterkeyhint="send"><button type="submit" aria-label="Gönder"><svg class="i"><path d="M4 11h14M12 5l6 6-6 6"/></svg></button></form><p id="msN">Yalnız ikiniz görürsünüz. Şikâyet için yazıya dokun.</p>`;
  const zil=v=>{const b=$('msS');b.innerHTML=v?ZILY:ZIL;b.setAttribute('aria-pressed',v);b.setAttribute('aria-label','Yeni yazılar ekranda belirmesin')};zil(sus);
  $('msS').onclick=()=>{const v=oku('kht-ms-sus',false)!==true;yaz('kht-ms-sus',v);zil(v);bildir(v?'Yeni yazılar oyun sırasında belirmez. Sayısını sohbet düğmesinde görürsün.':'Yeni yazılar oyun sırasında belirir.')};
  $('msX').onclick=$('msR').onclick=kapa;$('msF').onsubmit=x=>{x.preventDefault();const g=$('msM'),t=g.value.trim();if(!t||msY)return;g.value='';msGon(t).then(v=>{const z=$('msM');if(!v&&z&&!z.value)z.value=t})};
  $('msF').lastChild.addEventListener('mousedown',x=>x.preventDefault());   // klavye gönderince kapanmasın
  $('msH').onclick=x=>{const b=x.target.closest('[data-hz]');if(!b)return;const i=+b.dataset.hz,id=M.id;msGon(SOZ[i]).then(v=>{if(v)rpc('kht_soz',{p_masa:id,p_kod:i}).catch(()=>{})})};
  $('msL').onclick=x=>{const b=x.target.closest('[data-ms]'),m=b&&yazili()&&M.j.yazi.find(y=>y.id===+b.dataset.ms);if(m)yaziSor(m,'masadaki yazışmada')};
  $('perde').hidden=false;msV=window.visualViewport?visualViewport.height:innerHeight;msCiz();$('msL').scrollTop=1e6}
function msGon(t){if(msY||!yazili())return Promise.resolve(false);const m=M;msY=true;return rpc('kht_masa_yaz',{p_masa:m.id,p_metin:t}).then(()=>{if(M===m&&kok){if($('msL'))$('msL').scrollTop=1e6;tazele(true)}return true},x=>{bildir(hataM(x));return false}).finally(()=>{msY=false})}
function msCiz(){const l=$('msL');if(!l)return;if(!yazili())return M&&M.j&&M.j.durum==='bitti'?0:kapa();
  const h=M.j.yazi.map(m=>m.k===M.ben?`<div class="mz bn">${esc(m.m)}</div>`:`<button type="button" class="mz" data-ms="${m.id}"><b>${esc(m.ad)}</b>${esc(m.m)}</button>`).join('')||'<p>Henüz yazı yok. İlk sözü sen söyle.</p>';
  if(h!==msH){const dip=l.scrollHeight-l.scrollTop-l.clientHeight<60;msH=h;l.innerHTML=h;if(dip)l.scrollTop=1e6}msSira()}
function msSira(){const r=$('msR');if(!r)return;const s=M.o===0&&['zar','oyna','onay'].includes(M.faz);r.hidden=!s;$('msT').hidden=s;if(s)r.textContent=`Sıra sende, ${Math.ceil(M.sure)} sn. Oyuna dön`}
/* Klavye açılınca sohbet penceresi klavyenin üstüne sığar */
function klavye(){if(!kok)return;const v=window.visualViewport,l=$('msL'),p=$('perde');if(!v)return;$('govde').classList.toggle('klv',!!l&&msV-v.height>120);const f=innerHeight-v.height-v.offsetTop,a=!!l&&f>90;p.style.bottom=a?f+'px':'';p.style.top=a?v.offsetTop+'px':'';if(l)l.scrollTop=1e6}
let st=0;function seyirci(x){const e=$('seyir');e.textContent=x.ad+': '+(SOZ[x.k]||'');e.classList.add('ac');clearTimeout(st);st=setTimeout(()=>e.classList.remove('ac'),3200)}

/* ---------- Dokunma ve sürükleme ---------- */
function hane(X,Y){const w=g.W/2;if(Y>g.H-g.ft&&X>g.tx-6)return 0;if(Math.abs(X-w)<g.bar/2+2)return 25;let c=X<w?(X-g.fs)/g.pw:(X-w-g.bar/2)/g.pw+6;c=Math.max(0,Math.min(11,Math.floor(c)));return(Y>g.H/2?11-c:c+12)+1}
const nk=x=>{const r=cv.getBoundingClientRect();return[(x.clientX-r.left)*g.W/r.width,(x.clientY-r.top)*g.H/r.height]};
function dokunma(){
  cv.onpointerdown=x=>{sesAc();if(!M||!g||mesgul||M.izle)return;if(M.faz==='zar')return calis(benZar());if(M.faz!=='oyna')return;const[X,Y]=nk(x),q=hane(X,Y);
    if(secili!=null&&hedef.has(q))return calis(benOyna(hedef.get(q)));
    if(M.yas.some(h=>h.f===q)){const ayni=secili===q;sec(q);surukle={x:X,y:Y,bx:X,by:Y,ayni,par:x.pointerType==='touch'?g.r*1.5:0};try{cv.setPointerCapture(x.pointerId)}catch{}}
    else{if(secili!=null&&!M.yas.every(h=>h.f===25))secili=null;ciz()}};
  cv.onpointermove=x=>{if(!surukle)return;const[X,Y]=nk(x);if(Math.hypot(X-surukle.bx,Y-surukle.by)>7)surukle.oyn=true;surukle.x=X;surukle.y=Y-(surukle.oyn?surukle.par:0);if(surukle.oyn)ciz()};
  cv.onpointerup=()=>{const s=surukle;surukle=null;if(!s||secili==null||mesgul)return;
    if(s.oyn){let q=hane(s.x,s.y);if(!hedef.has(q)&&hedef.has(0)&&s.y>g.H-g.ft-g.r)q=0;if(hedef.has(q))return calis(benOyna(hedef.get(q),[s.x,s.y]))}
    else if(s.ayni&&hedef.size){const l=[...hedef.values()].filter(y=>y.length===1).sort((a,b)=>b[0].d-a[0].d);if(l[0])return calis(benOyna(l[0]))}ciz()};
  cv.onpointercancel=()=>{surukle=null;ciz()}}

/* ---------- Yüzler: oyuncunun kendi karakteri ---------- */
const benKad=()=>{try{return D.durum.profil.kad}catch{return''}};
const yuzH=(kad,ad)=>`<span class="yuz" data-kad="${esc(kad||'')}" aria-hidden="true">${esc((ad==='Sen'?benKad():ad||'?').trim().charAt(0).toLocaleUpperCase('tr'))}</span>`;
async function yuzler(){if(!kok)return;const l=[...kok.querySelectorAll('.yuz[data-kad]:not([data-kad=""]):not([data-t])')];if(!l.length)return;l.forEach(x=>x.dataset.t=1);
  try{await kimlikYukle([...new Set(l.map(x=>x.dataset.kad))])}catch{return}
  for(const x of l){const k=kimlik(x.dataset.kad),a=k&&k.avatar;try{if(window.KRK&&KRK.kodMu(a))KRK.mini(a).then(u=>{const i=new Image();i.alt='';i.src=u;x.textContent='';x.append(i)},()=>{});else if(a)x.innerHTML=portreSvg(a,{ad:x.dataset.kad})}catch{}}}

/* ---------- Pencereler ---------- */
const BOT=[{a:'Çırak Mert',u:'Çırak',s:'Yeni öğreniyor'},{a:'Kalfa Yusuf',u:'Kalfa',s:'İyi oynar'},{a:'Usta Kemal',u:'Usta',s:'Hata affetmez'}];
const SOZ=['Hayırlı oyunlar','Güzel zar','Kapı aldın yine','Zar tutuyorsun','Eline sağlık','Çaylar benden','Hayırlı olsun','Eyvallah','Şans işte','Zar bu, belli olmaz'];
let zorunlu=false,bz=[];
function sayfa(h,b,z){if(!kok)return;zorunlu=!!z;$('kagit').className='kagit';$('kagit').innerHTML=h+b.map(([a,,c],i)=>`<button type="button" class="btn${c?' ana':''}" data-b="${i}">${esc(a)}</button>`).join('');$('perde').hidden=false;b.forEach(([,f],i)=>$('kagit').querySelector(`[data-b="${i}"]`).onclick=()=>{kapa();f&&f()});$('kagit').scrollTop=0;klavye();yuzler()}
const kapa=()=>{if($('perde')){$('perde').hidden=true;if($('msL')){$('kagit').innerHTML='';$('kagit').className='kagit';klavye()}}zorunlu=false};
function balon(o,m,yz){const b=$('b'+o);if(!b)return;b.textContent='';const s=document.createElement('span');s.textContent=m;b.append(s);b.classList.toggle('yz',!!yz);b.classList.add('ac');clearTimeout(bz[o]);bz[o]=setTimeout(()=>b.classList.remove('ac'),yz?5000:2600)}
const KURAL=`<dt>Amaç</dt><dd>Beyaz taşlar senin. 15 taşını sağ alttaki evine getirip rakipten önce topla.</dd>
<dt>Oynama</dt><dd>Zar at, ışıklı taşlardan birine dokun, mor haneye dokun ya da taşı sürükle. Aynı taşa ikinci kez dokunursan büyük zarla gider. Onaylamadan önce geri alabilirsin.</dd>
<dt>Zar</dt><dd>Zarı oyunun sunucusu atar, kimse değiştiremez. Çift atarsan dört kez oynarsın. İki zar da oynanabiliyorsa ikisini de oynaman gerekir; yalnız biri oynanıyorsa büyüğü oynanır.</dd>
<dt>Kapı ve kırma</dt><dd>Aynı hanede iki taşın olursa kapı olur, rakip oraya giremez. Tek kalan taş kırılabilir. Kırılan taş girmeden başka taş oynanmaz.</dd>
<dt>Mars</dt><dd>Rakip hiç taş toplayamadan bitirirsen iki sayı yazılır.</dd>
<dt>Süre</dt><dd>Her tur 45 saniye. Süre dolarsa taşın kendiliğinden oynanır, üst üste üç kez dolarsa maçı kaybedersin.</dd>
<dt>Bağlantı koparsa</dt><dd>Masan kapanmaz. İnternetin giderse, telefonun çalarsa ya da oyunu alta alırsan süren işler; süre hakkın bitmeden dönersen kaldığın yerden oynarsın.</dd>
<dt>Sohbet</dt><dd>Adının yanındaki balona dokunup rakibinle yazışırsın. Yazdıklarınızı yalnız ikiniz görürsünüz. Küfür ve hakaret yasak; rahatsız eden yazıya dokunup şikâyet edebilir, yazanı engelleyebilirsin.</dd>
<dt>Puan tablosu</dt><dd>Tek el 1, 3'lük 3, 5'lik 5 puan. Aynı rakiple günde en çok 3 maç sayılır. Para ve kıdem dağıtılmaz.</dd>`;
const kurallar=()=>sayfa(`<h2>Nasıl oynanır?</h2><dl>${KURAL}</dl>`,[['Anladım',null,1]]);
function sozAc(){if(net()&&!M.j)return;if(yazili())return msAc();sayfa(`<h2>Söz söyle</h2><div class="sozler">${SOZ.slice(0,M.mod==='bot'?6:10).map((s,i)=>`<button type="button" class="btn" data-s="${i}">${s}</button>`).join('')}</div>`,[['Vazgeç']]);
  $('kagit').querySelectorAll('[data-s]').forEach(b=>b.onclick=()=>{kapa();const i=+b.dataset.s;if(net())rpc('kht_soz',{p_masa:M.id,p_kod:i}).then(tazele,x=>bildir(hataM(x)));else balon(0,SOZ[i])})}
const oyundaMi=()=>!!M&&!M.izle&&M.faz!=='bitti'&&M.faz!=='bekliyor';
function cikSor(){if(!M||M.izle||M.faz==='bitti'||M.faz==='bekliyor')return salon();
  if(!net())return sayfa(`<h2>Maç bitsin mi?</h2>${M.bekle?'<p>Odan açık kalır, rakip beklemeye devam edersin.</p>':''}`,[['Oyuna devam et',null,1],['Bitir',()=>salon()]]);const m=M;
  sayfa('<h2>Masadan kalkıyor musun?</h2><p>Salona bakıp dönebilirsin ama süren işlemeye devam eder. Pes edersen maçı kaybedersin.</p>',[['Oyuna devam et',null,1],['Salona bak',()=>salon()],['Pes et',()=>calis(rpc('kht_kalk',{p_masa:m.id}).then(j=>{if(M===m)netAl(j)}))]])}
/* Davet: ada göre arama, dokununca çağrı gider */
function davetAc(masa,hd){sayfa(`<h2>Oyuncu davet et</h2><p>Adını yaz, listeden dokun. Bildirimi hemen gider.</p><input id="dvAra" type="search" placeholder="Oyuncu adı" aria-label="Oyuncu adı" autocomplete="off"><div id="dvL"></div>`,[['Kapat']]);let no=0,t=0;const al=async()=>{const n=++no,q=$('dvAra')&&$('dvAra').value.trim();if(!q||q.length<2){if($('dvL'))$('dvL').innerHTML='';return}
    try{const r=await rpc('oyuncu_arama',{p_aranan:q,p_il:null,p_parti:null,p_limit:8,p_offset:0});if(n!==no||!$('dvL'))return;const l=(r&&r.oyuncular||[]).filter(k=>k.kad!==benKad());
      $('dvL').innerHTML=l.map(k=>`<button type="button" class="kisiS" data-k="${esc(k.kad)}">${yuzH(k.kad,k.kad)}<span><b>${esc(k.ad||k.kad)}</b><small>${esc(k.il_ad||'')}</small></span><em>Çağır</em></button>`).join('')||'<p class="not">Bu adla oyuncu bulunamadı.</p>';yuzler();
      $('dvL').querySelectorAll('[data-k]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{if(masa){await rpc('kht_davet_et',{p_masa:masa,p_kad:b.dataset.k});kapa();bildir('Davet gitti.')}else{const j=await rpc('kht_ac',{p_hedef:hd,p_davetli:true,p_kad:b.dataset.k});kapa();netAc(j);bildir('Davet gitti. Rakibin oturunca oyun başlar.')}}catch(x){b.disabled=false;bildir(hataM(x))}})}catch(x){bildir(hataM(x))}};
  $('dvAra').oninput=()=>{clearTimeout(t);t=setTimeout(al,350)};$('dvAra').focus()}
function antrenmanAc(){let sv=1;sayfa(`<h2>Antrenman</h2><p>Bilgisayara karşı oynarsın. Tabloya yazılmaz.</p><div class="uc" id="anS">${BOT.map((r,i)=>`<label><input type="radio" name="sv" value="${i}"${i===1?' checked':''}><b>${r.u}</b><small>${r.s}</small></label>`).join('')}</div>`,[['Başla',()=>antrenman(sv,hdSec()),1],['Vazgeç']]);$('anS').onchange=x=>sv=+x.target.value}

/* ---------- Salon ---------- */
let S=null,sekme='masalar',srT='hafta',sr=null,sNo=0;
const hdSec=()=>+(kok.querySelector('[name=hd]:checked')||{value:3}).value;
function masaAc(){$('salon').hidden=true;$('oyun').hidden=false;kapa();$('bas').textContent=M.hd===1?'Tek el':M.hd===5?"5'lik maç":"3'lük maç";$('iz').textContent='';$('bekS').hidden=!M.bekle;$('soz').hidden=false;$('sozN').hidden=true;$('ilan').classList.remove('ac');kisiYaz();g=null;boy();panel();halka()}
function kisiYaz(){$('ra').textContent=M.ad[1];$('ba').textContent=M.ad[0];$('ry').outerHTML=yuzH(M.kad[1],M.ad[1]).replace('class','id="ry" class');$('by').outerHTML=yuzH(M.kad[0],M.ad[0]).replace('class','id="by" class');yuzler()}
/* Yeni Oyun Salonu (oyun_salonu.js) açıksa masadan çıkınca oraya dönülür; kapalıysa eski salon çalışır. */
let salonF=oku('kht-salon',false)===true,sonS=null;const yeniMi=()=>salonF&&!!window.SALON;
function salon(){izYaz();ertele(false);if(yeniMi()){KHT.kapat();return SALON.don()}sira++;mesgul=false;M=null;Z=[];uc=[];if(!kok)return;kapa();$('oyun').hidden=true;$('salon').hidden=false;$('salon').scrollTop=0;kanalAc('salon');salonAl()}
async function salonAl(){const n=++sNo;tzS=performance.now();try{const s=await rpc('kht_salon');if(n!==sNo||!kok||M)return;if(!s.gorunur){KHT.kapat();try{toast('Kıraathane şu an kapalı.',true)}catch{}return}
    const once=S&&S.masam&&S.masam.durum;S=s;if(s.masam&&s.masam.durum==='oyunda'&&once==='bekliyor')return gir(s.masam.id);if(s.masam&&s.masam.durum==='bekliyor')rpc('kht_masa',{p_masa:s.masam.id}).catch(()=>{});salonCiz()}catch(x){if(n===sNo&&kok&&!M&&!S)bildir(hataM(x))}}
const gir=id=>calis((async()=>{for(let i=0;;i++){let j;try{j=await rpcZ('kht_masa',{p_masa:id})}
    catch(x){if(!kok)return;if(x&&x.gecici&&i<12){bildir('Bağlantı yok, masana dönülüyor.');await bekle(Math.min(1000*(i+1),3000));continue}if(yeniMi()){KHT.kapat();return SALON.don(hataM(x))}bildir(hataM(x));return salon()}
    if(kok)netAc(j);return}})()),HD={1:'Tek el',3:"3'lük maç",5:"5'lik maç"};
function salonCiz(){if(!S||!$('gelen'))return;const m=S.masam;
  $('gelen').innerHTML=(m?`<div class="cagri"><span><b>${m.durum==='oyunda'?'Oyunun sürüyor':'Masan rakip bekliyor'}</b><small>${m.durum==='oyunda'?'Süren işliyor, masana dön.':'Biri oturunca oyun başlar.'}</small></span><button type="button" class="btn ana" data-gir="${m.id}">Masana dön</button></div>`:'')+
    (m?'':S.davet.map(d=>`<div class="cagri">${yuzH(d.kim.kad,d.kim.ad)}<span><b>${esc(d.kim.ad)} seni çağırıyor</b><small>${HD[d.hedef]}</small></span><button type="button" class="btn ana" data-otur="${d.masa}">Otur</button><button type="button" class="btn" data-red="${d.masa}">Hayır</button></div>`).join(''));
  $('oynaB').hidden=!!m;
  $('masalar').innerHTML=S.masalar.map(x=>`<div class="masa"><div class="cift">${yuzH(x.a.kad,x.a.ad)}${x.b?yuzH(x.b.kad,x.b.ad):'<span class="bos">+</span>'}</div><div><b>${esc(x.a.ad)}${x.b?', '+esc(x.b.ad):''}</b><small>${HD[x.hedef]}, ${x.durum==='bekliyor'?'rakip bekliyor':x.skor[0]+' – '+x.skor[1]+(x.izleyen?', '+x.izleyen+' izleyen':'')}</small></div><button type="button" class="btn${x.durum==='bekliyor'?' ana':''}" ${x.durum==='bekliyor'?`data-otur="${x.id}"${m?' disabled':''}`:`data-gir="${x.id}"`}>${x.durum==='bekliyor'?'Otur':'İzle'}</button></div>`).join('')||'<p class="bosM">Şu an açık masa yok. “Hemen oyna”ya dokun, ilk masayı sen aç.</p>';
  const b=S.benim||{puan:0,g:0,k:0,mars:0};$('defter').innerHTML=[['Puan',b.puan],['Kazandın',b.g],['Kaybettin',b.k],['Mars',b.mars]].map(([a,v])=>`<div><b class="d">${v}</b><span>${a}</span></div>`).join('');
  $('dnm').hidden=!S.sahip;if(S.sahip)$('dnmL').textContent=(S.acik?'Kıraathane herkese açık. ':'Kıraathane kapalı denemede. Görenler: ')+(S.acik?'':(S.deneme||[]).map(x=>x.ad).join(', ')+'.');yuzler()}
async function siraAl(){const t=srT;$('srL').innerHTML='<p class="bosM">Yükleniyor…</p>';try{const r=await rpc('kht_siralama',{p_tur:t});if(t!==srT||!$('srL'))return;
    $('srL').innerHTML=(r.liste.map((x,i)=>`<div class="sr${x.ben?' ben':''}"><span class="d">${t==='il'?'':i+1}</span>${yuzH(x.kad,x.ad)}<div><b>${esc(x.ad)}</b><small>${t==='il'?esc(x.il)+' Tavla Ustası':esc(x.il||'')+', '+x.g+' galibiyet, '+x.k+' mağlubiyet'}</small></div><span class="d">${x.puan}</span></div>`).join('')||`<p class="bosM">Listede henüz kimse yok.</p>`)+`<p class="not">Listeye girmek için en az ${r.en_az} maç gerekir. ${t==='hafta'?'Pazartesi 00.00’da sıfırlanır.':t==='il'?'Her ilin en çok puan toplayanı.':'Hiç sıfırlanmaz.'}</p>`;yuzler()}catch(x){if($('srL'))$('srL').innerHTML=`<p class="bosM">${esc(hataM(x))}</p>`}}
function sekmeSec(k){sekme=k;for(const b of kok.querySelectorAll('[data-sek]'))b.setAttribute('aria-selected',b.dataset.sek===k);$('pM').hidden=k!=='masalar';$('pU').hidden=k!=='usta';if(k==='usta')siraAl()}
function heroCiz(){const h=$('hb'),W=600,H=640,k=olcu(W,H);h.width=W*2;h.height=H*2;const x=h.getContext('2d');x.scale(2,2);tahtaCiz(x,k);
 taslar(x,k,takim(k),{p:[0,0,2,0,3,4,0,2,0,0,0,-3,2,0,0,-2,-2,-4,-2,-2,1,0,1,0],bar:[0,0],off:[0,0]});const t=golgeUret(k.r);
 [[5,0,392,300,.35],[6,0,462,322,-.5]].forEach(([v,o,X,Y,a])=>{x.drawImage(t,X-46,Y-38,104,104);x.drawImage(zarBoya(200,zarDon(v,a,0,0),o),X-46,Y-46,92,92)})}

/* ---------- Açılış ve kapanış ---------- */
function kur(){const ev=document.createElement('div');ev.id='khtEv';ev.style.cssText='position:fixed;inset:0;z-index:36';document.body.appendChild(ev);kok=ev.attachShadow({mode:'open'});kok.innerHTML=`<style>${CSS}</style>${HTML}`;dokuKur();
  cv=$('tahta');cx=cv.getContext('2d');dokunma();ro=new ResizeObserver(boy);ro.observe($('kap'));
  const L={ana:()=>{sesAc();if(!M)return;if(M.faz==='zar')calis(benZar());else if(M.faz==='onay')calis(onayla());else if(M.faz==='bekliyor')davetAc(M.id)},
    geri:()=>{if(M&&M.faz==='bekliyor'){const m=M;calis(rpc('kht_kalk',{p_masa:m.id}).then(()=>salon()))}else if(M)geriAl()},
    cik:cikSor,cik2:()=>KHT.kapat(),kur1:kurallar,kur2:kurallar,soz:sozAc,ses:()=>{sesli=!sesli;yaz('kht-ses',sesli);sesAc();sesYaz()},
    hemen:()=>{sesAc();tek($('hemen'),()=>rpc('kht_hemen',{p_hedef:hdSec()}).then(netAc))},davet:()=>{sesAc();davetAc(null,hdSec())},antren:()=>{sesAc();antrenmanAc()},
    dnmE:()=>{const k=$('dnmK').value.trim();if(k)tek($('dnmE'),()=>rpc('kht_deneme',{p_kad:k,p_ekle:true}).then(l=>{S.deneme=l;$('dnmK').value='';salonCiz();bildir('Eklendi. O oyuncu da artık Kıraathane’yi görür.')}))}};
  for(const k in L)$(k).onclick=L[k];sesYaz();$('syP').addEventListener('click',syBas);$('syF').onsubmit=syYaz;
  $('b1').onclick=()=>{if(yazili())msAc()};
  $('perde').onclick=x=>{if(x.target===$('perde')&&!zorunlu)kapa()};
  $('salon').addEventListener('click',x=>{const b=x.target.closest('button');if(!b||b.disabled)return;const d=b.dataset;if(d.gir)gir(+d.gir);else if(d.otur){sesAc();tek(b,()=>rpc('kht_katil',{p_masa:+d.otur}).then(netAc),salonAl)}else if(d.red)tek(b,()=>rpc('kht_davet_red',{p_masa:+d.red}).then(salonAl));else if(d.sek)sekmeSec(d.sek)});
  $('srS').onchange=x=>{srT=x.target.value;siraAl()};
  document.addEventListener('keydown',tus);document.addEventListener('visibilitychange',gorundu);window.addEventListener('online',agGeldi);if(window.visualViewport)['resize','scroll'].forEach(o=>visualViewport.addEventListener(o,klavye));try{document.documentElement.style.overflow='hidden'}catch{}
  saat=setInterval(vur,250);requestAnimationFrame(()=>{if(kok)heroCiz()});try{document.fonts.load('700 30px "Kurul Display"').then(ciz)}catch{}}
const tek=(b,f,h)=>{b.disabled=true;Promise.resolve().then(f).catch(x=>{if(x!==DUR){bildir(hataM(x));h&&h()}}).finally(()=>{b.disabled=false})};
const sesYaz=()=>{$('ses').querySelector('.ac').style.display=sesli?'':'none';$('ses').setAttribute('aria-label',sesli?'Sesi kapat':'Sesi aç')};
function gorundu(){if(!document.hidden&&kok){net()?tazele(true):M||salonAl()}}
function agGeldi(){if(!kok)return;if(net()&&M.faz!=='bitti'){kanalAc(M.id);tazele(true)}else if(!M&&!$('salon').hidden)salonAl()}
function tus(x){if(x.key==='Escape'&&kok)KHT.geri()}
const otoIzin=()=>{try{return!window.YUK||!YUK.otomatik||YUK.otomatik()}catch{return true}};
function vur(){if(!kok||document.hidden)return;const s=performance.now(),gc=s-tzS;if(M&&!M.izle&&!['bitti','bekliyor'].includes(M.faz))ertele(true);
  if(!M){if(gc>(bagli?40000:20000)&&otoIzin())salonAl();return}
  if(net()){const j=M.j,ara=Math.min(2500*Math.max(1,M.kop||1),6000);if(M.faz==='bitti')return;if(!j){if(gc>ara)tazele();return}if(j.durum==='bekliyor'){if(gc>(bagli?18000:4000)&&otoIzin())tazele();return}
    const kal=(M.son-s)/1000;if(['zar','oyna','onay','rakip'].includes(M.faz)&&M.kur===j.n){const e=M.sure;M.sure=Math.max(0,Math.min(45,kal-6));halka();msSira();if(e>10&&M.sure<=10&&M.o===0&&!M.izle)tik(700,.4)}
    if(M.faz==='zar'&&!mesgul&&s-M.faz1>9000)calis(benZar());
    if(kal<-(M.izle?2.5:M.o===0?.3:1)&&gc>ara||gc>(M.kop?ara:bagli?15000:3500)&&(!M.izle||otoIzin()))tazele();return}
  if(!$('perde').hidden||!['zar','oyna','onay'].includes(M.faz))return;M.sure=Math.max(0,M.sure-.25);halka();if(M.sure===10)tik(700,.3);if(M.sure<=0&&!mesgul)calis(sureDoldu())}
let ozetP=null,ozetS=0,gorunur=oku('kht-gorunur',false)===true;
const KHT=window.KHT={
  ac(id,soz){if(kok)KHT.kapat();try{if(typeof modalKapat==='function')modalKapat()}catch{}S=null;sekme='masalar';if(!id&&yeniMi())return SALON.don();kur();sesAc();if(id){$('salon').hidden=true;gir(id);if(soz)bildir(soz)}else salon()},
  kapat(){if(!kok)return;sira++;kanalKapat();clearInterval(saat);if(ro)ro.disconnect();document.removeEventListener('keydown',tus);document.removeEventListener('visibilitychange',gorundu);window.removeEventListener('online',agGeldi);if(window.visualViewport)['resize','scroll'].forEach(o=>visualViewport.removeEventListener(o,klavye));msO=0;izYaz();ertele(false);const ev=document.getElementById('khtEv');if(ev)ev.remove();kok=null;M=null;g=null;zemin=null;T=null;ozetP=null;try{document.documentElement.style.overflow=''}catch{}kart()},
  geri(){if(!kok)return false;if(!$('perde').hidden){if(!zorunlu)kapa();return true}if(M)cikSor();else if(yeniMi())salon();else KHT.kapat();return true},
  acikMi:()=>!!kok,kural:KURAL,salonMu:()=>salonF,sonOzet:()=>sonS,
  antrenman(sv,hd,bekle){if(kok)KHT.kapat();kur();sesAc();antrenman(sv,hd,bekle)},
  botMu:()=>!!kok&&!!M&&M.mod==='bot',
  bekleBitti(){if(kok&&M&&M.bekle){M.bekle=false;$('bekS').hidden=true;bildir('Odan kapandı. Maçına devam edebilirsin.')}},
  /* Menüde görünsün mü? Sunucu kapalıyken hiçbir oyuncuya görünmez. Yarım saatte bir sorulur. */
  varMi(){KHT.ozet();return gorunur},
  ozet(z){if(ozetP&&(!z&&performance.now()-ozetS<18e5||performance.now()-ozetS<3e4))return ozetP;try{if(typeof API==='undefined'||!API||!benKad())return Promise.resolve(null)}catch{return Promise.resolve(null)}
    ozetS=performance.now();return ozetP=rpc('kht_salon').then(s=>{const v=!!(s&&s.gorunur),y=v&&!!s.salon,e=gorunur,es=salonF;gorunur=v;salonF=y;sonS=s;yaz('kht-gorunur',v);yaz('kht-salon',y);if(v!==e||y!==es)try{if(D.sekme==='k_toplum'&&!D.yigin.length)yenidenCiz()}catch{}return s},()=>null)},
  _:()=>({M,G,g,S,mesgul,Motor,kok})};
/* Gündem: yalnız süren masan ya da davetin varsa tek satır hatırlatma */
function kart(){const y=document.getElementById('khtKart');if(!y||!gorunur)return;KHT.ozet(true).then(s=>{const y=document.getElementById('khtKart');if(!y||!s||!s.gorunur)return;const d=s.davet&&s.davet[0],m=s.masam;
  y.innerHTML=!m&&!d?'':`<button type="button" style="display:flex;width:100%;min-height:56px;align-items:center;justify-content:space-between;gap:10px;margin:0 0 12px;padding:10px 14px;border:1px solid rgba(217,180,91,.45);border-radius:16px;background:#1d1714;color:#fff;font:inherit;text-align:left;cursor:pointer"><span><b style="display:block">${m?(m.durum==='oyunda'?'Tavla masan seni bekliyor':'Tavla masan rakip bekliyor'):esc(d.kim.ad)+' seni tavlaya çağırıyor'}</b><small style="color:#c9bfb2">${yeniMi()?'Oyun Salonu':'Kıraathane'}</small></span><b style="color:#f1d48a">${m?'Masana dön':'Bak'}</b></button>`;const b=y.firstElementChild;if(b)b.onclick=()=>yeniMi()&&!m?SALON.ac():KHT.ac(m&&m.id)})}
if(typeof sandikGundemHtml==='function'){const e0=sandikGundemHtml;window.sandikGundemHtml=sandikGundemHtml=function(){const h=e0.apply(this,arguments);setTimeout(kart,60);return'<div id="khtKart"></div>'+h}}
/* Uygulama maç sürerken yeniden açıldıysa (telefon belleği boşalttı, güncelleme geldi) oyuncuyu masasına götür. Yalnız izi olan telefonda, bir kez sorulur. */
(function masayaDon(){const k=oku('kht-mac',null);if(!k||!k.id||Date.now()-k.z>9e5)return;let n=0;const bak=async()=>{if(kok)return;let hazir=false;try{hazir=!!API&&!!D.durum&&!!benKad()}catch{}
  if(!hazir)return ++n<120?void setTimeout(bak,500):0;if(k.kad!==benKad())return izYaz();
  try{const d=await rpcZ('kht_davetim');if(kok)return;if(d&&d.masam)KHT.ac(d.masam,'Masana döndün, oyun sürüyor.');else izYaz()}catch(x){if(x&&x.gecici&&++n<120)setTimeout(bak,3000)}};setTimeout(bak,300)})();
})();
