/* 31.12.2026 · YILIN MODERATÖRÜ OYLAMASI (window.YMD) — Ercan: "İçinde tüm modların da olduğu (G-1, G-2…) oylama"
   Gündem'de tek kart (#ymdKartYer; sırası gundem_yayin_makam.js soGundemDomSirala) + tek ekran (yilinModeratoruAc). Oylama yokken hiçbir şey görünmez.
   Moderatörler yalnız görev koduyla geçer; ad, kullanıcı adı, rütbe sunucudan da gelmez. Oy sayıları anket gibi canlı görünür; kazanan kapanışta açıklanır (Ercan 22.33'te uzattı: 1 Ocak 22.00).
   Sunucu: sql/zz_20261231_yilin_moderatoru.sql (yilin_moderatoru_durum, yilin_moderatoru_oyla). */
(function () {
  'use strict';
  if (window.YMD) return;
  var S = { d: null, at: 0, istek: null, fark: 0, yok: false, gonder: false, plan: false, sonraki: 0 };
  function k(x) { return String(x == null ? '' : x).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); }
  function el(id) { return document.getElementById(id); }
  function ms(x) { return new Date(x).getTime(); }
  function an() { return Date.now() + S.fark; }
  function sayi(n) { return Number(n || 0).toLocaleString('tr-TR'); }
  function saat(x) { return new Date(x).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); }
  function ileti(err) { var m = String(err && err.message || err); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function kalan(m) {
    var s = Math.max(0, Math.floor(m / 1000)), g = Math.floor(s / 86400), sa = Math.floor(s % 86400 / 3600), dk = Math.floor(s % 3600 / 60), sn = s % 60;
    return g ? g + ' gün ' + sa + ' sa' : sa ? sa + ' sa ' + dk + ' dk' : dk ? dk + ' dk ' + (sn < 10 ? '0' : '') + sn + ' sn' : sn + ' sn';
  }
  function kalkan() {
    return '<svg class="ymd-kal" viewBox="0 0 64 72" aria-hidden="true"><path d="M32 3 59 12v22c0 17-11 28-27 35C16 62 5 51 5 34V12z" fill="#12386b" stroke="#ffd36b" stroke-width="3" stroke-linejoin="round"/>'
      + '<path d="M32 18l4.7 9.7 10.6 1.4-7.8 7.3 2 10.5L32 41.7l-9.5 5.2 2-10.5-7.8-7.3 10.6-1.4z" fill="#ffd36b"/></svg>';
  }
  function stil() {
    if (el('ymdStil')) return;
    var s = document.createElement('style'); s.id = 'ymdStil';
    s.textContent = [
      '#ymdKartYer:empty{display:none}.ymd-kal{flex:none;width:52px;height:58px}',
      '.ymd-kart{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;margin:4px 0 14px;padding:13px 14px;border-radius:18px;border:1.5px solid rgba(255,211,107,.6);background:linear-gradient(135deg,#0d2a52,#17477f);color:#fff;font:inherit;text-align:left;cursor:pointer}',
      '.ymd-kart:focus-visible,.ymd-sat:focus-visible{outline:3px solid #fff;outline-offset:2px}.ymd-kart>span{flex:1;min-width:0}.ymd-kart b{display:block;font-size:18px;line-height:1.25;font-weight:850}.ymd-kart small{display:block;margin-top:3px;font-size:14px;line-height:1.4;color:#d5e4f7;overflow-wrap:anywhere}.ymd-kart i{flex:none;font-style:normal;font-size:24px;color:#ffd36b}',
      '.ymd-bas{padding:20px 16px 18px;margin-bottom:14px;border-radius:20px;border:1.5px solid rgba(255,211,107,.5);background:linear-gradient(160deg,#0d2a52,#17477f);color:#fff;text-align:center}.ymd-bas .ymd-kal{width:74px;height:83px}',
      '.ymd-bas h2{margin:8px 0 6px;font-size:25px;line-height:1.2;font-weight:850}.ymd-bas p{margin:0 auto;max-width:36ch;font-size:15.5px;line-height:1.5;color:#e2ecf9}.ymd-sure{display:block;margin-top:10px;font-size:15px;font-weight:750;color:#ffd36b;font-variant-numeric:tabular-nums}',
      '.ymd-uy{padding:12px 14px;margin-bottom:12px;border-radius:14px;background:rgba(232,138,18,.16);border:1px solid rgba(232,138,18,.5);font-size:15px;line-height:1.45}',
      '.ymd-sat{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:74px;margin:0 0 9px;padding:9px 13px 9px 11px;border-radius:15px;border:1.5px solid rgba(255,255,255,.14);background:var(--panel,#151e3d);color:inherit;font:inherit;text-align:left}button.ymd-sat{cursor:pointer}button.ymd-sat:active{transform:scale(.985);border-color:#ffd36b}',
      '.ymd-sat>span{flex:1;min-width:0}.ymd-sat b{display:block;font-size:22px;line-height:1.2;font-weight:850;font-variant-numeric:tabular-nums}.ymd-sat .ymd-kal{width:40px;height:45px}.ymd-sat small{display:block;margin-top:2px;font-size:14px;line-height:1.35;color:var(--mut,#98a4c4)}.ymd-sat small.y{color:#7fe0ae}.ymd-sat small.a{color:#ffd36b;font-weight:700}.ymd-sat em{flex:none;font-style:normal;font-size:15px;font-weight:800;color:#ffd36b;white-space:nowrap;text-align:right}.ymd-sat em strong{display:block;color:#fff;font-size:16px;font-variant-numeric:tabular-nums}.ymd-sat em small{margin:0;font-weight:600}.ymd-sat em i{display:block;margin-top:4px;padding:5px 12px;border-radius:9px;background:#ffd36b;color:#0d2a52;font-style:normal;font-size:14.5px;text-align:center}.ymd-ben em i{background:#5fe3a0}',
      '.ymd-ben{border-color:#5fe3a0;background:rgba(95,227,160,.1)}.ymd-kaz{border-color:#ffd36b;background:rgba(255,211,107,.12)}',
      '.ymd-bar{display:block;height:8px;margin-top:7px;border-radius:5px;background:rgba(255,255,255,.12);overflow:hidden}.ymd-bar u{display:block;height:100%;border-radius:5px;background:#6fa8e8}.ymd-kaz .ymd-bar u{background:#ffd36b}',
      '.ymd-dip{margin:14px 6px;font-size:14px;line-height:1.5;color:var(--mut,#98a4c4);text-align:center}'
    ].join('\n');
    document.head.appendChild(s);
  }
  function al(zorla) {
    if (S.istek) return S.istek;
    if (!zorla && S.d && Date.now() - S.at < 60000) return Promise.resolve(S.d);
    if (typeof API === 'undefined' || !API || !API.rpc) return Promise.resolve(null);
    var b = Date.now();
    S.istek = API.rpc('yilin_moderatoru_durum').then(function (v) { yaz(v, b); S.istek = null; S.yok = false; return v; },
      function (err) { S.istek = null; if (/yilin_moderatoru_durum|could not find|function|404/i.test(String(err && err.message || err))) S.yok = true; throw err; });
    return S.istek;
  }
  function yaz(v, b) { var son = Date.now(); if (v && v.simdi) S.fark = ms(v.simdi) - (b + son) / 2; S.d = v; S.at = son; }
  function evre() { var d = S.d; return !d || !d.var ? 'yok' : d.sonuc ? 'sonuc' : an() < ms(d.bit) ? 'oy' : 'sayim'; }
  function kazanan() { return (S.d.adaylar || []).filter(function (a) { return a.kazandi; }).map(function (a) { return a.kod; }).join(' ve '); }
  function sure() { return '<span data-ymd-sure="1">' + kalan(ms(S.d.bit) - an()) + '</span>'; }

  function kartHtml() {
    var e = evre(); if (e === 'yok') return '';
    var d = S.d, alt = e === 'sonuc' ? (kazanan() ? 'Kazanan: ' + k(kazanan()) + '. Sonuçları gör' : 'Oylama sonuçlandı') : e === 'sayim' ? 'Oylama kapandı, oylar sayılıyor'
      : (d.oyum ? 'Oyun ' + k(d.oyum) + ' için kaydedildi' : 'Sana en çok yardımcı olan moderatöre oy ver') + '. Kalan ' + sure();
    return '<button type="button" class="ymd-kart" data-ymd="ac">' + kalkan() + '<span><b>' + k(d.ad) + '</b><small>' + alt + '</small></span><i aria-hidden="true">›</i></button>';
  }
  function imza(h) { return h.replace(/<span data-ymd-sure[^>]*>[^<]*<\/span>/g, ''); }
  function kartTazele() { var y = el('ymdKartYer'); if (!y) return; var h = kartHtml(), i = imza(h); if (y.getAttribute('data-imza') !== i) { y.innerHTML = h; y.setAttribute('data-imza', i); } }

  function satir(a, e, top) {
    var d = S.d, benim = d.oyum === a.kod, y = top > 0 ? Math.round(Number(a.oy) * 1000 / top) / 10 : 0, sec = e === 'oy' && !d.oyum && !d.engel;
    var ic = kalkan() + '<span><b>' + k(a.kod) + '</b>' + (e === 'sonuc' && a.kazandi ? '<small class="a">Yılın Moderatörü</small>' : '') + (e === 'sonuc' && benim ? '<small class="y">Senin oyun</small>' : '')
      + '<span class="ymd-bar"><u style="width:' + y + '%"></u></span></span><em><strong>' + sayi(a.oy) + ' oy</strong><small>%' + String(y).replace('.', ',') + '</small>'
      + (sec ? '<i>Oy ver</i>' : benim && e !== 'sonuc' ? '<i>✓ Oyun</i>' : '') + '</em>';
    if (sec) return '<button type="button" class="ymd-sat" data-ymd-oy="' + k(a.kod) + '" aria-label="' + k(a.kod) + ' için oy ver, şu an ' + sayi(a.oy) + ' oy">' + ic + '</button>';
    return '<div class="ymd-sat' + (e === 'sonuc' && a.kazandi ? ' ymd-kaz' : benim && e !== 'sonuc' ? ' ymd-ben' : '') + '">' + ic + '</div>';
  }
  function ciz() {
    var kap = el('ymdKap'); if (!kap || !S.d) return;
    var d = S.d, e = evre(); if (e === 'yok') { kap.innerHTML = '<div class="bos">Şu an süren bir oylama yok.</div>'; return; }
    var l = d.adaylar || [], top = l.reduce(function (t, a) { return t + Number(a.oy || 0); }, 0);
    var metin = e === 'sonuc' ? (kazanan() ? 'Oyuncuların seçimi: <b>' + k(kazanan()) + '</b>. Bütün ekibe yıl boyunca verdiği emek için teşekkürler.' : 'Oylama sonuçlandı.')
      : e === 'sayim' ? 'Oylama kapandı. Oylar sayılıyor, sonuç birazdan burada.'
      : d.oyum ? 'Oyun ' + k(d.oyum) + ' için kaydedildi. Sonuç burada açıklanacak: ' + saat(d.bit) + '.' : 'Yıl boyunca sana en çok yardımcı olan moderatörü seç. 1 oy hakkın var, sonradan değiştirilemez. Sonuç: ' + saat(d.bit) + '.';
    kap.innerHTML = '<div class="ymd-bas">' + kalkan() + '<h2>' + k(d.ad) + '</h2><p>' + metin + '</p><span class="ymd-sure">' + (e === 'oy' ? 'Kalan süre: ' + sure() : e === 'sonuc' ? sayi(top) + ' oy sayıldı' : '') + '</span></div>'
      + (e === 'oy' && d.engel ? '<div class="ymd-uy">' + k(d.engel) + '</div>' : '') + l.map(function (a) { return satir(a, e, top); }).join('')
      + '<p class="ymd-dip">' + (e === 'oy' ? 'Şimdiye kadar ' + sayi(d.toplam) + ' oyuncu oy verdi; sayılar canlı yenilenir. ' : '') + 'Moderatörler yalnız görev kodlarıyla yer alır. Her cihazdan bir kişi oy verebilir.</p>';
  }
  function yenile(sessiz) { return al(true).then(function () { ciz(); kartTazele(); }, function (err) { var kap = el('ymdKap'); if (kap && !S.d) kap.innerHTML = '<div class="bos">' + k(ileti(err)) + '</div>'; else if (!sessiz && typeof toast === 'function') toast(ileti(err), true); }); }
  function ekran() { stil(); iskelet('Yılın Moderatörü', '<div id="ymdKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); if (S.d) ciz(); yenile(false); }
  window.yilinModeratoruAc = function () { if (typeof modalKapat === 'function') modalKapat(); ekranAc(ekran); };

  async function oyVer(kod) {
    if (S.gonder) return;
    if (!(await onayla(k(kod) + ' için oy ver', 'Oyun <b>' + k(kod) + '</b> kodlu moderatöre gidecek. Sonradan değiştirilemez.', 'Oyumu ver')) || S.gonder) return;
    S.gonder = true; var b = Date.now();
    try { yaz(await API.rpc('yilin_moderatoru_oyla', { p_kod: kod }), b); if (typeof toast === 'function') toast('Oyun kaydedildi.'); ciz(); kartTazele(); }
    catch (err) { if (typeof toast === 'function') toast(ileti(err), true); yenile(true); }
    finally { S.gonder = false; }
  }
  document.addEventListener('click', function (ev) {
    var t = ev.target && ev.target.closest ? ev.target.closest('[data-ymd],[data-ymd-oy]') : null; if (!t) return;
    if (t.hasAttribute('data-ymd-oy')) oyVer(t.getAttribute('data-ymd-oy')); else window.yilinModeratoruAc();
  });

  /* Gündem kartı: sandikGundemHtml'i sarar (yilin_enleri.js ile aynı yöntem). */
  var eski = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ''; try { once = typeof eski === 'function' ? eski.apply(this, arguments) || '' : ''; } catch (_) {}
    if (S.yok) return once;
    stil(); al(false).then(kartTazele, function () {});
    var h = kartHtml(); return once + '<div id="ymdKartYer" data-imza="' + k(imza(h)) + '">' + h + '</div>';
  };
  document.addEventListener('visibilitychange', function () { if (document.hidden || S.yok) return; if (el('ymdKap')) yenile(true); else if (el('ymdKartYer')) al(false).then(kartTazele, function () {}); });
  setInterval(function () {
    if (document.hidden || !S.d || !S.d.var || S.d.sonuc) return;
    var x = document.querySelectorAll('[data-ymd-sure]'), m = ms(S.d.bit) - an(); if (!x.length && !el('ymdKap') && !el('ymdKartYer')) return;
    x.forEach(function (y) { y.textContent = kalan(m); });
    // Kapanış geçti: sunucu dakikada bir sayar. Herkes aynı anda sormasın diye 10–40 sn arayla tazelenir.
    if (m <= 0 && !S.plan) { S.plan = true; ciz(); kartTazele(); setTimeout(function () { S.plan = false; yenile(true); }, 10000 + Math.random() * 30000); }
    // Ekran açıkken oy sayıları 12–20 sn'de bir yenilenir.
    if (m > 0 && el('ymdKap') && !el('modal') && !S.gonder && Date.now() >= S.sonraki && (typeof YUK === 'undefined' || !YUK.otomatik || YUK.otomatik())) { S.sonraki = Date.now() + 12000 + Math.random() * 8000; if (Date.now() - S.at > 8000) yenile(true); }
  }, 1000);
  window.YMD = { ac: window.yilinModeratoruAc, tazele: function () { return yenile(true); } };
})();
