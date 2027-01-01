/* 2026-10-14 | Tarim, kitap/yayinevi ve biletli etkinlik arayuzleri */
(function(){
"use strict";
// Kitap yazma kutulari: koyu temada okunurluk ve mobilde tam genislik.
(function(){const st=document.createElement("style");st.textContent=`
#ucSummary,#ucContent{display:block!important;box-sizing:border-box!important;width:100%!important;max-width:100%!important;min-width:0!important;background:var(--panel2,#111831)!important;color:var(--txt,#f5f6ff)!important;-webkit-text-fill-color:var(--txt,#f5f6ff)!important;border:1px solid var(--line2,#3c496e)!important;border-radius:12px!important;padding:12px 14px!important;font-size:16px!important;line-height:1.5!important;opacity:1!important;resize:vertical}
#ucSummary{min-height:115px!important}#ucContent{min-height:220px!important}
#ucSummary::placeholder,#ucContent::placeholder{color:var(--muted,#98a4bf)!important}
`;document.head.appendChild(st)})();
const E= s=>typeof e==="function"?e(String(s??"")):String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const TL=n=>Math.round(Number(n)||0).toLocaleString("tr-TR")+" ₺";
const DT=x=>x?new Date(x).toLocaleString("tr-TR",{dateStyle:"short",timeStyle:"short"}):"—";
const NAME={uc_bugday:"🌾 Buğday",uc_sebze:"🥬 Sebze",uc_sut:"🥛 Süt",uc_et:"🥩 Et"};
let tab="tarim",cache=null,busy=false;
const btn=(label,act,alt=false)=>'<button class="btn '+(alt?'ikinci':'altin')+'" onclick="'+act+'">'+E(label)+'</button>';
const card=(head,desc,actions="")=>'<div class="kart" style="margin-bottom:10px;padding:15px"><h3 style="margin-bottom:7px">'+E(head)+'</h3><p class="alt">'+desc+'</p>'+actions+'</div>';
const opts=arr=>arr.map(x=>'<option value="'+E(x[0])+'">'+E(x[1])+'</option>').join("");
const field=(id,label,value,type="text",min=null,max=null)=>'<div class="alan"><label>'+E(label)+'</label><input id="'+id+'" type="'+type+'" value="'+E(value??"")+'"'+(min!==null?' min="'+min+'"':'')+(max!==null?' max="'+max+'"':'')+'></div>';
const select=(id,label,items)=>'<div class="alan"><label>'+E(label)+'</label><select id="'+id+'">'+opts(items)+'</select></div>';
const area=(id,label,value="",rows=4)=>'<div class="alan"><label>'+E(label)+'</label><textarea id="'+id+'" rows="'+rows+'">'+E(value)+'</textarea></div>';
const val=(el,id)=>el.querySelector("#"+id)?.value??"";
const note=msg=>'<p class="alt">'+E(msg)+'</p>';
const companyButton=btn("🏢 Şirketlerime git","ekranAc(sirketYonetimEkrani)",true);
function dialog(title,content,label,action){
 const m=modal("<h3>"+E(title)+"</h3>"+content+'<button class="btn altin" id="ucSubmit">'+E(label)+'</button>'+btn("Vazgeç","modalKapat()",true));
 const b=m.querySelector("#ucSubmit");
 b.onclick=async()=>{
   if(b.disabled)return;b.disabled=true;
   try{const ok=await action(m);if(ok!==false){modalKapat();toast("İşlem tamamlandı.");if(typeof durumYenile==="function")durumYenile().catch(()=>{});await open(tab);}}
   catch(err){toast(typeof hataCevir==="function"?hataCevir(err.message):String(err.message),true);}
   finally{b.disabled=false;}
 };
 return m;
}
async function command(func,args){return API.rpc(func,args)}
const farmCo=()=>cache?.sirketler||[];
const pressCo=()=>cache?.yayinevleri||[];
const eventCo=()=>cache?.sirketler||[];
async function open(which){
 tab=["tarim","kitap","etkinlik"].includes(which)?which:"tarim";
 yukleniyor("Yeni ekonomi");
 try{
  cache=await API.rpc({tarim:"uc_tarim_panel",kitap:"uc_kitap_panel",etkinlik:"uc_etkinlik_panel"}[tab]);
  paint();
 }catch(err){iskelet("Yeni Ekonomi",card("Bağlantı hatası",E(err.message||String(err)),btn("Tekrar dene","ucEkonomiEkrani('"+tab+"')")));toast(err.message||String(err),true);}
}
function paint(){
  const tabs=[["tarim","🌾 Tarım ve çiftlik"],["kitap","📚 Kitap ve yayınevi"],["etkinlik","🎟️ Etkinlikler"]];
  const head='<section class="sahne"><div class="ne">İŞ DÜNYASI · YENİ FAALİYETLER</div><h2 style="font-size:25px;margin:9px 0">Üret, yayımla, organize et</h2><p class="alt">Her işlem mevcut şirketin ve oyuncunun gerçek oyun bakiyesine bağlıdır. Satışlar ve giderler kalıcıdır.</p></section>'+
   '<div class="segment" style="overflow-x:auto;margin:14px 0">'+tabs.map(x=>'<button class="'+(tab===x[0]?'aktif':'')+'" onclick="ucEkonomiEkrani(\''+x[0]+'\')">'+x[1]+'</button>').join("")+'</div>';
  const body=tab==="tarim"?renderFarm():tab==="kitap"?renderBooks():renderEvents();
  iskelet("Yeni Ekonomi",head+body);
}
window.ucEkonomiEkrani=open;
function farmDialog(action,sirket,meta){
 const st=farmCo().find(x=>Number(x.id)===Number(sirket));
 if(!st)return toast("Tarım şirketini seç.",true);
 if(action==="hasat")return actFarm("hasat",sirket,1,null,meta);
 if(action==="sut")return actFarm("sut",sirket,1);
 let content=note("Şirket: "+st.ad+" · Kasası: "+TL(st.kasa));
 if(action==="tarla_al")content+=field("ucQty","Alınacak tarla (30.000 ₺ / adet)",1,"number",1,10);
 if(action==="hayvan_al")content+=field("ucQty","Hayvan satın al (12.000 ₺ / adet)",1,"number",1,20);
 if(action==="kesim")content+=field("ucQty","Kesime gönderilecek hayvan (et stoğuna aktarılır)",1,"number",1,20);
 if(action==="ek")content+=select("ucUrun","Ekim ürünü",[["uc_bugday","🌾 Buğday (24 saat)"],["uc_sebze","🥬 Sebze (18 saat)"]])+
 field("ucQty","Ekim yapılacak tarla",1,"number",1,10)+note("Tohum ve işçilik masrafı şirketten kesilir. Mevsim ve kuraklık hasat miktarını etkiler.");
 dialog({tarla_al:"Tarla satın al",hayvan_al:"Hayvan satın al",kesim:"Et üretimi",ek:"Yeni ekim"}[action],
  content,"İşlemi onayla",async el=>{
   const qty=Number(val(el,"ucQty"));if(!Number.isInteger(qty)||qty<1)return toast("Geçerli miktar seç.",true),false;
   if(typeof onayla==="function" && !await onayla("Şirket harcaması",st.ad+" adına bu işlem için şirket kasandan gider oluşabilir. Onaylıyor musun?","Onayla"))return false;
   await command("uc_tarim_islem",{p_islem:action,p_sirket:Number(sirket),p_adet:qty,p_urun:action==="ek"?val(el,"ucUrun"):null,p_ekim:null});
 });
}
async function actFarm(action,sirket,qty=1,product=null,ekim=null){
 try{const r=await command("uc_tarim_islem",{p_islem:action,p_sirket:Number(sirket),p_adet:qty,p_urun:product,p_ekim:ekim});
 toast("İşlem gerçekleşti"+(r.adet?" · "+r.adet+" ürün":"")); await open("tarim");
 }catch(err){toast(err.message||String(err),true);}
}
window.ucFarmBagla=async function(id){
  try{
   if(typeof onayla==="function"&&!await onayla("Eski tarım şirketi bağlantısı",
   "Mevcut tarım şirketin üretim yapan gıda fabrikasına bağlanacak. Şirketin sahibi ve bakiyesi korunur.","Üretime bağla"))return;
   await API.rpc("eko_ticaret_islem",{p_eylem:"bagla",p_veri:{sirket:Number(id),urun:"gida"}});
   toast("Tarım şirketin gıda üretimine bağlandı.");
   await open("tarim");
  }catch(err){toast(err.message||String(err),true);}
};
window.ucFarmModal=farmDialog;window.ucFarmDo=actFarm;
function renderFarm(){
 const companies=farmCo(), plots=cache?.ekimler||[], stocks=cache?.stok||[];
 let out=card("🌾 Tarım ve hayvancılık","Buğday, sebze, süt ve et üret. Ürünlerin mevcut fabrika stokuna girer ve oyuncu marketleri bunları toptan satın alabilir.<p><b>Mevsim:</b> yazın verim yüksek, kışın düşük; şehre göre kuraklık değişir. Boş tarlada ekim yapabilir, hasadı hazır olduğunda toplayabilirsin.</p>",
 btn("Yeni tarım şirketi kur", "ekranAc(sirketYonetimEkrani)",true));
 if(!companies.length)return out+card("Henüz tarım işletmen yok","Mevcut şirket kurma ve belediye ruhsatı sisteminden Tarım / Gıda üretimi şirketi kur. Şirket otomatik gıda fabrikasına bağlandıktan sonra buradan tarla ve hayvan alabilirsin.",companyButton);
 for(const s of companies){
   if(s.bagli===false){
     out+=card("🚜 "+s.ad+" · Üretim bağlantısı gerekli",
       "Bu eski tarım şirketi gıda fabrikası sistemine henüz bağlanmamış. Mevcut sermaye ve şirket kasası korunur. Tam sahibiysen üretim bağlantısını aktif edebilirsin.",
       btn("Gıda üretimine bağla","ucFarmBagla("+s.id+")"));
     continue;
   }
   const pending=plots.filter(x=>Number(x.sirket)===Number(s.id));
   const used=pending.reduce((sum,x)=>sum+Number(x.tarla),0);
   out+=card("🚜 "+s.ad,"Şirket kasası: <b>"+TL(s.kasa)+"</b> · Tarla: <b>"+s.tarla+"</b> (boş "+Math.max(0,s.tarla-used)+") · Hayvan: <b>"+s.hayvan+"</b> · İl #"+s.il,
   btn("Tarla al","ucFarmModal('tarla_al',"+s.id+")")+
   btn("Ekim yap","ucFarmModal('ek',"+s.id+")")+
   btn("Hayvan al","ucFarmModal('hayvan_al',"+s.id+")")+
   btn("🥛 Süt sağ","ucFarmDo('sut',"+s.id+")")+
   btn("🥩 Et üret","ucFarmModal('kesim',"+s.id+")"));
   for(const x of pending){
     const ready=new Date(x.hazir).getTime()<=Date.now();
     out+=card(NAME[x.urun]||x.urun,"Ekim #"+x.id+" · "+x.tarla+" tarla · Hasat: "+DT(x.hazir)+" · Verim katsayısı: "+Number(x.verim).toFixed(2),
       ready?btn("Hasadı topla","ucFarmDo('hasat',"+s.id+",1,null,"+x.id+")"):note("⏳ Büyüme devam ediyor."));
   }
   const own=stocks.filter(x=>Number(x.sirket)===Number(s.id));
   if(own.length)out+=card("📦 "+s.ad+" · Satılabilir stok",own.map(x=>E(NAME[x.urun]||x.urun)+" · <b>"+x.adet+" adet</b> · Toptan: "+TL(x.fiyat)).join("<p>")+"</p>",
      btn("Stok fiyatını yönet","ticaretMerkezEkrani('uretim')",true));
 }
 return out;
}
async function bookDialog(mode,id){
 if(mode==="teklif"){
  const arr=pressCo();
  if(!arr.length)return toast("Henüz yayınevi bulunmuyor. Medya şirketi kurulmalı.",true);
  return dialog("📖 Kitap dosyası gönder",
   select("ucPress","Yayınevi",arr.map(x=>[x.id,pressLabel(x)]))+
   field("ucTitle","Kitap başlığı","")+
   select("ucGenre","Tür",[["Siyasi hatırat","Siyasi hatırat"],["Araştırma","Araştırma"],["Roman","Roman"],["Ekonomi","Ekonomi"],["Anı","Anı"]])+
   area("ucSummary","Kitap tanıtımı (en fazla 2000 karakter)","",3)+
   area("ucContent","Kitabın tam metni (100–50.000 karakter)","",10)+
   field("ucAuthorPrice","Kitabın satış fiyatı (100–2.000 ₺)",300,"number",100,2000)+
   note("Satış fiyatını sen belirlersin. Yayınevi baskı ücretini ödeyip kitabını onaylar; diğer oyuncular cüzdanlarından satın alabilir. Her satıştan %15 telif alırsın.")+
   note(cache?.inceleme_saat?"Yayınevinin karar için "+cache.inceleme_saat+" saati var; karar çıkmazsa dosya sana iade edilir. Aşamaları Kitaplar › Dosyalarım'dan takip edebilir, aynı kitabı aynı anda en çok 3 yayınevine sunabilirsin.":"Yayınevinin dosyanı incelemesi için 24 saati var. Bu sürede yanıt gelmezse ya da dosyan reddedilirse kitabını başka bir yayınevine taşıyabilirsin."),
   "Yayınevine gönder",async el=>{
    const price=Number(val(el,"ucAuthorPrice"));
    if(!Number.isInteger(price)||price<100||price>2000){toast("Kitap fiyatını 100 ile 2.000 ₺ arasında belirle.",true);return false;}
    await command("uc_kitap_islem",{p_islem:"teklif",p_id:Number(val(el,"ucPress")),p_veri:{baslik:val(el,"ucTitle"),tur:val(el,"ucGenre"),ozet:val(el,"ucSummary"),icerik:val(el,"ucContent"),fiyat:price}});
  });
 }
 const k=(cache?.kitaplar||[]).find(x=>Number(x.id)===Number(id));if(!k)return;
 if(mode==="oku")return modal("<h3>"+E(k.baslik)+"</h3>"+note("Yazar: "+k.yazar+" · "+k.tur)+
   '<div style="max-height:50vh;overflow:auto;white-space:pre-wrap;line-height:1.6">'+E(k.icerik)+'</div>'+btn("Kapat","modalKapat()",true));
 if(mode==="satinal")return confirmBook(id,k);
 if(mode==="reddet"){   // 26.11.2026: yazar gerekçeyi bildirim olarak alır
   return dialog("Dosyayı reddet",note(k.baslik+" · Yazar: "+k.yazar)+
     area("ucRejectWhy","Yazara gerekçe (isteğe bağlı, en çok 300 karakter)","",3)+
     note("Yazar reddi ve gerekçeni bildirim olarak alır; kitabını başka bir yayınevine gönderebilir."),
     "Reddet",async el=>{await command("uc_kitap_islem",{p_islem:"reddet",p_id:Number(id),p_veri:{gerekce:val(el,"ucRejectWhy").slice(0,300)}});});
 }
 if(mode==="kopya"){   // 26.11.2026: aynı kitap aynı anda en çok 3 yayınevine
   if(!k.yazar_benim)return toast("Bu işlemi yalnızca kitabın yazarı yapabilir.",true);
   const grp=Number(k.eser||k.id);
   const busy=(cache?.kitaplar||[]).filter(x=>x.yazar_benim&&Number(x.eser||x.id)===grp&&x.durum==="teklif").map(x=>Number(x.yayinevi));
   const others=pressCo().filter(x=>!busy.includes(Number(x.id)));
   if(!others.length)return toast("Kitabını gönderebileceğin başka yayınevi yok.",true);
   return dialog(busy.length?"📨 Başka yayınevine de gönder":"📨 Yayınevine gönder",note(k.baslik+" · Metin, tanıtım ve "+TL(k.fiyat)+" fiyatın aynen gider.")+
     select("ucNewPress","Yayınevi",others.map(x=>[x.id,pressLabel(x)]))+
     note("Yayınevinin karar için "+(cache?.inceleme_saat||72)+" saati var. Kitabın aynı anda en çok 3 yayınevinde incelenebilir; biri yayımlarsa diğer dosyalar kendiliğinden geri çekilir."),
     "Gönder",async el=>{await command("uc_kitap_islem",{p_islem:"kopya_gonder",p_id:Number(id),p_veri:{yayinevi:Number(val(el,"ucNewPress"))}});});
 }
 if(mode==="haklar"){   // 06.12.2026: baskı tükenip yayınevi 72 saatte yeni baskı yapmadıysa yazar haklarını geri alır
   if(typeof onayla==="function" && !await onayla("Haklarını geri al",E(k.baslik)+" "+E(k.yayinevi_ad)+" yayınevinden alınacak ve vitrinden kalkacak. Satış geçmişin ve satın alanların kitaplığı korunur. Sonra kitabını başka bir yayınevine gönderebilirsin.","Haklarımı geri al",true))return;
   return bookAct("haklari_geri_al",id,{});
 }
 if(mode==="gericek"){
   if(typeof onayla==="function" && !await onayla("Dosyayı geri çek",E(k.baslik)+" "+E(k.yayinevi_ad)+" yayınevinden geri çekilecek. Kitabın sende kalır; istediğin zaman başka yayınevine gönderebilirsin.","Geri çek",true))return;
   return bookAct("geri_cek",id,{});
 }
 if(mode==="yayinevi"){   // YAYINEVİ DEĞİŞTİR (25.11.2026): reddedilen dosya hemen, bekleyen dosya 24 saat sonra taşınır
   if(!k.yazar_benim)return toast("Yayınevini yalnızca kitabın yazarı değiştirebilir.",true);
   const others=pressCo().filter(x=>Number(x.id)!==Number(k.yayinevi));
   if(!others.length)return toast("Kitabını taşıyabileceğin başka yayınevi yok.",true);
   return dialog("🔁 Yayınevini değiştir",note(k.baslik+" · Şu anki yayınevi: "+k.yayinevi_ad+(k.yayinevi_sahip?" (sahibi "+k.yayinevi_sahip+")":""))+
     select("ucNewPress","Yeni yayınevi",others.map(x=>[x.id,pressLabel(x)]))+
     note("Dosyan yeni yayınevine gönderilir ve 24 saatlik inceleme süresi yeniden başlar. Belirlediğin satış fiyatı aynı kalır."),
     "Yeni yayınevine gönder",async el=>{
       await command("uc_kitap_islem",{p_islem:"yayinevi_degistir",p_id:Number(id),p_veri:{yayinevi:Number(val(el,"ucNewPress"))}});
     });
 }
 if(mode==="fiyat"){
   if(!k.yazar_benim)return toast("Kitap fiyatını yalnızca yazarı değiştirebilir.",true);
   return dialog("💰 Kitabın satış fiyatı",note(k.baslik+" · Mevcut fiyat: "+TL(k.fiyat))+
     field("ucNewPrice","Yeni satış fiyatı (100–2.000 ₺)",k.fiyat,"number",100,2000)+
     note("Satış geliri yayınevine, %15 telif yazara aktarılır. Yayımlanmış kitapların fiyatı 24 saatte bir değiştirilebilir."),
     "Fiyatı kaydet",async el=>{
       const price=Number(val(el,"ucNewPrice"));
       if(!Number.isInteger(price)||price<100||price>2000){toast("100–2.000 ₺ arasında tam sayı yaz.",true);return false;}
       await command("uc_kitap_islem",{p_islem:"fiyat",p_id:Number(id),p_veri:{fiyat:price}});
     });
 }
 const reprint=mode==="yenibaski";
 return dialog(reprint?"📚 Yeni baskı":"📚 Basım ve yayım",
  note(k.baslik+" · Yayınevi: "+k.yayinevi_ad)+
  note("Yazarın belirlediği satış fiyatı: "+TL(k.fiyat))+
  field("ucCopies","Basılacak adet (10–200)",50,"number",10,200)+
  note("Baskı maliyeti satış fiyatının %40'ıdır. Yazar her satıştan %15 telif alır. Satışlar vergiye tabidir."),
  reprint?"Yeni baskı yap":"Onayla ve yayımla",async el=>{
    const qty=Number(val(el,"ucCopies")),price=Number(k.fiyat);
    if(!Number.isInteger(qty)||qty<10||qty>200){toast("10–200 adet arasında baskı seç.",true);return false;}
    if(typeof onayla==="function" && !await onayla("Baskı masrafı",qty+" kopya için "+TL(qty*price*.4)+" şirket kasasından kesilecek.","Basımı onayla"))return false;
    await command("uc_kitap_islem",{p_islem:mode,p_id:Number(id),p_veri:{adet:qty}});
  });
}
async function confirmBook(id,k){
 if(typeof onayla==="function" && !await onayla("Kitap satın al",k.baslik+" için "+TL(k.fiyat)+" cüzdanından düşecek.","Satın al"))return;
 await bookAct("satinal",id,{});
}
async function bookAct(mode,id,data){
 try{const result=await command("uc_kitap_islem",{p_islem:mode,p_id:Number(id),p_veri:data||{}});
 toast("Kitap işlemi tamamlandı"+(result.telif?" · Yazar telifi: "+TL(result.telif):""));
 if(typeof durumYenile==="function")durumYenile().catch(()=>{});
 await open("kitap");
 }catch(err){toast(err.message||String(err),true);}
}
window.ucBookModal=bookDialog;window.ucBookDo=bookAct;
const pressLabel=x=>x.ad+(x.sahip?" · Sahibi: "+x.sahip:"")+(Number(x.bekleyen)>0?" · "+x.bekleyen+" bekleyen dosya":"");
const STATUS={teklif:"Yayınevi inceliyor",yayinda:"Yayında",reddedildi:"Yayınevi reddetti"};
const RET={ret:"Yayınevi reddetti",sure:"Süre doldu, sana iade edildi",geri_cekti:"Geri çektin",baska_yayinevi:"Başka yayınevinde yayımlandığı için geri çekildi",haklar_geri:"Haklarını geri aldın (baskı tükenmişti)"};
const statusText=k=>k.durum==="reddedildi"&&RET[k.ret_kod]?RET[k.ret_kod]:(STATUS[k.durum]||k.durum);
function stageText(k){   // 26.11.2026: gönderildi → yayınevi gördü → karar
 const p=["Gönderildi: "+DT(k.gonderim)];
 if(k.incelendi)p.push("Yayınevi gördü: "+DT(k.incelendi));
 else if(k.durum==="teklif")p.push("Yayınevi henüz açmadı");
 if(k.durum==="teklif"&&k.son_karar)p.push("Karar en geç: "+DT(k.son_karar)+" (çıkmazsa dosya sana iade edilir)");
 if(k.durum!=="teklif"&&k.karar)p.push("Karar: "+DT(k.karar));
 return p.join(" · ");
}
function waitInfo(k){   // yazarın bekleyen dosyası: ne zamandır inceleniyor, ne zaman taşınabilir
 const sent=new Date(k.gonderim||0).getTime();if(!sent)return {text:"",can:false};
 const now=typeof simdi==="function"?simdi():Date.now(),limit=sent+(Number(k.degisim_saat)||24)*3600000;
 const hours=Math.max(0,Math.floor((now-sent)/3600000));
 const since=hours<1?"1 saatten kısa süredir":hours<48?hours+" saattir":Math.floor(hours/24)+" gündür";
 return {can:now>=limit,text:"Gönderim: "+DT(k.gonderim)+" · "+since+" inceleniyor."+(now>=limit?" 24 saatlik inceleme süresi doldu; kitabını başka yayınevine taşıyabilirsin.":" Yanıt gelmezse "+DT(limit)+" sonrasında başka yayınevine taşıyabilirsin.")};
}
let bookFilter="";   // 03.12.2026 (Destek #759): yayınevi yöneticisi yüzlerce kitap arasında kaydırmasın
let bookSay=40;
window.ucKitapDevam=()=>{const i=document.getElementById("icerik"),a=i?i.scrollTop:0,y=window.scrollY;bookSay+=40;paint();const j=document.getElementById("icerik");if(j)j.scrollTop=a;window.scrollTo(0,y);};
window.ucBookFilter=f=>{bookFilter=f;bookSay=40;if(tab==="kitap"&&cache)paint();else open("kitap");};
function bookFilterBar(manages){
 const all=cache?.kitaplar||[],mine=all.filter(k=>k.yazar_benim);
 const press=all.filter(k=>manages.some(id=>Number(id)===Number(k.yayinevi))&&(k.durum==="yayinda"||k.durum==="teklif"));
 const out=press.filter(k=>k.durum==="yayinda"&&Number(k.stok)<=0).length;
 const chip=(key,label)=>'<button class="btn '+(bookFilter===key?'altin':'ikinci')+'" style="flex:1 1 120px;min-width:0;min-height:44px" onclick="ucBookFilter(\''+key+'\')">'+E(label)+'</button>';
 return '<div style="display:flex;flex-wrap:wrap;gap:8px;margin:0 0 10px">'+
  (manages.length?chip("yayinevim","🏢 Yayınevim ("+press.length+")")+chip("stok","📦 Stoğu biten ("+out+")"):"")+
  chip("benim","✍️ Kitaplarım ("+mine.length+")")+chip("hepsi","📚 Tümü ("+all.length+")")+'</div>'+
  (manages.length&&typeof window.soKitapYayinevimAc==="function"?btn("📦 Stok yönetimi: Kitaplar › Yayınevim","soKitapYayinevimAc('bitti')",true):"");
}
function renderBooks(){
 const managesF=cache?.benim_yayinevleri||[];
 if(!bookFilter||(!managesF.length&&(bookFilter==="yayinevim"||bookFilter==="stok")))bookFilter=managesF.length?"yayinevim":"hepsi";
 let out=card("📚 Kitap yaz, yayımla, telif kazan","Kitabına satış fiyatını <b>yazar olarak sen belirlersin</b>. Yayınevi yöneticisi onaylar ve baskı giderini karşılar. Yayımlanan kitabı diğer oyuncular oyun parasıyla satın alır; kitap, satın alanın kitaplığında kalır. Ayrıca sanal okur satışı yapılır. Yazar her satıştan <b>%15 telif</b> alır.",
 btn("✍️ Kitap yaz ve gönder","ucBookModal('teklif',0)")+
 btn("🏢 Medya şirketi kur","ekranAc(sirketYonetimEkrani)",true));
 const manages=cache?.benim_yayinevleri||[];
 out+=bookFilterBar(manages);
 const isPress=k=>manages.some(id=>Number(id)===Number(k.yayinevi));
 let shown=(cache?.kitaplar||[]).filter(k=>bookFilter==="benim"?k.yazar_benim:
   bookFilter==="yayinevim"?isPress(k)&&(k.durum==="yayinda"||k.durum==="teklif"):
   bookFilter==="stok"?isPress(k)&&k.durum==="yayinda"&&Number(k.stok)<=0:true);
 if(bookFilter==="yayinevim")shown=shown.slice().sort((a,b)=>(a.durum==="teklif"?-1:0)-(b.durum==="teklif"?-1:0)||(Number(a.stok)||0)-(Number(b.stok)||0));
 if(!shown.length&&(cache?.kitaplar||[]).length)out+=card("Bu listede kitap yok",bookFilter==="stok"?"Stoğu biten kitabın yok.":bookFilter==="benim"?"Henüz kitap yazmadın.":"Yayınevinde bekleyen ya da yayımlanmış kitap yok.");
 // 01.01.2027: 1.800 kitap birden çizilince telefon donuyordu; 40'ar 40'ar gösterilir
 for(const k of shown.slice(0,bookSay)){
   const own=manages.some(id=>Number(id)===Number(k.yayinevi));
   const wait=k.yazar_benim&&k.durum==="teklif"?waitInfo(k):null;
   const detail="Yazar: "+E(k.yazar)+" · Yayınevi: "+E(k.yayinevi_ad)+(k.yayinevi_sahip?" (sahibi "+E(k.yayinevi_sahip)+")":"")+"<p>"+E(k.ozet)+"</p>"+
   "Durum: <b>"+E(statusText(k))+"</b> · Stok: "+k.stok+" · Satılan: "+k.satilan+
   (k.durum==="yayinda"?" · Fiyat: "+TL(k.fiyat):k.yazar_benim?" · Belirlediğin fiyat: "+TL(k.fiyat):"");
   let acts="";
   if(k.durum==="yayinda")acts+=(k.icerik?btn("📖 Oku","ucBookModal('oku',"+k.id+")",true):"")+
      (!k.aldim&&!k.yazar_benim&&k.stok>0?btn("📕 "+TL(k.fiyat)+" · Satın al","ucBookModal('satinal',"+k.id+")"):"")+
      (k.aldim?note("✅ Kitaplığında · İstediğin zaman okuyabilirsin."):(!k.yazar_benim&&k.stok<=0?note("Stok tükendi; yayınevi yeni baskı yaptığında satın alabilirsin."):"")); 
   if(window.ONP&&(k.yazar_benim||own)&&k.durum==="yayinda")acts+=btn("Kitabı kimler almış?","ONP.kitap("+k.id+")",true);
   if(k.yazar_benim && (k.durum==="teklif"||k.durum==="yayinda"))acts+=btn("💰 Fiyatı belirle / değiştir","ucBookModal('fiyat',"+k.id+")",true);
   if(k.yazar_benim&&k.durum==="yayinda"&&k.geri_alma){   // 06.12.2026: baskı tükenince haklarını geri alma
     if(k.geri_alma.uygun)acts+=note("📕 "+k.geri_alma.neden)+btn("📕 Haklarını geri al","ucBookModal('haklar',"+k.id+")");
     else if(k.geri_alma.zaman)acts+=note("⏳ "+k.geri_alma.neden);
   }
   const yeni=!!cache?.inceleme_saat;   // 26.11.2026 sunucusu: aşamalar, geri çekme, aynı anda 3 yayınevi
   if(k.yazar_benim&&yeni){
     const grp=Number(k.eser||k.id),grpRows=(cache?.kitaplar||[]).filter(x=>x.yazar_benim&&Number(x.eser||x.id)===grp);
     const newest=grpRows.reduce((m,x)=>Number(x.id)>Number(m.id)?x:m,k);
     if(k.durum!=="yayinda")acts+=note("🧭 "+stageText(k));
     if(k.ret_gerekce)acts+=note("Yayınevinin gerekçesi: "+k.ret_gerekce);
     if(k.durum!=="yayinda")acts+=btn("📖 Kitabımı oku","ucBookModal('oku',"+k.id+")",true);
     if(k.durum==="teklif")acts+=btn("↩️ Geri çek","ucBookModal('gericek',"+k.id+")",true);
     if(Number(newest.id)===Number(k.id)&&!k.eser_yayinda&&Number(k.kopya_bekleyen||0)<3)
       acts+=btn(Number(k.kopya_bekleyen||0)>0?"📨 Başka yayınevine de gönder":"📨 Başka yayınevine gönder","ucBookModal('kopya',"+k.id+")");
   }else{
   if(wait&&wait.text)acts+=note("⏳ "+wait.text);
   if(k.yazar_benim&&k.durum==="reddedildi")acts+=note("Dosyan reddedildi. Kitabını yeniden yazmadan başka bir yayınevine gönderebilirsin.");
   if(k.yazar_benim&&(k.durum==="reddedildi"||(wait&&wait.can)))acts+=btn("🔁 Yayınevini değiştir","ucBookModal('yayinevi',"+k.id+")");
   }
   if(own&&k.durum==="teklif")acts+=(k.son_karar?note("⏳ Karar için son: "+DT(k.son_karar)+" — süresinde karar vermezsen dosya yazara iade edilir."):"")+btn("Yayımla","ucBookModal('yayinla',"+k.id+")")+btn("Reddet","ucBookModal('reddet',"+k.id+")",true)+btn("Metni incele","ucBookModal('oku',"+k.id+")",true);
   if(own&&k.durum==="yayinda")acts+=btn("Yeni baskı","ucBookModal('yenibaski',"+k.id+")");
   out+=card(k.baslik,detail,acts);
 }
 if(shown.length>bookSay)out+=btn("Daha fazla göster ("+(shown.length-bookSay)+" kitap daha)","ucKitapDevam()",true);
 if(!(cache?.kitaplar||[]).length)out+=card("Henüz kitap yok","İlk eserini yayınevine gönderebilirsin.");
 return out;
}
function ucTahminBagla(m){
 const kutu=m.querySelector("#ucTahmin"); if(!kutu)return;
 let zam=null,sira=0;
 const hesapla=async()=>{
  const my=++sira;
  const cap=Number(val(m,"ucCapacity")),bilet=Number(val(m,"ucTicket")),dt=new Date(val(m,"ucDate"));
  if(!(cap>=30&&cap<=500&&bilet>=50&&bilet<=3000)){kutu.innerHTML=note("Kapasite 30–500, bilet 50–3000 ₺ olmalı.");return;}
  kutu.innerHTML='<p class="alt">Tahmin hesaplanıyor…</p>';
  try{
   const r=await command("uc_etkinlik_tahmin",{p_sirket:Number(val(m,"ucCompany")),p_tur:val(m,"ucType"),p_il:Number(val(m,"ucCity")),
     p_kapasite:cap,p_bilet:bilet,p_zaman:Number.isFinite(dt.getTime())?dt.toISOString():null});
   if(my!==sira)return;
   const renk=x=>Number(x)>=0?"#3ecf8e":"#ff6b6b";
   kutu.innerHTML='<b>📊 Tahmini sanal katılım: '+Number(r.dusuk)+'–'+Number(r.yuksek)+' kişi</b> (salon '+cap+')<br>'+
     'Tahmini net sonuç: <b style="color:'+renk(r.net_dusuk)+'">'+TL(r.net_dusuk)+'</b> ile <b style="color:'+renk(r.net_yuksek)+'">'+TL(r.net_yuksek)+'</b> arası<br>'+
     (r.onerilen_bilet?('💡 Bu il ve tarih için en kârlı bilet fiyatı yaklaşık <b>'+TL(r.onerilen_bilet)+'</b> (tahmini net '+TL(r.onerilen_net)+')<br><button class="btn ikinci" type="button" id="ucTahminUygula">Bu fiyatı kullan</button><br>')
       :'⚠️ Bu il ve tarihte talep zayıf; fiyat ne olursa olsun en iyi ihtimalle başa baş kapanır.<br>')+
     '<span class="kucuk">Aynı ilde ±24 saatte '+Number(r.rakip_etkinlik)+' etkinlik · şirketinin haftalık etkinliği '+Number(r.haftalik_etkinlik)+'. '+E(r.not||"")+'</span>';
   const u=kutu.querySelector("#ucTahminUygula");
   if(u)u.onclick=()=>{m.querySelector("#ucTicket").value=r.onerilen_bilet;hesapla();};
  }catch(err){if(my===sira)kutu.innerHTML=note("Tahmin şu an alınamadı.");}
 };
 const tetik=()=>{clearTimeout(zam);zam=setTimeout(hesapla,450);};
 ["ucCompany","ucType","ucCity","ucDate","ucCapacity","ucTicket"].forEach(id=>{const x=m.querySelector("#"+id);if(x){x.addEventListener("input",tetik);x.addEventListener("change",tetik);}});
 hesapla();
}
function eventDialog(mode,id){
 if(mode==="kur"){
  const companies=eventCo().filter(s=>["medya","ajans"].includes(s.sektor));
  if(!companies.length)return toast("Önce bir medya veya ajans şirketi kur.",true);
  const when=new Date(Date.now()+48*3600000).toISOString().slice(0,16);
  const m=dialog("🎟️ Yeni organizasyon",select("ucCompany","Organizatör şirket",companies.map(x=>[x.id,x.ad+" · "+TL(x.kasa)]))+
   field("ucName","Etkinlik adı","")+
   select("ucType","Etkinlik tipi",[["konferans","Konferans"],["forum","Ekonomik forum"],["konser","Konser"],["fuar","Fuar"]])+
   select("ucCity","Etkinlik ili",(cache?.iller||[]).map(x=>[x.id,x.ad]))+
   field("ucDate","Etkinlik tarihi (12 saat–7 gün içinde)",when,"datetime-local")+
   field("ucCapacity","Salon kapasitesi (30–500)",100,"number",30,500)+
   field("ucTicket","Bilet fiyatı (50–3000 ₺)",400,"number",50,3000)+
   '<div id="ucTahmin" class="kart" style="padding:12px;margin:8px 0"></div>'+
   note("Salon kirası = 5.000 ₺ + kapasite × 80 ₺ (peşin). Etkinlik bitince türe göre %5–9 personel/hizmet gideri, %3 biletleme komisyonu ve oyundaki KDV/kâr vergileri ayrı hesaplanır. Net sonuçta tüm kalemler gösterilir."),
   "Organizasyonu oluştur",async el=>{
    const cap=Number(val(el,"ucCapacity")),ticket=Number(val(el,"ucTicket"));
    if(typeof onayla==="function" && !await onayla("Salon ve organizasyon kirası",TL(5000+cap*80)+" şirket kasasından peşin kesilecek.","Etkinlik kur"))return false;
    const dt=new Date(val(el,"ucDate"));
    if(!Number.isFinite(dt.getTime()))return toast("Geçerli tarih seç.",true),false;
    await command("uc_etkinlik_islem",{p_islem:"kur",p_id:Number(val(el,"ucCompany")),
      p_veri:{baslik:val(el,"ucName"),tur:val(el,"ucType"),il:Number(val(el,"ucCity")),
        zaman:dt.toISOString(),kapasite:cap,bilet:ticket}});
   });
  ucTahminBagla(m);return m;
 }
 const evt=(cache?.etkinlikler||[]).find(x=>Number(x.id)===Number(id));if(!evt)return;
 if(mode==="bilet_al")return eventAct("bilet_al",id,{});
 if(mode==="sponsor"){
   const companies=eventCo().filter(s=>Number(s.id)!==Number(evt.sirket));
   if(!companies.length)return toast("Sponsor olmak için başka bir şirket yönetmelisin.",true);
   return dialog("🤝 Etkinliğe sponsor ol",note(evt.baslik+" · Organizatör: "+evt.sirket_ad)+
     select("ucCompany","Sponsor şirket",companies.map(x=>[x.id,x.ad+" · "+TL(x.kasa)]))+
     field("ucAmount","Sponsor katkısı (1000–100.000 ₺)",5000,"number",1000,100000)+
     note("Tutar sponsor şirketten organizatör şirkete geçer; aynı şirket aynı etkinliğe yalnız bir kez sponsor olabilir."),
     "Sponsorluğu öde",async el=>{
      const amount=Number(val(el,"ucAmount"));
      if(typeof onayla==="function"&&!await onayla("Sponsorluk ödemesi",TL(amount)+" sponsor şirketin kasasından organizatöre gönderilecek.","Öde"))return false;
      await command("uc_etkinlik_islem",{p_islem:"sponsor",p_id:Number(id),
        p_veri:{sirket:Number(val(el,"ucCompany")),tutar:amount}});
     });
 }
}
async function eventAct(mode,id,data){
 try{
  const evt=(cache?.etkinlikler||[]).find(x=>Number(x.id)===Number(id));
  if(mode==="bilet_al"&&typeof onayla==="function" && !await onayla("Bilet satın al",evt.baslik+" etkinliğine "+TL(evt.bilet)+" ödeyerek katıl.","Bilet al"))return;
  await command("uc_etkinlik_islem",{p_islem:mode,p_id:Number(id),p_veri:data||{}});
  toast("Etkinlik işlemi tamamlandı.");if(typeof durumYenile==="function")durumYenile().catch(()=>{});
  await open("etkinlik");
 }catch(err){toast(err.message||String(err),true);}
}
window.ucEventModal=eventDialog;window.ucEventDo=eventAct;
function ucEtkinlikMaliyetDokumu(ev){
 const gelir=Number(ev.ciro||0)+Number(ev.sponsor||0);
 const salon=Number(ev.mekan||0);
 const personel=Number(ev.personel||0);
 const biletleme=Number(ev.biletleme||0);
 const kdv=Number(ev.kdv||0);
 const karVergisi=Number(ev.kar_vergisi||0);
 const gider=salon+personel+biletleme+kdv+karVergisi;
 const kazanc=Number(ev.kar||0);
 return '<div class="uc-etkinlik-hesap" style="margin-top:9px">'
   +'<p class="kucuk" style="margin:6px 0">Salon dışında personel, biletleme, KDV ve kâr vergisi de düşülür. <b>Toplam gider ve vergi: '+TL(gider)+'</b>.</p>'
   +'<details style="background:var(--bg);border:1px solid var(--line2);border-radius:10px;padding:10px">'
   +'<summary style="cursor:pointer;font-weight:700">Gelir-gider dökümünü göster</summary>'
   +'<div class="kucuk" style="margin-top:10px;line-height:1.9">'
   +'🎟️ Bilet geliri: <b>+'+TL(ev.ciro)+'</b><br>'
   +'🤝 Sponsorluk: <b>+'+TL(ev.sponsor)+'</b><br>'
   +'🏛️ Salon kirası: <b>−'+TL(salon)+'</b><br>'
   +'👥 Personel ve hizmet: <b>−'+TL(personel)+'</b><br>'
   +'💳 Biletleme/ödeme komisyonu: <b>−'+TL(biletleme)+'</b><br>'
   +'🧾 Satış KDV’si: <b>−'+TL(kdv)+'</b><br>'
   +'🏦 Kâr vergisi: <b>−'+TL(karVergisi)+'</b><br>'
   +'<b>Gelir toplamı: '+TL(gelir)+'</b><br>'
   +'<b>Toplam gider: '+TL(gider)+'</b><br>'
   +'<b>Net sonuç: '+TL(kazanc)+'</b>'
   +(Math.abs(gelir-gider-kazanc)>1?'<p>Not: Önceki dönem kayıtlarında özel mahsup veya yuvarlama farkı olabilir.</p>':'')
   +'</div></details></div>';
}
function renderEvents(){
 let out=card("🎟️ Konferans, konser ve fuarlar","Oyuncular kendi medya veya ajans şirketleriyle etkinlik düzenleyebilir. Mekân kirasını öder, bilet fiyatını ve salon kapasitesini seçer; gerçek oyuncular ile sınırlı sayıdaki sanal ziyaretçiler bilet alır. Bitişte vergiler ve personel gideri düşülür.",
  btn("➕ Organizasyon düzenle","ucEventModal('kur',0)")+
  btn("🏢 Şirketlerim","ekranAc(sirketYonetimEkrani)",true));
 const list=[...(cache?.etkinlikler||[])].sort((a,b)=>new Date(b.zaman)-new Date(a.zaman));
 for(const ev of list){
  const city=(cache?.iller||[]).find(x=>Number(x.id)===Number(ev.il));
  const openSale=ev.durum==="planlandi" && new Date(ev.zaman)>new Date() && ev.satilan<ev.kapasite;
  out+=card("🎤 "+ev.baslik,E(ev.tur)+" · "+E(city?.ad||"İl "+ev.il)+" · "+DT(ev.zaman)+
   "<p>Organizatör: "+E(ev.sirket_ad)+"</p>"+
   "<b>"+TL(ev.bilet)+"</b> / bilet · "+ev.satilan+"/"+ev.kapasite+" satıldı"+
   "<p>Sponsor: "+TL(ev.sponsor)+" · Bilet cirosu: "+TL(ev.ciro)+" · Salon gideri: "+TL(ev.mekan)+"</p>"+
   (ev.durum==="bitti"?"<b>Net sonuç: "+TL(ev.kar)+"</b>"+ucEtkinlikMaliyetDokumu(ev):"⏳ Etkinlik günü sanal katılım da hesaplanacak."),
   (openSale&&!ev.biletim?btn("🎟️ Bilet al","ucEventDo('bilet_al',"+ev.id+")"):"")+
   (ev.biletim?note("✅ Biletin var"):"")+
   (ev.durum==="planlandi"?btn("Sponsor ol","ucEventModal('sponsor',"+ev.id+")",true):""));
 }
 if(!list.length)out+=card("Henüz organizasyon yok","İlk konferansı, konseri veya fuarı sen düzenleyebilirsin.");
 return out;
}
})();