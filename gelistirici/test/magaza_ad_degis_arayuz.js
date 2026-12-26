// Ad değiştirme hakkı: kullanıcı adı ya da ad soyad (sahte RPC; 390 ve 320 px) — 26.12.2026 (Destek #3753)
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/magaza_ad_degis_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), shot = process.argv[2]; if (shot) fs.mkdirSync(shot, { recursive: true });
(async () => {
  const b = await chromium.launch({ headless: true });
  for (const gen of [390, 320]) for (const tur of ['soyad', 'kad']) {
    const p = await b.newPage({ viewport: { width: gen, height: 760 }, locale: 'tr-TR' }); const hata = []; p.on('pageerror', e => hata.push(e.message));
    await p.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname)); if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await p.goto('http://oyun.test/index.html'); await p.waitForFunction(() => window.M2 && typeof magazaEkrani === 'function' && typeof iskelet === 'function');
    await p.evaluate(async () => {
      window.calls = [];
      API = { rpc: async (ad, a) => { calls.push({ ad, a }); if (ad === 'magaza_durum') return { paketler: [], kart: { aktif: false, gunluk: 7500 }, haklar: [], jetonlar: { ad_degis: 1 }, unvanlar: [], parti_kimlik: {}, para: 1, satis_acik: true };
        if (ad === 'ad_soyad_belirle') return { ad_soyad: a.p_ad_soyad }; if (ad === 'kad_degistir') return { kad: a.p_yeni }; return /liste|lar$|ler$/.test(ad) ? [] : {}; } };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'Kerem_', ad_soyad: 'Eski Ad', parti: null, makamlar: [], cuzdan: { para: 1 }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: {} }; D.yigin = [];
      MGZ.rozetZaman = 0; await MGZ.durumYukle(); await magazaEkrani(); });
    await p.waitForSelector('#mgAdDegis'); await p.$eval('#mgAdDegis', x => x.click()); await p.waitForSelector('#mgAdTur');
    assert.match(await p.textContent('#mgAdNot'), /Kerem_/);
    await p.selectOption('#mgAdTur', tur);
    if (tur === 'soyad') { assert.match(await p.textContent('#mgAdOnay'), /Ad soyad/); await p.fill('#mgYeniAd', 'Kerem'); await p.$eval('#mgAdOnay', x => x.click()); assert.ok(!(await p.evaluate(() => calls.some(x => x.ad === 'ad_soyad_belirle')))); }
    await p.fill('#mgYeniAd', tur === 'soyad' ? 'Kerem  Yılmaz' : 'yeni_ad');
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'taşma');
    if (shot) { await p.evaluate(() => document.querySelectorAll('[id^=acilis],[class^=acilis]').forEach(x => x.remove())); await p.waitForTimeout(3500); await p.screenshot({ path: path.join(shot, gen + '_' + tur + '.png') }); }
    await p.$eval('#mgAdOnay', x => x.click()); await p.waitForTimeout(100);
    const c = await p.evaluate(() => calls.filter(x => x.ad === 'ad_soyad_belirle' || x.ad === 'kad_degistir'));
    assert.deepEqual(c, [tur === 'soyad' ? { ad: 'ad_soyad_belirle', a: { p_ad_soyad: 'Kerem Yılmaz' } } : { ad: 'kad_degistir', a: { p_yeni: 'yeni_ad' } }]);
    assert.deepEqual(hata, []); await p.close();
  }
  await b.close(); console.log('magaza_ad_degis_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
