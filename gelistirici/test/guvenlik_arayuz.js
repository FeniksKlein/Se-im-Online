// Şeffaflık (parti kasa defteri, yönetim hediyeleri) ve MASAK paneli. Ağ yok; yerel veritabanından alınmış gerçek RPC çıktıları.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node test/guvenlik_arayuz.js [ekran_goruntusu_klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), vm = require('vm'), assert = require('assert/strict');
const html = fs.readFileSync(process.env.HTML_PATH || path.join(__dirname, '../dist/index.html'), 'utf8');
for (const m of html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)) new vm.Script(m[1]);
const FX = JSON.parse(fs.readFileSync(path.join(__dirname, 'veri/guvenlik_ornek.json'), 'utf8'));
const shot = process.argv[2];
(async () => {
  const browser = await chromium.launch({ headless: true, ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}) });
  try {
    for (const w of [320, 390, 768]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: w < 700, locale: 'tr-TR' });
      const errors = []; page.on('pageerror', e => errors.push(e.message));
      await page.route('**/*', r => r.abort());
      await page.setContent(html.replace(/<script src="https:[^"]+"><\/script>/g, ''));
      await page.evaluate((FX) => {
        window.calls = []; window.FX = FX;
        API = { rpc: async (ad, args) => {
          calls.push({ ad, args });
          if (ad === 'parti_kasa_defteri') return FX.defter;
          if (ad === 'partiler') return FX.partiler;
          if (ad === 'yonetim_hediyeleri') return FX.hediye;
          if (ad === 'admin_masak') return args.p_durum === 'el_koyuldu' ? FX.masak_el : FX.masak;
          if (ad === 'masak_liste') { const k = args.p_durum === 'el_koyuldu' ? FX.masak_el : FX.masak;
            return { ...k, yonetici: true, toplam: 64, offset: args.p_offset || 0, limit: 30, endeks: 1.01, mali_sinir: { var: true, tek: 72, cift: 720 },
              ayar: { ...k.ayar, masak_havale_esik: 250000, masak_devir_esik: 500000 }, tur_sayilar: { ihale_kayirma: 1, parti_harcama: 1, buyuk_havale: 3 },
              turler: { ihale_kayirma: 'Aynı partiye ihale', parti_harcama: 'Büyük parti harcaması', buyuk_havale: 'Büyük para transferi', hesap_bosaltma: 'Hesabı boşaltma' },
              kayitlar: k.kayitlar.map((x, i) => ({ ...x, tur_ad: null, banka: 125000, karsi_para: 4200, dondurulmus: false, benimle_ilgili: false, karar_veren: x.durum === 'yeni' ? null : 'Gorevli',
                risk: x.durum === 'yeni' ? { puan: 72, seviye: 'yuksek', nedenler: ['2 açık dosya', '30 günde 1 el koyma', 'aynı cihazda 1 hesap daha', '7 günde 1.592.375 ₺ aktarım hacmi'] } : null,
                inceleyen: i === 1 ? 'BaskaGorevli' : null, bende: false, gecmis: [{ islem: 'yeniden_ac', yapan: null, zaman: '2030-01-21T00:00:00+03:00', ayrinti: { neden: 'Finans Masası dışından verilen temiz kararı geçersiz sayıldı' } }] })) }; }
          if (ad === 'masak_ustlen') return { tamam: true };
          if (ad === 'masak_geri_al') return { tamam: true, iade: 437305 };
          if (ad === 'masak_riskli') return { liste: [{ kad: 'CokUzunKullaniciAdiOlanOyuncu', ad_soyad: 'Uzunca Bir Ad Soyadlıoğlu Karamehmetoğulları', cuzdan: 3931000, banka: 125000, kapali: true, risk: { puan: 72, seviye: 'yuksek', nedenler: ['2 açık dosya', '30 günde 1 el koyma'] } }, { kad: 'Diger', ad_soyad: null, cuzdan: 10, banka: 0, kapali: false, risk: { puan: 34, seviye: 'orta', nedenler: ['1 açık dosya'] } }] };
          if (ad === 'masak_aglar') return { gun: args.p_gun, alt: 20110, aglar: [{ uye_sayisi: 32, toplam: 3652688, aktarim: 69, karsilikli: 7, yeni_hesap: 4, kapali: 6,
            uyeler: [{ kad: 'Silinmis_DD4333', hacim: 1572375, yeni: false, kapali: true }, { kad: 'CokUzunKullaniciAdiOlanOyuncu', hacim: 722005, yeni: true, kapali: false }, { kad: 'Cem', hacim: 470000, yeni: false, kapali: false }],
            baglar: [{ a: 'Silinmis_AF3F8F', b: 'Silinmis_DD4333', n: 2, ab: 841250, ba: 0 }, { a: 'CokUzunKullaniciAdiOlanOyuncu', b: 'BuyukNapolyonBonapart', n: 9, ab: 16000, ba: 322008 }] }] };
          if (ad === 'masak_para_izi') return { kad: args.p_kad, gun: 7, yon: args.p_yon, alt: 5027, kenarlar: [
            { seviye: 1, gonderen: args.p_kad, alici: 'CokUzunKullaniciAdiOlanOyuncu', tutar: 266000, adet: 2, son: '2030-01-20T10:00:00+03:00', geri_donus: false, yeni_hesap: true, kapali: true, bagli: true },
            { seviye: 2, gonderen: 'CokUzunKullaniciAdiOlanOyuncu', alici: args.p_kad, tutar: 271010, adet: 5, son: '2030-01-20T11:00:00+03:00', geri_donus: true, yeni_hesap: false, kapali: false, bagli: false }] };
          if (ad === 'masak_mali_dosya') return { kad: args.p_kad, ad_soyad: 'Uzunca Bir Ad Soyadlıoğlu', olusturma: '2030-01-10T00:00:00+03:00', son_gorulme: '2030-01-21T00:00:00+03:00', kapali: false, parti: 'CYP', gun: args.p_gun,
            cuzdan: 3931000, banka_vadesiz: 125000, banka_toplam: 2125000, ozel_banka: 40000, kredi_borc: 820000, kredi_takip: true, dondurulmus: false,
            sirketler: [{ ad: 'Ana Market Sanayi ve Ticaret Anonim Şirketi', sektor: 'ticaret', kasa: 412345, sermaye: 2000000 }],
            toplam: { giris: 12804560, cikis: 9412300, adet: 217 }, kalemler: [{ tur: 'sirket', giris: 2804560, cikis: 0, adet: 3 }, { tur: 'banka', giris: 2000000, cikis: 5000000, adet: 12 }, { tur: 'bilinmeyen_kalem_turu', giris: 0, cikis: 1200, adet: 1 }],
            karsi_taraflar: [{ kad: 'CokUzunKullaniciAdiOlanOyuncu', gonderdi: 1266000, aldi: 2271010, adet: 23, bagli: true, yeni: true }, { kad: 'Diger', gonderdi: 0, aldi: 10000, adet: 1, bagli: false, yeni: false }],
            buyuk_hareketler: [{ tur: 'sirket', tutar: 2804560, aciklama: 'MEÇ Organizasyon genel kurul temettüsü (%15 stopaj kesildi)', zaman: '2030-01-20T10:00:00+03:00' }, { tur: 'banka', tutar: -3000000, aciklama: 'Bankaya yatırıldı (vadesiz hesap)', zaman: '2030-01-20T11:00:00+03:00' }],
            bagli: [{ kad: 'AltHesap', kapali: true, olusturma: '2030-01-19T00:00:00+03:00' }],
            masak: [{ id: 5, tur_ad: 'Büyük para transferi', tutar: 421125, aciklama: 'Ana, Diger adlı oyuncuya tek seferde 421.125 ₺ gönderdi.', durum: 'el_koyuldu', zaman: '2030-01-21T00:00:00+03:00', el_koyulan: 400000, taraf: 'karsi' }] };
          if (ad === 'masak_dosya_ac') return { tamam: true, id: 99 };
          if (ad === 'mod_kisit_uygula') return {};
          if (ad === 'masak_ayar_kaydet') return {};
          if (ad === 'admin_masak_karar') return FX.masak;
          throw new Error('Beklenmeyen RPC: ' + ad);
        } };
        D.durum = { profil: { il_id: 35, kad: 'Diger', parti: null, makamlar: [], cuzdan: { para: 1 } } };
      }, FX);
      const sec = (s) => page.locator(s);
      const tik = async (s) => { await sec(s).first().click(); await page.waitForTimeout(100); };
      const tasmaYok = async (ad) => { const t = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth); assert.ok(t <= 1, `${ad} ${w}px yatay taşma ${t}px`); };
      const foto = async (ad) => { if (shot) await page.screenshot({ path: path.join(shot, `${ad}_${w}.png`) }); };

      await page.evaluate(() => { GV.sekme = 'parti'; GV.parti = null; ekranAc(seffaflikEkrani); }); await page.waitForSelector('.pz-grid');
      let t = await sec('#icerik').textContent(); assert.match(t, /Kasa defteri/); assert.match(t, /30 günde çıkan/);
      await tasmaYok('defter'); await foto('seffaflik_defter');
      // 01.01.2027: Yönetim hediyeleri yalnız yöneticide
      await page.evaluate(() => { window._yon = D.durum.profil.yonetici; D.durum.profil.yonetici = false; GV.sekme = 'hediye'; return seffaflikEkrani(); }); await page.waitForSelector('.pz-grid');
      t = await sec('#icerik').textContent(); assert.doesNotMatch(t, /hediye/i); assert.equal(await page.locator('#icerik .segment').count(), 0); await foto('seffaflik_oyuncu');
      await page.evaluate(() => { D.durum.profil.yonetici = true; return seffaflikEkrani(); }); await page.waitForSelector('#icerik .segment');
      await tik('.segment button:nth-child(2)'); await page.waitForTimeout(150);
      t = await sec('#icerik').textContent(); assert.match(t, /Yönetimin dağıttığı para/); assert.match(t, /el koyma/i);
      await foto('seffaflik_hediye'); await page.evaluate(() => { D.durum.profil.yonetici = window._yon; });

      await page.evaluate(() => { GV.masakDurum = 'yeni'; ekranAc(masakEkrani); }); await page.waitForSelector('.segment');
      t = await sec('#icerik').textContent(); assert.match(t, /Şüpheli işlem incelemesi/);
      await tasmaYok('masak'); await foto('masak');
      assert.match(t, /Büyük para transferi \(3\)/); assert.match(t, /banka vadesiz/); assert.match(t, /Toplam 64 kayıt/);
      await tik('[data-gvk="ihtar"]'); await page.fill('#gvNot', 'kısa'); await tik('#gvOnay');
      assert.match(await sec('.toast').textContent(), /10 karakter/);
      await page.fill('#gvNot', 'Karşılıklı al-sat yapmayın, uyarı.'); await tik('#gvOnay'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'admin_masak_karar')); assert.equal(c.args.p_karar, 'ihtar'); }
      await tik('[data-gvt="buyuk_havale"]'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.filter(x => x.ad === 'masak_liste').pop()); assert.equal(c.args.p_tur, 'buyuk_havale'); assert.equal(c.args.p_offset, 0); }
      await page.fill('#gvAra', 'ana'); await tik('#gvAraBtn'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.filter(x => x.ad === 'masak_liste').pop()); assert.equal(c.args.p_ara, 'ana'); }
      await tik('#gvSonra'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.filter(x => x.ad === 'masak_liste').pop()); assert.equal(c.args.p_offset, 30); }
      await tik('#gvDosyaAc'); await page.fill('#gvDKad', 'Ana'); await page.fill('#gvDNot', 'kısa'); await tik('#gvDOnay');
      assert.match(await sec('.toast').textContent(), /15 karakter/);
      await tasmaYok('dosya_ac'); await foto('masak_dosya_ac');
      await page.fill('#gvDNot', 'Şirket kasasından açıklanamayan büyük çekim yapıyor.'); await tik('#gvDOnay'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'masak_dosya_ac')); assert.equal(c.args.p_kad, 'Ana'); assert.equal(c.args.p_tutar, null); }
      await tik('#gvEsik'); await tasmaYok('esik'); await foto('masak_esik'); await tik('#gvEOnay'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'masak_ayar_kaydet')); assert.equal(c.args.p_havale, 250000); }
      await tik('[data-gvdon]'); await tasmaYok('dondur'); await page.fill('#gvSNot', 'İnceleme bitene kadar para çıkışı durduruldu.'); await tik('#gvSOnay'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'mod_kisit_uygula')); assert.equal(c.args.p_kod, 'mali'); assert.equal(c.args.p_saat, 24); }
      t = await sec('#icerik').textContent(); assert.match(t, /Yüksek risk · 72\/100/); assert.match(t, /BaskaGorevli üstlendi/); assert.match(t, /Dosya geçmişi/);
      await tik('[data-gvust]'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'masak_ustlen')); assert.equal(c.args.p_birak, false); }
      await tik('#gvRisk'); await page.waitForTimeout(200); t = await sec('#icerik').textContent(); assert.match(t, /En riskli oyuncular/); assert.match(t, /Orta risk/);
      await tasmaYok('risk'); await foto('masak_risk');
      await tik('[data-gvizi]'); await page.waitForTimeout(200); t = await sec('#icerik').textContent(); assert.match(t, /Doğrudan gönderdikleri/); assert.match(t, /geri dönüş/);
      await tasmaYok('para_izi'); await foto('masak_para_izi');
      await tik('[data-gvy="giris"]'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.filter(x => x.ad === 'masak_para_izi').pop()); assert.equal(c.args.p_yon, 'giris'); }
      await page.evaluate(() => { GV.iziYon = 'cikis'; geriGit(); geriGit(); }); await page.waitForTimeout(250);
      await tik('#gvAglar'); await page.waitForTimeout(200); t = await sec('#icerik').textContent(); assert.match(t, /Ağ 1 · 32 kişi/); assert.match(t, /\+29 kişi daha/);
      await tasmaYok('aglar'); await foto('masak_aglar');
      await page.evaluate(() => geriGit()); await page.waitForTimeout(250);
      await tik('[data-gvmali]'); await page.waitForSelector('.pz-grid');
      t = await sec('#icerik').textContent(); assert.match(t, /Para akışı/); assert.match(t, /Kredi borcu takipte/); assert.match(t, /aynı cihaz/); assert.match(t, /MASAK geçmişi/);
      await tasmaYok('mali_dosya'); await foto('masak_mali_dosya');
      await tik('[data-gvg="30"]'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.filter(x => x.ad === 'masak_mali_dosya').pop()); assert.equal(c.args.p_gun, 30); }
      await page.evaluate(() => { const b = [...document.querySelectorAll('#icerik button:not(.segment button), #icerik input, #icerik select')].filter(x => x.offsetParent && x.getBoundingClientRect().height < 39); if (b.length) throw new Error('Küçük dokunma alanı: ' + b[0].outerHTML.slice(0, 120)); });
      await page.evaluate(() => { GV.masakDurum = 'el_koyuldu'; masakEkrani(); }); await page.waitForTimeout(150);
      assert.match(await sec('#icerik').textContent(), /El konuldu/);
      await tik('[data-gvgeri]'); await page.fill('#gvGNot', 'Yetkisiz verilen karar geri alındı.'); await tik('#gvGOnay'); await page.waitForTimeout(150);
      { const c = await page.evaluate(() => calls.find(x => x.ad === 'masak_geri_al')); assert.equal(c.args.p_sonuc, 'yeni'); }

      await page.evaluate(() => iskelet('Ekonomi merkezi', '<div class="br-git"></div>', {}));
      assert.equal(await sec('.br-git .gv-git').count(), 1);
      await page.evaluate(() => iskelet('Yönetici paneli', '<div></div>', {}));
      assert.equal(await sec('.gv-ek').count(), 1);
      assert.deepEqual(errors, [], `${w}px sayfa hataları`);
      await page.close();
      console.log(`  ✓ ${w}px: parti kasa defteri, yönetim hediyeleri, MASAK listesi (tür, arama, sayfa), karar, dosya açma, eşikler, para çıkışını durdurma, mali dosya, giriş noktaları`);
    }
    console.log('guvenlik_arayuz: tamam');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
