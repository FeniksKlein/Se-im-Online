/* 09.12.2026 · HAYIR ESERLERİ: çeşme, kütüphane, aşevi, sağlık ocağı, okul, yurt, cami, anıt eser.
   Arka uç: sql/zz_20261209_hayir_eserleri.sql (hayir_il, hayir_yaptir, hayir_kampanya_ac, hayir_katki, hayir_eser_detay,
   hayir_vitrin, hayir_fahri_ver). Girişler: il ekranının başlığındaki kalıcı "Hayır eserleri" şeridi, Menü › Hayat ve para,
   Ekonomi › Piyasalar. Sohbet rozeti: magaza_rozetler 'he:' / 'ha' belirteçleri. Sınıf öneki hy-.
   Bütün fiyat, kontenjan, yetki ve para denetimi sunucudadır. */
(function () {
  "use strict";
  if (window.SO_HAYIR_ESER_V1) return;
  window.SO_HAYIR_ESER_V1 = true;

  var S = { il: null, d: null };

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function tl(n) { return Math.round(Number(n || 0)).toLocaleString("tr-TR") + " ₺"; }
  function kisa(n) { n = Number(n || 0); return n >= 1e6 ? (n / 1e6).toLocaleString("tr-TR", { maximumFractionDigits: 2 }) + " milyon ₺" : n >= 1e4 ? Math.round(n / 1e3).toLocaleString("tr-TR") + " bin ₺" : tl(n); }
  function el(id) { return document.getElementById(id); }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function tarihYaz(z) { try { return new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "long", year: "numeric" }); } catch (_) { return ""; } }
  function kalanYaz(z) {
    var ms = new Date(z).getTime() - Date.now(); if (!(ms > 0)) return "süre doldu";
    var g = Math.floor(ms / 864e5), s = Math.floor(ms % 864e5 / 36e5);
    return g > 0 ? g + " gün " + s + " saat kaldı" : s + " saat kaldı";
  }
  function saatYaz(z) { try { return new Date(z).toLocaleString("tr-TR", { day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); } catch (_) { return ""; } }
  function torenSatir(t) {
    var canli = t.durum === "canli";
    return '<div class="hy-eser" onclick="hayirTorenAc(' + t.id + ')"><span class="hy-ik">🎀</span><div><b>' + k(t.eser) + "</b><small>" + (canli ? '<span class="hy-canli">CANLI</span> ' : "") + k(t.il_ad || "") + (t.il_ad ? " · " : "") + (canli ? "şimdi sürüyor" : k(saatYaz(t.bas))) + (t.katilimci ? " · " + t.katilimci + " katılımcı" : "") + "</small></div></div>";
  }
  function benimIl() { try { return D.durum.profil.il_id; } catch (_) { return 34; } }
  function iller() { try { return VERI.iller.slice().sort(function (a, b) { return a.ad.localeCompare(b.ad, "tr"); }); } catch (_) { return []; } }
  function oyuncuLink(kad, ad) { return kad ? '<b class="hy-link" onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(kad).replace(/'/g, "%27") + '\'))">' + k(ad || kad) + "</b>" : "<b>" + k(ad || "") + "</b>"; }

  function stil() {
    if (el("hyStil")) return;
    var s = document.createElement("style"); s.id = "hyStil";
    s.textContent = ".hy{color:#EEF4FF}.hy-bas{border-radius:20px;padding:18px 16px;margin-bottom:14px;background:linear-gradient(130deg,#3b2a12,#2b2546 62%,#17324a);border:1px solid #e8c77a55}"
      + ".hy-bas small{display:block;font-size:12px;letter-spacing:1.6px;color:#f2d79b;font-weight:800}.hy-bas h2{margin:4px 0 2px;font-size:28px;font-weight:850;line-height:1.15;overflow-wrap:anywhere}.hy-bas p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:#e2dccd}"
      + ".hy-uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin:12px 0 0}.hy-uc div{background:#ffffff12;border-radius:12px;padding:10px 9px}.hy-uc b{display:block;font-size:15.5px;font-weight:800;overflow-wrap:anywhere}.hy-uc small{display:block;font-size:12.5px;color:#d6cdb8;margin-top:3px;letter-spacing:0}"
      + ".hy-kart{background:#18213a;border:1px solid #2f3d63;border-radius:16px;padding:14px;margin-bottom:10px}.hy-kart h3{margin:0;font-size:17px;overflow-wrap:anywhere}.hy-kart p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:#b9c9df;overflow-wrap:anywhere}"
      + ".hy-baslik{display:flex;justify-content:space-between;align-items:baseline;gap:10px;margin:18px 0 8px}.hy-baslik b{font-size:18px}.hy-baslik span{font-size:13px;color:#a9b8d3;text-align:right}"
      + ".hy-eser{display:flex;gap:12px;align-items:center;padding:11px 0;border-top:1px solid #ffffff12;cursor:pointer}.hy-eser:first-child{border-top:0}.hy-ik{flex:none;width:46px;height:46px;border-radius:13px;display:grid;place-items:center;font-size:24px;background:#f2d79b1c;border:1px solid #f2d79b40}"
      + ".hy-eser>div{flex:1;min-width:0}.hy-eser b{display:block;font-size:15.5px;overflow-wrap:anywhere}.hy-eser small{display:block;font-size:13px;color:#a9b8d3;margin-top:2px;line-height:1.4}"
      + ".hy-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.hy-kutu{background:#18213a;border:1px solid #2f3d63;border-radius:15px;padding:12px;color:inherit;font:inherit;text-align:left;cursor:pointer;min-height:156px;display:flex;flex-direction:column;gap:4px}"
      + ".hy-kutu.kapali{opacity:.55}.hy-kutu .s{font-size:26px}.hy-kutu b{font-size:15px;overflow-wrap:anywhere}.hy-kutu em{font-style:normal;font-size:17px;font-weight:800;color:#f2d79b}.hy-kutu small{font-size:12.5px;color:#a9b8d3;line-height:1.4;overflow-wrap:anywhere}"
      + ".hy-cip{display:inline-block;padding:3px 9px;border-radius:11px;background:#ffffff14;font-size:12px;font-weight:700;color:#f2d79b;align-self:flex-start}.hy-cip.u{color:#ffb0a0}.hy-cip.y{color:#9fe8d6}"
      + ".hy-cubuk{height:10px;border-radius:5px;background:#ffffff14;overflow:hidden;margin:8px 0}.hy-cubuk i{display:block;height:100%;background:linear-gradient(90deg,#e8c77a,#f5e1a8);border-radius:5px}"
      + ".hy-kv{display:flex;justify-content:space-between;gap:10px;font-size:14px;margin:6px 0;color:#b9c9df}.hy-kv b{color:#EEF4FF;text-align:right}"
      + ".hy-not{font-size:14.5px;line-height:1.5;padding:11px 12px;border-radius:12px;background:#ffffff0d;margin:8px 0;overflow-wrap:anywhere}.hy-not.u{background:#e8545426}"
      + ".hy-dug{display:flex;flex-wrap:wrap;gap:8px;margin-top:10px}.hy-dug .btn{width:auto;flex:1 1 140px;min-height:46px;margin:0}"
      + ".hy-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.hy-form input,.hy-form select{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px;color-scheme:dark}.hy-form .btn{margin-top:12px}"
      + ".hy-link{cursor:pointer;text-decoration:underline;text-decoration-color:#ffffff40;text-underline-offset:3px}"
      /* il başlığı şeridi */
      + ".hy-serit{margin:10px 0 4px;padding:10px 12px;border-radius:14px;background:linear-gradient(120deg,#3b2a1299,#2b254699);border:1px solid #e8c77a55;cursor:pointer}"
      + ".hy-serit small{display:block;font-size:11.5px;letter-spacing:1.4px;color:#f2d79b;font-weight:800;margin-bottom:5px}.hy-serit-ic{display:flex;flex-wrap:wrap;gap:6px}"
      + ".hy-serit-ic span{display:inline-flex;align-items:center;gap:5px;padding:4px 9px;border-radius:10px;background:#ffffff12;font-size:13px;font-weight:650;line-height:1.3;max-width:100%;overflow-wrap:anywhere}"
      + ".hy-serit-bos{font-size:13.5px;color:#d6cdb8}"
      /* sohbet rozeti */
      + ".hy-rz{display:inline-block;margin-left:4px;padding:1px 7px;border-radius:9px;font-size:11px;font-weight:750;line-height:1.5;vertical-align:1px;background:#e8c77a26;color:#f2d79b;border:1px solid #e8c77a55;white-space:nowrap}"
      + ".hy-rz.ay{background:#b48cff26;color:#e2cfff;border-color:#b48cff66}"
      + ".hy-canli{display:inline-block;padding:1px 7px;border-radius:8px;background:#e5484d;color:#fff;font-size:11px;font-weight:800;letter-spacing:.5px}"
      + ".hy-prot{display:flex;flex-direction:column;gap:6px}.hy-prot div{display:flex;justify-content:space-between;gap:10px;font-size:14.5px;padding:8px 10px;border-radius:10px;background:#ffffff0a}.hy-prot small{color:#f2d79b;font-weight:700;text-align:right;flex:none;max-width:48%}"
      + ".hy-soz{padding:12px;border-radius:14px;background:#ffffff0a;margin-bottom:8px}.hy-soz.bagisci{background:linear-gradient(120deg,#3b2a1266,#2b254666);border:1px solid #e8c77a44}"
      + ".hy-soz .ust{display:flex;justify-content:space-between;gap:8px;font-size:13px;color:#a9b8d3;margin-bottom:6px}.hy-soz .ust b{color:#EEF4FF}.hy-soz p{margin:0;font-size:15px;line-height:1.55;white-space:pre-wrap;overflow-wrap:anywhere}"
      + ".hy-tp{display:flex;gap:6px;margin-top:8px;flex-wrap:wrap}.hy-tp button{min-height:40px;padding:6px 12px;border-radius:20px;border:1px solid #ffffff22;background:#ffffff0d;color:inherit;font:inherit;font-size:14px;cursor:pointer}.hy-tp button.on{background:#e8c77a33;border-color:#e8c77a88}"
      + ".hy-form textarea{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:120px;line-height:1.5;color-scheme:dark}"
      + ".hy-kurdele{font-size:17px!important}"
      + ".hy-tr-ey{display:flex;flex-direction:column;gap:8px;margin-bottom:6px}.hy-tr-ey .btn{width:100%;margin:0;min-height:48px;flex:none}.hy-tr-ey .hy-not{margin:0}"
      + "@media(max-width:350px){.hy-izgara{grid-template-columns:minmax(0,1fr)}.hy-uc b{font-size:14px}}";
    document.head.appendChild(s);
  }

  /* ---------- il başlığı şeridi ---------- */
  function seritHtml(d) {
    var l = d.eserler || [];
    var ic = l.length
      ? l.slice(0, 8).map(function (x) { return "<span>" + k(x.simge) + " " + k(x.ad) + (x.ulke_sinir ? " #" + x.ulke_sira : "") + "</span>"; }).join("")
        + (l.length > 8 ? "<span>+" + (l.length - 8) + " eser</span>" : "")
      : '<div class="hy-serit-bos">Bu ilde henüz hayır eseri yok. İlk eseri yaptıranın adı burada kalıcı olarak görünür.</div>';
    var tr = (d.torenler || [])[0];
    var toren = tr ? '<div class="hy-serit-bos" style="margin-top:6px">🎀 ' + (tr.durum === "canli" ? "<b>Açılış töreni şu an canlı</b>" : "Açılış töreni: " + k(saatYaz(tr.bas))) + " · " + k(tr.eser) + "</div>" : "";
    var fahri = (d.fahri || []).length ? '<div class="hy-serit-bos" style="margin-top:6px">🏅 Fahri hemşehriler: ' + d.fahri.map(function (f) { return k(f.ad); }).join(", ") + "</div>" : "";
    return '<div class="hy-serit" id="hySerit" role="button" tabindex="0" onclick="hayirEserleriAc(' + d.il + ')"><small>HAYIR ESERLERİ' + (l.length ? " · " + l.length : "") + "</small><div class=\"hy-serit-ic\">" + ic + "</div>" + toren + fahri + "</div>";
  }
  function ilDetaySar() {
    if (typeof window.ilDetay !== "function" || window.ilDetay._hy) return;
    var once = window.ilDetay;
    var yeni = async function (id) {
      var r = await once.apply(this, arguments);
      try {
        stil();
        var d = await API.rpc("hayir_il", { p_il: Number(id) });
        var m = document.querySelector("#modal .modal"); if (!m || el("hySerit")) return r;
        var alt = m.querySelector("h3 + .alt") || m.querySelector("h3");
        if (alt) alt.insertAdjacentHTML("afterend", seritHtml(d));
      } catch (_) { /* eski sunucu: şerit yok */ }
      return r;
    };
    yeni._hy = true;
    window.ilDetay = yeni; try { ilDetay = yeni; } catch (_) {}
  }
  ilDetaySar(); setTimeout(ilDetaySar, 3000);

  /* ---------- sohbet rozeti ---------- */
  function rozetSar() {
    if (typeof window.M2_ROZET === "function" && window.M2_ROZET._hy) return;
    var once = window.M2_ROZET;
    var yeni = function (l, kad) {
      var h = typeof once === "function" ? once.apply(this, arguments) : "";
      if (!l || !l.length) return h;
      var he = l.filter(function (x) { return x.indexOf("he:") === 0; })[0];
      if (he) h += '<span class="hy-rz" title="Hayır eseri sahibi">' + k(he.slice(3)) + "</span>";
      if (l.indexOf("ha") >= 0) h += '<span class="hy-rz ay" title="Geçen ayın en çok bağış yapanı">👑 Ayın Hayırseveri</span>';
      return h;
    };
    yeni._hy = true; window.M2_ROZET = yeni;
  }
  stil(); rozetSar(); setTimeout(rozetSar, 4000);

  /* ---------- ana ekran ---------- */
  function yukle(il) {
    S.il = il || S.il || benimIl();
    return API.rpc("hayir_il", { p_il: S.il }).then(function (d) { S.d = d; return d; });
  }
  function eserSatir(x) {
    var sira = x.ulke_sinir ? "Türkiye'nin " + x.ulke_sira + ". anıt eseri" : "İlin " + x.il_sira + ". " + String(x.tur_ad).toLocaleLowerCase("tr-TR") + " eseri";
    return '<div class="hy-eser" onclick="hayirEserDetay(' + x.id + ')"><span class="hy-ik">' + k(x.simge) + "</span><div><b>" + k(x.ad) + "</b><small>" + k(sira) + " · " + tarihYaz(x.zaman) + (x.ortak ? " · ortak kampanya" : "") + "</small></div></div>";
  }
  function kampanyaKart(c) {
    var o = c.hedef > 0 ? c.toplanan / c.hedef : 0;
    return '<div class="hy-kart"><h3>' + k(c.simge) + " " + k(c.tur_ad) + " kampanyası</h3><p>Açan: " + oyuncuLink(c.acan_kad, c.acan) + " · " + c.katilimci + " katılımcı · " + kalanYaz(c.bitis) + "</p>"
      + '<div class="hy-cubuk"><i style="width:' + Math.max(2, Math.min(100, Math.round(o * 100))) + '%"></i></div>'
      + '<div class="hy-kv"><span>Toplanan</span><b>' + tl(c.toplanan) + " / " + tl(c.hedef) + "</b></div>"
      + (c.benim > 0 ? '<div class="hy-kv"><span>Senin katkın</span><b>' + tl(c.benim) + "</b></div>" : "")
      + '<div class="hy-dug"><button class="btn" onclick="hayirKatki(' + c.id + "," + Math.max(0, c.hedef - c.toplanan) + ')">Katkı yap</button></div></div>';
  }
  function turKutu(t, d) {
    var dolu = t.dolu >= t.kontenjan, ulkeDolu = t.ulke_sinir != null && t.ulke_dolu >= t.ulke_sinir, kapali = dolu || ulkeDolu, cip;
    if (ulkeDolu) cip = '<span class="hy-cip u">Türkiye kontenjanı doldu</span>';
    else if (dolu) cip = '<span class="hy-cip u">Bu ilde yer kalmadı</span>';
    else if (t.ulke_sinir != null) cip = '<span class="hy-cip">Türkiye\'de ' + (t.ulke_sinir - t.ulke_dolu) + " / " + t.ulke_sinir + " yer</span>";
    else cip = '<span class="hy-cip y">İlde ' + (t.kontenjan - t.dolu) + " / " + t.kontenjan + " yer</span>";
    return '<button type="button" class="hy-kutu' + (kapali ? " kapali" : "") + '" onclick="hayirTurSec(\'' + t.kod + "')\">" + cip + '<span class="s">' + k(t.simge) + "</span><b>" + k(t.ad) + "</b><em>" + kisa(t.fiyat) + "</em>"
      + "<small>" + (t.vergi === "tam" ? "Bağışın tamamı vergiden düşer" : "Kazancın %5'i sınırıyla vergiden düşer") + " · il satışlarına +%" + (Number(t.etki) * 100).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + "</small></button>";
  }
  function ciz() {
    var kap = el("hyKap"); if (!kap) return;
    yukle(S.il).then(function (d) {
      var ben = d.ben || {}, vergiKalan = Number(ben.vergi_tam || 0) + Number(ben.vergi_yuzde5 || 0);
      var h = '<div class="hy-bas"><small>HAYIR ESERLERİ</small><h2>' + k(d.ad) + "</h2><p>Yaptırdığın eser ilin başlığında adınla kalıcı olarak görünür, hesabına rozet işlenir. Para kimseye geçmez; eser ilin ekonomisini canlandırır.</p>"
        + '<div class="hy-uc"><div><b>' + (d.eserler || []).length + "</b><small>ilde eser</small></div><div><b>+%" + (Number(d.etki) * 100).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + "</b><small>il satışlarına etki</small></div><div><b>×" + Number(d.carpan).toLocaleString("tr-TR") + "</b><small>il fiyat çarpanı</small></div></div></div>";
      h += '<div class="hy-form" style="margin-bottom:6px"><label for="hyIl">Hangi il?</label><select id="hyIl">' + iller().map(function (i) { return '<option value="' + i.id + '"' + (i.id === d.il ? " selected" : "") + ">" + k(i.ad) + "</option>"; }).join("") + "</select></div>";
      h += '<div id="hyTorenler"></div>';
      // eserler
      h += '<div class="hy-baslik"><b>İlin eserleri</b><span>' + (d.eserler || []).length + " eser</span></div>";
      h += '<div class="hy-kart">' + ((d.eserler || []).length ? d.eserler.map(eserSatir).join("") : "<p>Bu ilde henüz hayır eseri yok. İlk eseri yaptıran sen ol; adın il başlığında kalıcı olarak yer alsın.</p>") + "</div>";
      if ((d.fahri || []).length) h += '<div class="hy-kart"><h3>🏅 Fahri hemşehriler</h3><p>' + d.fahri.map(function (f) { return oyuncuLink(f.kad, f.ad); }).join(", ") + "</p></div>";
      // kampanyalar
      if ((d.kampanyalar || []).length) h += '<div class="hy-baslik"><b>Açık kampanyalar</b><span>en az 10.000 ₺ ile katıl</span></div>' + d.kampanyalar.map(kampanyaKart).join("");
      // yaptır
      h += '<div class="hy-baslik"><b>Eser yaptır</b><span>Cüzdan: ' + tl(ben.para) + "</span></div>";
      h += '<div class="hy-izgara">' + (d.turler || []).map(function (t) { return turKutu(t, d); }).join("") + "</div>";
      // benim
      h += '<div class="hy-kart" style="margin-top:12px"><h3>Senin hayır karnen</h3>'
        + '<div class="hy-kv"><span>Toplam bağışın</span><b>' + tl(ben.toplam) + "</b></div>"
        + '<div class="hy-kv"><span>Kullanılmamış vergi indirimi</span><b>' + tl(vergiKalan) + "</b></div>"
        + '<div class="hy-kv"><span>Şirketlerine dönen vergi</span><b>' + tl(ben.vergi_iade) + "</b></div>"
        + "<p>Vergi indirimi, ana ortağı olduğun şirketlerin kurumlar vergisinden düşer; iade 10 dakikada bir şirket kasasına geçer. Toplam bağışın 1 milyon ₺'yi aşınca 🤲 Hayırsever, 10 milyon ₺'yi aşınca 🌟 Büyük Hayırsever rozeti alırsın.</p></div>";
      if (d.bel) h += '<div class="hy-kart"><h3>Belediye başkanı: fahri hemşehrilik</h3><p>Bu ilde sağlık ocağı ya da daha büyük bir esere imza atan hayırseverlere fahri hemşehrilik unvanı verebilirsin.</p><div class="hy-dug"><button class="btn ikinci" onclick="hayirFahri(' + d.il + ')">Unvan ver</button></div></div>';
      h += '<div class="hy-dug"><button class="btn altin" onclick="hayirVitrinAc()">Türkiye hayır vitrini</button></div>';
      h += '<div class="hy-kart" style="margin-top:12px"><h3>Nasıl işler?</h3><p>• Tek başına yaptırabilir ya da ortak kampanya açabilirsin. Kampanyayı açan hedefin en az %10\'unu koyar; süre 7 gün (okul, yurt, cami ve anıt eserde 14 gün). Hedefe ulaşmazsa bütün katkılar iade edilir.<br>'
        + "• Ortak eser, en çok katkı verenin adını ve rozetini alır; toplamın en az %10'unu verenler katkı rozeti kazanır.<br>"
        + "• Her ilde her türden sınırlı yer var: cami ve yurt 1, okul en çok 2. Anıt eser Türkiye genelinde yalnız 10 tane; numarası rozette yazar.<br>"
        + "• Okul, sağlık ocağı, yurt ve anıt eser bağışının tamamı; cami, kütüphane, çeşme ve aşevi bağışı kazancın %5'i sınırıyla şirketlerinin kurumlar vergisinden düşer.<br>"
        + "• Eser oya etki etmez ve kıdem kazandırmaz; adın, rozetin ve ilin ekonomisine katkın kalır.</p></div>";
      kap.innerHTML = h;
      var s = el("hyIl"); if (s) s.onchange = function () { S.il = Number(s.value); ciz(); };
      API.rpc("hayir_torenler").then(function (l) {
        var b = el("hyTorenler"); if (!b || !l || !l.length) return;
        b.innerHTML = '<div class="hy-baslik"><b>🎀 Açılış törenleri</b><span>Türkiye geneli</span></div><div class="hy-kart">' + l.slice(0, 8).map(torenSatir).join("") + "</div>";
      }, function () {});
    }, function (err) { kap.innerHTML = '<div class="hy-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }

  /* ---------- eylemler ---------- */
  function sonuc(p, mesaj) {
    return p.then(function (r) { if (typeof modalKapat === "function") modalKapat(); toast(mesaj); if (r && r.il) S.d = r; ciz(); try { durumYenile(); } catch (_) {} return r; }, function (err) { hata(err); throw err; });
  }
  window.hayirTurSec = function (kod) {
    var d = S.d; if (!d) return;
    var t = (d.turler || []).filter(function (x) { return x.kod === kod; })[0]; if (!t) return;
    if (t.ulke_sinir != null && t.ulke_dolu >= t.ulke_sinir) return toast("Türkiye genelindeki " + t.ulke_sinir + " anıt eserin hepsi yapıldı ya da kampanyada.", true);
    if (t.dolu >= t.kontenjan) return toast(d.ad + " ilinde " + t.ad.toLocaleLowerCase("tr-TR") + " için yer kalmadı. Başka bir il seç.", true);
    var asg = Math.round(t.fiyat * 0.10), tasarruf = t.vergi === "tam" ? t.fiyat * 0.25 : null;
    var m = modal('<div class="hy-form"><h3 style="font-size:20px;font-weight:800">' + k(t.simge) + " " + k(t.ad) + " · " + k(d.ad) + "</h3>"
      + '<div class="hy-kv"><span>Bedel</span><b>' + tl(t.fiyat) + "</b></div>"
      + '<div class="hy-kv"><span>Rozet</span><b>' + k(t.simge) + " " + k(t.rozet) + "</b></div>"
      + '<div class="hy-kv"><span>İl satışlarına etki</span><b>+%' + (Number(t.etki) * 100).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + "</b></div>"
      + '<div class="hy-kv"><span>Vergi indirimi</span><b>' + (t.vergi === "tam" ? "Tamamı (şirketlerinde ~" + kisa(tasarruf) + " daha az vergi)" : "Kazancın %5'i sınırıyla") + "</b></div>"
      + '<div class="hy-kv"><span>Yer</span><b>' + (t.ulke_sinir != null ? "Türkiye'de " + (t.ulke_sinir - t.ulke_dolu) + " / " + t.ulke_sinir : "İlde " + (t.kontenjan - t.dolu) + " / " + t.kontenjan) + "</b></div>"
      + '<div class="hy-not">Eser adı: <b>' + k((D.durum && D.durum.profil && (D.durum.profil.ad_soyad || D.durum.profil.kad)) || "Adın") + " …</b>. Para geri alınmaz; eser kalıcıdır.</div>"
      + '<button class="btn altin" id="hyTek">' + tl(t.fiyat) + " öde, tek başına yaptır</button>"
      + '<label for="hyIlk">Ya da ortak kampanya aç (en az ' + tl(asg) + ", " + t.kampanya_gun + " gün)</label>"
      + '<input id="hyIlk" type="number" inputmode="numeric" min="' + asg + '" step="1000" value="' + asg + '">'
      + '<button class="btn ikinci" id="hyKamp">Kampanyayı aç</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("hyTek").onclick = function () {
      var b = el("hyTek"); b.disabled = true;
      sonuc(API.rpc("hayir_yaptir", { p_il: d.il, p_tur: kod }), t.ad + " yaptırıldı. Adın il başlığında, rozetin hesabında.").then(null, function () { var x = el("hyTek"); if (x) x.disabled = false; });
    };
    el("hyKamp").onclick = function () {
      var v = Math.round(Number(el("hyIlk").value || 0)); if (v < asg) return toast("Kampanyayı açmak için en az " + tl(asg) + " koymalısın.", true);
      var b = el("hyKamp"); b.disabled = true;
      sonuc(API.rpc("hayir_kampanya_ac", { p_il: d.il, p_tur: kod, p_ilk_katki: v }), "Kampanya açıldı ve Gündem'de duyuruldu.").then(null, function () { var x = el("hyKamp"); if (x) x.disabled = false; });
    };
    void m;
  };
  window.hayirKatki = function (id, kalan) {
    var oneri = Math.min(kalan, 100000);
    modal('<div class="hy-form"><h3 style="font-size:19px;font-weight:800">Kampanyaya katkı</h3><p class="alt">Hedefe ' + tl(kalan) + " kaldı. En az " + tl(Math.min(10000, kalan)) + "; fazlası alınmaz. Kampanya süresinde dolmazsa katkın iade edilir.</p>"
      + '<label for="hyTutar">Tutar (₺)</label><input id="hyTutar" type="number" inputmode="numeric" min="' + Math.min(10000, kalan) + '" step="1000" value="' + oneri + '">'
      + '<button class="btn altin" id="hyKatkiOk">Katkı yap</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("hyKatkiOk").onclick = function () {
      var v = Math.round(Number(el("hyTutar").value || 0)); if (!(v > 0)) return toast("Geçerli bir tutar gir.", true);
      var b = el("hyKatkiOk"); b.disabled = true;
      sonuc(API.rpc("hayir_katki", { p_kampanya: id, p_tutar: v }), "Katkın kaydedildi.").then(null, function () { var x = el("hyKatkiOk"); if (x) x.disabled = false; });
    };
  };
  window.hayirFahri = function (il) {
    modal('<div class="hy-form"><h3 style="font-size:19px;font-weight:800">Fahri hemşehrilik ver</h3><p class="alt">Yalnız bu ilde sağlık ocağı ya da daha büyük bir esere imza atmış (eser sahibi ya da en az %10 katkı) hayırseverlere verilir. Unvan profilde kalıcı görünür ve haber olur.</p>'
      + '<label for="hyKad">Oyuncunun kullanıcı adı</label><input id="hyKad" type="text" autocomplete="off" autocapitalize="off" maxlength="40">'
      + '<button class="btn altin" id="hyFahriOk">Unvanı ver</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("hyFahriOk").onclick = function () {
      var v = String(el("hyKad").value || "").trim(); if (!v) return toast("Kullanıcı adını yaz.", true);
      sonuc(API.rpc("hayir_fahri_ver", { p_il: il, p_kad: v }), "Fahri hemşehrilik unvanı verildi.");
    };
  };
  window.hayirEserDetay = function (id) {
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>');
    API.rpc("hayir_eser_detay", { p_eser: id }).then(function (x) {
      if (!x) { modalKapat(); return; }
      var sira = x.ulke_sinir ? "Türkiye'nin " + x.ulke_sira + ". anıt eseri (en çok " + x.ulke_sinir + ")" : x.il_ad + " ilindeki " + x.il_sira + ". " + String(x.tur_ad).toLocaleLowerCase("tr-TR") + " eseri";
      m.querySelector(".modal").innerHTML = '<div class="tutamak"></div><div class="hy"><div class="hy-bas" style="margin-bottom:10px"><small>' + k(x.tur_ad).toLocaleUpperCase("tr-TR") + "</small><h2>" + k(x.simge) + " " + k(x.ad) + "</h2><p>" + k(sira) + " · " + tarihYaz(x.zaman) + "</p></div>"
        + '<div class="hy-kart"><div class="hy-kv"><span>Rozet sahibi</span><b>' + oyuncuLink(x.kad, null) + "</b></div><div class=\"hy-kv\"><span>Bedel</span><b>" + tl(x.tutar) + "</b></div></div>"
        + ((x.katkilar || []).length > 1 ? '<div class="hy-kart"><h3>Katkı verenler</h3>' + x.katkilar.map(function (c) { return '<div class="hy-kv"><span>' + oyuncuLink(c.kad, c.ad) + "</span><b>" + tl(c.tutar) + "</b></div>"; }).join("") + "</div>" : "")
        + (x.toren ? '<button class="btn altin" onclick="modalKapat();hayirTorenAc(' + x.toren.id + ')">🎀 Açılış töreni' + (x.toren.durum === "canli" ? " · canlı" : x.toren.durum === "plan" ? " · " + k(saatYaz(x.toren.bas)) : "") + "</button>" : "")
        + '<button class="btn ikinci" onclick="modalKapat()">Kapat</button></div>';
    }, function (err) { modalKapat(); hata(err); });
  };

  /* ---------- Türkiye vitrini ---------- */
  function vitrinCiz() {
    var kap = el("hyKap"); if (!kap) return;
    API.rpc("hayir_vitrin").then(function (v) {
      var h = '<div class="hy-bas"><small>TÜRKİYE HAYIR VİTRİNİ</small><h2>' + (v.eser_say || 0).toLocaleString("tr-TR") + " eser</h2><p>Hayır eserlerine bugüne kadar toplam " + kisa(v.toplam) + " harcandı.</p></div>";
      h += '<div id="hyTorenler"></div>';
      if (v.ayin) h += '<div class="hy-kart"><h3>👑 Ayın Hayırseveri</h3><p>' + oyuncuLink(v.ayin.kad, v.ayin.ad) + " geçen ayın en çok bağış yapan hayırseveri.</p></div>";
      h += '<div class="hy-baslik"><b>🏛️ Anıt eserler</b><span>' + (v.anitlar || []).length + " / " + (v.anit_sinir || 10) + "</span></div>";
      h += '<div class="hy-kart">' + ((v.anitlar || []).length ? v.anitlar.map(function (a) { return '<div class="hy-eser" onclick="hayirEserDetay(' + a.id + ')"><span class="hy-ik">🏛️</span><div><b>#' + a.ulke_sira + " · " + k(a.ad) + "</b><small>" + k(a.il_ad) + " · " + tarihYaz(a.zaman) + "</small></div></div>"; }).join("") : "<p>Henüz anıt eser yok. Türkiye'nin ilk anıt eserini yaptıran, rozetinde #1 numarasını taşır.</p>") + "</div>";
      h += '<div class="hy-baslik"><b>En büyük hayırseverler</b><span>tüm zamanlar</span></div><div class="hy-kart">'
        + ((v.enler || []).length ? v.enler.map(function (x, i) { return '<div class="hy-kv"><span>' + (i + 1) + ". " + oyuncuLink(x.kad, x.ad) + " · " + x.eser + " eser</span><b>" + kisa(x.toplam) + "</b></div>"; }).join("") : "<p>Henüz bağış yok.</p>") + "</div>";
      if ((v.bu_ay || []).length) h += '<div class="hy-baslik"><b>Bu ayın yarışı</b><span>Ayın Hayırseveri adayları</span></div><div class="hy-kart">' + v.bu_ay.map(function (x, i) { return '<div class="hy-kv"><span>' + (i + 1) + ". " + oyuncuLink(x.kad, x.ad) + "</span><b>" + kisa(x.toplam) + "</b></div>"; }).join("") + "</div>";
      h += '<div class="hy-baslik"><b>Eser türleri</b><span>taban fiyat</span></div><div class="hy-kart">' + (v.turler || []).map(function (t) { return '<div class="hy-kv"><span>' + k(t.simge) + " " + k(t.ad) + " · " + t.adet + " yapıldı</span><b>" + kisa(t.taban) + "</b></div>"; }).join("") + "<p>Fiyat ilin gelişmişliğine göre ×0,70 ile ×1,60 arasında değişir.</p></div>";
      kap.innerHTML = h;
      API.rpc("hayir_torenler").then(function (l) {
        var b = el("hyTorenler"); if (!b || !l || !l.length) return;
        b.innerHTML = '<div class="hy-baslik"><b>🎀 Açılış törenleri</b><span>yaklaşan ve canlı</span></div><div class="hy-kart">' + l.map(torenSatir).join("") + "</div>";
      }, function () {});
    }, function (err) { kap.innerHTML = '<div class="hy-kart"><h3>Açılamadı</h3><p>' + k(err.message) + "</p></div>"; });
  }

  /* ---------- açılış töreni ---------- */
  var TR = { id: null, d: null, zam: null, son: "" };
  var TEPKI = [["alkis", "👏", "Alkış"], ["tebrik", "🎉", "Tebrik"], ["gonul", "❤️", "Gönül"]];
  function trDurumYaz(d) {
    if (d.durum === "canli") return '<span class="hy-canli">CANLI</span> Tören sürüyor · ' + Math.max(0, Math.ceil((new Date(d.bit) - new Date(d.simdi)) / 60000)) + " dakika kaldı";
    if (d.durum === "plan") return "Başlangıç: " + k(saatYaz(d.bas)) + " · " + kalanYaz(d.bas);
    return d.kurdele_at ? "Kurdele kesildi, eser açıldı" : "Tören sona erdi";
  }
  function trCiz(d) {
    TR.d = d;
    var ben = d.ben || {}, e = d.eser || {};
    var ust = el("hyTrUst"), prot = el("hyTrProt"), soz = el("hyTrSoz"), ey = el("hyTrEylem"), form = el("hyTrForm");
    if (!ust) return;
    ust.innerHTML = trDurumYaz(d) + " · " + d.katilimci + " katılımcı";
    prot.innerHTML = (d.protokol || []).length ? '<div class="hy-prot">' + d.protokol.map(function (x) { return "<div><span>" + oyuncuLink(x.kad, x.ad) + "</span><small>" + k(x.rol) + "</small></div>"; }).join("") + "</div>"
      : "<p>Protokolde henüz kimse yerini almadı. Cumhurbaşkanı, TBMM Başkanı, Cumhurbaşkanı Yardımcıları, bakanlar, il valisi, belediye başkanı, ilin milletvekilleri, katkı veren hayırseverler ve bağışçının davetlileri yer alabilir.</p>";
    if ((d.davetliler || []).length) prot.innerHTML += '<p style="margin-top:8px">Davetliler: ' + d.davetliler.map(function (x) { return oyuncuLink(x.kad, x.ad); }).join(", ") + "</p>";
    var imza = JSON.stringify((d.sozler || []).map(function (x) { return [x.id, x.alkis, x.tebrik, x.gonul, x.benim]; }));
    if (imza !== TR.son) {
      TR.son = imza;
      soz.innerHTML = (d.sozler || []).length ? d.sozler.map(function (x) {
        var canli = d.durum === "canli";
        return '<div class="hy-soz' + (x.rol === "Bağışçı" ? " bagisci" : "") + '"><div class="ust"><span>' + oyuncuLink(x.kad, x.ad) + " · " + k(x.rol) + "</span><span>" + new Date(x.zaman).toLocaleTimeString("tr-TR", { hour: "2-digit", minute: "2-digit" }) + "</span></div><p>" + k(x.metin) + "</p>"
          + '<div class="hy-tp">' + TEPKI.map(function (t) { return '<button type="button"' + (x.benim === t[0] ? ' class="on"' : '') + (canli ? ' onclick="hayirTorenTepki(' + x.id + ',\'' + t[0] + '\')"' : ' disabled') + ' aria-label="' + t[2] + '">' + t[1] + ' ' + (x[t[0]] || 0) + '</button>'; }).join("")
          + (ben.mod ? '<button type="button" onclick="hayirTorenGizle(' + x.id + ')">Gizle</button>' : "") + "</div></div>";
      }).join("") : '<div class="hy-kart"><p>' + (d.durum === "plan" ? "Konuşmalar tören başlayınca burada akacak." : "Bu törende konuşma yapılmadı.") + "</p></div>";
    }
    var b = [];
    if (d.durum !== "bitti") {
      if (ben.hak && !ben.protokolde && !ben.bagisci) b.push('<button class="btn altin" onclick="hayirTorenKatil(true)">Protokolde yerini al (' + k(ben.hak) + ")</button>");
      if (!ben.katildi && !ben.bagisci) b.push('<button class="btn' + (ben.hak ? " ikinci" : " altin") + '" onclick="hayirTorenKatil(false)">' + (d.durum === "plan" ? "Katılacağım" : "Törene katıl") + "</button>");
      else if (ben.katildi && !ben.protokolde && !ben.bagisci) b.push('<div class="hy-not">Törene izleyici olarak katıldın. Konuşmalara tepki verebilirsin.</div>');
      if (ben.kurdele) b.push('<button class="btn altin hy-kurdele" onclick="hayirTorenKurdele()">✂️ Kurdeleyi kes</button>');
      else if (ben.bagisci && d.durum === "canli") b.push('<div class="hy-not">Kurdeleyi tören başladıktan 5 dakika sonra kesebilirsin; kesmezsen süre bitince tören kendiliğinden kapanır.</div>');
      if (ben.zaman_degistir) b.push('<button class="btn ikinci" onclick="hayirTorenZaman()">Tören saatini değiştir (bir kez)</button>');
      if (ben.davet_hakki > 0) b.push('<button class="btn ikinci" onclick="hayirTorenDavet()">Protokole davet et (' + ben.davet_hakki + " hak)</button>");
    }
    ey.innerHTML = b.join("");
    if (form) {
      form.style.display = ben.konusabilir ? "" : "none";
      var bil = el("hyTrKalan"); if (bil) bil.textContent = "Kalan konuşma hakkın: " + ben.kalan_soz;
    }
  }
  function trYukle() {
    if (!TR.id || !el("hyTrKap")) return trDur();
    return API.rpc("hayir_toren", { p_toren: TR.id }).then(trCiz, function (err) { trDur(); var kp = el("hyTrKap"); if (kp) kp.innerHTML = '<div class="hy-kart"><h3>Açılamadı</h3><p>' + k(err.message) + "</p></div>"; });
  }
  function trDur() { if (TR.zam) { clearInterval(TR.zam); TR.zam = null; } }
  function trBaslat() {
    trDur();
    TR.zam = setInterval(function () {
      if (!el("hyTrKap")) return trDur();
      if (document.hidden) return;
      if (TR.d && TR.d.durum === "bitti") return;
      if (TR.d && TR.d.durum === "plan" && Date.now() % 30000 > 5000) return; // planlı törende 30 sn'de bir
      trYukle();
    }, 5000);
  }
  function trIslem(ad, veri, mesaj) {
    return API.rpc(ad, veri).then(function (d) { if (typeof modalKapat === "function") modalKapat(); if (mesaj) toast(mesaj); TR.son = ""; trCiz(d); return d; }, function (err) { hata(err); throw err; });
  }
  window.hayirTorenEkrani = function () {
    stil();
    iskelet("Açılış Töreni", '<div class="hy" id="hyTrKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    API.rpc("hayir_toren", { p_toren: TR.id }).then(function (d) {
      var kap = el("hyTrKap"); if (!kap) return;
      var e = d.eser || {};
      kap.innerHTML = '<div class="hy-bas"><small>🎀 AÇILIŞ TÖRENİ · ' + k(String(e.il_ad || "").toLocaleUpperCase("tr-TR")) + "</small><h2>" + k(e.simge) + " " + k(e.ad) + "</h2><p>Bağışçı: " + oyuncuLink(e.kad, e.bagisci) + (e.ulke_sinir ? " · Türkiye'nin " + e.ulke_sira + ". anıt eseri" : "") + '</p><p id="hyTrUst" style="margin-top:8px;font-weight:700"></p></div>'
        + '<div id="hyTrEylem" class="hy-tr-ey"></div>'
        + '<div class="hy-baslik"><b>Protokol</b><span>devlet protokol sırası</span></div><div class="hy-kart" id="hyTrProt"></div>'
        + '<div class="hy-baslik"><b>Konuşmalar</b><span>tepki: 👏 🎉 ❤️</span></div><div id="hyTrSoz"></div>'
        + '<div class="hy-kart hy-form" id="hyTrForm" style="display:none"><label for="hyTrMetin">Konuşman</label><textarea id="hyTrMetin" maxlength="1000" placeholder="Değerli misafirler…"></textarea><small id="hyTrKalan" style="display:block;margin-top:6px;color:#a9b8d3;font-size:13.5px"></small><button class="btn altin" id="hyTrGonder">Kürsüye çık, konuş</button></div>'
        + '<div class="hy-kart"><h3>Tören kuralları</h3><p>• Tören 45 dakika sürer. Konuşmayı bağışçı (en çok 5) ve protokolde yerini alanlar (en çok 3) yapar; herkes izleyip tepki verebilir.<br>• Protokol sırası: Bağışçı, Cumhurbaşkanı, TBMM Başkanı, Cumhurbaşkanı Yardımcısı, bakanlar, il valisi, belediye başkanı, ilin milletvekilleri, katkı veren hayırseverler, davetliler.<br>• Bağışçı kurdeleyi tören başladıktan 5 dakika sonra keser. Tören bitince Gündem\'e haber düşer.<br>• Sohbet kuralları burada da geçerli: küfür, bölücü içerik ve bağlantı yasak.</p></div>';
      TR.son = "";
      trCiz(d);
      el("hyTrGonder").onclick = function () {
        var m = String(el("hyTrMetin").value || "").trim(); if (m.length < 10) return toast("Konuşma en az 10 karakter olmalı.", true);
        var b = el("hyTrGonder"); b.disabled = true;
        trIslem("hayir_toren_konus", { p_toren: TR.id, p_metin: m }, "Konuşman kürsüden yayımlandı.").then(function () { var t = el("hyTrMetin"); if (t) t.value = ""; b.disabled = false; }, function () { b.disabled = false; });
      };
      trBaslat();
    }, function (err) { var kp = el("hyTrKap"); if (kp) kp.innerHTML = '<div class="hy-kart"><h3>Açılamadı</h3><p>' + k(err.message) + "</p></div>"; });
  };
  window.hayirTorenAc = function (id) { TR.id = Number(id); TR.d = null; if (typeof modalKapat === "function") modalKapat(); ekranAc(window.hayirTorenEkrani); };
  window.hayirTorenKatil = function (prot) { trIslem("hayir_toren_katil", { p_toren: TR.id, p_protokol: !!prot }, prot ? "Protokolde yerini aldın." : "Törene katıldın."); };
  window.hayirTorenTepki = function (soz, tur) { trIslem("hayir_toren_tepki", { p_soz: soz, p_tur: tur }); };
  window.hayirTorenGizle = function (soz) { onayla("Konuşmayı gizle", "Konuşma törenden kaldırılır.", "Gizle", true).then(function (e) { if (e) trIslem("hayir_toren_gizle", { p_soz: soz }, "Konuşma gizlendi."); }); };
  window.hayirTorenKurdele = function () {
    onayla("✂️ Kurdeleyi kes", "Kurdele kesilince tören biter, eser resmen açılır ve Gündem'e haber düşer. Konuşmalar kapanır.", "Kurdeleyi kes").then(function (e) { if (e) trIslem("hayir_toren_kurdele", { p_toren: TR.id }, "Kurdele kesildi. Hayırlı olsun!"); });
  };
  window.hayirTorenDavet = function () {
    modal('<div class="hy-form"><h3 style="font-size:19px;font-weight:800">Protokole davet et</h3><p class="alt">Davet ettiğin oyuncu protokolde "Davetli" olarak yer alır ve konuşma yapabilir. En çok 5 kişi.</p>'
      + '<label for="hyTrKad">Oyuncunun kullanıcı adı</label><input id="hyTrKad" type="text" autocomplete="off" autocapitalize="off" maxlength="40">'
      + '<button class="btn altin" id="hyTrDavetOk">Davet et</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("hyTrDavetOk").onclick = function () { var v = String(el("hyTrKad").value || "").trim(); if (!v) return toast("Kullanıcı adını yaz.", true); trIslem("hayir_toren_davet", { p_toren: TR.id, p_kad: v }, "Davet gönderildi."); };
  };
  window.hayirTorenZaman = function () {
    var d = new Date(Date.now() + 3 * 3600e3); d.setMinutes(Math.ceil(d.getMinutes() / 15) * 15, 0, 0);
    var yerel = function (x) { var p = function (n) { return String(n).padStart(2, "0"); }; return x.getFullYear() + "-" + p(x.getMonth() + 1) + "-" + p(x.getDate()) + "T" + p(x.getHours()) + ":" + p(x.getMinutes()); };
    modal('<div class="hy-form"><h3 style="font-size:19px;font-weight:800">Tören saatini değiştir</h3><p class="alt">En erken 1 saat, en geç 7 gün sonrası; 15 dakikalık dilimler. Saati yalnız bir kez değiştirebilirsin; katılımcılara bildirim gider.</p>'
      + '<label for="hyTrSaat">Yeni tarih ve saat</label><input id="hyTrSaat" type="datetime-local" step="900" value="' + yerel(d) + '">'
      + '<button class="btn altin" id="hyTrSaatOk">Saati kaydet</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("hyTrSaatOk").onclick = function () {
      var v = el("hyTrSaat").value; if (!v) return toast("Tarih ve saat seç.", true);
      trIslem("hayir_toren_zaman", { p_toren: TR.id, p_bas: new Date(v).toISOString() }, "Tören saati güncellendi.");
    };
  };

  window.hayirEserleriEkrani = function () { stil(); iskelet("Hayır Eserleri", '<div class="hy" id="hyKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); ciz(); };
  window.hayirVitrinEkrani = function () { stil(); iskelet("Hayır Vitrini", '<div class="hy" id="hyKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); vitrinCiz(); };
  window.hayirEserleriAc = function (il) { if (il) S.il = Number(il); if (typeof modalKapat === "function") modalKapat(); ekranAc(window.hayirEserleriEkrani); };
  window.hayirVitrinAc = function () { ekranAc(window.hayirVitrinEkrani); };
})();
