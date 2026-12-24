// Sandık ekranında ara seçim takvimi (sahte RPC; 390 ve 320 px) — 25.12.2026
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
        if (ad === 'ara_mv_durum') { if (ST.ara === 'hata') throw new Error('yok'); if (ST.ara === 'yavas') await new Promise(r => setTimeout(r, 9000));
          const z = { basvuru_bas: '2026-12-24T21:00:00Z', basvuru_bit: '2026-12-25T20:59:00Z', onsecim_bas: '2026-12-26T05:00:00Z', onsecim_bit: '2026-12-26T19:00:00Z', onsecim_sonuc: '2026-12-26T19:30:00Z', sira_bit: '2026-12-27T03:00:00Z', oy_bas: '2026-12-27T05:00:00Z', oy_bit: '2026-12-27T19:00:00Z', sonuc_at: '2026-12-27T19:30:00Z', goreve_bas: '2026-12-27T21:00:00Z' };
          if (ST.ara === 'plan') return { var: false, plan: z };
          if (ST.ara === 'basvuru') return { var: true, secim: Object.assign({ id: 1, asama: 'basvuru', kesin: false, baraj: 7 }, z), iller: [{ il_id: 34, ad: 'İstanbul', bos: 33, basvuru: 1, ucret: 0 }], toplam_bos: 33, ben: {}, plan: null };
          return { var: false, plan: null }; }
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
    const et = m => gen + 'px · ' + m;
    const ara = process.env.ARA_DURUM; await page.evaluate(a => { ST.ara = a; }, ara);
    const t0 = Date.now();
    await page.evaluate(() => sandikAc());
    await page.waitForSelector('#snKok .bolum-bas', { timeout: 8000 });
    const sure = Date.now() - t0, kart = await page.$('#snAraSecim');
    assert.match(await page.textContent('#snKok'), /Seçim takvimi/, et('takvim'));
    if (ara === 'plan' || ara === 'basvuru') {
      const m = await page.textContent('#snAraSecim');
      assert.match(m, /Parti ön seçimi/, et('ön seçim')); assert.match(m, /Ön seçim sonucu/, et('ön seçim sonucu')); assert.match(m, /Oylama/, et('oylama'));
      assert.match(m, ara === 'plan' ? /açılıyor/ : /1 ilde 33 boş sandalye/, et('açıklama'));
      const b = await page.$eval('#snAraSecim .sn-btn', e => e.getBoundingClientRect().height); assert.ok(b >= 48, et('düğme'));
      assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('#snAraSecim, #snAraSecim *')].filter(e => e.getBoundingClientRect().right > innerWidth + 1).map(e => e.className)), [], et('taşma'));
      if (shot) { fs.mkdirSync(shot, { recursive: true }); await (await page.$('#snAraSecim')).screenshot({ path: path.join(shot, ara + '-' + gen + '.png') }); }
      await page.$eval('#snAraSecim .sn-btn', e => e.click());
      await page.waitForFunction(() => !document.getElementById('snKok') && /ara seçim/i.test(document.getElementById('icerik').textContent));
    } else assert.equal(kart, null, et('kart yok'));
    if (ara === 'yavas') assert.ok(sure < 6000, et('beklemeden açıldı ' + sure));
    await page.close();
  }
  assert.deepEqual(hatalar, []); await browser.close(); console.log('TAMAM', process.env.ARA_DURUM);
})().catch(e => { console.error(e); process.exit(1); });
