// 09.12.2026 · Hayır eserleri arayüz testi (sahte RPC; 390 ve 320 px). Ana ekran, yaptır/kampanya penceresi, katkı, vitrin,
// il ekranı başlığındaki kalıcı şerit, sohbet rozeti.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/hayir_eserleri_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/hayir_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.hayirEserleriEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString();
      window.calls = [];
      const tur = (kod, ad, simge, fiyat, kont, dolu, vergi, etki, rozet, us, ud) => ({ kod, ad, simge, rozet, fiyat, kontenjan: kont, dolu, vergi, etki, ulke_sinir: us, ulke_dolu: ud, kampanya_gun: fiyat >= 5e6 ? 14 : 7 });
      window.HY = { il: 45, ad: 'Manisa', carpan: 1.09, band: 2, etki: 0.012, bel: true,
        eserler: [{ id: 2, tur: 'saglik', simge: '🏥', tur_ad: 'Sağlık ocağı', ad: 'Abdurrahman Uzunsoyadlıoğlu Sağlık Ocağı', kad: 'abdurrahman', zaman: s(-30), tutar: 2180000, il_sira: 1, ulke_sira: 3, ulke_sinir: null, ortak: false },
          { id: 1, tur: 'cesme', simge: '⛲', tur_ad: 'Çeşme', ad: 'Ayşe Demir Çeşmesi', kad: 'ayse', zaman: s(-50), tutar: 164000, il_sira: 1, ulke_sira: 1, ulke_sinir: null, ortak: true }],
        kampanyalar: [{ id: 9, tur: 'cami', simge: '🕌', tur_ad: 'Cami', acan: 'Mehmet Kaya', acan_kad: 'mkaya', hedef: 10900000, toplanan: 3200000, bitis: s(200), katilimci: 4, benim: 50000 }],
        turler: [tur('cesme', 'Çeşme', '⛲', 164000, 6, 1, 'yuzde5', 0.002, 'Çeşme Bağışçısı', null, null), tur('kutuphane', 'Kütüphane', '📚', 654000, 3, 0, 'yuzde5', 0.005, 'Kütüphane Kurucusu', null, null),
          tur('asevi', 'Aşevi', '🍲', 1090000, 2, 0, 'yuzde5', 0.005, 'Aşevi Bağışçısı', null, null), tur('saglik', 'Sağlık ocağı', '🏥', 2180000, 2, 1, 'tam', 0.01, 'Sağlık Hayırseveri', null, null),
          tur('okul', 'Okul', '🏫', 5450000, 2, 0, 'tam', 0.01, 'Okul Yaptıran', null, null), tur('yurt', 'Öğrenci yurdu', '🛏️', 8720000, 1, 0, 'tam', 0.015, 'Yurt Bağışçısı', null, null),
          tur('cami', 'Cami', '🕌', 10900000, 1, 1, 'yuzde5', 0.015, 'Cami Yaptıran', null, null), tur('anit', 'Anıt eser', '🏛️', 32700000, 1, 0, 'tam', 0.03, 'Anıt Eser Sahibi', 10, 3)],
        fahri: [{ kad: 'abdurrahman', ad: 'Abdurrahman Uzunsoyadlıoğlu', zaman: s(-5) }],
        ben: { para: 2500000, toplam: 214000, vergi_tam: 0, vergi_yuzde5: 164000, vergi_iade: 0 } };
      window.TOREN = { id: 5, durum: 'canli', bas: s(-0.2), bit: s(0.55), kurdele_at: null, simdi: s(0), katilimci: 12,
        eser: { id: 1, ad: 'Ayşe Demir Çeşmesi', simge: '⛲', tur_ad: 'Çeşme', il: 45, il_ad: 'Manisa', kad: 'ayse', bagisci: 'Ayşe Demir', tutar: 164000, ulke_sira: 1, ulke_sinir: null },
        protokol: [{ kad: 'ayse', ad: 'Ayşe Demir', rol: 'Bağışçı' }, { kad: 'cb', ad: 'Mehmet Uzunsoyadlıoğlu', rol: 'Cumhurbaşkanı' }, { kad: 'mv1', ad: 'Ali Veli', rol: 'Milletvekili' }],
        davetliler: [{ kad: 'dav', ad: 'Zeynep Kaya' }],
        sozler: [{ id: 11, kad: 'ayse', ad: 'Ayşe Demir', rol: 'Bağışçı', metin: 'Değerli hemşehrilerim, bu çeşme hepimizin olsun. Hayırlı olsun! Uzun bir cümle de ekleyelim ki satır kırılsın ve taşma olmasın.', zaman: s(-0.1), alkis: 7, tebrik: 2, gonul: 1, benim: 'alkis' },
          { id: 12, kad: 'cb', ad: 'Mehmet Uzunsoyadlıoğlu', rol: 'Cumhurbaşkanı', metin: 'Hayırseverimizi kutluyorum.', zaman: s(-0.05), alkis: 3, tebrik: 0, gonul: 0, benim: null }],
        ben: { katildi: false, protokolde: false, hak: 'Milletvekili', bagisci: false, konusabilir: false, kalan_soz: 3, kurdele: false, zaman_degistir: false, davet_hakki: 0, mod: true } };
      window.HV = { anitlar: [{ id: 7, ad: 'Kemal Ak Fakültesi', il: 34, il_ad: 'İstanbul', kad: 'kak', ulke_sira: 1, zaman: s(-10) }], anit_sinir: 10,
        enler: [{ kad: 'kak', ad: 'Kemal Ak', toplam: 49000000, eser: 3 }], bu_ay: [{ kad: 'kak', ad: 'Kemal Ak', toplam: 3000000 }], ayin: { kad: 'kak', ad: 'Kemal Ak' },
        turler: [{ kod: 'cesme', ad: 'Çeşme', simge: '⛲', taban: 150000, adet: 1 }], toplam: 52000000, eser_say: 4 };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'hayir_il') return JSON.parse(JSON.stringify(HY));
        if (/^hayir_(yaptir|kampanya_ac|katki|fahri_ver)$/.test(ad)) return JSON.parse(JSON.stringify(HY));
        if (ad === 'hayir_vitrin') return JSON.parse(JSON.stringify(HV));
        if (ad === 'hayir_eser_detay') return { id: 1, ad: 'Ayşe Demir Çeşmesi', tur: 'cesme', simge: '⛲', tur_ad: 'Çeşme', rozet: 'Çeşme Bağışçısı', il: 45, il_ad: 'Manisa', kad: 'ayse', zaman: s(-50), tutar: 164000, il_sira: 1, ulke_sira: 1, ulke_sinir: null, katkilar: [{ kad: 'ayse', ad: 'Ayşe Demir', tutar: 120000 }, { kad: 'ali', ad: 'Ali Veli', tutar: 44000 }] };
        if (ad === 'il_detay') return { id: 45, ad: 'Manisa', mv: 10, oyuncu: 120, benim_ilim: true, durum: null, bel: null, bel_vaatler: [], kent_vergisi: 1, hemsehri: 0, il_carpan: 1, hizmetler: [], vekiller: [], adaylar: [], partiler: [] };
        if (ad === 'hayir_torenler') return [{ id: 5, bas: s(-0.2), bit: s(0.5), durum: 'canli', eser: 'Ayşe Demir Çeşmesi', simge: '⛲', il: 45, il_ad: 'Manisa', katilimci: 12 }];
        if (/^hayir_toren/.test(ad)) { const d = JSON.parse(JSON.stringify(TOREN)); if (ad === 'hayir_toren_katil') { d.ben.protokolde = !!a.p_protokol; d.ben.katildi = true; d.ben.konusabilir = !!a.p_protokol; } return d; }
        if (ad === 'magaza_rozetler') return { kak: 'he:🏛️ Anıt Eser Sahibi #1,ha' };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 45, kad: 'Akif', ad_soyad: 'Akif Yılmaz', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const tasma = async (ad) => {
      const x = await page.evaluate(() => [...document.querySelectorAll('#hyKap *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).slice(0, 3).map(el => el.className + ':' + el.tagName));
      const y = await page.evaluate(() => [...document.querySelectorAll('#modal .hy-form input,#modal .hy-form select,#hyKap .hy-form select')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).length);
      const z = await page.evaluate(() => [...document.querySelectorAll('#hyKap .btn, #modal .btn')].filter(b => b.getBoundingClientRect().height > 0 && b.getBoundingClientRect().height < 44).length);
      if (x.length) hatalar.push(gen + ' ' + ad + ' taşma ' + x); if (y) hatalar.push(gen + ' ' + ad + ' küçük yazı'); if (z) hatalar.push(gen + ' ' + ad + ' küçük düğme ' + z);
      await page.setViewportSize({ width: gen, height: 2600 }); await page.screenshot({ path: `${klasor}/${gen}_${ad}.png` }); await page.setViewportSize({ width: gen, height: 844 });
    };
    const gor = (m) => page.waitForFunction(m => document.body.textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
    // ana ekran
    await page.evaluate(() => hayirEserleriAc(45));
    await gor('Abdurrahman Uzunsoyadlıoğlu Sağlık Ocağı'); await gor('Açık kampanyalar'); await gor('Bu ilde yer kalmadı'); await gor("Türkiye'de 7 / 10 yer"); await gor('Senin hayır karnen'); await gor('fahri hemşehrilik');
    await tasma('ana');
    // yaptır penceresi + tek başına
    await page.evaluate(() => hayirTurSec('okul')); await gor('öde, tek başına yaptır'); await tasma('yaptir');
    await page.click('#hyTek'); await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_yaptir'));
    let c = await page.evaluate(() => calls.filter(c => c.ad === 'hayir_yaptir').pop()); assert.deepEqual(c.a, { p_il: 45, p_tur: 'okul' });
    // kampanya aç
    await page.waitForSelector('#hyKap .hy-kutu');
    await page.evaluate(() => hayirTurSec('yurt')); await page.fill('#hyIlk', '900000'); await page.click('#hyKamp');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_kampanya_ac'));
    c = await page.evaluate(() => calls.filter(c => c.ad === 'hayir_kampanya_ac').pop()); assert.deepEqual(c.a, { p_il: 45, p_tur: 'yurt', p_ilk_katki: 900000 });
    // dolu türde pencere açılmaz
    await page.waitForSelector('#hyKap .hy-kutu');
    await page.evaluate(() => hayirTurSec('cami')); assert.equal(await page.$('#hyTek'), null);
    // katkı
    await page.evaluate(() => hayirKatki(9, 7700000)); await tasma('katki'); await page.fill('#hyTutar', '250000'); await page.click('#hyKatkiOk');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_katki'));
    c = await page.evaluate(() => calls.filter(c => c.ad === 'hayir_katki').pop()); assert.deepEqual(c.a, { p_kampanya: 9, p_tutar: 250000 });
    // eser detay
    await page.evaluate(() => hayirEserDetay(1)); await gor('Katkı verenler'); await tasma('detay');
    await page.evaluate(() => modalKapat());
    // il değiştir
    await page.selectOption('#hyIl', '35'); await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_il' && c.a.p_il === 35));
    // vitrin
    await page.evaluate(() => hayirVitrinAc()); await gor('Anıt eserler'); await gor('Ayın Hayırseveri'); await gor('Kemal Ak Fakültesi'); await tasma('vitrin');
    // il ekranı başlığı şeridi
    await page.evaluate(() => ilDetay(45)); await page.waitForSelector('#hySerit', { timeout: 6000 });
    const serit = await page.evaluate(() => document.querySelector('#hySerit').textContent);
    assert.ok(serit.includes('HAYIR ESERLERİ') && serit.includes('Ayşe Demir Çeşmesi') && serit.includes('Fahri hemşehriler'), serit);
    await page.setViewportSize({ width: gen, height: 1400 }); await page.screenshot({ path: `${klasor}/${gen}_il.png` }); await page.setViewportSize({ width: gen, height: 844 });
    await page.click('#hySerit'); await gor('Senin hayır karnen');
    // sohbet rozeti
    const rz = await page.evaluate(() => typeof M2_ROZET === 'function' ? M2_ROZET(['he:🏛️ Anıt Eser Sahibi #1', 'ha'], 'kak') : '');
    assert.ok(rz.includes('Anıt Eser Sahibi #1') && rz.includes('Ayın Hayırseveri'), rz);
    // açılış töreni
    await page.evaluate(() => hayirTorenAc(5)); await gor('AÇILIŞ TÖRENİ'); await gor('Protokolde yerini al (Milletvekili)'); await gor('Hayırseverimizi kutluyorum'); await gor('dakika kaldı');
    await tasma('toren');
    await page.evaluate(() => hayirTorenKatil(true)); await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_toren_katil' && c.a.p_protokol === true));
    await page.waitForFunction(() => document.getElementById('hyTrForm') && document.getElementById('hyTrForm').style.display !== 'none');
    await page.fill('#hyTrMetin', 'Bu güzel eser için bağışçımıza teşekkür ederim.'); await page.click('#hyTrGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_toren_konus'));
    c = await page.evaluate(() => calls.filter(c => c.ad === 'hayir_toren_konus').pop()); assert.equal(c.a.p_metin, 'Bu güzel eser için bağışçımıza teşekkür ederim.');
    await page.evaluate(() => document.querySelector('.hy-tp button[aria-label="Tebrik"]').click()); await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_toren_tepki' && c.a.p_tur === 'tebrik' && c.a.p_soz === 11));
    await tasma('toren_konus');
    // bağışçı görünümü
    await page.evaluate(() => { TOREN.ben = { katildi: true, protokolde: true, hak: 'Bağışçı', bagisci: true, konusabilir: true, kalan_soz: 4, kurdele: true, zaman_degistir: false, davet_hakki: 4, mod: false }; hayirTorenAc(5); });
    await gor('Kurdeleyi kes'); await gor('Protokole davet et (4 hak)'); await tasma('toren_bagisci');
    await page.evaluate(() => hayirTorenDavet()); await page.fill('#hyTrKad', 'dostum'); await page.click('#hyTrDavetOk');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_toren_davet' && c.a.p_kad === 'dostum'));
    // planlı tören: saat değiştir
    await page.evaluate(() => { TOREN.durum = 'plan'; TOREN.bas = new Date(Date.now() + 5 * 3600e3).toISOString(); TOREN.ben.kurdele = false; TOREN.ben.zaman_degistir = true; TOREN.ben.konusabilir = false; hayirTorenAc(5); });
    await gor('Tören saatini değiştir'); await page.evaluate(() => hayirTorenZaman()); await tasma('toren_saat'); await page.click('#hyTrSaatOk');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hayir_toren_zaman'));
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('hayir_eserleri_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
