// Kütüphanem arayüz testi (sahte RPC; 390 ve 320 px) — 23.12.2026
// NODE_PATH=... node gelistirici/test/kutuphane_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await (await browser.newContext({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' })).newPage();
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, u.pathname === '/' ? '/index.html' : decodeURIComponent(u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    // İlk girişte açılan ilgisiz duyuruları (ekonomi rehberi) kapat: hepsi 'görüldü' sayılır
    await page.addInitScript(() => { const g = Storage.prototype.getItem; Storage.prototype.getItem = function (k) { const v = g.call(this, k); return v === null && !/^kt_/.test(k) && /ekonomi|rehber|denge/i.test(k) ? '1' : v; }; });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.soKitapVitriniAc === 'function' && typeof iskelet === 'function');
    await page.evaluate(() => {
      window.calls = []; window.MOD = 'yeni';
      const metin = 'Birinci bölüm. Kasaba o sabah seçime uyandı. '.repeat(150);
      const kit = (o) => Object.assign({ tur: 'Roman', ozet: 'Özet', yazar: 'Ayşe Demir', yayinevi: 1, yayinevi_ad: 'Kurgu Yayın', durum: 'yayinda', fiyat: 300, stok: 5, satilan: 9, aldim: false, yazar_benim: false, icerik: null }, o);
      window.VITRIN = [kit({ id: 1, baslik: 'Köklerin Sesi', aldim: true, icerik: metin }), kit({ id: 2, baslik: 'Sessizliğin Bedeli' }), kit({ id: 5, baslik: 'Bozkırda Sandık', aldim: true, icerik: metin })];
      window.KUT = [{ id: 1, baslik: 'Köklerin Sesi' }, { id: 5, baslik: 'Bozkırda Sandık', imzali: true }, { id: 3, baslik: 'Vitrinden Kalkan Siyasetnamelerimizdekiler', yazar: 'Mehmet Kara' }, { id: 4, baslik: 'Kaldırılan <b>Kitap</b>', kaldirildi: true }]
        .map(k => Object.assign({ yazar: 'Ayşe Demir', yayinevi_ad: 'Kurgu Yayın', tur: 'Roman', harf: metin.length }, k));
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'uc_kitap_panel') return { benim_yayinevleri: [], yayinevleri: [{ id: 1, ad: 'Kurgu Yayın' }], kitaplar: VITRIN, inceleme_saat: 72 };
        if (ad === 'kitap_rekabet') return { hafta: { no: 48, bit: new Date(Date.now() + 86400e3).toISOString() }, haftalik: [], gecen: [], yayinevleri: [], yazarlar: [], imza: [], duzenlenebilir: [], imzali: [], kurallar: {} };
        if (ad === 'kutuphanem') { if (MOD === 'eski') throw new Error('Could not find the function public.kutuphanem without parameters in the schema cache'); if (MOD === 'hata') throw new Error('Bağlantı koptu'); return { kitaplar: MOD === 'bos' ? [] : KUT }; }
        if (ad === 'kutuphane_oku') return { id: a.p_id, icerik: metin };
        if (ad === 'uc_kitap_islem') { VITRIN[1].aldim = true; VITRIN[1].icerik = metin; KUT.unshift(Object.assign({}, KUT[0], { id: 2, baslik: 'Sessizliğin Bedeli' })); return {}; }
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: new Date().toISOString(), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 34, kad: 'Soydan', makamlar: [], cuzdan: { para: 1000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const et = m => gen + 'px · ' + m;
    const cek = async ad => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(400); await page.screenshot({ path: path.join(shot, ad + '_' + gen + '.png') }); } };
    const tasma = () => page.evaluate(() => [...document.querySelectorAll('#ktGovde *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1; }).map(x => x.className || x.tagName));
    const kapat = async () => { await page.click('[data-ok="kapat"]'); await page.waitForSelector('#modal', { state: 'detached' }); };

    await page.evaluate(() => soKitapVitriniAc());
    await page.locator('.kt-segment button', { hasText: 'Kütüphanem' }).click();
    await page.waitForSelector('#soKutRaf');
    assert.equal(await page.locator('.kt-kut-oge').count(), 4, et('4 kitap'));
    assert.equal(await page.locator('.kt-kut-oge b b').count(), 0, et('HTML kaçışı'));
    assert.deepEqual(await tasma(), [], et('raf taşma'));

    // Vitrinden kalkan kitap sunucudan okunur; kaldığı yer korunur
    await page.click('[onclick="soKutOku(3)"]'); await page.waitForSelector('.kt-okuyucu');
    assert.ok(await page.evaluate(() => calls.some(c => c.ad === 'kutuphane_oku' && c.a.p_id === 3)), et('metin çağrısı'));
    await page.evaluate(() => { const o = document.querySelector('.kt-okuyucu'); o.scrollTop = (o.scrollHeight - o.clientHeight) * .5; });
    await page.waitForTimeout(400);
    await page.click('[data-ok="buyuk"]');
    assert.match(await page.textContent('.kt-okuyucu-alt b'), /%(49|50|51)/, et('yazı büyüyünce yer korunur'));
    assert.deepEqual(await tasma(), [], et('okuyucu taşma')); await cek('okuyucu');
    await page.click('[data-ok="gece"]'); await cek('okuyucu_gece'); await page.click('[data-ok="gece"]');
    // dışına dokunarak kapatma
    await page.mouse.click(gen / 2, 5); await page.waitForSelector('#modal', { state: 'detached' });
    await page.waitForSelector('.kt-devam'); assert.match(await page.textContent('.kt-devam'), /%(49|50|51) okundu/, et('devam kartı')); await cek('raf');
    await page.click('.kt-devam'); await page.waitForSelector('.kt-okuyucu');
    assert.match(await page.textContent('.kt-okuyucu-alt b'), /%(49|50|51)/, et('kaldığı yerden açılır'));
    await page.evaluate(() => { const o = document.querySelector('.kt-okuyucu'); o.scrollTop = o.scrollHeight; }); await page.waitForTimeout(400); await kapat();
    await page.locator('.kt-kut-suz button', { hasText: 'Bitirdiğim' }).click();
    assert.equal(await page.locator('.kt-kut-oge').count(), 1, et('bitirdiğim'));
    await page.locator('.kt-kut-suz button', { hasText: 'Hepsi' }).click();

    // Arama, kaldırılan kitap
    await page.fill('#soKutAra', 'bozkır'); assert.equal(await page.locator('.kt-kut-oge:visible').count(), 1, et('arama'));
    await page.fill('#soKutAra', 'zzz'); assert.ok(await page.isVisible('#soKutBos'), et('sonuç yok')); await page.fill('#soKutAra', '');
    await page.click('[onclick="soKutOku(4)"]'); await page.waitForTimeout(150); assert.equal(await page.locator('.kt-okuyucu').count(), 0, et('kaldırılan açılmaz'));

    // Satın alınca kütüphaneye düşer
    await page.locator('.kt-segment button', { hasText: 'Vitrin' }).click();
    await page.locator('.kt-al').first().click(); await page.click('#evet'); await page.waitForFunction(() => calls.some(c => c.ad === 'uc_kitap_islem'));
    await page.waitForTimeout(300); await page.locator('.kt-segment button', { hasText: 'Kütüphanem' }).click(); await page.waitForSelector('[onclick="soKutOku(2)"]');
    // Detaydaki "Kitabı oku" aynı okuyucuyu açar
    await page.evaluate(() => { soKitapSekme('vitrin'); soKitapDetay(1); }); await page.click('[onclick="soKitapOku(1)"]'); await page.waitForSelector('.kt-okuyucu'); await kapat();

    // Eski sunucu, hata, boş
    await page.evaluate(() => { MOD = 'eski'; soKitapSekme('kutuphane'); soKutYenile(); }); await page.waitForSelector('#soKutRaf'); assert.equal(await page.locator('.kt-kut-oge').count(), 3, et('eski sunucu: vitrindeki alınanlar'));
    await page.evaluate(() => { MOD = 'hata'; soKutYenile(); }); await page.waitForSelector('text=Kütüphanen açılamadı');
    await page.evaluate(() => { MOD = 'bos'; soKutYenile(); }); await page.waitForSelector('text=Kütüphanen henüz boş'); await cek('bos');
    await page.context().close();
  }
  await browser.close();
  assert.deepEqual(hatalar, []); console.log('kutuphane_arayuz: TAMAM (390, 320)');
})().catch(e => { console.error(e); process.exit(1); });
