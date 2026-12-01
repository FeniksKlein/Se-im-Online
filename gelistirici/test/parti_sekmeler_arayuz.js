// Parti sayfası sekmeleri arayüz testi (sahte RPC; 390 ve 320 px) — 01.12.2026
// Genel/Adaylar/Üyeler sekmeleri, üye araması, yenilemede sekmenin korunması, sonradan eklenen kartların doğru sekmede kalması, taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/parti_sekmeler_arayuz.js [ekran-klasoru]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true });
  const hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    // Sahte RPC'nin boş yanıtları başka kartlarda (kasa, teşkilat…) hata verir; yalnız bu modülün hatalarını say.
    page.on('pageerror', e => { if (/duzenle|sekmeAyarla|kartBul|psCss|ps-bar/.test(String(e.stack || e.message))) hatalar.push(gen + ': ' + e.message.slice(0, 300)); });
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.partiDetay === 'function' && window.partiDetay._ps && typeof iskelet === 'function');
    await page.evaluate(() => {
      const iso = (ms) => new Date(Date.now() + ms).toISOString();
      const uyeler = Array.from({ length: 60 }, (_, i) => ({ kad: 'uye' + i, il: i === 7 ? 'Kayseri' : 'İstanbul', makam: i === 3 ? 'mv' : '' }));
      uyeler[0].kad = 'genelbaskan';
      const p = { id: 1, kisa: 'CYP', ad: 'Cumhuriyet Yolu Partisi', renk: '#c62828', amblem: 'a_basak', sistem: true, uye: 60, vekil: 12, belediye: 3,
        uyesiyim: true, gb: 'genelbaskan', gby: [{ sira: 1, kad: 'uye1' }], uyeler };
      API = { rpc: async (ad, a) => {
        if (ad === 'parti_detay') return p;
        if (ad === 'parti_aday_kart') return { cb: { aday: 'uye5', aday_partisi: 'CYP', donem: 'Aralık' }, kesin_adaylar: [{ kad: 'uye9', il: 'Ankara', tur: 'mv_on' }], aday_adaylari: [], uye_mi: true, genel_baskan_mi: false };
        if (ad === 'bel_destek_durum') return { desteklerim: [], acik: false };
        if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: iso(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
        if (/liste|lar$|ler$|listesi|durumlari/.test(ad)) return [];
        return {};
      } };
      D.durum = { profil: { id: 'x', il_id: 34, kad: 'uye2', parti: { id: 1, kisa: 'CYP', renk: '#c62828' }, makamlar: [], cuzdan: { para: 1000, dolu: false }, yetkiler: { liste: [] } }, takvim: [], simdi: iso(0), okunmamis: { bildirim: 0, ozel: 0 } };
      D.yigin = [];
    });
    const et = (m) => gen + 'px · ' + m;
    const gorunur = (sel) => page.evaluate((s) => { const el = document.querySelector(s); return !!el && el.offsetParent !== null; }, sel);
    const tasma = () => page.evaluate(() => [...document.querySelectorAll('#icerik *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1 && getComputedStyle(el).position !== 'fixed'; }).map(el => el.className || el.tagName).slice(0, 5));
    const cek = async (ad) => { if (shot) { fs.mkdirSync(shot, { recursive: true }); await page.waitForTimeout(400); await page.screenshot({ path: path.join(shot, gen + '_' + ad + '.png') }); } };

    await page.evaluate(() => ekranAc(() => partiDetay(1)));
    await page.waitForSelector('.ps-bar');
    await page.waitForFunction(() => /Adaylarımız/.test(document.getElementById('psAday').textContent));
    assert.equal(await page.$$eval('.ps-bar button', b => b.map(x => x.textContent)).then(x => x.join('|')), 'Genel|Adaylar|Üyeler60', et('sekme adları + üye sayısı'));
    assert.equal(await page.getAttribute('#icerik', 'data-ps'), 'genel', et('varsayılan Genel'));
    assert.ok(!(await gorunur('#psUye')) && !(await gorunur('#psAday')), et('Genel\'de aday/üye gizli'));
    assert.match(await page.textContent('#icerik'), /Yönetim/, et('Genel içerik'));
    assert.deepEqual(await tasma(), [], et('genel taşma'));
    await cek('genel');

    await page.$eval('.ps-bar [data-ps="aday"]', b => b.click());
    assert.ok(await gorunur('#partiAdayKart'), et('aday kartı görünür'));
    assert.ok(!(await gorunur('#psUye')), et('üyeler gizli'));
    const yonetimGorunur = await page.evaluate(() => [...document.querySelectorAll('#icerik > .kart h2')].some(h => h.textContent === 'Yönetim' && h.offsetParent));
    assert.ok(!yonetimGorunur, et('Adaylar\'da Yönetim gizli'));
    assert.ok(await gorunur('.ps-bar') && await gorunur('#icerik > .ps-sabit.kart'), et('üst kart + çubuk sabit'));
    await cek('adaylar');

    await page.$eval('.ps-bar [data-ps="uye"]', b => b.click());
    assert.ok(await gorunur('#psUye .ps-ara'), et('arama kutusu'));
    assert.equal(await page.$$eval('#psUye .liste-satir', x => x.filter(e => e.offsetParent).length), 60, et('60 üye'));
    await page.fill('#psUye .ps-ara', 'kayseri');
    assert.equal(await page.$$eval('#psUye .liste-satir', x => x.filter(e => e.offsetParent).length), 1, et('il araması'));
    await page.fill('#psUye .ps-ara', 'zzz');
    assert.match(await page.textContent('#psUye'), /Aramana uyan üye yok/, et('boş arama'));
    await page.fill('#psUye .ps-ara', '');
    assert.deepEqual(await tasma(), [], et('üye taşma'));
    await cek('uyeler');

    // Sonradan eklenen kart Üyeler sekmesinde gizli kalmalı
    await page.evaluate(() => document.getElementById('icerik').insertAdjacentHTML('beforeend', '<div class="kart" id="geçKart"><h2>Sonradan</h2></div>'));
    assert.ok(!(await gorunur('#geçKart')), et('sonradan eklenen kart gizli'));

    // Yenilemede sekme korunur, başka partide Genel'e döner
    await page.evaluate(() => partiDetay(1));
    await page.waitForSelector('.ps-bar');
    assert.equal(await page.getAttribute('#icerik', 'data-ps'), 'uye', et('yenilemede sekme korunur'));
    await page.evaluate(() => partiDetay(2));
    await page.waitForSelector('.ps-bar');
    assert.equal(await page.getAttribute('#icerik', 'data-ps'), 'genel', et('başka parti Genel'));
    await page.close();
  }
  await browser.close();
  assert.deepEqual(hatalar, [], 'sayfa hatası yok');
  console.log('parti_sekmeler_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
