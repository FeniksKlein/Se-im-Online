// 22.12.2026 (#3322): etkin "Dava aç" penceresinde parti adına seçeneği GB'ye ve hukuk yetkili GBY'ye çıkar; Adliye önceden açılmamış olsa da.
// HTML_PATH=... node gelistirici/test/dava_parti_adina_arayuz.js [görüntü.png]
const { chromium } = require('playwright'), path = require('path'), assert = require('assert/strict');
const html = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined, args: ['--no-sandbox'] }), hata = [];
  const dene = async (ad, bayrak, hazir, bekle) => {
    const s = await b.newPage({ viewport: { width: 390, height: 844 }, locale: 'tr-TR' });
    s.on('pageerror', e => hata.push(ad + ' sayfa: ' + e.message));
    await s.route(/^https?:/, r => r.abort()); await s.goto('file://' + html); await s.waitForTimeout(900);
    await s.evaluate(({ bayrak, hazir }) => {
      const d = { ben: 'ornek', parti_id: 5, davalar: [], partiler: [{ id: 5, ad: 'Örnek Parti', kisa: 'ÖP', gb: 'x', gb_miyim: false, sozcu_muyum: false, hukuk_gby: false, ...bayrak }, { id: 6, ad: 'Diğer Parti', kisa: 'DP', gb: 'y', gb_miyim: false, hukuk_gby: false }] };
      window.cagri = [];
      API = { rpc: async (n, a) => { cagri.push({ n, a }); if (n === 'adliye_durum') return d; if (n === 'adliye_kurum_listesi') return []; if (n === 'adliye_dava_ac') return { tamam: true, id: 1 }; return {}; } };
      D.durum = { profil: { kad: 'ornek', parti: { id: 5 }, makamlar: [], cuzdan: { para: 90000 }, il: { id: 34 }, yetkiler: {} }, takvim: [] }; D.yigin = [];
      ADL = hazir ? d : {}; return adlDavaModal();
    }, { bayrak, hazir });
    await s.waitForSelector('#hiDavaci', { state: 'attached' });
    const sec = await s.$$eval('#hiDavaci option', l => l.map(o => o.textContent)), hedef = await s.$$eval('#hiHedefParti option', l => l.length);
    try { assert.equal(sec.some(x => /Örnek Parti adına/.test(x)), bekle, ad + ': ' + sec); assert.equal(hedef, 2, ad + ' davalı parti listesi'); } catch (e) { hata.push(e.message.split('\n')[0]); }
    if (bekle && sec.length > 1) {
      await s.selectOption('#hiHedefTur', 'parti'); await s.selectOption('#hiHedefParti', '6'); await s.selectOption('#hiDavaci', '5');
      if (process.argv[2] && bayrak.hukuk_gby) { await s.locator('#hiDavaci').scrollIntoViewIfNeeded(); await s.screenshot({ path: process.argv[2] }); }
      await s.fill('#hiIddia', 'Yeterince uzun bir deneme iddiası metni.'); await s.click('#hiGonder'); await s.waitForTimeout(300);
      const c = await s.evaluate(() => cagri.find(x => x.n === 'adliye_dava_ac')); if (!c || c.a.p_davaci_parti !== 5) hata.push(ad + ': parti gönderilmedi');
    }
    await s.close();
  };
  for (const hazir of [true, false]) {
    await dene('GB hazır=' + hazir, { gb_miyim: true }, hazir, true);
    await dene('hukuk GBY hazır=' + hazir, { hukuk_gby: true }, hazir, true);
    await dene('sıradan üye hazır=' + hazir, {}, hazir, false);
  }
  await b.close(); console.log(hata.length ? 'HATALAR:\n' + hata.join('\n') : 'TAMAM'); process.exit(hata.length ? 1 : 0);
})();
