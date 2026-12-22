// Genel anket arayüz testi (sahte RPC; 390 ve 320 px) — 17.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/genel_anket_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/genel_anket_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__oy = null; W.__son = []; W.__evre = 'acik';
  const iso = x => new Date(x).toISOString();
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]); const t = Date.now();
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(t) };
    if (fn === 'genel_anket_durum' || fn === 'genel_anket_oyla') {
      if (fn === 'genel_anket_oyla') { if (W.__oy != null) throw new Error('Bu ankette oyunu zaten kullandın.'); W.__oy = a.p_secim; }
      const ac = W.__evre === 'yakinda' ? t + 3 * 36e5 : t - 36e5, kp = W.__evre === 'kapandi' ? t - 6e4 : t + 4 * 36e5 + 125e3;
      const gor = W.__oy != null || W.__evre === 'kapandi';
      return { var: true, id: 7, baslik: 'Oyun Yönetimi Soruyor', soru: 'Oyundaki eylem dinamiği devam etsin mi?', aciklama: 'Sokak eylemlerinin geleceğini sen belirle. Sonuç yönetimin kararına yol gösterecek.',
        secenekler: ['Kalsın', 'Kaldırılsın'], acilis: iso(ac), kapanis: iso(kp), simdi: iso(t), durum: W.__evre, oyum: W.__oy,
        toplam: 412 + (W.__oy != null ? 1 : 0), dagilim: gor ? [231 + (W.__oy === 0 ? 1 : 0), 181 + (W.__oy === 1 ? 1 : 0)] : null };
    }
    throw new Error('test: ' + fn);
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1400 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); sekmeAc('gundem'); });
    await p.waitForTimeout(3000); await p.evaluate(() => { if (document.getElementById('modal') && !document.getElementById('gaModal')) modalKapat(); });
    // açılış penceresi kendiliğinden gelir
    await p.waitForSelector('#gaModal .gna-sik', { timeout: 15000 });
    await p.screenshot({ path: path.join(klasor, gen + '_1_pencere.png') });
    await p.evaluate(() => modalKapat());
    await p.waitForTimeout(400);
    const ilk = await p.evaluate(() => { const ic = document.getElementById('icerik'); return ic && ic.firstElementChild && ic.firstElementChild.id; });
    assert.equal(ilk, 'gaKartYer', gen + ': kart Gündem\'in en üstünde değil');
    await p.screenshot({ path: path.join(klasor, gen + '_2_gundem.png'), clip: { x: 0, y: 0, width: gen, height: 900 } });
    const tasma = await p.evaluate(() => document.querySelector('#gaKartYer .gna-kart').scrollWidth > document.querySelector('#gaKartYer .gna-kart').clientWidth + 1);
    assert.equal(tasma, false, gen + ': kart taşıyor');
    // oy ver: onay penceresi → evet
    await p.click('#gaKartYer [data-gna-sec="0"]');
    await p.waitForSelector('#evet'); await p.screenshot({ path: path.join(klasor, gen + '_3_onay.png') });
    await p.click('#evet');
    await p.waitForSelector('#gaKartYer .gna-cubuk', { timeout: 5000 });
    await p.screenshot({ path: path.join(klasor, gen + '_4_sonuc.png'), clip: { x: 0, y: 0, width: gen, height: 900 } });
    assert.equal(await p.evaluate(() => window.__oy), 0);
    // aynı oturumda pencere yeniden açılmaz
    await p.evaluate(() => document.dispatchEvent(new Event('visibilitychange'))); await p.waitForTimeout(800);
    assert.equal(await p.evaluate(() => !!document.getElementById('gaModal')), false);
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.log('Sayfa hataları:\n' + kotu.join('\n')); }
  console.log('genel_anket_arayuz TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
