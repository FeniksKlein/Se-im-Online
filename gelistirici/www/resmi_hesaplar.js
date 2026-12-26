/* =====================================================================
   26.12.2026 · OYUNUN RESMÎ SOSYAL MEDYA HESAPLARI (X, TikTok, Instagram)
   İstek (Ercan): "hesaplarımızı sabit tutup düğmeyle o hesaplara girebilecekleri bir yer"
   - Gündem: ince "Bizi takip et" şeridi (#rhSerit) — Sandık/Manşet'in altında; sırasını gundem_yayin_makam.js belirler.
   - Hesabım: "Resmî hesaplarımız" kartı (alt_menu.js hesabimUst, window.resmiHesapKarti).
   - Hesap adları sunucudaki uygulama ayarlarından gelir (hesap_x, hesap_tiktok, hesap_instagram); Yönetici Paneli ›
     Uygulama ayarları'ndan değişir, güncelleme gerekmez. Ayar boş bırakılırsa o düğme gizlenir.
   - Adresi istemci sabit kalıpla kurar, yalnız hesap adı değişebilir: başka siteye bağlantı açılamaz.
   - Düz <a target="_blank">: telefonda işletim sistemi hesabı uygulamada ya da tarayıcıda açar, oyun arkada durur.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_RESMI_HESAP) return;
  window.SO_RESMI_HESAP = true;

  var PLT = [
    { k: 'hesap_x', ad: 'X', varsayilan: 'secimonlinetr', kalip: /^[A-Za-z0-9_]{1,15}$/, url: function (h) { return 'https://x.com/' + h; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M17.8 3h3.1l-6.8 7.7L22 21h-6.2l-4.9-6.3L5.3 21H2.2l7.2-8.3L2 3h6.4l4.4 5.8zm-1.1 16.2h1.7L7.4 4.7H5.6z"/></svg>' },
    { k: 'hesap_tiktok', ad: 'TikTok', varsayilan: 'secimsimulasyonuonline', kalip: /^[A-Za-z0-9._]{2,24}$/, url: function (h) { return 'https://www.tiktok.com/@' + h; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M13.5 3.5v12a4 4 0 1 1-4-4"/><path d="M13.5 3.5c.4 3 2.4 4.9 5.5 5.2"/></svg>' },
    { k: 'hesap_instagram', ad: 'Instagram', varsayilan: 'secimsimulasyonu', kalip: /^[A-Za-z0-9._]{1,30}$/, url: function (h) { return 'https://www.instagram.com/' + h + '/'; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg>' }
  ];
  function liste() {
    var a = window.SO_UYGULAMA_AYAR || {};
    return PLT.map(function (p) {
      var h = Object.prototype.hasOwnProperty.call(a, p.k) ? a[p.k] : p.varsayilan;
      h = String(h == null ? '' : h).trim().replace(/^@/, '');
      return p.kalip.test(h) ? { ad: p.ad, hesap: h, url: p.url(h), ik: p.ik } : null;
    }).filter(Boolean);
  }
  function css() {
    if (document.getElementById('resmiHesapCss')) return;
    var st = document.createElement('style'); st.id = 'resmiHesapCss';
    st.textContent = '#rhSerit:empty{display:none}#rhSerit{margin:0 0 12px}' +
      '.rh-serit{display:flex;align-items:center;justify-content:space-between;gap:8px;padding:6px 6px 6px 14px;border-radius:14px;background:var(--panel);border:1px solid var(--line2);color:var(--txt)}' +
      '.rh-serit>b{font-size:15px;min-width:0}.rh-serit>span{display:flex;gap:6px;flex:none}' +
      '.rh-serit a{display:flex;align-items:center;justify-content:center;width:46px;height:44px;border-radius:11px;background:var(--panel2);border:1px solid var(--line2);color:var(--txt);text-decoration:none}' +
      '.rh-serit svg,.rh-satir svg{width:20px;height:20px;flex:none}' +
      '.rh-kart{margin:12px 0;padding:14px 14px 4px;border-radius:16px;background:var(--panel);border:1px solid var(--line2);color:var(--txt)}' +
      '.rh-kart h3{margin:0 0 8px;font-size:17px;color:var(--txt)}' +
      '.rh-satir{display:flex;align-items:center;gap:12px;min-height:58px;border-top:1px solid var(--line2);color:var(--txt);text-decoration:none}' +
      '.rh-satir>span{flex:1;min-width:0}.rh-satir b{display:block;font-size:15px}.rh-satir small{display:block;font-size:14px;color:var(--mut);overflow-wrap:anywhere}' +
      '.rh-satir em{flex:none;font-style:normal;font-size:14px;font-weight:700;padding:10px 14px;border-radius:11px;background:var(--panel2);border:1px solid var(--line2)}' +
      '.rh-serit a:active,.rh-satir:active em{background:var(--panel3)}';
    document.head.appendChild(st);
  }
  function bag(h, sinif, ic) { return '<a' + (sinif ? ' class="' + sinif + '"' : '') + ' href="' + h.url + '" target="_blank" rel="noopener noreferrer" aria-label="' + h.ad + ' hesabımızı aç: ' + h.hesap + '">' + ic + '</a>'; }
  function seritIc() {
    var l = liste(); if (!l.length) return '';
    return '<div class="rh-serit"><b>Bizi takip et</b><span>' + l.map(function (h) { return bag(h, '', h.ik); }).join('') + '</span></div>';
  }
  function kartIc() {
    var l = liste(); if (!l.length) return '';
    return '<section class="rh-kart" aria-label="Resmî hesaplarımız"><h3>Resmî hesaplarımız</h3>' + l.map(function (h) {
      return bag(h, 'rh-satir', h.ik + '<span><b>' + h.ad + '</b><small>@' + h.hesap + '</small></span><em>Takip et</em>');
    }).join('') + '</section>';
  }
  window.resmiHesapKarti = function () { css(); return '<div id="rhKart">' + kartIc() + '</div>'; };

  var eski = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ''; try { once = typeof eski === 'function' ? eski.apply(this, arguments) || '' : ''; } catch (_) {}
    try { css(); return once + '<div id="rhSerit">' + seritIc() + '</div>'; } catch (_) { return once; }
  };
  // Ayarlar ekrandan sonra gelirse ya da yönetici hesabı değiştirirse açık ekrandaki düğmeler de yenilenir.
  window.addEventListener('so-uygulama-ayar', function () {
    [['rhSerit', seritIc], ['rhKart', kartIc]].forEach(function (x) {
      var y = document.getElementById(x[0]); if (!y) return;
      var h = x[1](); if (y.getAttribute('data-h') !== h) { y.setAttribute('data-h', h); y.innerHTML = h; }
    });
  });
})();
