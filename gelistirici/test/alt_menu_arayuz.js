// 10.12.2026 · Alt Menü 2.0 arayüz testi (sahte RPC; 390, 320 ve 820 px).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/alt_menu_arayuz.js [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = path.join(__dirname, '../dist'), klasor = process.argv[2] || '/tmp/altmenu_ekran'; fs.mkdirSync(klasor, { recursive: true });
const kaynak = fs.readFileSync(path.join(__dirname, '../www/alt_menu.js'), 'utf8');
assert.ok(!/https?:\/\/|github\.io|feniksklein\./i.test(kaynak), 'alt_menu.js içinde web adresi var');
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined });
  const hatalar = [], rapor = [];
  for (const gen of [390, 320, 820]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: gen < 600, hasTouch: true, locale: 'tr-TR' });
    const sayfaHata = [];
    page.on('pageerror', e => sayfaHata.push(e.message.slice(0, 160)));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname));
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.SO_ALT_MENU && typeof iskelet === 'function' && typeof EKRAN === 'object' && EKRAN.k_medya, null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = (g) => new Date(Date.now() + g * 864e5).toISOString();
      API = { rpc: async (ad) => { if (ad === 'kanunlar') return [{ id: 7, baslik: 'Deneme Kanun Teklifi', durum: 'oylamada', oy_bas: s(-1), oy_bit: s(1), oy_verdim: false }]; if (ad === 'medya_vitrin') return { kursu_24s: 784, tv_kanal: 24, tv_canli: 1, tv_planli: 4, gazete: 11, kitap: 974, sn_isletme: 0, sn_vizyon: 0, sn_yapim: 0, mz_eser: 0, mz_sarkici: 0, mz_konser: 0 }; if (ad === 'fiyat_tarifesi') return { ben: { kidem: 12.5, statu: 1, statu_ad: 'Vatandaş', sonraki_ad: 'Saygın Vatandaş', sonraki_esik: 30, sirket: { hak: 1, kullanilan: 0 } }, statuler: [['Yeni Gelen', 0, [], 1, 0], ['Vatandaş', 10, ['Şirket ve dükkân kurmak', 'Gazete kurmak'], 1.12, 1], ['Saygın Vatandaş', 30, ['Parti kurma başvurusu'], 1.24, 2], ['Kanaat Önderi', 75, ['Banka kurmak'], 1.36, 3], ['Duayen', 150, [], 1.48, 5], ['Yaşayan Efsane', 300, [], 1.6, 8]].map((x, i) => ({ basamak: i, ad: x[0], esik: x[1], acilan: x[2], maas_carpan: x[3], sirket_hakki: x[4] })) }; if (ad === 'bakanlik_etkinlikleri') return { il_id: 6, liste: [{ id: 1, aktif: true, ad: 'Ulaşım çalıştayı', il: 'Ankara', il_id: 6, bakanlik: 'ulastirma', benim: true }] }; if (ad === 'durum') return { profil: D.durum.profil, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 3, ozel: 2, sohbet: 2 } }; if (/liste|lar$|ler$|larim$|lerim$|haklarim$/.test(ad)) return []; return {}; } };
      D.durum = { profil: { id: 'x', il_id: 6, kad: 'ben', parti: { id: 5, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' }, gb: true, makamlar: [{ tur: 'mv' }], cuzdan: { para: 1000, dolu: true }, olusturma: s(-10), yetkiler: { liste: [] }, yonetici: true }, takvim: [], simdi: s(0) };
      D.okunmamis = { bildirim: 3, ozel: 2, sohbet: 2 }; D.yigin = [];
      setInterval(() => { if (window.SO_KESINTISIZ) SO_KESINTISIZ.eylem = Date.now(); }, 50);
    });
    // Bir merkez açarak alt çubuğu kur
    await page.evaluate(() => sekmeAc('k_medya'));
    await page.waitForSelector('nav.am-nav .am-t');
    const nav = await page.evaluate(() => { const n = document.querySelector('nav.am-nav'), k = n.querySelector('.am-kay'); return { t: [...n.querySelectorAll('.am-t .am-a')].map(x => x.textContent), menu: !!n.querySelector('.pa-orta.am-menu'), sw: k.scrollWidth, cw: k.clientWidth, sohbet: !!document.getElementById('sohbetSekme'), dm: (document.getElementById('dmSayi') || {}).textContent, aktif: (n.querySelector('.am-t.aktif .am-a') || {}).textContent, navH: n.getBoundingClientRect().height }; });
    assert.equal(nav.t.length, 10); assert.ok(nav.menu, 'Menü düğmesi'); assert.ok(nav.sohbet); assert.equal(nav.aktif, 'Medya');
    if (gen === 820) assert.ok(nav.sw <= nav.cw + 1, 'tablette kaydırmasız sığmalı'); else assert.ok(nav.sw > nav.cw, 'telefonda kaydırılmalı');
    rapor.push(gen + ' nav ' + JSON.stringify(nav));
    // Yazılar kesilmemeli
    const kesik = await page.evaluate(() => [...document.querySelectorAll('nav.am-nav .am-a')].filter(x => x.scrollWidth > x.clientWidth + 1).map(x => x.textContent));
    if (kesik.length) hatalar.push(gen + ' kesik sekme adı: ' + kesik);
    // Sekme sırası, geçişlerde kaydırma korunuyor mu
    await page.evaluate(() => { document.querySelector('nav.am-nav .am-kay').scrollLeft = 120; });
    await page.waitForTimeout(80);
    await page.evaluate(() => document.querySelector('[data-am-sekme="toplum"]').click());
    await page.waitForSelector('[data-am-merkez="toplum"]');
    const sl = await page.evaluate(() => document.querySelector('nav.am-nav .am-kay').scrollLeft);
    if (gen !== 820 && sl < 60) hatalar.push(gen + ' kaydırma korunmadı ' + sl);
    // Her merkez: kart sayısı, taşma, ekran görüntüsü, kartları dene
    for (const k of ['devlet', 'meclis', 'parti', 'secim', 'medya', 'toplum', 'ben']) {
      await page.evaluate(k => sekmeAc('k_' + k), k);
      await page.waitForSelector('[data-am-merkez="' + k + '"]');
      await page.waitForTimeout(250);
      const bilgi = await page.evaluate(() => ({ h: document.querySelector('#app header h1').textContent, hub: !!document.querySelector('[data-am-merkez]'), kart: document.querySelectorAll('[data-am-kart]').length, tasma: [...document.querySelectorAll('#icerik *')].filter(el => { const r = el.getBoundingClientRect(); return r.width > 0 && r.right > innerWidth + 1; }).slice(0, 3).map(el => el.className), kucuk: [...document.querySelectorAll('[data-am-kart]')].filter(b => b.getBoundingClientRect().height < 40).length }));
      if (bilgi.tasma.length) hatalar.push(gen + ' ' + k + ' taşma ' + bilgi.tasma);
      if (bilgi.kucuk) hatalar.push(gen + ' ' + k + ' küçük kart ' + bilgi.kucuk);
      if (!bilgi.kart || !bilgi.hub) hatalar.push(gen + ' ' + k + ' merkez bozuldu ' + bilgi.h);
      rapor.push(gen + ' ' + k + ' ' + bilgi.kart + ' kart');
      if (gen !== 820 || k === 'medya') { await page.setViewportSize({ width: gen, height: 1700 }); await page.screenshot({ path: `${klasor}/${gen}_${k}.png` }); await page.setViewportSize({ width: gen, height: 844 }); }
      if (gen === 390) {
        const n = bilgi.kart;
        for (let i = 0; i < n; i++) {
          await page.evaluate(k => sekmeAc('k_' + k), k); await page.waitForSelector('[data-am-merkez="' + k + '"]');
          const once = sayfaHata.length;
          const ad = await page.evaluate(i => { const b = document.querySelectorAll('[data-am-kart]')[i]; const a = (b.querySelector('b') || b).textContent.trim(); b.click(); return a; }, i);
          await page.waitForTimeout(350);
          const son = await page.evaluate(() => ({ h: (document.querySelector('#app header h1') || {}).textContent, modal: !!document.getElementById('modal') || !!document.querySelector('.pa-cekmece'), sekme: D.sekme }));
          const yeniHata = sayfaHata.slice(once).filter(m => !/rpc|API|undefined \(reading|null|not iterable|is not a function|map|length|Cannot read/i.test(m));
          rapor.push('   ' + k + ' › ' + ad + ' → ' + (son.modal ? 'pencere' : son.h) + ' [' + son.sekme + ']');
          if (yeniHata.length) hatalar.push(k + ' › ' + ad + ' hata: ' + yeniHata.join(' | '));
          await page.evaluate(() => { try { modalKapat(); } catch (_) {} try { soPaMenuKapat(); } catch (_) {} });
        }
      }
    }
    // Arama süzgeci
    await page.evaluate(() => sekmeAc('k_medya')); await page.waitForSelector('#amAra');
    await page.fill('#amAra', 'karikatur');
    const gor = await page.evaluate(() => [...document.querySelectorAll('.am-k:not(.gizli) b')].map(b => b.textContent));
    assert.deepEqual(gor, ['Karikatür dergileri']);
    await page.fill('#amAra', 'qqqq'); assert.ok(await page.evaluate(() => document.getElementById('amYok').classList.contains('acik')));
    // Gündem / Sohbet / Ekonomi doğrudan açılır
    for (const [k, h] of [['ekonomi', 'Ekonomi'], ['sohbet', 'Sohbet'], ['gundem', 'Gündem']]) {
      await page.evaluate(k => document.querySelector('[data-am-sekme="' + k + '"]').click(), k);
      await page.waitForFunction(k => D.sekme === k, k); await page.waitForTimeout(400);
      const ak = await page.evaluate(() => (document.querySelector('nav.am-nav .am-t.aktif .am-a') || {}).textContent);
      if (ak !== (k === 'gundem' ? 'Gündem' : k === 'sohbet' ? 'Sohbet' : 'Ekonomi')) hatalar.push(gen + ' aktif sekme yanlış ' + k + ' ' + ak);
    }
    await page.evaluate(() => sekmeAc('ekonomi')); await page.waitForTimeout(1500);
    const eko = await page.evaluate(() => ({ ms: !!document.querySelector('#icerik .so-ms-kart'), nabiz: /Ekonominin nabzı/.test(document.getElementById('icerik').textContent), tasma: [...document.querySelectorAll('#icerik .so-ms-kart *')].filter(el => el.getBoundingClientRect().right > innerWidth + 1).length }));
    if (!eko.ms || eko.nabiz || eko.tasma) hatalar.push(gen + ' ekonomi Mobil Şube kartı: ' + JSON.stringify(eko));
    await page.screenshot({ path: `${klasor}/${gen}_ekonomi.png` });
    await page.evaluate(() => sekmeAc('gundem')); await page.waitForTimeout(500);
    await page.screenshot({ path: `${klasor}/${gen}_gundem_nav.png` });
    if (gen === 390) {
      await page.evaluate(() => sekmeAc('gundem')); await page.waitForTimeout(1500);
      const gd = await page.evaluate(() => ({ grid: !!document.querySelector('#icerik .so-kisa-grid'), hizli: !!document.querySelector('#icerik [data-pa-hizli]'), anket: !!document.getElementById('gAnketKart'), ideoloji: /Partilerin ideolojilerini/.test(document.getElementById('icerik').textContent), meclisOy: /teklif oyunu bekliyor|oyunu bekleyen/.test(document.getElementById('icerik').textContent), magaza: !!document.querySelector('#app>header .am-magaza'), sira: [...document.querySelector('#app>header').children].sort((a, b) => a.getBoundingClientRect().left - b.getBoundingClientRect().left).map(x => x.className || x.tagName).join(' | '), rozet: (document.querySelector('[data-am-sekme="meclis"] .sayi') || {}).textContent }));
      const gd2 = await page.evaluate(() => ({ hero: !!document.querySelector('#icerik .pa-hero'), sahne: !!document.querySelector('#icerik > .sahne'), arena: !!document.querySelector('#icerik .sa-gk:not(.sa-yargi)'), arti: !!document.querySelector('.ust .mg-arti'), kumbara: !!document.querySelector('#icerik .pa-kumbara') }));
      rapor.push('gündem2 ' + JSON.stringify(gd2));
      if (gd2.hero || gd2.sahne || gd2.arena || gd2.arti) hatalar.push('gündemde taşınması gerekenler kaldı: ' + JSON.stringify(gd2));
      rapor.push('gündem ' + JSON.stringify(gd));
      if (gd.grid || gd.hizli || !gd.anket || gd.ideoloji || gd.meclisOy || !gd.magaza) hatalar.push('gündem düzeni: ' + JSON.stringify(gd));
      if (!/h1.*am-magaza.*rh-soru/i.test(gd.sira.replace(/H1/, 'h1'))) hatalar.push('Mağaza ? solunda değil: ' + gd.sira);
      const gd3 = await page.evaluate(() => ({ etkinlik: !!document.getElementById('bmGundemSerit'), ogYon: !!document.getElementById('ogYonlen') }));
      if (gd3.etkinlik || gd3.ogYon) hatalar.push('Gündem\'de kalmaması gerekenler: ' + JSON.stringify(gd3));
      await page.setViewportSize({ width: 390, height: 2400 }); await page.screenshot({ path: `${klasor}/390_gundem_tam.png` }); await page.setViewportSize({ width: 390, height: 844 });
      await page.evaluate(() => sekmeAc('k_meclis')); await page.waitForTimeout(800);
      const mc = await page.evaluate(() => ({ canli: (document.getElementById('amCanli') || {}).textContent || '', rozet: (document.querySelector('[data-am-sekme="meclis"] .sayi') || {}).textContent }));
      rapor.push('meclis canlı ' + JSON.stringify(mc));
      if (!/Deneme Kanun Teklifi/.test(mc.canli)) hatalar.push('Meclis merkezinde bekleyen teklif yok');
      await page.screenshot({ path: `${klasor}/390_meclis_canli.png` });
      await page.evaluate(() => sekmeAc('k_ben')); await page.waitForTimeout(600);
      const hb = await page.evaluate(() => ({ hero: !!document.querySelector('#icerik [data-pa-hesap]'), og: !!document.getElementById('amOgYer') }));
      if (!hb.hero || !hb.og) hatalar.push('Hesabım üst kısmı: ' + JSON.stringify(hb));
      const st = await page.evaluate(() => (document.querySelector('#amStatuYer .am-st') || {}).textContent || '');
      if (!/12,5/.test(st) || !/Saygın Vatandaş/.test(st) || !/Banka kurmak/.test(st)) hatalar.push('Hesabım statü kartı eksik: ' + st.slice(0, 120));
      await page.setViewportSize({ width: 390, height: 1500 }); await page.screenshot({ path: `${klasor}/390_hesabim_ust.png` }); await page.setViewportSize({ width: 390, height: 844 });
      await page.evaluate(() => sekmeAc('k_devlet')); await page.waitForTimeout(800);
      if (!(await page.evaluate(() => !!document.querySelector('[data-am-merkez="devlet"] #bmGundemSerit')))) hatalar.push('Devlet merkezinde bakanlık etkinliği şeridi yok');
      await page.screenshot({ path: `${klasor}/390_devlet_ust.png` });
      await page.evaluate(() => sekmeAc('k_secim')); await page.waitForTimeout(600);
      if (!(await page.evaluate(() => !!document.querySelector('#amCanli .sahne')))) hatalar.push('Seçim merkezinde sıradaki seçim panosu yok');
      await page.setViewportSize({ width: 390, height: 1500 }); await page.screenshot({ path: `${klasor}/390_secim_ust.png` }); await page.setViewportSize({ width: 390, height: 844 });
    }
    // Menü düğmesi çekmeceyi açar
    // Medya vitrini: altı sektör eşit, canlı sayılar dolu
    await page.evaluate(() => { window.sinemaSektoruAcik = () => true; window.muzikSektoruAcik = () => true; sekmeAc('k_medya'); }); await page.waitForTimeout(700);
    const md = await page.evaluate(() => [...document.querySelectorAll('.am-vk')].map(b => b.querySelector('b').textContent + '=' + b.querySelector('.am-vk-t').textContent));
    rapor.push(gen + ' medya ' + JSON.stringify(md));
    if (md.length !== 6 || !/Sinema ve Dizi/.test(md.join()) || !/Müzik/.test(md.join()) || /Yükleniyor/.test(md.join())) hatalar.push(gen + ' medya vitrini: ' + JSON.stringify(md));
    if (gen !== 820) { await page.setViewportSize({ width: gen, height: 1500 }); await page.screenshot({ path: `${klasor}/${gen}_medya_vitrin.png` }); await page.setViewportSize({ width: gen, height: 844 }); }
    else await page.screenshot({ path: `${klasor}/${gen}_medya_vitrin.png`, fullPage: true });
    // Mobilde alt çubuk Hesabım'da biter; Menü üst çubukta
    const mn = await page.evaluate(() => { const r = (sel) => { const e = document.querySelector(sel); if (!e) return 0; const q = e.getBoundingClientRect(); return q.width; }; return { alt: r('nav.am-nav .am-menu'), ust: r('#app>header .am-ust-menu'), tasma: document.documentElement.scrollWidth - innerWidth }; });
    rapor.push(gen + ' menü ' + JSON.stringify(mn));
    if (gen < 760 && (mn.alt > 0 || !mn.ust)) hatalar.push(gen + ' mobil menü yeri: ' + JSON.stringify(mn));
    if (gen >= 760 && (!mn.alt || mn.ust > 0)) hatalar.push(gen + ' geniş ekran menü yeri: ' + JSON.stringify(mn));
    if (mn.tasma > 1) hatalar.push(gen + ' yatay taşma ' + mn.tasma);
    await page.evaluate((m) => document.querySelector(m ? '#app>header .am-ust-menu' : 'nav.am-nav .am-menu').click(), gen < 760);
    await page.waitForSelector('.pa-cekmece', { timeout: 4000 }).catch(() => hatalar.push(gen + ' Menü açılmadı'));
    await page.close();
  }
  await browser.close();
  console.log(rapor.join('\n'));
  if (hatalar.length) { console.error('SORUN:\n' + hatalar.join('\n')); process.exit(1); }
  console.log('alt_menu_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
