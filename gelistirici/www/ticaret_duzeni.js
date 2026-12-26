/* 14.12.2026 · Teknoloji fabrikalarının mal satışı (Destek #2278, #2092, #2076).
   - Fabrika ekranında "Ürünlerini nereye satarsın?" rehberi + "Mağazalara duyur" (24 saatte bir).
   - Elektronik Mağazası için "Yerli üreticiden al": oyuncu teknoloji fabrikalarından stok.
   Yetki ve fiyat sınırları sunucuda (fabrika_satis_rehberi, fabrika_magazalara_duyur,
   elektronik_yerli_saticilar, elektronik_yerli_tedarik) denetlenir. */
(function(){
"use strict";
if(window.TICARET_DUZENI_20261214)return;
window.TICARET_DUZENI_20261214=true;
const h=s=>typeof e==="function"?e(String(s==null?"":s)):String(s==null?"":s).replace(/[&<>"']/g,x=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[x]));
const n=x=>Number(x)||0;
const tl=x=>typeof tlYaz==="function"?tlYaz(x):n(x).toLocaleString("tr-TR",{maximumFractionDigits:0})+" ₺";
const tarih=x=>x?(typeof tarihSaat==="function"?tarihSaat(x):new Date(x).toLocaleString("tr-TR")):"—";
const mesaj=(t,hata)=>{if(typeof toast==="function")toast(t,hata);else if(typeof bildir==="function")bildir(t,hata);};
const hataYaz=err=>typeof hataCevir==="function"?hataCevir(err&&err.message||String(err)):String(err&&err.message||err);
const kv=(k,v)=>'<div class="kv"><span>'+h(k)+'</span><b>'+h(v)+'</b></div>';
const dugme=(t,js,cl)=>'<button type="button" class="btn '+(cl||"ikinci")+'" style="width:100%;min-height:46px;margin:6px 0;white-space:normal" onclick="'+js+'">'+h(t)+'</button>';
const kart=(b,ic)=>'<section class="kart" style="margin:10px 0"><h3 style="margin-top:0">'+h(b)+'</h3>'+ic+'</section>';

/* ---------- Mağaza: halka satış tavanı (24.12.2026 · Destek #3472, #3325) ---------- */
window.magazaTavanYukle=async function(id){
  const yer=document.getElementById("sm_tavan");if(!yer)return;
  let d;
  try{d=await API.rpc("magaza_satis_tavani",{p_sirket:Number(id)});}catch(err){return;}
  if(!d||!d.var||!document.getElementById("sm_tavan"))return;
  const hy=Math.min(100,n(d.hafta_dolan)/Math.max(1,n(d.haftalik))*100),gy=Math.min(100,n(d.bugun_dolan)/Math.max(1,n(d.gunluk))*100);
  const cubuk=(y)=>'<div style="height:10px;border-radius:999px;background:rgba(255,255,255,.12);overflow:hidden;margin:4px 0 8px"><i style="display:block;height:100%;width:'+y.toFixed(1)+'%;background:'+(y>=95?"#e5574f":y>=75?"#e0a43a":"#34c98a")+'"></i></div>';
  yer.innerHTML=kart("Halka satış tavanı",
    '<p class="alt">Mağazanın halka (NPC) satışı sermayesine bağlı bir tavanla sınırlıdır. Tavan dolunca satış durur; hata değildir, stoğun yerinde kalır.</p>'+
    kv("Son 7 gün",tl(d.hafta_dolan)+" / "+tl(d.haftalik)+" · %"+Math.floor(hy))+cubuk(hy)+
    kv("Bugün",tl(d.bugun_dolan)+" / "+tl(d.gunluk)+" · %"+Math.floor(gy))+cubuk(gy)+
    (hy>=95?'<p class="kucuk" style="color:#e0a43a"><b>7 günlük tavan doldu:</b> halka satış durdu ya da çok yavaşladı. Eski satışlar 7 gününü doldurdukça yer açılır'+(d.ilk_acilma?' (ilk açılma: '+h(tarih(d.ilk_acilma))+')':'')+'. Sermayeyi artırırsan tavan yükselir.</p>'
     :gy>=95?'<p class="kucuk" style="color:#e0a43a"><b>Bugünkü pay doldu:</b> halka satış gece yarısından sonra devam eder.</p>'
     :'<p class="kucuk">Tavan sermaye arttıkça ve kuruluş dönemi ilerledikçe yükselir.</p>'));
};

/* ---------- Fabrika: Nereye satarım? ---------- */
window.fabrikaSatisRehberiYukle=async function(id){
  const yer=document.getElementById("sm_satis_rehber");if(!yer)return;
  yer.innerHTML='<p class="alt">Satış rehberi yükleniyor…</p>';
  let d;
  try{d=await API.rpc("fabrika_satis_rehberi",{p_sirket:Number(id)});}
  catch(err){yer.innerHTML="";return;}
  if(!document.getElementById("sm_satis_rehber"))return;
  const tek=d.grup==="teknoloji",top=d.toptanci||{},alicilar=d.alicilar||[];
  let ic='<p class="alt">Fabrika ürünü üç yoldan satılır. Fiyatı sen belirlersin (yukarıdaki stokta "Satış fiyatı"); alıcılar o fiyattan alır.</p>';
  ic+='<h4 style="margin:12px 0 4px">1) Oyuncu mağazaları senden toptan alır</h4>'+
      '<p class="alt">'+(tek?'Marketler ve Elektronik Mağazaları':'Marketler')+' ürünlerini senin stoğundan alabilir. Şu an '+n(d.alici_sayisi)+' alıcı mağaza var'+
      (alicilar.some(a=>a.ayni_il)?'; kendi ilindekiler en üstte.':'.')+'</p>';
  if(alicilar.length){
    ic+='<details><summary style="min-height:44px;display:flex;align-items:center">Alıcı olabilecek mağazaları göster</summary>'+
      alicilar.slice(0,25).map(a=>kv((a.tur==="elektronik"?"📱 ":"🛒 ")+a.ad+(a.ayni_il?" · senin ilin":""),(a.il||"—")+" · "+(a.sahip||"—"))).join("")+
      (alicilar.length>25?'<p class="kucuk">ve '+(n(d.alici_sayisi)-25)+' mağaza daha</p>':'')+'</details>';
  }
  if(tek&&(d.stok||[]).length&&n(d.elektronik_alis)>0){
    ic+='<p class="kucuk" style="margin-top:8px">Elektronik Mağazaları bir ürüne en fazla şu toptan fiyatı öder (sistem toptancısından pahalı alamazlar):</p>'+
      (d.stok||[]).filter(x=>n(x.esdeger)>0).map(x=>{
        const tavan=Math.floor(n(d.elektronik_alis)*1.10*n(x.esdeger));
        return kv(x.ad+" · senin fiyatın "+tl(x.fiyat),(n(x.fiyat)<=tavan?"✓ ":"✗ ")+"en fazla "+tl(tavan));
      }).join("");
  }
  ic+=d.duyuru_hakki?
    dugme("📣 Mağazalara duyur (stok ve fiyatlarını bildirim olarak gönder)","fabrikaDuyur("+Number(id)+")","altin"):
    '<p class="kucuk">📣 Mağazalara duyuru yapıldı. Sonraki hakkın: '+h(tarih(d.sonraki_duyuru))+'</p>';
  ic+='<h4 style="margin:12px 0 4px">2) Toptancı Hali</h4><p class="alt">'+
      (top.acik?n(top.bekleme_saat)+' saat satılmayan stoğunu Toptancı Hali kendiliğinden alır: üretim maliyetinin en fazla %'+n(top.marj)+' üstünden. Güvenlidir ama kârı düşüktür.':'Toptancı Hali şu an kapalı.')+'</p>';
  ic+='<h4 style="margin:12px 0 4px">3) Kendi mağazana sevk</h4><p class="alt">Bir market'+(tek?' ya da Elektronik Mağazası':'')+' şirketin varsa ürünü oraya aktarıp halka perakende satabilirsin.</p>';
  yer.innerHTML=kart("🧭 Ürünlerini nereye satarsın?",ic);
};
window.fabrikaDuyur=async function(id){
  if(typeof onayla==="function"&&!await onayla("Mağazalara duyur","Stoğundaki ürünler ve toptan fiyatları, alıcı olabilecek mağaza sahiplerine bildirim olarak gidecek. 24 saatte bir yapılabilir.","Duyur"))return;
  try{const r=await API.rpc("fabrika_magazalara_duyur",{p_sirket:Number(id)});mesaj("Duyuru "+n(r.alici)+" mağaza sahibine gönderildi.");window.fabrikaSatisRehberiYukle(id);}
  catch(err){mesaj(hataYaz(err),true);}
};

/* ---------- Elektronik Mağazası: Yerli üreticiden al ---------- */
let ES={magaza:0,veri:null};
window.elektronikYerliEkrani=async function(magaza){
  ES.magaza=Number(magaza);
  if(typeof yukleniyor==="function")yukleniyor("Yerli üreticiden al");
  try{ES.veri=await API.rpc("elektronik_yerli_saticilar",{p_magaza:ES.magaza});}
  catch(err){iskelet("Yerli üreticiden al",kart("Açılamadı",'<p class="alt">'+h(hataYaz(err))+'</p>'),{geri:true});return;}
  const d=ES.veri,liste=d.saticilar||[];
  let html=kart("🇹🇷 Oyuncu teknoloji fabrikalarından stok al",
    '<p class="alt">Fabrikaların ürettiği telefon, kulaklık, konsol gibi ürünler mağazanda seçtiğin ürüne çevrilir: Elektronik ürün, telefon, televizyon, bilgisayar ya da küçük ev aleti. Seçimi satın alırken yaparsın; çeviri değere göredir, mal değeri kaybolmaz.</p>'+
    kv("Sistem toptancısından 1 Elektronik ürün",tl(d.sistem_alis))+
    kv("Yerli üreticiye ödenebilecek en yüksek",tl(d.tavan)+" / Elektronik ürün")+
    '<p class="kucuk">Ucuz olan satıcılar en üstte. "Elektronik ürün başına" maliyet sistem fiyatından düşükse mağazan daha çok kâr eder.</p>');
  if(!liste.length)html+=kart("Satıcı yok",'<p class="alt">Şu an stoğunda teknoloji ürünü olan fabrika yok. Daha sonra yeniden bak.</p>');
  liste.forEach((x,i)=>{
    const ucuz=n(x.birim)<n(d.sistem_alis);
    html+=kart(x.urun_ad+" · "+x.ad,
      kv("Üretici",(x.il||"—")+" · "+(x.sahip||"—"))+
      kv("Fabrikadaki stok",n(x.adet)+" adet")+
      kv("Toptan fiyat",tl(x.fiyat)+" / adet")+
      kv("1 adet kaç Elektronik ürün eder",n(x.esdeger).toLocaleString("tr-TR",{maximumFractionDigits:3}))+
      kv("Elektronik ürün başına maliyet",tl(x.birim)+(x.uygun?(ucuz?" · sistemden ucuz":" · sistemden biraz pahalı"):" · tavanın üstünde"))+
      '<p class="kucuk">Mağazanda hangi ürün olacağını ve kaç adedin 1 tane ettiğini satın alırken seçip görürsün.</p>'+
      (!x.uygun?'<p class="kucuk">Bu fiyattan alınamaz; fabrika fiyatını düşürürse alabilirsin.</p>':
        d.yonetici?dugme("Bu üründen satın al","elektronikYerliAl("+i+")","altin"):'<p class="kucuk">Satın almayı yalnız şirket yöneticisi yapabilir.</p>'));
  });
  iskelet("Yerli üreticiden al",html,{geri:true});
};
window.elektronikYerliAl=function(i){
  const d=ES.veri,x=d&&d.saticilar&&d.saticilar[i];if(!x)return;
  const ust=Math.min(500,n(x.adet));
  // 27.12.2026: alınan malın mağazada hangi ürün olacağını oyuncu seçer; yetmeyen adette o seçenek kapalıdır.
  const hedefler=(d.hedefler&&d.hedefler.length&&x.esdegerler?d.hedefler:[{kod:"elektronik",ad:"Elektronik ürün",alis:d.sistem_alis,tavan:d.tavan}])
    .map(t=>{const o=n(x.esdegerler?x.esdegerler[t.kod]:x.esdeger);return {...t,es:o,asg:o>0?Math.max(1,Math.ceil(1/o-1e-9)):Infinity};});
  const dogal={telefon:"tek_telefon",premium_telefon:"tek_telefon",bilgisayar:"tek_laptop",ekran:"tek_tv",akilli_ev:"tek_ev_aleti"}[x.urun];
  let hd=hedefler.find(t=>t.kod===dogal&&t.asg<=ust)||hedefler.find(t=>t.kod==="elektronik"&&t.asg<=ust)||hedefler.find(t=>t.asg<=ust);
  if(!hd){mesaj("Fabrikadaki stok bir ürüne bile yetmiyor.",true);return;}
  let es=hd.es,asg=hd.asg;
  const hesap=a=>{const birim=Math.floor(a*es+1e-9);if(birim<1)return null;const kullan=Math.min(a,Math.ceil(birim/es-1e-9));return {birim,kullan,tutar:Math.round(n(x.fiyat)*kullan)};};
  const m=modal('<h3>'+h(x.urun_ad)+' · '+h(x.ad)+'</h3><p class="alt">Para mağaza kasasından fabrikaya geçer; aldığın mal mağazanda seçtiğin ürünün stoğuna girer.</p>'+
    '<div class="alan"><label for="eyHedef">Mağazanda hangi ürün olsun?</label><select id="eyHedef" style="font-size:16px;width:100%;box-sizing:border-box;min-height:46px">'+
    hedefler.map(t=>'<option value="'+h(t.kod)+'"'+(t.kod===hd.kod?' selected':'')+(t.asg>ust?' disabled':'')+'>'+h(t.ad)+(t.asg>ust?' · stok yetmiyor':t.asg>1?' · '+t.asg+' adet = 1 tane':' · 1 adet = '+Math.floor(t.es+1e-9)+' tane')+'</option>').join('')+'</select></div>'+
    '<div class="alan"><label for="eyAdet" id="eyAdetYazi">Kaç '+h(x.urun_ad)+' alacaksın? ('+asg+'–'+ust+')</label><input id="eyAdet" type="number" inputmode="numeric" min="'+asg+'" max="'+ust+'" step="1" value="'+Math.min(ust,Math.max(asg,Math.ceil(asg*3)))+'" style="font-size:16px;width:100%;box-sizing:border-box"></div>'+
    '<div id="eyOnizleme" aria-live="polite"></div>'+
    '<button class="btn altin" id="eyOk" style="width:100%;min-height:46px">Satın al</button><button class="btn ikinci" style="width:100%;min-height:46px" onclick="modalKapat()">Vazgeç</button>');
  const inp=m.querySelector("#eyAdet"),on=m.querySelector("#eyOnizleme");
  const yaz=()=>{const a=Math.floor(n(inp.value)),r=hesap(a);
    on.innerHTML=r?kv("Mağazana girecek stok",r.birim+" "+hd.ad)+kv("Kullanılacak "+x.urun_ad,r.kullan+" adet")+kv("Ödenecek",tl(r.tutar))+kv("1 "+hd.ad+" sana kaça gelir",tl(r.tutar/r.birim))+kv("Sistem toptancısında 1 "+hd.ad,tl(hd.alis))+(r.tutar/r.birim>n(hd.tavan)?'<p class="kucuk">Bu fiyat sistem toptancısından çok pahalı; fabrika fiyatı düşürmeden alınamaz.</p>':''):'<p class="kucuk">En az '+asg+' adet gir.</p>';};
  inp.oninput=yaz;yaz();
  m.querySelector("#eyHedef").onchange=function(){
    hd=hedefler.find(t=>t.kod===this.value)||hd;es=hd.es;asg=hd.asg;
    m.querySelector("#eyAdetYazi").textContent="Kaç "+x.urun_ad+" alacaksın? ("+asg+"–"+ust+")";
    inp.min=asg;if(Math.floor(n(inp.value))<asg)inp.value=asg;yaz();
  };
  m.querySelector("#eyOk").onclick=async function(){
    const a=Math.floor(n(inp.value));
    if(!Number.isSafeInteger(a)||a<asg||a>ust){mesaj("Adet "+asg+" ile "+ust+" arasında olmalı.",true);return;}
    this.disabled=true;
    try{const r=await API.rpc("elektronik_yerli_tedarik_hedef",{p_magaza:ES.magaza,p_fabrika:Number(x.fabrika),p_urun:String(x.urun),p_adet:a,p_hedef:hd.kod});
      modalKapat();mesaj(n(r.alinan)+" adet alındı · mağazana "+n(r.elektronik_stok)+" "+hd.ad+" girdi · "+tl(r.tutar));
      window.elektronikYerliEkrani(ES.magaza);}
    catch(err){mesaj(hataYaz(err),true);this.disabled=false;}
  };
};
})();
