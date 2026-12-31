/* =====================================================================
   31.12.2026 · PARTİ BİNASI (window.PBN) — Genel Merkez'in yeni ekranı: bina, içi görünen katlar, odalar, inşaat, partili buluşmaları.
   Ercan ön izlemeyi görüp "Yayına al" dedi. Sunucu: sql/zz_20261231_parti_binasi.sql (gm_bina, gm_oda…). Canlı Oyun Yönetimi › "Parti Binası" kapalıyken eski Genel Merkez ekranı açılır.
   Görseller: docs/bina/ (Pages'ten iner, pakete girmez); çizim kaynağı gelistirici/bina/OKU.md. Görsel değişirse SUR artırılır.
   Her görsel üç kattır: temel (.webp) + parti rengine boyanan yüzey (_m) + parti renginde ışık (_g); '_k' küçük boy. Kişiler oyuncuların kendi karakterleridir (KRK.az).
   genel_merkez.js'ten SONRA yüklenir; o dosyanın ekran(pid) işlevi önce buraya sorar.
   ===================================================================== */
(function () {
  'use strict';
  if (window.PBN) return;
  var ADR = 'https://feniksklein.github.io/Se-im-Online/bina/', SUR = '1', PARLAK = ["basin", "dis1", "dis2", "dis3", "dis4", "gb", "karsilama", "konferans", "medya", "myk", "secim", "teras"];
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var n = function (v) { return Number(v) || 0; }, g = function (a) { return typeof window[a] === 'function' ? window[a] : null; };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var tl = function (x) { return Math.round(n(x)).toLocaleString('tr-TR') + '\u00a0₺'; };
  var mt = function (x) { x = n(x); return x >= 1e6 ? (Math.floor(x / 1e4) / 100).toLocaleString('tr-TR') + '\u00a0milyon\u00a0₺' : tl(x); };
  var saat = function (z) { try { var d = new Date(z), b = d.toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }), h = new Date(simdi()).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }); return (b === h ? 'Bugün' : b) + ' ' + d.toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }).replace(':', '.'); } catch (_) { return ''; } };
  var S = { v: null, no: 0, bak: null, oda: null, od: null, fark: 0, sec: 'baskan', msj: 1 };
  function simdi() { return Date.now() + S.fark; }
  function kalan(z) { var s = Math.max(0, new Date(z).getTime() - simdi()) / 60000; return s < 1 ? 'birazdan' : s < 60 ? Math.ceil(s) + ' dakika' : s < 2880 ? Math.floor(s / 60) + ' saat' + (s < 600 && Math.round(s % 60) ? ' ' + Math.round(s % 60) + ' dakika' : '') : Math.floor(s / 1440) + ' gün'; }

  /* ---------------------------------------------------------------- odalar
     g: geniş · kz: kamera yüksekliği · y: duvardaki parti yazısı [x, derinlik, yükseklik, boy] · i: durulacak yerler [x, derinlik, zemin] (ad ve bedel sunucudan) */
  var O = {
    teras: { g: 1, i: [[-1.2, 1.1], [.45, 1.3], [2.35, 1.4], [-3.1, .9], [1.6, 2.4], [5, .9], [-.4, 2.6], [3.5, 2.6]], ne: 'Partinin çatıdaki buluşma yeri. Seçim gecesi herkes burada toplanır, sonuçları birlikte izler.', kim: 'Bütün partililer', sor: 'Genel başkan ve yardımcıları' },
    gb: { kd: 'Genel Başkan', i: [[.95, 1.7], [-.75, .75], [-1.9, 2.4], [2.0, .7]], ne: 'Genel başkanın odası. Konuklar burada kabul edilir.', kim: 'Bütün partililer', sor: 'Genel başkan' },
    myk: { kd: 'Yönetim Kurulu', kz: 1.8, i: [[2.2, .35], [-2.25, .4]], ne: 'Genel başkan ile yardımcılarının kapalı toplantı salonu. Kararlar oylanır ve karar defterine yazılır.', kim: 'Genel başkan ve yardımcıları', sor: 'Genel başkan' },
    gby: { i: [[-2.05, 1.55], [2, 1.6]], ne: 'Her genel başkan yardımcısının kendi masası. Kim hangi işten sorumlu, buradan görünür.', kim: 'Yardımcılar; partililer kapıyı çalabilir', sor: 'Genel başkan' },
    secim: { kd: 'Seçim Merkezi', kz: 1.8, i: [[0, 1], [2.35, .35], [-2.35, .4], [.05, 2.4]], ne: 'Partinin seçim masası. Başkanı boş ya da adayı eksik iller haritada görünür, seçim günü partililer sandığa çağrılır.', kim: 'Bütün partililer; il eksiklerini yönetim ve il başkanları görür', sor: 'Seçim İşleri yardımcısı' },
    basin: { kd: 'Basın Salonu', y: [[1.05, 4.35, 2.5, .5]], i: [[-1, 4, .16], [-.45, 1.9]], ne: 'Parti adına kürsüye çıkılan salon. Gazeteciler çağrılır, canlı soru sorulur.', kim: 'İzlemek herkese açık', sor: 'Tanıtım ve Medya yardımcısı' },
    medya: { kd: 'Medya Stüdyosu', i: [[-1, 2.5], [.35, 1.3], [2.3, .6], [-2.2, .8]], ne: 'Afişlerin ve pano görsellerinin hazırlandığı stüdyo. Parti afişleri buradan indirimli kiralanır.', kim: 'Bütün partililer', sor: 'Tanıtım ve Medya yardımcısı' },
    hukuk: { i: [[-.65, .7], [1.9, 2.3]], ne: 'Partinin davaları ve partililerin hukuk soruları burada toplanır.', kim: 'Bütün partililer', sor: 'Siyasi ve Hukuki İşler yardımcısı' },
    mali: { i: [[.55, 1.1], [-2.2, .8], [1.9, 1.3], [-.4, .5]], ne: 'Partinin parası nereden geldi, nereye gitti? Bağış hedefleri de burada açılır.', kim: 'Bütün partililer', sor: 'Mali İşler yardımcısı' },
    arge: { i: [[-2.2, .8], [2, .5]], ne: 'Partinin fikir odası. Kanun teklifleri ve seçim vaatleri önce burada tartışılıp yazılır.', kim: 'Bütün partililer', sor: 'Genel başkanın seçtiği yardımcı' },
    cagri: { kz: 1.95, i: [[2.35, .25], [-2.35, .3], [0, 1.45], [-1.3, 2.8]], ne: 'Birkaç gündür girmeyen partiliye haber verilen oda. Gönüllü olan herkes yardım edebilir.', kim: 'Teşkilat yetkilileri ve gönüllü partililer', sor: 'Teşkilat yardımcısı' },
    akademi: { i: [[1.45, 4.1], [-2.35, 1]], ne: 'Partililere oyunu ve siyaseti öğreten okul. Yeni gelen kısa sürede işi kapar.', kim: 'Bütün partililer', sor: 'Teşkilat yardımcısı' },
    genclik: { kd: 'Gençlik ve Kadın', i: [[.35, 1], [2.35, 2]], ne: 'Gençlik ve kadın kollarının ortak yeri. Kendi toplantılarını ve projelerini burada yaparlar.', kim: 'Kol üyeleri ve misafir partililer', sor: 'Kol başkanları' },
    konferans: { g: 1, kz: 2.05, y: [[0, 8.3, 2.35, .95]], i: [[0, 3.4], [-5.1, 1.4], [5.1, 1.4], [0, 1.2], [-5.1, 3.6], [5.1, 3.6]], ne: 'Partinin büyük salonu. Genel başkan burada bütün partililere seslenir; dinleyenler söz isteyebilir.', kim: 'Yerini ayırtan partililer', sor: 'Genel başkan ve yardımcıları' },
    lokal: { i: [[-.1, 3], [-1.5, .45], [.2, 1.5], [2.5, 1.6], [-.5, 1.1], [.5, .4], [-2.4, 2.4], [.4, 3.6]], ne: 'Partililerin günlük uğrak yeri. Bir masaya otur, sohbete katıl; her masa ayrı bir sohbettir.', kim: 'Bütün partililer', sor: 'Halkla İlişkiler yardımcısı' },
    muze: { i: [[-.45, 1.7], [2.4, 1]], ne: 'Partinin hafızası. Kurucular, eski genel başkanlar, kazanılan seçimler ve afişler burada durur.', kim: 'Herkes', sor: 'Tanıtım ve Medya yardımcısı' },
    karsilama: { g: 1, y: [[0, 5, 1.85, .8], [0, 3.15, .58, .26]], i: [[-1.5, 1.6], [1.75, 1.3], [-.95, 2.1], [2.35, 1.9], [4.6, 1.6], [-4.7, 2.6], [-2.3, .7], [.9, .8]], ne: 'Binanın girişi. Bugün kimler geldi, partide hangi saatte ne var, hepsi burada.', kim: 'Bütün partililer', sor: 'Teşkilat yardımcısı' },
    garaj: { g: 1, kz: 1.75, y: [[-3, 1.93, 1.1, .21], [3, 1.93, 1.1, .21]], i: [[-1.35, 1.5], [1.4, 1.3], [-5, 1.2], [4.4, .7]], ne: 'Miting otobüsleri, ses düzeni ve bayraklar burada bekler. Parti kasasından kalkan otobüsler indirimlidir.', kim: 'Bütün partililer', sor: 'Miting yetkisi olanlar' }
  };
  var KADEME = ['', 'Kuruluş Bürosu', 'Genel Merkez Binası', 'Genel Merkez Yerleşkesi', 'Büyük Genel Merkez'], KISA = ['', 'Kuruluş Bürosu', 'Genel Merkez', 'Yerleşke', 'Büyük Merkez'];
  /* dış görünüşte ışıklı tabelanın dört köşesi (çizimden) */
  var PANO = {"dis1": [[0.3285, 0.3549], [0.606, 0.3847], [0.606, 0.4387], [0.3285, 0.4175]], "dis2": [[0.3843, 0.202], [0.6552, 0.2628], [0.6552, 0.3139], [0.3843, 0.2606]], "dis3": [[0.3984, 0.1889], [0.6251, 0.2407], [0.6251, 0.2843], [0.3984, 0.2373]], "dis4": [[0.4134, 0.1511], [0.6082, 0.1985], [0.6082, 0.2381], [0.4134, 0.1939]]};

  /* ---------------------------------------------------------------- renk ve resim */
  function hex(r) { r = String(r || ''); return /^#[0-9a-f]{6}$/i.test(r) ? r : '#5d6ee8'; }
  function parlak(r) { r = hex(r); return (parseInt(r.substr(1, 2), 16) * 299 + parseInt(r.substr(3, 2), 16) * 587 + parseInt(r.substr(5, 2), 16) * 114) / 1000; }
  var yaz = function (r) { return parlak(r) > 150 ? '#10131f' : '#ffffff'; };
  var im = {};
  function al(y) { return im[y] || (im[y] = new Promise(function (ok) { var i = new Image(); i.onload = function () { ok(i); }; i.onerror = function () { delete im[y]; ok(null); }; i.src = ADR + y + '.webp?v=' + SUR; })); }
  function ciz(c, ad, renk) {
    renk = hex(renk); var im_ = ad + renk; if (c._is === im_) return; c._is = im_;
    Promise.all([al(ad), al(ad + '_m'), PARLAK.indexOf(ad.replace('_k', '')) >= 0 ? al(ad + '_g') : null]).then(function (r) {
      var a = r[0]; if (!a || c._is !== im_) { if (c._is === im_) c._is = null; return; }
      var w = a.naturalWidth, h = a.naturalHeight; c.width = w; c.height = h; var x = c.getContext('2d'); x.drawImage(a, 0, 0);
      var t = document.createElement('canvas'); t.width = w; t.height = h; var y = t.getContext('2d');
      var kat = function (q, mod, s, cik) { if (!q) return; y.globalCompositeOperation = 'source-over'; y.clearRect(0, 0, w, h); y.drawImage(q, 0, 0, w, h); if (cik) { y.globalCompositeOperation = 'destination-out'; y.drawImage(cik, 0, 0, w, h); } y.globalCompositeOperation = 'source-in'; y.fillStyle = renk; y.fillRect(0, 0, w, h); x.globalCompositeOperation = mod; x.globalAlpha = s; x.drawImage(t, 0, 0); x.globalAlpha = 1; };
      kat(r[1], 'multiply', 1); kat(r[2], 'screen', .95, r[1]); t.width = 1; c.classList.add('var');
    });
  }
  /* oda içindeki yer → resimdeki yer (çizimdeki kamerayla aynı) */
  function yer(o, x, d, z) { var w = o.g ? 11.4 : 5.6, D = o.g ? 9.339 : 7.4, k = o.kz || 1.62, s = D / (D + d); return { l: 50 + x * s / w * 100, t: (1 - (k + (z - k) * s) / 3.4) * 100, s: s / 3.4 * 100, c: s / w * 100 }; }

  /* ---------------------------------------------------------------- partililer: kendi karakterleri; aynı anda en çok 3 karakter hazırlanır */
  var kisiler = new Map(), sira = [], suren = 0;
  function boy(kod) {
    if (kisiler.has(kod)) return kisiler.get(kod);
    var s = new Promise(function (ok) { sira.push(function () { suren++; var son = function (u) { suren--; ok(u); (sira.shift() || function () {})(); };
      try { KRK.az(kod).then(function (c) { c.toBlob(function (b) { son(b ? URL.createObjectURL(b) : null); }, 'image/webp', .85); }, function () { son(null); }); } catch (_) { son(null); } }); if (suren < 3) sira.shift()(); });
    kisiler.set(kod, s); s.then(function (u) { if (!u) kisiler.delete(kod); }); if (kisiler.size > 90) { var ilk = kisiler.keys().next().value; kisiler.get(ilk).then(function (u) { if (u) setTimeout(function () { URL.revokeObjectURL(u); }, 60000); }); kisiler.delete(ilk); } return s;
  }
  function yuz(k, b) { try { return portre(k.kad, S.v && S.v.parti.renk, b || 34); } catch (_) { return ''; } }
  function icKisi(kod, liste, cok) {
    var o = O[kod]; if (!o || !liste || !liste.length) return ''; var ar = liste.slice(0, Math.min(o.i.length, cok)).map(function (k, i) { return [k, o.i[i]]; });
    return ar.sort(function (a, b) { return b[1][1] - a[1][1]; }).map(function (q) { var r = yer(o, q[1][0], q[1][1], q[1][2] || 0), st = 'left:' + r.l.toFixed(1) + '%;top:' + r.t.toFixed(1) + '%;height:' + (1.8 * r.s).toFixed(1) + '%';
      return q[0].kod && window.KRK ? '<img class="pbn-kis" alt="" data-kr="' + esc(q[0].kod) + '" style="' + st + '">' : '<span class="pbn-kis pbn-yuz" style="' + st + '">' + yuz(q[0], 30) + '</span>'; }).join('');
  }
  function duvar(kod) { var o = O[kod], k = S.v.parti.kisa; return (o.y || []).map(function (q) { var r = yer(o, q[0], q[1], q[2]), b = q[3] * Math.min(1, 4 / Math.max(3, k.length)); return '<span class="pbn-yz" style="left:' + r.l.toFixed(1) + '%;top:' + r.t.toFixed(1) + '%;font-size:' + (b * r.c).toFixed(2) + 'cqw">' + esc(k) + '</span>'; }).join(''); }
  /* ekrana girince çizilir: uzun sayfada yalnız görünen odaların resmi iner */
  var goz = null;
  function hazirla(kok) {
    if (!kok) return;
    var is = function (e) { if (e.dataset.pb) ciz(e, e.dataset.pb, e.dataset.pr || (S.v && S.v.parti.renk)); else if (e.dataset.kr) { var k = e.dataset.kr; boy(k).then(function (u) { if (u) e.src = u; else e.remove(); }); } };
    if (!goz && 'IntersectionObserver' in window) goz = new IntersectionObserver(function (l) { l.forEach(function (x) { if (x.isIntersecting) { goz.unobserve(x.target); is(x.target); } }); }, { rootMargin: '300px' });
    kok.querySelectorAll('canvas[data-pb],img[data-kr]').forEach(function (e) { if (goz) goz.observe(e); else is(e); });
  }
  var tuv = function (ad, sinif, renk) { return '<canvas class="' + (sinif || '') + '" data-pb="' + ad + '"' + (renk ? ' data-pr="' + esc(hex(renk)) + '"' : '') + ' aria-hidden="true"></canvas>'; };

  function stil() {
    if (document.getElementById('pbnStil')) return; var s = document.createElement('style'); s.id = 'pbnStil';
    s.textContent = [
      '.pbn{--p:#5d6ee8;--py:#fff;--sari:#f2c46d;--sol:#b1bad6;--ciz:rgba(160,178,230,.2);--kt:rgba(255,255,255,.055);font-size:16px;line-height:1.45;margin:-14px -14px 0}.pbn *{box-sizing:border-box;min-width:0}.pbn button{font:inherit;color:inherit;cursor:pointer}.pbn h2,.pbn h3{font-family:"Kurul Display","Arial Narrow",sans-serif;font-weight:700;line-height:1.12;margin:0}.pbn p{margin:0}',
      '.pbn canvas{opacity:0;transition:opacity .25s}.pbn canvas.var{opacity:1}',
      '.pbn-on{position:relative;background:#0b1230;overflow:hidden}.pbn-on>canvas{display:block;width:100%;aspect-ratio:1080/1080;object-fit:cover;object-position:50% 45%}.pbn-on.g3{box-shadow:inset 0 0 0 3px #f2c46d}.pbn-on.g2{box-shadow:inset 0 0 0 3px #dfe5f3}.pbn-on.g1{box-shadow:inset 0 0 0 3px #d0915a}',
      '.pbn-pano{position:absolute;left:0;top:0;width:600px;height:130px;transform-origin:0 0;display:flex;align-items:center;justify-content:center;font:700 118px/1 "Kurul Display","Arial Narrow",sans-serif;color:var(--py);white-space:nowrap;pointer-events:none;visibility:hidden}',
      '.pbn-ust{position:absolute;inset:0 0 auto;padding:14px 16px 34px;background:linear-gradient(#070b1ad0,#070b1a00);color:#fff}.pbn-ust h2{font-size:27px;overflow-wrap:anywhere}.pbn-ust p{font-size:14.5px;color:#d9dff3;margin-top:3px}',
      '.pbn-bak{position:absolute;inset:auto 10px 10px;background:#f2c46d;color:#241a05;border-radius:12px;padding:9px 12px;font-size:14.5px;font-weight:700;text-align:center}',
      '.pbn-b{display:flex;align-items:center;justify-content:center;width:100%;min-height:50px;padding:10px 14px;border:0;border-radius:14px;background:var(--p);color:var(--py)!important;font-weight:800!important;text-align:center;line-height:1.25}.pbn-b.iki{background:var(--kt);color:inherit!important;border:1px solid var(--ciz)}.pbn-b:disabled{opacity:.5}.pbn-b+.pbn-b{margin-top:9px}',
      '.pbn-k4{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:7px;padding:12px 14px 0}.pbn-k4 button{border:2px solid var(--ciz);background:var(--kt);border-radius:12px;overflow:hidden;padding:0 0 7px;text-align:center;font-size:13px;line-height:1.2;font-weight:700}.pbn-k4 canvas{display:block;width:100%;aspect-ratio:27/24;object-fit:cover;object-position:50% 45%}.pbn-k4 span{display:block;padding:6px 3px 0;overflow-wrap:anywhere}.pbn-k4 small{display:block;font-size:13px;font-weight:400;color:var(--sol)}.pbn-k4 [aria-current]{border-color:#f2c46d}',
      '.pbn-bl{padding:22px 14px 0}.pbn-bl>h2,.pbn-bl>h3{font-size:23px;margin-bottom:5px}.pbn-bl>p{color:var(--sol);font-size:15px;margin-bottom:12px}',
      '.pbn-pr{display:grid;grid-template-columns:1fr 1fr;gap:9px;margin-bottom:9px}.pbn-pr>div,.pbn-ku{background:var(--kt);border:1px solid var(--ciz);border-radius:14px;padding:11px 13px}.pbn-pr b{display:block;font:700 23px/1.15 "Kurul Display","Arial Narrow",sans-serif}.pbn-pr span{font-size:14px;color:var(--sol);display:block;line-height:1.3}',
      '.pbn-bi{margin:14px 8px 0;border:6px solid #2b3145;border-bottom-width:12px;border-radius:12px 12px 4px 4px;background:#2b3145;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px;grid-auto-flow:dense}',
      '.pbn-o{position:relative;overflow:hidden;border:0;border-radius:3px;background:#0c1020;text-align:left;aspect-ratio:5.6/3.4;padding:0;width:100%;container-type:inline-size;color:#fff!important}.pbn-o.g{grid-column:span 2;aspect-ratio:11.4/3.4}.pbn-o>canvas{position:absolute;inset:0;width:100%;height:100%}.pbn-o .et{position:absolute;inset:auto 0 0;padding:20px 8px 5px;background:linear-gradient(#070a1400,#070a14ee);display:flex;align-items:flex-end;gap:6px;justify-content:space-between;font-size:13.5px;font-weight:700;line-height:1.15;z-index:3}',
      '.pbn-o .nk{flex:none;display:flex;gap:3px;padding-bottom:3px}.pbn-nk{width:7px;height:7px;border-radius:50%;background:#ffffff4d}.pbn-nk.d{background:#f2c46d}.pbn-o.bos .et,.pbn-o.ins .et{inset:0;background:#070a1475;justify-content:center;align-items:center;text-align:center;padding:8px;font-size:14.5px}.pbn-o.bos em{font-style:normal;padding:9px 14px;border-radius:99px;background:var(--p);color:var(--py)}.pbn-o.ins .et{flex-direction:column;align-items:stretch;font-size:14px;gap:6px}.pbn-o.ins small{font-weight:400;font-size:13px}.pbn-o.sus>canvas{filter:brightness(.35) saturate(.5)}',
      '.pbn-cu{display:block;height:9px;border-radius:9px;background:rgba(255,255,255,.17);overflow:hidden}.pbn-cu i{display:block;height:100%;background:#f2c46d;border-radius:9px}.pbn-ze{height:14px;margin:0 8px;background:linear-gradient(#3a4056,#1a1f3000)}',
      '.pbn-kis{position:absolute;z-index:2;transform:translate(-50%,-97.5%);pointer-events:none;filter:drop-shadow(0 2px 3px #0008)}img.pbn-kis:not([src]){visibility:hidden}.pbn-yuz{display:flex;align-items:flex-end}.pbn-yuz>*{border-radius:50%}.pbn-yz{position:absolute;z-index:1;transform:translate(-50%,-50%);font-family:"Kurul Display","Arial Narrow",sans-serif;font-weight:700;color:var(--py);line-height:1;white-space:nowrap;pointer-events:none}',
      '.pbn-ga{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:9px}.pbn-ga button{background:var(--kt);border:1px solid var(--ciz);border-radius:14px;overflow:hidden;text-align:left;padding:0 0 10px}.pbn-ga canvas{display:block;width:100%;aspect-ratio:5.6/3.4;object-fit:cover}.pbn-ga b{display:block;padding:9px 11px 1px;font-size:15px;line-height:1.25;overflow-wrap:anywhere}.pbn-ga small{display:block;padding:0 11px;font-size:13.5px;line-height:1.35;color:var(--sol)}.pbn-ga .yk canvas{filter:saturate(.35) brightness(.6)}.pbn-ga .yk b::after{content:" Yakında";font-size:13px;color:#f2c46d;font-weight:700}',
      '.pbn-gr{overflow-x:auto;scrollbar-width:none;-webkit-overflow-scrolling:touch;overscroll-behavior-x:contain;background:#0b1024}.pbn-gr::-webkit-scrollbar{display:none}.pbn-sh{position:relative;container-type:inline-size;aspect-ratio:5.6/3.4;width:100%;overflow:hidden}.pbn-sh.g{aspect-ratio:11.4/3.4;width:203.5%}.pbn-sh>canvas{position:absolute;inset:0;width:100%;height:100%}.pbn-ip{text-align:center;font-size:14px;color:var(--sol);padding-top:7px}',
      '.pbn-il{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:12px}.pbn-il div{background:var(--kt);border-radius:12px;padding:10px 12px;font-size:15px;line-height:1.35;font-weight:700}.pbn-il small{display:block;font-weight:400;font-size:14px;color:var(--sol)}',
      '.pbn-sv{border:1px solid var(--ciz);border-radius:14px;overflow:hidden}.pbn-sv div{display:flex;gap:10px;padding:11px 13px;border-top:1px solid var(--ciz);font-size:15px;line-height:1.4}.pbn-sv div:first-child{border:0}.pbn-sv b{flex:none;width:74px;color:var(--sol);font-size:14.5px}.pbn-sv .bu{background:#f2c46d1f}.pbn-sv .bu b{color:#f2c46d}.pbn-sv small{display:block;color:var(--sol);font-size:14px}',
      '.pbn-st{display:flex;align-items:center;gap:10px;width:100%;min-height:52px;padding:8px 0;border:0;border-top:1px solid var(--ciz);background:none;text-align:left}.pbn-st:first-child{border-top:0}.pbn-st>span{flex:1;overflow-wrap:anywhere;line-height:1.3}.pbn-st small{display:block;font-size:14px;color:var(--sol)}.pbn-st>i{font-style:normal;font-weight:700;flex:none;text-align:right}',
      '.pbn-ms{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}.pbn-ms button{min-height:62px;border:1px solid var(--ciz);border-radius:14px;background:var(--kt);text-align:left;padding:9px 12px;line-height:1.3}.pbn-ms b{display:block}.pbn-ms small{font-size:14px;color:var(--sol)}.pbn-ms .do{border-color:#4fd69b;background:rgba(79,214,155,.1)}.pbn-ms .do small{color:#8fe6bf}',
      '.pbn-sg{display:flex;gap:7px;overflow-x:auto;scrollbar-width:none;margin:0 -14px 10px;padding:0 14px}.pbn-sg button{flex:none;min-height:44px;padding:0 14px;border-radius:22px;border:1px solid var(--ciz);background:var(--kt);font-weight:650;font-size:15px}.pbn-sg [aria-pressed=true]{background:#f3f5fc;color:#10152a}.pbn-tu{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin:10px 0}.pbn-tu button{min-height:46px;border-radius:12px;border:1px solid var(--ciz);background:var(--kt);font-weight:650}.pbn-ha{display:block;width:100%;height:auto;margin:4px 0 8px}.pbn-ha path{stroke:#0b1024;stroke-width:1.2}',
      '.pbn-rd{display:flex;gap:11px;align-items:flex-start;width:100%;text-align:left;border:1px solid var(--ciz);border-radius:14px;background:var(--kt);padding:12px 13px;margin-top:8px;line-height:1.4;min-height:52px}.pbn-rd i{flex:none;width:20px;height:20px;border-radius:50%;border:2px solid #8f9bc4;margin-top:1px}.pbn-rd[aria-checked=true]{border-color:var(--p)}.pbn-rd[aria-checked=true] i{border:6px solid var(--p);background:#fff}',
      '.pbn-ay{display:grid;gap:10px}.pbn-ay .c{display:grid;grid-template-columns:58px 1fr;gap:4px 9px;align-items:center;font-size:14px}.pbn-ay u{display:block;height:15px;border-radius:4px;background:#4fd69b;text-decoration:none}.pbn-ay u.e{background:#ff8a7a}.pbn-nt{font-size:14.5px;color:var(--sol);line-height:1.45;margin-top:9px!important}.pbn-yv{display:flex;flex-wrap:wrap;gap:6px}.pbn-yv>button{border:0;background:none;padding:0;width:44px;height:44px;border-radius:50%;overflow:hidden}',
      '.pbn-fr label{display:block;font-size:15px;font-weight:700;margin:12px 0 6px}.pbn-fr input,.pbn-fr select{display:block;width:100%;font:inherit;font-size:16px;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid rgba(160,178,230,.35);background:#10172f;color:#fff;color-scheme:dark}.pbn-fr option{background:#10172f;color:#fff}.pbn-fr .he{color:#ff9b8f;font-size:15px;min-height:20px;margin-top:8px}',
      '#gmzParti .pbn-kc{display:block;width:100%;height:auto;aspect-ratio:16/10;object-fit:cover;object-position:50% 48%}',
      '.pbn-al{padding:18px 14px 26px}@media(prefers-reduced-motion:reduce){.pbn canvas{transition:none}}'
    ].join('\n'); document.head.appendChild(s);
  }
  function kap(h) { var r = hex(S.v.parti.renk); return '<div class="pbn" style="--p:' + r + ';--py:' + yaz(r) + '">' + h + '</div>'; }
  /* Ekranı çizer. oto: dakikalık tazeleme; kesintisiz_ekran.js oyuncu meşgulse bunu atlar (o zaman false döner, düğmeler ikinci kez bağlanmaz). Oyuncunun açtığı/bastığı işin sonucu hep çizilir. */
  function goster(baslik, h, oto) {
    var k0 = kok(), z = window.SO_KESINTISIZ; if (!oto && z) { z.eylem = Date.now(); z.oto = 0; }
    iskelet(baslik, kap(h), { geri: true }); var k = kok(); if (!k || k === k0) return null; hazirla(k); bagla(k); return k;
  }
  var kok = function () { return document.querySelector('#icerik .pbn'); };
  function kat(k) { return (S.v.katalog || []).find(function (x) { return x.kod === k; }) || {}; }
  function od(k) { return (S.v.odalar || []).find(function (x) { return x.kod === k; }); }
  function sev(k) { return k === 'karsilama' || k === 'gb' ? 1 : (od(k) || {}).sev || 0; }

  /* ---------------------------------------------------------------- ANA EKRAN */
  function yukle(pid) { return rpc('gm_bina', pid == null ? {} : { p_parti: +pid }).then(function (v) { if (v && v.simdi) S.fark = new Date(v.simdi).getTime() - Date.now(); S.vz = Date.now(); return v; }); }
  /* genel_merkez.js çağırır; kapalıysa false döner ve eski ekran açılır */
  function ekran(pid) {
    stil(); var no = ++S.no, ayni = S.v && (pid == null ? S.v.uyeyim : +S.v.parti.id === +pid);
    if (ayni) anaCiz(); else iskelet('Genel Merkez', '<div class="yukleniyor">Yükleniyor…</div>', { geri: true });
    return yukle(pid).then(function (v) {
      if (no !== S.no) return true; if (!v || !v.acik) { S.v = null; return false; }
      if (!ayni) { S.bak = null; } var ilk = JSON.stringify(v, function (k, x) { return k === 'simdi' ? 0 : x; }); if (ayni && ilk === S.son && kok()) { S.v = v; return true; } S.v = v; S.son = ilk; anaCiz(); return true;
    });
  }
  function binaHtml() {
    var v = S.v, L = (v.odalar || []).map(function (x) { return x.kod; }).concat(['gb', 'karsilama']).sort(function (a, b) { return kat(b).sira - kat(a).sira; }), bos = v.uyeyim ? Math.max(0, v.hak - v.dolu) : 0, h = '', bosH = '';
    var tek = (L.filter(function (k) { return !O[k].g; }).length + bos) % 2;
    for (var i = 0; i < bos; i++) bosH += '<button type="button" class="pbn-o bos' + (tek && !i ? ' g' : '') + '" data-pbn="sec">' + tuv('bos_k') + '<span class="et"><em>' + (v.yetkili ? 'Oda yap' : 'Oda öner') + '</em></span></button>';
    if (!bosH && tek) bosH = '<div class="pbn-o g" style="opacity:.55">' + tuv('bos_k') + '</div>';
    L.forEach(function (k) {
      var o = O[k], q = od(k), kt = kat(k); if (!o) return; if (k === 'karsilama') h += bosH;
      if (q && q.hedef && !q.sev) { var t = new Date(q.bit) - new Date(q.bas), y = Math.max(4, Math.min(100, 100 - (new Date(q.bit) - simdi()) / t * 100)); h += '<button type="button" class="pbn-o ins' + (o.g ? ' g' : '') + '" data-pbn="oda" data-k="' + k + '">' + tuv('bos_k') + '<span class="et"><span>' + esc(o.kd || kt.ad) + ' yapılıyor</span><span class="pbn-cu"><i style="width:' + y.toFixed(0) + '%"></i></span><small>' + kalan(q.bit) + ' kaldı</small></span></button>'; return; }
      var s = sev(k), ki = (v.kisiler || []).filter(function (x) { return x.oda === k; });
      h += '<button type="button" class="pbn-o' + (o.g ? ' g' : '') + (q && q.kapali ? ' sus' : '') + '" data-pbn="oda" data-k="' + k + '">' + tuv(k + '_k') + duvar(k) + (q && q.kapali ? '' : icKisi(k, ki, o.g ? 6 : 3)) + '<span class="et"><span>' + esc(o.kd || kt.ad) + (q && q.kapali ? '<br><small style="font-weight:400;color:#ffb3a8">gideri ödenmedi</small>' : q && q.hedef ? '<br><small style="font-weight:400">büyüyor</small>' : '') + '</span>' + (kt.azami > 1 ? '<span class="nk">' + [1, 2, 3].map(function (a) { return '<i class="pbn-nk' + (a <= s ? ' d' : '') + '"></i>'; }).join('') + '</span>' : '') + '</span></button>';
    }); return h;
  }
  function anaCiz() {
    var v = S.v, pa = v.parti, kd = S.bak || v.kademe, h;
    h = '<section class="pbn-on g' + n(v.prestij) + '">' + tuv('dis' + kd) + '<div class="pbn-pano" aria-hidden="true">' + esc(pa.kisa) + '</div><div class="pbn-ust"><h2>' + esc(pa.kisa) + ' Genel Merkezi</h2><p>' + esc(pa.ad) + ' · ' + KADEME[v.kademe] + (n(v.icerde) ? ' · içeride ' + n(v.icerde) + ' kişi' : '') + '</p></div>' + (S.bak && S.bak !== v.kademe ? '<div class="pbn-bak">' + KADEME[S.bak] + ' böyle görünecek</div>' : '') + '</section>' +
      '<div class="pbn-k4">' + [1, 2, 3, 4].map(function (k) { return '<button type="button" data-pbn="bak" data-k="' + k + '"' + (k === kd ? ' aria-current="true"' : '') + '>' + tuv('dis' + k + '_k') + '<span>' + KISA[k] + '<small>' + (k < v.kademe ? 'yapıldı' : k === v.kademe ? 'şimdi' : [4, 8, 12, 16][k - 1] + ' oda') + '</small></span></button>'; }).join('') + '</div>';
    var ins = (v.odalar || []).filter(function (x) { return x.hedef; });
    h += '<section class="pbn-bl"><h2>Binanın içi</h2><p>' + (v.uyeyim ? v.yetkili ? 'Odaya dokun, içeri gir. Boş yere dokununca hangi odayı yaptıracağını seçersin.' : 'Odaya dokun, içeri gir. Boş yer için genel başkana oda önerebilirsin.' : 'Bu partinin odalarını dışarıdan görüyorsun. İçeri yalnız partililer girer.') + '</p>' +
      '<div class="pbn-pr"><div><b>' + v.dolu + ' / ' + v.hak + '</b><span>oda hakkı kullanıldı</span></div><div><b>' + mt(v.fon) + '</b><span>inşaat fonunda' + (v.kasa != null ? '<br>kasada ' + mt(v.kasa) : '') + '</span></div></div>' + (v.uyeyim ? '<button type="button" class="pbn-b' + (ins.length && !v.el_verdim ? ' iki' : '') + '" data-pbn="katki">Binaya katkı yap</button>' : '') +
      (v.uyeyim && ins.length ? v.el_verdim ? '<p class="pbn-nt">Bugün inşaata el verdin. Yarın yine gelebilirsin.</p>' : ins.map(function (x) { return '<button type="button" class="pbn-b" data-pbn="el" data-k="' + x.kod + '">' + esc(kat(x.kod).ad) + ' inşaatına el ver</button>'; }).join('') + '<p class="pbn-nt">El vermek ücretsizdir, inşaatı hızlandırır. Günde bir kez.</p>' : '') + '</section>';
    h += '<div class="pbn-bi">' + binaHtml() + '</div><div class="pbn-ze"></div>';
    var kal = (v.katalog || []).filter(function (x) { return x.bedel && !od(x.kod); });
    if (kal.length) h += '<section class="pbn-bl"><h2>Yapılabilecek odalar</h2><p>Dokun, içini gör. Her parti kendi seçtiği odaları yapar.</p><div class="pbn-ga">' + galeri(kal) + '</div></section>';
    h += '<section class="pbn-al"><button type="button" class="pbn-b iki" data-pbn="eski">Bina hedefleri, donanım ve bağışçılar</button><button type="button" class="pbn-b iki" data-pbn="kural">Odalar nasıl işler?</button></section>';
    if (goster('Genel Merkez', h)) pano();
  }
  function galeri(L) { return L.slice().sort(function (a, b) { return b.acik - a.acik || n(b.oneri) - n(a.oneri) || b.sira - a.sira; }).map(function (x) { return '<button type="button" data-pbn="oda" data-k="' + x.kod + '" class="' + (x.acik ? '' : 'yk') + '">' + tuv(x.kod + '_k') + '<b>' + esc(x.ad) + '</b><small>' + mt(x.bedel[0]) + (x.hak > 1 ? ' · 2 oda hakkı' : '') + (n(x.oneri) ? '<br>' + n(x.oneri) + ' partili istiyor' : '') + '</small></button>'; }).join(''); }
  /* tabeladaki parti adı: dört köşeye oturtulur */
  function pano() {
    var e = document.querySelector('.pbn-pano'); if (!e) return; var cv = e.previousElementSibling, q = PANO['dis' + (S.bak || S.v.kademe)], W = cv.clientWidth; if (!q || !W) return;
    var H = W * 1240 / 1080, ust = (H - cv.clientHeight) * .45, p = q.map(function (a) { return [a[0] * W, a[1] * H - ust]; }), w = 600, h = 130, x0 = p[0][0], y0 = p[0][1], x1 = p[1][0], y1 = p[1][1], x2 = p[2][0], y2 = p[2][1], x3 = p[3][0], y3 = p[3][1];
    var a = x1 - x2, b = x3 - x2, c = y1 - y2, d = y3 - y2, sx = x0 - x1 + x2 - x3, sy = y0 - y1 + y2 - y3, de = a * d - b * c, g1 = (sx * d - b * sy) / de, k = (a * sy - sx * c) / de;
    e.style.transform = 'matrix3d(' + [(x1 - x0 + g1 * x1) / w, (y1 - y0 + g1 * y1) / w, 0, g1 / w, (x3 - x0 + k * x3) / h, (y3 - y0 + k * y3) / h, 0, k / h, 0, 0, 1, 0, x0, y0, 0, 1].join(',') + ')'; if (S.v.parti.kisa.length > 6) e.style.fontSize = '86px'; e.style.visibility = 'visible';
  }
  window.addEventListener('resize', function () { if (document.querySelector('.pbn-pano')) pano(); });

  /* ---------------------------------------------------------------- ODA */
  var kv = function (k, d) { return '<div class="pbn-il"><div><small>Kim girer?</small>' + esc(O[k].kim) + '</div><div><small>Sorumlusu</small>' + esc(O[k].sor) + '</div></div>'; };
  var satir = function (k, alt, sag) { return '<button type="button" class="pbn-st" data-pbn="kisi" data-kad="' + esc(k.kad) + '">' + yuz(k, 36) + '<span><b>' + esc(k.ad) + '</b>' + (alt ? '<small>' + alt + '</small>' : '') + '</span>' + (sag != null ? '<i>' + sag + '</i>' : '') + '</button>'; };
  var bol = function (b, h) { return '<section class="pbn-bl"><h3>' + b + '</h3>' + h + '</section>'; };
  function odaEkrani(k, oto) {
    stil(); var no = oto === true ? S.no : ++S.no; if (S.oda !== k) { S.oda = k; S.od = null; } if (!S.v || !O[k]) return iskelet('Genel Merkez', '<div class="yukleniyor">Yükleniyor…</div>', { geri: true });
    if (oto !== true) odaCiz();
    /* bina bilgisi eskidiyse (inşaat bu arada bitmiş olabilir) tazelenir; odanın durumu değiştiyse baştan çizilir */
    if (oto !== true && Date.now() - S.vz > 15000) { S.vz = Date.now(); var e0 = JSON.stringify(od(k) || 0); yukle(S.v.parti.id).then(function (v) { if (!v || !v.acik || !S.v || v.parti.id !== S.v.parti.id) return; S.v = v; S.son = null; if (no === S.no && kok() && JSON.stringify(od(k) || 0) !== e0) odaEkrani(k); }, function () {}); }
    if (!S.v.uyeyim || !sev(k) || (od(k) || {}).kapali) return;
    rpc('gm_oda', { p_oda: k }).then(function (d) { if (no !== S.no) return; if (d.simdi) S.fark = new Date(d.simdi).getTime() - Date.now(); S.od = d; odaCiz(oto === true); try { if (!D.canli) D.canli = setInterval(function () { if (S.oda === k && no === S.no && kok() && !document.querySelector('#modal') && !document.hidden) odaEkrani(k, true); }, 75000); } catch (_) {} }, function (x) { if (no === S.no && oto !== true) tst(hata(x), true); });
  }
  function odaCiz(oto) {
    var k = S.oda, v = S.v, o = O[k], kt = kat(k), q = od(k), s = sev(k), d = S.od, h, alt = '';
    var ki = d && d.kisiler || (v.kisiler || []).filter(function (x) { return x.oda === k; }), ek = document.querySelector('.pbn-gr'), sol = ek && S.solOda === k ? ek.scrollLeft : null; S.solOda = k;
    h = '<div class="pbn-gr"><div class="pbn-sh' + (o.g ? ' g' : '') + '"' + (q && q.kapali ? ' style="filter:brightness(.4)"' : '') + '>' + tuv(k) + duvar(k) + (s ? icKisi(k, ki, 8) : '') + '</div></div>' + (o.g ? '<p class="pbn-ip">Salonu gezmek için resmi yana kaydır</p>' : '') +
      '<section class="pbn-bl"><p style="font-size:17px;color:inherit;margin:0">' + esc(o.ne) + '</p>' + (q && q.hedef ? '<div class="pbn-ku" style="margin-top:12px"><b>' + (q.sev ? q.hedef + '. seviyeye büyüyor' : 'İnşaat sürüyor') + '</b><p class="pbn-nt" style="margin-top:3px!important">' + kalan(q.bit) + ' kaldı · ' + n(q.el) + ' partili el verdi</p></div>' : '') + (q && q.kapali ? '<div class="pbn-ku" style="margin-top:12px;border-color:#ff9b8f">Bu odanın haftalık gideri ödenmedi. Ödenince ışıkları yanar ve çalışır.</div>' : '') + '</section>';
    if (s && v.uyeyim && !(q && q.kapali)) h += d ? '<div id="pbnIs">' + (VERI_[k] ? VERI_[k](d.veri || {}, s) : '') + '</div>' : '<div class="yukleniyor" style="padding:26px">Yükleniyor…</div>';
    if (s && ki.length && d) h += bol('Şu an burada', '<div class="pbn-yv">' + ki.map(function (x) { return '<button type="button" data-pbn="kisi" data-kad="' + esc(x.kad) + '" aria-label="' + esc(x.ad) + '">' + yuz(x, 44) + '</button>'; }).join('') + '</div>');
    if (kt.azami > 1) h += bol('Büyüdükçe ne kazandırır?', '<div class="pbn-sv">' + (kt.sev || []).map(function (x, i) { return '<div class="' + (s === i + 1 ? 'bu' : '') + '"><b>' + (i + 1) + '. seviye</b><span>' + esc(x) + '<small>' + mt(kt.bedel[i]) + (s === i + 1 ? ' · şimdi' : '') + '</small></span></div>'; }).join('') + '</div>');
    h += '<section class="pbn-bl">' + kv(k) + '</section>';
    if (v.uyeyim) {
      if (q && q.kapali) alt = v.yetkili ? '<button type="button" class="pbn-b" data-pbn="gider" data-k="' + k + '">Gideri öde · ' + tl(kt.bedel[q.sev - 1] * .02) + '</button>' : '';
      else if (q && q.hedef) alt = v.el_verdim ? '' : '<button type="button" class="pbn-b" data-pbn="el" data-k="' + k + '">İnşaata el ver</button>';
      else if (kt.bedel && s < kt.azami) {
        if (!kt.acik) alt = '<p class="pbn-nt" style="margin:0 0 10px!important">Bu oda yakında açılacak. Şimdilik yapılamaz; istediğini belli edebilirsin.</p>';
        alt += kt.acik && v.yetkili ? '<button type="button" class="pbn-b' + (s ? ' iki' : '') + '" data-pbn="yap" data-k="' + k + '">' + (s ? 'Büyüt' : 'Bu odayı yaptır') + ' · ' + mt(kt.bedel[s]) + '</button>' : !s ? '<button type="button" class="pbn-b" data-pbn="oner" data-k="' + k + '"' + (v.onerim === k ? ' disabled' : '') + '>' + (v.onerim === k ? 'Bu odayı istiyorsun' : 'Bu odayı istiyorum') + (n(kt.oneri) ? ' (' + n(kt.oneri) + ')' : '') + '</button>' : '';
      }
    }
    h += '<section class="pbn-al">' + alt + '</section>'; var kk = goster(esc(kt.ad || 'Oda'), h, oto); if (!kk) return;
    var gr = kk.querySelector('.pbn-gr'); if (o.g && gr) gr.scrollLeft = sol != null ? sol : (gr.scrollWidth - gr.clientWidth) / 2;
  }
  /* odaların çalışan kısmı */
  var TUR = { aday: 'Adaylık ücretleri', bagis: 'Bağışlar', genel_merkez: 'Genel merkez', miting: 'Mitingler', stant: 'Seçim stantları', kampanya: 'Kampanya ve afiş', lansman: 'Aday tanıtımı', il_odenek: 'İl ödenekleri', teskilat: 'İl teşkilatları', teskilat_uye: 'Teşkilat üyelikleri', yardim: 'Hazine yardımı', kurum_bagisi: 'Kurumlara bağış', gider: 'Öteki giderler', hukuk: 'Hukuk', hedef: 'Haftalık hedef ödülü', iade: 'İadeler', kurulus: 'Kuruluş', birlesme: 'Birleşme', yatirim_al: 'Yatırım alışı', yatirim_sat: 'Yatırım satışı' };
  function bulusmaHtml(d, k) {
    var b = d.bulusma, h = '', ter = k === 'teras';
    if (d.gece) h += '<div class="pbn-ku"><b>Seçim gecesi açık</b><p class="pbn-nt" style="margin-top:3px!important">Teras bu gece bütün partililere açık. Sonuçları birlikte izleyin.</p></div><button type="button" class="pbn-b" style="margin-top:9px" data-pbn="sohbet" data-s="oda:teras">Terasa çık</button>';
    if (!b) return bol(ter ? 'Kutlama ve buluşma' : 'Buluşma', h + (d.gece ? '' : '<p class="pbn-nt" style="margin-top:0!important">Planlı bir buluşma yok.</p>') + (d.kurar ? '<button type="button" class="pbn-b" style="margin-top:9px" data-pbn="kur" data-k="' + k + '">Buluşma kur</button><p class="pbn-nt">Bu hafta ' + n(d.hafta_kul) + ' / ' + n(d.hafta_hak) + ' buluşma · salon ' + n(d.kapasite).toLocaleString('tr-TR') + ' kişilik</p>' : '<p class="pbn-nt">Buluşmayı genel başkan ve yardımcıları kurar; sana bildirim gelir.</p>'));
    h += '<div class="pbn-ku"><b style="font-size:18px">' + esc(b.konu) + '</b><p class="pbn-nt" style="margin-top:3px!important">' + (b.canli ? 'Şu an sürüyor · ' + kalan(b.bit) + ' sonra biter' : saat(b.bas)) + '<br>Düzenleyen: ' + esc((b.duzenleyen || {}).ad || '') + '<br>' + n(b.yer) + ' / ' + n(b.kapasite).toLocaleString('tr-TR') + ' kişi</p></div>';
    if (b.canli && (b.yerim || b.konusur)) h += '<button type="button" class="pbn-b" style="margin-top:9px" data-pbn="sohbet" data-s="oda:' + k + '">Salona gir</button>' + (!ter && !b.konusur ? '<button type="button" class="pbn-b iki" data-pbn="bul" data-i="iste"' + (b.istedim ? ' disabled' : '') + '>' + (b.istedim ? 'Söz istedin, sıranı bekle' : 'Söz iste') + '</button>' : '');
    else if (!b.yerim) h += '<button type="button" class="pbn-b" style="margin-top:9px" data-pbn="bul" data-i="yer">Yerimi ayırt</button>';
    else h += '<p class="pbn-nt">Yerin hazır. Başlamadan haber vereceğiz.</p>';
    if (b.yerim && !b.canli) h += '<button type="button" class="pbn-b iki" style="margin-top:9px" data-pbn="bul" data-i="birak">Yerimi bırak</button>';
    if (b.yonetir) h += '<button type="button" class="pbn-b iki" data-pbn="bul" data-i="iptal">' + (b.canli ? 'Buluşmayı bitir' : 'Buluşmayı iptal et') + '</button>';
    h = bol(ter ? 'Kutlama ve buluşma' : 'Buluşma', h);
    if (!ter && b.yonetir && (b.isteyen || []).length) h += bol('Söz sırası', b.isteyen.map(function (x) { return '<div class="pbn-st">' + yuz(x, 36) + '<span><b>' + esc(x.ad) + '</b><small>' + (x.soz ? 'Söz onda' : 'Söz istiyor') + '</small></span><button type="button" class="pbn-b' + (x.soz ? ' iki' : '') + '" style="width:auto;min-height:44px;margin:0" data-pbn="bul" data-i="' + (x.soz ? 'sus' : 'soz') + '" data-kad="' + esc(x.kad) + '">' + (x.soz ? 'Geri al' : 'Söz ver') + '</button></div>'; }).join(''));
    if ((d.koltuk || []).length) h += bol('Yerini ayırtanlar', '<div class="pbn-yv">' + d.koltuk.map(function (x) { return '<button type="button" data-pbn="kisi" data-kad="' + esc(x.kad) + '" aria-label="' + esc(x.ad) + '">' + yuz(x, 44) + '</button>'; }).join('') + '</div>');
    return h;
  }
  var VERI_ = {
    karsilama: function (d) {
      return '<section class="pbn-bl">' + (d.yazdim ? '<div class="pbn-ku">Bugün deftere adını yazdın. ' + (n(d.bugun) > 1 ? 'Seninle birlikte ' + n(d.bugun) + ' partili uğradı.' : 'İlk uğrayan sensin.') + '</div>' : '<button type="button" class="pbn-b" data-pbn="defter">Deftere adını yaz</button>') + '</section>' +
        ((d.program || []).length ? bol('Yaklaşan program', d.program.map(function (x) { return '<div class="pbn-st"><span><b>' + esc(x.ad) + '</b><small>' + (x.tur === 'miting' ? esc(x.yer) + ' mitingi' : esc(x.yer)) + '</small></span><i>' + saat(x.bas) + '</i></div>'; }).join('')) : '') +
        ((d.liste || []).length ? bol('Bugün uğrayanlar', d.liste.slice(0, 6).map(function (x) { return satir(x, null, saat(x.zaman).replace('Bugün ', '')); }).join('')) : '') + ((d.ay || []).length ? bol('Bu ay en çok uğrayanlar', d.ay.map(function (x) { return satir(x, null, n(x.n) + ' gün'); }).join('')) : '');
    },
    gb: function (d) { var b = d.gb; return b ? '<section class="pbn-bl">' + satir(b, 'Genel Başkan') + (g('randevuIste') && !S.v.gb_mi ? '<button type="button" class="pbn-b" data-pbn="gorus" data-kad="' + esc(b.kad) + '">Görüşme iste</button>' : '') + (S.v.gb_mi && g('gbmAc') ? '<button type="button" class="pbn-b" data-pbn="git" data-f="gbmAc">Makam masana geç</button>' : '') + '</section>' : '<section class="pbn-bl"><div class="pbn-ku">Partinin şu an genel başkanı yok.</div></section>'; },
    lokal: function (d) { return bol('Masalar', '<div class="pbn-ms">' + (d.masalar || []).slice().sort(function (a, b) { return n(b.kisi) - n(a.kisi) || a.no - b.no; }).map(function (m) { return '<button type="button" class="' + (n(m.kisi) ? 'do' : '') + '" data-pbn="sohbet" data-s="oda:lokal-' + n(m.no) + '"><b>' + esc(m.ad) + '</b><small>' + (n(m.kisi) ? n(m.kisi) + ' kişi sohbette' : 'Boş, sen başlat') + '</small></button>'; }).join('') + '</div>' + (window.SALON && SALON.ac ? '<button type="button" class="pbn-b iki" style="margin-top:12px" data-pbn="salon">Tavla, okey ve öteki oyunlar</button>' : '')); },
    konferans: function (d) { return bulusmaHtml(d, 'konferans'); }, teras: function (d) { return bulusmaHtml(d, 'teras'); },
    medya: function (d) { return '<section class="pbn-bl"><div class="pbn-ku"><b>Pano kirasında %' + n(d.indirim) + ' indirim</b><p class="pbn-nt" style="margin-top:3px!important">Parti adına hazırlanan afişlerde geçer. Kiralarken görünen tutardan, ödeme sırasında kendiliğinden düşer.</p></div>' + (g('reklamPanolariEkrani') ? '<button type="button" class="pbn-b" style="margin-top:9px" data-pbn="git" data-f="reklamPanolariEkrani">Afiş ve panolara git</button>' : '') + '</section>'; },
    garaj: function (d) { var m = d.mitingler || []; return '<section class="pbn-bl"><div class="pbn-ku"><b>Miting otobüsünde %' + n(d.indirim) + ' indirim</b><p class="pbn-nt" style="margin-top:3px!important">Parti kasasından kaldırılan otobüslerde geçer; fiyatlar indirimli görünür.</p></div></section>' + bol('Yaklaşan parti mitingleri', m.length ? m.map(function (x) { return '<button type="button" class="pbn-st" data-pbn="miting" data-id="' + n(x.id) + '"><span><b>' + esc(x.ad) + '</b><small>' + esc(x.il) + ' · ' + saat(x.bas) + '</small></span><i>' + n(x.otobus) + ' otobüs</i></button>'; }).join('') : '<p class="pbn-nt" style="margin-top:0!important">Planlı parti mitingi yok.</p>'); },
    mali: function (d) {
      var ac = (d.hedefler || []).filter(function (x) { return x.durum === 'acik'; }), h = (d.hedefler || []).map(function (x) { var y = Math.min(100, n(x.toplanan) / n(x.tutar) * 100); return '<div class="pbn-ku" style="margin-bottom:9px"><b>' + esc(x.ad) + '</b><p class="pbn-nt" style="margin:3px 0 7px!important">' + tl(x.toplanan) + ' / ' + tl(x.tutar) + (x.durum === 'tamam' ? ' · tamamlandı' : x.durum === 'kapali' ? ' · kapatıldı' : '') + '</p><span class="pbn-cu"><i style="width:' + Math.max(2, y).toFixed(0) + '%"></i></span>' + (x.durum === 'acik' ? '<button type="button" class="pbn-b" style="margin-top:10px" data-pbn="hbagis" data-id="' + n(x.id) + '">Bağış yap</button>' + (d.acar ? '<button type="button" class="pbn-b iki" data-pbn="hkapat" data-id="' + n(x.id) + '">Hedefi kapat</button>' : '') : '') + '</div>'; }).join('');
      h = bol('Bağış hedefleri', (h || '<p class="pbn-nt" style="margin:0 0 9px!important">Açık bağış hedefi yok.</p>') + (d.acar && ac.length < n(d.hak) ? '<button type="button" class="pbn-b iki" data-pbn="hac">Yeni hedef aç</button>' : ''));
      h += bol('Son 30 günün geliri ve gideri', (d.turler || []).length ? d.turler.map(function (x) { return '<div class="pbn-st"><span><b>' + esc(TUR[x.tur] || 'Öteki') + '</b></span><i>' + (n(x.gelir) ? '<span style="color:#7fe3b4">+' + tl(x.gelir) + '</span>' : '') + (n(x.gelir) && n(x.gider) ? '<br>' : '') + (n(x.gider) ? '<span style="color:#ffa297">−' + tl(x.gider) + '</span>' : '') + '</i></div>'; }).join('') : '<p class="pbn-nt" style="margin:0!important">Bu ay hareket yok.</p>');
      if ((d.aylar || []).length) { var en = Math.max.apply(null, d.aylar.map(function (x) { return Math.max(n(x.gelir), n(x.gider)); }).concat([1])); h += bol('Son 3 ay', '<div class="pbn-ay">' + d.aylar.map(function (x) { var a = new Date(x.ay + '-15T12:00:00Z').toLocaleDateString('tr-TR', { month: 'long' }); return '<div class="pbn-ku"><b>' + a[0].toLocaleUpperCase('tr') + a.slice(1) + '</b><div class="c" style="margin-top:6px"><span>Gelir</span><span><u style="width:' + Math.max(2, n(x.gelir) / en * 100) + '%"></u>' + tl(x.gelir) + '</span><span>Gider</span><span><u class="e" style="width:' + Math.max(2, n(x.gider) / en * 100) + '%"></u>' + tl(x.gider) + '</span></div></div>'; }).join('') + '</div>'); }
      if ((d.bagiscilar || []).length) h += bol('Bu ayın bağışçıları', d.bagiscilar.map(function (x) { return satir(x, null, tl(x.tutar)); }).join('')); return h;
    },
    cagri: function (d) {
      var kal = Math.max(0, n(d.hak) - n(d.bugun)), ad = Math.min(kal, n(d.bekleyen), d.yetkili ? 150 : 10), M = [[1, 'Seni özledik, genel merkeze uğra; çayımız hazır.'], [2, 'Partinin sana ihtiyacı var, seçim çalışmaları sürüyor.'], [3, 'Teşkilatına kısa bir uğrar mısın? Maaşın da bekliyor.']];
      return '<section class="pbn-bl"><div class="pbn-pr"><div><b>' + n(d.bekleyen) + '</b><span>partili 3 gündür girmiyor</span></div><div><b>' + n(d.bugun) + ' / ' + n(d.hak) + '</b><span>bugünkü çağrı</span></div></div></section>' + (ad ? bol('Ne diyelim?', M.map(function (m) { return '<button type="button" class="pbn-rd" role="radio" aria-checked="' + (S.msj === m[0]) + '" data-pbn="msj" data-i="' + m[0] + '"><i></i><span>' + m[1] + '</span></button>'; }).join('') + '<button type="button" class="pbn-b" style="margin-top:12px" data-pbn="ara" data-n="' + ad + '">' + ad + ' partiliyi ara</button><p class="pbn-nt">Bildirim olarak gider. Aynı kişi haftada bir kez aranır.</p>') : '<section class="pbn-bl"><div class="pbn-ku">' + (kal ? 'Aranacak kimse kalmadı. Teşekkürler!' : 'Bugünkü çağrılar tamam. Yarın devam edilir.') + '</div></section>') +
        (n(d.arandi) ? bol('Bu hafta', '<p style="color:inherit">' + n(d.arandi) + ' partili arandı, ' + n(d.dondu) + ' kişi geri döndü.</p>' + (d.gonullu || []).map(function (x) { return satir(x, 'Gönüllü', n(x.n) + ' çağrı'); }).join('')) : '');
    },
    secim: function (d, s) {
      var h = '';
      if (d.sandik && d.cagiran) { var k = n(d.cagri_hak) - n(d.cagri_kul); h += bol('Sandık açık', '<p style="color:inherit">' + (n(d.oysuz) ? n(d.oysuz) + ' aktif partili oyunu henüz kullanmadı.' : 'Aktif partililerin hepsi oyunu kullandı.') + '</p>' + (n(d.oysuz) ? '<button type="button" class="pbn-b" data-pbn="sandik"' + (k < 1 ? ' disabled' : '') + '>' + (k < 1 ? 'Bugünkü çağrı hakkı doldu' : 'Sandığa çağır') + '</button><p class="pbn-nt">Bugün ' + n(d.cagri_kul) + ' / ' + n(d.cagri_hak) + ' çağrı. Kimin oy vermediğini kimse göremez.</p>' : '')); }
      else if (d.sandik && n(d.oysuz)) h += '<section class="pbn-bl"><div class="pbn-ku">Sandık açık. ' + n(d.oysuz) + ' aktif partili oyunu henüz kullanmadı.</div></section>';
      if (!d.gorur) return h + '<section class="pbn-bl"><div class="pbn-ku">İl il eksikleri genel başkan, yardımcıları ve il başkanları görür. Sandık günü bu merkez partilileri oy vermeye çağırır.</div></section>';
      var L = d.iller || [], T = [['baskan', 'İl başkanı yok', function (x) { return !x.baskan; }], ['uye', 'Üyesi yok', function (x) { return !n(x.uye); }]]; if (d.mv_bas) T.unshift(['aday', 'Vekil adayı eksik', function (x) { return n(x.aday) < n(x.sandalye); }]);
      if (!T.some(function (t) { return t[0] === S.sec; }) && S.sec !== 'kat') S.sec = T[0][0]; if (S.sec === 'kat' && !d.katilim) S.sec = T[0][0];
      var t = T.find(function (x) { return x[0] === S.sec; }), var_ = t ? L.filter(t[2]).sort(function (a, b) { return n(b.uye) - n(a.uye) || String(a.ad).localeCompare(b.ad, 'tr'); }) : [], ids = {}; var_.forEach(function (x) { ids[x.id] = 1; });
      var H = window.VERI && VERI.harita, kt = d.katilim || {}, on = d.onceki || {}, harita = H ? '<svg class="pbn-ha" viewBox="0 0 ' + H.w + ' ' + H.h + '" role="img" aria-label="Türkiye haritası">' + Object.keys(H.il).map(function (i) { var o = kt.iller && kt.iller[i], r = t ? ids[i] ? '#ff7a6a' : '#2f8f68' : o == null ? '#39415e' : 'hsl(' + (n(o) * 1.3).toFixed(0) + ' 55% 45%)'; return '<path d="' + H.il[i].d + '" fill="' + r + '"/>'; }).join('') + '</svg>' : '';
      h += bol('Türkiye’de durum', '<div class="pbn-sg">' + T.map(function (x) { return '<button type="button" data-pbn="sec" data-i="' + x[0] + '" aria-pressed="' + (S.sec === x[0]) + '">' + x[1] + ' (' + L.filter(x[2]).length + ')</button>'; }).join('') + (d.katilim ? '<button type="button" data-pbn="sec" data-i="kat" aria-pressed="' + (S.sec === 'kat') + '">Katılım</button>' : '') + '</div>' + harita +
        (t ? var_.length ? var_.slice(0, S.hep ? 81 : 10).map(function (x) { return '<div class="pbn-st"><span><b>' + esc(x.ad) + '</b><small>' + n(x.uye) + ' üye</small></span><i>' + (S.sec === 'aday' ? n(x.aday) + ' / ' + n(x.sandalye) + ' aday' : '') + '</i></div>'; }).join('') + (var_.length > 10 && !S.hep ? '<button type="button" class="pbn-b iki" style="margin-top:9px" data-pbn="hep">Hepsini göster (' + var_.length + ' il)</button>' : '') : '<p style="color:#8fe6bf">Eksik il yok.</p>'
          : '<p style="color:inherit">Son ' + (kt.tur === 'bel' ? 'belediye seçiminde' : 'genel seçimde') + ' partililerin %' + n(kt.oran) + ' oy kullandı' + (on.oran != null ? '; bir önceki seçimde %' + n(on.oran) : '') + '.</p>' + L.filter(function (x) { return kt.iller && kt.iller[x.id] != null; }).sort(function (a, b) { return kt.iller[a.id] - kt.iller[b.id]; }).map(function (x) { var e = on.iller && on.iller[x.id]; return '<div class="pbn-st"><span><b>' + esc(x.ad) + '</b>' + (e != null ? '<small>önceki seçimde %' + n(e) + '</small>' : '') + '</span><i>%' + n(kt.iller[x.id]) + '</i></div>'; }).join('') + '<p class="pbn-nt">5’ten az üyesi olan iller gösterilmez.</p>'));
      return h;
    }
  };

  /* ---------------------------------------------------------------- oda seçme ve pencereler */
  function secEkrani() {
    stil(); var v = S.v; if (!v) return ekran(null); var L = v.katalog.filter(function (x) { return x.bedel && !od(x.kod); }), b = Math.max(0, v.hak - v.dolu);
    goster(v.yetkili ? 'Oda yaptır' : 'Oda öner', '<section class="pbn-bl"><p>' + (v.yetkili ? b + ' oda hakkı boş. Fonda ' + mt(v.fon) + ', parti kasasında ' + mt(v.kasa) + ' var.' : 'İstediğin odaya dokun. En çok istenenler genel başkana görünür.') + '</p><div class="pbn-ga">' + galeri(L) + '</div></section><div class="pbn-al"></div>');
  }
  function pencere(baslik, h) { var r = hex(S.v.parti.renk), m = modal('<div class="pbn pbn-fr" style="margin:0;--p:' + r + ';--py:' + yaz(r) + '"><h3 style="font-size:23px;margin-bottom:8px">' + baslik + '</h3>' + h + '<div class="he" role="alert"></div></div>'); bagla(m.querySelector('.pbn')); return m; }
  function tutarForm(baslik, not, olay) {
    var m = pencere(baslik, '<p class="pbn-nt" style="margin-top:0!important">' + not + '</p><label for="pbnT">Tutar (₺)</label><input id="pbnT" inputmode="numeric" autocomplete="off" placeholder="10.000"><div class="pbn-tu">' + [[10000, '10 bin'], [50000, '50 bin'], [250000, '250 bin']].map(function (x) { return '<button type="button" data-t="' + x[0] + '">' + x[1] + '</button>'; }).join('') + '</div><button type="button" class="pbn-b" id="pbnTm">Bağışla</button>'), i = m.querySelector('#pbnT');
    var oku = function () { return +i.value.replace(/\D/g, ''); }; i.oninput = function () { var x = oku(); i.value = x ? x.toLocaleString('tr-TR') : ''; }; m.querySelectorAll('[data-t]').forEach(function (b) { b.onclick = function () { i.value = n(b.dataset.t).toLocaleString('tr-TR'); }; });
    m.querySelector('#pbnTm').onclick = function () { var x = oku(), b = this; if (x < 100) { m.querySelector('.he').textContent = 'En az 100 ₺ bağışlayabilirsin.'; return; } if (b.textContent === 'Bağışla') { b.textContent = tl(x) + ' bağışla, geri alınmaz'; i.disabled = true; m.querySelectorAll('[data-t]').forEach(function (q) { q.disabled = true; }); return; } b.disabled = true; olay(x).then(function () { modalKapat(); try { durumYenile(); } catch (_) {} }, function (e) { b.disabled = false; b.textContent = 'Bağışla'; i.disabled = false; m.querySelectorAll('[data-t]').forEach(function (q) { q.disabled = false; }); m.querySelector('.he').textContent = hata(e); }); }; return m;
  }
  function katki() {
    var v = S.v, m = tutarForm('Binaya katkı yap', 'Bağışın inşaat fonuna girer; oda, ek kat ve bina büyütme bu fondan ödenir. Adın bağışçılar listesinde görünür.', function (x) { return rpc('genel_merkez_bagis', { p_parti: v.parti.id, p_tutar: x }).then(function () { tst('Bağışın fona eklendi. Teşekkürler!'); tazele(); }); });
    var h = ''; if (v.magaza && g('magazaEkrani')) h += '<p class="pbn-nt" style="margin-top:18px!important">Mağazadaki Genel Merkez Kampanyası fona 100.000 ₺ koyar.</p><button type="button" class="pbn-b iki" style="margin-top:8px" data-pbn="magaza">Mağazaya git</button>';
    if (v.yetkili) h += v.ek < 2 ? '<p class="pbn-nt" style="margin-top:18px!important">Ek kat 2 oda hakkı daha açar. Yapılan: ' + v.ek + ' / 2</p><button type="button" class="pbn-b iki" style="margin-top:8px" data-pbn="ekkat">' + (v.ek + 1) + '. ek katı çık · ' + mt(v.ek_bedel) + '</button>' : ''; if (h) { var d = document.createElement('div'); d.innerHTML = h; m.querySelector('.pbn').appendChild(d); }
  }
  function kural() { pencere('Odalar nasıl işler?', ['Oda sayısı binanın kademesine bağlıdır: 4, 8, 12 ve 16 oda. En çok 2 ek kat çıkılır, her kat 2 oda açar. Konferans Salonu ile Teras iki hak kullanır.', 'Odayı genel başkan ya da mali işler yetkisi verdiği yardımcısı yaptırır. Para önce inşaat fonundan, yetmezse parti kasasından ödenir.', 'Oda 24 saatte biter; 2. seviye 48, 3. seviye 72 saat sürer. Partililer günde bir kez el verir. Aktif üyelerin yarısı el verirse süre yarıya iner.', 'Her odanın haftalık gideri bedelinin %2’sidir, pazartesi 12.00’de parti kasasından ödenir. İlk hafta gider yoktur. Ödenmezse oda silinmez, ödenene kadar kapalı kalır.', 'Para oy, delege, makam ya da aday sırası vermez. Yalnız gerçek parayla açılan oda yoktur. Genel başkan değişince odalar partide kalır.'].map(function (x) { return '<p style="margin:0 0 11px">' + x + '</p>'; }).join('')); }
  function kurForm(k) {
    var t = new Date(simdi() + 36e5), iki = function (x) { return (x < 10 ? '0' : '') + x; }, y = new Date(t.getTime() + 108e5), G = [], ad = ['Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi'];
    for (var i = 0; i < 7; i++) { var d = new Date(simdi() + 108e5 + i * 864e5); G.push('<option value="' + d.toISOString().slice(0, 10) + '">' + (i === 0 ? 'Bugün' : i === 1 ? 'Yarın' : ad[d.getUTCDay()] + ' ' + d.getUTCDate() + '.' + iki(d.getUTCMonth() + 1)) + '</option>'); }
    var m = pencere('Buluşma kur', '<label for="pbnK">Konu</label><input id="pbnK" maxlength="80" autocomplete="off" placeholder="Seçim hazırlığı"><label for="pbnG">Gün</label><select id="pbnG">' + G.join('') + '</select><label for="pbnS">Saat</label><input id="pbnS" type="time" value="' + iki(y.getUTCHours()) + ':00"><label for="pbnD">Süre</label><select id="pbnD"><option value="30">30 dakika</option><option value="60" selected>1 saat</option><option value="90">1,5 saat</option><option value="120">2 saat</option></select><button type="button" class="pbn-b" id="pbnKur" style="margin-top:16px">Kur ve partiye duyur</button>');
    if (y.toISOString().slice(0, 10) !== m.querySelector('#pbnG').value) m.querySelector('#pbnG').selectedIndex = 1;
    m.querySelector('#pbnKur').onclick = function () { var b = this, s = m.querySelector('#pbnS').value, h = m.querySelector('.he'); h.textContent = ''; if (!s) { h.textContent = 'Saati seç.'; return; } b.disabled = true; rpc('gm_bulusma_kur', { p_oda: k, p_konu: m.querySelector('#pbnK').value, p_bas: m.querySelector('#pbnG').value + 'T' + s + ':00+03:00', p_sure: +m.querySelector('#pbnD').value }).then(function (d) { modalKapat(); tst('Buluşma kuruldu, partiye haber gitti.'); odaVeri(d); }, function (e) { b.disabled = false; h.textContent = hata(e); }); };
  }
  function hedefForm() {
    var m = pencere('Bağış hedefi aç', '<label for="pbnA">Ne için?</label><input id="pbnA" maxlength="60" autocomplete="off" placeholder="Konferans salonu için"><label for="pbnH">Hedef (₺)</label><input id="pbnH" inputmode="numeric" autocomplete="off" placeholder="500.000"><button type="button" class="pbn-b" id="pbnHa" style="margin-top:16px">Hedefi aç</button>'), i = m.querySelector('#pbnH'); i.oninput = function () { var x = +i.value.replace(/\D/g, ''); i.value = x ? x.toLocaleString('tr-TR') : ''; };
    m.querySelector('#pbnHa').onclick = function () { var b = this; b.disabled = true; rpc('gm_hedef', { p_islem: 'ac', p_ad: m.querySelector('#pbnA').value, p_tutar: +i.value.replace(/\D/g, '') }).then(function (d) { modalKapat(); tst('Hedef açıldı, partiye haber gitti.'); odaVeri(d); }, function (e) { b.disabled = false; m.querySelector('.he').textContent = hata(e); }); };
  }

  /* ---------------------------------------------------------------- dokunmalar */
  function odaVeri(d) { if (d && d.sev && S.oda && kok()) { S.od = d; odaCiz(); } }
  function yeniBina(v) { S.v = v; S.son = null; if (!kok()) return; var f = D.yigin[D.yigin.length - 1]; if (f) f(); else anaCiz(); }
  function tazele() { yukle(S.v.parti.id).then(function (v) { if (v && v.acik) yeniBina(v); }, function () {}); }
  function is(b, f, sonra) { if (b.disabled) return; b.disabled = true; f().then(function (r) { b.disabled = false; sonra(r); }, function (x) { b.disabled = false; tst(hata(x), true); }); }
  function sor(a, m, d) { return typeof onayla === 'function' ? onayla(a, m, d) : Promise.resolve(true); }
  function bagla(k) { if (!k) return; k.addEventListener('click', function (ev) { var b = ev.target.closest('[data-pbn]'); if (b && k.contains(b) && !b.disabled) IS[b.dataset.pbn](b, b.dataset); }); }
  var IS = {
    bak: function (b, d) { S.bak = +d.k === S.v.kademe ? null : +d.k; anaCiz(); }, hep: function () { S.hep = 1; odaCiz(); }, sec: function (b, d) { if (d.i) { S.sec = d.i; S.hep = 0; odaCiz(); } else ekranAc(secEkrani); }, oda: function (b, d) { var k = d.k; ekranAc(function () { odaEkrani(k); }); },
    eski: function () { var p = S.v.parti.id; ekranAc(function () { window.gmzEski(p); }); }, kural: kural, katki: katki, kisi: function (b, d) { var f = g('oyuncuKart'); if (f) f(d.kad); }, magaza: function () { modalKapat(); ekranAc(window.magazaEkrani); }, git: function (b, d) { var f = g(d.f); if (!f) return; if (d.f === 'gbmAc') f(); else ekranAc(f); }, salon: function () { SALON.ac(); }, gorus: function (b, d) { window.randevuIste(d.kad); }, miting: function (b, d) { var f = g('mitingAc'); if (f) f(+d.id); },
    sohbet: function (b, d) { var s = d.s; ekranAc(function () { sohbetEkrani(s); }); },
    yap: function (b, d) { var kt = kat(d.k), s = sev(d.k); sor(esc(kt.ad), (s ? (s + 1) + '. seviyeye büyütülsün mü?' : 'Bu oda yaptırılsın mı?') + ' Bedeli ' + tl(kt.bedel[s]) + '; önce inşaat fonundan, eksiği parti kasasından ödenir. Geri alınamaz.' + (kt.hak > 1 && !s ? ' İki oda hakkı kullanır.' : ''), s ? 'Büyüt' : 'Yaptır').then(function (e) { if (e) is(b, function () { return rpc('gm_oda_yap', { p_oda: d.k }); }, function (v) { tst('İnşaat başladı. Partililer el verdikçe hızlanır.'); yeniBina(v); }); }); },
    ekkat: function (b) { var v = S.v, k = v.ek + 1; sor('Ek kat', k + '. ek kat çıkılsın mı? Bedeli ' + tl(v.ek_bedel) + '; önce inşaat fonundan, eksiği parti kasasından ödenir. Geri alınamaz.', 'Ek katı çık').then(function (e) { if (e) is(b, function () { return rpc('gm_ek_kat'); }, function (r) { tst('Ek kat çıkıldı: 2 oda hakkı daha.'); yeniBina(r); }); }); },
    el: function (b, d) { is(b, function () { return rpc('gm_el_ver', { p_oda: d.k }); }, function (v) { tst('El verdin, inşaat hızlandı. Teşekkürler!'); yeniBina(v); }); }, oner: function (b, d) { is(b, function () { return rpc('gm_oda_oner', { p_oda: d.k }); }, function (v) { tst('İsteğin genel başkana görünecek.'); yeniBina(v); }); }, gider: function (b, d) { is(b, function () { return rpc('gm_gider_ode', { p_oda: d.k }); }, function (v) { tst('Gider ödendi, oda açıldı.'); yeniBina(v); }); },
    defter: function (b) { is(b, function () { return rpc('gm_defter'); }, odaVeri); }, msj: function (b, d) { S.msj = +d.i; odaCiz(); }, ara: function (b, d) { is(b, function () { return rpc('gm_cagri', { p_metin: S.msj, p_adet: +d.n }); }, function (r) { tst(r.kisi + ' partiliye haber gitti. Teşekkürler!'); odaEkrani('cagri'); }); },
    sandik: function (b) { sor('Sandığa çağır', 'Oyunu kullanmayan ' + n(S.od.veri.oysuz) + ' aktif partiliye hatırlatma gitsin mi?', 'Çağır').then(function (e) { if (e) is(b, function () { return rpc('gm_sandiga_cagir'); }, function (r) { tst(r.kisi + ' partiliye hatırlatma gitti.'); odaEkrani('secim'); }); }); },
    kur: function (b, d) { kurForm(d.k); }, bul: function (b, d) { var bl = S.od.veri.bulusma, git = function () { is(b, function () { return rpc('gm_bulusma', { p_id: bl.id, p_islem: d.i, p_kad: d.kad || null }); }, odaVeri); }; if (d.i === 'iptal') sor('Buluşma', bl.canli ? 'Buluşma şimdi bitirilsin mi?' : 'Buluşma iptal edilsin mi? Yer ayırtanlara haber gider.', bl.canli ? 'Bitir' : 'İptal et').then(function (e) { if (e) git(); }); else git(); },
    hac: hedefForm, hkapat: function (b, d) { sor('Hedefi kapat', 'Bu hedef kapatılsın mı? Toplanan para inşaat fonunda kalır.', 'Kapat').then(function (e) { if (e) is(b, function () { return rpc('gm_hedef', { p_islem: 'kapat', p_id: +d.id }); }, odaVeri); }); }, hbagis: function (b, d) { tutarForm('Hedefe bağış', 'Bağışın inşaat fonuna girer ve bu hedefe yazılır.', function (x) { return rpc('gm_hedef', { p_islem: 'bagis', p_id: +d.id, p_tutar: x }).then(function (r) { tst('Bağışın hedefe yazıldı. Teşekkürler!'); odaVeri(r); }); }); }
  };
  /* parti sayfasındaki kart için küçük bina resmi */
  function kart(kademe, renk) { stil(); return tuv('dis' + Math.max(1, Math.min(4, n(kademe))) + '_k', 'pbn-kc', renk); }
  window.PBN = { ekran: ekran, oda: function (k) { ekranAc(function () { S.no++; yukle().then(function (v) { if (v && v.acik) { S.v = v; S.son = null; odaEkrani(k); } else window.genelMerkezAc(); }, function (x) { tst(hata(x), true); }); }); }, kart: kart, hazirla: hazirla };
})();
