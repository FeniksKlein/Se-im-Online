/* 17.12.2026 · GENEL ANKET (Ercan): yönetimin açtığı, herkesin 1 kez oy kullandığı anket.
   Gündem'in EN ÜSTÜNDE dikkat çekici kart (#gaKartYer; sırasını gundem_yayin_makam.js soGundemDomSirala belirler) +
   oyun açılınca, anket açıksa ve oyuncu henüz oy vermediyse anket penceresi kendiliğinden açılır (her anket için oturumda bir kez).
   Arka uç: sql/zz_20261217_genel_anket.sql (genel_anket_durum, genel_anket_oyla). Sunucu yoksa hiçbir şey görünmez. */
/* 22.12.2026: sınıflar gna-, stil kimliği genelAnketStil. gorev_anket.js "ga-" ve "gorevAnketStil" kullanır; ortak ad biri açılınca diğerini tasarımsız bırakıyordu. */
(function () {
  "use strict";
  if (window.SO_GENEL_ANKET_V1) return;
  window.SO_GENEL_ANKET_V1 = true;

  var S = { d: null, at: 0, istek: null, fark: 0, gonder: false, yok: false };
  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function el(id) { return document.getElementById(id); }
  function ms(x) { return new Date(x).getTime(); }
  function an() { return Date.now() + S.fark; }
  function saat(x) { return new Date(x).toLocaleTimeString("tr-TR", { timeZone: "Europe/Istanbul", hour: "2-digit", minute: "2-digit" }); }
  function kalan(m) {
    var s = Math.max(0, Math.floor(m / 1000)), sa = Math.floor(s / 3600), dk = Math.floor(s % 3600 / 60), sn = s % 60;
    return sa ? sa + " sa " + dk + " dk" : dk ? dk + " dk " + (sn < 10 ? "0" : "") + sn + " sn" : sn + " sn";
  }
  function yuzde(n, t) { return t > 0 ? Math.round(n * 1000 / t) / 10 : 0; }
  function hata(err) { var m = String(err && err.message || err); if (typeof toast === "function") toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function ls(a, v) { try { if (v === undefined) return sessionStorage.getItem(a); sessionStorage.setItem(a, v); } catch (_) { return null; } }

  var SANDIK = '<svg viewBox="0 0 64 64" aria-hidden="true"><defs><linearGradient id="gaG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe7a3"/><stop offset="1" stop-color="#f1b93b"/></linearGradient></defs>'
    + '<rect x="22" y="4" width="20" height="24" rx="2" fill="#fff" transform="rotate(-8 32 16)"/><path d="M27 12h11M27 17h8" stroke="#c0392b" stroke-width="2.4" stroke-linecap="round" transform="rotate(-8 32 16)"/>'
    + '<path d="M28.5 21.5l3 3 6-7" fill="none" stroke="#1e9e5a" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" transform="rotate(-8 32 16)"/>'
    + '<rect x="8" y="26" width="48" height="32" rx="6" fill="url(#gaG)"/><rect x="20" y="25" width="24" height="5" rx="2.5" fill="#3a2410"/><rect x="8" y="38" width="48" height="5" fill="#d9a12a" opacity=".7"/></svg>';

  function stil() {
    if (el("genelAnketStil")) return;
    var s = document.createElement("style"); s.id = "genelAnketStil";
    s.textContent =
      "#gaKartYer:empty{display:none}"
      + ".gna-kart{position:relative;overflow:hidden;border-radius:20px;margin:4px 0 14px;padding:18px 16px 16px;color:#fff;background:radial-gradient(120% 90% at 100% 0%,rgba(255,196,64,.28),transparent 55%),linear-gradient(140deg,#7a0f1c 0%,#4a0d2e 45%,#151b46 100%);border:2px solid rgba(255,206,92,.75);box-shadow:0 10px 30px rgba(180,20,40,.35),0 0 0 4px rgba(255,206,92,.12)}"
      + ".gna-kart.canli{animation:gnaNabiz 2.4s ease-in-out infinite}"
      + "@keyframes gnaNabiz{0%,100%{box-shadow:0 10px 30px rgba(180,20,40,.35),0 0 0 4px rgba(255,206,92,.12)}50%{box-shadow:0 10px 34px rgba(220,40,60,.55),0 0 0 8px rgba(255,206,92,.22)}}"
      + ".gna-ust{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:10px}"
      + ".gna-rozet{display:inline-flex;align-items:center;gap:6px;padding:5px 11px;border-radius:999px;background:#e8283c;color:#fff;font-size:12.5px;font-weight:850;letter-spacing:.06em}"
      + ".gna-rozet i{width:8px;height:8px;border-radius:50%;background:#fff;animation:gnaYan 1.1s infinite}@keyframes gnaYan{50%{opacity:.25}}"
      + ".gna-rozet.sonuc{background:#1e9e5a}.gna-rozet.yakin{background:#d88a12}"
      + ".gna-sure{font-size:13.5px;font-weight:700;color:#ffe3a1;font-variant-numeric:tabular-nums}"
      + ".gna-govde{display:flex;gap:12px;align-items:flex-start}.gna-govde svg{flex:none;width:64px;height:64px;filter:drop-shadow(0 4px 10px rgba(0,0,0,.35))}"
      + ".gna-baslik{font-size:13px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;color:#ffd36b;margin:0 0 4px}"
      + ".gna-soru{font-size:22px;line-height:1.22;font-weight:850;margin:0;overflow-wrap:anywhere;font-family:Georgia,'Times New Roman',serif}"
      + ".gna-acik{font-size:14px;line-height:1.5;opacity:.9;margin:10px 0 0;overflow-wrap:anywhere}"
      + ".gna-siklar{display:flex;flex-direction:column;gap:10px;margin-top:14px}"
      + ".gna-sik{display:flex;align-items:center;justify-content:center;gap:10px;width:100%;box-sizing:border-box;min-height:54px;padding:12px 14px;border-radius:14px;border:2px solid rgba(255,255,255,.85);background:rgba(255,255,255,.1);color:#fff;font:inherit;font-size:18px;font-weight:850;cursor:pointer}"
      + ".gna-sik:active{transform:scale(.98)}.gna-sik.s0{background:linear-gradient(135deg,#1e9e5a,#14784a);border-color:#7ff0b8}.gna-sik.s1{background:linear-gradient(135deg,#c9283a,#94182a);border-color:#ff9aa6}"
      + ".gna-sik[disabled]{opacity:.6}"
      + ".gna-not{font-size:13.5px;line-height:1.45;opacity:.85;margin-top:10px;text-align:center}"
      + ".gna-cubuk{margin-top:10px}.gna-cubuk .sat{display:flex;justify-content:space-between;gap:10px;font-size:15.5px;font-weight:750;margin-bottom:5px}"
      + ".gna-cubuk .bar{height:14px;border-radius:8px;background:rgba(255,255,255,.14);overflow:hidden}.gna-cubuk .bar u{display:block;height:100%;text-decoration:none;border-radius:8px;background:#ffd36b;transition:width .6s}"
      + ".gna-cubuk.s0 .bar u{background:#3fd08b}.gna-cubuk.s1 .bar u{background:#ff5d6e}.gna-cubuk .sec{color:#ffd36b;font-size:13px;margin-left:6px}"
      + ".gna-oyum{display:inline-block;margin-top:12px;padding:7px 12px;border-radius:10px;background:rgba(255,255,255,.12);font-size:14.5px;font-weight:750}"
      + ".gna-modal .gna-kart{margin:0}.gna-kapat{display:block;width:100%;margin-top:10px;min-height:46px;border-radius:12px;border:1px solid rgba(255,255,255,.25);background:transparent;color:inherit;font:inherit;font-size:15px;cursor:pointer}";
    document.head.appendChild(s);
  }

  function durumAl(zorla) {
    if (S.istek) return S.istek;
    if (!zorla && S.d && Date.now() - S.at < 45000) return Promise.resolve(S.d);
    if (typeof API === "undefined" || !API || !API.rpc) return Promise.resolve(null);
    var b = Date.now();
    S.istek = API.rpc("genel_anket_durum").then(function (v) {
      var son = Date.now(); if (v && v.simdi) S.fark = ms(v.simdi) - (b + son) / 2;
      S.d = v; S.at = son; S.istek = null; S.yok = false; return v;
    }, function (err) {
      S.istek = null; if (/genel_anket_durum|function|could not find|404/i.test(String(err && err.message || err))) S.yok = true; throw err;
    });
    return S.istek;
  }

  function evre(d) {
    if (!d || !d.var) return "yok";
    var t = an();
    if (t < ms(d.acilis)) return "yakinda";
    if (t < ms(d.kapanis)) return "acik";
    return "kapandi";
  }

  function kartHtml(modalda) {
    var d = S.d, e = evre(d); if (e === "yok") return "";
    var sec = d.secenekler || [], ust, govde = "", oyVer = e === "acik" && d.oyum == null;
    if (e === "yakinda") ust = '<span class="gna-rozet yakin">YAKINDA</span><span class="gna-sure" data-gna-sure="acilis">' + saat(d.acilis) + "'de açılıyor · " + kalan(ms(d.acilis) - an()) + "</span>";
    else if (e === "acik") ust = '<span class="gna-rozet"><i></i>CANLI ANKET</span><span class="gna-sure" data-gna-sure="kapanis">Kapanışa ' + kalan(ms(d.kapanis) - an()) + " · " + saat(d.kapanis) + "</span>";
    else ust = '<span class="gna-rozet sonuc">SONUÇLAR</span><span class="gna-sure">Anket ' + saat(d.kapanis) + "'de kapandı</span>";
    if (oyVer) {
      govde = '<div class="gna-siklar">' + sec.map(function (s, i) { return '<button type="button" class="gna-sik s' + i + '" data-gna-sec="' + i + '">' + k(s) + "</button>"; }).join("") + "</div>"
        + '<div class="gna-not">Herkesin <b>1 oy</b> hakkı var. Oy verdikten sonra değiştirilemez.' + (d.toplam ? " Şimdiye kadar <b>" + Number(d.toplam).toLocaleString("tr-TR") + "</b> oyuncu oy kullandı." : "") + "</div>";
    } else if (e === "yakinda") {
      govde = '<div class="gna-not" style="text-align:left">Anket açılınca buradan oy kullanabileceksin. Herkesin 1 oy hakkı var.</div>';
    } else if (Array.isArray(d.dagilim)) {
      var t = Number(d.toplam || 0);
      govde = sec.map(function (s, i) {
        var n = Number(d.dagilim[i] || 0), y = yuzde(n, t);
        return '<div class="gna-cubuk s' + i + '"><div class="sat"><span>' + k(s) + (d.oyum === i ? '<span class="sec">✓ senin oyun</span>' : "") + "</span><span>%" + String(y).replace(".", ",") + " · " + n.toLocaleString("tr-TR") + " oy</span></div><div class=\"bar\"><u style=\"width:" + y + '%"></u></div></div>';
      }).join("") + '<div class="gna-not">Toplam <b>' + t.toLocaleString("tr-TR") + "</b> oy" + (e === "acik" ? " · sonuçlar anket sürerken değişebilir" : "") + "</div>";
    } else if (e === "kapandi") {
      govde = '<div class="gna-not">Anket kapandı. Toplam ' + Number(d.toplam || 0).toLocaleString("tr-TR") + " oy kullanıldı.</div>";
    }
    return '<div class="gna-kart' + (e === "acik" ? " canli" : "") + '" data-gna-id="' + Number(d.id) + '"><div class="gna-ust">' + ust + "</div>"
      + '<div class="gna-govde">' + SANDIK + '<div style="min-width:0"><p class="gna-baslik">' + k(d.baslik) + '</p><p class="gna-soru">' + k(d.soru) + "</p></div></div>"
      + (d.aciklama ? '<p class="gna-acik">' + k(d.aciklama) + "</p>" : "") + govde + "</div>"
      + (modalda ? '<button type="button" class="gna-kapat" data-gna-kapat="1">' + (oyVer ? "Sonra oy vereceğim" : "Kapat") + "</button>" : "");
  }

  function bagla(kok) {
    if (!kok) return;
    kok.querySelectorAll("[data-gna-sec]").forEach(function (b) {
      b.onclick = function () { oyla(Number(b.getAttribute("data-gna-sec"))); };
    });
    var kp = kok.querySelector("[data-gna-kapat]"); if (kp) kp.onclick = function () { if (typeof modalKapat === "function") modalKapat(); };
  }

  function tazeleCiz() {
    var y = el("gaKartYer");
    if (y) { var h = kartHtml(false); if (y.getAttribute("data-h") !== h) { y.innerHTML = h; y.setAttribute("data-h", h); bagla(y); } }
    var m = el("gaModal"); if (m) { m.innerHTML = kartHtml(true); bagla(m); }
  }

  async function oyla(i) {
    var d = S.d; if (!d || S.gonder) return;
    var ad = (d.secenekler || [])[i]; if (ad == null) return;
    var evet = typeof onayla === "function" ? await onayla("Oyun: " + k(ad), "“" + k(d.soru) + "” sorusuna <b>" + k(ad) + "</b> diye oy veriyorsun. Oy verdikten sonra değiştirilemez.", "Evet, " + k(ad) + " diye oy ver") : true;
    if (!evet) return;
    S.gonder = true;
    try {
      var v = await API.rpc("genel_anket_oyla", { p_anket: d.id, p_secim: i });
      if (v) { S.d = v; S.at = Date.now(); }
      if (typeof toast === "function") toast("Oyun kaydedildi. Teşekkürler!");
      tazeleCiz();
    } catch (err) { hata(err); durumAl(true).then(tazeleCiz, function () {}); }
    finally { S.gonder = false; }
  }

  // Açılış penceresi: anket açık + oy yok + bu oturumda bu anket için gösterilmedi.
  function pencereAc() {
    var d = S.d; if (evre(d) !== "acik" || d.oyum != null) return;
    var anahtar = "gaGosterildi" + d.id; if (ls(anahtar)) return;
    if (typeof modal !== "function") return;
    // Başka bir pencere (duyuru, rehber) açıksa onun kapanmasını bekle; 3 dakika boyunca 3 saniyede bir dener.
    if (document.getElementById("modal")) { S.bekle = (S.bekle || 0) + 1; if (S.bekle < 60) setTimeout(pencereAc, 3000); return; }
    S.bekle = 0;
    ls(anahtar, "1"); stil();
    var m = modal('<div class="gna-modal" id="gaModal">' + kartHtml(true) + "</div>");
    bagla(m);
  }

  var eski = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ""; try { once = typeof eski === "function" ? eski.apply(this, arguments) || "" : ""; } catch (_) {}
    if (S.yok) return once;
    try {
      stil();
      durumAl(false).then(function () { tazeleCiz(); pencereAc(); }, function () {});
      var h = kartHtml(false);
      return once + '<div id="gaKartYer" data-h="' + k(h) + '">' + h + "</div>";
    } catch (_) { return once; }
  };
  // innerHTML ile basılan kartın düğmeleri: Gündem çizilince bağlanır.
  document.addEventListener("click", function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest("#gaKartYer [data-gna-sec]");
    if (b && !b.onclick) { ev.preventDefault(); oyla(Number(b.getAttribute("data-gna-sec"))); }
  }, true);

  // Oyun açılınca: oturum hazır olduğunda bir kez sor, anket açıksa pencereyi aç.
  var deneme = 0;
  function acilisKontrol() {
    deneme++;
    var hazir = typeof API !== "undefined" && API.rpc && typeof D !== "undefined" && D && D.durum && D.durum.profil;
    if (!hazir) { if (deneme < 60) setTimeout(acilisKontrol, 2000); return; }
    durumAl(true).then(function () { tazeleCiz(); setTimeout(pencereAc, 1500); }, function () {});
  }
  setTimeout(acilisKontrol, 2500);
  document.addEventListener("visibilitychange", function () {
    if (document.hidden) return;
    durumAl(false).then(function () { tazeleCiz(); pencereAc(); }, function () {});
  });
  // Geri sayım: yalnız kart ekrandaysa saniyede bir metni günceller; evre değişince yeniden çizer.
  var sonEvre = null;
  setInterval(function () {
    if (!S.d || document.hidden) return;
    var e = evre(S.d);
    if (sonEvre && e !== sonEvre) { sonEvre = e; durumAl(true).then(function () { tazeleCiz(); pencereAc(); }, function () {}); return; }
    sonEvre = e;
    document.querySelectorAll("[data-gna-sure]").forEach(function (x) {
      var tur = x.getAttribute("data-gna-sure");
      x.textContent = tur === "acilis" ? saat(S.d.acilis) + "'de açılıyor · " + kalan(ms(S.d.acilis) - an()) : "Kapanışa " + kalan(ms(S.d.kapanis) - an()) + " · " + saat(S.d.kapanis);
    });
  }, 1000);
  window.genelAnketAc = function () { durumAl(true).then(function () { ls("gaGosterildi" + (S.d && S.d.id), ""); var m = el("modal"); if (m) m.remove(); if (evre(S.d) !== "yok") { stil(); var w = modal('<div class="gna-modal" id="gaModal">' + kartHtml(true) + "</div>"); bagla(w); } }, hata); };
})();
