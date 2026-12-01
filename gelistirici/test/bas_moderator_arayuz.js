// Baş moderatör arayüz testi (sahte RPC; 390 ve 320 px) — 01.12.2026
// Pano: "Baş moderatör" çipi ve "Ekip yönetimi" aracı; Ekip yönetimi ekranı (masalar, talimat), moderatör penceresi
// (masa değiştir, yedek masa, kişiye talimat), ekibin günlüğü; kurucunun düzenleme penceresinde rütbe açıklaması.
// Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/bas_moderator_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/bas_mod_ekran'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8');
const simdi = new Date().toISOString(), dk = (n) => new Date(Date.now() - n * 60000).toISOString();
const B = [['icerik', 'İçerik Masası', '#e0a43a', 'sohbet'], ['oyuncu', 'Oyuncu Masası', '#5b8def', 'kimlik'], ['finans', 'Finans Masası', '#3fb67a', 'masak']]
  .map(([kod, ad, renk, ikon], i) => ({ kod, ad, renk, ikon, hedef: i == 2 ? 3 : 5, aciklama: 'Masa açıklaması.', yetkiler: ['kayit', 'oyuncu_ara'], yedek_acik: i == 1, en_eski: i ? dk(200) : null,
    uyeler: [] }));
const mods = [['halilmutlu', 'oyuncu', 'bas'], ['Eyetkin', 'icerik'], ['Bahçeli', 'icerik'], ['mehmetemincelik', 'oyuncu'], ['TuranRiver_uzun_kullanici_adi', 'oyuncu'], ['CELAL', 'finans'], ['uygarzk', 'finans']]
  .map(([kad, birim, rutbe], i) => ({ kad, ad_soyad: 'Ad Soyad ' + i, kod: 'G-' + (i + 1), birim, rutbe: rutbe || 'moderator', yedek: i == 1 ? 'oyuncu' : null, yedek_ozel: i == 1 ? 'oyuncu' : null,
    sozlesme: i != 4, cevrimici: i % 2 == 0, son_gorulme: dk(30 + i), yasakli: false, islem_1g: i, islem_7g: 30 - i, son_islem: dk(5), ben: i == 0 }));
const R = {
  durum: { simdi, profil: { kad: 'halilmutlu', yonetici: false, il_id: 34, yetkiler: { yonetici: false, moderator: true, bas: true, liste: ['kayit', 'sikayet', 'ekonomi'] }, cuzdan: { para: 1e6 } }, okunmamis: { bildirim: 0, ozel: 0 } },
  mod_merkez: { zaman: simdi, ben: { kad: 'halilmutlu', yonetici: false, birim: 'oyuncu', birim_ad: 'Oyuncu Masası', rutbe: 'bas', kod: 'G-1', sozlesme_at: dk(9000),
      yetkiler: ['coklu_hesap', 'destek', 'ekonomi', 'hesap_kapat', 'kayit', 'mali_dondur', 'oyuncu_ara', 'ozet', 'secim_kisit', 'sikayet', 'sohbet_resmi', 'sohbet_tum', 'sustur'] },
    birimler: B.map(b => Object.assign({}, b, { uyeler: mods.filter(m => m.birim === b.kod).map(m => ({ kad: m.kad, rutbe: m.rutbe, cevrimici: m.cevrimici, son_gorulme: m.son_gorulme })) })),
    kuyruk: { kayit: { sayi: 2, en_eski: dk(40) }, sikayet: { sayi: 1, en_eski: dk(20) }, sohbet: { sayi: 10, isaretli: 1 }, masak: { sayi: 4, en_eski: dk(300) }, destek: { sayi: 0 }, talep: { sayi: 1, en_eski: dk(9) }, taleplerim: { sayi: 0 }, coklu: { sayi: 0 } },
    istatistik: { bugun: 3, hafta: 40, sira: 1, ekip: 13, cevrimici: 4 }, son_islemlerim: [{ islem: 'bas_talimat', hedef: 'İçerik Masası', zaman: dk(3) }], sinirlar: {} },
  basmod_ekip: { zaman: simdi, birimler: B, moderatorler: mods },
  basmod_masa_ata: { zaman: simdi, birimler: B, moderatorler: mods.map(m => m.kad === 'Eyetkin' ? Object.assign({}, m, { birim: 'finans' }) : m) },
  basmod_yedek_ata: { zaman: simdi, birimler: B, moderatorler: mods },
  basmod_talimat: { gonderilen: 4, hedef: 'İçerik Masası' },
  mod_gunluk: [{ id: 9, zaman: dk(3), kad: 'halilmutlu', islem: 'bas_talimat', hedef: 'İçerik Masası', ayrinti: '4 kişi · Bu akşam nöbet' }, { id: 8, zaman: dk(30), kad: 'Eyetkin', islem: 'yk_sustur', hedef: 'oyuncu1', ayrinti: '1 sa' }]
};
const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){window.__son=(window.__son||[]);window.__son.push([fn,a]);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined }); const hatalarTum = [];
  for (const gen of [390, 320]) {
    const p = await b.newPage({ viewport: { width: gen, height: gen === 320 ? 640 : 844 }, deviceScaleFactor: 2 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message)); p.on('console', m => { if (m.type() === 'error') hatalar.push('console:' + m.text()); });
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(800);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; });
    const ekran = async (ad, fn) => {
      await p.evaluate(fn); await p.waitForTimeout(700);
      const tas = await p.evaluate(() => { const w = document.documentElement.clientWidth; return [...document.querySelectorAll('#icerik *,.modal *')].filter(x => !x.closest('.mm-filtre') && x.getBoundingClientRect().right > w + 1) /* .mm-filtre bilinçli yatay kaydırmalı şerit */.slice(0, 3).map(x => x.className + '|' + x.tagName); });
      await p.screenshot({ path: `${klasor}/${gen}_${ad}.png` }); console.log(gen, ad, 'taşma:', JSON.stringify(tas));
      if (tas.length) hatalarTum.push(gen + ' ' + ad + ' taşma ' + JSON.stringify(tas));
    };
    await ekran('1_pano', () => yoneticiEkrani());
    const pano = await p.evaluate(() => document.getElementById('icerik').innerText);
    assert.ok(pano.includes('Baş moderatör'), 'panoda rütbe çipi yok');
    assert.ok(await p.evaluate(() => !!document.querySelector('[data-ac="basekip"]')), 'Ekip yönetimi aracı yok');
    await ekran('2_ekip', () => document.querySelector('[data-ac="basekip"]').click());
    const ek = await p.evaluate(() => document.getElementById('icerik').innerText);
    assert.ok(ek.includes('Talimat gönder') && ek.includes('Finans Masası') && ek.includes('sen'), 'ekip ekranı eksik');
    // masa talimatı
    await p.evaluate(() => { document.querySelector('#bmTH [data-v="icerik"]').click(); document.getElementById('bmTM').value = 'Bu akşam sohbet nöbetini sıkı tutalım.'; document.getElementById('bmTG').click(); });
    await p.waitForTimeout(300);
    let son = await p.evaluate(() => window.__son.filter(x => x[0] === 'basmod_talimat').pop());
    assert.deepEqual(son[1], { p_hedef: 'icerik', p_metin: 'Bu akşam sohbet nöbetini sıkı tutalım.' });
    // kendine ve baş moderatöre dokununca pencere açılmaz
    await p.evaluate(() => document.querySelector('[data-bm="halilmutlu"]').click());
    assert.equal(await p.evaluate(() => !!document.getElementById('bmMBK')), false, 'kendi satırında pencere açıldı');
    await ekran('3_mod', () => document.querySelector('[data-bm="Eyetkin"]').click());
    await p.evaluate(() => { document.querySelector('#bmMB [data-v="finans"]').click(); document.getElementById('bmMBK').click(); });
    await p.waitForTimeout(400);
    son = await p.evaluate(() => window.__son.filter(x => x[0] === 'basmod_masa_ata').pop());
    assert.deepEqual(son[1], { p_kad: 'Eyetkin', p_birim: 'finans' });
    await p.evaluate(() => document.querySelector('[data-bm="Bahçeli"]').click()); await p.waitForTimeout(300);
    await p.evaluate(() => { document.querySelector('#bmMY [data-v="finans"]').click(); document.getElementById('bmMYK').click(); }); await p.waitForTimeout(300);
    son = await p.evaluate(() => window.__son.filter(x => x[0] === 'basmod_yedek_ata').pop());
    assert.deepEqual(son[1], { p_kad: 'Bahçeli', p_yedek: 'finans' });
    await p.evaluate(() => document.querySelector('[data-bm="CELAL"]').click()); await p.waitForTimeout(300);
    await p.evaluate(() => { document.getElementById('bmMT').value = 'Bekleyen MASAK dosyalarını bugün bitir.'; document.getElementById('bmMTG').click(); }); await p.waitForTimeout(300);
    son = await p.evaluate(() => window.__son.filter(x => x[0] === 'basmod_talimat').pop());
    assert.equal(son[1].p_hedef, 'CELAL');
    await ekran('4_gunluk', () => document.getElementById('bmGun').click());
    const gl = await p.evaluate(() => document.getElementById('icerik').innerText);
    assert.ok(gl.includes('ekibe talimat gönderdi') && gl.includes('Herkes'), 'ekip günlüğü eksik');
    if (hatalar.length) hatalarTum.push(...hatalar.map(h => gen + ': ' + h));
    await p.close();
  }
  await b.close();
  console.log('HATALAR', JSON.stringify(hatalarTum));
  if (hatalarTum.length) process.exit(1);
  console.log('TAMAM');
})().catch(e => { console.error(e); process.exit(1); });
