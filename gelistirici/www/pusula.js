/* 22.12.2026 · SİYASİ PUSULA (Ercan: "Yayına al bunları")
   Yeni oyuncu 5 kısa soruya tek dokunuşla cevap verir; "çizgin şu, sana en yakın 3 parti bunlar" kartı çıkar.
   - Parti ZORUNLU DEĞİL: kart yalnız yol gösterir; oyuncu bağımsız kalabilir.
   - Yeni oyuncuya (ilk 7 gün) karşılama tanıtımından SONRA bir kez kendiliğinden açılır; herkes Profilim › Siyasi pusulam'dan çözer.
   - Sorular ve puanlama sunucudan gelir (pusula_durum); metin değişikliği uygulama güncellemesi gerektirmez.
   - Paylaşılan görselde yalnız oyunun adı yazar (web adresi YOK).
   Arka uç: sql/zz_20261222_siyasi_pusula.sql (pusula_durum, pusula_kaydet, pusula_gec). Sunucu yoksa hiçbir şey görünmez. */
(function () {
  "use strict";
  if (window.SO_SIYASI_PUSULA_V1) return;
  window.SO_SIYASI_PUSULA_V1 = true;

  var S = { d: null, at: 0, istek: null, yok: false, cevap: [], adim: -1, gonder: false, deneme: 0, otoBitti: false };
  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function el(id) { return document.getElementById(id); }
  function hata(err) { var m = String(err && err.message || err); if (typeof toast === "function") toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }

  var IKON = '<svg viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="20" fill="none" stroke="#3fd0b6" stroke-width="3"/><circle cx="24" cy="24" r="2.6" fill="#fff"/>'
    + '<path d="M30.5 17.5l-3.6 9.4-9.4 3.6 3.6-9.4z" fill="#ffd36b"/><path d="M24 6v4M24 38v4M6 24h4M38 24h4" stroke="#3fd0b6" stroke-width="3" stroke-linecap="round"/></svg>';

  function stil() {
    if (el("spStil")) return;
    var s = document.createElement("style"); s.id = "spStil";
    s.textContent =
      ".sp-kok{color:var(--txt,#eef1f8)}"
      + ".sp-ust{display:flex;align-items:center;gap:10px;margin-bottom:12px}.sp-ust svg{width:36px;height:36px;flex:none}"
      + ".sp-ust b{font-size:17px;font-weight:800}.sp-ust span{margin-left:auto;font-size:14px;color:var(--mut,#98a4c4);font-variant-numeric:tabular-nums}"
      + ".sp-bar{height:6px;border-radius:6px;background:rgba(255,255,255,.1);overflow:hidden;margin-bottom:16px}.sp-bar i{display:block;height:100%;border-radius:6px;background:#3fd0b6;transition:width .25s}"
      + ".sp-soru{font-size:21px;line-height:1.3;font-weight:800;margin:0 0 14px;overflow-wrap:anywhere}"
      + ".sp-sik{display:block;width:100%;box-sizing:border-box;min-height:54px;margin:0 0 10px;padding:13px 14px;border-radius:14px;border:1.5px solid rgba(255,255,255,.22);background:rgba(255,255,255,.06);color:inherit;font:inherit;font-size:16.5px;font-weight:650;text-align:left;line-height:1.35;cursor:pointer;overflow-wrap:anywhere}"
      + ".sp-sik:active{transform:scale(.985);background:rgba(63,208,182,.18);border-color:#3fd0b6}.sp-sik[disabled]{opacity:.55}"
      + ".sp-not{font-size:14px;line-height:1.5;color:var(--mut,#98a4c4);margin:10px 0 0}"
      + ".sp-geri{background:none;border:0;color:var(--mut,#98a4c4);font:inherit;font-size:15px;min-height:44px;padding:0 4px;cursor:pointer}"
      + ".sp-giris{text-align:center;padding:6px 0 2px}.sp-giris svg{width:76px;height:76px}.sp-giris h3{font-size:23px;font-weight:850;margin:10px 0 6px}.sp-giris p{font-size:15.5px;line-height:1.5;color:var(--txt2,#c9d1e6);margin:0 0 6px}"
      + ".sp-etk{font-size:13px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;color:#3fd0b6;margin:0}"
      + ".sp-cizgi{font-size:30px;line-height:1.15;font-weight:850;margin:2px 0 6px;font-family:Georgia,'Times New Roman',serif;overflow-wrap:anywhere}"
      + ".sp-acik{font-size:15.5px;line-height:1.5;color:var(--txt2,#c9d1e6);margin:0 0 14px}"
      + ".sp-harita{position:relative;height:150px;border-radius:14px;background:rgba(255,255,255,.05);border:1px solid rgba(255,255,255,.12);margin:0 0 16px;overflow:hidden}"
      + ".sp-harita::before{content:'';position:absolute;left:50%;top:26px;bottom:26px;width:1px;background:rgba(255,255,255,.22)}.sp-harita::after{content:'';position:absolute;top:50%;left:10px;right:10px;height:1px;background:rgba(255,255,255,.22)}"
      + ".sp-harita em{position:absolute;font-style:normal;font-size:12px;color:var(--mut,#98a4c4)}.sp-harita .sp-u{top:6px;left:50%;transform:translateX(-50%)}.sp-harita .sp-a{bottom:6px;left:50%;transform:translateX(-50%)}.sp-harita .sp-sl{left:8px;top:50%;transform:translateY(-130%)}.sp-harita .sp-sg{right:8px;top:50%;transform:translateY(-130%)}"
      + ".sp-nokta{position:absolute;width:18px;height:18px;margin:-9px 0 0 -9px;border-radius:50%;background:#ffd36b;box-shadow:0 0 0 5px rgba(255,211,107,.25);z-index:1}"
      + ".sp-pb{font-size:14px;font-weight:750;color:var(--mut,#98a4c4);margin:0 0 4px}"
      + ".sp-parti{display:flex;align-items:center;gap:10px;width:100%;box-sizing:border-box;min-height:56px;padding:9px 12px;margin:0 0 8px;border-radius:14px;border:1px solid rgba(255,255,255,.14);background:rgba(255,255,255,.05);color:inherit;font:inherit;text-align:left;cursor:pointer}"
      + ".sp-parti .sp-amb{width:36px;height:36px;border-radius:10px;display:grid;place-items:center;flex:none;overflow:hidden}.sp-parti .sp-amb svg{width:26px;height:26px}"
      + ".sp-parti .sp-ad{min-width:0;flex:1}.sp-parti .sp-ad b{display:block;font-size:15.5px;line-height:1.25;overflow-wrap:anywhere}.sp-parti .sp-ad small{font-size:13px;color:var(--mut,#98a4c4)}"
      + ".sp-uyum{flex:none;padding:5px 10px;border-radius:999px;background:rgba(63,208,182,.16);color:#7fe8d3;font-size:13.5px;font-weight:800;white-space:nowrap}"
      + ".sp-dugme{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:12px}.sp-dugme .btn{margin:0;min-height:48px;padding:11px 8px;font-size:14.5px}"
      + ".sp-kok .btn{min-height:48px}.sp-onizle{display:block;width:100%;border-radius:12px;margin:10px 0}"
      + "@media(max-width:350px){.sp-soru{font-size:19px}.sp-cizgi{font-size:26px}.sp-dugme{grid-template-columns:1fr}}";
    document.head.appendChild(s);
  }

  function durumAl(zorla) {
    if (S.istek) return S.istek;
    if (!zorla && S.d && Date.now() - S.at < 120000) return Promise.resolve(S.d);
    if (typeof API === "undefined" || !API || !API.rpc) return Promise.resolve(null);
    S.istek = API.rpc("pusula_durum").then(function (v) { S.d = v; S.at = Date.now(); S.istek = null; S.yok = false; return v; },
      function (err) { S.istek = null; if (/pusula_durum|could not find|function|404/i.test(String(err && err.message || err))) S.yok = true; throw err; });
    return S.istek;
  }

  function sorular() { return (S.d && S.d.sorular) || []; }

  function girisHtml() {
    return '<div class="sp-giris">' + IKON + '<h3>Siyasi Pusula</h3>'
      + '<p><b>5 soru, 30 saniye.</b> Çizgini ve sana en yakın 3 partiyi gör.</p>'
      + '<p class="sp-not" style="margin-bottom:12px">Doğru ya da yanlış cevap yok. Partiye katılmak zorunlu değil; bağımsız da kalabilirsin.</p></div>'
      + '<button type="button" class="btn" data-sp="basla">Başla</button>'
      + '<button type="button" class="btn ikinci" data-sp="sonra">Sonra</button>';
  }

  function soruHtml() {
    var liste = sorular(), n = liste.length, i = S.adim, s = liste[i]; if (!s) return "";
    return '<div class="sp-ust">' + IKON + '<b>Siyasi Pusula</b><span>Soru ' + (i + 1) + " / " + n + "</span></div>"
      + '<div class="sp-bar"><i style="width:' + Math.round(i * 100 / n) + '%"></i></div>'
      + '<p class="sp-soru">' + k(s.soru) + "</p>"
      + (s.siklar || []).map(function (t, j) { return '<button type="button" class="sp-sik" data-sp-sik="' + j + '">' + k(t) + "</button>"; }).join("")
      + (i > 0 ? '<button type="button" class="sp-geri" data-sp="geri">‹ Önceki soru</button>' : '<p class="sp-not">Sana en yakın gelen cevaba dokun.</p>');
  }

  function partiSatir(p) {
    var amb = "";
    try { amb = typeof amblemSvg === "function" && p.amblem ? amblemSvg(p.amblem, p.renk) : ""; } catch (_) { amb = ""; }
    return '<button type="button" class="sp-parti" data-sp-parti="' + Number(p.id) + '"><span class="sp-amb" style="background:' + k(p.renk || "#3b4f9a") + '33">' + amb + "</span>"
      + '<span class="sp-ad"><b>' + k(p.ad) + "</b><small>" + k(p.kisa || "") + ' · partiyi incele ›</small></span><span class="sp-uyum">%' + Number(p.uyum || 0) + " uyum</span></button>";
  }

  function sonucHtml() {
    var r = S.d && S.d.sonuc; if (!r) return "";
    var x = 50 + Math.max(-2, Math.min(2, Number(r.eko || 0))) * 20, y = 50 + Math.max(-3, Math.min(3, Number(r.toplum || 0))) * 13.3;
    var p = r.partiler || [];
    return '<div class="sp-ust">' + IKON + "<b>Siyasi Pusula</b><span>Sonuç</span></div>"
      + '<p class="sp-etk">Senin çizgin</p><p class="sp-cizgi">' + k(r.ad) + '</p><p class="sp-acik">' + k(r.aciklama) + "</p>"
      + '<div class="sp-harita" aria-hidden="true"><em class="sp-u">Özgürlükçü</em><em class="sp-a">Gelenekçi</em><em class="sp-sl">Devletçi</em><em class="sp-sg">Piyasacı</em><span class="sp-nokta" style="left:' + x.toFixed(1) + "%;top:" + y.toFixed(1) + '%"></span></div>'
      + (p.length ? '<p class="sp-pb">Sana en yakın ' + p.length + " parti</p>" + p.map(partiSatir).join("") : '<p class="sp-not">Henüz ideolojisini açıklamış parti yok.</p>')
      + '<div class="sp-dugme"><button type="button" class="btn" data-sp="partiler">Partileri incele</button><button type="button" class="btn ikinci" data-sp="paylas">Kartı paylaş</button></div>'
      + '<div class="sp-dugme"><button type="button" class="btn ikinci" data-sp="yeniden">Yeniden çöz</button><button type="button" class="btn ikinci" data-sp="kapat">Kapat</button></div>'
      + '<p class="sp-not">' + (S.d.partili ? "Kartın Profilim'de durur; istediğin zaman yeniden çözebilirsin." : "Bağımsız kalmak da serbest. Kartın Profilim'de durur.") + "</p>";
  }

  function ciz() {
    var kok = el("spKok"); if (!kok) return;
    kok.innerHTML = S.adim === -2 ? girisHtml() : S.adim >= 0 && S.adim < sorular().length ? soruHtml() : sonucHtml();
    if (!kok.innerHTML) kok.innerHTML = '<p class="sp-not">Pusula şu an açılamadı. Biraz sonra yeniden dene.</p><button type="button" class="btn ikinci" data-sp="kapat">Kapat</button>';
  }

  function pencere(adim) {
    if (typeof modal !== "function") return;
    stil(); S.adim = adim; S.cevap = adim === 0 ? [] : S.cevap;
    var m = modal('<div class="sp-kok" id="spKok"></div>');
    ciz();
    m.addEventListener("click", tikla);
  }

  async function kaydet() {
    if (S.gonder) return; S.gonder = true;
    try {
      var v = await API.rpc("pusula_kaydet", { p_cevaplar: S.cevap.slice() });
      if (v) { S.d = v; S.at = Date.now(); }
      S.adim = 99; ciz(); spProfilTazele();
    } catch (err) { hata(err); S.adim = sorular().length - 1; ciz(); }
    finally { S.gonder = false; }
  }

  function tikla(ev) {
    var t = ev.target && ev.target.closest ? ev.target.closest("[data-sp],[data-sp-sik],[data-sp-parti]") : null; if (!t) return;
    if (t.hasAttribute("data-sp-sik")) {
      if (S.gonder) return;
      S.cevap[S.adim] = Number(t.getAttribute("data-sp-sik")); S.adim++;
      if (S.adim >= sorular().length) { var kok = el("spKok"); if (kok) kok.innerHTML = '<div class="yukleniyor">Pusulan hazırlanıyor…</div>'; kaydet(); } else ciz();
      return;
    }
    if (t.hasAttribute("data-sp-parti")) {
      var id = Number(t.getAttribute("data-sp-parti"));
      if (typeof modalKapat === "function") modalKapat();
      try { if (typeof partiDetay === "function" && typeof ekranAc === "function") ekranAc(function () { return partiDetay(id); }); } catch (err) { hata(err); }
      return;
    }
    var ne = t.getAttribute("data-sp");
    if (ne === "basla") { S.cevap = []; S.adim = 0; ciz(); }
    else if (ne === "geri") { S.adim = Math.max(0, S.adim - 1); ciz(); }
    else if (ne === "yeniden") { S.cevap = []; S.adim = 0; ciz(); }
    else if (ne === "sonra" || ne === "kapat") { if (typeof modalKapat === "function") modalKapat(); }
    else if (ne === "partiler") { if (typeof modalKapat === "function") modalKapat(); try { if (typeof sekmeAc === "function") sekmeAc("parti"); } catch (err) { hata(err); } }
    else if (ne === "paylas") paylas();
  }

  /* Paylaşım görseli: 1080×1350; yalnız oyunun adı yazar. */
  function kartCiz() {
    var r = S.d.sonuc, W = 1080, H = 1350, c = document.createElement("canvas"); c.width = W; c.height = H;
    var x = c.getContext("2d"), fam = 'system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
    var gr = x.createLinearGradient(0, 0, W, H); gr.addColorStop(0, "#0f3b44"); gr.addColorStop(0.55, "#141b3a"); gr.addColorStop(1, "#0b1024");
    x.fillStyle = gr; x.fillRect(0, 0, W, H);
    x.strokeStyle = "rgba(63,208,182,.75)"; x.lineWidth = 4; x.strokeRect(40, 40, W - 80, H - 80);
    x.fillStyle = "#7fe8d3"; x.font = "800 32px " + fam; x.fillText("SİYASİ PUSULA", 90, 135);
    var ad = ""; try { var p = D.durum.profil; ad = String(p.ad_soyad || p.kad || ""); } catch (_) {}
    x.fillStyle = "rgba(255,255,255,.8)"; x.font = "500 40px " + fam; x.fillText(ad, 90, 215, W - 180);
    x.fillStyle = "rgba(255,255,255,.6)"; x.font = "600 34px " + fam; x.fillText("Çizgim", 90, 310);
    var boy = 104, cz = String(r.ad || ""); x.font = "850 " + boy + "px Georgia, serif";
    while (x.measureText(cz).width > W - 180 && boy > 56) { boy -= 4; x.font = "850 " + boy + "px Georgia, serif"; }
    x.fillStyle = "#ffffff"; x.fillText(cz, 90, 420);
    // pusula alanı
    var ax = 90, ay = 490, aw = W - 180, ah = 330;
    x.fillStyle = "rgba(255,255,255,.06)"; x.beginPath(); if (x.roundRect) x.roundRect(ax, ay, aw, ah, 28); else x.rect(ax, ay, aw, ah); x.fill();
    x.strokeStyle = "rgba(255,255,255,.28)"; x.lineWidth = 2; x.beginPath(); x.moveTo(ax + aw / 2, ay + 24); x.lineTo(ax + aw / 2, ay + ah - 24); x.moveTo(ax + 24, ay + ah / 2); x.lineTo(ax + aw - 24, ay + ah / 2); x.stroke();
    x.fillStyle = "rgba(255,255,255,.6)"; x.font = "500 26px " + fam; x.textAlign = "center";
    x.fillText("Özgürlükçü", ax + aw / 2, ay + 46); x.fillText("Gelenekçi", ax + aw / 2, ay + ah - 26);
    x.textAlign = "left"; x.fillText("Devletçi", ax + 28, ay + ah / 2 - 14); x.textAlign = "right"; x.fillText("Piyasacı", ax + aw - 28, ay + ah / 2 - 14); x.textAlign = "left";
    var nx = ax + aw / 2 + Math.max(-2, Math.min(2, Number(r.eko || 0))) * (aw / 2 - 120) / 2, ny = ay + ah / 2 + Math.max(-3, Math.min(3, Number(r.toplum || 0))) * (ah / 2 - 70) / 3;
    x.fillStyle = "rgba(255,211,107,.28)"; x.beginPath(); x.arc(nx, ny, 34, 0, Math.PI * 2); x.fill();
    x.fillStyle = "#ffd36b"; x.beginPath(); x.arc(nx, ny, 18, 0, Math.PI * 2); x.fill();
    // partiler
    var py = 900; x.fillStyle = "rgba(255,255,255,.6)"; x.font = "600 32px " + fam; x.fillText("Bana en yakın partiler", 90, py);
    (r.partiler || []).slice(0, 3).forEach(function (q, i) {
      var yy = py + 34 + i * 92;
      x.fillStyle = "rgba(255,255,255,.07)"; x.beginPath(); if (x.roundRect) x.roundRect(90, yy, W - 180, 76, 20); else x.rect(90, yy, W - 180, 76); x.fill();
      x.fillStyle = String(q.renk || "#3b4f9a"); x.fillRect(90, yy, 10, 76);
      x.fillStyle = "#ffffff"; x.font = "700 34px " + fam; x.fillText(String(q.ad || ""), 126, yy + 50, W - 470);
      x.textAlign = "right"; x.fillStyle = "#7fe8d3"; x.font = "800 34px " + fam; x.fillText("%" + Number(q.uyum || 0) + " uyum", W - 120, yy + 50); x.textAlign = "left";
    });
    x.textAlign = "right"; x.fillStyle = "#ffffff"; x.font = "800 36px " + fam; x.fillText("Seçim Simülasyonu Online", W - 90, 1262); x.textAlign = "left";
    return c;
  }
  function paylas() {
    try {
      var c = kartCiz(), r = S.d.sonuc;
      c.toBlob(async function (blob) {
        if (!blob) return hata("Görsel oluşturulamadı.");
        var dosya = null; try { dosya = new File([blob], "siyasi-pusula.png", { type: "image/png" }); } catch (_) {}
        var metin = "Siyasi pusulam: " + r.ad + " — Seçim Simülasyonu Online";
        if (dosya && navigator.canShare && navigator.canShare({ files: [dosya] })) {
          try { await navigator.share({ files: [dosya], title: "Siyasi pusulam", text: metin }); return; } catch (e) { if (e && e.name === "AbortError") return; }
        }
        var url = URL.createObjectURL(blob);
        var m = modal('<div class="sp-kok"><h3>Pusula kartın</h3><p class="alt">Görsele basılı tutup kaydedebilir ya da indirip paylaşabilirsin.</p><img class="sp-onizle" src="' + url + '" alt="Siyasi pusula kartı">'
          + '<a class="btn" href="' + url + '" download="siyasi-pusula.png" style="text-align:center">Görseli indir</a><button type="button" class="btn ikinci" id="spGeriDon">Sonuca dön</button></div>');
        var g = m.querySelector("#spGeriDon"); if (g) g.onclick = function () { pencere(99); };
      }, "image/png");
    } catch (err) { hata(err); }
  }

  /* Profilim'deki satırın alt yazısı (index.html benEkrani çağırır). */
  function spProfilTazele() {
    var a = el("spProfilAlt"); if (!a) return;
    var yaz = function () { var b = el("spProfilAlt"); if (b && S.d && S.d.cozdu && S.d.sonuc) b.textContent = "Çizgin: " + S.d.sonuc.ad + " · sonucu gör ya da yeniden çöz"; };
    yaz(); durumAl(false).then(yaz, function () {});
  }
  window.spProfilTazele = spProfilTazele;

  window.siyasiPusulaAc = function () {
    if (S.yok) return hata("Siyasi Pusula şu an kullanılamıyor.");
    durumAl(true).then(function (d) {
      if (!d || !d.var) return hata("Önce profilini oluştur.");
      pencere(d.cozdu ? 99 : 0);
    }, hata);
  };

  /* Yeni oyuncuya bir kez: karşılama tanıtımı görüldükten sonra, başka pencere yokken. */
  function otoDene() {
    if (S.otoBitti) return;
    S.deneme++;
    var hazir = typeof API !== "undefined" && API && API.rpc && typeof D !== "undefined" && D && D.durum && D.durum.profil;
    if (!hazir) { if (S.deneme < 90) setTimeout(otoDene, 2500); return; }
    durumAl(false).then(function (d) {
      if (!d || !d.var || !d.goster) { S.otoBitti = true; return; }
      var p = D.durum.profil, karsilandi = !window.REHBER || !!(p.rehber && p.rehber.karsilama);
      if (!karsilandi || (window.REHBER && REHBER.yolAdimi && REHBER.yolAdimi()) || el("modal") || el("rhKatman") || document.hidden) { if (S.deneme < 90) setTimeout(otoDene, 4000); return; }
      S.otoBitti = true;
      pencere(-2);
      // "Bir kez" kuralı: pencere açıldığı anda işaretlenir; oyuncu kapatsa da bir daha kendiliğinden gelmez.
      API.rpc("pusula_gec").then(function () { if (S.d) S.d.goster = false; }, function () {});
    }, function () { if (!S.yok && S.deneme < 90) setTimeout(otoDene, 8000); });
  }
  setTimeout(otoDene, 6000);
})();
