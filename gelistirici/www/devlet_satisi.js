/*
 * DEVLET SATIŞI (31.12.2026) — sahipsiz kalan şirketlerin açık artırması.
 * Para, taban, sınırlar ve sonuç sunucuda (public.devlet_satis_*, sql/zz_20261231_devlet_satisi.sql); bu dosya yalnız ekrandır.
 * Giriş: devletSatisEkrani() · Ekonomi › Özet kutusu, arama, "Devlet satışı:" ile başlayan bildirimler.
 */
(function () {
  'use strict';
  if (window.DVS) return;
  var S = { v: null, l: null, id: null, ekran: null, saat: null, tazele: null };
  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function sayi(v) { var n = Number(v); return isFinite(n) ? n : 0; }
  function tl(n) { return sayi(n).toLocaleString('tr-TR', { maximumFractionDigits: 0 }) + ' ₺'; }
  function suan() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function iki(n) { return String(n).padStart(2, '0'); }
  function geri(b) { var s = Math.floor((new Date(b).getTime() - suan()) / 1000); if (s <= 0) return 'Süre doldu'; return iki(Math.floor(s / 3600)) + ':' + iki(Math.floor(s % 3600 / 60)) + ':' + iki(s % 60); }
  function tarih(s) { try { return new Date(s).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (e) { return ''; } }
  function cevir(e) { var m = e && e.message || String(e || ''); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function acik() { try { return !!D.durum.profil.yonetici || !!(window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.moduller && UZAKTAN.durum.moduller.devlet_satisi === true); } catch (e) { return false; } }
  var SEK = { tarim: 'Tarım', sanayi: 'Sanayi', teknoloji: 'Teknoloji', ticaret: 'Ticaret', insaat: 'İnşaat', medya: 'Medya', ozel_okul: 'Özel okul', ozel_hastane: 'Özel hastane', market: 'Market', ulasim: 'Ulaşım', enerji: 'Enerji', ajans: 'Ajans', turizm: 'Turizm', lojistik: 'Lojistik', oto_servis: 'Oto servis', danismanlik: 'Danışmanlık', e_ticaret: 'E-ticaret', geri_donusum: 'Geri dönüşüm', akaryakit: 'Akaryakıt', yapi_market: 'Yapı market', elektronik_magaza: 'Elektronik mağazası', tekstil_magaza: 'Giyim mağazası', mobilya_magaza: 'Mobilya mağazası', oto_galeri: 'Oto galeri', arac_kiralama: 'Araç kiralama' };
  function yer(l) { return esc(SEK[l.sektor] || l.sektor || 'Şirket') + (l.il ? ' · ' + esc(l.il) : ''); }

  function stil() {
    if (document.getElementById('dvs-stil')) return;
    var s = document.createElement('style'); s.id = 'dvs-stil';
    s.textContent = '.dvs{color:#e8ecf8;font-size:15px;line-height:1.5}.dvs *{box-sizing:border-box}.dvs p{margin:0}' +
      '.dvs-ust{padding:18px;border-radius:20px;background:linear-gradient(150deg,#1f3a63,#152544);margin-bottom:14px}.dvs-ust h2{margin:0 0 6px;font:700 24px/1.15 var(--disp);color:#fff}.dvs-ust p{color:#c9d6ee;font-size:14.5px}' +
      '.dvs h3{margin:20px 2px 10px;font:700 18px/1.25 var(--disp);color:#f2f5ff}' +
      '.dvs-kart{display:block;width:100%;text-align:left;padding:15px;margin-bottom:10px;border-radius:18px;border:0;background:#18213f;box-shadow:inset 0 0 0 1px rgba(164,184,255,.13);color:inherit;font:inherit;min-height:48px}button.dvs-kart{cursor:pointer}button.dvs-kart:active{background:#1e294d}button.dvs-kart:focus-visible{outline:2px solid #a9c4ff;outline-offset:2px}' +
      '.dvs-kart b.ad{display:block;font-size:17px;line-height:1.3;color:#fff;overflow-wrap:anywhere}.dvs-kart small{font-size:14px;color:#a9b5d4}' +
      '.dvs-iki{display:flex;justify-content:space-between;align-items:flex-end;gap:12px;margin-top:11px}.dvs-iki>div{min-width:0}.dvs-iki>div:last-child{text-align:right;flex:none}.dvs-iki b{display:block;font-size:19px;color:#fff;font-variant-numeric:tabular-nums}' +
      '.dvs-et{display:inline-block;margin-top:9px;padding:4px 10px;border-radius:9px;font-size:13.5px;font-weight:650;background:#24305a;color:#d5def5}.dvs-et.iyi{background:#17442f;color:#8cf0bd}.dvs-et.kotu{background:#4d2230;color:#ffb3bd}' +
      '.dvs-sat{display:flex;justify-content:space-between;gap:14px;padding:10px 0;border-bottom:1px solid rgba(164,184,255,.1);font-size:15px;color:#bfcae6}.dvs-sat:last-child{border-bottom:0}.dvs-sat b{color:#fff;text-align:right;font-variant-numeric:tabular-nums;overflow-wrap:anywhere;min-width:0}' +
      '.dvs-buyuk{font:700 32px/1.1 var(--disp);color:#fff;font-variant-numeric:tabular-nums;margin:2px 0 4px}' +
      '.dvs label{display:block;margin:16px 0 7px;font-size:15px;font-weight:650;color:#e8ecf8}.dvs input{width:100%;min-width:0;height:54px;padding:0 15px;border-radius:14px;border:1px solid #4a5b8f;background:#0e1530;color:#fff;font-size:20px;font-weight:700;color-scheme:dark;font-variant-numeric:tabular-nums}.dvs input:focus{outline:2px solid #a9c4ff;outline-offset:1px}' +
      '.dvs-ver{width:100%;min-height:54px;margin-top:12px;border:0;border-radius:14px;background:#f1c65b;color:#2a1c02;font-size:17px;font-weight:750}.dvs-ver:disabled{opacity:.5}.dvs-not{margin-top:10px!important;font-size:14px;color:#a9b5d4}' +
      '.dvs-uyar{padding:14px;margin-top:14px;border-radius:14px;background:#3d2b17;color:#ffdfae;font-size:15px}.dvs-bos{padding:22px 16px;border-radius:18px;text-align:center;background:#141c38;color:#bfcae6}.dvs ul{margin:0;padding-left:20px;color:#bfcae6;font-size:14.5px}.dvs li{margin:7px 0}';
    document.head.appendChild(s);
  }
  function sayac(b) { return '<span data-dvs="' + esc(b) + '">' + geri(b) + '</span>'; }
  function kur(ekran) {
    S.ekran = ekran; clearInterval(S.saat); clearInterval(S.tazele);
    S.saat = setInterval(function () {
      if (!document.querySelector('#icerik .dvs')) { clearInterval(S.saat); clearInterval(S.tazele); return; }
      document.querySelectorAll('[data-dvs]').forEach(function (e) { e.textContent = geri(e.getAttribute('data-dvs')); });
    }, 1000);
    S.tazele = setInterval(function () { if (document.hidden || !document.querySelector('#icerik .dvs')) return; S.ekran === 'lot' ? lotCiz(true) : anaCiz(true); }, 20000);
  }
  function ciz(baslik, h, ekran) { iskelet(baslik, '<div class="dvs">' + h + '</div>', { geri: (D.yigin || []).length > 0 }); kur(ekran); }

  function kart(l) {
    var t = l.teklif_sayisi > 0;
    return '<button type="button" class="dvs-kart" onclick="DVS.lot(' + Number(l.id) + ')"><b class="ad">' + esc(l.ad) + '</b><small>' + yer(l) + '</small>' +
      '<div class="dvs-iki"><div><small>' + (t ? 'En yüksek teklif' : 'Başlangıç fiyatı') + '</small><b>' + tl(t ? l.en_yuksek : l.taban) + '</b></div><div><small>Kalan süre</small><b>' + sayac(l.bit) + '</b></div></div>' +
      (l.lider_benim ? '<span class="dvs-et iyi">En yüksek teklif sende</span>' : l.teklifim ? '<span class="dvs-et kotu">Teklifin geçildi</span>' : '<span class="dvs-et">' + (t ? l.teklif_sayisi + ' teklif' : 'Henüz teklif yok') + '</span>') + '</button>';
  }
  function anaHtml(v) {
    var lot = v.lotlar || [], h = '<section class="dvs-ust"><h2>Devlet Satışı</h2><p>Sahibi oyundan ayrılan ya da kalıcı olarak uzaklaştırılan şirketler devlete kalır ve burada açık artırmayla satılır.</p></section>';
    if (v.acik === false) h += '<div class="dvs-uyar">Devlet satışı şu an kapalı. Verilmiş teklifler geçerli.</div>';
    h += '<h3>Açık artırmadaki şirketler</h3>' + (lot.length ? lot.map(kart).join('') : '<div class="dvs-bos">Şu an satışta şirket yok.' + (sayi(v.sirada) > 0 ? '<br>Yeni satışlar her akşam saat ' + iki(v.saat) + '.00’de başlar. Sırada ' + sayi(v.sirada) + ' şirket var.' : '') + '</div>');
    if (lot.length && sayi(v.sirada) > 0) h += '<p class="dvs-not">Sırada ' + sayi(v.sirada) + ' şirket daha var. Her akşam saat ' + iki(v.saat) + '.00’de en çok ' + sayi(v.gunluk) + ' şirket satışa çıkar.</p>';
    if ((v.sonuclar || []).length) h += '<h3>Son sonuçlar</h3><div class="dvs-kart">' + v.sonuclar.map(function (x) {
      return '<div class="dvs-sat"><span>' + esc(x.ad) + '<br><small>' + (x.durum === 'satildi' ? esc(x.alici) + ' aldı' : 'Alıcı çıkmadı') + '</small></span><b>' + (x.durum === 'satildi' ? tl(x.bedel) : '—') + '</b></div>'; }).join('') + '</div>';
    return h + '<h3>Kurallar</h3><div class="dvs-kart"><ul><li>Teklif verdiğin para cüzdanından ayrılır. Biri seni geçerse hemen geri gelir.</li><li>Süre bitince en yüksek teklifi veren şirketin tamamını alır.</li><li>Son 5 dakikada teklif gelirse süre 5 dakika uzar.</li>' +
      '<li>Kişi başı ' + sayi(v.kisi_gun) + ' günde bir şirket alınabilir.</li><li>Şirket hakkın dolu değilse teklif verebilirsin' + (v.hak ? ' (şu an ' + sayi(v.hak.kullanilan) + '/' + sayi(v.hak.hak) + ')' : '') + '.</li><li>Eski sahibiyle bağlantısı görünen oyuncu o şirkete teklif veremez.</li>' +
      '<li>Alıcı çıkmazsa şirket ikinci kez, daha düşük fiyatla satışa çıkar. Yine satılmazsa kapatılır.</li></ul></div>';
  }
  function lotHtml(l) {
    var t = l.teklif_sayisi > 0, ac = l.durum === 'acik' && new Date(l.bit).getTime() > suan(), sat = function (a, b) { return '<div class="dvs-sat"><span>' + a + '</span><b>' + b + '</b></div>'; };
    var h = '<section class="dvs-ust"><h2>' + esc(l.ad) + '</h2><p>' + yer(l) + (l.tur === 2 ? ' · ikinci satış' : '') + '</p></section><div class="dvs-kart"><small>' + (t ? 'En yüksek teklif · ' + esc(l.lider) : 'Başlangıç fiyatı') + '</small><div class="dvs-buyuk">' + tl(t ? l.en_yuksek : l.taban) + '</div>' +
      '<small>' + (ac ? 'Kalan süre ' + sayac(l.bit) : l.durum === 'satildi' ? 'Satıldı' : l.durum === 'iptal' ? 'Satıştan çekildi' : l.durum === 'acik' ? 'Süre doldu, sonuç birazdan açıklanacak' : 'Alıcı çıkmadı') + '</small>';
    if (ac && l.lider_benim) h += '<br><span class="dvs-et iyi">En yüksek teklif sende</span>'; else if (ac && l.teklifim) h += '<br><span class="dvs-et kotu">Teklifin geçildi, paran geri döndü</span>';
    if (ac && l.engel) h += '<div class="dvs-uyar">' + esc(l.engel) + '</div>';
    else if (ac) h += '<label for="dvsTutar">' + (l.lider_benim ? 'Yeni teklifin (₺)' : 'Teklifin (₺)') + '</label><input id="dvsTutar" inputmode="numeric" autocomplete="off" value="' + sayi(l.en_az).toLocaleString('tr-TR') + '" oninput="DVS.bicim(this)"><button type="button" class="dvs-ver" id="dvsVer" onclick="DVS.ver()">' + (l.lider_benim ? 'Teklifimi yükselt' : 'Teklif ver') + '</button>' +
      '<p class="dvs-not" id="dvsEnAz">En az ' + tl(l.en_az) + '. Cüzdanında ' + tl(l.cuzdan) + ' var.</p>';
    h += '</div><h3>Şirketin durumu</h3><div class="dvs-kart">' + sat('Tahmini değeri', tl(l.deger)) + sat('Kasasında kalan para', tl(l.kasa)) + sat('Son 7 günlük ' + (sayi(l.kar7) < 0 ? 'zararı' : 'kârı'), tl(Math.abs(sayi(l.kar7)))) + (sayi(l.borc) > 0 ? sat('Sana geçecek kredi borcu', tl(l.borc)) : sat('Kredi borcu', 'Yok')) +
      sat('Sermayesi', tl(l.sermaye)) + sat('Şubesi', sayi(l.sube) || 'Yok') + sat('Çalışanı', sayi(l.calisan) || 'Yok') + '</div><p class="dvs-not">Rakamlar satışın başladığı andaki durumdur. Şirket satış sürerken çalışmaya devam eder.</p>';
    return h + '<h3>Teklifler</h3><div class="dvs-kart">' + ((l.teklifler || []).length ? l.teklifler.map(function (x) { return '<div class="dvs-sat"><span>' + (x.benim ? 'Sen' : esc(x.kim)) + '<br><small>' + esc(tarih(x.zaman)) + '</small></span><b>' + tl(x.tutar) + '</b></div>'; }).join('') : 'Henüz teklif yok.') + '</div>';
  }
  function kapali(baslik, e, tekrar) { iskelet(baslik, '<div class="dvs"><div class="dvs-bos">Ekran açılamadı. ' + esc(cevir(e)) + '<button type="button" class="dvs-ver" onclick="' + tekrar + '">Yeniden dene</button></div></div>', { geri: (D.yigin || []).length > 0 }); }
  async function anaCiz(sessiz) {
    stil(); if (!sessiz) yukleniyor('Devlet Satışı');
    try { var v = await API.rpc('devlet_satis_ekrani', {}); if (sessiz && (S.ekran !== 'ana' || !document.querySelector('#icerik .dvs'))) return; S.v = v; ciz('Devlet Satışı', anaHtml(v), 'ana'); } catch (e) { if (!sessiz) kapali('Devlet Satışı', e, 'devletSatisEkrani()'); }
  }
  async function lotCiz(sessiz) {
    stil(); var id = S.id; if (!sessiz) yukleniyor('Devlet Satışı');
    try {
      var l = await API.rpc('devlet_satis_lot', { p_lot: id }); if (S.id !== id || (sessiz && (S.ekran !== 'lot' || !document.querySelector('#icerik .dvs')))) return;
      var g = document.getElementById('dvsTutar'), eski = g && sayi(g.value.replace(/\D/g, '')), degisti = S.l && g && eski !== sayi(S.l.en_az);
      S.l = l; if (sessiz && g && document.activeElement === g) { var n = document.getElementById('dvsEnAz'); if (n) n.textContent = 'En az ' + tl(l.en_az) + '. Cüzdanında ' + tl(l.cuzdan) + ' var.'; return; } // yazarken ekranı baştan çizme
      ciz('Devlet Satışı', lotHtml(l), 'lot'); g = document.getElementById('dvsTutar'); if (sessiz && degisti && g && eski >= sayi(l.en_az)) g.value = eski.toLocaleString('tr-TR');
    } catch (e) { if (!sessiz) kapali('Devlet Satışı', e, 'DVS.yenile()'); }
  }
  window.devletSatisEkrani = function () { S.id = null; S.l = null; return anaCiz(false); };
  window.DVS = {
    acik: acik, ac: function () { ekranAc(window.devletSatisEkrani); }, yenile: function () { return lotCiz(false); },
    lot: function (id) { id = Number(id); ekranAc(function () { S.id = id; S.l = null; return lotCiz(false); }); },
    bicim: function (el) { var n = el.value.replace(/\D/g, '').slice(0, 10); el.value = n ? Number(n).toLocaleString('tr-TR') : ''; },
    ver: async function () {
      var l = S.l, g = document.getElementById('dvsTutar'); if (!l || !g) return; var t = sayi(g.value.replace(/\D/g, ''));
      if (t < sayi(l.en_az)) { toast('Teklif en az ' + tl(l.en_az) + ' olmalı.', true); return; }
      var ayr = l.lider_benim ? t - sayi(l.en_yuksek) : t; if (ayr > sayi(l.cuzdan)) { toast('Cüzdanında yeterli para yok.', true); return; }
      if (!(await onayla('Teklif: ' + tl(t), esc(l.ad) + ' için ' + tl(t) + ' teklif veriyorsun. Cüzdanından ' + tl(ayr) + ' ayrılacak. Biri seni geçerse hemen geri gelir. Kimse geçmezse şirket senin olur; teklif geri alınamaz.', l.lider_benim ? 'Teklifimi yükselt' : 'Teklif ver'))) return;
      var b = document.getElementById('dvsVer'); if (b) b.disabled = true;
      try { S.l = await API.rpc('devlet_satis_teklif', { p_lot: l.id, p_tutar: t }); toast('Teklifin alındı. En yüksek teklif sende.'); ciz('Devlet Satışı', lotHtml(S.l), 'lot'); if (typeof durumYenile === 'function') Promise.resolve(durumYenile()).catch(function () {}); }
      catch (e) { toast(cevir(e), true); lotCiz(true); if (b) b.disabled = false; }
    }
  };
})();
