// Parti adı/rengi üye oylaması arayüz testi (sahte RPC; 390 ve 320 px) — 01.12.2026
// Üye: oylama kartı Genel sekmesinde, Evet → parti_kimlik_oyla. GB: öneri penceresi (palet, önizleme, renk uyarısı) → parti_kimlik_teklif;
// eski "Parti adını değiştir" (partiAdModal) yeni pencereyi açar. Taşma denetimi.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/parti_ad_renk_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => { if (/parti_ad_renk|par[A-Z]|kartKur|oneriModal|kartHtml/.test(String(e.stack || e.message))) hatalar.push(gen + ': ' + e.message.slice(0, 300)); });
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.partiDetay === 'function' && window.partiDetay._par && window.partiDetay._ps && typeof iskelet === 'function');
    await page.evaluate(() => {
      const iso = (ms) => new Date(Date.now() + ms).toISOString();
      window.__cagri = [];
      window.__gb = false; window.__aktif = true;
      const p = { id: 5, kisa: 'TEP', ad: 'Toplumsal Eşitlik Partisi', renk: '#b8336a', amblem: 'a_yildiz', sistem: true, uye: 90, vekil: 20, belediye: 2,
        uyesiyim: true, gb: 'genelbaskan', gby: [], uyeler: Array.from({ length: 12 }, (_, i) => ({ kad: 'uye' + i, il: 'İzmir', makam: '' })) };
      const aktif = () => ({ id: 7, teklif_id: 70, durum: 'oylama', eski_ad: p.ad, eski_kisa: p.kisa, eski_renk: p.renk, yeni_ad: 'Toplumsal Eşitlik Hareketi Partisi', yeni_kisa: 'TEHP',
        yeni_renk: '#3949ab', gerekce: 'Daha kapsayıcı bir ad.', bas: iso(-3600e3), bit: iso(40 * 3600e3), teklif_eden: 'genelbaskan', uye_sayisi: 90, yeter: 14, katilim: 5,
        uygun: true, benim_oy: null });
      API = { rpc: async (ad, a) => {
        window.__cagri.push([ad, a]);
        if (ad === 'parti_detay') return Object.assign({}, p, { gb: window.__gb ? 'uye2' : 'genelbaskan' });
        if (ad === 'parti_kimlik_durum' || ad === 'parti_kimlik_oyla') return { parti: { amblem: 'a_yildiz' }, ad: p.ad, kisa: p.kisa, renk: p.renk, gb_mi: window.__gb, uyeyim: true,
          aktif: window.__aktif ? aktif() : null, tuzuk_oylamasi: false, bekleme_bit: null, gecmis: [],
          diger_renkler: [{ kisa: 'CYP', renk: '#c62828' }, { kisa: 'YDP', renk: '#1565c0' }], kural: { sure_saat: 48, yeter_yuzde: 15 } };
        if (ad === 'parti_kimlik_teklif') return {};
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'uye2', gb: false, parti: { id: 5, kisa: 'TEP', renk: '#b8336a' }, makamlar: [], cuzdan: { para: 1000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
    });
    const et = (m) => gen + 'px · ' + m;
    const tasma = (kap) => page.evaluate((k) => [...document.querySelectorAll(k + ' *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).map(el => el.className || el.tagName).slice(0, 5), kap);
    const cek = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(300); await page.screenshot({ path: path.join(shot, gen + '_' + ad + '.png'), fullPage: false }); } };

    // Üye görünümü: oylama kartı
    await page.evaluate(() => ekranAc(() => partiDetay(5)));
    await page.waitForSelector('#parKart');
    const metin = await page.textContent('#parKart');
    assert.match(metin, /Ad ve renk oylaması/, et('kart başlığı'));
    assert.match(metin, /TEHP/, et('yeni kısa ad'));
    assert.match(metin, /Katılım 5/, et('katılım'));
    assert.equal(await page.getAttribute('#icerik', 'data-ps'), 'genel', et('Genel sekmesi'));
    assert.ok(await page.evaluate(() => document.getElementById('parKart').offsetParent !== null), et('kart Genel\'de görünür'));
    assert.equal(await page.$('#parKart [data-par="geri"]'), null, et('üye geri çekemez'));
    assert.deepEqual(await tasma('#icerik'), [], et('kart taşma'));
    await page.evaluate(() => document.getElementById('parKart').scrollIntoView());
    await cek('uye_kart');
    await page.$eval('#parKart [data-par="evet"]', b => b.click());
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'parti_kimlik_oyla'));
    const oy = await page.evaluate(() => window.__cagri.find(c => c[0] === 'parti_kimlik_oyla')[1]);
    assert.deepEqual(oy, { p_degisim: 7, p_oy: 'evet' }, et('oy argümanları'));

    // GB görünümü: aktif yokken öneri düğmesi, pencere
    await page.evaluate(() => { window.__gb = true; window.__aktif = false; D.durum.profil.gb = true; });
    await page.evaluate(() => partiDetay(5));
    await page.waitForSelector('#parKart [data-par="oner"]');
    await page.$eval('#parKart [data-par="oner"]', b => b.click());
    await page.waitForSelector('#parAd');
    await page.fill('#parAd', 'Toplumsal Eşitlik ve Barış Partisi');
    await page.fill('#parKisa', 'tebp');
    await page.$eval('[data-renk="#c62828"]', b => b.click());
    assert.match(await page.textContent('#parUyari'), /CYP/, et('yakın renk uyarısı'));
    await page.$eval('[data-renk="#00897b"]', b => b.click());
    assert.equal((await page.textContent('#parUyari')).trim(), '', et('uygun renkte uyarı yok'));
    assert.match(await page.textContent('#parYeni'), /TEBP/, et('önizleme kısa ad'));
    assert.deepEqual(await tasma('#modal'), [], et('pencere taşma'));
    await cek('gb_pencere');
    await page.fill('#parGerekce', 'Yeni dönem.');
    await page.$eval('#parGonder', b => b.click());
    await page.waitForFunction(() => window.__cagri.some(c => c[0] === 'parti_kimlik_teklif'));
    const tk = await page.evaluate(() => window.__cagri.find(c => c[0] === 'parti_kimlik_teklif')[1]);
    assert.deepEqual(tk, { p_ad: 'Toplumsal Eşitlik ve Barış Partisi', p_kisa: 'TEBP', p_renk: '#00897b', p_gerekce: 'Yeni dönem.' }, et('öneri argümanları'));

    // Eski düğme (partiAdModal) yeni pencereyi açar
    await page.evaluate(() => { modalKapat(); partiAdModal(5); });
    await page.waitForSelector('#parRenk');
    await page.evaluate(() => modalKapat());
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error(hatalar.join('\n')); process.exit(1); }
  console.log('parti_ad_renk_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
