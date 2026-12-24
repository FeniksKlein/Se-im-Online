/* 09.12.2026 · VALİ YETKİLERİ: toplantı yasağı, etkinlik bildirimi, il yatırım programı, festival, teşvik ili.
   Arka uç: sql/zz_20261209_vali_yetkileri.sql (vali_yetki_durum, vali_yetki). Valilik ekranına üç sekme ekler (valilik.js çağırır):
   "Yetkiler" (vali), "Yasaklar" (İçişleri Bakanı / Cumhurbaşkanı), "İlim" (herkes). Sınıf öneki vyt-. Yetki sunucuda denetlenir. */
(function () {
  "use strict";
  if (window.SO_VYT_V1) return;
  window.SO_VYT_V1 = true;

  var Y = null;
  var SEKTOR = [["ajans", "Cast ajansı"], ["yapim", "Film yapım şirketi"], ["sinema", "Sinema"], ["platform", "Yayın platformu"], ["menajer", "Menajerlik şirketi"], ["muzik_yapim", "Müzik yapım şirketi"], ["muzik_platform", "Müzik platformu"]];
  var DURUM = { bitti: "Süresi doldu", kaldirildi: "Bakanlık kaldırdı", iptal: "Mahkeme iptal etti" };
  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function zaman(x) { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); }
  function mly(x) { return (Number(x) || 0).toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + " milyar ₺"; }
  function sy(x) { return (Number(x) || 0).toLocaleString("tr-TR", { maximumFractionDigits: 1 }); }
  function el(id) { return document.getElementById(id); }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function sonra(x) { return x && new Date(x) > new Date(Y.simdi); }
  function kart(b, ic) { return '<section class="vlx-kart"><h2>' + b + "</h2>" + ic + "</section>"; }
  function satir(ic, sag) { return '<div class="vl-satir"><div class="vlx-s-g">' + ic + "</div>" + (sag || "") + "</div>"; }
  function not(m) { return '<div class="vyt-not">' + m + "</div>"; }
  function sec(id, l, s) { return '<select id="' + id + '">' + l.map(function (x) { return '<option value="' + k(x[0]) + '"' + (String(x[0]) === String(s) ? " selected" : "") + ">" + k(x[1]) + "</option>"; }).join("") + "</select>"; }
  function stil() {
    if (el("vytStil")) return;
    var s = document.createElement("style"); s.id = "vytStil";
    s.textContent = ".vyt-not{font-size:14.5px;line-height:1.5;padding:11px 12px;border-radius:12px;background:rgba(255,255,255,.06);margin:8px 0;overflow-wrap:anywhere}.vyt-not.u{background:rgba(232,84,84,.16)}"
      + ".vyt-cubuk{height:10px;border-radius:5px;background:rgba(255,255,255,.12);overflow:hidden;margin:8px 0}.vyt-cubuk i{display:block;height:100%;background:#4C7BD9;border-radius:5px}"
      + ".vyt-p{font-size:14.5px;line-height:1.5;margin:4px 0 8px;overflow-wrap:anywhere}"
      + ".vyt-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.vyt-form input,.vyt-form select,.vyt-form textarea{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px;color-scheme:dark}.vyt-form textarea{min-height:120px;line-height:1.5}.vyt-form .btn{margin-top:12px}";
    document.head.appendChild(s);
  }
  function yap(islem, veri, mesaj) {
    return API.rpc("vali_yetki", { p_islem: islem, p_veri: veri || {} }).then(function () { toast(mesaj); if (typeof modalKapat === "function") modalKapat(); if (typeof yenidenCiz === "function") yenidenCiz(); }, hata);
  }
  function form(baslik, aciklama, ic, buton, fn) {
    stil();
    modal('<div class="vyt-form"><h3>' + k(baslik) + '</h3><p class="alt">' + aciklama + "</p>" + ic + '<button class="btn" id="vytTamam">' + k(buton) + '</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("vytTamam").onclick = fn;
  }

  /* ---------- vali: Yetkiler sekmesi ---------- */
  function yasakBolum(y) {
    var p = y.p || {}, h;
    if (y.yasak) h = not("<b>Toplantı ve gösteri yasağı yürürlükte.</b> Bitiş: " + zaman(y.yasak.bit) + "<br>" + k(y.yasak.gerekce) + (y.yasak.dava ? "<br>Adliye'de itiraz edildi (dosya #" + y.yasak.dava + ")." : "")) + '<button class="btn ikinci" onclick="vytYasakKaldir(' + y.yasak.id + ',0)">Yasağı kaldır</button>';
    else h = '<p class="vyt-p">İlde miting, protesto ve gösteri yürüyüşlerini ' + p.yasak_min_saat + "–" + p.yasak_max_saat + " saat yasaklayabilirsin. Yasak herkese uygulanır, haber olur ve ilde memnuniyeti düşürür. İçişleri Bakanı kaldırabilir; mahkeme hukuka aykırı bulursa karnenden " + p.karne_ceza + " puan düşer. Önceden duyurulmuş etkinlikler etkilenmez.</p>"
      + (y.secim_engel ? not("Seçime " + p.secim_gun + " gün kala ve oylama sürerken yasak konamaz.") : y.yasak_hak > 0 ? '<button class="btn" onclick="vytYasakKoy()">Toplantı yasağı ilan et</button><p class="kucuk">Son 30 günde kalan hakkın: ' + y.yasak_hak + "</p>" : not("Bu ilde son 30 günün yasak hakkı doldu."));
    return kart("Kamu düzeni", h);
  }
  function etkinlikBolum(y) {
    var l = y.etkinlikler || [], p = y.p || {};
    return kart("Etkinlik bildirimleri <span class=\"kucuk\">" + l.length + "</span>", '<p class="vyt-p">İlindeki her miting ve konser sana bildirilir. Etkinliğe ' + p.kaydir_once_saat + " saatten fazla varsa saatini bir kez, en çok " + (p.kaydir_dk / 60) + " saat kaydırabilirsin; reddedemezsin.</p>"
      + (l.map(function (b) {
        return satir("<b>" + k(b.baslik) + '</b><span class="kucuk">' + (b.tur === "konser" ? "Konser" : "Miting") + " · " + k(b.kim || "") + " · " + zaman(b.zaman) + (b.kaydirildi ? " · saati değiştirildi" : "") + "</span>",
          b.kaydirilabilir ? '<button class="btn ikinci" onclick="vytKaydir(' + b.id + ')">Saatini değiştir</button>' : "");
      }).join("") || '<div class="bos" style="padding:10px 0">Yaklaşan etkinlik yok.</div>'));
  }
  function projeBolum(y) {
    var q = y.proje, h = '<p class="vyt-p">Valilik ödeneğinde <b>' + mly(y.kasa) + "</b> var. Projeler hakedişlerle ilerler; son hakediş ödenince ilin memnuniyeti ve gelişimi kalıcı artar.</p>";
    if (q) {
      h += "<b>" + k(q.ad) + '</b><div class="vyt-cubuk"><i style="width:' + Math.round(q.odenen * 100 / q.taksit) + '%"></i></div><p class="vyt-p">' + q.odenen + " / " + q.taksit + " hakediş ödendi · her biri " + mly(q.tutar) + " · bitince memnuniyet +" + sy(q.mem) + ", gelişim +" + sy(q.gel) + "</p>"
        + (q.durum === "durdu" ? '<div class="vyt-not u">Hakediş gecikti, çalışma durdu. Ödeyince devam eder.</div>' : "")
        + (sonra(q.sonraki) ? not("Sonraki hakediş " + zaman(q.sonraki) + " tarihinden sonra ödenebilir." + (q.durum !== "durdu" ? " " + zaman(q.son) + " tarihine kadar ödenmezse proje durur." : ""))
          : '<button class="btn" onclick="vytProjeOde(' + q.id + ",'" + mly(q.tutar) + "')\">Hakediş öde (" + mly(q.tutar) + ")</button>");
    } else h += (y.projeler || []).map(function (x) {
      return satir("<b>" + k(x.ad) + '</b><span class="kucuk">' + x.taksit + " hakediş × " + mly(x.tutar) + " = " + mly(x.taksit * x.tutar) + " · memnuniyet +" + sy(x.mem) + ", gelişim +" + sy(x.gel) + "</span>",
        '<button class="btn ikinci" onclick="vytProjeBaslat(\'' + x.tur + "','" + k(x.ad) + "','" + mly(x.tutar) + "')\">Başlat</button>");
    }).join("");
    return kart("İl yatırım programı", h);
  }
  function festivalBolum(y) {
    var p = y.p || {}, f = y.festival, h = '<p class="vyt-p">Festival duyurudan 24 saat sonra başlar, ' + p.festival_gun + " gün sürer. Festival boyunca ildeki sinema ve konser seyircisi %" + Math.round((p.festival_kat - 1) * 100) + " artar; ilan edince memnuniyet +" + sy(p.festival_mem) + ". Bedeli " + mly(p.festival_bedel) + " (valilik ödeneğinden).</p>";
    if (f) h += not("<b>" + k(f.ad) + "</b><br>" + zaman(f.bas) + " – " + zaman(f.bit));
    else if (sonra(y.festival_izin)) h += not("Yeni festival " + zaman(y.festival_izin) + " tarihinden sonra düzenlenebilir.");
    else h += '<button class="btn" onclick="vytFestival()">Festival düzenle</button>';
    return kart("İl festivali", h);
  }
  function tesvikBolum(y) {
    var p = y.p || {}, s = y.tesvik, h = '<p class="vyt-p">Bir işletme türü seç: duyurudan 24 saat sonra başlayarak ' + p.tesvik_gun + " gün boyunca ilinde o türden kurulan her işletmenin kuruluş bedeli %" + Math.round(p.tesvik_oran * 100) + " düşük olur. " + p.tesvik_ara + " günde bir ilan edilebilir.</p>"
      + (y.sektor_acik ? "" : not("Sinema ve müzik sektörleri henüz açılmadı; teşvik sektörler açıldığında işe yarar."));
    if (s) h += not("<b>Teşvik: " + k(s.ad) + "</b><br>" + zaman(s.bas) + " – " + zaman(s.bit));
    else if (sonra(y.tesvik_izin)) h += not("Yeni teşvik " + zaman(y.tesvik_izin) + " tarihinden sonra ilan edilebilir.");
    else h += '<button class="btn" onclick="vytTesvik()">Teşvik ili ilan et</button>';
    return kart("Teşvik ili", h);
  }
  /* ---------- 25.12.2026: halk bildirimi, okul tatili, belediye ihaleleri ---------- */
  function halkBolum(y) {
    var q = y.halk, h = '<p class="vyt-p">Halktan yol, su, okul gibi konularda haber gelir. Çözdükçe ilinde memnuniyet artar; 48 saat yanıtsız kalan bildirim memnuniyeti biraz düşürür.</p>';
    if (!q) return kart("Halktan haber", h + not("Şu an bekleyen bildirim yok. Yenisi gelince sana bildirim düşer."));
    h += "<b>" + k(q.baslik) + '</b><p class="vyt-p">' + k(q.metin) + '</p><p class="kucuk">Son yanıt: ' + zaman(q.son) + " · Ödenekte " + mly(y.kasa) + " var</p>";
    return kart("Halktan haber <span class=\"kucuk\">1</span>", h + (q.secenekler || []).map(function (s, i) {
      return satir("<b>" + k(s.ad) + '</b><span class="kucuk">' + (Number(s.maliyet) > 0 ? milyon(s.maliyet) : "Ücretsiz") + " · memnuniyet +" + ondalik(s.mem) + (Number(s.gel) > 0 ? ", gelişim +" + ondalik(s.gel) : "") + "</span>",
        '<button class="btn ikinci" onclick="vytHalkCoz(' + i + ')">Seç</button>');
    }).join(""));
  }
  function ondalik(x) { return (Number(x) || 0).toLocaleString("tr-TR", { maximumFractionDigits: 2 }); }
  function milyon(x) { return Math.round((Number(x) || 0) * 1000).toLocaleString("tr-TR") + " milyon ₺"; }
  function gunAd(g) { return new Date(g + "T12:00:00+03:00").toLocaleDateString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", weekday: "long" }); }
  function tatilNot(q) { return not("<b>Okullar tatil: " + gunAd(q.gun) + "</b><br>" + k(q.neden) + ". " + k(q.gerekce)); }
  function tatilBolum(y) {
    var bugun = new Date(y.simdi).toLocaleDateString("sv-SE", { timeZone: "Europe/Istanbul" });
    var h = '<p class="vyt-p">Kar, sel gibi durumlarda okulları yarın için bir gün tatil edebilirsin. Haftada bir hakkın var. İlinde gerçekten afet ya da kriz varsa halk memnun olur; yoksa dersler aksar ve gelişim biraz düşer.</p>';
    if (y.tatil) h += tatilNot(y.tatil);
    else if (y.tatil_izin && y.tatil_izin > bugun) h += not("Yeni okul tatili " + gunAd(y.tatil_izin) + " gününden itibaren ilan edilebilir.");
    else h += (y.tatil_dayanak ? not("İlinde yaşanan olay: <b>" + k(y.tatil_dayanak) + "</b>. Tatil kararı haklı sayılır.") : "") + '<button class="btn" onclick="vytTatil()">Yarın okulları tatil et</button>';
    return kart("Okul tatili", h);
  }
  var IH_DURUM = { tamamlandi: "Tamamlandı", teklif_yok: "Teklif gelmedi", iptal: "İptal edildi", basarisiz: "Teslim edilmedi" };
  var IH_RAPOR = { uygun: "Usule uygun", eksik: "Eksik bulundu", supheli: "İncelenmesi istendi" };
  function ihaleBolum(y) {
    return kart("Belediye ihaleleri", '<p class="vyt-p">İlindeki belediyenin son 30 günde açtığı hizmet ihaleleri. İhaleye karışamazsın; bitince rapor yazabilirsin. Rapor haber olur ve belediye başkanına gider.</p>'
      + ((y.ihaleler || []).map(function (i) {
        return satir("<b>" + k(i.baslik) + '</b><span class="kucuk">Bütçe ' + Number(i.butce).toLocaleString("tr-TR") + " ₺ · " + i.teklif + " teklif · " + (i.acik ? "teklif süresi " + zaman(i.teklif_bit) + " tarihinde bitiyor" : (IH_DURUM[i.durum] || "Sürüyor")) + "</span>"
          + (i.kazanan ? '<span class="kucuk">Kazanan: ' + k(i.kazanan) + (i.sahip ? " (" + k(i.sahip) + ")" : "") + " · " + Number(i.tutar).toLocaleString("tr-TR") + " ₺" + (i.en_dusuk != null ? " · en düşük teklif " + Number(i.en_dusuk).toLocaleString("tr-TR") + " ₺" : "") + "</span>" : "")
          + (i.baskan_ortak ? '<span class="kucuk"><b>Dikkat: ihaleyi açan başkan bu şirketin ortağı.</b></span>' : "")
          + (i.rapor ? '<span class="kucuk">Raporun: <b>' + (IH_RAPOR[i.rapor.sonuc] || "") + "</b> · " + k(i.rapor.metin) + "</span>" : ""),
          !i.acik && !i.rapor ? '<button class="btn ikinci" onclick="vytIhaleRapor(' + i.id + ')">Rapor yaz</button>' : "");
      }).join("") || '<div class="bos" style="padding:10px 0">Son 30 günde ihale açılmadı.</div>'));
  }
  function yetkiHtml(y) { Y = y; stil(); return (y.ihaleler ? halkBolum(y) + tatilBolum(y) : "") + yasakBolum(y) + etkinlikBolum(y) + projeBolum(y) + festivalBolum(y) + tesvikBolum(y) + (y.ihaleler ? ihaleBolum(y) : ""); }

  /* ---------- herkes: İlim sekmesi ---------- */
  function ilHtml(y) {
    Y = y; stil();
    var h = '<p class="vyt-p">' + (y.il_valisi ? "Vali: <b>" + k(y.il_valisi) + "</b>" : "Bu ilde görevde vali yok.") + "</p>";
    if (y.yasak) h += '<div class="vyt-not u"><b>Toplantı ve gösteri yasağı</b> · ' + zaman(y.yasak.bit) + " tarihine kadar<br>" + k(y.yasak.gerekce) + (y.yasak.dava ? "<br>Adliye'de itiraz edildi (dosya #" + y.yasak.dava + ")." : "") + "</div>"
      + (y.yasak.itiraz ? '<button class="btn ikinci" onclick="vytItiraz(' + y.yasak.id + ')">Adliye\'de itiraz et</button>' : "");
    else h += not("İlde yürürlükte toplantı yasağı yok.");
    if (y.tatil) h += tatilNot(y.tatil);
    if (y.festival) h += not("<b>Festival: " + k(y.festival.ad) + "</b><br>" + zaman(y.festival.bas) + " – " + zaman(y.festival.bit) + "<br>Festival boyunca ildeki sinema ve konserlere ilgi artar.");
    if (y.tesvik) h += not("<b>Teşvik ili: " + k(y.tesvik.ad) + "</b><br>" + zaman(y.tesvik.bas) + " – " + zaman(y.tesvik.bit) + "<br>Bu ilde kuruluş bedeli %" + Math.round(y.tesvik.oran * 100) + " indirimli.");
    if (y.proje) h += "<b>Süren yatırım: " + k(y.proje.ad) + '</b><div class="vyt-cubuk"><i style="width:' + Math.round(y.proje.odenen * 100 / y.proje.taksit) + '%"></i></div><p class="vyt-p">' + y.proje.odenen + " / " + y.proje.taksit + " hakediş" + (y.proje.durum === "durdu" ? " · durdu" : "") + "</p>";
    h += (y.biten || []).map(function (q) { return satir("<b>" + k(q.ad) + '</b><span class="kucuk">tamamlandı · ' + zaman(q.bitis) + "</span>"); }).join("");
    h += (y.yasak_gecmis || []).map(function (g) { return satir("<b>Toplantı yasağı</b> · " + (DURUM[g.durum] || g.durum) + '<span class="kucuk">' + zaman(g.bas) + " – " + zaman(g.bit) + (g.hukuka_aykiri ? " · hukuka aykırı bulundu" : "") + "</span>"); }).join("");
    h += (y.halk_son || []).map(function (q) { return satir("<b>" + k(q.baslik) + '</b><span class="kucuk">' + (q.durum === "cozuldu" ? "Valilik kararı: " + k(q.karar || "") : "Yanıtsız kaldı") + " · " + zaman(q.zaman) + "</span>"); }).join("");
    return kart(k(y.il_ad) + " · valilik kararları", h);
  }
  /* ---------- Bakan / CB: Yasaklar sekmesi ---------- */
  function yasaklarHtml(y) {
    Y = y; stil();
    return kart("Yürürlükteki toplantı yasakları <span class=\"kucuk\">" + (y.yasaklar || []).length + "</span>", '<p class="vyt-p">Valilerin ilan ettiği yasakları gerekçe yazarak kaldırabilirsin.</p>' + ((y.yasaklar || []).map(function (g) {
      return satir("<b>" + k(g.il) + "</b> · " + k(g.vali) + '<span class="kucuk">' + zaman(g.bit) + " tarihine kadar · " + k(g.gerekce) + (g.dava ? " · Adliye dosyası #" + g.dava : "") + "</span>", '<button class="btn ikinci" onclick="vytYasakKaldir(' + g.id + ',1)">Kaldır</button>');
    }).join("") || '<div class="bos" style="padding:10px 0">Yürürlükte yasak yok.</div>'));
  }
  window.SO_VYT = { yetkiHtml: yetkiHtml, ilHtml: ilHtml, yasaklarHtml: yasaklarHtml };

  /* ---------- işlemler ---------- */
  window.vytHalkCoz = function (i) {
    var q = Y.halk, s = q && (q.secenekler || [])[i]; if (!s) return;
    onayla(k(s.ad), Number(s.maliyet) > 0 ? milyon(s.maliyet) + " valilik ödeneğinden ödenir." : "Bu karar ödenek harcamaz.", "Kararı ver").then(function (e) { if (e) yap("halk_coz", { bildirim: q.id, secim: s.kod }, "Karar verildi."); });
  };
  window.vytTatil = function () {
    var ay = Number(new Date(new Date(Y.simdi).getTime() + 864e5).toLocaleDateString("sv-SE", { timeZone: "Europe/Istanbul" }).slice(5, 7)), l = [];
    if (ay >= 11 || ay <= 3) l.push(["kar", "Yoğun kar yağışı"], ["don", "Buzlanma ve don"]);
    if (ay >= 5 && ay <= 9) l.push(["sicak", "Aşırı sıcak"]);
    l.push(["sel", "Sel ve şiddetli yağış"], ["firtina", "Fırtına"], ["deprem", "Deprem sonrası güvenlik"], ["salgin", "Salgın hastalık"]);
    form("Okulları tatil et", "Yarın bir gün için geçerlidir ve haber olur. Karar geri alınmaz.", '<label for="vytN">Neden</label>' + sec("vytN", l) + '<label for="vytG">Açıklama (en az 20 karakter, herkes görür)</label><textarea id="vytG" maxlength="400"></textarea>', "Tatil ilan et",
      function () { var g = el("vytG").value.trim(); if (g.length < 20) return toast("Açıklama en az 20 karakter olmalı.", true); yap("okul_tatil", { neden: el("vytN").value, gerekce: g }, "Okullar yarın tatil."); });
  };
  window.vytIhaleRapor = function (id) {
    form("İhale raporu", "Her ihale için bir rapor yazılır; sonradan değişmez. Ceza değildir. “İncelenmesi istendi” seçersen İçişleri Bakanı da haber alır.", '<label for="vytS">Sonuç</label>' + sec("vytS", [["uygun", "Usule uygun"], ["eksik", "Eksik bulundu"], ["supheli", "İncelenmesini istiyorum"]]) + '<label for="vytG">Rapor (en az 40 karakter, herkes görür)</label><textarea id="vytG" maxlength="800"></textarea>', "Raporu yayımla",
      function () { var g = el("vytG").value.trim(); if (g.length < 40) return toast("Rapor en az 40 karakter olmalı.", true); yap("ihale_rapor", { ihale: id, sonuc: el("vytS").value, metin: g }, "Rapor yayımlandı."); });
  };
  window.vytYasakKoy = function () {
    var p = Y.p;
    form("Toplantı ve gösteri yasağı", "Yasak hemen başlar ve bütün partilere, derneklere, sendikalara uygulanır. Her 24 saat için ilde memnuniyet " + sy(p.yasak_mem) + " düşer.",
      '<label for="vytSaat">Süre</label>' + sec("vytSaat", [[24, "24 saat"], [48, "48 saat"], [72, "72 saat"]]) + '<label for="vytG">Gerekçe (en az 40 karakter, herkes görür)</label><textarea id="vytG" maxlength="600"></textarea>', "Yasağı ilan et",
      function () { var g = el("vytG").value.trim(); if (g.length < 40) return toast("Gerekçe en az 40 karakter olmalı.", true); yap("yasak_koy", { saat: Number(el("vytSaat").value), gerekce: g }, "Yasak ilan edildi."); });
  };
  window.vytYasakKaldir = function (id, bakan) {
    if (!bakan) return onayla("Yasağı kaldır", "Toplantı ve gösteri yasağı hemen sona erer.", "Kaldır").then(function (e) { if (e) yap("yasak_kaldir", { yasak: id }, "Yasak kaldırıldı."); });
    form("Yasağı kaldır", "Valiye ve kamuoyuna duyurulur.", '<label for="vytG">Gerekçe (en az 15 karakter)</label><textarea id="vytG" maxlength="300"></textarea>', "Yasağı kaldır",
      function () { var g = el("vytG").value.trim(); if (g.length < 15) return toast("Gerekçe en az 15 karakter olmalı.", true); yap("yasak_kaldir", { yasak: id, neden: g }, "Yasak kaldırıldı."); });
  };
  window.vytItiraz = function (id) {
    form("Yasağa itiraz", "Adliye'de valiye karşı dava açılır (dava harcı cüzdanından ödenir). Mahkeme seni haklı bulursa yasak iptal olur ve valinin karnesine işlenir.",
      '<label for="vytG">İtiraz gerekçen (en az 40 karakter)</label><textarea id="vytG" maxlength="2000"></textarea>', "Dava aç",
      function () { var g = el("vytG").value.trim(); if (g.length < 40) return toast("Gerekçe en az 40 karakter olmalı.", true); yap("yasak_itiraz", { yasak: id, iddia: g }, "İtiraz Adliye'ye gönderildi."); });
  };
  window.vytKaydir = function (id) {
    var l = [], a = Y.p.kaydir_dk;
    for (var d = -a; d <= a; d += 30) if (d) l.push([d, (Math.abs(d) / 60).toLocaleString("tr-TR") + " saat " + (d < 0 ? "erken" : "geç")]);
    form("Etkinlik saatini değiştir", "Bir etkinliğin saati yalnız bir kez değiştirilebilir. Düzenleyene gerekçenle birlikte bildirilir.",
      '<label for="vytD">Yeni saat</label>' + sec("vytD", l, 60) + '<label for="vytG">Gerekçe (en az 20 karakter)</label><textarea id="vytG" maxlength="300"></textarea>', "Saati değiştir",
      function () { var g = el("vytG").value.trim(); if (g.length < 20) return toast("Gerekçe en az 20 karakter olmalı.", true); yap("etkinlik_kaydir", { bildirim: id, dakika: Number(el("vytD").value), neden: g }, "Etkinliğin saati değiştirildi."); });
  };
  window.vytProjeBaslat = function (tur, ad, tutar) { onayla(ad, "İlk hakediş (" + tutar + ") valilik ödeneğinden hemen ödenir. Aynı anda tek proje yürütülür; hakediş 10 gün gecikirse proje durur.", "Projeyi başlat").then(function (e) { if (e) yap("proje_baslat", { tur: tur }, "Proje başladı."); }); };
  window.vytProjeOde = function (id, tutar) { onayla("Hakediş öde", tutar + " valilik ödeneğinden ödenir.", "Öde").then(function (e) { if (e) yap("proje_ode", { proje: id }, "Hakediş ödendi."); }); };
  window.vytFestival = function () {
    form("İl festivali", "Yarın başlar. Bedeli " + mly(Y.p.festival_bedel) + " valilik ödeneğinden ödenir.", '<label for="vytAd">Festivalin adı</label><input id="vytAd" maxlength="50" autocomplete="off">', "Festivali duyur",
      function () { var a = el("vytAd").value.trim(); if (a.length < 4) return toast("Ad en az 4 karakter olmalı.", true); yap("festival", { ad: a }, "Festival duyuruldu."); });
  };
  window.vytTesvik = function () {
    form("Teşvik ili", "Yarın başlar ve " + Y.p.tesvik_gun + " gün sürer. Herkese duyurulur; ilan ettikten sonra " + Y.p.tesvik_ara + " gün yenisi ilan edilemez.", '<label for="vytT">İşletme türü</label>' + sec("vytT", SEKTOR), "Teşviki ilan et",
      function () { yap("tesvik", { tur: el("vytT").value }, "Teşvik ilan edildi."); });
  };
})();
