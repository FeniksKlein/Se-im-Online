// Afet ve Sigorta Merkezi ekranı. Ağ yok; sunucudaki afet_merkezi_panel çıktısının biçimiyle aynı örnek veri.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node test/afet_merkezi_arayuz.js [ekran_goruntusu_klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8');
const shot = process.argv[2];

const PANEL = {
  simdi: new Date().toISOString(),
  ilim: 'İstanbul',
  acik: [{
    id: 7, il: 'İstanbul', il_id: 34, olay: 'Sel felaketi', kademe: 4, durum: 'mudahale',
    mudahale_son: new Date(Date.now() + 4 * 3600000).toISOString(),
    hasar_zamani: new Date(Date.now() + 4 * 3600000).toISOString(),
    azaltma: 0.18, bagis_fon: 125000, etkilenen: 0, zarar: 0, tazminat: 0,
    bel_yetkim: true, vali_yetkim: false,
    verilen: [{ makam: 'vali', ad: 'AFAD arama kurtarma seferberliği', kisi: 'Ahmet Vali', maliyet: 0.672 }],
    bagiscilar: [{ kisi: 'Mehmet Emin Çelik', tutar: 100000 }, { kisi: 'Uygar Z.', tutar: 25000 }]
  }],
  katalog: [
    { kod: 'bel_ekip', makam: 'bel', ad: 'Belediye ekipleri ve iş makinesi sevki', aciklama: 'İtfaiye ve fen işleri sevk edilir.', azaltma: 0.12, gun_kat: 0.6 },
    { kod: 'bel_barinma', makam: 'bel', ad: 'Geçici barınma ve yardım dağıtımı', aciklama: 'Çadır alanı kurulur, yardım dağıtılır.', azaltma: 0.2, gun_kat: 1.2 },
    { kod: 'afad_ekip', makam: 'vali', ad: 'AFAD arama kurtarma seferberliği', aciklama: 'AFAD ekipleri görevlendirilir.', azaltma: 0.18, gun_kat: 0.8 },
    { kod: 'afad_genis', makam: 'vali', ad: 'Geniş çaplı müdahale ve acil ödenek', aciklama: 'Komşu illerden takviye.', azaltma: 0.28, gun_kat: 1.6 }
  ],
  gecmis: [{ il: 'Konya', olay: 'Fırtına', kademe: 2, gun: '2026-12-10', etkilenen: 6, zarar: 184000, tazminat: 42000, azaltma: 0.12 }],
  sirketlerim: [
    { id: 151, ad: 'Boğaziçi Tekstil', sermaye: 2400000, kasa: 860000, il: 'İstanbul', teminat_tavan: 3600000, police: null },
    { id: 166, ad: 'Marmara Lojistik', sermaye: 900000, kasa: 310000, il: 'İstanbul', teminat_tavan: 1350000, police: { teminat: 500000, prim: 10000, bit: new Date(Date.now() + 2 * 86400000).toISOString() } }
  ],
  sigortacilar: [{ id: 904, ad: 'Anadolu Güven Sigorta', kasa: 7400000, teminat_yuku: 1500000 }],
  hasarlarim: [{ sirket: 'Boğaziçi Tekstil', olay: 'Yangın hasarı', gun: '2026-12-14', zarar: 146020, tazminat: 0, odenen: 0 }]
};

(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  try {
    for (const w of [320, 390, 768]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: w < 700, locale: 'tr-TR' });
      const errors = []; page.on('pageerror', e => errors.push(e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html.replace(/<script src="https:[^"]+"><\/script>/g, ''));
      await page.evaluate((PANEL) => {
        window.calls = [];
        API = { rpc: async (ad, args) => {
          calls.push({ ad, args });
          if (ad === 'afet_merkezi_panel') return PANEL;
          if (ad === 'afet_mudahale_uygula') return { tamam: true, secim: args.p_secim, maliyet: 1.0079, kaynak: 'belediye', azaltma: 0.38 };
          if (ad === 'afet_bagis_yap') return { tamam: true, tutar: args.p_tutar, fon: 135000 };
          if (ad === 'sigorta_isletme_police_al2') return { id: 12, prim: Math.max(300, Math.round(args.p_teminat * (args.p_gun === 7 ? 0.04 : 0.02))), teminat: args.p_teminat, gun: args.p_gun };
          throw new Error('Beklenmeyen RPC: ' + ad);
        } };
        D.durum = { profil: { il_id: 34, kad: 'ArvenTora', parti: null, makamlar: [{ tur: 'bel', il_id: 34 }], cuzdan: { para: 5000000 } } };
      }, PANEL);

      const sec = (s) => page.locator(s);
      const tasmaYok = async (ad) => {
        const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
        assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`);
      };
      const foto = async (ad) => { if (shot) await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`), fullPage: true }); };

      // Ekran açılır ve afet, poliçe, hasar bölümleri görünür.
      await page.evaluate(() => afetMerkeziAc());
      await page.waitForSelector('#icerik .kart');
      let t = await sec('#icerik').textContent();
      assert.match(t, /Afet ve sigorta/);
      assert.match(t, /Sel felaketi/);
      assert.match(t, /Şiddet 4\/5/);
      assert.match(t, /AFAD arama kurtarma seferberliği/);      // valinin verdiği karar listelenir
      assert.match(t, /Geçici barınma ve yardım dağıtımı/);     // belediye başkanına açık seçenek
      assert.doesNotMatch(t, /Geniş çaplı müdahale/);           // vali kararı zaten verildi, tekrar sunulmaz
      assert.match(t, /Boğaziçi Tekstil/);
      assert.match(t, /Marmara Lojistik/);
      assert.match(t, /Anadolu Güven Sigorta/);
      assert.match(t, /Hasar dosyalarım/);
      await tasmaYok('afet_merkez'); await foto('afet_merkez');

      // Müdahale kararı
      await sec('button[onclick^="afetMudahaleAc(7,\'bel_barinma\'"]').first().click();
      await page.waitForSelector('#afMdBtn');
      assert.match(await sec('#modal').textContent(), /belediye kasasından/);
      await page.click('#afMdBtn');
      await page.waitForTimeout(150);
      let c = await page.evaluate(() => calls.filter(x => x.ad === 'afet_mudahale_uygula'));
      assert.equal(c.length, 1);
      assert.equal(c[0].args.p_secim, 'bel_barinma');

      // Bağış
      await sec('button[onclick^="afetBagisAc(7"]').first().click();
      await page.waitForSelector('#afBgTutar');
      await page.fill('#afBgTutar', '50000');
      await page.click('#afBgBtn');
      await page.waitForTimeout(150);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'afet_bagis_yap'));
      assert.equal(c.length, 1);
      assert.equal(c[0].args.p_tutar, 50000);

      // Poliçe: teminat tavanı aşılamaz, 7 gün primi %4
      await sec('button[onclick^="afetPoliceAc(151"]').first().click();
      await page.waitForSelector('#afPlT');
      await page.fill('#afPlT', '9999999'); await page.dispatchEvent('#afPlT', 'input');
      assert.equal(await page.evaluate(() => document.getElementById('afPlBtn').disabled), true, 'tavan üstü teminat engellenmeli');
      await page.fill('#afPlT', '1000000'); await page.dispatchEvent('#afPlT', 'input');
      await page.selectOption('#afPlG', '7');
      assert.match(await sec('#afPlBilgi').textContent(), /40\.000 ₺/);
      assert.equal(await page.evaluate(() => document.getElementById('afPlBtn').disabled), false);
      await page.click('#afPlBtn');
      await page.waitForTimeout(150);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'sigorta_isletme_police_al2'));
      assert.equal(c.length, 1);
      assert.deepEqual({ t: c[0].args.p_teminat, g: c[0].args.p_gun, s: c[0].args.p_sigortaci }, { t: 1000000, g: 7, s: 904 });
      await tasmaYok('afet_police'); await foto('afet_police');

      assert.deepEqual(errors, [], 'sayfa hatası: ' + errors.join(' | '));
      await page.close();
    }
    console.log('afet_merkezi_arayuz: tamam');
  } finally { await browser.close(); }
})();
