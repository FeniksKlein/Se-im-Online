// 06.12.2026 · Mesaj düzenleme arayüz testi. Ağ yok; sahte RPC; kurgusal veri.
// HTML_PATH=www/index.html NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/mesaj_duzenleme_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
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
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SOHBET_TASARIM_V1);
      await page.evaluate(() => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        const P1 = { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#3f7be0' };
        const AYAR = { dk: 15, en_cok: 5, dakikada: 6, gecmis: false };
        window.calls = [];
        window.DM = [
          { id: 11, metin: 'Eski mesajım', zaman: S(-30), benim: true },
          { id: 12, metin: 'Karşı tarafın mesajı', zaman: S(-3), benim: false },
          { id: 13, metin: 'Yeni mesajim yazim hatali', zaman: S(-2), benim: true }];
        window.DZ = [];
        window.KANAL = [
          { id: 101, kad: 'Mert', metin: 'Başkasının mesajı', zaman: S(-4), parti: P1, benim: false, duzenlendi: S(-1) },
          { id: 102, kad: 'Deniz', metin: 'Benim kanal mesajım', zaman: S(-3), parti: P1, benim: true }];
        const k = (v) => JSON.parse(JSON.stringify(v));
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'ozel_liste') return [];
          if (ad === 'sohbet_ozet') return { cevrimici: 5, kanallar: [{ kanal: 'genel', baslik: 'Türkiye Meydanı', okunmamis: 0, yazabilir: true }] };
          if (ad === 'ozel_oku') return { kad: a.p_kad, parti: P1, unvan: 'Milletvekili (İzmir)', mesajlar: k(DM.filter(m => a.p_sonra == null || m.id > a.p_sonra)), gizlenen: [], silinebilir: true, duzenlenen: k(DZ), mesaj_duzenleme: AYAR, engelledim: false, aktif: 'cevrimici', okundu_son: 13 };
          if (ad === 'ozel_mesaj_duzenle') { const m = DM.find(x => x.id === a.p_mesaj); m.metin = a.p_metin; m.duzenlendi = new Date().toISOString(); return { tamam: true, id: m.id, metin: m.metin, duzenlendi: m.duzenlendi }; }
          if (ad === 'sohbet_oku') return { baslik: 'Türkiye Meydanı', mesajlar: k(KANAL.filter(m => a.p_sonra == null || m.id > a.p_sonra)), yazabilir: true, mesaj_silme: true, gizlenen: [], duzenlenen: [], mesaj_duzenleme: Object.assign({}, AYAR, { gecmis: true }) };
          if (ad === 'sohbet_mesaj_duzenle') { const m = KANAL.find(x => x.id === a.p_mesaj); m.metin = a.p_metin; m.duzenlendi = new Date().toISOString(); return { tamam: true, id: m.id, metin: m.metin, duzenlendi: m.duzenlendi }; }
          if (ad === 'mesaj_duzenleme_gecmisi') return { kad: 'Mert', kayitlar: [{ eski: 'İlk yazılan hâl', yeni: 'Başkasının mesajı', zaman: S(-1) }] };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 1 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P1, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 1 };
      });
      const foto = async (ad) => { if (shot) { await page.waitForTimeout(700); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };

      // 1) Özel: yeni kendi mesajında "Düzenle" var → düzenle → "düzenlendi" etiketi
      await page.evaluate(() => { D.sekme = 'sohbet'; D.yigin = []; ekranAc(() => sohbetTasarim.ozel('Ekin')); });
      await page.waitForSelector('.shk-dm .shm[data-id="13"]');
      await page.click('.shm[data-id="13"] .shm-b');
      await page.waitForSelector('#modal [data-es="duzenle"]');
      await page.click('#modal [data-es="duzenle"]');
      await page.waitForSelector('#shDzTa'); await page.waitForTimeout(250);  // açılıştaki imleç yerleştirmesi bitsin
      assert.equal(await page.inputValue('#shDzTa'), 'Yeni mesajim yazim hatali');
      const fs16 = await page.$eval('#shDzTa', e => parseFloat(getComputedStyle(e).fontSize));
      assert.ok(fs16 >= 16, 'giriş yazısı en az 16px: ' + fs16);
      const kb = await page.locator('#modal [data-es="kaydet"]').boundingBox();
      assert.ok(kb.height >= 44, 'Kaydet dokunma alanı ≥44px: ' + kb.height);
      await foto('1_dm_duzenle'); await tasma('Düzenleme sayfası');
      await page.fill('#shDzTa', 'Yeni mesajım yazım hatası düzeltildi');
      await page.click('#modal [data-es="kaydet"]');
      await page.waitForFunction(() => /düzeltildi/.test(document.querySelector('.shm[data-id="13"]').innerText));
      assert.deepEqual((await son('ozel_mesaj_duzenle')).args, { p_mesaj: 13, p_metin: 'Yeni mesajım yazım hatası düzeltildi' });
      assert.equal(await page.locator('.shm[data-id="13"] .shm-dz').count(), 1);
      await foto('2_dm_duzenlendi'); await tasma('Düzenlenmiş balon');

      // 2) 15 dakikası geçmiş kendi mesajı ve karşı tarafın mesajı: düğme yok
      await page.click('.shm[data-id="11"] .shm-b');
      await page.waitForSelector('#modal [data-es="kopya"]');
      assert.equal(await page.locator('#modal [data-es="duzenle"]').count(), 0, 'eski mesajda düzenle yok');
      await page.click('#modal [data-es="vaz"]');
      await page.click('.shm[data-id="12"] .shm-b');
      await page.waitForSelector('#modal [data-es="kopya"]');
      assert.equal(await page.locator('#modal [data-es="duzenle"]').count(), 0, 'karşı tarafın mesajında düzenle yok');
      await page.click('#modal [data-es="vaz"]');

      // 3) Karşı taraf düzenleyince canlı yenileme (duzenlenen listesi)
      await page.evaluate(() => { DZ = [{ id: 12, metin: 'Karşı taraf düzeltti', duzenlendi: new Date().toISOString() }]; });
      await page.waitForFunction(() => /Karşı taraf düzeltti/.test((document.querySelector('.shm[data-id="12"]') || {}).innerText || ''), null, { timeout: 15000 });
      assert.equal(await page.locator('.shm[data-id="12"] .shm-dz').count(), 1);

      // 4) Kanal: kendi mesajı düzenlenir; başkasınınkinde düzenle yok, moderatöre "Düzenleme geçmişi" var
      await page.evaluate(() => { D.yigin = []; ekranAc(() => sohbetTasarim.kanal('genel')); });
      await page.waitForSelector('.shk-kanal .shm[data-id="102"]');
      assert.equal(await page.locator('.shm[data-id="101"] .shm-dz').count(), 1, 'sunucudan gelen düzenlendi etiketi');
      await page.click('.shm[data-id="101"] .shm-b');
      await page.waitForSelector('#modal [data-es="dzgecmis"]');
      assert.equal(await page.locator('#modal [data-es="duzenle"]').count(), 0);
      await page.click('#modal [data-es="dzgecmis"]');
      await page.waitForSelector('#modal .sh-dzg-s.ilk');
      assert.match(await page.locator('#modal').innerText(), /İlk yazılan hâl/);
      await foto('3_mod_gecmis'); await tasma('Düzenleme geçmişi');
      assert.deepEqual((await son('mesaj_duzenleme_gecmisi')).args, { p_tur: 'kanal', p_mesaj: 101 });
      await page.click('#modal [data-es="vaz"]');
      await page.waitForFunction(() => !document.querySelector('#modal'));
      await page.click('.shm[data-id="102"] .shm-b');
      await page.waitForSelector('#modal [data-es="duzenle"]');
      await page.click('#modal [data-es="duzenle"]');
      await page.waitForSelector('#shDzTa'); await page.waitForTimeout(250);  // açılıştaki imleç yerleştirmesi bitsin
      await page.fill('#shDzTa', 'Benim kanal mesajım (düzeltildi)');
      await page.click('#modal [data-es="kaydet"]');
      await page.waitForFunction(() => /düzeltildi/.test(document.querySelector('.shm[data-id="102"]').innerText));
      assert.deepEqual((await son('sohbet_mesaj_duzenle')).args, { p_kanal: 'genel', p_mesaj: 102, p_metin: 'Benim kanal mesajım (düzeltildi)' });
      await tasma('Kanal');
      await page.close();
    }
    assert.deepEqual(hatalar, []);
    console.log('Mesaj düzenleme arayüz testleri başarılı (390 ve 320 px).');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
