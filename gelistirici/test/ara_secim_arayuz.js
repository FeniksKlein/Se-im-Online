// Ara Seçim ekranı arayüz testi (sahte RPC; 390 ve 320 px) — 02.12.2026
// Gündem kartı, boş iller listesi ve il seçerek başvuru, geri çekme, genel başkan sıralama masası (yukarı/aşağı/çıkar/kaydet),
// kesin listeler, vekil ve engelli oyuncu görünümü, taşma ve sayfa hatası.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/ara_secim_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || undefined });
  const hatalar = [];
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
    await page.waitForFunction(() => typeof window.araSecimAc === 'function' && typeof iskelet === 'function' && typeof window.sandikGundemHtml === 'function');
    await page.evaluate(() => {
      window.calls = [];
      const now = Date.now(), iso = (ms) => new Date(now + ms).toISOString(), SA = 3600e3;
      const MBP = { id: 2, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', renk: '#ef8f00', amblem: 'a_hilal' };
      window.ST = { asama: 'basvuru', vekil: false, engel: null, parti: MBP, basvuru: null, gb: false, karar: {}, sira: { 20: [3, 4, 5] } };
      const iller = () => [['Afyonkarahisar', 3, 3], ['Ağrı', 4, 3], ['Denizli', 20, 4], ['İstanbul', 34, 5], ['Şanlıurfa', 63, 7], ['Kahramanmaraş Uzun İl Adı Denemesi', 46, 1]]
        .map(([ad, il_id, bos]) => ({ il_id, ad, bos, basvuru: il_id === 20 ? 3 : 0, ucret: ST.parti ? 0 : 15136 }));
      const basv = [{ id: 3, kad: 'MuratBaşkan', ad: 'Murat Öner', il_ad: 'Manisa', basvuru_at: iso(-5 * SA) }, { id: 4, kad: 'kültigin', ad: 'Kültigin Kopuz', il_ad: 'Kars', basvuru_at: iso(-4 * SA) },
        { id: 5, kad: 'cokuzunbirkullaniciadi_denemesi', ad: 'Abdurrahman Gazi Çok Uzun Soyadlıoğulları', il_ad: 'Afyonkarahisar', basvuru_at: iso(-3 * SA) }];
      const durum = () => {
        const a = ST.asama, kesin = ['kesin', 'oy', 'sayim', 'bitti'].includes(a);
        const t = { yakinda: [1, 21, 27, 33, 47], basvuru: [-2, 4, 10, 16, 30], sira: [-22, -2, 4, 10, 24], kesin: [-28, -8, -2, 4, 18], oy: [-34, -14, -8, -2, 12] }[a] || [-60, -40, -34, -28, -14];
        return { var: true,
          secim: { id: 113103, asama: a, kesin, basvuru_bas: iso(t[0] * SA), basvuru_bit: iso(t[1] * SA), sira_bit: iso(t[2] * SA), oy_bas: iso(t[3] * SA), oy_bit: iso(t[4] * SA), sonuc_at: iso((t[4] + .5) * SA), goreve_bas: iso((t[4] + 2) * SA), baraj: 7 },
          iller: iller(), toplam_bos: 23,
          ben: { il_id: 48, parti: ST.parti, vekil: ST.vekil, engel: ST.engel, oy_il: false, basvuru: ST.basvuru, teklifler: ST.gelen || [] },
          gb: ST.gb ? { parti: MBP, teklif: { acik: ['basvuru', 'onsecim', 'sira'].includes(a) && !!ST.tk, son: iso(9 * SA), liste: ST.tk || [] }, acik: a === 'sira', iller: [{ il_id: 20, ad: 'Denizli', bos: 4, karar: !!ST.karar[20],
            basvurular: basv.map(x => Object.assign({}, x, { sira: ST.karar[20] ? (ST.sira[20].indexOf(x.id) >= 0 ? ST.sira[20].indexOf(x.id) + 1 : null) : null }))
              .sort((x, y) => (x.sira == null) - (y.sira == null) || (x.sira || 0) - (y.sira || 0)) }] } : null,
          listeler: kesin ? [{ il_id: 20, ad: 'Denizli', sandalye: 4, partiler: [Object.assign({}, MBP, { liste: [{ sira: 1, kad: 'kültigin', ad: 'Kültigin Kopuz' }, { sira: 2, kad: 'MuratBaşkan', ad: 'Murat Öner' }] })], bagimsizlar: [{ kad: 'Berat_Bozkurt', ad: 'Berat Bozkurt' }] },
            { il_id: 3, ad: 'Afyonkarahisar', sandalye: 3, partiler: [], bagimsizlar: [] }] : null, sonuc: null };
      };
      API = { rpc: async (ad, a) => {
        calls.push({ ad, a });
        if (ad === 'ara_mv_durum') return durum();
        if (ad === 'ara_mv_basvur') { if (a.p_il === 34) throw new Error('Cüzdanında yeterli para yok (15.136 ₺ gerekli, cüzdanında 2.842 ₺ var).');
          ST.basvuru = { id: 9, il_id: a.p_il, il_ad: 'Denizli', parti: ST.parti, durum: 'aktif', neden: null, sira: null, basvuru_at: iso(0), ucret: 0, listede: false, liste_sira: null }; return durum(); }
        if (ad === 'ara_mv_teklif_adaylar') { if (a.p_ara) window.sonAra = a.p_ara; return [{ kad: 'uye1', ad: 'Abdurrahman Gazi Çok Uzun Soyadlıoğulları', il_ad: 'Kahramanmaraş', engel: null }, { kad: 'uye2', ad: 'Veli Kaya', il_ad: 'Kars', engel: 'Hesabın en az 3 günlük olmalı.' }].filter(x => !a.p_ara || x.ad.includes(a.p_ara)); }
        if (ad === 'ara_mv_teklif_et') { ST.tk.unshift({ id: 71, il_id: a.p_il, il_ad: 'Denizli', ad: 'Abdurrahman Gazi Çok Uzun Soyadlıoğulları', durum: 'bekliyor', zaman: iso(0) }); return durum(); }
        if (ad === 'ara_mv_teklif_geri') { ST.tk = ST.tk.filter(x => x.id !== a.p_id); return durum(); }
        if (ad === 'ara_mv_teklif_yanit') { ST.gelen = []; if (a.p_kabul) ST.basvuru = { id: 9, il_id: 20, il_ad: 'Denizli', parti: ST.parti, durum: 'aktif', on_disi: false, basvuru_at: iso(0) }; return durum(); }
        if (ad === 'ara_mv_geri_cek') { ST.basvuru = null; return durum(); }
        if (ad === 'ara_mv_sirala') { ST.karar[a.p_il] = true; ST.sira[a.p_il] = a.p_ids.slice(); return durum(); }
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
        if (ad === 'sandik_ozet') return { simdi: iso(0), liste: [] };
        if (['haberler', 'referandumlar', 'kanunlar', 'mitingler', 'miting_haklarim'].includes(ad)) return [];
        if (['ilk_adimlar', 'meclis', 'dernek_akis', 'meclis_baskanlik', 'ittifak_bilgi', 'kriz_merkezi'].includes(ad)) return null;
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 48, il_ad: 'Muğla', kad: 'Ben', parti: MBP, makamlar: [], cuzdan: { para: 1000, dolu: false }, yetkiler: { liste: [] }, hesap_engeli: null },
        takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, cb: null, cb_karar: null };
      D.yigin = []; D.sekme = 'gundem';
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); const m = document.getElementById('modal'); if (m && !m.querySelector('#evet')) m.remove(); }, 50);   // başka modüllerin bilgi pencereleri sınamayı kesmesin
    });
    const et = (m) => gen + 'px · ' + m;
    let no = 0;
    const cek = async (ad) => { if (!shot) return; fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(300);
      const h = await page.evaluate(() => { const i = document.getElementById('icerik'); return i ? i.scrollHeight : 0; });
      await page.setViewportSize({ width: gen, height: Math.min(6000, Math.max(640, h + 160)) });
      await page.screenshot({ path: path.join(shot, gen + '-' + String(++no).padStart(2, '0') + '-' + ad + '.png') });
      await page.setViewportSize({ width: gen, height: gen === 320 ? 640 : 844 }); };
    const tasma = async () => page.evaluate(() => [...document.querySelectorAll('#icerik #as-giris-yer *, #icerik .as-ust *, #icerik .as-il *, #icerik .as-sira *, #icerik .as-not, #modal *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).map(el => (el.className || el.tagName) + ':' + (el.textContent || '').slice(0, 30)));
    const ac = async () => { await page.evaluate(() => araSecimEkrani()); await page.waitForSelector('#icerik .as-ust'); };

    // 1) Gündem kartı
    await page.evaluate(() => gundemEkrani());
    await page.waitForSelector('#as-giris-yer .as-giris');
    assert.match(await page.textContent('#as-giris-yer'), /Milletvekili Ara Seçimi/, et('gündem kartı'));
    assert.match(await page.textContent('#as-giris-yer'), /23 boş sandalye/, et('gündem kartı sayısı'));
    assert.ok(await page.$('#icerik > .so-sandik-giris'), et('Sandık düğmesi yerinde'));
    assert.deepEqual(await tasma(), [], et('gündem taşma'));
    await cek('gundem');

    // 2) Başvuru: il listesi, onay, başvuru, geri çekme
    await page.click('#as-giris-yer .as-giris');
    await page.waitForSelector('#icerik .as-ust');
    assert.equal(await page.$$eval('#icerik .as-il', l => l.length), 6, et('il sayısı'));
    assert.equal(await page.$$eval('#icerik .as-il button', l => l.length), 6, et('başvur düğmeleri'));
    assert.match(await page.textContent('#icerik'), /Oturduğun il önemli değil/, et('ikamet notu'));
    assert.deepEqual(await tasma(), [], et('başvuru taşma'));
    await cek('basvuru');
    await page.locator('#icerik .as-il').nth(2).locator('button').click();   // Denizli
    await page.waitForSelector('#modal #evet');
    assert.match(await page.textContent('#modal'), /Denizli/, et('onay ili'));
    assert.match(await page.textContent('#modal'), /MBP/, et('onay partisi'));
    assert.deepEqual(await tasma(), [], et('onay taşma'));
    await cek('onay');
    await page.click('#modal #evet');
    await page.waitForFunction(() => /Başvurun alındı: Denizli/.test(document.getElementById('icerik').textContent));
    assert.equal(await page.$$eval('#icerik .as-il button', l => l.length), 0, et('başvurudan sonra düğme yok'));
    assert.deepEqual(await page.evaluate(() => calls.filter(c => c.ad === 'ara_mv_basvur').map(c => c.a)), [{ p_il: 20 }], et('başvuru çağrısı'));
    await cek('basvuru-alindi');
    await page.click('text=Başvuruyu geri çek'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForFunction(() => document.querySelectorAll('#icerik .as-il button').length === 6);
    // hata iletisi (yetersiz para)
    await page.locator('#icerik .as-il').nth(3).locator('button').click(); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForFunction(() => { const t = document.querySelector('.toast'); return t && /yeterli para yok/.test(t.textContent); });

    // 3) Bağımsız (partisiz) ve ücret
    await page.evaluate(() => { ST.parti = null; }); await ac();
    assert.match(await page.textContent('#icerik'), /bağımsız aday/, et('bağımsız notu'));
    assert.match(await page.textContent('#icerik .as-il'), /15\.136 ₺/, et('ücret'));
    assert.deepEqual(await tasma(), [], et('bağımsız taşma'));
    // 3b) Belediye başkanı başvururken görev kaybı uyarısı görür (Destek #3565)
    const uyariMetni = await page.evaluate(async () => {
      const eski = window.onayla, m = D.durum.profil.makamlar; let gelen = '';
      D.durum.profil.makamlar = [{ tur: 'bel', il_id: 33 }];
      onayla = window.onayla = async (b, x, d) => { gelen = x + '|' + d; return false; };
      try { await araSecimBasvur(20); } finally { onayla = window.onayla = eski; D.durum.profil.makamlar = m; }
      return gelen;
    });
    assert.match(uyariMetni, /belediye başkanlığın<\/b> sona erer/, et('görev kaybı uyarısı'));
    assert.match(uyariMetni, /Biliyorum, başvur/, et('uyarılı düğme'));
    // 4) Vekil ve engelli
    await page.evaluate(() => { ST.parti = { id: 2, kisa: 'MBP', ad: 'Milliyetçi Birlik Partisi', renk: '#ef8f00' }; ST.vekil = true; }); await ac();
    assert.match(await page.textContent('#icerik'), /Milletvekilisin; ara seçimde aday olamazsın/, et('vekil notu'));
    assert.equal(await page.$$eval('#icerik .as-il button', l => l.length), 0, et('vekile düğme yok'));
    await page.evaluate(() => { ST.vekil = false; ST.engel = 'Hesabın en az 3 günlük olmalı.'; }); await ac();
    assert.match(await page.textContent('#icerik'), /Hesabın en az 3 günlük olmalı/, et('engel notu'));
    assert.equal(await page.$$eval('#icerik .as-il button', l => l.length), 0, et('engelliye düğme yok'));
    await cek('engel');

    // 5) Genel başkan: başvuru sürerken yalnız görür
    await page.evaluate(() => { ST.engel = null; ST.vekil = true; ST.gb = true; }); await ac();
    assert.equal(await page.$$eval('#icerik .as-aday', l => l.length), 3, et('GB başvuruları görür'));
    assert.equal(await page.$$eval('#icerik .as-aday button', l => l.length), 0, et('süre açılmadan düğme yok'));
    // 6) Sıralama açık: 2. adayı başa al, 3.'yü çıkar, kaydet
    await page.evaluate(() => { ST.asama = 'sira'; }); await ac();
    assert.match(await page.textContent('#icerik'), /Sıralama açık/, et('sıralama notu'));
    assert.deepEqual(await tasma(), [], et('sıralama taşma'));
    await cek('siralama');
    await page.locator('#icerik .as-aday').nth(1).locator('button[aria-label="Yukarı"]').click();
    await page.waitForFunction(() => /Kültigin/.test(document.querySelector('#icerik .as-aday .o b').textContent));
    await page.locator('#icerik .as-aday').nth(2).locator('button.cik').click();
    await page.waitForSelector('#icerik .as-aday.disari');
    assert.deepEqual(await tasma(), [], et('sıralama değişince taşma'));
    await cek('siralama-degisti');
    await page.click('#icerik .as-sira button.btn');
    await page.waitForFunction(() => /sıralama kaydedildi/.test(document.getElementById('icerik').textContent));
    assert.deepEqual(await page.evaluate(() => calls.filter(c => c.ad === 'ara_mv_sirala').map(c => c.a)), [{ p_il: 20, p_ids: [4, 3] }], et('sıralama çağrısı'));
    assert.equal(await page.$$eval('#icerik .as-aday.disari', l => l.length), 1, et('çıkarılan aday ayrı görünür'));
    await page.click('#icerik .as-aday.disari button.cik');   // listeye geri al
    await page.waitForFunction(() => document.querySelectorAll('#icerik .as-aday.disari').length === 0);
    await cek('siralama-kayit');

    // 6b) Adaylık teklifi (25.12.2026): genel başkan gönderir / geri alır, üye kabul ya da reddeder
    await page.evaluate(() => { ST.tk = [{ id: 70, il_id: 3, il_ad: 'Afyonkarahisar', ad: 'Ret Eden', durum: 'ret', zaman: new Date().toISOString() }]; }); await ac();
    assert.equal(await page.isVisible('#as-tk-uye'), false, et('il seçilmeden üye listesi yok'));
    await page.selectOption('#as-tk-il', '20'); await page.waitForSelector('#as-tk-liste .as-aday');
    assert.equal(await page.$$eval('#as-tk-liste button', l => l.length), 1, et('engelli üyeye teklif düğmesi yok'));
    const tkTasma = () => page.evaluate(() => [...document.querySelectorAll('.as-tk *')].filter(el => { const q = el.getBoundingClientRect(); return q.width > 0 && q.right > innerWidth + 1; }).map(el => el.className || el.tagName));
    assert.deepEqual(await tkTasma(), [], et('teklif masası taşma'));
    await cek('teklif-masasi');
    await page.fill('#as-tk-ara', 'Abdur'); await page.waitForFunction(() => window.sonAra === 'Abdur' && document.querySelectorAll('#as-tk-liste .as-aday').length === 1);
    await page.click('#as-tk-liste button'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForFunction(() => /yanıt bekleniyor/.test(document.getElementById('icerik').textContent));
    assert.deepEqual(await page.evaluate(() => calls.filter(c => c.ad === 'ara_mv_teklif_et').map(c => c.a)), [{ p_il: 20, p_kad: 'uye1' }], et('teklif çağrısı'));
    await cek('teklif-gonderildi');
    await page.click('text=Geri al'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
    await page.waitForFunction(() => !/yanıt bekleniyor/.test(document.getElementById('icerik').textContent));
    const gelen = [{ id: 72, il_id: 20, il_ad: 'Denizli', parti: { id: 2, kisa: 'MBP', renk: '#ef8f00' }, gonderen: 'Furkan Uzunsoyadlıoğlu', unvan: 'Genel Başkan', son_tarih: new Date(Date.now() + 36e5).toISOString(), gorev: 'Uşak belediye başkanlığın' }];
    for (const kabul of [false, true]) {
      await page.evaluate((g) => { ST.gb = false; ST.vekil = false; ST.basvuru = null; ST.gelen = g; }, gelen); await ac();
      assert.match(await page.textContent('#icerik'), /Sana adaylık teklifi var.*Uşak belediye başkanlığın sona erer/s, et('gelen teklif'));
      assert.deepEqual(await tkTasma(), [], et('gelen teklif taşma'));
      if (kabul) { await cek('gelen-teklif'); await page.evaluate(() => gundemEkrani()); await page.waitForFunction(() => /adaylığı teklif edildi/.test((document.getElementById('as-giris-yer') || {}).textContent || '')); await ac(); }
      await page.click(kabul ? 'text=Kabul et, aday ol' : '.as-tk >> text=Reddet'); await page.waitForSelector('#modal #evet'); await page.click('#modal #evet');
      await page.waitForFunction(() => !/Sana adaylık teklifi var/.test(document.getElementById('icerik').textContent));
      assert.equal(/Başvurun alındı: Denizli/.test(await page.textContent('#icerik')), kabul, et('yanıt sonucu ' + kabul));
    }
    assert.deepEqual(await page.evaluate(() => calls.filter(c => c.ad === 'ara_mv_teklif_yanit').map(c => c.a)), [{ p_id: 72, p_kabul: false }, { p_id: 72, p_kabul: true }], et('yanıt çağrıları'));
    await page.evaluate(() => { ST.tk = null; ST.basvuru = null; ST.gelen = []; });

    // 7) Kesin listeler
    await page.evaluate(() => { ST.asama = 'kesin'; ST.gb = false; ST.vekil = false; }); await ac();
    assert.match(await page.textContent('#icerik'), /Kesinleşen aday listeleri/, et('kesin liste başlığı'));
    assert.match(await page.textContent('#icerik'), /1\. Kültigin Kopuz, 2\. Murat Öner/, et('liste sırası'));
    assert.match(await page.textContent('#icerik'), /Bu ilde aday çıkmadı/, et('adaysız il'));
    assert.equal(await page.$$eval('#icerik .as-il button', l => l.length), 0, et('kesinleşince başvuru yok'));
    assert.deepEqual(await tasma(), [], et('kesin taşma'));
    await cek('kesin');
    await page.evaluate(() => { ST.asama = 'oy'; }); await ac();
    assert.match(await page.textContent('#icerik'), /bu ara seçimde oy kullanmıyorsun/, et('oy ili değil notu'));
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası');
  console.log('ara_secim_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
