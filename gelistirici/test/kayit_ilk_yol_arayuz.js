// Kısa kayıt formu + yeni oyuncunun üç adımlık tek yolu (sahte RPC; 390 ve 320 px) — 01.01.2027
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/kayit_ilk_yol_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist'), shot = process.argv[2];
(async () => {
  if (shot) fs.mkdirSync(shot, { recursive: true });
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME_YOLU || (fs.existsSync('/usr/bin/google-chrome') ? '/usr/bin/google-chrome' : undefined) });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.REHBER && REHBER.yolAdimi && typeof profilOlusturEkrani === 'function' && window.SO_OGRETICI);
    await page.evaluate(() => { const a = document.getElementById('acilis'); if (a) a.remove(); });
    const et = m => gen + 'px · ' + m, resim = async ad => { if (shot) await page.screenshot({ path: path.join(shot, gen + '-' + ad + '.png') }); };
    const say = ad => page.evaluate(ad => calls.filter(c => c.ad === ad).length, ad);
    const tasma = () => page.evaluate(() => document.documentElement.scrollWidth - innerWidth);

    /* ---- A) KAYIT FORMU ---- */
    const form = k => page.evaluate(k => {
      window.calls = []; window.baslaSayi = 0; window.K = k; window.alinmis = k.alinmis || 0;
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        if (ad === 'harita') return VERI.iller.map(i => ({ id: i.id, mv: i.mv, oyuncu: i.id % 7 === 0 ? 1 : i.mv * 5 }));
        if (ad === 'kayit_durumum') return Object.assign({ gerekli: true, durum: 'beklemede', reddedilen_isimler: [] }, K.durum || {});
        if (ad === 'kayit_basvuru_gonder' && alinmis-- > 0) throw new Error('Bu kullanıcı adı alınmış.');
        return {}; } };
      window.oturumKaydet = async () => {}; window.sozlesmeKapisi = async () => true; window.basla = async () => { baslaSayi++; };
      window.Capacitor = { isNativePlatform: () => true, getPlatform: () => 'android', Plugins: { FirebaseMessaging: { checkPermissions: async () => ({ receive: K.izin || 'prompt' }), requestPermissions: async () => { calls.push({ ad: 'IZIN' }); return { receive: 'granted' }; }, getToken: async () => ({ token: 't'.repeat(40) }) } } };
      D.durum = { profil: null, kayit_durumu: (K.durum || {}).durum || 'beklemede' };
      return profilOlusturEkrani();
    }, k || {});
    await page.evaluate(() => localStorage.clear());
    await form({ alinmis: 2 });
    assert.equal(await page.locator('#app input:visible, #app select:visible').count(), 2, et('görünen alan sayısı 2'));
    assert.equal(await say('IZIN'), 0, et('form açılınca izin sorulmaz'));
    await resim('1-form-bos');
    await page.fill('#adsoyad', 'Ayşe Gülşen Çığır'); await page.locator('#adsoyad').blur();
    assert.equal(await page.locator('#kadYazi').innerText(), 'ayse_gulsen_cigir', et('öneri'));
    await page.waitForFunction(() => calls.some(c => c.ad === 'cihaz_kaydet'));
    assert.equal(await page.locator('#il option[value="35"]').last().innerText(), 'İzmir', et('sade il adı'));
    await page.selectOption('#il', '35'); await resim('2-form-dolu');
    assert.ok(await tasma() <= 0, et('form taşma'));
    await form({ alinmis: 2 });   // yarıda bırakıp dönen: taslak durur
    await page.waitForFunction(() => document.querySelector('#il').value === '35');
    assert.equal(await page.inputValue('#adsoyad'), 'Ayşe Gülşen Çığır', et('taslak'));
    await page.click('#tamam'); await page.waitForFunction(() => baslaSayi === 1);
    const g = await page.evaluate(() => calls.filter(c => c.ad === 'kayit_basvuru_gonder').map(c => c.a));
    assert.equal(g.length, 3, et('alınmış ad iki kez yeniden denenir'));
    assert.match(g[2].p_kad, /^[a-z0-9_]{3,20}$/, et('ad biçimi')); assert.equal(g[2].p_il, 35);
    assert.equal(await page.evaluate(() => localStorage.getItem('kayitTaslak')), null, et('taslak silinir'));
    await form({}); await page.fill('#adsoyad', 'Deniz Yeni'); await page.click('#kadAc'); await page.fill('#kad', 'Kaptan07'); await page.fill('#adsoyad', 'Deniz Yenice'); await page.selectOption('#il', '6'); await page.click('#tamam');
    await page.waitForFunction(() => baslaSayi === 1);
    assert.equal(await page.evaluate(() => calls.find(c => c.ad === 'kayit_basvuru_gonder').a.p_kad), 'Kaptan07', et('elle yazılan ad korunur'));
    await form({ durum: { durum: 'reddedildi', ret_neden: 'Ünlü adı.', kad: 'Eski_1', reddedilen_isimler: ['Ali Veli'] } });
    await page.waitForFunction(() => /Ünlü adı/.test(document.querySelector('#kayitRed').textContent));
    assert.ok(await page.locator('#kad').isVisible(), et('ret sonrası tam form')); assert.equal(await page.inputValue('#kad'), 'Eski_1');
    await form({ izin: 'granted' }); await page.waitForFunction(() => calls.some(c => c.ad === 'cihaz_kaydet'));

    /* ---- B) TEK YOL ---- */
    await page.evaluate(() => {
      localStorage.clear(); delete window.Capacitor; calls = []; const iso = ms => new Date(Date.now() + ms).toISOString();
      window.T = { sohbet: false, parti: false, ek_is: false }; window.reh = {};
      const ad = { maas: 'Maaşını topla', ek_is: 'Bir ek iş başlat', anket: 'Ankette tarafını söyle', parti: 'Partileri incele', sohbet: 'Sohbette bir selam yaz', kimlik: 'Portreni seç', oy: 'İlk oyunu kullan' };
      const profil = { id: 'x', il_id: 35, il_ad: 'İzmir', kad: 'deniz_yeni', ad_soyad: 'Deniz Yeni', parti: null, makamlar: [], cuzdan: { para: 20000, kidem: 0 }, yetkiler: { liste: [] }, olusturma: iso(-60e3), rehber: reh };
      API = { rpc: async (f, a) => { calls.push({ ad: f, a });
        if (f === 'durum') return { profil, takvim: [], simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (f === 'ilk_adimlar') return { yeni: true, otomatik: true, bitti: false, cekirdek_bitti: false, odul: 5000, odul_alindi: false, odul_hazir: false, donus: { gun: 1, gun2: 3000, gun3: 5000 }, rehber: Object.assign({}, reh), katilim: iso(-(window.yas || 60e3)), bitis: iso(13 * 864e5), metinler: [],
          adimlar: Object.keys(ad).map(k => ({ kod: k, ad: ad[k], neden: 'Nerede.', tamam: !!T[k], cekirdek: k !== 'parti' && k !== 'oy' })) };
        if (f === 'vergi_rehberi') return { tanitim: true };
        if (f === 'rehber_isaretle') { if (/^ipucu:/.test(a.p_anahtar)) reh.ipucu = (reh.ipucu || []).concat(a.p_anahtar.slice(6)); else reh[a.p_anahtar] = iso(0); return Object.assign({}, reh); }
        if (/liste|lar$|ler$|lerim$|larim$|durumlari/.test(f)) return []; if (f === 'parti_kimlikleri') return []; return {}; } };
      D.durum = { profil, takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 }, ulke: {} }; D.yigin = [];
      if (window.SO_KESINTISIZ) setInterval(() => { SO_KESINTISIZ.eylem = Date.now(); }, 50);
      sekmeAc('meydan');
    });
    await page.waitForSelector('#rhKatman .rh-yol', { timeout: 15000 });
    assert.equal(await page.locator('#rhKatman .rh-yol > div').count(), 3, et('üç adım'));
    await page.waitForTimeout(400); await resim('3-hosgeldin');
    const pano = await page.locator('#rhKatman .rh-pano').boundingBox(); assert.ok(pano.y >= 0 && pano.y + pano.height <= (gen === 320 ? 640 : 844), et('pano ekrana sığar'));
    await page.click('#rhKatman [data-rh="ileri"]');
    await page.waitForFunction(() => D.sekme === 'sohbet'); await page.waitForTimeout(2500);
    assert.equal(await page.evaluate(() => !!document.querySelector('#rhKatman') || !!document.querySelector('#ogIsik,.og-balon')), false, et('sohbette tur/ipucu açılmaz'));
    const bitir = async (kod, metin, ad) => { await page.evaluate(k => { T[k] = true; document.querySelectorAll('#rhKatman,#modal').forEach(x => x.remove()); D.yigin = []; sekmeAc('meydan'); }, kod); await page.waitForSelector('#rhKatman', { timeout: 15000 }).catch(async () => { throw new Error(et(ad + ' penceresi açılmadı: ') + await page.evaluate(() => JSON.stringify({ s: D.sekme, y: D.yigin.length, m: (document.getElementById('modal') || {}).innerText, n: REHBER.durum().adimlar.map(a => a.kod + a.tamam), a: REHBER.yolAdimi() }))); }); await page.waitForTimeout(400);
      const y = await page.locator('#rhKatman').innerText(); assert.match(y, metin, et(ad)); await resim(ad); };
    await bitir('sohbet', /1 \/ 3 tamam[\s\S]*Partileri incele/i, '4-siradaki');
    await page.click('#rhKatman [data-rh="ileri"]'); await page.waitForFunction(() => /parti/.test(D.sekme)); await page.waitForTimeout(1500);
    await bitir('parti', /2 \/ 3 tamam[\s\S]*İlk işini başlat/i, '5-son-adim');
    await page.click('#rhKatman [data-rh="atla"]');
    await page.evaluate(() => sekmeAc('devlet')); await page.waitForTimeout(4500);
    await bitir('ek_is', /Başlangıcı tamamladın[\s\S]*3\.000/, '6-bitti');
    assert.ok(await tasma() <= 0, et('taşma'));
    await page.click('#rhKatman [data-rh="atla"]');
    // Eski hesap (3 gün): yol açılmaz, sıralama yine bozulmaz
    assert.equal(await page.evaluate(() => { const v = REHBER.durum(); return REHBER.yolAdimi(Object.assign({}, v, { katilim: new Date(Date.now() - 3 * 864e5).toISOString(), adimlar: v.adimlar.map(a => Object.assign({}, a, { tamam: false })) })); }), null, et('eski hesapta yol yok'));
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join(' | '));
  console.log('kayit_ilk_yol_arayuz: TAMAM');
})().catch(e => { console.error('HATA:', e.message); process.exit(1); });
