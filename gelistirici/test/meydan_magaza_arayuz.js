// Meydan'daki Mağaza binası, yılbaşı kampanyası ve Başlangıç Paketi kartı — derlenmiş oyunla, sahte RPC; canlıya bağlanmaz.
// CHROME=/usr/bin/google-chrome NODE_PATH=$(npm root -g) node gelistirici/test/meydan_magaza_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const KOK = path.join(__dirname, '../../docs/meydan'), klasor = process.argv[2] || null; if (klasor) fs.mkdirSync(klasor, { recursive: true });
const veri = require('./veri/gorunum_ornek.js');
const P = (urun_id, ad, miktar, tur, x = {}) => Object.assign({ urun_id, ad, miktar, tur, baslangic: false, ikram: 0, ikram_bitis: null, gun: 0, hak: null, aciklama: null, etiket: null, fiyat: null, satis_bit: null, sahip: false, alinabilir: true, kampanya_ek: 0 }, x);
const D0 = (kamp, bas, ikram = 0) => ({ paketler: [
  bas ? P('secimonline.starter_pack', 'Başlangıç Paketi', 100000, 'para', { baslangic: true, gun: 7, ikram, ikram_bitis: ikram ? new Date(Date.now() + 5e7).toISOString() : null, etiket: 'Tek sefer', fiyat: '₺29,99', kampanya_ek: kamp ? 25000 : 0 }) : null,
  P('secimonline.politics_card_30d', 'Siyaset Kartı', 30000, 'kart', { gun: 30, etiket: 'En avantajlı', fiyat: '₺99,99' }),
  ...[[25000, 'Cep Harçlığı', '₺29,99'], [60000, 'Kampanya Kasası', '₺49,99'], [150000, 'Seçim Fonu', '₺149,99'], [400000, 'Büyük Servet', '₺299,99'], [1000000, 'Hazine Paketi', '₺599,99']].map(q => P('secimonline.cash_' + q[0], q[1], q[0], 'para', { fiyat: q[2], etiket: kamp ? 'Yılbaşı: +' + (q[0] / 4).toLocaleString('tr-TR') + ' ₺ hediye' : null, kampanya_ek: kamp ? q[0] / 4 : 0 }))].filter(Boolean),
  kart: { aktif: false, bitis: null, odul_alinabilir: false, gunluk: 7500 }, haklar: [], jetonlar: {}, unvanlar: [], satis_acik: true, para: 125000, kaynak_sor: false,
  kampanya: kamp ? { ad: 'Yılbaşı kampanyası', oran: 25, bas: '2026-12-30T18:45:00Z', bit: new Date(Date.now() + 4 * 864e5 + 72e5).toISOString(), son: "3 Ocak Pazar gece 23.59'da" } : null });
(async () => {
  const browser = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), hata = [];
  const ac = async (w, h, t, o) => {
    const page = await browser.newPage({ viewport: { width: w, height: h }, isMobile: true, hasTouch: true, deviceScaleFactor: o.dpr || 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' }); page.setDefaultTimeout(120000); page.on('pageerror', e => hata.push(e.message));
    await page.route('**/*', r => { const u = r.request().url(); if (u.split('?')[0] === 'http://oyun.test/') return r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }); const m = u.match(/\/meydan\/((?:3b\/)?[\w.]+?\.(webp|js))/); if (m && (o.uc || !/3b/.test(m[1])) && fs.existsSync(path.join(KOK, m[1]))) return r.fulfill({ contentType: m[2] === 'js' ? 'text/javascript; charset=utf-8' : 'image/webp', body: fs.readFileSync(path.join(KOK, m[1])) }); return r.abort(); });
    await page.goto('http://oyun.test/'); await page.evaluate(() => { localStorage.clear(); localStorage.setItem('so_meydan', '{"tanitim":1}'); }); await page.goto('http://oyun.test/');
    await page.evaluate(async ({ veri, o, t, md }) => {
      if (o.uc) window.SO_M3_DENEME = 1; window.PROFIL = Object.assign({}, veri.profil, { cuzdan: { para: 125000 } }); SO_MEYDAN_CANLI._deneme(t);
      const DTF = Intl.DateTimeFormat; Intl.DateTimeFormat = function (l, q) { return q && q.hour && q.hour12 === false && !q.minute ? { format: () => String(new Date(t).getHours()) } : new DTF(l, q); }; Intl.DateTimeFormat.prototype = DTF.prototype;
      const ozel = { durum: { simdi: new Date().toISOString(), profil: PROFIL, takvim: [], okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } }, rozetler: { bildirim: 0, ozel: 0, sohbet: 0 }, kimlikler: {}, partiler: [], kanunlar: [], dernekler: [], sohbet_ozet: [], bildirim_kutusu: [], haberler: [], bekleyen_islerim: [], ilk_adimlar: { yeni: false, adimlar: [], rehber: { karsilama: true } }, meydan_canli: { eylem: [], miting: [] } };
      window.MD = md; API = { rpc: async ad => { if (ad === 'magaza_durum') return JSON.parse(JSON.stringify(window.MD)); if (ozel[ad]) return JSON.parse(JSON.stringify(ozel[ad])); return veri.rpc[ad] ? JSON.parse(JSON.stringify(veri.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
      window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {} if (window.SO_ACILIS) SO_ACILIS.kapat(); await basla();
    }, { veri: { profil: veri.profil, rpc: veri.rpc }, o, t, md: o.md });
    await page.waitForSelector('.md-ad'); if (o.uc) await page.waitForFunction(() => window.SO_M3D && SO_M3D.var() && document.querySelector('.md-kap.m3s'), null, { timeout: 180000, polling: 500 }); await page.waitForTimeout(1500); return page;
  };
  const foto = async (p, n) => { if (klasor) await p.screenshot({ path: path.join(klasor, n + '.png'), timeout: 180000 }); };
  const adlar = p => p.evaluate(() => [...document.querySelectorAll('.md-ad')].map(e => e.textContent));
  for (const [w, h] of [[390, 844], [320, 640], [430, 932]]) {
    const p = await ac(w, h, '2026-12-30T21:50:00+03:00', { md: D0(true, true) }); const a = await adlar(p);
    assert(a.some(x => x === 'Mağaza%25 hediye'), JSON.stringify(a)); assert(!a.some(x => /Hesabım/.test(x)), 'Hesabım hâlâ Meydan\'da'); assert(await p.evaluate(() => /Hesabım/.test(document.querySelector('nav.md-nav').textContent)), 'Hesabım alt menüde yok');
    const tas = await p.evaluate(() => [...document.querySelectorAll('.md-ad')].filter(e => { const r = e.getBoundingClientRect(); return r.left < 0 || r.right > innerWidth; }).map(e => e.textContent)); assert.deepStrictEqual(tas, []);
    await foto(p, 'meydan_' + w); assert.strictEqual(await p.evaluate(() => document.getElementById('mdMgzRz').textContent), '%25'); await p.evaluate(() => { document.getElementById('icerik').scrollTop = document.getElementById('mdMgzYer').getBoundingClientRect().top - 130; }); await p.waitForTimeout(500); await foto(p, 'kart_' + w);
    const k = await p.evaluate(() => document.getElementById('mdMgz').innerText); assert(/125\.000/.test(k) && /%25 fazla oyun parası/.test(k), k); assert(await p.evaluate(() => { const m = document.getElementById('mdMgz'); return m.scrollWidth <= m.clientWidth + 1; }));
    await p.evaluate(() => document.querySelector('.md-bas').click()); await p.waitForSelector('#mgKampanya'); await p.waitForTimeout(500); await foto(p, 'magaza_' + w); const s = await p.evaluate(() => document.querySelector('.mg-store').innerText); assert(/500\.000/.test(s) && /\+100\.000\s₺ hediye/.test(s) && /1\.250\.000/.test(s) && /yılbaşı hediyesi/.test(s), s.slice(0, 900));
    await p.evaluate(() => { const b = [...document.querySelectorAll('.mg-store h2')].find(x => x.textContent === 'Oyun parası'); b.scrollIntoView(); }); await p.waitForTimeout(400); await foto(p, 'paketler_' + w);
    assert(await p.evaluate(() => document.querySelector('#icerik').scrollWidth <= innerWidth)); await p.close();
  }
  { // binaya dokununca mağaza açılır; kampanyasız ve paketi almış oyuncuda kart ve rozet yok
    const p = await ac(390, 844, '2026-12-30T12:00:00+03:00', { md: D0(false, false) }); assert((await adlar(p)).includes('Mağaza')); assert.strictEqual(await p.evaluate(() => document.getElementById('mdMgzYer').innerHTML), ''); await foto(p, 'gunduz_kampanyasiz');
    await p.evaluate(() => document.querySelector('.md-b[data-md-b=magaza]').click()); await p.waitForSelector('.mg-store'); assert(!(await p.$('#mgKampanya'))); assert(!(await p.evaluate(() => /hediye/.test(document.querySelector('.mg-store').innerText)))); await p.close();
    const q = await ac(390, 844, '2027-01-08T20:00:00+03:00', { md: D0(false, true, 50000) }); assert((await adlar(q)).includes('MağazaHediye')); assert(/Başlangıç Paketi seni bekliyor/.test(await q.evaluate(() => document.getElementById('mdDurum').innerText))); await foto(q, 'yeni_oyuncu'); await q.close(); }
  if (!process.env.HIZLI) for (const [n, t] of [['3b_aksam', '2026-12-30T21:50:00+03:00'], ['3b_gun', '2026-12-30T12:00:00+03:00'], ['3b_kar', '2026-12-31T20:00:00+03:00']]) { const p = await ac(390, 844, t, { uc: 1, dpr: 1.5, md: D0(true, true) }); assert((await adlar(p)).some(x => /Mağaza/.test(x))); await foto(p, n); await p.evaluate(() => { document.getElementById('icerik').scrollTop = 190; }); await p.waitForTimeout(1500); await foto(p, n + '_alt'); await p.close(); }
  await browser.close(); assert.deepStrictEqual(hata, []); console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
