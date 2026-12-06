// Dernekler arayüz testi (sahte RPC, ağ yok, canlıya bağlanmaz).
// Çalıştır: HTML_PATH=gelistirici/dist/index.html NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/dernek_arayuz.js [ekran_klasörü]
// Denetlenenler: ana sayfa (künye, sekmeler, Derneklerim / Keşfet / Sokak / Yardım), arama ve alan süzgeci,
// tekrar eden liste olmaması, dernek sayfası (künye, yönetim masası, sekmeler, diğer bölümler),
// eski enjekte kartların görünmemesi, 320/390 px yatay taşma, sayfa hatası.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../../docs/index.html');
const html = fs.readFileSync(htmlYol, 'utf8')
  .replace(/<script src="https:[^"]+"><\/script>/g, '')
  .replace(/<script src="([\w.-]+\.js)(?:\?[^"]*)?"><\/script>/g, (t, ad) => {
    const f = path.join(path.dirname(htmlYol), ad);
    return fs.existsSync(f) ? '<script>' + fs.readFileSync(f, 'utf8') + '</script>' : t;
  });
const klasor = process.argv[2] || null;
const ESKI = process.env.ESKI === '1'; // değişiklik öncesi derlemenin ekran görüntüsü için (denetimler atlanır)
const veri = require('./veri/gorunum_ornek.js');

const saat = 36e5, gun = 864e5, simdi = Date.now();
const iso = (ms) => new Date(simdi + ms).toISOString();
const D_LISTE = [
  [1, 'Atatürkçü Düşünme Ve İlerici Hareket Derneği', 'genel', 'Genel', 'İstanbul', 'TuranRiver', 8, 81, true],
  [2, 'Cumhuriyetçi Halk Hareketi', 'genel', 'Genel', 'Giresun', 'mustafaozdm', 8, 6, true],
  [3, 'Türk Gençlik Teşkilatı', 'genclik', 'Gençlik', 'Ankara', 'Sadıközerçağlar77', 7, 81, true],
  [4, 'Sosyal Demokrasi Vakfı', 'genel', 'Genel', 'İstanbul', 'ArvenTora', 5, 8, true],
  [5, 'Ege Doğa Derneği', 'cevre', 'Çevre', 'İzmir', 'Ada', 4, 3, true],
  [6, 'Önce Hürriyet Derneği', 'hak', 'İnsan Hakları', 'Tunceli', 'halilmutlu', 3, 2, false],
  [7, 'Anadolu Esnaf Birliği', 'esnaf', 'Esnaf ve Meslek', 'Konya', 'Kerem', 3, 4, false],
  [8, 'Kadın Emeği Platformu', 'kadin', 'Kadın', 'İzmir', 'Selin', 3, 2, false],
  [9, 'Patili Dostlar', 'hayvan', 'Hayvan Hakları', 'Eskişehir', 'mert_a', 2, 1, false],
  [10, 'Emek ve Adalet Sendikası', 'emek', 'Emek ve Sendika', 'Kocaeli', 'Barış', 2, 3, false],
  [11, 'Kent Hakkı Derneği', 'yerel', 'Kent ve Yerel', 'Bursa', 'Deniz', 2, 1, false],
  [12, 'Bilim ve Eğitim Vakfı', 'egitim', 'Eğitim', 'Ankara', 'Ece', 2, 2, false],
  [13, 'Kültür Sanat Atölyesi', 'kultur', 'Kültür ve Sanat', 'Antalya', 'Zeynep', 1, 1, false],
  [14, 'Özgür Düşünceler', 'genel', 'Genel', 'Adana', 'ak1n', 1, 1, false],
  [15, 'Karadeniz Çevre Gönüllüleri', 'cevre', 'Çevre', 'Trabzon', 'Oğuz', 1, 1, false],
  [16, 'Genç Girişimciler', 'genclik', 'Gençlik', 'İstanbul', 'Can', 1, 1, false]
].map(([id, ad, alan, alan_ad, merkez, baskan, uye, sube, uyesiyim]) => ({ id, ad, alan, alan_ad, merkez, baskan, uye, sube, uyesiyim }));
const dj = (id) => { const d = D_LISTE.find(x => x.id === id); return { id: d.id, ad: d.ad }; };
const eylem = (o) => Object.assign({ hedef_tur: 'genel', hedef_id: null, hedef_ad: null, il: null, il_id: null, bas: null, bit: null, yazan: 'Ada',
  canli: false, bitti: false, katilim: null, katildim: false, benim_ilim: false }, o);
const AKIS = {
  protestolar: [
    eylem({ id: 41, dernek: dj(3), tur: 'protesto', baslik: 'Gençlere barınma hakkı', metin: 'Yurt fiyatları el yakıyor. Kızılay meydanında buluşuyoruz.', il: 'İzmir', il_id: 35, bas: iso(-20 * 60e3), bit: iso(40 * 60e3), canli: true, katilim: 23, benim_ilim: true }),
    eylem({ id: 42, dernek: dj(5), tur: 'protesto', baslik: 'Kordon\'a beton dökülmesin', metin: 'Kıyı imarına karşı Gündoğdu\'dayız.', il: 'İzmir', il_id: 35, bas: iso(5 * saat), bit: iso(6 * saat), katilim: 0, benim_ilim: true }),
    eylem({ id: 43, dernek: dj(10), tur: 'protesto', baslik: 'Asgari ücret insanca yaşamaya yetsin', metin: 'Fabrika önünde basın açıklaması ve yürüyüş.', il: 'Kocaeli', il_id: 41, bas: iso(26 * saat), bit: iso(27 * saat), katilim: 0 })
  ],
  aciklamalar: [
    eylem({ id: 31, dernek: dj(14), tur: 'bildiri', baslik: 'Özgür Düşünce Derneği', metin: 'Türkiye\'de, özgür düşünceyi yaymak ve bu uğurda çalışmalar yapacağımızı haykırmaya başlıyoruz. Her vatandaşın "Bugün tutuklanır mıyım?, şunu desem birşey olur mu?" gibi kaygılardan arındığı bir Türkiye\'de yaşamak için var gücümüzle gerek sahada gerek sosyal medyada gücümüzü kullanacağız.', zaman: iso(-2 * saat) }),
    eylem({ id: 32, dernek: dj(4), tur: 'destek', baslik: 'Adayımız belli: Ece', metin: 'Vakfımız İzmir milletvekili adayı Ece\'yi destekliyor.', hedef_tur: 'oyuncu', hedef_ad: 'Ece', zaman: iso(-5 * saat) }),
    eylem({ id: 33, dernek: dj(1), tur: 'basin', baslik: 'Cumhuriyetin 103. yılında', metin: 'Cumhuriyetimizin kuruluş yıl dönümünü kutluyor, bütün yurttaşlarımızı törenlere davet ediyoruz.', zaman: iso(-26 * saat) }),
    eylem({ id: 34, dernek: dj(10), tur: 'basin', baslik: 'Vergi paketine itiraz', metin: 'Yeni vergi düzenlemesi emekçinin sırtına yük bindiriyor. Meclis\'i paketi geri çekmeye çağırıyoruz.', hedef_tur: 'kanun', hedef_id: '12', hedef_ad: 'Vergi Usul Kanunu', zaman: iso(-50 * saat) })
  ]
};
const detay = (id, rol) => {
  const d = D_LISTE.find(x => x.id === id);
  const uyeler = [{ kad: d.baskan, il: d.merkez, rol: 'baskan', il_id: 35 }, { kad: 'Selin', il: 'İzmir', rol: 'yonetim', il_id: 35, il_baskani: false }, { kad: 'Mert', il: 'Bursa', rol: 'uye', il_id: 16, il_baskani: false }, { kad: 'Deniz', il: 'Ankara', rol: 'uye', il_id: 6, il_baskani: false }].slice(0, Math.max(1, d.uye));
  if (rol && !uyeler.some(u => u.kad === 'Ada')) uyeler.push({ kad: 'Ada', il: 'İzmir', rol });
  const iller = ['İzmir', 'Manisa', 'Aydın', 'Muğla', 'Denizli', 'İstanbul', 'Ankara', 'Bursa'];
  return {
    id: d.id, ad: d.ad, alan: d.alan, alan_ad: d.alan_ad, amac: id === 14 ? 'Özgür düşüncenin Türkiye\'de bağımsız bir şekilde ifade edilebilmesini savunan oluşum.' : 'Kıyılarımızı, ormanlarımızı ve zeytinliklerimizi korumak; kent ve doğa arasında yaşanabilir bir denge kurmak için çalışırız. Fidan dikimi, kıyı temizliği ve bilgilendirme toplantıları düzenleriz.',
    kapali: false, kurulus: '2026-10-11T09:00:00Z', kurucu: d.baskan, baskan: d.baskan, merkez: d.merkez, merkez_il: 35,
    kasa: rol ? 184250 : null, rolum: rol || null, yetkili: rol === 'baskan' || rol === 'yonetim', harc: 25000,
    uyeler, subeler: Array.from({ length: Math.min(d.sube, iller.length) }, (_, i) => ({ il_id: 35 + i, il: i === 0 ? d.merkez : iller[i], merkez: i === 0 })),
    sube_ucretleri: { 1: 1000, 2: 2000, 3: 3000 },
    hareketler: rol === 'baskan' ? [{ zaman: iso(-3 * saat), tutar: 5000, aciklama: 'Selin bağış yaptı' }, { zaman: iso(-28 * saat), tutar: -2000, aciklama: 'Manisa şubesi açıldı' }, { zaman: iso(-50 * saat), tutar: 25000, aciklama: 'Kuruluş bağışı' }] : null,
    eylemler: id === 14 ? [AKIS.aciklamalar[0]] : [AKIS.protestolar[1], eylem({ id: 51, dernek: dj(id), tur: 'basin', baslik: 'Zeytinliklere maden ruhsatı verilmesin', metin: 'Zeytinlik alanlarda madencilik faaliyetine izin veren düzenleme geri çekilmelidir. Yasal süreci sonuna kadar takip edeceğiz.', zaman: iso(-30 * saat) }),
      eylem({ id: 52, dernek: dj(id), tur: 'protesto', baslik: 'Körfez temizlensin', metin: 'Körfezdeki kirliliğe dikkat çekmek için buluştuk.', il: 'İzmir', il_id: 35, bas: iso(-4 * gun), bit: iso(-4 * gun + saat), bitti: true, katilim: 17 })]
  };
};


// 06.12.2026: tedarik_secici.js (mağaza mal alma) + dernek_bagis.js (bağış görünürlüğü) arayüz testi.
// Çalıştır: HTML_PATH=gelistirici/dist/index.html NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/tedarik_bagis_arayuz.js [ekran_klasörü]
const URUNLER = [
  ['sut','Süt','gida','market',40,90],['ekmek','Ekmek','gida','market',8,20],['yumurta','Yumurta','gida','market',30,70],
  ['akilli_telefon','Akıllı telefon','teknoloji','market',9000,18000],['cimento','Çimento','malzeme','market',150,320],
  ['latte','Latte','gida','kahve',20,90],['hamburger','Hamburger','gida','fastfood',45,140]
].map(([kod,ad,grup,kategori,maliyet,satis])=>({kod,ad,grup,kategori,maliyet,satis,parti:100,dakika:30}));
const TED = [
  [101,'Ege Süt Fabrikası','sut',300,62],[102,'Anadolu Gıda','sut',120,55],[103,'Trakya Çiftlik','sut',40,71],
  [102,'Anadolu Gıda','ekmek',500,14],[104,'Fırın Sanayi','ekmek',90,12],[101,'Ege Süt Fabrikası','yumurta',80,48],
  [105,'Tekno Üretim','akilli_telefon',12,12500],[106,'Mega Elektronik','akilli_telefon',5,11900],
  [107,'Yapı Çimento','cimento',400,210],[108,'Kahve Dünyası Üretim','latte',60,40],[109,'Burger Fabrik','hamburger',70,80]
].map(([sirket,ad,urun,adet,fiyat])=>({sirket,ad,urun,adet,fiyat,il:35}));
const PANEL = { simdi:new Date().toISOString(), urunler:URUNLER, tedarikciler:TED,
  sirketler:[{id:900,ad:'Mahalle Marketim',tur:'magaza',kategori:'market',kasa:50000,yonetici:true,il:35,il_ad:'İzmir'}],
  stok:[{sirket:900,urun:'sut',adet:12,fiyat:95,maliyet:60}], uretim:[], oto:[], satislar:[] };
const OZET = (id) => id ? { id, ad:'Ege Doğa Derneği', kapali:false, cuzdan:170036, en_az:100, toplam:2412000, bagisci:37, hafta:627100, benim:5000,
  liste:[{kad:'halilmutlu',ad:'Halil Mutlu',tutar:500000,adet:1},{kad:'coeruleus',ad:'Deniz Mumcu',tutar:120000,adet:12},{kad:'Thesoth',ad:'Necmettin Kaya',tutar:45000,adet:3},{kad:'Selin',ad:'Selin Ak',tutar:5000,adet:2}],
  son:[{kad:'Thesoth',ad:'Necmettin Kaya',tutar:1000,zaman:new Date().toISOString()},{kad:'halilmutlu',ad:'Halil Mutlu',tutar:500000,zaman:new Date(Date.now()-7*36e5).toISOString()}] }
  : { cuzdan:170036, en_az:100, dernekler:D_LISTE.map(d=>({id:d.id,ad:d.ad,alan:d.alan,merkez:d.merkez,uye:d.uye})),
  one_cikan:[{id:5,ad:'Ege Doğa Derneği',tutar:627100,kisi:9},{id:1,ad:'Atatürkçü Düşünme Ve İlerici Hareket Derneği',tutar:120400,kisi:14},{id:9,ad:'Patili Dostlar',tutar:45000,kisi:6}],
  comertler:[{kad:'halilmutlu',ad:'Halil Mutlu',tutar:500000},{kad:'firtina',ad:'Ali Alkan',tutar:65809},{kad:'Nzr',ad:'Naz Uygur',tutar:46000}] };

(async () => {
  const browser = await chromium.launch({ headless: true });
  const sonuc = [];
  for (const W of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: W, height: 844 }, isMobile: true, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    const hatalar = []; page.on('pageerror', e => hatalar.push(e.message));
    await page.route('**/*', r => r.request().url() === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
    await page.goto('http://oyun.test/'); await page.waitForTimeout(300);
    await page.evaluate(({ v, liste, detaylar, panel, ozetK, ozetD }) => {
      window.PROFIL = v.profil; window.__cagri = [];
      window.onayla = async () => true;
      API = { rpc: async (ad, arg) => {
        window.__cagri.push([ad, arg]);
        if (ad === 'durum') return { simdi: new Date().toISOString(), profil: PROFIL, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
        if (ad === 'dernekler') return JSON.parse(JSON.stringify(liste));
        if (ad === 'dernek_akis') return { aciklamalar: [], protestolar: [] };
        if (ad === 'dernek_detay') return JSON.parse(JSON.stringify(detaylar[arg.p_dernek] || detaylar[5]));
        if (ad === 'dernek_bagis_ozet') return JSON.parse(JSON.stringify(arg && arg.p_dernek ? Object.assign({}, ozetD, { id: arg.p_dernek }) : ozetK));
        if (ad === 'dernek_bagis') { window.__bagis = arg; return detaylar[5]; }
        if (ad === 'eko_ticaret_panel') return JSON.parse(JSON.stringify(panel));
        if (ad === 'eko_ticaret_islem') { window.__toptan = arg; return { tamam: true }; }
        if (ad === 'kimlikler') return {}; if (ad === 'rozetler') return { bildirim: 0, ozel: 0, sohbet: 0 };
        if (ad === 'partiler' || ad === 'kanunlar') return [];
        return v.rpc[ad] ?? null;
      } };
      D.durum = { profil: PROFIL, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
      try { sessionStorage.clear(); localStorage.clear(); } catch (_) {}
    }, { v: veri, liste: D_LISTE, detaylar: { 5: detay(5, 'baskan'), 14: detay(14, null) }, panel: PANEL, ozetK: OZET(0), ozetD: OZET(5) });
    const foto = async (ad, tam) => { if (klasor) await page.screenshot({ path: path.join(klasor, `${ad}_${W}.png`), fullPage: !!tam }); };
    const tasma = () => page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth + 1 || [...document.querySelectorAll('#modal *, #icerik *')].some(el => { const r = el.getBoundingClientRect(); return r.width && r.right > window.innerWidth + 1 && getComputedStyle(el).position !== 'fixed' && !el.closest('.dv-yatay,.ts-kat'); }));

    // Dernekler ana ekranı: bağış kartı
    await page.evaluate(() => sekmeAc('dernek')); await page.waitForTimeout(900);
    assert.ok(await page.evaluate(() => !!document.querySelector('.dv[data-dv="kok"] #dbKok .db-buyuk')), 'Ana ekranda bağış kartı');
    assert.ok(await page.evaluate(() => document.querySelector('#dbKok').innerText.includes('Ege Doğa Derneği')), 'Öne çıkan dernek');
    assert.ok(!await tasma(), 'Ana ekran taşma'); await foto('bagis_ana');
    // Dernek seç + bağış
    await page.evaluate(() => dernekBagisSec()); await page.waitForTimeout(300);
    await page.fill('#dbAra', 'patili'); await page.waitForTimeout(100);
    assert.strictEqual(await page.evaluate(() => [...document.querySelectorAll('.db-sec')].filter(b => !b.hidden).length), 1, 'Dernek arama');
    await page.click('.db-sec:not([hidden])'); await page.click('.db-hizli button[data-t="5000"]');
    assert.ok(!await tasma(), 'Seçim penceresi taşma'); await foto('bagis_sec');
    await page.click('#dbTamam'); await page.waitForTimeout(300);
    assert.deepStrictEqual(await page.evaluate(() => window.__bagis), { p_dernek: 9, p_tutar: 5000 }, 'Seçili derneğe bağış');
    sonuc.push('ana ekran: bağış kartı, öne çıkanlar, dernek seçip bağış (arama + hızlı tutar)');

    // Dernek sayfası: bağışçılar kartı + bağış penceresi
    await page.evaluate(() => ekranAc(() => stkDetay(5))); await page.waitForTimeout(900);
    assert.ok(await page.evaluate(() => !!document.querySelector('.dv[data-dv="detay"] #dbDetay .db-satir')), 'Bağışçılar kartı');
    assert.ok(await page.evaluate(() => document.querySelector('#dbDetay').innerText.includes('Halil Mutlu')), 'Bağışçı adı');
    assert.ok(!await tasma(), 'Dernek sayfası taşma');
    if (klasor) { const h = await page.evaluate(() => document.getElementById('icerik').scrollHeight + 200); await page.setViewportSize({ width: W, height: Math.min(5000, h) }); await page.waitForTimeout(150); await foto('bagis_dernek_sayfa'); await page.setViewportSize({ width: W, height: 844 }); }
    await page.evaluate(() => stkBagisModal(5)); await page.waitForTimeout(300);
    await page.fill('#dbTutar', '50'); await page.click('#dbTamam'); await page.waitForTimeout(150);
    assert.ok((await page.textContent('#dbHata')).includes('100'), 'En az 100 ₺ uyarısı');
    await page.click('.db-hizli button[data-t="25000"]'); await foto('bagis_pencere');
    await page.evaluate(() => { window.__bagis = null; });
    await page.click('#dbTamam'); await page.waitForTimeout(300);
    assert.deepStrictEqual(await page.evaluate(() => window.__bagis), { p_dernek: 5, p_tutar: 25000 }, 'Dernek sayfasından bağış');
    sonuc.push('dernek sayfası: bağışçılar (toplam/hafta/ilk 10/son), bağış penceresi, en az 100 ₺');

    // Mağaza mal alma
    await page.evaluate(() => tcWholesale(900)); await page.waitForTimeout(400);
    const kat = await page.evaluate(() => [...document.querySelectorAll('.ts-kat button')].map(b => b.innerText.replace(/\s+/g, ' ').trim()));
    assert.ok(kat[0] && kat[0].includes('Mağazana uygun'), 'Varsayılan: mağazana uygun ' + JSON.stringify(kat)); assert.ok(kat.some(k => k.includes('Teknoloji')), 'Tür sekmeleri');
    const urunSay = await page.evaluate(() => document.querySelectorAll('.ts-urun').length);
    assert.strictEqual(urunSay, 5, 'Market mağazasına uygun 5 ürün (süt, ekmek, yumurta, telefon, çimento)');
    assert.ok(!await tasma(), 'Mal alma taşma'); await foto('tedarik_liste');
    await page.click('.ts-kat button[data-k="gida|market"]'); await page.waitForTimeout(100);
    assert.strictEqual(await page.evaluate(() => document.querySelectorAll('.ts-urun').length), 3, 'Market gıda süzgeci');
    // Süt: satıcılar ucuzdan pahalıya
    await page.click('.ts-urun[data-u="sut"] > button'); await page.waitForTimeout(100);
    const sira = await page.evaluate(() => [...document.querySelectorAll('.ts-urun[data-u="sut"] .ts-s')].map(b => b.innerText.replace(/\s+/g, ' ')));
    assert.ok(sira[0].includes('Anadolu Gıda') && sira[0].includes('En uygun'), 'En ucuz başta, rozetli: ' + sira[0]);
    assert.ok(sira[2].includes('Trakya') && sira[2].includes('+%29'), 'Pahalı satıcıda fark yüzdesi: ' + sira[2]);
    await page.click('.ts-urun[data-u="sut"] .ts-s[data-s="0"]'); await page.fill('#tsAdet', '20'); await page.waitForTimeout(100);
    assert.ok((await page.textContent('#tsAl')).includes('1.100'), 'Toplam tutar düğmede');
    assert.ok(!await tasma(), 'Seçim taşma'); await foto('tedarik_secim');
    await page.fill('#tsAra', 'telef'); await page.click('.ts-kat button[data-k="tum"]'); await page.waitForTimeout(100);
    assert.strictEqual(await page.evaluate(() => document.querySelectorAll('.ts-urun').length), 1, 'Ürün arama');
    await page.fill('#tsAra', ''); await page.dispatchEvent('#tsAra', 'input');
    await page.click('#tsAl'); await page.waitForTimeout(300);
    assert.deepStrictEqual(await page.evaluate(() => window.__toptan), { p_eylem: 'toptan', p_veri: { sirket: 900, hedef: 102, urun: 'sut', adet: 20 } }, 'Toptan alım isteği');
    // Kasa yetersiz
    await page.evaluate(() => tcWholesale(900)); await page.waitForTimeout(300);
    await page.click('.ts-kat button[data-k="teknoloji|market"]'); await page.click('.ts-urun[data-u="akilli_telefon"] > button'); await page.click('.ts-urun[data-u="akilli_telefon"] .ts-s[data-s="0"]');
    await page.fill('#tsAdet', '5'); await page.waitForTimeout(100);
    assert.ok(await page.evaluate(() => document.querySelector('#tsAl').disabled && document.querySelector('#tsAl').textContent.includes('Kasa yetersiz')), 'Kasa yetersiz uyarısı');
    await page.evaluate(() => modalKapat());
    sonuc.push('mal alma: tür sekmeleri, mağazana uygun, arama, en ucuz rozet/+% fark, toplam, kasa kontrolü, toptan isteği');

    assert.deepStrictEqual(hatalar, [], 'Sayfa hatası: ' + hatalar.join(' | '));
    await page.close();
  }
  await browser.close();
  console.log('TAMAM\n- ' + sonuc.join('\n- '));
})().catch(err => { console.error('HATA:', err.message); process.exit(1); });
