// Meydan 3B arayüz testi — derlenmiş oyunla, sahte RPC, yazılım ekran kartıyla (SwiftShader); canlıya bağlanmaz.
// Çalıştır: CHROME=/usr/bin/google-chrome NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/meydan_3b_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const KOK = path.join(__dirname, '../../docs/meydan'), klasor = process.argv[2] || null; if (klasor) fs.mkdirSync(klasor, { recursive: true });
const veri = require('./veri/gorunum_ornek.js');
(async () => {
  const browser = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }); const hata = [];
  const page = await browser.newPage({ viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true, deviceScaleFactor: 1, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' }); page.setDefaultTimeout(120000);
  page.on('pageerror', e => hata.push(e.message)); page.on('console', m => { if (m.type() === 'error' && !/Failed to load|ERR_FAILED/.test(m.text())) hata.push('konsol: ' + m.text().slice(0, 600)); }); let kes = [], istek = [];
  await page.route('**/*', r => {
    const u = r.request().url(); if (u.split('?')[0] === 'http://oyun.test/') return r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html });
    const m = u.match(/\/meydan\/((?:3b\/)?[\w.]+?\.(webp|js))/); if (m) { istek.push(m[1]); const f = path.join(KOK, m[1]); if (kes.some(k => m[1].includes(k)) || !fs.existsSync(f)) return r.abort(); return r.fulfill({ contentType: m[2] === 'js' ? 'text/javascript; charset=utf-8' : 'image/webp', body: fs.readFileSync(f) }); }
    return r.abort();
  });
  const kur = async (t, v, o = {}) => {
    kes = o.kes || []; istek = []; await page.goto('http://oyun.test/');
    await page.evaluate(o => { if (!o.kalsin) { localStorage.clear(); localStorage.setItem('so_meydan', '{"tanitim":1}'); } if (o.m3) localStorage.setItem('so_m3', JSON.stringify(o.m3)); }, o); await page.goto('http://oyun.test/');
    await page.evaluate(async ({ veri, v, o, t }) => {
      if (o.deneme !== false) window.SO_M3_DENEME = 1; if (o.eskiTel) Object.defineProperty(navigator, 'deviceMemory', { value: 2 });
      window.PROFIL = Object.assign({}, veri.profil, { cuzdan: { para: 125000 } }); const iso = ms => new Date(new Date(t).getTime() + ms).toISOString(); SO_MEYDAN_CANLI._deneme(t); const _s = Date.now(); try { simdi = () => new Date(t).getTime() + Date.now() - _s; } catch (_) {}
      const T0 = new Date(t).getHours(); const DTF = Intl.DateTimeFormat; Intl.DateTimeFormat = function (l, q) { return q && q.hour && q.hour12 === false && !q.minute ? { format: () => String(new Date(t).getHours()) } : new DTF(l, q); }; Intl.DateTimeFormat.prototype = DTF.prototype;
      const ozel = { durum: () => ({ simdi: iso(0), profil: PROFIL, takvim: o.sandik ? [{ id: 9, tur: o.sandik, asama: 'oy', oy_verdim: true, oy_bit: iso(72e5), oy_bas: iso(-36e5), sonuc_at: iso(9e6) }] : [], okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } }), rozetler: () => ({ bildirim: 0, ozel: 0, sohbet: 0 }), kimlikler: () => ({}), partiler: () => [], kanunlar: () => [], dernekler: () => [], sohbet_ozet: () => [], bildirim_kutusu: () => [], haberler: () => [], bekleyen_islerim: () => [], ilk_adimlar: () => ({ yeni: false, adimlar: [], rehber: { karsilama: true } }) };
      API = { rpc: async ad => { if (ad === 'meydan_canli') return v; if (ozel[ad]) return JSON.parse(JSON.stringify(ozel[ad]())); return veri.rpc[ad] ? JSON.parse(JSON.stringify(veri.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
      window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {} if (window.SO_ACILIS) SO_ACILIS.kapat(); if (o.kapali) { UZAKTAN.durum.rev = 5; UZAKTAN.durum.moduller = { meydan_3b: false }; } await basla();
    }, { veri, v, o, t });
    if (o.bekle) await page.waitForTimeout(o.bekle); else await page.waitForFunction(() => window.SO_M3D && SO_M3D.var() && document.querySelector('.md-kap.m3s'), null, { timeout: 180000, polling: 500 });
  };
  const S = f => page.evaluate(f), foto = async n => { if (klasor) { await page.waitForTimeout(1500); await page.screenshot({ path: path.join(klasor, n + '.png'), timeout: 180000 }); } }, L = () => S(() => JSON.parse(localStorage.getItem('so_m3') || '{}'));
  const renkli = () => S(() => { const m = SO_M3D.durum().M; m._kare(); const g = document.getElementById('m3Tuval').getContext('webgl2'), b = new Uint8Array(4 * 40), s = new Set(); for (let i = 0; i < 10; i++) { g.readPixels(20 + i * 30, 60 + i * 60, 10, 1, g.RGBA, g.UNSIGNED_BYTE, b); for (let j = 0; j < 40; j += 4) s.add(b[j] >> 4 | (b[j + 1] >> 4) << 4 | (b[j + 2] >> 4) << 8); } return s.size; });
  const M = (il, n, kisa, renk, id = 7) => ({ id, il, n, kisa, renk, bit: '2027-02-01T00:00:00Z' }), E = (il, n, id = 3) => ({ id, il, n }), BOS = { eylem: [], miting: [] };

  await kur('2026-12-29T20:00:00+03:00', BOS); assert(await renkli() > 12, 'şehir çizilmedi'); assert.deepStrictEqual(istek.filter(x => /3b/.test(x)).sort(), ['3b/motor.js', '3b/three.min.js', '3b/veri.js']); await foto('1_aksam'); console.log('akşam', await S(() => [SO_M3D.durum().M.cizim, SO_M3D.durum().M.kademesi()]));
  // çevirince adlar da kayar, bırakınca döner
  const once = await S(() => document.querySelectorAll('.md-ad')[9].getBoundingClientRect().left); await S(() => { SO_M3D.durum().M.cevir(.12); }); await page.waitForTimeout(3000); const son = await S(() => [...document.querySelectorAll('.md-ad')].map(e => { const r = e.getBoundingClientRect(); return [e.textContent, r.left, r.right]; })); assert(Math.abs(son[9][1] - once) > 10, 'adlar kaymadı'); assert(son.every(x => x[1] > -1 && x[2] < 391), JSON.stringify(son)); await foto('2_cevrik'); await S(() => SO_M3D.durum().M.cevir(0));
  // binaya dokun: uçuş, bölüm açılır; dönünce şehir hemen gelir, yeniden inmez
  await page.waitForTimeout(1500); await S(() => document.querySelector('.md-b[data-md-b=ekonomi]').click()); await page.waitForTimeout(1500); assert.strictEqual(await S(() => D.sekme), 'ekonomi'); assert.strictEqual(await S(() => !!document.getElementById('m3Tuval')), false);
  await page.waitForTimeout(900); assert.strictEqual(await S(() => SO_M3D.durum().M.calisiyor()), false, 'başka bölümde çalışıyor'); istek = []; await S(() => sekmeAc('meydan')); await page.waitForTimeout(1200); assert(await S(() => SO_M3D.var() && SO_M3D.durum().M.calisiyor())); assert.strictEqual(istek.filter(x => /3b/.test(x)).length, 0); assert(await renkli() > 12);
  // aşağı kayınca ve boşta durur
  await S(() => { document.getElementById('icerik').scrollTop = 900; }); await page.waitForTimeout(1600); assert.strictEqual(await S(() => SO_M3D.durum().M.calisiyor()), false, 'aşağıda durmadı'); await S(() => { document.getElementById('icerik').scrollTop = 0; }); await page.waitForTimeout(1600); assert(await S(() => SO_M3D.durum().M.calisiyor()));
  // canlı olaylar
  await kur('2026-12-29T20:00:00+03:00', { eylem: [E('Van', 12)], miting: [M('Kars', 6, 'YCP', '#f5d90a')] }); await page.waitForTimeout(2500); assert.strictEqual(await page.locator('.mdc-l').count(), 2); assert(await S(() => getComputedStyle(document.querySelector('.md-sahne>img')).visibility) === 'hidden'); assert(await renkli() > 12); await foto('3_olay'); await S(() => { document.getElementById('icerik').scrollTop = 200; }); await foto('3_olay_alt');
  await kur('2027-01-15T12:00:00+03:00', BOS, { sandik: 'mv' }); await page.waitForTimeout(1500); assert(await renkli() > 12); await foto('4_gunduz_sandik');
  // yılbaşı gecesi, havai fişek, geri sayım
  await kur('2026-12-31T21:00:00+03:00', BOS); assert.strictEqual(await S(() => SO_M3D.durum().M.zamani()), 'kar'); await S(() => { for (let i = 0; i < 5; i++) SO_M3D.fisek(.12 + i * .19, .09 + (i % 2) * .03); }); await page.waitForTimeout(700); assert(await renkli() > 12); if (klasor) { await S(() => { const m = SO_M3D.durum().M; for (let i = 0; i < 5; i++) m.fisek(.12 + i * .19, .1 + (i % 2) * .03); }); await foto('5_yilbasi'); }
  await kur('2026-12-31T22:00:00+03:00', { eylem: [], miting: [M('Kars', 6, 'YCP', '#0a7d3c')] }); await page.waitForTimeout(1500); await foto('6_yilbasi_miting');
  await kur('2026-12-31T23:59:35+03:00', BOS, {}); await page.waitForFunction(() => /^(\d|10|2027)/.test((document.getElementById('mdcSay') || {}).textContent || ''), null, { timeout: 60000 }); await foto('7_geri_sayim');

  // OTOMATİK DÜŞÜRME: yetişemeyen telefon kademe kademe iner, en sonda bugünkü resme döner ve 30 gün denenmez
  await kur('2026-12-29T20:00:00+03:00', BOS); assert.strictEqual(await S(() => SO_M3D.durum().M.kademesi()), 0); 
  await kur('2026-12-29T20:00:00+03:00', { eylem: [E('Van', 12)], miting: [] }, { bekle: 100 }); await page.waitForFunction(() => SO_M3D.var(), null, { timeout: 180000 });
  const iz = await S(() => { const m = SO_M3D.durum().M, z = []; for (let i = 0; i < 12 && SO_M3D.durum().M; i++) { m._uyum(18, 1); z.push(SO_M3D.durum().M ? m.kademesi() : 'resim'); } return z; }); console.log('düşürme', iz.join(' ')); assert.deepStrictEqual([...new Set(iz)], [0, 1, 2, 3, 'resim']);
  await page.waitForTimeout(1800); let l = await L(); assert(l.y > Date.now() + 29 * 864e5 && l.k === 3, JSON.stringify(l)); assert.strictEqual(await page.locator('#m3Tuval').count(), 0); assert.strictEqual(await S(() => getComputedStyle(document.querySelector('.md-sahne>img')).visibility), 'visible'); assert(await S(() => !!document.querySelector('#mdc_aksam_eylem.on')), 'resimdeki eylem gelmedi'); assert(/3D şehri aç/.test(await page.innerText('#m3Ayar'))); await foto('8_dustu');
  await kur('2026-12-29T20:00:00+03:00', BOS, { kalsin: 1, bekle: 4000 }); assert.strictEqual(istek.filter(x => /3b/.test(x)).length, 0, 'eski telefonda yeniden denendi');
  // oyuncu isterse yeniden açar, sonra kapatır
  await S(() => SO_M3D.degis()); await page.waitForFunction(() => SO_M3D.var(), null, { timeout: 180000 }); assert.strictEqual(await S(() => SO_M3D.durum().M.kademesi()), 2); assert(await renkli() > 12); await S(() => SO_M3D.degis()); await page.waitForTimeout(500); assert.strictEqual(await page.locator('#m3Tuval').count(), 0); assert.strictEqual((await L()).kapali, 1);
  // en alt kademe gerçekten çiziyor mu
  await kur('2026-12-29T20:00:00+03:00', BOS, { m3: { v: '1', k: 3, tanit: 1 } }); assert(await renkli() > 10); await foto('9_en_alt_kademe');
  // çökme koruması
  await kur('2026-12-29T20:00:00+03:00', BOS, { m3: { v: '1', k: 0, d: 5, tanit: 1 } }); assert.strictEqual(await S(() => SO_M3D.durum().M.kademesi()), 2); await page.waitForTimeout(7000); l = await L(); assert.strictEqual(l.d, 0); assert.strictEqual(l.c, 0);
  await kur('2026-12-29T20:00:00+03:00', BOS, { m3: { v: '1', k: 2, d: 5, c: 1, tanit: 1 }, bekle: 5000 }); assert.strictEqual(await page.locator('#m3Tuval').count(), 0); assert((await L()).y > Date.now());
  // sistem ekran kartını geri alırsa resme dönülür
  await kur('2026-12-29T20:00:00+03:00', BOS); await S(() => { document.getElementById('m3Tuval').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext(); }); await page.waitForTimeout(1200); assert.strictEqual(await page.locator('#m3Tuval').count(), 0); assert.strictEqual(await S(() => getComputedStyle(document.querySelector('.md-sahne>img')).visibility), 'visible');
  // hiç denenmemesi gerekenler
  for (const [ad, o] of [['eski telefon', { eskiTel: 1 }], ['sunucudan kapalı', { kapali: 1 }]]) { await kur('2026-12-29T20:00:00+03:00', BOS, Object.assign({ bekle: 4000 }, o)); assert.strictEqual(istek.filter(x => /3b/.test(x)).length, 0, ad); assert.strictEqual(await page.locator('#m3Tuval,#m3Ayar').count(), 0, ad); }
  await kur('2026-12-29T20:00:00+03:00', BOS, { kes: ['veri.js'], bekle: 5000 }); assert.strictEqual(await page.locator('#m3Tuval').count(), 0); assert.strictEqual((await L()).y || 0, 0);
  await kur('2026-12-29T20:00:00+03:00', BOS, { deneme: false, bekle: 9000 }); console.log('yazılım kartında:', JSON.stringify(await L()));
  await browser.close(); assert.deepStrictEqual(hata.filter(x => !/deprecated|CONTEXT_LOST|Context Lost/i.test(x)), []); console.log('Meydan 3B testi geçti');
})().catch(e => { console.error(e); process.exit(1); });
