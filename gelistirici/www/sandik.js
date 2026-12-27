/* =====================================================================
   SANDIK — bütün seçimler tek panelde (28.11.2026)
   İstek (Ercan): "Seçim oylamaları Gündem kısmında oluyor. 'Sandık' diye bir buton olsun; panel açılıp orada
   rahatlıkla oy kullanılabilsin, seçim takvimi ve gerekli bilgiler orada olsun. Bunu diğer seçimlerde de
   olacak şekilde ayarla."
   Ne yapar:
     - Gündem'in en üstünde her zaman duran "Sandık" düğmesi (oyunu bekleyen sandık varsa kırmızı ve sayaçlı).
     - sandikAc() / sandikEkrani(): oyunu bekleyen sandıklar (tek dokunuşla oy pusulası), açık başvurular,
       aşama aşama seçim takvimi, sayım ve sonuçlar, seçmen kartı ve bilinmesi gereken kurallar.
     - Kapsam: genel seçim, Cumhurbaşkanlığı (1. ve 2. tur), belediye, bütün ön seçimler, kurultay (durum → takvim)
       + il kongresi, parti Disiplin Kurulu, ticaret odası, dernek genel kurulu, baro, Meclis içi seçimler ve
       halk oylaması (sunucu: public.sandik_ozet, sql/zz_20261128_sandik_ozet.sql).
     - Oy verdikten sonra, sırada bekleyen başka sandık varsa aynı ekranda "Sıradaki oy" düğmesi.
   Oy kuralları ve oy pusulaları DEĞİŞMEZ: her seçim kendi ekranı ve kendi sunucu denetimiyle oy alır;
   Sandık yalnızca toplar ve yönlendirir. Sunucuda sandik_ozet yoksa (eski kurulum) takvim seçimleriyle çalışır.
   gundem_yayin_makam.js bu modülün sandikGundemHtml() çıktısını Gündem'in üstüne yerleştirir.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_SANDIK_V1) return;
  window.SO_SANDIK_V1 = true;

  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hataYaz = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var simdiMs = function () { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } };
  var ms = function (x) { if (x == null || x === '') return null; var n = typeof x === 'number' ? x : new Date(x).getTime(); return isFinite(n) ? n : null; };
  var zaman = function (t) { try { return typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var saat = function (t) { try { return typeof saatYaz === 'function' ? saatYaz(t) : new Date(t).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var gunYaz = function (t) { try { return typeof tarih === 'function' ? tarih(t) : new Date(t).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }); } catch (_) { return ''; } };
  var kal = function (m) { try { return typeof kalan === 'function' ? kalan(m) : ''; } catch (_) { return ''; } };
  var ayniGun = function (a, b) { return gunYaz(a) === gunYaz(b); };
  var aralik = function (a, b) { return !a ? '' : !b ? zaman(a) : ayniGun(a, b) ? gunYaz(a) + ' ' + saat(a) + '–' + saat(b) : zaman(a) + ' – ' + zaman(b); };
  var ac = function (fn) { if (typeof ekranAc === 'function') ekranAc(fn); else fn(); };
  var durum = function () { try { return (typeof D !== 'undefined' && D && D.durum) || null; } catch (_) { return null; } };
  var fn = function (ad) { try { return typeof window[ad] === 'function' ? window[ad] : null; } catch (_) { return null; } };
  var IK = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 11h16v9H4zM8 11V4h8v7M10 7h4"/></svg>';

  var S = { ozet: null, ozetAt: 0, verilen: {}, kayit: {}, zamanlayici: null };

  /* ---------- stil ---------- */
  function css() {
    if (document.getElementById('sn-css')) return;
    var s = document.createElement('style'); s.id = 'sn-css';
    s.textContent = [
      '.so-sandik-giris{margin:6px 0 14px}',
      '.sn-giris{display:flex;align-items:center;gap:12px;width:100%;min-width:0;box-sizing:border-box;min-height:68px;padding:12px 14px;border-radius:18px;border:1px solid var(--line2,rgba(164,184,255,.19));background:linear-gradient(135deg,#1d2a5c 0%,#262057 100%);color:var(--txt,#eef1f8);font:inherit;text-align:left;cursor:pointer}',
      '.sn-giris:active{transform:scale(.992)}',
      '.sn-giris.acik{background:linear-gradient(135deg,#7a1f2b 0%,#4a1a3f 100%);border-color:rgba(255,116,121,.55);box-shadow:0 0 0 0 rgba(240,69,75,.5);animation:snNabiz 2.2s ease-out infinite}',
      '@keyframes snNabiz{0%{box-shadow:0 0 0 0 rgba(240,69,75,.45)}70%{box-shadow:0 0 0 10px rgba(240,69,75,0)}100%{box-shadow:0 0 0 0 rgba(240,69,75,0)}}',
      '@media(prefers-reduced-motion:reduce){.sn-giris.acik{animation:none}}',
      '.sn-g-ik{flex:none;width:44px;height:44px;border-radius:13px;display:flex;align-items:center;justify-content:center;background:rgba(255,255,255,.1)}.sn-g-ik svg{width:25px;height:25px}',
      '.sn-g-orta{flex:1;min-width:0}.sn-g-orta b{display:block;font-size:17px;font-weight:850;line-height:1.2}.sn-g-orta small{display:block;font-size:13.5px;line-height:1.4;opacity:.9;margin-top:3px;overflow-wrap:anywhere}',
      '.sn-g-sag{flex:none;display:flex;flex-direction:column;align-items:flex-end;gap:2px;max-width:38%}',
      '.sn-g-sag .sn-say{font-family:var(--disp,inherit);font-variant-numeric:tabular-nums;font-weight:700;font-size:17px;white-space:nowrap}',
      '.sn-g-sag .sn-et{font-size:11.5px;opacity:.85;text-align:right;line-height:1.25}',
      '.sn-g-cip{display:inline-flex;align-items:center;gap:6px;padding:5px 10px;border-radius:999px;background:#f0454b;color:#fff;font-size:13px;font-weight:850;white-space:nowrap}',
      '.sn-g-cip:before{content:"";width:7px;height:7px;border-radius:50%;background:#fff;animation:snGoz 1.3s infinite}@keyframes snGoz{0%,100%{opacity:1}50%{opacity:.25}}',
      '.sn-g-ok{flex:none;font-size:24px;opacity:.7}',
      '.sn-ust{border-radius:18px;padding:16px;margin-bottom:12px;background:linear-gradient(135deg,#1d2a5c 0%,#2a1f4d 60%,#3a1c38 100%);border:1px solid rgba(164,184,255,.18)}',
      '.sn-ust.acik{background:linear-gradient(135deg,#7a1f2b 0%,#4a1a3f 70%,#2a1f4d 100%);border-color:rgba(255,116,121,.45)}',
      '.sn-ust h2{display:flex;align-items:center;gap:9px;font-size:21px;font-weight:900;margin:0 0 6px;line-height:1.2}.sn-ust h2 svg{width:24px;height:24px;flex:none}',
      '.sn-ust p{font-size:14.5px;line-height:1.5;margin:4px 0 0;opacity:.94}',
      '.sn-ozet{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:7px;margin-top:12px}',
      '.sn-ozet div{border-radius:12px;background:rgba(255,255,255,.08);padding:8px 6px;text-align:center;min-width:0}',
      '.sn-ozet b{display:block;font-family:var(--disp,inherit);font-size:22px;line-height:1.1}.sn-ozet span{display:block;font-size:12px;line-height:1.3;opacity:.88;margin-top:2px;overflow-wrap:anywhere}',
      '.sn-kart{border-radius:16px;padding:14px;margin-bottom:10px;background:var(--panel,#151e3d);border:1px solid var(--line,rgba(164,184,255,.1));border-left:4px solid var(--panel3,#283563)}',
      '.sn-kart.oy{border-left-color:var(--al,#f0454b);background:linear-gradient(90deg,rgba(240,69,75,.11),var(--panel,#151e3d) 60%)}',
      '.sn-kart.tamam{border-left-color:var(--good,#34c98a)}.sn-kart.kapali{border-left-color:var(--warn,#f2b33d)}',
      '.sn-k-bas{display:flex;align-items:flex-start;justify-content:space-between;gap:8px}.sn-k-bas b{font-size:16.5px;line-height:1.3;overflow-wrap:anywhere;min-width:0}',
      '.sn-k-alt{font-size:14px;line-height:1.45;color:var(--txt2,#c9d1e6);margin-top:4px;overflow-wrap:anywhere}',
      '.sn-k-sure{display:flex;align-items:baseline;gap:8px;flex-wrap:wrap;margin-top:8px}.sn-k-sure .sn-say{font-family:var(--disp,inherit);font-variant-numeric:tabular-nums;font-weight:700;font-size:26px;line-height:1.05}.sn-k-sure span{font-size:13.5px;color:var(--mut,#98a4c4)}',
      '.sn-btn{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;min-width:0;box-sizing:border-box;min-height:50px;margin-top:10px;padding:12px 14px;border-radius:13px;border:0;background:var(--al,#f0454b);color:#fff;font:inherit;font-size:16px;font-weight:850;line-height:1.25;cursor:pointer;text-align:center}',
      '.sn-btn svg{width:21px;height:21px;flex:none}.sn-btn:active{transform:scale(.99)}',
      '.sn-btn.ikinci{background:var(--panel2,#1d2850);color:var(--txt,#eef1f8);font-weight:750}',
      '#snMeclis .liste-satir{min-height:56px;gap:10px}#snMeclis .liste-satir .orta{min-width:0;overflow-wrap:anywhere}#snMeclis .liste-satir button.rozet{flex:none;min-height:48px;min-width:88px;padding:0 16px;font:inherit;font-size:15px;font-weight:800;border-radius:13px;justify-content:center}',
      '.sn-ara{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:48px;margin:0 0 10px;padding:10px 14px;border-radius:13px;border:1px solid var(--line2,rgba(164,184,255,.19));background:var(--panel,#151e3d);color:var(--txt,#eef1f8);font:inherit;font-size:16px;color-scheme:dark}',
      '.sn-btn.cizgi{background:transparent;color:var(--ink2,#a895ff);box-shadow:inset 0 0 0 1.5px rgba(168,149,255,.55)}',
      '.sn-iyi{color:#7fe0a6;font-weight:800}.sn-uyari{color:#f2c46d}',
      '.sn-not{font-size:14px;line-height:1.5;margin-top:8px;padding:9px 11px;border-radius:11px;background:rgba(242,179,61,.1);color:#f4d28c;overflow-wrap:anywhere}',
      '.sn-tk{border-radius:16px;padding:14px;margin-bottom:10px;background:var(--panel,#151e3d);border:1px solid var(--line,rgba(164,184,255,.1))}',
      '.sn-tk>b{display:block;font-size:17px;line-height:1.3;overflow-wrap:anywhere}.sn-tk>small{display:block;font-size:13.5px;color:var(--mut,#98a4c4);margin-top:3px;line-height:1.4}',
      '.sn-as{display:flex;gap:10px;padding:10px 0;border-top:1px solid var(--line,rgba(164,184,255,.1))}.sn-as:first-of-type{margin-top:10px}',
      '.sn-as i{flex:none;width:12px;height:12px;border-radius:50%;margin-top:5px;background:var(--panel3,#283563);border:2px solid var(--line2,rgba(164,184,255,.19))}',
      '.sn-as.acik i{background:var(--al,#f0454b);border-color:#ff9ea1;animation:snGoz 1.3s infinite}.sn-as.tamam i{background:var(--good,#34c98a);border-color:#34c98a}',
      '.sn-as .o{flex:1;min-width:0}.sn-as .o b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.sn-as .o span{display:block;font-size:13.5px;color:var(--mut,#98a4c4);line-height:1.4;margin-top:2px;overflow-wrap:anywhere}',
      '.sn-as.tamam .o b{opacity:.7}',
      '.sn-as .d{flex:none;max-width:36%;text-align:right;font-size:12.5px;color:var(--mut,#98a4c4);line-height:1.3}.sn-as .d em{display:block;font-style:normal;font-family:var(--disp,inherit);font-variant-numeric:tabular-nums;font-weight:700;font-size:15.5px;color:var(--txt,#eef1f8);white-space:nowrap}',
      '.sn-as.acik .d em{color:var(--al2,#ff7479)}.sn-as.tamam .d{color:#7fe0a6}',
      '.sn-satir{display:flex;align-items:center;gap:10px;width:100%;min-width:0;box-sizing:border-box;min-height:54px;padding:10px 2px;border:0;border-bottom:1px solid var(--line,rgba(164,184,255,.1));background:none;color:inherit;font:inherit;text-align:left;cursor:pointer}',
      '.sn-satir:last-child{border-bottom:0}.sn-satir .o{flex:1;min-width:0}.sn-satir .o b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.sn-satir .o span{display:block;font-size:13.5px;color:var(--mut,#98a4c4);line-height:1.4;margin-top:2px;overflow-wrap:anywhere}',
      '.sn-satir .d{flex:none;font-size:13px;font-weight:800;color:var(--ink2,#a895ff);white-space:nowrap}',
      '.sn-bilgi{margin:0;padding:0;list-style:none}.sn-bilgi li{position:relative;padding:8px 0 8px 20px;font-size:14.5px;line-height:1.5;border-bottom:1px solid var(--line,rgba(164,184,255,.1));overflow-wrap:anywhere}.sn-bilgi li:last-child{border-bottom:0}',
      '.sn-bilgi li:before{content:"";position:absolute;left:3px;top:16px;width:7px;height:7px;border-radius:50%;background:var(--ink2,#a895ff)}',
      '.sn-sira{border-radius:16px;padding:14px;margin-bottom:12px;background:linear-gradient(135deg,rgba(240,69,75,.18),rgba(123,97,255,.14));border:1px solid rgba(255,116,121,.4)}',
      '.sn-sira b{display:block;font-size:16.5px;line-height:1.3}.sn-sira p{font-size:14px;line-height:1.45;margin:4px 0 0;opacity:.92}',
      '@media(max-width:345px){.sn-g-ik{width:38px;height:38px}.sn-g-orta b{font-size:16px}.sn-g-sag{max-width:34%}.sn-ozet b{font-size:19px}.sn-k-sure .sn-say{font-size:23px}}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------- kayıtlar: bütün seçimler tek biçimde ---------- */
  var PARTI_ICI = { mv_on: 1, cb_on: 1, bel_on: 1, kurultay: 1 };
  function takvimKurum(s, p) {
    if (s.ara_neden === 'mv_ara')   // 03.12.2026: başvuru süresince sunucu eski uygulama için tur'u mv_on bildirir   // 02.12.2026: ara seçim yalnız boş sandalyesi olan illerde
      return 'Yalnız boş milletvekilliği olan illerde · ' + (s.oy_engeli ? (p && p.il_ad ? p.il_ad + ' bu seçimde yok, oy kullanmazsın' : 'ilin bu seçimde yok') : (p && p.il_ad ? p.il_ad + ' seçmeni olarak oy kullanırsın' : 'ilinde oy kullanırsın'));
    if (s.tur === 'mv') return 'Türkiye geneli · ' + (p && p.il_ad ? p.il_ad + ' seçmeni olarak oy kullanırsın' : 'ilinin milletvekilleri');
    if (s.tur === 'cb' || s.tur === 'cb2') return 'Türkiye geneli · bütün seçmenler oy kullanır';
    if (s.tur === 'bel') return (p && p.il_ad ? p.il_ad + ' · ' : '') + 'il belediye başkanı seçimi';
    if (PARTI_ICI[s.tur]) return 'Parti içi seçim · ' + (p && p.parti ? (p.parti.kisa || 'partin') + ' üyeleri oy kullanır' : 'yalnız parti üyeleri oy kullanır');
    return '';
  }
  function kayitlar() {
    var d = durum(), p = (d && d.profil) || {}, t = simdiMs(), out = [];
    ((d && d.takvim) || []).forEach(function (s) {
      var T = (typeof TUR !== 'undefined' && TUR && TUR[s.tur]) || { ad: s.tur, kisa: s.tur };
      var ad; try { ad = typeof secimTakvimAdi === 'function' ? secimTakvimAdi(s) : esc(T.ad); } catch (_) { ad = esc(T.ad); }
      var asama = s.asama, obt = ms(s.oy_bit);
      if (asama === 'oy' && obt && t >= obt) asama = 'sayim';          // sayfa tazelenmeden sandık kapandıysa
      if (asama === 'basvuru' && s.tur === 'cb') asama = 'yakinda';     // GB'nin CB adayı kararı ayrı kartta
      out.push({
        k: 't' + Number(s.id), kaynak: 'takvim', s: s, tur: s.tur, adHtml: ad, kisa: T.kisa || T.ad, kurum: takvimKurum(s, p),
        asama: asama, basvuruBit: ms(s.basvuru_bit), oyBas: ms(s.oy_bas), oyBit: obt, sonuc: ms(s.sonuc_at),
        verdim: !!s.oy_verdim || !!S.verilen[s.id], engel: asama === 'oy' ? (s.oy_engeli || null) : null,
        adayim: !!(s.adayim || s.bagimsiz_adayim), katilim: s.katilim, basvurulabilir: !!T.aday && asama === 'basvuru'
      });
    });
    ((S.ozet && S.ozet.liste) || []).forEach(function (x) {
      var asama = x.asama === 'aday' ? 'basvuru' : x.asama === 'bekle' ? 'yakinda' : 'oy', obt = ms(x.oy_bit), ob = ms(x.oy_bas);
      if (obt && t >= obt) return;                                       // süresi dolmuş kayıt (önbellek) gösterilmez
      if (asama === 'basvuru' && ob && t >= ob) asama = 'oy_bekle';     // aday süresi doldu, sunucu henüz oylamaya geçirmedi
      out.push({
        k: String(x.kaynak).replace(/[^a-z_]/g, '') + Number(x.id), kaynak: x.kaynak, x: x, adHtml: esc(x.baslik), kisa: x.baslik, kurum: x.kurum || '',
        asama: asama, basvuruBit: ms(x.aday_bit), oyBas: ob, oyBit: obt, sonuc: null,
        verdim: !!x.oy_verdim, engel: x.engel || (x.oy_hakki === false ? 'Bu seçimde oy hakkın yok.' : null),
        adayim: !!x.adayim, adaySayisi: x.aday_sayisi, bekleyen: x.bekleyen
      });
    });
    S.kayit = {}; out.forEach(function (r) { S.kayit[r.k] = r; });
    return out;
  }
  var oyBekler = function (r) { return r.asama === 'oy' && !r.verdim && !r.engel; };
  function ozetSay(L) {
    var bekleyen = L.filter(oyBekler), acik = L.filter(function (r) { return r.asama === 'oy'; });
    var basvuru = L.filter(function (r) { return r.asama === 'basvuru' && (r.kaynak !== 'takvim' || r.basvurulabilir); });
    // Sıradaki sandık: partisiz oyuncuya parti içi seçimler "sıradaki" diye gösterilmez (oy kullanamaz).
    var d = durum(), partili = !!(d && d.profil && d.profil.parti), t = simdiMs();
    var sonraki = L.filter(function (r) { return r.oyBas && r.oyBas > t && (partili || r.kaynak !== 'takvim' || !PARTI_ICI[r.tur]); }).sort(function (a, b) { return a.oyBas - b.oyBas; })[0] || null;
    return { bekleyen: bekleyen, acik: acik, basvuru: basvuru, sonraki: sonraki };
  }

  /* ---------- Gündem'deki Sandık düğmesi ---------- */
  function girisIc(L) {
    var o = ozetSay(L), t = simdiMs(), orta, sag = '', cls = '';
    if (o.bekleyen.length) {
      var ilk = o.bekleyen.slice().sort(function (a, b) { return (a.oyBit || 9e15) - (b.oyBit || 9e15); })[0];
      cls = ' acik';
      orta = '<b>Sandık açık · oyunu kullan</b><small>' + (o.bekleyen.length === 1 ? esc(ilk.kisa) : o.bekleyen.length + ' sandık oyunu bekliyor') +
        (ilk.oyBit ? ' · ' + saat(ilk.oyBit) + '\'de kapanıyor' : '') + '</small>';
      sag = '<span class="sn-g-cip">Oy kullan</span>' + (ilk.oyBit ? '<span class="sn-say" data-an="' + ilk.oyBit + '">' + kal(ilk.oyBit - t) + '</span>' : '');
    } else if (o.acik.length) {
      var a0 = o.acik[0], hepsi = o.acik.every(function (r) { return r.verdim; });
      orta = '<b>Sandık</b><small>' + (hepsi ? '✓ Oyunu kullandın' : 'Sandık açık') + (a0.sonuc ? ' · sonuçlar ' + saat(a0.sonuc) + '\'de' : a0.oyBit ? ' · ' + saat(a0.oyBit) + '\'de kapanıyor' : '') +
        (o.basvuru.length ? ' · ' + o.basvuru.length + ' başvuru açık' : '') + '</small>';
      sag = a0.oyBit ? '<span class="sn-say" data-an="' + a0.oyBit + '">' + kal(a0.oyBit - t) + '</span><span class="sn-et">kapanışa</span>' : '';
    } else if (o.sonraki) {
      orta = '<b>Sandık</b><small>Sıradaki: ' + esc(o.sonraki.kisa) + ' · ' + zaman(o.sonraki.oyBas) + (o.basvuru.length ? ' · ' + o.basvuru.length + ' başvuru açık' : '') + '</small>';
      sag = '<span class="sn-say" data-an="' + o.sonraki.oyBas + '">' + kal(o.sonraki.oyBas - t) + '</span><span class="sn-et">sandığa</span>';
    } else {
      orta = '<b>Sandık</b><small>' + (o.basvuru.length ? o.basvuru.length + ' başvuru açık · ' : '') + 'Oy kullan, seçim takvimi ve sonuçlar</small>';
    }
    return '<button type="button" class="sn-giris' + cls + '" onclick="sandikAc()" aria-label="Sandık: oy kullan, seçim takvimi ve bilgiler">' +
      '<span class="sn-g-ik">' + IK + '</span><span class="sn-g-orta">' + orta + '</span>' + (sag ? '<span class="sn-g-sag">' + sag + '</span>' : '') + '<span class="sn-g-ok">›</span></button>';
  }
  window.sandikGundemHtml = function () {
    try {
      css();
      if (!durum()) return '';
      setTimeout(girisTazele, 0);
      return '<section class="so-sandik-giris" aria-label="Sandık">' + girisIc(kayitlar()) + '</section>';
    } catch (err) { if (window.console && console.warn) console.warn('Sandık girişi:', err); return ''; }
  };
  // Diğer seçimler (kongre, oda, dernek...) sunucudan gelince düğmeyi yerinde günceller. YUK önbelleği 60 sn.
  function ozetGetir() {
    if (typeof API === 'undefined' || !API || typeof API.rpc !== 'function') return Promise.resolve(S.ozet);
    return API.rpc('sandik_ozet').then(function (v) { if (v && Array.isArray(v.liste)) { S.ozet = v; S.ozetAt = Date.now(); } return S.ozet; })
      .catch(function () { if (Date.now() - S.ozetAt > 5 * 60e3) S.ozet = null; return S.ozet; });   // geçici hata: en çok 5 dk eski veri
  }
  window.SO_SANDIK_TEST_SIFIRLA = function () { S.ozet = null; S.ozetAt = 0; S.verilen = {}; };       // yalnız arayüz testi
  function girisTazele() {
    ozetGetir().then(function () {
      var kap = document.querySelector('#icerik>.so-sandik-giris'); if (!kap) return;
      var yeni = girisIc(kayitlar()); if (kap.innerHTML !== yeni) kap.innerHTML = yeni;
    });
  }

  /* ---------- yönlendirme: her seçim kendi oy ekranına ---------- */
  window.sandikGit = function (k) {
    var r = S.kayit[k]; if (!r) return;
    try {
      if (r.kaynak === 'takvim') { var id = Number(r.s.id); return ac(function () { return secimEkrani(id); }); }
      var x = r.x || {};
      if (r.kaynak === 'il_kongre') {
        if (fn('ilTeskilatEkrani')) return window.ilTeskilatEkrani(Number(x.parti_id), Number(x.il_id));
        if (typeof partiDetay === 'function') return ac(function () { return partiDetay(Number(x.parti_id)); });
      }
      if (r.kaynak === 'pdk' && fn('partiDisiplinEkrani')) return ac(function () { return window.partiDisiplinEkrani(Number(x.parti_id)); });
      if (r.kaynak === 'oda' && fn('ticaretOdasiEkrani')) return ac(function () { return window.ticaretOdasiEkrani(Number(x.il_id) > 0 ? Number(x.il_id) : undefined); });
      if (r.kaynak === 'dernek' && typeof sosDernekPanel === 'function') return ac(function () { return sosDernekPanel(Number(x.dernek_id)); });
      if (r.kaynak === 'baro' && fn('baroSekme')) return ac(function () { return window.baroSekme('secim'); });
      if (r.kaynak === 'meclis') { var mid = Number(x.id); return ac(function () { return meclisPusulaEkrani(mid); }); }
      if (r.kaynak === 'referandum' && typeof referandumEkrani === 'function') return ac(function () { return referandumEkrani(Number(x.id)); });
      if (typeof toast === 'function') toast('Bu seçimin ekranı henüz yüklenmedi. Sayfayı yenileyip yeniden dene.', true);
    } catch (err) { if (typeof toast === 'function') toast(hataYaz(err), true); }
  };
  window.sandikAc = function () { ac(sandikEkrani); };

  /* ---------- Meclis içi seçimin oy pusulası (27.12.2026) ----------
     Ercan: "Direkt seçime atsın bu Meclis'te oy kullan tuşu". Eskiden Meclis'in ana sayfası açılıyor, pusula görünmüyordu. */
  async function meclisPusulaEkrani(id) {
    css();
    var no = typeof D !== 'undefined' ? D._ekranNo : 0, ayni = function () { return typeof D === 'undefined' || D._ekranNo === no; };
    if (!document.getElementById('snMeclis') && typeof yukleniyor === 'function') yukleniyor('Oy pusulası');
    var tekrar = '<button type="button" class="sn-btn ikinci" onclick="meclisYenile()">Yenile</button>';
    var b;
    try { b = await API.rpc('meclis_baskanlik'); D._divan = b; }
    catch (err) { if (ayni()) iskelet('Oy pusulası', '<div class="kart"><div class="bos">' + esc(hataYaz(err)) + '</div>' + tekrar + '</div>', { geri: true }); return; }
    if (!ayni()) return;
    var s = ((b && b.secimler) || []).find(function (x) { return Number(x.id) === id; });
    if (!s) return iskelet('Oy pusulası', '<div class="kart"><div class="bos">Bu seçim sona erdi.</div></div>', { geri: true });
    var t = simdiMs(), bas = s.tur === 'baskan' ? ms(s.tur_bas || s.aday_bit) : ms(s.aday_bit), bit = ms(s.tur === 'baskan' ? s.tur_bit : s.oy_bit);
    var acik = s.durum === 'oylama' && t >= (bas || 0) && t < (bit || 0);
    var gorevler = s.tur === 'baskan' ? ['baskan'] : (s.bskv_hakki ? ['bskv'] : []).concat('grup_bskv');
    var bitti = acik && gorevler.every(function (g) { return (s.oylarim || []).indexOf(g) >= 0; });
    if (bitti) S.ozetAt = 0;                                  // Sandık'a dönünce "oyunu kullandın" görünsün
    var adaySay = (s.adaylar || []).filter(function (a) { return !a.elendi; }).length;
    var h = '<div id="snMeclis">';
    if (acik) h += '<div class="sn-ust' + (bitti ? '' : ' acik') + '"><h2>' + IK + '<span>' + (bitti ? '✓ Oyunu kullandın' : 'Oyunu kullan') + '</span></h2><p>' +
      (bitti ? 'Oyun sandıkta. Kime verdiğini kimse göremez.' : 'Adayın yanındaki <b>Oy ver</b> düğmesine dokun. Oyun gizlidir ve geri alınamaz.') + '</p>' +
      '<div class="sn-k-sure"><b class="sn-say" data-an="' + bit + '">' + kal(bit - t) + '</b><span>sonra kapanıyor · ' + saat(bit) + '</span></div></div>';
    if (adaySay > 8 && s.durum !== 'bitti') h += '<input id="snAdayAra" class="sn-ara" type="search" placeholder="Aday ara: ad, parti ya da il" aria-label="Aday ara" autocapitalize="off" autocomplete="off">';
    h += meclisSecimKart(s) + '<div class="bos" id="snAdayYok" hidden>Bu aramaya uyan aday yok.</div>';
    if (bitti) h += '<button type="button" class="sn-btn ikinci" onclick="geriGit()">Sandığa dön</button>';
    iskelet('Oy pusulası', h + '</div>', { geri: true });
    var ara = document.getElementById('snAdayAra');
    if (bitti) try { window.scrollTo(0, 0); } catch (_) {}
    if (ara) ara.oninput = function () {
      var q = ara.value.trim().toLocaleLowerCase('tr'), n = 0;
      document.querySelectorAll('#snMeclis .liste-satir').forEach(function (el) {
        var ad = el.querySelector('.orta'), uy = !q || (ad ? ad.textContent : '').toLocaleLowerCase('tr').indexOf(q) >= 0;
        el.style.display = uy ? '' : 'none'; if (uy) n++;
      });
      document.getElementById('snAdayYok').hidden = n > 0;
    };
    // Tur kapanınca pusula kendiliğinden yenilenir (sonuç ya da sıradaki tur)
    clearTimeout(S.pusulaZaman);
    if (acik && bit - t < 6 * 3600e3) S.pusulaZaman = setTimeout(function () { if (ayni() && document.getElementById('snMeclis')) meclisPusulaEkrani(id); }, bit - t + 5000 + Math.random() * 15000);
  }

  /* ---------- panel parçaları ---------- */
  var OY_DUGME = { takvim: 'Oy pusulasını aç', il_kongre: 'Kongrede oy kullan', pdk: 'Kurul için oy kullan', oda: 'Oda seçiminde oy kullan', dernek: 'Genel kurulda oy kullan', baro: 'Baro seçiminde oy kullan', meclis: 'Meclis\'te oy kullan', referandum: 'Sandığa git: Evet / Hayır' };
  function oyKarti(r) {
    var t = simdiMs();
    return '<div class="sn-kart oy"><div class="sn-k-bas"><b>' + r.adHtml + '</b><span class="rozet kirmizi">Sandık açık</span></div>' +
      (r.kurum ? '<div class="sn-k-alt">' + esc(r.kurum) + '</div>' : '') +
      (r.oyBit ? '<div class="sn-k-sure"><span class="sn-say" data-an="' + r.oyBit + '">' + kal(r.oyBit - t) + '</span><span>sonra kapanıyor · ' + saat(r.oyBit) + '</span></div>' : '') +
      (r.katilim != null ? '<div class="sn-k-alt">' + Number(r.katilim).toLocaleString('tr-TR') + ' oy kullanıldı' + (r.sonuc ? ' · sonuçlar ' + saat(r.sonuc) + '\'de' : '') + '</div>' : r.sonuc ? '<div class="sn-k-alt">Sonuçlar ' + saat(r.sonuc) + '\'de açıklanır</div>' : '') +
      (r.bekleyen > 1 ? '<div class="sn-k-alt">' + Number(r.bekleyen) + ' şirketin oyu bekliyor</div>' : '') +
      '<button type="button" class="sn-btn" onclick="sandikGit(\'' + r.k + '\')">' + IK + '<span>' + (OY_DUGME[r.kaynak] || 'Oy kullan') + '</span></button></div>';
  }
  function acikDigerKarti(r) {
    var t = simdiMs(), tamam = r.verdim;
    return '<div class="sn-kart ' + (tamam ? 'tamam' : 'kapali') + '"><div class="sn-k-bas"><b>' + r.adHtml + '</b>' +
      (tamam ? '<span class="rozet yesil">✓ Oyunu kullandın</span>' : '<span class="rozet">Oy kullanamıyorsun</span>') + '</div>' +
      (r.kurum ? '<div class="sn-k-alt">' + esc(r.kurum) + '</div>' : '') +
      '<div class="sn-k-alt">' + (r.oyBit ? 'Sandık ' + saat(r.oyBit) + '\'de kapanıyor (<span data-an="' + r.oyBit + '">' + kal(r.oyBit - t) + '</span>)' : 'Sandık açık') +
      (r.sonuc ? ' · sonuçlar ' + saat(r.sonuc) + '\'de' : '') + (r.katilim != null ? ' · ' + Number(r.katilim).toLocaleString('tr-TR') + ' oy kullanıldı' : '') + '</div>' +
      (!tamam && r.engel ? '<div class="sn-not">' + esc(r.engel) + '</div>' : '') +
      (tamam ? '<div class="sn-k-alt">Oyun gizlidir; kime verdiğini kimse göremez.</div>' : '') +
      '<button type="button" class="sn-btn ikinci" onclick="sandikGit(\'' + r.k + '\')">' + (tamam ? 'Seçim ekranını aç' : 'Adayları ve ayrıntıları gör') + '</button></div>';
  }
  function basvuruKarti(r) {
    var t = simdiMs();
    if (r.kaynak === 'takvim') {
      // Adaylık düğmeleri (aday ol, bağımsız adaylık, geri çek, bildirge) mevcut kartla aynen çalışsın.
      try { if (typeof olayKarti === 'function') { var h = olayKarti(r.s); if (h) return '<div id="sec' + Number(r.s.id) + '">' + h + '</div>'; } } catch (_) {}
      return '';
    }
    return '<div class="sn-kart"><div class="sn-k-bas"><b>' + r.adHtml + '</b><span class="rozet altin">' + (r.adayim ? '✓ Adaysın' : 'Adaylık açık') + '</span></div>' +
      (r.kurum ? '<div class="sn-k-alt">' + esc(r.kurum) + '</div>' : '') +
      '<div class="sn-k-alt">' + (r.asama === 'oy_bekle' ? 'Adaylık süresi doldu; oylama birazdan açılıyor.' :
        (r.basvuruBit ? 'Adaylık bitişi ' + zaman(r.basvuruBit) + ' (<span data-an="' + r.basvuruBit + '">' + kal(r.basvuruBit - t) + '</span>)' : 'Adaylık başvurusu açık')) +
      (r.oyBit ? ' · oylama ' + (r.oyBas ? aralik(r.oyBas, r.oyBit) : zaman(r.oyBit) + '\'e kadar') : '') +
      (r.adaySayisi != null ? ' · ' + Number(r.adaySayisi) + ' aday' : '') + '</div>' +
      '<button type="button" class="sn-btn cizgi" onclick="sandikGit(\'' + r.k + '\')">' + (r.adayim ? 'Adaylığını ve adayları gör' : 'Adayları gör / aday ol') + '</button></div>';
  }
  function takvimBolumu(L) {
    var d = durum(), tk = (d && d.takvim) || [], t = simdiMs(), h = '';
    try {
      if (typeof sahneSecimGruplari === 'function' && typeof sahneAsamalari === 'function' && typeof sahneGrupBasligi === 'function') {
        var gruplar = sahneSecimGruplari(tk).map(function (G) {
          var A = sahneAsamalari(G), son = A.length ? Math.max.apply(null, A.map(function (a) { return a.bit || a.bas; })) : 0;
          return { G: G, A: A, son: son };
        }).filter(function (x) { return x.A.length && x.son > t; }).sort(function (a, b) { return a.son - b.son; });
        gruplar.forEach(function (g) {
          var b = sahneGrupBasligi(g.G);
          h += '<div class="sn-tk"><b>' + b.ad + '</b>' + (b.alt ? '<small>' + esc(b.alt) + '</small>' : '') + g.A.map(function (a) {
            var dr = a.bit ? (t < a.bas ? 'gelecek' : t < a.bit ? 'acik' : 'tamam') : (t < a.bas ? 'gelecek' : 'tamam');
            var an = dr === 'acik' ? a.bit : a.bas;
            return '<div class="sn-as ' + dr + '"><i></i><div class="o"><b>' + esc(a.ad) + '</b><span>' + (a.bit ? aralik(a.bas, a.bit) : zaman(a.bas)) + (a.alt ? ' · ' + esc(a.alt) : '') + '</span></div>' +
              '<div class="d">' + (dr === 'tamam' ? '✓ Tamamlandı' : (dr === 'acik' ? 'Açık · kapanışa' : 'Başlamasına') + '<em data-an="' + an + '">' + kal(an - t) + '</em>') + '</div></div>';
          }).join('') + '</div>';
        });
      }
    } catch (err) { if (window.console && console.warn) console.warn('Sandık takvimi:', err); h = ''; }
    if (!h) {
      var gelecek = L.filter(function (r) { return r.kaynak === 'takvim' && r.oyBas && r.oyBit > t; }).sort(function (a, b) { return a.oyBas - b.oyBas; });
      if (gelecek.length) h = '<div class="sn-tk">' + gelecek.map(function (r) {
        return '<div class="sn-as ' + (r.asama === 'oy' ? 'acik' : 'gelecek') + '"><i></i><div class="o"><b>' + r.adHtml + '</b><span>Sandık ' + aralik(r.oyBas, r.oyBit) + '</span></div><div class="d">' +
          (r.asama === 'oy' ? 'Açık · kapanışa<em data-an="' + r.oyBit + '">' + kal(r.oyBit - t) + '</em>' : 'Sandığa<em data-an="' + r.oyBas + '">' + kal(r.oyBas - t) + '</em>') + '</div></div>';
      }).join('') + '</div>';
    }
    // Takvimde olup grup panosuna girmeyen ileri tarihli seçimler (ör. bir sonraki ayın seçimleri) kısa liste
    var diger = L.filter(function (r) { return r.kaynak !== 'takvim' && (r.asama === 'yakinda' || r.asama === 'oy_bekle'); });
    if (diger.length) h += '<div class="kart">' + diger.map(function (r) {
      return '<button type="button" class="sn-satir" onclick="sandikGit(\'' + r.k + '\')"><span class="o"><b>' + r.adHtml + '</b><span>' + esc(r.kurum) + (r.oyBas ? ' · oylama ' + zaman(r.oyBas) : '') + '</span></span><span class="d">Aç ›</span></button>';
    }).join('') + '</div>';
    return h || '<div class="kart"><div class="bos">Takvimde yaklaşan seçim görünmüyor.</div></div>';
  }
  function sonucBolumu(L) {
    var say = L.filter(function (r) { return r.kaynak === 'takvim' && r.asama === 'sayim'; });
    var bit = L.filter(function (r) { return r.kaynak === 'takvim' && r.asama === 'bitti'; }).sort(function (a, b) { return (b.sonuc || b.oyBit || 0) - (a.sonuc || a.oyBit || 0); }).slice(0, 6);
    var t = simdiMs(), h = '';
    say.forEach(function (r) {
      h += '<div class="sn-kart"><div class="sn-k-bas"><b>' + r.adHtml + '</b><span class="rozet">Sayım sürüyor</span></div>' +
        '<div class="sn-k-alt">Sandıklar kapandı.' + (r.sonuc ? ' Resmî sonuç ' + saat(r.sonuc) + '\'de (<span data-an="' + r.sonuc + '">' + kal(r.sonuc - t) + '</span>).' : '') + (r.katilim != null ? ' ' + Number(r.katilim).toLocaleString('tr-TR') + ' oy kullanıldı.' : '') + '</div>' +
        '<button type="button" class="sn-btn ikinci" onclick="sandikGit(\'' + r.k + '\')">' + (/^(mv|cb|cb2|bel)$/.test(r.tur) ? 'Sayımı canlı izle' : 'Seçim ekranını aç') + '</button></div>';
    });
    if (bit.length) h += '<div class="kart">' + bit.map(function (r) {
      return '<button type="button" class="sn-satir" onclick="sandikGit(\'' + r.k + '\')"><span class="o"><b>' + r.adHtml + '</b><span>Sonuçlandı' + (r.sonuc ? ' · ' + zaman(r.sonuc) : '') + (r.katilim != null ? ' · ' + Number(r.katilim).toLocaleString('tr-TR') + ' oy' : '') + '</span></span><span class="d">Sonuçlar ›</span></button>';
    }).join('') + '</div>';
    return h;
  }
  function bilgiBolumu(p) {
    var engel = p && p.hesap_engeli;
    var kart = engel
      ? '<div class="sn-kart kapali"><div class="sn-k-bas"><b>Seçmen kartın henüz hazır değil</b><span class="rozet">Eksik var</span></div><div class="sn-not">' + esc(engel) + '</div>' +
        (typeof vatandaslikModal === 'function' ? '<button type="button" class="sn-btn cizgi" onclick="vatandaslikModal()">Seçmen kartımı ve şartları gör</button>' : '') + '</div>'
      : '<div class="sn-kart tamam"><div class="sn-k-bas"><b>Seçmen kartın hazır</b><span class="rozet yesil">✓ Oy kullanabilirsin</span></div>' +
        '<div class="sn-k-alt">' + (p && p.il_ad ? 'Seçmen kütüğün: ' + esc(p.il_ad) + '. ' : '') + (p && p.parti ? 'Partin: ' + esc(p.parti.kisa || p.parti.ad || '') + '.' : 'Bir partiye üye değilsin; parti içi seçimlerde (ön seçim, kurultay, kongre) oy kullanamazsın.') + '</div>' +
        (typeof vatandaslikModal === 'function' ? '<button type="button" class="sn-btn ikinci" onclick="vatandaslikModal()">Seçmen kartımı gör</button>' : '') + '</div>';
    return kart + '<div class="kart"><ul class="sn-bilgi">' +
      '<li><b>Sıra hiç değişmez:</b> önce adaylık başvurusu, sonra ön seçim, en son sandık. Adaylık bitmeden oy açılmaz.</li>' +
      '<li><b>Oyun gizlidir ve geri alınamaz.</b> Kime oy verdiğini kimse göremez; sandık kapanana kadar yalnızca kaç oy kullanıldığı görünür.</li>' +
      '<li><b>Bir cihazdan bir sandıkta yalnızca bir oy</b> kullanılır. Aynı cihazdan ikinci hesapla oy verilemez.</li>' +
      '<li><b>Parti içi seçimlerde</b> (ön seçim, kurultay, il kongresi, Disiplin Kurulu) yalnız parti üyeleri oy kullanır ve üyelik için son tarih vardır; son anda katılan o seçimde oy kullanamaz.</li>' +
      '<li><b>Milletvekili ön seçiminde</b> birden çok adaya oy verilir; kaç adaya oy verebileceğin oy pusulasında yazar.</li>' +
      '<li><b>İl değiştirdiysen</b> genel ve yerel seçimde yeni ilinde belirli bir süre kayıtlı olman gerekir (seçmen kütüğü).</li>' +
      '<li><b>Sandık kapanınca</b> sayım başlar; genel seçim, Cumhurbaşkanlığı ve belediye sayımı sandık sandık canlı izlenir, resmî sonuç ilan saatinde açıklanır.</li>' +
      '<li><b>Kurum seçimleri</b> (ticaret odası, baro, dernek genel kurulu, Meclis içi seçimler) kendi üyelerine açıktır; sana açık olanlar bu ekranda kendiliğinden görünür.</li>' +
      '</ul></div>';
  }

  /* ---------- Sandık paneli ---------- */
  async function sandikEkrani() {
    css();
    if (!document.getElementById('snKok') && typeof yukleniyor === 'function') yukleniyor('Sandık');
    try {
      await Promise.all([typeof durumYenile === 'function' ? durumYenile() : null, ozetGetir(),
        // Ara seçim takvimi; gecikirse Sandık beklemez
        fn('araSecimVeri') ? Promise.race([window.araSecimVeri(), new Promise(function (r) { setTimeout(r, 2500); })]).catch(function () {}) : null]);
    } catch (err) {
      if (!durum()) return iskelet('Sandık', '<div class="kart"><div class="bos">' + esc(hataYaz(err)) + '</div></div>', { geri: true });
    }
    var d = durum(); if (!d) return;
    var p = d.profil || {}, L = kayitlar(), o = ozetSay(L), t = simdiMs();
    var acikDiger = o.acik.filter(function (r) { return !oyBekler(r); });
    var basvuruHtml = '';
    try { if (typeof cbKararKarti === 'function') basvuruHtml += cbKararKarti() || ''; } catch (_) {}
    try { if (typeof cbImzaKarti === 'function') basvuruHtml += cbImzaKarti() || ''; } catch (_) {}
    L.filter(function (r) { return r.asama === 'basvuru' && (r.kaynak !== 'takvim' || r.s.tur !== 'cb'); }).forEach(function (r) { basvuruHtml += basvuruKarti(r); });

    var ustYazi = o.bekleyen.length
      ? '<b>' + o.bekleyen.length + ' sandık oyunu bekliyor.</b> Aşağıdaki düğmeye dokun, oy pusulası açılsın; mührünü bas, oyun sandığa girsin.'
      : o.acik.length ? (o.acik.every(function (r) { return r.verdim; }) ? 'Açık sandıklarda oyunu kullandın. Sonuçları ve sayımı buradan izleyebilirsin.' : 'Sandık açık; ayrıntılar aşağıda.')
      : o.sonraki ? 'Şu an oyunu bekleyen sandık yok. Sıradaki sandık: <b>' + esc(o.sonraki.kisa) + '</b> · ' + zaman(o.sonraki.oyBas) + '.'
      : 'Şu an oyunu bekleyen sandık yok.';
    var h = '<div id="snKok"><div class="sn-ust' + (o.bekleyen.length ? ' acik' : '') + '"><h2>' + IK + '<span>Sandık</span></h2><p>' + ustYazi + '</p>' +
      '<div class="sn-ozet"><div><b>' + o.bekleyen.length + '</b><span>oyunu bekleyen</span></div><div><b>' + o.acik.length + '</b><span>açık sandık</span></div><div><b>' + o.basvuru.length + '</b><span>açık başvuru</span></div></div></div>';

    if (o.bekleyen.length) {
      h += '<div class="bolum-bas"><h2>Oyunu bekleyen sandıklar</h2><span class="rozet kirmizi">Oy kullan</span></div>' +
        o.bekleyen.slice().sort(function (a, b) { return (a.oyBit || 9e15) - (b.oyBit || 9e15); }).map(oyKarti).join('');
    } else if (o.sonraki) {
      h += '<div class="sn-kart"><div class="sn-k-bas"><b>Sıradaki sandık: ' + o.sonraki.adHtml + '</b><span class="rozet altin">Yaklaşıyor</span></div>' +
        (o.sonraki.kurum ? '<div class="sn-k-alt">' + esc(o.sonraki.kurum) + '</div>' : '') +
        '<div class="sn-k-sure"><span class="sn-say" data-an="' + o.sonraki.oyBas + '">' + kal(o.sonraki.oyBas - t) + '</span><span>sonra açılıyor · ' + aralik(o.sonraki.oyBas, o.sonraki.oyBit) + '</span></div></div>';
    }
    if (acikDiger.length) h += '<div class="bolum-bas"><h2>Açık sandıklar</h2></div>' + acikDiger.map(acikDigerKarti).join('');
    if (basvuruHtml) h += '<div class="bolum-bas"><h2>Adaylık ve başvurular</h2></div>' + basvuruHtml;
    var araHtml = ''; try { if (fn('araSecimSandikHtml')) araHtml = window.araSecimSandikHtml() || ''; } catch (_) {}
    h += '<div class="bolum-bas"><h2>Seçim takvimi</h2></div>' + araHtml + takvimBolumu(L);
    var son = sonucBolumu(L);
    if (son) h += '<div class="bolum-bas"><h2>Sayım ve sonuçlar</h2></div>' + son;
    h += '<div class="bolum-bas"><h2>Bilmen gerekenler</h2></div>' + bilgiBolumu(p);
    h += '<div class="kart">' +
      (fn('adayVitriniAc') ? '<button type="button" class="sn-satir" onclick="adayVitriniAc()"><span class="o"><b>Aday Vitrini</b><span>Hangi ilde kim aday, kaçıncı sırada; aday lansmanları</span></span><span class="d">Aç ›</span></button>' : '') +
      (fn('belAdayVitriniAc') ? '<button type="button" class="sn-satir" onclick="belAdayVitriniAc()"><span class="o"><b>Belediye başkanı adayları</b><span>81 ilde hangi parti kimi aday gösterdi; bildirgeler</span></span><span class="d">Aç ›</span></button>' : '') +
      (fn('soGundemTakvimAc') ? '<button type="button" class="sn-satir" onclick="soGundemTakvimAc()"><span class="o"><b>Eski sonuçlar ve seçim arşivi</b><span>Sonuçlanan seçimlerin tamamı</span></span><span class="d">Aç ›</span></button>' : '') +
      (typeof anketEkrani === 'function' ? '<button type="button" class="sn-satir" onclick="ekranAc(anketEkrani)"><span class="o"><b>Haftalık siyasi anket</b><span>Şu an seçim olsa tablo nasıl olurdu?</span></span><span class="d">Aç ›</span></button>' : '') +
      '</div></div>';
    iskelet('Sandık', h, { geri: true });
    try { if (typeof portreleriTazele === 'function') portreleriTazele(document.getElementById('icerik')); } catch (_) {}
    sonrakiTazeleme(L);
  }
  window.sandikEkrani = sandikEkrani;

  // Bir aşama değiştiğinde (sandık açıldı/kapandı, başvuru bitti) panel kendini BİR kez tazeler.
  // 25.11.2026 yük koruması: herkes aynı saniyede yüklenmesin diye oyuncu başına rastgele 4–26 sn gecikme.
  function sonrakiTazeleme(L) {
    if (S.zamanlayici) { clearTimeout(S.zamanlayici); S.zamanlayici = null; }
    var t = simdiMs(), anlar = [];
    L.forEach(function (r) { [r.basvuruBit, r.oyBas, r.oyBit, r.sonuc].forEach(function (a) { if (a && a > t) anlar.push(a); }); });
    if (!anlar.length) return;
    var ilk = Math.min.apply(null, anlar), bekle = ilk - t + 4000 + Math.random() * 22000;
    if (bekle > 6 * 3600e3) return;
    S.zamanlayici = setTimeout(function () {
      S.zamanlayici = null;
      try {
        if (!document.getElementById('snKok') || document.hidden || document.getElementById('modal')) return;
        if (typeof YUK !== 'undefined' && YUK && typeof YUK.otomatik === 'function' && !YUK.otomatik()) return;
        sandikEkrani();
      } catch (_) {}
    }, bekle);
  }

  /* ---------- oy verdikten sonra: sıradaki sandık ---------- */
  var eskiSecim = typeof secimEkrani === 'function' ? secimEkrani : null;
  if (eskiSecim) {
    window.secimEkrani = secimEkrani = async function (sid, sessiz) {
      var r = await eskiSecim.apply(this, arguments);
      try { if (!sessiz) siradakiEkle(Number(sid)); } catch (_) {}
      return r;
    };
  }
  function siradakiEkle(sid) {
    var icerik = document.getElementById('icerik'); if (!icerik || document.getElementById('snSira')) return;
    // Bu seçimde oy sandığa girdiyse ("Oyun sandıkta" kartı) yerelde işaretle; durum 4 sn sonra zaten tazelenir.
    if (!/Oyun sandıkta/.test(icerik.textContent || '')) return;
    S.verilen[sid] = true;
    css();
    var L = kayitlar().filter(function (r) { return oyBekler(r) && !(r.kaynak === 'takvim' && Number(r.s.id) === sid); })
      .sort(function (a, b) { return (a.oyBit || 9e15) - (b.oyBit || 9e15); });
    var kutu = document.createElement('div'); kutu.id = 'snSira';
    if (L.length) {
      var n = L[0];
      kutu.className = 'sn-sira';
      kutu.innerHTML = '<b>Sırada bir oyun daha var: ' + n.adHtml + '</b><p>' + (n.oyBit ? 'Sandık ' + saat(n.oyBit) + '\'de kapanıyor. ' : '') + (L.length > 1 ? 'Toplam ' + L.length + ' sandık oyunu bekliyor.' : '') + '</p>' +
        '<button type="button" class="sn-btn" id="snSiraGit">' + IK + '<span>Sıradaki oyu kullan</span></button>';
      icerik.insertBefore(kutu, icerik.firstChild);
      var b = kutu.querySelector('#snSiraGit');
      if (b) b.onclick = function () {
        // Aynı ekran yığınında bir öncekinin yerine geç: geri tuşu Sandık'a (ya da Gündem'e) döner.
        try { if (typeof D !== 'undefined' && D && Array.isArray(D.yigin) && D.yigin.length) D.yigin.pop(); } catch (_) {}
        window.sandikGit(n.k);
      };
    } else {
      kutu.innerHTML = '<button type="button" class="sn-btn ikinci" id="snSiraDon">' + IK + '<span>Sandık: takvim ve diğer seçimler</span></button>';
      icerik.appendChild(kutu);
      var g = kutu.querySelector('#snSiraDon');
      if (g) g.onclick = function () {
        try {
          var y = (typeof D !== 'undefined' && D && D.yigin) || [];
          if (y.length >= 2 && y[y.length - 2] === sandikEkrani && typeof geriGit === 'function') return geriGit();
          if (y.length) y.pop();
        } catch (_) {}
        window.sandikAc();
      };
    }
  }
  css();
})();
