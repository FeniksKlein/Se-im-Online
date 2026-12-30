/* =====================================================================
   31.12.2026 · OYUNCU ÖNERİLERİ 2 (window.ON3): avukata genel vekâlet ve ilin projesi. Ercan ön izlemeyi onayladı.
   Sunucu: sql/zz_20261231_oyuncu_onerileri_2.sql. Çağıranlar: avukatlik.js (kart), menu_merkezleri.js, belediye_sehir.js; il sayfasındaki tabelayı kendisi ekler.
   ===================================================================== */
(function () {
  'use strict';
  if (window.ON3) return;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var tl = function (n) { return Math.round(+n || 0).toLocaleString('tr-TR') + '\u00a0₺'; };
  var zaman = function (z) { try { return new Date(z).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }).replace(/(\d\d):(\d\d)$/, '$1.$2'); } catch (_) { return ''; } };
  var gun = function (z) { try { return new Date(z).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', year: 'numeric' }); } catch (_) { return ''; } };
  var kck = function (v) { return String(v || '').toLocaleLowerCase('tr-TR'); };
  var kv = function (a, b) { return '<div class="kv"><span class="k">' + a + '</span><span class="v">' + b + '</span></div>'; };
  function kilit(b, f) { if (!b || b.disabled) return; b.disabled = true; return f().then(function () { b.disabled = false; }, function (x) { b.disabled = false; tst(hata(x), true); }); }

  function stil() {
    if (document.getElementById('on3Stil')) return;
    var s = document.createElement('style'); s.id = 'on3Stil';
    s.textContent = [
      '.on3-tab{background:linear-gradient(160deg,#6b4a22,#3f2a12);border:3px solid #d2ab5c;border-radius:12px;padding:15px 14px;text-align:center;color:#ffeecb;margin:12px 0;box-shadow:inset 0 0 0 1px rgba(255,238,203,.18)}',
      '.on3-tab b{display:block;font-size:22px;line-height:1.15;font-weight:800;overflow-wrap:anywhere;margin-bottom:4px}.on3-tab span{display:block;font-size:14px;line-height:1.4}',
      '.on3-cp{display:flex;gap:7px;flex-wrap:wrap;margin:8px 0}.on3-cp button{flex:1 0 auto;border:1px solid rgba(255,255,255,.18);background:rgba(255,255,255,.06);border-radius:20px;min-height:46px;padding:0 14px;font:inherit;font-weight:650;font-size:16px;color:inherit;cursor:pointer}.on3-cp button[aria-pressed=true]{background:#7B61FF;border-color:#cfc4ff;color:#fff}',
      '.on3-av{display:flex;align-items:center;gap:10px;width:100%;min-height:56px;padding:9px 12px;margin-top:7px;border:1px solid rgba(255,255,255,.14);border-radius:12px;background:rgba(255,255,255,.04);color:inherit;font:inherit;text-align:left;cursor:pointer}.on3-av span{flex:1;min-width:0;overflow-wrap:anywhere}.on3-av small{display:block;color:var(--txt2,#b9c3de);font-size:13.5px;margin-top:1px}.on3-av[aria-pressed=true]{border-color:#b7a8ff;background:rgba(123,97,255,.22)}.on3-av i{font-style:normal;font-weight:700;color:#cfc4ff;font-size:14px;flex:none}',
      '.on3-sw{display:flex;align-items:center;gap:12px;width:100%;min-height:56px;padding:8px 0;margin-top:8px;background:none;border:0;color:inherit;font:inherit;text-align:left;cursor:pointer}.on3-sw>span{flex:1;min-width:0}.on3-sw b{display:block;font-size:16px}.on3-sw small{color:var(--txt2,#b9c3de);font-size:14px}.on3-sw i{flex:none;width:52px;height:31px;border-radius:16px;background:rgba(255,255,255,.2);position:relative;transition:background .15s}.on3-sw i::after{content:"";position:absolute;left:3px;top:3px;width:25px;height:25px;border-radius:50%;background:#fff;transition:transform .15s}.on3-sw[aria-checked=true] i{background:#1f9d6b}.on3-sw[aria-checked=true] i::after{transform:translateX(21px)}',
      '.on3-dv{padding:11px 0;border-top:1px solid rgba(255,255,255,.1)}.on3-dv .btn{margin-top:8px}.on3-p{font-size:15px;line-height:1.45;color:var(--txt2,#c9d1e6);margin:6px 0 0}.on3-u{color:#ffd98a}',
      '@media(prefers-reduced-motion:reduce){.on3-sw i,.on3-sw i::after{transition:none}}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* ================================================================ 11 · genel vekâlet */
  var G = { d: null, av: null, sec: '', q: '', gun: 14, izin: false };
  function ozet(d) {
    var v = (d.verdigim || [])[0], b = (d.aldigim || []).filter(function (x) { return x.durum === 'bekliyor'; }).length, a = (d.aldigim || []).length - b, s = [];
    if (v) s.push(v.durum === 'aktif' ? 'Vekilin: Av. ' + v.avukat + ', ' + gun(v.bitis) + ' gününe kadar.' : 'Av. ' + v.avukat + ' yanıtını veriyor.');
    if (b) s.push(b + ' vekâlet teklifi seni bekliyor.'); if (a) s.push(a + ' müvekkilin var.');
    return s.join(' ');
  }
  function kart() { stil(); return '<div class="kart" id="on3Vekalet"><h3>Genel vekâlet</h3><p class="alt" data-on3-ozet>Bir avukata 7, 14 ya da 30 günlük vekâlet ver. Sana dava açılınca kendiliğinden vekilin olur.</p><button type="button" class="btn ikinci" data-on3="ac">Genel vekâlet ekranını aç</button></div>'; }
  function kartDoldur() { document.querySelectorAll('[data-on3-ozet]').forEach(function (e) { if (e._d) return; e._d = 1; rpc('genel_vekalet_durum').then(function (d) { if (!d || !d.acik) { var k = e.closest('#on3Vekalet'); if (k) k.remove(); return; } var o = ozet(d); if (o) e.textContent = o; }, function () {}); }); }
  async function vekaletEkrani() {
    stil(); if (!G.d) yukleniyor('Genel vekâlet');
    try { G.d = await rpc('genel_vekalet_durum'); if (!G.av) { var s = window.AVUKAT_DURUM || await rpc('avukat_durum'); G.av = (s && s.avukatlar) || []; } }
    catch (x) { iskelet('Genel vekâlet', '<div class="kart"><p class="alt">' + esc(hata(x)) + '</p><button type="button" class="btn ikinci" data-on3="yenile">Yeniden dene</button></div>', { geri: true }); return; }
    vCiz();
  }
  function vCiz() {
    var d = G.d || {}, v = (d.verdigim || [])[0], h = '', muv = '';
    if (!d.acik) return iskelet('Genel vekâlet', '<div class="kart"><p class="alt">Genel vekâlet şu an kapalı.</p></div>', { geri: true });
    (d.aldigim || []).filter(function (x) { return x.durum === 'bekliyor'; }).forEach(function (x) {
      h += '<div class="kart"><h2>' + esc(x.muvekkil) + ' sana vekâlet vermek istiyor</h2>' + kv('Süre', x.gun + ' gün') + kv('Adına dava açma izni', x.dava_ac ? 'Var' : 'Yok') + kv('Son yanıt', zaman(x.son_yanit)) + '<button type="button" class="btn" data-on3="yanit" data-id="' + (+x.id) + '" data-v="1">Kabul et</button><button type="button" class="btn ikinci" data-on3="yanit" data-id="' + (+x.id) + '" data-v="0">Reddet</button></div>';
    });
    (d.aldigim || []).filter(function (x) { return x.durum === 'aktif'; }).forEach(function (x) {
      muv += '<div class="kart"><h2>Müvekkilin: ' + esc(x.muvekkil) + '</h2>' + kv('Vekâletin bitişi', gun(x.bitis)) + ((x.davalar || []).length ? x.davalar.map(function (y) {
        var son = y.durum === 'karar' ? y.istinaf_son : y.savunma_son, ad = (typeof ADL_TURLER !== 'undefined' && ADL_TURLER[y.tur]) || y.tur;
        return '<div class="on3-dv"><b>Dava #' + (+y.id) + ' · ' + esc(ad) + '</b><p class="on3-p" style="margin-top:2px">Müvekkilin ' + (y.taraf === 'davali' ? 'davalı' : 'davacı') + '. ' + (y.durum === 'karar' ? 'İtiraz için son: ' : 'Savunma için son: ') + zaman(son) + '. ' + (y.vekil ? 'Vekil: Av. ' + esc(y.vekil) + '.' : '<span class="on3-u">Vekili yok.</span>') + '</p>' + (y.vekil ? '' : '<button type="button" class="btn" data-on3="ustlen" data-id="' + (+x.id) + '" data-d="' + (+y.id) + '">Dosyayı üstlen</button>') + '<button type="button" class="btn ikinci" data-on3="dosya" data-d="' + (+y.id) + '">Dosyayı aç</button></div>';
      }).join('') : '<p class="on3-p">Müvekkilinin süren davası yok. Açılırsa vekili sen olursun ve sana haber gelir.</p>') + (x.dava_ac ? '<button type="button" class="btn ikinci" data-on3="davaac" data-id="' + (+x.id) + '" data-k="' + esc(x.muvekkil) + '">Müvekkilin adına dava aç</button>' : '') + '<button type="button" class="btn tehlike" data-on3="bitir" data-id="' + (+x.id) + '" data-k="al">Vekâletten çekil</button></div>';
    });
    h += muv;
    if (v) h += '<div class="kart"><h2>' + (v.durum === 'aktif' ? 'Vekilin: Av. ' : 'Yanıt bekleniyor: Av. ') + esc(v.avukat) + '</h2>' + (v.durum === 'aktif' ? kv('Bitiş', gun(v.bitis)) : kv('Son yanıt', zaman(v.son_yanit)) + kv('Süre', v.gun + ' gün')) + kv('Adına dava açma izni', v.dava_ac ? 'Var' : 'Yok') +
      '<p class="on3-p">' + (v.durum === 'aktif' ? 'Sana dava açılınca kendiliğinden vekilin olur, sana da haber gelir. Yalnız adliye işlerine bakar; parana ve şirketlerine karışamaz.' : 'Kabul edince sana bildirim gelir.') + '</p><button type="button" class="btn tehlike" data-on3="bitir" data-id="' + (+v.id) + '" data-k="ver">' + (v.durum === 'aktif' ? 'Vekâleti geri al' : 'Teklifi geri çek') + '</button></div>';
    else h += '<div class="kart"><h2>Avukata vekâlet ver</h2><p class="on3-p">Davalarını senin yerine takip eder. Savunma süresini kaçırmazsın.</p><div class="alan"><label for="on3Q">Avukat seç</label><input id="on3Q" type="search" autocomplete="off" style="font-size:16px" placeholder="Avukat ya da büro adı" value="' + esc(G.q) + '"></div><div id="on3L">' + avListe() + '</div><div class="alan" style="margin-bottom:0"><label>Ne kadar süre?</label></div><div class="on3-cp">' + (d.gunler || [7, 14, 30]).map(function (n) { return '<button type="button" data-on3="gun" data-v="' + n + '" aria-pressed="' + (n === G.gun) + '">' + n + ' gün</button>'; }).join('') + '</div>' +
      '<button type="button" class="on3-sw" role="switch" aria-checked="' + G.izin + '" data-on3="izin"><span><b>Benim adıma dava açabilir</b><small>Dava harcı senin cüzdanından çıkar, her seferinde sana haber gelir.</small></span><i></i></button>' +
      '<button type="button" class="btn" data-on3="ver" id="on3Ver"' + (G.sec ? '' : ' disabled') + '>' + verYazi() + '</button><p class="on3-p">Avukatın 72 saat içinde kabul eder ya da reddeder. Aynı anda tek genel vekâlet verebilirsin, istediğin an geri alırsın. Ücreti aranızda konuşursunuz.</p></div>';
    iskelet('Genel vekâlet', h, { geri: true });
  }
  function verYazi() { return G.sec ? 'Av. ' + esc(G.sec) + ' için ' + G.gun + ' günlük teklif gönder' : 'Önce bir avukat seç'; }
  function avListe() {
    var q = kck(G.q), ben = ''; try { ben = D.durum.profil.kad; } catch (_) {}
    var l = (G.av || []).filter(function (a) { return a.kad !== ben && (!q || kck(a.kad).indexOf(q) >= 0 || kck(a.burosu).indexOf(q) >= 0); }).sort(function (a, b) { return (b.kad === G.sec) - (a.kad === G.sec) || (+b.kazanilan || 0) - (+a.kazanilan || 0); });
    return (l.slice(0, 6).map(function (a) { var s = a.kad === G.sec; return '<button type="button" class="on3-av" data-on3="sec" data-k="' + esc(a.kad) + '" aria-pressed="' + s + '"><span><b>Av. ' + esc(a.kad) + '</b><small>' + esc(a.burosu || 'Bağımsız avukat') + ' · ' + (+a.tamamlanan || 0) + ' dava, ' + (+a.kazanilan || 0) + ' kazanç</small></span>' + (s ? '<i>Seçildi</i>' : '') + '</button>'; }).join('') || '<p class="on3-p">Bu ada uyan avukat yok.</p>') + (l.length > 6 ? '<p class="on3-p">' + (l.length - 6) + ' avukat daha var. Adını yazarak bul.</p>' : '');
  }
  function davaAc(id, kim) {
    var P = (typeof VERI !== 'undefined' && VERI.partiler) || (D.durum && D.durum.partiler) || [], T = typeof ADL_TURLER !== 'undefined' ? ADL_TURLER : {}, izin = ['hakaret', 'iftira', 'rusvet', 'yolsuzluk', 'usulsuzluk', 'dolandiricilik', 'diger'];
    var m = modal('<h3 style="font-size:20px;font-weight:800">' + esc(kim) + ' adına dava aç</h3><p class="alt" style="margin-top:6px">Davacı müvekkilin olur, vekili sensin. Dava harcı onun cüzdanından çıkar ve ona haber gider.</p><div class="alan"><label for="on3H">Davalı oyuncunun kullanıcı adı</label><input id="on3H" autocomplete="off" autocapitalize="off" style="font-size:16px"></div><div class="alan"><label for="on3T">Dava türü</label><select id="on3T" style="font-size:16px">' + izin.map(function (k) { return '<option value="' + k + '">' + esc(T[k] || k) + '</option>'; }).join('') + '</select></div><div class="alan"><label for="on3I">İddia (en az 20 karakter)</label><textarea id="on3I" rows="4" maxlength="5000" style="font-size:16px"></textarea></div><div class="alan"><label for="on3D">Deliller</label><textarea id="on3D" rows="3" maxlength="5000" style="font-size:16px" placeholder="Örneğin: mesajın tarihi ve kanalı"></textarea></div><button type="button" class="btn" id="on3A">Davayı aç</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelector('#on3A').onclick = function () { var v = function (i) { return m.querySelector('#' + i).value.trim(); }; kilit(this, function () { return rpc('genel_vekalet_dava_ac', { p_id: id, p_hedef_tur: 'oyuncu', p_hedef: v('on3H'), p_tur: v('on3T'), p_iddia: v('on3I'), p_delil: v('on3D') }).then(function (r) { modalKapat(); tst('Dava #' + r.dava_id + ' açıldı.'); return vekaletEkrani(); }); }); };
  }

  /* ================================================================ 14 · ilin projesi */
  function tabela(d) { return '<div class="on3-tab"><b>' + esc(d.isim || d.proje) + '</b>' + (d.isim ? '<span>' + esc(d.proje) + '</span>' : '') + '<span>' + esc(d.il) + ' Belediyesi · ' + new Date(d.acilis).getFullYear() + (d.baskan ? ' · Başkan ' + esc(d.baskan) : '') + '</span>' + (d.yapan ? '<span>Yapan: ' + esc(d.yapan) + '</span>' : '') + (d.yenileme_at ? '<span>Yenilendi: ' + gun(d.yenileme_at) + '</span>' : '') + '</div>'; }
  function isYazi(s) { return s.durum === 'acik' ? (s.yenileme ? 'Yenileme ihalesi' : 'İhale') + ' teklife açık. ' + (+s.teklif || 0) + ' teklif var. Sonuç: ' + zaman(s.bit) + '.' : 'Yapım sürüyor. Teslim: ' + zaman(s.teslim) + '.'; }
  var P = { d: null };
  function projeYer() { stil(); setTimeout(projeAl, 0); return '<div id="on3Proje"></div>'; }
  function projeAl() { rpc('il_projesi_durum').then(function (d) { P.d = d; projeCiz(); }, function () {}); }
  function projeCiz() {
    var y = document.getElementById('on3Proje'), d = P.d; if (!y || !d || !d.benim) return; var h = '<div class="kart"><h2>İlin projesi: ' + esc(d.proje) + '</h2>';
    if (d.durum === 'acik') {
      h += tabela(d); var n = d.yenile;
      if (d.is) h += '<p class="on3-p">' + isYazi(d.is) + '</p>';
      else if (n) h += n.engel ? '<p class="on3-p">' + esc(n.engel) + '</p>' : bedelKv(n) + kv('Etkisi', '+' + n.memnuniyet + ' memnuniyet') + '<button type="button" class="btn" data-on3="yenilet"' + (+d.kasa < +n.butce ? ' disabled' : '') + '>Yenileme ihalesi aç</button>' + yetmez(d.kasa, n.butce);
    } else if (d.is) h += '<div class="on3-tab"><b>' + esc(d.isim || d.proje) + '</b><span>' + esc(d.proje) + '</span></div><p class="on3-p">' + isYazi(d.is) + '</p><button type="button" class="btn ikinci" onclick="ekranAc(ihaleEkrani)">Kamu ihalelerini aç</button>';
    else {
      h += '<p class="on3-p">Her ilin kendine yakışan tek bir projesi var. Adını sen koyarsın, tabelası şehirde kalır.</p>' + bedelKv(d) + kv('Etkisi', '+' + d.gelisim + ' gelişim, +' + d.memnuniyet + ' memnuniyet') + kv('Süre', '24 saat ihale, ' + d.sure + ' gün yapım');
      if (d.engel) h += '<p class="on3-p on3-u">' + esc(d.engel) + '</p>';
      else h += '<div class="alan"><label for="on3Ad">Projeye ad ver (5 ile 40 karakter)</label><input id="on3Ad" maxlength="40" autocomplete="off" style="font-size:16px" placeholder="Örneğin: Yeşil Yamaç"></div><div class="on3-tab"><b id="on3Ta">' + esc(d.proje) + '</b><span>' + esc(d.proje) + '</span><span>' + esc(d.il) + ' Belediyesi</span></div><button type="button" class="btn" data-on3="proje" disabled>İhaleye çıkar</button>' + yetmez(d.kasa, d.butce) + '<p class="on3-p">Yaşayan kişi ve parti adı verilemez. İhaleye geçerli teklif gelmezse para kasaya döner.</p>';
    }
    y.innerHTML = h + '</div>'; var i = y.querySelector('#on3Ad');
    if (i) i.oninput = function () { var v = i.value.trim(); y.querySelector('#on3Ta').textContent = v || d.proje; y.querySelector('[data-on3=proje]').disabled = v.length < 5 || +d.kasa < +d.butce; };
  }
  function bedelKv(x) { return kv('Kasadan ayrılacak', typeof BM === 'function' ? BM(x.butce) : x.butce) + kv('Şirkete en çok', tl(x.tavan)); }
  function bedel(x) { return (typeof BM === 'function' ? BM(x.butce) : x.butce + ' milyar ₺') + ''; }
  function yetmez(k, b) { return +k < +b ? '<p class="on3-p on3-u">Belediye kasası yetmiyor. Kasada ' + (typeof BM === 'function' ? BM(k) : k) + ' var.</p>' : ''; }
  function baslat(yenile, b) {
    var d = P.d, ad = yenile ? null : document.getElementById('on3Ad').value.trim(), x = yenile ? d.yenile : d;
    return onayla(yenile ? 'Projeyi yenile' : 'İhaleye çıkar', (yenile ? '' : '<b>' + esc(ad) + '</b> · ' + esc(d.proje) + '. ') + bedel(x) + ' belediye kasasından ayrılacak. Teklifler 24 saat toplanır.' + (yenile ? '' : ' Ad sonradan değiştirilemez.'), 'İhaleyi aç').then(function (o) {
      if (o) return kilit(b, function () { return rpc('il_projesi_baslat', { p_isim: ad, p_saat: 24, p_yenile: yenile }).then(function (r) { P.d = r; projeCiz(); tst('İhale açıldı. Teklifler 24 saat toplanacak.'); }); });
    });
  }
  function ilSar() {
    if (typeof window.ilDetay !== 'function' || window.ilDetay._on3) return; var once = window.ilDetay;
    var yeni = async function (id) {
      var r = await once.apply(this, arguments);
      try {
        var d = await rpc('il_projesi_durum', { p_il: +id }), m = document.querySelector('#modal .modal'); if (!d || !m || m.querySelector('.on3-tab') || (d.durum === 'yok')) return r; stil();
        var alt = m.querySelector('.gosterge') || m.querySelector('h3 + .alt') || m.querySelector('h3');
        if (alt) alt.insertAdjacentHTML('afterend', d.durum === 'acik' ? tabela(d) + (d.mod && d.isim ? '<button type="button" class="btn ikinci" data-on3="adkaldir" data-id="' + (+id) + '">Uygunsuz adı kaldır (moderatör)</button>' : '') : '<div class="kart" style="margin-top:12px"><h2>İlin projesi: ' + esc(d.proje) + '</h2><p class="on3-p">' + (d.is ? isYazi(d.is) : 'Hazırlanıyor.') + '</p></div>');
      } catch (_) { /* eski sunucu: tabela yok */ }
      return r;
    };
    Object.keys(once).forEach(function (k) { yeni[k] = once[k]; }); yeni._on3 = true; window.ilDetay = yeni; try { ilDetay = yeni; } catch (_) {}
  }
  ilSar(); setTimeout(ilSar, 5000);

  /* ================================================================ tek dinleyici */
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-on3]'); if (!b || b.disabled) return; var k = b.getAttribute('data-on3'), id = +b.getAttribute('data-id'), a = function (f, p, m) { return kilit(b, function () { return rpc(f, p).then(function (r) { G.d = r; vCiz(); tst(m); }); }); };
    if (k === 'ac') return ekranAc(vekaletEkrani);
    if (k === 'yenile') return vekaletEkrani();
    if (k === 'sec') { G.sec = b.getAttribute('data-k') === G.sec ? '' : b.getAttribute('data-k'); document.getElementById('on3L').innerHTML = avListe(); return verTaze(); }
    if (k === 'gun') { G.gun = +b.getAttribute('data-v'); b.parentNode.querySelectorAll('button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); }); return verTaze(); }
    if (k === 'izin') { G.izin = !G.izin; return b.setAttribute('aria-checked', G.izin); }
    if (k === 'ver') return a('genel_vekalet_ver', { p_kad: G.sec, p_gun: G.gun, p_dava_ac: G.izin }, 'Teklif gitti. Avukatın 72 saat içinde yanıt verir.');
    if (k === 'yanit') { var v = b.getAttribute('data-v') === '1'; return a('genel_vekalet_yanit', { p_id: id, p_kabul: v }, v ? 'Vekâleti kabul ettin.' : 'Teklifi reddettin.'); }
    if (k === 'ustlen') return a('genel_vekalet_ustlen', { p_id: id, p_dava: +b.getAttribute('data-d') }, 'Dosyanın vekili oldun.');
    if (k === 'dosya') { var n = +b.getAttribute('data-d'); return ekranAc(function () { return adliyeDosya(n); }); }
    if (k === 'davaac') return davaAc(id, b.getAttribute('data-k'));
    if (k === 'bitir') { var ver = b.getAttribute('data-k') === 'ver'; return onayla(ver ? 'Vekâleti geri al' : 'Vekâletten çekil', ver ? 'Avukatın bu vekâletle baktığı dosyalardan da çıkar. Süren davan varsa yeni bir avukat bulman gerekebilir.' : 'Bu vekâletle aldığın dosyalardan da çıkarsın. Müvekkiline haber gider.', ver ? 'Geri al' : 'Çekil', true).then(function (o) { if (o) return a('genel_vekalet_bitir', { p_id: id }, 'Vekâlet bitti.'); }); }
    if (k === 'proje') return baslat(false, b);
    if (k === 'yenilet') return baslat(true, b);
    if (k === 'adkaldir') return onayla('Adı kaldır', 'Tabelada projenin kendi adı kalır, belediye başkanına haber gider.', 'Kaldır', true).then(function (o) { if (o) rpc('il_projesi_ad_kaldir', { p_il: id }).then(function () { tst('Ad kaldırıldı.'); window.ilDetay(id); }, function (x) { tst(hata(x), true); }); });
  });
  function verTaze() { var b = document.getElementById('on3Ver'); if (b) { b.innerHTML = verYazi(); b.disabled = !G.sec; } }
  document.addEventListener('input', function (ev) { if (ev.target && ev.target.id === 'on3Q') { G.q = ev.target.value.trim(); document.getElementById('on3L').innerHTML = avListe(); } });

  window.on3VekaletEkrani = vekaletEkrani;
  window.ON3 = { kart: kart, kartDoldur: kartDoldur, projeYer: projeYer };
})();
