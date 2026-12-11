// 09.12.2026 · Siyaset Müzesi + kariyer kartı arayüz testi (sahte RPC; 390 ve 320 px).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/siyaset_muzesi_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/muze_ekran'; fs.mkdirSync(klasor, { recursive: true });
// Kural: kartta ve müzede oyunun web adresi olmaz
const kaynak = fs.readFileSync(path.join(__dirname, '../www/siyaset_muzesi.js'), 'utf8');
assert.ok(!/https?:\/\/|github\.io|feniksklein\./i.test(kaynak), 'siyaset_muzesi.js içinde web adresi var');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.siyasetMuzesiEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (g) => new Date(Date.now() + g * 864e5).toISOString();
      window.calls = [];
      const kisi = (kad, ad, renk, kapali) => ({ kad, ad, kapali: !!kapali, parti: renk ? { kisa: 'CYP', renk } : null });
      window.MZ = { zaman: s(0),
        cb: [Object.assign(kisi('mehmetemincelik', 'Mehmet Emin Çelikoğlu Uzunsoyadlı', null), { sira: 1, bas: s(-7), bit: null, gun: 6, makam_parti: { kisa: 'CYP', renk: '#c62828', ad: 'Cumhuriyet Yolu Partisi' }, oy_orani: 59.8, gorevde: true })],
        tbmm: [Object.assign(kisi('tbmmb', 'Ahmet Kaya', '#1565c0'), { sira: 1, bas: s(-5), bit: null, gun: 5, makam_parti: { kisa: 'JÖN', renk: '#1565c0', ad: 'Jön Parti' }, gorevde: true }),
               Object.assign(kisi('eski', 'Eski Başkan', null, true), { sira: 0, bas: s(-20), bit: s(-6), gun: 14, makam_parti: null, gorevde: false })],
        yuksek_mahkeme: [Object.assign(kisi('halilmutlu', 'Halil Mutlu', null), { sira: 1, bas: s(-9), bit: null, gun: 9, gorevde: true, atayan: 'Mehmet Emin' })],
        ilkler: [{ sira: '1', baslik: 'İlk yürürlüğe giren kanun', ne: 'Katma Değer Vergisinin Düzenlenmesi Hakkında Çok Uzun Bir Kanun Başlığı', zaman: s(-15), kisi: kisi('nur', 'Nurullah Pusat ÇELEBİ', '#c62828') },
                 { sira: '2', baslik: 'Oyuncuların kurduğu ilk parti', ne: 'Jön Parti (JÖN)', zaman: s(-14), kisi: kisi('bat', 'Batuhan aksoy', '#1565c0') },
                 { sira: 8, ikon: 'kimlik', baslik: 'Ülkenin 1 numaralı vatandaşı', ne: 'Vatandaşlık No 000001', zaman: s(-17), kisi: kisi('ag', 'AbdullahGencer'), not: 'Ülke kapılarını açtığında ilk adımı atan kişi. Saat 15:53; bugün 3.506 vatandaş onun izinden yürüdü.' },
                 { sira: 9, ikon: 'sandik', baslik: 'Sandığa ilk oyu atan seçmen', ne: 'Ülkenin ilk oy pusulası', zaman: s(-14), kisi: kisi('er', 'EREN YAZICI'), not: 'Sandıklar açılır açılmaz, ilk dakika dolmadan. Oyunu kime verdiği ise sonsuza dek sır olarak kalacak.' },
                 { sira: 17, ikon: 'terazi', baslik: 'Anayasa Mahkemesinin iptal ettiği ilk kanun', ne: 'Bir Kanun', zaman: s(-2), not: 'Yürürlüğe girdi, fakat Anayasa\'ya aykırı bulunarak yürürlükten kaldırıldı.' }],
        rekorlar: [{ sira: '1', baslik: 'En yüksek oyla seçilen Cumhurbaşkanı', deger: '%59,8', kisi: kisi('mehmetemincelik', 'mehmetemincelik') },
                   { sira: '6', baslik: 'En büyük hayırsever', deger: '32.700.000 ₺', kisi: kisi('kak', 'Kemal Ak') },
                   { sira: '7', baslik: 'En kalabalık parti', deger: '622 üye', ne: 'Cumhuriyet Yolu Partisi', renk: '#c62828' },
                   { sira: 9, grup: 'meclis', baslik: 'En çekişmeli oylama', alt: 'Yürürlüğe girenler içinde en az farkla kabul edilen', deger: '68 oy farkla', ne: 'Artan Oranli Gelir Vergisi (145 kabul, 77 ret)' },
                   { sira: 15, grup: 'meydan', baslik: 'Hiç ara vermeyen', alt: 'En uzun kesintisiz giriş serisi', deger: '18 gün üst üste', kisi: kisi('en', 'Muhammed Enes Akdeniz', '#2e7d32') },
                   { sira: 18, grup: 'kultur', baslik: 'Reyting rekoru', alt: '«Açık Oturum - Liderler Anlatıyor»', deger: '58 anlık izleyici', kisi: kisi('ey', 'Eray Mahir') }],
        merak: [{ ikon: 'mesaj', sayi: '305.487', baslik: 'kez söz alındı', metin: 'Sohbet meydanlarında bugüne dek yazılan mesaj sayısı. Ülke hiç susmadı.' },
                { ikon: 'ay', sayi: '%23,8', baslik: 'gece yarısından sonra', metin: 'Mesajların bu kadarı 00.00 ile 06.00 arasında yazıldı. Siyaset bu ülkede uyumuyor.' },
                { ikon: 'saat', sayi: '23.00', baslik: 'ülkenin en hareketli saati', metin: 'Son 30 günde meydanların en kalabalık olduğu saat.' },
                { ikon: 'kalp', sayi: '❤️', baslik: 'ülkenin en sevdiği tepki', metin: '56.870 tepkinin 23.160 tanesi bu.' },
                { ikon: 'harita', sayi: 'İstanbul', baslik: 'ülkenin en kalabalık ili', metin: '339 vatandaş burada yaşıyor; her 10 kişiden biri.' }],
        sayilar: { oyuncu: 3504, kanun: 57, secim: 14, parti: 9, eser: 0 },
        acilis: s(-17), ziyaret: { bugun: 54, toplam: 1234 },
        genel_baskanlar: [
          { parti: { ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' }, liste: [Object.assign(kisi('ag', 'AbdullahGencer'), { tarih: s(-14), oy_orani: 42.4, katilim: 225, aday: 17, gorevde: false })] },
          { parti: { ad: 'Milliyetçi Birlik Partisi', kisa: 'MBP', renk: '#ef8f00' }, liste: [Object.assign(kisi('kb', 'Dursun KAMAR'), { tarih: s(-14), oy_orani: 44, katilim: 84, aday: 8, gorevde: false }), Object.assign(kisi('et', 'Talat Enver Çok Uzun Soyadlıoğlu'), { tarih: s(-3), oy_orani: 41, katilim: 105, aday: 10, gorevde: true })] }],
        cb_secimleri: [
          { tur: 'cb', tarih: s(-9), katilim: 567, adaylar: [Object.assign(kisi('mehmetemincelik', 'mehmetemincelik'), { oy: 258, oran: 45.5, kazandi: false, aday_parti: { kisa: 'CYP', renk: '#c62828' } }), Object.assign(kisi('ak', 'Adil KARAHANLI'), { oy: 145, oran: 25.6, kazandi: false, aday_parti: { kisa: 'MKP', renk: '#2e7d32' } }), Object.assign(kisi('sk', 'Şafak Kılıç'), { oy: 81, oran: 14.3, kazandi: false, aday_parti: null })] },
          { tur: 'cb2', tarih: s(-7), katilim: 532, adaylar: [Object.assign(kisi('mehmetemincelik', 'mehmetemincelik'), { oy: 318, oran: 59.8, kazandi: true, aday_parti: { kisa: 'CYP', renk: '#c62828' } }), Object.assign(kisi('ak', 'Adil KARAHANLI'), { oy: 214, oran: 40.2, kazandi: false, aday_parti: { kisa: 'MKP', renk: '#2e7d32' } })] }],
        genel_secimler: [{ tarih: s(-9), katilim: 578, sandalye: 554, dagilim: [{ kisa: 'CYP', renk: '#c62828', n: 238 }, { kisa: 'MBP', renk: '#ef8f00', n: 132 }, { kisa: 'MKP', renk: '#2e7d32', n: 66 }, { kisa: 'YDP', renk: '#1565c0', n: 57 }, { kisa: 'TEP', renk: '#b8336a', n: 46 }, { kisa: 'Bağımsız', renk: '#8a94b0', n: 15 }] }],
        kanunlar: { toplam: 57, ilk: [{ sira: 1, no: 8146, baslik: 'Katma Değer Vergisinin Düzenlenmesi', tarih: s(-5), kisi: kisi('nur', 'Nurullah Pusat ÇELEBİ') }, { sira: 2, no: 8150, baslik: 'Gelir Vergisi Kanununda Değişiklik Yapılmasına Dair Uzun Başlıklı Kanun', tarih: s(-4), kisi: kisi('x', 'Ali Veli') }] } };
      window.KK = { kad: 'mehmetemincelik', ad: 'Mehmet Emin Çelikoğlu Uzunsoyadlı', benim: true, parti: { ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' }, il: 'Ankara', kayit: s(-17), kidem: 104,
        simdiki: ['cumhurbaşkanlığı'], gecmis: { cb: 1, tbmm: 0, bakan: 0, mv: 1, bel: 0, gb: 0 }, zafer: 2, kanun: 1, eser: 1, bagis: 2180000,
        rozetler: ['Cumhurbaşkanı', 'Hatip', 'Sandık Neferi', 'Kurucu Vatandaş', '🏥 Sağlık Hayırseveri', '🤲 Hayırsever', '🏅 Fahri Hemşehri · Manisa'], muze: true };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'siyaset_muzesi') return JSON.parse(JSON.stringify(MZ));
        if (ad === 'kariyer_karti') { const d = JSON.parse(JSON.stringify(KK)); if (a && a.p_kad) { d.kad = a.p_kad; d.ad = 'Başka Oyuncu'; d.benim = false; d.parti = null; d.simdiki = []; d.muze = false; } return d; }
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 6, kad: 'mehmetemincelik', makamlar: [], cuzdan: { para: 1, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: s(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    const tasma = async (ad) => {
      const x = await page.evaluate(() => [...document.querySelectorAll('#smKap *, #modal *')].filter(el => !el.closest('.sm-zincir, .sm-suz')).filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).slice(0, 3).map(el => el.className + ':' + el.tagName));
      const z = await page.evaluate(() => [...document.querySelectorAll('#smKap .btn, #modal .btn')].filter(b => b.getBoundingClientRect().height > 0 && b.getBoundingClientRect().height < 44).length);
      if (x.length) hatalar.push(gen + ' ' + ad + ' taşma ' + x); if (z) hatalar.push(gen + ' ' + ad + ' küçük düğme ' + z);
      await page.setViewportSize({ width: gen, height: ad === 'muze' ? 10400 : 2400 }); await page.screenshot({ path: `${klasor}/${gen}_${ad}.png` }); await page.setViewportSize({ width: gen, height: 844 });
    };
    const gor = (m) => page.waitForFunction(m => document.body.textContent.includes(m), m, { timeout: 6000 }).catch(() => { throw new Error(gen + ' beklenen: ' + m); });
    await page.evaluate(() => siyasetMuzesiAc());
    await gor('KAT PLANI'); await gor('GÖREVDE'); await gor('oy %59,8'); await gor('(hesap kapalı)'); await gor('İLK YÜRÜRLÜĞE GİREN KANUN'); await gor('622 üye'); await gor('İkinci Tur'); await gor('KANUNLAR ARŞİVİ'); await gor('001234'); await gor('Bu çerçeve, tarihin yazılmasını bekliyor');
    await gor('KÜRATÖR NOTU'); await gor('Merak Kabinesi'); await gor('305.487'); await gor('Rastgele bir çekmece aç'); await gor('EN ÇEKİŞMELİ OYLAMA'.toLocaleLowerCase('tr-TR').replace(/^./, 'E')) ;
    await page.evaluate(() => { const b = [...document.querySelectorAll('#smS7 .sm-suz button')].find(x => /Meydan/.test(x.textContent)); b.click(); });
    assert.ok(await page.evaluate(() => [...document.querySelectorAll('#smS7 .sm-rk')].filter(r => !r.classList.contains('gizli')).every(r => r.dataset.g === 'meydan')), 'rekor süzgeci');
    await page.evaluate(() => { const b = document.querySelector('#smS7 .sm-suz button'); b.click(); });
    assert.ok(await page.evaluate(() => document.querySelectorAll('#smS7 .sm-rk.gizli').length === 0), 'tümü');
    assert.ok(await page.evaluate(() => { const t = [...document.querySelectorAll('#smS6 .sm-ilk .tarih')].map(x => x.textContent); return t.length === 5; }), 'ilk sayısı');
    assert.ok(await page.evaluate(() => document.querySelectorAll('.sm-meclis circle').length === 554), 'meclis 554 nokta');
    assert.ok(await page.evaluate(() => { const x = document.querySelector('#smSym'); return !!x && /YÜKSEK MAHKEME BAŞKANI/.test(x.textContent) && /Halil Mutlu/.test(x.textContent) && /GÖREVDE/.test(x.textContent); }), 'Yüksek Mahkeme salonu');
    await tasma('muze');
    // kariyer kartı: önizleme görseli oluşuyor mu
    await page.evaluate(() => kariyerKartiAc());
    await page.waitForSelector('#modal img.sm-onizle', { timeout: 6000 });
    const boyut = await page.evaluate(() => new Promise(r => { const i = document.querySelector('#modal img.sm-onizle'); if (i.complete) r([i.naturalWidth, i.naturalHeight]); else i.onload = () => r([i.naturalWidth, i.naturalHeight]); }));
    assert.deepEqual(boyut, [1080, 1350]);
    await tasma('kart');
    // kart görselini dosyaya da kaydet (göz kontrolü)
    const veri = await page.evaluate(() => document.querySelector('#modal img.sm-onizle').src);
    fs.writeFileSync(`${klasor}/${gen}_kart_gorsel.png`, Buffer.from(veri.split(',')[1], 'base64'));
    // paylaş: navigator.share yoksa indirme penceresi açılır
    await page.evaluate(() => { try { delete navigator.share; } catch (_) {} navigator.canShare = undefined; });
    await page.click('#smPaylas'); await gor('Görseli indir');
    await page.evaluate(() => modalKapat());
    // başka oyuncunun kartı
    await page.waitForTimeout(600); const n0 = await page.evaluate(() => calls.length); await page.evaluate(() => kariyerKartiAc()); await page.waitForFunction(n => calls.length > n && document.querySelector('#smBaska'), n0); await page.waitForFunction(() => document.getElementById('smKad') && document.getElementById('smBaska')); await page.evaluate(() => { document.getElementById('smKad').value = 'baskasi'; document.getElementById('smBaska').click(); });
    await page.waitForFunction(() => calls.some(c => c.ad === 'kariyer_karti' && c.a && c.a.p_kad === 'baskasi')); await gor('Kariyer kartı · Başka Oyuncu');
    await page.close();
  }
  await browser.close();
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('siyaset_muzesi_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
