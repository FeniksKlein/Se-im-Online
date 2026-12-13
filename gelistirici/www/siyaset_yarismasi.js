/* 09.12.2026 · SİYASET YARIŞMASI: haftalık, eleme usulü, 15 soru. 13.12.2026: bekleme odası (son 5 dk), büyük geri sayım (son 1 dk), soru süresi kutuları, şık yüzdeleri (dagilim), sonraki soruya sayaç. Arka uç: sql/zz_20261209_siyaset_yarismasi.sql.
   Gündem'de kart (sandikGundemHtml'i sarar) + yarışma ekranı. Hangi sorunun açık olduğunu sunucunun verdiği takvim ve saat belirler;
   ekran yalnız o anı gösterir. İstekler 1 saniyeye yayılır. Doğru cevap, süre bitmeden sunucudan gelmez.
   Zamanlayıcı D.canli'ye de yazılır: başka ekrana geçince (iskelet → canliDurdur) durur. */
(function () {
  "use strict";
  if (window.SO_SIYASET_YARISMASI_V1) return;
  window.SO_SIYASET_YARISMASI_V1 = true;

  var S = { d: null, at: 0, istek: null, fark: 0, soru: {}, sonuc: {}, ucus: {}, secim: {}, kod: "", yenile: 0 };
  var ZORLUK = ["", "Kolay", "Orta", "Zor"], HARF = ["A", "B", "C", "D"];

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function tl(n) { return Number(n || 0).toLocaleString("tr-TR") + " ₺"; }
  function ms(x) { return new Date(x).getTime(); }
  function an() { return Date.now() + S.fark; }
  function tarih(x) { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", weekday: "long", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); }
  function kalanYaz(m) {
    var s = Math.max(0, Math.ceil(m / 1000)), g = Math.floor(s / 86400), sa = Math.floor(s % 86400 / 3600), dk = Math.floor(s % 3600 / 60), sn = s % 60, iki = function (n) { return (n < 10 ? "0" : "") + n; };
    return g ? g + " gün " + sa + " saat" : sa ? sa + " saat " + dk + " dakika" : iki(dk) + ":" + iki(sn);
  }
  function saat(x) { return new Date(x).toLocaleTimeString("tr-TR", { timeZone: "Europe/Istanbul", hour: "2-digit", minute: "2-digit" }); }
  // 13.12.2026: bekleme odası başlamadan 5 dk önce açılır, son 1 dk'da büyük geri sayım.
  var LOBI_MS = 300000, GERI_MS = 60000;
  function bekleMod(e) { var m = e.bas - an(); return m <= GERI_MS ? "geri" : m <= LOBI_MS ? "lobi" : "kayit"; }
  function araSn() { var l = (S.d && S.d.yarisma && S.d.yarisma.takvim) || []; return l.length > 1 ? Math.round((ms(l[1].acilis) - ms(l[0].kapanis)) / 1000) : 0; }
  function sureKart(d) {
    var s = d.sure || [12, 12, 15], a = araSn();
    return '<div class="sy-sure"><div><b>' + Number(s[0]) + " sn</b>Soru 1–5</div><div><b>" + Number(s[1]) + " sn</b>Soru 6–10</div><div><b>" + Number(s[2]) + " sn</b>Soru 11–15</div></div>"
      + '<p class="kucuk" style="margin-top:8px;text-align:center">Her soruda cevap süresi. ' + (a ? "Süre bitince sonuç gösterilir, yaklaşık " + a + " saniye sonra yeni soru kendiliğinden gelir." : "Süre bitince sonuç gösterilir, ardından yeni soru kendiliğinden gelir.") + "</p>";
  }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function el(id) { return document.getElementById(id); }

  function stil() {
    if (el("syStil")) return;
    var s = document.createElement("style"); s.id = "syStil";
    s.textContent = ".sy-giris{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:64px;margin:6px 0 10px;padding:12px 14px;border-radius:18px;border:1px solid rgba(255,206,92,.35);background:linear-gradient(135deg,#1d2a5c,#33205c);color:#eef1f8;font:inherit;text-align:left;cursor:pointer}"
      + ".sy-giris>span:first-child{flex:1;min-width:0}.sy-giris b{display:block;font-size:17px;line-height:1.25}.sy-giris small{display:block;font-size:14px;line-height:1.4;margin-top:3px;opacity:.92;overflow-wrap:anywhere}.sy-giris i{font-style:normal;font-size:24px;opacity:.7}.sy-giris.canli{border-color:#ff6b70}"
      + ".sy-bas{text-align:center;padding:20px 16px}.sy-bas h2{margin:0;font-size:24px}.sy-odul{font-size:34px;font-weight:850;color:#F1D48A;line-height:1.15;margin:10px 0 2px}.sy-geri{font-size:30px;font-weight:850;font-variant-numeric:tabular-nums;margin:12px 0 2px}"
      + ".sy-not{font-size:14.5px;line-height:1.5;padding:12px;border-radius:12px;background:rgba(255,255,255,.06);margin-top:12px;text-align:left;overflow-wrap:anywhere}.sy-not.iyi{background:rgba(72,199,142,.16)}.sy-not.kotu{background:rgba(240,69,75,.16)}"
      + ".sy-kural{margin:8px 0 0;padding-left:20px;font-size:14.5px;line-height:1.6}.sy-kural li{margin:4px 0}"
      + ".sy-ust{display:flex;justify-content:space-between;gap:10px;font-size:14px;font-weight:650;margin-bottom:8px}.sy-adim{display:flex;gap:3px;margin-bottom:14px}.sy-adim i{flex:1;height:5px;border-radius:3px;background:rgba(255,255,255,.14)}.sy-adim i.g{background:#48c78e}.sy-adim i.s{background:#F1D48A}"
      + ".sy-sayac{display:flex;align-items:center;gap:12px;margin-bottom:14px}.sy-sayac b{font-size:30px;min-width:44px;text-align:center;font-variant-numeric:tabular-nums;line-height:1}.sy-sayac div{flex:1;height:10px;border-radius:6px;background:rgba(255,255,255,.12);overflow:hidden}.sy-sayac div i{display:block;height:100%;background:#F1D48A;border-radius:6px}.sy-sayac.az b{color:#ff8a8e}.sy-sayac.az div i{background:#f0454b}"
      + ".sy-soru{font-size:20px;line-height:1.4;font-weight:700;margin:0 0 16px;overflow-wrap:anywhere}.sy-sik{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:56px;margin:0 0 10px;padding:12px 14px;border-radius:14px;border:1.5px solid rgba(255,255,255,.2);background:rgba(255,255,255,.05);color:inherit;font:inherit;font-size:17px;line-height:1.35;text-align:left;cursor:pointer;overflow-wrap:anywhere}"
      + ".sy-sik>span{flex:1;min-width:0;position:relative}.sy-sik{position:relative;overflow:hidden}.sy-sik u{position:absolute;left:0;top:0;bottom:0;background:rgba(255,255,255,.11);text-decoration:none;pointer-events:none}.sy-sik em{position:relative}.sy-sik strong{position:relative;flex:none;font-size:16px;font-weight:800;font-variant-numeric:tabular-nums}.sy-sik em{font-style:normal;flex:none;width:30px;height:30px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:rgba(255,255,255,.12);font-weight:800;font-size:15px}.sy-sik:disabled{cursor:default;opacity:1;color:inherit}.sy-sik.secili{border-color:#F1D48A;background:rgba(241,212,138,.18)}.sy-sik.dogru{border-color:#48c78e;background:rgba(72,199,142,.22)}.sy-sik.yanlis{border-color:#f0454b;background:rgba(240,69,75,.2)}"
      + ".sy-kalan{text-align:center;font-size:15px;margin-top:8px}.sy-kalan b{font-size:26px;display:block}.sy-sira{display:flex;justify-content:space-between;gap:12px;padding:9px 0;border-bottom:1px solid rgba(255,255,255,.1);font-size:15px}.sy-sira span:first-child{min-width:0;overflow-wrap:anywhere}.sy-sira span:last-child{flex:none;font-weight:700}.sy-sira:last-child{border:0}"
      + ".sy-rozet{display:inline-block;padding:5px 13px;border-radius:999px;background:rgba(72,199,142,.18);color:#7fe0b4;font-size:13.5px;font-weight:750;margin-bottom:10px}.sy-dev{font-size:104px;font-weight:850;line-height:1;font-variant-numeric:tabular-nums;color:#F1D48A;margin:18px 0 6px}"
      + ".sy-sure{display:flex;gap:8px;margin-top:12px}.sy-sure div{flex:1;min-width:0;padding:10px 4px;border-radius:12px;background:rgba(255,255,255,.07);text-align:center;font-size:13.5px;line-height:1.35}.sy-sure b{display:block;font-size:21px;color:#F1D48A}"
      + ".sy-sl{font-size:13.5px;font-weight:650;opacity:.85;margin-bottom:5px}.sy-sonra{text-align:center;font-size:15.5px;font-weight:650;margin-top:12px}.sy-sonra b{font-size:20px;color:#F1D48A;font-variant-numeric:tabular-nums}"
      + ".sy-form input,.sy-form select,.sy-form textarea{width:100%;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px}";
    document.head.appendChild(s);
  }

  /* ---------- veri ---------- */
  function durumAl(zorla) {
    if (S.istek) return S.istek;
    if (!zorla && S.d && Date.now() - S.at < 60000) return Promise.resolve(S.d);
    var b = Date.now();
    S.istek = API.rpc("yarisma_durum").then(function (v) {
      var son = Date.now(); if (v && v.simdi) S.fark = ms(v.simdi) - (b + son) / 2;
      var eski = S.d && S.d.yarisma && S.d.yarisma.id, yeni = v && v.yarisma && v.yarisma.id;
      if (eski !== yeni) { S.soru = {}; S.sonuc = {}; S.secim = {}; S.ucus = {}; }
      S.d = v; S.at = son; S.istek = null; return v;
    }, function (err) { S.istek = null; throw err; });
    return S.istek;
  }
  // Aynı isteği bir kez gönderir; başarısız olursa 700 ms sonra yeniden denenebilir.
  function getir(tur, no) {
    var a = tur + no; if (S[tur][no] || S.ucus[a]) return; S.ucus[a] = 1;
    var yar = S.d && S.d.yarisma && S.d.yarisma.id;
    API.rpc("yarisma_" + tur, { p_no: no }).then(function (v) {
      if (!S.d || !S.d.yarisma || S.d.yarisma.id !== yar) return;
      S[tur][no] = v; S.ucus[a] = 0; if (tur === "soru" && v.secimim != null) S.secim[no] = { i: v.secimim, tamam: true }; ciz();
    }, function () { setTimeout(function () { S.ucus[a] = 0; }, 700); });
  }

  /* ---------- şu an ne oluyor ---------- */
  function evre() {
    var y = S.d && S.d.yarisma; if (!y) return { ad: "yok" };
    var t = an(), l = y.takvim || [];
    if (!l.length) return { ad: "bekle", bas: ms(y.bas) };
    if (t < ms(l[0].acilis)) return { ad: "bekle", bas: ms(l[0].acilis) };
    for (var i = 0; i < l.length; i++) {
      if (t < ms(l[i].son)) return t >= ms(l[i].acilis) ? { ad: "soru", no: l[i].no, q: l[i] } : { ad: "sonuc", no: l[i - 1].no, q: l[i - 1], sonra: ms(l[i].acilis) };
      var r = S.sonuc[l[i].no]; if (r && Number(r.kalan) === 0) return { ad: "bitti", no: l[i].no };
    }
    var s = l[l.length - 1]; return t < ms(s.son) + 6000 ? { ad: "sonuc", no: s.no, q: s } : { ad: "bitti", no: s.no };
  }
  function elendim(no) { for (var i = 1; i <= no; i++) { var r = S.sonuc[i]; if (r && !r.devam) return true; } var b = S.d.yarisma.ben || {}; return !b.katildim || b.devam === false; }

  /* ---------- parçalar ---------- */
  function adimlar(no, bitti) { var h = '<div class="sy-adim" aria-hidden="true">'; for (var i = 1; i <= 15; i++) h += '<i class="' + (i < no || (bitti && i === no) ? "g" : i === no ? "s" : "") + '"></i>'; return h + "</div>"; }
  function siklar(l, sec, dogru, kapali, dag) {
    var top = 0; if (dag) for (var j = 0; j < dag.length; j++) top += Number(dag[j]) || 0;
    return (l || []).map(function (x, i) {
      var c = dogru != null ? (i === dogru ? " dogru" : i === sec ? " yanlis" : "") : i === sec ? " secili" : "";
      return '<button type="button" class="sy-sik' + c + '"' + (kapali ? " disabled" : "") + ' onclick="yarismaSec(' + i + ')">' + (dag ? '<u style="width:' + (top ? Math.round(100 * (Number(dag[i]) || 0) / top) : 0) + '%"></u>' : "") + "<em>" + HARF[i] + "</em><span>" + k(x) + "</span>" + (dag ? "<strong>%" + (top ? Math.round(100 * (Number(dag[i]) || 0) / top) : 0) + "</strong>" : "") + "</button>";
    }).join("");
  }
  function kurallar(d) {
    var s = d.sure || [12, 12, 15], l = (d.yarisma && d.yarisma.takvim) || [], dk = l.length ? Math.max(1, Math.round((ms(l[l.length - 1].son) - ms(l[0].acilis)) / 60000)) : 6;
    return '<section class="kart"><h3>Nasıl oynanır?</h3><ol class="sy-kural"><li>Herkes aynı anda başlar. 15 soru, yaklaşık ' + dk + ' dakika.</li><li>İlk 10 soruda ' + Number(s[0]) + ", son 5 soruda " + Number(s[2]) + " saniyen var. Verdiğin cevap değişmez.</li>"
      + "<li>Yanlış yapan ya da süresinde cevap vermeyen elenir, izlemeye devam eder.</li><li>Her sorunun ardından hangi şıkkı oyuncuların yüzde kaçının işaretlediği gösterilir.</li><li>Her hafta büyük ödül " + tl(d.havuz_taban || 1000000) + ". 15 soruyu da bilenler havuzu eşit paylaşır; tek kişi bilirse hepsi onun.</li><li>Hepsini bilen çıkmazsa havuz sonraki haftanın ödülünün üstüne devreder (en çok " + tl(d.havuz_ust) + ").</li>"
      + "<li>Katılım ücretsizdir. " + (Number(d.min_gun) > 0 ? "Hesabın en az " + Number(d.min_gun) + " günlük olmalı; her" : "Her") + " cihazdan bir kişi yarışır.</li><li>Bağlantın koparsa süre durmaz. Başlamadan önce internetini kontrol et.</li></ol></section>";
  }
  function sonYarisma(r, baslik) {
    if (!r) return "";
    var h = '<section class="kart"><h3>' + k(baslik) + '</h3><p class="alt">' + k(tarih(r.bas)) + " · " + Number(r.katilan || 0) + " yarışmacı</p>";
    if (r.benim) h += '<div class="sy-not ' + (r.benim.odul ? "iyi" : "") + '">' + (r.benim.odul ? "15 sorunun hepsini bildin, " + tl(r.benim.odul) + " kazandın." : "Sen " + Number(r.benim.dogru) + " soru bildin.") + "</div>";
    h += Number(r.kazanan) > 0 ? '<p style="margin:12px 0 4px"><b>' + Number(r.kazanan) + " kişi 15 soruyu bildi · kişi başı " + tl(r.pay) + "</b></p>" + (r.kazananlar || []).map(function (x) { return '<div class="sy-sira"><span>' + k(x.kad) + "</span><span>" + tl(x.odul) + "</span></div>"; }).join("")
      : '<p style="margin:12px 0 4px"><b>15 soruyu tamamlayan çıkmadı.</b> En uzağa giden ' + Number(r.enuzak || 0) + " soru bildi. Havuz devretti: " + tl(r.sonraki_havuz) + ".</p>";
    if ((r.partiler || []).length) h += '<h3 style="margin-top:16px">En bilgili partiler</h3>' + r.partiler.map(function (x) { return '<div class="sy-sira"><span>' + k(x.kisa) + " · " + Number(x.kisi) + " yarışmacı</span><span>" + String(x.ort).replace(".", ",") + " doğru</span></div>"; }).join("") + '<p class="kucuk">Yarışmacı başına ortalama doğru sayısı. En az 5 yarışmacısı olan partiler sıralanır.</p>';
    return h + "</section>";
  }
  function yonetim(y) {
    if (!y) return "";
    var n = y.sorular || [0, 0, 0], az = Math.floor(Math.min(n[0], n[1], n[2]) / 5);
    return '<section class="kart"><h3>Yönetim</h3><p class="alt">' + (y.aktif ? "Yarışmalar her hafta kendiliğinden planlanıyor." : y.oto_ac ? "Kapalı. Oyuncuların çoğu yeni sürüme (" + k(y.min_surum) + ") geçince kendiliğinden açılacak." : "Kapalı.") + "</p>"
      + '<div class="sy-not">Kullanılmamış soru: ' + Number(n[0]) + " kolay, " + Number(n[1]) + " orta, " + Number(n[2]) + " zor. " + (az ? az + " yarışmaya yeter." : "<b>Yeni yarışma için her gruptan en az 5 soru gerekiyor.</b>") + "</div>"
      + '<button class="btn" onclick="yarismaSoruEkle()">Soru ekle</button><button class="btn ikinci" onclick="yarismaTarih()">Yarışma tarihini belirle</button>'
      + (S.d.yarisma ? '<button class="btn ikinci" onclick="yarismaYonet(\'iptal\')">Bu yarışmayı iptal et</button>' : "")
      + (y.aktif ? '<button class="btn ikinci" onclick="yarismaYonet(\'kapat\')">Yarışmaları kapat</button>' : '<button class="btn ikinci" onclick="yarismaYonet(\'ac\')">Beklemeden şimdi aç</button>') + "</section>";
  }

  /* ---------- evre görünümleri ---------- */
  function bekleHtml(e) {
    var d = S.d, y = d.yarisma, b = y.ben || {}, m = bekleMod(e);
    var kayit = b.katildim ? "" : b.engel ? '<div class="sy-not">' + k(b.engel) + "</div>" : '<button class="btn" id="syKatil" style="margin-top:14px" onclick="yarismaKatil()">Yarışmaya katıl</button>';
    if (m === "geri") {
      return '<section class="kart sy-bas"><div class="sy-rozet">Bekleme odası</div><h2>Yarışma başlıyor</h2><div class="sy-dev" id="syGeri" data-sn="1">' + Math.max(0, Math.ceil((e.bas - an()) / 1000)) + '</div><div class="kucuk">saniye sonra ilk soru kendiliğinden önüne gelecek</div>'
        + (b.katildim ? '<div class="sy-not iyi"><b>Hazır ol.</b> Bu ekrandan ayrılma, bir şeye basmana gerek yok.</div>' : kayit) + sureKart(d) + "</section>";
    }
    var h = '<section class="kart sy-bas">' + (m === "lobi" ? '<div class="sy-rozet">Bekleme odası açık</div>' : "") + '<h2>Siyaset Yarışması</h2><div class="sy-odul">' + tl(y.havuz) + '</div><div class="kucuk">ödül havuzu' + (Number(y.devir) > 0 ? " · " + tl(y.devir) + " geçen haftadan devretti" : "") + "</div>"
      + '<div class="sy-geri" id="syGeri">' + kalanYaz(e.bas - an()) + '</div><div class="kucuk">' + (m === "lobi" ? "Saat " + k(saat(e.bas)) + "'te başlıyor" : k(tarih(y.bas))) + " · " + Number(y.katilan || 0) + " kişi kayıtlı</div>";
    if (m === "lobi") h += (b.katildim ? '<div class="sy-not iyi"><b>Kaydın tamam, odadasın.</b> Son 1 dakikada geri sayım başlar; sayım bitince sorular kendiliğinden önüne gelir.</div>' : kayit) + sureKart(d);
    else h += (b.katildim ? '<div class="sy-not iyi"><b>Kaydın tamam.</b> Bekleme odası ' + k(saat(e.bas - LOBI_MS)) + "'da açılır, " + k(saat(e.bas - GERI_MS)) + "'te geri sayım başlar. Sorular kendiliğinden gelir.</div>" : kayit) + sureKart(d);
    return h + "</section>" + kurallar(d) + sonYarisma(d.son, "Son yarışma") + yonetim(d.yonetim);
  }
  function soruHtml(e) {
    var q = S.soru[e.no], no = e.no, b = S.d.yarisma.ben || {}, izle = elendim(no - 1), sec = S.secim[no], doldu = an() >= ms(e.q.kapanis);
    var h = '<section class="kart"><div class="sy-ust"><span>Soru ' + no + " / 15</span><span>" + (q ? ZORLUK[q.zorluk] || "" : "") + "</span></div>" + adimlar(no);
    if (!q) return h + '<div class="yukleniyor">Soru geliyor…</div></section>';
    h += '<div class="sy-sl">Cevap için kalan süre (saniye)</div><div class="sy-sayac" id="sySayac"><b></b><div><i></i></div></div><p class="sy-soru">' + k(q.soru) + "</p>" + siklar(q.siklar, sec ? sec.i : null, null, izle || !!sec || doldu);
    var m = izle ? (b.katildim ? "Elendin, izliyorsun." : "İzliyorsun.") : sec ? (sec.tamam ? "Cevabın alındı. Sonuç süre bitince açıklanacak." : "Cevabın gönderiliyor…") : doldu ? "Süre doldu." : "";
    return h + '<p class="kucuk" role="status" style="text-align:center;min-height:20px;margin:4px 0 0">' + m + "</p></section>";
  }
  function sonucHtml(e) {
    var r = S.sonuc[e.no];
    var h = '<section class="kart"><div class="sy-ust"><span>Soru ' + e.no + ' / 15</span><span>Sonuç</span></div>' + adimlar(e.no, true);
    if (!r) return h + '<div class="yukleniyor">Cevaplar sayılıyor…</div></section>';
    h += '<p class="sy-soru">' + k(r.soru) + "</p>" + siklar(r.siklar, r.secimim, r.dogru, true, r.dagilim);
    if (r.katildim && r.devam) h += '<div class="sy-not iyi"><b>Doğru!</b> ' + (e.no === 15 ? "15 sorunun hepsini bildin, " + tl(r.pay) + " kazandın." : "Yarışmaya devam ediyorsun.") + "</div>";
    else if (r.bu_soruda) h += '<div class="sy-not kotu"><b>' + (r.secimim == null ? "Süresinde cevap vermedin, elendin." : "Yanlış cevap, elendin.") + "</b> Kalanları izlemeye devam edebilirsin.</div>";
    var ac = r.dagilim ? r.aciklama_asil : r.aciklama;   // eski telefonlar için sunucu yüzdeleri açıklamaya da yazar
    if (r.dagilim) h += '<p class="kucuk" style="text-align:center;margin:2px 0 8px">Yüzdeler: bu soruyu cevaplayan ' + Number(r.cevaplayan || 0) + " oyuncunun seçimleri</p>";
    if (ac) h += '<div class="sy-not">' + k(ac) + "</div>";
    return h + '<p class="sy-kalan"><b>' + Number(r.kalan) + "</b>" + (e.no === 15 ? "kişi 15 soruyu bildi" : "yarışmacı kaldı · bu soruda " + Number(r.elenen) + " kişi elendi") + "</p>"
      + (e.sonra && Number(r.kalan) > 0 ? '<p class="sy-sonra">Sonraki soru <b id="sySonra">' + Math.max(0, Math.ceil((e.sonra - an()) / 1000)) + "</b> saniye sonra</p>" : "") + "</section>";
  }
  function bittiHtml() { return '<section class="kart sy-bas"><h2>Yarışma bitti</h2><p>Sonuçlar hesaplanıyor. Ödüller bir dakika içinde cüzdanlara geçer.</p></section>'; }
  function yokHtml() {
    var d = S.d || {};
    return (d.son ? "" : '<section class="kart sy-bas"><h2>Siyaset Yarışması</h2><p>İlk yarışmanın tarihi yakında açıklanacak.</p></section>') + sonYarisma(d.son, "Son yarışma") + kurallar(d) + yonetim(d.yonetim);
  }

  function ciz(zorla) {
    var kap = el("syKap"); if (!kap || !S.d) return;
    var e = evre(), no = e.no, sec = S.secim[no];
    var kod = [e.ad, no, e.ad === "soru" && [!!S.soru[no], sec ? sec.i + "" + sec.tamam : "", an() >= ms(e.q.kapanis), elendim(no - 1)], e.ad === "sonuc" && !!S.sonuc[no], e.ad === "bekle" || e.ad === "yok" ? S.at : "", e.ad === "bekle" ? bekleMod(e) : ""].join("|");
    if (zorla || kod !== S.kod) {
      S.kod = kod;
      kap.innerHTML = e.ad === "bekle" ? bekleHtml(e) : e.ad === "soru" ? soruHtml(e) : e.ad === "sonuc" ? sonucHtml(e) : e.ad === "bitti" ? bittiHtml() : yokHtml();
    }
    return e;
  }
  function tik() {
    if (!el("syKap")) { clearInterval(S.timer); return; }
    var e = ciz(); if (!e) return; var t = an(), x;
    if (e.ad === "bekle") {
      if ((x = el("syGeri"))) x.textContent = x.getAttribute("data-sn") ? Math.max(0, Math.ceil((e.bas - t) / 1000)) : kalanYaz(e.bas - t);
      // Takvim başlamadan 10 dk önce yazılır: son dakikalarda seyrek ve dağınık yokla, başlama anı geçtiyse sıklaştır.
      var kalan = e.bas - t, takvimVar = (S.d.yarisma.takvim || []).length, ara = takvimVar ? (kalan < 30000 ? 1e9 : 60000) : kalan < 0 ? 5000 : kalan < 480000 ? 30000 : 120000;
      if (Date.now() - S.at > ara + S.yay * 10000) tazele();
    } else if (e.ad === "soru") {
      if (t >= ms(e.q.acilis) + S.yay * 1100) getir("soru", e.no);
      if ((x = el("sySayac"))) {
        var m = Math.max(0, ms(e.q.kapanis) - t), sure = (S.d.sure || [12, 12, 15])[(S.soru[e.no] || {}).zorluk - 1] || 12;
        x.className = "sy-sayac" + (m <= 4000 ? " az" : ""); x.firstChild.textContent = Math.min(sure, Math.ceil(m / 1000)); x.lastChild.firstChild.style.width = Math.min(100, m / (sure * 10)) + "%";
      }
    } else if (e.ad === "sonuc") { if (t >= ms(e.q.son) + 100 + S.yay * 900) getir("sonuc", e.no); if (e.sonra && (x = el("sySonra"))) x.textContent = Math.max(0, Math.ceil((e.sonra - t) / 1000)); }
    else if (e.ad === "bitti") { if (Date.now() - S.at > 12000 + S.yay * 8000) tazele(); }
    else if (Date.now() - S.at > 180000) tazele();
  }
  function tazele() { S.at = Date.now(); durumAl(true).then(function () { ciz(); }, function () {}); }

  async function ekran() {
    stil(); S.kod = ""; S.yay = Math.random();
    iskelet("Siyaset Yarışması", '<div id="syKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    clearInterval(S.timer); S.timer = D.canli = setInterval(tik, 200);
    if (S.d && Date.now() - S.at < 120000) ciz(true);   // ekran yarışma sırasında yeniden çizilirse soru kaybolmasın
    try { await durumAl(true); ciz(true); }
    catch (err) { var kap = el("syKap"); if (kap) kap.innerHTML = '<div class="bos">Yarışma yüklenemedi. İnternetini kontrol edip yeniden dene.</div><button class="btn" onclick="yenidenCiz()">Yeniden dene</button>'; }
  }
  window.siyasetYarismasiEkrani = ekran;
  window.siyasetYarismasiAc = function () { ekranAc(ekran); };
  document.addEventListener("visibilitychange", function () { if (!document.hidden && el("syKap")) tazele(); });

  window.yarismaKatil = async function () {
    var b = el("syKatil"); if (b) b.disabled = true;
    try { await API.rpc("yarisma_katil"); toast("Yarışmaya kaydoldun."); await durumAl(true); ciz(true); } catch (err) { if (b) b.disabled = false; hata(err); }
  };
  window.yarismaSec = async function (i) {
    var e = evre(); if (e.ad !== "soru" || !S.soru[e.no] || S.secim[e.no] || elendim(e.no - 1) || an() >= ms(e.q.kapanis)) return;
    var no = e.no, s = S.secim[no] = { i: i, tamam: false }; ciz();
    while (an() < ms(e.q.son)) {
      try { await API.rpc("yarisma_cevap", { p_no: no, p_secim: i }); s.tamam = true; ciz(); return; }
      catch (err) {
        if (/elendin|doldu|katılmadın|geçersiz/i.test(String(err && err.message))) { hata(err); return; }
        await new Promise(function (r) { setTimeout(r, 500); });   // geçici bağlantı hatası: süre bitene kadar aynı cevabı yeniden gönder
      }
    }
    toast("Cevabın sunucuya ulaşmadı. Bağlantını kontrol et.", true);
  };

  /* ---------- yönetim (yalnız oyunun sahibi; yetki sunucuda) ---------- */
  async function yonet(is, veri, ileti) { await API.rpc("yarisma_yonet", { p_islem: is, p_veri: veri || {} }); toast(ileti || "Tamam."); modalKapat(); await durumAl(true); ciz(true); }
  window.yarismaYonet = async function (is) {
    var m = { ac: ["Yarışmalar açılsın mı?", "Yarışma ekranı yalnız yeni sürümde var. Eski sürümdeki oyuncular katılamaz.", "Aç"], kapat: ["Yarışmalar kapatılsın mı?", "Planlanan yarışma iptal edilir, devreden para korunur.", "Kapat"], iptal: ["Bu yarışma iptal edilsin mi?", "Kayıtlı oyunculara bildirim gider, devreden para korunur.", "İptal et"] }[is];
    if (!(await onayla(m[0], m[1], m[2], is !== "ac"))) return;
    try { await yonet(is); } catch (err) { hata(err); }
  };
  window.yarismaTarih = function () {
    modal('<div class="sy-form"><h3>Yarışma tarihi</h3><p class="alt">Türkiye saatiyle yaz. Seçim sonuçlarının açıklandığı saatlere koyma.</p><div class="alan"><label for="syTar">Tarih ve saat</label><input id="syTar" type="datetime-local"></div><button class="btn" id="syTarK">Kaydet</button></div>');
    el("syTarK").onclick = async function () { var v = el("syTar").value; if (!v) return toast("Tarih seç.", true); try { await yonet("tarih", { bas: v + ":00+03:00" }, "Yarışma tarihi kaydedildi."); } catch (err) { hata(err); } };
  };
  window.yarismaSoruEkle = function () {
    var a = function (id, ad) { return '<div class="alan"><label for="' + id + '">' + ad + '</label><input id="' + id + '" maxlength="80" autocomplete="off"></div>'; };
    modal('<div class="sy-form"><h3>Soru ekle</h3><p class="alt">Şıkların sırası her oyuncuda karışır. Cevabı kesin ve tartışmasız sorular yaz.</p><div class="alan"><label for="sySo">Soru</label><textarea id="sySo" rows="3" maxlength="220"></textarea></div>'
      + a("syS0", "Doğru cevap") + a("syS1", "Yanlış şık 1") + a("syS2", "Yanlış şık 2") + a("syS3", "Yanlış şık 3")
      + '<div class="alan"><label for="syZo">Zorluk</label><select id="syZo"><option value="1">Kolay</option><option value="2">Orta</option><option value="3">Zor</option></select></div><div class="alan"><label for="syAc">Açıklama (isteğe bağlı)</label><textarea id="syAc" rows="2" maxlength="300"></textarea></div><button class="btn" id="sySoK">Kaydet</button></div>');
    el("sySoK").onclick = async function () {
      var b = el("sySoK"); b.disabled = true;
      try { await yonet("soru_ekle", { soru: el("sySo").value, siklar: [0, 1, 2, 3].map(function (i) { return el("syS" + i).value; }), zorluk: Number(el("syZo").value), aciklama: el("syAc").value }, "Soru eklendi."); } catch (err) { b.disabled = false; hata(err); }
    };
  };

  /* ---------- Gündem kartı ---------- */
  function girisIc() {
    var d = S.d; if (!d || (!d.acik && !d.yonetim)) return "";
    var y = d.yarisma, e = evre(), alt, canli = e.ad === "soru" || e.ad === "sonuc";
    if (canli) alt = (y.ben || {}).katildim ? "Yarışma başladı, hemen gir" : "Şu an canlı · izle";
    else if (e.ad === "bekle") alt = tarih(y.bas) + " · " + tl(y.havuz) + " ödül" + ((y.ben || {}).katildim ? " · kayıtlısın" : " · ücretsiz katıl");
    else if (e.ad === "bitti") alt = "Sonuçlar hesaplanıyor"; else alt = d.acik ? "Son yarışmanın sonuçları" : "Henüz kapalı · yalnız sen görüyorsun";
    return '<button type="button" class="sy-giris' + (canli ? " canli" : "") + '" onclick="siyasetYarismasiAc()"><span><b>Siyaset Yarışması</b><small>' + k(alt) + "</small></span><i>›</i></button>";
  }
  var eski = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ""; try { once = typeof eski === "function" ? eski.apply(this, arguments) || "" : ""; } catch (_) {}
    try {
      stil();
      durumAl(false).then(function () { var x = el("syGirisYer"); if (x) { var h = girisIc(); if (x.innerHTML !== h) x.innerHTML = h; } }, function () {});
      return once + '<div id="syGirisYer">' + girisIc() + "</div>";   // yerini gundem_yayin_makam.js (soGundemDomSirala) belirler
    } catch (_) { return once; }
  };
})();
