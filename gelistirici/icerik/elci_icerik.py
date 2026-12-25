import json
def s(m,p,ie,im,ke,km): return dict(m=m,p=p,ie=ie,im=im,ke=ke,km=km)
i=lambda **k:k
K=[
('ortak_yemek','Akşam yemeği krizi','hepsi','Büyükelçilikte resmî akşam yemeği veriyorsun. Baş konuğun son anda ailesiyle, on dört kişi daha gelerek kapıya dayandı. Aşçı "Yemek yetmez" diyor.',[
 s('Hepsini içeri al, yandaki lokantadan takviye iste',70,i(iliski=1.5,guven=.5),'Masa uzadı, sohbet de. Konuğun ertesi gün seni bizzat arayıp teşekkür etti.',i(iliski=-.3),'Takviye yemek iki saat gecikti. Konuklar nezaketle ama aç ayrıldı.'),
 s('Yemeği kokteyle çevir, herkes ayakta ağırlansın',85,i(iliski=.7),'Kimse planın değiştiğini anlamadı. Rahat bir akşam oldu.',i(guven=-.3),'Baş konuk oturacak yer aradı, erken kalktı.'),
 s('Yalnız davetlileri al, protokolden şaşma',55,i(guven=1.2),'Titizliğin takdir edildi: "Bu elçilikte işler düzgün yürüyor."',i(iliski=-1),'Kapıda kalan aile fotoğraf paylaştı. Tatsız bir haber çıktı.')]),
('mahsur_turist','Havalimanında mahsur kalanlar','hepsi','Yoğun kar yüzünden uçuşlar iptal oldu. 180 vatandaşımız havalimanında bekliyor, bazılarının ilacı bitmek üzere.',[
 s('Elçilik personeliyle havalimanına git, battaniye ve ilaç götür',80,i(guven=1.5,iliski=.5),'Vatandaşlar güvende. Yerel yetkililer iş birliğin için teşekkür etti.',i(guven=-.3),'Yol kapandı, yardım gece yarısını buldu.'),
 s('Yerel makamlardan otobüs ve otel iste',65,i(iliski=1.2,guven=.5),'İki saat içinde herkes sıcak odasındaydı. Güzel bir dayanışma örneği oldu.',i(iliski=-.5),'Talep dört ayrı masayı dolaştı. Vatandaşlar geceyi salonda geçirdi.'),
 s('Kriz hattı aç, telefonla yönlendir',90,i(guven=.4),'Herkese ulaşıldı, acil ilaçlar yerel eczaneden sağlandı.',i(guven=-.5),'Hat kilitlendi. "Kimse açmıyor" yakınmaları basına düştü.')]),
('tir_kuyrugu','Sınırda bekleyen kamyonlar','komsu','Sınır kapısında 300 kamyonumuz bekliyor. Yüklerin yarısı taze sebze. Karşı taraf yeni bir belge istiyor.',[
 s('Gümrük idaresiyle bu gece masaya otur',65,i(ticaret=2,iliski=.5),'Sabaha karşı geçici belge kabul edildi. Kamyonlar yola çıktı.',i(ticaret=-1),'Görüşme sonuçsuz kaldı. Domateslerin bir kısmı bozuldu.'),
 s('Belgeyi iki günde tamamla, kurala uy',85,i(guven=1,ticaret=.5),'Kural işledi, gelecekte aynı sorun yaşanmayacak.',i(ticaret=-.8),'Belge üç gün sürdü, yük sahipleri kızgın.'),
 s('Konuyu basına taşı',45,i(ticaret=2.5),'Haber ses getirdi, kapı aynı gün açıldı.',i(iliski=-1.5,gerilim=1),'Karşı taraf baskı altında kalmaktan hoşlanmadı.')]),
('yanlis_bayrak','Törende yanlış marş','hepsi','Açılış töreninde ülkemizin marşı yerine yanlışlıkla bir reklam müziği çaldı. Salon buz kesti. Herkes sana bakıyor.',[
 s('Gülümse, "Bir daha dinleyelim" de, havayı yumuşat',75,i(iliski=1.8),'Salon alkışa boğuldu. Akşam haberlerinde "zarif elçi" diye geçtin.',i(guven=-.5),'Şaka anlaşılmadı, sessizlik biraz daha uzadı.'),
 s('Ayakta sessizce bekle, doğrusu çalınsın',85,i(guven=.8),'Vakur duruşun takdir topladı. Ev sahibi resmen özür diledi.',i(iliski=-.2),'Doğru kayıt bulunana kadar on dakika geçti.'),
 s('Salonu terk et',35,i(guven=1.5),'Tepkin ciddiye alındı, tören sorumlusu değiştirildi.',i(iliski=-2,gerilim=1.5),'Küçük bir hata büyük bir soruna döndü.')]),
('kayip_valiz','Kayıp bakan valizi','hepsi','Ziyarete gelen heyetin valizleri başka bir şehre gitti. Görüşmeye bir saat var, heyet spor ayakkabıyla kaldı.',[
 s('Elçilik personelinin takım elbiselerini topla',70,i(guven=1,iliski=.5),'Kollar biraz kısa kaldı ama kimse fark etmedi. Görüşme çok iyi geçti.',i(iliski=-.2),'Bakanın ceketinin düğmesi görüşmenin ortasında fırladı.'),
 s('Ev sahibine durumu açıkça anlat',80,i(iliski=1.3),'Karşı heyet de ceketlerini çıkardı. Yılın en samimi görüşmesi oldu.',i(guven=-.4),'"Hazırlıksız geldiler" yorumu yapıldı.'),
 s('Görüşmeyi iki saat ertele',60,i(guven=.4),'Valizler yetişti, program aksamadan sürdü.',i(iliski=-1),'Karşı tarafın programı doluydu, görüşme kısaldı.')]),
('ogrenci_bursu','Öğrencilerin denklik sorunu','hepsi','Üniversitede okuyan gençlerimiz kapında: diplomalarının denkliği aylardır çıkmıyor, bir kısmı iş teklifini kaybetmek üzere.',[
 s('Eğitim kurumlarıyla ortak komisyon kur',60,i(guven=1.5,iliski=.7),'Komisyon ilk haftada 60 dosyayı sonuçlandırdı.',i(guven=-.3),'Komisyon kuruldu ama ilk toplantı bir türlü yapılamadı.'),
 s('Dosyaları tek tek kendin takip et',80,i(guven=.8),'Gençler elçiliğin duvarına teşekkür notu astı.',i(guven=-.2),'Dosyaların yarısında belge eksik çıktı.'),
 s('Üst düzey bir randevuda konuyu aç',50,i(iliski=1.8,guven=.8),'Tek cümleyle çözüldü: "Bu iş bu hafta biter."',i(iliski=-.7),'Konu yanlış masada açıldı, muhatabın alındı.')]),
('mutfak_tartismasi','Bu yemek kimin?','hepsi','Bir yemek yarışmasında en sevilen tatlımız başka bir adla ve "yerel buluş" diye tanıtıldı. Sosyal medya karıştı.',[
 s('Ortak tatlı günü düzenle, iki usta yan yana yapsın',75,i(iliski=2),'Kuyruk iki sokağı doldurdu. Tartışma yerini tatlıya bıraktı.',i(iliski=-.3),'Hangi ustanınki daha iyi tartışması çıktı.'),
 s('Tarihçilerle belgeli bir açıklama yayımla',65,i(guven=1.2),'Açıklama sakin ve sağlam bulundu, yarışma metni düzeltildi.',i(gerilim=.8),'Karşı taraf da kendi belgesini yayımladı. Tartışma uzadı.'),
 s('Hiç girme, gündem değişsin',85,i(guven=.2),'İki gün sonra kimse hatırlamıyordu.',i(iliski=-.4),'Sessizliğin kabullenmek sayıldı.')]),
('is_forumu','Fuarda boş kalan alan','hepsi','Büyük ticaret fuarında ülkemize ayrılan alan bomboş: katılacak iki firma vazgeçti. Açılışa altı saat var.',[
 s('Şehirdeki Türk esnafı topla, alanı onlar kursun',70,i(ticaret=2.5,iliski=.5),'Fuarın en kalabalık köşesi oldu. Kartvizit yetmedi.',i(ticaret=-.4),'Alan kuruldu ama elektrik öğlene bağlandı.'),
 s('Çay ocağı kur, gelenle sohbet et',80,i(iliski=1.2,ticaret=.7),'Çaya gelen kaldı. Üç firma görüşme istedi.',i(ticaret=-.2),'Çay çok beğenildi, iş konuşan olmadı.'),
 s('Alanı iade et, seneye iyi hazırlan',60,i(guven=.6),'Fuar yönetimi seneye daha iyi bir yer sözü verdi.',i(ticaret=-1.5),'Boş alanın fotoğrafı ekonomi sayfalarına düştü.')]),
('balikci','Yanlış sularda bir balıkçı','komsu','Pusulası bozulan bir balıkçı teknemiz komşu sulara girmiş. Kaptan ve iki tayfa karakolda, telefonda ağlıyor.',[
 s('Hemen karakola git, tercümanlığı kendin yap',75,i(guven=1.3,iliski=.7),'Yanlış anlama bir saatte çözüldü. Kaptan akşam evindeydi.',i(guven=-.3),'Evrak eksik çıktı, tayfa geceyi orada geçirdi.'),
 s('Resmî yazıyla serbest bırakılmalarını iste',70,i(guven=.8),'Yazı yerini buldu, üç gün içinde döndüler.',i(gerilim=1),'Yazının tonu sert bulundu, iş uzadı.'),
 s('Sahil güvenlikler arası doğrudan hat öner',45,i(iliski=1.5,gerilim=-2),'Hat kuruldu. Bir daha böyle bir şey yaşanmayacak.',i(iliski=-.6),'Öneri "önce bu işi bitirelim" denerek geri çevrildi.')]),
('konser_vizesi','Sanatçının vizesi','hepsi','Dostluk konserine gelecek 40 kişilik halk oyunları ekibinin vizesi çıkmadı. Biletler tükenmiş, konser yarın akşam.',[
 s('Bizzat başvur, ekibe kefil ol',65,i(iliski=1.7,guven=.5),'Ekip son uçağa yetişti. Salon ayakta alkışladı.',i(guven=-.8),'Vize çıktı ama iki kişi dönüş uçağını kaçırdı. Kefil sendin.'),
 s('Şehirdeki gönüllülerden yeni ekip kur',55,i(iliski=2.2),'Provasız halay, gecenin en sevilen anı oldu.',i(iliski=-.6),'Ekip sağa dönerken yarısı sola döndü.'),
 s('Konseri bir ay ertele, bilet ücretlerini iade et',85,i(guven=.6),'Şeffaf davranman olumlu karşılandı.',i(iliski=-.5),'İade gecikti, organizatör zor durumda kaldı.')]),
('sizan_not','Yanlış kişiye giden not','hepsi','Heyetin "bugünkü yemek çok tuzluydu" notu yanlışlıkla ev sahibinin protokol müdürüne gitti.',[
 s('Hemen ara, özür dile ve gül',75,i(iliski=1.5),'Müdür kahkaha attı: "Haklısınız, ben de yiyemedim."',i(iliski=-.5),'Aşçı müdürün kardeşiymiş.'),
 s('Ertesi gün bir kutu lokumla ziyaret et',80,i(iliski=.9,guven=.3),'Lokum kutusu yarım saatte bitti, mesele kapandı.',i(iliski=-.2),'Müdür şeker yemiyormuş ama niyetin anlaşıldı.'),
 s('Görmezden gel',50,i(guven=.3),'Müdür notu hiç açmamış.',i(iliski=-1.3,guven=-.5),'Not elden ele dolaştı.')]),
('yatirimci','Kararsız yatırımcı','hepsi','Büyük bir firma ülkemizde fabrika açmayı düşünüyor. Son görüşmede "Üç ülke arasında kaldık" dediler.',[
 s('Onları ülkeye davet et, sahayı gezdir',60,i(ticaret=3),'Gezi kararı değiştirdi. İlk kazma için tarih konuşuluyor.',i(ticaret=-.5),'Gezi günü yağmur bastırdı, saha görülemedi.'),
 s('Rakamlarla dolu bir dosya hazırla',80,i(ticaret=1.5,guven=.3),'Dosya yönetim kurulunda tek tek okundu.',i(ticaret=-.3),'Dosyada bir tablo eski yıldan kalmış.'),
 s('Sorunlarını sor, tek tek çözüm öner',70,i(guven=1.2,ticaret=1),'"Bizi dinleyen ilk ülke siz oldunuz" dediler.',i(guven=-.3),'Sorunların bir kısmı elçiliği aşıyordu.')]),
('gerginlik_mesaji','Sert bir gazete başlığı','gergin','Yerel bir gazete ülkemizi hedef alan ağır bir başlık attı. Telefonların susmuyor, herkes ne diyeceğini bekliyor.',[
 s('Gazeteye bir yazı gönder, yanıtını orada ver',70,i(iliski=1,gerilim=-2),'Yazın birinci sayfadan girdi. Hava yumuşadı.',i(gerilim=.6),'Yazı kısaltılarak yayımlandı, asıl cümle kayboldu.'),
 s('Yayın yönetmenini kahveye çağır',60,i(iliski=1.5,gerilim=-1.5),'İki saatlik sohbetin ardından ortak bir röportaj çıktı.',i(iliski=-.4),'Davet "baskı" diye haber oldu.'),
 s('Resmî kınama yayımla',50,i(guven=1),'Hükûmet gazetenin görüşünün kendilerini bağlamadığını açıkladı.',i(gerilim=2,iliski=-1),'Kınama yeni bir başlık doğurdu.')]),
('kedi','Elçiliğin kedisi','hepsi','Elçiliğin kedisi komşu elçiliğin bahçesindeki süs havuzunda balık tutarken görüntülendi. Video iki milyon kez izlendi.',[
 s('Kedinin ağzından bir özür mektubu yayımla',80,i(iliski=2),'Komşu elçilik "Balık davetimizdir" diye yanıt verdi. Yılın dostluk videosu oldu.',i(guven=-.4),'Bazıları şakayı fazla hafif buldu.'),
 s('Yeni balıklar alıp bizzat götür',85,i(iliski=1,guven=.4),'Havuz başında çay içildi, kedi de katıldı.',i(iliski=-.1),'Aldığın balıklar havuzdakileri yemiş.'),
 s('"Kedi bizim değil" de',30,i(guven=.2),'Konu kapandı. Kedi alındı ama belli etmedi.',i(guven=-1.5),'Kedinin tasmasında elçiliğin arması varmış.')]),
('saglik_yardimi','Acil ilaç talebi','hepsi','Bulunduğun şehirdeki çocuk hastanesinde nadir bir ilaç tükendi. İlaç Türkiye\'de üretiliyor, hastane senden yardım istiyor.',[
 s('İlk uçakla göndert, kargoyu kendin karşıla',75,i(iliski=2,guven=1.5),'İlaç vaktinde yetişti. Hastane bahçesine bir teşekkür fidanı dikildi.',i(iliski=.2),'Uçak rötar yaptı, ilaç bir gün geç ulaştı ama ulaştı.'),
 s('Sağlık kurumları arasında kalıcı anlaşma öner',50,i(guven=2,iliski=1),'Anlaşma imzalandı, bir daha ilaç tükenmeyecek.',i(guven=-.5),'Görüşmeler sürerken hastane başka yerden buldu.'),
 s('Üretici firmayla hastaneyi buluştur',85,i(ticaret=1.2,iliski=.5),'Firma düzenli tedarikçi oldu.',i(iliski=-.3),'Fiyatta anlaşamadılar.')]),
('eski_harita','Hediye paketi','komsu','Karşı heyete vereceğin tarihî harita baskısında tartışmalı bir sınır çizgisi olduğu törene on dakika kala fark edildi.',[
 s('Haritayı bırak, elçilikteki el dokuması kilimi ver',85,i(iliski=1.2),'Kilim başköşeye asıldı. Haritayı kimse duymadı.',i(iliski=-.2),'Kilimin arkasında fiyat etiketi kalmış.'),
 s('Hediyeyi değiştirme, konuşmada açıkla',35,i(guven=2),'Dürüstlüğün şaşırttı ve saygı uyandırdı.',i(iliski=-2,gerilim=2),'Açıklama daha çok soru doğurdu.'),
 s('Hediyeyi sonraki ziyarete bırak',70,i(guven=.4),'"Sürprizi sakladık" cümlesi gülümsetti.',i(iliski=-.6),'Karşı taraf hediyesini verdi, sen elin boş kaldın.')]),
('spor_dostluk','Dostluk maçı','hepsi','Elçilikler arası dostluk maçında son dakika penaltısı kazandınız. Topun başında sen varsın. Karşı kalede ev sahibi ülkenin bakanı.',[
 s('Köşeye vur, golünü at',65,i(guven=.8,iliski=.6),'Bakan "Güzel vurdun" diyip elini sıktı. Fotoğraf çok konuşuldu.',i(iliski=-.4),'Gol oldu ama bakan bileğini burktu.'),
 s('Topu nazikçe kalecinin kucağına bırak',75,i(iliski=1.6),'Stat gülmekten kırıldı. Bakan seni yemeğe davet etti.',i(guven=-.5),'"Acıdılar" yorumu yapıldı.'),
 s('Panenka dene',40,i(iliski=2.5,guven=.5),'Top ağlara süzüldü, bakan bile alkışladı.',i(iliski=.3),'Top bakanın kucağına düştü. Yılın en çok izlenen videosu oldu.')]),
('gurbetci_okulu','Kapanmak üzere olan Türkçe sınıfı','hepsi','Hafta sonu Türkçe dersi verilen okul salonu boşaltılıyor. 85 çocuk dersliksiz kalacak.',[
 s('Elçiliğin toplantı salonunu çocuklara aç',85,i(guven=1.2),'Toplantılar artık resimli duvarların önünde yapılıyor.',i(guven=-.2),'Salon küçük geldi, dersler ikiye bölündü.'),
 s('Belediyeden yeni bir salon iste',60,i(iliski=1.5,guven=.5),'Belediye daha büyük bir salonu ücretsiz verdi.',i(iliski=-.4),'Talep bekleme listesinin sonuna yazıldı.'),
 s('Yerel okulla ortak kültür kulübü kur',50,i(iliski=2.3),'Kulübe yerel çocuklar da yazıldı. Şimdi 140 kişiler.',i(guven=-.4),'Müfredat konusunda anlaşılamadı.')]),
]
assert len({k[0] for k in K})==len(K)
