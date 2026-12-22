// Kullanım: node gelistirici/build/derle.js && node gelistirici/test/genel_baskanlik_gezinti.js  (Playwright + Chrome gerekir; görüntüler ./shots klasörüne yazılır)
// Tam derlenmiş oyunda (dist/index.html) Makam ekranlarını örnek veriyle açar, ekran görüntüsü alır, hataları toplar.
const { chromium } = require(process.env.PLAYWRIGHT_YOLU || 'playwright');
const path = require('path'), fs = require('fs');
const kok = path.join(__dirname, '..');
(async () => {
  fs.mkdirSync('shots', { recursive: true });
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || '/usr/bin/google-chrome', args: ['--no-sandbox'] });
  const hatalar = [];
  async function oturum(rol, adimlar) {
    const c = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    const s = await c.newPage();
    s.on('pageerror', e => hatalar.push(rol + ' sayfa: ' + e.message));
    s.on('console', m => { if (m.type() === 'error' && !/net::|Failed to load|supabase|ERR_/.test(m.text())) hatalar.push(rol + ' konsol: ' + m.text().slice(0, 200)); });
    await s.route(/^https?:/, r => r.abort());
    await s.goto('file://' + path.join(kok, 'dist/index.html'));
    await s.waitForTimeout(800);
    await s.addScriptTag({ path: path.join(kok, 'test/genel_baskanlik_ornek_veri.js') });
    await s.evaluate((rol) => {
      const O = window.GBM_ORNEK, ad = O.ben[rol] || O.ben.uye;
      API = { rpc: O.rpc(rol) };
      D.durum = { profil: { kad: 'ornek', ad_soyad: ad, parti: O.parti, gb: rol === 'gb', gby: /^gby/.test(rol), makamlar: [], cuzdan: { para: 125000 }, il: { id: 34, ad: 'İstanbul' }, yetkiler: {} }, takvim: [] };
      D.sekme = 'parti'; D.yigin = [];
    }, rol);
    await s.evaluate(() => window.gbmYokla());
    for (const [ad, fn, bekle] of adimlar) {
      await s.evaluate(() => { ['pointerdown','touchstart','click'].forEach(t => document.body.dispatchEvent(new Event(t, {bubbles:true}))); });
      try { await s.evaluate(fn); } catch (e) { hatalar.push(rol + ' ' + ad + ': ' + e.message.slice(0, 200)); }
      await s.waitForTimeout(bekle || 500);
      await s.screenshot({ path: `shots/${rol}_${ad}.png`, fullPage: false });
      // tam sayfa: içerik kaydırmalı olduğu için içeriğin tamamını da al
      const yuk = await s.evaluate(() => { const i = document.getElementById('icerik'); return i ? i.scrollHeight : 0; });
      if (yuk > 900) { await s.setViewportSize({ width: 390, height: Math.min(yuk + 160, 5200) }); await s.waitForTimeout(150); await s.screenshot({ path: `shots/${rol}_${ad}_tam.png` }); await s.setViewportSize({ width: 390, height: 844 }); }
      const tasma = await s.evaluate(() => { const i = document.querySelector('.gbm'); if (!i) return null; const g = i.getBoundingClientRect().width; return [...i.querySelectorAll('*')].filter(e => e.getBoundingClientRect().right > g + 18 && !e.closest('.gbm-hap,.gbm-dizin,.gbm-antet,.gbm-sabit')).slice(0, 3).map(e => e.className + ':' + Math.round(e.getBoundingClientRect().right)); });
      if (tasma && tasma.length) hatalar.push(rol + ' ' + ad + ' taşma: ' + tasma.join(' | '));
    }
    await c.close();
  }
  await oturum('gb', [
    ['makam', () => gbmAc(), 700],
    ['kadro', () => gbmKadroAc({}), 800],
    ['cv', () => gbmCvAc('onur_sahin'), 700],
    ['kurmay', () => { D.yigin = []; gbmKurmayAc(); }, 800],
    ['gorev', () => document.querySelector('[data-gbm^="gorev:"]').click(), 600],
    ['teskilat', () => { modalKapat(); D.yigin = []; gbmMasaAc('teskilat'); }, 800],
    ['ilata', () => document.querySelector('[data-gbm^="ilata:"]').click(), 900],
    ['ilata_cv', () => document.querySelector('#gbmKadroListe [data-gbm^="cv:"]').click(), 800],
    ['aday', () => { D.yigin = []; gbmMasaAc('aday'); }, 800],
    ['tanitim', () => { D.yigin = []; gbmMasaAc('tanitim'); }, 900],
    ['mali', () => { D.yigin = []; gbmMasaAc('mali'); }, 800],
    ['disiplin', () => { D.yigin = []; gbmDisiplinAc(); }, 800],
    ['tuzuk', () => { D.yigin = []; ekranAc(() => partiTuzukEkrani(7)); }, 800],
    ['taslak', () => document.querySelector('[data-gbm="taslak:orta"]').click(), 500],
  ]);
  await oturum('gby_tanitim', [['makam', () => gbmAc(), 700], ['tuzuk', () => { D.yigin = []; ekranAc(() => partiTuzukEkrani(7)); }, 800]]);
  await oturum('kurul', [['makam', () => gbmAc(), 700], ['disiplin', () => { D.yigin = []; gbmDisiplinAc(); }, 800]]);
  await oturum('uye', [['makam', () => gbmAc(), 700]]);
  // 22.12.2026 (#3275): her yardımcı sıfatında Makam ve kendi masası açılmalı, "Yükleniyor"da kalmamalı
  for (const [sifat, masa] of [['Teşkilattan', 'teskilat'], ['Seçim İşlerinden', 'aday'], ['Yerel Yönetimlerden', 'yerel'], ['Tanıtım ve Medyadan', 'tanitim'], ['Mali İşlerden', 'mali'], ['Siyasi ve Hukuki İşlerden', 'hukuk'], ['Halkla İlişkilerden', 'halkla'], ['Dış İlişkilerden', 'dis'], ['Ekonomi Politikalarından', 'halkla'], ['Sosyal Politikalardan', 'halkla'], ['', '']]) {
    const c = await b.newContext({ viewport: { width: 390, height: 844 }, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' }), s = await c.newPage(), rol = 'gby:' + (sifat ? sifat + ' Sorumlu' : '');
    s.on('pageerror', e => hatalar.push(rol + ' sayfa: ' + e.message));
    await s.route(/^https?:/, r => r.abort());
    await s.goto('file://' + path.join(kok, 'dist/index.html')); await s.waitForTimeout(600);
    await s.addScriptTag({ path: path.join(kok, 'test/genel_baskanlik_ornek_veri.js') });
    await s.evaluate((rol) => { const O = window.GBM_ORNEK; API = { rpc: O.rpc(rol) }; D.durum = { profil: { kad: 'ornek', ad_soyad: 'Örnek', parti: O.parti, gby: true, makamlar: [], cuzdan: { para: 1 }, il: { id: 34, ad: 'İstanbul' }, yetkiler: {} }, takvim: [] }; D.sekme = 'parti'; D.yigin = []; gbmAc(); }, rol);
    await s.waitForTimeout(500);
    if (!(await s.$('.gbm .gbm-masalar'))) { hatalar.push(rol + ': Makam açılmadı'); await c.close(); continue; }
    if (masa === 'hukuk') await s.screenshot({ path: 'shots/hukuk_makam.png' });
    if (masa) { const t = await s.$('[data-gbm="masa:' + masa + '"]'); if (!t) hatalar.push(rol + ': kendi masası yok'); else { await t.click(); await s.waitForTimeout(500); if (masa === 'hukuk') await s.screenshot({ path: 'shots/hukuk_masa.png' }); if (!(await s.$('.gbm .gbm-antet'))) hatalar.push(rol + ': masa açılmadı'); } }
    await c.close();
  }
  await b.close();
  console.log(hatalar.length ? 'HATALAR:\n' + hatalar.join('\n') : 'hata yok');
  console.log(fs.readdirSync('shots').length + ' görüntü');
})();
