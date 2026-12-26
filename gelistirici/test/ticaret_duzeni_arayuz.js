// 14.12.2026 arayüz testi: kurultay imza paneli, fabrika satış rehberi, Elektronik Mağazası yerli tedarik,
// borsada çarşı karşılaştırması, kuyumcu NPC özeti. Sahte sunucu, ağ yok. Önce: node gelistirici/build/derle.js
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/ticaret_duzeni_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = [];
  const iso = x => new Date(x).toISOString(), simdi = Date.now();
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]);
    if (fn === 'durum') return { profil: { kad: 'oyuncu', il_id: 34, parti: { id: 2, kisa: 'MBP' }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(simdi) };
    if (fn === 'sos_parti_imza_durum') return { parti_id: 2, uye_sayisi: 164, aktif_uye: 164, esik: 66, uyeyim: true, uyelik_bas: iso(simdi - 864e5), imza_hakkim: false, acma_hakkim: false, imza_gun: 3, acma_gun: 7, kilit: null,
      kural: 'Olağanüstü kurultay için partiye kayıtlı ve son 3 günde aktif olmuş üyelerin %40\'ının imzası gerekir. İmza kampanyasını en az 7 gündür partide olan üye başlatır; imza vermek için en az 3 gündür partide olmak gerekir.',
      kampanya: { id: 5, bas: iso(simdi - 36e5), bit: iso(simdi + 2e8), durum: 'acik', imza: 12, imzaladim: false } };
    if (fn === 'fabrika_satis_rehberi') return { grup: 'teknoloji', il: 'Manisa', elektronik_alis: 11291.45,
      stok: [{ urun: 'telefon', ad: 'Akıllı telefon', adet: 20, fiyat: 14000, maliyet: 9500, esdeger: 1.4532 }, { urun: 'powerbank', ad: 'Powerbank', adet: 144, fiyat: 1900, maliyet: 730, esdeger: 0.1223 }],
      toptanci: { acik: true, bekleme_saat: 3, marj: 15 },
      alicilar: [{ id: 1, ad: 'Çok Uzun Adlı Bir Elektronik Mağazası Anonim Şirketi', il: 'Manisa', tur: 'elektronik', sahip: 'Oğuzhan', ayni_il: true }, { id: 2, ad: 'Gross Erciyes', il: 'Kayseri', tur: 'market', sahip: 'Muss', ayni_il: false }],
      alici_sayisi: 68, son_duyuru: null, duyuru_hakki: true, sonraki_duyuru: null };
    if (fn === 'fabrika_magazalara_duyur') return { alici: 42, sonraki: iso(simdi + 864e5) };
    if (fn === 'elektronik_yerli_saticilar') return { sistem_alis: 11225.06, tavan: 12347.57, yonetici: true, hedefler: [{ kod: 'elektronik', ad: 'Elektronik ürün', alis: 11225.06, tavan: 12347.57 }, { kod: 'tek_laptop', ad: 'Dizüstü bilgisayar', alis: 26000, tavan: 28600 }, { kod: 'tek_ev_aleti', ad: 'Küçük ev aleti', alis: 2000, tavan: 2200 }], saticilar: [
      { fabrika: 323, ad: 'NiğTech', il: 'Niğde', sahip: 'tetik51', urun: 'powerbank', urun_ad: 'Powerbank', adet: 10, fiyat: 850, esdeger: 0.1223, esdegerler: { elektronik: 0.1223, tek_laptop: 0.0523, tek_ev_aleti: 0.6667 }, birim: 6950.12, asgari: 9, uygun: true },
      { fabrika: 400, ad: 'Pahalı Tekno', il: 'İzmir', sahip: 'x', urun: 'telefon', urun_ad: 'Akıllı telefon', adet: 3, fiyat: 24000, esdeger: 1.4532, birim: 16515, asgari: 1, uygun: false }] };
    if (fn === 'elektronik_yerli_tedarik_hedef') return { alinan: 9, elektronik_stok: 1, tutar: 7650, birim: 7650, sistem: 11225 };
    if (fn === 'piyasa_durum') return { saat: iso(simdi), cuzdan: 50000, makro: {}, islemler: [], varliklar: [
      { kod: 'ALTIN', ad: 'Gram Altın / TL', sinif: 'altin', fiyat: 5824.85, onceki: 5820, degisim: 0.08, komisyon_orani: 1.5, banka_alis: 5912.22, carsi: { fiyat: 5880.1, dukkan: 'Niziplioğlu Kuyumculuk', il: 'Şanlıurfa', sayi: 5 }, miktar: 2, maliyet: 9000, deger: 11649.7, gecmis: [5800, 5824] },
      { kod: 'TEKNO', ad: 'Teknoloji Hisseleri', sinif: 'hisse', fiyat: 204.5, onceki: 204.1, degisim: 0.2, komisyon_orani: 0.3, banka_alis: 205.1, carsi: null, miktar: 0, maliyet: 0, deger: 0, gecmis: [] }] };
    if (fn === 'meslek_panel') return { cuzdan: 1e5, banka_komisyon: { altin: 1.5, doviz: 1 },
      kurlar: ['USD', 'EUR', 'GBP', 'CHF', 'ALTIN'].map(k => ({ kod: k, fiyat: k === 'ALTIN' ? 5824.85 : 49.2, kaynak: 'Oyun piyasası', veri_tarihi: iso(simdi), guncelleme: iso(simdi) })),
      dukkanlar: [{ id: 9, ad: 'Benim Kuyumcum', tur: 'kuyumcu', il_id: 62, il: 'Tunceli', makas: 0.85, komisyon: 0.75, benim: true, kasa: 453547, stok: { ALTIN: 161 }, npc_7g: { satis: 120000, alis: 40000, islem: 30 } },
                  { id: 7, ad: 'Niziplioğlu Kuyumculuk', tur: 'kuyumcu', il_id: 63, il: 'Şanlıurfa', makas: 0.5, komisyon: 0.2, benim: false, stok: { ALTIN: 3 } }],
      portfoy: {}, islemler: [{ id: 1, dukkan_id: 9, kod: 'ALTIN', yon: 'npc_al', tutar: 11800, miktar: 2, tarih: iso(simdi) }] };
    return null;
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1500 } });
    p.on('pageerror', e => { if (/fabrika|elektronik|sosParti|piyasa|meslek/i.test(String(e.stack))) kotu.push(gen + ' ' + e.message); });
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(2500);
    await p.evaluate(async () => { try { modalKapat(); } catch (_) {} API = window.API_TEST; D.durum = await API.rpc('durum'); __son = []; });
    const tasma = sec => p.evaluate(s => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll(s + ' *')].filter(e => e.getBoundingClientRect().right > w + 1).length; }, sec);

    // 1) Kurultay imza paneli: kural metni, 3 gün şartı, düğme gizli
    await p.evaluate(() => ekranAc(() => sosPartiPanel(2))); await p.waitForTimeout(400);
    let t = await p.locator('#app').innerText();
    assert.match(t, /%40/); assert.match(t, /en az 3 gündür partide olmalısın/); assert.match(t, /Gerekli imza \(%40\)\s*66/);
    assert.equal(await p.locator('button:has-text("İmza ver")').count(), 0, 'hakkı yokken imza düğmesi görünmemeli');
    assert.equal(await tasma('#app .kart'), 0, gen + ' imza taşma'); await p.screenshot({ path: `${klasor}/${gen}_imza.png` });

    // 2) Fabrika satış rehberi
    await p.evaluate(() => { iskelet('Fabrika', '<div id="sm_satis_rehber" data-sirket="5"></div>', { geri: true }); fabrikaSatisRehberiYukle(5); });
    await p.waitForFunction(() => /nereye satarsın/i.test(document.getElementById('sm_satis_rehber').innerText));
    t = await p.locator('#sm_satis_rehber').innerText();
    assert.match(t, /68 alıcı mağaza/); assert.match(t, /Toptancı Hali/); assert.match(t, /3 saat/); assert.match(t, /%15/);
    assert.match(t, /Akıllı telefon · senin fiyatın/); // elektronik tavanı satırı
    await p.click('#sm_satis_rehber button:has-text("Mağazalara duyur")'); await p.waitForTimeout(200);
    await p.click('#modal .btn.altin, #modal button:has-text("Duyur")').catch(() => {});
    await p.waitForFunction(() => __son.some(x => x[0] === 'fabrika_magazalara_duyur'), null, { timeout: 4000 });
    assert.equal(await tasma('#sm_satis_rehber'), 0, gen + ' rehber taşma'); await p.screenshot({ path: `${klasor}/${gen}_rehber.png`, fullPage: true });

    // 3) Elektronik Mağazası yerli tedarik
    await p.evaluate(() => ekranAc(() => elektronikYerliEkrani(77))); await p.waitForTimeout(400);
    t = await p.locator('#app').innerText();
    assert.match(t, /NiğTech/); assert.match(t, /sistemden ucuz/); assert.match(t, /Bu fiyattan alınamaz/); assert.match(t, /satın alırken seçip/);
    assert.equal(await p.locator('button:has-text("Bu üründen satın al")').count(), 1);
    await p.click('button:has-text("Bu üründen satın al")'); await p.waitForSelector('#eyAdet');
    await p.fill('#eyAdet', '9'); await p.waitForTimeout(100);
    assert.match(await p.locator('#eyOnizleme').innerText(), /1 Elektronik ürün/);
    await p.screenshot({ path: `${klasor}/${gen}_yerli_modal.png` });
    assert.equal(await p.locator('#eyHedef option[value=tek_laptop]').getAttribute('disabled') !== null, true, 'stok yetmeyen seçenek kapalı olmalı');
    await p.selectOption('#eyHedef', 'tek_ev_aleti'); assert.match(await p.locator('#eyOnizleme').innerText(), /6 Küçük ev aleti/);
    await p.click('#eyOk'); await p.waitForFunction(() => __son.some(x => x[0] === 'elektronik_yerli_tedarik_hedef'), null, { timeout: 4000 });
    assert.deepEqual(await p.evaluate(() => __son.find(x => x[0] === 'elektronik_yerli_tedarik_hedef')[1]), { p_magaza: 77, p_fabrika: 323, p_urun: 'powerbank', p_adet: 9, p_hedef: 'tek_ev_aleti' });
    assert.equal(await tasma('#app .kart'), 0, gen + ' yerli taşma'); await p.screenshot({ path: `${klasor}/${gen}_yerli.png`, fullPage: true });

    // 4) Borsa: banka makası ve çarşı
    await p.evaluate(() => ekranAc(piyasaEkrani)); await p.waitForTimeout(400);
    t = await p.locator('#app').innerText();
    assert.match(t, /Bankadan alış \(komisyon %1,5 dahil\)/); assert.match(t, /Çarşıda en uygun · Niziplioğlu/); assert.match(t, /altında %1,5, dövizde %1/);
    assert.equal(await tasma('#app .kart'), 0, gen + ' borsa taşma'); await p.screenshot({ path: `${klasor}/${gen}_borsa.png`, fullPage: true });
    await p.click('button[data-piyasa-kod="ALTIN"][data-piyasa-yon="al"]'); await p.waitForSelector('#pTutar');
    assert.match(await p.locator('#modal').innerText(), /%1,5 komisyon/); await p.evaluate(() => modalKapat());

    // 5) Çarşı: il adı, banka karşılaştırması, NPC özeti, işlem adı
    await p.evaluate(() => ekranAc(() => meslekOfisEkrani('pazar'))); await p.waitForTimeout(400);
    t = await p.locator('#app').innerText(); assert.match(t, /Şanlıurfa/); assert.match(t, /Bankada \(Yatırım Borsası\) altın %1,5/);
    await p.evaluate(() => meslekOfisEkrani('dukkan')); await p.waitForTimeout(400);
    t = await p.locator('#app').innerText(); assert.match(t, /Halka satış · son 7 gün/); assert.match(t, /08\.00–22\.00/);
    await p.evaluate(() => meslekOfisEkrani('portfoy')); await p.waitForTimeout(400);
    assert.match(await p.locator('#app').innerText(), /halka satış/);
    assert.equal(await tasma('#app .kart'), 0, gen + ' çarşı taşma'); await p.screenshot({ path: `${klasor}/${gen}_carsi.png`, fullPage: true });
    await p.close();
  }
  await b.close();
  assert.deepEqual(kotu, []);
  console.log('TAMAM ticaret_duzeni_arayuz');
})().catch(e => { console.error(e); process.exit(1); });
