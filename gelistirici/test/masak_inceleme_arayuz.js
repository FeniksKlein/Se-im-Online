// MASAK oyuncu incelemesi arayüz testi (sahte RPC; 320, 390, 1024 px) — 02.12.2026
// İncelemede sekmesi, İncelemeye al penceresi, inceleme dosyası (yaptıkları akışı, dosyalar, kişiler, görevli kayıtları),
// mesaj / not / para çıkışını durdur / ihtar / el koy / kapat, oyuncu kartında MASAK düğmesi.
// Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/masak_inceleme_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/masak_inceleme_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const dk = (n) => new Date(Date.now() - n * 60000).toISOString();
const risk = { puan: 65, seviye: 'yuksek', nedenler: ['30 günde 1 ihtar', 'aynı cihazda 1 hesap daha', 'para çıkışı durdurulmuş'] };
const liste = { yonetici: false, acik_sayi: 2, kapali_sayi: 1, mali_sinir: { tek: 72, var: true, cift: 720 }, kayitlar: [
  { id: 7, kad: 'Cemdogan', ad_soyad: 'Cem Doğan', neden: 'Paket alımından sonra büyük hisse satışları ve hediyeler.', acilis: dk(90), acan: 'G-02', durum: 'acik',
    para: 21347, banka: 0, dondurulmus: false, kapali: false, acik_dosya: 1, risk, son_gorulme: dk(5), h24: { adet: 11, giris: 77086, cikis: 63785, son: dk(30) }, yeni_hareket: 3, kayit_sayi: 2 },
  { id: 8, kad: 'cok_uzun_kullanici_adi_olan_oyuncu', ad_soyad: 'Çok Uzun Ad Soyadı Olan Bir Oyuncu Adayı', neden: 'Yeni hesaba yüklü para.', acilis: dk(300), acan: 'Sen', durum: 'acik',
    para: 1250000, banka: 300000, dondurulmus: true, kapali: false, acik_dosya: 0, risk: null, h24: { adet: 0, giris: 0, cikis: 0 }, yeni_hareket: 0, kayit_sayi: 1 }] };
const detay = { id: 7, durum: 'acik', neden: 'Paket alımından sonra büyük hisse satışları ve hediyeler.', acilis: dk(90), acan: 'G-02', yonetici: false, mali_sinir: { tek: 72, var: true, cift: 720 },
  oyuncu: { kad: 'Cemdogan', ad_soyad: 'Cem Doğan', parti: 'DETP', olusturma: dk(15000), son_gorulme: dk(5), kapali: false, cuzdan: 21347, banka_vadesiz: 0, banka_toplam: 0, ozel_banka: 0, kredi_borc: 50310,
    dondurulmus: false, risk, bagli: ['barış24'], sirketler: [{ ad: 'Doğan Holding', sektor: 'teknoloji', kasa: 19265, rol: 'kurucu' }] },
  ozet7: { adet: 55, giris: 373925, cikis: 648107 },
  karsi_taraflar: [{ kad: 'ErgenekonYamtar', gonderdi: 0, aldi: 95000, adet: 1, bagli: false }, { kad: 'ege6644', gonderdi: 37000, aldi: 0, adet: 2, bagli: false }],
  dosyalar: [{ id: 301, tur_ad: 'Büyük para transferi', tutar: 400000, aciklama: 'Tek seferde büyük havale', durum: 'yeni', zaman: dk(100), taraf: 'kayit', karsi: 'ege6644' },
    { id: 250, tur_ad: 'Görevlinin açtığı dosya', aciklama: 'MASAK incelemesi #7 sırasında Oyun Yöneticisi G-02: Şüpheli aktarımlar için ihtar', durum: 'ihtar', zaman: dk(80), taraf: 'kayit', karar_not: 'Şüpheli aktarımlar' }],
  kayitlar: [{ tur: 'mesaj', metin: 'Hesabınızdaki son hareketler hakkında bilgi vermeniz rica olunur.', zaman: dk(60), yapan: 'G-02' }, { tur: 'ac', metin: 'Paket alımından sonra…', zaman: dk(90), yapan: 'G-02' }] };
const akis = { gun: 7, offset: 0, limit: 50, toplam: 65, tur: null, kayitlar: [
  { kaynak: 'cuzdan', tur: 'bagis', tutar: -25000, aciklama: 'ege6644 için bağış', zaman: dk(20), karsi: null },
  { kaynak: 'cuzdan', tur: 'sirket', tutar: 3422, aciklama: 'Doğan Holding günlük net kâr payı (02.12)', zaman: dk(27), karsi: null },
  { kaynak: 'banka', tur: 'kredi', tutar: 50310, aciklama: '47.800 TL kredi (geri odeme 50.310 TL, gunluk 1.677 TL x 30 gun)', zaman: dk(400), karsi: null },
  { kaynak: 'devir', tur: 'sirket_hisse', tutar: 95000, aciklama: 'Devretti (sattı): İlan Meydanı #1000089: Doğan Holding şirketinden %25 pay devri', zaman: dk(2900), karsi: 'ErgenekonYamtar' },
  { kaynak: 'banka', tur: 'kredi', tutar: 0, aciklama: 'Kredi kapandı', zaman: dk(401), karsi: null }] };
const masakListe = { yonetici: false, toplam: 1, offset: 0, limit: 30, endeks: 1, mali_sinir: { var: true, tek: 72, cift: 720 }, sayilar: { yeni: 1 }, tur_sayilar: { buyuk_havale: 1 },
  turler: { buyuk_havale: 'Büyük para transferi' }, ayar: { masak_servet_esik: 500000, masak_havale_esik: 250000, masak_devir_esik: 500000, parti_masak_esik: 100000 },
  kayitlar: [{ id: 301, tur: 'buyuk_havale', tur_ad: 'Büyük para transferi', kad: 'Cemdogan', karsi: 'ege6644', tutar: 400000, aciklama: 'Tek seferde büyük havale', zaman: dk(100), durum: 'yeni', para: 21347, banka: 0, karsi_para: 1000, risk },
    { id: 302, tur: 'buyuk_havale', tur_ad: 'Büyük para transferi', kad: 'Baskasi', tutar: 300000, aciklama: 'Havale', zaman: dk(110), durum: 'yeni', para: 5000, banka: 0, risk: null }] };
const R = {
  durum: { profil: { kad: 'CELAL', yonetici: false, il_id: 34, yetkiler: { yonetici: false, moderator: true, liste: ['kayit', 'ekonomi', 'mali_dondur'] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: { bildirim: 0, ozel: 0 } },
  masak_incele_liste: liste, masak_incele_detay: detay, masak_incele_akis: akis, masak_liste: masakListe,
  masak_incele_ac: { tamam: true, id: 9 }, masak_incele_mesaj: { tamam: true }, masak_incele_not: { tamam: true }, masak_incele_dondur: { tamam: true },
  masak_incele_karar: { tamam: true, masak_id: 400, durum: 'el_koyuldu', el_koyulan: 20000 }, masak_incele_kapat: { tamam: true }, masak_incele_durum: { id: null },
  oyuncu_kart: { kad: 'Baskasi', il_ad: 'İzmir', parti: { id: 1, kisa: 'MKP', renk: '#2B4FB8' }, makamlar: [], rozetler: [], gecmis: [], karneler: [], katilim: dk(20000), uyelik: dk(20000), kayit: dk(20000) }
};
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);if(fn==='masak_incele_liste'&&a&&a.p_durum==='kapali')return Object.assign({},__R.masak_incele_liste,{kayitlar:[Object.assign({},__R.masak_incele_liste.kayitlar[0],{durum:'kapali',kapanis:new Date().toISOString(),sonuc:'Temiz bulundu, kapatıldı.'})]});if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hatalarTum = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, deviceScaleFactor: 1 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(600);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; window.__son = []; });
    const ekran = async (ad, fn) => {
      if (fn) await p.evaluate(fn); await p.waitForTimeout(400);
      const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *')].filter(x => x.getBoundingClientRect().right > w + 1 && !x.closest('[style*="overflow-x:auto"],.segment')).slice(0, 3).map(x => x.className + '|' + x.tagName + '|' + (x.textContent || '').slice(0, 30)); });
      const kucuk = await p.evaluate(() => [...document.querySelectorAll('.modal input,.modal textarea,.modal select')].filter(x => parseFloat(getComputedStyle(x).fontSize) < 16).map(x => x.id));
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: true }); console.log(gen, ad, 'taşma:', JSON.stringify(tas), kucuk.length ? 'küçük yazı: ' + kucuk : '');
      if (tas.length) hatalarTum.push(gen + ' ' + ad + ' taşma ' + JSON.stringify(tas));
      if (kucuk.length) hatalarTum.push(gen + ' ' + ad + ' 16px altı giriş ' + kucuk);
    };
    const son = (fn) => p.evaluate((fn) => (window.__son || []).filter(x => x[0] === fn).pop(), fn);
    const yazi = () => p.evaluate(() => document.getElementById('icerik').innerText);
    // 1) Şüpheli işlemler: sekme sayısı, incelemedeki oyuncu işaretli, diğerinde "İncelemeye al"
    await ekran('1_masak', () => { GV.masakSekme = 'dosya'; GV.masakDurum = 'yeni'; ekranAc(masakEkrani); });
    let t = await yazi();
    assert.ok(t.includes('İncelemede (2)'), 'İncelemede sekmesi yok');
    assert.ok(t.includes('Cemdogan MASAK incelemesinde'), 'incelemedeki oyuncu işaretlenmedi');
    assert.ok(t.includes('İncelemeye al: Baskasi'), 'İncelemeye al düğmesi yok');
    assert.ok(t.includes('Dosyayı üstlen (30 dk)'), 'üstlen düğmesi adı');
    // 2) İncelemeye al penceresi
    await p.evaluate(() => document.querySelector('[data-gvinc="Baskasi"]').click());
    await ekran('2_incelemeye_al');
    await p.fill('#gvINeden', 'Kısa'); await p.click('#gvIOnay'); assert.equal(await son('masak_incele_ac'), undefined, 'kısa neden gitti');
    await p.fill('#gvINeden', 'Sık aralıklarla yeni hesaplara para gönderiyor.'); await p.click('#gvIOnay'); await p.waitForTimeout(400);
    assert.deepEqual((await son('masak_incele_ac'))[1], { p_kad: 'Baskasi', p_neden: 'Sık aralıklarla yeni hesaplara para gönderiyor.' });
    assert.equal((await son('masak_incele_detay'))[1].p_id, 9, 'açılan inceleme dosyası açılmadı');
    // 3) İncelemede sekmesi
    await ekran('3_incelemede', () => { GV.masakSekme = 'inceleme'; GV.incDurum = 'acik'; ekranAc(masakEkrani); });
    t = await yazi();
    assert.ok(t.includes('İncelemedeki oyuncular') && t.includes('3 yeni hareket') && t.includes('Para çıkışı durdurulmuş'), 'liste içeriği eksik');
    await ekran('4_kapanan', () => document.querySelector('[data-gvid="kapali"]').click());
    assert.ok((await yazi()).includes('Temiz bulundu'), 'kapanan sekmesi');
    // 4) İnceleme dosyası
    await ekran('5_dosya', () => ekranAc(() => masakIncelemeDosyasi(7)));
    t = await yazi();
    for (const s of ['Yaptıkları', 'MASAK dosyaları', 'Para alıp verdiği kişiler', 'Görevli kayıtları', 'Devretti (sattı)', 'ErgenekonYamtar', 'Oyuncuya mesaj', 'Paraya el koy', 'Para çıkışını durdur', 'barış24', 'Doğan Holding'])
      assert.ok(t.includes(s), 'dosyada yok: ' + s);
    if (gen === 1024) { const yan = await p.evaluate(() => getComputedStyle(document.querySelector('.gv-inc-izgara')).display); assert.equal(yan, 'grid', 'geniş ekranda yan yana değil'); }
    // süzgeç ve gün
    await p.evaluate(() => document.querySelector('[data-gvit="devir"]').click()); await p.waitForTimeout(250);
    assert.equal((await son('masak_incele_akis'))[1].p_tur, 'devir');
    await p.evaluate(() => document.querySelector('[data-gvig="30"]').click()); await p.waitForTimeout(250);
    assert.deepEqual((await son('masak_incele_akis'))[1], { p_id: 7, p_gun: 30, p_offset: 0, p_tur: 'devir' });
    await p.evaluate(() => document.getElementById('gvISonra').click()); await p.waitForTimeout(250);
    assert.equal((await son('masak_incele_akis'))[1].p_offset, 50);
    // mesaj
    await ekran('6_mesaj', () => document.getElementById('gvIMesaj').click());
    await p.fill('#gvIY', 'Son hisse satışlarınızın karşı tarafı hakkında bilgi veriniz.'); await p.click('#gvIYOnay'); await p.waitForTimeout(250);
    assert.deepEqual((await son('masak_incele_mesaj'))[1], { p_id: 7, p_metin: 'Son hisse satışlarınızın karşı tarafı hakkında bilgi veriniz.' });
    // not
    await p.evaluate(() => document.getElementById('gvINot').click()); await p.fill('#gvIY', 'Holding hisseleri izlenecek'); await p.click('#gvIYOnay'); await p.waitForTimeout(250);
    assert.equal((await son('masak_incele_not'))[1].p_metin, 'Holding hisseleri izlenecek');
    // durdur
    await ekran('7_durdur', () => document.getElementById('gvIDon').click());
    await p.fill('#gvIDN', 'İnceleme süresince para çıkışı durduruldu.'); await p.selectOption('#gvIDS', '48'); await p.click('#gvIDOnay'); await p.waitForTimeout(250);
    assert.deepEqual((await son('masak_incele_dondur'))[1], { p_id: 7, p_saat: 48, p_gerekce: 'İnceleme süresince para çıkışı durduruldu.' });
    // el koy
    await ekran('8_elkoy', () => document.getElementById('gvIElKoy').click());
    await p.fill('#gvIKT', '20000'); await p.fill('#gvIKN', 'Haksız kazanç tespit edildi.'); await p.click('#gvIKOnay'); await p.waitForTimeout(250);
    assert.deepEqual((await son('masak_incele_karar'))[1], { p_id: 7, p_karar: 'el_koy', p_tutar: 20000, p_not: 'Haksız kazanç tespit edildi.' });
    // ihtar
    await p.evaluate(() => document.getElementById('gvIIhtar').click()); await p.fill('#gvIKN', 'Kurallara aykırı aktarım.'); await p.click('#gvIKOnay'); await p.waitForTimeout(250);
    assert.deepEqual((await son('masak_incele_karar'))[1], { p_id: 7, p_karar: 'ihtar', p_tutar: null, p_not: 'Kurallara aykırı aktarım.' });
    // kapat
    await p.evaluate(() => document.getElementById('gvIKapat').click()); await p.fill('#gvIY', 'İnceleme tamamlandı, el konuldu.'); await p.click('#gvIYOnay'); await p.waitForTimeout(250);
    assert.equal((await son('masak_incele_kapat'))[1].p_sonuc, 'İnceleme tamamlandı, el konuldu.');
    // 5) oyuncu kartında MASAK düğmesi
    await p.evaluate(() => { __R.oyuncu_profil = null; });
    await p.evaluate(async () => { try { await oyuncuKart('Baskasi'); } catch (_) {} }); await p.waitForTimeout(400);
    const kartta = await p.evaluate(() => !!document.querySelector('.gv-kart-inc [data-gvkinc]'));
    console.log(gen, 'oyuncu kartında düğme:', kartta);
    assert.ok(kartta, 'oyuncu kartında MASAK düğmesi yok');
    await ekran('9_kart');
    await p.evaluate(() => document.querySelector('.gv-kart-inc [data-gvkinc]').click()); await p.waitForTimeout(200);
    assert.ok(await p.evaluate(() => !!document.getElementById('gvINeden')), 'karttan İncelemeye al penceresi açılmadı');
    await p.evaluate(() => modalKapat());
    if (hatalar.length) hatalarTum.push(gen + ' sayfa hatası: ' + hatalar.join(' | '));
    await p.close();
  }
  await b.close();
  if (hatalarTum.length) { console.error('HATA:\n' + hatalarTum.join('\n')); process.exit(1); }
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
