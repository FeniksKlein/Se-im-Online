/* =====================================================================
   29.12.2026 · YILBAŞI TOMBALASI (window.TMB): 31 Aralık gecesi iki tur, bedava kart (Ercan: "Ekle")
   - Sunucu: sql/zz_20261229_yilbasi_tombala.sql (tmb_durum, tmb_kart_al, tmb_cekilis). Giriş: Oyun Salonu'ndaki kart doğrudan bu ekranı açar.
   - Kart bedava, ek kart yok, ödül para değil (rozet ve makam odası eşyası).
   - Eş zaman: sayı sunucuda T anında çekilir, telefonlar T ile T+11 sn arasında dağınık sorar, hepsi T+goster (16) sn'de aynı anda gösterir.
   - Çinko ve tombala bu ekranda oyuncunun kartından bulunur; ödülü sunucu kendi hesabıyla verir.
   - Çizimler docs/salon/tombala*.webp (kaynak gelistirici/salon/tombala.py).
   ===================================================================== */
(function(){
'use strict';
if(window.TMB||!window.OYK)return;
const{esc,rpc,ag,oku,yaz,hataM,I}=OYK,ADRES=(window.SALON_ADRES||'https://feniksklein.github.io/Se-im-Online/salon/')+'tombala';
const OD=[['Birinci çinko','kure','Kar küresi'],['İkinci çinko','cam','Işıklı çam'],['Tombala','rozet','Altın rozet']],CIN=['Birinci çinkoya','İkinci çinkoya','Tombalaya'],res=x=>`${ADRES}-${x}.webp`;
const CSS=`#g{--r:#FF6B5E;--ry:#23060A;--zem:#16050A;--pan:#2A0D15;--sol:#E3C9C4;--kag:#260B13;--mur:#16203A}
#yer{background:#16050A}.iki{border-color:#6A323C}.ana:disabled{background:#3A1A22;color:#E3C9C4}
#kay{flex:1;overflow-y:auto;overflow-x:hidden;overscroll-behavior:contain;padding-bottom:calc(20px + var(--safeB,0px));scrollbar-width:none}#kay::-webkit-scrollbar{display:none}
#kar{position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:4}
.ust{position:absolute;z-index:6;left:0;right:0;top:0;display:flex;align-items:center;gap:10px;padding:calc(12px + var(--safeT,0px)) 14px 34px;background:linear-gradient(rgba(22,5,10,.94),rgba(22,5,10,.7) 55%,rgba(22,5,10,0));pointer-events:none}
.ust>*{pointer-events:auto}.ust>div{flex:1;text-align:center}.ust h1{font-size:24px}.ust p{font-size:14px;color:var(--sol)}.ust .ib{background:rgba(42,13,21,.88)}
.res{position:relative}.res img{width:100%;aspect-ratio:936/1152;object-fit:cover;background:#3b0a14}.res::after{content:"";position:absolute;inset:auto 0 0;height:36%;background:linear-gradient(rgba(22,5,10,0),rgba(22,5,10,.9) 55%,#16050A 88%)}
.ic{position:relative;z-index:5;padding:0 16px;display:grid;gap:14px}.res+.ic{margin-top:-56px}
.say{text-align:center}.say p{font-size:16px;color:var(--sol)}.say .d{font-size:60px;font-variant-numeric:tabular-nums}.say .d.y{font-size:32px;padding:12px 0}
.od{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;text-align:center}.od>div{background:linear-gradient(#3A121C,#250A12);border-radius:18px;padding:10px 6px 12px}
.od img{height:76px;margin:0 auto 6px;object-fit:contain}.od b{display:block;font:700 18px/1.1 var(--disp)}.od span{display:block;font-size:14px;line-height:1.25;color:var(--sol);margin-top:3px;overflow-wrap:anywhere}
.od .ok{background:linear-gradient(#7A5A1C,#3E2A0C)}.od .ok span{color:#fff}.od .ben{background:linear-gradient(#C8323A,#6E101E)}.od .ben span{color:#fff}.od.k img{height:44px}
#sah{position:relative;height:clamp(236px,36vh,350px);background:#3b0a14 url(${res('perde')}) 50% 30%/cover;overflow:hidden}#sah::after{content:"";position:absolute;inset:auto 0 0;height:90px;background:linear-gradient(rgba(22,5,10,0),#16050A)}
#tas{position:absolute;z-index:2;left:50%;top:59%;width:clamp(128px,20vh,178px);aspect-ratio:1;transform:translate(-50%,-50%);background:url(${res('tas')}) 50%/contain no-repeat;display:grid;place-items:center;text-align:center;color:var(--mur);font:700 clamp(58px,9.4vh,80px)/1 var(--disp);filter:drop-shadow(0 16px 14px rgba(0,0,0,.55))}
#tas.gel{animation:gel .55s cubic-bezier(.2,.9,.25,1.15)}@keyframes gel{from{transform:translate(-190%,-20%) rotate(-300deg);opacity:.2}}#tas.bos{font-size:23px;line-height:1.05}
#son{position:relative;z-index:5;display:flex;justify-content:center;gap:8px;margin-top:-30px;min-height:46px}#son i{width:46px;height:46px;background:url(${res('tas')}) 50%/contain;display:grid;place-items:center;font:700 19px/1 var(--disp);color:var(--mur)}#son i+i{opacity:.88}
#cekI{padding-top:10px;gap:11px}.bil{display:flex;justify-content:space-between;gap:10px;font-size:15px;color:var(--sol)}.bil b{color:#fff;font-variant-numeric:tabular-nums}
.kart{background:#FAF1DE;border-radius:16px;padding:10px;box-shadow:0 14px 30px rgba(0,0,0,.45),inset 0 0 0 3px #FAF1DE,inset 0 0 0 4px #C99B45}
.sira{display:grid;grid-template-columns:repeat(9,minmax(0,1fr));gap:4px;padding:2px;border-radius:9px}.sira+.sira{margin-top:3px}.sira.dolu{background:#D9A441}
.h{aspect-ratio:1/1.1;border-radius:7px;display:grid;place-items:center;font:700 clamp(18px,5.4vw,28px)/1 var(--disp);color:var(--mur);background:#FFFCF4;position:relative}.h.y{background:#741324}
.h.v{color:#fff}.h.v::before{content:"";position:absolute;inset:4% 0;margin:auto;aspect-ratio:1;max-width:94%;border-radius:50%;background:radial-gradient(circle at 36% 28%,#FF8A7C,#D3222F 58%,#97101F);box-shadow:0 2px 3px rgba(60,10,10,.5)}.h.v span{position:relative}
.h.yeni::before{animation:pul .45s cubic-bezier(.2,1.6,.4,1)}@keyframes pul{from{transform:scale(2.4);opacity:0}}.h.tek{box-shadow:inset 0 0 0 3px #D3222F;animation:tek 1s infinite alternate}@keyframes tek{to{background:#FFD9A0}}
.ger{text-align:center;font-weight:700;color:#FFD7A0;min-height:21px}.nt{text-align:center;font-size:15px;color:var(--sol)}
.kut{text-align:center}.kut img{height:180px;margin:0 auto;object-fit:contain}.kagit.kutK h2,.kut h2{font-size:42px}.kut .ad{font:700 24px/1.15 var(--disp);color:#fff;margin-top:8px;overflow-wrap:anywhere}.kut p{margin-top:8px;color:var(--sol)}
.t90{display:grid;grid-template-columns:repeat(10,minmax(0,1fr));gap:4px}.t90 i{font:700 17px/1 var(--disp);aspect-ratio:1;display:grid;place-items:center;border-radius:50%;background:#3A141D;color:#D9B7B2}.t90 .v{background:#FAF1DE;color:var(--mur)}
.kz{display:grid;gap:10px}.kz>div{display:grid;grid-template-columns:70px minmax(0,1fr);gap:14px;align-items:center;background:linear-gradient(100deg,#3A121C,#250A12);border-radius:20px;padding:12px}.kz .ben{background:linear-gradient(100deg,#A8222E,#4E0C17)}.kz img{height:70px;margin:auto;object-fit:contain}.kz h3{font-size:21px}.kz p{font-size:16px;overflow-wrap:anywhere}.kz small{font-size:14px;color:var(--sol)}
.sb{height:190px;background:#3b0a14 url(${res('perde')}) 50% 12%/cover;position:relative}.sb::after{content:"";position:absolute;inset:0;background:linear-gradient(rgba(22,5,10,.2),#16050A)}.sb+.ic{margin-top:-78px}.sb+.ic h2{font-size:38px;text-align:center}
#konf{position:absolute;inset:0;width:100%;height:100%;z-index:32;pointer-events:none}`;
let K=null,J=null,C=null,ek='',bas=0,g=-1,zam=0,al_n=0,sor=0,mesgul=false,ro=null,raf=0,kut=0,sonGor=0;
const $=i=>K&&K.$(i),azH=()=>OYK.azH(),nok=s=>String(s).padStart(2,'0'),tur=i=>J&&J.turlar.find(t=>t.id===i),bekleyen=()=>J.turlar.find(t=>t.durum==='bekliyor'),kartim=()=>{const t=C&&tur(C.tur);return t&&t.kart};
const kalan=t=>Math.max(0,Math.ceil((t.bit-Date.now())/1000)),dagit=t=>Math.max(0,Math.ceil((t.dag_bit-Date.now())/1000));
const gunAd=t=>t.gun===0?'Bu gece':t.gun===1&&new Date().getHours()>=3?'Yarın gece':'31 Aralık';
const sureY=s=>s>=86400?`${Math.floor(s/86400)} gün ${Math.floor(s%86400/3600)} sa`:[s/3600,s%3600/60,s%60].map(x=>nok(Math.floor(x))).join(':');
const satir=k=>[0,1,2].map(r=>k.slice(r*9,r*9+9));
/* Kartın her sırası kaçıncı sayıda doldu (dolmadıysa sonsuz), küçükten büyüğe */
function doldu(k){if(!k||!C)return[1/0,1/0,1/0];const y={};(C.sira||[]).forEach((x,i)=>y[x]=i+1);return satir(k).map(r=>Math.max(...r.filter(Boolean).map(x=>y[x]||1/0))).sort((a,b)=>a-b)}
const bende=q=>C.z.length>q&&doldu(kartim())[q]===C.z[q];
const toplam=()=>C&&C.z.length>2?C.z[2]:1/0;
const adlar=k=>{const l=k.ad||[],n=k.n;return l.slice(0,3).map(esc).join(', ')+(n>3?` ve ${n-3} kişi daha`:'')};
const kartH=(k,m,son)=>`<div class="kart" role="img" aria-label="Tombala kartın: ${satir(k).map(r=>r.filter(Boolean).join(' ')).join(', ')}">${satir(k).map(r=>{const s=r.filter(Boolean),e=s.filter(x=>!m.has(x));return`<div class="sira${e.length?'':' dolu'}">${r.map(x=>x?`<div class="h${m.has(x)?' v':''}${x===son?' yeni':''}${e.length===1&&x===e[0]?' tek':''}"><span>${x}</span></div>`:'<div class="h y"></div>').join('')}</div>`}).join('')}</div>`;
const odH=(c,f)=>`<div class="od${c?' k':''}">${OD.map((o,q)=>{const[s,a]=f(q,o);return`<div${s?` class="${s}"`:''}><img src="${res(o[1])}" alt=""><b>${o[0]}</b><span>${a}</span></div>`}).join('')}</div>`;

/* ---------- Bekleme ekranı ---------- */
function evCiz(){ek='ev';g=-1;const t=bekleyen();$('alt1').textContent='Kart bedava';if(!t)return sonCiz();const k=t.kart,b=J.turlar.find(x=>x.durum==='bitti'&&x.kisi);
  $('kay').innerHTML=`<div class="res"><img src="${ADRES}.webp" alt=""></div><div class="ic"><div class="say"><p>${gunAd(t)} ${t.saat}, ${esc(t.ad.toLocaleLowerCase('tr'))}</p><div class="d" id="sy"></div><p id="kn"></p></div>${k?kartH(k,new Set):''}<div id="dg"></div>${odH(false,(q,o)=>['',o[2]])}${b?'<button type="button" class="iki" data-i="onceki">Önceki turun kazananları</button>':''}</div>`;$('kay').scrollTop=0;evDg();saat()}
function evDg(){const t=bekleyen();if(!t||!$('dg'))return;const s=dagit(t),b=kalan(t),k=t.kart;$('kn').textContent=k?`Kartın hazır. ${t.kisi>1?t.kisi.toLocaleString('tr-TR')+' oyuncu kart aldı.':''}`:t.kisi?t.kisi.toLocaleString('tr-TR')+' oyuncu kart aldı':'Herkese bir kart';
  const h=k?'<p class="nt">Çekiliş kendiliğinden başlar, kartın kendiliğinden işaretlenir. Ekranda olmasan da ödülün gelir.</p>':!b?'<button type="button" class="ana" disabled>Kart dağıtımı bitti</button>':s?`<button type="button" class="ana" disabled>Kartlar ${gunAd(t)==='31 Aralık'?'31 Aralık ':''}${t.dag}’de dağıtılacak</button>`:'<button type="button" class="ana" data-i="al">Bedava kartımı al</button>';if($('dg')._h!==h){$('dg')._h=h;$('dg').innerHTML=h}}
/* ---------- Çekiliş ---------- */
function cekCiz(){ek='cek';$('alt1').textContent=`${tur(C.tur).ad}, ${C.kisi.toLocaleString('tr-TR')} kişi oynuyor`;const t=bekleyen(),ik=t&&!t.kart&&!dagit(t)&&kalan(t);
  $('kay').innerHTML=`<div id="sah"><div id="tas" class="bos" aria-live="polite"></div></div><div id="son"></div><div class="ic" id="cekI"><div class="bil"><span>Çekilen <b id="cn">0</b> / 90</span><span id="sn"></span></div><div id="odc"></div><div id="krt"></div><p class="ger" id="ger"></p>${ik?`<button type="button" class="${kartim()?'iki':'ana'}" data-i="al">${esc(t.ad)} için bedava kart al (${t.saat})</button>`:''}<button type="button" class="iki" data-i="tablo">Çekilen bütün sayılar</button></div>`;$('kay').scrollTop=0;g=-1;saat()}
function sayiCiz(n){const bir=n===g+1&&g>=0;g=n;const s=C.sira&&C.sira[n-1],m=new Set((C.sira||[]).slice(0,n)),t=$('tas'),k=kartim();$('cn').textContent=n;
  if(n){t.className='';t.textContent=s;if(bir&&!azH()){void t.offsetWidth;t.className='gel'}}else{t.className='bos';t.textContent='Taşlar karışıyor'}
  $('son').innerHTML=C.sira?C.sira.slice(Math.max(0,n-6),Math.max(0,n-1)).reverse().map(x=>`<i>${x}</i>`).join(''):'';
  $('krt').innerHTML=k?kartH(k,m,bir?s:0):'<p class="nt">Bu turda kartın yok, çekilişi izliyorsun.</p>';const h=[0,1,2].find(q=>!(C.z[q]<=n));
  $('odc').innerHTML=odH(true,q=>C.z[q]<=n?[bende(q)?'ben':'ok',bende(q)?C.kaz[q].n>1?`Sen ve ${C.kaz[q].n-1} kişi`:'Sen':esc(C.kaz[q].ad[0])+(C.kaz[q].n>1?` ve ${C.kaz[q].n-1} kişi`:'')]:['',q===h?'Sırada':'Bekliyor']);
  const kc=n&&h!=null&&C.tek?C.tek[n-1]:0;$('ger').textContent=kc?`${CIN[h]} tek sayısı kalan: ${kc} kişi`:'';
  if(bir){if(k&&k.includes(s))try{navigator.vibrate&&navigator.vibrate(25)}catch{}const q=C.z.lastIndexOf(n);if(q>=0)setTimeout(()=>{if(K&&ek==='cek')kutla(q)},azH()?0:900)}}
/* Kendi ödülünü kaçırmasın: ekran kapalıyken çıktıysa açılınca bir kez gösterilir */
const anah=q=>`tmb-${C.tur}-${q}`;
function kacan(){if(!C||K.pencereVar())return;for(let q=2;q>=0;q--)if(C.z.length>q&&C.z[q]<=Math.max(g,0)&&bende(q)&&!oku(anah(q),0)){yaz(anah(q),1);return kutla(q)}}
const odulY=q=>q===2?'2027 Tombala Şampiyonu rozetin profiline işlendi.':(q?'Işıklı yılbaşı çamı':'Kar küresi')+(J.karakter?' makam odana gönderildi. “Odanı döşe” ekranından yerine koyabilirsin.':' seni bekliyor. Karakterini oluşturunca makam odana gelecek.');
function kutla(q){const k=C.kaz[q],b=bende(q);if(!k)return;if(b){yaz(anah(q),1);konfeti();try{navigator.vibrate&&navigator.vibrate([60,60,120])}catch{}}
  K.pencere(`<div class="kut"><img src="${res(OD[q][1])}" alt=""><h2>${b?q===2?'Tombala!':'Çinko sende!':OD[q][0]+' çıktı'}</h2>${b&&k.n===1?'':`<div class="ad">${b?`Seninle birlikte ${k.n-1} kişi daha bildi`:adlar(k)}</div>`}<p>${b?odulY(q):(k.n>1?'Hepsinin ödülü: ':'Ödülü: ')+OD[q][2].toLocaleLowerCase('tr')+'.'}</p></div><button type="button" class="ana" data-i="${q===2?'sonuc':'perdeK'}">${q===2?'Sonuçları gör':'Çekilişe dön'}</button>`);
  clearTimeout(kut);kut=setTimeout(()=>{if(!K||!K.pencereVar()||!K.kok.querySelector('.kut'))return;K.pencereKapa();if(q===2)sonCiz()},b?14000:q===2?14000:8000)}
/* ---------- Sonuç ---------- */
function sonCiz(){ek='son';g=C?C.n:0;const t=J&&bekleyen();$('alt1').textContent='Kart bedava';if(!C||!C.kaz.length){$('kay').innerHTML=`<div class="sb"></div><div class="ic"><h2>Tombala sona erdi</h2><p class="nt">Mutlu yıllar!</p><button type="button" class="ana" data-i="cik">Salona dön</button></div>`;return}
  $('kay').innerHTML=`<div class="sb"></div><div class="ic"><h2>${esc(tur(C.tur).ad)} bitti</h2><div class="kz">${OD.map((o,q)=>C.kaz[q]?`<div${bende(q)?' class="ben"':''}><img src="${res(o[1])}" alt=""><div><h3>${o[0]}</h3><p>${bende(q)?'Sen'+(C.kaz[q].n>1?` ve ${C.kaz[q].n-1} kişi`:''):adlar(C.kaz[q])}</p><small>${o[2]}, ${C.z[q]}. sayıda</small></div></div>`:'').join('')}</div>${t?`<p class="nt">${esc(t.ad)} ${t.saat}’te. Kart yine bedava.</p><button type="button" class="ana" data-i="ev">${t.kart?esc(t.ad)+' kartıma bak':esc(t.ad)+' için kart al'}</button>`:'<p class="nt">Mutlu yıllar! Herkese teşekkürler.</p><button type="button" class="ana" data-i="cik">Salona dön</button>'}</div>`;$('kay').scrollTop=0}

/* ---------- Saat: yarım saniyede bir; ne gösterileceğini ve ne zaman sorulacağını belirler ---------- */
const gosterN=()=>C&&C.ara?Math.max(0,Math.min(C.n,toplam(),Math.floor((Date.now()-bas-C.goster*1000)/1000/C.ara)+1)):0;
function saat(){if(!K||!J)return;const simdi=Date.now();
  if(ek==='ev'){const t=bekleyen();if(!t)return;const s=kalan(t),e=$('sy'),m=s?sureY(s):'Taşlar karıştırılıyor';if(e&&e.textContent!==m){e.textContent=m;e.classList.toggle('y',!s||s>=86400)}evDg();if(!s&&!sor)planla(2500+Math.random()*9000)}
  else if(ek==='cek'&&C){const n=gosterN();if(n!==g)sayiCiz(n);const bit=n>=toplam();const ku=Math.ceil((bas+C.goster*1000+n*C.ara*1000-simdi)/1000),e=$('sn');e.innerHTML=bit?'':ku>0?`Sıradaki sayı <b>${ku}</b> sn`:'Sayı geliyor';
    if(bit&&!K.pencereVar()&&!sonGor)sonGor=setTimeout(()=>{sonGor=0;if(K&&ek==='cek'&&!K.pencereVar())sonCiz()},9000);
    if(C.z.length<3&&!sor){const h=bas+C.n*C.ara*1000;planla(Math.max(300,h-simdi)+Math.random()*Math.min(11000,C.ara*370),true)}}}
function planla(ms,hafif){clearTimeout(sor);sor=setTimeout(()=>{sor=0;if(!K||document.hidden)return;hafif?hafifAl():al()},ms)}
/* ---------- Sunucu ---------- */
function cekAl(c){if(!c){C=null;return}C=c;if(c.sn!=null)bas=Date.now()+c.sn*1000}
function kabul(j){J=j;const t=Date.now();for(const x of j.turlar){x.bit=t+x.sn*1000;x.dag_bit=t+x.dag_sn*1000}cekAl(j.cekilis)}
function sec(){if(C&&C.durum==='cekiliyor'){if(ek!=='cek')cekCiz();else saat()}else if(ek==='cek')saat();else if(bekleyen())evCiz();else sonCiz();kacan()}
async function al(){const n=++al_n;try{const j=await rpc('tmb_durum');if(!K||n!==al_n)return;K.kopuk(false);const kt=C&&C.tur;kabul(j);if(ek==='cek'&&C&&kt!==C.tur)ek='';if(ek==='son'&&!(C&&C.durum==='cekiliyor'))return;sec()}
  catch(x){hata(x,n)}}
async function hafifAl(){if(!C)return al();const n=++al_n,t=C.tur;try{const c=await rpc('tmb_cekilis',{p_tur:t});if(!K||n!==al_n)return;K.kopuk(false);if(!c||c.tur!==t)return al();cekAl(c);saat();if(C.n<1&&C.z.length<3&&!sor)planla(3000+Math.random()*4000,true)}catch(x){hata(x,n)}}
function hata(x,n){if(!K||n!==al_n)return;if(ag(x)){K.kopuk(true);planla(4000+Math.random()*4000)}else{K.bildir(hataM(x));if(!J)setTimeout(()=>TMB.kapat(true),1800)}}
async function kartAl(b){const t=bekleyen();if(!t||mesgul)return;mesgul=true;b.disabled=true;try{const j=await rpc('tmb_kart_al',{p_tur:t.id});if(!K)return;const c=ek==='cek';kabul(j);if(c){b.remove();K.bildir(`${t.ad} kartın hazır. ${t.saat}’te buluşalım.`);saat()}else{evCiz();const e=K.kok.querySelector('.kart');if(e)e.scrollIntoView({block:'center',behavior:azH()?'auto':'smooth'});K.bildir('Kartın hazır, bol şans!')}}
  catch(x){if(K){K.bildir(hataM(x));if(b.isConnected)b.disabled=false;al()}}finally{mesgul=false}}
/* ---------- Kar ve konfeti ---------- */
function karYag(){const c=$('kar'),x=c.getContext('2d');let W=0,H=0;ro=new ResizeObserver(()=>{W=c.width=c.clientWidth;H=c.height=c.clientHeight});ro.observe(c);const P=Array.from({length:38},()=>({x:Math.random(),y:Math.random(),r:.8+Math.random()*1.9,v:.25+Math.random()*.6,f:Math.random()*6}));
  let e=0;(function f(t){if(!K)return;raf=requestAnimationFrame(f);if(t-e<30||!H)return;e=t;x.clearRect(0,0,W,H);x.fillStyle='rgba(255,255,255,.55)';x.beginPath();for(const p of P){p.y+=2*p.v/H;p.f+=.024;if(p.y>1)p.y=0;const a=p.x*W+Math.sin(p.f)*10,b=p.y*H;x.moveTo(a+p.r,b);x.arc(a,b,p.r,0,7)}x.fill()})(0)}
function konfeti(){if(azH()||!K)return;const c=document.createElement('canvas');c.id='konf';$('g').append(c);c.width=c.clientWidth;c.height=c.clientHeight;const x=c.getContext('2d'),R=['#F1D48A','#FF6B5E','#FAF1DE','#2FA36B'],P=Array.from({length:110},(_,i)=>({x:c.width/2,y:c.height*.45,a:(Math.random()-.5)*13,b:-5-Math.random()*13,d:Math.random()*6,c:R[i%4]}));let t=0;
  (function f(){if(!K||++t>170)return c.remove();x.clearRect(0,0,c.width,c.height);for(const p of P){p.x+=p.a;p.y+=p.b;p.b+=.32;p.a*=.985;p.d+=.16;x.save();x.translate(p.x,p.y);x.rotate(p.d);x.fillStyle=p.c;const h=6*Math.abs(Math.cos(p.d));x.fillRect(-5,-h/2,10,h);x.restore()}requestAnimationFrame(f)})()}

function kural(){K.pencere(`<h2>Nasıl oynanır?</h2><dl><dt>Kart bedava</dt><dd>Her turda herkes bir kart alır. Ek kart satılmaz, ödül para değildir.</dd><dt>Taşlar çekilir</dt><dd>30 saniyede bir sayı çıkar. Kartında varsa kendiliğinden işaretlenir. Bağlantın kopsa da hakkın yanmaz.</dd><dt>Üç ödül var</dt><dd>Bir sıran dolunca birinci çinko: makam odana kar küresi. İki sıran dolunca ikinci çinko: ışıklı yılbaşı çamı. Kartın tamamen dolunca tombala: profilinde kalıcı altın rozet.</dd><dt>Aynı sayıda bilenler</dt><dd>Birkaç kişi birlikte tamamlarsa ödülü hepsi alır.</dd><dt>İki tur</dt><dd>${J?J.turlar.map(t=>t.saat).join(' ve '):'22.30 ve 23.15'}. İkinci turda yeni kart alınır, birincide kazanan da oynar.</dd><dt>Kart alan herkese</dt><dd>“Yılbaşı 2027” rozeti verilir. Bir cihazdan tur başına bir kart alınır.</dd></dl><button type="button" class="ana" data-i="perdeK">Anladım</button>`)}
function tablo(){const m=new Set((C&&C.sira||[]).slice(0,Math.max(0,g)));K.pencere(`<h2>Çekilen sayılar</h2><div class="t90">${Array.from({length:90},(_,i)=>`<i${m.has(i+1)?' class="v"':''}>${i+1}</i>`).join('')}</div><button type="button" class="ana" data-i="perdeK">Kapat</button>`)}
const IS={cik:()=>TMB.kapat(true),kural,tablo,al:kartAl,ev:()=>{ek='';evCiz();al()},onceki:sonCiz,sonuc:()=>{K.pencereKapa();sonCiz()}};
const gorundu=()=>{if(!document.hidden&&K&&!mesgul){clearTimeout(sor);sor=0;al()}},DIN=[[document,'visibilitychange',gorundu],[window,'online',gorundu]];
const TMB=window.TMB={acikMi:()=>!!K,
  ac(){if(K)return;J=C=null;ek='';g=-1;mesgul=false;sonGor=0;K=OYK.kabuk({id:'tombalaEv',css:CSS,tikla:b=>{const f=IS[b.dataset.i];if(f)f(b)},geri:()=>TMB.geri()});
    $('yer').innerHTML=`<div class="ust"><button type="button" class="ib" data-i="cik" aria-label="Salona dön">${I.geri}</button><div><h1>Yılbaşı Tombalası</h1><p id="alt1">Kart bedava</p></div><button type="button" class="ib" data-i="kural" aria-label="Nasıl oynanır?">${I.soru}</button></div><div id="kay"><div class="res"><img src="${ADRES}.webp" alt=""></div><div class="ic"><div class="say"><p>Salon hazırlanıyor</p></div></div></div><canvas id="kar" aria-hidden="true"></canvas>`;
    if(!azH()&&window.ResizeObserver)karYag();for(const[h,o,f]of DIN)h.addEventListener(o,f);zam=setInterval(saat,250);al()},
  kapat(salon){if(!K)return;clearInterval(zam);clearTimeout(sor);clearTimeout(kut);clearTimeout(sonGor);sor=sonGor=0;cancelAnimationFrame(raf);if(ro)ro.disconnect();ro=null;for(const[h,o,f]of DIN)h.removeEventListener(o,f);K.kapat();K=J=C=null;al_n++;if(salon&&window.SALON)SALON.don()},
  geri(){if(!K)return false;if(K.pencereVar())K.pencereKapa();else TMB.kapat(true);return true},
  _:()=>({K,J,C,ek,g,bas})};
})();
