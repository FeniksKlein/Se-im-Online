// 27.12.2026 · Karakter, Giyin Kuşan mağazası, gardırop, makam odası, ziyaret fotoğrafı ve albüm (sahte RPC; 390, 360, 320 px).
// Önce: node gelistirici/build/derle.js · node gelistirici/test/karakter_arayuz.js [ekran-klasörü]
const fs = require('fs'), path = require('path'), assert = require('assert/strict'); const { chromium } = require('playwright');
const kok = path.join(__dirname, '../..'), gorsel = path.join(kok, 'docs/karakter'), klasor = process.argv[2] || '/tmp/karakter_ekran'; fs.mkdirSync(klasor, { recursive: true });
// Katalog, sunucudaki SQL'in kendisinden okunur: ürün eklenince test kendiliğinden kapsar
const sql = fs.readFileSync(path.join(__dirname, '../sql/zz_20261227_karakter_magaza.sql'), 'utf8');
const blok = t => { const a = sql.indexOf('insert into oyun.' + t + '('), b = sql.indexOf('\non conflict', a); return sql.slice(sql.indexOf('values', a), b).split('\n').filter(x => /^\s+\(/.test(x)); };
const alan = s => { const o = []; let i = s.indexOf('(') + 1, c = '', q = false, d = 0; for (; i < s.length; i++) { const h = s[i]; if (q) { if (h === "'" && s[i + 1] === "'") { c += "'"; i++; } else if (h === "'") q = false; else c += h; } else if (h === "'") q = true; else if (h === '[') { d++; c += '|'; } else if (h === ']') d--; else if (h === ',' && !d) { o.push(c.trim()); c = ''; } else if (h === ')') { o.push(c.trim()); break; } else c += h; } return o; };
const T = x => x === 'true', yuz = blok('krk_yuz').map(alan).map(a => ({ kod: a[0], cins: a[1], yas: a[2], sac: a[3].replace(/^array\|/, '').split('::')[0].split(',').map(x => x.trim()) }));
const urun = blok('krk_urun').map(alan).map(a => ({ id: a[0], ad: a[1], m: a[2], kat: a[3], c: a[4], yuva: a[5], f: +a[6], ac: a[7], r: JSON.parse(a[8].replace('::jsonb', '')), kap: T(a[9]), kisa: T(a[10]), uzun: T(a[11]), yalniz: T(a[12]), etek: T(a[13]), yeni: T(a[14]), aktif: true }));
const oda = blok('krk_oda_urun').map(alan).map(a => ({ id: a[0], ad: a[1], yer: a[2], f: +a[3], ac: a[4], ucretsiz: T(a[5]), yeni: T(a[6]), aktif: true }));
assert.equal(yuz.length, 40); assert.ok(urun.length >= 60 && oda.length >= 30);
// 1) Bütün görseller yerinde mi: 40 yüz × saç × sakal, her ürünün her rengi, her oda eşyası
const eksik = []; const var_ = y => { if (!fs.existsSync(path.join(gorsel, y))) eksik.push(y); }, km = JSON.parse(fs.readFileSync(path.join(gorsel, 'katman.json'))), kat = Object.fromEntries(km.urun.map(u => [u.id, u.k]));
for (const y of yuz) { for (const s of y.sac) for (const d of ['kafa/', 'mini/']) var_(d + y.kod + '_' + s + '.webp'); if (y.cins === 'e') for (const s of ['kirli', 'kisa', 'gur', 'biyik', 'pos', 'keci']) for (const d of ['kafa/', 'mini/']) var_(d + y.kod + '_b_' + s + '.webp'); else for (const d of ['kafa/', 'mini/']) var_(d + y.kod + '_ortu.webp'); assert.ok(km.ten[y.kod] && km.goz[y.kod], y.kod); }
for (const u of urun) u.r.forEach((_, i) => { var_('foto/' + u.id + '_' + i + '.webp'); const k = kat[u.id] && kat[u.id][i]; assert.ok(k, u.id + ' katmanda yok'); if (u.yuva === 'ortu') assert.ok(km.ortu[k]); else var_('giy/' + k + '.webp'); if (['ust', 'gozluk', 'kravat', 'kolye'].includes(u.yuva)) var_('mini/' + k + '.webp'); });
for (const o of oda) { var_('oda/' + o.id + '.webp'); var_('foto/' + o.id + '.webp'); }
for (const a of ['foto/afis1.webp', 'foto/afis2.webp', 'foto/afis3.webp', 'foto/afis4.webp', 'foto/afis5.webp', 'yazi.css', 'lisans.txt', ...['meclis', 'studyo', 'miting'].flatMap(s => ['sahne/' + s + '.webp', 'sahne/' + s + '_on.webp'])]) var_(a);
assert.deepEqual(eksik, [], 'eksik görsel: ' + eksik.length);
// 2) Satışta açık kıyafet yok (Ercan: "Bikini falan olmasın, çok açık kıyafetler olmasın")
assert.ok(!urun.some(u => /bikini|mayo|iç çamaş|gecelik|büstiyer|askılı/i.test(u.ad + ' ' + u.ac)));

function sahte(K) {
  const W = window, z = () => new Date().toISOString(), P = { id: 1, ad: 'Cumhuriyet Yolu Partisi', kisa: 'CYP', renk: '#1f6fb8', amblem: 'a_yildiz' }, kisi = (kad, ad) => ({ kad, ad, unvan: 'İzmir Milletvekili', parti: P });
  const U = Object.fromEntries(K.urun.map(u => [u.id, u])), O = Object.fromEntries(K.oda.map(u => [u.id, u])), Y = ['ust', 'alt', 'ayak', 'gozluk', 'kravat', 'ortu', 'kolye', 'canta'], kod = (k, g) => 'K1~' + [k.yuz, k.ten, k.sac, k.sac_renk, k.sakal].concat(Y.map(y => g[y] ? g[y].join('.') : '')).join('~');
  const ucret = K.oda.filter(o => o.ucretsiz), s = W.__s = { acik: true, karakter: null, giy: null, kod: null, para: 200000, dolap: [], kombin: [], oda: null, esya: [], istek: 1, foto_kapali: false, katalog: 'x' }, m = W.__m = { cagri: [], foto: [], istek: [{ id: 7, zaman: z(), kisi: kisi('zehra', 'Zehra Aydoğan'), kod: 'K1~k09~2~kut~2~~k20.0~ka1.0~ks5.0~~~kes.0~~' }], no: 10 };
  const kop = x => JSON.parse(JSON.stringify(x)), dur = () => kop(s), hepsi = { duvar: 'duvar_ceviz', perde: 'perde_lacivert', koltuk: 'koltuk_bordo', masa: 'masa_mermer', sol: 'sol_vitrin', isimlik: 'ust_kristal' };
  W.API_TEST = { oturum: async () => null, oturumDinle() {}, async rpc(f, a) {
    if (/^krk_/.test(f)) m.cagri.push([f, kop(a || {})]);
    if (f === 'durum') return { profil: { id: 'x', kad: 'ben', il_id: 35, il_ad: 'İzmir', yetkiler: { liste: [] }, cuzdan: { para: s.para }, makamlar: [], olusturma: z(), parti: P }, okunmamis: {}, takvim: [], simdi: z() };
    if (f === 'kimlikler') return Object.fromEntries(a.p_kadlar.map(k => [k, { avatar: k === 'ben' ? s.kod : k === 'zehra' ? m.istek0 || 'K1~k09~2~kut~2~~k20.0~ka1.0~ks5.0~~~kes.0~~' : k === 'eski' ? '1-1-0-0-0-0-1' : null }]));
    if (f === 'oyuncu_ad_soyad') return W.__adsiz ? null : 'Deniz Yılmaz';   // canlıdaki gibi: durum ad soyadı göndermez
    if (f === 'oyuncu_kart') return { kad: a.p_kad, il_ad: 'İzmir', parti: P, gecmis: [], katilim: z(), ben: a.p_kad === 'ben', takip_ediyorum: false };
    if (f === 'krk_durum') return dur(); if (f === 'krk_katalog') return Object.assign({ surum: 'x' }, kop(K));
    if (f === 'krk_olustur') { if (s.karakter) throw new Error('Karakterini daha önce oluşturdun. Cinsiyet ve görünüş değiştirilemez.'); const e = a.p_yuz[0] === 'e'; s.karakter = { cins: a.p_yuz[0], yuz: a.p_yuz, ten: a.p_ten, sac: a.p_sac, sac_renk: a.p_sac_renk, sakal: a.p_sakal }; s.dolap = (e ? ['e7', 'ea1', 'es1'] : ['k11', 'ka1', 'ks4', 'kes', 'k20', 'ks5']).map(x => [x, 0]); s.giy = e ? { ust: ['e7', 0], alt: ['ea1', 0], ayak: ['es1', 0] } : { ust: ['k11', 0], alt: ['ka1', 0], ayak: ['ks4', 0] }; s.kod = kod(s.karakter, s.giy); s.esya = ucret.map(o => o.id); s.oda = Object.fromEntries(ucret.map(o => [o.yer, o.id])); return dur(); }
    if (f === 'krk_satin_al') { const t = a.p_kiyafet.reduce((q, x) => q + U[x[0]].f, 0) + a.p_oda.reduce((q, x) => q + O[x].f, 0); if (t !== a.p_toplam) throw new Error('Fiyatlar güncellendi.'); if (t > s.para) throw new Error('Cüzdanında yeterli para yok.'); s.para -= t; s.dolap.unshift(...a.p_kiyafet); s.esya.unshift(...a.p_oda); return dur(); }
    if (f === 'krk_giy') { s.giy = a.p_giy; s.kod = kod(s.karakter, s.giy); return { giy: s.giy, kod: s.kod }; } if (f === 'krk_oda') { s.oda = a.p_yerlesim; return { oda: s.oda }; }
    if (f === 'krk_kombin') { if (a.p_giy) s.kombin.unshift({ id: ++m.no, giy: a.p_giy }); else s.kombin = s.kombin.filter(k => k.id !== a.p_sil); return kop(s.kombin); }
    if (f === 'krk_makam') { const b = a.p_kad === 'ben'; return { kisi: b ? kisi('ben', 'Deniz Yılmaz') : kisi(a.p_kad, 'Zehra Aydoğan'), ben: b, kod: b ? s.kod : 'K1~k09~2~kut~2~~k20.0~ka1.0~ks5.0~~~kes.0~~', oda: b ? s.oda : hepsi, foto: b ? null : 'olur', album: m.foto.filter(x => x.albumde).length, ziyaretci: 3, son: [{ kisi: kisi('zehra', 'Zehra Aydoğan'), zaman: z() }] }; }
    if (f === 'krk_foto_iste') return { tamam: true };
    if (f === 'krk_kutu') return { foto_kapali: s.foto_kapali, istek: kop(m.istek), foto: kop(m.foto) }; if (f === 'krk_foto_ayar') { s.foto_kapali = a.p_kapali; return { foto_kapali: s.foto_kapali }; }
    if (f === 'krk_foto_yanit') { const i = m.istek.find(x => x.id === a.p_id); m.istek = m.istek.filter(x => x !== i); s.istek = m.istek.length; if (!a.p_kabul) return { tamam: true }; const fo = { id: ++m.no, sahip: kisi('ben', 'Deniz Yılmaz'), konuk: i.kisi, kare: { s: s.kod, k: i.kod, oda: s.oda, su: 'İzmir Milletvekili', ku: 'İzmir Milletvekili' }, zaman: z(), albumde: false }; m.foto.unshift(fo); return { tamam: true, foto: kop(fo) }; }
    if (f === 'krk_album') return { kisi: kisi(a.p_kad, 'Deniz Yılmaz'), ben: a.p_kad === 'ben', mod: false, foto: kop(m.foto.filter(x => x.albumde)) };
    if (f === 'krk_album_ekle') { const x = m.foto.find(q => q.id === a.p_foto); x.albumde = true; x.yazi = a.p_yazi; return { tamam: true, yazi: a.p_yazi }; } if (f === 'krk_album_kaldir') { const x = m.foto.find(q => q.id === a.p_foto); x.albumde = false; x.yazi = null; return { tamam: true }; }
    if (f === 'krk_biyografi') return { biyografi: a.p_biyografi };
    throw new Error('test: ' + f);
  } };
}
const html = fs.readFileSync(path.join(__dirname, '../dist/index.html'), 'utf8').replace(/<script src="https:[^"]+"><\/script>/g, '').replace(/<script defer src="halk-org-davet[^"]*"><\/script>/g, '')
  .replace('<body>', () => '<body><script>(' + sahte + ')(' + JSON.stringify({ yuz, urun, oda }).replace(/</g, '\\u003c') + ')</script>');
const TUR = { '.webp': 'image/webp', '.json': 'application/json', '.css': 'text/css', '.txt': 'text/plain' };
(async () => {
  const b = await chromium.launch({ executablePath: process.env.CHROME_YOLU || undefined });
  for (const gen of [390, 360, 320]) for (const cins of gen === 390 ? ['e', 'k'] : ['k']) {
    const c = await b.newContext({ viewport: { width: gen, height: gen === 320 ? 568 : 844 }, isMobile: true, hasTouch: true, locale: 'tr-TR' }), p = await c.newPage(), kotu = [], yok = [];
    p.on('pageerror', e => { if (/krk|KRK|karakter/i.test(e.message + e.stack)) kotu.push(e.message); });
    await c.route('**/*', r => { const u = new URL(r.request().url()), n = u.pathname.indexOf('/karakter/'); if (u.host !== 'feniksklein.github.io' || n < 0) return r.abort(); const f = path.join(gorsel, u.pathname.slice(n + 10)); if (!fs.existsSync(f)) { yok.push(u.pathname); return r.fulfill({ status: 404, body: '' }); } return r.fulfill({ status: 200, contentType: TUR[path.extname(f)], headers: { 'access-control-allow-origin': '*' }, body: fs.readFileSync(f) }); });
    await p.setContent(html, { waitUntil: 'load' }); await p.waitForFunction(() => typeof sekmeAc === 'function' && window.SO_KARAKTER);
    await p.evaluate(async () => { API = window.API_TEST; D.durum = await API.rpc('durum'); });
    const ic = f => p.evaluate(f => { const e = document.getElementById('krkEv'); return e ? (0, eval)('(' + f + ')')(e.shadowRoot) : null; }, String(f));
    const bas = async (a, ms = 160) => { const ok = await p.evaluate(a => { const e = document.getElementById('krkEv'), x = e && [...e.shadowRoot.querySelectorAll('[data-a]')].find(q => q.dataset.a === a && !q.disabled); if (x) x.click(); return !!x; }, a); assert.ok(ok, 'düğme yok: ' + a); await p.waitForTimeout(ms); };
    const bak = async ad => {
      await p.waitForTimeout(450); const o = await ic(k => { const g = k.getElementById('govde'), g2 = x => x.getBoundingClientRect(); return { yatay: g.scrollWidth > g.clientWidth + 1, tasan: [...k.querySelectorAll('#govde *,#alt *,#yap *')].filter(x => g2(x).width && g2(x).right > innerWidth + 1 && !x.closest('.kay')).map(x => x.tagName + '.' + x.className).slice(0, 4), kucuk: [...k.querySelectorAll('button')].filter(x => g2(x).width && g2(x).height < 43.5 && !x.closest('.rn')).map(x => (x.dataset.a || '') + ' ' + Math.round(g2(x).height)).slice(0, 4), ust: (() => { const c = k.querySelector('.cuz'), h = k.querySelector('.marka') || k.querySelector('.ub h1'); return !!(c && h && (g2(h).right > g2(c).left + 1 || h.scrollWidth > h.clientWidth + 1)); })(), yazi: [...k.querySelectorAll('input,textarea,select')].filter(x => parseFloat(getComputedStyle(x).fontSize) < 16).length }; });
      assert.deepEqual(o, { yatay: false, tasan: [], kucuk: [], ust: false, yazi: 0 }, gen + ' ' + ad); await p.screenshot({ path: path.join(klasor, `${gen}${cins}_${ad}.png`) });
    };
    const son = f => p.evaluate(f => { const l = __m.cagri.filter(x => x[0] === f); return l.length ? l[l.length - 1][1] : null; }, f);
    // Oluşturma: tek sefer, önce uyarı
    await p.evaluate(() => KRKE.ac('hub')); await p.waitForTimeout(400); await bak('01_hub_bos'); await bas('olusturac', 500);
    if (cins === 'k') { await bas('cins:k'); await bas('o:yuz:k03'); } else { await bas('o:yuz:e02'); }
    await bak('02_yuz'); for (const s of ['ten', 'sac', 'renk'].concat(cins === 'e' ? ['sakal'] : [])) { await bas('osek:' + s); await bak('03_' + s); }
    if (cins === 'e') await bas('o:sakal:kisa'); else assert.equal(await ic(k => !!k.querySelector('[data-a="osek:sakal"]')), false);
    await bas('oson'); const uy = await ic(k => k.getElementById('yap').innerText); assert.match(uy, /Emin misin\?/); assert.match(uy, /bir daha değiştiremezsin/); assert.equal(await son('krk_olustur'), null, 'onaydan önce kayıt olmamalı'); await bak('04_eminmisin');
    await bas('kapa'); assert.equal(await son('krk_olustur'), null); await bas('oson'); await bas('okaydet', 500); assert.equal((await son('krk_olustur')).p_yuz, cins === 'k' ? 'k03' : 'e02'); await bak('05_hub'); assert.match(await ic(k => k.getElementById('govde').innerText), /Deniz Yılmaz/);
    assert.equal(await ic(k => [...k.querySelectorAll('[data-a]')].some(x => /^(olusturac|cins|o:|osek)/.test(x.dataset.a))), false, 'kaydedilen görünüş değiştirilememeli');
    // Mağaza: kıyafet + oda, sepet, satın alma
    await bas('git:magaza', 400); await bak('06_magaza'); assert.ok(await ic(k => k.querySelectorAll('.ur').length) > 20); const u1 = cins === 'k' ? 'k1' : 'e1', f1 = urun.find(u => u.id === u1).f, f2 = oda.find(o => o.id === 'sol_kitaplik').f, f3 = oda.find(o => o.id === 'ust_cay').f + oda.find(o => o.id === 'ust_pirinc').f;
    await bas('ac:' + u1, 300); await bas('kip:ben', 500); await bak('07_ustumde'); await bas('ekle'); await bas('geri', 300); await bas('bolum:oda', 300); await bak('08_oda'); await bas('ac:sol_kitaplik', 300); await bas('kip:ben', 500); await bak('09_odamda'); await bas('ekle'); await bas('geri', 200); await bas('hizli:ust_cay'); await bas('hizli:ust_pirinc'); await bas('sepet'); await bak('10_sepet'); await bas('satinal', 500);
    const al = await son('krk_satin_al'); assert.deepEqual(al, { p_kiyafet: [[u1, 0]], p_oda: ['sol_kitaplik', 'ust_cay', 'ust_pirinc'], p_toplam: f1 + f2 + f3 }); assert.equal(await p.evaluate(() => __s.para), 200000 - f1 - f2 - f3); await bak('11_alindi');
    await p.evaluate(() => { window.__yazi = []; const f = CanvasRenderingContext2D.prototype.fillText; CanvasRenderingContext2D.prototype.fillText = function (t) { __yazi.push(String(t)); return f.apply(this, arguments); }; });
    await bas('hepsioda', 900); assert.equal((await son('krk_oda')).p_yerlesim.sol, 'sol_kitaplik'); await bak('12_doseme'); assert.deepEqual([...new Set(await p.evaluate(() => __yazi))], ['DENİZ YILMAZ'], 'isimlikte nick değil ad soyad yazmalı'); await bas('geri', 300); while (await ic(k => !!k.querySelector('.mg'))) await bas('geri', 200);
    // Gardırop + kombin; başörtüsü kuralı
    await bas('git:gardirop', 400); await bas('giy:' + u1 + ':0', 900); assert.deepEqual((await son('krk_giy')).p_giy.ust, [u1, 0]); await bas('kaydet', 300); assert.equal(await ic(k => k.querySelectorAll('.kom>div').length), 1); await bak('13_gardirop');
    if (cins === 'k') {
      await bas('yuva:ortu'); await bas('giy:kes:0', 900); const g = (await son('krk_giy')).p_giy, kap = Object.fromEntries(urun.map(u => [u.id, u.kap || u.yuva === 'ortu'])); assert.deepEqual(g.ortu, ['kes', 0]); for (const y in g) assert.ok(kap[g[y][0]], y + ' başörtüsüyle uygun değil'); await bak('14_basortusu');
      await bas('yuva:ust'); assert.ok(await ic(k => [...k.querySelectorAll('.dol [aria-disabled=true]')].length) >= 1); await bas('geri', 300); await bas('git:magaza', 400); const l = await ic(k => [...k.querySelectorAll('.ur .ft')].map(x => x.dataset.a.slice(3))); assert.ok(l.length > 5 && l.every(i => kap[i]), 'mağazada yalnız uygun ürünler'); await bak('15_kapali_magaza'); await bas('geri', 200);
    } else await bas('geri', 300);
    // Ziyaret, fotoğraf, albüm
    await bas('git:kutu', 500); await bak('16_kutu'); await bas('fkabul:7', 700); await bak('17_fotograf'); await bas('fyaz'); await ic(k => { k.getElementById('fy').value = 'Verimli bir görüşme oldu.'; }); await bas('fyayin', 400); assert.equal((await son('krk_album_ekle')).p_yazi, 'Verimli bir görüşme oldu.'); await bas('geri', 300); await bas('geri', 300);
    await bas('album:ben', 600); assert.equal(await ic(k => k.querySelectorAll('.fiz button').length), 1); await bak('18_album'); await bas(await ic(k => k.querySelector('.fiz button').dataset.a), 400); await bas('fkaldir', 400); assert.ok(await son('krk_album_kaldir')); await bas('geri', 400); assert.equal(await ic(k => k.querySelectorAll('.fiz button').length), 0);
    await p.evaluate(() => KRKE.kapat()); assert.equal(await p.$('#krkEv'), null);
    await p.evaluate(() => oyuncuKart('zehra')); await p.waitForSelector('#krkMakam'); await p.click('#krkMakam'); await p.waitForTimeout(900); await bak('19_makam'); await bas('foto', 300); assert.equal((await son('krk_foto_iste')).p_kad, 'zehra'); assert.equal(await p.evaluate(() => KRKE.geri()), true); await p.waitForTimeout(200); assert.equal(await p.$('#krkEv'), null, 'geri tuşu ekranı kapatmalı');
    // Oyun ekranları: yeni karakter resim, eski portre çizim, karakteri olmayan baş harf; sahneler
    const e = await p.evaluate(async () => { const y = document.createElement('div'); y.id = 'den'; y.style.cssText = 'position:fixed;inset:0;z-index:99;background:#0e1530;overflow:auto'; y.innerHTML = ['ben', 'zehra', 'eski', 'hic'].map(k => portre(k, '#1f6fb8', 44)).join('') + krkSahne('miting', ['ben'], { renk: '#2e7d32' }) + krkSahne('meclis', ['zehra']) + krkSahne('kadro', ['zehra', 'ben', 'hic'], { renk: '#1f6fb8', yazi: 'CYP' }) + krkSahne('meclis', ['hic']); document.body.append(y); await portreleriTazele(y); await new Promise(r => setTimeout(r, 2500)); return { krk: y.querySelectorAll('image[data-krk][href^="data:image"]').length, svg: y.querySelectorAll('svg.portre').length, acik: y.querySelectorAll('.krk-sh.ac').length, bos: y.querySelectorAll('.krk-sh:not(.ac)').length, renk: y.querySelector('svg.portre rect').getAttribute('fill') }; });
    assert.deepEqual(e, { krk: 2, svg: 4, acik: 3, bos: 1, renk: '#1f6fb8' }); await p.screenshot({ path: path.join(klasor, `${gen}${cins}_20_sahneler.png`) });
    assert.deepEqual([kotu, yok], [[], []]); await c.close(); console.log(gen + ' px ' + (cins === 'k' ? 'kadın' : 'erkek') + ' tamam');
  }
  // Sunucuda kapalıyken (krk_ayar.acik=false ya da işlevler henüz yokken) hiçbir giriş görünmez, eski portre düzenleyici çalışır
  for (const yokMu of [false, true]) {
    const c = await b.newContext({ viewport: { width: 390, height: 844 } }), p = await c.newPage(); await c.route('**/*', r => r.abort()); await p.setContent(html, { waitUntil: 'load' }); await p.waitForFunction(() => window.SO_KARAKTER && window.SO_ALT_MENU);
    const o = await p.evaluate(async yokMu => { const asil = window.API_TEST.rpc; API = Object.assign({}, window.API_TEST, { rpc: async (f, a) => { if (yokMu && /^krk_/.test(f)) throw new Error('Could not find the function public.' + f); return asil(f, a); } }); __s.acik = false; D.durum = await API.rpc('durum'); sekmeAc('gundem'); await new Promise(r => setTimeout(r, 1500)); const g = (document.getElementById('krkDavet') || {}).innerHTML || ''; sekmeAc('k_ben'); await new Promise(r => setTimeout(r, 1200)); const h = (document.getElementById('krkKart') || {}).innerHTML || '', m = [...document.querySelectorAll('[data-am-kart]')].filter(x => /Karakterim|Giyin|Makam odam|Albümüm/.test(x.innerText)).length; await portreModal(); await new Promise(r => setTimeout(r, 400)); return { g, h, m, eski: !!document.querySelector('#ptOnizle'), yeni: !!document.querySelector('#krkEv') }; }, yokMu);
    assert.deepEqual(o, { g: '', h: '', m: 0, eski: true, yeni: false }); await c.close();
  }
  console.log('kapalıyken gizli: tamam');
  await b.close(); console.log('karakter_arayuz TAMAM', klasor);
})().catch(e => { console.error(e); process.exit(1); });
