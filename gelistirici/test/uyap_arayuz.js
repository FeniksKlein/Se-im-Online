// UYAP Avukat Portalı + Bakanlık Hukuk Müşavirliği arayüz testi (sahte RPC; 320, 390, 1024 px) — 03.12.2026
// Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/uyap_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/uyap_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const saat = h => new Date(Date.now() + h * 3600e3).toISOString();
const portal = {
  avukat: { kad: 'Eyetkin', ad: 'Emre Yetkin', ruhsatli: true, calisabilir: true, engel: null, buro_engel: null, sicil: 1016, baro: 'aktif', buro: 'Uygar Hukuk Bürosu' },
  kadro: null,
  kadro_teklifleri: [{ id: 7, bakanlik: 'Millî Eğitim Bakanlığı', maas_aylik: 120000, gunluk: 4000, teklif_eden: 'NickValentine', not: 'Davalarımızı üstlen', olusturma: saat(-1), son: saat(47) }],
  dosyalar: [
    { id: 168, vekalet: 1, aktif: true, taraf: 'davali', tur: 'hakaret', muvekkil: 'Millî Eğitim Bakanlığı', karsi: 'rcp_typ', kurum: 'bakanlik', kaynak: 'bakanlik', ucret: 0, durum: 'acik', kesin: false, savunma_son: saat(3), karar_son: saat(50), iddia: 'Bakan bey hakkında iddia', savunma_verdim: false, beyan_sayi: 1 },
    { id: 96, vekalet: 2, aktif: true, taraf: 'davaci', tur: 'tazminat', muvekkil: 'Uzun Bir Müvekkil Adı Soyadı', karsi: 'Furkan7234', kaynak: 'sozlesme', ucret: 9000, durum: 'karar', karar: 'beraat', kesin: false, kaybeden: 'davaci', istinaf_son: saat(10), savunma_verdim: false },
    { id: 50, vekalet: 3, aktif: true, taraf: 'davali', tur: 'iftira', muvekkil: 'Ali Veli', karsi: 'Ayşe', kaynak: 'baro', ucret: 20000, durum: 'acik', kesin: false, savunma_son: saat(20), karar_son: saat(40), savunma_verdim: true },
    { id: 20, vekalet: 4, aktif: false, taraf: 'davali', tur: 'diger', muvekkil: 'Eski', karsi: 'X', kaynak: 'sozlesme', ucret: 1000, durum: 'karar', karar: 'beraat', kesin: true }
  ],
  tebligat: [{ zaman: saat(-2), dava: 168, tur: 'beyan', baslik: 'Davacı beyanı · rcp_typ', metin: 'Bakan böyle dedi' }, { zaman: saat(-5), dava: 96, tur: 'karar', baslik: 'Karar tebliği · beraat', metin: 'Gerekçe' }],
  teklifler: [{ id: 9, dava: 77, taraf: 'davali', tutar: 5000, prim: 10, olusturma: saat(-3), tur: 'hakaret', muvekkil: 'Zeynep Kaya', karsi: 'Mert', dava_durum: 'acik' }],
  teklif_sonuc: [{ id: 8, dava: 96, taraf: 'davaci', tutar: 9000, prim: 0, durum: 'kabul', kabul_at: saat(-4), olusturma: saat(-5), tur: 'tazminat', muvekkil: 'Uzun Bir Müvekkil Adı Soyadı' }],
  kazanc: { vekalet_30: 30000, maas_30: 8000, aktif_dosya: 3, karara_baglanan_30: 1 }
};
const panel = {
  yetkili: true, kod: 'egitim', ad: 'Millî Eğitim Bakanlığı', bakanliklar: [{ kod: 'egitim', ad: 'Millî Eğitim Bakanlığı' }, { kod: 'icisleri', ad: 'İçişleri Bakanlığı' }],
  kasa_tl: 1731418, ayar: { kadro: 3, maas_min: 60000, maas_max: 250000, teklif_saat: 48 },
  kadro: [{ id: 1, avukat: 'Eyetkin', durum: 'aktif', maas_aylik: 120000, gunluk: 4000, baslangic: saat(-20), toplam_odenen: 4000, odenmeyen_gun: 0, calisabilir: true, acik_dosya: 1 },
          { id: 2, avukat: 'Seçim', durum: 'teklif', maas_aylik: 90000, gunluk: 3000, olusturma: saat(-1), toplam_odenen: 0, odenmeyen_gun: 0, calisabilir: true, acik_dosya: 0 }],
  gecmis: [],
  davalar: [{ id: 168, tur: 'hakaret', taraf: 'davali', karsi: 'rcp_typ', durum: 'acik', kesin: false, savunma_son: saat(3), karar_son: saat(50), savunma_geldi: false, vekil: 'Eyetkin', vekil_kaynak: 'bakanlik', teklif: 0 },
            { id: 171, tur: 'usulsuzluk', taraf: 'davaci', karsi: 'Biri', durum: 'acik', kesin: false, karar_son: saat(30), savunma_geldi: true, vekil: null, teklif: 2 }],
  giderler: { son30_tl: 14000, liste: [{ zaman: saat(-1), tl: 4000, aciklama: 'Kadrolu avukat maaşı · Av. Eyetkin' }, { zaman: saat(-2), tl: 10000, aciklama: 'Mahkeme kararı tahsilatı' }] }
};
const R = { durum: { profil: { kad: 'Eyetkin', yonetici: false, il_id: 34, yetkiler: {}, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: { bildirim: 0, ozel: 0 } },
  uyap_portal: portal, bakanlik_hukuk_panel: panel, bakanlik_avukat_adaylari: [{ kad: 'ismaileness', ad: 'İsmail Eness', buro: 'Adalet Hukuk', acik_dosya: 2, sicil: 1100 }],
  avukat_savunma_ver: { tamam: true }, avukat_istinaf: { tamam: true, teminat: 5000 }, bakanlik_avukat_yanit: { durum: 'aktif', atanan_dosya: 1 },
  bakanlik_avukat_teklif: { tamam: true, id: 3 }, bakanlik_dava_avukat_ata: { tamam: true }, bakanlik_avukat_maas: { tamam: true } };
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hatalarTum = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, deviceScaleFactor: 1 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(600);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; window.__son = []; window.onayla = async () => true; try { onayla = window.onayla; } catch (_) {} });
    const ekran = async (ad, fn) => {
      if (fn) await p.evaluate(fn); await p.waitForTimeout(450);
      const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *,#modal *')].filter(x => x.getBoundingClientRect().right > w + 1 && !x.closest('.uy-sek,.segment')).slice(0, 3).map(x => x.className + '|' + x.tagName + '|' + (x.textContent || '').slice(0, 30)); });
      const kucuk = await p.evaluate(() => [...document.querySelectorAll('#modal input, #modal textarea, #modal select, .modal input')].filter(x => parseFloat(getComputedStyle(x).fontSize) < 16).map(x => x.id));
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: false }); console.log(gen, ad, 'taşma:', JSON.stringify(tas), kucuk.length ? 'küçük yazı: ' + kucuk : '');
      if (tas.length) hatalarTum.push(gen + ' ' + ad + ' taşma ' + JSON.stringify(tas));
      if (kucuk.length) hatalarTum.push(gen + ' ' + ad + ' 16px altı giriş ' + kucuk);
    };
    const son = fn => p.evaluate(fn => (window.__son || []).filter(x => x[0] === fn).pop(), fn);
    const yazi = () => p.evaluate(() => document.getElementById('icerik').innerText);
    // 0) Adliye girişinde UYAP ve müşavirlik düğmesi
    await ekran('0_adliye', () => iskelet('Adliye', '<div class="kart">Adliye</div>'));
    let t = await yazi();
    assert.ok(t.includes('Davalarım ve Müvekkillerim'), 'Adliye girişi yok');
    assert.ok(t.includes('hukuk müşavirliği'), 'müşavirlik girişi yok: ' + t.slice(0, 200));
    // 1) UYAP: dosyalar, sıralama, işlem bekleyen rozeti
    await ekran('1_uyap', () => uyapAc('dosya'));
    t = await yazi();
    assert.ok(t.includes('Dosya #168') && t.includes('Savunma bekliyor'), 'savunma bekleyen dosya');
    assert.ok(t.includes('Kaybedildi · istinaf yapılabilir'), 'istinaf durumu');
    assert.ok(!t.includes('Dosya #20'), 'kapanan dosya süren listede');
    assert.ok(t.includes('Kadrolu'), 'kaynak rozeti');
    // 2) Dilekçe
    await ekran('2_dilekce', () => uyapDilekce(168));
    await p.fill('#uyMetin', 'Sayın Mahkeme, bakanlığımız adına savunmamızı sunarız.'); await p.click('#uyGonder'); await p.waitForTimeout(400);
    assert.deepEqual((await son('avukat_savunma_ver'))[1], { p_dava: 168, p_metin: 'Sayın Mahkeme, bakanlığımız adına savunmamızı sunarız.' });
    // 3) İstinaf
    await ekran('3_istinaf', () => uyapIstinaf(96));
    await p.fill('#uyIst', 'Karar delillerin değerlendirilmesinde hataya düşülerek verilmiştir.'); await p.click('#uyIstGonder'); await p.waitForTimeout(400);
    assert.equal((await son('avukat_istinaf'))[1].p_dava, 96);
    // 4) Diğer sekmeler
    await ekran('4_takvim', () => uyapSekme('takvim')); t = await yazi(); assert.ok(t.includes('Savunma dilekçesi son günü') && t.includes('İstinaf başvurusu son günü'), 'takvim');
    await ekran('5_tebligat', () => uyapSekme('tebligat')); t = await yazi(); assert.ok(t.includes('Karar tebliği'), 'tebligat');
    await ekran('6_kadro', () => uyapSekme('kadro')); t = await yazi(); assert.ok(t.includes('120.000 ₺') && t.includes('Kabul et'), 'kadro teklifi');
    await p.evaluate(() => uyapKadroYanit(7, true)); await p.waitForTimeout(400);
    assert.deepEqual((await son('bakanlik_avukat_yanit'))[1], { p_id: 7, p_kabul: true });
    await ekran('7_teklif', () => uyapSekme('teklif')); t = await yazi(); assert.ok(t.includes('Dosya #77') && t.includes('Zeynep Kaya') && t.includes('kabul edildi'), 'teklifler');
    // 06.12.2026: Müvekkillerim — müvekkile göre gruplu, dosyaya dokununca dosya açılır
    await ekran('7b_muvekkil', () => uyapSekme('muvekkil')); t = await yazi();
    assert.ok(t.includes('Millî Eğitim Bakanlığı') && t.includes('Ali Veli') && t.includes('işlem bekliyor'), 'müvekkillerim');
    await p.evaluate(() => { window.__acilan = 0; window.adliyeDosya = function (n) { window.__acilan = n; }; try { adliyeDosya = window.adliyeDosya; } catch (_) {} });
    await p.click('text=Dosya #50 · İftira'); await p.waitForTimeout(150);
    assert.equal(await p.evaluate(() => window.__acilan), 50, 'müvekkil dosyası açılmadı');
    // Bildirimden dosyaya: metindeki dava numarası
    const rot = await p.evaluate(() => ['Dava #224 avukatlık teklifiniz kabul edildi.', '#132 numaralı davada partiniz davalıdır.', 'Ali hakkınızda dava açtı (#88). 24 saat', 'Gözaltı #5 (dosya #9)', 'Meclis oylaması başladı'].map(m => bmKategori(m).rota));
    assert.deepEqual(rot, ['dosya:224', 'dosya:132', 'dosya:88', 'gozalti', 'meclis'], 'bildirim yolu: ' + JSON.stringify(rot));
    await p.evaluate(() => { window.__acilan = 0; bmRotaGit('dosya:224'); }); await p.waitForTimeout(150);
    assert.equal(await p.evaluate(() => window.__acilan), 224, 'bildirimden dosya açılmadı');
    await p.evaluate(() => uyapSekme('dosya'));
    await p.evaluate(() => uyapSuz('kapanan')); await p.waitForTimeout(200); t = await yazi(); assert.ok(t.includes('Dosya #20'), 'kapananlar');
    // 5) Bakanlık Hukuk Müşavirliği
    await ekran('8_musavirlik', () => bakanlikHukukAc());
    t = await yazi();
    assert.ok(t.includes('HUKUK MÜŞAVİRLİĞİ') && t.includes('Vekil yok') && t.includes('Kadroya avukat al'), 'müşavirlik');
    await ekran('9_kadro_al', () => bhKadroAl());
    await p.waitForSelector('.uy-aday'); await p.click('.uy-aday'); await p.click('#bhHizli button:nth-child(1)'); await p.waitForTimeout(100);
    await p.click('#bhGonder'); await p.waitForTimeout(400);
    assert.deepEqual((await son('bakanlik_avukat_teklif'))[1], { p_bakanlik: 'egitim', p_kad: 'ismaileness', p_maas: 60000, p_not: '' });
    await ekran('10_ata', () => bhAvukatAta(171));
    await p.click('#bhAta'); await p.waitForTimeout(400);
    assert.deepEqual((await son('bakanlik_dava_avukat_ata'))[1], { p_dava: 171, p_kad: 'Eyetkin' });
    // 6) Ruhsatsız oyuncu
    await p.evaluate(() => { __R.uyap_portal.avukat.ruhsatli = false; });
    await ekran('11_ruhsatsiz', () => uyapEkrani()); t = await yazi(); assert.ok(t.includes('yalnız avukatlar içindir'), 'ruhsatsız');
    await p.evaluate(() => { __R.uyap_portal.avukat.ruhsatli = true; });
    if (hatalar.length) hatalarTum.push(gen + ' sayfa hatası: ' + hatalar.join(' | '));
    await p.close();
  }
  await b.close();
  if (hatalarTum.length) { console.error('HATA\n' + hatalarTum.join('\n')); process.exit(1); }
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
