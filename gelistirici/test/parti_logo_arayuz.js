// Parti logosu arayüz testi (sahte RPC + sahte depo; 390 ve 320 px) — 21.12.2026.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/parti_logo_arayuz.js [html] [ekran-klasörü]
// html varsayılanı docs/index.html (canlı web ve canlı paket kaynağı).
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const kaynak = process.argv[2] || path.join(__dirname, '../../docs/index.html');
const klasor = process.argv[3] || '/tmp/parti_logo_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(kaynak, 'utf8');
const YOL = '34/0123456789abcdef0123456789abcdef.png', YOL2 = '34/fedcba9876543210fedcba9876543210.png';
function sahte(YOL, YOL2) {
  const W = window; W.__son = []; W.__yuklenen = null; const iso = x => new Date(x).toISOString();
  W.__amblem = 'a_basak';
  W.API_TEST = { oturum: async () => null, oturumDinle() {},
    realtimeClient: { storage: { from: (k) => ({ upload: async (yol, blob, o) => { W.__yuklenen = { kova: k, yol, boyut: blob.size, tip: o.contentType }; return { data: { path: yol }, error: null }; } }) } },
    async rpc(fn, a) {
      W.__son.push([fn, a]); const t = Date.now();
      if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, parti_id: 34, gb: true, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(t) };
      if (fn === 'parti_logolari') return [{ id: 34, amblem: 'logo/' + YOL, kisa: 'CYP' }];
      if (fn === 'parti_detay') return { id: 34, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: W.__amblem, uye: 396, vekil: 10, belediye: 2, uyesiyim: true, sistem: true,
        kurulus: iso(t - 5 * 864e5), gb: 'ben', kurucu: 'ben', uyeler: [], gby: [], tuzuk: '', iller: [], makamlar: [] };
      if (fn === 'parti_logo_durum') return { gb_miyim: true, acik: true, bayt: 1048576, logo_var: W.__amblem.indexOf('logo/') === 0, amblem: W.__amblem, renk: '#c62828', kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi',
        onceki_amblem: 'a_basak', gonderebilir: !W.__bekleyen, engel: W.__bekleyen ? 'Gönderdiğin logo moderatör incelemesinde.' : null,
        bekleyen: W.__bekleyen ? { id: 5, yol: YOL2, zaman: iso(t) } : null, son: { durum: 'ret', neden: 'Gerçek bir siyasi partinin logosuna benziyor.', zaman: iso(t - 864e5) } };
      if (fn === 'parti_logo_hazirla') return { id: 5, yol: YOL2, kova: 'parti-logo', bayt: 1048576 };
      if (fn === 'parti_logo_gonder') { W.__bekleyen = true; return { tamam: true, id: 5 }; }
      if (fn === 'parti_logo_geri_cek') { W.__bekleyen = false; return { tamam: true }; }
      if (fn === 'mod_parti_logo_sayi') return 1;
      if (fn === 'mod_parti_logo_liste') return { bekleyen_sayi: 1, liste: a.p_tur === 'bekleyen' ? [{ id: 5, parti_id: 34, parti: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: 'a_basak', onceki: 'a_basak', uye: 396, gonderen: 'genelbaskan', yol: YOL2, durum: 'bekliyor', zaman: iso(t) }]
        : [{ id: 4, parti_id: 34, parti: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: 'logo/' + YOL, uye: 396, gonderen: 'genelbaskan', yol: YOL, durum: 'kabul', zaman: iso(t), karar_at: iso(t), karar_veren: 'Oyun Yöneticisi G-03', aktif: true }] };
      if (fn === 'mod_parti_logo_karar') return { tamam: true };
      if (fn === 'mod_parti_logo_kaldir') return { tamam: true };
      return null;
    } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '')
  .replace('<body>', () => '<body><script>(' + sahte + ')(' + JSON.stringify(YOL) + ',' + JSON.stringify(YOL2) + ')</script>')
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
// 300×200 beyaz zemin, ortada 60×40 kırmızı dikdörtgen: "logo küçük, çevresi boş" durumu
function pngBeyaz() {
  const zlib = require('zlib'); const w = 300, h = 200; const satir = Buffer.alloc((w * 4 + 1) * h);
  for (let y = 0; y < h; y++) { satir[y * (w * 4 + 1)] = 0; for (let x = 0; x < w; x++) { const o = y * (w * 4 + 1) + 1 + x * 4; const ic = x >= 120 && x < 180 && y >= 80 && y < 120;
    satir[o] = ic ? 200 : 255; satir[o + 1] = ic ? 20 : 255; satir[o + 2] = ic ? 20 : 255; satir[o + 3] = 255; } }
  const crc = (b) => { let c, t = []; for (let n = 0; n < 256; n++) { c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; } let r = 0xffffffff; for (const x of b) r = t[(r ^ x) & 255] ^ (r >>> 8); return (r ^ 0xffffffff) >>> 0; };
  const parca = (tip, veri) => { const u = Buffer.alloc(4); u.writeUInt32BE(veri.length); const tv = Buffer.concat([Buffer.from(tip), veri]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(tv)); return Buffer.concat([u, tv, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), parca('IHDR', ihdr), parca('IDAT', zlib.deflateSync(satir)), parca('IEND', Buffer.alloc(0))]);
}
const PNG_BEYAZ = pngBeyaz();
// Onay ekranındaki 96 px önizlemenin (512×512 çıktı) verilen noktalarındaki renkleri okur.
const pikseller = (p, noktalar) => p.evaluate(async (N) => {
  const img = document.querySelector('#modal .pl-kutu img'); await img.decode();
  const c = document.createElement('canvas'); c.width = img.naturalWidth; c.height = img.naturalHeight; const x = c.getContext('2d'); x.drawImage(img, 0, 0);
  return { en: c.width, boy: c.height, px: N.map(n => Array.from(x.getImageData(n[0], n[1], 1, 1).data)) };
}, noktalar);
const yakin = (a, b, t = 12) => a.every((v, i) => Math.abs(v - b[i]) <= t);
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1400 } }); p.on('pageerror', e => { if (/partiLogo|parti_logo|plGonder|modPartiLogo|logolariGetir|amblemSvg|kirpEkrani|icerikKutusu|gonderEkrani/.test(String(e.stack))) kotu.push(gen + ' ' + e.message + ' ' + e.stack); });
    await p.route('**/*', r => { const u = r.request().url();
      if (u.includes('/storage/v1/object/public/parti-logo/')) return r.fulfill({ status: 200, contentType: 'image/png', headers: { 'access-control-allow-origin': '*' }, body: PNG });
      return u.startsWith('data:') || u.startsWith('blob:') ? r.continue() : r.abort(); });
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); });
    await p.waitForTimeout(5000); await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); });

    // 1) çizici
    const c = await p.evaluate((Y) => {
      const a = 'logo/' + Y;
      return { svg: amblemSvg(a, '#c62828'), rozet: partiRozet({ ad: 'CYP P', kisa: 'CYP', renk: '#c62828', amblem: a }, true), kutu: amblemKutu({ renk: '#c62828', amblem: a }, 40),
        hazir: amblemSvg('a_basak', '#c62828'), bul: !!VERI.amblem.find(x => x.id === a), bulHazir: !!VERI.amblem.find(x => x.id === 'a_basak'),
        liste: VERI.amblem.filter(x => String(x.id).indexOf('logo/') === 0).length, kotu: amblemSvg('logo/../x', '#fff') };
    }, YOL);
    assert.match(c.svg, /<image href="https:\/\/[^"]+\/storage\/v1\/object\/public\/parti-logo\/34\/0123/);
    assert.match(c.rozet, /<image /); assert.match(c.rozet, /width:17px/); assert.match(c.kutu, /<image /);
    assert.doesNotMatch(c.hazir, /<image/); assert.equal(c.bul, true); assert.equal(c.bulHazir, true);
    assert.equal(c.liste, 0, 'logo amblem seçicisine girmemeli'); assert.doesNotMatch(c.kotu, /<image/);

    // 2) parti sayfası: logo her yerde + GB düğmesi
    await p.evaluate((Y) => { window.__amblem = 'logo/' + Y; ekranAc(() => partiDetay(34)); }, YOL);
    await p.waitForSelector('text=Logo yükle', { timeout: 15000 });
    await p.waitForTimeout(800);
    await p.screenshot({ path: path.join(klasor, gen + '_1_parti.png') });
    assert.ok(await p.evaluate(() => document.querySelectorAll('#icerik svg image').length) >= 1, 'parti sayfasında logo çizilmedi');
    // standart: yüklenen logo kutuyu TAM doldurur (hazır amblem gibi küçük simge boyunda kalmaz)
    const dolu = await p.evaluate(() => Array.from(document.querySelectorAll('#icerik .amb>svg.pl-logo')).map(s => { const a = s.getBoundingClientRect(), k = s.parentNode.getBoundingClientRect(); return [Math.round(a.width), Math.round(k.width), Math.round(a.height), Math.round(k.height)]; }));
    assert.ok(dolu.length >= 1, 'parti sayfasında .amb içinde logo yok');
    dolu.forEach(d => { assert.equal(d[0], d[1], gen + ': logo kutunun enini doldurmuyor ' + d); assert.equal(d[2], d[3], gen + ': logo kutunun boyunu doldurmuyor ' + d); });
    const hazirBoy = await p.evaluate(() => { const d = document.createElement('div'); d.innerHTML = amblemKutu({ renk: '#c62828', amblem: 'a_basak' }, 40); document.body.appendChild(d); const w = d.querySelector('svg').getBoundingClientRect().width; d.remove(); return Math.round(w); });
    assert.equal(hazirBoy, 22, 'hazır amblemin boyu değişmemeli');

    // 3) GB: logo seç → KIRP VE YERLEŞTİR → önizle → gönder
    await p.click('text=Logo yükle');
    await p.waitForSelector('[data-pl="sec"]');
    await p.screenshot({ path: path.join(klasor, gen + '_2_modal.png') });
    assert.ok(await p.$('[data-pl="ayarla"]'), 'logosu olan partide "Şimdiki logoyu yeniden yerleştir" yok');
    const [fc] = await Promise.all([p.waitForEvent('filechooser'), p.click('[data-pl="sec"]')]);
    await fc.setFiles({ name: 'logo.png', mimeType: 'image/png', buffer: PNG });
    await p.waitForSelector('#plDevam', { timeout: 15000 }); await p.waitForTimeout(500);
    await p.screenshot({ path: path.join(klasor, gen + '_3a_kirp.png') });
    const tasmaK = await p.evaluate(() => { const m = document.querySelector('#modal .modal'); return m.scrollWidth > m.clientWidth + 1; });
    assert.equal(tasmaK, false, gen + ': kırpma ekranı taşıyor');
    // açılışta logonun tamamı görünür (şeffaf kenarlar sayılmaz): devam → çıktı 512×512, merkez sarı, üst orta mavi, köşe şeffaf
    await p.click('#plDevam');
    await p.waitForSelector('#plGonder', { timeout: 15000 });
    let o = await pikseller(p, [[256, 256], [256, 110], [4, 4], [256, 30]]);
    assert.equal(o.en, 512); assert.equal(o.boy, 512);
    assert.ok(yakin(o.px[0], [230, 200, 40, 255]), 'merkez sarı değil: ' + o.px[0]);
    assert.ok(yakin(o.px[1], [30, 60, 200, 255]), 'üst orta mavi değil: ' + o.px[1]);
    assert.equal(o.px[2][3], 0, 'köşe şeffaf kalmalı'); assert.equal(o.px[3][3], 0, 'üstteki boşluk şeffaf kalmalı');
    // geri dön: ayar korunur; "Çerçeveyi doldur" → üstteki boşluk kapanır
    await p.click('#plGeri'); await p.waitForSelector('#plDevam');
    await p.click('#plDoldur'); await p.waitForTimeout(150);
    await p.click('#plDevam'); await p.waitForSelector('#plGonder');
    o = await pikseller(p, [[256, 6], [256, 506], [256, 256]]);
    assert.ok(yakin(o.px[0], [30, 60, 200, 255]) && yakin(o.px[1], [30, 60, 200, 255]), 'doldurunca üst/alt mavi olmalı: ' + o.px[0] + ' / ' + o.px[1]);
    assert.ok(yakin(o.px[2], [230, 200, 40, 255]));
    // sürükleme ve çubuk: logo sağa kayar, yakınlaşır
    await p.click('#plGeri'); await p.waitForSelector('#plDevam'); await p.waitForTimeout(450);   // pencere açılış kayması bitsin
    const kutuS = await p.evaluate(() => { const r = document.getElementById('plSahne').getBoundingClientRect(); return { x: r.left, y: r.top, k: r.width, t: document.querySelector('#plSahne canvas').style.transform }; });
    await p.mouse.move(kutuS.x + kutuS.k / 2, kutuS.y + kutuS.k / 2); await p.mouse.down(); await p.mouse.move(kutuS.x + kutuS.k / 2 + 40, kutuS.y + kutuS.k / 2 + 10, { steps: 4 }); await p.mouse.up();
    const t2k = await p.evaluate(() => document.querySelector('#plSahne canvas').style.transform);
    assert.notEqual(t2k, kutuS.t, 'sürükleyince logo yer değiştirmedi');
    const s1 = await p.evaluate(() => Number(/scale\(([^)]+)\)/.exec(document.querySelector('#plSahne canvas').style.transform)[1]));
    await p.click('#plArti'); await p.click('#plArti');
    const s2 = await p.evaluate(() => Number(/scale\(([^)]+)\)/.exec(document.querySelector('#plSahne canvas').style.transform)[1]));
    assert.ok(s2 > s1 * 1.15, '+ düğmesi yakınlaştırmadı');
    await p.evaluate(() => { const y = document.getElementById('plYak'); y.value = '0'; y.dispatchEvent(new Event('input', { bubbles: true })); });
    const s3 = await p.evaluate(() => Number(/scale\(([^)]+)\)/.exec(document.querySelector('#plSahne canvas').style.transform)[1]));
    assert.ok(s3 < s1, 'çubuk uzaklaştırmadı');
    await p.click('#plSigdir'); await p.waitForTimeout(150);
    await p.screenshot({ path: path.join(klasor, gen + '_3b_kirp_sigdir.png') });
    await p.click('#plVazgec');
    // beyaz zeminli, çevresi boş küçük logo: boşluk kendiliğinden kırpılır, logo çerçeveyi doldurur, zemin beyaz kalır
    await p.evaluate(() => partiLogoModal(34)); await p.waitForSelector('[data-pl="sec"]');
    const [fc2] = await Promise.all([p.waitForEvent('filechooser'), p.click('[data-pl="sec"]')]);
    await fc2.setFiles({ name: 'beyaz.png', mimeType: 'image/png', buffer: PNG_BEYAZ });
    await p.waitForSelector('#plDevam', { timeout: 15000 }); await p.waitForTimeout(400);
    await p.screenshot({ path: path.join(klasor, gen + '_3c_kirp_beyaz.png') });
    await p.click('#plDevam'); await p.waitForSelector('#plGonder');
    o = await pikseller(p, [[256, 256], [60, 256], [452, 256], [4, 4], [256, 20]]);
    assert.ok(yakin(o.px[0], [200, 20, 20, 255]) && yakin(o.px[1], [200, 20, 20, 255]) && yakin(o.px[2], [200, 20, 20, 255]), 'küçük logo çerçeveyi doldurmadı: ' + JSON.stringify(o.px));
    assert.ok(yakin(o.px[3], [255, 255, 255, 255]) && yakin(o.px[4], [255, 255, 255, 255]), 'boşluk logonun kendi zemin rengiyle dolmalı: ' + JSON.stringify(o.px));
    await p.evaluate(() => modalKapat());
    // şimdiki logoyu (sunucudaki) yeniden yerleştir: dosya seçmeden kırpma ekranı açılır
    await p.evaluate(() => partiLogoModal(34)); await p.waitForSelector('[data-pl="ayarla"]');
    await p.click('[data-pl="ayarla"]');
    await p.waitForSelector('#plDevam', { timeout: 15000 }); await p.waitForTimeout(300);
    await p.click('#plDevam');
    await p.waitForSelector('#plGonder', { timeout: 15000 }); await p.waitForTimeout(500);
    await p.screenshot({ path: path.join(klasor, gen + '_3_onizle.png') });
    const tasma = await p.evaluate(() => { const m = document.querySelector('#modal .modal'); return m.scrollWidth > m.clientWidth + 1; });
    assert.equal(tasma, false, gen + ': önizleme taşıyor');
    await p.click('#plGonder');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'parti_logo_gonder'));
    const y = await p.evaluate(() => window.__yuklenen);
    assert.equal(y.kova, 'parti-logo'); assert.equal(y.tip, 'image/png'); assert.ok(y.boyut > 100 && y.boyut < 1048576);
    // bekleyen görünüm
    await p.evaluate(() => partiLogoModal(34));
    await p.waitForSelector('[data-pl="geri"]');
    await p.screenshot({ path: path.join(klasor, gen + '_4_bekliyor.png') });
    await p.evaluate(() => modalKapat());

    // 4) moderatör ekranı
    await p.evaluate(() => ekranAc(window.modPartiLogoEkrani)); await p.waitForTimeout(400);
    await p.waitForSelector('[data-kabul]');
    await p.screenshot({ path: path.join(klasor, gen + '_5_mod.png') });
    const t2 = await p.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1);
    assert.equal(t2, false, gen + ': moderatör ekranı taşıyor');
    await p.click('[data-ret]'); await p.waitForSelector('#plNeden');
    await p.click('[data-hazir="0"]'); await p.click('#plTamam');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'mod_parti_logo_karar' && x[1].p_kabul === false && x[1].p_neden.length > 5));
    await p.waitForSelector('[data-kabul]'); await p.click('[data-kabul]');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'mod_parti_logo_karar' && x[1].p_kabul === true));
    await p.click('#plSek [data-s="aktif"]'); await p.waitForSelector('[data-kaldir]');
    await p.screenshot({ path: path.join(klasor, gen + '_6_aktif.png') });
    await p.close();
  }
  await b.close();
  assert.deepEqual(kotu, [], 'sayfa hataları: ' + kotu.join(' | '));
  console.log('parti logosu arayüz testi TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
