/* 03.12.2026 · UYAP AVUKAT PORTALI + BAKANLIK HUKUK MÜŞAVİRLİĞİ
   - UYAP (uyap_portal): avukatın bütün dosyaları tek yerde, sıradaki işlem ve son gün, süre takvimi, tebligatlar,
     dilekçe (savunma/beyan: avukat_savunma_ver) ve istinaf (avukat_istinaf), kadro teklifleri ve maaş (bakanlik_avukat_*).
   - Bakanlık Hukuk Müşavirliği (bakanlik_hukuk_panel): bakan/bakan vekili/CB kadrolu avukat alır, maaş belirler, dosyaya avukat atar,
     bakanlığın davalarını ve hukuk giderlerini görür. Bütün ücret, ceza, teminat ve maaşlar bakanlık bütçesinden ödenir.
   Yetki ve para işlemleri yalnız sunucuda doğrulanır. Giriş: Adliye ekranının üstündeki kart; bakanlık ekranlarında müşavirlik kartı. */
(function(){
"use strict";
if(window.SO_UYAP_V1)return;window.SO_UYAP_V1=true;

var U={v:null,sekme:"dosya",suz:"aktif",ara:""},B={v:null,sec:null},YT={v:null,z:0};
var es=function(v){return String(v==null?"":v).replace(/[&<>"']/g,function(c){return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c];});};
var sayi=function(v){return Math.round(Number(v)||0).toLocaleString("tr-TR");};
var tl=function(v){return sayi(v)+" ₺";};
var id=function(v){var n=Number(v);return Number.isSafeInteger(n)&&n>0?n:0;};
var simdiMs=function(){return typeof simdi==="function"?simdi():Date.now();};
function zaman(t){if(!t)return "—";try{return typeof tarihSaat==="function"?tarihSaat(t):new Date(t).toLocaleString("tr-TR",{timeZone:"Europe/Istanbul",day:"numeric",month:"long",hour:"2-digit",minute:"2-digit"});}catch(_){return "—";}}
function kalan(t){
 var ms=new Date(t).getTime()-simdiMs();if(!isFinite(ms))return "";
 if(ms<=0)return "süre doldu";
 var dk=Math.floor(ms/60000),g=Math.floor(dk/1440),s=Math.floor(dk%1440/60);
 return g>0?g+" gün "+s+" sa kaldı":s>0?s+" sa "+(dk%60)+" dk kaldı":Math.max(1,dk)+" dk kaldı";
}
function acil(t){var ms=new Date(t).getTime()-simdiMs();return isFinite(ms)&&ms>0&&ms<6*3600e3;}
function hata(err){var m=(err&&err.message)||String(err);if(typeof hataCevir==="function")m=hataCevir(m);if(typeof toast==="function")toast(m,true);}
var TUR={hakaret:"Hakaret",iftira:"İftira",rusvet:"Rüşvet",yolsuzluk:"Yolsuzluk",usulsuzluk:"Usulsüzlük",dolandiricilik:"Dolandırıcılık",tazminat:"Tazminat",diger:"Diğer"};
var turAd=function(t){return TUR[t]||(t?String(t).charAt(0).toLocaleUpperCase("tr-TR")+String(t).slice(1).replace(/_/g," "):"Dava");};
var KAYNAK={bakanlik:["Kadrolu","mor"],baro:["Baro","mavi"],danismanlik:["Danışmanlık","mavi"],sozlesme:["Sözleşmeli","gri"]};

function stil(){
 if(document.getElementById("uyCss"))return;
 var s=document.createElement("style");s.id="uyCss";
 s.textContent=[
 ".uy-ust{background:linear-gradient(135deg,#13204a,#0d1633);border:1px solid rgba(120,150,255,.25);border-radius:18px;padding:16px 15px;margin:0 0 12px}",
 ".uy-ust .uy-logo{display:flex;align-items:center;gap:10px}.uy-ust .uy-logo b{font:800 19px/1.1 var(--disp,inherit);letter-spacing:.06em}",
 ".uy-ust .uy-logo i{display:inline-grid;place-items:center;width:38px;height:38px;border-radius:11px;background:rgba(120,150,255,.18);font-style:normal;font-size:20px}",
 ".uy-ust small{display:block;color:var(--txt2,#b9c2dd);font-size:13px;line-height:1.4;margin-top:6px}",
 ".uy-rozetler{display:flex;flex-wrap:wrap;gap:6px;margin-top:10px}",
 ".uy-rz{display:inline-block;padding:3px 9px;border-radius:999px;font-size:12px;font-weight:700;background:rgba(255,255,255,.07);color:var(--txt2,#c8d0e8);white-space:nowrap}",
 ".uy-rz.mor{background:rgba(123,97,255,.2);color:#c9bcff}.uy-rz.mavi{background:rgba(64,150,255,.18);color:#a9d0ff}.uy-rz.yesil{background:rgba(46,204,113,.16);color:#7fe0a6}",
 ".uy-rz.kirmizi{background:rgba(231,76,60,.18);color:#ff9d92}.uy-rz.sari{background:rgba(242,179,61,.16);color:#f2c56b}.uy-rz.gri{background:rgba(255,255,255,.06);color:var(--mut,#8b93ad)}",
 ".uy-ozet{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px;margin:0 0 12px}",
 "@media(max-width:420px){.uy-ozet{grid-template-columns:repeat(2,minmax(0,1fr))}}",
 ".uy-ozet div{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:10px 8px;text-align:center;min-width:0}",
 ".uy-ozet b{display:block;font:800 20px/1.15 var(--disp,inherit);font-variant-numeric:tabular-nums;overflow-wrap:anywhere}.uy-ozet small{display:block;font-size:12px;color:var(--mut);margin-top:3px;line-height:1.25}",
 ".uy-ozet .kirmizi b{color:#ff8a7d}",
 ".uy-sek{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:0 0 12px;padding-bottom:2px}.uy-sek::-webkit-scrollbar{display:none}",
 ".uy-sek button{flex:none;min-height:42px;padding:8px 14px;border-radius:21px;border:1px solid var(--line2,var(--line));background:var(--panel);color:var(--txt2);font-weight:700;font-size:14px;cursor:pointer;white-space:nowrap}",
 ".uy-sek button.aktif{background:var(--ink);border-color:var(--ink);color:#fff}",
 ".uy-sek button span{display:inline-block;min-width:18px;padding:0 5px;margin-left:5px;border-radius:9px;background:var(--al,#e74c3c);color:#fff;font-size:11px;line-height:18px}",
 ".uy-dosya{background:var(--panel);border:1px solid var(--line);border-radius:16px;padding:12px 13px;margin:0 0 10px}",
 ".uy-dosya.acil{border-color:rgba(231,76,60,.55);box-shadow:0 0 0 1px rgba(231,76,60,.25) inset}",
 ".uy-dosya .bas{display:flex;justify-content:space-between;gap:8px;align-items:flex-start}",
 ".uy-dosya .bas b{font-size:15px;line-height:1.3}.uy-dosya .bas .no{font-variant-numeric:tabular-nums;color:var(--mut);font-size:12.5px;white-space:nowrap}",
 ".uy-taraf{font-size:13.5px;color:var(--txt2);line-height:1.45;margin:4px 0 0;overflow-wrap:anywhere}",
 ".uy-is{display:flex;flex-wrap:wrap;align-items:center;gap:6px 10px;margin:8px 0 0;font-size:13.5px}",
 ".uy-is .son{color:var(--txt2)}.uy-is .son.acil{color:#ff8a7d;font-weight:700}",
 ".uy-dug{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}.uy-dug .btn{flex:1 1 130px;min-width:0;min-height:44px;margin:0;white-space:normal}",
 ".uy-ara{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:46px;padding:10px 12px;border-radius:12px;background:var(--panel);border:1px solid var(--line2,var(--line));color:var(--txt);font-size:16px;margin:0 0 10px;color-scheme:dark}",
 ".uy-gun{font-size:12.5px;font-weight:800;letter-spacing:.04em;color:var(--mut);text-transform:uppercase;margin:14px 0 6px}",
 ".uy-olay{display:flex;gap:10px;padding:10px 0;border-bottom:1px solid var(--line);cursor:pointer}.uy-olay:last-child{border-bottom:0}",
 ".uy-olay i{flex:none;display:grid;place-items:center;width:34px;height:34px;border-radius:10px;background:rgba(255,255,255,.06);font-style:normal;font-size:16px}",
 ".uy-olay div{flex:1;min-width:0}.uy-olay b{display:block;font-size:14px;line-height:1.35}.uy-olay small{display:block;font-size:12.5px;color:var(--mut);margin-top:2px;line-height:1.4;overflow-wrap:anywhere}",
 ".uy-kv{display:flex;justify-content:space-between;gap:10px;padding:7px 0;border-bottom:1px solid var(--line);font-size:14px}.uy-kv:last-child{border-bottom:0}.uy-kv b{font-variant-numeric:tabular-nums;text-align:right}",
 ".uy-alan label{display:block;font-size:15px;font-weight:700;margin:10px 0 6px}",
 ".uy-alan input,.uy-alan textarea,.uy-alan select{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:46px;padding:10px 12px;border-radius:12px;background:var(--panel);border:1px solid var(--line2,var(--line));color:var(--txt);font-size:16px;color-scheme:dark}",
 ".uy-alan textarea{min-height:150px;line-height:1.5;resize:vertical}.uy-alan option{background:#141c36;color:#fff}",
 ".uy-hizli{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}.uy-hizli button{flex:1 1 70px;min-height:42px;border-radius:10px;border:1px solid var(--line2,var(--line));background:var(--panel);color:var(--txt);font-weight:800;font-size:14px;cursor:pointer}",
 ".uy-hizli button.aktif{background:var(--ink);border-color:var(--ink);color:#fff}",
 ".uy-aday{display:flex;gap:10px;align-items:center;padding:10px 12px;border:1px solid var(--line);border-radius:12px;margin:0 0 8px;cursor:pointer;background:var(--panel)}",
 ".uy-aday.secili{border-color:var(--ink2,var(--ink));box-shadow:0 0 0 1px var(--ink2,var(--ink)) inset}.uy-aday div{flex:1;min-width:0}.uy-aday small{display:block;color:var(--mut);font-size:12.5px;margin-top:2px}",
 ".uy-not{font-size:13px;color:var(--mut);line-height:1.5;margin:8px 0 0}",
 ".uy-giris{display:flex;flex-wrap:wrap;gap:8px}.uy-giris .btn{flex:1 1 150px;min-width:0;min-height:48px;margin:0;white-space:normal}"
 ].join("\n");
 document.head.appendChild(s);
}

/* ================================================================ UYAP */
function durumu(f){
 var lost=f.kaybeden&&f.kaybeden===f.taraf;
 if(!f.aktif)return {t:"Vekâlet sona erdi",c:"gri"};
 if(f.durum==="acik"&&f.taraf==="davali"&&!f.savunma_verdim)return {t:"Savunma bekliyor",c:"kirmizi",son:f.savunma_son,is:"savunma"};
 if(f.durum==="acik")return {t:f.taraf==="davaci"?"Yargılama sürüyor":"Savunma verildi · karar bekleniyor",c:"sari",son:f.karar_son,is:"beyan"};
 if(f.durum==="karar"&&f.kesin)return {t:"Kesinleşti · "+(f.karar||""),c:"gri"};
 if(f.durum==="karar"&&f.istinaf)return {t:"İstinaf Dairesinde",c:"mavi",son:f.istinaf.bit};
 if(f.durum==="karar"&&lost&&f.istinaf_son&&new Date(f.istinaf_son).getTime()>simdiMs())return {t:"Kaybedildi · istinaf yapılabilir",c:"kirmizi",son:f.istinaf_son,is:"istinaf"};
 if(f.durum==="karar")return {t:"Karar: "+(f.karar||"—")+(lost?"":" · lehe"),c:lost?"sari":"yesil",son:f.istinaf_son};
 return {t:f.durum||"—",c:"gri"};
}
function dosyaHtml(f){
 var d=durumu(f),k=KAYNAK[f.kaynak]||KAYNAK.sozlesme,ac=d.son&&d.is&&acil(d.son);
 var ara=[f.id,f.muvekkil,f.karsi,turAd(f.tur)].join(" ").toLocaleLowerCase("tr-TR");
 var dug='<button class="btn ikinci" onclick="uyapDosyaAc('+id(f.id)+')">Dosyayı aç</button>';
 if(f.aktif&&f.durum==="acik")dug+='<button class="btn '+(d.is==="savunma"?"altin":"ikinci")+'" onclick="uyapDilekce('+id(f.id)+')">'+(f.taraf==="davali"?(f.savunma_verdim?"Ek savunma ver":"Savunma dilekçesi ver"):"Beyan dilekçesi ver")+'</button>';
 if(f.aktif&&d.is==="istinaf")dug+='<button class="btn altin" onclick="uyapIstinaf('+id(f.id)+')">İstinaf başvurusu</button>';
 return '<div class="uy-dosya'+(ac?' acil':'')+'" data-uy-ara="'+es(ara)+'">'+
  '<div class="bas"><b>'+es(turAd(f.tur))+' davası</b><span class="no">Dosya #'+id(f.id)+'</span></div>'+
  '<p class="uy-taraf"><b>'+(f.taraf==="davali"?"Davalı":"Davacı")+' vekili:</b> '+es(f.muvekkil||"—")+'<br><b>Karşı taraf:</b> '+es(f.karsi||"—")+'</p>'+
  '<div class="uy-is"><span class="uy-rz '+d.c+'">'+es(d.t)+'</span><span class="uy-rz '+k[1]+'">'+k[0]+(f.ucret>0?' · '+tl(f.ucret):'')+'</span>'+
  (d.son?'<span class="son'+(ac?' acil':'')+'">Son: '+es(zaman(d.son))+' · '+es(kalan(d.son))+'</span>':'')+'</div>'+
  '<div class="uy-dug">'+dug+'</div></div>';
}
function dosyalar(){return Array.isArray(U.v&&U.v.dosyalar)?U.v.dosyalar:[];}
function bekleyenSay(){return dosyalar().filter(function(f){var d=durumu(f);return f.aktif&&(d.is==="savunma"||d.is==="istinaf");}).length;}
function dosyaSekme(){
 var l=dosyalar().filter(function(f){
  if(U.suz==="bekleyen"){var d=durumu(f);return f.aktif&&(d.is==="savunma"||d.is==="istinaf");}
  if(U.suz==="kapanan")return !f.aktif||(f.durum==="karar"&&f.kesin);
  return f.aktif&&!(f.durum==="karar"&&f.kesin);
 });
 var cip=function(k,a){return '<button class="'+(U.suz===k?"aktif":"")+'" onclick="uyapSuz(\''+k+'\')">'+a+'</button>';};
 return '<div class="uy-sek" role="tablist">'+cip("aktif","Süren dosyalar")+cip("bekleyen","İşlem bekleyen"+(bekleyenSay()?' <span>'+bekleyenSay()+'</span>':''))+cip("kapanan","Kapananlar")+'</div>'+
  '<input class="uy-ara" type="search" id="uyAra" placeholder="Dosya no, müvekkil ya da karşı taraf ara" aria-label="Dosya ara" value="'+es(U.ara)+'" oninput="uyapAra(this.value)">'+
  (l.length?l.map(dosyaHtml).join(""):'<div class="kart"><p class="alt">'+(U.suz==="bekleyen"?"Şu anda süresi işleyen bir işlemin yok.":U.suz==="kapanan"?"Son 14 günde kapanan dosyan yok.":"Süren dosyan yok. Dava tekliflerini Adliye › dosyalardan verebilirsin.")+'</p></div>')+
  '<p class="uy-not" id="uyAraBos" hidden>Aramana uyan dosya yok.</p>';
}
function takvimSekme(){
 var ol=[];
 dosyalar().forEach(function(f){
  if(!f.aktif)return;
  if(f.durum==="acik"&&f.taraf==="davali"&&!f.savunma_verdim&&f.savunma_son)ol.push({t:f.savunma_son,b:"Savunma dilekçesi son günü",f:f,k:"kirmizi"});
  if(f.durum==="acik"&&f.karar_son)ol.push({t:f.karar_son,b:"Mahkemenin karar süresi",f:f,k:"gri"});
  var d=durumu(f);if(d.is==="istinaf")ol.push({t:f.istinaf_son,b:"İstinaf başvurusu son günü",f:f,k:"kirmizi"});
  if(f.istinaf&&f.istinaf.bit&&!f.kesin)ol.push({t:f.istinaf.bit,b:"İstinaf Dairesi karar süresi",f:f,k:"mavi"});
 });
 ol=ol.filter(function(x){return new Date(x.t).getTime()>simdiMs();}).sort(function(a,b){return new Date(a.t)-new Date(b.t);});
 if(!ol.length)return '<div class="kart"><p class="alt">Önünde işleyen bir süre yok.</p></div>';
 var gun="",h="";
 ol.forEach(function(x){
  var g=new Date(x.t).toLocaleDateString("tr-TR",{timeZone:"Europe/Istanbul",weekday:"long",day:"numeric",month:"long"});
  if(g!==gun){if(h)h+='</div>';h+='<div class="uy-gun">'+es(g)+'</div><div class="kart" style="padding:4px 12px">';gun=g;}
  h+='<div class="uy-olay" onclick="uyapDosyaAc('+id(x.f.id)+')"><i>'+(x.k==="kirmizi"?"⏰":"⚖️")+'</i><div><b>'+es(x.b)+'</b><small>Dosya #'+id(x.f.id)+' · '+es(x.f.muvekkil)+' — '+es(x.f.karsi)+'</small>'+
   '<small class="'+(acil(x.t)?"":"")+'" style="'+(acil(x.t)&&x.k==="kirmizi"?"color:#ff8a7d;font-weight:700":"")+'">'+es(zaman(x.t))+' · '+es(kalan(x.t))+'</small></div></div>';
 });
 return h+'</div>';
}
var IKON={beyan:"📄",karar:"⚖️",istinaf:"🏛️",vekalet:"🤝"};
function tebligatSekme(){
 var l=Array.isArray(U.v&&U.v.tebligat)?U.v.tebligat:[];
 if(!l.length)return '<div class="kart"><p class="alt">Son 14 günde dosyalarına gelen evrak yok.</p></div>';
 return '<div class="kart" style="padding:4px 12px">'+l.map(function(x){
  return '<div class="uy-olay" onclick="uyapDosyaAc('+id(x.dava)+')"><i>'+(IKON[x.tur]||"📄")+'</i><div><b>'+es(x.baslik)+'</b><small>Dosya #'+id(x.dava)+' · '+es(zaman(x.zaman))+'</small>'+(x.metin?'<small>'+es(x.metin)+(String(x.metin).length>=180?"…":"")+'</small>':'')+'</div></div>';
 }).join("")+'</div>';
}
function kadroSekme(){
 var v=U.v||{},k=v.kadro,tk=Array.isArray(v.kadro_teklifleri)?v.kadro_teklifleri:[],h="";
 tk.forEach(function(t){
  h+='<div class="kart"><h3>'+es(t.bakanlik)+' · kadro teklifi</h3><p class="alt">'+es(t.teklif_eden)+' seni kadrolu avukat olarak çalışmaya davet etti.</p>'+
   '<div class="uy-kv"><span>Aylık maaş</span><b>'+tl(t.maas_aylik)+'</b></div><div class="uy-kv"><span>Her gün ödenen</span><b>'+tl(t.gunluk)+'</b></div>'+
   '<div class="uy-kv"><span>Son yanıt</span><b>'+es(zaman(t.son))+'</b></div>'+(t.not?'<p class="uy-not">“'+es(t.not)+'”</p>':'')+
   '<p class="uy-not">Kabul edersen bakanlığın bütün dosyalarına (açık ve yeni) vekil olursun; maaşın her gün 09.00\'da bakanlık bütçesinden yatar. Kamu avukatı serbest dava alamaz (Av. K. m.12): bekleyen serbest tekliflerin düşer, süren dosyaların sürer. Baro görevlendirmeleri sürer.</p>'+
   '<div class="uy-dug"><button class="btn altin" onclick="uyapKadroYanit('+id(t.id)+',true)">Kabul et</button><button class="btn ikinci" onclick="uyapKadroYanit('+id(t.id)+',false)">Reddet</button></div></div>';
 });
 if(k){
  var od=Array.isArray(k.son_odemeler)?k.son_odemeler:[];
  h+='<div class="kart"><h3>'+es(k.ad)+' · kadrolu avukat</h3>'+
   '<div class="uy-kv"><span>Aylık maaş</span><b>'+tl(k.maas_aylik)+'</b></div><div class="uy-kv"><span>Günlük ödeme (09.00)</span><b>'+tl(k.gunluk)+'</b></div>'+
   '<div class="uy-kv"><span>Göreve başlama</span><b>'+es(zaman(k.baslangic))+'</b></div><div class="uy-kv"><span>Bugüne kadar ödenen</span><b>'+tl(k.toplam_odenen)+'</b></div>'+
   (k.odenmeyen_gun>0?'<p class="uy-not" style="color:#ff8a7d">Bakanlık kasası '+sayi(k.odenmeyen_gun)+' gündür maaşını ödeyemedi.</p>':'')+
   (od.length?'<h3 style="margin-top:12px;font-size:15px">Son ödemeler</h3>'+od.map(function(o){return '<div class="uy-kv"><span>'+es(new Date(o.gun).toLocaleDateString("tr-TR",{day:"numeric",month:"long"}))+'</span><b>'+(o.odendi?tl(o.tutar):'<span class="uy-rz kirmizi">ödenemedi</span>')+'</b></div>';}).join(""):'')+
   '<p class="uy-not">Bakanlığın dosyaları Dosyalarım\'da "Kadrolu" etiketiyle görünür. Kamu avukatı olduğun sürece serbest dava alamazsın.</p>'+
   '<div class="uy-dug"><button class="btn tehlike" onclick="uyapKadroIstifa()">Kadrodan istifa et</button></div></div>';
 }
 if(!h)h='<div class="kart"><h3>Kamu avukatlığı</h3><p class="alt">Bakanlıklar ruhsatlı avukatları aylık maaşla kadroya alabilir. Kadrolu avukat bakanlığın bütün davalarına bakar, maaşı her gün bakanlık bütçesinden ödenir. Bir bakanlık seni kadroya davet ettiğinde teklif burada görünür.</p></div>';
 return h;
}
function teklifSekme(){
 var l=Array.isArray(U.v&&U.v.teklifler)?U.v.teklifler:[],so=Array.isArray(U.v&&U.v.teklif_sonuc)?U.v.teklif_sonuc:[];
 var h=l.length?'<h3 style="font-size:15px;margin:0 0 8px">Yanıt bekleyen tekliflerim</h3>'+l.map(function(t){
  var kapali=t.dava_durum&&t.dava_durum!=="acik"&&t.dava_durum!=="karar";
  return '<div class="uy-dosya"><div class="bas"><b>'+(t.tur?es(turAd(t.tur))+' davası · ':'')+(t.taraf==="davali"?"Davalı":"Davacı")+' vekâleti</b><span class="no">Dosya #'+id(t.dava)+'</span></div>'+
   (t.muvekkil?'<p class="uy-taraf"><b>Müvekkil:</b> '+es(t.muvekkil)+(t.karsi?'<br><b>Karşı taraf:</b> '+es(t.karsi):'')+'</p>':'')+
   '<div class="uy-is"><span class="uy-rz '+(kapali?'gri">Dosya kapandı':'sari">Müvekkil yanıtı bekleniyor')+'</span><span class="uy-rz gri">'+tl(t.tutar)+(t.prim>0?' · %'+sayi(t.prim)+' prim':'')+'</span><span class="son">'+es(zaman(t.olusturma))+'</span></div>'+
   '<div class="uy-dug"><button class="btn ikinci" onclick="uyapDosyaAc('+id(t.dava)+')">Dosyayı aç</button></div></div>';
 }).join(""):'<div class="kart"><p class="alt">Yanıt bekleyen vekâlet teklifin yok. Dava dosyalarına Adliye ekranından teklif verebilirsin.</p></div>';
 if(so.length)h+='<h3 style="font-size:15px;margin:14px 0 8px">Son 14 günde sonuçlananlar</h3><div class="kart" style="padding:4px 12px">'+so.map(function(t){
  var ok=t.durum==="kabul";
  return '<div class="uy-olay" role="button" tabindex="0" onclick="uyapDosyaAc('+id(t.dava)+')"><i>'+(ok?'✅':'✖️')+'</i><div><b>Dosya #'+id(t.dava)+(t.tur?' · '+es(turAd(t.tur)):'')+' · '+(ok?'kabul edildi':'reddedildi')+'</b><small>'+(t.muvekkil?'Müvekkil: '+es(t.muvekkil)+' · ':'')+tl(t.tutar)+(t.prim>0?' · %'+sayi(t.prim)+' prim':'')+' · '+es(zaman(t.kabul_at||t.olusturma))+'</small></div></div>';
 }).join("")+'</div>';
 return h;
}
/* 06.12.2026 (öneri #1366): Müvekkillerim — dosyalar müvekkile göre gruplanır; her dosyaya tek dokunuşla gidilir. */
function muvekkilSekme(){
 var g={},sira=[];
 dosyalar().forEach(function(f){var k=String(f.muvekkil||"—");if(!g[k]){g[k]=[];sira.push(k);}g[k].push(f);});
 if(!sira.length)return '<div class="kart"><p class="alt">Henüz müvekkilin yok. Teklifin kabul edilince ya da Baro seni görevlendirince müvekkilin burada görünür.</p></div>';
 var puan=function(k){return g[k].some(function(f){var d=durumu(f);return f.aktif&&(d.is==="savunma"||d.is==="istinaf");})?0:g[k].some(function(f){return f.aktif&&!(f.durum==="karar"&&f.kesin);})?1:2;};
 sira.sort(function(a,b){return puan(a)-puan(b)||g[b].length-g[a].length||a.localeCompare(b,"tr");});
 return '<input class="uy-ara" type="search" placeholder="Müvekkil ya da dosya no ara" aria-label="Müvekkil ara" oninput="uyapAra(this.value)">'+
  sira.map(function(k){
  var l=g[k],sur=l.filter(function(f){return f.aktif&&!(f.durum==="karar"&&f.kesin);}).length,bek=l.filter(function(f){var d=durumu(f);return f.aktif&&(d.is==="savunma"||d.is==="istinaf");}).length;
  var kurum=l[0].kurum==="bakanlik"?"Bakanlık":l[0].kurum==="parti"?"Parti":l[0].kurum?"Kurum":"Kişi";
  var ara=[k].concat(l.map(function(f){return f.id;})).join(" ").toLocaleLowerCase("tr-TR");
  return '<div class="uy-dosya" data-uy-ara="'+es(ara)+'"><div class="bas"><b>'+es(k)+'</b><span class="no">'+kurum+' · '+l.length+' dosya</span></div>'+
   '<div class="uy-is">'+(sur?'<span class="uy-rz sari">'+sur+' süren</span>':'<span class="uy-rz gri">Süren dosya yok</span>')+(bek?'<span class="uy-rz kirmizi">'+bek+' işlem bekliyor</span>':'')+'</div>'+
   l.map(function(f){var d=durumu(f);return '<div class="uy-olay" role="button" tabindex="0" onclick="uyapDosyaAc('+id(f.id)+')"><i>📁</i><div><b>Dosya #'+id(f.id)+' · '+es(turAd(f.tur))+'</b><small>'+(f.taraf==="davali"?"Davalı":"Davacı")+' vekili · karşı taraf: '+es(f.karsi||"—")+'<br><span class="uy-rz '+d.c+'">'+es(d.t)+'</span>'+(d.son?' Son: '+es(zaman(d.son)):'')+'</small></div></div>';}).join("")+
   '</div>';
 }).join("")+'<p class="uy-not" id="uyAraBos" hidden>Aramana uyan müvekkil yok.</p>';
}
function uyapHtml(){
 var v=U.v||{},a=v.avukat||{},kz=v.kazanc||{},tb=(v.tebligat||[]).length,bek=bekleyenSay(),kt=(v.kadro_teklifleri||[]).length;
 var roz='<span class="uy-rz '+(a.calisabilir?"yesil":"kirmizi")+'">'+(a.calisabilir?"Ruhsat ve levha geçerli":"Mesleği icra edemiyor")+'</span>'+
  (a.sicil?'<span class="uy-rz gri">Baro sicil '+es(a.sicil)+'</span>':'')+(a.buro?'<span class="uy-rz mavi">'+es(a.buro)+'</span>':'')+
  (v.kadro?'<span class="uy-rz mor">'+es(v.kadro.ad)+' kadrosu</span>':'');
 var h='<div class="uy-ust"><div class="uy-logo"><i>⚖️</i><div><b>UYAP</b><small style="margin:0">Avukat Portalı · Av. '+es(a.ad||a.kad||"")+'</small></div></div>'+
  '<small>Bütün dosyaların, süreler, tebligatlar ve dilekçeler tek yerde.</small><div class="uy-rozetler">'+roz+'</div></div>';
 if(!a.ruhsatli){
  return h+'<div class="kart"><h3>UYAP yalnız avukatlar içindir</h3><p class="alt">Avukatlık ruhsatı almak için Adliye › Avukatlık bölümünden sınava gir; ardından Türkiye Barosu levhasına kaydol. Bakanlık adına işlem yapıyorsan Bakanlık Hukuk Müşavirliği ekranını kullan.</p>'+
   '<div class="uy-dug"><button class="btn ikinci" onclick="geriGit&&geriGit()">Adliye\'ye dön</button></div></div>';
 }
 if(a.engel)h+='<div class="kart"><p class="alt" style="color:#ff8a7d"><b>Uyarı:</b> '+es(a.engel)+'</p></div>';
 else if(a.buro_engel&&!v.kadro)h+='<div class="kart"><p class="alt"><b>Not:</b> '+es(a.buro_engel)+'</p></div>';
 h+='<div class="uy-ozet"><div><b>'+sayi(kz.aktif_dosya)+'</b><small>Süren dosya</small></div><div class="'+(bek?"kirmizi":"")+'"><b>'+sayi(bek)+'</b><small>İşlem bekleyen</small></div>'+
  '<div><b>'+sayi(tb)+'</b><small>Tebligat (14 gün)</small></div><div><b>'+es(tl((Number(kz.vekalet_30)||0)+(Number(kz.maas_30)||0)))+'</b><small>30 gün kazanç</small></div></div>';
 var sek=[["dosya","Dosyalarım",bek],["muvekkil","Müvekkillerim",0],["takvim","Takvim",0],["tebligat","Tebligat",0],["kadro","Kadrom",kt],["teklif","Tekliflerim",0]];
 h+='<div class="uy-sek" role="tablist">'+sek.map(function(s){return '<button role="tab" aria-selected="'+(U.sekme===s[0])+'" class="'+(U.sekme===s[0]?"aktif":"")+'" onclick="uyapSekme(\''+s[0]+'\')">'+s[1]+(s[2]?'<span>'+s[2]+'</span>':'')+'</button>';}).join("")+'</div>';
 h+='<div id="uyGovde">'+(U.sekme==="takvim"?takvimSekme():U.sekme==="tebligat"?tebligatSekme():U.sekme==="kadro"?kadroSekme():U.sekme==="teklif"?teklifSekme():U.sekme==="muvekkil"?muvekkilSekme():dosyaSekme())+'</div>';
 return h;
}
function uyapCiz(){stil();iskelet("UYAP Avukat Portalı",uyapHtml(),{geri:true});if(U.ara&&U.sekme==="dosya")window.uyapAra(U.ara);}
window.davaDosyasiAc=function(d){if(!id(d)||typeof adliyeDosya!=="function")return;if(typeof modalKapat==="function")modalKapat();if(typeof ekranAc==="function")ekranAc(function(){return adliyeDosya(id(d));});else adliyeDosya(id(d));};
async function uyapEkrani(){
 stil();
 if(!U.v&&typeof yukleniyor==="function")yukleniyor("UYAP Avukat Portalı");
 try{U.v=await API.rpc("uyap_portal");uyapCiz();}
 catch(err){iskelet("UYAP Avukat Portalı",'<div class="kart"><h3>UYAP açılamadı</h3><p class="alt">'+es(typeof hataCevir==="function"?hataCevir(err.message||String(err)):(err.message||err))+'</p><button class="btn ikinci" onclick="uyapEkrani()">Tekrar dene</button></div>',{geri:true});}
}
window.uyapEkrani=uyapEkrani;
window.uyapAc=function(sekme){if(sekme)U.sekme=sekme;if(typeof ekranAc==="function")ekranAc(uyapEkrani);else uyapEkrani();};
window.uyapSekme=function(s){U.sekme=s;uyapCiz();};
window.uyapSuz=function(s){U.suz=s;uyapCiz();};
window.uyapAra=function(q){
 U.ara=String(q||"");var a=U.ara.trim().toLocaleLowerCase("tr-TR"),n=0,t=0;
 document.querySelectorAll("#uyGovde [data-uy-ara]").forEach(function(el){t++;var g=!a||el.getAttribute("data-uy-ara").indexOf(a)>=0;el.hidden=!g;el.style.display=g?"":"none";if(g)n++;});
 var b=document.getElementById("uyAraBos");if(b)b.hidden=n>0||!a||!t;
};
window.uyapDosyaAc=function(d){if(typeof modalKapat==="function")modalKapat();if(typeof adliyeDosya!=="function")return;if(typeof ekranAc==="function")ekranAc(function(){return adliyeDosya(id(d));});else adliyeDosya(id(d));};
function dosyaBul(d){return dosyalar().filter(function(f){return id(f.id)===id(d)&&f.aktif;})[0];}
window.uyapDilekce=function(d){
 var f=dosyaBul(d);if(!f)return;
 var bas=f.taraf==="davali"?(f.savunma_verdim?"Ek savunma dilekçesi":"Savunma dilekçesi"):"Beyan dilekçesi";
 var m=modal('<h3>'+bas+'</h3><p class="alt">Dosya #'+id(f.id)+' · '+es(f.muvekkil)+' vekili olarak. Mahkemeye avukat beyanı olarak düşer'+(f.taraf==="davali"&&f.savunma_son?'; savunma son günü '+es(zaman(f.savunma_son)):'')+'.</p>'+
  (f.iddia?'<p class="uy-not"><b>İddia:</b> '+es(f.iddia)+'</p>':'')+
  '<div class="uy-alan"><label for="uyMetin">Dilekçe metni (20–6000 karakter)</label><textarea id="uyMetin" maxlength="6000" placeholder="Sayın Mahkeme, …"></textarea></div>'+
  '<p class="uy-not" id="uySay">0 / 6000</p><div class="uy-dug"><button class="btn altin" id="uyGonder">UYAP üzerinden gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
 var ta=m.querySelector("#uyMetin"),sy=m.querySelector("#uySay"),b=m.querySelector("#uyGonder");
 ta.oninput=function(){sy.textContent=ta.value.trim().length+" / 6000";};
 b.onclick=async function(){
  var t=ta.value.trim();if(t.length<20){toast("Dilekçe en az 20 karakter olmalı.",true);return;}
  b.disabled=true;
  try{await API.rpc("avukat_savunma_ver",{p_dava:id(f.id),p_metin:t});modalKapat();toast("Dilekçe mahkemeye ulaştı (Dosya #"+id(f.id)+").");await uyapEkrani();}
  catch(err){hata(err);b.disabled=false;}
 };
};
window.uyapIstinaf=function(d){
 var f=dosyaBul(d);if(!f)return;
 var m=modal('<h3>İstinaf başvurusu</h3><p class="alt">Dosya #'+id(f.id)+' · karar: '+es(f.karar||"—")+'. Son gün '+es(zaman(f.istinaf_son))+'. İstinaf teminatı müvekkilden alınır'+(f.kurum==="bakanlik"?' (bakanlık bütçesinden)':'')+'; karar bozulursa iade edilir.</p>'+
  '<div class="uy-alan"><label for="uyIst">İstinaf gerekçesi (20–4000 karakter)</label><textarea id="uyIst" maxlength="4000" placeholder="Kararın hukuka aykırılık sebepleri…"></textarea></div>'+
  '<div class="uy-dug"><button class="btn altin" id="uyIstGonder">Başvuruyu gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
 var b=m.querySelector("#uyIstGonder");
 b.onclick=async function(){
  var t=m.querySelector("#uyIst").value.trim();if(t.length<20){toast("Gerekçe en az 20 karakter olmalı.",true);return;}
  b.disabled=true;
  try{var r=await API.rpc("avukat_istinaf",{p_dava:id(f.id),p_gerekce:t});modalKapat();toast("İstinaf başvurusu alındı"+(r&&r.teminat?" · teminat "+tl(r.teminat):"")+".");await uyapEkrani();}
  catch(err){hata(err);b.disabled=false;}
 };
};
window.uyapKadroYanit=async function(kid,kabul){
 if(kabul&&typeof onayla==="function"&&!(await onayla("Kadroyu kabul et","Bakanlığın kadrolu avukatı olacaksın. Kamu avukatı olduğun sürece serbest dava alamazsın; bekleyen serbest tekliflerin düşer.","Kabul et")))return;
 try{var r=await API.rpc("bakanlik_avukat_yanit",{p_id:id(kid),p_kabul:!!kabul});
  toast(kabul?"Kadroya katıldın"+(r&&r.atanan_dosya?" · "+r.atanan_dosya+" dosya sana atandı":"")+".":"Teklifi reddettin.");YT.v=null;await uyapEkrani();}
 catch(err){hata(err);}
};
window.uyapKadroIstifa=async function(){
 if(typeof onayla==="function"&&!(await onayla("Kadrodan istifa","Bakanlık dosyalarındaki vekâletin sona erer, dosyalar varsa diğer kadrolu avukatlara geçer. Maaşın durur.","İstifa et",true)))return;
 try{await API.rpc("bakanlik_avukat_istifa");toast("Kadrodan istifa ettin; serbest avukatlığa döndün.");await uyapEkrani();}catch(err){hata(err);}
};

/* ================================================================ BAKANLIK HUKUK MÜŞAVİRLİĞİ */
function bDavaHtml(d,kadro){
 var vk=d.vekil,ks=KAYNAK[d.vekil_kaynak||"sozlesme"]||KAYNAK.sozlesme;
 var dur=d.durum==="acik"?(d.taraf==="davali"&&!d.savunma_geldi?["Savunma bekliyor","kirmizi",d.savunma_son]:["Yargılama sürüyor","sari",d.karar_son])
   :d.kesin?["Kesinleşti · "+(d.karar||""),"gri",null]:d.istinafta?["İstinafta","mavi",null]:["Karar: "+(d.karar||"—"),"sari",d.istinaf_son];
 var aktifKadro=(kadro||[]).filter(function(x){return x.durum==="aktif";});
 var atanabilir=aktifKadro.length&&(d.durum==="acik"||!d.kesin)&&(!vk||d.vekil_kaynak==="bakanlik");
 return '<div class="uy-dosya'+(!vk&&d.durum==="acik"?' acil':'')+'"><div class="bas"><b>'+es(turAd(d.tur))+' · bakanlık '+(d.taraf==="davali"?"davalı":"davacı")+'</b><span class="no">Dosya #'+id(d.id)+'</span></div>'+
  '<p class="uy-taraf"><b>Karşı taraf:</b> '+es(d.karsi||"—")+'</p>'+
  '<div class="uy-is"><span class="uy-rz '+dur[1]+'">'+es(dur[0])+'</span>'+(vk?'<span class="uy-rz '+ks[1]+'">Av. '+es(vk)+' · '+ks[0]+'</span>':'<span class="uy-rz kirmizi">Vekil yok'+(d.teklif?' · '+sayi(d.teklif)+' teklif':'')+'</span>')+
  (dur[2]?'<span class="son'+(acil(dur[2])?' acil':'')+'">Son: '+es(zaman(dur[2]))+' · '+es(kalan(dur[2]))+'</span>':'')+'</div>'+
  '<div class="uy-dug"><button class="btn ikinci" onclick="uyapDosyaAc('+id(d.id)+')">Dosyayı aç'+(!vk&&d.teklif?' · teklifler':'')+'</button>'+
  (atanabilir?'<button class="btn altin" onclick="bhAvukatAta('+id(d.id)+')">'+(vk?"Başka kadrolu avukata ver":"Kadrolu avukat ata")+'</button>':'')+'</div></div>';
}
function bakanlikHtml(){
 var v=B.v||{},ay=v.ayar||{},kadro=Array.isArray(v.kadro)?v.kadro:[],dav=Array.isArray(v.davalar)?v.davalar:[],g=v.giderler||{};
 var aktif=kadro.filter(function(x){return x.durum==="aktif";}),bos=dav.filter(function(d){return !d.vekil&&(d.durum==="acik"||!d.kesin);}).length;
 var h='<div class="uy-ust"><div class="uy-logo"><i>🏛️</i><div><b>HUKUK MÜŞAVİRLİĞİ</b><small style="margin:0">'+es(v.ad)+'</small></div></div>'+
  '<small>Bakanlığın davaları, kadrolu avukatları ve hukuk giderleri. Avukatlık ücreti, Baro görevlendirme ücreti, istinaf teminatı, mahkeme cezaları ve kadrolu avukat maaşları bakanlık bütçesinden ödenir; senin cüzdanına dokunulmaz.</small></div>';
 if((v.bakanliklar||[]).length>1)h+='<div class="uy-sek">'+v.bakanliklar.map(function(b){return '<button class="'+(b.kod===v.kod?"aktif":"")+'" onclick="bhSec(\''+es(b.kod)+'\')">'+es(b.ad)+'</button>';}).join("")+'</div>';
 h+='<div class="uy-ozet"><div><b>'+es(tl(v.kasa_tl))+'</b><small>Bakanlık kasası</small></div><div><b>'+sayi(aktif.length)+' / '+sayi(ay.kadro)+'</b><small>Kadrolu avukat</small></div>'+
  '<div class="'+(bos?"kirmizi":"")+'"><b>'+sayi(bos)+'</b><small>Vekilsiz dosya</small></div><div><b>'+es(tl(g.son30_tl))+'</b><small>30 gün hukuk gideri</small></div></div>';
 // Kadro
 h+='<div class="kart"><h3>Kadrolu avukatlar</h3><p class="alt">Kadrolu avukat bakanlığın açık ve yeni bütün davalarına kendiliğinden vekil olur. Maaş her gün 09.00\'da aylığın 1/30\'u olarak kasadan ödenir; kasa '+sayi(3)+' gün üst üste ödeyemezse kadro biter.</p>';
 if(!kadro.length)h+='<p class="uy-not">Henüz kadrolu avukat yok.</p>';
 kadro.forEach(function(k){
  h+='<div class="uy-dosya" style="margin-top:8px"><div class="bas"><b>Av. '+es(k.avukat)+'</b><span class="uy-rz '+(k.durum==="aktif"?"yesil":"sari")+'">'+(k.durum==="aktif"?"Görevde":"Teklif bekliyor")+'</span></div>'+
   '<div class="uy-is"><span>Aylık <b>'+tl(k.maas_aylik)+'</b> (günlük '+tl(k.gunluk)+')</span>'+(k.durum==="aktif"?'<span>· '+sayi(k.acik_dosya)+' açık dosya</span><span>· ödenen '+tl(k.toplam_odenen)+'</span>':'<span class="son">'+es(zaman(k.olusturma))+'</span>')+'</div>'+
   (k.odenmeyen_gun>0?'<p class="uy-not" style="color:#ff8a7d">Kasa '+sayi(k.odenmeyen_gun)+' gündür maaşı ödeyemedi.</p>':'')+(k.durum==="aktif"&&!k.calisabilir?'<p class="uy-not" style="color:#ff8a7d">Avukat şu anda mesleği icra edemiyor; kadro bir sonraki kontrolde biter.</p>':'')+
   '<div class="uy-dug"><button class="btn ikinci" onclick="bhMaas('+id(k.id)+','+Number(k.maas_aylik)+')">Maaşı değiştir</button>'+
   (k.durum==="aktif"?'<button class="btn tehlike" onclick="bhGorevdenAl('+id(k.id)+')">Görevine son ver</button>':'<button class="btn tehlike" onclick="bhTeklifGeri('+id(k.id)+')">Teklifi geri al</button>')+'</div></div>';
 });
 if(kadro.length<Number(ay.kadro||3))h+='<div class="uy-dug"><button class="btn altin" onclick="bhKadroAl()">Kadroya avukat al</button></div>';
 h+='<p class="uy-not">Dava başına anlaşmak da mümkün: dosyadaki avukat teklifini kabul ettiğinde ücret bakanlık bütçesinden ödenir.</p></div>';
 // Davalar
 h+='<div class="kart"><h3>Bakanlığın davaları</h3>'+(dav.length?'':'<p class="alt">Bakanlığın taraf olduğu süren dava yok.</p>')+'</div>'+dav.map(function(d){return bDavaHtml(d,kadro);}).join("");
 // Giderler
 var gl=Array.isArray(g.liste)?g.liste:[];
 h+='<div class="kart"><h3>Hukuk giderleri</h3>'+(gl.length?gl.map(function(x){return '<div class="uy-kv"><span>'+es(x.aciklama||"Hukuk gideri")+'<br><small style="color:var(--mut)">'+es(zaman(x.zaman))+'</small></span><b>'+tl(x.tl)+'</b></div>';}).join(""):'<p class="alt">Henüz hukuk gideri yok.</p>')+'</div>';
 return h;
}
async function bakanlikHukukEkrani(){
 stil();
 if(!B.v&&typeof yukleniyor==="function")yukleniyor("Hukuk Müşavirliği");
 try{
  B.v=await API.rpc("bakanlik_hukuk_panel",{p_bakanlik:B.sec||null});
  if(!B.v||!B.v.yetkili){iskelet("Hukuk Müşavirliği",'<div class="kart"><h3>Yetki yok</h3><p class="alt">Bu ekranı bakan, bakan vekili ve Cumhurbaşkanı kullanır.</p></div>',{geri:true});return;}
  B.sec=B.v.kod;iskelet("Hukuk Müşavirliği",bakanlikHtml(),{geri:true});
 }catch(err){iskelet("Hukuk Müşavirliği",'<div class="kart"><h3>Ekran açılamadı</h3><p class="alt">'+es(typeof hataCevir==="function"?hataCevir(err.message||String(err)):(err.message||err))+'</p><button class="btn ikinci" onclick="bakanlikHukukEkrani()">Tekrar dene</button></div>',{geri:true});}
}
window.bakanlikHukukEkrani=bakanlikHukukEkrani;
window.bakanlikHukukAc=function(kod){if(kod)B.sec=kod;if(typeof ekranAc==="function")ekranAc(bakanlikHukukEkrani);else bakanlikHukukEkrani();};
window.bhSec=function(k){B.sec=k;B.v=null;bakanlikHukukEkrani();};
function maasAlan(v,ay){
 var mn=Number(ay.maas_min)||60000,mx=Number(ay.maas_max)||250000,orta=Math.round((mn+mx)/2/5000)*5000;
 var hz=[mn,Math.round((mn+orta)/2/5000)*5000,orta,mx].filter(function(x,i,a){return a.indexOf(x)===i;});
 return '<div class="uy-alan"><label for="bhMaas">Aylık maaş ('+tl(mn)+' – '+tl(mx)+')</label><input id="bhMaas" type="number" inputmode="numeric" min="'+mn+'" max="'+mx+'" step="1000" value="'+(Number(v)||orta)+'"></div>'+
  '<div class="uy-hizli" id="bhHizli">'+hz.map(function(x){return '<button type="button" data-m="'+x+'">'+sayi(x/1000)+' bin</button>';}).join("")+'</div>'+
  '<p class="uy-not" id="bhGunluk"></p>';
}
function maasBagla(m,ay){
 var inp=m.querySelector("#bhMaas"),g=m.querySelector("#bhGunluk"),mn=Number(ay.maas_min)||60000,mx=Number(ay.maas_max)||250000;
 var guncel=function(){var q=Number(inp.value),ok=Number.isInteger(q)&&q>=mn&&q<=mx;
  m.querySelectorAll("#bhHizli button").forEach(function(b){b.classList.toggle("aktif",Number(b.getAttribute("data-m"))===q);});
  g.innerHTML=ok?'Her gün 09.00\'da <b>'+tl(Math.round(q/30))+'</b> bakanlık kasasından ödenir (kasada şu an '+tl(B.v&&B.v.kasa_tl)+').':'<span style="color:#ff8a7d">'+tl(mn)+' ile '+tl(mx)+' arasında tam sayı yaz.</span>';return ok;};
 m.querySelectorAll("#bhHizli button").forEach(function(b){b.onclick=function(){inp.value=b.getAttribute("data-m");guncel();};});
 inp.oninput=guncel;guncel();return guncel;
}
window.bhKadroAl=function(){
 var ay=(B.v&&B.v.ayar)||{},secili="";
 var m=modal('<h3>Kadroya avukat al</h3><p class="alt">Ruhsatlı ve baroya kayıtlı bir avukata '+es(B.v&&B.v.ad)+' adına kadro teklif et. Avukat '+sayi(ay.teklif_saat||48)+' saat içinde UYAP\'tan yanıtlar.</p>'+
  '<div class="uy-alan"><label for="bhAra">Avukat ara (ad soyad ya da kullanıcı adı)</label><input id="bhAra" type="search" autocomplete="off" placeholder="En az 2 harf ya da boş bırak"></div>'+
  '<div id="bhAday" style="margin-top:8px"><p class="uy-not">Yükleniyor…</p></div>'+maasAlan(0,ay)+
  '<div class="uy-alan"><label for="bhNot">Not (isteğe bağlı)</label><input id="bhNot" maxlength="300" placeholder="Örn. Bakanlığın davalarını üstlenmeni istiyoruz"></div>'+
  '<div class="uy-dug"><button class="btn altin" id="bhGonder" disabled>Teklif gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
 var liste=m.querySelector("#bhAday"),gonder=m.querySelector("#bhGonder"),maasOk=maasBagla(m,ay),zam=null;
 var durum=function(){gonder.disabled=!secili||!maasOk();};
 m.querySelector("#bhMaas").addEventListener("input",durum);
 m.querySelectorAll("#bhHizli button").forEach(function(b){b.addEventListener("click",durum);});
 var getir=async function(q){
  try{var l=await API.rpc("bakanlik_avukat_adaylari",{p_ara:q||""});
   liste.innerHTML=(l||[]).length?l.map(function(a){return '<div class="uy-aday'+(a.kad===secili?' secili':'')+'" data-kad="'+es(a.kad)+'"><div><b>Av. '+es(a.ad||a.kad)+'</b><small>'+(a.buro?es(a.buro)+' · ':'')+sayi(a.acik_dosya)+' açık dosya · sicil '+es(a.sicil)+'</small></div></div>';}).join(""):'<p class="uy-not">Uygun avukat bulunamadı.</p>';
   liste.querySelectorAll("[data-kad]").forEach(function(x){x.onclick=function(){secili=x.getAttribute("data-kad");liste.querySelectorAll(".uy-aday").forEach(function(y){y.classList.toggle("secili",y===x);});durum();};});
  }catch(err){liste.innerHTML='<p class="uy-not">'+es(err.message||err)+'</p>';}
 };
 m.querySelector("#bhAra").oninput=function(){var q=this.value.trim();clearTimeout(zam);zam=setTimeout(function(){getir(q.length>=2?q:"");},300);};
 getir("");
 gonder.onclick=async function(){
  if(gonder.disabled)return;gonder.disabled=true;
  try{await API.rpc("bakanlik_avukat_teklif",{p_bakanlik:B.v.kod,p_kad:secili,p_maas:Number(m.querySelector("#bhMaas").value),p_not:m.querySelector("#bhNot").value});
   modalKapat();toast("Kadro teklifi Av. "+secili+"'e gönderildi.");await bakanlikHukukEkrani();}
  catch(err){hata(err);gonder.disabled=false;}
 };
};
window.bhMaas=function(kid,mevcut){
 var ay=(B.v&&B.v.ayar)||{};
 var m=modal('<h3>Maaşı değiştir</h3><p class="alt">Yeni maaş bir sonraki günlük ödemeden geçerlidir.</p>'+maasAlan(mevcut,ay)+
  '<div class="uy-dug"><button class="btn altin" id="bhKaydet">Kaydet</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
 var ok=maasBagla(m,ay),b=m.querySelector("#bhKaydet");
 b.onclick=async function(){if(!ok())return;b.disabled=true;
  try{await API.rpc("bakanlik_avukat_maas",{p_id:id(kid),p_maas:Number(m.querySelector("#bhMaas").value)});modalKapat();toast("Maaş güncellendi.");await bakanlikHukukEkrani();}
  catch(err){hata(err);b.disabled=false;}};
};
window.bhGorevdenAl=async function(kid){
 if(typeof onayla==="function"&&!(await onayla("Görevine son ver","Avukatın bakanlık dosyalarındaki vekâleti sona erer; dosyalar diğer kadrolu avukatlara geçer, yoksa vekilsiz kalır (süreler korunur).","Görevine son ver",true)))return;
 try{await API.rpc("bakanlik_avukat_gorevden_al",{p_id:id(kid),p_gerekce:""});toast("Kadro sona erdi.");await bakanlikHukukEkrani();}catch(err){hata(err);}
};
window.bhTeklifGeri=async function(kid){
 try{await API.rpc("bakanlik_avukat_teklif_geri",{p_id:id(kid)});toast("Teklif geri alındı.");await bakanlikHukukEkrani();}catch(err){hata(err);}
};
window.bhAvukatAta=function(dava){
 var l=((B.v&&B.v.kadro)||[]).filter(function(x){return x.durum==="aktif";});
 if(!l.length){toast("Önce kadroya avukat al.",true);return;}
 var m=modal('<h3>Dosya #'+id(dava)+' · avukat ata</h3><p class="alt">Dosya seçtiğin kadrolu avukata verilir. Dosyada sözleşmeli ya da Baro avukatı varsa değiştirilemez.</p>'+
  '<div class="uy-alan"><label for="bhSec">Kadrolu avukat</label><select id="bhSec">'+l.map(function(k){return '<option value="'+es(k.avukat)+'">Av. '+es(k.avukat)+' · '+sayi(k.acik_dosya)+' açık dosya</option>';}).join("")+'</select></div>'+
  '<div class="uy-dug"><button class="btn altin" id="bhAta">Ata</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
 var b=m.querySelector("#bhAta");
 b.onclick=async function(){b.disabled=true;
  try{await API.rpc("bakanlik_dava_avukat_ata",{p_dava:id(dava),p_kad:m.querySelector("#bhSec").value});modalKapat();toast("Dosya atandı.");await bakanlikHukukEkrani();}
  catch(err){hata(err);b.disabled=false;}};
};

/* ================================================================ Girişler */
function yetki(){
 if(YT.v&&Date.now()-YT.z<90000)return Promise.resolve(YT.v);
 return API.rpc("bakanlik_hukuk_panel",{p_bakanlik:null}).then(function(v){YT.v=v||{};YT.z=Date.now();return YT.v;},function(){YT.v={};YT.z=Date.now();return YT.v;});
}
function kisayol(baslik){
 if(typeof baslik!=="string")return;
 var adliye=baslik==="Adliye",bak=/^(Bakanlık masası|.*Bakanlığı|Devlet)$/.test(baslik);
 if(!adliye&&!bak)return;
 stil();
 var ic=document.getElementById("icerik");if(!ic||document.getElementById("uyGiris"))return;
 if(adliye){
  ic.insertAdjacentHTML("afterbegin",'<div class="kart" id="uyGiris"><div class="uy-giris"><button class="btn altin" onclick="uyapAc()">⚖️ Davalarım ve Müvekkillerim (UYAP)</button><span id="uyGirisBak"></span></div></div>');
 }
 yetki().then(function(v){
  if(!v||!v.yetkili)return;
  var hedef=document.getElementById("uyGirisBak");
  var btn='<button class="btn ikinci" style="width:100%;min-height:48px" onclick="bakanlikHukukAc()">🏛️ '+((v.bakanliklar||[]).length>1?"Bakanlık hukuk müşavirliği":es(v.ad)+" · hukuk müşavirliği")+'</button>';
  if(hedef){hedef.outerHTML=btn.replace('style="width:100%;min-height:48px"','');return;}
  var ic2=document.getElementById("icerik");if(!ic2||document.getElementById("uyGirisB"))return;
  ic2.insertAdjacentHTML("afterbegin",'<div class="kart" id="uyGirisB">'+btn+'</div>');
 }).catch(function(){});
}
function sar(){
 var once=window.iskelet;if(typeof once!=="function"||once.__uyap)return;
 var yeni=function(baslik){var r=once.apply(this,arguments);try{kisayol(baslik);}catch(_){}return r;};
 yeni.__uyap=true;for(var k in once)if(Object.prototype.hasOwnProperty.call(once,k))yeni[k]=once[k];
 window.iskelet=yeni;try{iskelet=yeni;}catch(_){}
}
sar();setTimeout(sar,3400);
})();
