// 22.12.2026 · Görev Masası + Anketler arayüz testi. Ağ yok; sahte RPC; kurgusal isimler; 390 ve 320 px.
// Görev kataloğu canlı sunucudaki resmi_program_tur'dan alınmıştır (test/gorev_anket_katalog.json; kişisel veri içermez).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/gorev_anket_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const KATALOG = JSON.parse(fs.readFileSync(path.join(__dirname, 'gorev_anket_katalog.json'), 'utf8'));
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
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_GOREV_ANKET && window.SO_DK && typeof window.gorevMasasiAc === 'function');
      await page.evaluate((KATALOG) => {
        const S = (dk) => new Date(Date.now() + dk * 60e3).toISOString();
        const P1 = { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', amblem: 'a_yildiz' };
        const k = (v) => JSON.parse(JSON.stringify(v));
        window.calls = [];
        window.KARAR = { taban: { tutar: 0, en_az: 10000, en_cok: 50000, baskan: true }, kararlar: [], bekleyen: [
          { kaynak: 'kurum', id: 13, kurum: 'baro', kurum_ad: 'Türkiye Barosu', soru: 'Avukatlık teklifinde taban ücret ne olmalı?', secenekler: ['10.000 ₺', '20.000 ₺'], sayim: [3, 9], toplam: 12, son: S(9000), etki: 'avukat_taban' },
          { kaynak: 'dernek', id: 77, kurum: 'dernek', kurum_ad: 'Gökkuşağı Çevre ve Doğa Koruma Derneği', soru: 'Hangi ilde şube açalım?', secenekler: ['İzmir', 'Muğla', 'Van'], sayim: [4, 4, 1], toplam: 9, son: S(9000), etki: null }] };
        const prog = (makam, hazirKod) => k(KATALOG[makam]).map(p => Object.assign(p, { hazir: p.kod === hazirKod ? S(600) : null }));
        window.ROLLER = [
          { makam: 'il_bsk', unvan: 'CYP Muğla İl Başkanı', il_id: 48, il: 'Muğla', bakanlik: '1', kasa: null, kasa_tl: null, programlar: prog('il_bsk', 'ib_rozet') },
          { makam: 'oda_bsk', unvan: 'Muğla Ticaret ve Sanayi Odası Başkanı', il_id: 48, il: 'Muğla', bakanlik: '48', kasa: null, kasa_tl: 528875, programlar: prog('oda_bsk') }
        ];
        window.ACIK_PROG = [{ id: 71, kod: 'gy_akademi', ad: 'Siyaset akademisi semineri', kategori: 'Program', makam: 'gby', unvan: 'CYP Teşkilat Genel Başkan Yardımcısı', kad: 'gby1', parti: P1, il: null, il_id: null,
          hedef: null, metin: 'Seçim hukuku ve sandık güvenliği', zaman: S(-30), katilim_bit: S(330), katilimci: 12, nisan: null, acik: true, katildim: false, benim: false }];
        const panel = () => ({ makamlar: k(ROLLER), acik: k(ACIK_PROG), akis: [], nisanlarim: [] });
        const A = (o) => Object.assign({ id: 1, kurum: 'parti', kurum_id: 1, kapsam: 'uye', tur: 'gorus', kurum_ad: 'CYP', parti: P1, il_id: null, il: null,
          soru: 'Yerel seçimde ittifak yapalım mı?', aciklama: 'Genel merkez kararını üyelerin görüşüne göre verecek.', secenekler: ['Evet, ittifak yapalım', 'Hayır, kendi adayımızla girelim', 'Kararsızım'],
          zaman: S(-120), bit: S(1320), bitti: false, gizli: false, sonuc_kapali: false, acan: 'Deniz Yılmaz', acan_unvan: 'CYP Genel Başkanı', benim: false, toplam: 41, oyum: null, engel: null, sayim: null, sonuc: null }, o);
        window.MERKEZ = {
          simdi: S(0),
          parti: { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#c62828', genel_baskan: true, yetkili: true, il_baskani: { il_id: 48, il: 'Muğla' },
            yardimcilar: [{ kad: 'gby1', ad: 'Selin Aksoy', gorev: 'Teşkilattan Sorumlu', yetkili: false }, { kad: 'gby2', ad: 'Mert Demir Uzunsoyadlıoğulları', gorev: 'Siyasi ve Hukuki İşlerden Sorumlu', yetkili: true }] },
          baro: { ad: 'Türkiye Barosu', baskan: true, ym: { koltuk_dolu: true, uye: 'Alkım Sağlam', gorev_bit: S(40000), sure_son: null, belirlenen: null, acik_anket: false,
            adaylar: [{ kad: 'aday1', ad: 'Ayşe Kara', avukat: true, son: S(-20) }, { kad: 'aday2', ad: 'Emirhan Koca', avukat: true, son: S(-300) }, { kad: 'aday3', ad: 'Weren Taş', avukat: false, son: S(-4000) }] } },
          acik: [A({ id: 1 }),
            A({ id: 2, kapsam: 'il', il_id: 48, il: 'Muğla', soru: 'İl kongresi hangi hafta yapılsın?', aciklama: null, secenekler: ['Bu hafta', 'Gelecek hafta'], acan: 'Ben Kendim', acan_unvan: 'CYP Muğla İl Başkanı', benim: true, toplam: 3, oyum: 1, sayim: [2, 1] }),
            A({ id: 3, kurum: 'baro', kurum_ad: 'Türkiye Barosu', parti: null, tur: 'ym_uye', soru: 'Baro’nun Yüksek Mahkeme üyesi kim olsun?', aciklama: 'En çok oyu alan aday Baro’nun adayı olur.', secenekler: ['Ayşe Kara', 'Emirhan Koca'], gizli: true, acan: 'Ben Kendim', acan_unvan: 'Türkiye Barosu Başkanı', benim: true, toplam: 9, oyum: 2 }),
            A({ id: 4, kapsam: 'yonetim', soru: 'Yönetim toplantısı hangi gün olsun?', aciklama: null, secenekler: ['Cumartesi', 'Pazar'], toplam: 5, engel: 'Anket açıldıktan sonra partiye katılanlar bu ankette oy kullanamaz.' })],
          biten: [A({ id: 9, soru: 'Parti logosu yenilensin mi?', aciklama: null, secenekler: ['Evet', 'Hayır'], bit: S(-600), bitti: true, toplam: 120, oyum: 1, sayim: [84, 36], sonuc: { sayim: [84, 36], toplam: 120, kazanan: [1], esit: false } })],
          dernek: [{ id: 90, ad: 'Gökkuşağı Çevre ve Doğa Koruma Derneği', rol: 'baskan', acabilir: true,
            oylamalar: [{ id: 501, kapsam: 'uye', soru: 'Bahar şenliği hangi ilde yapılsın?', secenekler: ['Muğla', 'İzmir', 'Aydın'], zaman: S(-60), bit: S(600), bitti: false, oyum: null, toplam: 7, engel: null, sayim: null }, { id: 502, kapsam: 'uye', soru: 'Aidat artsın mı?', secenekler: ['Evet', 'Hayır'], zaman: S(-600), bit: S(-60), bitti: true, oyum: 1, toplam: 9, engel: null, sonuc_kapali: true, sayim: null }] }],
          ayar: { sureler: [12, 24, 48, 72], ym_sureler: [6, 12, 24, 48], secenek_en_az: 2, secenek_en_cok: 6, dernek_secenek_en_cok: 5 }
        };
        API = { rpc: async (ad, a) => {
          calls.push({ ad, args: a });
          if (ad === 'kurum_anket_ozet') return { bekleyen: 2, kurum: 1, dernek: 1, ornek: 'Yerel seçimde ittifak yapalım mı?', gorev: true };
          if (ad === 'resmi_program_panel' || ad === 'resmi_program_yap' || ad === 'resmi_program_katil') return panel();
          if (ad === 'kurum_anket_merkez') return k(MERKEZ);
          if (ad === 'kurum_karar_merkez') return k(KARAR);
          if (ad === 'kurum_karar_ver') { const x = KARAR.bekleyen.find(z => z.id === a.p_id); KARAR.bekleyen = KARAR.bekleyen.filter(z => z !== x);
            KARAR.kararlar.unshift({ id: x.id, kurum: x.kurum, kurum_ad: x.kurum_ad, soru: x.soru, uygula: a.p_uygula, secenek: a.p_uygula ? x.secenekler[a.p_secenek - 1] : null, veren: 'Ben Kendim', unvan: 'Türkiye Barosu Başkanı', zaman: S(0) });
            if (x.etki && a.p_uygula) KARAR.taban.tutar = 20000; return k(KARAR); }
          if (ad === 'baro_taban_anket_ac') return k(MERKEZ);
          if (ad === 'avukat_taban_ucret') return { tutar: KARAR.taban.tutar };
          if (ad === 'kurum_anket_oyla') { const x = MERKEZ.acik.find(z => z.id === a.p_id); x.oyum = a.p_secenek; x.toplam++; x.sayim = [20, 15, 7].slice(0, x.secenekler.length); return k(MERKEZ); }
          if (ad === 'dernek_oylama_oy') { const x = MERKEZ.dernek[0].oylamalar[0]; x.oyum = a.p_secenek; x.toplam++; x.sayim = [4, 3, 1]; return { tamam: true }; }
          if (ad === 'kurum_anket_ac' || ad === 'baro_ym_anket_ac' || ad === 'kurum_anket_kapat') return k(MERKEZ);
          if (ad === 'dernek_oylama_ac') return { tamam: true };
          if (ad === 'gby_yetki_ver') { MERKEZ.parti.yardimcilar.find(y => y.kad === a.p_kad).yetkili = true; return {}; }
          if (ad === 'gby_yetki_al') { MERKEZ.parti.yardimcilar.find(y => y.kad === a.p_kad).yetkili = false; return {}; }
          if (ad === 'rozetler') return { bildirim: 0, sohbet: 0, ozel: 0 };
          if (ad === 'durum') return { simdi: new Date().toISOString(), profil: D.durum.profil, okunmamis: { bildirim: 0, sohbet: 0 } };
          if (ad === 'kimlikler') return {};
          return null;
        } };
        D.durum = { simdi: new Date().toISOString(), profil: { id: 'u1', kad: 'ben', il_id: 48, il_ad: 'Muğla', parti: P1, makamlar: [], cuzdan: { para: 1000 } } };
        D.okunmamis = { bildirim: 0, sohbet: 0 };
      }, KATALOG);
      const foto = async (ad) => { if (shot) { await page.waitForTimeout(450); fs.mkdirSync(shot, { recursive: true }); await page.screenshot({ path: path.join(shot, `${w}_${ad}.png`) }); } };
      const son = (ad) => page.evaluate((a) => calls.filter(c => c.ad === a).pop(), ad);
      const tasma = async (ad) => {
        const t = await page.evaluate(() => { const ic = document.querySelector('#modal .modal') || document.getElementById('icerik') || document.body; return Math.max(document.documentElement.scrollWidth - window.innerWidth, ic.scrollWidth - ic.clientWidth); });
        assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`);
        const kucuk = await page.evaluate(() => [...document.querySelectorAll('.ga-b, .ga-op, .ga-tab button, .ga-kisa button, .ga-sat button, .ga-g, .ga-tik, .an-tab button, .an-ch button, .an-link, .an-alt button, .an-bant')].filter(b => b.offsetParent && b.getBoundingClientRect().height < 43.5).map(b => b.textContent.trim().slice(0, 40)));
        assert.deepEqual(kucuk, [], `${ad} ${w}px 44 px'den kısa düğme`);
        const kucukYazi = await page.evaluate(() => [...document.querySelectorAll('.ga-f input[type=text], .ga-f select, .ga-f textarea')].filter(b => b.offsetParent && parseFloat(getComputedStyle(b).fontSize) < 16).length);
        assert.equal(kucukYazi, 0, `${ad} ${w}px 16 px'den küçük giriş alanı`);
      };

      // 22.12.2026 hatası: oyuncu önce Gündem'i açar; genel anketin stili bu ekranın stilini engellememeli
      await page.evaluate(() => { const e = API.rpc; API.rpc = async (ad, a) => ad === 'genel_anket_durum' ? { var: true, id: 7, baslik: 'Oyun Yönetimi Soruyor', soru: 'Deneme sorusu', aciklama: 'Açıklama', secenekler: ['A', 'B'], acilis: new Date(Date.now() - 36e5).toISOString(), kapanis: new Date(Date.now() - 6e4).toISOString(), simdi: new Date().toISOString(), oyum: null, toplam: 3, dagilim: [2, 1] } : e(ad, a);
        window.sandikGundemHtml(); });
      await page.waitForFunction(() => document.getElementById('genelAnketStil') && document.getElementById('gorevAnketStil'));
      /* ---------- 1) Görev Masası: iki makam, sekmeler, kısayollar, görevler ---------- */
      await page.evaluate(() => { D.sekme = 'devlet'; D.yigin = []; gorevMasasiAc(); });
      await page.waitForSelector('#gaMasa .ga-hero');
      await page.waitForSelector('#gaMasa .dk-prog');
      await page.evaluate(() => document.querySelectorAll('#gaMasa .dk-bekleyen').forEach(d => { d.open = true; })); // 25.12.2026: bekleyen görevler katlı
      let t = await page.locator('#gaMasa').innerText();
      for (const x of ['2 makamın var', 'hazır görev', 'açık program', 'oy bekleyen anket', 'CYP Muğla İl Başkanı', 'İl başkanlığı masası', 'İl anketi aç', 'İl danışma meclisi', 'Mahalle ve ev ziyaretleri',
        'Genel merkeze il raporu', 'Teşkilat Emek Beratı', 'Yeni üye rozet töreni', 'Katılabileceğin programlar', 'Siyaset akademisi semineri', 'parti üyelerine açık', 'Oyunu kullan'])
        assert.ok(t.includes(x), `${w}: Görev Masası'nda "${x}" yok`);
      assert.equal(await page.locator('#gaMasa .ga-tab button').count(), 2);
      assert.equal(await page.locator('#gaMasa .dk-prog').count(), 7, 'il başkanının 7 görevi');
      assert.equal(await page.locator('#gaMasa .dk-prog.bekle').count(), 1, 'bekleme süresindeki görev işaretli');
      assert.equal((await page.locator('#gaMasa .ga-kpi b').first().innerText()).trim(), '12', 'hazır görev sayısı (6 + 6)');
      await tasma('masa'); await foto('1_masa');
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 700)); await foto('1b_masa_gorevler');

      // görev formu → onay → ekran Görev Masası'nda kalır
      await page.click('#gaMasa [data-dk-prog="ib_rapor"]'); await page.waitForSelector('#dkOnay');
      t = await page.locator('#modal').innerText(); assert.match(t, /Genel merkeze il raporu/); assert.match(t, /Genel Başkana ve teşkilattan sorumlu yardımcıya/);
      await page.fill('#dkMetin', 'Üye sayımız arttı; ilçe teşkilatları için destek istiyoruz.'); await foto('2_gorev_form');
      await page.click('#dkOnay'); await page.waitForFunction(() => calls.some(c => c.ad === 'resmi_program_yap'));
      let c = await son('resmi_program_yap'); assert.equal(c.args.p_kod, 'ib_rapor'); assert.match(c.args.p_metin, /ilçe teşkilatları/);
      await page.waitForFunction(() => !document.getElementById('modal'));
      await page.waitForTimeout(300);
      assert.ok(await page.locator('#gaMasa .ga-hero').count(), 'görev sonrası Görev Masası açık kalmalı');
      assert.equal(await page.locator('.ust h1').innerText(), 'Görev Masası');

      // ikinci makam: oda başkanı (kasa, bedelli program)
      await page.click('#gaMasa [data-ga-rol="1"]'); await page.waitForFunction(() => /Ticaret Odası Başkanlığı/i.test(document.getElementById('gaMasa').innerText));
      t = await page.locator('#gaMasa').innerText();
      for (const x of ['Kurum kasası', '528.875 ₺', 'Sektör buluşması', '10.000 ₺ · oda kasası', 'Vali ve belediye başkanıyla ekonomi istişaresi', 'Ticaret Odası Başarı Ödülü'])
        assert.ok(t.includes(x), `${w}: oda başkanı masasında "${x}" yok`);
      await tasma('masa_oda'); await foto('3_masa_oda');

      // il başkanı kısayolu: il anketi aç
      await page.click('#gaMasa [data-ga-rol="0"]'); await page.waitForSelector('#gaMasa [data-ga-git="ilanket"]');
      await page.click('#gaMasa [data-ga-git="ilanket"]'); await page.waitForSelector('#gaKime');
      assert.equal(await page.inputValue('#gaKime'), 'parti|il');
      t = await page.locator('#modal').innerText(); assert.match(t, /Yalnız ilinde yaşayan üyeler/);
      await page.fill('#gaSoru', 'İl binamız hangi ilçede olsun?');
      await page.waitForTimeout(shot ? 5000 : 0); await foto('4a_anket_ac_basit');
      const sl = page.locator('#gaSecler input'); await sl.nth(0).fill('Menteşe'); await sl.nth(1).fill('Bodrum');
      await page.click('#gaSecEkle'); await page.locator('#gaSecler input').nth(2).fill('Fethiye');
      await page.click('[data-an-grup="sure"] [data-v="48"]'); await page.click('[data-an-grup="gizli"] [data-v="1"]');
      assert.match(await page.locator('#gaYonetimKim').innerText(), /ilin başkanı/);
      await tasma('anket_ac'); await foto('4_anket_ac');
      await page.click('#gaGonder'); await page.waitForFunction(() => calls.some(c => c.ad === 'kurum_anket_ac'));
      c = await son('kurum_anket_ac');
      assert.deepEqual([c.args.p_kurum, c.args.p_kapsam, c.args.p_saat, c.args.p_gizli], ['parti', 'il', 48, true]); assert.deepEqual(c.args.p_secenekler, ['Menteşe', 'Bodrum', 'Fethiye']);

      /* ---------- 2) Anketler ---------- */
      const tab = async (k) => { await page.click(`.an-tab [data-an-tab="${k}"]`); await page.waitForSelector(`.an-tab [data-an-tab="${k}"][aria-selected=true]`); return page.locator('#gaAnket').innerText(); };
      const varMi = (yer, l) => { for (const x of l) assert.ok(t.includes(x), `${w}: ${yer} sekmesinde "${x}" yok`); };
      await page.waitForSelector('#gaAnket .an-tab'); await page.waitForTimeout(shot ? 4500 : 0);
      t = await page.locator('#gaAnket').innerText();
      varMi('Açık', ['Yeni anket', '2 anket sonucu kararını bekliyor', 'Yerel seçimde ittifak yapalım mı?', 'Bahar şenliği hangi ilde yapılsın?', 'Gökkuşağı Çevre ve Doğa Koruma Derneği', 'Muğla üyeleri', 'Senin oyun',
        'Yüksek Mahkeme adayı', 'Sonuç, anket bitince açıklanır', 'Anket açıldıktan sonra partiye katılanlar', 'saat kaldı', 'Oyun gizlidir']);
      assert.equal(await page.locator('#gaAnket [data-ga-kart].bekle').count(), 2);
      const bic = await page.evaluate(() => { const c = (q) => getComputedStyle(document.querySelector(q)); return [c('.an-tab').display, c('.an-k').borderRadius, c('#gaAnket .ga-op').display, c('#gaAnket .ga-b').borderRadius, c('.an-s').fontWeight]; });
      assert.deepEqual(bic, ['flex', '18px', 'flex', '13px', '800'], 'Anketler ekranı tasarımsız');
      await tasma('anket'); await foto('5_anket');
      t = await tab('biten'); varMi('Sonuçlar', ['Parti logosu yenilensin mi?', '%70', 'Sonucu yalnız yönetim görür', '120 oy']); await tasma('biten'); await foto('5a_sonuclar');
      t = await tab('yonet'); varMi('Yönetim', ['Sonucu uygula', 'Uygulanmasın', 'Henüz belirlenmedi', 'Oylar eşit', 'Yüksek Mahkeme koltuğu', 'Alkım Sağlam', 'Aday anketi aç', 'Kimler anket açabilsin?', 'Selin Aksoy', 'Yetki ver', 'Geri al']);
      await tasma('yonet'); await foto('5e_yonetim');
      await page.click('[data-ga-karar="kurum:13"] [data-ga-kver="1"]'); await page.waitForSelector('#evet'); await foto('5b_karar_onay'); await page.click('#evet');
      await page.waitForFunction(() => /En az 20.000 ₺/.test(document.getElementById('gaAnket').innerText));
      c = await son('kurum_karar_ver'); assert.deepEqual(c.args, { p_kaynak: 'kurum', p_id: 13, p_uygula: true, p_secenek: 2 });
      assert.ok(await page.locator('[data-ga-karar="dernek:77"] [data-ga-kver="1"]').isDisabled());
      await page.click('[data-ga-karar="dernek:77"] [data-ga-ksec="2"]'); await page.click('[data-ga-karar="dernek:77"] [data-ga-kver="1"]'); await page.waitForSelector('#evet'); await page.click('#evet');
      await page.waitForFunction(() => !document.querySelector('[data-ga-karar]')); c = await son('kurum_karar_ver'); assert.equal(c.args.p_secenek, 2);
      t = await tab('biten'); assert.match(t, /Alınan kararlar/); assert.match(t, /Uygulandı/); await tasma('karar'); await tab('yonet');
      await page.locator('[data-ga-ana="taban"]').scrollIntoViewIfNeeded(); await foto('5c_kararlar');
      await page.click('[data-ga-ana="taban"]'); await page.waitForSelector('#gaTabanGonder'); await tasma('taban');
      await page.locator('[data-ga-tutar]').nth(0).fill('5000'); await page.locator('[data-ga-tutar]').nth(1).fill('20.000'); await page.click('#gaTabanGonder');
      assert.ok(!(await son('baro_taban_anket_ac')), 'alt sınırın altı gönderilmez');
      await page.locator('[data-ga-tutar]').nth(0).fill('15000'); await foto('5d_taban'); await page.click('#gaTabanGonder');
      await page.waitForFunction(() => calls.some(c => c.ad === 'baro_taban_anket_ac')); c = await son('baro_taban_anket_ac'); assert.deepEqual(c.args.p_tutarlar, [15000, 20000]);
      await page.waitForFunction(() => !document.getElementById('modal'));
      // teklif penceresinde taban görünür
      await page.evaluate(() => avukatTeklifModal(9)); await page.fill('#hukFiyat', '1'); await page.waitForFunction(() => /Baro taban ücreti: en az 20.000/.test(document.getElementById('modal').innerText));
      await page.evaluate(() => modalKapat()); await page.waitForFunction(() => !document.getElementById('modal'));
      // oy: seçmeden düğme görünmez; seç → gönder; oy sonrası kart yerinde kalır
      await tab('acik'); assert.ok(!(await page.locator('[data-ga-kart="kurum:1"] [data-ga-oy]').isVisible()));
      const sira = () => page.evaluate(() => [...document.querySelectorAll('#gaAnket [data-ga-kart]')].map(k => k.getAttribute('data-ga-kart'))), sira1 = await sira();
      await page.click('[data-ga-kart="kurum:1"] [data-ga-op="2"]');
      assert.ok(await page.locator('[data-ga-kart="kurum:1"] [data-ga-oy]').isVisible()); await page.waitForTimeout(shot ? 4000 : 0); await foto('5f_secti');
      await page.click('[data-ga-kart="kurum:1"] [data-ga-oy]'); await page.waitForFunction(() => calls.some(c => c.ad === 'kurum_anket_oyla'));
      c = await son('kurum_anket_oyla'); assert.deepEqual([c.args.p_id, c.args.p_secenek], [1, 2]);
      await page.waitForFunction(() => !document.querySelector('[data-ga-kart="kurum:1"] [data-ga-oy]'));
      assert.match(await page.locator('[data-ga-kart="kurum:1"]').innerText(), /Senin oyun/); assert.deepEqual(await sira(), sira1); await page.waitForTimeout(shot ? 4500 : 0); await foto('5g_oy_verdi');
      // dernek oylaması aynı listeden
      await page.click('[data-ga-kart="dernek:501"] [data-ga-op="1"]'); await page.click('[data-ga-kart="dernek:501"] [data-ga-oy]');
      await page.waitForFunction(() => calls.some(c => c.ad === 'dernek_oylama_oy')); c = await son('dernek_oylama_oy'); assert.deepEqual([c.args.p_id, c.args.p_secenek], [501, 1]);
      await page.waitForFunction(() => !document.querySelector('#gaAnket .an-k.bekle'));
      await page.evaluate(() => document.getElementById('icerik').scrollTo(0, 99999)); await foto('6_anket_alt');
      // anket yetkisi
      await tab('yonet');
      await page.click('[data-ga-yetki="gby1"]'); await page.waitForFunction(() => calls.some(c => c.ad === 'gby_yetki_ver'));
      c = await son('gby_yetki_ver'); assert.deepEqual([c.args.p_kad, c.args.p_yetki], ['gby1', 'anket']);
      await page.waitForFunction(() => document.querySelector('[data-ga-yetki="gby1"]').getAttribute('data-ga-var') === '1');
      await page.click('[data-ga-yetki="gby2"]'); await page.waitForFunction(() => calls.some(c => c.ad === 'gby_yetki_al'));
      // anket aç: hazır şablon + dernek
      await page.click('[data-ga-ana="ac"]'); await page.waitForSelector('#gaKime');
      assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('#gaKime option')].map(o => o.value)), ['parti|uye', 'parti|yonetim', 'parti|il', 'baro|uye', 'dernek|90|uye', 'dernek|90|yk']);
      assert.equal(await page.locator('[data-an-grup="tur"]').count(), 0); assert.deepEqual(await page.evaluate(() => [...document.querySelectorAll('#gaSecler input')].map(i => i.value)), ['', ''], 'şıklar boş gelir');
      await page.fill('#gaSoru', 'Yeni dönem bütçesi onaylansın mı?'); await page.click('#gaGonder'); await page.waitForTimeout(100); assert.ok(!(await son('dernek_oylama_ac')), 'şık yazılmadan açılmaz');
      for (let i = 0; i < 4; i++) await page.click('#gaSecEkle'); assert.ok(!(await page.locator('#gaSecEkle').isVisible()), 'en çok 6 şık');
      for (const [i, x] of ['Onaylansın', 'Onaylanmasın', 'Ertelensin'].entries()) await page.locator('#gaSecler input').nth(i).fill(x);
      await page.selectOption('#gaKime', 'dernek|90|yk');
      await page.click('[data-an-grup="gizli"] [data-v="1"]'); assert.match(await page.locator('#gaYonetimKim').innerText(), /dernek başkanı ve yönetim kurulu/); await page.click('[data-an-grup="gizli"] [data-v="0"]');
      await page.fill('#gaSoru', 'Yeni dönem bütçesi onaylansın mı?'); await tasma('anket_ac_dernek');
      await page.click('#gaGonder'); await page.waitForFunction(() => calls.some(c => c.ad === 'dernek_oylama_ac'));
      c = await son('dernek_oylama_ac'); assert.deepEqual([c.args.p_dernek, c.args.p_kapsam, c.args.p_saat, c.args.p_gizli], [90, 'yk', 24, false]); assert.deepEqual(c.args.p_secenekler, ['Onaylansın', 'Onaylanmasın', 'Ertelensin']);
      await page.waitForFunction(() => !document.getElementById('modal'));
      // baro başkanı: Yüksek Mahkeme aday anketi
      await page.click('[data-ga-ana="ym"]'); await page.waitForSelector('#gaYmGonder');
      t = await page.locator('#modal').innerText(); assert.match(t, /Baroya kayıtlı avukat/); assert.match(t, /Baro üyesi değil/);
      await page.check('[data-ga-aday="aday1"]'); await page.check('[data-ga-aday="aday2"]'); await page.selectOption('#gaYmSure', '12');
      await tasma('ym'); await foto('7_ym');
      await page.click('#gaYmGonder'); await page.waitForFunction(() => calls.some(c => c.ad === 'baro_ym_anket_ac'));
      c = await son('baro_ym_anket_ac'); assert.deepEqual(c.args.p_adaylar, ['aday1', 'aday2']); assert.equal(c.args.p_saat, 12);
      await page.waitForFunction(() => !document.getElementById('modal'));
      // kendi anketini bitir
      await tab('acik');
      await page.click('[data-ga-kart="kurum:2"] [data-ga-kapat]'); await page.waitForSelector('#evet'); await page.click('#evet');
      await page.waitForFunction(() => calls.some(c => c.ad === 'kurum_anket_kapat')); c = await son('kurum_anket_kapat'); assert.equal(c.args.p_id, 2);

      /* ---------- 3) Gündem kartı, menü işaretleri, bildirim yönlendirmesi ---------- */
      const gh = await page.evaluate(() => window.sandikGundemHtml ? window.sandikGundemHtml() : '');
      assert.match(gh, /id="gaGundem"/); assert.match(gh, /Oyunu bekleyen 2 anket var/);
      assert.equal(await page.evaluate(() => window.SO_GOREV_ANKET.rolVar() && window.SO_GOREV_ANKET.bekleyen()), 2);

      /* ---------- 4) Büyükelçi: hizmet alanları ---------- */
      await page.evaluate((KATALOG) => {
        ROLLER = [{ makam: 'elci', unvan: 'Almanya Büyükelçisi', il_id: null, il: null, bakanlik: 'almanya', kasa: null, kasa_tl: null, programlar: JSON.parse(JSON.stringify(KATALOG.elci)) }];
        ACIK_PROG = []; D.yigin = []; gorevMasasiAc();
      }, KATALOG);
      await page.waitForFunction(() => /Almanya Büyükelçisi/.test((document.getElementById('gaMasa') || {}).innerText || '') && document.querySelectorAll('#gaMasa .dk-prog').length === 8);
      t = await page.locator('#gaMasa').innerText();
      for (const x of ['Büyükelçilik', 'Konsolosluk', 'Ticaret', 'Kültür ve Tanıtım', 'Konsolosluk günü', 'Yatırımcı buluşması', 'İhracatçılar için pazar raporu', 'Öğrenci ve akademisyen değişim programı', 'Büyükelçilik Dostluk Beratı'])
        assert.ok(t.toLocaleLowerCase('tr-TR').includes(x.toLocaleLowerCase('tr-TR')), `${w}: büyükelçi masasında "${x}" yok`);
      assert.equal(await page.locator('#gaMasa .ga-tab').count(), 0, 'tek makamda sekme olmaz');
      await tasma('masa_elci'); await foto('8_masa_elci');

      /* ---------- 5) Makamı olmayan oyuncu ---------- */
      await page.evaluate(() => { ROLLER = []; D.yigin = []; gorevMasasiAc(); });
      await page.waitForFunction(() => /Şu an bir makamın yok/.test((document.getElementById('gaMasa') || {}).innerText || ''));
      await tasma('masa_bos');
      await page.close();
    }
    assert.deepEqual(hatalar, [], 'sayfa hatası: ' + hatalar.join('\n'));
    console.log('gorev_anket_arayuz TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
