// Kanun teklifi: il kalkınma desteği formu ve "gün" birimli kurallar (sahte RPC; 390 ve 320 px) — 26.12.2026
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/meclis_yeni_kurallar_arayuz.js [klasör]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/meclis_kural'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>window.API_TEST={oturum:async()=>null,oturumDinle(){},rpc:async()=>{throw new Error("test")}}</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 900 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(800);
    await p.evaluate(async () => {
      window.calls = []; const g = document.getElementById('giris'); if (g) g.style.display = 'none';
      API.rpc = async (ad, a) => { calls.push([ad, a]);
        if (ad === 'kararnameler') return [];
        if (ad === 'mevzuat') return { anayasa: [], kurallar: [{ kod: 'il_bekleme', ad: 'Taşınma bekleme süresi', yazi: '30 gün', deger: 30, min: 15, max: 45, adim: 1, birim: 'gun', kaynak: 'varsayilan', kaynak_ad: 'Varsayılan', aciklama: 'a', oyuncu: 'b', devlet: 'c' }] };
        if (ad === 'cb_bagimsiz_kampanyalar') return { gercekci: true };
        if (ad === 'il_kalkinma_onizle') return a.p_il === 6 ? { en_cok: 0, engel: 'Bu belediyenin kasasında zaten 60 günlük gelirinden fazla para var; destek daha çok ihtiyacı olan illere verilir.' } : { en_cok: 1.5, kasa: 0.14, engel: null };
        if (ad === 'il_tesvik_onizle') return a.p_il === 6 ? { engel: 'Aynı anda en çok 5 ilde teşvik olabilir ve şu an 5 il dolu. Biri bitince yeni teklif verilebilir.', acik: 5, en_cok: 5 } : { engel: null, acik: 1, en_cok: 5, fabrika: 27000, magaza: 16900 };
        if (ad === 'il_ekonomi_liste') return { aktif: true, iller: [{ il_id: 12, il: 'Bingöl', tesvik: 30, kurulus: 0.7, talep: 0.4, gider_fabrika: 18900, gider_magaza: 11800 }, { il_id: 46, il: 'Kahramanmaraş', tesvik: 30, kurulus: 0.9, talep: 0.9, gider_fabrika: 25000, gider_magaza: 15000 }] };
        if (ad === 'il_tesvik_teklif' || ad === 'il_kalkinma_teklif' || ad === 'kanun_teklif') return { id: 1 };
        return {}; };
      D._karne = { vergi: 10, baraj: 7, butce: [] };
      D.durum = Object.assign(D.durum || {}, { profil: { kad: 'test', il_id: 12, makamlar: [{ tur: 'mv' }] } });
      window.kanunEkrani = async () => {}; await kanunTeklifEkrani('il_kalkinma');
    });
    await p.waitForFunction(() => /1\.500 milyon/.test(document.querySelector('#pkbilgi').textContent));
    assert.equal(await p.inputValue('#pktutar'), '1500');
    await p.waitForTimeout(1500);
    await p.evaluate(() => { if (document.getElementById('modal')) modalKapat(); const r = document.getElementById('rhKatman'); if (r) r.remove(); document.querySelector('#pkbilgi').scrollIntoView({ block: 'center' }); });
    await p.waitForTimeout(400);
    assert.ok(await p.evaluate(() => { const r = document.querySelector('#pkbilgi').getBoundingClientRect(); const u = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2); return !!u && (u.id === 'pkbilgi' || !!u.closest('#pkbilgi')); }), gen + ': form görünmüyor');
    await p.screenshot({ path: path.join(klasor, gen + '_il.png') });
    await p.selectOption('#pkil', '6'); await p.waitForFunction(() => /60 günlük/.test(document.querySelector('#pkbilgi').textContent));
    assert.equal(await p.locator('#pktutar').isDisabled(), true);
    await p.evaluate(() => document.querySelector('#kver').click()); assert.match(await p.locator('#khata').innerText(), /Başka bir il seç/);
    await p.selectOption('#pkil', '12'); await p.waitForFunction(() => !document.querySelector('#pktutar').disabled);
    await p.fill('#kbaslik', 'Bingöl kalkınsın'); await p.fill('#kgerekce', 'Bingöl belediyesine destek verilsin'); await p.fill('#pktutar', '1200');
    await p.evaluate(() => document.querySelector('#kver').click()); await p.waitForSelector('#evet'); await p.waitForTimeout(300);
    assert.match(await p.locator('#evet').evaluate(x => x.parentElement.innerText), /Bingöl Belediyesine 1\.200 milyon/);
    await p.screenshot({ path: path.join(klasor, gen + '_onay.png') });
    await p.evaluate(() => document.querySelector('#evet').click()); await p.waitForTimeout(400);
    const c = await p.evaluate(() => calls.filter(x => x[0] === 'il_kalkinma_teklif').map(x => x[1]));
    assert.equal(c.length, 1); assert.equal(c[0].p_il, 12); assert.equal(c[0].p_tutar, 1.2);
    // il yatırım teşviki
    await p.evaluate(() => kanunTeklifEkrani('il_tesvik')); await p.waitForFunction(() => /18\.900/.test(document.querySelector('#ptbilgi').textContent));
    await p.selectOption('#ptoran', '50'); assert.match(await p.locator('#ptbilgi').innerText(), /13\.500/);
    await p.evaluate(() => document.querySelector('#ptbilgi').scrollIntoView({ block: 'center' })); await p.waitForTimeout(400); await p.screenshot({ path: path.join(klasor, gen + '_tesvik.png') });
    await p.selectOption('#ptil', '6'); await p.waitForFunction(() => /5 il dolu/.test(document.querySelector('#ptbilgi').textContent));
    await p.evaluate(() => document.querySelector('#kver').click()); assert.match(await p.locator('#khata').innerText(), /teklif edilemez/);
    await p.selectOption('#ptil', '12'); await p.waitForFunction(() => /13\.500/.test(document.querySelector('#ptbilgi').textContent));
    await p.fill('#kbaslik', 'Bingöl teşvik'); await p.fill('#kgerekce', 'Bingöl iline yatırım teşviki verilsin');
    await p.evaluate(() => document.querySelector('#kver').click()); await p.waitForSelector('#evet'); await p.waitForTimeout(300); await p.evaluate(() => document.querySelector('#evet').click()); await p.waitForTimeout(400);
    assert.deepEqual(await p.evaluate(() => { const x = calls.filter(y => y[0] === 'il_tesvik_teklif').map(y => y[1]); return [x.length, x[0].p_il, x[0].p_oran]; }), [1, 12, 50]);
    // şehir ekonomileri: teşvik rozeti ve kart
    await p.evaluate(() => ilEkonomileriEkrani()); await p.waitForSelector('#ileListe .ile-satir'); assert.match(await p.locator('#ileListe').innerText(), /Teşvik %30/);
    assert.equal(await p.evaluate(() => [...document.querySelectorAll('#ileListe *')].some(x => x.getBoundingClientRect().right > innerWidth + 1)), false, 'liste taşması');
    await p.waitForTimeout(400); await p.screenshot({ path: path.join(klasor, gen + '_liste.png') });
    assert.match(await p.evaluate(() => ilEkoKartHtml({ il: 'Bingöl', tesvik: 30, tesvik_bit: '2027-01-25T14:00:00Z', aktif: true })), /25 Ocak tarihine kadar/);
    await p.evaluate(() => kanunTeklifEkrani('duzenleme', 'il_bekleme')); await p.waitForSelector('#dkod_lab');
    assert.match(await p.locator('#dkod_lab').innerText(), /15 gün – 45 gün/i);
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth + 1), 'yatay taşma');
    await p.close();
  }
  await b.close(); assert.deepEqual(kotu, []); console.log('meclis_yeni_kurallar_arayuz TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
