/* =====================================================================
   MAKAM ODALARI (mo-) — 22.12.2026
   İstek (Ercan): "Belediye başkanlarına şehrin ekonomisine etki edecek yeni hizmetler, faaliyetler ekle; olumlu ve olumsuz
   etkileri olsun; yepyeni menüler hazırla, kullanışlı olsun. Milletvekillerine makam odası gibi menü hazırla: çalışma
   masaları, diğer vekillerle görüşebilme, halk buluşmalarını koordine edebilme… geniş imkânlar yarat."
   Sunucu: sql/zz_20261222_sehir_ekonomi.sql (sehir_eko_*, mv_sehir_talep_*) ve sql/zz_20261222_mv_makam.sql (mv_makam, mv_not_*).
   Yetki her zaman sunucuda doğrulanır; buradaki düğmeler yalnız yol gösterir.
   Ekranlar:  belMakamAc()          — Belediye Başkanlığı Makamı: masandaki işler + bütün belediye masaları tek yerde
              sehirEkoAc(sekme)     — Şehir Ekonomi Masası: özet, politikalar, faaliyetler, vekil talepleri, geçmiş
              sehirEkoVitrinAc(il)  — Şehir ekonomisi (herkes): ildeki kararlar, etkiler, fırsat illeri, vekil talepleri
              mvMakamAc()           — Milletvekili Makam Odası: masandaki işler, çalışma masaları, ajanda
              mvMasaAc(kod)         — yasama, denetim, bolge, saha, kulis, defter
   Kural: işlemden sonra ekranı tazele() ile yenile (yenidenCiz kesintisiz_ekran.js yüzünden 4 sn gecikir).
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_MAKAM_ODALARI_V1) return;
  window.SO_MAKAM_ODALARI_V1 = true;

  /* ---------- küçük yardımcılar ---------- */
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hata = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var rpc = function (ad, a) { return API.rpc(ad, a || {}); };
  var g = function (ad) { return typeof window[ad] === 'function' ? window[ad] : null; };
  var ac = function (fn) { if (typeof ekranAc === 'function') ekranAc(fn); else fn(); };
  var bildir = function (m, h) { try { toast(m, h); } catch (_) {} };
  var ic = function () { return document.getElementById('icerik'); };
  var profil = function () { try { return (typeof D !== 'undefined' && D && D.durum && D.durum.profil) || {}; } catch (_) { return {}; } };
  var makamVar = function (tur) { return (profil().makamlar || []).some(function (m) { return m.tur === tur; }); };
  var tazele = function () { try { var f = D.yigin[D.yigin.length - 1]; if (f) return f(); } catch (_) {} try { yenidenCiz(); } catch (_) {} };
  var S = { fark: 0, ekoSekme: 'ozet', vitrinIl: null, vekiller: [], kulisAra: '' };
  var saatAyar = function (z) { if (z) S.fark = new Date(z).getTime() - Date.now(); };
  var simdiMs = function () { return Date.now() + S.fark; };
  var TZ = 'Europe/Istanbul';
  var gunSaat = function (t) { try { return new Date(t).toLocaleString('tr-TR', { timeZone: TZ, day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var saat = function (t) { try { return new Date(t).toLocaleTimeString('tr-TR', { timeZone: TZ, hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var gunNo = function (t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: TZ, day: 'numeric' }); } catch (_) { return ''; } };
  var ayKisa = function (t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: TZ, month: 'short' }).replace('.', ''); } catch (_) { return ''; } };
  var gunAnahtar = function (t) { try { return new Date(t).toLocaleDateString('en-CA', { timeZone: TZ }); } catch (_) { return ''; } };
  var kalan = function (t) {
    var d = new Date(t).getTime() - simdiMs(); if (d <= 0) return 'şimdi';
    var dk = Math.floor(d / 60000), sa = Math.floor(dk / 60), gn = Math.floor(sa / 24);
    if (gn >= 1) return gn + ' gün' + (sa - gn * 24 ? ' ' + (sa - gn * 24) + ' saat' : '');
    if (sa >= 1) return sa + ' saat' + (dk - sa * 60 ? ' ' + (dk - sa * 60) + ' dk' : '');
    return Math.max(1, dk) + ' dk';
  };
  var once = function (t) {
    if (!t) return 'hiç girmedi';
    var dk = Math.floor(Math.max(0, simdiMs() - new Date(t).getTime()) / 60000);
    if (dk < 10) return 'şu an oyunda';
    if (dk < 60) return dk + ' dk önce';
    var sa = Math.floor(dk / 60); if (sa < 24) return sa + ' saat önce';
    var gn = Math.floor(sa / 24); return gn === 1 ? 'dün' : gn + ' gün önce';
  };
  var nabiz = function (t) { if (!t) return 'k'; var sa = (simdiMs() - new Date(t).getTime()) / 3600000; return sa < 24 ? 'y' : sa < 72 ? 's' : 'k'; };
  var sayi = function (n, h) { return Number(n || 0).toLocaleString('tr-TR', { maximumFractionDigits: h == null ? 0 : h, minimumFractionDigits: 0 }); };
  // Kamu kasaları milyar ₺ tutulur
  var kasa = function (v) {
    var n = Number(v) || 0, a = Math.abs(n);
    if (a >= 1) return sayi(n, 2) + ' milyar ₺';
    if (a >= 0.001) return sayi(n * 1000, 1) + ' milyon ₺';
    if (a === 0) return '0 ₺';
    return sayi(n * 1e6, 0) + ' bin ₺';
  };
  var yuzde = function (v) { var n = Number(v) || 0; return (n > 0 ? '+' : n < 0 ? '−' : '') + '%' + sayi(Math.abs(n) * 100, 1); };
  var isaretli = function (v, h) { var n = Number(v) || 0; return (n > 0 ? '+' : n < 0 ? '−' : '') + sayi(Math.abs(n), h == null ? 2 : h); };
  var basHarfler = function (ad) { var p = String(ad || '?').trim().split(/\s+/); return ((p[0] || '?').charAt(0) + (p.length > 1 ? p[p.length - 1].charAt(0) : '')).toLocaleUpperCase('tr-TR'); };

  /* ---------- çizgi ikonlar ---------- */
  var I = function (d) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + d + '</svg>'; };
  var IK = {
    belediye: I('<path d="M3 21h18M5 21V8l7-4 7 4v13"/><path d="M9 21v-5h6v5M9 11h.01M12 11h.01M15 11h.01"/>'),
    grafik: I('<path d="M4 20V4M4 20h16"/><path d="m7 15 4-4 3 3 5-6"/>'),
    kasa: I('<rect x="3" y="6" width="18" height="13" rx="2.5"/><path d="M3 10h18"/><circle cx="16.5" cy="14.5" r="1.3"/>'),
    bina: I('<path d="M4 21V9l8-5 8 5v12"/><path d="M9 21v-6h6v6M4 21h16"/>'),
    karne: I('<rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8M8 12h8M8 16h5"/>'),
    kriz: I('<path d="M12 3 2.5 20h19z"/><path d="M12 10v4.5M12 17.3v.2"/>'),
    banka: I('<path d="M3 9 12 4l9 5"/><path d="M5 10v7M10 10v7M14 10v7M19 10v7M3 20h18"/>'),
    defter: I('<path d="M6 3h11a1 1 0 0 1 1 1v16l-3-2-3 2-3-2-3 2V4a1 1 0 0 1 1-1z"/><path d="M9 8h6M9 12h6"/>'),
    vergi: I('<circle cx="8" cy="8" r="2.5"/><circle cx="16" cy="16" r="2.5"/><path d="m6 18 12-12"/>'),
    ruhsat: I('<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4"/><path d="m9.500 14 2 2 3.500-4"/>'),
    ihale: I('<path d="m5 13 6-6 3 3-6 6z"/><path d="m13 5 2-2 6 6-2 2M4 21h9"/>'),
    zarf: I('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/>'),
    takvim: I('<rect x="3.500" y="5" width="17" height="15" rx="2.500"/><path d="M8 3v4M16 3v4M3.500 10h17"/>'),
    kisi: I('<circle cx="12" cy="8" r="4"/><path d="M4 21c1.300-4 4.300-6 8-6s6.700 2 8 6"/>'),
    kisiler: I('<circle cx="8" cy="8" r="3"/><circle cx="17" cy="9" r="2.500"/><path d="M2 20c.600-3.300 3-5 6-5s5.400 1.700 6 5"/><path d="M15.500 14.600c2.900-.200 5.300 1.300 6 4.400"/>'),
    kanun: I('<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4M10 12h6M10 16h6"/>'),
    soru: I('<circle cx="12" cy="12" r="9"/><path d="M9.500 9.500a2.500 2.500 0 1 1 3.600 2.200c-.700.400-1.100 1-1.100 1.800M12 17v.200"/>'),
    harita: I('<path d="M12 21s-6.500-5.600-6.500-11a6.500 6.500 0 0 1 13 0c0 5.400-6.500 11-6.500 11z"/><circle cx="12" cy="10" r="2.300"/>'),
    megafon: I('<path d="M4 10v4h3l7 4V6l-7 4z"/><path d="M17.500 9a4 4 0 0 1 0 6M7 14v4"/>'),
    oy: I('<path d="M4 13h16v7H4z"/><path d="m9 13 3-8 3 8"/><path d="M9.500 9.500h5"/>'),
    salon: I('<path d="M2 18a10 10 0 0 1 20 0"/><path d="M6 18a6 6 0 0 1 12 0"/><circle cx="12" cy="8" r="1.400"/><path d="M2 21h20"/>'),
    imza: I('<path d="M3 17c3-6 5-9 6-9s0 7 2 7 2-4 3-4 1 3 3 3h4"/><path d="M3 21h18"/>'),
    ok: I('<path d="m9 5 7 7-7 7"/>'),
    arti: I('<path d="M12 5v14M5 12h14"/>'),
    eksi: I('<path d="M5 12h14"/>'),
    tik: I('<path d="m5 12.500 4.500 4.500L19 7.500"/>'),
    cop: I('<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>'),
    el: I('<path d="m3 12 4-4 4 2 3-3 4 1 3 4-6 6-3-2-3 2z"/><path d="m11 10 3 3"/>'),
    yildiz: I('<path d="m12 3 2.700 5.600 6.100.800-4.500 4.300 1.100 6.100L12 16.900l-5.400 2.900 1.100-6.100L3.200 9.400l6.100-.800z"/>'),
    fabrika: I('<path d="M3 21V10l6 4v-4l6 4V5h4v16z"/><path d="M3 21h18"/>'),
    magaza: I('<path d="M4 9h16l-1 11H5z"/><path d="M8 9V7a4 4 0 0 1 8 0v2"/>')
  };

  /* ---------- görünüm ---------- */
  function css() {
    if (document.getElementById('moCss')) return;
    var s = document.createElement('style'); s.id = 'moCss';
    s.textContent = [
      '.mo{--altin:#D8B46A;--altin2:#F1DDA8;display:block}',
      '.mo *{box-sizing:border-box}',
      '.mo-antet{position:relative;overflow:hidden;border-radius:18px;padding:16px 16px 14px;margin:0 0 12px;background:linear-gradient(160deg,#1b2236 0%,#10141f 70%);border:1px solid rgba(216,180,106,.28)}',
      '.mo-antet::before{content:"";position:absolute;left:0;top:0;bottom:0;width:5px;background:var(--mo-renk,var(--altin))}',
      '.mo-antet::after{content:"";position:absolute;right:-46px;top:-46px;width:150px;height:150px;border-radius:50%;border:1px solid rgba(216,180,106,.16);box-shadow:0 0 0 14px rgba(216,180,106,.05),0 0 0 30px rgba(216,180,106,.03)}',
      '.mo-antet small{display:block;font-size:11px;letter-spacing:.14em;font-weight:700;color:var(--altin);text-transform:uppercase;line-height:1.35;position:relative;z-index:1}',
      '.mo-antet h2{font-size:20px;line-height:1.2;font-weight:800;color:#fff;margin:2px 0 0;font-family:"Kurul Display",inherit;position:relative;z-index:1}',
      '.mo-cizgi{height:1px;margin:12px 0 10px;background:linear-gradient(90deg,rgba(216,180,106,.55),rgba(216,180,106,0))}',
      '.mo-antet-alt{display:flex;align-items:flex-end;justify-content:space-between;gap:10px;position:relative;z-index:1}',
      '.mo-antet-alt strong{display:block;font-size:16px;color:var(--txt);line-height:1.3}',
      '.mo-antet-alt span{display:block;font-size:13.5px;color:var(--txt2);margin-top:1px;line-height:1.35}',
      '.mo-antet-sag{text-align:right;font-size:12.5px;color:var(--mut);line-height:1.4;flex:0 0 auto}',
      '.mo-antet-sag b{display:block;font-size:18px;color:var(--altin2);font-variant-numeric:tabular-nums}',
      '.mo-bas{display:flex;align-items:center;justify-content:space-between;gap:8px;margin:18px 2px 8px}',
      '.mo-bas h3{font-size:12.5px;letter-spacing:.12em;text-transform:uppercase;color:var(--altin);font-weight:800;margin:0;line-height:1.4}',
      '.mo-bas button{font-size:13.5px;color:var(--ink2);font-weight:700;min-height:32px;padding:0 4px;white-space:nowrap;flex:0 0 auto}',
      '.mo-kutu{background:var(--panel);border-radius:16px;padding:14px;margin:0 0 12px;border:1px solid var(--line)}',
      '.mo-kutu.sik{padding:4px 14px}',
      '.mo-not{font-size:14px;line-height:1.5;color:var(--txt2);margin:0}',
      '.mo-kucuk{font-size:12.5px;line-height:1.45;color:var(--mut);margin:6px 0 0}',
      '.mo-sayilar{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}',
      '.mo-sayi{background:var(--panel2);border-radius:12px;padding:11px 12px;min-width:0}',
      '.mo-sayi b{display:block;font-size:20px;line-height:1.15;font-weight:800;color:var(--txt);font-variant-numeric:tabular-nums;overflow-wrap:anywhere}',
      '.mo-sayi span{display:block;font-size:12.5px;color:var(--mut);margin-top:4px;line-height:1.3}',
      '.mo-yes{color:var(--good)!important}.mo-sar{color:var(--warn)!important}.mo-kir{color:var(--al2)!important}',
      '.mo-sat{display:flex;align-items:center;gap:11px;width:100%;text-align:left;padding:11px 2px;border-bottom:1px solid var(--line);min-height:52px;color:inherit}',
      '.mo-sat:last-child{border-bottom:0}',
      '.mo-sat>svg:first-child{flex:0 0 36px;width:36px;height:36px;padding:8px;border-radius:10px;background:var(--panel2);color:var(--ink2)}',
      '.mo-sat .o{flex:1;min-width:0}',
      '.mo-sat .o b{display:block;font-size:15px;color:var(--txt);line-height:1.3}',
      '.mo-sat .o small{display:block;font-size:13px;color:var(--mut);line-height:1.35;margin-top:2px}',
      '.mo-sat>svg:last-child{flex:0 0 18px;width:18px;height:18px;color:var(--faint)}',
      '.mo-sat.acil>svg:first-child{background:var(--albg);color:var(--al2)}',
      '.mo-sat.orta>svg:first-child{background:rgba(237,181,72,.14);color:var(--warn)}',
      '.mo-say{flex:0 0 auto;min-width:26px;height:26px;padding:0 8px;border-radius:13px;background:var(--panel3);color:var(--txt);font-size:13px;font-weight:800;display:inline-flex;align-items:center;justify-content:center}',
      '.mo-sat.acil .mo-say{background:var(--al);color:#fff}',
      '.mo-masalar{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}',
      '.mo-masa{position:relative;display:flex;flex-direction:column;align-items:flex-start;gap:8px;text-align:left;background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:13px 12px 12px;min-height:112px;color:inherit}',
      '.mo-masa svg{width:36px;height:36px;padding:8px;border-radius:10px;background:var(--panel2);color:var(--altin2)}',
      '.mo-masa b{font-size:15px;line-height:1.25;color:var(--txt)}',
      '.mo-masa small{font-size:12.5px;line-height:1.35;color:var(--mut)}',
      '.mo-masa em{position:absolute;right:10px;top:10px;font-style:normal;min-width:24px;height:24px;padding:0 7px;border-radius:12px;background:var(--al);color:#fff;font-size:12.5px;font-weight:800;display:flex;align-items:center;justify-content:center}',
      '.mo-masa.ana{grid-column:1/-1;flex-direction:row;align-items:center;min-height:0;border-color:rgba(216,180,106,.4);background:linear-gradient(135deg,rgba(216,180,106,.10),rgba(216,180,106,0) 60%),var(--panel)}',
      '.mo-masa.ana div{flex:1;min-width:0;display:flex;flex-direction:column;gap:3px}',
      '.mo-cip{display:inline-flex;align-items:center;gap:5px;font-size:12.5px;font-weight:700;padding:4px 9px;border-radius:999px;background:var(--panel2);color:var(--txt2);line-height:1.3}',
      '.mo-cip.a{background:rgba(216,180,106,.14);color:var(--altin2)}.mo-cip.y{background:rgba(47,195,137,.14);color:var(--good)}.mo-cip.k{background:var(--albg);color:var(--al2)}.mo-cip.s{background:rgba(237,181,72,.14);color:var(--warn)}',
      '.mo-cipler{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}',
      '.mo-hap{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:0 -2px 12px;padding:0 2px 2px}',
      '.mo-hap::-webkit-scrollbar{display:none}',
      '.mo-hap button{flex:0 0 auto;min-height:40px;padding:0 14px;border-radius:20px;background:var(--panel2);color:var(--txt2);font-size:14px;font-weight:700;white-space:nowrap}',
      '.mo-hap button.aktif{background:var(--ink);color:#fff}',
      '.mo-hap button i{font-style:normal;margin-left:6px;padding:1px 7px;border-radius:9px;background:var(--al);color:#fff;font-size:12px}',
      /* endeks karoları */
      '.mo-endeks{display:flex;align-items:center;gap:10px;padding:10px 0;border-bottom:1px solid var(--line)}',
      '.mo-endeks:last-child{border-bottom:0}',
      '.mo-endeks .o{flex:1;min-width:0}',
      '.mo-endeks .o b{display:block;font-size:14.5px;color:var(--txt);line-height:1.3}',
      '.mo-endeks .o small{display:block;font-size:12.5px;color:var(--mut);line-height:1.35;margin-top:1px}',
      '.mo-endeks .v{flex:0 0 auto;font-size:17px;font-weight:800;font-variant-numeric:tabular-nums;color:var(--txt2)}',
      '.mo-olcek{position:relative;height:6px;border-radius:3px;background:var(--panel3);margin-top:7px}',
      '.mo-olcek::before{content:"";position:absolute;left:50%;top:-3px;bottom:-3px;width:2px;background:var(--faint);border-radius:1px}',
      '.mo-olcek i{position:absolute;top:0;bottom:0;border-radius:3px}',
      /* karar kartı */
      '.mo-karar{background:var(--panel);border:1px solid var(--line);border-radius:16px;padding:14px;margin:0 0 10px}',
      '.mo-karar.acik{border-color:rgba(47,195,137,.45);background:linear-gradient(135deg,rgba(47,195,137,.08),rgba(47,195,137,0) 55%),var(--panel)}',
      '.mo-karar-ust{display:flex;align-items:flex-start;justify-content:space-between;gap:8px}',
      '.mo-karar h4{margin:0;font-size:16px;line-height:1.3;color:var(--txt);font-weight:800}',
      '.mo-karar p{margin:6px 0 0;font-size:14px;line-height:1.5;color:var(--txt2)}',
      '.mo-ae{display:flex;gap:9px;align-items:flex-start;margin-top:9px;font-size:14px;line-height:1.45;color:var(--txt2)}',
      '.mo-ae svg{flex:0 0 22px;width:22px;height:22px;padding:4px;border-radius:7px;margin-top:1px}',
      '.mo-ae.arti svg{background:rgba(47,195,137,.16);color:var(--good)}.mo-ae.eksi svg{background:var(--albg);color:var(--al2)}',
      '.mo-kv{display:flex;justify-content:space-between;gap:12px;padding:8px 0;border-bottom:1px solid var(--line);font-size:14px;line-height:1.4}',
      '.mo-kv:last-child{border-bottom:0}',
      '.mo-kv span{color:var(--mut)}.mo-kv b{color:var(--txt);text-align:right;font-variant-numeric:tabular-nums}',
      '.mo .btn{width:100%;min-height:48px;margin-top:10px;white-space:normal;line-height:1.3}',
      '.mo-iki{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}',
      '.mo-iki .btn{margin-top:0;font-size:14.5px;padding:10px 8px}',
      /* kişi */
      '.mo-av{flex:0 0 42px;width:42px;height:42px;border-radius:50%;background:var(--panel3);color:var(--txt);font-weight:800;font-size:15px;display:flex;align-items:center;justify-content:center;position:relative;border:2px solid var(--mo-pr,transparent)}',
      '.mo-av::after{content:"";position:absolute;right:-2px;bottom:-2px;width:11px;height:11px;border-radius:50%;border:2px solid var(--panel);background:var(--faint)}',
      '.mo-av.y::after{background:var(--good)}.mo-av.s::after{background:var(--warn)}.mo-av.k::after{background:var(--al)}',
      '.mo-kisi{display:flex;align-items:center;gap:11px;width:100%;text-align:left;padding:10px 2px;border-bottom:1px solid var(--line);color:inherit;min-height:60px}',
      '.mo-kisi:last-child{border-bottom:0}',
      '.mo-kisi .o{flex:1;min-width:0}',
      '.mo-kisi .o b{display:block;font-size:15px;color:var(--txt);line-height:1.3;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
      '.mo-kisi .o small{display:block;font-size:12.5px;color:var(--mut);line-height:1.4;margin-top:1px}',
      '.mo-kisi>svg:last-child{flex:0 0 18px;width:18px;height:18px;color:var(--faint)}',
      /* takvim */
      '.mo-tk{display:flex;gap:11px;padding:10px 0;border-bottom:1px solid var(--line);width:100%;text-align:left;color:inherit}',
      '.mo-tk:last-child{border-bottom:0}',
      '.mo-tk-gun{flex:0 0 48px;text-align:center;background:var(--panel2);border-radius:10px;padding:6px 2px;align-self:flex-start}',
      '.mo-tk-gun b{display:block;font-size:18px;line-height:1.1;color:var(--txt)}',
      '.mo-tk-gun small{display:block;font-size:11px;color:var(--mut);text-transform:uppercase;letter-spacing:.04em}',
      '.mo-tk .o{flex:1;min-width:0}',
      '.mo-tk .o b{display:block;font-size:14.5px;color:var(--txt);line-height:1.3}',
      '.mo-tk .o small{display:block;font-size:13px;color:var(--mut);line-height:1.4;margin-top:2px}',
      '.mo-tk.benim .mo-tk-gun{background:rgba(216,180,106,.16)}.mo-tk.benim .mo-tk-gun b{color:var(--altin2)}',
      /* form */
      '.mo-alan{display:flex;flex-direction:column;gap:6px;margin-top:12px}',
      '.mo-alan label{font-size:15px;color:var(--txt2);font-weight:700}',
      '.mo-alan input,.mo-alan select,.mo-alan textarea,.mo-giris{width:100%;min-width:0;font-size:16px;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);color:var(--txt);color-scheme:dark;font-family:inherit}',
      '.mo-alan textarea{min-height:110px;line-height:1.45;resize:vertical}',
      '.mo-alan select option{background:#151a28;color:#f4f6fb}',
      '.mo-alan input::placeholder,.mo-alan textarea::placeholder,.mo-giris::placeholder{color:var(--mut)}',
      '.mo-defter{display:flex;align-items:flex-start;gap:10px;padding:10px 0;border-bottom:1px solid var(--line)}',
      '.mo-defter:last-child{border-bottom:0}',
      '.mo-defter button{flex:0 0 44px;width:44px;height:44px;border-radius:12px;background:var(--panel2);color:var(--txt2);display:flex;align-items:center;justify-content:center}',
      '.mo-defter button svg{width:20px;height:20px}',
      '.mo-defter button.tm{background:rgba(47,195,137,.16);color:var(--good)}',
      '.mo-defter p{flex:1;min-width:0;margin:0;font-size:15px;line-height:1.45;color:var(--txt);padding-top:10px;overflow-wrap:anywhere}',
      '.mo-defter.bitti p{color:var(--faint);text-decoration:line-through}',
      '.mo-bos{padding:14px 4px;font-size:14px;line-height:1.5;color:var(--mut);text-align:center}',
      '.mo-modal h3{font-size:19px;font-weight:800;margin:0;line-height:1.3}',
      '@media (min-width:560px){.mo-sayilar{grid-template-columns:repeat(4,minmax(0,1fr))}.mo-masalar{grid-template-columns:repeat(3,minmax(0,1fr))}}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------- ortak parçalar ---------- */
  function antet(ust, baslik, ad, alt, sagDeger, sagAd, renk) {
    return '<div class="mo-antet"' + (renk ? ' style="--mo-renk:' + esc(renk) + '"' : '') + '><small>' + esc(ust) + '</small><h2>' + esc(baslik) + '</h2><div class="mo-cizgi"></div>' +
      '<div class="mo-antet-alt"><div style="min-width:0"><strong>' + esc(ad) + '</strong><span>' + esc(alt || '') + '</span></div>' +
      (sagDeger != null ? '<div class="mo-antet-sag"><b>' + esc(sagDeger) + '</b>' + esc(sagAd || '') + '</div>' : '') + '</div></div>';
  }
  function bas(ad, dugme, kod) { return '<div class="mo-bas"><h3>' + esc(ad) + '</h3>' + (dugme ? '<button type="button" data-mo="' + esc(kod) + '">' + esc(dugme) + '</button>' : '') + '</div>'; }
  function satir(ik, ad, alt, kod, ek, sinif) {
    return '<button type="button" class="mo-sat ' + (sinif || '') + '" data-mo="' + esc(kod) + '">' + (IK[ik] || IK.ok) + '<span class="o"><b>' + esc(ad) + '</b>' + (alt ? '<small>' + esc(alt) + '</small>' : '') + '</span>' +
      (ek ? '<span class="mo-say">' + esc(ek) + '</span>' : '') + IK.ok + '</button>';
  }
  function masa(kod, ik, ad, alt, rozet, ana) {
    if (ana) return '<button type="button" class="mo-masa ana" data-mo="' + esc(kod) + '">' + (IK[ik] || IK.ok) + '<div><b>' + esc(ad) + '</b><small>' + esc(alt) + '</small></div>' + (rozet ? '<em>' + esc(rozet) + '</em>' : '') + '</button>';
    return '<button type="button" class="mo-masa" data-mo="' + esc(kod) + '">' + (rozet ? '<em>' + esc(rozet) + '</em>' : '') + (IK[ik] || IK.ok) + '<b>' + esc(ad) + '</b><small>' + esc(alt) + '</small></button>';
  }
  function sayiKaro(deger, ad, sinif) { return '<div class="mo-sayi"><b class="' + (sinif || '') + '">' + deger + '</b><span>' + esc(ad) + '</span></div>'; }
  function kv(k, v, sinif) { return '<div class="mo-kv"><span>' + esc(k) + '</span><b class="' + (sinif || '') + '">' + v + '</b></div>'; }
  function bos(m) { return '<div class="mo-bos">' + esc(m) + '</div>'; }
  function kisiSatir(k, alt, kod) {
    return '<button type="button" class="mo-kisi" data-mo="' + esc(kod) + '"><span class="mo-av ' + nabiz(k.son) + '"' + (k.renk ? ' style="--mo-pr:' + esc(k.renk) + '"' : '') + '>' + esc(basHarfler(k.ad)) + '</span>' +
      '<span class="o"><b>' + esc(k.ad) + '</b><small>' + esc(alt) + '</small></span>' + IK.ok + '</button>';
  }
  function bagla(kok, isle) {
    if (!kok) return;
    kok.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('[data-mo]'); if (!b || !kok.contains(b)) return;
      ev.preventDefault();
      var v = b.getAttribute('data-mo'), i = v.indexOf(':');
      isle(i < 0 ? v : v.slice(0, i), i < 0 ? '' : v.slice(i + 1), b);
    });
  }
  function yok() { bildir('Bu ekran bu sürümde açılamadı. Uygulamayı kapatıp yeniden aç.', true); }
  function ekranGit(ad) { var a = [].slice.call(arguments, 1), f = g(ad); if (!f) return yok(); ac(function () { return f.apply(null, a); }); }
  function cagir(ad) { var a = [].slice.call(arguments, 1), f = g(ad); if (!f) return yok(); return f.apply(null, a); }
  function ciz(baslik, html) { css(); iskelet(baslik, '<div class="mo">' + html + '</div>', { geri: true }); return ic() && ic().querySelector('.mo'); }
  function bekle(baslik) { try { if (typeof yukleniyor === 'function') yukleniyor(baslik); } catch (_) {} }
  function hataEkrani(baslik, err) { css(); iskelet(baslik, '<div class="mo"><div class="mo-kutu"><p class="mo-not">' + esc(hata(err)) + '</p></div></div>', { geri: true }); }
  function pencere(html) { css(); var m = modal('<div class="mo mo-modal">' + html + '</div>'); return m; }
  async function yap(b, fn, basari) {
    if (b) { if (b.disabled) return; b.disabled = true; }
    try { var r = await fn(); if (basari) bildir(basari); return r; }
    catch (err) { bildir(hata(err), true); return null; }
    finally { if (b) b.disabled = false; }
  }

  /* =====================================================================
     ŞEHİR EKONOMİSİ — ortak sunum
     ===================================================================== */
  // iyi: +1 artması iyi, −1 azalması iyi, 0 iki yönü de var
  var ETKI = [
    { k: 'talep', ad: 'Müşteri sayısı', acik: 'Dükkân, market ve mağazalara gelen müşteri', iyi: 1 },
    { k: 'alim', ad: 'Alım gücü', acik: 'Müşterinin harcadığı para ve fiyat toleransı', iyi: 1 },
    { k: 'kurulus', ad: 'İşyeri açma gideri', acik: 'Fabrika, mağaza ve şube açarken ödenen bedel', iyi: -1 },
    { k: 'uretim', ad: 'Üretim maliyeti', acik: 'Fabrikalarda işçilik, enerji ve kira', iyi: -1 },
    { k: 'fiyat', ad: 'Fiyat düzeyi', acik: 'Raf ve toptan fiyatlar: düşerse halk, artarsa satıcı kazanır', iyi: 0 }
  ];
  var KARNE_AD = { temizlik: 'Temizlik', su: 'Su ve altyapı', ulasim: 'Ulaşım', saglik: 'Sağlık', egitim: 'Eğitim ve kültür', guvenlik: 'Güvenlik', yesil: 'Yeşil alan' };
  function etkiSinif(e, v) { v = Number(v) || 0; if (!v) return ''; if (!e.iyi) return 's'; return e.iyi * v > 0 ? 'y' : 'k'; }
  function etkiCipleri(k) {
    var h = '', et = k.etki || {};
    ETKI.forEach(function (e) { var v = Number(et[e.k]) || 0; if (v) h += '<span class="mo-cip ' + etkiSinif(e, v) + '">' + esc(e.ad) + ' ' + yuzde(v) + '</span>'; });
    var m = Number(k.mem_gun) || 0;
    if (m) h += '<span class="mo-cip ' + (m > 0 ? 'y' : 'k') + '">Memnuniyet ' + isaretli(m) + ' / gece</span>';
    Object.keys(k.karne || {}).forEach(function (a) { var v = Number(k.karne[a]) || 0; if (v) h += '<span class="mo-cip ' + (v > 0 ? 'y' : 'k') + '">' + esc(KARNE_AD[a] || a) + ' karnesi ' + isaretli(v, 0) + '</span>'; });
    var be = k.bitis_etki || {};
    if (be.gelisim) h += '<span class="mo-cip a">Bitince gelişmişlik ' + isaretli(be.gelisim, 1) + '</span>';
    if (be.memnuniyet) h += '<span class="mo-cip a">Bitince memnuniyet ' + isaretli(be.memnuniyet, 1) + '</span>';
    return h ? '<div class="mo-cipler">' + h + '</div>' : '';
  }
  function artiEksi(k) {
    return '<div class="mo-ae arti">' + IK.arti + '<span>' + esc(k.olumlu) + '</span></div><div class="mo-ae eksi">' + IK.eksi + '<span>' + esc(k.olumsuz) + '</span></div>';
  }
  // İlin beş göstergesi: şu anki toplam etki + sınır ölçeği
  function endeksHtml(x) {
    var et = x.etki || {}, ham = x.ham || {}, sn = x.sinir || {};
    return '<div class="mo-kutu sik">' + ETKI.map(function (e) {
      var v = Number(et[e.k]) || 0, hv = Number(ham[e.k]) || 0, s = sn[e.k] || [-0.1, 0.1];
      var en = Math.max(Math.abs(s[0]), Math.abs(s[1])) || 0.1, gen = Math.min(50, Math.abs(v) / en * 50);
      var renk = !v ? 'transparent' : !e.iyi ? 'var(--warn)' : e.iyi * v > 0 ? 'var(--good)' : 'var(--al)';
      var cubuk = '<div class="mo-olcek"><i style="background:' + renk + ';' + (v >= 0 ? 'left:50%' : 'right:50%') + ';width:' + gen.toFixed(1) + '%"></i></div>';
      var tasti = Math.abs(hv) > Math.abs(v) + 0.0001;
      return '<div class="mo-endeks"><div class="o"><b>' + esc(e.ad) + '</b><small>' + esc(e.acik) + (tasti ? ' · sınıra dayandı (' + yuzde(hv) + ' işlemedi)' : '') + '</small>' + cubuk + '</div>' +
        '<span class="v ' + (etkiSinif(e, v) === 'y' ? 'mo-yes' : etkiSinif(e, v) === 'k' ? 'mo-kir' : etkiSinif(e, v) === 's' ? 'mo-sar' : '') + '">' + (v ? yuzde(v) : '%0') + '</span></div>';
    }).join('') + '</div>';
  }
  function kararSatir(k, baskan) {
    return '<div class="mo-karar acik"><div class="mo-karar-ust"><h4>' + esc(k.ad) + '</h4><span class="mo-cip ' + (k.grup === 'faaliyet' ? 'a' : 'y') + '">' + (k.grup === 'faaliyet' ? 'Faaliyet' : 'Politika') + '</span></div>' +
      '<p class="mo-kucuk" style="margin-top:4px">' + esc(k.alan || '') + ' · ' + (k.bit ? 'bitmesine ' + kalan(k.bit) : gunSaat(k.bas) + ' tarihinden beri') + (k.talepli ? ' · milletvekili talebiyle' : '') + '</p>' +
      artiEksi(k) + etkiCipleri(k) +
      (baskan ? '<button type="button" class="btn ikinci" data-mo="durdur:' + k.id + '">' + (k.grup === 'faaliyet' ? 'Faaliyeti yarıda kes' : 'Politikayı durdur') + '</button>' : '') + '</div>';
  }

  /* =====================================================================
     BELEDİYE BAŞKANLIĞI MAKAMI
     ===================================================================== */
  function belIsler(x, sp, dt) {
    var l = [];
    if (dt && dt.kriz) l.push(['kriz', 'Kriz masası: ' + dt.kriz.baslik, 'Karar için ' + kalan(dt.kriz.son) + ' kaldı. Karar vermezsen "başkan sessiz kaldı" yazılır.', 'sehir:kriz', '', 'acil']);
    var bek = (x.talepler || []).filter(function (t) { return t.durum === 'bekliyor'; });
    if (bek.length) l.push(['imza', bek.length + ' milletvekili talebi yanıt bekliyor', '"' + bek[0].ad + '" · ' + bek[0].imza + ' imza · ' + kalan(bek[0].son) + ' içinde yanıtla', 'eko:talepler', bek.length, 'orta']);
    var askida = ((sp && sp.binalar) || []).filter(function (b) { return b.durum === 'askida'; });
    if (askida.length) l.push(['bina', askida.length + ' bina bakım parası olmadığı için kapalı', 'Yeniden açmak için Binalar masasına gir.', 'sehir:binalar', askida.length, 'acil']);
    var gecik = dt && dt.kredi ? (dt.kredi.borclar || []).filter(function (b) { return b.durum === 'aktif' && b.gecikme; }) : [];
    if (gecik.length) l.push(['banka', 'İller Bankası taksiti gecikti', 'Gecikme cezası borca ekleniyor, memnuniyet düşüyor.', 'sehir:borc', '', 'acil']);
    if (Number(x.gecelik) > 0 && Number(x.kasa) < Number(x.gecelik) * 3) l.push(['kasa', 'Kasa ekonomi kararlarını 3 gün taşımıyor', 'Kasa bitince politikalar kendiliğinden durur.', 'eko:ozet', '', 'orta']);
    (x.kararlar || []).forEach(function (k) { if (k.bit && new Date(k.bit).getTime() - simdiMs() < 12 * 3600e3) l.push(['takvim', '"' + k.ad + '" bitmek üzere', kalan(k.bit) + ' sonra etkileri kalkar.', 'eko:faaliyet', '', '']); });
    if (x.acik && !(x.kararlar || []).length) l.push(['grafik', 'Şehir ekonomisi için henüz karar almadın', 'Politika ve faaliyetlerle ilindeki işyerlerini etkileyebilirsin.', 'eko:politika', '', '']);
    if (!l.length) return '<div class="mo-kutu"><p class="mo-not">Masanda bekleyen iş yok. Şehir yolunda.</p></div>';
    return '<div class="mo-kutu sik">' + l.map(function (i) { return satir(i[0], i[1], i[2], i[3], i[4], i[5]); }).join('') + '</div>';
  }
  async function belMakamEkrani() {
    bekle('Belediye Başkanlığı');
    var x, sp, dt;
    try {
      var r = await Promise.all([rpc('sehir_eko_masa'), rpc('belediye_sehir_paneli').catch(function () { return null; }), rpc('belediye_detay_paneli').catch(function () { return null; })]);
      x = r[0]; sp = r[1]; dt = r[2];
    } catch (err) { return hataEkrani('Belediye Başkanlığı', err); }
    if (!x || !x.baskan) return hataEkrani('Belediye Başkanlığı', new Error('Bu makam yalnız görevdeki belediye başkanlarına açıktır.'));
    saatAyar(x.zaman);
    var p = profil(), net = Number(x.gunluk_gelir) - Number(x.gunluk_gider) - Number(x.gecelik);
    var bekTalep = (x.talepler || []).filter(function (t) { return t.durum === 'bekliyor'; }).length;
    var h = antet('T.C. ' + x.il + ' Belediyesi', 'Belediye Başkanlığı Makamı', p.ad_soyad || p.kad || '', 'Belediye Başkanı' + (p.parti && p.parti.kisa ? ' · ' + p.parti.kisa : ''), kasa(x.kasa), 'belediye kasası', p.parti && p.parti.renk);
    h += '<div class="mo-sayilar">' +
      sayiKaro(sayi(x.memnuniyet, 1), 'Halk memnuniyeti', x.memnuniyet >= 60 ? 'mo-yes' : x.memnuniyet >= 40 ? 'mo-sar' : 'mo-kir') +
      sayiKaro(sayi(x.gelisim, 1), 'Gelişmişlik') +
      sayiKaro(sayi(x.karne_ort, 1), 'Hizmet karnesi', x.karne_ort >= 65 ? 'mo-yes' : x.karne_ort >= 45 ? 'mo-sar' : 'mo-kir') +
      sayiKaro((net >= 0 ? '+' : '−') + kasa(Math.abs(net)), 'Gecelik net (tahmini)', net >= 0 ? 'mo-yes' : 'mo-kir') + '</div>';
    h += bas('Masandaki işler') + belIsler(x, sp, dt);
    h += bas('Çalışma masaları') + '<div class="mo-masalar">' +
      masa('eko:ozet', 'grafik', 'Şehir Ekonomi Masası', (x.kararlar || []).length ? (x.kararlar || []).length + ' karar yürürlükte · ' + sayi(x.isyeri) + ' işyerini etkiliyor' : 'Politikalar, festivaller, fuarlar: ilinin ekonomisine yön ver', bekTalep || '', true) +
      masa('sehir:ozet', 'kasa', 'Bütçe ve kasa', 'Gelir, gider, günlük net') +
      masa('sehir:binalar', 'bina', 'Binalar', 'Hastane, okul, metro, sanayi sitesi') +
      masa('sehir:karne', 'karne', 'Hizmet karnesi', 'Yedi alanda şehrin puanı') +
      masa('sehir:kriz', 'kriz', 'Kriz masası', dt && dt.kriz ? 'Açık kriz var' : 'Şehir olayları ve kararların', dt && dt.kriz ? '1' : '') +
      masa('vergi', 'vergi', 'Vergi ve hizmetler', 'Kent vergisi, sosyal yardım, hizmetler') +
      masa('sehir:borc', 'banka', 'İller Bankası', 'Kredi ve taksitler') +
      masa('ruhsat', 'ruhsat', 'Ruhsat ve denetim', 'Yatırım ruhsatları, onaylar') +
      masa('ihale', 'ihale', 'İhaleler', 'Hizmet ve kamu ihaleleri') +
      masa('cimer', 'zarf', 'CİMER', 'Belediyeye gelen başvurular') +
      masa('randevu', 'takvim', 'Randevu ve ziyaret', 'Görüşme talepleri, esnaf ziyareti') +
      masa('protokol', 'yildiz', 'Makam ajandası', 'Resmî program ve kabuller') +
      masa('sehir:hareket', 'defter', 'İşlem defteri', 'Kasaya giren çıkan her kuruş') + '</div>';
    if ((x.kararlar || []).length) h += bas('Yürürlükteki ekonomi kararları', 'Masayı aç', 'eko:ozet') + endeksHtml(x);
    var kok = ciz('Belediye Başkanlığı', h);
    bagla(kok, belTikla);
  }
  function belTikla(k, d) {
    if (k === 'eko') return sehirEkoAc(d || 'ozet');
    if (k === 'sehir') { try { D._belediyeSehirMod = d || 'ozet'; } catch (_) {} return ekranGit('belediyeSehirYonetimEkrani'); }
    if (k === 'vergi') return ekranGit('belediyeEkrani');
    if (k === 'ruhsat') return ekranGit('belRuhsatMerkeziEkrani');
    if (k === 'ihale') return g('belediyeHizmetIhaleEkrani') ? ekranGit('belediyeHizmetIhaleEkrani') : ekranGit('ihaleEkrani');
    if (k === 'cimer') { try { CIMER.sekme = 'gelen'; } catch (_) {} return ekranGit('cimerEkrani'); }
    if (k === 'randevu') return cagir('randevuAc');
    if (k === 'protokol') return ekranGit('protokolEkrani');
  }

  /* =====================================================================
     ŞEHİR EKONOMİ MASASI (belediye başkanı)
     ===================================================================== */
  function katalogKart(k, x) {
    var acik = !!k.karar_id, bekliyor = !acik && k.hazir_at && new Date(k.hazir_at).getTime() > simdiMs();
    var durum = acik ? '<span class="mo-cip y">Yürürlükte</span>' : bekliyor ? '<span class="mo-cip s">Beklemede</span>' : k.celisen_aktif ? '<span class="mo-cip k">Çelişiyor</span>' : '';
    var bedel = k.grup === 'faaliyet'
      ? kv('Bedel (peşin)', kasa(k.acilis_bedel)) + kv('Süre', k.sure_gun + ' gün') + kv('Yeniden düzenleme', k.bekleme_gun + ' gün sonra')
      : kv('Başlangıç bedeli', Number(k.acilis_bedel) ? kasa(k.acilis_bedel) : 'Yok') +
        kv(Number(k.gunluk_bedel) < 0 ? 'Her gece kasaya girer' : 'Her gece kasadan çıkar', Number(k.gunluk_bedel) ? kasa(Math.abs(k.gunluk_bedel)) : 'Yok', Number(k.gunluk_bedel) < 0 ? 'mo-yes' : '');
    var dugme;
    if (acik) dugme = '<p class="mo-kucuk">' + (k.bit ? 'Bitmesine ' + kalan(k.bit) + '.' : gunSaat(k.bas) + ' tarihinden beri yürürlükte.') + ' Şimdiye kadar ' + (Number(k.harcanan) < 0 ? 'kasaya giren: ' : 'harcanan: ') + kasa(Math.abs(k.harcanan)) + '</p><button type="button" class="btn ikinci" data-mo="durdur:' + k.karar_id + '">' + (k.grup === 'faaliyet' ? 'Faaliyeti yarıda kes' : 'Politikayı durdur') + '</button>';
    else if (bekliyor) dugme = '<p class="mo-kucuk">Yeniden başlatılabileceği tarih: ' + gunSaat(k.hazir_at) + '</p>';
    else if (k.celisen_aktif) dugme = '<p class="mo-kucuk">"' + esc(k.celisen_aktif) + '" yürürlükteyken başlatılamaz; ikisi birbiriyle çelişir.</p>';
    else dugme = '<button type="button" class="btn altin" data-mo="baslat:' + esc(k.kod) + '"' + (x.acik ? '' : ' disabled') + '>' + (k.grup === 'faaliyet' ? 'Düzenle' : 'Yürürlüğe koy') + '</button>';
    return '<div class="mo-karar' + (acik ? ' acik' : '') + '"><div class="mo-karar-ust"><h4>' + esc(k.ad) + '</h4>' + durum + '</div>' +
      '<p class="mo-kucuk" style="margin-top:4px">' + esc(k.alan) + '</p><p>' + esc(k.aciklama) + '</p>' + artiEksi(k) + etkiCipleri(k) +
      '<div style="margin-top:10px">' + bedel + '</div>' + dugme + '</div>';
  }
  function talepKart(t, rol) {
    var d = { bekliyor: ['Yanıt bekliyor', 's'], kabul: ['Kabul edildi', 'y'], ret: ['Reddedildi', 'k'], suresi_doldu: ['Süresi doldu', ''], geri_cekildi: ['Geri çekildi', ''] }[t.durum] || [t.durum, ''];
    var h = '<div class="mo-karar"><div class="mo-karar-ust"><h4>' + esc(t.ad) + '</h4><span class="mo-cip ' + d[1] + '">' + d[0] + '</span></div>' +
      '<p class="mo-kucuk" style="margin-top:4px">' + esc((t.acan && t.acan.il) || '') + ' Milletvekili ' + esc((t.acan && t.acan.ad) || '') + (t.acan && t.acan.kisa ? ' · ' + esc(t.acan.kisa) : '') + ' · ' + gunSaat(t.olusturma) + '</p>' +
      '<p>' + esc(t.gerekce) + '</p>' +
      '<div class="mo-cipler"><span class="mo-cip a">' + t.imza + ' imza</span>' + (t.imzacilar || []).slice(0, 6).map(function (i) { return '<span class="mo-cip">' + esc(i.ad) + (i.kisa ? ' · ' + esc(i.kisa) : '') + '</span>'; }).join('') + ((t.imzacilar || []).length > 6 ? '<span class="mo-cip">+' + ((t.imzacilar || []).length - 6) + '</span>' : '') + '</div>';
    if (t.yanit) h += '<p class="mo-kucuk">Başkanın yanıtı: ' + esc(t.yanit) + '</p>';
    if (t.durum === 'bekliyor') {
      h += '<p class="mo-kucuk">Yanıt süresi: ' + kalan(t.son) + '</p>';
      if (rol === 'baskan') h += '<div class="mo-iki"><button type="button" class="btn altin" data-mo="tkabul:' + t.id + '">Kabul et</button><button type="button" class="btn ikinci" data-mo="tret:' + t.id + '">Reddet</button></div>';
      else if (rol === 'vekil') h += t.benim ? '<button type="button" class="btn ikinci" data-mo="tgeri:' + t.id + '">Talebimi geri çek</button>'
        : t.imzaladim ? '<button type="button" class="btn ikinci" data-mo="timza:' + t.id + ':0">İmzamı geri al</button>' : '<button type="button" class="btn altin" data-mo="timza:' + t.id + ':1">Talebi imzala</button>';
    }
    return h + '</div>';
  }
  async function sehirEkoEkrani() {
    bekle('Şehir Ekonomi Masası');
    var x;
    try { x = await rpc('sehir_eko_masa'); } catch (err) { return hataEkrani('Şehir Ekonomi Masası', err); }
    if (!x || !x.baskan) return hataEkrani('Şehir Ekonomi Masası', new Error('Bu masa yalnız görevdeki belediye başkanlarına açıktır. İlindeki kararları Devlet › Şehir ekonomisi ekranından görebilirsin.'));
    saatAyar(x.zaman);
    var kat = x.katalog || [], pol = kat.filter(function (k) { return k.grup === 'politika'; }), fa = kat.filter(function (k) { return k.grup === 'faaliyet'; });
    var acikPol = pol.filter(function (k) { return k.karar_id; }).length, acikFa = fa.filter(function (k) { return k.karar_id; }).length;
    var bek = (x.talepler || []).filter(function (t) { return t.durum === 'bekliyor'; }).length;
    var sek = S.ekoSekme, SEK = [['ozet', 'Özet'], ['politika', 'Politikalar ' + acikPol + '/' + x.slot.politika], ['faaliyet', 'Faaliyetler ' + acikFa + '/' + x.slot.faaliyet], ['talepler', 'Vekil talepleri'], ['gecmis', 'Geçmiş']];
    if (!SEK.some(function (s) { return s[0] === sek; })) sek = 'ozet';
    var h = '<div class="mo-hap" role="tablist">' + SEK.map(function (s) { return '<button type="button" data-mo="sek:' + s[0] + '" class="' + (sek === s[0] ? 'aktif' : '') + '">' + esc(s[1]) + (s[0] === 'talepler' && bek ? '<i>' + bek + '</i>' : '') + '</button>'; }).join('') + '</div>';
    if (!x.acik) h += '<div class="mo-kutu"><p class="mo-not">Şehir Ekonomi Masası şu an yönetim tarafından kapatıldı. Kararların etkisi işlemiyor, yeni karar alınamıyor.</p></div>';
    if (sek === 'ozet') {
      h += '<div class="mo-kutu"><p class="mo-not"><b style="color:var(--txt)">' + esc(x.il) + '</b> ekonomisine buradan yön verirsin. Her kararın bir getirisi ve bir bedeli vardır. Etkiler ilindeki <b style="color:var(--txt)">' + sayi(x.isyeri) + ' işyerine</b> (fabrika, mağaza, şube, dükkân) ve halkın memnuniyetine işler.</p></div>';
      h += '<div class="mo-sayilar">' + sayiKaro(kasa(x.kasa), 'Belediye kasası') +
        sayiKaro((Number(x.gecelik) > 0 ? '−' : Number(x.gecelik) < 0 ? '+' : '') + kasa(Math.abs(x.gecelik)), 'Kararların kasaya gecelik etkisi', Number(x.gecelik) > 0 ? 'mo-kir' : Number(x.gecelik) < 0 ? 'mo-yes' : '') +
        sayiKaro(isaretli(x.gecelik_mem), 'Gecelik memnuniyet etkisi', Number(x.gecelik_mem) > 0 ? 'mo-yes' : Number(x.gecelik_mem) < 0 ? 'mo-kir' : '') +
        sayiKaro(sayi(x.memnuniyet, 1), 'Halk memnuniyeti') + '</div>';
      h += bas('İlinin ekonomisine şu anki etkin') + endeksHtml(x) + '<p class="mo-kucuk" style="margin:-4px 2px 0">Bütün kararların toplamı bir sınırı geçemez; sınıra dayanan fazlalık işlemez. Çubuğun ortası "etki yok" demektir.</p>';
      h += bas('Yürürlükteki kararlar') + ((x.kararlar || []).length ? x.kararlar.map(function (k) { return kararSatir(k, true); }).join('') : '<div class="mo-kutu">' + bos('Yürürlükte karar yok. Politikalar ve Faaliyetler sekmelerinden başla.') + '</div>');
    } else if (sek === 'politika' || sek === 'faaliyet') {
      var l = sek === 'politika' ? pol : fa;
      h += '<div class="mo-kutu"><p class="mo-not">' + (sek === 'politika'
        ? 'Politikalar sen durdurana kadar sürer; gideri ya da geliri her gece kasaya işler. Aynı anda en çok <b style="color:var(--txt)">' + x.slot.politika + '</b> politika yürütülür. Durdurulan politika ' + x.durdur_bekleme_gun + ' gün yeniden başlatılamaz.'
        : 'Faaliyetlerin bedeli peşin ödenir, süresi dolunca etkisi kalkar. Aynı anda en çok <b style="color:var(--txt)">' + x.slot.faaliyet + '</b> faaliyet düzenlenir.') + ' Bedeller ilinin günlük gelirine göre hesaplanır.</p></div>';
      l = l.slice().sort(function (a, b) { return (b.karar_id ? 1 : 0) - (a.karar_id ? 1 : 0); });
      h += l.map(function (k) { return katalogKart(k, x); }).join('');
    } else if (sek === 'talepler') {
      h += '<div class="mo-kutu"><p class="mo-not">İlinin milletvekilleri senden belirli bir kararı isteyebilir, diğer vekiller imzalar. Kabul edersen karar hemen yürürlüğe girer ve bedeli kasadan düşer; reddedersen gerekçen herkese duyurulur. Yanıtlamazsan talep süresi dolunca düşer.</p></div>';
      h += (x.talepler || []).length ? x.talepler.map(function (t) { return talepKart(t, 'baskan'); }).join('') : '<div class="mo-kutu">' + bos('Bekleyen ya da yakın zamanda yanıtlanmış talep yok.') + '</div>';
    } else {
      var DUR = { bitti: 'Süresi doldu', durduruldu: 'Durduruldu', kasa: 'Kasa yetmedi' };
      h += (x.gecmis || []).length ? '<div class="mo-kutu sik">' + x.gecmis.map(function (k) {
        return '<div class="mo-kv"><span>' + esc(k.ad) + '<br><small style="font-size:12.5px">' + gunSaat(k.bas) + ' → ' + (k.kapanis ? gunSaat(k.kapanis) : '') + ' · ' + esc(DUR[k.durum] || k.durum) + ' · ' + esc(k.baskan || '') + '</small></span><b class="' + (Number(k.toplam) < 0 ? 'mo-yes' : '') + '">' + (Number(k.toplam) < 0 ? '+' : '−') + kasa(Math.abs(k.toplam)) + '</b></div>';
      }).join('') + '</div>' : '<div class="mo-kutu">' + bos('Henüz biten karar yok.') + '</div>';
    }
    var kok = ciz('Şehir Ekonomi Masası', h);
    bagla(kok, function (k, d, b) {
      if (k === 'sek') { S.ekoSekme = d; return sehirEkoEkrani(); }
      if (k === 'baslat') return baslatPenceresi(kat.filter(function (z) { return z.kod === d; })[0], x);
      if (k === 'durdur') return durdur(+d, b);
      if (k === 'tkabul') return talepKabul((x.talepler || []).filter(function (z) { return z.id === +d; })[0], x, b);
      if (k === 'tret') return talepRet(+d);
    });
  }
  function baslatPenceresi(k, x) {
    if (!k) return;
    var yeter = Number(x.kasa) >= Number(k.acilis_bedel);
    var m = pencere('<h3>' + esc(k.ad) + '</h3><p class="mo-not" style="margin-top:8px">' + esc(k.aciklama) + '</p>' + artiEksi(k) + etkiCipleri(k) +
      '<div style="margin-top:12px">' + kv('Şimdi kasadan çıkacak', Number(k.acilis_bedel) ? kasa(k.acilis_bedel) : 'Yok') +
      (k.grup === 'politika' && Number(k.gunluk_bedel) ? kv(Number(k.gunluk_bedel) < 0 ? 'Her gece kasaya girecek' : 'Her gece kasadan çıkacak', kasa(Math.abs(k.gunluk_bedel)), Number(k.gunluk_bedel) < 0 ? 'mo-yes' : '') : '') +
      (k.sure_gun ? kv('Süre', k.sure_gun + ' gün') : kv('Süre', 'Sen durdurana kadar')) + kv('Kasada', kasa(x.kasa), yeter ? '' : 'mo-kir') + '</div>' +
      '<p class="mo-kucuk">Karar şehir haberlerinde herkese duyurulur. ' + (k.grup === 'faaliyet' ? 'Yarıda kesersen bedel geri gelmez.' : 'Durdurursan ' + x.durdur_bekleme_gun + ' gün yeniden başlatamazsın.') + '</p>' +
      '<button type="button" class="btn altin" id="moEvet"' + (yeter ? '' : ' disabled') + '>' + (yeter ? (k.grup === 'faaliyet' ? 'Faaliyeti başlat' : 'Yürürlüğe koy') : 'Kasa yetersiz') + '</button><button type="button" class="btn ikinci" id="moHayir">Vazgeç</button>');
    m.querySelector('#moHayir').onclick = modalKapat;
    m.querySelector('#moEvet').onclick = async function () {
      var r = await yap(this, function () { return rpc('sehir_eko_baslat', { p_kod: k.kod }); }, '"' + k.ad + '" yürürlükte.');
      if (r) { modalKapat(); S.ekoSekme = 'ozet'; tazele(); }
    };
  }
  async function durdur(id, b) {
    var tamam = await onayla('Kararı durdur', 'Etkileri hemen kalkar. Ödenen bedel geri gelmez; aynı karar bir süre yeniden başlatılamaz.', 'Durdur', true);
    if (!tamam) return;
    var r = await yap(b, function () { return rpc('sehir_eko_durdur', { p_id: id }); }, 'Karar durduruldu.');
    if (r) tazele();
  }
  async function talepKabul(t, x, b) {
    if (!t) return;
    var k = (x.katalog || []).filter(function (z) { return z.kod === t.kod; })[0] || {};
    var tamam = await onayla('Talebi kabul et', '"' + esc(t.ad) + '" hemen yürürlüğe girer' + (Number(k.acilis_bedel) ? '; kasadan ' + kasa(k.acilis_bedel) + ' çıkar' : '') + '. Talep sahibine ve imzalayan vekillere bildirim gider.', 'Kabul et');
    if (!tamam) return;
    var r = await yap(b, function () { return rpc('sehir_eko_talep_yanit', { p_id: t.id, p_kabul: true, p_not: null }); }, 'Talep kabul edildi, karar yürürlükte.');
    if (r) tazele();
  }
  function talepRet(id) {
    var m = pencere('<h3>Talebi reddet</h3><p class="mo-not" style="margin-top:8px">Gerekçen talep sahibine ve imzalayan vekillere gider; reddettiğin şehir haberlerinde duyurulur.</p>' +
      '<div class="mo-alan"><label for="moRet">Gerekçe</label><textarea id="moRet" maxlength="300" placeholder="Örn. Kasa bu ay metro borcunu ödüyor; gelecek ay yeniden değerlendireceğiz."></textarea></div>' +
      '<button type="button" class="btn tehlike" id="moEvet">Reddet</button><button type="button" class="btn ikinci" id="moHayir">Vazgeç</button>');
    m.querySelector('#moHayir').onclick = modalKapat;
    m.querySelector('#moEvet').onclick = async function () {
      var r = await yap(this, function () { return rpc('sehir_eko_talep_yanit', { p_id: id, p_kabul: false, p_not: m.querySelector('#moRet').value }); }, 'Talep reddedildi.');
      if (r) { modalKapat(); tazele(); }
    };
  }

  /* =====================================================================
     ŞEHİR EKONOMİSİ VİTRİNİ (herkes)
     ===================================================================== */
  async function vitrinEkrani() {
    bekle('Şehir Ekonomisi');
    var x;
    try { x = await rpc('sehir_eko_vitrin', { p_il: S.vitrinIl }); } catch (err) { return hataEkrani('Şehir Ekonomisi', err); }
    saatAyar(x.zaman);
    var iller = (window.VERI && VERI.iller) || [];
    var h = '<div class="mo-kutu"><p class="mo-not">Belediye başkanları ilinin ekonomisine yön veren kararlar alır: bazıları müşteriyi artırır, bazıları işyeri açmayı ucuzlatır, bazıları kasayı doldurur ama çarşıyı küstürür. Şirket kuracak ya da şube açacaksan önce buraya bak.</p>' +
      (iller.length ? '<div class="mo-alan"><label for="moIl">İl</label><select id="moIl">' + iller.map(function (i) { return '<option value="' + i.id + '"' + (i.id === x.il_id ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join('') + '</select></div>' : '') + '</div>';
    if (!x.acik) h += '<div class="mo-kutu"><p class="mo-not">Şehir ekonomi kararları şu an yönetim tarafından durduruldu.</p></div>';
    h += '<div class="mo-sayilar">' + sayiKaro(sayi(x.memnuniyet, 1), 'Halk memnuniyeti') + sayiKaro(sayi(x.gelisim, 1), 'Gelişmişlik') + '</div>' +
      '<p class="mo-kucuk" style="margin:8px 2px 0">' + (x.baskan ? 'Belediye Başkanı: ' + esc(x.baskan.ad) + (x.baskan.kisa ? ' · ' + esc(x.baskan.kisa) : '') : 'Bu ilde görevde belediye başkanı yok.') + '</p>';
    h += bas(x.il + ': belediye kararlarının etkisi') + endeksHtml(x);
    h += bas('Yürürlükteki kararlar') + ((x.kararlar || []).length ? x.kararlar.map(function (k) { return kararSatir(k, false); }).join('') : '<div class="mo-kutu">' + bos('Bu ilde yürürlükte ekonomi kararı yok.') + '</div>');
    h += bas('Milletvekili talepleri', x.vekilim && x.acik ? 'Talep ver' : '', 'yenitalep');
    h += (x.talepler || []).length ? x.talepler.map(function (t) { return talepKart(t, x.vekilim ? 'vekil' : ''); }).join('') : '<div class="mo-kutu">' + bos(x.vekilim ? 'Bekleyen talep yok. İlin için belediye başkanından bir karar isteyebilirsin.' : 'Bu ilin milletvekilleri belediyeden henüz bir talepte bulunmadı.') + '</div>';
    var f = x.firsat || {}, fl = function (ad, l, iyi) {
      return (l || []).length ? bas(ad) + '<div class="mo-kutu sik">' + l.map(function (i) { return '<button type="button" class="mo-sat" data-mo="il:' + i.il_id + '">' + IK.harita + '<span class="o"><b>' + esc(i.il) + '</b></span><span class="mo-say" style="background:rgba(47,195,137,.16);color:var(--good)">' + yuzde(i.oran) + '</span>' + IK.ok + '</button>'; }).join('') + '</div>' : '';
    };
    var fh = fl('İşyeri açmanın ucuzladığı iller', f.kurulus) + fl('Müşterinin arttığı iller', f.talep) + fl('Üretimin ucuzladığı iller', f.uretim);
    if (fh) h += fh;
    var kok = ciz('Şehir Ekonomisi', h);
    var sel = kok && kok.querySelector('#moIl'); if (sel) sel.onchange = function () { S.vitrinIl = +sel.value; vitrinEkrani(); };
    bagla(kok, function (k, d, b) {
      if (k === 'il') { S.vitrinIl = +d; return vitrinEkrani(); }
      if (k === 'yenitalep') return talepPenceresi();
      if (k === 'timza') { var p = d.split(':'); return yap(b, function () { return rpc('mv_sehir_talep_imza', { p_id: +p[0], p_imza: p[1] === '1' }); }, p[1] === '1' ? 'Talebi imzaladın.' : 'İmzan geri alındı.').then(function (r) { if (r) tazele(); }); }
      if (k === 'tgeri') return onayla('Talebi geri çek', 'Talebin ve toplanan imzalar düşer.', 'Geri çek', true).then(function (t) { if (t) return yap(b, function () { return rpc('mv_sehir_talep_geri_cek', { p_id: +d }); }, 'Talep geri çekildi.').then(function (r) { if (r) tazele(); }); });
    });
  }
  async function talepPenceresi() {
    var kat;
    try { kat = await rpc('sehir_eko_katalog'); } catch (err) { return bildir(hata(err), true); }
    var m = pencere('<h3>Belediyeden karar talep et</h3><p class="mo-not" style="margin-top:8px">Seçim ilinin belediye başkanından bir ekonomi kararı istersin. İlinin diğer milletvekilleri talebi imzalayabilir; imza çoğaldıkça başkanın reddetmesi zorlaşır. Başkan 72 saat içinde yanıtlar.</p>' +
      '<div class="mo-alan"><label for="moTK">İstenen karar</label><select id="moTK">' + (kat || []).map(function (k) { return '<option value="' + esc(k.kod) + '">' + esc((k.grup === 'faaliyet' ? 'Faaliyet · ' : 'Politika · ') + k.ad) + '</option>'; }).join('') + '</select></div>' +
      '<div id="moTO"></div>' +
      '<div class="mo-alan"><label for="moTG">Gerekçen</label><textarea id="moTG" maxlength="400" placeholder="Neden istiyorsun? Seçmenin de okuyacak. (En az 20 karakter)"></textarea></div>' +
      '<button type="button" class="btn altin" id="moEvet">Talebi ver ve imzala</button><button type="button" class="btn ikinci" id="moHayir">Vazgeç</button>');
    var sel = m.querySelector('#moTK'), oz = m.querySelector('#moTO');
    var goster = function () { var k = (kat || []).filter(function (z) { return z.kod === sel.value; })[0]; oz.innerHTML = k ? '<p class="mo-kucuk">' + esc(k.aciklama) + '</p>' + artiEksi(k) + etkiCipleri(k) : ''; };
    sel.onchange = goster; goster();
    m.querySelector('#moHayir').onclick = modalKapat;
    m.querySelector('#moEvet').onclick = async function () {
      var r = await yap(this, function () { return rpc('mv_sehir_talep_ac', { p_kod: sel.value, p_gerekce: m.querySelector('#moTG').value }); }, 'Talebin belediye başkanına iletildi.');
      if (r) { modalKapat(); tazele(); }
    };
  }

  /* =====================================================================
     MİLLETVEKİLİ MAKAM ODASI
     ===================================================================== */
  var mvC = { v: null, t: 0 };
  async function mvAl(taze) {
    if (!taze && mvC.v && Date.now() - mvC.t < 20e3) return mvC.v;
    var v = await rpc('mv_makam'); mvC.v = v; mvC.t = Date.now(); if (v) saatAyar(v.zaman); return v;
  }
  var AJ_AD = { hb: 'Halk buluşması', randevu: 'Randevu', heyet: 'Heyet görüşmesi', ziyaret: 'Ziyaret', gk: 'Genel Kurul' };
  var ZT_AD = { esnaf: 'Esnaf ziyareti', halk: 'Halk ziyareti', stk: 'STK ziyareti', teskilat: 'Teşkilat ziyareti' };
  function ajandaHtml(l, sinir) {
    l = (l || []).slice(0, sinir || 99);
    if (!l.length) return '<div class="mo-kutu">' + bos('Önümüzdeki 10 günde planlı bir şey yok.') + '</div>';
    // Aynı ilde, 60 dakika içinde başka vekilin buluşması varsa uyar
    var cakisma = function (a) {
      if (!a.benim || a.tur !== 'hb') return '';
      var c = l.filter(function (b) { return b !== a && !b.benim && (b.tur === 'hb' || b.tur === 'ziyaret') && Math.abs(new Date(b.bas) - new Date(a.bas)) < 3600e3; })[0];
      return c ? ' · Dikkat: aynı saatte ' + (c.kim || 'başka bir vekil') + ' de sahada' : '';
    };
    return '<div class="mo-kutu sik">' + l.map(function (a) {
      var tur = a.tur === 'ziyaret' ? (ZT_AD[a.ztur] || 'Ziyaret') : (AJ_AD[a.tur] || a.tur);
      var canli = new Date(a.bas).getTime() <= simdiMs();
      return '<button type="button" class="mo-tk' + (a.benim ? ' benim' : '') + '" data-mo="aj:' + a.tur + ':' + a.id + '"><span class="mo-tk-gun"><b>' + gunNo(a.bas) + '</b><small>' + esc(ayKisa(a.bas)) + '</small></span>' +
        '<span class="o"><b>' + esc(a.baslik || tur) + '</b><small>' + saat(a.bas) + ' · ' + esc(tur) + (a.tur !== 'gk' ? (a.benim ? ' · senin' : '') + (a.kim ? ' · ' + esc(a.kim) : '') : '') + (canli ? ' · ŞU AN' : ' · ' + kalan(a.bas) + ' sonra') + esc(cakisma(a)) + '</small></span></button>';
    }).join('') + '</div>';
  }
  function mvIsler(v) {
    var i = v.isler || {}, l = [];
    if (i.devamsizlik) l.push(['kriz', 'Devamsızlık uyarısı aldın', 'Genel Kurul yoklamalarına katılmazsan vekilliğin düşebilir.', 'git:salon', '', 'acil']);
    if (i.oylama) l.push(['oy', i.oylama + ' kanunda oyun bekleniyor', i.oylama_ilk ? '"' + i.oylama_ilk.baslik + '" · ' + kalan(i.oylama_ilk.oy_bit) + ' kaldı' : 'Oylamadaki teklifler', 'git:yasama', i.oylama, 'acil']);
    if (i.randevu) l.push(['takvim', i.randevu + ' kişi senden randevu istiyor', 'Kabul et, başka saat öner ya da reddet.', 'git:randevu', i.randevu, 'orta']);
    if (i.hb_soru) l.push(['soru', i.hb_soru + ' halk sorusu yanıt bekliyor', 'Yanıtla ya da soru önergesi olarak Meclis\'e taşı.', 'masa:saha', i.hb_soru, 'orta']);
    if (i.ziyaret_talep) l.push(['megafon', i.ziyaret_talep + ' ziyaret talebi yanıtsız', 'Esnaf ve STK\'ların ilettiği talepler.', 'masa:saha', i.ziyaret_talep, 'orta']);
    if (i.sehir_talep) l.push(['imza', i.sehir_talep + ' şehir talebi imzanı bekliyor', 'İlinin vekilleri belediyeden karar istedi.', 'masa:bolge', i.sehir_talep, '']);
    if (i.not) l.push(['defter', 'Defterinde ' + i.not + ' açık not var', 'Çalışma masandaki yapılacaklar.', 'masa:defter', i.not, '']);
    if (!l.length) return '<div class="mo-kutu"><p class="mo-not">Masanda bekleyen iş yok.</p></div>';
    return '<div class="mo-kutu sik">' + l.map(function (x) { return satir(x[0], x[1], x[2], x[3], x[4], x[5]); }).join('') + '</div>';
  }
  async function mvMakamEkrani() {
    bekle('Makam Odası');
    var v;
    try { v = await mvAl(true); } catch (err) { return hataEkrani('Makam Odası', err); }
    if (!v || !v.vekil) return hataEkrani('Makam Odası', new Error('Makam odası yalnız görevdeki milletvekillerine açıktır.'));
    var km = v.kimlik || {}, dn = v.donem || {}, gr = (v.gorevler || []).filter(function (x) { return x; });
    var h = antet('Türkiye Büyük Millet Meclisi', v.il + ' Milletvekili', km.ad || '', (km.kisa || 'Bağımsız') + (gr.length ? ' · ' + gr.join(' · ') : ''), null, null, km.renk) +
      '<div id="moKarne"></div>';
    h += '<div class="mo-sayilar">' + sayiKaro(sayi(dn.kanun_teklif), 'Kanun teklifin') + sayiKaro(sayi(dn.soru), 'Soru önergen') + sayiKaro(sayi(dn.hb), 'Halk buluşman') + sayiKaro(sayi(dn.gorusme), 'Görüşmen') + '</div>';
    h += bas('Masandaki işler') + mvIsler(v);
    var i = v.isler || {}, bg = v.bolge || {};
    h += bas('Çalışma masaları') + '<div class="mo-masalar">' +
      masa('masa:yasama', 'kanun', 'Yasama masası', 'Kanun teklifi, oylamalar, komisyonlar, Genel Kurul', i.oylama || '', true) +
      masa('masa:denetim', 'soru', 'Denetim masası', 'Soru önergesi, araştırma, genel görüşme') +
      masa('masa:bolge', 'harita', 'Seçim bölgem', v.il + ' · memnuniyet ' + sayi(bg.memnuniyet, 0), i.sehir_talep || '') +
      masa('masa:saha', 'megafon', 'Halk ve saha', 'Halk buluşması, ziyaret, ajanda', (i.hb_soru || 0) + (i.ziyaret_talep || 0) || '') +
      masa('masa:kulis', 'kisiler', 'Kulis', (v.il_vekilleri || []).length + ' il vekili · ' + sayi(v.vekil_sayisi) + ' milletvekili', i.randevu || '') +
      masa('masa:defter', 'defter', 'Defterim', 'Kişisel yapılacaklar', i.not || '') + '</div>';
    h += bas('Ajanda', (v.ajanda || []).length > 4 ? 'Tümü' : '', 'masa:saha') + ajandaHtml(v.ajanda, 4);
    var kok = ciz('Makam Odası', h);
    bagla(kok, mvTikla);
    // Karne sırası sonradan gelir (ayrı çağrı; ekranı bekletmez)
    rpc('tbmm_vekil_karne', { p_kad: null }).then(function (k) {
      var y = kok && kok.isConnected && kok.querySelector('#moKarne'); if (!y || !k || k.sira == null) return;
      y.innerHTML = '<button type="button" class="mo-sat" data-mo="git:karne" style="background:var(--panel);border:1px solid var(--line);border-radius:14px;padding:11px 12px;margin:0 0 12px">' + IK.yildiz +
        '<span class="o"><b>Vekil karnen: ' + sayi(k.puan, 1) + ' puan</b><small>' + sayi(k.toplam) + ' milletvekili arasında ' + sayi(k.sira) + '. sıradasın</small></span>' + IK.ok + '</button>';
    }).catch(function () {});
  }
  function mvTikla(k, d) {
    if (k === 'masa') return mvMasaAc(d);
    if (k === 'git') {
      if (d === 'yasama') { var f = g('meclisSekmeAc'); try { if (typeof sekmeAc === 'function') sekmeAc('meclis'); if (f) f('yasama'); } catch (_) {} return; }
      if (d === 'meclis') { try { sekmeAc('meclis'); } catch (_) {} return; }
      if (d === 'salon') return cagir('tbmmSalonAc');
      if (d === 'randevu') return cagir('randevuAc');
      if (d === 'karne') return cagir('tbmmVekilKarnesiAc');
      if (d === 'teklif') return ekranGit('kanunTeklifEkrani');
      if (d === 'hb') return cagir('tbmmHalkBulusmalariAc');
      if (d === 'calisma') return cagir('tbmmMerkezAc');
      if (d === 'vitrin') { S.vitrinIl = (mvC.v && mvC.v.il_id) || null; return ac(vitrinEkrani); }
      if (d === 'fezleke') return cagir('mvSucDuyurusu');
      if (d === 'baskan' || d === 'vali') { var kk = mvC.v && mvC.v.bolge && mvC.v.bolge[d]; if (kk) return kisiPenceresi(kk, d === 'baskan' ? 'bel' : 'vali'); return; }
      if (window.tbmmMerkez && typeof window.tbmmMerkez.git === 'function') return window.tbmmMerkez.git(d);
      return yok();
    }
    if (k === 'aj') {
      var p = d.split(':');
      if (p[0] === 'gk') return cagir('tbmmSalonAc');
      if (p[0] === 'hb') return g('tbmmHalkBulusmaAc') ? cagir('tbmmHalkBulusmaAc', +p[1]) : cagir('tbmmHalkBulusmalariAc');
      return cagir('randevuDetay', +p[1]);
    }
    if (k === 'kisi') { var kisi = kisiBul(d); if (kisi) kisiPenceresi(kisi, 'mv'); return; }
    if (k === 'hbsoru') return g('tbmmHalkBulusmaAc') ? cagir('tbmmHalkBulusmaAc', +d) : cagir('tbmmHalkBulusmalariAc');
    if (k === 'ztalep') return cagir('randevuDetay', +d);
    if (k === 'yenitalep') return talepPenceresi();
  }
  function kisiBul(kad) {
    var v = mvC.v || {}, l = (v.il_vekilleri || []).concat(S.vekiller || []);
    for (var i = 0; i < l.length; i++) if (l[i].kad === kad) return l[i];
    return null;
  }
  // Bir vekile / makama dokununca: profil, görüşme iste, karne
  function kisiPenceresi(k, sifat) {
    var ad = k.ad || k.kad;
    var m = pencere('<h3>' + esc(ad) + '</h3><p class="mo-not" style="margin-top:6px">' + esc(sifat === 'bel' ? 'Belediye Başkanı' : sifat === 'vali' ? 'Vali' : (k.il ? k.il + ' Milletvekili' : 'Milletvekili')) + (k.kisa ? ' · ' + esc(k.kisa) : '') + (k.son ? ' · ' + esc(once(k.son)) : '') + '</p>' +
      '<button type="button" class="btn altin" data-k="gorusme">Görüşme iste (15 dakika, ikinize özel)</button>' +
      '<button type="button" class="btn ikinci" data-k="profil">Profilini aç · özel mesaj</button>' +
      (sifat === 'mv' ? '<button type="button" class="btn ikinci" data-k="karne">Vekil karnesi</button>' : '') +
      '<button type="button" class="btn ikinci" data-k="kapat">Kapat</button>');
    m.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('[data-k]'); if (!b) return;
      var kod = b.getAttribute('data-k'); modalKapat();
      if (kod === 'gorusme') return g('randevuIste') ? window.randevuIste(k.kad, sifat) : yok();
      if (kod === 'profil') return g('oyuncuKart') ? window.oyuncuKart(k.kad) : yok();
      if (kod === 'karne') return cagir('tbmmVekilKarnesiAc', k.kad);
    });
  }
  function mvMasaAc(kod) { ac(function () { return mvMasaEkrani(kod); }); }
  async function mvMasaEkrani(kod) {
    var AD = { yasama: 'Yasama Masası', denetim: 'Denetim Masası', bolge: 'Seçim Bölgem', saha: 'Halk ve Saha', kulis: 'Kulis', defter: 'Defterim' };
    bekle(AD[kod] || 'Makam Odası');
    var v;
    try { v = await mvAl(false); } catch (err) { return hataEkrani(AD[kod] || 'Makam Odası', err); }
    if (!v || !v.vekil) return hataEkrani(AD[kod] || 'Makam Odası', new Error('Makam odası yalnız görevdeki milletvekillerine açıktır.'));
    var i = v.isler || {}, tk = v.takip || {}, bg = v.bolge || {}, h = '';
    if (kod === 'yasama') {
      h += '<div class="mo-kutu"><p class="mo-not">Kanun yapmak milletvekilinin asıl işidir. Teklifini hazırla, komisyonda savun, Genel Kurul\'da oyunu kullan.</p></div><div class="mo-kutu sik">' +
        satir('oy', i.oylama ? i.oylama + ' kanunda oyun bekleniyor' : 'Oylamadaki kanunlar', i.oylama_ilk ? '"' + i.oylama_ilk.baslik + '" · ' + kalan(i.oylama_ilk.oy_bit) + ' kaldı' : 'Görüşülen ve oylanan teklifler', 'git:yasama', i.oylama || '', i.oylama ? 'acil' : '') +
        satir('kanun', 'Kanun teklifi ver', 'Yeni bir teklif hazırla; imzaya ve komisyona gider', 'git:teklif') +
        satir('kisiler', 'Komisyonlar', '19 ihtisas komisyonu: üye ol, rapor yaz', 'git:kom') +
        satir('salon', 'Genel Kurul salonu', 'Her akşam 21.00: yoklama, söz, oylama', 'git:salon') +
        satir('defter', 'Tutanak arşivi', 'Geçmiş birleşimler', 'git:arsiv') +
        satir('yildiz', 'Vekil karnem', 'Devam, konuşma, teklif ve oylama puanın', 'git:karne') + '</div>';
    } else if (kod === 'denetim') {
      h += '<div class="mo-kutu"><p class="mo-not">Hükümeti denetlemenin yolları: yazılı soru önergesi, genel görüşme, Meclis araştırması ve suç duyurusu.</p></div><div class="mo-kutu sik">' +
        satir('soru', 'Soru önergeleri', 'Bakana yazılı soru sor; 15 günde cevap', 'git:soru') +
        satir('megafon', 'Genel görüşme', 'Önerge ver ya da imzala', 'git:gg') +
        satir('karne', 'Meclis araştırması', 'Araştırma komisyonu kur, rapor yaz', 'git:ar') +
        satir('zarf', 'Dilekçeler', 'Vatandaşın TBMM\'ye yazdıkları', 'git:dil') +
        (g('mvSucDuyurusu') ? satir('kriz', 'Suç duyurusu', 'Bir vekil hakkında dokunulmazlık dosyası', 'git:fezleke') : '') + '</div>';
      h += bas('Bu dönem verdiğin soru önergeleri');
      h += (tk.soru || []).length ? '<div class="mo-kutu sik">' + tk.soru.map(function (s) {
        return '<button type="button" class="mo-sat" data-mo="git:soru">' + IK.soru + '<span class="o"><b>' + esc(s.konu) + '</b><small>' + esc(s.bakanlik || '') + ' · ' + gunSaat(s.zaman) + '</small></span><span class="mo-cip ' + (s.yanit ? 'y' : 's') + '">' + (s.yanit ? 'Cevaplandı' : 'Bekliyor') + '</span></button>';
      }).join('') + '</div>' : '<div class="mo-kutu">' + bos('Bu dönem soru önergesi vermedin.') + '</div>';
    } else if (kod === 'bolge') {
      h += '<div class="mo-sayilar">' + sayiKaro(sayi(bg.memnuniyet, 1), 'Halk memnuniyeti', bg.memnuniyet >= 60 ? 'mo-yes' : bg.memnuniyet >= 40 ? 'mo-sar' : 'mo-kir') + sayiKaro(sayi(bg.gelisim, 1), 'Gelişmişlik') +
        sayiKaro(sayi(bg.karne, 1), 'Belediye karnesi') + sayiKaro(sayi(bg.oyuncu), 'Son 7 günde aktif seçmen') + '</div>';
      h += bas(v.il + ' yöneticileri') + '<div class="mo-kutu sik">' +
        (bg.baskan ? kisiSatir(bg.baskan, 'Belediye Başkanı' + (bg.baskan.kisa ? ' · ' + bg.baskan.kisa : '') + ' · ' + once(bg.baskan.son), 'git:baskan') : '<div class="mo-sat">' + IK.belediye + '<span class="o"><b>Belediye başkanı yok</b><small>Makam boş</small></span></div>') +
        (bg.vali ? kisiSatir(bg.vali, 'Vali · ' + once(bg.vali.son), 'git:vali') : '<div class="mo-sat">' + IK.kisi + '<span class="o"><b>Vali atanmamış</b><small>Makam boş</small></span></div>') + '</div>';
      h += bas('Şehir ekonomisi', 'İlin vitrini', 'git:vitrin') + '<div class="mo-kutu"><p class="mo-not">' + (bg.eko_karar ? 'Belediyenin yürürlükte <b style="color:var(--txt)">' + bg.eko_karar + '</b> ekonomi kararı var.' : 'Belediye henüz bir ekonomi kararı almadı.') +
        ' Seçmenin için bir karar gerekiyorsa başkandan talep et; ilinin diğer vekilleri de imzalasın.</p>' +
        (bg.eko_etki ? etkiCipleri({ etki: bg.eko_etki }) : '') +
        '<button type="button" class="btn altin" data-mo="yenitalep">Belediyeden karar talep et</button></div>';
      h += bas('İlindeki vekil talepleri');
      h += (tk.sehir_talep || []).length ? tk.sehir_talep.map(function (t) { return talepKart(t, 'vekil'); }).join('') : '<div class="mo-kutu">' + bos('Bekleyen talep yok.') + '</div>';
    } else if (kod === 'saha') {
      h += '<div class="mo-kutu"><p class="mo-not">Sahayı buradan koordine edersin: kendi buluşmaların ve ilindeki diğer vekillerin programı aynı takvimde. Çakışmayı önle, seçmeni yorma.</p>' +
        '<div class="mo-iki"><button type="button" class="btn altin" data-mo="git:hb">Halk buluşması planla</button><button type="button" class="btn ikinci" data-mo="git:randevu">Esnaf / STK ziyareti planla</button></div>' +
        '<p class="mo-kucuk">Halk buluşması: günde 1, haftada 3; Genel Kurul saatinde (20.00–23.00) yapılmaz. Son 30 günde ilinde ' + sayi(bg.hb_30) + ' buluşma yapıldı.</p></div>';
      h += bas('Ortak takvim · ' + v.il) + ajandaHtml(v.ajanda);
      h += bas('Yanıt bekleyen halk soruları');
      h += (tk.hb_soru || []).length ? '<div class="mo-kutu sik">' + tk.hb_soru.map(function (q) {
        return '<button type="button" class="mo-sat orta" data-mo="hbsoru:' + q.bulusma + '">' + IK.soru + '<span class="o"><b>' + esc(q.metin) + '</b><small>' + esc(q.soran || '') + ' · ' + gunSaat(q.zaman) + (q.begeni ? ' · ' + q.begeni + ' beğeni' : '') + '</small></span>' + IK.ok + '</button>';
      }).join('') + '</div>' : '<div class="mo-kutu">' + bos('Yanıtsız soru yok.') + '</div>';
      h += bas('Ziyaretlerde iletilen talepler');
      var ZD = { acik: ['Yanıtsız', 'k'], not_alindi: ['Not alındı', 's'], takipte: ['Takipte', 'a'] };
      h += (tk.ziyaret_talep || []).length ? '<div class="mo-kutu sik">' + tk.ziyaret_talep.map(function (q) {
        var zd = ZD[q.durum] || [q.durum, ''];
        return '<button type="button" class="mo-sat" data-mo="ztalep:' + q.gorusme + '">' + IK.megafon + '<span class="o"><b>' + esc(q.metin) + '</b><small>' + esc(q.soran || '') + (q.destek ? ' · ' + q.destek + ' destek' : '') + '</small></span><span class="mo-cip ' + zd[1] + '">' + zd[0] + '</span></button>';
      }).join('') + '</div>' : '<div class="mo-kutu">' + bos('Takip edilecek talep yok.') + '</div>';
    } else if (kod === 'kulis') {
      h += '<div class="mo-kutu"><p class="mo-not">Kulis, vekillerin birbirini bulduğu yerdir. Bir isme dokun: ikinize özel 15 dakikalık görüşme iste, profilinden özel mesaj at ya da karnesine bak.</p>' +
        '<button type="button" class="btn ikinci" data-mo="git:randevu">Randevu defterim' + (i.randevu ? ' · ' + i.randevu + ' bekleyen talep' : '') + '</button></div>';
      h += bas(v.il + ' milletvekilleri');
      h += (v.il_vekilleri || []).length ? '<div class="mo-kutu sik">' + v.il_vekilleri.slice(0, 40).map(function (k) {
        return kisiSatir(k, (k.kisa || 'Bağımsız') + ((k.gorevler || []).length ? ' · ' + k.gorevler.join(' · ') : '') + ' · ' + once(k.son), 'kisi:' + k.kad);
      }).join('') + '</div>' + ((v.il_vekilleri || []).length > 40 ? '<p class="mo-kucuk" style="margin:-4px 2px 0">En son oyuna giren 40 vekil gösteriliyor; diğerlerini aşağıdan ara.</p>' : '') : '<div class="mo-kutu">' + bos('İlinin tek milletvekili sensin.') + '</div>';
      h += bas('Bütün milletvekilleri') + '<div class="mo-kutu"><input class="mo-giris" id="moKA" type="search" placeholder="Ad, il ya da parti yaz" autocomplete="off" value="' + esc(S.kulisAra) + '" aria-label="Milletvekili ara"><div id="moKL" style="margin-top:6px"></div></div>';
    } else if (kod === 'defter') {
      h += '<div class="mo-kutu"><p class="mo-not">Çalışma masandaki kişisel defterin. Yalnız sen görürsün.</p>' +
        '<div class="mo-alan"><label for="moNot">Yeni not</label><input id="moNot" maxlength="300" placeholder="Örn. Esnaf odası başkanından randevu iste" autocomplete="off"></div>' +
        '<button type="button" class="btn altin" data-mo="notekle">Deftere ekle</button></div>';
      h += (v.notlar || []).length ? '<div class="mo-kutu sik">' + v.notlar.map(function (n) {
        return '<div class="mo-defter' + (n.tamam ? ' bitti' : '') + '"><button type="button" class="' + (n.tamam ? 'tm' : '') + '" data-mo="notisaret:' + n.id + ':' + (n.tamam ? 0 : 1) + '" aria-label="' + (n.tamam ? 'Yeniden aç' : 'Tamamlandı') + '">' + IK.tik + '</button><p>' + esc(n.metin) + '</p><button type="button" data-mo="notsil:' + n.id + '" aria-label="Sil">' + IK.cop + '</button></div>';
      }).join('') + '</div>' : '<div class="mo-kutu">' + bos('Defterin boş.') + '</div>';
    }
    var kok = ciz(AD[kod] || 'Makam Odası', h);
    bagla(kok, function (k, d, b) {
      if (k === 'notekle') { var inp = kok.querySelector('#moNot'); return yap(b, function () { return rpc('mv_not_ekle', { p_metin: inp.value }); }, 'Not eklendi.').then(function (r) { if (r) { mvC.t = 0; tazele(); } }); }
      if (k === 'notisaret') { var p = d.split(':'); return yap(b, function () { return rpc('mv_not_isaret', { p_id: +p[0], p_tamam: p[1] === '1' }); }).then(function (r) { if (r) { mvC.t = 0; tazele(); } }); }
      if (k === 'notsil') return yap(b, function () { return rpc('mv_not_sil', { p_id: +d }); }, 'Not silindi.').then(function (r) { if (r) { mvC.t = 0; tazele(); } });
      if (k === 'timza') { var q = d.split(':'); return yap(b, function () { return rpc('mv_sehir_talep_imza', { p_id: +q[0], p_imza: q[1] === '1' }); }, q[1] === '1' ? 'Talebi imzaladın.' : 'İmzan geri alındı.').then(function (r) { if (r) { mvC.t = 0; tazele(); } }); }
      if (k === 'tgeri') return onayla('Talebi geri çek', 'Talebin ve toplanan imzalar düşer.', 'Geri çek', true).then(function (t) { if (t) return yap(b, function () { return rpc('mv_sehir_talep_geri_cek', { p_id: +d }); }, 'Talep geri çekildi.').then(function (r) { if (r) { mvC.t = 0; tazele(); } }); });
      if (k === 'yenitalep') { mvC.t = 0; return talepPenceresi(); }
      mvTikla(k, d);
    });
    if (kod === 'kulis') kulisBagla(kok);
  }
  // Kulis: bütün vekillerde arama (sunucuda aranır; en çok 30 sonuç)
  function kulisBagla(kok) {
    var inp = kok.querySelector('#moKA'), kutu = kok.querySelector('#moKL'), zm, sira = 0;
    function ara() {
      var q = inp.value.trim(); S.kulisAra = inp.value;
      if (q.length < 2) { S.vekiller = []; kutu.innerHTML = '<p class="mo-kucuk">En az 2 harf yaz.</p>'; return; }
      var no = ++sira;
      kutu.innerHTML = '<p class="mo-kucuk">Aranıyor…</p>';
      rpc('mv_kulis_ara', { p_ara: q }).then(function (l) {
        if (no !== sira || !kok.isConnected) return;
        S.vekiller = l || [];
        kutu.innerHTML = S.vekiller.length ? S.vekiller.map(function (k) { return kisiSatir(k, (k.il || '') + ' · ' + (k.kisa || 'Bağımsız') + ((k.gorevler || []).length ? ' · ' + k.gorevler.join(' · ') : '') + ' · ' + once(k.son), 'kisi:' + k.kad); }).join('') : '<p class="mo-kucuk">Eşleşen milletvekili yok.</p>';
      }).catch(function (err) { if (no === sira && kok.isConnected) kutu.innerHTML = '<p class="mo-kucuk">' + esc(hata(err)) + '</p>'; });
    }
    inp.addEventListener('input', function () { clearTimeout(zm); zm = setTimeout(ara, 350); });
    ara();
  }

  /* ---------- dışa açılan ---------- */
  function belMakamAc() { if (!makamVar('bel')) return bildir('Bu makam yalnız görevdeki belediye başkanlarına açıktır.', true); ac(belMakamEkrani); }
  function sehirEkoAc(sekme) { S.ekoSekme = sekme || 'ozet'; ac(sehirEkoEkrani); }
  function sehirEkoVitrinAc(il) { S.vitrinIl = il || null; ac(vitrinEkrani); }
  function mvMakamAc() { if (!makamVar('mv')) return bildir('Makam odası yalnız görevdeki milletvekillerine açıktır.', true); ac(mvMakamEkrani); }
  window.belMakamAc = belMakamAc;
  window.sehirEkoAc = sehirEkoAc;
  window.sehirEkoVitrinAc = sehirEkoVitrinAc;
  window.mvMakamAc = mvMakamAc;
  window.mvMasaAc = mvMasaAc;
  window.SO_MAKAM_ODALARI = { belMakamEkrani: belMakamEkrani, sehirEkoEkrani: sehirEkoEkrani, vitrinEkrani: vitrinEkrani, mvMakamEkrani: mvMakamEkrani, mvMasaEkrani: mvMasaEkrani };

  /* ---------- menü araması ---------- */
  function aramaEkle() {
    var ind = window.SO_MENU_ARAMA_INDEKSI; if (!ind) return false;
    var hedef = ind.siyaset || ind.devlet || ind.gundem; if (!hedef) return false;
    if (!hedef.some(function (x) { return x[1] === 'Şehir Ekonomisi'; })) {
      hedef.unshift(['📈', 'Şehir Ekonomisi', 'Belediyelerin ekonomi kararları, etkileri ve fırsat illeri', 'sehirEkoVitrinAc()', 'şehir ekonomi belediye karar politika festival fuar müşteri kuruluş gideri işyeri açma teşvik']);
      hedef.unshift(['🏛️', 'Milletvekili Makam Odası', 'Çalışma masaları, kulis, seçim bölgesi, ajanda', 'mvMakamAc()', 'milletvekili makam odası vekil kulis çalışma masası ajanda defter seçim bölgesi']);
      hedef.unshift(['🏙️', 'Belediye Başkanlığı Makamı', 'Şehir Ekonomi Masası ve bütün belediye işleri', 'belMakamAc()', 'belediye başkanlığı makamı şehir ekonomi masası politika faaliyet festival']);
    }
    return true;
  }
  if (!aramaEkle()) setTimeout(aramaEkle, 1800);
})();
