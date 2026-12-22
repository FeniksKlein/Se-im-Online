// Siyasi Pusula arayüz testi (sahte RPC; 390 ve 320 px) — 22.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/pusula_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/pusula_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; W.__cevap = null; W.__gec = 0;
  const iso = x => new Date(x).toISOString();
  const SORU = [['e', 'Asgari ücreti kim belirlemeli?', ['Devlet yüksek tutmalı', 'İşçi ve işveren masada anlaşmalı', 'Piyasa belirlemeli']],
    ['e', 'Zarar eden kamu fabrikası ne olmalı?', ['Devlette kalsın, işler korunsun', 'Özel sektörle ortaklık kurulsun', 'Özelleştirilsin']],
    ['t', 'Belediyelerin yetkisi nasıl olmalı?', ['Daha çok yetki yerele verilsin', 'Şimdiki denge iyi', 'Güçlü merkez şart']],
    ['t', 'Senin için hangisi önce gelir?', ['Bireysel özgürlükler', 'İkisi dengede olmalı', 'Gelenek ve toplumsal düzen']],
    ['t', 'Dış politikada öncelik ne olmalı?', ['Uluslararası iş birliği', 'Dengeli siyaset', 'Önce millî çıkar']]].map(x => ({ eksen: x[0], soru: x[1], siklar: x[2] }));
  function pusula() {
    const c = W.__cevap; let sonuc = null;
    if (c) sonuc = { kod: 'ulusalci_sol', ad: 'Ulusalcı sol', aciklama: 'Güçlü devlet ve millî ekonomi senin önceliğin.', eko: -2, toplum: 3, zaman: iso(Date.now()),
      partiler: [{ id: 36, ad: 'Hürriyet ve Cumhuriyet Partisi', kisa: 'HÜR', renk: '#ab0000', amblem: 'a_ucok', uyum: 75 }, { id: 26, ad: 'Jön Parti', kisa: 'JÖN', renk: '#5e35b1', amblem: 'a_ucok', uyum: 70 },
        { id: 28, ad: 'Birlik ve Kalkınma Partisi Uzun Adlı Deneme', kisa: 'BKP', renk: '#7cb342', amblem: 'a_ucok', uyum: 67 }] };
    return { var: true, cozdu: !!c, sonuc, goster: !c && !W.__gec, partili: false, sorular: SORU };
  }
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]); const t = Date.now();
    if (fn === 'durum') return { profil: { kad: 'yeni_oyuncu', ad_soyad: 'Deniz Yılmaz', il_id: 34, il_ad: 'İstanbul', olusturma: iso(t - 36e5), rehber: { karsilama: iso(t - 6e4) }, yetkiler: { liste: [] }, cuzdan: { para: 20000 }, makamlar: [], bildirim_ayar: {} }, okunmamis: {}, takvim: [], simdi: iso(t) };
    if (fn === 'pusula_durum') return pusula();
    if (fn === 'pusula_gec') { W.__gec++; return { tamam: true }; }
    if (fn === 'pusula_kaydet') { if (!Array.isArray(a.p_cevaplar) || a.p_cevaplar.length !== 5) throw new Error('Bütün soruları cevapla.'); W.__cevap = a.p_cevaplar; return pusula(); }
    if (fn === 'genel_anket_durum' || fn === 'yilin_enleri_durum') return { var: false, simdi: iso(t) };
    throw new Error('test: ' + fn);
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 900 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); sekmeAc('gundem'); });
    await p.waitForTimeout(2500); await p.evaluate(() => { if (document.getElementById('modal') && !document.getElementById('spKok')) modalKapat(); const r = document.getElementById('rhKatman'); if (r) r.remove(); });
    // yeni oyuncuya kendiliğinden açılır (bir kez; açılır açılmaz pusula_gec işaretlenir)
    await p.waitForSelector('#spKok .sp-giris', { timeout: 30000 });
    await p.screenshot({ path: path.join(klasor, gen + '_1_giris.png') });
    await p.waitForFunction(() => window.__gec === 1, null, { timeout: 5000 });
    await p.click('#spKok [data-sp="basla"]');
    for (let i = 0; i < 5; i++) {
      await p.waitForFunction(n => (document.querySelector('#spKok .sp-ust span') || {}).textContent === 'Soru ' + n + ' / 5', i + 1, { timeout: 5000 });
      if (i === 0) await p.screenshot({ path: path.join(klasor, gen + '_2_soru.png') });
      const kucuk = await p.evaluate(() => [...document.querySelectorAll('#spKok .sp-sik')].some(x => x.getBoundingClientRect().height < 48));
      assert.equal(kucuk, false, gen + ': şık düğmesi 48 px altında');
      if (i === 2) { await p.click('#spKok [data-sp="geri"]'); await p.waitForFunction(() => document.querySelector('#spKok .sp-ust span').textContent === 'Soru 2 / 5'); await p.click('#spKok [data-sp-sik="0"]'); await p.waitForFunction(() => document.querySelector('#spKok .sp-ust span').textContent === 'Soru 3 / 5'); }
      await p.click('#spKok [data-sp-sik="' + (i < 2 ? 0 : 2) + '"]');
    }
    await p.waitForSelector('#spKok .sp-cizgi', { timeout: 5000 });
    await p.waitForTimeout(300);
    await p.screenshot({ path: path.join(klasor, gen + '_3_sonuc.png'), fullPage: true });
    assert.deepEqual(await p.evaluate(() => window.__cevap), [0, 0, 2, 2, 2]);
    assert.equal(await p.evaluate(() => document.querySelectorAll('#spKok .sp-parti').length), 3);
    const tasma = await p.evaluate(() => { const m = document.querySelector('#modal .modal'); return m.scrollWidth > m.clientWidth + 1 || [...m.querySelectorAll('*')].some(x => x.getBoundingClientRect().right > m.getBoundingClientRect().right + 1); });
    assert.equal(tasma, false, gen + ': sonuç kartı taşıyor');
    assert.equal(await p.evaluate(() => /https?:|\.io|\.com|www\./i.test(document.getElementById('spKok').textContent)), false, gen + ': kartta web adresi var');
    // yeniden çöz → 1. soru; kapat
    await p.click('#spKok [data-sp="yeniden"]');
    await p.waitForFunction(() => document.querySelector('#spKok .sp-ust span').textContent === 'Soru 1 / 5');
    await p.evaluate(() => modalKapat());
    // elle açılış: çözmüş oyuncuya doğrudan sonuç
    await p.evaluate(() => siyasiPusulaAc());
    await p.waitForSelector('#spKok .sp-cizgi', { timeout: 5000 });
    await p.evaluate(() => modalKapat());
    // aynı oturumda kendiliğinden ikinci kez açılmaz
    await p.waitForTimeout(5000);
    assert.equal(await p.evaluate(() => !!document.getElementById('spKok')), false, gen + ': pencere ikinci kez açıldı');
    assert.equal(await p.evaluate(() => window.__gec), 1);
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.log('Sayfa hataları:\n' + kotu.join('\n')); }
  console.log('pusula_arayuz TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
