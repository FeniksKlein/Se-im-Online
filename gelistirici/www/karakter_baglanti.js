/* =====================================================================
   27.12.2026 · KARAKTERİN OYUNA YERLEŞMESİ (karakter.js çizer, karakter_ekran.js ekranları açar)
   - krkSahne(ad, [kad…], {renk, yazi}): miting kürsüsü, Genel Kurul kürsüsü, TV stüdyosu, parti yönetim fotoğrafı.
     Karakteri olmayan oyuncuda hiçbir şey görünmez; ekran eskisi gibi kalır.
   - Oyuncu kartı: "Makamını ziyaret et". Hesabım: karakter kartı ve menü kartları. Gündem: karakter daveti / fotoğraf isteği.
   - portreModal: sunucuda karakter açıksa yeni ekran, değilse eski portre düzenleyici.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_KARAKTER || !window.KRK || !window.KRKE) return;
  window.SO_KARAKTER = true;
  var esc = function (s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var KES = { meclis: [130, 170, 740, 560], miting: [0, 34, 1000, 700], studyo: [0, 150, 1000, 700], kadro: [0, 90, 1000, 860] };
  var YER = { 1: [0], 2: [-.3, .3], 3: [0, -.56, .56], 4: [-.24, .24, -.76, .76], 5: [0, -.46, .46, -.92, .92] }, STD = { 1: [0], 2: [-.38, .38], 3: [0, -.58, .58] };
  var SON = new Map();
  function css() {
    if (document.getElementById('krkCss')) return; var s = document.createElement('style'); s.id = 'krkCss';
    s.textContent = '.krk-sh{display:none;margin:0 0 12px;border-radius:14px;overflow:hidden;background:#141c3a}.krk-sh.ac{display:block}.krk-sh.duz{border-radius:0;margin:0}.krk-sh canvas,.krk-sh img{display:block;width:100%;height:auto}' +
      '.krk-kart{display:grid;grid-template-columns:112px 1fr;align-items:center;gap:14px;margin:0 0 12px;border-radius:18px;overflow:hidden;color:#fff;background:linear-gradient(115deg,#3a2f8f,#6547ea 60%,#e0154f 140%);min-height:132px}' +
      '.krk-kart canvas{align-self:end;display:block;width:112px;height:132px}.krk-kart>div{padding:14px 14px 14px 0;min-width:0}.krk-kart.duz{grid-template-columns:1fr}.krk-kart.duz>div{padding:16px}.krk-kart b{display:block;font-family:var(--disp);font-size:23px;line-height:1.1}.krk-kart p{margin:5px 0 11px;font-size:15px;line-height:1.4;color:#e9e5ff}' +
      '.krk-dg{display:flex;flex-wrap:wrap;gap:8px}.krk-dg button{min-height:46px;padding:9px 15px;border:0;border-radius:12px;font:inherit;font-size:15px;font-weight:700;cursor:pointer;background:#fff;color:#2a1a55}.krk-dg button.iki{background:rgba(255,255,255,.17);color:#fff}#krkDavet:empty{display:none}';
    document.head.appendChild(s);
  }
  function kod(kad) { try { var k = kimlik(kad); return k && KRK.kodMu(k.avatar) ? k.avatar : ''; } catch (_) { return ''; } }
  window.krkSahne = function (ad, kadlar, o) {
    o = o || {}; kadlar = (kadlar || []).filter(Boolean).map(String); if (!kadlar.length || !KES[ad]) return ''; css();
    var an = [ad, kadlar.join('|'), o.renk || '', o.yazi || ''].join('~~'), s = SON.get(an); tara();
    if (s && s.kod === kadlar.map(kod).join('|')) return '<div class="krk-sh ac' + (o.duz ? ' duz' : '') + '"><img alt="" src="' + s.url + '"></div>';
    return '<div class="krk-sh' + (o.duz ? ' duz' : '') + '" data-krk-sahne="' + esc(ad) + '" data-an="' + esc(an) + '" data-kad="' + esc(kadlar.join('|')) + '" data-renk="' + esc(o.renk || '') + '" data-yazi="' + esc(o.yazi || '') + '"></div>';
  };
  var tz = [];
  function tara() { if (tz.length) return; tz = [40, 400].map(function (m, n) { return setTimeout(function () { if (n) tz = []; isle(); }, m); }); }
  function isle() {
    [].forEach.call(document.querySelectorAll('[data-krk-sahne]:not([data-is])'), function (y) {
      y.setAttribute('data-is', '1'); var ad = y.dataset.krkSahne, kl = y.dataset.kad.split('|'), an = y.dataset.an;
      Promise.resolve(typeof kimlikYukle === 'function' ? kimlikYukle(kl) : null).then(function () {
        var kodlar = kl.map(kod), var_ = kodlar.filter(Boolean); if (!var_.length || !y.isConnected) return;
        var x = (ad === 'studyo' ? STD : YER)[Math.min(var_.length, ad === 'studyo' ? 3 : 5)] || [0], l = var_.slice(0, x.length).map(function (k, i) { return { kod: k, x: ad === 'miting' || ad === 'meclis' ? 0 : x[i] }; }).slice(0, ad === 'miting' || ad === 'meclis' ? 1 : 5);
        if (ad === 'kadro' && l.length > 2) l = l.slice(1).reverse().concat(l[0]).map(function (q) { q.kar = Math.abs(q.x) * .1; return q; });
        var c = document.createElement('canvas'), K = KES[ad]; c.dataset.w = Math.min(440, y.parentElement && y.parentElement.clientWidth || 360); c.dataset.h = c.dataset.w * K[3] / K[2];
        return KRK.sahne(c, ad, l, K, { renk: y.dataset.renk, yazi: y.dataset.yazi }).then(function (tamam) {
          if (!tamam || !y.isConnected) return; y.appendChild(c); y.classList.add('ac'); y.setAttribute('role', 'img'); y.setAttribute('aria-label', { meclis: 'Kürsüde konuşan milletvekili', miting: 'Miting kürsüsü', studyo: 'TV stüdyosu', kadro: 'Parti yönetimi' }[ad]);
          try { SON.set(an, { kod: kodlar.join('|'), url: c.toDataURL('image/webp', .84) }); if (SON.size > 8) SON.delete(SON.keys().next().value); } catch (_) {}
        });
      }).catch(function () {});
    });
  }

  /* ---------------------------------------------------------------- Hesabım kartı */
  function kartIc(d) {
    if (!d || !d.acik) return '';
    if (!d.karakter) return '<section class="krk-kart duz"><div><b>Karakterini oluştur</b><p>Yüzünü, saçını ve kıyafetini seç. Oyunun her yerinde bu hâlinle görün.</p><div class="krk-dg"><button type="button" data-krk-ac="olustur">Karakterimi oluştur</button></div></div></section>';
    return '<section class="krk-kart"><canvas data-krk-kart="' + esc(d.kod) + '" data-w="112" data-h="132" aria-hidden="true"></canvas><div><b>Karakterim</b><p>' + (d.istek ? d.istek + ' kişi seninle fotoğraf çektirmek istiyor.' : d.hak ? (d.hak_ucretsiz === false ? 'Görünüm değiştirme hakkın var. Görünüşünü yeniden seçebilirsin.' : 'Yeni yüzler ve saçlar geldi. Görünüşünü bir kez daha seçebilirsin.') : 'Giyin, makamını döşe, misafir ağırla.') + '</p><div class="krk-dg">' +
      (d.istek ? '<button type="button" data-krk-ac="kutu">İstekleri gör</button><button type="button" class="iki" data-krk-ac="hub">Karakterim</button>' : '<button type="button" data-krk-ac="hub">Karakterim</button><button type="button" class="iki" data-krk-ac="magaza">Mağaza</button>') + '</div></div></section>';
  }
  function kartDoldur() {
    var y = document.getElementById('krkKart'); if (!y) return;
    KRKE.ozet().then(function (d) { y = document.getElementById('krkKart'); if (!y) return; var h = kartIc(d); if (y.getAttribute('data-h') === h) return; y.setAttribute('data-h', h); y.innerHTML = h; var c = y.querySelector('canvas'); if (c) KRK.ciz(c, c.dataset.krkKart, 'ust').catch(function () {}); });
  }
  window.krkHesapKarti = function () { css(); setTimeout(kartDoldur, 0); return '<div id="krkKart"></div>'; };
  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest('[data-krk-ac]'); if (!b) return; ev.preventDefault(); var a = b.getAttribute('data-krk-ac');
    if (a === 'kapat') { try { localStorage.setItem(b.parentNode.querySelector('[data-krk-ac="yenile"]') ? 'krk-hak' : 'krk-davet', String(Date.now())); } catch (_) {} var y = document.getElementById('krkDavet'); if (y) y.innerHTML = ''; return; }
    KRKE.ac(a, b.getAttribute('data-kad') || undefined);
  });

  /* ---------------------------------------------------------------- Gündem: davet (karakteri olmayana; "Sonra" derse 3 gün susar) */
  function sus(a) { try { return Date.now() - Number(localStorage.getItem(a) || 0) < 3 * 864e5; } catch (_) { return false; } }
  function davetIc(d) {
    if (!d || !d.acik) return ''; if (d.karakter && !d.istek && d.hak && !sus('krk-hak')) return '<section class="krk-kart duz"><div>' + (d.hak_ucretsiz === false ? '<b>Görünüm değiştirme hakkın var</b><p>Yüzünü, tenini, saçını, sakalını ve göz rengini yeniden seçebilirsin.</p>' : '<b>Yeni yüzler ve saçlar geldi</b><p>Karakterini yeni seçeneklerden önce oluşturdun. Görünüşünü bir kez daha seçebilirsin.</p>') + '<div class="krk-dg"><button type="button" data-krk-ac="yenile">Yeniden seç</button><button type="button" class="iki" data-krk-ac="kapat">Sonra</button></div></div></section>';
    if (d.karakter) return d.istek ? '<section class="krk-kart duz"><div><b>Fotoğraf isteği</b><p>' + d.istek + ' kişi makamını ziyaret etti ve seninle fotoğraf çektirmek istiyor.</p><div class="krk-dg"><button type="button" data-krk-ac="kutu">İstekleri gör</button></div></div></section>' : '';
    if (sus('krk-davet')) return '';
    return '<section class="krk-kart duz"><div><b>Karakterini oluştur</b><p>Kendi yüzünü seç, giyin, makamını döşe. Kürsü’de, sohbette ve Meclis’te bu hâlinle görün.</p><div class="krk-dg"><button type="button" data-krk-ac="olustur">Başla</button><button type="button" class="iki" data-krk-ac="kapat">Sonra</button></div></div></section>';
  }
  function davetDoldur() { KRKE.ozet().then(function (d) { var y = document.getElementById('krkDavet'); if (!y) return; var h = davetIc(d); if (y.getAttribute('data-h') === h) return; y.setAttribute('data-h', h); y.innerHTML = h; }); }
  var eskiG = window.sandikGundemHtml;
  window.sandikGundemHtml = function () { var o = ''; try { o = typeof eskiG === 'function' ? eskiG.apply(this, arguments) || '' : ''; } catch (_) {} try { css(); setTimeout(davetDoldur, 0); return o + '<div id="krkDavet"></div>'; } catch (_) { return o; } };
  window.addEventListener('krk-degisti', function () { kartDoldur(); davetDoldur(); });

  /* ---------------------------------------------------------------- portre düzenleyici ve oyuncu kartı */
  try {
    if (typeof portreModal === 'function') {
      var eskiP = portreModal;
      window.portreModal = portreModal = function () { var a = arguments, t = this; return KRKE.ozet().then(function (d) { return d && d.acik ? KRKE.ac('hub') : eskiP.apply(t, a); }); };
    }
    if (typeof oyuncuKart === 'function') {
      var eskiK = oyuncuKart;
      window.oyuncuKart = oyuncuKart = async function (kad) {
        var r = await eskiK.apply(this, arguments);
        try {
          var md = document.querySelector('#modal .modal'); if (!md || md.querySelector('#krkMakam')) return r; var d = await KRKE.ozet(); if (!d || !d.acik || !md.isConnected) return r;
          var pr = md.querySelector('svg.portre'), k = pr && pr.getAttribute('data-portre') || kad, yer = md.querySelector('#rvKo') || md.querySelector('#ko') || md.querySelector('button.btn.ikinci[onclick*="modalKapat"]'); if (!yer) return r;
          var ben = false; try { ben = String(D.durum.profil.kad).toLocaleLowerCase('tr') === String(k).toLocaleLowerCase('tr'); } catch (_) {}
          var b = document.createElement('button'); b.type = 'button'; b.id = 'krkMakam'; b.className = 'btn altin'; b.textContent = ben ? 'Makam odam' : 'Makamını ziyaret et'; b.onclick = function () { KRKE.ac('makam', k); };
          yer.insertAdjacentElement(yer.id ? 'afterend' : 'beforebegin', b);
          if (pr && KRK.kodMu(kod(k))) { pr.style.cursor = 'pointer'; pr.addEventListener('click', b.onclick); }
        } catch (_) {}
        return r;
      };
    }
  } catch (_) {}

  /* ---------------------------------------------------------------- genel menü araması */
  function aramaEkle() {
    var ind = window.SO_MENU_ARAMA_INDEKSI; if (!ind || !ind.ekonomi || !KRKE.varMi()) return false; if (ind.ekonomi.some(function (x) { return x[1] === 'Giyin Kuşan'; })) return true;
    ind.ekonomi.push(['👔', 'Giyin Kuşan', 'Kıyafet ve makam odası mağazası', "KRKE.ac('magaza')", 'giyim kıyafet takım elbise ayakkabı gözlük kravat başörtüsü mağaza alışveriş mobilya dekor'], ['🧍', 'Karakterim', 'Karakterin, gardırobun ve biyografin', "KRKE.ac('hub')", 'avatar karakter yüz saç portre gardırop kombin biyografi'],
      ['🪑', 'Makam odam', 'Odanı döşe, ziyaretçilerini gör', "KRKE.ac('makamim')", 'makam oda döşe mobilya masa koltuk dekor ziyaret'], ['🖼️', 'Albümüm', 'Makam ziyaretlerinden fotoğraflar', "KRKE.ac('albumum')", 'albüm fotoğraf ziyaret']);
    return true;
  }
  if (!aramaEkle()) { setTimeout(aramaEkle, 1500); setTimeout(aramaEkle, 15000); }
})();
