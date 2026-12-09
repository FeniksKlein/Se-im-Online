// Yardım Merkezi ("Nasıl yapılır?") + Sade Gündem arayüz testi (sahte RPC; 390 ve 320 px) — 02.12.2026
// Sade Gündem (yeni hesap): İlk adımlar en üstte, niyet kutuları, vitrin kartları katlı, "tamamını göster" aç/kapa;
// eski hesapta kendiliğinden açılmaz; ? düğmesi (ana sekme + alt ekran), soru arama, konu seçimi, cevap + "Beni götür",
// Menü çekmecesi girişi ve menü aramasında rehber sonuçları, cevap panosu, Sade Gündem anahtarı, taşma ve sayfa hatası.
// 2026.12.02-5: oyun tarzı (Siyaset · İş dünyası · Hepsi), "Türkiye'de şu an" kartı (Meclis, seçim, oy hakkı, parti),
// parti seçici (Gündem'den iki dokunuşla katılma) ve Partiler ekranında partisi olmayana en üstte seçici.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/yardim_merkezi_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || (fs.existsSync('/usr/bin/google-chrome') ? '/usr/bin/google-chrome' : undefined) });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300) + ' @ ' + String(e.stack || '').split('\n').slice(1, 4).join(' < ').slice(0, 400)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.SO_YARDIM && window.REHBER && typeof iskelet === 'function' && typeof sekmeAc === 'function' && typeof window.soPaMenu === 'function');
    await page.evaluate(() => {
      try { localStorage.clear(); } catch (_) {}
      // 04.12.2026: ışıklı karşılamalar (ogretici.js) bu testin konusu değil; görülmüş say
      try { localStorage.setItem('ogYerel', JSON.stringify({ tur_ana: 1, tur_menu: 1, tur_devlet: 1, tur_ekonomi: 1, tur_sohbet: 1 })); } catch (_) {}
      window.calls = [];
      const now = Date.now(), iso = (ms) => new Date(now + ms).toISOString();
      window.ST = { yeniHesap: true, bitti: false };
      const P = (id, ad, kisa, renk, amblem, uye, vekil, gb, itt) => ({ id, ad, kisa, renk, amblem, uye, vekil, gb, belediye: 0, sistem: true, kurulus_bit: null, ittifak: itt ? { id: 4, ad: itt, uyeler: [] } : null });
      const PARTILER = [P(1, 'Cumhuriyet Yolu Partisi', 'CYP', '#c62828', 'a_basak', 467, 228, 'AbdullahGencer', 'Millet İttifakı'), P(2, 'Milliyetçi Birlik Partisi', 'MBP', '#ef8f00', 'a_hilal', 281, 120, 'KAMARBEY_52', 'Millet İttifakı'),
        P(4, 'Millî Kalkınma Partisi', 'MKP', '#2e7d32', 'a_cinar', 184, 67, 'AdilKarahanlı', 'ADALET İTTİFAKI'), P(3, 'Yeni Demokrasi Partisi', 'YDP', '#1565c0', 'a_basak', 150, 55, 'Cemdogan', 'ADALET İTTİFAKI'),
        P(5, 'Toplumsal Eşitlik Partisi', 'TEP', '#6a1b9a', 'a_basak', 120, 49, 'UzunBirGenelBaskanAdiDenemesi', null), P(6, 'Demokratik Türkiye Partisi', 'DTP', '#00838f', 'a_basak', 40, 0, null, null)];
      const KIMLIK = [{ parti: { id: 1 }, slogan: 'Cumhuriyetin Yolunda, Halkın İktidarına!', ideolojiler: ['sosyal_demokrat', 'kemalist'] }, { parti: { id: 2 }, slogan: 'SEN BEN İÇİN DEĞİL HERKES İÇİN MİLLİYETÇİ BİRLİK PARTİSİ VE UZUN BİR SLOGAN DENEMESİ', ideolojiler: ['milliyetci', 'turk_milliyetcisi'] },
        { parti: { id: 4 }, slogan: null, ideolojiler: ['muhafazakar'] }];
      const profil = { id: 'x', il_id: 35, il_ad: 'İzmir', kad: 'YeniOyuncu', ad_soyad: 'Deniz Yeni', parti: null, makamlar: [], cuzdan: { para: 20000, dolu: true, kidem: 1 }, yetkiler: { liste: [] },
        olusturma: iso(-3600e3), hesap_engeli: 'Hesabın en az 3 günlük olmalı.' };
      const TAKVIM = [{ id: 7, tur: 'cb', asama: 'bitti', oy_bas: iso(-60 * 3600e3), oy_bit: iso(-50 * 3600e3), sonuc_at: iso(-49 * 3600e3) },
        { id: 83441, tur: 'cb2', asama: 'oy', oy_bas: iso(-3 * 3600e3), oy_bit: iso(5 * 3600e3), sonuc_at: iso(5.5 * 3600e3), oy_verdim: false, oy_engeli: 'Hesabın en az 3 günlük olmalı.' }];
      const adim = (kod, ad, neden, x) => Object.assign({ kod, ad, neden, tamam: false, cekirdek: true }, x || {});
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'durum') return { profil, takvim: TAKVIM, simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
        if (ad === 'partiler') return PARTILER;
        if (ad === 'parti_kimlikleri') return KIMLIK;
        if (ad === 'meclis') return { dolu: 549, toplam: 600, bagimsiz: 30, partiler: PARTILER.filter(x => x.vekil).map(x => ({ id: x.id, ad: x.ad, kisa: x.kisa, renk: x.renk, n: x.vekil })), vekiller: [] };
        if (ad === 'partiye_katil') { const pp = PARTILER.find(x => x.id === a.p_parti); profil.parti = { id: pp.id, ad: pp.ad, kisa: pp.kisa, renk: pp.renk, amblem: pp.amblem }; return {}; }
        if (ad === 'cb_aday_tekliflerim') return [];
        if (ad === 'davet_bilgim') return { kod: 'ABC123', davetler: [] };
        if (ad === 'ilk_adimlar') return { donus: ST.bitti ? null : { gun: 1, gun2: 3000, gun3: 5000 }, yeni: true, bitti: ST.bitti, cekirdek_bitti: ST.bitti, otomatik: true, odul: 5000, odul_alindi: ST.bitti, odul_hazir: false,
          rehber: { karsilama: 1, ipucu: ['gundem', 'hayat', 'ekonomi', 'parti', 'ben', 'sohbet', 'devlet', 'meclis', 'harita', 'adliye', 'dernek', 'yonetim'] },
          katilim: ST.yeniHesap ? iso(-3600e3) : '2026-11-25T10:00:00+03:00', bitis: iso(13 * 864e5), metinler: [],
          adimlar: [adim('maas', 'İlk maaşını topla', 'Her gün maaşını topla: para ve +1 kıdem kazanırsın.'), adim('kimlik', 'Portreni ve kısa biyografini hazırla', 'Diğer oyuncular seni böyle tanır.'),
            adim('sohbet', 'İl kahvesinde kendini tanıt', 'Sohbet › İl kahvesi.'), adim('parti', 'Bir partiye katıl', 'Menü › Partiler.'), adim('ek_is', 'İlk ek işini tamamla', 'Günde 5 hak.'),
            adim('anket', 'Haftalık siyasi ankete katıl', 'Her hafta.'), adim('oy', 'İlk oyunu kullan', 'Sandık açıkken.', { cekirdek: false, not: 'Oy için hesabın 3 günlük olmalı.' })] };
        if (ad === 'vergi_rehberi') return { tanitim: true };
        if (['haberler', 'referandumlar', 'kanunlar', 'mitingler', 'miting_haklarim'].includes(ad)) return [];
        if (['dernek_akis', 'meclis_baskanlik', 'ittifak_bilgi', 'kriz_merkezi'].includes(ad)) return null;
        if (/liste|lar$|ler$|listesi|durumlari|lerim$|larim$/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil, takvim: TAKVIM, simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null, ulke: {} };
      D.yigin = []; D.sekme = 'gundem';
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); const m = document.getElementById('modal'); if (m && !m.querySelector('#evet')) m.remove(); const k = document.getElementById('rhKatman'); if (k) k.remove(); }, 50);
    });
    const et = (m) => gen + 'px · ' + m;
    let no = 0;
    const cek = async (ad, tamBoy) => { if (!shot) return; fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(350);
      if (tamBoy) { const h = await page.evaluate(() => { const i = document.getElementById('icerik'); return i ? i.scrollHeight : 0; }); await page.setViewportSize({ width: gen, height: Math.min(5000, Math.max(640, h + 180)) }); await page.waitForTimeout(150); }
      await page.screenshot({ path: path.join(shot, gen + '-' + String(++no).padStart(2, '0') + '-' + ad + '.png') });
      await page.setViewportSize({ width: gen, height: gen === 320 ? 640 : 844 }); };
    const tasma = async (sec) => page.evaluate((sec) => [...document.querySelectorAll(sec)].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed' && !el.closest('.ym-konular'); }).map(el => (el.className || el.tagName) + ':' + (el.textContent || '').slice(0, 30)), sec);
    const gorunur = (sec) => page.evaluate((sec) => { const el = document.querySelector(sec); return !!el && el.offsetHeight > 0; }, sec);
    const gundem = async () => { await page.evaluate(() => sekmeAc('gundem')); await page.waitForSelector('#icerik #rhIlk'); await page.waitForTimeout(700); };

    // 1) Sade Gündem: yeni hesapta kendiliğinden
    await gundem();
    await page.waitForSelector('#icerik.ym-sade #ymNiyet');
    assert.equal(await page.evaluate(() => SO_YARDIM.sadeAcik()), true, et('sade açık'));
    const sira = await page.evaluate(() => { const y = (s) => { const el = document.querySelector(s); return el ? el.getBoundingClientRect().top + document.getElementById('icerik').scrollTop : null; };
      return { kumbara: y('.pa-kumbara'), ulke: y('#ymUlke'), ilk: y('#rhIlk'), niyet: y('#ymNiyet'), tam: y('#ymTam') }; });
    assert.ok(sira.kumbara < sira.ulke && sira.ulke < sira.ilk && sira.ilk < sira.niyet && sira.niyet < sira.tam, et('sıra: kumbara → Türkiye\'de şu an → ilk adımlar → niyet → tamamı ' + JSON.stringify(sira)));
    assert.ok(sira.ulke < 620, et('Türkiye\'de şu an ilk ekranda başlıyor (y=' + Math.round(sira.ulke) + ')'));
    // Türkiye'de şu an: Meclis, açık seçim, oy hakkı, parti
    await page.waitForFunction(() => /549 \/ 600/.test((document.getElementById('ymUlke') || {}).textContent || ''));
    const ulke = await page.textContent('#ymUlke');
    assert.match(ulke, /CYP 228/, et('meclis dağılımı'));
    assert.match(ulke, /Cumhurbaşkanlığı 2\. Tur sandığı açık/, et('açık seçim'));
    assert.match(ulke, /Oy hakkın 3 gün sonra açılır/, et('oy hakkı açıklaması'));
    assert.match(ulke, /Bağımsızsın/, et('bağımsız: zorlama yok'));
    assert.equal(await page.$$eval('#ymUlke .ym-bar i', l => l.length), 6, et('meclis çubuğu: 5 parti + bağımsız'));
    assert.equal(await page.$('#ymUlke button.acil'), null, et('oy hakkı yokken "Oy ver" düğmesi çıkmaz'));
    assert.deepEqual(await tasma('#ymUlke, #ymUlke *'), [], et('ülke kartı taşma'));
    assert.equal(await page.evaluate(() => SO_YARDIM.tarz()), 'siyaset', et('varsayılan tarz siyaset'));
    assert.match(await page.textContent('#ymNiyet .ym-izgara'), /Partileri incele[\s\S]*Seçimler ve oy[\s\S]*Kim yönetiyor\?[\s\S]*Aday ol/, et('siyaset niyetleri'));
    for (const s of ['#tvGundemKart', '#rpSerit', '.so-kisa-grid', '.so-canli-akis', '.sa-gk', '.pa-hizli']) assert.equal(await gorunur(s), false, et('sade: gizli ' + s));
    assert.equal(await page.$$eval('#icerik > .bolum-bas', l => l.filter(x => x.offsetHeight > 0).map(x => x.textContent.trim().slice(0, 5)).join('|')), 'Bugün', et('sade: yalnız Bugün başlığı'));
    for (const s of ['.so-sandik-giris', '.pa-kumbara', '.ei-serit', '#rhIlk', '#ymNiyet']) assert.equal(await gorunur(s), true, et('sade: görünür ' + s));
    assert.equal(await page.$$eval('#ymNiyet .ym-kutu', l => l.length), 6, et('6 niyet kutusu'));
    assert.match(await page.textContent('#rhIlk .rh-donus'), /Yarın tekrar gel.*3\.000 ₺ \+ 1 kıdem.*ertesi gün 5\.000 ₺/, et('dönüş ödülü satırı'));
    if (await page.evaluate(() => typeof window.davetEkrani === 'function')) assert.ok(await gorunur('#ymDavet'), et('davet kartı'));
    assert.equal(await page.$$eval('#rhIlk .rh-adim .orta small', l => l.filter(x => x.offsetHeight > 0 && !x.classList.contains('engel')).length), 1, et('yalnız sıradaki adımın açıklaması'));
    assert.deepEqual(await tasma('#ymNiyet *, #ymTam, #rhIlk *'), [], et('sade gündem taşma'));
    await cek('sade-gundem', true);

    // 2) Tamamını göster / sade görünüme dön
    await page.click('#ymTam'); await page.waitForTimeout(250);
    assert.equal(await gorunur('#tvGundemKart'), true, et('tamamı: TV kartı göründü'));
    assert.match(await page.textContent('#ymTam'), /Sade görünüme dön/, et('düğme metni döndü'));
    await gundem();
    await page.click('#smSekme [data-smp="kesfet"]'); await page.waitForTimeout(150);   // 09.12.2026: basın kısayolları Keşfet sekmesinde
    assert.equal(await gorunur('.so-kisa-grid'), true, et('tamamı tercihi yeniden çizimde korunur'));
    await page.click('#smSekme [data-smp="bugun"]'); await page.waitForTimeout(150);
    await page.click('#ymTam'); await page.waitForTimeout(250);
    assert.equal(await gorunur('#tvGundemKart'), false, et('yeniden sade'));

    // 3a) Oyun tarzı: İş dünyası → ülke kartı yok, iş niyetleri; Hepsi; yeniden Siyaset
    await page.click('#ymNiyet .ym-tarz button:nth-child(2)'); await page.waitForTimeout(250);
    assert.equal(await page.evaluate(() => SO_YARDIM.tarz()), 'is', et('tarz iş'));
    assert.equal(await page.$('#ymUlke'), null, et('iş tarzında ülke kartı yok'));
    assert.match(await page.textContent('#ymNiyet .ym-izgara'), /Para kazan[\s\S]*Şirket kur[\s\S]*Şirket türleri/, et('iş niyetleri'));
    assert.deepEqual(await tasma('#ymNiyet *'), [], et('iş niyetleri taşma'));
    await gundem();
    assert.equal(await page.evaluate(() => SO_YARDIM.tarz()), 'is', et('tarz yeniden çizimde korunur'));
    await page.click('#ymNiyet .ym-tarz button:nth-child(1)'); await page.waitForSelector('#ymUlke');

    // 3b) Niyet kutusu → cevap panosu → Beni götür
    await page.click('#ymNiyet .ym-kutu:nth-child(2)');
    await page.waitForSelector('#ymKatman .ym-pano');
    assert.match(await page.textContent('#ymKatman h3'), /Seçimler ne zaman/i, et('cevap başlığı'));
    assert.deepEqual(await tasma('#ymKatman *'), [], et('cevap panosu taşma'));
    await cek('cevap-panosu');
    await page.click('#ymKatman [data-ym="kapat"]');

    // 3c) Parti seçici: Gündem'den iki dokunuşla partiye katıl
    await page.click('#ymUlke .ym-us:last-child button');
    await page.waitForSelector('#ymKatman #ymPsListe .ym-pk');
    assert.match(await page.textContent('#ymKatman'), /Katılmak zorunlu değil; bağımsız kalabilirsin/, et('zorunlu değil notu'));
    assert.ok(await page.evaluate(() => calls.some(c => c.ad === 'rehber_isaretle' && c.a.p_anahtar === 'ipucu:parti_bakti')), et('partileri incelemek adımı tamamlar'));
    assert.equal(await page.$$eval('#ymPsListe .ym-pk', l => l.length), 6, et('6 parti'));
    const ps = await page.textContent('#ymPsListe');
    assert.match(ps, /Sosyal demokrat · Kemalist/, et('ideoloji adı'));
    assert.match(ps, /467 üye · 228 milletvekili/, et('üye ve vekil'));
    assert.match(ps, /Millet İttifakı/, et('ittifak'));
    assert.deepEqual(await tasma('#ymKatman *'), [], et('parti seçici taşma'));
    await cek('parti-secici');
    await page.click('#ymPsListe [data-ym-katil="2"]');
    await page.waitForSelector('#modal #evet');
    await page.click('#modal #evet');
    await page.waitForFunction(() => calls.some(c => c.ad === 'partiye_katil' && c.a.p_parti === 2));
    await gundem();
    await page.waitForFunction(() => /Milliyetçi Birlik Partisi/.test((document.getElementById('ymUlke') || {}).textContent || ''));
    assert.match(await page.textContent('#ymNiyet .ym-kutu'), /Partim: MBP/, et('niyet kutusu Partim oldu'));
    await cek('sade-gundem-partili', true);

    // 3d) Partiler ekranı: partisi olmayana seçici en üstte; partiliye yok
    await page.evaluate(() => sekmeAc('parti'));
    await page.waitForFunction(() => /Tüm partiler/.test(document.getElementById('icerik').textContent));
    await page.waitForTimeout(500);
    assert.equal(await page.$('#ymPartiSec'), null, et('partiliye seçici çıkmaz'));
    await page.evaluate(() => { D.durum.profil.parti = null; sekmeAc('parti'); });
    await page.waitForSelector('#icerik > #ymPartiSec:first-child .ym-pk');
    assert.equal(await page.$$eval('#ymPartiSec .ym-pk', l => l.length), 6, et('Partiler ekranında 6 parti kartı'));
    assert.deepEqual(await tasma('#ymPartiSec, #ymPartiSec *'), [], et('Partiler seçici taşma'));
    await cek('partiler-ustte-secici');
    await page.evaluate(() => { window.partiDetay = (id) => iskelet('Parti ' + id, '<div class="kart">parti sayfası</div>', { geri: true }); });   // parti sayfasının kendi verisi bu testin konusu değil
    await page.click('#ymPartiSec [data-ym-incele="1"]');
    await page.waitForFunction(() => D.yigin.length === 1);
    await page.evaluate(() => sekmeAc('parti'));
    await page.waitForSelector('#icerik > #ymPartiSec');

    // 4) ? düğmesi (ana sekme) → Nasıl yapılır? ekranı, bu ekranla ilgili sorular
    await page.waitForSelector('header.ust .rh-soru');
    await page.click('header.ust .rh-soru');
    await page.waitForSelector('#icerik #ymAra');
    assert.match(await page.textContent('header.ust h1'), /Nasıl yapılır/, et('ekran başlığı'));
    assert.match(await page.textContent('#icerik .ym-ipucu'), /Partiler/, et('sekme ipucu'));
    assert.match(await page.textContent('#ymListe'), /Bu ekranla ilgili/, et('ilgili sorular'));
    assert.match(await page.textContent('#ymListe .ym-s'), /partiye nasıl katılırım/i, et('ilk ilgili soru'));
    await page.click('#ymListe .ym-s button');
    assert.ok(await page.$('#ymListe .ym-s.acik [data-ym-git="partisec"]'), et('parti cevabında "Partileri incele"'));
    await page.click('#ymListe .ym-s button');
    assert.equal(await page.$('header.ust .rh-soru'), null, et('yardım ekranında ? yok'));
    await cek('yardim-merkezi', true);

    // 5) Arama: Ercan'ın örnek soruları
    const beklenen = [['partiye nasıl kaydolunur', 'partikatil'], ['seçim sonuçları nerede', 'sonuc'], ['seçimler ne zaman', 'takvim'], ['şirket türleri neler', 'sirketturleri'],
      ['şirket kazancı neye göre geliyor', 'sirketkazanc'], ['şirketlerimi nereden görebilirim', 'sirketlerim'], ['diğer şirketleri nereden görebilirim', 'digersirket'],
      ['nasıl para kazanırım', 'para'], ['maaş', 'maas'], ['oy kullanamıyorum', 'oysart'], ['kredi', 'kredi'], ['il değiştir', 'il'], ['PARTİDEN AYRILMAK', 'partidegis']];
    for (const [q, id] of beklenen) assert.equal(await page.evaluate((q) => (SO_YARDIM.ara(q, 3)[0] || {}).id, q), id, et('arama: ' + q));
    await page.fill('#ymAra', 'şirket kazancı neye göre');
    await page.waitForFunction(() => /sonuç/.test(document.getElementById('ymListe').textContent));
    await page.click('#ymListe .ym-s button');
    await page.waitForSelector('#ymListe .ym-s.acik .ym-c');
    assert.match(await page.textContent('#ymListe .ym-s.acik'), /18\.00/, et('kazanç cevabı'));
    assert.equal(await gorunur('#icerik .ym-ipucu'), false, et('aramada sekme ipucu gizlenir'));
    assert.match(await page.textContent('#ymListe .ym-s.acik .ym-yol'), /Şirketlerim/, et('yol satırı'));
    assert.deepEqual(await tasma('#icerik *'), [], et('yardım ekranı taşma'));
    await cek('arama-cevap', true);
    await page.fill('#ymAra', 'qwxzy');
    await page.waitForSelector('#ymListe .ym-bos');
    assert.match(await page.textContent('#ymListe .ym-bos'), /yönetime/i, et('sonuç yok → yönetime yaz'));

    // 6) Konu seçimi
    await page.click('[data-ym-konu="secim"]');
    assert.ok(await page.$$eval('#ymListe .ym-s', l => l.length) >= 6, et('seçim konusu soruları'));
    assert.equal(await page.inputValue('#ymAra'), '', et('konu seçince arama temizlenir'));

    // 7) Cevaptan git: Şirketlerim → Ekonomi sekmesi
    await page.evaluate(() => SO_YARDIM.git('sirketlerim'));
    await page.waitForFunction(() => D.sekme === 'ekonomi');
    await page.waitForTimeout(500);

    // 8) Alt ekranda da ? düğmesi
    await page.evaluate(() => ekranAc(() => iskelet('Deneme alt ekranı', '<div class="kart">içerik</div>', { geri: true })));
    await page.waitForSelector('header.ust .rh-soru[data-k="@"]');
    await page.click('header.ust .rh-soru');
    await page.waitForSelector('#icerik #ymAra');
    assert.equal(await page.evaluate(() => D.yigin.length), 2, et('alt ekrandan açılınca yığına eklenir'));

    // 9) Menü çekmecesi: giriş düğmesi ve aramada rehber sonuçları
    await page.evaluate(() => { sekmeAc('gundem'); });
    await page.waitForTimeout(500);
    await page.evaluate(() => soPaMenu());
    await page.waitForSelector('#paMenu .ym-cekmece');
    await page.fill('#paAraKutu', 'partiye katıl');
    await page.waitForFunction(() => /Nasıl yapılır\?/.test(document.getElementById('paAramaSonuc').textContent));
    assert.match(await page.textContent('#paAramaSonuc .pa-ara-satir'), /partiye nasıl katılırım/i, et('menü aramasında rehber'));
    assert.deepEqual(await tasma('#paMenu .ym-cekmece, #paMenu .ym-cekmece *, #paAramaSonuc *'), [], et('çekmece taşma'));
    await cek('cekmece-arama');
    await page.click('#paAramaSonuc .pa-ara-satir');
    await page.waitForSelector('#ymKatman .ym-pano');
    await page.waitForFunction(() => { const m = document.getElementById('paMenu'); return !m || m.hidden; }, null, { timeout: 3000 });   // cevap açılınca çekmece kapanır (kapanış animasyonu 210 ms)
    await page.click('#ymKatman [data-ym="tum"]');
    await page.waitForSelector('#icerik #ymAra');

    // 10) Sade Gündem anahtarı (elle kapat) → Gündem tam
    await page.click('[data-ym="sade"]');
    assert.equal(await page.evaluate(() => SO_YARDIM.sadeAcik()), false, et('elle kapatıldı'));
    await gundem();
    assert.equal(await page.$('#ymNiyet'), null, et('kapalıyken niyet kutuları yok'));
    assert.equal(await gorunur('#tvGundemKart'), true, et('kapalıyken TV kartı görünür'));
    assert.ok(await page.evaluate(() => { const k = document.querySelector('.pa-kumbara'), i = document.getElementById('rhIlk'); return k && i && k.nextElementSibling === i; }), et('sade kapalıyken de İlk adımlar kumbaranın altında'));

    // 11) Eski hesap: kendiliğinden açılmaz; elle açılabilir
    await page.evaluate(async () => { localStorage.clear(); ST.yeniHesap = false; await API.rpc('ilk_adimlar').then(v => window.ilkAdimlarHtml(v)); });
    assert.equal(await page.evaluate(() => SO_YARDIM.sadeAcik()), false, et('eski hesapta kendiliğinden kapalı'));
    await page.evaluate(() => localStorage.setItem('ymSade', 'acik'));
    await gundem();
    await page.waitForSelector('#icerik.ym-sade #ymNiyet');

    // 12) Yeni hesap ama adımlar bitti: sade kendiliğinden kapanır
    await page.evaluate(async () => { localStorage.clear(); ST.yeniHesap = true; ST.bitti = true; await API.rpc('ilk_adimlar').then(v => window.ilkAdimlarHtml(v)); });
    assert.equal(await page.evaluate(() => SO_YARDIM.sadeAcik()), false, et('adımlar bitince sade kapanır'));

    // 13) Bütün "git" anahtarları tanımlı, bütün sorular bir konuya bağlı
    const bozuk = await page.evaluate(() => SO_YARDIM.sorular().filter(q => !q.a.length || !q.s || !q.konu).map(q => q.id));
    assert.deepEqual(bozuk, [], et('soru bütünlüğü'));
    assert.ok(await page.evaluate(() => SO_YARDIM.sorular().length) >= 40, et('en az 40 soru'));
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hataları');
  console.log('yardim_merkezi_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
