// 18.12.2026 (20.12.2026 güncel: ihbar + üyelerin gizli oyu) · Tarafsızlık incelemesi: üye satırındaki düğme, Makamım kısayolu, boş delille gönderim (sahte RPC; 390 ve 320 px).
// Önce: node gelistirici/build/derle.js · Çalıştır: node gelistirici/test/ym_sorusturma_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/ym_sorusturma_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = [];
  const M = { ayar: {}, uyeler: [{ sira: 1, kaynak: 'cb', kad: 'Başkan Yargıç', gorev_bit: new Date(Date.now() + 9e8).toISOString() }, { sira: 2, kaynak: 'baro', kad: null }, { sira: 3, kaynak: 'meclis', kad: 'Üçüncü Üye', gorev_bit: new Date(Date.now() + 9e8).toISOString() }],
    sorusturma_acabilir: true, ym_tamsayi: 3, ym_gerekli: 2, sorusturmalar: [], cb_miyim: false };
  W.__M = M;
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [{ tur: 'cb_yardimcisi' }] }, okunmamis: {}, takvim: [], simdi: new Date().toISOString() };
    if (fn === 'adliye_mahkeme') return M;
    if (fn === 'ym_sorusturma_ac') return { tamam: true, id: 1 };
    if (fn === 'ym_sorusturma_karar') return { tamam: true, sonuc: null };
    throw new Error('test: ' + fn);
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1200 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); ADL = { mahkeme: window.__M }; iskelet('Adliye', adlMahkemeHtml(window.__M) + adlSorusturmaHtml(window.__M)); });
    // 1) Mahkeme başkanının adının altında doğrudan düğme
    const dugmeler = await p.$$eval('#icerik button', l => l.map(x => x.textContent.trim()));
    assert.ok(dugmeler.includes('Mahkeme başkanı hakkında ihbarda bulun'), gen + ': başkan satırında düğme yok');
    assert.ok(dugmeler.includes('Bu üye hakkında ihbarda bulun'), gen + ': üye satırında düğme yok');
    assert.equal(await p.evaluate(() => document.documentElement.scrollWidth > window.innerWidth + 1), false, gen + ': ekran yana taşıyor');
    await p.waitForTimeout(1500); await p.screenshot({ path: path.join(klasor, gen + '_1_mahkeme.png') });
    // 2) Üçüncü üyenin düğmesi pencereyi o üye seçili açar
    await p.click('text=Bu üye hakkında ihbarda bulun'); await p.waitForSelector('#adlSrUye');
    assert.equal(await p.$eval('#adlSrUye', s => s.value), '3');
    await p.evaluate(() => modalKapat());
    // 3) Makamım kısayolu: Mahkeme başkanı seçili açılır; delil boşken gönderilir
    await p.evaluate(() => { const d = document.createElement('div'); d.innerHTML = '<button type="button" data-dk-ymsor="1" id="tKisayol">kısayol</button>'; document.getElementById('icerik').appendChild(d); });
    await p.click('#tKisayol'); await p.waitForSelector('#adlSrUye');
    assert.equal(await p.$eval('#adlSrUye', s => s.value), '1', gen + ': kısayol Mahkeme başkanını seçmedi');
    await p.fill('#adlSrGerekce', 'Görevdeki Cumhurbaşkanı dışında birine açıkça Cumhurbaşkanım diyerek taraf tuttu.');
    await p.waitForTimeout(700); await p.screenshot({ path: path.join(klasor, gen + '_2_pencere.png') });
    await p.click('#adlSrGonder'); await p.waitForTimeout(600);
    const cagri = await p.evaluate(() => window.__son.filter(x => x[0] === 'ym_sorusturma_ac').pop());
    assert.ok(cagri, gen + ': soruşturma isteği gitmedi');
    assert.equal(cagri[1].p_sira, 1); assert.equal(cagri[1].p_deliller, '');
    // 4) Üye gözüyle: süren incelemede "Gizli oyunu kullan" düğmesi, oy isteği gider; CB'ye karar düğmesi yok
    await p.evaluate(() => { const M = window.__M; M.sorusturmalar = [{ id: 7, sira: 1, uye: 'Başkan Yargıç', acan: 'Vatandaş X', acan_unvan: 'Vatandaş', gerekce: 'g'.repeat(40), bas: new Date().toISOString(), savunma_son: new Date(Date.now()-6e4).toISOString(), savunma: null, karar_son: new Date(Date.now()+9e7).toISOString(), durum: 'acik', oylama_acik: true, oy_verebilir: true, karar_verilebilir: true, oy_sayisi: 0, secmen: 2 }];
      M.cb_miyim = false; iskelet('Adliye', adlMahkemeHtml(M) + adlSorusturmaHtml(M)); });
    assert.ok(await p.$('text=Gizli oyunu kullan'), gen + ': üyede oy düğmesi yok');
    await p.click('text=Gizli oyunu kullan'); await p.waitForSelector('#adlSrKarar');
    await p.selectOption('#adlSrKarar', 'uyari'); await p.click('#adlSrKararGonder'); await p.waitForTimeout(600);
    const oy = await p.evaluate(() => window.__son.filter(x => x[0] === 'ym_sorusturma_karar').pop());
    assert.ok(oy && oy[1].p_karar === 'uyari' && oy[1].p_id === 7, gen + ': oy isteği gitmedi');
    await p.evaluate(() => { modalKapat(); const M = window.__M; M.sorusturmalar[0].oy_verebilir = false; M.sorusturmalar[0].karar_verilebilir = false; M.cb_miyim = true; iskelet('Adliye', adlMahkemeHtml(M) + adlSorusturmaHtml(M)); });
    assert.equal(await p.$('text=Gizli oyunu kullan'), null, gen + ': CB\'ye oy/karar düğmesi görünüyor');
    await p.screenshot({ path: path.join(klasor, gen + '_3_oylama.png') });
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.log('Sayfa hataları:\n' + kotu.join('\n')); process.exit(1); }
  console.log('ym_sorusturma_arayuz TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
