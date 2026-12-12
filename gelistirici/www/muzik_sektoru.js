/* 09.12.2026 · MÜZİK SEKTÖRÜ. Arka uç: sql/zz_20261209_muzik_sektoru.sql (muzik_durum, muzik_isletme, muzik_islem);
   kuruluş, sermaye ve kâr payı Sinema ve Dizi ile ortak (sinema_islem). Giriş: ortadaki Menü, Sinema ve Dizi'den sonra.
   Sınıf öneki mzk- (sn- Sandık ve Sendika'nın, sdz- Sinema'nın). Bütün yetki ve tutar denetimi sunucudadır. */
(function () {
  "use strict";
  if (window.SO_MUZIK_SEKTORU_V1) return;
  window.SO_MUZIK_SEKTORU_V1 = true;

  var S = { d: null, at: 0, v: null, acik: null };
  var TUR = { turku: "Türkü", pop: "Pop", rock: "Rock", rap: "Rap", arabesk: "Arabesk", dj: "DJ / Elektronik" };
  var RENK = { turku: ["#8C4A2F", "#F2C46D"], pop: ["#C2337A", "#FFD1E8"], rock: ["#23262E", "#E0434F"], rap: ["#3B2A7A", "#9EE493"], arabesk: ["#5A1F3D", "#F6C177"], dj: ["#0E3B5C", "#5CE1E6"] };
  var ISL = { menajer: "Menajerlik Şirketi", muzik_yapim: "Müzik Yapım Şirketi", muzik_platform: "Müzik Platformu" };
  var DURUM = { taslak: "Yazıldı, anlaşma bekliyor", teklif: "Yapım şirketinin yanıtı bekleniyor", kayit: "Kayıtta", hazir: "Kayıt bitti, platform bekliyor", yayin: "Yayında" };

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function tl(n) { return Math.round(Number(n || 0)).toLocaleString("tr-TR") + " ₺"; }
  function kisa(n) { n = Number(n || 0); return n >= 1e6 ? (n / 1e6).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + " mn ₺" : n >= 1e4 ? Math.round(n / 1e3).toLocaleString("tr-TR") + " bin ₺" : tl(n); }
  function sayi(n) { n = Number(n || 0); return n >= 1e6 ? (n / 1e6).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + " mn" : Math.round(n).toLocaleString("tr-TR"); }
  function puan(p) { return p == null ? "–" : Number(p).toLocaleString("tr-TR", { minimumFractionDigits: 1, maximumFractionDigits: 1 }); }
  function tarih(x) { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); }
  function el(id) { return document.getElementById(id); }
  function il(id) { return typeof ilAd === "function" ? ilAd(id) : "İl " + id; }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function yildizlar(y) { var n = Math.round(Number(y || 0) / 20), h = ""; for (var i = 0; i < 5; i++) h += '<i class="' + (i < n ? "d" : "") + '">★</i>'; return '<span class="mzk-yildiz" aria-label="Yıldız gücü ' + Math.round(y || 0) + ' / 100">' + h + "</span>"; }
  function sec(id, l, secili) { return '<select id="' + id + '">' + l.map(function (x) { return '<option value="' + k(x[0]) + '"' + (String(x[0]) === String(secili) ? " selected" : "") + ">" + k(x[1]) + "</option>"; }).join("") + "</select>"; }
  // Kapak: türün renkleriyle plak; albümde plak kapaktan taşar
  function kapak(tur, tip, ad, g) {
    var r = RENK[tur] || RENK.pop, a = tip === "album";
    return '<svg class="mzk-kapak" role="img" aria-label="' + k(ad) + ' kapağı" viewBox="0 0 100 100" style="width:' + g + "px;height:" + g + 'px"><rect width="100" height="100" fill="' + r[0] + '"/>'
      + '<circle cx="' + (a ? 62 : 50) + '" cy="50" r="34" fill="#0C0B10"/><circle cx="' + (a ? 62 : 50) + '" cy="50" r="24" fill="none" stroke="' + r[1] + '" stroke-width="1.5" opacity=".5"/><circle cx="' + (a ? 62 : 50) + '" cy="50" r="11" fill="' + r[1] + '"/><circle cx="' + (a ? 62 : 50) + '" cy="50" r="2.5" fill="#0C0B10"/>'
      + (a ? '<rect width="34" height="100" fill="' + r[0] + '"/><rect x="8" y="12" width="18" height="4" rx="2" fill="' + r[1] + '"/><rect x="8" y="22" width="12" height="4" rx="2" fill="' + r[1] + '" opacity=".6"/>' : "") + "</svg>";
  }

  function stil() {
    if (el("mzkStil")) return;
    var s = document.createElement("style"); s.id = "mzkStil";
    s.textContent = ".mzk{color:#F6F1E7}.mzk-sahne{border-radius:18px;background:#1A1030;border:1px solid #5B3FA8;padding:18px 16px 14px;margin-bottom:14px;text-align:center}.mzk-sahne small{display:block;font-size:12px;letter-spacing:2px;color:#C9B8F2}.mzk-sahne h2{margin:4px 0 10px;font-size:32px;font-weight:850;letter-spacing:2px;line-height:1.1}"
      + ".mzk-eq{display:flex;align-items:flex-end;justify-content:center;gap:5px;height:34px}.mzk-eq i{width:7px;border-radius:3px 3px 0 0;background:#FF5FA2}.mzk-eq i:nth-child(3n){background:#5CE1E6}.mzk-eq i:nth-child(4n){background:#FFC857}"
      + ".mzk-bas{display:flex;justify-content:space-between;align-items:baseline;gap:10px;margin:16px 0 8px}.mzk-bas b{font-size:18px;letter-spacing:.5px}.mzk-bas span{font-size:13px;color:#B3ACBF}"
      + ".mzk-serit{display:flex;gap:12px;overflow-x:auto;padding-bottom:6px;-webkit-overflow-scrolling:touch}.mzk-parca{flex:none;width:118px;position:relative;background:none;border:0;padding:0;color:inherit;font:inherit;text-align:left;cursor:pointer}.mzk-parca .no{position:absolute;left:6px;top:6px;width:26px;height:26px;border-radius:13px;background:#0C0B10;color:#FF5FA2;font-weight:800;font-size:15px;display:flex;align-items:center;justify-content:center}.mzk-parca b{display:block;font-size:14px;margin-top:6px;overflow-wrap:anywhere}.mzk-parca small{display:block;font-size:13px;color:#B3ACBF;margin-top:2px;overflow-wrap:anywhere}"
      + ".mzk-kapak{border-radius:10px;display:block;flex:none}"
      + ".mzk-kart{background:#17151D;border:1px solid #322E3D;border-radius:14px;padding:14px;margin-bottom:10px}.mzk-kart h3{margin:0;font-size:17px}.mzk-kart p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:#B3ACBF;overflow-wrap:anywhere}"
      + ".mzk-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.mzk-kutu{background:#17151D;border:1px solid #322E3D;border-radius:14px;padding:12px;color:inherit;font:inherit;text-align:left;cursor:pointer;min-height:104px}.mzk-kutu b{display:block;font-size:15px;margin-top:8px}.mzk-kutu em{display:block;font-style:normal;font-size:17px;font-weight:800;color:#FF8FC0;margin-top:6px}.mzk-kutu small{display:block;font-size:13px;color:#B3ACBF;margin-top:4px}"
      + ".mzk-uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin:10px 0}.mzk-uc div{background:#211E29;border-radius:12px;padding:12px 10px}.mzk-uc b{display:block;font-size:17px;font-weight:800;overflow-wrap:anywhere}.mzk-uc small{display:block;font-size:13px;color:#B3ACBF;margin-top:3px}"
      + ".mzk-satir{display:flex;align-items:center;gap:12px;padding:10px 0;border-bottom:1px solid #322E3D;flex-wrap:wrap}.mzk-satir:last-child{border:0}.mzk-satir>div{flex:1;min-width:140px}.mzk-satir b{display:block;font-size:15px;overflow-wrap:anywhere}.mzk-satir small{display:block;font-size:13.5px;color:#B3ACBF;margin-top:2px;overflow-wrap:anywhere}.mzk-satir .btn{width:auto;min-height:44px;margin:0;padding:0 14px;flex:none}"
      + ".mzk-cip{display:inline-block;padding:4px 10px;border-radius:12px;background:#211E29;font-size:13px;font-weight:700;color:#FF8FC0}.mzk-cip.y{color:#6FD39A}.mzk-cip.k{color:#FF9E8F}"
      + ".mzk-yildiz i{font-style:normal;color:#4A4556;font-size:15px}.mzk-yildiz i.d{color:#FFC857}"
      + ".mzk-kademe{display:inline-flex;gap:4px;vertical-align:middle}.mzk-kademe i{width:18px;height:8px;border-radius:4px;background:#3A3646}.mzk-kademe i.d{background:#5CE1E6}"
      + ".mzk-cubuk{height:10px;border-radius:5px;background:#322E3D;overflow:hidden;margin:8px 0}.mzk-cubuk i{display:block;height:100%;background:#FF5FA2;border-radius:5px}"
      + ".mzk-not{font-size:14.5px;line-height:1.5;padding:12px;border-radius:12px;background:#211E29;margin:10px 0;overflow-wrap:anywhere}"
      + ".mzk-soz{white-space:pre-wrap;font-size:15.5px;line-height:1.7;overflow-wrap:anywhere;margin:10px 0}"
      + ".mzk-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.mzk-form input,.mzk-form select,.mzk-form textarea{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px;color-scheme:dark}.mzk-form textarea{min-height:170px;line-height:1.5}.mzk-form .btn{margin-top:12px}";
    document.head.appendChild(s);
  }

  /* ---------- veri ---------- */
  function durumAl(zorla, sure) {
    if (!zorla && S.d && Date.now() - S.at < (sure || 60000)) return Promise.resolve(S.d);
    return API.rpc("muzik_durum").then(function (v) {
      // 10.12.2026: durum ilk kez gelince ya da açık/kapalı değişince Medya vitrini ve menü yeniden çizilir
      var once = S.d ? !!S.d.aktif : true; S.d = v; S.at = Date.now();
      if (once !== !!(v && v.aktif)) { try { window.dispatchEvent(new CustomEvent("so-sektor-durum", { detail: "muzik" })); } catch (_) {} }
      return v;
    });
  }
  function yap(islem, veri, mesaj, ortak) {
    return API.rpc(ortak ? "sinema_islem" : "muzik_islem", { p_islem: islem, p_veri: veri || {} }).then(function (r) {
      if (mesaj) toast(mesaj); if (typeof modalKapat === "function") modalKapat(); S.at = 0; if (S.acik) isletmeCiz(); else anaCiz(); return r;
    }, function (err) { hata(err); throw err; });
  }
  function tutarSor(baslik, aciklama, varsayilan, buton, fn) {
    modal('<div class="mzk-form"><h3>' + k(baslik) + '</h3><p class="alt">' + aciklama + '</p><label for="mzkTutar">Tutar (₺)</label><input id="mzkTutar" type="number" inputmode="numeric" min="1" value="' + (varsayilan || "") + '"><button class="btn" id="mzkTamam">' + k(buton) + '</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("mzkTamam").onclick = function () { var x = Math.round(Number(el("mzkTutar").value)); if (!(x > 0)) return toast("Geçerli bir tutar yaz.", true); fn(x); };
  }
  window.mzkYatirim = function (islem, baslik, metin, mesaj, ek) { onayla(baslik, metin + " Tutar işletme kasasından ödenir ve geri alınmaz.", baslik).then(function (e) { if (e) { var v = { isletme: S.acik }; if (ek) v.ekipman = ek; yap(islem, v, mesaj); } }); };

  /* ---------- ana ekran ---------- */
  function eq() { var y = [14, 26, 18, 32, 22, 12, 28, 34, 20, 30, 16, 24, 10], h = ""; for (var i = 0; i < y.length; i++) h += '<i style="height:' + y[i] + 'px"></i>'; return '<div class="mzk-eq" aria-hidden="true">' + h + "</div>"; }
  function sarkiciKart(d) {
    var a = d.sarkici, h = '<div class="mzk-kart"><h3>Şarkıcılık</h3>';
    if (!a || (a.durum === "basvuru" && !a.menajer)) {
      h += "<p>Şartlar: en az " + d.kidem_sart.sarkici + " kıdem, 14 günlük hesap, bir menajerlik şirketinin kabulü ve " + kisa(d.bedel.egitim) + " şan ve sahne eğitimi (3 gün). Sözlerini kendin yazarsın.</p>";
      if (!d.menajerler.length) h += '<div class="mzk-not">Henüz kurulmuş bir menajerlik şirketi yok.</div>';
      else h += '<div class="mzk-form"><label for="mzkTur">Müzik türün</label>' + sec("mzkTur", Object.keys(TUR).map(function (t) { return [t, TUR[t]]; }), a && a.tur) + '<label for="mzkMen">Menajerlik şirketi</label>' + sec("mzkMen", d.menajerler.map(function (x) { return [x.id, x.ad + " (" + x.kadro + "/" + x.kota + ")"]; })) + '<button class="btn" onclick="mzkIslem(\'basvur\')">Başvur</button></div>';
    } else if (a.durum === "basvuru") h += "<p>" + k(a.menajer) + " başvurunu değerlendiriyor.</p>" + '<button class="btn ikinci" onclick="mzkIslem(\'ayril\')">Başvuruyu geri çek</button>';
    else if (a.durum === "kabul") h += "<p>" + k(a.menajer) + " seni kadrosuna aldı. Eğitim " + kisa(d.bedel.egitim) + " tutar ve 3 gün sürer.</p>" + '<button class="btn" onclick="mzkIslem(\'egitim\')">Eğitimi başlat</button>';
    else if (a.durum === "egitim") h += "<p>Şan ve sahne eğitimindesin. Bitiş: " + tarih(a.egitim_bitis) + ".</p>";
    else {
      h += '<p style="color:#F6F1E7"><span class="mzk-cip">' + k(TUR[a.tur]) + "</span> " + yildizlar(a.yildiz) + " " + Math.round(a.yildiz) + " / 100 · " + k(a.menajer) + '</p><div class="mzk-uc"><div><b>' + a.eser + "</b><small>eser</small></div><div><b>" + sayi(a.dinlenme) + "</b><small>dinlenme</small></div><div><b>" + a.liste_hafta + "</b><small>hafta listede</small></div></div>"
        + '<button class="btn" onclick="mzkSarkiYaz()">Yeni şarkı ya da albüm yaz</button>';
      (d.eserlerim || []).forEach(function (e) {
        h += '<div class="mzk-satir">' + kapak(e.tur, e.tip, e.ad, 48) + "<div><b>" + k(e.ad) + "</b><small>" + (e.tip === "album" ? "Albüm" : "Single") + " · " + (DURUM[e.durum] || e.durum) + (e.durum === "kayit" ? " · bitiş " + tarih(e.bitis) : "") + (e.kalite != null ? " · ★ " + puan(e.kalite) : "") + (e.durum === "yayin" ? " · " + sayi(e.dinlenme) + " dinlenme · " + e.hafta + ". hafta" : "") + "</small></div>"
          + (e.durum === "taslak" ? '<button class="btn ikinci" onclick="mzkYap(\'eser_sil\',{eser:' + e.id + '},\'Silindi.\')">Sil</button>' : "") + "</div>";
      });
      (d.konserlerim || []).forEach(function (c) { h += '<div class="mzk-satir"><div><b>Konser · ' + k(il(c.il)) + "</b><small>" + tarih(c.zaman) + " · bilet " + tl(c.bilet) + (c.durum === "bitti" ? " · " + sayi(c.seyirci) + " seyirci" : " · planlı") + "</small></div></div>"; });
    }
    return h + "</div>";
  }
  function anaCiz() {
    S.acik = null; stil();
    durumAl(false).then(function (d) {
      var kap = el("mzkKap"); if (!kap) return;
      if (!d.aktif) { kap.innerHTML = '<div class="mzk-kart"><h3>Çok yakında açılıyor</h3><p>Müzik sektörü, Sinema ve Dizi ile birlikte açılmak üzere. Açılınca şarkıcı olabilecek, menajerlik şirketi, müzik yapım şirketi ve müzik platformu kurabilecek, konser verebileceksin. Açılış oyun içinde haber olarak duyurulacak.</p></div>'; return; }
      var h = '<div class="mzk-sahne"><small>SAHNE SENİN</small><h2>MÜZİK</h2>' + eq() + "</div>";
      h += '<div class="mzk-not">Bu hafta dinleyici <b>' + k(TUR[d.trend] || d.trend) + "</b> arıyor: bu türde kaydedilen eserin kalitesi 0,4 artar.</div>";
      var y = (d.yayinda || []).slice().sort(function (a, b) { return b.hafta_adet - a.hafta_adet; });
      h += '<div class="mzk-bas"><b>EN ÇOK DİNLENENLER</b><span>son 7 gün</span></div>' + (y.length ? '<div class="mzk-serit">' + y.slice(0, 12).map(function (e, i) {
        return '<button type="button" class="mzk-parca" onclick="mzkSozler(' + e.id + ')">' + kapak(e.tur, e.tip, e.ad, 118) + '<span class="no">' + (i + 1) + "</span><b>" + k(e.ad) + "</b><small>" + k(e.sarkici) + "</small><small>" + sayi(e.hafta_adet) + " dinlenme · " + e.hafta + ". hafta</small></button>";
      }).join("") + "</div>" : '<div class="mzk-kart"><p>Henüz yayında eser yok.</p></div>');
      if ((d.isletmelerim || []).length) h += '<div class="mzk-bas"><b>İŞLETMELERİM</b><span></span></div><div class="mzk-kart">' + d.isletmelerim.map(function (x) {
        return '<div class="mzk-satir"><div><b>' + k(x.ad) + "</b><small>" + ISL[x.tur] + " · kasa " + kisa(x.kasa) + " · payın %" + Number(x.pay).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + '</small></div><button class="btn" onclick="mzkAc(' + x.id + ')">Aç</button></div>'; }).join("") + "</div>";
      h += sarkiciKart(d);
      h += '<div class="mzk-bas"><b>SEKTÖRE GİR</b><span>kıdemin ' + d.kidem + '</span></div><div class="mzk-izgara">' + ["menajer", "muzik_yapim", "muzik_platform"].map(function (t) {
        return '<button class="mzk-kutu" onclick="mzkKur(\'' + t + '\')"><span class="mzk-cip' + (d.kidem >= d.kidem_sart[t] ? " y" : " k") + '">Kıdem ' + d.kidem_sart[t] + "</span><b>" + ISL[t] + "</b><em>" + kisa(d.bedel[t]) + "</em><small>+ " + kisa(d.sermaye[t]) + " işletme sermayesi</small></button>"; }).join("") + "</div>";
      (d.kuruluslar || []).forEach(function (x) {
        h += '<div class="mzk-kart"><h3>' + k(x.ad) + "</h3><p>" + ISL[x.tur] + " · kurucu " + k(x.kurucu) + " · son gün " + tarih(x.bitis) + '</p><div class="mzk-cubuk"><i style="width:' + Math.min(100, Math.round(x.toplanan * 100 / x.hedef)) + '%"></i></div><p>' + kisa(x.toplanan) + " / " + kisa(x.hedef) + (x.benim > 0 ? " · senin payın " + kisa(x.benim) : "") + '</p><button class="btn" onclick="mzkKatil(' + x.id + "," + (x.hedef - x.toplanan) + ')">Sermaye koy, ortak ol</button>' + (x.benim > 0 ? '<button class="btn ikinci" onclick="mzkPayCek(' + x.id + "," + x.benim + ')">Payımı geri çek</button>' : "") + "</div>";
      });
      var l = d.liste || {};
      if ((l.sarkici || []).length) h += '<div class="mzk-bas"><b>HAFTANIN ŞARKICILARI</b><span>dinlenme</span></div><div class="mzk-kart">' + l.sarkici.slice(0, 5).map(function (x, i) { return '<div class="mzk-satir"><div><b>' + (i + 1) + ". " + k(x.ad) + "</b></div><b>" + sayi(x.adet) + "</b></div>"; }).join("") + "</div>";
      if ((l.album || []).length) h += '<div class="mzk-bas"><b>HAFTANIN ALBÜMLERİ</b><span>dinlenme</span></div><div class="mzk-kart">' + l.album.slice(0, 5).map(function (x, i) { return '<div class="mzk-satir">' + kapak(x.tur, "album", x.ad, 44) + "<div><b>" + (i + 1) + ". " + k(x.ad) + "</b><small>" + k(x.sarkici) + "</small></div><b>" + sayi(x.adet) + "</b></div>"; }).join("") + "</div>";
      var v = d.vali || {};
      h += '<div class="mzk-kart"><h3>Konser mekân bedeli · ' + k(il(v.il)) + "</h3><p>Valinin belirlediği sabit bedel: <b style=\"color:#F6F1E7\">" + tl(v.bedel) + "</b> (standart " + tl(v.standart) + "). Menajer her konser için bu bedeli il kasasına yatırır.</p>" + (v.benim ? '<button class="btn ikinci" onclick="mzkVali(' + v.il + "," + v.bedel + "," + v.standart + ')">Vali olarak bedeli değiştir</button>' : "") + "</div>";
      var o = d.oran;
      h += '<div class="mzk-not">Kimse tek başına kazanamaz: şarkıcı menajersiz çalışamaz, menajer kaydı yapım şirketine yaptırır, eser ancak bir müzik platformu lisansını alınca dinlenir. Dinlenme geliri: platform %' + Math.round(o.platform * 100) + ", yapım %" + Math.round(o.yapim * 100) + ", şarkıcı %" + Math.round(o.sarkici * 100) + ", menajer %" + Math.round(o.menajer * 100) + ". Konser bileti: şarkıcı %" + Math.round(o.k_sarkici * 100) + ", menajer %" + Math.round(o.k_menajer * 100) + ", il %" + Math.round(o.k_il * 100) + ". Her hafta ilgi azalır; yeni eserler öne geçer.</div>";
      kap.innerHTML = h;
    }, function (err) { var kap = el("mzkKap"); if (kap) kap.innerHTML = '<div class="mzk-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }
  window.muzikSektoruEkrani = function () { stil(); S.acik = null; iskelet("Müzik", '<div class="mzk" id="mzkKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); anaCiz(); };
  window.muzikSektoruAc = function () { ekranAc(window.muzikSektoruEkrani); };
  window.mzkYap = function (i, v, m) { yap(i, v, m); };
  // 12.12.2026 (Destek #2004): menajer, eğitime 3 gün içinde başlamayan ya da 3 gündür oyuna girmeyen şarkıcıyı kadrodan çıkarır (kural sunucuda).
  window.mzkCikar = async function (id) {
    var soru = "Eğitime 3 gün içinde başlamayan ya da 3 gündür oyuna girmeyen şarkıcıyı kadrodan çıkarabilirsin. Kadroda yeri boşalır, şarkıcıya bildirim gider.";
    var ok = typeof onayla === "function" ? await onayla("Kadrodan çıkar", soru, "Çıkar", true) : confirm(soru);
    if (ok) yap("menajer_cikar", { sarkici: id }, "Şarkıcı kadrodan çıkarıldı.").catch(function () {});
  };
  window.mzkIslem = function (i) { var v = {}; if (i === "basvur") { v.menajer = Number(el("mzkMen").value); v.tur = el("mzkTur").value; } yap(i, v, i === "basvur" ? "Başvurun iletildi." : i === "egitim" ? "Eğitim başladı." : "Tamam."); };
  window.mzkSozler = function (id) {
    API.rpc("muzik_islem", { p_islem: "sozler", p_veri: { eser: id } }).then(function (r) { if (!r) return; modal("<h3>" + k(r.ad) + '</h3><p class="alt">' + k(r.sarkici) + '</p><div class="mzk-soz">' + k(r.sozler) + '</div><button class="btn ikinci" onclick="modalKapat()">Kapat</button>'); }, hata);
  };
  window.mzkSarkiYaz = function () {
    modal('<div class="mzk-form"><h3>Yeni eser</h3><p class="alt">Sözleri kendin yaz. Uygunsuz sözler yayınlanmaz; yönetim gerekirse eseri kaldırır. Yazdıktan sonra menajerin bir yapım şirketiyle anlaşır.</p><label for="mzkAd">Adı</label><input id="mzkAd" maxlength="40" autocomplete="off"><label for="mzkTip">Tür</label>'
      + sec("mzkTip", [["single", "Single (1-3 gün kayıt)"], ["album", "Albüm (4-8 gün kayıt, daha çok dinlenir)"]]) + '<label for="mzkSoz">Sözler (40 – 2.000 karakter)</label><textarea id="mzkSoz" maxlength="2000"></textarea><button class="btn" id="mzkTamam">Kaydet, menajere gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("mzkTamam").onclick = function () { yap("eser_ac", { ad: el("mzkAd").value, tip: el("mzkTip").value, sozler: el("mzkSoz").value }, "Eserin menajerine gönderildi."); };
  };
  window.mzkPayCek = function (id, pay) { tutarSor("Payımı geri çek", "Kuruluş tamamlanmadan koyduğun sermayeyi geri alabilirsin. Payın " + tl(pay) + ". Kısmen çekersen en az 100.000 ₺ payın kalmalı. Kurucu payının tamamını çekerse kuruluş iptal olur ve herkesin parası iade edilir.", String(pay), "Geri çek", function (x) { yap("kurulus_cek", { kurulus: id, tutar: x }, "Sermayen cüzdanına iade edildi.", true); }); };
  window.mzkKatil = function (id, kalan) { tutarSor("Kuruluşa ortak ol", "Koyduğun tutar kadar pay alırsın; en büyük pay kurucuda kalır. Hedef 7 günde dolmazsa paran iade edilir. Kalan: " + tl(kalan) + ".", "", "Sermaye koy", function (x) { yap("kurulus_katil", { kurulus: id, tutar: x }, "Sermayen kondu.", true); }); };
  window.mzkKur = function (t) {
    var d = S.d, top = d.bedel[t] + d.sermaye[t];
    modal('<div class="mzk-form"><h3>' + ISL[t] + ' kur</h3><p class="alt">Kuruluş bedeli ' + kisa(d.bedel[t]) + " oyundan silinir; " + kisa(d.sermaye[t]) + " işletme sermayesi kasada kalır. Toplam " + kisa(top) + '. Tamamını karşılayabilir ya da bir kısmını koyup ortak arayabilirsin; 7 günde dolmazsa paran iade edilir.</p><label for="mzkAd">İşletmenin adı</label><input id="mzkAd" maxlength="40" autocomplete="off"><label for="mzkTutar">Senin koyacağın tutar (₺)</label><input id="mzkTutar" type="number" inputmode="numeric" min="100000" value="' + top + '"><button class="btn" id="mzkTamam">Kuruluşu başlat</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("mzkTamam").onclick = function () { yap("kurulus_ac", { tur: t, ad: el("mzkAd").value, il: d.il, tutar: Math.round(Number(el("mzkTutar").value)) }, "Kuruluş başladı.", true); };
  };
  window.mzkVali = function (ilId, bedel, std) { tutarSor("Konser mekân bedeli", "İldeki bütün konserler için geçerli sabit bedel. " + tl(std * 0.5) + " ile " + tl(std * 4) + " arasında olabilir; 3 günde bir değiştirilir. Standardın 1,5 katını aşarsan ilde memnuniyet düşer ve haber olur.", bedel, "Bedeli belirle", function (x) { yap("vali_bedel", { il: ilId, bedel: x }, "Mekân bedeli güncellendi."); }); };

  /* ---------- işletme ekranı ---------- */
  window.mzkAc = function (id) { S.acik = id; ekranAc(window.muzikIsletmeEkrani); };
  window.muzikIsletmeEkrani = function () { stil(); iskelet("Müzik", '<div class="mzk" id="mzkKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); isletmeCiz(); };
  function isletmeCiz() {
    var id = S.acik;
    Promise.all([API.rpc("muzik_isletme", { p_id: id }), durumAl(false)]).then(function (r) {
      var v = S.v = r[0], kap = el("mzkKap"); if (!kap || S.acik !== id) return;
      var h = '<div class="mzk-kart"><div class="mzk-cip">' + ISL[v.tur] + '</div><h3 style="font-size:22px;margin-top:8px">' + k(v.ad) + '</h3><div class="mzk-uc"><div><b>' + kisa(v.kasa) + "</b><small>kasa</small></div><div><b>" + kisa(v.gider) + "</b><small>günlük gider</small></div><div><b>" + kisa(v.sermaye) + "</b><small>sermaye</small></div></div><p>Ortaklar: "
        + (v.ortaklar || []).map(function (o) { return k(o.ad) + " %" + Number(o.pay).toLocaleString("tr-TR", { maximumFractionDigits: 1 }); }).join(", ") + '</p><button class="btn ikinci" onclick="mzkSermaye()">Kasaya sermaye koy</button>' + (v.yonetici ? '<button class="btn ikinci" onclick="mzkKar()">Kâr payı dağıt (bu hafta en çok ' + kisa(v.kar_izin) + ")</button>" : "") + "</div>";
      h += v.tur === "menajer" ? menajerHtml(v) : v.tur === "muzik_yapim" ? yapimHtml(v) : platformHtml(v);
      h += '<details class="mzk-kart"><summary style="font-size:16px;font-weight:700;min-height:44px;display:flex;align-items:center;cursor:pointer">Kasa hareketleri</summary>' + ((v.hareket || []).map(function (x) { return '<div class="mzk-satir"><div><b>' + k(x.aciklama) + "</b><small>" + tarih(x.zaman) + '</small></div><b style="color:' + (x.tutar < 0 ? "#FF9E8F" : "#6FD39A") + '">' + (x.tutar > 0 ? "+" : "") + Math.round(x.tutar).toLocaleString("tr-TR") + "</b></div>"; }).join("") || "<p>Henüz hareket yok.</p>") + "</details>";
      kap.innerHTML = h;
    }, function (err) { var kap = el("mzkKap"); if (kap) kap.innerHTML = '<div class="mzk-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }
  window.mzkSermaye = function () { tutarSor("Kasaya sermaye koy", "Cüzdanından işletme kasasına geçer; pay oranları değişmez ve kâr payı diye dağıtılamaz.", "", "Sermaye koy", function (x) { yap("sermaye_koy", { isletme: S.acik, tutar: x }, "Sermaye kasaya geçti.", true); }); };
  window.mzkKar = function () { var v = S.v; if (!(v.kar_izin > 0)) return toast(new Date(v.kar_acilis) > new Date() ? "Kâr dağıtımı " + tarih(v.kar_acilis) + " tarihinde açılır." : "Bu hafta dağıtılabilir kâr yok.", true); tutarSor("Kâr payı dağıt", "Ortaklara payları oranında geçer. Bu hafta en çok " + tl(v.kar_izin) + ".", v.kar_izin, "Dağıt", function (x) { yap("kar_dagit", { isletme: S.acik, tutar: x }, "Kâr payı dağıtıldı.", true); }); };

  /* ---------- menajerlik ---------- */
  function menajerHtml(v) {
    var b = (v.sarkicilar || []).filter(function (a) { return a.durum === "basvuru"; }), kd = (v.sarkicilar || []).filter(function (a) { return a.durum !== "basvuru"; }), h = "";
    if (b.length) h += '<div class="mzk-bas"><b>BAŞVURULAR</b><span>' + b.length + '</span></div><div class="mzk-kart">' + b.map(function (a) { return '<div class="mzk-satir"><div><b>' + k(a.ad) + "</b><small>" + k(TUR[a.tur]) + " · kıdem " + a.kidem + "</small></div>" + (v.yonetici ? '<button class="btn" onclick="mzkYap(\'menajer_karar\',{sarkici:\'' + a.id + '\',kabul:true},\'Kadroya alındı.\')">Kabul</button><button class="btn ikinci" onclick="mzkYap(\'menajer_karar\',{sarkici:\'' + a.id + "',kabul:false},'Reddedildi.')\">Ret</button>" : "") + "</div>"; }).join("") + "</div>";
    h += '<div class="mzk-bas"><b>KADRO</b><span>' + kd.length + " / " + v.kota + '</span></div><div class="mzk-kart">' + (kd.map(function (a) { return '<div class="mzk-satir"><div><b>' + k(a.ad) + "</b><small>" + k(TUR[a.tur]) + " · " + (a.durum === "aktif" ? a.eser + " eser · " + sayi(a.dinlenme) + " dinlenme" : a.durum === "egitim" ? "eğitimde" : "eğitime başlamadı") + "</small></div>" + yildizlar(a.yildiz) + (v.yonetici ? '<button class="btn ikinci" onclick="mzkCikar(\'' + a.id + '\')">Kadrodan çıkar</button>' : "") + "</div>"; }).join("") || "<p>Kadron boş.</p>") + "</div>";
    h += '<div class="mzk-bas"><b>ESERLER</b><span></span></div>' + ((v.eserler || []).map(function (e) {
      return '<div class="mzk-kart"><div style="display:flex;gap:12px">' + kapak(e.tur, e.tip, e.ad, 64) + '<div style="flex:1;min-width:0"><span class="mzk-cip">' + (DURUM[e.durum] || e.durum) + '</span><h3 style="margin-top:6px;overflow-wrap:anywhere">' + k(e.ad) + "</h3><p>" + k(e.sarkici) + " · " + (e.tip === "album" ? "Albüm" : "Single") + (e.yapim ? " · " + k(e.yapim) + " · " + e.gun + " gün" + (e.klip ? " + klip" : "") + " · " + tl(e.ucret) : "") + (e.kalite != null ? " · ★ " + puan(e.kalite) : "") + (e.durum === "kayit" ? " · bitiş " + tarih(e.bitis) : "") + (e.durum === "yayin" ? " · " + sayi(e.dinlenme) + " dinlenme" : "") + "</p></div></div>"
        + (v.yonetici && (e.durum === "taslak" || e.durum === "teklif") ? '<button class="btn" onclick="mzkAnlas(' + e.id + ')">' + (e.durum === "teklif" ? "Teklifi değiştir" : "Yapım şirketiyle anlaş") + "</button>" : "") + "</div>";
    }).join("") || '<div class="mzk-kart"><p>Şarkıcıların henüz eser yazmadı.</p></div>');
    h += '<div class="mzk-bas"><b>KONSERLER</b><span></span></div>' + (v.yonetici ? '<button class="btn" onclick="mzkKonser()">Konser ayarla</button>' : "") + '<div class="mzk-kart">' + ((v.konserler || []).map(function (c) {
      return '<div class="mzk-satir"><div><b>' + k(c.sarkici) + " · " + k(il(c.il)) + "</b><small>" + tarih(c.zaman) + " · bilet " + tl(c.bilet) + " · mekân " + tl(c.mekan) + (c.durum === "bitti" ? " · " + sayi(c.seyirci) + " seyirci, " + tl(c.ciro) + " gişe" : " · planlı") + "</small></div></div>"; }).join("") || "<p>Henüz konser yok.</p>") + "</div>";
    return h;
  }
  function bant(y, gun, klip) { var m = S.v.gun_maliyet * gun + (klip ? S.v.klip_maliyet : 0); return [Math.round(m * 1.1 / 1e4) * 1e4, Math.round(m * y.tavan_kat / 1e4) * 1e4]; }
  window.mzkAnlas = function (id) {
    var e = S.v.eserler.filter(function (x) { return x.id === id; })[0], ys = S.v.yapimlar || [], gunler = e.tip === "album" ? [4, 5, 6, 7, 8] : [1, 2, 3];
    if (!ys.length) return toast("Henüz kurulmuş bir müzik yapım şirketi yok.", true);
    modal('<div class="mzk-form"><h3>Kayıt anlaşması</h3><p class="alt">"' + k(e.ad) + '" · ' + k(e.sarkici) + '. Bedel menajerlik kasasından yapım şirketine ödenir. Ekipmanı iyi şirket daha kaliteli kayıt yapar ve daha yüksek bedel isteyebilir.</p><label for="mzkY">Yapım şirketi</label>'
      + sec("mzkY", ys.map(function (y) { return [y.id, y.ad + " · ses " + y.ses + "/3, kayıt " + y.kayit + "/3, kamera " + y.kamera + "/3 · boş stüdyo " + y.bos]; })) + '<label for="mzkG">Kayıt süresi</label>' + sec("mzkG", gunler.map(function (g) { return [g, g + " gün"]; }), gunler[gunler.length - 1])
      + '<label for="mzkK">Klip</label>' + sec("mzkK", [["0", "Klip yok"], ["1", "Klip çekilsin (+" + kisa(S.v.klip_maliyet) + " maliyet, dinlenmeyi artırır)"]]) + '<div class="mzk-not" id="mzkBant"></div><label for="mzkTutar">Teklif ettiğin bedel (₺)</label><input id="mzkTutar" type="number" inputmode="numeric"><button class="btn" id="mzkTamam">Teklif gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    var guncelle = function () { var y = ys.filter(function (x) { return String(x.id) === el("mzkY").value; })[0], b = bant(y, Number(el("mzkG").value), el("mzkK").value === "1"); el("mzkBant").textContent = "Bu seçimle anlaşma bandı yaklaşık " + tl(b[0]) + " – " + tl(b[1]) + ". Süre uzadıkça maliyet ve kalite artar."; if (!el("mzkTutar").value || el("mzkTutar").dataset.oto) { el("mzkTutar").value = b[0]; el("mzkTutar").dataset.oto = "1"; } };
    ["mzkY", "mzkG", "mzkK"].forEach(function (x) { el(x).onchange = guncelle; }); el("mzkTutar").oninput = function () { delete el("mzkTutar").dataset.oto; }; guncelle();
    el("mzkTamam").onclick = function () { yap("teklif", { eser: id, yapim: Number(el("mzkY").value), gun: Number(el("mzkG").value), klip: el("mzkK").value === "1", ucret: Math.round(Number(el("mzkTutar").value)) }, "Teklif gönderildi."); };
  };
  window.mzkKonser = function () {
    var s = (S.v.sarkicilar || []).filter(function (a) { return a.durum === "aktif" && a.eser > 0; });
    if (!s.length) return toast("Konser için kadronda en az bir eseri çıkmış şarkıcı olmalı.", true);
    var yarin = new Date(Date.now() + 26 * 36e5); yarin.setMinutes(0, 0, 0); var yerel = new Date(yarin.getTime() - yarin.getTimezoneOffset() * 6e4).toISOString().slice(0, 16);
    modal('<div class="mzk-form"><h3>Konser ayarla</h3><p class="alt">Mekân bedelini ilin valisi belirler ve il kasasına yatar. Bilet fiyatını sen koyarsın. En erken 12 saat, en geç 7 gün sonrası.</p><label for="mzkS">Şarkıcı</label>' + sec("mzkS", s.map(function (a) { return [a.id, a.ad + " · " + TUR[a.tur]]; }))
      + '<label for="mzkIl">İl</label>' + sec("mzkIl", VERI.iller.map(function (x) { return [x.id, x.ad]; }), S.d.il) + '<label for="mzkZ">Tarih ve saat</label><input id="mzkZ" type="datetime-local" value="' + yerel + '"><label for="mzkB">Bilet fiyatı (50 – 1.500 ₺)</label><input id="mzkB" type="number" inputmode="numeric" min="50" max="1500" value="250">'
      + '<div class="mzk-not" id="mzkTh">Tahmini görmek için düğmeye bas.</div><button class="btn ikinci" id="mzkGor">Tahmini katılımı ve kazancı gör</button><button class="btn" id="mzkTamam">Konseri kur</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    var veri = function () { return { isletme: S.acik, sarkici: el("mzkS").value, il: Number(el("mzkIl").value), bilet: Math.round(Number(el("mzkB").value)), zaman: new Date(el("mzkZ").value).toISOString() }; };
    el("mzkGor").onclick = function () { API.rpc("muzik_islem", { p_islem: "konser_tahmin", p_veri: veri() }).then(function (r) { var t = r.tahmin, x = el("mzkTh"); if (!x) return;
      x.innerHTML = "<b>Tahmin</b><br>Seyirci: " + sayi(t.seyirci_alt) + " – " + sayi(t.seyirci_ust) + "<br>Mekân bedeli: " + tl(t.mekan) + "<br>Menajerliğe kalan: " + tl(t.menajer_alt) + " – " + tl(t.menajer_ust) + "<br>Şarkıcıya: " + tl(t.sarkici_alt) + " – " + tl(t.sarkici_ust) + "<br><small>Bu bir tahmindir, kesin değildir. Şarkıcının yıldız gücü, son eserinin kalitesi, ilin büyüklüğü, bilet fiyatı ve şans sonucu değiştirir.</small>"; }, hata); };
    el("mzkTamam").onclick = function () { yap("konser_kur", veri(), "Konser ayarlandı."); };
  };

  /* ---------- müzik yapım ---------- */
  function kademe(n) { var h = ""; for (var i = 0; i < 3; i++) h += '<i class="' + (i < n ? "d" : "") + '"></i>'; return '<span class="mzk-kademe" aria-label="Kademe ' + n + ' / 3">' + h + "</span>"; }
  function yapimHtml(v) {
    var dolu = (v.eserler || []).filter(function (e) { return e.durum === "kayit"; }).length, h = '<div class="mzk-kart"><h3>Stüdyolar</h3><p>' + dolu + " / " + v.studyo + " stüdyo dolu. Her stüdyo aynı anda bir şarkıcıyla çalışır.</p>"
      + (v.yonetici && v.studyo < v.studyo_azami ? '<button class="btn ikinci" onclick="mzkYatirim(\'studyo_ac\',\'Yeni stüdyo aç\',\'Bedeli ' + kisa(v.studyo_bedel) + '; günlük gider de artar.\',\'Stüdyo açıldı.\')">' + (v.studyo + 1) + ". stüdyoyu aç (" + kisa(v.studyo_bedel) + ")</button>" : "") + "</div>";
    h += '<div class="mzk-kart"><h3>Ekipman</h3>' + [["ses", "Ses sistemi", "kayıt kalitesini artırır"], ["kayit", "Kayıt sistemi", "kayıt kalitesini artırır"], ["kamera", "Klip kamerası", "klip çekebilmek için gerekir"]].map(function (x) {
      var n = v[x[0]]; return '<div class="mzk-satir"><div><b>' + x[1] + " " + kademe(n) + "</b><small>" + x[2] + "</small></div>" + (v.yonetici && n < 3 ? '<button class="btn ikinci" onclick="mzkYatirim(\'ekipman_al\',\'' + x[1] + " · " + (n + 1) + ". kademe','Bedeli " + kisa(v.ek_bedel[n]) + ".','Ekipman alındı.','" + x[0] + "')\">" + kisa(v.ek_bedel[n]) + "</button>" : "") + "</div>"; }).join("")
      + "<p>Ses ve kayıt sistemin iyileştikçe kayıtların kalitesi ve isteyebileceğin en yüksek anlaşma bedeli artar.</p></div>";
    h += '<div class="mzk-bas"><b>İŞLER</b><span></span></div>' + ((v.eserler || []).map(function (e) {
      var s = '<div class="mzk-kart"><div style="display:flex;gap:12px">' + kapak(e.tur, e.tip, e.ad, 64) + '<div style="flex:1;min-width:0"><span class="mzk-cip">' + (e.durum === "teklif" ? "Teklif geldi" : DURUM[e.durum]) + '</span><h3 style="margin-top:6px;overflow-wrap:anywhere">' + k(e.ad) + "</h3><p>" + k(e.sarkici) + " · " + k(e.menajer || "") + " · " + e.gun + " gün" + (e.klip ? " + klip" : "") + (e.kalite != null ? " · ★ " + puan(e.kalite) : "") + "</p></div></div>";
      if (e.durum === "teklif") s += '<div class="mzk-uc"><div><b>' + kisa(e.ucret) + "</b><small>anlaşma bedeli</small></div><div><b>" + kisa(e.maliyet) + "</b><small>kayıt gideri</small></div><div><b>" + kisa(e.ucret - e.maliyet) + "</b><small>kalan</small></div></div>" + (v.yonetici ? '<button class="btn" onclick="mzkYap(\'teklif_cevap\',{eser:' + e.id + ',kabul:true},\'Kayıt başladı.\')">Kabul et, kayda başla</button><button class="btn ikinci" onclick="mzkYap(\'teklif_cevap\',{eser:' + e.id + ",kabul:false},'Reddedildi.')\">Geri çevir</button>" : "");
      else if (e.durum === "kayit") s += '<div class="mzk-not">Kayıt sürüyor. Bitiş: ' + tarih(e.bitis) + ".</div>";
      else { s += '<div class="mzk-uc"><div><b>' + sayi(e.dinlenme) + "</b><small>dinlenme</small></div><div><b>" + kisa(e.gelir * S.d.oran.yapim) + "</b><small>telif payın</small></div><div><b>" + (e.lisanslar || []).filter(function (l) { return l.durum === "kabul"; }).length + "</b><small>platform</small></div></div>";
        (e.lisanslar || []).forEach(function (l) { s += '<div class="mzk-satir"><div><b>' + k(l.platform) + "</b><small>Lisans " + tl(l.bedel) + (l.durum === "kabul" ? " · satıldı" : " · teklif") + "</small></div>" + (l.durum === "teklif" && v.yonetici ? '<button class="btn" onclick="mzkYap(\'lisans_cevap\',{lisans:' + l.id + ',kabul:true},\'Lisans satıldı.\')">Kabul</button><button class="btn ikinci" onclick="mzkYap(\'lisans_cevap\',{lisans:' + l.id + ",kabul:false},'Reddedildi.')\">Ret</button>" : "") + "</div>"; }); }
      return s + "</div>";
    }).join("") || '<div class="mzk-kart"><p>Henüz iş yok. Menajerlik şirketleri sana kayıt teklifi gönderir.</p></div>');
    return h;
  }

  /* ---------- müzik platformu ---------- */
  function platformHtml(v) {
    var kat = (v.katalog || []).filter(function (x) { return x.durum === "kabul"; }), bek = (v.katalog || []).filter(function (x) { return x.durum === "teklif"; }), kap = v.sunucu * 2, dun = v.dun || {};
    var h = '<div class="mzk-uc"><div><b>' + sayi(dun.adet) + "</b><small>dünkü dinlenme</small></div><div><b>" + kisa((dun.gelir || 0) * S.d.oran.platform) + "</b><small>dünkü payın</small></div><div><b>" + kat.length + "</b><small>eser</small></div></div>";
    h += '<div class="mzk-kart"><h3>Sunucu kapasitesi</h3><div class="mzk-cubuk"><i style="width:' + Math.min(100, kap > 0 ? Math.round((dun.adet || 0) * 100 / kap) : 0) + '%"></i></div><p>Günde en çok ' + sayi(kap) + " dinlenme taşırsın; fazlası kaybolur. Her " + sayi(v.sunucu_blok) + " dinleyicilik sunucunun günlük gideri " + kisa(v.sunucu_gider) + ".</p>"
      + (v.yonetici ? '<button class="btn ikinci" onclick="mzkYatirim(\'m_sunucu_al\',\'Sunucu kapasitesi al\',\'Bedeli ' + kisa(v.sunucu_bedel) + "; günlük gider " + kisa(v.sunucu_gider) + ' artar.\',\'Sunucu kapasitesi arttı.\')">Sunucu kapasitesi al (' + kisa(v.sunucu_bedel) + ")</button>" : "") + "</div>";
    h += '<div class="mzk-bas"><b>KATALOG</b><span>' + kat.length + " eser</span></div>" + (kat.length ? '<div class="mzk-serit">' + kat.map(function (e) { return '<button type="button" class="mzk-parca" style="width:92px" onclick="mzkSozler(' + e.eser + ')">' + kapak(e.tur, e.tip, e.ad, 92) + "<b>" + k(e.ad) + "</b><small>" + k(e.sarkici) + " · " + (e.hafta || 1) + ". hafta</small></button>"; }).join("") + "</div>" : '<div class="mzk-kart"><p>Kataloğun boş. Aşağıdaki pazardan lisans al; eser sayın arttıkça dinlenme payın artar.</p></div>');
    if (bek.length) h += '<div class="mzk-kart">' + bek.map(function (e) { return '<div class="mzk-satir"><div><b>' + k(e.ad) + "</b><small>Teklifin " + tl(e.bedel) + " · yapım şirketinin yanıtı bekleniyor</small></div></div>"; }).join("") + "</div>";
    h += '<div class="mzk-bas"><b>LİSANS PAZARI</b><span></span></div><div class="mzk-kart">' + ((v.pazar || []).map(function (e) {
      return '<div class="mzk-satir">' + kapak(e.tur, e.tip, e.ad, 48) + "<div><b>" + k(e.ad) + "</b><small>" + k(e.sarkici) + " · " + (e.tip === "album" ? "Albüm" : "Single") + (e.klip ? " · klipli" : "") + " · ★ " + puan(e.kalite) + " · bant " + kisa(e.taban) + " – " + kisa(e.tavan) + "</small></div>" + (v.yonetici ? '<button class="btn" onclick="mzkLisans(' + e.eser + "," + e.taban + "," + e.tavan + ')">Teklif ver</button>' : "") + "</div>"; }).join("") || "<p>Şu an lisansı alınabilecek eser yok.</p>") + "</div>";
    return h;
  }
  window.mzkLisans = function (e, taban, tavan) { tutarSor("Lisans teklifi", "Bant " + tl(taban) + " – " + tl(tavan) + ". Yapım şirketi kabul ederse bedel platform kasasından ödenir ve eser kataloğuna girer. Ayrıca her dinlenmeden telif payı ödenir.", taban, "Teklif ver", function (x) { yap("lisans_teklif", { isletme: S.acik, eser: e, bedel: x }, "Teklif gönderildi."); }); };

  /* ---------- Menü girişi (premium_arayuz.js: Sinema ve Dizi'den sonra) ---------- */
  window.muzikSektoruAcik = function () {
    try { if (typeof API !== "undefined" && API && typeof D !== "undefined" && D && D.durum) durumAl(false, 300000).then(function () {}, function () {}); } catch (_) {}
    // 10.12.2026 (Ercan): durum henüz gelmediyse kart gizlenmez (önceden Medya ilk açılışta Sinema/Müzik görünmüyordu);
    // sunucu sektörü kapalı derse "so-sektor-durum" olayıyla ekran yeniden çizilir.
    return S.d ? !!S.d.aktif : true;
  };
  window.muzikSektoruKapali = function () { return !!(S.d && !S.d.aktif); };
  setTimeout(function tazele() { try { window.muzikSektoruAcik(); } catch (_) {} if (!S.d) setTimeout(tazele, 15000); }, 7000);
})();
