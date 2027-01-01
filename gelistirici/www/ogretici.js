/* =====================================================================
   ÖĞRETİCİ: IŞIKLI TUR + EKRAN KARŞILAMALARI + "OYUNU ÖĞREN" GÖREVLERİ (04.12.2026 · 2026.12.04-2)
   İstek (Ercan): "Yeni başlayan oyuncular oyunu anlamıyor; onları yönlendiren tutorial tarzı yeni görevler ve
   neyin nerede olduğunu gösteren karşılamalar ekleyelim."

   1) Işık (SO_ISIK): ekranın geri kalanını karartır, bir öğeyi parlatır, yanına kısa açıklama balonu koyar.
      "Dokun" adımlarında oyuncu parlayan yere kendisi dokunur (Menü → Meclis gibi) — yolu ezberlesin diye.
      Bulunamayan öğenin adımı atlanır; hiçbir özellik kilitlenmez, tur her an "Turu bitir" ile kapanır.
   2) Karşılamalar (turlar): "ana" (Gündem + üst çubuk + alt menü), "menu" (Tüm bölümler çekmecesi),
      "devlet", "ekonomi", "sohbet". Yeni hesapta (ilk_adimlar.otomatik) her biri ekrana ilk girişte bir kez
      kendiliğinden açılır (rehber.js'teki yazılı ipucunun yerine); ? panosundan "Bu ekranı bana göster" ile tekrar.
      Görülen turlar hesapta tutulur (rehber_isaretle 'ipucu:tur_<ad>').
   3) Görevler (sunucu: ogretici_durum / ogretici_isaretle / ogretici_odul_al): İlk adımlardan sonra 4 bölüm.
      Gündem'de İlk adımların altında kart; her görevde "Göster" o yere ışıkla götürür. Ekran ziyaretleri
      (Sandık, Meclis, Devlet…) oyuncu oraya kendi gitse de sayılır. Okuma 60 sn önbellekli.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_OGRETICI) return;

  var esc = function (x) { return String(x == null ? '' : x).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var fn = function (ad) { var f = window[ad]; return typeof f === 'function' ? f : null; };
  var Dx = function () { return typeof D !== 'undefined' ? D : null; };
  var tl = function (n) { try { return Math.round(+n || 0).toLocaleString('tr-TR') + ' ₺'; } catch (_) { return (+n || 0) + ' ₺'; } };
  var bildir = function (m, kotu) { try { if (typeof toast === 'function') toast(m, kotu); } catch (_) {} };
  var hc = function (m) { try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var bekle = function (ms) { return new Promise(function (r) { setTimeout(r, ms); }); };
  var sekme = function (k) { var f = fn('sekmeAc'); if (f) f(k); };
  var azHareket = function () { try { return window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } };

  /* ------------------------------------------------------------------ Stil */
  function css() {
    if (document.getElementById('ogCss')) return;
    var s = document.createElement('style'); s.id = 'ogCss';
    s.textContent = [
      '#ogIsik{position:fixed;inset:0;z-index:9500;pointer-events:none}',
      '#ogIsik .og-kapak{position:fixed;pointer-events:auto;background:transparent}',
      '#ogIsik .og-delik{position:fixed;border-radius:14px;box-shadow:0 0 0 200vmax rgba(5,9,24,.80);transition:all .25s ease;pointer-events:none}',
      '#ogIsik .og-delik::after{content:"";position:absolute;inset:-4px;border-radius:17px;border:2px solid #A895FF;animation:ogNabiz 1.6s ease-out infinite}',
      '#ogIsik .og-delik.bos{box-shadow:0 0 0 200vmax rgba(5,9,24,.80);width:0!important;height:0!important}',
      '#ogIsik .og-delik.bos::after{display:none}',
      '@keyframes ogNabiz{0%{opacity:1;transform:scale(1)}100%{opacity:0;transform:scale(1.08)}}',
      '#ogIsik .og-balon{position:fixed;pointer-events:auto;box-sizing:border-box;width:min(360px,calc(100vw - 24px));background:#1b2448;color:#EEF1F8;border:1px solid rgba(168,149,255,.55);border-radius:18px;padding:14px 14px 12px;box-shadow:0 20px 40px -18px rgba(0,0,0,.9);transition:top .25s ease,left .25s ease}',
      '#ogIsik .og-balon .og-ust{display:flex;align-items:center;gap:8px;margin-bottom:6px}',
      '#ogIsik .og-balon .og-etiket{font-size:12.5px;font-weight:800;letter-spacing:.4px;text-transform:uppercase;color:#A895FF}',
      '#ogIsik .og-balon .og-bitir{margin-left:auto;background:none;border:0;color:#98A4C4;font-size:14px;font-weight:700;min-height:40px;padding:0 4px}',
      '#ogIsik .og-balon h4{margin:0 0 4px;font-size:17px;line-height:1.3;font-weight:800;color:#fff}',
      '#ogIsik .og-balon p{margin:0;font-size:15px;line-height:1.5;color:#C9D1E6}',
      '#ogIsik .og-balon .og-dokun{display:flex;align-items:center;gap:8px;margin-top:9px;font-size:14px;font-weight:700;color:#7ff0bd}',
      '#ogIsik .og-balon .og-dokun::before{content:"";width:9px;height:9px;border-radius:50%;background:#34c98a;box-shadow:0 0 0 0 rgba(52,201,138,.6);animation:ogNokta 1.4s ease-out infinite}',
      '@keyframes ogNokta{0%{box-shadow:0 0 0 0 rgba(52,201,138,.6)}100%{box-shadow:0 0 0 9px rgba(52,201,138,0)}}',
      '#ogIsik .og-alt{display:flex;align-items:center;gap:8px;margin-top:12px}',
      '#ogIsik .og-noktalar{display:flex;gap:5px;flex:1;min-width:0;flex-wrap:wrap}',
      '#ogIsik .og-noktalar i{width:7px;height:7px;border-radius:99px;background:rgba(255,255,255,.22)}',
      '#ogIsik .og-noktalar i.on{width:18px;background:#A895FF}',
      '#ogIsik .og-alt button{min-height:44px;padding:0 16px;border-radius:12px;font-size:15px;font-weight:800;border:1px solid rgba(168,149,255,.6);background:transparent;color:#C9BFFF}',
      '#ogIsik .og-alt button.ana{background:#7B61FF;border-color:#7B61FF;color:#fff}',
      '@media (prefers-reduced-motion:reduce){#ogIsik .og-delik,#ogIsik .og-balon{transition:none}#ogIsik .og-delik::after,#ogIsik .og-balon .og-dokun::before{animation:none}}',
      /* Görev kartı (sade) */
      '.og-kart{border:1px solid rgba(52,201,138,.4);background:linear-gradient(180deg,rgba(52,201,138,.08),transparent 60%),var(--panel,#141c3a)}',
      '.og-kart .og-bas{display:flex;align-items:center;gap:10px;flex-wrap:wrap}',
      '.og-yonlen{all:unset;box-sizing:border-box;display:flex!important;align-items:center;gap:12px;width:100%;cursor:pointer;padding:12px 14px!important;margin-bottom:12px;border-radius:var(--r,18px);border:1px solid rgba(52,201,138,.45);background:linear-gradient(90deg,rgba(52,201,138,.16),var(--panel,#141c3a) 70%)}',
      '.og-yonlen .og-y-ik{flex:none;font-size:24px}.og-yonlen .og-y-o{flex:1;min-width:0}.og-yonlen b{display:block;font-size:15.5px;color:#fff}.og-yonlen small{display:block;font-size:12.5px;color:rgba(220,235,230,.78);margin-top:2px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
      '.og-yonlen .og-y-ok{flex:none;font-size:13px;font-weight:800;color:#06291b;background:#34c98a;border-radius:999px;padding:7px 11px}',
      '.og-kart .og-bas h2{margin:0;flex:1 0 auto;white-space:nowrap}',
      '.og-kart .og-odul{flex:none;font-size:13px;font-weight:800;padding:5px 10px;border-radius:99px;background:rgba(52,201,138,.16);color:#7ff0bd;white-space:nowrap}',
      '.og-kart .og-bolum-ad{margin-top:6px;font-size:14.5px;font-weight:750;color:var(--txt2,#C9D1E6)}',
      '.og-kart .og-ilerle{display:flex;align-items:center;gap:10px;margin:8px 0 6px}',
      '.og-kart .og-ilerle .rh-cubuk{flex:1;min-width:0;margin:0}',
      '.og-kart .og-ilerle span{font-size:13.5px;font-weight:800;opacity:.8}',
      '.og-siradaki{display:flex;gap:12px;align-items:center;margin:10px 0 6px;padding:12px;border-radius:14px;background:rgba(52,201,138,.10);border:1px solid rgba(52,201,138,.35)}',
      '.og-siradaki .orta{flex:1;min-width:0}',
      '.og-siradaki .orta b{display:block;font-size:16px;line-height:1.3}',
      '.og-siradaki .orta small{display:block;font-size:14px;line-height:1.45;opacity:.82;margin-top:4px}',
      '.og-siradaki .og-goster{flex:none;min-height:44px;min-width:84px;padding:0 14px;border-radius:12px;border:0;background:#1f9e6a;color:#fff;font-weight:800;font-size:15px}',
      '.og-satir{display:flex;width:100%;box-sizing:border-box;align-items:center;gap:10px;min-height:44px;padding:8px 2px;background:none;border:0;border-top:1px solid var(--line,rgba(255,255,255,.08));color:inherit;text-align:left;font:inherit}',
      '.og-satir .kutu{width:18px;height:18px;border-radius:6px;border:2px solid var(--panel3,rgba(255,255,255,.3));flex:none}',
      '.og-satir .ad{flex:1;min-width:0;font-size:15px;line-height:1.35}',
      '.og-satir .ok{flex:none;font-size:20px;opacity:.6}',
      '.og-kart .ist{font-size:12.5px;font-weight:650;opacity:.7}',
      '.og-kart .og-alt-satir{display:flex;align-items:center;gap:12px;margin-top:6px;font-size:14px;opacity:.8}',
      '.og-kart .og-alt-satir span{flex:1;min-width:0}',
      '.og-kart .og-alt-satir button{background:none;border:0;color:inherit;font-size:14.5px;font-weight:700;min-height:44px;padding:0 4px;text-decoration:underline;text-underline-offset:3px}',
      '.og-kart .og-tebrik{margin:10px 0 8px;padding:10px 12px;border-radius:12px;background:rgba(52,201,138,.12);border:1px solid rgba(52,201,138,.35);font-size:14.5px;line-height:1.45}',
      '.og-gizli{font-size:14px;opacity:.85}',
      '.og-gizli button{background:none;border:0;color:inherit;text-decoration:underline;font-weight:700;min-height:44px}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* ------------------------------------------------------------------ 1) Işık motoru */
  // hedef: CSS seçicisi | {sec, metin: RegExp} (metne göre) | function () => Element
  function bul(h) {
    try {
      if (!h) return null;
      if (typeof h === 'function') return h();
      if (typeof h === 'string') {
        var l = document.querySelectorAll(h);
        for (var i = 0; i < l.length; i++) if (gorunur(l[i])) return l[i];
        return null;
      }
      if (h.sec) {
        var m = document.querySelectorAll(h.sec);
        for (var j = 0; j < m.length; j++) {
          var t = (m[j].textContent || '').replace(/\s+/g, ' ').trim();
          if ((!h.metin || h.metin.test(t)) && gorunur(m[j])) return m[j];
        }
      }
    } catch (_) {}
    return null;
  }
  function gorunur(el) { if (!el || !el.getBoundingClientRect) return false; var r = el.getBoundingClientRect(); return r.width > 4 && r.height > 4; }
  async function bulBekle(h, ms) {
    var son = Date.now() + (ms || 2500), el;
    while (Date.now() < son) { el = bul(h); if (el) return el; await bekle(120); }
    return null;
  }

  var ISIK = null;   // { adimlar, i, ad, kok, el, dinle, bitince, cizZaman }
  function isikKapat(tamam) {
    if (!ISIK) return;
    var x = ISIK; ISIK = null;
    try { document.removeEventListener('click', x.dinle, true); } catch (_) {}
    try { window.removeEventListener('resize', x.konum); window.removeEventListener('scroll', x.konum, true); } catch (_) {}
    if (x.zaman) clearInterval(x.zaman);
    if (x.kok) x.kok.remove();
    try { if (x.bitince) x.bitince(!!tamam); } catch (_) {}
  }
  function kokKur() {
    css();
    var k = document.createElement('div'); k.id = 'ogIsik'; k.setAttribute('role', 'dialog'); k.setAttribute('aria-modal', 'true'); k.setAttribute('aria-live', 'polite');
    k.innerHTML = '<div class="og-kapak" data-k="u"></div><div class="og-kapak" data-k="a"></div><div class="og-kapak" data-k="s"></div><div class="og-kapak" data-k="d"></div><div class="og-kapak" data-k="o"></div><div class="og-delik"></div><div class="og-balon"></div>';
    document.body.appendChild(k);
    k.querySelectorAll('.og-kapak').forEach(function (c) { c.addEventListener('click', function (ev) { ev.stopPropagation(); ev.preventDefault(); var b = k.querySelector('.og-balon'); if (b && b.animate && !azHareket()) b.animate([{ transform: 'translateX(0)' }, { transform: 'translateX(-5px)' }, { transform: 'translateX(5px)' }, { transform: 'translateX(0)' }], { duration: 220 }); }); });
    return k;
  }
  function konumla() {
    if (!ISIK || !ISIK.kok) return;
    var k = ISIK.kok, el = ISIK.el, a = ISIK.adimlar[ISIK.i] || {};
    var W = window.innerWidth, H = window.innerHeight, P = 6;
    var delik = k.querySelector('.og-delik'), balon = k.querySelector('.og-balon');
    var r = el && gorunur(el) ? el.getBoundingClientRect() : null;
    var kap = function (ad, x, y, w, h) { var c = k.querySelector('[data-k="' + ad + '"]'); c.style.left = x + 'px'; c.style.top = y + 'px'; c.style.width = Math.max(0, w) + 'px'; c.style.height = Math.max(0, h) + 'px'; };
    if (!r) {
      delik.classList.add('bos'); delik.style.left = (W / 2) + 'px'; delik.style.top = (H / 2) + 'px';
      kap('u', 0, 0, W, H); kap('a', 0, 0, 0, 0); kap('s', 0, 0, 0, 0); kap('d', 0, 0, 0, 0); kap('o', 0, 0, 0, 0);
      balon.style.left = Math.max(12, (W - balon.offsetWidth) / 2) + 'px'; balon.style.top = Math.max(12, (H - balon.offsetHeight) / 2) + 'px';
      return;
    }
    delik.classList.remove('bos');
    var x = Math.max(2, r.left - P), y = Math.max(2, r.top - P), w = Math.min(W - 4, r.width + P * 2), h = Math.min(H - 4, r.height + P * 2);
    delik.style.left = x + 'px'; delik.style.top = y + 'px'; delik.style.width = w + 'px'; delik.style.height = h + 'px';
    kap('u', 0, 0, W, y); kap('a', 0, y + h, W, H - y - h); kap('s', 0, y, x, h); kap('d', x + w, y, W - x - w, h);
    // Dokunma adımında delik açık (oyuncu gerçek öğeye dokunur); değilse kapalı.
    if (a.dokun) kap('o', 0, 0, 0, 0); else kap('o', x, y, w, h);
    var bh = balon.offsetHeight, bw = balon.offsetWidth, bx = Math.min(Math.max(12, r.left + r.width / 2 - bw / 2), W - bw - 12), by;
    if (y + h + 12 + bh <= H - 8) by = y + h + 12;
    else if (y - 12 - bh >= 8) by = y - 12 - bh;
    else by = Math.max(8, Math.min(H - bh - 8, y + h < H / 2 ? y + h + 12 : 8));
    balon.style.left = bx + 'px'; balon.style.top = by + 'px';
  }
  function balonCiz() {
    var a = ISIK.adimlar[ISIK.i], n = ISIK.adimlar.length, son = ISIK.i === n - 1;
    var b = ISIK.kok.querySelector('.og-balon');
    b.innerHTML = '<div class="og-ust"><span class="og-etiket">' + esc(ISIK.etiket || 'Rehber') + ' · ' + (ISIK.i + 1) + '/' + n + '</span><button type="button" class="og-bitir">Turu bitir</button></div>' +
      '<h4>' + esc(a.baslik || '') + '</h4><p>' + esc(a.metin || '') + '</p>' +
      (a.dokun && ISIK.el ? '<div class="og-dokun">' + esc(a.dokunMetin || 'Parlayan yere dokun') + '</div>' : '') +
      '<div class="og-alt"><span class="og-noktalar">' + ISIK.adimlar.map(function (_, j) { return '<i class="' + (j === ISIK.i ? 'on' : '') + '"></i>'; }).join('') + '</span>' +
      (ISIK.i > 0 && !ISIK.adimlar[ISIK.i - 1].dokun ? '<button type="button" data-og="geri">Geri</button>' : '') +
      '<button type="button" class="ana" data-og="ileri">' + esc(a.dugme || (a.dokun && ISIK.el ? 'Benim yerime aç' : son ? (ISIK.sonDugme || 'Tamam') : 'İleri')) + '</button></div>';
    b.querySelector('.og-bitir').onclick = function (ev) { ev.stopPropagation(); isikKapat(false); };
    var g = b.querySelector('[data-og="geri"]'); if (g) g.onclick = function (ev) { ev.stopPropagation(); git(ISIK.i - 1); };
    b.querySelector('[data-og="ileri"]').onclick = function (ev) {
      ev.stopPropagation();
      if (a.dokun && ISIK.el) { var el = ISIK.el; ISIK.atla = true; try { el.click(); } catch (_) {} ilerle(); }
      else ilerle();
    };
  }
  function ilerle() { if (!ISIK) return; if (ISIK.i >= ISIK.adimlar.length - 1) isikKapat(true); else git(ISIK.i + 1); }
  async function git(i) {
    if (!ISIK) return;
    var x = ISIK, a = x.adimlar[i]; x.i = i; x.el = null; x.no = (x.no || 0) + 1; var no = x.no;
    var b = x.kok.querySelector('.og-balon'); b.style.visibility = 'hidden';
    try { if (a.once) await a.once(); } catch (_) {}
    if (!ISIK || ISIK !== x || x.no !== no) return;
    var el = a.hedef ? await bulBekle(a.hedef, a.bekle || 2500) : null;
    if (!ISIK || ISIK !== x || x.no !== no) return;
    if (a.hedef && !el) {
      if (a.yoksa) { a = Object.assign({}, a, { metin: a.yoksa, dokun: false }); x.adimlar[i] = a; }
      else { if (i < x.adimlar.length - 1) return git(i + 1); return isikKapat(true); }
    }
    if (el && a.kaydir !== false) {
      var r = el.getBoundingClientRect();
      if (r.top < 70 || r.bottom > window.innerHeight - 90) { try { el.scrollIntoView({ block: 'center', behavior: azHareket() ? 'auto' : 'smooth' }); } catch (_) {} await bekle(380); }
    }
    if (!ISIK || ISIK !== x || x.no !== no) return;
    x.el = el;
    balonCiz(); b.style.visibility = ''; konumla();
  }
  // Ana işlev: adımları sırayla göster. Dönen söz, tur bitince (tamam=true/false) çözülür.
  function isikla(adimlar, ayar) {
    ayar = ayar || {};
    isikKapat(false);
    var liste = (adimlar || []).filter(Boolean);
    if (!liste.length) return Promise.resolve(false);
    try { var mk = fn('modalKapat'); if (mk && ayar.modalKapat !== false) mk(); } catch (_) {}
    return new Promise(function (coz) {
      ISIK = { adimlar: liste, i: 0, etiket: ayar.etiket, sonDugme: ayar.sonDugme, kok: kokKur(), bitince: function (t) { coz(t); if (ayar.bitince) ayar.bitince(t); } };
      ISIK.konum = function () { konumla(); };
      ISIK.dinle = function (ev) {
        if (!ISIK || !ISIK.el) return;
        var a = ISIK.adimlar[ISIK.i];
        if (!a || !a.dokun) return;
        if (ISIK.atla) { ISIK.atla = false; return; }
        if (ISIK.el.contains(ev.target)) setTimeout(ilerle, 60);
      };
      document.addEventListener('click', ISIK.dinle, true);
      window.addEventListener('resize', ISIK.konum); window.addEventListener('scroll', ISIK.konum, true);
      ISIK.zaman = setInterval(function () { if (ISIK && ISIK.el && !document.body.contains(ISIK.el)) { var a = ISIK.adimlar[ISIK.i]; if (a && a.dokun) ilerle(); } konumla(); }, 400);
      git(0);
    });
  }

  /* ------------------------------------------------------------------ Ortak hedefler */
  var menuAcik = function () { var m = document.getElementById('paMenu'); return !!(m && !m.hidden && m.querySelector('.pa-cekmece')); };
  // 29.12.2026: yeni ana ekranda (meydan.js) alt çubukta olmayan bölümün binası gösterilir
  var NAV = function (re) { return { sec: 'nav.sekmeler button, nav.pa-nav button, #icerik .md-b', metin: re }; };
  var MD = function () { return !!(window.SO_MEYDAN && SO_MEYDAN.acik()); };
  var NEREDE = function () { return MD() ? 'Meydan\'daki bina.' : 'Alt menüde.'; };
  var KARO = function (re) { return { sec: '.pa-cekmece .pa-karo', metin: re }; };
  var menuAcAdim = function (metin) {
    return { hedef: '.pa-nav .pa-orta, nav.sekmeler .pa-orta, #app>header .am-ust-menu', dokun: true, baslik: 'Önce Menü', metin: metin || (window.SO_ALT_MENU ? (innerWidth < 760 ? 'Üst çubuğun en sağındaki dört kareli düğme Menü; oyunun bütün bölümleri ve arama burada. Dokun.' : 'Alt menünün sağındaki Menü; oyunun bütün bölümleri ve arama burada. Dokun.') : 'Alt menünün ortasındaki Menü; oyunun bütün bölümleri burada. Dokun.'),
      once: async function () { if (menuAcik()) { var k = fn('soPaMenuKapat'); if (k) k(); await bekle(300); } } };
  };
  var menuKaroAdim = function (re, baslik, metin) {
    return { hedef: KARO(re), dokun: true, baslik: baslik, metin: metin, bekle: 3000,
      once: async function () { if (!menuAcik()) { var m = fn('soPaMenu'); if (m) { m(); await bekle(350); } } } };
  };
  var gundemeDon = async function () {
    var dx = Dx(); if (menuAcik()) { var k = fn('soPaMenuKapat'); if (k) k(); await bekle(250); }
    if (!dx || dx.sekme !== 'gundem' || (dx.yigin && dx.yigin.length)) { sekme('gundem'); await bekle(700); }
  };

  var evdeDon = async function () {
    if (!MD()) return gundemeDon();
    var dx = Dx(); if (menuAcik()) { var k = fn('soPaMenuKapat'); if (k) k(); await bekle(250); }
    if (!dx || dx.sekme !== 'meydan' || (dx.yigin && dx.yigin.length)) { sekme('meydan'); await bekle(500); }
  };

  /* ------------------------------------------------------------------ 2) Karşılama turları */
  var TUR = {
    ana: { etiket: 'Oyunu tanı', sonDugme: 'Görevlerime başla', adimlar: function () {
      return [
        { once: gundemeDon, hedef: '#icerik .so-sandik-giris', bekle: 5000, baslik: 'Sandık', metin: 'Açık seçimler, başvuru tarihleri ve sonuçlar burada. Sandık açıkken oyunu buradan kullanırsın.' },
        { hedef: '#icerik .pa-kumbara', baslik: 'Maaş kumbarası', metin: 'Her gün Topla\'ya bas: para ve +1 kıdem. Kıdem arttıkça maaşın ve hakların (aday olmak, parti ve şirket kurmak) açılır.' },
        { hedef: '#icerik #ymUlke', baslik: 'Türkiye\'de şu an', metin: 'Meclis\'te kimin kaç sandalyesi var, hangi seçim açık, sen oy verebilir misin — tek bakışta.' },
        { hedef: '#icerik #rhIlk:not(.rh-gizli-not), #icerik #ogKart', baslik: 'Görevlerin', metin: 'Sırayla yap; her görev oyunun bir köşesini tanıtır ve ödül getirir. "Git" ya da "Göster" seni oraya götürür.' },
        { hedef: '#app > header .para-cip', baslik: 'Cüzdanın', metin: 'Paran burada görünür. Dokununca Hayat ekranı açılır: maaş, kıdem, ek işler.' },
        { hedef: '#app > header button[aria-label="Bildirimler"]', baslik: 'Bildirimler', metin: 'Sana gelen davetler, oylamalar ve süreli işler. Kırmızı sayı görürsen bak; süresi geçen iş kaçar.' },
        { hedef: '#app > header .sh-ust-dm, #sohbetSekme', baslik: 'Özel mesajlar', metin: 'Oyunculardan gelen özel mesajlar. Pazarlık ve ittifaklar burada konuşulur.' },
        { hedef: '#app > header .rh-soru', baslik: '? — Nasıl yapılır?', metin: 'Bir şeyi bulamazsan her ekrandaki ? düğmesine bas, sorunu yaz: nasıl yapıldığını anlatır ve seni oraya götürür.' },
        { hedef: NAV(/^Devlet/), baslik: 'Devlet', metin: 'Cumhurbaşkanı, kabine, bakanlıklar, kanunlar. Bir makamın olunca işlemlerin de burada.' },
        { hedef: '.pa-nav .pa-orta, nav.sekmeler .pa-orta, #app>header .am-ust-menu', baslik: 'Menü — her şey burada', metin: MD() ? 'Bütün bölümler alt menüdeki Meydan\'da birer bina olarak durur. Bulamazsan üstteki dört kareli Menü\'de ara.' : window.SO_ALT_MENU ? 'Alt menüyü sağa sola kaydır: Meclis, Parti, Seçim, Medya, Toplum ve Hesabım sekmeleri her konudaki bölümleri toplar. Bulamazsan ' + (innerWidth < 760 ? 'üstteki dört kareli ' : 'bu ') + 'Menü\'de ara.' : 'Partiler, Meclis, Adliye, Kürsü, Türkiye haritası, Dernekler, Hayat, Mağaza… Aradığın bölüm yoksa Menü\'ye bak.' },
        { hedef: NAV(/^Ekonomi/), baslik: 'Ekonomi', metin: 'Şirketlerin, diğer şirketler, ticaret, bankalar ve borsa. Önce maaş ve ek işle para biriktir.' },
        { hedef: '#sohbetSekme', baslik: 'Sohbet', metin: 'Türkiye sohbeti, il kahvesi, parti kanalı ve özel mesajlar. Kendini tanıt; oyuncular seni karşılar.' }
      ];
    } },
    menu: { etiket: 'Menü', adimlar: function () {
      return [
        { hedef: '.pa-cekmece .ym-cekmece', bekle: 3000, baslik: 'Nasıl yapılır? · Nerede ne var?', metin: 'Bir şeyi yapmayı bilmiyorsan buraya yaz ("partiye nasıl katılırım", "seçim sonuçları"); adım adım anlatır, seni oraya götürür.' },
        { hedef: '.pa-cekmece .pa-ara', baslik: 'Arama', metin: 'Bölüm adını bilmiyorsan aramaya yaz: "şirket", "avukat", "miting"…' },
        { hedef: { sec: '.pa-cekmece .pa-grup', metin: /^Siyaset/ }, baslik: 'Siyaset', metin: 'Kürsü (oyunun sosyal ağı), Meclis, Partiler, Aday Vitrini, Adliye, Türkiye haritası, Dernekler.' },
        { hedef: { sec: '.pa-cekmece .pa-grup', metin: /^Hayat ve para/ }, baslik: 'Hayat ve para', metin: 'Hayat (maaş, statü), Mobil Şube (banka), İlan Meydanı, Müzayede, Ekonomi ve Mağaza.' },
        { hedef: { sec: '.pa-cekmece .pa-grup', metin: /^Hesabım/ }, baslik: 'Hesabım', metin: 'Profilin, bildirimlerin ve ayarların. Yönetime yazmak (soru, sorun, şikâyet) da Profilim\'de.' }
      ];
    } },
    devlet: { etiket: 'Devlet', adimlar: function () {
      return [
        { hedef: '#icerik .pa-hero', bekle: 5000, baslik: 'Ülkeyi kim yönetiyor?', metin: 'Cumhurbaşkanı, sıradaki seçim ve hükümetin durumu. Bir makamın olursa işlemlerin de bu ekranda.' },
        { hedef: '#icerik .pa-hizli', baslik: 'Kısa yollar', metin: 'Meclis, ulusa seslenişler, kriz merkezi, Resmî Gazete ve diğer devlet ekranları.' },
        { hedef: '#icerik .segment', baslik: 'Hükümet · Mevzuat · Gazete · Tarih', metin: 'Kabine ve bakanlar, yürürlükteki kanunlar, Resmî Gazete ve geçmiş dönemler bu sekmelerde.' },
        { hedef: '#icerik #bmHukumetKart', baslik: 'Bakanlıklar', metin: 'Her bakanlığın bakanı, kasası ve yaptıkları. Bakanları Cumhurbaşkanı atar.' }
      ];
    } },
    ekonomi: { etiket: 'Ekonomi', adimlar: function () {
      return [
        { hedef: '#icerik .e3-giris', bekle: 5000, baslik: 'Piyasa panosu', metin: 'Şirketler endeksi ve piyasanın genel durumu.' },
        { hedef: '#icerik .ft-kart', baslik: 'Fiyat Tarifesi', metin: 'Hangi şirketi hangi statüde kurabilirsin, kuruluş sermayesi ne kadar, kazanç neye göre gelir — hepsi burada.' },
        { hedef: '#icerik .so-ekonomi', baslik: 'Şirketlerim ve diğerleri', metin: 'Özet, Şirketlerim, Ticaret, Ticaret Odası, Bankalar… Kendi şirketlerin ve diğer oyuncuların şirketleri bu sekmelerde.' }
      ];
    } },
    sohbet: { etiket: 'Sohbet', adimlar: function () {
      return [
        { hedef: '#icerik .sh-ara, #icerik .sh input[type=search]', bekle: 5000, baslik: 'Ara', metin: 'Bir oyuncuyu, mesajı ya da kanalı adıyla bul.' },
        { hedef: { sec: '#icerik .sh button', metin: /^Özel/ }, baslik: 'Özel', metin: 'Oyuncularla birebir yazışmaların.' },
        { hedef: { sec: '#icerik .sh button', metin: /^Kanallar/ }, baslik: 'Kanallar', metin: 'Türkiye sohbeti, il kahven, partinin kanalı ve kurduğun gruplar. Yeni geldiysen Türkiye sohbetinde kendini tanıt.' },
        { hedef: '#icerik .sh-h-yeni, #icerik .sh-btn.ana', baslik: 'Yeni mesaj', metin: 'Bir oyuncuya ilk mesajını buradan yaz.' }
      ];
    } }
  };
  var EKRAN_TUR = { gundem: 'ana', devlet: 'devlet', ekonomi: 'ekonomi', sohbet: 'sohbet' };

  function turGoruldu(ad) {
    var R = window.REHBER;
    return !!(R && R.goruldu && R.goruldu('tur_' + ad)) || !!yerelOku('tur_' + ad);
  }
  function turIsaretle(ad) {
    yerelYaz('tur_' + ad, 1);
    try { if (window.REHBER && REHBER.isaretle) REHBER.isaretle('ipucu:tur_' + ad); } catch (_) {}
  }
  function yerelOku(k) { try { return (JSON.parse(localStorage.getItem('ogYerel') || '{}') || {})[k]; } catch (_) { return null; } }
  function yerelYaz(k, v) { try { var o = JSON.parse(localStorage.getItem('ogYerel') || '{}') || {}; o[k] = v; localStorage.setItem('ogYerel', JSON.stringify(o)); } catch (_) {} }

  function tur(ad, ayar) {
    var t = TUR[ad]; if (!t) return Promise.resolve(false);
    turIsaretle(ad);
    return isikla(t.adimlar(), { etiket: t.etiket, sonDugme: t.sonDugme }).then(function (tamam) {
      if (ad === 'ana' && tamam) { setTimeout(kartaGit, 250); }
      if (ayar && ayar.bitince) ayar.bitince(tamam);
      return tamam;
    });
  }
  function kartaGit() {
    if (window.SO_ALT_MENU) return hesabimaGit();   // 10.12.2026: oyuna başlayan, tanıtım turunun sonunda Hesabım › Oyunu öğren'e gider
    var el = document.getElementById('ogKart') || document.getElementById('rhIlk');
    if (el) try { el.scrollIntoView({ block: 'start', behavior: azHareket() ? 'auto' : 'smooth' }); } catch (_) {}
  }
  function yeniHesap() {
    var ia = window.REHBER && REHBER.durum ? REHBER.durum() : null;
    if (!ia || !ia.yeni || !ia.otomatik) return false;
    var k = ia.katilim ? new Date(ia.katilim).getTime() : 0;
    return !k || Date.now() - k < 7 * 864e5;
  }
  function mesgul() { return !!(ISIK || document.getElementById('rhKatman') || document.getElementById('modal')); }
  // rehber.js çağırır: bu ana sekme için ışıklı karşılama var mı, açıldı mı?
  function yolda() { try { return !!(window.REHBER && REHBER.yolAdimi && REHBER.yolAdimi()); } catch (_) { return false; } }   // 01.01.2027: tek yol bitene kadar tur açılmaz
  function otoEkran(k) {
    if (yolda()) return true;
    var ad = EKRAN_TUR[k]; if (!ad || ad === 'ana') return false;
    if (turGoruldu(ad)) { return true; }   // tur görüldüyse yazılı ipucu da açılmasın
    if (!yeniHesap() || mesgul()) return false;
    setTimeout(function () { var dx = Dx(); if (dx && dx.sekme === k && !(dx.yigin && dx.yigin.length) && !mesgul()) tur(ad); }, 500);
    return true;
  }
  var otoAnaDenendi = false;
  function otoAna() {
    if (otoAnaDenendi || turGoruldu('ana') || !yeniHesap() || mesgul()) return;
    if (window.REHBER && REHBER.yolHesap && REHBER.yolHesap()) return;   // yeni hesapta uzun tur yalnız istenince ("Ekranı tanıt")
    var R = window.REHBER, ia = R && R.durum ? R.durum() : null;
    if (!ia || !(ia.rehber && ia.rehber.karsilama)) return;   // önce 4 kartlık karşılama
    var dx = Dx(); if (!dx || dx.sekme !== 'gundem' || (dx.yigin && dx.yigin.length)) return;
    if (!document.querySelector('#icerik .pa-kumbara, #icerik .so-sandik-giris')) return;
    otoAnaDenendi = true;
    setTimeout(function () { if (!mesgul()) tur('ana'); }, 600);
  }
  var menuDenendi = false;
  function otoMenu() {
    if (menuDenendi || !menuAcik()) return;
    if (turGoruldu('menu') || !yeniHesap() || ISIK || yolda()) return;
    menuDenendi = true;
    setTimeout(function () { if (menuAcik() && !ISIK) tur('menu'); }, 450);
  }

  /* ------------------------------------------------------------------ 3) Görevler */
  var G = { d: null, zaman: 0, okunuyor: null, secili: null, yapilan: {} };
  function durumAl(zorla) {
    if (!zorla && G.d && Date.now() - G.zaman < 60000) return Promise.resolve(G.d);
    // Zorla okumada süren eski istek beklenir, sonra YENİ istek atılır (eski yanıt ödül/ziyaret sonrası durumu ezmesin)
    if (G.okunuyor) return zorla ? G.okunuyor.then(function () { return durumAl(true); }) : G.okunuyor;
    if (typeof API === 'undefined' || !API || !API.rpc) return Promise.resolve(null);
    G.okunuyor = API.rpc('ogretici_durum').then(function (v) { G.d = v && typeof v === 'object' ? v : { aktif: false }; G.zaman = Date.now(); return G.d; })
      .catch(function () { G.d = G.d || { aktif: false }; G.zaman = Date.now(); return G.d; })
      .then(function (v) { G.okunuyor = null; return v; });
    return G.okunuyor;
  }
  function tamamMi(kod) {
    if (G.yapilan[kod]) return true;
    var b = (G.d && G.d.bolumler) || [];
    for (var i = 0; i < b.length; i++) for (var j = 0; j < (b[i].gorevler || []).length; j++) if (b[i].gorevler[j].kod === kod) return !!b[i].gorevler[j].tamam;
    return true;
  }
  function gorevBul(kod) {
    var b = (G.d && G.d.bolumler) || [];
    for (var i = 0; i < b.length; i++) for (var j = 0; j < (b[i].gorevler || []).length; j++) if (b[i].gorevler[j].kod === kod) return { b: b[i], g: b[i].gorevler[j] };
    return null;
  }
  // Ekran ziyareti (oyuncu oraya kendi gitse de sayılır)
  function ziyaret(kod) {
    if (!G.d || !G.d.aktif || tamamMi(kod)) return;
    var x = gorevBul(kod); if (!x || x.g.tur !== 'ziyaret') return;
    G.yapilan[kod] = 1; x.g.tamam = true;
    if (x.b.gorevler.every(function (g) { return g.tamam || !g.zorunlu; }) && !x.b.odul_alindi) x.b.hazir = true;
    if (typeof API !== 'undefined' && API && API.rpc) API.rpc('ogretici_isaretle', { p_kod: kod }).catch(function () { delete G.yapilan[kod]; x.g.tamam = false; });
    setTimeout(function () { bildir('✓ Görev tamam: ' + x.g.ad + (x.b.hazir ? ' · Bölüm ödülün hazır!' : '')); }, 400);
  }
  var SEKME_ZIYARET = { meclis: 'meclis', devlet: 'devlet', harita: 'harita', adliye: 'adliye', dernek: 'dernek', hayat: 'hayat', ekonomi: 'ekonomi' };
  var BASLIK_ZIYARET = [[/^Sandık$/, 'sandik'], [/^Aday Vitrini/, 'aday'], [/^Fiyat Tarifesi/, 'tarife'], [/^Gazeteler ve Dergiler/, 'basin'], [/^Nasıl yapılır/, 'yardim'], [/^Kürsü/, null]];
  function ziyaretKontrol() {
    if (!G.d || !G.d.aktif) return;
    var dx = Dx(); if (!dx || !dx.durum || !dx.durum.profil) return;
    if (!(dx.yigin && dx.yigin.length) && SEKME_ZIYARET[dx.sekme]) ziyaret(SEKME_ZIYARET[dx.sekme]);
    var h1 = document.querySelector('#app > header h1'), t = h1 ? (h1.textContent || '').trim() : '';
    for (var i = 0; i < BASLIK_ZIYARET.length; i++) if (BASLIK_ZIYARET[i][1] && BASLIK_ZIYARET[i][0].test(t)) ziyaret(BASLIK_ZIYARET[i][1]);
  }
  // Ekran işlevlerini sar (seçim sonucu, kurallar). Tanımlanmamışsa sonra yeniden denenir.
  function sar(ad, kosul, kod) {
    var f = window[ad]; if (typeof f !== 'function' || f.__og) return;
    var y = function () { try { if (!kosul || kosul.apply(null, arguments)) ziyaret(kod); } catch (_) {} return f.apply(this, arguments); };
    y.__og = true; try { window[ad] = y; } catch (_) {}
  }
  function sarmala() {
    sar('secimEkrani', null, 'sonuc');
    sar('ayrintiliSecimSonucGoster', null, 'sonuc');
    sar('metinGoster', function (k) { return k === 'kurallar'; }, 'kurallar');
    var m = window.soPaMenu;
    if (typeof m === 'function' && !m.__og) { var y = function () { var r = m.apply(this, arguments); try { otoMenu(); } catch (_) {} return r; }; y.__og = true; window.soPaMenu = y; }
  }

  var GOSTER = {
    sandik: function () { return [{ once: gundemeDon, hedef: '#icerik .so-sandik-giris', dokun: true, baslik: 'Sandık kartı', metin: 'Gündem\'in en üstünde. Açık seçimler, takvim ve sonuçlar burada. Dokun.' }]; },
    sonuc: function () { return [
      { once: async function () { var f = fn('sandikAc'); if (f) { f(); await bekle(600); } }, hedef: { sec: '#icerik .sn-satir', metin: /Sonuçlar ›\s*$/ }, dokun: true, baslik: 'Sonuçlanan seçimler', metin: 'Bir seçimin sonucunu aç: il il oylar ve kazananlar.',
        yoksa: 'Şu an listede sonuçlanmış seçim yok. "Eski sonuçlar ve seçim arşivi" satırından geçmiş seçimlere bakabilirsin.' }]; },
    meclis: function () { return [menuAcAdim(), menuKaroAdim(/^Meclis/, 'Meclis', 'Sandalye dağılımı, Meclis Başkanı ve il il milletvekilleri. Dokun.')]; },
    aday: function () { return [menuAcAdim(), menuKaroAdim(/^Aday Vitrini/, 'Aday Vitrini', 'Partilerin il il milletvekili adayları. Dokun.')]; },
    miting: function () { return [{ once: gundemeDon, hedef: function () { return bul({ sec: '#icerik .kart, #icerik section, #icerik .olay', metin: /[Mm]iting/ }); }, baslik: 'Mitingler', metin: 'Süren bir mitinge katılıp konuşmaları dinle ve tepki ver: +0,5 kıdem.',
      yoksa: 'Şu an süren miting görünmüyor. Mitingler duyurulunca Gündem\'de ve bildirimlerinde çıkar; o zaman katıl.' }]; },
    devlet: function () { return [{ hedef: NAV(/^Devlet/), dokun: true, baslik: 'Devlet', metin: NEREDE() + ' Cumhurbaşkanı, kabine ve bakanlıklar. Dokun.', once: evdeDon }]; },
    harita: function () { return [menuAcAdim(), menuKaroAdim(/^Türkiye/, 'Türkiye haritası', '81 ilin belediye başkanları ve oy dağılımı. Dokun.')]; },
    adliye: function () { return [menuAcAdim(), menuKaroAdim(/^Adliye/, 'Adliye', 'Davalar, mahkeme, istinaf, baro ve avukatlar. Dokun.')]; },
    dernek: function () { return [menuAcAdim(), menuKaroAdim(/^Dernekler/, 'Dernekler', 'Sivil toplum: üye ol ya da kendi derneğini kur. Dokun.')]; },
    kurallar: function () { return [menuAcAdim(), { hedef: '.pa-cekmece .ym-cekmece', dokun: true, baslik: 'Nasıl yapılır?', metin: 'Kurallar ve bütün sorular burada. Dokun.', bekle: 3000 },
      { hedef: { sec: '#icerik button', metin: /[Kk]ural/ }, dokun: true, baslik: 'Kurallar', metin: 'Oyunun kurallarını aç ve oku.', bekle: 3000,
        yoksa: 'Bu ekranın aşağısında "Oyun kuralları" bağlantısı var; aç ve oku.' }]; },
    hayat: function () { return [menuAcAdim(), menuKaroAdim(/^Hayat/, 'Hayat', 'Maaşın, kıdemin, statün ve ek işlerin. Dokun.')]; },
    tarife: function () { return [{ once: evdeDon, hedef: NAV(/^Ekonomi/), dokun: true, baslik: 'Ekonomi', metin: NEREDE() + ' Dokun.' },
      { hedef: '#icerik .ft-kart', dokun: true, baslik: 'Fiyat Tarifesi', metin: 'Şirket türleri, kurma şartları, sermaye ve getiri kuralları. Dokun.', bekle: 3000 }]; },
    ekonomi: function () { return [{ once: evdeDon, hedef: NAV(/^Ekonomi/), dokun: true, baslik: 'Ekonomi', metin: 'Şirketler, ticaret, bankalar ve borsa. Dokun.' }]; },
    ek_is3: function () { return [{ once: gundemeDon, hedef: function () { return bul({ sec: '#icerik .kart, #icerik section, #icerik button', metin: /^Ek [İi]ş/ }); }, baslik: 'Ek işler', metin: 'Günde 5 hak, gece 00.00\'da yenilenir. Bir iş seç, başlat; süre dolunca ücretini al.',
      yoksa: 'Ek işler Hayat ekranında ve Gündem\'deki ek iş kartında. Bir iş başlat, süre dolunca ücretini al.' }]; },
    banka: function () { return [menuAcAdim(), menuKaroAdim(/^Mobil Şube/, 'Mobil Şube', 'Hesap, kart ve kredi. Vadesiz hesaba para yatır. Dokun.')]; },
    kursu: function () { return [menuAcAdim(), menuKaroAdim(/^Kürsü/, 'Kürsü', 'Oyunun sosyal ağı. Görüşünü yaz, paylaş. Dokun.')]; },
    takip: function () { return [menuAcAdim(), menuKaroAdim(/^Kürsü/, 'Kürsü', 'Bir paylaşımın sahibine dokun, profilinde "Takip et"e bas. Dokun.')]; },
    ozel: function () { return [{ once: gundemeDon, hedef: '#sohbetSekme', dokun: true, baslik: 'Sohbet', metin: 'Alt menüde. Dokun.' },
      { hedef: { sec: '#icerik .sh button', metin: /^Özel/ }, dokun: true, baslik: 'Özel', metin: 'Birebir mesajların. Dokun.', bekle: 3000 },
      { hedef: '#icerik .sh-h-yeni, #icerik .sh-btn.ana', dokun: true, baslik: 'Yeni mesaj', metin: 'Bir oyuncu seç ve ilk mesajını yaz: bir selam yeter.', bekle: 3000 }]; },
    basin: function () { return [menuAcAdim(), menuKaroAdim(/Gazete/, 'Gazeteler ve Dergiler', 'Oyuncuların çıkardığı gazeteler. Dokun.')]; },
    yardim: function () { return [menuAcAdim(), { hedef: '.pa-cekmece .ym-cekmece', dokun: true, baslik: 'Nasıl yapılır?', metin: 'Aradığını yaz; adım adım anlatır, seni oraya götürür. Dokun.', bekle: 3000 }]; }
  };
  function goster(kod) {
    var f = GOSTER[kod]; if (!f) return;
    var x = gorevBul(kod);
    isikla(f(), { etiket: x ? x.b.ad : 'Görev', sonDugme: 'Tamam' }).then(function () { setTimeout(function () { durumAl(true).then(kartYenile); }, 1200); });
  }

  // 04.12.2026 (2026.12.04-7): sade kart — Ercan: "Burası çok karışık olmuş." Bölüm sekmeleri ve uzun açıklama yığını yerine
  // tek bölüm başlığı + ilerleme; yalnız SIRADAKİ görevin açıklaması ve büyük "Göster"i; kalanlar tek satır; bitenler tek satırda sayılır.
  function kartHtml(d) {
    var bl = (d && d.bolumler) || [];
    var siradaki = bl.filter(function (b) { return !b.odul_alindi; })[0];
    if (!siradaki) return '';
    if (d.gizli) return '<div class="kart rh-gizli-not og-gizli" id="ogKart">Oyunu öğren kartı gizli. <button onclick="SO_OGRETICI.kartGoster()">Göster</button></div>';
    var sec = siradaki;
    var gs = sec.gorevler || [];
    var bitti = function (g) { return !!(g.tamam || G.yapilan[g.kod]); };
    var n = gs.filter(bitti).length;
    var kalan = gs.filter(function (g) { return !bitti(g); });
    kalan.sort(function (x, y) { return (y.zorunlu ? 1 : 0) - (x.zorunlu ? 1 : 0); });   // isteğe bağlılar sona
    var bolNo = bl.indexOf(sec) + 1;
    var odul = (+d.odul_tl > 0 ? tl(d.odul_tl) : '') + (+d.odul_kidem > 0 ? (+d.odul_tl > 0 ? ' + ' : '') + String(d.odul_kidem).replace('.', ',') + ' kıdem' : '');
    var h = '<div class="kart og-kart" id="ogKart"><div class="og-bas"><h2>Oyunu öğren</h2>' + (odul ? '<span class="og-odul">Bölüm ödülü ' + esc(odul) + '</span>' : '') + '</div>' +
      '<div class="og-bolum-ad">Bölüm ' + bolNo + '/' + bl.length + ' · ' + esc(sec.ad) + '</div>' +
      '<div class="og-ilerle"><div class="rh-cubuk"><i style="width:' + Math.round(n * 100 / Math.max(1, gs.length)) + '%"></i></div><span>' + n + '/' + gs.length + '</span></div>';
    if (sec.hazir) {
      h += '<div class="og-tebrik"><b>' + esc(sec.ad) + '</b> bölümünü bitirdin.</div><button class="btn" onclick="SO_OGRETICI.odulAl(' + Number(sec.no) + ', this)">Bölüm ödülünü al' + (odul ? ' · ' + esc(odul) : '') + '</button>';
    }
    kalan.forEach(function (g, i) {
      var ilk = i === 0 && !sec.hazir;
      var gst = GOSTER[g.kod] ? ' onclick="SO_OGRETICI.goster(\'' + esc(g.kod) + '\')"' : '';
      if (ilk) {
        h += '<div class="og-siradaki"><div class="orta"><b>' + esc(g.ad) + (!g.zorunlu ? ' <span class="ist">(isteğe bağlı)</span>' : '') + '</b><small>' + esc(g.nerede) + '</small></div>' +
          (gst ? '<button type="button" class="og-goster"' + gst + '>Göster</button>' : '') + '</div>';
      } else {
        h += '<button type="button" class="og-satir"' + (gst || ' disabled') + '><span class="kutu"></span><span class="ad">' + esc(g.ad) + (!g.zorunlu ? ' <span class="ist">(isteğe bağlı)</span>' : '') + '</span>' + (gst ? '<span class="ok">›</span>' : '') + '</button>';
      }
    });
    h += '<div class="og-alt-satir">' + (n ? '<span>✓ ' + n + ' görev tamam</span>' : '<span>"Göster" seni oraya götürür.</span>') +
      '<button onclick="SO_OGRETICI.kartGizle()">Gizle</button></div></div>';
    return h;
  }
  function kartYerlestir() {
    css();   // 04.12.2026: kart stili yalnız tur açılınca ekleniyordu; kart stilsiz (karışık) görünüyordu.
    var dx = Dx(), yer = window.SO_ALT_MENU ? 'k_ben' : 'gundem';   // 10.12.2026 (Ercan): kart Hesabım sekmesinde
    if (window.SO_ALT_MENU && dx && dx.sekme === 'gundem' && !(dx.yigin && dx.yigin.length)) { yonlendirmeYerlestir(); return; }
    if (!dx || dx.sekme !== yer || (dx.yigin && dx.yigin.length)) return;
    var ic = document.getElementById('icerik'); if (!ic || !G.d || !G.d.aktif) { var e0 = document.getElementById('ogKart'); if (e0 && (!G.d || !G.d.aktif)) e0.remove(); return; }
    var capa = yer === 'k_ben' ? ic.querySelector('#amOgYer') : (ic.querySelector('#rhIlk') || ic.querySelector('#ymUlke') || ic.querySelector('.pa-kumbara') || ic.querySelector(':scope > .sahne'));
    var var_ = document.getElementById('ogKart');
    var html = kartHtml(G.d);
    if (!html) { if (var_) var_.remove(); return; }
    if (!var_) {
      var tmp = document.createElement('div'); tmp.innerHTML = html; var_ = tmp.firstChild;
      if (capa) capa.insertAdjacentElement('afterend', var_); else ic.insertBefore(var_, ic.firstChild);
      var_._ogHtml = html;
    } else {
      if (var_._ogHtml !== html) { var t2 = document.createElement('div'); t2.innerHTML = html; var y = t2.firstChild; y._ogHtml = html; var_.replaceWith(y); var_ = y; }
      if (capa && capa.nextElementSibling !== var_ && capa !== var_) capa.insertAdjacentElement('afterend', var_);
    }
  }
  // Gündem'de, öğrenme sürerken tek satırlık "Oyunu öğren" yönlendirmesi (kartın kendisi Hesabım'da)
  function yonlendirmeYerlestir() {
    var ic = document.getElementById('icerik'); if (!ic) return;
    var var_ = document.getElementById('ogYonlen');
    var bl = (G.d && G.d.aktif && !G.d.gizli && G.d.bolumler) || [];
    var sec = bl.filter(function (b) { return !b.odul_alindi; })[0];
    // 10.12.2026 (Ercan): Gündem'deki kısa yol kaldırıldı; "Oyunu öğren" yalnız Hesabım'da (alt menü açıkken)
    if (window.SO_ALT_MENU) sec = null;
    if (!sec) { if (var_) var_.remove(); return; }
    var gs = sec.gorevler || [], n = gs.filter(function (g) { return !!(g.tamam || G.yapilan[g.kod]); }).length;
    var html = '<button type="button" class="kart og-yonlen" id="ogYonlen" onclick="SO_OGRETICI.hesabimaGit()"><span class="og-y-ik">🎓</span><span class="og-y-o"><b>Oyunu öğren</b><small>Bölüm ' + (bl.indexOf(sec) + 1) + '/' + bl.length + ' · ' + esc(sec.ad) + ' · ' + n + '/' + gs.length + ' görev</small></span><span class="og-y-ok">Devam et ›</span></button>';
    if (var_ && var_._h === html) return;
    var t = document.createElement('div'); t.innerHTML = html; var yeni = t.firstChild; yeni._h = html;
    if (var_) var_.replaceWith(yeni);
    else { var capa = ic.querySelector('#rhIlk') || ic.querySelector('.pa-kumbara') || ic.querySelector('.so-sandik-giris'); if (capa) capa.insertAdjacentElement('afterend', yeni); else ic.insertBefore(yeni, ic.firstChild); }
  }
  function hesabimaGit() {
    var sa = typeof sekmeAc === 'function' ? sekmeAc : null; if (!sa) return;
    sa('k_ben');
    var dene = 0, t = setInterval(function () { var el = document.getElementById('ogKart'); if (el || ++dene > 30) { clearInterval(t); if (el) try { el.scrollIntoView({ block: 'start', behavior: azHareket() ? 'auto' : 'smooth' }); } catch (_) {} } }, 120);
  }
  function kartYenile() { try { kartYerlestir(); } catch (_) {} }
  async function odulAl(no, btn) {
    if (btn) btn.disabled = true;
    try {
      var r = await API.rpc('ogretici_odul_al', { p_bolum: no });
      bildir('Bölüm ödülün cüzdanına yattı: ' + tl(r && r.odul_tl) + (r && +r.kidem > 0 ? ' + ' + String(r.kidem).replace('.', ',') + ' kıdem' : ''));
      G.secili = null;
      await durumAl(true);
      try { if (typeof durumYenile === 'function') await durumYenile(); } catch (_) {}
      kartYenile();
      var yc = fn('yenidenCiz'); if (yc) { try { yc(); } catch (_) {} setTimeout(kartYenile, 900); }
    } catch (err) { bildir(hc((err && err.message) || String(err)), true); if (btn) btn.disabled = false; }
  }

  /* ------------------------------------------------------------------ Kurulum */
  function cizimSonrasi() {
    var dx = Dx(); if (!dx || !dx.durum || !dx.durum.profil) return;
    sarmala();
    if (!G.d && !G.okunuyor) durumAl().then(function () { kartYenile(); ziyaretKontrol(); });
    else { if (G.d && Date.now() - G.zaman > 60000 && dx.sekme === 'gundem') durumAl().then(kartYenile); kartYenile(); ziyaretKontrol(); }
    otoAna(); otoMenu();
  }
  function kur() {
    var app = document.getElementById('app'); if (!app) return;
    var z = 0;
    new MutationObserver(function () { if (z) return; z = requestAnimationFrame(function () { z = 0; try { cizimSonrasi(); } catch (_) {} }); }).observe(app, { childList: true, subtree: false });
    try { cizimSonrasi(); } catch (_) {}
  }

  window.SO_ISIK = { isikla: isikla, kapat: function () { isikKapat(false); }, acik: function () { return !!ISIK; } };
  window.SO_OGRETICI = {
    tur: function (ad) { return tur(ad || 'ana'); },
    turVar: function (k) { return !!(EKRAN_TUR[k] || TUR[k]); },
    ekranTuru: function (k) { var ad = EKRAN_TUR[k] || (TUR[k] ? k : null); return ad ? tur(ad) : Promise.resolve(false); },
    otoEkran: otoEkran,
    goster: goster,
    bolum: function (no) { G.secili = no; kartYenile(); },
    odulAl: odulAl,
    hesabimaGit: function () { hesabimaGit(); },
    kartGizle: function () { if (G.d) G.d.gizli = true; kartYenile(); if (typeof API !== 'undefined' && API && API.rpc) API.rpc('ogretici_isaretle', { p_kod: 'gizle' }).catch(function () {}); bildir('Kart gizlendi. ? › Nasıl yapılır? ya da Gündem\'den yeniden açabilirsin.'); },
    kartGoster: function () { if (G.d) G.d.gizli = false; kartYenile(); if (typeof API !== 'undefined' && API && API.rpc) API.rpc('ogretici_isaretle', { p_kod: 'goster' }).catch(function () {}); },
    durum: function () { return G.d; },
    yenile: function () { return durumAl(true).then(kartYenile); },
    _test: { bul: bul, ziyaret: ziyaret, TUR: TUR, GOSTER: GOSTER }
  };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', kur); else kur();
})();
