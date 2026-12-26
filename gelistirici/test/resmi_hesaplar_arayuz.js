// Resmî hesaplar arayüz testi (sahte RPC; 390 ve 320 px) — 26.12.2026.
// Önce: node gelistirici/build/derle.js · node gelistirici/test/resmi_hesaplar_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/resmi_hesap_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__ayar = {};
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn) {
    const t = new Date().toISOString();
    if (fn === 'durum') return { profil: { id: 'x', kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [], olusturma: t }, okunmamis: {}, takvim: [], simdi: t };
    if (fn === 'uygulama_ayar') return W.__ayar;
    if (fn === 'magaza_genel' || fn === 'm2_genel') return { manset: [{ baslik: 'Deneme manşeti', ad: 'ben' }], duvar: [] };
    throw new Error('test: ' + fn);
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
const BEKLENEN = ['https://x.com/secimonlinetr', 'https://www.tiktok.com/@secimsimulasyonuonline', 'https://www.instagram.com/secimsimulasyonu/'];
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined });
  for (const gen of [390, 320]) {
    const c = await b.newContext({ viewport: { width: gen, height: 1000 } }), p = await c.newPage(); const kotu = [];
    p.on('pageerror', e => { if (/resmiHesap|rhSerit|seritIc|kartIc/.test(String(e.stack))) kotu.push(e.message); });
    const istek = [];
    await c.route('**/*', r => { const u = r.request().url(); if (u.startsWith('data:')) return r.continue(); istek.push(u); return r.fulfill({ status: 200, contentType: 'text/html', body: 'tamam' }); });
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); sekmeAc('gundem'); });
    await p.waitForSelector('#rhSerit a', { timeout: 15000 }); await p.waitForTimeout(3000);
    await p.evaluate(() => { try { modalKapat(); } catch (_) {} });
    const href = s => p.evaluate(s => [...document.querySelectorAll(s)].map(a => a.href), s);
    assert.deepEqual(await href('#rhSerit a'), BEKLENEN);
    // Sıra: Sandık (varsa Manşet) hemen üstünde, Destekçiler Duvarı altında; Gündem yeniden dizilse de tek şerit
    const sira = await p.evaluate(() => { const k = document.getElementById('icerik'); if (!k.querySelector(':scope>#m2Manset')) k.insertAdjacentHTML('beforeend', '<div id="m2Manset">Manşet</div>'); if (!k.querySelector(':scope>#m2Gundem')) k.insertAdjacentHTML('afterbegin', '<div id="m2Gundem">Duvar</div>'); return new Promise(r => setTimeout(() => r([...k.children].map(x => x.id || x.className)), 300)); });
    const i = sira.indexOf('rhSerit'); assert.equal(sira[i - 1], 'm2Manset', sira.join()); assert.equal(sira[i + 1], 'm2Gundem', sira.join()); assert.equal(sira.filter(x => x === 'rhSerit').length, 1);
    const olcu = s => p.evaluate(s => ({ tasma: document.documentElement.scrollWidth > innerWidth + 1 || [...document.querySelectorAll(s + ' *')].some(e => e.getBoundingClientRect().right > innerWidth + 1), kucuk: [...document.querySelectorAll(s + ' a')].some(e => e.getBoundingClientRect().height < 44) }), s);
    assert.deepEqual(await olcu('#rhSerit'), { tasma: false, kucuk: false });
    assert.ok(await p.evaluate(() => { const s = document.querySelector('.rh-serit').getBoundingClientRect(), y = document.querySelector('.rh-yazi').getBoundingClientRect(), d = document.querySelector('.rh-dizi').getBoundingClientRect(); return y.top >= s.top + 3 && y.bottom <= s.bottom - 3 && y.right <= d.left; }), 'yazı şeride sığmalı');
    assert.ok(await p.evaluate(() => document.querySelector('.rh-serit').getBoundingClientRect().height) <= 58, 'şerit tek satır kalmalı');
    await p.screenshot({ path: path.join(klasor, gen + '_gundem.png') });
    // Dokununca doğru hesap ayrı pencerede bir kez açılır, oyun yerinde kalır
    for (let n = 0; n < 3; n++) {
      istek.length = 0;
      const [yeni] = await Promise.all([c.waitForEvent('page'), p.click('#rhSerit a >> nth=' + n)]);
      await yeni.waitForLoadState(); assert.equal(yeni.url(), BEKLENEN[n]); assert.equal(istek.filter(u => u === BEKLENEN[n]).length, 1); await yeni.close();
      assert.ok(await p.$('#rhSerit'));
    }
    await p.evaluate(() => sekmeAc('k_ben')); await p.waitForSelector('#rhKart .rh-satir');
    assert.deepEqual(await href('#rhKart a'), BEKLENEN); assert.deepEqual(await olcu('#rhKart'), { tasma: false, kucuk: false });
    await p.waitForTimeout(500); await (await p.$('#rhKart')).scrollIntoViewIfNeeded(); await p.screenshot({ path: path.join(klasor, gen + '_hesabim.png') });
    // Sunucudan değişen ad açık ekrana yansır; boş ad gizlenir; bozuk/zararlı değer bağlantı olmaz
    await p.evaluate(async () => { window.__ayar = { hesap_x: '@yenihesap', hesap_tiktok: null, hesap_instagram: 'a"onclick=1' }; await uygulamaAyarYukle(); });
    assert.deepEqual(await href('#rhKart a'), ['https://x.com/yenihesap']);
    assert.deepEqual(kotu, []); await c.close(); console.log(gen + ' px tamam');
  }
  await b.close();
})().catch(e => { console.error(e); process.exit(1); });
