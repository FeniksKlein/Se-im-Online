// 22.12.2026 · Dernek Merkezi arayüz testi. Ağ yok; sahte RPC; kurgusal veri; 390 ve 320 px; başkan / üye / üye olmayan.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/dernek_merkezi_arayuz.js [ekran-klasoru]
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const htmlYol = process.env.HTML_PATH || path.join(__dirname, '../dist/index.html');
const html = fs.readFileSync(htmlYol, 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '');
const shot = process.argv[2], veri = require('./veri/gorunum_ornek.js');
(async () => {
  const browser = await chromium.launch({ headless: true }), hatalar = [];
  try {
    for (const w of [390, 320]) {
      const page = await browser.newPage({ viewport: { width: w, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR', timezoneId: 'Europe/Istanbul' });
      page.on('pageerror', e => hatalar.push(w + ': ' + e.message + ' ' + String(e.stack).split('\n').slice(0, 3).join(' | ')));
      await page.route('**/*', r => r.request().url() === 'http://oyun.test/' ? r.fulfill({ status: 200, contentType: 'text/html; charset=utf-8', body: html }) : r.abort());
      await page.goto('http://oyun.test/');
      await page.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_DERNEK_MERKEZI && window.SO_DERNEK_VITRINI_V2);
      await page.evaluate((v) => {
        const T = (dk) => new Date(Date.now() + dk * 60e3).toISOString(), k = (x) => JSON.parse(JSON.stringify(x));
        window.calls = []; window.ROL = 'baskan';
        const DJ = { id: 5, ad: 'Ege Doğa ve Yaşam Alanlarını Koruma Derneği', alan: 'cevre', alan_ad: 'Çevre' };
        const GOREV = [['baskan_yrd', 'Başkan Yardımcısı', 'Başkanın bütün yönetim işlerini yapabilir.'], ['sekreter', 'Genel Sekreter', 'Toplantı düzenler, üye oylaması açar.'], ['protokol', 'Dış İlişkiler ve Protokol Sorumlusu', 'İmza kampanyası başlatır.'], ['uye', 'Yönetim Kurulu Üyesi', 'Dernek adına açıklama yapar.']].map(g => ({ kod: g[0], ad: g[1], aciklama: g[2], sinir: 1, alanlar: [] }));
        const YAYIN = [{ id: 1, dernek: DJ, tur: 'rapor', baslik: 'Kıyı yönetimi karnesi', metin: 'Kıyılarımızdaki yapılaşmayı <b>üç ay</b> boyunca izledik.', uzun: true, hedef_tur: 'bakanlik', hedef_ad: 'Çevre, Şehircilik ve İklim Değişikliği Bakanlığı', puan: 4, yazan: 'Selin Aksoy', zaman: T(-90), okunma: 41, alkis: 12, alkisladim: false }, { id: 2, dernek: DJ, tur: 'odul', baslik: 'Yılın çevre gönüllüsü', metin: 'Bin fidan diken arkadaşımıza teşekkürler.', uzun: false, hedef_tur: 'kisi', hedef_ad: 'Mert Demir', puan: null, yazan: 'Ada', zaman: T(-900), okunma: 8, alkis: 3, alkisladim: true }];
        window.IMZA = [{ id: 3, dernek: DJ, baslik: 'Zeytinliklere maden ruhsatı verilmesin', metin: 'Zeytinlik alanlarda madencilik izninin geri çekilmesini talep ediyoruz.', muhatap_tur: 'cb', muhatap_ad: 'Cumhurbaşkanlığı', hedef: 100, imza: 63, bit: T(4000), zaman: T(-3000), durum: 'acik', imzaladim: false, yanitlayabilir: false }, { id: 4, dernek: DJ, baslik: 'Körfez temizlensin', metin: 'Arıtma tesisi yenilensin.', muhatap_tur: 'belediye', muhatap_ad: 'İzmir Belediyesi', hedef: 25, imza: 25, bit: T(100), zaman: T(-9000), durum: 'teslim', imzaladim: true, yanitlayabilir: true }];
        const merkez = () => { const uye = ROL !== null, bas = ROL === 'baskan'; return { id: 5, simdi: T(0), rolum: ROL, baskan_mi: bas, alanlarim: bas ? ['mali', 'yayin', 'protokol', 'toplanti', 'teskilat'] : [], gorevler: GOREV,
          kurul: { sinir: 4, liste: [{ kad: 'Ada', ad: 'Ada Yıldız', rol: 'baskan', gorev: 'baskan', gorev_ad: 'Başkan', il: 'İzmir', ek_alan: [] }, { kad: 'Selin', ad: 'Selin Aksoy', rol: 'yonetim', gorev: 'protokol', gorev_ad: 'Dış İlişkiler ve Protokol Sorumlusu', il: 'İzmir', ek_alan: ['yayin', 'mali'] }], teklifler: bas ? [{ id: 9, kad: 'mert', ad: 'Mert Demir', gorev: 'sekreter', gorev_ad: 'Genel Sekreter', son: T(3000) }] : null, teklifim: ROL === 'uye' ? { id: 11, gorev: 'sekreter', gorev_ad: 'Genel Sekreter', mesaj: 'Aramıza katıl', teklif_eden: 'Ada Yıldız', son: T(2000) } : null },
          sohbet: uye ? { kanal: 'dernek:5', okunmamis: 3, yk_kanal: bas ? 'dyk:5' : null, yk_okunmamis: bas ? 0 : null } : null, mali: { aidat: 250, odedim: false, odeyen: 7, uye: 18, degisim_at: null, odeyenler: [], kalemler: bas ? [{ tur: 'bagis', gelir: 52000, gider: 0 }, { tur: 'sube', gelir: 0, gider: 9000 }] : null },
          vitrin: { fiyat: { 1: 15000, 3: 40000, 7: 85000, yuva: 5 }, aktif: null }, takip: { ben: false, sayi: 34 }, yayinlar: k(YAYIN),
          toplantilar: uye ? [{ id: 21, tur: 'uye', baslik: 'Olağan üye toplantısı', gundem: '1. Açılış\n2. Şube planı', bas: T(-10), bit: T(35), canli: true, bitti: false, katildim: false, katilim: 6 }, { id: 22, tur: 'yk', baslik: 'Bütçe görüşmesi', bas: T(600), bit: T(645), canli: false, bitti: false, katilim: 0 }] : null,
          oylamalar: uye ? [{ id: 31, kapsam: 'uye', soru: 'Manisa’da şube açalım mı?', secenekler: ['Evet', 'Hayır', 'Kararsızım'], bit: T(900), bitti: false, oyum: null, oy_hakki: true, toplam: 9, sonuc: null }, { id: 32, kapsam: 'uye', soru: 'Logo değişsin mi?', secenekler: ['Evet', 'Hayır'], bit: T(-300), bitti: true, oyum: 1, oy_hakki: true, toplam: 10, sonuc: [7, 3], sonuc_kapali: false }, { id: 33, kapsam: 'uye', soru: 'Aidat artsın mı?', secenekler: ['Evet', 'Hayır'], bit: T(-300), bitti: true, oyum: 1, oy_hakki: true, toplam: 10, sonuc: null, sonuc_kapali: true }] : null, imza: k(IMZA).map(x => ({ ...x, yanitlayabilir: false })), randevular: [] }; };
        const D1 = { id: 5, ad: DJ.ad, alan: 'cevre', alan_ad: 'Çevre', merkez: 'İzmir', baskan: 'Ada', uye: 18, sube: 3 };
        window.PROFIL = v.profil;
        API = { rpc: async (ad, a) => { calls.push({ ad, a });
          if (ad === 'dernekler') return [{ ...D1, uyesiyim: ROL !== null }];
          if (ad === 'dernek_akis') return { protestolar: [], aciklamalar: [] };
          if (ad === 'dernek_detay') return { ...D1, amac: 'Kıyılarımızı korumak.', kapali: false, kurulus: T(-50000), rolum: ROL, yetkili: ROL === 'baskan', kasa: ROL ? 184250 : null, uyeler: [{ kad: 'Ada', il: 'İzmir', rol: 'baskan', il_id: 35 }], subeler: [{ il_id: 35, il: 'İzmir', merkez: true }], sube_ucretleri: { 1: 1, 2: 2, 3: 3 }, hareketler: null, eylemler: [] };
          if (ad === 'dernek_merkez') return merkez();
          if (ad === 'dernek_ozetim') return { teklifler: ROL === 'uye' ? [{ id: 11, dernek: DJ, gorev_ad: 'Genel Sekreter', mesaj: null, teklif_eden: 'Ada Yıldız', son: T(2000) }] : [], sohbetler: [], vitrin: [{ dernek: DJ, slogan: 'Denizimiz için yan yana, omuz omuza!', bit: T(900), uye: 18, uyesiyim: true }, { dernek: { id: 6, ad: 'Patili Dostlar' }, slogan: 'Bir kap su bir kap mama', bit: T(900), uye: 4 }], imza: k(IMZA), yayin: k(YAYIN), takip: [] };
          if (ad === 'dernek_yayinlar') return k(YAYIN);
          if (ad === 'dernek_yayin_oku') return { ...k(YAYIN[0]), kaldirabilir: ROL === 'baskan', mod: false };
          if (ad === 'dernek_yayin_alkis') return { ...k(YAYIN[0]), alkis: 13, alkisladim: true };
          if (ad === 'dernek_takip_et') return { ben: a.p_takip, sayi: 35 };
          if (ad === 'dernek_imzala') { IMZA[0].imzaladim = true; IMZA[0].imza++; return k(IMZA[0]); }
          if (ad === 'dernek_imza_yanit') { Object.assign(IMZA[1], { durum: 'yanitlandi', yanit: a.p_metin, yanit_sonuc: a.p_sonuc, yanitlayabilir: false, yanitlayan: 'Deniz' }); return k(IMZA[1]); }
          if (ad === 'dernek_toplanti_katil') return { kanal: 'dernek:5', canli: true, bit: T(30), baslik: 'x' };
          if (ad === 'dernek_yk_teklif_yanit') return { tamam: true, kabul: a.p_kabul, dernek_id: 5, dernek: DJ.ad, gorev_ad: 'Genel Sekreter' };
          if (ad === 'randevu_muhataplar') return a.p_grup === 'kisi' ? [{ tur: 'kisi', ref: 'mert', ad: 'Mert Demir', unvan: 'Vatandaş' }] : [{ tur: 'cb', ref: '0', ad: 'Cumhurbaşkanlığı', yetkili: 'Enver', bos: false }, { tur: 'bakanlik', ref: 'cevre', ad: 'Çevre Bakanlığı', bos: true }];
          if (/^dernek_/.test(ad)) { if (window.HATA) throw new Error(window.HATA); return merkez(); }
          if (ad === 'sohbet_oku') return { baslik: DJ.ad, mesajlar: [], yazabilir: true };
          if (ad === 'rozetler') return { bildirim: 0, ozel: 0, sohbet: 0 };
          return v.rpc[ad] ?? null; } };
        D.durum = { profil: PROFIL, okunmamis: { bildirim: 0, ozel: 0, sohbet: 0 } };
      }, veri);
      const bekle = (n) => page.waitForTimeout(n || 250);
      const denet = async (ad) => {
        const r = await page.evaluate(() => { const kok = document.querySelector('#modal .modal') || document.getElementById('icerik'), tas = [], kucuk = [];
          kok.querySelectorAll('*').forEach(e => { const b = e.getBoundingClientRect(); if (b.width && b.right > innerWidth + 1 && !e.closest('.dm-vt,.dv-alanlar,.segment')) tas.push(e.className + ':' + (e.textContent || '').slice(0, 30)); });
          kok.querySelectorAll('button[data-dm],.dm-b').forEach(e => { const b = e.getBoundingClientRect(); if (b.height && b.height < 43.5) kucuk.push(e.textContent + b.height); });
          return { tas, kucuk, url: /https?:|github/i.test(kok.innerText), undef: /undefined|NaN|\[object/.test(kok.innerText) }; });
        assert.deepEqual(r.tas, [], ad + ' taşma ' + w); assert.deepEqual(r.kucuk, [], ad + ' küçük düğme'); assert.ok(!r.url && !r.undef, ad + ' metin');
        if (shot) { const h = await page.evaluate(() => { const m = document.querySelector('#modal .modal'), i = document.getElementById('icerik'); return Math.min(3400, Math.max(844, (m || i).scrollHeight + 170)); }); await page.setViewportSize({ width: w, height: h }); await bekle(120); await page.screenshot({ path: path.join(shot, ad + '_' + w + '.png') }); await page.setViewportSize({ width: w, height: 844 }); }
      };
      const tik = async (s) => { await page.evaluate((s) => { const e = document.querySelector(s); if (!e) throw new Error('yok: ' + s); e.click(); }, s); await bekle(); };
      const son = (ad) => page.evaluate((ad) => { const l = calls.filter(c => c.ad === ad); return l.length ? l[l.length - 1].a : null; }, ad);
      const var_ = (s) => page.evaluate((s) => !!document.querySelector(s), s);

      // Ana sayfa
      await page.evaluate(() => sekmeAc('dernek')); await bekle(600); await denet('1_ana');
      assert.ok(await var_('#dmKok .dm-vt'), 'vitrin'); assert.ok(await var_('#dmKok [data-dm="imza-yanit"]'), 'yanıt bekleyen kampanya');
      await tik('#dmKok [data-dm="imza-yanit"]'); await page.fill('#dmMetin', 'Talebinizi olumlu karşılıyoruz, çalışma başladı.'); await denet('1b_yanit'); await tik('[data-dm-gonder]'); assert.equal((await son('dernek_imza_yanit')).p_sonuc, 'olumlu');
      assert.ok(!await var_('#modal'), 'pencere kapanır');
      await tik('[data-dm="kampanyalar"]'); await denet('2_kampanyalar'); await tik('[data-dm="imzala"]'); assert.equal((await son('dernek_imzala')).p_id, 3); if (process.env.DBG) console.log(await page.evaluate(() => [document.getElementById('icerik').innerText.slice(0, 900), D.yigin.length, (document.querySelector('.toast')||{}).textContent])); assert.ok(!await var_('[data-dm="imzala"]'), 'imzadan sonra düğme kalkar');
      await page.evaluate(() => geriGit()); await bekle(); await tik('[data-dm="yayinlar"]'); await denet('3_yayinlar');
      await tik('[data-dm="yayin-oku"]'); await denet('4_yayin'); assert.ok(!await var_('#dmYayin p b b'), 'HTML kaçışı'); await tik('#dmAlkis'); assert.match(await page.textContent('#dmAlkis'), /Alkışladın · 13/);
      // Başkan
      await page.evaluate(() => sekmeAc('dernek')); await bekle(); await page.evaluate(() => dvDernekAc(5)); await bekle(600); await denet('5_dernek_baskan');
      assert.equal(await page.evaluate(() => document.querySelectorAll('#dmKap .dm-kr').length), 8, 'başkan 8 bölüm');
      await tik('#dmKap [data-dm="takip"]'); assert.match(await page.textContent('#dmKap [data-dm="takip"]'), /Takiptesin · 35/);
      await tik('#dmKap [data-dm="b:kurul"]'); await denet('6_kurul');
      await tik('[data-dm="gorev"]'); await denet('6b_gorev'); await tik('[data-dm-gonder]'); assert.deepEqual((await son('dernek_yk_gorev_ver')).p_ek.sort(), ['mali', 'yayin']);
      await tik('[data-dm="teklif"]'); await tik('[data-dm-gonder]'); assert.match(await page.textContent('.dm-ht'), /oyuncu seç/); await page.fill('#dmAra', 'mert'); await bekle(600); await tik('#dmSonuc input'); await denet('6c_davet'); await tik('[data-dm-gonder]'); assert.equal((await son('dernek_yk_teklif_gonder')).p_kad, 'mert');
      await page.evaluate(() => geriGit()); await bekle(); await tik('#dmKap [data-dm="b:gundem"]'); await denet('7_gundem');
      await tik('[data-dm="toplanti"]'); await page.fill('#dmBaslik', 'Deneme toplantısı'); await denet('7b_toplanti'); await tik('[data-dm-gonder]'); assert.match((await son('dernek_toplanti_ac')).p_bas, /^\d{4}-\d\d-\d\dT\d\d:\d\d:00\+03:00$/);
      await tik('[data-dm="oylama"]'); await page.fill('#dmSoru', 'Şube açalım mı?'); await denet('7c_oylama'); await tik('[data-dm-gonder]'); assert.match(await page.textContent('.dm-ht'), /kimin göreceğini/); await page.selectOption('#dmGizli', '1'); await page.evaluate(() => { window.HATA = 'Dernekte aynı anda en çok 2 açık oylama olabilir.'; }); await tik('[data-dm-gonder]'); assert.match(await page.textContent('.dm-ht'), /en çok 2/); await page.evaluate(() => { window.HATA = null; }); await tik('[data-dm-gonder]'); assert.deepEqual((await son('dernek_oylama_ac')).p_secenekler, ['Evet', 'Hayır']); assert.equal((await son('dernek_oylama_ac')).p_gizli, true);
      await tik('[data-dm="oy"]'); await tik('#evet'); assert.deepEqual(await son('dernek_oylama_oy'), { p_id: 31, p_secenek: 1 });
      await page.evaluate(() => geriGit()); await bekle(); await tik('#dmKap [data-dm="b:yayin"]'); await tik('[data-dm="yayin-yaz"]'); await page.selectOption('#dmTur', 'rapor'); await page.selectOption('#dmHg', 'devlet'); await bekle(); await tik('#dmHl input'); await page.fill('#dmBaslik', 'Rapor'); await page.fill('#dmMetin', 'Metin'); await denet('8_rapor'); await tik('[data-dm-gonder]');
      assert.deepEqual(await son('dernek_yayin_yaz'), { p_dernek: 5, p_tur: 'rapor', p_baslik: 'Rapor', p_metin: 'Metin', p_hedef_tur: 'cb', p_hedef_ref: '0', p_puan: 5 });
      await page.evaluate(() => { IMZA.splice(0, 1); geriGit(); }); await bekle(400); await tik('#dmKap [data-dm="b:imza"]'); await tik('[data-dm="imza-ac"]'); await page.selectOption('#dmHg', 'il'); await bekle(); assert.ok(await page.evaluate(() => document.querySelectorAll('#dmHil option').length) >= 81, '81 il'); await tik('#dmHl input'); await page.fill('#dmBaslik', 'Kampanya başlığı'); await page.fill('#dmMetin', 'Talep'); await denet('9_imza'); await tik('[data-dm-gonder]'); assert.equal((await son('dernek_imza_ac')).p_hedef, 50);
      await page.evaluate(() => geriGit()); await bekle(); await tik('#dmKap [data-dm="b:mali"]'); await denet('10_mali'); await tik('[data-dm="aidat"]'); await page.fill('#dmTutar', '300'); await tik('[data-dm-gonder]'); assert.equal((await son('dernek_aidat_belirle')).p_tutar, 300);
      await tik('[data-dm="vitrin"]'); await page.fill('#dmSlogan', 'Birlikte güçlüyüz'); await denet('10b_vitrin'); await tik('[data-dm-gonder]'); assert.equal((await son('dernek_vitrin_al')).p_gun, 1); await tik('[data-dm="aidat-ode"]'); await tik('#evet'); assert.ok(await son('dernek_aidat_ode'));
      await page.evaluate(() => geriGit()); await bekle(); await tik('#dmKap [data-dm="salon"]'); await bekle(400); assert.equal((await son('sohbet_oku')).p_kanal, 'dernek:5');
      // Üye
      await page.evaluate(() => { ROL = 'uye'; sekmeAc('dernek'); }); await bekle(500); await page.evaluate(() => dvDernekAc(5)); await bekle(700); await denet('11_dernek_uye');
      assert.ok(!await var_('#dmKap [data-dm="yksohbet"]'), 'üye yönetim odasını görmez'); await tik('#dmKap [data-dm="teklif-kabul"]'); assert.deepEqual(await son('dernek_yk_teklif_yanit'), { p_teklif: 11, p_kabul: true });
      await tik('#dmKap [data-dm="b:gundem"]'); assert.ok(!await var_('[data-dm="toplanti"],[data-dm="oylama"]'), 'üye toplantı/oylama açamaz');
      // Üye olmayan
      await page.evaluate(() => { ROL = null; sekmeAc('dernek'); }); await bekle(500); await page.evaluate(() => dvDernekAc(5)); await bekle(700); await denet('12_dernek_yabanci');
      assert.ok(!await var_('#dmKap [data-dm="sohbet"],#dmKap [data-dm="b:gundem"],#dmKap [data-dm="b:mali"]'), 'yabancı üyeye özel bölüm görmez'); assert.ok(await var_('#dmKap [data-dm="basrandevu"]'));
      await page.close();
    }
    assert.deepEqual(hatalar, []); console.log('dernek merkezi arayüz testi TAMAM');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exit(1); });
