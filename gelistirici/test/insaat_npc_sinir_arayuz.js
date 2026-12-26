// İnşaat ekranı: haftalık NPC kâr sınırı ve kasaya girecek para; Büyükelçiler Kurulu kanalı. Ağ yok, sahte RPC.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const shot = process.argv[2];
(async () => {
  const br = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) }); const hata = [];
  try { for (const w of [390, 320]) {
    const page = await br.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hata.push(e.message)); await page.route('**/*', r => r.abort()); await page.setContent(html);
    await page.waitForFunction(() => typeof sirketTekSirketEkrani === 'function');
    const ac = async (sinir, eski) => { await page.evaluate(([sinir, eski]) => {
      const b = (id, o) => Object.assign({ id, tur: 'daire', sira: id, m2: 110, fiyat: 299990, satildi: false, npc_tavan: 361240, npc_ideal: 288992, npc_asiyor: false }, o);
      let bol = [b(1, { npc_net: { net: 193714.33, vergi: 27364, zarar: false, kesinti: 78911.67, maliyet: 192661.33 } }),
        b(2, { fiyat: 190000, npc_net: { net: 172727, vergi: 17273, zarar: true, kesinti: 0, maliyet: 192661.33 } }), b(3, { satildi: true, npc_net: null })];
      if (eski) bol = bol.map(x => { const y = { ...x }; delete y.npc_net; return y; });
      D.durum = { simdi: new Date().toISOString(), profil: { kad: 'D', il_id: 35, makamlar: [], cuzdan: { para: 1 } } };
      API = { rpc: async ad => ad === 'ortak_sirket_panel' ? { sirketler: [{ id: 981, ad: 'Deneme Yapı', sektor: 'insaat', kasa: 403499, sermaye: 900000, benim_pay: 50, ortaklar: [] }] }
        : ad === 'sirket_yerleri' ? { yonetici: true, merkez: { il: 'İzmir', il_id: 35 }, subeler: [] }
        : ad === 'sirket_insaat_portfoyu' ? { arsalar: [], npc_sinir: sinir, projeler: [{ id: 1, ad: 'Gazi Konutları', il: 'İzmir', daire: 3, dukkan: 0, maliyet: 373860, bitis: new Date().toISOString(), tamamlandi: true, satilan: 1, bolumler: bol }] } : null };
      return sirketTekSirketEkrani(981, 'insaat'); }, [sinir, eski]);
      await page.evaluate(() => document.querySelectorAll('#app details').forEach(d => d.open = true)); return page.evaluate(() => document.querySelector('#app').innerText); };
    let m = await ac({ tavan: 93205, kalan: 1145, acilis: { zaman: '2026-12-27T15:03:08Z', tutar: 32209.33 } });
    assert.match(m, /haftalık kâr sınırı/); assert.match(m, /93\.205/); assert.match(m, /27 Aralık.*18:03.*32\.209/); assert.match(m, /Kasaya girecek/); assert.match(m, /193\.714/); assert.match(m, /karşılamıyor/);
    assert.equal(await page.locator('[data-npc-net]').count(), 1);
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth - innerWidth) <= 1, 'taşma');
    const foto = async ad => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(4500); await page.screenshot({ path: `${shot}/${ad}_${w}.png` }); } };
    await page.evaluate(() => document.querySelector('[data-npc-sinir]').scrollIntoView()); await foto('insaat');
    await page.evaluate(() => document.querySelector('[data-npc-net]').scrollIntoView({ block: 'center' })); await foto('bolum');
    m = await ac({ tavan: 93205, kalan: 0, acilis: null }); assert.match(m, /Sınır doldu/);
    m = await ac(undefined, true); assert.doesNotMatch(m, /haftalık kâr sınırı|Kasaya girecek|undefined|NaN/);
    // Büyükelçiler Kurulu: listede Devlet başlığında görünür, resmî oturum olarak açılır; üye olmayana hiç görünmez.
    const sohbet = async uye => page.evaluate(async uye => {
      const k = [['genel', 'Türkiye Meydanı'], ['meclis', 'TBMM Genel Kurulu']].concat(uye ? [['elciler', 'Büyükelçiler Kurulu']] : []).map(([kanal, baslik]) => ({ kanal, baslik, kilit: null, yazabilir: true, okunmamis: 0, son: null, cevrimici: null, sinyal: 'sohbet:' + kanal }));
      API = { rpc: async ad => ad === 'sohbet_ozet' ? { cevrimici: 5, toplam_okunmamis: 0, kanallar: k } : ad === 'ozel_liste' ? [] : ad === 'sohbet_oku' ? { baslik: 'Büyükelçiler Kurulu', mesajlar: [], yazabilir: true } : null };
      D.sekme = 'sohbet'; D.yigin = []; await sekmeAc('sohbet'); await new Promise(r => setTimeout(r, 400));
      const b = [...document.querySelectorAll('#app button, #app [role=tab]')].find(x => /^Kanallar/.test(x.innerText.trim())); if (b) b.click(); await new Promise(r => setTimeout(r, 400));
      return document.querySelector('#app').innerText; }, uye);
    assert.doesNotMatch(await sohbet(false), /Büyükelçiler/); assert.match(await sohbet(true), /Büyükelçiler Kurulu/);
    await page.evaluate(() => { ekranAc(() => sohbetTasarim.kanal('elciler')); }); await page.waitForSelector('.shk-kanal'); await page.waitForTimeout(500);
    const kt = await page.evaluate(() => document.body.innerText); assert.match(kt, /Dışişleri Bakanlığı/i); assert.match(kt, /Kurul henüz toplanmadı/); await foto('elciler');
    await page.close(); } assert.deepEqual(hata, []); console.log('insaat_npc_sinir OK'); } finally { await br.close(); }
})().catch(e => { console.error(e); process.exit(1); });
