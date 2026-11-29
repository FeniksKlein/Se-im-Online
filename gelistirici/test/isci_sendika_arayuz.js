// İşçi Sendikaları ekranları. Ağ yok; yerel veritabanında senaryo ile üretilmiş gerçek RPC çıktıları (test/veri/isci_sendika_ornek.json).
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node test/isci_sendika_arayuz.js [ekran_goruntusu_klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8');
const FX = JSON.parse(fs.readFileSync(path.join(__dirname, 'veri/isci_sendika_ornek.json'), 'utf8'));
// Masam için açık bir müzakere üret (işveren tarafı).
const acik = JSON.parse(JSON.stringify(FX.detay.tisler[0]));
Object.assign(acik, { id: 99, durum: 'muzakere', karsi_zam: null, oneri_zam: null, ben_muhatap: true, ben_baskan: false, son_tarih: new Date(Date.now() + 72 * 3600e3).toISOString() });
FX.panel.masam = [acik];
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  try {
    for (const w of [320, 390, 768]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: w < 700, locale: 'tr-TR' });
      const errors = []; page.on('pageerror', e => errors.push(e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html.replace(/<script src="https:[^"]+"><\/script>/g, ''));
      await page.evaluate((FX) => {
        window.calls = [];
        API = { rpc: async (ad, args) => { calls.push({ ad, args });
          if (ad === 'isen_panel') return FX.panel;
          if (ad === 'isen_detay') return FX.detay;
          return FX.detay; } };
      }, FX);
      const tasma = async (ad) => {
        const n = await page.evaluate(() => [...document.querySelectorAll('.isn-satir,.isn-tis,.kv,.isn-dugmeler .btn')].filter(e => e.scrollWidth > e.clientWidth + 2 && getComputedStyle(e).overflowX !== 'auto').length);
        assert.equal(n, 0, `${ad} ${w}px: taşan öğe var`);
      };
      await page.evaluate(() => ekranAc(() => isciSendikaEkrani('genel')));
      await page.waitForSelector('.isn-kapak');
      assert.match(await page.textContent('body'), /Demir-İş Sendikası/);
      await tasma('genel'); if (shot) await page.screenshot({ path: path.join(shot, `isn_genel_${w}.png`), fullPage: true });
      await page.click('[data-sekme="masa"]'); await page.waitForSelector('[data-tis-isveren]');
      await tasma('masa'); if (shot) await page.screenshot({ path: path.join(shot, `isn_masa_${w}.png`), fullPage: true });
      await page.click('[data-sekme="nasil"]'); await tasma('nasil');
      await page.evaluate(() => ekranAc(() => isciSendikaDetay(1)));
      await page.waitForSelector('#isnIslem');
      for (const v of ['tis', 'eylem', 'uzlasma', 'duyuru', 'aidat', 'odenek', 'amac']) { await page.selectOption('#isnIslem', v); await tasma('başkan ' + v); }
      await page.selectOption('#isnIslem', 'tis');
      if (shot) await page.screenshot({ path: path.join(shot, `isn_detay_${w}.png`), fullPage: true });
      // Başkan masası: TİS talebi doğru parametrelerle gider
      await page.fill('#isnZam', '12'); await page.click('#isnIslemUygula'); await page.waitForTimeout(150);
      const c = await page.evaluate(() => calls.find(x => x.ad === 'isen_tis_ac'));
      assert.ok(c && c.args.p_zam === 12 && c.args.p_muhatap && Number.isFinite(c.args.p_hedef), 'isen_tis_ac parametreleri');
      assert.deepEqual(errors, [], 'sayfa hatası: ' + errors.join(' | '));
      await page.close();
    }
    console.log('İşçi sendikaları arayüz testleri başarılı.');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
