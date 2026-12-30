/* 02.12.2026 · YARDIM MERKEZİ ("Nasıl yapılır?") + SADE GÜNDEM — sürüm 2026.12.02-5
   Sorun (Ercan): "Oyun çok karışık ve detaylı; oyuncular neyin nerede olduğunu bulamıyor, anlamadan bırakıyor."
   Ölçüm (30.11–01.12 kayıtları, 293 hesap): %75'i yalnız 1 gün oynadı; %38'i partiye katıldı; ek işe başlayanların yarısı ücretini almadı.
   Gündem'de "İlk adımların" kartı 2 ekran aşağıdaydı (TV, pano, basın, Kürsü kartlarının altında).

   Bu modül hiçbir özelliği kaldırmaz ya da kilitlemez; sunucuya yeni çağrı yapmaz (soru-cevaplar pakettedir):
     1) Nasıl yapılır? ekranı: soru yazarak ya da konu seçerek ara; her cevap 2-4 kısa adım + "Beni oraya götür" düğmesi.
        Girişler: her ekranda başlığın yanındaki ? düğmesi (rehber.js), Menü çekmecesi (en üstte + menü aramasının sonuçlarında),
        Profil, sade Gündem'deki "Ne yapmak istiyorsun?" kutuları.
     2) Sade Gündem (yeni oyuncu görünümü): İlk adımların en üste gelir, altında 6 niyet kutusu; TV, pano, basın, Kürsü, Arena gibi
        vitrin kartları "Gündemin tamamını göster" düğmesinin arkasına katlanır. Yalnız bu sürümden SONRA kayıt olan hesaplarda
        kendiliğinden açılır (ilk 7 gün ya da çekirdek adımlar bitene kadar); herkes Nasıl yapılır? ekranından açıp kapatabilir.
     3) Siyasetçi gözüyle başlangıç (02.12.2026, -5): "Siyaset bilen, hevesli ama ayrıntıyla uğraşmak istemeyen oyuncu" için
        - Oyun tarzı (Siyaset · İş dünyası · Hepsi): tek dokunuş; niyet kutuları buna göre değişir. Varsayılan Siyaset.
        - "Türkiye'de şu an" kartı: Meclis dağılımı, açık/sıradaki seçim, oy hakkının durumu ve partisi yoksa "Partini seç".
        - Parti seçici: partiler tek listede (ideoloji, slogan, üye, vekil, ittifak) ve her satırda "Katıl" düğmesi.
          Gündem'den iki dokunuşla partiye girilir; Partiler ekranında partisi olmayana en üstte gösterilir.
        Yalnız mevcut RPC'ler okunur (partiler, parti_kimlikleri, meclis; 2 dk bellekte), yazma yalnız partiye_katil (mevcut işlev).
   Yeni soru eklemek: aşağıdaki S(...) satırlarına bir satır ekle. "git" anahtarları GIT tablosundadır. */
(function () {
  "use strict";
  if (window.SO_YARDIM) return;
  var SADE_BAS = Date.parse("2026-12-02T00:00:00+03:00");   // sade Gündem yalnız bu andan sonra açılan hesaplarda kendiliğinden
  var SADE_GUN = 7;

  var esc = function (x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
  var fn = function (ad) { var f = window[ad]; return typeof f === "function" ? f : null; };
  var Dx = function () { try { return typeof D !== "undefined" ? D : null; } catch (_) { return null; } };
  var norm = function (x) { return String(x || "").toLocaleLowerCase("tr-TR").replace(/[ıİ]/g, "i").replace(/ğ/g, "g").replace(/ü/g, "u").replace(/ş/g, "s").replace(/ö/g, "o").replace(/ç/g, "c").replace(/â/g, "a").replace(/î/g, "i").replace(/û/g, "u").replace(/[^a-z0-9 ]+/g, " "); };
  var ls = function (k, v) { try { if (v === undefined) return localStorage.getItem(k); if (v === null) localStorage.removeItem(k); else localStorage.setItem(k, v); } catch (_) { return null; } };
  var bildir = function (m, h) { var t = fn("toast"); if (t) t(m, h); };

  /* ------------------------------------------------------------------ Gidilecek yerler */
  function sekme(k) { var f = fn("sekmeAc"); if (f) f(k); }
  function ac(ad, arg) { var f = fn(ad), e = fn("ekranAc"); if (!f || !e) return false; e(function () { return arg === undefined ? f() : f(arg); }); return true; }
  function ekoSekme(s) { sekme("ekonomi"); var f = fn("soMenuSec"); if (f) setTimeout(function () { try { f("ekonomi", s); } catch (_) {} }, 60); }
  var GIT = {
    gundem: ["Gündem'e git", function () { sekme("gundem"); }],
    ilkadim: ["İlk adımlarıma git", function () { sekme("gundem"); setTimeout(function () { var el = document.getElementById("rhIlk"); if (el) el.scrollIntoView({ behavior: "smooth", block: "start" }); }, 900); }],
    menusec: ["Seçim düğmesini göster", function () { sekme("k_ben"); setTimeout(function () { var el = document.querySelector("#icerik .md-hsp"); if (el) el.scrollIntoView({ behavior: "smooth", block: "center" }); }, 300); }],
    menu: ["Menü'yü aç", function () { sekme("gundem"); var f = fn("soPaMenu"); if (f) setTimeout(f, 250); }],
    hayat: ["Hayat'a git", function () { sekme("hayat"); }],
    ekis: ["Ek işlere git", function () { var f = fn("ekIsAc"); if (f) f(); else if (!ac("ekIslerEkrani")) sekme("hayat"); }],
    fiyat: ["Statü ve şartları gör", function () { if (!ac("fiyatTarifesiEkrani")) sekme("ekonomi"); }],
    cuzdan: ["Cüzdan hareketlerini aç", function () { if (!ac("cuzdanEkrani")) sekme("hayat"); }],
    istihdam: ["İş ilanlarına git", function () { if (!ac("istihdamEkrani")) { var f = fn("ekIsAc"); if (f) f(); else sekme("hayat"); } }],
    parti: ["Partilere git", function () { sekme("parti"); }],
    partisec: ["Partileri incele", function () { partiSecAc(); }],
    sandik: ["Sandık'ı aç", function () { var f = fn("sandikAc"); if (f) f(); else { f = fn("soGundemTakvimAc"); if (f) f(); else sekme("gundem"); } }],
    secmen: ["Seçmen kartımı aç", function () { var f = fn("vatandaslikModal"); if (f) f(); else sekme("ben"); }],
    gecmis: ["Geçmiş seçimleri aç", function () { var f = fn("gecmisSecimlerModal"); if (f) f(); else sekme("ben"); }],
    ekonomi: ["Ekonomi'ye git", function () { sekme("ekonomi"); }],
    sirketlerim: ["Şirketlerim'e git", function () { ekoSekme("sirketlerim"); }],
    piyasa: ["Şirketler panosunu aç", function () { if (!ac("piyasaPanosuEkrani")) sekme("ekonomi"); }],
    rekabet: ["Rekabet Panosu'nu aç", function () { if (!ac("rekabetPanosuEkrani")) sekme("ekonomi"); }],
    ilan: ["İlan Meydanı'nı aç", function () { if (!ac("ilanMeydaniEkrani")) sekme("ekonomi"); }],
    mobilsube: ["Mobil Şube'yi aç", function () { if (!ac("mobilSubeEkrani")) sekme("ekonomi"); }],
    yatirim: ["Yatırım sekmesine git", function () { ekoSekme("piyasalar"); }],
    emlak: ["Emlak sekmesine git", function () { ekoSekme("emlak"); }],
    sohbet: ["Sohbet'e git", function () { sekme("sohbet"); }],
    kahve: ["Genel sohbete git", function () { if (window.REHBER && REHBER.git) REHBER.git("sohbet"); else sekme("sohbet"); }],
    ara: ["Oyuncu ara", function () { var f = fn("oyuncuAramaAc"); if (f) f(); else sekme("sohbet"); }],
    karakter: ["Karakterimi aç", function () { if (window.KRKE) KRKE.ac("hub"); else sekme("ben"); }],
    giyin: ["Giyin Kuşan'ı aç", function () { if (window.KRKE) KRKE.ac("magaza"); else sekme("ben"); }],
    carsi: ["Çarşı'yı aç", function () { if (window.CRS && CRS.acik()) CRS.ac(); else sekme("ekonomi"); }],
    cicekci: ["Çiçekçi'yi aç", function () { if (window.CCK && CCK.acik()) CCK.ac(); else sekme("k_toplum"); }],
    makamodam: ["Makam odamı aç", function () { if (window.KRKE) KRKE.ac("makamim"); else sekme("ben"); }],
    kursu: ["Kürsü'yü aç", function () { if (!ac("kursuEkrani")) sekme("gundem"); }],
    devlet: ["Devlet'e git", function () { sekme("devlet"); }],
    meclis: ["Meclis'e git", function () { sekme("meclis"); }],
    harita: ["Türkiye haritasını aç", function () { sekme("harita"); }],
    adliye: ["Adliye'ye git", function () { sekme("adliye"); }],
    avukatol: ["Avukat olma adımlarını aç", function () { var f = fn("avukatOlAc"); if (f) f(); else sekme("adliye"); }],
    dernek: ["Derneklere git", function () { sekme("dernek"); }],
    ben: ["Profilime git", function () { sekme("ben"); }],
    yonetim: ["Yönetime yaz", function () { var y = fn("yonetimeYazEkrani"), e = fn("ekranAc"); if (y && e) e(function () { return y(); }); else sekme("ben"); }],
    kurallar: ["Oyun kurallarını oku", function () { var f = fn("metinGoster"); if (f) f("kurallar"); else sekme("ben"); }],
    davet: ["Davet ekranını aç", function () { if (!ac("davetEkrani")) sekme("ben"); }],
    mentor: ["Yol arkadaşı bul", function () { if (!ac("smMentorEkrani")) sekme("ben"); }],
    magaza: ["Mağaza'yı aç", function () { if (!ac("magazaEkrani")) sekme("ben"); }],
    bildirim: ["Bildirimleri aç", function () { if (!ac("bildirimEkrani")) sekme("ben"); }]
  };

  /* ------------------------------------------------------------------ Sorular ve cevaplar
     S(id, konu, soru, [adımlar], yol, git, anahtar kelimeler, [ilgili sekmeler], ikinci git) */
  var KONU = [["bas", "Başlangıç"], ["para", "Para ve kıdem"], ["parti", "Parti"], ["secim", "Seçim ve oy"], ["sirket", "Şirket ve iş"], ["banka", "Banka ve yatırım"], ["sosyal", "Sohbet ve insanlar"], ["devlet", "Devlet ve Meclis"], ["hesap", "Hesabım"]];
  var SORU = [];
  function S(id, konu, soru, adim, yol, git, kel, sek, git2) { SORU.push({ id: id, konu: konu, s: soru, a: adim, yol: yol, git: git, kel: kel || "", sek: sek || [], git2: git2 }); }

  S("ilk", "bas", "Oyuna yeni başladım, ilk ne yapmalıyım?", [
    "Gündem'deki “İlk adımların” listesini sırayla yap. Her adımın yanında seni doğru yere götüren bir “Git” düğmesi var.",
    "Sırası: maaşını topla, portreni seç, sohbette (genel sohbet) selam ver, partileri incele (katılmak zorunlu değil), bir ek iş yap.",
    "Hepsini bitirince başlangıç ödülün cüzdanına yatar."
  ], "Alt menü › Gündem › İlk adımların", "ilkadim", "başla başlangıç yeni ilk adım ne yapmalıyım nereden başlarım anlamadım karışık görev", ["gundem"]);
  S("amac", "bas", "Bu oyunun amacı ne?", [
    "Türkiye'yi gerçek oyuncular yönetir; bot yoktur. Cumhurbaşkanı, bakan, milletvekili, belediye başkanı hep oyuncudur.",
    "Para ve kıdem kazan, bir partiye katıl, seçimlerde oy ver ya da aday ol.",
    "Siyasete girmek zorunda değilsin: şirket kurup iş insanı, avukat, gazeteci ya da dernek başkanı da olabilirsin."
  ], "", "kurallar", "amaç nedir ne oyunu nasıl oynanır mantığı hedef kazanmak", ["gundem"]);
  S("nerede", "bas", "Hangi bölüm nerede? Aradığımı nasıl bulurum?", [
    "Alt menüyü sağa sola kaydır: Gündem, Sohbet, Ekonomi, Devlet, Meclis, Parti, Seçim, Medya, Toplum ve Hesabım. Her sekme kendi konusundaki bölümleri toplar.",
    "Menü (telefonda üst çubuğun en sağındaki dört kareli düğme, geniş ekranda alt menünün sağı) oyunun bütün bölümlerini açar.",
    "Menü'nün üstündeki arama kutusuna “kredi”, “şirket kur”, “partiye katıl” gibi yaz; sonuca dokununca doğrudan oraya gidersin.",
    "Her ekranda başlığın yanındaki ? düğmesi bu rehberi açar."
  ], "Alt menü › Menü › arama kutusu", "menu", "nerede bulamıyorum menü bölüm arama kayboldum hangi ekran harita yol", ["gundem", "ben"]);

  S("menusec", "bas", "Eski menü ile yeni menü (Meydan) arasında nasıl geçerim?", [
    "Alt menüyü sola kaydır, en sondaki Hesabım'a gir.",
    "En üstteki “Ana ekran ve menü” kutusunda “Yeni (Meydan)” ya da “Eski menü”ye dokun. Oyun birkaç saniyede seçtiğin menüyle açılır.",
    "İstediğin kadar değiştirebilirsin; paran, partin ve hesabın aynı kalır."
  ], "Hesabım › Ana ekran ve menü", "menusec", "eski menü yeni menü meydan eski sürüm yeni sürüm geri dön değiştir ana ekran yanlışlıkla bastım eski görünüm", ["ben"]);

  if (window.KRKE ? KRKE.varMi() : (function () { try { return localStorage.getItem("krk-acik") === "true"; } catch (_) { return false; } })()) {   // 27.12.2026: sunucuda açıksa
  S("karakter", "hesap", "Karakterimi nasıl oluştururum? Sonradan değiştirebilir miyim?", [
    "Alt menüde Hesabım'a, sonra “Karakterimi oluştur” düğmesine dokun.",
    "Kadın ya da erkek seç; yüz, ten, saç, saç rengi, göz rengi ve erkeklerde sakal ile bıyık seç. Üstteki resim her seçimde değişir.",
    "“Devam et”e basınca özet çıkar. “Eminim, kaydet” dediğinde cinsiyetin ve görünüşün kalıcı olur, bir daha değiştirilemez.",
    "Karakterini yeni yüz ve saçlar gelmeden önce oluşturduysan Karakterim ekranında “Yeniden seç” düğmesi görünür. Bu hakkı bir kez kullanırsın; cinsiyetin değişmez, kıyafetlerin kalır.",
    "Kıyafetini, kombinlerini, biyografini ve makam odanı istediğin zaman değiştirebilirsin."
  ], "Hesabım › Karakterim", "karakter", "avatar karakter portre yüz saç ten göz sakal bıyık cinsiyet yeniden seç değiştir görünüş biyografi profil resmi", ["ben", "gundem"]);
  S("giyim", "hesap", "Kıyafet nasıl alırım ve giyerim?", [
    "Hesabım › Giyin Kuşan'ı aç. Ürüne dokunup “Üstümde gör” ile kendi karakterinde dene.",
    "Beğendiğini sepete ekle, sepetten satın al. Para cüzdanından düşer, parça gardırobuna girer.",
    "Hesabım › Karakterim › Gardırobum'da parçalara dokunarak giyin; “Kombini kaydet” ile sakla, sonra tek dokunuşla giy.",
    "Başörtüsü takılıyken mağazada ve gardıropta yalnız onunla giyilebilen parçalar seçilebilir. Kravat, klasik takım ceketiyle takılır."
  ], "Hesabım › Giyin Kuşan", "giyin", "kıyafet giyim elbise takım ayakkabı gözlük kravat başörtüsü mağaza gardırop kombin giyinmek satın al", ["ben", "ekonomi"], "karakter");
  S("makamodasi", "hesap", "Makam odamı nasıl döşerim, başkasının makamını nasıl ziyaret ederim?", [
    "Eşyaları Giyin Kuşan'ın “Oda” bölümünden al; Hesabım › Makam odam › Odanı döşe'den yerleştir.",
    "Birini ziyaret etmek için adına dokun, oyuncu kartında “Makamını ziyaret et”e bas.",
    "Makamında “Birlikte fotoğraf iste” dersen ev sahibine istek gider; kabul ederse karakterleriniz yan yana fotoğraf çektirir.",
    "Çekilen fotoğrafları Hesabım › Albümüm'de yayınlar, altına yazı ekler ya da kaldırırsın. Yayınlamadığın fotoğrafı yalnız ikiniz görürsünüz."
  ], "Hesabım › Makam odam", "makamodam", "makam oda döşe mobilya masa koltuk dekor ziyaret misafir fotoğraf albüm", ["ben"], "giyin");
  }
  if (window.CRS ? CRS.acik() : true) {   // 30.12.2026: Çarşı (carsi.js)
  S("carsi", "para", "Çarşı'dan nasıl mal alırım?", [
    "Ekonomi › Çarşı'ya gir. Bir ürüne dokununca onu satan mağazalar ucuzdan pahalıya sıralanır; “Al”a bas, adedi seç.",
    "Mağazalar bölümünden bir mağazaya girip ürünleri artıyla sepete koyabilir, hepsini tek seferde alabilirsin.",
    "Mal işletmenin kasasından ödenir ve stoğuna girer. Market market ürününü, lokanta yemek ürünlerini, kahve işletmesi kahve ürünlerini alır.",
    "“Dükkânım”da ürünlerini fotoğraflarıyla görür, stoğunu ve satış fiyatını değiştirirsin. Geri verilen mal yarı fiyatına alınır.",
    "Araba cüzdanından ödenir, garajına girer ve geri satılamaz. Kendi mağazandan alışveriş yapamazsın."
  ], "Ekonomi › Çarşı", "carsi", "çarşı mağaza ürün mal al stok toptan tedarik fiyat karşılaştır sepet market lokanta kahve araba araç galeri garaj altın kuyumcu", ["ekonomi"], "sirketlerim");
  }
  if (window.CCK ? CCK.acik() : true) {   // 30.12.2026: Çiçekçi (cicekci.js bu dosyadan sonra yüklenebilir; düğme basınca denetlenir)
  S("cicek", "sosyal", "Birine nasıl çiçek ya da çelenk gönderirim?", [
    "Toplum › Çiçekçi'ye gir, “Çiçek gönder”e bas ve oyuncunun adını yaz. Oyuncu kartındaki “Çiçek gönder” düğmesi de aynı yere götürür.",
    "Gül, buket ve orkide makam odasındaki masada; çelenk makam kapısında, kuşağında senin adınla durur. Kapıyı bütün oyuncular görür.",
    "Başkasının gönderdiği çelenge adını ekleyebilirsin. 10 kişi olunca dev çelenge dönüşür.",
    "Sana gelen çiçeğe teşekkür edebilir, geri çevirebilir ya da karşılığında bir hayır eserine bağış yapabilirsin. İstemiyorsan “Bana gelenler”in altından çiçek almayı kapat.",
    "Çiçek oy, kıdem ya da güç kazandırmaz."
  ], "Toplum › Çiçekçi", "cicekci", "çiçek çelenk siyah çelenk gül buket orkide gönder tebrik kutla protesto kapı çiçekçi dükkân", ["toplum", "ekonomi"], "makamodasi");
  }

  S("para", "para", "Nasıl para kazanırım?", [
    "Maaş: kumbaran gün boyu kendiliğinden dolar. Gündem'in üstündeki “Maaş kumbarası” kartından Topla'ya bas.",
    "Ek iş: Hesabım sekmesinin başındaki “Ek İşler” şeridine dokun. Günde 5 hakkın var; bir iş seç, süresi dolunca ücretini al.",
    "Seçilir ya da atanırsan (vekil, belediye başkanı, bakan…) makam maaşı alırsın.",
    "Para biriktikçe: bir şirkette işe gir, kendi şirketini kur ya da yatırım yap."
  ], "Gündem › Maaş kumbarası · Hesabım › Ek İşler", "ekis", "para kazan zengin gelir kazanç nasıl para yapılır fakir param yok", ["gundem", "hayat", "ekonomi"]);
  S("maas", "para", "Maaşımı nereden toplarım?", [
    "Gündem'in en üstünde “Maaş kumbarası” kartı var; Topla'ya bas. Aynı düğme Menü › Hayat'ta da bulunur.",
    "Günün ilk toplaması +1 kıdem verir.",
    "Kumbara dolunca birikme durur; günde en az bir kez topla."
  ], "Alt menü › Gündem › Maaş kumbarası › Topla", "gundem", "maaş kumbara topla aylık ücret nerede", ["gundem", "hayat"]);
  S("ekis", "para", "Ek iş nasıl yapılır?", [
    "Alt menüyü sola kaydır, en sondaki Hesabım'a gir. Baştaki “Ek İşler” şeridine dokun, listeden bir iş seç ve başlat.",
    "İşin süresi dolunca aynı ekrana dön ve ücretini al. İlk 3 gününde ücret süre dolunca kendiliğinden yatar; ilk işin de yalnız 10 dakika sürer.",
    "Günde 5 hakkın var; gece 00.00'da yenilenir."
  ], "Alt menü › Hesabım › Ek İşler", "ekis", "ek iş meslek çalış garson kurye günlük hak ücret al iş bitti", ["gundem", "hayat"]);
  S("kidem", "para", "Kıdem nedir, nasıl artar?", [
    "Kıdem, oyundaki tecrübe puanındır; statünü (rütbeni) belirler.",
    "Her gün ilk maaş toplaması +1, seçimde oy kullanmak +3 kıdem verir. Mitinge katılmak, parti görevleri ve Meclis oylamaları da kazandırır.",
    "Kıdem arttıkça maaşın yükselir; şirket, dernek, parti kurma hakları açılır."
  ], "Ekonomi › Fiyat Tarifesi · statü hakları", "fiyat", "kıdem puan tecrübe seviye level artır yükselt", ["hayat", "ben"]);
  S("kidem_dusus", "para", "Kıdem neden düşer?", [
    "Kesinleşen cezalar kıdemini o anki kıdeminin yüzdesi kadar düşürür; düştüğünde bildirim gelir.",
    "Aynı hafta 3. sohbet susturması %2, uzaklaştırma %5, ağır ihlal (bölücü içerik, ağır hakaret, tehdit) %10, mahkûmiyet %3–10, rüşvet/seçim şaibesi %15, MASAK el koyması %10 (ihtar %3), Meclis'te kınama %2, geçici çıkarma %4, partiden ihraç %5, kanuni takibe düşen kredi %3.",
    "30 gün içinde 2. ceza 1,5 kat, sonrakiler 2 kat; tek cezada en fazla bir statü düşülür. Ceza bozulursa kıdemin geri verilir. Oyuna girmemek, seçim kaybetmek, partiden kendi isteğinle ayrılmak kıdem düşürmez."
  ], "Ekonomi › Fiyat Tarifesi › Kıdem neyle düşer?", "fiyat", "kıdem düştü azaldı ceza kaybı statü düştü neden", ["hayat", "ben"]);
  S("statu", "para", "Statüler (rütbeler) ne işe yarar?", [
    "Yeni Gelen (0 kıdem) → Vatandaş (10): şirket, dernek, gazete kurabilirsin.",
    "Saygın Vatandaş (30): parti kurma başvurusu ve ajans. Kanaat Önderi (75): banka kurma.",
    "Duayen (150) ve Yaşayan Efsane (300): onur unvanı, daha çok şirket hakkı.",
    "Her basamak maaşına prim ekler. Güncel şartların tamamı Fiyat Tarifesi'ndedir."
  ], "Ekonomi › Fiyat Tarifesi", "fiyat", "statü rütbe vatandaş yeni gelen saygın kanaat önderi duayen efsane hak", ["hayat", "ben", "ekonomi"]);
  S("cuzdan", "para", "Param nereye gitti? Gelir ve giderimi nerede görürüm?", [
    "Üst çubuktaki para tutarına dokun: son gelen ve giden bütün paralar kaynağıyla listelenir.",
    "Maaştan kesilen vergiler ve paranın durduğu yerler (banka, şirket kasası, mülk) de orada."
  ], "Üst çubuk › para tutarı", "cuzdan", "param nereye gitti eksildi kesinti vergi hareket döküm harcama", ["hayat", "ekonomi"]);
  S("isegir", "para", "Bir şirkette işe nasıl girerim?", [
    "Alt menüyü sola kaydır, en sondaki Hesabım'a gir ve “Ek İşler” şeridine dokun.",
    "“İş Hayatı” kartındaki “İş ilanlarına bak” düğmesine bas; açık iş ilanlarını gör ve başvur.",
    "Patron kabul ederse günde bir kez mesai yapıp maaşını alırsın (bir ek iş hakkı kullanır).",
    "Başvurmak için hesabının en az 24 saatlik olması gerekir."
  ], "Alt menü › Hesabım › Ek İşler › İş ilanlarına bak", "istihdam", "işe gir çalışan personel iş ilanı mesai maaşlı iş başvuru", ["hayat", "ekonomi"]);

  S("partikatil", "parti", "Bir partiye nasıl katılırım (kaydolurum)?", [
    "Alt menüde Parti sekmesine, sonra Partiler'e dokun.",
    "Listeden bir partiye dokun; ideolojisini, genel başkanını ve üye sayısını gör.",
    "Parti sayfasındaki “Partiye katıl” düğmesine bas ve onayla. Ücretsizdir; istediğin zaman değiştirebilirsin.",
    "Bazı partiler üyeleri başvuruyla alır: başvurun kabul edilince üye olursun. Beklerken başvurunu parti sayfasından geri çekebilirsin.",
    "Partiye katılmak zorunlu değildir; bağımsız kalıp oy verebilir, bağımsız aday olabilirsin."
  ], "Alt menü › Menü › Partiler › parti › Partiye katıl", "partisec", "parti katıl kaydol üye ol üyelik partiye gir kayıt hangi parti seç", ["parti", "gundem"], "parti");
  S("partidegis", "parti", "Partimi nasıl değiştiririm ya da partiden nasıl ayrılırım?", [
    "Başka bir partinin sayfasında “Partiye katıl”a basarsan eski partinden kendiliğinden ayrılırsın.",
    "Yalnız ayrılmak için Partiler'de kendi partinin sayfasını aç; ayrılma düğmesi oradadır.",
    "Dikkat: sonuçlanmamış adaylıkların düşer; parti içi seçimlerde oy için yeniden beklemen gerekebilir."
  ], "Menü › Partiler › parti sayfası", "parti", "parti değiştir ayrıl istifa çık başka partiye geç", ["parti"]);
  S("partikur", "parti", "Kendi partimi nasıl kurarım?", [
    "Parti kurmak bilerek zordur: Saygın Vatandaş statüsü (30 kıdem), kurucular kurulu (seninle birlikte 7 oyuncu) ve kuruluş bedeli gerekir.",
    "Önce ekibini topla; kurucu davetlerini Menü aramasına “kurucular kurulu” yazarak yönetirsin.",
    "Güncel şartlar ve bedeller: Fiyat Tarifesi › Parti kurmak."
  ], "Ekonomi › Fiyat Tarifesi › Parti kurmak", "fiyat", "parti kur kurucu yeni parti aç şart kaç kişi", ["parti"]);
  S("gb", "parti", "Genel başkan nasıl seçilir?", [
    "Genel başkanı parti üyeleri kurultayda oylarıyla seçer; kurultay her ay yapılır.",
    "Önce adaylık başvurusu, sonra oylama gelir. Tarihleri Sandık'ta görürsün.",
    "Parti içi seçimde oy kullanmak için başvurular açılmadan önce üye olmuş olman gerekir."
  ], "Gündem › Sandık", "sandik", "genel başkan kurultay parti içi seçim lider başkan adayı", ["parti"]);
  S("partisohbet", "parti", "Partimin sohbeti ve duyuruları nerede?", [
    "Alt menüden Sohbet'e gir. Kanallar listesinde partinin kanalı ve Parti Duyuruları görünür.",
    "Duyuruları genel başkan, yardımcıları ve parti sözcüsü yazar; parti kanalında bütün üyeler konuşur."
  ], "Alt menü › Sohbet › Kanallar", "sohbet", "parti sohbet kanal duyuru grup yazışma", ["parti", "sohbet"]);

  S("takvim", "secim", "Seçimler ne zaman?", [
    "Gündem'in en üstündeki Sandık'a dokun: bütün seçimlerin takvimi, sıradaki aşama ve geri sayım oradadır.",
    "Her ay üç büyük seçim döner: belediye seçimi, parti kurultayı ve genel seçim (milletvekili + Cumhurbaşkanı).",
    "Sıra her seçimde aynıdır: adaylık başvurusu → ön seçim → sandık → sonuç."
  ], "Alt menü › Gündem › Sandık", "sandik", "seçim ne zaman takvim tarih saat sıradaki seçim genel seçim belediye seçimi", ["gundem", "parti", "meclis", "harita"]);
  S("oy", "secim", "Nasıl oy kullanırım?", [
    "Sandık açıkken Gündem'in üstündeki Sandık'a dokun; açık seçimde “Oy pusulasını aç”a bas.",
    "Pusulada adayını ya da partini seç ve oyunu onayla.",
    "Her oy +3 kıdem kazandırır. Sandık kapalıysa aynı ekranda ne zaman açılacağı yazar."
  ], "Alt menü › Gündem › Sandık › Oy pusulasını aç", "sandik", "oy ver oy kullan pusula sandık nasıl oy", ["gundem"]);
  S("oysart", "secim", "Neden oy kullanamıyorum? Şartlar neler?", [
    "Profil › Seçmen kartım, hangi şartın eksik olduğunu tek tek gösterir.",
    "İlk oy için başlangıç görevleri gerekir: ilk maaş, portre ve biyografi, il kahvesinde bir selam.",
    "Yeni hesaplarda ve il değiştirenlerde kısa bir bekleme süresi olabilir; kalan süre seçmen kartında yazar."
  ], "Menü › Profilim › Seçmen kartım", "secmen", "oy kullanamıyorum oy hakkı şart seçmen kartı neden veremiyorum engel", ["gundem", "ben"]);
  S("sonuc", "secim", "Seçim sonuçları nerede?", [
    "Gündem'in üstündeki Sandık'ta biten seçimlerin sonuçları ve adayların aldığı oylar görünür.",
    "Sayım sürerken “Sayımı canlı izle” ile seçim gecesini takip edebilirsin.",
    "Daha eski seçimler: Menü › Profilim › Geçmiş seçimler. Sonuçlar ayrıca Gündem'e haber olarak düşer."
  ], "Gündem › Sandık · Profilim › Geçmiş seçimler", "sandik", "seçim sonucu sonuçlar kim kazandı oy oranı sayım geçmiş seçim", ["gundem", "ben", "meclis"], "gecmis");
  S("aday", "secim", "Nasıl aday olurum? (milletvekili, belediye başkanı)", [
    "Adaylık başvuru günlerinde Sandık'ta ilgili seçimin kartında başvuru düğmesi çıkar.",
    "Partiliysen partinden aday adayı olursun; listedeki sıranı ön seçim ya da genel başkan belirler. Partisizsen bağımsız aday olursun (başvuru harcı vardır).",
    "Adaylık şartlarını Profil › Seçmen kartım'da görürsün."
  ], "Gündem › Sandık › seçim kartı", "sandik", "aday ol adaylık başvuru milletvekili vekil belediye başkanı bağımsız aday", ["gundem", "parti"], "secmen");
  S("onsecim", "secim", "Ön seçim nedir?", [
    "Partinin adaylarını üyeler belirler: ildeki üyeler aday adaylarına oy verir, çok oy alan listede üst sıraya yerleşir.",
    "Milletvekili ön seçiminde en az 2, en çok 5 kişiye oy verirsin.",
    "Bazı partilerde adayları ön seçim yerine genel başkan atar; partinin yöntemini parti sayfasında görürsün."
  ], "Gündem › Sandık", "sandik", "ön seçim aday sıralaması liste sıra parti içi oylama", ["parti", "gundem"]);
  S("cb", "secim", "Cumhurbaşkanı nasıl seçilir?", [
    "Genel seçimle birlikte, bütün oyuncuların oyuyla seçilir.",
    "Partinin adayını genel başkan belirler.",
    "İlk turda kimse oyların yarısını geçemezse 2 gün sonra ilk iki aday arasında ikinci tur yapılır."
  ], "Gündem › Sandık", "sandik", "cumhurbaşkanı cb seçimi ikinci tur aday", ["devlet", "gundem"]);

  S("sirketkur", "sirket", "Şirket nasıl kurulur?", [
    "Alt menüden Ekonomi'ye gir ve “Şirket kur”a dokun.",
    "Şirketin türünü ve ilini seç, sermayeni yatır.",
    "Şartlar: Vatandaş statüsü (10 kıdem) ve türüne göre asgari sermaye (çoğu türde 200.000 ₺'den başlar).",
    "İl seçerken o ilde aynı türden kaç şirket olduğuna bak; rakip azsa pay büyür."
  ], "Alt menü › Ekonomi › Şirket kur", "ekonomi", "şirket kur aç kuruluş sermaye fabrika dükkan market işletme", ["ekonomi", "hayat"], "fiyat");
  S("sirketturleri", "sirket", "Şirket türleri neler, hangisi nasıl para kazanır?", [
    "Üretim (tarım, sanayi, teknoloji fabrikası): ürün üretir, ürettiğini mağazalara satar.",
    "Mağaza (market, fast food, kahveci, yapı market, elektronik, giyim, mobilya, akaryakıt, oto galeri): stok alır, şehrindeki müşteriye satar.",
    "Hizmet (özel hastane, okul, ulaşım, otel, kargo, oto servis, danışmanlık, e-ticaret, enerji, geri dönüşüm): ilindeki talepten fiyatına, kalitene ve rakip sayısına göre pay alır.",
    "Özel türler: müteahhitlik (arsa al, inşa et, sat), medya (reklam geliri), reklam ve anket ajansı, sigorta, banka (kredi faizi)."
  ], "Alt menü › Ekonomi › Şirket kur › tür listesi", "ekonomi", "şirket türleri çeşitleri hangi şirket sektör fabrika market hastane banka en karlı hangisi", ["ekonomi"]);
  S("sirketkazanc", "sirket", "Şirketim ne kadar, neye göre kazanır?", [
    "Kazancı belirleyenler: sermayen (büyük şirket daha çok satar), ilin (kalabalık ilde müşteri çok ama kuruluş pahalı), ildeki rakip sayısı, fiyat ve kalite ayarın.",
    "Giderler kazançtan düşer: personel, sabit giderler ve vergiler.",
    "Yeni şirket düşük verimle başlar, yaklaşık 3 haftada tam kapasiteye çıkar. İlk günlerde az kazanç normaldir.",
    "Günlük kazanç her akşam 18.00'den sonra şirket kasasına işler. Tahminini Şirketlerim'de şirketine dokununca Özet'te görürsün."
  ], "Alt menü › Ekonomi › Şirketlerim › şirket › Özet", "sirketlerim", "şirket kazancı gelir neye göre ne kadar kazandırır kâr ne zaman gelir günlük kazanç", ["ekonomi"]);
  S("sirketlerim", "sirket", "Şirketlerimi nerede görürüm?", [
    "Alt menüden Ekonomi'ye gir; üstteki sekmelerden “Şirketlerim”e dokun.",
    "Bir şirkete dokununca özeti, kasası, personeli ve bütün işlemleri açılır."
  ], "Alt menü › Ekonomi › Şirketlerim", "sirketlerim", "şirketlerim şirketim nerede listesi yönet", ["ekonomi"]);
  S("digersirket", "sirket", "Diğer oyuncuların şirketlerini nerede görürüm?", [
    "Ekonomi › Özet'in en üstündeki “Piyasa panosu · Şirketler Endeksi” bütün şirketleri listeler.",
    "En zengin oyuncular ve en büyük şirketler: Menü › Rekabet Panosu.",
    "Satılık şirket ve hisseler: Ekonomi › İlan Meydanı."
  ], "Ekonomi › Özet › Piyasa panosu · Menü › Rekabet Panosu", "piyasa", "diğer şirketler rakip şirketler bütün şirketler liste en büyük zengin sıralama", ["ekonomi"], "rekabet");
  S("sirketpara", "sirket", "Şirket kasasındaki parayı cüzdanıma nasıl alırım?", [
    "Kasadaki para şirkete aittir; doğrudan çekilmez.",
    "Şirketlerim'de şirketini aç ve “Kâr dağıtımı”nı kullan: dağıtılabilir kâr ortaklara payları oranında, vergisi kesilerek cüzdana geçer.",
    "Şirketin kredi borcu varsa önce borç düşülür; kalan dağıtılır."
  ], "Ekonomi › Şirketlerim › şirket › Kâr dağıtımı", "sirketlerim", "kasa para çek kâr dağıt temettü şirketten para al cüzdana aktar", ["ekonomi"]);
  S("sirketzarar", "sirket", "Şirketim neden az kazanıyor ya da zarar ediyor?", [
    "Yeni kurulduysa kuruluş dönemindedir; verim yaklaşık 3 haftada tam kapasiteye çıkar.",
    "İlinde aynı türden çok rakip varsa pay küçülür; fiyatın rakiplerden yüksekse müşteri kaçar.",
    "Mağazaysan stokun bitmiş olabilir. Küçük şirkette personel gideri ağır basar; sermaye artırmak verimi yükseltir."
  ], "Ekonomi › Şirketlerim › şirket › Özet", "sirketlerim", "zarar az kazanç düşük gelir neden kazanmıyor batıyor", ["ekonomi"]);

  S("paragonder", "banka", "Başka bir oyuncuya nasıl para gönderirim?", [
    "Ekonomi › Mobil Şube'yi aç ve “Para gönder”e dokun.",
    "Alıcının adını seç, tutarı yaz. Oyuncular arası günlük bir gönderim sınırı vardır."
  ], "Alt menü › Ekonomi › Mobil Şube › Para gönder", "mobilsube", "para gönder havale transfer eft fast yolla", ["ekonomi", "hayat"]);
  S("kredi", "banka", "Kredi nasıl çekerim?", [
    "Ekonomi › Mobil Şube'de krediler bölümünü aç; bankaların tekliflerini karşılaştır.",
    "Taksitler düzenli tahsil edilir; ödenmeyen kredi icraya gider ve kıdem kaybettirir.",
    "Gücünün yetmeyeceği krediyi çekme."
  ], "Alt menü › Ekonomi › Mobil Şube", "mobilsube", "kredi borç banka faiz taksit çek", ["ekonomi"]);
  S("yatirim", "banka", "Altın, döviz ve hisse nereden alınır?", [
    "Alt menüden Ekonomi'ye gir; üstteki sekmelerden “Yatırım”a dokun.",
    "Altın, döviz ve şirket hisselerini buradan alıp satarsın. Fiyatlar ülke ekonomisine göre değişir."
  ], "Alt menü › Ekonomi › Yatırım", "yatirim", "altın döviz dolar hisse borsa yatırım al sat", ["ekonomi"]);
  S("emlak", "banka", "Ev, dükkân ya da arsa nasıl alırım?", [
    "Alt menüden Ekonomi'ye gir; üstteki sekmelerden “Emlak”a dokun.",
    "Oyuncuların satışa koyduğu mülkler İlan Meydanı'ndadır.",
    "Mülkün için her hafta emlak vergisi ödersin."
  ], "Alt menü › Ekonomi › Emlak", "emlak", "ev daire dükkan arsa emlak mülk tapu kira satın al", ["ekonomi", "hayat"], "ilan");

  S("sohbet", "sosyal", "Diğer oyuncularla nerede konuşurum?", [
    "Alt menüdeki Sohbet'e gir. En kalabalık yer genel sohbettir (Türkiye); ilk selamını oraya yaz, oyuncular seni karşılar.",
    "İl kahvesi: ilindeki oyuncular. Partiliysen parti kanalın da burada.",
    "Küfür, hakaret ve link paylaşmak yasaktır."
  ], "Alt menü › Sohbet › Türkiye (genel sohbet)", "kahve", "sohbet konuş yaz mesaj kanal il kahvesi meydan chat genel", ["sohbet", "gundem"]);
  S("dm", "sosyal", "Bir oyuncuyu nasıl bulur, ona nasıl özel mesaj atarım?", [
    "Üst çubuktaki büyüteçe dokun ve oyuncunun adını yaz.",
    "Çıkan oyuncu kartında mesaj gönderebilir, profiline bakabilir, takip edebilirsin."
  ], "Üst çubuk › büyüteç", "ara", "oyuncu ara bul özel mesaj dm kişi arkadaş yaz", ["sohbet"]);
  S("kursu", "sosyal", "Kürsü nedir?", [
    "Kürsü oyunun sosyal ağıdır: paylaşım yap, oyuncuları takip et, gündemi izle.",
    "Siyasette tanınmanın en hızlı yolu burada görünür olmaktır."
  ], "Alt menü › Menü › Kürsü", "kursu", "kürsü paylaşım tweet sosyal medya takip gönderi", ["gundem", "sohbet"]);

  S("kimyonetiyor", "devlet", "Ülkeyi kim yönetiyor, nereden görürüm?", [
    "Alt menü › Devlet: Cumhurbaşkanı, kabine, kanunlar ve kararnameler.",
    "Menü › Meclis: sandalye dağılımı ve il il milletvekilleri.",
    "Menü › Türkiye: 81 ilin belediye başkanları."
  ], "Alt menü › Devlet · Menü › Meclis · Menü › Türkiye", "devlet", "kim yönetiyor cumhurbaşkanı kim bakanlar hükümet kabine vekiller belediye başkanı kim", ["devlet", "meclis", "harita"], "meclis");
  S("makam", "devlet", "Bir makama seçildim ya da atandım; nereden yönetirim?", [
    "Alt menüden Devlet'e gir; makamın varsa en üstte Yönetim bölümü açılır.",
    "Belediye başkanı, bakan, vali, Cumhurbaşkanı işlemlerinin hepsi oradadır."
  ], "Alt menü › Devlet › Yönetim", "devlet", "makam yönetim belediyem bakanlığım görev seçildim atandım nereden yönetirim", ["devlet", "yonetim"]);
  S("dava", "devlet", "Biri bana haksızlık etti; ne yapabilirim?", [
    "Küfür, hakaret, dolandırıcılık ya da hile: Profil › “Yardım ve destek · Yönetime yaz”. Bir görevli seninle özel olarak ilgilenir.",
    "Oyun içi hukuk yolu: Menü › Adliye'den avukat tutup dava açabilirsin."
  ], "Menü › Profilim › Yönetime yaz · Menü › Adliye", "yonetim", "şikayet dava haksızlık küfür hakaret dolandırıldım ihbar avukat mahkeme", ["adliye", "sohbet"], "adliye");
  S("avukat", "devlet", "Nasıl avukat olurum?", [
    "Adliye › Avukatlar bölümünün en üstündeki “Hukuk Akademisine kaydol” düğmesine dokun. Kayıt ücretsizdir.",
    "Hesabın 7 günü doldurunca 20 soruluk sınava gir; en az 16 doğru yap. Ders notları aynı yerdedir.",
    "İki staj vakasını çöz, sonra ruhsat başvurusu yap. Kontenjanda yer varsa ruhsatın hemen verilir; harç o sırada cüzdanından alınır.",
    "Ruhsatın çıkınca Türkiye Barosu levhasına kaydol."
  ], "Adliye › Avukatlar", "avukatol", "avukat nasıl olunur olurum olmak ruhsat ve eğitim hukuk akademisi kayıt kaydol sınav staj baro", ["adliye"]);
  S("dernek", "devlet", "Dernek ne işe yarar?", [
    "Dernekler basın açıklaması yapar, protesto düzenler, bağış toplar, partilere ve adaylara destek verir.",
    "Bir derneğe üye olmak ücretsizdir; kurmak için Vatandaş statüsü gerekir."
  ], "Alt menü › Menü › Dernekler", "dernek", "dernek vakıf stk protesto sivil toplum üye", ["dernek"]);

  S("kanunetki", "devlet", "Meclis hangi kuralları değiştirebilir?", [
    "Milletvekiliysen Meclis bölümünden “Kanun teklifi ver”e dokun ve “Teklifin türü” kutusundan konuyu seç.",
    "İl kalkınma desteği: hazineden seçtiğin ilin belediyesine para gider. Aynı ile 30 günde bir verilebilir.",
    "İl yatırım teşviki: seçtiğin ilde 30 gün boyunca işyeri ve şube kurmak ucuzlar. Aynı anda en çok 5 ilde olabilir.",
    "Kural kanunu: ilk iş desteği, taşınma bekleme süresi, vekilin parti değiştirme yasağı, vekil devamsızlık sınırı, kira geliri, günlük gözaltı sınırı, ikinci makam maaşı, anket yasağı, vergiler ve cezalar.",
    "“Serbest metin” türü tavsiyedir; kabul edilse de oyunun kurallarını değiştirmez.",
    "Geçerli kuralları Devlet › Mevzuat'ta görürsün."
  ], "Meclis › Kanun teklifi ver · Devlet › Mevzuat", "meclis", "kanun teklif meclis vekil kural mevzuat kalkınma destek taşınma parti değiştirme devamsızlık ilk iş teşvik yatırım kira gözaltı makam maaş anket yasağı", ["meclis", "devlet"]);
  S("il", "hesap", "İlimi nasıl değiştiririm?", [
    "Menü › Profilim'de “Başka ile taşın”a dokun.",
    "Taşınmak ücretlidir; yeni ilinde oy kullanmak için kısa bir bekleme süresi olur.",
    "Süren adaylığın ya da il makamın varsa taşınmadan önce düşün."
  ], "Alt menü › Menü › Profilim › Başka ile taşın", "ben", "il değiştir şehir taşın memleket ikamet", ["ben", "harita"]);
  S("ad", "hesap", "Adımı ya da kullanıcı adımı nasıl değiştiririm?", [
    "Oyunda görünen adın Ad Soyad'dır; Menü › Profilim › Ad soyad'dan ayarlanır.",
    "Sonradan değiştirmek için Mağaza'daki ad değiştirme hakkı gerekir. Gerçek siyasetçi adları kabul edilmez."
  ], "Alt menü › Menü › Profilim", "ben", "ad soyad isim kullanıcı adı nick değiştir", ["ben"]);
  S("yardim", "hesap", "Takıldım; kime sorabilirim?", [
    "Menü › Profilim › “Yardım ve destek · Yönetime yaz”: sorunu yaz, bir görevli sana özel sohbetle yanıt verir.",
    "Deneyimli bir oyuncudan destek istersen “Yol arkadaşı bul”u kullan.",
    "İl kahvesinde sormak da işe yarar; oyuncular yardım etmeyi sever."
  ], "Menü › Profilim › Yardım ve destek", "yonetim", "yardım destek soru sor takıldım anlamadım moderatör yetkili iletişim", ["ben", "gundem", "sohbet"], "mentor");
  S("yasak", "hesap", "Oyunda neler yasak?", [
    "Tek cihazda birden fazla hesap açıp oy kasmak: hesap kalıcı kapatılır.",
    "Küfür, hakaret, bölücü içerik, link paylaşımı ve gerçek parayla oy satın almak.",
    "Arkadaşlarınla, ekibinle gelmek serbesttir ve teşvik edilir."
  ], "Menü › Profilim › Oyun kuralları ve takvim", "kurallar", "yasak kural ban ceza çoklu hesap ikinci hesap küfür", ["ben", "sohbet"]);
  S("davet", "hesap", "Arkadaşımı davet edersem ne kazanırım?", [
    "Menü › Profilim › “Arkadaşını davet et, kazan”: davet kodunu paylaş.",
    "Davet ettiğin oyuncu aktif oynadıkça ödül alırsın."
  ], "Menü › Profilim › Arkadaşını davet et", "davet", "davet kodu arkadaş çağır ödül referans", ["ben"]);
  S("bildirim", "hesap", "Bildirimleri nasıl açar ya da kapatırım?", [
    "Menü › Profilim'in altındaki Bildirimler bölümünden seçim hatırlatmalarını, özel mesaj ve duyuru bildirimlerini ayrı ayrı açıp kapatabilirsin.",
    "Geçmiş bildirimlerin üst çubuktaki zilde durur."
  ], "Menü › Profilim › Bildirimler", "ben", "bildirim kapat aç sessize al zil uyarı", ["ben"]);

  var ID = {}; SORU.forEach(function (q) { ID[q.id] = q; q._n = norm(q.s + " " + q.kel); q._t = norm(q.a.join(" ") + " " + q.yol); q._nw = q._n.split(/\s+/).filter(Boolean); q._tw = q._t.split(/\s+/).filter(Boolean); });

  /* ------------------------------------------------------------------ Arama */
  var BOS = { nasil: 1, nerede: 1, nereden: 1, ne: 1, mi: 1, mu: 1, bir: 1, ve: 1, ile: 1, icin: 1, ben: 1, bana: 1, nedir: 1, neler: 1, olur: 1, yapilir: 1, yaparim: 1, bulurum: 1, gorurum: 1, gorebilirim: 1 };
  function ara(q, en) {
    var n = norm(q).trim(); if (!n) return [];
    var kel = n.split(/\s+/).filter(function (k) { return k.length > 1 && !BOS[k]; });
    if (!kel.length) kel = n.split(/\s+/).filter(Boolean);
    var puan = function (k, sozler) {                         // kelime başından eşleşme; Türkçe ekler için 5 harflik kök
      var kok = k.length > 5 ? k.slice(0, 5) : k, en = 0;
      for (var i = 0; i < sozler.length; i++) {
        var w = sozler[i], p = 0;
        if (w === k) p = 8;
        else if (k.length > 2 && w.indexOf(k) === 0) p = 6;
        else if (k.length > 5 && w.indexOf(kok) === 0) p = 4;
        else if (w.length > 3 && k.indexOf(w) === 0) p = 4;
        if (p > en) { en = p; if (en === 8) break; }
      }
      return en;
    };
    var son = [];
    SORU.forEach(function (x) {
      var p = 0, tutan = 0;
      kel.forEach(function (k) {
        var a = puan(k, x._nw), b = a ? 0 : puan(k, x._tw);
        if (a) { p += a; tutan++; } else if (b) { p += 1; tutan++; }
      });
      if (tutan && (tutan === kel.length || p >= 6)) son.push({ x: x, p: p + (tutan === kel.length ? 5 : 0) });
    });
    son.sort(function (a, b) { return b.p - a.p; });
    return son.slice(0, en || 12).map(function (o) { return o.x; });
  }

  /* ------------------------------------------------------------------ Stil */
  function css() {
    if (document.getElementById("ymCss")) return;
    var s = document.createElement("style"); s.id = "ymCss";
    s.textContent = [
      ".ym-ara{display:flex;align-items:center;gap:10px;min-height:52px;padding:0 14px;border-radius:16px;border:1px solid var(--line2,rgba(164,184,255,.22));background:var(--panel,#141c3a);margin:2px 0 12px}",
      ".ym-ara svg{width:20px;height:20px;flex:none;opacity:.75}",
      ".ym-ara input{flex:1;min-width:0;width:100%;box-sizing:border-box;background:transparent;border:0;outline:0;color:var(--txt,#EEF1F8);font-size:16px;min-height:48px;color-scheme:dark}",
      ".ym-ara input::placeholder{color:var(--mut,#98A4C4);opacity:1}",
      ".ym-konular{display:flex;gap:8px;overflow-x:auto;-webkit-overflow-scrolling:touch;padding:2px 0 12px;margin:0 -2px;scrollbar-width:none}",
      ".ym-konular::-webkit-scrollbar{display:none}",
      ".ym-konu{flex:none;min-height:44px;padding:0 14px;border-radius:99px;border:1px solid var(--line2,rgba(164,184,255,.22));background:transparent;color:var(--txt2,#C9D1E6);font-size:15px;font-weight:700;white-space:nowrap}",
      ".ym-konu.on{background:var(--ink,#7B61FF);border-color:var(--ink,#7B61FF);color:#fff}",
      ".ym-bas{font-size:13px;font-weight:800;letter-spacing:.6px;text-transform:uppercase;color:var(--mut,#98A4C4);margin:14px 2px 8px}",
      ".ym-ipucu{border:1px solid rgba(123,97,255,.45);border-radius:16px;padding:14px;background:linear-gradient(135deg,rgba(123,97,255,.14),transparent);margin-bottom:12px}",
      ".ym-ipucu b{display:block;font-size:17px;margin-bottom:4px}.ym-ipucu p{margin:0;font-size:15px;line-height:1.5;color:var(--txt2,#C9D1E6)}",
      ".ym-s{border:1px solid var(--line2,rgba(164,184,255,.19));border-radius:16px;background:var(--panel,#141c3a);margin-bottom:8px;overflow:hidden}",
      ".ym-s > button{display:flex;align-items:center;gap:10px;width:100%;box-sizing:border-box;min-height:56px;padding:12px 14px;background:none;border:0;color:var(--txt,#EEF1F8);font-size:16px;font-weight:700;line-height:1.3;text-align:left}",
      ".ym-s > button span{flex:1;min-width:0}",
      ".ym-s > button i{flex:none;width:10px;height:10px;border-right:2.5px solid currentColor;border-bottom:2.5px solid currentColor;transform:rotate(45deg);opacity:.55;margin-right:4px;transition:transform .18s}",
      ".ym-s.acik > button i{transform:rotate(-135deg)}",
      ".ym-s.acik{border-color:rgba(123,97,255,.55)}",
      ".ym-c{padding:0 14px 14px}",
      ".ym-c ol{margin:0 0 10px;padding:0;list-style:none;counter-reset:ym}",
      ".ym-c li{position:relative;padding:6px 0 6px 34px;font-size:15.5px;line-height:1.5;color:var(--txt2,#C9D1E6);counter-increment:ym}",
      ".ym-c li::before{content:counter(ym);position:absolute;left:0;top:7px;width:24px;height:24px;border-radius:99px;background:var(--inkbg,rgba(123,97,255,.2));color:var(--ink2,#A895FF);font-size:13.5px;font-weight:800;display:grid;place-items:center}",
      ".ym-yol{display:block;font-size:14px;line-height:1.45;color:var(--mut,#98A4C4);margin:0 0 12px;padding:8px 10px;border-radius:10px;background:rgba(255,255,255,.05)}",
      ".ym-yol b{color:var(--txt,#EEF1F8);font-weight:700}",
      ".ym-c .btn{min-height:48px;white-space:normal;margin-top:0}.ym-c .btn + .btn{margin-top:8px}",
      ".ym-bos{padding:18px 14px;border:1px dashed var(--line2,rgba(164,184,255,.25));border-radius:16px;font-size:15.5px;line-height:1.5;color:var(--txt2,#C9D1E6)}",
      ".ym-bos .btn{margin-top:12px;min-height:48px;white-space:normal}",
      ".ym-ayar{display:flex;align-items:center;gap:12px;padding:14px;border:1px solid var(--line2,rgba(164,184,255,.19));border-radius:16px;background:var(--panel,#141c3a);margin-bottom:8px}",
      ".ym-ayar div{flex:1;min-width:0}.ym-ayar b{display:block;font-size:16px}.ym-ayar small{display:block;font-size:14px;line-height:1.4;color:var(--mut,#98A4C4);margin-top:2px}",
      ".ym-ayar button{flex:none;min-height:44px;min-width:76px;padding:0 14px;border-radius:12px;border:1px solid var(--ink2,#A895FF);background:transparent;color:var(--ink2,#A895FF);font-weight:800;font-size:15px}",
      ".ym-ayar button.on{background:var(--ink,#7B61FF);border-color:var(--ink,#7B61FF);color:#fff}",
      ".ym-baglar{display:flex;flex-direction:column}",
      ".ym-baglar button{display:flex;align-items:center;gap:10px;width:100%;min-height:50px;background:none;border:0;border-top:1px solid var(--line2,rgba(164,184,255,.16));color:var(--txt,#EEF1F8);font-size:15.5px;text-align:left;padding:8px 4px}",
      ".ym-baglar button:first-child{border-top:0}.ym-baglar button span{flex:1}.ym-baglar button b{opacity:.5}",
      /* Cevap panosu (alttan açılır) */
      ".ym-katman{position:fixed;inset:0;z-index:9100;background:rgba(5,9,24,.72);display:flex;align-items:flex-end;justify-content:center;animation:ymSol .18s ease-out}",
      "@keyframes ymSol{from{opacity:0}to{opacity:1}}@keyframes ymYuk{from{transform:translateY(24px);opacity:.4}to{transform:none;opacity:1}}",
      ".ym-pano{width:100%;max-width:520px;box-sizing:border-box;background:var(--panel,#141c3a);color:var(--txt,#EEF1F8);border:1px solid var(--line2,rgba(164,184,255,.19));border-radius:22px 22px 0 0;padding:16px 18px calc(18px + var(--safeB,0px));animation:ymYuk .22s ease-out;max-height:86vh;overflow:auto}",
      ".ym-pano .ym-ust{display:flex;align-items:center;gap:10px;margin-bottom:6px}",
      ".ym-pano .ym-ust span{font-size:13px;font-weight:800;letter-spacing:.6px;text-transform:uppercase;color:var(--mut,#98A4C4)}",
      ".ym-pano .ym-ust button{margin-left:auto;background:none;border:0;color:var(--ink2,#A895FF);font-size:15px;font-weight:700;min-height:44px;padding:0 6px}",
      ".ym-pano h3{font-family:var(--disp,inherit);font-size:22px;font-weight:700;line-height:1.2;margin:0 0 10px}",
      ".ym-pano .ym-c{padding:0}",
      ".ym-pano .ym-diger{display:block;width:100%;background:none;border:0;color:var(--mut,#98A4C4);font-size:15px;font-weight:700;min-height:44px;margin-top:6px;text-decoration:underline;text-underline-offset:3px}",
      /* Sade Gündem */
      "#icerik.ym-sade .ym-fazla{display:none!important}",
      "#icerik.ym-sade #rhIlk .rh-adim:not(.sira) .orta small:not(.engel){display:none}",
      "#icerik.ym-sade #rhIlk{margin-top:12px}",
      ".ym-niyet{margin:14px 0 4px}",
      ".ym-niyet h2{font-size:19px;margin:0 0 2px;font-family:var(--disp,inherit)}",
      ".ym-niyet p{margin:0 0 10px;font-size:14.5px;color:var(--mut,#98A4C4);line-height:1.4}",
      ".ym-izgara{display:grid;grid-template-columns:1fr 1fr;gap:10px}",
      ".ym-kutu{display:flex;align-items:center;gap:10px;min-height:64px;padding:10px 12px;border-radius:16px;border:1px solid var(--line2,rgba(164,184,255,.19));background:var(--panel,#141c3a);color:var(--txt,#EEF1F8);text-align:left;min-width:0}",
      ".ym-kutu .ym-ik{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;background:linear-gradient(135deg,var(--k1,#7B61FF),var(--k2,#3d2a8a));color:#fff}",
      ".ym-kutu .ym-ik svg{width:22px;height:22px}",
      ".ym-kutu b{display:block;font-size:15.5px;line-height:1.2}.ym-kutu small{display:block;font-size:13.5px;line-height:1.3;color:var(--mut,#98A4C4);margin-top:2px}",
      ".ym-kutu > span:last-child{min-width:0}",
      ".ym-tam{display:block;width:100%;box-sizing:border-box;min-height:52px;margin:16px 0 6px;padding:10px 14px;border-radius:16px;border:1px dashed var(--line2,rgba(164,184,255,.35));background:transparent;color:var(--txt,#EEF1F8);font-size:15.5px;font-weight:700;line-height:1.3}",
      ".ym-tam small{display:block;font-size:13.5px;font-weight:600;color:var(--mut,#98A4C4);margin-top:2px}",
      ".ym-tam.ym-davet{border-style:solid;border-color:rgba(52,201,138,.45);background:rgba(52,201,138,.08);margin-top:12px}",
      /* Oyun tarzı */
      ".ym-tarz{display:flex;gap:6px;margin:0 0 10px;padding:4px;border-radius:14px;background:rgba(255,255,255,.06)}",
      ".ym-tarz button{flex:1;min-width:0;min-height:44px;border:0;border-radius:10px;background:transparent;color:var(--txt2,#C9D1E6);font-size:15px;font-weight:700;padding:0 6px}",
      ".ym-tarz button.on{background:var(--ink,#7B61FF);color:#fff}",
      /* Türkiye'de şu an */
      ".ym-ulke{margin:12px 0 0;padding:14px;border-radius:18px;border:1px solid var(--line2,rgba(164,184,255,.19));background:var(--panel,#141c3a)}",
      ".ym-ulke h2{font-size:19px;margin:0 0 10px;font-family:var(--disp,inherit)}",
      ".ym-bar{display:flex;height:12px;border-radius:99px;overflow:hidden;background:rgba(255,255,255,.1)}",
      ".ym-bar i{display:block;height:100%}",
      ".ym-bar-yazi{display:flex;flex-wrap:wrap;gap:4px 12px;margin:8px 0 2px;font-size:14px;line-height:1.3;color:var(--txt2,#C9D1E6)}",
      ".ym-bar-yazi span{display:inline-flex;align-items:center;gap:5px;white-space:nowrap}",
      ".ym-bar-yazi span::before{content:'';width:9px;height:9px;border-radius:99px;background:var(--c,#888)}",
      ".ym-us{display:flex;gap:10px;align-items:flex-start;padding:10px 0;border-top:1px solid var(--line2,rgba(164,184,255,.14));margin-top:8px}",
      ".ym-us > div{flex:1;min-width:0}",
      ".ym-us small{display:block;font-size:12.5px;font-weight:800;letter-spacing:.5px;text-transform:uppercase;color:var(--mut,#98A4C4)}",
      ".ym-us b{display:block;font-size:15.5px;line-height:1.35;margin-top:2px}",
      ".ym-us em{display:block;font-style:normal;font-size:14px;line-height:1.4;color:var(--mut,#98A4C4);margin-top:2px}",
      ".ym-us em.uyari{color:#f0b35a}",
      ".ym-us button{flex:none;align-self:center;min-height:44px;padding:0 14px;border-radius:12px;border:1px solid var(--ink2,#A895FF);background:transparent;color:var(--ink2,#A895FF);font-weight:800;font-size:14.5px;white-space:nowrap}",
      ".ym-us button.dolu{background:var(--ink,#7B61FF);border-color:var(--ink,#7B61FF);color:#fff}",
      ".ym-us button.acil{background:#d8425e;border-color:#d8425e;color:#fff}",
      /* Parti seçici */
      ".ym-ps{margin:0 0 14px;padding:14px;border-radius:18px;border:1px solid rgba(123,97,255,.5);background:linear-gradient(180deg,rgba(123,97,255,.12),transparent 120px),var(--panel,#141c3a)}",
      ".ym-ps h2{font-size:20px;margin:0 0 4px;font-family:var(--disp,inherit)}",
      ".ym-ps > p{margin:0 0 6px;font-size:14.5px;line-height:1.45;color:var(--txt2,#C9D1E6)}",
      ".ym-pk{padding:12px 0;border-top:1px solid var(--line2,rgba(164,184,255,.16))}",
      ".ym-pk-ust{display:flex;gap:10px;align-items:center}",
      ".ym-pk-ust .amb{flex:none}",
      ".ym-pk-ust > div:last-child{flex:1;min-width:0}",
      ".ym-pk-ust b{display:block;font-size:16.5px;line-height:1.25}",
      ".ym-pk-ust span{display:block;font-size:14px;line-height:1.35;color:var(--pr,#A895FF);font-weight:700;margin-top:1px}",
      ".ym-pk q{display:block;quotes:none;font-size:14.5px;line-height:1.4;color:var(--txt2,#C9D1E6);margin:8px 0 0;font-style:italic;overflow-wrap:anywhere}",
      ".ym-pk small{display:block;font-size:13.5px;line-height:1.4;color:var(--mut,#98A4C4);margin-top:6px}",
      ".ym-pk-dugme{display:flex;gap:8px;margin-top:10px}",
      ".ym-pk-dugme button{flex:1;min-height:46px;border-radius:12px;font-size:15.5px;font-weight:800;border:1px solid var(--line2,rgba(164,184,255,.3));background:transparent;color:var(--txt,#EEF1F8)}",
      ".ym-pk-dugme button.katil{flex:1.4;background:var(--ink,#7B61FF);border-color:var(--ink,#7B61FF);color:#fff}",
      ".ym-pano.genis{max-height:90vh}",
      /* Menü çekmecesindeki giriş */
      ".ym-cekmece{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:60px;padding:10px 14px;margin:0 0 12px;border-radius:16px;border:1px solid rgba(123,97,255,.5);background:linear-gradient(135deg,rgba(123,97,255,.2),rgba(216,66,94,.12));color:#EEF1F8;text-align:left}",
      ".ym-cekmece .ym-ik{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;background:#7B61FF;color:#fff;font-weight:800;font-size:20px}",
      ".ym-cekmece b{display:block;font-size:16px}.ym-cekmece small{display:block;font-size:13.5px;opacity:.8;line-height:1.3;margin-top:1px}",
      ".ym-cekmece > span:last-child{flex:1;min-width:0}",
      ".pa-ara-satir.ym-r .pa-ara-orta b{white-space:normal;overflow:visible;text-overflow:clip;line-height:1.25}",
      "@media (max-width:340px){.ym-izgara{grid-template-columns:1fr}}",
      "@media (prefers-reduced-motion:reduce){.ym-katman,.ym-pano{animation:none}}"
    ].join("\n");
    document.head.appendChild(s);
  }

  /* ------------------------------------------------------------------ Cevap gövdesi */
  // 29.12.2026: yeni ana ekranda "alt menüyü kaydır" anlatımları Meydan'a göre okunur (meydan.js)
  function mdYol(t) { return window.SO_MEYDAN ? SO_MEYDAN.yol(t) : t; }
  function yolHtml(yol) { return yol ? '<span class="ym-yol">Yol: <b>' + esc(mdYol(yol)) + "</b></span>" : ""; }
  function cevapHtml(q, on) {
    var g = GIT[q.git], g2 = q.git2 && GIT[q.git2];
    return '<div class="ym-c"><ol>' + q.a.map(function (x) { return "<li>" + esc(mdYol(x)) + "</li>"; }).join("") + "</ol>" + yolHtml(q.yol) +
      (g ? '<button type="button" class="btn" data-ym-git="' + esc(q.git) + '">' + esc(g[0]) + " ›</button>" : "") +
      (g2 ? '<button type="button" class="btn ikinci" data-ym-git="' + esc(q.git2) + '">' + esc(g2[0]) + " ›</button>" : "") + "</div>";
  }
  function git(k) {
    var g = GIT[k]; if (!g) return;
    panoKapat();
    try { var mk = fn("soPaMenuKapat"); if (mk) mk(); } catch (_) {}
    try { g[1](); } catch (err) { bildir("Bu bölüm şu an açılamadı. Menü'den deneyebilirsin.", true); }
  }
  function gitBagla(kok) {
    kok.querySelectorAll("[data-ym-git]").forEach(function (b) { b.onclick = function () { git(b.getAttribute("data-ym-git")); }; });
  }

  /* ------------------------------------------------------------------ Cevap panosu (tek soru, alttan) */
  function panoKapat() { var k = document.getElementById("ymKatman"); if (k) k.remove(); }
  function cevapAc(id) {
    var q = ID[id]; if (!q) return merkezAc();
    css(); panoKapat();
    try { var mk = fn("soPaMenuKapat"); if (mk) mk(); } catch (_) {}
    var a = document.createElement("div"); a.id = "ymKatman"; a.className = "ym-katman"; a.setAttribute("role", "dialog"); a.setAttribute("aria-modal", "true");
    a.innerHTML = '<div class="ym-pano"><div class="ym-ust"><span>Nasıl yapılır?</span><button type="button" data-ym="kapat">Kapat</button></div><h3>' + esc(q.s) + "</h3>" + cevapHtml(q) +
      '<button type="button" class="ym-diger" data-ym="tum">Başka bir şey mi arıyorsun? Bütün sorular</button></div>';
    a.addEventListener("click", function (ev) { if (ev.target === a) panoKapat(); });
    a.querySelector('[data-ym="kapat"]').onclick = panoKapat;
    a.querySelector('[data-ym="tum"]').onclick = function () { panoKapat(); merkezAc(); };
    gitBagla(a);
    document.body.appendChild(a);
  }

  /* ------------------------------------------------------------------ Nasıl yapılır? ekranı */
  var M = { konu: "", q: "", acik: "", sekme: "" };
  var IPUCU = {
    gundem: ["Gündem, oyunun ana sayfası", "En üstte Sandık (seçimler) ve maaş kumbaran var. Ek işlerin Hesabım sekmesindedir. Aşağı indikçe haberler, Kürsü ve diğer bölümler gelir."],
    devlet: ["Devlet", "Cumhurbaşkanı, kabine, kanunlar ve kararnameler. Bir makamın varsa işlemlerini buradaki Yönetim bölümünden yaparsın."],
    yonetim: ["Yönetim", "Sahip olduğun makamın bütün işlemleri burada toplanır. Makamın yoksa burası boş görünür."],
    adliye: ["Adliye", "Davalar, mahkemeler, baro ve avukatlar. Dava açmak ve savunma yapmak için avukat tutman gerekir."],
    hayat: ["Hayat", "Maaşın, ek işlerin, görevlerin, mülklerin ve statün burada."],
    ekonomi: ["Ekonomi", "Üstteki sekmeler: Özet, Şirketlerim, Ticaret, Ticaret Odası, Bankalar, Yatırım, Emlak. Şirket kurmak için önce kıdem ve sermaye biriktir."],
    sohbet: ["Sohbet", "İl kahvesi ilindeki oyuncularla, meydan bütün Türkiye ile konuşma yeri. Parti kanalın ve özel mesajların da burada."],
    meclis: ["Meclis", "Sandalye dağılımı, Meclis Başkanı ve il il milletvekilleri. Vekilsen kanun teklifi verir, oy kullanırsın."],
    harita: ["Türkiye haritası", "81 ilin belediye başkanları, oy dağılımı ve oyuncu sayıları. Bir ile dokununca ayrıntısı açılır."],
    parti: ["Partiler", "Partileri incele, sana yakın olana katıl. Üyeler kurultayda genel başkanı, ön seçimde adayları belirler."],
    dernek: ["Dernekler", "Bir derneğe üye ol ya da kendi derneğini kur. Dernekler açıklama yapar, protesto düzenler, bağış toplar."],
    ben: ["Profilin", "Kimlik kartın, portren, seçmen kartın, bildirim ayarların ve yardım düğmesi burada."]
  };
  function soruKart(q) {
    var ac = M.acik === q.id;
    return '<div class="ym-s' + (ac ? " acik" : "") + '" id="ymS-' + q.id + '"><button type="button" aria-expanded="' + (ac ? "true" : "false") + '" data-ym-soru="' + q.id + '"><span>' + esc(q.s) + "</span><i></i></button>" + (ac ? cevapHtml(q) : "") + "</div>";
  }
  function listeHtml() {
    var h = "", q = M.q.trim();
    if (q) {
      var son = ara(q, 12);
      if (!son.length) return '<div class="ym-bos">“' + esc(q) + '” için hazır bir cevap bulamadım. Daha kısa yaz (örn. “parti”, “maaş”, “şirket”) ya da sorunu yönetime ilet; bir görevli sana yanıt verir.' +
        '<button type="button" class="btn" data-ym-git="yonetim">Sorumu yönetime yaz ›</button></div>';
      return '<div class="ym-bas">' + son.length + " sonuç</div>" + son.map(soruKart).join("");
    }
    if (M.konu) return SORU.filter(function (x) { return x.konu === M.konu; }).map(soruKart).join("");
    var ilgili = M.sekme ? SORU.filter(function (x) { return x.sek[0] === M.sekme || (x.sek.indexOf(M.sekme) >= 0 && x.konu !== "bas"); }).slice(0, 5) : [];
    if (ilgili.length) h += '<div class="ym-bas">Bu ekranla ilgili</div>' + ilgili.map(soruKart).join("");
    var cok = ["ilk", "para", "partikatil", "takvim", "sonuc", "sirketkur", "sirketturleri", "sirketkazanc", "nerede"].map(function (i) { return ID[i]; }).filter(function (x) { return x && ilgili.indexOf(x) < 0; });
    h += '<div class="ym-bas">En çok sorulanlar</div>' + cok.map(soruKart).join("");
    return h;
  }
  function altHtml() {
    var acik = sadeAcik();
    return '<div class="ym-bas">Görünüm ve destek</div>' +
      '<div class="ym-ayar"><div><b>Sade Gündem</b><small>Ana sayfada yalnız en gerekli kartları gösterir; TV, pano, basın ve Kürsü kartları tek düğmenin arkasına katlanır. Hiçbir özellik kapanmaz.</small></div>' +
      '<button type="button" class="' + (acik ? "on" : "") + '" data-ym="sade" aria-pressed="' + (acik ? "true" : "false") + '">' + (acik ? "Açık" : "Kapalı") + "</button></div>" +
      '<div class="kart" style="padding:4px 14px"><div class="ym-baglar">' +
      (window.REHBER ? '<button type="button" data-ym="tanitim"><span>Oyun tanıtımını yeniden izle</span><b>›</b></button>' : "") +
      (window.SO_OGRETICI ? '<button type="button" data-ym="anatur"><span>Ekranı tanıt: neyin nerede olduğunu göster</span><b>›</b></button>' : "") +
      '<button type="button" data-ym-git="ilkadim"><span>İlk adımlarım</span><b>›</b></button>' +
      (fn("smMentorEkrani") ? '<button type="button" data-ym-git="mentor"><span>Deneyimli bir yol arkadaşı bul</span><b>›</b></button>' : "") +
      '<button type="button" data-ym-git="kurallar"><span>Oyun kuralları</span><b>›</b></button>' +
      '<button type="button" data-ym-git="yonetim"><span>Cevabını bulamadın mı? Yönetime yaz</span><b>›</b></button>' +
      "</div></div>";
  }
  function merkezEkrani() {
    css();
    var isk = fn("iskelet"), dx = Dx(); if (!isk) return;
    var ip = M.sekme && IPUCU[M.sekme];
    var h = '<label class="ym-ara" for="ymAra"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>' +
      '<input id="ymAra" type="search" enterkeyhint="search" autocomplete="off" autocorrect="off" spellcheck="false" placeholder="Ne yapmak istiyorsun? Örn: partiye katıl" aria-label="Soru ara" value="' + esc(M.q) + '"></label>' +
      '<div class="ym-konular" role="tablist">' + [["", "Öne çıkanlar"]].concat(KONU).map(function (k) { return '<button type="button" class="ym-konu' + (M.konu === k[0] && !M.q ? " on" : "") + '" data-ym-konu="' + k[0] + '">' + esc(k[1]) + "</button>"; }).join("") + "</div>" +
      (ip && !M.q && !M.konu ? '<div class="ym-ipucu"><b>' + esc(ip[0]) + "</b><p>" + esc(ip[1]) + "</p>" +
        // 04.12.2026: ışıklı tur (ogretici.js) — ekrana dönüp öğeleri tek tek gösterir
        (window.SO_OGRETICI && SO_OGRETICI.turVar && SO_OGRETICI.turVar(M.sekme) ? '<button type="button" class="btn ikinci" style="margin-top:10px" data-ym="isik">Bu ekranı bana göster</button>' : "") + "</div>" : "") +
      '<div id="ymListe">' + listeHtml() + "</div>" + altHtml();
    isk("Nasıl yapılır?", h, { geri: !!(dx && dx.yigin && dx.yigin.length) });
    bagla();
  }
  function listeYenile() { var l = document.getElementById("ymListe"); if (!l) return; l.innerHTML = listeHtml(); listeBagla(l); }
  function listeBagla(kok) {
    kok.querySelectorAll("[data-ym-soru]").forEach(function (b) {
      b.onclick = function () {
        var id = b.getAttribute("data-ym-soru"); M.acik = M.acik === id ? "" : id; listeYenile();
        if (M.acik) { var el = document.getElementById("ymS-" + id); if (el && el.scrollIntoView) try { el.scrollIntoView({ behavior: "smooth", block: "nearest" }); } catch (_) {} }
      };
    });
    gitBagla(kok);
  }
  function bagla() {
    var ic = document.getElementById("icerik") || document; listeBagla(ic);
    var inp = document.getElementById("ymAra");
    if (inp) inp.oninput = function () { M.q = inp.value; M.acik = ""; listeYenile(); var ipk = ic.querySelector(".ym-ipucu"); if (ipk) ipk.style.display = M.q.trim() || M.konu ? "none" : ""; ic.querySelectorAll(".ym-konu").forEach(function (k) { k.classList.toggle("on", !M.q && k.getAttribute("data-ym-konu") === M.konu); }); };
    ic.querySelectorAll("[data-ym-konu]").forEach(function (b) {
      b.onclick = function () { M.konu = b.getAttribute("data-ym-konu"); M.q = ""; M.acik = ""; if (inp) inp.value = ""; ic.querySelectorAll(".ym-konu").forEach(function (k) { k.classList.toggle("on", k === b); }); var ipk = ic.querySelector(".ym-ipucu"); if (ipk) ipk.style.display = M.konu ? "none" : ""; listeYenile(); };
    });
    var sb = ic.querySelector('[data-ym="sade"]');
    if (sb) sb.onclick = function () { var yeni = !sadeAcik(); ls("ymSade", yeni ? "acik" : "kapali"); ls("ymSadeTam", null); T.tam = false; sb.classList.toggle("on", yeni); sb.textContent = yeni ? "Açık" : "Kapalı"; sb.setAttribute("aria-pressed", yeni ? "true" : "false"); bildir(yeni ? "Sade Gündem açıldı." : "Sade Gündem kapatıldı; Gündem'in tamamını göreceksin."); };
    var tb = ic.querySelector('[data-ym="tanitim"]'); if (tb) tb.onclick = function () { try { REHBER.karsilama(); } catch (_) {} };
    var at = ic.querySelector('[data-ym="anatur"]'); if (at) at.onclick = function () { try { SO_OGRETICI.tur("ana"); } catch (_) {} };
    var it = ic.querySelector('[data-ym="isik"]'); if (it) it.onclick = function () {
      var k = M.sekme, dx = Dx();
      try { if (dx && dx.yigin && dx.yigin.length) { var g = fn("geriGit"); if (g) g(); } else sekme(k); } catch (_) {}
      setTimeout(function () { try { SO_OGRETICI.ekranTuru(k); } catch (_) {} }, 650);
    };
  }
  function merkezAc(opt) {
    opt = opt || {};
    panoKapat();
    try { var mk = fn("soPaMenuKapat"); if (mk) mk(); } catch (_) {}
    M.konu = opt.konu || ""; M.q = opt.q || ""; M.acik = opt.soru || ""; M.sekme = opt.sekme || "";
    var dx = Dx(), e = fn("ekranAc");
    // Zaten bu ekrandaysak üst üste yığma
    if (dx && dx.yigin && dx.yigin.length && dx.yigin[dx.yigin.length - 1] === merkezEkrani) return merkezEkrani();
    if (e) e(merkezEkrani); else merkezEkrani();
  }

  /* ------------------------------------------------------------------ Sade Gündem */
  var T = { tam: ls("ymSadeTam") === "1", z: 0 };
  function ia() { try { return window.REHBER && REHBER.durum ? REHBER.durum() : null; } catch (_) { return null; } }
  function sadeTercih() { var v = ls("ymSade"); return v === "acik" ? true : v === "kapali" ? false : null; }
  function sadeAcik() {
    var t = sadeTercih(); if (t !== null) return t;
    var a = ia(); if (!a || !a.yeni || !a.katilim) return false;
    var k = Date.parse(a.katilim); if (!(k >= SADE_BAS)) return false;
    if (a.cekirdek_bitti || a.odul_alindi || a.bitti) return false;
    return Date.now() - k < SADE_GUN * 864e5;
  }
  var FAZLA = ["#mgSerit", "#gAnketKart", "#tvGundemKart", "#rpSerit", ".so-kisa-bas", ".so-kisa-grid", ".so-canli-akis", "#m2Gundem", "#m2Manset", ".sa-gk", ".sos-menu-karti", ".pa-hizli"];
  var FAZLA_KART = ['[onclick*="cimerEkrani"]', '[onclick*="raporEkrani"]', '[onclick*="tvKanallariEkrani"]'];
  var FAZLA_BASLIK = /^(turkiye|son gelismeler)/;      // norm() ile karşılaştırılır (başlıklar CSS ile büyük harf)
  var IK = {
    para: '<rect x="3" y="6" width="18" height="13" rx="3"/><path d="M3 10.5h18M16 15h2"/>',
    parti: '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
    sandik: '<path d="M4 11h16v9H4zM8 11V4h8v7M10 7h4"/>',
    sirket: '<path d="M4 21V7l8-4v18M12 9l8 3v9M2 21h20M8 10v2M8 15v2M16 15v2"/>',
    sohbet: '<path d="M4 5h16v11H9l-5 4z"/>',
    soru: '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.6 2.2c-.7.4-1.1 1-1.1 1.8M12 17v.2"/>'
  };
  var NIYET = {
    siyaset: [
      ["@parti", "Partileri incele", "İstersen katıl ya da bağımsız kal", "parti", "#d8425e", "#6a1c33"],
      ["takvim", "Seçimler ve oy", "Takvim, sandık, sonuç", "sandik", "#e0843a", "#6a3413"],
      ["kimyonetiyor", "Kim yönetiyor?", "Hükümet, Meclis, belediyeler", "devlet", "#4469dc", "#1b2a52"],
      ["aday", "Aday ol", "Vekillik, belediye başkanlığı", "kursu", "#d4a62c", "#5c4410"],
      ["sohbet", "İnsanlarla konuş", "İl kahvesi, parti, mesaj", "sohbet", "#2e86de", "#173a66"],
      ["", "Nerede ne var?", "Soru sor, seni götürelim", "soru", "#7B61FF", "#3d2a8a"]
    ],
    is: [
      ["para", "Para kazan", "Maaş, ek iş, işe gir", "para", "#1f9e86", "#0f5246"],
      ["sirketkur", "Şirket kur", "Şartlar ve adımlar", "sirket", "#d4a62c", "#5c4410"],
      ["sirketturleri", "Şirket türleri", "Hangisi nasıl kazanır?", "sirket", "#e0843a", "#6a3413"],
      ["isegir", "İşe gir", "İş ilanları, mesai, maaş", "para", "#2e86de", "#173a66"],
      ["yatirim", "Yatırım yap", "Altın, döviz, hisse, emlak", "para", "#2f9e64", "#124a2c"],
      ["", "Nerede ne var?", "Soru sor, seni götürelim", "soru", "#7B61FF", "#3d2a8a"]
    ],
    hepsi: [
      ["para", "Para kazan", "Maaş, ek iş, işe gir", "para", "#1f9e86", "#0f5246"],
      ["@parti", "Partileri incele", "İstersen katıl ya da bağımsız kal", "parti", "#d8425e", "#6a1c33"],
      ["takvim", "Seçimler ve oy", "Takvim, sandık, sonuç", "sandik", "#e0843a", "#6a3413"],
      ["sirketkur", "Şirket kur", "Türler, şartlar, kazanç", "sirket", "#d4a62c", "#5c4410"],
      ["sohbet", "İnsanlarla konuş", "İl kahvesi, parti, mesaj", "sohbet", "#2e86de", "#173a66"],
      ["", "Nerede ne var?", "Soru sor, seni götürelim", "soru", "#7B61FF", "#3d2a8a"]
    ]
  };
  IK.devlet = '<path d="M3 21h18M5 21V10M9 21V10M15 21V10M19 21V10M3 10l9-6 9 6z"/>';
  IK.kursu = '<path d="M12 3v4M8 7h8l2 6H6zM9 13v8M15 13v8M6 21h12"/>';
  var TARZ = [["siyaset", "Siyaset"], ["is", "İş dünyası"], ["hepsi", "Hepsi"]];
  function tarz() { var v = ls("ymTarz"); return NIYET[v] ? v : "siyaset"; }
  function partim() { var dx = Dx(); return dx && dx.durum && dx.durum.profil ? dx.durum.profil.parti : null; }
  function niyetHtml() {
    var t = tarz(), pr = partim();
    return '<section class="ym-niyet" id="ymNiyet" data-t="' + t + (pr ? "p" : "") + '"><h2>Ne yapmak istiyorsun?</h2><p>Oyunda seni en çok ne ilgilendiriyor? Seç; yalnız onu öne çıkaralım.</p>' +
      '<div class="ym-tarz" role="tablist" aria-label="Oyun tarzı">' + TARZ.map(function (x) { return '<button type="button" role="tab" aria-selected="' + (x[0] === t ? "true" : "false") + '" class="' + (x[0] === t ? "on" : "") + '" onclick="SO_YARDIM.tarzSec(\'' + x[0] + '\')">' + x[1] + "</button>"; }).join("") + "</div>" +
      '<div class="ym-izgara">' +
      NIYET[t].map(function (n) {
        var ad = n[1], alt = n[2], ey;
        if (n[0] === "@parti") { if (pr) { ad = "Partim: " + esc(pr.kisa || ""); alt = "Parti sayfası, sohbet, görevler"; ey = "SO_YARDIM.partimAc()"; } else ey = "SO_YARDIM.partiSec()"; }
        else ey = n[0] ? "SO_YARDIM.cevap('" + n[0] + "')" : "SO_YARDIM.ac({sekme:'gundem'})";
        return '<button type="button" class="ym-kutu" style="--k1:' + n[4] + ";--k2:" + n[5] + '" onclick="' + ey + '"><span class="ym-ik"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + IK[n[3]] + "</svg></span><span><b>" + ad + "</b><small>" + alt + "</small></span></button>";
      }).join("") + "</div></section>";
  }
  function tarzSec(t) { if (!NIYET[t]) return; ls("ymTarz", t); var n = document.getElementById("ymNiyet"); if (n) n.remove(); var u = document.getElementById("ymUlke"); if (u) u.remove(); sadeUygula(); }

  /* ------------------------------------------------------------------ Veri (yalnız mevcut okuma RPC'leri; 2 dk bellekte) */
  var V = { partiler: null, kimlik: null, meclis: null, z: {}, bekle: {} };
  function oku(ad, alan) {
    if (V[alan] && Date.now() - (V.z[alan] || 0) < 120000) return Promise.resolve(V[alan]);
    if (V.bekle[alan]) return V.bekle[alan];
    if (typeof API === "undefined" || !API.rpc) return Promise.resolve(V[alan]);
    V.bekle[alan] = API.rpc(ad).then(function (v) { if (v) { V[alan] = v; V.z[alan] = Date.now(); } return V[alan]; }).catch(function () { return V[alan]; }).then(function (v) { V.bekle[alan] = null; return v; });
    return V.bekle[alan];
  }
  function tarihYaz(iso) {
    if (!iso) return "";
    try {
      var d = new Date(iso), bugun = new Date(), o = { timeZone: "Europe/Istanbul" };
      var gun = d.toLocaleDateString("tr-TR", Object.assign({ day: "numeric", month: "long" }, o)), saat = d.toLocaleTimeString("tr-TR", Object.assign({ hour: "2-digit", minute: "2-digit" }, o));
      var ayni = d.toLocaleDateString("tr-TR", o) === bugun.toLocaleDateString("tr-TR", o);
      return (ayni ? "bugün" : gun) + " " + saat;
    } catch (_) { return ""; }
  }
  function turAd(k) { try { if (typeof TUR !== "undefined" && TUR[k]) return TUR[k].ad; } catch (_) {} return { mv: "Genel Seçim", cb: "Cumhurbaşkanlığı Seçimi", cb2: "Cumhurbaşkanlığı 2. Tur", bel: "Belediye Başkanlığı Seçimi", kurultay: "Kurultay" }[k] || "Seçim"; }
  function secimOzet() {
    var dx = Dx(), t = (dx && dx.durum && dx.durum.takvim) || [], su = Date.now();
    var acik = t.filter(function (x) { return x.asama === "oy"; })[0];
    if (acik) return { s: acik, baslik: turAd(acik.tur) + " sandığı açık", alt: "Oy verme " + tarihYaz(acik.oy_bit) + "'e kadar" + (acik.oy_verdim ? " · oyunu kullandın" : ""), acik: true };
    var say = t.filter(function (x) { return x.asama === "sayim"; })[0];
    if (say) return { s: say, baslik: turAd(say.tur) + ": oylar sayılıyor", alt: "Sonuç " + tarihYaz(say.sonuc_at) };
    var bas = t.filter(function (x) { return x.asama === "basvuru"; })[0];
    if (bas) return { s: bas, baslik: turAd(bas.tur) + ": adaylık başvurusu açık", alt: "Başvuru " + tarihYaz(bas.basvuru_bit) + "'e kadar" };
    var sira = t.filter(function (x) { return x.asama !== "bitti" && x.oy_bas && Date.parse(x.oy_bas) > su; }).sort(function (a, b) { return Date.parse(a.oy_bas) - Date.parse(b.oy_bas); })[0];
    if (sira) return { s: sira, baslik: "Sıradaki: " + turAd(sira.tur), alt: "Sandık " + tarihYaz(sira.oy_bas) + "'te açılır" };
    return { s: null, baslik: "Seçim takvimi", alt: "Bütün seçimler ve sonuçlar Sandık'ta" };
  }
  function oyHakki() {
    var dx = Dx(), p = dx && dx.durum && dx.durum.profil; if (!p) return null;
    var engel = p.hesap_engeli, m = engel && /(\d+)\s*gün/.exec(engel);
    if (!engel) return null;
    if (m && p.olusturma) {
      var kalan = Date.parse(p.olusturma) + (+m[1]) * 864e5 - Date.now();
      if (kalan > 0) { var sa = Math.ceil(kalan / 36e5); return "Oy hakkın " + (sa >= 24 ? Math.ceil(sa / 24) + " gün" : sa + " saat") + " sonra açılır (yeni hesap kuralı). O zamana kadar partine katıl, sohbete gir, ilk adımlarını bitir."; }
    }
    return String(engel);
  }
  function ulkeHtml() {
    var m = V.meclis, pr = partim(), so = secimOzet(), oh = oyHakki(), h = '<section class="ym-ulke" id="ymUlke" data-i="' + ulkeImza() + '"><h2>Türkiye\'de şu an</h2>';
    if (m && m.partiler && m.partiler.length) {
      var top = Math.max(1, +m.toplam || 600), pl = m.partiler.slice().sort(function (a, b) { return b.n - a.n; });
      h += '<div class="ym-bar" role="img" aria-label="Meclis dağılımı">' + pl.map(function (x) { return '<i style="width:' + (x.n * 100 / top).toFixed(2) + "%;background:" + esc(x.renk) + '"></i>'; }).join("") +
        (m.bagimsiz ? '<i style="width:' + (m.bagimsiz * 100 / top).toFixed(2) + '%;background:#8a93ad"></i>' : "") + "</div>" +
        '<div class="ym-bar-yazi">' + pl.slice(0, 6).map(function (x) { return '<span style="--c:' + esc(x.renk) + '">' + esc(x.kisa) + " " + x.n + "</span>"; }).join("") + (m.bagimsiz ? '<span style="--c:#8a93ad">Bağımsız ' + m.bagimsiz + "</span>" : "") + "</div>" +
        '<div class="ym-us" style="border-top:0;margin-top:0;padding-top:2px"><div><small>Meclis</small><b>' + (m.dolu != null ? m.dolu + " / " + top + " sandalye dolu" : top + " sandalye") + '</b></div><button type="button" onclick="SO_YARDIM.git(\'meclis\')">Meclis ›</button></div>';
    }
    h += '<div class="ym-us"><div><small>Seçim</small><b>' + esc(so.baslik) + "</b><em>" + esc(so.alt) + "</em>" + (oh ? '<em class="uyari">' + esc(oh) + "</em>" : "") + "</div>" +
      '<button type="button" class="' + (so.acik && !oh && !(so.s && so.s.oy_verdim) ? "acil" : "") + '" onclick="SO_YARDIM.git(\'sandik\')">' + (so.acik && !oh && !(so.s && so.s.oy_verdim) ? "Oy ver ›" : "Sandık ›") + "</button></div>";
    h += pr ? '<div class="ym-us"><div><small>Partin</small><b>' + esc(pr.ad || pr.kisa) + '</b><em>Parti sohbeti, kurultay ve aday listeleri parti sayfanda.</em></div><button type="button" onclick="SO_YARDIM.partimAc()">Partim ›</button></div>'
      : '<div class="ym-us"><div><small>Partin</small><b>Bağımsızsın</b><em>Böyle kalabilirsin; bağımsız da oy verir, aday olursun. İstersen partileri incele, sana yakın olana katıl.</em></div><button type="button" onclick="SO_YARDIM.partiSec()">Partileri incele ›</button></div>';
    return h + "</section>";
  }
  function ulkeImza() { var pr = partim(), so = secimOzet(), m = V.meclis; return [tarz(), pr ? pr.id : 0, so.baslik, so.alt, m ? m.dolu : "-", oyHakki() ? 1 : 0].join("|"); }

  /* ------------------------------------------------------------------ Parti seçici */
  function ideoYaz(l) { try { if (typeof ideolojiYaz === "function") return ideolojiYaz(l); } catch (_) {} return (l || []).join(" · "); }
  function ambHtml(p) { try { if (typeof amblemKutu === "function") return amblemKutu(p, 46); } catch (_) {} return '<div class="amb" style="width:46px;height:46px;border-radius:12px;background:' + esc(p.renk) + '"></div>'; }
  function partiListeHtml(pl, kim) {
    return (pl || []).filter(function (p) { return !p.kurulus_bit; }).map(function (p) {
      var k = (kim || []).filter(function (x) { return x.parti && x.parti.id === p.id; })[0] || {};
      var ide = k.ideolojiler && k.ideolojiler.length ? ideoYaz(k.ideolojiler) : "";
      return '<div class="ym-pk" style="--pr:' + esc(p.renk) + '"><div class="ym-pk-ust">' + ambHtml(p) + "<div><b>" + esc(p.ad) + " (" + esc(p.kisa) + ")</b>" + (ide ? "<span>" + esc(ide) + "</span>" : "") + "</div></div>" +
        (k.slogan ? "<q>“" + esc(k.slogan) + "”</q>" : "") +
        "<small>" + (+p.uye || 0) + " üye · " + (+p.vekil || 0) + " milletvekili" + (p.gb ? " · Genel başkan: " + esc(p.gb) : "") + (p.ittifak && p.ittifak.ad ? " · " + esc(p.ittifak.ad) : "") + "</small>" +
        '<div class="ym-pk-dugme"><button type="button" data-ym-incele="' + (+p.id) + '">İncele</button><button type="button" class="katil" data-ym-katil="' + (+p.id) + '">Katıl</button></div></div>';
    }).join("");
  }
  function partiBagla(kok) {
    kok.querySelectorAll("[data-ym-incele]").forEach(function (b) { b.onclick = function () { var id = +b.getAttribute("data-ym-incele"), f = fn("partiDetay"), e = fn("ekranAc"); panoKapat(); if (f && e) e(function () { return f(id); }); else sekme("parti"); }; });
    kok.querySelectorAll("[data-ym-katil]").forEach(function (b) { b.onclick = function () { var id = +b.getAttribute("data-ym-katil"), f = fn("partiyeKatil"); panoKapat(); if (f) { V.z.partiler = 0; f(id); } else sekme("parti"); }; });
  }
  var PS_BAS = "<h2>Partileri incele</h2><p>Katılmak zorunlu değil; bağımsız kalabilirsin. Katılırsan üyelik ücretsizdir ve istediğin zaman değiştirebilirsin. Üyeler genel başkanı seçer, adayları belirler.</p>";
  function partiBakti() { try { if (window.REHBER && REHBER.isaretle && !(REHBER.goruldu && REHBER.goruldu("parti_bakti"))) REHBER.isaretle("ipucu:parti_bakti"); } catch (_) {} }
  function partiSecAc() {
    if (partim()) return partimAc();
    partiBakti();
    css(); panoKapat();
    try { var mk = fn("soPaMenuKapat"); if (mk) mk(); } catch (_) {}
    var a = document.createElement("div"); a.id = "ymKatman"; a.className = "ym-katman"; a.setAttribute("role", "dialog"); a.setAttribute("aria-modal", "true");
    a.innerHTML = '<div class="ym-pano genis"><div class="ym-ust"><span>Partiler</span><button type="button" data-ym="kapat">Kapat</button></div>' + PS_BAS + '<div id="ymPsListe"><p style="padding:18px 0;color:var(--mut,#98A4C4)">Partiler yükleniyor…</p></div></div>';
    a.addEventListener("click", function (ev) { if (ev.target === a) panoKapat(); });
    a.querySelector('[data-ym="kapat"]').onclick = panoKapat;
    document.body.appendChild(a);
    Promise.all([oku("partiler", "partiler"), oku("parti_kimlikleri", "kimlik")]).then(function (r) {
      var l = document.getElementById("ymPsListe"); if (!l) return;
      if (!r[0] || !r[0].length) { l.innerHTML = '<p style="padding:14px 0">Partiler şu an yüklenemedi.</p><button type="button" class="btn" data-ym-git="parti">Partiler ekranını aç ›</button>'; gitBagla(l); return; }
      l.innerHTML = partiListeHtml(r[0], r[1]); partiBagla(l);
    });
  }
  function partimAc() { var pr = partim(), f = fn("partiDetay"), e = fn("ekranAc"); panoKapat(); if (pr && f && e) e(function () { return f(pr.id); }); else sekme("parti"); }
  /* Partiler ekranı: partisi olmayana seçici en üstte */
  var psBekliyor = false;
  function partilerUygula() {
    var dx = Dx(); if (!dx || !dx.durum || !dx.durum.profil) return;
    var var_ = document.getElementById("ymPartiSec");
    if (dx.sekme !== "parti" || (dx.yigin && dx.yigin.length) || partim()) { if (var_) var_.remove(); return; }
    var ic = document.getElementById("icerik"); if (!ic) return;
    if (var_) { if (var_.parentNode === ic && ic.firstElementChild !== var_) ic.insertAdjacentElement("afterbegin", var_); return; }   // başka modüller üstüne kart eklediyse yeniden en üste
    if (psBekliyor) return;
    if (ic.querySelector(".yukleniyor") || ic.querySelectorAll(".kart").length < 2) return;      // ekran daha çizilmedi
    psBekliyor = true;
    var pl = null; try { if (typeof PARTI_ON !== "undefined" && PARTI_ON && PARTI_ON.length) pl = PARTI_ON; } catch (_) {}
    Promise.all([pl ? Promise.resolve(pl) : oku("partiler", "partiler"), oku("parti_kimlikleri", "kimlik")]).then(function (r) {
      psBekliyor = false;
      var d2 = Dx(), ic2 = document.getElementById("icerik");
      if (!ic2 || !d2 || d2.sekme !== "parti" || (d2.yigin && d2.yigin.length) || partim() || document.getElementById("ymPartiSec") || !r[0] || !r[0].length) return;
      css();
      var k = document.createElement("section"); k.id = "ymPartiSec"; k.className = "ym-ps";
      k.innerHTML = PS_BAS + partiListeHtml(r[0], r[1]);
      ic2.insertAdjacentElement("afterbegin", k); partiBagla(k); partiBakti();
    }).catch(function () { psBekliyor = false; });
  }

  function sadeTemizle(ic) {
    ic.classList.remove("ym-sade");
    var n = document.getElementById("ymNiyet"); if (n) n.remove();
    var u = document.getElementById("ymUlke"); if (u) u.remove();
    var t = document.getElementById("ymTam"); if (t) t.remove();
    var dv = document.getElementById("ymDavet"); if (dv) dv.remove();
  }
  function sadeUygula() {
    var dx = Dx(); if (!dx || !dx.durum || !dx.durum.profil) return;
    var ic = document.getElementById("icerik"); if (!ic) return;
    var gundemde = dx.sekme === "gundem" && !(dx.yigin && dx.yigin.length);
    if (!gundemde || !sadeAcik()) { if (ic.classList.contains("ym-sade") || document.getElementById("ymTam") || document.getElementById("ymNiyet") || document.getElementById("ymUlke")) sadeTemizle(ic); return; }
    css();
    // 1) Vitrin kartlarını işaretle (silinmez; sınıfla gizlenir)
    FAZLA.forEach(function (s) { ic.querySelectorAll(s).forEach(function (el) { if (!el.classList.contains("ym-fazla")) el.classList.add("ym-fazla"); }); });
    Array.prototype.forEach.call(ic.children, function (el) {
      if (el.classList.contains("ym-fazla") || el.id === "rhIlk" || el.id === "ogKart" || el.id === "ymNiyet" || el.id === "ymTam" || el.id === "ymUlke" || el.id === "ymDavet") return;
      if (el.classList.contains("kart") && FAZLA_KART.some(function (s) { return el.querySelector(s); }) && !el.querySelector('.olay, [onclick*="secimEkrani"], [onclick*="sandikAc"]')) el.classList.add("ym-fazla");
      if (el.classList.contains("bolum-bas") && FAZLA_BASLIK.test(norm(el.textContent).trim())) {
        el.classList.add("ym-fazla");
        var s = el.nextElementSibling; if (s && s.classList.contains("kart") && !s.id) s.classList.add("ym-fazla");
      }
    });
    // 2) İlk adımlar en üste: maaş kumbarasının hemen altına
    var kumbara = ic.querySelector(".pa-kumbara") || ic.querySelector(".pa-hero"), ilk = document.getElementById("rhIlk");
    var capa = kumbara || null;
    if (ilk && capa && capa.nextElementSibling !== ilk && !(capa.nextElementSibling && capa.nextElementSibling.id === "ymUlke" && capa.nextElementSibling.nextElementSibling === ilk)) { capa.insertAdjacentElement("afterend", ilk); }
    if (ilk) ilk._rhYer = 1;
    // 2b) "Türkiye'de şu an" (siyaset ve hepsi tarzında): kumbaranın altında, İlk adımların üstünde
    var ulke = document.getElementById("ymUlke");
    if (tarz() === "is") { if (ulke) ulke.remove(); ulke = null; }
    else {
      if (!V.meclis && !V.bekle.meclis) oku("meclis", "meclis").then(planla);
      if (ulke && ulke.getAttribute("data-i") !== ulkeImza()) { ulke.remove(); ulke = null; }
      if (!ulke) { var tu = document.createElement("div"); tu.innerHTML = ulkeHtml(); ulke = tu.firstChild; }
      if (capa) { if (capa.nextElementSibling !== ulke) capa.insertAdjacentElement("afterend", ulke); }
      else if (ic.firstElementChild !== ulke) ic.insertAdjacentElement("afterbegin", ulke);
      if (ilk && ulke.nextElementSibling !== ilk && ilk.parentNode === ulke.parentNode) ulke.insertAdjacentElement("afterend", ilk);
    }
    // 3) Niyet kutuları
    var niyet = document.getElementById("ymNiyet");
    var once = (ilk && capa && ilk.parentNode === capa.parentNode) ? ilk : (ulke || capa);
    // 04.12.2026: "Oyunu öğren" görev kartı (ogretici.js) İlk adımların hemen altında kalır; niyet kutuları onun altına
    var ogk = document.getElementById("ogKart"); if (once && ogk && ogk.parentNode === once.parentNode) once = ogk;
    if (niyet && niyet.getAttribute("data-t") !== tarz() + (partim() ? "p" : "")) { niyet.remove(); niyet = null; }
    if (!niyet) {
      var tmp = document.createElement("div"); tmp.innerHTML = niyetHtml(); niyet = tmp.firstChild;
      if (once) once.insertAdjacentElement("afterend", niyet); else ic.insertAdjacentElement("afterbegin", niyet);
    } else if (once && once.nextElementSibling !== niyet) once.insertAdjacentElement("afterend", niyet);
    // 3b) Arkadaşını getir (davetle gelenlerin %76'sı kalıyor, davetsiz %30)
    if (fn("davetEkrani") && niyet && !document.getElementById("ymDavet")) {
      var dv = document.createElement("button"); dv.type = "button"; dv.id = "ymDavet"; dv.className = "ym-tam ym-davet";
      dv.innerHTML = "Arkadaşını getir, birlikte oynayın<small>Davet ettiğin biri aktif olunca ikinize de ödül · Davet kodunu paylaş</small>";
      dv.onclick = function () { var e = fn("ekranAc"), d = fn("davetEkrani"); if (e && d) e(function () { return d(); }); };
      niyet.insertAdjacentElement("afterend", dv);
    }
    // 4) "Tamamını göster" düğmesi
    var tam = document.getElementById("ymTam");
    if (!tam) {
      tam = document.createElement("button"); tam.type = "button"; tam.id = "ymTam"; tam.className = "ym-tam";
      tam.onclick = function () { T.tam = !T.tam; ls("ymSadeTam", T.tam ? "1" : null); sadeUygula(); if (!T.tam) { try { ic.scrollTop = 0; window.scrollTo(0, 0); } catch (_) {} } };
      ic.appendChild(tam);
    } else if (ic.lastElementChild !== tam) ic.appendChild(tam);
    var metin = T.tam ? "Sade görünüme dön<small>Yalnız en gerekli kartlar kalsın</small>" : "Gündemin tamamını göster<small>TV, Kürsü, basın, panolar, haberler ve diğerleri</small>";
    if (tam._m !== metin) { tam.innerHTML = metin; tam._m = metin; }
    if (ic.classList.contains("ym-sade") === T.tam) ic.classList.toggle("ym-sade", !T.tam);
  }
  function planla() { if (T.z) return; T.z = requestAnimationFrame(function () { T.z = 0; try { sadeUygula(); } catch (_) {} try { partilerUygula(); } catch (_) {} }); }

  /* ------------------------------------------------------------------ Menü çekmecesi ve menü araması */
  function cekmeceHtml() {
    css();
    return '<button type="button" class="ym-cekmece" onclick="SO_YARDIM.ac()"><span class="ym-ik">?</span><span><b>Nasıl yapılır? · Nerede ne var?</b><small>Sorunu yaz ya da seç; adım adım gösterip seni oraya götürelim</small></span></button>';
  }

  function kur() {
    css();
    var app = document.getElementById("app"); if (!app) return;
    new MutationObserver(planla).observe(app, { childList: true, subtree: true });
    planla();
  }

  window.SO_YARDIM = {
    ac: merkezAc, cevap: cevapAc, ara: ara, git: git,
    partiSec: partiSecAc, partimAc: partimAc, tarzSec: tarzSec, tarz: tarz,
    cekmeceHtml: cekmeceHtml, sadeAcik: sadeAcik, sorular: function () { return SORU.slice(); },
    ipucu: function (k) { return IPUCU[k] || null; }
  };
  window.yardimMerkeziAc = merkezAc;
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", kur); else kur();
})();
