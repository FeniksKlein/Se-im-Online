/* 01.12.2026 — Parti sayfası sekmeleri: Genel · Adaylar · Üyeler.
 * İstek (Ercan, oyuncu önerisi): "Parti adayları ve üyeleri bölümleri ayrı sekme olsun,
 * parti sayfasına inince en aşağı inmek bir ömür alıyor."
 * Yalnız ekran düzeni: sunucuya ek istek atmaz, hiçbir özellik kaldırılmaz.
 * partiDetay'ı EN DIŞTAN sarar (derle.js'te en sonda yüklenir); diğer modüllerin
 * eklediği kartlar "Genel" sekmesinde kalır, sonradan eklenenler de CSS ile doğru sekmeye düşer. */
(function () {
  'use strict';
  if (window.SO_PARTI_SEKMELER_V1) return;
  window.SO_PARTI_SEKMELER_V1 = true;

  /* 22.12.2026 (Ercan: "Partim sayfası karışık, düzenle, basitleştir"): dördüncü sekme "Parti içi".
   * Genel'de yalnız vitrin kalır (kimlik, yönetim, sözcü, ittifak); kasa, beyanname, teşkilat, miting ve
   * parti içi yaşam "Parti içi" sekmesine taşınır. Hiçbir kart kaldırılmaz, yalnız yeri değişir. */
  var SEKMELER = [['genel', 'Genel'], ['aday', 'Adaylar'], ['uye', 'Üyeler'], ['ic', 'Parti içi']];

  function css() {
    if (document.getElementById('psCss')) return;
    var s = document.createElement('style'); s.id = 'psCss';
    s.textContent =
      '.ps-bar{position:sticky;top:0;z-index:5;margin:0 0 12px;box-shadow:0 6px 14px rgba(0,0,0,.18)}' +
      '.ps-bar button{min-height:44px;font-size:14px;white-space:nowrap}' +
      '.ps-bar button small{font-weight:600;opacity:.75;margin-left:4px}' +
      '#icerik[data-ps="genel"] > #psAday,#icerik[data-ps="genel"] > #psUye,#icerik[data-ps="genel"] > #psIc{display:none}' +
      '#icerik[data-ps="ic"] > :not(.ps-sabit):not(#psIc){display:none}' +
      '#icerik[data-ps="aday"] > :not(.ps-sabit):not(#psAday){display:none}' +
      '#icerik[data-ps="uye"] > :not(.ps-sabit):not(#psUye){display:none}' +
      '.ps-ara{width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;padding:10px 12px;border-radius:10px;' +
      'border:1px solid var(--line2,var(--line));background:var(--bg);color:var(--txt);color-scheme:dark;margin:4px 0 10px}' +
      '.ps-ara::placeholder{color:var(--mut)}';
    document.head.appendChild(s);
  }

  function kartBul(kok, baslik) {
    var kartlar = kok.children;
    for (var i = 0; i < kartlar.length; i++) {
      var k = kartlar[i];
      if (!k.classList || !k.classList.contains('kart')) continue;
      var h = k.querySelector(':scope > h2');
      if (h && h.textContent.trim() === baslik) return k;
    }
    return null;
  }

  function sekmeAyarla(kok, sek, kaydir) {
    kok.setAttribute('data-ps', sek);
    var bar = kok.querySelector('.ps-bar');
    if (bar) bar.querySelectorAll('button').forEach(function (b) { b.classList.toggle('aktif', b.dataset.ps === sek); });
    if (kaydir && bar) {
      var ust = bar.offsetTop - 8;
      if (kok.scrollTop > ust) kok.scrollTop = ust;
    }
  }

  function duzenle(id) {
    id = Number(id);
    var kok = document.getElementById('icerik');
    if (!kok || kok.querySelector('.ps-bar')) return;
    var basKart = null;
    for (var i = 0; i < kok.children.length; i++) {
      var c = kok.children[i];
      if (c.classList && c.classList.contains('kart') && c.querySelector('.amb')) { basKart = c; break; }
    }
    var uyeKart = kartBul(kok, 'Üyeler');
    var adayKap = document.getElementById('partiAdayKart');
    if (!basKart || (!uyeKart && !adayKap)) return; // beklenmeyen ekran: dokunma
    css();

    // Adaylar paneli
    var pAday = document.createElement('div'); pAday.id = 'psAday';
    if (adayKap) pAday.appendChild(adayKap);
    if (typeof window.adayVitriniAc === 'function') {
      var vit = document.createElement('div'); vit.className = 'kart';
      vit.innerHTML = '<h3>İl il milletvekili aday listeleri</h3><p class="alt">Bütün partilerin hangi ilde, kaçıncı sıradan kimi aday gösterdiğini haritada gör.</p>' +
        '<button class="btn ikinci" type="button">Aday haritasını aç</button>';
      vit.querySelector('button').onclick = function () { ekranAc(function () { return window.adayVitriniAc(); }); };
      pAday.appendChild(vit);
    }
    if (typeof window.belAdayVitriniAc === 'function') {
      var bvit = document.createElement('div'); bvit.className = 'kart';
      bvit.innerHTML = '<h3>İl il belediye başkanı adayları</h3><p class="alt">Bütün partilerin hangi ilde kimi belediye başkanı adayı gösterdiğini haritada gör.</p>' +
        '<button class="btn ikinci" type="button">Belediye aday haritasını aç</button>';
      bvit.querySelector('button').onclick = function () { ekranAc(function () { return window.belAdayVitriniAc(); }); };
      pAday.appendChild(bvit);
    }

    // Üyeler paneli
    var pUye = document.createElement('div'); pUye.id = 'psUye';
    var sayi = 0;
    if (uyeKart) {
      var satirlar = uyeKart.querySelectorAll('.liste-satir');
      sayi = satirlar.length;
      if (sayi > 8) {
        var ara = document.createElement('input');
        ara.type = 'search'; ara.className = 'ps-ara'; ara.placeholder = 'Üye ya da il ara…'; ara.setAttribute('aria-label', 'Üye ya da il ara');
        var h2 = uyeKart.querySelector(':scope > h2');
        var dugme = uyeKart.querySelector(':scope > .btn');
        (dugme || h2).insertAdjacentElement('afterend', ara);
        var yok = document.createElement('div'); yok.className = 'bos'; yok.style.display = 'none'; yok.textContent = 'Aramana uyan üye yok.';
        uyeKart.appendChild(yok);
        var norm = function (t) { return String(t || '').toLocaleLowerCase('tr-TR'); };
        ara.addEventListener('input', function () {
          var q = norm(ara.value.trim()), gorunen = 0;
          satirlar.forEach(function (s) { var g = !q || norm(s.textContent).indexOf(q) !== -1; s.style.display = g ? '' : 'none'; if (g) gorunen++; });
          yok.style.display = gorunen ? 'none' : '';
        });
      }
      pUye.appendChild(uyeKart);
    }
    var ilKap = document.getElementById('partiIlUyeleriKart');
    if (ilKap) pUye.appendChild(ilKap);

    // Parti içi paneli: kasa/beyanname, teşkilat, miting, parti içi yaşam (kimlikleri korunur; diğer modüller aynı id ile bulur)
    var pIc = document.createElement('div'); pIc.id = 'psIc';
    var yasam = kartBul(kok, 'Parti içi yaşam');
    [yasam, document.getElementById('partiMitingKart'), document.getElementById('teskilatKart'), document.getElementById('kasaKart')].forEach(function (el) {
      if (el && el.parentNode === kok) pIc.appendChild(el);
    });

    // Sekme çubuğu
    var bar = document.createElement('div');
    bar.className = 'segment ps-bar ps-sabit';
    bar.setAttribute('role', 'tablist');
    bar.innerHTML = SEKMELER.map(function (s) {
      var ek = s[0] === 'uye' && sayi ? '<small>' + sayi + '</small>' : '';
      return '<button type="button" role="tab" data-ps="' + s[0] + '">' + s[1] + ek + '</button>';
    }).join('');
    basKart.classList.add('ps-sabit');
    basKart.insertAdjacentElement('afterend', bar);
    if (pIc.children.length) bar.insertAdjacentElement('afterend', pIc);
    else { var icDugme = bar.querySelector('[data-ps="ic"]'); if (icDugme) icDugme.remove(); }
    bar.insertAdjacentElement('afterend', pUye);
    bar.insertAdjacentElement('afterend', pAday);

    var onceki = typeof D !== 'undefined' && D && D._psSekme && D._psSekme.id === id ? D._psSekme.sek : 'genel';
    sekmeAyarla(kok, onceki, false);
    bar.querySelectorAll('button').forEach(function (b) {
      b.onclick = function () {
        if (typeof D !== 'undefined' && D) D._psSekme = { id: id, sek: b.dataset.ps };
        sekmeAyarla(kok, b.dataset.ps, true);
      };
    });
  }

  function sar() {
    if (typeof window.partiDetay !== 'function' || window.partiDetay._ps) return false;
    var eski = window.partiDetay;
    var yeni = async function (id) {
      var nid = Number(id);
      if (typeof D !== 'undefined' && D && (!D._psSekme || D._psSekme.id !== nid)) D._psSekme = { id: nid, sek: 'genel' };
      var r = await eski.apply(this, arguments);
      try { duzenle(id); } catch (_) {}
      return r;
    };
    Object.keys(eski).forEach(function (k) { yeni[k] = eski[k]; });
    yeni._ps = true;
    window.partiDetay = yeni;
    try { partiDetay = yeni; } catch (_) {}
    return true;
  }
  if (!sar()) document.addEventListener('DOMContentLoaded', sar);
})();
