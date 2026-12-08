// 08.12.2026 · Beta grubu geri bildirimleri arayüz testi (sahte RPC; 390 ve 320 px, canlıya bağlanmaz).
// Valiler Kararnamesi, vali unvanı + maaş notu, Rekabet Panosu yeni sekmeler, bakanlığa hukuk danışmanlığı teklifi.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/beta_geri_bildirim_arayuz.js [ekran_klasörü]   (önce node gelistirici/build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist'), klasor = process.argv[2];
const veri = require('./veri/gorunum_ornek.js');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => r.request().url().startsWith('http://oyun.test/index.html') ? r.fulfill({ status: 200, body: fs.readFileSync(path.join(KOK, 'index.html')), contentType: 'text/html' }) : r.abort());
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate((v) => {
      const s = h => new Date(Date.now() + h * 3600e3).toISOString();
      window.calls = [];
      window.KAR = { yetkili: true, bekleme_gun: 30, en_az: 5, sonraki: null, son: null, valiler: ['Ali', 'Veli', 'Can', 'Ece', 'Su'].map((x, i) => ({ vali: x, il: ['Kocaeli', 'Ankara', 'Trabzon', 'Afyonkarahisar', 'Kahramanmaraş'][i], puan: 90 - i * 9 })) };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'vali_durum') return { simdi: s(0), harc: 25000, hesap_uygun: true, cb: true, gunluk_maas: 10496, akademi: {}, havuz: null, gorevim: null, adaylar: [], valiler: [{ il_id: 41, il: 'Kocaeli', vali: 'Ali', bas: s(-20) }], iller: [{ id: 41, ad: 'Kocaeli' }, { id: 6, ad: 'Ankara' }], gecmis: [] };
        if (ad === 'vali_kararname_durum') return JSON.parse(JSON.stringify(KAR));
        if (ad === 'vali_kararname') { KAR.sonraki = s(720); KAR.son = { imzalayan: 'CB', makam: 'Cumhurbaşkanı', gerekce: a.p_gerekce, vali_sayi: 5, zaman: s(0), liste: [] }; return KAR; }
        if (ad === 'rekabet_paneli') return { zaman: s(0), oyuncu: [], sirket: [], kar: [], satis: [], takipci: [], mulk: [], kidem: [{ ad: 'Kıdemli', deger: 212.4 }], vergi: [{ ad: 'Mükellef', deger: 90000 }], vergi_sirket: [{ ad: 'Vergi A.Ş.', deger: 450000 }] };
        if (ad === 'adliye_kurum_listesi') return [{ tur: 'sirket', id: 5, ad: 'Şirket A' }];
        if (ad === 'hukuk_bakanlik_listesi') return [{ id: 4, ad: 'Hazine ve Maliye Bakanlığı' }];
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (v.rpc[ad] != null) return JSON.parse(JSON.stringify(v.rpc[ad]));
        if (/liste|lar$|ler$|listesi|durumlari|lerim$|larim$/.test(ad)) return [];
        return {};
      } };
      const pr = Object.assign({}, v.profil, { gb: false, gby: false, parti: null, makamlar: [{ tur: 'Vali', il_id: 61, il_ad: 'Trabzon', bas: s(-5), kaynak: 'atama', gunluk_maas: 10496 }] });
      D.durum = { profil: pr, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } }; D.yigin = [];
    }, veri);
    const foto = async ad => { if (klasor) await page.screenshot({ path: path.join(klasor, `${ad}_${gen}.png`), fullPage: true }); };
    const tasma = async ad => assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1), ad + ' taşma');
    // 1) Valiler Kararnamesi
    await page.evaluate(() => ekranAc(valilikEkrani)); await page.waitForSelector('#vlKararname', { state: 'attached' });
    await page.evaluate(() => { const b = [...document.querySelectorAll('#vlKok button')].find(x => /^\s*Atama/.test(x.textContent)); if (b) b.click(); }); await page.waitForTimeout(300);
    await page.fill('#vlKarGerekce', 'kısa'); await page.click('#vlKararname button.btn'); await page.waitForTimeout(150);
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'vali_kararname').length), 0, 'Kısa gerekçe gitmez');
    await page.fill('#vlKarGerekce', 'Valilerimizin tecrübesinden farklı illerde yararlanılması'); await foto('kararname'); await tasma('kararname');
    await page.click('#vlKararname button.btn'); await page.click('#modal #evet'); await page.waitForTimeout(600);
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'vali_kararname').length), 1, 'Kararname gitti');
    assert.equal(await page.locator('#vlKarGerekce').count(), 0, '30 gün beklemede form yok');
    // 2) Vali unvanı ve maaş notu
    assert.equal(await page.evaluate(() => makamYaz(D.durum.profil.makamlar[0])), 'Trabzon Valisi');
    await page.evaluate(() => sekmeAc('gundem')); await page.waitForTimeout(1500);
    const g = await page.evaluate(() => (document.querySelector('[data-pa-hero="gundem"]') || document.getElementById('icerik')).textContent);
    assert.match(g, /Trabzon Valisi/, 'Gündem kartında unvan'); assert.doesNotMatch(g, /Vatandaş · Bağımsız/); await foto('gundem');
    await page.evaluate(() => ekranAc(EKRAN.hayat || hayatEkrani)); await page.waitForTimeout(900);
    assert.match(await page.evaluate(() => (document.getElementById('valiMaasNot') || {}).textContent || ''), /10\.496/, 'Vali maaşı notu'); await foto('hayat');
    // 3) Rekabet Panosu
    await page.evaluate(() => ekranAc(rekabetPanosuEkrani)); await page.waitForTimeout(400);
    for (const [k, t] of [['kidem', 'Kıdemli'], ['vergi', 'Mükellef'], ['vergi_sirket', 'Vergi A.Ş.']]) {
      await page.evaluate(x => document.querySelector(`[data-rp="${x}"]`).click(), k); assert.match(await page.textContent('#icerik .rp'), new RegExp(t)); }
    await foto('rekabet'); await tasma('rekabet');
    // 4) Bakanlığa danışmanlık
    await page.evaluate(() => hukukDanismanlikTeklif()); await page.waitForTimeout(300);
    await page.selectOption('#hbTur', 'bakanlik'); await page.selectOption('#hbGun', '30'); await page.fill('#hbUcret', '200000'); await foto('danismanlik');
    await page.click('#hbGonder'); await page.waitForTimeout(300);
    const son = await page.evaluate(() => calls.filter(c => c.ad === 'hukuk_danismanlik_teklif').pop());
    assert.equal(son.a.p_kurum_tur, 'bakanlik'); assert.equal(son.a.p_kurum_id, 4);
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, []); console.log('TAMAM');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
