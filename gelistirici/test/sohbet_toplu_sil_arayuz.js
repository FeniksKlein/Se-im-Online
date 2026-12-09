// 09.12.2026 · Gelen kutusundan konuşma silme (basılı tut / sağ tık + çoklu seçim) arayüz testi. Ağ yok; sahte RPC; kurgusal veri.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sohbet_toplu_sil_arayuz.js [ekran-klasoru]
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
        window.KUTU = ['Ekin', 'Selin', 'Mert', 'Arda', 'Zeynep'].map((k, i) => ({ kad: k, parti: i % 2 ? null : P1, unvan: null, son: 'Mesaj ' + k, zaman: S(-5 - i * 10), benden: !!(i % 2), okunmamis: i === 1 ? 2 : 0, okundu: true, aktif: 'bugun' }));
        const k = (v) => JSON.parse(JSON.stringify(v));
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'ozel_liste') return k(KUTU);
          if (ad === 'sohbet_ozet') return { cevrimici: 5, kanallar: [{ kanal: 'genel', baslik: 'Türkiye Meydanı', okunmamis: 0, yazabilir: true }] };
          if (ad === 'ozel_sohbet_sil') { KUTU = KUTU.filter(x => x.kad !== a.p_kad); return { tamam: true, silinen: 3 }; }
          if (ad === 'ozel_sohbetler_sil') { const s = new Set(a.p_kadlar); KUTU = KUTU.filter(x => !s.has(x.kad)); return { tamam: true, silinen: 9, konusma: a.p_kadlar.length }; }
          if (ad === 'ozel_oku') return { kad: a.p_kad, mesajlar: [], gizlenen: [], silinebilir: true, engelledim: false };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 1 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P1, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 1 };
        try { sessionStorage.setItem('shSeg', 'ozel'); } catch (e) {}
        sekmeAc('sohbet');
      });
      const foto = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
      const satir = (k) => page.locator(`#shDmListe .sh-k[data-kad="${k}"]`);

      await page.waitForSelector('#shDmListe .sh-k[data-kad="Zeynep"]');
      await foto('1_liste');

      // 1) Basılı tut → sayfa → Konuşmayı sil → onay
      const bb = await satir('Mert').boundingBox();
      const cdp = await page.context().newCDPSession(page);
      const nokta = [{ x: bb.x + bb.width / 2, y: bb.y + bb.height / 2 }];
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: nokta });
      await page.waitForTimeout(700);
      await cdp.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
      await page.waitForSelector('#modal [data-es="sil"]');
      assert.ok(!(await page.evaluate(() => /ozel_oku/.test(calls.map(c => c.ad).join()))), 'basılı tutma konuşmayı açmamalı');
      await foto('2_basili_tut');
      await page.click('#modal [data-es="sil"]');
      await page.waitForSelector('#modal #evet');
      await page.click('#modal #evet');
      await page.waitForFunction(() => !document.querySelector('#shDmListe .sh-k[data-kad="Mert"]') && document.querySelector('#shDmListe .sh-k[data-kad="Ekin"]'));
      assert.equal((await son('ozel_sohbet_sil')).args.p_kad, 'Mert');

      // 2) Başlıktaki "Sil" → çoklu seçim
      await page.click('[data-sh="secAc"]');
      await page.waitForSelector('.sh-secbar [data-sh="secSil"][disabled]');
      await satir('Ekin').click();
      await satir('Arda').click();
      await page.waitForSelector('#shDmListe .sh-k.secili[data-kad="Arda"]');
      assert.equal(await page.locator('#shDmListe .sh-k.secili').count(), 2);
      assert.match(await page.locator('.sh-secbar').innerText(), /2 konuşmayı sil/);
      assert.ok(!(await page.evaluate(() => /ozel_oku/.test(calls.map(c => c.ad).join()))), 'seçim modunda konuşma açılmamalı');
      const sb = await page.locator('[data-sh="secSil"]').boundingBox();
      assert.ok(sb.height >= 44, 'dokunma alanı ' + sb.height);
      await tasma('Seçim modu'); await foto('3_secim');
      // Tümünü seç / kaldır
      await page.click('[data-sh="secTumu"]');
      await page.waitForFunction(() => document.querySelectorAll('#shDmListe .sh-k.secili').length === 4);
      await page.click('[data-sh="secTumu"]');
      await page.waitForFunction(() => document.querySelectorAll('#shDmListe .sh-k.secili').length === 0);
      await satir('Ekin').click(); await satir('Zeynep').click();
      await page.click('[data-sh="secSil"]');
      await page.waitForSelector('#modal #evet');
      assert.match(await page.locator('#modal').innerText(), /2 konuşma silinsin mi/);
      await page.click('#modal #evet');
      await page.waitForFunction(() => !document.querySelector('.sh-secbar') && document.querySelectorAll('#shDmListe .sh-k').length === 2);
      assert.deepEqual((await son('ozel_sohbetler_sil')).args.p_kadlar.sort(), ['Ekin', 'Zeynep']);

      // 3) Vazgeç seçim modunu kapatır; satıra dokunmak yine konuşmayı açar
      await page.click('[data-sh="secAc"]'); await page.waitForSelector('[data-sh="secKapat"]');
      await page.click('[data-sh="secKapat"]'); await page.waitForSelector('[data-sh="secAc"]');
      await tasma('Gelen kutusu');
      await page.close();
    }
    assert.deepEqual(hatalar, []);
    console.log('Sohbet toplu silme arayüz testleri başarılı (390 ve 320 px).');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
