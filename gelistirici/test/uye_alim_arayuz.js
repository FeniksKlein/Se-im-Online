// Onaylı üye alımı arayüz testi (27.12.2026). Sahte sunucu, ağ yok. Önce: node gelistirici/build/derle.js
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/uye_alim_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; W.__rol = 'gb';
  const iso = x => new Date(x).toISOString(), simdi = Date.now();
  const profil = () => W.__rol === 'gb'
    ? { kad: 'genelbaskan', il_id: 34, gb: true, parti: { id: 2, kisa: 'MBP' }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }
    : { kad: 'aday_uye', il_id: 55, gb: false, parti: { id: 1, kisa: 'CYP' }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] };
  const S = W.__S = { onay: false, karar: 'gb', benim: null, gecmis: [], liste: [
    { id: 7, kad: 'uzun', ad: 'Çok Uzun Adlı Bir Oyuncu Örneği Abdurrahmanoğulları', il: 'Afyonkarahisar', parti: 'CYP', mesaj: '<b>Selam</b> partiye katkı vermek istiyorum.', zaman: iso(simdi - 36e5), son: iso(simdi + 1.6e8), gun: 12 },
    { id: 8, kad: 'yeni', ad: 'Yeni Oyuncu', il: 'İzmir', parti: null, mesaj: null, zaman: iso(simdi), son: iso(simdi + 1.7e8), gun: 0 }] };
  const alim = () => { const gb = W.__rol === 'gb', o = { parti_id: 2, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', onay: S.onay, karar: S.karar, uyeyim: gb, gerek: !gb && S.onay, basvurum: gb ? null : S.benim, ayarlayabilir: gb, karar_verebilir: gb, ret_bitis: null };
    return gb ? { ...o, yetkililer: ['genelbaskan', 'yardimci1'], bekleyen: S.onay ? S.liste.length : 0, liste: S.onay ? S.liste : [], gecmis: S.gecmis } : o; };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: profil(), okunmamis: {}, takvim: [], simdi: iso(Date.now()) };
    if (fn === 'parti_detay') return { id: a.p_parti, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', renk: '#f39c12', amblem: 'hilal', uye: 450, vekil: 120, belediye: 20, uyesiyim: W.__rol === 'gb', sistem: true, uyeler: [], gb: 'genelbaskan', gby: [] };
    if (fn === 'parti_uye_alim') { if (W.__eski) throw new Error('Could not find the function'); return alim(); }
    if (fn === 'parti_uye_alim_ayar') { S.onay = a.p_onay; S.karar = a.p_karar; return alim(); }
    if (fn === 'parti_uye_karar') { const x = S.liste.find(y => y.id === a.p_id); S.liste = S.liste.filter(y => y !== x); S.gecmis.unshift({ kad: x.kad, ad: x.ad, durum: a.p_kabul ? 'kabul' : 'ret', karar_at: iso(Date.now()), karar_veren: 'genelbaskan' }); return alim(); }
    if (fn === 'parti_uye_basvur') { S.benim = { id: 9, parti_id: 2, parti: 'MBP', mesaj: a.p_mesaj, zaman: iso(simdi), son: iso(simdi + 1.7e8) }; return { profil: profil(), uye_basvuru: { id: 9, parti: 'MBP', yeni: true } }; }
    if (fn === 'parti_uye_basvuru_geri_al') { S.benim = null; return { tamam: true, parti_id: 2 }; }
    if (fn === 'partiye_katil') return { profil: profil() };
    return null;
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1500 } }); p.on('pageerror', e => { if (/uyeAlim|kartKoy|uaCss|uyeBasvuru/.test(String(e.stack))) kotu.push(gen + ' ' + e.message); });
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(3000);
    await p.evaluate(async () => { try { modalKapat(); } catch (_) {} API = window.API_TEST; D.durum = await API.rpc('durum'); __son = []; });
    const tasma = s => p.evaluate(q => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll(q)].filter(e => e.getBoundingClientRect().right > w + 1).length; }, s);
    const cagri = fn => p.evaluate(f => __son.filter(x => x[0] === f).map(x => x[1]), fn);
    // Genel başkan: kapı → ayar → MYK → liste → kabul / ret
    await p.evaluate(() => ekranAc(() => partiDetay(2)));
    await p.waitForSelector('#uyeAlimKart', { timeout: 8000 }); assert.match(await p.locator('#uyeAlimKart').innerText(), /Herkese açık/);
    await p.click('#uyeAlimKart button'); await p.waitForSelector('text=Partiye nasıl üye olunur?');
    await p.click('.ua-sec:has-text("Başvuru ve onayla")'); await p.waitForSelector('text=Kim karar verir?');
    assert.deepEqual((await cagri('parti_uye_alim_ayar'))[0], { p_onay: true, p_karar: 'gb' });
    assert.match(await p.locator('.ua').innerText(), /Bekleyen başvurular \(2\)/i); assert.equal(await p.locator('.ua-not b').count(), 0, 'HTML kaçmadı');
    assert.equal(await tasma('.ua *'), 0, gen + ' taşma'); await p.screenshot({ path: `${klasor}/${gen}_gb.png` });
    await p.click('.ua-sec:has-text("Bütün MYK")'); await p.waitForFunction(() => __S.karar === 'myk');
    await p.waitForTimeout(200); await p.click('.ua-b >> nth=0 >> text=Kabul et'); await p.waitForFunction(() => __S.liste.length === 1);
    await p.waitForTimeout(200); await p.click('.ua-b >> text=Reddet'); await p.click('#modal #evet'); await p.waitForFunction(() => __S.liste.length === 0);
    assert.deepEqual(await cagri('parti_uye_karar'), [{ p_id: 7, p_kabul: true }, { p_id: 8, p_kabul: false }]);
    await p.waitForSelector('text=Son 7 günün kararları');
    // Başvuran: düğme yazısı → form → bekleyen kart → geri çek
    await p.evaluate(async () => { __rol = 'uye'; D.durum = await API.rpc('durum'); __son = []; ekranAc(() => partiDetay(2)); });
    await p.waitForSelector('button:has-text("Üyelik başvurusu yap")', { timeout: 8000 });
    await p.click('button:has-text("Üyelik başvurusu yap")'); await p.waitForSelector('#uaNot'); await p.fill('#uaNot', 'Merhaba');
    assert.match(await p.locator('#modal').innerText(), /CYP üyesi kalırsın/); assert.equal(await tasma('#modal *'), 0); await p.screenshot({ path: `${klasor}/${gen}_basvuru.png` });
    await p.click('#uaGonder'); await p.waitForSelector('text=Üyelik başvurun bekliyor');
    assert.deepEqual((await cagri('parti_uye_basvur'))[0], { p_parti: 2, p_mesaj: 'Merhaba' }); assert.equal((await cagri('partiye_katil')).length, 0);
    await p.screenshot({ path: `${klasor}/${gen}_bekliyor.png` });
    await p.click('text=Başvurumu geri çek'); await p.click('#modal #evet'); await p.waitForFunction(() => __S.benim === null && /Üyelik başvuruyla/.test(document.getElementById('uyeAlimKart')?.innerText || ''));
    // Herkese açık partide ve eski sunucuda bugünkü akış
    for (const eski of [false, true]) {
      await p.evaluate(x => { __S.onay = false; __eski = x; __son = []; partiyeKatil(2); }, eski);
      await p.click('#modal #evet'); await p.waitForFunction(() => __son.some(x => x[0] === 'partiye_katil'));
      await p.waitForTimeout(300);
    }
    await p.close();
  }
  await b.close(); if (kotu.length) { console.error(kotu.join('\n')); process.exit(1); } console.log('TAMAM uye_alim_arayuz');
})().catch(e => { console.error(e); process.exit(1); });
