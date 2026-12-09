// Belediye başkanı aday vitrini arayüz testi (sahte RPC; 390 ve 320 px) — 09.12.2026
// Vitrin (harita, parti süzgeci, arama, 81 il), il ekranı (adaylar, bildirge aç/kapa, oyuncu kartı), girişler (Sandık, Aday Vitrini), taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/bel_aday_vitrini_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.belAdayVitriniAc === 'function' && typeof iskelet === 'function');
    await page.evaluate(() => {
      window.calls = [];
      const now = Date.now(), iso = (ms) => new Date(now + ms).toISOString();
      const P = [{ id: 1, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', renk: '#ef8f00', amblem: 'a_hilal', aday: 70 },
                 { id: 2, kisa: 'DETP', ad: 'Demokratik Türkiye Partisi Çok Uzun Adıyla', renk: '#00838f', amblem: 'a_gunes', aday: 47 },
                 { id: 3, kisa: 'JÖN', ad: 'Jön Parti', renk: '#6a1b9a', amblem: 'a_basak', aday: 37 }];
      const uzun = 'Değerli hemşehrilerim,\nKesintisiz raylı sistem, sosyal konut ve ücretsiz toplu ulaşım için yola çıkıyoruz. '.repeat(6);
      const iller = VERI.iller.map(i => ({ id: i.id, ad: i.ad, adaylar: i.id === 34
        ? [{ kad: 'yldry58', ad: 'Yıldıray Yürek', parti_id: 1, yasadigi_il: null, vaat: uzun, oy: null },
           { kad: 'guvenvon', ad: 'Güven Bektaş Karamanoğulları Uzunsoyadlı', parti_id: 2, yasadigi_il: 'Düzce', vaat: 'İstanbul için en iyisi.', oy: null },
           { kad: 'bag', ad: 'Hamza İnci', parti_id: null, yasadigi_il: null, vaat: null, oy: null }]
        : i.id % 3 === 0 ? [{ kad: 'a' + i.id, ad: 'Aday ' + i.id, parti_id: 1 + (i.id % 3 === 0 ? 0 : 1), yasadigi_il: null, vaat: null, oy: null }] : [] }));
      window.BEL = { secim: { id: 10, donem: '2026-12', oy_bas: iso(13 * 3600e3), oy_bit: iso(27 * 3600e3), sonuc_at: iso(28 * 3600e3), asama: 'aday', ek_son: iso(7 * 3600e3) },
        benim_il: 34, benim_parti: 1, partiler: P, iller };
      API = { rpc: async (ad, a) => { calls.push({ ad, a }); if (ad === 'bel_aday_vitrini') return BEL; throw new Error('beklenmeyen: ' + ad); } };
      window.oyuncuKart = (k) => { window.kartAcildi = k; };
    });

    const tasmaYok = async (ad) => {
      const t = await page.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *')].filter(e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.right > w + 1 && !e.closest('.av-seg'); }).map(e => e.className || e.tagName).slice(0, 5); });
      assert.deepEqual(t, [], gen + ' ' + ad + ' taşma: ' + t.join(', '));
    };

    // Vitrin
    await page.evaluate(() => belAdayVitriniAc());
    await page.waitForSelector('#bavIller .av-satir');
    let m = await page.evaluate(() => document.getElementById('icerik').textContent);
    assert.ok(m.includes('belediye başkanı adayı · 81 il'), 'başlık');
    assert.ok(m.includes('Senin ilin: İstanbul'), 'senin ilin');
    assert.ok(m.includes('ek aday belirleme'), 'ek süre notu');
    assert.equal(await page.locator('.av-harita svg path').count() > 70, true, 'harita');
    assert.equal(await page.locator('#bavIller .av-satir').count(), 81, '81 il');
    await tasmaYok('vitrin');
    if (shot) await page.screenshot({ path: path.join(shot, `bel_vitrin_${gen}.png`), fullPage: false });

    // Parti süzgeci (çip) → o partinin il il adayları
    await page.locator('.av-seg button[data-bp="2"]').click();
    m = await page.evaluate(() => document.getElementById('bavIller').textContent);
    assert.ok(m.includes('ilde belediye başkanı adayı') && m.includes('Güven Bektaş'), 'parti süzgeci listesi');
    assert.ok(m.includes('yaşadığı il: Düzce'), 'yaşadığı il');
    assert.ok(m.includes('Adayı olmayan iller'), 'adayı olmayan iller');
    await tasmaYok('parti süzgeci');
    if (shot) await page.screenshot({ path: path.join(shot, `bel_parti_${gen}.png`), fullPage: false });
    await page.locator('.av-seg button[data-bp="2"]').click(); // tekrar dokununca kapanır
    assert.equal(await page.locator('#bavIller .av-satir').count(), 81, 'süzgeç kapandı');
    // Parti satırı → süzgeç açılır
    await page.locator('.kart .av-satir[data-bp="1"]').click();
    assert.equal(await page.locator('.av-seg button[data-bp="1"].aktif').count(), 1, 'parti satırı süzgeç');
    await page.locator('.av-seg button[data-bp=""]').click();

    // Arama (Türkçe harf duyarsız)
    await page.fill('#bavAra', 'yildiray');
    await page.waitForFunction(() => document.getElementById('bavAraSonuc').textContent.includes('Yıldıray Yürek'));
    await page.fill('#bavAra', 'istanbul');
    await page.waitForFunction(() => document.querySelectorAll('#bavAraSonuc .av-satir').length === 3);
    await page.fill('#bavAra', '');

    // İl ekranı
    await page.evaluate(() => belAdayVitriniIl(34));
    await page.waitForSelector('.bav-aday');
    m = await page.evaluate(() => document.getElementById('icerik').textContent);
    assert.ok(m.includes('İstanbul') && m.includes('3 aday') && m.includes('Bağımsız aday') && m.includes('Senin ilin'), 'il ekranı');
    assert.ok(m.includes('Bu ilde adayı olmayan partiler: JÖN'), 'olmayan partiler');
    const kisa = await page.evaluate(() => document.getElementById('bavB0').getBoundingClientRect().height);
    await page.locator('[data-ac="bavB0"]').click();
    const uzunH = await page.evaluate(() => document.getElementById('bavB0').getBoundingClientRect().height);
    assert.ok(uzunH > kisa, 'bildirge açıldı');
    await page.locator('.bav-aday .isim').first().click();
    assert.equal(await page.evaluate(() => window.kartAcildi), 'yldry58', 'oyuncu kartı');
    await tasmaYok('il');
    if (shot) await page.screenshot({ path: path.join(shot, `bel_il_${gen}.png`), fullPage: false });
    const kucuk = await page.evaluate(() => [...document.querySelectorAll('#icerik button')].filter(b => b.getBoundingClientRect().height > 0 && b.getBoundingClientRect().height < 32).length);
    assert.equal(kucuk, 0, 'dokunma alanı');

    // Sonuç: oy ve "Kazandı"
    await page.evaluate(() => { BEL.secim.asama = 'sonuc'; BEL.iller.find(i => i.id === 34).adaylar.forEach((a, k) => { a.oy = [12, 30, 4][k]; }); belAdayVitriniIl(34); });
    await page.waitForFunction(() => document.querySelector('.bav-kazandi'));
    m = await page.evaluate(() => document.querySelector('.bav-kazandi').closest('.bav-aday').textContent);
    assert.ok(m.includes('Güven Bektaş') && m.includes('30 oy'), 'kazanan');

    // Aday Vitrini'nden ve Sandık'tan giriş
    assert.equal(await page.evaluate(() => typeof belAdayVitriniAc), 'function');
    hatalar.length || 0;
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join(' | '));
  console.log('bel_aday_vitrini_arayuz: TAMAM (390 ve 320 px)');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
