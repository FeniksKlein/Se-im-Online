// 12.12.2026 · Seçim sekmesindeki Türkiye haritası (secim_harita.js) arayüz testi — sahte RPC, 390 ve 320 px.
// node gelistirici/test/secim_harita_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/shr_ekran'; fs.mkdirSync(klasor, { recursive: true });
const kaynak = fs.readFileSync(path.join(__dirname, '../www/secim_harita.js'), 'utf8');
assert.ok(!/https?:\/\/|github\.io|feniksklein\./i.test(kaynak), 'secim_harita.js içinde web adresi var');

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    const sayfaHata = []; page.on('pageerror', e => sayfaHata.push(e.message.slice(0, 160)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.SO_ALT_MENU && window.secimHaritasi && typeof iskelet === 'function' && typeof EKRAN === 'object' && EKRAN.k_secim, null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (g) => new Date(Date.now() + g * 864e5).toISOString();
      const P = [['CYP', '#c62828', 1], ['MBP', '#ef8f00', 2], ['JÖN', '#5e35b1', 26], ['MKP', '#2e7d32', 4], ['DETP', '#00838f', 25]];
      const harita = Object.keys(VERI.harita.il).map((id, i) => {
        const p = P[i % 5], q = P[(i + 2) % 5];
        return { id: +id, ad: (VERI.iller || []).find(x => x.id === +id)?.ad || ('İl ' + id), mv: 2 + (i % 9), oyuncu: (i * 7) % 60, gelisim: 40 + (i * 13) % 55,
          bel: i % 9 === 4 ? null : { kad: 'Başkan' + id, parti: { kisa: p[0], renk: p[1], id: p[2] } },
          vekil: i % 11 === 3 ? [] : [{ n: 1 + (i % 4), kisa: q[0], renk: q[1], parti_id: q[2] }, { n: 1, kisa: p[0], renk: p[1], parti_id: p[2] }] };
      });
      window.__harita = 0;
      API = { rpc: async (ad) => { if (ad === 'harita') { window.__harita++; return harita; } if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: {} }; if (/liste|lar$|ler$/.test(ad)) return []; return {}; } };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'ben', parti: { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' }, makamlar: [], cuzdan: { para: 1000, dolu: true }, olusturma: s(-10), yetkiler: { liste: [] } }, takvim: [], simdi: s(0) };
      D.okunmamis = { bildirim: 0, ozel: 0, sohbet: 0 }; D.yigin = [];
      window.__ilDetay = []; window.ilDetay = (id) => window.__ilDetay.push(id);
      window.__sekme = []; const eski = window.sekmeAc; window.sekmeAc = function (k) { window.__sekme.push(k); return eski.apply(this, arguments); };
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    await page.evaluate(() => sekmeAc('k_secim'));
    await page.waitForSelector('#amHarita .shr svg path', { timeout: 8000 });
    await page.waitForTimeout(300);
    const a = await page.evaluate(() => {
      const k = document.getElementById('amHarita');
      return { yol: k.querySelectorAll('path[data-shr-il]').length, metin: k.innerText, sec: k.querySelector('path.sec')?.getAttribute('data-shr-il'),
        sira: [...document.querySelectorAll('#amSonuc, #amSonucUst, #amHarita, .am-bolum')].map(e => e.id || 'bolum').slice(0, 3),
        eskiSatir: [...document.querySelectorAll('.am-k b')].some(b => b.textContent === 'Türkiye haritası'),
        tasma: [...document.querySelectorAll('#amHarita *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1; }).length,
        kucuk: [...k.querySelectorAll('button')].filter(b => b.getBoundingClientRect().height < 44).map(b => b.className + ':' + b.textContent + ':' + b.getBoundingClientRect().height.toFixed(1)).join(',') };
    });
    if (a.yol !== 81) hatalar.push(`${gen}: haritada ${a.yol} il`);
    if (a.sec !== '35') hatalar.push(`${gen}: başta oyuncunun ili seçili değil (${a.sec})`);
    if (!/SENİN İLİN/.test(a.metin)) hatalar.push(`${gen}: "Senin ilin" yok`);
    if (a.sira.join(',') !== 'amSonucUst,amHarita,bolum') hatalar.push(`${gen}: yer yanlış ${a.sira}`);
    if (a.eskiSatir) hatalar.push(`${gen}: Analiz'deki eski "Türkiye haritası" satırı hâlâ görünüyor`);
    if (a.tasma) hatalar.push(`${gen}: taşma ${a.tasma}`);
    if (a.kucuk) hatalar.push(`${gen}: 44 px altı düğme ${a.kucuk}`);
    await page.locator('#amHarita').screenshot({ path: path.join(klasor, `${gen}_belediye.png`) });
    // Vekil haritası + başka ile dokunma
    await page.click('#amHarita [data-shr-mod="vekil"]');
    await page.evaluate(() => document.querySelector('#amHarita path[data-shr-il="6"]').dispatchEvent(new MouseEvent('click', { bubbles: true })));
    const b = await page.evaluate(() => ({ sec: document.querySelector('#amHarita path.sec')?.getAttribute('data-shr-il'), on: document.querySelector('#amHarita .shr-seg .on')?.textContent, metin: document.getElementById('amHarita').innerText }));
    if (b.sec !== '6' || b.on !== 'Vekil') hatalar.push(`${gen}: vekil/il seçimi çalışmadı ${JSON.stringify(b.sec)} ${b.on}`);
    if (!/sandalye/i.test(b.metin)) hatalar.push(`${gen}: il kartında vekil bilgisi yok`);
    await page.locator('#amHarita').screenshot({ path: path.join(klasor, `${gen}_vekil.png`) });
    await page.click('#amHarita [data-shr-detay]');
    const c = await page.evaluate(() => window.__ilDetay.slice());
    if (c[0] !== 6) hatalar.push(`${gen}: il ayrıntısı açılmadı ${c}`);
    await page.click('#amHarita [data-shr-mod="gelisim"]');
    await page.click('#amHarita [data-shr-liste]');
    const d = await page.evaluate(() => ({ sekme: window.__sekme.slice(), cagri: window.__harita }));
    if (!d.sekme.includes('harita')) hatalar.push(`${gen}: 81 il listesi açılmadı`);
    if (sayfaHata.length) hatalar.push(`${gen}: sayfa hatası ${sayfaHata.join(' | ')}`);
    console.log(gen, 'il', a.yol, 'sıra', a.sira.join('>'), 'harita çağrısı', d.cagri);
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.log('HATALAR:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('TAMAM');
})();
