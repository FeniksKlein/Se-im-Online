// Meclis Salonu arayüz testi (sahte RPC, gerçek görseller) — 29.12.2026
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/meclis_salonu_arayuz.js [ekran-klasoru]   (önce node gelistirici/build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist'), GOR = path.join(__dirname, '../../docs'), shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true }), hatalar = [];
  async function ac(gen, yuk, o = {}) {
    const ctx = await browser.newContext({ viewport: { width: gen, height: yuk }, deviceScaleFactor: o.dpr || 2, isMobile: gen < 700, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul', reducedMotion: o.az ? 'reduce' : 'no-preference' });
    await ctx.addInitScript(() => { const O = window.Image; window.Image = function () { const i = new O(); i.crossOrigin = 'anonymous'; return i; }; });   // piksel okuyabilmek için
    const page = await ctx.newPage(); page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname === 'feniksklein.github.io' && u.pathname.startsWith('/Se-im-Online/')) { const f = path.join(GOR, u.pathname.slice(14)); if (o.resimsiz || !fs.existsSync(f)) return r.fulfill({ status: 404, body: '' }); return r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: 'image/webp', headers: { 'access-control-allow-origin': '*' } }); }
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, u.pathname === '/' ? '/index.html' : u.pathname); if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.meclisSalonuAc === 'function' && typeof iskelet === 'function' && window.kanunEkrani && kanunEkrani._msl);
    await page.evaluate((o) => {
      window.calls = []; const now = Date.now(), iso = ms => new Date(now + ms).toISOString();
      const P = [['CYP', '#c62828', 132], ['MBP', '#ef8f00', 100], ['JÖN', '#1d4ed8', 62], ['MKP', '#7c3aed', 42], ['YSP', '#0f766e', 37], ['TEP', '#111827', 24], ['UMUT', '#22c55e', 24], ['DHAP', '#db2777', 14], ['HÜR', '#facc15', 14], ['DETP', '#0ea5e9', 11], ['TÜİP', '#7f1d1d', 27], [null, '#8E97B5', 49]].map(([k, r, n], i) => ({ id: k ? i + 1 : null, kisa: k || 'Bağımsız', ad: k || 'Bağımsız milletvekilleri', renk: r, n }));
      const AD = ['Selin Aydın', 'Kerem Yılmaz', 'Deniz Korkmaz', 'Mert Karaca', 'Elif Şahin', 'Ayşe Karadenizlioğlu Uzunsoyadlı', 'Baran Demir', 'Zeynep Kaya'], IL = ['İzmir', 'Ankara', 'Kahramanmaraş', 'Van', 'Aydın'];
      const V = []; let m = 1000; P.forEach(p => { for (let i = 0; i < p.n; i++) { m++; V.push({ m, k: 'v' + m, a: AD[m % 8], p: p.id, i: IL[m % 5] }); } });
      const H = { toplam: 600, partiler: P, vekiller: V };
      const rast = (() => { let s = 7; return () => (s = (s * 16807) % 2147483647) / 2147483647; })();
      const oylar = (n, f) => { const L = V.filter(v => !(o.izleyici ? 0 : v.m === 1040)).map(v => [rast(), v]).sort((a, b) => a[0] - b[0]).slice(0, n); return L.map(([, v]) => [v.m, f(v)]); };
      const parti = v => ({ 1: 'k', 2: 'r', 3: 'k', 4: rast() < .5 ? 'c' : 'k', 5: 'r', 6: 'k', 7: 'k' }[v.p] || (rast() < .5 ? 'k' : 'r'));
      window.OY = { 11: oylar(327, parti), 12: oylar(280, v => parti(v) === 'k' ? 'r' : 'k'), 21: oylar(330, parti), 22: oylar(300, v => parti(v) === 'k' ? 'r' : 'k') };
      window.K = [{ id: 11, baslik: 'Esnafa Kira Desteği ve Küçük İşletmelerin Korunması Hakkında Kanun Teklifi', durum: 'oylamada', suruyor: true, bit: iso(o.bit || 95 * 60e3), asama: 'ilk' }, { id: 13, baslik: 'Anayasa Değişikliği Teklifi', gizli: true, durum: 'oylamada', suruyor: true, bit: iso(5 * 3600e3), asama: 'ilk', kabul: 214, ret: 96, cekimser: 7, yeter: 360 },
        { id: 12, baslik: 'Belediye Personeli Kanun Teklifi', durum: 'oylamada', suruyor: true, bit: iso(9 * 3600e3), asama: 'ilk' }, { id: 21, baslik: 'Öğrenci Yurtlarının Artırılması Kanunu', durum: 'cb_onayinda', suruyor: false, bit: iso(-3600e3), asama: 'ilk' }, { id: 22, baslik: 'Kıyı Otelleri Vergisi Kanunu', durum: 'ret', suruyor: false, bit: iso(-9 * 3600e3), asama: 'ilk' }];
      if (o.bos) K.length = 0;
      window.BEN = { mk: o.izleyici ? null : 1040, baskan: !!o.baskan, oylar: {} };
      const say = () => K.forEach(k => { if (k.gizli) return; const s = { k: 0, r: 0, c: 0 }; OY[k.id].forEach(q => s[q[1]]++); k.kabul = s.k; k.ret = s.r; k.cekimser = s.c; k.yeter = Math.floor((s.k + s.r + s.c) / 2) + 1; k.gizli = false; });
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a }); if (window.KOPUK) throw new Error('Failed to fetch');
        if (ad === 'gk_salon_harita') return H;
        if (ad === 'meclis_salonu') { say(); const s = K.find(k => k.id === a.p_kanun) || K[0] || null, imza = s ? [s.id, s.durum, s.kabul, s.ret, s.cekimser].join('.') : ''; return JSON.parse(JSON.stringify({ liste: K, secili: s && s.id, imza, oy: s && !s.gizli && imza !== a.p_imza ? OY[s.id].map(q => q.join('')).join(',') : null, ben: BEN })); }
        if (ad === 'kanun_oy') { if (window.OYHATA) throw new Error('Bu teklif şu anda oylamada değil.'); const k = a.p_oy[0]; BEN.oylar[a.p_id] = k; if (OY[a.p_id]) { OY[a.p_id] = OY[a.p_id].filter(q => q[0] !== 1040); OY[a.p_id].push([1040, k]); } return {}; }
        if (ad === 'kanun_detay') return { id: a.p_id, tur: 'serbest', baslik: 'Teklif', durum: a.p_id === 21 ? 'cb_onayinda' : 'oylamada', metin: 'x', teklif_eden: 'x', teklif_at: iso(0), oylar: {}, grup: null, dolu: 536 };
        if (ad === 'meclis_rehber') return { partiler: [], bagimsiz: 0, toplam: 600, dolu: 536, cogunluk: 301, grup_esigi: 20, baskan: null, gecici: null, iller: [], sozluk: {} };
        if (ad === 'gk_durum') return { surum: 5, ayni: false, simdi: iso(0), bid: 3, salon: { vekil: 312, izleyici: 1840 }, yeni: [], ben: { vekil: true, mk: 1040, turler: [], tepkilerim: {}, kanun_oylarim: {} },
          genel: { simdi: iso(0), esik: { taban: 536, toplanti: 163, karar: 123, dolu: 536 }, b: { id: 3, no: 3, tur: 'olagan', durum: 'acik', plan_bas: iso(-31 * 60e3), bitis: iso(29 * 60e3), acilis: iso(-30 * 60e3), uzatma: 0, uzatma_azami: 2, yeter: 163, yoneten: { ad: 'Başkan', kad: 'b' }, baskan: null, gecici: null }, gundem: [], sira: [], sira_sayi: 0, yoklama: null, tepki: {}, gizlenen: [], sal: V.filter((_, i) => i % 5 < 3).map(v => v.m), gundem_disi: [], oneriler: [],
            kursu: { id: 9, tur: 'grup', tur_ad: 'Grup adına', kelime: 280, kullanilan: 120, verildi: iso(-100e3), bas: iso(-90e3), bit: iso(270e3), kisi: { ad: 'Ayşe K', kad: 'v1003', mk: 1003, kisa: 'CYP', renk: '#c62828' } }, oylama: null,
            kanunlar: K.length ? [{ id: 11, no: 12, baslik: 'Esnafa Kira Desteği', tur: 'serbest', durum: 'oylamada', bit: iso(40 * 60e3), kabul: 210, ret: 150, cekimser: 3, partiler: [], oy: Object.fromEntries(OY[11]) }] : [] } };
        if (ad === 'vergi_rehberi') return { tanitim: true }; if (ad === 'tbmm_ozet') return null; if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$/.test(ad)) return []; throw new Error('sahte: ' + ad);
      } };
      window.oyuncuKart = k => { window.KART = k; };
      D.durum = { profil: { id: 'x', il_id: 35, kad: 'v1040', parti: { id: 1, kisa: 'CYP', renk: '#c62828' }, makamlar: [{ tur: 'mv' }], cuzdan: { para: 1000 }, yetkiler: { liste: [] } }, takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 } }; D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    }, o);
    page.ctx = ctx; page.cek = async ad => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, ad + '.png') }); } };
    page.renk = (sel, x, y) => page.evaluate(([sel, x, y]) => { const c = document.querySelector(sel), d = c.getContext('2d').getImageData(Math.round(x * c.width), Math.round(y * c.height), 1, 1).data; return [...d]; }, [sel, x, y]);
    return page;
  }
  const ayir = c => c[1] > c[0] + 25 && c[1] > c[2] ? 'k' : c[0] > c[1] * 1.7 && c[0] > c[2] * 1.4 ? 'r' : '?';
  for (const [gen, yuk] of [[390, 844], [320, 640], [430, 932], [820, 1180]]) {
    const p = await ac(gen, yuk), et = m => gen + 'px · ' + m;
    await p.evaluate(() => meclisSalonuAc()); await p.waitForSelector('.msl-oyla'); await p.waitForTimeout(1900); await p.cek(gen + '_oylar');
    // yatay taşma yok, dokunma alanları yeterli
    assert.deepEqual(await p.evaluate(() => [...document.querySelectorAll('#mslEkran *')].filter(e => e.getBoundingClientRect().right > innerWidth + 1).map(e => e.className)), [], et('taşma'));
    assert.deepEqual(await p.evaluate(() => [...document.querySelectorAll('#mslEkran button')].filter(e => { const r = e.getBoundingClientRect(); return r.height < 44 || r.width < 44; }).map(e => e.className + e.textContent)), [], et('küçük düğme'));
    assert.ok(await p.$eval('.msl-oyla', e => e.getBoundingClientRect().bottom) < yuk + (gen === 320 ? 300 : 0), et('oy düğmeleri ilk ekranda'));
    // her koltuk resmin içinde ve kendi renginde
    const kd = await p.evaluate(() => { const K = SO_MECLIS_SALONU._koltuklar(), V = SO_MECLIS_SALONU._E.H.vekiller, m = Object.fromEntries(OY[11]); return { n: K.length, disari: K.filter(k => k.p.some(q => q[0] < 0 || q[0] > 1 || q[1] < 0 || q[1] > 1)).length, L: K.map((k, i) => ({ x: k.x, y: k.y, o: V[i] ? m[V[i].m] || '' : 'bos' })) }; });
    assert.equal(kd.n, 600, et('600 koltuk')); assert.equal(kd.disari, 0, et('resim dışında koltuk'));
    let dogru = 0, bak = 0; for (let i = 0; i < 600; i += 9) { const k = kd.L[i]; if (k.o === 'k' || k.o === 'r') { bak++; if (ayir(await p.renk('.msl-a', k.x, k.y)) === k.o) dogru++; } }
    assert.ok(dogru / bak > .93, et('koltuk renkleri ' + dogru + '/' + bak));
    // büyüteç: dokunulan koltuktaki kişi
    const kutu = await p.$eval('.msl-kare', e => { const r = e.getBoundingClientRect(); return [r.left, r.top, r.width, r.height]; }), git = i => p.mouse.move(kutu[0] + kd.L[i].x * kutu[2], kutu[1] + kd.L[i].y * kutu[3]);
    await git(200); await p.mouse.down(); await git(210); await git(320); await p.mouse.up(); await p.waitForTimeout(120);
    const bek = await p.evaluate(() => { const E = SO_MECLIS_SALONU._E, v = E.H.vekiller[E.s.sec]; if (!v) return { i: E.s.sec, a: 'YOK', k: JSON.stringify([E.s.w, E.s.h, E.s.kare.isConnected, E.s.W]) }; return { i: E.s.sec, a: v.a, k: v.k }; }); assert.ok(kd.L[bek.i] && Math.abs(kd.L[bek.i].x - kd.L[320].x) < .02 && Math.abs(kd.L[bek.i].y - kd.L[320].y) < .02, et('seçilen koltuk ' + JSON.stringify([bek, kutu, kd.L[320]]))); assert.match(await p.textContent('.msl-kisi'), new RegExp(bek.a), et('kişi adı')); await p.cek(gen + '_buyutec');
    await p.click('.msl-git'); assert.equal(await p.evaluate(() => KART), bek.k, et('kart'));
    // ön sıra ve kenar koltukları: büyüteç salonun içinde kalır
    for (const i of [0, 40, 299, 300, 599]) { await git(i); await p.mouse.down(); await p.mouse.up(); } assert.match(await p.textContent('.msl-kisi'), /Boş koltuk/, et('boş koltuk'));
    // parti görünümü ve tek partiyi parlatma
    await p.click('[data-msl-gor="parti"]'); await p.waitForTimeout(1500); await p.evaluate(() => SO_MECLIS_SALONU._E.s.secim(-1)); await p.cek(gen + '_partiler');
    await p.click('[data-msl-parti="2"]'); assert.equal(await p.$$eval('.msl-p.sonuk', l => l.length), 11, et('öteki partiler soluk')); await p.click('[data-msl-parti="2"]'); assert.equal(await p.$$eval('.msl-p.sonuk', l => l.length), 0);
    await p.click('[data-msl-gor="oy"]');
    // oy ver
    const once = await p.evaluate(() => K[0].kabul); await p.click('[data-msl-oy="k"]'); await p.waitForSelector('[data-msl-oy="k"].on'); await p.waitForTimeout(500); await p.cek(gen + '_oyum');
    assert.deepEqual(await p.evaluate(() => calls.filter(c => c.ad === 'kanun_oy').map(c => c.a)), [{ p_id: 11, p_oy: 'kabul' }], et('oy çağrısı')); assert.equal(await p.$eval('.msl-say b', e => +e.textContent), once + 1, et('sayı hemen artar')); assert.match(await p.textContent('.msl-kisi'), /Sen/, et('kendi koltuğum'));
    await p.click('[data-msl-oy="r"]'); await p.waitForSelector('[data-msl-oy="r"].on'); assert.equal(await p.$eval('.msl-say b', e => +e.textContent), once, et('oy değişince geri iner'));
    // gizli oylama: kimsenin oyu görünmez
    await p.click('[data-msl-sec="13"]'); await p.waitForFunction(() => /gizli/.test(document.querySelector('#mslKart').textContent)); await p.waitForTimeout(500);
    assert.equal(await p.$('[data-msl-gor]'), null, et('gizlide Oylar düğmesi yok')); assert.equal(await p.$('[data-msl-oynat]'), null, et('gizlide baştan izle yok')); await p.evaluate(() => SO_MECLIS_SALONU._E.s.secim(30)); assert.equal(await p.$('.msl-kisi .msl-oy'), null, et('gizlide oy yazmaz')); await p.click('[data-msl-oy="k"]'); await p.waitForSelector('[data-msl-oy="k"].on'); assert.equal(await p.$('.msl-kisi .msl-oy'), null, et('gizlide kendi oyu koltukta yazmaz')); await p.cek(gen + '_gizli');
    // sonuçlanan kanunu baştan izle → tokmak
    await p.click('[data-msl-sec="21"]'); await p.waitForSelector('[data-msl-oynat]'); assert.equal(await p.$('.msl-oyla'), null, et('bitende oy düğmesi yok')); await p.waitForTimeout(500); await p.click('[data-msl-oynat]'); await p.waitForTimeout(3000); await p.cek(gen + '_oynat'); await p.waitForSelector('.msl-karar.on', { timeout: 20000 }); await p.waitForTimeout(1400); assert.match(await p.textContent('.msl-karar'), /KABUL EDİLDİ/); await p.cek(gen + '_karar');
    if (shot) { await p.waitForTimeout(4800); await p.evaluate(() => document.querySelector('#mslParti').scrollIntoView()); await p.cek(gen + '_alt'); }
    await p.ctx.close();
  }
  { // canlı: yeni oy gelince kişi yazar; süre bitince sonuç kendiliğinden gelir; 10 sn aralık; gizli sekmede durur
    const p = await ac(390, 844, { bit: 16000 }); await p.evaluate(() => meclisSalonuAc(11)); await p.waitForSelector('.msl-oyla'); await p.waitForTimeout(1000);
    const n0 = await p.evaluate(() => calls.filter(c => c.ad === 'meclis_salonu').length); assert.equal(n0, 1);
    await p.evaluate(() => { const v = SO_MECLIS_SALONU._E.H.vekiller.find(v => v.p === 3 && !OY[11].some(q => q[0] === v.m)); OY[11].push([v.m, 'c']); window.YENI = v.a; });
    await p.waitForFunction(() => /az önce oy verdi/.test(document.querySelector('.msl-kisi').textContent), null, { timeout: 14000 }); assert.match(await p.textContent('.msl-kisi'), new RegExp(await p.evaluate(() => YENI))); await p.cek('390_yeni_oy');
    assert.equal(await p.evaluate(() => calls.filter(c => c.ad === 'meclis_salonu').length), 2, 'on saniyede bir sorar'); assert.ok(await p.evaluate(() => calls.filter(c => c.ad === 'meclis_salonu')[1].a.p_imza), 'imza gönderir');
    await p.evaluate(() => { K[0].durum = 'yururlukte'; K[0].suruyor = false; }); await p.waitForSelector('.msl-karar.on', { timeout: 14000 }); assert.equal(await p.$('.msl-oyla'), null); assert.match(await p.textContent('#mslKart'), /Kabul edildi/);
    // boşta çizim durur
    await p.waitForTimeout(5200); assert.equal(await p.evaluate(() => SO_MECLIS_SALONU._E.s.raf), 0, 'boşta çizim sürüyor');
    await p.evaluate(() => { iskelet('Başka', '<p>x</p>', {}); }); await p.waitForTimeout(1300); assert.equal(await p.evaluate(() => SO_MECLIS_SALONU._E.t), 0, 'ekrandan çıkınca sorgu durur'); await p.ctx.close();
  }
  { // izleyici, Meclis Başkanı, oylama yok, hata, kopukluk, resimsiz, hareketsiz
    let p = await ac(390, 844, { izleyici: true }); await p.evaluate(() => meclisSalonuAc()); await p.waitForSelector('.msl-kart'); await p.waitForTimeout(800); assert.equal(await p.$('.msl-oyla'), null); assert.equal(await p.$('[data-ben]'), null); await p.ctx.close();
    p = await ac(390, 844, { baskan: true }); await p.evaluate(() => meclisSalonuAc()); await p.waitForFunction(() => /Meclis Başkanı olarak/.test((document.querySelector('#mslKart') || {}).textContent || '')); assert.equal(await p.$('.msl-oyla'), null); await p.ctx.close();
    p = await ac(390, 844, { bos: true }); await p.evaluate(() => meclisSalonuAc()); await p.waitForFunction(() => /oylama yok/.test((document.querySelector('#mslKart') || {}).textContent || '')); await p.waitForTimeout(1700); await p.cek('390_bos'); await p.ctx.close();
    p = await ac(390, 844); await p.evaluate(() => { window.OYHATA = 1; meclisSalonuAc(); }); await p.waitForSelector('.msl-oyla'); await p.click('[data-msl-oy="k"]'); await p.waitForTimeout(700); assert.equal(await p.$('[data-msl-oy].on'), null, 'hatada oy işaretlenmez'); assert.equal(await p.$('[data-msl-oy]:disabled'), null); await p.ctx.close();
    p = await ac(390, 844); await p.evaluate(() => { window.KOPUK = 1; meclisSalonuAc(); }); await p.waitForSelector('[data-msl-yine]'); await p.evaluate(() => { window.KOPUK = 0; }); await p.click('[data-msl-yine]'); await p.waitForSelector('.msl-oyla'); await p.ctx.close();
    p = await ac(390, 844, { resimsiz: true }); await p.evaluate(() => meclisSalonuAc()); await p.waitForSelector('.msl-oyla'); assert.match(await p.textContent('#mslEkran'), /resmi yüklenemedi/); await p.click('[data-msl-oy="k"]'); await p.waitForSelector('[data-msl-oy="k"].on'); await p.cek('390_resimsiz');
    await p.evaluate(() => ekranAc(() => sohbetEkrani('meclis'))); await p.waitForSelector('#gkSalon .gk-svg circle.k'); await p.waitForTimeout(600); assert.ok(await p.isVisible('#gkSalon .gk-svg'), 'resim yoksa eski salon'); await p.ctx.close();
    p = await ac(390, 844, { az: true }); await p.evaluate(() => meclisSalonuAc()); await p.waitForSelector('.msl-oyla'); await p.waitForTimeout(500); await p.ctx.close();
  }
  for (const gen of [390, 320]) { // Genel Kurul'daki salon, Meclis sekmesi kapısı, kanun ekranı düğmesi, kapatma
    const p = await ac(gen, 844); await p.evaluate(() => ekranAc(() => sohbetEkrani('meclis'))); await p.waitForSelector('#gkSvgK.on .msl-kare'); await p.waitForTimeout(1900); assert.ok(!(await p.isVisible('#gkSalon .gk-svg'))); await p.cek(gen + '_gk');
    await p.evaluate(() => document.querySelector('#gkSvgK')._sahne.secim(2)); assert.match(await p.textContent('#gkSvgK .msl-kisi'), /Kürsüde/); await p.click('[data-gor="kanun"]'); await p.waitForTimeout(700); await p.cek(gen + '_gk_kanun'); assert.match(await p.textContent('#gkSvgK .msl-kisi'), /Kabul|Ret|Çekimser|Oy vermedi/);
    assert.deepEqual(await p.evaluate(() => [...document.querySelectorAll('.gk-sahne *')].filter(e => e.getBoundingClientRect().right > innerWidth + 1).map(e => e.className)), []);
    await p.evaluate(() => ekranAc(() => kanunEkrani(12))); await p.waitForSelector('#mslKanun'); await p.click('#mslKanun'); await p.waitForFunction(() => window.SO_MECLIS_SALONU._E.id === 12 && document.querySelector('.msl-oyla')); assert.match(await p.textContent('#mslKart'), /Belediye Personeli/);
    await p.evaluate(() => ekranAc(() => kanunEkrani(21))); await p.waitForFunction(() => /onay/i.test(document.querySelector('#icerik').textContent)); assert.equal(await p.$('#mslKanun'), null);
    // oyuncunun gerçek yolu: Meydan › Meclis binası › kapı
    await p.evaluate(() => sekmeAc('k_meclis')); await p.waitForSelector('[data-am-merkez="meclis"] .msl-kapi'); await p.waitForTimeout(700); await p.cek(gen + '_merkez'); assert.ok(await p.$eval('.msl-kapi', e => e.getBoundingClientRect().bottom) < 700, 'kapı ilk ekranda'); await p.click('.msl-kapi'); await p.waitForSelector('#mslEkran');
    await p.evaluate(async () => { iskelet('Meclis', await meclisHtml(), {}); }); await p.waitForSelector('.msl-kapi'); await p.waitForTimeout(400); await p.cek(gen + '_kapi'); await p.click('.msl-kapi'); await p.waitForSelector('#mslEkran');
    await p.evaluate(() => { UZAKTAN.durum = { rev: 1 }; UZAKTAN.modulAcik = k => k !== 'meclis_salonu'; }); assert.ok(!(await p.evaluate(() => meclisHtml())).includes('msl-kapi')); await p.evaluate(() => sekmeAc('k_meclis')); await p.waitForSelector('[data-am-merkez="meclis"]'); assert.equal(await p.$('.msl-kapi'), null, 'kapalıyken kapı yok'); await p.evaluate(() => ekranAc(() => sohbetEkrani('meclis'))); await p.waitForSelector('#gkSalon .gk-svg circle.k'); await p.waitForTimeout(500); assert.ok(await p.isVisible('#gkSalon .gk-svg'), 'kapalıyken eski salon'); await p.ctx.close();
  }
  await browser.close(); assert.deepEqual(hatalar, [], 'sayfa hatası'); console.log('TAMAM');
})().catch(e => { console.error('HATA', e); process.exit(1); });
