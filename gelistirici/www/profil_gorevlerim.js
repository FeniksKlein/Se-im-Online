/* =====================================================================
   26.12.2026 · PROFİLİM › GÖREVLERİM VE ÜYELİKLERİM (Destek #3704)
   Arka uç: sql/zz_20261226_profil_gorevlerim.sql (profil_gorevlerim; yalnız okur, oyuncu yalnız kendini görür).
   Üç kart: Görevlerim · Üyeliklerim · Neye başvurabilirim? Her satır ilgili sayfayı açar.
   ("Görevler" ödül ekranı ayrıdır: gorevEkrani.)
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_PROFIL_GOREV) return;
  window.SO_PROFIL_GOREV = true;
  var SON = null;
  function g(ad) { try { return typeof window[ad] === 'function' ? window[ad] : (0, eval)('typeof ' + ad + '==="function"?' + ad + ':null'); } catch (e) { return null; } }
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function gunYaz(z) { if (!z) return ''; try { return new Date(z).toLocaleDateString('tr-TR', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'Europe/Istanbul' }); } catch (e) { return ''; } }
  function ekran(ad) { var a = [].slice.call(arguments, 1); return function () { var f = g(ad); if (!f) return false; ekranAc(function () { return f.apply(null, a); }); }; }
  function cagir(ad) { var a = [].slice.call(arguments, 1); return function () { var f = g(ad); if (!f) return false; f.apply(null, a); }; }
  function sekme(k) { return function () { var f = g('sekmeAc'); if (!f) return false; f(k); }; }
  function hedef(git, ref) {
    var id = Number(ref);
    switch (git) {
      case 'meclis': return sekme('meclis');
      case 'makam': return sekme('yonetim');
      case 'adliye': return sekme('adliye');
      case 'partiler': return sekme('parti');
      case 'dernekler': return sekme('dernek');
      case 'bel': return cagir('soMakamGit', 'bel');
      case 'bakan': return cagir('bakanlikMasamAc');
      case 'gorevmasa': return cagir('gorevMasasiAc');
      case 'valilik': return ekran('valilikEkrani');
      case 'gb': return g('gbmAc') ? cagir('gbmAc') : ekran('partiDetay', id);
      case 'parti': return ekran('partiDetay', id);
      case 'dernek': return ekran('stkDetay', id);
      case 'oda': return ref == null ? ekran('ticaretOdasiEkrani') : ekran('ticaretOdasiEkrani', id);
      case 'isen': return ekran('isciSendikaDetay', id);
      case 'baro': return cagir('baroAc');
      case 'buro': return cagir('hukukBuroAc');
      case 'istihdam': return ekran('istihdamEkrani');
      case 'sandik': return cagir('sandikAc');
      case 'sirketkur': return cagir('sirketTumTurKur');
      case 'gazete': return cagir('soYayinGit', 'basin');
      case 'dernekkur': return cagir('stkKurModal');
      case 'ajans': return ekran('ajansMerkezEkrani');
      case 'partikur': return ekran('partiKurEkrani');
      case 'banka': return cagir('msBankaKur');
    }
    return null;
  }
  function stil() {
    if (document.getElementById('pgStil')) return;
    var s = document.createElement('style'); s.id = 'pgStil';
    s.textContent = '.pg-satir{display:flex;align-items:center;gap:10px;width:100%;min-height:56px;padding:10px 0;border:0;border-top:1px solid var(--cizgi,rgba(128,128,128,.25));background:none;color:inherit;font:inherit;text-align:left;cursor:pointer}'
      + '.pg-grup+.pg-satir{border-top:0}.pg-orta{flex:1 1 auto;min-width:0;overflow-wrap:anywhere}.pg-orta b{display:block;font-size:16px;line-height:1.35}'
      + '.pg-orta span{display:block;font-size:14px;line-height:1.45;opacity:.82;margin-top:2px}.pg-ok{flex:0 0 auto;font-size:20px;opacity:.6}'
      + '.pg-grup{margin:14px 0 2px;font-size:14px;font-weight:700;opacity:.8}.pg-not{font-size:14px;line-height:1.5}';
    document.head.appendChild(s);
  }
  function satir(liste, i, baslik, alt) {
    return '<button type="button" class="pg-satir" data-pg="' + liste + '|' + i + '"><span class="pg-orta" style="margin:0;opacity:1"><b>' + esc(baslik) + '</b>'
      + alt.filter(Boolean).map(function (a) { return '<span>' + esc(a) + '</span>'; }).join('') + '</span><span class="pg-ok" aria-hidden="true">›</span></button>';
  }
  function gruplu(liste, ad, ciz) {
    var son = null;
    return liste.map(function (x, i) { var b = x.grup !== son ? '<div class="pg-grup">' + esc(x.grup) + '</div>' : ''; son = x.grup; return b + ciz(x, i, ad); }).join('');
  }
  function govde(v) {
    var go = v.gorevler || [], uy = v.uyelikler || [], ba = v.basvuru || [];
    var DUR = [['suruyor', 'Başladıkların'], ['acik', 'Şimdi yapabileceklerin'], ['bekle', 'Şartı eksik olanlar']];
    return '<div id="pgKok"><div class="kart"><h2>Görevlerim</h2>'
      + (go.length ? gruplu(go, 'gorevler', function (x, i, ad) { return satir(ad, i, x.ad, [x.yer, x.bas ? gunYaz(x.bas) + ' tarihinden beri' : '']); }) : '<p class="pg-not">Şu an bir görevin yok. Aşağıda neye başvurabileceğini görebilirsin.</p>')
      + '</div><div class="kart"><h2>Üyeliklerim</h2>'
      + (uy.length ? gruplu(uy, 'uyelikler', function (x, i, ad) { return satir(ad, i, x.ad, [x.bas ? gunYaz(x.bas) + ' tarihinde katıldın' : '']); }) : '<p class="pg-not">Henüz bir partiye, derneğe ya da sendikaya üye değilsin.</p>')
      + '</div><div class="kart"><h2>Neye başvurabilirim?</h2><p class="pg-not">Kıdemin: ' + esc(v.kidem) + ' · ' + esc(v.statu) + '</p>'
      + DUR.map(function (d) {
          var ic = ba.map(function (x, i) { return x.durum === d[0] ? satir('basvuru', i, x.ad, [x.not]) : ''; }).join('');
          return ic ? '<div class="pg-grup">' + d[1] + '</div>' + ic : '';
        }).join('') + '</div></div>';
  }
  window.profilGorevEkrani = async function profilGorevEkrani() {
    var BAS = 'Görevlerim';
    stil(); yukleniyor(BAS);
    try { SON = await API.rpc('profil_gorevlerim'); }
    catch (err) { iskelet(BAS, '<div class="bos">' + esc(typeof hataCevir === 'function' ? hataCevir(err.message) : err.message) + '</div>'); return; }
    iskelet(BAS, govde(SON));
    var kok = document.getElementById('pgKok');
    if (kok) kok.onclick = function (ev) {
      var b = ev.target.closest && ev.target.closest('[data-pg]'); if (!b) return;
      var p = b.getAttribute('data-pg').split('|'), x = (SON[p[0]] || [])[+p[1]], f = x && hedef(x.git, x.ref);
      if ((!f || f() === false) && typeof toast === 'function') toast('Bu bölüm şu an açılamadı. Sayfayı yenileyip yeniden dene.', true);
    };
  };
  window.profilGorevAc = function () { ekranAc(window.profilGorevEkrani); };
})();
