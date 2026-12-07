// 07.12.2026: Şirketler Arası Ticaret (toptan) — teklif iptali arayüz testi (sahte RPC, ağ yok, canlıya bağlanmaz).
// Çalıştır: HTML_PATH=gelistirici/dist/index.html NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/toptan_iptal_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../../docs/index.html');
const html = fs.readFileSync(htmlYol, 'utf8')
  .replace(/<script src="https:[^"]+"><\/script>/g, '')
  .replace(/<script src="([\w.-]+\.js)(?:\?[^"]*)?"><\/script>/g, (t, ad) => {
    const f = path.join(path.dirname(htmlYol), ad);
    return fs.existsSync(f) ? '<script>' + fs.readFileSync(f, 'utf8') + '</script>' : t;
  });
const klasor = process.argv[2] || null;
const veri = require('./veri/gorunum_ornek.js');
const ileri = new Date(Date.now() + 20 * 36e5).toISOString(), geri = new Date(Date.now() - 36e5).toISOString();
const T = (id, o) => Object.assign({ id, alici: 900, satici: 101, alici_ad: 'Mahalle Marketim', satici_ad: 'Ege Süt Fabrikası', urun: 'sut', adet: 5, birim: 60, toplam: 300,
  durum: 'teklif', son_tarih: ileri, olusturma: geri, alici_yetkili: true, satici_yetkili: false }, o);
const PANEL = { sirketler: [{ id: 900, ad: 'Mahalle Marketim', tur: 'magaza', kasa: 50000 }],
  stoklar: Array.from({ length: 230 }, (_, i) => ({ sirket: 101 + i, ad: 'Fabrika ' + i, urun: 'sut', adet: 50, fiyat: 60 })),
  teklifler: [T(16), T(15, { urun: 'icecek' }), T(14, { alici: 5, satici: 900, alici_ad: 'Başka Market', satici_ad: 'Mahalle Marketim', alici_yetkili: false, satici_yetkili: true }), T(9, { durum: 'suresi_doldu' })] };
(async () => {
  const browser = await chromium.launch({ headless: true });
  for (const W of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: W, height: 844 }, isMobile: true, hasTouch: true, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    const hatalar = []; page.on('pageerror', e => hatalar.push(e.message));
    await page.route('**/*', r => r.request().url() === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
    await page.goto('http://oyun.test/'); await page.waitForTimeout(300);
    await page.evaluate(({ v, panel }) => {
      window.PROFIL = v.profil; window.__islem = []; window.__p = panel;
      API = { rpc: async (ad, arg) => {
        if (ad === 'durum') return { simdi: new Date().toISOString(), profil: PROFIL, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
        if (ad === 'kamu_toptan_panel') return JSON.parse(JSON.stringify(window.__p));
        if (ad === 'kamu_toptan_islem') { window.__islem.push(arg);
          const acik = window.__p.teklifler.filter(x => x.durum === 'teklif' && x.alici_yetkili && (arg.p_eylem === 'iptal_tum' || x.id === arg.p_id));
          if (arg.p_eylem.startsWith('iptal')) acik.forEach(x => { x.durum = 'iptal'; });
          return { durum: 'iptal', adet: acik.length }; }
        if (ad === 'kimlikler') return {}; if (ad === 'rozetler') return { bildirim: 0, ozel: 0, sohbet: 0 };
        if (ad === 'partiler' || ad === 'kanunlar') return [];
        return v.rpc[ad] ?? null;
      } };
      D.durum = { profil: PROFIL, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
    }, { v: veri, panel: PANEL });
    const foto = async (ad) => { if (klasor) await page.screenshot({ path: path.join(klasor, `${ad}_${W}.png`), fullPage: true }); };
    await page.evaluate(() => ekranAc(kamuToptanEkrani)); await page.waitForTimeout(900);
    await foto('toptan');
    const dugme = page.locator('#ktVerdigim button', { hasText: 'Teklifi iptal et' });
    assert.strictEqual(await dugme.count(), 2, 'Açık iki teklif üstte');
    assert.ok(await page.evaluate(() => document.querySelector('#ktVerdigim').getBoundingClientRect().top < document.querySelector('#kt_alici').getBoundingClientRect().top), 'Formdan önce');
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth + 1), 'Taşma');
    await dugme.first().click(); await page.waitForTimeout(300); await foto('toptan_onay');
    assert.strictEqual(await page.textContent('#modal #hayir'), 'Hayır, teklif kalsın');
    await page.click('#modal #hayir'); await page.waitForTimeout(200);
    assert.deepStrictEqual(await page.evaluate(() => window.__islem), [], 'Vazgeçince istek yok');
    await dugme.first().click(); await page.click('#modal #evet'); await page.waitForTimeout(700);
    assert.deepStrictEqual(await page.evaluate(() => window.__islem), [{ p_eylem: 'iptal', p_id: 16 }], 'Tek iptal');
    // Toplu iptal: ilk teklif bu arada kabul edilmiş (hata) olsa da diğerleri iptal edilir
    await page.evaluate(() => { window.__islem = []; window.__p.teklifler.unshift(Object.assign({}, window.__p.teklifler[1], { id: 17 }), Object.assign({}, window.__p.teklifler[1], { id: 18 }));
      const eski = API.rpc; API.rpc = async (ad, arg) => { if (ad === 'kamu_toptan_islem' && arg.p_id === 17) { window.__islem.push(arg); window.__p.teklifler.find(x => x.id === 17).durum = 'tamam'; throw new Error('Acik teklif bulunamadi'); } return eski(ad, arg); };
      return kamuToptanEkrani(); }); await page.waitForTimeout(500);
    await page.click('#ktVerdigim button:has-text("Tüm tekliflerimi iptal et (3)")'); await page.click('#modal #evet'); await page.waitForTimeout(900);
    assert.deepStrictEqual(await page.evaluate(() => window.__islem.map(x => x.p_id)), [17, 18, 15], 'Toplu iptal');
    assert.strictEqual(await page.locator('#ktVerdigim').count(), 0, 'Açık teklif kalmadı');
    assert.strictEqual(await page.locator('#icerik button', { hasText: 'Siparişi kabul et' }).count(), 1, 'Gelen teklif duruyor');
    assert.deepStrictEqual(hatalar, [], 'Sayfa hatası: ' + hatalar.join(' | '));
    await page.close();
  }
  await browser.close(); console.log('TAMAM');
})().catch(err => { console.error('HATA:', err.message); process.exit(1); });
