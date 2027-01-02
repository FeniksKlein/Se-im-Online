// 22.12.2026 · Şirket Masası arayüz testi. Ağ yok; sahte RPC; kurgusal veri; 390 ve 320 px.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sirket_masasi_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message + ' ' + String(e.stack).split('\n').slice(0, 3).join(' | ')));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_SIRKET_MASASI);
      await page.evaluate(() => {
        const G = (g) => new Date(Date.now() - g * 864e5).toISOString();
        window.calls = [];
        window.SIRKETLER = [
          { id: 1, ad: 'Ege Zeytin Tarım Ürünleri Sanayi ve Ticaret', sektor: 'tarim', sektor_ad: 'Tarım ve Hayvancılık', il: 'İzmir', pay: 100, tek_ortak: true, halka_acik: false, yonetici: true, kasa: 412600, sermaye: 500000, kurulus: G(40), durum: 'karda', konkordato_bitis: null, haftalik_net: 41200, gunluk_net: 5885, dagitilabilir: 180000, kar_kasada: true, kredi_borc: 0, calisan: 2, subeler: [{ id: 11, il: 'Manisa', acilis: G(30), net: 4200 }] },
          { id: 2, ad: 'Demir Yapı Market', sektor: 'yapi_market', sektor_ad: 'Yapı Market', il: 'Ankara', pay: 60, tek_ortak: false, halka_acik: false, yonetici: true, kasa: 96300, sermaye: 300000, kurulus: G(35), durum: 'stok', konkordato_bitis: null, haftalik_net: 9400, gunluk_net: 1342, dagitilabilir: 0, kar_kasada: false, kredi_borc: 12000, calisan: 0, subeler: [{ id: 21, il: 'Konya', acilis: G(28), net: 4200 }, { id: 22, il: 'Eskişehir', acilis: G(25), net: -900 }, { id: 23, il: 'Kahramanmaraş', acilis: G(3), net: -400 }] },
          { id: 3, ad: 'Kuzey Lojistik', sektor: 'lojistik', sektor_ad: 'Kargo ve Lojistik', il: 'Samsun', pay: 30, tek_ortak: false, halka_acik: true, yonetici: false, kasa: 38900, sermaye: 250000, kurulus: G(20), durum: 'zararda', konkordato_bitis: null, haftalik_net: -11800, gunluk_net: -1685, dagitilabilir: null, kar_kasada: false, kredi_borc: 0, calisan: 1, subeler: [] }
        ];
        const k = (v) => JSON.parse(JSON.stringify(v));
        const ONIZLE = (id) => {
          const s = SIRKETLER.find(x => x.id === id);
          if (id === 2) return { id, ad: s.ad, pay: 60, yol: 'oylama', engel: true, onerge: null, yaklasik: false, benim_tutar: 0, hesap: { kasa: 96300, stok: 0, arsa: 0, tasinmaz: 0, sube: 60000, kredi: 190000, ham: -33700, havuz: 0 },
            kontrol: [{ tur: 'engel', kod: 'borc', metin: 'Borç, kasa ve satılabilir varlıklardan 33.700 ₺ fazla. Önce borcu öde ya da kasaya para koy.' }, { tur: 'bilgi', kod: 'yol', metin: 'Payın %60: ortaklara 24 saatlik oylama açılır.' }] };
          return { id, ad: s.ad, pay: 100, yol: 'hemen', engel: false, onerge: null, yaklasik: false, benim_tutar: 468900, hesap: { kasa: 412600, stok: 28400, arsa: 0, tasinmaz: 0, sube: 39900, kredi: 12000, ham: 468900, havuz: 468900 },
            kontrol: [{ tur: 'tamam', kod: 'yol', metin: 'Tek sahibi sensin: oylama gerekmez, hemen kapanır.' }, { tur: 'bilgi', kod: 'kredi', metin: 'Kalan yatırım kredisi borcu (12.000 ₺) dağıtımdan önce düşülür.' }, { tur: 'bilgi', kod: 'sube', metin: '1 şube de kapanır: depozito tam, donanım yarı fiyatına paraya çevrilir.' }, { tur: 'bilgi', kod: 'calisan', metin: '2 çalışanın sözleşmesi sona erer.' }, { tur: 'bilgi', kod: 'koruma', metin: 'Şirket hakkın boşalır. 30 gün içinde kuracağın yeni şirkette 7 günlük kuruluş koruması uygulanmaz.' }] };
        };
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'sirket_masasi') return { sirketler: k(SIRKETLER), hak: { hak: 4, statu: 3, kullanilan: 2, sonraki_ad: 'Kanaat Önderi', sonraki_hak: 5 },
            dukkanlar: window.DUKKAN_YOK ? [] : [{ id: 7, tur: 'kuyumcu', ad: 'Kemeraltı Altın', il: 'İzmir', kasa: 54000 }],
            onergeler: [{ id: 91, sirket_id: 3, sirket: 'Kuzey Lojistik', baslik: '25.000 ₺ temettü dağıtılması', bit: G(-1) }], zaman: G(0) };
          if (ad === 'sirket_kapat_onizle') return ONIZLE(a.p_sirket);
          if (ad === 'genel_kurul_ac') { SIRKETLER = SIRKETLER.filter(s => s.id !== a.p_sirket); return { id: 5, durum: 'kabul' }; }
          if (ad === 'sirket_toplu') {
            const sec = SIRKETLER.filter(s => a.p_sirketler.includes(s.id));
            if (a.p_eylem === 'kar') return { eylem: 'kar', onay: a.p_onay, toplam: 180000, adet: 1, satirlar: sec.map(s => s.id === 1 ? { id: 1, ad: s.ad, durum: a.p_onay ? 'tamam' : 'yapilacak', tutar: 180000, metin: '180.000 ₺ ' + (a.p_onay ? 'dağıtıldı; payına 180.000 ₺ düştü.' : 'dağıtılır; payına 180.000 ₺ düşer.') } : { id: s.id, ad: s.ad, durum: 'atla', metin: 'Dağıtılabilir kâr yok (sermaye ve borçlar dağıtılamaz).' }) };
            if (a.p_eylem === 'para') return { eylem: 'para', onay: a.p_onay, toplam: a.p_tutar * sec.length, adet: sec.length, satirlar: sec.map(s => ({ id: s.id, ad: s.ad, durum: a.p_onay ? 'tamam' : 'yapilacak', tutar: a.p_tutar, metin: 'Kasaya ' + a.p_tutar.toLocaleString('tr-TR') + ' ₺ ' + (a.p_onay ? 'kondu.' : 'konur.') })) };
            return { eylem: 'sube_zarar', onay: a.p_onay, toplam: 34200, adet: 1, satirlar: sec.map(s => s.id === 2 ? { id: 2, ad: s.ad, durum: a.p_onay ? 'tamam' : 'yapilacak', tutar: 34200, adet: 1, metin: 'Eskişehir (haftada 900 ₺ zarar) → kasaya 34.200 ₺' } : { id: s.id, ad: s.ad, durum: 'atla', metin: 'Zarar eden olgun şube yok.' }) };
          }
          if (ad === 'sirket_sube_kapat') return a.p_onay ? { tamam: true, il: 'Eskişehir', net: 34200, kasa: 130500, kredi_kalan: 0 } : { onizleme: true, id: a.p_sube, il: 'Eskişehir', depozito_iade: 18000, donanim_satis: 22500, personel_tazminati: 6300, net: 34200, kasa: 96300, kredi_kalan: 4000, haftalik_katki: -900 };
          if (ad === 'meslek_dukkan_kapat') { window.DUKKAN_YOK = true; return { toplam: 816700 }; }
          if (ad === 'sirket_kar_birikim_ayarla') { SIRKETLER.find(x => x.id === a.p_sirket).kar_kasada = a.p_kasada; return { kar_kasada: a.p_kasada }; }
          if (ad === 'sirket_kar_payi') return { tamam: true, dagitilan: a.p_tutar };
          if (ad === 'yatirim_kasam') return { nakit: 125000, yatirim_degeri: 764100, varliklar: [
            { ad: 'Gram altın', aciklama: 'Çarşı', miktar: 85, fiyat: 6420, deger: 545700, maliyet: 533400, kar: 12300, kaynak: 'carsi', sinif: 'altin', kod: 'ALTIN', islem_acik: true },
            { ad: 'Anadolu Enerji Üretim ve Dağıtım Anonim Şirketi', aciklama: 'Borsa', miktar: 2.5, fiyat: 87360, deger: 218400, maliyet: 222500, kar: -4100, kaynak: 'sirket', sinif: 'hisse', sirket_id: 44, islem_acik: true }] };
          if (ad === 'tesis_durum') return { tesislerim: [{ id: 5, ad: 'Güneş Enerjisi Tarlası', il: 'Konya', gunluk: 3100, kasa: 9300, sokum: 486000 }] };
          if (ad === 'tesis_islem') return { tamam: true };
          if (ad === 'kart_panel') return { kartlar: window.KART_KAPALI ? [{ id: 2, banka: 'Marmara Bank', son_dort: '7741', durum: 'aktif', limit: 30000, kullanilabilir: 26520, borc: 3480, ekstreler: [] }] : [
            { id: 1, banka: 'Anadolu Bankası', son_dort: '4417', durum: 'aktif', limit: 50000, kullanilabilir: 50000, borc: 0, ekstreler: [] },
            { id: 2, banka: 'Marmara Bank', son_dort: '7741', durum: 'aktif', limit: 30000, kullanilabilir: 26520, borc: 3480, ekstreler: [] }] };
          if (ad === 'kart_iptal') { window.KART_KAPALI = true; return { ok: true, durum: 'iptal' }; }
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 0 } };
          return null;
        } };
        window.yatirimTesisleriAcik = () => true;
        window.sirketTekSirketEkrani = (id, sekme) => { window.SON_BOLUM = [id, sekme]; iskelet('Eski panel', '<div id="eskiPanel">eski ' + sekme + '</div>', { geri: true }); };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'ben', il_id: 35, il_ad: 'İzmir', parti: null, makamlar: [], cuzdan: { para: 125000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 };
      });
      const foto = async (ad) => { if (shot) { await page.waitForTimeout(350); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${w}_${ad}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => {
        const t = await page.evaluate(() => { const ic = document.querySelector('#modal .modal') || document.getElementById('icerik') || document.body; return Math.max(document.documentElement.scrollWidth - window.innerWidth, ic.scrollWidth - ic.clientWidth); });
        assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`);
        const kucuk = await page.evaluate(() => [...document.querySelectorAll('.smz-b, .smz-sec, .smz-seg button, .smz-hiz button, .smz-liste button, button.smz-k')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 43.5).map(b => b.textContent.trim().slice(0, 30) + ':' + Math.round(b.getBoundingClientRect().height)));
        assert.deepEqual(kucuk, [], `${ad} ${w}px 44 px'den kısa düğme`);
      };
      const metin = (sel) => page.locator(sel).innerText();

      // 1) Masa
      await page.evaluate(() => { D.sekme = 'ekonomi'; D.yigin = []; sirketMasasiAc(); });
      await page.waitForSelector('#smzKap .smz-ozet');
      let t = await metin('#smzKap');
      for (const x of ['Toplam kasa', '547.800 ₺', 'Payına düşen günlük net', '+6.185 ₺', '2 / 4', 'Sıradaki işlerin', 'Satacak mal kalmadı', 'Haftada yaklaşık 11.800 ₺ zarar', 'Eskişehir şubesi zarar ediyor', '180.000 ₺ dağıtılabilir kâr', 'Oyunu bekleyen önerge', 'Kârda', 'Stok yok', 'Zararda', 'payın %30', 'Toplu işlem', '+ Yeni şirket kur', 'Ortaklık ve davetler'])
        assert.ok(t.includes(x), `${w}: masada "${x}" yok`);
      assert.ok(!t.includes('Kahramanmaraş şubesi zarar'), 'kuruluş dönemindeki şube zararda sayılmamalı');
      await tasma('masa'); await foto('1_masa');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 99999)); await foto('1b_masa_alt');

      // 2) Şube / Dükkân: şube kapat + dükkân kapat
      await page.click('.smz-seg button:nth-child(2)'); await page.waitForSelector('#smzGovde .smz-k');
      t = await metin('#smzGovde');
      for (const x of ['Eskişehir şubesi', 'hâlâ zarar ediyor', 'kuruluş döneminde', 'Kemeraltı Altın', 'Dükkânı kapat']) assert.ok(t.includes(x), `${w}: şube sekmesinde "${x}" yok`);
      await tasma('sube'); await foto('2_sube');
      await page.click('text=Şubeyi kapat >> nth=2'); await page.waitForSelector('#modal #evet');
      t = await metin('#modal'); assert.match(t, /Kira depozitosu iadesi: 18\.000 ₺/); assert.match(t, /4\.000 ₺ borcu kapanmaz/);
      await tasma('sube_onay'); await foto('2b_sube_onay');
      await page.click('#modal #evet'); await page.waitForFunction(() => calls.some(c => c.ad === 'sirket_sube_kapat' && c.args.p_onay === true));
      let c = await son('sirket_sube_kapat'); assert.equal(c.args.p_sirket, 2); assert.equal(c.args.p_sube, 22);
      await page.waitForSelector('#smzGovde .smz-k');
      await page.click('text=Dükkânı kapat'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'meslek_dukkan_kapat')); c = await son('meslek_dukkan_kapat'); assert.equal(c.args.p_dukkan, 7);
      await page.waitForFunction(() => !document.getElementById('smzGovde').innerText.includes('Kemeraltı'));

      // 3) Yatırım
      await page.click('.smz-seg button:nth-child(3)'); await page.waitForSelector('#smzGovde .smz-k');
      t = await metin('#smzGovde');
      for (const x of ['Yatırımların değeri', '764.100 ₺', 'Gram altın', '85 gram', '+12.300 ₺ kârda', '−4.100 ₺ zararda', 'Güneş Enerjisi Tarlası', 'Sök ve devlete sat (486.000 ₺)', 'Vadeli hesaplarım']) assert.ok(t.includes(x), `${w}: yatırım sekmesinde "${x}" yok`);
      await tasma('yatirim'); await foto('3_yatirim');
      await page.click('text=Sök ve devlete sat'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'tesis_islem')); c = await son('tesis_islem'); assert.equal(c.args.p_islem, 'sok'); assert.equal(c.args.p_veri.tesis, 5);

      // 4) Kartlar: borçsuz kapanır, borçlu kapanmaz
      await page.click('.smz-seg button:nth-child(4)'); await page.waitForSelector('#smzGovde .smz-k');
      t = await metin('#smzGovde');
      for (const x of ['Anadolu Bankası', 'borç yok', 'Kartı kapat', 'Marmara Bank', 'borç var', 'Borcu öde', 'kart kapatılamaz']) assert.ok(t.includes(x), `${w}: kart sekmesinde "${x}" yok`);
      assert.equal(await page.locator('#smzGovde button.smz-b:has-text("Kartı kapat")').count(), 1, 'yalnız borçsuz kartta kapat düğmesi olmalı');
      await tasma('kart'); await foto('4_kart');
      await page.click('#smzGovde button.smz-b:has-text("Kartı kapat")'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'kart_iptal')); c = await son('kart_iptal'); assert.equal(c.args.p_kart, 1);
      await page.waitForFunction(() => !document.getElementById('smzGovde').innerText.includes('Anadolu Bankası'));

      // 5) Tek şirket
      await page.click('.smz-seg button:nth-child(1)'); await page.waitForSelector('#smzGovde button.smz-k');
      await page.click('#smzGovde button.smz-k >> nth=0'); await page.waitForSelector('#smzSirket .smz-oneri');
      t = await metin('#smzSirket');
      for (const x of ['Şimdi ne yapmalıyım?', '180.000 ₺ dağıtılabilir kâr', 'Kâr payını çek', 'Hızlı işlemler', 'Para koy', 'Tüm bölümler', 'Kasa ve sermaye', 'Finans raporu', 'Şirketi kapat']) assert.ok(t.includes(x), `${w}: şirket ekranında "${x}" yok`);
      await tasma('sirket'); await foto('5_sirket');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 99999)); await foto('5b_sirket_alt');
      // kâr çek
      await page.click('.smz-oneri .smz-b'); await page.waitForSelector('#smzKarT'); await tasma('kar'); await foto('5c_kar');
      await page.fill('#smzKarT', '50000'); await page.click('#smzKarB');
      await page.waitForFunction(() => calls.some(c => c.ad === 'sirket_kar_payi')); c = await son('sirket_kar_payi'); assert.equal(c.args.p_sirket, 1); assert.equal(c.args.p_tutar, 50000);
      // kâr payı tercihi (02.01.2027): şirket ekranında görünür, değişince satır yenilenir
      assert.match(t, /Kâr payım nereye gelsin\?/); assert.match(t, /Şu an şirket kasasında birikiyor/);
      await page.click('#smzSirket >> text=Kâr payım nereye gelsin?'); await page.waitForSelector('#modal [data-kasada]');
      assert.equal(await page.locator('#modal [data-kasada="1"]').getAttribute('aria-pressed'), 'true');
      await tasma('kar_tercih'); await foto('5d_kar_tercih');
      await page.click('#modal [data-kasada="0"]');
      await page.waitForFunction(() => document.getElementById('smzSirket').innerText.includes('Şu an şahsi cüzdanına geliyor'));
      c = await son('sirket_kar_birikim_ayarla'); assert.deepEqual(c.args, { p_sirket: 1, p_kasada: false });
      // eski sekmeye geçiş
      await page.click('.smz-hiz button >> nth=0'); await page.waitForSelector('#eskiPanel');
      assert.deepEqual(await page.evaluate(() => SON_BOLUM), [1, 'para']);
      await page.evaluate(() => geriGit()); await page.waitForSelector('#smzSirket .smz-oneri');

      // 6) Şirketi kapat: 3 adım
      await page.click('#smzSirket >> text=Şirketi kapat'); await page.waitForSelector('#smzIleri');
      t = await metin('#modal'); assert.match(t, /Tek sahibi sensin/); assert.match(t, /1\. Kontrol/);
      await tasma('kapat1'); await foto('6_kapat1');
      await page.click('#smzIleri'); await page.waitForSelector('#modal .smz-kv.top');
      t = await metin('#modal'); for (const x of ['Şirket kasası', '+412.600 ₺', '−12.000 ₺', 'Ortaklara dağıtılacak', '468.900 ₺']) assert.ok(t.includes(x), `${w}: hesapta "${x}" yok`);
      await tasma('kapat2'); await foto('6b_kapat2');
      await page.click('#smzIleri'); await page.waitForSelector('#smzSon');
      assert.ok(await page.locator('#smzSon').isDisabled(), 'onay kutusu işaretlenmeden kapatma düğmesi açık olmamalı');
      await page.click('#smzAnladim'); await tasma('kapat3'); await foto('6c_kapat3');
      await page.click('#smzSon');
      await page.waitForFunction(() => calls.some(c => c.ad === 'genel_kurul_ac')); c = await son('genel_kurul_ac'); assert.equal(c.args.p_sirket, 1); assert.equal(c.args.p_tur, 'tasfiye');
      await page.waitForSelector('#smzKap .smz-ozet');
      await page.waitForFunction(() => !document.getElementById('smzKap').innerText.includes('Ege Zeytin'));

      // 6b) Borçlu şirket kapatılamaz
      await page.evaluate(() => smzKapatAc(2)); await page.waitForSelector('#modal .smz-is');
      t = await metin('#modal'); assert.match(t, /33\.700 ₺ fazla/); assert.match(t, /Kasaya para koy/);
      assert.equal(await page.locator('#smzIleri').count(), 0, 'engel varken devam düğmesi olmamalı');
      await tasma('kapat_engel'); await foto('6d_kapat_engel');
      await page.evaluate(() => modalKapat());

      // 7) Toplu işlem
      await page.evaluate(() => smzTopluAc()); await page.waitForSelector('#smzTopluOn');
      t = await metin('#smzToplu'); for (const x of ['1. Hangi şirketler?', '2. Ne yapılsın?', 'Dağıtılabilir kârı çek', 'Her şirkete para koy', 'Zarar eden şubeleri kapat', 'hiçbir şey yapmaz']) assert.ok(t.includes(x), `${w}: toplu ekranda "${x}" yok`);
      await tasma('toplu'); await foto('7_toplu');
      await page.click('[data-eylem="para"]'); await page.waitForSelector('#smzTopluT'); await page.fill('#smzTopluT', '50000');
      await page.click('[data-sec="3"]');
      await page.click('#smzTopluOn'); await page.waitForSelector('#smzTopluOnay');
      c = await son('sirket_toplu'); assert.equal(c.args.p_eylem, 'para'); assert.equal(c.args.p_tutar, 50000); assert.equal(c.args.p_onay, false); assert.deepEqual(c.args.p_sirketler, [2, 3]);
      t = await metin('#smzToplu'); assert.match(t, /henüz hiçbir şey yapılmadı/); assert.match(t, /Cüzdanından toplam 100\.000 ₺ çıkacak/);
      await tasma('toplu_oniz'); await foto('7b_toplu_onizleme');
      await page.click('#smzTopluOnay'); await page.waitForSelector('#smzToplu >> text=Masaya dön');
      c = await son('sirket_toplu'); assert.equal(c.args.p_onay, true);
      t = await metin('#smzToplu'); assert.match(t, /Yapıldı/); assert.match(t, /çıktı/);
      await tasma('toplu_sonuc'); await foto('7c_toplu_sonuc');
      await page.click('#smzToplu >> text=Masaya dön'); await page.waitForSelector('#smzKap .smz-ozet');

      // 8) Eski girişler Masa'ya çıkar
      await page.evaluate(() => { D.yigin = []; ekranAc(sirketlerimMerkezi); }); await page.waitForSelector('#smzKap .smz-ozet');
      await page.evaluate(() => soMenuSirket(2)); await page.waitForSelector('#smzSirket .smz-oneri');
      t = await metin('#smzSirket'); assert.match(t, /Satacak malın kalmadı/);

      // 9) Birikmiş günlük kâr payı "Kâr çek" düğmesinden doğrudan çekilir (Destek #3539)
      await page.evaluate(() => { SIRKETLER.push({ id: 9, ad: 'Bozkır Holding', sektor: 'sanayi', sektor_ad: 'Sanayi', il: 'Şanlıurfa', pay: 40, tek_ortak: false, halka_acik: false, yonetici: true, kasa: 1678080, sermaye: 355000, kurulus: new Date(Date.now() - 30 * 864e5).toISOString(), durum: 'basabas', haftalik_net: 0, gunluk_net: 0, dagitilabilir: null, gunluk_hak: 1217601, kar_kasada: false, kredi_borc: 0, calisan: 0, subeler: [] }); smzYeniSirket; D.yigin = []; });
      await page.evaluate(() => { const d = Date.now; Date.now = () => d() + 36e5; ekranAc(sirketlerimMerkezi); });
      await page.waitForFunction(() => /1\.217\.601/.test(document.getElementById('smzKap') ? document.getElementById('smzKap').textContent : ''));
      await page.evaluate(() => smzKarCek(9)); await page.waitForSelector('#smzGunT');
      assert.equal(await page.inputValue('#smzGunT'), '1217601'); await tasma('gunluk_kar'); await foto('9_gunluk_kar');
      await page.click('#smzGunB'); await page.waitForFunction(() => calls.some(c => c.ad === 'eko_gunluk_kar_cek'));
      c = await son('eko_gunluk_kar_cek'); assert.deepEqual(c.args, { p_sirket: 9, p_tutar: 1217601 });
      await page.close();
    }
    assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join(' || '));
    console.log('sirket_masasi_arayuz TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
