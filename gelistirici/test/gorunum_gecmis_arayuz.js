// 27.12.2026 · Mağaza: görünüm değiştirme ve parti geçmişini temizleme (sahte RPC; 390 ve 320 px)
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/gorunum_gecmis_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), shot = process.argv[2]; if (shot) fs.mkdirSync(shot, { recursive: true });
(async () => {
  const b = await chromium.launch({ headless: true });
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 860 }, locale: 'tr-TR' }); const hata = []; p.on('pageerror', e => hata.push(e.message));
    await p.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname)); if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await p.goto('http://oyun.test/index.html'); await p.waitForFunction(() => window.M2 && typeof magazaEkrani === 'function' && typeof iskelet === 'function');
    const taze = () => p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1);
    const cek = async ad => { if (!shot) return; await p.evaluate(() => document.querySelectorAll('[id^=acilis],[class^=acilis]').forEach(x => x.remove())); await p.waitForTimeout(600); await p.screenshot({ path: path.join(shot, gen + '_' + ad + '.png') }); };
    const ac = acik => p.evaluate(async acik => {
      window.calls = window.calls || []; window.J = acik ? { gorunum_degis: 1, parti_gecmis_sil: 1 } : {};
      const urun = (id, ad, hak, f, a) => ({ urun_id: id, ad, miktar: 0, tur: 'jeton', gun: 0, hak, aciklama: a, fiyat: f, sahip: false, alinabilir: true });
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'magaza_durum') return { paketler: acik ? [urun('secimonline.appearance_change', 'Görünüm Değiştirme', 'gorunum_degis', '₺79,99', 'Karakterinin yüzünü, tenini, saçını, sakalını ve göz rengini bir kez yeniden seçersin.'), urun('secimonline.party_history_reset', 'Parti Geçmişini Temizleme', 'parti_gecmis_sil', '₺149,99', 'Eski partilerin oyuncu kartında ve özgeçmişinde görünmez.')] : [], kart: { aktif: false, gunluk: 7500 }, haklar: [], jetonlar: J, unvanlar: [], parti_kimlik: {}, para: 1, satis_acik: true };
        if (ad === 'parti_gecmis_temizle') { if (window.HATA) throw new Error('Aday olduğun seçim sonuçlanmadan parti geçmişini temizleyemezsin. Hakkın duruyor.'); delete J.parti_gecmis_sil; return { temizlendi: true }; }
        if (ad === 'krk_durum') return { acik: true, karakter: { cins: 'e', yuz: 'e01' }, hak: true, hak_ucretsiz: false, gorunum_hak: 1, gorunum_satis: true };
        return /liste|lar$|ler$/.test(ad) ? [] : {}; } };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'Kerem_', parti: null, makamlar: [], cuzdan: { para: 1 }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: {} }; D.yigin = [];
      MGZ.rozetZaman = 0; await MGZ.durumYukle(); await magazaEkrani(); }, acik);
    // Satış kapalı ve hak yokken hiçbir iz yok
    await ac(false); assert.equal(await p.$('#mgGorunum'), null); assert.equal(await p.$('#mgGecmis'), null);
    assert.ok(!/Görünüm Değiştirme|Parti Geçmişini/.test(await p.textContent('.mg-store')));
    await ac(true); await p.waitForSelector('#mgGecmis'); assert.match(await p.textContent('.mg-store'), /₺79,99[\s\S]*₺149,99/); assert.ok(await taze(), 'taşma');
    await p.$eval('#mgGorunum', x => x.scrollIntoView({ block: 'center' })); await cek('magaza');
    await p.evaluate(() => { window.__ac = null; KRKE.ac = x => { window.__ac = x; }; }); await p.$eval('#mgGorunum', x => x.click()); await p.waitForFunction(() => window.__ac); assert.equal(await p.evaluate(() => __ac), 'yenile');
    // Hata olursa pencere ve hak durur
    await p.evaluate(() => { window.HATA = true; }); await p.$eval('#mgGecmis', x => x.click()); await p.waitForSelector('#mgGecmisOnay'); assert.ok(await taze(), 'taşma'); await cek('onay');
    assert.match(await p.textContent('#modal'), /temizlendi/); await p.$eval('#mgGecmisOnay', x => x.click()); await p.waitForTimeout(150);
    assert.ok(await p.$('#mgGecmisOnay')); assert.equal(await p.$eval('#mgGecmisOnay', x => x.disabled), false);
    await p.evaluate(() => { window.HATA = false; }); await p.$eval('#mgGecmisOnay', x => x.click()); await p.waitForFunction(() => !document.querySelector('#mgGecmis') && document.querySelector('#mgGorunum'));
    assert.deepEqual(hata, []); await p.close();
  }
  await b.close(); console.log('gorunum_gecmis_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
