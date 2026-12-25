# -*- coding: utf-8 -*-
# GELİR İCRAATLARI: (bakanlık, kod, ad, açıklama, maliyet, bekleme, il?, etki)
h=lambda x,**k: dict(hazine=x,**k)
GELIR=[
('adalet','harc','Yargı harcı alacaklarının tahsili','Yıllardır ödenmeyen mahkeme harçları ve adli para cezaları tahsil edilir. Hazine 4 milyar ₺ kazanır; borçlular hoşnut olmaz.',0.6,168,0,h(4,memnuniyet=-0.2)),
('adalet','uzlasma','Ön ödeme ve uzlaşma dosyaları','Küçük suçlarda ön ödeme yolu açılır, dosyalar kapanır, bedeli Hazine\'ye girer.',0.5,168,0,h(3,memnuniyet=0.1)),
('adalet','musadere','El konulan malların satışı','Kesinleşmiş kararlarla el konulan araç ve taşınmazlar açık artırmayla satılır.',0.4,240,0,h(4)),
('disisleri','vize','Vize ve konsolosluk harçları','Konsolosluk işlemleri hızlanır, harç gelirleri doğrudan Hazine\'ye aktarılır.',0.4,168,0,h(3.5)),
('disisleri','fon','Uluslararası hibe ve fon başvurusu','Uluslararası kuruluşların kalkınma fonlarına ülke adına başvurulur.',0.8,240,0,h(5,buyume=0.02)),
('disisleri','transit','Transit taşımacılık anlaşması','Yabancı araçların ülkemizden geçişinden alınan ücretler yeniden düzenlenir.',0.5,240,0,h(4)),
('icisleri','trafik','Trafik cezası borçlarının tahsili','Biriken trafik cezaları için ödeme kolaylığı getirilir, ödenenler Hazine\'ye girer. Sürücüler söylenir.',0.6,168,0,h(5,memnuniyet=-0.3)),
('icisleri','kacak','Kaçak akaryakıt ve sigara operasyonu','Kaçak satıştan doğan vergi kaybı önlenir, el konulan ürünlerin bedeli Hazine\'ye aktarılır.',1.5,168,0,h(6,memnuniyet=0.1)),
('icisleri','belge','Pasaport, ehliyet ve kimlik harçları','Belge harçları güncellenir, randevu kapasitesi artırılır.',0.5,168,0,h(3,memnuniyet=-0.1)),
('maliye','yapilandirma','Vergi borcu yapılandırması','Birikmiş vergi borçları taksitlendirilir. Hazine 10 milyar ₺ toplar, piyasa biraz ısınır.',1,240,0,h(10,enflasyon=0.1)),
('maliye','fatura','Sahte fatura ağı operasyonu','Naylon fatura düzenleyenler ortaya çıkarılır, kaçırılan vergi cezasıyla alınır.',1.2,168,0,h(7,memnuniyet=0.2)),
('maliye','tasinmaz','Atıl kamu taşınmazlarının satışı','Yıllardır kullanılmayan kamu binaları açık ihaleyle satılır.',0.8,336,0,h(12,memnuniyet=-0.2)),
('maliye','haciz','Elektronik haciz ve alacak takibi','Büyük vergi borçlularının hesapları izlenir, kesinleşen alacaklar tahsil edilir.',0.6,168,0,h(5,memnuniyet=-0.3)),
('egitim','doner','Meslek liselerinin üretim geliri','Öğrencilerin ürettiği mobilya, tekstil ve elektronik ürünler satılır; hem beceri hem gelir kazanılır.',0.6,168,0,h(3,memnuniyet=0.2)),
('egitim','yabanci','Uluslararası öğrenci harçları','Yurt dışından gelen öğrenciler için kontenjan artırılır.',0.6,240,0,h(4,buyume=0.02)),
('egitim','tesis','Okul tesislerinin kiralanması','Salon ve spor tesisleri okul saatleri dışında kiralanır.',0.3,168,0,h(2)),
('ulastirma','gecis','Köprü ve otoyol geçiş ücretleri','Geçiş ücretleri güncellenir. Hazine 6 milyar ₺ kazanır, yol kullananlar tepki gösterir.',0.5,168,0,h(6,memnuniyet=-0.5)),
('ulastirma','frekans','Mobil iletişim frekans ihalesi','Yeni kuşak iletişim frekansları işletmecilere ihaleyle verilir.',1,336,0,h(13,buyume=0.05)),
('ulastirma','liman','Liman işletme hakkı ihalesi','Bir kamu limanının işletme hakkı süreli olarak devredilir.',0.8,336,0,h(9,memnuniyet=-0.1)),
('ulastirma','tonaj','Yük ve tonaj denetimi','Aşırı yüklü araçlar denetlenir; yollar korunur, cezalar Hazine\'ye girer.',0.6,168,0,h(3,memnuniyet=0.1)),
('ticaret','gumruk','Gümrük kaçakçılığı operasyonu','Limanlarda ve kapılarda kaçak eşya yakalanır, vergi kaybı geri alınır.',1.2,168,0,h(6,memnuniyet=0.1)),
('ticaret','tasfiye','Gümrükte kalan malların satışı','Sahipsiz kalan eşya elektronik ihaleyle satılır.',0.3,168,0,h(3)),
('ticaret','rekabet','Haksız kazanç ve rekabet cezaları','Anlaşmalı fiyat koyan firmalara idari para cezası kesilir; fiyatlar biraz geriler.',0.8,168,0,h(4,enflasyon=-0.05)),
('sanayi','osb','Sanayi bölgesi arsa satışı','Hazır altyapılı sanayi arsaları yatırımcıya satılır.',0.8,240,0,h(6,buyume=0.03)),
('sanayi','maden','Maden sahası ihalesi','Kapalı duran maden sahaları çevre şartlarıyla ihale edilir.',0.8,336,0,h(9,memnuniyet=-0.2)),
('sanayi','patent','Patent ve marka tescil harçları','Tescil işlemleri hızlandırılır, başvuru sayısı ve harç geliri artar.',0.4,168,0,h(2.5)),
('saglik','turizm','Sağlık turizmi atağı','Yurt dışından gelen hastalar için kamu hastanelerinde özel birimler açılır.',1,240,0,h(6,buyume=0.02)),
('saglik','ruhsat','İlaç ve tıbbi cihaz ruhsat harçları','Bekleyen ruhsat dosyaları sonuçlandırılır, harçları tahsil edilir.',0.4,168,0,h(3)),
('saglik','sahte','Sahte ilaç ve takviye denetimi','İnternetten satılan sahte ürünler toplatılır, satıcılara ceza kesilir.',0.6,168,0,h(3,memnuniyet=0.3)),
('calisma','prim','Kayıt dışı çalışmada prim tahsilatı','Sigortasız çalıştıran işyerleri denetlenir, ödenmeyen primler cezasıyla alınır.',1,168,0,h(6,memnuniyet=0.1)),
('calisma','borc','Prim borcu yapılandırması','İşverenlerin birikmiş prim borçları taksite bağlanır.',0.6,336,0,h(8)),
('calisma','izin','Yabancı çalışma izni harçları','Başvurular elektronik ortama taşınır, harçlar güncellenir.',0.3,168,0,h(2)),
('savunma','ihracat','Savunma ürünü ihracatı','Yerli savunma ürünleri dost ülkelere satılır.',1.5,240,0,h(9,buyume=0.03)),
('savunma','fazla','İhtiyaç fazlası malzeme satışı','Kullanım ömrünü dolduran araç ve malzeme açık artırmayla satılır.',0.4,240,0,h(4)),
('savunma','arazi','Kullanılmayan askerî arazilerin kiralanması','Boş araziler tarım ve güneş enerjisi için kiraya verilir.',0.3,240,0,h(3)),
('ek_ad7aae55ee324d','muze','Müze ve ören yeri gelirleri','Gece müzeciliği başlar, müze kartı satışları artar.',0.5,168,0,h(4,memnuniyet=0.1)),
('ek_ad7aae55ee324d','marina','Kıyı ve marina işletme ihalesi','Marina ve kıyı tesislerinin işletme hakları süreli olarak ihale edilir.',0.6,336,0,h(7,memnuniyet=-0.1)),
('ek_ad7aae55ee324d','isim','Stadyum isim hakkı ve reklam gelirleri','Kamuya ait stat ve salonların isim ve reklam hakları satılır.',0.3,240,0,h(3.5)),
('ek_cf7e880bcda046','orman','Orman ürünleri satışı','Bakım kesimlerinden elde edilen ürünler açık artırmayla satılır.',0.6,168,0,h(4)),
('ek_cf7e880bcda046','tarim_arazi','Kamu tarım arazilerinin kiralanması','Boş duran kamu arazileri genç çiftçilere uygun bedelle kiralanır.',0.4,240,0,h(4,memnuniyet=0.2)),
('ek_cf7e880bcda046','depozito','Depozitolu ambalaj ve geri dönüşüm','Geri kazanılan ambalajdan gelen pay Hazine\'ye aktarılır.',0.6,168,0,h(3,memnuniyet=0.2)),
('tarim','urun','Kamu çiftliklerinin ürün satışı','Kamu tarım işletmelerinin ürünleri piyasaya sunulur.',0.5,168,0,h(4)),
('tarim','mera','Mera ve arazi kiralama ihalesi','Kullanılmayan araziler üreticiye kiralanır.',0.3,240,0,h(3)),
('ek_9be6893741ad41','erisim','Erişilebilirlik denetimi','Rampa ve asansör yükümlülüğünü yerine getirmeyen büyük işletmelere ceza kesilir.',0.4,168,0,h(2.5,memnuniyet=0.3)),
]
# GÖREVLER: makam -> [(kod, kategori, ad, açıklama, bekleme, il_mod, etki, il_etki, kıdem, diğer)]
S='sec';K='kendi';Y='yok'
def g(kod,kat,ad,ac,bek,il=Y,e=None,ie=None,kd=.1,**o): return dict(kod=kod,kat=kat,ad=ad,ac=ac,bek=bek,il=il,e=e or {},ie=ie or {},kd=kd,o=o)
m=lambda x:{'memnuniyet':x}
gm=lambda a,b:{'gelisim':a,'memnuniyet':b}
R=lambda k,ip='Kısa notunu yaz; ilgili makama iletilir.':dict(ek={'rapor':k},ip=ip)
GOREV={
'cb':[
 g('cb_yatirim','Ticaret','Büyük yatırımcılar zirvesi','Yerli ve yabancı yatırımcılarla tek masada buluşursun. İmzalanan ön protokollerin harç ve teminatları Hazine\'ye girer.',240,e={'hazine':6},kd=.2,kaynak='hazine',maliyet=.5),
 g('cb_tasarruf','Hizmet','Kamuda tasarruf genelgesi','Araç, bina ve temsil giderleri kısılır. Hazine kazanır, kamu çalışanları biraz söylenir.',240,e={'hazine':5,'memnuniyet':-.2},kd=.2),
 g('cb_sofra','Ziyaret','Aile sofrasında misafirlik','Seçtiğin ilde bir ailenin sofrasına habersiz konuk olursun.',72,S,ie=m(.8),kd=.1),
 g('cb_genclik','Program','Gençlerle soru-cevap','Gençler sorar, sen cevaplarsın. Hazırlanmış soru yoktur.',96,e=m(.1),kd=.1),
 g('cb_saha','Ziyaret','Şantiyede habersiz denetim','Süren bir kamu yatırımını haber vermeden yerinde incelersin.',72,S,ie=gm(.4,.4),kd=.1),
 g('cb_rektor','Kabul','Bilim insanları çalışma kahvaltısı','Bilim insanlarının önerilerini dinler, notlarını ilgili kurumlara iletirsin.',120,e={'buyume':.03},kd=.1),
 g('cb_ekonomi','Program','Ekonomi koordinasyon toplantısı','Bütçe, fiyatlar ve istihdamı aynı masada değerlendirirsin.',96,e={'enflasyon':-.05},kd=.1)],
'cb_yardimcisi':[
 g('cy_israf','Hizmet','Kamu kurumlarında israf denetimi','Boş binalar, gereksiz kiralar ve kullanılmayan araçlar tespit edilir; tasarruf Hazine\'de kalır.',168,e={'hazine':3},kd=.2,**R('cb')),
 g('cy_proje','Hizmet','Geciken projeleri açma masası','Takılan yatırımların önündeki engelleri tek tek kaldırırsın.',96,S,ie={'gelisim':.3},kd=.15),
 g('cy_afet','Program','Afet hazırlık koordinasyonu','Kurumların afet planlarını aynı masada sınarsın.',120,S,ie=gm(.2,.2),kd=.15),
 g('cy_dijital','Hizmet','Bürokrasiyi azaltma paketi','Vatandaştan istenen gereksiz belgeleri listeden çıkarırsın.',168,e=m(.1),kd=.15),
 g('cy_gaziler','Ziyaret','Gazi ve şehit ailelerini ziyaret','Devletin selamını götürür, ihtiyaçlarını not alırsın.',96,S,ie=m(.4),kd=.15),
 g('cy_yatirimci','Ticaret','Yatırımcı sorun çözme masası','Yatırımcıların takıldığı izinleri kurumlarla birlikte çözersin.',120,e={'hazine':1.5,'buyume':.02},kd=.15)],
'bakan':[
 g('bk_tasarruf','Hizmet','Bakanlıkta tasarruf haftası','Kira, araç ve etkinlik giderleri kısılır; artan para Hazine\'ye döner.',168,e={'hazine':2},kd=.15),
 g('bk_ihale','Hizmet','İhaleleri yeniden inceleme','Pahalı kalan ihaleler yeniden görüşülür, aradaki fark Hazine\'de kalır.',240,e={'hazine':3},kd=.15,kaynak='bakanlik',maliyet=.2),
 g('bk_ortak','Ticaret','Özel sektörle ortak proje','Bakanlığının alanında bir projeyi özel sektörle birlikte yürütürsün; imza bedeli Hazine\'ye girer.',240,e={'hazine':3,'buyume':.02},kd=.15,kaynak='bakanlik',maliyet=.3),
 g('bk_vatandas','Program','Vatandaş soruyor, bakan cevaplıyor','Randevu almadan gelen herkesi dinlediğin açık bir gün.',72,e=m(.05),kd=.1),
 g('bk_personel','Ziyaret','Gece vardiyası ziyareti','Bakanlığının gece çalışan personeline çay ve tatlıyla uğrarsın.',72,S,ie=m(.3),kd=.1),
 g('bk_genc','Program','Bir günlük bakan','Bir öğrenci bir gün boyunca senin koltuğunda oturur, önerilerini yazar.',168,e=m(.05),kd=.1),
 g('bk_rapor','Program','Yüz günlük icraat raporu','Yaptıklarını ve yapamadıklarını açıkça anlatır, Cumhurbaşkanına sunarsın.',168,kd=.15,**R('cb'))],
'bakan_yrd':[
 g('by_rapor','Program','Bakana çalışma raporu','Haftanın işlerini ve aksayan konuları bakana yazarsın.',48,kd=.1,**R('amir')),
 g('by_tahsilat','Hizmet','Alacak takip masası','Bakanlığın tahsil edilmemiş alacaklarını kovalarsın; gelen para Hazine\'ye girer.',168,e={'hazine':1},kd=.15),
 g('by_basvuru','Hizmet','Bekleyen başvuruları eritme','Masada bekleyen vatandaş dosyalarını sonuçlandırırsın.',72,e=m(.03),kd=.1),
 g('by_denetim','Ziyaret','Habersiz il denetimi','Taşra birimine haber vermeden gider, eksikleri yerinde görürsün.',72,S,ie=m(.2),kd=.1),
 g('by_sektor','Program','Sektörle teknik toplantı','Uygulamada çıkan sorunları işi yapanlardan dinlersin.',96,kd=.1),
 g('by_egitim','Program','Yeni personel eğitimi','Göreve yeni başlayanlara bakanlığı anlatırsın.',120,kd=.1)],
'tbmm':[
 g('tb_cocuk','Program','Çocuk Meclisi oturumu','Bir günlüğüne sıralarda çocuklar oturur; önerileri tutanağa geçer.',168,e=m(.1),kd=.15),
 g('tb_grup','Kabul','Grup başkanlarıyla uzlaşma toplantısı','Gündemi tıkayan konularda grupları aynı masaya oturtursun.',72,kd=.15),
 g('tb_tasarruf','Hizmet','Meclis bütçesinde tasarruf','Meclis\'in temsil giderleri kısılır, artan Hazine\'ye iade edilir.',240,e={'hazine':1.5},kd=.15),
 g('tb_arsiv','Hizmet','Tutanak arşivini halka açma','Eski oturum tutanakları herkesin okuyabileceği hâle getirilir.',168,e=m(.05),kd=.1),
 g('tb_ziyaretci','Ziyaret','Halk günü: Meclis\'i gezdiriyorum','Meclis kapıları ziyaretçilere açılır, rehber sensin.',96,e=m(.05),kd=.1),
 g('tb_personel','Ziyaret','Meclis çalışanlarıyla yemek','Stenograftan aşçıya kadar bütün çalışanlarla aynı masada yemek yersin.',120,kd=.1)],
'bskv':[
 g('bv_usul','Program','İçtüzük ve usul semineri','Yeni vekillere söz alma, önerge ve oylama kurallarını anlatırsın.',96,kd=.15),
 g('bv_tutanak','Hizmet','Tutanak incelemesi','Yönettiğin birleşimin tutanağını okuyup hataları düzelttirirsin.',48,kd=.1),
 g('bv_arabulucu','Kabul','Gerilen grupları barıştırma','Kürsüde tartışan vekilleri odanda çay içmeye çağırırsın.',72,kd=.15),
 g('bv_heyet','Diplomasi','Konuk parlamento heyeti','Yabancı vekilleri Genel Kurul salonunda gezdirirsin.',96,e={'buyume':.02},kd=.1),
 g('bv_ogrenci','Program','Öğrencilere örnek oturum','Öğrencilerle temsilî bir Genel Kurul oturumu yönetirsin.',120,e=m(.03),kd=.1),
 g('bv_rapor','Program','Birleşim değerlendirme raporu','Yönettiğin oturumda aksayanları not alırsın.',72,kd=.1)],
'grup_bskv':[
 g('gv_strateji','Program','Grup strateji toplantısı','Haftanın kanunlarını ve grubun tutumunu vekillerinle konuşursun.',72,kd=.15),
 g('gv_yoklama','Hizmet','Vekilleri salona çağırma','Telefon başına geçip boş sıraları doldurmaya çalışırsın.',48,kd=.1),
 g('gv_onerge','Program','Önerge hazırlık masası','Vekillerinin önergelerini teknik ekiple birlikte olgunlaştırırsın.',72,kd=.1),
 g('gv_basin','Program','Grup adına basın açıklaması','Gündemi grubunun gözünden kısaca anlatırsın.',48,kd=.1),
 g('gv_uzlasi','Kabul','Diğer gruplarla kulis görüşmesi','Ortak kanun teklifi için diğer grupların kapısını çalarsın.',72,kd=.15),
 g('gv_yeni','Kabul','Yeni vekile mihmandarlık','Meclis\'e yeni gelen vekillere yol gösterirsin.',96,kd=.1)],
'mv':[
 g('mv_dosya','Hizmet','Vatandaş dosyası takibi','Bölgenden gelen bir hastane, tapu ya da okul sorununu ilgili kurumda takip edersin.',48,K,ie=m(.1),kd=.1),
 g('mv_arastirma','Program','Kanun teklifi ön çalışması','Uzmanlarla görüşür, teklifinin gerekçesini güçlendirirsin.',72,kd=.1),
 g('mv_koy','Ziyaret','Uzak köyde bir gece','Merkeze en uzak köye gider, geceyi orada geçirirsin.',96,K,ie=m(.2),kd=.1),
 g('mv_ogrenci','Program','Öğrencilere Meclis gezisi','Bölgenden bir sınıfı Meclis\'e getirir, sıraları tanıtırsın.',120,K,ie=m(.1),kd=.1),
 g('mv_yatirim','Ticaret','İle yatırım çekme görüşmesi','İlini yatırımcılara anlatır, arsa ve teşvik sorularını cevaplarsın.',120,K,ie={'gelisim':.05},kd=.1),
 g('mv_cenaze','Ziyaret','Taziye ve hayırlı olsun ziyaretleri','Bölgende iyi ve kötü günlerde insanların yanında olursun.',48,K,ie=m(.1),kd=.1),
 g('mv_hesap','Program','Hesap verme günü','Kaç oturuma katıldığını, nasıl oy verdiğini seçmenine kendin anlatırsın.',168,K,ie=m(.2),kd=.15)],
'vali':[
 g('vl_yatirim','Ticaret','Yatırım izinlerini hızlandırma','İlde bekleyen yatırım izinlerini tek masada bitirirsin.',96,K,ie={'gelisim':.2},kd=.1),
 g('vl_tahsilat','Hizmet','İl vergi borçlarını takip kurulu','İldeki büyük kamu alacakları için kurumları topla; tahsil edilen Hazine\'ye girer.',240,K,e={'hazine':.15},kd=.15),
 g('vl_gece','Ziyaret','Gece devriyesinde vali','Polis ve sağlık ekipleriyle geceyi sahada geçirirsin.',72,K,ie=m(.2),kd=.1),
 g('vl_koy','Ziyaret','Köy okulu ve yol incelemesi','Uzak bir köyün okulunu, yolunu ve suyunu yerinde görürsün.',72,K,ie=gm(.1,.2),kd=.1),
 g('vl_afet','Program','Deprem ve yangın tatbikatı','Kurumlarla birlikte ilin hazırlığını sınarsın.',168,K,ie=gm(.2,.1),kd=.1),
 g('vl_gonullu','Program','Gönüllüler buluşması','İldeki gönüllülerle ihtiyaç sahiplerini bir araya getirirsin.',96,K,ie=m(.2),kd=.1),
 g('vl_esnaf','Ziyaret','Sabah çarşı turu','Dükkânlar açılırken esnafla çay içer, dertlerini dinlersin.',48,K,ie=m(.15),kd=.1)],
'vali_yrd':[
 g('vy_basvuru','Hizmet','Vatandaş başvuru günü','Valiliğe gelen dilekçeleri aynı gün sonuçlandırırsın.',48,K,ie=m(.1),kd=.1),
 g('vy_sosyal','Hizmet','Sosyal yardım dosyaları','Yardım bekleyen ailelerin dosyalarını yerinde incelersin.',72,K,ie=m(.15),kd=.1),
 g('vy_yol','Ziyaret','Köy yolu ve su denetimi','İlçelerde yol ve içme suyu çalışmalarını denetlersin.',72,K,ie=gm(.1,.1),kd=.1),
 g('vy_koordinasyon','Program','Kurum müdürleri toplantısı','Birbirini bekleyen kurumları aynı masaya oturtursun.',72,K,kd=.1),
 g('vy_genc','Program','Gençlik merkezi buluşması','Gençlerin istediği kurs ve etkinlikleri belirlersin.',96,K,ie=m(.1),kd=.1)],
'bel':[
 g('bl_gelir','Ticaret','Belediye alacaklarını toplama','Ödenmeyen su, ilan ve işgal bedelleri toplanır; belediye kasasına para girer.',120,K,ie=m(-.3),kd=.1,ek={'bel_gelir':.8}),
 g('bl_kira','Ticaret','Boş belediye mülklerini kiraya verme','Kullanılmayan dükkân ve tesisler ihaleyle kiralanır; kira belediye kasasına girer.',168,K,kd=.1,ek={'bel_gelir':1}),
 g('bl_pazar','Hizmet','Üretici pazarı kurma','Çiftçi ürününü aracısız satar, halk ucuza alır.',96,K,ie=m(.8),kd=.1,kaynak='belediye',maliyet=.4),
 g('bl_kaldirim','Hizmet','Kaldırım ve çukur seferberliği','Şikâyet edilen yollar bir gecede onarılır.',72,K,ie=gm(.2,.8),kd=.1,kaynak='belediye',maliyet=1),
 g('bl_hayvan','Hizmet','Sokak hayvanları bakım günü','Mama, aşı ve barınak çalışması yapılır.',96,K,ie=m(.6),kd=.1,kaynak='belediye',maliyet=.4),
 g('bl_genc','Program','Genç girişimci tezgâhları','Gençlere meydanda ücretsiz tezgâh açarsın.',120,K,ie=gm(.2,.4),kd=.1,kaynak='belediye',maliyet=.4),
 g('bl_gece','Ziyaret','Temizlik ekibiyle gece mesaisi','Bir gece çöp kamyonunun arkasında sen de çalışırsın.',96,K,ie=m(.5),kd=.15)],
'bel_yrd':[
 g('ly_cagri','Hizmet','Çağrı merkezinde nöbet','Şikâyet hattında telefonlara kendin çıkarsın.',48,K,ie=m(.15),kd=.1),
 g('ly_park','Hizmet','Park ve oyun alanı bakımı','Kırık salıncakları, sönük lambaları tespit edip onartırsın.',72,K,ie=gm(.05,.15),kd=.1),
 g('ly_tahsilat','Ticaret','İşgaliye ve ilan denetimi','Kaçak tabela ve kaldırım işgalleri denetlenir; belediye kasasına para girer.',168,K,kd=.1,ek={'bel_gelir':.3}),
 g('ly_ulasim','Ziyaret','Otobüs hattında gözlem','Sabah kalabalığında otobüse biner, sefer sıklığını not alırsın.',72,K,ie=m(.15),kd=.1),
 g('ly_kultur','Program','Mahalle sineması gecesi','Bir parkta açık hava film gösterimi düzenlersin.',96,K,ie=m(.2),kd=.1)],
'ym_uye':[
 g('ym_ictihat','Program','Örnek karar çalışması','Benzer dosyalarda verilen kararları karşılaştırır, tutarlılığı korursun.',72,kd=.15),
 g('ym_dosya','Hizmet','Bekleyen dosyaları ayıklama','Eksik evraklı dosyaları belirler, taraflara tamamlatırsın.',48,kd=.1),
 g('ym_universite','Program','Hukuk öğrencilerine ders','Gerçek bir kararın nasıl yazıldığını adım adım anlatırsın.',120,e=m(.03),kd=.1),
 g('ym_baro','Kabul','Baroyla çalışma toplantısı','Duruşma düzeni ve savunma hakkı üzerine avukatları dinlersin.',96,kd=.1),
 g('ym_seffaf','Hizmet','Kararları sade dille yayımlama','Önemli bir kararı herkesin anlayacağı dilde özetlersin.',96,e=m(.03),kd=.1),
 g('ym_etik','Program','Yargı etiği toplantısı','Tarafsızlık kurallarını üyelerle birlikte gözden geçirirsin.',168,kd=.15)],
'tcmb_bsk':[
 g('mb_kurul','Program','Piyasa değerlendirme toplantısı','Ekonomistlerle fiyat ve kredi verilerini incelersin.',72,e={'enflasyon':-.03},kd=.15),
 g('mb_rezerv','Ticaret','Rezerv yönetimi işlemi','Rezervleri düşük riskli araçlarda değerlendirirsin; kazancın bir kısmı Hazine\'ye aktarılır.',240,e={'hazine':4},kd=.15),
 g('mb_banka','Kabul','Banka genel müdürleriyle görüşme','Kredi musluklarının durumunu bankalardan dinlersin.',96,kd=.1),
 g('mb_iletisim','Program','Enflasyonu halka anlatma','Fiyatların neden arttığını sade bir dille açıklarsın; beklentiler sakinleşir.',96,e={'enflasyon':-.03},kd=.1),
 g('mb_sahte','Hizmet','Sahte parayla mücadele','Yeni güvenlik özelliklerini esnafa tanıtırsın.',120,e=m(.03),kd=.1),
 g('mb_rapor','Program','Enflasyon raporu','Fiyat görünümünü Cumhurbaşkanına yazılı sunarsın.',168,kd=.15,**R('cb'))],
'hk_sozcu':[
 g('hs_brifing','Program','Günlük basın brifingi','Hükûmetin gündemini gazetecilere özetler, soruları cevaplarsın.',24,kd=.1),
 g('hs_dogrulama','Hizmet','Yanlış bilgiyi düzeltme','Yayılan yanlış bir haberi belgeyle düzeltirsin.',48,e=m(.03),kd=.1),
 g('hs_bakan','Kabul','Bakanlıklarla mesaj uyumu','Bakanlıkların açıklamalarını tek dile getirirsin.',72,kd=.1),
 g('hs_yerel','Program','Yerel basınla buluşma','Küçük gazetelerin sorularını yerinde yanıtlarsın.',96,S,ie=m(.1),kd=.1),
 g('hs_rapor','Program','Kamuoyu nabız raporu','Halkın en çok konuştuğu konuları Cumhurbaşkanına yazarsın.',72,kd=.15,**R('cb'))],
'cb_sozcu':[
 g('cs_brifing','Program','Cumhurbaşkanlığı basın brifingi','Cumhurbaşkanının programını ve kararlarını açıklarsın.',24,kd=.1),
 g('cs_konusma','Hizmet','Konuşma metni hazırlığı','Cumhurbaşkanının bir sonraki konuşmasını hazırlarsın.',72,kd=.15,**R('cb','Konuşmanın ana fikrini yaz; Cumhurbaşkanına iletilir.')),
 g('cs_yabanci','Diplomasi','Yabancı basına açıklama','Ülkenin tutumunu dünya basınına anlatırsın.',72,e={'buyume':.01},kd=.1),
 g('cs_arsiv','Hizmet','Fotoğraf ve arşiv çalışması','Günün resmî fotoğraflarını seçer, arşive işlersin.',72,kd=.1),
 g('cs_mektup','Hizmet','Vatandaş mektuplarını okuma','Cumhurbaşkanına gelen mektuplardan seçki hazırlarsın.',96,e=m(.03),kd=.1)],
'elci':[
 g('el_fuar','Ticaret','Ülke tanıtım fuarı','Türk ürünlerini görev yaptığın ülkede sergilersin.',120,kd=.1,ek={'dunya':{'ticaret':1,'iliski':.2}}),
 g('el_medya','Kültür ve Tanıtım','Yerel televizyona röportaj','Ülkemizi ekranda kendin anlatırsın.',72,kd=.1,ek={'dunya':{'iliski':.3}}),
 g('el_kriz','Konsolosluk','Zor durumdaki vatandaşa yardım','Belgesini kaybeden, yolda kalan vatandaşın yanında olursun.',48,kd=.1,ek={'dunya':{'guven':.3}}),
 g('el_kahvalti','Kültür ve Tanıtım','Diplomatlara Türk kahvaltısı','Diğer elçileri serpme kahvaltıda ağırlarsın.',96,kd=.1,ek={'dunya':{'iliski':.4}}),
 g('el_bilim','Kültür ve Tanıtım','Üniversiteler arası iş birliği','İki ülkenin üniversitelerini ortak araştırmada buluşturursun.',120,kd=.1,ek={'dunya':{'guven':.4}}),
 g('el_yatirim_soz','Ticaret','Yatırım sözü alma görüşmesi','Büyük bir firmayı ülkemize yatırıma ikna etmeye çalışırsın; teminatı Hazine\'ye girer.',240,e={'hazine':.4},kd=.15,ek={'dunya':{'ticaret':.5}})],
'gb':[
 g('gb_strateji','Program','Seçim strateji toplantısı','Kurmaylarınla hangi ilde ne yapılacağını planlarsın.',72,kd=.15),
 g('gb_genc','Program','Gençlerle açık mikrofon','Partinin gençleri eleştirir, sen dinlersin.',96,kd=.1),
 g('gb_vefa','Ziyaret','Eski partililere vefa ziyareti','Partiye yıllarını vermiş üyelerin kapısını çalarsın.',96,kd=.1),
 g('gb_vaat','Program','Vaat atölyesi','Seçim vaatlerini uzmanlarla tartışır, tutulamayacak olanı elersin.',120,kd=.15),
 g('gb_diger','Diplomasi','Başka bir parti liderini ziyaret','Siyasi nezaket ziyaretiyle havayı yumuşatırsın.',120,kd=.15),
 g('gb_yoklama','Hizmet','Teşkilat karne incelemesi','İl teşkilatlarının çalışmasını tek tek gözden geçirirsin.',96,kd=.1)],
'gby':[
 g('gy_uye','Hizmet','Yeni üye kampanyası','Partiyi hiç tanımayanlara anlatırsın.',72,kd=.1),
 g('gy_basin','Program','Alanında basın açıklaması','Sorumlu olduğun konuda partinin görüşünü açıklarsın.',72,kd=.1),
 g('gy_politika','Program','Politika dosyası hazırlama','Alanında partinin çözüm önerisini yazıp Genel Başkana sunarsın.',96,kd=.15,**R('gb')),
 g('gy_arabulucu','Kabul','Teşkilat içi uzlaşma','Aralarında sorun olan teşkilat yöneticilerini barıştırırsın.',96,kd=.1),
 g('gy_egitim','Program','Sandık görevlisi eğitimi','Seçim günü sandıkta neye dikkat edileceğini anlatırsın.',120,kd=.1)],
'il_bsk':[
 g('ib_pazar','Ziyaret','Pazar yerinde broşür dağıtımı','Tezgâhlar arasında partini anlatır, soruları yanıtlarsın.',48,K,kd=.1),
 g('ib_genc','Program','Genç üyelerle buluşma','Gençlerin siyasetten beklentisini dinlersin.',72,K,kd=.1),
 g('ib_ilce','Ziyaret','İlçe teşkilatı ziyareti','İlçelerde eksikleri yerinde görürsün.',72,K,kd=.1),
 g('ib_sorun','Hizmet','İlin sorunlarını listeleme','Mahallelerden topladığın sorunları genel merkeze yazarsın.',96,K,kd=.15,**R('gb')),
 g('ib_basin','Program','Yerel basına açıklama','İlin gündemini partinin gözünden değerlendirirsin.',72,K,kd=.1),
 g('ib_yardim','Hizmet','Dayanışma günü','Üyelerle birlikte ihtiyaç sahiplerine ulaşırsın.',96,K,kd=.1)],
'kol_bsk':[
 g('ko_bulusma','Program','Kol buluşması','Kolundaki üyeleri bir araya getirir, takvimi belirlersin.',120,kd=.15,katilim=4,kk=.2,ek={'kitle':'parti','kurum_bekleme':48}),
 g('ko_kampus','Ziyaret','Kampüs ve mahalle çalışması','Partinle hiç tanışmamış insanlarla konuşursun.',48,S,kd=.1),
 g('ko_egitim','Program','Siyaset okulu dersi','Yeni üyelere teşkilat çalışmasını öğretirsin.',96,kd=.1),
 g('ko_sosyal','Hizmet','Sosyal sorumluluk projesi','Kolunla birlikte bir okulu, parkı ya da kütüphaneyi yenilersin.',120,S,ie=m(.05),kd=.1),
 g('ko_rapor','Program','Genel Başkana kol raporu','Kolunun durumunu ve isteklerini yazarsın.',72,kd=.15,**R('gb'))],
'parti_sozcu':[
 g('ps_aciklama','Program','Gündem değerlendirmesi','Günün konusunu partinin gözünden açıklarsın.',24,kd=.1),
 g('ps_cevap','Program','Eleştirilere cevap','Partiye yöneltilen bir eleştiriyi nezaketle yanıtlarsın.',48,kd=.1),
 g('ps_gazeteci','Kabul','Gazetecilerle kahvaltı','Basın mensuplarının sorularını kayıt dışı dinlersin.',96,kd=.1),
 g('ps_metin','Hizmet','Ortak mesaj metni','Bütün yöneticilerin aynı dili konuşması için metin hazırlarsın.',72,kd=.15,**R('gb'))],
'pdk_uye':[
 g('pd_inceleme','Hizmet','Dosya ön incelemesi','Kurula gelen şikâyetlerin belgesini ve tanığını kontrol edersin.',48,kd=.1),
 g('pd_uzlasma','Kabul','Üyeleri uzlaştırma','Ceza yerine barışmanın yolunu ararsın.',72,kd=.15),
 g('pd_tuzuk','Program','Tüzük bilgilendirmesi','Üyelere hak ve sorumluluklarını anlatırsın.',96,kd=.1),
 g('pd_rapor','Program','Disiplin durumu raporu','Sık tekrar eden sorunları Genel Başkana yazarsın.',120,kd=.15,**R('gb'))],
'oda_bsk':[
 g('ob_fuar','Program','Yerel ürün fuarı','İlin üreticilerini alıcılarla buluşturursun.',120,K,ie={'gelisim':.2},kd=.15,ek={'kasa':'oda','bedel':10000}),
 g('ob_egitim','Program','Esnafa dijital satış eğitimi','Dükkânını internete taşımak isteyene yol gösterirsin.',96,K,ie={'gelisim':.05},kd=.1),
 g('ob_arabulucu','Kabul','Ticari anlaşmazlıkta arabuluculuk','Mahkemeye gitmeden iki üyeyi uzlaştırırsın.',72,K,kd=.1),
 g('ob_kayit','Hizmet','Kayıt dışı esnafı kayda alma','Odaya üye olmayan işletmelere kayıt olmanın faydasını anlatırsın.',96,K,e={'hazine':.05},kd=.1),
 g('ob_genc','Program','Çırak ve usta buluşması','İş arayan gençleri ustalarla tanıştırırsın.',96,K,ie=m(.1),kd=.1)],
'baro_bsk':[
 g('br_nobet','Hizmet','Nöbetçi avukat düzeni','Gözaltındaki kişilerin avukata hızlı ulaşmasını sağlarsın.',72,kd=.1),
 g('br_genc','Program','Genç avukatlara rehberlik','Mesleğe yeni başlayanları deneyimli avukatlarla eşleştirirsin.',96,kd=.1),
 g('br_adliye','Ziyaret','Adliye koridoru ziyareti','Avukatların duruşma günü yaşadığı sorunları yerinde görürsün.',72,S,kd=.1),
 g('br_gorus','Program','Kanun teklifine hukuki görüş','Gündemdeki bir teklifi hukuk yönünden değerlendirir, Adalet Bakanına iletirsin.',96,kd=.15,**R('adalet'))],
'dernek_bsk':[
 g('dn_gonullu','Hizmet','Gönüllü çağrısı','Derneğine yeni gönüllüler kazandırmak için sahaya çıkarsın.',48,kd=.1),
 g('dn_yardim','Hizmet','İhtiyaç sahibi aile ziyareti','Gönüllülerinle birlikte bir ailenin yanında olursun.',72,K,ie=m(.05),kd=.1),
 g('dn_okul','Program','Okulda farkındalık dersi','Derneğinin konusunu öğrencilere anlatırsın.',96,K,ie=m(.05),kd=.1),
 g('dn_kurum','Ziyaret','Belediye ve valilikle iş birliği görüşmesi','Derneğinin projesini il yöneticilerine anlatırsın.',96,K,kd=.15,**R('il_idare')),
 g('dn_faaliyet','Program','Faaliyet raporu açıklama','Toplanan yardımın nereye gittiğini herkese açık anlatırsın.',168,kd=.15)],
'sendika_bsk':[
 g('sn_isyeri','Ziyaret','İşyeri ziyareti','Vardiya değişiminde çalışanlarla konuşursun.',48,S,kd=.1),
 g('sn_hukuk','Hizmet','Çalışana hukuki destek günü','Haklarını bilmeyen çalışanlara yol gösterirsin.',72,e=m(.02),kd=.1),
 g('sn_masa','Kabul','İşverenle görüşme masası','Ücret ve çalışma saatlerini grev olmadan konuşursun.',96,kd=.15),
 g('sn_egitim','Program','İş güvenliği eğitimi','Kazaları önleyecek basit kuralları anlatırsın.',96,e=m(.02),kd=.1),
 g('sn_genc','Program','Genç işçiler buluşması','İşe yeni başlayanların sorunlarını dinlersin.',96,kd=.1)],
}
if __name__=='__main__':
    import collections
    print(len(GELIR),'gelir;',sum(len(v) for v in GOREV.values()),'görev;',len(GOREV),'makam')
    hf=collections.Counter()
    for x in GELIR: hf[x[0]]+=x[7]['hazine']*168/x[5]
    ac=[k for k in hf if k not in('tarim','ek_9be6893741ad41')]
    print({k:round(v,1) for k,v in hf.items()},'haftalık açık bakanlık toplamı',round(sum(hf[k] for k in ac),1),'maliyet',round(sum(x[4]*168/x[5] for x in GELIR if x[0] in ac),1))
    n={'cb':1,'cb_yardimcisi':2,'bakan':13,'bakan_yrd':8,'tbmm':1,'vali':74,'elci':12,'oda_bsk':20,'tcmb_bsk':1}
    print('görevlerden haftalık en çok',round(sum(n[mk]*q['e']['hazine']*168/q['bek'] for mk,v in GOREV.items() for q in v if q['e'].get('hazine')),1))
    ks=[q['kod'] for v in GOREV.values() for q in v]; assert len(ks)==len(set(ks)),[k for k,c in collections.Counter(ks).items() if c>1]
