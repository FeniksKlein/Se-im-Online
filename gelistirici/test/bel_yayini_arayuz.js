// Belediye seçimi canlı sayım yayını görünüm testi (10.12.2026). Sahte sunucu, ağ yok.
// node gelistirici/build/derle.js && NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/bel_yayini_arayuz.js [ekran_klasörü]
// Veri: yerel veritabanında zz_20261210_belediye_canli_sayim.sql ile üretilmiş gerçek secim_yayini / secim_yayini_tekrar yanıtları
// (veri_bel_yayini.json: 80 il, 240 aday, 167 sandık, 671 oy; sayım öncesi → sayım → tamamı açıldı → resmî sonuç).
// Denetlenenler: Gündem kartı ve üst bant, Sandık dışı yönlendirme, parti tablosu (il sayısı), ÖNDE, en çekişmeli iller,
// harita ve il seçici, il kartı (adaylar, oy almayan aday, BAŞKAN SEÇİLDİ), resmî sonuç kartı, yeniden izleme,
// gece kaydı olmayan seçimde eski ekran, eski sunucuda eski ekran; 390/320 px taşma; sayfa hatası.
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist');
const YEDEK = path.join(__dirname, '../../docs');
const shot = process.argv[2] || null;
const VERI = JSON.parse(fs.readFileSync(path.join(__dirname, 'veri_bel_yayini.json'), 'utf8'));

(async () => {
  const browser = await chromium.launch({ headless: true });
  for (const W of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: W, height: 844 }, isMobile: true, deviceScaleFactor: 2, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
    const hatalar = []; page.on('pageerror', e => hatalar.push(e.message));
    await page.route('**/*', r => {
      const u = new URL(r.request().url());
      if (u.hostname !== 'oyun.test') return r.abort();
      const ad = decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname);
      let f = path.join(KOK, ad); if (!fs.existsSync(f)) f = path.join(YEDEK, ad);
      if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.js') ? 'text/javascript' : f.endsWith('.html') ? 'text/html' : 'application/octet-stream' });
    });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => window.SO_SECIM_YAYINI_V1 && typeof iskelet === 'function' && window.SO_YAYIN);
    await page.waitForTimeout(400);
    await page.evaluate((V) => {
      const T = window.T = { adim: 0, eskiSunucu: false, geceYok: false, calls: [] };
      const BEL = 103;
      const sahte = (ad, a) => {
        if (ad === 'secim_yayini') {
          if (T.eskiSunucu) throw new Error('Seçim bulunamadı.');
          const v = JSON.parse(JSON.stringify(V.adim[T.adim]));
          if (T.geceYok) { const y = v.yarislar[0]; Object.assign(y, { durum: 'kesin', toplam_sandik: 0, acilan_sandik: 0, iller: [], son: [], baslangic: null, sure_sn: null, kesin_sonuc: { toplam: 5, kazananlar: [] } }); }
          return v;
        }
        if (ad === 'secim_yayini_tekrar') return V.tekrar;
        if (ad === 'secim_gecesi_aktif') return [];
        if (ad === 'secim_gecesi_aktif_bel') return [{ secim_id: BEL, tur: 'bel', mod: 'canli', yuzde: 63.5, onde: 'MHP2 20 ilde önde', acilan_sandik: 106, toplam_sandik: 167, acilan_oy: 400, toplam_oy: 671 }];
        if (ad === 'secim_detay') return { id: a.p_secim, tur: 'bel', asama: 'bitti', benim_il: 34, oy_bas: new Date(Date.now() - 20 * 3600e3).toISOString(), oy_bit: new Date(Date.now() - 6 * 3600e3).toISOString(),
          sonuc_at: new Date(Date.now() - 5 * 3600e3).toISOString(), goreve_bas: null, katilim: 671, secenekler: [{ kad: 'oyuncu1', kisa: 'CYP', renk: '#E30A17', oy: 7 }, { kad: 'oyuncu2', kisa: 'YDP', renk: '#2E7D32', oy: 3 }],
          sonuc: { katilim: 671, kazananlar: [{ kad: 'oyuncu1', kisa: 'CYP', renk: '#E30A17', il_id: 34, oy: 7 }] } };
        if (ad === 'portreler' || ad === 'kimlikler') return [];
        return null;
      };
      API = { rpc: async (ad, args) => { T.calls.push({ ad, args }); const v = sahte(ad, args || {}); return v == null ? v : JSON.parse(JSON.stringify(v)); } };
      D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', il_id: 34, kad: 'ArvenTora', parti: { id: 1, kisa: 'CYP', renk: '#E30A17' }, makamlar: [], cuzdan: { para: 1000 } }, okunmamis: {},
        takvim: [{ id: BEL, tur: 'bel', asama: 'sayim', oy_bit: new Date(Date.now() - 600e3).toISOString(), sonuc_at: new Date(Date.now() + 1200e3).toISOString(), katilim: 671 }] };
      D.sekme = 'gundem'; D.yigin = [];
      window.BEL = BEL;
    }, VERI);

    const durum = () => page.evaluate(() => ({
      metin: document.getElementById('icerik')?.innerText || '',
      yatay: document.documentElement.scrollWidth > window.innerWidth + 1 || [...document.querySelectorAll('#yayinKok *')].some(el => {
        const r = el.getBoundingClientRect(); return r.width && r.right > window.innerWidth + 1 && !el.closest('.yy-kayan-ic, .yy-konfeti') && getComputedStyle(el).position !== 'fixed'; })
    }));
    const tasan = () => page.evaluate(() => [...document.querySelectorAll('#yayinKok *')].filter(el => { const r = el.getBoundingClientRect(); return r.width && r.right > window.innerWidth + 1 && !el.closest('.yy-kayan-ic, .yy-konfeti') && getComputedStyle(el).position !== 'fixed'; }).slice(0, 4).map(el => el.className + ' | ' + (el.textContent || '').slice(0, 60)));
    const tamFoto = async (ad) => {
      if (!shot) return;
      fs.mkdirSync(shot, { recursive: true });
      const h = await page.evaluate(() => { const ic = document.getElementById('icerik'); return ic ? ic.scrollHeight + 160 : 844; });
      await page.setViewportSize({ width: W, height: Math.min(7000, Math.max(844, h)) }); await page.waitForTimeout(250);
      await page.screenshot({ path: path.join(shot, `${ad}_${W}.png`) });
      await page.setViewportSize({ width: W, height: 844 });
    };
    const adimlar = [];
    const adimGit = async (n) => { await page.evaluate((n) => { T.adim = n; return SO_YAYIN.yenile(); }, n); await page.waitForTimeout(1200); };
    const temiz = async (ad) => { const d = await durum(); assert.equal(d.yatay, false, `${W}px ${ad}: yatay taşma ${JSON.stringify(await tasan())}`); assert.deepEqual(hatalar, [], `${W}px ${ad}: sayfa hatası`); return d; };

    // 1) Gündem kartı + üst bant (belediye ayrı uçtan gelir)
    const g = await page.evaluate(async () => {
      const ek = await gundemEkVeri(async (ad, p, v) => { const r = await API.rpc(ad, p); return r == null ? v : r; });
      return { kart: olayKarti(D.durum.takvim[0]), ust: gundemEkUst(ek), uclar: T.calls.map(c => c.ad) };
    });
    assert.ok(g.uclar.includes('secim_gecesi_aktif_bel'), 'belediye ucu çağrılmalı');
    assert.match(g.kart, /Canlı sayım/); assert.match(g.kart, /MHP2 20 ilde önde/); assert.ok(!/Önde: MHP2/.test(g.kart), 'belediyede "Önde:" öneki olmamalı');
    assert.match(g.ust, /Belediye/); assert.ok(!/Cumhurbaşkanlığı/.test(g.ust), 'belediye Cumhurbaşkanlığı diye görünmemeli');
    adimlar.push('gündem kartı ve üst bant');

    // 2) Sayım öncesi
    await page.evaluate(() => ekranAc(() => secimEkrani(BEL))); await page.waitForSelector('#yayinKok'); await page.waitForTimeout(600);
    let d = await temiz('sayım öncesi');
    assert.ok(d.metin.toLocaleLowerCase('tr-TR').includes('belediye başkanlığı seçimleri')); assert.match(d.metin, /Sandıklar kapandı, oylar sayılıyor/); assert.match(d.metin, /Sandıklar sayım başlayınca burada açılır/);
    await tamFoto('bel_1_once'); adimlar.push('sayım öncesi');

    // 3) Sayım ilerliyor
    for (const n of [1, 2, 3, 4, 5]) await adimGit(n);
    d = await temiz('sayım');
    assert.match(d.metin, /Partiler/); assert.match(d.metin, /Önde olduğu il sayısı/); assert.match(d.metin, /\d+ il\b/); assert.match(d.metin, /ÖNDE/);
    assert.match(d.metin, /En çekişmeli iller/); assert.match(d.metin, /İl seç/); assert.match(d.metin, /SENİN İLİN/); assert.match(d.metin, /İstanbul/);
    assert.ok(!/ikinci tur|%50|baraj/i.test(d.metin), 'belediyede CB/MV metinleri olmamalı: ' + (d.metin.match(/.{0,40}(ikinci tur|%50|baraj).{0,40}/i) || [''])[0]);
    const s3 = await page.evaluate(() => ({ satir: document.querySelectorAll('#yyListe .yy-satir').length, lider: document.querySelector('#yyListe .yy-satir.lider .ad')?.textContent,
      ilk: document.querySelector('#yyListe .yy-satir .yy-pay b')?.textContent, secici: document.querySelectorAll('#yyIlSec option').length, ilAday: document.querySelectorAll('#yyIl .yy-mini').length,
      boyali: [...document.querySelectorAll('#yyHarita path')].filter(p => !['#1A2347', '#34416F'].includes(p.getAttribute('fill'))).length, yorum: document.querySelector('#yyYorum p')?.textContent,
      lejant: document.getElementById('yyLejant').innerText, cekisme: document.querySelectorAll('.yy-cekisme .yy-ilsatir').length, yaziBoyu: getComputedStyle(document.getElementById('yyIlSec')).fontSize }));
    assert.ok(s3.satir >= 5 && s3.satir <= 7, 'parti satırı: ' + s3.satir); assert.match(s3.ilk, /^\d+ il$/); assert.equal(s3.secici, 81, 'il seçicide oy almayan il de olmalı');
    assert.ok(s3.ilAday >= 2, 'il kartında adaylar'); assert.ok(s3.boyali > 20, 'harita boyanmalı: ' + s3.boyali); assert.ok(s3.cekisme >= 1 && s3.cekisme <= 5); assert.equal(s3.yaziBoyu, '16px');
    assert.match(s3.lejant, /(CYP|EÖP|MHP2|YDP|DTP|Bağımsız) önde/);
    await tamFoto('bel_2_sayim'); adimlar.push(`sayım: parti tablosu (${s3.lider || 'eşit'} · ${s3.ilk}), çekişmeli iller, harita, il kartı · ${s3.yorum}`);

    // 4) İl seçici: oy kullanılmayan il (81) ve tek adaylı il (80)
    await page.selectOption('#yyIlSec', '81'); await page.waitForTimeout(200);
    d = await temiz('oy yok ili'); assert.match(d.metin, /Bu ilde belediye seçiminde oy kullanılmadı/);
    await page.selectOption('#yyIlSec', '6'); await page.waitForTimeout(200);
    d = await temiz('Ankara'); assert.match(d.metin, /Ankara/);
    await page.evaluate(() => document.querySelector('.yy-cekisme .yy-ilsatir').click()); await page.waitForTimeout(200); await temiz('çekişmeli il dokunuşu');
    adimlar.push('il seçici, oy yok ili, çekişmeli il dokunuşu');

    // 5) Tamamı açıldı
    for (const n of [6, 7, 8, 9]) await adimGit(n);
    d = await temiz('tamamı açıldı'); assert.match(d.metin, /Sandıkların tamamı açıldı/); assert.match(d.metin, /ilde önde/);
    await tamFoto('bel_3_tamam'); adimlar.push('tamamı açıldı');

    // 6) Resmî sonuç
    await adimGit(10);
    d = await temiz('resmî sonuç');
    assert.match(d.metin, /80 ilde başkan seçildi/); assert.match(d.metin, /belediye/); assert.match(d.metin, /Kazanılan belediye sayısı/);
    await page.selectOption('#yyIlSec', '34'); await page.waitForTimeout(200);
    d = await temiz('resmî il'); assert.match(d.metin, /BAŞKAN SEÇİLDİ/); assert.match(d.metin, /kazandı/);
    const top = await page.evaluate(() => [...document.querySelectorAll('#yyListe .yy-satir .yy-pay b')].reduce((t, el) => t + parseInt(el.textContent, 10), 0));
    assert.equal(top, 80, 'partilerin belediye toplamı 80 olmalı: ' + top);
    await tamFoto('bel_4_kesin'); adimlar.push('resmî sonuç: 80 ilde başkan, parti belediye toplamı, BAŞKAN SEÇİLDİ');

    // 7) Yeniden izleme
    await page.evaluate(() => yayinTekrarAc(BEL)); await page.waitForTimeout(2500);
    d = await temiz('tekrar'); assert.match(d.metin, /Seçim gecesi yeniden/);
    await page.evaluate(() => yayinTekrarKontrol('son')); await page.waitForTimeout(600);
    d = await temiz('tekrar sonu'); assert.match(d.metin, /80 ilde başkan seçildi/);
    await page.evaluate(() => yayinTekrarKontrol('cik')); await page.waitForTimeout(800);
    adimlar.push('yeniden izleme');

    // 8) Ayrıntılı sonuç (eski ekran) + "yeniden izle" kartı
    await page.evaluate(() => { D.durum.takvim[0].asama = 'bitti'; D.durum.takvim[0].sonuc_at = new Date(Date.now() - 600e3).toISOString(); yayinAyrinti(BEL); }); await page.waitForTimeout(900);
    d = await durum(); assert.match(d.metin, /Seçilen belediye başkanları/); assert.match(d.metin, /Seçim gecesini baştan izle/); assert.deepEqual(hatalar, []);
    adimlar.push('ayrıntılı sonuç ve yeniden izle kartı');

    // 9) Gece kaydı olmayan belediye seçimi ve eski sunucu: eski ekran
    await page.evaluate(() => { T.geceYok = true; return ekranAc(() => secimEkrani(BEL)); }); await page.waitForTimeout(900);
    d = await durum(); assert.match(d.metin, /Seçilen belediye başkanları/); assert.equal(await page.evaluate(() => !!document.getElementById('yayinKok')), false, 'gece kaydı yokken yayın açılmamalı');
    await page.evaluate(() => { T.geceYok = false; T.eskiSunucu = true; return ekranAc(() => secimEkrani(BEL)); }); await page.waitForTimeout(900);
    d = await durum(); assert.match(d.metin, /Seçilen belediye başkanları/); assert.deepEqual(hatalar, []);
    adimlar.push('gece kaydı yok / eski sunucu: eski ekran');
    console.log(`  ✓ ${W}px: ${adimlar.join(' · ')}`);
    await page.close();
  }
  await browser.close();
  console.log('TAMAM');
})().catch(e => { console.error('HATA', e.message); process.exit(1); });
