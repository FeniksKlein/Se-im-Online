// Kullanım: node gelistirici/build/derle.js && node gelistirici/test/makam_odalari_arayuz.js
// (Playwright + Chrome gerekir; PLAYWRIGHT_YOLU / CHROME_YOLU ile yol verilebilir; görüntüler ./shots/makam klasörüne yazılır)
// Derlenmiş oyunda (dist/index.html) Belediye Başkanlığı Makamı, Şehir Ekonomi Masası, Şehir Ekonomisi vitrini ve
// Milletvekili Makam Odası ekranlarını örnek (kurgu) veriyle 390 ve 320 px genişlikte açar; hata, taşma ve 44 px dokunma alanı denetler.
const { chromium } = require(process.env.PLAYWRIGHT_YOLU || 'playwright');
const path = require('path'), fs = require('fs');
const kok = path.join(__dirname, '..');
const CIKTI = path.join(process.cwd(), 'shots', 'makam');

// ---- örnek veri (kurgu isimler) ----
function ornek() {
  const simdi = Date.now(), sa = 3600e3, gun = 24 * sa, iso = (ms) => new Date(simdi + ms).toISOString();
  const K = (kod, grup, alan, ad, aciklama, olumlu, olumsuz, acilis, gunluk, sure, bekleme, etki, mem, karne, bitis, ek) => Object.assign({
    kod, grup, alan, ad, aciklama, olumlu, olumsuz, acilis_bedel: acilis, gunluk_bedel: gunluk, sure_gun: sure, bekleme_gun: bekleme, etki, mem_gun: mem, karne: karne || {}, bitis_etki: bitis || {},
    celisen: [], karar_id: null, bas: null, bit: null, harcanan: null, hazir_at: null, celisen_aktif: null }, ek || {});
  const katalog = [
    K('esnaf_destek_hatti', 'politika', 'Ticaret', 'Esnafa faizsiz işletme desteği', 'Belediye, çarşı esnafının kira ve stok yükünü hafifleten faizsiz destek hattı açar.', 'Müşteri sayısı ve halkın harcaması artar; dükkânlar daha çok satar.', 'Her gece kasadan pay gider; çarşıda fiyatlar bir miktar yükselir.', 0.0591, 0.0063, null, 0, { talep: 0.03, alim: 0.02, fiyat: 0.005 }, 0.03),
    K('yaya_carsi', 'politika', 'Ticaret', 'Trafiğe kapalı çarşı', 'Şehir merkezindeki ana cadde araçlara kapatılır, yayalara ve vitrinlere bırakılır.', 'Çarşıda gezen çoğalır: müşteri sayısı artar, halk memnun olur.', 'Merkezde kiralar yükselir (işyeri açmak pahalılaşır); ulaşım karnesi düşer.', 0.0654, 0.0021, null, 0, { talep: 0.04, kurulus: 0.04 }, 0.10, { ulasim: -3 }, null, { karar_id: 11, bas: iso(-3 * gun), harcanan: 0.0717 }),
    K('ucretsiz_otopark', 'politika', 'Ticaret', 'Çarşıda ücretsiz otopark', 'Belediye otoparkları alışveriş saatlerinde ücretsiz olur.', 'Çarşıya gelen artar; müşteri sayısı ve memnuniyet yükselir.', 'Otopark geliri gider (her gece kasadan düşer); merkezde trafik artar, ulaşım karnesi düşer.', 0.0253, 0.0042, null, 0, { talep: 0.025 }, 0.06, { ulasim: -2 }, null, { celisen_aktif: 'Otopark ve işgaliye zammı' }),
    K('isgaliye_zammi', 'politika', 'Maliye', 'Otopark ve işgaliye zammı', 'Otopark, masa-sandalye işgaliyesi ve tabela harçlarına zam yapılır.', 'Belediye kasasına her gece ek gelir girer.', 'Çarşıya gelen azalır (müşteri sayısı düşer); halk ve esnaf memnuniyeti her gece geriler.', 0, -0.0084, null, 0, { talep: -0.03 }, -0.15, null, null, { karar_id: 12, bas: iso(-1 * gun), harcanan: -0.0084 }),
    K('yatirim_ofisi', 'politika', 'Yatırım', 'Tek durak yatırım ofisi', 'Ruhsat, imar ve altyapı işleri tek masada, birkaç günde bitirilir.', 'İlde işyeri (fabrika, mağaza, şube) açmanın gideri düşer; şehre yatırımcı çeker.', 'Ofisin giderleri her gece kasadan ödenir.', 0.0897, 0.0053, null, 0, { kurulus: -0.08 }, 0),
    K('semt_pazari', 'politika', 'Tüketici', 'Semt pazarları ve üretici tezgâhı', 'Her mahallede haftalık pazar kurulur; üretici aracısız satar.', 'Fiyat düzeyi düşer, halkın alım gücü ve memnuniyeti artar.', 'Market ve mağaza müşterisinin bir kısmı pazara kayar: müşteri sayısı biraz düşer.', 0.0338, 0.0021, null, 0, { fiyat: -0.015, alim: 0.02, talep: -0.015 }, 0.08, null, null, { hazir_at: iso(2 * gun) }),
    K('alisveris_festivali', 'faaliyet', 'Ticaret', 'Alışveriş festivali', 'Üç gün boyunca çarşı süslenir, konserler ve çekilişler yapılır.', 'Festival boyunca müşteri sayısı belirgin artar, harcama yükselir.', 'Bedeli peşin ödenir; festival süresince fiyatlar bir miktar yükselir.', 0.1583, 0, 3, 10, { talep: 0.08, alim: 0.02, fiyat: 0.01 }, 0.15, null, null, { karar_id: 13, bas: iso(-2 * gun - 15 * sa), bit: iso(9 * sa), harcanan: 0.1583 }),
    K('yatirimci_zirvesi', 'faaliyet', 'Yatırım', 'Yatırımcı zirvesi', 'Dört gün boyunca yatırımcılara arsa, ruhsat ve harç kolaylığı sunulur.', 'Zirve süresince ilde işyeri açma gideri belirgin düşer; yeni şirket ve şube çeker.', 'Pahalıdır; "para ziyafete gitti" eleştirisiyle memnuniyet her gece biraz geriler.', 0.211, 0, 4, 14, { kurulus: -0.12 }, -0.10),
    K('carsi_yenileme', 'faaliyet', 'Altyapı', 'Çarşıda yol ve kaldırım yenileme', 'Dört gün süren büyük çalışma: yollar kazılır, kaldırımlar ve aydınlatma yenilenir.', 'Çalışma bitince şehrin gelişmişliği kalıcı artar, memnuniyet yükselir, ulaşım karnesi 14 gün artar.', 'Çalışma sürerken çarşı kazı alanıdır: müşteri sayısı düşer, halk her gece söylenir. Yarıda durdurulursa kazanç gelmez.', 0.1899, 0, 4, 14, { talep: -0.05 }, -0.20, { ulasim: -4 }, { gelisim: 0.6, memnuniyet: 1.5, karne: { ulasim: 6 } }, { celisen_aktif: 'Alışveriş festivali' })
  ];
  const kisi = (kad, ad, kisa, renk, sonSa) => ({ kad, ad, kisa, renk, son: iso(-sonSa * sa) });
  const talep = (id, kod, ad, durum, ekle) => Object.assign({ id, il_id: 42, kod, ad, grup: 'politika', acan: { ad: 'Selim Karaaslan', kad: 'selim_k', il: 'Konya', kisa: 'ADP', renk: '#1565c0' },
    gerekce: 'Çarşıda fiyatlar bir ayda çok yükseldi; esnaf da vatandaş da zorlanıyor. Üretici tezgâhları kurulsun, aracı aradan çıksın.', olusturma: iso(-5 * sa), son: iso(67 * sa), durum, yanit: null, yanit_at: null,
    benim: false, imza: 3, imzaladim: false, imzacilar: [{ kad: 'selim_k', ad: 'Selim Karaaslan', kisa: 'ADP', renk: '#1565c0' }, { kad: 'nur_ayd', ad: 'Nur Aydemir', kisa: 'CYP', renk: '#c62828' }, { kad: 'hakan_t', ad: 'Hakan Tunçbilek', kisa: null, renk: null }] }, ekle || {});
  const kararlar = katalog.filter(k => k.karar_id).map(k => ({ id: k.karar_id, kod: k.kod, grup: k.grup, alan: k.alan, ad: k.ad, olumlu: k.olumlu, olumsuz: k.olumsuz, etki: k.etki, mem_gun: k.mem_gun, bas: k.bas, bit: k.bit, talepli: k.kod === 'yaya_carsi' }));
  const ilJson = { il_id: 42, il: 'Konya', memnuniyet: 78.4, gelisim: 90.1,
    endeks: { talep: 2.41, alim: 0.93, kurulus: 0.98, uretim: 0.99, fiyat: 0.99 }, etki: { talep: 0.08, alim: 0.02, kurulus: 0.04, uretim: 0, fiyat: 0.01 }, ham: { talep: 0.09, alim: 0.02, kurulus: 0.04, uretim: 0, fiyat: 0.01 },
    baskan: { kad: 'demir_oz', ad: 'Demir Özkaynak', kisa: 'CYP', renk: '#c62828' }, kararlar };
  const masa = Object.assign({}, ilJson, { baskan: true, acik: true, zaman: iso(0), kasa: 4.2031, gunluk_gelir: 0.1055, gunluk_gider: 0.0236, slot: { politika: 3, faaliyet: 2 },
    sinir: { talep: [-0.08, 0.08], alim: [-0.06, 0.06], kurulus: [-0.15, 0.10], uretim: [-0.06, 0.05], fiyat: [-0.03, 0.03] }, durdur_bekleme_gun: 3, karne_ort: 71.3, isyeri: 186,
    gecelik: -0.0063, gecelik_mem: 0.10, katalog,
    gecmis: [{ id: 5, ad: 'İstihdam ve kariyer fuarı', grup: 'faaliyet', bas: iso(-9 * gun), kapanis: iso(-7 * gun), durum: 'bitti', toplam: 0.0844, baskan: 'Demir Özkaynak' },
      { id: 4, ad: 'Tasarruf genelgesi', grup: 'politika', bas: iso(-14 * gun), kapanis: iso(-10 * gun), durum: 'durduruldu', toplam: -0.0211, baskan: 'Demir Özkaynak' }],
    talepler: [talep(31, 'semt_pazari', 'Semt pazarları ve üretici tezgâhı', 'bekliyor'), talep(29, 'istihdam_fuari', 'İstihdam ve kariyer fuarı', 'kabul', { imza: 5, yanit: 'Fuar alanı hazır; önümüzdeki hafta açıyoruz.', yanit_at: iso(-9 * gun), olusturma: iso(-10 * gun) })] });
  const vitrin = Object.assign({}, ilJson, { acik: true, zaman: iso(0), vekilim: true, sinir: masa.sinir,
    talepler: [talep(31, 'semt_pazari', 'Semt pazarları ve üretici tezgâhı', 'bekliyor')],
    firsat: { kurulus: [{ il_id: 26, il: 'Eskişehir', oran: -0.14 }, { il_id: 38, il: 'Kayseri', oran: -0.08 }], talep: [{ il_id: 42, il: 'Konya', oran: 0.08 }, { il_id: 7, il: 'Antalya', oran: 0.06 }], uretim: [{ il_id: 41, il: 'Kocaeli', oran: -0.05 }] } });
  const sehir = { il_id: 42, il_ad: 'Konya', kasa: 4.2031, memnuniyet: 78.4, gelisim: 90.1, temel_gelir: 0.0912, bina_gelir: 0.0143, temel_gider: 0.0171, bina_gider: 0.0065, istihdam: 820, kapasite: 3400, cevre: 4,
    binalar: [{ kod: 'hastane', ad: 'Şehir Hastanesi', kategori: 'Saglik', durum: 'aktif', seviye: 2 }, { kod: 'otopark', ad: 'Katlı Otopark', kategori: 'Ulasim', durum: 'askida', seviye: 1 }], programlar: [], hareketler: [] };
  const detay = { karne: { ortalama: 71.3, taban: 57, olcek: 1.4, alanlar: [] }, kriz: { id: 9, baslik: 'Kar yağışı: yollar kapandı', metin: 'Yoğun kar yağışı ulaşımı durdurdu.', son: iso(14 * sa), secenekler: [] }, kriz_gecmis: [],
    kredi: { toplam_borc: 0.4, limit: 1.2, faiz: { 10: 0.02, 20: 0.045, 30: 0.07 }, borclar: [], son_kredi: null }, gunluk_gelir: 0.1055, tl_milyar: 1000000 };
  const vekil = {
    vekil: true, zaman: iso(0), il_id: 42, il: 'Konya', bas: iso(-9 * gun), kimlik: { ad: 'Selim Karaaslan', kad: 'selim_k', il: 'Konya', kisa: 'ADP', renk: '#1565c0', parti_id: 3 }, gorevler: ['Grup Başkanvekili'], secildigi: null,
    donem: { kanun_teklif: 2, soru: 5, hb: 3, gorusme: 4 },
    isler: { oylama: 3, oylama_ilk: { id: 2390, baslik: 'Esnaf Kredilerinde Faiz Desteği Hakkında Kanun Teklifi', oy_bit: iso(5 * sa) }, randevu: 2, hb_soru: 4, ziyaret_talep: 1, sehir_talep: 1, devamsizlik: false, not: 2 },
    ajanda: [
      { tur: 'gk', id: 77, baslik: 'Genel Kurul', bas: iso(8 * sa), bit: iso(11 * sa), benim: true },
      { tur: 'hb', id: 501, baslik: 'Esnafla buluşma: kira ve vergi sorunları', bas: iso(27 * sa), bit: iso(27.75 * sa), benim: true, kim: null, soru: 0 },
      { tur: 'ziyaret', ztur: 'esnaf', id: 44, baslik: 'Sanayi sitesi esnaf ziyareti', bas: iso(27.5 * sa), bit: iso(28 * sa), benim: false, kim: 'Konya Milletvekili Nur Aydemir' },
      { tur: 'randevu', id: 45, baslik: 'Okul servisleri denetimi', bas: iso(31 * sa), bit: iso(31.25 * sa), benim: true, kim: 'Millî Eğitim Bakanı' },
      { tur: 'hb', id: 502, baslik: 'Gençlerle buluşma: iş ve burs', bas: iso(52 * sa), bit: iso(52.75 * sa), benim: false, kim: 'Hakan Tunçbilek', soru: 0 },
      { tur: 'heyet', id: 46, baslik: 'Ticaret Odası yönetimiyle görüşme', bas: iso(75 * sa), bit: iso(75.5 * sa), benim: true, kim: 'Konya Ticaret Odası' }],
    il_vekilleri: [Object.assign(kisi('nur_ayd', 'Nur Aydemir', 'CYP', '#c62828', 0.05), { gorevler: [], ayni_parti: false }), Object.assign(kisi('hakan_t', 'Hakan Tunçbilek', null, null, 5), { gorevler: [], ayni_parti: false }),
      Object.assign(kisi('ozan_yld', 'Ozan Yıldırımtürk', 'ADP', '#1565c0', 30), { gorevler: ['TBMM Başkanvekili'], ayni_parti: true }), Object.assign(kisi('ipek_dgn', 'İpek Doğanay', 'MHY', '#6a1b9a', 110), { gorevler: [], ayni_parti: false })],
    vekil_sayisi: 567,
    bolge: { memnuniyet: 78.4, gelisim: 90.1, karne: 71.3, oyuncu: 64, baskan: Object.assign(kisi('demir_oz', 'Demir Özkaynak', 'CYP', '#c62828', 2), {}), vali: kisi('aylin_v', 'Aylin Vardarlı', null, null, 20), eko_karar: 3,
      eko_etki: { talep: 0.08, alim: 0.02, kurulus: 0.04, uretim: 0, fiyat: 0.01 }, hb_30: 11 },
    takip: {
      hb_soru: [{ id: 1, bulusma: 498, metin: 'Sanayi sitesindeki yol ne zaman yapılacak? Kamyonlar giremiyor, siparişler gecikiyor.', zaman: iso(-20 * sa), begeni: 7, soran: 'Kerem Aksoylu' },
        { id: 2, bulusma: 498, metin: 'Öğrenci bursları için Meclis\'te bir çalışmanız var mı?', zaman: iso(-21 * sa), begeni: 3, soran: 'Elif Güneri' }],
      ziyaret_talep: [{ id: 5, gorusme: 40, metin: 'Çarşıda otopark sorunu çözülsün; müşteri park yeri bulamayınca başka yere gidiyor.', destek: 9, durum: 'takipte', soran: 'Mert Çınaroğlu', zaman: iso(-3 * gun) }],
      soru: [{ id: 9, no: 214, bakanlik: 'Ulaştırma ve Altyapı Bakanlığı', konu: 'Konya çevre yolunun tamamlanma tarihi', zaman: iso(-2 * gun), son: iso(13 * gun), yanit: false, yanit_at: null },
        { id: 8, no: 198, bakanlik: 'Millî Eğitim Bakanlığı', konu: 'Köy okullarında öğretmen açığı', zaman: iso(-6 * gun), son: iso(9 * gun), yanit: true, yanit_at: iso(-4 * gun) }],
      sehir_talep: [talep(31, 'semt_pazari', 'Semt pazarları ve üretici tezgâhı', 'bekliyor', { benim: true, imzaladim: true })] },
    notlar: [{ id: 3, metin: 'Esnaf odası başkanından randevu iste', tamam: false, zaman: iso(-2 * sa) }, { id: 2, metin: 'Çevre yolu soru önergesinin cevabını takip et', tamam: false, zaman: iso(-gun) }, { id: 1, metin: 'Grup toplantısı konuşmasını yaz', tamam: true, zaman: iso(-3 * gun) }] };
  const katalogKisa = katalog.map(k => ({ kod: k.kod, grup: k.grup, alan: k.alan, ad: k.ad, aciklama: k.aciklama, olumlu: k.olumlu, olumsuz: k.olumsuz, sure_gun: k.sure_gun, etki: k.etki, mem_gun: k.mem_gun }));
  const ara = [Object.assign(kisi('bora_eks', 'Bora Ekşioğlu', 'CYP', '#c62828', 1), { il: 'Eskişehir', gorevler: [] }), Object.assign(kisi('sena_esk', 'Sena Eskicioğlu', 'ADP', '#1565c0', 50), { il: 'Trabzon', gorevler: ['Genel Başkan Yardımcısı'] })];
  return { masa, vitrin, sehir, detay, vekil, katalogKisa, ara };
}

(async () => {
  fs.mkdirSync(CIKTI, { recursive: true });
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || '/usr/bin/google-chrome', args: ['--no-sandbox'] });
  const hatalar = [], cagrilar = [];
  async function oturum(rol, en, adimlar) {
    const c = await b.newContext({ viewport: { width: en, height: 844 }, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    const s = await c.newPage();
    const et = rol + '@' + en;
    s.on('pageerror', e => hatalar.push(et + ' sayfa: ' + e.message));
    s.on('console', m => { if (m.type() === 'error' && !/net::|Failed to load|supabase|ERR_/.test(m.text())) hatalar.push(et + ' konsol: ' + m.text().slice(0, 200)); });
    await s.route(/^https?:/, r => r.abort());
    await s.goto('file://' + path.join(kok, 'dist/index.html'));
    await s.waitForTimeout(800);
    await s.evaluate(([O, rol]) => {
      window.__cagri = [];
      const yanit = { sehir_eko_masa: rol === 'bel' ? O.masa : { baskan: false }, sehir_eko_vitrin: O.vitrin, sehir_eko_katalog: O.katalogKisa, belediye_sehir_paneli: O.sehir, belediye_detay_paneli: O.detay,
        mv_makam: rol === 'mv' ? O.vekil : { vekil: false }, mv_kulis_ara: O.ara, tbmm_vekil_karne: { puan: 71.5, sira: 42, toplam: 567 } };
      API = { rpc: (ad, arg) => { window.__cagri.push(ad); return ad in yanit ? Promise.resolve(JSON.parse(JSON.stringify(yanit[ad]))) : /^(sehir_eko_baslat|sehir_eko_durdur|sehir_eko_talep_yanit|mv_sehir_talep_|mv_not_)/.test(ad) ? Promise.resolve({ tamam: true }) : Promise.reject(new Error('örnek veride yok: ' + ad)); } };
      D.durum = { profil: { kad: rol === 'bel' ? 'demir_oz' : 'selim_k', ad_soyad: rol === 'bel' ? 'Demir Özkaynak' : 'Selim Karaaslan', parti: rol === 'bel' ? { id: 2, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' } : { id: 3, ad: 'Adalet ve Demokrasi Partisi', kisa: 'ADP', renk: '#1565c0' },
        makamlar: rol === 'bel' ? [{ tur: 'bel', il_id: 42, il_ad: 'Konya' }] : rol === 'mv' ? [{ tur: 'mv', il_id: 42, il_ad: 'Konya' }] : [], cuzdan: { para: 125000 }, il: { id: 42, ad: 'Konya' }, yetkiler: {} }, takvim: [] };
      D.sekme = 'devlet'; D.yigin = [];
    }, [ornek(), rol]);
    for (const [ad, fn, bekle] of adimlar) {
      await s.evaluate(() => { ['pointerdown', 'touchstart', 'click'].forEach(t => document.body.dispatchEvent(new Event(t, { bubbles: true }))); });
      try { await s.evaluate(fn); } catch (e) { hatalar.push(et + ' ' + ad + ': ' + e.message.slice(0, 300)); }
      await s.waitForTimeout(bekle || 500);
      const olcu = await s.evaluate(() => {
        const m = document.querySelector('#modal .mo') || document.querySelector('#icerik .mo'); if (!m) return { yok: true };
        const g = m.getBoundingClientRect();
        const tasan = [...m.querySelectorAll('*')].filter(e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.right > g.right + 1.5 && !e.closest('.mo-hap,.mo-antet'); }).slice(0, 3).map(e => (e.className || e.tagName) + ':' + Math.round(e.getBoundingClientRect().right - g.right));
        const kucuk = [...m.querySelectorAll('button,select,input,textarea')].filter(e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height < 40 && !e.closest('.mo-bas'); }).slice(0, 3).map(e => (e.className || e.tagName) + ':' + Math.round(e.getBoundingClientRect().height));
        const bos = /undefined|NaN|\[object/.test(m.innerText) ? m.innerText.match(/.{0,30}(undefined|NaN|\[object).{0,30}/)[0] : null;
        const yuk = document.getElementById('icerik') ? document.getElementById('icerik').scrollHeight : 0;
        return { tasan, kucuk, bos, yuk, yatay: document.documentElement.scrollWidth > window.innerWidth + 1 };
      });
      if (olcu.yok) { if (!/yonetim/.test(ad)) hatalar.push(et + ' ' + ad + ': ekran çizilmedi'); }
      else {
        if (olcu.tasan.length) hatalar.push(et + ' ' + ad + ' taşma: ' + olcu.tasan.join(' | '));
        if (olcu.kucuk.length) hatalar.push(et + ' ' + ad + ' küçük dokunma alanı: ' + olcu.kucuk.join(' | '));
        if (olcu.bos) hatalar.push(et + ' ' + ad + ' boş değer: ' + olcu.bos);
        if (olcu.yatay) hatalar.push(et + ' ' + ad + ' yatay kaydırma');
      }
      const modalAcik = await s.evaluate(() => !!document.querySelector('#modal'));
      if (!modalAcik && olcu.yuk > 760) { await s.setViewportSize({ width: en, height: Math.min(olcu.yuk + 170, 6000) }); await s.waitForTimeout(150); }
      await s.screenshot({ path: path.join(CIKTI, `${rol}_${en}_${ad}.png`) });
      await s.setViewportSize({ width: en, height: 844 });
    }
    cagrilar.push(et + ': ' + [...new Set(await s.evaluate(() => window.__cagri))].join(', '));
    await c.close();
  }
  const tikla = (sec) => `(() => { const e = document.querySelector(${JSON.stringify(sec)}); if (!e) throw new Error('yok: ' + ${JSON.stringify(sec)}); e.click(); })()`;
  for (const en of [390, 320]) {
    await oturum('bel', en, [
      ['1_makam', 'belMakamAc()', 800],
      ['2_eko_ozet', 'D.yigin = []; sehirEkoAc("ozet")', 700],
      ['3_eko_politika', tikla('[data-mo="sek:politika"]'), 600],
      ['4_baslat_pencere', tikla('[data-mo="baslat:esnaf_destek_hatti"]'), 500],
      ['5_eko_faaliyet', 'modalKapat(); ' + tikla('[data-mo="sek:faaliyet"]'), 600],
      ['6_eko_talepler', tikla('[data-mo="sek:talepler"]'), 600],
      ['7_ret_pencere', tikla('[data-mo="tret:31"]'), 500],
      ['8_eko_gecmis', 'modalKapat(); ' + tikla('[data-mo="sek:gecmis"]'), 600],
      ['9_yonetim', 'modalKapat(); sekmeAc("yonetim")', 900]
    ]);
    await oturum('mv', en, [
      ['1_makam', 'mvMakamAc()', 900],
      ['2_yasama', 'D.yigin = []; mvMasaAc("yasama")', 600],
      ['3_denetim', 'D.yigin = []; mvMasaAc("denetim")', 600],
      ['4_bolge', 'D.yigin = []; mvMasaAc("bolge")', 600],
      ['5_talep_pencere', tikla('[data-mo="yenitalep"]'), 700],
      ['6_saha', 'modalKapat(); D.yigin = []; mvMasaAc("saha")', 600],
      ['7_kulis', 'D.yigin = []; mvMasaAc("kulis")', 600],
      ['8_kulis_ara', '(() => { const i = document.querySelector("#moKA"); i.value = "esk"; i.dispatchEvent(new Event("input", { bubbles: true })); })()', 900],
      ['9_kisi_pencere', tikla('[data-mo="kisi:nur_ayd"]'), 500],
      ['10_defter', 'modalKapat(); D.yigin = []; mvMasaAc("defter")', 600],
      ['11_vitrin', 'D.yigin = []; sehirEkoVitrinAc(42)', 700]
    ]);
  }
  await oturum('uye', 390, [['1_vitrin', 'sehirEkoVitrinAc(42)', 700]]);
  await b.close();
  console.log(cagrilar.join('\n'));
  console.log(hatalar.length ? 'HATALAR:\n' + hatalar.join('\n') : 'hata yok');
  console.log(fs.readdirSync(CIKTI).length + ' görüntü → ' + CIKTI);
  process.exit(hatalar.length ? 1 : 0);
})();
