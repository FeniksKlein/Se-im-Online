/* ADLİYE: Yüksek Yargıç, parti sözcüsü, açık yargılama ve Cumhurbaşkanlığı affı */
async function adliyeEkrani(){
  yukleniyor("Adliye");
  try{iskelet("Adliye",await adliyeHtml());}
  catch(err){iskelet("Adliye",'<div class="bos">'+e(hataCevir(err.message))+'</div>');}
}
const ADL_TURLER={hakaret:"Hakaret",iftira:"İftira",rusvet:"Rüşvet",yolsuzluk:"Yolsuzluk",usulsuzluk:"Usulsüz işlem",dolandiricilik:"Dolandırıcılık",diger:"Diğer"};
const ADL_CEZALAR={beraat:"Beraat",uyari:"Uyarı",sustur_1s:"1 saat sohbetten susturma",sustur_1g:"1 gün sohbetten susturma",sustur_1h:"1 hafta sohbetten susturma",para_10b:"10.000 ₺ para cezası",para_50b:"50.000 ₺ para cezası",para_tutar:"Tutarı belirlenen para cezası",aday_yasagi:"30 gün adaylık yasağı",vekillik_dusur:"Milletvekilliğinin düşürülmesi",parti_para:"Partiye 25.000 ₺ hazine yardımı kesintisi",musadere:"Yolsuzluk parası Hazine'ye devredilsin",dusme:"Dava düştü (süre doldu)",tazminat:"Tazminata hükmedildi"};
/* 15.12.2026: davanın sonucu açıkça — tazminatta talepten az verilse de davacı KAZANIR (kısmen kabul). */
function adlSonucSatir(d){
 if(!d||d.durum!=="karar"||d.karar==="dusme")return "";
 const kazanan=d.karar==="beraat"?"Davalı kazandı":"Davacı kazandı";
 let ek="";
 if(d.karar==="tazminat"){
  const talep=Number(d.tazminat_talep||0),hk=Number(d.tazminat_tutar||0);
  if(talep>0&&hk>0&&hk<talep)ek=" · kısmen kabul: "+tlYaz(talep)+" talepten "+tlYaz(hk)+" (%"+Math.round(hk*100/talep)+")";
  else if(hk>0)ek=" · talebin tamamı kabul: "+tlYaz(hk);
 }else if(d.karar==="beraat")ek=" · dava reddedildi";
 return '<p style="margin:6px 0 0"><span class="rozet '+(d.karar==="beraat"?"":"yesil")+'">'+e(kazanan)+'</span>'+(ek?' <span class="kucuk">'+e(ek)+'</span>':'')+'</p>';
}
const ADL_PARTI_CEZA=["beraat","uyari","parti_para"];

const ADL_SUCLAR={
 hakaret:"Doğrudan kişiyi aşağılayan veya küçük düşüren sözler. Siyasi eleştiri ve görüş ayrılığı tek başına suç değildir.",
 iftira:"Bir oyuncuya veya partiye bilerek gerçek dışı ağır bir eylem isnat etmek. İddiayı doğrulayan kanıt aranır.",
 rusvet:"Makam, oy, ihale veya kamu yetkisi karşılığında oyun içi maddi menfaat teklif etmek, almak veya vermek.",
 yolsuzluk:"Kamu ya da kurum kaynaklarını yetkisiz kişisel çıkar için kullanmak, zimmete geçirmek veya kayırmacılık yapmak.",
 usulsuzluk:"Makamın görev sınırlarını, seçim ve ihale kurallarını veya oyun içi resmî işlem kurallarını ihlal etmek.",
 dolandiricilik:"Yanlış beyanla başka oyuncunun oyun parasını, mülkünü, hissesini veya hakkını hileyle elde etmek.",
 diger:"Oyun kurallarıyla çelişen başka somut eylemler. Hangi kuralın ihlal edildiği dilekçede açıklanmalıdır."
};
function adlSozcuGorevleri(){
 return '<p class="alt"><b>Parti sözcüsü ne yapar?</b> Yalnız genel başkan tarafından kendi parti üyeleri arasından atanır veya görevden alınır. Parti adına açılan veya partiye karşı açılan davalarda partiyi temsil edip savunma ve beyan sunar. Bir parti üyesinin kişisel davasında ise ancak o üyenin dosyaya özel izniyle savunma yapabilir. Sözcü yargıç değildir, ceza veremez ve hiçbir üyeyi izinsiz temsil edemez.</p>';
}
function adlBilgiHtml(){
 const suclar=Object.entries(ADL_SUCLAR).map(([kod,metin])=>'<div class="liste-satir"><div class="orta"><b>'+e(ADL_TURLER[kod])+'</b><div class="kucuk">'+e(metin)+'</div></div></div>').join('');
 return '<div class="kart"><details><summary style="cursor:pointer;font-weight:700">Adliye ne işe yarar? (Aç)</summary>'
  +'<p class="alt">Adliye, Seçim Simülasyonu Online oyuncuları arasındaki <b>oyun içi</b> anlaşmazlıkların delilli dava ve açık duruşmayla incelendiği bir sistemdir. Gerçek hayattaki mahkeme veya ceza hukuku yerine geçmez.</p>'
  +'<div class="kv"><span class="k">Dava açma</span><span class="v">Oyuncu veya yetkili parti temsilcisi iddiayı ve delilleri bildirir.</span></div>'
  +'<div class="kv"><span class="k">Savunma</span><span class="v">Davalı yanıt verebilir; parti sözcüsü yalnız yetkisi varsa temsil edebilir.</span></div>'
  +'<div class="kv"><span class="k">Yargılama</span><span class="v">3 üyeli Yüksek Mahkeme delilleri inceler; karar oy çokluğuyla (2 oy) verilir. Mahkemenin savunma süresinden sonra 72 saati vardır, yoksa dava düşer.</span></div>'
  +'<div class="kv"><span class="k">İstinaf</span><span class="v">Kaybeden taraf 24 saat içinde bir kez itiraz eder; dosyayı 3 üyeli İstinaf Dairesi inceler, kararı onaylar ya da bozar. Üyelerin kimliği gizlidir. Ağır cezalar karar kesinleşince uygulanır.</span></div>'
  +'<div class="kv"><span class="k">Harç</span><span class="v">Dava açan harcı peşin öder. Kazanırsa geri alır ve harcı davalı öder; kaybederse harç hazineye kalır.</span></div>'
  +'<div class="kv"><span class="k">Bağımsızlık</span><span class="v">Yargıçlar partisizdir; görev süresince partiye giremez, aday olamaz. 1. üye CB, 2. Baro, 3. TBMM kaynaklıdır.</span></div>'
  +'<div class="kv"><span class="k">Af</span><span class="v">Cumhurbaşkanı bireysel veya genel af ilan edebilir. Gerekçeler kamuya açıktır.</span></div>'
  +'<p class="alt"><b>Unutmayın:</b> Fikir ayrılığı, muhalefet etmek ve kanıtlanmamış suçlamalar otomatik olarak suç değildir.</p>'
  +'<details style="margin-top:12px"><summary style="cursor:pointer;font-weight:700">Hangi davranışlar suç sayılır? (Aç)</summary>'
  +'<p class="alt">Aşağıdaki tanımlar yalnız oyun içindeki davranışlara uygulanır. Mesaj, işlem kaydı, belge ve savunmalar değerlendirilmelidir.</p>'+suclar+'</details>'
  +'<details style="margin-top:12px"><summary style="cursor:pointer;font-weight:700">Olası cezalar (Aç)</summary>'
  +'<p class="alt">Olası kararlar: beraat, uyarı, 1 saat / 1 gün / 1 hafta sohbetten susturma, 10.000 ya da 50.000 ₺ para cezası, 30 gün adaylık yasağı veya aktif milletvekilliğinin düşürülmesi. Bir siyasi partiye beraat, uyarı veya 25.000 ₺ hazine yardımı kesintisi verilebilir. Suçla ceza arasında otomatik ve değişmez bir eşleşme yoktur.</p>'
  +'<p class="alt">Cezayı delil ve savunmaları değerlendiren yargıçlar belirler ve uygular.</p></details></details></div>';
}

let ADL={};
function adlTarih(t){return t?tarihSaat(t):"—";}
function adlEtiket(d,ek){if(d.durum!=="karar")return "Yargılama sürüyor";if(d.af_at)return "Af çıkarıldı";if(d.karar==="dusme")return "Düştü";if(ek&&ek.istinaf&&ek.istinaf.durum==="acik")return "İstinafta";if(ek&&ek.kesin===false)return "İstinaf süresi";return "Kesinleşti";}
function adlFormBaslik(m,baslik){m.querySelector(".modal").insertAdjacentHTML("afterbegin",'<h3 style="font-size:20px;margin:0 0 12px">'+e(baslik)+'</h3>');}
function adlAlan(ad,id,tur="text",placeholder=""){return '<div class="alan"><label>'+e(ad)+'</label>'+ (tur==="textarea"?'<textarea id="'+id+'" rows="4" placeholder="'+e(placeholder)+'"></textarea>':'<input id="'+id+'" type="'+tur+'" placeholder="'+e(placeholder)+'">')+'</div>';}
async function adlIslem(fn,success,geri,modalKapatilsin=true){
 try{await fn();if(modalKapatilsin)modalKapat();toast(success);if(geri)await adliyeDosya(geri);else{if(D.sekme==="adliye")await adliyeEkrani();else{D.devletSekme="adliye";await devletEkrani();}}}
 catch(err){toast(hataCevir(err.message),true);}
}

function adlSozcuListesiHtml(){
 const partiler=ADL.partiler||[];
 const gorevdekiler=partiler.filter(p=>!!p.sozcu).sort((a,b)=>a.ad.localeCompare(b.ad,"tr"));
 const boslar=partiler.filter(p=>!p.sozcu);
 const satir=pa=>{
  const dosyalar=(ADL.davalar||[]).filter(d=>d.durum==="acik"&&(d.davali_parti===pa.ad||d.davaci_parti===pa.ad));
  return '<div class="liste-satir"><div class="orta"><b>'+e(pa.ad)+'</b>'
   +'<div class="kucuk"><b>Görevdeki parti sözcüsü: '+e(pa.sozcu)+'</b></div>'
   +'<div class="kucuk">Genel başkan: '+e(pa.gb||"—")+'</div>'
   +(dosyalar.length?'<div class="kucuk">Aktif parti davası: '+dosyalar.length+'</div>':'')
   +'</div><div style="display:flex;flex-direction:column;gap:6px">'
   +(dosyalar.length&&(pa.sozcu_muyum||pa.gb_miyim)?'<button class="btn altin" style="width:auto" onclick="ekranAc(()=>adliyeDosya('+dosyalar[0].id+'))">Davaya git</button>':'')
   +'<button class="btn ikinci" style="width:auto" onclick="ekranAc(()=>partiDetay('+pa.id+'))">Parti sayfası</button></div></div>';
 };
 return '<div class="kart"><h3>Parti Sözcüleri ('+gorevdekiler.length+')</h3>'+adlSozcuGorevleri()
  +'<p class="alt">Aşağıda yalnızca görevdeki sözcüler öncelikli gösterilir. Parti davasında sözcüler savunma ve beyan verebilir; üyelerin kişisel davası için üyeden dosyaya özel temsil izni gerekir.</p>'
  +(gorevdekiler.length?gorevdekiler.map(satir).join(""):'<p class="alt">Henüz parti sözcüsü atanmamış.</p>')
  +(boslar.length?'<details style="margin-top:12px"><summary style="cursor:pointer;font-weight:700">Sözcüsü bulunmayan partiler ('+boslar.length+')</summary>'
    +boslar.map(pa=>'<div class="liste-satir"><div class="orta"><b>'+e(pa.kisa||pa.ad)+'</b><div class="kucuk">Sözcü atanmadı · Genel başkan: '+e(pa.gb||"—")+'</div></div>'
      +'<button class="btn ikinci" style="width:auto" onclick="ekranAc(()=>partiDetay('+pa.id+'))">Parti sayfası</button></div>').join("")
    +'</details>':'')+'</div>';
}

function adlSiyasiHtml(){
 const a=ADL.siyasi||{oneriler:[],secimler:[],itirazlar:[]};
 const secimler=a.secimler||[],oneriler=a.oneriler||[],itirazlar=a.itirazlar||[];
 const adayHak=ADL.partiler.filter(p=>p.gb_miyim);
 const itirazHak=ADL.partiler.filter(p=>p.gb_miyim||p.sozcu_muyum);
 const yskHakem=!!(ADL.mahkeme&&ADL.mahkeme.uyeler&&ADL.mahkeme.uyeler.some(u=>u.sira===2&&u.benim));
 return '<div class="kart"><h3>Yüksek Yargıç aday önerileri</h3>'
  +'<p class="alt">Yargıç istifa ettiğinde, görevden alındığında veya yeni yargıç atandığında öneri dönemi yenilenir. Partilerin genel başkanları bir sonraki yargıç için istedikleri oyuncuyu kamuya açık olarak önerebilir. Öneriler bağlayıcı değildir. <b>Son atama ve görevden alma yetkisi Cumhurbaşkanındadır.</b></p>'
  +'<div class="kv"><span class="k">Aday önerisi dönemi</span><span class="v">'+e(a.oneri_donemi||1)+'</span></div>'
  +oneriler.map(o=>'<div class="liste-satir"><div class="orta"><b>'+e(o.parti)+'</b><div class="kucuk">Yargıç adayımız: '+e(o.aday)+'</div>'+(o.aciklama?'<p class="alt">'+e(o.aciklama)+'</p>':'')+'</div></div>').join('')
  +(!oneriler.length?'<p class="alt">Bu dönem için henüz parti önerisi yok.</p>':'')
  +adayHak.map(p=>'<button class="btn ikinci" onclick="adlYargicOnerModal('+p.id+')">'+e(p.kisa||p.ad)+' adına aday öner / değiştir</button>').join('')
  +'</div>'
  +'<div class="kart"><h3>Seçim sonuçlarına itiraz</h3>'
  +'<p class="alt">Seçim sonuçları açıklandıktan sonra <b>48 saat içinde</b> siyasi partinin genel başkanı veya parti sözcüsü, gerekçe ve delil göstererek başvurabilir. Her parti aynı seçime bir defa itiraz edebilir. İtirazlar herkese açık; nihai kararı parti üyesi olmayan, Baro kaynaklı bağımsız YSK hakemi verir.</p>'
  +'<p class="alt">Karara göre kayıtlı oylar yeniden sayılır, sonuç güncellenir veya hedefli tekrar seçim açılır. Geçerli görevler ani biçimde silinmez.</p>'
  +secimler.map(se=>'<div class="liste-satir"><div class="orta"><b>Seçim #'+se.id+' · '+e(se.tur)+' · '+e(se.donem)+'</b><div class="kucuk">İtiraz sonu: '+adlTarih(se.itiraz_son)+'</div></div>'
   +(itirazHak.length?'<button class="btn ikinci" style="width:auto" onclick="adlSecimItirazModal('+se.id+')">İtiraz et</button>':'')+'</div>').join('')
  +(!secimler.length?'<p class="alt">Şu anda 48 saatlik itiraz süresi açık olan bir seçim yok.</p>':'')
  +'<h3>İtiraz dosyaları</h3>'
  +itirazlar.map(i=>'<div class="liste-satir"><div class="orta"><b>İtiraz #'+i.id+' · '+e(i.parti)+'</b><div class="kucuk">Seçim #'+i.secim_id+' · '+e(i.secim_tur)+' · '+e(i.secim_donem)+' · '+e(i.durum==='bekliyor'?'İnceleniyor':i.durum==='kabul'?'İtiraz kabul edildi':'İtiraz reddedildi')+'</div><p class="alt">'+e(i.gerekce)+'</p>'
    +(i.deliller?'<p class="kucuk">Deliller: '+e(i.deliller)+'</p>':'')
    +(i.karar_gerekce?'<p class="kucuk">YSK hakemi kararı: '+e(i.karar_gerekce)+'</p>':'')
    +'</div>'+(yskHakem&&i.durum==='bekliyor'?'<button class="btn ikinci" style="width:auto" onclick="adlSecimItirazKararModal('+i.id+')">Karar ver</button>':'')+'</div>').join('')
  +(!itirazlar.length?'<p class="alt">Henüz sonuç itirazı yapılmadı.</p>':'')
  +'</div>';
}
function adlYargicOnerModal(parti){
 const p=(ADL.partiler||[]).find(x=>x.id===parti);
 const m=modal('<p class="alt">Partinizin yeni Yüksek Yargıç adayı kim olsun? Önerinizi bütün oyuncular görebilir. Cumhurbaşkanı bu öneriyle bağlı değildir. Aynı dönem içindeki önerinizi değiştirebilirsiniz.</p>'
 +adlAlan('Yargıç adayı kullanıcı adı','adlOnerAday','text','Aday oyuncunun kullanıcı adı')
 +adlAlan('Kamuya açık gerekçe (isteğe bağlı)','adlOnerGerekce','textarea')
 +'<button class="btn altin" id="adlOnerGonder">Aday önerisini yayımla</button>');
 adlFormBaslik(m,'Partinin Yüksek Yargıç adayı'+(p?' · '+p.ad:''));
 m.querySelector('#adlOnerGonder').onclick=async()=>{
  const kad=m.querySelector('#adlOnerAday').value,acik=m.querySelector('#adlOnerGerekce').value;
  try{
   await API.rpc('adliye_yargic_oner',{p_parti:parti,p_kad:kad,p_aciklama:acik});
   modalKapat();toast('Partinizin yargıç adayı kamuya duyuruldu.');
   if(D.sekme==='adliye')await adliyeEkrani();else await partiDetay(parti);
  }catch(err){toast(hataCevir(err.message),true);}
 };
}
function adlSecimItirazModal(secim){
 const a=ADL.siyasi||{secimler:[]};
 const se=(a.secimler||[]).find(x=>x.id===secim);
 const partiler=ADL.partiler.filter(p=>p.gb_miyim||p.sozcu_muyum);
 if(!se||!partiler.length)return toast('Partiniz adına sonuç itirazı yapma yetkiniz yok.',true);
 const m=modal('<p class="alt">Yalnız sonuç açıklanmış seçimlere, açıklamadan itibaren 48 saat içinde başvuru yapılır. Somut iddia ve delil ekleyin.</p>'
 +'<div class="alan"><label>İtiraz eden parti</label><select id="adlItParti">'+partiler.map(p=>'<option value="'+p.id+'">'+e(p.ad)+'</option>').join('')+'</select></div>'
 +(se.tur==='bel'?'<div class="alan"><label>İtiraz edilen il</label><select id="adlItIl">'+(VERI.iller||[]).map(il=>'<option value="'+il.id+'">'+e(il.ad)+'</option>').join('')+'</select></div>':'')
 +adlAlan('İtiraz gerekçesi (30–5000 karakter)','adlItGerekce','textarea')
 +adlAlan('Deliller, olay tarihleri ve kayıtlar','adlItDelil','textarea')
 +'<button class="btn altin" id="adlItGonder">Seçim sonucuna itiraz et</button>');
 adlFormBaslik(m,'Seçim #'+se.id+' · '+se.tur+' · '+se.donem);
 m.querySelector('#adlItGonder').onclick=async()=>{
  try{
   const v=await API.rpc('ysk_secim_itiraz_ac',{p_secim:secim,p_parti:Number(m.querySelector('#adlItParti').value),p_il:se.tur==='bel'?Number(m.querySelector('#adlItIl').value):null,p_gerekce:m.querySelector('#adlItGerekce').value,p_deliller:m.querySelector('#adlItDelil').value});
   modalKapat();toast('Seçim itirazı #'+v.id+' kaydedildi.');await adliyeEkrani();
  }catch(err){toast(hataCevir(err.message),true);}
 };
}
function adlSecimItirazKararModal(id){
 const yetkili=!!(ADL.mahkeme&&ADL.mahkeme.uyeler&&ADL.mahkeme.uyeler.some(u=>u.sira===2&&u.benim));
 if(!yetkili)return toast('Seçim itirazına yalnız Baro kaynaklı bağımsız YSK hakemi karar verebilir.',true);
 const a=ADL.siyasi||{itirazlar:[]},it=(a.itirazlar||[]).find(i=>i.id===id&&i.durum==='bekliyor');
 if(!it)return toast('Bekleyen itiraz bulunamadı.',true);
 const m=modal('<p class="alt">'+e(it.parti)+' · Seçim #'+it.secim_id+'</p>'
  +'<p class="alt">Gerekçe: '+e(it.gerekce)+'</p><p class="alt">Delil: '+e(it.deliller||'Sunulmadı')+'</p>'
  +'<div class="alan"><label>Bağımsız YSK kararı</label><select id="adlItKarar"><option value="ret">İtirazı reddet</option>'
  +'<option value="yeniden_sayim">Kayıtlı oyları yeniden say, sonucu düzelt</option>'
  +'<option value="iptal">Delile dayanarak seçimi iptal et ve yenile</option></select></div>'
  +adlAlan('Gerekçeli karar (30–5000 karakter)','adlItNeden','textarea')
  +'<button class="btn altin" id="adlItKararGonder">Kararı uygula</button>');
 adlFormBaslik(m,'Bağımsız YSK · Seçim itirazı #'+id);
 m.querySelector('#adlItKararGonder').onclick=async()=>{
  try{
   const karar=m.querySelector('#adlItKarar').value,gerekce=m.querySelector('#adlItNeden').value;
   const yanit=await API.rpc('ysk_secim_itiraz_karar',{p_itiraz:id,p_islem:karar,p_gerekce:gerekce});
   modalKapat();
   toast(yanit.degisen_kazanan?'Resmî yeniden sayım kazananları değiştirdi.':'Bağımsız YSK kararı kaydedildi.');
   await adliyeEkrani();
  }catch(err){toast(hataCevir(err.message),true);}
 };
}
async function adlYargicIstifa(){
 if(!ADL.hakim_miyim&&!(ADL.mahkeme&&ADL.mahkeme.uyeler&&ADL.mahkeme.uyeler.some(u=>u.benim)))return;
 if(!await onayla('Yüksek Mahkeme üyeliğinden istifa','İstifanız hemen geçerli olacak; 1. üyeyi Cumhurbaşkanı, 2. üyeyi Baro atar; 3. üyeyi TBMM seçer.','İstifa et',true))return;
 try{await API.rpc('adliye_hakim_istifa');toast('Yüksek Yargıç görevinden istifa ettiniz.');await adliyeEkrani();}
 catch(err){toast(hataCevir(err.message),true);}
}

async function adliyeHtml(){
 const [d,siyasi,mahkeme,baro,mms]=await Promise.all([API.rpc("adliye_durum"),API.rpc("adliye_siyasi_bilgi"),API.rpc("adliye_mahkeme").catch(()=>null),API.rpc("baro_durum").catch(()=>null),API.rpc("mahkeme_meclis_secim_durum").catch(()=>null)]);ADL={...d,siyasi,mahkeme,baro,mms};
 const yer=d.partiler.find(p=>p.id===d.parti_id);
 const acik=d.davalar.filter(x=>x.durum==="acik");
 const bitmis=d.davalar.filter(x=>x.durum!=="acik");
 window.__BK_ICRA_BENIM=0;const icraKart=await icraAdliyeKarti();const icraUstte=!!window.__BK_ICRA_BENIM; /*icra_borclu_ustte_20261220*/
 return (icraUstte?icraKart:'')+adlBilgiHtml()+(mahkeme?adlJuriHtml(mahkeme)+adlMahkemeHtml(mahkeme)+adlSorusturmaHtml(mahkeme)+'<div class="kart"><button class="btn" onclick="adlDavaModal()">Dava aç'+(mahkeme.ayar&&mahkeme.ayar.harc?' · harç '+tlYaz(mahkeme.ayar.harc):'')+'</button></div>':'<div class="kart"><h3>Yüksek Yargı</h3>'
  +'<p class="alt">Herkese açık davalar · Tek Yüksek Yargıç · Sözlü savunma · Gerekçeli karar · Cumhurbaşkanlığı affı</p>'
  +'<div class="kv"><span class="k">Yüksek Yargıç</span><span class="v">'+e(d.hakim||"Henüz atanmadı")+'</span></div>'
  +(d.hakim_miyim?'<div class="rozet altin" style="margin-top:10px">Yüksek Yargıç yetkiniz aktif</div><button class="btn tehlike" onclick="adlYargicIstifa()">Yüksek Yargıç görevinden istifa et</button>':'')
  +(d.cb_miyim?'<button class="btn altin" onclick="adlHakimModal()">Yargıç ata veya görevden al</button><button class="btn ikinci" onclick="adlAfModal(null)">Genel af ilan et</button>':'')
  +'<button class="btn" onclick="adlDavaModal()">Dava aç</button></div>')
  +adlSozcuListesiHtml()
  +(mahkeme?adlAymHtml(mahkeme):'')
  +adlSiyasiHtml()
  +'<div class="bolum-bas"><h2>Açık davalar ('+acik.length+')</h2></div>'
  +(acik.length?acik.map(x=>adlDavaKart(x)).join(""):'<div class="kart"><p class="alt">Şu anda açık dava yok.</p></div>')
  +'<div class="bolum-bas"><h2>Karara bağlanan davalar</h2></div>'+(window.ONP?ONP.davaAraHtml():'')
  +(bitmis.length?bitmis.map(x=>adlDavaKart(x)).join(""):'<div class="kart"><p class="alt">Henüz karar verilmiş dava yok.</p></div>')
  +(d.aflar.length?'<div class="bolum-bas"><h2>Af kararları</h2></div><div class="kart">'+d.aflar.slice(0,8).map(a=>'<div class="liste-satir"><div class="orta"><b>'+e(a.tur==="genel"?"Genel af":"Bireysel af #"+a.dava_id)+'</b><div class="kucuk">'+e(a.cb)+' · '+e(a.gerekce)+' · '+adlTarih(a.zaman)+' · '+a.affedilen+' karar</div></div></div>').join("")+'</div>':'')
  +(d.atamalar.length?'<div class="bolum-bas"><h2>Yargıç atama ve görevden almalar</h2></div><div class="kart">'+d.atamalar.slice(0,8).map(a=>'<p class="alt">'+e(a.yapan)+' · '+e(a.yeni||"Görevden alma")+' · '+e(a.gerekce||"")+' · '+adlTarih(a.zaman)+'</p>').join("")+'</div>':'')
  +(icraUstte?'':icraKart);
}
function adlDavaKart(d){
 const ad=d.davali||d.davali_parti||"—";
 return '<div class="kart" style="cursor:pointer" onclick="ekranAc(()=>adliyeDosya('+d.id+'))">'
   +'<div class="baslik"><b>Dosya #'+d.id+' · '+e(ADL_TURLER[d.tur]||d.tur)+'</b><span class="rozet">'+e(adlEtiket(d))+'</span></div>'
   +'<p class="alt">'+e(d.davaci_parti||d.davaci)+' → '+e(ad)+'</p>'
   +'<p style="margin-top:6px">'+e(d.iddia.length>170?d.iddia.slice(0,170)+"…":d.iddia)+'</p>'
   +(d.karar?'<p class="kucuk">Karar: '+e(ADL_CEZALAR[d.karar]||d.karar)+'</p>':'<p class="kucuk">Savunma süresi: '+adlTarih(d.savunma_son)+'</p>')
   +'<button class="btn ikinci">Duruşmayı izle</button></div>';
}
function adlHakimModal(){
 if(!ADL.cb_miyim)return toast("Bu yetki yalnız Cumhurbaşkanında.",true);
 if(ADL.mahkeme){
  const m=modal('<p class="alt">Mahkeme başkanı (1. üye) partisiz olmalı ve başka makamı olmamalıdır. Görev süresi '+e(ADL.mahkeme.ayar.gorev_gun)+' gündür; bu sürede yalnız Meclis 3/5 oyla görevden alabilir. Partilerin önerileri bağlayıcı değildir.</p>'+adlAlan("Atanacak oyuncunun kullanıcı adı","adlHakim")+"<button class='btn altin' id='adlAta'>Mahkeme başkanı ata</button>");
  adlFormBaslik(m,"Yüksek Mahkeme başkanı");
  m.querySelector("#adlAta").onclick=()=>adlIslem(()=>API.rpc("adliye_hakim_ata",{p_kad:m.querySelector("#adlHakim").value}),"Mahkeme başkanı atandı.");
  return;
 }
 const m=modal('<p class="alt">Partilerin kamuya açık yargıç adayları öneri niteliğindedir. Son atama ve görevden alma yetkisi Cumhurbaşkanındadır.</p>'+adlAlan("Atanacak oyuncunun kullanıcı adı","adlHakim")+"<button class='btn altin' id='adlAta'>Yargıç ata</button>"
  +(ADL.hakim?adlAlan("Görevden alma gerekçesi","adlAlNeden","textarea")+"<button class='btn tehlike' id='adlAl'>Yargıcı görevden al</button>":""));
 adlFormBaslik(m,"Yüksek Yargıç");
 m.querySelector("#adlAta").onclick=()=>adlIslem(()=>API.rpc("adliye_hakim_ata",{p_kad:m.querySelector("#adlHakim").value}),"Yüksek Yargıç atandı.");
 if(m.querySelector("#adlAl"))m.querySelector("#adlAl").onclick=async()=>{
  const g=m.querySelector("#adlAlNeden").value;
  if(!await onayla("Yargıcı görevden al","Görevden alma gerekçesi kamuya açık kayıtlara eklenecek.","Görevden al",true))return;
  adlIslem(()=>API.rpc("adliye_hakim_al",{p_gerekce:g}),"Yüksek Yargıç görevden alındı.");
 };
}
function adlSozcuModal(parti){
 const pa=ADL.partiler.find(x=>x.id===parti);if(!pa||!pa.gb_miyim)return;
 const m=modal(adlSozcuGorevleri()+'<p class="alt">Sadece partinizin üyesini seçebilirsiniz. Boş bırakarak sözcüyü görevden alabilirsiniz.</p>'
  +adlAlan("Parti sözcüsü kullanıcı adı","adlSozcu","text","Görevden almak için boş bırakın")
  +'<button class="btn altin" id="adlSozcuOnay">Kararı uygula</button>');
 adlFormBaslik(m,pa.ad+" · Parti Sözcüsü");
 m.querySelector("#adlSozcuOnay").onclick=()=>adlIslem(
 ()=>API.rpc("adliye_sozcu_ata",{p_parti:parti,p_kad:m.querySelector("#adlSozcu").value||null}),
 "Parti sözcülüğü güncellendi.");
}
function adlDavaModal(){
 const secenek=Object.entries(ADL_TURLER).map(([k,v])=>'<option value="'+k+'">'+v+'</option>').join("");
 const partiler=ADL.partiler;
 const ben=partiler.filter(x=>x.gb_miyim||x.hukuk_gby); /*GBY_HUKUK_DAVA: sunucu yalnız GB ve hukuk yetkili GBY'ye izin verir*/
 const m=modal('<div class="alan"><label>Davalı türü</label><select id="adlHedefTur"><option value="oyuncu">Oyuncu</option><option value="parti">Siyasi parti</option></select></div>'
  +'<div class="alan" id="adlOyuncuKutu"><label>Davalı kullanıcı adı</label><input id="adlHedef" placeholder="Oyuncunun kullanıcı adı"></div>'
  +'<div class="alan" id="adlPartiKutu" style="display:none"><label>Davalı parti</label><select id="adlHedefParti">'+partiler.map(p=>'<option value="'+p.id+'">'+e(p.ad)+'</option>').join("")+'</select></div>'
  +'<div class="alan"><label>Dava türü</label><select id="adlTur">'+secenek+'</select></div>'
  +'<p class="alt" id="adlSucAciklamasi">'+e(ADL_SUCLAR.hakaret)+'</p>'
  +'<div class="alan"><label>Davacı olarak</label><select id="adlDavaciParti"><option value="">Kendi adıma</option>'+ben.map(p=>'<option value="'+p.id+'">'+e(p.ad)+' adına</option>').join("")+'</select></div>'
  +adlAlan("İddia (20–5000 karakter)","adlIddia","textarea")
  +adlAlan("Deliller ve olayın detayları","adlDelil","textarea","Örn. sohbet mesajının tarihi ve kanalı")
  +'<button class="btn altin" id="adlDavaAc">Davayı aç</button>');
 adlFormBaslik(m,"Adliyede yeni dava");
 m.querySelector("#adlTur").onchange=()=>{m.querySelector("#adlSucAciklamasi").textContent=ADL_SUCLAR[m.querySelector("#adlTur").value]||"";};
 m.querySelector("#adlHedefTur").onchange=()=>{
  const parti=m.querySelector("#adlHedefTur").value==="parti";
  m.querySelector("#adlOyuncuKutu").style.display=parti?"none":"block";
  m.querySelector("#adlPartiKutu").style.display=parti?"block":"none";
 };
 m.querySelector("#adlDavaAc").onclick=async()=>{
  const tur=m.querySelector("#adlHedefTur").value;
  try{
   const v=await API.rpc("adliye_dava_ac",{p_hedef_tur:tur,p_hedef:tur==="parti"?m.querySelector("#adlHedefParti").value:m.querySelector("#adlHedef").value,
    p_tur:m.querySelector("#adlTur").value,p_iddia:m.querySelector("#adlIddia").value,
    p_delil:m.querySelector("#adlDelil").value,p_davaci_parti:m.querySelector("#adlDavaciParti").value||null});
   modalKapat();toast("Dava #"+v.id+" açıldı.");if(D.sekme==="adliye")await adliyeEkrani();else{D.devletSekme="adliye";await devletEkrani();}
  }catch(err){toast(hataCevir(err.message),true);}
 };
}
async function adliyeDosya(id){
 yukleniyor("Dava #"+id);
 try{
  ADL=await API.rpc("adliye_durum");
  let d=ADL.davalar.find(x=>x.id===id);
  if(!d){const bulunan=await API.rpc("adliye_dava_ara",{p_q:String(id)}).catch(()=>[]);d=(bulunan||[])[0];if(d)ADL.davalar.push(d);}
  if(!d){iskelet("Adliye",'<div class="bos">Dava bulunamadı veya listede yer almıyor.</div>',{geri:true});return;}
  const [r,ek,mah,mus]=await Promise.all([API.rpc("adliye_detay",{p_dava:id}),API.rpc("adliye_dava_ek",{p_dava:id}).catch(()=>null),API.rpc("adliye_mahkeme").catch(()=>null),API.rpc("adliye_musadere_durum",{p_dava:id}).catch(()=>null)]);
  ADL.mahkeme=mah;
  const yetki=d.davalimiyim&&ADL.partiler.some(x=>x.id===ADL.parti_id&&x.sozcu);
  const partiYetkim=ADL.partiler.some(x=>(x.gb_miyim||x.sozcu_muyum)&&(x.ad===d.davaci_parti||x.ad===d.davali_parti));
  const sozHak=d.davalimiyim||d.sozcu_savunabilir||d.davacimiyim||partiYetkim;
  const davaliParti=ADL.partiler.find(x=>x.ad===d.davali_parti);
  const davaciParti=ADL.partiler.find(x=>x.ad===d.davaci_parti);
  const tar=d.davali||d.davali_parti||"—";
  const head='<div class="kart"><div class="baslik"><b>#'+d.id+' · '+e(ADL_TURLER[d.tur]||d.tur)+'</b><span class="rozet">'+e(adlEtiket(d,ek))+'</span></div>'
   +'<div class="kv"><span class="k">Davacı</span><span class="v">'+e(d.davaci_parti||d.davaci)+'</span></div>'
   +'<div class="kv"><span class="k">Davalı</span><span class="v">'+e(tar)+'</span></div>'
   +(davaciParti&&davaciParti.sozcu?'<div class="kv"><span class="k">Davacı parti sözcüsü</span><span class="v">'+e(davaciParti.sozcu)+'</span></div>':'')
   +(davaliParti&&davaliParti.sozcu?'<div class="kv"><span class="k">Davalı parti sözcüsü</span><span class="v">'+e(davaliParti.sozcu)+'</span></div>':'')
   +'<p class="alt">Açılış: '+adlTarih(d.acilis)+' · Savunma için son: '+adlTarih(d.savunma_son)+(ek&&ek.karar_son&&d.durum==="acik"?' · Karar için son: '+adlTarih(ek.karar_son):'')+'</p>'
   +(ek&&ek.harc?'<p class="kucuk">Harç: '+tlYaz(ek.harc)+(ek.harc_durum==="iade"?' · davacıya iade edildi':ek.harc_durum==="hazine"?' · hazineye kaldı':' · yatırıldı')+'</p>':'')
   +'<h3>İddia</h3><p style="white-space:pre-wrap">'+e(d.iddia)+'</p>'
   +(d.delil?'<h3>Sunulan deliller</h3><p style="white-space:pre-wrap">'+e(d.delil)+'</p>':'')
   +'</div>';
  const beyan='<div class="kart"><h3>Açık duruşma – taraf beyanları</h3>'
   +(r.beyanlar.length?r.beyanlar.map(b=>'<div class="liste-satir"><div class="orta"><b>'+e(b.yazar)+' · '+e(b.rol==="sozcu"?"Parti sözcüsü":b.rol==="davali"?"Savunma":"Davacı")+'</b><div class="kucuk">'+adlTarih(b.zaman)+'</div><p style="white-space:pre-wrap;margin-top:6px">'+e(b.metin)+'</p></div></div>').join(""):'<p class="alt">Henüz beyan verilmedi.</p>')
   +(d.durum==="acik"&&sozHak?'<button class="btn altin" onclick="adlBeyanModal('+id+')">Savunma / beyan ver</button>':'')
   +(d.durum==="acik"&&yetki?'<button class="btn ikinci" onclick="adlTemsil('+id+','+(!d.temsil_iznim)+')">'+(d.temsil_iznim?"Parti sözcüsü temsil iznini kaldır":"Parti sözcünü savunmaya yetkilendir")+'</button>':'')
   +'</div>';
  const karar=d.durum==="karar"?'<div class="kart"><h3>Gerekçeli karar</h3><b>'+e(ADL_CEZALAR[d.karar]||"—")+((d.karar==="para_tutar"||d.karar==="tazminat")&&Number(d.tazminat_tutar)>0?" · "+tlYaz(d.tazminat_tutar):"")+'</b>'
   +adlSonucSatir(d)
   +(ek&&ek.ilk_karar&&ek.ilk_karar!==d.karar?'<p class="kucuk">İlk derece kararı: '+e(ADL_CEZALAR[ek.ilk_karar]||ek.ilk_karar)+' (istinafta bozuldu)</p>':'')
   +(mus&&d.karar!=="beraat"?'<div class="kart"><b>Hazineye iade / müsadere: '+tlYaz(mus.tutar)+'</b><p class="alt">Sorumlu: '+e(mus.sorumlu)+(mus.sirket?' · Kaynak şirket: '+e(mus.sirket):'')+'</p><p class="alt">Hazineye aktarılan: '+tlYaz(mus.tahsil)+' · Kalan: '+tlYaz(mus.kalan)+' · '+(mus.kesin?'Kesinleşmiş karar':'İstinaf tamamlanınca uygulanacak')+'</p></div>':'')
   +'<p style="white-space:pre-wrap;margin-top:8px">'+e(d.gerekce||"")+'</p><p class="alt">Kararı yazan üye: '+e(d.hakim||"—")+' · '+adlTarih(d.karar_at)+'</p>'
   +(ek&&ek.oylar?'<h3 style="margin-top:10px">Heyet oyları</h3>'+ek.oylar.map(o=>'<div class="liste-satir"><div class="orta"><b>'+e(o.uye)+'</b> · '+e(ADL_CEZALAR[o.karar]||o.karar)+(o.karar!==d.ilk_karar&&o.karar!==d.karar?' <span class="rozet">Karşı oy</span>':'')+'<p class="kucuk" style="white-space:pre-wrap">'+e(o.gerekce)+'</p></div></div>').join(''):'')
   +(d.af_at?'<span class="rozet yesil">Cumhurbaşkanlığı affı · '+adlTarih(d.af_at)+'</span><p class="alt">'+e(d.af_gerekce||"")+'</p>':'')
   +'</div>':'';
  const hakim=ek?ek.oy_verebilirim:(ADL.hakim_miyim&&d.durum==="acik"&&!d.davalimiyim&&!d.davacimiyim);
  const gerek=ADL.cb_miyim&&d.durum==="karar"&&!d.af_at&&d.karar!=="beraat";
  const heyet=ek&&d.durum==="acik"?'<div class="kart"><h3>Yüksek Mahkeme heyeti</h3><p class="alt">'+ek.oy_sayi+'/'+ek.heyet_sayi+' üye oy verdi; karar için '+ek.gerekli+' üyenin aynı kararda birleşmesi gerekir. Oylar karar açıklanınca görünür. Heyetin tamamı oy verip ayrışırsa 2 saat sonra, süre dolarsa (oy vermeyen varsa bir kez 24 saat ek süreyle) verilen oylardan CMK m.229 kuralıyla karar çıkar.</p>'+(ek.oyum?'<p class="kucuk">Oyun: '+e(ADL_CEZALAR[ek.oyum.karar]||ek.oyum.karar)+'</p>':'')+'</div>':'';
  const ist=ek?adlIstinafHtml(d,ek):'';
  const geriCek=d.davacimiyim&&d.durum==="acik"?'<div class="kart"><h3>Davadan vazgeç</h3><p class="alt">Karar çıkana kadar davanı geri çekebilirsin. Dava düşer'+(ek&&Number(ek.harc)>0?', yatırdığın '+tlYaz(ek.harc)+' harç geri verilmez':'')+'.</p><button class="btn ikinci" onclick="adlGeriCek('+id+','+(ek&&Number(ek.harc)||0)+')">Davayı geri çek</button></div>':'';
  const eylem=heyet+ist+(hakim?'<div class="kart"><button class="btn altin" onclick="adlKararModal('+id+')">'+(ek&&ek.oyum?'Oyumu değiştir':'Yüksek Mahkeme: oyumu ver')+'</button></div>':'')
   +(gerek?'<div class="kart"><button class="btn ikinci" onclick="adlAfModal('+id+')">Cumhurbaşkanı: cezayı affet</button></div>':'');
  const yorum='<div class="kart"><h3>Herkese açık karar ve duruşma tartışması</h3>'
   +(r.yorumlar.length?r.yorumlar.map(y=>'<div class="liste-satir"><div class="orta"><b>'+e(y.yazar)+'</b><div class="kucuk">'+adlTarih(y.zaman)+'</div><p style="white-space:pre-wrap;margin-top:4px">'+e(y.metin)+'</p></div></div>').join(""):'<p class="alt">Henüz yorum yapılmadı.</p>')
   +'<button class="btn ikinci" onclick="adlYorumModal('+id+')">Duruşmaya yorum yaz</button></div>';
  iskelet("Dava #"+id,head+beyan+karar+eylem+geriCek+yorum,{geri:true});
 }catch(err){iskelet("Dava #"+id,'<div class="bos">'+e(hataCevir(err.message))+'</div>',{geri:true});}
}
function adlBeyanModal(id){
 const m=modal(adlAlan("Duruşma beyanınız / savunmanız","adlMetin","textarea")+"<button class='btn altin' id='adlOnay'>Beyanı yayımla</button>");
 adlFormBaslik(m,"Dava #"+id+" · Herkese açık beyan");
 m.querySelector("#adlOnay").onclick=()=>adlIslem(()=>API.rpc("adliye_beyan_ver",{p_dava:id,p_metin:m.querySelector("#adlMetin").value}),"Beyanınız yayımlandı.",id);
}
async function adlGeriCek(id,harc){
 if(!await onayla("Davayı geri çek","Dava #"+id+" düşecek"+(harc>0?" ve yatırdığın "+tlYaz(harc)+" harç geri verilmeyecek":"")+". Bu işlem geri alınamaz.","Davayı geri çek",true))return;
 adlIslem(()=>API.rpc("adliye_dava_geri_cek",{p_dava:id}),"Davanı geri çektin; dava düştü.",id);
}
function adlTemsil(id,izin){
 adlIslem(()=>API.rpc("adliye_temsil_yetkisi",{p_dava:id,p_izin:izin}),izin?"Parti sözcünüze temsil yetkisi verildi.":"Temsil yetkisi kaldırıldı.",id,false);
}
function adlYorumModal(id){
 const m=modal(adlAlan("Yorumunuz","adlYorum","textarea")+"<button class='btn altin' id='adlOnay'>Yorumu yayımla</button>");
 adlFormBaslik(m,"Duruşma tartışması");
 m.querySelector("#adlOnay").onclick=()=>adlIslem(()=>API.rpc("adliye_yorum_yaz",{p_dava:id,p_metin:m.querySelector("#adlYorum").value}),"Yorumunuz yayımlandı.",id);
}

function adlKararModal(id){
 const dv=(ADL.davalar||[]).find(x=>x.id===id)||{};
 const musadereUygun=["yolsuzluk","rusvet","usulsuzluk","dolandiricilik"].includes(dv.tur);
 const ustTutar=Math.min(1000000,Number(dv.tazminat_talep||0));
 const tazminatUygun=dv.tur==="tazminat"&&!!dv.davali&&ustTutar>=1000;
 const paraUygun=!!dv.davali&&dv.tur!=="tazminat";
 const opts=Object.entries(ADL_CEZALAR).filter(([k])=>k!=="dusme"&&k!=="para_10b"&&k!=="para_50b"&&(k==="musadere"?musadereUygun:(dv.davali?k!=="parti_para":ADL_PARTI_CEZA.includes(k)))).map(([k,v])=>'<option value="'+k+'">'+e(v)+'</option>').join("")
  +(tazminatUygun?'<option value="tazminat">Tazminata hükmet (tutarı kendin gir)</option>':"")
  +(paraUygun?'<option value="para_tutar">Para cezası (tutarı kendin gir)</option>':"");
 const m=modal('<div class="alan"><label>Mahkeme kararı</label><select id="adlCeza">'+opts+'</select></div>'
  +(tazminatUygun?'<div class="alan" id="adlTazminatKutu" style="display:none"><label for="adlTazminatTutar">Hükmedilecek tazminat tutarı (₺)</label><input id="adlTazminatTutar" type="number" inputmode="numeric" min="1000" max="'+ustTutar+'" step="1" placeholder="Tutarı yazın, en fazla '+tlYaz(ustTutar)+'" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px" autocomplete="off"><p class="alt">Tutarı kendiniz yazın. En az 1.000 ₺, en fazla davacının talep ettiği '+tlYaz(ustTutar)+'.</p></div>':"")
  +(paraUygun?'<div class="alan" id="adlParaKutu" style="display:none"><label for="adlParaTutar">Hükmedilecek para cezası (₺)</label><input id="adlParaTutar" type="number" inputmode="numeric" min="1000" max="1000000" step="1" placeholder="1.000 – 1.000.000 ₺" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px" autocomplete="off"><p class="alt">Para cezası Hazineye tahsil edilir. Tutarı hâkim belirler; üst sınır 1.000.000 ₺.</p></div>':"")
  +(musadereUygun?'<div id="adlMusadereKutu" style="display:none"><div class="alan"><label>Kanıtlanan yolsuzluk tutarı (₺)</label><input id="adlMusadereTutar" type="number" min="1" step="1"></div><div class="alan"><label>Sorumlu oyuncunun kullanıcı adı</label><input id="adlMusadereKad" value="'+e(dv.davali||'')+'"></div><div class="alan"><label>Paranın aktarıldığı şirket ID (varsa)</label><input id="adlMusadereSirket" type="number" min="1" step="1"></div><p class="alt">Somut delillerdeki para hareketlerini ve miktarı gerekçenizde belirtin. Karar kesinleştiğinde Hazineye tahsil edilir.</p></div>':'')
  +adlAlan("Gerekçeli karar","adlGerekce","textarea")
  +'<p class="alt">Bu sizin oyunuzdur. Heyetin çoğunluğu aynı karara varınca karar açıklanır; oylar ve gerekçeler o zaman herkese açılır. Karar çıkana kadar oyunuzu değiştirebilirsiniz.</p>'
  +'<button class="btn altin" id="adlKarar">Oyumu ver</button>');
 adlFormBaslik(m,"Yüksek Mahkeme · Dava #"+id);
 m.querySelector("#adlCeza").addEventListener("change",()=>{
  const karar=m.querySelector("#adlCeza").value;
  if(musadereUygun)m.querySelector("#adlMusadereKutu").style.display=karar==="musadere"?"block":"none";
  if(tazminatUygun)m.querySelector("#adlTazminatKutu").style.display=karar==="tazminat"?"block":"none";
  if(paraUygun)m.querySelector("#adlParaKutu").style.display=karar==="para_tutar"?"block":"none";
 });
 m.querySelector("#adlKarar").onclick=async()=>{
  const kararTuru=m.querySelector("#adlCeza").value;
  let tazminatTutar=null;
  if(kararTuru==="tazminat"){
   const alan=m.querySelector("#adlTazminatTutar");
   tazminatTutar=Number(alan.value);
   if(alan.value.trim()===""||!Number.isInteger(tazminatTutar)||tazminatTutar<1000||tazminatTutar>ustTutar){
    toast("Tazminat tutarını 1.000 ₺ ile "+tlYaz(ustTutar)+" arasında tam sayı olarak yazmalısınız.",true);
    alan.focus();return;
   }
  }
  let paraTutar=null;
  if(kararTuru==="para_tutar"){
   const alan=m.querySelector("#adlParaTutar");paraTutar=Number(alan.value);
   if(alan.value.trim()===""||!Number.isInteger(paraTutar)||paraTutar<1000||paraTutar>1000000){
    toast("Para cezasını 1.000–1.000.000 ₺ arasında tam sayı olarak yazmalısınız.",true);alan.focus();return;
   }
  }
  if(!await onayla("Oyunu ver","Çoğunluk oluşursa karar hemen açıklanır. Ağır cezalar istinaf süresi bitince uygulanır.","Oyumu ver",true))return;
  adlIslem(()=>kararTuru==="tazminat"
   ?API.rpc("adliye_tazminat_oy",{p_dava:id,p_tutar:tazminatTutar,p_gerekce:m.querySelector("#adlGerekce").value})
   :kararTuru==="para_tutar"
   ?API.rpc("adliye_para_oy",{p_dava:id,p_tutar:paraTutar,p_gerekce:m.querySelector("#adlGerekce").value})
   :kararTuru==="musadere"
   ?API.rpc("adliye_musadere_oy",{p_dava:id,p_tutar:Number(m.querySelector("#adlMusadereTutar").value),p_sorumlu_kad:m.querySelector("#adlMusadereKad").value,p_sirket_id:Number(m.querySelector("#adlMusadereSirket").value)||null,p_gerekce:m.querySelector("#adlGerekce").value})
   :API.rpc("adliye_oy_ver",{p_dava:id,p_karar:kararTuru,p_gerekce:m.querySelector("#adlGerekce").value}),"Oyun kaydedildi.",id);
 };
}
function adlAfModal(id){
 if(!ADL.cb_miyim)return;
 const m=modal('<p class="alt">'+(id===null?"Genel af, affedilmemiş bütün oyun içi mahkeme cezalarına uygulanır.":"Bireysel af yalnız bu dosyadaki cezaya uygulanır.")+'</p>'
  +adlAlan("Kamuya açık af gerekçesi","adlAfGerekce","textarea")
  +'<button class="btn altin" id="adlAf">Af kararı yayımla</button>');
 adlFormBaslik(m,id===null?"Cumhurbaşkanlığı genel affı":"Cumhurbaşkanlığı affı · #"+id);
 m.querySelector("#adlAf").onclick=async()=>{
  const gerekce=m.querySelector("#adlAfGerekce").value;
  if(!await onayla("Af kararı","Affın kapsamı ve gerekçesi kamuya açık kayıtlara geçer.","Affı yayımla",true))return;
  adlIslem(()=>API.rpc("adliye_af_cikar",{p_dava:id,p_gerekce:gerekce}),"Cumhurbaşkanlığı af kararı yayımlandı.",id);
 };
}

/* Parti detayındaki görünür makam yönetimi */
function partiSozcuModal(parti){
 const m=modal(adlSozcuGorevleri()+'<p class="alt">Partinizden bir oyuncuyu Parti Sözcüsü atayın. Boş bırakmanız mevcut sözcüyü görevden alır.</p>'
  +adlAlan("Parti Sözcüsü kullanıcı adı","yeniPartiSozcu","text","Görevden almak için boş bırakın")
  +'<button class="btn altin" id="partiSozcuOnay">Atamayı uygula</button>'
  +'<div id="partiSozcuKursu" style="margin-top:14px"></div>');
 adlFormBaslik(m,"Parti Sözcülüğü");
 /* 17.12.2026: Genel başkan, sözcüye partinin Kürsü hesabından paylaşım yetkisi verip alabilir */
 const kursuCiz=async()=>{
  const k=m.querySelector("#partiSozcuKursu");if(!k)return;
  let b;try{b=await API.rpc("parti_sozcu_bilgi",{p_parti:parti});}catch(_){return;}
  if(!b||!b.gb_miyim||!b.sozcu){k.innerHTML="";return;}
  k.innerHTML='<div class="kart" style="background:var(--bg);margin:0"><b>Kürsü hesabı</b>'
   +'<p class="alt" style="margin:6px 0">Sözcü <b>'+e(b.sozcu)+'</b> partinin Kürsü hesabından parti adına '+(b.kursu_yetki?'<b>paylaşım yapabiliyor</b>.':'paylaşım <b>yapamıyor</b>.')+' Sözcü değişirse yetki kendiliğinden kalkar.</p>'
   +'<button class="btn '+(b.kursu_yetki?'ikinci':'altin')+'" id="partiSozcuKursuBtn" style="width:100%">'+(b.kursu_yetki?'Kürsü yetkisini kaldır':'Kürsü paylaşım yetkisi ver')+'</button></div>';
  k.querySelector("#partiSozcuKursuBtn").onclick=async ev=>{
   ev.target.disabled=true;
   try{await API.rpc("parti_sozcu_kursu_yetki",{p_parti:parti,p_ver:!b.kursu_yetki});toast(b.kursu_yetki?"Sözcünün Kürsü yetkisi kaldırıldı.":"Sözcü artık parti adına Kürsü'de paylaşım yapabilir.");kursuCiz();}
   catch(err){toast(hataCevir(err.message),true);ev.target.disabled=false;}
  };
 };
 kursuCiz();
 m.querySelector("#partiSozcuOnay").onclick=async()=>{
  try {
   await API.rpc("adliye_sozcu_ata",{p_parti:parti,p_kad:m.querySelector("#yeniPartiSozcu").value||null});
   modalKapat();toast("Parti sözcülüğü güncellendi.");await partiDetay(parti);
  } catch(err){toast(hataCevir(err.message),true);}
 };
}


/* ===================== YARGI REFORMU (83): 3 üyeli mahkeme, İstinaf Dairesi, AYM ===================== */
function adlMahkemeHtml(M){
 const kaynak=u=>u.sira===1?'Mahkeme başkanı · Cumhurbaşkanı atar':u.sira===2?'2. üye · Baro atar':'3. üye · TBMM seçer';
 const satir=u=>{
  let h='<div class="liste-satir" style="align-items:flex-start"><div class="orta"><div class="kucuk">'+e(kaynak(u))+'</div>';
  if(u.kad){
   h+='<b>'+e(u.kad)+'</b>'+(u.benim?' <span class="rozet altin">Sensin</span>':'')+((M.sorusturmalar||[]).some(x=>x.durum==="acik"&&x.sira===u.sira&&x.uye===u.kad)?' <span class="rozet">Soruşturmada</span>':'')
    +'<div class="kucuk">Görev bitişi: '+adlTarih(u.gorev_bit)+'</div>';
   // 18.12.2026: soruşturma düğmesi üyenin (Mahkeme başkanı dahil) adının hemen altında; ayrıca Devlet › Makamım'da kısayol kartı.
   if(M.sorusturma_acabilir&&!u.benim&&!(M.sorusturmalar||[]).some(x=>x.durum==="acik"&&x.sira===u.sira))
    h+='<button class="btn tehlike" style="margin-top:8px" onclick="adlSorusturmaAcModal('+(+u.sira)+')">'+(u.sira===1?'Mahkeme başkanı hakkında ihbarda bulun':'Bu üye hakkında ihbarda bulun')+'</button>';
  }else{
   h+='<b style="color:var(--txt2)">Boş koltuk</b>';
   if(u.sira===1)h+='<p class="kucuk">Cumhurbaşkanının partisiz mahkeme başkanı ataması bekleniyor.</p>';
   if(u.sira===2){
    h+='<p class="kucuk">Baro yetkilisi, kendi rızasıyla başvurmuş tarafsız adayı atar. Bu üye seçim itirazlarında bağımsız YSK hakemidir.</p>';
    if(ADL.baro&&ADL.baro.baskanim)h+='<button class="btn ikinci" onclick="adlBaroMahkemeAta()">Baro adına üye ata</button>';
   }
   if(u.sira===3){
    h+=adlMahkemeMeclisSecimHtml(ADL.mms);
   }
  }
  return h+'</div></div>';
 };
 return '<div class="kart"><h3>Yüksek Mahkeme ve bağımsız YSK</h3>'
  +'<p class="alt">Oyun için 3 üyeli mahkeme: Başkan Cumhurbaşkanı tarafından, ikinci üye Baro tarafından, üçüncü üye TBMM tarafından belirlenir. Adalet Bakanı otomatik üye değildir. Üyeler görevleri boyunca partisiz olmalıdır ve siyasi faaliyette bulunamaz: sokak eylemine katılamaz, eylem çağrısı imzalayamaz, eylemi fonlayamaz, partilere bağış yapamaz.</p>'
  +(M.yargic_olabilir?'<button class="btn ikinci" onclick="adlMahkemeAdayOl()">Tarafsız mahkeme üyesi adayı ol</button>':'')
  +(M.uyeler||[]).map(satir).join('')
  +(M.cb_miyim&&M.uyeler&&M.uyeler[0]&&!M.uyeler[0].kad?'<button class="btn altin" onclick="adlHakimModal()">Mahkeme başkanı ata</button>':'')
  +(M.uyeler&&M.uyeler.some(u=>u.benim)?'<button class="btn tehlike" onclick="adlYargicIstifa()">Mahkeme üyeliğinden istifa et</button>':'')
  +'</div>';
}
async function adlMahkemeAdayOl(){
 try{await API.rpc('mahkeme_aday_ol',{p_acik:true});toast('Mahkeme üyeliği adaylık onayın kaydedildi.');await adliyeEkrani();}
 catch(err){toast(hataCevir(err.message),true);}
}
async function adlBaroMahkemeAta(){
 try{
  const liste=(await API.rpc('mahkeme_aday_listesi')).filter(a=>a.uygun);
  if(!liste.length)return toast('Önce kendi rızasıyla başvurmuş tarafsız aday bulunmalı.',true);
  const m=modal('<h3>Baro Yüksek Mahkeme üyesi</h3><p class="alt">Yalnız kendi hesabından aday olmuş tarafsız oyunculardan birini seç.</p>'
   +'<div class="alan"><select id="adlBaroAday">'+liste.map(x=>'<option value="'+e(x.kad)+'">'+e(x.kad)+'</option>').join('')+'</select></div>'
   +'<button class="btn altin" id="adlBaroAta">Baro adına ata</button>');
  m.querySelector('#adlBaroAta').onclick=async()=>{
   try{await API.rpc('baro_mahkeme_ata',{p_kad:m.querySelector('#adlBaroAday').value});
    modalKapat();toast('Baro kaynaklı mahkeme üyesi atandı.');await adliyeEkrani();}
   catch(err){toast(hataCevir(err.message),true);}
  };
 }catch(err){toast(hataCevir(err.message),true);}
}
function adlJuriHtml(M){
 const g=(M.juri_gorevlerim||[]).filter(j=>!j.oyum);
 if(!g.length)return '';
 return '<div class="kart" style="border:1px solid var(--ink2)"><h3>İstinaf Dairesi görevin var</h3><p class="alt">Bu dosyada İstinaf Dairesi üyesisin. Kararı onayla ya da boz. Üyeliğin gizlidir; adın hiçbir oyuncuya gösterilmez.</p>'
  +g.map(j=>'<button class="btn altin" onclick="ekranAc(()=>adliyeDosya('+j.dava_id+'))">Dava #'+j.dava_id+' · son '+adlTarih(j.bit)+'</button>').join('')+'</div>';
}
function adlIstinafHtml(d,ek){
 let h='';
 if(ek.istinaf){
  const i=ek.istinaf;
  h+='<div class="kart"><h3>İstinaf</h3><p class="alt">'+e(i.basvuran)+' itiraz etti: '+e(i.gerekce)+'</p>'
   +'<p class="kucuk">İstinaf Dairesi: '+i.juri_sayi+' üye'+(i.heyet_gizli?' (kimlikleri gizli)':'')+' · '+i.onay+' onay · '+i.boz+' boz · '+(i.durum==="acik"?'son '+adlTarih(i.bit):i.durum==="bozuldu"?'karar bozuldu':'karar onaylandı')+'</p>'
   +(Number(i.teminat)>0?'<p class="kucuk">İstinaf teminatı: '+e(typeof tlYaz==="function"?tlYaz(i.teminat):Number(i.teminat).toLocaleString("tr-TR")+" ₺")+' · '+e(i.teminat_durum==="iade"?"iade edildi":i.teminat_durum==="gider"?"yargılama gideri olarak kaldı":"yatırıldı, karar bekleniyor")+'</p>':'')
   +(i.juri?i.juri.map(j=>'<div class="kucuk">• '+e(j.kad)+': '+e(j.oy==="boz"?"boz":j.oy==="onay"?"onayla":"oy vermedi")+(j.gerekce?' — '+e(j.gerekce):'')+'</div>').join(''):'')
   +(i.durum==="acik"&&i.juri_miyim&&!i.juri_oyum?'<div class="alan"><label>Kısa gerekçe (isteğe bağlı)</label><input id="adlJuriNot" maxlength="2000"></div><div class="vit-dugme"><button class="btn altin" onclick="adlJuriOy('+d.id+',\'onay\')">Kararı onayla</button><button class="btn ikinci" onclick="adlJuriOy('+d.id+',\'boz\')">Kararı boz</button></div>':'')
   +(i.juri_oyum?'<p class="kucuk">Oyun: '+e(i.juri_oyum==="boz"?"boz":"onayla")+'</p>':'')+'</div>';
 } else if(d.durum==="karar"&&ek.kesin===false){
  h+='<div class="kart"><h3>İstinaf</h3><p class="alt">Karar henüz kesinleşmedi. Kaybeden taraf '+adlTarih(ek.istinaf_son)+' tarihine kadar bir kez itiraz edebilir; itiraz yoksa karar kesinleşir ve ağır cezalar o zaman uygulanır.</p>'
   +(ek.istinaf_hakkim?'<button class="btn altin" onclick="adlIstinafModal('+d.id+')">İstinafa başvur</button>':'')+'</div>';
 }
 return h;
}
function adlIstinafModal(id){
 const m=modal('<p class="alt">İstinafı 3 üyeli İstinaf Dairesi inceler. Üyeler her dosya için kurayla belirlenir ve kimlikleri gizlidir; davanın taraflarıyla ve taraf partilerle bağı olan kimse heyette yer almaz. Daire kararı onaylar ya da bozar. Görevini yapmayan üyenin yerine kurayla yenisi gelir; 24 saatte çoğunluk yoksa 24 saat ek süre verilir, sonra verilen oylara göre karar çıkar (bozma için en az 2 oy gerekir). Her davada bir kez başvurulabilir.</p>'+adlAlan("İtiraz gerekçen (20–1500)","adlIstGerekce","textarea")+'<button class="btn altin" id="adlIstGonder">İstinafa başvur</button>');
 adlFormBaslik(m,"İstinaf · Dava #"+id);
 m.querySelector("#adlIstGonder").onclick=()=>adlIslem(()=>API.rpc("adliye_istinaf",{p_dava:id,p_gerekce:m.querySelector("#adlIstGerekce").value}),"İstinaf başvurun alındı; dosya İstinaf Dairesine verildi.",id);
}
function adlJuriOy(id,oy){
 const n=document.getElementById("adlJuriNot");
 adlIslem(()=>API.rpc("adliye_juri_oy",{p_dava:id,p_oy:oy,p_gerekce:n?n.value:""}),"Oyun kaydedildi.",id,false);
}
/* 01.12.2026: Yüksek Mahkeme 3. üye — tarihli Meclis seçimi (adayı genel başkanlar gösterir, TBMM Başkanlığı usulüyle 4 tur) */
function adlMahkemeMeclisSecimHtml(D){
 if(!D)return '<p class="kucuk">TBMM seçer: adayları parti genel başkanları gösterir, Meclis gizli oyla 4 turda seçer.</p>';
 const s=D.secim;
 let h='';
 if(!s){
  h+='<p class="kucuk">TBMM seçer. Seçim, TBMM Başkanlığı seçiminin ertesi günü 20.00\'de yapılır; koltuk başka zaman boşalırsa 24 saat adaylıktan sonra ilk 20.00\'de.</p>';
  if(D.son&&D.son.sonuc)h+='<p class="kucuk">Son seçim: '+e(D.son.sonuc)+'</p>';
  return h;
 }
 const aday=s.durum==="aday";
 h+='<p class="kucuk"><b>Meclis seçimi</b> · '+(aday?'Aday gösterme son: '+adlTarih(s.aday_bit)+' · ':'')+'Oylama '+adlTarih(s.oylama_bas)+' (20.00, 21.00, 22.00, 23.00 · her tur 45 dk · gizli oy)</p>';
 h+='<p class="kucuk">1. ve 2. turda üye tamsayısının üçte ikisi, 3. turda salt çoğunluk; 4. turda 3. turun ilk iki adayı arasında en çok oy alan seçilir. Adayları parti genel başkanları gösterir (parti başına bir aday).</p>';
 if(s.durum==="oylama")h+='<p class="kucuk"><b>'+s.tur_no+'. tur</b> · '+(Date.now()<new Date(s.tur_bas).getTime()?'sandık '+adlTarih(s.tur_bas)+' açılır':'sandık açık, bitiş '+adlTarih(s.tur_bit))+(s.gerek?' · seçilmek için '+s.gerek+' oy':' · en çok oy alan seçilir')+'</p>';
 const ac=s.durum==="oylama"&&Date.now()>=new Date(s.tur_bas).getTime()&&Date.now()<new Date(s.tur_bit).getTime();
 h+=(s.adaylar||[]).map(a=>'<div class="liste-satir"><div class="orta"><b'+(a.elendi?' style="opacity:.55;text-decoration:line-through"':'')+'>'+e(a.ad||a.kad)+'</b> <span class="kucuk">'+e(a.parti?a.parti.kisa:'')+' adayı'+(a.elendi?' · elendi':'')+'</span></div>'
  +(ac&&D.vekil_miyim&&!s.oyum&&!a.elendi?'<button class="rozet altin" onclick="adlMeclisOyModal(3,\''+e(a.kad)+'\')">Oy ver</button>':'')+'</div>').join('')
  || '<p class="kucuk">Henüz aday gösterilmedi.</p>';
 if(s.durum==="oylama"&&s.oyum)h+='<p class="kucuk iyi">Bu turda oyunu kullandın (gizli).</p>';
 (s.turlar||[]).forEach(t=>{h+='<p class="kucuk">'+t.tur+'. tur (gereken '+(t.gerek||'en çok oy')+', katılım '+t.katilim+'): '+(t.sonuc||[]).map(x=>e(x.kad)+' '+x.oy).join(' · ')+'</p>';});
 if(aday)(D.gb_partilerim||[]).forEach(p=>{h+='<button class="btn ikinci" onclick="adlMahkemeAdayGosterModal('+p.id+')">'+e(p.kisa||p.ad)+' adına aday '+(p.aday?'değiştir ('+e(p.aday)+')':'göster')+'</button>';});
 return h;
}
function adlMahkemeAdayGosterModal(parti){
 const D=ADL.mms||{},p=(D.gb_partilerim||[]).find(x=>x.id===parti)||{},liste=D.uygun_adaylar||[];
 const m=modal('<p class="alt">Partin adına Yüksek Mahkeme 3. üyeliğine bir aday göster. Aday partisiz ve makamsız olmalı, mahkeme adaylığını kendi hesabından kabul etmiş olmalı. Aynı kişiyi iki parti gösteremez. Süre bitene kadar değiştirebilirsin.</p>'
  +(liste.length?'<div class="alan"><label>Aday</label><select id="adlMmsAday">'+liste.map(k=>'<option value="'+e(k)+'"'+(k===p.aday?' selected':'')+'>'+e(k)+'</option>').join('')+'</select></div>'
    :'<p class="kucuk">Şu an adaylığı kabul etmiş uygun oyuncu yok.</p>')
  +(liste.length?'<button class="btn altin" id="adlMmsGonder">Adayı göster</button>':'')
  +(p.aday?'<button class="btn ikinci" id="adlMmsGeri">Adaylığı geri çek</button>':''));
 adlFormBaslik(m,"Yüksek Mahkeme adayı"+(p.ad?' · '+p.ad:''));
 const gonder=async kad=>{try{await API.rpc("mahkeme_meclis_aday_goster",{p_parti:parti,p_kad:kad});modalKapat();toast(kad?"Adayınız Meclis'e bildirildi.":"Adaylık geri çekildi.");await adliyeEkrani();}catch(err){toast(hataCevir(err.message),true);}};
 const g=m.querySelector("#adlMmsGonder");if(g)g.onclick=()=>gonder(m.querySelector("#adlMmsAday").value);
 const r=m.querySelector("#adlMmsGeri");if(r)r.onclick=()=>gonder("");
}
async function adlMeclisOyModal(sira,kad){
 if(sira!==3)return toast("TBMM yalnız 3. üyeyi seçer.",true);
 if(!kad)return toast("Adayın yanındaki \"Oy ver\" düğmesini kullan.",true);
 if(typeof onayla==="function"&&!await onayla("Gizli oy","Yüksek Mahkeme 3. üye seçiminde oyunu <b>"+e(kad)+"</b> adına kullanacaksın. Oy gizlidir ve bu turda geri alınamaz.","Oyu kullan"))return;
 try{await API.rpc("mahkeme_meclis_oy",{p_sira:3,p_kad:kad});toast("Oyun sandıkta.");await adliyeEkrani();}
 catch(err){toast(hataCevir(err.message),true);}
}
function adlAzilModal(sira){
 if(sira===3)return toast("3. üye Adalet Bakanıdır; görev değişimi bakanlık üzerinden yapılır.",true);
 const m=modal('<p class="alt">Görevden alma için 48 saat içinde aktif milletvekillerinin 3/5\'i kabul oyu vermelidir. Teklifin kamuya açıktır.</p>'+adlAlan("Gerekçe (20–1000)","adlAzilGerekce","textarea")+'<button class="btn tehlike" id="adlAzilGonder">Teklifi Meclis\'e sun</button>');
 adlFormBaslik(m,"Yüksek Mahkeme "+sira+". üye · Görevden alma");
 m.querySelector("#adlAzilGonder").onclick=()=>adlIslem(()=>API.rpc("mahkeme_azil_teklif",{p_sira:sira,p_gerekce:m.querySelector("#adlAzilGerekce").value}),"Görevden alma teklifi Meclis'te oylamaya açıldı.");
}
// 20.12.2026 · Tarafsızlık incelemesi (Anayasa m.147 gibi): her oyuncu ihbar eder, savunma 24 saat, kararı öteki üyeler 48 saatte gizli oyla verir; CB'nin yetkisi yok.
function adlSorusturmaHtml(M){
 if(!M||!Array.isArray(M.sorusturmalar))return '';
 const L=M.sorusturmalar,simdi=Date.now();
 const koltuk=s=>s===1?'Mahkeme başkanı':s+'. üye';
 const durumAd={acik:'Sürüyor',gorevden_alindi:'Üyeliği sona erdi',uyari:'Uyarı verildi',kapatildi:'İhbar reddedildi',dustu:'Düştü'};
 const oyAd={gorevden_al:'Görevden al',uyari:'Uyarı',kapat:'Reddet'};
 let h='<div class="kart"><h3>Tarafsızlık incelemeleri</h3>'
  +'<p class="alt">Gerçekteki gibi Yüksek Mahkeme üyesini Cumhurbaşkanı görevden alamaz. Her oyuncu (7 günlük hesap) tarafsızlığını yitiren bir üye hakkında ihbarda bulunabilir. Üye 24 saat içinde savunma verir. Ardından Mahkeme\'nin öteki üyeleri 48 saat içinde gizli oy kullanır. Görevden alma için üye tamsayısının salt çoğunluğu gerekir'+(M.ym_tamsayi?' ('+(+M.ym_tamsayi)+' koltukta '+(+M.ym_gerekli)+' oy)':'')+'. Verilen bir mahkeme kararı ihbar gerekçesi olamaz. Mahkemede süren davası olan kişi ihbar edemez. Üyeliği sona eren kişi 14 gün yargıç olamaz, boşalan koltuğu kendi kaynağı doldurur.</p>'
  +(M.sorusturma_acabilir?'<button class="btn tehlike" onclick="adlSorusturmaAcModal()">İhbarda bulun</button>':(M.ihbar_engel?'<p class="kucuk">'+e(M.ihbar_engel)+'</p>':''));
 if(!L.length)h+='<p class="kucuk">Son 14 günde inceleme yok.</p>';
 h+=L.map(s=>{
  const acik=s.durum==='acik',savSure=!s.savunma&&new Date(s.savunma_son).getTime()>simdi;
  return '<div class="liste-satir" style="align-items:flex-start"><div class="orta">'
   +'<div class="kucuk">#'+e(s.id)+' · '+e(koltuk(s.sira))+' · '+adlTarih(s.bas)+'</div>'
   +'<b>'+e(s.uye)+'</b> <span class="rozet'+(acik?' altin':'')+'">'+e(durumAd[s.durum]||s.durum)+'</span>'
   +'<div class="kucuk">İhbar eden: '+e(s.acan_unvan)+' '+e(s.acan)+'</div>'
   +'<p class="kucuk"><b>Gerekçe:</b> '+e(s.gerekce)+'</p>'
   +(s.deliller?'<p class="kucuk"><b>Deliller:</b> '+e(s.deliller)+'</p>':'')
   +(s.savunma?'<p class="kucuk"><b>Savunma:</b> '+e(s.savunma)+'</p>'
     :acik?(savSure?'<p class="kucuk">Savunma bekleniyor · son: '+adlTarih(s.savunma_son)+'</p>':'<p class="kucuk">Üye süresinde savunma vermedi.</p>'):'')
   +(acik&&(s.oylama_acik||s.karar_verilebilir)?'<p class="kucuk">Üyelerin gizli oylaması sürüyor · '+(+s.oy_sayisi||0)+'/'+(+s.secmen||0)+' oy · son: '+adlTarih(s.karar_son)+'</p>':'')
   +(s.oyum?'<p class="kucuk">Oyun: <b>'+e(oyAd[s.oyum]||s.oyum)+'</b></p>':'')
   +(!acik?'<p class="kucuk"><b>Karar'+(s.karar_veren?' · '+e(s.karar_veren):' · Yüksek Mahkeme')+':</b> '+e(s.karar_gerekce||'')+'</p>':'')
   +(acik&&s.benim&&savSure?'<button class="btn altin" onclick="adlSorusturmaSavunmaModal('+(+s.id)+')">Savunmanı yaz</button>':'')
   +(acik&&(s.oy_verebilir||s.karar_verilebilir)?'<button class="btn altin" onclick="adlSorusturmaKararModal('+(+s.id)+')">Gizli oyunu kullan</button>':'')
   +'</div></div>';
 }).join('');
 return h+'</div>';
}
function adlSorusturmaAcModal(sira){
 const U=((ADL.mahkeme&&ADL.mahkeme.uyeler)||[]).filter(u=>u.kad&&!u.benim);
 if(!U.length)return toast("İhbar edilebilecek üye yok.",true);
 const secili=U.some(u=>+u.sira===+sira)?+sira:+U[0].sira;
 const m=modal('<p class="alt">İhbar herkese açıktır. Üye 24 saat içinde savunma verir, kararı Mahkeme\'nin öteki üyeleri gizli oyla verir. Verdiği bir mahkeme kararı yüzünden ihbarda bulunulamaz; yalnız tarafsızlığı bozan davranışlar (ör. Cumhurbaşkanı olmayana "Cumhurbaşkanım" demek).</p>'
  +'<div class="alan"><label>Üye</label><select id="adlSrUye">'+U.map(u=>'<option value="'+(+u.sira)+'"'+(+u.sira===secili?' selected':'')+'>'+e(u.kad)+' · '+(u.sira===1?'Mahkeme başkanı':u.sira+'. üye')+'</option>').join('')+'</select></div>'
  +adlAlan("Gerekçe (en az 30 karakter)","adlSrGerekce","textarea","Hangi davranış tarafsızlığı bozdu?")
  +adlAlan("Deliller (isteğe bağlı)","adlSrDelil","textarea","Ne zaman, nerede yazıldı / yapıldı?")
  +'<button class="btn tehlike" id="adlSrGonder">İhbarı gönder</button>');
 adlFormBaslik(m,"Tarafsızlık ihbarı");
 m.querySelector("#adlSrGonder").onclick=()=>adlIslem(()=>API.rpc("ym_sorusturma_ac",{p_sira:+m.querySelector("#adlSrUye").value,p_gerekce:m.querySelector("#adlSrGerekce").value,p_deliller:m.querySelector("#adlSrDelil").value}),"İhbar alındı; üyeye savunma için 24 saat verildi.");
}
// 18.12.2026: Devlet › Makamım'daki kısayol kartı. Mahkeme bilgisini tazeler, pencereyi Mahkeme başkanı seçili açar.
async function adlSorusturmaKisayol(sira){
 try{
  const M=await API.rpc("adliye_mahkeme");
  ADL={...ADL,mahkeme:M};
  if(!M||!M.sorusturma_acabilir)return toast(M&&M.ihbar_engel?M.ihbar_engel:"Şu an ihbarda bulunamazsın.",true);
  adlSorusturmaAcModal(sira||1);
 }catch(err){toast(hataCevir(err.message),true);}
}
function adlSorusturmaSavunmaModal(id){
 const m=modal('<p class="alt">Savunman herkese açık olarak yayımlanır; kararı Mahkeme\'nin öteki üyeleri verir. Bir kez verilebilir.</p>'+adlAlan("Savunma (en az 20 karakter)","adlSrSavunma","textarea")+'<button class="btn altin" id="adlSrSavGonder">Savunmayı gönder</button>');
 adlFormBaslik(m,"Soruşturma #"+id+" · Savunma");
 m.querySelector("#adlSrSavGonder").onclick=()=>adlIslem(()=>API.rpc("ym_sorusturma_savunma",{p_id:id,p_metin:m.querySelector("#adlSrSavunma").value}),"Savunman yayımlandı; üyelerin oylaması başlıyor.");
}
function adlSorusturmaKararModal(id){
 const M=ADL.mahkeme||{};
 const m=modal('<p class="alt">Oyun gizlidir; yalnız toplam sonuç yayımlanır. Bir kez oy kullanabilirsin. Görevden alma için '+(+M.ym_gerekli||2)+' oy gerekir. Verdiği kararlar değil, yalnız tarafsızlığı bozan davranışı değerlendir.</p>'
  +'<div class="alan"><label>Oyun</label><select id="adlSrKarar"><option value="kapat">İhbarı reddet (görevine devam)</option><option value="uyari">Uyarı ver (görevine devam)</option><option value="gorevden_al">Üyeliğini sona erdir</option></select></div>'
  +adlAlan("Not (isteğe bağlı, yayımlanmaz)","adlSrKararGerekce","textarea")
  +'<button class="btn tehlike" id="adlSrKararGonder">Oyumu kullan</button>');
 adlFormBaslik(m,"İnceleme #"+id+" · Gizli oy");
 m.querySelector("#adlSrKararGonder").onclick=()=>{
  const k=m.querySelector("#adlSrKarar").value;
  if(k==="gorevden_al"&&!confirm("Bu üyenin üyeliğinin sona ermesi yönünde oy vermek istediğine emin misin?"))return;
  adlIslem(()=>API.rpc("ym_sorusturma_karar",{p_id:id,p_karar:k,p_gerekce:m.querySelector("#adlSrKararGerekce").value}),"Gizli oyun kaydedildi.");
 };
}
function adlAzilOy(id,oy){adlIslem(()=>API.rpc("mahkeme_azil_oy",{p_id:id,p_oy:oy}),"Oyun kaydedildi.",null,false);}

const AYM_DURUM={acik:"İnceleniyor",iptal:"Kanun iptal edildi",ret:"Başvuru reddedildi",dustu:"Süre doldu, düştü"};
function adlAymHtml(M){
 const liste=(M.aym||[]);
 return '<div class="kart"><h3>Anayasa Mahkemesi</h3><p class="alt">Meclis\'te milletvekili olan bir partinin genel başkanı, son '+e(M.ayar.aym_gun)+' günde yürürlüğe giren bir kanunun iptali için başvurabilir. Kanun sahibi 6 saat içinde görüş bildirir; Yüksek Mahkeme oy çokluğuyla karar verir. İptal edilen kanunun etkisi geri alınır.</p>'
  +(M.aym_kanunlar&&M.aym_kanunlar.length?'<button class="btn altin" onclick="adlAymBasvurModal()">Kanun için iptal başvurusu yap</button>':'')
  +liste.map(b=>'<div class="liste-satir" style="align-items:flex-start"><div class="orta"><b>'+(b.kanun_no?e(b.kanun_no)+' sayılı ':'')+e(b.kanun)+'</b>'
    +'<div class="kucuk">'+e(b.parti)+' · '+e(b.basvuran)+' · '+adlTarih(b.bas)+' · <b>'+e(AYM_DURUM[b.durum]||b.durum)+'</b></div>'
    +'<p class="kucuk" style="white-space:pre-wrap">Başvuru: '+e(b.gerekce)+'</p>'
    +(b.gorus?'<p class="kucuk" style="white-space:pre-wrap">Kanun sahibinin görüşü ('+e(b.gorus_veren)+'): '+e(b.gorus)+'</p>':'')
    +(b.karar_gerekce?'<p class="kucuk" style="white-space:pre-wrap">Karar ('+e(b.hakim||'mahkeme')+'): '+e(b.karar_gerekce)+'</p>':'')
    +(b.oylar?b.oylar.map(o=>'<div class="kucuk">• '+e(o.uye)+': '+e(o.karar==="iptal"?"iptal":"ret")+'</div>').join(''):'')
    +(b.durum==="acik"?'<div class="kucuk">'+b.oy_sayi+' üye oy verdi · son '+adlTarih(b.karar_son)+'</div>':'')
    +(b.gorus_verebilirim&&!b.gorus?'<button class="btn ikinci" onclick="adlAymGorusModal('+b.id+')">Görüş bildir</button>':'')
    +(b.durum==="acik"&&M.uye_miyim?'<button class="btn ikinci" onclick="adlAymOyModal('+b.id+')">'+(b.oyum?'Oyumu değiştir':'Oyumu ver')+'</button>':'')
    +'</div></div>').join('')
  +(!liste.length?'<p class="alt">Henüz başvuru yok.</p>':'')+'</div>';
}
function adlAymBasvurModal(){
 const k=(ADL.mahkeme&&ADL.mahkeme.aym_kanunlar)||[];
 const m=modal('<div class="alan"><label>Kanun</label><select id="aymKanun">'+k.map(x=>'<option value="'+x.id+'">'+(x.no?e(x.no)+' sayılı ':'')+e(x.baslik)+'</option>').join('')+'</select></div>'
  +adlAlan("Anayasaya aykırılık gerekçesi (30–2000)","aymGerekce","textarea")+'<button class="btn altin" id="aymGonder">Başvuruyu yap</button>');
 adlFormBaslik(m,"Anayasa Mahkemesi başvurusu");
 m.querySelector("#aymGonder").onclick=()=>adlIslem(()=>API.rpc("aym_basvur",{p_kanun:Number(m.querySelector("#aymKanun").value),p_gerekce:m.querySelector("#aymGerekce").value}),"Başvurun Anayasa Mahkemesine ulaştı.");
}
function adlAymGorusModal(id){
 const m=modal(adlAlan("Kanunu savunan görüşün (20–2000)","aymGorus","textarea")+'<button class="btn altin" id="aymGorusGonder">Görüşü sun</button>');
 adlFormBaslik(m,"Anayasa Mahkemesi · görüş");
 m.querySelector("#aymGorusGonder").onclick=()=>adlIslem(()=>API.rpc("aym_gorus",{p_id:id,p_metin:m.querySelector("#aymGorus").value}),"Görüşün dosyaya eklendi.");
}
function adlAymOyModal(id){
 const m=modal('<div class="alan"><label>Oyun</label><select id="aymKarar"><option value="ret">Başvuruyu reddet (kanun kalsın)</option><option value="iptal">Kanunu iptal et</option></select></div>'
  +adlAlan("Gerekçeli oy (20–2000)","aymOyGerekce","textarea")+'<button class="btn altin" id="aymOyGonder">Oyumu ver</button>');
 adlFormBaslik(m,"Anayasa Mahkemesi · oy");
 m.querySelector("#aymOyGonder").onclick=()=>adlIslem(()=>API.rpc("aym_oy_ver",{p_id:id,p_karar:m.querySelector("#aymKarar").value,p_gerekce:m.querySelector("#aymOyGerekce").value}),"Oyun kaydedildi.");
}


/* 09.11.2026 · Kesinleşen mahkeme kararı → Bakan fezlekesi → Cumhurbaşkanı incelemesi.
   Canlı dış modülde ve derlenmiş kaynakta aynı kod kullanılabilir. */
(function(){
 "use strict";
 if(window.SO_BAKAN_FEZLEKE_V1)return;
 if(typeof window.adliyeHtml!=="function"||typeof API==="undefined")return;
 window.SO_BAKAN_FEZLEKE_V1=true;
 function kac(x){return String(x==null?"":x).replace(/[&<>"']/g,function(c){return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c];});}
 function gun(x){try{return x?new Date(x).toLocaleString("tr-TR"):"—";}catch(_){return "—";}}
 function durum(x){return ({bekliyor:"Cumhurbaşkanlığı incelemesinde",gorevden_alindi:"Bakan görevden alındı",gorevde_tutuldu:"Bakan görevde tutuldu",gorev_sona_erdi:"Görev süresi sona erdi"})[x]||x;}
 var eski=window.adliyeHtml;
 window.adliyeHtml=async function(){
   var ana=await eski.apply(this,arguments),veri;
   try{veri=await API.rpc("bakan_fezleke_listesi");}catch(err){console.warn("Bakan fezlekeleri okunamadı",err);return ana;}
   var dosyalar=Array.isArray(veri&&veri.dosyalar)?veri.dosyalar:[];
   if(!dosyalar.length&&!veri.cb_miyim)return ana;
   var h='<section class="kart" aria-label="Cumhurbaşkanlığı bakan fezlekeleri"><h3>⚖️ Bakan Fezlekeleri · Cumhurbaşkanlığı</h3>'
    +'<p class="alt">Mahkemenin <b>kesinleşmiş</b> kararı sonrası düzenlenen fezlekeler burada incelenir. Fezleke tek başına bakanı görevden almaz.</p>'
    +(veri.cb_miyim?'<p class="alt">İşlem bekleyen: <b>'+Number(veri.bekleyen||0)+'</b></p>':'');
   if(!dosyalar.length)h+='<p class="alt">Bekleyen fezleke bulunmuyor.</p>';
   dosyalar.forEach(function(f){
     h+='<article class="kart" style="margin-top:12px;padding:14px;overflow-wrap:anywhere">'
       +'<b>Fezleke #'+Number(f.id)+' · '+kac(f.bakan)+'</b>'
       +'<div class="kucuk">'+kac(f.bakanlik)+' · Dava #'+Number(f.dava_id)+'</div>'
       +'<div class="kucuk">'+kac(durum(f.durum))+' · '+kac(gun(f.iletilme))+'</div>'
       +'<div class="kucuk"><b>Mahkeme kararı:</b> '+kac(f.karar)+' · '+kac(f.mahkeme_gerekce)+'</div>'
       +(f.cb_gerekce?'<p class="alt"><b>Cumhurbaşkanlığı gerekçesi:</b> '+kac(f.cb_gerekce)+'</p>':'')
       +'<button class="btn ikinci" style="width:100%;min-height:44px;margin-top:10px" onclick="adliyeDosya('+Number(f.dava_id)+')">Mahkeme dosyasını aç</button>'
       +(f.islem_yapabilirim
          ?'<button class="btn tehlike" style="width:100%;min-height:44px;margin-top:8px" onclick="bakanFezlekeKarar('+Number(f.id)+',\'gorevden_al\')">Bakanı görevden al</button>'
           +'<button class="btn ikinci" style="width:100%;min-height:44px;margin-top:8px" onclick="bakanFezlekeKarar('+Number(f.id)+',\'gorevde_tut\')">Görevde tut</button>'
          :'')+'</article>';
   });
   return h+'</section>'+ana;
 };
 window.bakanFezlekeKarar=function(id,karar){
   if(karar!=="gorevden_al"&&karar!=="gorevde_tut")return;
   var bas=karar==="gorevden_al"?"Bakanı görevden al":"Bakanı görevde tut";
   var m=modal('<div class="alan" style="display:block;width:100%;max-width:100%;box-sizing:border-box">'
      +'<label for="bfGerekce" style="display:block;font-size:15px;margin-bottom:8px">Cumhurbaşkanlığı karar gerekçesi</label>'
      +'<textarea id="bfGerekce" rows="5" minlength="20" maxlength="3000" placeholder="Mahkeme kararını değerlendirip gerekçenizi yazın..." style="display:block;width:100%;min-width:0;box-sizing:border-box;font-size:16px;line-height:1.5;background:#17233b;color:#fff;border:1px solid #778bad;border-radius:9px;padding:12px"></textarea>'
      +'</div><p class="alt">Bu karar resmi oyuna kaydedilir ve ilgili bakana bildirilir.</p>'
      +'<button class="btn altin" id="bfKaydet" style="width:100%;min-height:48px">'+bas+'</button>');
   if(typeof adlFormBaslik==="function")adlFormBaslik(m,"Fezleke #"+id+" · "+bas);
   m.querySelector("#bfKaydet").onclick=async function(){
     var g=m.querySelector("#bfGerekce").value.trim();
     if(g.length<20){toast("Gerekçe en az 20 karakter olmalıdır.",true);return;}
     if(typeof onayla==="function"&&!await onayla("Fezleke kararı",bas+" kararı verilsin mi?","Kararı onayla",true))return;
     var btn=m.querySelector("#bfKaydet");btn.disabled=true;
     try{
       await API.rpc("bakan_fezleke_karar",{p_id:id,p_karar:karar,p_gerekce:g});
       modalKapat();
       toast(karar==="gorevden_al"?"Bakan görevden alındı.":"Bakanın görevde kalması kararlaştırıldı.");
       if(typeof adliyeEkrani==="function")await adliyeEkrani();
     }catch(err){toast(typeof hataCevir==="function"?hataCevir(err.message):String(err.message||err),true);btn.disabled=false;}
   };
 };
})();
