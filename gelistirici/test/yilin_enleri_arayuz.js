// Yılın Enleri arayüz testi (sahte RPC; 390 ve 320 px) — 22.12.2026.
// Evreler: aday gösterme › oylama › canlı tören (2 dal açık) › bitti. Kart Gündem'de, ekran tek; taşma yok; dokunma alanı ≥ 44 px.
// Önce: node gelistirici/build/derle.js · Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/yilin_enleri_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/yilin_enleri_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
function sahte() {
  const W = window; W.__son = []; W.__evre = 'aday'; W.__oneri = {}; W.__oy = {}; W.__alkis = [];
  const iso = x => new Date(x).toISOString(), SA = 36e5;
  const DAL = [['cikis', 'Yılın Çıkışı', 'oyuncu', 'cikis'], ['kursu', 'Yılın Kürsü Paylaşımı', 'kursu', 'herkes'], ['kitap', 'Yılın Kitabı', 'kitap', 'herkes'], ['gazete', 'Yılın Gazetesi', 'gazete', 'herkes'],
    ['tv', 'Yılın TV Kanalı', 'tv', 'herkes'], ['dernek', 'Yılın Derneği', 'dernek', 'herkes'], ['avukat', 'Yılın Avukatı', 'oyuncu', 'avukat'], ['sirket', 'Yılın Şirketi', 'sirket', 'herkes'], ['is_insani', 'Yılın İş İnsanı', 'oyuncu', 'is_insani'], ['il_baskani', 'Yılın İl Başkanı', 'oyuncu', 'il_bsk'], ['vali', 'Yılın Valisi', 'oyuncu', 'vali'],
    ['belediye', 'Yılın Belediye Başkanı', 'oyuncu', 'bel'], ['milletvekili', 'Yılın Milletvekili', 'oyuncu', 'mv'], ['bakan', 'Yılın Bakanı', 'oyuncu', 'bakan'], ['muhalefet', 'Yılın Muhalefet Sesi', 'oyuncu', 'muhalefet'],
    ['genel_baskan', 'Yılın Genel Başkanı', 'oyuncu', 'gb'], ['parti', 'Yılın Partisi', 'parti', 'herkes'], ['siyasetci', 'Yılın Siyasetçisi', 'oyuncu', 'herkes']];
  function zaman(t) {
    const e = W.__evre;
    if (e === 'aday') return { aday_bas: t - SA, aday_bit: t + 50 * SA, oy_bas: t + 60 * SA, oy_bit: t + 150 * SA, toren: t + 170 * SA };
    if (e === 'oy') return { aday_bas: t - 100 * SA, aday_bit: t - 20 * SA, oy_bas: t - 10 * SA, oy_bit: t + 80 * SA, toren: t + 100 * SA };
    if (e === 'final') return { aday_bas: t - 200 * SA, aday_bit: t - 120 * SA, oy_bas: t - 110 * SA, oy_bit: t - 12 * SA, fin_bas: t - 2 * SA, fin_bit: t + 7 * SA, toren: t + 9 * SA };
    if (e === 'toren') return { aday_bas: t - 200 * SA, aday_bit: t - 120 * SA, oy_bas: t - 110 * SA, oy_bit: t - 22 * SA, toren: t - 290e3 };
    return { aday_bas: t - 300 * SA, aday_bit: t - 220 * SA, oy_bas: t - 210 * SA, oy_bit: t - 122 * SA, toren: t - 5 * SA };
  }
  function ozet(t) {
    const z = zaman(t), o = { var: true, id: 1, yil: 2026, ad: 'Yılın Enleri 2026', simdi: iso(t), evre: W.__evre, dal_ara_sn: 120, dal_sayi: 18, oneri_dal: 17,
      oneri: Object.keys(W.__oneri).length, oy: Object.keys(W.__oy).length, oy_dal: W.__evre === 'aday' ? 0 : 18 };
    for (const k in z) o[k] = iso(z[k]);
    o.final_var = W.__evre === 'final'; o.final_dal = o.final_var ? 2 : 0; o.final_oy = Object.keys(W.__fin || {}).length;
    o.toren_bit = iso(z.toren + 19 * 120e3); o.kapanis = iso(z.toren + 30 * SA);
    return o;
  }
  function detay(t) {
    const o = ozet(t), tor = new Date(o.toren).getTime(), final = W.__evre !== 'aday';
    o.oy_veren = 812; o.oneren = 640;
    o.dallar = DAL.map((d, i) => {
      const sira = i + 1, at = tor + sira * 120e3, acik = (W.__evre === 'toren' || W.__evre === 'bitti') && t >= at;
      let adaylar = null;
      if (final) {
        adaylar = d[2] === 'kursu'
          ? [1, 2, 3, 4, 5].map(n => ({ id: 900 + n, ad: 'Paylaşan Oyuncu ' + n, alt: (31 - n) + ' beğeni', metin: 'Aziz milletimizin takdiriyle çıktığımız bu yolda sandıktan çıkan iradeye sonuna kadar sahip çıkacağız. Örnek uzun paylaşım metni ' + n + '.' }))
          : [1, 2, 3].map(n => ({ id: sira * 10 + n, ad: d[2] === 'oyuncu' ? ['Ahmet Karadenizlioğulları', 'Zeynep Ak', 'Mehmet Emin Yıldırım'][n - 1] : d[1].replace('Yılın ', '') + ' Adayı ' + n, alt: d[2] === 'oyuncu' ? ['CYP · İzmir', 'Bağımsız · Ankara', 'MBP · Kahramanmaraş'][n - 1] : 'Sahibi Deneme Oyuncu', metin: null }));
        const fd = W.__evre === 'final' && (d[0] === 'kitap' || d[0] === 'vali'); if (fd) adaylar = adaylar.map((a, n) => n < 2 ? Object.assign(a, { final: true }) : a);
        if (acik) adaylar = adaylar.map((a, n) => Object.assign(a, { oy: [412, 300, 88, 20, 5][n], sonuc: n + 1 }));
      }
      return { final: W.__evre === 'final' && (d[0] === 'kitap' || d[0] === 'vali'), kod: d[0], sira, ad: d[1], aciklama: d[0] === 'kursu' ? 'Yılın en çok beğenilen 5 Kürsü paylaşımı arasından' : 'Bu dalın açıklaması: şartı taşıyanlar arasından', tur: d[2], kural: d[3], finalist: d[2] === 'kursu' ? 5 : 3,
        acik_at: iso(at), acik, alkis: acik ? 37 + (W.__alkis.includes(d[0]) ? 1 : 0) : 0, toplam: acik ? adaylar.reduce((s, a) => s + a.oy, 0) : null, adaylar };
    });
    o.benim = { oneri: W.__oneri, oy: W.__oy, final: W.__fin || {}, alkis: W.__alkis, engel: null };
    return o;
  }
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(fn, a) {
    W.__son.push([fn, a]); const t = Date.now();
    if (fn === 'durum') return { profil: { kad: 'ben', il_id: 34, olusturma: iso(t - 30 * 24 * SA), rehber: { karsilama: iso(t - 9e5) }, yetkiler: { liste: [] }, cuzdan: { para: 1e6 }, makamlar: [] }, okunmamis: {}, takvim: [], simdi: iso(t) };
    if (fn === 'yilin_enleri_durum') return ozet(t);
    if (fn === 'yilin_enleri_detay') return detay(t);
    if (fn === 'yilin_enleri_liste') { const q = String(a.p_q || '').toLowerCase(), T = [];
      for (let n = 1; n <= 120; n++) T.push(n === 1 ? { hedef: 'u1', ad: 'Ahmet Karadenizlioğulları', alt: 'CYP · Afyonkarahisar Belediye Başkanı' } : { hedef: 'u' + n, ad: 'Oyuncu ' + n, alt: 'Bağımsız · Kars' });
      const l = T.filter(x => x.ad.toLowerCase().includes(q)); return { yaz: false, toplam: l.length, ofset: a.p_ofset, liste: l.slice(a.p_ofset, a.p_ofset + a.p_adet) }; }
    if (fn === 'yilin_enleri_oner') { W.__oneri[a.p_dal] = { hedef: a.p_hedef, ad: 'Ahmet Karadenizlioğulları' }; return { tamam: true, dal: a.p_dal, hedef: a.p_hedef, ad: 'Ahmet Karadenizlioğulları', alt: 'CYP · İzmir' }; }
    if (fn === 'yilin_enleri_oyla') { if (W.__oy[a.p_dal]) throw new Error('Bu dalda oyunu zaten kullandın.'); W.__oy[a.p_dal] = a.p_aday; return { tamam: true, dal: a.p_dal, aday: a.p_aday }; }
    if (fn === 'yilin_enleri_final_oyla') { W.__fin = W.__fin || {}; W.__fin[a.p_dal] = a.p_aday; return { tamam: true, dal: a.p_dal, aday: a.p_aday }; }
    if (fn === 'yilin_enleri_alkisla') { if (!W.__alkis.includes(a.p_dal)) W.__alkis.push(a.p_dal); return { tamam: true, dal: a.p_dal, alkis: 38 }; }
    if (fn === 'yilin_enleri_arsiv') return { yillar: [{ yil: 2026, ad: 'Yılın Enleri 2026', toren: iso(t), oduller: [{ dal: 'Yılın Siyasetçisi', kod: 'siyasetci', tur: 'oyuncu', kazanan: 'Ahmet Karadenizlioğulları', alt: 'CYP · İzmir', oy: 412, toplam: 800, metin: null }] }] };
    if (fn === 'genel_anket_durum') return { var: false, simdi: iso(t) };
    if (fn === 'pusula_durum') return { var: true, cozdu: false, goster: false, sorular: [] };
    throw new Error('test: ' + fn);
  } };
}
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', () => '<body><script>(' + sahte + ')()</script>').replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
const tasma = p => p.evaluate(() => { const k = document.getElementById('yeKap'), r = k.getBoundingClientRect(); return [...k.querySelectorAll('*')].filter(x => { const b = x.getBoundingClientRect(); return b.width > 0 && (b.right > r.right + 1 || b.left < r.left - 1); }).map(x => x.className + ':' + x.textContent.slice(0, 30)).slice(0, 3); });
const kucuk = p => p.evaluate(() => [...document.querySelectorAll('#yeKap button, #modal button')].filter(x => x.offsetParent && x.getBoundingClientRect().height < 44).map(x => x.textContent.slice(0, 20)));
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const kotu = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: 1000 } }); p.on('pageerror', e => kotu.push(gen + ' ' + e.message));
    await p.route('**/*', r => r.request().url().startsWith('data:') ? r.continue() : r.abort());
    await p.setContent(html, { waitUntil: 'load' });
    const ac = async evre => {
      await p.evaluate(async e => { window.__evre = e; API = window.API_TEST; D.durum = await API.rpc('durum'); sekmeAc('gundem'); }, evre);
      await p.waitForTimeout(1200); await p.evaluate(async () => { if (window.yilinEnleriTazele) await yilinEnleriTazele(); if (document.getElementById('modal')) modalKapat(); const r = document.getElementById('rhKatman'); if (r) r.remove(); });
    };
    // 1) ADAY GÖSTERME: kart Gündem'de, anketin (boş) hemen altında
    await ac('aday');
    await p.waitForSelector('#yeKartYer .ye-kart', { timeout: 20000 });
    const sira = await p.evaluate(() => [...document.getElementById('icerik').children].slice(0, 3).map(x => x.id));
    assert.ok(sira.indexOf('yeKartYer') >= 0 && sira.indexOf('yeKartYer') <= 1, gen + ': kart Gündem\'in üstünde değil: ' + sira);
    assert.equal(await p.evaluate(() => { const k = document.querySelector('#yeKartYer .ye-kart'); return k.scrollWidth > k.clientWidth + 1; }), false, gen + ': Gündem kartı taşıyor');
    await p.screenshot({ path: path.join(klasor, gen + '_1_gundem.png'), clip: { x: 0, y: 0, width: gen, height: 520 } });
    await p.click('#yeKartYer .ye-kart');
    await p.waitForSelector('#yeKap .ye-dal', { timeout: 8000 });
    assert.equal(await p.evaluate(() => document.querySelectorAll('#yeKap .ye-dal').length), 18);
    assert.equal(await p.evaluate(() => document.querySelector('#yeKap .ye-dal h3').textContent), 'Yılın Siyasetçisi', gen + ': en büyük ödül en üstte değil');
    assert.equal(await p.evaluate(() => !!document.querySelector('#yeKap [data-ye-dal="kursu"] [data-ye-oner]')), false, gen + ': Kürsü dalında aday göster düğmesi var');
    assert.deepEqual(await tasma(p), [], gen + ': aday ekranı taşıyor'); assert.deepEqual(await kucuk(p), [], gen + ': küçük düğme');
    await p.screenshot({ path: path.join(klasor, gen + '_2_aday.png') });
    await p.click('#yeKap [data-ye-dal="siyasetci"] [data-ye-oner]');
    await p.waitForSelector('#yeAraKutu');
    // 23.12.2026: her dalda tam liste — yazmadan 50, kaydırınca ve düğmeyle devamı, sonunda 120
    await p.waitForSelector('#yeAraListe [data-ye-sec]', { timeout: 5000 });
    const adet = () => p.evaluate(() => document.querySelectorAll('#yeAraListe [data-ye-sec]').length);
    assert.equal(await adet(), 50); assert.match(await p.textContent('#yeAraSay'), /Toplam 120 aday/);
    await p.screenshot({ path: path.join(klasor, gen + '_3_tam.png') });
    await p.evaluate(() => { const l = document.getElementById('yeAraListe'); l.scrollTop = l.scrollHeight; }); await p.waitForFunction(() => document.querySelectorAll('#yeAraListe [data-ye-sec]').length === 100, null, { timeout: 4000 });
    await p.evaluate(() => document.querySelector('#yeAraListe [data-ye-devam]').click()); await p.waitForFunction(() => document.querySelectorAll('#yeAraListe [data-ye-sec]').length === 120, null, { timeout: 4000 });
    assert.equal(await p.evaluate(() => !!document.querySelector('#yeAraListe [data-ye-devam]')), false);
    assert.equal(await p.evaluate(() => parseFloat(getComputedStyle(document.getElementById('yeAraKutu')).fontSize) >= 16), true, gen + ': arama kutusu 16 px altında');
    await p.fill('#yeAraKutu', 'ah');
    await p.waitForFunction(() => document.querySelectorAll('#yeAraListe [data-ye-sec]').length === 1, null, { timeout: 5000 });
    await p.screenshot({ path: path.join(klasor, gen + '_3_ara.png') });
    assert.deepEqual(await kucuk(p), [], gen + ': arama penceresinde küçük düğme');
    await p.click('#yeAraListe [data-ye-sec="u1"]');
    await p.waitForSelector('#yeKap [data-ye-dal="siyasetci"] .ye-secim', { timeout: 5000 });
    assert.match(await p.evaluate(() => document.querySelector('#yeKap [data-ye-dal="siyasetci"] .ye-secim b').textContent), /Adayın: Ahmet/);
    assert.deepEqual(await tasma(p), [], gen + ': aday seçilince taşıyor');
    for (const kod of ['vali', 'parti', 'sirket']) { // liste yazmadan açılır
      await p.click('#yeKap [data-ye-dal="' + kod + '"] [data-ye-oner]'); await p.waitForSelector('#yeAraListe [data-ye-sec]', { timeout: 5000 });
      await p.click('#yeAraListe [data-ye-sec="u1"]'); await p.waitForSelector('#yeKap [data-ye-dal="' + kod + '"] .ye-secim', { timeout: 5000 });
    }
    // 2) OYLAMA
    await p.evaluate(() => { window.__oneri = {}; }); await ac('oy');
    await p.evaluate(() => yilinEnleriAc());
    await p.waitForSelector('#yeKap button.ye-aday', { timeout: 8000 });
    assert.equal(await p.evaluate(() => document.querySelectorAll('#yeKap [data-ye-dal="kursu"] button.ye-aday').length), 5);
    assert.deepEqual(await tasma(p), [], gen + ': oylama ekranı taşıyor'); assert.deepEqual(await kucuk(p), [], gen + ': oylamada küçük düğme');
    await p.screenshot({ path: path.join(klasor, gen + '_4_oy.png') });
    await p.click('#yeKap [data-ye-dal="siyasetci"] button.ye-aday');
    await p.waitForSelector('#evet'); await p.click('#evet');
    await p.waitForSelector('#yeKap [data-ye-dal="siyasetci"] .ye-aday.ye-benim', { timeout: 5000 });
    assert.equal(await p.evaluate(() => document.querySelectorAll('#yeKap [data-ye-dal="siyasetci"] button.ye-aday').length), 0, gen + ': oy verdikten sonra hâlâ oy düğmesi var');
    assert.equal(await p.evaluate(() => /\d+ oy\b/.test(document.querySelector('#yeKap [data-ye-dal="siyasetci"]').textContent)), false, gen + ': törenden önce oy sayısı görünüyor');
    // 2b) EŞİTLİK FİNALİ (23.12.2026): 2 dal eşit; yalnız eşit kalanlara oy, üstte
    await ac('final');
    assert.match(await p.textContent('#yeKartYer .ye-kart'), /FİNAL OYLAMASI.*2 dalda eşitlik/);
    await p.evaluate(() => yilinEnleriAc()); await p.waitForFunction(() => document.querySelectorAll('#yeKap button.ye-aday').length === 4, null, { timeout: 8000 });
    assert.deepEqual(await p.evaluate(() => [...document.querySelectorAll('#yeKap .ye-dal')].slice(0, 2).map(x => x.getAttribute('data-ye-dal'))), ['vali', 'kitap']);
    assert.deepEqual(await tasma(p), [], gen + ': final ekranı taşıyor'); assert.deepEqual(await kucuk(p), [], gen + ': finalde küçük düğme');
    await p.screenshot({ path: path.join(klasor, gen + '_4b_final.png') });
    await p.click('#yeKap [data-ye-dal="vali"] button.ye-aday'); await p.waitForSelector('#evet'); await p.click('#evet');
    await p.waitForSelector('#yeKap [data-ye-dal="vali"] .ye-benim', { timeout: 5000 });
    assert.equal(await p.evaluate(() => window.__son.filter(x => x[0] === 'yilin_enleri_final_oyla').length), 1);
    // 3) CANLI TÖREN: 2 dal açık (290 sn), sıradaki zarfta geri sayım
    await ac('toren');
    assert.equal(await p.evaluate(() => !!document.querySelector('#yeKartYer .ye-kart.ye-canli')), true, gen + ': kart CANLI değil');
    await p.evaluate(() => yilinEnleriAc());
    await p.waitForSelector('#yeKap .ye-dal.ye-acik', { timeout: 8000 });
    assert.equal(await p.evaluate(() => document.querySelectorAll('#yeKap .ye-dal.ye-acik').length), 2);
    assert.equal(await p.evaluate(() => document.querySelectorAll('#yeKap .ye-dal [data-ye-acik]').length), 16);
    assert.match(await p.evaluate(() => document.querySelector('#yeKap .ye-hero .ye-sure').textContent), /Sıradaki: Yılın Kitabı/, gen + ': başlıkta sıradaki ödül yok');
    assert.equal(await p.evaluate(() => document.querySelector('#yeKap .ye-dal').getAttribute('data-ye-dal')), 'kursu', gen + ': en son açıklanan ödül en üstte değil');
    assert.equal(await p.evaluate(() => document.querySelector('#yeKap .ye-dal:not(.ye-acik)').getAttribute('data-ye-dal')), 'kitap', gen + ': sıradaki ödül en üstte değil');
    await p.click('#yeKap .ye-dal.ye-acik [data-ye-alkis]');
    await p.waitForFunction(() => /Alkışladın/.test(document.querySelector('#yeKap .ye-dal.ye-acik [data-ye-alkis]').textContent), null, { timeout: 5000 });
    assert.deepEqual(await tasma(p), [], gen + ': tören ekranı taşıyor'); assert.deepEqual(await kucuk(p), [], gen + ': törende küçük düğme');
    await p.screenshot({ path: path.join(klasor, gen + '_5_toren.png'), fullPage: false });
    await p.evaluate(() => { const k = document.querySelector('#yeKap .ye-dal.ye-acik'); k.scrollIntoView(); });
    await p.screenshot({ path: path.join(klasor, gen + '_6_kazanan.png') });
    // 4) BİTTİ + arşiv
    await ac('bitti');
    await p.evaluate(() => yilinEnleriAc());
    await p.waitForFunction(() => document.querySelectorAll('#yeKap .ye-dal.ye-acik').length === 18, null, { timeout: 8000 });
    assert.equal(await p.evaluate(() => document.querySelector('#yeKap .ye-dal.ye-acik h3').textContent), 'Yılın Siyasetçisi');
    await p.evaluate(() => yilinEnleriArsivAc());
    await p.waitForSelector('#yeArsiv .ye-kazanan', { timeout: 5000 });
    await p.screenshot({ path: path.join(klasor, gen + '_7_arsiv.png') });
    assert.equal(await p.evaluate(() => /https?:|www\./i.test(document.body.textContent.replace(/<script[\s\S]*?<\/script>/g, '')) && /https?:|www\./i.test((document.getElementById('yeArsiv') || {}).textContent || '')), false);
    await p.close();
  }
  await b.close();
  if (kotu.length) { console.log('Sayfa hataları:\n' + kotu.join('\n')); }
  console.log('yilin_enleri_arayuz TAMAM →', klasor);
})().catch(e => { console.error(e); process.exit(1); });
