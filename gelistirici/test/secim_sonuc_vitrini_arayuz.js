// 10.12.2026 · Seçim sonuçları vitrini arayüz testi (sahte RPC; veriler canlı sunucunun gerçek yanıt biçiminde; 390 ve 320 px).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/secim_sonuc_vitrini_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/ssv_ekran'; fs.mkdirSync(klasor, { recursive: true });
const kaynak = fs.readFileSync(path.join(__dirname, '../www/secim_sonuc_vitrini.js'), 'utf8');
assert.ok(!/https?:\/\/|github\.io|feniksklein\./i.test(kaynak), 'secim_sonuc_vitrini.js içinde web adresi var');

const P = (k, ad, tam, renk, oy, yuzde, ek) => Object.assign({ k, ad, tam, renk, oy, yuzde }, ek || {});
const A = (k, ad, kisa, renk, oy, yuzde, ek) => Object.assign({ k, ad, kad: ad, kisa, renk, oy, yuzde }, ek || {});
const saatSonra = (s) => new Date(Date.now() + s * 36e5).toISOString();
function senaryo(ad) {
  const sonuc = saatSonra(ad === 'canli' ? 0.3 : -0.7), bit = saatSonra(ad === 'canli' ? -0.2 : -1.2);
  const ortak = { oy_bit: bit, sonuc_at: sonuc, ara: false, il: null, il_id: null, parti: null };
  if (ad === 'canli') return { yenile_sn: 15, yarislar: [
    Object.assign({}, ortak, { secim_id: 7, tur: 'cb', durum: 'sayim', acilan_sandik: 156, toplam_sandik: 173, sayilan_oy: 506, toplam_oy: 567, satirlar: [
      A('a1', 'Mehmet Emin Çelik', 'CYP', '#c62828', 232, 45.85), A('a2', 'Adil KARAHANLI', 'MKP', '#2e7d32', 133, 26.28), A('a3', 'Şafak Kılıç', null, '#8E97B5', 69, 13.64),
      A('a4', 'Eyetkin', 'TEP', '#b8336a', 53, 10.47), A('a5', 'Cihan aydın', null, '#8E97B5', 19, 3.75)] }),
    Object.assign({}, ortak, { secim_id: 6, tur: 'mv', durum: 'sayim', baraj: 7, acilan_sandik: 159, toplam_sandik: 176, sayilan_oy: 515, toplam_oy: 578, satirlar: [
      P('p1', 'CYP', 'Cumhuriyet Yolu Partisi', '#c62828', 186, 36.12), P('p2', 'MBP', 'Milliyetçi Birlik Partisi', '#ef8f00', 102, 19.81), P('p4', 'MKP', 'Millî Kalkınma Partisi', '#2e7d32', 74, 14.37),
      P('p3', 'YDP', 'Yeni Demokrasi Partisi', '#1565c0', 55, 10.68), P('p5', 'TEP', 'Toplumsal Eşitlik Partisi', '#b8336a', 45, 8.74), P('p25', 'DETP', 'Demokratik Türkiye Partisi', '#00838f', 33, 6.41),
      P('bag', 'Bağımsızlar', null, '#8E97B5', 19, 3.69, { bagimsiz: true })] }),
    Object.assign({}, ortak, { secim_id: 10, tur: 'bel', durum: 'sayim', acilan_sandik: 127, toplam_sandik: 166, sayilan_oy: 499, toplam_oy: 674, acilan_il: 80, il_aday: 81, esit_il: 11, satirlar: [
      P('p2', 'MBP', 'Milliyetçi Birlik Partisi', '#ef8f00', 156, 31.26, { il: 22, aday: 74 }), P('p1', 'CYP', 'Cumhuriyet Yolu Partisi', '#c62828', 92, 18.44, { il: 16, aday: 30 }),
      P('p26', 'JÖN', 'Jön Parti', '#5e35b1', 74, 14.83, { il: 11, aday: 37 }), P('p25', 'DETP', 'Demokratik Türkiye Partisi', '#00838f', 56, 11.22, { il: 7, aday: 51 }),
      P('p4', 'MKP', 'Millî Kalkınma Partisi', '#2e7d32', 33, 6.61, { il: 5, aday: 10 }), P('p5', 'TEP', 'Toplumsal Eşitlik Partisi', '#b8336a', 28, 5.61, { il: 4, aday: 13 }),
      P('bag', 'Bağımsızlar', null, '#8E97B5', 27, 5.41, { il: 2, aday: 16, bagimsiz: true }), P('p27', 'DEP', 'Demokratik Parti', '#f4511e', 5, 1, { il: 0, aday: 2 })] }),
    Object.assign({}, ortak, { secim_id: 226887, tur: 'kurultay', ara: true, durum: 'kapandi', parti: { id: 1, kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi', renk: '#c62828' }, satirlar: [] }),
    ...['Antalya', 'Bitlis', 'Kahramanmaraş'].map((il, i) => Object.assign({}, ortak, { secim_id: 261952 + i, tur: 'bel', ara: true, il, il_id: 7 + i, durum: i === 2 ? 'kapandi' : 'sayim', acilan_sandik: 1 + i, toplam_sandik: 3, sayilan_oy: 9, toplam_oy: 14,
      satirlar: [A('a9' + i, 'Uzun Adlı Belediye Başkanı Adayı ' + i, 'MBP', '#ef8f00', 5, 55.56), A('a8' + i, 'Rakip Aday', 'CYP', '#c62828', 4, 44.44)] }))
  ] };
  return { yenile_sn: 60, yarislar: [
    Object.assign({}, ortak, { secim_id: 10, tur: 'bel', durum: 'kesin', toplam: 660, katilim: 667, kazanan_il: 69, il_aday: 81, esit_il: 11, satirlar: [
      P('p2', 'MBP', 'Milliyetçi Birlik Partisi', '#ef8f00', 195, 29.55, { il: 21, aday: 74 }), P('p1', 'CYP', 'Cumhuriyet Yolu Partisi', '#c62828', 140, 21.21, { il: 16, aday: 30 }),
      P('p26', 'JÖN', 'Jön Parti', '#5e35b1', 92, 13.94, { il: 10, aday: 37 }), P('p25', 'DETP', 'Demokratik Türkiye Partisi', '#00838f', 74, 11.21, { il: 8, aday: 51 }),
      P('p4', 'MKP', 'Millî Kalkınma Partisi', '#2e7d32', 46, 6.97, { il: 6, aday: 10 }), P('p5', 'TEP', 'Toplumsal Eşitlik Partisi', '#b8336a', 34, 5.15, { il: 4, aday: 13 }),
      P('bag', 'Bağımsızlar', null, '#8E97B5', 41, 6.21, { il: 2, aday: 16, bagimsiz: true }), P('p3', 'YDP', 'Yeni Demokrasi Partisi', '#1565c0', 29, 4.39, { il: 2, aday: 31 })] }),
    Object.assign({}, ortak, { secim_id: 226887, tur: 'kurultay', ara: true, durum: 'kesin', katilim: 140, parti: { id: 1, kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi', renk: '#c62828' }, satirlar: [
      A('a2410', 'Uras yurdungüzeli', 'CYP', '#c62828', 61, 43.57, { kazandi: true }), A('a2409', 'Yakuphan paşa demir', 'CYP', '#c62828', 60, 42.86), A('a2678', 'Kayra Tez', 'CYP', '#c62828', 12, 8.57)] }),
    Object.assign({}, ortak, { secim_id: 7, tur: 'cb', durum: 'kesin', ikinci_tur: true, satirlar: [A('a1', 'Mehmet Emin Çelik', 'CYP', '#c62828', 258, 45.5), A('a2', 'Adil KARAHANLI', 'MKP', '#2e7d32', 145, 25.57), A('a3', 'Şafak Kılıç', null, '#8E97B5', 81, 14.29)] }),
    Object.assign({}, ortak, { secim_id: 6, tur: 'mv', durum: 'kesin', dolu: 554, bos: 46, baraj: 7, satirlar: [
      P('p1', 'CYP', 'Cumhuriyet Yolu Partisi', '#c62828', 214, 37.02, { sandalye: 238, gecti: true }), P('p2', 'MBP', 'Milliyetçi Birlik Partisi', '#ef8f00', 111, 19.2, { sandalye: 132, gecti: true }),
      P('p25', 'DETP', 'Demokratik Türkiye Partisi', '#00838f', 36, 6.23, { sandalye: 0, gecti: false }), P('bag', 'Bağımsızlar', null, '#8E97B5', 21, 3.63, { sandalye: 15, bagimsiz: true })] }),
    Object.assign({}, ortak, { secim_id: 9, tur: 'bel_on', durum: 'kesin', ozet: { aday: 215, katilim: 102, kazanan: 172 }, satirlar: [] })
  ] };
}

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) for (const ad of ['canli', 'kesin']) {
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
    await page.waitForFunction(() => window.SO_ALT_MENU && window.secimSonucVitrini && typeof iskelet === 'function' && typeof EKRAN === 'object' && EKRAN.k_secim, null, { timeout: 30000 });
    await page.evaluate((v) => {
      const s = (g) => new Date(Date.now() + g * 864e5).toISOString();
      window.__ssvCagri = 0; window.__acilan = [];
      API = { rpc: async (ad) => { if (ad === 'secim_sonuc_vitrini') { window.__ssvCagri++; return Object.assign({ simdi: s(0) }, v); } if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: {} }; if (/liste|lar$|ler$/.test(ad)) return []; return {}; } };
      D.durum = { profil: { id: 'x', il_id: 6, kad: 'ben', parti: { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' }, makamlar: [], cuzdan: { para: 1000, dolu: true }, olusturma: s(-10), yetkiler: { liste: [] } }, takvim: [], simdi: s(0) };
      D.okunmamis = { bildirim: 0, ozel: 0, sohbet: 0 }; D.yigin = [];
      window.secimEkrani = async (id) => { window.__acilan.push(id); };
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, senaryo(ad));
    await page.evaluate(() => sekmeAc('k_secim'));
    await page.waitForSelector('#amSonuc .ssv-kart', { timeout: 8000 });
    await page.waitForTimeout(300);
    const b = await page.evaluate(() => {
      const kap = document.getElementById('amSonuc'), hero = document.querySelector('.am-hero');
      const tasma = [...document.querySelectorAll('#icerik *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1; }).slice(0, 4).map(el => el.className);
      const kucuk = [...kap.querySelectorAll('.ssv-git,.ssv-tc button,.ssv-diger summary')].filter(el => el.getBoundingClientRect().height < 44 && el.getBoundingClientRect().height > 0).map(el => el.className);
      return { hemenAlti: hero && hero.nextElementSibling === kap, kart: kap.querySelectorAll('.ssv-kart').length, canli: kap.querySelectorAll('.ssv-rozet.canli').length,
        metin: kap.innerText, tasma, kucuk, ilSay: kap.querySelectorAll('.ssv-tc button').length, harita: kap.querySelectorAll('.ssv-th path[data-ssv-tsec]').length };
    });
    if (!b.hemenAlti) hatalar.push(`${gen} ${ad}: vitrin arama kutusunun hemen altında değil`);
    if (b.tasma.length) hatalar.push(`${gen} ${ad}: taşma ${b.tasma}`);
    if (b.kucuk.length) hatalar.push(`${gen} ${ad}: 44 px altı dokunma alanı ${b.kucuk}`);
    if (ad === 'canli') {
      // cb, mv, bel, kurultay + 3 ilin tekrar seçimi tek kartta = 5 kart
      if (b.kart !== 5) hatalar.push(`${gen} canlı kart sayısı ${b.kart}`);
      // 12.12.2026: tekrar seçimi kartı haritalı; il düğmeleri + haritada dokunulabilir iller
      if (b.ilSay !== 3) hatalar.push(`${gen} tekrar seçimi il düğmesi ${b.ilSay}`);
      if (b.harita !== 3) hatalar.push(`${gen} tekrar seçimi haritada il ${b.harita}`);
      for (const m of ['CANLI SAYIM', 'Açılan sandık', '%45,9', '22 ilde önde', '%31,3', '80/81 ilde sandık açıldı', 'SANDIK KAPANDI', 'Tekrar Seçimleri', 'Kahramanmaraş']) if (!b.metin.includes(m)) hatalar.push(`${gen} canlı: "${m}" yok`);
    } else {
      if (b.kart !== 5) hatalar.push(`${gen} kesin kart sayısı ${b.kart}`);
      for (const m of ['RESMÎ SONUÇ', '21 belediye', '%29,6', '69 ilde başkan seçildi', '11 ilde eşitlik', 'GENEL BAŞKAN', '2. TUR', '238 sandalye', 'baraj altı', '554 sandalye doldu', '215', 'aday']) if (!b.metin.includes(m)) hatalar.push(`${gen} kesin: "${m}" yok`);
      // Belediyede 8 parti: 5'i görünür, 3'ü "Tümünü göster" altında
      const ac = await page.evaluate(() => { const d = document.querySelector('#amSonuc details.ssv-diger'); if (!d) return null; d.querySelector('summary').click(); return d.open; });
      if (ac !== true) hatalar.push(`${gen} kesin: tümünü göster açılmadı`);
    }
    // 11.12.2026: Seçim sekmesinin en üstündeki dev giriş + alt menüdeki rozet
    const dv = await page.evaluate(() => {
      const kok = document.querySelector('[data-am-merkez="secim"]'), ust = document.getElementById('amSonucUst');
      const dug = [...ust.querySelectorAll('.ssv-dev-b')], rz = document.querySelector('nav [data-am-sekme="secim"] .am-srz');
      const r0 = ust.getBoundingClientRect();
      return { ilk: kok && kok.firstElementChild === ust, ustte: r0.top < 260, metin: ust.innerText, dugme: dug.length, kucuk: dug.filter(d => d.getBoundingClientRect().height < 56).length,
        sinif: (ust.querySelector('.ssv-dev-k') || {}).className || '', rozet: rz ? rz.textContent : null, ilkId: dug[0] ? dug[0].getAttribute('data-ssv-git') : null,
        kaydir: ust.querySelectorAll('[data-ssv-kaydir]').length };
    });
    if (!dv.ilk || !dv.ustte) hatalar.push(`${gen} ${ad}: dev giriş sayfanın en üstünde değil`);
    if (dv.kucuk) hatalar.push(`${gen} ${ad}: dev düğme 56 px altı`);
    if (ad === 'canli') {
      for (const m of ['CANLI', 'Seçim sonuçları şu an açıklanıyor', 'CANLI İZLE', 'Cumhurbaşkanlığı Seçimi', 'Belediye Başkanlığı Seçimi', 'Tekrar Seçimleri (3 il)', '1 seçim daha aşağıda']) if (!dv.metin.includes(m)) hatalar.push(`${gen} canlı dev: "${m}" yok`);
      if (dv.dugme !== 4 || dv.ilkId !== '7' || dv.kaydir !== 1) hatalar.push(`${gen} canlı dev düğmeleri ${dv.dugme} ${dv.ilkId} ${dv.kaydir}`);
      if (dv.rozet !== 'CANLI') hatalar.push(`${gen} canlı: Seçim sekmesinde CANLI rozeti yok (${dv.rozet})`);
    } else {
      for (const m of ['SONUÇLAR AÇIKLANDI', 'Seçim sonuçları açıklandı', 'SONUÇLARI GÖR']) if (!dv.metin.includes(m)) hatalar.push(`${gen} kesin dev: "${m}" yok`);
      if (!/kesin/.test(dv.sinif)) hatalar.push(`${gen} kesin dev sınıfı ${dv.sinif}`);
      if (dv.rozet) hatalar.push(`${gen} kesin: Seçim sekmesi açıkken rozet kalmamalı (${dv.rozet})`);
    }
    await page.evaluate(() => document.querySelector('#amSonucUst .ssv-dev-b[data-ssv-git]').click());
    await page.waitForTimeout(120);
    if (!(await page.evaluate(() => window.__acilan.length))) hatalar.push(`${gen} ${ad}: dev düğmeye dokununca seçim ekranı açılmadı`);
    await page.evaluate(() => { window.__acilan = []; return sekmeAc('k_secim'); });
    await page.waitForSelector('#amSonuc .ssv-kart');
    await page.waitForTimeout(900);
    await page.screenshot({ path: `${klasor}/${gen}_${ad}_ust.png` });
    // karta dokun → seçimin kendi ekranı
    await page.evaluate(() => document.querySelector('#amSonuc [data-ssv-git]').click());
    await page.waitForTimeout(150);
    const acilan = await page.evaluate(() => window.__acilan.slice());
    if (!acilan.length) hatalar.push(`${gen} ${ad}: dokununca seçim ekranı açılmadı`);
    if (sayfaHata.length) hatalar.push(`${gen} ${ad}: sayfa hatası ${sayfaHata}`);
    // yeniden ekrana gel: ikinci kez sunucuya gitmeden önbellekten çizer
    await page.evaluate(() => sekmeAc('k_secim'));
    await page.waitForSelector('#amSonuc .ssv-kart');
    const cagri = await page.evaluate(() => window.__ssvCagri);
    if (cagri !== 1) hatalar.push(`${gen} ${ad}: istemci önbelleği çalışmadı (${cagri} çağrı)`);
    await page.setViewportSize({ width: gen, height: 2600 });
    await page.screenshot({ path: `${klasor}/${gen}_${ad}.png` });
    console.log(gen, ad, b.kart, 'kart', acilan);
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.log('HATALAR:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('TAMAM');
})();
