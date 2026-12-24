// Mağaza › halka satış tavanı kartı (Destek #3472) — 24.12.2026. Önce: node build/derle.js
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
(async () => {
  const b = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 800 } }); const hata = []; p.on('pageerror', e => hata.push(e.message));
    await p.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test' || u.pathname !== '/index.html') return r.abort(); r.fulfill({ contentType: 'text/html', body: fs.readFileSync(path.join(__dirname, '../dist/index.html')) }); });
    await p.goto('http://oyun.test/index.html'); await p.waitForFunction(() => typeof magazaTavanYukle === 'function' && typeof iskelet === 'function');
    const ciz = async v => { await p.evaluate(async x => { window.calls = []; API = { rpc: async (ad, a) => { calls.push({ ad, a }); return ad === 'magaza_satis_tavani' ? x : {}; } }; iskelet('Mağaza', '<div id="sm_tavan" data-sirket="556"></div>'); await magazaTavanYukle(556); }, v); return p.textContent('#sm_tavan'); };
    let t = await ciz({ var: true, haftalik: 516814, hafta_dolan: 502164, gunluk: 73831, bugun_dolan: 8483, ilk_acilma: '2026-12-24T12:00:00Z' });
    assert.match(t, /Halka satış tavanı/); assert.match(t, /%97/); assert.match(t, /7 günlük tavan doldu/); assert.match(t, /ilk açılma/);
    assert.deepEqual(await p.evaluate(() => calls[0]), { ad: 'magaza_satis_tavani', a: { p_sirket: 556 } });
    const tas = await p.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1); assert.ok(tas, gen + ' taşma');
    if (process.argv[2]) await p.screenshot({ path: path.join(process.argv[2], 'tavan_' + gen + '.png') });
    t = await ciz({ var: true, haftalik: 700000, hafta_dolan: 300000, gunluk: 100000, bugun_dolan: 99000 }); assert.match(t, /Bugünkü pay doldu/);
    t = await ciz({ var: true, haftalik: 700000, hafta_dolan: 100000, gunluk: 100000, bugun_dolan: 10000 }); assert.ok(!/doldu:/.test(t));
    t = await ciz({ var: false }); assert.equal(t, '');
    assert.deepEqual(hata, []); await p.close();
  }
  await b.close(); console.log('magaza_tavan_arayuz: TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
