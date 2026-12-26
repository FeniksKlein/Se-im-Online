// 26.12.2026 · Dernek genel kurulu oy ekranı: aday adı görünür, "Oy ver" düğmesi satırı kaplamaz (Destek #3583/#3690). Ağ yok; kurgusal veri.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/dernek_secim_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2], veri = require('./veri/gorunum_ornek.js');
(async () => {
  const browser = await chromium.launch({ headless: true });
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
      await page.route('**/*', r => r.request().url() === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
      await page.goto('http://oyun.test/');
      await page.waitForFunction(() => typeof sosDernekPanel === 'function' && typeof sekmeAc === 'function');
      await page.evaluate((v) => {
        const T = (s) => new Date(Date.now() + s * 36e5).toISOString();
        window.calls = [];
        const A = (id, kad, ad, gorev) => ({ user_id: id, kad, ad, gorev, oy: null, benim: false });
        API = { rpc: async (ad, a) => { calls.push({ ad, a });
          if (ad === 'sos_dernek_durum' || ad === 'sos_dernek_oyla') return { dernek_id: 5, rolum: 'uye', uye_sayisi: 60, esik: 20, talep: null, secim: { id: 9, bas: T(-20), aday_bit: T(-8), oy_bit: T(16), durum: 'acik', baskan: 'ada', oy_hakkim: true, oylarim: window.OY ? { baskan: window.OY } : {},
            adaylar: [A('u1', 'ada', 'Ada Yıldız', 'baskan'), A('u2', 'mert', 'Abdurrahman Mertcan Karahasanoğlu', 'baskan'), A('u3', 'selin', 'Selin Aksoy', 'yonetim')] } };
          return v.rpc[ad] ?? null; } };
        D.durum = { profil: v.profil, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
        return sosDernekPanel(5);
      }, veri);
      await page.waitForTimeout(400);
      const oku = () => page.evaluate(() => [...document.querySelectorAll('#icerik .liste-satir')].filter(x => /Oy ver/.test(x.textContent)).map(x => { const b = x.querySelector('b').getBoundingClientRect(), d = x.querySelector('button').getBoundingClientRect(); return { ad: x.querySelector('b').textContent, en: b.width, sag: d.right, dh: d.height, cakisma: b.right > d.left + 1, metin: x.innerText }; }));
      let s = await oku();
      if (shot) await page.screenshot({ path: path.join(shot, 'dernek_secim_' + w + '.png') });
      assert.equal(s.length, 3);
      s.forEach(x => { assert.ok(x.en > 90, w + ' ad görünmüyor: ' + JSON.stringify(x)); assert.ok(x.sag <= w && !x.cakisma && x.dh >= 40, JSON.stringify(x)); });
      assert.equal(s[0].ad, 'Ada Yıldız');
      await page.evaluate(() => { window.OY = 'u2'; }); 
      await page.locator('#icerik .liste-satir button', { hasText: 'Oy ver' }).nth(1).click(); await page.waitForTimeout(400);
      assert.deepEqual(await page.evaluate(() => calls.find(c => c.ad === 'sos_dernek_oyla').a), { p_secim: 9, p_gorev: 'baskan', p_aday: 'u2' });
      s = await oku(); assert.match(s[1].metin, /Oyun bu adayda/); assert.doesNotMatch(s[0].metin, /Oyun bu adayda/);
      await page.close();
    }
    console.log('dernek seçimi oy ekranı: 390/320 geçti');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
