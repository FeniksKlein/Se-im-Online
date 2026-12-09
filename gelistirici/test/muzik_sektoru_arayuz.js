// Müzik sektörü arayüz testi (sahte RPC; 390 ve 320 px) — 09.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/muzik_sektoru_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/muzik_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; const iso = x => new Date(x).toISOString(), t = Date.now();
  const es = (id, ad, tip, tur, kalite, adet) => ({ id, ad, tip, tur, kalite, sarkici: 'Deniz Aksoy Çok Uzun Soyadlı', dinlenme: adet * 3, klip: true, hafta: 2, hafta_adet: adet });
  const ORT = { kasa: 4232195, sermaye: 5500000, gider: 10056, yonetici: true, trend: 'pop', kar_izin: 0, kar_acilis: iso(t + 12 * 864e5), ortaklar: [{ ad: 'Subutay Kural', pay: 100 }], hareket: [{ zaman: iso(t), tutar: 161250, aciklama: 'Konser organizasyon payı (2150 seyirci)' }] };
  const ISL = {
    1: Object.assign({}, ORT, { id: 1, tur: 'menajer', ad: 'Sahne Menajerlik', kota: 15, gun_maliyet: 130000, klip_maliyet: 500000,
      sarkicilar: [{ id: 's0', ad: 'Yeni Aday', durum: 'basvuru', tur: 'rap', yildiz: 0, eser: 0, dinlenme: 0, kidem: 34 }, { id: 's1', ad: 'Deniz Aksoy', durum: 'aktif', tur: 'pop', yildiz: 58, eser: 3, dinlenme: 2400000, kidem: 80 }],
      eserler: [{ id: 5, ad: 'Sandık Başında Aşk', tip: 'single', tur: 'pop', durum: 'taslak', sarkici: 'Deniz Aksoy', sozler: 'x' }, { id: 4, ad: 'Uzun Bir Albüm Adı Örneği Burada', tip: 'album', tur: 'pop', durum: 'kayit', sarkici: 'Deniz Aksoy', ucret: 1300000, gun: 6, klip: true, yapim: 'Plak Evi', bitis: iso(t + 3 * 864e5) }],
      yapimlar: [{ id: 2, ad: 'Plak Evi', studyo: 2, bos: 1, kamera: 1, ses: 2, kayit: 1, tavan_kat: 1.65 }],
      konserler: [{ id: 1, il: 35, zaman: iso(t + 864e5), bilet: 300, durum: 'planli', mekan: 40000, sarkici: 'Deniz Aksoy' }, { id: 2, il: 34, zaman: iso(t - 864e5), bilet: 250, durum: 'bitti', seyirci: 2150, ciro: 537500, mekan: 40000, sarkici: 'Deniz Aksoy' }] }),
    2: Object.assign({}, ORT, { id: 2, tur: 'muzik_yapim', ad: 'Plak Evi', kasa: 6114076, gider: 46928, studyo: 2, studyo_azami: 6, studyo_bedel: 2500000, kamera: 1, ses: 2, kayit: 1, ek_bedel: [800000, 1400000, 2000000],
      eserler: [{ id: 6, ad: 'Yeni Teklif', tip: 'single', tur: 'rock', durum: 'teklif', sarkici: 'Mert Tunç', ucret: 620000, gun: 3, klip: false, maliyet: 390000, menajer: 'Sahne Menajerlik', lisanslar: [] },
        { id: 4, ad: 'Uzun Bir Albüm Adı Örneği Burada', tip: 'album', tur: 'pop', durum: 'kayit', sarkici: 'Deniz Aksoy', ucret: 1300000, gun: 6, klip: true, maliyet: 1280000, menajer: 'Sahne Menajerlik', bitis: iso(t + 3 * 864e5), lisanslar: [] },
        { id: 3, ad: 'Gece Yarısı', tip: 'single', tur: 'pop', durum: 'yayin', kalite: 7.4, sarkici: 'Deniz Aksoy', ucret: 900000, gun: 3, klip: true, maliyet: 890000, menajer: 'Sahne Menajerlik', dinlenme: 1200000, gelir: 600000, lisanslar: [{ id: 1, platform: 'Dinle+', bedel: 96000, durum: 'kabul' }, { id: 2, platform: 'Radyo Akış', bedel: 110000, durum: 'teklif' }] }] }),
    3: Object.assign({}, ORT, { id: 3, tur: 'muzik_platform', ad: 'Dinle+', kasa: 2018679, gider: 58660, sunucu: 100000, sunucu_blok: 50000, sunucu_bedel: 1300000, sunucu_gider: 12570, dun: { adet: 171956, gelir: 85978 },
      katalog: [{ eser: 3, ad: 'Gece Yarısı', tip: 'single', tur: 'pop', kalite: 7.4, sarkici: 'Deniz Aksoy', durum: 'kabul', bedel: 96000, hafta: 2 }, { eser: 7, ad: 'Bozkır Türküsü', tip: 'album', tur: 'turku', kalite: 6.8, sarkici: 'Ece Yıldız', durum: 'kabul', bedel: 200000, hafta: 1 }, { eser: 8, ad: 'Sokak', tip: 'single', tur: 'rap', kalite: 6.1, sarkici: 'Mert Tunç', durum: 'teklif', bedel: 70000 }],
      pazar: [{ eser: 9, ad: 'Elektrik', tip: 'single', tur: 'dj', kalite: 8.2, sarkici: 'Selin Kara', yapim: 'Plak Evi', klip: true, taban: 180000, tavan: 330000 }] }) };
  const DURUM = { aktif: true, simdi: iso(t), kidem: 64, il: 35, trend: 'pop', bedel: { menajer: 4200000, muzik_yapim: 10500000, muzik_platform: 25000000, egitim: 250000 }, sermaye: { menajer: 500000, muzik_yapim: 1700000, muzik_platform: 3400000 },
    kidem_sart: { menajer: 30, muzik_yapim: 60, muzik_platform: 75, sarkici: 30 }, isletmelerim: [1, 2, 3].map(i => ({ id: i, tur: ISL[i].tur, ad: ISL[i].ad, kasa: ISL[i].kasa, pay: 100 })),
    kuruluslar: [{ id: 5, tur: 'muzik_platform', ad: 'Anadolu Dinle', il: 6, hedef: 28400000, toplanan: 12000000, bitis: iso(t + 4 * 864e5), kurucu: 'Hüseyin Bahçeli' }], menajerler: [{ id: 1, ad: 'Sahne Menajerlik', kadro: 1, kota: 15 }],
    sarkici: { durum: 'aktif', tur: 'pop', menajer: 'Sahne Menajerlik', eser: 3, dinlenme: 2400000, yildiz: 58, liste_hafta: 2, kalite: 7.1 },
    eserlerim: [{ id: 5, ad: 'Sandık Başında Aşk', tip: 'single', tur: 'pop', durum: 'taslak' }, { id: 3, ad: 'Gece Yarısı', tip: 'single', tur: 'pop', durum: 'yayin', kalite: 7.4, dinlenme: 1200000, hafta: 2, yapim: 'Plak Evi' }],
    konserlerim: [{ il: 35, zaman: iso(t + 864e5), bilet: 300, durum: 'planli' }],
    liste: { sarki: [], album: [{ ad: 'Bozkır Türküsü', tur: 'turku', sarkici: 'Ece Yıldız', adet: 910000 }], sarkici: [{ ad: 'Deniz Aksoy', adet: 1200000 }, { ad: 'Ece Yıldız', adet: 910000 }] },
    yayinda: [es(3, 'Gece Yarısı', 'single', 'pop', 7.4, 1200000), es(7, 'Bozkır Türküsü', 'album', 'turku', 6.8, 910000), es(8, 'Sokak', 'single', 'rap', 6.1, 400000), es(9, 'Elektrik', 'single', 'dj', 8.2, 300000), es(10, 'Kader Ağları Çok Uzun Bir Ad', 'album', 'arabesk', 5.9, 200000), es(11, 'Gürültü', 'single', 'rock', 6.6, 150000)],
    vali: { il: 35, bedel: 40000, standart: 40000, benim: true }, oran: { platform: 0.4, yapim: 0.3, sarkici: 0.24, menajer: 0.06, k_sarkici: 0.6, k_menajer: 0.25, k_il: 0.15 } };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 35, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, simdi: iso(t) };
    if (fn === 'muzik_durum') return DURUM; if (fn === 'muzik_isletme') return ISL[a.p_id];
    if (fn === 'sinema_durum') return { aktif: false };
    if (fn === 'muzik_islem' && a.p_islem === 'sozler') return { ad: 'Gece Yarısı', sarkici: 'Deniz Aksoy', sozler: 'Gece yarısı sandıklar sayılırken\nBen seni saydım oy oy\n\nBir uzun satır örneği: ekrandan taşmadan alt satıra geçmeli ve okunaklı kalmalı.' };
    if (fn === 'muzik_islem' && a.p_islem === 'konser_tahmin') return { tamam: true, tahmin: { seyirci_alt: 746, seyirci_ust: 1120, mekan: 40000, menajer_alt: 55950, menajer_ust: 84000, sarkici_alt: 134280, sarkici_ust: 201600, kesin: false } };
    return { tamam: true };
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 900 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(3500); await p.evaluate(() => { modalKapat(); });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); window.__son = []; });
    await p.addStyleTag({ content: '#modal:not(:has(.mzk-form)):not(:has(.mzk-soz)){display:none!important}' });
    const bekle = (m) => p.waitForFunction(m => (document.getElementById('mzkKap') || document.body).textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
    const ekran = async (ad) => {
      await p.waitForTimeout(300);
      const x = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#mzkKap *,.modal *')].filter(e => !e.closest('.mzk-serit') && e.getBoundingClientRect().right > w + 1).slice(0, 3).map(e => e.className + ':' + e.tagName); });
      const y = await p.evaluate(() => [...document.querySelectorAll('.modal input,.modal select,.modal textarea')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).length);
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: true }); if (x.length) kotu.push(gen + ' ' + ad + ' taşma ' + x); if (y) kotu.push(gen + ' ' + ad + ' küçük giriş yazısı');
    };
    await p.evaluate(() => muzikSektoruAcik()); await p.waitForTimeout(300); assert.equal(await p.evaluate(() => muzikSektoruAcik()), true, 'menü bayrağı');
    await p.evaluate(() => muzikSektoruAc()); await bekle('EN ÇOK DİNLENENLER'); await bekle('SEKTÖRE GİR'); await bekle('Vali olarak'); await ekran('1_ana');
    await p.evaluate(() => mzkSarkiYaz()); await ekran('1b_yaz'); await p.evaluate(() => modalKapat());
    await p.evaluate(() => mzkSozler(3)); await p.waitForSelector('.mzk-soz'); await ekran('1c_sozler'); await p.evaluate(() => modalKapat());
    await p.evaluate(() => mzkKur('muzik_yapim')); await ekran('1d_kur'); await p.evaluate(() => modalKapat());
    for (const [id, ad, metin] of [[1, 'menajer', 'Konser ayarla'], [2, 'yapim', 'Ekipman'], [3, 'platform', 'LİSANS PAZARI']]) {
      await p.evaluate(id => mzkAc(id), id); await bekle(metin); await ekran('2_' + ad);
      if (ad === 'menajer') {
        await p.evaluate(() => mzkAnlas(5)); await p.waitForFunction(() => document.getElementById('mzkBant').textContent.includes('bandı')); await ekran('2_menajer_anlas');
        await p.click('#mzkTamam'); await p.waitForTimeout(300); assert.equal(await p.evaluate(() => __son.filter(x => x[0] === 'muzik_islem' && x[1].p_islem === 'teklif' && x[1].p_veri.gun === 3 && x[1].p_veri.ucret > 0).length), 1, 'teklif isteği');
        await p.evaluate(() => mzkKonser()); await p.click('#mzkGor'); await p.waitForFunction(() => document.getElementById('mzkTh').textContent.includes('kesin değildir')); await ekran('2_menajer_konser'); await p.evaluate(() => modalKapat());
      }
      await p.evaluate(() => geriGit()); await p.waitForTimeout(300);
    }
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.error('SORUN:\n' + kotu.join('\n')); process.exit(1); }
  console.log('muzik_sektoru_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
