/* 01.12.2026 — Cumhurbaşkanı adayı mitingleri + otobüs kaldırma.
 * İstek (Ercan): "Oyunda cumhurbaşkanı adayları miting yapabilsin, otobüs kaldırabilsin."
 * Sunucu: cb_miting_bilgi, cb_miting_duzenle, cb_miting_iptal; otobüs: miting_otobus_bilgi / _kaldir / _yer_ayirt.
 * - CB kampanya ekranındaki "Canlı meydan mitingi planla" ve Gündem'deki miting hakkı bu panele açılır.
 * - Panel: 81 il, saat, başlık, ödeme (cüzdan / parti kasası), planlı mitingler (meydan, otobüs, iptal).
 * - Meydan ekranında CB ve aday mitinglerine de "Otobüsler" düğmesi; listede "Cumhurbaşkanı adayı" etiketi.
 * - Otobüs penceresi ödeme kaynağını (parti kasası / cüzdan) doğru gösterir. */
(function () {
  'use strict';
  if (window.SO_CB_MITING_V1) return;
  window.SO_CB_MITING_V1 = true;

  var esc = function (x) { return String(x == null ? '' : x).replace(/[&<>"']/g, function (s) {
    return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[s]; }); };
  var tl = function (x) { return Number(x || 0).toLocaleString('tr-TR', { maximumFractionDigits: 0 }) + ' ₺'; };
  var hata = function (err) { var m = err && err.message ? err.message : String(err); return typeof hataCevir === 'function' ? hataCevir(m) : m; };
  var simdiMs = function () { return typeof simdi === 'function' ? simdi() : Date.now(); };
  var trSaat = function (iso) {
    try { return new Date(iso).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' }); }
    catch (_) { return String(iso); }
  };
  var yerelDeger = function (ms) {   // datetime-local için Türkiye saati
    var p = new Date(ms + 3 * 3600e3).toISOString();
    return p.slice(0, 16);
  };

  function css() {
    if (document.getElementById('cbmCss')) return;
    var s = document.createElement('style'); s.id = 'cbmCss';
    s.textContent = '.cbm-form .alan{display:block;margin:10px 0}.cbm-form label{display:block;font-size:15px;margin-bottom:6px}' +
      '.cbm-form input,.cbm-form select{width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;color-scheme:dark}' +
      '.cbm-form select option{background:#141c3d;color:#fff}.cbm-odeme{display:flex;flex-direction:column;gap:8px;margin:8px 0}' +
      '.cbm-odeme label{display:flex;align-items:center;gap:10px;min-height:44px;padding:8px 12px;border:1px solid rgba(255,255,255,.14);border-radius:12px;font-size:15px}' +
      '.cbm-odeme input{width:auto;min-height:0}.cbm-m{padding:12px 0;border-top:1px solid rgba(255,255,255,.08)}.cbm-m:first-child{border-top:0}' +
      '.cbm-m .dug{display:flex;flex-wrap:wrap;gap:8px;margin-top:8px}.cbm-m .dug .btn{flex:1 1 140px;margin:0;min-height:44px;white-space:normal}' +
      '.cbm-rozet{display:inline-block;padding:3px 9px;border-radius:999px;background:rgba(227,10,23,.16);color:#ff8a8f;font-size:12px;font-weight:800;margin-bottom:6px}';
    document.head.appendChild(s);
  }

  // ------------------------------------------------------------------
  // CB miting paneli
  // ------------------------------------------------------------------
  window.cbMitingPanel = async function () {
    css();
    if (typeof yukleniyor === 'function') yukleniyor('Cumhurbaşkanlığı mitinglerim');
    var d;
    try { d = await API.rpc('cb_miting_bilgi'); }
    catch (err) { iskelet('Cumhurbaşkanlığı mitinglerim', '<div class="bos">' + esc(hata(err)) + '</div>', { geri: true }); return; }
    if (!d || !d.aday) {
      iskelet('Cumhurbaşkanlığı mitinglerim', '<div class="kart"><h2>🇹🇷 Cumhurbaşkanlığı mitingleri</h2><p class="alt">' +
        esc((d && d.mesaj) || 'Kesin Cumhurbaşkanı adaylığın yok.') +
        '</p><p class="kucuk">Cumhurbaşkanlığı seçiminin kesin adayları 81 ilin istediğinde miting yapar ve başka illerden otobüs kaldırır.</p></div>', { geri: true });
      return;
    }
    var mitingler = d.mitinglerim || [];
    var t = simdiMs();
    var oyBas = new Date(d.oy_bas).getTime();
    var vars = Math.max(t + 30 * 60e3, Math.ceil((t + 60 * 60e3) / 3600e3) * 3600e3);
    var enGec = Math.min(t + 3 * 86400e3, oyBas - 3600e3);
    var acik = enGec >= t + 15 * 60e3;
    var benimIl = (d.iller || []).find(function (i) { return Number(i.id) === Number(d.il_id); });
    var illerOpt = (d.iller || []).map(function (i) {
      return '<option value="' + Number(i.id) + '"' + (benimIl && i.id === benimIl.id ? ' selected' : '') + '>' + esc(i.ad) + ' · ' + tl(i.bedel) + '</option>';
    }).join('');
    var liste = mitingler.length ? mitingler.map(function (m) {
      var bas = new Date(m.bas).getTime(), bit = new Date(m.bit).getTime();
      var durum = bas > t ? '<span class="rozet altin">Planlı</span>' : bit > t ? '<span class="rozet kirmizi">Canlı</span>' : '<span class="rozet">Bitti</span>';
      return '<div class="cbm-m"><div style="display:flex;justify-content:space-between;gap:8px;align-items:center"><b>' + esc(m.il) + ' · ' + trSaat(m.bas) + '</b>' + durum + '</div>' +
        '<div>' + esc(m.baslik) + '</div>' +
        '<div class="kucuk">' + (m.odeyen === 'parti' ? 'Parti kasasından' : 'Cüzdanından') + ' ' + tl(m.bedel) + ' · ' + Number(m.otobus || 0) + ' otobüs, ' +
        Number(m.koltuk || 0) + ' koltuk dolu' + (bas <= t ? ' · ' + Number(m.katilim || 0) + ' kişi' + (m.cosku != null ? ' · coşku ' + m.cosku : '') : '') + '</div>' +
        '<div class="dug"><button class="btn ' + (bas <= t && bit > t ? 'canli' : 'ikinci') + '" onclick="mitingAc(' + Number(m.id) + ')">' + (bas <= t && bit > t ? 'Kürsüye çık' : 'Meydan') + '</button>' +
        (bit > t ? '<button class="btn ikinci" onclick="mitingOtobusAc(' + Number(m.id) + ')">🚌 Otobüs kaldır</button>' : '') +
        (bas > t ? '<button class="btn ikinci" onclick="cbMitingIptal(' + Number(m.id) + ')">İptal et (iade)</button>' : '') + '</div></div>';
    }).join('') : '<p class="alt">Henüz Cumhurbaşkanlığı mitingi planlamadın.</p>';
    var odeme = '<div class="cbm-odeme"><label><input type="radio" name="cbmOde" value="kisi" ' + (d.kasa_yetki ? '' : 'checked') + '> Cüzdanımdan öde · ' + tl(d.cuzdan) + '</label>' +
      (d.kasa_yetki ? '<label><input type="radio" name="cbmOde" value="parti" checked> ' + esc((d.parti && d.parti.kisa) || 'Parti') + ' kasasından öde · ' + tl(d.kasa) + '</label>' : '') + '</div>';
    var form = acik ? '<div class="kart cbm-form"><h2>Yeni miting planla</h2>' +
      '<p class="alt">81 ilin istediğinde 1 saatlik büyük miting. Planlayınca o ildeki oyunculara haber gider; başlayınca kürsüden konuşursun, meydan tepki verir. Sonra başka illerden otobüs kaldırıp kalabalığı büyütebilirsin.</p>' +
      '<div class="alan"><label for="cbmIl">Miting ili · bedel</label><select id="cbmIl">' + illerOpt + '</select></div>' +
      '<div class="alan"><label for="cbmZaman">Başlangıç (Türkiye saati)</label><input id="cbmZaman" type="datetime-local" value="' + yerelDeger(Math.min(vars, enGec)) + '" min="' + yerelDeger(t + 15 * 60e3) + '" max="' + yerelDeger(enGec) + '"></div>' +
      '<div class="alan"><label for="cbmBaslik">Mitingin adı</label><input id="cbmBaslik" maxlength="80" placeholder="Örnek: Büyük İstanbul buluşması"></div>' +
      '<label style="font-size:15px">Ödeme</label>' + odeme +
      '<div class="hata-metin" id="cbmHata"></div><button class="btn altin" id="cbmTamam">Mitingi duyur</button></div>'
      : '<div class="kart"><p class="alt">Oy verme yaklaştığı için yeni miting planlanamaz (miting oy verme başlamadan bitmeli).</p></div>';
    var govde = '<div class="kart"><span class="cbm-rozet">🇹🇷 Cumhurbaşkanı adayı</span><h2 style="margin:4px 0">Miting ve otobüs kampanyası</h2>' +
      '<p class="alt">' + (d.tur === 'cb2' ? 'İkinci tur' : 'Cumhurbaşkanlığı seçimi') + ' · oy verme ' + trSaat(d.oy_bas) + '’de başlar. Bugün ' + Number(d.bugun || 0) + ' / ' + Number(d.gunluk_sinir || 3) + ' miting.</p>' +
      '<ul class="kucuk" style="padding-left:18px;margin:6px 0 0"><li>Günde en fazla 3 miting; iki mitingin arasında en az 2 saat.</li><li>Aynı ile 24 saatte bir miting; meydan doluysa başka saat seç.</li>' +
      '<li>Bedel il miting bedelinin 2 katı (büyük sahne, ses, güvenlik). Miting oy verme başlamadan bitmeli.</li>' +
      '<li>Otobüs: 40 koltuk, bir ilden en çok 10 otobüs; koltuklar yolculara ücretsiz. Başlamamış miting iptal edilirse bedel ve otobüs ücretleri iade.</li></ul></div>' +
      form + '<div class="bolum-bas"><h2>Mitinglerim</h2></div><div class="kart">' + liste + '</div>';
    iskelet('Cumhurbaşkanlığı mitinglerim', govde, { geri: true });
    var dug = document.getElementById('cbmTamam');
    if (dug) dug.onclick = async function () {
      var hataEl = document.getElementById('cbmHata');
      var z = document.getElementById('cbmZaman').value;
      var sec = document.querySelector('input[name="cbmOde"]:checked');
      if (!z) { hataEl.textContent = 'Başlangıç saatini seç.'; return; }
      dug.disabled = true; hataEl.textContent = '';
      try {
        var r = await API.rpc('cb_miting_duzenle', {
          p_il: Number(document.getElementById('cbmIl').value), p_bas: z + ':00+03:00',
          p_baslik: document.getElementById('cbmBaslik').value, p_kasadan: !!(sec && sec.value === 'parti') });
        if (typeof toast === 'function') toast(r.il + ' mitingi duyuruldu · ' + tl(r.bedel) + '. Otobüs kaldırmak için listedeki düğmeyi kullan.');
        window.cbMitingPanel();
      } catch (err) { dug.disabled = false; hataEl.textContent = hata(err); }
    };
  };

  window.cbMitingIptal = async function (id) {
    if (!window.confirm || !confirm('Bu mitingi iptal etmek istiyor musun? Bedel ve otobüs ücretleri ödeyene iade edilir, koltuk ayırtanlara haber gider.')) return;
    try { await API.rpc('cb_miting_iptal', { p_miting: Number(id) }); if (typeof toast === 'function') toast('Miting iptal edildi; ücretler iade edildi.'); window.cbMitingPanel(); }
    catch (err) { if (typeof toast === 'function') toast(hata(err), true); }
  };

  // CB kampanya ekranındaki eski düğme ve Gündem'deki CB miting hakkı bu panele açılır
  window.cbKampanyaMitingAc = function () { return window.cbMitingPanel(); };
  if (typeof window.mitingDuzenleModal === 'function') {
    var eskiModal = window.mitingDuzenleModal;
    window.mitingDuzenleModal = function (h) {
      if (h && (h.cb || h.tur === 'cb' || h.tur === 'cb2')) return window.cbMitingPanel();
      return eskiModal.apply(this, arguments);
    };
    try { mitingDuzenleModal = window.mitingDuzenleModal; } catch (_) {}
  }

  // ------------------------------------------------------------------
  // Meydan: CB etiketi + aday/CB mitinglerinde otobüs düğmesi
  // ------------------------------------------------------------------
  if (typeof window.mtSahneHtml === 'function') {
    var oncekiSahne = window.mtSahneHtml;
    window.mtSahneHtml = function (d) {
      var h = oncekiSahne.apply(this, arguments);
      if (d && (d.tur === 'cb' || d.tur === 'aday')) {
        h = h.replace(/Canlı izliyorsun\. Katılmak, tepki vermek ve slogan atmak yalnız [^<]+yaşayanlara açık\./,
          'Canlı izliyorsun. Başka ilden katılmak için kaldırılan otobüsten ücretsiz yer ayırtabilir ya da bilet alabilirsin.');
        if (d.tur === 'cb') h = h.replace('<h2 class="mt-baslik">', '<span class="cbm-rozet">🇹🇷 Cumhurbaşkanı adayı mitingi</span><h2 class="mt-baslik">');
        if (!d.bitti) h += '<div class="kart" style="margin-top:8px"><button class="btn ikinci" onclick="mitingOtobusAc(' + Number(d.id) + ')">🚌 Otobüsler ve iller arası katılım</button></div>';
      }
      return h;
    };
    try { mtSahneHtml = window.mtSahneHtml; } catch (_) {}
    css();
  }

  // Gündem listesi: CB mitingi etiketi
  if (typeof window.mitingHtml === 'function') {
    var oncekiListe = window.mitingHtml;
    window.mitingHtml = function (liste) {
      var h = oncekiListe.apply(this, arguments);
      (liste || []).forEach(function (m) {
        if (m && m.tur === 'cb') {
          var anahtar = 'onclick="mitingAc(' + Number(m.id) + ')"';
          var i = h.indexOf(anahtar); if (i < 0) return;
          var k = h.indexOf('<div class="kucuk">', i); if (k < 0) return;
          k += '<div class="kucuk">'.length;
          h = h.slice(0, k) + '🇹🇷 Cumhurbaşkanı adayı · ' + h.slice(k);
        }
      });
      return h;
    };
    try { mitingHtml = window.mitingHtml; } catch (_) {}
  }

  // ------------------------------------------------------------------
  // Otobüs penceresi (parti / aday / CB mitingleri; ödeme kaynağı doğru gösterilir)
  // ------------------------------------------------------------------
  window.mitingOtobusAc = async function (id) {
    var d;
    try { d = await API.rpc('miting_otobus_bilgi', { p_miting: id }); }
    catch (err) { if (typeof toast === 'function') toast(hata(err), true); return; }
    var kasaAd = d.odeme === 'parti' ? 'Parti kasası' : 'Cüzdanın';
    var araclar = d.otobusler || [];
    var h = '<h3>🚌 ' + esc(d.il) + ' mitingine otobüsler</h3>' +
      '<p class="alt">Başka illerdeki oyuncular kendi illerinden kalkan otobüste ücretsiz yer ayırtır; miting başlayınca meydanda katılır, slogan atar, tepki verir. Her otobüs 40 kişilik.</p>' +
      '<div class="kart"><h3>Kalkan seferler</h3>' + (araclar.length ? araclar.map(function (o) {
        return '<div class="kv"><span>' + esc(o.kaynak) + ' → ' + esc(d.il) + '<small style="display:block">' + o.adet + ' otobüs · ' + o.dolu + '/' + o.koltuk + ' koltuk</small></span><b>' +
          (o.benim_otobusum ? 'Yerin ayrıldı' : (Number(o.kaynak_il) === Number(d.benim_ilim) && o.dolu < o.koltuk ? 'Yer var' : '')) + '</b></div>';
      }).join('') : '<p class="alt">Henüz hiçbir ilden otobüs kaldırılmadı.</p>') + '</div>';
    var bana = araclar.find(function (o) { return Number(o.kaynak_il) === Number(d.benim_ilim); });
    var bitmedi = new Date(d.bit).getTime() > new Date(d.simdi).getTime();
    if (d.rezervasyonum) h += '<p class="kucuk">✅ Otobüs yerin ayrıldı. Miting saatinde meydandan “Mitinge katıl”.</p>';
    else if (Number(d.benim_ilim) === Number(d.il_id)) h += '<p class="kucuk">Bu ilde yaşıyorsun; otobüse gerek olmadan mitinge katılabilirsin.</p>';
    else if (bana && bana.dolu < bana.koltuk && bitmedi) h += '<button class="btn canli" id="moRez">Kendi ilimden ücretsiz koltuk ayırt</button>';
    else if (bana) h += '<p class="kucuk">İlinden kalkan otobüsler dolu.</p>';
    else h += '<p class="kucuk">Yaşadığın ilden henüz otobüs kalkmıyor.</p>';
    var planla = d.yetkili && d.iller && new Date(d.bas).getTime() - new Date(d.simdi).getTime() > 600000;
    if (planla) {
      h += '<div class="kart cbm-form"><h3>Otobüs kaldır · ' + esc(kasaAd) + ' öder</h3>' +
        '<p class="alt">Ücret kalkış ve varış iline göre hesaplanır. Bir ilden bir mitinge en fazla 10 otobüs. Kalkış ilindeki oyunculara haber gider.</p>' +
        '<div class="kv"><span>' + esc(kasaAd) + '</span><b>' + tl(d.kasa) + '</b></div>' +
        '<div class="alan"><label for="moIl">Kalkış ili</label><select id="moIl">' + d.iller.map(function (i) { return '<option value="' + Number(i.id) + '">' + esc(i.ad) + ' · ' + tl(i.ucret) + '/otobüs</option>'; }).join('') + '</select></div>' +
        '<div class="alan"><label for="moAdet">Otobüs adedi</label><select id="moAdet">' + [1, 2, 3, 4, 5].map(function (i) { return '<option value="' + i + '">' + i + ' otobüs · ' + (i * 40) + ' koltuk</option>'; }).join('') + '</select></div>' +
        '<p class="alt" id="moFiyat"></p><button class="btn altin" id="moKaldir">Öde ve otobüs kaldır</button></div>';
    } else if (d.yetkili && bitmedi) {
      h += '<p class="kucuk">Mitinge 10 dakikadan az kaldığı için yeni otobüs planlaması kapalı.</p>';
    }
    css();
    var panel = modal(h);
    if (!panel) return;
    var rez = panel.querySelector('#moRez');
    if (rez) rez.addEventListener('click', async function () {
      rez.disabled = true;
      try { await API.rpc('miting_otobus_yer_ayirt', { p_miting: id }); modalKapat(); if (typeof toast === 'function') toast('Otobüs koltuğun ayrıldı.'); if (typeof mtTazele === 'function') mtTazele(id); }
      catch (err) { if (typeof toast === 'function') toast(hata(err), true); rez.disabled = false; }
    });
    var il = panel.querySelector('#moIl'), adet = panel.querySelector('#moAdet'), fiyat = panel.querySelector('#moFiyat'), kaldir = panel.querySelector('#moKaldir');
    if (il && adet && fiyat && kaldir) {
      var hesap = function () {
        var rota = d.iller.find(function (i) { return Number(i.id) === Number(il.value); });
        var mevcut = araclar.find(function (o) { return Number(o.kaynak_il) === Number(il.value); });
        var n = Number(adet.value), tut = Number(rota && rota.ucret || 0) * n, var_ = Number(mevcut && mevcut.adet || 0);
        fiyat.textContent = 'Toplam: ' + tl(tut) + ' · ' + (n * 40) + ' koltuk · bu ilden mevcut ' + var_ + ' otobüs';
        kaldir.disabled = var_ + n > 10 || tut > Number(d.kasa || 0);
        if (var_ + n > 10) fiyat.textContent += ' · 10 otobüs sınırı aşılıyor';
        if (tut > Number(d.kasa || 0)) fiyat.textContent += ' · ' + kasaAd + ' yetersiz';
      };
      il.addEventListener('change', hesap); adet.addEventListener('change', hesap); hesap();
      kaldir.addEventListener('click', async function () {
        kaldir.disabled = true;
        try {
          await API.rpc('miting_otobus_kaldir', { p_miting: id, p_kaynak_il: Number(il.value), p_adet: Number(adet.value) });
          modalKapat(); if (typeof toast === 'function') toast('Otobüsler kaldırıldı; kalkış iline duyuruldu.');
          window.mitingOtobusAc(id);
        } catch (err) { if (typeof toast === 'function') toast(hata(err), true); kaldir.disabled = false; }
      });
    }
  };
})();
