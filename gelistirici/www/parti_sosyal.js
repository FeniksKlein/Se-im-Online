/* =====================================================================
   21.12.2026 · PARTİ SOSYAL MEDYA HESAPLARI (X, Instagram) — moderatör onaylı
   Arka uç: sql/zz_20261221_parti_sosyal.sql
   - Parti sayfası (herkes): onaylı hesaplar üst kartta "X @ad" / "Instagram @ad" düğmesi.
     Bağlantıyı sunucu kurar (yalnız x.com / instagram.com); dokununca telefonun tarayıcısında/uygulamasında açılır.
   - Genel başkan: "Parti kimliğini yönet" › "Sosyal medya hesapları" (window.partiSosyalModal).
   - Moderatör: Moderasyon Merkezi › Parti sosyal medya (window.modPartiSosyalEkrani).
   Sunucu yoksa hiçbir şey görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_PARTI_SOSYAL) return;
  window.SO_PARTI_SOSYAL = true;

  var S = { yok: false, onbellek: {} };
  var PLT = {
    x: { ad: 'X', ornek: 'x.com/partiadi ya da @partiadi',
      ik: '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true"><path fill="currentColor" d="M17.8 3h3.1l-6.8 7.7L22 21h-6.2l-4.9-6.3L5.3 21H2.2l7.2-8.3L2 3h6.4l4.4 5.8zm-1.1 16.2h1.7L7.4 4.7H5.6z"/></svg>' },
    instagram: { ad: 'Instagram', ornek: 'instagram.com/partiadi ya da @partiadi',
      ik: '<svg viewBox="0 0 24 24" width="18" height="18" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="18" height="18" rx="5"/><circle cx="12" cy="12" r="4"/><circle cx="17.5" cy="6.5" r="1" fill="currentColor" stroke="none"/></svg>' }
  };

  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function zaman(t) { try { return t ? (typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR')) : ''; } catch (e) { return ''; } }
  // Yalnız sunucunun kurduğu iki adres biçimine izin ver (başka bir bağlantı asla açılmaz).
  function guvenliUrl(u) { u = String(u || ''); return /^https:\/\/(x\.com\/[A-Za-z0-9_]{1,15}|www\.instagram\.com\/[A-Za-z0-9._]{1,30}\/)$/.test(u) ? u : ''; }
  function dugme(h, kucuk) {
    var u = guvenliUrl(h.url), P = PLT[h.platform]; if (!u || !P) return '';
    return '<a class="ps-dugme' + (kucuk ? ' k' : '') + '" href="' + esc(u) + '" target="_blank" rel="noopener noreferrer" data-ps-ac="' + esc(u) + '">' +
      P.ik + '<span><b>' + P.ad + '</b> @' + esc(h.hesap) + '</span></a>';
  }
  function css() {
    if (document.getElementById('partiSosyalCss')) return;
    var st = document.createElement('style'); st.id = 'partiSosyalCss';
    st.textContent = '.ps-satir{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;margin:12px 0 2px}' +
      '.ps-dugme{display:inline-flex;align-items:center;gap:8px;min-height:44px;padding:0 14px;border-radius:12px;background:var(--panel2,rgba(255,255,255,.06));border:1px solid var(--line2,rgba(255,255,255,.12));color:var(--txt,#fff);text-decoration:none;font-size:15px;max-width:100%;box-sizing:border-box}' +
      '.ps-dugme span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;min-width:0}.ps-dugme b{font-weight:800}.ps-dugme svg{flex:none}' +
      '.ps-dugme.k{min-height:40px;font-size:14px}' +
      '.ps-sekme{display:flex;gap:4px;background:var(--panel);border:1px solid var(--line2,rgba(255,255,255,.1));border-radius:14px;padding:4px;margin:0 0 12px;overflow-x:auto}' +
      '.ps-sekme button{flex:1 0 auto;min-height:40px;padding:6px 12px;border-radius:10px;border:0;background:transparent;color:var(--mut);font:inherit;font-size:14px;font-weight:700;cursor:pointer;white-space:nowrap}' +
      '.ps-sekme button.on{background:var(--panel3,rgba(255,255,255,.1));color:var(--txt,#fff)}';
    document.head.appendChild(st);
  }
  // Uygulama içinde dış bağlantı: telefonun tarayıcısında / X ya da Instagram uygulamasında açılır.
  document.addEventListener('click', function (ev) {
    var a = ev.target && ev.target.closest && ev.target.closest('[data-ps-ac]'); if (!a) return;
    var u = guvenliUrl(a.getAttribute('data-ps-ac')); ev.preventDefault(); if (!u) return;
    try { var w = window.open(u, '_system'); if (!w) location.href = u; } catch (e) { location.href = u; }
  }, true);

  /* ---------- parti sayfası: üst karta hesap düğmeleri ---------- */
  function getir(pid, zorla) {
    var o = S.onbellek[pid];
    if (!zorla && o && Date.now() - o.t < 120000) return Promise.resolve(o.v);
    return rpc('parti_sosyal', { p_parti: Number(pid) }).then(function (v) { S.onbellek[pid] = { t: Date.now(), v: v }; return v; },
      function (err) { if (/parti_sosyal|could not find|404/i.test(String(err && err.message))) S.yok = true; return null; });
  }
  function koy(pid, b) {
    getir(pid).then(function (v) {
      if (!v || !document.body.contains(b)) return;
      var eski = document.getElementById('psSatir'); if (eski) eski.remove();
      var l = (v.hesaplar || []).map(function (h) { return dugme(h); }).filter(Boolean);
      if (!l.length) return;
      css();
      var d = document.createElement('div'); d.id = 'psSatir'; d.className = 'ps-satir'; d.innerHTML = l.join('');
      var kart = b.closest('.kart'); if (!kart) return;
      kart.appendChild(d);
    });
  }
  var bekle = 0;
  function bak() {
    bekle = 0; if (S.yok) return;
    var b = document.querySelector('#icerik [onclick^="aliciBagisModal(\'parti\',"]'); if (!b || b.getAttribute('data-ps')) return;
    var m = /aliciBagisModal\('parti',(\d+)/.exec(b.getAttribute('onclick') || ''); if (!m) return;
    b.setAttribute('data-ps', '1'); koy(Number(m[1]), b);
  }
  function izle() { try { new MutationObserver(function () { if (!bekle) bekle = setTimeout(bak, 300); }).observe(document.body, { childList: true, subtree: true }); } catch (e) {} }
  if (document.body) izle(); else document.addEventListener('DOMContentLoaded', izle);

  /* ---------- genel başkan ---------- */
  window.partiSosyalModal = function (pid) {
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>');
    getir(pid, true).then(function (v) {
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      if (!v) { modalKapat(); tst('Sosyal medya hesapları şu anda açılamadı.', true); return; }
      css();
      var akt = {}, bek = {}, ret = {};
      (v.hesaplar || []).forEach(function (h) { akt[h.platform] = h; });
      (v.bekleyen || []).forEach(function (h) { bek[h.platform] = h; });
      (v.son_ret || []).forEach(function (h) { ret[h.platform] = h; });
      var h = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Partinin sosyal medya hesapları</h3>' +
        '<p class="alt">Partinin X ve Instagram hesabını ekle. Oyun yönetimi hesabı inceleyip onaylayınca parti sayfasında herkes görür ve dokunarak açar.</p>' +
        '<ul class="kucuk" style="margin:6px 0 10px;padding-left:18px;line-height:1.5"><li>Yalnız partinin kendi resmî hesabını ekle; kişisel hesap ya da başka bir sayfa kabul edilmez.</li>' +
        '<li>Hesapta bölücü, hakaret içeren ya da müstehcen paylaşım varsa reddedilir; onaydan sonra çıkarsa kaldırılır.</li>' +
        '<li>Profil bağlantısını ya da yalnız kullanıcı adını yazman yeterli.</li></ul>';
      ['x', 'instagram'].forEach(function (k) {
        var P = PLT[k];
        h += '<div class="kart" style="margin:8px 0"><div style="display:flex;align-items:center;gap:8px;margin-bottom:6px">' + P.ik + '<b style="font-size:17px">' + P.ad + '</b></div>';
        if (akt[k]) h += '<div style="margin:4px 0 8px">' + dugme(akt[k], true) + '</div>';
        if (bek[k]) {
          h += '<p class="kucuk">İncelemede: <b>@' + esc(bek[k].hesap) + '</b> · ' + esc(zaman(bek[k].zaman)) + '</p>' +
            '<button class="btn ikinci" data-ps-geri="' + Number(bek[k].id) + '">Başvuruyu geri çek</button>';
        } else if (v.gb_miyim) {
          if (ret[k]) h += '<p class="kucuk" style="color:#e5574f;overflow-wrap:anywhere">Son başvuru (@' + esc(ret[k].hesap) + ') reddedildi: ' + esc(ret[k].neden || '') + '</p>';
          h += '<label for="psG_' + k + '" style="display:block;font-size:15px;font-weight:700;margin:6px 0">' + (akt[k] ? 'Hesabı değiştir' : 'Hesap ekle') + '</label>' +
            '<input id="psG_' + k + '" type="text" inputmode="url" autocapitalize="off" autocomplete="off" spellcheck="false" maxlength="120" placeholder="' + esc(P.ornek) + '" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px">' +
            '<button class="btn altin" data-ps-gonder="' + k + '">Onaya gönder</button>' +
            (akt[k] ? '<button class="btn ikinci" data-ps-kaldir="' + k + '">Bu hesabı parti sayfasından kaldır</button>' : '');
        }
        h += '</div>';
      });
      if (!v.gb_miyim) h += '<p class="kucuk">Hesapları yalnız görevdeki genel başkan ekleyebilir.</p>';
      h += '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
      kutu.innerHTML = h;
      kutu.querySelectorAll('[data-ps-gonder]').forEach(function (b) {
        b.onclick = function () {
          var k = b.getAttribute('data-ps-gonder'), g = (kutu.querySelector('#psG_' + k).value || '').trim();
          if (!g) { tst('Hesap bağlantısını ya da kullanıcı adını yaz.', true); return; }
          b.disabled = true;
          rpc('parti_sosyal_gonder', { p_platform: k, p_hesap: g }).then(function (r) {
            tst(PLT[k].ad + ' hesabı (@' + (r && r.hesap || '') + ') oyun yönetiminin onayına gönderildi.'); window.partiSosyalModal(pid);
          }, function (err) { b.disabled = false; tst(hataYaz(err), true); });
        };
      });
      kutu.querySelectorAll('[data-ps-geri]').forEach(function (b) {
        b.onclick = function () { b.disabled = true;
          rpc('parti_sosyal_geri_cek', { p_id: Number(b.getAttribute('data-ps-geri')) }).then(function () { tst('Başvuru geri çekildi.'); window.partiSosyalModal(pid); },
            function (err) { b.disabled = false; tst(hataYaz(err), true); }); };
      });
      kutu.querySelectorAll('[data-ps-kaldir]').forEach(function (b) {
        b.onclick = function () {
          var k = b.getAttribute('data-ps-kaldir');
          if (!confirm(PLT[k].ad + ' hesabı parti sayfasından kaldırılsın mı?')) return;
          b.disabled = true;
          rpc('parti_sosyal_kaldir', { p_platform: k }).then(function () { tst('Hesap kaldırıldı.'); delete S.onbellek[pid]; window.partiSosyalModal(pid); },
            function (err) { b.disabled = false; tst(hataYaz(err), true); });
        };
      });
    });
  };

  /* ---------- moderatör ---------- */
  var MD = { sekme: 'bekleyen' };
  var RET = ['Hesap bu parti/kuruma ait görünmüyor (profilde adı yok).', 'Kişisel hesap; resmî hesap olmalı.', 'Hesap bulunamadı ya da kapalı.',
    'Hesapta bölücü / yasa dışı içerik var.', 'Hesapta hakaret ya da müstehcen içerik var.', 'Gerçek bir siyasi parti ya da kurumun hesabı ya da taklidi.'];
  var DURUM = { bekliyor: 'Bekliyor', kabul: 'Onaylandı', ret: 'Reddedildi', kaldirildi: 'Kaldırıldı', degisti: 'Yerine başkası geçti' };
  // 21.12.2026 (2): moderatör kuyruğu parti + kurum hesaplarını birlikte gösterir (mod_sosyal_*; sql/zz_20261221_kurum_sosyal.sql).
  window.modPartiSosyalSayi = function () { return rpc('mod_sosyal_sayi').catch(function () { return rpc('mod_parti_sosyal_sayi'); }).catch(function () { return 0; }); };

  function gerekceSor(baslik, aciklama, cb) {
    var m = modal('<h3>' + esc(baslik) + '</h3><p class="alt">' + esc(aciklama) + '</p>' +
      '<div style="display:flex;flex-direction:column;gap:6px;margin:8px 0">' + RET.map(function (r, i) {
        return '<button type="button" class="btn ikinci" style="margin:0;text-align:left;white-space:normal" data-hazir="' + i + '">' + esc(r) + '</button>'; }).join('') + '</div>' +
      '<label for="psNeden" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Gerekçe (hesabı ekleyen yetkiliye iletilir)</label>' +
      '<textarea id="psNeden" maxlength="300" rows="3" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
      '<button class="btn altin" id="psTamam">Gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var ta = m.querySelector('#psNeden');
    m.querySelectorAll('[data-hazir]').forEach(function (b) { b.onclick = function () { ta.value = RET[Number(b.getAttribute('data-hazir'))]; }; });
    m.querySelector('#psTamam').onclick = function () {
      var v = (ta.value || '').trim(); if (v.length < 5) { tst('Gerekçe yaz ya da hazır gerekçelerden birini seç.', true); return; }
      this.disabled = true; cb(v, this);
    };
  }

  function satir(x) {
    var sek = MD.sekme;
    var h = '<div class="kart" style="margin:0 0 10px"><div style="display:flex;gap:12px;align-items:center">' +
      (x.kaynak === 'parti' && typeof amblemKutu === 'function' ? amblemKutu({ renk: x.renk, amblem: x.amblem }, 44) : '') +
      '<div style="flex:1;min-width:0"><b style="font-size:16px;overflow-wrap:anywhere">' + esc(x.baslik || ((x.parti || '') + ' (' + (x.kisa || '') + ')')) + '</b>' +
      (x.tur_ad ? '<div class="kucuk">' + esc(x.tur_ad) + '</div>' : '') +
      '<div class="kucuk">gönderen ' + esc(x.gonderen || '—') + ' · ' + esc(zaman(sek === 'bekleyen' ? x.zaman : (x.karar_at || x.zaman))) +
      (sek !== 'bekleyen' ? ' · ' + esc(DURUM[x.durum] || x.durum) + (x.karar_veren ? ' · ' + esc(x.karar_veren) : '') : '') + '</div></div></div>' +
      '<div style="margin:10px 0 4px">' + dugme(x, true) + '</div>' +
      (x.mevcut && sek === 'bekleyen' ? '<p class="kucuk">Şu an sayfada: @' + esc(x.mevcut) + ' (onaylanırsa yerine bu geçer)</p>' : '') +
      (x.neden && sek !== 'bekleyen' ? '<p class="kucuk" style="overflow-wrap:anywhere">' + esc(x.neden) + '</p>' : '');
    if (sek === 'bekleyen') {
      h += '<p class="kucuk">Önce hesabı aç: ' + (x.kaynak === 'kurum' ? 'kurumun' : 'partinin') + ' resmî hesabı mı, profilde adı geçiyor mu, uygunsuz paylaşım var mı?</p>' +
        '<div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:6px"><button class="btn altin" style="flex:1;min-width:130px;margin:0" data-k="' + esc(x.kaynak || 'parti') + '" data-kabul="' + Number(x.id) + '">Onayla</button>' +
        '<button class="btn ikinci" style="flex:1;min-width:130px;margin:0" data-k="' + esc(x.kaynak || 'parti') + '" data-ret="' + Number(x.id) + '">Reddet</button></div>';
    } else if (sek === 'aktif') {
      h += '<button class="btn ikinci" style="margin-top:8px" data-k="' + esc(x.kaynak || 'parti') + '" data-kaldir="' + Number(x.id) + '" data-ad="' + esc(x.baslik || x.kisa) + '">Sayfadan kaldır</button>';
    }
    return h + '</div>';
  }

  function modPartiSosyalEkrani() {
    css();
    if (typeof yukleniyor === 'function') yukleniyor('Sosyal medya hesapları');
    rpc('mod_sosyal_liste', { p_tur: MD.sekme }).then(function (d) {
      var l = d.liste || [];
      var sk = [['bekleyen', 'Bekleyen' + (d.bekleyen_sayi ? ' (' + d.bekleyen_sayi + ')' : '')], ['aktif', 'Yayında'], ['gecmis', 'Geçmiş']];
      var govde = '<div class="ps-sekme" id="psSek">' + sk.map(function (s) { return '<button class="' + (MD.sekme === s[0] ? 'on' : '') + '" data-s="' + s[0] + '">' + s[1] + '</button>'; }).join('') + '</div>' +
        (MD.sekme === 'bekleyen' ? '<p class="alt" style="margin:0 2px 10px">Partilerin ve kurumların (bakanlık, valilik, belediye, dernek, baro, gazete, TV…) eklediği X ve Instagram hesapları. Onaylanan hesap ilgili sayfada herkese görünür. Hesabı açıp gerçekten o parti ya da kuruma ait olduğunu ve uygunsuz içerik olmadığını kontrol et; ret gerekçesi hesabı ekleyen yetkiliye gider.</p>' : '') +
        (l.length ? l.map(satir).join('') : '<div class="kart">' + (MD.sekme === 'bekleyen' ? 'Onay bekleyen hesap yok.' : 'Kayıt yok.') + '</div>');
      if (typeof iskelet === 'function') iskelet('Sosyal medya hesapları', govde, { geri: true });
      var kok = document.getElementById('icerik') || document;
      kok.querySelectorAll('#psSek [data-s]').forEach(function (b) { b.onclick = function () { MD.sekme = b.getAttribute('data-s'); modPartiSosyalEkrani(); }; });
      kok.querySelectorAll('[data-kabul]').forEach(function (b) {
        b.onclick = function () { b.disabled = true;
          rpc('mod_sosyal_karar', { p_kaynak: b.getAttribute('data-k') || 'parti', p_id: Number(b.getAttribute('data-kabul')), p_kabul: true, p_neden: null })
            .then(function () { tst('Hesap onaylandı; sayfada görünüyor.'); S.onbellek = {}; if (window.kurumSosyalTazele) window.kurumSosyalTazele(); modPartiSosyalEkrani(); },
                  function (err) { b.disabled = false; tst(hataYaz(err), true); modPartiSosyalEkrani(); }); };
      });
      kok.querySelectorAll('[data-ret]').forEach(function (b) {
        b.onclick = function () {
          gerekceSor('Hesabı reddet', 'Hesabı ekleyen yetkili gerekçeyi görür ve yeniden başvurabilir.', function (v, dug) {
            rpc('mod_sosyal_karar', { p_kaynak: b.getAttribute('data-k') || 'parti', p_id: Number(b.getAttribute('data-ret')), p_kabul: false, p_neden: v })
              .then(function () { modalKapat(); tst('Hesap reddedildi.'); modPartiSosyalEkrani(); }, function (err) { dug.disabled = false; tst(hataYaz(err), true); });
          });
        };
      });
      kok.querySelectorAll('[data-kaldir]').forEach(function (b) {
        b.onclick = function () {
          gerekceSor(b.getAttribute('data-ad') + ' hesabını kaldır', 'Hesap sayfadan kalkar; yetkiliye gerekçe gider.', function (v, dug) {
            rpc('mod_sosyal_kaldir', { p_kaynak: b.getAttribute('data-k') || 'parti', p_id: Number(b.getAttribute('data-kaldir')), p_neden: v })
              .then(function () { modalKapat(); tst('Hesap kaldırıldı.'); S.onbellek = {}; if (window.kurumSosyalTazele) window.kurumSosyalTazele(); modPartiSosyalEkrani(); }, function (err) { dug.disabled = false; tst(hataYaz(err), true); });
          });
        };
      });
    }, function (err) {
      if (typeof iskelet === 'function') iskelet('Sosyal medya hesapları', '<div class="kart">' + esc(hataYaz(err)) + '</div>', { geri: true });
    });
  }
  window.modPartiSosyalEkrani = modPartiSosyalEkrani;
})();
