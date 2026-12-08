// Milletvekili fezlekesi arayüz testi (sahte RPC; 390, 320, 1024 px) — 09.12.2026
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/mv_fezleke_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/mv_fezleke_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const sa = (n) => new Date(Date.now() + n * 36e5).toISOString(), U = 'İhale dosyasında adı geçen şirketten para alındığı iddia ediliyor. '.repeat(4);
const f = (id, asama, ad, ek) => Object.assign({ id, hedef: 'ornek_vekil', parti: 'AAA', yazan: 'uye1', suc: 'rusvet', baslik: 'İhale karşılığı para alma iddiası', asama, asama_ad: ad, asama_bit: sa(30), zaman: sa(-50), sayim: {}, katilim: 3 }, ek);
const d1 = f(1, 'genel_kurul', 'Genel Kurul oylaması', { oy_verebilirim: true, katilim: 120, sayim: { hazirlik: { kabul: 4, ret: 1, rapor: 'kaldirilsin' }, karma: { kabul: 20, ret: 9, uye: 45, rapor: 'kaldirilsin' } } });
const dosyalar = [d1, f(2, 'itiraz', 'Erteleme raporu · itiraz süresi', { itiraz_edebilirim: true }), f(3, 'aym', 'Anayasa Mahkemesi incelemesi', { oy_verebilirim: true }), f(4, 'hazirlik', 'Hazırlık Komisyonu', { hakkimda: true, savunabilirim: true }), f(5, 'ertelendi', 'Vekillik sonuna ertelendi', { asama_bit: null, sonuc: 'Genel Kurul dokunulmazlığı kaldırmadı.' })];
const panel = { ym_uyesi: true, vekil: true, gk_esik: 151, ayar: { hazirlik_saat: 48, karma_saat: 48, itiraz_saat: 24, gk_saat: 48, aym_basvuru_saat: 48, aym_karar_saat: 48 }, dosyalar,
  duyurular: [{ id: 7, hedef: 'ornek_vekil', sikayetci: 'halktan_biri', suc: 'rusvet', metin: U, delil: '<b>x</b> işlem 12345 ve mesaj kaydı', zaman: sa(-5), durum: 'bekliyor', islenebilir: true }] };
const oylar = { genel_kurul: Array.from({ length: 120 }, (_, i) => ({ kad: 'vekil_' + i, parti: i % 2 ? 'AAA' : 'BBB', oy: i % 3 ? 'kabul' : 'ret' })), hazirlik: [{ kad: 'v1', parti: 'AAA', oy: 'kabul', gerekce: 'Deliller yeterli.' }, { kad: 'v2', oy: null }] };
const detay = {}; dosyalar.forEach(x => detay[x.id] = Object.assign({ gk_esik: 151, isnat: U, deliller: 'Banka dökümü <img src=x onerror=window.__xss=1>', hukuki: U, savunma: null, oylar }, x));
const R = { durum: { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {} }, mv_fezleke_panel: panel };
const KOPRU = `<script>window.__R=${JSON.stringify(R).replace(/</g, '\\u003c')};window.__D=${JSON.stringify(detay).replace(/</g, '\\u003c')};window.API_TEST={oturum:async()=>null,oturumDinle(){},async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);if(fn==='mv_fezleke_detay')return __D[a.p_id];if(fn==='mv_fezleke_yaz')return{id:9};return __R[fn]||{tamam:true}}}</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1900 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(2300);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; window.adliyeEkrani = adliyeEkrani = async () => {}; window.devletEkrani = devletEkrani = async () => {}; window.__son = []; });
    assert.ok(await p.evaluate(() => meclisYasamaHtml._mvf === true), 'Meclis › Yasama bağı yok');
    const ekran = async (ad) => {
      await p.waitForTimeout(350);
      const x = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *')].filter(e => e.getBoundingClientRect().right > w + 1).slice(0, 3).map(e => e.className + ':' + e.tagName).concat([...document.querySelectorAll('.modal input,.modal textarea,.modal select')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).map(e => 'kucuk:' + e.id)); });
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: true }); if (x.length) kotu.push(gen + ' ' + ad + ' ' + x);
    };
    const son = (fn) => p.evaluate((fn) => ((window.__son || []).filter(x => x[0] === fn).pop() || [])[1], fn);
    const kapat = () => p.evaluate(() => modalKapat());
    await kapat(); for (const yer of ['meclis', 'adliye']) { await p.evaluate((y) => { modalKapat(); iskelet('Deneme', mvFezlekeHtml(__R.mv_fezleke_panel, y)); }, yer); await ekran('1_' + yer); }
    await p.evaluate(() => mvFezlekeAc(1)); await ekran('2_genel_kurul'); await p.click('[data-oy="cekimser"]'); await p.waitForTimeout(200); assert.deepEqual(await son('mv_fezleke_oy'), { p_id: 1, p_oy: 'cekimser', p_gerekce: null });
    await p.evaluate(() => mvFezlekeAc(3)); await ekran('3_aym'); assert.equal(await p.locator('[data-oy="cekimser"]').count(), 0); await p.click('[data-oy="kabul"]'); assert.equal((await son('mv_fezleke_oy')).p_id, 1, 'gerekçesiz AYM oyu gitti');
    await p.fill('#mvfOyGer', 'Savunma hakkı tanınmadan karar verilmiştir.'); await p.click('[data-oy="kabul"]'); await p.waitForTimeout(200); assert.equal((await son('mv_fezleke_oy')).p_id, 3);
    await p.evaluate(() => mvFezlekeAc(2)); await p.waitForTimeout(200); await p.click('[data-is="itiraz"]'); await p.fill('#mvfIt', 'kısa'); await p.click('#mvfGonder'); assert.equal(await son('mv_fezleke_itiraz'), undefined);
    await p.fill('#mvfIt', 'Dosyadaki deliller Genel Kurulda görüşülmeli.'); await p.click('#mvfGonder'); await p.waitForTimeout(200); assert.equal((await son('mv_fezleke_itiraz')).p_id, 2);
    await p.evaluate(() => mvFezlekeAc(4)); await p.waitForTimeout(200); await p.click('[data-is="savunma"]'); await p.fill('#mvfSav', 'İddialar doğru değildir, belgeler ektedir.'); await p.click('#mvfGonder'); await p.waitForTimeout(200); assert.equal((await son('mv_fezleke_savunma')).p_id, 4);
    await p.evaluate(() => mvSucDuyurusu()); await ekran('4_duyuru'); await p.fill('#mvfHedef', 'ornek_vekil'); await p.fill('#mvfMetin', U); await p.click('#mvfGonder'); await p.waitForTimeout(200); assert.equal((await son('mv_suc_duyurusu')).p_hedef, 'ornek_vekil');
    await p.evaluate(async () => { await adliyeHtml().catch(() => {}); mvFezlekeYaz(7); }); await p.waitForTimeout(200); assert.equal(await p.inputValue('#mvfHedef'), 'ornek_vekil', 'duyurudan doldurma'); await ekran('5_fezleke');
    await p.fill('#mvfBas', 'İhale karşılığı para alma iddiası'); await p.fill('#mvfHuk', U); await p.click('#mvfGonder'); await p.waitForTimeout(200); assert.equal((await son('mv_fezleke_yaz')).p_duyuru, 7);
    await kapat(); assert.equal(await p.evaluate(() => window.__xss), undefined, 'XSS'); await p.close();
  }
  await b.close(); if (kotu.length) { console.error(kotu.join('\n')); process.exit(1); } console.log('TAMAM mv_fezleke_arayuz');
})().catch(e => { console.error(e); process.exit(1); });
