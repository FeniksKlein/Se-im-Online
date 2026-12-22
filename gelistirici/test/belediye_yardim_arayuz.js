// 22.12.2026 · Belediyelere bütçe ekranı testi. Ağ yok; sahte RPC; 390 ve 320 px.
// node gelistirici/test/belediye_yardim_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_BELEDIYE_YARDIM);
      await page.evaluate(() => {
        const G = h => new Date(Date.now() + h * 36e5).toISOString();
        window.calls = []; window.rol = 'baskan';
        const T = { id: 5, konu: 'altyapi', tutar: 0.2, gerekce: 'Eski su şebekesi patladı, mahallelere su verilemiyor.', durum: 'bekliyor', talepli: true, olusturma: G(-1), son: G(95) };
        window.TALEP = [];
        const panel = () => {
          const v = { simdi: G(0), konular: { altyapi: 'Su, kanalizasyon ve altyapı', donusum: 'Kentsel dönüşüm ve yapı güvenliği', ulasim: 'Yol ve toplu ulaşım', saglik: 'Sağlık merkezi ve halk sağlığı' }, yetkili: rol !== 'baskan', kilit: null,
            bakanliklar: [{ kod: 'saglik', ad: 'Sağlık Bakanlığı', kasa: 8.4, bakan: 'A', yetkili: rol === 'cb', konular: ['saglik'], bekliyor: false, hazir: null },
              { kod: 'ulastirma', ad: 'Ulaştırma ve Altyapı Bakanlığı', kasa: 7.8, bakan: 'B', yetkili: rol === 'cb', konular: ['ulasim'], bekliyor: false, hazir: null },
              { kod: 'ek1', ad: 'Tarım, Orman, Çevre ve Şehircilik Bakanlığı', kasa: 3.93, bakan: 'Deniz Kaya', yetkili: rol !== 'baskan', konular: ['altyapi', 'donusum'], bekliyor: TALEP.length > 0, hazir: null }],
            bakanlik: { kod: 'ek1' }, pay: { oran: 5, gunluk: 1.32 },
            son: [{ id: 1, bakanlik: 'Tarım, Orman, Çevre ve Şehircilik Bakanlığı', il: 'Kahramanmaraş', konu: 'donusum', tutar: 0.35, veren: 'Deniz Kaya', zaman: G(-20) }] };
          if (rol === 'baskan') v.baskan = { il_id: 19, il: 'Çorum', kasa: 0.002, gunluk_gelir: 0.0439, haftalik: 0.439, alinan: 0, kasa_tavan: 2.634, kalan: 0.439, pay_gunluk: 0.0092, hazir: null, talepler: TALEP };
          if (rol !== 'baskan') { v.bekleyen = TALEP.filter(x => x.durum === 'bekliyor').map(x => ({ ...x, il: 'Çorum', bakanlik_kod: 'ek1', baskan: 'Mert Aydın', sinir: { kasa: 0.002, kalan: 0.439 } }));
            v.iller = [{ il_id: 19, il: 'Çorum', kasa: 0.002, kalan: 0.439, gunluk_gelir: 0.04 }, { il_id: 6, il: 'Ankara', kasa: 87, kalan: 0, gunluk_gelir: 0.26 }]; }
          return JSON.parse(JSON.stringify(v));
        };
        API = { rpc: async (ad, a) => {
          calls.push({ ad, a });
          if (ad === 'belediye_yardim_iste') TALEP = [{ ...T, tutar: a.p_tutar, konu: a.p_konu, gerekce: a.p_gerekce }];
          if (ad === 'belediye_yardim_karar') TALEP = [];
          if (/^belediye_yardim/.test(ad)) return panel();
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          return null;
        } };
        D.durum = { simdi: G(0), profil: { id: 'u1', kad: 'ben', il_id: 19, il_ad: 'Çorum', parti: null, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 }; D.sekme = 'devlet'; D.yigin = [];
      });
      const foto = async ad => { if (shot) { await page.waitForTimeout(300); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, w + '_' + ad + '.png') }); } };
      const olc = async ad => {
        const o = await page.evaluate(() => ({ t: Math.max(document.documentElement.scrollWidth - innerWidth, ...[...document.querySelectorAll('#byEkran *, .by-f *')].map(x => x.getBoundingClientRect().right - innerWidth)),
          k: [...document.querySelectorAll('#byEkran .btn, .by-f .btn, .by-f input, .by-f select, .by-f textarea')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 44).length,
          f: [...document.querySelectorAll('.by-f input, .by-f select, .by-f textarea')].filter(b => parseFloat(getComputedStyle(b).fontSize) < 16).length }));
        assert.ok(o.t <= 1, ad + ' ' + w + ' taşma ' + o.t); assert.equal(o.k, 0, ad + ' küçük düğme'); assert.equal(o.f, 0, ad + ' 16 px altı alan');
      };
      const son = ad => page.evaluate(a => calls.filter(c => c.ad === a).pop(), ad);

      await page.evaluate(() => belediyeYardimAc()); await page.waitForSelector('#byEkran');
      let t = await page.innerText('#byEkran');
      for (const x of ['Çorum payı', '9,2 milyon ₺', '%5', '439 milyon ₺', 'Kahramanmaraş', '350 milyon ₺']) assert.ok(t.includes(x), x + ' yok');
      assert.ok(!t.includes('Karar bekleyen başvurular')); await olc('başkan'); await foto('1_baskan');
      await page.click('[data-by=iste]'); await page.waitForSelector('#byTutar'); await olc('başvuru');
      assert.equal(await page.locator('#byBak option').count(), 3); assert.equal(await page.inputValue('#byKonu'), 'saglik');
      await page.selectOption('#byBak', 'ek1'); assert.equal(await page.locator('#byKonu option').count(), 2, 'konular bakanlığa göre değişmeli'); await foto('2_basvuru');
      await page.fill('#byTutar', '900'); await page.fill('#byGerekce', 'Eski su şebekesi patladı, mahallelere su verilemiyor.'); await page.click('#byTamam');
      assert.equal(await son('belediye_yardim_iste'), undefined, 'sınır üstü tutar gitmemeli');
      await page.fill('#byTutar', '200'); await page.click('#byTamam'); await page.waitForSelector('[data-by=geri]');
      assert.equal((await son('belediye_yardim_iste')).a.p_tutar, 0.2); assert.equal((await son('belediye_yardim_iste')).a.p_bakanlik, 'ek1');
      await page.click('[data-by=iste]'); await page.waitForSelector('#byBak'); assert.equal(await page.locator('#byBak option').count(), 2, 'bekleyen bakanlık listeden düşmeli'); await page.evaluate(() => modalKapat());

      await page.evaluate(() => { rol = 'bakan'; belediyeYardimAc(); }); await page.waitForSelector('[data-by=kabul]'); await olc('bakan'); await foto('3_bakan');
      await page.click('[data-by=gonder]'); await page.waitForSelector('#byIl');
      assert.equal(await page.locator('#byIl option').count(), 1, 'dolu kasalı belediye listelenmemeli'); await olc('gönder'); await foto('4_gonder');
      await page.fill('#byTutar', '100'); await page.click('#byTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'belediye_yardim_gonder') && !document.querySelector('#modal'));
      assert.deepEqual((await son('belediye_yardim_gonder')).a, { p_il: 19, p_konu: 'altyapi', p_tutar: 0.1, p_not: null, p_bakanlik: 'ek1' });
      await page.evaluate(() => { rol = 'cb'; belediyeYardimAc(); }); await page.waitForFunction(() => /Bütün bakanlıklara/.test(document.querySelector('#byEkran')?.innerText || '')); await olc('cb'); await foto('5_cb');
      await page.click('[data-by=gonder]'); await page.waitForSelector('#byBak'); assert.equal(await page.locator('#byBak option').count(), 3); await page.evaluate(() => modalKapat());
      await page.click('[data-by=kabul]'); await page.waitForSelector('#byTutar'); await page.fill('#byTutar', '150'); await page.click('#byTamam');
      await page.waitForFunction(() => !document.querySelector('[data-by=kabul]')); assert.equal((await son('belediye_yardim_karar')).a.p_tutar, 0.15);

      await page.evaluate(() => { const d = document.createElement('div'); d.id = 'byMasaYer'; d.setAttribute('data-kod', 'ek1'); document.getElementById('byEkran').prepend(d); return SO_BELEDIYE_YARDIM.masaDoldur('ek1', 'Çevre ve Şehircilik Bakanlığı'); });
      assert.ok((await page.innerText('#byMasaYer')).includes('Belediyelere yardım'));
      await page.close();
    }
    assert.deepEqual(hatalar, []); console.log('TAMAM: belediyelere bütçe ekranı (390/320)');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
