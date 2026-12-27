// Sandık paneli arayüz testi (sahte RPC; 390 ve 320 px) — 28.11.2026
// Gündem'deki Sandık düğmesi, panel (oyunu bekleyenler, açık sandıklar, başvurular, takvim, sonuçlar, bilgiler),
// oy pusulasına geçiş, oy sonrası "sıradaki oy", diğer seçimlere yönlendirme, sandik_ozet'siz eski sunucu, taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sandik_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || undefined });
  const hatalar = []; let no = 0;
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
    await page.waitForFunction(() => typeof window.sandikAc === 'function' && typeof iskelet === 'function' && typeof window.sandikGundemHtml === 'function');
    await page.evaluate(() => {
      window.calls = [];
      const now = Date.now(), iso = (ms) => new Date(now + ms).toISOString(), SA = 3600e3, GUN = 86400e3;
      const sec = (id, tur, asama, x) => Object.assign({ id, tur, donem: '2026-12', asama, ara: false, hedef_il_id: null, hedef_il_ad: null, hedef_parti_id: null, hedef_parti: null,
        adayim: false, bagimsiz_adayim: false, oy_verdim: false, oy_engeli: null, katilim: null, basvuru_bas: null, basvuru_bit: null, goreve_bas: null }, x);
      window.ST = { verilen: {}, ozetYok: false, bos: false };
      const takvim = () => ST.bos ? [
        sec(21, 'mv', 'yakinda', { oy_bas: iso(2 * GUN), oy_bit: iso(2 * GUN + 14 * SA), sonuc_at: iso(2 * GUN + 14.5 * SA) })
      ] : [
        sec(5, 'mv_on', 'bitti', { basvuru_bas: iso(-3 * GUN), basvuru_bit: iso(-2 * GUN), oy_bas: iso(-2 * GUN), oy_bit: iso(-GUN - 10 * SA), sonuc_at: iso(-GUN - 9 * SA), katilim: 412 }),
        sec(7, 'cb', 'oy', { oy_bas: iso(-3 * SA), oy_bit: iso(2 * SA), sonuc_at: iso(2.5 * SA), goreve_bas: iso(4 * SA), katilim: 318, oy_verdim: !!ST.verilen[7] }),
        sec(10, 'bel', 'oy', { oy_bas: iso(-3 * SA), oy_bit: iso(3 * SA), sonuc_at: iso(3.5 * SA), goreve_bas: iso(5 * SA), katilim: 96, oy_verdim: !!ST.verilen[10] }),
        sec(9, 'bel_on', 'basvuru', { donem: '2027-01', basvuru_bas: iso(-SA), basvuru_bit: iso(2 * GUN), oy_bas: iso(4 * GUN), oy_bit: iso(4 * GUN + 14 * SA), sonuc_at: iso(4 * GUN + 14.5 * SA) }),
        sec(11, 'kurultay', 'yakinda', { basvuru_bas: iso(6 * GUN), basvuru_bit: iso(9 * GUN), oy_bas: iso(10 * GUN), oy_bit: iso(10 * GUN + 14 * SA), sonuc_at: iso(10 * GUN + 14.5 * SA), goreve_bas: iso(10 * GUN + 16 * SA) }),
        sec(12, 'kurultay', 'oy', { donem: 'x', oy_bas: iso(-SA), oy_bit: iso(5 * SA), sonuc_at: iso(5.5 * SA),
          oy_engeli: 'CYP üyesisin, ancak partiye 27 Kasım 21:10 tarihinde katıldın. Bu kurultayda oy kullanabilmek için en geç 25 Kasım 10:00 itibarıyla üye olmak gerekiyordu.' })
      ];
      const ozet = () => ({ simdi: iso(0), vekil: false, liste: [
        { kaynak: 'oda', id: 3, baslik: 'İstanbul Ticaret Odası Başkanlık Seçimi', kurum: 'Şirket başına 1 oy · 2 oy hakkın var', asama: 'oy', aday_bit: iso(-SA), oy_bas: iso(-SA), oy_bit: iso(6 * SA), oy_hakki: true, engel: null, oy_verdim: false, bekleyen: 2, adayim: false, aday_sayisi: 3, il_id: 34 },
        { kaynak: 'il_kongre', id: 4, baslik: 'İstanbul İl Kongresi', kurum: 'CYP · il başkanı seçimi', asama: 'oy', aday_bit: iso(-2 * SA), oy_bas: iso(-2 * SA), oy_bit: iso(8 * SA), oy_hakki: true, engel: null, oy_verdim: true, adayim: false, aday_sayisi: 2, parti_id: 1, il_id: 34 },
        { kaynak: 'dernek', id: 6, baslik: 'Anadolu Gençlik ve Dayanışma Derneği Genel Kurulu', kurum: 'Dernek · başkan ve yönetim kurulu seçimi', asama: 'aday', aday_bit: iso(10 * SA), oy_bas: iso(10 * SA), oy_bit: iso(34 * SA), oy_hakki: true, engel: null, oy_verdim: false, adayim: false, aday_sayisi: 1, dernek_id: 9 },
        { kaynak: 'referandum', id: 8, baslik: 'Halk Oylaması', kurum: 'Anayasa değişikliği: Cumhurbaşkanlığı görev süresi', asama: 'bekle', oy_bas: iso(3 * GUN), oy_bit: iso(3 * GUN + 12 * SA), oy_hakki: true, engel: null, oy_verdim: false, adayim: false, aday_sayisi: null }
      ] });
      const detay = (id) => ({ id, tur: id === 7 ? 'cb' : 'bel', asama: 'oy', oy_bas: iso(-3 * SA), oy_bit: iso(id === 7 ? 2 * SA : 3 * SA), sonuc_at: iso(3.5 * SA), goreve_bas: iso(5 * SA), katilim: 100,
        oy_verdim: !!ST.verilen[id], oy_engeli: null, benim_il: 34, destekler: {},
        secenekler: [{ hedef: id * 100 + 1, kad: 'Ayşe Yılmaz Karabekiroğulları', renk: '#c62828', parti_id: 1, kisa: 'CYP', il_id: 34, vaat: 'Herkes için adalet.', vaatler: [], itibar: null },
                     { hedef: id * 100 + 2, kad: 'Mehmet Demir', renk: '#ef8f00', parti_id: 2, kisa: 'MBP', il_id: 6, vaat: null, vaatler: [], itibar: null }] });
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'durum') return { profil: D.durum.profil, takvim: takvim(), simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
        if (ad === 'sandik_ozet') { if (ST.ozetYok) throw new Error('function public.sandik_ozet() does not exist'); return ST.bos ? { simdi: iso(0), liste: [] } : ozet(); }
        if (ad === 'secim_detay') return detay(a.p_secim);
        if (ad === 'oy_ver') { ST.verilen[a.p_secim] = true; return { tamam: true }; }
        if (ad === 'ihaleler') return { acik: [] };
        if (['oda_panel', 'sos_dernek_durum', 'referandum_detay'].includes(ad)) throw new Error('Deneme: hedef ekran verisi yok');   // yalnız yönlendirme sınanır
        if (['haberler', 'referandumlar', 'kanunlar', 'mitingler', 'miting_haklarim'].includes(ad)) return [];
        if (['ilk_adimlar', 'meclis', 'dernek_akis', 'meclis_baskanlik', 'ittifak_bilgi', 'kriz_merkezi'].includes(ad)) return null;
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 34, il_ad: 'İstanbul', kad: 'Ben', parti: { id: 1, kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi', renk: '#c62828' }, makamlar: [], cuzdan: { para: 1000, dolu: false }, yetkiler: { liste: [] }, hesap_engeli: null },
        takvim: takvim(), simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
      D.yigin = []; D.sekme = 'gundem';
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const et = (m) => gen + 'px · ' + m;
    const cek = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(500); const h = await page.evaluate(() => { const i = document.getElementById('icerik'); return i ? i.scrollHeight : 0; }); await page.setViewportSize({ width: gen, height: Math.min(6000, Math.max(640, h + 160)) }); await page.screenshot({ path: path.join(shot, `${String(++no).padStart(2, '0')}_${gen}_${ad}.png`) }); await page.setViewportSize({ width: gen, height: gen === 320 ? 640 : 844 }); } };
    const tasma = async () => page.evaluate(() => [...document.querySelectorAll('#icerik .so-sandik-giris *, #snKok *, #snSira *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).map(el => (el.className || el.tagName) + ':' + (el.textContent || '').slice(0, 40)));

    // 1) Gündem: Sandık düğmesi en üstte, açık oy kartları Gündem'e dizilmez
    await page.evaluate(() => gundemEkrani());
    await page.waitForSelector('#icerik > .so-sandik-giris .sn-giris.acik');
    await page.waitForFunction(() => /3 sandık oyunu bekliyor/.test(document.querySelector('.so-sandik-giris').textContent));
    const g = await page.textContent('.so-sandik-giris');
    assert.match(g, /Sandık açık · oyunu kullan/, et('düğme başlığı'));
    assert.match(g, /Oy kullan/, et('düğme çağrısı'));
    assert.equal(await page.$('#icerik > .so-canli-oylama'), null, et('açık oy kartları Gündemde yok'));
    assert.ok(await page.evaluate(() => { const ic = document.getElementById('icerik'), s = ic.querySelector(':scope>.so-sandik-giris'), k = ic.querySelector(':scope>.so-gundem-kisa'); return s && k && (s.compareDocumentPosition(k) & Node.DOCUMENT_POSITION_FOLLOWING) > 0; }), et('Sandık, Basın-Yayın kısayollarından önce'));
    assert.deepEqual(await tasma(), [], et('gündem düğmesi taşma'));
    await cek('gundem');

    // 2) Panel
    await page.$eval('.so-sandik-giris .sn-giris', el => el.click());
    await page.waitForSelector('#snKok .sn-kart.oy');
    const p = await page.textContent('#snKok');
    assert.match(p, /3 sandık oyunu bekliyor/, et('üst özet'));
    assert.match(p, /Oyunu bekleyen sandıklar/, et('bekleyen başlığı'));
    assert.match(p, /Cumhurbaşkanlığı Seçimi/, et('CB sandığı'));
    assert.match(p, /İl Belediye Başkanlığı Seçimi/, et('belediye sandığı'));
    assert.match(p, /İstanbul Ticaret Odası Başkanlık Seçimi/, et('oda sandığı'));
    assert.match(p, /2 şirketin oyu bekliyor/, et('oda şirket oyu'));
    assert.equal(await page.$$eval('#snKok .sn-kart.oy', x => x.length), 3, et('üç oy kartı'));
    assert.match(p, /Açık sandıklar/, et('açık sandıklar'));
    assert.match(p, /İstanbul İl Kongresi[\s\S]*✓ Oyunu kullandın/, et('kongrede oy kullanıldı'));
    assert.match(p, /25 Kasım 10:00 itibarıyla üye olmak/, et('kurultay engel gerekçesi'));
    assert.match(p, /Adaylık ve başvurular/, et('başvurular'));
    assert.match(p, /Belediye başkanı aday adayı ol/, et('belediye ön seçim başvuru düğmesi'));
    assert.match(p, /Anadolu Gençlik ve Dayanışma Derneği Genel Kurulu/, et('dernek adaylığı'));
    assert.match(p, /Seçim takvimi/, et('takvim'));
    assert.match(p, /Kurultay oylaması/, et('takvim aşaması'));
    assert.match(p, /Halk Oylaması/, et('yaklaşan halk oylaması'));
    assert.match(p, /Sayım ve sonuçlar[\s\S]*Milletvekili Ön Seçimi[\s\S]*Sonuçlandı/, et('sonuçlar'));
    assert.match(p, /Seçmen kartın hazır/, et('seçmen kartı'));
    assert.match(p, /Sıra hiç değişmez/, et('kurallar'));
    assert.ok(await page.$('#snKok [data-an]'), et('geri sayım'));
    assert.deepEqual(await tasma(), [], et('panel taşma'));
    assert.ok(await page.$$eval('#snKok .sn-btn', bs => bs.every(b => b.getBoundingClientRect().height >= 48)), et('düğme yüksekliği'));
    await cek('panel');

    // 3) Oy pusulası → oy → sıradaki oy
    await page.$eval('#snKok .sn-kart.oy .sn-btn', el => el.click());
    await page.waitForSelector('#pusula .pusula-secenek');
    assert.equal((await page.evaluate(() => calls.filter(c => c.ad === 'secim_detay').pop().a.p_secim)), 7, et('ilk kapanan sandık (CB) açıldı'));
    await page.$eval('#pusula .pusula-secenek', el => el.click());
    await page.$eval('#muhurle', el => el.click());
    await page.waitForSelector('#snSira.sn-sira', { timeout: 6000 });
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'oy_ver').length), 1, et('oy_ver çağrıldı'));
    assert.match(await page.textContent('#snSira'), /Sırada bir oyun daha var: İl Belediye Başkanlığı Seçimi/, et('sıradaki oy'));
    assert.deepEqual(await tasma(), [], et('sıradaki taşma'));
    await cek('siradaki');
    await page.$eval('#snSiraGit', el => el.click());
    await page.waitForFunction(() => (calls.filter(c => c.ad === 'secim_detay').pop() || { a: {} }).a.p_secim === 10 && document.querySelector('#pusula .pusula-secenek'));
    assert.equal(await page.evaluate(() => D.yigin.length), 2, et('yığın: Sandık + oy pusulası'));
    await page.evaluate(() => geriGit());
    await page.waitForSelector('#snKok');
    await page.waitForFunction(() => /2 sandık oyunu bekliyor/.test(document.getElementById('snKok').textContent));
    assert.match(await page.textContent('#snKok'), /Cumhurbaşkanlığı Seçimi[\s\S]*✓ Oyunu kullandın/, et('CB oyu işaretlendi'));

    // 4) Diğer seçimlere yönlendirme
    await page.evaluate(() => { calls.length = 0; sandikGit('oda3'); });
    await page.waitForFunction(() => calls.some(c => c.ad === 'oda_panel'));
    assert.equal(await page.evaluate(() => calls.find(c => c.ad === 'oda_panel').a.p_il), 34, et('oda paneli ile açıldı'));
    await page.evaluate(() => { D.yigin = []; calls.length = 0; sandikAc(); });
    await page.waitForSelector('#snKok');
    await page.evaluate(() => sandikGit('dernek6'));
    await page.waitForFunction(() => calls.some(c => c.ad === 'sos_dernek_durum' && c.a.p_dernek === 9));
    await page.evaluate(() => { D.yigin = []; calls.length = 0; sandikAc(); });
    await page.waitForSelector('#snKok');
    await page.evaluate(() => sandikGit('referandum8'));
    await page.waitForFunction(() => calls.some(c => c.ad === 'referandum_detay' && c.a.p_id === 8));

    // 4b) TBMM Başkanlığı: düğme doğrudan oy pusulasını açar, oydan sonra orada kalır (27.12.2026)
    await page.evaluate(() => {
      const iso = (x) => new Date(Date.now() + x).toISOString(), eski = API.rpc; let oy = false;
      window.ESKI_RPC = eski;
      API.rpc = async (ad, a) => {
        if (ad === 'sandik_ozet') return { simdi: iso(0), vekil: true, liste: [{ kaynak: 'meclis', id: 21, baslik: 'TBMM Başkanlığı Seçimi', kurum: 'Meclis · 3. tur · gizli oylama', asama: 'oy', aday_bit: iso(-9e6), oy_bas: iso(-6e5), oy_bit: iso(18e5), oy_hakki: true, engel: null, oy_verdim: oy, adayim: false, aday_sayisi: 54 }] };
        if (ad === 'meclis_oy') { calls.push({ ad, a }); oy = true; return {}; }
        if (ad === 'meclis_baskanlik') return { baskan: null, baskanvekilleri: [], gruplar: [], yetkim: {}, secimler: [{ id: 21, tur: 'baskan', parti: null, durum: 'oylama', aday_bit: iso(-9e6), oy_bit: iso(18e5), tur_no: 3, tur_bas: iso(-6e5), tur_bit: iso(18e5), turlar: [], gerek: 196, katilabilir: true, oylarim: oy ? ['baskan'] : [],
          adaylar: Array.from({ length: 54 }, (_, i) => ({ kad: 'aday' + i, ad: 'Uzun İsimli Aday Karabekiroğulları ' + i, gorev: 'baskan', elendi: false, parti: { kisa: 'CYP', renk: '#c62828' }, il: 'Kahramanmaraş' })) }] };
        return eski(ad, a);
      };
      SO_SANDIK_TEST_SIFIRLA(); if (window.YUK && YUK.sil) YUK.sil(); D.yigin = []; calls.length = 0; sandikAc();
    });
    await page.waitForFunction(() => /Meclis'te oy kullan/.test((document.getElementById('snKok') || {}).textContent || ''));
    await page.evaluate(() => [...document.querySelectorAll('#snKok .sn-btn')].find(b => /Meclis'te oy kullan/.test(b.textContent)).click());
    await page.waitForSelector('#snMeclis .liste-satir button');
    assert.equal(await page.$$eval('#snMeclis .liste-satir button', x => x.length), 54, et('bütün adaylar pusulada'));
    assert.ok(await page.$eval('#snMeclis .liste-satir button', b => { const r = b.getBoundingClientRect(); return r.height >= 48 && r.bottom < innerHeight; }), et('ilk Oy ver düğmesi kaydırmadan görünür'));
    assert.deepEqual(await tasma(), [], et('Meclis pusulası taşma'));
    await page.waitForTimeout(600); await page.evaluate(() => modalKapat());
    await cek('meclis-pusula');
    await page.fill('#snAdayAra', 'karabekiroğulları 53');
    assert.equal(await page.$$eval('#snMeclis .liste-satir', x => x.filter(e => e.offsetHeight).length), 1, et('aday arama'));
    await page.evaluate(() => { window.onaylaEski = onayla; onayla = async () => true; [...document.querySelectorAll('#snMeclis .liste-satir')].find(e => e.offsetHeight).querySelector('button').click(); });
    await page.waitForFunction(() => /✓ Oyunu kullandın/.test((document.getElementById('snMeclis') || {}).textContent || ''));
    assert.deepEqual(await page.evaluate(() => calls.find(c => c.ad === 'meclis_oy').a), { p_secim: 21, p_gorev: 'baskan', p_aday: 'aday53' }, et('doğru adaya oy'));
    assert.equal(await page.$$eval('#snMeclis .liste-satir button', x => x.length), 0, et('oydan sonra düğme yok'));
    await cek('meclis-oy-sonra');
    await page.evaluate(() => geriGit());
    await page.waitForFunction(() => /oyunu kullandın/i.test((document.getElementById('snKok') || {}).textContent || ''));
    await page.evaluate(() => { API.rpc = ESKI_RPC; onayla = onaylaEski; });

    // 5) Eski sunucu: sandik_ozet yoksa takvim seçimleriyle çalışır
    await page.evaluate(() => { ST.ozetYok = true; SO_SANDIK_TEST_SIFIRLA(); D.yigin = []; sandikAc(); });
    await page.waitForSelector('#snKok .sn-kart.oy');
    const e5 = await page.textContent('#snKok');
    assert.match(e5, /1 sandık oyunu bekliyor/, et('eski sunucu: yalnız takvim'));
    assert.doesNotMatch(e5, /Ticaret Odası/, et('eski sunucu: oda yok'));

    // 6) Açık sandık yokken: sıradaki sandık ve geri sayım
    await page.evaluate(() => { ST.ozetYok = false; ST.bos = true; SO_SANDIK_TEST_SIFIRLA(); D.yigin = []; D.sekme = 'gundem'; return gundemEkrani(); });
    await page.waitForFunction(() => { const s = document.querySelector('#icerik > .so-sandik-giris'); return s && /Sıradaki: Genel seçim/.test(s.textContent); });
    assert.equal(await page.$('.so-sandik-giris .sn-giris.acik'), null, et('sakin düğme'));
    assert.ok(await page.$('.so-sandik-giris [data-an]'), et('sandığa geri sayım'));
    assert.deepEqual(await tasma(), [], et('sakin düğme taşma'));
    await page.$eval('.so-sandik-giris .sn-giris', el => el.click());
    await page.waitForSelector('#snKok');
    const b = await page.textContent('#snKok');
    assert.match(b, /Şu an oyunu bekleyen sandık yok/, et('boş durum yazısı'));
    assert.match(b, /Sıradaki sandık: Genel Seçim/, et('sıradaki sandık kartı'));
    assert.deepEqual(await tasma(), [], et('boş panel taşma'));
    await cek('bos');
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası yok');
  console.log('sandik_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
