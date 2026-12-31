/* =====================================================================
   27.12.2026 · KARAKTER ÇİZİMİ (Ercan: "Bunları da yap yayına al onaylıyorum")
   Oyuncunun karakteri önceden çizilmiş saydam katmanlardan telefonda birleştirilir; telefon 3B hesap yapmaz.
   Kod biçimi (sunucu üretir, oyun.krk_kod): K1~yüz~ten~saç~saçRengi~sakal~üst~alt~ayak~gözlük~kravat~örtü~kolye~çanta[~göz[~şapka]]  (parça: ürün.renk)
   Görseller: docs/karakter/ (GitHub Pages). Kaynak ve yeniden üretim: gelistirici/karakter/OKU.md
   KRK.svg(kod)          → listelerdeki küçük portre (arayuz.js portreSvg buradan geçer)
   KRK.ciz(canvas,kod,b) → büyük kırpım (yüz, vesika, boy…)     KRK.sahne(canvas,ad,kişiler) → 3B sahnede karakterler
   KRK.oda(canvas,yerleşim,kişiler)                              → makam odası
   ===================================================================== */
(function () {
  'use strict';
  if (window.KRK) return;
  var ADRES = 'https://feniksklein.github.io/Se-im-Online/karakter/', SUR = '1', KUTU = 'krk-1', YENI_SUR = /^(kafa|mini)\/k(04|06|12|13|15|20)_/, SUR3 = /^katman\.json$|^oda\/bayrak_cift/, KAT_SUR = '4';   /* yalnız değişen dosyalar yeniden iner */
  var AD = ['yuz', 'ten', 'sac', 'renk', 'sakal', 'ust', 'alt', 'ayak', 'gozluk', 'kravat', 'ortu', 'kolye', 'canta', 'goz', 'sapka'];
  var URUN = {}, KATMAN = null, kr = {};
  /* saç rengi: açık saç çiziminden koyuya doğru; kanal başına 0 (en koyu) – 1 (en açık) */
  var SAC = [[0.036, 0.021, 0.02], [0.29, 0.187, 0.117], [0.479, 0.348, 0.238], [0.626, 0.468, 0.331], [0.765, 0.662, 0.513], [0.921, 0.856, 0.733], [0.779, 0.466, 0.189], [0.758, 0.74, 0.723], [0.93, 0.925, 0.92], [1.007, 1.011, 1.014],
    [0.045, 0.052, 0.082], [0.39, 0.25, 0.165], [0.56, 0.29, 0.165], [0.86, 0.55, 0.25], [0.75, 0.575, 0.375], [0.69, 0.635, 0.56], [0.87, 0.745, 0.53], [0.98, 0.95, 0.88], [0.47, 0.165, 0.155], [0.56, 0.55, 0.545]];
  var SAC_AD = ['Siyah', 'Koyu kahve', 'Kahve', 'Kestane', 'Kumral', 'Sarı', 'Kızıl', 'Kır', 'Gri', 'Beyaz', 'Mavi siyah', 'Çikolata', 'Kestane kızılı', 'Bakır', 'Karamel', 'Küllü kumral', 'Bal', 'Platin', 'Bordo', 'Demir kırı'], SAC_ORNEK = ['#15100f', '#2c1e17', '#46301f', '#5f4029', '#7d6143', '#b89a6c', '#8a4424', '#77726e', '#a9a7a4', '#e4e2de', '#151923', '#3a261b', '#5c2f1c', '#a5602c', '#80603f', '#7b7062', '#a88a5c', '#ddd0b4', '#4f1c1c', '#5a5856'], SAC_SIRA = [0, 10, 1, 11, 2, 3, 12, 14, 15, 4, 16, 5, 17, 13, 6, 18, 19, 7, 8, 9];
  var TEN = [[228, 191, 171], [217, 174, 150], [203, 155, 126], [176, 126, 97], [138, 94, 70], [98, 65, 48], [237, 207, 192], [226, 180, 164], [221, 182, 146], [191, 150, 114], [189, 131, 92], [117, 78, 57]], TEN_AD = ['Çok açık', 'Açık', 'Buğday', 'Esmer', 'Koyu esmer', 'Koyu', 'Porselen', 'Pembemsi açık', 'Sıcak bej', 'Zeytin', 'Bronz', 'Kakao'], TEN_SIRA = [6, 0, 7, 8, 1, 2, 9, 10, 3, 4, 11, 5];
  var GOZ = [[56, 34, 20], [88, 54, 31], [134, 84, 36], [112, 86, 42], [76, 104, 58], [78, 114, 146], [128, 164, 188], [112, 121, 126]], GOZ_AD = ['Koyu kahve', 'Kahverengi', 'Bal', 'Ela', 'Yeşil', 'Mavi', 'Açık mavi', 'Gri'];
  function parca(s) { var m = /^([a-z0-9]{1,10})\.([0-9])$/.exec(s || ''); return m ? [m[1], +m[2]] : null; }
  function coz(kod) {
    var p = String(kod || '').split('~'); if (p[0] !== 'K1' || p.length < 13 || !/^[ek][0-9]{2}$/.test(p[1])) return null;
    var k = { c: p[1].charAt(0), giy: {} };
    AD.forEach(function (a, i) { var v = p[i + 1] || ''; if (i < 5) k[a] = a === 'ten' || a === 'renk' ? Math.max(0, Math.min((a === 'ten' ? TEN : SAC).length - 1, +v || 0)) : v.replace(/[^a-z0-9]/g, ''); else if (a === 'goz') k.goz = /^[0-9]$/.test(v) && GOZ[+v] ? +v : null; else { v = parca(v); if (v) k.giy[a] = v; } });
    return k;
  }
  function kodYap(k) { return 'K1~' + [k.yuz, k.ten, k.sac, k.renk, k.sakal || ''].concat(AD.slice(5, 13).map(function (a) { var g = k.giy && k.giy[a]; return g ? g[0] + '.' + g[1] : ''; })).join('~') + (k.goz == null ? '' : '~' + k.goz) + (k.giy && k.giy.sapka ? (k.goz == null ? '~' : '') + '~' + k.giy.sapka[0] + '.' + k.giy.sapka[1] : ''); }
  function kodMu(s) { return typeof s === 'string' && s.slice(0, 3) === 'K1~'; }

  /* ---------------------------------------------------------------- görseller (kalıcı telefon belleği varsa oradan) */
  var bekle = {}, resim = new Map(), kutuSoz = null;
  function kutu() { if (!kutuSoz) kutuSoz = (function () { try { return window.caches ? caches.open(KUTU).catch(function () { return null; }) : Promise.resolve(null); } catch (e) { return Promise.resolve(null); } })(); return kutuSoz; }
  function indir(yol, tur) {
    var u = KRK.adres + yol + '?v=' + (yol === 'katman.json' ? KAT_SUR : SUR3.test(yol) ? '3' : YENI_SUR.test(yol) ? '2' : SUR);
    return kutu().then(function (k) {
      var al = function () { return fetch(u, { mode: 'cors', credentials: 'omit' }).then(function (r) { if (!r.ok) throw new Error(r.status); if (k) try { k.put(u, r.clone()).catch(function () {}); } catch (e) {} return r[tur](); }); };
      return k ? k.match(u).then(function (r) { return r ? r[tur]() : al(); }, al) : al();
    });
  }
  function yukle(yol) {
    if (resim.has(yol)) { var v = resim.get(yol); resim.delete(yol); resim.set(yol, v); return v; }
    var s = indir(yol, 'blob').then(function (b) { return new Promise(function (ok, no) { var i = new Image(), a = URL.createObjectURL(b); i.onload = function () { ok(i); setTimeout(function () { URL.revokeObjectURL(a); }, 4000); }; i.onerror = no; i.src = a; }); }).catch(function () { resim.delete(yol); return null; });
    resim.set(yol, s); if (resim.size > 260) resim.delete(resim.keys().next().value); return s;
  }
  function katman() { return KATMAN ? Promise.resolve(KATMAN) : (bekle.k = bekle.k || indir('katman.json', 'json').then(function (j) { KATMAN = j; j.urun.forEach(function (u) { URUN[u.id] = u; }); return j; }).catch(function (e) { bekle.k = null; throw e; })); }
  /* mağazaya sonradan eklenen bir ürün telefondaki listede yoksa liste bir kez tazelenir; yine yoksa parça temel kıyafetle çizilir (karakter boş kalmaz) */
  var TEMEL = { e: { ust: ['e7', 0], alt: ['ea1', 0], ayak: ['es1', 0] }, k: { ust: ['k11', 0], alt: ['ka1', 0], ayak: ['ks4', 0] } }, tazeSon = 0, tazeSoz = null;
  function eksik(k) { return Object.keys(k.giy).filter(function (y) { return !kat(k.giy[y]); }); }
  function tamamla(k) { eksik(k).forEach(function (y) { if (TEMEL[k.c][y]) k.giy[y] = TEMEL[k.c][y]; else delete k.giy[y]; }); return k; }
  function hazirK(kod) {
    var k = coz(kod); if (!k) return Promise.reject(new Error('kod')); if (!eksik(k).length) return Promise.resolve(k);
    if (!tazeSoz && Date.now() - tazeSon > 600000) { tazeSon = Date.now(); tazeSoz = fetch(KRK.adres + 'katman.json?t=' + tazeSon, { mode: 'cors', credentials: 'omit' }).then(function (r) { return r.ok ? r.json() : null; }).then(function (j) { if (j && j.urun) { KATMAN = j; j.urun.forEach(function (u) { URUN[u.id] = u; }); } }).catch(function () {}).then(function () { tazeSoz = null; }); }
    return Promise.resolve(tazeSoz).then(function () { return tamamla(k); });
  }
  function tuval(w, h) { var c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  function kat(g) { var u = g && URUN[g[0]]; return u && u.k[g[1]] || ''; }

  /* ---------------------------------------------------------------- renk işleri */
  var LUT = {};
  function sacTablo(renk) { if (LUT[renk]) return LUT[renk]; var t = [], g = KATMAN.sac_olcek; for (var c = 0; c < 3; c++) { var a = new Float32Array(256); for (var i = 0; i < 256; i++) a[i] = Math.exp(-(i / 255 * g) * (1 - SAC[renk][c])); t.push(a); } return LUT[renk] = t; }
  /* ten rengi. Koyulaştırma: çarpma. Açma: tenin doygunluğundan yayınık pay bulunur, parlama olduğu gibi kalır; yüz beyazlayıp patlamaz. */
  function tenIsle(p, o, m, h, b) {
    if (m < .02) return; var R = p[o], G = p[o + 1], B = p[o + 2], r, g, l;
    if (h[1] <= b[1]) { r = R * h[0] / b[0]; g = G * h[1] / b[1]; l = B * h[2] / b[2]; }
    else { var d = Math.max(0, Math.min((R - B) / (b[0] - b[2]), (R + G + B) / (b[0] + b[1] + b[2]), 1.3)); r = R + d * (h[0] - b[0]); g = G + d * (h[1] - b[1]); l = B + d * (h[2] - b[2]); }
    var x = Math.max(r, g, l) / 255; if (x > .84) { x = (.84 + .13 * (1 - Math.exp(-(x - .84) / .13))) / x; r *= x; g *= x; l *= x; }
    p[o] = R + (r - R) * m; p[o + 1] = G + (g - G) * m; p[o + 2] = B + (l - B) * m;
  }
  /* kafa dosyası: [renkli | saç farkı | ten maskesi] yan yana; örtüde [renkli | kumaş | ten] */
  /* kıyafetin tenle karışmayan dolu yerleri: boynun yumuşayan alt ucu gömleğin üstüne taşmasın diye oradan silinir */
  function kiyafetDolu(w, h, ciz, maske) {
    var c = tuval(w, h), x = c.getContext('2d', { willReadFrequently: true }); ciz(x); var a = x.getImageData(0, 0, w, h).data; x.clearRect(0, 0, w, h); maske(x); var m = x.getImageData(0, 0, w, h).data, n = new Uint8Array(w * h);
    for (var i = 0; i < n.length; i++) { var v = a[i * 4 + 3]; if (v > 150) n[i] = Math.min(255, (v - 150) * 2.43) * (1 - m[i * 4] / 255); } return n;
  }
  function kafaBoya(im, w, h, k, ortu, sakal, dolu, y1, y2) {
    var c = tuval(w * 3, h), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(im, 0, 0, w * 3, h); var d = x.getImageData(0, 0, w * 3, h), p = d.data, T = sacTablo(k.renk), hd = TEN[k.ten], ta = KATMAN.ten[k.yuz] || KATMAN.ten[k.c + '01'], s3 = w * 3, Y = !sakal && KATMAN.gozyer && KATMAN.gozyer[k.yuz], gz = 1, gy = Y ? [Y[0] - KATMAN.kutu[0], Y[1] - KATMAN.kutu[1]] : 0, gk = Y && w === KATMAN.kutu[2] ? Math.max(0, Math.min(.3, (135 - hd[1]) / 85 * .3)) * Math.max(0, Math.min(1, (ta[1] - hd[1]) / 40)) : 0;   /* koyu tende göz akı ve kapak kenarı parlamasın */
    for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) {
      var o = (j * s3 + i) * 4; if (!p[o + 3]) continue; var g = p[o + w * 4], m = p[o + w * 8] / 255;
      for (var q = 0; q < 3; q++) { var v = p[o + q]; if (ortu) v *= 1 + (ortu[q] - 1) * g / 255; else if (g > 2) v = (v + 2) * T[q][g] - 2; p[o + q] = v > 255 ? 255 : v < 0 ? 0 : v; }
      if (gk && g < 10 && !ortu && i >= gy[0] && i < gy[0] + 104 * gz && j >= gy[1] && j < gy[1] + 30 * gz) { var mm = Math.min(1, m * 1.7), gd = 1 - gk * (1 - mm); p[o] *= gd; p[o + 1] *= gd; p[o + 2] *= gd; tenIsle(p, o, mm, hd, ta); } else if (!(sakal && g > 40)) tenIsle(p, o, m, hd, ta);
      if (dolu && j > y1 && (m > .03 || g < 10)) { var gu = Math.max(Math.min(1, Math.max(0, 235 - p[o + 3]) / 110), Math.min(1, Math.max(0, (j - y2) / (y2 - y1) * 5))); p[o + 3] *= 1 - dolu[j * w + i] / 255 * gu * (g < 10 ? 1 : Math.min(1, m * 8)); }
    }
    x.putImageData(d, 0, 0); var r = tuval(w, h); r.getContext('2d').drawImage(c, 0, 0, w, h, 0, 0, w, h); return r;
  }
  /* göz rengi: her yüz için aynı gözün koyu ve açık irisli çizimi vardır (gozr/<yüz>.webp, yan yana 104×30); seçilen renk ikisinin arasından bulunur */
  function gozBoya(H, im, k, B) {
    var Y = KATMAN.gozyer[k.yuz], w = 104, h = 30; if (!im || !Y) return; var c = tuval(w * 2, h), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(im, 0, 0); var a = x.getImageData(0, 0, w * 2, h).data, f = H.getContext('2d'), d = f.getImageData(Y[0] - B[0], Y[1] - B[1], w, h), p = d.data, r = GOZ[k.goz];
    for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) {
      var o = (j * w + i) * 4, s = (j * w * 2 + i) * 4, q = s + w * 4, z = a[q + 1] - a[s + 1], m = Math.max(0, Math.min(1, (z - 7) / 26)); if (!m) continue;
      for (var e = 0; e < 3; e++) { var v = a[s + e] + (a[q + e] - a[s + e]) * (r[e] - 30) / 185 * 1.06; p[o + e] += (Math.max(0, Math.min(255, v)) - p[o + e]) * m; }
    }
    f.putImageData(d, Y[0] - B[0], Y[1] - B[1]);
  }
  function tenBoya(im, w, h, mx, my, mw, mh, k) {   /* im: w×h parça; maskesi (mx,my,mw,mh) aynı dosyada */
    var c = tuval(w, h), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(im, 0, 0, w, h, 0, 0, w, h); var hd = TEN[k.ten], ta = KATMAN.ten[k.c + '01']; if (Math.abs(hd[0] / ta[0] - 1) + Math.abs(hd[2] / ta[2] - 1) < .03) return c;
    var mc = tuval(w, h), y = mc.getContext('2d', { willReadFrequently: true }); y.drawImage(im, mx, my, mw, mh, 0, 0, w, h); var d = x.getImageData(0, 0, w, h), p = d.data, m = y.getImageData(0, 0, w, h).data;
    for (var i = 0; i < p.length; i += 4) if (p[i + 3]) tenIsle(p, i, m[i] / 255, hd, ta);
    x.putImageData(d, 0, 0); return c;
  }
  function parcalar(k) {
    var g = k.giy, t = kat(g.ust), a = kat(g.alt), s = kat(g.ayak), ek = k.c === 'k' && g.alt && URUN[g.alt[0]] && URUN[g.alt[0]].etek, E = KATMAN.elbise[t]; if (E) { a = E[0]; s = E[1]; ek = 1; } else if (KATMAN.cizme[a]) s = KATMAN.cizme[a];
    return { t: t, a: a, s: s, f: ek ? s + 'f' : '', kravat: g.kravat && g.ust && g.ust[0] === 'e1' ? kat(g.kravat) : '', ortu: g.ortu ? kat(g.ortu) : '', kolye: g.ortu ? '' : kat(g.kolye), gozluk: kat(g.gozluk), sapka: g.ortu ? '' : kat(g.sapka) };
  }
  function kafaYol(k, p, on) { return on + (p.ortu ? k.yuz + '_ortu' : k.yuz + '_' + k.sac) + '.webp'; }
  /* ---------------------------------------------------------------- büyük çizim: 900×1800 */
  var hazir = new Map();
  function kur(kod) {
    if (hazir.has(kod)) { var v = hazir.get(kod); hazir.delete(kod); hazir.set(kod, v); return v; }
    var s = katman().then(function () { return hazirK(kod); }).then(function (k) {
      var K = KATMAN, p = parcalar(k), G = function (a) { return a ? yukle('giy/' + a + '.webp') : null; };
      return Promise.all([G(p.s), G(p.a), G(p.f), G(p.t), yukle(kafaYol(k, p, 'kafa/')), k.sakal ? yukle('kafa/' + k.yuz + '_b_' + k.sakal + '.webp') : null, G(p.kolye), G(p.kravat), G(p.gozluk), k.goz != null && K.gozyer && K.gozyer[k.yuz] ? yukle('gozr/' + k.yuz + '.webp') : null, G(p.sapka)]).then(function (r) {
        if (!r[0] || !r[1] || !r[3] || !r[4]) { hazir.delete(kod); throw new Error('görsel'); }
        var C = tuval(900, 1800), x = C.getContext('2d'), B = p.ortu ? K.kutu_ortu : K.kutu; x.imageSmoothingQuality = 'high';
        var alt = tuval(600, 1200), y = alt.getContext('2d'), duz = function (im, ad) { if (!im) return; y.drawImage(K.tenli[ad] ? tenBoya(im, 600, 1200, 600, 0, 300, 600, k) : im, 0, 0, 600, 1200, 0, 0, 600, 1200); };
        duz(r[0], p.s); duz(r[1], p.a); duz(r[2], p.f);
        y.globalCompositeOperation = 'source-atop'; y.drawImage(r[3], 600, 400, 600, 600, 0, 400, 600, 600); y.globalCompositeOperation = 'source-over';
        var T = tenBoya(r[3], 600, 1200, 1200, 0, 300, 600, k), Yk = tuval(600, 400), yy = Yk.getContext('2d'); yy.drawImage(T, 0, 0); yy.globalCompositeOperation = 'destination-in'; yy.drawImage(r[3], 600, 0, 600, 400, 0, 0, 600, 400);
        var dolu = p.ortu ? null : kiyafetDolu(B[2], B[3], function (q) { q.drawImage(r[3], 0, 0, 600, 1200, -B[0], -B[1], 900, 1800); }, function (q) { q.drawImage(r[3], 1200, 0, 300, 600, -B[0], -B[1], 900, 1800); }),
          H = kafaBoya(r[4], B[2], B[3], k, p.ortu && K.ortu[p.ortu], 0, dolu, 300 - B[1], 372 - B[1]), arka = !p.ortu && K.uzun.indexOf(k.sac) >= 0; if (r[9]) gozBoya(H, r[9], k, B);
        x.drawImage(alt, 0, 0, 900, 1800); if (arka) x.drawImage(H, B[0], B[1]); x.drawImage(T, 0, 0, 900, 1800);
        if (arka) { var H2 = tuval(B[2], B[3]), z = H2.getContext('2d'); z.drawImage(H, 0, 0); z.globalCompositeOperation = 'destination-out'; var gr = z.createLinearGradient(0, K.omuz[0], 0, K.omuz[1]); gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(0,0,0,1)'); z.fillStyle = gr; z.fillRect(0, 0, B[2], B[3]); x.drawImage(H2, B[0], B[1]); }
        else x.drawImage(H, B[0], B[1]);
        if (r[5]) { var S = K.kutu_sakal; x.drawImage(kafaBoya(r[5], S[2], S[3], k, null, 1), S[0], S[1]); }
        if (r[6]) x.drawImage(r[6], 0, 0, 600, 1200, 0, 0, 900, 1800);
        if (!p.ortu) x.drawImage(Yk, 0, 0, 900, 600);
        if (r[7]) x.drawImage(r[7], 0, 0, 600, 1200, 0, 0, 900, 1800);
        if (r[8]) gozlukCiz(x, r[8], k, 1.5, 0, 0, K); if (r[10]) sapkaCiz(x, r[10], k, 1, 0, 0);
        return C;
      });
    });
    hazir.set(kod, s); s.catch(function () { hazir.delete(kod); }); if (hazir.size > 5) hazir.delete(hazir.keys().next().value); return s;
  }
  /* ---------------------------------------------------------------- küçük boy: 300×600 (30.12.2026, kalabalık fotoğraflar: hatira.js).
     Aynı katmanların üçte bir boyu (docs/karakter/az, gelistirici/hatira/az.py). 100 kişilik fotoğraf ~1 MB iner; göz rengi bu boyda seçilmediği için işlenmez. */
  function az(kod) {
    return katman().then(function () { return hazirK(kod); }).then(function (k) {
      var K = KATMAN, p = parcalar(k), G = function (a) { return a ? yukle('az/giy/' + a + '.webp') : null; }, u = function (B) { return [B[0] / 3, B[1] / 3, Math.round(B[2] / 3), Math.round(B[3] / 3)]; };
      return Promise.all([G(p.s), G(p.a), G(p.f), G(p.t), yukle(kafaYol(k, p, 'az/kafa/')), k.sakal ? yukle('az/kafa/' + k.yuz + '_b_' + k.sakal + '.webp') : null, G(p.kolye), G(p.kravat), G(p.gozluk), G(p.sapka)]).then(function (r) {
        if (!r[0] || !r[1] || !r[3] || !r[4]) throw new Error('görsel');
        var C = tuval(300, 600), x = C.getContext('2d'), B = u(p.ortu ? K.kutu_ortu : K.kutu), w = 200, h = 400, alt = tuval(w, h), y = alt.getContext('2d'); x.imageSmoothingQuality = 'high';
        [[r[0], p.s], [r[1], p.a], [r[2], p.f]].forEach(function (q) { if (q[0]) y.drawImage(K.tenli[q[1]] ? tenBoya(q[0], w, h, w, 0, 100, 200, k) : q[0], 0, 0, w, h, 0, 0, w, h); });
        y.globalCompositeOperation = 'source-atop'; y.drawImage(r[3], 200, 133.3, 200, 200, 0, 133.3, 200, 200); y.globalCompositeOperation = 'source-over';
        var T = tenBoya(r[3], w, h, 400, 0, 100, 200, k), Yk = tuval(200, 133), yy = Yk.getContext('2d'); yy.drawImage(T, 0, 0); yy.globalCompositeOperation = 'destination-in'; yy.drawImage(r[3], 200, 0, 200, 133, 0, 0, 200, 133);
        var dolu = p.ortu ? null : kiyafetDolu(B[2], B[3], function (q) { q.drawImage(r[3], 0, 0, w, h, -B[0], -B[1], 300, 600); }, function (q) { q.drawImage(r[3], 400, 0, 100, 200, -B[0], -B[1], 300, 600); }),
          H = kafaBoya(r[4], B[2], B[3], k, p.ortu && K.ortu[p.ortu], 0, dolu, 100 - B[1], 124 - B[1]), arka = !p.ortu && K.uzun.indexOf(k.sac) >= 0;
        x.drawImage(alt, 0, 0, 300, 600); if (arka) x.drawImage(H, B[0], B[1]); x.drawImage(T, 0, 0, 300, 600);
        if (arka) { var H2 = tuval(B[2], B[3]), z = H2.getContext('2d'); z.drawImage(H, 0, 0); z.globalCompositeOperation = 'destination-out'; var gr = z.createLinearGradient(0, K.omuz[0] / 3, 0, K.omuz[1] / 3); gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(0,0,0,1)'); z.fillStyle = gr; z.fillRect(0, 0, B[2], B[3]); x.drawImage(H2, B[0], B[1]); } else x.drawImage(H, B[0], B[1]);
        if (r[5]) { var S = u(K.kutu_sakal); x.drawImage(kafaBoya(r[5], S[2], S[3], k, null, 1), S[0], S[1]); }
        if (r[6]) x.drawImage(r[6], 0, 0, w, h, 0, 0, 300, 600); if (!p.ortu) x.drawImage(Yk, 0, 0, 300, 199.5); if (r[7]) x.drawImage(r[7], 0, 0, w, h, 0, 0, 300, 600);
        if (r[8]) { x.save(); x.scale(1 / 3, 1 / 3); gozlukCiz(x, r[8], k, 1.5, 0, 0, K, [200, 400]); x.restore(); } if (r[9]) sapkaCiz(x, r[9], k, 1 / 3, 0, 0);
        x.clearRect(296, 0, 4, 600); return C;   /* yandaki maske sütunundan sızan ince çizgi */
      });
    });
  }
  /* kasket (31.12.2026): saçın şapkadan yukarı taşan kısmı silinir; şapka başın üstüne göz hizasından oturur (900×1800 birim, o: ölçek). Kadın başı daha dar ve aşağıda. */
  function sapkaCiz(x, im, k, o, ox, oy) { var K = KATMAN, g = K.goz[k.yuz] || K.goz[k.c + '01'], z = k.c === 'k' ? .93 : 1, w = 260 * z, X = (g[0][0] + g[1][0]) / 2 + 17.5 - w / 2, Y = (g[0][1] + g[1][1]) / 2 - 138 * z + (k.c === 'k' ? 3 : 0), m = X + w / 2;
    x.save(); x.translate(ox, oy); x.scale(o, o); x.globalCompositeOperation = 'destination-out'; x.beginPath(); for (var d = -300; d <= 300; d += 12) x.lineTo(m + d, Y + 66 * z + Math.pow(Math.abs(d) / (130 * z), 2) * 50 * z);
    for (var i = 0; i < 3; i++) { x.globalAlpha = .4; x.lineWidth = 6 + i * 8; x.stroke(); } x.lineTo(m + 300, Y - 200); x.lineTo(m - 300, Y - 200); x.closePath(); x.globalAlpha = 1; x.fill(); x.restore(); x.drawImage(im, X * o + ox, Y * o + oy, w * o, 190 * z * o); }
  /* gözlük k01/e01 yüzüne göre çizildi; göz konumuna ve aralığına oturtulur (o: 600'lük birimden hedefe ölçek) */
  function gozlukCiz(x, im, k, o, ox, oy, K, kay) { var a = K.goz[k.c + '01'], b = K.goz[k.yuz] || a, m = function (g) { return [(g[0][0] + g[1][0]) / 3, (g[0][1] + g[1][1]) / 3]; }, A = m(a), G = m(b), z = Math.max(.94, Math.min(1.06, (b[1][0] - b[0][0]) / (a[1][0] - a[0][0]))); x.drawImage(im, 0, 0, kay ? kay[0] : 600, kay ? kay[1] : 1200, (G[0] - A[0] * z) * o + ox, (G[1] - A[1] * z) * o + oy, 600 * z * o, 1200 * z * o); }

  /* ---------------------------------------------------------------- küçük portre: 132×146 */
  var kucuk = new Map(), MW = 132, MH = 146;
  function mini(kod) {
    if (kucuk.has(kod)) return kucuk.get(kod);
    var s = katman().then(function () { return hazirK(kod); }).then(function (k) {
      var K = KATMAN, p = parcalar(k), M = function (y) { return y ? yukle('mini/' + y + '.webp') : null; };
      return Promise.all([M(p.t), yukle(kafaYol(k, p, 'mini/')), k.sakal ? M(k.yuz + '_b_' + k.sakal) : null, M(p.gozluk), M(p.kravat), M(p.kolye), p.sapka ? yukle('az/giy/' + p.sapka + '.webp') : null]).then(function (r) {
        if (!r[0] || !r[1]) throw new Error('görsel');
        var C = tuval(MW, MH), x = C.getContext('2d'), arka = !p.ortu && K.uzun.indexOf(k.sac) >= 0, B = K.kutu, my = function (y) { return (y / 1.5 - K.mini[1] - (k.c === 'k' ? 22 : 0)) * MW / K.mini[2]; }, dolu = p.ortu ? null : kiyafetDolu(MW, MH, function (q) { q.drawImage(r[0], 0, 0, MW, MH, 0, 0, MW, MH); }, function (q) { q.drawImage(r[0], MW * 2, 0, MW, MH, 0, 0, MW, MH); }),
          H = kafaBoya(r[1], MW, MH, k, p.ortu && K.ortu[p.ortu], 0, dolu, my(300), my(372)), T = tenBoya(r[0], MW, MH, MW * 2, 0, MW, MH, k), Yk = tuval(MW, MH), y = Yk.getContext('2d'); y.drawImage(T, 0, 0); y.globalCompositeOperation = 'destination-in'; y.drawImage(r[0], MW, 0, MW, MH, 0, 0, MW, MH);
        if (arka) x.drawImage(H, 0, 0); x.drawImage(T, 0, 0); if (arka) { var h2 = tuval(MW, MH), z = h2.getContext('2d'); z.drawImage(H, 0, 0); z.globalCompositeOperation = 'destination-out'; var gr = z.createLinearGradient(0, my(B[1] + K.omuz[0]), 0, my(B[1] + K.omuz[1])); gr.addColorStop(0, 'rgba(0,0,0,0)'); gr.addColorStop(1, 'rgba(0,0,0,1)'); z.fillStyle = gr; z.fillRect(0, 0, MW, MH); x.drawImage(h2, 0, 0); } else x.drawImage(H, 0, 0);
        if (r[2]) x.drawImage(kafaBoya(r[2], MW, MH, k, null, 1), 0, 0); if (r[5]) x.drawImage(r[5], 0, 0); if (!p.ortu) x.drawImage(Yk, 0, 0); if (r[4]) x.drawImage(r[4], 0, 0);
        if (r[3]) { var a = K.goz[k.c + '01'], b = K.goz[k.yuz] || a, o = MW / K.mini[2]; x.drawImage(r[3], ((b[0][0] + b[1][0]) - (a[0][0] + a[1][0])) / 3 * o, ((b[0][1] + b[1][1]) - (a[0][1] + a[1][1])) / 3 * o); }
        if (r[6]) sapkaCiz(x, r[6], k, MW / K.mini[2] / 1.5, -K.mini[0] * MW / K.mini[2], my(0));
        return C.toDataURL('image/webp', .9);
      });
    });
    kucuk.set(kod, s); s.catch(function () { kucuk.delete(kod); }); if (kucuk.size > 500) kucuk.delete(kucuk.keys().next().value); return s;
  }

  /* büyük gösterilen portreler (kimlik kartı, kazanan kartı, oyuncu kartı) için aynı kırpımın keskin hâli */
  var buyukler = new Map();
  function buyuk(kod) {
    if (buyukler.has(kod)) return buyukler.get(kod);
    var s = kur(kod).then(function (a) { var m = KATMAN.mini, w = m[2] * 1.5, c = tuval(372, 411), x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(a, m[0] * 1.5, (m[1] + (kod.charAt(3) === 'k' ? 22 : 0)) * 1.5, w, w * MH / MW, 0, 0, 372, 411); return c.toDataURL('image/webp', .9); });
    buyukler.set(kod, s); s.catch(function () { buyukler.delete(kod); }); if (buyukler.size > 24) buyukler.delete(buyukler.keys().next().value); return s;
  }

  /* ---------------------------------------------------------------- listelerdeki portre: svg içinde resim; resim sonradan dolar */
  var esc = function (s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }, sonuc = {}, tz = [];
  function svg(kod, yedek) {
    var r = yedek && /^#[0-9a-f]{3,8}$/i.test(yedek.renk || '') ? yedek.renk : '#4d5884'; dolas();
    return '<svg class="portre" viewBox="0 0 64 64" role="img" aria-label="' + esc(yedek && yedek.ad || 'Portre') + '"><rect width="64" height="64" fill="' + r + '"/><ellipse cx="32" cy="16" rx="38" ry="30" fill="#fff" opacity=".2"/><image data-krk="' + esc(kod) + '" x="0" y="0" width="64" height="70.8"' + (sonuc[kod] ? ' href="' + sonuc[kod] + '"' : '') + '/></svg>';
  }
  function doldur() {
    [].forEach.call(document.querySelectorAll('image[data-krk]:not([data-tam])'), function (i) {
      var kod = i.getAttribute('data-krk'), koy = function (u) { sonuc[kod] = u; i.setAttribute('href', u); buyut(i, kod); };
      if (i.getAttribute('href')) return buyut(i, kod); if (sonuc[kod]) return koy(sonuc[kod]); if (i.__b) return; i.__b = 1; mini(kod).then(koy, function () { i.__b = 0; });
    });
  }
  function buyut(i, kod) { var g = i.getBoundingClientRect().width * Math.min(3, window.devicePixelRatio || 1); if (!g) return; i.setAttribute('data-tam', '1'); if (g > 172) buyuk(kod).then(function (u) { i.setAttribute('href', u); }, function () {}); }
  function dolas() { if (tz.length) return; tz = [30, 220, 900].map(function (m, n) { return setTimeout(function () { if (n === 2) tz = []; doldur(); }, m); }); }

  /* ---------------------------------------------------------------- kırpımlar ve sahneler (birimler 900×1800) */
  var BOL = { boy: [105, 42, 690, 1725], ust: [158, 42, 585, 750], bas: [267, 60, 366, 453], alt: [105, 750, 690, 1200], tam: [90, 30, 720, 1995], ayak: [195, 1170, 510, 600], yakin: [255, 57, 390, 483], yuz: [307, 57, 285, 318], vesika: [258, 51, 384, 477], pano: [180, 54, 540, 450], kazan: [195, 45, 510, 600], kapak: [93, 33, 714, 960] };
  function boyut(cv) { var w = cv.clientWidth || +cv.dataset.w || 300, h = cv.clientHeight || +cv.dataset.h || 400, d = Math.min(3, window.devicePixelRatio || 1); return [Math.round(w * d), Math.round(h * d)]; }
  function ciz(cv, kod, bol) {
    cv.__k = kod; return kur(kod).then(function (ana) {
      if (cv.__k !== kod) return; var b = BOL[bol || 'boy'], c = kod.charAt(3), y = b[1] + (c === 'k' && /^(yuz|vesika|bas|pano|kazan|kapak)$/.test(bol) ? 33 : 0), s = boyut(cv), o = Math.min(s[0] / b[2], s[1] / b[3]); cv.width = s[0]; cv.height = s[1];
      var f = cv.getContext('2d'); f.imageSmoothingQuality = 'high'; f.setTransform(o, 0, 0, o, (s[0] - b[2] * o) / 2 - b[0] * o, -y * o); f.drawImage(ana, 0, 0); f.setTransform(1, 0, 0, 1, 0, 0);
    });
  }
  /* px/m, bakılan yükseklik, sağa kayma, zemin, ışık tonu */
  var SAHNE = { meclis: [664, 1.5, 0, 0, 'rgba(255,190,130,.07)'], siralar: [474, 1.42, 0, 0, 'rgba(255,190,130,.08)'], studyo: [560, 1.4, 0, 0, 'rgba(120,160,255,.07)'], miting: [458, 2.1, 0, .8, 'rgba(255,150,90,.13)'], oda: [570, 1.36, 0, 0, 'rgba(255,205,160,.06)'], kadro: [400, 1.12, 0, 0, 'rgba(255,210,180,.05)'] };
  function kisiKoy(t, ana, kod, ad, q) { var S = SAHNE[ad], o = S[0] / 878, hr = kod.charAt(3) === 'e' ? .909 : .8686, g = tuval(1000, 1120), f = g.getContext('2d'); f.imageSmoothingQuality = 'high'; f.drawImage(ana, 500 + (q.x == null ? S[2] : q.x) * S[0] * .995 - 450 * o, 560 - (hr + (q.z == null ? S[3] : q.z) - S[1]) * S[0] - 900 * o, 900 * o, 1800 * o); f.globalCompositeOperation = 'source-atop'; f.fillStyle = S[4]; f.fillRect(0, 0, 1000, 1120); if (q.kar) { f.fillStyle = 'rgba(8,8,20,' + q.kar + ')'; f.fillRect(0, 0, 1000, 1120); } t.drawImage(g, 0, 0); }
  function bas(cv, t, kes, ustten) {   /* ustten: koltuğun arkasındaki portre kesilmesin diye fazlalık alttan atılır */
    var s = boyut(cv), k = kes || [0, 60, 1000, 1060]; cv.width = s[0]; cv.height = s[1]; var z = cv.getContext('2d'), q = Math.max(s[0] / k[2], s[1] / k[3]), sw = s[0] / q, sh = s[1] / q; z.imageSmoothingQuality = 'high'; z.drawImage(t, k[0] + (k[2] - sw) / 2, k[1] + (ustten ? 0 : (k[3] - sh) / 2), sw, sh, 0, 0, s[0], s[1]); }
  function kisiler(l) { return Promise.all((l || []).map(function (q) { return q.kod && kodMu(q.kod) ? kur(q.kod).catch(function () { return null; }) : null; })); }
  /* kırmızı sahne öğeleri (pano, kürsü, bayrak) partinin rengine çekilir; insanlar ve ahşap değişmez */
  var renkli = {};
  function hex(r) { var m = /^#([0-9a-f]{6})$/i.exec(r || ''); if (!m) return null; var n = parseInt(m[1], 16); return [n >> 16, n >> 8 & 255, n & 255]; }
  function boyali(im, ad, renk) {
    var h = hex(renk); if (!h) return im; var an = ad + renk; if (renkli[an]) return renkli[an];
    var w = im.width, y = im.height, c = tuval(w, y), x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(im, 0, 0); var d = x.getImageData(0, 0, w, y), p = d.data, L = (h[0] * .3 + h[1] * .59 + h[2] * .11) || 1;
    for (var i = 0; i < p.length; i += 4) { var r = p[i], g = p[i + 1], b = p[i + 2]; if (p[i + 3] < 8 || r < 40) continue; var m = Math.max(g, b), s = (r - m) / r, f = Math.abs(g - b) / (r - Math.min(g, b) + 1); if (s < .08 || f > .3) continue; var k = Math.min(1, (s - .08) / .1) * Math.min(1, (.3 - f) / .14), v = r / 205, bz = Math.min(g, b) / 255 * .75; for (var q = 0; q < 3; q++) { var t = Math.min(255, h[q] * v * (1 - bz) + 255 * bz); p[i + q] += (t - p[i + q]) * k; } }
    x.putImageData(d, 0, 0); if (Object.keys(renkli).length > 3) renkli = {}; return renkli[an] = c;
  }
  /* parti fotoğrafının arkası: partinin renginde, adı tekrar eden pano ve parlak zemin */
  function pano(renk, yazi) {
    var c = tuval(1000, 1120), x = c.getContext('2d'), h = hex(renk) || [70, 84, 140], R = function (k, a) { return 'rgba(' + h.map(function (q) { return Math.round(Math.max(0, Math.min(255, q * k))); }).join(',') + ',' + (a == null ? 1 : a) + ')'; }; x.fillStyle = R(.82); x.fillRect(0, 0, 1000, 1120);
    x.save(); x.globalAlpha = .3; x.fillStyle = (h[0] * .3 + h[1] * .59 + h[2] * .11) > 165 ? '#14182c' : '#fff'; x.textAlign = 'center'; x.textBaseline = 'middle'; yazi = String(yazi || '').toLocaleUpperCase('tr-TR').slice(0, 10); x.font = '700 44px "Kurul Display","Arial Narrow",sans-serif';
    if (yazi) for (var j = 0; j < 7; j++) for (var i = -1; i < 6; i++) x.fillText(yazi, i * 250 + (j % 2 ? 125 : 0) + 60, 70 + j * 118); x.restore();
    var g = x.createRadialGradient(500, 330, 60, 500, 420, 800); g.addColorStop(0, 'rgba(255,255,255,.26)'); g.addColorStop(.45, 'rgba(255,255,255,0)'); g.addColorStop(1, 'rgba(0,0,0,.42)'); x.fillStyle = g; x.fillRect(0, 0, 1000, 1120);
    var z = x.createLinearGradient(0, 860, 0, 1120); z.addColorStop(0, '#07080d'); z.addColorStop(.12, R(.2)); z.addColorStop(1, R(.08)); x.fillStyle = z; x.fillRect(0, 862, 1000, 258); return c;
  }
  function sahne(cv, ad, l, kes, sec) {
    sec = sec || {}; return Promise.all([ad === 'kadro' ? 1 : yukle('sahne/' + ad + '.webp'), ad === 'kadro' ? null : yukle('sahne/' + ad + '_on.webp'), kisiler(l)]).then(function (r) { if (!r[0]) return false; var t = tuval(1000, 1120), x = t.getContext('2d'), P = function (i, n) { return i && sec.renk && ad === 'miting' ? boyali(i, ad + n, sec.renk) : i; }; x.drawImage(ad === 'kadro' ? pano(sec.renk, sec.yazi) : P(r[0], 'a'), 0, 0); l.forEach(function (q, i) { if (r[2][i]) kisiKoy(x, r[2][i], q.kod, ad, q); }); if (r[1]) x.drawImage(P(r[1], 'o'), 0, 0); bas(cv, t, kes); return true; });
  }
  /* makam odası: yerlesim {duvar,perde,…}; foto=true → masa ve koltuk yok, kişiler ayakta; isim → isimliğe yazılır */
  /* 31.12.2026: parti bayrağı ve logosu. y._parti = { renk, amblem, kisa } sunucudan gelir (oyun.krk_yer); partisi olmayanda çizilmez. */
  var disR = new Map();
  function amblemResmi(a, renk) {
    var an = a + renk; if (disR.has(an)) return disR.get(an);
    var s = Promise.resolve().then(function () {
      var u = window.partiLogoAdres && window.partiLogoAdres(a); if (u) return fetch(u, { mode: 'cors', credentials: 'omit' }).then(function (r) { if (!r.ok) throw 0; return r.blob(); });
      var m = window.amblemSvg ? String(window.amblemSvg(a, renk)) : ''; if (m.indexOf('<svg') < 0) throw 0; m = m.slice(m.indexOf('<svg'), m.lastIndexOf('</svg>') + 6).replace('<svg', '<svg width="240" height="240"' + (m.indexOf('xmlns=') < 0 ? ' xmlns="http://www.w3.org/2000/svg"' : '') + ' color="' + renk + '"'); return new Blob([m], { type: 'image/svg+xml' });
    }).then(function (b) { return new Promise(function (ok, no) { var i = new Image(), q = URL.createObjectURL(b); i.onload = function () { ok(i); setTimeout(function () { URL.revokeObjectURL(q); }, 4000); }; i.onerror = no; i.src = q; }); }).catch(function () { return null; });
    disR.set(an, s); if (disR.size > 24) disR.delete(disR.keys().next().value); return s;
  }
  function partiCiz(x, y, P, B, L) {   /* B: bayrak direği, L: çerçeveli logo resmi */
    var h = hex(P.renk) || [70, 84, 140], acik = h[0] * .3 + h[1] * .59 + h[2] * .11 > 165, lg = /^logo\//.test(P.amblem || '');
    var bas_ = function (cx, cy, r, renk) { return amblemResmi(P.amblem, renk).then(function (i) { return function () { if (!i) return; x.save(); if (lg) { x.beginPath(); x.arc(cx, cy, r, 0, 7); x.clip(); } x.drawImage(i, cx - r, cy - r, r * 2, r * 2); x.restore(); }; }); };
    return Promise.all([B ? bas_(0, 0, 58, acik ? '#1b2140' : '#ffffff') : null, L ? bas_(207, 250, 80, P.renk || '#46548c') : null]).then(function (f) {
      if (L) { x.drawImage(L, 0, 0); f[1](); x.fillStyle = '#2a2f45'; x.font = '700 26px "Kurul Display","Arial Narrow",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'alphabetic'; x.fillText(String(P.kisa || '').toLocaleUpperCase('tr-TR').slice(0, 14), 207, 364, 290); }
      if (B) { x.drawImage(boyali(B, 'pbayrak', P.renk), 0, 0); x.save(); x.translate(207, 395); x.transform(1, -.62, 0, 1, 0, 0); x.globalAlpha = .95; f[0](); x.restore(); }
    });
  }
  /* duruş (y.poz): karakterin odadaki yeri [x, y, ölçek]; p1 masanın başında (olağan), p2 bayrağın yanında, p3 masanın önünde, p4 konuk karşılarken */
  var POZ = { p2: [790, 270, .68], p3: [640, 250, .98], p4: [400, 300, .66] };
  function pozKoy(x, ana, P) { var g = tuval(1000, 1120), f = g.getContext('2d'); f.imageSmoothingQuality = 'high'; f.drawImage(ana, P[0] - 450 * P[2], P[1], 900 * P[2], 1800 * P[2]); f.globalCompositeOperation = 'source-atop'; f.fillStyle = SAHNE.oda[4]; f.fillRect(0, 0, 1000, 1120); x.drawImage(g, 0, 0); }
  var ARKA = ['duvar', 'perde', 'sol', 'orta', 'yer', 'parti', 'bayrak'], ON = ['masa', 'masa_orta', 'masa_sol', 'masa_sag', 'isimlik', 'masa_on'];
  /* sec.celenk: duvarın önünde, koltuğun arkasında duran çelenk resmi (sec.celenkYaz: kuşağını yazar); sec.cicek: masadaki çiçek. Resimler cicekci.js odaEk'ten gelir. */
  function oda(cv, y, l, sec) {
    sec = sec || {}; y = y || {}; if (sec.celenk || sec.cicek) { y = Object.assign({}, y); if (sec.celenk) delete y.yer; if (sec.cicek) delete y.masa_sol; } var pz = !sec.foto && l && l.length === 1 && POZ[y.poz] ? y.poz : '', PR = y._parti && y._parti.amblem ? y._parti : null, A = sec.foto || pz === 'p4' ? ARKA : ARKA.concat('koltuk'), O = sec.foto || pz === 'p4' ? [] : ON, al = function (L) { return Promise.all(L.map(function (a) { return y[a] ? yukle('oda/' + String(y[a]).replace(/[^a-z_]/g, '') + '.webp') : null; })); };
    return Promise.all([al(A), al(O), kisiler(l)]).then(function (r) {
      if (!r[0][0]) return false; var t = tuval(1000, 1120), x = t.getContext('2d'), kisi = function () { (l || []).forEach(function (q, i) { if (!r[2][i]) return; if (pz) pozKoy(x, r[2][i], POZ[pz]); else kisiKoy(x, r[2][i], q.kod, 'oda', q); }); }, lg = y.sol === 'sol_logo';
      var ckn = 0, ck = function () { if (ckn || !sec.celenk) return; ckn = 1; x.drawImage(sec.celenk, 0, 0); if (sec.celenkYaz) sec.celenkYaz(x); };
      return A.reduce(function (s, a, n) { return s.then(function () { var i = r[0][n]; if (a === 'koltuk') ck(); if (a === 'parti' && i || a === 'sol' && lg) return PR && i ? partiCiz(x, y, PR, a === 'parti' ? i : null, a === 'sol' ? i : null) : null; if (i) x.drawImage(i, 0, 0); }); }, Promise.resolve()).then(function () {
      ck(); if (pz !== 'p3') kisi(); r[1].forEach(function (i) { if (i) x.drawImage(i, 0, 0); }); if (O.length && sec.cicek) x.drawImage(sec.cicek, 0, 0);
      if (O.length && y.isimlik && sec.isim) isimYaz(x, String(sec.isim), y.isimlik); if (pz === 'p3') kisi(); bas(cv, t, y.orta || pz === 'p3' ? [0, 0, 1000, 1120] : sec.kes, !!y.orta || pz === 'p3'); return t; });
    });
  }
  function isimYaz(x, ad, tur) { ad = ad.toLocaleUpperCase('tr-TR'); if (ad.length > 26) ad = ad.slice(0, 25).trim() + '…'; var I = KATMAN && KATMAN.isimlik || [325, 925, 212, 40, .012]; x.save(); x.translate(I[0], I[1]); x.rotate(I[4] || 0); x.textAlign = 'center'; x.textBaseline = 'middle'; var b = 34; do { x.font = '700 ' + b + 'px "Kurul Display","Arial Narrow",sans-serif'; b--; } while (x.measureText(ad).width > I[2] && b > 9); var kr_ = tur === 'ust_kristal'; x.fillStyle = kr_ ? 'rgba(20,16,30,.55)' : 'rgba(255,226,160,.45)'; x.fillText(ad, 0, 1.4); x.fillStyle = kr_ ? 'rgba(255,255,255,.95)' : 'rgba(52,28,6,.94)'; x.fillText(ad, 0, 0); x.restore(); }

  window.KRK = { az: az, buyuk: buyuk, adres: window.KRK_ADRES || ADRES, coz: coz, kodYap: kodYap, kodMu: kodMu, katman: katman, svg: svg, mini: mini, kur: kur, ciz: ciz, sahne: sahne, oda: oda, doldur: doldur, yukle: yukle, URUN: URUN, SAC_AD: SAC_AD, SAC_ORNEK: SAC_ORNEK, TEN: TEN, TEN_AD: TEN_AD, GOZ: GOZ, GOZ_AD: GOZ_AD, SAC_SIRA: SAC_SIRA, TEN_SIRA: TEN_SIRA };
})();
