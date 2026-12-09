// 09.12.2026 · Yatırım tesisleri arayüz testi (sahte RPC; 390 ve 320 px). Ana ekran, kur penceresi, tarife penceresi, tahsil.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/yatirim_tesisleri_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/yatirim_tesis_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.yatirimTesisleriEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString();
      window.calls = [];
      const p = { stopaj: 0.15, harc: 0.3, kasa_gun: 7, omur: 180, yasli_verim: 0.5, yenile: 0.3, sokum: 0.5, prim_ust: 0.6, tarife_min: 0.6, tarife_max: 1.3, tarife_adim: 0.2, tarife_ara_gun: 7, piyasa_orani: 0.6, hazine_taban: 100, butce_milyar: 25, hesap_gun: 7, d1: 500000, d2: 2000000, d3: 5000000, k1: 1, k2: 0.6, k3: 0.35, k4: 0.2 };
      const kat = (kod, ad, kaynak, bedel, oran, statu, pot, dolu, kap, prim) => ({ kod, ad, sinif: 'enerji', kaynak, oran, statu, statu_ad: ['Yeni Gelen', 'Vatandaş', 'Saygın Vatandaş', 'Kanaat Önderi'][statu], aciklama: 'Açıklama metni burada; uzun bir cümle olabilir ve satır kırmalıdır.', degisken: 0.2, mevsim: 0.8, omur: 240, pot, bedel, prim, dolu, kap, tahmin: Math.round(bedel * oran * pot * 0.8 * 0.7) });
      window.YT = { simdi: s(0), aktif: true, yonetici: false, il: 42, il_ad: 'Konya', p, tarife: 1, tarife_kim: 'Mehmet Uzunsoyadlıoğlu', tarife_makam: 'Sanayi ve Teknoloji Bakanlığı', tarife_yetkili: true, garanti: true,
        statu: 2, statu_ad: 'Saygın Vatandaş', hak: 3, hesap_gun_ok: true, toplam_bedel: 1650000, kademe: 0.7273, para: 2500000,
        iller: [{ id: 42, ad: 'Konya' }, { id: 35, ad: 'İzmir' }, { id: 20, ad: 'Denizli' }],
        katalog: [kat('gunes_cati', 'Çatı güneş paneli (GES)', 'hazine', 150000, 0.017, 1, 1, 3, 35, 7714), kat('gunes_arazi', 'Arazi güneş santrali (GES)', 'hazine', 1500000, 0.017, 2, 1, 11, 11, 0),
          kat('jeotermal', 'Jeotermal santral (JES)', 'hazine', 3000000, 0.012, 3, 0, 0, 0, 0), kat('maden', 'Maden ruhsatı ve ocağı', 'piyasa', 5000000, 0.022, 3, 0.75, 0, 3, 0)],
        tesislerim: [{ id: 1, tip: 'gunes_arazi', ad: 'Arazi güneş santrali (GES)', il: 'Konya', bedel: 1500000, prim: 0, kasa: 112000, tavan: 120000, gunluk: 16200, son_net: 18100, son_hava: 1.117, son_not: null, toplam: 320000, uretim_gun: 20, kuruldu: s(-500), yenileme: 0, kaynak: 'hazine', sokum: 666667, yenile_bedel: 450000 },
          { id: 2, tip: 'gunes_cati', ad: 'Çatı güneş paneli (GES)', il: 'Konya', bedel: 150000, prim: 0, kasa: 15500, tavan: 15500, gunluk: 2200, son_net: 0, son_hava: 0.9, son_not: 'Kasa doldu; tahsil etmediğin için üretimin bir kısmı yandı.', toplam: 200000, uretim_gun: 120, kuruldu: s(-3000), yenileme: 0, kaynak: 'hazine', sokum: 25000, yenile_bedel: 45000 }],
        dun: { gun: '2026-12-09', tesis: 2, hazine_tl: 18100, piyasa_tl: 0, olcek: 1 }, tarife_gecmis: [] };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'tesis_durum') return JSON.parse(JSON.stringify(YT));
        if (ad === 'tesis_islem') return { tamam: true, tutar: 127500 };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 42, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const tasma = async (ad) => {
      const x = await page.evaluate(() => [...document.querySelectorAll('#yttKap *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).slice(0, 3).map(el => el.className + ':' + el.tagName));
      const y = await page.evaluate(() => [...document.querySelectorAll('#modal .ytt-form input,#modal .ytt-form select,#modal .ytt-form textarea,#yttKap .ytt-form select')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).length);
      if (x.length) hatalar.push(gen + ' ' + ad + ' taşma ' + x); if (y) hatalar.push(gen + ' ' + ad + ' küçük yazı');
      await page.setViewportSize({ width: gen, height: 2600 }); await page.screenshot({ path: `${klasor}/${gen}_${ad}.png` }); await page.setViewportSize({ width: gen, height: 844 });
    };
    const gor = (m) => page.waitForFunction(m => document.body.textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
    await page.evaluate(() => yatirimTesisleriEkrani());
    await gor('Tesis kasalarında bekleyen gelir'); await gor('Hepsini tahsil et'); await gor('Kapasite doldu'); await gor('Bu ilde kurulamaz'); await gor('Kasa doldu'); await gor('Alım tarifesini değiştir');
    await tasma('ana');
    await page.evaluate(() => yttKur('gunes_cati')); await gor('Kendini ödeme süresi'); await tasma('kur');
    await page.click('#yttTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'tesis_islem' && c.a.p_islem === 'kur'));
    const kur = await page.evaluate(() => calls.filter(c => c.a && c.a.p_islem === 'kur').pop()); assert.deepEqual(kur.a.p_veri, { tip: 'gunes_cati', il: 42 });
    await page.evaluate(() => yttTarife()); await page.fill('#yttOran', '90'); await page.fill('#yttGer', 'Hazine üzerindeki yükü azaltmak için tarife düşürülmüştür.'); await tasma('tarife');
    await page.click('#yttTamam'); await page.waitForFunction(() => calls.some(c => c.a && c.a.p_islem === 'tarife'));
    const tr = await page.evaluate(() => calls.filter(c => c.a && c.a.p_islem === 'tarife').pop()); assert.equal(tr.a.p_veri.oran, 0.9);
    await page.evaluate(() => yttTahsil(null)); await page.waitForFunction(() => calls.some(c => c.a && c.a.p_islem === 'tahsil'));
    // il değişince yeniden ister
    await page.selectOption('#yttIl', '35'); await page.waitForFunction(() => calls.some(c => c.ad === 'tesis_durum' && c.a && c.a.p_il === 35));
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('yatirim_tesisleri_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
