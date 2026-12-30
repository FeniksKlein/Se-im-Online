/* =====================================================================
   29.12.2026 · MECLİS SALONU (Ercan: "Başla" — 600 koltuk, gerçek vekiller, canlı oylama)
   Üç boyutlu Genel Kurul salonu. Her koltuk gerçek bir milletvekilidir.
   · Salon ekranı (meclisSalonuAc): süren kanun oylamaları, koltuk koltuk canlı oy, salondan oy verme, "baştan izle" ve sonuç.
     Bilgi: public.meclis_salonu() (10 sn'de bir, değişmediyse kısa yanıt) + gk_salon_harita (kim hangi partide, 2 dk'da bir).
   · Genel Kurul sohbet ekranındaki çizim de bu salon olur (gkTak/gkVer). Görsel gelmezse eski çizim kalır.
   · Koltuklar parti parti soldan sağa dizilir (gk_salon_harita sırası). Parmağını koltuklarda gezdiren büyüteçle bakar.
   · ANAYASA OYLAMASI GİZLİDİR: sunucu koltuk bilgisini hiç göndermez, ekranda yalnız toplam sayılar görünür.
   · Koltuk yerleri SG'den hesaplanır (gelistirici/meclis/salon.py çıktısı); resim değişirse SG de değişmeli.
   · Çizim yalnız bir şey değişince çalışır, boşta pil yemez.
   · Kapatma: Canlı Oyun Yönetimi › "Meclis Salonu" (kod meclis_salonu).
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_MECLIS_SALONU) return;
  var UZAK = 'https://feniksklein.github.io/Se-im-Online/meclis/', SUR = '1';
  var SG = /*SG*/{"m":[1.16378,0.312348,-0.390434,20.4588,0.0,-0.875824,-1.358,16.2171,0.0,0.624695,-0.780869,40.9175],"n":[2,3,3,4,4,5,5,5,6,6,7,7,8,8,9,9,9],"s0":3.7,"adim":0.76,"yay":2.129301687433082,"ara":0.62,"oran":0.7595286054648757,"e":[[0.25486,0.09874],[0.36888,0.09874],[0.37449,0.16901],[0.26536,0.16901],[0.63112,0.09874],[0.74515,0.09874],[0.73464,0.16901],[0.62551,0.16901]],"kursu":[0.5,0.33763],"divan":[0.5,0.21456]}/*SG*/;
  var R = { k: '#2fbf71', r: '#e5484d', c: '#f2b33d', yok: '#56618a', bos: '#4a342b' }, AD = { k: 'Kabul', r: 'Ret', c: 'Çekimser' }, TAM = { k: 'kabul', r: 'ret', c: 'cekimser' };
  var ORAN = SG.oran, BUY = 3.6;

  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } }
  function az() { try { return matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } }
  function acik() { try { return !(window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.rev != null) || UZAKTAN.modulAcik('meclis_salonu'); } catch (_) { return true; } }
  function rpc(ad, a) { return API.rpc(ad, a); }
  function img(ad) { return UZAK + ad + '.webp?v=' + SUR; }
  function bildir(m, k) { try { toast(m, k); } catch (_) {} }
  function hata(e) { try { return hataCevir(e.message); } catch (_) { return (e && e.message) || 'Bağlantı kurulamadı.'; } }
  function rgb(h) { h = String(h || '').replace('#', ''); if (h.length === 3) h = h.replace(/./g, '$&$&'); var n = parseInt(h, 16); return h.length === 6 && !isNaN(n) ? [n >> 16, n >> 8 & 255, n & 255] : [142, 151, 181]; }
  // Koyu parti renkleri loş salonda kaybolmasın: gerekince açılır, tonu değişmez.
  function canli(h) { var c = rgb(h), p = .3 * c[0] + .59 * c[1] + .11 * c[2]; if (p >= 80) return c; var t = (80 - p) / (255 - p); return c.map(function (v) { return Math.round(v + (255 - v) * t); }); }

  /* ---------------------------------------------------------------- koltuk yerleri */
  var KOL = null;
  function nokta(x, y, z) { var m = SG.m, w = m[8] * x + m[9] * y + m[10] * z + m[11]; return [(m[0] * x + m[1] * y + m[2] * z + m[3]) / w, (m[4] * x + m[5] * y + m[6] * z + m[7]) / w]; }
  function kabuk(p) {   // dış çerçeve (monoton zincir)
    p.sort(function (a, b) { return a[0] - b[0] || a[1] - b[1]; });
    var yar = function (L) { var o = []; L.forEach(function (q) { while (o.length > 1) { var a = o[o.length - 2], b = o[o.length - 1]; if ((b[0] - a[0]) * (q[1] - a[1]) - (b[1] - a[1]) * (q[0] - a[0]) <= 0) o.pop(); else break; } o.push(q); }); o.pop(); return o; };
    return yar(p).concat(yar(p.slice().reverse()));
  }
  function koltuklar() {
    if (KOL) return KOL; KOL = [];
    for (var k = 0; k < SG.n.length; k++) {
      var r = SG.s0 + k * SG.adim, blok = SG.yay / 6, pay = SG.ara / r, w = (blok - pay) / SG.n[k], z = .02 + k * .155, g = Math.min(.6, r * w * .9) / 2;
      for (var b = 0; b < 6; b++) for (var j = 0; j < SG.n[k]; j++) {
        var a = -SG.yay / 2 + b * blok + pay / 2 + (j + .5) * w, s = Math.sin(a), c = Math.cos(a);
        var parca = function (L) { var P = []; [-1, 1].forEach(function (u) { L.forEach(function (q) { P.push(nokta((r + q[0]) * s + u * g * c, -(r + q[0]) * c + u * g * s, z + q[1])); }); }); return kabuk(P); };
        var m = nokta((r + .2) * s, -(r + .2) * c, z + .5);
        KOL.push({ a: a, r: r, k: k, p: parca([[-.09, .2], [-.09, .32], [.23, .75], [.36, .75], [.36, .2]]), otur: parca([[-.09, .19], [-.09, .325], [.29, .19], [.29, .325]]), sirt: parca([[.225, .23], [.225, .755], [.36, .23], [.36, .755]]), x: m[0], y: m[1], uzak: SG.m[8] * (r + .2) * s - SG.m[9] * (r + .2) * c + SG.m[10] * z });
      }
    }
    KOL.sort(function (x, y) { return x.a - y.a || x.r - y.r; });
    KOL.cizim = KOL.map(function (_, i) { return i; }).sort(function (x, y) { return KOL[y].uzak - KOL[x].uzak; });   // uzaktan yakına
    return KOL;
  }

  /* 30.12.2026 (öneri 37): grup başkanvekilleri partilerinin en ön sırasında, bloğun ortasında oturur. Partilerin yeri değişmez. */
  function sirala(H) {
    var V = H && H.vekiller; if (!V || H._sira || V.length > koltuklar().length || !V.some(function (v) { return v.g; })) return H; H._sira = 1;
    var K = koltuklar(), Y = [], b = 0;
    while (b < V.length) {
      var p = V[b].p || 0, s = b; while (s < V.length && (V[s].p || 0) === p) s++;
      var orta = (K[b].a + K[s - 1].a) / 2, yer = []; for (var i = b; i < s; i++) yer.push(i);
      yer.sort(function (x, y) { return K[x].k - K[y].k || Math.abs(K[x].a - orta) - Math.abs(K[y].a - orta); });
      var blok = V.slice(b, s), on = blok.filter(function (v) { return v.g; }), ark = blok.filter(function (v) { return !v.g; }), al = yer.slice(0, on.length);
      on.forEach(function (v, j) { Y[al[j]] = v; }); for (i = b; i < s; i++) if (!Y[i]) Y[i] = ark.shift();
      b = s;
    }
    H.vekiller = Y; return H;
  }

  /* ---------------------------------------------------------------- resimler */
  var RS = { salon: null, koltuk: null, soz: null };
  function resimler() {
    if (RS.soz) return RS.soz;
    return RS.soz = Promise.all(['salon', 'koltuk'].map(function (ad) {
      return new Promise(function (ok, no) { var i = new Image(); i.onload = function () { RS[ad] = i; ok(); }; i.onerror = no; i.src = img(ad); });
    })).then(function () { return true; }, function () { RS.soz = null; return false; });
  }

  /* ---------------------------------------------------------------- sahne (salon resmi + koltuk rengi + büyüteç) */
  function Sahne(kok, o) {
    this.o = o || {}; this.V = []; this.P = {}; this.hed = []; this.ren = []; this.bas = []; this.sec = -1; this.ben = -1; this.kon = -1; this.isik = []; this.ek = null; this.yer = {};
    kok.innerHTML = '<div class="msl-sahne"><div class="msl-kare" style="aspect-ratio:1/' + ORAN + '"><canvas class="msl-a" role="img" aria-label="Genel Kurul salonu; her koltuk bir milletvekili"></canvas><canvas class="msl-b" aria-hidden="true"></canvas>' +
      '<div class="msl-karar" hidden><img src="' + img('tokmak') + '" alt="" onerror="this.remove()"><b></b><small></small></div></div><div class="msl-kisi" aria-live="polite"></div></div>';
    this.kok = kok; this.kare = kok.querySelector('.msl-kare'); this.a = kok.querySelector('.msl-a'); this.b = kok.querySelector('.msl-b'); this.kisi = kok.querySelector('.msl-kisi');
    this.r = document.createElement('canvas'); this.dokun(); this.kisiYaz();
    var t = this; if (window.ResizeObserver) { this.ro = new ResizeObserver(function () { t.boyut(); }); this.ro.observe(this.kare); }
  }
  var SP = Sahne.prototype;
  SP.var_ = function () { return this.kare.isConnected; };
  SP.boyut = function () {
    var w = this.kare.clientWidth; if (!w || !RS.salon) return;
    var d = Math.min(3, window.devicePixelRatio || 1), W = Math.min(1500, Math.round(w * d)), H = Math.round(W * ORAN);
    if (this.W === W && this.w === w) return;
    this.w = w; this.h = w * ORAN; this.W = W; this.H = H; this.d = W / w;
    [this.a, this.b, this.r].forEach(function (c) { c.width = W; c.height = H; });
    this.kirli = true; this.iste();
  };
  // v: { vekiller, partiler, renk(i, vekil) → '#..'|null, ben: mk, konusan: mk, ekran: [[yazı, renk], [yazı, renk]], durum(vekil) → kısa yazı }
  SP.ver = function (v) {
    var t = this; this.v = v; this.V = v.vekiller || []; this.P = {}; (v.partiler || []).forEach(function (p) { t.P[p.id == null ? 0 : p.id] = p; });
    this.ben = v.ben == null ? -1 : this.V.findIndex(function (x) { return x.m === v.ben; });
    this.kon = v.konusan == null ? -1 : this.V.findIndex(function (x) { return x.m === v.konusan; });
    this.ek = v.ekran || null; var K = koltuklar(), s = performance.now(), ilk = !this.ren.length, dur = az();
    for (var i = 0; i < K.length; i++) {
      var h = v.renk(i, this.V[i]) || R.bos, c = this.hedH && this.hedH[i] === h ? this.hed[i] : canli(h);
      if (ilk) { this.ren[i] = dur ? c.slice() : rgb(R.bos); this.bas[i] = 0; }
      if (!this.hed[i] || this.hed[i] !== c) { this.hed[i] = c; this.bas[i] = v.ani || dur ? 0 : s + (ilk || v.dalga ? 60 + 620 * Math.hypot(K[i].x - .5, (K[i].y - .4) * ORAN) : 0); }
      (this.hedH = this.hedH || [])[i] = h;
    }
    this.kirli = true; this.kisiYaz(); this.iste();
  };
  SP.parla = function (mk, h) { var i = this.V.findIndex(function (x) { return x.m === mk; }); if (i >= 0 && !az()) { this.isik.push({ i: i, h: h, t: performance.now() }); if (this.isik.length > 24) this.isik.shift(); this.iste(); } };
  SP.iste = function () { var t = this; if (this.raf) return; this.raf = requestAnimationFrame(function (n) { t.raf = 0; t.kareCiz(n); }); };
  SP.kareCiz = function (n) {
    if (!this.var_()) { if (this.ro) this.ro.disconnect(); return; }
    if (!this.W) { this.boyut(); if (!this.W) return; }
    if (n - (this.sonK || 0) < 30) { this.iste(); return; } this.sonK = n;
    var suren = false, i, d;
    for (i = 0; i < this.hed.length; i++) {
      var h = this.hed[i], c = this.ren[i]; if (c[0] === h[0] && c[1] === h[1] && c[2] === h[2]) continue;
      if (n < this.bas[i]) { suren = true; continue; }
      d = az() || !this.bas[i] ? 1 : .34; for (var q = 0; q < 3; q++) { c[q] += (h[q] - c[q]) * d; if (Math.abs(h[q] - c[q]) < 3) c[q] = h[q]; } this.kirli = true; suren = true;
    }
    if (this.kirli) { this.koltukCiz(); this.kirli = false; }
    if (this.ustCiz(n)) suren = true;
    if (suren) this.iste();
  };
  SP.koltukCiz = function () {
    var K = koltuklar(), r = this.r.getContext('2d'), W = this.W, H = this.H, t = this;
    r.globalCompositeOperation = 'source-over'; r.clearRect(0, 0, W, H);
    K.cizim.forEach(function (i) { var c = t.ren[i] || rgb(R.bos); r.fillStyle = 'rgb(' + (c[0] | 0) + ',' + (c[1] | 0) + ',' + (c[2] | 0) + ')'; [K[i].otur, K[i].sirt].forEach(function (p) { r.beginPath(); for (var j = 0; j < p.length; j++) r[j ? 'lineTo' : 'moveTo'](p[j][0] * W, p[j][1] * H); r.fill(); }); });
    r.globalCompositeOperation = 'multiply'; r.drawImage(RS.koltuk, 0, 0, W, H);        // ışık ve gölge
    r.globalCompositeOperation = 'destination-in'; r.drawImage(RS.koltuk, 0, 0, W, H);  // yalnız koltukların üstü
    var a = this.a.getContext('2d'); a.drawImage(RS.salon, 0, 0, W, H); a.drawImage(this.r, 0, 0);
  };
  SP.halka = function (c, i, h, kalin, buyu) { var K = koltuklar()[i], W = this.W, H = this.H, m = [K.x * W, K.y * H]; c.beginPath(); K.p.forEach(function (q, j) { var x = m[0] + (q[0] * W - m[0]) * buyu, y = m[1] + (q[1] * H - m[1]) * buyu; c[j ? 'lineTo' : 'moveTo'](x, y); }); c.closePath(); c.strokeStyle = h; c.lineWidth = kalin; c.lineJoin = 'round'; c.stroke(); };
  SP.ustCiz = function (n) {
    var c = this.b.getContext('2d'), W = this.W, H = this.H, d = this.d, K = koltuklar(), suren = false, t = this; c.clearRect(0, 0, W, H);
    if (this.ek) this.ek.forEach(function (e, i) {
      if (!e) return; var q = SG.e.slice(i * 4, i * 4 + 4), x0 = Math.max(q[0][0], q[3][0]) * W, x1 = Math.min(q[1][0], q[2][0]) * W, y0 = q[0][1] * H, y1 = q[2][1] * H, yk = y1 - y0;
      c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = e[1]; c.shadowColor = e[1]; c.shadowBlur = 7 * d; c.font = '800 ' + Math.round(yk * .8) + 'px Inter,system-ui,sans-serif'; c.fillText(e[0], (x0 + x1) / 2, (y0 + y1) / 2 + yk * .04, x1 - x0); c.shadowBlur = 0;
    });
    this.isik = this.isik.filter(function (s) { var z = (n - s.t) / 1100; if (z >= 1) return false; suren = true; var k = K[s.i]; c.globalAlpha = 1 - z; c.strokeStyle = s.h; c.lineWidth = 2.4 * d; c.beginPath(); c.arc(k.x * W, k.y * H, (4 + 24 * Math.sqrt(z)) * d, 0, 7); c.stroke(); c.globalAlpha = 1; return true; });
    for (var gi = 0; gi < this.V.length; gi++) if (this.V[gi] && this.V[gi].g) this.halka(c, gi, '#F2B33D', 1.7 * d, 1.45);
    if (this.kon >= 0) { this.halka(c, this.kon, '#ffd76a', 2 * d, 1.7); }
    if (this.ben >= 0) {
      this.halka(c, this.ben, '#fff', 1.8 * d, 1.55); var kb = K[this.ben], gz = this.benT ? (n - this.benT) / 2400 : 1;
      if (gz < 1) { suren = true; var f = gz * 3 % 1; c.globalAlpha = 1 - f; c.strokeStyle = '#fff'; c.lineWidth = 2 * d; c.beginPath(); c.arc(kb.x * W, kb.y * H, (5 + 20 * f) * d, 0, 7); c.stroke(); c.globalAlpha = 1; }
      if (this.sec < 0) { var bx = Math.min(W - 26 * d, Math.max(26 * d, kb.x * W)), by = kb.y * H + 17 * d; c.font = '800 ' + 11 * d + 'px Inter,system-ui,sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillStyle = '#fff'; c.beginPath(); if (c.roundRect) c.roundRect(bx - 16 * d, by - 8 * d, 32 * d, 16 * d, 8 * d); else c.rect(bx - 16 * d, by - 8 * d, 32 * d, 16 * d); c.fill(); c.fillStyle = '#10162b'; c.fillText('Sen', bx, by + .5 * d); }
    }
    if (this.sec >= 0) this.buyutec(c);
    return suren;
  };
  SP.buyutec = function (c) {
    var k = koltuklar()[this.sec], W = this.W, H = this.H, d = this.d, r = 60 * d, x = k.x * W, y = k.y * H, cx = Math.min(W - r - 6 * d, Math.max(r + 6 * d, x)), cy = y - r - 30 * d;
    if (cy < r + 5 * d) { cy = r + 5 * d; if (cy + r > y - 14 * d) cx = x < W / 2 ? Math.min(W - r - 6 * d, x + r + 34 * d) : Math.max(r + 6 * d, x - r - 34 * d); }
    c.save(); c.beginPath(); c.arc(cx, cy, r, 0, 7); c.fillStyle = '#0b1022'; c.shadowColor = 'rgba(0,0,0,.7)'; c.shadowBlur = 14 * d; c.fill(); c.shadowBlur = 0; c.clip();
    c.translate(cx, cy); c.scale(BUY, BUY); c.translate(-x, -y);
    c.imageSmoothingQuality = 'high'; c.drawImage(RS.salon, 0, 0, W, H); c.drawImage(this.r, 0, 0);
    this.halka(c, this.sec, '#fff', 1.1 * d, 1.12); c.restore();
    c.beginPath(); c.arc(cx, cy, r, 0, 7); c.strokeStyle = '#e3c06e'; c.lineWidth = 2.5 * d; c.stroke();
    this.halka(c, this.sec, '#fff', 1.6 * d, 1.5);
  };
  SP.enYakin = function (px, py) { var K = koltuklar(), e = -1, m = 1e9; for (var i = 0; i < K.length; i++) { var x = (K[i].x - px) * this.w, y = (K[i].y - py) * this.h, q = x * x + y * y; if (q < m) { m = q; e = i; } } return m < 30 * 30 ? e : -1; };
  SP.dokun = function () {
    var t = this, el = this.kare, bas = null, tut = 0;
    var yer = function (ev) { var k = el.getBoundingClientRect(); return [(ev.clientX - k.left) / k.width, (ev.clientY - k.top) / k.height]; };
    var sec = function (ev) { var p = yer(ev); t.secim(t.enYakin(p[0], p[1])); };
    el.addEventListener('pointerdown', function (ev) { if (!t.W) return; bas = { x: ev.clientX, y: ev.clientY, gez: ev.pointerType === 'mouse' }; clearTimeout(tut); tut = setTimeout(function () { if (bas) { bas.gez = true; sec(ev); } }, 220); });
    el.addEventListener('pointermove', function (ev) { if (!bas) return; var dx = Math.abs(ev.clientX - bas.x), dy = Math.abs(ev.clientY - bas.y); if (!bas.gez && dx > 8 && dx > dy) bas.gez = true; if (bas.gez) sec(ev); });
    el.addEventListener('pointerup', function (ev) { clearTimeout(tut); if (bas && (bas.gez || Math.hypot(ev.clientX - bas.x, ev.clientY - bas.y) < 12)) sec(ev); bas = null; });
    el.addEventListener('pointercancel', function () { clearTimeout(tut); bas = null; });
    el.addEventListener('touchmove', function (ev) { if (bas && bas.gez && ev.cancelable) ev.preventDefault(); }, { passive: false });   // koltuk gezerken sayfa kaymasın
    this.kisi.addEventListener('click', function (ev) { var b = ev.target.closest('[data-kad]'); if (b && typeof oyuncuKart === 'function') oyuncuKart(b.getAttribute('data-kad')); else if (ev.target.closest('[data-ben]')) t.benGoster(); });
  };
  SP.benGoster = function () { if (this.ben >= 0) this.secim(this.ben); };
  SP.secim = function (i) { if (i === this.sec) return; this.sec = i; this.not_ = null; this.kisiYaz(); this.iste(); };
  SP.notYaz = function (h) { if (this.sec >= 0) return; this.not_ = h; this.kisiYaz(); };
  SP.kisiYaz = function () {
    var h, i = this.sec, v = this.V[i], k = koltuklar()[i];
    if (i >= 0 && v) {
      var p = this.P[v.p == null ? 0 : v.p] || {}, d = this.v && this.v.durum ? this.v.durum(v) : null;
      h = (typeof portre === 'function' ? '<span class="msl-foto">' + portre(v.k, p.renk || '#8E97B5', 44) + '</span>' : '') + '<span class="msl-kim"><b>' + esc(v.a || v.k) + (i === this.ben ? ' <em>Sen</em>' : '') + '</b><small><i style="background:' + esc(p.renk || '#8E97B5') + '"></i>' + esc(p.kisa || 'Bağımsız') + (v.i ? ' · ' + esc(v.i) : '') + (v.g ? ' · Grup başkanvekili' : '') + '</small></span>' +
        (d ? '<span class="msl-oy" style="--c:' + d[1] + '">' + esc(d[0]) + '</span>' : '') + '<button type="button" class="msl-git" data-kad="' + esc(v.k) + '">Kartı aç</button>';
    } else if (i >= 0) h = '<span class="msl-kim"><b>Boş koltuk</b><small>Bu sandalyede şu an milletvekili yok.</small></span>';
    else if (this.not_) h = this.not_;
    else h = '<span class="msl-kim"><small>Parmağını koltukların üstünde gezdir, kimin oturduğunu gör.</small></span>' + (this.ben >= 0 ? '<button type="button" class="msl-git" data-ben="1">Koltuğum</button>' : '');
    if (h === this.kH) return; this.kH = h; this.kisi.innerHTML = h;
    if (typeof portreleriTazele === 'function' && i >= 0 && v) { try { portreleriTazele(this.kisi); } catch (_) {} }
  };
  SP.karar = function (kabul, alt) {
    var el = this.kok.querySelector('.msl-karar'), t = this; this.secim(-1); el.className = 'msl-karar ' + (kabul ? 'k' : 'r'); el.querySelector('b').textContent = kabul ? 'KABUL EDİLDİ' : 'REDDEDİLDİ'; el.querySelector('small').textContent = alt || ''; el.hidden = false; void el.offsetWidth; el.classList.add('on');
    clearTimeout(this.kT); this.kT = setTimeout(function () { el.classList.remove('on'); setTimeout(function () { if (!el.classList.contains('on')) el.hidden = true; }, 350); }, 4200); ses('tokmak');
  };
  function ses(t) { try { if (typeof window.tbmmSes === 'function') window.tbmmSes(t); } catch (_) {} }

  /* ---------------------------------------------------------------- stil */
  function stil() {
    if (document.getElementById('mslStil')) return; var s = document.createElement('style'); s.id = 'mslStil';
    s.textContent = [
      '.msl-kare{position:relative;width:100%;overflow:hidden;background:#0b1022;touch-action:pan-y;cursor:pointer;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none}.msl-kare canvas{position:absolute;inset:0;width:100%;height:100%;display:block;pointer-events:none}',
      '.msl-kisi{display:flex;align-items:center;gap:10px;min-height:64px;padding:8px 14px;box-sizing:border-box;background:#0b1022;color:#eef1fb}.msl-foto{flex:none;display:block;width:44px;height:44px}.msl-kim{flex:1;min-width:0}.msl-kim b{display:block;font-size:16px;line-height:1.25;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.msl-kim em{font-style:normal;font-size:12px;font-weight:800;background:#fff;color:#10162b;border-radius:8px;padding:1px 7px;margin-left:4px;vertical-align:1px}',
      '.msl-kim small{display:block;font-size:13.5px;line-height:1.35;color:#b9c1dc;margin-top:1px}.msl-kim small:has(i){overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.msl-kim small i{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px}.msl-oy{flex:none;font-size:13.5px;font-weight:800;color:var(--c)}',
      '.msl-git{all:unset;box-sizing:border-box;flex:none;min-height:44px;display:grid;place-items:center;padding:0 12px;border-radius:12px;background:#1c2548;color:#f1d48a;font-size:14px;font-weight:700;cursor:pointer;-webkit-tap-highlight-color:transparent}.msl-git:focus-visible,.msl button:focus-visible,.msl-kapi:focus-visible{outline:2px solid #f1d48a;outline-offset:2px}',
      '.msl-karar{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;background:radial-gradient(circle at 50% 55%,rgba(6,9,22,.86),rgba(6,9,22,.5) 70%,transparent);opacity:0;transition:opacity .3s;pointer-events:none;text-align:center;color:#fff}.msl-karar[hidden]{display:none}.msl-karar.on{opacity:1}',
      '.msl-karar img{width:112px;height:auto;transform-origin:85% 85%;transform:rotate(38deg)}.msl-karar.on img{animation:mslTok 1.25s cubic-bezier(.5,0,.9,.6) .1s both}.msl-karar b{font-size:30px;font-weight:900;letter-spacing:.02em;line-height:1.1;margin-top:4px}.msl-karar.k b{color:#4fe39a}.msl-karar.r b{color:#ff7b7f}.msl-karar small{font-size:15px;margin-top:6px;color:#e8ebf7;font-variant-numeric:tabular-nums}',
      '@keyframes mslTok{0%{transform:rotate(38deg)}28%{transform:rotate(-6deg)}46%{transform:rotate(24deg)}64%{transform:rotate(-6deg)}80%{transform:rotate(18deg)}100%{transform:rotate(-6deg)}}',
      '.msl{color-scheme:dark}.msl-bas{margin:0 calc(-1*var(--msl-pay,0px)) 0}.msl .segment{margin:10px 0}#mslEkran .segment button{min-height:46px;font-size:15px;display:inline-flex;align-items:center;justify-content:center;line-height:1.2}',
      '.msl-kart{background:var(--panel);border:1px solid var(--cizgi,rgba(255,255,255,.08));border-radius:16px;padding:14px;margin-bottom:12px}.msl-kart h2{font-size:18px;line-height:1.3;margin:0;overflow-wrap:anywhere;text-wrap:balance}.msl-ust{display:flex;justify-content:space-between;align-items:baseline;gap:10px;font-size:14px;color:var(--txt2);margin-bottom:6px}.msl-ust b{color:var(--txt);font-variant-numeric:tabular-nums;font-size:15px;white-space:nowrap}',
      '.msl-bar{position:relative;display:flex;gap:2px;height:14px;margin:12px 0 8px}.msl-bar i{display:block;min-width:0;border-radius:3px;transition:flex-grow .5s}.msl-bar u{position:absolute;top:-5px;bottom:-5px;width:2px;margin-left:-1px;background:#fff;border-radius:1px}',
      '.msl-say{display:flex;justify-content:space-between;gap:8px}.msl-say span{font-size:13.5px;color:var(--txt2)}.msl-say span b{display:block;font-size:26px;line-height:1.1;font-weight:800;font-variant-numeric:tabular-nums}.msl-say span:nth-child(2){text-align:center}.msl-say span:last-child{text-align:right}.msl-dur{font-size:14.5px;line-height:1.45;margin:10px 0 0;color:var(--txt2)}.msl-dur b{color:var(--txt)}',
      '.msl-oyla{display:grid;grid-template-columns:1fr 1fr 1fr;gap:8px;margin-top:12px}.msl-oyla button{all:unset;box-sizing:border-box;min-height:50px;display:grid;place-items:center;border-radius:14px;font-size:16px;font-weight:800;text-align:center;cursor:pointer;color:var(--c);background:color-mix(in srgb,var(--c) 14%,transparent);box-shadow:inset 0 0 0 1.5px color-mix(in srgb,var(--c) 60%,transparent);-webkit-tap-highlight-color:transparent}.msl-oyla button.on{background:var(--c);color:#0b1022}.msl-oyla button:disabled{opacity:.5}',
      '.msl-iki{display:flex;gap:8px;margin-top:12px}.msl-iki .btn{flex:1;margin:0;min-height:46px}',
      '.msl-p{all:unset;box-sizing:border-box;display:grid;grid-template-columns:96px 1fr auto;align-items:center;gap:10px;width:100%;min-height:46px;cursor:pointer;-webkit-tap-highlight-color:transparent;border-radius:10px;transition:opacity .2s}.msl-p b{font-size:14.5px;display:flex;align-items:center;gap:7px;min-width:0}.msl-p b i{flex:none;width:11px;height:11px;border-radius:3px}.msl-p b i,.msl-kim small i{box-shadow:0 0 0 1px rgba(255,255,255,.28)}.msl-p b span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.msl-p>span:last-child{font-size:14px;color:var(--txt2);font-variant-numeric:tabular-nums;min-width:74px;text-align:right}.msl-p.sonuk{opacity:.42}.msl-pb{display:flex;gap:1.5px;height:10px}.msl-pb i{display:block;border-radius:2px;min-width:0}',
      '.msl-l{all:unset;box-sizing:border-box;display:block;width:100%;padding:12px 0;cursor:pointer;border-top:1px solid var(--cizgi,rgba(255,255,255,.08));-webkit-tap-highlight-color:transparent}.msl-l:first-of-type{border-top:0}.msl-l b{display:block;font-size:15.5px;line-height:1.35;overflow-wrap:anywhere}.msl-l .msl-pb{margin:8px 0 6px;height:6px}.msl-l small{display:flex;justify-content:space-between;gap:10px;font-size:13.5px;color:var(--txt2);font-variant-numeric:tabular-nums}.msl-l.on b{color:#f1d48a}.msl-l em{font-style:normal;font-weight:700}',
      '.msl-kapi{all:unset;box-sizing:border-box;position:relative;display:flex;flex-direction:column;justify-content:flex-end;width:100%;height:150px;border-radius:18px;overflow:hidden;margin-bottom:12px;padding:12px 16px;cursor:pointer;background:#1b1020 center 40%/cover no-repeat;color:#fff;-webkit-tap-highlight-color:transparent}.msl-kapi::before{content:"";position:absolute;inset:0;background:linear-gradient(180deg,transparent 30%,rgba(8,10,24,.9))}.msl-kapi>*{position:relative}.msl-kapi b{font-family:var(--disp);font-size:22px;line-height:1.15}.msl-kapi small{font-size:14px;color:#e3e7f5;margin-top:2px}',
      '.gk-svg-k3 .msl-sahne{display:none}.gk-svg-k3.on .msl-sahne{display:block}.gk-svg-k3.on>.gk-svg{display:none}',
      '@media (min-width:700px){.msl-bas{margin:0;border-radius:18px;overflow:hidden}}',
      '@media (prefers-reduced-motion:reduce){.msl-karar.on img{animation:none;transform:rotate(-6deg)}.msl-karar,.msl-bar i{transition:none}}'].join('\n');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- salon ekranı */
  var E = { s: null, H: null, Ht: 0, l: [], id: null, imza: null, oy: [], ben: {}, gor: 'oy', parti: null, oyn: 0, t: 0, istek: 0 };
  function $(q) { var k = document.getElementById('mslEkran'); return k && k.querySelector(q); }
  function secili() { return E.l.filter(function (x) { return x.id === E.id; })[0] || null; }
  async function harita() { if (E.H && Date.now() - E.Ht < 120e3) return E.H; try { E.H = sirala(await rpc('gk_salon_harita')); E.Ht = Date.now(); } catch (e) { if (!E.H) throw e; } return E.H; }
  function oyMap() { var m = {}; E.oy.forEach(function (x) { m[x[0]] = x[1]; }); return m; }
  function oyCoz(s) { return s ? s.split(',').map(function (x) { return [+x.slice(0, -1), x.slice(-1)]; }) : []; }
  function kalanY(b) { var k = new Date(b).getTime() - an(); return k <= 0 ? 'süre doldu' : typeof kalan === 'function' ? kalan(k) : Math.ceil(k / 6e4) + ' dk'; }
  function gectiMi(x) { return x.kabul >= x.yeter; }
  function sonucKabul(x) { return ['ret', 'dustu'].indexOf(x.durum) < 0; }

  function bar(a, y) {   // a: [k, r, c], y: geçme çizgisi (yoksa çizilmez)
    var top = a[0] + a[1] + a[2]; if (!top) return '<div class="msl-bar"><i style="flex:1 0 0;background:var(--panel2)"></i></div>';
    return '<div class="msl-bar" aria-hidden="true">' + ['k', 'c', 'r'].map(function (k) { var n = a['krc'.indexOf(k)]; return n ? '<i style="flex:' + n + ' 0 0;background:' + R[k] + '"></i>' : ''; }).join('') + (y ? '<u style="left:' + Math.min(100, 100 * y / top) + '%"></u>' : '') + '</div>';
  }
  function kucukBar(a, top) { return '<span class="msl-pb" aria-hidden="true">' + ['k', 'c', 'r'].map(function (k) { var n = a['krc'.indexOf(k)]; return n ? '<i style="flex:' + n + ' 0 0;background:' + R[k] + '"></i>' : ''; }).join('') + (top > a[0] + a[1] + a[2] ? '<i style="flex:' + (top - a[0] - a[1] - a[2]) + ' 0 0;background:' + R.yok + '"></i>' : '') + '</span>'; }
  function sayilar() { var x = secili(); if (E.oyn) { var s = [0, 0, 0]; E.oy.slice(0, E.oynN).forEach(function (o) { s['krc'.indexOf(o[1])]++; }); return s; } return x ? [x.kabul, x.ret, x.cekimser] : [0, 0, 0]; }

  function kartHtml() {
    var x = secili(); if (!x) return '<div class="msl-kart"><h2>Şu an süren oylama yok</h2><p class="msl-dur">Bir kanun teklifi oylamaya açılınca burada koltuk koltuk izlersin. Şimdilik salonda kimin nerede oturduğuna bakabilirsin.</p></div>';
    var a = sayilar(), top = a[0] + a[1] + a[2], oyum = (E.ben.oylar || {})[x.id], bitti = x.suruyor && new Date(x.bit).getTime() <= an(), acikOy = x.suruyor && !bitti, h;
    h = '<div class="msl-kart"><div class="msl-ust"><span>' + (x.suruyor ? x.asama === 'israr' ? 'Israr oylaması' : x.gizli ? 'Gizli oylama' : 'Açık oylama' : 'Sonuçlandı') + '</span><b>' + (acikOy ? '<span data-msl-geri="' + esc(x.bit) + '">' + kalanY(x.bit) + '</span>' : bitti ? 'Sonuç hazırlanıyor' : '') + '</b></div><h2>' + esc(x.baslik) + '</h2>' +
      bar(a, x.gizli || E.oyn ? 0 : x.yeter) + '<div class="msl-say">' + [['k', a[0]], ['c', a[2]], ['r', a[1]]].map(function (q) { return '<span><b style="color:' + R[q[0]] + '">' + q[1] + '</b>' + AD[q[0]] + '</span>'; }).join('') + '</div>';
    if (E.oyn) h += '<p class="msl-dur">Oylar veriliş sırasıyla yanıyor: <b>' + E.oynN + ' / ' + E.oy.length + '</b></p>';
    else if (!x.suruyor) h += '<p class="msl-dur"><b>' + (sonucKabul(x) ? 'Kabul edildi.' : 'Reddedildi.') + '</b> ' + ({ cb_onayinda: 'Cumhurbaşkanının onayını bekliyor.', yururlukte: 'Yürürlükte.', aym_iptal: 'Yüksek Mahkeme sonradan iptal etti.' }[x.durum] || '') + '</p>';
    else if (x.gizli) h += '<p class="msl-dur">Bu oylama gizli: koltuklar parti renginde kalır, kimin ne oy verdiği açıklanmaz. Kabul için en az <b>' + x.yeter + '</b> oy gerekiyor.</p>';
    else h += '<p class="msl-dur">' + (top ? 'Oylama şimdi bitse <b>' + (gectiMi(x) ? 'kabul edilir' : 'reddedilir') + '</b>. ' : 'Henüz oy veren yok. ') + 'Kabul için kullanılan oyların yarısından fazlası gerekiyor.</p>';
    var eksik = top - E.oy.length; if (!E.oyn && !x.gizli && E.oy.length && eksik > 0) h += '<p class="msl-dur">Bu oyların ' + eksik + ' tanesi, oy verdikten sonra görevi biten vekillerden. Salonda koltukları görünmez.</p>';
    if (acikOy && E.ben.mk && !E.ben.baskan) h += '<div class="msl-oyla" role="group" aria-label="Oyun">' + ['k', 'r', 'c'].map(function (k) { return '<button type="button" data-msl-oy="' + k + '" style="--c:' + R[k] + '" class="' + (oyum === k ? 'on' : '') + '" aria-pressed="' + (oyum === k) + '"' + (E.mesgul ? ' disabled' : '') + '>' + AD[k] + '</button>'; }).join('') + '</div>' + (oyum ? '<p class="msl-dur">Oyunu verdin. Oylama bitene kadar değiştirebilirsin.</p>' : '');
    else if (acikOy && E.ben.baskan) h += '<p class="msl-dur">Meclis Başkanı olarak oy kullanamazsın.</p>';
    h += '<div class="msl-iki">' + (!x.gizli && top && E.oy.length ? '<button type="button" class="btn ikinci" data-msl-oynat="1">' + (E.oyn ? 'Durdur' : 'Baştan izle') + '</button>' : '') + '<button type="button" class="btn ikinci" data-msl-metin="' + x.id + '">Teklifi oku</button></div>';
    return h + '</div>';
  }
  function partiHtml() {
    var H = E.H || {}, x = secili(), m = oyMap(), oyMu = E.gor === 'oy' && x && !x.gizli, S = {};
    (H.vekiller || []).forEach(function (v) { var s = S[v.p || 0] = S[v.p || 0] || [0, 0, 0], o = m[v.m]; if (o) s['krc'.indexOf(o)]++; });
    var L = H.partiler || []; if (!L.length) return '';
    return '<div class="msl-kart"><div class="msl-ust"><span>' + (oyMu ? 'Partiler nasıl oy veriyor' : 'Parti dağılımı') + '</span><span>' + (oyMu ? 'oy veren / vekil' : 'vekil') + '</span></div>' + L.map(function (p) {
      var id = p.id || 0, s = S[id] || [0, 0, 0], on = E.parti == null || E.parti === id;
      return '<button type="button" class="msl-p' + (on ? '' : ' sonuk') + '" data-msl-parti="' + id + '" aria-pressed="' + (E.parti === id) + '"><b><i style="background:' + esc(p.renk || '#8E97B5') + '"></i><span>' + esc(p.kisa) + '</span></b>' +
        (oyMu ? kucukBar(s, p.n) + '<span>' + (s[0] + s[1] + s[2]) + ' / ' + p.n + '</span>' : '<span class="msl-pb"><i style="flex:' + p.n + ' 0 0;background:' + esc(p.renk || '#8E97B5') + '"></i><i style="flex:' + Math.max(0, L.reduce(function (a, q) { return Math.max(a, q.n); }, 0) - p.n) + ' 0 0"></i></span><span>' + p.n + '</span>') + '</button>';
    }).join('') + '<p class="msl-dur">Partiye dokun, salonda yalnız onun koltukları parlasın.</p></div>';
  }
  function listeHtml() {
    var sat = function (x) {
      var o = (E.ben.oylar || {})[x.id];
      return '<button type="button" class="msl-l' + (x.id === E.id ? ' on' : '') + '" data-msl-sec="' + x.id + '"' + (x.id === E.id ? ' aria-current="true"' : '') + '><b>' + esc(x.baslik) + '</b>' + kucukBar([x.kabul, x.ret, x.cekimser], 0) + '<small><span>' + x.kabul + ' kabul · ' + x.ret + ' ret</span>' +
        (x.suruyor ? '<span>' + (E.ben.mk && !E.ben.baskan ? o ? '<em style="color:' + R[o] + '">' + (AD[o]) + ' dedin</em>' : '<em>Oyunu bekliyor</em>' : '<span data-msl-geri="' + esc(x.bit) + '">' + kalanY(x.bit) + '</span>') + '</span>' : '<em style="color:' + (sonucKabul(x) ? R.k : '#ff8a8d') + '">' + (sonucKabul(x) ? 'Kabul edildi' : 'Reddedildi') + '</em>') + '</small></button>';
    };
    var s = E.l.filter(function (x) { return x.suruyor; }), b = E.l.filter(function (x) { return !x.suruyor; });
    return (s.length ? '<div class="msl-kart"><div class="msl-ust"><span>Süren oylamalar</span><b>' + s.length + '</b></div>' + s.map(sat).join('') + '</div>' : '') + (b.length ? '<div class="msl-kart"><div class="msl-ust"><span>Son iki günde sonuçlananlar</span></div>' + b.map(sat).join('') + '</div>' : '');
  }
  function yerlestir(q, h) { var el = $(q); if (el && el._h !== h) { el._h = h; el.innerHTML = h; } }
  function ciz(o) {
    if (!$('.msl-bas')) return; o = o || {}; var x = secili(), H = E.H || {}, m = {}, a = sayilar();
    if (!x) E.gor = 'parti';
    (E.oyn ? E.oy.slice(0, E.oynN) : E.oy).forEach(function (q) { m[q[0]] = q[1]; });
    var P = {}; (H.partiler || []).forEach(function (p) { P[p.id || 0] = p.renk || '#8E97B5'; });
    var oyMu = E.gor === 'oy' && x && !x.gizli, koyu = function (h) { var c = rgb(h); return '#' + c.map(function (v, i) { return ('0' + Math.round(v * .22 + [16, 18, 30][i]).toString(16)).slice(-2); }).join(''); };
    E.s && E.s.ver({
      vekiller: H.vekiller || [], partiler: H.partiler || [], ben: E.ben.mk, dalga: o.dalga, ani: !!E.oyn,
      renk: function (i, v) { if (!v) return null; var h = oyMu ? R[m[v.m] || 'yok'] : P[v.p || 0]; return E.parti != null && (v.p || 0) !== E.parti ? koyu(h || '#8E97B5') : h; },
      ekran: x ? [[String(a[0]), '#4fe39a'], [String(a[1]), '#ff6b70']] : [[String((H.vekiller || []).length), '#f1d48a'], null],
      durum: function (v) { return x && !x.gizli ? m[v.m] ? [AD[m[v.m]], R[m[v.m]]] : ['Oy vermedi', '#aab3d0'] : null; }
    });
    yerlestir('#mslSeg', x && !x.gizli ? '<div class="segment" role="group" aria-label="Koltuk renkleri"><button type="button" data-msl-gor="oy" class="' + (E.gor === 'oy' ? 'aktif' : '') + '" aria-pressed="' + (E.gor === 'oy') + '">Oylar</button><button type="button" data-msl-gor="parti" class="' + (E.gor === 'parti' ? 'aktif' : '') + '" aria-pressed="' + (E.gor === 'parti') + '">Partiler</button></div>' : '<div style="height:10px"></div>');
    yerlestir('#mslKart', kartHtml()); if (!E.oyn) { yerlestir('#mslParti', partiHtml()); yerlestir('#mslListe', listeHtml()); }
  }
  // Yeni gelen oylar: koltuk parlar, altta kim olduğu yazar.
  function yeniOylar(eski) {
    var V = {}, P = {}; ((E.H || {}).vekiller || []).forEach(function (v) { V[v.m] = v; }); ((E.H || {}).partiler || []).forEach(function (p) { P[p.id || 0] = p; });
    var y = E.oy.filter(function (q) { return eski[q[0]] !== q[1]; }).slice(-12);
    y.forEach(function (q, i) { setTimeout(function () { var v = V[q[0]]; if (!v || !E.s || E.oyn) return; E.s.parla(q[0], R[q[1]]); E.s.notYaz('<span class="msl-kim"><b>' + esc(v.a || v.k) + '</b><small><i style="background:' + esc((P[v.p || 0] || {}).renk || '#8E97B5') + '"></i>' + esc((P[v.p || 0] || {}).kisa || 'Bağımsız') + ' · az önce oy verdi</small></span><span class="msl-oy" style="--c:' + R[q[1]] + '">' + AD[q[1]] + '</span>'); }, i * 700); });
  }
  async function tazele(o) {
    o = o || {}; if (!$('.msl-bas')) { dur(); return; } if (E.oyn && !o.zorla) return;
    var no = ++E.istek, once = secili(), r;
    try { r = await rpc('meclis_salonu', { p_kanun: E.id, p_imza: o.zorla ? null : E.imza }); if (!o.zorla) await harita(); } catch (e) { if (o.ilk) throw e; return; }
    if (no !== E.istek || !$('.msl-bas')) return;
    var degisti = r.secili !== E.id, eski = oyMap(), sakli = E.oy.length && !degisti;
    E.l = r.liste || []; E.ben = r.ben || {}; E.id = r.secili; if (r.oy != null) E.oy = oyCoz(r.oy); else if (r.imza !== E.imza || degisti) E.oy = []; E.imza = r.imza;
    var x = secili(); ciz({ dalga: o.dalga });
    if (sakli && r.oy != null && !o.sessiz) yeniOylar(eski);
    if (once && x && once.id === x.id && once.suruyor && !x.suruyor) E.s.karar(sonucKabul(x), x.kabul + ' kabul · ' + x.ret + ' ret · ' + x.cekimser + ' çekimser');
  }
  async function sec(id) { oynatDur(); E.id = id; E.imza = null; E.oy = []; E.gor = 'oy'; E.parti = null; E.s.secim(-1); E.s.not_ = null; var ic = document.getElementById('icerik'); if (ic) { try { ic.scrollTo({ top: 0, behavior: az() ? 'auto' : 'smooth' }); } catch (_) { ic.scrollTop = 0; } } try { window.scrollTo({ top: 0, behavior: az() ? 'auto' : 'smooth' }); } catch (_) {} ciz(); await tazele({ zorla: true, sessiz: true, dalga: true }); }
  async function oyVer(k) {
    var x = secili(); if (!x || E.mesgul) return; E.mesgul = true; ciz();
    try { await rpc('kanun_oy', { p_id: x.id, p_oy: TAM[k] }); }
    catch (e) { E.mesgul = false; bildir(hata(e), true); tazele({ zorla: true, sessiz: true }); return; }
    // Ortak liste 5 sn saklandığı için kendi oyunu hemen göster; sıradaki tazelemede sunucu sayısı gelir.
    var once = (E.ben.oylar || {})[x.id], al = { k: 'kabul', r: 'ret', c: 'cekimser' }; E.mesgul = false; (E.ben.oylar = E.ben.oylar || {})[x.id] = k;
    if (once !== k) { if (once) x[al[once]]--; x[al[k]]++; if (!x.gizli) x.yeter = Math.floor((x.kabul + x.ret + x.cekimser) / 2) + 1; }
    if (!x.gizli) { E.oy = E.oy.filter(function (q) { return q[0] !== E.ben.mk; }); E.oy.push([E.ben.mk, k]); E.s.sec = -1; E.s.parla(E.ben.mk, R[k]); }
    E.istek++; E.imza = null; E.sonTaze = Date.now(); ciz(); if (!x.gizli) { E.s.sec = -1; E.s.benT = performance.now(); E.s.benGoster(); }
  }
  function oynatDur() { if (E.oyn) { clearInterval(E.oyn); E.oyn = 0; } }
  function oynat() {
    var x = secili(); if (!x || !E.oy.length) return; if (E.oyn) { oynatDur(); ciz({ dalga: true }); return; }
    E.gor = 'oy'; E.parti = null; E.s.secim(-1); E.s.not_ = null; E.oynN = 0; var adim = Math.max(1, E.oy.length / 80), n = 0;
    var ic = document.getElementById('icerik'); if (ic) ic.scrollTop = 0; try { window.scrollTo(0, 0); } catch (_) {}
    E.oyn = setInterval(function () {
      if (!$('.msl-bas')) { oynatDur(); return; } if (document.hidden) return;
      n += adim; E.oynN = Math.min(E.oy.length, Math.floor(n)); ciz();
      if (E.oynN >= E.oy.length) { oynatDur(); ciz(); if (!x.suruyor) E.s.karar(sonucKabul(x), x.kabul + ' kabul · ' + x.ret + ' ret · ' + x.cekimser + ' çekimser'); }
    }, az() ? 40 : 80); ciz();
  }
  function dur() { if (E.t) { clearInterval(E.t); E.t = 0; } oynatDur(); }
  function tik() {
    if (!$('.msl-bas')) { dur(); return; } if (document.hidden) return; var x = secili(), k = Date.now();
    document.querySelectorAll('#mslEkran [data-msl-geri]').forEach(function (el) { el.textContent = kalanY(el.getAttribute('data-msl-geri')); });
    if (k - E.sonTaze >= 10000 || (x && x.suruyor && new Date(x.bit).getTime() + 2000 < an() && k - E.sonTaze > 5000)) { E.sonTaze = k; tazele(); }
  }
  function bagla(kok) {
    kok.addEventListener('click', function (ev) {
      var b = ev.target.closest('button'); if (!b) return; var a = function (n) { return b.getAttribute('data-msl-' + n); };
      if (a('gor')) { oynatDur(); E.gor = a('gor'); ciz({ dalga: true }); }
      else if (a('sec')) sec(+a('sec')); else if (a('oy')) oyVer(a('oy')); else if (a('oynat')) oynat();
      else if (a('parti') != null) { var p = +a('parti'); oynatDur(); E.parti = E.parti === p ? null : p; ciz(); }
      else if (a('metin') && typeof kanunEkrani === 'function') { var id = +a('metin'); ekranAc(function () { return kanunEkrani(id); }); }
      else if (a('yine')) ekran(E.id);
    });
  }
  async function ekran(id) {
    stil(); dur(); if (id) E.id = id; E.imza = null; E.oy = []; E.gor = 'oy'; E.parti = null; E.mesgul = false; E.s = null;
    iskelet('Meclis Salonu', '<div id="mslEkran" class="msl"><div class="msl-bas"><div class="msl-kare" style="aspect-ratio:1/' + ORAN + '"></div><div class="msl-kisi"><span class="msl-kim"><small>Salon hazırlanıyor…</small></span></div></div><div id="mslSeg"></div><div id="mslKart"></div><div id="mslParti"></div><div id="mslListe"></div></div>', { geri: true, sekmesiz: true });
    var kok = document.getElementById('mslEkran'); if (!kok) return; bagla(kok);
    try { var c = getComputedStyle(kok.parentElement); kok.style.setProperty('--msl-pay', c.paddingLeft); if (parseFloat(c.paddingTop)) kok.querySelector('.msl-bas').style.marginTop = '-' + c.paddingTop; } catch (_) {}
    var bas = kok.querySelector('.msl-bas'), sonuc = await Promise.all([resimler(), harita().then(function () { return null; }, function (e) { return e; })]);
    if (!bas.isConnected) return;
    if (sonuc[1]) { bas.innerHTML = '<div class="msl-kisi"><span class="msl-kim"><b>Salona bağlanılamadı</b><small>' + esc(hata(sonuc[1])) + '</small></span><button type="button" class="msl-git" data-msl-yine="1">Yeniden dene</button></div>'; return; }
    if (sonuc[0]) { E.s = new Sahne(bas); E.s.benT = performance.now(); E.s.boyut(); }
    else { bas.innerHTML = '<div class="msl-kisi"><span class="msl-kim"><small>Salonun resmi yüklenemedi. Oylamalar aşağıda, oyunu yine verebilirsin.</small></span><button type="button" class="msl-git" data-msl-yine="1">Yeniden dene</button></div>'; E.s = { ver: function () {}, parla: function () {}, notYaz: function () {}, secim: function () {}, karar: function () {}, benGoster: function () {} }; }
    try { await tazele({ zorla: true, ilk: true, sessiz: true }); } catch (e) { yerlestir('#mslKart', '<div class="msl-kart"><h2>Oylamalar alınamadı</h2><p class="msl-dur">' + esc(hata(e)) + '</p><div class="msl-iki"><button type="button" class="btn ikinci" data-msl-yine="1">Yeniden dene</button></div></div>'); return; }
    E.sonTaze = Date.now(); clearInterval(E.t); E.t = setInterval(tik, 1000);
  }
  window.meclisSalonuAc = function (id) { ekranAc(function () { return ekran(id || null); }); };

  /* ---------------------------------------------------------------- Genel Kurul ekranındaki çizim (tbmm_salon.js çağırır) */
  // el içindeki eski SVG durur; resimler gelince üstüne geçilir, gelmezse eski çizim kalır.
  function gkTak(el, hazir) {
    if (!el || !acik()) return; stil(); el.classList.add('gk-svg-k3'); el.classList.remove('on');
    var d = document.createElement('div'); el.appendChild(d);
    resimler().then(function (ok) { if (!ok || !d.isConnected) return; el.classList.add('on'); el._sahne = new Sahne(d); el._sahne.boyut(); hazir(); });
  }
  function gkVer(el, v) { if (el && el._sahne) el._sahne.ver(v); }

  /* ---------------------------------------------------------------- kapılar: Meclis sekmesi, kanun ekranı, arama */
  function kapiHtml() { stil(); return '<button type="button" class="msl-kapi" style="background-image:url(' + img('kapi') + ')" onclick="meclisSalonuAc()"><b>Meclis Salonu</b><small>600 koltuk, canlı oylama</small></button>'; }
  function kapilar() {
    if (typeof meclisHtml === 'function' && !meclisHtml._msl) {
      var eski = meclisHtml, yeni = async function () { var h = await eski.apply(this, arguments); return acik() ? kapiHtml() + h : h; }; yeni._msl = true; yeni._tm = eski._tm;
      try { meclisHtml = yeni; } catch (_) {} window.meclisHtml = yeni;
    }
    if (typeof kanunEkrani === 'function' && !kanunEkrani._msl) {
      var ek = kanunEkrani, yk = async function (id) {
        var s = await ek.apply(this, arguments), d = document.querySelector('#icerik .durum.d-oylamada, #icerik .durum.d-israr'), kart = d && d.closest('.kart');
        if (kart && acik()) { var b = document.createElement('button'); b.type = 'button'; b.className = 'btn altin'; b.id = 'mslKanun'; b.textContent = 'Salonda canlı izle'; b.style.marginTop = '12px'; b.onclick = function () { window.meclisSalonuAc(id); }; kart.appendChild(b); }
        return s;
      }; yk._msl = true; try { kanunEkrani = yk; } catch (_) {} window.kanunEkrani = yk;
    }
    var ind = window.SO_MENU_ARAMA_INDEKSI, h = ind && (ind.siyaset || ind.meclis || ind.gundem);
    if (h && !h.some(function (x) { return x[1] === 'Meclis Salonu'; })) h.unshift(['🏛️', 'Meclis Salonu', '600 koltuk: kim nerede oturuyor, kanunlara kim ne oy veriyor', 'meclisSalonuAc()', 'meclis salon koltuk vekil canlı oylama kanun oy kabul ret']);
  }
  kapilar(); setTimeout(kapilar, 1800);
  window.SO_MECLIS_SALONU = { sirala: sirala, ac: window.meclisSalonuAc, gkTak: gkTak, gkVer: gkVer, acik: acik, kapi: function () { return acik() ? kapiHtml() : ''; }, renk: R, _E: E, _koltuklar: koltuklar };
})();
