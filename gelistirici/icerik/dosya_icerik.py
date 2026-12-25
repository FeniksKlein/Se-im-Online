# -*- coding: utf-8 -*-
def s(m,p,ie,im,ke,km): return dict(m=m,p=p,ie=ie,im=im,ke=ke,km=km)
H=lambda x,**k: dict(hazine=x,**k)
M=lambda x: dict(memnuniyet=x)
I=lambda x,g=None: (dict(il_memnuniyet=x) if g is None else dict(il_memnuniyet=x,il_gelisim=g))
O={}
MEC=['mv','bskv','grup_bskv','tbmm'];IL=['vali','vali_yrd','bel','bel_yrd'];PAR=['gb','gby','il_bsk','kol_bsk','parti_sozcu','pdk_uye'];KAB=['bakan','bakan_yrd','cb_yardimcisi'];KUR=['oda_bsk','baro_bsk','dernek_bsk','sendika_bsk'];SOZ=['hk_sozcu','cb_sozcu','parti_sozcu']
HEP=['mv','bskv','grup_bskv','vali_yrd','bel_yrd','gb','gby','il_bsk','kol_bsk','parti_sozcu','pdk_uye','bakan_yrd','cb_yardimcisi','oda_bsk','baro_bsk','dernek_bsk','sendika_bsk','hk_sozcu','cb_sozcu','ym_uye','tcmb_bsk']
D=[
# --- herkes
('acik_mikrofon',HEP,None,'Açık kalan mikrofon','Konuşman bitti sandın ama mikrofon açıkmış. "Şu ayakkabı ayağımı mahvetti" sözün bütün salona yayıldı.',[
 s('Gül ve ayakkabını çıkarıp göster',75,O,'Salon alkışladı. Görüntü günün en çok paylaşılanı oldu.',O,'Bir gazete "ciddiyetsizlik" diye yazdı.'),
 s('Hiçbir şey olmamış gibi devam et',80,O,'İki dakika sonra herkes unuttu.',O,'Sosyal medya unutmadı.'),
 s('Ayakkabıcı esnafına selam gönder',60,O,'Esnaf sana özel bir çift gönderdi. Kutunun üstünde "Ağrımaz" yazıyordu.',O,'Üç ayakkabıcı birden "Bizden alınmadı" diye açıklama yaptı.')]),
('cay_diplomasisi',HEP,None,'Çaycı istifa etti','Makamının on yıllık çaycısı önlüğünü masana bıraktı: "Kimse teşekkür etmiyor."',[
 s('Bugün çayları sen dağıt',85,O,'Çaycı kapıdan izledi, önlüğünü geri istedi.',O,'Tepsi üçüncü katta elinden kaydı.'),
 s('Bütün ekiple ona teşekkür kartı hazırla',80,O,'Kart hâlâ çay ocağının duvarında asılı.',O,'Kartta adını yanlış yazmışlar.'),
 s('Çay makinesi al',45,O,'Makine iyi çalıştı, çaycı da makinenin başına geçti.',O,'Makinenin çayını kimse içmedi.')]),
('yanlis_mesaj',HEP,None,'Yanlış gruba giden mesaj','"Bu toplantı hiç bitmeyecek" mesajını yanlışlıkla toplantıdaki herkesin olduğu gruba attın.',[
 s('"Aranızda aynı fikirde olan var mı?" diye ekle',65,O,'On bir kişi parmak kaldırdı. Toplantı beş dakikada bitti.',O,'Kimse cevap yazmadı. Uzun bir sessizlik oldu.'),
 s('Mesajı sil, su iç, önüne bak',55,O,'Kimse görmemiş.',O,'Herkes görmüş.'),
 s('Özür dile, gündemi kısaltmayı öner',85,O,'Gündem yarıya indi, herkes rahatladı.',O,'Gündeme "toplantıların süresi" maddesi eklendi.')]),
('ikiz_davet',HEP,None,'Aynı saate iki davet','Akşam 20.00\'de hem bir düğün hem bir taziye var. İkisine de "Geliyorum" demişsin.',[
 s('Önce taziyeye, sonra düğüne git',80,O,'İki aile de vefanı konuştu.',O,'Düğüne vardığında salonda yalnız garsonlar vardı.'),
 s('Birine kendin git, diğerine çiçek gönder',75,O,'Zarif bir çözüm oldu.',O,'Çiçekler karıştı, taziyeye "Mutluluklar" yazan çelenk gitti.'),
 s('İkisini de ara, gerçeği söyle',85,O,'Dürüstlüğün takdir edildi.',O,'"Keşke hiç söz vermeseydin" dediler.')]),
('eski_fotograf',HEP,None,'Yirmi yıllık fotoğraf','Gençliğindeki uzun saçlı, deri ceketli konser fotoğrafın ortaya çıktı.',[
 s('Aynı ceketi giyip yeni fotoğraf paylaş',75,O,'Gençler bir anda sana ısındı.',O,'Ceketin fermuarı kapanmadı, o da haber oldu.'),
 s('"O ben değilim" de',25,O,'Kimse üstünde durmadı.',O,'Fotoğrafın arkasında adın ve soyadın yazıyormuş.'),
 s('Grubun adını sor, şarkıyı paylaş',80,O,'Eski grup arkadaşların seni aradı.',O,'Şarkının sözleri bugün pek uygun kaçmadı.')]),
('hediye_koc',HEP,None,'Kapıdaki koç','Bir hemşehrin teşekkür için makam kapına canlı bir koç bağlamış. Koç sekreterin çiçeklerini yiyor.',[
 s('Hediyeyi kabul edemeyeceğini anlat, geri gönder',80,O,'"Demek hâlâ böyle insanlar var" diye anlatıldı.',O,'Hemşehrin biraz alındı.'),
 s('Koçu bir köy okulunun bahçesine bağışla',75,O,'Çocuklar ona senin adını verdi.',O,'Koç bahçe çitini aşıp kaçtı.'),
 s('Fotoğraf çektirip sonra karar ver',45,O,'Fotoğraf çok sevildi.',O,'Koç fotoğraf sırasında kravatını yedi.')]),
('elektrik_kesik',HEP,None,'Konuşmanın ortasında kesilen elektrik','Salonda ışıklar söndü, ses sistemi sustu. İki yüz kişi karanlıkta sana bakıyor.',[
 s('Telefon ışığıyla, bağırarak devam et',70,O,'Herkes telefonunu kaldırdı. Salon yıldızlara döndü.',O,'Sesin üçüncü sırada kayboldu.'),
 s('Halkın arasına in, sohbet et',85,O,'Planlanandan çok daha iyi bir akşam oldu.',O,'Karanlıkta yanlış kişiye "Ahmet Bey" dedin.'),
 s('Toplantıyı ertele',75,O,'Yeni tarihte salon daha kalabalıktı.',O,'Yarısı yeni tarihte gelmedi.')]),
('cocuk_sorusu',HEP,None,'Çocuktan gelen soru','Kameraların önünde bir çocuk elini kaldırdı: "Siz tam olarak ne iş yapıyorsunuz?"',[
 s('Diz çök, bir örnekle anlat',85,O,'Çocuk "Yani tamirci gibi" dedi. Bundan iyi özet çıkmazdı.',O,'Anlattıkça çocuğun kaşları çatıldı.'),
 s('"Bugün benimle gel, gör" de',70,O,'Çocuk bütün gün yanındaydı, akşam karne verdi: "İyi ama çok konuşuyor."',O,'Çocuk ikinci toplantıda uyuyakaldı.'),
 s('Resmî görev tanımını oku',30,O,'Çocuk başını sallayıp not aldı.',O,'Çocuk "Anlamadım" dedi. Salon da anlamamıştı.')]),
# --- meclis
('salon_bos',MEC,None,'Boş sıralar','Önemli bir oylamaya beş dakika var ve salonun yarısı boş. Çoğunluk sağlanamazsa bütün gün boşa gidecek.',[
 s('Kulise koş, vekilleri tek tek topla',75,M(.05),'Son saniyede yeter sayıya ulaşıldı.',O,'İkisini lokantada buldun ama tatlıyı bitirmek istediler.'),
 s('Yoklama iste, gelmeyen ortaya çıksın',65,O,'Yarım saat içinde sıralar doldu.',O,'Yoklama uzadı, oturum kapandı.'),
 s('Görüşmeyi yarına bıraktır',80,O,'Ertesi gün salon tam doluydu.',O,'Yarın da kimse gelmedi.')]),
('gece_oturumu',MEC,None,'Gece üçte önerge','Saat 03.00. Bir önergenin içinde kimsenin fark etmediği tek kelimelik bir hata buldun.',[
 s('Söz al ve hatayı anlat',70,M(.05),'Uykulu salon bir anda uyandı. Kelime düzeltildi.',O,'"Sabah söyleseydin" diye homurdandılar.'),
 s('Komisyonla sessizce düzelttir',85,O,'Tutanağa geçmeden halledildi.',O,'Düzeltilmiş metinde yeni bir hata çıktı.'),
 s('Görmezden gel, uyu',25,O,'Hata sonradan önemsiz bulundu.',M(-.05),'O kelime bir hafta konuşuldu.')]),
('rakip_iltifat',MEC,None,'Rakibinden gelen övgü','Kürsüde en sert rakibin, hazırladığın teklif için "Hakkını yemeyelim, iyi olmuş" dedi.',[
 s('Teşekkür et, birlikte imzalamayı öner',75,M(.05),'İki partinin imzasını taşıyan ender tekliflerden biri oldu.',O,'Rakibinin partisi buna çok kızdı.'),
 s('"Bir bityeniği var" diye düşün, dosyayı yeniden oku',60,O,'Gerçekten bir eksik buldun ve düzelttin.',O,'Bityeniği yoktu, iltifat boşa gitti.'),
 s('Kürsüden aynı nezaketle karşılık ver',85,O,'Meclis on dakika boyunca kavga etmedi.',O,'Kendi grubundan "Fazla yumuşadın" sesi geldi.')]),
('secmen_kapida',MEC,None,'Otobüsle gelen seçmenler','Bölgenden kırk kişi habersiz Meclis kapısına gelmiş. Köylerinin yolu üç yıldır yapılmıyormuş.',[
 s('Hepsini içeri al, dertlerini tutanakla dinle',80,I(.15),'Köye üç gün içinde inceleme ekibi gitti.',O,'Salon küçük geldi, yarısı koridorda kaldı.'),
 s('İlgili bakanı ara, telefonu hoparlöre ver',60,I(.2),'Bakan kırk kişinin önünde söz verdi.',O,'Bakanın telefonu kapalıydı.'),
 s('Lokantada yemek ısmarla, konuş',75,I(.1),'Kuru fasulye bütün kapıları açtı.',O,'Hesap sana ağır geldi.')]),
('teklif_kopya',MEC,None,'Tanıdık bir teklif','Yeni teklifinin, on yıl önce verilmiş bir teklifle neredeyse aynı olduğu ortaya çıktı.',[
 s('Eski teklifin sahibini ara, birlikte sun',80,O,'Eski vekil gözyaşlarını tutamadı. Teklif ikinizin adıyla anıldı.',O,'Eski vekil "Benimki daha iyiydi" dedi.'),
 s('Farklarını tek tek açıkla',55,O,'İkna edici bir savunma oldu.',O,'Bulduğun fark bir virgüldü.'),
 s('Teklifi geri çek, daha iyisini yaz',75,O,'Yeni hâli çok daha güçlü oldu.',O,'Danışmanın üç gün uyumadı.')]),
('kursu_su',MEC,None,'Kürsüde devrilen su','En heyecanlı cümlende bardağı devirdin. Notların mürekkep gölüne döndü.',[
 s('Notsuz, içinden geldiği gibi konuş',60,M(.05),'Yıllardır yaptığın en iyi konuşma oldu.',O,'Üçüncü cümlede konuyu kaybettin.'),
 s('"Görüyorsunuz, su sorunu buraya kadar geldi" de',70,O,'Bütün gruplar güldü.',O,'Konu su değildi, kafalar karıştı.'),
 s('Süreni sonraki konuşmacıya devret',85,O,'İncelikli bulundu, sana ek süre verildi.',O,'Sıra bir daha gelmedi.')]),
# --- il yönetimi
('kar_tatili',['vali'],None,'Kar bastırdı','Gece boyunca kar yağdı. Saat 05.30 ve veliler senden tek kelime bekliyor: Okul var mı, yok mu?',[
 s('Bütün ilde tatil ilan et',80,I(.5),'Çocuklar adına kardan adam yaptı.',I(-.2),'Öğleye güneş açtı. "Boşuna tatil" dendi.'),
 s('Yalnız köy yollarında taşımayı durdur',70,I(.4),'Doğru yerde, doğru kararla herkes güvende kaldı.',I(-.2),'Merkezde servisler yolda kaldı.'),
 s('Okullar açık de, yolları temizlet',45,I(.4,.1),'Ekipler yetişti, hiç ders kaybı olmadı.',I(-.5),'Üç servis kara saplandı. Veliler çok kızdı.')]),
('su_borusu',['bel','bel_yrd'],None,'Ana boru patladı','Şehrin ana su borusu patladı. Yirmi mahalle susuz, cadde göle döndü. Bir vatandaş kanoyla geçiyor.',[
 s('Çizmeni giy, ekiple çukura in',75,I(.6),'Çamurlu fotoğrafın bütün şehirde konuşuldu. Su akşama geldi.',I(-.2),'Çizme delikmiş, sen de hastalandın.'),
 s('Tankerlerle mahallelere su dağıt',85,I(.4),'Kimse susuz kalmadı.',I(-.2),'Bir tanker yanlış mahalleye gitti.'),
 s('Bütün hattı yenilemeye karar ver',50,I(.2,.3),'Zor bir hafta geçti ama sorun kökünden çözüldü.',I(-.5),'İş iki haftaya uzadı.')]),
('meydan_heykeli',['bel','bel_yrd'],None,'Yeni heykel tartışması','Meydana konan "Dev Kavun" heykeli açıldı. Yarısı bayıldı, yarısı "Bu patates" diyor.',[
 s('Halka oylama yaptır',75,I(.4),'Heykel kaldı, artık herkes ona "Bizim patates" diyor.',I(-.1),'Üçüncü seçenek "salatalık" kazandı.'),
 s('Heykeltıraşla halkı buluştur',70,I(.3),'Sanatçı anlatınca herkes kavunu gördü.',I(-.1),'Sanatçı da "Aslında patates düşünmüştüm" dedi.'),
 s('Altına ışık koy, turistik yap',55,I(.2,.2),'Şehir dışından fotoğraf çektirmeye geliyorlar.',I(-.2),'Işık gece mahalleyi uyutmadı.')]),
('pazar_yeri',IL,None,'Pazar yerinde zabıta gerginliği','Seyyar satıcılarla görevliler tartışıyor. Ortada bir kasa domates, etrafta elli telefon kamerası var.',[
 s('Araya gir, domatesleri sen satın al',80,I(.4),'Tartışma kahkahayla bitti. Akşam makamda menemen pişti.',O,'Domatesler çürük çıktı.'),
 s('Satıcılara geçici yer göster',75,I(.3,.05),'Herkesin tezgâhı oldu, kaldırım da açıldı.',I(-.1),'Yer rüzgârlıydı, şemsiyeler uçtu.'),
 s('Kuralı uygula, geri adım atma',50,I(.2),'Kaldırımda yürüyenler rahat etti.',I(-.4),'Görüntüler tepki çekti.')]),
('kopek_kayip',IL,None,'Kayıp köpek, bulunan umut','Yedi yaşındaki bir çocuk makamına mektup yazmış: "Köpeğim kayıp. Siz her şeyi bulursunuz."',[
 s('Bütün saha ekiplerine fotoğrafını gönder',75,I(.4),'Bir temizlik işçisi parkta buldu. Çocuğun sevinci görülmeye değerdi.',I(.1),'Bulunan köpek başka bir köpekti ama o da yuva buldu.'),
 s('Çocuğu ara, birlikte arayın',80,I(.3),'İki sokak ötede, kasabın önünde bekliyormuş.',O,'Akşama kadar yürüdünüz, köpek kendi kendine eve dönmüş.'),
 s('Kayıp hayvanlar için kalıcı ilan panosu aç',85,I(.2,.05),'İlk haftada on iki hayvan evine döndü.',O,'Panoya en çok kayıp şemsiye ilanı asıldı.')]),
('kurum_kavgasi',IL,None,'Aynı yolu üç kez kazdılar','Bir cadde bu ay üçüncü kez kazılıyor: önce su, sonra gaz, şimdi internet. Esnaf çıldırmak üzere.',[
 s('Üç kurumu aynı masaya oturt, tek takvim çıkar',75,I(.4,.1),'Bir daha hiçbir cadde ayrı ayrı kazılmadı.',O,'Takvim çıktı ama dördüncü kurum unutuldu.'),
 s('Kazıyı durdur, önce yolu kapat',60,I(.3),'Esnaf dükkânını açabildi.',I(-.3),'Çukur bir hafta açık kaldı.'),
 s('Esnafa tek tek özür ziyareti yap',85,I(.25),'On yedi bardak çay içtin, herkes rahatladı.',O,'On sekizinci esnaf "Çay yok, yol istiyorum" dedi.')]),
('muze_buluntu',IL,None,'Kazıdan çıkan mozaik','Yol çalışmasında bin yıllık bir mozaik bulundu. Yolun açılışı üç gün sonra.',[
 s('Yolu durdur, uzmanları çağır',80,I(.2,.3),'Mozaik ilin yeni simgesi oldu.',I(-.2),'Yol iki ay gecikti, sürücüler kızgın.'),
 s('Yolu kaydır, mozaiği yerinde koru',60,I(.3,.3),'Yol kenarında cam zeminli küçük bir müze açıldı.',I(-.1),'Yeni güzergâhta da bir çömlek çıktı.'),
 s('Üstünü ört, sonra bakarız de',15,O,'Uzmanlar bunun en güvenli geçici çözüm olduğunu söyledi.',I(-.6),'Bir işçi fotoğrafını çekmiş. Büyük tepki doğdu.')]),
('dugun_konvoyu',IL,None,'Düğün konvoyu hastane yolunda','Uzun bir düğün konvoyu ana caddeyi kapattı. Arkada siren çalan bir ambulans var.',[
 s('Damadı ara, konvoyu sağa çektir',80,I(.3),'Konvoy yol açtı, gelin ambulansı alkışladı. Hasta da kurtuldu.',I(-.1),'Damat telefonu duymadı, müzik çok yüksekti.'),
 s('Ekiplerle paralel yolu aç',85,I(.2),'Ambulans dört dakikada hastanedeydi.',O,'Paralel yolda da bir sünnet konvoyu vardı.'),
 s('Bütün konvoylara yeni kural getir',60,I(.25),'Kurala çoğu kişi destek verdi.',I(-.3),'"Düğünümüze karışma" tepkisi geldi.')]),
('enerji_tasarruf',['bel','vali'],None,'Kabaran elektrik faturası','Kurumun elektrik faturası geçen yılın iki katı gelmiş. Gece yarısı bütün binalar ışıl ışıl.',[
 s('Işıkları sensörlü yap',80,dict(il_gelisim=.2),'Fatura ilk ayda belirgin biçimde düştü.',O,'Toplantıda kımıldamayınca ışıklar söndü.'),
 s('Çatılara güneş paneli kurdur',60,dict(il_gelisim=.35),'Bina artık kendi elektriğini üretiyor.',I(-.1),'Kurulum yağmurlu haftaya denk geldi.'),
 s('Her gece kendin dolaş, kapat',45,I(.2),'Bekçilerle iyi arkadaş oldun, ışıklar da söndü.',O,'Karanlıkta masaya çarptın.')]),
# --- parti
('pankart_hatasi',PAR,None,'Pankartta harf hatası','Beş yüz pankart basıldı. "Birlikte Güçlüyüz" yerine "Birlikte Güçsüzüz" yazıyor. Tören bir saat sonra.',[
 s('Boya bul, harfleri elle düzelt',65,O,'Bütün teşkilat fırçaya sarıldı. Fotoğraflar pankarttan çok beğenildi.',O,'Boya kurumadan yağmur başladı.'),
 s('"Yalnızken güçsüzüz" diye tamamla',80,O,'Hata, yılın sloganına dönüştü.',O,'Yarısına yazı sığmadı.'),
 s('Pankartsız tören yap',75,O,'Kimse eksikliği fark etmedi.',O,'Matbaa yine de faturayı gönderdi.')]),
('iki_aday',PAR,None,'Aynı koltuğa iki aday','En çalışkan iki üyen aynı görevi istiyor ve birbirleriyle konuşmuyorlar.',[
 s('İkisini de dinle, görevi böl',75,O,'İkisi de ayrı alanda parladı.',O,'Şimdi de kimin odası büyük diye tartışıyorlar.'),
 s('Üyelere oylat',70,O,'Kaybeden, kazananı ilk kutlayan oldu.',O,'Oylama berabere bitti.'),
 s('Birlikte bir hafta sahaya gönder',65,O,'Üçüncü gün aynı simidi bölüşürken görüldüler.',O,'İki ayrı arabayla gittiler.')]),
('sarki_kavgasi',PAR,None,'Seçim şarkısı kulağa takıldı','Yeni parti şarkınız o kadar akılda kalıcı ki rakip parti üyeleri de söylüyor. Kendi üyelerin ise "Artık duymak istemiyoruz" diyor.',[
 s('Halay versiyonunu yaptır',75,O,'Üç düğünde istek parça oldu.',O,'Halay temposu fazla hızlı kaçtı, herkes yoruldu.'),
 s('Günde bir kez çalma kuralı koy',80,O,'Teşkilat derin bir nefes aldı.',O,'Minibüs şoförü kuralı duymamış.'),
 s('Rakiplere teşekkür mesajı yayımla',65,O,'Siyasetin en neşeli günü oldu.',O,'Rakip hemen kendi şarkısını çıkardı.')]),
('istifa_mektubu',PAR,None,'Masadaki istifa mektubu','En eski üyelerinden biri istifasını bırakmış: "Kırk yıl çay verdim, bir kez fikrimi sormadınız."',[
 s('Evine git, fikrini sor',85,O,'Üç saat konuştu. Söylediklerinin yarısı programa girdi. İstifa yırtıldı.',O,'Kapıyı açtı ama kararı kesindi. Yine de çay ikram etti.'),
 s('Ona danışma kurulunda yer ver',75,O,'Kurulun en çok dinlenen üyesi oldu.',O,'İlk toplantıda herkesi eleştirdi. Haklıydı da.'),
 s('Teşekkür mektubu yaz, kabul et',50,O,'Vakur bir veda oldu.',O,'Peşinden altı kişi daha ayrıldı.')]),
('stant_yagmur',['il_bsk','kol_bsk','gby'],None,'Stant uçtu','Meydandaki parti standın fırtınada uçup rakip partinin standının üstüne kondu.',[
 s('Rakiplerle birlikte ikisini de topla',85,O,'Birlikte çay içtiniz. Fotoğraf "İşte siyaset" başlığıyla yayıldı.',O,'Broşürler karıştı, iki gün yanlış broşür dağıttınız.'),
 s('"Biz geldik" yazıp şakaya vur',65,O,'Rakip de gülerek yer açtı.',O,'Rakip şakayı anlamadı.'),
 s('Kapalı alana taşı',80,O,'Çay bahçesinde daha çok kişiyle konuştunuz.',O,'Bahçede yalnız iki kedi vardı.')]),
('eski_vaat',['gb','gby','parti_sozcu'],None,'Unutulan vaat','Bir gazeteci on yıl önceki bildirgenizi buldu: "Her mahalleye bir havuz." Soruyor: "Havuzlar nerede?"',[
 s('Hatayı kabul et, gerçekçi hedefi açıkla',80,O,'"Demek özür dileyen siyasetçi de varmış" dendi.',O,'Manşet yine de "Havuz yok" oldu.'),
 s('Tek bir havuz projesiyle başla',60,O,'İlk havuz bir köy okulunda açıldı.',O,'Havuz açıldı ama mevsim kıştı.'),
 s('"O bildirge eski yönetimindi" de',35,O,'Konu kapandı.',O,'Gazeteci altındaki imzanı gösterdi.')]),
('kahve_tartismasi',['il_bsk','kol_bsk','gby','gb'],None,'Kıraathanede sert soru','Kahvede yaşlı bir amca masaya vurdu: "Seçimden seçime geliyorsunuz! Çayımın şekerini bile bilmezsin!"',[
 s('"İki şeker" de, otur',55,O,'Tahminin tuttu. Amca sustu, sonra gülümsedi.',O,'Amcanın şekeri varmış, şekersiz içiyormuş.'),
 s('Haklısın de, her hafta geleceğine söz ver',80,O,'Dördüncü haftada masada sana ayrılmış bir sandalye vardı.',O,'İkinci hafta gidemedin, amca hesabını sordu.'),
 s('Çayları ısmarla, dinle',85,O,'O akşam mahallenin bütün derdini öğrendin.',O,'Otuz iki çay parası ödedin.')]),
('disiplin_mesaj',['pdk_uye','gb'],None,'Grupta büyüyen kavga','Teşkilat grubunda iki yönetici 340 mesajdır tartışıyor. Konu: Toplantıya poğaça mı, simit mi alınacak?',[
 s('İkisini de alıp konuyu kapat',85,O,'Kavga eden iki kişi aynı tepsinin başında buluştu.',O,'Bu kez de kaşarlı mı, sade mi tartışması başladı.'),
 s('Kuralları hatırlat, grubu bir gün kapat',70,O,'Ertesi gün herkes sakinleşmişti.',O,'İkinci bir grup kurulmuş.'),
 s('Resmî soruşturma başlat',30,O,'Ciddiyetin gelecekteki kavgaları önledi.',O,'Dosyanın adı "Poğaça" oldu. Herkes duydu.')]),
# --- kabine genel
('kirmizi_kalem',KAB,None,'Bütçede kırmızı kalem','Önüne üç harcama kalemi geldi. Birini kesersen artan para Hazine\'ye dönecek.',[
 s('Makam araçlarını azalt',75,H(1.2),'Kurumda artık servis kullanılıyor.',H(.3,memnuniyet=-.05),'İki heyet durakta bekledi.'),
 s('Tanıtım giderlerini kıs',80,H(.8),'Kimse eksikliğini hissetmedi.',H(.3),'Bir projeyi kimse duymadı.'),
 s('Kiralık binadan kamu binasına taşın',55,H(2),'Kira bitti, ekip daha yakın çalışıyor.',H(-.4),'Taşınma masrafı beklenenden yüksek çıktı.')]),
('raporda_yanlis',KAB,None,'Raporda fazladan bir sıfır','Bakanlık raporunda bir harcama on kat fazla yazılmış. Rapor yarın açıklanacak.',[
 s('Raporu durdur, düzelt, gecikmeyi açıkla',85,M(.05),'Titizliğin güven verdi.',O,'Gecikme dedikodu çıkardı.'),
 s('Açıkla, hatayı sunumda kendin göster',70,M(.1),'"İlk kez hatasını kendisi söyleyen biri" dendi.',M(-.05),'Kimse hatadan sonrasını dinlemedi.'),
 s('Sıfırın kaynağını araştır',55,H(1),'Aynı hatanın eski ödemelerde de olduğu çıktı; fazla ödenen para geri alındı.',O,'Yalnız bir klavye hatasıymış.')]),
('makam_koltugu',KAB,None,'Yeni makam koltuğu','Makamına el işlemeli, masajlı bir koltuk gelmiş. Faturası bir köy okulunun çatısı kadar.',[
 s('Koltuğu geri gönder, parayı okula aktar',85,M(.1),'Çatı bir haftada onarıldı. Öğrenciler sana çizim gönderdi.',O,'Firma iade almadı, koltuk depoda.'),
 s('Açık artırmayla sat',70,H(.3,memnuniyet=.05),'Beklenenden yüksek fiyata alıcı buldu.',H(.05),'Tek teklif bir berber dükkânından geldi.'),
 s('Bekleme salonuna koy, vatandaş otursun',75,M(.05),'Salonda sıra kavgası bitti, koltuk sırası başladı.',O,'Masaj özelliği kendiliğinden çalıştı.')]),
('fiyat_teklifi',KAB,None,'Şüpheli ucuz teklif','Bir ihalede firma, herkesin yarısı kadar fiyat verdi. Ya çok iyi ya da çok kötü bir fikir.',[
 s('Teknik ekiple yerinde incele',80,H(1.5),'Firma gerçekten verimli çıktı, büyük tasarruf sağlandı.',O,'İnceleme uzadı, iş gecikti.'),
 s('Yüksek teminat iste, kabul et',60,H(2),'İş vaktinde ve ucuza bitti.',H(-.8),'Firma işi yarım bıraktı, teminat zararı ancak kısmen karşıladı.'),
 s('Teklifi reddet, ikinciyle anlaş',75,H(.3),'İş sorunsuz tamamlandı.',O,'Reddedilen firma itiraz etti.')]),
('genc_memur',KAB,None,'Stajyerin fikri','Yeni bir stajyer çekinerek kapını çaldı: "Bu formu kaldırırsak yılda iki milyon sayfa kâğıt gitmez."',[
 s('Hemen uygula, fikre onun adını ver',80,H(.6,memnuniyet=.1),'Form tarihe karıştı. Stajyer kadroya başvurdu.',O,'Formun bir yerde hâlâ gerektiği ortaya çıktı.'),
 s('Bütün personelden fikir topla',70,H(1),'Dokuz yüz öneri geldi, kırkı uygulandı.',O,'En çok istenen: "Daha uzun öğle arası."'),
 s('Önce kurul kursun, incelesin',35,H(.4),'Kurul bir haftada onayladı.',O,'Kurul, öneriyi değerlendirmek için yeni bir form çıkardı.')]),
# --- bakanlığa özel (hazine kararları)
('ml_defter',['bakan','bakan_yrd'],'maliye','Kapanmayan hesap','Müfettişlerin yıllardır kapanmamış büyük bir vergi dosyası buldu. Şirketin sahibi seni yemeğe çağırıyor.',[
 s('Yemeği reddet, dosyayı işleme al',80,H(3),'Vergi cezasıyla tahsil edildi.',H(.5),'Şirket dava açtı, iş uzayacak.'),
 s('Hızlı ödeme karşılığı indirim öner',70,H(2),'Para aynı hafta Hazine\'ye girdi.',H(.5,memnuniyet=-.1),'"Zengine indirim" tepkisi geldi.'),
 s('Benzer bütün dosyaları tarat',50,H(4.5),'Bir dosya on dosyaya dönüştü, büyük tahsilat yapıldı.',O,'Tarama aylar sürecek.')]),
('ti_konteyner',['bakan','bakan_yrd'],'ticaret','Sahipsiz konteyner','Limanda altı aydır bekleyen konteynerden iki bin oyuncak ördek çıktı. Sahibi bulunamıyor.',[
 s('Açık artırmayla sat',75,H(1),'Ördekler bir günde kapış kapış gitti.',H(.2),'Alıcı yalnız sarıları istedi.'),
 s('Çocuk hastanelerine dağıt',85,M(.15),'Hastane koridorlarında ördek sesleri yankılandı.',M(.05),'Gece vardiyası ördek seslerinden şikâyetçi.'),
 s('Bütün bekleyen konteynerleri açtır',55,H(2.5),'Aralarından değerli mallar çıktı, satıldı.',H(-.2),'Üçünden yalnız boş kutu çıktı.')]),
('sa_mucit',['bakan','bakan_yrd'],'sanayi','Garajdaki mucit','Bir usta garajında az enerjiyle çalışan bir motor yapmış. Yabancı bir firma peşinde.',[
 s('Patentini devlet desteğiyle aldır',80,H(1.2,buyume=.02),'Motorun lisans gelirinin bir payı Hazine\'ye geliyor.',O,'Patent başvurusu uzadı.'),
 s('Yerli bir fabrikayla buluştur',65,H(2),'İlk seri üretim başladı.',O,'Fabrika motoru söktü, bir daha takamadı.'),
 s('Bir hafta garajında yanında çalış',50,M(.1),'Basında çok sevildi, on yeni mucit başvurdu.',O,'Ellerin üç gün yağ koktu.')]),
('ul_kopru',['bakan','bakan_yrd'],'ulastirma','Boş kalan otoyol','Yeni otoyoldan beklenenin yarısı kadar araç geçiyor. Yolun kenarında bir çoban koyunlarını otlatıyor.',[
 s('Ücreti geçici olarak düşür',70,H(1.8),'Araç sayısı katlandı, gelir de arttı.',H(-.5),'Araç arttı ama gelir azaldı.'),
 s('Yol kenarına dinlenme tesisi ihalesi aç',65,H(2.2),'Tesisin gözlemesi meşhur oldu, yol doldu.',O,'İhaleye katılan çıkmadı.'),
 s('Kamyonlara gece indirimi yap',80,H(1),'Şehir içi rahatladı, otoyol gece doldu.',H(-.1),'Gece trafiği köylüleri uyutmadı.')]),
('eg_atolye',['bakan','bakan_yrd'],'egitim','Lise atölyesinden sipariş','Bir meslek lisesinin öğrencileri okul sıralarını tasarladı. Yurt dışından on bin adetlik sipariş geldi.',[
 s('Bütün meslek liselerini üretime kat',65,H(2.2),'Sipariş vaktinde yetişti, okullar yeni makine aldı.',H(.3),'Bir okul sıraları ters monte etti.'),
 s('Yerel mobilyacılarla ortak üret',80,H(1.2,memnuniyet=.05),'Hem usta hem öğrenci kazandı.',O,'Kâr payında anlaşmak zaman aldı.'),
 s('Siparişi küçült, kaliteyi koru',85,H(.7),'Müşteri çok memnun, ikinci sipariş yolda.',H(.2),'Müşteri kalanını başka yerden aldı.')]),
('sg_turist',['bakan','bakan_yrd'],'saglik','Ünlü bir hasta','Dünyaca tanınan bir müzisyen saç ekimi için gizlice ülkemize gelmiş. Hastane kapısında gazeteciler bekliyor.',[
 s('Gizliliğini koru, arka kapıdan çıkar',85,H(1),'Müzisyen teşekkür için hastaneye bağış yaptı.',O,'Arka kapıda da gazeteci varmış.'),
 s('İzni varsa tanıtım filmi çek',55,H(2.5),'Yeni saçlarıyla çekilen film sağlık turizmini uçurdu.',O,'Müzisyen son anda vazgeçti.'),
 s('Hastanede küçük bir konser öner',65,M(.15),'Hastalar koridorda dans etti.',O,'Gitarın teli koptu, konser üç şarkı sürdü.')]),
('ca_denetim',['bakan','bakan_yrd'],'calisma','Bir binada yüz işyeri','Denetçiler küçücük bir odada kayıtlı yüz şirket buldu. İçeride yalnız bir masa ve bir kaktüs var.',[
 s('Hepsini tek tek incelet',70,H(2.2),'Doksanı sahte çıktı, cezalar kesildi.',H(.3),'Kaktüs bile kayıtlı çalışan görünüyormuş.'),
 s('Benzer adresleri tarat',55,H(3),'On altı adreste aynı düzen bulundu.',O,'Haber önceden sızdı, odalar boşaltıldı.'),
 s('Gönüllü düzeltme için süre ver',80,H(1.2),'Çoğu kendiliğinden gelip borcunu ödedi.',H(.2),'Süre boyunca kaktüsten başka kimse kalmadı.')]),
('sv_depo',['bakan','bakan_yrd'],'savunma','Unutulan depo','Eski bir depoda elli yıllık üç yüz motosiklet bulundu. Hepsi pırıl pırıl, koleksiyoncular kapıda.',[
 s('Müzayedeyle sat',75,H(2),'Koleksiyoncular yarıştı, Hazine kazandı.',H(.5),'Yarısının anahtarı yoktu.'),
 s('Bir kısmını müzeye, kalanını satışa ayır',85,H(1.2,memnuniyet=.05),'Müzede en çok ziyaret edilen salon oldu.',H(.4),'Müze giriş kapısına sığmadılar.'),
 s('Gazi derneklerine armağan et',80,M(.15),'Gaziler tören turu attı.',O,'İlk turda üçü çalışmadı.')]),
('ic_define',['bakan','bakan_yrd'],'icisleri','Kaçakçıların tüneli','Bir operasyonda kaçakçıların kazdığı tünel bulundu. Tünel tam da emniyet binasının altına çıkıyor.',[
 s('Tünelin iki ucunu da tut, bekle',65,H(2.5,memnuniyet=.1),'Bütün ağ bir gecede çöktü.',O,'Kaçakçılar tüneli bitirmekten vazgeçmiş.'),
 s('El konulan malları hemen satışa çıkar',80,H(1.4),'Satıştan gelen para Hazine\'ye girdi.',H(.3),'Malların yarısı nemlenmiş.'),
 s('Tüneli suç müzesine çevir',55,H(.6,memnuniyet=.15),'Hafta sonları kuyruk oluşuyor.',O,'Rehber tünelde yolunu kaybetti.')]),
('ad_yigin',['bakan','bakan_yrd'],'adalet','Depodaki dosya dağı','Bir adliyenin deposunda kırk bin sonuçlanmış ama tahsil edilmemiş dosya bulundu.',[
 s('Genç hukukçulardan ekip kur',75,H(2),'Üç ayda bitmesi beklenen iş üç haftada bitti.',H(.4),'Dosyaların sırası karıştı.'),
 s('Borçlulara kısa mesaj gönder',80,H(1.4),'Çoğu "Unutmuşum" diyerek ödedi.',H(.3),'Mesajın yarısı yanlış numaraya gitti.'),
 s('Bütün adliyeleri tarat',50,H(3.2),'Aynı depodan altı adliyede daha çıktı.',O,'Depoların anahtarı bulunamadı.')]),
('di_kira',['bakan','bakan_yrd'],'disisleri','Unutulan kira','Bir yabancı temsilciliğin on iki yıldır kira ödemediği fark edildi. Onlar "Hatırlatmadınız ki" diyor.',[
 s('Nazik bir mektupla iste',80,H(1.4),'Bir hafta içinde faiziyle ödediler.',H(.3),'Mektup yanlış ülkeye gitmiş.'),
 s('Karşılıklı bina değişimi öner',55,H(2.4),'Çok daha değerli bir bina kazandık.',O,'Verdikleri binanın asansörü yoktu.'),
 s('Borcu kültür merkezi desteğine çevir',70,H(.4,memnuniyet=.1),'Ortak kültür merkezi açıldı.',O,'Merkezin adı üç aydır tartışılıyor.')]),
('ku_film',['bakan','bakan_yrd'],'ek_ad7aae55ee324d','Büyük film seti','Dev bir film ekibi ören yerinde çekim yapmak istiyor. Senaryoda bir ejderha antik tiyatroya konuyor.',[
 s('Yüksek kira ve sıkı koruma şartıyla izin ver',75,H(2.4),'Film dünyayı dolaştı, ziyaretçi sayısı katlandı.',H(.6),'Ejderha maketi yağmurda eridi.'),
 s('Başka bir ören yeri öner',80,H(1.4),'Az bilinen bir yer bir anda ünlendi.',O,'Ekip ulaşımı zor buldu.'),
 s('Yerli oyuncu ve ekip şartı koy',60,H(1.6,memnuniyet=.1),'Yüzlerce kişiye iş çıktı.',O,'Yapımcı düşünmek için süre istedi.')]),
('tc_tohum',['bakan','bakan_yrd'],'ek_cf7e880bcda046','Sandıktaki tohumlar','Bir ninenin sandığından yüz yıllık domates tohumu çıktı. Tadı efsane, büyük firmalar satın almak istiyor.',[
 s('Tohumu devlet adına tescil ettir',80,H(1.4),'Lisans geliri Hazine\'ye, ünü nineye kaldı.',O,'Tescil dosyası uzadı.'),
 s('Çiftçilere ücretsiz dağıt',75,dict(memnuniyet=.15,enflasyon=-.03),'Pazarda "Nine domatesi" tezgâhları kuruldu.',O,'Kargalar da çok sevdi.'),
 s('Yurt dışına satış anlaşması yap',55,H(2.4),'İlk tır yola çıktı.',H(-.2),'Domatesler yolda ketçaba döndü.')]),
# --- cumhurbaşkanı
('cb_iki_bakan',['cb'],None,'Bakanlar küstü','İki bakanın aynı projeyi sahiplendi ve törende yan yana durmuyorlar.',[
 s('İkisini aynı arabayla sahaya gönder',70,dict(memnuniyet=.1,buyume=.02),'Dönüşte ortak rapor getirdiler.',O,'Yol boyunca radyoyu açmışlar.'),
 s('Projeyi üçüncü bir bakana ver',55,H(2),'Yeni bakan projeyi yarı fiyatına bitirdi.',O,'Şimdi üç bakan küs.'),
 s('Kurdeleyi birlikte kestir',85,M(.1),'Fotoğrafta ikisi de gülümsüyordu.',O,'Makas bir taneydi.')]),
('cb_mektup',['cb'],None,'Köy okulundan mektup','On iki öğrenci mektup yazmış: "Okulumuzun sobası tütüyor ama öğretmenimiz çok iyi. Siz de gelin."',[
 s('Habersiz git, sobayı kendin yak',75,M(.2),'Dönerken okulun kaloriferi için ekip yola çıkmıştı.',M(.05),'Sobayı yakamadın, öğretmen yaktı.'),
 s('Bütün sobalı okullar için plan yaptır',65,dict(memnuniyet=.25),'Bir kış geçmeden yüzlerce okul ısındı.',M(-.05),'Plan masada kaldı.'),
 s('Çocukları köşke davet et',85,M(.15),'Bahçede saklambaç oynandı. Ebe sendin.',O,'Kar yağdı, minibüs köyden çıkamadı.')]),
('cb_yatirimci',['cb'],None,'Masadaki büyük yatırım','Dev bir şirket "Fabrikayı size kurarım ama kararı bu akşam isterim" diyor.',[
 s('Şartlarını açıkça söyle, beklet',75,H(4),'Sabaha karşı senin şartlarınla imzaladılar.',O,'Şirket komşu ülkeyle de görüşmeye başladı.'),
 s('Hemen imzala',50,H(6,buyume=.03),'Hız fark yarattı, teminat aynı gün yattı.',H(-1.5),'Küçük harfli bir madde pahalıya patladı.'),
 s('Üç ili yarıştır',65,H(3,buyume=.05),'İller birbirinden iyi teklif hazırladı.',O,'Kaybeden iki il sitem etti.')]),
('cb_tatli',['cb'],None,'Zirvede tatlı krizi','Uluslararası zirvede ev sahibisin. İki lider aynı tatlıyı "Bizim milli tatlımız" diye övüyor ve ses yükseliyor.',[
 s('"Tatlıyı bölüşen dost kalır" de, tabağı ortaya koy',80,dict(memnuniyet=.1,buyume=.02),'Zirvenin en çok konuşulan anı oldu.',O,'Tabakta tek çatal vardı.'),
 s('Şefi çağır, tarihini anlattır',60,M(.05),'Şef üç dilde anlattı, herkes tarif istedi.',O,'Şef üçüncü bir ülkenin adını verdi.'),
 s('Kahve servisini başlat',85,O,'Konu değişti, anlaşma imzalandı.',O,'Bu kez kahvenin adı tartışıldı.')]),
# --- yargı
('ym_emoji',['ym_uye'],None,'Delil: bir gülücük','Davanın kaderi bir mesajdaki gülen yüz simgesine kaldı. Bir taraf "Şakaydı", diğeri "Tehditti" diyor.',[
 s('Bütün yazışmayı baştan oku',85,O,'Bağlam her şeyi aydınlattı. Karar örnek gösterildi.',O,'Yazışma dört bin sayfaymış.'),
 s('Dil bilimci dinle',70,O,'Uzman görüşü kararın temelini oluşturdu.',O,'Uzman raporuna gülen yüz koymuş.'),
 s('Tarafları yeniden dinle',75,O,'İkisi de salonda güldü ve uzlaştı.',O,'Bu kez duruşmada tartıştılar.')]),
('ym_horoz',['ym_uye'],None,'Davalı: bir horoz','Komşusu sabah dörtte öten horozdan şikâyetçi. Horozun sahibi onu duruşmaya getirmiş.',[
 s('Yerinde keşif yap',75,O,'Saat dörtte kalktın. Komşu haklıydı ama horoz da çok güzel ötüyordu.',O,'Horoz o sabah ötmedi.'),
 s('Komşuluk için orta yol öner',80,O,'Kümes bahçenin öbür ucuna taşındı, herkes mutlu.',O,'Öbür uçtaki komşu da dava açtı.'),
 s('Benzer kararları araştır',70,O,'Bin dokuz yüz yetmişten bir "eşek kararı" yol gösterdi.',O,'Bulduğun kararların hepsi kediyle ilgiliydi.')]),
('ym_baski',['ym_uye'],None,'Gece gelen telefon','Tanımadığın biri aradı: "Yarınki dosyada doğru karar verirsiniz inşallah."',[
 s('Tutanak tut, kurula bildir',90,O,'Yargının tarafsızlığı güçlendi.',O,'Numara bir ankesörlü telefon çıktı.'),
 s('Telefonu kapat, işine bak',75,O,'Kararını yalnız dosyaya göre verdin.',O,'Aynı kişi ertesi gün yine aradı.'),
 s('Kim olduğunu sor',50,O,'Karşı taraf adını söylemeden kapattı, bir daha da aramadı.',O,'Meğer yanlış numaraymış, adam maç hakemini arıyormuş.')]),
('ym_kayip',['ym_uye'],None,'Kaybolan sayfa','Karar günü dosyanın 47. sayfası ortada yok. Avukatlar birbirine bakıyor.',[
 s('Duruşmayı ertele, sayfayı buldur',85,O,'Sayfa fotokopi makinesinin içinden çıktı.',O,'Makineden başka bir davanın sayfası çıktı.'),
 s('Taraflardan suretini iste',75,O,'İki suret birbirini tuttu, karar verildi.',O,'İki suret birbirini tutmadı.'),
 s('Bütün arşivi dijitale taşıt',55,O,'Bir daha hiçbir sayfa kaybolmadı.',O,'Taranırken 48. sayfa da kayboldu.')]),
# --- merkez bankası
('mb_sizinti',['tcmb_bsk'],None,'Faiz kararı öncesi fısıltı','Bir gazeteci "Kararı biliyoruz" diye yazdı. Piyasa kıpırdanıyor.',[
 s('Kararın verilmediğini açıkla',80,dict(enflasyon=-.03),'Piyasa sakinleşti.',dict(enflasyon=.02),'Açıklama merakı artırdı.'),
 s('Sus, takvime uy',70,dict(enflasyon=-.02),'Ağırbaşlılık güven verdi.',dict(enflasyon=.03),'Sessizlik "doğru" sayıldı.'),
 s('Sızıntının kaynağını araştır',55,O,'Kaynağın tahmini iyi bir ekonomist olduğu anlaşıldı.',O,'Haberi bir kafede duymuşlar.')]),
('mb_madeni',['tcmb_bsk'],None,'Bozuk para kıtlığı','Çarşıda kimse bozuk para bulamıyor. Esnaf para üstü yerine sakız veriyor.',[
 s('Kumbaraları açma kampanyası başlat',80,dict(memnuniyet=.1),'Bir haftada tonlarca bozuk para piyasaya döndü.',O,'Çocuklar kumbaralarını vermek istemedi.'),
 s('Yeni basım yaptır',75,dict(memnuniyet=.05,hazine=-.1),'Kasalar rahatladı.',H(-.2),'İlk partide rakam ters basılmış.'),
 s('Küçük ödemelerde kartı ücretsiz yap',60,dict(memnuniyet=.1,buyume=.01),'Pazarda bile kart geçmeye başladı.',O,'Pazarcı "Pos çekmiyor" dedi.')]),
('mb_altin',['tcmb_bsk'],None,'Yastık altındaki altınlar','Bir uzman, evlerdeki altının ekonomiye kazandırılmasını öneriyor. Nineler seni televizyonda dikkatle izliyor.',[
 s('Güvenli altın hesabı tanıt',65,H(3),'İlk ayda binlerce hesap açıldı.',O,'Nineler "Yastığım daha güvenli" dedi.'),
 s('Ninelerle canlı yayına çık',75,dict(memnuniyet=.1,hazine=1),'Sorularını tek tek cevapladın, güven arttı.',O,'Yayında bileziğini gösteren nineyi susturamadın.'),
 s('Kuyumcularla ortak çalış',70,H(2),'Altınlar kayıt altına girdi.',O,'Kuyumcular sıra numarası dağıtmak zorunda kaldı.')]),
# --- sözcüler
('sz_dil',SOZ,None,'Canlı yayında dil sürçmesi','Canlı yayında "kararlılıkla" diyecekken "karavanla" dedin: "Yolumuza karavanla devam ediyoruz."',[
 s('"Yer kalmadı ama sıkışırız" de',75,O,'Karavan şakası haftanın sevimli konusu oldu.',O,'Biri karavanın masrafını sordu.'),
 s('Düzelt ve devam et',85,O,'Kimse uzatmadı.',O,'Düzeltirken bir kez daha "karavan" dedin.'),
 s('Ertesi gün karavanla gel',55,O,'Gazeteciler sıraya girip fotoğraf çektirdi.',O,'Karavan park yerine sığmadı.')]),
('sz_soru',SOZ,None,'Cevabını bilmediğin soru','Bir gazeteci hiç hazırlanmadığın bir konuyu sordu. Arkandaki ekip de başını iki yana sallıyor.',[
 s('"Bilmiyorum, öğrenip döneceğim" de',85,O,'Akşam gerçekten döndün. Güvenilirliğin arttı.',O,'Dönmeyi unuttun, gazeteci unutmadı.'),
 s('Benzer bir konudan cevap ver',45,O,'Kimse fark etmedi.',O,'"Sorum bu değildi" dedi.'),
 s('Soruyu ilgili kuruma yönlendir',75,O,'Kurum aynı gün ayrıntılı açıklama yaptı.',O,'Kurum da soruyu sana yönlendirmiş.')]),
('sz_kedi',SOZ,None,'Kürsüye çıkan kedi','Açıklamanın ortasında bir kedi kürsüye çıkıp mikrofonun önüne oturdu.',[
 s('Kucağına al, devam et',85,O,'Açıklamanı ilk kez herkes sonuna kadar izledi.',O,'Kedi metnin son sayfasını yırttı.'),
 s('"Yeni yardımcım" diye tanıt',75,O,'Kedinin adına hayran sayfası açıldı.',O,'Kedinin maaşını soran oldu.'),
 s('Görevliden almasını iste',50,O,'Kedi kibarca indirildi.',O,'Görevli kediye alerjikmiş.')]),
# --- kurumlar
('ku_sayman',KUR,None,'Kasada fazla para','Sayımda kasada olması gerekenden fazla para çıktı. Kimse nereden geldiğini bilmiyor.',[
 s('Bütün makbuzları tek tek karşılaştır',85,O,'Bir üye aidatını iki kez ödemiş. Parası geri verildi, çok sevindi.',O,'Makbuzlardan biri market fişi çıktı.'),
 s('Üyelere duyur, sahibini ara',75,O,'Sahibi aynı gün bulundu.',O,'On dört kişi "Benim" dedi.'),
 s('Bağımsız bir denetçi çağır',70,O,'Kasa kuruşu kuruşuna doğrulandı. Güven arttı.',O,'Denetçinin ücreti fazladan çıkan parayı geçti.')]),
('ku_salon',KUR,None,'Genel kurulda iki kişi','Üç yüz kişilik salon tuttun. Toplantıya yalnız iki üye geldi. Biri yanlış salona girmiş.',[
 s('Sandalyeleri çember yap, sohbete çevir',85,O,'O iki kişi en çalışkan gönüllülerin oldu.',O,'Yanlış gelen kişi çayını içip gitti.'),
 s('Üyeleri tek tek ara',70,O,'Bir saat sonra salon dolmuştu.',O,'Yarısı "Bugün müydü?" dedi.'),
 s('Toplantıyı internetten yap',75,O,'Katılım rekoru kırıldı.',O,'Kırk dakika boyunca "Sesim geliyor mu?" konuşuldu.')]),
('ku_unlu',KUR,None,'Beklenmedik destek','Ünlü bir sanatçı kurumunu sahnede övdü. Telefonlar kilitlendi, internet sayfası çöktü.',[
 s('Gönüllülerle telefon nöbeti kur',80,O,'Bir gecede yüzlerce yeni destekçi kazandın.',O,'Nöbetçiler sabaha karşı uyuyakaldı.'),
 s('Sanatçıya teşekkür ziyareti yap',75,O,'Bir sonraki etkinlikte sahneye çıkmaya söz verdi.',O,'Sanatçı turnedeymiş.'),
 s('İlgiyi kalıcı bir projeye çevir',60,O,'Proje sanatçının adıyla yıllarca sürecek.',O,'Proje hazır olana kadar ilgi dağıldı.')]),
('ku_afis',KUR,None,'Aynı güne iki etkinlik','Senin etkinliğinle şehrin büyük konseri aynı saate denk gelmiş. Üstelik karşı salonda.',[
 s('Konser kuyruğunda stant aç',75,O,'Bekleyenlerin yarısı üye formu doldurdu.',O,'Kuyruk beklediğinden hızlı ilerledi.'),
 s('Etkinliği iki saat öne al',80,O,'İkisine de gelen çok oldu.',O,'Konuşmacı eski saatte geldi.'),
 s('Konserin sanatçısını sahnene çağır',35,O,'Beş dakika uğradı, salon taştı.',O,'Güvenlik seni sahne arkasında yakaladı.')]),
('ku_miras',KUR,None,'Vasiyetten çıkan bina','Yaşlı bir üye vasiyetinde eski evini kuruma bırakmış. Ev bakımsız ama bahçesinde asırlık bir çınar var.',[
 s('Onarıp gençlere açık kütüphane yap',70,O,'Çınarın altı şehrin en sevilen okuma köşesi oldu.',O,'Onarım tahmin edilenden uzun sürüyor.'),
 s('Ailesiyle görüş, birlikte karar ver',85,O,'Aile çok duygulandı ve onarıma destek verdi.',O,'Aile kendi arasında anlaşamadı.'),
 s('Kiraya ver, geliri burs olsun',75,O,'İlk yıl üç öğrenci okudu.',O,'Kiracı çınarın yapraklarından şikâyetçi.')]),
]
