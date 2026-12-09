// Öğretici arayüz testi (sahte RPC; 390 ve 320 px) — 04.12.2026
// Gündem görev kartı (İlk adımların altında), ışıklı "Oyunu tanı" turu (hedef üstünde ışık, balon ekranda, sona kadar),
// "Göster" ile gerçek dokunuşla Menü › Meclis, kapak dokunuşu engeli, bölüm ödülü, Devlet ekranı karşılaması (yazılı ipucu yerine, bir kez),
// Menü çekmecesi karşılaması, kartı gizle/göster, taşma ve sayfa hatası.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/ogretici_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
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
      window.OGZ = new Set(); window.OGA = new Set(); window.OGEYLEM = new Set();
      const KAT = [[1, 'Seçimler ve sandık', [['sandik', 'ziyaret', 1], ['sonuc', 'ziyaret', 1], ['meclis', 'ziyaret', 1], ['aday', 'ziyaret', 1], ['miting', 'eylem', 0]]],
        [2, 'Devlet ve hukuk', [['devlet', 'ziyaret', 1], ['harita', 'ziyaret', 1], ['adliye', 'ziyaret', 1], ['dernek', 'ziyaret', 1], ['kurallar', 'ziyaret', 1]]],
        [3, 'Para ve ekonomi', [['hayat', 'ziyaret', 1], ['tarife', 'ziyaret', 1], ['ekonomi', 'ziyaret', 1], ['ek_is3', 'eylem', 1], ['banka', 'eylem', 0]]],
        [4, 'Toplum ve medya', [['kursu', 'eylem', 1], ['takip', 'eylem', 1], ['ozel', 'eylem', 1], ['basin', 'ziyaret', 1], ['yardim', 'ziyaret', 1]]]];
      window.OG = () => ({ aktif: true, odul_tl: 2500, odul_kidem: 1, gizli: false, bitis: iso(29 * 864e5), bolumler: KAT.map(([no, adb, gl]) => {
        const gorevler = gl.map(([kod, tur, z]) => ({ kod, tur, zorunlu: !!z, ad: 'Görev ' + kod + (kod === 'meclis' ? " — Meclis'te sandalye dağılımına bak" : ''), nerede: 'Nerede: ' + kod + ' açıklaması uzun bir metin olabilir ve iki satıra taşabilir.', tamam: OGZ.has(kod) || OGEYLEM.has(kod) }));
        return { no, ad: adb, odul_alindi: OGA.has(no), hazir: !OGA.has(no) && gorevler.every(g => g.tamam || !g.zorunlu), gorevler }; }) });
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
        if (ad === 'ogretici_durum') return OG();
        if (ad === 'ogretici_isaretle') { if (a.p_kod !== 'gizle' && a.p_kod !== 'goster') OGZ.add(a.p_kod); return { tamam: true }; }
        if (ad === 'ogretici_odul_al') { OGA.add(a.p_bolum); return { tamam: true, odul_tl: 2500, kidem: 1, para: 22500 }; }
        if (ad === 'vergi_rehberi') return { tanitim: true };
        if (['haberler', 'referandumlar', 'kanunlar', 'mitingler', 'miting_haklarim'].includes(ad)) return [];
        if (['dernek_akis', 'meclis_baskanlik', 'ittifak_bilgi', 'kriz_merkezi'].includes(ad)) return null;
        if (/liste|lar$|ler$|listesi|durumlari|lerim$|larim$/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil, takvim: TAKVIM, simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null, ulke: {} };
      D.yigin = []; D.sekme = 'gundem';
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); const m = document.getElementById('modal'); if (m && !m.querySelector('#evet')) m.remove(); const k = document.getElementById('rhKatman'); if (k) { const at = k.querySelector('[data-rh="atla"]'); if (at) at.click(); else k.remove(); } }, 50);
    });
    const kontrol = (k, m) => assert.ok(k, gen + 'px · ' + m);
    const isikRect = () => page.evaluate(() => { const d = document.querySelector('#ogIsik .og-delik'), b = document.querySelector('#ogIsik .og-balon'); if (!d) return null; const r = d.getBoundingClientRect(), q = b.getBoundingClientRect();
      return { x: r.x, y: r.y, w: r.width, h: r.height, bx: q.x, by: q.y, bw: q.width, bh: q.height, bas: (b.querySelector('h4') || {}).textContent, gor: b.style.visibility !== 'hidden' }; });
    const balonBekle = async (re) => { await page.waitForFunction((s) => { const b = document.querySelector('#ogIsik .og-balon h4'); return b && new RegExp(s).test(b.textContent) && document.querySelector('#ogIsik .og-balon').style.visibility !== 'hidden'; }, re.source, { timeout: 6000 }); await page.waitForTimeout(450); };
    const ekranda = (r) => r.bx >= 0 && r.by >= 0 && r.bx + r.bw <= gen + 1 && r.by + r.bh <= (gen === 320 ? 640 : 844) + 1;
    const cek = async (ad) => { if (!shot) return; fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, 'og-' + gen + '-' + ad + '.png') }); };

    // 1) Gündem'de görev kartı İlk adımların altında
    // 10.12.2026: kart Hesabım sekmesinde; Gündem'de tek satırlık "Oyunu öğren" yönlendirmesi
    // (otomatik karşılama turu Gündem'e geri çekmesin diye bu adımda tur görülmüş sayılır; tur 2. adımda elle açılır)
    await page.evaluate(() => { try { const o = JSON.parse(localStorage.getItem('ogYerel') || '{}'); o.tur_ana = 1; localStorage.setItem('ogYerel', JSON.stringify(o)); } catch (_) {} });
    await page.evaluate(() => sekmeAc('gundem'));
    // 10.12.2026 (Ercan): Gündem'deki "Oyunu öğren" kısa yolu da kaldırıldı; yalnız Hesabım'da
    await page.waitForTimeout(1500);
    kontrol(!(await page.$('#icerik #ogKart')) && !(await page.$('#icerik #ogYonlen')), 'Gündem\'de Oyunu öğren yok');
    await page.evaluate(() => SO_OGRETICI.hesabimaGit());
    await page.waitForSelector('#icerik #ogKart', { timeout: 8000 });
    await page.waitForTimeout(1200);
    const komsu = await page.evaluate(() => { const r = document.getElementById('amOgYer'); return [...(r ? r.parentNode.children : [])].map(e => (e.id || e.className || e.tagName).toString().slice(0, 30)).join(' / '); });
    kontrol(await page.evaluate(() => D.sekme === 'k_ben' && (() => { const r = document.getElementById('amOgYer'); return r && r.nextElementSibling && r.nextElementSibling.id === 'ogKart'; })()), 'kart Hesabım başında: ' + komsu + ' · ' + await page.evaluate(() => D.sekme + ' ' + (document.querySelector('#app h1')||{}).textContent + ' ' + (document.getElementById('ogKart')||{parentNode:{}}).parentNode.className));
    let t = await page.locator('#ogKart').textContent();
    kontrol(/Oyunu öğren/.test(t) && /2\.500 ₺ \+ 1 kıdem/.test(t) && /Seçimler ve sandık/.test(t) && /isteğe bağlı/.test(t), 'kart içeriği: ' + t.slice(0, 200));
    await page.locator('#ogKart').scrollIntoViewIfNeeded(); await cek('1-kart');
    kontrol(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'yatay taşma yok');

    // 2) Ana tur: ışık hedefin üstünde, balon ekranda; İleri ile sona kadar
    await page.evaluate(() => { SO_OGRETICI.tur('ana'); });
    await balonBekle(/^Sandık$/);
    await page.waitForFunction(() => { const d = document.querySelector('#ogIsik .og-delik'), e = document.querySelector('#icerik .so-sandik-giris'); if (!d || !e) return false; const a = d.getBoundingClientRect(), b = e.getBoundingClientRect(); return Math.abs(a.y - (b.y - 6)) < 4; }, null, { timeout: 3000 }).catch(() => {});
    let r = await isikRect(); const sr = await page.evaluate(() => { const e = document.querySelector('#icerik .so-sandik-giris').getBoundingClientRect(); return { x: e.x, y: e.y, w: e.width, h: e.height }; });
    kontrol(Math.abs(r.x - (sr.x - 6)) < 4 && Math.abs(r.y - (sr.y - 6)) < 4 && Math.abs(r.w - (sr.w + 12)) < 6, 'ışık Sandık kartının üstünde ' + JSON.stringify([r, sr]));
    kontrol(ekranda(r), 'balon ekranda ' + JSON.stringify(r));
    await cek('2-tur-sandik');
    const gorulen = [];
    for (let i = 0; i < 20; i++) {
      r = await isikRect(); if (!r) break; gorulen.push(r.bas); kontrol(ekranda(r), 'balon ekranda: ' + r.bas);
      if (r.bas === 'Menü — her şey burada') await cek('3-tur-menu');
      await page.click('#ogIsik [data-og="ileri"]'); await page.waitForTimeout(150);
      await page.waitForFunction(() => !document.querySelector('#ogIsik') || document.querySelector('#ogIsik .og-balon').style.visibility !== 'hidden', null, { timeout: 6000 });
      await page.waitForTimeout(300);
    }
    kontrol(!(await page.$('#ogIsik')), 'tur bitince katman kalkar');
    for (const b of ['Sandık', 'Maaş kumbarası', 'Bildirimler', 'Özel mesajlar', 'Devlet', 'Menü — her şey burada', 'Ekonomi', 'Sohbet']) kontrol(gorulen.includes(b), 'turda adım var: ' + b + ' · ' + gorulen.join(' | '));
    kontrol(await page.evaluate(() => calls.some(c => c.ad === 'rehber_isaretle' && c.a.p_anahtar === 'ipucu:tur_ana')), 'tur görüldü işaretlendi');

    // 3) "Göster" (Meclis): Menü'ye dokun → Meclis karosuna dokun → Meclis açılır, ziyaret sayılır
    await page.evaluate(() => sekmeAc('k_ben')); await page.waitForSelector('#icerik #ogKart');
    await page.evaluate(() => SO_OGRETICI.goster('meclis'));
    await page.waitForFunction(() => /^Önce Menü$/.test((document.querySelector('#ogIsik .og-balon h4') || {}).textContent || ''), null, { timeout: 12000 }); await page.waitForTimeout(450);
    await cek('4-goster-menu');
    const orta = await page.evaluate(() => { const e = [...document.querySelectorAll('.pa-nav .pa-orta, nav.sekmeler .pa-orta, #app>header .am-ust-menu')].map(x => x.getBoundingClientRect()).find(q => q.width > 4); return { x: e.x + e.width / 2, y: e.y + e.height / 2 }; });
    await page.mouse.click(orta.x, orta.y);   // gerçek dokunuş: delik açık
    await balonBekle(/^Meclis$/);
    await cek('5-goster-karo');
    const karo = await page.evaluate(() => { const l = [...document.querySelectorAll('.pa-cekmece .pa-karo')].find(e => /^Meclis/.test(e.textContent.trim())); const q = l.getBoundingClientRect(); return { x: q.x + q.width / 2, y: q.y + q.height / 2 }; });
    await page.mouse.click(karo.x, karo.y);
    await page.waitForFunction(() => D.sekme === 'meclis', null, { timeout: 5000 });
    await page.waitForFunction(() => !document.querySelector('#ogIsik'), null, { timeout: 5000 });
    await page.waitForFunction(() => calls.some(c => c.ad === 'ogretici_isaretle' && c.a.p_kod === 'meclis'), null, { timeout: 5000 });

    // 4) Işık dışına dokunmak arkadaki düğmeyi çalıştırmaz
    await page.evaluate(() => sekmeAc('gundem')); await page.waitForTimeout(500);
    await page.evaluate(() => { SO_OGRETICI.tur('ana'); }); await balonBekle(/^Sandık$/);
    const once = await page.evaluate(() => D.sekme);
    const nv = await page.evaluate(() => { const e = [...document.querySelectorAll('nav.pa-nav button, nav.sekmeler button')].find(b => /^Ekonomi/.test(b.textContent.trim())).getBoundingClientRect(); return { x: e.x + e.width / 2, y: e.y + e.height / 2 }; });
    await page.mouse.click(nv.x, nv.y); await page.waitForTimeout(300);
    kontrol(await page.evaluate(() => D.sekme) === once && !!(await page.$('#ogIsik')), 'kapak dokunuşu engeller');
    await page.click('#ogIsik .og-bitir'); kontrol(!(await page.$('#ogIsik')), 'Turu bitir kapatır');

    // 5) Bölüm ödülü: 1. bölüm zorunluları tamam → "Bölüm ödülünü al"
    await page.evaluate(() => sekmeAc('k_ben')); await page.waitForSelector('#icerik #ogKart');
    await page.evaluate(() => { ['sandik', 'sonuc', 'meclis', 'aday'].forEach(k => OGZ.add(k)); return SO_OGRETICI.yenile(); });
    await page.waitForSelector('#ogKart .og-tebrik');
    await page.locator('#ogKart').scrollIntoViewIfNeeded(); await cek('6-odul');
    await page.click('#ogKart button.btn');
    await page.waitForFunction(() => calls.some(c => c.ad === 'ogretici_odul_al' && c.a.p_bolum === 1));
    try { await page.waitForFunction(() => /Devlet ve hukuk/.test((document.querySelector('#ogKart .og-bolum-ad') || {}).textContent || ''), null, { timeout: 5000 }); }
    catch (e) { throw new Error('ödül sonrası kart: ' + await page.evaluate(() => { const k = document.getElementById('ogKart'); return (k ? k.outerHTML.slice(0, 600) : 'YOK') + ' | sekme=' + D.sekme + ' OGA=' + [...OGA].join(',') + ' gd=' + JSON.stringify((SO_OGRETICI.durum().bolumler||[]).map(b => [b.no, b.odul_alindi, b.hazir])) + ' calls=' + calls.filter(c => /ogretici/.test(c.ad)).map(c => c.ad + JSON.stringify(c.a)).slice(-6).join(';'); })); }

    // 6) Ekran karşılaması: yeni hesap Devlet'e ilk girişte ışıklı tur (yazılı ipucu yerine)
    await page.evaluate(() => { const ia = REHBER.durum(); ia.rehber = ia.rehber || {}; ia.rehber.karsilama = 1; ia.rehber.ipucu = (ia.rehber.ipucu || []).filter(x => x !== 'devlet' && x !== 'tur_devlet' && x !== 'tur_menu'); try { localStorage.removeItem('ogYerel'); } catch (_) {} sekmeAc('devlet'); });
    // Tur başladı mı (sahte veride Devlet ekranının bazı kartları geç ya da hiç çizilmeyebilir; bulunamayan adım atlanır)
    await page.waitForFunction(() => /tur_devlet/.test(localStorage.getItem('ogYerel') || '') && !!document.getElementById('ogIsik'), null, { timeout: 6000 });
    try { await page.waitForFunction(() => { const b = document.querySelector('#ogIsik .og-balon'); return !document.getElementById('ogIsik') || (b && b.style.visibility !== 'hidden' && /Ülkeyi kim yönetiyor|Kısa yollar|Hükümet · Mevzuat|Bakanlıklar/.test(b.textContent)); }, null, { timeout: 16000 }); await page.waitForTimeout(400); }
    catch (e) { throw new Error('devlet turu: ' + await page.evaluate(() => { const ia = REHBER.durum(); return JSON.stringify({ sekme: D.sekme, yigin: D.yigin.length, oto: ia.otomatik, yeni: ia.yeni, kat: ia.katilim, rh: ia.rehber, isik: !!document.getElementById('ogIsik'), rk: !!document.getElementById('rhKatman'), md: !!document.getElementById('modal'), h1: (document.querySelector('#app > header h1')||{}).textContent, hero: !!document.querySelector('#icerik .pa-hero'), bal: (document.querySelector('#ogIsik .og-balon')||{}).textContent, vis: (document.querySelector('#ogIsik .og-balon')||{style:{}}).style.visibility, ic: [...document.querySelectorAll('#icerik > *')].map(e => e.className).join('|').slice(0,300), ls: localStorage.getItem('ogYerel') }); })); }
    await cek('7-devlet-tur');
    kontrol(!(await page.$('#rhKatman')), 'yazılı ipucu açılmadı');
    if (await page.$('#ogIsik .og-bitir')) await page.click('#ogIsik .og-bitir');
    await page.evaluate(() => { sekmeAc('gundem'); setTimeout(() => sekmeAc('devlet'), 300); }); await page.waitForTimeout(1800);
    kontrol(!(await page.$('#ogIsik')), 'karşılama ikinci kez kendiliğinden açılmaz');

    // 7) Menü çekmecesi ilk açılışta karşılama
    await page.evaluate(() => { sekmeAc('gundem'); setTimeout(() => soPaMenu(), 300); });
    await balonBekle(/Nasıl yapılır|Arama|Siyaset/);
    await cek('8-menu-tur');
    await page.click('#ogIsik .og-bitir');
    await page.evaluate(() => soPaMenuKapat());

    // 8) Kartı gizle / göster
    await page.evaluate(() => sekmeAc('k_ben')); await page.waitForSelector('#ogKart');
    await page.evaluate(() => SO_OGRETICI.kartGizle()); await page.waitForSelector('#ogKart.rh-gizli-not');
    await page.evaluate(() => SO_OGRETICI.kartGoster()); await page.waitForSelector('#ogKart.og-kart');
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hataları: ' + hatalar.join(' | '));
  console.log('ogretici_arayuz: TAMAM');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
