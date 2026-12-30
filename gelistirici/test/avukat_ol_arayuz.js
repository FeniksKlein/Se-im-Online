// "Avukat ol" yolu (Destek #4303, 30.12.2026): akademiye KAYITSIZ oyuncu, 183 avukat, sahte RPC; canlıya bağlanmaz.
// Kayıt düğmesi ilk ekranda mı, Baro / UYAP / menü araması / Meydan araması / yardım cevabı oraya götürüyor mu, kayıt gidiyor mu.
// HTML_PATH=gelistirici/dist/index.html NODE_PATH=… node gelistirici/test/avukat_ol_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const veri = require('./veri/gorunum_ornek.js'), klasor = process.argv[2]; if (klasor) fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}); const hata = [];
  for (const [W, H] of [[390, 844], [320, 600], [430, 932]]) {
    const page = await browser.newPage({ viewport: { width: W, height: H }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hata.push(W + ': ' + e.message));
    await page.route('**/*', r => r.request().url().split('?')[0] === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
    const kur = async () => {
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250); await page.evaluate(() => localStorage.clear());
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250);
      await page.evaluate(async v => {
        window.__c = []; window.KAYITLI = null; const iso = ms => new Date(Date.now() + ms).toISOString();
        const o = { durum: () => ({ simdi: iso(0), profil: v.profil, takvim: [] }), rozetler: () => ({ bildirim: 0, ozel: 0, sohbet: 0 }), kimlikler: () => ({}), partiler: () => [], ilk_adimlar: () => ({ yeni: false, bitti: true, adimlar: [] }),
          adliye_durum: () => ({ ben: 'Ben', parti_id: null, partiler: [], davalar: [], aflar: [], atamalar: [] }), adliye_siyasi_bilgi: () => ({ oneri_donemi: 1, oneriler: [], secimler: [], itirazlar: [] }),
          avukat_primlerim: () => [], hukuk_islerim: () => ({ benim: [], ustlendigim: [], acik: [] }), bakan_fezleke_listesi: () => ({ dosyalar: [] }), ym_fezleke_panel: () => ({ dosyalar: [] }),
          baro_durum: () => ({ ad: 'Türkiye Barosu', uye_sayi: 183, baskan: 'x', sonraki_secim: iso(9e8), giris_ucret: 10000, aidat: 2000, icerde: false, kayit_olabilir: false }), uyap_portal: () => ({ avukat: { ruhsatli: false } }),
          avukat_akademiye_katil: () => { KAYITLI = { baslangic: iso(0), egitim_bitti: iso(-1000), sinav_gecildi: null }; return { tamam: true }; },
          avukat_durum: () => ({ hesap_uygun: true, harc: 100000, kontenjan: 250, aktif_avukat: 183, bekleyen: 0, kontenjan_bilgi: { aktif_oyuncu: 2500, oran: 10, min: 2 }, bekleme_listesi: [], akademi: KAYITLI, ruhsat: null, baro: { uyeyim: false }, sinav_sorular: [], uygulamalar: [],
            avukatlar: Array.from({ length: 183 }, (_, i) => ({ id: 'a' + i, kad: 'avukat' + i, burosu: 'Büro', sicil: 1000 + i, ruhsat_at: iso(-9e8), tamamlanan: 2, kazanilan: 1, oran: 50 })), burolar: Array.from({ length: 31 }, (_, i) => ({ id: i, ad: 'Büro ' + i, kurucu: 'k' + i, sehir: 'Ankara', uye_sayi: 3 })), kurum_ucretleri: [] }) };
        API = { rpc: async ad => { __c.push(ad); if (o[ad]) return JSON.parse(JSON.stringify(o[ad]())); return v.rpc[ad] ? JSON.parse(JSON.stringify(v.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
        window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {}
        if (window.SO_ACILIS) SO_ACILIS.kapat(); await basla();
      }, veri); await page.waitForTimeout(900); await page.evaluate(() => { const t = document.querySelector('[data-md-e=tamam]'); if (t) t.click(); });
    };
    const KAYIT = page.locator('#icerik button', { hasText: 'Hukuk Akademisine kaydol' });
    const gorunur = async ad => { // düğme kaydırmadan, ilk ekranda ve dokunulur
      await KAYIT.waitFor({ timeout: 6000 }).catch(() => { throw new Error(W + ' ' + ad + ': kayıt düğmesi yok'); }); await page.waitForTimeout(500);
      const r = await KAYIT.evaluate(b => { const q = b.getBoundingClientRect(), e = document.elementFromPoint(q.left + q.width / 2, q.top + q.height / 2); return { y: Math.round(q.top), h: q.height, ust: b === e || b.contains(e), tasma: document.documentElement.scrollWidth - innerWidth, sekme: D.sekme }; });
      if (klasor) await page.screenshot({ path: path.join(klasor, ad + '_' + W + '.png') });
      assert.ok(r.ust && r.y > 0 && r.y + r.h < H && r.tasma <= 1 && r.sekme === 'adliye', W + ' ' + ad + ' ' + JSON.stringify(r)); return r.y;
    };
    const dokun = async re => page.locator('#icerik button', { hasText: re }).first().click();
    const y = {};
    await kur(); await page.evaluate(() => sekmeAc('adliye')); await page.waitForTimeout(700); await page.locator('.so-tabs button', { hasText: /^Avukatlar$/ }).click(); y.sekme = await gorunur('sekme');
    assert.equal(await page.evaluate(() => [...document.querySelectorAll('#icerik details')].some(d => /Kalan 163 avukatı göster/.test(d.textContent) && !d.open)), true);
    await page.evaluate(() => soMenuSec('adliye', 'baro')); await page.waitForTimeout(700); await dokun(/Avukat ol: ruhsat ve eğitim/); y.baro = await gorunur('baro');
    await page.evaluate(() => soMenuSec('adliye', 'baro')); await page.waitForTimeout(700); await dokun(/^Avukat olma adımlarına git$/); await gorunur('baro_kart');
    await kur(); await page.evaluate(() => { sekmeAc('k_devlet'); baroAc(); }); await page.waitForTimeout(600); await dokun(/^Avukat olma adımlarına git$/); y.kapi = await gorunur('baro_kapi');
    await kur(); await page.evaluate(() => { sekmeAc('k_devlet'); uyapAc(); }); await page.waitForTimeout(600); await dokun(/^Avukat olma adımlarına git$/); y.uyap = await gorunur('uyap');
    for (const q of ['avukat ol', 'nasıl avukat olunur', 'ruhsat ve eğitim']) {
      await kur(); await page.evaluate(() => soPaMenu()); await page.waitForTimeout(400); await page.evaluate(x => soPaAra(x), q); await page.locator('.pa-ara-satir:not(.ym-r)', { hasText: 'Avukat ol' }).first().click(); y[q] = await gorunur('arama');
    }
    await kur(); await page.click('.md-araB'); await page.fill('#mdAra', 'avukat nasıl olunur'); await page.waitForTimeout(150); await page.locator('#mdSon .md-sat', { hasText: 'Nasıl avukat olurum?' }).click(); await page.waitForTimeout(500);
    if (klasor) await page.screenshot({ path: path.join(klasor, 'yardim_' + W + '.png') });
    await page.locator('button:visible', { hasText: 'Avukat olma adımlarını aç' }).first().click(); y.yardim = await gorunur('yardim');
    // kayıt gerçekten gider, ekran sınava geçer
    await KAYIT.click(); await page.waitForFunction(() => __c.includes('avukat_akademiye_katil')); await page.locator('#icerik button', { hasText: '20 soruluk hukuk sınavını aç' }).waitFor({ timeout: 6000 });
    if (klasor) await page.screenshot({ path: path.join(klasor, 'kayit_sonrasi_' + W + '.png') });
    console.log(W, JSON.stringify(y)); await page.close();
  }
  await browser.close(); assert.deepEqual(hata, []); console.log('avukat_ol_arayuz: TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
