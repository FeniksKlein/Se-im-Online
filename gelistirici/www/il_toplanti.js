/* 23.12.2026 · İL BAŞKANLARI TOPLANTISI (sunucu: sql/zz_20261223_oneriler.sql · parti_toplanti_*)
   - Genel başkan partisinin il başkanlarını belirlediği saatte toplantıya çağırır; oda süre dolunca yazmaya kapanır, konuşulanlar okunur.
   - Oda = görüşme odası (sohbetEkrani('gr:<id>')); giriş gorusme_gir ile. */
(function () {
  'use strict';
  if (window.SO_IL_TOPLANTI) return;
  var S = { v: null, kur: null, oda: null, sayac: 0 };
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(f, a) { return API.rpc(f, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(e) { var m = String((e && e.message) || e || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (x) { return m; } }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function ms(t) { return t ? new Date(t).getTime() : 0; }
  function iki(n) { return (n < 10 ? '0' : '') + n; }
  function ts(t) { return new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); }
  function st(t) { return new Date(t).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }); }
  function kalan(m) {
    if (m <= 0) return '00:00'; var s = Math.floor(m / 1000), g = Math.floor(s / 86400), sa = Math.floor(s % 86400 / 3600), d = Math.floor(s % 3600 / 60);
    return g ? g + ' gün ' + sa + ' sa' : (sa ? sa + ':' : '') + iki(d) + ':' + iki(s % 60);
  }
  function stil() {
    if (document.getElementById('iltStil')) return;
    var s = document.createElement('style'); s.id = 'iltStil';
    s.textContent = [
      '.ilt-hero{border-radius:20px;padding:18px 16px 16px;margin-bottom:12px;color:#fff;background:linear-gradient(140deg,#12324a,#1b2a5c 60%,#2a2560);border:1px solid rgba(120,180,255,.3)}',
      '.ilt-hero h2{font-size:21px;line-height:1.2;margin:0 0 6px;font-weight:850}.ilt-hero p{font-size:14.5px;line-height:1.5;margin:0;opacity:.94}.ilt-hero .ilt-b{margin-top:14px}',
      '.ilt-b{display:flex;align-items:center;justify-content:center;width:100%;box-sizing:border-box;min-height:48px;padding:11px 14px;border-radius:13px;border:0;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;cursor:pointer;background:#2f7fe0;color:#fff;margin-top:9px}',
      '.ilt-b:disabled{opacity:.5;cursor:default}.ilt-b.iki{background:transparent;border:1px solid var(--line2,rgba(255,255,255,.2));color:var(--txt,#fff)}',
      '.ilt-not{font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:8px}.ilt-hero .ilt-not{color:#fff;opacity:.85}',
      '.ilt-bas{margin:18px 2px 8px;font-size:14px;font-weight:800;color:var(--mut,#9aa6cc)}',
      '.ilt-k{border-radius:16px;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));padding:13px;margin-bottom:10px}.ilt-k.canli{border-color:#2fae7b}',
      '.ilt-k b.ilt-konu{display:block;font-size:17px;line-height:1.3;margin-top:8px;overflow-wrap:anywhere}.ilt-k p{font-size:14px;line-height:1.5;color:var(--txt2,#cfd6ee);margin:6px 0 0;overflow-wrap:anywhere}',
      '.ilt-ku{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;font-size:13px;color:var(--mut,#9aa6cc);font-weight:700}.ilt-rz{font-size:12.5px;font-weight:850;padding:4px 10px;border-radius:999px;background:rgba(127,140,180,.2);color:var(--txt2,#cfd6ee)}.ilt-rz.canli{background:#2fae7b;color:#04241a}',
      '.ilt-k details{margin-top:9px;font-size:14px;color:var(--txt2,#cfd6ee)}.ilt-k summary{min-height:44px;display:flex;align-items:center;cursor:pointer;font-weight:800}.ilt-k details div{padding:7px 0;border-top:1px solid var(--line2,rgba(255,255,255,.08));display:flex;justify-content:space-between;gap:10px;overflow-wrap:anywhere}',
      '.ilt-f>label{display:block;font-size:13.5px;font-weight:800;color:var(--txt2,#cfd6ee);margin:14px 0 6px}',
      '.ilt-f input[type=text],.ilt-f textarea,.ilt-f input[type=datetime-local]{width:100%;box-sizing:border-box;min-height:48px;padding:11px 12px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.18));background:var(--panel2,rgba(255,255,255,.05));color:var(--txt,#fff);font:inherit;font-size:16px}.ilt-f textarea{min-height:84px;resize:vertical}',
      '.ilt-cip{display:flex;gap:7px;flex-wrap:wrap}.ilt-cip button{min-height:44px;padding:0 13px;border-radius:999px;border:1px solid var(--line2,rgba(255,255,255,.16));background:transparent;color:var(--txt2,#cfd6ee);font:inherit;font-size:14.5px;font-weight:800;cursor:pointer}.ilt-cip button.aktif{background:#2f7fe0;border-color:#2f7fe0;color:#fff}',
      '.ilt-l{border-radius:14px;border:1px solid var(--line2,rgba(255,255,255,.12));padding:2px 12px;max-height:340px;overflow-y:auto}.ilt-l label{display:flex;align-items:center;gap:10px;min-height:48px;padding:5px 0;border-bottom:1px solid var(--line2,rgba(255,255,255,.07));cursor:pointer}.ilt-l label:last-child{border-bottom:0}',
      '.ilt-l input{flex:none;width:22px;height:22px;accent-color:#2f7fe0}.ilt-l span{min-width:0;font-size:14.5px;line-height:1.3;overflow-wrap:anywhere}.ilt-l small{display:block;font-size:13px;color:var(--mut,#9aa6cc)}',
      '.ilt-oda{flex:none;padding:10px 12px;background:linear-gradient(180deg,#14304a,#1b2450);border-bottom:1px solid rgba(120,180,255,.3);color:#fff}.ilt-oda.bitti{background:#23283d}',
      '.ilt-oda div{display:flex;justify-content:space-between;gap:10px;font-size:14px;font-weight:800}.ilt-oda div span:last-child{font-variant-numeric:tabular-nums;white-space:nowrap}.ilt-oda p{margin:4px 0 0;font-size:13px;line-height:1.35;opacity:.88;overflow-wrap:anywhere}',
      '.ilt-bos{border-radius:16px;border:1px dashed var(--line2,rgba(255,255,255,.18));padding:18px 14px;text-align:center;color:var(--mut,#9aa6cc);font-size:14.5px;line-height:1.5}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- ana ekran */
  function kart(m) {
    var h = '<div class="ilt-k ' + m.durum + '"><div class="ilt-ku"><span class="ilt-rz ' + m.durum + '">' + (m.durum === 'canli' ? 'Şu an sürüyor' : m.durum === 'planli' ? 'Planlandı' : m.durum === 'iptal' ? 'İptal edildi' : 'Bitti') + '</span><span>' + ts(m.bas) + '–' + st(m.bit) + '</span></div>' +
      '<b class="ilt-konu">' + esc(m.konu) + '</b>' + (m.gundem ? '<p>' + esc(m.gundem) + '</p>' : '') +
      '<p>' + (m.ben_topladim ? '' : 'Toplayan: ' + esc(m.gb) + ' · ') + m.davetli + ' il başkanı çağrıldı' + (m.katilan ? ', ' + m.katilan + ' katıldı' : '') + '</p>' + (m.iptal_neden ? '<p>' + esc(m.iptal_neden) + '</p>' : '');
    if (m.durum === 'planli' && !m.girebilir) h += '<p>Başlamasına <b data-ilt-kalan="' + ms(m.bas) + '">' + kalan(ms(m.bas) - an()) + '</b> var. Odaya 5 dakika kala girilir.</p>';
    if (m.girebilir && m.durum !== 'iptal') h += '<button type="button" class="ilt-b' + (m.durum === 'bitti' ? ' iki' : '') + '" data-ilt-gir="' + m.id + '">' + (m.durum === 'bitti' ? 'Konuşulanları oku' : 'Katıl') + '</button>';
    if (m.ben_topladim && (m.durum === 'canli' || m.durum === 'planli')) h += '<button type="button" class="ilt-b iki" data-ilt-bitir="' + m.id + '">' + (m.durum === 'canli' ? 'Toplantıyı bitir' : 'Toplantıyı iptal et') + '</button>';
    if (m.kisiler && m.kisiler.length) h += '<details><summary>Kimler çağrıldı?</summary>' + m.kisiler.map(function (k) { return '<div><span>' + esc(k.ad) + '</span><span>' + (k.geldi ? 'Katıldı' : m.durum === 'bitti' ? 'Gelmedi' : 'Bekleniyor') + '</span></div>'; }).join('') + '</details>';
    return h + '</div>';
  }
  function anaHtml(v) {
    var l = v.toplantilar || [], ak = l.filter(function (m) { return m.durum === 'canli' || m.durum === 'planli'; }), gc = l.filter(function (m) { return ak.indexOf(m) < 0; });
    var h = '<div class="ilt-hero"><h2>İl Başkanları Toplantısı</h2><p>' + (v.gb_mi ? 'İl başkanlarını belirlediğin saatte toplantıya çağır. Toplantı odası yalnız sana ve çağırdığın il başkanlarına açıktır.'
      : v.il_baskani_mi ? 'Genel başkanın toplantıya çağırınca bildirim gelir; saati gelince buradan “Katıl”a dokunursun.' : 'Bu toplantıya genel başkan ve çağırdığı il başkanları girer.') + '</p>';
    if (v.gb_mi) {
      var n = (v.kisiler || []).length, engel = ak.length ? 'Planlı ya da süren bir toplantın var; yenisini o bitince kurabilirsin.' : v.kalan < 1 ? 'Bugünkü toplantı hakkın doldu (günde 2).' : !n ? 'Partinde görevli il başkanı yok. Önce il başkanı görevlendir.' : '';
      h += '<button type="button" class="ilt-b" id="iltKur"' + (engel ? ' disabled' : '') + '>Toplantı düzenle</button><div class="ilt-not">' + (engel || n + ' il başkanın var. Bugün ' + v.kalan + ' toplantı hakkın kaldı.') + '</div>';
    }
    h += '</div>' + ak.map(kart).join('');
    if (!ak.length && !v.gb_mi) h += '<div class="ilt-bos">Şu an çağrıldığın bir toplantı yok.</div>';
    if (gc.length) h += '<div class="ilt-bas">Son 14 gündeki toplantılar</div>' + gc.map(kart).join('');
    return h;
  }
  function ekran() {
    stil();
    iskelet('İl Başkanları Toplantısı', '<div id="iltAna"><div class="ilt-bos">Yükleniyor…</div></div>', { geri: true });
    return rpc('parti_toplanti_merkez').then(function (v) {
      S.v = v || {}; var k = document.getElementById('iltAna'); if (k) { k.innerHTML = anaHtml(S.v); sayacBaslat(); }
    }, function (e) { var k = document.getElementById('iltAna'); if (k) k.innerHTML = '<div class="ilt-bos">' + esc(hataYaz(e)) + '</div>'; });
  }
  function ac() { if (typeof ekranAc === 'function') ekranAc(ekran); }

  /* ---------------------------------------------------------------- toplantı düzenle */
  var ZAMAN = [['15', '15 dk sonra'], ['30', '30 dk sonra'], ['60', '1 saat sonra'], ['ozel', 'Saat seç']];
  function cip(id, l, sec) { return '<div class="ilt-cip" id="' + id + '">' + l.map(function (z) { return '<button type="button" data-d="' + z[0] + '" class="' + (String(sec) === String(z[0]) ? 'aktif' : '') + '">' + z[1] + '</button>'; }).join('') + '</div>'; }
  function kurEkrani() {
    stil(); var K = S.kur;
    iskelet('Toplantı düzenle', '<div class="ilt-f"><label for="iltKonu">Konu</label><input type="text" id="iltKonu" maxlength="120" placeholder="Örn. Seçim öncesi il hazırlıkları" value="' + esc(K.konu) + '">' +
      '<label for="iltGundem">Gündem notu (isteğe bağlı)</label><textarea id="iltGundem" maxlength="500" placeholder="İl başkanları ne hazırlayıp gelsin?">' + esc(K.gundem) + '</textarea>' +
      '<label>Ne zaman?</label>' + cip('iltZaman', ZAMAN, K.zaman) + '<input type="datetime-local" id="iltSaat" aria-label="Toplantı günü ve saati" style="margin-top:8px;' + (K.zaman === 'ozel' ? '' : 'display:none') + '" value="' + esc(K.saat) + '">' +
      '<label>Ne kadar sürsün?</label>' + cip('iltSure', [[30, '30 dk'], [45, '45 dk'], [60, '60 dk'], [90, '90 dk']], K.sure) +
      '<label>Kimler çağrılsın?</label><button type="button" class="ilt-b iki" id="iltHepsi" style="margin:0 0 8px"></button><div class="ilt-l">' +
      (S.v.kisiler || []).map(function (k) { return '<label><input type="checkbox" data-ilt-kad="' + esc(k.kad) + '"' + (K.sec[k.kad] ? ' checked' : '') + '><span><b>' + esc(k.il) + '</b><small>' + esc(k.ad) + (k.gecici ? ' · geçici' : '') + (k.aktif ? '' : ' · bugün girmedi') + '</small></span></label>'; }).join('') +
      '</div><button type="button" class="ilt-b" id="iltGonder" style="margin-top:14px"></button></div>', { geri: true });
    say();
  }
  function secili() { return Object.keys(S.kur.sec).filter(function (a) { return S.kur.sec[a]; }); }
  function say() {
    var n = secili().length, b = document.getElementById('iltGonder'), h = document.getElementById('iltHepsi');
    if (b) b.textContent = n ? n + ' il başkanını çağır' : 'İl başkanı seç';
    if (h) h.textContent = n === (S.v.kisiler || []).length ? 'Seçimi kaldır' : 'Hepsini seç';
  }
  function kurAc() { var sec = {}; (S.v.kisiler || []).forEach(function (k) { sec[k.kad] = true; }); S.kur = { konu: '', gundem: '', zaman: '30', saat: '', sure: 45, sec: sec }; ekranAc(kurEkrani); }
  function gonder(b) {
    var K = S.kur, n = secili().length, bas; K.konu = K.konu.trim();
    if (K.konu.length < 10) return tst('Konu en az 10 karakter olmalı.', true);
    if (!n) return tst('En az bir il başkanı seç.', true);
    if (K.zaman === 'ozel') { bas = K.saat ? new Date(K.saat) : null; if (!bas || isNaN(bas.getTime())) return tst('Toplantının gün ve saatini seç.', true); }
    else bas = new Date(Math.ceil((an() + K.zaman * 60000) / 300000) * 300000);
    Promise.resolve(typeof onayla === 'function' ? onayla('Toplantı kurulsun mu?', '“' + K.konu + '” konusuyla ' + n + ' il başkanı ' + ts(bas) + ' için çağrılacak. Hepsine şimdi bildirim gider.', 'Çağır', false) : true).then(function (ok) {
      if (!ok) return; b.disabled = true;
      return rpc('parti_toplanti_kur', { p_konu: K.konu, p_gundem: K.gundem.trim() || null, p_bas: bas.toISOString(), p_sure: +K.sure, p_kisiler: secili() }).then(function (r) {
        tst(r.davetli + ' il başkanı çağrıldı. Toplantı ' + ts(r.bas) + '.'); if (typeof geriGit === 'function') geriGit(); else ac();
      }, function (e) { b.disabled = false; tst(hataYaz(e), true); });
    });
  }

  /* ---------------------------------------------------------------- oda */
  function odaAc(id, b) {
    if (typeof window.sohbetEkrani !== 'function') return tst('Sohbet ekranı açılamadı. Uygulamayı kapatıp yeniden aç.', true);
    b.disabled = true; var m = (S.v.toplantilar || []).filter(function (x) { return x.id === id; })[0] || {};
    return rpc('gorusme_gir', { p_id: id }).then(function (r) {
      b.disabled = false; S.oda = { id: id, bas: ms(r.bas), bit: ms(r.bit), konu: m.konu || '', evre: null };
      if (m.durum === 'bitti') S.oda.bit = Math.min(S.oda.bit, an());
      ekranAc(function () { var p = window.sohbetEkrani('gr:' + id); serit(); Promise.resolve(p).then(function () { serit(); yazi(); sayacBaslat(); }, function () {}); return p; });
    }, function (e) { b.disabled = false; tst(hataYaz(e), true); });
  }
  function evre(t) { return t < S.oda.bas ? 'once' : t < S.oda.bit ? 'canli' : 'bitti'; }
  function serit() {
    var o = S.oda, ust = document.querySelector('.shk-kanal .shk-ust'); if (!o || !ust) return;
    var e = document.getElementById('iltOda'), t = an(), ev = evre(t), c = document.getElementById('shkCev');
    if (!e) { e = document.createElement('div'); e.id = 'iltOda'; ust.insertAdjacentElement('afterend', e); }
    if (c) c.style.display = 'none';
    o.evre = ev; e.className = 'ilt-oda ' + ev;
    e.innerHTML = '<div><span>' + (ev === 'once' ? 'Toplantı ' + st(o.bas) + '’de başlar' : ev === 'canli' ? 'Toplantı sürüyor' : 'Toplantı bitti') + '</span><span id="iltSureK">' + sureYaz(t) + '</span></div>' + (o.konu ? '<p>' + esc(o.konu) + '</p>' : '');
  }
  function sureYaz(t) { var o = S.oda; return o.evre === 'once' ? kalan(o.bas - t) : o.evre === 'canli' ? kalan(o.bit - t) : st(o.bas) + '–' + st(o.bit); }
  function yazi() {
    var yb = document.getElementById('yazbar'), ev = S.oda && evre(an()); if (!yb || !S.oda || !document.getElementById('iltOda')) return;
    if (ev === 'canli') { var ta = document.getElementById('yaz'); if (ta) ta.placeholder = 'Toplantıya yaz'; return; }
    yb.innerHTML = '<div class="shk-not"><span>' + (ev === 'once' ? 'Oda toplantı saatinde yazmaya açılır.' : 'Toplantı bitti; oda yazmaya kapalı. Konuşulanlar burada okunabilir.') + '</span></div>';
  }
  function sayacBaslat() {
    if (S.sayac) return;
    S.sayac = setInterval(function () {
      var t = an(), var_ = false;
      document.querySelectorAll('[data-ilt-kalan]').forEach(function (e) { var_ = true; var b = +e.getAttribute('data-ilt-kalan') - t; e.textContent = kalan(b); if (b <= 300000 && !e.dataset.ok) { e.dataset.ok = 1; setTimeout(function () { if (document.getElementById('iltAna')) ekran(); }, 2000); } });
      if (S.oda && document.getElementById('iltOda')) {
        var_ = true;
        if (evre(t) !== S.oda.evre) { var on = S.oda.evre; serit(); if (on === 'once') { try { yenidenCiz(); } catch (e) {} } else yazi(); }
        else { var k = document.getElementById('iltSureK'); if (k) k.textContent = sureYaz(t); }
      }
      if (!var_) { clearInterval(S.sayac); S.sayac = 0; }
    }, 1000);
  }

  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('#iltKur,#iltGonder,#iltHepsi,[data-ilt-gir],[data-ilt-bitir],#iltZaman button,#iltSure button'); if (!b || b.disabled) return;
    if (b.id === 'iltKur') return kurAc();
    if (b.id === 'iltGonder') return gonder(b);
    if (b.id === 'iltHepsi') {
      var hepsi = secili().length !== (S.v.kisiler || []).length;
      document.querySelectorAll('[data-ilt-kad]').forEach(function (x) { x.checked = hepsi; S.kur.sec[x.getAttribute('data-ilt-kad')] = hepsi; }); return say();
    }
    if (b.hasAttribute('data-ilt-gir')) return odaAc(+b.getAttribute('data-ilt-gir'), b);
    if (b.hasAttribute('data-ilt-bitir')) {
      var canli = /bitir/.test(b.textContent);
      return Promise.resolve(onayla(canli ? 'Toplantı bitsin mi?' : 'Toplantı iptal edilsin mi?', canli ? 'Oda yazmaya kapanır; konuşulanlar okunmaya devam eder.' : 'Çağırdığın il başkanlarına iptal bildirimi gider.', canli ? 'Bitir' : 'İptal et', true)).then(function (ok) {
        if (ok) return rpc('parti_toplanti_bitir', { p_id: +b.getAttribute('data-ilt-bitir') }).then(function (r) { tst(r.iptal ? 'Toplantı iptal edildi.' : 'Toplantı bitti.'); if (document.getElementById('iltAna')) ekran(); }, function (e) { tst(hataYaz(e), true); });
      });
    }
    var z = b.parentNode.id === 'iltZaman'; S.kur[z ? 'zaman' : 'sure'] = b.getAttribute('data-d');
    b.parentNode.querySelectorAll('button').forEach(function (x) { x.classList.toggle('aktif', x === b); });
    if (z) document.getElementById('iltSaat').style.display = S.kur.zaman === 'ozel' ? '' : 'none';
  });
  document.addEventListener('input', function (ev) {
    var e = ev.target, K = S.kur; if (!K || !e) return;
    if (e.id === 'iltKonu') K.konu = e.value; else if (e.id === 'iltGundem') K.gundem = e.value; else if (e.id === 'iltSaat') K.saat = e.value;
    else if (e.hasAttribute && e.hasAttribute('data-ilt-kad')) { K.sec[e.getAttribute('data-ilt-kad')] = e.checked; say(); }
  });
  window.SO_IL_TOPLANTI = { S: S };
  window.ilToplantiAc = ac;
})();
