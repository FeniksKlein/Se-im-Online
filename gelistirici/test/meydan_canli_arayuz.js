// Yaşayan Meydan arayüz testi — derlenmiş oyunla, sahte RPC; canlıya bağlanmaz.
// Çalıştır: NODE_PATH=… node gelistirici/test/meydan_canli_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const GORSEL = path.join(__dirname, '../../docs/meydan'), klasor = process.argv[2] || null; if (klasor) fs.mkdirSync(klasor, { recursive: true });
const veri = require('./veri/gorunum_ornek.js');
(async () => {
  const browser = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME, args: ['--no-sandbox'] } : {}); const hata = [];
  for (const [W, H] of [[390, 844], [320, 600], [430, 932], [820, 1180]]) {
    const page = await browser.newPage({ viewport: { width: W, height: H }, isMobile: W < 700, hasTouch: true, deviceScaleFactor: W === 390 ? 2 : 1, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hata.push(W + ': ' + e.message)); let kes = [], istek = [];
    await page.route('**/*', r => {
      const u = r.request().url(); if (u.split('?')[0] === 'http://oyun.test/') return r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html });
      const m = u.match(/\/meydan\/([\w]+)\.webp/); if (m) { istek.push(m[1]); const f = path.join(GORSEL, m[1] + '.webp'); if (kes.includes(m[1]) || !fs.existsSync(f)) return r.abort(); return r.fulfill({ contentType: 'image/webp', body: fs.readFileSync(f) }); }
      return r.abort();
    });
    // t: sunucu saati; v: meydan_canli yanıtı ('yok' = işlev sunucuda yok); sandik: açık genel seçim
    const kur = async (t, v, o = {}) => {
      kes = o.kes || []; istek = [];
      await page.goto('http://oyun.test/'); await page.waitForTimeout(200); await page.evaluate(o => { localStorage.clear(); localStorage.setItem('so_meydan', '{"tanitim":1}'); if (o.dur) localStorage.setItem('so_meydan_dur', '1'); }, o);
      await page.clock.install({ time: new Date(t) }).catch(() => {}); await page.clock.setSystemTime(new Date(t)).catch(() => {});
      await page.goto('http://oyun.test/'); await page.waitForTimeout(300);
      await page.evaluate(async ({ veri, v, o, t }) => {
        window.PROFIL = Object.assign({}, veri.profil, { cuzdan: { para: 125000 } }); window.__cagri = {}; const iso = ms => new Date(new Date(t).getTime() + ms).toISOString();
        const ozel = { durum: () => ({ simdi: iso(0), profil: PROFIL, takvim: o.sandik ? [{ id: 9, tur: o.sandik, asama: 'oy', oy_verdim: true, oy_bit: iso(72e5), oy_bas: iso(-36e5), sonuc_at: iso(9e6) }] : [], okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } }), rozetler: () => ({ bildirim: 0, ozel: 0, sohbet: 0 }), kimlikler: () => ({}), partiler: () => [], kanunlar: () => [], dernekler: () => [], sohbet_ozet: () => [], bildirim_kutusu: () => [], haberler: () => [], bekleyen_islerim: () => [], ilk_adimlar: () => ({ yeni: false, adimlar: [], rehber: { karsilama: true } }) };
        API = { rpc: async (ad, arg) => { __cagri[ad] = (__cagri[ad] || 0) + 1; if (ad === 'meydan_canli') { if (v === 'yok') throw new Error('function not found'); return v; } if (ozel[ad]) return JSON.parse(JSON.stringify(ozel[ad]())); return veri.rpc[ad] ? JSON.parse(JSON.stringify(veri.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
        window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {}
        if (window.SO_ACILIS) SO_ACILIS.kapat(); if (o.kapali) { UZAKTAN.durum.rev = 5; UZAKTAN.durum.moduller = { meydan_canli: false }; } await basla();
      }, { veri, v, o, t });
      await page.waitForTimeout(o.bekle || 2200);
    };
    const on = () => page.evaluate(() => [...document.querySelectorAll('.md-sahne img.mdc.on')].map(e => e.id.slice(4)).sort());
    const led = () => page.evaluate(() => { const l = document.getElementById('mdcLed'); return l && !l.hidden ? l.innerText.replace(/\s+/g, ' ') : ''; });
    const foto = async n => { if (klasor) await page.screenshot({ path: path.join(klasor, `${n}_${W}.png`) }); };
    const duzen = async n => { const t = await page.evaluate(() => { const k = [...document.querySelectorAll('.md-ad,.mdc-l>span')].map(e => [e.textContent, e.getBoundingClientRect()]), o = []; for (let i = 0; i < k.length; i++) { if (k[i][1].left < -1 || k[i][1].right > innerWidth + 1) o.push('taşma ' + k[i][0]); for (let j = i + 1; j < k.length; j++) { const x = k[i][1], y = k[j][1]; if (x.left < y.right && y.left < x.right && x.top < y.bottom && y.top < x.bottom) o.push(k[i][0] + ' × ' + k[j][0]); } } return o; }); assert.deepStrictEqual(t, [], W + ' ' + n); };
    const M = (il, n, kisa, renk, id = 7) => ({ id, il, n, kisa, renk, bit: '2027-02-01T00:00:00Z' }), E = (il, n, id = 3) => ({ id, il, n }), BOS = { eylem: [], miting: [] };

    await kur('2026-12-29T14:00:00+03:00', BOS); assert.deepStrictEqual(await on(), []); assert.strictEqual(await led(), ''); assert.deepStrictEqual(istek.filter(x => !/^gun_/.test(x) || /eylem|miting|kuyruk/.test(x)), [], 'gereksiz görsel indi'); await foto('1_sakin');
    await kur('2026-12-29T14:00:00+03:00', { eylem: [E('Afyonkarahisar', 84)], miting: [M('Kahramanmaraş', 31, 'JÖN', '#1d4ed8')] }); assert.deepStrictEqual(await on(), ['gun_eylem', 'gun_miting']); assert(/EYLEM Afyonkarahisar|MİTİNG Kahramanmaraş/.test(await led()), await led()); await duzen('gündüz'); await foto('2_gunduz');
    assert.strictEqual(await page.evaluate(() => document.getElementById('mdcPerde').textContent), 'JÖN');
    await page.evaluate(() => { window.mitingMeydanEkrani = id => { window.__acildi = 'miting ' + id; }; window.sokakHareketleriEkrani = () => { window.__acildi = 'eylem'; }; try { mitingMeydanEkrani = window.mitingMeydanEkrani; } catch (_) {} document.querySelector('.mdc-l[data-o=miting]').click(); }); await page.waitForTimeout(300); assert.strictEqual(await page.evaluate(() => window.__acildi), 'miting 7');
    await kur('2026-12-29T20:00:00+03:00', { eylem: [E('Van', 12), E('İzmir', 9, 4)], miting: [M('Kars', 6, 'YCP', '#f5d90a')] }); assert.deepStrictEqual(await on(), ['aksam_eylem', 'aksam_miting']); assert(/2 ilde eylem/.test(await page.innerText('#mdcOlay'))); await duzen('akşam'); await page.evaluate(() => { document.getElementById('icerik').scrollTop = 260; }); await page.waitForTimeout(500); await foto('3_aksam');
    await page.evaluate(() => { try { sokakHareketleriEkrani = () => { window.__acildi = 'eylem'; }; } catch (_) {} window.sokakHareketleriEkrani = () => { window.__acildi = 'eylem'; }; document.querySelector('.mdc-l[data-o=eylem]').click(); }); await page.waitForTimeout(300); assert.strictEqual(await page.evaluate(() => window.__acildi), 'eylem');
    // sandık günü miting çizilmez; ön seçimde kuyruk olmaz
    await kur('2027-01-01T12:00:00+03:00', { eylem: [], miting: [M('Kars', 6, 'YCP', '#f5d90a')] }, { sandik: 'mv' }); assert.deepStrictEqual(await on(), ['gun_kuyruk']); assert(/SEÇİM Sandık açık/.test(await led())); await foto('4_sandik');
    await kur('2026-12-29T14:00:00+03:00', BOS, { sandik: 'bel_on' }); assert.deepStrictEqual(await on(), []);
    // yılbaşı
    await kur('2026-12-31T17:58:00+03:00', BOS); assert.deepStrictEqual(await on(), []);
    await kur('2026-12-31T21:00:00+03:00', BOS, { bekle: 3500 }); assert.deepStrictEqual(await on(), ['kar_ana']); assert(/Mutlu yıllar/.test(await page.innerText('#mdDurum'))); assert(/Mutlu yıllar/.test(await led())); await duzen('yılbaşı');
    const gok = await page.evaluate(() => { const r = document.getElementById('mdcGok').getBoundingClientRect(), u = document.getElementById('mdUst').getBoundingClientRect(), s = document.querySelector('#mdcGok span').getBoundingClientRect(), m = document.querySelector('.md-sahne').getBoundingClientRect(); return { acik: r.bottom - u.bottom, yazi: s.top - u.bottom, anit: (m.top + m.height * .145) - r.bottom }; }); console.log(W, gok); assert(gok.acik > 60 && gok.anit > -2, 'gökyüzü dar'); await foto('5_yilbasi');
    const kutu = await page.evaluate(() => { const r = document.getElementById('mdcGok').getBoundingClientRect(), u = document.getElementById('mdUst').getBoundingClientRect(); return [r.left + r.width * .3, u.bottom + 25]; }); for (let i = 0; i < 4; i++) { await page.mouse.click(kutu[0] + i * W * .12, kutu[1] + (i % 2) * 12); await page.waitForTimeout(260); } await page.waitForTimeout(500);
    assert(await page.evaluate(() => SO_MEYDAN_CANLI.durum.par.length > 20 && document.getElementById('mdcGok').classList.contains('at')), 'havai fişek yok'); await foto('6_fisek');
    await kur('2026-12-31T22:00:00+03:00', { eylem: [E('Van', 12)], miting: [M('Kars', 6, 'YCP', '#0a7d3c')] }, { bekle: 3500 }); assert.deepStrictEqual(await on(), ['kar_ana', 'kar_eylem', 'kar_miting']); await duzen('karlı olay'); await foto('7_karli_olay');
    await kur('2026-12-31T23:41:00+03:00', BOS, { bekle: 3500 }); assert(/^YENİ YILA 18:5\d/.test(await led()), await led());
    await kur('2026-12-31T23:59:53+03:00', BOS, { bekle: 1500 }); assert(/^[1-9]$/.test(await page.evaluate(() => (document.getElementById('mdcSay') || {}).textContent)), 'geri sayım'); await foto('8_geri'); await page.waitForTimeout(9000); assert(/^2027/.test(await page.evaluate(() => (document.getElementById('mdcSay') || {}).textContent))); await foto('9_2027');
    await kur('2027-01-01T21:00:00+03:00', BOS, { bekle: 3000 }); assert.deepStrictEqual(await on(), ['kar_ana']); await kur('2027-01-02T21:00:00+03:00', BOS); assert.deepStrictEqual(await on(), []);
    // aksilikler: işlev yok, görsel gelmiyor, kapatılmış, hareket kapalı
    await kur('2026-12-29T20:00:00+03:00', 'yok'); assert.deepStrictEqual(await on(), []);
    await kur('2026-12-31T21:00:00+03:00', { eylem: [E('Van', 12)], miting: [] }, { kes: ['kar_ana'], bekle: 4500 }); assert.deepStrictEqual(await on(), ['aksam_eylem']); assert.strictEqual(await page.locator('#mdcGok').count(), 0);
    await kur('2026-12-31T21:00:00+03:00', { eylem: [E('Van', 12)], miting: [] }, { kapali: true }); assert.strictEqual(await page.locator('.mdc-l,#mdcGok,img.mdc').count(), 0); assert.strictEqual(await page.evaluate(() => __cagri.meydan_canli || 0), 0);
    await kur('2026-12-31T21:00:00+03:00', BOS, { dur: true, bekle: 3000 }); assert.deepStrictEqual(await on(), ['kar_ana']); assert.strictEqual(await page.evaluate(() => { const c = document.getElementById('mdcTuval'), v = c.getContext('2d').getImageData(0, 0, c.width, c.height).data; let n = 0; for (let i = 3; i < v.length; i += 40) n += v[i] ? 1 : 0; return n; }), 0); await page.evaluate(() => document.querySelector('[data-md-x=hareket]').click()); await page.waitForTimeout(900); assert(await page.evaluate(() => SO_MEYDAN_CANLI.durum.raf > 0));
    // çağrı sayısı ve uyku
    assert(await page.evaluate(() => __cagri.meydan_canli) === 1, 'fazla çağrı'); await page.evaluate(() => { SO_MEYDAN_CANLI.durum.dok = Date.now() - 1e5; }); await page.waitForTimeout(400); assert.strictEqual(await page.evaluate(() => SO_MEYDAN_CANLI.durum.raf), 0, 'boşta durmuyor');
    await page.close(); console.log(W, 'tamam');
  }
  await browser.close(); assert.deepStrictEqual(hata, []); console.log('Yaşayan Meydan testi geçti');
})().catch(e => { console.error(e); process.exit(1); });
