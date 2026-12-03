// Cumhurbaşkanlığı Sözcüsü kartı arayüz testi (sahte RPC; 390, 320 px) — 03.12.2026
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/cb_sozcu_arayuz.js
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/cb_sozcu_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const MODUL = fs.readFileSync(path.join(__dirname, '../www/cb_sozcu.js'), 'utf8');
const sozcu = { kad: 'Nazimcan', ad: 'Nazım Can', parti: null, bas: new Date().toISOString() };
const R = {
  durum: { profil: { kad: 'mehmetemincelik', yonetici: false, il_id: 34, yetkiler: {}, cuzdan: { para: 1e6 }, makamlar: [{ tur: 'cb' }] }, okunmamis: { bildirim: 0, ozel: 0 } },
  hukumet_sozcu_panel: { sozcu: null, yetkili: true, yurutme_unvan: 'Cumhurbaşkanı', benim: false, bugun: 0, gunluk_sinir: 6, aciklamalar: [] },
  cb_sozcu_panel: { sozcu, yetkili: true, yurutme_unvan: 'Cumhurbaşkanı', benim: false, bugun: 0, gunluk_sinir: 6,
    aciklamalar: [{ id: 1, baslik: 'Cumhurbaşkanlığından açıklama', metin: 'Deneme metni', zaman: new Date().toISOString(), kad: 'Nazimcan' }] },
  kabine: { yurutme_benim: false, bakanlar: [] }, ulke_karnesi: {}, bos_makamlar: [], siyasi_sistem: {},
  cb_sozcu_adaylari: [{ kad: 'Karadeniz', ad: 'Kara Deniz', il: 'Trabzon', gorev: 'Milletvekili' }],
  cb_sozcu_ata: { durum: 'bekliyor', teklif_id: 3, aday: 'Karadeniz' }
};
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hata = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 844 } }); const he = []; p.on('pageerror', e => he.push(e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(600);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; window.__son = []; });
    // Pakette modül yüklü mü? Sonra Hükümet ekranının geri kalanından bağımsız denemek için sade bir hukumetHtml üstüne yeniden kur.
    assert.equal(await p.evaluate(() => typeof window.cbsAtaAc), 'function', 'modül pakette yüklenmemiş');
    await p.evaluate(m => { window.hukumetHtml = hukumetHtml = async () => '<div class="kart hukumet-sozcu"><h2>Hükümet Sözcüsü</h2></div><div class="kart"><h2>Kabine</h2></div>'; delete window.cbsAtaAc; (0, eval)(m); }, MODUL);
    const govde = await p.evaluate(async () => { try { return await hukumetHtml(); } catch (e) { return 'HATA ' + e.message; } });
    assert.ok(!govde.startsWith('HATA'), govde);
    const icbs = govde.indexOf('kart cb-sozcu'), ihs = govde.indexOf('kart hukumet-sozcu');
    assert.ok(icbs >= 0, 'CB sözcüsü kartı yok'); assert.ok(ihs < 0 || icbs < ihs, 'kart Hükümet Sözcüsü kartının üstünde değil');
    assert.ok(govde.includes('Nazım Can') && govde.includes('Cumhurbaşkanlığından açıklama'), 'içerik eksik');
    await p.evaluate(g => { let c = document.getElementById('icerik'); if (!c) { c = document.createElement('main'); c.id = 'icerik'; document.body.innerHTML = ''; document.body.appendChild(c); } c.innerHTML = g; }, govde); await p.waitForTimeout(200);
    await p.screenshot({ path: `${klasor}/${gen}_kart.png`, fullPage: true });
    await p.evaluate(() => cbsAtaAc()); await p.fill('#cbsara', 'kara'); await p.waitForTimeout(600);
    await p.click('#cbsliste [data-kad="Karadeniz"]'); await p.waitForTimeout(400);
    const son = await p.evaluate(() => (window.__son || []).filter(x => x[0] === 'cb_sozcu_ata').pop());
    assert.deepEqual(son && son[1], { p_kad: 'Karadeniz' }, 'teklif çağrısı');
    const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *')].filter(x => x.getBoundingClientRect().right > w + 1).length; });
    if (tas) hata.push(gen + ' taşma ' + tas);
    if (he.length) hata.push(gen + ' sayfa hatası ' + he.join(' | '));
    console.log(gen, 'tamam'); await p.close();
  }
  await b.close(); if (hata.length) { console.error(hata.join('\n')); process.exit(1); } console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
