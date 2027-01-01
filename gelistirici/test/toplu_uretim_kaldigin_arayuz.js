// Toplu otomatik üretim/stok + sohbette kaldığın yer (Destek #4471, 01.01.2027). Ağ yok; sahte RPC; kurgusal veri.
// node build/derle.js && NODE_PATH=/opt/npm-tools/node_modules node test/toplu_uretim_kaldigin_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const ticaret = fs.readFileSync(path.join(__dirname, '../www/ticaret_gercekci.js'), 'utf8');
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const w of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(w + ': ' + e.message));
    await page.route('**/*', r => r.request().url() === 'https://oyun.test/' ? r.fulfill({ contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
    await page.goto('https://oyun.test/');
    await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SOHBET_TASARIM_V1);
    await page.addScriptTag({ content: ticaret });
    await page.evaluate(() => {
      const S = dk => new Date(Date.now() + dk * 60e3).toISOString();
      const P = { id: 1, ad: 'Deneme Partisi', kisa: 'DP', renk: '#3f7be0' };
      const urunler = Array.from({ length: 30 }, (_, i) => ({ kod: 'urun' + i, ad: 'Ürün ' + (i + 1), grup: 'gida', kategori: 'market', maliyet: 20 + i * 10, parti: 200, dakika: 30, satis: 60 + i * 20, talep: 9 }));
      window.calls = []; window.OTO = []; window.OKUNAN = 250; window.ESKI = false; window.MSJ = Array.from({ length: 400 }, (_, i) => ({ id: i + 1, kad: ['Ekin', 'Mert', 'Selin'][i % 3], metin: 'Mesaj ' + (i + 1), zaman: S(-800 + i * 2), parti: P, unvan: null, benim: false }));
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'eko_ticaret_panel') return { simdi: S(0), urunler, tedarikciler: [], oto: [], satislar: [], markalar: [], uretim: [],
          stok: urunler.slice(0, 12).map(u => ({ sirket: 5, urun: u.kod, adet: 40, maliyet: u.maliyet, fiyat: u.satis })),
          sirketler: [{ id: 5, ad: 'Ege Gıda', sektor: 'sanayi', tur: 'fabrika', grup: 'gida', il: 35, il_ad: 'İzmir', il_endeks: { uretim: 1.1, talep: 1 }, kasa: 80000, sermaye: 500000, yonetici: true, kapasite: { katsayi: 1 } },
            { id: 6, ad: 'Ege Market', sektor: 'ticaret', tur: 'magaza', kategori: 'market', il: 35, kasa: 50000, sermaye: 100000, yonetici: true }] };
        if (ad === 'eko_otomasyon_panel') return { uretim: OTO, kendi: [], satis: [], tavan: {} };
        if (ad === 'eko_otomasyon_toplu') { if (a.p_tur === 'uretim') OTO = a.p_veri.aktif ? a.p_veri.urunler.map((u, i) => ({ sirket: 5, urun: u, esik: a.p_veri.esik, miktar: a.p_veri.adet, gunluk_butce: a.p_veri.tavan, aktif: true, son_hata: i % 9 === 0 ? 'Fabrika kasasi yetersiz.' : null })) : OTO.filter(x => !a.p_veri.urunler.includes(x.urun)); return { adet: a.p_veri.urunler.length }; }
        if (ad === 'eko_otomasyon_ayarla') { OTO = OTO.filter(x => x.urun !== a.p_veri.urun); return {}; }
        if (ad === 'sohbet_ac') {
          if (ESKI) throw Object.assign(new Error('Could not find the function public.sohbet_ac'), { code: 'PGRST202' });
          const ok = a.p_kal ? Math.min(a.p_kal, OKUNAN) : OKUNAN, y = MSJ.filter(m => m.id > ok && !m.benim), ilk = y.length ? y[0].id : null;
          let L = MSJ.slice(-40); while (ilk && L[0].id > ilk && L.length < 200) L = MSJ.slice(-(L.length + 40));
          OKUNAN = MSJ.at(-1).id; return { baslik: 'Deneme Partisi', mesajlar: L, yazabilir: true, kaldigin: { ilk, say: Math.min(201, y.length) } };
        }
        if (ad === 'sohbet_oku') { const L = MSJ.filter(m => (a.p_sonra == null || m.id > a.p_sonra) && (a.p_once == null || m.id < a.p_once)); return { baslik: 'Deneme Partisi', mesajlar: L.slice(-40), yazabilir: true }; }
        if (ad === 'ozel_ac') return { kad: 'Ekin', mesajlar: MSJ.slice(-60).map(m => ({ id: m.id, metin: m.metin, zaman: m.zaman, benim: false })), kaldigin: { ilk: 371, say: 30 } };
        if (ad === 'ozel_oku') return { kad: 'Ekin', mesajlar: [] };
        if (ad === 'mesaj_tepkileri') { const o = {}; a.p_idler.forEach(i => { if (i % 4 === 0) o[i] = { say: { '👍': 2 }, ben: null }; }); return o; }
        if (ad === 'sohbet_yaz') { MSJ.push({ id: MSJ.length + 1, kad: 'Deniz', metin: a.p_metin, zaman: S(0), parti: P, benim: true }); return {}; }
        if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
        if (ad === 'kimlikler') return {};
        return null;
      } };
      D.durum = { simdi: S(0), profil: { id: 'x', kad: 'Deniz', il_id: 35, il_ad: 'İzmir', parti: P, makamlar: [], cuzdan: { para: 1 } } };
      localStorage.clear();
    });
    const cek = async ad => { if (shot) await page.screenshot({ path: path.join(shot, ad + '_' + w + '.png') }); };
    const tasma = () => page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
    const bekle = ms => page.waitForTimeout(ms);

    await bekle(4500); // açılış ekranı kapansın
    // ---- SOHBET: 150 okunmamış → kaldığı yerden açılır
    await page.evaluate(() => ekranAc(() => sohbetTasarim.kanal('parti')));
    await page.waitForSelector('#shKal'); await bekle(500);
    const yer = () => page.evaluate(() => { const a = document.getElementById('akis'), k = document.getElementById('shKal'); return { kal: k ? Math.round(k.getBoundingClientRect().top - a.getBoundingClientRect().top) : null, yazi: k && k.innerText, sonra: k && k.nextElementSibling.dataset.id, h: a.clientHeight, dip: a.scrollHeight - a.scrollTop - a.clientHeight, say: document.getElementById('shkAsagiSay').textContent, gizli: document.getElementById('shkAsagi').hidden }; });
    let y = await yer();
    assert.equal(y.sonra, '251'); assert.match(y.yazi, /Kaldığın yer · 150 yeni mesaj/);
    assert.ok(y.kal >= 30 && y.kal <= 90, 'ayraç üstte görünmeli: ' + y.kal); assert.ok(y.dip > 1000); assert.equal(y.say, '99+'); assert.equal(y.gizli, false);
    assert.equal(await page.evaluate(() => !!document.querySelector('.shm[data-id="252"] .shm-tp')), true, 'eski mesajın tepkisi');
    await cek('sohbet');
    // yarıda bırak → geri gelince oradan
    await page.evaluate(() => { document.getElementById('akis').scrollTop += 900; }); await bekle(500);
    const birak = await page.evaluate(() => JSON.parse(localStorage.getItem('shKal:Deniz:parti')).id); assert.ok(birak > 255 && birak < 300, 'bırakılan ' + birak);
    await page.evaluate(() => ekranAc(() => sohbetTasarim.kanal('parti'))); await page.waitForFunction(b => document.getElementById('shKal')?.nextElementSibling?.dataset.id === String(b + 1), birak); await bekle(400);
    // en alta inince kayıt silinir; sonraki açılış en alttan, ayraçsız
    await page.evaluate(() => { const a = document.getElementById('akis'); a.scrollTop = a.scrollHeight; }); await bekle(500);
    assert.equal(await page.evaluate(() => localStorage.getItem('shKal:Deniz:parti')), null);
    await page.evaluate(() => ekranAc(() => sohbetTasarim.kanal('parti'))); await page.waitForSelector('.shm[data-id="400"]'); await bekle(400);
    y = await yer(); assert.equal(y.kal, null); assert.ok(y.dip < 90);
    // 200'den fazla okunmamış
    await page.evaluate(() => { OKUNAN = 20; return ekranAc(() => sohbetTasarim.kanal('parti')); }); await page.waitForSelector('#shKal'); await bekle(600);
    y = await yer(); assert.match(y.yazi, /200'den fazla yeni mesaj/); assert.ok(y.kal > -5 && y.kal < 120, 'uzun: ' + y.kal);
    // mesaj yazınca ayraç kalkar ve en alta iner
    await page.fill('#yaz', 'Selam'); await page.click('#gonder'); await bekle(500);
    y = await yer(); assert.equal(y.kal, null); assert.ok(y.dip < 90);
    // özel mesaj
    await page.evaluate(() => ekranAc(() => sohbetTasarim.ozel('Ekin'))); await page.waitForSelector('#shKal'); await bekle(300);
    y = await yer(); assert.equal(y.sonra, '371'); assert.ok(y.kal > 20 && y.kal < 120);
    // eski sunucu: sohbet_oku'ya düşer
    await page.evaluate(() => { ESKI = true; return ekranAc(() => sohbetTasarim.kanal('parti')); }); await page.waitForSelector('.shk-kanal .shm'); await bekle(300);
    assert.equal(await page.evaluate(() => calls.at(-1) && calls.some(c => c.ad === 'sohbet_oku' && c.a.p_sonra === null && c.a.p_once === null)), true);
    assert.ok(await tasma() <= 0);

    // ---- TOPLU ÜRETİM (oyuncunun dokunuşu sayılsın: kesintisiz_ekran.js dokunuşsuz çizimi erteler)
    await page.evaluate(() => { document.activeElement?.blur?.(); setInterval(() => { SO_KESINTISIZ.oto = 0; SO_KESINTISIZ.eylem = Date.now(); }, 50); }); await bekle(80);
    await page.evaluate(() => { D.sekme = 'ekonomi'; return ekranAc(() => ticaretMerkezEkrani('uretim')); });
    await page.waitForSelector('#tcPanelKok'); await bekle(200);
    await page.evaluate(() => { document.querySelector('details[data-tcd="stok-5"]').open = true; document.getElementById('icerik').scrollTop = 420; });
    await cek('uretim_once');
    await page.evaluate(() => tcTopluUretim(5)); await page.waitForSelector('.tct-liste'); await bekle(250);
    assert.match(await page.innerText('#tctSay'), /30 \/ 30/);
    assert.ok((await page.evaluate(() => [...document.querySelectorAll('.tct-satir,.tct-mini')].every(x => x.getBoundingClientRect().height >= 44))));
    await cek('toplu');
    assert.doesNotMatch(await page.innerText('#tctBilgi'), /yetmiyor/);
    await page.fill('#tctAdet', '200'); assert.match(await page.innerText('#tctBilgi'), /yetmiyor/); await page.evaluate(() => { document.getElementById('tctDur').scrollIntoView({ block: 'end' }); document.getElementById('tcOK').scrollIntoView({ block: 'end' }); }); await cek('toplu_uyari');
    await page.click('#tctKasa'); assert.doesNotMatch(await page.innerText('#tctBilgi'), /Kasadaki para hepsine yetmiyor/);
    await page.click('[data-tct="hic"]'); assert.match(await page.innerText('#tctSay'), /^0/);
    await page.click('#tcOK'); assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'eko_otomasyon_toplu').length), 0);
    await page.click('[data-tct="hepsi"]'); await page.click('#tcOK'); await page.waitForSelector('details[data-tcd="oto-5"]'); await bekle(200);
    const g = await page.evaluate(() => calls.find(c => c.ad === 'eko_otomasyon_toplu').a); assert.equal(g.p_veri.urunler.length, 30); assert.equal(g.p_tur, 'uretim');
    assert.match(await page.innerText('details[data-tcd="oto-5"] summary'), /30 ürün açık · 4 uyarı/);
    assert.ok(Math.abs(await page.evaluate(() => document.getElementById('icerik').scrollTop) - 420) < 4, 'sayfa başa atmamalı');
    assert.equal(await page.evaluate(() => document.querySelector('details[data-tcd="stok-5"]').open), true);
    await page.evaluate(() => { const d = document.querySelector('details[data-tcd="oto-5"]'); d.open = true; d.scrollIntoView(); }); await cek('uretim_sonra');
    const once = await page.evaluate(() => document.getElementById('icerik').scrollTop);
    await page.evaluate(() => tcDisableProduction(5, 'urun3')); await bekle(300);
    assert.ok(Math.abs(await page.evaluate(() => document.getElementById('icerik').scrollTop) - once) < 80); assert.match(await page.innerText('details[data-tcd="oto-5"] summary'), /29 ürün/);
    assert.ok(await tasma() <= 0, 'taşma');
    // ---- TOPLU STOK
    await page.evaluate(() => ticaretMerkezEkrani('magaza')); await bekle(200); await page.evaluate(() => tcTopluStok(6)); await page.waitForSelector('#tctFab'); await bekle(4000); await cek('toplu_stok');
    await page.click('#tcOK'); await bekle(300);
    const k = await page.evaluate(() => calls.filter(c => c.ad === 'eko_otomasyon_toplu').at(-1).a); assert.equal(k.p_tur, 'kendi'); assert.equal(k.p_veri.fabrika, 5); assert.equal(k.p_veri.sirket, 6); assert.equal(k.p_veri.urunler.length, 30);
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, []);
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
