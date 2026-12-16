// 17.12.2026 · Valinin makam ajandası Valilik'e taşındı: Makamım'da program kartları, Yetkiler'de vali yardımcısı işlemleri; Devlet ajandasında vali yok.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/vali_yetkileri_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/vali_ajanda_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) for (const rol of ['vali']) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + rol + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function' && window.SO_VYT, null, { timeout: 30000 });
    await page.evaluate((rol) => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString(), vali = rol === 'vali', bakan = rol === 'bakan';
      window.calls = [];
      const yasak = { id: 4, gerekce: 'Kent meydanındaki gerginlik nedeniyle kamu düzenini korumak amacıyla geçici olarak karar alınmıştır.', bas: s(-3), bit: s(45), vali: 'Akif Uzunsoyadlıoğlu', dava: null, itiraz: rol === 'yurttas' };
      window.YT = { simdi: s(0), il: 41, il_ad: 'Kocaeli', vali, bakan, il_valisi: 'Akif Uzunsoyadlıoğlu', yasak: vali ? null : yasak,
        yasak_gecmis: [{ id: 2, bas: s(-400), bit: s(-352), durum: 'iptal', hukuka_aykiri: true, gerekce: 'x' }], festival: { ad: 'Körfez Günleri', bas: s(10), bit: s(82) },
        tesvik: vali ? null : { tur: 'sinema', ad: 'sinema', bas: s(5), bit: s(341), oran: 0.1 },
        proje: { id: 3, tur: 'okul', ad: 'Okul ve öğrenci yurdu', taksit: 4, odenen: 2, tutar: 0.1, durum: 'suruyor', sonraki: s(-2), son: s(170), mem: 1.2, gel: 2 }, biten: [{ ad: 'İl yolu ve köprü onarımı', bitis: s(-200) }] };
      if (vali) Object.assign(YT, { p: { yasak_min_saat: 24, yasak_max_saat: 72, yasak_mem: 0.5, secim_gun: 3, kaydir_dk: 180, kaydir_once_saat: 12, festival_bedel: 0.15, festival_gun: 3, festival_kat: 1.25, festival_mem: 1.5, tesvik_oran: 0.1, tesvik_gun: 14, tesvik_ara: 45, karne_ceza: 10 },
        kasa: 0.42, yasak_hak: 2, secim_engel: false, festival: null, sektor_acik: false, festival_izin: null, tesvik_izin: null,
        etkinlikler: [{ id: 1, tur: 'miting', baslik: 'Büyük Kocaeli Buluşması ve Halk Mitingi', zaman: s(30), kim: 'Deniz Aksoy', kaydirildi: false, kaydirilabilir: true }, { id: 2, tur: 'konser', baslik: 'Ece Yıldız konseri', zaman: s(8), kim: 'Ece Yıldız', kaydirildi: false, kaydirilabilir: false }],
        projeler: [{ tur: 'yol', ad: 'İl yolu ve köprü onarımı', taksit: 3, tutar: 0.08, mem: 0.6, gel: 1.2 }] });
      if (bakan) YT.yasaklar = [{ id: 4, il: 'Kocaeli', vali: 'Akif Uzunsoyadlıoğlu', gerekce: yasak.gerekce, bas: s(-3), bit: s(45), dava: 286 }];
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'vali_durum') return { simdi: s(0), harc: 25000, hesap_uygun: true, cb: bakan, gunluk_maas: 5000, akademi: {}, havuz: null,
          gorevim: vali ? { atama_id: 9, il_id: 41, il: 'Kocaeli', bas: s(-20), bitis: null, son_karar: null, atayan: 'CB' } : null, adaylar: [], valiler: [], iller: [{ id: 41, ad: 'Kocaeli' }], gecmis: [] };
        if (ad === 'vali_yetki_durum') return JSON.parse(JSON.stringify(YT));
        if (ad === 'resmi_program_panel') { const pr = (kod, ad2, kat) => ({ kod, ad: ad2, kategori: kat, aciklama: ad2 + ' açıklaması', kaynak: 'yok', maliyet: 0, hazir: null });
          return { makamlar: [{ makam: 'vali', unvan: 'Kocaeli Valisi', kasa: null, programlar: [pr('vl_kabul', 'Valilikte makam kabulü', 'Kabul'), pr('vl_yrd_ata', 'Vali yardımcısı seç', 'Kabul'), pr('vl_yrd_yetki_ver', 'Vali yardımcısına yetki ver', 'Kabul'), pr('vl_muhtar', 'İl muhtarlar toplantısı', 'Program'), pr('vl_okul', 'Okul ve hastane ziyareti', 'Ziyaret')] },
            { makam: 'mv', unvan: 'Kocaeli Milletvekili', kasa: null, programlar: [pr('mv_ziyaret', 'Seçim bölgesi ziyareti', 'Ziyaret')] }], acik: [], akis: [], nisanlarim: [] }; }
        if (ad === 'vali_yetki') return { tamam: true };
        if (ad === 'valilik_butce') return null;
        if (ad === 'vali_masa') return { il: 'Kocaeli', il_id: 41, atama_id: 9, karne: {}, il_durum: {}, acik: [], gecmis: [], kurul: null, kurul_davetli: 0, milletvekilleri: [], yakin_miting: [] };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 41, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, rol);
    await page.evaluate(() => { window._vlIlkSekme = 'makam'; return valilikEkrani(); }); await page.waitForSelector('#vlKok');
    await page.waitForFunction(() => document.querySelector('#vlAjanda [data-dk-prog]'), null, { timeout: 8000 });
    const m = await page.evaluate(() => ({ sekme: (document.querySelector('.kx-sekmeler [aria-selected=true],[role=tablist] [aria-selected=true]') || {}).textContent,
      makam: [...document.querySelectorAll('#vlAjanda [data-dk-prog]')].map(b => b.dataset.dkProg), yrd: [...document.querySelectorAll('#vlYrdAjanda [data-dk-prog]')].map(b => b.dataset.dkProg),
      dev: (() => { const h = SO_DK.ajandaHtml(SO_DK._son || null, null, { haric: ['vali'] }); return h; })() }));
    assert.match(m.sekme || '', /Makamım/, 'Makamım sekmesi açılmalı');
    assert.deepEqual(m.makam.sort(), ['vl_kabul', 'vl_muhtar', 'vl_okul']);
    assert.deepEqual(m.yrd.sort(), ['vl_yrd_ata', 'vl_yrd_yetki_ver']);
    const dev = await page.evaluate(async () => { const v = await SO_DK.panelAl(); return SO_DK.ajandaHtml(v, null, { haric: ['vali'] }); });
    assert.ok(!/vl_kabul|vl_yrd/.test(dev) && /mv_ziyaret/.test(dev), 'Devlet ajandasında vali programı olmamalı');
    const tas = await page.evaluate(() => [...document.querySelectorAll('#vlKok *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && !el.closest('svg') && !el.closest('.vlx-harita,.kx-sekmeler,[role=tablist]'); }).slice(0, 3).map(el => el.className));
    if (tas.length) hatalar.push(gen + ' taşma ' + tas);
    await page.evaluate(() => document.getElementById('vlAjanda').scrollIntoView()); await page.screenshot({ path: `${klasor}/${gen}_makamim.png` });
    await page.evaluate(() => SO_KX.gec('vl', 'yetki')); await page.waitForTimeout(200);
    await page.evaluate(() => document.getElementById('vlYrdAjanda').scrollIntoView()); await page.screenshot({ path: `${klasor}/${gen}_yetkiler.png` });
    await page.click('#vlYrdAjanda [data-dk-prog="vl_yrd_ata"]'); await page.waitForSelector('#dkOnay', { timeout: 5000 });
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('vali_ajanda_tasima_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
