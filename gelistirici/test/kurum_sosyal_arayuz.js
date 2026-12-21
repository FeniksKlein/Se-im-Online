// Kurum sosyal medya arayüz testi (sahte RPC; 390 ve 320 px) — 21.12.2026.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/kurum_sosyal_arayuz.js [html] [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const kaynak = process.argv[2] || path.join(__dirname, '../../docs/index.html');
const klasor = process.argv[3] || '/tmp/kurum_sosyal_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(kaynak, 'utf8');
const YOL = '', YOL2 = '';
function sahte() {
  const W = window; W.__son = []; const iso = x => new Date(x).toISOString();
  const H = (tur, ref, ad, platform, hesap) => ({ tur, ref, ad, platform, hesap, url: platform === 'x' ? 'https://x.com/' + hesap : 'https://www.instagram.com/' + hesap + '/' });
  W.API_TEST = { oturum: async () => null, oturumDinle() {},
    async rpc(fn, a) {
      W.__son.push([fn, a]); const t = Date.now();
      if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(t) };
      if (fn === 'il_detay') return { id: 34, ad: 'İstanbul', mv: 98, oyuncu: 120, benim_ilim: true, durum: null, bel: null, bel_vaatler: [], kent_vergisi: 1, hemsehri: 0, il_carpan: 1, hizmetler: [], vekiller: [], adaylar: [], partiler: [] };
      if (fn === 'kurum_sosyal_hepsi') return { hesaplar: [H('belediye', '34', 'İstanbul Belediyesi', 'x', 'istanbulbld'), H('belediye', '34', 'İstanbul Belediyesi', 'instagram', 'istanbul.belediyesi'),
        H('valilik', '34', 'İstanbul Valiliği', 'x', 'istvaliligi'), H('dernek', '5', 'Adana Dayanışma Derneği', 'instagram', 'adana.dayanisma'), H('cb', '0', 'Cumhurbaşkanlığı', 'x', 'cumhurbaskanligi'),
        H('bakanlik', 'adalet', 'Adalet Bakanlığı', 'x', 'adaletbakanligi')],
        benim: [{ tur: 'valilik', ref: '34', ad: 'İstanbul Valiliği' }, { tur: 'oda', ref: '34', ad: 'İstanbul Ticaret Odası' }] };
      if (fn === 'kurum_sosyal_durum') return { ad: 'İstanbul Valiliği', tur: a.p_tur, ref: a.p_ref, yetkili_miyim: true, yetkili_ad: 'Vali',
        hesaplar: [{ id: 3, platform: 'x', hesap: 'istvaliligi', url: 'https://x.com/istvaliligi' }], bekleyen: W.__bek ? [{ id: 4, platform: 'instagram', hesap: 'istanbul.valiligi', zaman: iso(t) }] : [], son_ret: null };
      if (fn === 'kurum_sosyal_gonder') { W.__bek = true; return { tamam: true, id: 4, hesap: 'istanbul.valiligi' }; }
      if (fn === 'mod_sosyal_sayi') return 2;
      if (fn === 'mod_sosyal_liste') return { bekleyen_sayi: 2, liste: [
        { kaynak: 'kurum', id: 4, tur: 'valilik', ref: '34', baslik: 'İstanbul Valiliği', tur_ad: 'Kurum · Vali', platform: 'instagram', hesap: 'istanbul.valiligi', url: 'https://www.instagram.com/istanbul.valiligi/', durum: 'bekliyor', zaman: iso(t), gonderen: 'valibey' },
        { kaynak: 'parti', id: 9, baslik: 'Cumhuriyet Yolu Partisi (CYP)', tur_ad: 'Parti · genel başkan', renk: '#c62828', amblem: 'a_basak', platform: 'x', hesap: 'cyp', url: 'https://x.com/cyp', durum: 'bekliyor', zaman: iso(t), gonderen: 'gb' }] };
      if (fn === 'mod_sosyal_karar' || fn === 'mod_sosyal_kaldir') return { tamam: true };
      return null;
    } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '')
  .replace('<body>', () => '<body><script>(' + sahte + ')()</script>')
  .replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
// 120×80 kırmızı-mavi PNG (logoyu gerçek görmek için)
function pngUret() {
  const zlib = require('zlib'); const w = 120, h = 80; const satir = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) { satir[y * (w * 4 + 1)] = 0; for (let x = 0; x < w; x++) { const o = y * (w * 4 + 1) + 1 + x * 4; const ic = (x - 60) ** 2 + (y - 40) ** 2 < 900;
    satir[o] = ic ? 230 : 30; satir[o + 1] = ic ? 200 : 60; satir[o + 2] = ic ? 40 : 200; satir[o + 3] = ic ? 255 : (x < 10 || x > 110 ? 0 : 255); } }
  const crc = (b) => { let c, t = []; for (let n = 0; n < 256; n++) { c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } let r = 0xffffffff; for (const x of b) r = t[(r ^ x) & 255] ^ (r >>> 8); return (r ^ 0xffffffff) >>> 0; };
  const parca = (tip, veri) => { const u = Buffer.alloc(4); u.writeUInt32BE(veri.length); const tv = Buffer.concat([Buffer.from(tip), veri]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(tv)); return Buffer.concat([u, tv, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), parca('IHDR', ihdr), parca('IDAT', zlib.deflateSync(satir)), parca('IEND', Buffer.alloc(0))]);
}
const PNG = pngUret();
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1300 } });
    p.on('pageerror', e => { if (/kurumSosyal|ksKart|koy|goster|kartHtml/.test(String(e.stack))) kotu.push(gen + ' ' + e.message + ' ' + e.stack); });
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); });
    await p.waitForTimeout(4000); await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); });
    // il sayfası: belediye + valilik + oda (yetkili, hesap yok → ekle düğmesi)
    await p.evaluate(() => ekranAc(() => ilDetay(34)));
    await p.waitForSelector('#ksKart', { timeout: 15000 });
    const il = await p.evaluate(() => { const k = document.getElementById('ksKart'); return { t: k.innerText, a: k.querySelectorAll('[data-ps-ac]').length, y: k.querySelectorAll('[data-ks-yonet]').length, tas: k.scrollWidth > k.clientWidth + 1 }; });
    assert.match(il.t, /İstanbul Belediyesi/); assert.match(il.t, /İstanbul Valiliği/); assert.match(il.t, /Ticaret Odası/);
    assert.equal(il.a, 3); assert.equal(il.y, 2); assert.equal(il.tas, false, gen + ': kart taşıyor');
    await p.waitForTimeout(500); await p.screenshot({ path: path.join(klasor, gen + '_1_il.png') });
    await p.evaluate(() => modalKapat());
    // dernek sayfası
    await p.evaluate(() => ekranAc(() => stkDetay(5)));
    await p.waitForFunction(() => { const k = document.getElementById('ksKart'); return k && /Dayanışma/.test(k.innerText); }, null, { timeout: 15000 });
    // devlet: CB + bakanlık
    await p.evaluate(() => ekranAc(() => devletEkrani()));
    await p.waitForFunction(() => { const k = document.getElementById('ksKart'); return k && /Cumhurbaşkanlığı/.test(k.innerText) && /Adalet/.test(k.innerText); }, null, { timeout: 15000 });
    await (await p.$('#ksKart')).screenshot({ path: path.join(klasor, gen + '_2_devlet.png') });
    // yetkili penceresi
    await p.evaluate(() => kurumSosyalModal('valilik', '34'));
    await p.waitForSelector('#ksG_instagram');
    await p.fill('#ksG_instagram', 'instagram.com/istanbul.valiligi');
    await p.click('[data-ks-gonder="instagram"]');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'kurum_sosyal_gonder' && x[1].p_tur === 'valilik' && x[1].p_ref === '34' && x[1].p_platform === 'instagram'));
    await p.waitForSelector('[data-ks-geri]'); await p.waitForTimeout(400);
    await p.screenshot({ path: path.join(klasor, gen + '_3_yetkili.png') });
    await p.evaluate(() => modalKapat());
    // moderatör: karışık kuyruk
    await p.evaluate(() => ekranAc(window.modPartiSosyalEkrani)); await p.waitForSelector('[data-kabul]'); await p.waitForTimeout(400);
    await p.screenshot({ path: path.join(klasor, gen + '_4_mod.png') });
    await p.click('[data-k="kurum"][data-kabul]');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'mod_sosyal_karar' && x[1].p_kaynak === 'kurum' && x[1].p_kabul === true));
    await p.close();
  }
  await b.close();
  assert.deepEqual(kotu, [], 'sayfa hataları: ' + kotu.join(' | '));
  console.log('kurum sosyal medya arayüz testi TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
