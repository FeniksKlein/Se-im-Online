// Gündem'de ajans "Sponsorlu" kartının yeri (sahte RPC; 390 ve 320 px) — 06.12.2026
// Gerçek parayla alınan Gündem Manşeti (#m2Manset) Sandık'ın hemen altında.
// Kural (Ercan): oyun parasıyla verilen Sponsorlu kart en üstte durmaz. Kişisel bölümün altında,
// pano reklamının yanında, "Basın, yayın ve topluluk" başlığının hemen üstündedir.
// Cevap bekleyen kamuoyu anketi üstte kalır. Kısayol bölümü çizilmemişse kart Akış'ın hemen önüne iner.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/sponsor_yeri_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || (fs.existsSync('/usr/bin/google-chrome') ? '/usr/bin/google-chrome' : undefined) });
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
    await page.waitForFunction(() => typeof iskelet === 'function' && typeof gundemEkrani === 'function' && typeof ajansGundemHtml === 'function' && typeof window.sandikGundemHtml === 'function');
    await page.evaluate(() => {
      window.calls = []; window.ST = { reklam: true, anket: false };
      const now = Date.now(), iso = (ms) => new Date(now + ms).toISOString(), SA = 3600e3, GUN = 86400e3;
      const sec = (id, tur, asama, x) => Object.assign({ id, tur, donem: '2026-12', asama, ara: false, hedef_il_id: null, hedef_il_ad: null, hedef_parti_id: null, hedef_parti: null,
        adayim: false, bagimsiz_adayim: false, oy_verdim: false, oy_engeli: null, katilim: null, basvuru_bas: null, basvuru_bit: null, goreve_bas: null }, x);
      const takvim = () => [
        sec(9, 'bel_on', 'basvuru', { basvuru_bas: iso(-SA), basvuru_bit: iso(2 * GUN), oy_bas: iso(2 * GUN), oy_bit: iso(2 * GUN + 14 * SA), sonuc_at: iso(2 * GUN + 14.5 * SA) }),
        sec(10, 'bel', 'yakinda', { oy_bas: iso(3.4 * GUN), oy_bit: iso(3.4 * GUN + 9 * SA), sonuc_at: iso(3.4 * GUN + 10 * SA) })
      ];
      const reklam = { id: 4, kim: 'Demokratik Türkiye Partisi', renk: '#2aa198', ajans: 'Vizyon Reklam ve Anket Ajansı',
        metin: 'Değişim ve güçlü bir gelecek için aramıza katıl! Siyasette söz sahibi olmak, fikirlerini hayata geçirmek ve birlikte daha güçlü bir Türkiye inşa etmek için sen de gel. Birlikte başaracağız.' };
      const anket = { id: 5, bit: iso(GUN), odul: 800, ajans: 'Ege Medya Ajans', hedef: 'Muğla', partiler: [{ ad: 'Anadolu Birlik Partisi', id: 2, kisa: 'ABP', renk: '#ef8f00' }, { ad: 'Cumhuriyet Yolu Partisi', id: 1, kisa: 'CYP', renk: '#c62828' }] };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'durum') return { profil: D.durum.profil, takvim: takvim(), simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
        if (ad === 'ajans_gundem') return Object.assign({}, ST.reklam ? { reklam } : {}, ST.anket ? { anket } : {});
        if (ad === 'ajans_anket_cevap') return { tamam: true, odul: 800 };
        if (ad === 'm2_genel') return { manset: [{ baslik: 'Muğla’ya üçüncü köprü sözü: adayımız yarın meydanda', ad: 'Ayşe Yılmaz', parti: null, bit: iso(20 * SA) }], duvar: [], ay_ad: 'Aralık 2026' };
        if (ad === 'sandik_ozet') return { simdi: iso(0), liste: [] };
        if (ad === 'vergi_rehberi') return { tanitim: true };
        if (ad === 'ihaleler') return { acik: [] };
        if (['haberler', 'referandumlar', 'kanunlar', 'mitingler', 'miting_haklarim'].includes(ad)) return [];
        if (['ilk_adimlar', 'meclis', 'dernek_akis', 'meclis_baskanlik', 'ittifak_bilgi', 'kriz_merkezi'].includes(ad)) return null;
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 48, il_ad: 'Muğla', kad: 'Ben', parti: null, makamlar: [{ tur: 'mv', ad: 'Milletvekili', il_id: 48 }], cuzdan: { para: 178000, dolu: false }, yetkiler: { liste: [] }, hesap_engeli: null },
        takvim: takvim(), simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
      D.yigin = []; D.sekme = 'gundem';
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const et = (m) => gen + 'px · ' + m;
    const cek = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(300); const h = await page.evaluate(() => { const i = document.getElementById('icerik'); return i ? i.scrollHeight : 0; }); await page.setViewportSize({ width: gen, height: Math.min(6000, Math.max(640, h + 160)) }); await page.screenshot({ path: path.join(shot, `${String(++no).padStart(2, '0')}_${gen}_${ad}.png`) }); await page.setViewportSize({ width: gen, height: gen === 320 ? 640 : 844 }); } };
    // Kartın yeri: üst düzeydeki sıra, bir önceki/sonraki kardeş ve ekrandaki yüksekliği
    const yer = () => page.evaluate(() => {
      const ic = document.getElementById('icerik'), s = ic.querySelector('.aj-sponsor');
      const ad = (el) => !el ? null : (el.id ? '#' + el.id : '') + (typeof el.className === 'string' && el.className ? '.' + el.className.trim().split(/\s+/).join('.') : '');
      const gorunen = [...ic.children].filter(x => x.getBoundingClientRect().height > 0);
      return { say: ic.querySelectorAll('.aj-sponsor').length, ilk: ad(gorunen[0]), ust: s ? ad(s.parentNode) : null, once: s ? ad(s.previousElementSibling) : null, sonra: s ? ad(s.nextElementSibling) : null,
        tepe: s ? Math.round(s.getBoundingClientRect().top + scrollY) : null, sandikTepe: (() => { const k = ic.querySelector(':scope>.so-sandik-giris'); return k ? Math.round(k.getBoundingClientRect().top + scrollY) : null; })(),
        basinTepe: (() => { const k = ic.querySelector('.so-kisa-bas'); return k ? Math.round(k.getBoundingClientRect().top + scrollY) : null; })(),
        basinOnce: (() => { const k = ic.querySelector('.so-kisa-bas'); return !!(s && k && (s.compareDocumentPosition(k) & Node.DOCUMENT_POSITION_FOLLOWING)); })(),   // 09.12.2026: basın kısayolları Keşfet sekmesinde; sıra belge sırasıyla ölçülür
        tasma: document.documentElement.scrollWidth - innerWidth };
    });
    const bekle = () => page.waitForFunction(() => { const s = document.querySelector('#icerik .aj-sponsor'), p = document.querySelector('#icerik .pa-hero'); return s && p && s.nextElementSibling && s.nextElementSibling.classList.contains('so-kisa-bas'); });

    // 1) Yalnız reklam: kart en üstte değil, kişisel bölümün içinde ve "Basın, yayın" başlığının hemen üstünde
    await page.evaluate(() => gundemEkrani());
    await bekle(); await page.waitForTimeout(900);            // pano ve TV kartı gibi geç gelen bloklar da yerleşsin
    let y = await yer();
    assert.equal(y.say, 1, et('tek sponsor kartı'));
    assert.match(y.ust, /so-gundem-kisa/, et('kart kişisel/kısayol bölümünün içinde'));
    assert.match(y.sonra, /so-kisa-bas/, et('kartın hemen altı Basın, yayın başlığı'));
    assert.doesNotMatch(y.ilk || '', /aj-sponsor/, et('Gündemin ilk kartı sponsor değil'));
    assert.match(y.ilk, /so-sandik-giris/, et('Gündemin ilk kartı Sandık'));
    // Gerçek parayla alınan Gündem Manşeti Sandık'ın hemen altında
    await page.waitForSelector('#icerik > #m2Manset .m2-manset');
    assert.equal(await page.evaluate(() => { const m = document.querySelector('#icerik > #m2Manset'); return m && m.previousElementSibling && m.previousElementSibling.classList.contains('so-sandik-giris'); }), true, et('Manşet Sandıkın hemen altında'));
    assert.match(await page.textContent('#m2Manset'), /Manşet · Sponsorlu[\s\S]*üçüncü köprü/, et('manşet metni'));
    assert.equal(await page.$('#m2Gundem .m2-manset'), null, et('manşet aşağıda tekrar yok'));
    assert.ok(y.tepe > y.sandikTepe + 400, et('kart Sandık ve karşılama kartının altında (' + y.tepe + ')'));
    assert.ok(y.basinOnce, et('kart Basın, yayın başlığının üstünde'));
    assert.ok(y.tasma <= 1, et('yatay taşma ' + y.tasma));
    assert.equal(await page.evaluate(() => calls.filter(c => c.ad === 'ajans_gundem').length), 1, et('gösterim tek kez sayılır'));
    assert.match(await page.textContent('#icerik .aj-sponsor'), /Sponsorlu · Demokratik Türkiye Partisi[\s\S]*Vizyon Reklam ve Anket Ajansı aracılığıyla/, et('kart metni'));
    await cek('sponsor');

    // 2) Sıra kalıcı: Gündem'e sonradan blok eklense de kart yerinde kalır, en üste geri çıkmaz
    await page.evaluate(() => document.getElementById('icerik').insertAdjacentHTML('afterbegin', '<div class="kart" id="deneme">Sonradan gelen kart</div>'));
    await page.waitForTimeout(300);
    y = await yer();
    assert.match(y.sonra, /so-kisa-bas/, et('sonradan eklemede kart yerinde'));
    assert.equal(y.say, 1, et('sonradan eklemede tek kart'));

    // 3) Reklam + anket: anket üstte kalır, sponsor yine aşağıda
    await page.evaluate(() => { ST.anket = true; return gundemEkrani(); });
    await bekle(); await page.waitForTimeout(600);
    y = await yer();
    assert.match(y.ilk, /aj-anket/, et('anket kartı üstte'));
    assert.match(y.sonra, /so-kisa-bas/, et('anketliyken sponsor aşağıda'));
    assert.equal(await page.evaluate(() => { const ic = document.getElementById('icerik'), a = ic.querySelector(':scope>.aj-anket'), s = ic.querySelector(':scope>.so-sandik-giris'); return !!(a && s && (a.compareDocumentPosition(s) & Node.DOCUMENT_POSITION_FOLLOWING)); }), true, et('anket Sandıktan önce'));
    await cek('sponsor_anket');
    await page.$eval('#ajAnket .secenek button', el => el.click()); await page.waitForTimeout(200);
    assert.equal(await page.$('#ajAnket'), null, et('anket cevaplanınca kalkar'));
    assert.equal((await yer()).say, 1, et('anket kalkınca sponsor duruyor'));

    // 4) Reklam yok: kart yok, sıra bozulmaz
    await page.evaluate(() => { ST.reklam = false; ST.anket = false; return gundemEkrani(); });
    await page.waitForSelector('#icerik .pa-hero'); await page.waitForTimeout(500);
    y = await yer();
    assert.equal(y.say, 0, et('reklam yokken kart yok'));
    assert.match(y.ilk, /so-sandik-giris/, et('reklam yokken ilk kart Sandık'));

    // 5) Kısayol bölümü olmayan yalın çizim: kart yine en üste çıkmaz, Akış'ın hemen önüne iner
    await page.evaluate(() => {
      const ic = document.getElementById('icerik');
      ic.innerHTML = '<div class="serit"><span class="etiket">Gündem</span></div><section class="so-sandik-giris">Sandık</section><div class="kart">Kart</div><section class="so-canli-akis">Akış</section>';
      ic.insertAdjacentHTML('afterbegin', ajansGundemHtml({ reklam: { metin: 'Deneme reklamı', kim: 'Aday', ajans: 'Ajans' } }));
    });
    await page.waitForTimeout(300);
    const yalin = await page.evaluate(() => [...document.getElementById('icerik').children].filter(x => !/^m2/.test(x.id)).map(x => x.className.split(' ').filter(c => /serit|sandik|aj-sponsor|akis/.test(c))[0] || 'diger'));
    assert.deepEqual(yalin.slice(0, 4), ['serit', 'so-sandik-giris', 'aj-sponsor', 'so-canli-akis'], et('yalın çizimde sıra: şerit, Sandık, sponsor, Akış'));

    await page.close();
    console.log('  ✓ ' + gen + 'px: Sponsorlu kart en üstte değil, pano/kişisel bölümün altında ve Basın-Yayın başlığının üstünde; sıra kalıcı; anket üstte; reklamsız ve yalın çizim');
  }
  assert.deepEqual(hatalar, [], 'sayfa hataları');
  console.log('sponsor_yeri_arayuz: tamam');
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
