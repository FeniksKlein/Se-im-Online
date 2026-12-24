// 22.12.2026 · Cumhurbaşkanlığı Kriz Masası + moderatör anket denetimi arayüz testi. Ağ yok; sahte RPC; kurgusal isimler; 390 ve 320 px.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/kriz_masasi_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2];

(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  const hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message + ' ' + String(e.stack).split('\n').slice(0, 3).join(' | ')));
      await page.route('**/*', r => r.abort());
      await page.setContent(html);
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_KRIZ_MASASI && window.SO_GOREV_ANKET && typeof window.krizMasasiAc === 'function');
      await page.evaluate(() => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        const k = (v) => JSON.parse(JSON.stringify(v));
        const P1 = { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828' };
        const CB = { kad: 'cb1', ad: 'Deniz Yılmaz', unvan: 'Cumhurbaşkanı', parti: P1 };
        window.calls = [];
        const AYAR = { en_erken_dk: 5, en_gec_saat: 48, gunluk: 3, kapasite: 200, karar_sinir: 10, uzatma_dk: 15, tutum_saat: 12, erken_giris_dk: 5 };
        const M = (o) => Object.assign({ id: 1, konu: 'Deprem sonrası acil durum toplantısı', gundem: 'Hasar tespiti ve yardım koordinasyonu; her makam kendi alanındaki son durumu getirsin.', bas: S(40), bit: S(70), sure_dk: 30,
          durum: 'planli', sonuc: null, iptal_neden: null, kamu: true, uzatildi: false, davetli: 96, cb: CB, cb_miyim: false, gelecek: 31, mazeret: 4, giren: 0, karar: 0, benim: null, girebilir: false }, o);
        const KARARLAR = [
          { id: 11, sira: 1, metin: 'Afet bölgesine 48 saat içinde ek çadır ve gıda sevk edilecek.', zaman: S(-12), imza: 41, serh: 2, benim: null },
          { id: 12, sira: 2, metin: 'Valilikler hasar tespit raporunu üç gün içinde Cumhurbaşkanlığına sunacak; belediyeler geçici barınma alanlarını bugün açacak.', zaman: S(-6), imza: 38, serh: 0, benim: 'imza' }];
        const KISILER = [];
        KISILER.push({ kad: 'cby1', ad: 'Selin Aksoy', unvan: 'Cumhurbaşkanı Yardımcısı', grup: 'cby', il: null, parti: 'CYP', aktif: true });
        ['Adalet', 'Dışişleri', 'İçişleri', 'Hazine ve Maliye', 'Millî Savunma', 'Kültür, Turizm, Gençlik ve Spor'].forEach((b, i) => KISILER.push({ kad: 'bkn' + i, ad: 'Bakan Soyadı' + i, unvan: b + ' Bakanı', grup: 'bakan', il: null, parti: 'CYP', aktif: i !== 2 }));
        KISILER.push({ kad: 'tbmm1', ad: 'Mert Demir', unvan: 'TBMM Başkanı', grup: 'tbmm', il: null, parti: 'CYP', aktif: true });
        ['Adana', 'Ankara', 'Antalya', 'Bursa', 'Hatay', 'İstanbul', 'İzmir', 'Kahramanmaraş', 'Malatya', 'Muğla'].forEach((il, i) => {
          KISILER.push({ kad: 'vali' + i, ad: 'Vali Adı Uzunsoyadlıoğulları' + i, unvan: il + ' Valisi', grup: 'vali', il, parti: null, aktif: true });
          KISILER.push({ kad: 'bel' + i, ad: 'Başkan Adı' + i, unvan: il + ' Belediye Başkanı', grup: 'bel', il, parti: i % 2 ? 'CYP' : 'HDP', aktif: i < 8 });
        });
        KISILER.push({ kad: 'elci1', ad: 'Ayşe Kara', unvan: 'Almanya Büyükelçisi', grup: 'elci', il: null, parti: null, aktif: true });
        window.KISILER = KISILER;
        window.ROL = 'cb';
        window.MASALAR = { cb: [], davetli: [] };
        window.KAMU = [M({ id: 7, konu: 'Enerji arzı güvenliği', durum: 'bitti', sonuc: 'gerceklesti', bas: S(-3000), bit: S(-2955), sure_dk: 45, giren: 18, karar: 2, kararlar: KARARLAR })];
        MASALAR.davetli = [
          M({ id: 1, durum: 'canli', bas: S(-8), bit: S(22), girebilir: true, giren: 44, karar: 2, benim: { unvan: 'Muğla Valisi', yanit: 'gelecek', girdi: false } }),
          M({ id: 3, konu: 'Sınır güvenliği değerlendirmesi', gundem: null, durum: 'bitti', sonuc: 'gerceklesti', bas: S(-2000), bit: S(-1970), giren: 12, davetli: 20, karar: 1, girebilir: true, benim: { unvan: 'Muğla Valisi', yanit: null, girdi: true } }),
          M({ id: 4, konu: 'Sel felaketi koordinasyonu', gundem: null, durum: 'iptal', iptal_neden: 'Durum kontrol altına alındı', bas: S(-500), bit: S(-470), davetli: 9, benim: { unvan: 'Muğla Valisi', yanit: null, girdi: false } })];
        window.PLANLI = M({ id: 2, konu: 'Orman yangınları için acil toplantı', bas: S(95), bit: S(140), sure_dk: 45, benim: { unvan: 'Muğla Valisi', yanit: null, girdi: false } });
        const detay = (id) => {
          const m = MASALAR.davetli.concat(MASALAR.cb, [PLANLI], KAMU).find(x => x.id === id) || MASALAR.davetli[0];
          const canli = m.durum === 'canli', cb = ROL === 'cb';
          return Object.assign(k(m), { simdi: S(0), ic: true, kararlar: m.karar ? k(KARARLAR).slice(0, m.karar) : [], cb_girdi: true, tutum_son: S(700),
            katilimcilar: KISILER.slice(0, 14).map((x, i) => ({ kad: x.kad, ad: x.ad, unvan: x.unvan, grup: x.grup, yanit: i % 5 === 3 ? 'mazeret' : i % 2 ? 'gelecek' : null, yanit_not: i % 5 === 3 ? 'Yurt dışı programındayım, yardımcım takip edecek.' : null, girdi: i % 3 !== 0, soz: i % 3 === 1 })),
            yapabilirim: { karar: cb && canli, uzat: cb && canli && !m.uzatildi, bitir: cb && canli, iptal: cb && m.durum === 'planli', yanit: !cb && m.durum === 'planli', tutum: !cb && (canli || m.durum === 'bitti') && m.benim && m.benim.girdi } });
        };
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'kurum_anket_ozet') return { bekleyen: 0, kurum: 0, dernek: 0, ornek: null, gorev: true, kriz: window.OZET_KRIZ || null };
          if (ad === 'kriz_masasi_merkez') return { simdi: S(0), acik: true, cb_miyim: ROL === 'cb', cb: CB, cagrilabilir_miyim: ROL !== 'cb', ayar: AYAR, bugun_kalan: ROL === 'cb' ? 3 - MASALAR.cb.length : 0,
            masalar: k(ROL === 'cb' ? MASALAR.cb : [PLANLI].concat(MASALAR.davetli)), kamu: k(KAMU) };
          if (ad === 'kriz_masasi_adaylar') return { kisiler: k(KISILER) };
          if (ad === 'kriz_masasi_kur') { MASALAR.cb = [M({ id: 9, konu: a.p_konu, gundem: a.p_gundem, cb_miyim: true, davetli: a.p_kisiler.length, gelecek: 0, mazeret: 0, sure_dk: a.p_sure, bas: a.p_bas || S(8), bit: S(60), kamu: a.p_kamu })]; return { tamam: true, id: 9, bas: a.p_bas || S(8), bit: S(60), davetli: a.p_kisiler.length }; }
          if (ad === 'kriz_masasi_detay') return detay(a.p_id);
          if (ad === 'kriz_masasi_yanit') { PLANLI.benim.yanit = a.p_yanit; return { tamam: true }; }
          if (ad === 'kriz_masasi_gir') { const m = MASALAR.davetli.concat(MASALAR.cb).find(x => x.id === a.p_id); if (m.benim) m.benim.girdi = true; return { tamam: true, kanal: 'gr:' + a.p_id, bas: m.bas, bit: m.bit, simdi: S(0), tur: 'kriz', yazabilir: true, baslik: 'Kriz Masası · ' + m.konu, konu: m.konu, cb_miyim: ROL === 'cb' }; }
          if (ad === 'kriz_karar_yaz') return { tamam: true, id: 13, sira: 3 };
          if (ad === 'kriz_karar_tutum' || ad === 'kriz_masasi_uzat' || ad === 'kriz_masasi_bitir' || ad === 'kriz_masasi_iptal') return { tamam: true };
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 0 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'ben', il_id: 48, il_ad: 'Muğla', parti: P1, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 };
        // Toplantı odası: gerçek sohbet ekranı yerine aynı iskeleti çizen sahte ekran (şerit ve yazı kutusu yerleri aynı)
        window.sohbetEkrani = function (kanal) { calls.push({ ad: 'sohbetEkrani', args: kanal }); iskelet('Sohbet', '<div class="shk-kanal"><div class="shk-ust"><b>' + kanal + '</b></div><div id="shkCev">çevrimiçi</div><div style="min-height:300px;padding:12px">KARAR 1: Afet bölgesine 48 saat içinde ek çadır ve gıda sevk edilecek.</div><div id="yazbar"><textarea id="yaz"></textarea></div></div>', { geri: true }); return Promise.resolve(); };
      });
      const foto = async (ad) => { if (shot) { await page.waitForTimeout(450); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${w}_${ad}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => {
        const t = await page.evaluate(() => { const ic = document.querySelector('#modal .modal') || document.getElementById('icerik') || document.body; return Math.max(document.documentElement.scrollWidth - window.innerWidth, ic.scrollWidth - ic.clientWidth); });
        assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`);
        const kucuk = await page.evaluate(() => [...document.querySelectorAll('.km-b, .km-cip button, .km-grup-u button, .km-oda-dug button, .km-g, .km-sec')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 43.5).map(b => b.textContent.trim().slice(0, 30)));
        assert.deepEqual(kucuk, [], `${ad} ${w}px 44 px'den kısa düğme`);
        const kucukYazi = await page.evaluate(() => [...document.querySelectorAll('.km-form input, .km-form textarea')].filter(b => b.offsetParent && b.type !== 'checkbox' && parseFloat(getComputedStyle(b).fontSize) < 16).length);
        assert.equal(kucukYazi, 0, `${ad} ${w}px 16 px'den küçük giriş alanı`);
      };

      /* ---------- 1) Cumhurbaşkanı: ana ekran → topla ---------- */
      await page.evaluate(() => { D.sekme = 'devlet'; D.yigin = []; krizMasasiAc(); });
      await page.waitForSelector('#kmAna .km-hero');
      let t = await page.locator('#kmAna').innerText();
      for (const x of ['Kriz Masası', 'belirlediğin saatte toplantıya çağır', 'Kriz Masası’nı topla', 'Bugün 3 toplantı hakkın var', 'KAMUOYUNA DUYURULAN KARARLAR', 'Enerji arzı güvenliği', 'KARAR 1', '18 makam katıldı'])
        assert.ok(t.toLocaleUpperCase('tr').includes(x.toLocaleUpperCase('tr')), `${w}: CB ana ekranında "${x}" yok`);
      assert.equal(await page.locator('.ust h1').innerText(), 'Kriz Masası');
      await tasma('cb_ana'); await foto('1_cb_ana');
      await page.click('#kmKur'); await page.waitForSelector('#kmKisiler .km-grup');
      t = await page.locator('#kmForm').innerText();
      for (const x of ['Toplantının konusu', 'Ne zaman?', 'Hemen', 'Saat seç', 'Oda ne kadar açık kalsın?', '90 dk', 'Kimleri çağırıyorsun?', 'Cumhurbaşkanı Yardımcıları', 'Bakanlar', 'TBMM Başkanı', 'Valiler', 'Belediye Başkanları', 'Büyükelçiler', 'Hepsini çağır', 'kamuoyuna duyurulsun', '5–10 dakika içinde başlar'])
        assert.ok(t.includes(x), `${w}: toplama formunda "${x}" yok`);
      // boş gönderim engellenir
      await page.click('#kmGonder'); assert.equal(await page.evaluate(() => calls.some(c => c.ad === 'kriz_masasi_kur')), false);
      await page.fill('#kmKonu', 'Deprem sonrası acil durum toplantısı');
      await page.fill('#kmGundem', 'Hasar tespiti ve yardım koordinasyonu');
      await page.click('#kmZaman [data-z="30"]'); assert.match(await page.locator('#kmZamanNot').innerText(), /saatinde başlar/);
      await page.click('#kmSure [data-s="45"]');
      await page.click('[data-km-hepsi="bakan"]'); await page.click('[data-km-hepsi="vali"]');
      assert.match(await page.locator('[data-km-grup="bakan"] small').first().innerText(), /6 \/ 6 seçili/);
      await page.click('[data-km-ac="vali"]'); await page.waitForSelector('[data-km-grup="vali"] .km-sec');
      await page.locator('[data-km-grup="vali"] .km-sec input').first().uncheck();
      assert.match(await page.locator('[data-km-grup="vali"] small').first().innerText(), /9 \/ 10 seçili/);
      assert.match(await page.locator('#kmGonder').innerText(), /15 makamı toplantıya çağır/);
      await tasma('kur'); await foto('2_kur_ust');
      await page.evaluate(() => { document.querySelectorAll('.toast').forEach(x => x.remove()); document.getElementById('icerik').scrollTo(0, 620); }); await foto('2b_kur_kisiler');
      // arama
      await page.fill('#kmAra', 'muğla'); await page.waitForFunction(() => document.querySelectorAll('#kmKisiler .km-sec').length === 2);
      await page.fill('#kmAra', '');
      await page.click('#kmGonder'); await page.waitForSelector('#evet');
      assert.match(await page.locator('#modal').innerText(), /15 makam .* toplantıya çağrılacak/); await foto('2c_kur_onay');
      await page.click('#evet'); await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_masasi_kur'));
      let c = await son('kriz_masasi_kur');
      assert.equal(c.args.p_konu, 'Deprem sonrası acil durum toplantısı'); assert.equal(c.args.p_sure, 45); assert.equal(c.args.p_kamu, true); assert.equal(c.args.p_kisiler.length, 15);
      assert.ok(c.args.p_kisiler.includes('bkn0') && !c.args.p_kisiler.includes('vali0') && c.args.p_kisiler.includes('vali9'));
      const fark = (new Date(c.args.p_bas).getTime() - Date.now()) / 60000; assert.ok(fark >= 29 && fark <= 36, 'başlangıç 30 dk sonrası, 5 dakikaya yuvarlı: ' + fark); assert.equal(new Date(c.args.p_bas).getTime() % 300000, 0);
      await page.waitForSelector('#kmAna .km-k.planli');
      t = await page.locator('#kmAna').innerText();
      for (const x of ['Planlandı', 'Bu toplantıyı sen topladın', '15', 'çağrılan', 'Toplantıyı iptal et', 'Planlı ya da süren bir toplantın var'])
        assert.ok(t.includes(x), `${w}: toplantı sonrası CB ekranında "${x}" yok`);
      assert.ok(await page.locator('#kmKur').isDisabled());
      await tasma('cb_planli'); await foto('3_cb_planli');
      // iptal penceresi
      await page.click('#kmAna [data-km-ey="iptal"]'); await page.waitForSelector('#kmIptalG'); await page.fill('#kmIptalN', 'Durum kontrol altına alındı'); await tasma('iptal');
      await page.click('#kmIptalG'); await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_masasi_iptal'));
      c = await son('kriz_masasi_iptal'); assert.deepEqual([c.args.p_id, c.args.p_neden], [9, 'Durum kontrol altına alındı']);

      /* ---------- 2) Çağrılan makam: Gündem kartı, yanıt, Katıl, oda, kararlar ---------- */
      await page.evaluate(() => { ROL = 'davetli'; OZET_KRIZ = { id: 1, konu: 'Deprem sonrası acil durum toplantısı', bas: MASALAR.davetli[0].bas, bit: MASALAR.davetli[0].bit, cb_miyim: false, girdi: false, mazeret: false }; });
      const kart = await page.evaluate(() => SO_KRIZ_MASASI.gundemKart(OZET_KRIZ));
      assert.match(kart, /Kriz Masası şu an toplantıda/); assert.match(kart, /Katıl/);
      assert.equal(await page.evaluate(() => SO_KRIZ_MASASI.gundemKart(Object.assign({}, OZET_KRIZ, { mazeret: true }))), '');
      await page.evaluate(() => { D.yigin = []; krizMasasiAc(); });
      await page.waitForSelector('#kmAna .km-k.canli');
      t = await page.locator('#kmAna').innerText();
      for (const x of ['Makamın gereği sen de çağrılabilirsin', 'TOPLANTIDA', 'Muğla Valisi sıfatınla çağrıldın', 'Geleceğini bildirdin', 'Bitmesine', 'Katıl', 'Orman yangınları için acil toplantı', 'Başlamasına', 'Geleceğim', 'Mazeret bildir',
        'Geçmiş toplantıların', 'Sınır güvenliği değerlendirmesi', 'Toplantı odasını oku', 'İptal edildi', 'Gerekçe: Durum kontrol altına alındı'])
        assert.ok(t.toLocaleUpperCase('tr').includes(x.toLocaleUpperCase('tr')), `${w}: çağrılan ekranında "${x}" yok`);
      assert.equal(await page.locator('#kmKur').count(), 0, 'çağrılan makam toplantı kuramaz');
      await tasma('davetli_ana'); await foto('4_davetli_ana');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 520)); await foto('4b_davetli_planli');
      await page.click('[data-km-id="2"] [data-km-ey="gelecek"]'); await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_masasi_yanit'));
      c = await son('kriz_masasi_yanit'); assert.deepEqual([c.args.p_id, c.args.p_yanit], [2, 'gelecek']);
      await page.waitForFunction(() => /✓ Geleceğim/.test(document.querySelector('[data-km-id="2"]').innerText));
      await page.click('[data-km-id="2"] [data-km-ey="mazeret"]'); await page.waitForSelector('#kmMazeretGonder'); await page.fill('#kmMazeret', 'Şehir dışındayım'); await tasma('mazeret'); await foto('5_mazeret');
      await page.click('#kmMazeretGonder'); await page.waitForFunction(() => calls.filter(c => c.ad === 'kriz_masasi_yanit').length === 2);
      c = await son('kriz_masasi_yanit'); assert.deepEqual([c.args.p_yanit, c.args.p_not], ['mazeret', 'Şehir dışındayım']);
      await page.waitForFunction(() => !document.getElementById('modal'));
      // ayrıntı: kararlar + imza
      await page.evaluate(() => { MASALAR.davetli[0].benim.girdi = true; });
      await page.click('[data-km-id="1"] [data-km-ey="detay"]'); await page.waitForSelector('#kmDetay .km-karar');
      t = await page.locator('#kmDetay').innerText();
      for (const x of ['Toplayan: Cumhurbaşkanı Deniz Yılmaz', 'KARAR 1', 'KARAR 2', '41 imza · 2 şerh', 'imzaladın', 'İmzala', 'Şerh düş', 'ÇAĞRILAN MAKAMLAR', 'Cumhurbaşkanı Yardımcısı', 'Adalet Bakanı', 'Mazeretli', 'Yurt dışı programındayım', 'Katıldı', 'Yanıt yok'])
        assert.ok(t.toLocaleUpperCase('tr').includes(x.toLocaleUpperCase('tr')), `${w}: ayrıntıda "${x}" yok`);
      await tasma('detay'); await foto('6_detay');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 560)); await foto('6b_detay_alt');
      await page.click('[data-km-karar="11"] [data-km-tutum="imza"]'); await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_karar_tutum'));
      c = await son('kriz_karar_tutum'); assert.deepEqual([c.args.p_karar, c.args.p_tutum], [11, 'imza']);
      await page.waitForTimeout(300);
      await page.click('[data-km-karar="12"] [data-km-tutum="imza"]'); await page.waitForFunction(() => calls.filter(c => c.ad === 'kriz_karar_tutum').length === 2);
      c = await son('kriz_karar_tutum'); assert.deepEqual([c.args.p_karar, c.args.p_tutum], [12, null], 'imzalı karara yeniden dokununca imza geri alınır');
      // Katıl → toplantı odası
      await page.waitForTimeout(300);
      await page.click('#kmDetay [data-km-ey="gir"]'); await page.waitForSelector('#kmOda');
      c = await son('kriz_masasi_gir'); assert.equal(c.args.p_id, 1); c = await son('sohbetEkrani'); assert.equal(c.args, 'gr:1');
      await page.waitForFunction(() => /Kararlar \(2\)/.test(document.getElementById('kmOda').innerText));
      t = await page.locator('#kmOda').innerText();
      for (const x of ['Kriz Masası toplantıda', 'Deprem sonrası acil durum toplantısı', 'Kararlar (2)', 'Katılanlar']) assert.ok(t.includes(x), `${w}: oda şeridinde "${x}" yok`);
      assert.ok(!/Karar yaz|Uzat|Bitir/.test(t), 'çağrılan makam karar yazamaz, uzatamaz, bitiremez');
      assert.match(await page.locator('#kmOdaSure').innerText(), /^\d\d:\d\d$/);
      assert.equal(await page.evaluate(() => document.getElementById('shkCev').style.display), 'none');
      assert.equal(await page.getAttribute('#yaz', 'placeholder'), 'Toplantıya yaz');
      await tasma('oda'); await foto('7_oda');
      const s1 = await page.locator('#kmOdaSure').innerText(); await page.waitForTimeout(1300); assert.notEqual(await page.locator('#kmOdaSure').innerText(), s1, 'sayaç işliyor');
      await page.click('#kmOda [data-km-oda="kararlar"]'); await page.waitForSelector('#modal .km-karar');
      assert.match(await page.locator('#modal').innerText(), /Toplantı kararları[\s\S]*KARAR 2/); await tasma('oda_kararlar'); await foto('7b_oda_kararlar');
      await page.evaluate(() => modalKapat());

      /* ---------- 3) Cumhurbaşkanı toplantı odasında: karar yaz, uzat, bitir ---------- */
      await page.evaluate(() => { ROL = 'cb'; MASALAR.cb = [Object.assign({}, MASALAR.davetli[0], { id: 9, cb_miyim: true, benim: null })]; D.yigin = []; krizMasasiAc(); });
      await page.waitForSelector('#kmAna .km-k.canli'); await page.click('#kmAna [data-km-ey="gir"]'); await page.waitForSelector('#kmOda');
      await page.waitForFunction(() => /Karar yaz/.test(document.getElementById('kmOda').innerText));
      t = await page.locator('#kmOda').innerText(); for (const x of ['Karar yaz', 'Uzat', 'Bitir']) assert.ok(t.includes(x), `${w}: CB oda şeridinde "${x}" yok`);
      await tasma('cb_oda'); await foto('8_cb_oda');
      await page.click('#kmOda [data-km-oda="karar"]'); await page.waitForSelector('#kmKararG');
      await page.fill('#kmKararM', 'kısa'); await page.click('#kmKararG'); assert.equal(await page.evaluate(() => calls.some(c => c.ad === 'kriz_karar_yaz')), false);
      await page.fill('#kmKararM', 'Okullar afet bölgesinde bir hafta tatil edilecek.'); await tasma('karar_yaz'); await foto('8b_karar_yaz');
      await page.click('#kmKararG'); await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_karar_yaz'));
      c = await son('kriz_karar_yaz'); assert.deepEqual([c.args.p_id, c.args.p_metin], [9, 'Okullar afet bölgesinde bir hafta tatil edilecek.']);
      await page.waitForFunction(() => !document.getElementById('modal'));
      await page.click('#kmOda [data-km-oda="uzat"]'); await page.waitForSelector('#evet'); assert.match(await page.locator('#modal').innerText(), /15 dakika daha/); await page.click('#evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_masasi_uzat'));
      await page.waitForTimeout(300);
      await page.click('#kmOda [data-km-oda="bitir"]'); await page.waitForSelector('#evet'); await page.click('#evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'kriz_masasi_bitir')); c = await son('kriz_masasi_bitir'); assert.equal(c.args.p_id, 9);

      /* ---------- 4) Menü ve bildirim yönlendirmesi ---------- */
      const menu = await page.evaluate(() => { const m = SO_ALT_MENU.merkezler(); return [].concat(...m.devlet.bolumler.map(b => b[1])).filter(x => { try { return !x.gor || x.gor(); } catch (e) { return false; } }).map(x => x.ad); });
      assert.ok(menu.includes('Kriz Masası'), 'Devlet merkezinde Kriz Masası girişi: ' + menu.join(', '));
      const rota = await page.evaluate(() => [
        'Cumhurbaşkanı Deniz Yılmaz seni Cumhurbaşkanlığı Kriz Masası\'na çağırdı (Muğla Valisi sıfatınla). Konu: "Deprem". Toplantı 22.12.2026 21.30 tarihinde başlar, 30 dakika sürer. Nerede: Menü › Devlet › Kriz Masası. Saati gelince oradaki "Katıl" düğmesine dokun, toplantı odası açılır.',
        'Cumhurbaşkanlığı Kriz Masası 10 dakika içinde başlıyor (saat 21.30, "Deprem"). Menü › Devlet › Kriz Masası ekranından "Katıl"a dokun.',
        'Cumhurbaşkanlığı Kriz Masası sona erdi ("Deprem"): 2 karar alındı. Kararları Menü › Devlet › Kriz Masası ekranında okuyabilir, 12 saat içinde imzalayabilir ya da şerh düşebilirsin.',
        'Kriz Masan sona erdi ("Deprem"): çağırdığın 15 makamdan 9 tanesi katıldı, 2 karar alındı. Tutanak: Menü › Devlet › Kriz Masası.',
        'Belediye kriz masası: su kesintisi için karar bekleniyor.'
      ].map(m => { try { return window.bmKategori(m).rota; } catch (e) { return 'HATA ' + e.message; } }));
      assert.deepEqual(rota.slice(0, 4), ['krizmasa', 'krizmasa', 'krizmasa', 'krizmasa'], 'Kriz Masası bildirimleri kendi ekranına gider: ' + JSON.stringify(rota));
      assert.notEqual(rota[4], 'krizmasa', 'belediye kriz masası bildirimi eski yoluna gider');
      await page.close();
    }

    /* ---------- 5) Moderasyon Merkezi › Anket denetimi ---------- */
    const dk = (n) => new Date(Date.now() - n * 60000).toISOString();
    const R = {
      durum: { simdi: new Date().toISOString(), profil: { kad: 'modTest', yonetici: true, il_id: 34, yetkiler: { yonetici: true, moderator: false, liste: [] }, cuzdan: { para: 1 } }, okunmamis: { bildirim: 0, ozel: 0 } },
      mod_merkez: { zaman: new Date().toISOString(), ben: { kad: 'modTest', yonetici: true, yetkiler: ['sikayet', 'oyuncu_ara'], rutbe: 'moderator' }, birimler: [], kuyruk: { kayit: { sayi: 0 }, sikayet: { sayi: 0 }, sohbet: { sayi: 0, isaretli: 0 }, masak: { sayi: 0 }, destek: { sayi: 0 }, talep: { sayi: 0 }, taleplerim: { sayi: 0 }, coklu: { sayi: 0 } }, istatistik: { bugun: 0, hafta: 0, sira: 1, ekip: 3, cevrimici: 1, ekip_hafta: 0 }, son_islemlerim: [] },
      mod_kurum_anketler: { simdi: new Date().toISOString(), acik: [
        { id: 21, kurum: 'parti', kapsam: 'uye', tur: 'gorus', kurum_ad: 'CYP', il: null, soru: 'Yerel seçimde ittifak yapalım mı?', aciklama: 'Genel merkez kararını üyelerin görüşüne göre verecek.', secenekler: ['Evet, ittifak yapalım', 'Hayır, kendi adayımızla girelim'], zaman: dk(30), bit: dk(-600), bitti: false, acan: 'gbOyuncu', acan_unvan: 'CYP Genel Başkanı', oy: 41 },
        { id: 22, kurum: 'parti', kapsam: 'il', tur: 'gorus', kurum_ad: 'HDP', il: 'Muğla', soru: 'UygunsuzBirSoruMetniBuradaÇokUzunTekKelimeOlarakYazılmışOlabilirVeTaşmamalıdır?', aciklama: null, secenekler: ['A', 'B'], zaman: dk(90), bit: dk(-60), bitti: false, acan: 'ilBaskani', acan_unvan: 'HDP Muğla İl Başkanı', oy: 3 },
        { id: 5, kurum: 'dernek', kapsam: 'yk', tur: 'gorus', kurum_ad: 'Gökkuşağı Çevre ve Doğa Koruma Derneği', il: null, soru: 'Bahar şenliği hangi ilde yapılsın?', aciklama: null, secenekler: ['Muğla', 'İzmir'], zaman: dk(200), bit: dk(100), bitti: true, acan: 'dernekBsk', acan_unvan: 'Dernek yönetimi', oy: 7 }],
        kaldirilan: [{ id: 9, kurum_ad: 'Baro', soru: 'Kaldırılmış anket sorusu', zaman: dk(3000), acan: 'baroBsk', kaldiran: 'halilmutlu' }] },
      mod_kurum_anket_kaldir: { tamam: true }, mod_dernek_oylama_kaldir: { tamam: true }
    };
    const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){window.__son=(window.__son||[]);window.__son.push([fn,a]);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
    const htmlMod = html.replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
    for (const w of [390, 320]) {
      const p = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
      p.on('pageerror', e => hatalar.push('mod ' + w + ': ' + e.message));
      await p.route('**/*', r => r.abort());
      await p.setContent(htmlMod, { waitUntil: 'load' }); await p.waitForTimeout(700);
      await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; yoneticiEkrani(); });
      await p.waitForSelector('[data-ac="anket"]');
      assert.match(await p.locator('[data-ac="anket"]').innerText(), /Anket denetimi/);
      await p.click('[data-ac="anket"]'); await p.waitForSelector('.mm-kart[data-anket-sira]');
      await p.waitForTimeout(2300); // saniyelik geri sayım kartların içini silmemeli
      let t = await p.locator('#icerik').innerText();
      assert.equal(await p.locator('.ust h1').innerText(), 'Anket denetimi');
      for (const x of ['CYP', 'Yerel seçimde ittifak yapalım mı?', 'Evet, ittifak yapalım', 'gbOyuncu', '41 oy', 'HDP · Muğla', 'il teşkilatı', 'Gökkuşağı Çevre ve Doğa Koruma Derneği', 'yönetim kurulu', 'Anketi kaldır', 'Açanın dosyası', 'Kaldırılan anketler', 'kaldıran: halilmutlu'])
        assert.ok(t.includes(x), `mod ${w}: anket denetiminde "${x}" yok`);
      assert.equal(await p.locator('.mm-kart[data-anket-sira]').count(), 3);
      const tas = await p.evaluate(() => { const ww = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *')].filter(x => x.getBoundingClientRect().right > ww + 1).slice(0, 3).map(x => x.className + '|' + x.tagName); });
      assert.deepEqual(tas, [], `mod ${w}px taşma`);
      if (shot) { await p.waitForTimeout(300); await p.screenshot({ path: path.join(shot, `${w}_9_mod_anket.png`) }); }
      await p.locator('.mm-kart[data-anket-sira="1"] [data-kaldir]').click(); await p.waitForSelector('#mmAnOk');
      await p.click('#mmAnOk'); assert.equal(await p.evaluate(() => __son.some(x => x[0] === 'mod_kurum_anket_kaldir')), false, 'gerekçesiz kaldırılamaz');
      await p.fill('#mmAnG', 'Soru metni hakaret içeriyor.');
      if (shot) { await p.waitForTimeout(300); await p.screenshot({ path: path.join(shot, `${w}_9b_mod_anket_kaldir.png`) }); }
      await p.click('#mmAnOk'); await p.waitForFunction(() => __son.some(x => x[0] === 'mod_kurum_anket_kaldir'));
      let c = await p.evaluate(() => __son.filter(x => x[0] === 'mod_kurum_anket_kaldir').pop()); assert.deepEqual(c[1], { p_id: 22, p_gerekce: 'Soru metni hakaret içeriyor.' });
      await p.waitForFunction(() => !document.getElementById('modal')); await p.waitForSelector('.mm-kart[data-anket-sira="2"] [data-kaldir]');
      await p.locator('.mm-kart[data-anket-sira="2"] [data-kaldir]').click(); await p.waitForSelector('#mmAnOk'); await p.fill('#mmAnG', 'Oyun dışı içerik.'); await p.click('#mmAnOk');
      await p.waitForFunction(() => __son.some(x => x[0] === 'mod_dernek_oylama_kaldir'));
      c = await p.evaluate(() => __son.filter(x => x[0] === 'mod_dernek_oylama_kaldir').pop()); assert.deepEqual(c[1], { p_id: 5, p_gerekce: 'Oyun dışı içerik.' });
      await p.close();
    }
    assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join(' || '));
    console.log('kriz_masasi_arayuz TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
