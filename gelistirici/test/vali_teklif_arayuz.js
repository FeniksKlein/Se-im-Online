// Valilik teklifi arayüz testi (sahte RPC; 390 ve 320 px) — 31.12.2026
// Adayın kartı (kayıplar, kabul, ret), Cumhurbaşkanının atama ekranı (teklif gönder, geri çek, görevdeki vali hemen atanır), Gündem satırı; taşma.
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/vali_teklif_arayuz.js   (önce node build/derle.js)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path'), assert = require('assert/strict');
const KOK = process.env.KOK_DIZIN || path.join(__dirname, '../dist'), RESIM = process.env.RESIM;
(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: process.env.CHROME || undefined }), hatalar = [];
  for (const gen of [390, 320]) {
    const page = await browser.newPage({ viewport: { width: gen, height: 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' });
    page.on('pageerror', e => hatalar.push(gen + ': ' + e.message.slice(0, 300)));
    await page.route('**/*', r => { const u = new URL(r.request().url()); if (u.hostname !== 'oyun.test') return r.abort();
      const f = path.join(KOK, decodeURIComponent(u.pathname === '/' ? '/index.html' : u.pathname)); if (!fs.existsSync(f)) return r.fulfill({ status: 404, body: '' });
      r.fulfill({ status: 200, body: fs.readFileSync(f), contentType: f.endsWith('.html') ? 'text/html' : 'application/octet-stream' }); });
    await page.goto('http://oyun.test/index.html');
    await page.waitForFunction(() => typeof window.valilikEkrani === 'function' && typeof iskelet === 'function', null, { timeout: 30000 });
    await page.evaluate(() => {
      const s = h => new Date(Date.now() + h * 3600e3).toISOString(); window.calls = []; window.CB = false; window.TEK = [];
      window.BEN = { id: 7, il_id: 74, il: 'Bartın', makam: 'Cumhurbaşkanı', eden: 'Ada Yılmaz', son: s(23.4), kayip: ['genel başkanlığın (TÜİP)', 'parti üyeliğin (TÜİP)', 'sendika başkanlığın (Çok Uzun Adlı Anadolu Emekçileri Sendikası)'], ikamet: 'Antalya', avukat: true };
      API = { rpc: async (ad, a) => { calls.push({ ad, a });
        const durum = () => ({ simdi: s(0), harc: 25000, hesap_uygun: true, cb: CB, gunluk_maas: 10722, akademi: { sinav_gecildi: s(-50), son_puan: 20, deneme: 1 }, havuz: { durum: 'aday', atama_sayisi: 0, giris: s(-40) }, gorevim: null,
          teklifim: CB ? null : BEN, teklifler: CB ? TEK : [], adaylar: [{ kad: 'Orhan', ev_il: 'Antalya', giris: s(-9) }, { kad: 'Deniz', ev_il: 'İzmir', giris: s(-9) }, { kad: 'Kerem', il: 'Ankara', ev_il: 'Ankara', giris: s(-90) }],
          valiler: [{ il_id: 6, il: 'Ankara', vali: 'Kerem', bas: s(-20) }, { il_id: 74, il: 'Bartın', vali: 'Hamit', bas: s(-20) }], iller: [{ id: 6, ad: 'Ankara' }, { id: 74, ad: 'Bartın' }, { id: 35, ad: 'İzmir' }], gecmis: [] });
        if (ad === 'vali_durum') return durum();
        if (ad === 'vali_teklif_yanit') { BEN = null; return durum(); }
        if (ad === 'vali_ata') { if (a.p_kad !== 'Kerem') TEK = [{ id: 9, il_id: a.p_il, il: 'Bartın', kad: a.p_kad, makam: 'Cumhurbaşkanı', son: s(24) }]; return durum(); }
        if (ad === 'vali_teklif_geri') { TEK = []; return durum(); }
        if (ad === 'vali_kararname_durum') return null; if (/liste|lar$|ler$|lerim$|listesi|durumlari/.test(ad)) return []; return ad === 'valilik_butce' || ad === 'vali_yetki_durum' ? null : {}; } };
      D.durum = { profil: { id: 'x', kad: 'Orhan', il_id: 7, cuzdan: {} }, takvim: [], simdi: s(0), ulke: {}, okunmamis: { bildirim: 0, ozel: 0 } };
      window.onayla = async (b, m, d) => { window.SON = { b, m, d }; return true; }; try { onayla = window.onayla; } catch (_) {}
    });
    const temiz = () => page.evaluate(() => document.querySelectorAll('#modal,.modal-arka').forEach(x => x.remove())); // tanıtım ipucu penceresi
    const ac = () => page.evaluate(async () => { document.querySelectorAll('#giris').forEach(x => x.remove()); await ekranAc(valilikEkrani); });
    await ac(); await page.waitForSelector('#vlTeklif', { timeout: 8000 });
    const kart = await page.innerText('#vlTeklif');
    for (const p of ['Bartın Valiliği teklifi', 'genel başkanlığın (TÜİP)', '23 saat', 'Antalya', 'avukatlık']) assert.ok(kart.includes(p), gen + ' kartta yok: ' + p + '\n' + kart);
    const tas = () => page.evaluate(() => [...document.querySelectorAll('#vlKok *')].filter(x => x.offsetParent && x.getBoundingClientRect().right > innerWidth + 1 && !x.closest('.kx-sek,[class*=sek],svg')).slice(0, 3).map(x => x.className || x.tagName));
    assert.deepEqual(await tas(), [], gen + ' taşma');
    if (RESIM) { await page.waitForTimeout(4500); await page.locator('#vlTeklif').scrollIntoViewIfNeeded(); await temiz(); await page.screenshot({ path: `${RESIM}/aday_${gen}.png` }); }
    await page.evaluate(() => document.querySelector('#vlTeklif .btn.altin').click()); await page.waitForFunction(() => !document.getElementById('vlTeklif'));
    let v = await page.evaluate(() => ({ s: SON, c: calls.filter(x => x.ad === 'vali_teklif_yanit') })); assert.deepEqual(v.c[0].a, { p_id: 7, p_kabul: true }); assert.ok(v.s.m.includes('geri alınamaz') && v.s.m.includes('genel başkanlığın'));
    // Cumhurbaşkanı
    await page.evaluate(() => { CB = true; window._vlIlkSekme = 'atama'; window._vlSecIl = null; }); await ac(); await page.waitForSelector('#vlAdayListe .vla-oge');
    await page.evaluate(() => { vlAtaFiltre('il', 'hepsi'); vlAdaySec('Orhan'); vlIlSec(74); });
    assert.equal(await page.innerText('#vlAtaDug'), 'Valilik teklif et'); const oz = await page.innerText('#vlAtaOzet'); assert.ok(/Önce teklif gider/.test(oz) && /Hamit görevinde kalır/.test(oz), oz);
    if (RESIM) { await page.locator('#vlAtaDug').scrollIntoViewIfNeeded(); await temiz(); await page.screenshot({ path: `${RESIM}/cb_${gen}.png` }); }
    await temiz(); await page.evaluate(() => document.getElementById('vlAtaDug').click()); await page.waitForFunction(() => /Cevap bekleyen teklifler/.test(document.getElementById('vlKok').innerText)); assert.ok((await page.evaluate(() => SON.d)) === 'Teklif gönder');
    assert.deepEqual(await tas(), [], gen + ' taşma cb');
    await page.evaluate(() => vlTeklifGeri(9)); await page.waitForFunction(() => !/Cevap bekleyen teklifler/.test(document.getElementById('vlKok').innerText));
    await page.waitForSelector('#vlAdayListe'); await page.evaluate(() => { vlAtaFiltre('aday', 'hepsi'); vlAtaFiltre('il', 'hepsi'); vlAdaySec('Kerem'); vlIlSec(35); }); assert.equal(await page.innerText('#vlAtaDug'), 'Bu ile ata');
    await temiz(); await page.evaluate(() => document.getElementById('vlAtaDug').click()); await page.waitForFunction(() => calls.some(x => x.ad === 'vali_ata' && x.a.p_kad === 'Kerem')); assert.equal(await page.evaluate(() => SON.d), 'Ata');
    await page.close();
  }
  await browser.close(); assert.deepEqual(hatalar, []); console.log('vali_teklif_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
