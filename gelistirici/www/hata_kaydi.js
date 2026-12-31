/* 31.12.2026 (Ercan: "Düzelt yayına al") · HATA KAYDI, BÜTÜN EKRANLAR
   Bir ekran çökerse, düğme çalışmazsa, sunucu işlevi bozulursa ya da ekran 4 saniyeden uzun donarsa teknik nedeni
   sessizce oyun.istemci_hata'ya yazılır. Oyuncu bir şey görmez. <head>'in başında yüklenir ki açılış hataları da yakalansın.
   Yazılmayanlar: oyunun kendi uyarıları ("Paran yetmiyor"), internet kopması, reklam engelleyici ve benzeri gürültü.
   Sınır: açılış başına 6 farklı hata; sunucu aynı oyuncunun aynı hatasını günde bir kez alır. Bağlantılar: index.html hataCevir (yakala) ve rpcGonder (sunucu). */
(function(){'use strict';
if(window.HATAK)return;
const TEKNIK=/is not (a function|defined|an object|iterable|a constructor)|is undefined|cannot (read|set|access|convert|destructure)|can't find variable|undefined is not|null is not|unexpected (token|end|identifier)|maximum call stack|invalid (regular|array|date|time)|before initialization|quota|not a valid selector|out of memory/i;
const GURULTU=/failed to fetch|load failed|networkerror|network request|abort|script error|resizeobserver|notallowed|play\(\)|the operation is insecure|importing a module|dynamically imported|webkit\.messageHandlers|__gCrWeb|extension/i;
const TIP=/^(TypeError|ReferenceError|RangeError|SyntaxError|InternalError|InvalidStateError|HierarchyRequestError|NotFoundError)$/;
const EN=6,gorulen=new Set(),kuyruk=[],t0=Date.now();let sayac=0,saat=0,dondu=0;
const temiz=(s,n)=>String(s==null?'':s).replace(/eyJ[\w-]{8,}[\w.-]*/g,'…').replace(/([?#])[^\s:)'"]+/g,'$1…').replace(/[\w.+-]+@[\w-]+\.[\w.]+/g,'…').slice(0,n);
function ekran(){let a='',b='';try{a=String(D.sekme||'')}catch{}
  try{const k=[...document.body.children].filter(x=>x.shadowRoot&&x.id).pop();if(k)b=k.id;else{const h=document.querySelector('#app h1,#icerik h1');if(h)b=h.textContent.trim().slice(0,40)}}catch{}
  return(a||'acilis')+(b?' / '+b:'')}
function yaz(tur,mesaj,yigin){try{
  mesaj=temiz(mesaj,400).replace(/^(Uncaught )?(\w*Error: )?/,'');if(!mesaj||GURULTU.test(mesaj)||sayac>=EN)return false;const e=ekran(),k=mesaj+'|'+e;if(gorulen.has(k))return false;gorulen.add(k);sayac++;
  const C=window.Capacitor;let p='web';try{if(C&&C.isNativePlatform&&C.isNativePlatform())p=C.getPlatform()}catch{}
  kuyruk.push({p_ekran:temiz(tur+': '+e,80),p_mesaj:mesaj,p_yigin:temiz(yigin,2500),p_tarayici:temiz((window.UYGULAMA_SURUM||'?')+' '+p+' '+innerWidth+'x'+innerHeight+' '+navigator.userAgent,300)});
  if(!saat)saat=setTimeout(gonder,1500);return true}catch{return false}}
/* Giriş yapılmadan sunucu kaydı kabul etmez: oyuncu girene kadar en çok 5 dakika bekler. */
function gonder(){saat=0;if(!kuyruk.length)return;let hazir=false;try{hazir=!!(API&&API.rpc&&D.durum&&D.durum.profil)}catch{}
  if(!hazir||navigator.onLine===false){if(Date.now()-t0<3e5)saat=setTimeout(gonder,5000);else kuyruk.length=0;return}
  const o=kuyruk.shift();Promise.resolve().then(()=>API.rpc('istemci_hata_kaydet',o)).catch(()=>{});if(kuyruk.length)saat=setTimeout(gonder,1500)}
addEventListener('error',x=>{if(!x.message||(!x.error&&!x.filename))return;yaz('cokme',x.message,x.error&&x.error.stack||x.filename+':'+x.lineno+':'+x.colno)});
addEventListener('unhandledrejection',x=>{const r=x.reason;if(r&&(TIP.test(r.name)||TEKNIK.test(r.message||'')))yaz('cokme',r.message,r.stack)});
/* Donma: yalnız destekleyen telefonlarda (Android). İlk 30 saniye oyunun açılışıdır, sayılmaz. */
try{if(window.PerformanceObserver&&(PerformanceObserver.supportedEntryTypes||[]).includes('longtask'))new PerformanceObserver(l=>{for(const e of l.getEntries())if(e.duration>=4000&&e.startTime>3e4&&!dondu&&!document.hidden){dondu=1;yaz('donma','Ekran '+(e.duration<8000?'4-8':e.duration<15000?'8-15':'15+')+' saniye dondu','')}}).observe({entryTypes:['longtask']})}catch{}
window.HATAK={
  /* Modüllerin yakalayıp oyuncuya gösterdiği yazı: teknik bir çökmeyse kaydet. */
  yakala(m){if(TEKNIK.test(m))yaz('yakalanan',m,new Error().stack)},
  /* Sunucu işlevi hatası. P0001 = oyunun kendi kuralı/uyarısı. */
  sunucu(fn,h,durum){try{const k=String(h&&h.code||'');if(fn==='istemci_hata_kaydet'||!k||k==='P0001'||/^PGRST(30|0)/.test(k)||durum===401||GURULTU.test(h.message||''))return;yaz('sunucu',fn+' ['+k+'] '+h.message,h.details||h.hint||'')}catch{}},
  _:()=>({kuyruk,sayac})};
})();
