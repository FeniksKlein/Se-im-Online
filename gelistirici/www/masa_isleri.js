/* 01.01.2027 · MASANDAKİ İŞLER (window.MSI) — belediye başkanı, bakan, milletvekili. Valinin listesi valilik.js'te (masamHtml).
   Sunucu: sql/zz_20270101_masa_isleri.sql (masa_isleri; yalnız okur). `masa_isleri` kapalıysa ya da işlev yoksa hiçbir şey görünmez.
   Yer tutucular: .msTam (tam liste: Yönetim, Görev Masası) · .msSerit (tek satır: Meclis, Bakanlık masası, Şehir Yönetimi). Tek istek, 45 sn ortak önbellek. */
(function () {
  'use strict';
  if (window.MSI) return;
  var S = { v: null, t: 0, ist: null, yok: false };
  var esc = function (s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var F = function (a) { return typeof window[a] === 'function'; };
  var say = function (x) { return (Number(x) || 0).toLocaleString('tr-TR'); };
  function makamVar() { try { return (D.durum.profil.makamlar || []).some(function (m) { return !m.yardimci && /^(bel|bakan|mv)$/.test(m.tur); }); } catch (_) { return false; } }
  function kalan(ms) { var d = Math.ceil(ms / 6e4), s = Math.floor(d / 60), g = Math.floor(s / 24); return g ? g + ' gün ' + (s % 24) + ' sa' : s ? s + ' sa ' + (d % 60) + ' dk' : d + ' dk'; }
  function kimler(fn) { try { return fn(); } catch (_) { return false; } }
  /* tür: [simge, bu cihazda açılabilir mi, aç] */
  var T = {
    gorusme: ['🗓', function () { return F('randevuDetay'); }, function (x) { return x.canli && F('randevuOda') ? randevuOda(x.id) : randevuDetay(x.id); }],
    talep: ['🤝', function () { return F('randevuDetay'); }, function (x) { return randevuDetay(x.id); }],
    ziyaret: ['💬', function () { return F('randevuDetay'); }, function (x) { return randevuDetay(x.id); }],
    kriz: ['🚨', function () { return F('krizMasasiAc'); }, function () { return krizMasasiAc(); }],
    kurul: ['🏛', function () { return F('valilikEkrani'); }, function () { return ekranAc(valilikEkrani); }],
    davet: ['✉', function () { return F('bildirimEkrani'); }, function () { return ekranAc(bildirimEkrani); }],
    cimer: ['📨', function () { return typeof cimerEkrani === 'function'; }, function () { CIMER.sekme = 'gelen'; return ekranAc(cimerEkrani); }],
    belkriz: ['🚨', function () { return typeof belediyeSehirYonetimEkrani === 'function'; }, function () { D._belediyeSehirMod = 'kriz'; return ekranAc(belediyeSehirYonetimEkrani); }],
    soru: ['❓', function () { return !!window.tbmmMerkez; }, function () { return tbmmMerkez.git('bana'); }],
    yardim: ['🏙', function () { return F('belediyeYardimAc'); }, function () { return belediyeYardimAc(); }],
    valiodenek: ['🏛', function () { return F('valilikEkrani'); }, function () { window._vlIlkSekme = 'odenek'; return ekranAc(valilikEkrani); }],
    kanun: ['🗳', function () { return typeof kanunEkrani === 'function'; }, function (x) { return ekranAc(function () { return kanunEkrani(x.id); }); }],
    komisyon: ['📋', function () { return !!(window.tbmmMerkez && tbmmMerkez.kanun); }, function (x) { return tbmmMerkez.kanun(x.id); }],
    arastirma: ['🔎', function () { return !!(window.tbmmMerkez && tbmmMerkez.arastirma); }, function (x) { return tbmmMerkez.arastirma(x.id); }],
    fezleke: ['⚖', function () { return F('mvFezlekeAc'); }, function (x) { return mvFezlekeAc(x.id); }],
    ozel: ['✉', function () { return typeof sekmeAc === 'function'; }, function () { return sekmeAc('sohbet'); }]
  };
  function isler() {
    var l = ((S.v && S.v.isler) || []).filter(function (x) { return T[x.t] && kimler(T[x.t][1]); }).map(function (x) { return Object.assign({}, x, { s: x.son ? new Date(x.son).getTime() : Infinity }); });
    var oz = 0; try { oz = Number(D.okunmamis.ozel) || 0; } catch (_) {}
    if (oz) l.push({ t: 'ozel', b: say(oz) + ' okunmamış özel mesaj', k: 'Sohbet', s: Infinity });
    return l.sort(function (a, b) { return (b.canli ? 1 : 0) - (a.canli ? 1 : 0) || (a.s === b.s ? 0 : a.s - b.s); });
  }
  function al(zorla) {
    if (S.yok || !makamVar()) return Promise.resolve(null);
    if (!zorla && S.v && Date.now() - S.t < 45000) return Promise.resolve(S.v);
    if (S.ist) return S.ist;
    S.ist = API.rpc('masa_isleri').then(function (v) { S.ist = null; S.v = v && v.acik ? v : null; S.t = Date.now(); return S.v; },
      function (h) { S.ist = null; if (/could not find|schema cache|404|does not exist|PGRST202/i.test(String(h && h.message))) S.yok = true; return S.v; });
    return S.ist;
  }
  function stil() {
    if (document.getElementById('msiStil')) return; var s = document.createElement('style'); s.id = 'msiStil';
    s.textContent = '.msi{margin:0 0 12px;padding:14px;border-radius:16px;background:linear-gradient(165deg,rgba(242,179,61,.14),transparent 55%),var(--panel);box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.5)}' +
      '.msi h2{display:flex;align-items:baseline;gap:8px;margin:0;font-family:var(--disp);font-size:22px;line-height:1.2}.msi h2 i{font-style:normal;font-size:14px;color:var(--mut)}.msi>p{margin:4px 0 0;font-size:14px;line-height:1.45;color:var(--txt2)}' +
      '.msi-l{margin:10px 0 0}.msi-l button,.msi-s{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:58px;padding:9px 11px;margin:0 0 8px;border:0;border-radius:13px;text-align:left;font:inherit;color:var(--txt);background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2);cursor:pointer}' +
      '.msi-l button.acil{box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.6)}.msi-l button.canli,.msi-l button.gec{box-shadow:inset 0 0 0 1.5px rgba(232,60,75,.75)}' +
      '.msi-l u,.msi-s u{flex:none;width:34px;height:34px;border-radius:10px;display:grid;place-items:center;text-decoration:none;font-size:17px;background:rgba(76,123,217,.2)}' +
      '.msi-l span,.msi-s span{flex:1;min-width:0;overflow-wrap:anywhere}.msi-l b,.msi-s b{display:block;font-size:15px;line-height:1.3}.msi-l small,.msi-s small{display:block;margin-top:2px;font-size:13.5px;line-height:1.35;color:var(--txt2)}' +
      '.msi-l em{display:block;margin-top:2px;font-style:normal;font-size:13px;color:#FFD98C}.msi-l .gec em,.msi-l .canli em{color:#ff9ea3}.msi-l q,.msi-s q{flex:none;quotes:none;font-size:20px;color:var(--mut)}' +
      '.msi details>summary{display:flex;align-items:center;min-height:46px;font-size:14.5px;font-weight:700;cursor:pointer}.msi-y{padding:9px 0;border-top:1px solid var(--line2);font-size:14.5px;line-height:1.4;overflow-wrap:anywhere}.msi-y small{display:block;font-size:13px;color:var(--mut)}' +
      '.msi-bos{padding:14px 2px;color:var(--mut);font-size:14.5px}.msi-s{margin:0 0 12px;box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.5);background:linear-gradient(165deg,rgba(242,179,61,.14),transparent 60%),var(--panel)}';
    document.head.appendChild(s);
  }
  function sonYazi(x, t) { if (x.canli) return x.t === 'gorusme' ? (x.s <= t ? 'şu an sürüyor' : 'birazdan başlıyor') : 'başladı'; if (x.gecen) return say(x.gecen) + ' tanesinin süresi geçti'; if (x.s === Infinity) return ''; return x.s <= t ? 'süresi geçti' : (x.t === 'gorusme' ? 'başlamasına ' : 'kalan ') + kalan(x.s - t); }
  function satir(x, t) {
    var y = sonYazi(x, t), c = x.canli ? 'canli' : x.gecen || x.s <= t ? 'gec' : x.s - t < 216e5 ? 'acil' : '';
    return '<button type="button" class="' + c + '" data-msi="' + esc(x.t) + '" data-id="' + (Number(x.id) || 0) + '"><u aria-hidden="true">' + T[x.t][0] + '</u><span><b>' + esc(x.b) + '</b><small>' + esc(x.k) + '</small>' + (y ? '<em>' + y + '</em>' : '') + '</span><q aria-hidden="true">›</q></button>';
  }
  function tamHtml() {
    if (!S.v || !(S.v.makamlar || []).length) return '';
    var t = an(), l = isler(), y = S.v.yapilan || [];
    return '<section class="msi"><h2>Masandaki işler <i>' + say(l.length) + '</i></h2><p>' + S.v.makamlar.map(function (m) { return esc(m.ad); }).join(' · ') + '. Dokununca o işe gidersin.</p>' +
      '<div class="msi-l">' + (l.slice(0, 5).map(function (x) { return satir(x, t); }).join('') || '<div class="msi-bos">Masan temiz, bekleyen işin yok.</div>') + '</div>' +
      (l.length > 5 ? '<details><summary>' + say(l.length - 5) + ' iş daha</summary><div class="msi-l">' + l.slice(5).map(function (x) { return satir(x, t); }).join('') + '</div></details>' : '') +
      (y.length ? '<details><summary>Yapılan ve kaçırılan işler</summary>' + y.map(function (x) { var z = ''; try { z = tarihSaat(x.z); } catch (_) {} return '<div class="msi-y"><b>' + (x.iyi ? '✓ ' : '✗ ') + esc(x.b) + '</b><small>' + esc(x.k) + ' · ' + esc(z) + '</small></div>'; }).join('') + '</details>' : '') + '</section>';
  }
  function seritHtml() {
    if (!S.v || !(S.v.makamlar || []).length) return ''; var l = isler(); if (!l.length) return '';
    var t = an(), y = sonYazi(l[0], t);
    return '<button type="button" class="msi-s" data-msi="masa"><u aria-hidden="true">' + T[l[0].t][0] + '</u><span><b>Masanda ' + say(l.length) + ' iş bekliyor</b><small>' + esc(l[0].b) + (y ? ' · ' + y : '') + '</small></span><q aria-hidden="true">›</q></button>';
  }
  function koy() { stil(); document.querySelectorAll('.msTam,.msSerit').forEach(function (k) { var h = k.classList.contains('msTam') ? tamHtml() : seritHtml(); if (k._h !== h) { k._h = h; k.innerHTML = h; } }); }
  /* ekranlar çizildikten sonra çağırır: önce eldeki liste, sonra tazesi */
  function yaz(zorla) { if (!document.querySelector('.msTam,.msSerit')) return Promise.resolve(); if (S.v) koy(); return al(zorla).then(koy, function () {}); }
  function ekran() { iskelet('Masandaki işler', '<div class="msTam"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); return yaz(true).then(function () { var k = document.querySelector('.msTam'); if (k && !k.innerHTML) k.innerHTML = '<div class="bos">Liste şu an açılamadı. Biraz sonra yeniden dene.</div>'; }); }
  function ac() { try { modalKapat(); } catch (_) {} return ekranAc(ekran); }
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-msi]'); if (!b) return; ev.preventDefault(); var k = b.getAttribute('data-msi'), id = Number(b.getAttribute('data-id')) || 0;
    if (k === 'masa') return ac(); var x = isler().filter(function (q) { return q.t === k && (Number(q.id) || 0) === id; })[0]; if (!x) return;
    S.t = 0; /* iş görülünce dönüşte liste tazelensin */ try { T[k][2](x); } catch (h) { try { toast('Bu ekran açılamadı. Menüden dene.', true); } catch (_) {} }
  });
  window.MSI = { yaz: yaz, ac: ac, var: makamVar, _S: S };
  window.masamAc = ac;
})();
