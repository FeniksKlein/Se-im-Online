/* 09.12.2026 · SADE GÜNDEM (Ercan: "herkes için aynı menü sadeleşmesi").
   Gündem üç sekmeye ayrılır: Bugün · Haberler · Keşfet. Hiçbir özellik kaldırılmaz, hiçbir öğe yerinden oynatılmaz ya da yeniden
   oluşturulmaz (sıralayıcı: gundem_yayin_makam.js); öğeler yalnız data-smt ile etiketlenir, görünürlüğü CSS belirler.
   Sandık, manşet, pano, sponsor, mağaza gibi yerler ve oyuncunun kendi kartları hep Bugün'de kalır.
   Yeni oyuncunun sade Gündem'i (yardim_merkezi.js: ym-sade) açıkken sekme çıkmaz; "Gündemin tamamını göster" deyince gelir.
   Öteki ana ekranlara (Devlet, Ekonomi, Sohbet) dokunulmaz: giriş düğmelerini premium arayüz zaten hızlı karolarda topluyor,
   canlı bilgi taşıyan kartlar (Piyasa panosu, öne çıkan kart, Aday Vitrini, UYAP) olduğu gibi kalmalı. */
(function () {
  "use strict";
  if (window.SO_SADE_MENULER_V1) return;
  window.SO_SADE_MENULER_V1 = true;
  var SEKME = "bugun", mesgul = false;

  function stil() {
    if (document.getElementById("smStil")) return;
    var s = document.createElement("style"); s.id = "smStil";
    s.textContent = "#smSekme{flex:none;display:flex;gap:6px;padding:8px 14px 8px}#smSekme button[hidden]{display:none!important}"
      + "#smSekme button{all:unset;box-sizing:border-box;cursor:pointer;flex:1 1 0;min-width:0;min-height:44px;display:grid;place-items:center;border-radius:13px;font-size:14.5px;font-weight:750;color:#9aa6c9;background:rgba(164,184,255,.07);box-shadow:inset 0 0 0 1px rgba(164,184,255,.1)}"
      + "#smSekme button.aktif{background:linear-gradient(135deg,#7a5af0,#5b47d6);color:#fff;box-shadow:none}"
      + "#smSekme button:focus-visible{outline:2px solid #F1D48A;outline-offset:2px}"
      + ["bugun", "haber", "kesfet"].map(function (p) { return '#icerik[data-smp="' + p + '"]>[data-smt]:not([data-smt="' + p + '"]),#icerik[data-smp="' + p + '"]>.so-gundem-kisa>[data-smt]:not([data-smt="' + p + '"]){display:none!important}'; }).join("")
      + '#icerik[data-smp="haber"]>.so-gundem-kisa{display:none!important}';
    document.head.appendChild(s);
  }
  function baslik() { var h = document.querySelector(".ust h1"); return h ? h.textContent.trim() : ""; }
  function anaEkran() { return !document.querySelector(".ust .geri"); }

  function gundemBolum(el) {
    // Kürsü'nün canlı akışı (.so-canli-akis) bilerek Bugün'de kalır: insanlar ve sohbet hiçbir sekmenin arkasına saklanmaz.
    if (el.matches(".serit,.sm-gundem,.vit-gazete,.meclis-serit")) return "haber";
    if (el.matches(".sa-gk,.sos-menu-karti")) return "kesfet";
    if (el.matches(".kart,section")) {
      var h = el.querySelector("h2"), t = h ? h.textContent.replace(/^[^0-9A-Za-zÇĞİÖŞÜçğıöşü]+/, "").trim() : "";
      if (/^(Son gelişmeler|Türkiye|Gazeteler)/.test(t)) return "haber";
      if (/^Seçim takvimi/.test(t)) return "kesfet";
    }
    return "bugun";
  }
  function gundemUygula(ic) {
    var cubuk = document.getElementById("smSekme");
    if (!cubuk) {
      cubuk = document.createElement("div"); cubuk.id = "smSekme"; cubuk.setAttribute("role", "tablist");
      cubuk.innerHTML = [["bugun", "Bugün"], ["haber", "Haberler"], ["kesfet", "Keşfet"]].map(function (x) { return '<button type="button" role="tab" data-smp="' + x[0] + '">' + x[1] + "</button>"; }).join("");
      cubuk.addEventListener("click", function (ev) { var b = ev.target.closest("button"); if (!b) return; SEKME = b.getAttribute("data-smp"); var i = document.getElementById("icerik"); if (i) { gundemUygula(i); i.scrollTop = 0; } });
    }
    // Başlığın hemen altına bir kez konur; içerikle arasına başka bir şerit (ör. gözaltı şeridi) girerse yeri değiştirilmez.
    if (cubuk.parentNode !== ic.parentNode) { var ust = ic.parentNode.querySelector(":scope>.ust"); if (ust) ust.insertAdjacentElement("afterend", cubuk); else ic.parentNode.insertBefore(cubuk, ic); }
    [].forEach.call(cubuk.children, function (b) { var a = b.getAttribute("data-smp") === SEKME; if (b.classList.contains("aktif") !== a) { b.className = a ? "aktif" : ""; b.setAttribute("aria-selected", a); } });
    // Mağaza şeridi ve boş yer tutucular etiketlenmez: her sekmede olduğu gibi kalır.
    [].forEach.call(ic.children, function (el) {
      if (el.matches(".so-gundem-kisa")) {   // Bu kutu yalnız basın kısayolu değildir: oyuncu kartı, kumbara, hızlı işlemler, ilk adımlar ve öğretici de içine yerleşir.
        [].forEach.call(el.children, function (c) { if (!c.hasAttribute("data-smt")) c.setAttribute("data-smt", c.matches(".so-kisa-bas,.so-kisa-grid") ? "kesfet" : "bugun"); });
        return;
      }
      if (el.hasAttribute("data-smt") || el.matches("#mgSerit,.mg-serit") || !el.offsetHeight && !el.children.length) return;
      el.setAttribute("data-smt", gundemBolum(el));
    });
    // İçinde gösterecek bir şey olmayan sekme çıkmaz (boş sekme olmaz); seçili sekme boşaldıysa Bugün'e dönülür.
    [].forEach.call(cubuk.children, function (b) {
      var k = b.getAttribute("data-smp"), bos = k !== "bugun" && !ic.querySelector(':scope>[data-smt="' + k + '"],:scope>.so-gundem-kisa>[data-smt="' + k + '"]');
      if (b.hidden !== bos) b.hidden = bos;
      if (bos && SEKME === k) { SEKME = "bugun"; var ilk = cubuk.querySelector('[data-smp="bugun"]'); if (ilk && !ilk.classList.contains("aktif")) { ilk.className = "aktif"; ilk.setAttribute("aria-selected", "true"); } if (b.classList.contains("aktif")) { b.className = ""; b.setAttribute("aria-selected", "false"); } }
    });
    var gorunen = [].filter.call(cubuk.children, function (b) { return !b.hidden; }).length;
    if ((cubuk.style.display === "none") !== (gorunen < 2)) cubuk.style.display = gorunen < 2 ? "none" : "";   // yalnız Bugün kaldıysa çubuk da çıkmaz
    if (ic.getAttribute("data-smp") !== SEKME) ic.setAttribute("data-smp", SEKME);
  }

  function uygula() {
    if (mesgul) return; mesgul = true;
    try {
      stil();
      var ic = document.getElementById("icerik"), cubuk = document.getElementById("smSekme");
      if (ic && baslik() === "Gündem" && anaEkran() && !ic.classList.contains("ym-sade")) gundemUygula(ic);
      else { if (cubuk) cubuk.remove(); if (ic && ic.hasAttribute("data-smp")) ic.removeAttribute("data-smp"); }
    } catch (e) { if (window.console) console.warn("Sade Gündem:", e); }
    mesgul = false;
  }
  function kur() {
    /* Gözlemci çizimden önce (mikro görev) çalışır: gizlenecek öğe bir an bile görünmez. Kendi yazdıklarımız yeni bir tur açar ama o tur hiçbir şey değiştirmez. */
    var app = document.getElementById("app") || document.body; new MutationObserver(uygula).observe(app, { childList: true, subtree: true });
    /* Ekran yeniden çizilince iskelet eski kaydırmayı geri yükler; o an yeni içerik henüz etiketsizdir (gizlenecekler görünür).
       Etiketleme hemen burada yapılır ve kaydırma aynı değere yeniden yazılır: Gündem kendiliğinden tazelenirken ekran oynamaz. */
    try {
      var eski = window.iskelet;
      if (typeof eski === "function" && !eski._sm) {
        var yeni = function () {
          var r = eski.apply(this, arguments);
          if (arguments[0] !== "Gündem") return r;   // öteki ekranlarda hiçbir ölçüm yapılmaz
          try { var ic = document.getElementById("icerik"), y = ic ? ic.scrollTop : 0; uygula(); if (ic && y && ic.scrollTop !== y) ic.scrollTop = y; } catch (e) {}
          return r;
        };
        yeni._sm = true; window.iskelet = yeni; try { iskelet = yeni; } catch (e) {}
      }
    } catch (e) {}
    uygula();
  }
  window.SO_SADE_MENULER = { sekme: function (k) { SEKME = k; uygula(); } };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", kur); else kur();
})();
