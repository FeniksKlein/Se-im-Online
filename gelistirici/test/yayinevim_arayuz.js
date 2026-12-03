// Kitaplar › Yayınevim sekmesi + Yeni Ekonomi kitap süzgeçleri arayüz testi (sahte RPC; 320, 390, 1024 px) — 03.12.2026 (Destek #759)
// Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/yayinevim_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/yayinevim_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const kitaplar = [];
for (let i = 1; i <= 240; i++) kitaplar.push({ id: i, yayinevi: i % 3 === 0 ? 5 : (i % 3 === 1 ? 9 : 12), yayinevi_ad: i % 3 === 0 ? 'Feniks Yayınları' : (i % 3 === 1 ? 'Başka Yayınevi' : 'İkinci Yayınevim'),
  yazar: 'Yazar ' + i, baslik: 'Kitap Başlığı Numara ' + i, tur: 'Roman', ozet: 'Özet', fiyat: 300 + i, durum: 'yayinda', stok: i % 7 === 0 ? 0 : (i % 5 === 0 ? 4 : 40 + i), satilan: i * 3 });
kitaplar.push({ id: 900, yayinevi: 5, yayinevi_ad: 'Feniks Yayınları', yazar: 'Yeni Yazar', baslik: 'Bekleyen Dosya', fiyat: 400, durum: 'teklif', stok: 0, satilan: 0, gonderim: new Date().toISOString() });
const panel = { kitaplar, benim_yayinevleri: [5, 12], yayinevleri: [{ id: 5, ad: 'Feniks Yayınları', sahip: 'Ben' }, { id: 9, ad: 'Başka Yayınevi', sahip: 'O' }, { id: 12, ad: 'İkinci Yayınevim', sahip: 'Ben' }], inceleme_saat: 72, sirketler: [] };
const R = { durum: { profil: { kad: 'Vicyo', yonetici: false, il_id: 34, yetkiler: {}, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: { bildirim: 0, ozel: 0 } },
  uc_kitap_panel: panel, kitap_rekabet: null, uc_kitap_islem: { baski: 100, gider: 12000, fiyat: 300 } };
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hatalarTum = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, deviceScaleFactor: 1 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(600);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; window.__son = []; try { sessionStorage.clear(); } catch (_) {} });
    const ekran = async (ad, fn) => {
      if (fn) await p.evaluate(fn); await p.waitForTimeout(400);
      const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *')].filter(x => x.getBoundingClientRect().right > w + 1 && !x.closest('[style*="overflow-x:auto"],.segment,.kt-yvs-sec,.kt-raf')).slice(0, 3).map(x => x.className + '|' + x.tagName + '|' + (x.textContent || '').slice(0, 30)); });
      const kucuk = await p.evaluate(() => [...document.querySelectorAll('.modal input')].filter(x => parseFloat(getComputedStyle(x).fontSize) < 16).map(x => x.id));
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: false }); console.log(gen, ad, 'taşma:', JSON.stringify(tas), kucuk.length ? 'küçük yazı: ' + kucuk : '');
      if (tas.length) hatalarTum.push(gen + ' ' + ad + ' taşma ' + JSON.stringify(tas));
      if (kucuk.length) hatalarTum.push(gen + ' ' + ad + ' 16px altı giriş ' + kucuk);
    };
    const son = (fn) => p.evaluate((fn) => (window.__son || []).filter(x => x[0] === fn).pop(), fn);
    const yazi = () => p.evaluate(() => document.getElementById('icerik').innerText);
    // 1) Sekme yalnız yayınevi yöneticisine görünür, stoğu biten sayısı rozette
    await ekran('1_vitrin', () => soKitapVitriniAc());
    let t = await yazi(); assert.ok(await p.evaluate(() => [...document.querySelectorAll('.kt-segment button')].some(x => x.textContent.startsWith('Yayınevim'))), 'Yayınevim sekmesi yok');
    // 2) Yayınevim: stoğu bitenler süzgeci
    await ekran('2_biten', () => soKitapYayinevimAc('bitti'));
    t = await yazi();
    const satir = await p.evaluate(() => [...document.querySelectorAll('#soYvListe [data-kt-yv]')].map(x => x.getAttribute('data-kt-yv')));
    const beklenenBiten = kitaplar.filter(k => k.durum === 'yayinda' && [5, 12].includes(k.yayinevi) && k.stok <= 0).length;
    assert.equal(satir.length, beklenenBiten, 'biten sayısı');
    assert.ok(t.includes('Karar bekleyen 1 dosya'), 'bekleyen dosya afişi');
    assert.ok(!t.includes('Başka Yayınevi ·'), 'başka yayınevi kitabı karıştı');
    // 3) Tümü + arama + yayınevi seçimi
    await p.click('.kt-yvs-ozet button:nth-child(3)'); await p.waitForTimeout(200);
    const tum = await p.evaluate(() => document.querySelectorAll('#soYvListe [data-kt-yv]').length);
    assert.equal(tum, kitaplar.filter(k => k.durum === 'yayinda' && [5, 12].includes(k.yayinevi)).length, 'tümü sayısı');
    const ilkStok = await p.evaluate(() => document.querySelector('#soYvListe .kt-yvs-stok').textContent);
    assert.equal(ilkStok, 'Stok bitti', 'stoğa göre sıralanmadı');
    await p.fill('#soYvAra', 'numara 12'); await p.waitForTimeout(150);
    const gorunen = await p.evaluate(() => [...document.querySelectorAll('#soYvListe [data-kt-yv]')].filter(x => !x.hidden).length);
    assert.ok(gorunen >= 1 && gorunen < 20, 'arama süzmedi: ' + gorunen);
    await p.fill('#soYvAra', ''); await p.click('.kt-yvs-ozet button:nth-child(3)'); await p.waitForTimeout(200); await p.click('.kt-yvs-sec button[onclick="soYvYayinevi(5)"]'); await p.waitForTimeout(300);
    const yalniz5 = await p.evaluate(() => document.querySelectorAll('#soYvListe [data-kt-yv]').length);
    assert.equal(yalniz5, kitaplar.filter(k => k.durum === 'yayinda' && k.yayinevi === 5).length, 'yayınevi seçimi');
    await ekran('3_tumu');
    // 4) Yeni baskı penceresi
    await ekran('4_baski', () => soYvBaski(21));
    await p.click('[data-adet="100"]'); await p.waitForTimeout(100);
    const gider = await p.evaluate(() => document.getElementById('ktYvGider').innerText);
    assert.ok(gider.includes(Math.round(100 * 321 * .4).toLocaleString('tr-TR')), 'gider hesabı: ' + gider);
    await p.fill('#ktYvAdet', '5'); await p.waitForTimeout(80);
    assert.ok(await p.evaluate(() => document.getElementById('ktYvGonder').disabled), 'geçersiz adet açık kaldı');
    await p.fill('#ktYvAdet', '100'); await p.click('#ktYvGonder'); await p.waitForTimeout(500);
    assert.deepEqual((await son('uc_kitap_islem'))[1], { p_islem: 'yenibaski', p_id: 21, p_veri: { adet: 100 } });
    // 5) Yetkisiz kitapta baskı yok
    await p.evaluate(() => { window.__son = []; soYvBaski(1); }); await p.waitForTimeout(200);
    assert.equal(await p.evaluate(() => !!document.getElementById('ktYvAdet')), false, 'başka yayınevinin kitabına baskı penceresi açıldı');
    // 6) Yeni Ekonomi › Kitap ve yayınevi: süzgeçler
    await ekran('5_uc', () => ucYeniAc('kitap'));
    t = await yazi();
    assert.ok(t.includes('Yayınevim (') && t.includes('Stoğu biten (') && t.includes('Tümü ('), 'süzgeç düğmeleri yok');
    const ucKart = await p.evaluate(() => document.querySelectorAll('#icerik .kart').length);
    assert.ok(ucKart < 200, 'varsayılan süzgeç tüm kitapları gösteriyor: ' + ucKart);
    await p.click('text=Stoğu biten ('); await ekran('6_uc_stok');
    t = await yazi(); assert.ok(!t.includes('Kitap Başlığı Numara 1\n'), 'stok süzgeci');
    // 7) Yöneticisi olmayan oyuncu: sekme yok
    await p.evaluate(() => { __R.uc_kitap_panel.benim_yayinevleri = []; });
    await ekran('7_okur', () => soKitapVitriniAc());
    assert.ok(!(await p.evaluate(() => [...document.querySelectorAll('.kt-segment button')].some(x => x.textContent.startsWith('Yayınevim')))), 'yönetici olmayana sekme göründü');
    await p.evaluate(() => { __R.uc_kitap_panel.benim_yayinevleri = [5, 12]; });
    if (hatalar.length) hatalarTum.push(gen + ' sayfa hatası: ' + hatalar.join(' | '));
    await p.close();
  }
  await b.close();
  if (hatalarTum.length) { console.error('HATA\n' + hatalarTum.join('\n')); process.exit(1); }
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
