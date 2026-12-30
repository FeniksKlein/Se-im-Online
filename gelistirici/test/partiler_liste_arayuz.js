// Partiler ekranı: sade liste en üstte, kenarda küçük Katıl; "Partileri incele" kutusu yok (Ercan, 30.12.2026). Sahte RPC; canlıya bağlanmaz.
// HTML_PATH=gelistirici/dist/index.html NODE_PATH=… node gelistirici/test/partiler_liste_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const veri = require('./veri/gorunum_ornek.js'), klasor = process.argv[2]; if (klasor) fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}); const hata = [];
  for (const [W, H] of [[390, 844], [320, 600], [430, 932], [1120, 760]]) {
    const page = await browser.newPage({ viewport: { width: W, height: H }, isMobile: W < 700, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hata.push(W + ': ' + e.message + ' ' + String(e.stack).split('\n')[1]));
    await page.route('**/*', r => r.request().url().split('?')[0] === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
    const kur = async (partili, yeni) => {
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250); await page.evaluate(() => localStorage.clear());
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250);
      await page.evaluate(async ({ v, partili }) => {
        window.__c = []; const it = { id: 1, ad: 'ATA İttifakı', uyeler: [{ id: 2, ad: 'Milliyetçi Birlik Partisi', kisa: 'MBP' }, { id: 3, ad: 'Millî Kalkınma Partisi', kisa: 'MKP' }] };
        const ad = [['Cumhuriyet Yolu Partisi', 'CYP', '#c9252b'], ['Milliyetçi Birlik Partisi', 'MBP', '#f08c00'], ['Millî Kalkınma Partisi', 'MKP', '#2f8f3a'], ['Yeniden Selamet Partisi', 'YSP', '#8d6e63'], ['Jön Parti', 'JÖN', '#5e35b1'], ['Demokratik Harekat Partisi ve Çok Uzun Adlı Hareket', 'DHAPUZ', '#9c27b0'], ['Kurulan Parti', 'KUR', '#00897b']];
        const pl = ad.map((a, i) => ({ id: i + 1, ad: a[0], kisa: a[1], renk: a[2], uye: 283 - i * 30, aktif_uye: 274 - i * 30, vekil: 115 - i * 15, belediye: 19 - i * 2, ittifak: i === 1 || i === 2 ? it : null, kurulus_bit: i === 6 ? new Date(Date.now() + 9e8).toISOString() : null }));
        const pr = Object.assign({}, v.profil, { parti: partili ? pl[0] : null, gb: false }); window.UYE_ONAY = null;
        const o = { durum: () => ({ simdi: new Date().toISOString(), profil: Object.assign({}, pr, { parti: window.__parti !== undefined ? window.__parti : pr.parti }), takvim: [] }), rozetler: () => ({ bildirim: 0, ozel: 0, sohbet: 0 }), kimlikler: () => ({}), ilk_adimlar: () => ({ yeni: false, bitti: true, adimlar: [] }),
          partiler: () => pl, parti_kimlikleri: () => pl.map(p => ({ parti: { id: p.id, ad: p.ad }, ideolojiler: ['sosyal_demokrat', 'kemalist'], slogan: 'Slogan' })), cb_aday_tekliflerim: () => [], haberler: () => [], ihaleler: () => [], kanunlar: () => [], mitingler: () => [], referandumlar: () => [], partiye_katil: () => { window.__parti = pl[1]; return { tamam: true }; } };
        API = { rpc: async (ad, a) => { __c.push([ad, a]); if (o[ad]) return JSON.parse(JSON.stringify(o[ad]())); return v.rpc[ad] ? JSON.parse(JSON.stringify(v.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
        window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {}
        if (window.SO_ACILIS) SO_ACILIS.kapat(); await basla();
      }, { v: veri, partili }); await page.waitForTimeout(800);
      await page.evaluate(() => { const t = document.querySelector('[data-md-e=tamam]'); if (t) t.click(); sekmeAc('parti'); }); await page.waitForSelector('#ptListe .liste-satir'); await page.waitForTimeout(900);
    };
    const olc = () => page.evaluate(() => { const q = x => { const r = x.getBoundingClientRect(); return { y: r.top, h: r.height, w: r.width, sag: r.right }; }, l = document.getElementById('ptListe'), f = [...l.children];
      return { ilk: document.getElementById('icerik').firstElementChild.id === 'ptTum', bas: q(document.getElementById('ptBas')), satir: f.map(q), katil: [...l.querySelectorAll('.pt-katil')].map(q), sig: f.every(s => [...s.querySelectorAll('b,span,button,.kucuk')].every(x => x.getBoundingClientRect().right <= s.getBoundingClientRect().right + 1)), bin: f.every(s => s.querySelector('.orta').getBoundingClientRect().right <= s.querySelector('.pt-sag').getBoundingClientRect().left + 1), tas: document.documentElement.scrollWidth - innerWidth, metin: document.getElementById('icerik').innerText }; });
    // 1) Partisiz
    await kur(false); let o = await olc(); if (klasor) await page.screenshot({ path: path.join(klasor, 'partisiz_' + W + '.png') });
    assert.equal(o.satir.length, 7); assert.equal(o.katil.length, 6, 'kuruluştaki partide Katıl olmaz'); assert.ok(o.ilk && o.bas.y < 130 && o.satir[0].y < 200, W + ' liste yukarıda değil ' + JSON.stringify([o.bas, o.satir[0]]));
    assert.ok(o.katil.every(k => k.h <= 34 && k.w <= 80), 'Katıl küçük'); assert.ok(o.sig && o.bin && o.tas <= 1, W + ' taşma');
    assert.ok(!/Partileri incele|İncele\n/.test(o.metin) && !(await page.$('#ymPartiSec')), 'eski kutu duruyor');
for (const x of ['üye ara', 'kurucular', 'ittifaklar', 'partilerin ideolojileri', 'yeni parti kur']) assert.ok(o.metin.toLocaleLowerCase('tr').indexOf(x) > o.metin.toLocaleLowerCase('tr').indexOf('kurulan parti'), x + ' kayboldu ya da listenin üstünde');
    // satır parti sayfasını, Katıl yalnız katılma onayını açar
    await page.evaluate(() => { window.partiDetay = id => iskelet('Parti ' + id, '<div class="kart">parti</div>', { geri: true }); try { partiDetay = window.partiDetay; } catch (_) {} });
    await page.click('#ptListe .liste-satir:nth-child(1) .orta'); assert.equal(await page.evaluate(() => D.yigin.length), 1); await page.evaluate(() => geriGit()); await page.waitForSelector('#ptListe'); await page.waitForTimeout(700);
    // ekran oturduktan sonra liste yerinden oynamaz (dokunuş kaybolmasın)
    assert.equal(await page.evaluate(() => new Promise(r => { let n = 0; const o = new MutationObserver(l => { n += l.filter(m => [...m.addedNodes].some(x => x.id === 'ptTum')).length; }); o.observe(document.getElementById('app'), { childList: true, subtree: true }); setTimeout(() => { o.disconnect(); r(n); }, 1500); })), 0, 'liste oynuyor');
   
    await page.click('#ptListe .liste-satir:nth-child(2) .pt-katil'); await page.waitForSelector('#modal #evet'); assert.equal(await page.evaluate(() => D.yigin.length), 0, 'Katıl parti sayfasını da açtı');
    await page.waitForTimeout(300); if (klasor) await page.screenshot({ path: path.join(klasor, 'onay_' + W + '.png') });
    await page.click('#modal #evet'); await page.waitForFunction(() => __c.some(x => x[0] === 'partiye_katil' && x[1].p_parti === 2)); await page.waitForFunction(() => document.getElementById('ptListe') && !document.querySelector('.pt-katil'));
    // 2) Kısayollar da aynı listeye gelir
    await kur(false); await page.evaluate(() => { sekmeAc('gundem'); }); await page.waitForTimeout(1500); await page.evaluate(() => SO_YARDIM.partiSec()); await page.waitForSelector('#ptListe .pt-katil'); assert.equal(await page.$('#ymKatman'), null);
    // 3) Partili: Katıl yok
    await kur(true); o = await olc(); if (klasor) await page.screenshot({ path: path.join(klasor, 'partili_' + W + '.png') }); assert.equal(o.katil.length, 0); assert.ok(o.ilk && o.satir[0].y < 200 && o.sig && o.bin && o.tas <= 1); assert.match(await page.textContent('#ptListe .liste-satir:first-child'), /Cumhuriyet Yolu Partisi[\s\S]*Partin/);
    console.log(W, 'tamam'); await page.close();
  }
  await browser.close(); assert.deepEqual(hata, []); console.log('partiler_liste_arayuz: TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
