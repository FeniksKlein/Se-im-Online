/* 09.12.2026 · Mağaza teşvik katmanı
   1) Parti sayfası (kendi partin): "Partine destek ol" kartı + partiler arası destek ligi (parti_destek_ligi).
   2) "Bizi nereden duydun?" — hesap başına bir kez, Gündem'de, başka pencere açık değilken (kayit_kaynak_bildir).
   EN SONDA yüklenir: partiDetay'ı sarar. Sunucu eskiyse (fonksiyon yoksa) sessizce hiçbir şey yapmaz. */
(function () {
  'use strict';
  if (window.MGT_YUKLENDI) return;
  window.MGT_YUKLENDI = true;
  var T = window.MGT = { soruldu: false, yok: false };
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(ad, args) { return API.rpc(ad, args || {}); }
  function ic() { return document.getElementById('icerik'); }
  function partim() { try { return (D.durum.profil.parti && D.durum.profil.parti.id) || null; } catch (e) { return null; } }
  function eksikMi(err) { return /function|does not exist|bulunamad|schema cache/i.test(String(err && err.message)); }

  /* ---------- 1) Parti sayfası ---------- */
  function ligHtml(g) {
    var l = g.liste || [], b = g.benim, p = g.partim || {};
    var durum = b ? esc(p.kisa || p.ad) + ' bu ay ' + b.destekci + ' destekçiyle ' + b.sira + '. sırada.'
      : 'Bu ay ' + esc(p.kisa || p.ad || 'partin') + ' için henüz destek veren olmadı. İlk sen ol.';
    var h = '<div class="kart" id="mgtParti"><h2 style="margin:0 0 4px">Partine destek ol</h2>' +
      '<div class="kucuk" style="margin-bottom:8px">' + durum + ' Destek; parti kasasına bağış ve genel merkez kampanyasıyla verilir, oy ve makam satın alınmaz.</div>';
    if (l.length) {
      h += '<div class="kucuk" style="font-weight:800;margin:6px 0 4px">Destek ligi · bu ay</div>' + l.map(function (x) {
        return '<div style="display:flex;align-items:center;gap:8px;padding:6px 0;border-bottom:1px solid var(--line2,#2a3045);' + (x.benim ? 'font-weight:800;color:var(--gold2,#F2C94C)' : '') + '">' +
          '<span style="width:22px;text-align:right">' + x.sira + '.</span><span style="flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">' + esc(x.ad) + '</span>' +
          '<span class="kucuk">' + x.destekci + ' destekçi</span></div>';
      }).join('');
    }
    h += '<button type="button" class="btn altin" id="mgtMagaza" style="min-height:44px;margin-top:10px">Mağaza › Parti ürünleri</button></div>';
    return h;
  }
  function partiSar() {
    if (typeof partiDetay !== 'function' || partiDetay._mgt) return;
    var eski = partiDetay;
    var yeni = async function (id) {
      var r = await eski.apply(this, arguments);
      try {
        if (T.yok || !id || +id !== +partim()) return r;
        if (window.MGZ && MGZ.durum && MGZ.durum.satis_acik === false) return r;
        var g = await rpc('parti_destek_ligi');
        var k = ic(); if (!k || !g || !g.partim || +g.partim.id !== +id || k.querySelector('#mgtParti')) return r;
        var kap = document.createElement('div'); kap.innerHTML = ligHtml(g);
        k.appendChild(kap.firstChild);
        var b = k.querySelector('#mgtMagaza');
        if (b) b.onclick = function () { if (typeof ekranAc === 'function' && typeof window.magazaEkrani === 'function') ekranAc(window.magazaEkrani); };
      } catch (err) { if (eksikMi(err)) T.yok = true; }
      return r;
    };
    yeni._mgt = true;
    window.partiDetay = partiDetay = yeni;
  }

  /* ---------- 2) Bizi nereden duydun? ---------- */
  var KAYNAK = [['arkadas', 'Arkadaşım söyledi'], ['magaza', 'App Store / Google Play\'de gördüm'], ['tiktok', 'TikTok'], ['instagram', 'Instagram'],
    ['youtube', 'YouTube'], ['x', 'X (Twitter)'], ['discord', 'Discord'], ['reklam', 'Bir reklamda gördüm'], ['eski_oyun', 'Seçim Simülasyonu oyunundan'], ['diger', 'Başka bir yerden']];
  function kaynakSor() {
    if (T.soruldu || T.yok) return;
    try { if (window.REHBER && REHBER.yolAdimi && REHBER.yolAdimi()) return; } catch (_) {}   // ilk üç adım bölünmesin
    var d = window.MGZ && MGZ.durum;
    if (!d || d.kaynak_sor !== true) return;
    if (document.getElementById('modal') || document.querySelector('.tur-arka,.ogretici,.rehber-kart')) return; // başka pencere ya da öğretici açıkken bölme
    if (typeof modal !== 'function') return;
    T.soruldu = true;
    var m = modal('<h3 style="font-size:19px;font-weight:800">Bizi nereden duydun?</h3><p class="alt" style="margin-top:6px">Tek dokunuş yeter; oyunu doğru yerde duyurmamıza yardım eder.</p>' +
      '<div style="display:grid;gap:8px;margin-top:10px">' + KAYNAK.map(function (x) { return '<button type="button" class="btn ikinci" data-mgtk="' + x[0] + '" style="min-height:44px;text-align:left">' + esc(x[1]) + '</button>'; }).join('') +
      '<button type="button" class="btn ikinci" data-mgtk="gec" style="min-height:44px;opacity:.75">Şimdi değil</button></div>');
    m.querySelectorAll('[data-mgtk]').forEach(function (b) {
      b.onclick = function () {
        var v = b.getAttribute('data-mgtk');
        if (typeof modalKapat === 'function') modalKapat();
        try { d.kaynak_sor = false; } catch (e) {}
        rpc('kayit_kaynak_bildir', { p_kaynak: v }).then(function () { if (v !== 'gec' && typeof toast === 'function') toast('Teşekkürler!'); })
          .catch(function (err) { if (eksikMi(err)) T.yok = true; });
      };
    });
  }
  // iskelet sarılmaz (en dış sarma "kesintisiz ekran" katmanında kalmalı): Gündem'deki mağaza şeridi görünürken, 25 saniyede bir yoklanır.
  function yokla() {
    if (T.soruldu || T.yok) return;
    try { if (document.getElementById('mgSerit')) kaynakSor(); } catch (e) {}
    if (!T.soruldu && !T.yok) setTimeout(yokla, 25000);
  }
  T.kur = function () { partiSar(); setTimeout(yokla, 25000); };
  T.kaynakSor = kaynakSor; T.ligHtml = ligHtml;
  try { T.kur(); } catch (e) {}
})();
