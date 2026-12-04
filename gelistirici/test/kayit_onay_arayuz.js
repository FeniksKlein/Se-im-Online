// Kayıt onayı bekleme ekranı arayüz testi (sahte RPC; 390 ve 320 px) — 04.12.2026
// Ekran kendiliğinden yeniler: onay gelince basla() çağrılır, ret gelince ret ekranı açılır, ekran değişince sorgu durur.
// Telefonda (sahte FirebaseMessaging) izin verilince cihaz onaydan ÖNCE kaydedilir (cihaz_kaydet).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/kayit_onay_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || (fs.existsSync('/usr/bin/google-chrome') ? '/usr/bin/google-chrome' : undefined) });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof kayitDurumuEkrani === 'function' && typeof kayitBekleDongu === 'function' && typeof PUSH === 'object' && typeof PUSH.onKayit === 'function');
    const et = (m) => gen + 'px · ' + m;
    const kur = (telefon) => page.evaluate((telefon) => {
      window.calls = []; window.baslaSayi = 0;
      window.ST = { durum: 'beklemede' };
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'kayit_durumum') return { gerekli: true, durum: ST.durum, kad: 'YeniOyuncu', ad_soyad: 'Deniz Uzunsoyadlıoğlu Yeni', basvuru_at: new Date(Date.now() - 130000).toISOString(), ret_neden: ST.durum === 'reddedildi' ? 'Ad soyad gerçekçi değil; gerçek bir ad ve soyad yaz.' : null, reddedilen_isimler: ST.durum === 'reddedildi' ? ['Asd Qwe'] : [] };
        return {}; } };
      window.basla = async () => { window.baslaSayi++; };
      if (telefon) window.Capacitor = { isNativePlatform: () => true, getPlatform: () => 'android',
        Plugins: { FirebaseMessaging: { requestPermissions: async () => ({ receive: 'granted' }), getToken: async () => ({ token: 't'.repeat(40) }) } } };
      else { try { delete window.Capacitor; } catch (_) { window.Capacitor = undefined; } }
      D.durum = { profil: null, kayit_durumu: 'beklemede', kayit_basvuru_at: new Date().toISOString() };
      kayitDurumuEkrani('beklemede');
    }, telefon);
    const say = (ad) => page.evaluate((ad) => calls.filter(c => c.ad === ad).length, ad);
    const tasma = () => page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);

    // 1) Bekleme ekranı: başlık, sayaç, tanıtım, taşma yok; web'de cihaz kaydı denenmez
    await kur(false);
    assert.equal(await page.locator('#kayitBekle h1').innerText(), 'Başvurun alındı', et('başlık'));
    assert.match(await page.locator('#kayitBekle .giris').innerText(), /kendiliğinden açılır/, et('açıklama'));
    assert.ok(!(await page.locator('#kayitBekle .giris').innerText()).includes('telefonuna'), et('web\'de telefon cümlesi olmamalı'));
    assert.match(await page.locator('#kayitBekle').innerText(), /İlk 5 dakikan/, et('tanıtım'));
    await page.waitForFunction(() => /YeniOyuncu/.test(document.querySelector('#kayitNeden').textContent));
    assert.ok(await tasma() <= 0, et('yatay taşma: ' + await tasma()));
    if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, gen + '-01-bekleme.png'), fullPage: true }); }
    // 2) Kendiliğinden sorgu: sayaç güncellenir, basla() çağrılmaz
    await page.waitForFunction(() => /dakikadır sırada/.test(document.querySelector('#kayitSayac').textContent), null, { timeout: 9000 });
    assert.equal(await page.locator('#kayitSayac').innerText(), 'İnceleniyor · 2 dakikadır sırada', et('sayaç'));
    assert.equal(await page.evaluate(() => baslaSayi), 0, et('onaysız basla çağrılmamalı'));
    assert.equal(await say('cihaz_kaydet'), 0, et('web\'de cihaz kaydı olmamalı'));
    // 3) Onay gelince oyun kendiliğinden açılır (basla bir kez), sorgu durur
    await page.evaluate(() => { ST.durum = 'onaylandi'; });
    await page.waitForFunction(() => baslaSayi === 1, null, { timeout: 9000 });
    const n1 = await say('kayit_durumum'); await page.waitForTimeout(7000);
    assert.equal(await say('kayit_durumum'), n1, et('onaydan sonra sorgu durmalı'));
    assert.equal(await page.evaluate(() => baslaSayi), 1, et('basla yalnız bir kez'));
    // 4) Ret gelince ret ekranı, gerekçe görünür, sorgu durur
    await kur(false);
    await page.evaluate(() => { ST.durum = 'reddedildi'; });
    await page.waitForFunction(() => document.querySelector('#kayitBekle h1').textContent === 'Başvurun reddedildi', null, { timeout: 9000 });
    await page.waitForFunction(() => /gerçekçi değil/.test(document.querySelector('#kayitNeden').textContent));
    assert.equal(await page.locator('#kayitSayac').count(), 0, et('ret ekranında sayaç olmamalı'));
    assert.ok(await page.locator('#kayitBekle button', { hasText: 'Yeni ad soyad ile yeniden başvur' }).count() === 1, et('yeniden başvur düğmesi'));
    assert.ok(await tasma() <= 0, et('ret ekranı taşma'));
    if (shot) await page.screenshot({ path: path.join(shot, gen + '-02-ret.png'), fullPage: true });
    const n2 = await say('kayit_durumum'); await page.waitForTimeout(7000);
    assert.equal(await say('kayit_durumum'), n2, et('retten sonra sorgu durmalı'));
    // 5) Ekran değişince (çıkış vb.) sorgu durur
    await kur(false);
    await page.evaluate(() => { document.querySelector('#app').innerHTML = '<div>başka ekran</div>'; });
    const n3 = await say('kayit_durumum'); await page.waitForTimeout(7000);
    assert.equal(await say('kayit_durumum'), n3, et('ekran değişince sorgu durmalı'));
    // 6) Telefonda: izin verilince cihaz onaydan önce kaydedilir, açıklama bildirimi anar
    await kur(true);
    await page.waitForFunction(() => calls.some(c => c.ad === 'cihaz_kaydet'), null, { timeout: 5000 });
    const ck = await page.evaluate(() => calls.find(c => c.ad === 'cihaz_kaydet').a);
    assert.equal(ck.p_platform, 'android', et('platform')); assert.equal(ck.p_token.length, 40, et('token'));
    assert.match(await page.locator('#kayitBekle .giris').innerText(), /telefonuna da haber veririz/, et('telefon cümlesi'));
    assert.ok(await tasma() <= 0, et('telefon ekranı taşma'));
    await page.evaluate(() => { document.querySelector('#app').innerHTML = ''; });
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join(' | '));
  console.log('kayit_onay_arayuz: TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
