/* =====================================================================
   21.12.2026 · KURUM SOSYAL MEDYA HESAPLARI (X, Instagram) — moderatör onaylı
   Arka uç: sql/zz_20261221_kurum_sosyal.sql (moderatör kuyruğu parti hesaplarıyla ortak: mod_sosyal_*)
   Kurumlar: Cumhurbaşkanlığı, TBMM, Yüksek Mahkeme, bakanlıklar, valilik, belediye, ticaret odası,
   baro, dernek, sendika, gazete, TV kanalı.
   - Kurum sayfasında (herkes): "Resmî sosyal medya" kartı; onaylı hesaplar "X @ad" / "Instagram @ad" düğmesi.
   - Kurumun yetkilisi aynı kartta "Hesap ekle / yönet" (window.kurumSosyalModal).
   - Sayfalar: il sayfası (belediye, valilik, ticaret odası), Devlet (Cumhurbaşkanlığı, TBMM, Yüksek Mahkeme,
     bakanlıklar), Baro, dernek, sendika, gazete, TV kanalı, Ticaret Odası, Valilik / Belediye / Bakanlık masaları.
   Bağlantıyı sunucu kurar; ekran yalnız x.com / instagram.com profil adresini açar (parti_sosyal.js tıklayıcısı).
   Sunucu yoksa hiçbir şey görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_KURUM_SOSYAL) return;
  window.SO_KURUM_SOSYAL = true;

  var S = { yok: false, veri: null, t: 0, bekleyen: null, aktif: null };
  var PLT = {
    x: { ad: 'X', ornek: 'x.com/kurumadi ya da @kurumadi',
      ik: '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path fill="currentColor" d="M17.8 3h3.1l-6.8 7.7L22 21h-6.2l-4.9-6.3L5.3 21H2.2l7.2-8.3L2 3h6.4l4.4 5.8zm-1.1 16.2h1.7L7.4 4.7H5.6z"/></svg>' },
    instagram: { ad: 'Instagram', ornek: 'instagram.com/kurumadi ya da @kurumadi',
      ik: '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg>' }
  };
  var SIRA = ['cb', 'tbmm', 'ym', 'bakanlik', 'belediye', 'valilik', 'oda', 'baro', 'dernek', 'sendika', 'gazete', 'tv'];

  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function zaman(t) { try { return t ? (typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR')) : ''; } catch (e) { return ''; } }
  function guvenliUrl(u) { u = String(u || ''); return /^https:\/\/(x\.com\/[A-Za-z0-9_]{1,15}|www\.instagram\.com\/[A-Za-z0-9._]{1,30}\/)$/.test(u) ? u : ''; }
  function dugme(h, kucuk) {
    var u = guvenliUrl(h.url), P = PLT[h.platform]; if (!u || !P) return '';
    return '<a class="ps-dugme' + (kucuk ? ' k' : '') + '" href="' + esc(u) + '" target="_blank" rel="noopener noreferrer" data-ps-ac="' + esc(u) + '">' +
      P.ik + '<span><b>' + P.ad + '</b> @' + esc(h.hesap) + '</span></a>';
  }
  function css() {
    if (document.getElementById('kurumSosyalCss')) return;
    var st = document.createElement('style'); st.id = 'kurumSosyalCss';
    st.textContent = '.ps-dugme{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 14px;border-radius:12px;background:var(--panel2,rgba(255,255,255,.06));border:1px solid var(--line2,rgba(255,255,255,.12));color:var(--txt,#fff);text-decoration:none;font-size:15px;max-width:100%;box-sizing:border-box}' +
      '.ps-dugme span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:0}.ps-dugme b{font-weight:800}.ps-dugme svg{flex:none}.ps-dugme.k{min-height:40px;font-size:14px}' +
      '.ks-kurum{padding:10px 0;border-top:1px solid var(--line2,rgba(255,255,255,.08))}.ks-kurum:first-of-type{border-top:0;padding-top:2px}' +
      '.ks-kurum>b{display:block;font-size:15px;margin-bottom:8px;overflow-wrap:anywhere}.ks-dugmeler{display:flex;flex-wrap:wrap;gap:8px}' +
      '.ks-yonet{display:inline-flex;align-items:center;min-height:40px;padding:0 14px;border-radius:12px;border:1px dashed var(--line2,rgba(255,255,255,.25));background:transparent;color:var(--mut,#aab);font:inherit;font-size:14px;font-weight:700;cursor:pointer}';
    document.head.appendChild(st);
  }
  // Tıklayıcı (parti_sosyal.js yoksa diye): yalnız güvenli profil adresi dış tarayıcıda açılır.
  if (!window.SO_PARTI_SOSYAL) document.addEventListener('click', function (ev) {
    var a = ev.target && ev.target.closest && ev.target.closest('[data-ps-ac]'); if (!a) return;
    var u = guvenliUrl(a.getAttribute('data-ps-ac')); ev.preventDefault(); if (!u) return;
    try { var w = window.open(u, '_system'); if (!w) location.href = u; } catch (e) { location.href = u; }
  }, true);

  /* ---------- veri (3 dk önbellek; işlemden sonra tazelenir) ---------- */
  function getir(zorla) {
    if (S.yok) return Promise.resolve(null);
    if (!zorla && S.veri && Date.now() - S.t < 180000) return Promise.resolve(S.veri);
    if (S.bekleyen && !zorla) return S.bekleyen;
    S.bekleyen = rpc('kurum_sosyal_hepsi').then(function (v) { S.veri = v || { hesaplar: [], benim: [] }; S.t = Date.now(); S.bekleyen = null; return S.veri; },
      function (err) { S.bekleyen = null; if (/kurum_sosyal_hepsi|could not find|404/i.test(String(err && err.message))) S.yok = true; return null; });
    return S.bekleyen;
  }
  window.kurumSosyalTazele = function () { return getir(true); };

  /* ---------- kurum sayfasına kart ---------- */
  // spec: [[tur, ref|null(=o türden hepsi)], ...]
  function kartHtml(spec, v) {
    var hes = v.hesaplar || [], ben = v.benim || [], kurumlar = [], gor = {};
    spec.forEach(function (s) {
      var tur = s[0], ref = s[1] == null ? null : String(s[1]);
      var aday = hes.filter(function (h) { return h.tur === tur && (ref === null || h.ref === ref); }).map(function (h) { return { tur: h.tur, ref: h.ref, ad: h.ad }; })
        .concat(ben.filter(function (b) { return b.tur === tur && (ref === null || b.ref === ref); }));
      aday.forEach(function (k) { var a = k.tur + ':' + k.ref; if (!gor[a]) { gor[a] = 1; kurumlar.push(k); } });
    });
    if (!kurumlar.length) return '';
    kurumlar.sort(function (a, b) { return SIRA.indexOf(a.tur) - SIRA.indexOf(b.tur) || String(a.ad).localeCompare(String(b.ad), 'tr'); });
    var h = '';
    kurumlar.forEach(function (k) {
      var l = hes.filter(function (x) { return x.tur === k.tur && x.ref === k.ref; });
      var yet = ben.some(function (b) { return b.tur === k.tur && b.ref === k.ref; });
      if (!l.length && !yet) return;
      h += '<div class="ks-kurum"><b>' + esc(k.ad) + '</b><div class="ks-dugmeler">' + l.map(function (x) { return dugme(x, true); }).join('') +
        (yet ? '<button type="button" class="ks-yonet" data-ks-yonet="' + esc(k.tur) + '|' + esc(k.ref) + '">' + (l.length ? 'Hesapları yönet' : '+ X / Instagram hesabı ekle') + '</button>' : '') +
        '</div></div>';
    });
    return h ? '<h3 style="margin-bottom:8px">Resmî sosyal medya</h3>' + h : '';
  }
  function kap() { return S.aktif && S.aktif.modal ? S.aktif.modal : document.getElementById('icerik'); }
  function koy(spec) {
    var ic = kap(); if (!ic || !S.veri || !document.body.contains(ic)) return;
    var html = kartHtml(spec, S.veri), eski = document.getElementById('ksKart');
    if (!html) { if (eski) eski.remove(); return; }
    css();
    if (eski) { if (eski.getAttribute('data-h') === String(html.length)) return; eski.remove(); }
    var d = document.createElement('div'); d.className = 'kart'; d.id = 'ksKart'; d.setAttribute('data-h', String(html.length)); d.innerHTML = html;
    if (S.aktif && S.aktif.modal) {
      // il kartı (pencere): başlık ve hayır eserleri şeridinin altına
      var yer = ic.querySelector('#hySerit') || ic.querySelector('h3 + .alt') || ic.querySelector('h3');
      if (yer) yer.insertAdjacentElement('afterend', d); else ic.appendChild(d);
    } else {
      var ilk = ic.querySelector(':scope > .kart, :scope > section.kart, :scope > div > .kart');
      if (ilk && ilk.parentNode) ilk.parentNode.insertBefore(d, ilk.nextSibling); else ic.insertBefore(d, ic.firstChild);
    }
    d.querySelectorAll('[data-ks-yonet]').forEach(function (b) {
      b.onclick = function () { var p = b.getAttribute('data-ks-yonet').split('|'); window.kurumSosyalModal(p[0], p[1]); };
    });
  }
  function ekranNo() { try { return (typeof D !== 'undefined' && D) ? D._ekranNo : 0; } catch (e) { return 0; } }
  function goster(spec, modalda) {
    if (S.yok) return;
    var mk = modalda ? document.querySelector('#modal .modal') : null;
    if (modalda && !mk) return;
    S.aktif = { spec: spec, no: ekranNo(), modal: mk };
    getir().then(function (v) { if (!v || !S.aktif || S.aktif.spec !== spec) return; [0, 600, 1600].forEach(function (ms) { setTimeout(function () { if (S.aktif && S.aktif.spec === spec && ekranNo() === S.aktif.no) koy(spec); }, ms); }); });
  }
  // Sekme değişince sayfa yeniden çizilirse kartı geri koy (aynı ekrandayken).
  var bekle = 0;
  function izle() {
    try {
      new MutationObserver(function () {
        if (bekle || !S.aktif) return;
        bekle = setTimeout(function () {
          bekle = 0; if (!S.aktif) return;
          if (ekranNo() !== S.aktif.no || (S.aktif.modal && !document.body.contains(S.aktif.modal))) { S.aktif = null; return; }
          if (!document.getElementById('ksKart') && S.veri) koy(S.aktif.spec);
        }, 350);
      }).observe(document.body, { childList: true, subtree: true });
    } catch (e) {}
  }
  if (document.body) izle(); else document.addEventListener('DOMContentLoaded', izle);

  function benimRef(tur) { return ((S.veri && S.veri.benim) || []).filter(function (b) { return b.tur === tur; }).map(function (b) { return [tur, b.ref]; }); }
  function sar(ad, specFn, modalda) {
    var asil = window[ad];
    if (typeof asil !== 'function' || asil.__ks) return;
    var yeni = function () {
      var a = arguments, r = asil.apply(this, a);
      var calis = function () { try { var sp = specFn.apply(null, a); if (sp && sp.length) goster(sp, modalda); } catch (e) {} };
      if (r && typeof r.then === 'function') r.then(calis, function () {}); else calis();
      return r;
    };
    yeni.__ks = true;
    window[ad] = yeni;
  }
  function kur() {
    sar('ilDetay', function (id) { var i = String(Number(id)); return Number(id) ? [['belediye', i], ['valilik', i], ['oda', i]] : null; }, true);
    sar('devletEkrani', function () { return [['cb', '0'], ['tbmm', '0'], ['ym', '0'], ['bakanlik', null]]; });
    sar('baroEkrani', function () { return [['baro', null]]; });
    sar('stkDetay', function (id) { return [['dernek', String(Number(id))]]; });
    sar('sendikaEkrani', function (id) { return id != null ? [['sendika', String(Number(id))]] : null; });
    sar('gazeteEkrani', function (id, veri) { var g = Number(id) || Number(veri && veri.id); return g ? [['gazete', String(g)]] : null; });
    sar('tvKanalEkrani', function (id) { return [['tv', String(Number(id))]]; });
    sar('ticaretOdasiEkrani', function (il) { return Number(il) ? [['oda', String(Number(il))]] : benimRef('oda'); });
    sar('valilikEkrani', function () { return benimRef('valilik'); });
    sar('belediyeEkrani', function () { return benimRef('belediye'); });
    sar('bakanlikMasasiEkrani', function (kod) { return kod ? [['bakanlik', String(kod)]] : benimRef('bakanlik'); });
  }
  kur();
  setTimeout(kur, 0);
  setTimeout(kur, 3000);
  setTimeout(function () { try { if (typeof API !== 'undefined' && API && API.rpc && typeof D !== 'undefined' && D.durum && D.durum.profil) getir(); } catch (e) {} }, 6000);

  /* ---------- yetkili: hesap ekle / yönet ---------- */
  window.kurumSosyalModal = function (tur, ref) {
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>');
    rpc('kurum_sosyal_durum', { p_tur: tur, p_ref: String(ref) }).then(function (v) {
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      css();
      var akt = {}, bek = {}, ret = {};
      (v.hesaplar || []).forEach(function (h) { akt[h.platform] = h; });
      (v.bekleyen || []).forEach(function (h) { bek[h.platform] = h; });
      (v.son_ret || []).forEach(function (h) { ret[h.platform] = h; });
      var h = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800;overflow-wrap:anywhere">' + esc(v.ad) + ' · sosyal medya</h3>' +
        '<p class="alt">Kurumun X ve Instagram hesabını ekle. Oyun yönetimi hesabı inceleyip onaylayınca kurumun sayfasında herkes görür ve dokunarak açar. Hesap kuruma aittir; görev değişse de kalır.</p>' +
        '<ul class="kucuk" style="margin:6px 0 10px;padding-left:18px;line-height:1.5"><li>Yalnız kurumun kendi resmî hesabını ekle; kişisel hesap ya da başka bir sayfa kabul edilmez.</li>' +
        '<li>Hesapta bölücü, hakaret içeren ya da müstehcen paylaşım varsa reddedilir; onaydan sonra çıkarsa kaldırılır.</li>' +
        '<li>Profil bağlantısını ya da yalnız kullanıcı adını yazman yeterli.</li></ul>';
      ['x', 'instagram'].forEach(function (k) {
        var P = PLT[k];
        h += '<div class="kart" style="margin:8px 0"><div style="display:flex;align-items:center;gap:8px;margin-bottom:6px">' + P.ik + '<b style="font-size:17px">' + P.ad + '</b></div>';
        if (akt[k]) h += '<div style="margin:4px 0 8px">' + dugme(akt[k], true) + '</div>';
        if (bek[k]) {
          h += '<p class="kucuk">İncelemede: <b>@' + esc(bek[k].hesap) + '</b> · ' + esc(zaman(bek[k].zaman)) + '</p>' +
            '<button class="btn ikinci" data-ks-geri="' + Number(bek[k].id) + '">Başvuruyu geri çek</button>';
        } else if (v.yetkili_miyim) {
          if (ret[k]) h += '<p class="kucuk" style="color:#e5574f;overflow-wrap:anywhere">Son başvuru (@' + esc(ret[k].hesap) + ') reddedildi: ' + esc(ret[k].neden || '') + '</p>';
          h += '<label for="ksG_' + k + '" style="display:block;font-size:15px;font-weight:700;margin:6px 0">' + (akt[k] ? 'Hesabı değiştir' : 'Hesap ekle') + '</label>' +
            '<input id="ksG_' + k + '" type="text" inputmode="url" autocapitalize="off" autocomplete="off" spellcheck="false" maxlength="120" placeholder="' + esc(P.ornek) + '" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px">' +
            '<button class="btn altin" data-ks-gonder="' + k + '">Onaya gönder</button>' +
            (akt[k] ? '<button class="btn ikinci" data-ks-kaldir="' + k + '">Bu hesabı kurum sayfasından kaldır</button>' : '');
        }
        h += '</div>';
      });
      if (!v.yetkili_miyim) h += '<p class="kucuk">Hesapları yalnız kurumun yetkilisi (' + esc(v.yetkili_ad || '') + ') ekleyebilir.</p>';
      h += '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
      kutu.innerHTML = h;
      var tazele = function () { getir(true).then(function () { if (S.aktif) koy(S.aktif.spec); }); };
      kutu.querySelectorAll('[data-ks-gonder]').forEach(function (b) {
        b.onclick = function () {
          var k = b.getAttribute('data-ks-gonder'), g = (kutu.querySelector('#ksG_' + k).value || '').trim();
          if (!g) { tst('Hesap bağlantısını ya da kullanıcı adını yaz.', true); return; }
          b.disabled = true;
          rpc('kurum_sosyal_gonder', { p_tur: tur, p_ref: String(ref), p_platform: k, p_hesap: g }).then(function (r) {
            tst(PLT[k].ad + ' hesabı (@' + (r && r.hesap || '') + ') oyun yönetiminin onayına gönderildi.'); window.kurumSosyalModal(tur, ref);
          }, function (err) { b.disabled = false; tst(hataYaz(err), true); });
        };
      });
      kutu.querySelectorAll('[data-ks-geri]').forEach(function (b) {
        b.onclick = function () { b.disabled = true;
          rpc('kurum_sosyal_geri_cek', { p_id: Number(b.getAttribute('data-ks-geri')) }).then(function () { tst('Başvuru geri çekildi.'); window.kurumSosyalModal(tur, ref); },
            function (err) { b.disabled = false; tst(hataYaz(err), true); }); };
      });
      kutu.querySelectorAll('[data-ks-kaldir]').forEach(function (b) {
        b.onclick = function () {
          var k = b.getAttribute('data-ks-kaldir');
          if (!confirm(PLT[k].ad + ' hesabı kurum sayfasından kaldırılsın mı?')) return;
          b.disabled = true;
          rpc('kurum_sosyal_kaldir', { p_tur: tur, p_ref: String(ref), p_platform: k }).then(function () { tst('Hesap kaldırıldı.'); tazele(); window.kurumSosyalModal(tur, ref); },
            function (err) { b.disabled = false; tst(hataYaz(err), true); });
        };
      });
    }, function (err) { modalKapat(); tst(hataYaz(err), true); });
  };
})();
