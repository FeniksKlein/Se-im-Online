// 04.12.2026 · Mesaj silme + gelen kutusunu boşaltma arayüz testi. Ağ yok; sahte RPC; kurgusal veri.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/mesaj_silme_arayuz.js [ekran-klasoru]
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
        window.calls = [];
        window.DM = [
          { id: 11, metin: 'Eski mesajım', zaman: S(-300), benim: true, herkesten: false },
          { id: 12, metin: 'Karşı tarafın mesajı', zaman: S(-20), benim: false },
          { id: 13, metin: 'Yeni mesajım', zaman: S(-5), benim: true, herkesten: true }];
        window.GIZ = [];
        window.KUTU = [
          { kad: 'Ekin', parti: P1, unvan: 'Milletvekili (İzmir)', son: 'Yeni mesajım', zaman: S(-5), benden: true, okunmamis: 0, okundu: true, aktif: 'cevrimici' },
          { kad: 'Selin', parti: null, unvan: null, son: 'Selam', zaman: S(-60), benden: false, okunmamis: 1, okundu: false, aktif: 'bugun' }];
        window.KANAL = [
          { id: 101, kad: 'Mert', metin: 'Başkasının mesajı', zaman: S(-10), parti: P1, benim: false },
          { id: 102, kad: 'Deniz', metin: 'Benim kanal mesajım', zaman: S(-5), parti: P1, benim: true }];
        const k = (v) => JSON.parse(JSON.stringify(v));
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'ozel_liste') return k(KUTU);
          if (ad === 'sohbet_ozet') return { cevrimici: 5, kanallar: [{ kanal: 'genel', baslik: 'Türkiye Meydanı', okunmamis: 0, yazabilir: true }] };
          if (ad === 'ozel_oku') return { kad: a.p_kad, parti: P1, unvan: 'Milletvekili (İzmir)', mesajlar: k(DM.filter(m => a.p_sonra == null || m.id > a.p_sonra)), gizlenen: k(GIZ), silinebilir: true, engelledim: false, aktif: 'cevrimici', okundu_son: 13 };
          if (ad === 'ozel_mesaj_sil') { DM = DM.filter(m => m.id !== a.p_mesaj); GIZ.push(a.p_mesaj); return { tamam: true, herkesten: !!a.p_herkesten }; }
          if (ad === 'ozel_sohbet_sil') { KUTU = KUTU.filter(x => x.kad !== a.p_kad); return { tamam: true, silinen: 3 }; }
          if (ad === 'ozel_kutu_bosalt') { const n = KUTU.length; KUTU = []; return { tamam: true, silinen: 9, konusma: n }; }
          if (ad === 'sohbet_oku') return { baslik: 'Türkiye Meydanı', mesajlar: k(KANAL.filter(m => a.p_sonra == null || m.id > a.p_sonra)), yazabilir: true, mesaj_silme: true, gizlenen: [] };
          if (ad === 'sohbet_mesaj_sil') { KANAL = KANAL.filter(m => m.id !== a.p_mesaj); return { tamam: true, kanal: 'genel' }; }
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 1 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P1, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 1 };
      });
      const foto = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
      const modalMetin = () => page.locator('#modal').innerText();

      // 1) Özel konuşma: kendi yeni mesajında "Herkesten sil" + "Benden sil"
      await page.evaluate(() => { D.sekme = 'sohbet'; D.yigin = []; ekranAc(() => sohbetTasarim.ozel('Ekin')); });
      await page.waitForSelector('.shk-dm .shm[data-id="13"]');
      await page.click('.shm[data-id="13"] .shm-b');
      await page.waitForSelector('#modal [data-es="msil"]');
      await page.click('#modal [data-es="msil"]');
      await page.waitForSelector('#modal [data-es="herkes"]');
      assert.match(await modalMetin(), /Herkesten sil/); assert.match(await modalMetin(), /Benden sil/);
      await foto('1_dm_sil_secenek'); await tasma('Silme sayfası');
      await page.click('#modal [data-es="herkes"]');
      await page.waitForFunction(() => !document.querySelector('.shm[data-id="13"]'));
      assert.deepEqual((await son('ozel_mesaj_sil')).args, { p_mesaj: 13, p_herkesten: true });

      // 2) Eski kendi mesajın: yalnız "Benden sil" (sunucu herkesten=false gönderirse, ör. şikâyet edilmiş)
      await page.click('.shm[data-id="11"] .shm-b');
      await page.click('#modal [data-es="msil"]');
      await page.waitForSelector('#modal [data-es="ben"]');
      assert.equal(await page.locator('#modal [data-es="herkes"]').count(), 0);
      assert.match(await modalMetin(), /şikâyet edilen mesaj/);
      await page.click('#modal [data-es="ben"]');
      await page.waitForFunction(() => !document.querySelector('.shm[data-id="11"]'));
      assert.equal((await son('ozel_mesaj_sil')).args.p_herkesten, false);

      // 3) Karşı tarafın mesajı: yalnız "Benden sil", şikâyet de duruyor
      await page.click('.shm[data-id="12"] .shm-b');
      await page.waitForSelector('#modal [data-es="msil"]');
      assert.equal(await page.locator('#modal [data-es="sikayet"]').count(), 1);
      await page.click('#modal [data-es="msil"]');
      await page.waitForSelector('#modal [data-es="ben"]');
      assert.equal(await page.locator('#modal [data-es="herkes"]').count(), 0);
      await page.click('#modal [data-es="vaz"]');

      // 4) Konuşmayı sil (⋯ menü) → onay → gelen kutusuna döner
      await page.click('#dmMenu');
      await page.waitForSelector('#modal [data-es="sohbetSil"]');
      await page.click('#modal [data-es="sohbetSil"]');
      await page.waitForSelector('#modal #evet');
      assert.match(await modalMetin(), /yalnız senin kutundan/);
      await page.click('#modal #evet');
      await page.waitForSelector('.sh-k[data-kad="Selin"]');
      assert.equal((await son('ozel_sohbet_sil')).args.p_kad, 'Ekin');
      assert.equal(await page.locator('.sh-k[data-kad="Ekin"]').count(), 0);

      // 5) Gelen kutusunu boşalt
      await page.waitForSelector('[data-sh="kutuBosalt"]');
      const bb = await page.locator('[data-sh="kutuBosalt"]').boundingBox();
      assert.ok(bb.height >= 44, 'dokunma alanı en az 44px: ' + bb.height);
      await foto('2_kutu_bosalt_dugme'); await tasma('Gelen kutusu');
      await page.click('[data-sh="kutuBosalt"]');
      await page.waitForSelector('#modal #evet');
      assert.match(await modalMetin(), /Gelen kutusu boşaltılsın mı/);
      await page.click('#modal #evet');
      await page.waitForFunction(() => /Henüz özel mesajın yok/.test(document.querySelector('#app').innerText));
      assert.ok(await son('ozel_kutu_bosalt'));
      assert.equal(await page.locator('[data-sh="kutuBosalt"]').count(), 0, 'boş kutuda düğme yok');

      // 6) Kanal: kendi mesajında "Mesajımı sil", başkasınınkinde yok
      await page.evaluate(() => { D.yigin = []; ekranAc(() => sohbetTasarim.kanal('genel')); });
      await page.waitForSelector('.shk-kanal .shm[data-id="102"]');
      await page.click('.shm[data-id="101"] .shm-b');
      await page.waitForSelector('#modal [data-es="sikayet"]');
      assert.equal(await page.locator('#modal [data-es="msil"]').count(), 0);
      await page.click('#modal [data-es="vaz"]');
      await page.click('.shm[data-id="102"] .shm-b');
      await page.waitForSelector('#modal [data-es="msil"]');
      assert.match(await modalMetin(), /Mesajımı sil/);
      await page.click('#modal [data-es="msil"]');
      await page.waitForSelector('#modal [data-es="kanal"]');
      await page.click('#modal [data-es="kanal"]');
      await page.waitForFunction(() => !document.querySelector('.shm[data-id="102"]'));
      assert.equal((await son('sohbet_mesaj_sil')).args.p_mesaj, 102);
      await page.close();
    }
    assert.deepEqual(hatalar, []);
    console.log('Mesaj silme arayüz testleri başarılı (390 ve 320 px).');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
