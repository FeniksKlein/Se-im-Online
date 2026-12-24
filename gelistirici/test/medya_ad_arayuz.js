// Gazete ve TV kanalı adı değiştirme. Ağ yok, sahte RPC; dist/index.html'i sınar.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/medya_ad_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const HTML = fs.readFileSync(path.join(__dirname, '../dist/index.html')), shot = process.argv[2];
const T = new Date(Date.now() + 36e5).toISOString(), G = new Date(Date.now() - 864e5).toISOString();
const GAZ = { id: 5, ad: 'Tarafsız', sahip: 'Ben', sahibim: true, ad_degis: { harc: 50000, bekleme: null }, abonelik_ucret: 0, kasa: 1, erisim: true, abone: 0, yazarlar: [], hareketler: [], yayinlar: [] };
const TV = { id: 9, ad: 'Uzun Adlı <b>Kanal</b>', sahip: 'Ben', benim: true, yayinciyim: true, ad_degis: { harc: 50000, bekleme: null }, kasa: 1, izleyici_ucret: 100, reklam_vergisi: 10, kurulus: G, programlar: [], gecmis: [], sunucular: [], reklamlar: [], hareketler: [] };
(async () => {
  const br = await chromium.launch(); const hata = [];
  for (const w of [390, 320]) {
    const page = await br.newPage({ viewport: { width: w, height: 844 }, isMobile: true, locale: 'tr-TR' }); page.on('pageerror', e => hata.push(e.message));
    await page.route('**/*', r => { const u = new URL(r.request().url()); return u.hostname === 'oyun.test' && /^\/(index\.html)?$/.test(u.pathname) ? r.fulfill({ status: 200, body: HTML, contentType: 'text/html' }) : r.abort(); });
    await page.goto('http://oyun.test/index.html'); await page.waitForFunction(() => typeof gazeteEkrani === 'function' && typeof tvKanalEkrani === 'function');
    await page.evaluate(({ GAZ, TV }) => { window.calls = []; window.S0 = { gazete_detay: GAZ, tv_kanal_detay: TV, tv_kanal_ek: null }; API = { rpc: async (ad, args) => { calls.push({ ad, args }); return ad in S0 ? S0[ad] : { tamam: true }; } };
      D.durum = { profil: { il_id: 34, kad: 'Ben', parti: null, makamlar: [], cuzdan: { para: 1 } } }; D.sekme = 'adliye'; D.yigin = []; }, { GAZ, TV });
    await page.waitForTimeout(6000); await page.evaluate(() => { try { modalKapat(); } catch (_) {} });
    const son = () => page.evaluate(() => calls.filter(c => c.ad === 'medya_ad_degistir').pop());
    const tasma = async y => assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'taşma ' + y + ' ' + w);
    await page.evaluate(() => ekranAc(() => gazeteEkrani(5)));
    await page.getByRole('button', { name: 'Gazetenin adını değiştir' }).click(); await page.fill('#medyaYeniAd', 'Yeni Ufuk'); await tasma('gazete');
    if (shot) await page.screenshot({ path: path.join(shot, `medya_ad_${w}.png`) });
    await page.click('#basinForm button[type=submit]'); await page.waitForFunction(() => !document.querySelector('#basinForm'));
    assert.deepEqual((await son()).args, { p_tur: 'gazete', p_id: 5, p_ad: 'Yeni Ufuk' });
    await page.evaluate(() => ekranAc(() => tvKanalEkrani(9))); await page.locator('#tvAdBtn').waitFor({ state: 'attached' });
    await page.evaluate(() => SO_KX.gec('tvk9', 'kasa')); await page.locator('#tvAdBtn').scrollIntoViewIfNeeded(); await tasma('tv');
    if (shot) await page.screenshot({ path: path.join(shot, `medya_ad_tv_${w}.png`) });
    await page.locator('#tvAdBtn').click(); await page.fill('#medyaYeniAd', 'Ufuk TV'); await page.click('#basinForm button[type=submit]'); await page.waitForFunction(() => !document.querySelector('#basinForm'));
    assert.deepEqual((await son()).args, { p_tur: 'tv', p_id: 9, p_ad: 'Ufuk TV' });
    // 7 gün dolmadıysa form yerine tarih gösterilir.
    await page.evaluate(t => { S0.tv_kanal_detay.ad_degis.bekleme = t; }, T); await page.locator('#tvAdBtn').click();
    await page.getByText('Ad 7 günde bir değiştirilebilir').waitFor(); assert.equal(await page.locator('#medyaYeniAd').count(), 0);
    await page.close();
  }
  await br.close(); assert.deepEqual(hata, []); console.log('medya_ad_arayuz: tamam');
})().catch(e => { console.error(e); process.exit(1); });
