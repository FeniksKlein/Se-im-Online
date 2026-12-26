// Profilim › Görevlerim ve üyeliklerim arayüz testi (sahte RPC; 390 ve 320 px) — 26.12.2026.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/profil_gorevlerim_arayuz.js [klasör]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/profil_gorev'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const GIT = ['meclis', 'makam', 'adliye', 'partiler', 'dernekler', 'bel', 'bakan', 'gorevmasa', 'valilik', 'gb', 'parti', 'dernek', 'oda', 'isen', 'baro', 'buro', 'istihdam', 'sandik', 'sirketkur', 'gazete', 'dernekkur', 'ajans', 'partikur', 'banka'];
function sahte() {
  const W = window, z = '2026-12-01T10:00:00Z', iso = x => new Date(x).toISOString();
  W.__v = { kidem: 28, statu: 'Vatandaş', gorevler: [{ grup: 'Devlet', ad: 'Milletvekili', yer: 'Kahramanmaraş', bas: z, git: 'meclis' }, { grup: 'Parti', ad: 'Teşkilat Genel Başkan Yardımcısı', yer: 'Çok Uzun Adlı Birlik ve Kalkınma Demokrasi Partisi', bas: z, git: 'gorevmasa' },
    { grup: 'Dernek', ad: 'Dernek İl Başkanı', yer: 'İttihat ve Terakkî Cemiyeti · Afyonkarahisar', bas: null, git: 'dernek', ref: 79 }],
    uyelikler: [{ grup: 'Parti', ad: 'Birlik ve Kalkınma Partisi', bas: z, git: 'parti', ref: 5 }, { grup: 'Dernek', ad: 'Ege Doğa Derneği', bas: z, git: 'dernek', ref: 7 }],
    basvuru: [{ kod: 'avukat', ad: 'Avukat ol', not: 'Akademiye kayıtlısın. Sınava girebilirsin: 20 soruda 16 doğru.', durum: 'suruyor', git: 'adliye' }, { kod: 'sirketkur', ad: 'Şirket kur', not: 'Kıdemin yetiyor. Ücret ve diğer şartlar kurma ekranında yazar.', durum: 'acik', git: 'sirketkur' },
      { kod: 'banka', ad: 'Banka kur', not: '75 kıdem gerekir; sende 28 var.', durum: 'bekle', git: 'banka' }] };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn) {
    const t = Date.now();
    if (fn === 'durum') return { profil: { kad: 'deneme', ad_soyad: 'Deniz Yılmaz', il_id: 34, il_ad: 'İstanbul', olusturma: iso(t - 9e8), rehber: { karsilama: iso(t - 6e4) }, yetkiler: { liste: [] }, cuzdan: { para: 20000 }, makamlar: [], bildirim_ayar: {} }, okunmamis: {}, takvim: [], simdi: iso(t) };
    if (fn === 'profil_gorevlerim') return W.__v;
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
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); sekmeAc('ben'); });
    await p.waitForTimeout(2500); await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); const r = document.getElementById('rhKatman'); if (r) r.remove(); });
    await p.waitForSelector('#profGorevBtn'); await p.screenshot({ path: path.join(klasor, gen + '_profil.png') });
    await p.evaluate(() => document.getElementById('profGorevBtn').click());
    await p.waitForSelector('#pgKok'); await p.waitForTimeout(500);
    await p.screenshot({ path: path.join(klasor, gen + '_1.png') });
    const o = await p.evaluate(() => { const k = document.getElementById('pgKok'), w = innerWidth; return { n: k.querySelectorAll('.pg-satir').length, kucuk: [...k.querySelectorAll('.pg-satir')].some(x => x.getBoundingClientRect().height < 48),
      yazi: [...k.querySelectorAll('span,b,p')].filter(x => x.textContent.trim()).some(x => parseFloat(getComputedStyle(x).fontSize) < 14), tasma: [...k.querySelectorAll('*')].some(x => x.getBoundingClientRect().right > w + 1), metin: k.textContent }; });
    assert.equal(o.n, 8); assert.equal(o.kucuk, false); assert.equal(o.yazi, false, gen + ': 14 px altı yazı'); assert.equal(o.tasma, false, gen + ': taşma');
    assert.ok(/Başladıkların/.test(o.metin) && /Şartı eksik/.test(o.metin));
    await p.evaluate(() => { const k = document.getElementById('pgKok'); k.lastElementChild.scrollIntoView(); }); await p.screenshot({ path: path.join(klasor, gen + '_2.png') });
    // her "git" gerçek bir ekran işlevine bağlı mı: var olmayan işlev toast verir
    const acilmayan = await p.evaluate(async GIT => {
      const kotu = [], eskiT = window.toast; let son = '';
      window.toast = toast = m => { son = m; };
      for (const g of GIT) {
        window.__v = Object.assign({}, window.__v, { gorevler: [{ grup: 'x', ad: 'x', git: g, ref: 5 }] });
        await profilGorevEkrani(); son = '';
        document.querySelector('#pgKok .pg-satir').click();
        if (/açılamadı/.test(son)) kotu.push(g);
        await new Promise(r => setTimeout(r, 150)); try { modalKapat(); } catch (_) {}
      }
      return kotu;
    }, GIT);
    assert.deepEqual(acilmayan, [], gen + ': hedefi olmayan satırlar');
    await p.close();
  }
  await b.close(); console.log('profil_gorevlerim_arayuz TAMAM', kotu.length ? kotu : '');
})().catch(e => { console.error(e); process.exit(1); });
