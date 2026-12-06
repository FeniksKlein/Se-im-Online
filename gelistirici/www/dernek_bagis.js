/* 06.12.2026 · Derneğe bağış daha görünür (Ercan: "Bağış düğmesi daha görünür olsun").
   - Dernekler ana ekranı: en üstte "Derneklere bağış yap" kartı (dernek seç + bu haftanın öne çıkanları + en cömertler).
   - Dernek sayfası: bağış düğmesi öne çıkar, altında "Bağışçılar" kartı (toplam, bu hafta, ilk 10, son bağışlar).
   - Bağış penceresi: cüzdan, hızlı tutarlar (1.000 / 5.000 / 25.000 / 100.000), en az 100 ₺.
   Para hareketi değişmedi: public.dernek_bagis. Özet: public.dernek_bagis_ozet (yalnız okuma). */
(function () {
"use strict";
if (window.DERNEK_BAGIS_20261206) return; window.DERNEK_BAGIS_20261206 = true;

var esc = function (v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); };
var para = function (v) { var n = Math.round(Number(v) || 0); return typeof tlYaz === "function" ? tlYaz(n) : n.toLocaleString("tr-TR") + " ₺"; };
var hata = function (e) { var m = (e && e.message) || String(e || ""); return typeof hataCevir === "function" ? hataCevir(m) : m; };
var kisiBtn = function (x) { return '<button type="button" class="db-kisi" onclick="typeof oyuncuKart===\'function\'&&oyuncuKart(' + esc(JSON.stringify(String(x.kad || ""))) + ')">' + esc(x.ad || x.kad) + '</button>'; };
var HIZLI = [1000, 5000, 25000, 100000];
var ONB = {}; // dernek id → {zaman, veri}

function stil() {
  if (document.getElementById("dbStil")) return;
  var s = document.createElement("style"); s.id = "dbStil";
  s.textContent = [
    ".db-kart{background:var(--panel);border:1px solid var(--line);border-radius:16px;padding:14px;margin:0 0 14px}",
    ".db-kart h3{margin:0 0 4px;font-size:16px;display:flex;align-items:center;gap:8px}",
    ".db-kart p.db-alt{margin:0 0 12px;font-size:14px;color:var(--mut);line-height:1.45}",
    ".db-buyuk{display:flex;width:100%;align-items:center;justify-content:center;gap:8px;min-height:48px;border:0;border-radius:13px;font:inherit;font-size:16px;font-weight:800;cursor:pointer;background:linear-gradient(135deg,#e2556b,#c23652);color:#fff;box-shadow:0 6px 18px rgba(194,54,82,.28)}",
    ".db-buyuk:active{transform:scale(.99)}",
    ".db-ozet{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin:0 0 12px}",
    ".db-ozet div{background:var(--panel2);border-radius:12px;padding:9px 8px;text-align:center;min-width:0}",
    ".db-ozet b{display:block;font-size:15px;overflow-wrap:anywhere}.db-ozet small{font-size:12px;color:var(--mut)}",
    ".db-baslik{font-size:13px;font-weight:800;color:var(--mut);text-transform:uppercase;letter-spacing:.04em;margin:12px 0 6px}",
    ".db-satir{display:flex;align-items:center;gap:10px;padding:8px 0;border-top:1px solid var(--line);min-width:0}",
    ".db-satir:first-of-type{border-top:0}",
    ".db-sira{flex:none;width:26px;height:26px;border-radius:50%;display:grid;place-items:center;background:var(--panel2);font-weight:800;font-size:13px}",
    ".db-sira.s1{background:#d8a93a;color:#1b1406}.db-sira.s2{background:#b9c1cc;color:#15181c}.db-sira.s3{background:#b8754a;color:#fff}",
    ".db-orta{flex:1;min-width:0;font-size:14.5px;overflow-wrap:anywhere}.db-orta small{display:block;color:var(--mut);font-size:12.5px}",
    ".db-tutar{flex:none;font-weight:800;font-size:14.5px;color:var(--good)}",
    ".db-kisi{background:none;border:0;padding:0;color:var(--txt);font:inherit;font-weight:700;cursor:pointer;text-align:left;overflow-wrap:anywhere}",
    ".db-kucuk{flex:none;min-height:40px;padding:0 13px;border:0;border-radius:11px;background:rgba(226,85,107,.16);color:#f07f92;font:inherit;font-weight:800;font-size:14px;cursor:pointer}",
    ".db-hizli{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin:0 0 10px}",
    ".db-hizli button{min-height:46px;border-radius:12px;border:1.5px solid var(--line2,var(--line));background:var(--panel2);color:var(--txt);font:inherit;font-weight:800;font-size:15px;cursor:pointer}",
    ".db-hizli button.aktif{border-color:#e2556b;background:rgba(226,85,107,.16);color:#f39aa9}",
    ".db-modal .alan input,.db-modal .alan select{width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;color-scheme:dark}",
    ".db-cuzdan{display:flex;justify-content:space-between;gap:8px;padding:10px 12px;border-radius:12px;background:var(--panel2);font-size:14.5px;margin:0 0 12px}",
    ".db-ara{width:100%;box-sizing:border-box;font-size:16px;min-height:46px;margin:0 0 8px}",
    ".db-liste{max-height:42vh;overflow:auto;border:1px solid var(--line);border-radius:12px;margin:0 0 12px}",
    ".db-sec{display:flex;width:100%;align-items:center;gap:10px;padding:11px 12px;background:none;border:0;border-top:1px solid var(--line);color:var(--txt);font:inherit;text-align:left;cursor:pointer;min-height:48px}",
    ".db-sec:first-child{border-top:0}.db-sec.aktif{background:rgba(226,85,107,.14)}",
    ".db-sec b{display:block;font-size:15px;overflow-wrap:anywhere}.db-sec small{color:var(--mut);font-size:12.5px}",
    ".db-not{font-size:13px;color:var(--mut);margin:8px 0 0;line-height:1.4}",
    ".db-hata{color:var(--al2,#ff8a8a);font-size:14px;min-height:18px;margin:4px 0 8px}"
  ].join("");
  document.head.appendChild(s);
}

async function ozet(id, taze) {
  var k = id || 0, o = ONB[k];
  if (!taze && o && Date.now() - o.zaman < 60000) return o.veri;
  var v = await API.rpc("dernek_bagis_ozet", id ? { p_dernek: id } : {});
  ONB[k] = { zaman: Date.now(), veri: v };
  return v;
}

/* ---------- Bağış penceresi ---------- */
function tutarAlani(cuzdan, enAz) {
  return '<div class="db-cuzdan"><span>Cüzdanın</span><b>' + para(cuzdan) + '</b></div>' +
    '<div class="db-hizli">' + HIZLI.map(function (t) { return '<button type="button" data-t="' + t + '"' + (t > cuzdan ? " disabled style=\"opacity:.45\"" : "") + '>' + para(t) + '</button>'; }).join("") + '</div>' +
    '<div class="alan"><label for="dbTutar">Tutar (₺) · en az ' + para(enAz) + '</label><input id="dbTutar" type="number" inputmode="numeric" min="' + enAz + '" step="100" value="' + Math.min(1000, Math.max(enAz, Math.floor(cuzdan))) + '"></div>';
}
function tutarBagla(m) {
  var inp = m.querySelector("#dbTutar");
  m.querySelectorAll(".db-hizli button").forEach(function (b) {
    b.onclick = function () { inp.value = b.getAttribute("data-t"); m.querySelectorAll(".db-hizli button").forEach(function (x) { x.classList.toggle("aktif", x === b); }); };
  });
  inp.oninput = function () { m.querySelectorAll(".db-hizli button").forEach(function (x) { x.classList.toggle("aktif", x.getAttribute("data-t") === inp.value); }); };
}
async function bagisGonder(m, id, ad, sonra) {
  var b = m.querySelector("#dbTamam"), h = m.querySelector("#dbHata"), tutar = Math.round(Number(m.querySelector("#dbTutar").value));
  h.textContent = "";
  if (!id) { h.textContent = "Bağış yapacağın derneği seç."; return; }
  if (!Number.isFinite(tutar) || tutar < 100) { h.textContent = "En az 100 ₺ bağış yapabilirsin."; return; }
  if (typeof onayla === "function" && !await onayla("Bağışı onayla", para(tutar) + " cüzdanından " + ad + " kasasına geçecek. Geri alınamaz.", "Bağış yap")) return;
  b.disabled = true;
  try {
    await API.rpc("dernek_bagis", { p_dernek: id, p_tutar: tutar });
    delete ONB[id]; delete ONB[0];
    if (typeof modalKapat === "function") modalKapat();
    toast("Bağışın için teşekkürler! " + para(tutar) + " → " + ad);
    if (typeof durumYenile === "function") durumYenile().catch(function () {});
    if (sonra) sonra();
  } catch (e) { b.disabled = false; h.textContent = hata(e); }
}

window.stkBagisModal = async function (id) {
  stil(); id = Number(id); if (!id) return;
  var v;
  try { v = await ozet(id, true); } catch (e) { toast(hata(e), true); return; }
  if (v.kapali) { toast("Bu dernek kapandı.", true); return; }
  var ilk = (v.liste || []).slice(0, 3);
  var m = modal('<div class="db-modal"><h3>❤️ Bağış · ' + esc(v.ad) + '</h3>' +
    '<p class="alt">Bağış dernek kasasına girer; dernek şube, sosyal proje ve etkinliklerde kullanır. Adın dernek sayfasındaki bağışçılar listesinde görünür.</p>' +
    tutarAlani(Number(v.cuzdan) || 0, Number(v.en_az) || 100) +
    (ilk.length ? '<div class="db-baslik">En çok bağış yapanlar</div>' + ilk.map(function (x, i) { return '<div class="db-satir"><span class="db-sira s' + (i + 1) + '">' + (i + 1) + '</span><span class="db-orta">' + esc(x.ad || x.kad) + '</span><span class="db-tutar">' + para(x.tutar) + '</span></div>'; }).join("") : "") +
    (Number(v.benim) > 0 ? '<p class="db-not">Bu derneğe şimdiye kadar ' + para(v.benim) + ' bağış yaptın.</p>' : "") +
    '<div class="db-hata" id="dbHata"></div><button class="db-buyuk" id="dbTamam">❤️ Bağış yap</button>' +
    '<button class="btn ikinci" style="margin-top:8px" onclick="modalKapat()">Vazgeç</button></div>');
  tutarBagla(m);
  m.querySelector("#dbTamam").onclick = function () { bagisGonder(m, id, v.ad, function () { if (typeof window.stkDetay === "function" && document.querySelector('.dv[data-dv="detay"][data-id="' + id + '"]')) window.stkDetay(id); }); };
};

/* Dernek seçerek bağış (ana ekrandan) */
window.dernekBagisSec = async function (onSecili) {
  stil();
  var v;
  try { v = await ozet(0, true); } catch (e) { toast(hata(e), true); return; }
  var l = v.dernekler || [], secili = Number(onSecili) || 0;
  if (!l.length) { toast("Bağış yapılabilecek açık dernek yok.", true); return; }
  var satir = function (d) { return '<button type="button" class="db-sec' + (Number(d.id) === secili ? " aktif" : "") + '" data-id="' + Number(d.id) + '" data-ara="' + esc(String(d.ad + " " + (d.merkez || "")).toLocaleLowerCase("tr-TR")) + '"><span style="flex:1;min-width:0"><b>' + esc(d.ad) + '</b><small>' + esc(d.merkez || "—") + ' · ' + Number(d.uye || 0) + ' üye</small></span></button>'; };
  var m = modal('<div class="db-modal"><h3>❤️ Derneğe bağış yap</h3>' +
    '<p class="alt">Önce derneği seç, sonra tutarı belirle. En az ' + para(v.en_az || 100) + '.</p>' +
    '<input class="db-ara" id="dbAra" type="search" placeholder="Dernek ara (ad veya şehir)" autocomplete="off">' +
    '<div class="db-liste" id="dbListe">' + l.map(satir).join("") + '</div>' +
    tutarAlani(Number(v.cuzdan) || 0, Number(v.en_az) || 100) +
    '<div class="db-hata" id="dbHata"></div><button class="db-buyuk" id="dbTamam">❤️ Bağış yap</button>' +
    '<button class="btn ikinci" style="margin-top:8px" onclick="modalKapat()">Vazgeç</button></div>');
  tutarBagla(m);
  var liste = m.querySelector("#dbListe");
  liste.querySelectorAll(".db-sec").forEach(function (b) {
    b.onclick = function () { secili = Number(b.getAttribute("data-id")); liste.querySelectorAll(".db-sec").forEach(function (x) { x.classList.toggle("aktif", x === b); }); };
  });
  m.querySelector("#dbAra").oninput = function () {
    var q = this.value.trim().toLocaleLowerCase("tr-TR");
    liste.querySelectorAll(".db-sec").forEach(function (b) { b.hidden = !!q && b.getAttribute("data-ara").indexOf(q) < 0; });
  };
  var akt = liste.querySelector(".db-sec.aktif"); if (akt) akt.scrollIntoView({ block: "nearest" });
  m.querySelector("#dbTamam").onclick = function () {
    var d = l.filter(function (x) { return Number(x.id) === secili; })[0];
    bagisGonder(m, secili, d ? d.ad : "", function () { kokKartiYenile(true); });
  };
};

/* ---------- Ana ekran kartı ---------- */
function kokKartHtml(v) {
  var oc = (v && v.one_cikan) || [], co = (v && v.comertler) || [];
  return '<section class="db-kart" id="dbKok"><h3>❤️ Derneklere bağış yap</h3>' +
    '<p class="db-alt">Desteklediğin derneğe cüzdanından bağış yap. Bağışın dernek kasasına girer, adın bağışçılar listesinde görünür.</p>' +
    '<button type="button" class="db-buyuk" onclick="dernekBagisSec()">❤️ Bağış yapacağın derneği seç</button>' +
    (oc.length ? '<div class="db-baslik">Bu hafta en çok bağış alanlar</div>' + oc.slice(0, 3).map(function (d, i) {
      return '<div class="db-satir"><span class="db-sira s' + (i + 1) + '">' + (i + 1) + '</span><span class="db-orta"><button type="button" class="db-kisi" onclick="dvDernekAc(' + Number(d.id) + ')">' + esc(d.ad) + '</button><small>' + para(d.tutar) + ' · ' + Number(d.kisi || 0) + ' bağışçı</small></span><button type="button" class="db-kucuk" onclick="stkBagisModal(' + Number(d.id) + ')">Bağış yap</button></div>';
    }).join("") : "") +
    (co.length ? '<div class="db-baslik">Haftanın en cömertleri</div>' + co.slice(0, 3).map(function (x, i) {
      return '<div class="db-satir"><span class="db-sira s' + (i + 1) + '">' + (i + 1) + '</span><span class="db-orta">' + kisiBtn(x) + '</span><span class="db-tutar">' + para(x.tutar) + '</span></div>';
    }).join("") : "") + '</section>';
}
var kokYukleniyor = false;
async function kokKartiYenile(taze) {
  var kok = document.querySelector('.dv[data-dv="kok"]'); if (!kok) return;
  var eski = kok.querySelector("#dbKok");
  if (!eski) {
    var yer = kok.querySelector(".dv-sekme"); var ins = yer ? (yer.previousElementSibling && yer.previousElementSibling.classList.contains("dv-iz") ? yer.previousElementSibling : yer) : kok.firstChild;
    var tmp = document.createElement("div"); tmp.innerHTML = kokKartHtml(ONB[0] && ONB[0].veri);
    eski = tmp.firstChild; kok.insertBefore(eski, ins);
  }
  if (kokYukleniyor) return; kokYukleniyor = true;
  try {
    var v = await ozet(0, taze);
    var simdiki = document.querySelector('.dv[data-dv="kok"] #dbKok');
    if (simdiki) simdiki.outerHTML = kokKartHtml(v);
  } catch (_) {} finally { kokYukleniyor = false; }
}

/* ---------- Dernek sayfası: bağışçılar kartı ---------- */
function detayKartHtml(v) {
  var l = v.liste || [], son = v.son || [];
  return '<section class="db-kart" id="dbDetay" data-id="' + Number(v.id) + '"><h3>❤️ Bağışçılar</h3>' +
    '<div class="db-ozet"><div><b>' + para(v.toplam) + '</b><small>toplam bağış</small></div><div><b>' + para(v.hafta) + '</b><small>bu hafta</small></div><div><b>' + Number(v.bagisci || 0) + '</b><small>bağışçı</small></div></div>' +
    (l.length ? l.map(function (x, i) {
      return '<div class="db-satir"><span class="db-sira' + (i < 3 ? " s" + (i + 1) : "") + '">' + (i + 1) + '</span><span class="db-orta">' + kisiBtn(x) + '<small>' + Number(x.adet || 1) + ' bağış</small></span><span class="db-tutar">' + para(x.tutar) + '</span></div>';
    }).join("") : '<p class="db-alt" style="margin:0">Henüz bağış yok. İlk bağışı sen yap!</p>') +
    (son.length ? '<div class="db-baslik">Son bağışlar</div>' + son.map(function (x) {
      var z = x.zaman ? new Date(x.zaman).toLocaleString("tr-TR", { day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" }) : "";
      return '<div class="db-satir"><span class="db-orta">' + kisiBtn(x) + '<small>' + esc(z) + '</small></span><span class="db-tutar">' + para(x.tutar) + '</span></div>';
    }).join("") : "") +
    (!v.kapali ? '<button type="button" class="db-buyuk" style="margin-top:12px" onclick="stkBagisModal(' + Number(v.id) + ')">❤️ Bu derneğe bağış yap</button>' : "") + '</section>';
}
var detayIstek = 0;
async function detayKartiKoy(dv) {
  var id = Number(dv.getAttribute("data-id")); if (!id) return;
  // Mevcut bağış düğmesini öne çıkar
  dv.querySelectorAll('.dv-islem .dv-dugme[onclick^="stkBagisModal"]').forEach(function (b) { b.classList.add("db-one"); b.style.background = "linear-gradient(135deg,#e2556b,#c23652)"; b.style.color = "#fff"; });
  if (dv.querySelector("#dbDetay")) return;
  var yer = dv.querySelector(".dv-islem") || dv.querySelector(".dv-kapali");
  var tut = document.createElement("div"); tut.id = "dbDetay"; tut.setAttribute("data-bos", "1");
  if (yer && yer.nextSibling) dv.insertBefore(tut, yer.nextSibling); else dv.appendChild(tut);
  var n = ++detayIstek;
  try {
    var v = await ozet(id, false);
    if (n !== detayIstek) return;
    var simdiki = document.querySelector('.dv[data-dv="detay"][data-id="' + id + '"] #dbDetay');
    if (simdiki) simdiki.outerHTML = detayKartHtml(v);
  } catch (_) { var s = document.querySelector("#dbDetay[data-bos]"); if (s) s.remove(); }
}

/* Dernek ekranları kendi içinde yeniden çizilir; çizimden sonra kartları yerleştir. */
var bekle = null;
function tara() {
  bekle = null;
  var kok = document.querySelector('.dv[data-dv="kok"]');
  if (kok && !kok.querySelector("#dbKok")) { stil(); kokKartiYenile(false); }
  var dv = document.querySelector('.dv[data-dv="detay"]');
  if (dv && !dv.querySelector("#dbDetay")) { stil(); detayKartiKoy(dv); }
}
function gozle() {
  new MutationObserver(function () { if (!bekle) bekle = setTimeout(tara, 80); }).observe(document.body, { childList: true, subtree: true });
  tara();
}
if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", gozle); else gozle();
})();
