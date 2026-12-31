// 31.12.2026 · Mağazanın en üstünde "Yeni gelenler" (sahte RPC; 390, 360 ve 320 px)
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/magaza_yeni_gelenler_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), DOCS = path.join(__dirname, '../../docs'), shot = process.argv[2]; if (shot) fs.mkdirSync(shot, { recursive: true });
const TIP = { '.html': 'text/html', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png' };
(async () => {
  const b = await chromium.launch({ headless: true });
  for (const gen of [390, 360, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 844 }, deviceScaleFactor: 2, locale: 'tr-TR' }); const hata = []; p.on('pageerror', e => hata.push(e.message));
    await p.route('**/*', r => { const u = new URL(r.request().url()), pages = u.hostname === 'feniksklein.github.io';
      if (u.hostname !== 'oyun.test' && !pages) return r.abort();
      const f = pages ? path.join(DOCS, decodeURIComponent(u.pathname).replace('/Se-im-Online/', '')) : path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '', headers: { 'access-control-allow-origin': '*' } });
      r.fulfill({ status: 200, body: fs.readFileSync(f), headers: { 'access-control-allow-origin': '*', 'content-type': TIP[path.extname(f)] || 'application/octet-stream' } }); });
    await p.goto('http://oyun.test/index.html'); await p.waitForFunction(() => window.M2 && window.KRK && typeof magazaEkrani === 'function' && typeof iskelet === 'function');
    const ac = (yeni, jeton) => p.evaluate(async ([yeni, jeton]) => {
      window.calls = [];
      const pk = (id, ad, tur, hak, f, a, m) => ({ urun_id: id, ad, miktar: m || 0, tur, gun: 30, hak, aciklama: a || '', fiyat: f, sahip: false, alinabilir: true });
      const P = [pk('secimonline.party_history_reset', 'Parti Geçmişini Temizleme', 'jeton', 'parti_gecmis_sil', '₺149,99', 'Eski partilerin görünmez.'), pk('secimonline.appearance_change', 'Görünüm Değiştirme', 'jeton', 'gorunum_degis', '₺79,99', 'Yüzünü yeniden seç.'),
        pk('secimonline.politics_card_30d', 'Siyaset Kartı · 30 gün', 'kart', null, '₺99,99', '', 50000), pk('secimonline.cash_60000', 'Kampanya Kasası', 'para', null, '₺49,99', '', 60000), pk('secimonline.username_change', 'Ad Değiştirme', 'jeton', 'ad_degis', '₺49,99', 'Adını değiştir.')];
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'magaza_durum') return { paketler: P, kart: { aktif: false, gunluk: 7500 }, haklar: [], jetonlar: jeton || {}, unvanlar: [], parti_kimlik: {}, para: 128400, satis_acik: true, yeni,
          kampanya: { ad: 'Yılbaşı kampanyası', oran: 25, son: "3 Ocak Pazar gece 23.59'da", bit: new Date(Date.now() + 3e8).toISOString() } };
        if (ad === 'krk_durum') return { acik: true, karakter: { cins: 'e', yuz: 'e01' }, hak: true };
        return /liste|lar$|ler$/.test(ad) ? [] : {}; } };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'Kerem_', parti: { id: 1, ad: 'Örnek Parti', kisa: 'ÖRNEK', renk: '#a33' }, makamlar: [], cuzdan: { para: 128400 }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: {} }; D.yigin = [];
      MGZ.rozetZaman = 0; await MGZ.durumYukle();
      // telefonda gibi: fiyat düğmeleri etkin
      Object.assign(ODEME, { eklenti: () => ({}), hazirla: async () => {}, urunler: async ids => P.filter(x => ids.includes(x.urun_id)).map(x => ({ identifier: x.urun_id, priceString: x.fiyat })), al: async u => { window.__al = u.identifier; throw { code: "cancel" }; } });
      await magazaEkrani(); }, [yeni, jeton]);
    const tasma = () => p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1 && [...document.querySelectorAll('#mgYeni *')].every(x => x.scrollWidth <= x.clientWidth + 1 || getComputedStyle(x).display === 'inline' || x.closest('svg') || getComputedStyle(x).textOverflow === 'ellipsis'));
    const cek = async ad => { if (!shot) return; await p.evaluate(() => { document.querySelectorAll('[id^=acilis],[class^=acilis]').forEach(x => x.remove()); const m = document.querySelector('#modal'); if (m && !m.querySelector('.mg-liste')) modalKapat(); scrollTo(0, 0); KRK.doldur(); }); await p.waitForTimeout(1500); await p.evaluate(() => { const m = document.querySelector('#modal'); if (m && !m.querySelector('.mg-liste')) modalKapat(); }); await p.waitForTimeout(500); await p.screenshot({ path: path.join(shot, gen + '_' + ad + '.png') }); };
    const metin = () => p.textContent('#mgYeni'), sirada = (a, c) => p.evaluate(([a, c]) => { const x = document.querySelector(a), y = document.querySelector(c); return !!(x && y && (x.compareDocumentPosition(y) & 4)); }, [a, c]);
    const Y = o => ({ baslik: 'Mağazaya yeni geldi', urunler: ['secimonline.appearance_change', 'secimonline.party_history_reset'], bit: new Date(Date.now() + 2e9).toISOString(), kod: 'K1~e01~2~yan~1~~e7.0~ea1.0~es1.0~~~~~', gorunum: 'var', eski_parti: 3, kilit_bit: null, kilit_bas: new Date(Date.now() + 3 * 864e5).toISOString(), ...o });
    // Sunucu bölümü göndermiyorsa (eski sunucu, kapalı, süresi dolmuş) mağaza eskisi gibi
    for (const y of [null, Y({ bit: new Date(Date.now() - 1000).toISOString() })]) { await ac(y); assert.equal(await p.$('#mgYeni'), null); assert.equal(await p.$$eval('[data-urun="secimonline.appearance_change"]', l => l.length), 1); }
    await cek('0_once');
    // En üstte, kampanyadan önce; Hizmetler'de yinelenmez; ad değiştirme yerinde
    await ac(Y()); await p.waitForSelector('#mgYeni'); assert.ok(await sirada('#mgYeni', '#mgKampanya')); assert.ok(await tasma(), 'taşma ' + gen);
    for (const u of ['appearance_change', 'party_history_reset', 'username_change']) assert.equal(await p.$$eval(`[data-urun="secimonline.${u}"]`, l => l.length), 1, u);
    assert.match(await metin(), /3 eski partin görünüyor/); assert.match(await metin(), /gece yarısına kadar kullanılır/); await cek('1_yeni');
    await p.$eval('#mgYeni [data-urun="secimonline.party_history_reset"]', x => x.click()); await p.waitForFunction(() => window.__al === 'secimonline.party_history_reset');
    await p.$eval('[data-yeni-bilgi="secimonline.party_history_reset"]', x => x.click()); await p.waitForSelector('#modal .mg-liste'); assert.match(await p.textContent('#modal'), /temizlendi/); await cek('2_bilgi'); await p.evaluate(() => modalKapat());
    // Boşa satış yok: ücretsiz hakkı olan, karakteri olmayan, eski partisi olmayan
    await ac(Y({ gorunum: 'ucretsiz', eski_parti: 0 })); assert.match(await metin(), /Ücretsiz değiştir/); assert.match(await metin(), /Temizlenecek eski partin yok/); assert.equal(await p.$('#mgYeni [data-urun]'), null); assert.ok(await tasma()); await cek('3_ucretsiz');
    await ac(Y({ gorunum: 'yok', kod: null })); assert.match(await metin(), /Karakter oluştur/); assert.ok(await tasma());
    // Hakkı olan buradan kullanır; seçim sürecinde tarih yazar; kadın karakter
    await ac(Y({ kod: 'K1~k19~1~uzundalga~0~~k11.0~ka1.0~ks4.0~~~~~', kilit_bit: '2027-01-13T19:30:00Z' }), { gorunum_degis: 1, parti_gecmis_sil: 1 });
    assert.match(await metin(), /13 Ocak gecesinden sonra/); assert.equal(await p.$$eval('#mgGorunum', l => l.length), 1); assert.equal(await p.$$eval('#mgGecmis', l => l.length), 1); await cek('4_hak');
    await p.evaluate(() => { KRKE.ac = x => { window.__ac = x; }; }); await p.$eval('#mgGorunum', x => x.click()); await p.waitForFunction(() => window.__ac === 'yenile');
    await p.$eval('#mgGecmis', x => x.click()); await p.waitForSelector('#mgGecmisOnay'); await p.$eval('#mgGecmisOnay', x => x.click()); await p.waitForFunction(() => calls.some(x => x.ad === 'parti_gecmis_temizle'));
    // App Store'da onay bekleyen ürün: iPhone'da "yakında", basılacak düğme yok; öbür ürünler satışta. Android ve hiç ürün gelmemesi eskisi gibi.
    const gelen = (pl, ids) => p.evaluate(async ([pl, ids]) => { window.Capacitor = { getPlatform: () => pl }; ODEME.urunler = async l => l.filter(x => ids.includes(x)).map(x => ({ identifier: x, priceString: '₺1' })); await magazaEkrani(); }, [pl, ids]);
    const YK = ['secimonline.party_history_reset', 'secimonline.appearance_change'], OB = ['secimonline.politics_card_30d', 'secimonline.cash_60000', 'secimonline.username_change'];
    await ac(Y()); await gelen('ios', OB); assert.equal(await p.$$eval('#mgYeni .mg-yakinda', l => l.length), 2); assert.equal(await p.$('#mgYeni button.mg-fiyat'), null); assert.equal(await p.$$eval('[data-urun]', l => l.length), 3); assert.ok(await tasma(), 'yakında taşma ' + gen); await cek('5_iphone_yakinda');
    await gelen('ios', [...YK, ...OB]); assert.equal(await p.$('.mg-yakinda'), null); assert.equal(await p.$$eval('#mgYeni [data-urun]', l => l.length), 2);
    await gelen('android', OB); assert.equal(await p.$('.mg-yakinda'), null); assert.equal(await p.$$eval('#mgYeni button.mg-fiyat:disabled', l => l.length), 2);
    await gelen('ios', []); assert.equal(await p.$('.mg-yakinda'), null);
    assert.deepEqual(hata, []); await p.close();
  }
  await b.close(); console.log('magaza_yeni_gelenler_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
