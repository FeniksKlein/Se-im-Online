// Bildirim düğmesi doğru yere gider (#3371) + mağaza karnesinde etkisiz ayarlar gizli (#3329) — 23.12.2026
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
(async () => {
  const b = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 800 } }); const hata = []; p.on('pageerror', e => hata.push(e.message));
    await p.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test' || u.pathname !== '/index.html') return r.abort(); r.fulfill({ contentType: 'text/html', body: fs.readFileSync(path.join(__dirname, '../dist/index.html')) }); });
    await p.goto('http://oyun.test/index.html'); await p.waitForFunction(() => typeof bmKategori === 'function' && typeof sirketKarnesiAc === 'function');
    const rota = m => p.evaluate(x => bmKategori(x).rota, m);
    for (const [m, r] of [
      ['🏭 KORGAN Siber Savunma ve Güvenlik A.Ş.: Toptancı Hali 3 saattir satılmayan stoğundan alım yaptı · son 12 saatte 8 satış, 169.504 ₺.', 'sirket'],
      ['📦 KORGAN Siber Savunma ve Güvenlik A.Ş. (Tekirdağ) toptan satışta: Akıllı saat 7 adet · 8.000 ₺. Mağazan bu ürünleri alabilir: Şirketlerim › mağazan › Mal satın al / Toptan tedarik.', 'sirket'],
      ['Adliye #569: Bu dosyada KORGAN Siber Savunma ve Güvenlik A.Ş. avukatla temsil edilmek zorunda; savunma süren uzatıldı.', 'adliye'],
      ['Savunmanı 24 saat içinde ver.', 'adliye'], ['Millî Savunma Bakanı Muş eyleminin faturasını açıkladı.', null],
      ['Hakkında dava açıldı.', 'adliye'], ['Bankadan kredi taksitin tahsil edildi.', 'banka']]) assert.equal(await rota(m), r, m);
    await p.evaluate(() => { API = { rpc: async ad => ad === 'sirket_karnesi' ? { id: 5, ad: 'Bal Oto', sektor: window.SK, aktif: true, yonetici_mi: true, tahmin: { net: 1, gunluk_net: 1, talep: 1, kapasite: 2 }, fiyat: 2, kalite: 1, reklam: 0, marka: 10 } : {} }; D.durum = { profil: { id: 'x', makamlar: [], cuzdan: { para: 1 } }, takvim: [] }; D.yigin = []; });
    const ek = async s => { await p.evaluate(x => { window.SK = x; sirketKarnesiAc(5); }, s); await p.waitForTimeout(500); return p.textContent('#icerik'); };
    let t = await ek('oto_galeri'); assert.match(t, /Bu mağaza nasıl kazanır/); assert.ok(!/Marka gücü|Bu haftanın tahmini/.test(t));
    t = await ek('oto_servis'); assert.match(t, /Marka gücü/); assert.ok(!/Bu mağaza nasıl kazanır/.test(t));
    assert.deepEqual(hata, []); await p.close();
  }
  await b.close(); console.log('bildirim_rota_sirket: TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
