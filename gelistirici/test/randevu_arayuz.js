// 22.12.2026 · Randevu ve Ziyaret arayüz testi. Ağ yok; sahte RPC; kurgusal veri; 390 ve 320 px.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/randevu_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message + ' ' + String(e.stack).split('\n').slice(0, 3).join(' | ')));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_RANDEVU && window.SOHBET_TASARIM_V1);
      await page.evaluate(() => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        const P1 = { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: 'a_yildiz' };
        const K = (kad, ad, unvan, parti) => ({ kad, ad, unvan: unvan || 'Vatandaş', parti: parti || null });
        const BEN = K('ben', 'Deniz Yılmaz', 'Muğla Milletvekili', P1), BAKAN = K('bakan1', 'İbrahim Işık', 'Millî Eğitim Bakanı', P1), ESNAF = K('esnaf1', 'Emirhan Koca Uzunsoyadlıoğlu'), GB = K('gb1', 'Mehmet Yılmaz', 'BKP Genel Başkanı');
        const G = (o) => Object.assign({ id: 1, tur: 'randevu', durum: 'bekliyor', sonuc: null, baslik: 'Görüşme · A ↔ B', konu: 'Okul servisi ücretleri hakkında görüşme', bas: S(60), bit: S(75), oneri_bas: null, son_tarih: S(55), olusturma: S(-30),
          canli: false, acan: ESNAF, acan_unvan: 'Vatandaş', acan_kurum: null, acan_sifat: 'vatandas', muhatap: BEN, muhatap_unvan: 'Muğla Milletvekili', muhatap_kurum: 'TBMM', muhatap_sifat: 'mv:48',
          ziyaret_tur: null, ziyaret_ad: null, il_id: null, il: null, benim_taraf: 'muhatap', bas_miyim: true, hatirlatiyorum: false, katilimci: null, talep: null, beyan: { acan: false, muhatap: false } }, o);
        window.calls = [];
        window.GELEN = [G({ id: 1, aciklama: 'Muğla’daki servis ücretleri çok arttı; veliler adına görüşmek istiyorum.' }),
          G({ id: 2, tur: 'heyet', baslik: 'Heyet Görüşmesi · Gökkuşağı Derneği ↔ Muğla Milletvekili', konu: 'Sivil toplum yasası hakkında görüş alışverişi', acan: K('dernek1', 'Eray Mahir', 'Gökkuşağı Derneği Başkanı'), acan_unvan: 'Gökkuşağı Derneği Başkanı', acan_kurum: 'Gökkuşağı Derneği', acan_sifat: 'dernek:5', bas: S(180), bit: S(210), heyet_sayi: 2 })];
        window.CANLI = G({ id: 7, durum: 'kabul', baslik: 'Görüşme · Deniz Yılmaz ↔ İbrahim Işık', konu: 'Muğla’ya yeni okul yapılması', acan: BEN, acan_unvan: 'Muğla Milletvekili', acan_sifat: 'mv:48', muhatap: BAKAN, muhatap_unvan: 'Millî Eğitim Bakanı', muhatap_sifat: 'bakan:egitim', benim_taraf: 'acan', bas: S(-3), bit: S(12), canli: true, son_tarih: null });
        window.ZIY = G({ id: 9, tur: 'ziyaret', durum: 'kabul', baslik: 'Esnaf Ziyareti · Muğla', konu: 'Çarşı esnafıyla kira ve kredi sorunları', acan: K('vali1', 'Alkım Sağlam', 'Muğla Valisi'), acan_unvan: 'Muğla Valisi', acan_sifat: 'vali:48', muhatap: null, muhatap_unvan: null, muhatap_sifat: null,
          ziyaret_tur: 'esnaf', ziyaret_ad: 'Esnaf Ziyareti', il_id: 48, il: 'Muğla', benim_taraf: null, bas_miyim: false, bas: S(240), bit: S(270), katilimci: 6, talep: 0, uygun: true, son_tarih: null });
        window.BITEN = G({ id: 11, tur: 'ziyaret', durum: 'bitti', sonuc: 'gerceklesti', baslik: 'Esnaf Ziyareti · Muğla', konu: 'Muğla esnafıyla kira ve kredi sorunları', acan: BEN, acan_unvan: 'Muğla Milletvekili', acan_sifat: 'mv:48', muhatap: null, muhatap_unvan: null,
          ziyaret_tur: 'esnaf', ziyaret_ad: 'Esnaf Ziyareti', il_id: 48, il: 'Muğla', benim_taraf: 'acan', bas: S(-300), bit: S(-270), katilimci: 14, talep: 2, yanitsiz_talep: 1, son_tarih: null });
        window.GECMIS = [BITEN, G({ id: 12, durum: 'bitti', sonuc: 'gerceklesti', acan: BEN, acan_unvan: 'Muğla Milletvekili', muhatap: GB, muhatap_unvan: 'BKP Genel Başkanı', benim_taraf: 'acan', bas: S(-600), bit: S(-585), beyan_yapabilirim: true, son_tarih: null, konu: 'Seçim iş birliği' }),
          G({ id: 13, durum: 'red', acan: BEN, muhatap: BAKAN, muhatap_unvan: 'Millî Eğitim Bakanı', benim_taraf: 'acan', bas: S(-900), bit: S(-885), yanit_not: 'Bu konuda il müdürlüğüne başvurun.', son_tarih: null })];
        window.MESAJ = [{ id: 501, kad: 'bakan1', ad: 'İbrahim Işık', metin: 'Hoş geldiniz Sayın Vekilim, sizi dinliyorum.', zaman: S(-2), parti: P1, unvan: 'Millî Eğitim Bakanı', benim: false }];
        const SIF = [{ sifat: 'mv:48', unvan: 'Muğla Milletvekili', kurum: 'Türkiye Büyük Millet Meclisi', sinif: 'makam', il_id: 48, il: 'Muğla', muhatap: true, heyet: false, ziyaret: true, il_sabit: true, ziyaret_turleri: ['esnaf', 'stk'] },
          { sifat: 'gb:1', unvan: 'CYP Genel Başkanı', kurum: 'Cumhuriyet Yolu Partisi', sinif: 'parti', il_id: null, il: null, muhatap: true, heyet: true, ziyaret: true, il_sabit: false, ziyaret_turleri: ['esnaf', 'halk', 'stk', 'teskilat'] }];
        const AYAR = { randevu_dk: 15, heyet_dk: 30, ziyaret_dk: 30, en_erken_dk: 15, ziyaret_en_erken_dk: 60, en_gec_gun: 7, heyet_sinir: 5, erken_giris_dk: 5, beyan_saat: 24 };
        const k = (v) => JSON.parse(JSON.stringify(v));
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'gorusme_ozet') return { acik: true, simdi: S(0), erken_giris_dk: 5, gelen: GELEN.length, karsi: 0, beyan: 1, yaklasan: k(CANLI), ziyaret: k(ZIY) };
          if (ad === 'gorusme_merkez') return { simdi: S(0), acik: true, ayar: AYAR, il_id: 48, il: 'Muğla', sifatlarim: k(SIF), kapali: null, gelen: k(GELEN),
            giden: [k(G({ id: 3, durum: 'karsi', acan: BEN, muhatap: GB, muhatap_unvan: 'BKP Genel Başkanı', benim_taraf: 'acan', oneri_bas: S(300), yanit_not: 'O saatte kurultay var', konu: 'İttifak görüşmesi' })),
              k(G({ id: 4, acan: BEN, muhatap: BAKAN, muhatap_unvan: 'Millî Eğitim Bakanı', benim_taraf: 'acan', konu: 'Öğretmen atamaları' }))],
            yaklasan: [k(CANLI)], ziyaretler: [k(ZIY)], gecmis: k(GECMIS) };
          if (ad === 'gorusme_muhataplar') {
            if (a.p_grup === 'parti' && !a.p_ara) return [{ parti: P1, gb: 'Deniz Yılmaz', uye: 240 }, { parti: { id: 28, ad: 'Birlik ve Kalkınma Partisi', kisa: 'BKP', renk: '#7cb342' }, gb: 'Mehmet Yılmaz', uye: 96 }];
            if (a.p_grup === 'parti') return [Object.assign({ sifat: 'gb:28', makam: 'BKP Genel Başkanı' }, GB)];
            if (a.p_grup === 'ilim') return [Object.assign({ sifat: 'vali:48', makam: 'Muğla Valisi' }, K('vali1', 'Alkım Sağlam', 'Muğla Valisi')), Object.assign({ sifat: 'bel:48', makam: 'Muğla Belediye Başkanı' }, K('bel1', 'Ayşe Kara', 'Muğla Belediye Başkanı', P1))];
            return [Object.assign({ sifat: 'cb', makam: 'Cumhurbaşkanı' }, K('cb1', 'Enver Talat', 'Cumhurbaşkanı', P1)), Object.assign({ sifat: 'bakan:egitim', makam: 'Millî Eğitim Bakanı' }, BAKAN)];
          }
          if (ad === 'gorusme_muhatap') return { simdi: S(0), kisi: a.p_kad === 'gb1' ? GB : BAKAN, ben: false, sifatlar: a.p_kad === 'gb1' ? [{ sifat: 'gb:28', unvan: 'BKP Genel Başkanı', kurum: 'BKP', sinif: 'parti' }] : [{ sifat: 'bakan:egitim', unvan: 'Millî Eğitim Bakanı', kurum: 'Millî Eğitim Bakanlığı', sinif: 'makam' }],
            benim: SIF.map(s => ({ sifat: s.sifat, unvan: s.unvan, kurum: s.kurum, sinif: s.sinif, heyet: s.heyet })), kapali: false, kapali_not: null, engel: false, karne: { yapilan: 4, gelmedi: 1 }, ayar: AYAR };
          if (ad === 'gorusme_ekip') return [K('gby1', 'Selin Aksoy', 'CYP Genel Başkan Yardımcısı (Dış İlişkilerden Sorumlu)', P1), K('gby2', 'Mert Demir', 'İzmir Milletvekili', P1)];
          if (ad === 'gorusme_iste' || ad === 'gorusme_ziyaret_planla') return { tamam: true, id: 20 };
          if (ad === 'gorusme_yanit') { GELEN = GELEN.filter(g => g.id !== a.p_id); return { tamam: true, durum: a.p_karar }; }
          if (ad === 'gorusme_karsi_yanit' || ad === 'gorusme_iptal' || ad === 'gorusme_beyan' || ad === 'gorusme_talep_yanit' || ad === 'gorusme_talep_ilet') return { tamam: true, ikisi: false };
          if (ad === 'gorusme_hatirlat') return { tamam: true, hatirlat: true };
          if (ad === 'gorusme_talep_destek') return { tamam: true, destekledim: true, destek: 4 };
          if (ad === 'gorusme_gir') return { tamam: true, kanal: 'gr:' + a.p_id, bas: CANLI.bas, bit: CANLI.bit, simdi: S(0), tur: 'randevu', yazabilir: true, baslik: CANLI.baslik };
          if (ad === 'gorusme_detay') {
            const yok = { yanitla: false, karsi_yanit: false, iptal: false, bitir: false, gir: false, hatirlat: false, talep: false, talep_yanit: false, destek: false, beyan: false };
            if (a.p_id === 11) return Object.assign(k(BITEN), { simdi: S(0), mod: true, gizli: false, aciklama: 'Çarşı esnafını dinliyorum.', heyet: null, beyanlar: {}, uygun: true, giren: 14, soz_alan: 9,
              yapabilirim: Object.assign({}, yok, { gir: true, talep_yanit: true }), talepler: [
                { id: 31, kisi: ESNAF, metin: 'Çarşıdaki otopark sorunu için Meclis’te önerge verilsin; esnaf müşteri kaybediyor.', zaman: S(-290), destek: 7, durum: 'takipte', yanit: 'Bu hafta önerge veriyorum.', benim: false, destekledim: false },
                { id: 32, kisi: K('esnaf2', 'Weren Taş'), metin: 'KDV indirimi için Maliye Bakanlığı ile görüşülmesini istiyoruz.', zaman: S(-285), destek: 3, durum: 'acik', yanit: null, benim: false, destekledim: false }] });
            if (a.p_id === 9) return Object.assign(k(ZIY), { simdi: S(0), mod: false, gizli: false, aciklama: null, heyet: null, beyanlar: {}, uygun: true, giren: 0, soz_alan: 0, talepler: [], yapabilirim: Object.assign({}, yok, { hatirlat: true }) });
            if (a.p_id === 12) return Object.assign(k(GECMIS[1]), { simdi: S(0), mod: false, gizli: false, heyet: { acan: [], muhatap: [] }, beyanlar: { acan: null, muhatap: { metin: 'Yapıcı bir görüşme oldu.', zaman: S(-500) } }, beyan_son: S(800), yapabilirim: Object.assign({}, yok, { gir: true, beyan: true }) });
            return Object.assign(k(CANLI), { simdi: S(0), mod: false, gizli: false, aciklama: null, heyet: { acan: [], muhatap: [K('yrd1', 'Ali Veli', 'Millî Eğitim Bakan Yardımcısı')] }, beyanlar: {}, beyan_son: S(1500), yapabilirim: Object.assign({}, yok, { gir: true }), talepler: [] });
          }
          if (ad === 'gorusme_ziyaretler') return { simdi: S(0), il_id: a.p_il || 48, il: 'Muğla', yaklasan: [k(ZIY)], gecmis: [k(BITEN)] };
          if (ad === 'sohbet_oku') return { kanal: a.p_kanal, baslik: CANLI.baslik, mesajlar: k(MESAJ.filter(m => a.p_sonra == null || m.id > a.p_sonra)), yazabilir: true, mesaj_silme: true, gizlenen: [], sinyal: 'sohbet:' + a.p_kanal };
          if (ad === 'sohbet_yaz') { MESAJ.push({ id: 502 + MESAJ.length, kad: 'ben', ad: 'Deniz Yılmaz', metin: a.p_metin, zaman: S(0), parti: P1, unvan: 'Muğla Milletvekili', benim: true }); return { tamam: true }; }
          if (ad === 'oyuncu_kart') return { kad: 'bakan1', il_ad: 'Ankara', il_id: 6, parti: P1, unvan: 'Millî Eğitim Bakanı', katilim: S(-90000), ben: false, engelledim: false, rozetler: [], karneler: [], gecmis: [], takip_ediyorum: false, takipci: 3 };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 0 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'ben', il_id: 48, il_ad: 'Muğla', parti: P1, makamlar: [{ tur: 'mv', il_id: 48, il_ad: 'Muğla' }], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 };
      });
      const foto = async (ad) => { if (shot) { await page.waitForTimeout(450); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${w}_${ad}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => {
        const t = await page.evaluate(() => { const ic = document.querySelector('#modal .modal') || document.getElementById('icerik') || document.body; return Math.max(document.documentElement.scrollWidth - window.innerWidth, ic.scrollWidth - ic.clientWidth); });
        assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`);
        const kucuk = await page.evaluate(() => [...document.querySelectorAll('.rv-b, .rv-sec, .rv-tab button, .rv-tl .dg button, .rv-oda-dug button, .rv-g button')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 43.5).map(b => b.textContent.trim().slice(0, 30)));
        assert.deepEqual(kucuk, [], `${ad} ${w}px 44 px'den kısa düğme`);
      };

      // 1) Ana ekran
      await page.evaluate(() => { D.sekme = 'devlet'; D.yigin = []; randevuAc(); });
      await page.waitForSelector('#rvKap .rv-hero');
      let t = await page.locator('#rvKap').innerText();
      for (const x of ['Randevu / görüşme iste', 'Ziyaret planla', 'Yanıtını bekleyenler', 'Kabul et', 'Başka saat öner', 'Reddet', 'Heyet: başkan ve 2 kişi', 'Yaklaşan görüşmelerim', 'CANLI', 'Odaya gir', 'Önerilen saati onayla',
        'Gönderdiğim talepler', 'Yakındaki ziyaretler', 'Esnaf Ziyareti · Muğla', 'Katılacağım, haber ver', 'Geçmiş', '1 talep yanıt bekliyor', '“Görüştük” açıklaması yap', 'Randevu defterim'])
        assert.ok(t.includes(x), `${w}: ana ekranda "${x}" yok`);
      await tasma('ana'); await foto('1_ana');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 99999)); await foto('1b_ana_alt');

      // 2) Muhatap seç → form → heyetle talep
      await page.click('[data-rv-ana="iste"]'); await page.waitForSelector('#rvMuhListe .rv-sec');
      await tasma('muhatap'); await foto('2_muhatap');
      await page.click('[data-rv-tab="parti"]'); await page.waitForSelector('[data-rv-parti="28"]'); await page.click('[data-rv-parti="28"]');
      await page.waitForSelector('[data-rv-kad="gb1"]'); await page.click('[data-rv-kad="gb1"]');
      await page.waitForSelector('#rvKonu');
      t = await page.locator('#modal').innerText(); assert.match(t, /Son 30 günde 4 görüşme yaptı, 1 görüşmeye katılmadı/); assert.match(t, /Türkiye saatiyle/);
      await page.selectOption('#rvBS', 'gb:1|h'); await page.waitForSelector('[data-rv-uye="gby1"]');
      await page.check('[data-rv-uye="gby1"]');
      await page.fill('#rvKonu', 'Seçim iş birliği ve ortak aday'); await page.fill('#rvNot', 'Yerel seçim öncesi görüşmek istiyoruz.');
      await tasma('form'); await foto('3_form');
      await page.click('#rvGonder');
      await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_iste'));
      let c = await son('gorusme_iste');
      assert.equal(c.args.p_kad, 'gb1'); assert.equal(c.args.p_muhatap_sifat, 'gb:28'); assert.equal(c.args.p_sifat, 'gb:1'); assert.deepEqual(c.args.p_heyet, ['gby1']);
      assert.match(c.args.p_bas, /^\d{4}-\d{2}-\d{2}T\d{2}:\d[05]:00\+03:00$/);
      assert.ok(new Date(c.args.p_bas).getTime() - Date.now() > 15 * 60e3, 'varsayılan saat en erken süreden sonra olmalı');
      await page.waitForFunction(() => !document.getElementById('modal'));

      // 3) Gelen talep: kabul
      await page.click('[data-rv-id="1"] [data-rv-ey="kabul"]'); await page.waitForSelector('#rvKTamam'); await foto('4_kabul');
      await page.click('#rvKTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_yanit' && c.args.p_karar === 'kabul' && c.args.p_id === 1));
      await page.waitForFunction(() => !document.querySelector('#rvKap [data-rv-id="1"]'));
      // 4) Heyet talebi: yanıma ekip al + başka saat öner
      await page.click('[data-rv-id="2"] [data-rv-ey="kabul"]'); await page.waitForSelector('#rvKEkip [data-rv-uye]'); await tasma('kabul_heyet'); await page.evaluate(() => modalKapat());
      await page.click('[data-rv-id="2"] [data-rv-ey="karsi"]'); await page.waitForSelector('#rvOTamam'); await tasma('karsi'); await foto('5_karsi');
      await page.click('#rvOTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_yanit' && c.args.p_karar === 'karsi' && /\+03:00$/.test(c.args.p_bas || '')));
      await page.waitForFunction(() => !document.getElementById('modal'));

      // 5) Ziyaret planla (il sabit makam → il seçimi gizli; GB → il seçimi açık, teşkilat türü var)
      await page.click('[data-rv-ana="ziyaret"]'); await page.waitForSelector('#rvZT');
      assert.equal(await page.evaluate(() => getComputedStyle(document.getElementById('rvZIlKap')).display), 'none');
      assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('#rvZT option')].map(o => o.value)), ['esnaf', 'stk']);
      await page.selectOption('#rvZS', 'gb:1');
      assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('#rvZT option')].map(o => o.value)), ['esnaf', 'halk', 'stk', 'teskilat']);
      assert.notEqual(await page.evaluate(() => getComputedStyle(document.getElementById('rvZIlKap')).display), 'none');
      await page.selectOption('#rvZS', 'mv:48');
      await page.fill('#rvZB', 'Çarşı esnafıyla kira ve kredi sorunları'); await tasma('ziyaret_form'); await foto('6_ziyaret_form');
      await page.click('#rvZTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_ziyaret_planla'));
      c = await son('gorusme_ziyaret_planla'); assert.equal(c.args.p_sifat, 'mv:48'); assert.equal(c.args.p_tur, 'esnaf'); assert.equal(c.args.p_il, null);
      assert.ok(new Date(c.args.p_bas).getTime() - Date.now() > 60 * 60e3, 'ziyaret varsayılan saati en erken süreden sonra olmalı');
      await page.waitForFunction(() => !document.getElementById('modal'));

      // 6) Ziyaret tutanağı (ev sahibi): talepler, yanıt, moderatör düğmesi
      await page.click('[data-rv-id="11"] [data-rv-ey="detay"]'); await page.waitForSelector('#modal [data-rv-talep="32"]');
      t = await page.locator('#modal').innerText();
      assert.match(t, /talepler \(2\)/i);
      for (const x of ['Takibe alındı', 'Bu hafta önerge veriyorum.', 'Not aldım', 'Takip edeceğim', 'Yönetim: kaldır', '14 katılımcı', '9 kişi söz aldı']) assert.ok(t.includes(x), `${w}: tutanakta "${x}" yok`);
      await tasma('tutanak'); await foto('7_tutanak');
      await page.click('[data-rv-talep="32"] [data-rv-tey="takipte"]'); await page.waitForSelector('#rvYTamam'); await page.fill('#rvYMetin', 'Maliye Bakanı’ndan randevu istiyorum.');
      await page.click('#rvYTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_talep_yanit' && c.args.p_talep === 32 && c.args.p_durum === 'takipte'));
      await page.waitForSelector('#modal [data-rv-talep="32"]'); await page.evaluate(() => modalKapat());

      // 7) Görüştük açıklaması
      await page.click('[data-rv-id="12"] [data-rv-ey="beyan"]'); await page.waitForSelector('#rvBMetin'); await page.fill('#rvBMetin', 'Verimli bir görüşme oldu.'); await foto('8_beyan');
      await page.click('#rvBTamam'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_beyan' && c.args.p_id === 12 && c.args.p_metin === 'Verimli bir görüşme oldu.'));
      await page.waitForFunction(() => !document.getElementById('modal'));
      await page.click('[data-rv-id="12"] [data-rv-ey="detay"]'); await page.waitForSelector('#modal .rv-beyan');
      assert.match(await page.locator('#modal').innerText(), /Yapıcı bir görüşme oldu/); await page.evaluate(() => modalKapat());

      // 8) Ziyarete "katılacağım" + il takvimi
      await page.click('[data-rv-id="9"] [data-rv-ey="hatirlat"]'); await page.waitForFunction(() => calls.some(c => c.ad === 'gorusme_hatirlat' && c.args.p_id === 9));
      await page.click('[data-rv-ana="takvim"]'); await page.waitForSelector('#rvTakvim #rvTIl');
      t = await page.locator('#rvTakvim').innerText(); assert.match(t, /Planlanan ziyaretler/); assert.match(t, /Yapılan ziyaretler/); await tasma('takvim'); await foto('9_takvim');
      await page.evaluate(() => geriGit()); await page.waitForSelector('#rvKap .rv-hero');

      // 9) Oda: geri sayım şeridi, yazma, bilgi
      await page.click('[data-rv-id="7"] [data-rv-ey="gir"]');
      await page.waitForSelector('#rvOda'); await page.waitForSelector('.shk-kanal .shm');
      t = await page.locator('#rvOda').innerText(); assert.match(t, /Görüşme sürüyor/); assert.match(t, /\d\d:\d\d/); assert.match(t, /Görüşme bilgisi/);
      assert.equal(await page.evaluate(() => document.getElementById('sbBaslik').textContent), 'Görüşme · Deniz Yılmaz ↔ İbrahim Işık');
      await page.waitForFunction(() => /okul yapılması/.test(document.getElementById('rvOda').innerText));
      await page.fill('#yaz', 'Sayın Bakanım, Muğla’ya yeni okul şart.'); await page.click('#gonder');
      await page.waitForFunction(() => calls.some(c => c.ad === 'sohbet_yaz' && c.args.p_kanal === 'gr:7'));
      const s1 = await page.locator('#rvOdaSure').innerText(); await page.waitForTimeout(2100); const s2 = await page.locator('#rvOdaSure').innerText();
      assert.notEqual(s1, s2, 'geri sayım ilerlemeli');
      await tasma('oda'); await foto('10_oda');
      await page.click('[data-rv-oda="detay"]'); await page.waitForSelector('#modal .rv-kutu'); await tasma('oda_bilgi'); await foto('11_oda_bilgi'); await page.evaluate(() => modalKapat());
      await page.evaluate(() => geriGit());

      // 10) Gündem kartı + oyuncu kartı + menü
      await page.waitForFunction(() => /rv-g/.test(window.sandikGundemHtml()));
      await page.evaluate(() => { D.sekme = 'gundem'; D.yigin = []; iskelet('Gündem', '<div class="kart">Akış</div>', {}); });   // Gündem iskeleti sandikGundemHtml'i kendisi yerleştirir
      await page.waitForSelector('#rvGundem .rv-g');
      t = await page.locator('#rvGundem').innerText(); assert.match(t, /Şu an sürüyor/); assert.match(t, /Odaya gir/); assert.match(t, /Görüşmeni kamuoyuna duyur/);
      await tasma('gundem'); await foto('12_gundem');
      await page.click('#rvGundem [data-rv-g^="oda:"]'); await page.waitForSelector('#rvOda');
      await page.evaluate(() => { D.sekme = 'devlet'; D.yigin = []; randevuAc(); }); await page.waitForSelector('#rvKap .rv-hero');   // gerçek Gündem ekranı bu testin sahte verisiyle çizilmez
      await page.evaluate(() => oyuncuKart('bakan1')); await page.waitForSelector('#rvKo'); await foto('13_kart');
      await page.click('#rvKo'); await page.waitForSelector('#rvKonu'); await page.evaluate(() => modalKapat());
      assert.equal(await page.evaluate(() => { soPa('randevu'); return !!document.getElementById('rvKap'); }), true, 'menüden açılmalı');
      await page.close();
    }
  } finally { await browser.close(); }
  assert.deepEqual(hatalar, [], 'sayfa hataları: ' + hatalar.join(' || '));
  console.log('randevu ve ziyaret arayüz testi TAMAM' + (shot ? ' → ' + shot : ''));
})().catch(e => { console.error(e); process.exit(1); });
