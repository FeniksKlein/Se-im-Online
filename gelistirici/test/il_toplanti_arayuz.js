// 23.12.2026 · İl Başkanları Toplantısı + Valiler Kurulu kanalı arayüz testi. Ağ yok; sahte RPC; kurgusal isimler; 390 ve 320 px.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[3];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_IL_TOPLANTI);
      await page.evaluate(() => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        window.calls = []; window.GB = true; window.L = [];
        const M = (o) => Object.assign({ id: 1, konu: 'Seçim öncesi il hazırlıkları', gundem: null, bas: S(40), bit: S(85), durum: 'planli', iptal_neden: null, gb: 'Deniz Yılmaz', ben_topladim: GB, davetli: 3, katilan: 0, girebilir: false, kisiler: null }, o);
        window.M = M; window.S_ = S;
        const K = ['Adana', 'Afyonkarahisar', 'Kahramanmaraş'].map((il, i) => ({ kad: 'k' + i, ad: 'Uzunisimlioğulları Kişi ' + i, il, gecici: i === 1, aktif: i < 2 }));
        API = { rpc: async (ad, a) => { calls.push({ ad, args: a });
          if (ad === 'parti_toplanti_merkez') return { simdi: S(0), gb_mi: GB, il_baskani_mi: !GB, kalan: 2, kisiler: GB ? K : null, toplantilar: JSON.parse(JSON.stringify(L)) };
          if (ad === 'parti_toplanti_kur') { L = [M({ konu: a.p_konu, davetli: a.p_kisiler.length, kisiler: [{ ad: 'Kişi', geldi: false }] })]; return { tamam: true, id: 1, bas: a.p_bas, davetli: a.p_kisiler.length }; }
          if (ad === 'gorusme_gir') return { tamam: true, bas: L[0].bas, bit: L[0].bit };
          if (ad === 'parti_toplanti_bitir') return { tamam: true, iptal: true };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          return null; } };
        D.durum = { simdi: S(0), profil: { id: 'u1', kad: 'ben', il_id: 48, il_ad: 'Muğla', gb: true, parti: { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#c62828' }, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 };
        window.sohbetEkrani = function (k) { calls.push({ ad: 'sohbetEkrani', args: k }); iskelet('Sohbet', '<div class="shk-kanal"><div class="shk-ust"><b>' + k + '</b></div><div id="shkCev">x</div><div style="min-height:200px"></div><div id="yazbar"><textarea id="yaz"></textarea></div></div>', { geri: true }); return Promise.resolve(); };
        D.sekme = 'parti'; D.yigin = []; ilToplantiAc();
      });
      const tasma = async (ad) => {
        const t = await page.evaluate(() => { const ic = document.querySelector('#modal .modal') || document.getElementById('icerik') || document.body; return Math.max(document.documentElement.scrollWidth - innerWidth, ic.scrollWidth - ic.clientWidth); });
        assert.ok(t <= 1, `${ad} ${w}px taşma ${t}`);
        const k = await page.evaluate(() => [...document.querySelectorAll('.ilt-b,.ilt-cip button,.ilt-l label,.ilt-k summary')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 43.5).length); assert.equal(k, 0, ad + ' kısa düğme');
        if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(400); await page.screenshot({ path: path.join(shot, w + '_' + ad + '.png') }); }
      };
      await page.waitForSelector('#iltKur'); await tasma('ana');
      await page.click('#iltKur'); await page.waitForSelector('#iltGonder'); assert.match(await page.innerText('#iltGonder'), /3 il başkanını çağır/);
      await page.click('#iltGonder'); assert.equal(await page.evaluate(() => calls.some(c => c.ad === 'parti_toplanti_kur')), false);
      await page.fill('#iltKonu', 'Seçim öncesi il hazırlıkları'); await page.click('#iltSure [data-d="60"]');
      await page.click('#iltHepsi'); assert.match(await page.innerText('#iltGonder'), /seç/); await page.click('#iltHepsi');
      await page.locator('[data-ilt-kad]').nth(1).uncheck(); await tasma('kur');
      await page.click('#iltGonder'); await page.waitForSelector('#evet'); await page.click('#evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'parti_toplanti_kur'));
      const a = await page.evaluate(() => calls.find(c => c.ad === 'parti_toplanti_kur').args); assert.deepEqual([a.p_sure, a.p_kisiler], [60, ['k0', 'k2']]);
      await page.waitForSelector('[data-ilt-bitir]'); await tasma('planli');
      // il başkanı: canlı toplantıya katıl
      await page.evaluate(() => { GB = false; L = [M({ durum: 'canli', bas: S_(-5), bit: S_(40), girebilir: true, katilan: 2 })]; D.yigin = []; ilToplantiAc(); });
      await page.waitForSelector('[data-ilt-gir]'); assert.equal(await page.locator('#iltKur').count(), 0); await tasma('katil');
      await page.click('[data-ilt-gir]'); await page.waitForSelector('#iltOda.canli');
      assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'sohbetEkrani').pop().args), 'gr:1'); assert.match(await page.innerText('#iltSureK'), /^\d\d:\d\d$/); await tasma('oda');
      await page.evaluate(() => { SO_IL_TOPLANTI.S.oda.bit = Date.now() - 1; }); await page.waitForSelector('#iltOda.bitti'); assert.match(await page.innerText('#yazbar'), /yazmaya kapalı/);
      await page.close();
    }
    assert.deepEqual(hatalar, []); console.log('il_toplanti_arayuz: TAMAM (390 / 320)');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
