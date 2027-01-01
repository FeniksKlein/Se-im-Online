// www/index.html + veri.js → dist/index.html (tek dosya)
const fs=require('fs'), path=require('path');
const kok=path.join(__dirname,'..');
let html=fs.readFileSync(path.join(kok,'www/index.html'),'utf8');
const veri=fs.readFileSync(path.join(kok,'www/veri.js'),'utf8');
html=html.replace('<script src="veri.js"></script>',()=>'<script>'+veri+'</script>');
html=html.replace('<script src="basin.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www/basin.js'),'utf8')+'</script>');
html=html.replace('<script src="piyasa.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www/piyasa.js'),'utf8')+'</script>');
html=html.replace('<script src="siyasi_hayat.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www/siyasi_hayat.js'),'utf8')+'</script>');
// Ayrı modüller tek dosyaya gömülür (sıra önemli değildir; hepsi global fonksiyon tanımlar)
for (const m of ['parti_yasam.js','parti_isbirligi.js','aday_sirket_ek.js','parti_kimlik_ek.js','otomatik_gazete.js'])
  html=html.replace(`<script src="${m}"></script>`,()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script>');
// Yazı tipi: yazi/ klasöründeki WOFF dosyaları base64 olarak gömülür (internetsiz çalışır)
const yazi=(dosya,kalinlik)=>`@font-face{font-family:"Kurul Display";font-style:normal;font-weight:${kalinlik};font-display:swap;src:url(data:font/woff;base64,${fs.readFileSync(path.join(kok,'www/yazi',dosya)).toString('base64')}) format("woff")}`;
html=html.replace('/*YAZITIPI*/',()=>yazi('kurul-regular.woff',400)+yazi('kurul-bold.woff',700));
for (const m of ['canli_sinyal.js','arayuz.js','sivil_toplum.js','kurucu_ideoloji.js','ekonomi_vitrin.js','emlak_vitrin.js','toplum_ek.js','gorevler.js','halka_arz.js','adliye.js','avukatlik.js','baro.js','avukat_zorunlu.js','canli_ek.js','secim_detay_sonuclar.js','cimer_ek.js','ekonomi_pazar.js','is_dunyasi.js','ekonomi_borsa.js','ekonomi_kurumlar.js','ajans.js','guvenlik.js','banka_kredi_icra.js','banka_kredi_masasi.js','belediye_sehir.js','yonetim.js','banka_kredi_masasi.js','belediye_ruhsatlar.js','menu_sade.js','ek_isler.js','dernek_faaliyet.js','sirket_operasyon_merkezi.js','sirket_tum_turler.js','ekonomi3.js','oyuncu_arama.js','cb_yrd.js','siyaset_merkezi.js','gorunum_cila.js','yonetici_kontrol.js','mobil_yerel.js','magaza.js','uzaktan_kontrol.js','bildirim_merkezi.js'])
  html=html.replace(`<script src="${m}"></script>`,()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script>');
// Eski kaynak şablonunda cb_yrd.js etiketi bulunmasa da uygulama paketi yeni masayı içersin.
if (!html.includes('cbYrdDosyaAc')) html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','cb_yrd.js'),'utf8')+'</script></body>');
// Yeni ekonomi arayuzunu tek dosyalik iOS/Android paketine gom; internetten ek JS istemesin.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','uc_ekonomi_yeni.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ihale_ilan_panosu.js'),'utf8')+'</script></body>');
// Ortak sermayeli kurulus ve hisse devirleri mobil pakete gomulur.
html=html.replace('<script src="ortak_sirketler.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ortak_sirketler.js'),'utf8')+'</script>');
// Yeni mulk sigortasi da uygulama paketinde calisir.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sigorta_afet.js'),'utf8')+'</script></body>');
// NPC isletmeleri ve sirket pazari tek dosyalik iOS/Android paketine dahildir.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','npc_isletmeler.js'),'utf8')+'</script></body>');
// Eski kart/POS modülü: şirket POS ekranı (kartPosEkrani, posBankaEkrani) için; Bankacılık 2.0'dan ÖNCE yüklenir ki çakışan adları 2.0 kazansın.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kart_bankacilik.js'),'utf8')+'</script></body>');
// Bankacılık 2.0 (Mobil Şube, Banka Genel Müdürlüğü, kasa gizliliği) mobil pakete gömülür.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','bankacilik.js'),'utf8')+'</script></body>');
// Ülke Kriz Merkezi (Gündem kartı ve karar ekranı) web ve mobil pakete gömülür.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kriz_merkezi.js'),'utf8')+'</script></body>');
// İlan Meydanı (oyuncudan oyuncuya ev, dükkân, arsa, şirket ve hisse ilanları) web ve mobil pakete gömülür.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ilan_meydani.js'),'utf8')+'</script></body>');
html=html.replace('<script src="kamu_20261022.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kamu_20261022.js'),'utf8')+'</script>');
// Gündem, basın-yayın, kitaplar ve makamlar için kaynakla eşit mobil menü düzeni.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','gundem_yayin_makam.js'),'utf8')+'</script></body>');
// Kitap vitrini, en çok satanlar, kitaplığı ve güvenli satın almayı çevrimdışı paket koduna ekle.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kitap_vitrini.js'),'utf8')+'</script></body>');
// Bankacilik ve sirket kârı tercihlerinin web ve mobil paketlerde aynı olması için göm.
html=html.replace('<script src="hesap_duzeltmeleri_20261025.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','hesap_duzeltmeleri_20261025.js'),'utf8')+'</script>');
// Kuyumcu ve doviz ofisi; web/mobil icin ortak dahili modül.
html=html.replace('<script src="meslek_carsi.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meslek_carsi.js'),'utf8')+'</script>');
// Kuyumcu ve doviz ofisi: web ve mobil paket ayni ekranlari kullansin.
html=html.replace('<script src="meslek_dukkan.js"></script>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meslek_dukkan.js'),'utf8')+'</script>');
// Yeni ust sekmeli Ekonomi merkezi en son kurulur: eski uzun menunun uzerine yazilamaz.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','menu_merkezleri.js'),'utf8')+'</script></body>');
// Premium Ekonomi: ekranlar ve Mobil Şube birlikteliği (eklentiyi en son yükle).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','premium_ekonomi.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','yatirim_kasasi.js'),'utf8')+'</script></body>');
// Şirket tek merkez, çek/bankacılık merkezi ve Şirketlerim gelir raporu (docs/*.js artık yüklenmediği için pakete gömülür).
for (const m of ['cb_toren_2215.js','cb_kampanya.js','yatirim_pazari.js','sirket_tek_merkez.js','cek_merkezi.js','ekonomi_menu_onarim.js','muzayede.js','kursu.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// 27.10.2026: Bakanlık masası + devlet bütçesi + bakanlık etkinlikleri, cüzdan hareketleri, şirket inceleme raporu (premium katmandan önce).
for (const m of ['sirket_raporu.js','cuzdan_hareketleri.js','bakanlik_masasi.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// Premium arayüz katmanı: 5'li alt menü + Menü çekmecesi, bölüm kurum kartları, kimlik kartı (en son yüklenir).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','premium_arayuz.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','rekabet.js'),'utf8')+'</script></body>');
// 30.10.2026: Mesajlar (Sohbet yeniden tasarımı) en son yüklenir: eski sohbet ekranlarının yerine geçer.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sohbet_tasarim.js'),'utf8')+'</script></body>');
// 24.11.2026: Genel Kurul söz hakkı ve konuşma sınırı (sohbet_tasarim.js kanalEkrani çağırır).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meclis_soz.js'),'utf8')+'</script></body>');
// 30.10.2026: Makam kimliği ve devlet protokolü (Cumhurbaşkanlığı, Meclis, Bakanlık, Belediye, Yönetim) en son.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','makam_kurumsal.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ekonomik_denge.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','miting_bilet.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ekonomi_rehber.js'),'utf8')+'</script></body>');
// 31.10.2026: Fiyat Tarifesi (statü hakları, kuruluş bedelleri, parti kurma şartları) — ekonomik denge ve rehberden sonra.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','fiyat_tarifesi.js'),'utf8')+'</script></body>');
// 31.10.2026: Siyaset Arenası (21:00 Genel Kurul, bekleyen işler, parti hedefleri, sıralamalar, gölge kabine) — Gündem'i en son sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','siyaset_arenasi.js'),'utf8')+'</script></body>');
// 31.10.2026: Meclis sandalye dağılımı (TBMM düzeni), vekil listeleri ve milletvekili öz geçmişi.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meclis_sandalye.js'),'utf8')+'</script></body>');
// 31.10.2026: Kamu Maliyesi 2.0 — Bütçe ve Ekonomi ekranı, Varlık Fonu, Devlet bütçesi şeridi (bakanlik_masasi.js stillerini kullanır).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kamu_maliyesi.js'),'utf8')+'</script></body>');
// 31.10.2026: Kesintisiz ekran — otomatik tazeleme oyuncu yazarken/kaydırırken ekranı bozmaz. EN SONDA kalmalı (iskelet'in en dış sarması).
// 02.11.2026: İl ekonomisi (sunucu 161) — şehre göre kuruluş gideri ve müşteri yoğunluğu ekranları.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','il_ekonomisi.js'),'utf8')+'</script></body>');
// 05.11.2026: Dernekler 2.0 — sade ana sayfa (Derneklerim · Keşfet · Sokak · Yardım) ve dernek sayfası; eski sivil_toplum/dernek_faaliyet/toplum_ek ekranlarının yerine geçer.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','dernek_vitrini.js'),'utf8')+'</script></body>');
// 06.11.2026: Seçim gecesi canlı yayını (sunucu 165) — sandık sandık sayım, harita, stüdyo yorumu, yeniden izleme. secimEkrani/olayKarti/gundemEkUst'ü sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','secim_yayini.js'),'utf8')+'</script></body>');
// 07.11.2026: Afiş Stüdyosu ve Reklam Panoları (sunucu 175) — Gündem şeridi için iskeleti sarar; kesintisiz ekrandan ÖNCE yüklenir.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','reklam_panosu.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kesintisiz_ekran.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','halk_hareketleri.js'),'utf8')+'</script></body>');
// İçişleri Komuta Merkezi: güvenli oyuncu dosyaları ve görev ekranı.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','icisleri_komuta.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','icisleri_ek.js'),'utf8')+'</script></body>');
// Eski tek dosyalik kurum/dava modalinde kalan 500.000 TL istemci sinirlarini guncelle.
// Diger mali limitlere (banka, sigorta, sirket degerleri) dokunulmaz.
const _mahkemeTutarEski=[...html.matchAll(/500000|500\.000/g)];
for(let i=_mahkemeTutarEski.length-1;i>=0;i--){
 const es=_mahkemeTutarEski[i],p=es.index,cevre=html.slice(Math.max(0,p-220),Math.min(html.length,p+200));
 if(/tazminat|tazmin|hiTaz|adlTaz|adlKararTaz/i.test(cevre))
  html=html.slice(0,p)+(es[0]==='500000'?'1000000':'1.000.000')+html.slice(p+es[0].length);
}
// Mahkeme serbest tutar modulu diger dava override'larindan SONRA yuklenir.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','adliye_kurum_ceza.js'),'utf8')+'</script></body>');
// Tasarim v4 ("Gece yayini"): butun gorunum katmanlarindan SONRA yuklenir; yalniz CSS.
// 11.11.2026: Yüksek Mahkeme fezlekesi → TBMM (Adliye + Meclis › Yasama) ve borsanın ekonomiye etkisi kartı.
for (const m of ['ym_fezleke.js','mv_fezleke.js','borsa_etki.js','ortak_cari.js','sirket_finansman.js','one_cikan.js','kurum_ortak.js','ticaret_odasi.js','valilik.js','tv_kanallari.js','tv_kutunu_sec.js','gozalti_merkezi.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','tasarim_v4.js'),'utf8')+'</script></body>');
// Tasarim v5 ("Devlet Salonu"): v4'ten SONRA, en son. Emoji yerine cizgi ikon tablosu + ortak bilesen dili + hareket; yalniz gorunum.
for (const m of ['tasarim_v5_ikon.js','tasarim_v5.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// 11.11.2026: Karikatur dergileri (sayi bazli kilit, raf, bes sahne sablonu) web ve mobil derlemede.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','karikatur_dergisi.js'),'utf8')+'</script></body>');
// 16.11.2026: Aday belirleme yöntemi (ön seçim / Genel Başkan ataması) — Partiler kartı ve GB ekranı.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','aday_belirleme.js'),'utf8')+'</script></body>');
// GBY yetkileri, parti tüzüğü, il başkanlığı/il kongresi ve il yönetim kurulu (2026.11.16).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','teskilat_kongre.js'),'utf8')+'</script></body>');
// Davet merkezi (aktiflik ödülleri) + moderatör ana görevleri ve finans denetim masası (2026.11.16).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','davet_mod_merkezi.js'),'utf8')+'</script></body>');
// 20.11.2026: Yönetime Yaz — oyuncu talep (ticket) ekranı.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','yonetime_yaz.js'),'utf8')+'</script></body>');
// 18.11.2026: Moderasyon Merkezi — uzmanlık birimleri, iş kuyrukları, dört göz yaptırım, oyuncu dosyası (eski panelin yerine giriş).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','mod_merkezi.js'),'utf8')+'</script></body>');
// 18.11.2026: İfadeye çağırma ve zorla getirme (Gözaltı ve Avukat ekranına eklenir).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ifade_cagri.js'),'utf8')+'</script></body>');
// 21.11.2026: Nöbetçi hâkimlik — sevk, savunma, hâkim kararı (Gözaltı ve Avukat ekranına eklenir; ifade_cagri.js'den SONRA).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','nobetci_hakimlik.js'),'utf8')+'</script></body>');
// 18.11.2026: Bakanlık adına dava (Adliye / Bakanlık masası kısayolu).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','bakanlik_dava.js'),'utf8')+'</script></body>');
// 17.11.2026: Hukuk reformu — istinaftan iade edilen dosyada beraat yok, kesin kararlar, istinaf yargılama gideri (Adliye override'larından SONRA).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','adliye_istinaf_iade.js'),'utf8')+'</script></body>');
// Cumhurbaşkanı Bakanlık Kur/Kapat: yeni ekran mobil/tek dosyalık uygulamada da yer alır.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','bakanlik_kur_kapat.js'),'utf8')+'</script></body>');
// 23.11.2026: Kullanıcı Sözleşmesi — kayıttan önce tam metin + zorunlu onay, sunucuya onay kaydı (web ve mobil paket).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kullanici_sozlesmesi.js'),'utf8')+'</script></body>');
// 26.11.2026: Yeni oyuncu rehberi — karşılama, İlk Adımlar 2.0 (ilkAdimlarHtml'in yerine), ekran ipuçları ve ? düğmesi.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','rehber.js'),'utf8')+'</script></body>');
// 26.11.2026: Parti MYK + seçilmiş Disiplin Kurulu ekranı (partiDisiplinEkrani'nın yerine geçer) ve Adliye › Parti Disiplin İtirazları.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','parti_disiplin_kurulu.js'),'utf8')+'</script></body>');
// 26.11.2026: Kademeli Getiri kartı + Şirket › Personel + İş Hayatı (iş ilanı, başvuru, mesai) + mağazada tahmini getiri.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kademe_istihdam.js'),'utf8')+'</script></body>');
// 29.11.2026: İşçi Sendikaları — sendika kur/katıl, aylık seçim, toplu iş sözleşmesi, arabulucu, grev, eylemler, hükümetle uzlaşma.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','isci_sendika.js'),'utf8')+'</script></body>');
// 27.11.2026: Aday Vitrini (il il MV adayları, sıra, harita) + Aday Tanıtım Lansmanı (canlı salon, alkış, destek mesajı).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','aday_vitrini.js'),'utf8')+'</script></body>');
// 27.11.2026: İl Başkanlığı Masası (kurul, karar defteri, miting, stant, açıklama, kasa, genel merkez yazışması) + İl Başkanlıkları (81 il, atama/seçim yöntemi). teskilat_kongre.js'den SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','il_baskanligi_masasi.js'),'utf8')+'</script></body>');
// 27.11.2026: Mağaza Paketi 2 — vitrin/manşet, plaka, mazbata, kutlama, kongre, lansman sahnesi, genel merkez, destekçi duvarı (magaza.js'ten SONRA, en sonda).
// 27.11.2026: Parti Genel Merkezleri — bina (örgüt gücü), inşaat fonu (oyuncu bağışı + mağaza katkısı), Genel Merkez paneli. magaza_paket2.js'ten ÖNCE.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','genel_merkez.js'),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','magaza_paket2.js'),'utf8')+'</script></body>');
// 30.11.2026: Hukuk Büroları — büro paneli (kasa, prim, avukatlar), kurumsal danışmanlık, sıralamalar, dava dosyasında zorunlu temsil. avukat_zorunlu.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','hukuk_burolari.js'),'utf8')+'</script></body>');
// 28.11.2026: Sandık — Gündem'deki Sandık düğmesi + bütün seçimlerin tek paneli (oy, takvim, başvuru, sonuç, bilgiler). secimEkrani'nı sarar; EN SONDA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sandik.js'),'utf8')+'</script></body>');
// 01.12.2026: Parti adı/rengi üye oylaması (parti_kimlik_*) — partiDetay'ı sarar; parti_sekmeler.js'ten ÖNCE.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','parti_ad_renk.js'),'utf8')+'</script></body>');
// 01.12.2026: Parti sayfası sekmeleri (Genel · Adaylar · Üyeler) — partiDetay'ı en dıştan sarar; sandik.js'ten de SONRA, EN SONDA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','parti_sekmeler.js'),'utf8')+'</script></body>');
// 01.12.2026: Cumhurbaşkanı adayı mitingleri + otobüs (cb_miting_*); siyaset_merkezi.js ve cb_kampanya.js'ten SONRA (mitingOtobusAc, cbKampanyaMitingAc'ı değiştirir).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','cb_miting.js'),'utf8')+'</script></body>');
// 27.11.2026: TBMM Genel Kurul salonu (canlı birleşim, kürsü, tutanak, oylama, Başkanlık) + Meclis çalışmaları merkezi
// (komisyonlar, soru önergesi, genel görüşme, Meclis araştırması, dilekçe, halk buluşması, vekil karnesi). sohbet_tasarim/meclis_sandalye'den SONRA.
for (const m of ['tbmm_salon.js','tbmm_merkez.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// 02.12.2026: Milletvekili ara seçimi — Gündem kartı, il seçerek başvuru, genel başkan sıralama masası, kesin listeler (ara_mv_*). sandik.js'ten SONRA (sandikGundemHtml'i sarar).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ara_secim.js'),'utf8')+'</script></body>');
// 25.12.2026: Adaylık teklifleri (aday_teklif_*) — Partiler ve Aday belirleme ekranındaki düğme; aday_belirleme.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','aday_teklif.js'),'utf8')+'</script></body>');
// 02.12.2026: Hükümet Sözcüsü (hukumet_sozcu_*) — hukumetHtml'i sarar, kartı Kabine'nin üstüne koyar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','hukumet_sozcu.js'),'utf8')+'</script></body>');
// 03.12.2026: Cumhurbaşkanlığı Sözcüsü (cb_sozcu_*) — hukumet_sozcu.js'ten SONRA; kartı Hükümet Sözcüsü kartının üstüne koyar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','cb_sozcu.js'),'utf8')+'</script></body>');
// 03.12.2026: UYAP Avukat Portalı + Bakanlık Hukuk Müşavirliği (uyap_portal, bakanlik_hukuk_panel). hukuk_burolari.js ve bakanlik_dava.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','uyap.js'),'utf8')+'</script></body>');
// 02.12.2026: Yardım Merkezi ("Nasıl yapılır?": soru ara, adım adım cevap, "Beni oraya götür") + Sade Gündem (yeni oyuncu görünümü). EN SONDA: Gündem'in son hâlini düzenler.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','yardim_merkezi.js'),'utf8')+'</script></body>');
// 03.12.2026: Şirket adı değiştirme (sirket_ad_*) — Şirketim › Özet'e kart; sirketTekSirketEkrani'nı en dıştan sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sirket_ad_degis.js'),'utf8')+'</script></body>');
// 04.12.2026: Öğretici — ışıklı tur (SO_ISIK), ekran karşılamaları ve "Oyunu öğren" görev zinciri (ogretici_durum). EN SONDA: rehber.js ve yardim_merkezi.js'ten sonra.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ogretici.js'),'utf8')+'</script></body>');
// 06.12.2026: Mağaza mal alma ekranı (türe göre, satıcılar ucuzdan pahalıya) + derneğe bağış görünürlüğü. EN SONDA (tcWholesale, stkBagisModal'ı değiştirir).
for (const m of ['tedarik_secici.js','dernek_bagis.js'])
  html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// 09.12.2026: Siyaset Yarışması (yarisma_*) — Gündem kartı + canlı eleme ekranı. sandik.js ve ara_secim.js'ten SONRA (sandikGundemHtml'i sarar).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','siyaset_yarismasi.js'),'utf8')+'</script></body>');
// 09.12.2026: Mağaza teşvik katmanı — parti sayfasında "Partine destek ol" + destek ligi, "Bizi nereden duydun?" sorusu. EN SONDA (partiDetay'ı sarar).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','magaza_tesvik.js'),'utf8')+'</script></body>');
// 09.12.2026: Sinema ve Dizi sektörü (sinema_*) — Gündem kartı + sektör ve işletme ekranları. siyaset_yarismasi.js'ten SONRA (sandikGundemHtml'i sarar).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sinema_sektoru.js'),'utf8')+'</script></body>');
// 20.12.2026: Dünya Masası — dış politika ve savunma (sistem kapalıyken oyuncuya görünmez).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','dunya_masasi.js'),'utf8')+'</script></body>');
// 09.12.2026: Müzik sektörü (muzik_*) — menü karosu + sektör ve işletme ekranları.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','muzik_sektoru.js'),'utf8')+'</script></body>');
// 09.12.2026: Vali yetkileri (vali_yetki*) — Valilik ekranına Yetkiler / Yasaklar / İlim sekmeleri.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','vali_yetkileri.js'),'utf8')+'</script></body>');
// 09.12.2026: Yatırım tesisleri (yts_*) — Menü › Hayat ve para karosu + Ekonomi › Piyasalar kutusu.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','yatirim_tesisleri.js'),'utf8')+'</script></body>');
// 09.12.2026: Hayır eserleri (hayir_*) — il başlığı şeridi (ilDetay sarılır), Menü › Hayat ve para karosu, sohbet rozeti (M2_ROZET sarılır). magaza_paket2.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','hayir_eserleri.js'),'utf8')+'</script></body>');
// 09.12.2026: Siyaset Müzesi (siyaset_muzesi) + kariyer kartı (kariyer_karti) — Menü › Siyaset, arama.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','siyaset_muzesi.js'),'utf8')+'</script></body>');
// 09.12.2026: Destekçiler Onur Listesi (destekci_onur) — Gündem duvarı, Müze, arama.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','destekci_onur.js'),'utf8')+'</script></body>');
// 10.12.2026: Alt Menü 2.0 (alt_menu) — konu sekmeli kaydırmalı alt çubuk ve konu merkezleri.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','alt_menu.js'),'utf8')+'</script></body>');
// 29.12.2026: Meydan — yeni ana ekran (başkent görünümü, beşli alt çubuk). alt_menu.js'ten SONRA. Görseller docs/meydan/; kaynak gelistirici/meydan/OKU.md
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meydan.js'),'utf8')+'</script></body>');
// 29.12.2026: Yaşayan Meydan — şehirde canlı eylem, miting, sandık kuyruğu, yılbaşı gecesi. meydan.js'ten SONRA. Görseller Pages'ten (docs/meydan/).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meydan_canli.js'),'utf8')+'</script></body>');
// 29.12.2026: Meydan 3B — gerçek zamanlı üç boyutlu şehir. meydan_canli.js'ten SONRA. Motor ve veri Pages'ten iner (docs/meydan/3b/), pakete girmez; olmazsa bugünkü resim kalır.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meydan_3b.js'),'utf8')+'</script></body>');
// 29.12.2026: Meclis Salonu — üç boyutlu 600 koltuk, canlı kanun oylaması. tbmm_salon.js, tbmm_merkez.js ve meydan.js'ten SONRA (meclisHtml ile kanunEkrani'nı sarar). Görseller Pages'ten (docs/meclis/).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','meclis_salonu.js'),'utf8')+'</script></body>');
// 10.12.2026: Seçim sonuçları vitrini (ssv-) — Seçim sekmesinde arama kutusunun altında 24 saat canlı sayım ve resmî sonuçlar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','secim_sonuc_vitrini.js'),'utf8')+'</script></body>');
// 12.12.2026: Türkiye haritası Seçim sekmesinin içinde (shr-) — Belediye/Vekil/Gelişmişlik/Oyuncu, il kartı.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','secim_harita.js'),'utf8')+'</script></body>');
// 12.12.2026: Mağazasız ekran güncellemesi (canlı paket) — telefonda yeni ekran paketini indirir; webde hiçbir şey yapmaz. EN SONDA kalmalı.
// 14.12.2026: Teknoloji fabrikası satış rehberi + Elektronik Mağazası yerli tedarik (ticaret_duzeni.js).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','ticaret_duzeni.js'),'utf8')+'</script></body>');
// 13.12.2026: Milletvekili parti geçişi — başvuru + Genel Başkan onayı (mv_parti_basvuru*). partiyeKatil ve partiDetay'ı sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','mv_parti_basvuru.js'),'utf8')+'</script></body>');
// 16.12.2026: Afet ve Sigorta Merkezi (afet_merkezi) — şehir afetleri, makam müdahalesi, yardım fonu, işletme poliçesi 2.0.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','afet_merkezi.js'),'utf8')+'</script></body>');
// 17.12.2026: Genel anket (genel_anket_*) — Gündem'in en üstünde anket kartı + açılışta anket penceresi. sandikGundemHtml'i sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','genel_anket.js'),'utf8')+'</script></body>');
// 20.12.2026: Adliye delil dosyası (adliye_delil_*) — dava ekranında Delil dosyası kartı; sohbet/Kürsü'de "Davaya delil olarak ekle". adliyeDosya'yı sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','adliye_delil.js'),'utf8')+'</script></body>');
// 21.12.2026: Parti logosu (parti_logo_*) — 'logo/…' amblemini her yerde resim olarak çizer; GB logo yükler, moderatör onaylar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','parti_logo.js'),'utf8')+'</script></body>');
// 21.12.2026: Parti sosyal medya hesapları (parti_sosyal_*) — X/Instagram, moderatör onaylı, parti sayfasında düğme.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','parti_sosyal.js'),'utf8')+'</script></body>');
// 22.12.2026: Genel Başkanlık Makamı (gbm_*) — makam, görev masaları, kadro, özgeçmiş, kurmay heyeti, disiplin masası, tüzük.
// partiDetay ve partiTuzukEkrani'nı EN DIŞTAN sarar: parti_sekmeler.js ve diğer parti modüllerinden SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','genel_baskanlik.js'),'utf8')+'</script></body>');
// 27.12.2026: Onaylı üye alımı (parti_uye_*) — partiyeKatil ve partiDetay'ı EN DIŞTAN sarar: genel_baskanlik.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','uye_alim.js'),'utf8')+'</script></body>');
// 22.12.2026: Randevu ve Ziyaret (gorusme_*) — planlı randevu, heyet görüşmesi, açık ziyaret; oda sohbet ekranında (gr:<id>). sandikGundemHtml ve oyuncuKart'ı sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','randevu.js'),'utf8')+'</script></body>');
// 22.12.2026: Şirket Masası (sirket_masasi, sirket_kapat_onizle, sirket_toplu) — bütün şirketler tek ekranda, toplu işlem, doğrudan şirket kapatma. sirketlerimMerkezi ve soMenuSirket'i sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','sirket_masasi.js'),'utf8')+'</script></body>');
// 22.12.2026: Dernek Merkezi (dernek_merkez, dernek_ozetim…) — kurul görevleri, sohbet, gündem, yayınlar, imza kampanyası, aidat, tanıtım. dernek_vitrini.js #dmKap / #dmKok yerlerini çizer.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','dernek_merkezi.js'),'utf8')+'</script></body>');
// 22.12.2026: Görev Masası + Anketler (kurum_anket_*, baro_ym_anket_ac; makam ajandasına gby, il_bsk, oda_bsk, baro_bsk, elci). sandikGundemHtml'i sarar; makam_kurumsal.js'in SO_DK'sini kullanır.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','gorev_anket.js'),'utf8')+'</script></body>');
// 22.12.2026: Cumhurbaşkanlığı Kriz Masası (kriz_masasi_*, kriz_karar_*; oda = görüşme odası gr:<id>). Gündem kartı gorev_anket.js'in özetinden beslenir.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kriz_masasi.js'),'utf8')+'</script></body>');
// 23.12.2026: İl Başkanları Toplantısı (parti_toplanti_*; oda = görüşme odası gr:<id>).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','il_toplanti.js'),'utf8')+'</script></body>');
// 22.12.2026: Yılın Enleri ödül gecesi (yilin_enleri_*) — Gündem'de tek kart (#yeKartYer), aday gösterme › oylama › canlı tören. sandikGundemHtml'i sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','yilin_enleri.js'),'utf8')+'</script></body>');
// 25.12.2026: Masandaki Dosya (makam_dosyam, makam_dosya_cevap) — Görev Masası ve Dünya Masası › Büyükelçiliğim.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','makam_dosya.js'),'utf8')+'</script></body>');
// 22.12.2026: Siyasi Pusula (pusula_*) — yeni oyuncuya 5 soruluk çizgi testi + en yakın 3 parti; Profilim › Siyasi pusulam.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','pusula.js'),'utf8')+'</script></body>');
// 26.12.2026: Profilim › Görevlerim ve üyeliklerim (profil_gorevlerim).
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','profil_gorevlerim.js'),'utf8')+'</script></body>');
// 22.12.2026: Belediyelere bütçe aktarımı (belediye_yardim_*) — vergi payı bilgisi, başkanın başvurusu, bakanın kararı. bakanlik_masasi.js #byMasaYer yerini doldurur.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','belediye_yardim.js'),'utf8')+'</script></body>');
// 26.12.2026: Resmî hesaplar (hesap_x, hesap_tiktok, hesap_instagram) — Gündem'de "Bizi takip et" şeridi (#rhSerit), Hesabım'da kart. sandikGundemHtml'i sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','resmi_hesaplar.js'),'utf8')+'</script></body>');
// 27.12.2026: Gerçekçi karakter, Giyin Kuşan mağazası, gardırop, makam odası, ziyaret fotoğrafı ve albüm (krk_*). Görseller docs/karakter/ (Pages); çizim kaynakları gelistirici/karakter/OKU.md
for(const m of ['karakter.js','karakter_ekran.js','karakter_baglanti.js']) html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
// 28.12.2026: Kıraathane — oyuncular arası tavla (kht_*). Toplum › Eğlence; sunucuda kapalıyken hiç görünmez. sandikGundemHtml'i sarar.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','kiraathane.js'),'utf8')+'</script></body>');
// 28.12.2026: Oyun Salonu (oyunların lobisi). kiraathane.js'ten SONRA.
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','oyun_salonu.js'),'utf8')+'</script></body>');
// 28.12.2026: salonun oyunları (ortak parçalar önce)
for(const d of['oyun_ortak.js','duvar.js','parti_oyun.js','tek_muhur.js','satranc_motor.js','satranc.js','dama_kural.js','amiral_kural.js','adam_kelimeler.js','ikili.js','yeni_oyun.js','okey_kural.js','okey.js','azinlik.js','tombala.js','hatira.js']){const y=path.join(kok,'www',d);if(fs.existsSync(y))html=html.replace('</body>',()=>'<script>'+fs.readFileSync(y,'utf8')+'</script></body>')}
// 30.12.2026: Çarşı (carsi_*): ürün fotoğrafları, oyuncu mağazaları, araç. oyun_ortak.js'ten SONRA. Görseller Pages'ten (docs/urun/).
// 30.12.2026: Çiçekçi (cicek_*): çiçek/çelenk gönderme, makam kapısı, oyuncu çiçekçileri. karakter_baglanti.js'ten SONRA (oyuncuKart'ı sarar). Görseller Pages'ten (docs/cicek/).
// 30.12.2026: Devir Teslim Töreni ve Makam Defteri (devir_*), Ankara Koridorları dizisi (dizi_*). oyun_ortak.js ve karakter.js'ten SONRA; sandikGundemHtml'i sarar. Görseller Pages'ten (docs/devir/, docs/dizi/).
// 31.12.2026: Parti Binası (parti_binasi.js · window.PBN; gm_*). genel_merkez.js ve karakter.js'ten SONRA. Görseller Pages'ten (docs/bina/).
// 31.12.2026: Cumhurbaşkanlığı makam odaları ve Başdanışman (kulliye.js · window.KLY; kulliye_odalar, basd_*). randevu.js (window.RV) ve karakter.js'ten SONRA. Görseller Pages'ten (docs/kulliye/).
// 31.12.2026: Makam odaları (makam_odalari.js · window.MKO; makam_odalari, makam_odam): bakan, vali, belediye, il başkanı, Meclis, kurumlar. kulliye.js'ten SONRA (çizimi oradan alır).
// 30.12.2026: Öneri paketi (oneri_paketi.js · window.ONP): bildirim türleri, sohbet sabitleme, grup daveti, gece kilidi, il başkanı teklifi/istifası, üye hareketleri…
// 31.12.2026: Tam ekran yönetim duyurusu (tam_duyuru.js · window.SO_TAM_DUYURU): ilk girişte bir kez. İçerik uygulama_ayar 'tam_duyuru' satırından. Görseller Pages'ten (docs/duyuru/).
// 01.01.2027: Arabalar, plakalar ve makama geliş (araba.js · window.ARB; carsi_garajim, carsi_arac_*, carsi_plaka_*, carsi_gelis). carsi.js'ten SONRA. Görseller Pages'ten (docs/araba/).
// 31.12.2026: Yılın Moderatörü oylaması (yilin_moderatoru.js · window.YMD; yilin_moderatoru_*). sandikGundemHtml'i sarar.
// 01.01.2027: Masandaki işler (masa_isleri.js · window.MSI; masa_isleri): belediye başkanı, bakan, milletvekili.
// 31.12.2026: Seçim Ofisi (secim_ofisi.js · window.OFS, ofs_*): MV ve belediye adaylarının ofisi. oyun_ortak.js ve karakter.js'ten SONRA. Görseller Pages'ten (docs/ofis/).
for(const m of ['devir_teslim.js','ankara_koridorlari.js','cicekci.js','oneri_paketi.js','carsi.js','oneri_iki.js','oneri_uc.js','parti_binasi.js','parti_binasi_oda.js','kulliye.js','makam_odalari.js','secim_ofisi.js','yilbasi_kutusu.js','devlet_satisi.js','tam_duyuru.js','yilin_moderatoru.js','masa_isleri.js','araba.js']) html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www',m),'utf8')+'</script></body>');
html=html.replace('</body>',()=>'<script>'+fs.readFileSync(path.join(kok,'www','canli_guncelleme.js'),'utf8')+'</script></body>');
// 31.12.2026: Hata kaydı (hata_kaydi.js), <head>'de sürüm satırından hemen sonra: açılış hatalarını da yakalasın.
{const s=html.indexOf('window.UYGULAMA_SURUM = "__SURUM__"'),i=html.indexOf('</script>',s)+9;if(s<0||i<9)throw new Error('hata_kaydi: sürüm satırı bulunamadı');html=html.slice(0,i)+'\n<script>'+fs.readFileSync(path.join(kok,'www','hata_kaydi.js'),'utf8')+'</script>'+html.slice(i);}
// 26.12.2026: Açılış ekranı (dört görselden rastgele biri, en az 2 sn) — <body>'nin EN BAŞINDA; oyun arkasında yüklenir. Görseller docs/acilis/.
if (!html.includes('\n<body>\n')) throw new Error('acilis_ekrani: <body> bulunamadı');
html=html.replace('\n<body>\n',()=>'\n<body>\n<script>'+fs.readFileSync(path.join(kok,'www','acilis_ekrani.js'),'utf8')+'</script>\n');
const surum=fs.readFileSync(path.join(kok,'SURUM'),'utf8').trim();
html=html.replace('"__SURUM__"', JSON.stringify(surum));
fs.mkdirSync(path.join(kok,'dist'),{recursive:true});
fs.writeFileSync(path.join(kok,'dist/index.html'),html);
console.log('dist/index.html', (html.length/1024).toFixed(0)+' KB', 'sürüm '+surum);
