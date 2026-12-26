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
    { k: 'hesap_x', ad: 'X', sinif: 'rh-x', varsayilan: 'secimonlinetr', kalip: /^[A-Za-z0-9_]{1,15}$/, url: function (h) { return 'https://x.com/' + h; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M17.8 3h3.1l-6.8 7.7L22 21h-6.2l-4.9-6.3L5.3 21H2.2l7.2-8.3L2 3h6.4l4.4 5.8zm-1.1 16.2h1.7L7.4 4.7H5.6z"/></svg>' },
    { k: 'hesap_tiktok', ad: 'TikTok', sinif: 'rh-t', varsayilan: 'secimsimulasyonuonline', kalip: /^[A-Za-z0-9._]{2,24}$/, url: function (h) { return 'https://www.tiktok.com/@' + h; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><g stroke="#25f4ee" transform="translate(-1.1 -.8)"><path d="M13.5 3.5v12a4 4 0 1 1-4-4"/><path d="M13.5 3.5c.4 3 2.4 4.9 5.5 5.2"/></g><g stroke="#fe2c55" transform="translate(1.1 .8)"><path d="M13.5 3.5v12a4 4 0 1 1-4-4"/><path d="M13.5 3.5c.4 3 2.4 4.9 5.5 5.2"/></g><path d="M13.5 3.5v12a4 4 0 1 1-4-4"/><path d="M13.5 3.5c.4 3 2.4 4.9 5.5 5.2"/></svg>' },
    { k: 'hesap_instagram', ad: 'Instagram', sinif: 'rh-i', varsayilan: 'secimsimulasyonu', kalip: /^[A-Za-z0-9._]{1,30}$/, url: function (h) { return 'https://www.instagram.com/' + h + '/'; },
      ik: '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg>' }
  ];
  function liste() {
    var a = window.SO_UYGULAMA_AYAR || {};
    return PLT.map(function (p) {
      var h = Object.prototype.hasOwnProperty.call(a, p.k) ? a[p.k] : p.varsayilan;
      h = String(h == null ? '' : h).trim().replace(/^@/, '');
      return p.kalip.test(h) ? { ad: p.ad, hesap: h, url: p.url(h), ik: '<i class="rh-ik ' + p.sinif + '">' + p.ik + '</i>' } : null;
    }).filter(Boolean);
  }
  function css() {
    if (document.getElementById('resmiHesapCss')) return;
    var st = document.createElement('style'); st.id = 'resmiHesapCss';
    st.textContent = '#rhSerit:empty{display:none}#rhSerit{margin:0 0 12px}' +
      '.rh-serit,.rh-kart{position:relative;overflow:hidden;color:#fff;border:1.5px solid transparent;background:linear-gradient(100deg,#1d2a6b,#3b1f6e 52%,#6a1f5c) padding-box,linear-gradient(100deg,#36d6e7,#8f6bff 45%,#ff4f8b 75%,#ffb347) border-box}' +
      '.rh-serit{display:flex;align-items:center;justify-content:space-between;gap:8px;height:56px;box-sizing:border-box;padding:0 5px 0 14px;border-radius:16px;box-shadow:0 4px 18px rgba(143,75,220,.34)}' +
      '.rh-yazi{position:relative;min-width:0}.rh-yazi b{display:block;font-size:15px;line-height:1.15;font-weight:800;white-space:nowrap}.rh-yazi small{display:block;margin-top:2px;font-size:12px;line-height:1.15;color:rgba(255,255,255,.88);text-wrap:balance}' +
      // Üzerinden arada bir geçen ışık: yalnız transform, telefonu yormaz
      '.rh-serit::before{content:"";position:absolute;top:0;bottom:0;left:0;width:70px;background:linear-gradient(90deg,transparent,rgba(255,255,255,.26),transparent);transform:translateX(-90px) skewX(-18deg);animation:rhIsik 6s ease-in-out infinite;pointer-events:none}' +
      '@keyframes rhIsik{0%,62%{transform:translateX(-90px) skewX(-18deg)}100%{transform:translateX(900px) skewX(-18deg)}}' +
      '.rh-dizi{position:relative;display:flex;gap:2px;flex:none}.rh-dizi a{display:flex;align-items:center;justify-content:center;width:46px;height:46px;border-radius:13px;text-decoration:none}' +
      '.rh-ik{display:flex;align-items:center;justify-content:center;flex:none;width:38px;height:38px;box-sizing:border-box;border-radius:12px;color:#fff;border:1px solid rgba(255,255,255,.34);box-shadow:0 2px 8px rgba(0,0,0,.35);transition:transform .14s ease}' +
      '.rh-ik svg{width:20px;height:20px}' +
      '.rh-x{background:linear-gradient(145deg,#2b2f38,#050608)}.rh-t{background:linear-gradient(145deg,#23232b,#08080b)}' +
      '.rh-i{background:radial-gradient(circle at 28% 108%,#fdd66f 0,#f9793f 26%,#d62976 56%,#8b32c8 80%,#4f5bd5 100%)}' +
      '.rh-kart{margin:12px 0;padding:11px 12px 3px;border-radius:16px}.rh-kart h3{margin:0 0 7px;font-size:16px;line-height:1.3;font-weight:800;color:#fff}' +
      '.rh-satir{display:flex;align-items:center;gap:10px;min-height:52px;padding:5px 0;box-sizing:border-box;border-top:1px solid rgba(255,255,255,.15);color:#fff;text-decoration:none}' +
      '.rh-satir>span{flex:1;min-width:0}.rh-satir b{display:block;font-size:15px;line-height:1.2}.rh-satir small{display:block;font-size:14px;line-height:1.25;color:rgba(255,255,255,.8);overflow-wrap:anywhere}' +
      '.rh-satir em{flex:none;font-style:normal;font-size:14px;line-height:1;font-weight:800;padding:10px 13px;border-radius:99px;background:#fff;color:#2a1a55}' +
      '.rh-dizi a:active .rh-ik,.rh-satir:active .rh-ik,.rh-satir:active em{transform:scale(.93)}' +
      '.rh-dizi a:focus-visible,.rh-satir:focus-visible{outline:2px solid #fff;outline-offset:-2px}' +
      '@media(max-width:350px){.rh-satir{gap:8px}.rh-satir em{padding:9px 10px;font-size:13px}}' +
      '@media(prefers-reduced-motion:reduce){.rh-serit::before{display:none}.rh-ik{transition:none}}';
    document.head.appendChild(st);
  }
  function bag(h, sinif, ic) { return '<a' + (sinif ? ' class="' + sinif + '"' : '') + ' href="' + h.url + '" target="_blank" rel="noopener noreferrer" aria-label="' + h.ad + ' hesabımızı aç: ' + h.hesap + '">' + ic + '</a>'; }
  function seritIc() {
    var l = liste(); if (!l.length) return '';
    return '<div class="rh-serit"><div class="rh-yazi"><b>Bizi takip et</b><small>Gelişmelerden ilk senin haberin olsun</small></div><div class="rh-dizi">' + l.map(function (h) { return bag(h, '', h.ik); }).join('') + '</div></div>';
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
