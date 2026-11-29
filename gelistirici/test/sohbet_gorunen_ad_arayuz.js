// Sohbette görünen ad (29.11.2026): Ad Soyad kalın, @kullanıcıadı yanında küçük; ad yoksa eskisi gibi kullanıcı adı.
// Ağ yok; sahte RPC; kurgusal veri.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sohbet_gorunen_ad_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SOHBET_TASARIM_V1);
      await page.evaluate(() => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        const P1 = { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#3f7be0' }, P2 = { id: 2, ad: 'Örnek Hareket', kisa: 'ÖH', renk: '#e0563f' };
        window.KANAL_MESAJ = [
          { id: 101, kad: 'ekin_x', ad: 'Ekin Yıldırım', metin: 'Genel Kurul\'da bugün bütçe var.', zaman: S(-20), parti: P1, unvan: 'Milletvekili (Ankara)', benim: false },
          { id: 102, kad: 'mert1907', ad: null, metin: 'Katılıyorum!', zaman: S(-10), parti: P2, unvan: null, benim: false },
          { id: 103, kad: 'ozan__k', ad: 'Ozan Kaplanoğlu Demirkıran', metin: 'Ben de.', zaman: S(-8), parti: P2, unvan: 'Belediye Başkanı (İzmir)', benim: false,
            yanit: { id: 101, kad: 'ekin_x', ad: 'Ekin Yıldırım', metin: 'Genel Kurul\'da bugün bütçe var.' } },
          { id: 104, kad: 'Deniz', metin: 'Geliyorum.', zaman: S(-5), parti: P1, benim: true }];
        API = { rpc: async (ad, a) => {
          const k = (v) => JSON.parse(JSON.stringify(v));
          if (ad === 'ozel_liste') return [
            { kad: 'ekin_x', ad: 'Ekin Yıldırım', parti: P1, unvan: 'Milletvekili (Ankara)', son: 'Selam', zaman: S(-3), benden: false, okunmamis: 1, okundu: false, aktif: 'cevrimici' },
            { kad: 'mert1907', parti: P2, unvan: null, son: 'Görüşürüz', zaman: S(-90), benden: true, okunmamis: 0, okundu: true, aktif: 'bugun' }];
          if (ad === 'sohbet_ozet') return { cevrimici: 42, toplam_okunmamis: 1, kanallar: [
            { kanal: 'genel', baslik: 'Türkiye Meydanı', yazabilir: true, okunmamis: 1, son: { kad: 'ekin_x', ad: 'Ekin Yıldırım', metin: 'Merhaba', zaman: S(-5) }, cevrimici: 12 },
            { kanal: 'il', baslik: 'İzmir Kahvesi', yazabilir: true, okunmamis: 0, son: { kad: 'mert1907', metin: 'Selam', zaman: S(-6) }, cevrimici: 3 }] };
          if (ad === 'ozel_oku') return { kad: a.p_kad, ad: a.p_kad === 'ekin_x' ? 'Ekin Yıldırım' : null, parti: P1, unvan: 'Milletvekili (Ankara)',
            mesajlar: a.p_sonra == null ? [{ id: 11, metin: 'Selam', zaman: S(-3), benim: false }] : [], engelledim: false, aktif: 'cevrimici', okundu_son: null };
          if (ad === 'sohbet_oku') return { baslik: 'Türkiye Meydanı', mesajlar: a.p_sonra == null && a.p_once == null ? k(KANAL_MESAJ) : [], yazabilir: true };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 1, ozel: 1 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 1 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P1, makamlar: [], cuzdan: { para: 1 } } };
        D.okunmamis = { bildirim: 0, sohbet: 1 };
      });
      const tasma = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
      const foto = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); } };

      // 1) Kanal: ad soyad kalın + @kad; adı olmayan kad ile; alıntıda ad soyad
      await page.evaluate(() => { D.sekme = 'sohbet'; D.yigin = []; ekranAc(() => sohbetEkrani('genel')); });
      await page.waitForSelector('.shk-kanal .shm[data-id="103"]');
      assert.equal(await page.locator('.shm[data-id="101"] .shm-kim b').innerText(), 'Ekin Yıldırım');
      assert.equal(await page.locator('.shm[data-id="101"] .sh-nick').innerText(), '@ekin_x');
      assert.equal(await page.locator('.shm[data-id="101"]').getAttribute('data-kad'), 'ekin_x', 'işlemler yine kullanıcı adıyla');
      assert.equal(await page.locator('.shm[data-id="102"] .shm-kim b').innerText(), 'mert1907', 'ad yoksa kullanıcı adı');
      assert.equal(await page.locator('.shm[data-id="102"] .sh-nick').count(), 0);
      assert.equal(await page.locator('.shm[data-id="103"] .shm-yn b').innerText(), 'Ekin Yıldırım', 'alıntıda ad soyad');
      const kim = await page.locator('.shm[data-id="103"] .shm-kim').boundingBox(), bal = await page.locator('.shm[data-id="103"] .shm-b').boundingBox();
      assert.ok(kim.x + kim.width <= bal.x + bal.width + 1, 'uzun ad baloncuktan taşmaz');
      await foto('1_kanal'); await tasma('Kanal');

      // 2) Sohbet listesi: kanal son mesajı ve özel mesaj kutusu
      await page.evaluate(() => { try { sessionStorage.removeItem('shSeg'); } catch (e) {} SOHBET_DURUM.seg = 'ozel'; D.yigin = []; sekmeAc('sohbet'); });
      await page.waitForSelector('.sh-k[data-kad="ekin_x"]');
      assert.equal(await page.locator('.sh-k[data-kad="ekin_x"] .sh-k-ust b').innerText(), 'Ekin Yıldırım');
      assert.equal(await page.locator('.sh-k[data-kad="ekin_x"] .sh-nick').innerText(), '@ekin_x');
      assert.equal(await page.locator('.sh-k[data-kad="mert1907"] .sh-k-ust b').innerText(), 'mert1907');
      await page.fill('#shAra', 'yıldırım'); await page.waitForTimeout(80);
      assert.equal(await page.locator('.sh-liste .sh-k').count(), 1, 'ad soyadla aranır');
      await page.click('[data-sh="araSil"]');
      await foto('2_gelen_kutusu'); await tasma('Gelen kutusu');
      await page.click('[data-sh="seg"][data-v="kanal"]');
      await page.waitForSelector('.sh-meydan');
      assert.match(await page.locator('.sh-meydan').innerText(), /Ekin Yıldırım:/);
      await foto('3_kanallar');
      await page.click('[data-sh="seg"][data-v="ozel"]');

      // 3) Özel konuşma başlığı
      await page.click('.sh-k[data-kad="ekin_x"]');
      await page.waitForSelector('.shk-dm .shm[data-id="11"]');
      await page.waitForFunction(() => /Ekin Yıldırım/.test(document.querySelector('#sbBaslik').textContent));
      assert.match(await page.locator('#sbBaslik').innerText(), /@ekin_x/);
      await foto('4_ozel'); await tasma('Özel');
      console.log(`  ✓ ${w}px kanal, liste, arama, özel`);
      await page.close();
    }
    assert.deepEqual(hatalar, []);
    console.log('sohbet_gorunen_ad_arayuz: TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
