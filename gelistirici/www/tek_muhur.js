/* =====================================================================
   28.12.2026 · TEK MÜHÜR (window.TMH): günde bir sayı, kimsenin seçmediği en küçük sayı kazanır (Ercan: "Tek mühürü yayına al")
   - Sunucu: sql/zz_20261228_tek_muhur.sql (tmh_durum, tmh_bas). Giriş: Oyun Salonu listesindeki kart doğrudan masayı açar.
   - Günlük düzen: 00.00 yeni tur, 21.45 tahminler kapanır, 22.00 kazanan ilan edilir (ad, sayı, 50.000 ₺ ödül). Saatler ve ödül sunucudan gelir.
   - Masa ve mühür 3B çizimdir (docs/salon/muhur-*.webp; kaynak gelistirici/salon/muhur.py). Yazılar kâğıdın eğimine matrix3d ile oturur (KOSE).
   - Ekran sunucuyu sürekli sormaz: açılışta, öne gelince ve süre bitince sorar.
   ===================================================================== */
(function(){
'use strict';
if(window.TMH||!window.OYK)return;
const{esc,rpc,ag,oku,yaz,hataM,I,ik}=OYK,ADRES=(window.SALON_ADRES||'https://feniksklein.github.io/Se-im-Online/salon/');
const SIL=ik('M9 6h11v12H9l-6-6zM12 9.500l5 5M17 9.500l-5 5');
const CSS=`#g{--r:#4FE0A8;--ry:#06201A;background:#090D18}
#yer{background:#090D18}
.ust{position:absolute;z-index:5;left:0;right:0;top:0;display:flex;align-items:center;gap:10px;padding:calc(12px + var(--safeT,0px)) 14px 30px;background:linear-gradient(rgba(5,12,12,.92),rgba(5,12,12,.72) 55%,rgba(5,12,12,0))}
.ust>div{flex:1;text-align:center}.ust h1{font-size:24px}.ust p{font-size:14px;color:#DDE9E3}.ust .ib{background:rgba(10,24,22,.82)}
#sah{position:relative;flex:1 1 0;min-height:190px;overflow:hidden;background:#024C2F}
#kut{position:absolute}#kut img{position:absolute;display:block}#ms{inset:0;width:100%;height:100%;-webkit-mask:linear-gradient(#000 82%,transparent 97%);mask:linear-gradient(#000 82%,transparent 97%)}
#sah::after{content:"";position:absolute;inset:auto 0 0;height:56px;background:linear-gradient(rgba(9,13,24,0),#090D18);pointer-events:none}
#kag{position:absolute;left:0;top:0;width:1340px;height:1000px;transform-origin:0 0;color:#16203A;text-align:center;font-family:var(--disp);font-weight:700;pointer-events:none}
#kag>*{position:absolute;white-space:nowrap}
#ust1{left:0;right:0;top:96px;font-size:78px;color:#6A5B40}
#adi{left:90px;right:90px;top:206px;line-height:1.1}
#odl{left:130px;width:800px;top:812px;font-size:88px;line-height:1;color:#0B5239}
#say{line-height:1;left:110px;width:880px}
#say.cz::after{content:"";position:absolute;left:12%;right:12%;top:46%;height:26px;border-radius:13px;background:#C81E2C;transform:rotate(-12deg)}
#iz{left:872px;top:502px;width:396px;height:396px;transform:rotate(-13deg);mix-blend-mode:multiply;opacity:0}#iz.ok{opacity:1}
#gol{left:850px;top:500px;width:470px;height:440px;border-radius:50%;background:radial-gradient(closest-side,rgba(20,14,6,.62),rgba(20,14,6,0));opacity:0}
#dam{left:60.09%;top:31.94%;width:22.96%;will-change:transform}
#alt{flex:none;background:#090D18;padding:4px 16px calc(16px + var(--safeB,0px));display:grid;gap:10px}
#bil{display:flex;white-space:nowrap;justify-content:space-between;gap:12px;font-size:15px;color:#D9E4DF}#bil b{color:#fff;font-variant-numeric:tabular-nums}
#tus{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:7px}
#tus button{height:clamp(44px,6.9vh,58px);border-radius:14px;background:linear-gradient(#20283F,#171D30);box-shadow:inset 0 1px 0 rgba(255,255,255,.13),0 2px 0 #05070f;font:700 27px/1 var(--disp);display:grid;place-items:center}
#tus button:active{transform:translateY(2px);box-shadow:inset 0 1px 0 rgba(255,255,255,.08)}#tus .k{font-family:inherit;font-size:16px;font-weight:600;color:#D9E4DF}
#mb{height:58px;position:relative;overflow:hidden;touch-action:none;-webkit-touch-callout:none}#mb span{position:relative}#dol{position:absolute;inset:0;background:#fff;opacity:.55;transform:scaleX(0);transform-origin:0 50%}
.kaz{text-align:center;font-size:17px;font-weight:700;color:#7DF0C4;padding-top:4px}.sayac{text-align:center;padding:8px 0 2px}.sayac p{color:#D9E4DF}.sayac .d{font-size:58px;font-variant-numeric:tabular-nums;color:#fff}.sayac .d.y{font-size:32px;padding:14px 0}
.sar{animation:sar .28s}@keyframes sar{25%{transform:translate(2px,5px)}55%{transform:translate(-2px,-2px)}}
@media(max-height:600px){.sayac .d{font-size:44px}#alt{gap:8px}}`;
let K=null,W=null,ek='',sayi='',is=0,bas=null,dk=2,ro=null,zam=null,bit=0,ilanZ=0,mesgul=false,soruT=0,al_n=0;
const $=i=>K&&K.$(i),azH=()=>OYK.azH(),nok=s=>String(s).padStart(2,'0');

/* ---------- Sahne: kâğıdın köşeleri 3B çizimden gelir ---------- */
const KOSE=[[.18544,.35519],[.81456,.35519],[.87026,.77378],[.12974,.77378]];
function egim(s){const[a,b,c,d]=KOSE.map(p=>[p[0]*s,p[1]*s]),w=1340,h=1000,x1=b[0]-c[0],y1=b[1]-c[1],x2=d[0]-c[0],y2=d[1]-c[1],x3=a[0]-b[0]+c[0]-d[0],y3=a[1]-b[1]+c[1]-d[1],t=x1*y2-x2*y1,g=(x3*y2-x2*y3)/t,k=(x1*y3-x3*y1)/t;
  const m=[b[0]-a[0]+g*b[0],d[0]-a[0]+k*d[0],a[0],b[1]-a[1]+g*b[1],d[1]-a[1]+k*d[1],a[1],g,k];
  return`matrix3d(${m[0]/w},${m[3]/w},0,${m[6]/w},${m[1]/h},${m[4]/h},0,${m[7]/h},0,0,1,0,${m[2]},${m[5]},0,1)`}
function yerlestir(){const e=$('sah');if(!e)return;const W_=e.clientWidth,H=e.clientHeight;if(!W_||!H)return;const u=66,s=Math.min(Math.max(W_,Math.min(H,W_*1.2)),(H-u)/.47),y=Math.min(0,Math.max(Math.min(0,H-s),u+(H-u)/2-.565*s));
  Object.assign($('kut').style,{width:s+'px',height:s+'px',left:(W_-s)/2+'px',top:y+'px'});$('kag').style.transform=egim(s)}
/* Mührün yeri: 0 kâğıtta, 1 havada hazır, 2 ekran dışında */
function damga(k){const d=$('dam');if(!d)return;const u=Math.min(1,k),v=Math.max(0,k-1);d.style.transform=`translate(${u*20+v*70}%,${-u*34-v*260}%) scale(${1+u*.09})`;d.style.opacity=v>.97?0:1;$('gol').style.opacity=Math.max(0,1-k*.62)}
function gotur(h,ms,son){const a=dk,t0=performance.now(),n=++is;if(azH()){dk=h;damga(h);return son&&son()}
  (function f(t){if(n!==is||!K)return;const p=Math.max(0,Math.min(1,(t-t0)/ms)),e=1-(1-p)**3;dk=a+(h-a)*e;damga(dk);if(p<1)requestAnimationFrame(f);else if(son)son()})(t0)}
const vur=()=>new Promise(r=>gotur(0,110,()=>{$('iz').classList.add('ok');$('sah').classList.add('sar');try{navigator.vibrate&&navigator.vibrate(35)}catch{}setTimeout(()=>{if(K){$('sah').classList.remove('sar');gotur(2,620)}},azH()?0:260);setTimeout(r,azH()?0:900)}));
const izSil=()=>{$('iz').classList.remove('ok')};
const tl=n=>Math.round(+n||0).toLocaleString('tr-TR')+' ₺';
function kagit(ust,ad,n,renk,odul){$('ust1').textContent=ust;$('odl').textContent=odul||'';$('adi').textContent=ad||'';const s=$('say');s.textContent=n;s.className='';
  if(ad){const e=$('adi'),o=document.createElement('span');o.style.cssText='visibility:hidden;font-size:168px';o.textContent=ad;$('kag').append(o);const w=o.offsetWidth;o.remove();e.style.fontSize=Math.min(168,168*1120/Math.max(1,w))+'px';s.style.cssText='left:230px;width:600px;top:'+(odul?400:425)+'px;font-size:'+(String(n).length>3?330:odul?390:440)+'px'}else s.style.cssText='top:275px;font-size:'+(String(n).length>3?400:560)+'px';if(renk)s.style.color=renk}

/* ---------- Ekranlar ---------- */
const kalan=()=>Math.max(0,Math.ceil((bit-Date.now())/1000)),ilanK=()=>Math.max(0,Math.ceil((ilanZ-Date.now())/1000));
function saat(){if(!K||!W)return;const s=kalan(),q=ek==='bekle'?ilanK():s;if($('ks'))$('ks').textContent=s>=3600?`${Math.floor(s/3600)} sa ${Math.floor(s%3600/60)} dk`:s>=60?`${Math.floor(s/60)} dk ${s%60} sn`:s+' sn';
  const e=$('sy');if(e){const t=q?[q/3600,q%3600/60,q%60].map(x=>nok(Math.floor(x))).join(':'):ek==='sonuc'?'Yeni tur açılıyor':'Sayılar inceleniyor';if(e.textContent!==t){e.textContent=t;e.classList.toggle('y',!q)}}
  if(!s&&!soruT&&!mesgul&&!bas)soruT=setTimeout(()=>{soruT=0;al()},2500+Math.random()*6000)} // herkes aynı anda sormasın
function secCiz(){ek='sec';sayi='';bas=null;izSil();$('alt').innerHTML=`<div id="bil"><span>1 ile ${W.enb} arası</span><span>Kapanışa <b id="ks"></b></span></div><div id="tus">${[1,2,3,4,5,6,7,8,9].map(n=>`<button type="button" data-n="${n}">${n}</button>`).join('')}<button type="button" class="k" data-n="t">Temizle</button><button type="button" data-n="0">0</button><button type="button" data-n="s" aria-label="Son rakamı sil">${SIL}</button></div><button type="button" class="ana" id="mb" data-i="mb"><i id="dol"></i><span></span></button>`;yazCiz();saat()}
function yazCiz(){kagit('Bugünkü sayın','',sayi||'?',sayi?'':'#C3B699');const b=$('mb');b.disabled=!sayi;b.lastElementChild.textContent=sayi?`Basılı tut, ${sayi} sayısını mühürle`:'Önce sayını yaz';if(!bas)gotur(sayi?1:2,420)}
function tusla(n){if(bas||mesgul||ek!=='sec')return;if(n==='t')sayi='';else if(n==='s')sayi=sayi.slice(0,-1);else if(+(sayi+n)>0&&+(sayi+n)<=W.enb)sayi+=n;yazCiz()}
function bekleCiz(canli){ek='bekle';const kap=W.evre==='sayim';if(W.benim)kagit('Bugünkü sayın','',W.benim);else kagit('Bugün mühür basmadın','','–','#C3B699');$('iz').classList.toggle('ok',!!W.benim);if(!canli){is++;dk=2;damga(2)}
  $('alt').innerHTML=`<div class="sayac"><p>${kap?'Tahminler kapandı, kazanan':'Günün kazananı'} ${W.ilan}’de açıklanacak</p><div class="d" id="sy"></div><p>Bugün ${W.kisi} mühür basıldı</p></div>${W.son?'<div class="duo"><button type="button" class="iki" data-i="son">Son kazanan</button><button type="button" class="iki" data-i="cik">Salona dön</button></div>':'<button type="button" class="iki" data-i="cik">Salona dön</button>'}`;saat()}
/* Sayılar 1'den başlayıp tek tek çizilir, tek kalan sayıda mühür iner */
function sonucCiz(){const S=W.son;ek='sonuc';yaz('tmh-gor',S.tur);izSil();is++;dk=2;damga(2);$('alt').innerHTML=(S.ben?`<p class="kaz">Kazandın! ${tl(S.odul)} cüzdanına geçti.</p>`:'')+(W.evre==='bitti'?'<div class="sayac"><p>Yeni tur 00.00’da başlıyor</p><div class="d" id="sy"></div></div><button type="button" class="iki" data-i="cik">Salona dön</button>':`<button type="button" class="ana" data-i="devam" style="margin-top:6px">${W.benim||W.evre!=='acik'?'Bugünkü tura dön':'Bugünkü sayını seç'}</button>`);saat();
  const bitir=()=>{if(S.sayi==null)return kagit('Tek kalan sayı çıkmadı','Kazanan yok','–','#A79A80');kagit('Günün kazananı',S.ad,S.sayi,'',+S.odul>0?tl(S.odul)+' kazandı':'');vur()};if(azH()||S.sayi==null)return bitir();
  const n=++is,adim=Math.max(1,Math.ceil(S.sayi/40));let i=1;(function f(){if(n!==is||!K||ek!=='sonuc')return;if(i>=S.sayi)return bitir();kagit('Tek kalan sayı aranıyor','',i,'#A79A80');$('say').className='cz';const yav=i<4||i>S.sayi-3;i=yav?i+1:Math.min(i+adim,Math.max(i+1,S.sayi-2));setTimeout(f,yav?200:60)})()}
const devam=()=>W.evre==='bitti'?sonucCiz():W.benim||W.evre!=='acik'?bekleCiz():secCiz();
const goster=()=>W.evre!=='sayim'&&W.son&&oku('tmh-gor',0)!==W.son.tur?sonucCiz():devam();

/* ---------- Sunucu ---------- */
const kabulEt=j=>{W=j;bit=Date.now()+j.sn*1000;ilanZ=Date.now()+j.ilan_sn*1000;const o=$('odY');if(o)o.textContent=+j.odul>0?'Günlük ödül '+tl(j.odul):'En küçük tek sayı kazanır'};
async function al(){const n=++al_n;try{const j=await rpc('tmh_durum');if(!K||n!==al_n)return;K.kopuk(false);const e=W;kabulEt(j);if(!j.tur)return; // tur sayılıyor: saat() yeniden sorar
    if(!e||e.tur!==j.tur||e.evre!==j.evre){if(mesgul)return;if(bas)birak(true);goster()}else if(ek==='sec'&&j.benim)bekleCiz();else if(ek==='bekle')bekleCiz();saat()}
  catch(x){if(!K||n!==al_n)return;if(ag(x)){K.kopuk(true);setTimeout(()=>{if(K&&n===al_n&&!document.hidden)al()},5000)}else{K.bildir(hataM(x));if(!W)setTimeout(()=>TMH.kapat(true),1800)}}}
async function muhurle(){if(mesgul||!sayi)return;bas=null;mesgul=true;const s=+sayi;$('mb').disabled=true;const an=vur();
  try{const j=await rpc('tmh_bas',{p_tur:W.tur,p_sayi:s});await an;if(!K)return;kabulEt(j);bekleCiz(true)}
  catch(x){await an;if(!K)return;izSil();K.bildir(hataM(x));mesgul=false;if(ek==='sec')yazCiz();if($('dol'))$('dol').style.transform='';al()}finally{mesgul=false}}
/* Basılı tutunca mühür iner; erken bırakılırsa geri kalkar */
const SURE=800;
function basla(){if(bas||mesgul||!sayi||ek!=='sec'||!kalan())return;const b=bas={t:performance.now()};is++;const a=dk;(function f(t){if(bas!==b||!K)return;const p=Math.min(1,Math.max(0,(t-b.t)/SURE));dk=a+(.42-a)*p;damga(dk);$('dol').style.transform=`scaleX(${p})`;if(p<1)requestAnimationFrame(f);else muhurle()})(b.t)}
function birak(sus){if(!bas||!K)return;bas=null;$('dol').style.transform='';gotur(1,260);if(sus!==true)K.bildir('Mühür geri alınmaz. Basmak için düğmeyi basılı tut.')}

function kural(){K.pencere(`<h2>Nasıl oynanır?</h2><dl><dt>Günde bir sayı seç</dt><dd>1 ile ${W.enb} arasında bir sayı yaz ve mühürle. Mühür geri alınmaz. Sayını öteki oyuncular göremez.</dd><dt>En küçük tek sayı kazanır</dt><dd>1’i iki kişi, 2’yi üç kişi, 3’ü yalnız bir kişi seçtiyse 3 kazanır. Aynı sayıyı seçenler birbirini eler.</dd><dt>Günlük saatler</dt><dd>Tahminler ${W.kapanis}’te kapanır. Kazanan ${W.ilan}’de ilan edilir. Yeni tur 00.00’da başlar.</dd><dt>Ödül ${tl(W.odul)}</dt><dd>Günün kazananının cüzdanına kendiliğinden geçer. Tek kalan sayı çıkmazsa ödül verilmez.</dd><dt>Herkese tek mühür</dt><dd>Bir cihazdan günde bir kez oynanır.</dd></dl><button type="button" class="ana" data-i="perdeK">Anladım</button>`)}
const IS={cik:()=>TMH.kapat(true),kural,son:sonucCiz,devam};
function tikla(b,e){if(b.dataset.n)return tusla(b.dataset.n);if(b.dataset.i==='mb'){if(e&&e.detail===0&&!bas)muhurle();return}const f=IS[b.dataset.i];if(f&&(W&&W.tur||b.dataset.i==='cik'))f()} // detail 0: ekran okuyucu ile basış
const gorundu=()=>{if(document.hidden)birak();else if(K&&!mesgul)al()};
const tus=e=>{if(!K||ek!=='sec'||K.pencereVar())return;if(/^\d$/.test(e.key))tusla(e.key);else if(e.key==='Backspace')tusla('s');else if((e.key==='Enter'||e.key===' ')&&K.kok.activeElement===$('mb')){e.preventDefault();if(!e.repeat)basla()}},tusB=e=>{if(e.key==='Enter'||e.key===' ')birak()};
const DIN=[[document,'visibilitychange',gorundu],[window,'online',gorundu],[window,'pointerup',birak],[window,'pointercancel',birak],[window,'blur',birak],[document,'keydown',tus],[document,'keyup',tusB]];
const TMH=window.TMH={acikMi:()=>!!K,
  ac(){if(K)return;W=null;ek='';sayi='';bas=null;mesgul=false;dk=2;K=OYK.kabuk({id:'muhurEv',css:CSS,tikla,geri:()=>TMH.geri()});
    $('yer').innerHTML=`<div id="sah"><div id="kut"><img id="ms" src="${ADRES}muhur-masa.webp" alt=""><div id="kag"><div id="ust1"></div><div id="adi"></div><div id="say"></div><div id="odl"></div><div id="gol"></div><img id="iz" src="${ADRES}muhur-iz.webp" alt=""></div><img id="dam" src="${ADRES}muhur-damga.webp" alt=""></div></div><div class="ust"><button type="button" class="ib" data-i="cik" aria-label="Salona dön">${I.geri}</button><div><h1>Tek Mühür</h1><p id="odY">En küçük tek sayı kazanır</p></div><button type="button" class="ib" data-i="kural" aria-label="Nasıl oynanır?">${I.soru}</button></div><div id="alt"><div class="sayac"><p>Masa hazırlanıyor</p></div></div>`;
    damga(2);yerlestir();if(window.ResizeObserver){ro=new ResizeObserver(yerlestir);ro.observe($('sah'))}
    $('alt').addEventListener('pointerdown',e=>{if(e.target.closest('#mb')){e.preventDefault();basla()}});$('alt').addEventListener('contextmenu',e=>e.preventDefault());
    for(const[h,o,f]of DIN)h.addEventListener(o,f);zam=setInterval(saat,500);al()},
  kapat(salon){if(!K)return;is++;clearInterval(zam);clearTimeout(soruT);soruT=0;if(ro)ro.disconnect();ro=null;for(const[h,o,f]of DIN)h.removeEventListener(o,f);K.kapat();K=null;W=null;bas=null;if(salon&&window.SALON)SALON.don()},
  geri(){if(!K)return false;if(K.pencereVar())K.pencereKapa();else TMH.kapat(true);return true},
  _:()=>({K,W,ek,sayi,dk,mesgul})};
})();
