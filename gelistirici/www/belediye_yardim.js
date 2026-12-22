
/* =====================================================================
   22.12.2026 · BELEDİYELERE BÜTÇE AKTARIMI
   Arka uç: sql/zz_20261222_belediye_yardim.sql + _tum.sql (belediye_yardim_*). Başkan bütün bakanlıklardan konusuna göre ister.
   İki yol gösterilir: vergi payı (kendiliğinden, İller Bankası) ve bakanlık yardımı (başvuru → karar).
   - belediyeYardimAc(): tek ekran; başkana başvuru, bakana/Cumhurbaşkanına karar ve gönderme, herkese son aktarımlar.
   - Girişler: Şehir Yönetimi › Başkanlık işlemleri; her bakanlığın masası (#byMasaYer); arama.
   Sunucu yoksa giriş kartı görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_BELEDIYE_YARDIM) return;
  var S = { v: null, zaman: 0, mesgul: false };
  var DURUM = { bekliyor: 'Karar bekliyor', kabul: 'Kabul edildi', kismi: 'Kısmen kabul edildi', red: 'Reddedildi', geri: 'Geri çekildi', dustu: 'Süresi doldu' };

  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function para(n) {
    var v = Number(n) || 0, a = Math.abs(v);
    if (a >= 1) return v.toLocaleString('tr-TR', { maximumFractionDigits: 2 }) + ' milyar ₺';
    return (v * 1000).toLocaleString('tr-TR', { maximumFractionDigits: 1 }) + ' milyon ₺';
  }
  function an() { try { return simdi(); } catch (e) { return Date.now(); } }
  function hataYaz(err) { var m = String((err && err.message) || err); try { return hataCevir(m); } catch (e) { return m; } }
  function konu(k) { return (S.v && S.v.konular && S.v.konular[k]) || k; }
  function bakanlik(kod) { return ((S.v && S.v.bakanliklar) || []).filter(function (b) { return b.kod === kod; })[0] || null; }
  function bakAd(kod) { var b = bakanlik(kod); return b ? b.ad : 'Bakanlık'; }
  function yetkililer() { return ((S.v && S.v.bakanliklar) || []).filter(function (b) { return b.yetkili; }); }
  // Başkan bu bakanlığa neden başvuramaz? (boş = başvurabilir)
  function bakNeden(b) { return b.bekliyor ? 'başvurun bekliyor' : b.hazir && new Date(b.hazir).getTime() > an() ? tarihSaat(b.hazir) + ' sonrası' : ''; }
  function kv(k, d) { return '<div class="kv"><span class="k">' + k + '</span><span class="v">' + d + '</span></div>'; }
  function milyon(n) { return Math.floor(Number(n || 0) * 1000 + 1e-6); }

  function stil() {
    if (document.getElementById('byStil')) return;
    var s = document.createElement('style'); s.id = 'byStil';
    s.textContent = [
      '.by-k .btn{min-height:48px}.by-k p{line-height:1.5;overflow-wrap:anywhere}',
      '.by-t{padding:14px 0;border-top:1px solid var(--line,rgba(255,255,255,.12))}.by-t:first-of-type{border-top:0}',
      '.by-t b{font-size:16px}.by-t small{display:block;font-size:14px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:3px;overflow-wrap:anywhere}',
      '.by-t .btn{margin-top:10px}',
      '.by-f label{display:block;font-size:15px;font-weight:700;margin:14px 0 6px}',
      '.by-f select,.by-f input,.by-f textarea{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:48px;padding:11px 12px;font:inherit;font-size:16px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.22));background:var(--panel2,#1b2247);color:var(--txt,#fff);color-scheme:dark}',
      '.by-f option{background:#1b2247;color:#fff}.by-f .btn{min-height:48px;margin-top:12px}',
      '#byMasaYer .by-ac{display:block;width:100%;box-sizing:border-box;text-align:left;min-height:56px;padding:13px 14px;margin:14px 0;border-radius:16px;border:1px solid var(--line2,rgba(255,255,255,.14));background:var(--panel,#151b3a);color:var(--txt,#fff);font:inherit}',
      '#byMasaYer .by-ac b{display:block;font-size:16px}#byMasaYer .by-ac small{display:block;font-size:14px;line-height:1.4;color:var(--mut,#9aa6cc);margin-top:3px}'
    ].join('\n');
    document.head.appendChild(s);
  }

  async function cek(taze) {
    if (!taze && S.v && Date.now() - S.zaman < 20000) return S.v;
    var v = await API.rpc('belediye_yardim_panel', {});
    if (v && v.konular) { S.v = v; S.zaman = Date.now(); }
    return v;
  }

  /* ---------------------------------------------------------------- ekran */
  function payHtml(v) {
    var b = v.baskan;
    return '<div class="kart by-k"><h2>Vergi payı (kendiliğinden)</h2><p class="alt">Hazine, vergi gelirlerinden belediyelerin payını her gece İller Bankası üzerinden gönderir. Kimsenin onayı gerekmez.</p>' +
      kv('Kanundaki oran', '%' + Number(v.pay.oran).toLocaleString('tr-TR')) + kv('Bütün belediyelere günlük', para(v.pay.gunluk)) +
      (b ? kv(esc(b.il) + ' payı (günlük, yaklaşık)', para(b.pay_gunluk)) : '') + '<p class="kucuk">Oranı Meclis değiştirir: Belediyelere Vergi Payı yasası.</p></div>';
  }
  function talepHtml(x) {
    return '<div class="by-t"><b>' + para(x.onaylanan != null ? x.onaylanan : x.tutar) + ' · ' + esc(x.talepli === false ? 'Bakanlık gönderdi' : DURUM[x.durum] || x.durum) + '</b>' +
      '<small>' + (x.bakanlik ? esc(x.bakanlik) + ' · ' : '') + esc(konu(x.konu)) + (x.durum === 'kismi' ? ' · istenen ' + para(x.tutar) : '') + ' · ' + tarihSaat(x.olusturma) + '</small>' +
      (x.gerekce ? '<small>' + esc(x.gerekce) + '</small>' : '') + (x.karar_notu ? '<small>Bakanlığın notu: ' + esc(x.karar_notu) + '</small>' : '') +
      (x.durum === 'bekliyor' ? '<small>Son karar zamanı: ' + tarihSaat(x.son) + '</small><button type="button" class="btn ikinci" data-by="geri" data-id="' + Number(x.id) + '">Başvuruyu geri çek</button>' : '') + '</div>';
  }
  function baskanHtml(v) {
    var b = v.baskan, bek = (b.talepler || []).filter(function (x) { return x.durum === 'bekliyor'; }).length;
    var acik = (v.bakanliklar || []).filter(function (x) { return !bakNeden(x); });
    var neden = v.kilit ? v.kilit : bek >= 3 ? 'Aynı anda en çok 3 bakanlıkta bekleyen başvurun olabilir.'
      : Number(b.kalan) < 0.001 ? (Number(b.kasa) >= Number(b.kasa_tavan) ? 'Kasada 60 günlük gelirden fazla para var; ödenek, ihtiyacı olan belediyelere ayrılır.' : 'Bu haftaki ödenek sınırın doldu.')
      : !acik.length ? 'Şu an başvurabileceğin bakanlık yok.' : '';
    return '<div class="kart by-k"><h2>Bakanlıklardan ödenek iste</h2><p class="alt">Yol için Ulaştırma, okul çevresi için Millî Eğitim, sağlık merkezi için Sağlık Bakanlığı… Bakanlığı ve konuyu seç, gerekçeni yaz. Kararı o bakan verir; para doğrudan belediye kasasına girer.</p>' +
      kv('Belediye kasası', para(b.kasa)) + kv('7 günlük sınır (bütün bakanlıklar)', para(b.haftalik)) + kv('Son 7 günde alınan', para(b.alinan)) + kv('Şu an istenebilecek', para(b.kalan)) + kv('Bekleyen başvuru', bek + ' / 3') +
      (neden ? '<p class="alt">' + esc(neden) + '</p>' : '<button type="button" class="btn altin" data-by="iste">Ödenek başvurusu yap</button>') + '</div>' +
      ((b.talepler || []).length ? '<div class="kart by-k"><h2>Başvurular ve aktarımlar</h2>' + b.talepler.map(talepHtml).join('') + '</div>' : '');
  }
  function bakanHtml(v) {
    var y = yetkililer(), cok = y.length > 1;
    return '<div class="kart by-k"><h2>Karar bekleyen başvurular</h2>' + (cok ? '<p class="alt">Bütün bakanlıklara gelen başvurular. Kararı normalde ilgili bakan verir; sen de verebilirsin.</p>' : y[0] ? kv(esc(y[0].ad) + ' kasası', para(y[0].kasa)) : '') + (v.kilit ? '<p class="alt">' + esc(v.kilit) + '</p>' : '') +
      ((v.bekleyen || []).map(function (x) {
        return '<div class="by-t"><b>' + esc(x.il) + ' · ' + para(x.tutar) + '</b><small>' + (cok ? esc(bakAd(x.bakanlik_kod)) + ' · ' : '') + esc(konu(x.konu)) + ' · Başkan ' + esc(x.baskan) + '</small><small>' + esc(x.gerekce) + '</small>' +
          '<small>Belediye kasası ' + para(x.sinir.kasa) + ' · son karar ' + tarihSaat(x.son) + '</small>' +
          (v.kilit ? '' : '<button type="button" class="btn altin" data-by="kabul" data-id="' + Number(x.id) + '">Kabul et</button>') +
          '<button type="button" class="btn ikinci" data-by="red" data-id="' + Number(x.id) + '">Reddet</button></div>';
      }).join('') || '<p class="alt">Bekleyen başvuru yok.</p>') +
      (v.kilit ? '' : '<button type="button" class="btn ikinci" style="margin-top:12px" data-by="gonder">Başvuru beklemeden ödenek gönder</button>') + '</div>';
  }
  function sonHtml(v) {
    return '<div class="kart by-k"><h2>Son aktarımlar</h2><p class="alt">Hangi belediyeye ne kadar verildiğini herkes görür.</p>' + ((v.son || []).map(function (x) {
      return '<div class="by-t"><b>' + esc(x.il) + ' · ' + para(x.tutar) + '</b><small>' + (x.bakanlik ? esc(x.bakanlik) + ' · ' : '') + esc(konu(x.konu)) + ' · ' + (x.veren ? 'Onaylayan ' + esc(x.veren) + ' · ' : '') + tarihSaat(x.zaman) + '</small></div>';
    }).join('') || '<p class="alt">Henüz bakanlık ödeneği aktarılmadı.</p>') + '</div>';
  }
  function ciz() {
    var v = S.v; stil();
    iskelet('Belediyelere bütçe', '<div id="byEkran">' + (v.yetkili ? bakanHtml(v) : '') + (v.baskan ? baskanHtml(v) : '') + payHtml(v) + sonHtml(v) + '</div>', { geri: true });
  }
  async function ekran() {
    if (typeof yukleniyor === 'function') yukleniyor('Belediyelere bütçe');
    var no = D._ekranNo;
    try { await cek(true); if (D._ekranNo === no) ciz(); }
    catch (err) { if (D._ekranNo === no) iskelet('Belediyelere bütçe', '<div class="kart">' + esc(hataYaz(err)) + '</div>', { geri: true }); }
  }
  function ac() { ekranAc(ekran); }

  /* ---------------------------------------------------------------- işlemler */
  async function gonder(fn, a, mesaj, dugme) {
    if (S.mesgul) return; S.mesgul = true; if (dugme) dugme.disabled = true;
    try {
      S.v = await API.rpc(fn, a); S.zaman = Date.now(); modalKapat(); toast(mesaj);
      if (document.getElementById('byEkran')) ciz();
    } catch (err) { toast(hataYaz(err), true); if (dugme) dugme.disabled = false; }
    finally { S.mesgul = false; }
  }
  function konuOps(kod) { var b = bakanlik(kod); return ((b && b.konular) || []).map(function (k) { return '<option value="' + esc(k) + '">' + esc(konu(k)) + '</option>'; }).join(''); }
  // Bakanlık + konu seçimi; tek bakanlık varsa bakanlık sorulmaz.
  function bakSec(l, ek) {
    return (l.length > 1 ? '<label for="byBak">Hangi bakanlık?</label><select id="byBak">' + l.map(function (b) { return '<option value="' + esc(b.kod) + '">' + esc(b.ad) + (ek ? ek(b) : '') + '</option>'; }).join('') + '</select>' : '') +
      '<label for="byKonu">Ne için?</label><select id="byKonu">' + konuOps(l[0].kod) + '</select>';
  }
  function bakBagla(l) { var e = document.getElementById('byBak'); if (e) e.onchange = function () { document.getElementById('byKonu').innerHTML = konuOps(e.value); }; }
  function secili(l) { var e = document.getElementById('byBak'); return e ? bakanlik(e.value) : l[0]; }
  function tutarAl(ust) {
    var t = Number(document.getElementById('byTutar').value);
    if (!(t >= 1) || t > ust) { toast(ust < 1 ? 'Bu belediyeye şu an yardım aktarılamaz.' : 'Tutar 1 ile ' + ust.toLocaleString('tr-TR') + ' milyon ₺ arasında olmalı.', true); return null; }
    return Math.round(t) / 1000;
  }
  function tutarKutu(ust, deger) { return '<label for="byTutar">Tutar (milyon ₺)</label><input id="byTutar" type="number" inputmode="numeric" min="1" step="1" max="' + ust + '" value="' + deger + '">'; }
  function form(baslik, alt, ic, dugme, cb) {
    stil();
    var m = modal('<div class="by-f"><h3 style="font-size:19px;font-weight:800">' + baslik + '</h3><p class="alt" style="margin-top:6px">' + alt + '</p>' + ic +
      '<button type="button" class="btn altin" id="byTamam">' + dugme + '</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    m.querySelector('#byTamam').onclick = function (ev) { cb(ev.currentTarget); };
  }
  function deger(id) { return (document.getElementById(id).value || '').trim(); }

  function isteAc() {
    var ust = milyon(S.v.baskan.kalan), l = S.v.bakanliklar.filter(function (b) { return !bakNeden(b); }); if (!l.length) return;
    form('Bakanlıktan ödenek iste', 'En çok ' + para(S.v.baskan.kalan) + ' isteyebilirsin. Karar 96 saat içinde verilir.',
      bakSec(l) + tutarKutu(ust, ust) + '<label for="byGerekce">Gerekçe</label><textarea id="byGerekce" rows="4" maxlength="1000" placeholder="Ne yapılacak, neden gerekli?"></textarea>', 'Başvuruyu gönder', function (d) {
        var t = tutarAl(ust), g = deger('byGerekce'); if (t == null) return;
        if (g.length < 30) return toast('Gerekçe en az 30 karakter olmalı.', true);
        gonder('belediye_yardim_iste', { p_konu: deger('byKonu'), p_tutar: t, p_gerekce: g, p_bakanlik: secili(l).kod }, 'Başvurun bakanlığa gitti.', d);
      });
    bakBagla(l);
  }
  function kararAc(id, kabul) {
    var x = (S.v.bekleyen || []).filter(function (y) { return Number(y.id) === id; })[0]; if (!x) return;
    var not = '<label for="byNot">' + (kabul ? 'Not (isteğe bağlı)' : 'Ret gerekçesi (isteğe bağlı)') + '</label><textarea id="byNot" rows="2" maxlength="400"></textarea>';
    if (!kabul) return form(esc(x.il) + ' · başvuruyu reddet', 'Belediye başkanı notunu bildirimde görür.', not, 'Reddet', function (d) {
      gonder('belediye_yardim_karar', { p_id: id, p_kabul: false, p_tutar: null, p_not: deger('byNot') || null }, 'Başvuru reddedildi.', d);
    });
    var ust = Math.min(milyon(x.tutar), milyon(x.sinir.kalan), milyon((bakanlik(x.bakanlik_kod) || {}).kasa));
    form(esc(x.il) + ' Belediyesine ödenek', 'İstenen ' + para(x.tutar) + '. Şu an en çok ' + para(ust / 1000) + ' aktarılabilir. Para ' + esc(bakAd(x.bakanlik_kod)) + ' kasasından çıkar ve herkese açık listede görünür.',
      tutarKutu(ust, ust) + not, 'Parayı aktar', function (d) {
        var t = tutarAl(ust); if (t == null) return;
        gonder('belediye_yardim_karar', { p_id: id, p_kabul: true, p_tutar: t, p_not: deger('byNot') || null }, 'Ödenek belediye kasasına aktarıldı.', d);
      });
  }
  function gonderAc() {
    var l = (S.v.iller || []).filter(function (x) { return milyon(x.kalan) >= 1; }), y = yetkililer().filter(function (b) { return milyon(b.kasa) >= 1; });
    if (!y.length) return toast('Bakanlık kasasında para yok.', true);
    if (!l.length) return toast('Şu an yardım alabilecek belediye yok.', true);
    var ustu = function () { var x = l[document.getElementById('byIl').selectedIndex]; return Math.min(milyon(x.kalan), milyon(secili(y).kasa)); };
    form('Belediyeye ödenek gönder', 'Kasası gelirine göre en zayıf belediyeler üstte. Para bakanlık kasasından çıkar ve herkese açık listede görünür.',
      '<label for="byIl">Belediye</label><select id="byIl">' + l.map(function (x) { return '<option value="' + Number(x.il_id) + '">' + esc(x.il) + ' · kasa ' + para(x.kasa) + ' · en çok ' + para(x.kalan) + '</option>'; }).join('') + '</select>' +
      bakSec(y, function (b) { return ' · kasa ' + para(b.kasa); }) + tutarKutu(3000, Math.min(50, milyon(l[0].kalan), milyon(y[0].kasa))) + '<label for="byNot">Not (isteğe bağlı)</label><textarea id="byNot" rows="2" maxlength="400"></textarea>', 'Parayı aktar', function (d) {
        var t = tutarAl(ustu()); if (t == null) return;
        gonder('belediye_yardim_gonder', { p_il: Number(deger('byIl')), p_konu: deger('byKonu'), p_tutar: t, p_not: deger('byNot') || null, p_bakanlik: secili(y).kod }, 'Ödenek belediye kasasına aktarıldı.', d);
      });
    bakBagla(y);
  }
  document.addEventListener('click', async function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest('#byEkran [data-by]'); if (!b || !S.v) return;
    var k = b.getAttribute('data-by'), id = Number(b.getAttribute('data-id'));
    if (k === 'iste') isteAc(); else if (k === 'gonder') gonderAc(); else if (k === 'kabul') kararAc(id, true); else if (k === 'red') kararAc(id, false);
    else if (k === 'geri' && await onayla('Başvuruyu geri çek', 'Yeni başvuruyu 6 saat sonra yapabilirsin.', 'Geri çek', true)) gonder('belediye_yardim_geri_cek', { p_id: id }, 'Başvuru geri çekildi.');
  });

  /* ---------------------------------------------------------------- bakanlık masası girişi */
  async function masaDoldur(kod, ad) {
    try {
      var v = await cek(false), yer = document.getElementById('byMasaYer'), b = bakanlik(kod);
      if (!yer || yer.getAttribute('data-kod') !== String(kod) || !v || !b) return;
      var n = (v.bekleyen || []).filter(function (x) { return x.bakanlik_kod === kod; }).length; stil();
      yer.innerHTML = '<button type="button" class="by-ac" onclick="belediyeYardimAc()"><b>Belediyelere yardım</b><small>' +
        (b.yetkili ? (n ? n + ' belediye başvurusu kararını bekliyor' : 'Bekleyen başvuru yok · istediğin belediyeye ödenek gönderebilirsin') : 'Hangi belediyeye ne kadar aktarıldı?') + '</small></button>';
    } catch (e) { /* sunucu yoksa giriş görünmez */ }
  }

  window.belediyeYardimAc = ac;
  window.SO_BELEDIYE_YARDIM = { masaDoldur: masaDoldur };
})();
