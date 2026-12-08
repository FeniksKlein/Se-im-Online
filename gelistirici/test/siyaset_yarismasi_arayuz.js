// Siyaset Yarışması arayüz testi (sahte RPC, hızlandırılmış saat; 390, 320, 1024 px) — 09.12.2026. Gerçek sorular bu dosyaya YAZILMAZ.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/siyaset_yarismasi_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/siyaset_yarismasi_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__off = 0; W.__son = []; W.__cevap = {}; W.__katil = false; W.__yon = false; W.__kop = 0; W.__bitti = false; W.__kapali = false;
  const t0 = Date.now() + 2 * 864e5, T = []; let z = t0;
  for (let n = 1; n <= 15; n++) { const s = n > 10 ? 15e3 : 12e3, kp = z + 1500 + s; T.push({ no: n, acilis: z, kapanis: kp, son: kp + 1500 }); z = kp + 6500; }
  W.__T = T; const an = () => Date.now() + W.__off, iso = x => new Date(x).toISOString(), SO = 'Bu uzun örnek deneme sorusu ekranda nasıl görünür ve satırlara nasıl bölünür <b>x</b><img src=x onerror=window.__xss=1>?';
  const SIK = ['Birinci örnek şık', 'Serbest ve Bağımsız Örnek Cumhuriyet Partisi', 'Üçüncü şık', 'Dördüncü şık'], bil = n => { for (let i = 1; i <= n; i++) if (W.__cevap[i] !== 1) return false; return true; };
  const SONUC = { id: 4, bas: iso(Date.now() - 6e8), havuz: 5e5, katilan: 412, kazanan: 7, pay: 71428, enuzak: 15, sonraki_havuz: 5e5, kazananlar: ['ornek_bir', 'cok_uzun_kullanici_adi_ornek'].map(x => ({ kad: x, odul: 71428 })), partiler: [{ kisa: 'AAA', kisi: 88, ort: 9.4 }, { kisa: 'BBB', kisi: 70, ort: 8 }], benim: { dogru: 9, odul: null } };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]); const t = an();
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, simdi: iso(t) };
    if (fn === 'yarisma_durum') { const kp = T.filter(q => q.son <= t).length;
      return { simdi: iso(t), acik: !W.__kapali, sure: [12, 12, 15], min_gun: 3, havuz_ust: 1e6, son: SONUC, yonetim: W.__yon ? { aktif: false, oto_ac: true, min_surum: '2026.12.09-4', sorular: [5, 5, 4] } : null,
        yarisma: W.__bitti || W.__kapali ? null : { id: 5, bas: iso(t0), havuz: 1e6, devir: 5e5, kisi_ust: 2e5, katilan: 318, ben: { katildim: W.__katil, engel: null, dogru: 0, devam: W.__katil && bil(kp) }, takvim: t > t0 - 6e5 ? T.map(q => ({ no: q.no, acilis: iso(q.acilis), kapanis: iso(q.kapanis), son: iso(q.son) })) : [] } }; }
    if (fn === 'yarisma_katil') { W.__katil = true; return { tamam: true }; }
    const q = a && T[a.p_no - 1];
    if (fn === 'yarisma_soru') { if (t < q.acilis) throw new Error('Bu soru henüz açılmadı.'); return { no: a.p_no, zorluk: a.p_no > 10 ? 3 : a.p_no > 5 ? 2 : 1, soru: a.p_no + '. ' + SO, siklar: SIK, kapanis: iso(q.kapanis), secimim: W.__cevap[a.p_no] }; }
    if (fn === 'yarisma_cevap') { if (W.__kop-- > 0) throw new Error('Failed to fetch'); if (t >= q.son) throw new Error('Süre doldu.'); W.__cevap[a.p_no] = a.p_secim; return { tamam: true }; }
    if (fn === 'yarisma_sonuc') { if (t < q.son) throw new Error('Bu sorunun süresi henüz dolmadı.'); const d = W.__katil && bil(a.p_no); return { no: a.p_no, soru: a.p_no + '. ' + SO, siklar: SIK, dogru: 1, secimim: W.__cevap[a.p_no], aciklama: 'Kısa açıklama metni.', katildim: W.__katil, devam: d, bu_soruda: W.__katil && !d && bil(a.p_no - 1), kalan: 318 - a.p_no * 20, elenen: 20, pay: a.p_no === 15 ? 55555 : null }; }
    return { tamam: true };
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320, 1024]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1500 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(3500); await p.evaluate(() => { modalKapat(); });
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); window.__son = []; });
    await p.addStyleTag({ content: '#modal:not(:has(.sy-form)){display:none!important}' });   // oyunun kendi tanıtım pencereleri
    const bekle = (m) => p.waitForFunction(m => document.getElementById('syKap').textContent.includes(m), m, { timeout: 6000 }).catch(async e => { throw new Error(gen + ' beklenen: ' + m + ' | ekranda: ' + await p.evaluate(() => (document.getElementById('syKap') || document.body).textContent.slice(0, 300))); });
    const git = (no, alan, ek) => p.evaluate(([no, alan, ek]) => { __off = __T[no - 1][alan] + ek - Date.now(); document.dispatchEvent(new Event('visibilitychange')); }, [no, alan, ek || 0]);
    const sayi = (fn) => p.evaluate(fn => __son.filter(x => x[0] === fn).length, fn);
    const ekran = async (ad) => {
      await p.waitForTimeout(250);
      const x = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#syKap *,#syGirisYer *,.modal *')].filter(e => e.getBoundingClientRect().right > w + 1).slice(0, 3).map(e => e.className + ':' + e.tagName); });
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png`, fullPage: true }); if (x.length) kotu.push(gen + ' ' + ad + ' ' + x);
    };
    // Gündem kartı
    await p.evaluate(() => iskelet('Gündem', '')); await p.waitForTimeout(400); assert.equal(await p.locator('.sy-giris').count(), 1, 'kart yok'); await ekran('0_kart');
    await p.click('.sy-giris'); await bekle('Yarışmaya katıl'); await ekran('1_bekle');
    await p.click('#syKatil'); await bekle('Kaydın tamam');
    // 1. soru: doğru cevap, bağlantı bir kez kopar, cevap yine gider; süre bitmeden doğru/yanlış görünmez
    await git(1, 'acilis', -60000); await p.waitForTimeout(300); await git(1, 'acilis', 200); await bekle('1. Bu uzun'); await ekran('2_soru');
    await p.evaluate(() => { __kop = 1; }); await p.click('.sy-sik:nth-of-type(2)'); await bekle('Cevabın alındı'); assert.equal(await sayi('yarisma_cevap'), 2); assert.equal(await p.locator('.sy-sik.dogru').count(), 0); await ekran('3_secildi');
    await p.evaluate(() => yarismaSec(0)); assert.equal(await sayi('yarisma_cevap'), 2, 'cevap değişti');
    await git(1, 'son', 100); await bekle('Yarışmaya devam ediyorsun'); await ekran('4_dogru'); assert.equal(await sayi('yarisma_sonuc'), 1, 'tekrar istek');
    // 2. soru: yanlış → elenir, 3. soruyu izler, cevap veremez
    await git(2, 'acilis', 1200); await bekle('2. Bu uzun'); await p.click('.sy-sik:nth-of-type(1)'); await bekle('Cevabın alındı'); await git(2, 'son', 100); await bekle('Yanlış cevap, elendin'); await ekran('5_elendi');
    const c = await sayi('yarisma_cevap'); await git(3, 'acilis', 1200); await bekle('Elendin, izliyorsun'); assert.ok(await p.locator('.sy-sik').first().isDisabled()); await p.evaluate(() => yarismaSec(1)); assert.equal(await sayi('yarisma_cevap'), c);
    // kazanan: 15. soru
    await p.evaluate(() => { for (let i = 1; i < 15; i++) __cevap[i] = 1; }); await p.evaluate(() => { D.yigin = []; iskelet('Boş', ''); }); await p.waitForTimeout(500);
    const yn = () => p.evaluate(() => __son.filter(x => x[0].startsWith('yarisma_')).length), n0 = await yn(); await p.waitForTimeout(1200); assert.equal(await yn(), n0, 'ekran kapalıyken istek sürüyor');
    await p.evaluate(() => { __bitti = true; siyasetYarismasiAc(); }); await bekle('7 kişi 15 soruyu bildi'); await ekran('6_son');   // bitmiş yarışma: önbellek sıfırlanır
    await p.evaluate(() => { __bitti = false; }); await git(15, 'acilis', 1200); await bekle('15. Bu uzun'); await p.click('.sy-sik:nth-of-type(2)'); await bekle('Cevabın alındı'); await git(15, 'son', 100); await bekle('55.555 ₺ kazandın'); await ekran('7_kazandi');
    await git(15, 'son', 7000); await bekle('Sonuçlar hesaplanıyor');
    // yönetim
    await p.evaluate(() => { __yon = true; __kapali = true; __off = 0; siyasetYarismasiEkrani(); }); await bekle('kendiliğinden açılacak'); await ekran('8_yonetim');
    await p.evaluate(() => yarismaSoruEkle()); await ekran('9_soru_ekle'); await p.fill('#sySo', 'Deneme sorusu hangisidir?'); for (const i of [0, 1, 2, 3]) await p.fill('#syS' + i, 'şık ' + i); await p.click('#sySoK'); await p.waitForTimeout(250);
    assert.deepEqual(await p.evaluate(() => __son.filter(x => x[0] === 'yarisma_yonet').pop()[1].p_veri.siklar), ['şık 0', 'şık 1', 'şık 2', 'şık 3']);
    // kapalıyken oyuncu kartı görmez
    await p.evaluate(async () => { __yon = false; modalKapat(); siyasetYarismasiEkrani(); }); await p.waitForTimeout(400); await p.evaluate(() => iskelet('Gündem', '')); await p.waitForTimeout(300); assert.equal(await p.locator('.sy-giris').count(), 0, 'kapalıyken kart var');
    assert.equal(await p.evaluate(() => window.__xss), undefined, 'XSS'); await p.close();
  }
  await b.close(); if (kotu.length) { console.error(kotu.join('\n')); process.exit(1); } console.log('TAMAM siyaset_yarismasi_arayuz');
})().catch(e => { console.error(e); process.exit(1); });
