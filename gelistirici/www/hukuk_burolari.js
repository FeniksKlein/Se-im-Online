/* =====================================================================
   HUKUK BÜROLARI — büro paneli, kasa, prim, danışmanlık, sıralama (30.11.2026)
   İstek (Ercan): hukuk büroları gerçek bir işletme olsun; avukatlar büroya bağlı çalışsın, ücret %80 avukat / %20 büro
   bölünsün, bürolar şirket ve partilerle danışmanlık sözleşmesi yapsın, itibar ve sıralama olsun.
   Sunucu: migration hukuk_buro_a_temel / b_kurallar / c_api / d_muvekkil_null_duzeltme / e_adli_yardim_varlik (30.11.2026).
   Bu dosya yalnız EKRANDIR; yetki, para ve kural denetimlerinin tamamı RPC içinde sunucudadır.
     - hukukBuroAc()          : Hukuk bürom (özet, kasa, avukatlar, danışmanlık, görevlendirme, hareketler)
     - hukukSiralamaAc()      : itibar / kazanılan dava / gelir / avukat sayısı / bireysel avukat sıralamaları
     - hukukKurumTeklifleri() : şirket ya da parti yetkilisine gelen danışmanlık teklifleri
     - hukukBuroProfil(id)    : büronun herkese açık profili (mali bilgi yok)
   Adliye › "Hukuk büroları" kartına giriş düğmeleri ekler; "Hukuk bürosu işlemleri" düğmesi bu panele açılır.
   Dava dosyası: kurum tarafı avukat zorunluysa taraf beyan düğmesi kalkar; parti/şirket yetkilisine
   "Kurum kasasından öde" seçeneği gelir. avukatlik.js, baro.js ve avukat_zorunlu.js'ten SONRA yüklenir.
   ===================================================================== */
(function(){
'use strict';
if(window.SO_HUKUK_BURO_V1)return;
if(typeof adliyeHtml!=='function'||typeof adliyeDosya!=='function'||typeof modal!=='function')return;
window.SO_HUKUK_BURO_V1=true;
const h=x=>typeof e==='function'?e(String(x??'')):String(x??'').replace(/[&<>"']/g,'');
const para=n=>Number(n||0).toLocaleString('tr-TR',{maximumFractionDigits:0})+' ₺';
const stamp=d=>d?(typeof tarihSaat==='function'?tarihSaat(d):new Date(d).toLocaleString('tr-TR')):'—';
const RPC=(k,v)=>API.rpc(k,v||{});
const cevir=err=>{const m=(err&&err.message)||String(err||'');try{return typeof hataCevir==='function'?hataCevir(m):m;}catch(_){return m;}};
const hata=err=>toast(cevir(err),true);
const IN='style="width:100%;min-width:0;box-sizing:border-box;padding:12px;border-radius:10px;background:var(--bg);border:1px solid var(--line2);color:inherit;outline:none;font-size:16px"';
const alan=(etiket,ic)=>'<div class="alan"><label style="font-size:15px">'+etiket+'</label>'+ic+'</div>';
const kv=(k,v)=>'<div class="kv"><span class="k">'+k+'</span><span class="v">'+v+'</span></div>';
const tirnak=s=>h(JSON.stringify(String(s??'')));
const KTUR=t=>t==='parti'?'Siyasi parti':t==='bakanlik'?'Bakanlık':'Şirket';
const TUR={pay:'Avukatlık ücreti payı',prim_payi:'Başarı primi payı',danismanlik:'Danışmanlık sözleşmesi',sahip_cekim:'Sahibin çekimi',prim_odeme:'Çalışan primi',otomatik_aktarim:'Sahibe otomatik aktarım',kapanis:'Kapanış devri',iade:'İade'};
const SDURUM={teklif:['Yanıt bekliyor','sari'],aktif:['Sürüyor','yesil'],ret:['Reddedildi',''],iptal:['Geri çekildi',''],bitti:['Tamamlandı','altin']};
const GDURUM={avukat_bekliyor:['Avukatın yanıtı bekleniyor','sari'],muvekkil_bekliyor:['Kurum onayı bekleniyor','sari'],atandi:['Görevlendirildi','yesil'],ret:['Avukat kabul etmedi',''],iptal:['Düştü','']};
const rozet=(c)=>'<span class="rozet '+(c[1]||'')+'">'+h(c[0])+'</span>';
let SON=null,SIR=null,SEK='itibar';

/* ---------- Hukuk bürom ---------- */
function kuralHtml(k){
 if(!k)return '';
 let z='';
 if(k.buro_zorunlu)z+='<p class="alt"'+(k.yeni_dava_alabilir?'':' style="color:var(--warn)"')+'>'+(k.burom?'Büroya bağlı çalışıyorsun; yeni dava alabilirsin.'
   :(k.yeni_dava_alabilir?'<b>'+h(stamp(k.buro_zorunlu_bas))+'</b> tarihinden sonra yeni dava alabilmek için bir hukuk bürosuna bağlı olmalısın.'
     :'<b>Bürosuz olduğun için yeni dava alamazsın.</b> Süren davaların, ruhsatın ve Baro görevlendirmelerin etkilenmez.'))+'</p>';
 if(k.pay_acik)z+='<p class="kucuk">Yeni vekâlet sözleşmelerinde avukatlık ücreti ve başarı priminin %'+h(100-Number(k.buro_pay_yuzde))+'’i avukata, %'+h(k.buro_pay_yuzde)+'’i büro kasasına gider. Eski sözleşmeler ve Baro görevlendirmeleri bu paylaşımın dışındadır.</p>';
 return z;
}
function burosuzHtml(d){
 return '<div class="kart"><h3>Bir hukuk bürosuna bağlı değilsin</h3>'+kuralHtml(d.kural)
  +'<p class="alt">Kendi büronu açabilir (kuruluş '+para((d.kural||{}).kurulus_ucret)+') ya da bir büro sahibinin davetini kabul edebilirsin. Bir avukat aynı anda yalnız bir büroda çalışır.</p>'
  +(d.avukat_miyim?'<button class="btn altin" onclick="hukukBuroEskiPanel()">Büro aç / davetlerimi gör</button>':'<p class="kucuk">Büro açmak ve büroda çalışmak için ruhsatlı, baroya kayıtlı avukat olmalısın.</p>')
  +'<button class="btn ikinci" onclick="hukukSiralamaAc()">Büro sıralamalarını gör</button></div>';
}
function ozetHtml(d){
 const b=d.burom,it=d.itibar||{};
 return '<div class="kart"><div class="baslik"><b>⚖️ '+h(b.ad)+'</b>'+(b.sahibi?'<span class="rozet altin">Büro sahibisin</span>':'<span class="rozet">Büro avukatı</span>')+'</div>'
  +kv('Şehir',h(b.sehir||'—'))+kv('Kurucu','Av. '+h(b.kurucu))+kv('Kuruluş',h(stamp(b.kurulus)))
  +kv('İtibar puanı','<b>'+h(Math.round(Number(it.puan||0)))+'</b>')
  +kv('Kazanılan / kaybedilen dava',h(it.kazanilan||0)+' / '+h(it.kaybedilen||0))
  +kv('Başarılı istinaf',h(it.istinaf_basari||0))+kv('Aktif avukat',h(it.aktif_avukat??(d.uyeler||[]).length))
  +kuralHtml(d.kural)
  +'<p class="kucuk">İtibar sunucuda yarım saatte bir hesaplanır: kesinleşen davalar, başarılı istinaflar, tamamlanan danışmanlıklar ve aktif avukat sayısı artırır; kaybedilen davalar ve Baro disiplin cezaları düşürür. Danışıklı ve yan hesap davaları sayılmaz.</p></div>';
}
function kasaHtml(d){
 if(!d.burom.sahibi)return '';
 const k=Number(d.kasa||0),oto=(d.kural||{}).kasa_otomatik_aktar;
 return '<div class="kart"><h3>💰 Büro kasası</h3>'+kv('Kasadaki para','<b>'+para(k)+'</b>')+kv('Son 30 gün gelir',para(d.gelir_30g))+kv('Son 30 gün çıkış',para(d.gider_30g))+kv('Toplam gelir',para(d.toplam_gelir))
  +(oto?'<p class="kucuk">Kasadaki para şu an yarım saatte bir kendiliğinden cüzdanına aktarılıyor. Çalışanına prim ödemek istersen aktarımdan önce kasada para varken öde.</p>':'')
  +(Number(d.sermaye||0)>0?kv('Senin koyduğun sermaye',para(d.sermaye)):'')
  +'<button class="btn altin" '+(k>0?'':'disabled ')+'onclick="hukukKasaCek()">Kasadan cüzdanıma aktar</button>'
  +'<button class="btn ikinci" onclick="hukukKasaYatir()">Cebimden kasaya para koy</button>'
  +'<p class="kucuk">Kendi cebinden koyduğun para büronun sermayesi sayılır; kasadan otomatik aktarımla cüzdanına geri dönmez. İstediğin zaman “Kasadan cüzdanıma aktar” ile geri alabilirsin.</p>'
  +'<p class="kucuk">Büro sahibi çalışan avukatın kişisel cüzdanına dokunamaz; yalnız büro kasasını yönetir.</p></div>';
}
function uyelerHtml(d){
 const sahip=d.burom.sahibi;
 let z='<div class="kart"><h3>Avukatlar ('+(d.uyeler||[]).length+')</h3>';
 (d.uyeler||[]).forEach(u=>{
  z+='<div class="liste-satir" style="align-items:flex-start;flex-wrap:wrap"><div class="orta"><b>Av. '+h(u.kad)+'</b>'+(u.sahibi?' <span class="rozet altin">Sahip</span>':'')+(u.calisabilir?'':' <span class="rozet sari">Çalışamıyor</span>')
   +'<div class="kucuk">'+h(u.acik_dava)+' açık dava · '+h(u.kazanilan)+' kazanılan / '+h(u.tamamlanan)+' sonuçlanan · Katılım: '+h(stamp(u.katilim))+'</div>'
   +(u.katki!=null?'<div class="kucuk">Büroya kazandırdığı: <b>'+para(u.katki)+'</b>'+(Number(u.aldigi_prim)?' · Aldığı prim: '+para(u.aldigi_prim):'')+'</div>':'')+'</div>'
   +(sahip&&!u.sahibi?'<div style="display:flex;gap:6px;flex:1 1 100%;margin-top:6px"><button class="btn ikinci yarim" onclick="hukukPrimOde('+tirnak(u.kad)+')">Prim öde</button><button class="btn tehlike yarim" onclick="hukukUyeCikar('+tirnak(u.kad)+')">Bürodan çıkar</button></div>':'')
   +'</div>';
 });
 if(sahip){
  z+='<button class="btn ikinci" onclick="avukatDavet('+Number(d.burom.id)+')">Avukat davet et</button>';
  if((d.davetler||[]).length)z+='<p class="kucuk">Yanıt bekleyen davetler: '+d.davetler.map(x=>'Av. '+h(x.kad)).join(', ')+'</p>';
 }
 return z+'</div>';
}
function sozlesmeHtml(d){
 const sahip=d.burom.sahibi,acik=(d.kural||{}).danismanlik_acik,l=d.sozlesmeler||[];
 let z='<div class="kart"><h3>🤝 Kurumsal danışmanlık</h3><p class="alt">Şirketler, siyasi partiler ve bakanlıklarla 7, 15 ya da 30 günlük hukuk danışmanlığı sözleşmesi. Bedel kurumun kasasından büro kasasına geçer; sözleşme süresince kurumun davalarına büro avukatları ek ücret almadan görevlendirilir.</p>';
 if(!acik)z+='<p class="kucuk" style="color:var(--warn)">Kurumsal danışmanlık yönetim tarafından henüz açılmadı.</p>';
 l.forEach(s=>{
  z+='<div class="liste-satir" style="align-items:flex-start;flex-wrap:wrap"><div class="orta"><b>'+h(s.kurum)+'</b> '+rozet(SDURUM[s.durum]||[s.durum,''])
   +'<div class="kucuk">'+KTUR(s.kurum_tur)+' · '+h(s.gun)+' gün'+(s.ucret!=null?' · '+para(s.ucret):'')+(s.durum==='aktif'?' · Bitiş: '+h(stamp(s.bit)):' · '+h(stamp(s.olusturma)))+'</div></div>'
   +(sahip&&s.durum==='aktif'?'<button class="btn ikinci" style="flex:1 1 100%;margin-top:6px" onclick="hukukGorevTeklif('+Number(s.id)+')">Kurumun davasına avukat görevlendir</button>':'')
   +(sahip&&s.durum==='teklif'?'<button class="btn ikinci" style="flex:1 1 100%;margin-top:6px" onclick="hukukTeklifGeriCek('+Number(s.id)+')">Teklifi geri çek</button>':'')+'</div>';
 });
 if(!l.length)z+='<p class="kucuk">Henüz sözleşme yok.</p>';
 if(sahip&&acik)z+='<div id="hbTalepKutu"></div><button class="btn altin" onclick="hukukDanismanlikTeklif()">Kuruma danışmanlık teklif et</button>'
  +'<p class="kucuk">Teklifi sen verirsin: kurumu (şirket, parti ya da bakanlık) seç, süreyi ve bedeli yaz. Kurumun yetkilisi Adliye › “Kurumuma gelen danışmanlık teklifleri”nden kabul eder; bedel kurum kasasından büro kasana geçer.</p>';
 return z+'</div>';
}
function gorevHtml(d){
 const l=d.gorevlendirmeler||[];if(!l.length)return '';
 let z='<div class="kart"><h3>Dava görevlendirmeleri</h3>';
 l.forEach(g=>{
  z+='<div class="liste-satir" style="align-items:flex-start;flex-wrap:wrap"><div class="orta"><b>Dava #'+h(g.dava)+' · '+h(g.kurum)+'</b> '+rozet(GDURUM[g.durum]||[g.durum,''])
   +'<div class="kucuk">Av. '+h(g.avukat)+' · '+(g.taraf==='davaci'?'davacı':'davalı')+' vekilliği · '+h(stamp(g.zaman))+'</div></div>'
   +(g.benim&&g.durum==='avukat_bekliyor'?'<div style="display:flex;gap:6px;flex:1 1 100%;margin-top:6px"><button class="btn altin yarim" onclick="hukukGorevYanit('+Number(g.id)+',true)">Görevi kabul et</button><button class="btn ikinci yarim" onclick="hukukGorevYanit('+Number(g.id)+',false)">Reddet</button></div>':'')
   +(g.durum==='atandi'?'<button class="btn ikinci" style="flex:1 1 100%;margin-top:6px" onclick="ekranAc(()=>adliyeDosya('+Number(g.dava)+'))">Dosyayı aç</button>':'')+'</div>';
 });
 return z+'</div>';
}
function hareketHtml(d){
 if(!d.burom.sahibi)return '';
 const l=d.hareketler||[];
 let z='<div class="kart"><h3>Gelir ve gider geçmişi</h3>';
 l.forEach(x=>{const t=Number(x.tutar);
  z+='<div class="liste-satir"><div class="orta"><b style="color:var('+(t>=0?'--good':'--warn')+')">'+(t>=0?'+':'−')+para(Math.abs(t))+'</b> · '+h(TUR[x.tur]||x.tur)
   +'<div class="kucuk">'+h(x.aciklama||'')+(x.avukat?' · Av. '+h(x.avukat):'')+'</div><div class="kucuk">'+h(stamp(x.zaman))+' · Kasa: '+para(x.bakiye)+'</div></div></div>';});
 if(!l.length)z+='<p class="kucuk">Henüz kasa hareketi yok.</p>';
 return z+'</div>';
}
function altHtml(d){
 return '<div class="kart"><button class="btn ikinci" onclick="hukukSiralamaAc()">Büro sıralamalarını gör</button>'
  +(d.burom.sahibi?'<button class="btn tehlike" style="margin-top:8px" onclick="hukukBuroKapat()">Büroyu kapat</button><p class="kucuk">Kapatırsan kasadaki para sana devredilir, avukatların bürosuz kalır; süren davalar düşmez.</p>'
   :'<button class="btn tehlike" style="margin-top:8px" onclick="hukukBuroAyril()">Bürodan ayrıl</button><p class="kucuk">Ayrılınca ruhsatın ve süren davaların etkilenmez; yeni dava almak için bir büroya bağlı olman gerekebilir.</p>')+'</div>';
}
async function buroEkrani(){
 yukleniyor('Hukuk bürom');
 let d;
 try{d=await RPC('hukuk_buro_panel');}catch(err){iskelet('Hukuk bürom','<div class="bos">'+h(cevir(err))+'</div>',{geri:true});return;}
 SON=d;
 if(!d.burom){iskelet('Hukuk bürom',burosuzHtml(d),{geri:true});return;}
 iskelet('Hukuk bürom',ozetHtml(d)+kasaHtml(d)+uyelerHtml(d)+gorevHtml(d)+sozlesmeHtml(d)+hareketHtml(d)+altHtml(d),{geri:true});
 if(d.burom.sahibi&&(d.kural||{}).danismanlik_acik)talepYukle();
}
/* 04.12.2026: kurumların bürodan istediği danışmanlık teklifleri (hukuk_danismanlik_talepler) */
let TALEP=[];
async function talepYukle(){
 const k=document.getElementById('hbTalepKutu');if(!k)return;
 try{TALEP=await RPC('hukuk_danismanlik_talepler');if(!Array.isArray(TALEP))TALEP=[];}catch(_){TALEP=[];}
 if(!TALEP.length||!document.getElementById('hbTalepKutu'))return;
 k.innerHTML='<h4 style="margin:10px 0 4px">Senden teklif isteyen kurumlar</h4>'+TALEP.map((x,i)=>'<div class="liste-satir" style="align-items:flex-start;flex-wrap:wrap"><div class="orta"><b>'+h(x.kurum)+'</b> '
  +(x.sozlesmeli?rozet(['Başka büroyla sözleşmeli','']):x.teklif_verildi?rozet(['Teklif verdin','yesil']):rozet(['Teklif bekliyor','sari']))
  +'<div class="kucuk">'+KTUR(x.kurum_tur)+' · '+h(x.gun)+' gün istendi · '+h(x.isteyen)+' · '+h(stamp(x.zaman))+'</div>'
  +(x.aciklama?'<div class="kucuk" style="white-space:pre-wrap">“'+h(x.aciklama)+'”</div>':'')+'</div>'
  +(!x.sozlesmeli&&!x.teklif_verildi?'<button class="btn altin" style="flex:1 1 100%;margin-top:6px" onclick="hukukTalepYanitla('+i+')">Bu kuruma teklif ver</button>':'')+'</div>').join('');
}
window.hukukTalepYanitla=i=>{const x=TALEP[i];if(x)hukukDanismanlikTeklif({tur:x.kurum_tur,id:x.kurum_id,ad:x.kurum,gun:x.gun});};
const tazele=()=>buroEkrani();
window.hukukBuroAc=()=>ekranAc(buroEkrani);
const eskiPanel=window.avukatBuroPanel;
window.hukukBuroEskiPanel=()=>{if(typeof eskiPanel==='function')return eskiPanel();};
window.avukatBuroPanel=()=>ekranAc(buroEkrani);

async function islem(k,v,mesaj){try{const r=await RPC(k,v);if(mesaj)toast(mesaj);await tazele();return r;}catch(err){hata(err);return null;}}
window.hukukKasaCek=()=>{
 const k=Number((SON||{}).kasa||0);
 const m=modal('<p class="alt">Kasada '+para(k)+' var. Çektiğin tutar cüzdanına geçer ve büro defterine yazılır.</p>'
  +alan('Çekilecek tutar (₺)','<input id="hbTutar" type="number" inputmode="numeric" min="1" step="1" max="'+k+'" value="'+k+'" '+IN+'>')
  +'<button class="btn altin" id="hbGonder">Cüzdanıma aktar</button>');
 adlFormBaslik(m,'Büro kasasından çek');
 m.querySelector('#hbGonder').onclick=async()=>{const t=Math.floor(Number(m.querySelector('#hbTutar').value));if(!(t>=1))return toast('Geçerli bir tutar yaz.',true);
  try{await RPC('hukuk_buro_kasa_cek',{p_tutar:t});modalKapat();toast(para(t)+' cüzdanına aktarıldı.');await tazele();}catch(err){hata(err);}};
};
window.hukukKasaYatir=()=>{
 const m=modal('<p class="alt">Koyduğun tutar cüzdanından düşer ve büro kasasına geçer. Büronun sermayesi sayılır; otomatik aktarımla geri dönmez.</p>'
  +alan('Koyulacak tutar (₺)','<input id="hbTutar" type="number" inputmode="numeric" min="1" step="1" '+IN+'>')
  +'<button class="btn altin" id="hbGonder">Kasaya koy</button>');
 adlFormBaslik(m,'Büro kasasına para koy');
 m.querySelector('#hbGonder').onclick=async()=>{const t=Math.floor(Number(m.querySelector('#hbTutar').value));if(!(t>=1))return toast('Geçerli bir tutar yaz.',true);
  try{await RPC('hukuk_buro_kasa_yatir',{p_tutar:t});modalKapat();toast(para(t)+' büro kasasına kondu.');await tazele();}catch(err){hata(err);}};
};
window.hukukPrimOde=kad=>{
 const k=Number((SON||{}).kasa||0);
 const m=modal('<p class="alt">Av. '+h(kad)+' için büro kasasından prim. Kasada '+para(k)+' var.</p>'
  +alan('Prim tutarı (₺)','<input id="hbTutar" type="number" inputmode="numeric" min="1" step="1" max="'+k+'" '+IN+'>')
  +alan('Açıklama (isteğe bağlı)','<input id="hbNot" maxlength="200" placeholder="Örnek: Kasım ayı başarı primi" '+IN+'>')
  +'<button class="btn altin" id="hbGonder">Primi öde</button>');
 adlFormBaslik(m,'Çalışana prim öde');
 m.querySelector('#hbGonder').onclick=async()=>{const t=Math.floor(Number(m.querySelector('#hbTutar').value));if(!(t>=1))return toast('Geçerli bir tutar yaz.',true);
  try{await RPC('hukuk_buro_prim_ode',{p_kad:kad,p_tutar:t,p_aciklama:m.querySelector('#hbNot').value});modalKapat();toast('Prim ödendi.');await tazele();}catch(err){hata(err);}};
};
window.hukukUyeCikar=async kad=>{if(await onayla('Avukatı bürodan çıkar','Av. '+h(kad)+' bürondan çıkarılacak. Ruhsatı ve süren davaları etkilenmez; büro adına yeni iş alamaz.','Bürodan çıkar',true))await islem('hukuk_buro_uye_cikar',{p_kad:kad},'Avukat bürodan çıkarıldı.');};
window.hukukBuroAyril=async()=>{if(await onayla('Bürodan ayrıl','Bürodan ayrılacaksın. Ruhsatın ve süren davaların etkilenmez; büro zorunluluğu açıksa yeni dava almak için başka bir büroya bağlanman gerekir.','Ayrıl',true))await islem('avukat_buro_ayril',{},'Bürodan ayrıldın.');};
window.hukukBuroKapat=async()=>{if(await onayla('Büroyu kapat','Büro kapanacak, kasadaki para cüzdanına devredilecek ve bütün avukatların bürosuz kalacak. Süren danışmanlık sözleşmesi varsa kapatılamaz.','Büroyu kapat',true))await islem('hukuk_buro_kapat',{},'Büro kapatıldı.');};
window.hukukTeklifGeriCek=id=>islem('hukuk_danismanlik_iptal',{p_id:id},'Teklif geri çekildi.');
window.hukukGorevYanit=(id,kabul)=>islem('hukuk_gorev_yanit',{p_id:id,p_kabul:kabul},kabul?'Görevi kabul ettin; dosyada vekil olarak görünüyorsun.':'Görevlendirme reddedildi.');

window.hukukDanismanlikTeklif=async(on)=>{
 on=on&&typeof on==='object'?on:null;
 let kurumlar=[];try{kurumlar=await RPC('adliye_kurum_listesi');if(!Array.isArray(kurumlar))kurumlar=[];}catch(_){kurumlar=[];}
 const sirketler=kurumlar.filter(x=>x.tur==='sirket'),partiler=((typeof ADL!=='undefined'&&ADL&&ADL.partiler)||[]).slice();
 let bakanliklar=[];try{bakanliklar=await RPC('hukuk_bakanlik_listesi');if(!Array.isArray(bakanliklar))bakanliklar=[];}catch(_){bakanliklar=[];}
 if(on&&on.tur==='bakanlik'&&!bakanliklar.some(x=>Number(x.id)===Number(on.id)))bakanliklar.unshift({id:on.id,ad:on.ad});
 if(on&&on.tur==='sirket'&&!sirketler.some(x=>Number(x.id)===Number(on.id)))sirketler.unshift({tur:'sirket',id:on.id,ad:on.ad});
 if(on&&on.tur==='parti'&&!partiler.some(x=>Number(x.id)===Number(on.id)))partiler.unshift({id:on.id,ad:on.ad});
 const tavan=Number((SON&&SON.kural&&SON.kural.danismanlik_gunluk_tavan)||0);
 const m=modal('<p class="alt">Teklif kurumun yetkilisine bildirilir ve 72 saat geçerlidir. Kabul edilirse bedel kurum kasasından büro kasasına geçer.</p>'
  +alan('Kurum türü','<select id="hbTur" '+IN+'><option value="sirket">Şirket</option><option value="parti">Siyasi parti</option>'+(bakanliklar.length?'<option value="bakanlik">Bakanlık</option>':'')+'</select>')
  +'<div id="hbSirketKutu">'+alan('Şirket ara','<input id="hbAra" placeholder="Şirket adı" '+IN+'>')+alan('Şirket','<select id="hbSirket" '+IN+'></select>')+'</div>'
  +'<div id="hbPartiKutu" style="display:none">'+alan('Parti','<select id="hbParti" '+IN+'>'+partiler.map(x=>'<option value="'+Number(x.id)+'">'+h(x.ad)+'</option>').join('')+'</select>')+'</div>'
  +'<div id="hbBakanlikKutu" style="display:none">'+alan('Bakanlık','<select id="hbBakanlik" '+IN+'>'+bakanliklar.map(x=>'<option value="'+Number(x.id)+'">'+h(x.ad)+'</option>').join('')+'</select>')+'<p class="kucuk">Bedel bakanlık kasasından ödenir; kamu parası olduğu için bedelin üst sınırı kadrolu avukatın azami maaşı kadardır.</p></div>'
  +alan('Süre','<select id="hbGun" '+IN+'><option value="7">7 gün</option><option value="15">15 gün</option><option value="30">30 gün</option></select>')
  +alan('Sözleşme bedeli (₺)','<input id="hbUcret" type="number" inputmode="numeric" min="0" step="1" '+IN+'>')
  +alan('Not (isteğe bağlı)','<textarea id="hbNot" rows="3" maxlength="500" '+IN+'></textarea>')
  +'<button class="btn altin" id="hbGonder">Teklifi gönder</button>');
 adlFormBaslik(m,'Danışmanlık teklifi');
 const tur=m.querySelector('#hbTur'),ss=m.querySelector('#hbSirket'),ara=m.querySelector('#hbAra');
 const listele=()=>{const q=ara.value.trim().toLocaleLowerCase('tr');ss.innerHTML=sirketler.filter(x=>!q||String(x.ad).toLocaleLowerCase('tr').includes(q)).slice(0,200).map(x=>'<option value="'+h(x.id)+'">'+h(x.ad)+'</option>').join('');};
 listele();ara.oninput=listele;
 tur.onchange=()=>{m.querySelector('#hbSirketKutu').style.display=tur.value==='sirket'?'':'none';m.querySelector('#hbPartiKutu').style.display=tur.value==='parti'?'':'none';m.querySelector('#hbBakanlikKutu').style.display=tur.value==='bakanlik'?'':'none';};
 if(on){tur.value=on.tur;tur.onchange();if(on.tur==='sirket')ss.value=String(on.id);else m.querySelector(on.tur==='bakanlik'?'#hbBakanlik':'#hbParti').value=String(on.id);if([7,15,30].includes(Number(on.gun)))m.querySelector('#hbGun').value=String(on.gun);}
 m.querySelector('#hbGonder').onclick=async()=>{
  const id=Number(tur.value==='sirket'?ss.value:m.querySelector(tur.value==='bakanlik'?'#hbBakanlik':'#hbParti').value),u=Math.floor(Number(m.querySelector('#hbUcret').value)),g=Number(m.querySelector('#hbGun').value);
  if(!id)return toast('Kurumu seç.',true);
  if(!(u>=0)||m.querySelector('#hbUcret').value==='')return toast('Sözleşme bedelini yaz.',true);
  if(tavan>0&&u>tavan*g)return toast(g+' günlük sözleşmenin bedeli en çok '+para(tavan*g)+' olabilir.',true);
  try{await RPC('hukuk_danismanlik_teklif',{p_kurum_tur:tur.value,p_kurum_id:id,p_gun:g,p_ucret:u,p_aciklama:m.querySelector('#hbNot').value});modalKapat();toast('Teklif gönderildi.');await tazele();}catch(err){hata(err);}
 };
};
window.hukukGorevTeklif=sid=>{
 const uy=((SON||{}).uyeler||[]).filter(u=>u.calisabilir);
 const m=modal('<p class="alt">Sözleşmeli kurumun taraf olduğu davaya büro avukatını öner. Avukat kabul edince kurumun vekili olur; ek ücret alınmaz.</p>'
  +alan('Dava numarası','<input id="hbDava" type="number" inputmode="numeric" min="1" step="1" placeholder="Örnek: 104" '+IN+'>')
  +alan('Görevlendirilecek avukat','<select id="hbAv" '+IN+'>'+uy.map(u=>'<option value="'+h(u.kad)+'">Av. '+h(u.kad)+(u.sahibi?' (sen)':'')+' · '+h(u.acik_dava)+' açık dava</option>').join('')+'</select>')
  +'<button class="btn altin" id="hbGonder">Görevlendirme öner</button>');
 adlFormBaslik(m,'Davaya avukat görevlendir');
 m.querySelector('#hbGonder').onclick=async()=>{const dv=Math.floor(Number(m.querySelector('#hbDava').value));if(!(dv>=1))return toast('Dava numarasını yaz.',true);
  try{const r=await RPC('hukuk_gorev_teklif',{p_sozlesme:sid,p_dava:dv,p_kad:m.querySelector('#hbAv').value});modalKapat();toast(r&&r.durum==='atandi'?'Dava #'+dv+' için vekil oldun.':'Görevlendirme avukata bildirildi.');await tazele();}catch(err){hata(err);}};
};

/* ---------- Kurum yetkilisi: gelen teklifler ---------- */
window.hukukKurumTeklifleri=async()=>{
 let l,kr=[];try{[l,kr]=await Promise.all([RPC('hukuk_danismanlik_kurumum'),RPC('hukuk_danismanlik_kurumlarim').catch(()=>[])]);}catch(err){return hata(err);}
 l=Array.isArray(l)?l:[];KURUMLARIM=Array.isArray(kr)?kr:[];
 let z='<p class="alt">Genel başkanı ya da yetkili yardımcısı olduğun partiye, yöneticisi olduğun şirketlere ve bakanı olduğun bakanlığa gelen hukuk danışmanlığı teklifleri. Kabul edersen bedel kurum kasasından ödenir.</p>'
  +'<div class="kart" style="background:var(--bg);margin:8px 0"><b>Nasıl işler?</b>'
  +'<p class="kucuk" style="margin-top:4px">1) Teklifi hukuk bürosu verir: büro sahibi Adliye › Hukuk bürom › Kurumsal danışmanlık › “Kuruma danışmanlık teklif et”.<br>2) Kurumun yetkilisi teklifi burada kabul eder; bedel kurum kasasından büro kasasına geçer.<br>3) Sözleşme süresince (7, 15 ya da 30 gün) büro avukatları kurumun davalarına ek ücret almadan görevlendirilir.</p>'
  +(KURUMLARIM.length?'<button class="btn altin" style="margin-top:6px" onclick="hukukDanismanlikIste()">Bir hukuk bürosundan teklif iste</button>'
    :'<p class="kucuk" style="margin-top:4px">Teklif isteyebilmek için partide genel başkan ya da hukuk/mali yetkili genel başkan yardımcısı, şirkette yönetici, bakanlıkta bakan olmalısın.</p>')
  +'<button class="btn ikinci" style="margin-top:6px" onclick="modalKapat();hukukSiralamaAc()">Hukuk bürolarını incele</button>'
  +'<button class="btn ikinci" style="margin-top:6px" onclick="modalKapat();hukukBuroAc()">Büro sahibiysen: Hukuk büroma git</button></div>';
 l.forEach(s=>{
  z+='<div class="kart" style="background:var(--bg);margin:8px 0"><b>'+h(s.buro)+'</b> → <b>'+h(s.kurum)+'</b> '+rozet(SDURUM[s.durum]||[s.durum,''])
   +'<div class="kucuk">İtibar '+h(Math.round(Number(s.itibar||0)))+' · '+h(s.gun)+' gün · '+para(s.ucret)+(s.durum==='aktif'?' · Bitiş: '+h(stamp(s.bit)):'')+'</div>'
   +(s.aciklama?'<p class="kucuk" style="white-space:pre-wrap">'+h(s.aciklama)+'</p>':'')
   +(s.durum==='teklif'?'<div style="display:flex;gap:6px;margin-top:6px"><button class="btn altin yarim" onclick="hukukKurumKarar('+Number(s.id)+',true,'+tirnak(s.buro)+','+Number(s.ucret)+')">Kabul et</button><button class="btn ikinci yarim" onclick="hukukKurumKarar('+Number(s.id)+',false)">Reddet</button></div>':'')
   +'<button class="btn ikinci" style="margin-top:6px" onclick="hukukBuroProfil('+Number(s.buro_id)+')">Büro profilini gör</button></div>';
 });
 if(!l.length)z+='<p class="kucuk">Bekleyen teklif ya da süren sözleşme yok.</p>';
 const m=modal(z);adlFormBaslik(m,'Kurumuma gelen danışmanlık teklifleri');
};
let KURUMLARIM=null;
async function kurumlarimAl(){if(Array.isArray(KURUMLARIM))return KURUMLARIM;try{const r=await RPC('hukuk_danismanlik_kurumlarim');KURUMLARIM=Array.isArray(r)?r:[];}catch(_){KURUMLARIM=[];}return KURUMLARIM;}
/* 04.12.2026: kurum yetkilisi bir bürodan teklif ister (para taşımaz; büro sahibine bildirim gider) */
window.hukukDanismanlikIste=async(buroId)=>{
 const kr=(await kurumlarimAl()).filter(x=>!x.sozlesmeli);
 if(!kr.length)return toast('Teklif isteyebileceğin (sözleşmesi olmayan) bir kurumun yok.',true);
 let burolar=[];
 if(!buroId){try{const s=await RPC('hukuk_siralama');burolar=(s&&s.itibar)||[];}catch(_){burolar=[];}if(!burolar.length)return toast('Şu an teklif istenebilecek hukuk bürosu yok.',true);}
 const m=modal('<p class="alt">Seçtiğin büronun sahibine bildirim gider. Büro sahibi teklifini (süre ve bedel) gönderince “Kurumuma gelen danışmanlık teklifleri”nde görürsün; kabul etmedikçe kurum kasasından para çıkmaz.</p>'
  +alan('Kurum','<select id="hbKurum" '+IN+'>'+kr.map((x,i)=>'<option value="'+i+'">'+h(x.ad)+' ('+(x.tur==='parti'?'parti':x.tur==='bakanlik'?'bakanlık':'şirket')+')</option>').join('')+'</select>')
  +(buroId?'':alan('Hukuk bürosu','<select id="hbBuro" '+IN+'>'+burolar.map(b=>'<option value="'+Number(b.id)+'">'+h(b.ad)+' · itibar '+h(Math.round(Number(b.puan||0)))+'</option>').join('')+'</select>'))
  +alan('İstenen süre','<select id="hbGun" '+IN+'><option value="7">7 gün</option><option value="15">15 gün</option><option value="30" selected>30 gün</option></select>')
  +alan('Not (isteğe bağlı)','<textarea id="hbNot" rows="3" maxlength="300" placeholder="Örnek: Parti kapatma davasında temsil istiyoruz" '+IN+'></textarea>')
  +'<button class="btn altin" id="hbGonder">Teklif iste</button>');
 adlFormBaslik(m,'Danışmanlık teklifi iste');
 m.querySelector('#hbGonder').onclick=async()=>{
  const k=kr[Number(m.querySelector('#hbKurum').value)],bid=Number(buroId||m.querySelector('#hbBuro').value);
  if(!k||!bid)return toast('Kurumu ve büroyu seç.',true);
  try{await RPC('hukuk_danismanlik_talep',{p_buro:bid,p_kurum_tur:k.tur,p_kurum_id:Number(k.id),p_gun:Number(m.querySelector('#hbGun').value),p_aciklama:m.querySelector('#hbNot').value});modalKapat();toast('Talebin büroya iletildi. Teklif gelince bildirim alırsın.');}catch(err){hata(err);}
 };
};
window.hukukKurumKarar=async(id,kabul,buro,ucret)=>{
 if(kabul&&!(await onayla('Danışmanlık sözleşmesi',h(buro)+' ile sözleşme imzalanacak ve '+para(ucret)+' kurum kasasından ödenecek. Bağlı olduğun büroyla kurum adına sözleşme imzalayamazsın.','Sözleşmeyi imzala')))return;
 try{await RPC('hukuk_danismanlik_karar',{p_id:id,p_kabul:kabul});modalKapat();toast(kabul?'Sözleşme imzalandı.':'Teklif reddedildi.');}catch(err){hata(err);}
};

/* ---------- Profil ve sıralamalar ---------- */
window.hukukBuroProfil=async id=>{
 let b;try{b=await RPC('hukuk_buro_profil',{p_buro:id});}catch(err){return hata(err);}
 if(!b)return toast('Büro bulunamadı.',true);
 const m=modal(kv('Kurucu','Av. '+h(b.kurucu))+kv('Şehir',h(b.sehir))+kv('Kuruluş',h(stamp(b.kurulus)))+kv('İtibar puanı','<b>'+h(Math.round(Number(b.itibar||0)))+'</b>')
  +kv('Aktif avukat',h(b.aktif_avukat))+kv('Kazanılan / kaybedilen',h(b.kazanilan)+' / '+h(b.kaybedilen))+kv('Sonuçlanan dava',h(b.tamamlanan))
  +kv('Başarılı istinaf',h(b.istinaf_basari))+kv('Süren danışmanlık sözleşmesi',h(b.danismanlik_aktif))
  +'<p class="kucuk" style="margin-top:8px">Avukatlar: '+((b.avukatlar||[]).map(x=>'Av. '+h(x)).join(', ')||'—')+'</p>'
  +'<div id="hbProfilIste"></div>');
 adlFormBaslik(m,b.ad);
 kurumlarimAl().then(kr=>{const k=m.querySelector('#hbProfilIste');if(k&&kr.some(x=>!x.sozlesmeli))k.innerHTML='<button class="btn altin" style="margin-top:8px" onclick="modalKapat();hukukDanismanlikIste('+Number(id)+')">Kurumum için bu bürodan teklif iste</button>';});
};
const SEKLER=[['itibar','İtibar'],['kazanan','Kazanılan dava'],['gelir','Gelir'],['avukat_sayisi','Avukat sayısı'],['avukatlar','Avukatlar']];
function sirCiz(){
 const d=SIR||{},l=d[SEK]||[];
 let z='<div class="kart"><div style="display:flex;flex-wrap:wrap;gap:6px">'+SEKLER.map(s=>'<button class="btn '+(s[0]===SEK?'altin':'ikinci')+'" style="flex:1 1 30%;min-width:0" onclick="hukukSiralamaSek(&quot;'+s[0]+'&quot;)">'+s[1]+'</button>').join('')+'</div></div><div class="kart">';
 if(SEK==='avukatlar'){
  z+='<h3>En başarılı avukatlar</h3>';
  l.forEach((a,i)=>{z+='<div class="liste-satir"><div class="orta"><b>'+(i+1)+'. Av. '+h(a.kad)+'</b><div class="kucuk">'+h(a.buro||'Bağımsız')+' · '+h(a.kazanilan)+' kazanılan / '+h(a.tamamlanan)+' sonuçlanan'+(a.oran!=null?' · %'+h(a.oran):'')+'</div></div></div>';});
 }else{
  z+='<h3>'+h({itibar:'En itibarlı hukuk büroları',kazanan:'En çok dava kazanan bürolar',gelir:'En çok gelir elde eden bürolar',avukat_sayisi:'En çok avukatı olan bürolar'}[SEK])+'</h3>';
  l.forEach((b,i)=>{
   const deger=SEK==='itibar'?'İtibar '+Math.round(Number(b.puan||0)):SEK==='kazanan'?b.kazanilan+' kazanılan / '+b.kaybedilen+' kaybedilen':SEK==='avukat_sayisi'?b.aktif_avukat+' avukat':'İtibar '+Math.round(Number(b.puan||0));
   z+='<div class="liste-satir"><div class="orta"><b>'+(i+1)+'. '+h(b.ad)+'</b><div class="kucuk">'+h(deger)+' · '+h(b.sehir)+' · Kurucu: Av. '+h(b.kurucu)+'</div></div><button class="btn ikinci" style="width:auto" onclick="hukukBuroProfil('+Number(b.id)+')">Profil</button></div>';
  });
  if(SEK==='gelir')z+='<p class="kucuk">Sıra toplam gelire göredir; büroların gelir tutarları yalnız kendi sahibine görünür.</p>';
 }
 if(!l.length)z+='<p class="kucuk">Henüz sıralanacak kayıt yok.</p>';
 z+='<p class="kucuk">Sıralamalar yarım saatte bir güncellenir'+(d.hesap_at?' · Son hesap: '+h(stamp(d.hesap_at)):'')+'.</p></div>';
 iskelet('Hukuk sıralamaları',z,{geri:true});
}
async function siralamaEkrani(){
 yukleniyor('Hukuk sıralamaları');
 try{SIR=await RPC('hukuk_siralama');}catch(err){iskelet('Hukuk sıralamaları','<div class="bos">'+h(cevir(err))+'</div>',{geri:true});return;}
 sirCiz();
}
window.hukukSiralamaAc=()=>ekranAc(siralamaEkrani);
window.hukukSiralamaSek=k=>{SEK=k;sirCiz();};

/* ---------- Adliye girişi ---------- */
const GIRIS='<div id="hbGiris" style="display:flex;flex-wrap:wrap;gap:6px;margin:6px 0 10px">'
 +'<button class="btn altin" style="flex:1 1 140px;min-width:0" onclick="hukukBuroAc()">Hukuk bürom</button>'
 +'<button class="btn ikinci" style="flex:1 1 140px;min-width:0" onclick="hukukSiralamaAc()">Sıralamalar</button>'
 +'<button class="btn ikinci" style="flex:1 1 100%;min-width:0" onclick="hukukKurumTeklifleri()">Kurumuma gelen danışmanlık teklifleri</button></div>';
const oncekiHtml=adliyeHtml;
adliyeHtml=async function(){
 let s=await oncekiHtml.apply(this,arguments);
 try{if(typeof s==='string'&&s.indexOf('id="hbGiris"')<0)s=s.replace('<h3>Hukuk büroları</h3>','<h3>Hukuk büroları</h3>'+GIRIS);}catch(_){}
 return s;
};

/* ---------- Dava dosyası: zorunlu temsil ve kurum kasasından ödeme ---------- */
// baro_dava_bilgi yanıtı avukat_zorunlu.js tarafından zaten isteniyor; ikinci bir istek atmamak için yanıt dinlenir.
// API nesnesi açılışta sonradan kurulduğu için dinleyici ilk dosya açılışında takılır.
const BILGI={};
function dinle(){
 try{
  if(!API||typeof API.rpc!=='function'||API.rpc.__hb)return;
  const rpc0=API.rpc;
  const y=function(k,v){const p=rpc0.apply(this,arguments);try{if(k==='baro_dava_bilgi'&&v&&p&&typeof p.then==='function')p.then(b=>{BILGI[v.p_dava]=b;},()=>{});}catch(_){}return p;};
  y.__hb=true;API.rpc=y;
 }catch(_){}
}
window.hukukTeklifKurum=async(tid,id)=>{
 if(!(await onayla('Kurum kasasından öde','Avukatlık ücreti kendi cüzdanından değil, temsil ettiğin partinin ya da şirketin kasasından ödenecek ve vekâlet sözleşmesi kurulacak.','Kurum kasasından öde ve kabul et')))return;
 try{await RPC('avukat_teklif_karar_kurum',{p_teklif:tid,p_kabul:true});toast('Vekâlet sözleşmesi kuruldu; ücret kurum kasasından ödendi.');await adliyeDosya(id);}catch(err){hata(err);}
};
const oncekiDosya=adliyeDosya;
adliyeDosya=async function(id){
 dinle();delete BILGI[id];
 await oncekiDosya.apply(this,arguments);
 try{
  const root=document.getElementById('icerik'),b=BILGI[id];
  if(!root||!b||root.querySelector('#hbDosya'))return;
  let ek='';
  if(b.taraf_zorunlu&&b.dava_acik){
   [...root.querySelectorAll('button')].forEach(x=>{const t=x.textContent.trim();if(t==='Kendi savunmamı / beyanımı sun'||t==='Savunma / beyan ver')x.remove();});
   [...root.querySelectorAll('p')].forEach(x=>{if(x.textContent.indexOf('Bu davada kendini temsil edebilir')>=0)x.remove();});
   ek+='<p class="alt" style="color:var(--warn)"><b>Bu dosyada kurum avukatla temsil edilmek zorunda.</b> Aşağıdaki avukat tekliflerinden birini kabul et ya da Türkiye Barosu kartından avukat görevlendirilmesini iste. Süresinde avukat tutulmazsa Baro kendiliğinden görevlendirir; savunma süresi buna göre uzatılmıştır.</p>';
  }
  if(b.istinaf_zorunlu&&!b.dava_acik&&b.kaybeden&&b.muvekkil_taraf===b.kaybeden&&b.istinaf_son&&new Date(b.istinaf_son).getTime()>Date.now()&&!b.istinaf_vekili){
   [...root.querySelectorAll('p')].forEach(x=>{if(x.textContent.indexOf('Bu davada kendini temsil edebilir')>=0)x.remove();});
   ek+='<p class="alt"><b>Bu karara istinaf başvurusunu avukat yapar.</b> Son gün '+h(stamp(b.istinaf_son))+'. Avukatın varsa dosyadan o başvurur; yoksa Türkiye Barosu kartından avukat iste (ödeme gücün yoksa ücretsizdir).</p>';
  }
  if(b.muvekkil_taraf&&!b.benim_taraf&&b.dava_acik){
   [...root.querySelectorAll('button[onclick]')].forEach(x=>{const mm=/^avukatTeklifKarar\((\d+),true/.exec(x.getAttribute('onclick')||'');
    if(mm)x.insertAdjacentHTML('afterend','<button class="btn ikinci" style="width:auto" onclick="hukukTeklifKurum('+Number(mm[1])+','+Number(id)+')">Kurum kasasından öde</button>');});
  }
  if(ek){const k=document.createElement('div');k.className='kart';k.id='hbDosya';k.innerHTML=ek;const panel=root.querySelector('#avukatHukukPanel');if(panel)panel.insertAdjacentElement('beforebegin',k);else root.appendChild(k);}
 }catch(err){if(window.console)console.warn('Hukuk bürosu dosya düzeni:',err.message);}
};
})();
