/* Genel Başkanlık Makamı — örnek (uydurma) veri. Testte ve tıklanabilir önizlemede kullanılır.
   İsimler, parti ve sayılar kurgudur; gerçek oyuncu verisi içermez. Sunucu işlevlerinin (gbm_*) döndürdüğü biçimle aynıdır. */
(function (kok) {
  'use strict';
  var SA = 3600000, GUN = 24 * SA;
  function z(ms) { return new Date(Date.now() + ms).toISOString(); }
  var PARTI = { id: 7, ad: 'Anadolu Kalkınma Partisi', kisa: 'AKAP', renk: '#1f8a70', amblem: 'yildiz' };
  var ILLER = [[34, 'İstanbul'], [6, 'Ankara'], [35, 'İzmir'], [16, 'Bursa'], [42, 'Konya'], [1, 'Adana'], [7, 'Antalya'], [27, 'Gaziantep'], [55, 'Samsun'], [61, 'Trabzon'], [26, 'Eskişehir'], [38, 'Kayseri']];
  var ADLAR = ['Selin Aksoy', 'Murat Demirtaş', 'Elif Yıldırım', 'Kerem Aydoğan', 'Zeynep Karaca', 'Onur Şahin', 'Derya Öztürk', 'Baran Kılıç', 'Aslı Güneş', 'Tolga Erdem',
    'Nazlı Çelik', 'Emre Polat', 'Buse Arslan', 'Volkan Türkmen', 'İrem Bozkurt', 'Serkan Yavuz', 'Melis Korkmaz', 'Cem Akın', 'Gizem Özdemir', 'Hakan Tunç',
    'Pınar Sezer', 'Ufuk Doğan', 'Ece Kaplan', 'Burak Önal', 'Sibel Eren', 'Yiğit Aslan', 'Damla Uçar', 'Oğuz Bulut', 'Ceren Tekin', 'Alper Güler',
    'Hande Yalçın', 'Koray Özer', 'Tuğba Şimşek', 'Deniz Acar', 'Merve Kurt', 'Sinan Çakır', 'Özge Duman', 'Barış Keskin', 'Esra Altun', 'Caner Işık'];
  var kadAd = function (ad) { return ad.toLocaleLowerCase('tr-TR').replace(/ç/g, 'c').replace(/ğ/g, 'g').replace(/ı/g, 'i').replace(/ö/g, 'o').replace(/ş/g, 's').replace(/ü/g, 'u').replace(/\s+/g, '_'); };
  // Tekrarlanabilir sözde rastgele
  var tohum = 7; function rs() { tohum = (tohum * 9301 + 49297) % 233280; return tohum / 233280; }

  var GOREV = {
    'Murat Demirtaş': 'Teşkilattan Sorumlu Genel Başkan Yardımcısı', 'Elif Yıldırım': 'Seçim İşlerinden Sorumlu Genel Başkan Yardımcısı',
    'Kerem Aydoğan': 'Tanıtım ve Medyadan Sorumlu Genel Başkan Yardımcısı', 'Zeynep Karaca': 'Genel Başkan Yardımcısı', 'Onur Şahin': 'Mali İşlerden Sorumlu Genel Başkan Yardımcısı',
    'Derya Öztürk': 'İstanbul İl Başkanı', 'Baran Kılıç': 'Ankara İl Başkanı', 'Aslı Güneş': 'Disiplin Kurulu Üyesi', 'Tolga Erdem': 'Parti Sözcüsü', 'Nazlı Çelik': 'Disiplin Kurulu Üyesi' };
  var MAKAM = { 'Emre Polat': 'İstanbul milletvekilliği', 'Buse Arslan': 'Bursa belediye başkanlığı', 'Volkan Türkmen': 'Ankara milletvekilliği', 'Elif Yıldırım': 'İzmir milletvekilliği' };
  var UYELER = ADLAR.map(function (ad, i) {
    var il = ILLER[i % ILLER.length], aktif14 = i === 0 ? 14 : Math.max(0, Math.min(14, Math.round(14 - i * 0.33 + (rs() - 0.5) * 4)));
    var sonSaat = aktif14 >= 12 ? rs() * 9 : aktif14 >= 7 ? 10 + rs() * 50 : aktif14 >= 3 ? 70 + rs() * 60 : 110 + rs() * 55;
    return { kad: kadAd(ad), ad: ad, il_id: il[0], il: il[1], hesap_gun: Math.max(2, 30 - Math.floor(i * 0.6)), uyelik_gun: Math.max(1, 29 - i), son: z(-sonSaat * SA), pasif: false,
      aktif14: aktif14, kidem: Math.round(260 - i * 5.5 + rs() * 20), gorev: i === 0 ? 'Genel Başkan' : (GOREV[ad] || null), makam: MAKAM[ad] || null,
      aday: i < 16 ? 1 + Math.floor(rs() * 4) : 0, zafer: MAKAM[ad] ? 1 : 0, sicil: ad === 'Hakan Tunç' ? 1 : 0 };
  });
  var bul = function (kad) { return UYELER.filter(function (u) { return u.kad === kad; })[0] || UYELER[5]; };
  var uye = function (ad) { return UYELER.filter(function (u) { return u.ad === ad; })[0]; };

  var YRD = [['Murat Demirtaş', 'Teşkilattan Sorumlu', ['miting', 'teskilat']], ['Elif Yıldırım', 'Seçim İşlerinden Sorumlu', ['miting', 'secim']], ['Kerem Aydoğan', 'Tanıtım ve Medyadan Sorumlu', ['kursu', 'tanitim']],
    ['Zeynep Karaca', null, []], ['Onur Şahin', 'Mali İşlerden Sorumlu', ['mali']]];
  var KATALOG = [
    { kod: 'teskilat', ad: 'Teşkilat yönetimi', aciklama: 'İl teşkilatı açma, geçici il başkanı görevlendirme, il kongresi açma ve il başkanını gerekçeli görevden alma.', limitli: false },
    { kod: 'secim', ad: 'Seçim işleri', aciklama: 'Aday belirleme, aday tanıtımı ve seçim çalışmalarıyla ilgili parti işlemleri.', limitli: false },
    { kod: 'tanitim', ad: 'Tanıtım ve medya', aciklama: 'Parti adına duyuru, tanıtım, reklam ve medya işlemleri.', limitli: false },
    { kod: 'mali', ad: 'Mali işler', aciklama: 'Parti kasasından harcama ve yatırım işlemleri; günlük harcama sınırı konabilir.', limitli: true },
    { kod: 'hukuk', ad: 'Siyasi ve hukuki işler', aciklama: 'Disiplin süreci başlatma ve partinin hukuki işlemleri.', limitli: false },
    { kod: 'miting', ad: 'Miting düzenleme', aciklama: 'Parti adına istenen ilde miting düzenleme.', limitli: false },
    { kod: 'kursu', ad: 'Kürsü hesabı', aciklama: 'Partinin Kürsü hesabından parti adına kurumsal paylaşım yapma.', limitli: false },
    { kod: 'yerel', ad: 'Yerel yönetimler', aciklama: 'Belediye başkan adaylarını belirleme ve yerel seçim çalışmaları.', limitli: false }];

  function roller(rol) {
    var bos = { gb: false, gb_vekil: false, gby: null, alanlar: [], il_baskani: null, kurul: null, myk: false, sozcu: false };
    if (rol === 'gb') return Object.assign(bos, { gb: true, myk: true });
    if (rol === 'gby_secim') return Object.assign(bos, { gby: { sira: 2, gorev: 'Seçim İşlerinden Sorumlu', atama: z(-12 * GUN) }, alanlar: ['miting', 'secim'], myk: true });
    if (rol === 'gby_tanitim') return Object.assign(bos, { gby: { sira: 3, gorev: 'Tanıtım ve Medyadan Sorumlu', atama: z(-9 * GUN) }, alanlar: ['kursu', 'tanitim'], myk: true });
    if (/^gby:/.test(rol)) return Object.assign(bos, { gby: { sira: 4, gorev: rol.slice(4) || null, atama: z(-9 * GUN) }, alanlar: [], myk: true });
    if (rol === 'kurul') return Object.assign(bos, { kurul: 'asil' });
    if (rol === 'il_baskani') return Object.assign(bos, { il_baskani: { il_id: 34, il: 'İstanbul', statu: 'secilmis' } });
    return bos;
  }
  var BEN = { gb: 'Selin Aksoy', gby_secim: 'Elif Yıldırım', gby_tanitim: 'Kerem Aydoğan', kurul: 'Aslı Güneş', il_baskani: 'Derya Öztürk', uye: 'Caner Işık' };

  function panel(rol) {
    var r = roller(rol), yon = r.gb || !!r.gby, ben = uye(BEN[rol] || BEN.uye), isler = [];
    if (r.myk) isler.push({ kod: 'myk_oy', n: 1, onem: 3 });
    if (r.kurul) isler.push({ kod: 'kurul_oy', n: 1, onem: 3 });
    if (r.gb || r.alanlar.indexOf('secim') >= 0) isler.push({ kod: 'aday_donemi', tur: 'mv_ara', ara: true, il: null, son: z(31 * SA), onem: 3 });
    if (r.gb) isler.push({ kod: 'gby_bos', n: 1, onem: 2 }, { kod: 'gby_gorevsiz', n: 1, onem: 2 }, { kod: 'il_bos', n: 4, onem: 2 }, { kod: 'kurul_eksik', n: 1, onem: 2 }, { kod: 'risk_uye', n: 6, onem: 1 }, { kod: 'tuzuk_yok', onem: 1 });
    else if (yon) isler.push({ kod: 'risk_uye', n: 6, onem: 1 });
    return {
      parti: Object.assign({ gb: 'selin_aksoy', gb_ad: 'Selin Aksoy', tuzuk_var: true, tuzuk_at: z(-20 * GUN) }, PARTI),
      ben: { kad: ben.kad, ad: ben.ad, etiket: ben.gorev }, rol: r, yonetici: yon,
      nabiz: { uye: 184, bugun: 71, uc_gun: 118, aktif: 139, yeni_7g: 23, risk: 6, ayrilan_7g: 9, vekil: 31, belediye: 7, kasa: yon ? 1846500 : null },
      seri: yon ? [52, 58, 61, 55, 63, 70, 66, 59, 64, 73, 78, 74, 81, 71] : null,
      yardimcilar: yon ? YRD.map(function (y, i) { var u = uye(y[0]); return { sira: i + 1, kad: u.kad, ad: u.ad, gorev: y[1], atama: z(-(14 - i) * GUN), son: i === 3 ? z(-4.2 * GUN) : u.son, pasif: false, aktif14: i === 3 ? 4 : u.aktif14, yetkiler: y[2] }; }) : [],
      gby_azami: 6,
      teskilat: yon ? { uyeli_il: 38, baskanli_il: 21, gecici: 3, yontem: 'atama', bos_sayi: 4,
        bos: [{ il_id: 35, il: 'İzmir', uye: 14, aktif: 11 }, { il_id: 7, il: 'Antalya', uye: 9, aktif: 7 }, { il_id: 27, il: 'Gaziantep', uye: 7, aktif: 5 }, { il_id: 55, il: 'Samsun', uye: 4, aktif: 3 }],
        durgun_baskan: [{ il_id: 42, il: 'Konya', kad: 'hakan_tunc', ad: 'Hakan Tunç', son: z(-4.5 * GUN) }] } : null,
      takvim: [
        { id: 1, tur: 'mv_ara', ara: true, donem: 'ara', il: null, basvuru_bas: z(-9 * SA), basvuru_bit: z(31 * SA), oy_bas: z(51 * SA), oy_bit: z(65 * SA), aday: 3 },
        { id: 2, tur: 'cb', ara: false, donem: '2027-01', il: null, basvuru_bas: z(8.8 * GUN), basvuru_bit: z(15.8 * GUN), oy_bas: z(22.1 * GUN), oy_bit: z(22.7 * GUN), aday: 0 },
        { id: 3, tur: 'bel_on', ara: false, donem: '2027-01', il: null, basvuru_bas: z(12.8 * GUN), basvuru_bit: z(15.8 * GUN), oy_bas: z(17.1 * GUN), oy_bit: z(17.7 * GUN), aday: 0 },
        { id: 4, tur: 'mv_on', ara: false, donem: '2027-01', il: null, basvuru_bas: z(13.8 * GUN), basvuru_bit: z(16.8 * GUN), oy_bas: z(18.1 * GUN), oy_bit: z(18.7 * GUN), aday: 0 },
        { id: 5, tur: 'bel', ara: false, donem: '2027-01', il: null, basvuru_bas: null, basvuru_bit: null, oy_bas: z(19.1 * GUN), oy_bit: z(19.7 * GUN), aday: 0 },
        { id: 6, tur: 'mv', ara: false, donem: '2027-01', il: null, basvuru_bas: null, basvuru_bit: null, oy_bas: z(22.1 * GUN), oy_bit: z(22.7 * GUN), aday: 0 }],
      yontem: { mv: 'on_secim', bel: 'atama' },
      disiplin: { myk: 1, savunma: 1, kurul: 1, itiraz: 0, karar_30g: 3, myk_oyum: r.myk ? 1 : 0, kurul_oyum: r.kurul ? 1 : 0, asil: 4, asil_gereken: 5, yedek: 2, itiraz_oyum: 0, hakkimda: 0 },
      isler: isler, pasif_gun: 7, zaman: z(0)
    };
  }

  function kadro(a, rol) {
    var l = UYELER.slice();
    if (rol === 'il_baskani') l = l.filter(function (u) { return u.il_id === 34; });
    if (a.p_il) l = l.filter(function (u) { return u.il_id === +a.p_il; });
    if (a.p_ara) { var q = String(a.p_ara).toLocaleLowerCase('tr-TR'); l = l.filter(function (u) { return u.ad.toLocaleLowerCase('tr-TR').indexOf(q) >= 0 || u.kad.indexOf(q) >= 0; }); }
    var saat = function (u) { return (Date.now() - new Date(u.son).getTime()) / SA; };
    var gorevli = function (u) { return !!(u.gorev || u.makam); };
    if (a.p_filtre === 'aktif') l = l.filter(function (u) { return saat(u) < 72; });
    if (a.p_filtre === 'yeni') l = l.filter(function (u) { return u.uyelik_gun <= 7; });
    if (a.p_filtre === 'risk') l = l.filter(function (u) { return saat(u) > 96; });
    if (a.p_filtre === 'gorevsiz') l = l.filter(function (u) { return !gorevli(u); });
    if (a.p_filtre === 'gorevli') l = l.filter(gorevli);
    var s = a.p_sirala || 'aktif';
    l.sort(function (x, y) { return s === 'kidem' ? y.kidem - x.kidem : s === 'eski' ? y.uyelik_gun - x.uyelik_gun : s === 'yeni' ? x.uyelik_gun - y.uyelik_gun : s === 'ad' ? x.ad.localeCompare(y.ad, 'tr') : (y.aktif14 - x.aktif14) || (new Date(y.son) - new Date(x.son)); });
    var of = a.p_ofset || 0, lim = a.p_limit || 40;
    return { toplam: l.length, liste: l.slice(of, of + lim), kapsam: rol === 'il_baskani' ? 'il' : 'parti', il_id: rol === 'il_baskani' ? 34 : (a.p_il || null), il: rol === 'il_baskani' ? 'İstanbul' : null, limit: lim, ofset: of, zaman: z(0) };
  }

  function cv(a) {
    var u = bul(a.p_kad), i = UYELER.indexOf(u), g30 = Math.min(u.hesap_gun + 1, Math.round(u.aktif14 * 2.1)), pencere = Math.min(30, u.hesap_gun + 1);
    var seri = []; for (var d = 0; d < 30; d++) seri.push(d >= 30 - pencere && (d >= 16 ? (29 - d) < u.aktif14 || (d * 7 + i) % 5 === 0 : (d * 3 + i) % 30 < g30 - u.aktif14 + 4));
    g30 = seri.filter(Boolean).length;
    var gecmis = [{ zaman: z(-u.uyelik_gun * GUN), eski: null, yeni: PARTI.kisa, yeni_renk: PARTI.renk, makam: null }];
    if (i % 4 === 1) gecmis.push({ zaman: z(-(u.uyelik_gun + 0.2) * GUN), eski: 'HÜR', yeni: null, makam: null }, { zaman: z(-(u.hesap_gun - 0.5) * GUN), eski: null, yeni: 'HÜR', yeni_renk: '#8e44ad', makam: null });
    var karne = [];
    if (u.aday) karne.push({ tur: 'mv_on', ara: false, donem: 'lansman', zaman: z(-24 * GUN), il: u.il, parti: PARTI.kisa, sira: 1 + (i % 4), oy: 31 - i, atama: false, bitti: true, kazandi: false });
    if (u.makam && /milletvekil/.test(u.makam)) karne.unshift({ tur: 'mv', ara: false, donem: 'lansman', zaman: z(-22 * GUN), il: u.il, parti: PARTI.kisa, sira: 1 + (i % 4), oy: null, atama: false, bitti: true, kazandi: true });
    if (u.aday > 1) karne.unshift({ tur: 'bel_on', ara: false, donem: '2026-12', zaman: z(-14 * GUN), il: u.il, parti: PARTI.kisa, sira: null, oy: 12 + (i % 9), atama: false, bitti: true, kazandi: false });
    if (u.makam && /belediye/.test(u.makam)) karne.unshift({ tur: 'bel', ara: false, donem: '2026-12', zaman: z(-12 * GUN), il: u.il, parti: PARTI.kisa, sira: null, oy: 148, atama: false, bitti: true, kazandi: true });
    if (i === 5) karne.unshift({ tur: 'mv_ara', ara: true, donem: 'ara', zaman: z(65 * SA), il: u.il, parti: PARTI.kisa, sira: null, oy: null, atama: false, bitti: false, kazandi: false });
    var y = YRD.filter(function (x) { return x[0] === u.ad; })[0];
    var saat = (Date.now() - new Date(u.son).getTime()) / SA;
    return {
      kad: u.kad, ad: u.ad, benim: false, il: u.il, il_id: u.il_id, parti: PARTI, etiket: u.gorev, kayit: z(-u.hesap_gun * GUN), hesap_gun: u.hesap_gun, uyelik: z(-u.uyelik_gun * GUN), uyelik_gun: u.uyelik_gun, kidem: u.kidem,
      aktiflik: { son: u.son, pasif: false, cevrimici: saat < 0.17, gun7: Math.min(7, Math.round(u.aktif14 / 2)), gun14: u.aktif14, gun30: g30, pencere: pencere, oran: Math.round(100 * g30 / pencere), seri: seri },
      katilim: { oy_toplam: 4 + (u.aktif14 > 8 ? 9 : 2), son_secimler: [{ tur: 'bel', donem: '2026-12', zaman: z(-12 * GUN), oy: u.aktif14 > 5 }, { tur: 'mv', donem: 'lansman', zaman: z(-22 * GUN), oy: u.hesap_gun > 22 }, { tur: 'cb', donem: 'lansman', zaman: z(-22 * GUN), oy: u.hesap_gun > 22 && u.aktif14 > 3 }].filter(function (s) { return u.hesap_gun > 12 || s.tur === 'bel'; }) },
      parti_gecmisi: gecmis, parti_sayisi: i % 4 === 1 ? 2 : 1, ayrilma_sayisi: i % 4 === 1 ? 1 : 0,
      makamlar: u.makam ? [{ ad: u.makam, tur: /belediye/.test(u.makam) ? 'bel' : 'mv', bas: z(-21 * GUN), bit: null, neden: null, parti: PARTI.kisa }] : (i === 6 ? [{ ad: 'İstanbul milletvekilliği', tur: 'mv', bas: z(-21 * GUN), bit: z(-11 * GUN), neden: 'istifa', parti: PARTI.kisa }] : []),
      parti_gorevleri: { gb_simdi: i === 0 ? PARTI.kisa : null, gb_kazanma: i === 0 ? 1 : 0,
        gby: y ? { parti: PARTI.kisa, gorev: y[1], atama: z(-13 * GUN), yetkiler: y[2].map(function (k) { return (KATALOG.filter(function (c) { return c.kod === k; })[0] || {}).ad; }) } : null,
        il_baskanlik: /İl Başkanı/.test(u.gorev || '') ? [{ il: u.il, parti: PARTI.kisa, statu: 'secilmis', bas: z(-16 * GUN), bit: null, aktif: true, neden: '' }] : (i === 9 ? [{ il: u.il, parti: PARTI.kisa, statu: 'gecici', bas: z(-20 * GUN), bit: z(-15 * GUN), aktif: false, neden: 'kongre_sonucu' }] : []),
        kurul: /Disiplin/.test(u.gorev || '') ? [{ parti: PARTI.kisa, tur: 'asil', bas: z(-8 * GUN), bit: null, atama: false, oy: 22 }] : [],
        sozcu: /Sözcü/.test(u.gorev || '') ? PARTI.kisa : null },
      secim_karnesi: karne, aday_sayisi: karne.length, zafer: karne.filter(function (k) { return k.kazandi; }).length,
      disiplin: { acik: 0, kararlar: u.sicil ? [{ sonuc: 'uyari', sonuc_ad: 'Uyarı', tarih: z(-9 * GUN), sebep: 'Parti içi huzuru bozma', itiraz: null }] : [] },
      uygunluk: { engel: null, adaylik_yasagi: null, aday_simdi: i === 5 ? [{ tur: 'mv_ara', ara: true, il: u.il, sira: null }] : [] },
      zaman: z(0)
    };
  }

  function medya(rol) {
    return { parti: PARTI, yetkim: { kursu: rol === 'gb' || rol === 'gby_tanitim', tanitim: rol === 'gb' || rol === 'gby_tanitim', miting: rol !== 'kurul' },
      hesap: { gonderi_7g: 11, gonderi_onceki_7g: 7,
        son: [{ id: 5, metin: 'Ara seçim adaylarımız belli oldu. Üç ilde, üç güçlü isimle sandığa gidiyoruz.', zaman: z(-5 * SA), rol: 'Genel Başkan Yardımcısı', yazan: 'Kerem Aydoğan', begeni: 64, yanit: 12 },
          { id: 4, metin: 'Bursa Büyükşehir Belediyemizin ulaşım indirimi yürürlükte. Söz verdik, yaptık.', zaman: z(-27 * SA), rol: 'Genel Başkan', yazan: 'Selin Aksoy', begeni: 131, yanit: 30 },
          { id: 3, metin: 'Yeni katılan 23 üyemize hoş geldiniz diyoruz. Kapımız, emeğiyle siyaset yapmak isteyen herkese açık.', zaman: z(-3 * GUN), rol: 'Parti Sözcüsü', yazan: 'Tolga Erdem', begeni: 48, yanit: 6 }],
        yetkililer: [{ kad: 'selin_aksoy', ad: 'Selin Aksoy', unvan: 'Genel Başkan' }, { kad: 'kerem_aydogan', ad: 'Kerem Aydoğan', unvan: 'Tanıtım ve Medyadan Sorumlu Genel Başkan Yardımcısı' }, { kad: 'tolga_erdem', ad: 'Tolga Erdem', unvan: 'Parti Sözcüsü' }] },
      uyeler: { gonderi_7g: 212, yazan_uye: 47,
        en_cok_yazan: [['Emre Polat', 31], ['Selin Aksoy', 24], ['İrem Bozkurt', 19], ['Cem Akın', 17], ['Tolga Erdem', 12]].map(function (x) { return { kad: kadAd(x[0]), ad: x[0], n: x[1] }; }),
        en_cok_takip: [['Selin Aksoy', 412], ['Emre Polat', 268], ['Buse Arslan', 203], ['Elif Yıldırım', 157], ['Tolga Erdem', 122]].map(function (x) { return { kad: kadAd(x[0]), ad: x[0], n: x[1] }; }) },
      yayin: { son_sirkuler: z(-2 * GUN), sirkuler_30g: 6, son_konusma: z(-5 * GUN), konusma_30g: 4, son_aciklama: z(-30 * SA), miting_yaklasan: 2 },
      kimlik: { logo: 'onayli', sosyal: [{ platform: 'x', hesap: 'akapgenelmerkez', durum: 'onayli' }] }, zaman: z(0) };
  }

  function yetkiDurum(rol) {
    return { parti_id: PARTI.id, genel_baskan: rol === 'gb', tuzuk: { gby_azami: 6, il_baskan_donem_gun: 60, il_kongre_aday_saat: 24, il_kongre_oy_saat: 24, il_gecici_azami_gun: 14, il_yk_azami: 7 },
      katalog: KATALOG,
      yardimcilar: YRD.map(function (y, i) { return { sira: i + 1, kad: uye(y[0]).kad, gorev: y[1], yetkiler: y[2].map(function (k) { return { yetki: k, gunluk_limit: k === 'mali' ? 250000 : null, verilis: z(-10 * GUN) }; }) }; }),
      gecmis: [{ kad: 'kerem_aydogan', yetki: 'kursu', islem: 'verildi', tutar: null, zaman: z(-6 * GUN) }, { kad: 'onur_sahin', yetki: 'mali', islem: 'verildi', tutar: null, zaman: z(-10 * GUN) }] };
  }

  function dosya(id, ad, durum, ben, ek) {
    return Object.assign({ id: id, hedef: kadAd(ad), hedef_ad: ad, sebep: 'huzur', sebep_ad: 'Parti içi huzuru bozma', gerekce: 'Parti sohbetinde üyeleri hedef gösteren paylaşımlar.', kanit: null, istem: 'gecici', istem_ad: 'Geçici çıkarma', gecici_gun: 7, tedbir: false, askida: false,
      durum: durum, bas: z(-(40 - id) * SA), myk_son: z(9 * SA), myk_n: 6, myk_evet: 3, myk_hayir: 1, savunma_son: z(30 * SA), savunma: null, savunma_at: null, karar_son: z(52 * SA), uzatildi: false, ertelendi: 0, heyet_tur: 'kurul', heyet_n: 5, yedek_n: 2, kurul_oy_veren: 2,
      sonuc: null, sonuc_ad: null, sonuc_at: null, sonuc_ozet: null, ceza_bit: null, itiraz_son: null, itiraz_gerekce: null, itiraz_at: null, itiraz_karar_son: null, itiraz_sonuc: null, itiraz_n: 0, itiraz_oy_veren: 0,
      ben: Object.assign({ hedef: false, myk_oy: null, myk_oyabilir: false, heyette: false, yedekte: false, kurul_oy: null, kurul_oyabilir: false, savunabilir: false, itiraz_edebilir: false, itiraz_heyetinde: false, itiraz_oy: null, itiraz_oyabilir: false }, ben || {}) }, ek || {});
  }
  function pdk(rol) {
    var r = roller(rol);
    return { parti: { id: PARTI.id, kisa: PARTI.kisa, ad: PARTI.ad, renk: PARTI.renk, uye: 184 },
      ben: { myk: r.myk, gb: r.gb, uye: true, kurul: r.kurul, askida: false, ata: r.gb, ata_bos: r.gb ? 1 : 0 },
      myk: [], kurul: [['Aslı Güneş', 'asil'], ['Nazlı Çelik', 'asil'], ['Serkan Yavuz', 'asil'], ['Melis Korkmaz', 'asil'], ['Cem Akın', 'yedek'], ['Gizem Özdemir', 'yedek']].map(function (x, i) { return { kad: kadAd(x[0]), ad: x[0], tur: x[1], sira: i + 1, oy: 24 - i * 2, atama: i === 3 }; }),
      secim: { id: 3, durum: 'tamam' }, kilit: null, kota: { sinir: 3, kullanilan: 1 }, sebepler: [],
      kurallar: { myk_saat: 24, savunma_saat: 48, kurul_saat: 72, ek_saat: 24, itiraz_saat: 72, itiraz_harc: 25000, yasak_gun: 14 },
      dosyalar: [
        dosya(14, 'Barış Keskin', 'myk', { myk_oyabilir: r.myk }),
        dosya(13, 'Sinan Çakır', 'kurul', { heyette: !!r.kurul, kurul_oyabilir: !!r.kurul }, { savunma: 'Sözlerim bağlamından koparıldı.', sebep_ad: 'Parti kararlarına aykırı davranış', istem_ad: 'Kınama' }),
        dosya(12, 'Özge Duman', 'savunma', {}, { sebep_ad: 'Başka parti lehine çalışma', istem_ad: 'Kesin ihraç' }),
        dosya(11, 'Hakan Tunç', 'kesin', {}, { sonuc: 'uyari', sonuc_ad: 'Uyarı', sonuc_at: z(-9 * GUN) })],
      zaman: z(0) };
  }
  var TUZUK = 'Madde 1 – Ad ve amaç\nAnadolu Kalkınma Partisi (AKAP), üyelerinin ortak siyasi görüşünü seçimler yoluyla iktidara taşımak için kurulmuştur.\n\nMadde 2 – Üyelik\nPartiye katılan her oyuncu üyedir. Üye; parti içi seçimlerde oy kullanır, aday olur, parti organlarında görev alır.\n\nMadde 3 – Genel Başkan\nGenel Başkan, üyelerin oyuyla kurultayda seçilir. Partiyi temsil eder, yardımcılarını atar ve görevlendirir.\n\nMadde 4 – Genel Başkan Yardımcıları\nEn çok 6 Genel Başkan Yardımcısı atanır. Her yardımcının görev alanı ve yetkisi Genel Başkanca belirlenir.\n\nMadde 5 – Adayların belirlenmesi\nMilletvekili adayları ön seçimle, belediye başkan adayları merkez atamasıyla belirlenir. Aday belirlenirken aktiflik ve partiye bağlılık gözetilir.\n\nMadde 6 – Disiplin\nÜyenin savunması alınmadan karar verilemez. Kararı üyelerin seçtiği Disiplin Kurulu verir.';
  function tuzuk(rol) {
    return { parti_id: PARTI.id, parti: PARTI, mevcut: TUZUK, mevcut_at: z(-20 * GUN), uyeyim: true, gb_mi: rol === 'gb',
      aktif: rol === 'gb' ? null : { id: 9, baslik: 'AKAP Tüzüğü (7. madde eklendi)', metin: TUZUK + '\n\nMadde 7 – İl teşkilatı\nİl başkanları genel merkez atamasıyla göreve gelir.', bas: z(-7 * SA), bit: z(17 * SA), durum: 'oylama', katilim: 58, uygun: true, benim_oy: null, uye_sayisi: 171 },
      gecmis: [{ id: 6, baslik: 'AKAP Tüzüğü', durum: 'kabul', evet: 92, hayir: 14, katilim: 106, sonuc_at: z(-20 * GUN) }, { id: 4, baslik: 'Taslak tüzük', durum: 'ret', evet: 31, hayir: 40, katilim: 71, sonuc_at: z(-26 * GUN) }] };
  }

  kok.GBM_ORNEK = {
    parti: PARTI, ben: BEN,
    rpc: function (rol) {
      return function (fn, a) {
        a = a || {};
        var T = {
          gbm_panel: function () { return panel(rol); }, gbm_kadro: function () { return kadro(a, rol); }, gbm_cv: function () { return cv(a); }, gbm_medya: function () { return medya(rol); },
          parti_yetki_durum: function () { return yetkiDurum(rol); }, pdk_panel: function () { return pdk(rol); }, parti_tuzuk: function () { return tuzuk(rol); },
          parti_il_uyeleri: function () { return { toplam: 184, iller: ILLER.map(function (i, k) { return { id: i[0], ad: i[1], uye: Math.max(2, 30 - k * 2) }; }) }; },
          parti_kasa: function () { return { kasa: 1846500, hazine_yardimi: 42000, gb_mi: rol === 'gb', ucretler: { mv_on: 5000, bel_on: 7500, kurultay: 20000, cb_on: 30000 }, carpanlar: { mv_on: 1, bel_on: 1, kurultay: 1, cb_on: 1 }, beyanname_acik: false,
            hareketler: [{ aciklama: 'Hazine yardımı', tutar: 42000, zaman: z(-3 * SA) }, { aciklama: 'Kampanya desteği: Emre Polat', tutar: -60000, zaman: z(-20 * SA) }, { aciklama: 'Üye bağışı', tutar: 15000, zaman: z(-26 * SA) }, { aciklama: 'Aday adaylığı harcı', tutar: 5000, zaman: z(-31 * SA) }] }; }
        };
        return new Promise(function (tamam, ret) { setTimeout(function () { T[fn] ? tamam(JSON.parse(JSON.stringify(T[fn]()))) : ret(new Error('örnek veride yok: ' + fn)); }, 60); });
      };
    }
  };
})(typeof window !== 'undefined' ? window : globalThis);
