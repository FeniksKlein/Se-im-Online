// Açılış ekranı testi — 26.12.2026. Dört görsel, rastgelelik, en az 2 sn, geç açılış, bozuk görsel, telefon (gömülü resmin kapanması).
// Önce: node gelistirici/build/derle.js · node gelistirici/test/acilis_ekrani_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), http = require('http'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/acilis_ekran'; fs.mkdirSync(klasor, { recursive: true });
const kok = path.join(__dirname, '../..'), html0 = fs.readFileSync(path.join(kok, 'gelistirici/dist/index.html'), 'utf8');
function sahte() {   // window.__gec: oturum cevabı kaç ms sonra gelsin
  window.SO_ACILIS_DENE = 1;
  window.API_TEST = { oturum: () => new Promise(r => setTimeout(() => r(null), window.__gec || 0)), oturumDinle() {}, async rpc(f) { throw new Error('test: ' + f); } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>');
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  if (u === '/') { r.setHeader('content-type', 'text/html; charset=utf-8'); return r.end(html); }
  const f = path.join(kok, 'docs', path.normalize(u)); if (!fs.existsSync(f) || !fs.statSync(f).isFile()) { r.statusCode = 404; return r.end(); }
  r.setHeader('content-type', f.endsWith('.webp') ? 'image/webp' : 'text/javascript'); r.end(fs.readFileSync(f));
});
(async () => {
  await new Promise(r => srv.listen(0, r)); const adres = 'http://localhost:' + srv.address().port + '/';
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined });
  const adlar = ['meclis', 'kursu', 'muhur', 'sandik'];
  async function ac({ boy = [390, 844], ad = null, gec = 0, yerli = false, engel = false, once = '' } = {}) {
    const c = await b.newContext({ viewport: { width: boy[0], height: boy[1] }, deviceScaleFactor: 2 }), p = await c.newPage(); const hata = [];
    p.on('pageerror', e => { if (/acilis/i.test(String(e.stack))) hata.push(e.message); });
    if (engel) await p.route('**/acilis/**', r => r.abort());
    await p.addInitScript(({ ad, gec, yerli, adlar, once }) => {
      window.__gec = gec; if (once) localStorage.setItem('so_acilis_son', once);
      if (ad) { localStorage.removeItem('so_acilis_son'); const o = Math.random; let ilk = true; Math.random = () => ilk ? (ilk = false, (adlar.indexOf(ad) + .5) / 4) : o(); }
      if (yerli) window.Capacitor = { isNativePlatform: () => true, getPlatform: () => 'ios', Plugins: { SplashScreen: { hide: o => { window.__gizle = (window.__gizle || 0) + 1; window.__gizleAn = Date.now(); return Promise.resolve(); } } } };
      // görselin ekranda kaldığı süreyi ölç
      new MutationObserver(() => {
        const a = document.getElementById('acilis'); if (!a) return;
        const g = a.querySelector('.ac-g'); if (g.classList.contains('var') && !window.__bas) window.__bas = Date.now();
        if (a.classList.contains('git') && !window.__son) window.__son = Date.now();
      }).observe(document, { childList: true, subtree: true, attributes: true, attributeFilter: ['class'] });
    }, { ad, gec, yerli, adlar, once });
    await p.goto(adres, { waitUntil: 'commit' }); return { c, p, hata };
  }
  const bitir = async (p, s = 25000) => { await p.waitForFunction(() => window.__son, null, { timeout: s }); await p.waitForSelector('#acilis', { state: 'detached', timeout: 3000 }); };
  const boylar = [['iphone', 390, 844], ['kucuk', 375, 667], ['dar', 360, 840], ['ipad_dik', 820, 1180], ['ipad_yatay', 1180, 820], ['pc', 1440, 810]];
  for (const ad of adlar) for (const [bad, w, h] of boylar) {
    const { c, p, hata } = await ac({ boy: [w, h], ad, gec: 1500 });
    await p.waitForSelector('#acilis .ac-g.var'); await p.waitForTimeout(700);
    assert.equal(await p.evaluate(() => SO_ACILIS.ad), ad);
    const o = await p.evaluate(() => { const y = document.querySelector('.ac-y').getBoundingClientRect(), i = document.querySelector('.ac-c').getBoundingClientRect(); return { sol: y.left, sag: innerWidth - y.right, alt: innerHeight - y.bottom, gorsel: document.querySelector('.ac-g').currentSrc }; });
    assert.ok(o.sol >= 8 && o.sag >= 8 && o.alt >= 0, bad + ' ' + ad + ' ' + JSON.stringify(o)); assert.ok(o.gorsel.includes(w / h > .62 ? '-genis' : '-dik'));
    await p.screenshot({ path: path.join(klasor, ad + '_' + bad + '.png') }); assert.deepEqual(hata, []); await c.close();
  }
  { const { c, p } = await ac(); await bitir(p); const sn = await p.evaluate(() => __son - __bas); assert.ok(sn >= 2000 && sn < 6000, 'hızlı açılış ' + sn); console.log('hızlı açılışta ekranda', sn, 'ms');
    assert.ok(await p.isVisible('text=Hesap oluştur')); await p.click('text=Giriş yap'); await c.close(); }
  { const { c, p } = await ac({ gec: 6000 }); await bitir(p); const sn = await p.evaluate(() => __son - __bas); assert.ok(sn >= 5000 && sn < 12000, 'geç açılış ' + sn); console.log('geç açılışta ekranda', sn, 'ms'); await c.close(); }
  { const { c, p } = await ac({ engel: true }); await bitir(p); console.log('bozuk görselde oyun açıldı'); assert.ok(await p.isVisible('text=Hesap oluştur')); await c.close(); }
  { const { c, p } = await ac({ yerli: true }); await bitir(p); const x = await p.evaluate(() => ({ n: __gizle, sn: __son - __gizleAn })); assert.equal(x.n, 1); assert.ok(x.sn >= 1990, 'telefonda ' + x.sn); console.log('telefonda gömülü resim kapandıktan sonra', x.sn, 'ms'); await c.close(); }
  { const { c, p } = await ac({ gec: 999999 }); await bitir(p, 30000); console.log('oyun hiç açılmazsa ekran kalktı (20 sn)'); await c.close(); }
  { // rastgelelik: aynı telefonda art arda açılış
    const c = await b.newContext(), p = await c.newPage(), say = {}; let son = null, tekrar = 0;
    await p.route('**/*', r => r.request().url() === adres ? r.fulfill({ contentType: 'text/html', body: '<!doctype html><html><head></head><body><script>window.SO_ACILIS_DENE=1</script><script>' + fs.readFileSync(path.join(kok, 'gelistirici/www/acilis_ekrani.js'), 'utf8') + '</script><div id="app"></div></body></html>' }) : r.abort());
    for (let i = 0; i < 120; i++) { await p.goto(adres); const a = await p.evaluate(() => SO_ACILIS.ad); say[a] = (say[a] || 0) + 1; if (a === son) tekrar++; son = a; }
    assert.equal(tekrar, 0); adlar.forEach(a => assert.ok(say[a] >= 15, a + ' ' + say[a])); console.log('120 açılış:', JSON.stringify(say)); await c.close(); }
  await b.close(); srv.close(); console.log('acilis_ekrani: tamam');
})().catch(e => { console.error(e); process.exit(1); });
