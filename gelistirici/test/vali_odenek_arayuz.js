// 04.12.2026 · Valilik ödeneği arayüz testi (sahte RPC; 390 ve 320 px). Vali: Bütçe sekmesi, ödenek talebi, takviye talebi.
// Bakan: Ödenekler sekmesi, talep kabul (kısmi), ret, ödenek gönder/geri çek. Taşma ve sayfa hatası yok.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/vali_odenek_arayuz.js   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) for (const rol of ['vali', 'bakan']) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + rol + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate((rol) => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString();
      window.calls = [];
      const vali = rol === 'vali';
      window.BUTCE = { simdi: s(0), olcek: 151626, yetkili: !vali, limit: { en_az: 0.05, en_cok: 5, sure_saat: 48 },
        bedeller: { devriye: 0.099, takviye: 0.396, uzlasma: 0.033, afet_hazirlik: 0.132, trafik: 0.079, piyasa: 0.053, kis: 0.132 } };
      if (vali) BUTCE.vali = { il_id: 41, il: 'Kocaeli', kasa: 0.42, acik: null, talepler: [{ id: 3, tur: 'odenek', tutar: 1, durum: 'kismi', onaylanan: 0.5, olusturma: s(-30), karar_veren_ad: 'Bakan Can', karar_notu: 'Bütçe sınırlı' }],
        hareketler: [{ zaman: s(-2), tutar: -0.099, bakiye: 0.42, tur: 'gider', aciklama: 'Kocaeli Valiliği · devriye ve asayiş' }, { zaman: s(-29), tutar: 0.5, bakiye: 0.519, tur: 'odenek', aciklama: 'İçişleri Bakanlığı ödenek gönderdi (talep #3)' }] };
      else BUTCE.bakanlik = { kasa: 5.1, bekleyen: [{ id: 7, il_id: 41, il: 'Kocaeli', vali: 'Akif', tur: 'odenek', tutar: 2, gerekce: 'Kış tedbirleri ve kar küreme için ek ödenek gerekiyor, yollar kapanıyor.', olusturma: s(-1), son: s(47), il_kasa: 0.1 },
          { id: 8, il_id: 6, il: 'Ankara', vali: 'Keremy', tur: 'takviye', tutar: 0.396, gerekce: 'Büyük miting öncesi kalabalık bekleniyor, ek ekip gerekli.', olusturma: s(-2), son: s(46), il_kasa: 0 }],
        iller: [{ il_id: 41, il: 'Kocaeli', vali: 'Akif', kasa: 0.1, harcanan_7g: 0.4 }, { il_id: 6, il: 'Ankara', vali: 'Keremy', kasa: 0, harcanan_7g: 0 }], son_kararlar: [] };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'vali_durum') return { simdi: s(0), harc: 25000, hesap_uygun: true, cb: !vali, gunluk_maas: 5000, akademi: {}, havuz: null,
          gorevim: vali ? { atama_id: 9, il_id: 41, il: 'Kocaeli', bas: s(-20), bitis: null, son_karar: null, atayan: 'CB' } : null, adaylar: [], valiler: [{ il_id: 41, il: 'Kocaeli', vali: 'Akif', bas: s(-20) }],
          iller: [{ id: 41, ad: 'Kocaeli' }, { id: 6, ad: 'Ankara' }], gecmis: [] };
        if (ad === 'valilik_butce') return JSON.parse(JSON.stringify(BUTCE));
        if (ad === 'vali_masa') return { il: 'Kocaeli', il_id: 41, atama_id: 9, karne: {}, il_durum: {}, acik: [], gecmis: [], kurul: null, kurul_davetli: 0, milletvekilleri: [], yakin_miting: [] };
        if (ad === 'vali_odenek_iste') { if (BUTCE.vali) BUTCE.vali.acik = { id: 9, tur: a.p_tur, tutar: a.p_tutar || 0.396, son: s(48) }; return { tamam: true }; }
        if (ad === 'vali_odenek_geri_cek') { BUTCE.vali.acik = null; return { tamam: true }; }
        if (ad === 'icisleri_odenek_karar') { BUTCE.bakanlik.bekleyen = BUTCE.bakanlik.bekleyen.filter(x => x.id !== a.p_talep); return { tamam: true }; }
        if (ad === 'icisleri_odenek_gonder' || ad === 'icisleri_odenek_geri_al') return { tamam: true };
        if (ad === 'vali_ozet') return { durum: vali ? 'vali' : 'yok', vali: 1, havuz: 0, bekleyen: 0 };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 41, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, rol);
    const tasma = async () => page.evaluate(() => [...document.querySelectorAll('#icerik *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); if (!(r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed')) return false; for (let p = el.parentElement; p; p = p.parentElement) { const o = getComputedStyle(p).overflowX; if (o === 'auto' || o === 'scroll' || o === 'hidden') return false; } return true; }).map(e => e.tagName + '.' + e.className).slice(0, 5));
    const log = (m) => process.env.DBG && console.log(gen, rol, m);
    const son = (ad) => page.evaluate((x) => calls.filter(c => c.ad === x).pop(), ad);
    await page.evaluate(() => valilikEkrani());
    log(1); await page.waitForSelector('#vlKok');
    if (rol === 'vali') {
      await page.evaluate(() => SO_KX.gec('vl', 'butce'));
      log(2); await page.waitForFunction(() => /Kocaeli Valiliği ödeneği/.test(document.body.textContent));
      const t = await page.evaluate(() => document.body.textContent);
      assert.match(t, /0,42 milyar ₺/); assert.match(t, /Kısmen kabul/); assert.match(t, /devriye ve asayiş/);
      assert.deepEqual(await tasma(), [], gen + ' taşma (bütçe)');
      if (gen === 390) await page.screenshot({ path: '/tmp/vali_butce_390.png', fullPage: false });
      await page.fill('#vlOT', '1,5'.replace(',', '.'));
      await page.fill('#vlOG', 'Kış tedbirleri için tuzlama, kar küreme ve ekip mesaisi gerekiyor.');
      await page.evaluate(() => vlOdenekIste());
      log(3); await page.waitForFunction(() => calls.some(c => c.ad === 'vali_odenek_iste'));
      assert.equal((await son('vali_odenek_iste')).a.p_tutar, 1.5);
      log(4); await page.waitForFunction(() => /kararını bekliyor/.test(document.body.textContent));
      // makam: emir bedeli görünür, takviye talebe döner
      await page.evaluate(() => SO_KX.gec('vl', 'makam'));
      log(5); await page.waitForSelector('[data-vl-emir="takviye"]');
      assert.match(await page.textContent('[data-vl-emir="devriye"]'), /valilik ödeneğinden 0,099 milyar/);
      assert.match(await page.textContent('[data-vl-emir="takviye"]'), /Bakanlıktan istenir/);
      await page.evaluate(() => { BUTCE.vali.acik = null; window._vlButce.vali.acik = null; });
      await page.evaluate(() => vlEmirSec('takviye'));
      await page.fill('#vlGerekce', 'Büyük miting için kalabalık bekleniyor, ek güvenlik ekibi şart.');
      await page.evaluate(() => { vlEmirVer(9); });
      log(6); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      log(7); await page.waitForFunction(() => calls.filter(c => c.ad === 'vali_odenek_iste').length === 2);
      assert.equal((await son('vali_odenek_iste')).a.p_tur, 'takviye');
      assert.equal(await page.evaluate(() => calls.some(c => c.ad === 'icisleri_il_emir_ver')), false);
    } else {
      await page.evaluate(() => SO_KX.gec('vl', 'odenek'));
      log(8); await page.waitForFunction(() => /valilik ödenekleri/.test(document.body.textContent));
      const t = await page.evaluate(() => document.body.textContent);
      assert.match(t, /5,10 milyar ₺/); assert.match(t, /Kış tedbirleri ve kar küreme/); assert.match(t, /Takviye güvenlik kuvveti/);
      assert.deepEqual(await tasma(), [], gen + ' taşma (ödenekler)');
      if (gen === 390) await page.screenshot({ path: '/tmp/bakan_odenek_390.png', fullPage: false });
      await page.evaluate(() => vlTalepKarar(7, true));
      log(9); await page.waitForSelector('#vlMT');
      assert.deepEqual(await tasma(), [], gen + ' taşma (karar penceresi)');
      await page.fill('#vlMT', '1'); await page.fill('#vlMN', 'Yarısı onaylandı.');
      await page.click('#vlMOk');
      log(10); await page.waitForFunction(() => calls.some(c => c.ad === 'icisleri_odenek_karar'));
      const k = (await son('icisleri_odenek_karar')).a;
      assert.equal(k.p_talep, 7); assert.equal(k.p_kabul, true); assert.equal(k.p_tutar, 1); assert.equal(k.p_not, 'Yarısı onaylandı.');
      log(11); await page.waitForFunction(() => !/Kış tedbirleri ve kar küreme/.test(document.body.textContent));
      await page.evaluate(() => vlTalepKarar(8, false));
      log(12); await page.waitForSelector('#vlMOk'); await page.click('#vlMOk');
      log(13); await page.waitForFunction(() => calls.filter(c => c.ad === 'icisleri_odenek_karar').length === 2);
      assert.equal((await son('icisleri_odenek_karar')).a.p_kabul, false);
      await page.evaluate(() => vlOdenekGonder(6, 'Ankara'));
      log(14); await page.waitForSelector('#vlMT'); await page.fill('#vlMT', '0.75'); await page.click('#vlMOk');
      log(15); await page.waitForFunction(() => calls.some(c => c.ad === 'icisleri_odenek_gonder'));
      assert.deepEqual((await son('icisleri_odenek_gonder')).a, { p_il: 6, p_tutar: 0.75, p_not: null });
    }
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, []);
  console.log('Valilik ödeneği arayüz testleri başarılı (390 ve 320 px; vali ve bakan).');
})().catch(e => { console.error(e); process.exit(1); });
