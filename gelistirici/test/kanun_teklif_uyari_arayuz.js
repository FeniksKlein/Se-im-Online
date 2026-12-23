// Kanun teklifi ekranı: serbest teklifte "tavsiye niteliğindedir" uyarısı/onayı, kural kanununda "eski → yeni" onayı (sahte RPC; 390 ve 320 px) — 23.12.2026
// NODE_PATH=... node gelistirici/test/kanun_teklif_uyari_arayuz.js [ekran-klasoru]   (önce node build/derle.js; KOK_DIZIN ile docs/ da denenir)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 200)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : f.endsWith('.js') ? 'text/javascript' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof kanunTeklifEkrani === 'function' && typeof onayla === 'function');
    await page.waitForTimeout(800);
    await page.evaluate(async () => {
      window.calls = [];
      const g = document.getElementById('giris'); if (g) g.style.display = 'none';
      API = API || {}; API.rpc = async (ad, p) => { calls.push([ad, p]);
        if (ad === 'kararnameler') return [];
        if (ad === 'mevzuat') return { anayasa: [], kurallar: [{ kod: 'servet_vergisi', ad: 'Servet vergisi', yazi: '‰0', deger: 0, min: 0, max: 10, adim: 0.5, birim: 'binde', kaynak: 'kanun', kaynak_ad: 'Kanun', aciklama: 'a', oyuncu: 'b', devlet: 'c' }] };
        if (ad === 'cb_bagimsiz_kampanyalar') return { gercekci: true };
        if (ad === 'kanun_teklif') return { id: 1 };
        return {}; };
      D._karne = { vergi: 10, baraj: 7, butce: [] };
      D.durum = Object.assign(D.durum || {}, { profil: { kad: 'test', makamlar: [{ tur: 'mv' }] } });
      window.kanunEkrani = async () => {};
      await kanunTeklifEkrani();
    });
    const sunulan = () => page.evaluate(() => calls.filter(c => c[0] === 'kanun_teklif').length);
    assert.match(await page.locator('#kserbestuyari').innerText(), /tavsiye niteliğindedir/);
    if (shot) { await page.locator('#kserbestuyari').scrollIntoViewIfNeeded(); await page.screenshot({ path: `${shot}/kutu_${gen}.png` }); }
    await page.fill('#kbaslik', 'Köy okulları açılsın'); await page.fill('#kgerekce', 'Köylere okul açılmasını istiyoruz');
    await page.evaluate(() => document.querySelector('#kver').click());
    await page.waitForSelector('#evet'); await page.waitForTimeout(400);
    if (shot) await page.screenshot({ path: `${shot}/onay_${gen}.png` });
    assert.equal(await sunulan(), 0, 'onaydan önce sunulmamalı');
    await page.evaluate(() => document.querySelector('#hayir').click()); await page.waitForTimeout(400);
    assert.equal(await sunulan(), 0, 'vazgeçince sunulmamalı');
    assert.equal(await page.inputValue('#kbaslik'), 'Köy okulları açılsın', 'vazgeçince yazı kaybolmamalı');
    await page.selectOption('#ktur', 'duzenleme');
    assert.equal(await page.locator('#kserbestuyari').count(), 0);
    await page.fill('#dkod_deger', '2');
    await page.evaluate(() => document.querySelector('#kver').click());
    await page.waitForSelector('#evet'); await page.waitForTimeout(400);
    assert.match(await page.locator('#evet').evaluate(x => x.parentElement.innerText), /Servet vergisi: ‰0 → ‰2/);
    if (shot) await page.screenshot({ path: `${shot}/kural_${gen}.png` });
    await page.evaluate(() => document.querySelector('#hayir').click()); await page.waitForTimeout(400);
    await page.selectOption('#ktur', 'serbest');
    await page.evaluate(() => document.querySelector('#kver').click());
    await page.waitForSelector('#evet'); await page.evaluate(() => document.querySelector('#evet').click()); await page.waitForTimeout(500);
    assert.equal(await sunulan(), 1, 'onaylayınca bir kez sunulmalı');
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'yatay taşma');
    console.log(gen, 'TAMAM'); await page.close();
  }
  await browser.close();
  if (hatalar.length) console.log('sayfa hataları:', [...new Set(hatalar)].slice(0, 5));
})().catch(e => { console.error(e); process.exit(1); });
