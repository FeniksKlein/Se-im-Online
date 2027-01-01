// 01.01.2027 · Destek #4501: Valilik › "Masandaki işler" ve bildirimlerde birine dokununca ötekilerin kalması.
// node build/derle.js && CHROME=... node gelistirici/test/vali_masa_bildirim_arayuz.js [ekran-klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/vali_masa_ekran'; fs.mkdirSync(klasor, { recursive: true });
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined }), hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && window.SO_VYT && window.bmKategori && window.randevuDetay, null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = h => new Date(Date.now() + h * 36e5).toISOString(); window.calls = []; window.BOS = false;
      const mv = { ad: 'Berkan "Deneme" <b>Akdağ</b>', kad: 'berkan' }, ben = { ad: 'Vali Bey', kad: 'vali' };
      const g = (id, x) => Object.assign({ id, tur: 'randevu', durum: 'kabul', konu: 'İlimizdeki inşaat projeleri', acan: mv, acan_unvan: 'Ardahan Milletvekili', muhatap: ben, muhatap_unvan: 'Ardahan Valisi', benim_taraf: 'muhatap', bas: s(1), bit: s(1.3) }, x);
      window.KUTU = [
        { tur: 'kisisel', id: 1, zaman: s(-0.1), metin: '📣 Ardahan halkından haber var: Sağlık ocağında doktor yok. 48 saat içinde Valilik › Yetkiler ekranından karar ver.', yeni: true },
        { tur: 'kisisel', id: 2, zaman: s(-0.2), metin: 'CİMER: Ardahan Valiliği kurumuna yeni talep başvurusu var — Ağaçlandırma Hk.', yeni: true },
        { tur: 'kisisel', id: 3, zaman: s(-0.3), metin: 'Kredi taksitin ödenemedi: 1.200 ₺ gecikmede (2 gün).', yeni: true },
        { tur: 'kisisel', id: 4, zaman: s(-0.4), metin: 'Ardahan Milletvekili berkann ilimizde: Seçim bölgesinde halk buluşması. 4 saat içinde Devlet › Protokol ekranından katılabilirsin.', yeni: true },
        { tur: 'kisisel', id: 5, zaman: s(-90), metin: 'Haftanın özeti yayımlandı.', yeni: false }];
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'bildirim_kutusu') { const r = JSON.parse(JSON.stringify(KUTU)); KUTU.forEach(x => { x.yeni = false; }); return r; }
        if (ad === 'bildirim_yeniler') return KUTU.filter(x => x.tur === 'kisisel').slice(0, 3);
        if (ad === 'vali_durum') return { simdi: s(0), harc: 1, hesap_uygun: true, cb: false, gunluk_maas: 5000, akademi: {}, havuz: null, gorevim: { atama_id: 9, il_id: 75, il: 'Ardahan', bas: s(-200), bitis: null, son_karar: null, atayan: 'CB' }, adaylar: [], valiler: [], iller: [{ id: 75, ad: 'Ardahan' }], gecmis: [] };
        if (ad === 'vali_yetki_durum') return { simdi: s(0), il: 75, il_ad: 'Ardahan', vali: true, p: {}, kasa: 1, etkinlikler: [], projeler: [], ihaleler: [], yasak_gecmis: [], biten: [],
          halk: BOS ? null : { id: 1, baslik: 'Sağlık ocağında doktor yok', metin: 'x', son: s(30), secenekler: [] }, halk_son: [{ baslik: 'Kar yolları kapattı', durum: 'cozuldu', zaman: s(-50), karar: 'Ekip gönder' }],
          proje: BOS ? null : { id: 3, tur: 'okul', ad: 'Okul ve öğrenci yurdu', taksit: 4, odenen: 2, tutar: 0.1, durum: 'suruyor', sonraki: s(-2), son: s(70), mem: 1, gel: 2 } };
        if (ad === 'vali_masa') return { il: 'Ardahan', il_id: 75, atama_id: 9, karne: {}, il_durum: {}, cimer_bekleyen: BOS ? 0 : 2, kurul: null, kurul_davetli: 0, milletvekilleri: [], yakin_miting: [],
          acik: BOS ? [] : [{ id: 7, kod: 'asayis_rapor', baslik: 'Haftalık asayiş raporu', aciklama: 'x', son: s(4), elle: true, secenekler: [], rapor_min: 30 }, { id: 8, kod: 'kurul', baslik: 'İl Koordinasyon Kurulu', son: s(50) }, { id: 9, kod: 'cimer', baslik: 'CİMER başvurusu', son: s(20) }],
          gecmis: [{ id: 5, kod: 'denetim', baslik: 'Kurum denetimi', durum: 'kacirildi', son: s(-30) }] };
        if (ad === 'gorusme_merkez') return BOS ? null : { simdi: s(0), acik: true, ayar: { erken_giris_dk: 5, randevu_dk: 15, heyet_dk: 20, ziyaret_dk: 30 }, sifatlarim: [], giden: [], ziyaretler: [],
          yaklasan: [g(881, { bas: s(0.02) })], gelen: [g(882, { durum: 'bekliyor', son_tarih: s(10), konu: 'Öğrencilerin yurt talebi' })], gecmis: [g(618, { tur: 'ziyaret', durum: 'bitti', sonuc: 'gerceklesti', konu: 'Halkla buluşma', benim_taraf: 'acan', bas: s(-10), bit: s(-9.5), yanitsiz_talep: 1 })] };
        if (ad === 'resmi_kabul_davetlerim') return { gelen: [], giden: [] };
        if (ad === 'cimer') return { gelen: [], basvurularim: [], kurumlar: [] };
        if (ad === 'valilik_butce') return null;
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari|davetlerim|haklari|lerim$|larim$/.test(ad)) return [];
        return {}; } };
      D.durum = { profil: { id: 'x', il_id: 75, kad: 'vali', makamlar: [], cuzdan: { para: 80000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.okunmamis = { bildirim: 0, ozel: 3 }; D.yigin = []; setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    await page.waitForTimeout(3500); await page.evaluate(() => document.querySelectorAll('#acilis,#acilisEkrani,[id^=acl],[class*=acilis]').forEach(x => x.remove()));
    /* --- masa --- */
    await page.evaluate(() => ekranAc(valilikEkrani)); await page.waitForSelector('#vlMasam .vlm-l button');
    const l = await page.evaluate(() => [...document.querySelectorAll('#vlMasam .vlm-l button')].map(b => [b.querySelector('b').textContent, b.querySelector('small').textContent, b.getAttribute('onclick'), b.className]));
    console.log(gen, l.map(x => x.join(' | ')).join('\n    '));
    assert.equal(l.length, 9); assert.equal(l[0][2], "vlMasaAc('oda',881)"); assert.equal(l[0][3], 'canli'); assert.equal(l[1][2], 'vlGorevAc(7)'); assert.equal(l[1][3], 'acil');
    for (const j of ["vlMasaAc('randevu')", "vlMasaAc('gorusme',618)", "vlMasaGit('yetki')", "vlMasaAc('cimer')", 'vlKurulForm()', "vlMasaAc('ozel')"]) assert.ok(l.some(x => x[2] === j), j);
    assert.ok(!(await page.$('#vlMasam small b')), 'ad kaçışlanmalı');
    const tas = await page.evaluate(() => [...document.querySelectorAll('#vlMasam *')].filter(x => { const r = x.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1; }).length); assert.equal(tas, 0, 'taşma');
    await page.evaluate(() => { try { modalKapat(); } catch (_) {} }); await page.waitForTimeout(350); await page.screenshot({ path: `${klasor}/${gen}_masa.png` });
    await page.evaluate(() => { document.getElementById('vlMasam').scrollIntoView({ block: 'end' }); document.querySelectorAll('#vlMasam details').forEach(d => { d.open = true; }); }); await page.evaluate(() => { try { modalKapat(); } catch (_) {} }); await page.waitForTimeout(350); await page.screenshot({ path: `${klasor}/${gen}_masa2.png` });
    await page.evaluate(() => vlMasaGit('yetki')); await page.waitForTimeout(500);
    assert.equal(await page.evaluate(() => document.querySelector('[data-kx="vl"] [aria-selected=true]').dataset.k), 'yetki');
    await page.evaluate(() => vlGorevAc(7)); await page.waitForSelector('#modal .vlx-modal'); await page.evaluate(() => modalKapat());
    await page.evaluate(() => vlMasaAc('cimer')); await page.waitForTimeout(400);
    assert.match(await page.evaluate(() => document.querySelector('[data-cs].aktif').textContent), /Makamıma gelen/);
    await page.evaluate(() => { BOS = true; D.okunmamis.ozel = 0; D.yigin = []; return valilikEkrani(); }); await page.waitForTimeout(300);
    assert.match(await page.evaluate(() => document.querySelector('#vlMasam').textContent), /Masan temiz/);
    await page.evaluate(() => { BOS = false; });
    /* --- bildirim bölümü --- */
    const r = await page.evaluate(() => KUTU.map(x => { const k = bmKategori(x.metin); return k.kat + ':' + k.rota; }));
    assert.deepEqual(r.slice(0, 4), ['acil:valiyetki', 'ozel:cimergelen', 'acil:banka', 'duyuru:protokol']);
    const yeniler = () => page.evaluate(() => [...document.querySelectorAll('.bm-kap .kisisel.yeni')].length);
    const ac = async () => { await page.evaluate(() => { D.yigin = []; return ekranAc(bildirimEkrani); }); await page.waitForSelector('.bm-kap'); };
    await ac(); assert.equal(await yeniler(), 4); await page.evaluate(() => { try { modalKapat(); } catch (_) {} }); await page.waitForTimeout(350); await page.screenshot({ path: `${klasor}/${gen}_bildirim.png` });
    await page.evaluate(() => { [...document.querySelectorAll('.bm-kap .kisisel')].find(x => /CİMER/.test(x.textContent)).click(); }); await page.waitForTimeout(400);
    assert.ok(await page.$('[data-cs]'), 'CİMER açılmalı');
    await ac(); assert.equal(await yeniler(), 3, 'dokunulmayanlar yeni kalmalı');
    await page.evaluate(() => document.querySelector('#bmDikkat .bm-d-metin').click()); await page.waitForSelector('#vlKok'); await page.waitForTimeout(300);
    assert.equal(await page.evaluate(() => document.querySelector('[data-kx="vl"] [aria-selected=true]').dataset.k), 'yetki', 'halktan haber Yetkiler sekmesini açmalı');
    await ac(); assert.equal(await yeniler(), 2); await page.evaluate(() => { try { modalKapat(); } catch (_) {} document.querySelector('.bm-tumoku').click(); }); assert.equal(await yeniler(), 0); assert.ok(!(await page.$('.bm-ust-yeni'))); await ac(); assert.equal(await yeniler(), 0);
    /* --- bant: birine basınca sıradaki gelir --- */
    await page.evaluate(() => { localStorage.removeItem('bm_uyarildi_v1'); D.yigin = []; iskelet('Deneme', '<p>x</p>', {}); rozetGuncelle({ bildirim: 9 }); }); await page.waitForSelector('#bmBant');
    assert.match(await page.textContent('#bmBant'), /doktor yok/); await page.evaluate(() => { try { modalKapat(); } catch (_) {} }); await page.waitForTimeout(350); await page.screenshot({ path: `${klasor}/${gen}_bant.png` });
    await page.evaluate(() => { try { modalKapat(); } catch (_) {} document.querySelector('#bmBant p').click(); }); await page.waitForSelector('#vlKok'); await page.waitForSelector('#bmBant', { timeout: 5000 });
    assert.match(await page.textContent('#bmBant'), /Kredi taksitin/); await page.evaluate(() => { try { modalKapat(); } catch (_) {} document.querySelector('#bmBant .bm-b-kapat').click(); }); await page.waitForTimeout(600); assert.ok(!(await page.$('#bmBant')));
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('vali_masa_bildirim_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
