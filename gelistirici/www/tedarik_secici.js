/* 06.12.2026 · Mağaza mal alma ekranı yeniden (oyuncu önerisi #1424: "Ürün alma ekranı çok karışık,
   aynı ürünü kimin daha uygun sattığını anlamak çok zor; ürünler türüne göre tasnif edilsin").
   Eskiden tüm satıcı × ürün satırları (200+) tek açılır listedeydi. Yeni ekran:
     1) Tür sekmeleri: Mağazana uygun · Tümü · Market gıda · Fast food · Kahve · Yapı malzemesi · Teknoloji (sayılarıyla)
     2) Ürün arama
     3) Her ürün tek satır: satıcı sayısı, EN UCUZ fiyat, piyasa satış fiyatı, mağazandaki stok
     4) Ürüne dokununca satıcılar ucuzdan pahalıya; en ucuzda "En uygun" rozeti, diğerlerinde "+%x"
     5) Satıcı seç → adet → toplam tutar → Satın al
   Satın alma aynı sunucu işlemi: eko_ticaret_islem('toptan'). Sunucu değişmedi.
   Kullanım: tedarikSecici(magazaId, {yenile}) — tcWholesale ve Şirketim › Faaliyet bunu açar. */
(function () {
"use strict";
if (window.TEDARIK_SECICI_20261206) return; window.TEDARIK_SECICI_20261206 = true;

var esc = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
var para = function (v) { var n = Math.round(Number(v) || 0); return typeof tlYaz === "function" ? tlYaz(n) : n.toLocaleString("tr-TR") + " ₺"; };
var hata = function (e) { var m = (e && e.message) || String(e || ""); return typeof hataCevir === "function" ? hataCevir(m) : m; };
var KAT = [
  ["gida|market", "🛒", "Market gıda"],
  ["gida|fastfood", "🍔", "Fast food"],
  ["gida|kahve", "☕", "Kahve"],
  ["malzeme|market", "🧱", "Yapı malzemesi"],
  ["teknoloji|market", "📱", "Teknoloji"]
];
var katAd = function (k) { for (var i = 0; i < KAT.length; i++) if (KAT[i][0] === k) return KAT[i][1] + " " + KAT[i][2]; return "📦 Diğer"; };
var MAKS = 500;

function stil() {
  if (document.getElementById("tsStil")) return;
  var s = document.createElement("style"); s.id = "tsStil";
  s.textContent = [
    ".ts .alan input{width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;color-scheme:dark}",
    ".ts-ust{display:flex;gap:8px;margin:0 0 10px}.ts-ust div{flex:1;min-width:0;background:var(--panel2);border-radius:12px;padding:8px 10px}",
    ".ts-ust b{display:block;font-size:15px;overflow-wrap:anywhere}.ts-ust small{font-size:12px;color:var(--mut)}",
    ".ts-ara{width:100%;box-sizing:border-box;font-size:16px;min-height:46px;margin:0 0 8px}",
    ".ts-kat{display:flex;gap:6px;overflow-x:auto;padding:0 0 8px;margin:0 0 4px;-webkit-overflow-scrolling:touch;scrollbar-width:none}",
    ".ts-kat::-webkit-scrollbar{display:none}",
    ".ts-kat button{flex:none;min-height:40px;padding:0 12px;border-radius:20px;border:1.5px solid var(--line);background:var(--panel2);color:var(--txt2,var(--txt));font:inherit;font-size:14px;font-weight:700;cursor:pointer;white-space:nowrap}",
    ".ts-kat button.aktif{border-color:var(--altin,#d8a93a);background:rgba(216,169,58,.16);color:var(--txt)}",
    ".ts-kat small{opacity:.7;margin-left:3px}",
    ".ts-liste{max-height:46vh;overflow:auto;border:1px solid var(--line);border-radius:14px;margin:0 0 10px}",
    ".ts-urun+.ts-urun{border-top:1px solid var(--line)}",
    ".ts-urun>button{display:flex;width:100%;align-items:center;gap:10px;padding:12px;background:none;border:0;color:var(--txt);font:inherit;text-align:left;cursor:pointer;min-height:56px}",
    ".ts-urun.acik>button{background:rgba(255,255,255,.035)}",
    ".ts-ad{flex:1;min-width:0}.ts-ad b{display:block;font-size:15px;overflow-wrap:anywhere}.ts-ad small{display:block;font-size:12.5px;color:var(--mut);line-height:1.35}",
    ".ts-fiyat{flex:none;text-align:right}.ts-fiyat b{display:block;font-size:15px;color:var(--good)}.ts-fiyat small{font-size:11.5px;color:var(--mut)}",
    ".ts-ok{flex:none;opacity:.5;transition:transform .15s}.ts-urun.acik .ts-ok{transform:rotate(90deg)}",
    ".ts-satici{display:none;padding:0 10px 10px}.ts-urun.acik .ts-satici{display:block}",
    ".ts-s{display:flex;width:100%;align-items:center;gap:10px;padding:10px;margin:6px 0 0;border-radius:12px;border:1.5px solid var(--line);background:var(--panel2);color:var(--txt);font:inherit;text-align:left;cursor:pointer;min-height:52px}",
    ".ts-s.secili{border-color:var(--good,#4caf7a);background:rgba(76,175,122,.12)}",
    ".ts-s .ts-ad b{font-size:14.5px}",
    ".ts-rozet{display:inline-block;font-size:11.5px;font-weight:800;padding:2px 7px;border-radius:8px;background:rgba(76,175,122,.18);color:var(--good,#5fd394);margin-left:4px;vertical-align:1px}",
    ".ts-pahali{font-size:12px;color:var(--mut);font-weight:700}",
    ".ts-secim{background:var(--panel2);border-radius:14px;padding:12px;margin:0 0 10px}",
    ".ts-secim h4{margin:0 0 6px;font-size:15px}",
    ".ts-toplam{display:flex;justify-content:space-between;gap:8px;font-size:15px;margin:8px 0 0}.ts-toplam b{font-size:17px}",
    ".ts-bos{padding:18px 14px;text-align:center;color:var(--mut);font-size:14px}",
    ".ts-stok{font-size:13.5px;color:var(--mut);margin:0 0 10px}.ts-stok summary{cursor:pointer;font-weight:700;color:var(--txt);min-height:32px}",
    ".ts-stok div{display:flex;justify-content:space-between;gap:8px;padding:3px 0}"
  ].join("");
  document.head.appendChild(s);
}

window.tedarikSecici = async function (magazaId, opts) {
  stil(); opts = opts || {};
  var id = Number(magazaId); if (!id) return;
  var V;
  try { V = await API.rpc("eko_ticaret_panel"); } catch (e) { toast(hata(e), true); return; }
  var urunler = {}; (V.urunler || []).forEach(function (u) { urunler[u.kod] = u; });
  var store = (V.sirketler || []).filter(function (x) { return Number(x.id) === id; })[0] || {};
  var satici = (V.tedarikciler || []).filter(function (x) { return Number(x.sirket) !== id && Number(x.adet) > 0 && urunler[x.urun]; });
  if (!satici.length) { toast("Şu an hazır stoku bulunan üretici yok. Fabrikalar üretim tamamladıkça burada görünür.", true); return; }
  var benimStok = {}; (V.stok || []).forEach(function (x) { if (Number(x.sirket) === id && Number(x.adet) > 0) benimStok[x.urun] = x; });

  // Ürün bazında grupla, satıcıları fiyata göre sırala
  var grup = {};
  satici.forEach(function (x) { (grup[x.urun] = grup[x.urun] || []).push(x); });
  var liste = Object.keys(grup).map(function (k) {
    var u = urunler[k], s = grup[k].sort(function (a, b) { return Number(a.fiyat) - Number(b.fiyat) || Number(b.adet) - Number(a.adet); });
    return { kod: k, ad: u.ad, kat: u.grup + "|" + u.kategori, kategori: u.kategori, piyasa: Number(u.satis) || 0, saticilar: s, enUcuz: Number(s[0].fiyat), toplamStok: s.reduce(function (n, x) { return n + Number(x.adet); }, 0) };
  }).sort(function (a, b) { return a.ad.localeCompare(b.ad, "tr"); });

  var sayi = {}; liste.forEach(function (u) { sayi[u.kat] = (sayi[u.kat] || 0) + 1; });
  var uygun = store.kategori ? liste.filter(function (u) { return u.kategori === store.kategori; }).length : 0;
  var S = { kat: uygun ? "uygun" : "tum", ara: "", acik: null, sec: null };

  var stokKeys = Object.keys(benimStok);
  var stokToplam = stokKeys.reduce(function (n, k) { return n + Number(benimStok[k].adet); }, 0);
  var kasa = store.kasa == null || store.kasa === "" ? NaN : Number(store.kasa);

  var katlar = '<div class="ts-kat" role="tablist">' +
    (uygun ? '<button type="button" data-k="uygun">⭐ Mağazana uygun<small>' + uygun + '</small></button>' : "") +
    '<button type="button" data-k="tum">Tümü<small>' + liste.length + '</small></button>' +
    KAT.filter(function (k) { return sayi[k[0]]; }).map(function (k) { return '<button type="button" data-k="' + k[0] + '">' + k[1] + " " + esc(k[2]) + '<small>' + sayi[k[0]] + '</small></button>'; }).join("") + '</div>';

  var m = modal('<div class="ts"><h3>🛒 ' + esc(store.ad || "Mağaza") + ' · Mal satın al</h3>' +
    '<div class="ts-ust"><div><b>' + (Number.isFinite(kasa) ? para(kasa) : "—") + '</b><small>mağaza kasası</small></div><div><b>' + stokToplam + ' adet</b><small>mağazandaki stok</small></div></div>' +
    (stokKeys.length ? '<details class="ts-stok"><summary>Mağazandaki stoğu gör (' + stokKeys.length + ' çeşit)</summary>' + stokKeys.map(function (k) { var x = benimStok[k]; return '<div><span>' + esc((urunler[k] || {}).ad || k) + '</span><span>' + Number(x.adet) + ' adet' + (x.fiyat ? " · satış " + para(x.fiyat) : "") + '</span></div>'; }).join("") + '</details>' : "") +
    '<input class="ts-ara" id="tsAra" type="search" placeholder="Ürün ara (ör. süt, telefon, kahve)" autocomplete="off">' +
    katlar +
    '<div class="ts-liste" id="tsListe"></div>' +
    '<div class="ts-secim" id="tsSecim"></div>' +
    '<button id="tsAl" class="btn altin" disabled>Satıcı seç</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');

  function gorunen() {
    var q = S.ara.toLocaleLowerCase("tr-TR");
    return liste.filter(function (u) {
      if (S.kat === "uygun" && u.kategori !== store.kategori) return false;
      if (S.kat !== "uygun" && S.kat !== "tum" && u.kat !== S.kat) return false;
      return !q || u.ad.toLocaleLowerCase("tr-TR").indexOf(q) >= 0;
    });
  }
  function urunHtml(u) {
    var acik = S.acik === u.kod, n = u.saticilar.length, bende = benimStok[u.kod];
    var alt = n + " satıcı · " + u.toplamStok + " adet hazır" + (u.piyasa ? " · piyasa satış " + para(u.piyasa) : "") + (bende ? " · sende " + Number(bende.adet) : "");
    if (S.kat === "tum" || S.kat === "uygun") alt = katAd(u.kat) + " · " + alt;
    var h = '<div class="ts-urun' + (acik ? " acik" : "") + '" data-u="' + esc(u.kod) + '"><button type="button" data-ac="' + esc(u.kod) + '"><span class="ts-ad"><b>' + esc(u.ad) + '</b><small>' + esc(alt) + '</small></span>' +
      '<span class="ts-fiyat"><small>' + (n > 1 ? "en ucuz" : "fiyat") + '</small><b>' + para(u.enUcuz) + '</b></span><span class="ts-ok">›</span></button>';
    if (acik) {
      h += '<div class="ts-satici">' + u.saticilar.map(function (x, i) {
        var fark = u.enUcuz > 0 ? Math.round((Number(x.fiyat) - u.enUcuz) / u.enUcuz * 100) : 0;
        var sec = S.sec && S.sec.urun === u.kod && Number(S.sec.sirket) === Number(x.sirket);
        return '<button type="button" class="ts-s' + (sec ? " secili" : "") + '" data-s="' + i + '"><span class="ts-ad"><b>' + esc(x.ad) + (i === 0 ? '<span class="ts-rozet">En uygun</span>' : "") + '</b><small>' + Number(x.adet) + ' adet stokta</small></span>' +
          '<span class="ts-fiyat"><b>' + para(x.fiyat) + '</b>' + (i > 0 && fark > 0 ? '<span class="ts-pahali">+%' + fark + '</span>' : '<small>adet</small>') + '</span></button>';
      }).join("") + '</div>';
    }
    return h + '</div>';
  }
  function listeCiz() {
    var l = gorunen(), kutu = m.querySelector("#tsListe");
    kutu.innerHTML = l.length ? l.map(urunHtml).join("") : '<div class="ts-bos">Bu türde ya da aramada hazır ürün yok.' + (S.kat !== "tum" ? ' "Tümü" sekmesine bak.' : "") + '</div>';
    m.querySelectorAll(".ts-kat button").forEach(function (b) { var a = b.getAttribute("data-k") === S.kat; b.classList.toggle("aktif", a); b.setAttribute("aria-selected", a); });
  }
  function secimCiz() {
    var kutu = m.querySelector("#tsSecim"), btn = m.querySelector("#tsAl");
    if (!S.sec) { kutu.innerHTML = '<p class="alt" style="margin:0">Bir ürüne dokun, satıcıları ucuzdan pahalıya gör ve birini seç.</p>'; btn.disabled = true; btn.textContent = "Satıcı seç"; return; }
    var x = S.sec, u = urunler[x.urun], max = Math.min(MAKS, Number(x.adet));
    var onceki = Number((kutu.querySelector("#tsAdet") || {}).value) || Math.min(10, max);
    kutu.innerHTML = '<h4>' + esc(u.ad) + ' · ' + esc(x.ad) + '</h4>' +
      '<div class="alan"><label for="tsAdet">Alınacak adet (en çok ' + max + ')</label><input id="tsAdet" type="number" inputmode="numeric" min="1" max="' + max + '" step="1" value="' + Math.max(1, Math.min(max, onceki)) + '"></div>' +
      '<div class="ts-toplam"><span>Birim ' + para(x.fiyat) + '</span><b id="tsTop"></b></div><p class="alt" id="tsKar" style="margin:6px 0 0"></p>';
    var inp = kutu.querySelector("#tsAdet");
    var guncelle = function () {
      var q = Math.floor(Number(inp.value) || 0), top = q * Number(x.fiyat);
      kutu.querySelector("#tsTop").textContent = "Toplam " + para(top);
      var piy = Number(u.satis) || 0;
      kutu.querySelector("#tsKar").textContent = piy ? "Piyasa satış fiyatı " + para(piy) + " · adet başı brüt fark " + para(piy - Number(x.fiyat)) : "";
      var ok = q >= 1 && q <= max && (!Number.isFinite(kasa) || top <= kasa);
      btn.disabled = !ok;
      btn.textContent = q >= 1 && Number.isFinite(kasa) && top > kasa ? "Kasa yetersiz" : "Satın al · " + para(top);
    };
    inp.oninput = guncelle; guncelle();
  }

  m.querySelector("#tsAra").oninput = function () { S.ara = this.value.trim(); listeCiz(); };
  m.querySelector(".ts-kat").onclick = function (ev) { var b = ev.target.closest("button[data-k]"); if (!b) return; S.kat = b.getAttribute("data-k"); S.acik = null; listeCiz(); };
  m.querySelector("#tsListe").onclick = function (ev) {
    var s = ev.target.closest(".ts-s"), a = ev.target.closest("button[data-ac]");
    if (s) {
      var kod = s.closest(".ts-urun").getAttribute("data-u"), u = liste.filter(function (z) { return z.kod === kod; })[0];
      S.sec = u.saticilar[Number(s.getAttribute("data-s"))]; listeCiz(); secimCiz(); return;
    }
    if (a) { var k = a.getAttribute("data-ac"); S.acik = S.acik === k ? null : k; listeCiz(); }
  };
  m.querySelector("#tsAl").onclick = async function () {
    var x = S.sec; if (!x) return;
    var q = Math.floor(Number(m.querySelector("#tsAdet").value) || 0), u = urunler[x.urun];
    if (q < 1 || q > Math.min(MAKS, Number(x.adet))) { toast("Adet geçersiz.", true); return; }
    if (typeof onayla === "function" && !await onayla("Mal satın al", q + " adet " + u.ad + " · " + x.ad + "\nToplam " + para(q * Number(x.fiyat)) + " mağaza kasasından üreticiye geçecek.", "Satın al")) return;
    var b = m.querySelector("#tsAl"); b.disabled = true;
    try {
      await API.rpc("eko_ticaret_islem", { p_eylem: "toptan", p_veri: { sirket: id, hedef: Number(x.sirket), urun: x.urun, adet: q } });
      if (typeof modalKapat === "function") modalKapat();
      toast(q + " adet " + u.ad + " mağaza stoğuna eklendi.");
      if (typeof durumYenile === "function") durumYenile().catch(function () {});
      if (typeof opts.yenile === "function") opts.yenile();
      else if (typeof window.ticaretMerkezEkrani === "function" && document.querySelector(".tc-card")) window.ticaretMerkezEkrani("magaza");
    } catch (e) { b.disabled = false; toast(hata(e), true); }
  };
  listeCiz(); secimCiz();
};

// Eski toptan ekranının (ticaret_gercekci.js) yerine geçer; o dosya ayrı yüklendiği için birkaç kez yeniden bağlanır.
function bagla() { window.tcWholesale = function (id) { return window.tedarikSecici(id); }; }
bagla();
document.addEventListener("DOMContentLoaded", bagla);
window.addEventListener("load", bagla);
setTimeout(bagla, 1500); setTimeout(bagla, 5000);
})();
