// Cumhurbaşkanı adayı mitingleri arayüz testi (sahte RPC; 390 ve 320 px) — 01.12.2026
// Panel: il/saat/başlık/ödeme → cb_miting_duzenle; liste, iptal; eski düğmeler panele yönlenir; meydanda CB etiketi + otobüs düğmesi;
// otobüs penceresi ödeme kaynağını gösterir → miting_otobus_kaldir. Taşma denetimi.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/cb_miting_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => { if (/cb_miting|cbMiting|cbm|mitingOtobusAc|mtSahneHtml|mitingHtml/.test(String(e.stack || e.message))) hatalar.push(gen + ': ' + e.message.slice(0, 300)); });
    page.on('dialog', d => d.accept());
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.cbMitingPanel === 'function' && typeof iskelet === 'function' && typeof mtSahneHtml === 'function');
    await page.evaluate(() => {
      const iso = (ms) => new Date(Date.now() + ms).toISOString();
      window.__cagri = [];
      const iller = [{ id: 6, ad: 'Ankara', bedel: 30200 }, { id: 34, ad: 'İstanbul', bedel: 30200 }, { id: 62, ad: 'Tunceli', bedel: 10000 }];
      const m1 = { id: 501, il: 'İstanbul', il_id: 34, baslik: 'Büyük İstanbul buluşması', bas: iso(2 * 3600e3), bit: iso(3 * 3600e3), bedel: 30200, odeyen: 'parti', katilim: 0, otobus: 4, koltuk: 37, cosku: null };
      API = { rpc: async (ad, a) => {
        window.__cagri.push([ad, a]);
        if (ad === 'cb_miting_bilgi' || ad === 'cb_miting_iptal') return { aday: true, secim_id: 83441, tur: 'cb2', oy_bas: iso(14 * 3600e3), oy_bit: iso(28 * 3600e3), simdi: iso(0), il_id: 6,
          parti: { id: 1, kisa: 'CYP', renk: '#c62828' }, cuzdan: 552182, kasa_yetki: true, kasa: 1917388, gunluk_sinir: 3, bugun: 1, iller, mitinglerim: [m1] };
        if (ad === 'cb_miting_duzenle') return { id: 502, il: 'Ankara', bedel: 30200, odeyen: a.p_kasadan ? 'parti' : 'kisi' };
        if (ad === 'miting_otobus_bilgi' || ad === 'miting_otobus_kaldir') return { id: 501, il: 'İstanbul', il_id: 34, parti_mitingi: true, tur: 'cb', yetkili: true, odeme: 'aday', benim_ilim: 6,
          simdi: iso(0), bas: iso(2 * 3600e3), bit: iso(3 * 3600e3), kasa: 552182,
          iller: [{ id: 6, ad: 'Ankara', ucret: 1000 }, { id: 41, ad: 'Kocaeli', ucret: 500 }],
          otobusler: [{ id: 1, kaynak_il: 41, kaynak: 'Kocaeli', adet: 2, koltuk: 80, dolu: 37, ucret: 1000, benim_otobusum: false }], rezervasyonum: false };
        if (ad === 'miting_haklarim') return [{ secim_id: 83441, tur: 'cb2', cb: true, il: 'Ankara', bedel: 30200, son: iso(14 * 3600e3), duzenledi: false }];
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 6, kad: 'aday1', gb: false, parti: { id: 1, kisa: 'CYP', renk: '#c62828' }, makamlar: [], cuzdan: { para: 552182, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
    });
    const et = (m) => gen + 'px · ' + m;
    const tasma = (kap) => page.evaluate((k) => [...document.querySelectorAll(k + ' *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).map(el => el.className || el.tagName).slice(0, 5), kap);
    const cek = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(300); await page.screenshot({ path: path.join(shot, gen + '_' + ad + '.png'), fullPage: true }); } };

    // Eski CB kampanya düğmesi panele açılır
    await page.evaluate(() => ekranAc(() => cbKampanyaMitingAc()));
    await page.waitForSelector('#cbmTamam');
    const metin = await page.textContent('#icerik');
    assert.match(metin, /Cumhurbaşkanı adayı/, et('rozet'));
    assert.match(metin, /Bugün 1 \/ 3/, et('günlük sayaç'));
    assert.match(metin, /Büyük İstanbul buluşması/, et('planlı miting'));
    assert.match(metin, /4 otobüs, 37 koltuk/, et('otobüs özeti'));
    assert.equal(await page.$eval('#cbmIl', s => s.value), '6', et('varsayılan il kendi ili'));
    assert.deepEqual(await tasma('#icerik'), [], et('panel taşma'));
    await cek('panel');
    await page.selectOption('#cbmIl', '34');
    await page.fill('#cbmBaslik', 'Büyük buluşma');
    await page.$eval('#cbmTamam', b => b.click());
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'cb_miting_duzenle'));
    const arg = await page.evaluate(() => window.__cagri.find(c => c[0] === 'cb_miting_duzenle')[1]);
    assert.equal(arg.p_il, 34, et('il'));
    assert.equal(arg.p_kasadan, true, et('varsayılan parti kasası'));
    assert.equal(arg.p_baslik, 'Büyük buluşma', et('başlık'));
    assert.match(arg.p_bas, /^\d{4}-\d\d-\d\dT\d\d:\d\d:00\+03:00$/, et('saat biçimi'));

    // İptal
    await page.waitForSelector('#cbmTamam');
    await page.evaluate(() => cbMitingIptal(501));
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'cb_miting_iptal'));

    // Gündem'deki eski miting hakkı (mitingDuzenleModal) CB'de panele yönlenir
    await page.evaluate(() => { window.__cagri = []; mitingDuzenleModal({ secim_id: 83441, tur: 'cb2', cb: true, il: 'Ankara', bedel: 30200, son: new Date().toISOString() }); });
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'cb_miting_bilgi'));
    assert.equal(await page.$('#mtTamam'), null, et('eski pencere açılmadı'));

    // Meydan: CB etiketi + otobüs düğmesi; liste etiketi
    const sahne = await page.evaluate(() => mtSahneHtml({ id: 501, tur: 'cb', baslik: 'X', bas: new Date(Date.now() - 6e5).toISOString(), bit: new Date(Date.now() + 3e6).toISOString(),
      canli: true, bitti: false, il: 'İstanbul', il_id: 34, kad: 'aday1', unvan: '', parti: { renk: '#c62828', ad: 'CYP', kisa: 'CYP' }, katilim: 0, cosku: 50, cosku_ad: 'Ilık',
      benim: false, katildim: false, katilabilir: false, son_katilanlar: [], konusmalar: [], sloganlar: [] }));
    assert.match(sahne, /Cumhurbaşkanı adayı mitingi/, et('meydan etiketi'));
    assert.match(sahne, /mitingOtobusAc\(501\)/, et('meydan otobüs düğmesi'));
    const liste = await page.evaluate(() => mitingHtml([{ id: 501, tur: 'cb', baslik: 'X', kad: 'aday1', il: 'İstanbul', bas: new Date(Date.now() + 3600e3).toISOString(), bit: new Date(Date.now() + 7200e3).toISOString(), katilim: 0 }]));
    assert.match(liste, /Cumhurbaşkanı adayı · /, et('liste etiketi'));

    // Otobüs penceresi: cüzdan ödemesi
    await page.evaluate(() => mitingOtobusAc(501));
    await page.waitForSelector('#moKaldir');
    assert.match(await page.textContent('#modal'), /Cüzdanın öder/, et('ödeme kaynağı'));
    assert.deepEqual(await tasma('#modal'), [], et('otobüs penceresi taşma'));
    await cek('otobus');
    await page.selectOption('#moIl', '41');
    await page.selectOption('#moAdet', '3');
    await page.$eval('#moKaldir', b => b.click());
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'miting_otobus_kaldir'));
    const ob = await page.evaluate(() => window.__cagri.find(c => c[0] === 'miting_otobus_kaldir')[1]);
    assert.deepEqual(ob, { p_miting: 501, p_kaynak_il: 41, p_adet: 3 }, et('otobüs argümanları'));
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error(hatalar.join('\n')); process.exit(1); }
  console.log('cb_miting_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
