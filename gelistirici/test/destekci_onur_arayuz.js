// 09.12.2026 · Destekçiler Onur Listesi + Genel Merkez Büyük Bağışçılar arayüz testi (sahte RPC; 390 ve 320 px).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/destekci_onur_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/onur_ekran'; fs.mkdirSync(klasor, { recursive: true });
const kaynak = fs.readFileSync(path.join(__dirname, '../www/destekci_onur.js'), 'utf8');
assert.ok(!/https?:\/\/|github\.io|feniksklein\./i.test(kaynak), 'destekci_onur.js içinde web adresi var');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    for (const dolu of [false, true]) {
      const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300) + ' @ ' + String(e.stack).split('\n').slice(1, 3).join(' | ')));
      await page.route('**/*', r => {
        const u = new URL(r.request().url());
        if (u.hostname !== 'oyun.test') return r.abort();
        const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
        if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
        r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
      });
      await page.goto('http://oyun.test/index.html');
      await page.waitForFunction(() => typeof window.destekciOnurEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
      await page.evaluate((dolu) => {
        const s = (g) => new Date(Date.now() + g * 864e5).toISOString();
        const p = (kisa, renk) => ({ kisa, renk });
        const ku = []; for (let i = 0; i < 17; i++) ku.push({ kad: 'k' + i, ad: i === 3 ? 'Muhammed Enes Akdenizoğlu Uzunsoyad' : 'Kurucu ' + (i + 1), zaman: s(-17 + i / 10), parti: i % 2 ? p('MBP', '#ef8f00') : null });
        window.ONUR = { ay: '2026-12', ay_ad: 'Aralık 2026', kurucular: ku, destekciler: [{ kad: 'd1', ad: 'Destek Veren', zaman: s(-5), parti: p('CYP', '#c62828') }],
          bu_ay: dolu ? [{ kad: 'a', ad: 'Altın Kişi', kademe: 3 }, { kad: 'b', ad: 'Bronz Kişi', kademe: 1 }] : [],
          duvar: dolu ? [{ kad: 'a', ad: 'Altın Kişi', kademe: 3, ay_sayi: 2, ilk: '2026-11', parti: p('CYP', '#c62828') }, { kad: 'b', ad: 'Bronz Kişi', kademe: 1, ay_sayi: 1, ilk: '2026-12', parti: null }] : [] };
        window.calls = [];
        API = { rpc: async (ad, a) => {
          calls.push({ ad, a });
          if (ad === 'destekci_onur') return JSON.parse(JSON.stringify(ONUR));
          if (ad === 'parti_bagiscilar') return { liste: dolu ? [{ kad: 'f', ad: 'Ferhat Toruk', toplam: 750000, adet: 3, unvan: true }, { kad: 'g', ad: 'İkinci Bağışçı', toplam: 250000, adet: 1, unvan: false }] : [] };
          if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
          if (/liste|lar$|ler$|listesi/.test(ad)) return [];
          return {};
        } };
        D.durum = { profil: { id: 'x', il_id: 6, kad: 'ben', makamlar: [], cuzdan: { para: 1, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
        D.yigin = [];
        window.magazaEkrani = window.magazaEkrani || function () {};
        setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
      }, dolu);
      const gor = (m) => page.waitForFunction(m => document.body.textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
      const tasma = async (sec, ad, boy) => {
        const x = await page.evaluate((sec) => [...document.querySelectorAll(sec + ' *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).slice(0, 3).map(el => el.className + ':' + el.tagName), sec);
        const z = await page.evaluate((sec) => [...document.querySelectorAll(sec + ' button')].filter(b => { const r = b.getBoundingClientRect(); return r.height > 0 && r.height < 40; }).map(b => b.className).slice(0, 3), sec);
        if (x.length) hatalar.push(gen + ' ' + ad + ' taşma ' + x); if (z.length) hatalar.push(gen + ' ' + ad + ' küçük düğme ' + z);
        await page.setViewportSize({ width: gen, height: boy }); await page.screenshot({ path: `${klasor}/${gen}_${ad}.png` }); await page.setViewportSize({ width: gen, height: 844 });
      };
      await page.evaluate(() => destekciOnurAc());
      await gor('Oyunu Ayakta Tutanlar'); await gor('KURUCU NO 017'); await gor('Destekçi Rozeti Sahipleri');
      if (dolu) { await gor('Tüm Zamanların Duvarı'); await gor('2 ay · ilk Kasım 2026'); } else { await gor('Duvar bu ay henüz boş'); }
      assert.ok(!(await page.evaluate(() => /₺|TL/.test(document.getElementById('doKap').textContent))), 'onur listesinde tutar olmamalı');
      await tasma('#doKap', 'onur_' + (dolu ? 'dolu' : 'bos'), 2600);
      await page.evaluate(() => { window.oyuncuKart = (k) => { window.acilanKart = k; }; document.querySelector('#doKap .do-pl').click(); });
      assert.equal(await page.evaluate(() => window.acilanKart), 'k0');
      // Gündem duvarı kartı (magaza_paket2 içindeki gundemHtml dışarı açık değil; boş durum düğmesi metni kaynakta)
      await page.close();
    }
  }
  const mp = fs.readFileSync(path.join(__dirname, '../www/magaza_paket2.js'), 'utf8');
  assert.ok(/m2-duvar-bos/.test(mp) && /Onur listesi ›/.test(mp), 'Gündem boş duvar kartı yok');
  const gm = fs.readFileSync(path.join(__dirname, '../www/genel_merkez.js'), 'utf8');
  assert.ok(/parti_bagiscilar/.test(gm) && /Büyük Bağışçılar/.test(gm), 'Genel Merkez bağışçı kartı yok');
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('destekci_onur_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
