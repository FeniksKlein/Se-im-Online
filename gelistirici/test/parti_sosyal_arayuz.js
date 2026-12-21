// Parti sosyal medya arayüz testi (sahte RPC + sahte depo; 390 ve 320 px) — 21.12.2026.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/parti_sosyal_arayuz.js [html] [ekran-klasörü]
// html varsayılanı docs/index.html (canlı web ve canlı paket kaynağı).
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const kaynak = process.argv[2] || path.join(__dirname, '../../docs/index.html');
const klasor = process.argv[3] || '/tmp/parti_sosyal_ekran'; fs.mkdirSync(klasor, { recursive: true });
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
      if (fn === 'parti_sosyal') return { gb_miyim: true, hesaplar: W.__hesap ? [{ platform: 'x', hesap: 'CumhuriyetYoluP', url: 'https://x.com/CumhuriyetYoluP' }, { platform: 'instagram', hesap: 'cumhuriyet.yolu.partisi', url: 'https://www.instagram.com/cumhuriyet.yolu.partisi/' }, { platform: 'x', hesap: 'kotu', url: 'https://evil.com/x' }] : [],
        bekleyen: W.__bek ? [{ id: 9, platform: 'instagram', hesap: 'cyp.resmi', zaman: iso(t) }] : [], son_ret: [{ platform: 'x', hesap: 'eski', neden: 'Kişisel hesap; partinin resmî hesabı olmalı.' }] };
      if (fn === 'parti_sosyal_gonder') { W.__bek = true; return { tamam: true, id: 9, hesap: 'cyp.resmi' }; }
      if (fn === 'mod_parti_sosyal_sayi' || fn === 'mod_sosyal_sayi') return 1;
      if (fn === 'mod_parti_sosyal_liste' || fn === 'mod_sosyal_liste') return { bekleyen_sayi: 1, liste: [{ id: 9, platform: 'instagram', hesap: 'cyp.resmi', url: 'https://www.instagram.com/cyp.resmi/', durum: a.p_tur === 'bekleyen' ? 'bekliyor' : 'kabul', zaman: iso(t), parti_id: 34, parti: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: 'a_basak', gonderen: 'genelbaskan', mevcut: 'eskihesap' }] };
      if (fn === 'mod_parti_sosyal_karar' || fn === 'mod_parti_sosyal_kaldir' || fn === 'mod_sosyal_karar' || fn === 'mod_sosyal_kaldir') return { tamam: true };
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
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1400 } });
    p.on('pageerror', e => { if (/partiSosyal|parti_sosyal|modPartiSosyal|psSatir|guvenliUrl/.test(String(e.stack))) kotu.push(gen + ' ' + e.message + ' ' + e.stack); });
    await p.route('**/*', r => { const u = r.request().url(); return u.startsWith('data:') || u.startsWith('blob:') ? r.continue() : r.abort(); });
    await p.setContent(html, { waitUntil: 'load' });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); window.__hesap = true; });
    await p.waitForTimeout(5000); await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); });
    await p.evaluate(() => ekranAc(() => partiDetay(34)));
    await p.waitForSelector('#psSatir .ps-dugme', { timeout: 15000 });
    const d = await p.evaluate(() => [...document.querySelectorAll('#psSatir a')].map(a => a.getAttribute('href')));
    assert.deepEqual(d, ['https://x.com/CumhuriyetYoluP', 'https://www.instagram.com/cumhuriyet.yolu.partisi/'], 'güvensiz adres elenmeli');
    const t = await p.evaluate(() => document.documentElement.scrollWidth > innerWidth + 1); assert.equal(t, false, gen + ' taşma');
    await p.screenshot({ path: path.join(klasor, gen + '_1_parti.png'), clip: { x: 0, y: 0, width: gen, height: 700 } });
    await p.click('text=Sosyal medya hesapları'); await p.waitForSelector('#psG_instagram');
    await p.fill('#psG_instagram', 'instagram.com/cyp.resmi'); await p.click('[data-ps-gonder="instagram"]');
    await p.waitForSelector('[data-ps-geri]');
    await p.screenshot({ path: path.join(klasor, gen + '_2_gb.png') });
    await p.evaluate(() => modalKapat());
    await p.evaluate(() => ekranAc(window.modPartiSosyalEkrani)); await p.waitForSelector('[data-kabul]'); await p.waitForTimeout(300);
    await p.screenshot({ path: path.join(klasor, gen + '_3_mod.png') });
    await p.click('[data-ret]'); await p.waitForSelector('#psNeden'); await p.click('[data-hazir="1"]'); await p.click('#psTamam');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'mod_sosyal_karar' && x[1].p_kaynak === 'parti' && x[1].p_kabul === false));
    await p.waitForSelector('[data-kabul]'); await p.click('[data-kabul]');
    await p.waitForFunction(() => window.__son.some(x => x[0] === 'mod_sosyal_karar' && x[1].p_kaynak === 'parti' && x[1].p_kabul === true));
    await p.close();
  }
  await b.close();
  assert.deepEqual(kotu, [], 'sayfa hataları: ' + kotu.join(' | '));
  console.log('parti sosyal medya arayüz testi TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
