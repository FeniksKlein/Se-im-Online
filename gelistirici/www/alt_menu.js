/* =====================================================================
   10.12.2026 · ALT MENÜ 2.0 — konu sekmeleri (Parti Kur tarzı kaydırmalı çubuk)
   İstek (Ercan): "Parti Kur'daki gibi sağa sola kayan alt menü; oyundaki menüler konularına göre
   sekmelerde toplansın (Medya: TV, gazete, dergi, kitap...; Parti; Meclis; Ekonomi...). Mevcut
   menüleri bozma, yalnız giriş yerlerini taşı."

   · Alt çubuk: 10 konu sekmesi yana kaydırılır; sağda sabit "Menü" (eski çekmece + arama aynen durur).
     Geniş ekranda (tablet) sekmeler eşit yayılır, kaydırma gerekmez. Kaydırma konumu ekranlar arasında
     korunur; açık sekme görünür değilse ortaya getirilir. Fareyle sürükleme ve tekerlek de çalışır.
   · Gündem, Sohbet ve Ekonomi doğrudan kendi ekranını açar (Ekonomi'nin kendi üst sekmeleri var).
     Devlet, Meclis, Parti, Seçim, Medya, Toplum ve Hesabım birer "merkez" açar: o konudaki bütün
     ekranların girişi, başlıklar altında kartlar hâlinde; üstte "bu bölümde ara" kutusu.
   · Hiçbir ekran değişmedi; kartlar var olan ekranları açar. Bir ekran yüklü değilse kart görünmez.
   · Oyuncuya giden hiçbir metinde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_ALT_MENU) return;

  /* ---------------------------------------------------------------- yardımcılar */
  function Dx() { try { return typeof D !== 'undefined' ? D : null; } catch (_) { return null; } }
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function var_(ad) { return !!g(ad); }
  function sayiTr(n) { return Number(n || 0).toLocaleString('tr-TR'); }
  // Medya vitrini sektör çizimleri (120×90; renk kartın kendi tonundan)
  var RESIM = {
    kursu: '<rect x="14" y="14" width="64" height="38" rx="12" fill="rgba(255,255,255,.16)"/><path d="M28 52l-6 12 16-12" fill="rgba(255,255,255,.16)"/><rect x="24" y="24" width="40" height="4" rx="2" fill="#fff" opacity=".85"/><rect x="24" y="33" width="28" height="4" rx="2" fill="#fff" opacity=".5"/><rect x="48" y="40" width="58" height="34" rx="11" fill="rgba(255,255,255,.28)"/><path d="M94 74l6 10-15-10" fill="rgba(255,255,255,.28)"/><text x="58" y="64" font-size="20" font-weight="900" fill="#fff" font-family="system-ui">#</text><rect x="72" y="50" width="26" height="4" rx="2" fill="#fff" opacity=".8"/><rect x="72" y="59" width="18" height="4" rx="2" fill="#fff" opacity=".5"/><circle cx="100" cy="18" r="7" fill="#fff" opacity=".9"/><path d="M97 18l2 2 4-4" stroke="currentColor" stroke-width="2" fill="none"/>',
    tv: '<path d="M46 10l14 14 14-14" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" opacity=".7"/><rect x="14" y="24" width="92" height="56" rx="10" fill="rgba(255,255,255,.2)"/><rect x="21" y="31" width="64" height="42" rx="6" fill="rgba(0,0,0,.35)"/><path d="M24 62c8-14 14 6 22-8s12 10 20-4 10 6 16 0" stroke="#fff" stroke-width="2.5" fill="none" opacity=".85"/><circle cx="96" cy="38" r="4" fill="#fff" opacity=".75"/><circle cx="96" cy="52" r="4" fill="#fff" opacity=".45"/><rect x="25" y="35" width="22" height="9" rx="4.5" fill="#ff3b4e"/><text x="29" y="42" font-size="6.5" font-weight="900" fill="#fff" font-family="system-ui">CANLI</text>',
    gazete: '<path d="M22 16h70v62a6 6 0 0 1-6 6H28a6 6 0 0 1-6-6z" fill="rgba(255,255,255,.88)"/><path d="M92 30h10v48a6 6 0 0 1-6 6h-10" fill="rgba(255,255,255,.4)"/><rect x="30" y="23" width="54" height="8" rx="2" fill="currentColor" opacity=".85"/><rect x="30" y="37" width="24" height="20" rx="2" fill="currentColor" opacity=".35"/><rect x="58" y="37" width="26" height="3.5" rx="1.7" fill="currentColor" opacity=".55"/><rect x="58" y="44" width="26" height="3.5" rx="1.7" fill="currentColor" opacity=".4"/><rect x="58" y="51" width="18" height="3.5" rx="1.7" fill="currentColor" opacity=".4"/><rect x="30" y="62" width="54" height="3.5" rx="1.7" fill="currentColor" opacity=".35"/><rect x="30" y="69" width="40" height="3.5" rx="1.7" fill="currentColor" opacity=".35"/>',
    kitap: '<rect x="16" y="22" width="16" height="58" rx="3" fill="rgba(255,255,255,.75)"/><rect x="34" y="14" width="14" height="66" rx="3" fill="rgba(255,255,255,.4)"/><rect x="50" y="28" width="12" height="52" rx="3" fill="rgba(255,255,255,.6)"/><rect x="20" y="32" width="8" height="3" rx="1.5" fill="currentColor" opacity=".7"/><rect x="38" y="26" width="6" height="3" rx="1.5" fill="#fff"/><path d="M66 80l10-40 13 3-10 40z" fill="rgba(255,255,255,.3)"/><path d="M86 52c6-4 14-4 20 0v26c-6-4-14-4-20 0z" fill="rgba(255,255,255,.85)"/><path d="M86 52c-6-4-14-4-20 0v26c6-4 14-4 20 0z" fill="rgba(255,255,255,.65)"/><path d="M8 82h108" stroke="#fff" stroke-width="2.5" opacity=".5" stroke-linecap="round"/>',
    sinema: '<g transform="rotate(-12 40 30)"><rect x="12" y="20" width="62" height="12" rx="2" fill="#fff" opacity=".9"/><path d="M20 20l8 12M34 20l8 12M48 20l8 12M62 20l8 12" stroke="currentColor" stroke-width="4" opacity=".8"/></g><rect x="12" y="36" width="62" height="40" rx="4" fill="rgba(255,255,255,.25)"/><rect x="18" y="44" width="36" height="4" rx="2" fill="#fff" opacity=".8"/><rect x="18" y="53" width="26" height="4" rx="2" fill="#fff" opacity=".5"/><rect x="18" y="62" width="30" height="4" rx="2" fill="#fff" opacity=".5"/><circle cx="92" cy="52" r="22" fill="rgba(255,255,255,.22)"/><circle cx="92" cy="52" r="6" fill="#fff" opacity=".9"/><circle cx="92" cy="38" r="5" fill="#fff" opacity=".55"/><circle cx="92" cy="66" r="5" fill="#fff" opacity=".55"/><circle cx="78" cy="52" r="5" fill="#fff" opacity=".55"/><circle cx="106" cy="52" r="5" fill="#fff" opacity=".55"/>',
    muzik: '<circle cx="46" cy="50" r="34" fill="rgba(0,0,0,.35)"/><circle cx="46" cy="50" r="34" fill="none" stroke="rgba(255,255,255,.35)" stroke-width="1.5"/><circle cx="46" cy="50" r="25" fill="none" stroke="rgba(255,255,255,.15)" stroke-width="1"/><circle cx="46" cy="50" r="18" fill="none" stroke="rgba(255,255,255,.15)" stroke-width="1"/><circle cx="46" cy="50" r="10" fill="#fff" opacity=".85"/><circle cx="46" cy="50" r="2.5" fill="currentColor"/><path d="M88 18v40" stroke="#fff" stroke-width="4" stroke-linecap="round"/><path d="M88 18l18 6v8l-18-6" fill="#fff"/><ellipse cx="81" cy="60" rx="9" ry="7" fill="#fff"/><path d="M104 46v22" stroke="#fff" stroke-width="3" opacity=".6" stroke-linecap="round"/><ellipse cx="99" cy="70" rx="6.5" ry="5" fill="#fff" opacity=".6"/>'
  };
  function profil() { var d = Dx(); return d && d.durum && d.durum.profil || {}; }
  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function normal(x) { return String(x || '').toLocaleLowerCase('tr-TR').replace(/ı/g, 'i').replace(/ğ/g, 'g').replace(/ü/g, 'u').replace(/ş/g, 's').replace(/ö/g, 'o').replace(/ç/g, 'c').replace(/[âà]/g, 'a').replace(/î/g, 'i').replace(/û/g, 'u'); }
  function hata() { var t = g('toast'); if (t) t('Bu bölüm şu an açılamadı. Sayfayı yenileyip yeniden dene.', true); }
  function sekme(k, once) { return function () { var s = g('sekmeAc'); if (!s) return hata(); if (once) try { once(); } catch (_) {} s(k); }; }
  function ekran(ad) { var a = [].slice.call(arguments, 1); return function () { var f = g(ad), e = g('ekranAc'); if (!f) return hata(); if (e) e(function () { return f.apply(null, a); }); else f.apply(null, a); }; }
  function cagir(ad) { var a = [].slice.call(arguments, 1); return function () { var f = g(ad); if (!f) return hata(); f.apply(null, a); }; }
  function pa(ad) { var a = [].slice.call(arguments, 1); return function () { var f = g('soPa'); if (!f) return hata(); f.apply(null, [ad].concat(a)); }; }
  function makamVar(tur) { return (profil().makamlar || []).some(function (m) { return tur instanceof RegExp ? tur.test(m.tur) : m.tur === tur; }); }
  function partili() { var p = profil(); return !!(p.parti && p.parti.id); }
  function genelBaskan() { var p = profil(); return !!(p.gb || p.gb_vekaleten); }
  function yonetici() { var p = profil(); return !!(p.yonetici || (p.yetkiler && p.yetkiler.moderator)); }
  function azHareket() { try { return window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } }

  /* ---------------------------------------------------------------- simgeler (24px çizgi) */
  var P = {
    gundem: '<path d="M4 5h13v14H6a2 2 0 0 1-2-2z"/><path d="M17 9h3v8a2 2 0 0 1-2 2M7 9h7M7 12.5h7M7 16h4"/>',
    sohbet: '<path d="M4 5h16v11H9l-5 4z"/><path d="M8 9.5h8M8 12.5h5"/>',
    ekonomi: '<path d="M4 19V5M4 19h16"/><path d="m7 15 4-4 3 3 5-6"/><path d="M15 8h4v4"/>',
    devlet: '<path d="M12 3 3 8h18z"/><path d="M5 10v7M9.5 10v7M14.5 10v7M19 10v7M3 20h18"/>',
    meclis: '<path d="M3 17a9 9 0 0 1 18 0"/><path d="M6.5 17a5.5 5.5 0 0 1 11 0"/><path d="M10 17a2 2 0 0 1 4 0M3 20h18"/>',
    parti: '<path d="M5 21V4"/><path d="M5 4.5c4-2 7 2 12 0v8c-5 2-8-2-12 0"/>',
    secim: '<path d="M4 11h16v9H4z"/><path d="M8 11V4h8v7M10 7.5l1.5 1.5L14 6"/>',
    medya: '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M8 3l4 3 4-3"/><path d="m10.5 9.5 4 2.5-4 2.5z"/>',
    cicek: '<circle cx="12" cy="8.500" r="2"/><path d="M12 6.500a2.300 2.300 0 1 1 1.900 3.400M12 6.500a2.300 2.300 0 1 0-1.900 3.400M10.100 9.900a2.300 2.300 0 1 0 3.800 0M12 13v8M12 18c-3 0-4.500-1.500-5-4 2.800 0 4.500 1.400 5 4Zm0 1.500c.500-2.500 2-3.900 5-3.900-.500 2.500-2.200 3.900-5 3.900Z"/>',
    toplum: '<circle cx="8" cy="8" r="3"/><circle cx="16.5" cy="9" r="2.5"/><path d="M3 19c0-3.5 2.2-5.5 5-5.5s5 2 5 5.5M13.5 19c0-2.8 1.3-4.4 3-4.4S21 16 21 19"/>',
    ben: '<circle cx="12" cy="8" r="3.6"/><path d="M5 20c.8-4 3.6-6 7-6s6.2 2 7 6"/>',
    menu: '<rect x="4" y="4" width="6.5" height="6.5" rx="1.6"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.6"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.6"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.6"/>',
    ara: '<circle cx="11" cy="11" r="6.5"/><path d="m20 20-4.2-4.2"/>',
    kursu: '<path d="M12 3a2 2 0 0 1 2 2v4a2 2 0 0 1-4 0V5a2 2 0 0 1 2-2z"/><path d="M8 9a4 4 0 0 0 8 0M12 13v2M6 15h12l-1 6H7z"/>',
    tv: '<rect x="3" y="6" width="18" height="12" rx="2"/><path d="M8 3l4 3 4-3M8 21h8"/>',
    gazete: '<rect x="3" y="5" width="18" height="15" rx="1"/><path d="M6 9h12M6 12h5M6 15h5M13 12h5v4h-5z"/>',
    dergi: '<path d="M6 3h11a1 1 0 0 1 1 1v16l-3-2-3 2-3-2-3 2V4a1 1 0 0 1 1-1z"/><circle cx="11.5" cy="9" r="2.5"/><path d="M9 14h5"/>',
    kitap: '<path d="M4 5a2 2 0 0 1 2-2h13v16H6a2 2 0 0 0-2 2z"/><path d="M4 21a2 2 0 0 1 2-2h13v2M8 7h7"/>',
    pano: '<rect x="3" y="4" width="18" height="11" rx="1.5"/><path d="M8 15v6M16 15v6M7 8h6M7 11h10"/>',
    sinema: '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="m3 7 3-4M9 7l3-4M15 7l3-4M3 11h18"/>',
    muzik: '<path d="M9 18V6l11-2v12"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="17.5" cy="16" r="2.5"/>',
    ajans: '<path d="M3 10v4h3l8 4V6L6 10z"/><path d="M17 9a4 4 0 0 1 0 6M19.5 7a7 7 0 0 1 0 10"/>',
    akis: '<path d="M5 12h14M5 6h14M5 18h9"/>',
    harita: '<path d="M12 21s-6-6-6-11a6 6 0 0 1 12 0c0 5-6 11-6 11z"/><circle cx="12" cy="10" r="2.2"/>',
    aday: '<rect x="4" y="3" width="16" height="18" rx="2"/><circle cx="12" cy="9.5" r="2.6"/><path d="M8 17c.6-2 2-3 4-3s3.4 1 4 3"/>',
    takvim: '<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>',
    grafik: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
    miting: '<path d="M3 10v4h3l8 4V6L6 10z"/><path d="M17 9a4 4 0 0 1 0 6"/>',
    bina: '<path d="M4 21V9l8-5 8 5v12"/><path d="M9 21v-6h6v6M4 21h16"/>',
    il: '<path d="M4 21V7l8-4v18M12 9l8 3v9M2 21h20M8 10v2M8 15v2M16 15v2"/>',
    kalkan: '<path d="M12 3 4 6v6c0 4.5 3.4 8 8 9 4.6-1 8-4.5 8-9V6z"/><path d="m9 12 2 2 4-4"/>',
    el: '<path d="M7 11V6a1.5 1.5 0 0 1 3 0v4M10 10V4.5a1.5 1.5 0 0 1 3 0V10M13 10V5.5a1.5 1.5 0 0 1 3 0V12M16 9.5a1.5 1.5 0 0 1 3 0V14c0 4-3 7-7 7s-6-2-7.5-5L3 12.5a1.5 1.5 0 0 1 2.5-1.6L7 13"/>',
    terazi: '<path d="M12 3v18M7 21h10M4 7h16M6 7l-3 6a3 3 0 0 0 6 0zM18 7l-3 6a3 3 0 0 0 6 0z"/>',
    kilit: '<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
    dosya: '<path d="M6 3h9l3 3v15H6z"/><path d="M15 3v3h3M9 10h6M9 13h6M9 16h4"/>',
    zarf: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/>',
    kriz: '<path d="M12 3 2 20h20z"/><path d="M12 10v4M12 17h.01"/>',
    para: '<rect x="3" y="6" width="18" height="13" rx="3"/><path d="M3 10.5h18M16 15h2"/>',
    banka: '<path d="M3 9 12 4l9 5"/><path d="M5 10v7M10 10v7M14 10v7M19 10v7M3 20h18"/>',
    kupa: '<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M16 5h3a3 3 0 0 1-3 4M8 5H5a3 3 0 0 0 3 4M12 13v4M8 20h8"/>',
    kalp: '<path d="M12 20s-7-4.5-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.5-7 10-7 10z"/>',
    cesme: '<path d="M5 14h14l-2 6H7z"/><path d="M12 14V7M12 7c-3 0-4 2-4 4M12 7c3 0 4 2 4 4M12 4v3"/>',
    soru: '<circle cx="12" cy="12" r="9"/><path d="M9.5 9.5a2.5 2.5 0 1 1 3.6 2.2c-.7.4-1.1 1-1.1 1.8M12 17v.2"/>',
    zil: '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20a2 2 0 0 0 4 0"/>',
    gorev: '<rect x="4" y="4" width="16" height="16" rx="3"/><path d="m8 12 3 3 5-6"/>',
    canta: '<rect x="3" y="7" width="18" height="13" rx="2"/><path d="M9 7V5a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2M3 12h18"/>',
    magaza: '<path d="M4 9h16l-1 11H5z"/><path d="M8 9V7a4 4 0 0 1 8 0v2"/>',
    kart: '<rect x="3" y="5" width="18" height="14" rx="2"/><circle cx="9" cy="11" r="2.5"/><path d="M5.5 16c.6-2 2-3 3.5-3s2.9 1 3.5 3M14 10h4M14 13h4"/>',
    ayar: '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/>',
    yildiz: '<path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>',
    muze: '<path d="M12 3 3 8h18z"/><path d="M5 10v7M9.5 10v7M14.5 10v7M19 10v7M3 20h18"/><circle cx="12" cy="6.4" r=".6"/>',
    sendika: '<path d="M7 11V7a5 5 0 0 1 10 0v4"/><path d="M5 11h14v4a7 7 0 0 1-14 0z"/>',
    hukumet: '<path d="M12 3 4 7v5c0 4 3.4 7.6 8 9 4.6-1.4 8-5 8-9V7z"/><path d="M9 12h6M12 9v6"/>',
    gozalti: '<rect x="4" y="3" width="16" height="18" rx="2"/><path d="M9 3v18M15 3v18"/>',
    vali: '<circle cx="12" cy="7" r="3"/><path d="M5 21v-2a5 5 0 0 1 5-5h4a5 5 0 0 1 5 5v2"/><path d="m12 14 1.2 3-1.2 2-1.2-2z"/>',
    oy: '<path d="M7 12l3 3 7-7"/><rect x="3" y="3" width="18" height="18" rx="3"/>',
    salon: '<path d="M2 18a10 10 0 0 1 20 0"/><path d="M6 18a6 6 0 0 1 12 0"/><circle cx="12" cy="8" r="1.4"/><path d="M2 21h20"/>',
    tavla: '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M12 4v16M5.500 4l1.500 6 1.500-6M15.500 20l1.500-6 1.500 6"/><circle cx="17" cy="8" r="1.600"/><circle cx="7" cy="16" r="1.600"/>',
    yarisma: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 3"/><path d="M9 2h6"/>'
  };
  function svg(k, cls) { return '<svg class="' + (cls || '') + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + (P[k] || P.menu) + '</svg>'; }

  /* ---------------------------------------------------------------- sekmeler */
  // [anahtar, ad, simge, renk1, renk2, açılış] — açılış: 'dogrudan' (var olan sekme) ya da merkez
  var SEKMELER = [
    { k: 'gundem',  ad: 'Gündem',  ik: 'gundem',  r: ['#e0496a', '#3c1638'], ac: 'gundem' },
    { k: 'sohbet',  ad: 'Sohbet',  ik: 'sohbet',  r: ['#3a92e8', '#13284f'], ac: 'sohbet' },
    { k: 'ekonomi', ad: 'Ekonomi', ik: 'ekonomi', r: ['#22b192', '#11363d'], ac: 'ekonomi' },
    { k: 'devlet',  ad: 'Devlet',  ik: 'devlet',  r: ['#5577ea', '#131c47'], ac: 'k_devlet' },
    { k: 'meclis',  ad: 'Meclis',  ik: 'meclis',  r: ['#1fb0b4', '#0f3442'], ac: 'k_meclis' },
    { k: 'parti',   ad: 'Parti',   ik: 'parti',   r: ['#d24a7c', '#36173a'], ac: 'k_parti' },
    { k: 'secim',   ad: 'Seçim',   ik: 'secim',   r: ['#e58a3a', '#43241f'], ac: 'k_secim' },
    { k: 'medya',   ad: 'Medya',   ik: 'medya',   r: ['#9b6cff', '#291f5c'], ac: 'k_medya' },
    { k: 'toplum',  ad: 'Toplum',  ik: 'toplum',  r: ['#e7a93c', '#3f2c12'], ac: 'k_toplum' },
    { k: 'ben',     ad: 'Hesabım', ik: 'ben',     r: ['#7f8fc9', '#20284a'], ac: 'k_ben' }
  ];
  var SEKME_ESLE = {
    gundem: 'gundem', sohbet: 'sohbet', ekonomi: 'ekonomi',
    devlet: 'devlet', yonetim: 'devlet', belediye: 'devlet', bakanlik: 'devlet', adliye: 'devlet', k_devlet: 'devlet',
    meclis: 'meclis', k_meclis: 'meclis', parti: 'parti', k_parti: 'parti',
    harita: 'secim', k_secim: 'secim', k_medya: 'medya', dernek: 'toplum', k_toplum: 'toplum',
    ben: 'ben', hayat: 'ben', k_ben: 'ben'
  };
  function aktif() { var d = Dx(); return SEKME_ESLE[d && d.sekme || 'gundem'] || ''; }
  function sekmeBul(k) { for (var i = 0; i < SEKMELER.length; i++) if (SEKMELER[i].k === k) return SEKMELER[i]; return null; }

  /* ---------------------------------------------------------------- merkezler (kartlar) */
  // kart: { ad, alt, ik, git, gor?, rz? , one? (öne çıkan, geniş) }
  function M() {
    var p = profil(), pid = p.parti && +p.parti.id;
    var devletSek = function (s) { return sekme('devlet', function () { var d = Dx(); if (d) d.devletSekme = s; }); };
    var meclisSek = function (s) { return function () { var f = g('meclisSekmeAc'); if (!f) return hata(); f(s); }; };
    return {
      devlet: { baslik: 'Devlet', alt: 'Hükümet, yargı ve il idaresi: devletin kurumları tek yerde.', bolumler: [
        ['Yüz yüze', [
          { ad: 'Randevu ve Ziyaret', alt: 'Makamlardan randevu, kurum adına heyet görüşmesi, ilindeki ziyaretler', ik: 'takvim', git: pa('randevu'), gor: function () { return var_('randevuAc'); }, one: true },
          // 26.12.2026 (Destek #3728): bildirimler "Devlet › Protokol" diyordu ama menüde bu ad yoktu
          { ad: 'Protokol', alt: 'Açık törenlere ve parti toplantılarına katıl, kıdem kazan', ik: 'takvim', git: ekran('protokolEkrani'), gor: function () { return var_('protokolEkrani'); }, one: true },
          // 31.12.2026: Cumhurbaşkanlığı makam odaları ve başdanışman (kulliye.js)
          { ad: 'Cumhurbaşkanlığı', alt: 'Cumhurbaşkanı, yardımcıları ve başdanışmanın makam odaları', ik: 'hukumet', git: cagir('kulliyeAc'), gor: function () { return !!window.KLY && window.KLY.acik(); }, one: true },
          // 31.12.2026 (Ercan): bakan, vali, belediye, il başkanı ve kurumların makam odaları (makam_odalari.js)
          { ad: 'Makam odaları', alt: 'Bakanlar, valiler, belediye ve il başkanları makamında', ik: 'bina', git: cagir('makamOdalariAc'), gor: function () { return !!window.MKO && window.MKO.acik(); }, one: true },
          // 22.12.2026: Cumhurbaşkanlığı Kriz Masası — Cumhurbaşkanı makamları acil toplantıya çağırır; çağrılan buradan katılır
          // 30.12.2026: görevi bırakanın notu, tören ve makamların kalıcı defteri
          { ad: 'Devir Teslim', alt: 'Tören izle, veda notu bırak, makamların defterini oku', ik: 'kitap', git: cagir('devirTeslimAc'), gor: function () { return !!window.DVT && window.DVT.varMi(); }, rz: function () { var n = window.DVT ? window.DVT.is() : 0; return n ? 'Not bekliyor' : ''; }, one: true },
          { ad: 'Kriz Masası', alt: 'Cumhurbaşkanının acil toplantıları: çağrıldıysan buradan katıl, kararları oku', ik: 'kriz', git: cagir('krizMasasiAc'), gor: function () { return var_('krizMasasiAc') && !!window.SO_KRIZ_MASASI && window.SO_KRIZ_MASASI.acik(); }, one: true }
        ]],
        ['Makamların', [
          { ad: 'Resmî makam odam', alt: 'Görevinin odası: seni ziyaret edenler burayı görür', ik: 'bina', git: function () { window.MKO.benimAc(); }, gor: function () { return !!window.MKO && window.MKO.acik() && window.MKO.benimVar(); }, one: true },
          // 01.01.2027: belediye başkanı, bakan ve milletvekilinin bekleyen işleri tek listede (masa_isleri.js)
          { ad: 'Masandaki işler', alt: 'Oylamalar, başvurular, krizler ve görüşmeler tek listede', ik: 'gorev', git: cagir('masamAc'), gor: function () { return !!window.MSI && window.MSI.var(); }, one: true },
          // 22.12.2026: Görev Masası — bütün makamların görevleri ve kısayolları tek ekranda
          { ad: 'Görev Masam', alt: 'Makamının görevleri, programları ve kısayolları tek ekranda', ik: 'gorev', git: cagir('gorevMasasiAc'), gor: function () { return var_('gorevMasasiAc') && !!window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.rolVar(); }, one: true },
          { ad: 'Makamım', alt: 'Bakanlık, belediye, valilik ya da parti makamındaki işlerin', ik: 'kalkan', git: function () { var s2 = g('sekmeAc'); if (s2) s2('yonetim'); }, gor: function () { try { return !!(g('yonetimVarMi') && yonetimVarMi()) && typeof EKRAN === 'object' && EKRAN && !!EKRAN.yonetim; } catch (_) { return false; } }, one: true },
          { ad: 'Belediyem', alt: 'Şehir yönetimi, bütçe, binalar ve ihaleler', ik: 'bina', git: cagir('soMakamGit', 'bel'), gor: function () { return makamVar('bel') && var_('soMakamGit'); }, one: true },
          { ad: 'Bakanlık masam', alt: 'İcraat, etkinlik, bütçe ve karne', ik: 'canta', git: cagir('bakanlikMasamAc'), gor: function () { return makamVar('bakan') && var_('bakanlikMasamAc'); }, one: true }
        ]],
        ['Devletin kurumları', [
          { kurum: { etiket: 'YÜRÜTME', r: ['#5b7cf0', '#16205a'] }, ad: 'Cumhurbaşkanlığı ve Hükümet', alt: 'Cumhurbaşkanı, kabine, bakanlıklar ve hükümetin icraatı', ik: 'hukumet', git: devletSek('hukumet'), alt_kartlar: [
            { ad: 'Resmî Gazete', ik: 'gazete', git: devletSek('gazete') },
            { ad: 'Mevzuat', ik: 'dosya', git: devletSek('mevzuat') },
            { ad: 'Devlet bütçesi', ik: 'para', git: ekran('devletButcesiEkrani'), gor: function () { return var_('devletButcesiEkrani'); } },
            { ad: 'Kriz merkezi', ik: 'kriz', git: pa('kriz'), gor: function () { return var_('krizMerkeziEkrani'); } },
            { ad: 'Ulusa seslenişler', ik: 'ajans', git: pa('seslenis'), gor: function () { return var_('cbUlusaSeslenislerEkrani'); } },
            { ad: 'Bakanlık etkinlikleri', ik: 'takvim', git: ekran('bakanlikEtkinlikleriEkrani'), gor: function () { return var_('bakanlikEtkinlikleriEkrani'); } },
            { ad: 'Devlet tarihi', ik: 'takvim', git: devletSek('tarih') }
          ] },
          { kurum: { etiket: 'YARGI', r: ['#d29a45', '#45270f'] }, ad: 'Adliye ve Yargı', alt: 'Mahkemeler, davalar, savcılık, icra; avukatlar ve baro', ik: 'terazi', git: sekme('adliye'), gor: function () { return typeof EKRAN === 'object' && EKRAN && !!EKRAN.adliye; }, alt_kartlar: [
            { ad: 'Gözaltı ve Avukat', ik: 'gozalti', git: pa('gozalti'), gor: function () { return var_('gozaltiMerkeziEkrani'); } },
            { ad: 'UYAP Avukat Portalı', ik: 'dosya', git: cagir('uyapAc'), gor: function () { return var_('uyapAc'); } },
            { ad: 'Türkiye Barosu', ik: 'kalkan', git: cagir('baroAc'), gor: function () { return var_('baroAc'); } },
            { ad: 'Hukuk büroları', ik: 'canta', git: cagir('hukukSiralamaAc'), gor: function () { return var_('hukukSiralamaAc'); } }
          ] },
          { kurum: { etiket: 'İL İDARESİ', r: ['#2fb37a', '#0f3a2a'] }, ad: 'Valilik', alt: 'Vali sınavı, vali havuzu, atamalar ve il emirleri', ik: 'vali', git: pa('valilik'), gor: function () { return var_('valilikEkrani'); }, alt_kartlar: [
            { ad: 'Kardeş şehir', ik: 'el', git: function () { ONP.kardes(); }, gor: function () { return !!window.ONP; } },
            { ad: 'CİMER başvurusu', ik: 'zarf', git: ekran('cimerEkrani'), gor: function () { return var_('cimerEkrani'); } },
            { ad: 'Halk Hareketleri', ik: 'miting', git: ekran('sokakHareketleriEkrani'), gor: function () { return var_('sokakHareketleriEkrani'); } }
          ] }
        ]]
      ] },

      meclis: { baslik: 'Meclis', alt: 'Genel Kurul, oylamalar, kanunlar ve milletvekilleri.', bolumler: [
        ['Öne çıkan', [
          { ad: 'Genel Kurul Salonu', alt: 'Canlı oturum: söz, oylama ve 600 sandalye', ik: 'salon', git: cagir('tbmmSalonAc'), gor: function () { return var_('tbmmSalonAc'); }, one: true },
          { ad: 'Meclis', alt: 'Sandalyeler, başkanlık, gruplar, vekiller ve yasama', ik: 'meclis', git: sekme('meclis'), one: true }
        ]],
        ['Meclis bölümleri', [
          { ad: 'Sandalye dağılımı', alt: 'Partilerin sandalyeleri, anlık', ik: 'grafik', git: meclisSek('genel') },
          { ad: 'Meclis Başkanlığı', alt: 'TBMM Başkanı ve başkanlık seçimleri', ik: 'kalkan', git: meclisSek('baskanlik') },
          { ad: 'Siyasi parti grupları', alt: 'Grup başkanları ve grup kararları', ik: 'toplum', git: meclisSek('gruplar') },
          { ad: 'İl il milletvekilleri', alt: 'Hangi ilden kim seçildi', ik: 'harita', git: meclisSek('vekiller') },
          { ad: 'Yasama ve kanunlar', alt: 'Görüşülen ve oylanan teklifler', ik: 'dosya', git: meclisSek('yasama') }
        ]],
        ['Çalışmalar', [
          { ad: 'Bugün Meclis\'te', alt: '21:00 Genel Kurul, yoklama, oylamalar, bekleyen işler', ik: 'takvim', git: ekran('siyasetArenasiEkrani'), gor: function () { return var_('siyasetArenasiEkrani'); } },
          { ad: 'TBMM Çalışmaları', alt: 'Soru önergesi, araştırma, denetim yolları', ik: 'meclis', git: cagir('tbmmMerkezAc'), gor: function () { return var_('tbmmMerkezAc'); } },
          { ad: 'Kanun teklifi ver', alt: 'Milletvekili olarak teklif hazırla', ik: 'dosya', git: ekran('kanunTeklifEkrani'), gor: function () { return makamVar('mv') && var_('kanunTeklifEkrani'); } },
          { ad: 'Devam durumu', alt: 'Kaç birleşime gelmedin, mazeret bildir', ik: 'takvim', git: function () { ONP.devam(); }, gor: function () { return makamVar('mv') && !!window.ONP; } },
          { ad: 'Tutanak arşivi', alt: 'Genel Kurul tutanakları', ik: 'kitap', git: cagir('tbmmTutanakArsiviAc'), gor: function () { return var_('tbmmTutanakArsiviAc'); } },
          { ad: 'Halk buluşmaları', alt: 'Vekillerin seçmenle buluşmaları', ik: 'toplum', git: cagir('tbmmHalkBulusmalariAc'), gor: function () { return var_('tbmmHalkBulusmalariAc'); } }
        ]]
      ] },

      parti: { baslik: 'Parti', alt: 'Partiler, parti içi yönetim, teşkilat ve ittifaklar.', bolumler: [
        ['Öne çıkan', [
          { ad: p.parti ? (p.parti.ad || 'Partim') : 'Partim', alt: 'Genel, adaylar, üyeler ve parti kararları', ik: 'parti', git: function () { var f = g('partiDetay'), e = g('ekranAc'); if (!f || !e) return hata(); e(function () { return f(pid); }); }, gor: function () { return partili() && var_('partiDetay'); }, one: true },
          { ad: 'Partiler', alt: partili() ? 'Bütün partiler ve ittifaklar' : 'Bir partiye katıl ya da kendi partini kur', ik: 'toplum', git: sekme('parti'), one: true },
          { ad: genelBaskan() ? 'Genel Başkanlık Makamı' : 'Makamım', alt: 'Görev masan: adaylar, kadro ve özgeçmişler, yardımcılar, teşkilat, disiplin', ik: 'bina', git: cagir('gbmAc'), gor: function () { return partili() && var_('gbmAc') && var_('gbmVarMi') && window.gbmVarMi(); }, one: true },
          // 22.12.2026: parti içi anketler (baro ve dernek anketleri de aynı ekranda)
          { ad: 'Anketler', alt: 'Partinin sana sorduğu sorular: oyunu kullan, sonuçları gör', ik: 'oy', git: cagir('anketlerAc'), gor: function () { return var_('anketlerAc') && !!window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.acik(); }, rz: function () { var n = window.SO_GOREV_ANKET ? window.SO_GOREV_ANKET.bekleyen() : 0; return n > 0 ? n + ' oy bekliyor' : ''; }, one: true },
          { ad: 'Görev Masam', alt: 'Yardımcılık ve il başkanlığı görevlerin, kısayolların', ik: 'gorev', git: cagir('gorevMasasiAc'), gor: function () { return partili() && var_('gorevMasasiAc') && !!window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.rolVar(); } }
        ]],
        ['Parti içi', [
          { ad: 'Genel Merkez', alt: 'Partinin binası, inşaat fonu, bağışçılar', ik: 'bina', git: pa('genelMerkez'), gor: function () { return partili() && var_('genelMerkezAc'); } },
          { ad: 'İl Başkanlığı Masası', alt: 'İl örgütü: kurul, karar, miting, il kongresi', ik: 'il', git: pa('ilMasasi'), gor: function () { return partili() && var_('ilBaskanligiGiris'); } },
          // 23.12.2026: genel başkan il başkanlarını toplantıya çağırır (il_toplanti.js)
          { ad: 'İl Başkanları Toplantısı', alt: genelBaskan() ? 'İl başkanlarını toplantıya çağır' : 'Genel başkanın çağırdığı toplantılar', ik: 'takvim', git: cagir('ilToplantiAc'), gor: function () { return partili() && var_('ilToplantiAc') && (genelBaskan() || (!!window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.rolVar())); } },
          { ad: 'İl başkanlıkları', alt: '81 ildeki teşkilatın durumu', ik: 'harita', git: cagir('ilBaskanliklariAc'), gor: function () { return partili() && var_('ilBaskanliklariAc'); } },
          { ad: 'Grup toplantıları', alt: 'Partinin haftalık duyuruları', ik: 'ajans', git: function () { ekran('grupToplantiEkrani', pid)(); }, gor: function () { return partili() && var_('grupToplantiEkrani'); } },
          { ad: 'Disiplin kurulu', alt: 'Disiplin oylamaları ve kararlar', ik: 'terazi', git: function () { ekran('partiDisiplinEkrani', pid)(); }, gor: function () { return partili() && var_('partiDisiplinEkrani'); } },
          { ad: 'Aday belirleme', alt: 'Ön seçim ya da merkez yoklaması', ik: 'aday', git: cagir('adayBelirlemeAc'), gor: function () { return partili() && var_('adayBelirlemeAc'); } },
          { ad: 'Yetki dağıtımı', alt: 'Genel başkan yardımcılarının yetkileri', ik: 'kilit', git: ekran('gbyYetkiEkrani'), gor: function () { return partili() && genelBaskan() && var_('gbyYetkiEkrani'); } }
        ]],
        ['Siyasi ilişkiler', [
          { ad: 'Koalisyon pazarlıkları', alt: 'Gizli pazarlıklar ve protokoller', ik: 'el', git: pa('koalisyon'), gor: function () { return var_('koalisyonPazarlikEkrani'); } },
          { ad: 'Kurucular kurulu', alt: 'Parti kurma davetlerin', ik: 'zarf', git: pa('kurucu'), gor: function () { return var_('kurucuDavetModal'); } },
          { ad: 'Parti kur', alt: 'Kuruluş şartları ve adımlar', ik: 'parti', git: ekran('partiKurEkrani'), gor: function () { return !partili() && var_('partiKurEkrani'); } }
        ]]
      ] },

      secim: { baslik: 'Seçim', alt: 'Sandık, adaylar, sonuçlar ve Türkiye haritası.', bolumler: [
        ['Öne çıkan', [
          { ad: 'Sandık', alt: 'Oy kullan, seçim takvimi, başvurular, sayım ve sonuçlar', ik: 'secim', git: cagir('sandikAc'), gor: function () { return var_('sandikAc'); }, one: true },
          { ad: 'Haftalık siyasi anket', alt: 'Şu an seçim olsa? Oyunu ver, sonuçları gör', ik: 'grafik', git: ekran('anketEkrani'), gor: function () { return var_('anketEkrani'); }, one: true }
        ]],
        ['Adaylar', [
          { ad: 'Aday Vitrini', alt: 'İl il milletvekili adayları, lansmanlar', ik: 'aday', git: pa('adayVitrini'), gor: function () { return var_('adayVitriniAc'); } },
          { ad: 'Belediye adayları', alt: 'Hangi ilde hangi parti kimi gösterdi', ik: 'bina', git: pa('belAdayVitrini'), gor: function () { return var_('belAdayVitriniAc'); } },
          { ad: 'Seçim Ofisi', alt: 'Adayların ofislerini gez, soru sor; adaysan kendi ofisini aç', ik: 'bina', git: function () { OFS.ac(); }, gor: function () { return !!window.OFS && OFS.acik(); } },   // 31.12.2026: secim_ofisi.js
          { ad: 'Bağımsız aday ofisleri', alt: 'Bağış yap, gönüllü ol ya da kendi ofisini aç', ik: 'bina', git: function () { ONP.ofis(); }, gor: function () { return !!window.ONP && ONP.ofisAcik() && !(window.OFS && OFS.acik()); } },
          { ad: 'Ara seçim', alt: 'Boş milletvekillikleri için başvuru', ik: 'oy', git: cagir('araSecimAc'), gor: function () { return var_('araSecimAc'); } }
        ]],
        ['Analiz', [
          { ad: 'Siyaset Merkezi', alt: 'Haftalık takvim, "şu an seçim olsa" Meclis tablosu', ik: 'grafik', git: ekran('smEkrani'), gor: function () { return var_('smEkrani'); } },
          // 12.12.2026: Türkiye haritası artık sekmenin içinde (secim_harita.js); bu satır yalnız o bölüm yüklenemezse görünür
          { ad: 'Türkiye haritası', alt: '81 il: kim önde, nerede kim yönetiyor', ik: 'harita', git: sekme('harita'), gor: function () { return !var_('secimHaritasi') && !!(typeof EKRAN === 'object' && EKRAN && EKRAN.harita); } },
          { ad: 'Ay raporu', alt: 'Ülkenin aylık siyasi özeti', ik: 'dosya', git: ekran('raporEkrani'), gor: function () { return var_('raporEkrani'); } }
        ]]
      ] },

      // 10.12.2026 (Ercan): Medya ayrı tasarım — altı sektör (Kürsü, TV, Gazete, Kitap/Yayınevi, Sinema-Dizi, Müzik) eşit büyüklükte vitrinde;
      // her birinin içinde ne olduğu ve canlı sayıları (medya_vitrin RPC) görünür. Diğer bölümler altta.
      medya: { baslik: 'Medya ve Kültür', alt: 'Haber yap, yayın aç, kitap yaz, film çek, şarkı söyle: oyunun bütün medya ve kültür sektörleri.', tasarim: 'medya', vitrin: [
        { ad: 'Kürsü', etiket: 'SOSYAL AĞ', alt: 'Görüşünü yaz, takip et, gündemi sen belirle', ik: 'kursu', res: 'kursu', r: ['#e0539a', '#4a1236'], cip: ['Paylaş', 'Takip et', 'Etiketler', 'Gündem'], canli: function (v) { return v.kursu_24s ? ['Son 24 saatte ' + sayiTr(v.kursu_24s) + ' paylaşım', true] : ['İlk sözü sen söyle', false]; }, git: pa('kursu'), gor: function () { return var_('kursuEkrani'); } },
        { ad: 'TV Kanalları', etiket: 'TELEVİZYON', alt: 'Canlı yayın, siyasi düello, kendi kanalını kur', ik: 'tv', res: 'tv', r: ['#ef4b4b', '#4d1010'], cip: ['Canlı yayın', 'Düello', 'Kanal kur', 'Reklam'], canli: function (v) { return v.tv_canli ? ['Şu an ' + v.tv_canli + ' canlı yayın', true, 'canli'] : v.tv_kanal ? [sayiTr(v.tv_kanal) + ' kanal' + (v.tv_planli ? ' · ' + v.tv_planli + ' yayın yakında' : ''), true] : ['İlk kanalı sen kur', false]; }, git: pa('tv'), gor: function () { return var_('tvKanallariEkrani'); } },
        { ad: 'Gazeteler', etiket: 'BASIN', alt: 'Haber, köşe yazısı, röportaj; kendi gazeteni çıkar', ik: 'gazete', res: 'gazete', r: ['#d9a441', '#4a3410'], cip: ['Haber', 'Köşe yazısı', 'Abonelik', 'Türkiye Gündem'], canli: function (v) { return v.gazete ? [sayiTr(v.gazete) + ' gazete yayında', true] : ['İlk gazeteyi sen kur', false]; }, git: cagir('soYayinGit', 'basin'), gor: function () { return var_('soYayinGit'); } },
        { ad: 'Kitaplar ve Yayınevleri', etiket: 'YAYINCILIK', alt: 'Kitap yaz, yayınevi kur, çok satanlara gir', ik: 'kitap', res: 'kitap', r: ['#3fae7a', '#0f3a28'], cip: ['Kitap yaz', 'Yayınevi', 'Çok satanlar', 'İmza günü'], canli: function (v) { return v.kitap ? [sayiTr(v.kitap) + ' kitap rafta', true] : ['İlk kitabı sen yaz', false]; }, git: cagir('soYayinGit', 'kitap'), gor: function () { return var_('soYayinGit'); } },
        { ad: 'Sinema ve Dizi', etiket: 'YAPIM', alt: 'Film ve dizi çek, sinema aç, oyuncu ol, platform kur', ik: 'sinema', res: 'sinema', r: ['#6f7bff', '#1a1f5c'], cip: ['Yapım şirketi', 'Cast ajansı', 'Sinema salonu', 'Dijital platform', 'Oyuncu ol'], canli: function (v) { return v.sn_vizyon ? [v.sn_vizyon + ' film vizyonda' + (v.sn_yapim ? ' · ' + v.sn_yapim + ' yapımda' : ''), true] : v.sn_isletme ? [v.sn_isletme + ' şirket · ' + (v.sn_yapim || 0) + ' yapım sürüyor', true] : ['İlk stüdyoyu sen kur', false, 'yeni']; }, git: pa('sinema'), gor: function () { return var_('sinemaSektoruAc'); }, kapali: function () { if (var_('sinemaSektoruAcik')) sinemaSektoruAcik(); return var_('sinemaSektoruKapali') && sinemaSektoruKapali(); } },
        { ad: 'Müzik', etiket: 'MÜZİK', alt: 'Şarkı söyle, albüm çıkar, menajer ol, konser ver', ik: 'muzik', res: 'muzik', r: ['#b05cf0', '#34124d'], cip: ['Şarkıcı ol', 'Albüm', 'Menajerlik', 'Konser', 'Listeler'], canli: function (v) { return v.mz_eser ? [sayiTr(v.mz_eser) + ' şarkı yayında' + (v.mz_konser ? ' · ' + v.mz_konser + ' konser yakında' : ''), true] : v.mz_sarkici ? [v.mz_sarkici + ' şarkıcı sahnede', true] : ['İlk hiti sen yap', false, 'yeni']; }, git: pa('muzik'), gor: function () { return var_('muzikSektoruAc'); }, kapali: function () { if (var_('muzikSektoruAcik')) muzikSektoruAcik(); return var_('muzikSektoruKapali') && muzikSektoruKapali(); } }
      ], bolumler: [
        ['Yayın ve tartışma', [
          { ad: 'Ankara Koridorları', alt: 'Haftalık siyaset dizisi: izle, devamını oyla', ik: 'sinema', git: cagir('ankaraKoridorlariAc'), gor: function () { return !!window.DIZI && window.DIZI.varMi(); }, rz: function () { return window.DIZI ? window.DIZI.rozet() : ''; }, one: true },
          { ad: 'Türkiye Gündem', alt: 'Ücretsiz, otomatik ulusal gazete', ik: 'akis', git: cagir('soYayinGit', 'turkiye'), gor: function () { return var_('soYayinGit') && var_('otomatikGazeteEkrani'); } },
          { ad: 'Karikatür dergileri', alt: 'Dergi rafı, sayılar, mizah', ik: 'dergi', git: ekran('dergiRafEkrani'), gor: function () { return var_('dergiRafEkrani'); } },
          { ad: 'Röportajlar', alt: 'Gazeteci röportajları ve cevap hakkı', ik: 'kursu', git: ekran('sosEkran', 'roportaj'), gor: function () { return var_('sosEkran'); } },
          { ad: 'Siyasi düellolar', alt: 'Genel başkanların karşılıklı tartışmaları', ik: 'el', git: ekran('sosEkran', 'duello'), gor: function () { return var_('sosEkran'); } },
          { ad: 'Gündemdeki etiketler', alt: 'Kürsü\'de en çok konuşulan konular ve kişiler', ik: 'akis', git: pa('kursu', 'kesfet'), gor: function () { return var_('kursuEkrani'); } }
        ]],
        ['Reklam', [
          { ad: 'Reklam panoları', alt: 'Afiş stüdyosu, il ve ülke panoları', ik: 'pano', git: pa('pano'), gor: function () { return var_('reklamPanolariEkrani'); } },
          { ad: 'Reklam ve anket ajansları', alt: 'Kampanya, reklam ve kamuoyu araştırması', ik: 'ajans', git: ekran('ajansMerkezEkrani'), gor: function () { return var_('ajansMerkezEkrani'); } }
        ]]
      ] },

      toplum: { baslik: 'Toplum', alt: 'Sivil toplum, sendikalar, halk hareketleri, hayır ve kültür.', bolumler: [
        ['Sivil toplum', [
          { ad: 'Dernekler', alt: 'Dernek kur, üye ol, faaliyet ve bağış', ik: 'toplum', git: sekme('dernek'), gor: function () { return !!(typeof EKRAN === 'object' && EKRAN && EKRAN.dernek); }, one: true },
          { ad: 'Anketler', alt: 'Derneğinin, partinin ve baronun anketleri tek ekranda', ik: 'oy', git: cagir('anketlerAc'), gor: function () { return var_('anketlerAc') && !!window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.acik(); }, rz: function () { var n = window.SO_GOREV_ANKET ? window.SO_GOREV_ANKET.bekleyen() : 0; return n > 0 ? n + ' oy bekliyor' : ''; } },
          { ad: 'Halk Hareketleri', alt: 'Barışçıl gösteriler, ortak fon, uzlaşma', ik: 'miting', git: ekran('sokakHareketleriEkrani'), gor: function () { return var_('sokakHareketleriEkrani'); }, one: true },
          { ad: 'Yardım kampanyaları', alt: 'Derneklerin bağış ve yardım kampanyaları', ik: 'kalp', git: pa('sosyal'), gor: function () { return var_('stkSosyalVitrin'); } },
          { ad: 'İmza kampanyaları', alt: 'Kampanya başlat, imza topla, destek ver', ik: 'dosya', git: ekran('sosEkran', 'imza'), gor: function () { return var_('sosEkran'); } },
          { ad: 'İşçi sendikaları', alt: 'Zam, grev, miting, uzlaşma', ik: 'sendika', git: pa('isen'), gor: function () { return var_('isciSendikaEkrani'); } },
          { ad: 'Ticaret Odası', alt: 'Oda seçimi, aidat, işveren sendikaları', ik: 'bina', git: pa('oda'), gor: function () { return var_('ticaretOdasiEkrani'); } }
        ]],
        ['Hayır ve onur', [
          { ad: 'Hayır eserleri', alt: 'Çeşme, okul, cami, anıt: adın ilde kalıcı', ik: 'cesme', git: pa('hayir'), gor: function () { return var_('hayirEserleriAc'); } },
          { ad: 'Siyaset Müzesi', alt: 'Cumhurbaşkanları, ilkler, rekorlar', ik: 'muze', git: pa('muze'), gor: function () { return var_('siyasetMuzesiAc'); } },
          { ad: 'Destekçiler Onur Listesi', alt: 'Oyunu ayakta tutanlar', ik: 'yildiz', git: pa('onur'), gor: function () { return var_('destekciOnurAc'); } },
          { ad: 'Rekabet Panosu', alt: 'En zenginler ve haftanın liderleri', ik: 'kupa', git: pa('rekabet'), gor: function () { return var_('rekabetPanosuEkrani'); } }
        ]],
        ['Eğlence', [
          // 30.12.2026: Çiçekçi (cicekci.js); sunucuda kapalıyken yalnız yönetici görür
          { ad: 'Çiçekçi', alt: 'Bir oyuncuya çiçek ya da çelenk gönder, makam kapılarını gez', ik: 'cicek', git: function () { window.CCK.ac(); }, gor: function () { return !!window.CCK && window.CCK.acik(); }, rz: function () { var n = window.CCK ? window.CCK.is() : 0; return n ? n + ' çiçek geldi' : ''; }, one: true },
          /* 28.12: Oyun Salonu'nun tek girişi Sohbet › Kanallar'dır (Ercan). Salon sunucudan kapatılırsa eski Kıraathane burada görünür. */
          { ad: 'Kıraathane', alt: 'Oyuncularla tavla oyna, maç izle, ustalar tablosu', ik: 'tavla', git: function () { window.KHT.ac(); }, gor: function () { return !!window.KHT && window.KHT.varMi() && !(window.SALON && window.SALON.varMi()); } },
          { ad: 'Siyaset Yarışması', alt: 'Haftalık siyasi bilgi yarışması', ik: 'yarisma', git: cagir('siyasetYarismasiAc'), gor: function () { return var_('siyasetYarismasiAc'); } }
        ]]
      ] },

      ben: { baslik: 'Hesabım', alt: 'Profilin, paran, görevlerin ve yardım.', bolumler: [
        ['Öne çıkan', [
          { ad: 'Profilim', alt: 'Hesap ayarları: ad değiştir, taşın, çıkış yap', ik: 'ben', git: sekme('ben'), one: true },
          { ad: 'Hayat', alt: 'Maaş, kıdem, statü ve görevler', ik: 'para', git: sekme('hayat'), one: true, rz: function () { var c = profil().cuzdan || {}; return c.dolu || c.gunun_ilki ? 'Maaş hazır' : ''; } }
        ]],
        ['Para ve iş', [
          { ad: 'Cüzdan hareketleri', alt: 'Son gelen ve giden paralar', ik: 'para', git: ekran('cuzdanEkrani'), gor: function () { return var_('cuzdanEkrani'); } },
          { ad: 'Mobil Şube', alt: 'Hesap, kart, kredi, birikim, FAST', ik: 'banka', git: pa('mobilSube'), gor: function () { return var_('mobilSubeEkrani'); } },
          { ad: 'Görevler', alt: 'Günlük, haftalık ve kalıcı görevler', ik: 'gorev', git: pa('gorev'), gor: function () { return var_('gorevEkrani'); } },
          { ad: 'Ek işler', alt: 'Bir iş seç, çalış, ücretini al', ik: 'canta', git: pa('ekis'), gor: function () { return var_('ekIslerEkrani') && !(var_('soPaKarsilama') && var_('ekIsSeridi')); } },
          { ad: 'Giyin Kuşan', alt: 'Kıyafet ve makam odası mağazası', ik: 'magaza', git: function () { window.KRKE.ac('magaza'); }, gor: function () { return !!window.KRKE && window.KRKE.varMi(); } },
          { ad: 'Mağaza', alt: 'Siyaset Kartı, paketler ve destek', ik: 'magaza', git: pa('magaza'), gor: function () { return var_('magazaEkrani'); } }
        ]],
        ['Ben ve diğerleri', [
          // 27.12.2026 (Ercan): karakter, gardırop, makam odası ve albüm (karakter_ekran.js)
          // 31.12.2026 (Ercan): Karakterim ve Makam odam tek ekranda birleşti: Makamım, Profilim, Envanter, Çiçekler (üstteki kartla aynı ekran)
          { ad: 'Makamım ve profilim', alt: 'Karakterin, makam odan, envanterin, çiçeklerin', ik: 'bina', git: function () { window.KRKE.ac('hub'); }, gor: function () { return !!window.KRKE && window.KRKE.varMi(); } },
          { ad: 'Albümüm', alt: 'Makam ziyaretlerinden fotoğraflar', ik: 'kart', git: function () { window.KRKE.ac('albumum'); }, gor: function () { return !!window.KRKE && window.KRKE.varMi(); } },
          { ad: 'Bildirimler', alt: 'Davetler, oylamalar, süreli işler', ik: 'zil', git: pa('bildirim'), gor: function () { return var_('bildirimEkrani'); }, rz: function () { var d = Dx(); var n = d && d.okunmamis && +d.okunmamis.bildirim || 0; return n > 0 ? (n > 99 ? '99+' : String(n)) : ''; }, rzKirmizi: true },
          { ad: 'Kariyer kartım', alt: 'Makamların ve rozetlerin tek görselde', ik: 'kart', git: pa('kariyer'), gor: function () { return var_('kariyerKartiAc'); } },
          { ad: 'Oyuncu ara', alt: 'Kullanıcı adı, il ve partiye göre', ik: 'ara', git: pa('ara'), gor: function () { return var_('oyuncuAramaAc'); } }
        ]],
        ['Yardım', [
          { ad: 'Nasıl yapılır?', alt: 'Sorunu yaz, adım adım anlatsın', ik: 'soru', git: cagir('yardimMerkeziAc'), gor: function () { return var_('yardimMerkeziAc'); } },
          { ad: 'Yönetime yaz', alt: 'Soru, şikâyet, itiraz, hata ve öneri', ik: 'zarf', git: ekran('yonetimeYazEkrani'), gor: function () { return var_('yonetimeYazEkrani'); } },
          { ad: profil().yonetici ? 'Yönetici paneli' : 'Moderasyon Merkezi', alt: 'Oyun yönetimi', ik: 'ayar', git: pa('yonetici'), gor: function () { return yonetici() && var_('yoneticiEkrani'); } }
        ]]
      ] }
    };
  }

  /* ---------------------------------------------------------------- stil */
  function stil() {
    if (document.getElementById('amStil')) return;
    var s = document.createElement('style'); s.id = 'amStil';
    var N = 'html body nav.sekmeler.pa-nav.am-nav';
    s.textContent = [
      N + '{display:flex!important;align-items:stretch;grid-template-columns:none!important;overflow:visible!important;padding:0 0 var(--safeB)!important;gap:0!important;touch-action:auto!important}',
      N + ' .am-kay{flex:1 1 auto;min-width:0;display:flex;overflow-x:auto;overflow-y:hidden;scrollbar-width:none;-webkit-overflow-scrolling:touch;overscroll-behavior-x:contain;touch-action:pan-x;scroll-snap-type:x proximity;scroll-padding:0 24px;padding:11px 4px 5px;-webkit-mask-image:linear-gradient(90deg,var(--am-sol,#000) 0,#000 22px,#000 calc(100% - 22px),var(--am-sag,#000) 100%);mask-image:linear-gradient(90deg,var(--am-sol,#000) 0,#000 22px,#000 calc(100% - 22px),var(--am-sag,#000) 100%)}',
      N + ' .am-kay::-webkit-scrollbar{display:none}',
      N + '.am-sol-var .am-kay{--am-sol:transparent}' + N + '.am-sag-var .am-kay{--am-sag:transparent}',
      N + ' .am-kay.am-surukle{cursor:grabbing;scroll-snap-type:none}',
      N + ' button.am-t{all:unset;box-sizing:border-box;flex:1 0 64px;max-width:120px;display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:3px;min-height:52px;padding:3px 2px;border-radius:14px;cursor:pointer;scroll-snap-align:center;color:rgba(214,222,245,.62);font-size:11px!important;font-weight:650;letter-spacing:0!important;line-height:1.1;-webkit-tap-highlight-color:transparent;position:relative;user-select:none;-webkit-user-select:none}',
      N + ' button.am-t .am-i{position:relative;display:grid;place-items:center;width:42px;height:28px;border-radius:999px;transition:background .2s,color .2s,transform .18s}',
      N + ' button.am-t .am-i,' + N + ' button.am-t .am-i>span{overflow:visible!important}',
      N + ' button.am-t svg{width:21px!important;height:21px!important;padding:0!important;margin:0!important;background:none!important;box-shadow:none!important}',
      N + ' button.am-t .am-a{max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;padding:0 1px}',
      N + ' button.am-t.aktif{color:#fff}',
      N + ' button.am-t.aktif .am-i{background:linear-gradient(180deg,var(--am-r1),var(--am-r2));color:#fff;box-shadow:0 4px 14px -4px var(--am-r1)}',
      N + ' button.am-t:active .am-i{transform:scale(.9)}',
      N + ' button.am-t:focus-visible .am-i{outline:2px solid #a895ff;outline-offset:2px}',
      N + ' button.am-t .sayi{position:absolute!important;top:-8px!important;right:-8px!important;left:auto!important;min-width:20px;height:20px;padding:0 5px!important;font-size:11px!important;font-weight:800!important;line-height:16px!important;text-align:center;border-radius:999px!important;background:#ff3b4e!important;color:#fff!important;border:2px solid #0b1026!important;box-sizing:border-box;z-index:2;display:inline-block!important}',
      N + ' button.am-t .am-nokta{position:absolute;top:-1px;right:2px;width:9px;height:9px;border-radius:50%;background:#34c98a;border:2px solid #0b1026}',
      // 11.12.2026: Seçim sekmesinde canlı sayım / sonuç rozeti (secim_sonuc_vitrini.js amSecimRozet ile yazar)
      N + ' button.am-t .am-srz{position:absolute;top:-2px;left:50%;transform:translateX(-50%);padding:2px 6px 1px;border-radius:999px;font-size:9.5px;font-weight:900;letter-spacing:.5px;line-height:1.2;white-space:nowrap;color:#fff;background:#f0454b;border:2px solid #0b1026;animation:amSrz 1.3s ease-in-out infinite}',
      N + ' button.am-t .am-srz.sonuc{background:#1f9d6b;animation:none}',
      '@keyframes amSrz{0%,100%{box-shadow:0 0 0 0 rgba(240,69,75,.75)}60%{box-shadow:0 0 0 7px rgba(240,69,75,0)}}',
      '@media (prefers-reduced-motion:reduce){' + N + ' button.am-t .am-srz{animation:none}}',
      N + ' button.am-t.mesaj-var{color:#ff8a8f}',
      N + '>button.pa-orta.am-menu{all:unset;box-sizing:border-box;flex:0 0 64px;display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:3px;min-height:52px;margin:11px 4px 5px 0;padding:3px 2px;border-left:1px solid rgba(255,255,255,.1);cursor:pointer;color:rgba(214,222,245,.75);font-size:11px!important;font-weight:650;-webkit-tap-highlight-color:transparent}',
      N + '>button.pa-orta.am-menu .pa-ni{width:42px!important;height:28px!important;margin:0!important;border-radius:999px!important;display:grid;place-items:center;background:rgba(255,255,255,.08)!important;box-shadow:none!important;color:#fff}',
      N + '>button.pa-orta.am-menu .pa-ni svg{width:20px!important;height:20px!important}',
      N + '>button.pa-orta.am-menu:active .pa-ni{transform:scale(.9)}',
      N + '>button.pa-orta.am-menu .pa-nl{color:inherit!important;margin:0!important}',
      '@media (min-width:760px){' + N + ' .am-kay{justify-content:center}' + N + ' button.am-t{max-width:110px}#app>header.ust>.am-ust-menu{display:none!important}}',
      // 10.12.2026: mobilde alt çubuk Hesabım'da biter (Menü üst çubukta); kaydırırken sayfa kaymaz
      '@media (max-width:759px){' + N + '>button.pa-orta.am-menu{display:none!important}' + N + ' .am-kay{padding-right:6px}}',
      N + '{touch-action:pan-x!important;overscroll-behavior:contain}',
      N + ' .am-kay{scroll-snap-type:none!important;overscroll-behavior:contain}',
      'html,body{overscroll-behavior-x:none}#app{overflow-x:clip}',
      '@media (max-width:360px){#app>header.ust>.sh-ust-dm,#app>header.ust>button[onclick*="oyuncuAramaAc"]{display:none!important}#app>header.ust>h1{min-width:70px!important;font-size:17px!important}}',
      '#app>header.ust>.am-ust-menu{order:9;flex:none}#app>header.ust>.am-ust-menu svg{width:22px;height:22px}',
      '@media (max-width:350px){' + N + ' button.am-t{flex-basis:58px;font-size:10.5px!important}' + N + '>button.pa-orta.am-menu{flex-basis:56px}}',
      '@media (prefers-reduced-motion:reduce){' + N + ' button.am-t .am-i{transition:none}}',
      /* üst çubuk: başlık · Mağaza · ? · diğerleri */
      '#app>header.ust>*{order:5}#app>header.ust>.geri{order:0}#app>header.ust>h1{order:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}#app>header.ust>.am-magaza{order:2}#app>header.ust>.rh-soru{order:3}',
      '#app>header.ust>.am-magaza{all:unset;order:2;box-sizing:border-box;flex:none;display:inline-flex;align-items:center;gap:6px;height:36px;padding:0 12px 0 10px;border-radius:999px;cursor:pointer;font-size:14px;font-weight:800;color:#2a1d07;background:linear-gradient(180deg,#ffd978,#f0b43c);box-shadow:0 4px 14px -4px rgba(240,180,60,.7),inset 0 1px 0 rgba(255,255,255,.6);-webkit-tap-highlight-color:transparent}',
      '#app>header.ust>.am-magaza svg{width:18px;height:18px}#app>header.ust>.am-magaza:active{transform:scale(.95)}',
      '@media (max-width:430px){#app>header.ust>.am-magaza{width:36px;padding:0;justify-content:center}#app>header.ust>.am-magaza span{display:none}}',
      '.g-anket-kart{all:unset;box-sizing:border-box;display:flex!important;align-items:center;gap:12px;width:100%;cursor:pointer;padding:14px!important;border-radius:var(--r,18px);margin-bottom:12px;background:linear-gradient(120deg,rgba(229,138,58,.22),rgba(155,108,255,.14))!important;border:1px solid rgba(229,138,58,.42)}',
      '.g-anket-kart .g-anket-ik{flex:none;display:grid;place-items:center;width:44px;height:44px;border-radius:14px;color:#fff;background:linear-gradient(145deg,#e58a3a,#9b4a1a)}.g-anket-kart .g-anket-ik svg{width:24px;height:24px}',
      '.g-anket-kart .g-anket-o{flex:1;min-width:0}.g-anket-kart b{display:block;font-size:16px;color:#fff}.g-anket-kart small{display:block;font-size:13px;line-height:1.4;color:rgba(235,240,255,.78);margin-top:2px}',
      '.g-anket-kart .g-anket-ok{flex:none;font-size:13px;font-weight:800;color:#2a1d07;background:#ffd978;border-radius:999px;padding:7px 11px}',
      '@media (max-width:360px){.g-anket-kart .g-anket-ok{display:none}}',
      '.am-canli{margin:0 0 4px}.am-canli:empty{display:none}.am-canli .olay{margin-bottom:10px}.am-canli .sahne{margin:0 0 12px}',
      '.am-hesap-ust{margin:0 0 6px}.am-hesap-ust .pa-hero{margin-bottom:12px}',
      // Medya ve Kültür merkezi (10.12.2026): yayın stüdyosu görünümü, altı eşit sektör kartı
      '.am-m-medya .am-hero{background:radial-gradient(120% 90% at 85% 0%,rgba(255,59,78,.28),transparent 55%),radial-gradient(90% 80% at 0% 100%,rgba(111,123,255,.3),transparent 60%),linear-gradient(160deg,#2a1f5c,#120c2a)!important;border-color:rgba(255,255,255,.12)!important}',
      '.am-yayin{display:inline-block;margin-right:6px;padding:2px 7px;border-radius:999px;background:#ff3b4e;color:#fff;font-size:10px;letter-spacing:.06em;animation:amNabiz 2.2s ease-in-out infinite}',
      '@keyframes amNabiz{0%,100%{opacity:1}50%{opacity:.55}}',
      '.am-vt{display:grid;grid-template-columns:1fr 1fr;gap:10px}',
      '@media (max-width:359px){.am-vt{grid-template-columns:1fr}}@media (min-width:760px){.am-vt{grid-template-columns:repeat(3,1fr);gap:14px}}',
      '.am-vk{all:unset;box-sizing:border-box;text-align:left;position:relative;overflow:hidden;display:flex;flex-direction:column;gap:5px;min-height:212px;padding:12px 12px 10px;border-radius:20px;cursor:pointer;color:#fff;background:linear-gradient(165deg,var(--v1) -30%,var(--v2) 70%);border:1px solid rgba(255,255,255,.14);box-shadow:0 10px 26px -14px var(--v1);-webkit-tap-highlight-color:transparent;transition:transform .15s}',
      '.am-vk:active{transform:scale(.97)}.am-vk:focus-visible{outline:2px solid #fff;outline-offset:2px}.am-vk.gizli{display:none}',
      '.am-vk-res{position:absolute;right:-4px;top:38px;width:92px;height:69px;opacity:.95;pointer-events:none}',
      '.am-vk-et{display:inline-flex;align-items:center;gap:6px;font-size:10px;font-weight:800;letter-spacing:.09em;color:rgba(255,255,255,.82);position:relative}',
      '.am-vk-ik{display:grid;place-items:center;width:28px;height:28px;border-radius:9px;background:rgba(255,255,255,.18)}.am-vk-ik svg{width:17px;height:17px}',
      '.am-vk>b{margin-top:62px;font-size:17px;line-height:1.15;position:relative;text-shadow:0 1px 8px rgba(0,0,0,.3)}',
      '.am-vk-alt{font-size:12.5px;line-height:1.35;color:rgba(255,255,255,.82);position:relative}',
      '.am-vk-cip{display:flex;flex-wrap:wrap;gap:4px;margin-top:2px}.am-vk-cip i{font-style:normal;font-size:11px;font-weight:700;padding:3px 7px;border-radius:999px;background:rgba(0,0,0,.25);color:rgba(255,255,255,.9);border:1px solid rgba(255,255,255,.12)}',
      '.am-vk-canli{margin-top:auto;padding-top:8px;display:flex;align-items:center;gap:6px;font-size:12px;font-weight:700;border-top:1px solid rgba(255,255,255,.14)}',
      '.am-vk-canli .am-vk-t{flex:1;min-width:0;color:rgba(255,255,255,.9)}.am-vk-canli .am-vk-ok{flex:none;display:grid;place-items:center;width:26px;height:26px;font-size:17px;font-weight:900;line-height:1;border-radius:50%;background:rgba(255,255,255,.92);color:var(--v2)}',
      '.am-vk-canli .am-vk-n{flex:none;width:7px;height:7px;border-radius:50%;background:rgba(255,255,255,.5)}.am-vk-canli.am-dolu .am-vk-n{background:#41e0a0;box-shadow:0 0 0 3px rgba(65,224,160,.22)}',
      '.am-vk-canli.am-vk-canli-x .am-vk-n{background:#ff3b4e;box-shadow:0 0 0 3px rgba(255,59,78,.3);animation:amNabiz 1.4s infinite}.am-vk-canli.am-vk-yeni-x .am-vk-n{background:#ffd978;box-shadow:0 0 0 3px rgba(255,217,120,.25)}',
      '.am-vk.am-vk-yeni::after{content:"YENİ";position:absolute;top:12px;right:10px;font-size:10px;font-weight:900;letter-spacing:.08em;padding:3px 8px;border-radius:999px;background:#ffd978;color:#2a1d07}',
      '.am-vk.am-vk-yakinda::after{content:"YAKINDA";position:absolute;top:12px;right:10px;font-size:10px;font-weight:900;letter-spacing:.08em;padding:3px 8px;border-radius:999px;background:rgba(255,255,255,.92);color:#1a1630}.am-vk-canli.am-vk-yakinda-x .am-vk-n{background:#fff;box-shadow:0 0 0 3px rgba(255,255,255,.2)}',
      '.am-vk-canli .am-vk-t{line-height:1.3}',
      '@media (prefers-reduced-motion:reduce){.am-yayin,.am-vk-canli .am-vk-n{animation:none!important}}',
      // Hesabım › Statü kartı (10.12.2026)
      '.am-st{margin:0 0 12px;padding:14px;border-radius:18px;background:linear-gradient(160deg,#1d2650,#121833);border:1px solid rgba(255,255,255,.08)}',
      '.am-st-ust{display:flex;align-items:center;gap:12px}.am-st-rozet{flex:0 0 auto;width:52px;height:52px;border-radius:16px;display:grid;place-items:center;font-size:24px;background:linear-gradient(150deg,#f5c84c,#b8862b);color:#1b1404;box-shadow:0 6px 18px rgba(245,200,76,.25)}',
      '.am-st-ad{flex:1;min-width:0}.am-st-ad small{display:block;font-size:11px;letter-spacing:.08em;color:var(--mut,#9aa3c0);font-weight:700}.am-st-ad b{display:block;font-size:19px;line-height:1.2}',
      '.am-st-puan{text-align:right}.am-st-puan b{display:block;font-size:22px;line-height:1.1;color:#f5c84c}.am-st-puan small{font-size:11px;color:var(--mut,#9aa3c0)}',
      '.am-st-bar{height:8px;border-radius:99px;background:rgba(255,255,255,.08);margin:12px 0 6px;overflow:hidden}.am-st-bar i{display:block;height:100%;width:var(--y);border-radius:inherit;background:linear-gradient(90deg,#f5c84c,#ffdf7e)}',
      '.am-st-not{margin:0;font-size:13px;line-height:1.45;color:#c9d1e6}.am-st-not b{color:#fff}',
      '.am-st-mer{margin-top:12px;display:grid;gap:6px}',
      '.am-st-b{display:grid;grid-template-columns:28px 1fr auto;gap:2px 10px;align-items:start;padding:9px 10px;border-radius:12px;background:rgba(255,255,255,.035);border:1px solid transparent}',
      '.am-st-b.ben{background:rgba(245,200,76,.1);border-color:rgba(245,200,76,.45)}.am-st-b.gecti{opacity:.72}',
      '.am-st-b>span{grid-row:span 2;font-size:17px;text-align:center;line-height:1.3}.am-st-b>b{font-size:14px}.am-st-b>em{font-style:normal;font-size:12px;color:var(--mut,#9aa3c0);white-space:nowrap}',
      '.am-st-b>p{grid-column:2/4;margin:0;font-size:12.5px;line-height:1.4;color:#c9d1e6}.am-st-b.ben>em{color:#f5c84c;font-weight:800}',
      '.am-st-alt{display:flex;gap:8px;margin-top:10px;flex-wrap:wrap}.am-st-alt button{flex:1;min-height:40px;border-radius:12px;background:rgba(255,255,255,.08);color:#fff;font-weight:700;font-size:13px;padding:8px 10px}',
      /* merkez sayfaları */
      '.am-m{--am-r1:#7b61ff;--am-r2:#2a2156}',
      '.am-hero{position:relative;overflow:hidden;border-radius:22px;padding:18px 16px 16px;margin:0 0 14px;background:radial-gradient(120% 140% at 100% 0%,var(--am-r1) 0%,transparent 55%),linear-gradient(150deg,var(--am-r2),#0c1230);border:1px solid rgba(255,255,255,.1);box-shadow:0 16px 36px -18px var(--am-r1)}',
      '.am-hero .am-hi{position:absolute;right:-14px;top:-12px;width:120px;height:120px;color:#fff;opacity:.12}',
      '.am-hero small{display:block;font-size:11px;letter-spacing:2.4px;font-weight:800;color:rgba(255,255,255,.72)}',
      '.am-hero h2{margin:4px 0 4px;font-size:26px;line-height:1.15;color:#fff}',
      '.am-hero p{margin:0;font-size:14px;line-height:1.5;color:rgba(235,240,255,.82);max-width:520px}',
      '.am-ara{display:flex;align-items:center;gap:8px;margin-top:14px;padding:0 12px;min-height:46px;border-radius:14px;background:rgba(0,0,0,.28);border:1px solid rgba(255,255,255,.14)}',
      '.am-ara svg{flex:none;width:18px;height:18px;color:rgba(255,255,255,.7)}',
      '.am-ara input{flex:1;min-width:0;background:none!important;border:0!important;outline:none;color:#fff;font-size:16px!important;padding:0!important;min-height:44px;box-shadow:none!important}',
      '.am-ara input::placeholder{color:rgba(255,255,255,.55)}',
      '.am-bolum{margin:16px 0 0}.am-bolum h3{margin:0 2px 8px;font-size:12px;letter-spacing:1.8px;font-weight:800;color:var(--faint,#8d98b8);text-transform:uppercase}',
      '.am-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}',
      '@media (min-width:640px){.am-izgara{grid-template-columns:repeat(3,minmax(0,1fr))}}',
      '.am-k{all:unset;box-sizing:border-box;position:relative;display:flex;flex-direction:column;gap:7px;min-height:104px;padding:12px 12px 11px;border-radius:16px;cursor:pointer;background:linear-gradient(160deg,rgba(255,255,255,.065),rgba(255,255,255,.025));border:1px solid rgba(255,255,255,.09);-webkit-tap-highlight-color:transparent;transition:transform .15s,border-color .2s}',
      '.am-k:active{transform:scale(.97)}.am-k:focus-visible{outline:2px solid #a895ff;outline-offset:2px}',
      '.am-k .am-ki{display:grid;place-items:center;width:38px;height:38px;border-radius:12px;color:#fff;background:linear-gradient(145deg,var(--am-r1),var(--am-r2))}',
      '.am-k .am-ki svg{width:21px;height:21px}',
      '.am-k b{display:block;font-size:15px;line-height:1.25;color:#eef2ff!important;opacity:1!important;overflow-wrap:anywhere}',
      '.am-k small{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden;font-size:12.5px;line-height:1.4;color:rgba(206,215,240,.72)!important}',
      '.am-k.one{grid-column:1/-1;flex-direction:row;align-items:center;gap:12px;min-height:72px;background:linear-gradient(120deg,rgba(255,255,255,.1),rgba(255,255,255,.03));border-color:rgba(255,255,255,.16);background:linear-gradient(120deg,color-mix(in srgb,var(--am-r1) 22%,transparent),rgba(255,255,255,.03));border-color:color-mix(in srgb,var(--am-r1) 38%,transparent)}',
      '.am-k.one .am-ki{width:46px;height:46px;flex:none;border-radius:14px}.am-k.one .am-ki svg{width:24px;height:24px}',
      '.am-k.one>span.am-ko{flex:1;min-width:0}.am-k.one b{font-size:16.5px}',
      '.am-k.one:after{content:"›";flex:none;font-size:24px;color:rgba(255,255,255,.55);line-height:1}',
      '.am-k .am-rz{position:absolute;top:10px;right:10px;font-size:11px;font-weight:800;padding:2px 8px;border-radius:9px;background:#34c98a;color:#05261a}',
      '.am-k.one .am-rz{position:static;flex:none}',
      '.am-k .am-rz.kirmizi{background:#ff4d5e;color:#fff}',
      '.am-k.gizli,.am-bolum.gizli{display:none}',
      '.am-kurum{grid-column:1/-1;border-radius:20px;padding:4px;background:radial-gradient(120% 160% at 100% 0%,var(--k1) 0%,transparent 60%),linear-gradient(150deg,var(--k2),#0b1026);border:1px solid rgba(255,255,255,.14);box-shadow:0 16px 34px -20px var(--k1)}',
      '.am-kurum.gizli{display:none}',
      '.am-kb{all:unset;box-sizing:border-box;display:flex;align-items:center;gap:14px;width:100%;padding:14px 12px 12px;cursor:pointer;border-radius:16px;-webkit-tap-highlight-color:transparent}',
      '.am-kb:active{transform:scale(.98)}.am-kb:focus-visible,.am-cip:focus-visible{outline:2px solid #fff;outline-offset:2px}',
      '.am-kbi{flex:none;display:grid;place-items:center;width:54px;height:54px;border-radius:16px;color:#fff;background:linear-gradient(145deg,var(--k1),rgba(0,0,0,.35));box-shadow:inset 0 1px 0 rgba(255,255,255,.3)}.am-kbi svg{width:28px;height:28px}',
      '.am-kbo{flex:1;min-width:0}.am-kbo small{display:block;font-size:11px;letter-spacing:2.2px;font-weight:800;color:rgba(255,255,255,.75)}.am-kbo b{display:block;font-size:19px;line-height:1.2;color:#fff;margin:2px 0 3px;overflow-wrap:break-word;hyphens:auto}.am-kbo span{display:block;font-size:13px;line-height:1.4;color:rgba(235,240,255,.82)}',
      '.am-kbok{flex:none;font-size:26px;line-height:1;color:rgba(255,255,255,.7)}',
      '.am-cipler{display:flex;flex-wrap:wrap;gap:7px;padding:2px 10px 12px}',
      '.am-cip{all:unset;box-sizing:border-box;display:inline-flex;align-items:center;gap:6px;min-height:42px;height:42px;padding:0 12px;border-radius:999px;cursor:pointer;font-size:13.5px;font-weight:700;color:#fff;background:rgba(0,0,0,.26);border:1px solid rgba(255,255,255,.18);-webkit-tap-highlight-color:transparent}',
      '.am-cip svg{flex:none;width:16px;height:16px;opacity:.9}.am-cip:active{transform:scale(.96)}',
      '@media (max-width:360px){.am-kb{gap:11px;padding:12px 8px 10px}.am-kbi{width:46px;height:46px;border-radius:14px}.am-kbi svg{width:24px;height:24px}.am-kbo b{font-size:17px}.am-cip{font-size:13px;padding:0 10px}}',
      '.am-yok{display:none;text-align:center;padding:18px 10px;font-size:14px;color:var(--faint,#9aa5c4)}.am-yok.acik{display:block}',
      '.am-yok button{margin-top:10px;min-height:44px}',
      '.am-dip{text-align:center;font-size:12.5px;color:var(--faint,#8d98b8);margin:18px 0 4px;line-height:1.6}',
      '.am-dip button{all:unset;cursor:pointer;color:#b9a8ff;font-weight:700;padding:6px 4px}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- alt çubuk */
  var KAYDIRMA = 0;
  function rozetSayi(n) { var f = g('sayiRozet'); return f ? f(n) : (n > 0 ? '<span class="sayi">' + (n > 99 ? '99+' : n) + '</span>' : ''); }
  function sohbetSayi() { var f = g('sohbetOkunmamisSayi'), d = Dx(); try { return f ? f(d && d.okunmamis || {}) : 0; } catch (_) { return 0; } }
  function navKur(nav) {
    // 29.12.2026: yeni ana ekran (meydan.js) açıkken alt çubuğu o kurar; "Eski menü" seçilirse aşağıdaki kaydırmalı çubuk
    if (window.SO_MEYDAN && SO_MEYDAN.acik()) { stil(); magazaDugmesi(); return SO_MEYDAN.navKur(nav); }
    stil();
    var ak = aktif(), p = profil(), cz = p.cuzdan || {}, dm = sohbetSayi();
    var h = '<div class="am-kay" role="tablist" aria-label="Bölümler">' + SEKMELER.map(function (s) {
      var acik = ak === s.k, ek = '', id = '', aria = s.ad;
      if (s.k === 'sohbet') { id = ' id="sohbetSekme"'; ek = '<span id="dmSayi">' + rozetSayi(dm) + '</span>'; aria = 'Sohbet, ' + dm + ' okunmamış mesaj'; }
      if (s.k === 'ben' && (cz.dolu || cz.gunun_ilki)) ek = '<span class="am-nokta" title="Maaşın hazır"></span>';
      var bi = (Dx() || {})._bekleyenIs || {};
      if (bi[s.k] > 0) { ek = rozetSayi(bi[s.k]); aria += ', ' + bi[s.k] + ' bekleyen iş'; }
      var srz = s.k === 'secim' ? (Dx() || {})._secimRozet : null;
      if (srz) { ek += '<span class="am-srz' + (srz === 'sonuc' ? ' sonuc' : '') + '">' + (srz === 'sonuc' ? 'SONUÇ' : 'CANLI') + '</span>'; aria += srz === 'sonuc' ? ', seçim sonuçları açıklandı' : ', seçim sonuçları canlı açıklanıyor'; }
      return '<button type="button" role="tab"' + id + ' class="am-t' + (acik ? ' aktif' : '') + (s.k === 'sohbet' && dm > 0 ? ' mesaj-var' : '') + '" data-am-sekme="' + s.k + '" aria-selected="' + acik + '" aria-label="' + esc(aria) + '" style="--am-r1:' + s.r[0] + ';--am-r2:' + s.r[1] + '"><span class="am-i">' + svg(s.ik) + ek + '</span><span class="am-a">' + s.ad + '</span></button>';
    }).join('') + '</div>' +
      '<button type="button" class="pa-orta am-menu" aria-label="Tüm bölümler ve arama" aria-haspopup="dialog" onclick="soPaMenu()"><span class="pa-ni">' + svg('menu') + '</span><span class="pa-nl">Menü</span></button>';
    nav.innerHTML = h;
    nav.classList.add('pa-nav', 'am-nav');
    magazaDugmesi();
    nav.setAttribute('aria-label', 'Ana menü');
    var kay = nav.querySelector('.am-kay');
    kay.scrollLeft = KAYDIRMA;
    golgeler(nav, kay);
    var a = kay.querySelector('.am-t.aktif');
    if (a) {
      var sol = a.offsetLeft, sag = sol + a.offsetWidth;
      if (sol < kay.scrollLeft + 8 || sag > kay.scrollLeft + kay.clientWidth - 8) { kay.scrollLeft = Math.max(0, sol - (kay.clientWidth - a.offsetWidth) / 2); KAYDIRMA = kay.scrollLeft; golgeler(nav, kay); }
    }
    kay.addEventListener('scroll', function () { KAYDIRMA = kay.scrollLeft; golgeler(nav, kay); }, { passive: true });
    surukle(kay);
    kay.addEventListener('click', function (ev) {
      if (kay._surukledi) { ev.preventDefault(); ev.stopPropagation(); kay._surukledi = false; return; }
      var b = ev.target.closest && ev.target.closest('[data-am-sekme]'); if (!b) return;
      sekmeyeGit(b.getAttribute('data-am-sekme'));
    }, true);
    return true;
  }
  // Üst çubukta, ? düğmesinin solunda görünür Mağaza (yalnız ana ekranlarda; alt ekranlarda başlık sıkışmasın)
  function magazaDugmesi() {
    var hd = document.querySelector('#app > header.ust'); if (!hd || hd.querySelector('.geri')) return;
    if (g('magazaEkrani') && !hd.querySelector('.am-magaza')) {
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'am-magaza'; b.setAttribute('aria-label', 'Mağaza');
    b.innerHTML = svg('magaza') + '<span>Mağaza</span>';
    b.onclick = function (ev) { ev.stopPropagation(); var f = g('soPa'); if (f) f('magaza'); else { var e = g('ekranAc'); if (e) e(g('magazaEkrani')); } };
    var h1 = hd.querySelector('h1'); if (h1) h1.insertAdjacentElement('afterend', b); else hd.appendChild(b);
    }
    // 10.12.2026 (Ercan): mobilde alt çubuk Hesabım'da biter; "Tüm bölümler ve arama" üst çubuğun en sağında
    if (!hd.querySelector('.am-ust-menu')) {
      var mb = document.createElement('button');
      mb.type = 'button'; mb.className = 'ikon am-ust-menu'; mb.setAttribute('aria-label', 'Menü: tüm bölümler ve arama'); mb.setAttribute('aria-haspopup', 'dialog');
      mb.innerHTML = svg('menu');
      mb.onclick = function (ev) { ev.stopPropagation(); var f = g('soPaMenu'); if (f) f(); };
      hd.appendChild(mb);
    }
  }
  function golgeler(nav, kay) {
    var max = kay.scrollWidth - kay.clientWidth;
    nav.classList.toggle('am-sol-var', kay.scrollLeft > 4);
    nav.classList.toggle('am-sag-var', kay.scrollLeft < max - 4);
  }
  // Fare ile sürükleme ve dikey tekerlek → yatay kaydırma (dokunmatik ekranda tarayıcının kendi kaydırması çalışır)
  function surukle(kay) {
    var bas = null;
    kay.addEventListener('pointerdown', function (e) { if (e.pointerType !== 'mouse' || e.button !== 0) return; bas = { x: e.clientX, s: kay.scrollLeft, id: e.pointerId }; kay._surukledi = false; });
    kay.addEventListener('pointermove', function (e) {
      if (!bas || e.pointerId !== bas.id) return;
      var dx = e.clientX - bas.x;
      if (!kay._surukledi && Math.abs(dx) > 6) { kay._surukledi = true; kay.classList.add('am-surukle'); try { kay.setPointerCapture(e.pointerId); } catch (_) {} }
      if (kay._surukledi) kay.scrollLeft = bas.s - dx;
    });
    var bit = function () { if (!bas) return; bas = null; kay.classList.remove('am-surukle'); setTimeout(function () { kay._surukledi = false; }, 0); };
    kay.addEventListener('pointerup', bit); kay.addEventListener('pointercancel', bit); kay.addEventListener('lostpointercapture', bit);
    kay.addEventListener('wheel', function (e) { if (Math.abs(e.deltaY) > Math.abs(e.deltaX) && kay.scrollWidth > kay.clientWidth) { kay.scrollLeft += e.deltaY; e.preventDefault(); } }, { passive: false });
  }
  function sekmeyeGit(k) {
    var s = sekmeBul(k); if (!s) return;
    try { var mk = g('soPaMenuKapat'); if (mk && document.getElementById('paMenu') && !document.getElementById('paMenu').hidden) mk(); } catch (_) {}
    var sa = g('sekmeAc'); if (!sa) return;
    // Dokununca hemen seçili görünsün (ekran verisini beklerken de)
    try { document.querySelectorAll('nav.am-nav .am-t').forEach(function (b) { var on = b.getAttribute('data-am-sekme') === k; b.classList.toggle('aktif', on); b.setAttribute('aria-selected', on); }); } catch (_) {}
    sa(s.ac);
  }

  /* ---------------------------------------------------------------- merkez sayfası */
  var SON_M = null;
  function merkez(k) {
    stil();
    var s = sekmeBul(k), m = M()[k]; if (!s || !m) return;
    SON_M = { k: k, kartlar: [] };
    var h = '<div class="am-m' + (m.tasarim ? ' am-m-' + m.tasarim : '') + '" data-am-merkez="' + k + '" style="--am-r1:' + s.r[0] + ';--am-r2:' + s.r[1] + '">' +
      // 11.12.2026 (Ercan): sayım sürerken ve sonuçtan sonra 24 saat, Seçim sekmesinin EN ÜSTÜNDE kocaman giriş düğmesi
      (k === 'secim' && var_('secimSonucDev') ? '<div id="amSonucUst"></div>' : '') +
      // 12.12.2026 (Ercan): Seçim sekmesinde başlık/arama kutusu yok; sayfa doğrudan sonuç kutusu ya da haritayla başlar
      (k === 'secim' && var_('secimHaritasi') ? '' : '<section class="am-hero"><span class="am-hi">' + svg(s.ik) + '</span><small>' + (k === 'ben' ? 'KİŞİSEL' : k === 'medya' ? '<span class="am-yayin">● YAYINDA</span> MEDYA VE KÜLTÜR MERKEZİ' : 'KONU MERKEZİ') + '</small><h2>' + esc(m.baslik) + '</h2><p>' + esc(m.alt) + '</p>' +
      '<label class="am-ara">' + svg('ara') + '<input type="search" id="amAra" enterkeyhint="search" autocomplete="off" spellcheck="false" placeholder="Bu bölümde ara…" aria-label="' + esc(m.baslik) + ' bölümünde ara"></label></section>') +
      // 10.12.2026 (Ercan): Seçim sonuçları, arama kutusunun hemen altında 24 saat (secim_sonuc_vitrini.js)
      // 12.12.2026 (Ercan): üstteki büyük kutu varken alttaki sonuç kartları gösterilmez (aynı sonuçlar iki kez olmasın)
      (k === 'secim' && var_('secimSonucVitrini') && !var_('secimSonucDev') ? '<div id="amSonuc"></div>' : '') +
      // 31.12.2026: Seçim Ofisi kapısı (secim_ofisi.js). Sunucuda kapalıyken ve gösterecek bir şey yokken görünmez.
      (k === 'secim' && window.OFS ? OFS.kart() : '') +
      // 12.12.2026 (Ercan): Türkiye haritası Seçim sekmesinin içinde, sonuçların altında (secim_harita.js)
      (k === 'secim' && var_('secimHaritasi') ? '<div id="amHarita"></div>' : '') +
      (k === 'secim' && var_('secimGecmisi') ? '<div id="amGecmis"></div>' : '') +
      (k === 'secim' && var_('secimHaritasi') ? '<h3 style="margin:4px 2px 10px;font-family:var(--disp);font-size:22px;font-weight:800;color:var(--txt)">Seçim takvimi</h3>' : '') +
      // 29.12.2026: Meclis Salonu'nun kapısı (meclis_salonu.js). Oyuncu Meydan'dan önce bu sayfaya gelir; oylama kartlarının hemen üstünde durur.
      (k === 'meclis' && window.SO_MECLIS_SALONU ? SO_MECLIS_SALONU.kapi() : '') +
      // 30.12.2026: Meclis merdiveni, vekillerin grup ve tek fotoğrafı (hatira.js). Sunucuda kapalıyken görünmez.
      (k === 'meclis' && window.ANI ? ANI.meclisKapi() : '') +
      '<div class="am-canli" id="amCanli"></div>' + (k === 'ben' ? hesabimUst() : '');
    if (m.vitrin) {
      var vk = m.vitrin.filter(function (x) { try { return !x.gor || x.gor(); } catch (_) { return false; } });
      if (vk.length) h += '<section class="am-bolum am-vt-bolum"><h3>Sektörler</h3><div class="am-vt">' + vk.map(function (x) {
        var i = SON_M.kartlar.push(x) - 1;
        return '<button type="button" class="am-vk" data-am-kart="' + i + '" data-am-ara="' + esc(normal(x.ad + ' ' + x.alt + ' ' + x.etiket + ' ' + x.cip.join(' '))) + '" style="--v1:' + x.r[0] + ';--v2:' + x.r[1] + '">' +
          '<svg class="am-vk-res" viewBox="0 0 120 90" aria-hidden="true" style="color:' + x.r[1] + '">' + (RESIM[x.res] || '') + '</svg>' +
          '<span class="am-vk-et"><span class="am-vk-ik">' + svg(x.ik) + '</span>' + esc(x.etiket) + '</span>' +
          '<b>' + esc(x.ad) + '</b><span class="am-vk-alt">' + esc(x.alt) + '</span>' +
          '<span class="am-vk-cip">' + x.cip.map(function (c) { return '<i>' + esc(c) + '</i>'; }).join('') + '</span>' +
          '<span class="am-vk-canli" data-am-vk="' + i + '"><span class="am-vk-n"></span><span class="am-vk-t">Yükleniyor…</span><span class="am-vk-ok" aria-hidden="true">›</span></span></button>';
      }).join('') + '</div></section>';
    }
    m.bolumler.forEach(function (bl) {
      var kartlar = bl[1].filter(function (x) { try { return !x.gor || x.gor(); } catch (_) { return false; } });
      if (!kartlar.length) return;
      h += '<section class="am-bolum"><h3>' + esc(bl[0]) + '</h3><div class="am-izgara">' + kartlar.map(function (x) {
        if (x.kurum) {
          // Kurum kartı: tam genişlik, kendi renginde; altında o kurumun bölümleri çip olarak
          var i0 = SON_M.kartlar.push(x) - 1, altlar = (x.alt_kartlar || []).filter(function (y) { try { return !y.gor || y.gor(); } catch (_) { return false; } });
          var ara = x.ad + ' ' + x.alt + ' ' + x.kurum.etiket + ' ' + altlar.map(function (y) { return y.ad; }).join(' ');
          return '<div class="am-kurum" data-am-ara="' + esc(normal(ara + ' ' + bl[0])) + '" style="--k1:' + x.kurum.r[0] + ';--k2:' + x.kurum.r[1] + '">' +
            '<button type="button" class="am-kb" data-am-kart="' + i0 + '"><span class="am-kbi">' + svg(x.ik) + '</span><span class="am-kbo"><small>' + esc(x.kurum.etiket) + '</small><b>' + esc(x.ad) + '</b><span>' + esc(x.alt) + '</span></span><span class="am-kbok">›</span></button>' +
            (altlar.length ? '<div class="am-cipler">' + altlar.map(function (y) { var j0 = SON_M.kartlar.push(y) - 1; return '<button type="button" class="am-cip" data-am-kart="' + j0 + '">' + svg(y.ik) + '<span>' + esc(y.ad) + '</span></button>'; }).join('') + '</div>' : '') + '</div>';
        }
        var i = SON_M.kartlar.push(x) - 1, rz = '';
        try { rz = x.rz ? x.rz() : ''; } catch (_) {}
        var ic = '<span class="am-ki">' + svg(x.ik) + '</span>';
        var yazi = '<b>' + esc(x.ad) + '</b><small>' + esc(x.alt) + '</small>';
        return '<button type="button" class="am-k' + (x.one ? ' one' : '') + '" data-am-kart="' + i + '" data-am-ara="' + esc(normal(x.ad + ' ' + x.alt + ' ' + bl[0])) + '">' + ic + (x.one ? '<span class="am-ko">' + yazi + '</span>' : yazi) + (rz ? '<span class="am-rz' + (x.rzKirmizi ? ' kirmizi' : '') + '">' + esc(rz) + '</span>' : '') + '</button>';
      }).join('') + '</div></section>';
    });
    h += '<div class="am-yok" id="amYok">Bu bölümde bulunamadı.<br><button type="button" class="btn ikinci" id="amTumAra">Bütün oyunda ara</button></div>';
    h += '<div class="am-dip">Aradığın burada yoksa <button type="button" onclick="soPaMenu()">Menü\'de ara ›</button></div></div>';
    var isk = g('iskelet'); if (!isk) return;
    // Başlık görünüşte sekme adı; sonundaki görünmez birleştirici (U+2060) sayesinde başlığa göre içerik ekleyen
    // eski modüllerin ("Devlet", "Meclis"… ekranları) eşleşmesine girmez, merkez sayfası bozulmaz.
    isk(s.ad + '\u2060', h);
    var kok = document.querySelector('[data-am-merkez="' + k + '"]'); if (!kok) return;
    kok.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('[data-am-kart]'); if (!b) return;
      var x = SON_M && SON_M.kartlar[+b.getAttribute('data-am-kart')];
      if (x) { try { x.git(); } catch (e) { hata(); } }
    });
    var ara = document.getElementById('amAra');
    if (ara) ara.addEventListener('input', function () {
      var q = normal(ara.value.trim()), bulundu = 0;
      kok.querySelectorAll('.am-bolum').forEach(function (bl) {
        var gor = 0;
        bl.querySelectorAll('.am-k, .am-kurum, .am-vk').forEach(function (kt) { var var1 = !q || kt.getAttribute('data-am-ara').indexOf(q) >= 0; kt.classList.toggle('gizli', !var1); if (var1) gor++; });
        bl.classList.toggle('gizli', !gor); bulundu += gor;
      });
      var yok = document.getElementById('amYok'); if (yok) yok.classList.toggle('acik', !bulundu);
    });
    canliDoldur(k);
    if (k === 'secim') try { var sv = g('secimSonucVitrini'), sy = document.getElementById('amSonuc'); if (sv && sy) sv(sy); } catch (_) {}
    if (k === 'secim') try { var sd = g('secimSonucDev'), su = document.getElementById('amSonucUst'); if (sd && su) sd(su); } catch (_) {}
    if (k === 'secim') try { var sh = g('secimHaritasi'), hy = document.getElementById('amHarita'); if (sh && hy) sh(hy); } catch (_) {}
    if (k === 'secim') try { var sg = g('secimGecmisi'), gy = document.getElementById('amGecmis'); if (sg && gy) sg(gy); } catch (_) {}
    if (k === 'ben') statuDoldur();
    if (m.vitrin) vitrinDoldur(m);
    var tum = document.getElementById('amTumAra');
    if (tum) tum.onclick = function () {
      var q = ara ? ara.value : '', mf = g('soPaMenu'); if (!mf) return; mf();
      setTimeout(function () { var k2 = document.getElementById('paAraKutu'); if (k2) { k2.value = q; try { k2.dispatchEvent(new Event('input', { bubbles: true })); } catch (_) {} var af = g('soPaAra'); if (af) af(q); } }, 260);
    };
  }

  // 10.12.2026 (Ercan): Gündem'deki selamlama kartı, Ek İşler ve "Oyunu öğren" kartı Hesabım'ın başında
  function hesabimUst() {
    var h = '';
    try { var f = g('soPaKarsilama'); if (f) h += f(); } catch (_) {}
    // 26.12.2026 (Ercan): oyunun resmî X, TikTok ve Instagram hesapları (resmi_hesaplar.js)
    var rh = ''; try { var rf = g('resmiHesapKarti'); if (rf) rh = rf(); } catch (_) {}
    var kk = ''; try { var kf = g('krkHesapKarti'); if (kf) kk = kf(); } catch (_) {}   // 27.12.2026: karakter kartı
    return '<div class="am-hesap-ust">' + h + kk + '<div id="amStatuYer"></div><div id="amOgYer"></div>' + rh + '</div>';
  }
  // 10.12.2026 (Ercan): Statü puanı (kıdem) Hesabım'da görünür; her statünün açtığı haklar tek bakışta.
  // Veriler sunucudaki fiyat_tarifesi'nden gelir (eşikler, maaş çarpanı, şirket hakkı, açılan işlemler); burada sabit yok.
  var ST_SIMGE = ['○', '●', '★', '✦', '🏅', '👑'];
  var ST_EK = { 0: 'Oy vermek, mitinglere ve etkinliklere katılmak, partiye üye olmak, sohbet ve Kürsü', 4: 'Duayen Rozeti: profilinde seçkin kıdem görünümü', 5: 'Yaşayan Efsane Nişanı: en üst prestij rütbesi' };
  var ST_ON = null;
  function statuHtml(v) {
    var b = v.ben || {}, st = v.statuler || [], sh = b.sirket || {}; if (!st.length || b.statu == null) return '';
    var no = Number(b.statu), kidem = Number(b.kidem || 0), esik0 = st[no] ? Number(st[no].esik) : 0;
    var y = b.sonraki_esik ? Math.max(0, Math.min(100, 100 * (kidem - esik0) / Math.max(1, Number(b.sonraki_esik) - esik0))) : 100;
    var kalan = b.sonraki_esik ? Math.max(0, Math.ceil((Number(b.sonraki_esik) - kidem) * 10) / 10) : 0;
    var fmt = function (n) { return Number(n || 0).toLocaleString('tr-TR', { maximumFractionDigits: 1 }); };
    var mer = st.map(function (s) {
      var n = Number(s.basamak), haklar = [];
      if (ST_EK[n] && n === 0) haklar.push(ST_EK[n]);
      (s.acilan || []).forEach(function (x) { haklar.push(x); });
      if (n > 0) haklar.push('maaş ×' + Number(s.maas_carpan).toLocaleString('tr-TR') + ', ' + s.sirket_hakki + ' şirket hakkı');
      if (ST_EK[n] && n > 0) haklar.push(ST_EK[n]);
      return '<div class="am-st-b' + (n === no ? ' ben' : n < no ? ' gecti' : '') + '"><span>' + (n < no ? '✓' : ST_SIMGE[n] || '○') + '</span><b>' + esc(s.ad) + '</b><em>' + (n === no ? 'Sen buradasın' : fmt(s.esik) + ' puan') + '</em><p>' + esc(haklar.join(' · ')) + '</p></div>';
    }).join('');
    return '<section class="am-st" aria-label="Statü puanın"><div class="am-st-ust"><span class="am-st-rozet">' + (ST_SIMGE[no] || '○') + '</span>' +
      '<div class="am-st-ad"><small>STATÜN</small><b>' + esc(b.statu_ad || (st[no] || {}).ad || '') + '</b></div>' +
      '<div class="am-st-puan"><b>' + fmt(kidem) + '</b><small>statü puanı' + (b.sonraki_esik ? ' / ' + fmt(b.sonraki_esik) : '') + '</small></div></div>' +
      '<div class="am-st-bar"><i style="--y:' + y.toFixed(1) + '%"></i></div>' +
      '<p class="am-st-not">' + (b.sonraki_ad ? '<b>' + esc(b.sonraki_ad) + '</b> statüsüne <b>' + fmt(kalan) + ' puan</b> kaldı. ' : '<b>En yüksek statüdesin.</b> ') +
      'Puan her gün maaşını topladıkça (+1), oy kullandıkça (+3), mitinge, Meclis çalışmasına ve etkinliklere katıldıkça artar. Şirket hakkın: ' + (sh.kullanilan || 0) + '/' + (sh.hak || 0) + '.</p>' +
      '<div class="am-st-mer">' + mer + '</div>' +
      '<p class="am-st-not" style="margin-top:10px">Statü seçimde fazladan oy vermez; her seçmenin tek oyu vardır.</p>' +
      (var_('fiyatTarifesiEkrani') ? '<div class="am-st-alt"><button type="button" onclick="ekranAc(fiyatTarifesiEkrani)">Fiyat Tarifesi ve bütün şartlar ›</button></div>' : '') + '</section>';
  }
  // 10.12.2026 (Ercan): Sinema ve Müzik kartları Medya'da HER ZAMAN görünür (sektör kapalıyken de, yöneticiye özel değil).
  // Durum sonradan gelir; sunucu "henüz açılmadı" derse kart kalır, alt satırı "Çok yakında açılıyor" olur (ekran baştan çizilmez).
  window.addEventListener('so-sektor-durum', function () {
    try { if (document.querySelector('[data-am-merkez="medya"]')) vitrinDoldur(); } catch (_) {}
  });
  var VT_ON = null;
  function vitrinYaz(v) {
    document.querySelectorAll('[data-am-vk]').forEach(function (el) {
      var x = SON_M && SON_M.kartlar[+el.getAttribute('data-am-vk')]; if (!x || !x.canli) return;
      var r = null; try { r = x.kapali && x.kapali() ? ['Çok yakında açılıyor', false, 'yakinda'] : v ? x.canli(v) : ['İçeri gir, keşfet', true]; } catch (_) {}
      if (!r) return;
      el.className = 'am-vk-canli' + (r[1] ? ' am-dolu' : ' am-bos') + (r[2] ? ' am-vk-' + r[2] + '-x' : '');
      var kart = el.closest('.am-vk'); if (kart) { kart.classList.toggle('am-vk-yeni', r[2] === 'yeni'); kart.classList.toggle('am-vk-yakinda', r[2] === 'yakinda'); }
      el.querySelector('.am-vk-t').textContent = r[0];
      el.querySelector('.am-vk-ok').textContent = '›';
    });
  }
  function vitrinDoldur() {
    if (VT_ON && Date.now() - VT_ON.t < 60000) { vitrinYaz(VT_ON.v); return; }
    var api = typeof API !== 'undefined' ? API : null;
    if (!api) { vitrinYaz(null); return; }
    api.rpc('medya_vitrin').then(function (v) { VT_ON = { v: v || {}, t: Date.now() }; vitrinYaz(VT_ON.v); }, function () { vitrinYaz(null); });
  }
  function statuDoldur() {
    var yer = document.getElementById('amStatuYer'); if (!yer) return;
    if (ST_ON && Date.now() - ST_ON.t < 60000) { yer.innerHTML = statuHtml(ST_ON.v); return; }
    var anahtar = (Dx() || {})._ekranNo;
    API.rpc('fiyat_tarifesi').then(function (v) {
      if (!v) return; ST_ON = { v: v, t: Date.now() };
      var y2 = document.getElementById('amStatuYer'); if (!y2 || (Dx() || {})._ekranNo !== anahtar) return;
      y2.innerHTML = statuHtml(v);
    }).catch(function () {});
  }

  /* ---------------------------------------------------------------- merkezlerin başındaki bekleyen işler */
  // 10.12.2026 (Ercan): Gündem'deki Meclis oylamaları (vekil teklifleri, Meclis seçimleri), CB onayı bekleyen kanunlar ve
  // CB adayı kararı ilgili merkeze taşındı. Hesap index.html'deki ortak işlevlerle (oylanacakSec vb.) yapılır.
  var CANLI = {
    meclis: async function () {
      var arena = var_('saArenaKart') ? await saArenaKart() : { html: '' };
      if (!makamVar('mv') || !var_('oylanacakSec')) return arena.html;
      var r = await Promise.all([API.rpc('kanunlar', { p_limit: 40 }).catch(function () { return []; }), API.rpc('meclis_baskanlik').catch(function () { return null; })]);
      var oy = oylanacakSec(r[0], true), ms = meclisBekleyenSec(r[1]);
      bekleyenYaz('meclis', oy.length + ms.length);
      return arena.html + oylanacakHtml(oy) + (var_('meclisSecimKart') ? ms.map(meclisSecimKart).join('') : '');
    },
    devlet: async function () {
      var p = profil(); if (!p.cb_mi || !var_('onaylanacakSec')) return '';
      var on = onaylanacakSec(await API.rpc('kanunlar', { p_limit: 40 }).catch(function () { return []; }), true);
      bekleyenYaz('devlet', on.length);
      return onaylanacakHtml(on);
    },
    parti: async function () { return var_('cbKararKarti') ? cbKararKarti() : ''; },
    secim: async function () { var d = Dx(); return var_('sahneHtml') && d && d.durum ? sahneHtml(d.durum.takvim || []) : ''; }
  };
  // 11.12.2026 (Ercan): sayım sürerken alt menüdeki Seçim sekmesi kırmızı "CANLI", sonuç açıklanınca yeşil "SONUÇ" rozeti taşır.
  // goster: sekme ekranın dışındaysa görünür yere kaydır (yalnız rozet ilk çıktığında).
  window.amSecimRozet = function (durum, goster) {
    var d = Dx(); if (!d) return; durum = durum || null;
    if ((d._secimRozet || null) === durum) return;
    d._secimRozet = durum;
    var nav = document.querySelector('nav.am-nav'); if (!nav) return;
    nav.classList.remove('am-nav'); navKur(nav);
    if (goster && durum) try {
      var kay = nav.querySelector('.am-kay'), b = nav.querySelector('[data-am-sekme="secim"]');
      if (kay && b && (b.offsetLeft < kay.scrollLeft + 8 || b.offsetLeft + b.offsetWidth > kay.scrollLeft + kay.clientWidth - 8)) { kay.scrollLeft = Math.max(0, b.offsetLeft - (kay.clientWidth - b.offsetWidth) / 2); KAYDIRMA = kay.scrollLeft; golgeler(nav, kay); }
    } catch (_) {}
  };
  function bekleyenYaz(k, n) { var d = Dx(); if (!d) return; d._bekleyenIs = d._bekleyenIs || {}; if (d._bekleyenIs[k] === n) return; d._bekleyenIs[k] = n; var nav = document.querySelector('nav.am-nav'); if (nav) { nav.classList.remove('am-nav'); navKur(nav); } }
  function canliDoldur(k) {
    if (!CANLI[k]) return;
    var anahtar = (Dx() || {})._ekranNo;
    Promise.resolve().then(CANLI[k]).then(function (h) {
      var yer = document.getElementById('amCanli');
      if (!yer || !h || (Dx() || {})._ekranNo !== anahtar) return;
      yer.innerHTML = (k === 'secim' ? '' : '<section class="am-bolum"><h3>' + (k === 'meclis' ? 'Bugün Meclis' : 'Seni bekleyenler') + '</h3></section>') + h;
      try { if (typeof portreleriTazele === 'function') portreleriTazele(yer); } catch (_) {}
      if (k === 'secim') try { var av = g('avGirisleriEkle'); if (av) av(''); } catch (_) {}   // panonun altına Belediye/Milletvekili adayları girişi
    }, function () {});
  }

  /* ---------------------------------------------------------------- kurulum */
  function kaydet() {
    try {
      if (typeof EKRAN !== 'object' || !EKRAN) return false;
      ['devlet', 'meclis', 'parti', 'secim', 'medya', 'toplum', 'ben'].forEach(function (k) { EKRAN['k_' + k] = function () { return merkez(k); }; });
      return true;
    } catch (_) { return false; }
  }
  if (!kaydet()) { var deneme = 0, t = setInterval(function () { if (kaydet() || ++deneme > 60) clearInterval(t); }, 250); }

  window.SO_ALT_MENU = { navKur: navKur, merkez: merkez, sekmeler: SEKMELER, merkezler: M, aktif: aktif, svg: svg };
})();
