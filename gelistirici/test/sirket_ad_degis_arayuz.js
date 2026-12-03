// Şirket adı değiştirme arayüz testi (sahte RPC; 390 ve 320 px) — 03.12.2026
// Şirket › Özet'te "Şirket adı" kartı; ücretsiz düzeltme; jeton/harç seçimi; 7 gün beklemede düğme yok;
// yetkisiz ortakta kart yok; eski sunucuda (RPC yok) hiçbir şey eklenmez; taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sirket_ad_degis_arayuz.js   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');

(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.sirketTekSirketEkrani === 'function' && window.sirketTekSirketEkrani._sad && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      window.calls = []; window.V = { ad: 'Şaylığ', yetkili: true, ucretsiz: true, ucretsiz_bitis: new Date(Date.now() + 5 * 3600e3).toISOString(), bekleme_bitis: null, harc: 50000, jeton: 0, gecmis: [] };
      window.ESKI = false;
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ESKI && /^sirket_ad_/.test(ad)) throw new Error('function public.' + ad + ' does not exist');
        if (ad === 'sirket_ad_bilgi') return V;
        if (ad === 'sirket_ad_degistir') { V = Object.assign({}, V, { gecmis: [{ eski: V.ad, yeni: a.p_ad, zaman: new Date().toISOString() }], ad: a.p_ad, ucretsiz: false, bekleme_bitis: new Date(Date.now() + 7 * 864e5).toISOString() }); return Object.assign({ odeme: a.p_odeme, tutar: a.p_odeme === 'para' ? 50000 : 0 }, V); }
        if (ad === 'ortak_sirket_panel') return { sirketler: [{ id: 475, ad: V.ad, sektor: 'tarim', benim_pay: 100, sermaye: 445000, kasa: 105000, ortaklar: [] }] };
        if (ad === 'sirket_kasa_bilgi') return { bakiye: 80000 };
        if (ad === 'sirket_yerleri') return { yonetici: true, merkez: { il: 'Kocaeli' }, subeler: [] };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: new Date().toISOString(), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 41, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const et = (m) => gen + 'px · ' + m;
    const temizle = async () => { for (let i = 0; i < 4; i++) { const v = await page.evaluate(() => { const m = document.getElementById('modal'); if (m && !m.querySelector('#sadYeni')) { modalKapat(); return true; } return false; }); if (!v) break; await page.waitForTimeout(150); } };
    const tikla = async (sel) => { await temizle(); await page.$eval(sel, b => b.click()); };
    const tasma = async () => page.evaluate(() => [...document.querySelectorAll('#icerik *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).length);

    // 1) Ücretsiz düzeltme kartı
    await page.evaluate(() => sirketTekSirketEkrani(475, 'genel'));
    await page.waitForSelector('#sadKart');
    assert.match(await page.textContent('#sadKart'), /bir kez ücretsiz/, et('ücretsiz metni'));
    assert.equal(await tasma(), 0, et('kart taşma'));
    await tikla('#sadBtn');
    await page.waitForSelector('#sadYeni');
    assert.equal(await page.$('#sadOdeme'), null, et('ücretsizde ödeme seçimi yok'));
    await page.fill('#sadYeni', 'Şaylığ Group');
    await page.$eval('#sadOnay', b => b.click());
    await page.waitForFunction(() => calls.some(c => c.ad === 'sirket_ad_degistir'));
    const c1 = await page.evaluate(() => calls.find(c => c.ad === 'sirket_ad_degistir').a);
    assert.deepEqual(c1, { p_sirket: 475, p_ad: 'Şaylığ Group', p_odeme: 'ucretsiz' }, et('ücretsiz çağrı'));
    // 2) 7 gün bekleme: düğme yok, önceki ad görünür
    await page.waitForFunction(() => { const k = document.getElementById('sadKart'); return k && /7|tarihinden sonra/.test(k.textContent) && !document.getElementById('sadBtn'); });
    assert.match(await page.textContent('#sadKart'), /Önceki adlar: Şaylığ/, et('geçmiş'));
    // 3) Ücretli: jeton yok → harç seçili, jeton seçeneği kapalı
    await page.evaluate(() => { V = Object.assign({}, V, { bekleme_bitis: null, ucretsiz: false, jeton: 0 }); calls.length = 0; return sirketTekSirketEkrani(475, 'genel'); });
    await page.waitForSelector('#sadBtn');
    await tikla('#sadBtn'); await page.waitForSelector('#sadOdeme');
    assert.equal(await page.$eval('#sadOdeme', s => s.value), 'para', et('jetonsuz harç seçili'));
    assert.equal(await page.$eval('#sadOdeme option[value=jeton]', o => o.disabled), true, et('jeton kapalı'));
    assert.equal(await tasma(), 0, et('pencere taşma'));
    await page.fill('#sadYeni', 'Şaylığ Holding'); await page.$eval('#sadOnay', b => b.click());
    await page.waitForFunction(() => calls.some(c => c.ad === 'sirket_ad_degistir'));
    assert.equal(await page.evaluate(() => calls.find(c => c.ad === 'sirket_ad_degistir').a.p_odeme), 'para', et('harç çağrısı'));
    // 4) Jeton varsa jeton seçili
    await page.evaluate(() => { V = Object.assign({}, V, { bekleme_bitis: null, ucretsiz: false, jeton: 2 }); return sirketTekSirketEkrani(475, 'genel'); });
    await page.waitForSelector('#sadBtn'); await tikla('#sadBtn'); await page.waitForSelector('#sadOdeme');
    assert.equal(await page.$eval('#sadOdeme', s => s.value), 'jeton', et('jeton seçili'));
    await page.evaluate(() => modalKapat());
    // 5) Yetkisiz ortak ve eski sunucu: kart yok
    await page.evaluate(() => { V = Object.assign({}, V, { yetkili: false }); return sirketTekSirketEkrani(475, 'genel'); });
    await page.waitForTimeout(400); assert.equal(await page.$('#sadKart'), null, et('yetkisizde kart yok'));
    await page.evaluate(() => { ESKI = true; V.yetkili = true; return sirketTekSirketEkrani(475, 'genel'); });
    await page.waitForTimeout(400); assert.equal(await page.$('#sadKart'), null, et('eski sunucuda kart yok'));
    assert.ok(await page.$('#icerik .kart'), et('şirket ekranı yine çizildi'));
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hataları: ' + hatalar.join(' | '));
  console.log('sirket_ad_degis_arayuz: tamam (390 + 320 px)');
})().catch(e => { console.error(e); process.exit(1); });
