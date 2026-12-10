/* 09.12.2026 · YATIRIM TESİSLERİ: bir kez kur, her gün gelir biriksin, haftada bir tahsil et.
   Arka uç: sql/zz_20261209_yatirim_tesisleri.sql (tesis_durum, tesis_islem). Giriş: ortadaki Menü › Hayat ve para,
   Ekonomi › Piyasalar. Sınıf öneki ytt-. Bütün yetki, tutar ve kapasite denetimi sunucudadır. */
(function () {
  "use strict";
  if (window.SO_YATIRIM_TESIS_V1) return;
  window.SO_YATIRIM_TESIS_V1 = true;

  var S = { d: null, at: 0, il: null };
  var IKON = { gunes_cati: "☀️", gunes_arazi: "🌞", ruzgar: "🌬️", jeotermal: "♨️", hes: "💧", biyogaz: "♻️", maden: "⛏️", depo: "🏭", soguk_depo: "❄️", zeytinlik: "🫒" };
  var KAYNAK = { hazine: "Devlet alım garantisi (Hazine)", piyasa: "Piyasa geliri" };

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function tl(n) { return Math.round(Number(n || 0)).toLocaleString("tr-TR") + " ₺"; }
  function kisa(n) { n = Number(n || 0); return n >= 1e6 ? (n / 1e6).toLocaleString("tr-TR", { maximumFractionDigits: 2 }) + " milyon ₺" : n >= 1e4 ? Math.round(n / 1e3).toLocaleString("tr-TR") + " bin ₺" : tl(n); }
  function yuzde(x, b) { return "%" + (Number(x || 0) * 100).toLocaleString("tr-TR", { maximumFractionDigits: b == null ? 0 : b }); }
  function el(id) { return document.getElementById(id); }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function sec(id, l, s) { return '<select id="' + id + '">' + l.map(function (x) { return '<option value="' + k(x[0]) + '"' + (String(x[0]) === String(s) ? " selected" : "") + ">" + k(x[1]) + "</option>"; }).join("") + "</select>"; }
  function cubuk(o, renk) { return '<div class="ytt-cubuk"><i style="width:' + Math.max(0, Math.min(100, Math.round(o * 100))) + "%" + (renk ? ";background:" + renk : "") + '"></i></div>'; }

  function stil() {
    if (el("yttStil")) return;
    var s = document.createElement("style"); s.id = "yttStil";
    s.textContent = ".ytt{color:#EEF4FF}.ytt-bas{border-radius:20px;padding:18px 16px;margin-bottom:14px;background:linear-gradient(130deg,#14394a,#1d2f57 60%,#2c2a5e);border:1px solid #7fd3c466}"
      + ".ytt-bas small{display:block;font-size:12px;letter-spacing:1.6px;color:#a6e9da;font-weight:800}.ytt-bas h2{margin:4px 0 2px;font-size:30px;font-weight:850;line-height:1.1;overflow-wrap:anywhere}.ytt-bas p{margin:4px 0 0;font-size:14.5px;line-height:1.5;color:#cfe0f2}"
      + ".ytt-uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin:12px 0}.ytt-uc div{background:#ffffff12;border-radius:12px;padding:11px 9px}.ytt-uc b{display:block;font-size:16px;font-weight:800;overflow-wrap:anywhere}.ytt-uc small{display:block;font-size:12.5px;color:#b9c9df;margin-top:3px}"
      + ".ytt-kart{background:#18213a;border:1px solid #2f3d63;border-radius:16px;padding:14px;margin-bottom:10px}.ytt-kart h3{margin:0;font-size:17px;overflow-wrap:anywhere}.ytt-kart p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:#b9c9df;overflow-wrap:anywhere}"
      + ".ytt-baslik{display:flex;justify-content:space-between;align-items:baseline;gap:10px;margin:18px 0 8px}.ytt-baslik b{font-size:18px}.ytt-baslik span{font-size:13px;color:#a9b8d3}"
      + ".ytt-tesis{display:flex;gap:12px;align-items:flex-start}.ytt-ik{flex:none;width:46px;height:46px;border-radius:13px;display:grid;place-items:center;font-size:24px;background:#ffffff10;border:1px solid #ffffff1c}"
      + ".ytt-tesis>div{flex:1;min-width:0}.ytt-kv{display:flex;justify-content:space-between;gap:10px;font-size:14px;margin:5px 0;color:#b9c9df}.ytt-kv b{color:#EEF4FF;text-align:right}"
      + ".ytt-cubuk{height:9px;border-radius:5px;background:#ffffff14;overflow:hidden;margin:6px 0}.ytt-cubuk i{display:block;height:100%;background:#72d2c4;border-radius:5px}"
      + ".ytt-dug{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}.ytt-dug .btn{width:auto;flex:1 1 130px;min-height:46px;margin:0}"
      + ".ytt-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.ytt-kutu{background:#18213a;border:1px solid #2f3d63;border-radius:15px;padding:12px;color:inherit;font:inherit;text-align:left;cursor:pointer;min-height:150px;display:flex;flex-direction:column;gap:3px}"
      + ".ytt-kutu.kapali{opacity:.55}.ytt-kutu b{font-size:15px;margin-top:4px;overflow-wrap:anywhere}.ytt-kutu em{font-style:normal;font-size:17px;font-weight:800;color:#9fe8d6}.ytt-kutu small{font-size:12.5px;color:#a9b8d3;line-height:1.4;overflow-wrap:anywhere}"
      + ".ytt-cip{display:inline-block;padding:3px 9px;border-radius:11px;background:#ffffff14;font-size:12px;font-weight:700;color:#9fe8d6;align-self:flex-start}.ytt-cip.u{color:#ffb0a0}.ytt-cip.s{color:#ffd480}"
      + ".ytt-not{font-size:14.5px;line-height:1.5;padding:11px 12px;border-radius:12px;background:#ffffff0d;margin:8px 0;overflow-wrap:anywhere}.ytt-not.u{background:#e8545426}"
      + ".ytt-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.ytt-form input,.ytt-form select,.ytt-form textarea{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px;color-scheme:dark}.ytt-form textarea{min-height:120px;line-height:1.5}.ytt-form .btn{margin-top:12px}"
      + "@media(max-width:350px){.ytt-izgara{grid-template-columns:minmax(0,1fr)}.ytt-uc b{font-size:14px}}";
    document.head.appendChild(s);
  }

  function durumAl(zorla) {
    if (!zorla && S.d && Date.now() - S.at < 60000 && (S.il == null || S.d.il === S.il)) return Promise.resolve(S.d);
    return API.rpc("tesis_durum", S.il ? { p_il: S.il } : {}).then(function (v) { S.d = v; S.at = Date.now(); if (S.il == null) S.il = v.il; return v; });
  }
  function yap(islem, veri, mesaj) {
    return API.rpc("tesis_islem", { p_islem: islem, p_veri: veri || {} }).then(function (r) {
      if (typeof modalKapat === "function") modalKapat();
      toast(typeof mesaj === "function" ? mesaj(r) : mesaj); S.at = 0; ciz(); return r;
    }, hata);
  }

  /* ---------- kartlar ---------- */
  function tesisKart(x, d) {
    var p = d.p || {}, omur = Number(x.omur || p.omur || 180), odenen = Number(x.bedel) + Number(x.prim), amorti = odenen > 0 ? x.toplam / odenen : 0;
    var hava = x.son_hava == null ? "" : " · dünkü verim " + yuzde(x.son_hava);
    var h = '<div class="ytt-kart"><div class="ytt-tesis"><span class="ytt-ik">' + (IKON[x.tip] || "🏗️") + "</span><div><h3>" + k(x.ad) + '</h3><p style="margin-top:2px">' + k(x.il) + " · " + KAYNAK[x.kaynak] + "</p>"
      + '<div class="ytt-kv"><span>Günlük ortalama</span><b>~' + tl(x.gunluk) + "</b></div>"
      + '<div class="ytt-kv"><span>Dün kasaya giren</span><b>' + tl(x.son_net) + hava + "</b></div>"
      + '<div class="ytt-kv"><span>Kasada bekleyen</span><b>' + tl(x.kasa) + " / " + tl(x.tavan) + "</b></div>" + cubuk(x.tavan > 0 ? x.kasa / x.tavan : 0, x.kasa >= x.tavan * 0.85 ? "#ffb27a" : null)
      + '<div class="ytt-kv"><span>Kendini ödeme</span><b>' + tl(x.toplam) + " / " + tl(odenen) + " (" + yuzde(Math.min(amorti, 9.99)) + ")</b></div>" + cubuk(amorti, "#8ea8ff")
      + '<div class="ytt-kv"><span>Ömür</span><b>' + x.uretim_gun + " / " + omur + " gün" + (x.uretim_gun >= omur ? " · verim yarıda" : "") + "</b></div>"
      + (x.son_not ? '<div class="ytt-not' + (/doldu|kapalı|çalışmadı|yetmedi/.test(x.son_not) ? " u" : "") + '">' + k(x.son_not) + "</div>" : "")
      + '<div class="ytt-dug">' + (x.kasa >= 1 ? '<button class="btn" onclick="yttTahsil(' + x.id + ')">Tahsil et</button>' : "")
      + (x.uretim_gun >= omur / 2 ? '<button class="btn ikinci" onclick="yttYenile(' + x.id + "," + x.yenile_bedel + ')">Yenile (' + kisa(x.yenile_bedel) + ")</button>" : "")
      + '<button class="btn ikinci" onclick="yttSok(' + x.id + "," + x.sokum + "," + x.kasa + ')">Sök, devlete sat</button></div></div></div></div>';
    return h;
  }
  function katalogKutu(t, d) {
    var kapali = t.pot <= 0, dolu = t.kap > 0 && t.dolu >= t.kap, rutbe = d.statu < t.statu, odenecek = Number(t.bedel) + Number(t.prim);
    var gun = t.tahmin > 0 ? Math.ceil(odenecek / t.tahmin) : null, cip;
    if (kapali) cip = '<span class="ytt-cip u">Bu ilde kurulamaz</span>';
    else if (dolu) cip = '<span class="ytt-cip u">Kapasite doldu</span>';
    else if (rutbe) cip = '<span class="ytt-cip s">' + k(t.statu_ad) + " rütbesi</span>";
    else cip = '<span class="ytt-cip">' + (gun ? "~" + gun + " günde kendini öder" : "") + "</span>";
    return '<button type="button" class="ytt-kutu' + (kapali || dolu ? " kapali" : "") + '" onclick="yttKur(\'' + t.kod + "')\">" + cip + "<b>" + (IKON[t.kod] || "") + " " + k(t.ad) + "</b><em>" + kisa(odenecek) + "</em>"
      + (kapali ? "" : "<small>Günde ~" + tl(t.tahmin) + " · ömür " + t.omur + " gün · ilde " + t.dolu + " / " + t.kap + " dolu" + (t.prim > 0 ? " · kapasite primi " + kisa(t.prim) : "") + "</small>") + "</button>";
  }

  function ciz() {
    stil();
    var kap = el("yttKap"); if (!kap) return;
    durumAl(false).then(function (d) {
      kap = el("yttKap"); if (!kap) return;
      if (!d.aktif && !d.yonetici) { kap.innerHTML = '<div class="ytt-kart"><h3>Yakında</h3><p>Yatırım tesisleri hazırlanıyor. Oyuncuların çoğu uygulamanın yeni sürümüne geçince kendiliğinden açılacak.</p></div>'; return; }
      var l = d.tesislerim || [], top = 0, gunluk = 0;
      l.forEach(function (x) { top += Number(x.kasa || 0); gunluk += Number(x.gunluk || 0); });
      var h = "";
      if (!d.aktif) h += '<div class="ytt-not u">Sektör oyunculara henüz kapalı; yalnız yönetici görüyor.<br><button class="btn" style="margin-top:8px" onclick="yttYonetAc()">Herkese şimdi aç</button></div>';
      h += '<div class="ytt-bas"><small>BİR KEZ KUR · HER GÜN KAZAN</small><h2>' + tl(top) + "</h2><p>Tesis kasalarında bekleyen gelir</p>"
        + '<div class="ytt-uc"><div><b>~' + kisa(gunluk) + "</b><small>günlük gelir</small></div><div><b>" + l.length + " / " + d.hak + "</b><small>tesis hakkın</small></div><div><b>" + yuzde(d.kademe) + "</b><small>verim kademen</small></div></div>"
        + (top >= 1 ? '<button class="btn" onclick="yttTahsil(null)">Hepsini tahsil et</button>' : "") + "</div>";
      // tarife
      var tr = '<p>Enerji tesisleri (güneş, rüzgâr, HES, jeotermal, biyogaz) elektriği devlete satar. Alım tarifesi şu an <b style="color:#EEF4FF">' + yuzde(d.tarife) + "</b>"
        + (d.tarife_kim ? " · son kararı veren " + k(d.tarife_kim) : "") + ". Tarifeyi ilgili bakan (" + k(d.tarife_makam) + ") ya da Cumhurbaşkanı belirler.</p>";
      if (!d.garanti) tr += '<div class="ytt-not u">Hazine tabanın altında: alım garantisi askıda, elektrik piyasa fiyatından (' + yuzde(d.p.piyasa_orani) + ") satılıyor.</div>";
      if (d.dun && Number(d.dun.olcek) < 1) tr += '<div class="ytt-not u">Dün alım garantisi bütçesi yetmedi; ödemeler ' + yuzde(d.dun.olcek) + " yapıldı.</div>";
      if (d.tarife_yetkili) tr += '<button class="btn ikinci" onclick="yttTarife()">Alım tarifesini değiştir</button>';
      h += '<div class="ytt-kart"><h3>⚡ Alım tarifesi</h3>' + tr + "</div>";
      // tesislerim
      h += '<div class="ytt-baslik"><b>Tesislerim</b><span>' + l.length + " tesis</span></div>";
      h += l.length ? l.map(function (x) { return tesisKart(x, d); }).join("") : '<div class="ytt-kart"><p>Henüz tesisin yok. Aşağıdan bir il seç ve ilk tesisini kur.</p></div>';
      // kur
      h += '<div class="ytt-baslik"><b>Yeni tesis kur</b><span>' + k(d.statu_ad) + "</span></div>";
      h += '<div class="ytt-form" style="margin-bottom:10px"><label for="yttIl">Hangi ilde?</label>' + sec("yttIl", (d.iller || []).map(function (x) { return [x.id, x.ad]; }), d.il) + "</div>";
      if (!d.hesap_gun_ok) h += '<div class="ytt-not u">Tesis kurmak için hesabının en az ' + d.p.hesap_gun + " günlük olması gerekir.</div>";
      if (d.hak === 0) h += '<div class="ytt-not u">Tesis kurmak için en az Vatandaş rütbesi (10 kıdem) gerekir.</div>';
      h += '<div class="ytt-izgara">' + (d.katalog || []).map(function (t) { return katalogKutu(t, d); }).join("") + "</div>";
      // nasıl
      h += '<div class="ytt-kart" style="margin-top:12px"><h3>Nasıl çalışır?</h3><p>• Gelir her akşam 21.00\'de tesisin kasasına girer. Kasa en çok ' + d.p.kasa_gun + " günlük geliri tutar; fazlası yanar, haftada bir tahsil etmen yeter.<br>"
        + "• Gösterilen gelirler %" + Math.round(d.p.stopaj * 100) + " stopaj düşülmüş nettir. Güneş, rüzgâr ve HES havaya ve mevsime göre oynar; jeotermal ve depo istikrarlıdır.<br>"
        + "• Ne kadar çok tesise para bağlarsan ek tesisin verimi o kadar düşer: ilk " + kisa(d.p.d1) + " tam, " + kisa(d.p.d2) + "'a kadar %" + Math.round(d.p.k2 * 100) + ", " + kisa(d.p.d3) + "'a kadar %" + Math.round(d.p.k3 * 100) + ", üstü %" + Math.round(d.p.k4 * 100) + ". Aktif şirket her zaman daha çok kazandırır.<br>"
        + "• Her ilde her türden sınırlı tesis kurulabilir. İl doldukça kapasite primi eklenir; prim gelir getirmez.<br>"
        + "• Her tesisin bir ömrü var (küçüklerde 180, büyüklerde 365–480 üretim günü); sonra verimi yarıya iner. Büyük tesis kendini daha geç öder ama daha uzun kazandırır. Yenileme kurulum bedelinin %" + Math.round(d.p.yenile * 100) + "'u. İstersen söküp devlete satabilirsin.</p></div>";
      kap.innerHTML = h;
      var s = el("yttIl"); if (s) s.onchange = function () { S.il = Number(s.value); S.at = 0; ciz(); };
    }, function (err) { var kp = el("yttKap"); if (kp) kp.innerHTML = '<div class="ytt-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }

  /* ---------- eylemler ---------- */
  window.yttTahsil = function (id) { yap("tahsil", id ? { tesis: id } : {}, function (r) { return tl(r && r.tutar) + " cüzdanına geçti."; }); };
  window.yttYenile = function (id, bedel) {
    onayla("Tesisi yenile", "Yenileme " + tl(bedel) + " tutar. Tesisin ömrü baştan başlar ve verimi tam olur.", "Yenile").then(function (e) { if (e) yap("yenile", { tesis: id }, "Tesis yenilendi."); });
  };
  window.yttSok = function (id, sokum, kasa) {
    onayla("Tesisi sök, devlete sat", "Devlet kalan ömre göre " + tl(sokum) + " öder" + (kasa >= 1 ? "; kasadaki " + tl(kasa) + " de cüzdanına geçer" : "") + ". Tesis kapanır, ildeki yeri boşalır. Bu işlem geri alınmaz.", "Sök ve sat").then(function (e) { if (e) yap("sok", { tesis: id }, "Tesis söküldü."); });
  };
  window.yttKur = function (kod) {
    var d = S.d, t = (d.katalog || []).filter(function (x) { return x.kod === kod; })[0]; if (!t) return;
    var il = (d.iller || []).filter(function (x) { return x.id === d.il; })[0], ilad = il ? il.ad : "";
    if (t.pot <= 0) return toast(ilad + " bu tesis için uygun değil. Başka bir il seç.", true);
    if (t.kap > 0 && t.dolu >= t.kap) return toast(ilad + " ilinde bu türün kapasitesi doldu. Başka bir il seç.", true);
    var odenecek = Number(t.bedel) + Number(t.prim), gun = t.tahmin > 0 ? Math.ceil(odenecek / t.tahmin) : null;
    modal('<div class="ytt-form"><h3>' + (IKON[t.kod] || "") + " " + k(t.ad) + " · " + k(ilad) + '</h3><p class="alt">' + k(t.aciklama) + "</p>"
      + '<div class="ytt-kv"><span>Kurulum bedeli</span><b>' + tl(t.bedel) + "</b></div>"
      + (t.prim > 0 ? '<div class="ytt-kv"><span>Kapasite primi (ilde ' + t.dolu + " / " + t.kap + " dolu)</span><b>" + tl(t.prim) + "</b></div>" : "")
      + '<div class="ytt-kv"><span>Toplam ödeyeceğin</span><b>' + tl(odenecek) + "</b></div>"
      + '<div class="ytt-kv"><span>Bugünkü koşullarla günlük net</span><b>~' + tl(t.tahmin) + "</b></div>"
      + '<div class="ytt-kv"><span>Kendini ödeme süresi</span><b>' + (gun ? "~" + gun + " gün" : "–") + "</b></div>"
      + '<div class="ytt-kv"><span>Ömür</span><b>' + t.omur + " gün</b></div>"
      + '<div class="ytt-kv"><span>Ömür boyunca toplam (tahmini)</span><b>~' + kisa(t.tahmin * t.omur) + "</b></div>"
      + '<div class="ytt-kv"><span>Gelir kaynağı</span><b>' + KAYNAK[t.kaynak] + "</b></div>"
      + '<div class="ytt-not">Tahmin kesin değildir: ' + (t.degisken >= 0.1 ? "hava ve mevsim geliri her gün oynatır" : "gelir istikrarlıdır") + (t.kaynak === "hazine" ? "; devletin alım tarifesi değişirse gelir de değişir" : "") + (t.kod === "maden" ? "; ocak denetimde ya da ilde halk eylemi %100'e ulaşınca durur" : "") + ". Kurulum bedeli geri alınmaz.</div>"
      + '<button class="btn" id="yttTamam">' + tl(odenecek) + " öde, kur</button><button class=\"btn ikinci\" onclick=\"modalKapat()\">Vazgeç</button></div>");
    el("yttTamam").onclick = function () { el("yttTamam").disabled = true; yap("kur", { tip: kod, il: d.il }, "Tesis kuruldu. İlk gelir akşam 21.00'de kasaya girer.").then(null, function () { var b = el("yttTamam"); if (b) b.disabled = false; }); };
  };
  window.yttTarife = function () {
    var d = S.d, p = d.p;
    modal('<div class="ytt-form"><h3>Yenilenebilir enerji alım tarifesi</h3><p class="alt">Şu an ' + yuzde(d.tarife) + ". " + yuzde(p.tarife_min) + "–" + yuzde(p.tarife_max) + " arasında, bir seferde en çok " + Math.round(p.tarife_adim * 100) + " puan, " + p.tarife_ara_gun + " günde bir değiştirilebilir. Yüksek tarife yatırımcıyı çeker ama Hazine'den daha çok para çıkar; karar haber olur ve bütün enerji tesisi sahiplerine bildirilir.</p>"
      + '<label for="yttOran">Yeni tarife (%)</label><input id="yttOran" type="number" inputmode="numeric" min="' + Math.round(p.tarife_min * 100) + '" max="' + Math.round(p.tarife_max * 100) + '" value="' + Math.round(d.tarife * 100) + '">'
      + '<label for="yttGer">Gerekçe (30–600 karakter)</label><textarea id="yttGer" maxlength="600"></textarea><button class="btn" id="yttTamam">Tarifeyi belirle</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("yttTamam").onclick = function () { yap("tarife", { oran: Number(el("yttOran").value) / 100, gerekce: el("yttGer").value }, "Tarife güncellendi."); };
  };
  window.yttYonetAc = function () { onayla("Yatırım tesislerini aç", "Bütün oyunculara açılır. Geri kapatmak için sunucu ayarı gerekir.", "Aç").then(function (e) { if (e) yap("yonet_ac", {}, "Yatırım tesisleri açıldı."); }); };

  window.yatirimTesisleriEkrani = function () { stil(); iskelet("Yatırım Tesisleri", '<div class="ytt" id="yttKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); ciz(); };
  window.yatirimTesisleriAc = function () { ekranAc(window.yatirimTesisleriEkrani); };
  /* Menü karosu yalnız sektör açıkken (ya da yöneticiye) görünür */
  window.yatirimTesisleriAcik = function () {
    try { if (typeof API !== "undefined" && API && typeof D !== "undefined" && D && D.durum) durumAl(false).then(function () {}, function () {}); } catch (_) {}
    return !!(S.d && (S.d.aktif || S.d.yonetici));
  };
  setTimeout(function tazele() { try { window.yatirimTesisleriAcik(); } catch (_) {} if (!S.d) setTimeout(tazele, 15000); }, 8000);
})();
