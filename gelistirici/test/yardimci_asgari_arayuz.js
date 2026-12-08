// 08.12.2026 · Yardımcı kadrosu + Asgari Ücret Tespit Komisyonu arayüz testi (sahte RPC; 390 ve 320 px, canlıya bağlanmaz).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/yardimci_asgari_arayuz.js [ekran_klasörü]   (önce node gelistirici/build/derle.js)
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
    await page.waitForFunction(() => typeof window.protokolEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate((v) => {
      const s = h => new Date(Date.now() + h * 3600e3).toISOString(); window.calls = [];
      const pr = (kod, ad, o) => Object.assign({ kod, ad, kategori: 'Kabul', aciklama: ad + ' açıklaması', kaynak: 'yok', maliyet: 0, il_mod: 'yok', hedef: false, katilim_saat: 0, etki: {}, il_etki: {}, kidem_hedef: 0, kidem_katilim: 0, nisan: null, secenekler: null, metin_ipucu: null, bekleme_saat: 24, hazir: null }, o);
      window.PNL = { acik: [], akis: [], nisanlarim: [], makamlar: [
        { makam: 'asgari_kom', unvan: 'Asgari ücret · Devlet kesimi', programlar: [pr('au_oy', 'Asgari ücret oyunu kullan', { kategori: 'Program', bekleme_saat: 0, secenekler: ['38.000 ₺ (artış yok)', '41.800 ₺ (%10 artış)'] })] },
        { makam: 'bakan', unvan: 'Sağlık Bakanı', kasa: 5, programlar: [pr('bk_yrd_ata', 'Bakan yardımcısı seç', { hedef: true, metin_ipucu: 'Ona iletmek istediğin not' }), pr('bk_kabul', 'Makamında kabul', { hedef: true, bekleme_saat: 6 })] },
        { makam: 'vali_yrd', unvan: 'Trabzon Vali Yardımcısı', programlar: [pr('vy_istifa', 'Görevden istifa et', { kategori: 'Program', bekleme_saat: 0, secenekler: ['Evet, istifa ediyorum'] })] }] };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'resmi_program_panel' || ad === 'resmi_program_yap') return JSON.parse(JSON.stringify(PNL));
        if (ad === 'resmi_programlar') return [];
        if (ad === 'ozel_yasa_durum') return { asgari: 38000, dokunulmazlik: true };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (v.rpc[ad] != null) return JSON.parse(JSON.stringify(v.rpc[ad]));
        if (/liste|lar$|ler$|listesi|durumlari|lerim$|larim$/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: Object.assign({}, v.profil, { gb: false, gby: false, parti: null, makamlar: [{ tur: 'Trabzon Vali Yardımcısı', il_id: 61, il_ad: null, bas: s(-5), kaynak: 'atama', yardimci: true, gunluk_maas: 4200 }] }), takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } }; D.yigin = [];
    }, veri);
    const foto = async ad => { if (klasor) await page.screenshot({ path: path.join(klasor, `${ad}_${gen}.png`) }); };
    const tasma = async ad => assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1), ad + ' taşma');
    const ac = async kod => { await page.evaluate(k => document.querySelector(`[data-dk-prog="${k}"]`).click(), kod); await page.waitForSelector('#dkOnay'); };
    const son = () => page.evaluate(() => calls.filter(c => c.ad === 'resmi_program_yap').pop().a);
    await page.evaluate(() => ekranAc(protokolEkrani)); await page.waitForSelector('[data-dk-prog="au_oy"]'); await foto('protokol'); await tasma('protokol');
    assert.match(await page.textContent('.dk-tum-ekran'), /Asgari Ücret Tespit Komisyonu · makam ajandası/);
    // 1) komisyon oyu
    await ac('au_oy'); assert.equal((await page.textContent('#dkOnay')).trim(), 'Oyumu kullan');
    assert.doesNotMatch(await page.textContent('.dk-form'), /0 saatte bir/); await foto('oy');
    await page.selectOption('#dkSec', '41.800 ₺ (%10 artış)'); await page.click('#dkOnay'); await page.waitForTimeout(300);
    assert.deepEqual(await son(), { p_kod: 'au_oy', p_il: null, p_hedef: null, p_metin: '41.800 ₺ (%10 artış)' });
    // 2) yardımcı teklifi, not yazmadan
    await page.evaluate(() => ekranAc(protokolEkrani)); await page.waitForSelector('[data-dk-prog="bk_yrd_ata"]');
    await ac('bk_yrd_ata'); assert.equal((await page.textContent('#dkOnay')).trim(), 'Görev teklifi gönder'); assert.match(await page.textContent('.dk-form'), /Kimi yardımcın yapacaksın/);
    await page.fill('#dkAra', 'Ali'); await foto('teklif'); await page.click('#dkOnay'); await page.waitForTimeout(300);
    assert.deepEqual(await son(), { p_kod: 'bk_yrd_ata', p_il: null, p_hedef: 'Ali', p_metin: null });
    // 3) istifa ve eski kabul davetinin metni aynı
    await page.evaluate(() => ekranAc(protokolEkrani)); await page.waitForSelector('[data-dk-prog="bk_kabul"]');
    await ac('bk_kabul'); assert.equal((await page.textContent('#dkOnay')).trim(), 'Makam daveti gönder'); await page.evaluate(() => modalKapat()); await page.waitForTimeout(400);
    await ac('vy_istifa'); await page.click('#dkOnay'); await page.waitForTimeout(300); assert.equal((await son()).p_metin, 'Evet, istifa ediyorum');
    // 4) unvan ve Yönetim sekmesi
    assert.equal(await page.evaluate(() => makamYaz(D.durum.profil.makamlar[0])), 'Trabzon Vali Yardımcısı');
    assert.equal(await page.evaluate(() => yonetimVarMi() && cimerMakamVar()), true);
    await page.evaluate(() => ekranAc(yonetimEkrani)); await page.waitForSelector('.dk-yonetim'); await foto('yonetim'); await tasma('yonetim');
    // 5) Meclis ekranında asgari ücret teklifi yok, dokunulmazlık duruyor
    await page.evaluate(() => ekranAc(ozelYasaEkrani)); await page.waitForSelector('#ozel_dokunulmazlik');
    assert.equal(await page.locator('#ozel_asgari').count(), 0); assert.match(await page.textContent('#icerik'), /Tespit Komisyonu/);
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, []); console.log('TAMAM');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
