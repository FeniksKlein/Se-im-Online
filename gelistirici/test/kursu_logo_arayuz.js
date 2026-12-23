// #3367: Kürsü'de parti logosu (makama göre çerçeve, aynı boy) ve bakanlık amblemi.
// NODE_PATH=… CHROME_PATH=… node gelistirici/test/kursu_logo_arayuz.js [görüntü.png]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M/wHwAEBgIApD5fRAAAAABJRU5ErkJggg==', 'base64');
const L = { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#3f7be0', amblem: 'logo/1/' + 'a'.repeat(32) + '.png' };
const A = { id: 2, ad: 'Örnek Hareket', kisa: 'ÖH', renk: '#e0563f', amblem: 'a_basak' };
const kurum = (tur, kimlik, ad, rol) => ({ tur, kimlik: String(kimlik), ad, rol });
const G = [
  ['altin', { parti: L, unvan: 'Ana Muhalefet Lideri · DP Genel Başkanı' }],
  ['gumus', { parti: L, unvan: 'Ankara Milletvekili · DP Genel Başkan Yardımcısı' }],
  ['gumus', { parti: L, unvan: 'DP Tanıtımdan Sorumlu Genel Başkan Yardımcısı ve Sözcüsü' }],
  ['sade', { parti: A, unvan: 'ÖH Ordu İl Başkanı' }],
  ['altin', { parti: A, kurum: kurum('parti', 2, 'Örnek Hareket', 'Genel Başkan') }],
  ['sade', { parti: L, kurum: kurum('parti', 1, 'Deneme Partisi Konya İl Başkanlığı', 'İl Başkanı') }],
  ['', { parti: L, unvan: 'İstanbul Milletvekili' }],
  ['', { parti: L, unvan: 'ÖH Genel Başkanı' }],            // eski partisindeyken yazdığı gönderi
  ['', { parti: L, unvan: 'Edirne Belediye Başkanı' }],
  ['', { parti: null, unvan: null }],
  ['harf', { kurum: kurum('tbmm', 'turkiye', 'Türkiye Büyük Millet Meclisi', 'TBMM Başkanı') }],
  ...[['adalet', 'Adalet'], ['disisleri', 'Dışişleri'], ['icisleri', 'İçişleri'], ['maliye', 'Hazine ve Maliye'], ['egitim', 'Millî Eğitim'], ['ulastirma', 'Ulaştırma ve Altyapı'], ['ticaret', 'Ticaret'],
    ['sanayi', 'Sanayi ve Teknoloji'], ['saglik', 'Sağlık'], ['calisma', 'Çalışma ve Sosyal Güvenlik'], ['savunma', 'Millî Savunma'], ['ek_1', 'Kültür, Turizm, Gençlik ve Spor'], ['ek_2', 'Tarım, Orman, Çevre ve Şehircilik'],
    ['ek_3', 'İnsan Hakları ve Sosyal Eşitlik'], ['ek_4', 'Uzay İşleri']].map(([k, ad]) => ['bak', { parti: L, kurum: kurum('bakanlik', k, ad + ' Bakanlığı', 'Bakan') }])
].map(([bek, x], i) => ({ bek, g: Object.assign({ id: i + 1, kad: 'Oyuncu' + (i + 1), metin: 'Kurgusal deneme paylaşımı.', zaman: new Date().toISOString(), begeni: 1, begenmeme: 0, yanit: 0, yp: 0, alinti_sayi: 0 }, x) }));
G[6].g.alinti = Object.assign({}, G[4].g, { id: 99 });
(async () => {
  const b = await chromium.launch({ headless: true, executablePath: process.env.CHROME_PATH });
  try {
    for (const w of [390, 320]) {
      const p = await b.newPage({ viewport: { width: w, height: 844 }, isMobile: true, deviceScaleFactor: 2, locale: 'tr-TR' }), hata = [];
      p.on('pageerror', e => hata.push(e.message));
      await p.route('**/*', r => /parti-logo/.test(r.request().url()) ? r.fulfill({ contentType: 'image/png', body: process.env.LOGO ? fs.readFileSync(process.env.LOGO) : PNG }) : r.abort());
      await p.setContent(html); await p.waitForFunction(() => typeof kursuEkrani === 'function');
      const s = await p.evaluate((L) => {
        document.body.innerHTML = '<div class="kr" id="kok" style="padding:10px">' + L.map(x => akisSatirHtml(x.g, 0)).join('') + '</div>';
        return [...document.querySelectorAll('#kok>article')].map(a => {
          const av = a.querySelector('.kr-g-ic>.kr-av'), el = av.firstElementChild, r = el.getBoundingClientRect(), m = a.querySelector('.kr-g-g').getBoundingClientRect();
          return { c: el.className.baseVal ?? el.className, w: Math.round(r.width), h: Math.round(r.height), ust: r.right > m.left + 1, ic: !!el.querySelector('svg'), profil: av.dataset.kr || '' };
        });
      }, G);
      s.forEach((x, i) => {
        const bek = G[i].bek, not = i + ' ' + JSON.stringify(x);
        if (['altin', 'gumus', 'sade'].includes(bek)) assert.match(x.c, new RegExp('kr-pl-' + bek), not);
        else if (bek === 'bak') assert.match(x.c, /kr-bakav/, not); else if (bek === 'harf') assert.match(x.c, /kr-kurum-av/, not); else assert.doesNotMatch(x.c, /kr-plogo|kr-bakav/, not);
        if (bek) assert.deepEqual([x.w, x.h, x.ic], [44, 44, bek !== 'harf'], not);
        assert.equal(x.ust, false, not); assert.equal(x.profil, G[i].g.kurum ? '' : 'profil', not);
      });
      const tas = await p.evaluate(() => { const k = document.getElementById('kok').getBoundingClientRect(); return [...document.querySelectorAll('#kok *')].filter(e => e.getBoundingClientRect().right > k.right + 1 && !e.closest('svg')).map(e => e.className + ' ' + Math.round(e.getBoundingClientRect().right) + '>' + Math.round(k.right)).slice(0, 6); });
      if (process.argv[2]) console.log('sayfa', await p.evaluate(() => [document.documentElement.scrollWidth, innerWidth, getComputedStyle(document.getElementById('kok')).margin]));
      assert.deepEqual(tas.filter(x => /kr-plogo|kr-bakav|kr-av/.test(x)), [], 'taşma'); if (tas.length) console.log('bilgi: kart içi taşma', w, tas);
      assert.equal(await p.locator('.kr-al-bas .kr-plogo').count(), 1);
      if (process.argv[2] && w === 390) await p.screenshot({ path: process.argv[2], fullPage: true });
      assert.deepEqual(hata, []);
      await p.close();
    }
    console.log('kursu logo: tamam (' + G.length + ' durum × 2 genişlik)');
  } finally { await b.close(); }
})().catch(e => { console.error(e); process.exit(1); });
