// Tam ekran duyuru sınaması: derlenmiş oyun, sahte RPC; canlıya bağlanmaz. NODE_PATH=$(npm root -g) CHROME=... node gelistirici/test/tam_duyuru_arayuz.js [klasör]
const { chromium } = require('playwright'), fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, ''), DOCS = path.join(__dirname, '../../docs'), kl = process.argv[2] || '/tmp/tdy', veri = require('./veri/gorunum_ornek.js'); fs.mkdirSync(kl, { recursive: true });
const DUY = JSON.parse(fs.readFileSync(path.join(__dirname, 'veri/tam_duyuru_kacuv.json'), 'utf8'));
(async () => {
  const br = await chromium.launch({ executablePath: process.env.CHROME || undefined, args: ['--no-sandbox'] }), hata = [];
  const ac = async (w, h, o) => {
    const p = await br.newPage({ viewport: { width: w, height: h }, isMobile: w < 800, hasTouch: true, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' }); p.on('pageerror', e => hata.push(w + ': ' + e.message));
    await p.route('**/*', r => { const u = r.request().url().split('?')[0]; if (u === 'http://oyun.test/') return r.fulfill({ contentType: 'text/html; charset=utf-8', body: html }); if (o.resimsiz && /duyuru/.test(u)) return r.abort(); const m = u.match(/(?:Se-im-Online|oyun\.test)\/(.+)$/), d = m && path.join(DOCS, m[1]); if (d && !/3b\//.test(d) && fs.existsSync(d) && fs.statSync(d).isFile()) return r.fulfill({ body: fs.readFileSync(d), contentType: 'image/webp', headers: { 'access-control-allow-origin': '*' } }); return r.abort(); });
    await p.goto('http://oyun.test/'); await p.evaluate(() => { localStorage.clear(); localStorage.setItem('so_meydan', '{"tanitim":1}'); });
    p.gir = async () => { await p.goto('http://oyun.test/'); await p.evaluate(async ({ veri, o }) => {
      window.PROFIL = Object.assign({ id: 'x1' }, veri.profil, { cuzdan: { para: 125000 } }); window.CAGRI = [];
      const ozel = { uygulama_ayar: { tam_duyuru: o.duy }, durum: { simdi: o.simdi, profil: PROFIL, takvim: [], okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } }, rozetler: { bildirim: 0, ozel: 0, sohbet: 0 }, kimlikler: {}, partiler: [], kanunlar: [], dernekler: [], sohbet_ozet: [], bildirim_kutusu: [], haberler: [], bekleyen_islerim: [], ilk_adimlar: { yeni: false, adimlar: [], rehber: { karsilama: true } }, meydan_canli: { eylem: [], miting: [] }, hediye_durum: { var: true, kod: 'yilbasi2027', urun: 'ust_kokina', baslik: 'Yeni yılın kutlu olsun', metin: 'Kokina', karakter: true } };
      API = { rpc: async (ad, a) => { CAGRI.push([ad, a]); if (ozel[ad]) return JSON.parse(JSON.stringify(ozel[ad])); return veri.rpc[ad] ? JSON.parse(JSON.stringify(veri.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
      window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {} if (window.SO_ACILIS) SO_ACILIS.kapat(); await basla();
    }, { veri: { profil: veri.profil, rpc: veri.rpc }, o: Object.assign({ simdi: '2026-12-31T16:30:00Z', duy: DUY }, o) }); await p.waitForSelector('.md-ad'); await p.waitForTimeout(3500); };
    await p.gir(); return p;
  };
  const T = '#tamDuyuru', kapa = async p => { await p.evaluate(() => { if (!SO_TAM_DUYURU.geri() || SO_TAM_DUYURU.geri()) throw new Error('geri tuşu'); }); assert(!(await p.$(T))); };
  for (const [w, h] of [[390, 844], [320, 640], [430, 932], [1120, 800]]) {
    const p = await ac(w, h, {}); assert(await p.isVisible(T), 'duyuru yok ' + w); await p.waitForTimeout(500);
    await p.screenshot({ path: path.join(kl, w + '_ust.png') });
    assert(await p.evaluate(() => { const i = document.querySelector('#tamDuyuru img'); return i.complete && i.naturalWidth === 1080; }), 'görsel inmedi');
    assert.deepStrictEqual(await p.evaluate(() => [...document.querySelectorAll('#tamDuyuru *')].filter(e => { const r = e.getBoundingClientRect(); return r.right > innerWidth + 1 || r.left < -1; }).length), 0);
    assert(await p.evaluate(() => { const r = document.querySelector('#tamDuyuru button').getBoundingClientRect(); return r.bottom <= innerHeight && document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2).tagName === 'BUTTON'; }), 'düğme örtülü');
    await p.evaluate(() => { document.querySelector('.tdy-kay').scrollTop = 99999; }); await p.waitForTimeout(150); await p.screenshot({ path: path.join(kl, w + '_alt.png') });
    await p.click(T + ' button'); assert(!(await p.$(T))); assert.strictEqual(await p.evaluate(() => CAGRI.filter(x => x[0] === 'tanitim_tamam').length), 1);
    await p.gir(); assert(!(await p.$(T)), 'ikinci girişte yine çıktı'); await p.close();
  }
  for (const [ad, o] of [['satır yok', { duy: null }], ['kapalı', { duy: Object.assign({}, DUY, { acik: false }) }], ['süresi bitti', { simdi: '2027-01-05T10:00:00Z' }]]) { const p = await ac(390, 844, o); assert(!(await p.$(T)), ad + ' iken göründü'); await p.close(); }
  { const p = await ac(390, 844, { resimsiz: 1 }); await p.waitForTimeout(500); assert(await p.isVisible(T + ' h2') && !(await p.$(T + ' img'))); await kapa(p); await p.close(); }
  { const p = await ac(390, 844, {}); await p.waitForTimeout(6000); assert(!(await p.$('#modal')), 'duyuru açıkken başka pencere açıldı'); await p.close(); }
  await br.close(); assert.deepStrictEqual(hata, []); console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
