/* =====================================================================
   29.12.2026 · YAŞAYAN MEYDAN (Ercan: "Başlat")
   Ana ekrandaki şehir, oyunda o an ne oluyorsa onu gösterir. Bilgi: public.meydan_canli() (en çok 90 sn'de bir), D.durum.takvim.
   · Açık eylem → Meclis önünde kalabalık. Süren miting → alt bulvarda kürsü (perdede o partinin adı ve rengi).
     Açık sandık (genel, CB, yerel, ara seçim) → cam sandığın çevresinde kuyruk. Üçü ayrı yerdedir, birlikte görünebilir;
     sandık açıkken miting çizilmez (yerleri üst üste).
   · Yılbaşı: her yıl 31 Aralık 18.00 – 2 Ocak 07.00 arası, akşam saatlerinde karlı şehir. Gökyüzüne dokununca havai fişek.
     31 Aralık 23.00'ten sonra dev ekranda geri sayım, 00.00'da kutlama. Saat sunucu saatidir (simdi()).
   · Görseller docs/meydan/ (yalnız gerekince, Pages'ten). Gelmezse şehir bugünkü hâliyle kalır.
   · Pil: çizim saniyede en çok 30 kare; ekran gizliyken, aşağı kayınca ve 90 sn dokunulmayınca durur. Telefon yavaşsa azalır.
   · Kapatma: oyuncu Meydan'ın altından; herkes için Canlı Oyun Yönetimi › "Yaşayan Meydan" (kod meydan_canli).
   · Kural: Anıtkabir ve Atatürk anıtının üstüne hiçbir şey çizilmez, hiçbir partiye bağlanmaz.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_MEYDAN_CANLI) return;
  var UZAK = 'https://feniksklein.github.io/Se-im-Online/meydan/', SUR = '1';
  // parçanın resimdeki yeri: sol %, üst %, genişlik %
  var KIR = { eylem: [36, 41, 28], miting: [30, 62, 44], kar_miting: [30, 54, 44], kuyruk: [28, 55, 44] };
  var GOK = 96;   // yılbaşında üstte açılan gökyüzü (piksel)
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function Dx() { try { return typeof D !== 'undefined' ? D : null; } catch (_) { return null; } }
  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function an() { if (S.deneme) return S.deneme + (Date.now() - S.denemeBas); try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } }
  function az() { try { return matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } }
  var S = { kap: null, veri: { eylem: [], miting: [] }, zaman: 0, okunuyor: false, baz: '', olay: '', x: null, w: 0, h: 0, pad: 0, fis: [], par: [], kar: [], araba: [], isilti: [], son: 0, dok: 0, yavas: 0, seyrek: 1, sayBitti: 0 };
  var DUR = false; try { DUR = localStorage.getItem('so_meydan_dur') === '1'; } catch (_) {}
  function acik() { try { return !(window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.rev != null) || UZAKTAN.modulAcik('meydan_canli'); } catch (_) { return true; } }
  function hareket() { return acik() && !DUR && !az(); }
  function tr(t) { var d = new Date(t + 108e5); return { ay: d.getUTCMonth() + 1, gun: d.getUTCDate(), s: d.getUTCHours(), yil: d.getUTCFullYear() }; }   // Türkiye UTC+3
  function gece(t) { var s = tr(t).s; return s < 7 || s >= 18; }
  function yilbasi() { if (!acik()) return false; var z = tr(an()); return gece(an()) && ((z.ay === 12 && z.gun === 31 && z.s >= 18) || (z.ay === 1 && z.gun === 1) || (z.ay === 1 && z.gun === 2 && z.s < 7)); }
  function yilSonu() { var z = tr(an()); return Date.UTC(z.ay === 12 ? z.yil + 1 : z.yil, 0, 1) - 108e5; }
  function baz() { return yilbasi() && !(S.karYok && Date.now() - S.karYok < 6e5) ? 'kar' : gece(an()) ? 'aksam' : 'gun'; }
  function img(ad) { return UZAK + ad + '.webp?v=' + SUR; }

  /* ---------------------------------------------------------------- olaylar */
  var ULKE = { mv: 1, cb: 1, cb2: 1, bel: 1, mv_ara: 1, ara: 1, bel_ara: 1, erken: 1 };
  function sandik() { var d = Dx(), t = an(); return ((d && d.durum || {}).takvim || []).some(function (s) { return s.asama === 'oy' && ULKE[s.tur] && (!s.oy_bit || new Date(s.oy_bit).getTime() > t); }); }
  function mitingler() { var t = an(); return (S.veri.miting || []).filter(function (m) { return !m.bit || new Date(m.bit).getTime() > t; }); }
  function olaylar() { if (!acik()) return {}; var o = {}, e = S.veri.eylem || [], m = mitingler(); if (e.length) o.eylem = e; if (sandik()) o.kuyruk = 1; else if (m.length) o.miting = m; return o; }
  function tazele() {
    if (S.deneme && S.sabit) return;
    var api = typeof API !== 'undefined' ? API : null; if (!acik() || !api || !api.rpc || S.okunuyor || Date.now() - S.zaman < 90000) return;
    S.okunuyor = true;
    api.rpc('meydan_canli').then(function (v) { if (v && typeof v === 'object') S.veri = { eylem: Array.isArray(v.eylem) ? v.eylem : [], miting: Array.isArray(v.miting) ? v.miting : [] }; }, function () {}).then(function () { S.zaman = Date.now(); S.okunuyor = false; ciz(); });
  }

  /* ---------------------------------------------------------------- ekran */
  function stil() {
    if (document.getElementById('mdcStil')) return; var s = document.createElement('style'); s.id = 'mdcStil';
    s.textContent = ['.md-sahne>img.mdc{opacity:0;transition:opacity .9s;pointer-events:none}.md-sahne>img.mdc.on{opacity:1}.md-sahne>img.mdc.kir{inset:auto;height:auto}',
      '.md-kap.mdc-yb{background:linear-gradient(#0a1024,#1b2444 78%)}#mdcTuval{position:absolute;left:0;width:100%;pointer-events:none;z-index:1}#mdBina{z-index:2}',
      '#mdcLed{position:absolute;left:65.7%;top:47.15%;width:19.3%;height:3.5%;box-sizing:border-box;display:flex;flex-direction:column;justify-content:center;overflow:hidden;background:#9c1420;color:#fff;font-weight:800;line-height:1.1;pointer-events:none;font-variant-numeric:tabular-nums}#mdcLed[hidden]{display:none}#mdcLed i{font-style:normal;align-self:flex-start;background:#fff;color:#9c1420;border-radius:2px;font-weight:800;line-height:1.25}#mdcLed.y i{color:#14306e}#mdcLed.y{background:#14306e}',
      '#mdcPerde{position:absolute;display:grid;place-items:start center;padding-top:.12em;box-sizing:border-box;text-align:center;overflow:hidden;font-weight:800;line-height:1.05;pointer-events:none}',
      '.mdc-l{all:unset;box-sizing:border-box;position:absolute;z-index:3;transform:translate(-50%,-50%);height:44px;display:grid!important;place-items:center;cursor:pointer;max-width:47%;-webkit-tap-highlight-color:transparent}.mdc-l>span{display:flex;align-items:center;gap:7px;max-width:100%;box-sizing:border-box;height:30px;padding:0 11px 0 9px;border-radius:7px;background:#f3f4f6;color:#0b1026;font-weight:650;font-size:14.5px;line-height:30px;white-space:nowrap;box-shadow:0 3px 12px rgba(0,0,0,.4)}.mdc-l b{font-weight:650;overflow:hidden;text-overflow:ellipsis}.mdc-l i{flex:none;width:8px;height:8px;border-radius:50%;background:#d2362d;animation:mdcN 1.4s infinite}@keyframes mdcN{50%{opacity:.25}}.mdc-l:focus-visible{outline:2px solid #fff;outline-offset:2px}',
      '#mdcGok{all:unset;position:absolute;z-index:3;left:0;right:0;cursor:pointer;-webkit-tap-highlight-color:transparent}#mdcGok span{position:absolute;left:50%;top:32%;transform:translate(-50%,-50%);white-space:nowrap;font-size:15px;font-weight:600;color:#fff;text-shadow:0 1px 8px #000,0 0 2px #000;transition:opacity .4s}#mdcGok.at span{opacity:0}',
      '#mdcSay{position:absolute;z-index:3;left:0;right:0;text-align:center;font-weight:800;color:#fff;font-size:60px;line-height:.95;pointer-events:none;text-shadow:0 0 30px rgba(255,205,120,.95),0 2px 10px #000;font-variant-numeric:tabular-nums}#mdcSay small{display:block;font-size:16px;font-weight:650;line-height:1.1;margin-top:2px}',
      '@media (prefers-reduced-motion:reduce){.mdc-l i{animation:none}.md-sahne>img.mdc{transition:none}}'].join('\n');
    document.head.appendChild(s);
  }
  function resim(ad, kir) {
    var id = 'mdc_' + ad, e = document.getElementById(id); if (e) return e;
    e = new Image(); e.id = id; e.className = 'mdc' + (kir ? ' kir' : ''); e.alt = ''; e.decoding = 'async';
    if (kir) { e.style.left = kir[0] + '%'; e.style.top = kir[1] + '%'; e.style.width = kir[2] + '%'; }
    e.onload = function () { e._ok = 1; requestAnimationFrame(function () { requestAnimationFrame(goster); }); }; e.onerror = function () { e.remove(); if (ad === 'kar_ana' && window.SO_MEYDAN && document.querySelector('#icerik .md')) { S.karYok = Date.now(); SO_MEYDAN.ekran(); } };
    var sh = S.kap.querySelector('.md-sahne'), son = kir ? document.getElementById('mdcLed') : (sh.querySelector('img.mdc') || document.getElementById('mdcLed')); sh.insertBefore(e, son); e.src = img(ad); return e;
  }
  // Karlı şehir gelmeden karlı parçalar açılmaz; parça zemine göre seçilir.
  function goster() {
    if (!S.kap || !S.kap.isConnected) return; var b = S.baz, kar = document.getElementById('mdc_kar_ana'), hazir = b !== 'kar' || (kar && kar._ok);
    S.kap.querySelectorAll('img.mdc').forEach(function (e) { var ad = e.id.slice(4), on = !!(e._ok && hazir) && S.gerek.indexOf(ad) >= 0; e.classList.toggle('on', on); });
    var m = document.getElementById('mdc_' + b + '_miting'), p = document.getElementById('mdcPerde'); if (p) p.hidden = !(m && m.classList.contains('on')); if (p) p.style.display = p.hidden ? 'none' : '';
  }
  function kur(kap) {
    S.kap = kap; if (!kap || !acik()) return; stil(); S.dok = Date.now(); S.baz = ''; S.olay = ''; S.gerek = [];
    var sh = kap.querySelector('.md-sahne'), bn = document.getElementById('mdBina');
    var k = document.createElement('div'); k.innerHTML = '<div id="mdcLed" aria-hidden="true" hidden></div><div id="mdcPerde" aria-hidden="true" style="display:none" hidden></div><canvas id="mdcTuval" aria-hidden="true"></canvas>';
    while (k.firstChild) sh.insertBefore(k.firstChild, bn); var o = document.createElement('div'); o.id = 'mdcOlay'; sh.appendChild(o);
    S.x = document.getElementById('mdcTuval').getContext('2d');
    ciz(); bas();
  }
  function ekGok() { return baz() === 'kar' ? GOK : 0; }
  function olc() {
    var c = document.getElementById('mdcTuval'), kap = S.kap; if (!c || !kap) return; var sh = kap.querySelector('.md-sahne'), w = sh.clientWidth, h = Math.round(w * 2060 / 1014); if (!w) return;
    S.pad = parseFloat(kap.style.paddingTop) || 0; S.w = w; S.sh = h; S.h = h + S.pad; var d = Math.min(1.5, window.devicePixelRatio || 1);
    c.style.top = -S.pad + 'px'; c.style.height = S.h + 'px'; c.width = Math.round(w * d); c.height = Math.round(S.h * d); S.x.setTransform(d, 0, 0, d, 0, 0);
    var l = document.getElementById('mdcLed'); l.style.fontSize = w * .0235 + 'px'; l.style.paddingLeft = w * .015 + 'px'; var y = document.getElementById('mdcGok'); if (y) { y.style.top = -S.pad + 'px'; y.style.height = S.pad + h * .125 + 'px'; var u = document.getElementById('mdUst'), uh = u ? u.offsetHeight : 100; y.firstElementChild.style.top = uh + (S.pad + h * .125 - uh) * .3 + 'px'; }
    var a = P(-.68, 16.62, 1.0), b = P(.68, 16.62, .2), p = document.getElementById('mdcPerde'); p.style.left = a[0] + 'px'; p.style.top = a[1] - S.pad + 'px'; p.style.width = b[0] - a[0] + 'px'; p.style.height = b[1] - a[1] + 'px';
  }
  function etiket(k, x, y, ad, f, aria) { return '<button type="button" class="mdc-l" data-o="' + f + '" style="left:' + x + '%;top:' + y + '%" aria-label="' + esc(aria) + '"><span><i></i><b>' + esc(ad) + '</b></span></button>'; }
  function kisi(n) { return n > 0 ? n + ' kişi' : ''; }
  function uc() { return window.SO_M3D && SO_M3D.var() ? SO_M3D : null; }   // 3B şehir ekranda mı (meydan_3b.js)? Öyleyse resim parçaları inmez, olayları o çizer
  function ciz() {
    var kap = S.kap; if (!kap || !kap.isConnected) return; var o = olaylar(), b = baz(), yb = b === 'kar', yer = document.getElementById('mdcOlay'); if (!yer) return;
    var el = document.querySelector('.md-sahne>img:not(.mdc)');
    if (b !== S.baz) {
      if (S.baz && window.SO_MEYDAN && document.querySelector('#icerik .md')) { SO_MEYDAN.ekran(); return; }   // gün döndü ya da yılbaşı başladı: ekran baştan
      S.baz = b; kap.classList.toggle('mdc-yb', yb);
    }
    var gk = []; if (yb) gk.push('kar_ana'); ['kuyruk', 'miting', 'eylem'].forEach(function (k) { if (o[k] && !uc()) gk.push(b + '_' + k); }); S.gerek = gk; if (uc()) uc().olay(o);
    gk.forEach(function (ad) { var k = ad.split('_')[1]; resim(ad, k === 'ana' ? null : KIR[ad] || KIR[k]); });
    var h = '', e = o.eylem && o.eylem[0], m = o.miting && o.miting[0];
    if (yb) h += '<button type="button" id="mdcGok" aria-label="Havai fişek at"' + (S.atildi ? ' class="at"' : '') + '><span>Gökyüzüne dokun, havai fişek at</span></button>';
    if (e) h += etiket('eylem', 50, 59.8, o.eylem.length > 1 ? o.eylem.length + ' ilde eylem' : e.il + ' eylemi', 'eylem', e.il + ' ilinde eylem sürüyor, ' + kisi(e.n));
    if (m) h += etiket('miting', 50, 85.6, m.il + ' mitingi', 'miting', m.il + ' ilinde miting var, ' + kisi(m.n));
    if (yer._h !== h) { yer._h = h; yer.innerHTML = h; yer.onclick = tik; }
    var p = document.getElementById('mdcPerde'); if (m && p) { var rk = /^#[0-9a-f]{6}$/i.test(m.renk || '') ? m.renk : '#9c1420', ac = parseInt(rk.slice(1, 3), 16) * .3 + parseInt(rk.slice(3, 5), 16) * .59 + parseInt(rk.slice(5), 16) * .11 > 150, ad = String(m.kisa || 'Miting').slice(0, 12); p.style.background = rk; p.style.color = ac ? '#0b1026' : '#fff'; p.textContent = ad; p.style.fontSize = Math.max(8, Math.min(S.w ? S.w * .046 : 18, (S.w || 390) * .19 / Math.max(3, ad.length))) + 'px'; }
    goster(); olc(); led(o);
  }
  function led(o) {
    var l = document.getElementById('mdcLed'); if (!l) return; o = o || olaylar(); var e = o.eylem, m = o.miting, y = [], t = an();
    if (e) y.push(['EYLEM', e[0].il]); if (m) y.push(['MİTİNG', m[0].il]); if (o.kuyruk) y.push(['SEÇİM', 'Sandık açık']);
    if (yilbasi()) { var k = yilSonu() - t; if (k > 0 && k < 36e5) y = [['YENİ YILA', Math.floor(k / 6e4) + ':' + ('0' + Math.floor(k / 1e3) % 60).slice(-2)]]; else if (k > 0) y.push(['31 ARALIK', 'Mutlu yıllar']); else y.push(['MUTLU YILLAR', String(tr(t).yil)]); }
    var h = ''; if (y.length) { var x = y[Math.floor(t / 5000) % y.length]; h = '<i style="font-size:.66em;padding:0 .35em;margin-bottom:.2em">' + esc(x[0]) + '</i><span style="white-space:nowrap;font-size:' + Math.min(1.25, 10.5 / Math.max(6, x[1].length)).toFixed(2) + 'em">' + esc(x[1]) + '</span>'; l.classList.toggle('y', ['EYLEM', 'MİTİNG', 'SEÇİM'].indexOf(x[0]) < 0); }
    if (uc()) { uc().led(y.length ? y[Math.floor(t / 5000) % y.length] : null); l.hidden = true; return; } l.hidden = !h; if (l._h !== h) { l._h = h; l.innerHTML = h; }
  }
  function tik(ev) {
    var b = ev.target.closest('button'); if (!b) return; ev.stopPropagation(); S.dok = Date.now(); bas(); var ek = g('ekranAc');
    if (b.id === 'mdcGok') { var r = S.kap.getBoundingClientRect(), ust = document.getElementById('mdUst'), en = ust ? ust.offsetHeight * .35 : 0; S.atildi = 1; b.classList.add('at'); fisek(ev.clientX ? ev.clientX - r.left : S.w * (.2 + Math.random() * .6), Math.max(en, ev.clientY ? ev.clientY - r.top : S.pad * .5), 1.1); return; }
    var f = b.getAttribute('data-o'), m = mitingler()[0];
    if (f === 'miting' && m && g('mitingMeydanEkrani')) ek(function () { return mitingMeydanEkrani(m.id); });
    else if (f === 'eylem' && g('sokakHareketleriEkrani')) ek(function () { return sokakHareketleriEkrani(); });
  }

  /* ---------------------------------------------------------------- hareketler */
  // Şehrin çizildiği kameranın aynısı (gelistirici/meydan/sahne.py): dünya noktası → tuval
  var A = 25 * Math.PI / 180, sA = Math.sin(A), cA = Math.cos(A);
  function P(x, y, z) { var T = S.w * 1664 / 1014, f = T / 2 / Math.tan(21 * Math.PI / 180), d = y * cA + (10 - z) * sA, u = y * sA + (z - 10) * cA; return [S.w / 2 + f * x / d, S.pad + S.sh - T / 2 - f * u / d, f / d]; }
  function isik(x, X, Y, r, c, a) { if (!(r > .3) || !(a > .01)) return; var q = x.createRadialGradient(X, Y, 0, X, Y, r); q.addColorStop(0, 'rgba(' + c + ',' + a + ')'); q.addColorStop(.35, 'rgba(' + c + ',' + a * .35 + ')'); q.addColorStop(1, 'rgba(' + c + ',0)'); x.fillStyle = q; x.fillRect(X - r, Y - r, 2 * r, 2 * r); }
  function fisek(X, Y, b) { if (uc()) { if (S.w && S.h) uc().fisek(X / S.w, Y / S.h); return; } if (!hareket() || S.fis.length > 9 || S.par.length > 900) return; var y0 = S.pad + S.sh * .1; if (y0 < Y + 30) y0 = Y + 30; S.fis.push({ x: X, y: y0, h: Y, v: (y0 - Y) / .7, b: b || 1 }); }
  function kutla() { var ic = document.getElementById('icerik'); if (ic) ic.scrollTop = 0; S.dok = Date.now(); bas(); for (var i = 0; i < 12; i++) setTimeout(rast, i * 200); }
  function rast() { if (S.w) fisek(S.w * (Math.random() < .5 ? .06 + Math.random() * .3 : .64 + Math.random() * .3), S.pad * (.35 + Math.random() * .6), .75 + Math.random() * .5); }
  var REN = ['255,96,80', '255,204,96', '255,240,214', '122,180,255', '255,130,190'];
  function fisekCiz(x, dt) {
    x.globalCompositeOperation = 'lighter'; var W = S.w;
    S.fis = S.fis.filter(function (f) {
      f.y -= f.v * dt; f.v *= 1 - .3 * dt; isik(x, f.x, f.y, W * .012, '255,220,160', .9); if (f.y > f.h + 2) return true;
      var c = REN[Math.random() * 5 | 0], c2 = REN[Math.random() * 5 | 0], n = Math.round(56 / S.seyrek); for (var i = 0; i < n; i++) { var a = i / n * 6.283 + Math.random() * .1, h = W * (.13 + .08 * Math.random()) * f.b * (i % 3 ? 1 : .55); S.par.push({ x: f.x, y: f.y, a: Math.cos(a) * h, b: Math.sin(a) * h, o: 1, s: .6 + Math.random() * .35, c: i % 3 ? c : c2 }); } S.par.push({ fl: 1, x: f.x, y: f.y, o: 1 }); return false;
    });
    x.lineWidth = Math.max(1.1, W * .0032); x.lineCap = 'round';
    S.par = S.par.filter(function (q) {
      if (q.fl) { isik(x, q.x, q.y, W * .36, '255,220,170', .35 * q.o); q.o -= dt * 2.2; return q.o > 0; }
      var X = q.x, Y = q.y; q.x += q.a * dt * 2.1; q.y += q.b * dt * 2.1; q.a *= 1 - 1.75 * dt; q.b = q.b * (1 - 1.75 * dt) + W * .05 * dt; q.o -= dt * q.s; if (q.o <= 0) return false;
      x.strokeStyle = 'rgba(' + q.c + ',' + q.o + ')'; x.beginPath(); x.moveTo(X - (q.x - X) * 2, Y - (q.y - Y) * 2); x.lineTo(q.x, q.y); x.stroke(); return true;
    });
    x.globalCompositeOperation = 'source-over';
  }
  function kare(t, dt) {
    var x = S.x, W = S.w, H = S.h; if (!x || !W) return; x.clearRect(0, 0, W, H); var b = S.baz, gun = b === 'gun', on = function (k) { var e = document.getElementById('mdc_' + b + '_' + k); return !!(e && e.classList.contains('on')); }, ey = on('eylem'), mi = on('miting'), ku = on('kuyruk'), i, p, k, s, q;
    if (!S.araba.length) for (i = 0; i < 24; i++) S.araba.push({ l: [.22, .54, -.22, -.54][i % 4], y: 9 + Math.random() * 22, v: .7 + Math.random() * .5 });
    if (!S.isilti.length) for (i = 0; i < 90; i++) S.isilti.push([Math.random(), Math.random(), Math.random() * 6.28, 1 + Math.random() * 3]);
    S.araba.forEach(function (a) {
      var gi = a.l > 0; a.y += (gi ? 1 : -1) * a.v * dt * 1.6; if (a.y > 31) a.y = 9.3; if (a.y < 9.3) a.y = 31;
      if (Math.abs(a.y - 19.2) < 2.9 || (ey && a.y > 23) || (mi && a.y < 17.5) || (ku && a.y < 18) || (b === 'kar' && a.y > 13 && a.y < 17)) return; p = P(a.l, a.y, .04); k = p[2];
      x.fillStyle = gun ? (a.v > .95 ? '#eceff3' : '#23262d') : '#15171d'; x.fillRect(p[0] - k * .05, p[1] - k * .05, k * .1, k * .1);
      if (!gun) { x.globalCompositeOperation = 'lighter'; for (s = -1; s < 2; s += 2) isik(x, p[0] + s * .032 * k, p[1] + k * .01, k * (gi ? .055 : .1), gi ? '255,60,40' : '255,236,200', .85); x.globalCompositeOperation = 'source-over'; }
    });
    x.globalCompositeOperation = 'lighter';
    if (!gun && (ey || mi)) S.isilti.forEach(function (z, n) { if (Math.sin(t * z[3] + z[2]) < .55) return; var e = ey && (!mi || n % 2); p = P((z[0] - .5) * (e ? 1.4 : 1.9), e ? 24.2 + z[1] * 7.3 : 9.8 + z[1] * 5.6, .11); isik(x, p[0], p[1], p[2] * .075, '225,238,255', .85); });
    if (ey && !gun) for (s = -1; s < 2; s += 2) { q = Math.sin(t * 7 + s) > 0; p = P(s * .5 + (q ? .06 : -.06), 32.4, .17); isik(x, p[0], p[1], p[2] * .6, '60,110,255', q ? .8 : .35); }
    if (mi && !gun) for (i = 0; i < 4; i++) { s = i - 1.5; p = P(s * .44, 16.4, 1.2); var a = -Math.PI / 2 + s * .3 + Math.sin(t * .6 + i * 1.7) * .4, L = W * .42, gx = p[0] + Math.cos(a) * L, gy = p[1] + Math.sin(a) * L, r = x.createLinearGradient(p[0], p[1], gx, gy); r.addColorStop(0, 'rgba(255,238,210,.36)'); r.addColorStop(1, 'rgba(255,238,210,0)'); x.fillStyle = r; x.beginPath(); x.moveTo(p[0], p[1]); x.lineTo(p[0] + Math.cos(a - .055) * L, p[1] + Math.sin(a - .055) * L); x.lineTo(p[0] + Math.cos(a + .055) * L, p[1] + Math.sin(a + .055) * L); x.fill(); }
    var ka = document.getElementById('mdc_kar_ana');
    if (b === 'kar' && ka && ka.classList.contains('on')) {
      if (!mi) for (i = 0; i < 36; i++) { q = S.isilti[i]; p = P(.68 * (1 - q[0]) * (q[1] * 2 - 1), 14.7, .25 + q[0] * 1.85); isik(x, p[0], p[1], p[2] * .07 * Math.max(0, Math.sin(t * q[3] * 1.2 + q[2])), ['255,190,90', '255,90,70', '255,236,200'][i % 3], .9); }
      x.globalCompositeOperation = 'source-over';
      if (Math.random() < dt * (an() > yilSonu() && an() - yilSonu() < 6e4 ? 5 : .35)) rast();
      fisekCiz(x, dt); if (!S.kar.length) for (i = 0; i < 170; i++) S.kar.push({ x: Math.random(), y: Math.random(), z: .3 + Math.pow(Math.random(), 2), f: Math.random() * 6.28 });
      x.fillStyle = '#fff'; for (i = 0; i < S.kar.length; i += S.seyrek) { q = S.kar[i]; q.y += dt * (.035 + .05 * q.z); q.x += Math.sin(t * .7 + q.f) * .0004; if (q.y > 1) { q.y = 0; q.x = Math.random(); } x.globalAlpha = .3 + .4 * q.z; x.beginPath(); x.arc(q.x * W, q.y * H, Math.max(.7, q.z * W * .005), 0, 7); x.fill(); } x.globalAlpha = 1;
    }
    x.globalCompositeOperation = 'source-over';
  }
  function gorunur() { return S.kap && S.kap.isConnected && !document.hidden && !S.kap.classList.contains('gir'); }
  function calis() { return gorunur() && !uc() && hareket() && (Date.now() - S.dok < 90000 || geriSayim()); }
  function geriSayim() { if (!yilbasi()) return false; var k = yilSonu() - an(); return k < 12e3 && k > -6e4; }
  function say() {   // 31 Aralık 23.59.50: gökyüzünde geri sayım
    var e = document.getElementById('mdcSay'), k = yilbasi() ? yilSonu() - an() : 1e9, h = k > 0 && k <= 1e4 ? String(Math.ceil(k / 1e3)) : k <= 0 && k > -2e4 ? tr(an()).yil + '<small>Yeni yılın kutlu olsun</small>' : '';
    if (!h) { if (e) e.remove(); return; } if (!e) { e = document.createElement('div'); e.id = 'mdcSay'; e.setAttribute('role', 'status'); S.kap.appendChild(e); var u = document.getElementById('mdUst'); e.style.top = (u ? u.offsetHeight : 100) + 6 + 'px'; var b = document.getElementById('mdcGok'); if (b) b.classList.add('at'); }
    if (e._h !== h) { e._h = h; e.innerHTML = h; }
  }
  function dongu(t) {
    S.raf = 0; if (!calis()) { if (S.x && S.w && !hareket()) S.x.clearRect(0, 0, S.w, S.h); return; } S.raf = requestAnimationFrame(dongu); var g1 = t - S.son; if (g1 < 31) return; S.son = t; var c0 = performance.now();
    if (!document.getElementById('app').classList.contains('asagi') || document.getElementById('icerik').scrollTop < S.h * .75) kare(t / 1000, Math.min(.06, g1 / 1000));
    var c = performance.now() - c0; S.yavas = S.yavas * .95 + (c > 14 || g1 > 90 ? 1 : 0) * .05; if (S.yavas > .5 && S.seyrek < 3) { S.seyrek++; S.yavas = 0; } else if (S.yavas > .7 && S.seyrek === 3) { S.dok = 0; }   // telefon yetişemiyor: seyrelt, olmazsa durdur
  }
  function bas() { if (!S.raf && calis()) { S.son = performance.now(); S.raf = requestAnimationFrame(dongu); } }
  setInterval(function () { if (!gorunur()) return; led(); say(); bas(); if (Date.now() - (S.t30 || 0) > 15000) { S.t30 = Date.now(); tazele(); ciz(); } }, 1000);
  document.addEventListener('visibilitychange', function () { if (!document.hidden && gorunur()) { S.dok = Date.now(); tazele(); bas(); } });
  document.addEventListener('touchstart', function () { S.dok = Date.now(); if (gorunur()) bas(); }, { passive: true }); document.addEventListener('mousemove', function () { S.dok = Date.now(); if (gorunur()) bas(); }, { passive: true });

  function ayarDugmesi(ok) { return acik() ? '<button type="button" class="md-dz" data-md-x="hareket" id="mdcAyar" aria-pressed="' + !DUR + '"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3v3M12 18v3M3 12h3M18 12h3M5.600 5.600l2.100 2.100M16.300 16.300l2.100 2.100M5.600 18.400l2.100-2.100M16.300 7.700l2.100-2.100"/></svg><span>' + yazi() + '</span></button>' : ''; }
  function yazi() { return DUR ? 'Şehirdeki hareketleri aç' : 'Şehirdeki hareketleri kapat'; }
  function hareketDegis() { DUR = !DUR; try { localStorage.setItem('so_meydan_dur', DUR ? '1' : '0'); } catch (_) {} var b = document.querySelector('#mdcAyar span'); if (b) b.textContent = yazi(); S.dok = Date.now(); bas(); if (DUR && S.x) S.x.clearRect(0, 0, S.w, S.h); var t = g('toast'); if (t) t(DUR ? 'Şehirdeki hareketler kapandı.' : 'Şehirdeki hareketler açıldı.'); }
  window.SO_MEYDAN_CANLI = { kur: kur, olc: olc, tazele: tazele, ekGok: ekGok, yilbasi: function () { return baz() === 'kar'; }, kutla: kutla, ciz: ciz, baz: baz, geriSayim: geriSayim, sus: function () { if (S.x && S.w) S.x.clearRect(0, 0, S.w, S.h); }, olaylar: olaylar, ayarDugmesi: ayarDugmesi, hareketDegis: hareketDegis, durum: S,
    _deneme: function (t, veri) { S.deneme = t ? new Date(t).getTime() : 0; S.denemeBas = Date.now(); S.sabit = !!veri; if (veri) S.veri = veri; S.baz = ''; } };   // yalnız test
})();
