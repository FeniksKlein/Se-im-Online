// 25.12.2026 · Makam görevleri + Masandaki Dosya arayüz testi. Ağ yok; sahte RPC; kurgusal isimler; 390 ve 320 px; bütün makamlar.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/makam_dosya_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const KAT = JSON.parse(fs.readFileSync(path.join(__dirname, 'makam_gorev_katalog.json'), 'utf8'));
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = []; let gorulen = 0;
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_GOREV_ANKET && window.SO_DK && window.makamDosyaYukle);
      await page.evaluate((KAT) => {
        const S = dk => new Date(Date.now() + dk * 6e4).toISOString(), k = v => JSON.parse(JSON.stringify(v));
        window.calls = [];
        window.ROL_ = Object.keys(KAT).map(m => ({ makam: m, unvan: m === 'vali' ? 'Muğla Valisi' : 'Kahramanmaraş ' + m, il_id: 48, il: 'Muğla', bakanlik: '1', kasa: 5, kasa_tl: null, programlar: KAT[m].map((p, i) => Object.assign({}, p, { hazir: i % 3 === 1 ? S(500) : null })) }));
        window.DOSYA = { acik: true, karne: { cevap: 4, iyi: 3, cevapsiz: 1, unvan: 'Çaylak Yönetici', sonraki: { ad: 'Deneyimli Yönetici', kalan: 5 } },
          dosya: { id: 7, makam: 'bakan', unvan: 'Hazine ve Maliye Bakanı', baslik: 'Kapanmayan hesap', metin: 'Müfettişlerin yıllardır kapanmamış büyük bir vergi dosyası buldu.', bitis: S(900),
            secenekler: [{ m: 'Yemeği reddet, dosyayı işleme al', risk: 'güvenli' }, { m: 'Hızlı ödeme karşılığı indirim öner', risk: 'dengeli' }, { m: 'Benzer bütün dosyaları tarat', risk: 'riskli' }] },
          gecmis: [{ baslik: 'Bütçede kırmızı kalem', zaman: S(-1500), iyi: true, secim: 'Makam araçlarını azalt', sonuc: 'Kurumda artık servis kullanılıyor.', etki: { hazine: 1.2 } }] };
        API = { rpc: async (ad, a) => { calls.push({ ad, args: a });
          if (ad === 'kurum_anket_ozet') return { bekleyen: 0, gorev: true, dosya: DOSYA.dosya ? { baslik: DOSYA.dosya.baslik, bitis: DOSYA.dosya.bitis } : null };
          if (/^resmi_program_/.test(ad)) return { makamlar: k(ROL_), acik: [], akis: [], nisanlarim: [] };
          if (ad === 'makam_dosyam') return k(DOSYA);
          if (ad === 'makam_dosya_cevap') { DOSYA.dosya = null; DOSYA.karne.cevap++; DOSYA.karne.iyi++; return { iyi: true, sonuc: 'Vergi cezasıyla tahsil edildi.', etki: { hazine: 3 }, karne: DOSYA.karne }; }
          return []; } };
        D.durum = D.durum || {}; D.durum.profil = { id: 'b', kad: 'ben', ad_soyad: 'Ben Kendim', il_id: 48, il: { id: 48, ad: 'Muğla' } };
        const g = document.getElementById('giris'); if (g) g.style.display = 'none';
      }, KAT);
      await page.evaluate(() => window.gorevMasasiAc());
      await page.waitForSelector('#gaMasa .mdYer .ed-sec');
      const tasma = async ad => {
        const r = await page.evaluate(() => { const o = [], W = document.documentElement.clientWidth; document.querySelectorAll('#gaMasa *').forEach(e => { if (e.closest('.ga-tab') || e.closest('details:not([open])')) return; const b = e.getBoundingClientRect(); if (b.width && b.right > W + 1) o.push(e.className + ' ' + Math.round(b.right)); }); return o.slice(0, 3); });
        assert.deepEqual(r, [], w + ' px taşma: ' + ad + ' ' + r);
        const kucuk = await page.evaluate(() => [...document.querySelectorAll('#gaMasa button,#gaMasa summary')].filter(b => { const r = b.getBoundingClientRect(); return r.width && r.height < 43.5; }).map(b => b.className + b.textContent.slice(0, 20)));
        assert.deepEqual(kucuk, [], w + ' küçük dokunma alanı: ' + kucuk);
      };
      if (shot) await page.screenshot({ path: path.join(shot, `masa-${w}.png`), fullPage: false });
      const roller = Object.keys(KAT);
      for (let i = 0; i < roller.length; i++) {
        await page.evaluate(n => document.querySelector(`[data-ga-rol="${n}"]`).click(), i);
        await page.waitForTimeout(30);
        const y = await page.evaluate(() => { const g = document.querySelector('#gaMasa'); return { rol: g.querySelector('.ga-rol small').textContent, p: (g.querySelector('.ga-rol p') || {}).textContent, prog: g.querySelectorAll('.dk-prog').length, bek: g.querySelectorAll('.dk-bekleyen .dk-prog').length, gelir: g.querySelectorAll('.dk-gelir').length }; });
        assert.notEqual(y.rol, 'Makam', roller[i] + ' tanımsız');
        assert.ok(y.p && !/undefined/.test(y.p), roller[i] + ' tanımı yok');
        if (roller[i] !== 'vali') { assert.equal(y.prog, KAT[roller[i]].length, roller[i]); assert.ok(y.bek > 0); gorulen += y.prog; }
        if (roller[i] === 'cb') assert.ok(y.gelir >= 2, 'gelir etiketi');
        await tasma(roller[i]);
        if (shot && roller[i] === 'dernek_bsk') await page.screenshot({ path: path.join(shot, `dernek-${w}.png`), fullPage: false });
        if (shot && roller[i] === 'bakan') { await page.evaluate(() => document.querySelector('.dk-gelir').scrollIntoView({ block: 'center' })); await page.screenshot({ path: path.join(shot, `bakan-${w}.png`) }); }
      }
      await page.evaluate(() => { document.querySelector('.mdYer').scrollIntoView(); document.querySelectorAll('.mdYer .ed-sec')[0].click(); });
      await page.waitForSelector('.mdYer .ed-son.iyi');
      const s = await page.textContent('.mdYer'); assert.match(s, /Hazine \+3 milyar ₺/); assert.match(s, /Karnem: 4 başarılı/);
      assert.deepEqual(await page.evaluate(() => calls.find(c => c.ad === 'makam_dosya_cevap').args), { p_id: 7, p_secim: 1 });
      await page.evaluate(() => document.querySelector('.mdYer details').open = true); await tasma('sonuç');
      if (shot) await page.screenshot({ path: path.join(shot, `sonuc-${w}.png`) });
      // form: bir görev açılır ve onaylanır
      await page.evaluate(() => { window.DOSYA.dosya = { id: 8, makam: 'mv', unvan: 'x', baslik: 'Boş sıralar', metin: 'x', bitis: new Date(Date.now() + 9e6).toISOString(), secenekler: [] }; });
      await page.evaluate(() => SO_GOREV_ANKET.ozetAl(true));
      const gk = await page.evaluate(() => sandikGundemHtml()); assert.match(gk, /Masanda bir dosya var/); assert.match(gk, /data-ga-g="masa"/);
      // özellik kapalıyken hiçbir iz yok
      await page.evaluate(() => { window.DOSYA = { acik: false }; return makamDosyaYukle(); }); assert.equal((await page.textContent('.mdYer')).trim(), '');
      await page.close();
    }
    assert.deepEqual(hatalar, []);
    console.log('TAMAM: ' + gorulen + ' görev kartı, iki genişlik');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
