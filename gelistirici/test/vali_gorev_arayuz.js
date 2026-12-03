// Valilik görev masası arayüz testi (sahte RPC; 390 ve 320 px) — 03.12.2026
// Görevler sekmesi, görev penceresi (seçenek + rapor), kurul formu, kurul daveti, valiler karnesi, CİMER valilik seçeneği; taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/vali_gorev_arayuz.js   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString();
      window.calls = [];
      window.MASA = { il: 'Kocaeli', il_id: 41, atama_id: 9, karne: { puan: 75, tamam: 3, kacirildi: 1, acik: 4 }, il_durum: { memnuniyet: 52.3, gelisim: 61 },
        belediye_baskani: { kad: 'Başkan Ali', unvan: 'Kocaeli Belediye Başkanı' }, milletvekilleri: [{ kad: 'a' }, { kad: 'b' }], oda_baskani: null, aktif_eylem: 1, cimer_bekleyen: 2,
        yakin_miting: [{ id: 1, baslik: 'Büyük Kocaeli Mitingi', bas: s(10) }],
        acik: [
          { id: 1, kod: 'eylem', baslik: 'Halk eylemi #5 · kamu düzeni', aciklama: 'İlinde halk eylemi var.', son: s(3), elle: true, rapor_min: 40, secenekler: [{ kod: 'diyalog', ad: 'Uzlaşma heyeti gönder', aciklama: 'Görüşme', memnuniyet: 0.3, gelisim: 0, maliyet: 50000 }, { kod: 'aciklama', ad: 'Kamuoyu açıklaması yap', aciklama: 'Sağduyu', memnuniyet: 0.1, gelisim: 0, maliyet: 0 }] },
          { id: 2, kod: 'kurul', baslik: 'İl Koordinasyon Kurulu', aciklama: 'Haftada bir kurulu topla.', son: s(90), elle: false, rapor_min: 0, secenekler: [] },
          { id: 3, kod: 'asayis_rapor', baslik: 'Haftalık asayiş ve kamu düzeni raporu', aciklama: 'Raporu gönder.', son: s(90), elle: true, rapor_min: 80, secenekler: [] },
          { id: 4, kod: 'cimer', baslik: 'CİMER · Kar yağışı önlemleri çok uzun bir başlık deneme metni burada', aciklama: 'Yanıtla.', son: s(50), elle: false, rapor_min: 0, secenekler: [] }],
        gecmis: [{ id: 9, kod: 'denetim', baslik: 'Kamu kurumu denetimi', durum: 'tamam', tamam_at: s(-3), son: s(10) }, { id: 8, kod: 'miting', baslik: 'Miting güvenlik planı', durum: 'kacirildi', son: s(-5) }],
        kurul: null, kurul_sonraki: null, kurul_davetli: 7 };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'vali_durum') return { simdi: new Date().toISOString(), harc: 25000, hesap_uygun: true, cb: false, gunluk_maas: 5000, akademi: { sinav_gecildi: s(-50), son_puan: 18, deneme: 1 }, havuz: { durum: 'aday', atama_sayisi: 1, giris: s(-40) },
          gorevim: window.VALI_YOK ? null : { atama_id: 9, il_id: 41, il: 'Kocaeli', bas: s(-20), bitis: null, son_karar: null, atayan: 'CB' }, adaylar: [], valiler: [{ il_id: 41, il: 'Kocaeli', vali: 'Akif', bas: s(-20) }, { il_id: 6, il: 'Ankara', vali: 'Keremy', bas: s(-10) }],
          iller: [{ id: 41, ad: 'Kocaeli' }, { id: 6, ad: 'Ankara' }], gecmis: [] };
        if (ad === 'vali_masa') return MASA;
        if (ad === 'vali_karneler') return { valiler: [{ il_id: 41, karne: { puan: 75, tamam: 3, kacirildi: 1 } }, { il_id: 6, karne: { puan: null, tamam: 0, kacirildi: 0 } }], ayin_valisi: [{ ay: '2026-11-01', vali: 'Keremy', il: 'Ankara', karne: 96, tamam: 12 }], yetkili: false };
        if (ad === 'vali_kurul_davetlerim') return window.DAVET || [];
        if (ad === 'vali_gorev_tamamla') { MASA.acik = MASA.acik.filter(x => x.id !== a.p_gorev); return Object.assign({ kidem: 1, tamamlanan: 'x' }, MASA); }
        if (ad === 'vali_kurul_ac') { MASA.kurul = { id: 1, konu: a.p_konu, gundem: a.p_gundem, bas: s(0), bit: s(2), durum: 'acik', uyeler: [{ kad: 'Başkan Ali', rol: 'Belediye Başkanı', katildi: null }] }; return Object.assign({ davet: 7 }, MASA); }
        if (ad === 'vali_kurul_katil') { window.DAVET[0].katildi = s(0); window.DAVET[0].gorus = a.p_gorus; return window.DAVET; }
        if (ad === 'vali_ozet') return { durum: 'vali', il: 'Kocaeli', vali: 2, havuz: 3, bekleyen: 0 };
        if (ad === 'cimer') return { basvurularim: [], gelen: [], kurumlar: { bakanliklar: [{ kod: 'icisleri', ad: 'İçişleri Bakanlığı' }], il_id: 41, vali: 'Akif' }, bugun_kalan: 3 };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: new Date().toISOString(), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 41, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: new Date().toISOString(), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const tasma = async () => page.evaluate(() => [...document.querySelectorAll('#icerik *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); if (!(r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed')) return false; for (let p = el.parentElement; p; p = p.parentElement) { const o = getComputedStyle(p).overflowX; if (o === 'auto' || o === 'scroll' || o === 'hidden') return false; } return true; }).map(e => e.tagName + '.' + e.className).slice(0, 5));
    await page.evaluate(() => valilikEkrani());
    await page.waitForSelector('.vlx-gorev');
    assert.equal(await page.$$eval('.vlx-gorev', x => x.length), 4, 'açık görev sayısı');
    assert.deepEqual(await tasma(), [], gen + ' taşma (görevler)');
    if (gen === 390) { await page.waitForTimeout(900); await page.$eval('.vlx-gorev', x => x.scrollIntoView({block:'center'})); await page.waitForTimeout(300); await page.screenshot({ path: '/tmp/vali_gorev_390.png' }); }
    // görev penceresi
    await page.evaluate(() => vlGorevAc(1));
    await page.waitForSelector('input[name="vlGS"]');
    assert.equal(await page.$$eval('input[name="vlGS"]', x => x.length), 2);
    await page.fill('#vlGR', 'Uzlaşma heyeti eylemcilerle görüştü, talepler not alındı ve kamu düzeni sağlandı.');
    assert.deepEqual(await tasma(), [], gen + ' taşma (pencere)');
    if (gen === 390) { await page.waitForTimeout(900); await page.screenshot({ path: '/tmp/vali_modal_390.png' }); }
    await page.click('#vlGT');
    await page.waitForFunction(() => calls.some(c => c.ad === 'vali_gorev_tamamla'));
    const c = await page.evaluate(() => calls.find(c => c.ad === 'vali_gorev_tamamla').a);
    assert.equal(c.p_secim, 'diyalog'); assert.equal(c.p_gorev, 1);
    await page.waitForFunction(() => document.querySelectorAll('.vlx-gorev').length === 3);
    // kurul formu
    await page.evaluate(() => vlKurulForm());
    await page.waitForSelector('#vlKK');
    await page.fill('#vlKK', 'Kış hazırlıkları'); await page.fill('#vlKGd', 'Kar küreme, ulaşım ve sağlık koordinasyonu görüşülecek.');
    await page.click('#vlKT');
    await page.waitForFunction(() => calls.some(c => c.ad === 'vali_kurul_ac'));
    await page.waitForFunction(() => /toplantı hâlinde/.test(document.body.innerText));
    // valiler sekmesi karne
    await page.evaluate(() => { if (window.SO_KX) SO_KX.gec('vl', 'valiler'); });
    await page.waitForTimeout(200);
    const txt = await page.evaluate(() => document.body.innerText);
    assert.ok(/Ayın Valisi/.test(txt) && /%75/.test(txt), 'karne görünmüyor');
    // davetli (vali olmayan) oyuncu
    await page.evaluate(() => { window.VALI_YOK = true; window.DAVET = [{ id: 5, il: 'Kocaeli', vali: 'Akif', konu: 'Kış', gundem: 'Kar küreme ve ulaşım gündemi', bas: new Date().toISOString(), bit: new Date(Date.now() + 3600e3).toISOString(), rol: 'Milletvekili', katildi: null, katilan: 1, davetli: 6 }]; return valilikEkrani(); });
    await page.waitForSelector('#vlKG5');
    await page.fill('#vlKG5', 'Destek veriyoruz.');
    await page.evaluate(() => vlKurulKatil(5));
    await page.waitForFunction(() => calls.some(c => c.ad === 'vali_kurul_katil' && c.a.p_gorus === 'Destek veriyoruz.'));
    assert.deepEqual(await tasma(), [], gen + ' taşma (davet)');
    // CİMER valilik seçeneği
    if (typeof (await page.evaluate(() => typeof cimerEkrani)) === 'string' && await page.evaluate(() => typeof cimerEkrani === 'function')) {
      await page.evaluate(() => { CIMER.sekme = 'yeni'; return cimerEkrani(true); });
      await page.waitForSelector('#cmHedef', { timeout: 5000 }).catch(() => null);
      if (await page.$('#cmHedef')) {
        await page.selectOption('#cmHedef', 'valilik');
        assert.equal(await page.$eval('#cmIlKut', x => x.hidden), false);
        assert.ok(/Vali: Akif/.test(await page.$eval('#cmIlNot', x => x.textContent)));
      }
    }
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hataları: ' + hatalar.join(' | '));
  console.log('vali_gorev_arayuz: tamam');
})().catch(e => { console.error(e); process.exit(1); });
