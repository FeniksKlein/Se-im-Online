// Sinema ve Dizi sektörü arayüz testi (sahte RPC; 390 ve 320 px) — 09.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sinema_sektoru_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/sinema_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; const iso = x => new Date(x).toISOString(), t = Date.now();
  const film = (id, ad, tur, puan, hg) => ({ id, ad, tur, puan, yapim: 'Yedi Tepe Yapım ve Uzun Adlı Ortakları', gise: hg * 1.6, seyirci: 41200, hafta: 2, ref_bilet: Math.round(60 + 12 * puan), hafta_gise: hg });
  const VIZ = [film(1, 'Son Sandık 2', 'siyasi_gerilim', 8.1, 5.9e6), film(2, 'Bozkırda Gece', 'dram', 7.9, 3.6e6), film(3, 'Kulis', 'komedi', 6.4, 2.1e6), film(4, 'Ankara Ekspresi', 'macera', 4.8, 9e5), film(5, 'Çok Uzun Bir Film Adı Örneği Burada', 'romantik', 7.0, 7e5), film(6, 'Meclisin Bir Günü', 'belgesel', 6.8, 4e5)];
  const ORT = { kasa: 8335682, sermaye: 12100000, bedel: 12600000, gider: 50280, yonetici: true, endeks: 4190000, trend: 'siyasi_gerilim', kar_izin: 0, kar_acilis: iso(t + 12 * 864e5), kurulus: iso(t - 2 * 864e5),
    ortaklar: [{ ad: 'Subutay Kural', pay: 60 }, { ad: 'Çok Uzun Adlı Bir Ortak Örneği', pay: 40 }], hareket: [{ zaman: iso(t), tutar: -50280, aciklama: 'Günlük işletme gideri' }, { zaman: iso(t), tutar: 187824, aciklama: 'Anadolu gösterimleri gişe payı' }],
    hafta: [{ gun: '2026-12-08', ciro: 549260, seyirci: 3731 }, { gun: '2026-12-09', ciro: 596486, seyirci: 4045 }] };
  const rol = (no, r, pay, aktor, durum, fig) => ({ no, rol: r, pay, durum, figuran: !!fig, aktor, yildiz: aktor ? 46 : null, ucret: 4800 * pay });
  const ISL = {
    1: Object.assign({}, ORT, { id: 1, tur: 'yapim', ad: 'Yedi Tepe Yapım', il: 35, plato: false, plato_bedel: 8400000, yapim_hat: 1, ekip_azami: 4, ekip_bedel: 4200000, ekip_gider: 25140,
      fiyat: { film_3: 1300000, film_5: 3000000, film_7: 6000000, ekip_1: 500000, ekip_2: 1300000, kira: 200000, doga: 300000, kadro: { 3: [150000, 300000], 5: [300000, 600000], 7: [600000, 1200000] } },
      filmler: [{ id: 9, ad: 'Son Sandık 3', tur: 'siyasi_gerilim', sure: 5, ekipman: 1, mekan: 'doga', durum: 'kadro', puan: null, kadro_butce: 480000, butce: 5480000, tahmin: 7, lisanslar: [],
          roller: [rol(1, 'bas', 40, 'Deniz Aksoy', 'kabul'), rol(2, 'yardimci', 20, 'Selin Kara', 'teklif'), rol(3, 'yardimci', 20, null, 'bos'), rol(4, 'yan', 10, null, 'kabul', true), rol(5, 'yan', 10, null, 'bos')] },
        { id: 8, ad: 'Kış Uykusuzları', tur: 'dram', sure: 7, ekipman: 2, mekan: 'kira', durum: 'cekim', puan: null, kadro_butce: 900000, butce: 9800000, bitis: iso(t + 3 * 864e5), roller: [], lisanslar: [] },
        { id: 7, ad: 'Seçim Gecesi', tur: 'komedi', sure: 3, ekipman: 0, mekan: 'kira', durum: 'hazir', puan: 6.1, kadro_butce: 150000, butce: 2050000, roller: [], lisanslar: [] },
        { id: 1, ad: 'Son Sandık 2', tur: 'siyasi_gerilim', sure: 5, ekipman: 1, mekan: 'doga', durum: 'vizyon', puan: 8.1, kadro_butce: 480000, butce: 5480000, gise: 9.4e6, seyirci: 61200, roller: [], lisanslar: [{ id: 3, platform: 'Perde+', bedel: 2200000, durum: 'teklif' }] }],
      aktorler: [{ id: 'a1', ad: 'Deniz Aksoy', yildiz: 62, yapim: 7, ajans: 'Perde Cast Ajansı', iliskili: false }, { id: 'a2', ad: 'Çok Uzun Adlı Aktör Örneği Bey', yildiz: 20, yapim: 1, ajans: 'Perde Cast Ajansı', iliskili: true }] }),
    2: Object.assign({}, ORT, { id: 2, tur: 'ajans', ad: 'Perde Cast Ajansı', il: 6, kasa: 576800, gider: 10056, sermaye: 500000, kota: 15,
      aktorler: [{ id: 'b1', ad: 'Yeni Aday', durum: 'basvuru', yildiz: 0, yapim: 0, izlenme: 0, kidem: 34 }, { id: 'a1', ad: 'Deniz Aksoy', durum: 'aktif', yildiz: 62, yapim: 7, izlenme: 412000, kidem: 88 }, { id: 'a3', ad: 'Ece Yıldız', durum: 'egitim', yildiz: 0, yapim: 0, izlenme: 0, kidem: 41 }] }),
    3: Object.assign({}, ORT, { id: 3, tur: 'sinema', ad: 'Kordon Sineması', il: 35, kasa: 1071170, gider: 41700, sermaye: 1000000, il_seyirci: 4611, salon_kap: 1800, koltuk: 0, koltuk_azami: 4, koltuk_adim: 300, koltuk_bedel: 1000000, salon_bedel: 2500000, salon_azami: 6, ithal_acik: false, ithal_puan: 5, ithal_ref: 120,
      salonlar: [{ no: 1, film: 1, ithal: false, bilet: 150, ad: 'Son Sandık 2', tur: 'siyasi_gerilim', puan: 8.1, hafta: 2, dun: { seyirci: 1148, ciro: 172200 }, tahmin: 1068 },
        { no: 2, film: 2, ithal: false, bilet: 150, ad: 'Bozkırda Gece', tur: 'dram', puan: 7.9, hafta: 1, dun: null, tahmin: 950 }] }),
    4: Object.assign({}, ORT, { id: 4, tur: 'platform', ad: 'Perde+', il: 34, kasa: 2895250, gider: 104750, sermaye: 4200000, abone: 206500, abone_ucret: 90, hedef: 240000, sunucu: 250000, sunucu_blok: 50000, sunucu_bedel: 1300000, sunucu_gider: 16760, son_yayin: iso(t - 3 * 864e5), yeni_gun: 14,
      katalog: [{ film: 1, ad: 'Son Sandık 2', tur: 'siyasi_gerilim', puan: 8.1, zaman: iso(t - 3 * 864e5), bedel: 2200000, durum: 'kabul' }, { film: 2, ad: 'Bozkırda Gece', tur: 'dram', puan: 7.9, zaman: iso(t - 9 * 864e5), bedel: 1900000, durum: 'kabul' },
        { film: 4, ad: 'Ankara Ekspresi', tur: 'macera', puan: 4.8, zaman: iso(t - 20 * 864e5), bedel: 300000, durum: 'kabul' }, { film: 6, ad: 'Meclisin Bir Günü', tur: 'belgesel', puan: 6.8, zaman: iso(t), bedel: 900000, durum: 'teklif' }],
      pazar: [{ film: 3, ad: 'Kulis', tur: 'komedi', puan: 6.4, yapim: 'Kırlangıç Film', taban: 750000, tavan: 1300000 }] }) };
  const DURUM = { aktif: true, simdi: iso(t), endeks: 4190000, trend: 'siyasi_gerilim', kidem: 64, il: 35, il_seyirci: 3995,
    bedel: { yapim: 12600000, ajans: 4200000, platform: 33500000, plato: 8400000, sinema_min: 6300000, sinema_max: 16800000, sinema_il: 13900000, egitim: 250000 },
    sermaye: { yapim: 2100000, ajans: 500000, sinema: 1000000, platform: 4200000 }, kidem_sart: { yapim: 60, ajans: 30, sinema: 50, platform: 75, aktor: 30 },
    isletmelerim: [1, 2, 3, 4].map(i => ({ id: i, tur: ISL[i].tur, ad: ISL[i].ad, il: ISL[i].il, kasa: ISL[i].kasa, pay: 60, yonetici: true })),
    kuruluslar: [{ id: 5, tur: 'platform', ad: 'Anadolu İzle', il: 6, hedef: 37700000, toplanan: 21000000, bitis: iso(t + 4 * 864e5), kurucu: 'Hüseyin Bahçeli', benim: 0 }],
    aktor: { durum: 'aktif', ajans: 'Perde Cast Ajansı', yapim: 7, izlenme: 412000, puan: 7.4, yildiz: 62 },
    tekliflerim: [{ film: 9, ad: 'Son Sandık 3', no: 1, rol: 'bas', pay: 40, yapim: 'Yedi Tepe Yapım', sure: 5, tur: 'siyasi_gerilim', brut: 192000, net: 153600, durum: 'teklif', film_durum: 'kadro' }],
    ajanslar: [{ id: 2, ad: 'Perde Cast Ajansı', aktor: 2, kota: 15 }], vizyon: VIZ,
    liste: { gise: [], aktor: [{ ad: 'Deniz Aksoy', yildiz: 62, yapim: 7 }, { ad: 'Selin Kara', yildiz: 41, yapim: 4 }], platform: [{ ad: 'Perde+', abone: 206500 }] },
    oran: { sinema: 0.5, yapim: 0.45, bel: 0.05, komisyon: 0.2, kar_kilit_gun: 14, kar_hafta_oran: 0.25 } };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 35, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, simdi: iso(t) };
    if (fn === 'sinema_durum') return DURUM;
    if (fn === 'sinema_isletme') return ISL[a.p_id];
    if (fn === 'sinema_islem' && a.p_islem === 'salon_tahmin') return { tamam: true, tahmin: { seyirci_alt: 912, seyirci_ust: 1235, kazanc_alt: 68434, kazanc_ust: 92588, onerilen: 146, kapasite: 1400, kesin: false } };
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
    await p.addStyleTag({ content: '#modal:not(:has(.sdz-form)):not(:has(.sdz-satir)){display:none!important}' });
    const bekle = (m) => p.waitForFunction(m => (document.getElementById('snKap') || document.body).textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
    const ekran = async (ad) => {
      await p.waitForTimeout(300);
      const x = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#snKap *,#snGirisYer *,.modal *')].filter(e => !e.closest('.sdz-serit') && e.getBoundingClientRect().right > w + 1).slice(0, 3).map(e => e.className + ':' + e.tagName); });
      const y = await p.evaluate(() => [...document.querySelectorAll('.modal input,.modal select')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).length);
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: true }); if (x.length) kotu.push(gen + ' ' + ad + ' taşma ' + x); if (y) kotu.push(gen + ' ' + ad + ' küçük giriş yazısı');
    };
    await p.evaluate(() => iskelet('Gündem', '')); await p.waitForTimeout(500); assert.equal(await p.locator('#snGirisYer').count(), 0, 'Gündemde sinema kartı olmamalı'); assert.equal(await p.locator('.so-sandik-giris .sn-giris:visible').count(), 1, 'Sandık düğmesi görünmeli');
    await p.evaluate(() => sinemaSektoruAcik()); await p.waitForTimeout(300); assert.equal(await p.evaluate(() => sinemaSektoruAcik()), true, 'menü bayrağı');
    await p.evaluate(() => sinemaSektoruAc()); await bekle('HAFTANIN GİŞESİ'); await bekle('SEKTÖRE GİR'); await bekle('Kabul'); await ekran('1_ana');
    await p.evaluate(() => snKur('sinema')); await ekran('1b_kur'); await p.evaluate(() => modalKapat());
    for (const [id, ad, metin] of [[1, 'yapim', 'Yeni çekim ekibi kur'], [2, 'ajans', 'BAŞVURULAR'], [3, 'sinema', '3. salonu aç'], [4, 'platform', 'Sunucu kapasitesi']]) {
      await p.evaluate(id => snAc(id), id); await bekle(metin); await ekran('2_' + ad);
      if (ad === 'yapim') { await p.evaluate(() => snFilmForm()); await ekran('2_yapim_form'); await p.evaluate(() => modalKapat()); await p.evaluate(() => snAktorSec(9, 3, 'yardimci')); await ekran('2_yapim_aktor'); await p.evaluate(() => modalKapat()); }
      if (ad === 'sinema') { await p.evaluate(() => snSalonFiyat(1)); await p.click('#snGor'); await p.waitForFunction(() => document.getElementById('snTahmin').textContent.includes('kesin değildir')); await ekran('2_sinema_fiyat');
        await p.click('#snTamam'); await p.waitForTimeout(300); assert.equal(await p.evaluate(() => __son.filter(x => x[0] === 'sinema_islem' && x[1].p_islem === 'salon_fiyat' && x[1].p_veri.bilet === 150).length), 1, 'fiyat isteği');
        await p.evaluate(() => snSalonFilm(2)); await ekran('2_sinema_film'); await p.evaluate(() => modalKapat()); }
      await p.evaluate(() => geriGit()); await p.waitForTimeout(300);
    }
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.error('SORUN:\n' + kotu.join('\n')); process.exit(1); }
  console.log('sinema_sektoru_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
