// 12.12.2026 · Mağazasız ekran güncellemesi (canli_guncelleme.js) — telefon eklentisi taklit edilerek.
// node gelistirici/test/canli_guncelleme_arayuz.js   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const KOK = path.join(__dirname, '../dist');
const SURUM = fs.readFileSync(path.join(__dirname, '../SURUM'), 'utf8').trim();
async function senaryo(browser, ad, uzak, yerli, bozuk) {
  const page = await browser.newPage();
  await page.route('**/*', r => {
    const u = new URL(r.request().url());
    if (u.hostname === 'feniksklein.github.io') return r.fulfill({ status: 200, contentType: 'application/json', body: JSON.stringify(uzak) });
    if (u.hostname !== 'oyun.test') return r.abort();
    const f = path.join(KOK, u.pathname === '/' ? '/index.html' : decodeURIComponent(u.pathname));
    if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
    let body = fs.readFileSync(f);
    if (bozuk && f.endsWith('index.html')) body = Buffer.from(String(body).replace(/function sekmeAc\(/g, 'function sekmeAcBOZUK('));
    r.fulfill({ status: 200, body, contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
  });
  await page.addInitScript((yerli) => {
    window.__k = [];
    // Gerçek eklenti (8.54.3) gibi: sağlama toplamı (checksum) olmayan indirme reddedilir.
    const kayit = (n) => (a) => { if (n === 'download' && !(a && /^[0-9a-f]{64}$/.test(a.checksum || ''))) { window.__k.push(['download-RET', '']); return Promise.reject(new Error('Checksum required')); }
      window.__k.push([n, a && (a.version || a.id || '')]); return Promise.resolve(n === 'download' ? { id: 'b1', version: a.version, status: 'pending' } : n === 'list' ? { bundles: [] } : {}); };
    window.Capacitor = { isNativePlatform: () => true, Plugins: {
      CapacitorUpdater: { notifyAppReady: kayit('notifyAppReady'), list: kayit('list'), download: kayit('download'), next: kayit('next') },
      App: { getInfo: () => Promise.resolve({ version: yerli }), addListener: () => ({}) } } };
  }, yerli);
  await page.goto('http://oyun.test/index.html');
  await page.waitForTimeout(bozuk ? 16500 : 10500);
  const k = await page.evaluate(() => window.__k);
  await page.close();
  console.log(ad, JSON.stringify(k));
  return k.map(x => x[0]);
}
(async () => {
  const b = await chromium.launch(); const h = [];
  const yeni = { surum: '2099.01.01-1', url: 'https://x/paket.zip', min_native: '1.0.25', sha256: 'A'.repeat(64).replace(/A/g, 'a') };
  let k = await senaryo(b, 'yeni paket', yeni, '1.0.25');
  if (!k.includes('notifyAppReady') || !k.includes('download') || !k.includes('next')) h.push('yeni paket indirilip sıraya alınmadı');
  if (k.includes('download-RET')) h.push('indirme sağlama toplamı olmadan istendi (telefon eklentisi reddeder)');
  k = await senaryo(b, 'sha256 yok', Object.assign({}, yeni, { sha256: undefined }), '1.0.25');
  if (k.includes('download') || k.includes('download-RET')) h.push('sha256 olmayan paket indirilmeye çalışıldı');
  k = await senaryo(b, 'aynı sürüm', Object.assign({}, yeni, { surum: SURUM }), '1.0.25');
  if (k.includes('download')) h.push('aynı sürüm yeniden indirildi');
  k = await senaryo(b, 'eski uygulama', Object.assign({}, yeni, { min_native: '1.0.30' }), '1.0.25');
  if (k.includes('download')) h.push('min_native tutmadığı hâlde indirildi');
  k = await senaryo(b, 'bozuk paket', yeni, '1.0.25', true);
  if (k.includes('notifyAppReady')) h.push('bozuk pakette notifyAppReady çağrıldı (geri dönüş olmaz)');
  await b.close();
  if (h.length) { console.log('HATALAR:\n' + h.join('\n')); process.exit(1); }
  console.log('TAMAM');
})();
