// Kitaplar › Yayınevim: yönetici doğrudan Yayınevim'de açılır, kasa satırı, Toplu baskı (sahte RPC; 320, 390, 1024 px) — 03.12.2026 (Destek #1026)
// Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/toplu_baski_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/toplu_baski_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const kitaplar = [];
for (let i = 1; i <= 240; i++) kitaplar.push({ id: i, yayinevi: i % 3 === 0 ? 5 : (i % 3 === 1 ? 9 : 12), yayinevi_ad: i % 3 === 0 ? 'Feniks Yayınları' : (i % 3 === 1 ? 'Başka Yayınevi' : 'İkinci Yayınevim'),
  yazar: 'Yazar ' + i, baslik: 'Kitap Başlığı Numara ' + i, tur: 'Roman', ozet: 'Özet', fiyat: i === 42 ? 0 : 300, durum: 'yayinda', stok: i % 4 === 0 ? 0 : (i % 5 === 0 ? 4 : 40 + i), satilan: i * 3 });
// 5: kasa bol; 12: kasa yalnız 2 baskıya (50 × 300 × 0,4 = 6.000 ₺) yeter
const panel = { kitaplar, benim_yayinevleri: [5, 12], inceleme_saat: 72, sirketler: [],
  yayinevleri: [{ id: 5, ad: 'Feniks Yayınları', sahip: 'Ben', kasa: 5e6 }, { id: 9, ad: 'Başka Yayınevi', sahip: 'O', kasa: null }, { id: 12, ad: 'İkinci Yayınevim', sahip: 'Ben', kasa: 12500 }] };
const R = { durum: { profil: { kad: 'Vicyo', yonetici: false, il_id: 34, yetkiler: {}, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: { bildirim: 0, ozel: 0 } },
  uc_kitap_panel: panel, kitap_rekabet: null };
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.__kasa={5:5e6,12:12500};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push([fn,a]);
 if(fn==='uc_kitap_islem'){const k=__R.uc_kitap_panel.kitaplar.find(x=>x.id===a.p_id);const g=Math.round(a.p_veri.adet*k.fiyat*.4);
  if(![5,12].includes(k.yayinevi))throw new Error('yetki yok');if(__kasa[k.yayinevi]<g)throw new Error('Baskı gideri için kasa yetersiz');
  __kasa[k.yayinevi]-=g;k.stok+=a.p_veri.adet;__R.uc_kitap_panel.yayinevleri.forEach(y=>{if(y.id in __kasa)y.kasa=__kasa[y.id]});return {baski:a.p_veri.adet,gider:g};}
 if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hatalarTum = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, deviceScaleFactor: 1 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(600);
    await p.evaluate((k) => { API = window.API_TEST; D.durum = __R.durum; window.__son = []; __R.uc_kitap_panel.kitaplar = JSON.parse(k); __R.uc_kitap_panel.yayinevleri[0].kasa = 5e6; __R.uc_kitap_panel.yayinevleri[2].kasa = 12500; window.__kasa = { 5: 5e6, 12: 12500 }; try { sessionStorage.clear(); } catch (_) {} }, JSON.stringify(kitaplar));
    const ekran = async (ad, fn) => {
      if (fn) await p.evaluate(fn); await p.waitForTimeout(400);
      const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *')].filter(x => x.getBoundingClientRect().right > w + 1 && !x.closest('[style*="overflow-x:auto"],.segment,.kt-yvs-sec,.kt-raf')).slice(0, 3).map(x => x.className + '|' + x.tagName + '|' + (x.textContent || '').slice(0, 30)); });
      const kucuk = await p.evaluate(() => [...document.querySelectorAll('.modal input')].filter(x => parseFloat(getComputedStyle(x).fontSize) < 16).map(x => x.id));
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: false }); console.log(gen, ad, 'taşma:', JSON.stringify(tas), kucuk.length ? 'küçük yazı: ' + kucuk : '');
      if (tas.length) hatalarTum.push(gen + ' ' + ad + ' taşma ' + JSON.stringify(tas));
      if (kucuk.length) hatalarTum.push(gen + ' ' + ad + ' 16px altı giriş ' + kucuk);
    };
    const yazi = () => p.evaluate(() => document.getElementById('icerik').innerText);
    // 1) Yönetici ekranı ilk açışta Yayınevim'de başlar; kasa ve toplu baskı kartı görünür
    await ekran('1_acilis', () => soKitapVitriniAc());
    let t = await yazi();
    assert.ok(await p.evaluate(() => document.querySelector('.kt-segment button.aktif').textContent.startsWith('Yayınevim')), 'Yayınevim sekmesinde açılmadı');
    assert.ok(t.includes('kasası') && t.includes('5.000.000'), 'kasa satırı yok');
    assert.ok(t.includes('Toplu baskı'), 'toplu baskı kartı yok');
    // 2) Toplu baskı penceresi: yalnız bitenler, 50 adet, kasa uyarısı (12'nin kasası yetmiyor), fiyatsız kitap atlanır
    await ekran('2_toplu', () => soYvToplu());
    const biten5 = kitaplar.filter(k => k.yayinevi === 5 && k.stok <= 0).length, biten12 = kitaplar.filter(k => k.yayinevi === 12 && k.stok <= 0 && k.fiyat >= 100).length;
    let h = await p.evaluate(() => document.getElementById('ktTopHesap').innerText);
    assert.ok(h.includes('Kasa hepsine yetmiyor'), 'kasa uyarısı yok: ' + h);
    assert.ok(h.includes((biten5).toLocaleString('tr-TR') + ' kitap'), 'feniks sayısı: ' + h);
    await p.click('#ktTopKapsam button[data-k="az"]'); await p.waitForTimeout(80);
    await p.click('#ktTopHizli button[data-adet="10"]'); await p.waitForTimeout(80);
    await p.fill('#ktTopAdet', '500'); await p.waitForTimeout(80);
    assert.ok(await p.evaluate(() => document.getElementById('ktTopGonder').disabled), 'geçersiz adet açık kaldı');
    await p.click('#ktTopKapsam button[data-k="bitti"]'); await p.fill('#ktTopAdet', '50'); await p.waitForTimeout(80);
    await ekran('3_toplu_hazir');
    await p.evaluate(() => { window.__son = []; });
    await p.click('#ktTopGonder');
    await p.waitForFunction(() => !document.getElementById('ktTopAdet'), null, { timeout: 30000 }); await p.waitForTimeout(500);
    const cagri = await p.evaluate(() => (window.__son || []).filter(x => x[0] === 'uc_kitap_islem').map(x => x[1]));
    assert.ok(cagri.every(c => c.p_islem === 'yenibaski' && c.p_veri.adet === 50), 'çağrı biçimi');
    assert.ok(!cagri.some(c => c.p_id === 42), 'fiyatsız kitaba baskı denendi');
    const yv12 = cagri.filter(c => kitaplar.find(k => k.id === c.p_id).yayinevi === 12).length;
    assert.equal(yv12, 2, 'kasa biten yayınevine fazladan çağrı: ' + yv12);
    assert.equal(cagri.length - yv12, biten5, 'feniks kitaplarının hepsi basılmadı');
    // Kasa yetmeyen yayınevinde en çok satanlar önce basıldı
    const s12 = cagri.filter(c => kitaplar.find(k => k.id === c.p_id).yayinevi === 12).map(c => c.p_id);
    const enCok = kitaplar.filter(k => k.yayinevi === 12 && k.stok <= 0 && k.fiyat >= 100).sort((a, b) => b.satilan - a.satilan).slice(0, 2).map(k => k.id);
    assert.deepEqual(s12, enCok, 'sıra en çok satandan değil');
    await ekran('4_sonra');
    t = await yazi();
    const kalanBiten = await p.evaluate(() => document.querySelector('.kt-yvs-ozet .bitti b').textContent);
    assert.equal(kalanBiten, String(biten12 - 2 + (kitaplar.filter(k => k.yayinevi === 12 && k.stok <= 0 && k.fiyat < 100).length)), 'kalan biten sayısı');
    // 3) Okur (yönetici değil): Vitrin'de açılır, toplu baskı yok
    await p.evaluate(() => { __R.uc_kitap_panel.benim_yayinevleri = []; try { sessionStorage.clear(); } catch (_) {} });
    await ekran('5_okur', () => soKitapVitriniAc());
    assert.ok(!(await p.evaluate(() => [...document.querySelectorAll('.kt-segment button')].some(x => x.textContent.startsWith('Yayınevim')))), 'okura Yayınevim göründü');
    await p.evaluate(() => { __R.uc_kitap_panel.benim_yayinevleri = [5, 12]; });
    if (hatalar.length) hatalarTum.push(gen + ' sayfa hatası: ' + hatalar.join(' | '));
    await p.close();
  }
  await b.close();
  if (hatalarTum.length) { console.error('HATA\n' + hatalarTum.join('\n')); process.exit(1); }
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
