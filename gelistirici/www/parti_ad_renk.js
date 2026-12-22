/* 01.12.2026 — Parti adı, kısa adı ve rengi üyelerin oylamasıyla değişir.
 * İstek (Ercan): "Üyelerin oylaması ile parti ismi ve rengi değiştirme seçeneği gelsin, logoda olduğu gibi."
 * Sunucu: parti_kimlik_durum, parti_kimlik_teklif, parti_kimlik_oyla, parti_kimlik_geri_cek.
 * - Genel başkan: "Ad ve rengi değiştir" → öneri penceresi (ad, kısa ad, renk paleti + serbest renk, canlı önizleme, gerekçe).
 * - Üyeler: parti sayfasında oylama kartı (eski → yeni önizleme, süre, katılım, Evet/Hayır).
 * - Eski "Parti adını değiştir" düğmesi de bu pencereyi açar.
 * partiDetay'ı sarar; parti_sekmeler.js bundan SONRA yüklenir (kart "Genel" sekmesinde kalır). */
(function () {
  'use strict';
  if (window.SO_PARTI_AD_RENK_V1) return;
  window.SO_PARTI_AD_RENK_V1 = true;

  var PALET = ['#b8336a', '#d63384', '#8e24aa', '#5e35b1', '#3949ab', '#0277bd', '#00838f', '#00897b',
    '#2e7d32', '#558b2f', '#9e7c0c', '#ef6c00', '#bf360c', '#c62828', '#8d6e63', '#5d4037', '#546e7a', '#37474f'];

  function x(s) { return typeof e === 'function' ? e(s) : String(s == null ? '' : s); }
  function hc(m) { return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function ts(t) { return typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR'); }

  function css() {
    if (document.getElementById('parCss')) return;
    var s = document.createElement('style'); s.id = 'parCss';
    s.textContent =
      '.par-onizle{display:flex;align-items:center;gap:12px;padding:12px;border-radius:14px;background:var(--panel2);margin:8px 0;min-width:0}' +
      '.par-amb{flex:0 0 auto;width:52px;height:52px;border-radius:14px;display:grid;place-items:center}' +
      '.par-amb svg{width:30px;height:30px}' +
      '.par-ad{min-width:0;flex:1}.par-ad b{display:block;font-size:16px;line-height:1.3;overflow-wrap:anywhere}' +
      '.par-cip{display:inline-block;margin-top:4px;padding:3px 10px;border-radius:999px;color:#fff;font-weight:800;font-size:13px;letter-spacing:.04em}' +
      '.par-ok{text-align:center;font-size:20px;color:var(--mut);margin:-2px 0}' +
      '.par-palet{display:grid;grid-template-columns:repeat(6,1fr);gap:8px;margin:6px 0 10px}' +
      '.par-palet button{min-height:44px;border-radius:12px;border:2px solid transparent;cursor:pointer}' +
      '.par-palet button.secili{border-color:#fff;box-shadow:0 0 0 2px var(--gold2,#d4af37)}' +
      '.par-alan{display:block;width:100%;min-width:0;box-sizing:border-box;margin:0 0 10px}' +
      '.par-alan label{display:block;font-size:15px;margin:0 0 6px;font-weight:600}' +
      '.par-alan input,.par-alan textarea{display:block;width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;padding:10px 12px;' +
      'border-radius:10px;border:1px solid var(--line2,var(--line));background:var(--bg);color:var(--txt);color-scheme:dark}' +
      '.par-alan input[type=color]{padding:4px;height:48px}' +
      '.par-alan textarea{min-height:90px;resize:vertical}' +
      '.par-uyari{font-size:14px;line-height:1.45;color:var(--gold2,#e0b84f);margin:4px 0 8px}' +
      '.par-cubuk{height:10px;border-radius:6px;background:var(--panel3,rgba(255,255,255,.08));overflow:hidden;margin:8px 0 4px}' +
      '.par-cubuk i{display:block;height:100%;background:var(--gold2,#d4af37)}' +
      '.par-satir{display:flex;gap:8px;flex-wrap:wrap}.par-satir .btn{flex:1 1 140px;min-height:48px}';
    document.head.appendChild(s);
  }

  function rgb(h) { var m = /^#([0-9a-f]{6})$/i.exec(h || ''); if (!m) return null; var n = parseInt(m[1], 16); return [n >> 16, (n >> 8) & 255, n & 255]; }
  function parlak(h) {
    var c = rgb(h); if (!c) return 0;
    var l = c.map(function (v) { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); });
    return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2];
  }
  function uzak(a, b) { var x1 = rgb(a), y = rgb(b); if (!x1 || !y) return 999; return Math.sqrt(Math.pow(x1[0] - y[0], 2) + Math.pow(x1[1] - y[1], 2) + Math.pow(x1[2] - y[2], 2)); }
  function renkUyari(h, diger) {
    if (!rgb(h)) return 'Renk #RRGGBB biçiminde olmalı.';
    var l = parlak(h);
    if (l < 0.03) return 'Bu renk çok koyu; ad ve amblem okunmaz.';
    if (l > 0.55) return 'Bu renk çok açık; beyaz yazı okunmaz.';
    var en = null;
    (diger || []).forEach(function (d) { var u = uzak(h, d.renk); if (!en || u < en.u) en = { u: u, kisa: d.kisa }; });
    if (en && en.u < 60) return 'Bu renk ' + en.kisa + ' rengine çok yakın; haritada karışır.';
    return '';
  }

  function onizle(ad, kisa, renk, amblem) {
    var svg = typeof amblemSvg === 'function' ? amblemSvg(amblem, renk) : '';
    return '<div class="par-onizle"><div class="par-amb" style="background:' + x(renk) + '22;color:' + x(renk) + '">' + svg + '</div>' +
      '<div class="par-ad"><b>' + x(ad) + '</b><span class="par-cip" style="background:' + x(renk) + '">' + x(kisa) + '</span></div></div>';
  }

  async function durumAl(pid) { return API.rpc('parti_kimlik_durum', { p_parti: Number(pid) }); }

  /* ------------------------------------------------------------ öneri penceresi */
  async function oneriModal(pid) {
    var d;
    try { d = await durumAl(pid); } catch (err) { toast(hc(err.message), true); return; }
    if (!d.gb_mi) { toast('Ad ve renk değişikliğini yalnızca genel başkan önerebilir.', true); return; }
    if (d.aktif) { toast('Süren bir ad/renk oylaması var; parti sayfasındaki karttan takip edebilirsin.', true); return; }
    if (d.tuzuk_oylamasi) { toast('Partide süren bir tüzük oylaması var. Sonuçlanınca öneri açabilirsin.', true); return; }
    if (d.bekleme_bit) { toast('Yeni ad/renk önerisi ' + ts(d.bekleme_bit) + ' tarihinden sonra açılabilir.', true); return; }
    var ozel = !!d.ozel_ad_hakki;
    css();
    var k = d.kural || {}, amb = (d.parti && d.parti.amblem) || '';
    var renk = String(d.renk || '#888888').toLowerCase();
    var m = modal('<h3 style="font-size:19px;font-weight:800">Parti adı ve rengini değiştir</h3>' +
      (ozel ? '<div class="olay basvuru"><b>Oyun Yönetimi özel ad değiştirme hakkı tanıdı.</b><p class="alt">Yeni ad üye oylaması olmadan, hemen yürürlüğe girer. Hak bir kez kullanılır.</p></div>' : '<p class="alt">Öneri üyelerin oyuna sunulur. Oylama ' + (k.sure_saat || 48) + ' saat sürer; son 3 günde oyuna girmiş üyelerin yarısından fazlası Evet demeli. Çoğunluk sağlanınca değişiklik hemen yürürlüğe girer. Oyuna girmeyen üyeler sayılmaz.</p>') +
      '<div class="kucuk" style="margin-top:6px">Bugün</div>' + onizle(d.ad, d.kisa, d.renk, amb) +
      '<div class="par-ok">↓</div><div id="parYeni"></div>' +
      '<div class="par-alan"><label for="parAd">Yeni parti adı</label><input id="parAd" maxlength="40" value="' + x(d.ad) + '"></div>' +
      '<div class="par-alan"><label for="parKisa">Kısa ad (2–6 büyük harf)</label><input id="parKisa" maxlength="6" value="' + x(d.kisa) + '" style="text-transform:uppercase"></div>' +
      '<div class="par-alan"><label>Parti rengi</label><div class="par-palet" role="group" aria-label="Renk seçenekleri">' +
      PALET.map(function (c) { return '<button type="button" data-renk="' + c + '" style="background:' + c + '" aria-label="' + c + '"></button>'; }).join('') +
      '</div><label for="parRenk" style="font-weight:500;font-size:14px">ya da istediğin tonu seç</label><input type="color" id="parRenk" value="' + x(renk) + '"></div>' +
      '<div class="par-uyari" id="parUyari"></div>' +
      '<div class="par-alan"><label for="parGerekce">Gerekçe (isteğe bağlı, üyeler görür)</label><textarea id="parGerekce" maxlength="1000" placeholder="Neden değişmeli? Yeni ad ve renk partiye ne katacak?"></textarea></div>' +
      '<div class="hata-metin" id="parHata"></div>' +
      '<button class="btn altin" id="parGonder" style="min-height:48px">' + (ozel ? 'Adı hemen değiştir' : 'Üyelerin oyuna sun (' + (k.sure_saat || 48) + ' saat)') + '</button>');
    var adI = m.querySelector('#parAd'), kisaI = m.querySelector('#parKisa'), renkI = m.querySelector('#parRenk');
    function ciz() {
      var r = renkI.value.toLowerCase();
      m.querySelector('#parYeni').innerHTML = onizle(adI.value.trim() || d.ad, (kisaI.value || d.kisa).toLocaleUpperCase('tr'), r, amb);
      m.querySelectorAll('[data-renk]').forEach(function (b) { var s = b.dataset.renk === r; b.classList.toggle('secili', s); b.setAttribute('aria-pressed', String(s)); });
      m.querySelector('#parUyari').textContent = r === String(d.renk).toLowerCase() ? '' : renkUyari(r, d.diger_renkler);
    }
    m.querySelectorAll('[data-renk]').forEach(function (b) { b.onclick = function () { renkI.value = b.dataset.renk; ciz(); }; });
    adI.oninput = kisaI.oninput = renkI.oninput = ciz;
    ciz();
    m.querySelector('#parGonder').onclick = async function () {
      var b = this; b.disabled = true; m.querySelector('#parHata').textContent = '';
      try {
        await API.rpc('parti_kimlik_teklif', { p_ad: adI.value, p_kisa: kisaI.value.toLocaleUpperCase('tr'), p_renk: renkI.value.toLowerCase(), p_gerekce: m.querySelector('#parGerekce').value });
        modalKapat(); toast(ozel ? 'Partinin adı değiştirildi. Özel hak kullanıldı.' : 'Önerin üyelerin oyuna sunuldu.');
        partiDetay(pid);
      } catch (err) { b.disabled = false; m.querySelector('#parHata').textContent = hc(err.message); }
    };
  }

  /* ------------------------------------------------------------ parti sayfası kartı */
  function kartHtml(d, pid) {
    var a = d.aktif, k = d.kural || {}, amb = (d.parti && d.parti.amblem) || '';
    if (!a) {
      if (!d.gb_mi) return '';
      return '<div class="kart" id="parKart"><h2>Ad ve renk</h2><p class="alt">Partinin adını, kısa adını ve rengini değiştirmek için üyelerin oyuna öneri sunabilirsin.' +
        (d.bekleme_bit ? ' Yeni öneri ' + x(ts(d.bekleme_bit)) + ' tarihinden sonra açılabilir.' : '') + '</p>' +
        '<button class="btn ikinci" type="button" data-par="oner"' + (d.bekleme_bit || d.tuzuk_oylamasi ? ' disabled' : '') + '>Ad ve renk değişikliği öner</button></div>';
    }
    var yuzde = a.yeter ? Math.min(100, Math.round(a.katilim * 100 / a.yeter)) : 100;
    var oy = a.uygun
      ? '<div class="par-satir" style="margin-top:10px"><button class="btn ' + (a.benim_oy === 'evet' ? 'altin' : 'ikinci') + '" data-par="evet">Evet' + (a.benim_oy === 'evet' ? ' ✓' : '') + '</button>' +
        '<button class="btn ' + (a.benim_oy === 'hayir' ? 'tehlike' : 'ikinci') + '" data-par="hayir">Hayır' + (a.benim_oy === 'hayir' ? ' ✓' : '') + '</button></div>' +
        '<div class="kucuk" style="margin-top:6px">' + (a.benim_oy ? 'Oyunu süre bitene kadar değiştirebilirsin.' : 'Henüz oy kullanmadın.') + '</div>'
      : (d.uyeyim ? '<div class="kucuk" style="margin-top:8px">Bu öneri açıldıktan sonra partiye katıldığın için bu oylamada oy hakkın yok.</div>' : '');
    return '<div class="kart" id="parKart"><h2>Ad ve renk oylaması</h2>' +
      '<div class="kucuk">' + x(a.teklif_eden || 'Genel Başkan') + ' önerdi · ' + x(ts(a.bit)) + ' tarihine kadar açık</div>' +
      onizle(a.eski_ad, a.eski_kisa, a.eski_renk, amb) + '<div class="par-ok">↓</div>' + onizle(a.yeni_ad, a.yeni_kisa, a.yeni_renk, amb) +
      (a.gerekce ? '<p class="alt" style="white-space:pre-wrap;margin:6px 0">' + x(a.gerekce) + '</p>' : '') +
      '<div class="par-cubuk" aria-hidden="true"><i style="width:' + yuzde + '%"></i></div>' +
      (a.aktif_kural ? '<div class="kucuk">' + a.katilim + ' üye oy kullandı. Kabul için en az ' + a.yeter + ' Evet gerekiyor (son 3 günde aktif ' + a.uye_sayisi + ' üye). Çoğunluk sağlanınca hemen yürürlüğe girer.</div>' :
      '<div class="kucuk">Katılım ' + a.katilim + ' / gereken en az ' + a.yeter + ' (oy hakkı olan ' + a.uye_sayisi + ' üye). Sonuç süre bitince açıklanır; üyelerin yarısından fazlası Evet derse hemen kabul edilir.</div>') +
      oy + (d.gb_mi ? '<button class="btn tehlike" type="button" data-par="geri" style="margin-top:10px">Öneriyi geri çek</button>' : '') + '</div>';
  }

  async function kartKur(pid) {
    var kok = document.getElementById('icerik'); if (!kok) return;
    var d; try { d = await durumAl(pid); } catch (_) { return; }
    var html = kartHtml(d, pid); if (!html) return;
    css();
    var eski = document.getElementById('parKart'); if (eski) eski.remove();
    var yer = document.getElementById('partiKimlikKart') || document.getElementById('partiAdayKart');
    var tmp = document.createElement('div'); tmp.innerHTML = html; var kart = tmp.firstChild;
    if (yer && yer.parentNode === kok) kok.insertBefore(kart, yer); else return;
    kart.querySelectorAll('[data-par]').forEach(function (b) {
      b.onclick = async function () {
        var t = b.dataset.par;
        if (t === 'oner') return oneriModal(pid);
        if (t === 'geri' && !confirm('Ad/renk önerisini geri çekmek istediğine emin misin?')) return;
        b.disabled = true;
        try {
          if (t === 'geri') { await API.rpc('parti_kimlik_geri_cek', { p_degisim: d.aktif.id }); toast('Öneri geri çekildi.'); }
          else { var r = await API.rpc('parti_kimlik_oyla', { p_degisim: d.aktif.id, p_oy: t }); toast(r && !r.aktif ? 'Oylama sonuçlandı.' : 'Oyun kaydedildi.'); }
          partiDetay(pid);
        } catch (err) { b.disabled = false; toast(hc(err.message), true); }
      };
    });
  }

  window.partiAdRenkModal = oneriModal;
  // Eski "Parti adını değiştir" düğmesi de yeni pencereyi açar.
  window.partiAdModal = oneriModal;
  try { partiAdModal = oneriModal; } catch (_) {}

  function sar() {
    if (typeof window.partiDetay !== 'function' || window.partiDetay._par) return false;
    var eski = window.partiDetay;
    var yeni = async function (id) {
      var r = await eski.apply(this, arguments);
      try { await kartKur(id); } catch (_) {}
      return r;
    };
    Object.keys(eski).forEach(function (k) { yeni[k] = eski[k]; });
    yeni._par = true;
    window.partiDetay = yeni;
    try { partiDetay = yeni; } catch (_) {}
    return true;
  }
  if (!sar()) document.addEventListener('DOMContentLoaded', sar);
})();
