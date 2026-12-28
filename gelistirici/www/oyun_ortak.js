/* 28.12.2026 · OYUN SALONU ORTAK PARÇALARI (window.OYK): duvar.js ve parti_oyun.js kullanır.
   Gölge kökte tam ekran kabuk, pencere, uyarı, oyuncu yüzü, canlı sinyal, şikâyet. Tavla (kiraathane.js) ve lobi (oyun_salonu.js) kendi kopyasını kullanır. */
(function(){
'use strict';
if(window.OYK)return;
const esc=v=>String(v==null?'':v).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const hataM=x=>{const m=x&&x.message||String(x||'');try{return typeof hataCevir==='function'?hataCevir(m):m}catch{return m}};
/* 12 sn'de yanıt gelmezse bağlantı kopmuş sayılır (oyun düşmez, yeniden sorulur) */
const rpc=(f,a)=>{let z;return Promise.race([API.rpc(f,a||{}),new Promise((_,h)=>{z=setTimeout(()=>h(Object.assign(new Error('Bağlantı zayıf, yeniden deniyorum.'),{gecici:true})),12000)})]).finally(()=>clearTimeout(z))};
const ag=x=>!!x&&(x.gecici||navigator.onLine===false||/fetch|network|load failed|timeout|bağlantı/i.test(x.message||''));
const oku=(k,v)=>{try{return JSON.parse(localStorage.getItem(k))??v}catch{return v}},yaz=(k,v)=>{try{localStorage.setItem(k,JSON.stringify(v))}catch{}};
const benKad=()=>{try{return D.durum.profil.kad}catch{return''}},ilkAd=a=>String(a||'').trim().split(/\s+/)[0];
const harf=a=>esc(String(a||'?').trim().charAt(0).toLocaleUpperCase('tr'));
const ik=d=>`<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="${d}"/></svg>`;
const I={geri:ik('M15 5l-7 7 7 7'),carpi:ik('M6 6l12 12M18 6L6 18'),soru:ik('M12 3a9 9 0 100 18 9 9 0 000-18M9.500 9.500a2.500 2.500 0 114 2c-1 .700-1.500 1.200-1.500 2.200M12 16.800v.1'),goz:ik('M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM12 9.200a2.800 2.800 0 100 5.600 2.800 2.800 0 000-5.600'),ok:ik('M4 12h15M13 6l6 6-6 6'),
  geriAl:ik('M9 7L4 12l5 5M4 12h10a6 6 0 010 12'),cop:ik('M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13'),kalp:ik('M12 20S4 14.500 4 9a4 4 0 018-1.500A4 4 0 0120 9c0 5.500-8 11-8 11z'),bayrak:ik('M6 21V4M6 4h11l-2 4 2 4H6'),buyut:ik('M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5'),yildiz:ik('M12 3l2.700 5.700 6.300.900-4.500 4.300 1.100 6.200L12 17.100 6.400 20.100l1.100-6.200L3 9.600l6.300-.900z'),kilit:ik('M6 11h12v9H6zM8.500 11V8a3.500 3.500 0 017 0v3'),kupa:ik('M8 4h8v5a4 4 0 01-8 0zM8 5H4c0 4 2 5 4 5M16 5h4c0 4-2 5-4 5M12 13v4M8 20h8')};
const yuv=(k,c)=>`<span class="yuv${c?' '+c:''}" data-yuz="${esc(k&&k.kad||'')}" aria-hidden="true">${k&&k.bot?ik('M12 3.500v3M6 7h12a2 2 0 012 2v8a2 2 0 01-2 2H6a2 2 0 01-2-2V9a2 2 0 012-2zM9 12v1.500M15 12v1.500'):harf(k&&k.ad)}</span>`;
const bust=k=>`<span class="bust" data-yuz="${esc(k&&k.kad||'')}" data-b="1" aria-hidden="true"><b>${harf(k&&k.ad)}</b></span>`;
async function yuzler(kok){if(!kok)return;const l=[...kok.querySelectorAll('[data-yuz]:not([data-yuz=""]):not([data-t])')];if(!l.length)return;l.forEach(x=>x.dataset.t=1);
  try{await kimlikYukle([...new Set(l.map(x=>x.dataset.yuz))])}catch{return}
  for(const x of l)try{const k=kimlik(x.dataset.yuz),a=k&&k.avatar;if(!a)continue;
    if(window.KRK&&KRK.kodMu(a))(x.dataset.b?KRK.buyuk(a):KRK.mini(a)).then(u=>{const i=new Image();i.alt='';i.onload=()=>{x.textContent='';x.append(i)};i.src=u},()=>{});
    else if(!x.dataset.b)x.innerHTML=portreSvg(a,{ad:x.dataset.yuz});else x.innerHTML=`<b style="overflow:hidden">${portreSvg(a,{ad:x.dataset.yuz})}</b>`}catch{}}
const CSS=`
:host{all:initial}
#g{color-scheme:dark;--disp:"Kurul Display","Arial Narrow","Roboto Condensed",sans-serif;--r:#FFB35C;--zem:#070914;--pan:#161A2C;--sol:#C9C5D6;position:absolute;inset:0;background:var(--zem);color:#F6F4F0;font:15px/1.38 -apple-system,BlinkMacSystemFont,"SF Pro Text",Inter,Roboto,"Segoe UI",system-ui,sans-serif;overflow:hidden;-webkit-text-size-adjust:100%;-webkit-user-select:none;user-select:none}
*,*::before,*::after{box-sizing:border-box;min-width:0;-webkit-tap-highlight-color:transparent}
h1,h2,h3,p{margin:0}h1,h2,h3,.d{font-family:var(--disp);font-weight:700;line-height:1.08}
button,input,textarea{font:inherit;color:inherit}button{background:none;border:0;padding:0;cursor:pointer;touch-action:manipulation}
button:focus-visible,input:focus-visible,textarea:focus-visible,canvas:focus-visible{outline:2px solid #fff;outline-offset:2px}button:active{transform:scale(.98)}button:disabled{cursor:default;transform:none}
[hidden]{display:none!important}img,canvas,svg{display:block}
.i{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:2.1;stroke-linecap:round;stroke-linejoin:round;flex:none}
#yer{position:absolute;inset:0;max-width:620px;margin:auto;display:flex;flex-direction:column;overflow:hidden}
.bar{display:flex;align-items:center;gap:10px;padding:calc(12px + var(--safeT,0px)) 16px 10px;flex:none}.bar>div{flex:1}.bar h1{font-size:23px}.bar small{display:block;font-size:14px;color:var(--sol);margin-top:1px}
.ib{width:44px;height:44px;border-radius:14px;background:var(--pan);display:grid;place-items:center;flex:none;position:relative}
.ana{height:54px;border-radius:17px;background:var(--r);color:var(--ry,#14101A);font-size:17px;font-weight:800;width:100%;padding:0 12px}.ana:disabled{background:#23273C;color:#B9B5C8}
.iki{height:54px;border-radius:17px;border:1px solid #454A66;background:var(--pan);font-size:16px;font-weight:700;width:100%;padding:0 10px}.iki:disabled{color:#9a96aa}
.duo{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.yuv{display:grid;place-items:center;overflow:hidden;border-radius:50%;width:40px;height:40px;background:linear-gradient(160deg,#4d5a8c,#2f3a64);font:700 17px/1 var(--disp);flex:none;color:#fff}.yuv img,.yuv svg:not(.i){width:100%;height:auto;align-self:start}.yuv .i{width:58%;height:58%}
.bust{display:block;overflow:hidden}.bust img,.bust svg{width:100%;height:100%;object-fit:contain;object-position:50% 100%}.bust b{display:grid;place-items:center;width:62%;aspect-ratio:1;margin:22% auto 0;border-radius:50%;background:linear-gradient(160deg,#5b6794,#39436b);font:700 34px/1 var(--disp)}
.perde{position:absolute;inset:0;z-index:20;background:rgba(5,7,14,.7);display:flex;align-items:flex-end;justify-content:center;animation:be .2s}
.kagit{width:100%;max-width:620px;max-height:calc(100% - var(--safeT,0px) - 20px);overflow-y:auto;background:var(--kag,#111424);border-radius:28px 28px 0 0;padding:20px 18px calc(18px + var(--safeB,0px));display:flex;flex-direction:column;gap:13px;animation:yu .3s cubic-bezier(.2,.8,.2,1);overscroll-behavior:contain}.kagit>*{flex:none}
@keyframes be{from{opacity:0}}@keyframes yu{from{transform:translateY(60px)}}
.kagit h2{font-size:29px}.kagit dl{margin:0}.kagit dt{font-weight:700}.kagit dd{margin:2px 0 13px;color:#D5D1E0}.kagit p{color:#D5D1E0}
input,textarea{width:100%;border:1px solid #454A66;border-radius:14px;background:#1A1E33;font-size:16px;padding:12px 14px;-webkit-appearance:none;appearance:none;-webkit-user-select:text;user-select:text}input{height:50px}input::placeholder,textarea::placeholder{color:#A8A4BA}
.sr{display:grid;grid-template-columns:26px 40px minmax(0,1fr) auto;gap:11px;align-items:center;padding:8px 0;border-bottom:1px solid rgba(255,255,255,.08)}.sr b{font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.sr .d{font-size:20px;color:#F1D48A}.sr .d:first-child{color:#B4B0C4;text-align:center}.sr.ben{background:rgba(255,255,255,.07);border-radius:14px;padding-inline:8px;margin-inline:-8px}
#kop{position:absolute;z-index:30;left:16px;right:16px;top:calc(66px + var(--safeT,0px));margin:auto;width:fit-content;max-width:480px;background:#3b2a12;color:#FFE1A8;font-size:14px;font-weight:600;padding:8px 14px;border-radius:12px;text-align:center}
#tst{position:absolute;z-index:40;left:16px;right:16px;top:calc(12px + var(--safeT,0px));margin:auto;width:fit-content;max-width:480px;background:#fff;color:#14182a;font-weight:600;padding:12px 18px;border-radius:14px;opacity:0;transform:translateY(-10px);transition:.22s;pointer-events:none;text-align:center}#tst.ac{opacity:1;transform:none}
@media(prefers-reduced-motion:reduce){*,*::before,*::after{animation:none!important;transition:none!important}}
`;
/* Tam ekran kabuk. o: {id, css, tikla(düğme,olay), geri()} → {kok,$,bildir,pencere,pencereKapa,kopuk,yuz,kapat} */
function kabuk(o){
  const ev=document.createElement('div');ev.id=o.id;ev.style.cssText='position:fixed;inset:0;z-index:36';document.body.appendChild(ev);const kok=ev.attachShadow({mode:'open'});
  kok.innerHTML=`<style>${CSS}${o.css||''}</style><div id="g"><div id="yer"></div><div id="perde"></div><div id="kop" role="status" hidden>Bağlantı koptu, yeniden bağlanıyorum…</div><div id="tst" role="status"></div></div>`;
  const $=i=>kok.getElementById(i);let bt=0,kapali=false;
  const K={kok,$,bildir(m){const e=$('tst');e.textContent=m;e.classList.add('ac');clearTimeout(bt);bt=setTimeout(()=>e.classList.remove('ac'),3600)},
    pencere(h){$('perde').innerHTML=`<div class="perde" data-i="perde"><div class="kagit" role="dialog" aria-modal="true">${h}</div></div>`;K.yuz()},pencereKapa(){$('perde').innerHTML=''},pencereVar:()=>!!$('perde').innerHTML,
    kopuk(v){if(!kapali)$('kop').hidden=!v},yuz:()=>yuzler(kok),acik:()=>!kapali,
    kapat(){if(kapali)return;kapali=true;document.removeEventListener('keydown',tus);ev.remove();try{document.documentElement.style.overflow=''}catch{}}};
  const tus=x=>{if(x.key==='Escape')o.geri()};document.addEventListener('keydown',tus);
  kok.addEventListener('click',x=>{const b=x.target.closest('button,[data-i=perde]');if(!b||b.disabled)return;if(b.dataset.i==='perde'){if(x.target===b&&!o.zorunlu)K.pencereKapa();return}if(b.dataset.i==='perdeK')return K.pencereKapa();o.tikla(b,x)});
  try{document.documentElement.style.overflow='hidden'}catch{}return K}
/* Düğmeyi iş bitene kadar kilitler, hatayı gösterir */
const tek=(K,b,f)=>{if(b)b.disabled=true;return Promise.resolve().then(f).catch(x=>{if(K.acik())K.bildir(hataM(x))}).finally(()=>{if(b&&b.isConnected)b.disabled=false})};
const izin=()=>{try{return!window.YUK||!YUK.otomatik||YUK.otomatik()}catch{return true}};
function kanal(ad,f){let ch=null,bagli=false;try{const sb=API.realtimeClient;if(sb&&typeof sb.channel==='function'){ch=sb.channel('oyk-'+ad+'-'+Math.random().toString(36).slice(2,8));['INSERT','UPDATE'].forEach(v=>ch.on('postgres_changes',{event:v,schema:'public',table:'canli_sinyal',filter:'anahtar=eq.yayin:'+ad},f));ch.subscribe(d=>{const y=d==='SUBSCRIBED';if(y&&!bagli)f();bagli=y})}}catch{}
  return{bagli:()=>bagli,kapat(){try{if(ch)API.realtimeClient.removeChannel(ch)}catch{}ch=null;bagli=false}}}
const NEDEN=[['uygunsuz','Uygunsuz çizim ya da yazı'],['hakaret','Hakaret, küfür'],['nefret','Nefret söylemi'],['taciz','Taciz, tehdit']];
const sikayetH=(baslik,alt)=>`<h2>${esc(baslik)}</h2><p>${alt}</p>${NEDEN.map(([k,a])=>`<button type="button" class="iki" data-i="sikayet" data-v="${k}">${a}</button>`).join('')}<button type="button" class="ana" data-i="perdeK">Vazgeç</button>`;
const sikayet=(kad,neden,yazi)=>rpc('sikayet_et',{p_tur:'oyuncu',p_id:null,p_kad:kad,p_neden:neden,p_aciklama:yazi});
const once=s=>{s=+s||0;return s<60?'az önce':s<3600?Math.floor(s/60)+' dakika önce':s<86400?Math.floor(s/3600)+' saat önce':Math.floor(s/86400)+' gün önce'};
window.OYK={esc,hataM,rpc,ag,oku,yaz,benKad,ilkAd,ik,I,yuv,bust,yuzler,kabuk,tek,izin,kanal,sikayetH,sikayet,once,azH:()=>matchMedia('(prefers-reduced-motion:reduce)').matches};
})();
