/* 09.12.2026 · SADE MENÜLER (Ercan: "sadece orta menü değil, tüm menüler; herkes için aynı").
   Hiçbir özellik kaldırılmaz, hiçbir öğe yeniden oluşturulmaz: var olan öğeler yalnız etiketlenir ya da gizlenip yerine kısa düğme konur.
   1) Kısayol şeridi: ana ekranlarda farklı modüllerin alt alta eklediği, yalnız düğmeden oluşan giriş kartları (en az iki tane ise)
      oldukları yerde tek satırlık, yana kayan bir şeritte toplanır. Düğmeye basınca asıl düğme tıklanır.
   2) Gündem üç sekmeye ayrılır: Bugün · Haberler · Keşfet. Öğeler yerinden oynatılmaz (sıralayıcı: gundem_yayin_makam.js),
      yalnız data-smt ile etiketlenir; görünürlüğü CSS belirler. Mağaza, manşet, pano gibi ücretli yerler hep Bugün'de kalır. */
(function () {
  "use strict";
  if (window.SO_SADE_MENULER_V1) return;
  window.SO_SADE_MENULER_V1 = true;
  var SEKME = "bugun", mesgul = false, planli = false;
  var KISA_EKRAN = /^(Devlet|Ekonomi|Partiler|Adliye|Türkiye|Hayat|Meclis|Dernekler)$/;
  /* Yalnız aşağıda adı geçen "giriş" kartları şeride alınır. Genel bir tahmin yürütülmez: başka bir kartın düğmesi asla gizlenmez.
     Canlı bilgi taşıyan kartlara (Piyasa panosu endeksi, öne çıkan Valilik/Ticaret Odası kartı, Aday Vitrini, UYAP girişi) dokunulmaz. */
  var OZEL = { gzAdliyeKisayol: 1, "cek-bank-quick": 1 };
  var IZINLI = /^(ekranAc\(cbUlusaSeslenislerEkrani\)|window\.icisleriKomutaAc\(\)|ekranAc\(koalisyonPazarlikEkrani\)|ekranAc\(internetBankaciligiEkrani\)|cekMerkeziAc\(\))$/;

  function stil() {
    if (document.getElementById("smStil")) return;
    var s = document.createElement("style"); s.id = "smStil";
    s.textContent = ".sm-gizli{display:none!important}"
      + ".sm-kisayol{display:flex;gap:8px;overflow-x:auto;-webkit-overflow-scrolling:touch;scrollbar-width:none;margin:0 -2px 12px;padding:2px}.sm-kisayol::-webkit-scrollbar{display:none}"
      + ".sm-kisayol button{all:unset;box-sizing:border-box;cursor:pointer;flex:none;min-height:44px;max-width:78vw;padding:0 15px;display:flex;align-items:center;border-radius:14px;font-size:14px;font-weight:700;color:#e6eaf7;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;background:linear-gradient(160deg,#222c58,#191f42);box-shadow:inset 0 0 0 1px rgba(164,184,255,.16)}"
      + ".sm-kisayol button:focus-visible,#smSekme button:focus-visible{outline:2px solid #F1D48A;outline-offset:2px}"
      + "#smSekme{flex:none;display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;padding:8px 14px 8px}"
      + "#smSekme button{all:unset;box-sizing:border-box;cursor:pointer;min-height:44px;display:grid;place-items:center;border-radius:13px;font-size:14.5px;font-weight:750;color:#9aa6c9;background:rgba(164,184,255,.07);box-shadow:inset 0 0 0 1px rgba(164,184,255,.1)}"
      + "#smSekme button.aktif{background:linear-gradient(135deg,#7a5af0,#5b47d6);color:#fff;box-shadow:none}"
      + ["bugun", "haber", "kesfet"].map(function (p) { return '#icerik[data-smp="' + p + '"]>[data-smt]:not([data-smt="' + p + '"]),#icerik[data-smp="' + p + '"]>.so-gundem-kisa>[data-smt]:not([data-smt="' + p + '"]){display:none!important}'; }).join("")
      + '#icerik[data-smp="haber"]>.so-gundem-kisa{display:none!important}';
    document.head.appendChild(s);
  }
  function baslik() { var h = document.querySelector(".ust h1"); return h ? h.textContent.trim() : ""; }
  function anaEkran() { return !document.querySelector(".ust .geri"); }
  function sade(x) { return String(x || "").replace(/\s+/g, ""); }
  function etiket(x) {
    x = String(x || "").replace(/\s+/g, " ").replace(/^[^0-9A-Za-zÇĞİÖŞÜçğıöşü]+/, "").trim().split(" / ")[0];
    if (x.length > 30 && x.indexOf(" · ") > 11) x = x.split(" · ")[0];
    return x;
  }

  /* ---------- 1) Kısayol şeridi ---------- */
  function kartKisayol(el) {
    if (!el.matches("div.kart")) return null;
    var b = [].slice.call(el.querySelectorAll("button")); if (!b.length || b.length > 3) return null;
    if (!(el.id && OZEL[el.id])) {
      if (!b.every(function (x) { return IZINLI.test(String(x.getAttribute("onclick") || "").trim()); })) return null;   // tanımadığımız düğme: dokunma
      if (sade(el.textContent) !== sade(b.map(function (x) { return x.textContent; }).join(""))) return null;            // içinde düğme dışında içerik var: dokunma
    }
    return b.map(function (x) { return { ad: etiket(x.textContent), hedef: x }; });
  }
  function kisayolUygula(ic) {
    var l = [], gorulen = {}, kartlar = [];
    [].forEach.call(ic.children, function (el) {
      if (el.classList.contains("sm-kisayol")) return;
      var k = el._smk || kartKisayol(el); if (!k) return;
      el._smk = k; kartlar.push(el);
      k.forEach(function (x) { if (x.ad && !gorulen[x.ad]) { gorulen[x.ad] = 1; l.push(x); } });
    });
    var serit = ic.querySelector(":scope>.sm-kisayol");
    // Tek kısayol için şerit kurulmaz: kazanç yoktur, kart olduğu gibi kalır.
    if (l.length < 2) { if (serit) serit.remove(); kartlar.forEach(function (el) { if (el.classList.contains("sm-gizli")) el.classList.remove("sm-gizli"); }); return; }
    kartlar.forEach(function (el) { if (!el.classList.contains("sm-gizli")) el.classList.add("sm-gizli"); });
    var imza = l.map(function (x) { return x.ad; }).join("|");
    if (!serit) { serit = document.createElement("div"); serit.className = "sm-kisayol"; serit.setAttribute("role", "navigation"); serit.setAttribute("aria-label", "Kısayollar"); }
    if (serit._imza !== imza) {
      serit._imza = imza; serit._hedef = l; serit.innerHTML = "";
      l.forEach(function (x, i) { var b = document.createElement("button"); b.type = "button"; b.textContent = x.ad; b.setAttribute("data-smi", i); serit.appendChild(b); });
    } else serit._hedef = l;
    // Şerit, yerine geçtiği ilk kartın olduğu yere bir kez konur; hiçbir kartın sırası değiştirilmez, başka modülle yer yarışına girilmez.
    if (serit.parentNode !== ic) ic.insertBefore(serit, kartlar[0]);
  }
  document.addEventListener("click", function (ev) {
    var b = ev.target && ev.target.closest ? ev.target.closest(".sm-kisayol button") : null; if (!b) return;
    var h = b.parentNode._hedef && b.parentNode._hedef[Number(b.getAttribute("data-smi"))];
    if (h && h.hedef && h.hedef.isConnected) h.hedef.click();
  });

  /* ---------- 2) Gündem sekmeleri ---------- */
  function gundemBolum(el) {
    if (el.matches(".serit,.so-canli-akis,.sm-gundem,.vit-gazete,.meclis-serit")) return "haber";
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
    if (ic.getAttribute("data-smp") !== SEKME) ic.setAttribute("data-smp", SEKME);
  }

  function uygula() {
    planli = false; if (mesgul) return; mesgul = true;
    try {
      stil();
      var ic = document.getElementById("icerik"), ad = baslik(), cubuk = document.getElementById("smSekme");
      if (ic && ad === "Gündem" && anaEkran() && !ic.classList.contains("ym-sade")) gundemUygula(ic);
      else { if (cubuk) cubuk.remove(); if (ic && ic.hasAttribute("data-smp")) ic.removeAttribute("data-smp"); }
      if (ic && anaEkran() && KISA_EKRAN.test(ad)) kisayolUygula(ic);
    } catch (e) { if (window.console) console.warn("Sade menüler:", e); }
    mesgul = false;
  }
  /* Gözlemci çizimden önce (mikro görev) çalışır: gizlenecek öğe bir an bile görünmez. Kendi yazdıklarımız yeni bir tur açar ama o tur hiçbir şey değiştirmez. */
  function planla() { uygula(); }
  function kur() {
    var app = document.getElementById("app") || document.body; new MutationObserver(uygula).observe(app, { childList: true, subtree: true });
    /* Ekran yeniden çizilince iskelet eski kaydırmayı geri yükler; o an yeni içerik henüz etiketsizdir (gizlenecekler görünür).
       Etiketleme hemen burada yapılır ve kaydırma aynı değere yeniden yazılır: Gündem kendiliğinden tazelenirken ekran oynamaz. */
    try {
      var eski = window.iskelet;
      if (typeof eski === "function" && !eski._sm) {
        var yeni = function () {
          var r = eski.apply(this, arguments);
          if (arguments[0] !== "Gündem") return r;   // öteki ekranlarda hiçbir ölçüm yapılmaz; iş gözlemciye kalır
          try { var ic = document.getElementById("icerik"), y = ic ? ic.scrollTop : 0; uygula(); if (ic && y && ic.scrollTop !== y) ic.scrollTop = y; } catch (e) {}
          return r;
        };
        yeni._sm = true; window.iskelet = yeni; try { iskelet = yeni; } catch (e) {}
      }
    } catch (e) {}
    uygula();
  }
  window.SO_SADE_MENULER = { sekme: function (k) { SEKME = k; planla(); } };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", kur); else kur();
})();
