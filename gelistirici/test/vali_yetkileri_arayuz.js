// 09.12.2026 · Vali yetkileri arayüz testi (sahte RPC; 390 ve 320 px). Vali: Yetkiler; Bakan: Yasaklar; yurttaş: İlim + itiraz.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/vali_yetkileri_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/vali_yetki_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) for (const rol of ['vali', 'bakan', 'yurttas']) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + rol + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function' && window.SO_VYT, null, { timeout: 30000 });
    await page.evaluate((rol) => {
      const s = (h) => new Date(Date.now() + h * 3600e3).toISOString(), vali = rol === 'vali', bakan = rol === 'bakan';
      window.calls = [];
      const yasak = { id: 4, gerekce: 'Kent meydanındaki gerginlik nedeniyle kamu düzenini korumak amacıyla geçici olarak karar alınmıştır.', bas: s(-3), bit: s(45), vali: 'Akif Uzunsoyadlıoğlu', dava: null, itiraz: rol === 'yurttas' };
      window.YT = { simdi: s(0), il: 41, il_ad: 'Kocaeli', vali, bakan, il_valisi: 'Akif Uzunsoyadlıoğlu', yasak: vali ? null : yasak,
        yasak_gecmis: [{ id: 2, bas: s(-400), bit: s(-352), durum: 'iptal', hukuka_aykiri: true, gerekce: 'x' }], festival: { ad: 'Körfez Günleri', bas: s(10), bit: s(82) },
        tesvik: vali ? null : { tur: 'sinema', ad: 'sinema', bas: s(5), bit: s(341), oran: 0.1 },
        proje: { id: 3, tur: 'okul', ad: 'Okul ve öğrenci yurdu', taksit: 4, odenen: 2, tutar: 0.1, durum: 'suruyor', sonraki: s(-2), son: s(170), mem: 1.2, gel: 2 }, biten: [{ ad: 'İl yolu ve köprü onarımı', bitis: s(-200) }] };
      if (vali) Object.assign(YT, { p: { yasak_min_saat: 24, yasak_max_saat: 72, yasak_mem: 0.5, secim_gun: 3, kaydir_dk: 180, kaydir_once_saat: 12, festival_bedel: 0.15, festival_gun: 3, festival_kat: 1.25, festival_mem: 1.5, tesvik_oran: 0.1, tesvik_gun: 14, tesvik_ara: 45, karne_ceza: 10 },
        kasa: 0.42, yasak_hak: 2, secim_engel: false, festival: null, sektor_acik: false, festival_izin: null, tesvik_izin: null,
        etkinlikler: [{ id: 1, tur: 'miting', baslik: 'Büyük Kocaeli Buluşması ve Halk Mitingi', zaman: s(30), kim: 'Deniz Aksoy', kaydirildi: false, kaydirilabilir: true }, { id: 2, tur: 'konser', baslik: 'Ece Yıldız konseri', zaman: s(8), kim: 'Ece Yıldız', kaydirildi: false, kaydirilabilir: false }],
        projeler: [{ tur: 'yol', ad: 'İl yolu ve köprü onarımı', taksit: 3, tutar: 0.08, mem: 0.6, gel: 1.2 }] });
      Object.assign(YT, { tatil: vali ? null : { gun: s(24).slice(0, 10), neden: 'Yoğun kar yağışı', gerekce: 'Servisler çalışamıyor.' }, halk_son: [{ baslik: 'Köy yolu kapandı', durum: 'cozuldu', karar: 'Geçici onarım yaptır', zaman: s(-30) }] });
      if (vali) Object.assign(YT, { halk: { id: 77, baslik: 'Köylerde içme suyu kesik', metin: 'Birkaç köyde iki gündür su akmıyor. Halk tanker bekliyor.', son: s(40), secenekler: [{ kod: 'boru', ad: 'Arızalı hattı yenile', maliyet: 0.025, mem: 0.5, gel: 0.1 }, { kod: 'incele', ad: 'Teknik ekiple yerinde incele', maliyet: 0, mem: 0.1, gel: 0 }] }, tatil_izin: null, tatil_dayanak: 'Yoğun kar yağışı',
        ihaleler: [{ id: 51, baslik: 'Asfalt ve yol bakım çalışmaları', butce: 100000, durum: 'tamamlandi', teklif_bit: s(-50), acik: false, teklif: 3, en_dusuk: 60000, kazanan: 'Uzunsoyadlıoğlu İnşaat Taahhüt Sanayi', tutar: 72000, sahip: 'Deniz Aksoy', baskan_ortak: true, rapor: null }, { id: 52, baslik: 'Park bakımı', butce: 20000, durum: 'acik', teklif_bit: s(5), acik: true, teklif: 1, kazanan: null, rapor: null }] });
      if (bakan) YT.yasaklar = [{ id: 4, il: 'Kocaeli', vali: 'Akif Uzunsoyadlıoğlu', gerekce: yasak.gerekce, bas: s(-3), bit: s(45), dava: 286 }];
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'vali_durum') return { simdi: s(0), harc: 25000, hesap_uygun: true, cb: bakan, gunluk_maas: 5000, akademi: {}, havuz: null,
          gorevim: vali ? { atama_id: 9, il_id: 41, il: 'Kocaeli', bas: s(-20), bitis: null, son_karar: null, atayan: 'CB' } : null, adaylar: [], valiler: [], iller: [{ id: 41, ad: 'Kocaeli' }], gecmis: [] };
        if (ad === 'vali_yetki_durum') return JSON.parse(JSON.stringify(YT));
        if (ad === 'vali_yetki') return { tamam: true };
        if (ad === 'valilik_butce') return null;
        if (ad === 'vali_masa') return { il: 'Kocaeli', il_id: 41, atama_id: 9, karne: {}, il_durum: {}, acik: [], gecmis: [], kurul: null, kurul_davetli: 0, milletvekilleri: [], yakin_miting: [] };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 41, kad: 'Akif', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, rol);
    const tasma = async (ad) => { const x = await page.evaluate(() => [...document.querySelectorAll('#vlKok *, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed' && !el.closest('svg') && !el.closest('.vlx-harita,.kx-sekmeler,[role=tablist]'); }).slice(0, 3).map(el => el.className + ':' + el.tagName));
      const y = await page.evaluate(() => [...document.querySelectorAll('#modal .vyt-form input,#modal .vyt-form select,#modal .vyt-form textarea')].filter(e => parseFloat(getComputedStyle(e).fontSize) < 16).length);
      if (x.length) hatalar.push(gen + rol + ' ' + ad + ' taşma ' + x); if (y) hatalar.push(gen + rol + ' ' + ad + ' küçük yazı'); await page.evaluate(() => { const m = document.querySelector('#modal .vyt-form'); if (!m) { const h = [...document.querySelectorAll('#vlKok .vlx-kart')].find(x => x.offsetParent && x.querySelector('.vyt-p,.vyt-not')); if (h) h.scrollIntoView(); } }); await page.setViewportSize({ width: gen, height: 1500 }); await page.screenshot({ path: `${klasor}/${gen}_${rol}_${ad}.png` }); await page.setViewportSize({ width: gen, height: 844 }); };
    const son = (isl) => page.evaluate((x) => calls.filter(c => c.ad === 'vali_yetki' && c.a.p_islem === x).pop(), isl);
    const gor = (m) => page.waitForFunction(m => document.body.textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + rol + ' beklenen: ' + m); });
    await page.evaluate(() => valilikEkrani()); await page.waitForSelector('#vlKok');
    if (rol === 'vali') {
      await page.evaluate(() => SO_KX.gec('vl', 'yetki')); await gor('Kamu düzeni'); await gor('Etkinlik bildirimleri'); await gor('İl yatırım programı'); await gor('Hakediş öde'); await gor('Teşvik ili'); await tasma('yetki');
      await page.evaluate(() => vytYasakKoy()); await page.fill('#vytG', 'Meydandaki gerginlik nedeniyle kamu düzenini korumak için geçici tedbir.'); await tasma('yasak_form'); await page.click('#vytTamam');
      await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'yasak_koy')); assert.equal((await son('yasak_koy')).a.p_veri.saat, 24);
      await page.evaluate(() => vytKaydir(1)); await page.fill('#vytG', 'Aynı saatte meydanda resmî tören var.'); await tasma('kaydir_form'); await page.click('#vytTamam');
      await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'etkinlik_kaydir')); assert.equal((await son('etkinlik_kaydir')).a.p_veri.dakika, 60);
      await page.evaluate(() => vytFestival()); await page.fill('#vytAd', 'Körfez Günleri'); await page.click('#vytTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'festival'));
      await page.evaluate(() => vytTesvik()); await tasma('tesvik_form'); await page.click('#vytTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'tesvik'));
      await gor('Halktan haber'); await gor('Okul tatili'); await gor('Belediye ihaleleri'); await gor('ihaleyi açan başkan bu şirketin ortağı');
      await page.evaluate(() => { window.onayla = onayla = async () => true; vytHalkCoz(1); }); await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'halk_coz')); assert.deepEqual((await son('halk_coz')).a.p_veri, { bildirim: 77, secim: 'incele' });
      await page.evaluate(() => vytTatil()); await page.fill('#vytG', 'Kar yağışı nedeniyle servisler çalışamıyor.'); await tasma('tatil_form'); await page.click('#vytTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'okul_tatil'));
      await page.evaluate(() => vytIhaleRapor(51)); await page.selectOption('#vytS', 'supheli'); await page.fill('#vytG', 'En düşük teklif seçilmemiş; gerekçesi açıklanmalıdır, inceleme istiyorum.'); await tasma('rapor_form'); await page.click('#vytTamam');
      await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'ihale_rapor')); assert.equal((await son('ihale_rapor')).a.p_veri.sonuc, 'supheli');
      await page.evaluate(() => SO_KX.gec('vl', 'il')); await gor('valilik kararları');
    } else if (rol === 'bakan') {
      await page.evaluate(() => SO_KX.gec('vl', 'yasaklar')); await gor('Yürürlükteki toplantı yasakları'); await tasma('yasaklar');
      await page.evaluate(() => vytYasakKaldir(4, 1)); await page.fill('#vytG', 'Yasak ölçüsüz bulunmuştur.'); await page.click('#vytTamam');
      await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'yasak_kaldir')); assert.equal((await son('yasak_kaldir')).a.p_veri.yasak, 4);
    } else {
      await page.evaluate(() => SO_KX.gec('vl', 'il')); await gor('Toplantı ve gösteri yasağı'); await gor("Adliye'de itiraz et"); await gor('Körfez Günleri'); await gor('Teşvik ili'); await gor('Okullar tatil'); await gor('Köy yolu kapandı'); await tasma('il');
      assert.equal(await page.evaluate(() => !!document.querySelector('[onclick*="vytYasakKoy"]')), false, 'yurttaşta vali düğmesi olmamalı');
      await page.evaluate(() => vytItiraz(4)); await page.fill('#vytG', 'Yasak ölçüsüzdür; ilde somut bir tehlike gösterilmemiştir.'); await tasma('itiraz_form'); await page.click('#vytTamam');
      await page.waitForFunction(() => calls.some(c => c.ad === 'vali_yetki' && c.a.p_islem === 'yasak_itiraz'));
    }
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('vali_yetkileri_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
