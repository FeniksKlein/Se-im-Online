/* 09.12.2026 · SİNEMA VE DİZİ SEKTÖRÜ. Arka uç: sql/zz_20261209_sinema_sektoru.sql (sinema_durum, sinema_isletme, sinema_islem).
   Menüde giriş karosu + sektör ana ekranı + işletme ekranları (yapım, cast ajansı, sinema, yayın platformu) + aktörlük.
   Bütün yetki ve tutar denetimi sunucudadır; ekran yalnız gösterir ve ister. */
(function () {
  "use strict";
  if (window.SO_SINEMA_SEKTORU_V1) return;
  window.SO_SINEMA_SEKTORU_V1 = true;

  var S = { d: null, at: 0, v: null, acik: null };
  var TUR = { siyasi_gerilim: "Siyasi gerilim", dram: "Dram", komedi: "Komedi", macera: "Macera", romantik: "Romantik", belgesel: "Belgesel" };
  var ISL = { yapim: "Yapım Şirketi", ajans: "Cast Ajansı", sinema: "Sinema", platform: "Yayın Platformu" };
  var ROL = { bas: "Başrol", yardimci: "Yardımcı rol", yan: "Yan rol" };
  var DURUM = { kadro: "Kadro kuruluyor", cekim: "Çekimde", hazir: "Vizyona hazır", vizyon: "Vizyonda", bitti: "Vizyondan kalktı" };

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function tl(n) { return Math.round(Number(n || 0)).toLocaleString("tr-TR") + " ₺"; }
  function kisa(n) { n = Number(n || 0); return n >= 1e6 ? (n / 1e6).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + " mn ₺" : n >= 1e4 ? Math.round(n / 1e3).toLocaleString("tr-TR") + " bin ₺" : tl(n); }
  function sayi(n) { return Math.round(Number(n || 0)).toLocaleString("tr-TR"); }
  function puan(p) { return p == null ? "–" : Number(p).toLocaleString("tr-TR", { minimumFractionDigits: 1, maximumFractionDigits: 1 }); }
  function tarih(x) { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); }
  function el(id) { return document.getElementById(id); }
  function il(id) { return typeof ilAd === "function" ? ilAd(id) : "İl " + id; }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function yildizlar(y) { var n = Math.round(Number(y || 0) / 20), h = ""; for (var i = 0; i < 5; i++) h += '<i class="' + (i < n ? "d" : "") + '">★</i>'; return '<span class="sdz-yildiz" aria-label="Yıldız gücü ' + Math.round(y || 0) + ' / 100">' + h + "</span>"; }

  /* ---------- afişler: türe göre çizilir, renk tonu filmin adından gelir ---------- */
  var AFIS = {
    siyasi_gerilim: ['#7A1420', '<polygon points="60,-10 6,160 114,160" fill="#F6F1E7" opacity=".14"/><rect x="53" y="56" width="14" height="26" rx="1" fill="#FFC857" transform="rotate(12 60 69)"/><rect x="36" y="78" width="48" height="50" rx="3" fill="#F6F1E7"/><rect x="48" y="86" width="24" height="4" rx="2" fill="#7A1420"/>'],
    dram: ['#14213D', '<circle cx="82" cy="42" r="18" fill="#F6F1E7"/><circle cx="91" cy="36" r="16" fill="#14213D"/><path d="M0 118 Q30 94 60 110 T120 102 V160 H0z" fill="#0A1226"/><path d="M0 136 Q40 118 80 132 T120 128 V160 H0z" fill="#060B18"/>'],
    komedi: ['#D9A441', '<path d="M0 0h36c-4 52-10 104-36 160z" fill="#9B1B30"/><path d="M120 0H84c4 52 10 104 36 160z" fill="#9B1B30"/><rect x="57" y="64" width="6" height="60" fill="#17151D"/><rect x="51" y="40" width="18" height="30" rx="9" fill="#17151D"/><rect x="42" y="124" width="36" height="6" rx="3" fill="#17151D"/>'],
    macera: ['#0F4C5C', '<path d="M60 70 L16 160 M60 70 L104 160" stroke="#F6F1E7" stroke-width="3" fill="none"/><path d="M44 104h32M36 122h48M27 142h66" stroke="#F6F1E7" stroke-width="3"/><rect x="40" y="26" width="40" height="52" rx="9" fill="#F6F1E7"/><rect x="47" y="35" width="26" height="16" rx="3" fill="#0F4C5C"/><circle cx="60" cy="64" r="6" fill="#FFC857"/>'],
    romantik: ['#8E2F5C', '<path d="M60 118 C20 88 24 52 46 52 c9 0 14 7 14 12 c0-5 5-12 14-12 c22 0 26 36-14 66z" fill="#F6F1E7"/><circle cx="26" cy="30" r="2" fill="#FFC857"/><circle cx="98" cy="40" r="2" fill="#FFC857"/><circle cx="90" cy="130" r="2" fill="#FFC857"/>'],
    belgesel: ['#2F4B3A', '<circle cx="60" cy="74" r="34" fill="#17151D"/><circle cx="60" cy="74" r="24" fill="none" stroke="#F6F1E7" stroke-width="3"/><circle cx="60" cy="74" r="10" fill="#FFC857"/><rect x="34" y="24" width="52" height="10" rx="3" fill="#17151D"/>'],
    ithal: ['#3A3646', '<circle cx="60" cy="74" r="34" fill="none" stroke="#F6F1E7" stroke-width="3"/><ellipse cx="60" cy="74" rx="14" ry="34" fill="none" stroke="#F6F1E7" stroke-width="3"/><path d="M26 74h68M32 54h56M32 94h56" stroke="#F6F1E7" stroke-width="3"/>']
  };
  function afis(tur, ad, g) {
    var a = AFIS[tur] || AFIS.ithal;
    return '<svg class="sdz-afis" role="img" aria-label="' + k(ad) + ' afişi" viewBox="0 0 120 160" preserveAspectRatio="xMidYMid slice" style="width:' + g + "px;height:" + Math.round(g * 4 / 3) + 'px"><rect width="120" height="160" fill="' + a[0] + '"/>' + a[1] + "</svg>";
  }

  function stil() {
    if (el("snStil")) return;
    var s = document.createElement("style"); s.id = "snStil";
    s.textContent = ".sdz-giris{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:64px;margin:6px 0 10px;padding:12px 14px;border-radius:18px;border:1px solid rgba(255,200,87,.45);background:#17151D;color:#F6F1E7;font:inherit;text-align:left;cursor:pointer}.sdz-giris>span{flex:1;min-width:0}.sdz-giris b{display:block;font-size:17px}.sdz-giris small{display:block;font-size:14px;line-height:1.4;margin-top:3px;color:#B3ACBF;overflow-wrap:anywhere}.sdz-giris i{font-style:normal;font-size:24px;color:#FFC857}"
      + ".sn{color:#F6F1E7}.sdz-tabela{border:2px solid #FFC857;border-radius:16px;background:#17151D;padding:10px 14px;text-align:center;margin-bottom:14px}.sdz-tabela .amp{display:flex;justify-content:space-between}.sdz-tabela .amp i{width:6px;height:6px;border-radius:3px;background:#FFC857}.sdz-tabela small{display:block;font-size:12px;letter-spacing:2px;color:#B3ACBF;margin-top:8px}.sdz-tabela h2{margin:2px 0 8px;font-size:30px;font-weight:850;letter-spacing:1px;line-height:1.1}"
      + ".sdz-bas{display:flex;justify-content:space-between;align-items:baseline;gap:10px;margin:16px 0 8px}.sdz-bas b{font-size:18px;letter-spacing:.5px}.sdz-bas span{font-size:13px;color:#B3ACBF}"
      + ".sdz-serit{display:flex;gap:12px;overflow-x:auto;padding-bottom:6px;-webkit-overflow-scrolling:touch}.sdz-film{flex:none;width:112px;position:relative}.sdz-film .no{position:absolute;left:6px;top:6px;width:26px;height:26px;border-radius:13px;background:#0C0B10;color:#FFC857;font-weight:800;font-size:15px;display:flex;align-items:center;justify-content:center}.sdz-film b{display:block;font-size:14px;margin-top:6px;overflow-wrap:anywhere}.sdz-film small{display:block;font-size:13px;color:#B3ACBF;margin-top:2px}"
      + ".sdz-afis{border-radius:10px;display:block;flex:none}"
      + ".sdz-kart{background:#17151D;border:1px solid #322E3D;border-radius:14px;padding:14px;margin-bottom:10px}.sdz-kart h3{margin:0;font-size:17px}.sdz-kart p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:#B3ACBF;overflow-wrap:anywhere}"
      + ".sdz-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}.sdz-kutu{background:#17151D;border:1px solid #322E3D;border-radius:14px;padding:12px;color:inherit;font:inherit;text-align:left;cursor:pointer;min-height:104px}.sdz-kutu b{display:block;font-size:15px}.sdz-kutu em{display:block;font-style:normal;font-size:17px;font-weight:800;color:#FFC857;margin-top:6px}.sdz-kutu small{display:block;font-size:13px;color:#B3ACBF;margin-top:4px}"
      + ".sdz-uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-bottom:10px}.sdz-uc div{background:#17151D;border-radius:12px;padding:12px 10px}.sdz-uc b{display:block;font-size:17px;font-weight:800;overflow-wrap:anywhere}.sdz-uc small{display:block;font-size:13px;color:#B3ACBF;margin-top:3px}"
      + ".sdz-satir{display:flex;align-items:center;gap:12px;padding:10px 0;border-bottom:1px solid #322E3D}.sdz-satir:last-child{border:0}.sdz-satir>div{flex:1;min-width:0}.sdz-satir b{display:block;font-size:15px;overflow-wrap:anywhere}.sdz-satir small{display:block;font-size:13.5px;color:#B3ACBF;margin-top:2px;overflow-wrap:anywhere}.sdz-satir .btn{width:auto;min-height:44px;margin:0;padding:0 14px;flex:none}"
      + ".sdz-cip{display:inline-block;padding:4px 10px;border-radius:12px;background:#211E29;font-size:13px;font-weight:700;color:#FFC857}.sdz-cip.y{color:#6FD39A}.sdz-cip.k{color:#FF9E8F}"
      + ".sdz-yildiz i{font-style:normal;color:#4A4556;font-size:15px}.sdz-yildiz i.d{color:#FFC857}"
      + ".sdz-klaket{height:18px;border-radius:14px 14px 0 0;background:repeating-linear-gradient(115deg,#F6F1E7 0 22px,#0C0B10 22px 44px);margin:-14px -14px 12px}"
      + ".sdz-koltuk{display:grid;grid-template-columns:repeat(12,minmax(0,1fr));gap:4px;margin:8px 0}.sdz-koltuk i{height:9px;border-radius:4px 4px 2px 2px;background:#3A3646}.sdz-koltuk i.d{background:#FFC857}"
      + ".sdz-bilet{position:relative;background:#F6F1E7;color:#0C0B10;border-radius:12px;padding:12px 18px;display:flex;align-items:center;gap:14px;margin:12px 0}.sdz-bilet:before,.sdz-bilet:after{content:'';position:absolute;top:50%;width:18px;height:18px;margin-top:-9px;border-radius:9px;background:var(--zemin,#0f1524)}.sdz-bilet:before{left:-9px}.sdz-bilet:after{right:-9px}.sdz-bilet>b{font-size:24px;font-weight:850;padding-right:14px;border-right:2px dashed #8A8494}.sdz-bilet div{flex:1;font-size:14px;line-height:1.6}"
      + ".sdz-cubuk{height:10px;border-radius:5px;background:#322E3D;overflow:hidden;margin:8px 0}.sdz-cubuk i{display:block;height:100%;background:#FFC857;border-radius:5px}"
      + ".sdz-pay{display:flex;gap:3px;height:28px;border-radius:8px;overflow:hidden;margin:8px 0}.sdz-pay i{font-style:normal;font-size:12px;font-weight:800;color:#0C0B10;display:flex;align-items:center;justify-content:center}"
      + ".sdz-not{font-size:14.5px;line-height:1.5;padding:12px;border-radius:12px;background:#211E29;margin:10px 0;overflow-wrap:anywhere}.sdz-not.uyari{background:rgba(240,69,75,.16)}.sdz-not.iyi{background:rgba(72,199,142,.16)}"
      + ".sdz-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.sdz-form input,.sdz-form select{width:100%;min-width:0;box-sizing:border-box;display:block;font-size:16px!important;min-height:48px;color-scheme:dark}.sdz-form .btn{margin-top:12px}"
      + ".sdz-hero{position:relative;border-radius:16px;overflow:hidden;margin-bottom:12px}.sdz-hero .sdz-afis{width:100%!important;height:190px!important;border-radius:0}.sdz-hero div{position:absolute;left:0;right:0;bottom:0;padding:14px;background:rgba(12,11,16,.72)}.sdz-hero b{display:block;font-size:22px;font-weight:850}.sdz-hero small{font-size:13.5px;color:#F6F1E7}";
    document.head.appendChild(s);
  }

  /* ---------- veri ---------- */
  // Gündem kartı 5 dakikada bir, sektör ekranları dakikada bir tazelenir (sunucu yükü).
  function durumAl(zorla, sure) {
    if (!zorla && S.d && Date.now() - S.at < (sure || 60000)) return Promise.resolve(S.d);
    return API.rpc("sinema_durum").then(function (v) {
      // 10.12.2026: durum ilk kez gelince ya da açık/kapalı değişince Medya vitrini ve menü yeniden çizilir
      var once = S.d ? !!S.d.aktif : true; S.d = v; S.at = Date.now();
      if (once !== !!(v && v.aktif)) { try { window.dispatchEvent(new CustomEvent("so-sektor-durum", { detail: "sinema" })); } catch (_) {} }
      return v;
    });
  }
  function yap(islem, veri, mesaj) {
    return API.rpc("sinema_islem", { p_islem: islem, p_veri: veri || {} }).then(function (r) {
      if (mesaj) toast(mesaj); if (typeof modalKapat === "function") modalKapat(); S.at = 0; yenile(); return r;
    }, function (err) { hata(err); throw err; });
  }
  function yenile() { if (S.acik) isletmeCiz(); else anaCiz(); }
  function tutarSor(baslik, aciklama, varsayilan, buton, fn) {
    modal('<div class="sdz-form"><h3>' + k(baslik) + '</h3><p class="alt">' + aciklama + '</p><label for="snTutar">Tutar (₺)</label><input id="snTutar" type="number" inputmode="numeric" min="1" value="' + (varsayilan || "") + '"><button class="btn" id="snTamam">' + k(buton) + '</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("snTamam").onclick = function () { var x = Math.round(Number(el("snTutar").value)); if (!(x > 0)) return toast("Geçerli bir tutar yaz.", true); fn(x); };
  }

  /* ---------- ana ekran ---------- */
  function ampuller() { var h = ""; for (var i = 0; i < 16; i++) h += "<i></i>"; return '<div class="amp" aria-hidden="true">' + h + "</div>"; }
  function aktorKart(d) {
    var a = d.aktor, h = '<div class="sdz-kart"><h3>Aktörlük</h3>';
    if (!a) {
      h += "<p>Bir cast ajansına kaydol, filmlerde rol al. Şartlar: en az " + d.kidem_sart.aktor + " kıdem, 14 günlük hesap, ajansın kabulü ve " + kisa(d.bedel.egitim) + " oyunculuk eğitimi (3 gün). İlk 3 yapımda başrol verilmez.</p>";
      if (!d.ajanslar.length) h += '<div class="sdz-not">Henüz kurulmuş bir cast ajansı yok.</div>';
      else h += '<div class="sdz-form"><label for="snAjans">Ajans</label><select id="snAjans">' + d.ajanslar.map(function (x) { return '<option value="' + x.id + '">' + k(x.ad) + " (" + x.aktor + "/" + x.kota + ")</option>"; }).join("") + '</select><button class="btn" onclick="snIslem(\'basvur\')">Ajansa başvur</button></div>';
    } else if (a.durum === "basvuru") h += "<p>" + (a.ajans ? k(a.ajans) + " ajansına başvurun değerlendiriliyor." : "Ajansın yok. Yeni bir ajansa başvur.") + '</p><button class="btn ikinci" onclick="snIslem(\'ayril\')">Başvuruyu geri çek</button>';
    else if (a.durum === "kabul") h += "<p>" + k(a.ajans) + " seni kabul etti. Eğitim " + kisa(d.bedel.egitim) + " tutar ve 3 gün sürer.</p>" + '<button class="btn" onclick="snIslem(\'egitim\')">Eğitimi başlat</button>';
    else if (a.durum === "egitim") h += "<p>Oyunculuk eğitimindesin. Bitiş: " + tarih(a.egitim_bitis) + ".</p>";
    else {
      h += '<p style="color:#F6F1E7">' + yildizlar(a.yildiz) + " " + Math.round(a.yildiz) + " / 100 · " + k(a.ajans || "ajanssız") + '</p><div class="sdz-uc" style="margin-top:10px"><div><b>' + a.yapim + "</b><small>yapım</small></div><div><b>" + sayi(a.izlenme) + "</b><small>izlenme</small></div><div><b>" + puan(a.puan) + "</b><small>ortalama puan</small></div></div>";
      (d.tekliflerim || []).forEach(function (t) {
        h += '<div class="sdz-satir"><div><b>' + k(t.ad) + " · " + ROL[t.rol] + "</b><small>" + k(t.yapim) + " · " + t.sure + " gün · eline geçecek " + tl(t.net) + (t.durum === "kabul" ? (t.film_durum === "cekim" ? " · çekim bitişi " + tarih(t.bitis) : " · kabul ettin, kadro bekleniyor") : "") + "</small></div>"
          + (t.durum === "teklif" ? '<button class="btn" onclick="snRol(' + t.film + "," + t.no + ',true)">Kabul</button><button class="btn ikinci" onclick="snRol(' + t.film + "," + t.no + ',false)">Ret</button>' : "") + "</div>";
      });
      if (!(d.tekliflerim || []).length) h += "<p>Şu an bekleyen rol teklifin yok.</p>";
    }
    return h + "</div>";
  }
  function anaCiz() {
    S.acik = null; stil();
    durumAl(false).then(function (d) {
      var kap = el("snKap"); if (!kap) return;
      if (!d.aktif) { kap.innerHTML = '<div class="sdz-kart"><h3>Çok yakında açılıyor</h3><p>Sinema ve Dizi sektörü açılmak üzere. Açılınca yapım şirketi, sinema, cast ajansı ve yayın platformu kurabilecek, oyuncu olabileceksin. Açılış oyun içinde haber olarak duyurulacak.</p></div>'; return; }
      var h = '<div class="sdz-tabela">' + ampuller() + "<small>BU HAFTA VİZYONDA</small><h2>SİNEMA VE DİZİ</h2>" + ampuller() + "</div>";
      h += '<div class="sdz-not">Bu hafta seyirci <b>' + k(TUR[d.trend] || d.trend) + "</b> türünü arıyor: bu türde çekilen filmin puanı 0,4 artar.</div>";
      var viz = (d.vizyon || []).slice().sort(function (a, b) { return b.hafta_gise - a.hafta_gise; });
      h += '<div class="sdz-bas"><b>HAFTANIN GİŞESİ</b><span>son 7 gün</span></div>';
      h += viz.length ? '<div class="sdz-serit">' + viz.slice(0, 10).map(function (f, i) {
        return '<div class="sdz-film">' + afis(f.tur, f.ad, 112) + '<span class="no">' + (i + 1) + "</span><b>" + k(f.ad) + "</b><small>★ " + puan(f.puan) + " · " + kisa(f.hafta_gise) + "</small><small>" + k(f.yapim) + "</small></div>";
      }).join("") + "</div>" : '<div class="sdz-kart"><p>Henüz vizyonda film yok.</p></div>';
      if ((d.isletmelerim || []).length) {
        h += '<div class="sdz-bas"><b>İŞLETMELERİM</b><span></span></div><div class="sdz-kart">' + d.isletmelerim.map(function (x) {
          return '<div class="sdz-satir"><div><b>' + k(x.ad) + "</b><small>" + ISL[x.tur] + (x.tur === "sinema" ? " · " + k(il(x.il)) : "") + " · kasa " + kisa(x.kasa) + " · payın %" + Number(x.pay).toLocaleString("tr-TR", { maximumFractionDigits: 1 }) + '</small></div><button class="btn" onclick="snAc(' + x.id + ')">Aç</button></div>';
        }).join("") + "</div>";
      }
      h += aktorKart(d);
      h += '<div class="sdz-bas"><b>SEKTÖRE GİR</b><span>kıdemin ' + d.kidem + '</span></div><div class="sdz-izgara">' + ["yapim", "ajans", "sinema", "platform"].map(function (t) {
        var b = t === "sinema" ? kisa(d.bedel.sinema_min).replace(" ₺", "") + " – " + kisa(d.bedel.sinema_max) : kisa(d.bedel[t]);
        return '<button class="sdz-kutu" onclick="snKur(\'' + t + '\')"><span class="sdz-cip' + (d.kidem >= d.kidem_sart[t] ? " y" : " k") + '">Kıdem ' + d.kidem_sart[t] + "</span><b style=\"margin-top:8px\">" + ISL[t] + "</b><em>" + b + "</em><small>+ " + kisa(d.sermaye[t]) + " işletme sermayesi</small></button>";
      }).join("") + "</div>";
      if ((d.kuruluslar || []).length) {
        h += '<div class="sdz-bas"><b>ORTAK ARAYAN KURULUŞLAR</b><span></span></div>' + d.kuruluslar.map(function (x) {
          return '<div class="sdz-kart"><h3>' + k(x.ad) + "</h3><p>" + ISL[x.tur] + " · " + k(il(x.il)) + " · kurucu " + k(x.kurucu) + " · son gün " + tarih(x.bitis) + '</p><div class="sdz-cubuk"><i style="width:' + Math.min(100, Math.round(x.toplanan * 100 / x.hedef)) + '%"></i></div><p>' + kisa(x.toplanan) + " / " + kisa(x.hedef) + (x.benim > 0 ? " · senin payın " + kisa(x.benim) : "") + '</p><button class="btn" onclick="snKatil(' + x.id + "," + (x.hedef - x.toplanan) + ')">Sermaye koy, ortak ol</button>' + (x.benim > 0 ? '<button class="btn ikinci" onclick="snPayCek(' + x.id + "," + x.benim + ')">Payımı geri çek</button>' : "") + "</div>";
        }).join("");
      }
      var l = d.liste || {};
      if ((l.aktor || []).length) h += '<div class="sdz-bas"><b>HAFTANIN OYUNCULARI</b><span></span></div><div class="sdz-kart">' + l.aktor.slice(0, 5).map(function (x, i) { return '<div class="sdz-satir"><div><b>' + (i + 1) + ". " + k(x.ad) + "</b><small>" + x.yapim + " yapım</small></div>" + yildizlar(x.yildiz) + "</div>"; }).join("") + "</div>";
      if ((l.platform || []).length) h += '<div class="sdz-bas"><b>PLATFORMLAR</b><span>abone</span></div><div class="sdz-kart">' + l.platform.slice(0, 5).map(function (x, i) { return '<div class="sdz-satir"><div><b>' + (i + 1) + ". " + k(x.ad) + "</b></div><b>" + sayi(x.abone) + "</b></div>"; }).join("") + "</div>";
      h += '<div class="sdz-not">Bu sektörde kimse tek başına kazanamaz: yapımcının filmi ancak oyuncuların sinemalarında ve yayın platformlarında gelir getirir; sinema ve platform da ancak yapımcıların filmleriyle seyirci ve abone bulur; filmler aktörsüz çekilemez, aktörler ajanssız çalışamaz.</div>';
      h += '<div class="sdz-not">Kuruluş bedeli oyundan silinir; işletme sermayesi kasada kalır. İlk ' + d.oran.kar_kilit_gun + " gün kâr dağıtılamaz; sonra haftada birikmiş kârın en çok %" + Math.round(d.oran.kar_hafta_oran * 100) + "'i dağıtılır.</div>";
      kap.innerHTML = h;
    }, function (err) { var kap = el("snKap"); if (kap) kap.innerHTML = '<div class="sdz-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }
  window.sinemaSektoruEkrani = function () { stil(); S.acik = null; iskelet("Sinema ve Dizi", '<div class="sn" id="snKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); anaCiz(); };
  window.sinemaSektoruAc = function () { ekranAc(window.sinemaSektoruEkrani); };
  window.snIslem = function (i) { var v = {}; if (i === "basvur") v.ajans = Number(el("snAjans").value); yap(i, v, i === "basvur" ? "Başvurun ajansa iletildi." : i === "egitim" ? "Eğitim başladı." : "Tamam."); };
  window.snRol = function (f, no, kabul) { yap("rol_cevap", { film: f, no: no, kabul: kabul }, kabul ? "Rolü kabul ettin." : "Teklifi geri çevirdin."); };
  window.snKatil = function (id, kalan) {
    tutarSor("Kuruluşa ortak ol", "Koyduğun tutar kadar pay alırsın; en büyük pay kurucuda kalır. Hedef 7 günde dolmazsa paran iade edilir. Kalan: " + tl(kalan) + ".", "", "Sermaye koy", function (x) { yap("kurulus_katil", { kurulus: id, tutar: x }, "Sermayen kondu."); });
  };
  window.snPayCek = function (id, pay) {
    tutarSor("Payımı geri çek", "Kuruluş tamamlanmadan koyduğun sermayeyi geri alabilirsin. Payın " + tl(pay) + ". Kısmen çekersen en az 100.000 ₺ payın kalmalı. Kurucu payının tamamını çekerse kuruluş iptal olur ve herkesin parası iade edilir.", String(pay), "Geri çek", function (x) { yap("kurulus_cek", { kurulus: id, tutar: x }, "Sermayen cüzdanına iade edildi."); });
  };
  window.snKur = function (t) {
    var d = S.d, top = t === "sinema" ? null : d.bedel[t] + d.sermaye[t];
    modal('<div class="sdz-form"><h3>' + ISL[t] + " kur</h3><p class=\"alt\">Kuruluş bedeli " + (t === "sinema" ? kisa(d.bedel.sinema_min) + " – " + kisa(d.bedel.sinema_max) + " (ile göre; " + k(il(d.il)) + " için " + kisa(d.bedel.sinema_il) + ")" : kisa(d.bedel[t])) + " oyundan silinir. Ayrıca " + kisa(d.sermaye[t]) + " işletme sermayesi kasada kalır." + (top ? " Toplam " + kisa(top) + "." : "") + " Tamamını tek başına karşılayabilir ya da bir kısmını koyup ortak arayabilirsin; 7 günde dolmazsa paran iade edilir. Gerekenden fazlası çekilmez.</p>"
      + '<label for="snAd">İşletmenin adı</label><input id="snAd" maxlength="40" autocomplete="off">'
      + '<label for="snIl">İl</label><select id="snIl">' + VERI.iller.map(function (x) { return '<option value="' + x.id + '"' + (x.id === d.il ? " selected" : "") + ">" + k(x.ad) + "</option>"; }).join("") + "</select>"
      + '<label for="snTutar">Senin koyacağın tutar (₺)</label><input id="snTutar" type="number" inputmode="numeric" min="100000" value="' + (top || "") + '">'
      + '<button class="btn" id="snTamam">Kuruluşu başlat</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("snTamam").onclick = function () { yap("kurulus_ac", { tur: t, ad: el("snAd").value, il: Number(el("snIl").value), tutar: Math.round(Number(el("snTutar").value)) }, "Kuruluş başladı."); };
  };

  /* ---------- işletme ekranı ---------- */
  window.snAc = function (id) { S.acik = id; ekranAc(window.sinemaIsletmeEkrani); };
  window.sinemaIsletmeEkrani = function () { stil(); iskelet("Sinema ve Dizi", '<div class="sn" id="snKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); isletmeCiz(); };
  function isletmeCiz() {
    var id = S.acik;
    Promise.all([API.rpc("sinema_isletme", { p_id: id }), durumAl(false)]).then(function (r) {
      var v = S.v = r[0], kap = el("snKap"); if (!kap || S.acik !== id) return;
      var h = '<div class="sdz-kart"><div class="sdz-cip">' + ISL[v.tur] + (v.tur === "sinema" ? " · " + k(il(v.il)) : "") + '</div><h3 style="font-size:22px;margin-top:8px">' + k(v.ad) + '</h3><div class="sdz-uc" style="margin:12px 0 0"><div><b>' + kisa(v.kasa) + "</b><small>kasa</small></div><div><b>" + kisa(v.gider) + "</b><small>günlük gider</small></div><div><b>" + kisa(v.sermaye) + "</b><small>sermaye</small></div></div>"
        + "<p>Ortaklar: " + (v.ortaklar || []).map(function (o) { return k(o.ad) + " %" + Number(o.pay).toLocaleString("tr-TR", { maximumFractionDigits: 1 }); }).join(", ") + "</p>"
        + '<button class="btn ikinci" onclick="snSermaye()">Kasaya sermaye koy</button>'
        + (v.yonetici ? '<button class="btn ikinci" onclick="snKar()">Kâr payı dağıt (bu hafta en çok ' + kisa(v.kar_izin) + ")</button>" : "") + "</div>";
      h += v.tur === "yapim" ? yapimHtml(v) : v.tur === "ajans" ? ajansHtml(v) : v.tur === "sinema" ? sinemaHtml(v) : platformHtml(v);
      h += '<details class="sdz-kart"><summary style="font-size:16px;font-weight:700;min-height:44px;display:flex;align-items:center;cursor:pointer">Kasa hareketleri</summary>' + ((v.hareket || []).map(function (x) {
        return '<div class="sdz-satir"><div><b>' + k(x.aciklama) + "</b><small>" + tarih(x.zaman) + '</small></div><b style="color:' + (x.tutar < 0 ? "#FF9E8F" : "#6FD39A") + '">' + (x.tutar > 0 ? "+" : "") + sayi(x.tutar) + "</b></div>";
      }).join("") || "<p>Henüz hareket yok.</p>") + "</details>";
      kap.innerHTML = h;
    }, function (err) { var kap = el("snKap"); if (kap) kap.innerHTML = '<div class="sdz-kart"><h3>Açılamadı</h3><p>' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</p></div>"; });
  }
  window.snSermaye = function () { tutarSor("Kasaya sermaye koy", "Cüzdanından işletme kasasına geçer. Pay oranları değişmez; sermaye olarak kasada kalır ve kâr payı diye dağıtılamaz.", "", "Sermaye koy", function (x) { yap("sermaye_koy", { isletme: S.acik, tutar: x }, "Sermaye kasaya geçti."); }); };
  window.snKar = function () {
    var v = S.v;
    if (!(v.kar_izin > 0)) return toast(new Date(v.kar_acilis) > new Date() ? "Kâr dağıtımı " + tarih(v.kar_acilis) + " tarihinde açılır." : "Bu hafta dağıtılabilir kâr yok. Sermaye dağıtılamaz.", true);
    tutarSor("Kâr payı dağıt", "Ortaklara payları oranında cüzdanlarına geçer. Bu hafta en çok " + tl(v.kar_izin) + " dağıtabilirsin.", v.kar_izin, "Dağıt", function (x) { yap("kar_dagit", { isletme: S.acik, tutar: x }, "Kâr payı dağıtıldı."); });
  };

  window.snYatirim = function (islem, baslik, metin, mesaj) { onayla(baslik, metin + " Tutar işletme kasasından ödenir ve geri alınmaz.", baslik).then(function (e) { if (e) yap(islem, { isletme: S.acik }, mesaj); }); };

  /* ---------- yapım ---------- */
  function yapimHtml(v) {
    var h = '<div class="sdz-not">Çekim ekibi: <b>' + v.yapim_hat + "</b>. Aynı anda " + v.yapim_hat + " yapım hazırlayabilirsin.</div>"
      + (v.yonetici && v.yapim_hat < v.ekip_azami ? '<button class="btn ikinci" onclick="snYatirim(\'ekip_kur\',\'Yeni çekim ekibi kur\',\'Bedeli ' + kisa(v.ekip_bedel) + "; günlük gider " + kisa(v.ekip_gider) + ' artar. Aynı anda bir yapım daha çekebilirsin.\',\'Çekim ekibi kuruldu.\')">Yeni çekim ekibi kur (' + kisa(v.ekip_bedel) + ")</button>" : "")
      + '<button class="btn" onclick="snFilmForm()">Yeni film hazırla</button>' + (v.plato ? '<div class="sdz-not iyi">Kendi platon var: plato çekimlerinde mekân ücreti ödemezsin.</div>' : v.yonetici ? '<button class="btn ikinci" onclick="snPlato()">Plato kur (' + kisa(v.plato_bedel) + ", kasadan)</button>" : "");
    (v.filmler || []).forEach(function (f) {
      h += '<div class="sdz-kart"><div class="sdz-klaket" aria-hidden="true"></div><div style="display:flex;gap:12px">' + afis(f.tur, f.ad, 72) + '<div style="flex:1;min-width:0"><span class="sdz-cip">' + DURUM[f.durum] + '</span><h3 style="margin-top:6px;overflow-wrap:anywhere">' + k(f.ad) + "</h3><p>" + (TUR[f.tur] || f.tur) + " · " + f.sure + " gün · bütçe " + kisa(f.butce) + (f.puan != null ? " · ★ " + puan(f.puan) : "") + "</p></div></div>";
      if (f.durum === "kadro") {
        h += '<div class="sdz-pay" role="img" aria-label="Kadro bütçesinin rollere dağılımı">' + (f.roller || []).map(function (r) { return '<i style="width:' + r.pay + "%;background:" + (r.rol === "bas" ? "#FFC857" : r.rol === "yardimci" ? "#7FB2FF" : "#C9C2D6") + '">%' + Math.round(r.pay) + "</i>"; }).join("") + "</div>";
        (f.roller || []).forEach(function (r) {
          h += '<div class="sdz-satir"><div><b>' + ROL[r.rol] + " · " + (r.figuran ? "Figüran" : r.aktor ? k(r.aktor) : "boş") + "</b><small>%" + Number(r.pay).toLocaleString("tr-TR") + " · " + tl(r.ucret) + (r.durum === "teklif" ? " · yanıt bekleniyor" : r.durum === "kabul" && !r.figuran ? " · kabul etti" : "") + "</small></div>"
            + (r.durum === "bos" ? '<button class="btn" onclick="snAktorSec(' + f.id + "," + r.no + ",'" + r.rol + "')\">Aktör seç</button>" + (r.rol === "yan" ? '<button class="btn ikinci" onclick="snFilm(\'figuran\',' + f.id + "," + r.no + ')">Figüran</button>' : "") : '<button class="btn ikinci" onclick="snFilm(\'rol_bosalt\',' + f.id + "," + r.no + ')">Boşalt</button>') + "</div>";
        });
        h += '<div class="sdz-not">Kadro bütçesi ' + tl(f.kadro_butce) + ". Tahmini puan " + puan(f.tahmin - 0.5) + " – " + puan(f.tahmin + 0.5) + " (kadro tamamlandıkça değişir; kesin değildir). Figüran puanı düşürür. İlişkili oyuncu (ortak, aynı cihaz ya da davet bağı) varsa kadro bütçesi tabana iner.</div>"
          + '<button class="btn" onclick="snFilm(\'cekim_baslat\',' + f.id + ')">Çekime başla (' + kisa(f.butce) + ' kasadan)</button><button class="btn ikinci" onclick="snKadroButce(' + f.id + ')">Kadro bütçesini değiştir</button><button class="btn ikinci" onclick="snFilm(\'film_iptal\',' + f.id + ')">Yapımı iptal et</button>';
      } else if (f.durum === "cekim") h += '<div class="sdz-not">Çekim sürüyor. Bitiş: ' + tarih(f.bitis) + ". Puan çekim bitince belli olur.</div>";
      else if (f.durum === "hazir") h += '<button class="btn" onclick="snFilm(\'vizyon_ac\',' + f.id + ')">Vizyona aç (3 hafta)</button>';
      else {
        h += '<div class="sdz-uc" style="margin-top:10px"><div><b>' + kisa(f.gise) + "</b><small>toplam gişe</small></div><div><b>" + sayi(f.seyirci) + "</b><small>seyirci</small></div><div><b>" + kisa(f.gise * S.d.oran.yapim) + "</b><small>senin payın</small></div></div>";
        (f.lisanslar || []).forEach(function (l) {
          h += '<div class="sdz-satir"><div><b>' + k(l.platform) + "</b><small>Lisans " + tl(l.bedel) + (l.durum === "kabul" ? " · satıldı" : " · teklif") + "</small></div>" + (l.durum === "teklif" && v.yonetici ? '<button class="btn" onclick="snLisans(' + l.id + ',true)">Kabul</button><button class="btn ikinci" onclick="snLisans(' + l.id + ',false)">Ret</button>' : "") + "</div>";
        });
      }
      h += "</div>";
    });
    return h;
  }
  window.snPlato = function () { onayla("Plato kur", "Plato bedeli " + tl(S.v.plato_bedel) + " işletme kasasından ödenir ve geri alınmaz. Plato çekimlerinde mekân ücreti ödemezsin.", "Plato kur").then(function (e) { if (e) yap("plato_kur", { isletme: S.acik }, "Plato kuruldu."); }); };
  window.snFilm = function (i, f, no) { yap(i, { film: f, no: no }, i === "cekim_baslat" ? "Çekim başladı." : i === "vizyon_ac" ? "Film vizyona girdi." : "Tamam."); };
  window.snLisans = function (id, kabul) { yap("lisans_cevap", { lisans: id, kabul: kabul }, kabul ? "Lisans satıldı." : "Teklif geri çevrildi."); };
  window.snKadroButce = function (f) {
    var film = S.v.filmler.filter(function (x) { return x.id === f; })[0], b = S.v.fiyat.kadro[String(film.sure)];
    tutarSor("Kadro bütçesi", "Bu yapım için bant " + tl(b[0]) + " – " + tl(b[1]) + ". Bandın üstüne ancak kadronun yıldız gücü yettiği kadar çıkılır. Bütçe rollere sabit paylarla dağılır.", film.kadro_butce, "Kaydet", function (x) { yap("kadro_butce", { film: f, tutar: x }, "Kadro bütçesi güncellendi."); });
  };
  window.snAktorSec = function (f, no, rol) {
    var l = (S.v.aktorler || []).filter(function (a) { return rol !== "bas" || a.yapim >= 3; });
    modal("<h3>" + ROL[rol] + " için aktör seç</h3>" + (l.length ? l.map(function (a) {
      return '<div class="sdz-satir"><div><b>' + k(a.ad) + "</b><small>" + yildizlar(a.yildiz) + " · " + a.yapim + " yapım · " + k(a.ajans || "ajanssız") + (a.iliskili ? " · ilişkili taraf" : "") + '</small></div><button class="btn" onclick="snTeklif(' + f + "," + no + ",'" + a.id + "')\">Teklif et</button></div>";
    }).join("") : '<p class="alt">' + (rol === "bas" ? "Başrol için en az 3 yapımda oynamış etkin aktör yok." : "Etkin aktör yok.") + "</p>") + '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
  };
  window.snTeklif = function (f, no, a) { yap("rol_teklif", { film: f, no: no, aktor: a }, "Teklif gönderildi."); };
  window.snFilmForm = function () {
    var p = S.v.fiyat, sec = function (id, l) { return '<select id="' + id + '">' + l.map(function (x) { return '<option value="' + x[0] + '">' + k(x[1]) + "</option>"; }).join("") + "</select>"; };
    modal('<div class="sdz-form"><h3>Yeni film</h3><p class="alt">Süre uzadıkça, ekipman ve mekân iyileştikçe maliyet ve puan artar. Para çekim başlarken kasadan çıkar.</p>'
      + '<label for="snFAd">Filmin adı</label><input id="snFAd" maxlength="40" autocomplete="off">'
      + '<label for="snFTur">Tür</label>' + sec("snFTur", Object.keys(TUR).map(function (t) { return [t, TUR[t] + (t === S.v.trend ? " (bu hafta aranıyor)" : "")]; }))
      + '<label for="snFKonu">Konu (isteğe bağlı)</label><input id="snFKonu" maxlength="120" autocomplete="off">'
      + '<label for="snFSure">Çekim süresi</label>' + sec("snFSure", [[3, "3 gün · " + kisa(p.film_3) + " · en az 3 oyuncu"], [5, "5 gün · " + kisa(p.film_5) + " · en az 5 oyuncu"], [7, "7 gün · " + kisa(p.film_7) + " · en az 8 oyuncu"]])
      + '<label for="snFEkip">Ekipman</label>' + sec("snFEkip", [[0, "Standart · dahil"], [1, "Profesyonel · +" + kisa(p.ekip_1)], [2, "Sinema sınıfı · +" + kisa(p.ekip_2)]])
      + '<label for="snFMekan">Mekân</label>' + sec("snFMekan", (S.v.plato ? [["plato", "Kendi platon · ücretsiz"]] : []).concat([["kira", "Kiralık plato · " + kisa(p.kira) + "/gün"], ["doga", "Doğa çekimi · " + kisa(p.doga) + "/gün"]]))
      + '<button class="btn" id="snTamam">Yapımı aç, kadroyu kur</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    el("snTamam").onclick = function () { yap("film_ac", { isletme: S.acik, ad: el("snFAd").value, tur: el("snFTur").value, konu: el("snFKonu").value, sure: el("snFSure").value, ekipman: el("snFEkip").value, mekan: el("snFMekan").value }, "Yapım açıldı. Şimdi kadroyu kur."); };
  };

  /* ---------- cast ajansı ---------- */
  function ajansHtml(v) {
    var b = (v.aktorler || []).filter(function (a) { return a.durum === "basvuru"; }), kd = (v.aktorler || []).filter(function (a) { return a.durum !== "basvuru"; });
    var h = '<div class="sdz-not">Kadrondaki aktörlerin her rol ücretinin %' + Math.round(S.d.oran.komisyon * 100) + "'i ajans kasasına geçer. Kadro: " + kd.length + " / " + v.kota + ".</div>";
    h += '<div class="sdz-bas"><b>BAŞVURULAR</b><span>' + b.length + '</span></div><div class="sdz-kart">' + (b.map(function (a) {
      return '<div class="sdz-satir"><div><b>' + k(a.ad) + "</b><small>Kıdem " + a.kidem + "</small></div>" + (v.yonetici ? '<button class="btn" onclick="snAjansKarar(\'' + a.id + '\',true)">Kabul</button><button class="btn ikinci" onclick="snAjansKarar(\'' + a.id + "',false)\">Ret</button>" : "") + "</div>";
    }).join("") || "<p>Bekleyen başvuru yok.</p>") + "</div>";
    h += '<div class="sdz-bas"><b>KADRO</b><span></span></div><div class="sdz-kart">' + (kd.map(function (a) {
      return '<div class="sdz-satir"><div><b>' + k(a.ad) + "</b><small>" + (a.durum === "aktif" ? a.yapim + " yapım · " + sayi(a.izlenme) + " izlenme" : a.durum === "egitim" ? "eğitimde" : "eğitime başlamadı") + "</small></div>" + yildizlar(a.yildiz) + "</div>";
    }).join("") || "<p>Kadron boş.</p>") + "</div>";
    return h;
  }
  window.snAjansKarar = function (a, kabul) { yap("ajans_karar", { aktor: a, kabul: kabul }, kabul ? "Aktör kadroya alındı." : "Başvuru reddedildi."); };

  /* ---------- sinema ---------- */
  function koltuk(oran) { var n = Math.round(48 * Math.max(0, Math.min(1, oran))), h = ""; for (var i = 0; i < 48; i++) h += '<i class="' + ((i * 29 + 11) % 48 < n ? "d" : "") + '"></i>'; return '<div class="sdz-koltuk" role="img" aria-label="Doluluk yüzde ' + Math.round(oran * 100) + '">' + h + "</div>"; }
  function sinemaHtml(v) {
    var h = '<div class="sdz-uc"><div><b>' + sayi(v.il_seyirci) + "</b><small>ilin günlük seyircisi</small></div><div><b>" + sayi(v.salon_kap) + "</b><small>salon kapasitesi</small></div><div><b>" + sayi((v.hafta || []).reduce(function (a, x) { return a + Number(x.seyirci); }, 0)) + "</b><small>son 7 gün seyirci</small></div></div>";
    (v.salonlar || []).forEach(function (s) {
      var dolu = s.ad != null, oran = dolu ? (s.dun ? s.dun.seyirci : s.tahmin || 0) / v.salon_kap : 0;
      h += '<div class="sdz-kart"><div style="display:flex;gap:12px">' + (dolu ? afis(s.ithal ? "ithal" : s.tur, s.ad, 60) : "") + '<div style="flex:1;min-width:0"><span class="sdz-cip">SALON ' + s.no + "</span>"
        + (dolu ? '<h3 style="margin-top:6px;overflow-wrap:anywhere">' + k(s.ad) + "</h3><p>★ " + puan(s.puan) + (s.hafta ? " · " + s.hafta + ". hafta" : "") + " · bilet " + tl(s.bilet) + "</p>" : "<p>Boş. Gider işlemeye devam ediyor.</p>") + "</div></div>";
      if (dolu) h += koltuk(oran) + "<p>" + (s.dun ? "Dün " + sayi(s.dun.seyirci) + " seyirci, " + tl(s.dun.ciro) + " gişe. " : "") + "Bugün için tahmin: yaklaşık " + sayi(s.tahmin) + " seyirci (kesin değildir).</p>";
      if (v.yonetici) h += '<button class="btn" onclick="snSalonFilm(' + s.no + ')">' + (dolu ? "Film değiştir" : "Film seç") + "</button>" + (dolu ? '<button class="btn ikinci" onclick="snSalonFiyat(' + s.no + ')">Bilet fiyatını değiştir</button><button class="btn ikinci" onclick="snSalon(\'salon_bosalt\',' + s.no + ')">Salonu boşalt</button>' : "");
      h += "</div>";
    });
    if (v.yonetici) {
      var ns = (v.salonlar || []).length;
      if (ns < v.salon_azami) h += '<button class="btn ikinci" onclick="snYatirim(\'salon_ac\',\'Yeni salon aç\',\'Bedeli ' + kisa(v.salon_bedel) + '. Aynı anda bir film daha gösterebilirsin; günlük gider de artar.\',\'Yeni salon açıldı.\')">' + (ns + 1) + ". salonu aç (" + kisa(v.salon_bedel) + ")</button>";
      if (v.koltuk < v.koltuk_azami) h += '<button class="btn ikinci" onclick="snYatirim(\'koltuk_artir\',\'Koltuk kapasitesini artır\',\'Bedeli ' + kisa(v.koltuk_bedel) + ". Her salonun günlük kapasitesi " + sayi(v.koltuk_adim) + ' seyirci artar; günlük gider de artar.\',\'Koltuk kapasitesi arttı.\')">Koltuk kapasitesini artır (' + kisa(v.koltuk_bedel) + ")</button>";
    }
    var o = S.d.oran;
    h += '<div class="sdz-bilet"><b>100 ₺</b><div>Sinema ' + Math.round(o.sinema * 100) + " ₺ · Yapımcı " + Math.round(o.yapim * 100) + " ₺ · Belediye " + Math.round(o.bel * 100) + " ₺</div></div>";
    h += '<div class="sdz-not">Bilet fiyatını sen belirlersin. Kaliteli filmde seyirci daha yüksek fiyatı kabul eder; pahalı bilet salonu boşaltır, ucuz bilet salonu doldurur ama gişeyi düşürür. Aynı ildeki rakip salonlar seyirciyi paylaşır.</div>';
    return h;
  }
  window.snSalon = function (i, no) { yap(i, { isletme: S.acik, no: no }, "Tamam."); };
  window.snSalonFilm = function (no) {
    var l = (S.d.vizyon || []).map(function (f) { return '<div class="sdz-satir">' + afis(f.tur, f.ad, 44) + "<div><b>" + k(f.ad) + "</b><small>★ " + puan(f.puan) + " · " + f.hafta + ". hafta · önerilen bilet " + tl(f.ref_bilet) + '</small></div><button class="btn" onclick="snSalonFiyat(' + no + "," + f.id + ",false," + f.ref_bilet + ')">Seç</button></div>'; }).join("");
    var ith = S.v.ithal_acik ? '<div class="sdz-satir">' + afis("ithal", "İthal film", 44) + "<div><b>İthal film</b><small>★ " + puan(S.v.ithal_puan) + " · önerilen bilet " + tl(S.v.ithal_ref) + '</small></div><button class="btn ikinci" onclick="snSalonFiyat(' + no + ",null,true," + S.v.ithal_ref + ')">Seç</button></div>' : "";
    modal("<h3>Salon " + no + " için film</h3>" + (l || ith ? l + ith : '<p class="alt">Şu an vizyonda film yok. Salonlarda yalnız yapım şirketlerinin çektiği filmler gösterilir.</p>') + '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
  };
  // Fiyat penceresi: önce tahmin gösterilir, sonra kaydedilir. film verilmezse salondaki filmin fiyatı değişir.
  window.snSalonFiyat = function (no, film, ithal, oneri) {
    var s = (S.v.salonlar || []).filter(function (x) { return x.no === no; })[0] || {}, yeni = film != null || ithal === true;
    modal('<div class="sdz-form"><h3>Bilet fiyatı · Salon ' + no + '</h3><p class="alt">40 ile 400 ₺ arasında yaz. Önce tahmini gör, sonra kaydet.</p><label for="snBilet">Bilet fiyatı (₺)</label><input id="snBilet" type="number" inputmode="numeric" min="40" max="400" value="' + (yeni ? oneri : s.bilet) + '">'
      + '<div id="snTahmin" class="sdz-not">Tahmini görmek için düğmeye bas.</div><button class="btn ikinci" id="snGor">Bu fiyatla tahmini kazancı gör</button><button class="btn" id="snTamam">' + (yeni ? "Vizyona al" : "Fiyatı kaydet") + '</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    var veri = function () { var v = { isletme: S.acik, no: no, bilet: Math.round(Number(el("snBilet").value)) }; if (yeni) { v.film = film; v.ithal = ithal === true; } else { v.film = s.film; v.ithal = s.ithal; } return v; };
    el("snGor").onclick = function () {
      API.rpc("sinema_islem", { p_islem: "salon_tahmin", p_veri: veri() }).then(function (r) {
        var t = r.tahmin, kutu = el("snTahmin"); if (!kutu) return;
        kutu.innerHTML = "<b>Günlük tahmin</b><br>Seyirci: " + sayi(t.seyirci_alt) + " – " + sayi(t.seyirci_ust) + " (salon kapasitesi " + sayi(t.kapasite) + ")<br>Sinemaya kalan: " + tl(t.kazanc_alt) + " – " + tl(t.kazanc_ust) + "<br>Bu film için önerilen bilet: " + tl(t.onerilen) + "<br><small>Bu bir tahmindir, kesin değildir. Rakip salonların fiyatı, vizyona giren yeni filmler, filmin kaçıncı haftasında olduğu ve günlük şans sonucu değiştirir.</small>";
      }, hata);
    };
    el("snTamam").onclick = function () { yap(yeni ? "salon_vizyon" : "salon_fiyat", veri(), yeni ? "Film salona alındı." : "Bilet fiyatı güncellendi."); };
  };

  /* ---------- yayın platformu ---------- */
  function platformHtml(v) {
    var kat = (v.katalog || []).filter(function (x) { return x.durum === "kabul"; }), bek = (v.katalog || []).filter(function (x) { return x.durum === "teklif"; }), h = "";
    if (kat.length) h += '<div class="sdz-hero">' + afis(kat[0].tur, kat[0].ad, 300) + "<div><b>" + k(kat[0].ad) + "</b><small>★ " + puan(kat[0].puan) + " · " + (TUR[kat[0].tur] || "") + " · katalogdaki en yeni yapım</small></div></div>";
    h += '<div class="sdz-uc"><div><b>' + sayi(v.abone) + "</b><small>abone</small></div><div><b>" + tl(v.abone_ucret) + "</b><small>aylık abonelik</small></div><div><b>" + kisa(v.abone * v.abone_ucret / 30) + "</b><small>günlük gelir</small></div></div>";
    h += '<div class="sdz-kart"><h3>Abone hedefi</h3><div class="sdz-cubuk"><i style="width:' + Math.min(100, v.hedef > 0 ? Math.round(v.abone * 100 / v.hedef) : 0) + '%"></i></div><p>Bugünkü kataloğun ve fiyatın yaklaşık ' + sayi(v.hedef) + " aboneyi taşır; abone sayısı bu hedefe her gün biraz yaklaşır. " + v.yeni_gun + " gün yeni yayın eklemezsen hedef her gün %2 düşer. Son yeni yayın: " + (v.son_yayin ? tarih(v.son_yayin) : "henüz yok") + ".</p>" + (v.yonetici ? '<button class="btn ikinci" onclick="snUcret()">Abonelik ücretini değiştir</button>' : "") + "</div>";
    h += '<div class="sdz-kart"><h3>Sunucu kapasitesi</h3><div class="sdz-cubuk"><i style="width:' + Math.min(100, v.sunucu > 0 ? Math.round(v.abone * 100 / v.sunucu) : 0) + '%"></i></div><p>' + sayi(v.abone) + " / " + sayi(v.sunucu) + " abone. Abone sayısı sunucu kapasitesini geçemez. Her " + sayi(v.sunucu_blok) + " abonelik kapasitenin günlük gideri " + kisa(v.sunucu_gider) + ".</p>"
      + (v.yonetici ? '<button class="btn ikinci" onclick="snYatirim(\'sunucu_al\',\'Sunucu kapasitesi al\',\'Bedeli ' + kisa(v.sunucu_bedel) + "; kapasite " + sayi(v.sunucu_blok) + " abone, günlük gider " + kisa(v.sunucu_gider) + ' artar.\',\'Sunucu kapasitesi arttı.\')">+' + sayi(v.sunucu_blok) + " abone kapasitesi al (" + kisa(v.sunucu_bedel) + ")</button>" : "") + "</div>";
    h += '<div class="sdz-bas"><b>KATALOG</b><span>' + kat.length + " yapım</span></div>" + (kat.length ? '<div class="sdz-serit">' + kat.map(function (f) { return '<div class="sdz-film" style="width:84px">' + afis(f.tur, f.ad, 84) + "<b>" + k(f.ad) + "</b><small>★ " + puan(f.puan) + "</small></div>"; }).join("") + "</div>" : '<div class="sdz-kart"><p>Kataloğun boş. Aşağıdaki pazardan lisans satın al.</p></div>');
    if (bek.length) h += '<div class="sdz-kart">' + bek.map(function (f) { return '<div class="sdz-satir"><div><b>' + k(f.ad) + "</b><small>Teklifin " + tl(f.bedel) + " · yapımcının yanıtı bekleniyor</small></div></div>"; }).join("") + "</div>";
    h += '<div class="sdz-bas"><b>LİSANS PAZARI</b><span>vizyonun 2. haftasından itibaren</span></div><div class="sdz-kart">' + ((v.pazar || []).map(function (f) {
      return '<div class="sdz-satir">' + afis(f.tur, f.ad, 44) + "<div><b>" + k(f.ad) + "</b><small>★ " + puan(f.puan) + " · " + k(f.yapim) + " · bant " + kisa(f.taban) + " – " + kisa(f.tavan) + "</small></div>" + (v.yonetici ? '<button class="btn" onclick="snLisansTeklif(' + f.film + "," + f.taban + "," + f.tavan + ')">Teklif ver</button>' : "") + "</div>";
    }).join("") || "<p>Şu an lisansı satılabilecek film yok.</p>") + "</div>";
    return h;
  }
  window.snUcret = function () { tutarSor("Aylık abonelik ücreti", "30 ile 300 ₺ arasında. Ücret arttıkça abone hedefi düşer.", S.v.abone_ucret, "Kaydet", function (x) { yap("abone_ucret", { isletme: S.acik, ucret: x }, "Abonelik ücreti güncellendi."); }); };
  window.snLisansTeklif = function (f, taban, tavan) { tutarSor("Lisans teklifi", "Bant " + tl(taban) + " – " + tl(tavan) + ". Yapımcı kabul ederse bedel platform kasasından ödenir ve film kataloğuna girer. Yapımcıyla ilişkili tarafsan teklif tabana iner.", taban, "Teklif ver", function (x) { yap("lisans_teklif", { isletme: S.acik, film: f, bedel: x }, "Teklif gönderildi."); }); };

  /* ---------- Menü girişi (premium_arayuz.js: Siyaset grubunda TV Kanalları'ndan sonra, Valilik'ten önce) ----------
     Gündem'de kart YOK (Ercan, 09.12.2026: "ana ekranda olmasın"). Karo yalnız sektör açıkken (yöneticiye her zaman) görünür;
     durum 5 dakikada bir, menü çizilirken arka planda tazelenir. */
  window.sinemaSektoruAcik = function () {
    try { if (typeof API !== "undefined" && API && typeof D !== "undefined" && D && D.durum) durumAl(false, 300000).then(function () {}, function () {}); } catch (_) {}
    // 10.12.2026 (Ercan): durum henüz gelmediyse kart gizlenmez (önceden Medya ilk açılışta Sinema/Müzik görünmüyordu);
    // sunucu sektörü kapalı derse "so-sektor-durum" olayıyla ekran yeniden çizilir.
    return S.d ? !!S.d.aktif : true;
  };
  // Sunucu "sektör henüz açılmadı" dediyse true (durum bilinmiyorken false). Kart yine görünür, üstünde "Yakında" yazar.
  window.sinemaSektoruKapali = function () { return !!(S.d && !S.d.aktif); };
  setTimeout(function tazele() { try { window.sinemaSektoruAcik(); } catch (_) {} if (!S.d) setTimeout(tazele, 15000); }, 6000);
})();
