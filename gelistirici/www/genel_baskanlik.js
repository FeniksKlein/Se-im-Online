/* =====================================================================
   GENEL BAŞKANLIK MAKAMI (gbm-) — 22.12.2026
   İstek (Ercan): "Genel başkanlar için özel, tam koordine bir panel… aday atamalarını yönetebilsinler… yardımcılarını
   atayıp görev tanımlarını daha iyi yapabilsinler… yardımcıların görev konusuna göre kapsamlı menüleri olsun… il başkanı
   atarken de aynı şekilde görebilsinler… aday belirlerken CV gibi görsünler (kaç gün önce başladı, son ne zaman aktifti,
   aktiflik oranı, parti geçmişi, görevleri, ön seçimde kaç oy aldı)… disiplin kurulu üyeleri dosyalarını görsün…
   tanıtımdan sorumlu yardımcı Kürsü'yü görsün… kurumsal olsun."
   Sunucu: sql/zz_20261222_genel_baskanlik_makami.sql → gbm_panel, gbm_kadro, gbm_cv, gbm_medya (yalnız okur).
   İşlemler mevcut işlevlerle yapılır: gby_ata, gby_gorev_ver, gby_yetki_ver/al, il_baskan_ata, parti_aday_*, pdk_*.
   Yetki her zaman sunucuda doğrulanır; buradaki düğmeler yalnız yol gösterir.
   Ekranlar:  gbmAc()            — Makam (rolüne göre: Genel Başkan / Yardımcı / Disiplin Kurulu / İl Başkanı / Sözcü)
              gbmMasaAc(kod)     — görev masaları: aday, teskilat, yerel, tanitim, mali, hukuk, halkla, dis, kimlik
              gbmKadroAc(opt)    — kadro listesi (arama, il, süzgeç, sıralama); seçim kipinde "ata" akışı
              gbmCvAc(kad, opt)  — özgeçmiş; gbmCvKat(kad) aynı özgeçmişi açık pencerenin üstünde gösterir
              gbmKurmayAc()      — Kurmay Heyeti: koltuklar, görev şablonları, yetkiler
              gbmDisiplinAc()    — Disiplin masası: benden beklenen oylar, dosyalar, kurul kadrosu
   Sunucuda gbm_panel yoksa (eski sunucu) hiçbir giriş görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_GBM_V1) return;
  window.SO_GBM_V1 = true;

  /* ---------- küçük yardımcılar ---------- */
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hata = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var rpc = function (ad, a) { return API.rpc(ad, a || {}); };
  var g = function (ad) { return typeof window[ad] === 'function' ? window[ad] : null; };
  var ac = function (fn) { if (typeof ekranAc === 'function') ekranAc(fn); else fn(); };
  var bildir = function (m, h) { try { toast(m, h); } catch (_) {} };
  var ic = function () { return document.getElementById('icerik'); };
  var profil = function () { try { return (typeof D !== 'undefined' && D && D.durum && D.durum.profil) || {}; } catch (_) { return {}; } };
  var derinlik = function () { try { return D.yigin.length; } catch (_) { return 0; } };
  var geriDon = function (n) { try { if (D.yigin.length > n) D.yigin.length = n; } catch (_) {} try { yenidenCiz(); } catch (_) {} };
  var say = function (n) { return Number(n || 0).toLocaleString('tr-TR'); };
  var tl = function (n) { try { if (typeof tlYaz === 'function') return tlYaz(n); } catch (_) {} return say(Math.round(n || 0)) + ' ₺'; };
  var kisaTl = function (n) { n = Number(n || 0); var a = Math.abs(n); return a >= 1e9 ? (n / 1e9).toFixed(1).replace('.', ',') + ' Mr ₺' : a >= 1e6 ? (n / 1e6).toFixed(1).replace('.', ',') + ' Mn ₺' : tl(n); };
  var basHarf = function (s) { s = String(s || ''); return s ? s.charAt(0).toLocaleUpperCase('tr-TR') + s.slice(1) : s; };
  var S = { fark: 0, panel: null, panelZaman: 0, var: null };
  var simdiMs = function () { return Date.now() + S.fark; };
  var TZ = 'Europe/Istanbul';
  var gunAy = function (t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: TZ, day: 'numeric', month: 'long' }); } catch (_) { return ''; } };
  var gunAyYil = function (t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: TZ, day: 'numeric', month: 'long', year: 'numeric' }); } catch (_) { return ''; } };
  var haftaGunu = function (t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: TZ, weekday: 'long' }); } catch (_) { return ''; } };
  var gunSaat = function (t) { try { return new Date(t).toLocaleString('tr-TR', { timeZone: TZ, day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  // "3 saat önce" — son görülme
  var once = function (t) {
    if (!t) return 'hiç girmedi';
    var d = Math.max(0, simdiMs() - new Date(t).getTime()), dk = Math.floor(d / 60000);
    if (dk < 10) return 'şu an oyunda';
    if (dk < 60) return dk + ' dk önce';
    var sa = Math.floor(dk / 60); if (sa < 24) return sa + ' saat önce';
    var gn = Math.floor(sa / 24); return gn === 1 ? 'dün' : gn + ' gün önce';
  };
  // "2 gün 4 saat" — kalan süre
  var kalan = function (t) {
    var d = new Date(t).getTime() - simdiMs(); if (d <= 0) return 'şimdi';
    var dk = Math.floor(d / 60000), sa = Math.floor(dk / 60), gn = Math.floor(sa / 24);
    if (gn >= 2) return gn + ' gün';
    if (gn === 1) return '1 gün' + (sa - 24 ? ' ' + (sa - 24) + ' saat' : '');
    if (sa >= 1) return sa + ' saat' + (dk - sa * 60 ? ' ' + (dk - sa * 60) + ' dk' : '');
    return Math.max(1, dk) + ' dk';
  };
  // Son görülmeye göre durum rengi
  var nabizSinif = function (son, pasif) {
    if (pasif || !son) return 'k';
    var sa = (simdiMs() - new Date(son).getTime()) / 3600000;
    return sa < 24 ? 'y' : sa < 72 ? 's' : 'k';
  };
  var basHarfler = function (ad) {
    var p = String(ad || '?').trim().split(/\s+/).filter(Boolean);
    return ((p[0] || '?').charAt(0) + (p.length > 1 ? p[p.length - 1].charAt(0) : '')).toLocaleUpperCase('tr-TR');
  };

  /* ---------- çizgi ikonlar ---------- */
  var I = function (d) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + d + '</svg>'; };
  var IK = {
    makam: I('<path d="M4 20h16M6 20V10l6-5 6 5v10"/><path d="M10 20v-5h4v5"/><path d="M12 2v3"/>'),
    aday: I('<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.6 3.3-5.5 6.5-5.5 1.3 0 2.5.3 3.5.9"/><path d="m15 17 2.5 2.5L22 15"/>'),
    kadro: I('<circle cx="8" cy="8" r="3"/><circle cx="17" cy="9" r="2.5"/><path d="M2 20c.6-3.3 3-5 6-5s5.400 1.700 6 5"/><path d="M15.5 14.600c2.900-.2 5.3 1.3 6 4.400"/>'),
    kurmay: I('<path d="M12 3 4 6v6c0 4.5 3.3 7.700 8 9 4.700-1.3 8-4.5 8-9V6z"/><path d="m9 12 2.200 2.200L15.5 10"/>'),
    teskilat: I('<path d="M12 21s-6.5-5.600-6.5-11a6.5 6.5 0 0 1 13 0c0 5.400-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/>'),
    terazi: I('<path d="M12 3v17M6 20h12M4 7h16"/><path d="M6.5 7 4 13h5zM17.5 7 15 13h5z"/>'),
    belge: I('<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4M10 12h6M10 16h6"/>'),
    kasa: I('<rect x="3" y="6" width="18" height="13" rx="2.5"/><path d="M3 10h18"/><circle cx="16.5" cy="14.5" r="1.3"/>'),
    megafon: I('<path d="M4 10v4h3l7 4V6l-7 4z"/><path d="M17.5 9a4 4 0 0 1 0 6M7 14v4"/>'),
    el: I('<path d="m3 12 4-4 4 2 3-3 4 1 3 4-6 6-3-2-3 2z"/><path d="m11 10 3 3"/>'),
    palet: I('<path d="M12 3a9 9 0 1 0 0 18c1.5 0 2-1 2-2s-.500-1.5 0-2.5 2-.500 4-.500a3 3 0 0 0 3-3c0-5-4-10-9-10z"/><circle cx="7.5" cy="11" r="1"/><circle cx="11" cy="7.5" r="1"/><circle cx="15.5" cy="8.5" r="1"/>'),
    belediye: I('<path d="M3 21h18M5 21V8l7-4 7 4v13"/><path d="M9 21v-5h6v5M9 11h.01M12 11h.01M15 11h.01"/>'),
    sohbet: I('<path d="M4 5h16v11H9l-5 4z"/><path d="M8 9.5h8M8 12.5h5"/>'),
    ok: I('<path d="m9 5 7 7-7 7"/>'),
    uyari: I('<path d="M12 3 2.5 20h19z"/><path d="M12 10v4.5M12 17.3v.2"/>'),
    takvim: I('<rect x="3.5" y="5" width="17" height="15" rx="2.5"/><path d="M8 3v4M16 3v4M3.5 10h17"/>'),
    tik: I('<path d="m5 12.5 4.5 4.5L19 7.5"/>'),
    dosya: I('<path d="M4 6h6l2 2h8v11H4z"/>'),
    kisi: I('<circle cx="12" cy="8" r="4"/><path d="M4 21c1.3-4 4.3-6 8-6s6.700 2 8 6"/>'),
    oy: I('<path d="M4 13h16v7H4z"/><path d="m9 13 3-8 3 8"/><path d="M9.5 9.5h5"/>'),
    yildiz: I('<path d="m12 3 2.700 5.600 6.100.8-4.5 4.3 1.100 6.100L12 16.900l-5.400 2.900 1.100-6.100L3.200 9.400l6.100-.8z"/>'),
    grafik: I('<path d="M4 20V4M4 20h16"/><path d="m7 15 4-4 3 3 5-6"/>')
  };

  /* ---------- görünüm ---------- */
  function css() {
    if (document.getElementById('gbmCss')) return;
    var s = document.createElement('style'); s.id = 'gbmCss';
    s.textContent = [
      '.gbm{--pr:var(--ink,#6E56F8);--altin:#D8B46A;--altin2:#F1DDA8;display:block}',
      '.gbm *{box-sizing:border-box}',
      /* antet */
      '.gbm-antet{position:relative;overflow:hidden;border-radius:18px;padding:16px 16px 14px;margin:0 0 12px;background:linear-gradient(160deg,#1b2236 0%,#10141f 70%);border:1px solid rgba(216,180,106,.28)}',
      '.gbm-antet::before{content:"";position:absolute;left:0;top:0;bottom:0;width:5px;background:var(--pr)}',
      '.gbm-antet::after{content:"";position:absolute;right:-46px;top:-46px;width:150px;height:150px;border-radius:50%;border:1px solid rgba(216,180,106,.16);box-shadow:0 0 0 14px rgba(216,180,106,.05),0 0 0 30px rgba(216,180,106,.03)}',
      '.gbm-antet-ust{display:flex;align-items:center;gap:12px;position:relative;z-index:1}',
      '.gbm-antet-ust small{display:block;font-size:11px;letter-spacing:.14em;font-weight:700;color:var(--altin);text-transform:uppercase;line-height:1.35}',
      '.gbm-antet-ust b{display:block;font-size:20px;line-height:1.2;font-weight:800;color:#fff;margin-top:2px;font-family:"Kurul Display",inherit}',
      '.gbm-cizgi{height:1px;margin:12px 0 10px;background:linear-gradient(90deg,rgba(216,180,106,.55),rgba(216,180,106,0))}',
      '.gbm-antet-alt{display:flex;align-items:flex-end;justify-content:space-between;gap:10px;position:relative;z-index:1}',
      '.gbm-antet-alt strong{display:block;font-size:16px;color:var(--txt)}',
      '.gbm-antet-alt span{display:block;font-size:13.5px;color:var(--txt2);margin-top:1px;line-height:1.35}',
      '.gbm-tarih{text-align:right;font-size:12.5px;color:var(--mut);line-height:1.4;white-space:nowrap}',
      /* bölüm başlığı */
      '.gbm-bas{display:flex;align-items:center;justify-content:space-between;gap:8px;margin:18px 2px 8px}',
      '.gbm-bas h2{font-size:12.5px;letter-spacing:.12em;text-transform:uppercase;color:var(--altin);font-weight:800;margin:0}',
      '.gbm-bas button{font-size:13.5px;color:var(--ink2);font-weight:700;min-height:32px;padding:0 4px}',
      '.gbm-kutu{background:var(--panel);border-radius:16px;padding:14px;margin:0 0 12px;border:1px solid var(--line)}',
      '.gbm-not{font-size:14px;line-height:1.5;color:var(--txt2)}',
      '.gbm-kucuk{font-size:12.5px;line-height:1.4;color:var(--mut)}',
      /* sayı karoları */
      '.gbm-sayilar{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}',
      '.gbm-sayi{background:var(--panel2);border-radius:12px;padding:11px 12px;min-width:0}',
      '.gbm-sayi b{display:block;font-size:22px;line-height:1.1;font-weight:800;color:var(--txt);font-variant-numeric:tabular-nums}',
      '.gbm-sayi span{display:block;font-size:12.5px;color:var(--mut);margin-top:4px;line-height:1.3}',
      '.gbm-sayi b i{font-style:normal;font-size:13px;font-weight:700;margin-left:4px}',
      '.gbm-yes{color:var(--good)!important}.gbm-sar{color:var(--warn)!important}.gbm-kir{color:var(--al2)!important}',
      '.gbm-cub{display:flex;align-items:flex-end;gap:3px;height:46px;margin-top:12px}',
      '.gbm-cub i{flex:1;min-width:0;border-radius:3px 3px 0 0;background:linear-gradient(180deg,var(--ink2),var(--ink));opacity:.85;min-height:3px}',
      '.gbm-cub i:last-child{background:linear-gradient(180deg,var(--altin2),var(--altin))}',
      '.gbm-serit{display:flex;gap:8px;margin-top:10px;flex-wrap:wrap}',
      '.gbm-serit span{flex:1;min-width:90px;background:var(--bg);border-radius:10px;padding:8px 10px;font-size:12.5px;color:var(--mut)}',
      '.gbm-serit b{display:block;font-size:15px;color:var(--txt);font-variant-numeric:tabular-nums}',
      /* satırlar */
      '.gbm-sat{display:flex;align-items:center;gap:11px;width:100%;text-align:left;padding:11px 2px;border-bottom:1px solid var(--line);min-height:52px;color:inherit}',
      '.gbm-sat:last-child{border-bottom:0}',
      '.gbm-sat>svg:first-child,.gbm-ikon{flex:0 0 36px;width:36px;height:36px;padding:8px;border-radius:10px;background:var(--panel2);color:var(--ink2)}',
      '.gbm-sat .o{flex:1;min-width:0}',
      '.gbm-sat .o b{display:block;font-size:15px;color:var(--txt);line-height:1.3}',
      '.gbm-sat .o small{display:block;font-size:13px;color:var(--mut);line-height:1.35;margin-top:2px}',
      '.gbm-sat>svg:last-child{flex:0 0 18px;width:18px;height:18px;color:var(--faint)}',
      '.gbm-sat.acil>svg:first-child{background:var(--albg);color:var(--al2)}',
      '.gbm-sat.orta>svg:first-child{background:rgba(237,181,72,.14);color:var(--warn)}',
      '.gbm-say{flex:0 0 auto;min-width:26px;height:26px;padding:0 8px;border-radius:13px;background:var(--panel3);color:var(--txt);font-size:13px;font-weight:800;display:inline-flex;align-items:center;justify-content:center}',
      '.gbm-sat.acil .gbm-say{background:var(--al);color:#fff}',
      /* masalar */
      '.gbm-masalar{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}',
      '.gbm-masa{position:relative;display:flex;flex-direction:column;align-items:flex-start;gap:8px;text-align:left;background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:13px 12px 12px;min-height:112px;color:inherit}',
      '.gbm-masa svg{width:36px;height:36px;padding:8px;border-radius:10px;background:var(--panel2);color:var(--altin2)}',
      '.gbm-masa b{font-size:15px;line-height:1.25;color:var(--txt)}',
      '.gbm-masa small{font-size:12.5px;line-height:1.35;color:var(--mut)}',
      '.gbm-masa em{position:absolute;right:10px;top:10px;font-style:normal;min-width:24px;height:24px;padding:0 7px;border-radius:12px;background:var(--al);color:#fff;font-size:12.5px;font-weight:800;display:flex;align-items:center;justify-content:center}',
      '.gbm-masa.ana{grid-column:1/-1;flex-direction:row;align-items:center;min-height:0;border-color:rgba(216,180,106,.4);background:linear-gradient(135deg,rgba(216,180,106,.10),rgba(216,180,106,0) 60%),var(--panel)}',
      '.gbm-masa.ana div{flex:1;min-width:0;display:flex;flex-direction:column;gap:3px}',
      '.gbm-masa.kilitli{opacity:.55}',
      /* kişiler */
      '.gbm-av{flex:0 0 42px;width:42px;height:42px;border-radius:50%;background:var(--panel3);color:var(--txt);font-weight:800;font-size:15px;display:flex;align-items:center;justify-content:center;position:relative}',
      '.gbm-av::after{content:"";position:absolute;right:0;bottom:0;width:11px;height:11px;border-radius:50%;border:2px solid var(--panel);background:var(--faint)}',
      '.gbm-av.y::after{background:var(--good)}.gbm-av.s::after{background:var(--warn)}.gbm-av.k::after{background:var(--al)}',
      '.gbm-av.buyuk{flex-basis:62px;width:62px;height:62px;font-size:22px}',
      '.gbm-kisi{display:flex;align-items:center;gap:11px;width:100%;text-align:left;padding:11px 2px;border-bottom:1px solid var(--line);color:inherit;min-height:60px}',
      '.gbm-kisi:last-child{border-bottom:0}',
      '.gbm-kisi .o{flex:1;min-width:0}',
      '.gbm-kisi .o b{display:block;font-size:15px;color:var(--txt);line-height:1.3;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
      '.gbm-kisi .o small{display:block;font-size:12.5px;color:var(--mut);line-height:1.4;margin-top:1px}',
      '.gbm-kisi .o small.g{color:var(--altin2)}',
      '.gbm-olc{flex:0 0 58px;text-align:right}',
      '.gbm-olc b{display:block;font-size:15px;font-weight:800;font-variant-numeric:tabular-nums}',
      '.gbm-olc span{display:block;height:5px;border-radius:3px;background:var(--panel3);margin-top:5px;overflow:hidden}',
      '.gbm-olc span i{display:block;height:100%;border-radius:3px;background:var(--good)}',
      '.gbm-olc small{display:block;font-size:11px;color:var(--faint);margin-top:3px}',
      '.gbm-cip{display:inline-flex;align-items:center;gap:5px;font-size:12.5px;font-weight:700;padding:4px 9px;border-radius:999px;background:var(--panel2);color:var(--txt2);line-height:1.3}',
      '.gbm-cip.a{background:rgba(216,180,106,.14);color:var(--altin2)}.gbm-cip.y{background:rgba(47,195,137,.14);color:var(--good)}.gbm-cip.k{background:var(--albg);color:var(--al2)}.gbm-cip.s{background:rgba(237,181,72,.14);color:var(--warn)}',
      '.gbm-cipler{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}',
      /* süzgeç */
      '.gbm-ara{width:100%;min-width:0;font-size:16px;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);color:var(--txt);color-scheme:dark}',
      '.gbm-ara::placeholder{color:var(--mut)}',
      '.gbm-sec{width:100%;min-width:0;font-size:16px;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);color:var(--txt);color-scheme:dark;margin-top:8px}',
      '.gbm-sec option{background:#151a28;color:#f4f6fb}',
      '.gbm-hap{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:10px -2px 0;padding:0 2px 2px}',
      '.gbm-hap::-webkit-scrollbar{display:none}',
      '.gbm-hap button{flex:0 0 auto;min-height:38px;padding:0 13px;border-radius:19px;background:var(--panel2);color:var(--txt2);font-size:13.5px;font-weight:700;white-space:nowrap}',
      '.gbm-hap button.aktif{background:var(--ink);color:#fff}',
      /* özgeçmiş */
      '.gbm-cv-bas{display:flex;gap:13px;align-items:center}',
      '.gbm-cv-bas h3{font-size:19px;line-height:1.2;margin:0;color:var(--txt);font-family:"Kurul Display",inherit}',
      '.gbm-cv-bas p{margin:3px 0 0;font-size:13.5px;color:var(--txt2);line-height:1.4}',
      '.gbm-isi{display:grid;grid-template-columns:repeat(15,minmax(0,1fr));gap:3px;margin-top:10px}',
      '.gbm-isi i{aspect-ratio:1/1;border-radius:3px;background:var(--panel3)}',
      '.gbm-isi i.v{background:var(--good)}',
      '.gbm-zc{position:relative;padding:0 0 12px 18px;border-left:2px solid var(--panel3);margin-left:5px}',
      '.gbm-zc:last-child{padding-bottom:0}',
      '.gbm-zc::before{content:"";position:absolute;left:-6px;top:4px;width:10px;height:10px;border-radius:50%;background:var(--panel3);border:2px solid var(--panel)}',
      '.gbm-zc.v::before{background:var(--altin)}.gbm-zc.y::before{background:var(--good)}.gbm-zc.k::before{background:var(--al)}',
      '.gbm-zc b{display:block;font-size:14.5px;color:var(--txt);line-height:1.35}',
      '.gbm-zc small{display:block;font-size:12.5px;color:var(--mut);margin-top:1px;line-height:1.4}',
      '.gbm-tablo{width:100%;border-collapse:collapse;font-size:13.5px}',
      '.gbm-tablo th{text-align:left;font-size:11.5px;letter-spacing:.06em;text-transform:uppercase;color:var(--faint);font-weight:700;padding:0 6px 6px 0}',
      '.gbm-tablo td{padding:8px 6px 8px 0;border-top:1px solid var(--line);vertical-align:top;color:var(--txt2);line-height:1.35}',
      '.gbm-tablo td b{color:var(--txt)}',
      '.gbm-tablo td:last-child,.gbm-tablo th:last-child{text-align:right;padding-right:0;white-space:nowrap}',
      '.gbm-ozet{border-left:3px solid var(--altin);padding:2px 0 2px 11px;margin:12px 0 0;font-size:14px;line-height:1.5;color:var(--txt2)}',
      '.gbm-sabit{position:sticky;bottom:0;margin:14px -16px 0;padding:10px 16px calc(var(--safeB,12px) + 10px);background:linear-gradient(180deg,rgba(9,12,22,0),var(--bg) 26%);z-index:4}',
      '.gbm-sabit .btn{margin-top:0}',
      /* koltuk */
      '.gbm-koltuk{background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:13px;margin:0 0 10px}',
      '.gbm-koltuk.bos{border-style:dashed;border-color:var(--line2);background:transparent}',
      '.gbm-koltuk-no{font-size:11.5px;letter-spacing:.12em;text-transform:uppercase;color:var(--altin);font-weight:800}',
      '.gbm-dugmeler{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}',
      '.gbm-dugmeler .btn{margin-top:0;min-height:46px;font-size:14px;padding:10px 8px;line-height:1.25}',
      '.gbm-sifat{display:flex;gap:10px;align-items:flex-start;width:100%;text-align:left;padding:11px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);margin-top:8px;color:inherit}',
      '.gbm-sifat.sec{border-color:var(--altin);background:rgba(216,180,106,.08)}',
      '.gbm-sifat b{display:block;font-size:15px;color:var(--txt);line-height:1.3}',
      '.gbm-sifat small{display:block;font-size:13px;color:var(--mut);line-height:1.4;margin-top:2px}',
      '.gbm-sifat i{flex:0 0 20px;width:20px;height:20px;border-radius:50%;border:2px solid var(--line2);margin-top:2px}',
      '.gbm-sifat.sec i{border-color:var(--altin);background:radial-gradient(circle,var(--altin) 0 45%,transparent 50%)}',
      '.gbm-onay{display:flex;gap:10px;align-items:flex-start;padding:10px 0;border-bottom:1px solid var(--line);font-size:14.5px;line-height:1.4;color:var(--txt)}',
      '.gbm-onay input{flex:0 0 22px;width:22px;height:22px;margin:1px 0 0;accent-color:var(--ink)}',
      '.gbm-onay small{display:block;font-size:12.5px;color:var(--mut);margin-top:2px}',
      '.gbm-alan{display:flex;flex-direction:column;gap:6px;margin-top:10px}',
      '.gbm-alan label{font-size:15px;color:var(--txt2);font-weight:700}',
      '.gbm-alan input{width:100%;min-width:0;font-size:16px;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);color:var(--txt);color-scheme:dark}',
      /* aşama şeridi */
      '.gbm-asama{display:flex;gap:4px;margin-top:9px}',
      '.gbm-asama span{flex:1;min-width:0;text-align:center;font-size:11px;font-weight:700;color:var(--faint);padding-top:7px;border-top:3px solid var(--panel3);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.gbm-asama span.g{border-color:var(--good);color:var(--txt2)}.gbm-asama span.s{border-color:var(--altin);color:var(--altin2)}',
      /* takvim */
      '.gbm-tk{display:flex;gap:11px;padding:10px 0;border-bottom:1px solid var(--line)}',
      '.gbm-tk:last-child{border-bottom:0}',
      '.gbm-tk-gun{flex:0 0 48px;text-align:center;background:var(--panel2);border-radius:10px;padding:6px 2px;align-self:flex-start}',
      '.gbm-tk-gun b{display:block;font-size:18px;line-height:1.1;color:var(--txt)}',
      '.gbm-tk-gun small{display:block;font-size:11px;color:var(--mut);text-transform:uppercase;letter-spacing:.04em}',
      '.gbm-tk .o{flex:1;min-width:0}',
      '.gbm-tk .o b{display:block;font-size:14.5px;color:var(--txt);line-height:1.3}',
      '.gbm-tk .o small{display:block;font-size:13px;color:var(--mut);line-height:1.4;margin-top:2px}',
      '.gbm-tk.acik .gbm-tk-gun{background:rgba(216,180,106,.16)}.gbm-tk.acik .gbm-tk-gun b{color:var(--altin2)}',
      /* tüzük */
      '.gbm-kapak{text-align:center;border-radius:16px;padding:22px 16px 18px;margin:0 0 12px;background:linear-gradient(170deg,#1b2236,#10141f);border:1px solid rgba(216,180,106,.3)}',
      '.gbm-kapak small{display:block;font-size:11px;letter-spacing:.2em;color:var(--altin);font-weight:800;text-transform:uppercase}',
      '.gbm-kapak h3{font-size:22px;margin:8px 0 4px;color:#fff;font-family:"Kurul Display",inherit;line-height:1.2}',
      '.gbm-kapak p{margin:0;font-size:13px;color:var(--mut)}',
      '.gbm-madde{padding:12px 0;border-top:1px solid var(--line)}',
      '.gbm-madde:first-child{border-top:0;padding-top:2px}',
      '.gbm-madde h4{margin:0 0 5px;font-size:13px;letter-spacing:.06em;text-transform:uppercase;color:var(--altin2);font-weight:800;line-height:1.35}',
      '.gbm-madde p{margin:0;font-size:14.5px;line-height:1.6;color:var(--txt2);white-space:pre-wrap;overflow-wrap:anywhere}',
      '.gbm-dizin{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;padding-bottom:2px;margin-bottom:10px}',
      '.gbm-dizin::-webkit-scrollbar{display:none}',
      '.gbm-dizin button{flex:0 0 auto;min-height:36px;padding:0 12px;border-radius:18px;background:var(--panel2);color:var(--txt2);font-size:13px;font-weight:700;white-space:nowrap}',
      '.gbm-cubuk{height:8px;border-radius:4px;background:var(--panel3);overflow:hidden;display:flex;margin-top:8px}',
      '.gbm-cubuk i{display:block;height:100%;background:var(--good)}.gbm-cubuk i+i{background:var(--al)}',
      /* Partim şeridi */
      '.gbm-kapi{display:flex;align-items:center;gap:12px;width:100%;text-align:left;border-radius:14px;padding:13px 14px;margin:0 0 12px;color:inherit;border:1px solid rgba(216,180,106,.45);background:linear-gradient(135deg,rgba(216,180,106,.14),rgba(216,180,106,.02) 70%),var(--panel)}',
      '.gbm-kapi>svg:first-child{flex:0 0 40px;width:40px;height:40px;padding:9px;border-radius:11px;background:rgba(216,180,106,.16);color:var(--altin2)}',
      '.gbm-kapi .o{flex:1;min-width:0}',
      '.gbm-kapi .o b{display:block;font-size:15.5px;color:var(--txt);line-height:1.25}',
      '.gbm-kapi .o small{display:block;font-size:13px;color:var(--txt2);margin-top:2px;line-height:1.35}',
      '.gbm-kapi>svg:last-child{flex:0 0 18px;width:18px;height:18px;color:var(--altin)}',
      '.gbm-kapi em{font-style:normal;min-width:24px;height:24px;padding:0 7px;border-radius:12px;background:var(--al);color:#fff;font-size:12.5px;font-weight:800;display:flex;align-items:center;justify-content:center}',
      /* açık pencerenin üstünde özgeçmiş */
      '.gbm-kat{position:fixed;inset:0;z-index:30;background:var(--bg);display:flex;flex-direction:column;animation:sol .18s}',
      '.gbm-kat-bas{display:flex;align-items:center;gap:8px;padding:calc(var(--safeT,0px) + 10px) 14px 10px;border-bottom:1px solid var(--line)}',
      '.gbm-kat-bas button{width:44px;height:44px;border-radius:12px;background:var(--panel2);color:var(--txt);font-size:24px;line-height:1}',
      '.gbm-kat-bas b{font-size:17px;color:var(--txt)}',
      '.gbm-kat-govde{flex:1;overflow-y:auto;-webkit-overflow-scrolling:touch;padding:14px 16px calc(var(--safeB,12px) + 24px)}',
      '.gbm-var [data-cv-kad]>span{cursor:pointer}',
      '.gbm-var [data-cv-kad]>span::after{content:"CV";display:inline-block;margin-left:8px;padding:3px 8px;border-radius:8px;background:rgba(216,180,106,.16);color:#F1DDA8;font-size:11.5px;font-weight:800;letter-spacing:.04em;vertical-align:middle}',
      '@media (min-width:560px){.gbm-sayilar{grid-template-columns:repeat(4,minmax(0,1fr))}.gbm-masalar{grid-template-columns:repeat(3,minmax(0,1fr))}}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------- sözlükler ---------- */
  var TUR_AD = { mv_on: 'Milletvekili ön seçimi', bel_on: 'Belediye başkanı ön seçimi', cb_on: 'Cumhurbaşkanı adayı ön seçimi',
    kurultay: 'Kurultay · Genel Başkanlık seçimi', mv: 'Milletvekili genel seçimi', bel: 'Belediye başkanlığı seçimi',
    cb: 'Cumhurbaşkanı seçimi', cb2: 'Cumhurbaşkanı seçimi · 2. tur', mv_ara: 'Milletvekili ara seçimi' };
  var TUR_KISA = { mv_on: 'MV ön seçimi', bel_on: 'Belediye ön seçimi', cb_on: 'CB ön seçimi', kurultay: 'Kurultay', mv: 'Milletvekili', bel: 'Belediye', cb: 'Cumhurbaşkanı', cb2: 'CB 2. tur', mv_ara: 'MV ara seçimi' };
  var YETKI_AD = { teskilat: 'Teşkilat yönetimi', secim: 'Seçim işleri', tanitim: 'Tanıtım ve medya', mali: 'Mali işler', hukuk: 'Siyasi ve hukuki işler', miting: 'Miting düzenleme', kursu: 'Kürsü hesabı', yerel: 'Yerel yönetimler', anket: 'Parti içi anket', uye: 'Üye kabulü' };
  var NEDEN = { donem_bitti: 'dönem bitti', istifa: 'istifa etti', gorevden_alindi: 'görevden alındı', yeni_gorev: 'yeni göreve geçti', gorev_bagdasmazligi: 'başka göreve seçildi',
    pasif_oyuncu: 'oyuna girmediği için düştü', cb_adayligi: 'Cumhurbaşkanı adaylığı', mv_adayligi: 'milletvekili adaylığı', kabine_yenilendi: 'kabine yenilendi', gorev_dustu: 'görevi düştü',
    kongre_sonucu: 'kongrede yeni başkan seçildi', genel_merkez_degistirdi: 'genel merkez değiştirdi', gorev_bitti: 'görev süresi bitti', pasif: 'oyuna girmediği için düştü' };
  /* Görev şablonları: sıfat → görev tanımı, kendi masası, sıfatla kendiliğinden gelen yetki (oto) ve önerilen ek yetkiler */
  var SIFAT = [
    { ad: 'Teşkilattan Sorumlu', masa: 'teskilat', oto: 'teskilat', oneri: ['miting'], tanim: 'İl başkanlarını atar ve görevden alır, il teşkilatı açar, il kongresini toplar; 81 ildeki örgütün nabzını tutar.' },
    { ad: 'Seçim İşlerinden Sorumlu', masa: 'aday', oto: 'secim', oneri: ['miting'], tanim: 'Milletvekili aday listelerini ve sıralamayı hazırlar, adayları tanıtır, seçim takvimini izler.' },
    { ad: 'Yerel Yönetimlerden Sorumlu', masa: 'yerel', oto: 'yerel', oneri: [], tanim: 'Belediye başkan adaylarını belirler, partili belediyeleri ve yerel seçimi izler.' },
    { ad: 'Tanıtım ve Medyadan Sorumlu', masa: 'tanitim', oto: 'tanitim', oneri: ['kursu'], tanim: 'Partinin Kürsü hesabını, basın açıklamalarını, afiş ve reklam panolarını yönetir.' },
    { ad: 'Mali İşlerden Sorumlu', masa: 'mali', oto: 'mali', oneri: [], tanim: 'Parti kasasını, kampanya desteklerini ve adaylık harçlarını yönetir.' },
    { ad: 'Siyasi ve Hukuki İşlerden Sorumlu', masa: 'hukuk', oto: 'hukuk', oneri: [], tanim: 'Disiplin sevklerini ve partinin taraf olduğu davaları yürütür.' },
    { ad: 'Halkla İlişkilerden Sorumlu', masa: 'halkla', oto: null, oneri: ['tanitim'], tanim: 'Parti içi sohbeti, yeni üyelerin karşılanmasını ve uzaklaşan üyelerin geri kazanılmasını yürütür.' },
    { ad: 'Dış İlişkilerden Sorumlu', masa: 'dis', oto: null, oneri: [], tanim: 'Diğer partilerle ilişkileri, ittifak görüşmelerini ve ziyaretleri yürütür.' },
    { ad: 'Ekonomi Politikalarından Sorumlu', masa: 'halkla', oto: null, oneri: ['tanitim'], tanim: 'Partinin ekonomi söylemini hazırlar; beyanname ve açıklamalara katkı verir.' },
    { ad: 'Sosyal Politikalardan Sorumlu', masa: 'halkla', oto: null, oneri: ['tanitim'], tanim: 'Partinin sosyal politika söylemini hazırlar; üyelerle ve derneklerle temas kurar.' }
  ];
  var sifatBul = function (gorev) { for (var i = 0; i < SIFAT.length; i++) if (SIFAT[i].ad === gorev) return SIFAT[i]; return null; };
  var MASA = {
    aday: { ad: 'Aday Masası', alt: 'Milletvekili, belediye ve Cumhurbaşkanı adayları', ik: 'aday' },
    kadro: { ad: 'Kadro ve Özgeçmişler', alt: 'Üyeleri tanı: aktiflik, geçmiş, görevler', ik: 'kadro' },
    kurmay: { ad: 'Kurmay Heyeti', alt: 'Yardımcılar, görev tanımları, yetkiler', ik: 'kurmay' },
    teskilat: { ad: 'Teşkilat Masası', alt: 'İl başkanları ve 81 il örgütü', ik: 'teskilat' },
    yerel: { ad: 'Yerel Yönetimler Masası', alt: 'Belediye başkan adayları ve belediyeler', ik: 'belediye' },
    disiplin: { ad: 'Disiplin Masası', alt: 'Merkez Yönetim Kurulu sevki ve Disiplin Kurulu dosyaları', ik: 'terazi' },
    tuzuk: { ad: 'Parti Tüzüğü', alt: 'Yürürlükteki metin ve üye oylamaları', ik: 'belge' },
    hukuk: { ad: 'Siyasi ve Hukuki İşler Masası', alt: 'Disiplin sevkleri, dosyaların durumu, tüzük', ik: 'terazi' },
    mali: { ad: 'Mali İşler Masası', alt: 'Kasa, kampanya desteği, harçlar', ik: 'kasa' },
    tanitim: { ad: 'Tanıtım ve Medya Masası', alt: 'Kürsü, duyurular, afiş ve panolar', ik: 'megafon' },
    halkla: { ad: 'Halkla İlişkiler Masası', alt: 'Parti sohbeti, yeni ve uzaklaşan üyeler', ik: 'sohbet' },
    dis: { ad: 'Dış İlişkiler Masası', alt: 'Partiler, ittifak, pazarlıklar', ik: 'el' },
    kimlik: { ad: 'Parti Kimliği', alt: 'Ad, amblem, logo, sosyal hesaplar', ik: 'palet' }
  };

  /* ---------- veri ---------- */
  async function panelAl(taze) {
    if (!taze && S.panel && Date.now() - S.panelZaman < 20000) return S.panel;
    var p = await rpc('gbm_panel');
    S.panel = p; S.panelZaman = Date.now();
    if (p && p.zaman) S.fark = new Date(p.zaman).getTime() - Date.now();
    return p;
  }
  function rolOzet(p) {
    var r = (p && p.rol) || {};
    var gb = !!(r.gb || r.gb_vekil), alan = r.alanlar || [];
    return { gb: gb, gby: r.gby || null, alan: alan, yon: !!(p && p.yonetici), kurul: r.kurul || null, myk: !!r.myk,
      ilb: r.il_baskani || null, sozcu: !!r.sozcu,
      yetki: function (k) { return gb || alan.indexOf(k) >= 0; },
      gorevli: gb || !!r.gby || !!r.kurul || !!r.il_baskani || !!r.sozcu };
  }
  function makamAdi(ro) {
    return ro.gb ? 'Genel Başkanlık Makamı' : ro.gby ? 'Genel Başkan Yardımcılığı' : ro.kurul ? 'Disiplin Kurulu' : ro.ilb ? 'İl Başkanlığı' : ro.sozcu ? 'Parti Sözcülüğü' : 'Parti Görevleri';
  }

  /* ---------- ortak parçalar ---------- */
  function antet(p, baslik, altSatir) {
    var pa = p.parti || {}, amb = '';
    try { if (typeof amblemKutu === 'function') amb = amblemKutu(pa, 46); } catch (_) {}
    return '<div class="gbm-antet" style="--pr:' + esc(pa.renk || '#6E56F8') + '"><div class="gbm-antet-ust">' + amb +
      '<div><small>' + esc(pa.ad || '') + '</small><b>' + esc(baslik) + '</b></div></div><div class="gbm-cizgi"></div>' +
      '<div class="gbm-antet-alt"><div><strong>' + esc((p.ben && p.ben.ad) || '') + '</strong><span>' + esc(altSatir || (p.ben && p.ben.etiket) || 'Parti üyesi') + '</span></div>' +
      '<div class="gbm-tarih">' + esc(gunAyYil(simdiMs())) + '<br>' + esc(basHarf(haftaGunu(simdiMs()))) + '</div></div></div>';
  }
  function bas(ad, dugme, kod) { return '<div class="gbm-bas"><h2>' + esc(ad) + '</h2>' + (dugme ? '<button type="button" data-gbm="' + esc(kod) + '">' + esc(dugme) + '</button>' : '') + '</div>'; }
  function satir(ik, ad, alt, kod, ek, sinif) {
    return '<button type="button" class="gbm-sat ' + (sinif || '') + '" data-gbm="' + esc(kod) + '">' + (IK[ik] || IK.dosya) + '<span class="o"><b>' + esc(ad) + '</b>' + (alt ? '<small>' + esc(alt) + '</small>' : '') + '</span>' + (ek || '') + IK.ok + '</button>';
  }
  function sayiKaro(deger, ad, sinif) { return '<div class="gbm-sayi"><b class="' + (sinif || '') + '">' + deger + '</b><span>' + esc(ad) + '</span></div>'; }
  function kisiSatir(k, ek, kod) {
    var oran = Math.round(Math.min(14, k.aktif14 || 0) / 14 * 100);
    return '<button type="button" class="gbm-kisi" data-gbm="' + esc(kod || ('cv:' + k.kad)) + '"><span class="gbm-av ' + nabizSinif(k.son, k.pasif) + '">' + esc(basHarfler(k.ad)) + '</span>' +
      '<span class="o"><b>' + esc(k.ad) + '</b>' + (k.gorev ? '<small class="g">' + esc(k.gorev) + '</small>' : '') + (k.makam ? '<small class="g">' + esc(basHarf(k.makam)) + '</small>' : '') +
      '<small>' + esc(ek != null ? ek : ((k.il || '') + ' · ' + once(k.son))) + '</small></span>' +
      '<span class="gbm-olc"><b class="' + (oran >= 70 ? 'gbm-yes' : oran >= 35 ? 'gbm-sar' : 'gbm-kir') + '">%' + oran + '</b><span><i style="width:' + oran + '%"></i></span><small>14 günde ' + (k.aktif14 || 0) + '</small></span></button>';
  }
  // Tıklamaları tek yerden yönet: data-gbm="kod[:deger]"
  function bagla(kok, isle) {
    if (!kok) return;
    kok.addEventListener('click', function (ev) {
      var b = ev.target.closest('[data-gbm]'); if (!b || !kok.contains(b)) return;
      var v = b.getAttribute('data-gbm'), i = v.indexOf(':');
      ev.preventDefault();
      try { isle(i < 0 ? v : v.slice(0, i), i < 0 ? '' : v.slice(i + 1), b); } catch (err) { bildir(hata(err), true); }
    });
  }
  function yok(ad) { bildir(ad + ' bu sürümde açılamadı. Uygulamayı kapatıp yeniden aç.', true); }
  function ekranGit(ad) { var a = [].slice.call(arguments, 1), f = g(ad); if (!f) return yok('Bu ekran'); ac(function () { return f.apply(null, a); }); }
  function cagir(ad) { var a = [].slice.call(arguments, 1), f = g(ad); if (!f) return yok('Bu ekran'); return f.apply(null, a); }
  function ciz(baslik, html) { css(); iskelet(baslik, '<div class="gbm">' + html + '</div>', { geri: true }); return ic() && ic().querySelector('.gbm'); }
  function bekle(baslik) { try { if (typeof yukleniyor === 'function') yukleniyor(baslik); } catch (_) {} }
  function hataEkrani(baslik, err) { iskelet(baslik, '<div class="bos">' + esc(hata(err)) + '</div>', { geri: true }); }

  /* =====================================================================
     MAKAM
     ===================================================================== */
  var IS = {
    myk_oy: function (i) { return ['terazi', i.n + ' disiplin dosyası Merkez Yönetim Kurulu oyunu bekliyor', 'Sevk edilsin mi? Oyunu ver.', 'masa:disiplin']; },
    kurul_oy: function (i) { return ['terazi', i.n + ' dosyada Disiplin Kurulu kararın bekleniyor', 'Savunmayı oku, kararını yaz.', 'masa:disiplin']; },
    itiraz_oy: function (i) { return ['terazi', i.n + ' itiraz dosyasında oyun bekleniyor', 'İtiraz heyetindesin.', 'itiraz']; },
    hakkimda: function (i) { return ['uyari', 'Hakkında açık ' + i.n + ' disiplin dosyası var', 'Savunmanı ve süreleri gör.', 'masa:disiplin']; },
    aday_donemi: function (i) { return ['aday', (i.ara && i.il ? i.il + ' · ' : '') + (TUR_KISA[i.tur] || i.tur) + ': aday belirleme dönemi açık', kalan(i.son) + ' sonra kapanır. Listeleri gözden geçir.', 'masa:aday']; },
    mv_basvuru: function (i) { return ['kisi', i.n + ' milletvekili partine geçmek istiyor', 'Başvuruyu özgeçmişiyle incele, karar ver.', 'partim']; },
    uye_basvuru: function (i) { return ['kisi', i.n + ' oyuncu partine üye olmak istiyor', 'Başvurularını incele, kabul et ya da reddet.', 'uyealim']; },
    gby_bos: function (i) { return ['kurmay', i.n + ' yardımcı koltuğu boş', 'Kadrodan uygun ismi seç.', 'kurmay']; },
    gby_gorevsiz: function (i) { return ['kurmay', i.n + ' yardımcına görev verilmemiş', 'Görev tanımı ver; kendi masası açılsın.', 'kurmay']; },
    gby_durgun: function (i) { return ['uyari', i.n + ' yardımcın 3 gündür oyuna girmiyor', 'Görevi aksıyor olabilir.', 'kurmay']; },
    kurul_eksik: function (i) { return ['terazi', 'Disiplin Kurulu ' + i.n + ' üye eksik', 'Kurul toplanamazsa dosyalar bekler.', 'masa:disiplin']; },
    sozcu_yok: function () { return ['megafon', 'Parti Sözcüsü atanmamış', 'Parti adına açıklama yapacak isim yok.', 'sozcu']; },
    tuzuk_yok: function () { return ['belge', 'Partinin tüzüğü yok', 'Hazır şablondan başla, üyelerin oyuna sun.', 'tuzuk']; },
    il_bos: function (i) { return ['teskilat', i.n + ' ilde üyen var ama il başkanı yok', 'Aktif üyesi olan iller başkansız.', 'masa:teskilat']; },
    il_durgun: function (i) { return ['teskilat', i.n + ' il başkanı 3 gündür oyuna girmiyor', 'İl örgütü sahipsiz kalabilir.', 'masa:teskilat']; },
    risk_uye: function (i) { return ['sohbet', i.n + ' üye pasifleşmek üzere', '4 günden uzun süredir girmiyorlar; ulaşılmazsa partiden düşerler.', 'kadro:risk']; }
  };

  function islerHtml(p) {
    var l = (p.isler || []).slice().sort(function (a, b) { return (b.onem || 0) - (a.onem || 0); });
    if (!l.length) return '<div class="gbm-kutu"><div class="gbm-sat" style="border:0;padding:2px">' + IK.tik + '<span class="o"><b>Masan temiz</b><small>Senden bekleyen bir iş yok.</small></span></div></div>';
    return '<div class="gbm-kutu" style="padding:4px 14px">' + l.map(function (i) {
      var f = IS[i.kod]; if (!f) return '';
      var x = f(i);
      return satir(x[0], x[1], x[2], x[3], i.n > 1 ? '<span class="gbm-say">' + i.n + '</span>' : '', i.onem >= 3 ? 'acil' : i.onem === 2 ? 'orta' : '');
    }).join('') + '</div>';
  }
  function takvimHtml(p, sinir, yalniz) {
    var l = (p.takvim || []).filter(function (s) { return !yalniz || yalniz.indexOf(s.tur) >= 0; }).slice(0, sinir || 5);
    if (!l.length) return '<div class="gbm-kutu"><p class="gbm-kucuk" style="margin:0">Önümüzdeki 30 günde partini ilgilendiren seçim görünmüyor.</p></div>';
    var simdi = simdiMs();
    return '<div class="gbm-kutu" style="padding:4px 14px">' + l.map(function (s) {
      var bb = s.basvuru_bas && new Date(s.basvuru_bas).getTime(), bbit = s.basvuru_bit && new Date(s.basvuru_bit).getTime();
      var ob = new Date(s.oy_bas).getTime(), obit = new Date(s.oy_bit).getTime(), acik = false, durum, ref = s.oy_bas;
      if (bb && simdi < bb) { durum = 'Başvuru ' + kalan(s.basvuru_bas) + ' sonra açılır'; ref = s.basvuru_bas; }
      else if (bbit && simdi < bbit) { durum = 'Başvuru açık · ' + kalan(s.basvuru_bit) + ' kaldı'; acik = true; ref = s.basvuru_bit; }
      else if (simdi < ob) durum = 'Oylama ' + kalan(s.oy_bas) + ' sonra başlar';
      else if (simdi < obit) { durum = 'Oylama sürüyor · ' + kalan(s.oy_bit) + ' kaldı'; acik = true; ref = s.oy_bit; }
      else durum = 'Sayım';
      var d = new Date(ref);
      var gun = d.toLocaleDateString('tr-TR', { timeZone: TZ, day: 'numeric' }), ay = d.toLocaleDateString('tr-TR', { timeZone: TZ, month: 'short' });
      return '<div class="gbm-tk' + (acik ? ' acik' : '') + '"><div class="gbm-tk-gun"><b>' + esc(gun) + '</b><small>' + esc(ay) + '</small></div><div class="o"><b>' +
        esc((s.ara && s.il ? s.il + ' · ' : '') + (TUR_AD[s.tur] || s.tur)) + '</b><small>' + esc(durum) + (s.aday ? ' · partiden ' + s.aday + ' aday' : '') + '</small></div></div>';
    }).join('') + '</div>';
  }
  function nabizHtml(p) {
    var n = p.nabiz || {}, uye = n.uye || 0, oran = uye ? Math.round((n.aktif || 0) / uye * 100) : 0, seri = p.seri || [], enb = Math.max.apply(null, seri.concat([1]));
    var net = (n.yeni_7g || 0) - (n.ayrilan_7g || 0);
    return '<div class="gbm-kutu"><div class="gbm-sayilar">' +
      sayiKaro(say(uye), 'kayıtlı üye') +
      sayiKaro('%' + oran, 'aktif üye oranı (' + say(n.aktif) + ' kişi)', oran >= 60 ? 'gbm-yes' : oran >= 35 ? 'gbm-sar' : 'gbm-kir') +
      sayiKaro(say(n.bugun), 'son 24 saatte oyuna giren') +
      sayiKaro((net > 0 ? '+' : '') + say(net), 'bu hafta: ' + say(n.yeni_7g) + ' katıldı, ' + say(n.ayrilan_7g) + ' ayrıldı', net > 0 ? 'gbm-yes' : net < 0 ? 'gbm-kir' : '') + '</div>' +
      (seri.length ? '<div class="gbm-cub" role="img" aria-label="Son 14 günde her gün oyuna giren üye sayısı">' + seri.map(function (v) { return '<i style="height:' + Math.max(6, Math.round(v / enb * 100)) + '%" title="' + v + '"></i>'; }).join('') + '</div>' +
        '<p class="gbm-kucuk" style="margin:6px 0 0">Son 14 gün: her gün oyuna giren üye sayısı (en sağ bugün, en yüksek ' + say(enb) + ').</p>' : '') +
      '<div class="gbm-serit"><span><b>' + say(n.vekil) + '</b>milletvekili</span><span><b>' + say(n.belediye) + '</b>belediye</span>' + (n.kasa != null ? '<span><b>' + esc(kisaTl(n.kasa)) + '</b>parti kasası</span>' : '') + '</div></div>';
  }
  function masaKaro(kod, rozet, ana, kilit) {
    var m = MASA[kod]; if (!m) return '';
    return '<button type="button" class="gbm-masa' + (ana ? ' ana' : '') + (kilit ? ' kilitli' : '') + '" data-gbm="masa:' + kod + '">' + IK[m.ik] +
      (ana ? '<div><b>' + esc(m.ad) + '</b><small>' + esc(m.alt) + '</small></div>' : '<b>' + esc(m.ad) + '</b><small>' + esc(m.alt) + '</small>') +
      (rozet ? '<em>' + rozet + '</em>' : '') + '</button>';
  }

  async function makamEkrani() {
    var baslik = 'Makam';
    bekle(baslik);
    var p; try { p = await panelAl(true); } catch (err) { return hataEkrani(baslik, err); }
    if (!p || !p.parti) return iskelet(baslik, '<div class="bos">Makam, bir partide görev alanlara açılır. Önce bir partiye katıl.</div>', { geri: true });
    var ro = rolOzet(p), dis = p.disiplin || {}, h = '';
    var disRozet = (dis.myk_oyum || 0) + (dis.kurul_oyum || 0);
    baslik = makamAdi(ro);
    h += antet(p, baslik);

    if (!ro.gorevli) {
      h += '<div class="gbm-kutu"><p class="gbm-not" style="margin:0"><b>Bu makam parti görevlilerine özeldir.</b> Genel Başkan, Genel Başkan Yardımcıları, Disiplin Kurulu üyeleri, il başkanları ve Parti Sözcüsü burada kendi masasını görür. Partide görev aldığında bu ekran sana göre açılır.</p></div>' +
        '<div class="gbm-kutu" style="padding:4px 14px">' + satir('makam', 'Parti sayfasına dön', 'Genel bilgiler, adaylar, üyeler', 'partim') + satir('belge', 'Parti tüzüğü', 'Yürürlükteki metin ve oylamalar', 'tuzuk') + '</div>';
      return bagla(ciz(baslik, h), tikla);
    }

    // Yardımcı: önce kendi görevi
    if (!ro.gb && ro.gby) {
      var sf = sifatBul(ro.gby.gorev);
      h += '<div class="gbm-kutu"><div class="gbm-koltuk-no">Görev tanımın</div><p class="gbm-not" style="margin:6px 0 0">' +
        (ro.gby.gorev ? '<b>' + esc(ro.gby.gorev) + ' Genel Başkan Yardımcısı.</b> ' + esc(sf ? sf.tanim : 'Genel Başkanın verdiği alanda parti adına çalışırsın.')
          : 'Genel Başkan sana henüz bir görev alanı vermedi. Görev verildiğinde kendi masan burada açılır.') + '</p>' +
        '<div class="gbm-cipler">' + (ro.alan.length ? ro.alan.map(function (a) { return '<span class="gbm-cip a">' + esc(YETKI_AD[a] || a) + '</span>'; }).join('') : '<span class="gbm-cip">Henüz yetki verilmedi</span>') + '</div>' +
        '<p class="gbm-kucuk" style="margin:8px 0 0">Yetkilerini Genel Başkan verir ve geri alabilir. Yetkin olmayan işlemi sunucu kabul etmez.</p></div>';
    }

    h += bas('Masandaki işler') + islerHtml(p);

    if (ro.yon) h += bas('Parti nabzı', 'Kadroyu aç', 'masa:kadro') + nabizHtml(p);

    // Masalar
    var masalar = '';
    if (ro.gb) {
      masalar = masaKaro('aday', 0, true) + masaKaro('kadro') + masaKaro('kurmay') + masaKaro('teskilat') + masaKaro('yerel') +
        masaKaro('disiplin', disRozet) + masaKaro('tuzuk') + masaKaro('tanitim') + masaKaro('mali') + masaKaro('halkla') + masaKaro('dis') + masaKaro('kimlik');
    } else if (ro.gby) {
      var kendi = (sifatBul(ro.gby.gorev) || {}).masa, eklendi = {};
      var ekle = function (k, ana) { if (eklendi[k]) return; eklendi[k] = 1; masalar += masaKaro(k, k === 'disiplin' ? disRozet : 0, ana); };
      if (kendi) ekle(kendi, true);
      if (ro.yetki('secim')) ekle('aday');
      if (ro.yetki('teskilat')) ekle('teskilat');
      if (ro.yetki('yerel')) ekle('yerel');
      if (ro.yetki('tanitim') || ro.yetki('kursu')) ekle('tanitim');
      if (ro.yetki('mali')) ekle('mali');
      ekle('kadro'); ekle('disiplin'); ekle('halkla'); ekle('dis'); ekle('tuzuk');
    } else {
      if (ro.kurul) masalar += masaKaro('disiplin', disRozet, true);
      if (ro.sozcu) masalar += masaKaro('tanitim', 0, !ro.kurul);
      if (ro.ilb) masalar += '<button type="button" class="gbm-masa ana" data-gbm="ilmasa">' + IK.teskilat + '<div><b>' + esc(ro.ilb.il) + ' İl Başkanlığı Masası</b><small>Kurul, karar, miting, il kasası, genel merkez yazışması</small></div></button>' +
        '<button type="button" class="gbm-masa" data-gbm="masa:kadro">' + IK.kadro + '<b>İl kadrosu</b><small>' + esc(ro.ilb.il) + ' üyelerinin özgeçmişleri</small></button>';
      masalar += masaKaro('tuzuk');
    }
    h += bas(ro.gb ? 'Masalar' : 'Masaların') + '<div class="gbm-masalar">' + masalar + '</div>';
    if ((ro.gb || ro.yetki('uye')) && g('uyeAlimAc')) h += '<div class="gbm-kutu" style="padding:4px 14px;margin-top:8px">' + satir('kisi', 'Üye alımı', 'Üyelik herkese açık mı, onayla mı? Başvurular ve kararlar', 'uyealim') + '</div>';

    h += bas('Seçim takvimi', 'Sandık', 'sandik') + takvimHtml(p, 5);

    if (ro.yon && (p.yardimcilar || []).length) {
      h += bas('Kurmay heyeti', ro.gb ? 'Yönet' : '', 'kurmay') + '<div class="gbm-kutu" style="padding:4px 14px">' + p.yardimcilar.map(function (y) {
        return kisiSatir(y, (y.gorev ? '' : 'Görev verilmedi · ') + once(y.son));
      }).join('') + '</div>';
    }
    h += '<p class="gbm-kucuk" style="text-align:center;margin:14px 0 0">Bu ekran yalnız sana, yetkin kadar görünür.</p>';
    bagla(ciz(baslik, h), tikla);
  }

  // Makam ve masalardaki ortak yönlendirmeler
  function tikla(kod, deger) {
    var pid = (S.panel && S.panel.parti && S.panel.parti.id) || (profil().parti && profil().parti.id);
    switch (kod) {
      case 'masa': return masaAc(deger);
      case 'kadro': return kadroAc({ filtre: deger || '' });
      case 'cv': return cvAc(deger);
      case 'kurmay': return ac(kurmayEkrani);
      case 'tuzuk': return ekranGit('partiTuzukEkrani', pid);
      case 'partim': return ekranGit('partiDetay', pid);
      case 'uyealim': return cagir('uyeAlimAc', pid);
      case 'sandik': return cagir('sandikAc');
      case 'sozcu': return cagir('partiSozcuModal', pid);
      case 'ilmasa': return cagir('ilBaskanligiGiris');
      case 'itiraz': return g('pdkItirazEkrani') ? ekranGit('pdkItirazEkrani') : ekranGit('partiDisiplinEkrani', pid);
      case 'ekran': return ekranGit.apply(null, deger.split('|'));
      case 'ekranp': return ekranGit(deger, pid);
      case 'cagir': return cagir.apply(null, deger.split('|'));
      case 'cagirp': return cagir(deger, pid);
      case 'sohbet': return ekranGit('sohbetEkrani', deger);
      case 'sekme': return typeof sekmeAc === 'function' ? sekmeAc(deger) : null;
    }
  }
  function masaAc(kod) {
    var pid = S.panel && S.panel.parti && S.panel.parti.id;
    if (kod === 'kadro') return kadroAc({});
    if (kod === 'kurmay') return ac(kurmayEkrani);
    if (kod === 'tuzuk') return ekranGit('partiTuzukEkrani', pid);
    if (kod === 'disiplin') return ac(disiplinEkrani);
    return ac(function () { return masaEkrani(kod); });
  }

  /* =====================================================================
     GÖREV MASALARI
     ===================================================================== */
  function yetkiNotu(ro, yetki, kim) {
    if (ro.gb || ro.yetki(yetki)) return '';
    return '<div class="gbm-kutu" style="border-color:rgba(237,181,72,.4)"><p class="gbm-not" style="margin:0"><b>Bu masayı görebilirsin ama işlem yetkin yok.</b> Buradaki işlemleri Genel Başkan ve “' + esc(YETKI_AD[yetki] || yetki) + '” yetkisi verilmiş yardımcı yapar' + (kim ? ' (' + esc(kim) + ')' : '') + '.</p></div>';
  }
  async function masaEkrani(kod) {
    var m = MASA[kod] || MASA.aday; bekle(m.ad);
    var p; try { p = await panelAl(); } catch (err) { return hataEkrani(m.ad, err); }
    if (!p || !p.parti) return hataEkrani(m.ad, 'Bir partiye üye değilsin.');
    var ro = rolOzet(p), pid = p.parti.id, h = antet(p, m.ad), n = p.nabiz || {}, tk = p.teskilat || {};
    var liste = function (x) { return '<div class="gbm-kutu" style="padding:4px 14px">' + x + '</div>'; };

    if (kod === 'aday' || kod === 'yerel') {
      var bel = kod === 'yerel', yon = (p.yontem || {})[bel ? 'bel' : 'mv'];
      h += yetkiNotu(ro, bel ? 'yerel' : 'secim');
      h += '<div class="gbm-kutu"><div class="gbm-koltuk-no">' + (bel ? 'Belediye başkan adayları' : 'Milletvekili adayları') + ' nasıl belirleniyor?</div><p class="gbm-not" style="margin:6px 0 0">' +
        (yon === 'atama' ? '<b>Merkez ataması.</b> Listeyi ve sırayı ' + (bel ? 'Genel Başkan ya da yerel yönetimler yetkilisi' : 'Genel Başkan ya da seçim işleri yetkilisi') + ' belirler; üye oylaması yapılmaz.'
          : '<b>Ön seçim.</b> O ildeki üyeler oy verir. Ön seçim bittikten sonra boş kalan sıraları oy günü sabah 06.00’ya kadar Genel Başkan ya da yetkili yardımcı tamamlar.') +
        '</p><div class="gbm-cipler"><span class="gbm-cip a">MV: ' + ((p.yontem || {}).mv === 'atama' ? 'Merkez ataması' : 'Ön seçim') + '</span><span class="gbm-cip a">Belediye: ' + ((p.yontem || {}).bel === 'atama' ? 'Merkez ataması' : 'Ön seçim') + '</span></div></div>';
      h += bas('Aday takvimi') + takvimHtml(p, 6, bel ? ['bel_on', 'bel'] : ['mv_on', 'mv', 'mv_ara', 'cb_on', 'cb', 'cb2']);
      h += bas('İşlemler') + liste(
        satir('aday', bel ? 'Belediye başkan adaylarını belirle' : 'Aday listelerini düzenle', 'İl il liste, sıra, atama. İsimlerin yanındaki “CV” özgeçmişi açar.', 'cagir:adayBelirlemeAc') +
        satir('kadro', 'Aday adaylarını incele', 'Kadroyu aktifliğe, kıdeme, geçmişe göre süz; özgeçmişleri karşılaştır.', 'kadro:') +
        (bel ? satir('belediye', 'Belediye aday haritası', 'Bütün partilerin il il belediye başkan adayları', 'cagir:belAdayVitriniAc')
          : satir('teskilat', 'Milletvekili aday haritası', 'Bütün partilerin il il listeleri ve sıraları', 'cagir:adayVitriniAc') +
            satir('oy', 'Milletvekili ara seçimi masası', 'Boşalan vekillikler: başvuru ve sıralama', 'cagir:araSecimAc') +
            (ro.gb ? satir('yildiz', 'Cumhurbaşkanı adayını belirle', 'Kendin, bir üye ya da üyeler arası ön seçim', 'cagir:cbKararModal') : '')) +
        satir('takvim', 'Sandık', 'Bütün seçimler, takvim, başvurular, sonuçlar', 'sandik'));
    }

    else if (kod === 'teskilat') {
      h += yetkiNotu(ro, 'teskilat');
      h += '<div class="gbm-kutu"><div class="gbm-sayilar">' + sayiKaro(say(tk.uyeli_il), 'ilde üyen var') + sayiKaro(say(tk.baskanli_il), 'ilde il başkanı görevde', 'gbm-yes') +
        sayiKaro(say(tk.bos_sayi), 'aktif üyeli il başkansız', tk.bos_sayi ? 'gbm-sar' : '') + sayiKaro(say(tk.gecici), 'geçici il başkanı') + '</div>' +
        '<p class="gbm-kucuk" style="margin:10px 0 0">İl başkanı belirleme yöntemi: <b style="color:var(--txt2)">' + (tk.yontem === 'atama' ? 'Genel merkez ataması' : tk.yontem ? 'İl kongresi (seçim)' : 'belirlenmedi') + '</b>. İl başkanı, görev yapacağı ilde kayıtlı olmalıdır.</p></div>';
      if ((tk.bos || []).length) {
        h += bas('Başkansız iller') + liste(tk.bos.map(function (i) {
          return satir('teskilat', i.il, i.uye + ' üye · ' + i.aktif + ' aktif — adayları özgeçmişleriyle gör', 'ilata:' + i.il_id + '|' + i.il, '<span class="gbm-say">' + i.aktif + '</span>', 'orta');
        }).join(''));
      }
      if ((tk.durgun_baskan || []).length) {
        h += bas('Oyuna girmeyen il başkanları') + liste(tk.durgun_baskan.map(function (b) {
          return '<button type="button" class="gbm-kisi" data-gbm="cv:' + esc(b.kad) + '"><span class="gbm-av k">' + esc(basHarfler(b.ad)) + '</span><span class="o"><b>' + esc(b.ad) + '</b><small class="g">' + esc(b.il) + ' İl Başkanı</small><small>' + esc(once(b.son)) + '</small></span></button>';
        }).join(''));
      }
      h += bas('İşlemler') + liste(
        satir('teskilat', 'İl başkanlıkları', '81 ilin karnesi, yöntem, kongre haftası, gelen yazılar', 'cagir:ilBaskanliklariAc') +
        satir('kadro', 'Kadro (il il)', 'Bir ili seç, üyelerini özgeçmişleriyle gör', 'kadro:') +
        satir('makam', 'İl Başkanlığı Masası', 'Kendi ilinin örgüt masası', 'ilmasa'));
    }

    else if (kod === 'tanitim') {
      var md = null;
      try { md = await rpc('gbm_medya'); } catch (err) { h += '<div class="gbm-kutu"><p class="gbm-not" style="margin:0">' + esc(hata(err)) + '</p></div>'; }
      if (md) {
        var hs = md.hesap || {}, uy = md.uyeler || {}, yy = md.yayin || {}, fark = (hs.gonderi_7g || 0) - (hs.gonderi_onceki_7g || 0);
        h += '<div class="gbm-kutu"><div class="gbm-sayilar">' +
          sayiKaro(say(hs.gonderi_7g) + (fark ? '<i class="' + (fark > 0 ? 'gbm-yes' : 'gbm-kir') + '">' + (fark > 0 ? '▲' : '▼') + Math.abs(fark) + '</i>' : ''), 'parti hesabından paylaşım (7 gün)') +
          sayiKaro(say(uy.gonderi_7g), 'üyelerin Kürsü paylaşımı (7 gün)') + sayiKaro(say(uy.yazan_uye), 'Kürsü’de yazan üye') + sayiKaro(say(yy.miting_yaklasan), 'yaklaşan miting') + '</div>' +
          '<div class="gbm-cipler">' + ((md.yetkim || {}).kursu ? '<span class="gbm-cip y">Parti hesabından paylaşabilirsin</span>' : '<span class="gbm-cip s">Parti hesabı yetkin yok</span>') +
          ((md.yetkim || {}).tanitim ? '<span class="gbm-cip y">Tanıtım yetkin var</span>' : '') + '</div></div>';
        h += bas('Parti hesabının son paylaşımları', 'Kürsü', 'ekran:kursuEkrani');
        h += (hs.son || []).length ? liste(hs.son.map(function (x) {
          return '<div class="gbm-sat" style="align-items:flex-start">' + IK.megafon + '<span class="o"><b style="font-weight:600;font-size:14.5px">' + esc(x.metin) + '</b><small>' + esc(gunSaat(x.zaman)) + ' · ' + esc(x.yazan || '') + (x.rol ? ' (' + esc(x.rol) + ')' : '') + ' · ' + say(x.begeni) + ' beğeni · ' + say(x.yanit) + ' yanıt</small></span></div>';
        }).join('')) : '<div class="gbm-kutu"><p class="gbm-kucuk" style="margin:0">Parti hesabından henüz paylaşım yapılmamış.</p></div>';
        var kisiler = function (l, birim) { return l.map(function (x, i) { return '<button type="button" class="gbm-sat" data-gbm="kprofil:' + esc(x.kad) + '"><span class="gbm-ikon" style="display:flex;align-items:center;justify-content:center;font-weight:800;color:var(--altin2)">' + (i + 1) + '</span><span class="o"><b>' + esc(x.ad) + '</b></span><span class="gbm-say">' + say(x.n) + ' ' + birim + '</span></button>'; }).join(''); };
        if ((uy.en_cok_takip || []).length) h += bas('Kürsü’de en çok takip edilen üyeler') + liste(kisiler(uy.en_cok_takip, 'takipçi'));
        if ((uy.en_cok_yazan || []).length) h += bas('Bu hafta en çok yazan üyeler') + liste(kisiler(uy.en_cok_yazan, 'paylaşım'));
        h += bas('Parti adına paylaşım yapabilenler') + '<div class="gbm-kutu"><div class="gbm-cipler" style="margin:0">' + ((hs.yetkililer || []).map(function (x) { return '<span class="gbm-cip a">' + esc(x.ad) + ' · ' + esc(x.unvan) + '</span>'; }).join('') || '<span class="gbm-cip">Yalnız Genel Başkan</span>') + '</div>' +
          '<p class="gbm-kucuk" style="margin:8px 0 0">Kürsü yetkisini Genel Başkan, Kurmay Heyeti ekranından verir ve geri alır.</p></div>';
        h += bas('Yayın durumu') + '<div class="gbm-kutu"><div class="gbm-serit" style="margin:0"><span><b>' + (yy.son_sirkuler ? esc(once(yy.son_sirkuler)) : 'yok') + '</b>son sirküler</span><span><b>' + (yy.son_konusma ? esc(once(yy.son_konusma)) : 'yok') + '</b>son grup konuşması</span><span><b>' + (yy.son_aciklama ? esc(once(yy.son_aciklama)) : 'yok') + '</b>son basın açıklaması</span></div></div>';
      }
      h += bas('İşlemler') + liste(
        satir('megafon', 'Kürsü’de paylaş', 'Yazarken hesap olarak partiyi seç (yetkin varsa görünür)', 'cagir:kursuYaz') +
        satir('sohbet', 'Parti duyuru kanalı', 'Yalnız üyelerin gördüğü resmî duyurular', 'sohbet:duyuru') +
        satir('belge', 'Sirküler gönder', 'Üyelere, il başkanlarına, vekillere yazı', 'ekran:partiSirkulerEkrani') +
        satir('kadro', 'Grup toplantısı konuşması', 'Haftalık konuşma ve duyurular', 'ekranp:grupToplantiEkrani') +
        satir('palet', 'Afiş stüdyosu ve reklam panoları', 'Afiş tasarla, il ve ülke panosu kirala', 'ekran:reklamPanolariEkrani') +
        (ro.gb ? satir('palet', 'Logo ve sosyal medya hesapları', 'Moderatör onayıyla yayınlanır', 'masa:kimlik') : ''));
    }

    else if (kod === 'mali') {
      h += yetkiNotu(ro, 'mali');
      var ks = null; try { ks = await rpc('parti_kasa', { p_parti: pid }); try { D._kasa = ks; } catch (_) {} } catch (_) {}
      if (ks) {
        h += '<div class="gbm-kutu"><div class="gbm-koltuk-no">Parti kasası</div><div style="font-size:28px;font-weight:800;color:var(--txt);margin-top:4px;font-variant-numeric:tabular-nums">' + esc(tl(ks.kasa)) + '</div>' +
          '<p class="gbm-kucuk" style="margin:4px 0 0">' + (ks.hazine_yardimi ? 'Hazine yardımı: günde +' + esc(tl(ks.hazine_yardimi)) : 'Hazine yardımı almıyor (son genel seçimde %3 barajı).') + '</p></div>';
        if ((ks.hareketler || []).length) h += bas('Son kasa hareketleri') + liste(ks.hareketler.slice(0, 6).map(function (x) {
          return '<div class="gbm-sat">' + IK.kasa + '<span class="o"><b style="font-weight:600;font-size:14px">' + esc(x.aciklama) + '</b><small>' + esc(gunSaat(x.zaman)) + '</small></span><b class="' + (x.tutar >= 0 ? 'gbm-yes' : 'gbm-kir') + '" style="white-space:nowrap">' + (x.tutar >= 0 ? '+' : '') + esc(tl(x.tutar)) + '</b></div>';
        }).join(''));
      }
      h += bas('İşlemler') + liste(
        (ks ? satir('kasa', 'Üyeye kampanya desteği ver', 'Kasadan bir adayın cüzdanına', 'destek:' + (ks.kasa || 0)) + satir('belge', 'Adaylık harçlarını ayarla', 'Aday adaylığı ücret çarpanları', 'cagirp:ucretModal') : '') +
        satir('grafik', 'Parti finans yönetimi', 'Kampanya harcamaları ve yatırımlar', 'ekranp:pfnAc') +
        satir('makam', 'Genel Merkez', 'Bina, inşaat fonu, bağışçılar', 'cagirp:genelMerkezAc'));
    }

    else if (kod === 'hukuk') {
      var ds = p.disiplin || {};
      h += yetkiNotu(ro, 'hukuk');
      h += '<div class="gbm-kutu"><div class="gbm-sayilar">' + sayiKaro(say(ds.myk), 'dosya yönetim kurulu oylamasında') + sayiKaro(say(ds.savunma), 'dosya savunma bekliyor') + sayiKaro(say(ds.kurul), 'dosya kurul kararında') + sayiKaro(say(ds.itiraz), 'dosya itirazda') + '</div></div>';
      h += bas('İşlemler') + liste(
        satir('terazi', 'Disiplin Masası', 'Dosyalar, benden beklenen oylar, kurul kadrosu', 'masa:disiplin') +
        (ro.gb ? satir('megafon', 'Parti Sözcüsü', 'Parti adına açıklama yapacak ismi ata ya da görevden al', 'sozcu') + satir('yildiz', 'Yüksek Yargıç adayı öner', 'Partinin Yüksek Mahkeme üyeliği önerisi', 'cagirp:adlYargicOnerModal') : '') +
        satir('belge', 'Parti tüzüğü', 'Yürürlükteki metin ve üye oylamaları', 'tuzuk'));
    }

    else if (kod === 'halkla') {
      h += '<div class="gbm-kutu"><div class="gbm-sayilar">' + sayiKaro(say(n.yeni_7g), 'bu hafta katılan', 'gbm-yes') + sayiKaro(say(n.ayrilan_7g), 'bu hafta ayrılan', n.ayrilan_7g ? 'gbm-kir' : '') +
        sayiKaro(say(n.risk), 'pasifleşmek üzere', n.risk ? 'gbm-sar' : '') + sayiKaro(say(n.bugun), 'son 24 saatte oyunda') + '</div>' +
        '<p class="gbm-kucuk" style="margin:10px 0 0">' + (p.pasif_gun || 7) + ' gün oyuna girmeyen üye partiden kendiliğinden düşer. Uzaklaşanlara erken ulaşmak üye kaybını önler.</p></div>';
      h += bas('İşlemler') + liste(
        satir('kadro', 'Yeni katılanlar', 'Son 7 günde üye olanlar: karşıla, tanı', 'kadro:yeni') +
        satir('uyari', 'Uzaklaşan üyeler', '4 günden uzun süredir girmeyenler', 'kadro:risk') +
        satir('sohbet', 'Parti sohbeti', 'Üyelerin sohbet kanalı', 'sohbet:parti') +
        satir('megafon', 'Parti duyuru kanalı', 'Resmî duyurular', 'sohbet:duyuru') +
        satir('belge', 'Sirküler gönder', 'Seçtiğin gruba yazı', 'ekran:partiSirkulerEkrani'));
    }

    else if (kod === 'dis') {
      h += '<div class="gbm-kutu"><p class="gbm-not" style="margin:0">İttifak kurma, davet ve ayrılma kararını <b>Genel Başkan</b> verir. Bu masa görüşmeleri yürütmek ve durumu izlemek içindir.</p></div>';
      h += bas('İşlemler') + liste(
        satir('el', 'Partiler ve ittifaklar', 'Bütün partiler, güç dengesi', 'sekme:parti') +
        satir('sohbet', 'İttifak sohbeti', 'İttifak ortaklarıyla görüşme', 'sohbet:ittifak') +
        satir('dosya', 'Koalisyon pazarlıkları', 'Gizli pazarlıklar ve protokoller', 'ekran:koalisyonPazarlikEkrani') +
        (ro.gb ? satir('makam', 'İttifak ve iş birliği işlemleri', 'Parti sayfasındaki İttifak kartı', 'partim') : ''));
    }

    else if (kod === 'kimlik') {
      h += bas('Parti kimliği') + liste(
        satir('palet', 'Amblemi değiştir', 'Hazır amblemler', 'cagirp:partiAmblemModal') +
        satir('palet', 'Logo yükle', 'Kendi logon; moderatör onayıyla her yerde görünür', 'cagirp:partiLogoModal') +
        satir('megafon', 'Sosyal medya hesapları', 'Partinin X ve Instagram hesabı', 'cagirp:partiSosyalModal') +
        satir('belge', 'Slogan ve siyasi çizgi', 'Parti kimlik kartı', 'cagirp:partiKimlikModal') +
        satir('dosya', 'Parti adını değiştir', 'Ad ve kısaltma', 'cagirp:partiAdModal'));
      h += bas('Makam') + liste(satir('uyari', 'Genel başkanlıktan istifa et', 'Makam boşalır, olağanüstü kurultay yapılır', 'cagir:makamIstifa|gb'));
    }

    var kok = ciz(m.ad, h);
    bagla(kok, function (k, d) {
      if (k === 'ilata') { var x = d.split('|'); return ilBaskaniSec(+x[0], x[1]); }
      if (k === 'destek') return cagir('destekModal', pid, +d);
      if (k === 'kprofil') return g('kursuProfilEkrani') ? ekranGit('kursuProfilEkrani', d) : cvAc(d);
      return tikla(k, d);
    });
  }

  // Başkansız il → o ilin kadrosu → özgeçmiş → "il başkanı olarak ata"
  function ilBaskaniSec(ilId, ilAd) {
    var donus = derinlik();
    kadroAc({ il_id: ilId, il: ilAd, baslik: ilAd + ' · İl başkanı adayları',
      secim: { etiket: ilAd + ' il başkanı olarak ata', yap: async function (k) {
        if (!await onayla(ilAd + ' İl Başkanlığı', esc(k.ad) + ', ' + esc(ilAd) + ' il başkanı olarak görevlendirilecek. Kendisine bildirim gider.', 'Görevlendir')) return false;
        await rpc('il_baskan_ata', { p_il: ilId, p_kad: k.kad });
        bildir(k.ad + ' ' + ilAd + ' il başkanı oldu.'); S.panel = null; geriDon(donus); return true;
      } } });
  }

  /* =====================================================================
     KADRO
     ===================================================================== */
  var FILTRE = [['', 'Tümü'], ['aktif', 'Aktifler'], ['gorevsiz', 'Görevi olmayanlar'], ['gorevli', 'Görevliler'], ['yeni', 'Yeni katılanlar'], ['risk', 'Uzaklaşanlar']];
  var SIRA = [['aktif', 'En aktif önce'], ['kidem', 'Kıdeme göre'], ['eski', 'En eski üye önce'], ['yeni', 'En yeni üye önce'], ['ad', 'Ada göre']];
  function kadroAc(opt) { ac(function () { return kadroEkrani(opt || {}); }); }
  async function kadroEkrani(opt) {
    var baslik = opt.baslik || 'Kadro ve Özgeçmişler';
    var d = opt._durum || (opt._durum = { ara: '', il: opt.il_id || null, filtre: opt.filtre || '', sira: 'aktif', liste: [], toplam: 0, kapsam: 'parti' });
    var p = S.panel, h = '';
    h += '<div class="gbm-kutu">' + (opt.secim ? '<p class="gbm-not" style="margin:0 0 10px"><b>' + esc(opt.secim.etiket) + '</b><br>Bir isme dokun; özgeçmişini inceledikten sonra seçimini onaylarsın.</p>' : '') +
      '<input class="gbm-ara" id="gbmAra" type="search" autocomplete="off" placeholder="Ad soyad ya da kullanıcı adı ara" value="' + esc(d.ara) + '" aria-label="Üye ara">' +
      (opt.il_id ? '' : '<select class="gbm-sec" id="gbmIl" aria-label="İl"><option value="">Bütün iller</option></select>') +
      '<select class="gbm-sec" id="gbmSira" aria-label="Sıralama">' + SIRA.map(function (s) { return '<option value="' + s[0] + '"' + (d.sira === s[0] ? ' selected' : '') + '>' + s[1] + '</option>'; }).join('') + '</select>' +
      '<div class="gbm-hap" role="tablist">' + FILTRE.map(function (f) { return '<button type="button" data-gbm="f:' + f[0] + '" class="' + (d.filtre === f[0] ? 'aktif' : '') + '">' + f[1] + '</button>'; }).join('') + '</div></div>' +
      '<p class="gbm-kucuk" id="gbmKadroOzet" style="margin:0 2px 8px"></p><div class="gbm-kutu" style="padding:4px 14px" id="gbmKadroListe"><div class="bos">Yükleniyor…</div></div>' +
      '<button type="button" class="btn ikinci" id="gbmDaha" hidden>Daha fazla göster</button>' +
      '<p class="gbm-kucuk" style="margin:12px 2px 0">Yüzde, son 14 günün kaçında oyuna girdiğini gösterir. Nokta rengi: yeşil son 24 saatte, sarı son 3 günde, kırmızı daha eski.</p>';
    var kok = ciz(baslik, h); if (!kok) return;
    var ekranNo = (function () { try { return D._ekranNo; } catch (_) { return 0; } })();
    var guncel = function () { try { return D._ekranNo === ekranNo && kok.isConnected; } catch (_) { return kok.isConnected; } };

    // İl seçici: partinin üyesi olan iller (varsa hazır veriden)
    var ilSec = kok.querySelector('#gbmIl');
    if (ilSec) rpc('parti_il_uyeleri', { p_parti: (p && p.parti && p.parti.id) || profil().parti.id }).then(function (r) {
      if (!guncel()) return;
      var iller = ((r && r.iller) || []).filter(function (i) { return +i.uye > 0; }).sort(function (a, b) { return String(a.ad).localeCompare(String(b.ad), 'tr'); });
      ilSec.innerHTML = '<option value="">Bütün iller</option>' + iller.map(function (i) { return '<option value="' + (i.il_id || i.id) + '"' + (+d.il === +(i.il_id || i.id) ? ' selected' : '') + '>' + esc(i.ad) + ' (' + i.uye + ')</option>'; }).join('');
    }).catch(function () {});

    async function getir(ekle) {
      var kutu = kok.querySelector('#gbmKadroListe'), daha = kok.querySelector('#gbmDaha');
      if (!ekle) { d.liste = []; kutu.innerHTML = '<div class="bos">Yükleniyor…</div>'; }
      var r;
      try { r = await rpc('gbm_kadro', { p_ara: d.ara || null, p_il: d.il || null, p_filtre: d.filtre || null, p_sirala: d.sira, p_limit: 40, p_ofset: d.liste.length }); }
      catch (err) { if (guncel()) kutu.innerHTML = '<div class="bos">' + esc(hata(err)) + '</div>'; return; }
      if (!guncel()) return;
      if (r.zaman) S.fark = new Date(r.zaman).getTime() - Date.now();
      d.liste = d.liste.concat(r.liste || []); d.toplam = r.toplam || 0; d.kapsam = r.kapsam;
      kok.querySelector('#gbmKadroOzet').textContent = say(d.toplam) + ' kişi' + (r.kapsam === 'il' && r.il ? ' · yalnız ' + r.il + ' (il başkanı görünümü)' : '');
      kutu.innerHTML = d.liste.length ? d.liste.map(function (k) {
        var ek = (k.il || '') + ' · ' + once(k.son) + ' · ' + k.hesap_gun + ' günlük oyuncu' + (k.zafer ? ' · ' + k.zafer + ' seçim kazandı' : '') + (k.sicil ? ' · ' + k.sicil + ' disiplin cezası' : '');
        return kisiSatir(k, ek, 'cv:' + k.kad);
      }).join('') : '<div class="bos">Bu süzgece uyan üye yok.</div>';
      daha.hidden = d.liste.length >= d.toplam;
    }
    var zm = null;
    kok.querySelector('#gbmAra').addEventListener('input', function (ev) { clearTimeout(zm); var v = ev.target.value.trim(); zm = setTimeout(function () { if (v.length === 1) return; d.ara = v; getir(false); }, 350); });
    if (ilSec) ilSec.addEventListener('change', function () { d.il = ilSec.value ? +ilSec.value : null; getir(false); });
    kok.querySelector('#gbmSira').addEventListener('change', function (ev) { d.sira = ev.target.value; getir(false); });
    kok.querySelector('#gbmDaha').addEventListener('click', function () { getir(true); });
    bagla(kok, function (k, v, b) {
      if (k === 'f') { d.filtre = v; kok.querySelectorAll('.gbm-hap button').forEach(function (x) { x.classList.toggle('aktif', x === b); }); return getir(false); }
      if (k === 'cv') return cvAc(v, { secim: opt.secim });
    });
    getir(false);
  }

  /* =====================================================================
     ÖZGEÇMİŞ
     ===================================================================== */
  function cvOzet(c) {
    var a = c.aktiflik || {}, s = [];
    s.push(c.hesap_gun + ' gündür oyunda' + (c.uyelik_gun != null && c.parti ? ', ' + c.uyelik_gun + ' gündür ' + c.parti.kisa + ' üyesi' : ''));
    s.push('son 30 günde aktiflik oranı %' + (a.oran || 0));
    if (c.ayrilma_sayisi) s.push(c.parti_sayisi + ' ayrı partide bulundu, ' + c.ayrilma_sayisi + ' kez parti bıraktı'); else if (c.parti && !c.parti_temiz) s.push('partisini hiç değiştirmedi');
    if (c.parti_temiz) s.push('parti geçmişi ' + gunAyYil(c.parti_temiz) + ' tarihinde temizlendi');
    if ((c.akademi || []).length) s.push('siyaset akademisinde ' + c.akademi.length + ' ders bitirdi'); /* 31.12.2026: parti binası */
    if (c.aday_sayisi) s.push(c.aday_sayisi + ' kez aday oldu' + (c.zafer ? ', ' + c.zafer + ' seçim kazandı' : ', henüz seçim kazanmadı'));
    return basHarf(s.join('; ')) + '.';
  }
  function cvHtml(c, opt) {
    opt = opt || {};
    var a = c.aktiflik || {}, kt = c.katilim || {}, pg = c.parti_gorevleri || {}, uy = c.uygunluk || {}, h = '';
    var ss = kt.son_secimler || [], oyVeren = ss.filter(function (x) { return x.oy; }).length;
    // Kimlik
    h += '<div class="gbm-kutu" style="border-color:rgba(216,180,106,.3)"><div class="gbm-cv-bas"><span class="gbm-av buyuk ' + nabizSinif(a.son, a.pasif) + '">' + esc(basHarfler(c.ad)) + '</span><div style="min-width:0"><h3>' + esc(c.ad) + '</h3><p>' +
      esc([c.etiket, c.il, c.parti ? c.parti.kisa : 'Bağımsız'].filter(Boolean).join(' · ')) + '</p></div></div>' +
      '<div class="gbm-ozet">' + esc(cvOzet(c)) + '</div>' +
      '<div class="gbm-cipler">' + (a.pasif ? '<span class="gbm-cip k">Pasif: aday gösterilemez</span>' : a.cevrimici ? '<span class="gbm-cip y">Şu an oyunda</span>' : '<span class="gbm-cip">Son giriş: ' + esc(once(a.son)) + '</span>') +
      (uy.engel ? '<span class="gbm-cip k">Adaylık engeli var</span>' : '<span class="gbm-cip y">Adaylığa uygun</span>') +
      ((c.disiplin && c.disiplin.acik) ? '<span class="gbm-cip s">Açık disiplin dosyası</span>' : '') + '</div>' +
      (uy.engel ? '<p class="gbm-kucuk" style="margin:8px 0 0">' + esc(uy.engel) + '</p>' : '') + '</div>';
    // Sayılar
    h += '<div class="gbm-kutu"><div class="gbm-sayilar">' + sayiKaro(say(c.hesap_gun), 'gündür oyunda (' + esc(gunAy(c.kayit)) + ')') +
      sayiKaro('%' + (a.oran || 0), 'aktiflik oranı (30 gün)', (a.oran || 0) >= 70 ? 'gbm-yes' : (a.oran || 0) >= 35 ? 'gbm-sar' : 'gbm-kir') +
      sayiKaro(say(c.kidem), 'kıdem puanı') + sayiKaro(ss.length ? oyVeren + '/' + ss.length : say(kt.oy_toplam), ss.length ? 'son genel seçimlerde sandığa gitti' : 'kullandığı toplam oy') + '</div>' +
      '<div class="gbm-isi" role="img" aria-label="Son 30 günde oyuna girdiği günler">' + (a.seri || []).map(function (v) { return '<i class="' + (v ? 'v' : '') + '"></i>'; }).join('') + '</div>' +
      '<p class="gbm-kucuk" style="margin:6px 0 0">Son 30 gün (soldan sağa, alt sıranın sonu bugün). Yeşil: o gün oyuna girdi. Son 7 günde ' + (a.gun7 || 0) + ', son 14 günde ' + (a.gun14 || 0) + ' gün.</p></div>';
    // Şu anki adaylıklar
    if ((uy.aday_simdi || []).length) h += bas('Süren adaylıkları') + '<div class="gbm-kutu"><div class="gbm-cipler" style="margin:0">' + uy.aday_simdi.map(function (x) {
      return '<span class="gbm-cip a">' + esc((x.il ? x.il + ' · ' : '') + (TUR_KISA[x.tur] || x.tur) + (x.sira ? ' · ' + x.sira + '. sıra' : '')) + '</span>'; }).join('') + '</div></div>';
    // Parti görevleri
    var gv = '';
    if (pg.gb_simdi) gv += '<div class="gbm-zc v"><b>' + esc(pg.gb_simdi) + ' Genel Başkanı</b><small>Görevde</small></div>';
    if (pg.gby) gv += '<div class="gbm-zc v"><b>' + esc((pg.gby.gorev ? pg.gby.gorev + ' ' : '') + 'Genel Başkan Yardımcısı') + '</b><small>' + esc(pg.gby.parti || '') + ' · ' + esc(gunAy(pg.gby.atama)) + ' tarihinden beri' + ((pg.gby.yetkiler || []).length ? ' · yetkiler: ' + esc(pg.gby.yetkiler.join(', ')) : '') + '</small></div>';
    if (pg.sozcu) gv += '<div class="gbm-zc v"><b>Parti Sözcüsü</b><small>' + esc(pg.sozcu) + ' · görevde</small></div>';
    (pg.il_baskanlik || []).forEach(function (x) {
      gv += '<div class="gbm-zc ' + (x.aktif ? 'v' : '') + '"><b>' + esc(x.il) + ' İl Başkanı' + (x.statu === 'gecici' ? ' (geçici)' : x.statu === 'secilmis' ? ' (kongrede seçildi)' : '') + '</b><small>' + esc(x.parti || '') + ' · ' + esc(gunAy(x.bas)) + (x.aktif ? ' – görevde' : ' – ' + esc(gunAy(x.bit)) + (x.neden ? ' · ' + esc(NEDEN[x.neden] || x.neden) : '')) + '</small></div>';
    });
    (pg.kurul || []).forEach(function (x) {
      gv += '<div class="gbm-zc ' + (!x.bit ? 'v' : '') + '"><b>Disiplin Kurulu ' + (x.tur === 'yedek' ? 'yedek ' : '') + 'üyesi</b><small>' + esc(x.parti || '') + ' · ' + esc(gunAy(x.bas)) + (x.bit ? ' – ' + esc(gunAy(x.bit)) : ' – görevde') + (x.atama ? ' · atamayla' : x.oy ? ' · ' + x.oy + ' oyla seçildi' : '') + '</small></div>';
    });
    if (pg.gb_kazanma) gv += '<div class="gbm-zc"><b>' + pg.gb_kazanma + ' kez kurultay kazandı</b><small>Genel başkanlık seçimi</small></div>';
    h += bas('Parti görevleri') + '<div class="gbm-kutu">' + (gv || '<p class="gbm-kucuk" style="margin:0">Parti içinde görev almamış.</p>') + '</div>';
    // Makamlar
    h += bas('Devlet ve meclis görevleri') + '<div class="gbm-kutu">' + ((c.makamlar || []).length ? c.makamlar.map(function (m) {
      return '<div class="gbm-zc ' + (!m.bit ? 'y' : '') + '"><b>' + esc(basHarf(m.ad)) + '</b><small>' + esc(m.parti ? m.parti + ' · ' : '') + esc(gunAy(m.bas)) + (m.bit ? ' – ' + esc(gunAy(m.bit)) + (m.neden ? ' · ' + esc(NEDEN[m.neden] || m.neden) : '') : ' – görevde') + '</small></div>';
    }).join('') : '<p class="gbm-kucuk" style="margin:0">Seçilmiş ya da atanmış bir makamı olmadı.</p>') + '</div>';
    // Seçim karnesi
    h += bas('Seçim karnesi') + '<div class="gbm-kutu">' + ((c.secim_karnesi || []).length ? '<table class="gbm-tablo"><thead><tr><th>Seçim</th><th>Yer</th><th>Sonuç</th></tr></thead><tbody>' + c.secim_karnesi.map(function (x) {
      var son = !x.bitti ? '<span class="gbm-cip a">sürüyor</span>' : (x.kazandi ? '<b class="gbm-yes">kazandı</b>' : '') + (x.oy != null ? (x.kazandi ? '<br>' : '') + '<b>' + say(x.oy) + '</b> oy' : (x.kazandi ? '' : '—')) + (x.sira ? '<br>' + x.sira + '. sıra' : '');
      return '<tr><td><b>' + esc(TUR_KISA[x.tur] || x.tur) + '</b><br>' + esc(gunAy(x.zaman)) + (x.atama ? ' · atama' : '') + '</td><td>' + esc(x.il || 'Türkiye') + (x.parti_gizli ? '' : '<br>' + esc(x.parti || 'Bağımsız')) + '</td><td>' + son + '</td></tr>';
    }).join('') + '</tbody></table><p class="gbm-kucuk" style="margin:8px 0 0">Ön seçimlerde “oy” partililerden aldığı oyu, “sıra” listedeki yerini gösterir.</p>' : '<p class="gbm-kucuk" style="margin:0">Hiçbir seçimde aday olmadı.</p>') + '</div>';
    // Parti geçmişi
    var gc = (c.parti_gecmisi || []).slice().reverse();
    h += bas('Parti geçmişi') + '<div class="gbm-kutu">' + (c.parti_temiz ? '<p class="gbm-kucuk" style="margin:0 0 6px"><b>Parti geçmişi temizlendi</b> (' + esc(gunAyYil(c.parti_temiz)) + '). Öncesindeki partileri gösterilmez.</p>' : '') + (gc.length ? gc.map(function (x) {
      return x.yeni ? '<div class="gbm-zc v"><b>Katıldı: ' + esc(x.yeni) + '</b><small>' + esc(gunAyYil(x.zaman)) + (x.eski ? ' · önceki partisi: ' + esc(x.eski) : '') + (x.makam ? ' · ' + esc(x.makam) + ' iken' : '') + '</small></div>'
        : '<div class="gbm-zc k"><b>Ayrıldı: ' + esc(x.eski || 'partisi') + '</b><small>' + esc(gunAyYil(x.zaman)) + (x.makam ? ' · ' + esc(x.makam) + ' iken' : '') + '</small></div>';
    }).join('') : c.parti_temiz ? '' : '<p class="gbm-kucuk" style="margin:0">Parti kaydı yok.</p>') + '</div>';
    // Disiplin
    if (c.disiplin) h += bas('Disiplin sicili (partimizde)') + '<div class="gbm-kutu">' + ((c.disiplin.kararlar || []).length ? c.disiplin.kararlar.map(function (x) {
      return '<div class="gbm-zc ' + (x.sonuc === 'beraat' ? 'y' : 'k') + '"><b>' + esc(x.sonuc_ad || x.sonuc) + '</b><small>' + esc(x.sebep || '') + ' · ' + esc(gunAy(x.tarih)) + (x.itiraz ? ' · itiraz: ' + esc(x.itiraz) : '') + '</small></div>';
    }).join('') : '<p class="gbm-kucuk" style="margin:0">Temiz: sonuçlanmış disiplin dosyası yok.</p>') + '</div>';
    if (!opt.kat) h += '<button type="button" class="btn ikinci" data-gbm="kart:' + esc(c.kad) + '">Oyuncu kartını aç (mesaj, takip)</button>';
    return h;
  }
  function cvAc(kad, opt) { ac(function () { return cvEkrani(kad, opt || {}); }); }
  async function cvEkrani(kad, opt) {
    bekle('Özgeçmiş');
    var c; try { c = await rpc('gbm_cv', { p_kad: kad }); } catch (err) { return hataEkrani('Özgeçmiş', err); }
    if (c.zaman) S.fark = new Date(c.zaman).getTime() - Date.now();
    var h = cvHtml(c, opt);
    if (opt.secim) h += '<div class="gbm-sabit"><button type="button" class="btn" data-gbm="sec">' + esc(opt.secim.etiket) + '</button></div>';
    var kok = ciz('Özgeçmiş', h);
    bagla(kok, async function (k, v, b) {
      if (k === 'kart') return cagir('oyuncuKart', v);
      if (k === 'sec') { b.disabled = true; try { var r = await opt.secim.yap({ kad: c.kad, ad: c.ad, il: c.il, il_id: c.il_id }); if (r === false) b.disabled = false; } catch (err) { b.disabled = false; bildir(hata(err), true); } }
    });
  }
  // Açık bir pencerenin (ör. aday listesi) üstünde özgeçmiş
  async function cvKat(kad) {
    css();
    document.querySelectorAll('.gbm-kat').forEach(function (x) { x.remove(); });
    var k = document.createElement('div'); k.className = 'gbm-kat';
    k.innerHTML = '<div class="gbm-kat-bas"><button type="button" aria-label="Kapat">‹</button><b>Özgeçmiş</b></div><div class="gbm-kat-govde"><div class="gbm"><div class="bos">Yükleniyor…</div></div></div>';
    document.body.appendChild(k);
    k.querySelector('.gbm-kat-bas button').onclick = function () { k.remove(); };
    try { var c = await rpc('gbm_cv', { p_kad: kad }); if (c.zaman) S.fark = new Date(c.zaman).getTime() - Date.now(); k.querySelector('.gbm').innerHTML = cvHtml(c, { kat: true }); }
    catch (err) { k.querySelector('.gbm').innerHTML = '<div class="bos">' + esc(hata(err)) + '</div>'; }
  }
  // Aday listesi pencerelerinde ismin yanındaki "CV" rozeti (aday_belirleme.js satırlara data-cv-kad yazar)
  document.addEventListener('click', function (ev) {
    if (S.var !== true || !ev.target || !ev.target.closest) return;
    var sp = ev.target.closest('[data-cv-kad] > span'); if (!sp) return;
    ev.preventDefault(); ev.stopPropagation();
    cvKat(sp.parentNode.getAttribute('data-cv-kad'));
  }, true);

  /* =====================================================================
     KURMAY HEYETİ — koltuklar, görev şablonları, yetkiler
     ===================================================================== */
  async function kurmayEkrani() {
    var baslik = 'Kurmay Heyeti'; bekle(baslik);
    var p, y;
    try { p = await panelAl(true); y = await rpc('parti_yetki_durum', { p_parti: p.parti.id }); } catch (err) { return hataEkrani(baslik, err); }
    var ro = rolOzet(p), gb = !!y.genel_baskan, azami = (y.tuzuk && y.tuzuk.gby_azami) || p.gby_azami || 6, pid = p.parti.id;
    var nabiz = {}; (p.yardimcilar || []).forEach(function (x) { nabiz[x.kad] = x; });
    var koltuk = {}; (y.yardimcilar || []).forEach(function (x) { koltuk[x.sira] = x; });
    var katalog = y.katalog || [], h = antet(p, baslik);
    h += '<div class="gbm-kutu"><p class="gbm-not" style="margin:0">Tüzüğe göre en çok <b>' + azami + '</b> yardımcı atanır. Yardımcının gücü unvandan değil, verdiğin <b>yetkilerden</b> gelir: görev tanımı masasını açar, yetki işlem yaptırır. Her yetkiyi tek tek verip geri alabilirsin.</p></div>';
    for (var i = 1; i <= Math.max(azami, Object.keys(koltuk).length); i++) {
      var k = koltuk[i];
      if (!k) { if (i <= azami) h += '<div class="gbm-koltuk bos"><div class="gbm-koltuk-no">' + i + '. koltuk · boş</div><p class="gbm-kucuk" style="margin:6px 0 0">Kadrodan bir isim seç; özgeçmişini görüp atarsın.</p>' + (gb ? '<div class="gbm-dugmeler" style="grid-template-columns:1fr"><button type="button" class="btn" data-gbm="ata:' + i + '">Yardımcı seç</button></div>' : '') + '</div>'; continue; }
      var nb = nabiz[k.kad] || {}, sf = sifatBul(k.gorev), yt = (k.yetkiler || []).map(function (x) { return x.yetki; });
      h += '<div class="gbm-koltuk"><div class="gbm-koltuk-no">' + i + '. koltuk</div>' +
        '<div class="gbm-kisi" style="border:0;padding:8px 0 0;min-height:0"><span class="gbm-av ' + nabizSinif(nb.son, nb.pasif) + '">' + esc(basHarfler(nb.ad || k.kad)) + '</span><span class="o"><b>' + esc(nb.ad || k.kad) + '</b>' +
        (k.gorev ? '<small class="g">' + esc(k.gorev) + ' Genel Başkan Yardımcısı</small>' : '<small style="color:var(--warn)">Görev tanımı verilmedi</small>') + '<small>' + esc(once(nb.son)) + ' · son 14 günde ' + (nb.aktif14 || 0) + ' gün oyunda</small></span></div>' +
        (sf ? '<p class="gbm-kucuk" style="margin:8px 0 0">' + esc(sf.tanim) + '</p>' : '') +
        '<div class="gbm-cipler">' + (yt.length ? yt.map(function (x) { return '<span class="gbm-cip a">' + esc(YETKI_AD[x] || x) + '</span>'; }).join('') : '<span class="gbm-cip s">Yetkisi yok: işlem yapamaz</span>') + '</div>' +
        '<div class="gbm-dugmeler"><button type="button" class="btn ikinci" data-gbm="cv:' + esc(k.kad) + '">Özgeçmiş</button>' +
        (gb ? '<button type="button" class="btn" data-gbm="gorev:' + esc(k.kad) + '">Görev ve yetki</button><button type="button" class="btn ikinci" data-gbm="ata:' + i + '">Kişiyi değiştir</button><button type="button" class="btn tehlike" data-gbm="bosalt:' + i + '|' + esc(nb.ad || k.kad) + '">Koltuğu boşalt</button>' : '') + '</div></div>';
    }
    if (gb) h += '<div class="gbm-kutu" style="padding:4px 14px">' + satir('megafon', 'Parti Sözcüsü', 'Parti adına açıklama yapacak isim', 'sozcu') + satir('belge', 'Tüzük ayarları', 'Yardımcı sayısı, il kongresi süreleri', 'eski') + '</div>';
    if ((y.gecmis || []).length) h += '<details class="gbm-kutu"><summary style="cursor:pointer;font-weight:700;font-size:14.5px;min-height:28px">Yetki işlem geçmişi</summary>' + y.gecmis.slice(0, 20).map(function (x) {
      return '<p class="gbm-kucuk" style="margin:8px 0 0">' + esc(gunSaat(x.zaman)) + ' · ' + esc(x.kad || '') + ' · ' + esc(YETKI_AD[x.yetki] || x.yetki || '') + ' · ' + esc(x.islem || '') + '</p>'; }).join('') + '</details>';

    var kok = ciz(baslik, h);
    bagla(kok, async function (kod, d) {
      if (kod === 'cv') return cvAc(d);
      if (kod === 'sozcu') return cagir('partiSozcuModal', pid);
      if (kod === 'eski') return cagir('gbyYetkiEkrani', pid);
      if (kod === 'ata') {
        var sira = +d, donus = derinlik();
        return kadroAc({ baslik: sira + '. koltuk · Yardımcı seç', secim: { etiket: sira + '. yardımcı olarak ata', yap: async function (kisi) {
          if ((y.yardimcilar || []).some(function (x) { return x.kad === kisi.kad && x.sira !== sira; })) { bildir(kisi.ad + ' zaten başka bir koltukta yardımcı.', true); return false; }
          if (koltuk[sira] && !await onayla(sira + '. koltuk', esc((nabiz[koltuk[sira].kad] || {}).ad || koltuk[sira].kad) + ' görevden alınacak, yerine ' + esc(kisi.ad) + ' atanacak. Eski yardımcının görevi ve yetkileri sıfırlanır.', 'Değiştir', true)) return false;
          await rpc('gby_ata', { p_sira: sira, p_kad: kisi.kad });
          bildir(kisi.ad + ' genel başkan yardımcısı oldu. Şimdi görev ve yetki ver.'); S.panel = null; geriDon(donus); return true;
        } } });
      }
      if (kod === 'bosalt') {
        var x = d.split('|');
        if (!await onayla('Koltuğu boşalt', esc(x[1]) + ' genel başkan yardımcılığından alınacak; görevi ve yetkileri biter.', 'Görevden al', true)) return;
        try { await rpc('gby_ata', { p_sira: +x[0], p_kad: null }); bildir('Koltuk boşaltıldı.'); S.panel = null; yenidenCiz(); } catch (err) { bildir(hata(err), true); }
      }
      if (kod === 'gorev') return gorevPenceresi(d, y, nabiz[d] || {});
    });
  }

  // Görev şablonu + yetkiler (tek pencere)
  function gorevPenceresi(kad, y, kisi) {
    var k = (y.yardimcilar || []).filter(function (x) { return x.kad === kad; })[0]; if (!k) return;
    var katalog = y.katalog || [], kodlar = katalog.map(function (x) { return x.kod; });
    var mevcut = {}; (k.yetkiler || []).forEach(function (x) { mevcut[x.yetki] = x; });
    var secili = k.gorev || '', ozel = k.gorev && !sifatBul(k.gorev) ? k.gorev : '';
    var m = modal('<div class="gbm"><h3 style="font-size:19px;font-weight:800;line-height:1.25">' + esc(kisi.ad || kad) + '</h3><p class="alt" style="margin-top:4px">Önce görev tanımını seç, sonra yetkilerini işaretle.</p>' +
      '<div class="gbm-bas" style="margin-top:14px"><h2>1 · Görev tanımı</h2></div><div id="gbmSifatlar"></div>' +
      '<div class="gbm-alan"><label for="gbmOzel">Başka bir görev yaz</label><input id="gbmOzel" maxlength="60" placeholder="Örnek: Gençlik Politikalarından Sorumlu" value="' + esc(ozel) + '"></div>' +
      '<div class="gbm-bas"><h2>2 · Yetkiler</h2></div><div id="gbmYetkiler"></div>' +
      '<div class="gbm-alan" id="gbmLimitAlan" hidden><label for="gbmLimit">Mali işler günlük harcama sınırı (₺, boş: sınırsız)</label><input id="gbmLimit" type="number" inputmode="numeric" min="0" step="1000" value="' + (mevcut.mali && mevcut.mali.gunluk_limit != null ? +mevcut.mali.gunluk_limit : '') + '"></div>' +
      '<div class="hata-metin" id="gbmGHata"></div><button class="btn" id="gbmGKaydet">Kaydet</button><button class="btn ikinci" id="gbmGKapat">Vazgeç</button></div>');
    var isaret = {}; kodlar.forEach(function (c) { isaret[c] = !!mevcut[c]; });
    function ciz2() {
      var sf = sifatBul(secili);
      m.querySelector('#gbmSifatlar').innerHTML = SIFAT.map(function (s) {
        return '<button type="button" class="gbm-sifat' + (secili === s.ad ? ' sec' : '') + '" data-sifat="' + esc(s.ad) + '"><i></i><span><b>' + esc(s.ad) + '</b><small>' + esc(s.tanim) + '</small></span></button>';
      }).join('') + '<button type="button" class="gbm-sifat' + (!secili ? ' sec' : '') + '" data-sifat=""><i></i><span><b>Görev verme</b><small>Yardımcı unvanı kalır, masası açılmaz.</small></span></button>';
      m.querySelector('#gbmYetkiler').innerHTML = katalog.map(function (c) {
        var oto = sf && sf.oto === c.kod;
        return '<label class="gbm-onay"><input type="checkbox" data-yetki="' + esc(c.kod) + '"' + (isaret[c.kod] || oto ? ' checked' : '') + (oto ? ' disabled' : '') + '><span>' + esc(c.ad) + (oto ? ' <span class="gbm-cip a">görevle gelir</span>' : (sf && (sf.oneri || []).indexOf(c.kod) >= 0 ? ' <span class="gbm-cip">önerilir</span>' : '')) + '<small>' + esc(c.aciklama || '') + '</small></span></label>';
      }).join('');
      var mali = m.querySelector('[data-yetki="mali"]'); m.querySelector('#gbmLimitAlan').hidden = !(mali && mali.checked);
    }
    ciz2();
    m.addEventListener('click', function (ev) {
      var b = ev.target.closest('[data-sifat]'); if (!b) return;
      secili = b.getAttribute('data-sifat'); m.querySelector('#gbmOzel').value = '';
      var sf = sifatBul(secili); if (sf) (sf.oneri || []).forEach(function (c) { if (kodlar.indexOf(c) >= 0) isaret[c] = true; });
      ciz2();
    });
    m.addEventListener('change', function (ev) { var c = ev.target.getAttribute && ev.target.getAttribute('data-yetki'); if (c) { isaret[c] = ev.target.checked; if (c === 'mali') m.querySelector('#gbmLimitAlan').hidden = !ev.target.checked; } });
    m.querySelector('#gbmOzel').addEventListener('input', function (ev) { if (ev.target.value.trim()) { secili = '__ozel'; m.querySelectorAll('.gbm-sifat').forEach(function (x) { x.classList.remove('sec'); }); } });
    m.querySelector('#gbmGKapat').onclick = function () { modalKapat(); };
    m.querySelector('#gbmGKaydet').onclick = async function () {
      var b = m.querySelector('#gbmGKaydet'), ht = m.querySelector('#gbmGHata'); b.disabled = true; ht.textContent = '';
      var yeni = secili === '__ozel' ? m.querySelector('#gbmOzel').value.trim() : secili;
      var limit = m.querySelector('#gbmLimit').value === '' ? null : +m.querySelector('#gbmLimit').value;
      try {
        if ((yeni || '') !== (k.gorev || '')) await rpc('gby_gorev_ver', { p_kad: kad, p_gorev: yeni || null });
        // Görev değişince sunucu görevle gelen yetkiyi kendisi düzenler; kalan farkı güncel duruma göre uygula
        var taze = await rpc('parti_yetki_durum', { p_parti: y.parti_id });
        var simdi = {}; (((taze.yardimcilar || []).filter(function (x) { return x.kad === kad; })[0] || {}).yetkiler || []).forEach(function (x) { simdi[x.yetki] = x; });
        var sf = sifatBul(yeni);
        for (var i = 0; i < kodlar.length; i++) {
          var c = kodlar[i], istenen = !!isaret[c] || !!(sf && sf.oto === c);
          if (istenen && !simdi[c]) await rpc('gby_yetki_ver', { p_kad: kad, p_yetki: c, p_gunluk_limit: c === 'mali' ? limit : null });
          else if (istenen && c === 'mali' && simdi[c] && (simdi[c].gunluk_limit == null ? null : +simdi[c].gunluk_limit) !== limit) await rpc('gby_yetki_ver', { p_kad: kad, p_yetki: c, p_gunluk_limit: limit });
          else if (!istenen && simdi[c]) await rpc('gby_yetki_al', { p_kad: kad, p_yetki: c });
        }
        modalKapat(); bildir('Görev ve yetkiler kaydedildi.'); S.panel = null; yenidenCiz();
      } catch (err) { b.disabled = false; ht.textContent = hata(err); }
    };
  }

  /* =====================================================================
     DİSİPLİN MASASI
     ===================================================================== */
  var ASAMA = [['myk', 'Yönetim'], ['savunma', 'Savunma'], ['kurul', 'Kurul'], ['karar', 'Karar'], ['itiraz', 'İtiraz']];
  var ASAMA_SIRA = { myk: 0, myk_ret: 0, savunma: 1, kurul: 2, karar: 3, itiraz: 4, kesin: 5, dustu: 5 };
  function dosyaKart(d) {
    var b = d.ben || {}, sira = ASAMA_SIRA[d.durum] == null ? 0 : ASAMA_SIRA[d.durum], benden = '', sure = '';
    if (b.myk_oyabilir && !b.myk_oy) benden = 'Yönetim kurulu oyun bekleniyor';
    else if (b.kurul_oyabilir && !b.kurul_oy) benden = 'Kurul kararın bekleniyor';
    else if (b.itiraz_oyabilir && !b.itiraz_oy) benden = 'İtiraz oyun bekleniyor';
    else if (b.savunabilir) benden = 'Savunmanı yazman bekleniyor';
    if (d.durum === 'myk' && d.myk_son) sure = 'Oylama ' + kalan(d.myk_son) + ' sonra kapanır · ' + d.myk_evet + ' evet, ' + d.myk_hayir + ' hayır (' + d.myk_n + ' üye)';
    else if (d.durum === 'savunma' && d.savunma_son) sure = 'Savunma süresi: ' + kalan(d.savunma_son) + (d.savunma ? ' · savunma verildi' : '');
    else if (d.durum === 'kurul' && d.karar_son) sure = 'Karar için ' + kalan(d.karar_son) + ' · ' + d.kurul_oy_veren + '/' + d.heyet_n + ' üye oy verdi';
    else if (d.durum === 'karar') sure = 'Karar: ' + (d.sonuc_ad || '') + (d.itiraz_son ? ' · itiraz süresi ' + kalan(d.itiraz_son) : '');
    else if (d.durum === 'itiraz') sure = 'İtirazda · ' + d.itiraz_oy_veren + '/' + d.itiraz_n + ' oy';
    else if (d.durum === 'kesin') sure = 'Kesinleşti: ' + (d.sonuc_ad || '');
    else if (d.durum === 'myk_ret') sure = 'Yönetim kurulu sevk etmedi';
    else if (d.durum === 'dustu') sure = 'Dosya düştü';
    return '<div class="gbm-koltuk"' + (benden ? ' style="border-color:rgba(239,67,73,.5)"' : '') + '><div class="gbm-koltuk-no">Dosya ' + d.id + ' · ' + esc(gunAy(d.bas)) + '</div>' +
      '<div style="font-size:16px;font-weight:800;color:var(--txt);margin-top:5px;line-height:1.3">' + esc(d.hedef_ad || d.hedef) + '</div>' +
      '<p class="gbm-kucuk" style="margin:3px 0 0">' + esc(d.sebep_ad || d.sebep || '') + ' · istenen: ' + esc(d.istem_ad || d.istem || '') + (d.tedbir ? ' · tedbirli' : '') + '</p>' +
      '<div class="gbm-asama">' + ASAMA.map(function (a, i) { return '<span class="' + (i < sira ? 'g' : i === sira ? 's' : '') + '">' + a[1] + '</span>'; }).join('') + '</div>' +
      (sure ? '<p class="gbm-kucuk" style="margin:8px 0 0">' + esc(sure) + '</p>' : '') +
      (benden ? '<div class="gbm-cipler"><span class="gbm-cip k">' + esc(benden) + '</span></div>' : '') +
      '<div class="gbm-dugmeler"><button type="button" class="btn' + (benden ? '' : ' ikinci') + '" data-gbm="dosya:' + d.id + '">' + (benden ? 'Dosyayı aç, oyunu ver' : 'Dosyayı aç') + '</button><button type="button" class="btn ikinci" data-gbm="cv:' + esc(d.hedef) + '">Üyenin özgeçmişi</button></div></div>';
  }
  async function disiplinEkrani() {
    var baslik = 'Disiplin Masası'; bekle(baslik);
    var p, d;
    try { p = await panelAl(); d = await rpc('pdk_panel', { p_parti: p.parti.id }); } catch (err) { return hataEkrani(baslik, err); }
    if (d.zaman) S.fark = new Date(d.zaman).getTime() - Date.now();
    var ben = d.ben || {}, dl = d.dosyalar || [], kr = d.kurallar || {}, pid = p.parti.id;
    var bekleyen = dl.filter(function (x) { var b = x.ben || {}; return (b.myk_oyabilir && !b.myk_oy) || (b.kurul_oyabilir && !b.kurul_oy) || (b.itiraz_oyabilir && !b.itiraz_oy) || b.savunabilir; });
    var acik = dl.filter(function (x) { return ['myk', 'savunma', 'kurul', 'karar', 'itiraz'].indexOf(x.durum) >= 0 && bekleyen.indexOf(x) < 0; });
    var biten = dl.filter(function (x) { return ['kesin', 'myk_ret', 'dustu'].indexOf(x.durum) >= 0; }).slice(0, 8);
    var rolAd = ben.kurul ? 'Disiplin Kurulu ' + (ben.kurul === 'yedek' ? 'yedek üyesi' : 'üyesi') : ben.myk ? 'Merkez Yönetim Kurulu üyesi' : 'Parti üyesi';
    var h = antet(p, baslik, rolAd);
    h += '<div class="gbm-kutu"><div class="gbm-koltuk-no">Dosya nasıl ilerler?</div><div class="gbm-asama" style="margin-top:10px">' + ASAMA.map(function (a) { return '<span class="g">' + a[1] + '</span>'; }).join('') + '</div>' +
      '<p class="gbm-kucuk" style="margin:10px 0 0"><b style="color:var(--txt2)">1 · Yönetim:</b> Merkez Yönetim Kurulu (Genel Başkan ve yardımcıları) ' + (kr.myk_saat || 24) + ' saatte sevk edip etmemeyi oylar. <b style="color:var(--txt2)">2 · Savunma:</b> üyeye ' + (kr.savunma_saat || 48) + ' saat verilir. <b style="color:var(--txt2)">3 · Kurul:</b> seçilmiş Disiplin Kurulu ' + (kr.kurul_saat || 72) + ' saatte karar verir. <b style="color:var(--txt2)">4 · İtiraz:</b> üye ' + (kr.itiraz_saat || 72) + ' saat içinde itiraz edebilir.</p></div>';
    h += bas('Senden beklenen') + (bekleyen.length ? bekleyen.map(dosyaKart).join('') : '<div class="gbm-kutu"><div class="gbm-sat" style="border:0;padding:2px">' + IK.tik + '<span class="o"><b>Bekleyen oyun yok</b><small>Yeni dosya gelince burada ve bildirimlerde görürsün.</small></span></div></div>');
    if (ben.myk) h += '<div class="gbm-kutu" style="padding:4px 14px">' + satir('dosya', 'Yeni dosya başlat', 'Bir üyeyi gerekçe ve kanıtla disipline öner' + (d.kota ? ' · bu hafta kesin ihraç istemi: ' + d.kota.kullanilan + '/' + d.kota.sinir : ''), 'kurul') + '</div>';
    if (acik.length) h += bas('Süren dosyalar') + acik.map(dosyaKart).join('');
    // Kurul kadrosu
    var asil = (d.kurul || []).filter(function (x) { return x.tur === 'asil'; }), yedek = (d.kurul || []).filter(function (x) { return x.tur === 'yedek'; });
    h += bas('Disiplin Kurulu') + '<div class="gbm-kutu">' + (asil.length ? '<div class="gbm-cipler" style="margin:0">' + asil.map(function (x) { return '<span class="gbm-cip a">' + esc(x.ad || x.kad) + (x.atama ? ' · atama' : '') + '</span>'; }).join('') + yedek.map(function (x) { return '<span class="gbm-cip">' + esc(x.ad || x.kad) + ' · yedek</span>'; }).join('') + '</div>'
      : '<p class="gbm-kucuk" style="margin:0">Kurul henüz oluşmadı. Üyeler kurul seçimiyle belirlenir; eksik kalırsa Genel Başkan atama yapabilir.</p>') +
      (ben.ata_bos ? '<p class="gbm-kucuk" style="margin:8px 0 0;color:var(--warn)">' + ben.ata_bos + ' asil üyelik boş: Genel Başkan olarak atama yapabilirsin.</p>' : '') +
      (d.secim && d.secim.durum && d.secim.durum !== 'tamam' ? '<p class="gbm-kucuk" style="margin:8px 0 0">Kurul seçimi sürüyor: ' + (d.secim.durum === 'aday' ? 'adaylık ' + kalan(d.secim.aday_bit) + ' sonra kapanır' : 'oylama ' + kalan(d.secim.oy_bit) + ' sonra biter') + ' · ' + (d.secim.aday_sayisi || 0) + ' aday.</p>' : '') + '</div>';
    h += '<div class="gbm-kutu" style="padding:4px 14px">' + satir('terazi', 'Kurul ekranının tamamı', 'Seçim, adaylık, atama, bütün dosya işlemleri', 'kurul') + satir('belge', 'Parti tüzüğü', 'Disiplin hükümleri', 'tuzuk') + '</div>';
    if (biten.length) h += bas('Sonuçlanan dosyalar') + biten.map(dosyaKart).join('');
    bagla(ciz(baslik, h), function (k, v) {
      if (k === 'dosya' || k === 'kurul') return ekranGit('partiDisiplinEkrani', pid);
      return tikla(k, v);
    });
  }

  /* =====================================================================
     PARTİ TÜZÜĞÜ — kurumsal belge görünümü, madde dizini, hazır şablonlar
     ===================================================================== */
  function maddeler(metin) {
    var t = String(metin || '').replace(/\r\n/g, '\n').trim(); if (!t) return [];
    var re = /^(?:\s*)((?:MADDE|Madde|madde)\s*\d+[^\n]{0,80}|(?:BÖLÜM|Bölüm)\s*[\dIVX]+[^\n]{0,80}|\d{1,2}[.)-]\s+[^\n]{2,80})$/gm, m, ix = [];
    while ((m = re.exec(t))) ix.push({ i: m.index, b: m[1].trim(), son: m.index + m[0].length });
    if (ix.length < 2) return [{ b: '', m: t }];
    var out = []; if (ix[0].i > 0 && t.slice(0, ix[0].i).trim()) out.push({ b: 'Başlangıç', m: t.slice(0, ix[0].i).trim() });
    ix.forEach(function (x, k) { out.push({ b: x.b, m: t.slice(x.son, k + 1 < ix.length ? ix[k + 1].i : t.length).trim() }); });
    return out;
  }
  function sablon(tur, pa, az) {
    var ad = (pa && pa.ad) || 'Partimiz', k = (pa && pa.kisa) || 'Parti';
    var ortak = [
      ['Madde 1 – Ad ve amaç', ad + ' (' + k + '), üyelerinin ortak siyasi görüşünü seçimler yoluyla iktidara taşımak için kurulmuştur.'],
      ['Madde 2 – Üyelik', 'Partiye katılan her oyuncu üyedir. Üye; parti içi seçimlerde oy kullanır, aday olur, parti organlarında görev alır. Üye, parti kararlarına ve birbirine saygı gösterir.'],
      ['Madde 3 – Genel Başkan', 'Genel Başkan, üyelerin oyuyla kurultayda seçilir. Partiyi temsil eder, Merkez Yönetim Kurulu’na başkanlık eder, yardımcılarını atar ve görevlendirir.'],
      ['Madde 4 – Genel Başkan Yardımcıları', 'En çok ' + (az || 6) + ' Genel Başkan Yardımcısı atanır. Her yardımcının görev alanı ve yetkisi Genel Başkanca yazılı olarak belirlenir; yetki verilmeden parti adına işlem yapılamaz.'],
      ['Madde 5 – Adayların belirlenmesi', 'Milletvekili ve belediye başkan adayları, partinin ilan ettiği yöntemle (ön seçim ya da merkez ataması) belirlenir. Aday belirlenirken oyundaki aktiflik, partiye bağlılık ve geçmiş görevler gözetilir.'],
      ['Madde 6 – Disiplin', 'Disiplin dosyası Merkez Yönetim Kurulu’nun sevkiyle açılır; üyenin savunması alınmadan karar verilemez. Kararı üyelerin seçtiği Disiplin Kurulu verir; üyenin itiraz hakkı saklıdır.']];
    var genis = [
      ['Madde 7 – İl teşkilatı', 'İl başkanları tüzük ayarlarında belirtilen yöntemle göreve gelir. İl başkanı ilinde partiyi temsil eder, il yönetim kurulunu oluşturur ve genel merkeze karşı sorumludur.'],
      ['Madde 8 – Parti içi iletişim', 'Resmî duyurular parti duyuru kanalından yapılır. Parti adına açıklamayı Genel Başkan, yetkilendirdiği yardımcı ve Parti Sözcüsü yapar.'],
      ['Madde 9 – Mali işler', 'Parti kasası üyelerin emeğidir. Kasadan yapılan her harcama kasa defterine yazılır ve üyelerce görülebilir.'],
      ['Madde 10 – Tüzük değişikliği', 'Tüzük, Genel Başkanın teklifi ve üyelerin oylamasıyla değişir. Son 3 günde oyuna girmiş üyelerin yarısından fazlası Evet derse yeni tüzük yürürlüğe girer.']];
    var l = tur === 'kisa' ? ortak.slice(0, 4) : tur === 'genis' ? ortak.concat(genis) : ortak.concat(genis.slice(3));
    if (tur === 'kisa') l.push(['Madde 5 – Tüzük değişikliği', genis[3][1]]);
    return l.map(function (x) { return x[0] + '\n' + x[1]; }).join('\n\n');
  }
  async function tuzukEkrani(pid) {
    var baslik = 'Parti Tüzüğü'; bekle(baslik);
    var t, y = null;
    try { t = await rpc('parti_tuzuk', { p_parti: pid }); } catch (err) { return hataEkrani(baslik, err); }
    try { y = await rpc('parti_yetki_durum', { p_parti: pid }); } catch (_) {}
    var pa = t.parti || {}, a = t.aktif, ay = (y && y.tuzuk) || null, md = maddeler(t.mevcut), h = '';
    h += '<div class="gbm-kapak"><small>' + esc(pa.ad || pa.kisa || '') + '</small><h3>Parti Tüzüğü</h3><p>' + (t.mevcut ? 'Üyelerin oyuyla kabul edildi · ' + esc(gunAyYil(t.mevcut_at)) : 'Henüz kabul edilmiş bir tüzük yok') + '</p></div>';
    if (a) {
      var kat = a.uye_sayisi ? Math.round(a.katilim / a.uye_sayisi * 100) : 0;
      h += '<div class="gbm-kutu" style="border-color:rgba(216,180,106,.45)"><div class="gbm-koltuk-no">Üye oylaması sürüyor</div><div style="font-size:16px;font-weight:800;color:var(--txt);margin-top:5px;line-height:1.3">' + esc(a.baslik) + '</div>' +
        '<p class="gbm-kucuk" style="margin:4px 0 0">' + kalan(a.bit) + ' sonra kapanır · ' + a.katilim + '/' + a.uye_sayisi + ' aktif üye oy verdi (%' + kat + ')' + (a.gerekli ? ' · kabul için en az ' + a.gerekli + ' Evet gerekiyor' : '') + '</p><div class="gbm-cubuk"><i style="width:' + kat + '%"></i></div>' +
        '<details style="margin-top:10px"><summary style="cursor:pointer;font-weight:700;font-size:14.5px;min-height:28px">Teklif metnini oku</summary><div style="margin-top:8px">' + maddeler(a.metin).map(function (x) { return '<div class="gbm-madde">' + (x.b ? '<h4>' + esc(x.b) + '</h4>' : '') + '<p>' + esc(x.m) + '</p></div>'; }).join('') + '</div></details>' +
        (a.uygun ? '<div class="gbm-dugmeler"><button type="button" class="btn' + (a.benim_oy === 'evet' ? '' : ' ikinci') + '" data-gbm="oy:evet">Evet' + (a.benim_oy === 'evet' ? ' ✓' : '') + '</button><button type="button" class="btn ' + (a.benim_oy === 'hayir' ? 'tehlike' : 'ikinci') + '" data-gbm="oy:hayir">Hayır' + (a.benim_oy === 'hayir' ? ' ✓' : '') + '</button></div>'
          : '<p class="gbm-kucuk" style="margin:8px 0 0">' + (t.uyeyim ? 'Bu teklif açıldıktan sonra partiye katıldığın için bu oylamada oy hakkın yok.' : 'Oy yalnız parti üyelerine açık.') + '</p>') + '</div>';
    }
    if (ay) h += bas('Tüzüğün işleyen hükümleri') + '<div class="gbm-kutu"><div class="gbm-sayilar">' + sayiKaro(say(ay.gby_azami), 'en çok genel başkan yardımcısı') + sayiKaro(say(ay.il_baskan_donem_gun) + ' gün', 'seçilmiş il başkanının görev süresi') +
      sayiKaro(say(ay.il_kongre_aday_saat) + ' + ' + say(ay.il_kongre_oy_saat) + ' sa', 'il kongresi: adaylık + oylama') + sayiKaro(say(ay.il_yk_azami), 'il yönetim kurulu üye sınırı') + '</div>' +
      '<p class="gbm-kucuk" style="margin:10px 0 0">Bu sayılar oyunda doğrudan uygulanır.' + (t.gb_mi ? '' : ' Genel Başkan değiştirebilir.') + '</p>' + (t.gb_mi ? '<button type="button" class="btn ikinci" data-gbm="ayar">Hükümleri değiştir</button>' : '') + '</div>';
    h += bas('Yürürlükteki metin');
    if (md.length) {
      if (md.length > 2) h += '<div class="gbm-dizin">' + md.map(function (x, i) { return '<button type="button" data-gbm="git:' + i + '">' + esc((x.b || 'Metin').split(/[–—:-]/)[0].trim().slice(0, 22)) + '</button>'; }).join('') + '</div>';
      h += '<div class="gbm-kutu">' + md.map(function (x, i) { return '<div class="gbm-madde" id="gbmMadde' + i + '">' + (x.b ? '<h4>' + esc(x.b) + '</h4>' : '') + '<p>' + esc(x.m) + '</p></div>'; }).join('') + '</div>';
    } else h += '<div class="gbm-kutu"><p class="gbm-not" style="margin:0">Partinin yazılı tüzüğü yok. ' + (t.gb_mi ? 'Aşağıdaki hazır şablonlardan biriyle başlayıp üyelerin oyuna sunabilirsin.' : 'Tüzüğü Genel Başkan hazırlar ve üyelerin oyuna sunar.') + '</p></div>';
    if (t.gb_mi && !a) h += bas('Yeni tüzük hazırla') + '<div class="gbm-kutu" style="padding:4px 14px">' +
      satir('belge', 'Kısa tüzük', '5 madde: ad, üyelik, genel başkan, yardımcılar, değişiklik', 'taslak:kisa') +
      satir('belge', 'Standart tüzük', '7 madde: adaylık ve disiplin dahil', 'taslak:orta') +
      satir('belge', 'Kapsamlı tüzük', '10 madde: teşkilat, iletişim, mali işler dahil', 'taslak:genis') +
      (t.mevcut ? satir('dosya', 'Yürürlükteki metni düzenle', 'Mevcut tüzüğü açıp değiştir', 'taslak:mevcut') : '') +
      satir('dosya', 'Boş sayfadan yaz', 'Kendi metnin', 'taslak:bos') + '</div>' +
      '<p class="gbm-kucuk" style="margin:0 2px">Taslak üzerinde istediğin değişikliği yaparsın. Oylama 24 saat sürer; son 3 günde oyuna girmiş üyelerin yarısından fazlası Evet derse yürürlüğe girer.</p>';
    if (t.gb_mi && a) h += '<p class="gbm-kucuk" style="margin:0 2px 12px">Süren oylama bitmeden yeni teklif sunulamaz.</p>';
    h += bas('Geçmiş oylamalar') + '<div class="gbm-kutu">' + ((t.gecmis || []).length ? t.gecmis.map(function (x) {
      var top = (x.evet || 0) + (x.hayir || 0), ev = top ? Math.round(x.evet / top * 100) : 0;
      return '<div class="gbm-madde"><div style="display:flex;justify-content:space-between;gap:8px;align-items:flex-start"><b style="font-size:14.5px;color:var(--txt);line-height:1.35">' + esc(x.baslik) + '</b><span class="gbm-cip ' + (x.durum === 'kabul' ? 'y' : 'k') + '">' + (x.durum === 'kabul' ? 'Kabul' : 'Ret') + '</span></div>' +
        '<div class="gbm-cubuk"><i style="width:' + ev + '%"></i><i style="width:' + (top ? 100 - ev : 0) + '%"></i></div><p class="gbm-kucuk" style="margin:6px 0 0">' + x.evet + ' evet · ' + x.hayir + ' hayır · ' + esc(gunAyYil(x.sonuc_at)) + '</p></div>';
    }).join('') : '<p class="gbm-kucuk" style="margin:0">Henüz sonuçlanmış tüzük oylaması yok.</p>') + '</div>';

    var kok = ciz(baslik, h);
    bagla(kok, async function (k, v) {
      if (k === 'git') { var el = kok.querySelector('#gbmMadde' + v); if (el) el.scrollIntoView({ behavior: 'smooth', block: 'start' }); return; }
      if (k === 'oy') { try { await rpc('parti_tuzuk_oyla', { p_teklif: a.id, p_oy: v }); bildir('Oyun kaydedildi.'); yenidenCiz(); } catch (err) { bildir(hata(err), true); } return; }
      if (k === 'ayar') return cagir('gbyYetkiEkrani', pid);
      if (k === 'taslak') {
        var metin = v === 'bos' ? '' : v === 'mevcut' ? (t.mevcut || '') : sablon(v, pa, ay && ay.gby_azami);
        var m = modal('<h3 style="font-size:19px;font-weight:800">Tüzüğü oylamaya sun</h3><p class="alt">Metni düzenle. Başlıkları “Madde 1 – …” biçiminde yazarsan tüzük sayfasında madde madde ve dizinle görünür.</p>' +
          '<div class="alan"><label>Başlık</label><input id="gbmTBas" maxlength="100" value="' + esc((pa.ad || 'Parti') + ' Tüzüğü') + '"></div>' +
          '<div class="alan"><label>Tüzük metni (en çok 50.000 karakter)</label><textarea class="alanmetin" id="gbmTMetin" maxlength="50000" style="min-height:260px;font-size:16px;line-height:1.5">' + esc(metin) + '</textarea></div>' +
          '<div class="hata-metin" id="gbmTHata"></div><button class="btn" id="gbmTGonder">24 saatlik üye oylamasını başlat</button><button class="btn ikinci" id="gbmTKapat">Vazgeç</button>');
        m.querySelector('#gbmTKapat').onclick = function () { modalKapat(); };
        m.querySelector('#gbmTGonder').onclick = async function () {
          var b = m.querySelector('#gbmTGonder'); b.disabled = true;
          try { await rpc('parti_tuzuk_teklif', { p_baslik: m.querySelector('#gbmTBas').value, p_metin: m.querySelector('#gbmTMetin').value }); modalKapat(); bildir('Tüzük üyelerin oyuna sunuldu.'); S.panel = null; yenidenCiz(); }
          catch (err) { b.disabled = false; m.querySelector('#gbmTHata').textContent = hata(err); }
        };
      }
    });
  }

  /* =====================================================================
     PARTİM SAYFASI: Makam kapısı + yönetim düğmelerinin Makam'a taşınması
     ===================================================================== */
  function partimDuzenle(id) {
    var kok = ic(), pr = profil(); if (!kok || !pr.parti || +pr.parti.id !== +id || kok.querySelector('.gbm-kapi')) return;
    css();
    var gb = !!(pr.gb || pr.gb_vekaleten), gby = !!pr.gby;
    var p = S.panel && S.panel.parti && +S.panel.parti.id === +id ? S.panel : null, ro = p ? rolOzet(p) : null;
    var gorevli = ro ? ro.gorevli : (gb || gby);
    var ad = ro ? makamAdi(ro) : gb ? 'Genel Başkanlık Makamı' : gby ? 'Genel Başkan Yardımcılığı' : 'Parti görevlerim';
    var is = p ? (p.isler || []).length : 0;
    var b = document.createElement('button'); b.type = 'button'; b.className = 'gbm-kapi ps-sabit';
    b.innerHTML = IK.makam + '<span class="o"><b>' + esc(gorevli ? ad : 'Parti görevleri ve tüzük') + '</b><small>' +
      esc(gorevli ? (gb ? 'Adaylar, kadro, yardımcılar, teşkilat, disiplin: hepsi tek masada' : 'Görev masan, bekleyen işlerin, seçim takvimi') : 'Makamlar, Disiplin Kurulu, parti tüzüğü') + '</small></span>' + (is ? '<em>' + is + '</em>' : '') + IK.ok;
    b.onclick = function () { ac(makamEkrani); };
    var hedef = kok.querySelector('.ps-bar') || kok.firstElementChild;
    if (hedef) hedef.insertAdjacentElement(hedef.classList.contains('ps-bar') ? 'beforebegin' : 'afterend', b); else kok.appendChild(b);
    // Genel Başkanın dağınık yönetim düğmeleri artık Makam'da: sayfada tek kapı kalsın
    if (gb) {
      var kimlik = kok.querySelector('.kart.vit-gb'); if (kimlik) kimlik.style.display = 'none';
      kok.querySelectorAll('.kart > button.btn').forEach(function (x) {
        var o = x.getAttribute('onclick') || '';
        if (/^(gbyModal|gbyGorevModal|partiAdModal|ucretModal|makamIstifa\('gb'|partiSozcuModal|adlYargicOnerModal)/.test(o) && !x.closest('#kasaKart')) x.style.display = 'none';
      });
    }
    // Sözcü kartındaki uzun açıklama katlanır (bilgi kaybolmaz, sayfa kısalır)
    kok.querySelectorAll(':scope > .kart').forEach(function (k) {
      var h3 = k.querySelector(':scope > h3'), ac2 = k.querySelector(':scope > p.alt');
      if (!h3 || !ac2 || h3.textContent.trim() !== 'Parti Sözcüsü' || k.querySelector('details')) return;
      var d = document.createElement('details'); d.style.marginTop = '8px';
      d.innerHTML = '<summary style="cursor:pointer;font-weight:700;font-size:14px;min-height:28px;color:var(--txt2)">Sözcünün görevi nedir?</summary>';
      ac2.parentNode.insertBefore(d, ac2); d.appendChild(ac2);
    });
    // İlk açılışta rol bilgisi yoksa arka planda al, kapıyı güncelle
    if (!p) panelAl().then(function (yeni) {
      if (!b.isConnected || !yeni || !yeni.parti) return;
      var r2 = rolOzet(yeni), n = (yeni.isler || []).length;
      b.querySelector('.o b').textContent = r2.gorevli ? makamAdi(r2) : 'Parti görevleri ve tüzük';
      if (n && !b.querySelector('em')) b.querySelector('.o').insertAdjacentHTML('afterend', '<em>' + n + '</em>');
    }).catch(function () {});
  }

  /* ---------- kurulum ---------- */
  function sar() {
    // Tüzük ekranı
    if (typeof window.partiTuzukEkrani === 'function' && !window.partiTuzukEkrani._gbm) {
      var eskiT = window.partiTuzukEkrani;
      var yeniT = function (pid) { return S.var === false ? eskiT.apply(this, arguments) : tuzukEkrani(pid); };
      yeniT._gbm = true; yeniT._eski = eskiT; window.partiTuzukEkrani = yeniT; try { partiTuzukEkrani = yeniT; } catch (_) {}
    }
    // Partim sayfası
    if (typeof window.partiDetay === 'function' && !window.partiDetay._gbm) {
      var eski = window.partiDetay;
      var yeni = async function (id) {
        var r = await eski.apply(this, arguments);
        try { var pr = profil(); if (pr.parti && +pr.parti.id === +id) { if (S.var == null) await yokla(); if (S.var) partimDuzenle(id); } } catch (_) {}
        return r;
      };
      Object.keys(eski).forEach(function (k) { yeni[k] = eski[k]; });
      yeni._gbm = true; window.partiDetay = yeni; try { partiDetay = yeni; } catch (_) {}
    }
  }
  // Sunucuda gbm_panel var mı? (eski sunucuda hiçbir şey gösterme)
  async function yokla() {
    if (S.var != null) return S.var;
    try {
      if (!profil().kad) return null;
      await panelAl(true); S.var = true;
      try { document.documentElement.classList.add('gbm-var'); css(); } catch (_) {}
      return true;
    } catch (err) { var m = String((err && err.message) || ''); if (/gbm_panel|schema cache|PGRST202|404/i.test(m)) S.var = false; return S.var; }
  }
  // 22.12.2026 (#3275): çizim sırasında hata olursa ekran "Yükleniyor"da kalmaz, oyuncuya söylenir.
  function korumali(f, baslik) {
    return async function () {
      try { return await f.apply(null, arguments); }
      catch (err) { try { console.warn('[makam]', err); } catch (_) {} hataEkrani(baslik, 'Bu ekran açılamadı. Geri dönüp yeniden dene; sürerse Yönetime Yaz’dan bildir.'); }
    };
  }
  makamEkrani = korumali(makamEkrani, 'Makam'); masaEkrani = korumali(masaEkrani, 'Görev Masası');
  kurmayEkrani = korumali(kurmayEkrani, 'Kurmay Heyeti'); disiplinEkrani = korumali(disiplinEkrani, 'Disiplin Masası');
  window.gbmAc = function () { ac(makamEkrani); };
  window.gbmMasaAc = function (kod) { panelAl().then(function () { masaAc(kod); }).catch(function (e) { bildir(hata(e), true); }); };
  window.gbmKadroAc = kadroAc;
  window.gbmCvAc = cvAc;
  window.gbmCvKat = cvKat;
  window.gbmKurmayAc = function () { ac(kurmayEkrani); };
  window.gbmDisiplinAc = function () { ac(disiplinEkrani); };
  window.gbmVarMi = function () { if (S.var == null) yokla().catch(function () {}); return S.var === true; };
  window.gbmYokla = yokla;
  window.SO_GBM = { maddeler: maddeler, sablon: sablon, once: once, kalan: kalan, durum: S };

  function kur() { sar(); [1500, 6000, 20000, 60000].forEach(function (ms) { setTimeout(function () { if (S.var == null) yokla().catch(function () {}); }, ms); }); }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', kur); else kur();
})();
