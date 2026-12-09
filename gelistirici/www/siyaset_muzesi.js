/* 09.12.2026 · SİYASET MÜZESİ (Onur Galerisi) + PAYLAŞILABİLİR KARİYER KARTI
   Arka uç: sql/zz_20261209_siyaset_muzesi.sql (siyaset_muzesi — 10 dk önbellek, kariyer_karti).
   Girişler: Menü › Siyaset › Siyaset Müzesi, arama; müzede "Kariyer kartımı oluştur".
   Kart görseli 1080×1350 PNG; telefonun paylaş menüsüyle X/Instagram'a gider. Kartta oyunun web adresi YOKTUR (kural).
   Sınıf öneki sm-. */
(function () {
  "use strict";
  if (window.SO_SIYASET_MUZESI_V1) return;
  window.SO_SIYASET_MUZESI_V1 = true;

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function el(id) { return document.getElementById(id); }
  function tarih(z) { try { return new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "long", year: "numeric", timeZone: "Europe/Istanbul" }); } catch (_) { return ""; } }
  function bas(s) { s = String(s || ""); return s ? s.charAt(0).toLocaleUpperCase("tr-TR") + s.slice(1) : s; }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function kisiLink(p) {
    if (!p) return "—";
    var ad = k(p.ad || p.kad) + (p.kapali ? ' <small class="sm-kapali">(hesap kapalı)</small>' : "");
    return p.kapali || !p.kad ? "<b>" + ad + "</b>" : '<b class="sm-link" onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(p.kad).replace(/'/g, "%27") + '\'))">' + ad + "</b>";
  }
  function portreHtml(p, boy) { try { return typeof portre === "function" && p && p.kad ? portre(p.kad, (p.makam_parti || p.parti || {}).renk, boy) : ""; } catch (_) { return ""; } }
  function cip(pa) { return pa && pa.kisa ? '<span class="sm-cip" style="--r:' + k(pa.renk || "#6e7fb8") + '">' + k(pa.kisa) + "</span>" : '<span class="sm-cip" style="--r:#6e7fb8">Bağımsız</span>'; }

  function stil() {
    if (el("smStil")) return;
    var s = document.createElement("style"); s.id = "smStil";
    s.textContent = ".sm{color:#EEF4FF}"
      + ".sm-bas{border-radius:20px;padding:18px 16px;margin-bottom:14px;background:radial-gradient(120% 140% at 0% 0%,#4a3714 0%,#231b3d 55%,#10203d 100%);border:1px solid #d9b56a66}"
      + ".sm-bas small{display:block;font-size:12px;letter-spacing:1.8px;color:#efd59a;font-weight:800}.sm-bas h2{margin:4px 0 4px;font-size:28px;font-weight:850;line-height:1.15}.sm-bas p{margin:0;font-size:14.5px;line-height:1.5;color:#e2dccd}"
      + ".sm-say{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:12px}.sm-say div{background:#ffffff12;border-radius:12px;padding:9px}.sm-say b{display:block;font-size:17px;font-weight:800}.sm-say small{display:block;font-size:12px;color:#d6cdb8;letter-spacing:0;font-weight:600;margin-top:2px}"
      + ".sm-baslik{display:flex;justify-content:space-between;align-items:baseline;gap:10px;margin:20px 0 8px}.sm-baslik b{font-size:18.5px}.sm-baslik span{font-size:13px;color:#a9b8d3;text-align:right}"
      + ".sm-galeri{display:flex;flex-direction:column;gap:10px}"
      + ".sm-portre{display:flex;gap:12px;align-items:center;padding:12px;border-radius:16px;background:linear-gradient(120deg,#2a2140,#18213a);border:1px solid #d9b56a44;position:relative}"
      + ".sm-portre .no{display:block;font-size:11.5px;font-weight:800;color:#efd59a;letter-spacing:.6px;margin-bottom:3px}"
      + ".sm-portre .ft{flex:none;width:64px;height:64px;border-radius:50%;overflow:hidden;border:2px solid #d9b56a99;background:#0f1730;display:grid;place-items:center}.sm-portre .ft svg,.sm-portre .ft .portre{width:64px!important;height:64px!important}"
      + ".sm-portre>div{flex:1;min-width:0}.sm-portre b{font-size:16px;overflow-wrap:anywhere}.sm-portre small{display:block;font-size:13px;color:#b9c9df;line-height:1.45;margin-top:3px}"
      + ".sm-gorevde{display:inline-block;padding:1px 8px;border-radius:9px;background:#2fbf71;color:#04210f;font-size:11px;font-weight:800;margin-left:6px;vertical-align:2px}"
      + ".sm-cip{display:inline-block;padding:1px 8px;border-radius:9px;font-size:11.5px;font-weight:800;color:#fff;background:var(--r);margin-right:6px;vertical-align:1px}"
      + ".sm-kart{background:#18213a;border:1px solid #2f3d63;border-radius:16px;padding:6px 14px;margin-bottom:10px}"
      + ".sm-satir{display:flex;gap:12px;align-items:flex-start;padding:11px 0;border-top:1px solid #ffffff12}.sm-satir:first-child{border-top:0}"
      + ".sm-ik{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;font-size:20px;background:#efd59a1f;border:1px solid #efd59a40}"
      + ".sm-satir>div{flex:1;min-width:0}.sm-satir small{display:block;font-size:12.5px;color:#efd59a;font-weight:700;letter-spacing:.3px}.sm-satir b.n{display:block;font-size:15.5px;margin-top:2px;overflow-wrap:anywhere}.sm-satir p{margin:3px 0 0;font-size:13.5px;color:#b9c9df;line-height:1.45;overflow-wrap:anywhere}"
      + ".sm-deger{flex:none;font-size:16px;font-weight:850;color:#efd59a;text-align:right;max-width:40%;overflow-wrap:anywhere}"
      + ".sm-bos{font-size:14px;color:#a9b8d3;padding:12px 0;line-height:1.5}"
      + ".sm-link{cursor:pointer;text-decoration:underline;text-decoration-color:#ffffff40;text-underline-offset:3px}.sm-kapali{color:#a9b8d3;font-weight:500}"
      + ".sm-cta{display:flex;flex-direction:column;gap:8px;margin:16px 0 4px}.sm-cta .btn{margin:0;min-height:50px}"
      + ".sm-onizle{width:100%;border-radius:14px;display:block;margin:6px 0 10px;border:1px solid #ffffff22}"
      + ".sm-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.sm-form input{width:100%;min-width:0;box-sizing:border-box;font-size:16px!important;min-height:48px}";
    document.head.appendChild(s);
  }

  function portreKart(x, tur) {
    var ara = tarih(x.bas) + " – " + (x.gorevde ? "görevde" : tarih(x.bit));
    return '<div class="sm-portre"><span class="ft">' + portreHtml(x, 64) + '</span><div><span class="no">' + x.sira + ". " + (tur === "cb" ? "CUMHURBAŞKANI" : "TBMM BAŞKANI") + "</span>"
      + kisiLink(x) + (x.gorevde ? '<span class="sm-gorevde">GÖREVDE</span>' : "")
      + "<small>" + cip(x.makam_parti) + k(ara) + "</small>"
      + "<small>" + x.gun + " gün görev" + (x.oy_orani != null ? " · seçildiği oy %" + String(x.oy_orani).replace(".", ",") : "") + "</small></div></div>";
  }
  var IK_ILK = { "1": "📜", "2": "🎌", "3": "🏭", "4": "📰", "5": "🤝", "6": "🏛️", "7": "🏙️" };
  var IK_REK = { "1": "🗳️", "2": "⏳", "3": "⚖️", "4": "🎖️", "5": "🏆", "6": "🤲", "7": "👥" };

  function ciz(kap) {
    API.rpc("siyaset_muzesi").then(function (m) {
      var sy = m.sayilar || {};
      var h = '<div class="sm-bas"><small>SİYASET MÜZESİ · ONUR GALERİSİ</small><h2>Türkiye\'nin siyasi tarihi</h2><p>Bu ülkeyi yöneten Cumhurbaşkanları, Meclis\'i yöneten başkanlar, ilkler ve rekorlar. Oyun hiç sıfırlanmaz; burada yazılan tarih kalıcıdır.</p>'
        + '<div class="sm-say"><div><b>' + (sy.oyuncu || 0).toLocaleString("tr-TR") + "</b><small>vatandaş</small></div><div><b>" + (sy.kanun || 0).toLocaleString("tr-TR") + "</b><small>yürürlükte kanun</small></div><div><b>" + (sy.secim || 0).toLocaleString("tr-TR") + "</b><small>tamamlanan seçim</small></div></div></div>";
      h += '<div class="sm-cta"><button class="btn altin" onclick="kariyerKartiAc()">🪪 Kariyer kartımı oluştur ve paylaş</button></div>';
      h += '<div class="sm-baslik"><b>Cumhurbaşkanları</b><span>' + (m.cb || []).length + " isim</span></div>";
      h += (m.cb || []).length ? '<div class="sm-galeri">' + m.cb.slice().reverse().map(function (x) { return portreKart(x, "cb"); }).join("") + "</div>" : '<div class="sm-kart"><div class="sm-bos">Henüz Cumhurbaşkanı seçilmedi. İlk Cumhurbaşkanı bu galeride 1 numarayla yer alacak.</div></div>';
      h += '<div class="sm-baslik"><b>TBMM Başkanları</b><span>' + (m.tbmm || []).length + " isim</span></div>";
      h += (m.tbmm || []).length ? '<div class="sm-galeri">' + m.tbmm.slice().reverse().map(function (x) { return portreKart(x, "tbmm"); }).join("") + "</div>" : '<div class="sm-kart"><div class="sm-bos">Henüz TBMM Başkanı seçilmedi.</div></div>';
      h += '<div class="sm-baslik"><b>İlkler</b><span>tarihe ilk adı yazılanlar</span></div><div class="sm-kart">'
        + ((m.ilkler || []).length ? m.ilkler.map(function (x) {
          return '<div class="sm-satir"><span class="sm-ik">' + (IK_ILK[x.sira] || "⭐") + "</span><div><small>" + k(x.baslik).toLocaleUpperCase("tr-TR") + '</small><b class="n">' + k(x.ne) + "</b><p>" + kisiLink(x.kisi) + " · " + tarih(x.zaman) + "</p></div></div>";
        }).join("") : '<div class="sm-bos">İlkler oyunda yazıldıkça burada görünecek.</div>') + "</div>";
      h += '<div class="sm-baslik"><b>Rekorlar</b><span>kırılmayı bekleyenler</span></div><div class="sm-kart">'
        + ((m.rekorlar || []).length ? m.rekorlar.map(function (x) {
          var kim = x.kisi ? kisiLink(x.kisi) : '<b><span class="sm-cip" style="--r:' + k(x.renk || "#6e7fb8") + '">&nbsp;</span>' + k(x.ne || "") + "</b>";
          return '<div class="sm-satir"><span class="sm-ik">' + (IK_REK[x.sira] || "🏅") + "</span><div><small>" + k(x.baslik).toLocaleUpperCase("tr-TR") + "</small><p style=\"margin-top:4px\">" + kim + '</p></div><span class="sm-deger">' + k(x.deger) + "</span></div>";
        }).join("") : '<div class="sm-bos">Rekorlar oyunda kırıldıkça burada görünecek.</div>') + "</div>";
      h += '<p style="font-size:12.5px;color:#8f9dbb;margin:10px 2px 0;line-height:1.5">Galeri 10 dakikada bir güncellenir. Rekor listelerinde kapatılmış hesaplar yer almaz; makam galerisi ise tarih olduğu için olduğu gibi kalır.</p>';
      kap.innerHTML = h;
      try { if (typeof portreleriTazele === "function") portreleriTazele(kap); } catch (_) {}
    }, function (err) { kap.innerHTML = '<div class="sm-kart"><div class="sm-bos">' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</div></div>"; });
  }

  /* ---------- Kariyer kartı görseli ---------- */
  function renkAc(hex, oran) {
    var m = /^#?([0-9a-f]{6})$/i.exec(String(hex || "")); if (!m) return "#2b3a6b";
    var n = parseInt(m[1], 16), r = n >> 16, g = (n >> 8) & 255, b = n & 255;
    var f = function (c) { return Math.round(c * (1 - oran)); };
    return "rgb(" + f(r) + "," + f(g) + "," + f(b) + ")";
  }
  function kartCiz(d) {
    var W = 1080, H = 1350, c = document.createElement("canvas"); c.width = W; c.height = H;
    var x = c.getContext("2d"), renk = (d.parti && d.parti.renk) || "#3b4f9a";
    var fam = 'system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
    var gr = x.createLinearGradient(0, 0, W, H); gr.addColorStop(0, renkAc(renk, 0.35)); gr.addColorStop(0.55, "#141b3a"); gr.addColorStop(1, "#0b1024");
    x.fillStyle = gr; x.fillRect(0, 0, W, H);
    x.strokeStyle = "rgba(217,181,106,.75)"; x.lineWidth = 4; x.strokeRect(40, 40, W - 80, H - 80);
    x.fillStyle = "#efd59a"; x.font = "800 30px " + fam; x.fillText("KARİYER KARTI", 90, 130);
    if (d.muze) { x.textAlign = "right"; x.fillText("🏛️ SİYASET MÜZESİNDE", W - 90, 130); x.textAlign = "left"; }
    var ad = String(d.ad || d.kad || ""), boy = 92;
    x.font = "850 " + boy + "px " + fam; while (x.measureText(ad).width > W - 180 && boy > 48) { boy -= 4; x.font = "850 " + boy + "px " + fam; }
    x.fillStyle = "#ffffff"; x.fillText(ad, 90, 250);
    x.fillStyle = "rgba(255,255,255,.78)"; x.font = "500 38px " + fam;
    x.fillText([d.parti ? d.parti.ad : "Bağımsız", d.il].filter(Boolean).join(" · "), 90, 315, W - 180);
    var gorev = (d.simdiki || []).map(bas).join(" · ") || "Vatandaş";
    x.fillStyle = renk; x.fillRect(90, 360, 8, 70);
    x.fillStyle = "#ffffff"; x.font = "700 44px " + fam; x.fillText(gorev, 120, 412, W - 220);
    var g = d.gecmis || {};
    var kutu = [[d.zafer || 0, "seçim zaferi"], [d.kanun || 0, "kanun"], [g.mv || 0, "vekillik dönemi"],
                [(g.cb || 0) + (g.bakan || 0) + (g.tbmm || 0), "üst düzey görev"], [d.kidem || 0, "kıdem puanı"], [d.eser || 0, "hayır eseri"]];
    kutu.forEach(function (q, i) {
      var bx = 90 + (i % 3) * 305, by = 490 + Math.floor(i / 3) * 230;
      x.fillStyle = "rgba(255,255,255,.08)"; x.beginPath(); if (x.roundRect) x.roundRect(bx, by, 285, 200, 24); else x.rect(bx, by, 285, 200); x.fill();
      x.textAlign = "center"; x.fillStyle = "#ffffff"; x.font = "800 84px " + fam; x.fillText(String(q[0]), bx + 142, by + 112, 250);
      x.fillStyle = "rgba(255,255,255,.72)"; x.font = "500 30px " + fam; x.fillText(q[1], bx + 142, by + 162, 260); x.textAlign = "left";
    });
    // rozetler
    var ry = 1000, rx = 90; x.font = "600 28px " + fam;
    (d.rozetler || []).slice(0, 10).forEach(function (r) {
      var t = String(r), w = Math.min(x.measureText(t).width + 40, W - 180);
      if (rx + w > W - 90) { rx = 90; ry += 62; }
      if (ry > 1150) return;
      x.fillStyle = "rgba(239,213,154,.16)"; x.beginPath(); if (x.roundRect) x.roundRect(rx, ry, w, 48, 24); else x.rect(rx, ry, w, 48); x.fill();
      x.fillStyle = "#efd59a"; x.fillText(t, rx + 20, ry + 33, w - 40); rx += w + 12;
    });
    x.fillStyle = "rgba(255,255,255,.5)"; x.font = "500 28px " + fam;
    x.fillText(d.kayit ? "Vatandaşlık: " + tarih(d.kayit) : "", 90, 1235);
    x.textAlign = "right"; x.fillStyle = "#ffffff"; x.font = "800 36px " + fam; x.fillText("Seçim Simülasyonu Online", W - 90, 1235); x.textAlign = "left";
    return c;
  }
  function kartPaylas(d) {
    try {
      var c = kartCiz(d);
      c.toBlob(async function (blob) {
        if (!blob) return toast("Görsel oluşturulamadı.", true);
        var dosya = null; try { dosya = new File([blob], "kariyer-karti.png", { type: "image/png" }); } catch (_) {}
        var metin = (d.ad || d.kad) + " · " + ((d.simdiki || []).map(bas).join(", ") || "Vatandaş") + " — Seçim Simülasyonu Online";
        if (dosya && navigator.canShare && navigator.canShare({ files: [dosya] })) {
          try { await navigator.share({ files: [dosya], title: "Kariyer kartım", text: metin }); return; } catch (e) { if (e && e.name === "AbortError") return; }
        }
        var url = URL.createObjectURL(blob);
        modal('<h3>Kariyer kartı görseli</h3><p class="alt">Görsele basılı tutup kaydedebilir ya da indirip X ve Instagram\'da paylaşabilirsin.</p><img class="sm-onizle" src="' + url + '" alt="Kariyer kartı">'
          + '<a class="btn altin" href="' + url + '" download="kariyer-karti.png" style="display:block;text-align:center;min-height:48px;line-height:28px">Görseli indir</a><button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
      }, "image/png");
    } catch (err) { hata(err); }
  }
  window.kariyerKartiAc = function (kad) {
    stil();
    var m = modal('<div class="yukleniyor">Kartın hazırlanıyor…</div>');
    API.rpc("kariyer_karti", { p_kad: kad || null }).then(function (d) {
      var url = ""; try { url = kartCiz(d).toDataURL("image/png"); } catch (_) {}
      m.querySelector(".modal").innerHTML = '<div class="tutamak"></div><div class="sm"><h3 style="font-size:20px;font-weight:800">' + (d.benim ? "Kariyer kartın" : "Kariyer kartı · " + k(d.ad)) + '</h3><p class="alt">Makamların, zaferlerin, kanunların ve rozetlerin tek görselde. Kartta oyunun adı yazar.</p>'
        + (url ? '<img class="sm-onizle" src="' + url + '" alt="Kariyer kartı önizlemesi">' : "")
        + '<button class="btn altin" id="smPaylas">Görsel olarak paylaş</button>'
        + (d.benim ? "" : '<button class="btn ikinci" onclick="modalKapat();kariyerKartiAc()">Kendi kartımı göster</button>')
        + '<div class="sm-form"><label for="smKad">Başka bir oyuncunun kartı</label><input id="smKad" type="text" autocomplete="off" autocapitalize="off" maxlength="40" placeholder="kullanıcı adı"></div>'
        + '<button class="btn ikinci" id="smBaska">Kartı göster</button><button class="btn ikinci" onclick="modalKapat()">Kapat</button></div>';
      el("smPaylas").onclick = function () { kartPaylas(d); };
      el("smBaska").onclick = function () { var v = String(el("smKad").value || "").trim(); if (!v) return toast("Kullanıcı adını yaz.", true); modalKapat(); kariyerKartiAc(v); };
    }, function (err) { modalKapat(); hata(err); });
  };

  window.siyasetMuzesiEkrani = function () { stil(); iskelet("Siyaset Müzesi", '<div class="sm" id="smKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); ciz(el("smKap")); };
  window.siyasetMuzesiAc = function () { if (typeof modalKapat === "function") modalKapat(); ekranAc(window.siyasetMuzesiEkrani); };
})();
