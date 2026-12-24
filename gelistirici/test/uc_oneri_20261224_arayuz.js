// Baro kendiliğinden soruşturma + savunma, gazete yazısını geri çekme, pano aday hakkı. Ağ yok, sahte RPC; dist/index.html'i sınar.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/uc_oneri_20261224_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright'); const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const HTML = fs.readFileSync(path.join(__dirname, '../dist/index.html')), shot = process.argv[2];
const T = new Date(Date.now() + 36e5).toISOString(), G = new Date(Date.now() - 864e5).toISOString();
const BARO = { ad: 'Türkiye Barosu', uye_sayi: 2, baskan: 'Ben', baskan_id: 'a', giris_ucret: 1, aidat: 1, uyeyim: true, benim_durum: 'aktif', ruhsatliyim: true, icerde: true, baskanim: true, sonraki_secim: T, kasa: 5, duyurular: [], mesajlar: [], bekleyen_davalar: [], adli_yardim: [], gonulluler: [], kasa_hareket: [], secim: null,
  ben: { sicil: 1, kayit: G, ilk_kayit: G, aidat_bitis: T, gonullu: false, calisabilir: true },
  levha: [{ id: 'a', kad: 'Ben', sicil: 1, baskan: true, disiplin: {} }, { id: 'b', kad: "Uygar'zk", sicil: 2, disiplin: {} }],
  disiplin: [{ id: 7, avukat: 'Ben', avukat_id: 'a', durum: 'bekliyor', zaman: G, resen: true, metin: 'Büro reklamı.', kanit: '<img src=x>kanıt', savunma_son: T, savunma_bekleniyor: true, savunma_verebilirim: true, karar_verebilirim: false },
    { id: 8, avukat: 'Veli', avukat_id: 'd', durum: 'bekliyor', zaman: G, resen: true, metin: 'Konu', kanit: 'Kanıt', savunma: 'Savunmam', savunma_son: G, karar_verebilirim: true }] };
const GAZ = (k) => ({ id: 5, ad: 'Deneme', sahip: 'Ben', sahibim: true, abonelik_ucret: 0, kasa: 1, erisim: true, abone: 0, yazarlar: [], hareketler: [], yayinlar: [{ id: 473, tur: 'haber', baslik: k ? 'Yayından kaldırıldı' : 'Başlık', metin: 'Metin', yazar: 'Ben', zaman: G, kaldirildi: k }] });
(async () => {
  const br = await chromium.launch(); const hata = [];
  for (const w of [390, 320]) {
    const page = await br.newPage({ viewport: { width: w, height: 844 }, isMobile: true, locale: 'tr-TR' }); page.on('pageerror', e => hata.push(e.message));
    await page.route('**/*', r => { const u = new URL(r.request().url()); return u.hostname === 'oyun.test' && /^\/(index\.html)?$/.test(u.pathname) ? r.fulfill({ status: 200, body: HTML, contentType: 'text/html' }) : r.abort(); });
    await page.goto('http://oyun.test/index.html'); await page.waitForFunction(() => window.BARO_YUKLENDI && typeof gazeteEkrani === 'function');
    await page.evaluate(({ BARO, G1, G2 }) => { window.calls = []; API = { rpc: async (ad, args) => { calls.push({ ad, args }); const s = { baro_durum: BARO, gazete_detay: G1, gazete_yazi_geri_cek: G2 }; return s[ad] || { tamam: true }; } };
      D.durum = { profil: { il_id: 34, kad: 'Ben', parti: null, makamlar: [], cuzdan: { para: 1 } } }; D.sekme = 'adliye'; D.yigin = []; }, { BARO, G1: GAZ(false), G2: GAZ(true) });
    // Kendiliğinden açılan tanıtım pencereleri (ör. ekonomi rehberi) bu sınamanın dışında.
    await page.waitForTimeout(6000); await page.evaluate(() => { try { modalKapat(); } catch (_) {} });
    const cagri = ad => page.evaluate(a => (calls.find(c => c.ad === a) || {}).args, ad);
    const tasma = async y => assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'taşma ' + y + ' ' + w);
    await page.evaluate(() => ekranAc(() => baroEkrani()));
    await page.locator('.segment button', { hasText: 'Disiplin' }).click();
    await page.getByRole('button', { name: 'Kendiliğinden soruşturma aç' }).waitFor();
    assert.equal(await page.locator('#icerik img[src=x]').count(), 0); await tasma('disiplin');
    if (shot) await page.screenshot({ path: path.join(shot, `disiplin_${w}.png`) });
    await page.getByRole('button', { name: 'Kendiliğinden soruşturma aç' }).click();
    await page.selectOption('#baroSorAvukat', 'b'); assert.equal(await page.locator('#baroSorAvukat option').count(), 2);
    await page.fill('#baroSorMetin', 'Tekrarlanan büro reklamı yapıldı, konu bu.'); await page.fill('#baroSorKanit', 'Türkiye sohbeti 24 Aralık 20.00');
    if (shot) await page.screenshot({ path: path.join(shot, `sorusturma_${w}.png`) });
    await page.click('#baroSorGonder'); await page.waitForFunction(() => !document.querySelector('#baroSorGonder')); assert.equal((await cagri('baro_sorusturma_ac')).p_avukat, 'b');
    await page.getByRole('button', { name: 'Savunma ver' }).click(); await page.fill('#baroSavMetin', 'Tek duyuru yaptım, reklam değil.'); await page.click('#baroSavGonder');
    await page.waitForFunction(() => !document.querySelector('#baroSavGonder')); assert.equal((await cagri('baro_savunma_ver')).p_id, 7);
    await page.getByRole('button', { name: 'Karar ver' }).click(); assert.equal(await page.locator('#baroDisCeza option[value=isten_yasak_7]').count(), 0); await page.evaluate(() => modalKapat());
    await page.evaluate(() => ekranAc(() => gazeteEkrani(5))); await page.locator('[data-gaz-cek]').waitFor(); await tasma('gazete');
    if (shot) await page.screenshot({ path: path.join(shot, `gazete_${w}.png`), fullPage: true });
    await page.locator('[data-gaz-cek]').click(); await page.locator('#evet').click(); await page.waitForFunction(() => calls.some(c => c.ad === 'gazete_yazi_geri_cek'));
    await page.waitForFunction(() => !document.querySelector('[data-gaz-cek]')); assert.equal((await cagri('gazete_yazi_geri_cek')).p_yayin, 473);
    await page.close();
  }
  await br.close(); assert.deepEqual(hata, []); console.log('uc_oneri_arayuz: tamam');
})().catch(e => { console.error(e); process.exit(1); });
