// 01.01.2027 · Masandaki işler: belediye başkanı, bakan, milletvekili (sahte sunucu; veri biçimi sql/zz_20270101_masa_isleri.sql ile aynı).
// node build/derle.js && CHROME=... node gelistirici/test/masa_isleri_arayuz.js [ekran-klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/masa_isleri_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined }), hatalar = [];
  for (const gen of [390, 320]) for (const rol of ['bel', 'bakan', 'mv', 'yok']) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => { if (/MSI|msi|masa_is/i.test(e.message + e.stack.slice(0, 400))) hatalar.push(gen + rol + ': ' + e.message.slice(0, 200)); });
    await page.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.MSI && typeof yonetimEkrani === 'function' && window.tbmmMerkez && window.randevuDetay, null, { timeout: 30000 });
    await page.evaluate(rol => {
      const s = h => new Date(Date.now() + h * 36e5).toISOString(); window.calls = [];
      const ISLER = {
        bel: [{ t: 'belkriz', id: 715, b: 'Çöp toplama krizi', k: 'Belediye krizi · karar ver', son: s(5) }, { t: 'cimer', n: 2, b: '2 CİMER başvurusu yanıt bekliyor', k: 'Belediyeye gelen başvurular', son: s(-30) }, { t: 'talep', id: 4, b: 'Mahalle yolu <b>talebi</b>', k: 'Görüşme talebi · Selin Arslan', son: s(40) }, { t: 'davet', n: 1, b: '1 davet yanıt bekliyor', k: 'Kabul et ya da reddet', son: s(70) }, { t: 'bilinmeyen', id: 1, b: 'x', k: 'y', son: s(1) }],
        bakan: [{ t: 'soru', n: 18, gecen: 11, b: '18 soru önergesi cevap bekliyor', k: 'Milletvekillerinin yazılı soruları', son: s(20) }, { t: 'yardim', n: 1, b: '1 belediye ödenek istiyor', k: 'Kabul et, kıs ya da reddet', son: s(90) }, { t: 'gorusme', id: 9, b: 'Liman yatırımı', k: 'Görüşme · Murat Erdem', son: s(0.03), canli: true }],
        mv: [1, 2, 3].map(i => ({ t: 'kanun', id: 3470 + i, b: 'Yatırım teşviki: Giresun, 30 gün %30 indirim', k: 'Genel Kurul oylaması · oyunu kullan', son: s(10 + i) })).concat([{ t: 'komisyon', id: 3487, b: 'Kâr Payı Stopajı: %0 → %5', k: 'Komisyon oylaması · Sanayi ve Ticaret', son: s(1) }, { t: 'fezleke', id: 15, b: 'Hakaret iddiasıyla fezleke', k: 'Dokunulmazlık dosyası · oyunu kullan', son: s(35) }, { t: 'arastirma', id: 3, b: 'Su kaynakları', k: 'Meclis araştırması · oyunu kullan', son: s(50) }]), yok: [] }[rol];
      const AD = { bel: 'Balıkesir Belediyesi', bakan: 'Ulaştırma ve Altyapı Bakanlığı', mv: 'Milletvekilliği' }[rol];
      API = { rpc: async (ad, a) => { calls.push([ad, a]);
        if (ad === 'masa_isleri') return { acik: true, simdi: s(0), makamlar: [{ tur: rol, ad: AD }], isler: ISLER, yapilan: [{ iyi: true, b: 'Ulaşım sorunu', k: 'CİMER yanıtı', z: s(-9) }, { iyi: false, b: 'Kavşakta kaza', k: 'Belediye krizi', z: s(-30) }] };
        if (ad === 'cimer') return { gelen: [], basvurularim: [], kurumlar: {} };
        if (ad === 'tbmm_sorular') return { vekilim: false, muhataplarim: ['ulastirma'], liste: [], karne: [], hedefler: [] };
        if (ad === 'belediye_sehir_paneli' || ad === 'belediye_detay_paneli') return null;
        if (ad === 'resmi_program_panel') return { makamlar: [{ makam: rol, unvan: AD, programlar: [] }], acik: [], akis: [] };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim|lerim$|larim$/.test(ad)) return [];
        return {}; } };
      D.durum = { profil: { id: 'x', il_id: 10, kad: 'deneme', makamlar: rol === 'yok' ? [] : [{ tur: rol, il_id: 10, il_ad: 'Balıkesir', bakanlik: 'ulastirma', bakanlik_ad: 'Ulaştırma' }], cuzdan: { para: 1, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.okunmamis = { bildirim: 0, ozel: 0 }; D.yigin = []; setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, rol);
    await page.waitForTimeout(3000); await page.evaluate(() => { const a = document.getElementById('acilis'); if (a) a.remove(); });
    if (rol === 'yok') { assert.equal(await page.evaluate(async () => { iskelet('x', '<div class="msTam"></div><div class="msSerit"></div>', {}); await MSI.yaz(); return document.querySelector('.msTam').innerHTML + document.querySelector('.msSerit').innerHTML + calls.filter(c => c[0] === 'masa_isleri').length; }), '0', 'makamsız oyuncuda istek de liste de olmamalı'); await page.close(); continue; }
    await page.evaluate(() => { D.sekme = 'yonetim'; return yonetimEkrani(); }); await page.waitForSelector('.msTam .msi-l button');
    const l = await page.evaluate(() => [...document.querySelectorAll('.msi-l button')].map(b => [b.dataset.msi, b.dataset.id, b.className, (b.querySelector('em') || {}).textContent]));
    console.log(gen, rol, JSON.stringify(l));
    assert.ok(!l.some(x => x[0] === 'bilinmeyen'), 'tanınmayan tür gizlenmeli'); assert.ok(!(await page.$('.msi-l b b')), 'metin kaçışlanmalı');
    if (rol === 'bel') { assert.equal(l[0][0], 'cimer'); assert.equal(l[0][3], 'süresi geçti'); assert.equal(l[1][2], 'acil'); }
    if (rol === 'bakan') { assert.equal(l[0][0], 'gorusme'); assert.equal(l[1][3], '11 tanesinin süresi geçti'); }
    if (rol === 'mv') { assert.equal(l[0][0], 'komisyon'); assert.equal(l.length, 6); }
    assert.equal(await page.evaluate(() => [...document.querySelectorAll('.msi, .msi *')].filter(x => x.getBoundingClientRect().width > 0 && x.getBoundingClientRect().right > innerWidth + 1).length), 0, 'taşma');
    await page.evaluate(() => { try { modalKapat(); } catch (_) {} document.querySelector('.msi').scrollIntoView(); }); await page.waitForTimeout(300); await page.screenshot({ path: `${klasor}/${gen}_${rol}.png` });
    const git = async (tur, rpc, bak) => { await page.evaluate(() => { calls.length = 0; D.yigin = []; return ekranAc(() => { iskelet('M', '<div class="msTam"></div>', {}); return MSI.yaz(true); }); }); await page.waitForSelector(`.msi-l [data-msi="${tur}"]`, { state: 'attached' });
      await page.evaluate(t => document.querySelector(`.msi-l [data-msi="${t}"]`).click(), tur); await page.waitForFunction(r => calls.some(c => c[0] === r), rpc, { timeout: 4000 }).catch(() => { throw new Error(tur + ' → ' + rpc + ' çağrılmadı'); }); if (bak) assert.ok(await page.evaluate(bak), tur); };
    if (rol === 'bel') { await git('belkriz', 'belediye_sehir_paneli', () => D._belediyeSehirMod === 'kriz'); await git('cimer', 'cimer', () => CIMER.sekme === 'gelen'); await git('talep', 'gorusme_detay'); await git('davet', 'bildirim_kutusu'); }
    if (rol === 'bakan') { await git('soru', 'tbmm_sorular', () => calls.some(c => c[0] === 'tbmm_sorular' && c[1].p_filtre === 'bana')); await git('yardim', 'belediye_yardim_panel'); await git('gorusme', 'gorusme_detay').catch(async () => { assert.ok(await page.evaluate(() => calls.some(c => /gorusme_|sohbet/.test(c[0]))), 'görüşme odası'); }); }
    if (rol === 'mv') { await git('kanun', 'kanun_detay', () => calls.some(c => c[0] === 'kanun_detay' && c[1].p_id === 3471)); await git('komisyon', 'komisyon_kanun'); await git('fezleke', 'mv_fezleke_detay'); await git('arastirma', 'meclis_arastirma_detay'); }
    await page.evaluate(() => { try { modalKapat(); } catch (_) {} D.yigin = []; iskelet('Meclis', '<div class="msSerit"></div>', {}); return MSI.yaz(true); }); await page.waitForSelector('.msi-s'); await page.screenshot({ path: `${klasor}/${gen}_${rol}_serit.png` });
    assert.match(await page.textContent('.msi-s'), /Masanda \d+ iş bekliyor/); await page.evaluate(() => document.querySelector('.msi-s').click()); await page.waitForSelector('.msTam .msi'); assert.match(await page.evaluate(() => document.querySelector('.ust h1').textContent), /Masandaki işler/);
    await page.evaluate(() => gorevMasasiAc()); await page.waitForSelector('#gaMasa .msi'); 
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('masa_isleri_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
