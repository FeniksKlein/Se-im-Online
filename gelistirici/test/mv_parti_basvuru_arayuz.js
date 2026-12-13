// Milletvekili parti geçişi arayüz testi (13.12.2026). Sahte sunucu, ağ yok. Önce: node gelistirici/build/derle.js
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/mv_parti_basvuru_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; W.__rol = 'gb';
  const iso = x => new Date(x).toISOString(), simdi = Date.now();
  const profil = () => W.__rol === 'gb'
    ? { kad: 'genelbaskan', il_id: 34, gb: true, parti: { id: 2, kisa: 'MBP' }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }
    : { kad: 'vekil', il_id: 55, gb: false, parti: { id: 1, kisa: 'CYP' }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [{ tur: 'mv', il_id: 55 }] };
  let liste = [{ id: 7, kad: 'Çok Uzun Adlı Bir Milletvekili Örneği', eski: 'CYP', il: 'Samsun', zaman: iso(simdi - 36e5), son: iso(simdi + 1728e5), durum: 'bekliyor' },
               { id: 6, kad: 'eski_vekil', eski: null, il: 'Ankara', zaman: iso(simdi - 864e5), son: iso(simdi), durum: 'ret', karar_at: iso(simdi - 4e7) }];
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: profil(), okunmamis: {}, takvim: [], simdi: iso(Date.now()) };
    if (fn === 'parti_detay') return { id: a.p_parti, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', renk: '#f39c12', amblem: 'hilal', uye: 450, vekil: 120, belediye: 20, uyesiyim: W.__rol === 'gb', sistem: true, uyeler: [], gb: 'genelbaskan', gby: [] };
    if (fn === 'mv_parti_basvurulari') return { gb: true, parti_id: 2, liste };
    if (fn === 'mv_parti_basvuru_karar') { liste = liste.map(x => x.id === a.p_id ? { ...x, durum: a.p_kabul ? 'kabul' : 'ret', karar_at: iso(Date.now()) } : x); return { gb: true, parti_id: 2, liste }; }
    if (fn === 'partiye_katil') return { profil: profil(), parti_basvuru: { id: 9, parti: 'MBP', son: iso(simdi + 1728e5), yeni: true } };
    return null;
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1400 } }); p.on('pageerror', e => { if (/kartiKoy|mvBasvuru|mvMiyim|partiyeKatil/.test(String(e.stack))) kotu.push(gen + ' ' + e.message); });   // sahte sunucu başka modüllere null döner; yalnız bu modülün hataları sayılır
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(3000);
    await p.evaluate(async () => { try { modalKapat(); } catch (_) {} API = window.API_TEST; D.durum = await API.rpc('durum'); __son = []; });
    // Genel Başkan: parti sayfasında başvuru kartı
    await p.evaluate(() => ekranAc(() => partiDetay(2)));
    await p.waitForSelector('#mvBasvuruKart', { timeout: 8000 });
    const kart = await p.locator('#mvBasvuruKart').innerText(); assert.match(kart, /Milletvekili katılım başvuruları \(1\)/); assert.match(kart, /Samsun milletvekili/); assert.match(kart, /Reddedildi/);
    const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#mvBasvuruKart *')].filter(e => e.getBoundingClientRect().right > w + 1).length; }); assert.equal(tas, 0, gen + ' taşma');
    await p.locator('#mvBasvuruKart').screenshot({ path: `${klasor}/${gen}_gb_kart.png` });
    await p.click('#mvBasvuruKart .btn.altin'); await p.waitForSelector('#modal'); await p.click('#modal .btn.altin, #modal button:has-text("Kabul et")');
    await p.waitForFunction(() => __son.some(x => x[0] === 'mv_parti_basvuru_karar'), null, { timeout: 5000 });
    assert.deepEqual(await p.evaluate(() => __son.find(x => x[0] === 'mv_parti_basvuru_karar')[1]), { p_id: 7, p_kabul: true });
    await p.waitForFunction(() => /Kabul edildi/.test(document.getElementById('mvBasvuruKart').innerText), null, { timeout: 5000 });
    // Milletvekili: Katıl → başvuru mesajı
    await p.evaluate(async () => { __rol = 'vekil'; D.durum = await API.rpc('durum'); __son = []; partiyeKatil(2); });
    await p.waitForSelector('#modal'); const onay = await p.locator('#modal').innerText(); assert.match(onay, /Genel Başkanının kabulüne bağlı/);
    await p.screenshot({ path: `${klasor}/${gen}_vekil_onay.png` });
    await p.click('#modal button:has-text("Başvur")');
    await p.waitForFunction(() => /Genel Başkanına başvurun iletildi/.test(document.body.innerText), null, { timeout: 5000 });
    // GB olmayan / vekil olmayan oyuncuda kart isteği gitmez
    await p.evaluate(async () => { __son = []; await partiDetay(2); });
    assert.equal(await p.evaluate(() => __son.filter(x => x[0] === 'mv_parti_basvurulari').length), 0, 'GB değilken istek gitti');
    await p.close();
  }
  await b.close(); if (kotu.length) { console.error(kotu.join('\n')); process.exit(1); } console.log('TAMAM mv_parti_basvuru_arayuz');
})().catch(e => { console.error(e); process.exit(1); });
