// Hukuk Büroları arayüz testi (sahte RPC; 390 ve 320 px) — 30.11.2026
// Adliye girişi, Hukuk bürom (sahip: kasa, prim, çıkarma, danışmanlık, görevlendirme, hareketler; üye; bürosuz),
// sıralamalar, büro profili, kurum teklifleri, dava dosyasında zorunlu temsil + kurum kasasından ödeme, taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/hukuk_burolari_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof adliyeHtml === 'function' && window.SO_HUKUK_BURO_V1 && typeof window.hukukBuroAc === 'function');
    await page.evaluate(() => {
      window.calls = []; window.ROL = 'sahip'; window.ZORUNLU = false;
      const G = new Date(Date.now() - 864e5).toISOString(), T = new Date(Date.now() + 864e5).toISOString();
      const kural = () => ({ buro_zorunlu: true, buro_zorunlu_bas: T, burom: ROL === 'yok' ? null : 4, yeni_dava_alabilir: true, pay_acik: true, buro_pay_yuzde: 20, kurulus_ucret: 250000, danismanlik_acik: true, kasa_otomatik_aktar: false });
      const panel = () => ROL === 'yok' ? { burom: null, kural: kural(), avukat_miyim: true, gorevlendirmeler: [] } : {
        burom: { id: 4, ad: 'Uygar Hukuk Bürosu <b>', kurucu: 'uygarzk', sehir: 'İstanbul', kurulus: G, sahibi: ROL === 'sahip' }, kural: kural(),
        itibar: { puan: 63, kazanilan: 3, kaybedilen: 1, tamamlanan: 4, istinaf_basari: 1, danismanlik_tamam: 0, danismanlik_aktif: 1, aktif_avukat: 3, disiplin: 0 },
        uyeler: [{ kad: 'uygarzk', katilim: G, sahibi: true, calisabilir: true, acik_dava: 2, tamamlanan: 3, kazanilan: 2, katki: 12000, aldigi_prim: 0 },
                 { kad: "Av'Uzun_Kullanici_Adi_Olan_Avukat", katilim: G, sahibi: false, calisabilir: true, acik_dava: 1, tamamlanan: 1, kazanilan: 1, katki: 8000, aldigi_prim: 500 },
                 { kad: 'celal', katilim: G, sahibi: false, calisabilir: false, acik_dava: 0, tamamlanan: 0, kazanilan: 0, katki: ROL === 'sahip' ? 0 : null, aldigi_prim: ROL === 'sahip' ? 0 : null }],
        davetler: ROL === 'sahip' ? [{ kad: 'ayse', zaman: G }] : null,
        kasa: ROL === 'sahip' ? 119500 : null, toplam_gelir: ROL === 'sahip' ? 120000 : null, gelir_30g: ROL === 'sahip' ? 120000 : null, gider_30g: ROL === 'sahip' ? 500 : null,
        hareketler: ROL === 'sahip' ? [{ id: 3, zaman: G, tutar: -500, tur: 'prim_odeme', aciklama: 'Çalışan primi', avukat: 'celal', dava_id: null, bakiye: 119500 },
          { id: 2, zaman: G, tutar: 100000, tur: 'danismanlik', aciklama: 'Batı Kargo danışmanlık sözleşmesi (7 gün)', avukat: null, dava_id: null, bakiye: 120000 },
          { id: 1, zaman: G, tutar: 20000, tur: 'pay', aciklama: 'Dava #79 avukatlık ücreti', avukat: 'celal', dava_id: 79, bakiye: 20000 }] : null,
        sozlesmeler: [{ id: 9, kurum_tur: 'sirket', kurum_id: 151, kurum: 'Batı Kargo Lojistik ve Taşımacılık Anonim Şirketi', gun: 7, ucret: ROL === 'sahip' ? 100000 : null, durum: 'aktif', bas: G, bit: T, olusturma: G },
                      { id: 10, kurum_tur: 'parti', kurum_id: 2, kurum: 'MBP', gun: 30, ucret: ROL === 'sahip' ? 300000 : null, durum: 'teklif', bas: null, bit: null, olusturma: G }],
        gorevlendirmeler: [{ id: 5, sozlesme: 9, kurum: 'Batı Kargo', dava: 104, taraf: 'davali', avukat: ROL === 'sahip' ? 'celal' : 'Ben', durum: 'avukat_bekliyor', benim: ROL !== 'sahip', zaman: G }] };
      const buro = (id, ad, puan, k, l, av) => ({ id, ad, kurucu: 'kurucu' + id, sehir: 'İstanbul', kurulus: G, puan, kazanilan: k, kaybedilen: l, aktif_avukat: av, danismanlik_aktif: 0, hesap_at: G });
      const sir = [buro(4, 'Uygar Hukuk Bürosu', 63, 3, 1, 6), buro(1, 'Adalet Hukuk Bürosu', 57, 2, 2, 7)];
      const DAVA = { id: 25, davaci: 'Eyetkin', davali: null, davali_parti: 'MBP', tur: 'diger', iddia: 'Test iddiası yeterince uzun yazıldı.', delil: '', acilis: G, savunma_son: T, savunma_geldi: false, durum: 'acik', karar: null, davalimiyim: true, davacimiyim: false };
      API = { rpc: async (ad, args) => { calls.push({ ad, args });
        const sabit = { adliye_durum: { ben: 'Ben', parti_id: null, cb_miyim: false, hakim: 'Yargıç', hakim_miyim: false, partiler: [{ id: 2, ad: 'MBP', gb_miyim: true }], davalar: [DAVA], aflar: [], atamalar: [] },
          adliye_siyasi_bilgi: { oneri_donemi: 1, oneriler: [], secimler: [], itirazlar: [] }, avukat_primlerim: [], hukuk_islerim: { benim: [], ustlendigim: [], acik: [] },
          avukat_durum: { hesap_uygun: true, yonetici: false, harc: 100000, kontenjan: 4, aktif_avukat: 3, bekleyen: 0, kontenjan_bilgi: { aktif_oyuncu: 36, oran: 10, min: 2, elle: null, pasif_gun: 14 }, bekleme_listesi: [],
            akademi: { baslangic: G, egitim_bitti: G, sinav_gecildi: G, son_puan: 17, pratik1: G, pratik2: G }, ruhsat: { durum: 'aktif', sira: null, ruhsat_at: G, harc_odendi: true }, calisabilir: true, engel: null,
            baro: { uyeyim: true, sicil: 1001, durum: 'aktif' }, sinav_sorular: [], uygulamalar: [], avukatlar: [],
            burolar: [{ id: 4, ad: 'Uygar Hukuk Bürosu', kurucu: 'uygarzk', sehir: 'İstanbul · İtibar 63 · 3 kazanılan / 1 kaybedilen', uye_sayi: 3 }], kurum_ucretleri: [{ kurum: 'Hazine ve Maliye Bakanlığı', avukat: 'Av. mustafa', ucret: 200000, birim: 'ay' }, { kurum: 'Batı Kargo Lojistik ve Taşımacılık Anonim Şirketi', avukat: 'Uygar Hukuk Bürosu', ucret: 600000, birim: '30 gün' }, { kurum: 'MBP', avukat: 'Av. celal', ucret: 0, birim: 'dava #25' }], benim_burom: { id: 4, ad: 'Uygar Hukuk Bürosu · Kasa: 119.500 ₺' }, gecmis: [] },
          baro_durum: null, adliye_detay: { beyanlar: [], yorumlar: [], ilgililer: [] }, adliye_dava_ek: { kesin: false, heyet_sayi: 3, gerekli: 2, oy_sayi: 0, istinaf_hakkim: false },
          avukat_dava_durum: { teklifler: [{ id: 3, avukat: 'Celal', taraf: 'davali', tutar: 15000, prim: 0, aciklama: 'Davanızı alırım', durum: 'bekliyor', cevaplayabilirim: true }], vekaletler: [] }, avukat_pazarlik_liste: [],
          baro_dava_bilgi: { benim_taraf: null, muvekkil_taraf: 'davali', vekilim_var: false, dava_acik: true, taraf_zorunlu: ZORUNLU, istinaf_zorunlu: ZORUNLU, istinaf_acik: false, kaybeden: null, sinir: 50000, cuzdan: 30000, baro_uye_sayi: 2, talepler: [], sikayet_edilebilir: [] },
          adliye_kurum_listesi: [{ tur: 'sirket', id: '151', ad: 'Batı Kargo' }, { tur: 'dernek', id: '3', ad: 'Bir Dernek' }],
          hukuk_buro_panel: panel(), hukuk_siralama: { hesap_at: G, itibar: sir, kazanan: sir, gelir: sir, avukat_sayisi: [sir[1], sir[0]], avukatlar: [{ kad: 'celal', buro: 'Uygar Hukuk Bürosu', tamamlanan: 3, kazanilan: 2, oran: 66.7, puan: 15 }] },
          hukuk_buro_profil: { id: 4, ad: 'Uygar Hukuk Bürosu', kurucu: 'uygarzk', sehir: 'İstanbul', kurulus: G, aktif_avukat: 3, kazanilan: 3, kaybedilen: 1, tamamlanan: 4, itibar: 63, istinaf_basari: 1, danismanlik_aktif: 1, avukatlar: ['uygarzk', 'celal'] },
          hukuk_danismanlik_kurumum: [{ id: 10, buro: 'Uygar Hukuk Bürosu', buro_id: 4, itibar: 63, kurum_tur: 'parti', kurum_id: 2, kurum: 'MBP', gun: 30, ucret: 300000, aciklama: 'Bütün davalarınızı takip ederiz.', durum: 'teklif', olusturma: G }],
          hukuk_buro_kasa_cek: { tamam: true }, hukuk_buro_prim_ode: { tamam: true }, hukuk_buro_uye_cikar: { tamam: true }, hukuk_danismanlik_teklif: { tamam: true, id: 11 }, hukuk_danismanlik_karar: { durum: 'aktif' },
          hukuk_gorev_teklif: { tamam: true, id: 6, durum: 'avukat_bekliyor' }, hukuk_gorev_yanit: { durum: 'atandi' }, avukat_teklif_karar_kurum: { durum: 'kabul' }, hukuk_danismanlik_iptal: { tamam: true },
          // 04.12.2026: kurum talebi
          hukuk_danismanlik_kurumlarim: [{ tur: 'parti', id: 2, ad: 'MBP', sozlesmeli: false }, { tur: 'sirket', id: 151, ad: 'Batı Kargo', sozlesmeli: true }],
          hukuk_danismanlik_talepler: [{ id: 1, kurum_tur: 'sirket', kurum_id: 999, kurum: 'Doğu Tekstil Sanayi ve Ticaret Anonim Şirketi', gun: 15, aciklama: 'Açık davamız var', zaman: G, isteyen: 'Ali Veli', teklif_verildi: false, sozlesmeli: false },
                                       { id: 2, kurum_tur: 'parti', kurum_id: 2, kurum: 'MBP', gun: 30, aciklama: '', zaman: G, isteyen: 'Ben', teklif_verildi: true, sozlesmeli: false }],
          hukuk_danismanlik_talep: { tamam: true, id: 1 } };
        if (ad in sabit) return sabit[ad];
        throw new Error('sahte: ' + ad); } };
      D.durum = { profil: { il_id: 34, kad: 'Ben', parti: null, makamlar: [], cuzdan: { para: 30000 } } }; D.sekme = 'adliye'; D.yigin = [];
    });
    const yaz = async ad => { if (shot) await page.screenshot({ path: path.join(shot, gen + '_' + ad + '.png'), fullPage: true }); };
    const tasma = async ad => { const f = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(f <= 1, gen + ' px yatay taşma (' + ad + '): ' + f); };
    const cagri = ad => page.evaluate(a => calls.filter(c => c.ad === a).map(c => c.args), ad);

    // 1) Adliye girişi
    await page.evaluate(() => adliyeEkrani());
    await page.getByText('Avukat Ofisleri', { exact: true }).first().click();   // Adliye menü merkezi: bürolar bu bölümde
    await page.waitForSelector('#hbGiris');
    let t = await page.locator('#icerik').textContent();
    assert.match(t, /Hukuk bürom/); assert.match(t, /Sıralamalar/); assert.match(t, /Kurumuma gelen danışmanlık teklifleri/); assert.match(t, /İtibar 63/);
    // 07.12.2026: kurumların avukat ücretleri
    const ku = await page.locator('#kurumAvukatUcret').textContent();
    assert.match(ku, /Hazine ve Maliye BakanlığıAv\. mustafa200\.000 ₺ay/); assert.match(ku, /600\.000 ₺30 gün/); assert.match(ku, /Ücretsizdava #25/);
    assert.ok(await page.locator('#kurumAvukatUcret').isVisible());
    await tasma('adliye'); await yaz('1_adliye');

    // 2) Hukuk bürom — sahip
    await page.evaluate(() => hukukBuroAc());
    await page.waitForSelector('text=Büro kasası');
    t = await page.locator('#icerik').textContent();
    assert.match(t, /Büro sahibisin/); assert.match(t, /Kasadaki para119\.500 ₺/); assert.match(t, /İtibar puanı63/); assert.match(t, /Büroya kazandırdığı: 8\.000 ₺/);
    assert.match(t, /Danışmanlık sözleşmesi/); assert.match(t, /Çalışan primi/); assert.match(t, /%80’i avukata, %20’i büro kasasına/); assert.match(t, /Yanıt bekleyen davetler: Av\. ayse/);
    assert.equal(await page.locator('#icerik b >> text=Uygar Hukuk Bürosu <b>').count() > 0, true, 'HTML kaçışı');
    await tasma('panel_sahip'); await yaz('2_panel_sahip');
    await page.getByRole('button', { name: 'Kasadan cüzdanıma aktar' }).click();
    await page.fill('#hbTutar', '5000'); await page.click('#hbGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_buro_kasa_cek'));
    assert.deepEqual((await cagri('hukuk_buro_kasa_cek'))[0], { p_tutar: 5000 });
    await page.getByRole('button', { name: 'Prim öde' }).first().click();
    await page.fill('#hbTutar', '750'); await page.fill('#hbNot', 'Kasım primi'); await yaz('3_prim'); await page.click('#hbGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_buro_prim_ode'));
    assert.deepEqual((await cagri('hukuk_buro_prim_ode'))[0], { p_kad: "Av'Uzun_Kullanici_Adi_Olan_Avukat", p_tutar: 750, p_aciklama: 'Kasım primi' });
    await page.getByRole('button', { name: 'Bürodan çıkar' }).first().click();
    await page.click('#evet');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_buro_uye_cikar'));
    await page.getByRole('button', { name: 'Kuruma danışmanlık teklif et' }).click();
    await page.waitForSelector('#hbSirket'); await tasma('teklif_modal'); await yaz('4_teklif');
    await page.fill('#hbUcret', '100000'); await page.click('#hbGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_danismanlik_teklif'));
    assert.deepEqual((await cagri('hukuk_danismanlik_teklif'))[0], { p_kurum_tur: 'sirket', p_kurum_id: 151, p_gun: 7, p_ucret: 100000, p_aciklama: '' });
    await page.getByRole('button', { name: 'Kurumun davasına avukat görevlendir' }).click();
    await page.fill('#hbDava', '104'); await page.click('#hbGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_gorev_teklif'));
    assert.deepEqual((await cagri('hukuk_gorev_teklif'))[0], { p_sozlesme: 9, p_dava: 104, p_kad: 'uygarzk' });

    // 3) Üye görünümü: kasa ve hareket yok, görev kabulü var
    await page.evaluate(() => { ROL = 'uye'; D.yigin = []; hukukBuroAc(); });
    await page.waitForSelector('text=Büro avukatı');
    t = await page.locator('#icerik').textContent();
    assert.doesNotMatch(t, /Büro kasası/); assert.doesNotMatch(t, /Gelir ve gider geçmişi/); assert.match(t, /Bürodan ayrıl/); assert.match(t, /Görevi kabul et/);
    await page.getByRole('button', { name: 'Görevi kabul et' }).click();
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_gorev_yanit'));
    await tasma('panel_uye'); await yaz('5_panel_uye');

    // 4) Bürosuz
    await page.evaluate(() => { ROL = 'yok'; D.yigin = []; hukukBuroAc(); });
    await page.waitForSelector('text=Bir hukuk bürosuna bağlı değilsin');
    t = await page.locator('#icerik').textContent();
    assert.match(t, /tarihinden sonra yeni dava alabilmek için/); assert.match(t, /Büro aç \/ davetlerimi gör/);

    // 5) Sıralamalar ve profil
    await page.evaluate(() => { D.yigin = []; hukukSiralamaAc(); });
    await page.waitForSelector('text=En itibarlı hukuk büroları');
    await page.getByRole('button', { name: 'Gelir', exact: true }).click();
    t = await page.locator('#icerik').textContent();
    assert.match(t, /gelir tutarları yalnız kendi sahibine görünür/); assert.doesNotMatch(t, /120\.000/);
    await page.getByRole('button', { name: 'Avukatlar', exact: true }).click();
    await page.waitForSelector('text=En başarılı avukatlar');
    await tasma('siralama'); await yaz('6_siralama');
    await page.getByRole('button', { name: 'İtibar', exact: true }).click();
    await page.getByRole('button', { name: 'Profil' }).first().click();
    await page.waitForSelector('text=Süren danışmanlık sözleşmesi');
    await page.evaluate(() => modalKapat());

    // 6) Kurum yetkilisine gelen teklif
    await page.evaluate(() => hukukKurumTeklifleri());
    await page.waitForSelector('text=Bütün davalarınızı takip ederiz.');
    await tasma('kurum_teklif'); await yaz('7_kurum_teklif');
    await page.getByRole('button', { name: 'Kabul et' }).click();
    await page.click('#evet');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_danismanlik_karar'));
    assert.deepEqual((await cagri('hukuk_danismanlik_karar'))[0], { p_id: 10, p_kabul: true });

    // 6b) 04.12.2026: Kurum yetkilisi bürodan teklif ister (nasıl işler kutusu + talep)
    await page.evaluate(() => hukukKurumTeklifleri());
    await page.waitForSelector('text=Nasıl işler?');
    await tasma('kurum_nasil'); await yaz('7b_kurum_nasil');
    await page.getByRole('button', { name: 'Bir hukuk bürosundan teklif iste' }).click();
    await page.waitForSelector('#hbBuro');
    assert.equal(await page.locator('#hbKurum option').count(), 1, 'sözleşmeli kurum listelenmemeli');
    await page.selectOption('#hbBuro', '1'); await page.selectOption('#hbGun', '15'); await page.fill('#hbNot', 'Davamız var');
    await tasma('kurum_iste'); await yaz('7c_kurum_iste');
    await page.click('#hbGonder');
    await page.waitForFunction(() => calls.some(c => c.ad === 'hukuk_danismanlik_talep'));
    assert.deepEqual((await cagri('hukuk_danismanlik_talep'))[0], { p_buro: 1, p_kurum_tur: 'parti', p_kurum_id: 2, p_gun: 15, p_aciklama: 'Davamız var' });
    // Büro profilinden doğrudan iste
    await page.evaluate(() => hukukBuroProfil(4));
    await page.getByRole('button', { name: 'Kurumum için bu bürodan teklif iste' }).click();
    await page.waitForSelector('#hbKurum'); assert.equal(await page.locator('#hbBuro').count(), 0);
    await page.click('#hbGonder');
    await page.waitForFunction(() => calls.filter(c => c.ad === 'hukuk_danismanlik_talep').length === 2);
    assert.equal((await cagri('hukuk_danismanlik_talep'))[1].p_buro, 4);
    // 6c) Büro sahibi gelen talebe teklif verir (ön doldurulmuş pencere)
    await page.evaluate(() => { ROL = 'sahip'; D.yigin = []; hukukBuroAc(); });
    await page.waitForSelector('text=Senden teklif isteyen kurumlar');
    t = await page.locator('#icerik').textContent();
    assert.match(t, /Teklif verdin/); assert.match(t, /Açık davamız var/);
    await tasma('buro_talep'); await yaz('7d_buro_talep');
    await page.getByRole('button', { name: 'Bu kuruma teklif ver' }).click();
    await page.waitForSelector('#hbUcret');
    assert.equal(await page.inputValue('#hbTur'), 'sirket'); assert.equal(await page.inputValue('#hbSirket'), '999'); assert.equal(await page.inputValue('#hbGun'), '15');
    await page.fill('#hbUcret', '45000'); await page.click('#hbGonder');
    await page.waitForFunction(() => calls.filter(c => c.ad === 'hukuk_danismanlik_teklif').length >= 2);
    const tk = await cagri('hukuk_danismanlik_teklif');
    assert.deepEqual(tk[tk.length - 1], { p_kurum_tur: 'sirket', p_kurum_id: 999, p_gun: 15, p_ucret: 45000, p_aciklama: '' });

    // 7) Dava dosyası: zorunlu değilken ve zorunluyken
    await page.evaluate(() => { D.yigin = []; return adliyeDosya(25); });
    await page.waitForSelector('text=Kurum kasasından öde');
    t = await page.locator('#icerik').textContent();
    assert.doesNotMatch(t, /avukatla temsil edilmek zorunda/);
    await page.evaluate(() => { ZORUNLU = true; return adliyeDosya(25); });
    await page.waitForSelector('#hbDosya');
    t = await page.locator('#icerik').textContent();
    assert.match(t, /Bu dosyada kurum avukatla temsil edilmek zorunda/); assert.doesNotMatch(t, /Kendi savunmamı \/ beyanımı sun/); assert.doesNotMatch(t, /Bu davada kendini temsil edebilir/);
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'baro_dava_bilgi').length), 4, 'modül ek baro_dava_bilgi isteği atmamalı (baro.js + avukat_zorunlu.js: dosya başına 2)');
    await tasma('dosya'); await yaz('8_dosya');
    await page.getByRole('button', { name: 'Kurum kasasından öde' }).click();
    await page.click('#evet');
    await page.waitForFunction(() => calls.some(c => c.ad === 'avukat_teklif_karar_kurum'));
    assert.deepEqual((await cagri('avukat_teklif_karar_kurum'))[0], { p_teklif: 3, p_kabul: true });
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hataları: ' + hatalar.join(' | '));
  console.log('hukuk_burolari_arayuz: TAMAM');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
