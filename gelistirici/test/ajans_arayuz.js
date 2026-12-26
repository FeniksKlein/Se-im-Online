// Reklam ve anket ajansı ekranları + Gündem sponsorlu kart/anket. Ağ yok; yerel veritabanından alınmış gerçek RPC çıktıları.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node test/ajans_arayuz.js [ekran_goruntusu_klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8');
for (const m of html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)) new vm.Script(m[1]);
const FX = JSON.parse(fs.readFileSync(path.join(__dirname, 'veri/ajans_ornek.json'), 'utf8'));
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  try {
    for (const w of [320, 390, 768]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: w < 700, locale: 'tr-TR' });
      const errors = []; page.on('pageerror', e => errors.push(e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html.replace(/<script src="https:[^"]+"><\/script>/g, ''));
      await page.evaluate((FX) => {
        window.calls = []; window.FX = FX; window.kim = 'liste_gb';
        API = { rpc: async (ad, args) => {
          calls.push({ ad, args });
          if (ad === 'ajans_liste') return FX[window.kim];
          if (ad === 'ajans_yonetim' || ad === 'ajans_ayarla') return FX.yonetim;
          if (ad === 'ajans_gundem') return FX.gundem;
          if (ad === 'ajans_aday_cevap') return { tamam: true, odul: 700 };
          if (ad === 'ajans_aday_anketi') return { tamam: true };
          if (ad === 'ajans_anket_cevap') return { tamam: true, odul: 800 };
          if (['ajans_siparis', 'ajans_anket_yayimla', 'ajans_puanla'].includes(ad)) return { tamam: true };
          if (ad === 'ajans_kur') return { id: FX.yonetim.id };
          throw new Error('Beklenmeyen RPC: ' + ad);
        } };
        D.durum = { profil: { il_id: 35, kad: 'GenelBaskan', parti: null, makamlar: [], cuzdan: { para: 1000000 } } };
      }, FX);
      const sec = (s) => page.locator(s);
      const tik = async (s) => { await sec(s).first().click(); await page.waitForTimeout(80); };
      const onay = async () => { await page.waitForSelector('#evet'); await page.click('#evet'); await page.waitForTimeout(120); };
      const tasmaYok = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
      const foto = async (ad) => { if (shot) await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); };

      // ajans listesi ve sipariş (genel başkan)
      await page.evaluate(() => ekranAc(ajansMerkezEkrani)); await page.waitForSelector('.pz-grid');
      let t = await sec('#icerik').textContent();
      assert.match(t, /Kampanyanı gerçek oyunculara ulaştır/); assert.match(t, /Siparişlerim/); assert.match(t, /Ege Medya Ajans/);
      await tasmaYok('ajans'); await foto('ajans_merkez');
      await tik('button[onclick^="ajansSiparisModal"][onclick$="\'reklam\')"]');
      assert.match(await sec('#ajKaynak').textContent(), /parti kasası/);
      await page.fill('#ajMetin', 'Pazar günü Gündoğdu mitingimize bekliyoruz!'); await page.dispatchEvent('#ajMetin', 'input');
      assert.match(await sec('#ajOnizle').textContent(), /Gündoğdu/);
      await foto('ajans_reklam_modal');
      await tik('#ajSiparisBtn'); await page.waitForTimeout(150);
      let c = await page.evaluate(() => calls.find(x => x.ad === 'ajans_siparis'));
      assert.equal(c.args.p_tur, 'reklam'); assert.equal(c.args.p_kaynak, 'parti'); assert.equal(c.args.p_il, 35);
      await page.waitForSelector('.pz-grid');
      await tik('button[onclick^="ajansSiparisModal"][onclick$="\'anket\')"]'); await page.selectOption('#ajKaynak', 'kisi'); await tik('#ajSiparisBtn'); await page.waitForTimeout(150);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'ajans_siparis').pop()); assert.equal(c.args.p_tur, 'anket'); assert.equal(c.args.p_kaynak, 'kisi'); assert.equal(c.args.p_metin, null);
      // Cumhurbaşkanı adayı desteği anketi
      await page.waitForSelector('.pz-grid');
      await tik('button[onclick^="ajansSiparisModal"][onclick$="\'anket\')"]'); assert.ok(!(await sec('#ajAdayAlan').isVisible()));
      await page.selectOption('#ajSoru', 'aday'); assert.ok(await sec('#ajAdayAlan').isVisible());
      await page.fill('#ajAday', 'UyeAday'); assert.match(await sec('#ajSoruOn').textContent(), /UyeAday aday olsa oy verir misin/);
      await tasmaYok('aday modal'); await foto('ajans_aday_modal');
      await tik('#ajSiparisBtn'); await page.waitForTimeout(150);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'ajans_aday_anketi').pop()); assert.equal(c.args.p_aday, 'UyeAday');
      // sonuç, yayımla, puanla
      await page.waitForSelector('.pz-grid');
      if (await sec('.aj-cubuk').count()) {
        assert.match(await sec('#icerik').textContent(), /hata payı/);
        if (await sec('button[onclick^="ajansYayimla"]').count()) { await tik('button[onclick^="ajansYayimla"]'); await onay(); }
      }
      if (await sec('.aj-yildiz button').count()) { await tik('.aj-yildiz button:nth-child(4)'); c = await page.evaluate(() => calls.find(x => x.ad === 'ajans_puanla')); assert.equal(c.args.p_puan, 4); }
      // il değiştir
      await page.waitForSelector('.alan select');
      await page.selectOption('.alan select', ''); await page.waitForTimeout(150);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'ajans_liste').pop()); assert.equal(c.args.p_il, null);

      // ajans sahibi: yönetim
      await page.evaluate(() => { window.kim = 'liste_sahip'; ekranAc(() => ajansYonetimEkrani(FX.yonetim.id)); }); await page.waitForSelector('#ajKaydet');
      t = await sec('#icerik').textContent(); assert.match(t, /Bu hafta/); assert.match(t, /Fiyat listen/); assert.match(t, /Gelen işler/);
      assert.ok(await sec('#ajKaydet').isDisabled());
      await tik('#ajF button[data-v="3"]'); assert.ok(!(await sec('#ajKaydet').isDisabled()));
      await tasmaYok('yonetim'); await foto('ajans_yonetim');
      await tik('#ajKaydet'); c = await page.evaluate(() => calls.find(x => x.ad === 'ajans_ayarla')); assert.equal(c.args.p_fiyat, 3);

      // Gündem kartları (doğrudan HTML üreticisi)
      await page.evaluate(() => iskelet('Gündem', '<div id="g"></div>', {}));
      await page.evaluate(() => { D.sekme = 'gundem'; $('#icerik').insertAdjacentHTML('afterbegin', ajansGundemHtml(FX.gundem)); });
      t = await sec('#icerik').textContent(); assert.match(t, /Sponsorlu/); assert.match(t, /Bugün seçim olsa/); assert.match(t, /Kararsızım/);
      await tasmaYok('gundem'); await foto('ajans_gundem');
      await page.evaluate(() => { const o = toast; window.sonToast = []; window.toast = toast = (m, h) => { window.sonToast.push(m); return o(m, h); }; });
      await tik('#ajAnket .secenek button'); await page.waitForTimeout(120);
      assert.equal(await sec('#ajAnket').count(), 0);
      assert.match((await page.evaluate(() => window.sonToast)).join(' '), /800/);
      await page.evaluate(() => { document.querySelectorAll('.toast').forEach(x => x.remove()); $('#icerik').innerHTML = ajansGundemHtml({ aday_anket: { id: 9, ajans: 'Ege Medya', hedef: 'Türkiye', odul: 700, aday: 'Mehmet Yılmazoğlu', parti: 'ABC' } }) + ajansIsHtml({ id: 9, tur: 'anket', il: 'Tüm Türkiye', aday: 'Mehmet Yılmazoğlu', durum: 'bitti', benim: true, ajans: 'Ege Medya', ucret: 1000, kaynak: 'kisi', sonuc: { n: 20, aday: 'Mehmet Yılmazoğlu', evet_yuzde: 62.5, hayir_yuzde: 37.5, kararsiz_yuzde: 20, hata: 21.9 } }); });
      t = await sec('#icerik').textContent(); assert.match(t, /Mehmet Yılmazoğlu \(ABC\) aday olsa/); assert.match(t, /Evet%62,5/); assert.match(t, /Sorulan aday/);
      await tasmaYok('aday kart'); await foto('ajans_aday_kart');
      await tik('#ajAnket .secenek button'); await page.waitForTimeout(120);
      c = await page.evaluate(() => calls.filter(x => x.ad === 'ajans_aday_cevap').pop()); assert.equal(c.args.p_cevap, 'evet'); assert.equal(await sec('#ajAnket').count(), 0);
      // XSS: reklam metni düz yazı
      const kotu = await page.evaluate(() => ajansGundemHtml({ reklam: { metin: '<img src=x onerror=window.xss=1>', kim: '<b>x</b>', ajans: 'A' } }));
      assert.ok(!kotu.includes('<img') && !kotu.includes('<b>x'));

      // ilişkili ajans: parti onayıyla sipariş
      await page.evaluate(() => {
        const l = JSON.parse(JSON.stringify(FX.liste_gb)), a = l.ajanslar[0];
        Object.assign(a, { benim: true, iliskili: true, iliskili_reklam: 92000, iliskili_anket: 98000, dolu: 0 }); l.iliskili_kalan = 440975;
        window.ORNEK = { id: 7, tur: 'reklam', ajans: 'Prestij', il: 'Tüm Türkiye', parti: 'MKP', veren: 'Genel Başkan', metin: '<img src=x>Bize katıl', ucret: 92000, bit: '2030-03-04T10:00:00+03:00', durum: 'bekliyor', gerek: 2, evet: 1, oyum: null, onaylayabilir: true, benim: false };
        l.onaylar = [ORNEK]; FX.iliskili = l; window.kim = 'iliskili'; const eski = API.rpc;
        API.rpc = async (ad, args) => { if (ad === 'ajans_onay_islem') { calls.push({ ad, args }); return { durum: 'onaylandi' }; } const r = await eski(ad, args); return ad === 'ajans_siparis' ? { onay_bekliyor: true } : r; };
        ekranAc(ajansMerkezEkrani);
      });
      await page.waitForSelector('.aj-onay'); await tasmaYok('onay'); await foto('ajans_onay');
      assert.match(await sec('.aj-onay').textContent(), /1\/2 onay/); assert.equal(await sec('.aj-onay img').count(), 0);
      await tik('button[onclick^="ajansSiparisModal"][onclick$="\'reklam\')"]');
      assert.match(await sec('#ajSiparisBtn').textContent(), /Onaya gönder.*92/); assert.equal(await sec('#ajKaynak option[value="kisi"]').count(), 0);
      await foto('ajans_onay_modal'); await page.fill('#ajMetin', 'Partimize katılın, birlikte kazanalım'); await tik('#ajSiparisBtn'); await page.waitForTimeout(200);
      assert.match((await page.evaluate(() => window.sonToast)).join(' '), /Onaya gönderildi/);
      await page.waitForSelector('.aj-onay'); await tik('.aj-onay .btn'); await onay();
      c = await page.evaluate(() => calls.filter(x => x.ad === 'ajans_onay_islem').pop()); assert.deepEqual(c.args, { p_onay: 7, p_islem: 'evet' });
      await page.evaluate(() => { $('#icerik').innerHTML = ajansGundemHtml({ onaylar: [ORNEK] }); }); assert.equal(await sec('.aj-onay.aj-ek').count(), 1);
      await tik('.aj-onay .btn.ikinci'); await page.waitForTimeout(150); assert.equal(await sec('.aj-onay').count(), 0);

      // giriş noktaları
      await page.evaluate(() => iskelet('Hayat', '<div class="vit-ana-izgara"></div>', {}));
      assert.equal(await sec('.vit-ana-izgara .aj-ek2').count(), 1);
      await page.evaluate(() => iskelet('Ekonomi merkezi', '<div class="br-git"></div>', {}));
      assert.equal(await sec('.br-git .aj-git').count(), 1);
      assert.equal(await page.evaluate(() => vitSektor.ajans), 'Reklam ve Anket Ajansı');

      assert.deepEqual(errors, [], `${w}px sayfa hataları`);
      await page.close();
      console.log(`  ✓ ${w}px: ajans listesi, reklam/anket siparişi, sonuç-yayımla-puanla, il seçimi, ajans yönetimi, Gündem sponsorlu kart ve anket, XSS, giriş noktaları`);
    }
    console.log('ajans_arayuz: tamam');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
