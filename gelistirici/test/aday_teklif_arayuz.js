// Adaylık teklifleri ekranı (sahte RPC; 390 ve 320 px) — 25.12.2026
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/aday_teklif_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true }), hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 1500 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, u.pathname === '/' ? '/index.html' : decodeURIComponent(u.pathname));
      return fs.existsSync(f) ? r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'text/javascript' }) : r.fulfill({ status: 404, body: '' }); });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.adayTeklifAc === 'function' && typeof iskelet === 'function');
    await page.evaluate(() => {
      const iso = h => new Date(Date.now() + h * 36e5).toISOString(), P = { id: 1, kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi', renk: '#c62828' };
      window.calls = [];
      window.ST = { liste: [{ id: 5, tur: 'mv', il_ad: 'Kahramanmaraş', ad: 'Ret Eden', durum: 'ret', zaman: iso(-2) }, { id: 6, tur: 'mv', il_ad: 'Ankara', ad: 'Bekleyen Kabul', durum: 'kabul_bekliyor', zaman: iso(-1) }], gelen: [], masa: true };
      const sec = (id, tur, ara, asama, iller) => ({ id, tur, ara, asama, oy_bas: iso(90), son: iso(88), yontem: 'onsecim', on_bas: iso(5), on_sonuc: iso(20), iller });
      const durum = () => ({ parti: P, gelen: ST.gelen, masa: ST.masa ? { liste: ST.liste, secimler: [sec(101, 'bel', true, 'bas', [{ il_id: 33, ad: 'Mersin', bos: 1 }]), sec(102, 'bel', true, 'tamamlama', [{ il_id: 3, ad: 'Afyonkarahisar', bos: 1 }]),
        sec(13, 'mv', false, 'oylama', [{ il_id: 6, ad: 'Ankara', bos: 12 }, { il_id: 46, ad: 'Kahramanmaraş', bos: 3 }])] } : null });
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'aday_teklif_durum') return durum();
        if (ad === 'aday_teklif_uyeler') return [{ kad: 'u1', ad: 'Abdurrahman Gazi Çok Uzun <b>Soyadlıoğulları', il_ad: 'Kahramanmaraş', engel: null }, { kad: 'u2', ad: 'Veli Kaya', il_ad: 'Kars', engel: 'Görevdeki belediye başkanı; milletvekili adayı olmak için önce görevinden ayrılmalı.' }].filter(x => !a.p_ara || x.ad.includes(a.p_ara));
        if (ad === 'aday_teklif_et') { ST.liste.unshift({ id: 9, tur: 'mv', il_ad: 'Ankara', ad: 'Abdurrahman Gazi', durum: 'bekliyor', zaman: iso(0) }); return durum(); }
        if (ad === 'aday_teklif_geri') { ST.liste = ST.liste.filter(x => x.id !== a.p_id); return durum(); }
        if (ad === 'aday_teklif_yanit') { ST.gelen = []; return durum(); }
        if (ad === 'parti_aday_panel') return { parti: P, gb_mi: false, belirlendi: true, mv: 'onsecim', bel: 'onsecim', teklif_acik: true };
        if (ad === 'resmi_kabul_davetlerim') return { gelen: [{ id: 960000000007, kod: 'aday_teklif', unvan: 'Ankara milletvekili adaylığı teklifi · CYP Genel Başkanı', gonderen: 'Yakup', metin: 'Kabul edersen aday olursun.', zaman: iso(0) }], giden: [] };
        if (ad === 'resmi_kabul_yanit') return { durum: 'kabul' };
        return /liste|lar$|ler$|haklari|kutusu|tekliflerim/.test(ad) ? [] : {}; } };
      D.durum = { profil: { id: 'x', il_id: 6, kad: 'Ben', parti: P, makamlar: [], cuzdan: { para: 1000 } }, okunmamis: { bildirim: 0, ozel: 0 } }; D.sekme = 'parti'; D.yigin = [];
      window.PG = P; window.ISO = iso;
    });
    const tasma = () => page.evaluate(() => [...document.querySelectorAll('.at *')].filter(e => { const q = e.getBoundingClientRect(); return q.width > 0 && q.right > innerWidth + 1; }).length);
    const cek = ad => shot ? (fs.mkdirSync(shot, { recursive: true }), page.screenshot({ path: path.join(shot, `at-${gen}-${ad}.png`) })) : null;
    // Partiler kartındaki düğme
    await page.evaluate(() => iskelet('Partiler', '<div class="kart">x</div>'));
    await page.click('#abPartiKart >> text=Adaylık teklifleri');
    await page.waitForSelector('#at-sec');
    assert.equal(await page.$$eval('#at-sec option', l => l.length), 2, 'belediye ara seçimleri tek başlıkta');
    assert.deepEqual(await page.$$eval('#at-il option', l => l.map(x => x.textContent)), ['İl seç', 'Afyonkarahisar', 'Mersin']);
    await page.selectOption('#at-il', '3'); await page.waitForSelector('#at-liste .at-satir');
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'aday_teklif_uyeler').pop().a.p_secim), 102, 'ilin kendi seçimi');
    await page.selectOption('#at-sec', '13'); await page.selectOption('#at-il', '6'); await page.waitForSelector('#at-liste button');
    assert.match(await page.textContent('.at'), /Ön seçim sürüyor: kabul eden üye, sonuç çıkınca/);
    assert.equal(await page.$$eval('#at-liste button', l => l.length), 1); assert.equal(await page.$$eval('#at-liste b b', l => l.length), 0, 'HTML kaçışı');
    assert.equal(await tasma(), 0); await cek('masa');
    await page.click('#at-liste button'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForSelector('text=Geri al');
    assert.deepEqual(await page.evaluate(() => calls.find(c => c.ad === 'aday_teklif_et').a), { p_secim: 13, p_il: 6, p_kad: 'u1' });
    await page.click('text=Geri al'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForFunction(() => !/Abdurrahman Gazi ·|yanıt bekleniyor/.test(document.getElementById('icerik').textContent));
    // Üye: kabul / ret / vazgeç
    for (const [durum, dugme, kabul] of [['bekliyor', 'Kabul et, aday ol', true], ['bekliyor', 'Reddet', false], ['kabul', 'Vazgeç', false]]) {
      await page.evaluate(d => { ST.masa = false; ST.gelen = [{ id: 7, tur: 'bel', il_id: 6, il_ad: 'Ankara', parti: PG, gonderen: 'Yakup Paşa', unvan: 'Genel Başkanı', durum: d, son_tarih: ISO(9) }]; return adayTeklifEkrani(); }, durum);
      assert.equal(await tasma(), 0); if (kabul) await cek('gelen');
      await page.click('.at >> text=' + dugme); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      await page.waitForFunction(() => /Sana gelen bir adaylık teklifi yok/.test(document.getElementById('icerik').textContent));
      assert.deepEqual(await page.evaluate(() => calls.filter(c => c.ad === 'aday_teklif_yanit').pop().a), { p_id: 7, p_kabul: kabul });
    }
    // Bildirimler kartı
    await page.evaluate(() => bildirimEkrani()); await page.waitForSelector('text=Davet ve tekliflerin (1)');
    await page.click('text="Kabul et"'); await page.waitForSelector('#modal #evet');
    assert.match(await page.textContent('#modal'), /Teklifi kabul edip aday olacaksın/); await page.click('#modal #evet');
    await page.waitForFunction(() => calls.some(c => c.ad === 'resmi_kabul_yanit' && c.a.p_id === 960000000007 && c.a.p_kabul));
    await page.close();
  }
  await browser.close(); assert.deepEqual(hatalar, []); console.log('aday_teklif_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
