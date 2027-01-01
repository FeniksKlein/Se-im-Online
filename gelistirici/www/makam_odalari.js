/* =====================================================================
   31.12.2026 · MAKAM ODALARI (window.MKO) — bakanlar, valiler, belediye başkanları, il başkanları, Meclis, yüksek kurumlar, oda/sendika/dernek
   Ercan: "Bakanlara makam odası" · "belediye başkanı vali il başkanları vs bunlara da makamlar oluştur görevlerine yakışır şekilde"
   - Sunucu: sql/zz_20261231_makam_odalari.sql (makam_odalari, makam_odam; yalnız okur). Canlı Oyun Yönetimi › `makam_odalari` kapalıyken hiçbir giriş görünmez.
   - Oda resimleri docs/kulliye/<oda>.webp (+ _on, _k; il başkanında _p = parti renginin geleceği yüzeyler). Çizim: gelistirici/makam/OKU.md.
   - Çizim ve görünüm kulliye.js'ten (KLY._ciz, KLY.stil) gelir; kulliye.js'ten SONRA yüklenir.
   ===================================================================== */
(function () {
  'use strict';
  if (window.MKO) return;
  var K = function () { return window.KLY; };
  /* her odanın bir cümlesi */
  var YAZI = {
    bk_adalet: 'Terazi, kanun kitapları ve lacivert kadife. Yargının işleyişi bu masadan izlenir.', bk_disisleri: 'Dünya haritası ve yerküre. Dış ilişkiler ve görüşmeler buradan yürür.', bk_icisleri: '81 ilin durumu iki ekranda. Asayiş ve il yönetimi bu odadan izlenir.',
    bk_maliye: 'Bütçe ekranı, kasa ve altın külçeler. Devletin gelir gider hesabı burada tutulur.', bk_savunma: 'Haki kadife, uçak ve gemi maketleri. Ülke savunması bu odada planlanır.', bk_egitim: 'Kara tahta, yerküre ve kitaplar. Okullar ve öğretmenler bu odanın işi.',
    bk_saglik: 'Beyaz ve turkuaz, ferah bir oda. Hastaneler ve halk sağlığı buradan yönetilir.', bk_sanayi: 'Robot kol, dişliler ve rüzgâr türbini maketi. Üretim ve teknoloji burada konuşulur.', bk_ticaret: 'Liman tablosu, konteynerler ve terazi. İç ve dış ticaret bu odadan izlenir.',
    bk_ulastirma: 'Hızlı tren ve asma köprü maketleri. Yollar, köprüler ve hatlar burada planlanır.', bk_calisma: 'Renk renk baretler ve iş güvenliği afişleri. Çalışanın hakkı bu odada aranır.', bk_kultur: 'Kapadokya tablosu, amforalar ve kupalar. Kültür, turizm, gençlik ve spor bir arada.',
    bk_cevre: 'Orman tablosu, bitkiler ve şehir maketi. Tarla, orman ve şehirler bu odanın işi.', bk_genel: 'Klasik bakanlık odası: ceviz kitaplık ve bordo kadife.',
    vali: 'Bordo kadife ve maun. Devleti ilde temsil eden makam.', bel: 'Ortada şehir maketi, duvarda şehir planı. Şehrin işleri bu masada konuşulur.', ilb: 'Partinin renkleriyle döşenmiş çalışma odası. İl teşkilatı buradan yönetilir.', mv: 'Kitaplıklı, sade çalışma odası. Kanun teklifleri burada yazılır, seçmen burada dinlenir.',
    tbmm: 'Turkuaz kadife, sandalye tablosu ve oturum tokmağı. Genel Kurulu yöneten makam.', ym: 'Koyu ahşap, cübbe ve terazi. Son söz bu odada söylenir.', tcmb: 'Piyasa ekranları ve altın külçeler. Faiz kararı bu odadan çıkar.', baro: 'Kanun kitapları ve cübbe. Avukatların temsilcisi burada çalışır.',
    elci: 'Fildişi duvarlar, dünya haritası ve yerküre. Türkiye yurt dışında buradan temsil edilir.', oda: 'Ticaret ekranı ve örnek ürün rafları. Esnaf ve şirketler burada dinlenir.', sendika: 'Baretler, megafon ve afişler. Çalışanların sesi bu odadan çıkar.', dernek: 'Renkli afişler ve bol ışık. Gönüllüler burada buluşur.'
  };
  var GRUP = [['bakan', 'Bakanlar'], ['il', 'İller'], ['devlet', 'Kurumlar'], ['kurum', 'Dernekler']];
  var BASLIK = { bakan: 'Bakanlar', vali: 'Vali ve belediye', bel: 'Vali ve belediye', oda: 'Ticaret odası', il_bsk: 'İl başkanları', mv: 'Milletvekilleri', tbmm: 'Yüksek makamlar', ym: 'Yüksek makamlar', tcmb: 'Yüksek makamlar', baro: 'Yüksek makamlar', elci: 'Büyükelçiler', isen: 'Sendikalar', sendika: 'Sendikalar', dernek: 'Dernekler' };
  var S = { grup: 'bakan', il: null, ara: '', v: null, sec: null, yakin: false, bekle: null, yok: false, no: 0, hep: {} }, OB = {};
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var varF = function (a) { return typeof window[a] === 'function'; };
  function acik() { try { return !S.yok && !!window.KRK && !!K() && window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.moduller && UZAKTAN.durum.moduller.makam_odalari === true; } catch (_) { return false; } }
  function im(o, ek) { return K().ADR + o + (ek || '') + '.webp?v=' + K().SUR; }
  function anahtar(o) { return [o.makam, o.kimlik, o.kisi && o.kisi.kad].join('|'); }
  function gorevde(b) { var t; try { t = simdi(); } catch (_) { t = Date.now(); } var g = Math.floor((t - new Date(b).getTime()) / 864e5); return !(g >= 0) ? '' : g < 1 ? 'bugün başladı' : g + ' gündür görevde'; }
  function kisa(u) { return u.replace(/ (Genel )?Başkanı$/, ''); }

  function stil() {
    K().stil(); if (document.getElementById('mkoStil')) return; var s = document.createElement('style'); s.id = 'mkoStil';
    s.textContent = [
      '.mko-iz{display:grid;grid-template-columns:repeat(3,1fr);gap:9px;margin:0 0 14px}',
      '.mko-iz button{position:relative;display:flex;flex-direction:column;padding:0 0 9px;border:0;border-radius:14px;overflow:hidden;background:var(--panel,#151E3D);color:var(--txt,#fff);font:inherit;text-align:center;cursor:pointer;box-shadow:inset 0 0 0 1px var(--line2,rgba(255,255,255,.12))}',
      '.mko-iz img{display:block;width:100%;aspect-ratio:1/1;object-fit:cover;object-position:50% 46%;background:#22180f}.mko-iz b{display:block;margin:8px 5px 0;font-size:13px;line-height:1.22;font-weight:800;overflow-wrap:anywhere;hyphens:auto}.mko-iz small{display:block;margin:3px 5px 0;font-size:12.5px;line-height:1.25;color:var(--mut,#98A4C4);overflow-wrap:anywhere}',
      '.mko-iz button.on::after{content:"";position:absolute;inset:0;border-radius:14px;box-shadow:inset 0 0 0 2.5px var(--kg);pointer-events:none}',
      '.mko-h{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:18px 2px 9px;font-family:var(--disp);font-size:18px;line-height:1.25;font-weight:800;color:var(--txt,#fff)}.mko-h em{font-family:inherit;font-style:normal;font-size:13.5px;font-weight:700;color:var(--mut,#98A4C4)}',
      '.mko-l{margin:0 0 14px;border-radius:16px;overflow:hidden;background:var(--panel,#151E3D);box-shadow:inset 0 0 0 1px var(--line2,rgba(255,255,255,.1))}',
      '.mko-l button{display:flex;align-items:center;gap:12px;width:100%;min-height:62px;padding:9px 12px;border:0;border-top:1px solid var(--line,rgba(255,255,255,.07));background:none;color:var(--txt,#fff);font:inherit;text-align:left;cursor:pointer}.mko-l button:first-child{border-top:0}.mko-l button.on{background:rgba(217,178,91,.14)}',
      '.mko-l img{flex:none;width:46px;height:46px;border-radius:11px;object-fit:cover;object-position:50% 46%;background:#22180f}.mko-l span{flex:1;min-width:0}.mko-l b{display:block;font-size:15.5px;line-height:1.25;overflow-wrap:anywhere}.mko-l small{display:block;margin-top:2px;font-size:13.5px;line-height:1.35;color:var(--mut,#98A4C4);overflow-wrap:anywhere}.mko-l i{flex:none;width:10px;height:28px;border-radius:5px}',
      '.mko-a{margin:0 0 12px}.mko-a label{display:block;margin:0 0 6px;font-size:15px;font-weight:700;color:var(--txt,#fff)}.mko-a select,.mko-a input{display:block;width:100%;min-height:48px;padding:12px 14px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.16));background:var(--bg,#0b1026);color:var(--txt,#fff);font:inherit;font-size:16px;color-scheme:dark}.mko-a option{background:#141a38;color:#fff}',
      '@media(max-width:350px){.mko-iz{gap:6px}.mko-iz b{font-size:12.5px}.mko-iz small{font-size:12px}}'
    ].join(''); document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- veri: aynı liste 30 sn yeniden istenmez */
  function getir(zorla) {
    var k = S.grup + '|' + (S.grup === 'il' ? S.il || '' : '') + '|' + (S.grup === 'kurum' ? S.ara : ''), o = OB[k];
    if (!zorla && o && Date.now() - o.t < 30000) return Promise.resolve(o.v);
    return API.rpc('makam_odalari', { p_grup: S.grup, p_il: S.grup === 'il' ? S.il : null, p_ara: S.grup === 'kurum' && S.ara ? S.ara : null }).then(function (v) { OB[k] = { t: Date.now(), v: v }; return v; }, function (h) { if (/could not find|schema cache|404|does not exist/i.test(String(h && h.message))) S.yok = true; throw h; });
  }
  function kap() { return document.getElementById('mkoKap'); }
  function yukle(zorla) {
    var no = ++S.no; return getir(zorla).then(function (v) { if (no !== S.no || !kap()) return; S.v = v; if (v.il) S.il = v.il; secimYap(); ciz(); }, function (h) { if (no === S.no && kap()) kap().innerHTML = '<div class="kly-bos">' + esc(hata(h)) + '</div>'; });
  }
  function secimYap() {
    var l = S.v.odalar || [], b = S.bekle; S.bekle = null; if (b) { var x = l.filter(function (o) { return anahtar(o) === b; })[0]; if (x) { S.sec = b; return; } }
    if (l.some(function (o) { return anahtar(o) === S.sec; })) return; var i = l.filter(function (o) { return o.ben; })[0] || l.filter(function (o) { return o.kisi; })[0] || l[0]; S.sec = i ? anahtar(i) : null;
  }
  function secili() { return ((S.v && S.v.odalar) || []).filter(function (o) { return anahtar(o) === S.sec; })[0]; }

  /* ---------------------------------------------------------------- ekran */
  function ekran() { stil(); iskelet('Makam odaları', '<div class="kly" id="mkoKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); return yukle(true); }
  function ac(o) {
    if (o && typeof o === 'object') { S.grup = GRUP_[o.makam] || 'bakan'; S.il = o.il || S.il; S.ara = S.grup === 'kurum' && o.makam === 'dernek' ? String(o.kurum || '').slice(0, 40) : ''; S.bekle = anahtar(o); }
    else if (typeof o === 'string' && GRUP.some(function (g) { return g[0] === o; })) S.grup = o;
    S.yakin = false; S.hep = {}; try { modalKapat(); } catch (_) {} ekranAc(ekran);
  }
  var GRUP_ = { bakan: 'bakan', vali: 'il', bel: 'il', il_bsk: 'il', mv: 'il', oda: 'il', tbmm: 'devlet', ym: 'devlet', tcmb: 'devlet', baro: 'devlet', elci: 'devlet', isen: 'kurum', sendika: 'kurum', dernek: 'kurum' };
  function renkAl(o) { return o.oda === 'ilb' ? (o.parti && o.parti.renk) || '#8a93a5' : null; }
  function dg(a, ad, c, ek) { return '<button type="button" class="kly-b ' + (c || '') + '" data-mko="' + a + '"' + (ek || '') + '>' + ad + '</button>'; }
  function sat(a, b, k) { return '<button type="button" class="kly-sat" data-mko="is" data-k="' + a + '"><span><b>' + b + '</b><small>' + k + '</small></span><i>›</i></button>'; }
  /* makam sahibine: işini gördüğü ekranlar */
  var IS = {
    bakan: [['masa', 'Masandaki işler', 'Bekleyen her şey tek listede', 'masamAc'], ['bakanlik', 'Bakanlık masam', 'İcraat, etkinlik, bütçe ve karne', 'bakanlikMasamAc']], vali: [['vali', 'Valilik makamı', 'İl emirleri ve makam programı', 'valilikEkrani']], bel: [['masa', 'Masandaki işler', 'Bekleyen her şey tek listede', 'masamAc'], ['bel', 'Belediyem', 'Şehir yönetimi, bütçe, binalar ve ihaleler', 'soMakamGit']],
    il_bsk: [['ilb', 'İl Başkanlığı Masası', 'Kurul, karar, miting, il kongresi', 'ilBaskanligiGiris']], mv: [['masa', 'Masandaki işler', 'Bekleyen her şey tek listede', 'masamAc'], ['meclis', 'Meclis', 'Oylamalar, kanunlar, gruplar', 'sekmeAc'], ['kanun', 'Kanun teklifi ver', 'Teklifini hazırla', 'kanunTeklifEkrani']], tbmm: [['salon', 'Genel Kurul Salonu', 'Oturum, söz ve oylama', 'tbmmSalonAc'], ['meclis', 'Meclis', 'Başkanlık, gruplar, yasama', 'sekmeAc']],
    ym: [['adliye', 'Yüksek Mahkeme', 'Davalar ve kararlar', 'sekmeAc']], tcmb: [['tcmb', 'Merkez Bankası', 'Faiz kararı ve göstergeler', 'merkezBankasiEkrani']], baro: [['baro', 'Türkiye Barosu', 'Avukatlar, adli yardım, disiplin', 'baroAc']], elci: [['elci', 'Dünya masası', 'Görev ülken ve ilişkiler', 'dunyaMasasiEkrani']],
    oda: [['oda', 'Ticaret odası', 'Üyeler, aidat ve icraat', 'ticaretOdasiEkrani']], isen: [['isen', 'Sendikam', 'Üyeler, toplu sözleşme, eylem', 'isciSendikaDetay']], sendika: [['sendika', 'Sendikam', 'Üyeler ve sendika işleri', 'sendikaEkrani']], dernek: [['dernek', 'Dernekler', 'Derneğinin işleri', 'sekmeAc']]
  };
  function isGit(k) {
    var o = secili() || {}, id = +o.kimlik;
    switch (k) {
      case 'bakanlik': return bakanlikMasamAc(); case 'vali': window._vlIlkSekme = 'makam'; return ekranAc(valilikEkrani); case 'bel': return soMakamGit('bel'); case 'ilb': return ilBaskanligiGiris(); case 'meclis': return sekmeAc('meclis'); case 'kanun': return ekranAc(kanunTeklifEkrani);
      case 'salon': return tbmmSalonAc(); case 'adliye': return sekmeAc('adliye'); case 'tcmb': return ekranAc(merkezBankasiEkrani); case 'baro': return baroAc(); case 'elci': return ekranAc(dunyaMasasiEkrani); case 'oda': return ekranAc(function () { return ticaretOdasiEkrani(id); });
      case 'isen': return ekranAc(function () { return isciSendikaDetay(id); }); case 'sendika': return ekranAc(function () { return sendikaEkrani(id); }); case 'dernek': return sekmeAc('dernek'); case 'masa': return masamAc(); case 'gorev': return gorevMasasiAc(); case 'randevu': return randevuAc();
    }
  }
  function sahneHtml(o) {
    var k = o.kisi, bas = o.bas ? gorevde(o.bas) : '', h = '<div class="kly-sh"><canvas id="mkoOda" width="1200" height="1500" role="img" aria-label="' + esc(o.unvan + (k ? ', ' + k.ad : '')) + '"></canvas><button type="button" class="kly-yk" data-mko="yakin">' + (S.yakin ? 'Bütün oda' : 'Yakından bak') + '</button><div class="kly-kun"><b>' + esc(k ? k.ad : 'Makam boş') + '</b><span>' + esc(o.unvan + (k && bas ? ' · ' + bas : '')) + '</span></div></div>';
    h += '<div class="kly-k al"><h3>' + esc(o.kurum) + '</h3><p>' + esc(YAZI[o.oda] || '') + '</p>' + (k && !o.kod ? '<p class="kly-kc">' + (o.ben ? 'Karakterini oluşturursan makamında sen görünürsün.' : esc(k.ad) + ' henüz karakterini oluşturmadı.') + '</p>' : '') +
      (o.ben && !o.kod && window.KRKE ? dg('karakter', 'Karakterimi oluştur', 'iki') : '') +
      (k && !o.ben ? (o.sifat && varF('randevuIste') ? dg('iste', 'Randevu iste') : '') + dg('kart', esc(k.ad) + ' kimdir?', 'iki') : '') + '</div>';
    if (o.ben) h += '<div class="kly-k"><h3>Makamındaki işler</h3>' + (IS[o.makam] || []).filter(function (x) { return varF(x[3]); }).map(function (x) { return sat(x[0], x[1], x[2]); }).join('') + (varF('gorevMasasiAc') ? sat('gorev', 'Görev Masam', 'Makamının görevleri ve programları') : '') + (varF('randevuAc') && o.sifat ? sat('randevu', 'Randevu ve Ziyaret', 'Sana gelen talepler ve görüşmelerin') : '') + '</div>';
    return h;
  }
  function kutu(o) { var a = anahtar(o); return '<button type="button" data-mko="sec" data-k="' + esc(a) + '" class="' + (a === S.sec ? 'on' : '') + '" aria-pressed="' + (a === S.sec) + '"><img src="' + im(o.oda, '_k') + '" alt="" loading="lazy"><b lang="tr">' + esc(o.makam === 'bakan' ? BK[o.kimlik] || kisa(o.unvan.replace(/ Bakanı$/, '')) : o.unvan) + '</b><small>' + esc(o.kisi ? o.kisi.ad : 'Makam boş') + '</small></button>'; }
  var BK = { adalet: 'Adalet', disisleri: 'Dışişleri', icisleri: 'İçişleri', maliye: 'Hazine ve Maliye', savunma: 'Millî Savunma', egitim: 'Millî Eğitim', saglik: 'Sağlık', sanayi: 'Sanayi ve Teknoloji', ticaret: 'Ticaret', ulastirma: 'Ulaştırma', calisma: 'Çalışma' };
  function satir(o) { var a = anahtar(o), p = o.parti || (o.kisi && o.kisi.parti ? { kisa: o.kisi.parti, renk: o.kisi.renk } : null), alt = o.makam === 'mv' ? (p ? p.kisa : 'Bağımsız') : o.makam === 'il_bsk' ? (p ? p.kisa + ' İl Başkanı' : '') : o.unvan;
    return '<button type="button" data-mko="sec" data-k="' + esc(a) + '" class="' + (a === S.sec ? 'on' : '') + '" aria-pressed="' + (a === S.sec) + '"><img src="' + im(o.oda, '_k') + '" alt="" loading="lazy"><span><b>' + esc(o.kisi ? o.kisi.ad : 'Makam boş') + '</b><small>' + esc(alt) + '</small></span>' + (p && /^#[0-9a-f]{3,8}$/i.test(p.renk || '') && (o.makam === 'mv' || o.makam === 'il_bsk') ? '<i style="background:' + p.renk + '"></i>' : '') + '</button>'; }
  function listeHtml() {
    var l = S.v.odalar || [], g = [], h = ''; l.forEach(function (o) { var b = BASLIK[o.makam]; var x = g.filter(function (q) { return q[0] === b; })[0]; if (!x) g.push(x = [b, []]); x[1].push(o); });
    g.forEach(function (x) { var m = x[1][0].makam, izg = /^(bakan|vali|bel|tbmm|ym|tcmb|baro)$/.test(m), son = S.hep[x[0]] ? x[1].length : 12;
      h += '<h3 class="mko-h">' + esc(x[0]) + (izg ? '' : '<em>' + (x[0] === 'Dernekler' && x[1].length >= 60 ? 'en kalabalık 60' : x[1].length) + '</em>') + '</h3>';
      if (izg) h += '<div class="mko-iz"' + (x[1].length === 2 ? ' style="grid-template-columns:repeat(2,1fr)"' : '') + '>' + x[1].map(kutu).join('') + '</div>';
      else h += '<div class="mko-l">' + x[1].slice(0, son).map(satir).join('') + '</div>' + (x[1].length > son ? dg('hep', 'Hepsini göster (' + x[1].length + ')', 'iki', ' data-k="' + esc(x[0]) + '" style="margin:-4px 0 14px"') : ''); });
    return h || '<div class="kly-bos">' + (S.ara ? 'Bu adla kurum bulunamadı.' : 'Burada görevde kimse yok.') + '</div>';
  }
  function ilSecici() { var l = []; try { l = VERI.iller.slice().sort(function (a, b) { return String(a.ad).localeCompare(String(b.ad), 'tr'); }); } catch (_) {} return '<div class="mko-a"><label for="mkoIl">İl</label><select id="mkoIl">' + l.map(function (i) { return '<option value="' + i.id + '"' + (+i.id === +S.il ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join('') + '</select></div>'; }
  function ciz() {
    var k = kap(), v = S.v; if (!k || !v) return; if (!v.acik) { k.innerHTML = '<div class="kly-bos">Makam odaları şu an kapalı.</div>'; return; }
    var o = secili(), ben = (v.benim || []).filter(function (b) { return anahtar(b) !== S.sec; });
    k.innerHTML = '<div class="kly-sek" role="tablist">' + GRUP.map(function (g) { return '<button type="button" role="tab" aria-selected="' + (g[0] === S.grup) + '" class="' + (g[0] === S.grup ? 'on' : '') + '" data-mko="grup" data-k="' + g[0] + '">' + g[1] + '</button>'; }).join('') + '</div>' +
      (S.grup === 'il' ? ilSecici() : S.grup === 'kurum' ? '<div class="mko-a"><label for="mkoAra">Dernek ya da sendika ara</label><input id="mkoAra" maxlength="40" autocomplete="off" autocapitalize="off" spellcheck="false" enterkeyhint="search" placeholder="Kurumun adı" value="' + esc(S.ara) + '"></div>' : '') +
      (ben.length ? '<div class="mko-l">' + ben.map(function (b, i) { return '<button type="button" data-mko="benim" data-k="' + i + '"><img src="' + im(b.oda, '_k') + '" alt=""><span><b>Kendi makamına git</b><small>' + esc(b.unvan) + '</small></span></button>'; }).join('') + '</div>' : '') +
      '<div id="mkoSahne">' + (o ? sahneHtml(o) : '') + '</div><div id="mkoListe">' + listeHtml() + '</div>' +
      (S.grup === 'bakan' && K().acik() ? '<div class="kly-k"><button type="button" class="kly-sat" data-kly="ac" data-k="cb"><span><b>Cumhurbaşkanlığı makam odaları</b><small>Cumhurbaşkanı, yardımcıları ve başdanışman</small></span><i>›</i></button></div>' : '');
    S.ben = ben; resim();
  }
  function resim() { var o = secili(), c = document.getElementById('mkoOda'); if (o && c) K()._ciz(c, o.oda, o.kod, S.yakin, renkAl(o)); }
  function sahne() { var o = secili(), s = document.getElementById('mkoSahne'); if (!o || !s) return; s.innerHTML = sahneHtml(o); document.querySelectorAll('#mkoListe [data-mko=sec]').forEach(function (b) { var on = b.getAttribute('data-k') === S.sec; b.classList.toggle('on', on); b.setAttribute('aria-pressed', on); }); resim(); try { var y = s.getBoundingClientRect().top, i = document.getElementById('icerik'); if (y < 0) i.scrollBy(0, y - 80); } catch (_) {} }

  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-mko]'); if (!b) return; ev.preventDefault(); var a = b.getAttribute('data-mko'), k = b.getAttribute('data-k'), o = secili();
    switch (a) {
      case 'ac': return ac(k || null);
      case 'grup': if (k === S.grup) return; S.grup = k; S.sec = null; S.yakin = false; S.ara = ''; S.hep = {}; return yukle();
      case 'sec': S.sec = k; S.yakin = false; return sahne();
      case 'benim': return ac(S.ben[+k]);
      case 'yakin': S.yakin = !S.yakin; b.textContent = S.yakin ? 'Bütün oda' : 'Yakından bak'; return resim();
      case 'hep': S.hep[k] = true; document.getElementById('mkoListe').innerHTML = listeHtml(); return;
      case 'iste': return window.randevuIste(o.kisi.kad, o.sifat);
      case 'kart': return oyuncuKart(o.kisi.kad);
      case 'karakter': return KRKE.ac('olustur');
      case 'is': return isGit(k);
    }
  });
  document.addEventListener('change', function (ev) { if (ev.target.id === 'mkoIl') { S.il = +ev.target.value; S.sec = null; S.yakin = false; S.hep = {}; yukle(); } });
  var za = null;
  document.addEventListener('input', function (ev) { if (ev.target.id !== 'mkoAra') return; clearTimeout(za); var q = ev.target.value.trim(); za = setTimeout(function () { if (q === S.ara || q.length === 1) return; S.ara = q; S.sec = null; yukle().then(function () { var i = document.getElementById('mkoAra'); if (i) { i.focus(); try { i.setSelectionRange(i.value.length, i.value.length); } catch (_) {} } }); }, 450); });

  /* ---------------------------------------------------------------- Devlet › Hükümet ekranında kapı, oyuncu kartında düğme */
  try {
    if (typeof hukumetHtml === 'function') { var eskiH = hukumetHtml; window.hukumetHtml = hukumetHtml = async function () { var h = await eskiH.apply(this, arguments); if (!acik()) return h; stil(); return '<button type="button" class="kly-gi" style="background-image:url(' + im('bk_disisleri', '_k') + ')" data-mko="ac" data-k="bakan"><span><b>Bakanların makam odaları</b><small>Bakanlar, valiler, belediye ve il başkanları makamında</small></span></button>' + h; }; }
    if (typeof oyuncuKart === 'function') { var eskiK = oyuncuKart; window.oyuncuKart = oyuncuKart = async function (kad) {
      var r = await eskiK.apply(this, arguments); try {
        if (!acik()) return r; var md = document.querySelector('#modal .modal'); if (!md || md.querySelector('#mkoKart') || !/Bakan|Vali|Başkan|Milletvekili|Büyükelçi|Yüksek Mahkeme/.test(md.textContent)) return r;
        var v = await API.rpc('makam_odam', { p_kad: kad }); var l = (v && v.odalar) || []; if (!l.length || !md.isConnected) return r; stil();
        var y = md.querySelector('#klyKart') || md.querySelector('#krkMakam') || md.querySelector('button.btn.ikinci[onclick*="modalKapat"]'); if (!y) return r;
        l.slice(0, 3).forEach(function (o, i) { var b = document.createElement('button'); b.type = 'button'; if (!i) b.id = 'mkoKart'; b.className = 'btn altin'; b.textContent = l.length === 1 ? 'Resmî makamına git' : 'Makamına git: ' + o.unvan; b.onclick = function () { ac(o); }; y.insertAdjacentElement('beforebegin', b); });
      } catch (_) {} return r; }; }
  } catch (_) {}
  /* menüde "Resmî makam odam": il başkanlığı ve kurum başkanlıkları durum'da yok, Görev Masası'nın rol bilgisinden anlaşılır */
  function benimVar() { try { if (D.durum.profil.makamlar.some(function (m) { return !/^cb/.test(m.tur) && !m.yardimci; })) return true; } catch (_) {} try { return !!(window.SO_GOREV_ANKET && SO_GOREV_ANKET.rolVar()); } catch (_) { return false; } }
  function benimAc() {
    return API.rpc('makam_odam', {}).then(function (v) {
      var l = (v && v.odalar) || []; if (l.length) return ac(l[0]);
      var cb = false; try { cb = D.durum.profil.makamlar.some(function (m) { return /^cb/.test(m.tur); }); } catch (_) {} if (cb && K().acik()) return K().ac();
      try { toast('Bu görevin ayrı bir makam odası yok. Genel başkan ve yardımcılarının odaları Parti Binası’nda.'); } catch (_) {} ac('bakan');
    }, function (h) { try { toast(hata(h), true); } catch (_) {} });
  }
  window.MKO = { ac: ac, acik: acik, benimVar: benimVar, benimAc: benimAc, _S: S };
  window.makamOdalariAc = function (g) { ac(g); };
})();
