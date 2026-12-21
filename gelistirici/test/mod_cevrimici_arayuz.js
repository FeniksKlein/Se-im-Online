// Moderasyon Merkezi · "ekip çevrimiçi" kutusu tıklanınca açılan liste (22.12.2026). Sahte RPC; yayındaki docs/index.html üzerinde.
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/mod_cevrimici_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'); const { chromium } = require('playwright');
const klasor = process.argv[2] || '/tmp/mm_cev'; fs.mkdirSync(klasor, { recursive: true });
const html0 = fs.readFileSync(path.join(__dirname, '../../docs/index.html'), 'utf8');
const simdi = new Date().toISOString(), dk = (n) => new Date(Date.now() - n * 60000).toISOString();
const B = [["icerik", "İçerik Masası", "#e0a43a"], ["oyuncu", "Oyuncu Masası", "#5b8def"], ["finans", "Finans Masası", "#3fb67a"]];
const EKIP = [
  ["mustafaozdm", "Mustafa Özdem", "oyuncu", "moderator", 2], ["TuranRiver", "Turan Aslan", "oyuncu", "moderator", 6], ["KAMARBEY_52", "Dursun KAMAR", "oyuncu", "bas", 8], ["halilmutlu", null, "oyuncu", "bas", 10],
  ["CELAL", "Celal Kara", "finans", "moderator", 28], ["Geçici", "Efe Geçici", "icerik", "moderator", 76], ["Serdengeçti", "Hüseyin Bahçeli", "icerik", "moderator", 87], ["AbdullahGencer", null, "icerik", "moderator", 91],
  ["mehmetemincelik", null, "oyuncu", "bas", 195], ["yavuz02", "erdim batur", "icerik", "moderator", 243], ["siyasetinagasi", "Alp Kıran", "finans", "moderator", 258], ["uygarzk", null, "finans", "moderator", 347],
  ["Eyetkin", null, null, "moderator", 1100]   // birimi olmayan görevli de listede olmalı
];
const liste = (ben) => EKIP.map(([kad, ad_soyad, birim, rutbe, d]) => ({ kad, ad_soyad, birim, rutbe, cevrimici: d < 15, son_gorulme: dk(d), ben: kad === ben }));
const birimler = B.map(([kod, ad, renk]) => ({ kod, ad, renk, ikon: "kalkan", aciklama: ad, yetkiler: [], hedef: 4, uyeler: EKIP.filter(e => e[2] === kod).map(([kad, , , rutbe, d]) => ({ kad, rutbe, cevrimici: d < 15, son_gorulme: dk(d) })) }));
const merkez = (ben, ekstra) => Object.assign({ zaman: simdi, ben, birimler, kuyruk: { kayit: { sayi: 2, en_eski: dk(20) }, taleplerim: { sayi: 0 } },
  istatistik: { bugun: 15, hafta: 697, sira: 1, ekip: 13, cevrimici: 4, ekip_hafta: 3901 }, son_islemlerim: [] }, ekstra);
const durum = (kad, yonetici) => ({ simdi, profil: { kad, yonetici, il_id: 34, yetkiler: { yonetici, moderator: !yonetici, liste: [] }, cuzdan: { para: 1e6 } }, okunmamis: { bildirim: 0, ozel: 0 } });
const SENARYO = {
  kurucu: { durum: durum("FeniksKlein", true), mod_merkez: merkez({ kad: "FeniksKlein", yonetici: true, rutbe: "moderator", yetkiler: ["kayit"] }, { ekip_liste: liste("FeniksKlein") }) },
  mod: { durum: durum("TuranRiver", false), mod_merkez: merkez({ kad: "TuranRiver", yonetici: false, rutbe: "moderator", birim: "oyuncu", birim_ad: "Oyuncu Masası", kod: "G-05", yetkiler: ["kayit"], sozlesme_at: simdi }, { ekip_liste: liste("TuranRiver") }) },
  eski_sunucu: { durum: durum("TuranRiver", false), mod_merkez: merkez({ kad: "TuranRiver", yonetici: false, rutbe: "moderator", birim: "oyuncu", birim_ad: "Oyuncu Masası", kod: "G-05", yetkiler: ["kayit"], sozlesme_at: simdi }, {}) }
};
let hataSayisi = 0; const bekle = (kosul, mesaj) => { if (!kosul) { hataSayisi++; console.log('  BAŞARISIZ:', mesaj); } };
(async () => {
  const b = await chromium.launch();
  for (const [ad, R] of Object.entries(SENARYO)) for (const en of [390, 320]) {
    const KOPRU = `<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){(window.__son=window.__son||[]).push(fn);if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
    const html = html0.replace(/<script src="https:[^"]+"><\/script>/g, '').replace('<body>', '<body>' + KOPRU).replace('API = window.API_TEST || gercekApi();', 'API = window.API_TEST;');
    const p = await b.newPage({ viewport: { width: en, height: 844 }, deviceScaleFactor: 2 });
    const hatalar = []; p.on('pageerror', e => hatalar.push(e.message));
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForTimeout(800);
    await p.evaluate(() => { API = window.API_TEST; D.durum = __R.durum; });
    await p.evaluate(() => yoneticiEkrani()); await p.waitForTimeout(900);
    const kutu = await p.evaluate(() => { const x = document.querySelector('#icerik [data-ac="cevrimici"]'); if (!x) return null; const r = x.getBoundingClientRect(); return { etiket: x.tagName, metin: x.innerText.replace(/\s+/g, ' ').trim(), y: Math.round(r.height), sag: r.right <= document.documentElement.clientWidth + 1 }; });
    bekle(kutu && kutu.etiket === 'BUTTON', `${ad}/${en}: kutu düğme değil`);
    bekle(kutu && /4\s*\/\s*13/.test(kutu.metin) && /ekip çevrimiçi/.test(kutu.metin), `${ad}/${en}: kutu metni ${kutu && kutu.metin}`);
    bekle(kutu && kutu.y >= 44 && kutu.sag, `${ad}/${en}: dokunma alanı ${kutu && kutu.y}px`);
    await p.screenshot({ path: `${klasor}/${ad}_${en}_pano.png` });
    await p.click('#icerik [data-ac="cevrimici"]'); await p.waitForTimeout(700);
    const s = await p.evaluate(() => { const m = document.querySelector('#modal .modal'); if (!m) return null; const w = document.documentElement.clientWidth;
      const sat = [...m.querySelectorAll('.mm-cev .mm-satir')].map(x => ({ kad: x.querySelector('.orta b').childNodes[0].textContent.trim(), on: x.querySelector('.mm-nokta').classList.contains('on'), sag: x.querySelector('.sag').innerText.trim(), alt: x.querySelector('.kucuk').innerText.trim() }));
      return { baslik: m.querySelector('h3').innerText, ozet: m.querySelector('.mm-alt').innerText, sat, bolum: [...m.querySelectorAll('.mm-cev-b')].map(x => x.innerText.trim()), metin: m.innerText,
        tasma: [...m.querySelectorAll('*')].filter(x => x.getBoundingClientRect().right > w + 1).length, dugme: m.querySelector('#mmCevEkip').innerText.trim(), cagri: (window.__son || []).filter(f => f === 'mod_merkez').length }; });
    bekle(!!s, `${ad}/${en}: pencere açılmadı`);
    if (s) {
      const beklenen = ad === 'eski_sunucu' ? 12 : 13;   // eski sunucuda birimsiz görevli gelmez
      bekle(s.sat.length === beklenen, `${ad}/${en}: ${s.sat.length} satır (beklenen ${beklenen})`);
      bekle(s.sat.filter(x => x.on).length === 4 && s.sat.slice(0, 4).every(x => x.on && x.sag === 'çevrimiçi'), `${ad}/${en}: çevrimiçi 4 kişi üstte değil`);
      bekle(s.sat[4].kad === 'CELAL' && /28 dk önce/.test(s.sat[4].sag), `${ad}/${en}: çevrimdışı sıra/son görülme: ${JSON.stringify(s.sat[4])}`);
      bekle(!/G-\d\d/.test(s.metin), `${ad}/${en}: görev kodu görünüyor`);
      bekle(s.tasma === 0, `${ad}/${en}: ${s.tasma} öğe ekrandan taşıyor`);
      bekle(s.cagri >= 2, `${ad}/${en}: pencere açılınca liste tazelenmedi`);
      bekle(s.dugme === (ad === 'kurucu' ? 'Ekip yönetimini aç' : 'Masaları gör'), `${ad}/${en}: alt düğme "${s.dugme}"`);
      if (ad === 'mod') bekle(s.metin.includes('sen'), `${ad}/${en}: "sen" etiketi yok`);
      if (ad !== 'eski_sunucu') bekle(s.sat.some(x => x.kad === 'Eyetkin' && /Birim atanmadı/.test(x.alt)), `${ad}/${en}: birimsiz görevli listede yok`);
      if (en === 390) console.log(ad, '→', s.ozet, '|', s.bolum.join(' / '), '|', s.sat.slice(0, 6).map(x => `${x.kad}:${x.sag}`).join(', '));
    }
    await p.screenshot({ path: `${klasor}/${ad}_${en}_liste.png` });
    await p.click('#mmCevKapat'); await p.waitForTimeout(200);
    bekle(await p.evaluate(() => !document.getElementById('modal')), `${ad}/${en}: Kapat çalışmadı`);
    bekle(hatalar.length === 0, `${ad}/${en}: sayfa hatası ${hatalar.slice(0, 2).join(' | ')}`);
    await p.close();
  }
  await b.close();
  console.log(hataSayisi ? `BAŞARISIZ (${hataSayisi})` : 'TAMAM');
  process.exit(hataSayisi ? 1 : 0);
})();
