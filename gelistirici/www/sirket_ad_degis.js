/* 03.12.2026 · Şirket adı değiştirme — Şirketim › Özet sekmesine "Şirket adı" kartı ekler.
   Sunucu: sql/zz_20261203_sirket_ad_degistir.sql (sirket_ad_bilgi, sirket_ad_degistir).
   Kurallar: kuruluştan sonraki ilk 24 saatte bir kez ücretsiz; sonrası mağazadaki Ad Değiştirme hakkı
   ya da 50.000 ₺ ticaret sicil harcı; iki değişiklik arasında 7 gün; yalnız şirketi yöneten. */
(function () {
  "use strict";
  if (window.SO_SIRKET_AD_V1) return;
  window.SO_SIRKET_AD_V1 = true;

  const k = (x) => String(x == null ? "" : x).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const tl = (x) => (Number(x) || 0).toLocaleString("tr-TR", { maximumFractionDigits: 0 }) + " ₺";
  const ts = (x) => { try { return new Date(x).toLocaleString("tr-TR", { day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit" }); } catch (_) { return ""; } };
  const hata = (e) => toast(typeof hataCevir === "function" ? hataCevir((e && e.message) || String(e)) : String((e && e.message) || e), true);
  const ALAN = "width:100%;min-width:0;box-sizing:border-box;font-size:16px";

  function kartHtml(v) {
    let durum;
    if (v.bekleme_bitis) durum = '<p class="alt">Ad en son değişti; yeni değişiklik <b>' + k(ts(v.bekleme_bitis)) + "</b> tarihinden sonra yapılabilir.</p>";
    else if (v.ucretsiz) durum = '<p class="alt">Kuruluştan sonraki ilk 24 saat içindesin: adı <b>bir kez ücretsiz</b> düzeltebilirsin (' + k(ts(v.ucretsiz_bitis)) + "'e kadar).</p>";
    else durum = '<p class="alt">Ad değiştirmek için mağazadaki Ad Değiştirme hakkını (' + Number(v.jeton || 0) + " hakkın var) ya da " + tl(v.harc) + " ticaret sicil harcını kullanabilirsin. İki değişiklik arasında 7 gün olmalı.</p>";
    const gecmis = (v.gecmis || []).length
      ? '<div class="kucuk" style="margin-top:6px">Önceki adlar: ' + v.gecmis.map((g) => k(g.eski) + " (" + k(ts(g.zaman)) + ")").join(" · ") + "</div>" : "";
    return '<div class="kart" id="sadKart"><h3>Şirket adı</h3>'
      + '<div class="kv"><span>Kayıtlı ad</span><b>' + k(v.ad) + "</b></div>" + durum + gecmis
      + (v.bekleme_bitis ? "" : '<button type="button" class="btn ' + (v.ucretsiz ? "altin" : "ikinci") + '" id="sadBtn" style="min-height:48px">' + (v.ucretsiz ? "Adı ücretsiz düzelt" : "Şirket adını değiştir") + "</button>")
      + "</div>";
  }

  function modalAc(id, v) {
    if (typeof modal !== "function") return;
    const odemeHtml = v.ucretsiz ? '<p class="alt" style="color:var(--good)">Bu değişiklik ücretsiz.</p>'
      : '<div class="alan"><label for="sadOdeme" style="font-size:15px">Ödeme</label><select id="sadOdeme" style="' + ALAN + ';color-scheme:dark">'
        + '<option value="jeton"' + (Number(v.jeton) > 0 ? " selected" : " disabled") + ">Ad Değiştirme hakkı (" + Number(v.jeton || 0) + " hakkın var)</option>"
        + '<option value="para"' + (Number(v.jeton) > 0 ? "" : " selected") + ">Cüzdandan " + tl(v.harc) + " ticaret sicil harcı</option></select></div>"
        + (Number(v.jeton) > 0 ? "" : '<p class="kucuk">Ad Değiştirme hakkını Mağaza › Hizmetler bölümünden alabilirsin.</p>');
    const m = modal('<h3>Şirket adını değiştir</h3>'
      + '<p class="alt">Yeni ad 3-50 karakter olmalı. Gerçek marka adları, link, uygunsuz ifadeler ve başka bir şirketin aynısı kullanılamaz. Ortaklarına bildirim gider ve değişiklik ekonomi haberlerinde görünür.</p>'
      + '<div class="alan"><label for="sadYeni" style="font-size:15px">Yeni şirket adı</label>'
      + '<input id="sadYeni" maxlength="50" autocomplete="off" value="' + k(v.ad) + '" style="' + ALAN + '"></div>'
      + odemeHtml
      + '<button type="button" class="btn altin" id="sadOnay" style="min-height:48px">Adı değiştir</button>');
    const b = m.querySelector("#sadOnay");
    b.onclick = async () => {
      const y = m.querySelector("#sadYeni").value.trim().replace(/\s+/g, " ");
      if (y.length < 3 || y.length > 50) { toast("Şirket adı 3-50 karakter olmalı.", true); return; }
      if (y === v.ad) { toast("Yeni ad şimdikiyle aynı.", true); return; }
      const sec = m.querySelector("#sadOdeme");
      const odeme = v.ucretsiz ? "ucretsiz" : (sec ? sec.value : "para");
      b.disabled = true;
      try {
        const r = await API.rpc("sirket_ad_degistir", { p_sirket: id, p_ad: y, p_odeme: odeme });
        if (typeof modalKapat === "function") modalKapat();
        toast("Şirketin yeni adı: " + r.ad + (r.odeme === "para" ? " (" + tl(r.tutar) + " harç ödendi)" : r.odeme === "jeton" ? " (1 hak kullanıldı)" : ""));
        await window.sirketTekSirketEkrani(id, "genel");
      } catch (e) { b.disabled = false; hata(e); }
    };
  }

  async function genelEkle(id) {
    let v;
    try { v = await API.rpc("sirket_ad_bilgi", { p_sirket: id }); } catch (_) { return; }
    if (!v || !v.yetkili) return;
    const ic = document.getElementById("icerik"); if (!ic) return;
    const eski = document.getElementById("sadKart"); if (eski) eski.remove();
    const kartlar = ic.querySelectorAll(".kart");
    const hedef = kartlar.length > 1 ? kartlar[kartlar.length - 1] : null;
    if (hedef) hedef.insertAdjacentHTML("afterend", kartHtml(v)); else ic.insertAdjacentHTML("beforeend", kartHtml(v));
    const btn = document.getElementById("sadBtn"); if (btn) btn.onclick = () => modalAc(id, v);
  }

  function bagla() {
    const f = window.sirketTekSirketEkrani;
    if (typeof f !== "function") return false;
    if (f._sad) return true;
    const yeni = async function (id, tab) {
      const r = await f.apply(this, arguments);
      if (!tab || tab === "genel") { try { await genelEkle(Number(id)); } catch (_) {} }
      return r;
    };
    yeni._sad = true;
    window.sirketTekSirketEkrani = yeni;
    return true;
  }
  window.sirketAdDegistirAc = async function (id) {
    try { const v = await API.rpc("sirket_ad_bilgi", { p_sirket: Number(id) }); if (v && v.yetkili) modalAc(Number(id), v); else toast("Bu şirketin adını değiştirme yetkin yok.", true); }
    catch (e) { hata(e); }
  };
  if (!bagla()) { setTimeout(bagla, 1500); setTimeout(bagla, 4000); }
})();
