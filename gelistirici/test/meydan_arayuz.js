// Meydan (yeni ana ekran) arayüz testi — derlenmiş oyunla, sahte RPC; canlıya bağlanmaz.
// Çalıştır: HTML_PATH=gelistirici/dist/index.html NODE_PATH=… node gelistirici/test/meydan_arayuz.js [ekran_klasörü]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '');
const GORSEL = path.join(__dirname, '../../docs/meydan'), klasor = process.argv[2] || null; if (klasor) fs.mkdirSync(klasor, { recursive: true });
const veri = require('./veri/gorunum_ornek.js');
const ADIM = [['maas', 'Maaşını topla'], ['kimlik', 'Portreni seç'], ['sohbet', 'Sohbette selam ver'], ['parti', 'Partileri incele'], ['ek_is', 'Bir ek iş yap']];
(async () => {
  const browser = await chromium.launch(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}); const hata = [];
  for (const [W, H] of [[390, 844], [320, 600], [430, 932], [820, 1180]]) {
    const page = await browser.newPage({ viewport: { width: W, height: H }, isMobile: W < 700, hasTouch: true, deviceScaleFactor: W === 390 ? 2 : 1, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hata.push(W + ': ' + e.message + (process.env.YIGIN ? e.stack : '')));
    const eksik = [];
    await page.route('**/*', r => {
      const u = r.request().url(); if (u.split('?')[0] === 'http://oyun.test/') return r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html });
      const m = u.match(/\/meydan\/([\w]+\.webp)/); if (m) { const f = path.join(GORSEL, m[1]); if (!fs.existsSync(f)) { eksik.push(m[1]); return r.abort(); } return r.fulfill({ contentType: 'image/webp', body: fs.readFileSync(f) }); }
      return r.abort();
    });
    const kur = async (o) => {
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250);
      if (o.temiz !== false) await page.evaluate(() => { localStorage.clear(); });
      if (o.ls) await page.evaluate(l => localStorage.setItem('so_meydan', JSON.stringify(l)), o.ls);
      await page.goto('http://oyun.test/'); await page.waitForTimeout(250);
      await page.evaluate(async ({ v, o, ADIM }) => {
        window.PROFIL = Object.assign({}, v.profil, o.profil || {}); window.__cagri = {};
        const simdi = Date.now(), iso = ms => new Date(simdi + ms).toISOString();
        const ozel = { durum: () => ({ simdi: iso(0), profil: PROFIL, takvim: o.takvim ? [{ id: 9, tur: 'mv', asama: 'oy', oy_verdim: false, oy_bit: iso(2 * 36e5), basvuru_bas: iso(-9e8), basvuru_bit: iso(-8e8), oy_bas: iso(-36e5), sonuc_at: iso(3 * 36e5) }] : [], okunmamis: { bildirim: 6, ozel: 0, sohbet: 4 } }),
          rozetler: () => ({ bildirim: 6, ozel: 0, sohbet: 4 }), kimlikler: () => ({}), partiler: () => [], kanunlar: () => [], dernekler: () => [], sohbet_ozet: () => [], bildirim_kutusu: () => [], haberler: () => [], sinema_durum: () => ({ aktif: true }), muzik_durum: () => ({ aktif: true }), medya_vitrin: () => ({ kursu_24s: 120, tv_canli: 2, gazete: 14, kitap: 90, sn_vizyon: 3, mz_eser: 40 }),
          bekleyen_islerim: () => o.isler ? [{ tur: 'oylama', oncelik: 1, baslik: 'Kanun oylaması: Bütçe teklifi', alt: 'Oyunu henüz kullanmadın', bit: iso(130 * 6e4), id: 5, git: 'meclis' }, { tur: 'kurucu', oncelik: 2, baslik: 'Kurucu daveti: Yeni Yol', alt: 'x', bit: iso(5e7), id: 3, git: 'kurucu' }] : [],
          ilk_adimlar: () => o.yeni ? { yeni: true, bitti: false, odul: 5000, rehber: { karsilama: true }, adimlar: ADIM.map((a, i) => ({ kod: a[0], ad: a[1], neden: 'Her gün birikir, ilk paran hazır.', tamam: i < (window.__adim || 0) })) } : { yeni: false, adimlar: [], rehber: { karsilama: true } } };
        API = { rpc: async (ad, arg) => { __cagri[ad] = (__cagri[ad] || 0) + 1; if (ozel[ad]) return JSON.parse(JSON.stringify(ozel[ad]())); return v.rpc[ad] ? JSON.parse(JSON.stringify(v.rpc[ad])) : null; }, oturum: async () => ({ user: { id: 'x' } }) };
        window.oturumKaydet = async () => {}; try { oturumKaydet = window.oturumKaydet; } catch (_) {}
        if (window.SO_ACILIS) SO_ACILIS.kapat(); await basla();
      }, { v: veri, o, ADIM });
      await page.waitForTimeout(900);
    };
    const foto = async n => { if (klasor) { await page.waitForTimeout(350); await page.screenshot({ path: path.join(klasor, `${n}_${W}.png`) }); } };
    const tas = async n => { const t = await page.evaluate(() => [...document.querySelectorAll('.md *,.md-ust *,.md-durum *,.md-ek *,nav.md-nav *')].filter(e => { const r = e.getBoundingClientRect(); return r.width && !e.closest('.gir') && (r.right > innerWidth + 1 || r.left < -1); }).map(e => e.className + ':' + e.textContent.slice(0, 20)).slice(0, 3)); assert.deepStrictEqual(t, [], W + ' taşma ' + n); };
    const evde = () => page.evaluate(() => D.sekme === 'meydan' && !!document.querySelector('#icerik .md') && document.getElementById('app').classList.contains('md-acik'));
    const durum = () => page.evaluate(() => document.getElementById('mdDurum').innerText.replace(/\s+/g, ' '));

    // 1) Eski oyuncu: ilk açılışta tanıtım, "Tamam"dan sonra bekleyen iş
    await kur({ isler: true, profil: { makamlar: [{ tur: 'mv', il_id: 35 }] } });
    assert(await evde(), W + ' oyun Meydan ile açılmadı'); await foto('1_tanitim'); await tas('ana');
    assert(/Yeni ana ekranın/.test(await durum()));
    assert.strictEqual(await page.evaluate(() => (__cagri.haberler || 0) + (__cagri.mitingler || 0)), 0, 'açılışta Gündem istekleri gidiyor');
    await page.click('[data-md-e=tamam]'); await page.waitForTimeout(150); assert(/Kanun oylaması: Bütçe teklifi.*iş bekliyor.*Oy ver/.test(await durum()), await durum()); await foto('2_eski');
    assert.deepStrictEqual(await page.evaluate(() => [...document.querySelectorAll('nav.md-nav button')].map(b => b.querySelector('.md-a').textContent)), ['Gündem', 'Sohbet', 'Meydan', 'Ekonomi', 'Hesabım']);
    assert.strictEqual(await page.evaluate(() => document.querySelectorAll('#zilSayi').length), 1);
    await page.evaluate(() => rozetGuncelle({ bildirim: 9, sohbet: 2, ozel: 0 })); assert.deepStrictEqual(await page.evaluate(() => [document.querySelector('#mdUst #zilSayi').innerText, document.getElementById('dmSayi').innerText]), ['9', '2']);
    await page.click('[data-md-e=hepsi]'); await page.waitForTimeout(200); assert.strictEqual(await page.locator('.md-sat').count() >= 2, true); await foto('3_isler'); assert(!(await page.evaluate(() => document.getElementById('app').classList.contains('md-acik'))), 'üst çubuk alt ekranda gizli kaldı');
    await page.evaluate(() => geriGit()); await page.waitForTimeout(200); assert(await evde());
    // levhalar üst üste binmesin
    const bin = await page.evaluate(() => { const a = [...document.querySelectorAll('.md-ad')].map(e => [e.textContent, e.getBoundingClientRect()]), o = []; for (let i = 0; i < a.length; i++) for (let j = i + 1; j < a.length; j++) { const x = a[i][1], y = a[j][1]; if (x.left < y.right && y.left < x.right && x.top < y.bottom && y.top < x.bottom) o.push(a[i][0] + ' × ' + a[j][0]); } return o; }); assert.deepStrictEqual(bin, [], W + ' levha');
    // 2) Her bina doğru bölümü açar
    for (const [k, sek] of [['gundem', 'gundem'], ['sohbet', 'sohbet'], ['ekonomi', 'ekonomi'], ['devlet', 'k_devlet'], ['meclis', 'k_meclis'], ['parti', 'k_parti'], ['secim', 'k_secim'], ['medya', 'k_medya'], ['toplum', 'k_toplum'], ['ben', 'k_ben']]) {
      await page.evaluate(k => document.querySelector('.md-b[data-md-b=' + k + ']').click(), k); await page.waitForTimeout(650);
      assert.strictEqual(await page.evaluate(() => D.sekme), sek); assert(!(await page.evaluate(() => document.getElementById('app').classList.contains('md-acik') || getComputedStyle(document.querySelector('header.ust')).display === 'none')), k + ' üst çubuk');
      if (['devlet', 'parti', 'medya', 'ben', 'gundem', 'ekonomi', 'secim'].includes(k)) await foto('4_' + k);
      await page.click('nav.md-nav [data-md-ev]'); await page.waitForTimeout(250); assert(await evde(), k + ' dönüş');
    }
    // 3) Anıtkabir
    await page.evaluate(() => document.querySelector('.md-b[data-md-anit]').click()); await page.waitForTimeout(500); await tas('anıt'); await foto('5_anitkabir'); assert(/Yurtta sulh/.test(await page.innerText('#icerik'))); await page.evaluate(() => geriGit()); await page.waitForTimeout(250); assert(await evde());
    // 4) Arama
    await page.click('.md-araB'); await page.waitForTimeout(250); await foto('6_ara'); const ara = async q => { await page.fill('#mdAra', q); await page.waitForTimeout(60); return page.evaluate(() => [...document.querySelectorAll('#mdSon .md-sat b')].map(b => b.textContent)); };
    const S = {}; for (const [q, b] of [['teklifi nereden kabul edicem', 'Bildirimler'], ['avukat olmak istiyorum', 'Adliye ve Yargı'], ['vali olmak', 'Valilik'], ['maaşımı alamadım', 'Hayat'], ['kitap yazmak', 'Kitaplar ve Yayınevleri'], ['partiye katıl', 'Partiler'], ['atatürk', 'Anıtkabir'], ['kürsü', 'Kürsü'], ['derneğe üye ol', 'Dernekler'], ['kredi', 'Ekonomi']]) { const r = await ara(q); S[q] = r.slice(0, 3); assert(r.slice(0, 5).includes(b), q + ' → ' + r.slice(0, 6)); }
    assert((await ara('zzzqx')).includes('Yönetime sor')); await ara('avukat'); await foto('7_ara_sonuc'); await tas('ara'); if (W === 390) console.log(S);
    await page.evaluate(() => geriGit()); await page.waitForTimeout(250);
    // 5) Alt menüdeki yer
    await page.evaluate(() => document.querySelector('.md-b[data-md-b=meclis]').click()); await page.waitForTimeout(600); await foto('8_meclis'); await page.click('.md-koy'); await page.waitForTimeout(150); assert.strictEqual(await page.innerText('nav.md-nav button:nth-child(4) .md-a'), 'Meclis');
    await page.click('nav.md-nav [data-md-ev]'); await page.waitForTimeout(250); await page.evaluate(() => { document.getElementById('icerik').scrollTop = 99999; }); await page.waitForTimeout(400); await foto('9_alt'); await tas('alt'); await page.click('[data-md-yer=ekonomi]'); assert.strictEqual(await page.innerText('nav.md-nav button:nth-child(4) .md-a'), 'Ekonomi');
    // 6) Seçim gecesi: dördüncü yer Seçim olur, satır canlı sayımı gösterir
    await page.evaluate(() => { document.getElementById('icerik').scrollTop = 0; amSecimRozet('canli', true); }); await page.waitForTimeout(400); assert(/Seçim sonuçları açıklanıyor.*Canlı izle/.test(await durum())); assert.strictEqual(await page.innerText('nav.md-nav button:nth-child(4) .md-a'), 'Seçim'); await foto('10_secim'); await page.click('[data-md-e=git]'); await page.waitForTimeout(400); assert.strictEqual(await page.evaluate(() => D.sekme), 'k_secim');
    // 7) Açık sandık
    await kur({ takvim: true, ls: { tanitim: 1 } }); assert(/Sandık açık.*kaldı.*Oy ver/.test(await durum()), await durum());
    // 8) Yeni oyuncu: ilk adımlar, hedef bina ve alt çubukta işaret
    await kur({ yeni: true }); assert(/Maaşını topla.*Git/.test(await durum()), await durum()); assert.strictEqual(await page.locator('.md-ad.hedef').count(), 1); assert.strictEqual(await page.locator('nav.md-nav .hedef').count(), 1); await foto('11_yeni'); await tas('yeni'); await page.click('[data-md-e=git]'); await page.waitForTimeout(400); assert.strictEqual(await page.evaluate(() => D.sekme), 'hayat');
    // öğretici: Devlet görevi binayı gösterir
    await page.evaluate(() => { SO_OGRETICI.goster('devlet'); }); await page.waitForTimeout(1900); assert(await evde(), 'öğretici Meydan'); await foto('12_isik'); assert(await page.evaluate(() => /Devlet/.test((document.querySelector('.og-balon') || {}).innerText || ''))); await page.click('.og-balon [data-og=ileri]'); await page.waitForTimeout(600); assert.strictEqual(await page.evaluate(() => D.sekme), 'k_devlet');
    assert.strictEqual(await page.evaluate(() => SO_MEYDAN.yol('Alt menü › Devlet › Yönetim')), 'Meydan › Devlet › Yönetim');
    // 9) Eski menü: kaydırmalı çubuk aynen; Hesabım'dan geri dönüş
    await kur({ ls: { mod: 'eski', tanitim: 1 } }); assert.strictEqual(await page.evaluate(() => D.sekme), 'gundem'); assert.strictEqual(await page.locator('nav.am-nav .am-kay .am-t').count(), 10); assert.strictEqual(await page.locator('nav.md-nav').count(), 0); await foto('13_eski_menu');
    // dönüş satırı Gündem'in üstünde: bir kez, yeniden çizimde çoğalmaz, başka ekranda yok, taşmaz
    const tasma = () => page.evaluate(() => [...document.querySelectorAll('#mdDonus *, .md-hsp *')].filter(e => e.offsetParent && (e.scrollWidth > e.clientWidth + 1 && e.clientWidth || e.getBoundingClientRect().right > innerWidth)).map(e => e.outerHTML.slice(0, 90)));
    await page.evaluate(() => { yenidenCiz(); yenidenCiz(); }); await page.waitForTimeout(200); assert.strictEqual(await page.locator('#mdDonus').count(), 1); assert(await page.evaluate(() => { const b = document.querySelector('#mdDonus .md-git'), r = document.createRange(); r.selectNodeContents(b); return r.getBoundingClientRect().right <= b.getBoundingClientRect().right - 8; }), 'düğme yazısı sığmalı'); assert.deepStrictEqual(await tasma(), []);
    await page.evaluate(() => sekmeAc('k_ben')); await page.waitForTimeout(500); assert.strictEqual(await page.locator('#mdDonus').count(), 0); assert.strictEqual(await page.evaluate(() => document.querySelectorAll('.md-foto').length), 0);
    const secili = () => page.evaluate(() => { const e = document.querySelector('.md-hsp [aria-checked=true]'); return e && e.textContent; });
    assert.strictEqual(await secili(), 'Eski menü'); assert.deepStrictEqual(await tasma(), []); assert(await page.evaluate(() => document.querySelector('#icerik .md-hsp').getBoundingClientRect().bottom < innerHeight), 'seçim ilk ekranda görünmeli'); await foto('14_hesabim_eski');
    const mod = () => page.evaluate(() => JSON.parse(localStorage.so_meydan).mod);
    // Menü çekmecesinde de aynı seçim
    await page.evaluate(() => soPaMenu()); await page.waitForTimeout(500); assert.strictEqual(await page.locator('.pa-cekmece .md-hsp').count(), 1); assert.deepStrictEqual(await tasma(), []); await foto('15_cekmece'); await page.evaluate(() => soPaMenuKapat()); await page.waitForTimeout(400);
    // eski → yeni (Hesabım), yeni → eski (Hesabım), eski → yeni (dönüş satırı)
    await page.click('#icerik .md-hsp button:has-text("Yeni")'); await page.waitForTimeout(600); assert.strictEqual(await mod(), 'yeni'); assert.strictEqual(await page.evaluate(() => SO_MEYDAN.acik()), true);
    await kur({ temiz: false }); assert(await evde()); assert.strictEqual(await page.locator('#mdDonus').count(), 0); await page.evaluate(() => sekmeAc('k_ben')); await page.waitForTimeout(500); assert.strictEqual(await secili(), 'Yeni (Meydan)'); await foto('16_hesabim_yeni');
    await page.click('#icerik .md-hsp button:has-text("Eski")'); await page.waitForTimeout(600); assert.strictEqual(await mod(), 'eski');
    await kur({ temiz: false }); await page.click('#mdDonus .md-git'); await page.waitForTimeout(600); assert.strictEqual(await mod(), 'yeni');
    // çarpı: bir daha çıkmaz, seçim yerinde durur
    await kur({ ls: { mod: 'eski', tanitim: 1 } }); await page.click('#mdDonus .md-kpt'); await kur({ temiz: false }); assert.strictEqual(await page.locator('#mdDonus').count(), 0); assert.strictEqual(await page.evaluate(() => D.sekme), 'gundem');
    // rehberde bulunur
    assert(await page.evaluate(() => SO_YARDIM.ara('eski menü', 4).some(x => /Eski menü ile yeni/.test(x.s)) && SO_YARDIM.ara('yeni sürüme dön', 4).some(x => /Eski menü ile yeni/.test(x.s))), 'rehber');
    // 10) Sunucudan kapatma
    await kur({ ls: { tanitim: 1 } }); assert(await evde()); await page.evaluate(() => { UZAKTAN.durum.rev = 5; UZAKTAN.durum.moduller = { meydan: false }; }); await page.waitForTimeout(6600); assert.strictEqual(await page.evaluate(() => D.sekme), 'gundem'); assert.strictEqual(await page.locator('nav.am-nav .am-kay .am-t').count(), 10); assert.strictEqual(await page.locator('#mdDonus').count(), 0); await page.evaluate(() => sekmeAc('k_ben')); await page.waitForTimeout(400); assert.strictEqual(await page.locator('.md-hsp').count(), 0);
    assert.deepStrictEqual(eksik, []); await page.close(); console.log(W, 'tamam');
  }
  await browser.close(); assert.deepStrictEqual(hata, []); console.log('Meydan testi geçti');
})().catch(e => { console.error(e); process.exit(1); });
