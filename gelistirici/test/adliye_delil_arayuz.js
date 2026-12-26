// Adliye delil dosyası arayüz testi (sahte RPC + sahte depo; 390 ve 320 px) — 20.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/adliye_delil_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/adliye_delil_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; W.__yuklenen = null;
  const iso = x => new Date(x).toISOString(); const t0 = Date.now();
  // 1x1 gri PNG (imzalı adres yerine)
  const PNG = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mN8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==';
  W.__deliller = [
    { id: 1, tur: 'mesaj', taraf: 'davaci', ekleyen: 'ben', aciklama: 'Genel sohbette bana hakaret etti.', zaman: iso(t0 - 36e5), benim: true, kaldirabilir: true,
      icerik: { yazan: 'karsitaraf', ad: 'Karşı Taraf', yer: 'Türkiye Meydanı', metin: 'Uzun bir hakaret metni burada yer alıyor; satır kırılması ve taşma olmaması gerekiyor çünkü mobil ekran dar.', zaman: iso(t0 - 72e5), duzenlendi: true } },
    { id: 2, tur: 'foto', taraf: 'davali', ekleyen: 'karsitaraf', aciklama: 'Ekran görüntüsü', zaman: iso(t0 - 18e5), benim: false, kaldirabilir: false, yol: '521/u/x.jpg', icerik: { boyut: 1000 } },
    { id: 3, tur: 'para', taraf: 'davaci', ekleyen: 'ben', aciklama: null, zaman: iso(t0 - 9e5), benim: true, kaldirabilir: true, icerik: { sahibi: 'ben', tutar: -250000, metin: 'karsitaraf kişisine havale', zaman: iso(t0 - 2e6) } }
  ];
  W.API_TEST = { oturum: async () => null, oturumDinle() {},
    realtimeClient: { storage: { from: () => ({
      createSignedUrl: async () => ({ data: { signedUrl: PNG }, error: null }),
      upload: async (yol, blob, o) => { W.__yuklenen = { yol, boyut: blob.size, tip: o.contentType }; return { data: { path: yol }, error: null }; }
    }) } },
    async rpc(fn, a) {
      W.__son.push([fn, a]); const t = Date.now();
      if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(t) };
      if (fn === 'adliye_durum') return { davalar: [{ id: 521, tur: 'hakaret', davaci: 'ben', davali: 'karsitaraf', durum: 'acik', iddia: 'Genel sohbette hakaret.', delil: '', acilis: iso(t - 864e5), savunma_son: iso(t + 864e5), davacimiyim: true }], partiler: [], hakim_miyim: false, cb_miyim: false };
      if (fn === 'adliye_detay') return { beyanlar: [], yorumlar: [], ilgililer: [], ilgili_miyim: false };
      if (fn === 'adliye_delil_liste') return W.__gorebilir === false ? { gorebilir: false, sayi: 3 } :
        { gorebilir: true, taraf: 'davaci', ekleyebilir: true, yonetim: false, foto_acik: true, foto_limit: 5, kayit_limit: 10, foto_bayt: 2097152,
          benim_foto: W.__deliller.filter(x => x.tur === 'foto' && x.benim).length, benim_kayit: W.__deliller.filter(x => x.tur !== 'foto' && x.benim).length, deliller: W.__deliller };
      if (fn === 'adliye_delil_davalarim') return [{ id: 521, tur: 'hakaret', taraf: 'davaci', davaci: 'ben', davali: 'karsitaraf', durum: 'acik' }];
      if (fn === 'adliye_delil_para_hareketlerim') return [{ id: 99, tutar: -5000, tur: 'transfer', aciklama: 'x kişisine', zaman: iso(t) }];
      if (fn === 'adliye_delil_kayit_ekle') { W.__deliller.push({ id: 10 + W.__deliller.length, tur: a.p_tur, taraf: 'davaci', ekleyen: 'ben', benim: true, kaldirabilir: true, zaman: iso(t), icerik: { yazan: 'x', metin: 'eklendi', zaman: iso(t) } }); return { tamam: true, id: 9, dava: a.p_dava }; }
      if (fn === 'adliye_delil_foto_hazirla') return { id: 77, yol: '521/ben/abc.jpg', kova: 'adliye-delil', foto_bayt: 2097152 };
      if (fn === 'adliye_delil_foto_onayla') { W.__deliller.push({ id: 77, tur: 'foto', taraf: 'davaci', ekleyen: 'ben', benim: true, kaldirabilir: true, zaman: iso(t), yol: '521/ben/abc.jpg', aciklama: a.p_aciklama }); return { tamam: true, id: 77 }; }
      if (fn === 'adliye_delil_bildir') return { tamam: true, id: 5 };
      if (fn === 'destek_ek_taleplerim') return [{ id: 2873, konu: 'sikayet', hedef: 'karsitaraf', durum: 'yeni', ozet: 'Bana sohbette hakaret etti' }];
      if (fn === 'destek_ek_kayit_ekle') return { tamam: true, id: 1, talep: a.p_talep };
      if (fn === 'yonetime_yaz_bilgi') return { konular: [{ kod: 'sikayet', ad: 'Oyuncu şikâyeti', aciklama: 'x' }], talepler: [{ id: 2873, konu_ad: 'Oyuncu şikâyeti', durum: 'yeni', zaman: iso(t), son_hareket: iso(t), metin: 'Bana sohbette hakaret etti', gorevli_ad: null, mesajlar: [{ gorevli: false, metin: '📎 Delil eklendi: sohbet mesajı (karsitaraf)', zaman: iso(t) }] }] };
      if (fn === 'destek_ek_liste') return { gorebilir: true, yonetim: false, ekleyebilir: true, foto_acik: true, foto_limit: 5, kayit_limit: 10, foto_bayt: 2097152, benim_foto: 0, benim_kayit: 1,
        deliller: [{ id: 1, tur: 'mesaj', ekleyen: 'ben', benim: true, kaldirabilir: true, zaman: iso(t), icerik: { yazan: 'karsitaraf', yer: 'Türkiye Meydanı', metin: 'Hakaret içeren mesaj', zaman: iso(t) } }] };
      return null;
    } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1500 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); });
    await p.waitForTimeout(1500); await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); });
    await p.evaluate(() => ekranAc(() => adliyeDosya(521)));
    await p.waitForSelector('#adlDelilKart [data-dl-foto] img', { timeout: 15000 });
    const sira = await p.evaluate(() => { const k = document.querySelectorAll('#icerik > .kart'); return [k[0] && k[0].id, k[1] && k[1].id]; });
    assert.equal(sira[1], 'adlDelilKart', gen + ': delil kartı iddia kartının altında değil');
    const tasma = await p.evaluate(() => { const k = document.getElementById('adlDelilKart'); return k.scrollWidth > k.clientWidth + 1 || document.documentElement.scrollWidth > innerWidth + 1; });
    assert.equal(tasma, false, gen + ': kart taşıyor');
    { const g = p.locator('button[onclick^="adlGeriCek"]'); assert.equal(await g.count(), 1); await g.scrollIntoViewIfNeeded(); await p.waitForTimeout(900); await p.screenshot({ path: path.join(klasor, gen + '_0_geri_cek.png') });
      await g.click(); await p.waitForSelector('#evet'); await p.click('#evet'); await p.waitForTimeout(400);
      assert.ok(await p.evaluate(() => __son.some(x => x[0] === 'adliye_dava_geri_cek' && x[1].p_dava === 521)), 'geri çekme çağrılmadı');
      await p.waitForSelector('#adlDelilKart [data-dl-foto] img', { timeout: 15000 }); }
    const k = await p.$('#adlDelilKart'); await k.screenshot({ path: path.join(klasor, gen + '_1_kart.png') });
    assert.ok(await p.$('#adlDelilKart [data-dl-fotoekle]'), 'fotoğraf düğmesi yok');
    // para hareketi ekle
    await p.click('#adlDelilKart [data-dl-para]'); await p.waitForSelector('[data-dl-h="99"]');
    await p.screenshot({ path: path.join(klasor, gen + '_2_para.png') });
    await p.click('[data-dl-h="99"]'); await p.waitForTimeout(800);
    assert.ok(await p.evaluate(() => window.__son.some(x => x[0] === 'adliye_delil_kayit_ekle' && x[1].p_tur === 'para' && x[1].p_kaynak === 99)));
    // fotoğraf: dosya seçiciye 1200x2600 PNG ver → JPEG küçültülüp yüklenmeli
    await p.waitForSelector('#adlDelilKart [data-dl-fotoekle]');
    const png = await p.evaluate(() => { const c = document.createElement('canvas'); c.width = 1200; c.height = 2600; const x = c.getContext('2d'); x.fillStyle = '#346'; x.fillRect(0, 0, 1200, 2600); x.fillStyle = '#fff'; x.font = '80px sans-serif'; x.fillText('EKRAN GÖRÜNTÜSÜ', 60, 400); return c.toDataURL('image/png').split(',')[1]; });
    const [fc] = await Promise.all([p.waitForEvent('filechooser'), p.click('#adlDelilKart [data-dl-fotoekle]')]);
    await fc.setFiles({ name: 'ekran.png', mimeType: 'image/png', buffer: Buffer.from(png, 'base64') });
    await p.waitForSelector('#adlDlGonder'); await p.fill('#adlDlFAc', 'Hakaret mesajının ekran görüntüsü');
    await p.screenshot({ path: path.join(klasor, gen + '_3_foto_onizle.png') });
    await p.click('#adlDlGonder'); await p.waitForTimeout(1200);
    const y = await p.evaluate(() => window.__yuklenen);
    assert.ok(y && y.yol === '521/ben/abc.jpg' && y.tip === 'image/jpeg' && y.boyut < 2097152, 'yükleme hatalı: ' + JSON.stringify(y));
    assert.ok(await p.evaluate(() => window.__son.some(x => x[0] === 'adliye_delil_foto_onayla' && x[1].p_aciklama === 'Hakaret mesajının ekran görüntüsü')));
    // bildir
    await p.waitForSelector('[data-dl-bildir="2"]'); await p.click('[data-dl-bildir="2"]'); await p.waitForSelector('[data-dl-n]');
    await p.click('[data-dl-n]'); await p.waitForTimeout(500);
    assert.ok(await p.evaluate(() => window.__son.some(x => x[0] === 'adliye_delil_bildir' && x[1].p_id === 2)));
    // sohbet/Kürsü'den ekleme penceresi
    await p.evaluate(() => window.adliyeDelilEkleSec({ tur: 'mesaj', id: 514259, kanal: 'genel', onizle: 'karsitaraf: Hakaret içeren mesaj' }));
    await p.waitForSelector('[data-dl-hedef="talep"][data-dl-id="2873"]'); await p.screenshot({ path: path.join(klasor, gen + '_4_sohbetten.png') });
    assert.ok(await p.$('[data-dl-yeni]'), 'yeni talep düğmesi yok');
    await p.click('[data-dl-hedef="dava"][data-dl-id="521"]'); await p.waitForTimeout(600);
    assert.ok(await p.evaluate(() => window.__son.some(x => x[0] === 'adliye_delil_kayit_ekle' && x[1].p_tur === 'mesaj' && x[1].p_kanal === 'genel' && x[1].p_dava === 521)));
    assert.equal(await p.evaluate(() => window.adliyeDelilVarMi()), true);
    // yönetime gönder
    await p.evaluate(() => window.adliyeDelilEkleSec({ tur: 'kursu', id: 55, kad: 'karsitaraf', onizle: 'karsitaraf: gönderi' }));
    await p.waitForSelector('[data-dl-hedef="talep"]'); await p.click('[data-dl-hedef="talep"]'); await p.waitForTimeout(600);
    assert.ok(await p.evaluate(() => window.__son.some(x => x[0] === 'destek_ek_kayit_ekle' && x[1].p_talep === 2873 && x[1].p_tur === 'kursu')));
    // talep sohbetinde delil paneli
    await p.evaluate(() => window.yonetimeYazTalep(2873));
    await p.waitForSelector('#yyEkKok [data-dl-fotoekle]', { timeout: 8000 });
    await (await p.$('#yyEkKok')).screenshot({ path: path.join(klasor, gen + '_5_talep.png') });
    // taraf olmayan: yalnız sayı
    await p.evaluate(() => { window.__gorebilir = false; ekranAc(() => adliyeDosya(521)); });
    await p.waitForFunction(() => { const k = document.getElementById('adlDelilKart'); return k && /3 delil sunuldu/.test(k.textContent); }, null, { timeout: 8000 });
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.log('Sayfa hataları:\n' + kotu.join('\n')); }
  console.log('adliye_delil_arayuz TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
