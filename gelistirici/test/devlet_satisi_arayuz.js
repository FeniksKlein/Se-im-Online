// Devlet Satışı ekranı. Ağ yok; sahte RPC; kurgusal veri. NODE_PATH=/opt/npm-tools/node_modules CHROME_PATH=... node test/devlet_satisi_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, ''), shot = process.argv[2];
const S = h => new Date(Date.now() + h * 3600e3).toISOString();
const L = (id, ad, ek) => Object.assign({ id, ad, sektor: 'sanayi', il: 'İstanbul', tur: 1, sermaye: 500000, kasa: 126000, kar7: 60374, borc: 0, sube: 2, calisan: 0, deger: 729000, taban: 511000, bit: S(5), durum: 'acik', en_yuksek: null, teklif_sayisi: 0, lider: null, lider_benim: false, en_az: 511000, teklifim: null }, ek || {});
const LOTLAR = [L(1, 'Çok Uzun Adlı Perakende ve Toptan Ticaret Sanayi Limited Şirketi'), L(2, 'Deneme <b>Market</b>', { en_yuksek: 600000, teklif_sayisi: 3, lider: 'Rakip', teklifim: 560000, en_az: 618000 }), L(3, 'Lider Medya', { en_yuksek: 300000, teklif_sayisi: 1, lider: 'Deniz', lider_benim: true, teklifim: 300000, en_az: 309000 })];
const ANA = { simdi: S(0), acik: true, saat: 20, gunluk: 5, kisi_gun: 30, lotlar: LOTLAR, sirada: 27, sonuclar: [{ ad: 'Satılan A.Ş.', durum: 'satildi', bedel: 420000, alici: 'Rakip', zaman: S(-3) }, { ad: 'Kalan Ltd.', durum: 'satilmadi', zaman: S(-3) }], cuzdan: 900000, hak: { hak: 3, kullanilan: 1 } };
(async () => {
  const b = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) }), hatalar = [];
  try { for (const w of [390, 320]) {
    const p = await b.newPage({ viewport: { width: w, height: 844 }, isMobile: true, locale: 'tr-TR' }); p.on('pageerror', e => hatalar.push(w + ': ' + e.message)); await p.route('**/*', r => r.abort()); await p.setContent(html);
    await p.waitForFunction(() => typeof devletSatisEkrani === 'function' && typeof sekmeAc === 'function');
    await p.evaluate(({ ANA, LOTLAR }) => { window.calls = []; window.engel = null;
      API = { rpc: async (ad, a) => { calls.push({ ad, a }); if (ad === 'devlet_satis_ekrani') return structuredClone(ANA); if (ad === 'devlet_satis_lot') return Object.assign(structuredClone(LOTLAR.find(x => x.id === a.p_lot)), { cuzdan: 900000, engel: window.engel, teklifler: a.p_lot === 2 ? [{ kim: 'Rakip', tutar: 600000, zaman: new Date().toISOString(), durum: 'lider' }] : [] });
        if (ad === 'devlet_satis_teklif') return Object.assign(structuredClone(LOTLAR.find(x => x.id === a.p_lot)), { en_yuksek: a.p_tutar, lider: 'Deniz', lider_benim: true, teklif_sayisi: 4, teklifim: a.p_tutar, en_az: a.p_tutar + 20000, cuzdan: 900000 - a.p_tutar, teklifler: [] }); return null; } };
      D.durum = { profil: { kad: 'Deniz', il_id: 34, il_ad: 'İstanbul', makamlar: [], cuzdan: { para: 900000 } } }; }, { ANA, LOTLAR });
    const t = () => p.evaluate(() => document.querySelector('#icerik').innerText), tas = async a => { const n = await p.evaluate(() => document.documentElement.scrollWidth - innerWidth); assert.ok(n <= 1, `${a} ${w}px taşma ${n}`); }, foto = async a => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await p.screenshot({ path: path.join(shot, a + '_' + w + '.png') }); } };
    assert.equal(await p.evaluate(() => DVS.acik()), false); await p.evaluate(() => { UZAKTAN.durum.moduller.devlet_satisi = true; }); assert.equal(await p.evaluate(() => DVS.acik()), true);
    await p.evaluate(() => { D.sekme = 'ekonomi'; D.yigin = []; DVS.ac(); }); await p.waitForSelector('button.dvs-kart'); let m = await t();
    assert.equal(await p.locator('button.dvs-kart').count(), 3); assert.match(m, /Teklifin geçildi/); assert.match(m, /En yüksek teklif sende/); assert.match(m, /27 şirket daha/); assert.match(m, /Deneme <b>Market<\/b>/); assert.doesNotMatch(m, /undefined|NaN|null/); await tas('Ana'); await foto('ana');
    await p.locator('button.dvs-kart').nth(1).click(); await p.waitForSelector('#dvsTutar'); m = await t(); assert.doesNotMatch(m, /undefined|NaN|null/); assert.equal(await p.inputValue('#dvsTutar'), '618.000'); await tas('Lot'); await foto('lot');
    await p.fill('#dvsTutar', '617999'); await p.click('#dvsVer'); assert.equal(await p.evaluate(() => calls.filter(c => c.ad === 'devlet_satis_teklif').length), 0);
    await p.fill('#dvsTutar', '950000'); await p.click('#dvsVer'); assert.equal(await p.evaluate(() => calls.filter(c => c.ad === 'devlet_satis_teklif').length), 0);
    await p.fill('#dvsTutar', '650000'); assert.equal(await p.inputValue('#dvsTutar'), '650.000'); await p.click('#dvsVer'); await p.waitForSelector('#evet'); await foto('onay'); await p.click('#evet'); await p.waitForTimeout(300);
    assert.deepEqual(await p.evaluate(() => calls.filter(c => c.ad === 'devlet_satis_teklif').pop().a), { p_lot: 2, p_tutar: 650000 }); assert.match(await t(), /Teklifimi yükselt/);
    await p.evaluate(() => { window.engel = 'Şirket hakkın dolu (3/3).'; DVS.lot(1); }); await p.waitForSelector('.dvs-uyar'); assert.equal(await p.locator('#dvsTutar').count(), 0); await tas('Engel'); await foto('engel');
    await p.evaluate(() => geriGit()); await p.waitForTimeout(200);
    await p.close(); }
    assert.deepEqual(hatalar.filter(x => !/ResizeObserver/.test(x)), []); console.log('devlet_satisi_arayuz: TAMAM');
  } finally { await b.close(); }
})().catch(e => { console.error(e); process.exit(1); });
