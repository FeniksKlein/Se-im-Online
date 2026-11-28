// Parti Duyuruları kanalı arayüz testi: "Siyasi örgüt" altında tek satır (Özel Gruplar'da yinelenmez), üye salt okur, yetkili yazar.
// Ağ yok; sahte RPC; kurgusal veri.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/parti_duyuru_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      for (const rol of ['uye', 'gb']) {
        const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
        page.on('pageerror', e => hatalar.push(w + '/' + rol + ': ' + e.message));
        await page.route('**/*', r => r.abort());
        await page.setContent(html);
        await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SOHBET_TASARIM_V1);
        await page.evaluate((rol) => {
          const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
          const P1 = { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#3f7be0' };
          window.calls = [];
          window.MES = [{ id: 501, kad: 'Genel Başkan Uzunadlıoğlu', metin: 'Yarın 21.00\'de parti toplantısı var; bütün il başkanlarımızın katılması rica olunur.', zaman: S(-4), parti: P1, unvan: 'Genel Başkan', benim: false }];
          const temel = ['genel', 'il', 'belediye', 'parti', 'duyuru', 'yonetim', 'ittifak', 'meclis', 'grup', 'divan', 'kabine'].map(k => ({ kanal: k, baslik: k === 'duyuru' ? 'DP Parti Duyuruları' : k, kilit: ['yonetim', 'ittifak', 'grup', 'divan', 'kabine'].includes(k) ? 'Kilitli' : null,
            yazabilir: k === 'duyuru' ? rol === 'gb' : true, okunmamis: k === 'duyuru' ? 1 : 0, son: k === 'duyuru' ? { kad: MES[0].kad, metin: MES[0].metin, zaman: S(-4) } : null, cevrimici: k === 'duyuru' ? null : 5,
            ...(k === 'duyuru' ? { ozgrup: true, duyuru: true, kurucu: false, uye_sayisi: 520, olusturma: S(0) } : {}) }));
          API = { rpc: async (ad, a) => {
            calls.push({ ad, args: a });
            if (ad === 'ozel_liste') return [];
            if (ad === 'sohbet_ozet') return { cevrimici: 9, toplam_okunmamis: 1, kanallar: JSON.parse(JSON.stringify(temel)), grup_sinir: { kurucu_aktif: 3, uye: 100 } };
            if (ad === 'sohbet_grup_kesfet') return { gruplar: [], bekleyen: {}, istek_toplam: 0, benim_bekleyen: 0 };
            if (ad === 'sohbet_oku') return { baslik: 'DP Parti Duyuruları', kanal_kod: 'duyuru:1', mesajlar: JSON.parse(JSON.stringify(MES.filter(m => a.p_sonra == null || m.id > a.p_sonra))), yazabilir: rol === 'gb', sinyal: 'sohbet:duyuru:1' };
            if (ad === 'sohbet_yaz' || ad === 'sohbet_yanitla') { MES.push({ id: 600 + MES.length, kad: 'Deniz', metin: a.p_metin, zaman: new Date().toISOString(), parti: P1, benim: true }); return { tamam: true }; }
            if (ad === 'rozetler') return { bildirim: 0, sohbet: 1, ozel: 0 };
            if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 1 } };
            if (ad === 'mesaj_tepkileri' || ad === 'kimlikler') return {};
            return null;
          } };
          D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P1, makamlar: [], cuzdan: { para: 1 } } };
          D.okunmamis = { bildirim: 0, sohbet: 1 };
          window.SOHBET_DURUM.seg = 'kanal';
        }, rol);
        const tasma = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
        await page.evaluate(() => sekmeAc('sohbet')); await page.waitForSelector('[data-kanal="duyuru"]');
        assert.equal(await page.locator('[data-kanal="duyuru"]').count(), 1, 'duyuru kanalı tek satır olmalı (Özel Gruplar\'da yinelenmemeli)');
        let t = await page.evaluate(() => document.querySelector('#app').innerText);
        assert.match(t, /DP Parti Duyuruları/); assert.match(t, /Genel başkan, yardımcıları ve sözcü yazar|toplantısı var/);
        const sira = await page.evaluate(() => [...document.querySelectorAll('[data-kanal]')].map(x => x.dataset.kanal));
        assert.ok(sira.indexOf('duyuru') === sira.indexOf('parti') + 1, 'duyuru, parti sohbetinin hemen altında olmalı: ' + sira.join(','));
        await tasma('liste'); if (shot) await page.screenshot({ path: path.join(shot, `duyuru_liste_${rol}_${w}.png`) });
        await page.locator('[data-kanal="duyuru"]').click(); await page.waitForTimeout(500);
        t = await page.evaluate(() => document.querySelector('#app').innerText);
        assert.match(t, /toplantısı var/);
        if (rol === 'uye') { assert.match(t, /genel başkan, genel başkan yardımcıları ve parti sözcüsü yazar/i); assert.equal(await page.locator('#yaz').count(), 0, 'üye yazı kutusu görmemeli'); }
        else { assert.equal(await page.locator('#yaz').count(), 1, 'yetkili yazı kutusu görmeli'); }
        await tasma('kanal'); if (shot) await page.screenshot({ path: path.join(shot, `duyuru_kanal_${rol}_${w}.png`) });
        await page.close();
        console.log(`  ✓ ${w}px ${rol}: liste satırı, sıra, kanal ekranı`);
      }
    }
    assert.deepEqual(hatalar, [], 'sayfa hataları');
    console.log('parti_duyuru_arayuz: TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
