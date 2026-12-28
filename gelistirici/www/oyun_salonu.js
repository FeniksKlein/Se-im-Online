/* =====================================================================
   28.12.2026 · OYUN SALONU: oyunların ortak lobisi (Ercan: "gören herkesin vay be diyeceği oyun lobisi" › "Aç")
   - Yeri: Sohbet › Kanallar, Türkiye Meydanı'nın hemen altı (sohbet_tasarim.js) ve Toplum › Eğlence (alt_menu.js).
   - Sunucu: sql/zz_20261228_oyun_salonu.sql (kht_*). Masanın kendisi kiraathane.js'tedir (window.KHT); salon odayı kurar,
     davet eder, bekletir; rakip oturunca KHT.ac(masa) açılır, masadan çıkınca buraya dönülür.
   - Kapatma: update oyun.kht_ayar set salon=false;  → KHT'nin eski salonu geri gelir.
   - Sahneler: docs/salon/*.webp (3B çizim; kaynak gelistirici/salon/sahne.py). Yeni oyun eklemek: OYUN listesi + kht_ayar.oyunlar.
   - window.SALON: ac, kapat, geri, varMi, acikMi, davetBak, kart.
   ===================================================================== */
(function(){
'use strict';
if(window.SALON)return;
const ADRES=(window.SALON_ADRES||'https://feniksklein.github.io/Se-im-Online/salon/');
const OYUN=[
 {id:'tavla',ad:'Tavla',kisa:'Tavla',soz:'Çayını al, zarını at',renk:'#FFB35C',z:['#8A4A1E','#24100A']},
 {id:'duvar',ad:'Büyük Duvar',kisa:'Duvar',soz:'Bütün Türkiye tek resmi boyayacak',renk:'#A796FF',z:['#5846B4','#140F30']},
 {id:'manset',ad:'Kulaktan Kulağa Manşet',kisa:'Manşet',soz:'Yaz, çiz, manşet nereye varacak gör',renk:'#6FD6FF',z:['#1C6E94','#0A1C2C']},
 {id:'tercuman',ad:'Tercüman',kisa:'Tercüman',soz:'Lider konuşacak, sen uyduracaksın',renk:'#FF7F96',z:['#A02A48','#2A0814']}];
const HD={1:'Tek el',3:"3'lük maç",5:"5'lik maç"},ODA=['Akşam tavlası','Demli çay masası','Şeş beş','Kapı gıcırtısı','Mars mevsimi'];
const oku=(k,v)=>{try{return JSON.parse(localStorage.getItem(k))??v}catch{return v}},yaz=(k,v)=>{try{localStorage.setItem(k,JSON.stringify(v))}catch{}};
const esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const rpc=(f,a)=>API.rpc(f,a||{}),hataM=x=>{const m=x&&x.message||String(x||'');try{return typeof hataCevir==='function'?hataCevir(m):m}catch{return m}};
const benKad=()=>{try{return D.durum.profil.kad}catch{return''}};
const azH=()=>matchMedia('(prefers-reduced-motion:reduce)').matches,ilkAd=a=>String(a||'').trim().split(/\s+/)[0];
const ik=d=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${d}"/></svg>`;
const I={bot:ik('M12 3.500v3M6 7h12a2 2 0 012 2v8a2 2 0 01-2 2H6a2 2 0 01-2-2V9a2 2 0 012-2zM9 12v1.500M15 12v1.500M1.800 12v2.500M22.200 12v2.500'),geri:ik('M15 5l-7 7 7 7'),carpi:ik('M6 6l12 12M18 6L6 18'),eksi:ik('M6 12h12'),arti:ik('M6 12h12M12 6v12'),ara:ik('M11 4a7 7 0 100 14 7 7 0 000-14M16.5 16.5L21 21'),soru:ik('M12 3a9 9 0 100 18 9 9 0 000-18M9.500 9.500a2.500 2.500 0 114 2c-1 .700-1.500 1.200-1.500 2.200M12 16.800v.1'),goz:ik('M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM12 9.200a2.800 2.800 0 100 5.600 2.800 2.800 0 000-5.600')};
const CSS=`
:host{all:initial}
#g{color-scheme:dark;--disp:"Kurul Display","Arial Narrow","Roboto Condensed",sans-serif;position:absolute;inset:0;background:#070914;color:#F6F4F0;font:15px/1.35 -apple-system,BlinkMacSystemFont,"SF Pro Text",Inter,Roboto,"Segoe UI",system-ui,sans-serif;overflow:hidden;-webkit-text-size-adjust:100%}
*,*::before,*::after{box-sizing:border-box;min-width:0;-webkit-tap-highlight-color:transparent}
h1,h2,h3,p{margin:0}h1,h2,h3,.d{font-family:var(--disp);font-weight:700;line-height:1.05}
button,input{font:inherit;color:inherit}button{background:none;border:0;padding:0;cursor:pointer;touch-action:manipulation}
button:focus-visible,input:focus-visible{outline:2px solid #fff;outline-offset:2px}button:active{transform:scale(.98)}button:disabled{cursor:default;transform:none}
[hidden]{display:none!important}img{display:block}
.i{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:2.1;stroke-linecap:round;stroke-linejoin:round;flex:none}
.yer{position:absolute;inset:0;max-width:560px;margin:auto;overflow:hidden;background:#070914}
.kay{height:100%;overflow-y:auto;overflow-x:hidden;scrollbar-width:none;overscroll-behavior:contain;padding-bottom:calc(20px + var(--safeB,0px))}.kay::-webkit-scrollbar,.yatay::-webkit-scrollbar{display:none}
.ib{width:44px;height:44px;border-radius:14px;background:rgba(35,40,66,.94);display:grid;place-items:center;flex:none;position:relative;pointer-events:auto}
.ust{position:absolute;z-index:3;left:0;right:0;top:0;padding:calc(12px + var(--safeT,0px)) 16px 34px;display:flex;align-items:center;gap:10px;background:linear-gradient(#070914 34%,rgba(7,9,20,.8) 60%,rgba(7,9,20,0));pointer-events:none}
.ust>div{flex:1;text-align:center}.ust h1,.ust h2{font-size:22px}.ust small{display:flex;align-items:center;justify-content:center;gap:6px;font-size:13px;color:#E3DFEA;margin-top:2px}.ust small i{width:8px;height:8px;border-radius:50%;background:#3DDC97}
.yatay{display:flex;overflow-x:auto;overflow-y:hidden;scrollbar-width:none;overscroll-behavior-x:contain}
.sahneler{scroll-snap-type:x mandatory;padding-top:calc(24px + var(--safeT,0px))}
.sahne{flex:0 0 100%;scroll-snap-align:start;scroll-snap-stop:always;position:relative;height:min(127vw,56vh,640px);min-height:330px;background:radial-gradient(80% 70% at 50% 40%,var(--z1),var(--z2))}
.sahne img{width:100%;height:100%;object-fit:cover;object-position:50% 38%;opacity:0;transition:opacity .5s}.sahne img.ok{opacity:1}
.sahne::after{content:"";position:absolute;left:0;right:0;bottom:0;height:34%;background:linear-gradient(rgba(7,9,20,0),rgba(7,9,20,.8) 58%,#070914)}
.sahne div{position:absolute;z-index:2;left:16px;right:16px;bottom:0;text-align:center}.sahne h2{font-size:clamp(34px,13vw,58px);text-shadow:0 2px 22px rgba(0,0,0,.7)}.sahne h2.uz{font-size:clamp(28px,8.800vw,40px)}.sahne p{color:#DCD8E4;margin-top:6px}
.sec4{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px;padding:14px 16px 0}.sec4 button,.sec3 button{height:44px;border-radius:13px;font-size:14px;font-weight:700;background:#161A2C;color:#DCD8E4}.sec4 [aria-pressed=true],.sec3 [aria-pressed=true]{background:#F6F4F0;color:#14101A}
.sec3{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px}
.bot{display:flex;align-items:center;justify-content:center;gap:9px;height:52px!important;font-size:16px!important}.sv{display:flex!important;align-items:center;justify-content:space-between;gap:12px;text-align:left;padding:0 18px;height:64px!important}.sv small{font-size:14px;font-weight:400;color:#C9C5D6}.sv[aria-pressed=true]{border-color:var(--r);background:#232842}.duo{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.ana{height:56px;border-radius:17px;background:var(--r,#FFB35C);color:#14101A;font-size:17px;font-weight:800;width:100%}.ana:disabled{background:#23273C;color:#B9B5C8}
.iki{height:56px;border-radius:17px;border:1px solid #454A66;background:#161A2C;font-size:17px;font-weight:700;width:100%}
.dug{display:grid;grid-template-columns:1.35fr 1fr;gap:8px;padding:10px 16px 0}.dug.tek{grid-template-columns:1fr}
.bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;padding:22px 16px 10px}.bas h3{font-size:23px}.bas span{font-size:14px;color:#B4B0C4}.bas button{color:#F1D48A;font-weight:700;height:44px;margin:-12px 0}
.kartlar{gap:10px;padding:0 16px 4px}
.mac{flex:0 0 250px;height:158px;border-radius:20px;position:relative;overflow:hidden;background:radial-gradient(90% 90% at 50% 20%,#8A4A1E,#24100A);text-align:center}
.mac .bust{position:absolute;bottom:44px;width:104px;height:115px}.mac .bust:first-child{left:-4px}.mac .bust+.bust{right:-4px}.mac .bust+.bust img{transform:scaleX(-1)}
.mac .sk{position:absolute;left:0;right:0;top:34px;font-size:34px;text-shadow:0 2px 12px rgba(0,0,0,.8)}.mac .sk.y{font-size:20px;top:42px}
.mac .al{position:absolute;left:0;right:0;bottom:0;height:44px;background:rgba(7,9,20,.86);display:flex;align-items:center;justify-content:space-between;gap:8px;padding:0 12px;font-size:14px;font-weight:600}.mac .al span:first-child{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.mac .al span+span{display:flex;align-items:center;gap:5px;color:#F1D48A;flex:none}.mac .i{width:18px;height:18px}
.bust{display:block;overflow:hidden}.bust img,.bust svg{width:100%;height:100%;object-fit:contain;object-position:50% 100%}.bust b{display:grid;place-items:center;width:62%;aspect-ratio:1;margin:22% auto 0;border-radius:50%;background:linear-gradient(160deg,#5b6794,#39436b);font:700 34px/1 var(--disp)}
.yuv{display:grid;place-items:center;overflow:hidden;border-radius:50%;width:54px;height:54px;background:linear-gradient(160deg,#4d5a8c,#2f3a64);font:700 21px/1 var(--disp);flex:none}.yuv img,.yuv svg{width:100%;height:auto;align-self:start}
.kisi{flex:0 0 66px;font-size:13px;text-align:center;overflow:hidden;text-overflow:ellipsis}.kisi .yuv{width:62px;height:62px;margin:0 auto 5px}
.cagri{margin:14px 16px 0;padding:14px;border-radius:18px;background:linear-gradient(120deg,#3a2218,#1d1420);border:1px solid rgba(217,180,91,.45);display:flex;flex-wrap:wrap;align-items:center;gap:10px 12px}.cagri p{flex:1 1 calc(100% - 70px)}.cagri b{display:block;font-size:16px}.cagri small{color:#D9CBBB;font-size:14px}.cagri button{flex:1 1 40%;height:48px;font-size:16px}
.bos{margin:0 16px;padding:24px 18px;border-radius:20px;background:#111424;text-align:center;color:#D5D1E0}
.defter{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));margin:0 16px;padding:16px 4px;border-radius:20px;background:#111424;text-align:center}.defter b{display:block;font-size:30px}.defter span{font-size:13px;color:#C9C5D6}
.usta{margin:10px 16px 0}.sr{display:grid;grid-template-columns:26px 44px minmax(0,1fr) auto;gap:10px;align-items:center;padding:10px 0;border-bottom:1px solid #1E2238}.sr .yuv{width:44px;height:44px;font-size:18px}.sr b{display:block;font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sr small{color:#B4B0C4;font-size:14px}.sr .d{font-size:21px;color:#F1D48A}.sr .d:first-child{color:#B4B0C4;text-align:center}.sr.ben{background:rgba(255,179,92,.12);border-radius:14px;padding-inline:8px;margin-inline:-8px}.not{color:#B4B0C4;font-size:14px;padding:12px 0}
.perde{position:absolute;inset:0;z-index:10;background:rgba(5,7,14,.66);display:flex;align-items:flex-end;justify-content:center;animation:be .2s}
.kagit{width:100%;max-width:560px;max-height:calc(100% - var(--safeT,0px) - 20px);overflow-y:auto;background:#111424;border-radius:28px 28px 0 0;padding:20px 18px calc(18px + var(--safeB,0px));display:flex;flex-direction:column;gap:15px;animation:yu .3s cubic-bezier(.2,.8,.2,1);overscroll-behavior:contain}
@keyframes be{from{opacity:0}}@keyframes yu{from{transform:translateY(60px)}}
.kagit h2{font-size:32px}.kagit label,.et{display:block;font-size:14px;color:#C9C5D6;margin-bottom:6px}.kagit dl{margin:0}.kagit dt{font-weight:700}.kagit dd{margin:2px 0 13px;color:#D5D1E0}
input{width:100%;height:50px;border:1px solid #454A66;border-radius:14px;background:#1A1E33;font-size:16px;padding:0 14px;-webkit-appearance:none;appearance:none}input::placeholder{color:#A8A4BA}input[type=search]::-webkit-search-cancel-button{display:none}
.kapi{display:grid;grid-template-columns:1fr 1fr;gap:8px}.kapi button{min-height:64px;border:2px solid #2A2F49;border-radius:15px;background:#161A2C;text-align:left;padding:8px 13px;font-size:16px;font-weight:700}.kapi small{display:block;font-size:13px;font-weight:400;color:#C9C5D6}.kapi [aria-pressed=true]{border-color:var(--r);background:#232842}
.anah{display:flex;align-items:center;justify-content:space-between;gap:12px;text-align:left;width:100%;min-height:48px}.anah b{display:block;font-size:16px}.anah small{font-size:13px;color:#C9C5D6}.anah i{width:60px;height:34px;border-radius:17px;background:#454A66;position:relative;flex:none;transition:background .2s}.anah i::after{content:"";position:absolute;top:4px;left:4px;width:26px;height:26px;border-radius:50%;background:#fff;transition:left .2s}.anah[aria-checked=true] i{background:#2FA877}.anah[aria-checked=true] i::after{left:30px}
.oda{height:100%;display:flex;flex-direction:column}.oda .res{position:relative;flex:1 1 auto;min-height:300px;overflow:hidden;background:radial-gradient(80% 70% at 50% 40%,#8A4A1E,#24100A)}.oda .res>img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:50% 30%}.oda .res::after{content:"";position:absolute;inset:0;background:linear-gradient(rgba(7,9,20,0) 45%,#070914 98%)}
.oda .cift{position:absolute;z-index:2;left:0;right:0;bottom:0;display:grid;grid-template-columns:1fr 1fr;align-items:end;gap:12px;padding:0 14px}.oda .cift>div{text-align:center}.oda .bust{width:min(178px,46vw);height:min(197px,51vw);margin:0 auto;filter:drop-shadow(0 8px 18px rgba(0,0,0,.7))}.oda .sag img{transform:scaleX(-1)}.oda .bekle .bust{opacity:.5}
.oda .ad{background:#1A1E33;border-radius:14px;padding:7px 6px 8px;position:relative}.oda .ad b{display:block;font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.oda .ad small{font-size:13px;color:#7BE8B8}.oda .bekle .ad small{color:#F1D48A}
.bosY{width:min(150px,38vw);aspect-ratio:1;margin:0 auto 18px;border-radius:50%;border:2px dashed rgba(255,255,255,.55);background:rgba(7,9,20,.45);display:grid;place-items:center;font-size:15px;font-weight:700}.bosY .i{width:34px;height:34px;margin:0 auto 4px;display:block}
.oda .alt{padding:14px 16px calc(16px + var(--safeB,0px));display:grid;gap:10px}.bilgi{background:#111424;border-radius:18px;padding:14px 16px;color:#D5D1E0}.bilgi b{color:#F6F4F0;font-size:16px;display:block;margin-bottom:2px}
.davet{height:100%;display:flex;flex-direction:column;background:#0C0F1D}.davet .bs{padding:calc(12px + var(--safeT,0px)) 16px 12px;background:#111424}.davet .bs>div:first-child{display:flex;align-items:center;gap:10px;margin-bottom:14px}.davet h2{font-size:25px}.arak{position:relative}.arak .i{position:absolute;left:14px;top:14px;color:#C9C5D6}.arak input{padding-left:46px}.davet .sec3{margin-top:10px}.davet .li{flex:1;overflow-y:auto;padding:4px 16px;overscroll-behavior:contain}
.kd{display:flex;align-items:center;gap:12px;padding:9px 0;border-bottom:1px solid #1E2238}.kd>span{position:relative;flex:none}.kd>span i{position:absolute;right:0;bottom:0;width:15px;height:15px;border-radius:50%;border:3px solid #0C0F1D;background:#7A7F99}.kd>span i.v{background:#3DDC97}.kd p{flex:1}.kd b,.kd small{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.kd b{font-size:17px}.kd small{font-size:14px;color:#B4B0C4}
.kd button{width:104px;height:44px;border-radius:13px;font-weight:700;background:var(--r,#FFB35C);color:#14101A;flex:none}.kd button:disabled{background:#1F3B33;color:#9BF0CC}.kd button.yok:disabled{background:#1A1E33;color:#B4B0C4}
.davet .as{padding:12px 16px calc(14px + var(--safeB,0px));background:#111424}
.tam{position:absolute;inset:0;z-index:12;background:#070914;display:flex;flex-direction:column}.tam>img{position:absolute;left:0;top:0;width:100%;height:58%;object-fit:cover;object-position:50% 38%}.tam::before{content:"";position:absolute;z-index:1;inset:0;background:linear-gradient(rgba(7,9,20,.12) 18%,#070914 57%)}.tam .bust{position:relative;z-index:2;width:min(260px,64vw);height:min(287px,70vw);margin:auto auto 0;filter:drop-shadow(0 10px 26px rgba(0,0,0,.8))}.tam .y{position:relative;z-index:3;padding:14px 20px calc(16px + var(--safeB,0px));text-align:center;background:linear-gradient(rgba(7,9,20,0),#070914 30px)}.tam h2{font-size:34px}.tam p{font-size:16px;color:#DCD8E4;margin:9px 0 22px}.tam .dug{padding:0;grid-template-columns:1fr 1.35fr}.tam .duz{height:44px;margin-top:6px;color:#C9C5D6;font-size:14px}
#tst{position:absolute;z-index:40;left:16px;right:16px;top:calc(12px + var(--safeT,0px));margin:auto;width:fit-content;max-width:480px;background:#fff;color:#14182a;font-weight:600;padding:12px 18px;border-radius:14px;opacity:0;transform:translateY(-10px);transition:.22s;pointer-events:none}#tst.ac{opacity:1;transform:none}
@media(max-width:350px){.sec4 button{font-size:13px}.kd button{width:92px}}
@media(max-height:640px){.oda .bust{width:130px;height:144px}}
@media(prefers-reduced-motion:reduce){*,*::before,*::after{animation:none!important;transition:none!important}}
`;
let kok=null,S=null,ek='lobi',o=OYUN[0],hd=[1,3,5].includes(oku('kht-hd',3))?oku('kht-hd',3):3,masa=null,srT='hafta',sr=null,saat=null,sonAl=0,kanal=null,bagli=false,kt=0,no=0,arN=0,arT=0,dv={tur:'hepsi',q:'',liste:null},gitti=new Set(),kurA=null,gordum=new Set(),kaydir=0;
const $=i=>kok&&kok.getElementById(i),acikO=x=>!!S&&(S.oyunlar||['tavla']).includes(x.id);
let bt=0;const bildir=m=>{const e=$('tst');if(!e){try{toast(m)}catch{}return}e.textContent=m;e.classList.add('ac');clearTimeout(bt);bt=setTimeout(()=>e.classList.remove('ac'),3600)};
const tek=(b,f)=>{if(b)b.disabled=true;return Promise.resolve().then(f).catch(x=>{bildir(hataM(x));if(ek==='lobi')al()}).finally(()=>{if(b&&b.isConnected&&!b.dataset.kal)b.disabled=false})};

/* ---------- Yüzler: oyuncunun kendi karakteri (büst ve yuvarlak) ---------- */
const harf=a=>esc(String(a||'?').trim().charAt(0).toLocaleUpperCase('tr'));
const bust=k=>`<span class="bust" data-yuz="${esc(k&&k.kad||'')}" data-b="1" aria-hidden="true"><b>${harf(k&&k.ad)}</b></span>`;
const yuv=k=>`<span class="yuv" data-yuz="${esc(k&&k.kad||'')}" aria-hidden="true">${harf(k&&k.ad)}</span>`;
async function yuzler(){if(!kok)return;const l=[...kok.querySelectorAll('[data-yuz]:not([data-yuz=""]):not([data-t])')];if(!l.length)return;l.forEach(x=>x.dataset.t=1);
  try{await kimlikYukle([...new Set(l.map(x=>x.dataset.yuz))])}catch{return}
  for(const x of l)try{const k=kimlik(x.dataset.yuz),a=k&&k.avatar;if(!a)continue;
    if(window.KRK&&KRK.kodMu(a))(x.dataset.b?KRK.buyuk(a):KRK.mini(a)).then(u=>{const i=new Image();i.alt='';i.onload=()=>{x.textContent='';x.append(i)};i.src=u},()=>{});
    else if(!x.dataset.b)x.innerHTML=portreSvg(a,{ad:x.dataset.yuz});else x.innerHTML=`<b style="overflow:hidden">${portreSvg(a,{ad:x.dataset.yuz})}</b>`}catch{}}
const resim=id=>ADRES+id+'.webp';

/* ---------- Lobi ---------- */
function lobiKur(){ek='lobi';masa=null;$('yer').innerHTML=`<div class="kay" id="kay">
 <div class="ust"><button type="button" class="ib" data-i="kapat" aria-label="Geri">${I.geri}</button><div><h1>Oyun Salonu</h1><small id="kac"></small></div><button type="button" class="ib" data-i="kural" aria-label="Nasıl oynanır?">${I.soru}</button></div>
 <div class="yatay sahneler" id="sh">${OYUN.map(x=>`<section class="sahne" style="--z1:${x.z[0]};--z2:${x.z[1]}" aria-label="${x.ad}"><img alt="" decoding="async" data-src="${resim(x.id)}"><div><h2${x.ad.length>14?' class="uz"':''}>${x.ad}</h2><p>${x.soz}</p></div></section>`).join('')}</div>
 <div class="sec4" id="s4">${OYUN.map(x=>`<button type="button" data-o="${x.id}">${x.kisa}</button>`).join('')}</div>
 <div id="ic"></div></div>`;
  const sh=$('sh');let t=0;sh.addEventListener('scroll',()=>{clearTimeout(t);t=setTimeout(()=>{if(!sh.isConnected||performance.now()<kaydir)return;const n=OYUN[Math.round(sh.scrollLeft/Math.max(1,sh.clientWidth))];if(n&&n!==o){o=n;icCiz()}},70)},{passive:true});
  sh.querySelectorAll('img').forEach((i,n)=>{const y=()=>{if(i.src)return;i.onload=()=>i.classList.add('ok');i.onerror=()=>i.remove();i.src=i.dataset.src};n===OYUN.indexOf(o)?y():setTimeout(y,500+n*250)});
  requestAnimationFrame(()=>{if(sh.isConnected)sh.scrollLeft=OYUN.indexOf(o)*sh.clientWidth});icCiz();kanalAc('salon');al()}
function oyunSec(id){const n=OYUN.findIndex(x=>x.id===id);if(n<0)return;o=OYUN[n];kaydir=performance.now()+700;$('sh').scrollTo({left:n*$('sh').clientWidth,behavior:azH()?'auto':'smooth'});icCiz()}
const macK=x=>`<button type="button" class="mac" data-i="${x.durum==='bekliyor'?'otur':'izle'}" data-m="${x.id}">${bust(x.a)}${x.b?bust(x.b):'<span class="bust"><b>+</b></span>'}<span class="sk d${x.durum==='bekliyor'?' y':''}">${x.durum==='bekliyor'?'Boş yer':x.skor[0]+' : '+x.skor[1]}</span><span class="al"><span>${x.b?esc(ilkAd(x.a.ad)+' ile '+ilkAd(x.b.ad)):esc(x.ad||HD[x.hedef])}</span><span>${x.durum==='bekliyor'?'Otur':I.goz+(x.izleyen||'İzle')}</span></span></button>`;
function icCiz(){if(ek!=='lobi'||!$('ic'))return;$('g').style.setProperty('--r',o.renk);kok.querySelectorAll('[data-o]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.o===o.id));
  const s=S&&S.sayi;$('kac').innerHTML=s&&s.kisi?`<i></i>${s.kisi} kişi masada${s.izleyen?', '+s.izleyen+' izleyen':''}`:'<i></i>Salon açık';
  if(!S){$('ic').innerHTML='<div class="dug tek"><button type="button" class="ana" disabled>Yükleniyor</button></div>';return}
  if(!acikO(o)){$('ic').innerHTML='<div class="dug tek"><button type="button" class="ana" disabled>Çok yakında</button></div><p class="bos" style="margin-top:20px">Bu oyun hazırlanıyor. Açılınca burada oynayacaksın.</p>';return}
  const m=S.masam,b=S.benim||{puan:0,g:0,k:0,mars:0};
  $('ic').innerHTML=(m?`<div class="cagri"><p><b>${m.durum==='oyunda'?'Oyunun sürüyor':'Odan rakip bekliyor'}</b><small>${m.durum==='oyunda'?'Süren işliyor, masana dön.':'Biri oturunca oyun başlar.'}</small></p><button type="button" class="ana" data-i="${m.durum==='oyunda'?'izle':'oda'}" data-m="${m.id}">${m.durum==='oyunda'?'Masana dön':'Odana dön'}</button></div>`
    :`<div class="dug"><button type="button" class="ana" data-i="hemen">Hemen oyna</button><button type="button" class="iki" data-i="kur">Oda kur</button></div><div class="sec3" style="padding:8px 16px 0" role="group" aria-label="Maç uzunluğu">${[1,3,5].map(h=>`<button type="button" data-h="${h}" aria-pressed="${h===hd}">${h===1?'Tek el':h===3?"3'lük":"5'lik"}</button>`).join('')}</div><div class="dug tek"><button type="button" class="iki bot" data-i="antren">${I.bot}Bilgisayara karşı oyna</button></div>`+(S.davet||[]).map(d=>`<div class="cagri">${yuv(d.kim)}<p><b>${esc(d.kim.ad)} seni çağırıyor</b><small>${esc(d.ad?d.ad+', ':'')}${HD[d.hedef]}</small></p><button type="button" class="iki" data-i="red" data-m="${d.masa}">Şimdi değil</button><button type="button" class="ana" data-i="otur" data-m="${d.masa}">Masaya otur</button></div>`).join(''))
   +(m&&!S.masalar.length?'':`<div class="bas"><h3>Şu an oynanıyor</h3><span>${S.masalar.length?S.masalar.length+' masa':''}</span></div>`
   +(S.masalar.length?`<div class="yatay kartlar">${S.masalar.map(macK).join('')}</div>`:'<p class="bos">Şu an açık masa yok. “Hemen oyna”ya dokun, ilk masayı sen aç.</p>'))
   +`<div class="bas"><h3>Çevrimiçi oyuncular</h3><button type="button" data-i="ara">Oyuncu ara</button></div><div class="yatay kartlar" id="cev"></div>`
   +`<div class="bas"><h3>Tavla defterin</h3></div><div class="defter">${[['Puan',b.puan],['Kazandın',b.g],['Kaybettin',b.k],['Mars',b.mars]].map(([a,v])=>`<div><b class="d">${v}</b><span>${a}</span></div>`).join('')}</div>`
   +`<div class="bas"><h3>Tavla ustaları</h3></div><div class="sec3" style="padding:0 16px" role="group" aria-label="Sıralama">${[['hafta','Bu hafta'],['tum','Genel'],['il','İl il']].map(([k,a])=>`<button type="button" data-sr="${k}" aria-pressed="${k===srT}">${a}</button>`).join('')}</div><div class="usta" id="us"></div>`
   +`<div style="padding:18px 16px 0"><button type="button" class="anah" role="switch" aria-checked="${!!S.davetYok}" data-i="sessiz"><span><b>Bugün davet alma</b><small>Gece 00.00’a kadar kimse seni masaya çağıramaz</small></span><i></i></button></div>`;
  cevCiz();srCiz();yuzler()}
async function al(){const n=++no;sonAl=performance.now();try{const s=await rpc('kht_salon');if(n!==no||!kok)return;if(!s||!s.gorunur||!s.salon){SALON.kapat();try{s&&s.gorunur?KHT.ac():toast('Oyun Salonu şu an kapalı.',true)}catch{}return}
    const im=JSON.stringify(s),ay=S&&S._im===im,on=S&&S.masam&&S.masam.durum;if(ek==='lobi'&&s.masam&&s.masam.durum==='oyunda'&&on==='bekliyor')return masayaGec(s.masam.id);if(s.masam&&s.masam.durum==='bekliyor')rpc('kht_masa',{p_masa:s.masam.id}).catch(()=>{});S=s;S._im=im;if(ek!=='lobi')return;if(dogru){dogru=false;if(s.masam)return s.masam.durum==='oyunda'?masayaGec(s.masam.id):IS.oda({dataset:{m:s.masam.id}})}if(!ay)icCiz();if(!dv.liste||performance.now()-dv.z>60000)cevAl();if(!sr)srAl();
    const d=!s.masam&&(s.davet||[]).find(x=>!gordum.has(x.masa));if(d&&!$('perde').innerHTML){gordum.add(d.masa);cagriAc(d)}}catch(x){if(n===no&&kok&&!S)bildir(hataM(x))}}
async function cevAl(){try{const l=await rpc('kht_cevrimici',{p_tur:'hepsi'});dv.liste=l||[];dv.z=performance.now();cevCiz();yuzler()}catch{}}
function cevCiz(){const e=$('cev');if(!e)return;const l=(dv.liste||[]).slice(0,14);e.innerHTML=l.map(k=>`<button type="button" class="kisi" data-i="ara">${yuv(k)}${esc(ilkAd(k.ad))}</button>`).join('')||(dv.liste?'<p class="not">Şu an başka çevrimiçi oyuncu yok.</p>':'')}
async function srAl(){const t=srT;sr=sr&&sr.t===t?sr:{t};try{const r=await rpc('kht_siralama',{p_tur:t});if(t!==srT)return;sr={t,r};srCiz();yuzler()}catch{sr=null}}
function srCiz(){const e=$('us');if(!e)return;const r=sr&&sr.r;if(!r){e.innerHTML='<p class="not">Yükleniyor</p>';return}
  e.innerHTML=(r.liste.slice(0,20).map((x,i)=>`<div class="sr${x.ben?' ben':''}"><span class="d">${srT==='il'?'':i+1}</span>${yuv(x)}<div><b>${esc(x.ad)}</b><small>${srT==='il'?esc(x.il)+' ustası':esc(x.il||'')+', '+x.g+' galibiyet'}</small></div><span class="d">${x.puan}</span></div>`).join('')||'<p class="not">Listede henüz kimse yok.</p>')+`<p class="not">Listeye girmek için en az ${r.en_az} maç gerekir. ${srT==='hafta'?'Pazartesi 00.00’da sıfırlanır.':srT==='il'?'Her ilin en çok puan toplayanı.':'Hiç sıfırlanmaz.'} Para ve kıdem dağıtılmaz.</p>`}

/* ---------- Pencereler ---------- */
let perdeT=null;function pencere(h){$('perde').innerHTML=`<div class="perde" data-i="perde"><div class="kagit" role="dialog" aria-modal="true">${h}</div></div>`}
const pencereKapa=()=>{if($('perde'))$('perde').innerHTML='';kurA=null;clearInterval(perdeT)};
function kurAc(){kurA=kurA||{ad:oku('salon-oda','')||ODA[Math.floor(Math.random()*ODA.length)],davetli:false,izlenir:true};const k=kurA;
  pencere(`<h2>Kendi odanı kur</h2><div><label for="odaAd">Odanın adı</label><input id="odaAd" maxlength="28" autocomplete="off" value="${esc(k.ad)}"></div>
  <div><span class="et">Maç uzunluğu</span><div class="sec3">${[1,3,5].map(h=>`<button type="button" data-h="${h}" aria-pressed="${h===hd}">${h===1?'Tek el':h===3?"3'lük":"5'lik"}</button>`).join('')}</div></div>
  <div><span class="et">Kimler oynayabilir?</span><div class="kapi"><button type="button" data-k="0" aria-pressed="${!k.davetli}">Herkes<small>Boş yere oturur</small></button><button type="button" data-k="1" aria-pressed="${k.davetli}">Davetliler<small>Yalnız çağırdıkların</small></button></div></div>
  <button type="button" class="anah" role="switch" aria-checked="${k.izlenir}" data-i="izlenir"><span><b>İzleyiciler gelebilsin</b><small>Salondaki herkes maçı izleyebilir</small></span><i></i></button>
  <button type="button" class="ana" data-i="odaAc">Odayı aç</button>`);$('odaAd').oninput=x=>k.ad=x.target.value}
function kuralAc(){pencere(`<h2>Nasıl oynanır?</h2><dl>${(window.KHT&&KHT.kural)||''}<dt>Oda ve davet</dt><dd>“Oda kur” ile kendi masanı açar, çevrimiçi listesinden ya da adla arayarak oyuncu çağırırsın. Rakip oturunca oyun kendiliğinden başlar.</dd><dt>İzleme</dt><dd>İzleyenler tepki verir ve kendi aralarında yazışır. Oyuncular bu yazıları maç bitene kadar görmez.</dd></dl><button type="button" class="ana" data-i="perdeK">Anladım</button>`)}
function antrenAc(){const sv=oku('salon-bot',1);pencere(`<h2>Bilgisayara karşı oyna</h2><p>${masa?'Odan açık kalır. Rakip oturunca gerçek maça geçersin.':HD[hd]+' oynarsın. Puan tablosuna yazılmaz.'}</p>${[['Çırak','Yeni öğreniyor'],['Kalfa','İyi oynar'],['Usta','Hata affetmez']].map(([a,b],i)=>`<button type="button" class="iki sv" data-i="ant" data-v="${i}" aria-pressed="${i===sv}">${a}<small>${b}</small></button>`).join('')}`)}
function cagriAc(d){$('perde').innerHTML=`<div class="tam"><img src="${resim('tavla')}" alt="">${bust(d.kim)}<div class="y"><h2>${esc(d.kim.ad)} seni tavlaya çağırıyor</h2><p>${esc(d.ad?d.ad+', ':'')}${HD[d.hedef].toLocaleLowerCase('tr')}</p><div class="dug"><button type="button" class="iki" data-i="red" data-m="${d.masa}">Şimdi değil</button><button type="button" class="ana" data-i="otur" data-m="${d.masa}">Masaya otur</button></div><button type="button" class="duz" data-i="bugun">Bugün davet alma</button></div></div>`;yuzler()}

/* ---------- Oda: rakip bekleme ---------- */
function odaKur(j){pencereKapa();masa=j;ek='oda';gitti=new Set((j.cagrilan||[]).map(x=>x.kad));$('g').style.setProperty('--r',OYUN[0].renk);odaCiz();kanalAc(j.id)}
function odaCiz(){if(ek!=='oda'||!masa)return;const j=masa,c=(j.cagrilan||[]).filter(x=>!x.red),k=c[c.length-1],red=(j.cagrilan||[]).filter(x=>x.red);const im=JSON.stringify([j.id,k&&k.kad,c.length,red.length]);if($('yer').dataset.im===im&&$('yer').querySelector('.oda'))return;$('yer').dataset.im=im;
  $('yer').innerHTML=`<div class="oda"><div class="res"><img src="${resim('tavla')}" alt="" onerror="this.remove()"><div class="ust"><button type="button" class="ib" data-i="lobi" aria-label="Salona dön">${I.geri}</button><div><h2>${esc(j.ad||'Tavla odası')}</h2><small>${HD[j.hedef]}, ${j.davetli?'davetle':'herkese açık'}${j.izlenir?'':', izleyiciye kapalı'}</small></div><span style="width:44px"></span></div>
   <div class="cift"><div>${bust(j.a||{kad:benKad(),ad:benKad()})}<div class="ad"><b>${esc(j.a&&j.a.ad||benKad())}</b><small>Hazır</small></div></div><div class="sag${k?' bekle':''}">${k?bust(k)+`<div class="ad"><b>${esc(k.ad)}</b><small>Çağrıldı, bekleniyor</small></div>`:`<button type="button" class="bosY" data-i="davet"><span>${I.arti}Davet et</span></button><div class="ad"><b>Boş koltuk</b><small style="color:#C9C5D6">Rakip bekleniyor</small></div>`}</div></div></div>
   <div class="alt"><p class="bilgi"><b>Rakip oturunca oyun kendiliğinden başlar</b>${j.davetli?'Yalnız davet ettiklerin oturabilir.':'Salondaki herkes boş koltuğa oturabilir.'} ${c.length>1?c.length+' oyuncu çağırdın.':''}${red.length?' '+esc(red.map(x=>ilkAd(x.ad)).join(', '))+' şu an gelemiyor.':''}</p><button type="button" class="ana bot" data-i="antren">${I.bot}Beklerken bilgisayarla oyna</button><div class="duo"><button type="button" class="iki" data-i="davet">Davet et</button><button type="button" class="iki" data-i="odaKapat">Odayı kapat</button></div></div></div>`;yuzler()}
async function odaAl(){const m=masa;if(!m)return;sonAl=performance.now();try{const j=await rpc('kht_masa',{p_masa:m.id});if(!kok||masa!==m)return;if(j.durum==='oyunda')return masayaGec(j.id,ek==='bot'&&`${j.b&&j.b.ad||'Rakibin'} masana oturdu, gerçek maç başladı.`);if(j.durum!=='bekliyor'){if(ek==='bot'){masa=null;ek='masa';kanalKapat();return KHT.bekleBitti()}bildir('Odan kapandı.');return lobiKur()}masa=j;odaCiz()}catch(x){if(kok&&masa===m&&!(x&&x.gecici)){bildir(hataM(x))}}}
/* ek: lobi | oda | davet | masa (KHT açık) | bot (KHT'de bilgisayarla oynuyor, odası arkada rakip bekliyor; masa izlenmeye devam eder) */
function masayaGec(id,soz){pencereKapa();masa=null;ek='masa';kanalKapat();KHT.ac(id,soz)}
const ustte=()=>ek==='masa'||ek==='bot';
const gelen=j=>j.durum==='oyunda'?masayaGec(j.id):odaKur(j);

/* ---------- Davet ekranı ---------- */
function davetKur(){pencereKapa();ek='davet';$('yer').dataset.im='';dv.q='';$('yer').innerHTML=`<div class="davet"><div class="bs"><div><button type="button" class="ib" data-i="${masa?'odaya':'lobi'}" aria-label="Kapat">${I.carpi}</button><div><h2>Kimi çağırıyorsun?</h2><small style="font-size:14px;color:#C9C5D6">${masa?esc(masa.ad||'Tavla odası'):'Seçtiğin oyuncu için oda açılır'}, ${HD[masa?masa.hedef:hd]}</small></div></div><div class="arak">${I.ara}<input id="ara" type="search" placeholder="İsim ya da kullanıcı adı" aria-label="İsim ya da kullanıcı adı ara" autocomplete="off" autocapitalize="off" spellcheck="false"></div><div class="sec3" role="group" aria-label="Liste">${[['hepsi','Çevrimiçi'],['parti','Partim'],['rakip','Rakiplerim']].map(([k,a])=>`<button type="button" data-t="${k}" aria-pressed="${k===dv.tur}">${a}</button>`).join('')}</div></div><div class="li" id="li"></div>${masa?'<div class="as"><button type="button" class="ana" data-i="odaya">Odaya dön</button></div>':''}</div>`;
  $('ara').oninput=x=>{dv.q=x.target.value.trim();clearTimeout(arT);arT=setTimeout(davetAl,dv.q?320:0)};davetAl()}
async function davetAl(){const n=++arN,q=dv.q.replace(/^@+/,''),t=dv.tur;kok.querySelectorAll('[data-t]').forEach(b=>{if(b.dataset.t.length>1)b.setAttribute('aria-pressed',!q&&b.dataset.t===t)});if(!$('li').children.length)$('li').innerHTML='<p class="not">Yükleniyor</p>';
  try{let l;if(q){if(q.length<2)return;const r=await rpc('oyuncu_arama',{p_aranan:q,p_il:null,p_parti:null,p_limit:25,p_offset:0}),on=new Map((dv.liste||[]).map(k=>[k.kad,k]));l=(r&&r.oyuncular||[]).filter(k=>k.kad!==benKad()).map(k=>on.get(k.kad)||{kad:k.kad,ad:k.ad||k.ad_soyad||k.kad,il:k.il_ad,acik:null})}
    else{l=await rpc('kht_cevrimici',{p_tur:t});if(t==='hepsi'){dv.liste=l||[];dv.z=performance.now()}}
    if(n!==arN||ek!=='davet'||!$('li'))return;$('li').innerHTML=(l||[]).map(k=>{const g=gitti.has(k.kad),y=k.oyunda||k.kapali;return`<div class="kd"><span>${yuv(k)}${k.acik==null?'':`<i class="${k.acik?'v':''}"></i>`}</span><p><b>${esc(k.ad)}</b><small>@${esc(k.kad)}${k.il?', '+esc(k.il):''}</small></p><button type="button" data-c="${esc(k.kad)}" class="${y&&!g?'yok':''}"${g||y?' disabled':''}>${g?'Gönderildi':k.oyunda?'Oynuyor':k.kapali?'Davet almıyor':'Davet et'}</button></div>`}).join('')||`<p class="not" style="text-align:center;padding:34px 10px">${q?'Bu adda oyuncu yok. Kullanıcı adını tam yazmayı dene.':t==='parti'?'Partinden şu an çevrimiçi kimse yok.':t==='rakip'?'Son günlerde oynadığın rakip yok.':'Şu an başka çevrimiçi oyuncu yok.'}</p>`;yuzler()}
  catch(x){if(n===arN)bildir(hataM(x))}}
async function cagir(b,kad){b.disabled=true;try{if(!masa){masa=await rpc('kht_oda_ac',{p_hedef:hd,p_davetli:true,p_izlenir:true,p_ad:null})}await rpc('kht_davet_et',{p_masa:masa.id,p_kad:kad});gitti.add(kad);b.textContent='Gönderildi';b.className='';bildir('Davet gitti.');const m=masa;const j=await rpc('kht_masa',{p_masa:m.id});if(!kok)return;if(j.durum==='oyunda')return masayaGec(j.id);if(ek==='davet')odaKur(j);gitti.add(kad)}catch(x){b.disabled=false;bildir(hataM(x));if(masa&&ek==='davet'&&!masa._a){masa._a=1}}}

/* ---------- Canlı sinyal ---------- */
function kanalKapat(){try{if(kanal)API.realtimeClient.removeChannel(kanal)}catch{}kanal=null;bagli=false;clearTimeout(kt)}
function kanalAc(ad){kanalKapat();let sb;try{sb=API.realtimeClient}catch{}if(!sb||typeof sb.channel!=='function')return;const ch=sb.channel('salon-'+ad+'-'+Math.random().toString(36).slice(2,8)),gec=()=>{clearTimeout(kt);kt=setTimeout(()=>masa?odaAl():ek==='lobi'&&al(),masa?80:700+Math.random()*1500)};
  ['INSERT','UPDATE'].forEach(v=>ch.on('postgres_changes',{event:v,schema:'public',table:'canli_sinyal',filter:'anahtar=eq.yayin:kht:'+ad},gec));kanal=ch;ch.subscribe(d=>{if(kanal===ch)bagli=d==='SUBSCRIBED'})}
const izin=()=>{try{return!window.YUK||!YUK.otomatik||YUK.otomatik()}catch{return true}};
function vur(){if(!kok||document.hidden||ek==='masa')return;const g=performance.now()-sonAl;if(masa){if(g>(bagli?18000:4000)&&izin())odaAl()}else if(ek==='lobi'&&g>(bagli?40000:20000)&&izin())al()}
const gorundu=()=>{if(!document.hidden&&kok&&ek!=='masa')masa?odaAl():ek==='lobi'&&al()};
const tus=x=>{if(x.key==='Escape'&&kok&&!ustte())SALON.geri()};

const IS={kapat:()=>SALON.kapat(),kural:kuralAc,perde:(b,x)=>{if(x.target===b)pencereKapa()},perdeK:pencereKapa,lobi:()=>lobiKur(),odaya:()=>{if(!masa)return lobiKur();ek='oda';$('yer').dataset.im='';odaCiz();odaAl()},davet:davetKur,ara:()=>{masa=null;gitti=new Set();davetKur()},antren:antrenAc,kur:kurAc,
  hemen:b=>tek(b,()=>rpc('kht_hemen',{p_hedef:hd}).then(gelen)),odaAc:b=>tek(b,()=>{const k=kurA,ad=k.ad.trim();return rpc('kht_oda_ac',{p_hedef:hd,p_davetli:k.davetli,p_izlenir:k.izlenir,p_ad:ad||null}).then(j=>{yaz('salon-oda',ad);gelen(j)})}),
  izlenir:()=>{kurA.izlenir=!kurA.izlenir;const e=kok.querySelector('[data-i=izlenir]');e.setAttribute('aria-checked',kurA.izlenir)},ant:b=>{const v=+b.dataset.v;yaz('salon-bot',v);pencereKapa();if(masa){ek='bot';return KHT.antrenman(v,masa.hedef,true)}ek='masa';kanalKapat();KHT.antrenman(v,hd)},
  otur:b=>tek(b,()=>rpc('kht_katil',{p_masa:+b.dataset.m}).then(j=>masayaGec(j.id))),izle:b=>masayaGec(+b.dataset.m),oda:b=>tek(b,()=>rpc('kht_masa',{p_masa:+b.dataset.m}).then(j=>j.durum==='bekliyor'||j.durum==='oyunda'?gelen(j):al())),
  odaKapat:b=>tek(b,()=>rpc('kht_kalk',{p_masa:masa.id}).then(()=>lobiKur())),red:b=>tek(b,()=>rpc('kht_davet_red',{p_masa:+b.dataset.m}).then(()=>{pencereKapa();return al()})),
  bugun:b=>tek(b,()=>rpc('kht_davet_kapat',{p_kapat:true}).then(()=>{pencereKapa();bildir('Bugün kimse seni masaya çağıramaz.');return al()})),sessiz:b=>tek(b,()=>rpc('kht_davet_kapat',{p_kapat:!S.davetYok}).then(al))};
function tikla(x){const b=x.target.closest('button,[data-i=perde]');if(!b||b.disabled)return;const d=b.dataset;
  if(d.o)oyunSec(d.o);else if(d.h){hd=+d.h;yaz('kht-hd',hd);kok.querySelectorAll('[data-h]').forEach(e=>e.setAttribute('aria-pressed',+e.dataset.h===hd))}
  else if(d.k){kurA.davetli=d.k==='1';kok.querySelectorAll('[data-k]').forEach(e=>e.setAttribute('aria-pressed',(e.dataset.k==='1')===kurA.davetli))}
  else if(d.sr){srT=d.sr;sr=null;kok.querySelectorAll('[data-sr]').forEach(e=>e.setAttribute('aria-pressed',e.dataset.sr===srT));srCiz();srAl()}
  else if(d.t){dv.tur=d.t;dv.q='';$('ara').value='';$('li').innerHTML='';davetAl()}else if(d.c)cagir(b,d.c);else if(d.i&&IS[d.i])IS[d.i](b,x)}

function kur(){const ev=document.createElement('div');ev.id='salonEv';ev.style.cssText='position:fixed;inset:0;z-index:35';document.body.appendChild(ev);kok=ev.attachShadow({mode:'open'});kok.innerHTML=`<style>${CSS}</style><div id="g"><div class="yer" id="yer"></div><div id="perde"></div><div id="tst" role="status"></div></div>`;
  kok.addEventListener('click',tikla);document.addEventListener('keydown',tus);document.addEventListener('visibilitychange',gorundu);try{document.documentElement.style.overflow='hidden'}catch{}saat=setInterval(vur,1000)}
let bnt=0,dogru=false;const bantKapa=()=>{clearTimeout(bnt);const e=document.getElementById('salonBant');if(e)e.remove()};
const SALON=window.SALON={
  /* Sunucu salonu açtıysa görünür. Bilgi KHT.ozet'ten gelir (yarım saatte bir), ayrı istek yapılmaz. */
  varMi(){try{return!!window.KHT&&KHT.varMi()&&KHT.salonMu()}catch{return false}},
  acikMi:()=>!!kok,
  ac(id){if(kok){if(ustte())return SALON.don();return}bantKapa();try{if(typeof modalKapat==='function')modalKapat()}catch{}S=null;sr=null;o=OYUN.find(x=>x.id===id)||OYUN[0];kur();lobiKur()},
  don(m){if(!kok)SALON.ac();else{pencereKapa();sr=null;S=null;try{document.documentElement.style.overflow='hidden'}catch{}if(ek==='bot'&&masa){ek='oda';$('yer').dataset.im='';odaCiz();odaAl()}else lobiKur()}if(m)bildir(m)},
  /* Rakip bekleyen masa (rövanş daveti, Gündem hatırlatması) */
  oda(j){if(!kok){o=OYUN[0];kur()}try{document.documentElement.style.overflow='hidden'}catch{}odaKur(j)},
  /* Sohbet kartı: masan varsa doğrudan oraya */
  gir(){const s=window.KHT&&KHT.sonOzet&&KHT.sonOzet();dogru=!!(s&&s.masam);SALON.ac()},
  kapat(){if(!kok)return;kanalKapat();clearInterval(saat);document.removeEventListener('keydown',tus);document.removeEventListener('visibilitychange',gorundu);const e=document.getElementById('salonEv');if(e)e.remove();kok=null;masa=null;S=null;ek='lobi';try{document.documentElement.style.overflow=''}catch{}},
  geri(){if(!kok||ustte())return false;if($('perde').innerHTML)pencereKapa();else if(ek==='davet')IS[masa?'odaya':'lobi']();else if(ek==='oda')lobiKur();else SALON.kapat();return true},
  /* Kutu sinyali gelince (canli_sinyal.js): davet ya da başlayan masa için üstten kart */
  async davetBak(){if(!SALON.varMi()||document.hidden)return;if(KHT.acikMi()&&!KHT.botMu())return;const t=performance.now();if(t-(SALON._z||-1e9)<2500)return;SALON._z=t;let d;try{d=await rpc('kht_davetim')}catch{return}if(!d||KHT.acikMi()&&!KHT.botMu())return;
    if(kok&&!(KHT.botMu()&&d.masa)){if(d.masam)return masayaGec(d.masam,ek==='bot'&&`${d.kim.ad} masana oturdu, gerçek maç başladı.`);if(ek==='lobi')al();return}if(d.masa&&gordum.has(d.masa))return;if(d.masa)gordum.add(d.masa);bantKapa();
    const e=document.createElement('div');e.id='salonBant';e.setAttribute('role','alert');e.style.cssText='position:fixed;z-index:60;left:12px;right:12px;top:calc(10px + env(safe-area-inset-top,0px));max-width:520px;margin:auto;padding:14px;border-radius:20px;background:linear-gradient(120deg,#43261a,#1d1420);border:1px solid rgba(241,212,138,.55);box-shadow:0 18px 50px rgba(0,0,0,.65);color:#fff;font-size:15px;line-height:1.35';
    const dg='height:46px;border-radius:14px;font:inherit;font-weight:800;font-size:16px;cursor:pointer;';
    e.innerHTML=`<b style="display:block;font-size:17px">${esc(d.kim.ad)} ${d.masam?'masana oturdu, oyun başladı':'seni tavlaya çağırıyor'}</b><span style="color:#E2D3C3">${d.masam?'Süren işliyor.':esc(d.ad?d.ad+', ':'')+HD[d.hedef]}</span><div style="display:grid;grid-template-columns:1fr 1.4fr;gap:8px;margin-top:12px"><button type="button" data-n style="${dg}border:1px solid #6b5648;background:transparent;color:#fff">${d.masam?'Kapat':'Şimdi değil'}</button><button type="button" data-e style="${dg}border:0;background:#FFB35C;color:#14101A">${d.masam?'Masana geç':'Masaya otur'}</button></div>`;
    document.body.appendChild(e);bnt=setTimeout(bantKapa,d.masam?40000:25000);
    e.querySelector('[data-n]').onclick=()=>{bantKapa();if(d.masa)rpc('kht_davet_red',{p_masa:d.masa}).catch(()=>{})};
    e.querySelector('[data-e]').onclick=async()=>{bantKapa();const git=id=>kok?masayaGec(id):KHT.ac(id);if(d.masam)return git(d.masam);try{const j=await rpc('kht_katil',{p_masa:d.masa});git(j.id)}catch(x){try{toast(hataM(x),true)}catch{}}}},
  /* Sohbet › Kanallar'daki büyük kart */
  kart(){const s=window.KHT&&KHT.sonOzet&&KHT.sonOzet(),y=s&&s.sayi,m=s&&s.masam,d=s&&s.davet&&s.davet[0];return`<button type="button" class="salon-kart" data-sh="salon"><img src="${resim('kart2')}" alt="" loading="lazy" onerror="this.remove()"><span class="salon-k-y"><b>Oyun Salonu</b><span>${m?(m.durum==='oyunda'?'Masan seni bekliyor':'Odan rakip bekliyor'):d?esc(d.kim.ad)+' seni çağırıyor':'Oyna, oda kur, izle'}</span><span class="salon-k-a"><span>${y&&y.kisi?'<i></i>'+y.kisi+' kişi masada':'<i></i>Masalar açık'}</span><em>${m&&m.durum==='oyunda'?'Masana dön':'Salona gir'}</em></span></span></button>`},
  _:()=>({ek,S,masa,kok,o,hd})};
const st=document.createElement('style');st.textContent=`.salon-kart{position:relative;display:block;overflow:hidden;width:calc(100% - 32px);height:158px;margin:12px 16px 4px;padding:0;border:0;border-radius:22px;text-align:left;color:#fff;background:linear-gradient(120deg,#221b45,#0d1020);box-shadow:0 18px 40px -22px rgba(140,120,255,.7);cursor:pointer;font:inherit}.salon-kart:active{transform:scale(.985)}.salon-kart img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:100% 50%}.salon-kart::after{content:"";position:absolute;inset:0;background:linear-gradient(90deg,rgba(10,9,24,.93) 18%,rgba(10,9,24,.62) 44%,rgba(10,9,24,0) 66%),linear-gradient(0deg,rgba(10,9,24,.72),rgba(10,9,24,0) 42%)}.salon-k-y{position:absolute;z-index:1;inset:0;padding:16px;display:flex;flex-direction:column;gap:5px}.salon-k-y b{font-family:var(--disp);font-size:27px;line-height:1.05}.salon-k-y>span:nth-child(2){font-size:14px;max-width:44%;line-height:1.35}.salon-k-a{margin-top:auto;display:flex;align-items:center;justify-content:space-between;font-size:13px;font-weight:700}.salon-k-a>span{display:flex;align-items:center;gap:7px}.salon-k-a i{width:8px;height:8px;border-radius:50%;background:#3DDC97}.salon-k-a em{font-style:normal;font-size:14px;padding:9px 15px;border-radius:999px;background:#FFB35C;color:#14101A;font-weight:800}`;document.head.appendChild(st);
})();
