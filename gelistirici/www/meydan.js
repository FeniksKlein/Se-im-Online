/* =====================================================================
   29.12.2026 · MEYDAN — yeni ana ekran (Ercan: "Yayınla")
   Oyun, gerçekçi bir başkentin üstten görünümüyle açılır: Anıtkabir ve on bina. Her bina bugünkü alt menünün bir
   bölümüdür (alt_menu.js SEKMELER ile aynı ad, simge ve renk); dokununca o bölümün BUGÜNKÜ ekranı açılır.
   · Alt çubuk beş yer: Gündem, Sohbet, Meydan, oyuncunun seçtiği bölüm (varsayılan Ekonomi), Hesabım.
     30.12.2026 (Ercan): Hesabım zaten alt çubukta olduğu için sağ alttaki binanın yeri MAĞAZA'nın.
     Seçim sonuçları açıklanırken ve sonuçtan sonra 24 saat dördüncü yer kendiliğinden Seçim olur (D._secimRozet).
   · Altta tek satır: oyuncuyu bekleyen iş (canlı sayım, açık sandık, ilk adımlar, maaş, bekleyen işler).
   · Arama (mdAra): bölüm kartları (SO_ALT_MENU.merkezler) + "Nasıl yapılır?" (SO_YARDIM.ara).
   · Yeni/eski menü seçimi: Hesabım'ın en üstünde, Menü çekmecesinde, Meydan'ın altında; eski menüdeyken Gündem'in üstünde
     dönüş satırı. localStorage so_meydan. Sunucudan kapatma:
     oyun.uzaktan_modul_ayar kod='meydan', acik=false (uzaktan_kontrol.js) → herkes eski menüye döner.
   · Anıtkabir hiçbir partiye, göreve ya da ödüle bağlanmaz.
   · Görseller docs/meydan/ (ana görünümler pakette, bina fotoğrafları Pages'ten). Kaynak: gelistirici/meydan/OKU.md
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_MEYDAN) return;
  var UZAK = 'https://feniksklein.github.io/Se-im-Online/meydan/', SUR = '2';
  function Dx() { try { return typeof D !== 'undefined' ? D : null; } catch (_) { return null; } }
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function profil() { var d = Dx(); return d && d.durum && d.durum.profil || {}; }
  function azHareket() { try { return matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } }

  /* ---------------------------------------------------------------- tercih */
  var T = {};
  try { T = JSON.parse(localStorage.getItem('so_meydan') || '{}') || {}; } catch (_) { T = {}; }
  function yaz() { try { localStorage.setItem('so_meydan', JSON.stringify(T)); } catch (_) {} }
  var YERLER = ['ekonomi', 'secim', 'meclis', 'devlet', 'parti', 'medya', 'toplum'];
  function kapali() { try { if (window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.rev != null) { var k = !UZAKTAN.modulAcik('meydan'); if (k !== !!T.kapali) { T.kapali = k; yaz(); } } } catch (_) {} return !!T.kapali; }
  function acik() { return !!window.SO_ALT_MENU && T.mod !== 'eski' && !kapali(); }
  function yer() { var d = Dx(); if (d && d._secimRozet) return 'secim'; return YERLER.indexOf(T.yer) >= 0 ? T.yer : 'ekonomi'; }
  function modSec(m) { T.mod = m; T.tanitim = 1; T.bant = 0; yaz(); try { location.reload(); } catch (_) {} }

  /* ---------------------------------------------------------------- bölümler ve yerleri (resmin yüzdesi) */
  // ad levhası x,y · dokunma alanı sol, üst, genişlik, yükseklik
  var YER = { meclis: [50, 45.6, 4, 30.5, 92, 14.5], devlet: [23, 54.6, 4, 45, 38, 10.5], medya: [75.5, 53.6, 59, 45, 34, 10.5], parti: [21.5, 65.6, 8, 55.7, 27, 11.3], secim: [50, 70.4, 35, 56.5, 31, 15], toplum: [79, 65.9, 65, 56.5, 28, 11],
    ekonomi: [21.5, 80.6, 6, 67.2, 30, 14.5], sohbet: [78, 81, 60, 67.6, 34, 14.5], gundem: [24.5, 93.6, 11, 82, 28, 13.5], magaza: [76.5, 94.9, 61, 81, 32, 17] };
  var SIRA = ['meclis', 'devlet', 'medya', 'parti', 'toplum', 'secim', 'ekonomi', 'sohbet', 'gundem', 'magaza'];
  var ALT = { gundem: 'Bugün ülkede ne oluyor?', sohbet: 'Oyuncularla konuş, mesajlaş, oyun oyna.', ekonomi: 'Şirket, ticaret, banka, yatırım ve emlak.', devlet: 'Hükümet, yargı ve il idaresi.', meclis: 'Genel Kurul, oylamalar ve kanunlar.',
    parti: 'Partiler, teşkilat ve ittifaklar.', secim: 'Sandık, adaylar, sonuçlar ve harita.', medya: 'TV, gazete, kitap, sinema ve müzik.', toplum: 'Dernekler, sendikalar ve hayır işleri.', ben: 'Profilin, paran, işlerin ve yardım.', magaza: 'Oyun parası, Siyaset Kartı ve özel ürünler.' };
  var ANIT_ALT = 'Gazi Mustafa Kemal Atatürk’ün ebedî istirahatgâhı';
  var TARIH = [['19 Mayıs 1919', 'Atatürk Samsun’a çıktı, Millî Mücadele başladı.'], ['23 Nisan 1920', 'Türkiye Büyük Millet Meclisi açıldı.'], ['29 Ekim 1923', 'Cumhuriyet ilan edildi.'], ['10 Kasım 1938', 'Atatürk hayata gözlerini yumdu.'], ['10 Kasım 1953', 'Naaşı Anıtkabir’e nakledildi.']];
  var MAGAZA = { k: 'magaza', ad: 'Mağaza', ik: 'magaza', r: ['#ffcf62', '#2a2140'], ac: 'magaza' };
  function sek(k) { if (k === 'magaza') return MAGAZA; var l = window.SO_ALT_MENU ? SO_ALT_MENU.sekmeler : []; for (var i = 0; i < l.length; i++) if (l[i].k === k) return l[i]; return { k: k, ad: k, ik: k, r: ['#8fa0d8', '#20284a'], ac: k }; }
  function svg(k) { if (k === 'magaza') return I.canta; return window.SO_ALT_MENU && SO_ALT_MENU.svg ? SO_ALT_MENU.svg(k) : ''; }
  function ciz(p, w) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="' + (w || 1.7) + '" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + p + '</svg>'; }
  var I = { ev: ciz('<path d="M3 21h18M5 21v-8h14v8M8 13V9h8v4M12 9V4M12 4l4 1.300-4 1.500"/>'), ara: ciz('<circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/>', 1.9), anit: ciz('<path d="M3 20h18M4 17h16M4.500 4.500h15V7h-15zM6 7v10M10 7v10M14 7v10M18 7v10"/>', 1.6),
    canta: ciz('<path d="M6 8h12l1 13H5zM9 8a3 3 0 0 1 6 0"/>'), zil: ciz('<path d="M6 16V11a6 6 0 0 1 12 0v5l1.500 2h-15z"/><path d="M10 20a2 2 0 0 0 4 0"/>'), igne: ciz('<path d="M9 4h6l-1 6 3 3H7l3-3zM12 13v7"/>'), ok: '<svg class="md-ok" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m9 5 7 7-7 7"/></svg>', hediye: ciz('<path d="M4 11h16v9H4zM3 7.500h18V11H3zM12 7.500V20M12 7.500S10.500 3 8 3.500s-1.500 4 4 4c5.500 0 6.500-3.500 4-4s-4 4-4 4"/>'), menu: ciz('<rect x="4" y="4" width="6.500" height="6.500" rx="1.600"/><rect x="13.500" y="4" width="6.500" height="6.500" rx="1.600"/><rect x="4" y="13.500" width="6.500" height="6.500" rx="1.600"/><rect x="13.500" y="13.500" width="6.500" height="6.500" rx="1.600"/>') };
  function saat() { try { return +new Intl.DateTimeFormat('en-GB', { timeZone: 'Europe/Istanbul', hour: '2-digit', hour12: false }).format(new Date()); } catch (_) { return new Date().getHours(); } }
  function zaman() { var s = saat(); return s >= 7 && s < 18 ? 'gun' : 'aksam'; }
  function ana() { return 'meydan/' + zaman() + '_ana.webp?v=' + SUR; }
  function foto(k) { return UZAK + zaman() + '_' + k + '.webp?v=' + SUR; }

  /* ---------------------------------------------------------------- stil */
  function stil() {
    if (document.getElementById('mdStil')) return;
    var s = document.createElement('style'); s.id = 'mdStil';
    var N = 'html body nav.sekmeler.pa-nav.am-nav.md-nav', A = '#app.md-acik';
    s.textContent = [
      N + '{-webkit-mask:none!important;mask:none!important;-webkit-mask-image:none!important;mask-image:none!important;overflow:visible!important;display:grid!important;grid-template-columns:repeat(5,minmax(0,1fr))!important;padding:0 0 var(--safeB)!important;background:#0b1026!important;border-top:1px solid rgba(255,255,255,.1)!important;box-shadow:none!important;border-radius:0!important;-webkit-backdrop-filter:none!important;backdrop-filter:none!important}',
      N + '>button.am-t{all:unset;box-sizing:border-box;position:relative;display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:4px;min-width:0;height:58px;cursor:pointer;color:#a5adc4;font-size:12.5px!important;font-weight:500;line-height:1;letter-spacing:0!important;-webkit-tap-highlight-color:transparent}',
      N + '>button.am-t svg{width:23px!important;height:23px!important;padding:0!important;margin:0!important;background:none!important;box-shadow:none!important}',
      N + '>button.am-t.aktif{color:#fff;font-weight:600}' + N + '>button.am-t.aktif::before{content:"";display:block!important;position:absolute;top:-1px!important;left:22%!important;right:22%!important;width:auto!important;height:2px!important;margin:0!important;transform:none!important;background:#fff!important;border-radius:0!important;box-shadow:none!important}',
      N + '>button.am-t.hedef{background:#f3f4f6;color:#0b1026;font-weight:600}',
      N + '>button.am-t:focus-visible{outline:2px solid #fff;outline-offset:-3px}',
      N + '>button.am-t .md-i{position:relative;display:block;overflow:visible!important;max-width:none!important}' + N + '>button.am-t .md-i>span{overflow:visible!important;max-width:none!important}' + N + '>button.am-t svg{color:inherit!important}' + N + '>button.am-t .md-a{max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
      N + ' .sayi{position:absolute!important;top:-7px!important;right:auto!important;left:14px!important;min-width:18px;height:18px;padding:0 4px!important;font-size:11px!important;font-weight:700!important;line-height:18px!important;border-radius:6px!important;border:0!important;background:#c8322b!important;color:#fff!important;text-align:center;display:inline-block!important}',
      N + ' .am-srz{position:absolute;top:-9px;left:50%;transform:translateX(-50%);padding:2px 6px 1px;border-radius:5px;font-size:10px;font-weight:800;line-height:1.25;white-space:nowrap;color:#fff;background:#c8322b}' + N + ' .am-srz.sonuc{background:#1f8a5e}',
      N + ' .am-nokta{position:absolute;top:-2px;right:-5px;width:8px;height:8px;border-radius:50%;background:#34c98a}',
      '@media (max-width:350px){' + N + '>button.am-t{font-size:11.5px!important}}',
      /* ana ekran */
      A + '>header.ust{display:none!important}' + A + '>#icerik{padding:0 0 calc(var(--safeB) + 58px)!important;background:var(--bg);scrollbar-width:none;overscroll-behavior:contain}' + A + '>#icerik::-webkit-scrollbar{display:none}',
      '.md{position:relative;max-width:560px;margin:0 auto;color:#f3f4f6}.md button,.md-durum button,.md-ust button{-webkit-tap-highlight-color:transparent}.md :focus-visible,.md-ust :focus-visible,.md-durum :focus-visible{outline:2px solid #fff;outline-offset:2px}',
      '.md-kap{position:relative;overflow:hidden;background:var(--md-gok,#a5a2ab)}.md-sahne{position:relative;aspect-ratio:1014/2060;transform-origin:50% 50%}.md-sahne>img{position:absolute;inset:0;width:100%;height:100%;display:block}.md-kap.gir .md-sahne{transition:transform .3s cubic-bezier(.5,0,.8,.5);transform:scale(1.5)}',
      '.md-kap::after{content:"";position:absolute;left:0;right:0;bottom:0;height:64px;background:linear-gradient(transparent,var(--bg));pointer-events:none}',
      '.md-b{all:unset;position:absolute;cursor:pointer}.md-b:active{background:radial-gradient(closest-side,rgba(255,255,255,.22),transparent)}.md-b>.md-gizli{position:absolute;opacity:0;pointer-events:none;font-size:1px}',
      '.md-ad{position:absolute;z-index:2;transform:translate(-50%,-50%);display:flex;align-items:center;gap:7px;height:28px;border-radius:7px;padding:0 10px 0 8px;background:rgba(9,13,30,.86);font-weight:600;font-size:14.5px;line-height:28px;white-space:nowrap;pointer-events:none}.md-ad svg{width:15px;height:15px;color:var(--r)}.md-ad em{font-style:normal;font-weight:700;font-size:12px;line-height:18px;border-radius:5px;background:#c8322b;color:#fff;padding:0 5px;margin-right:-4px}.md-ad em.sonuc{background:#1f8a5e}.md-ad em.mgz{background:#ffcf62;color:#241a05}',
      '.md-ad.hedef{background:#fff;color:#0b1026}.md-ad.hedef svg{color:#3a4568}.md-ad.hedef::after{content:"";position:absolute;inset:0;border-radius:7px;border:2px solid #fff;animation:mdNab 1.8s ease-out infinite}@keyframes mdNab{to{inset:-12px;border-radius:15px;opacity:0}}',
      /* üst */
      '.md-ust{position:absolute;z-index:7;top:0;left:0;right:0;max-width:560px;margin:0 auto;padding:calc(var(--safeT) + 9px) 14px 0;pointer-events:none;color:#fff}.md-ust>*{pointer-events:auto}.md-ust::before{content:"";position:absolute;z-index:-1;inset:0 0 -24px;background:linear-gradient(rgba(7,10,24,.8),rgba(7,10,24,.42) 64%,transparent);pointer-events:none}.asagi .md-ust::before{background:var(--bg);inset:0 0 -9px;border-bottom:1px solid rgba(255,255,255,.1)}',
      '.md-s{display:flex;align-items:center;gap:9px}.md-s>button{background:none;border:0;padding:0;margin:0;color:inherit;text-align:left;cursor:pointer;font-family:inherit}.md-s>.md-por{flex:none;width:38px;height:38px}.md-por .portre{width:38px!important;height:38px!important}.md-s>.md-kim{flex:1;min-width:0;line-height:1.2}.md-kim b,.md-kim small{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.md-kim b{font-weight:600;font-size:16.5px;color:#fff}.md-kim small{font-size:13px;color:#d5daea}',
      '.md-s>.md-para{flex:none;min-height:42px;display:grid!important;place-items:center;font-weight:600;font-size:15.5px;font-variant-numeric:tabular-nums;white-space:nowrap;position:relative}.md-para.dolu::after{content:"";position:absolute;top:8px;right:-7px;width:7px;height:7px;border-radius:50%;background:#34c98a}',
      '.md-s>.md-ik{position:relative;flex:none;width:34px;height:42px;display:grid!important;place-items:center}.md-ik svg{width:22px;height:22px}.md-ik>span{position:absolute;inset:0;pointer-events:none}.md-ik>i{position:absolute;top:1px;left:50%;margin-left:3px;padding:0 4px;border-radius:5px;background:#ffcf62;color:#241a05;font-style:normal;font-size:11px;font-weight:700;line-height:17px;white-space:nowrap}.md-ik>i:empty{display:none}.md-s>.md-ik .sayi{position:absolute;top:2px;right:-3px;left:auto;min-width:17px;height:17px;padding:0 4px;border:0;border-radius:5px;background:#c8322b;color:#fff;font-size:11px;font-weight:700;line-height:17px;display:block;text-align:center}',
      '.md-araB{all:unset;pointer-events:auto;box-sizing:border-box;display:flex;align-items:center;gap:10px;width:100%;height:45px;margin-top:8px;padding:0 13px;border-radius:9px;cursor:pointer;color:#e6e9f4;font-size:16px;background:rgba(9,13,30,.78);border:1px solid rgba(255,255,255,.16);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px)}.md-araB svg{width:19px;height:19px;flex:none}',
      '@media (max-width:350px){.md-kim small{display:none}.md-s{gap:7px}.md-para{font-size:14.5px}}',
      /* bekleyen iş satırı */
      '.md-durum{position:absolute;z-index:6;left:10px;right:10px;max-width:540px;margin:0 auto;bottom:calc(var(--safeB) + 58px + 8px);min-height:60px;box-sizing:border-box;border-radius:11px;padding:9px 9px 9px 14px;display:flex;align-items:center;gap:12px;overflow:hidden;color:#fff;background:#0d1431;border:1px solid rgba(255,255,255,.16);transition:opacity .22s,transform .22s}.asagi .md-durum:not(.tanit){opacity:0;transform:translateY(12px);pointer-events:none;visibility:hidden}',
      '.md-durum .yz{all:unset;flex:1;min-width:0;line-height:1.28}.md-durum button.yz{cursor:pointer}.md-durum b,.md-durum small{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.md-durum b{font-weight:600;font-size:16px;color:#fff}.md-durum small{font-size:13.5px;color:#c6cde0;margin-top:1px}.md-durum button.yz small{text-decoration:underline;text-underline-offset:3px;text-decoration-color:rgba(255,255,255,.4)}',
      '.md-git{all:unset;box-sizing:border-box;flex:none;min-height:42px;max-width:46%;border-radius:8px;background:#f3f4f6;color:#0b1026;font-weight:600;font-size:15px;padding:0 15px;cursor:pointer;display:grid!important;place-items:center;text-align:center}.md-git.iki{background:none;color:#fff;box-shadow:inset 0 0 0 1px rgba(255,255,255,.32)}',
      '.md-cub{position:absolute;top:0;left:0;right:0;display:flex;gap:3px}.md-cub i{flex:1;height:3px;background:rgba(255,255,255,.2)}.md-cub i.t{background:#fff}',
      '.md-durum.tanit{flex-direction:column;align-items:stretch;gap:10px;padding:14px}.md-durum.tanit b{font-size:18px;white-space:normal}.md-durum.tanit small{white-space:normal;font-size:14.5px;line-height:1.45;margin-top:3px}.md-iki{display:flex;gap:8px}.md-iki .md-git{flex:1;max-width:none;min-height:46px}',
      /* alt kısım */
      '.md-alt{padding:22px 16px 26px}.md-alt h2,.md-ek h2{font-size:20px;font-weight:600;line-height:1.2;margin:0 0 12px;color:#f3f4f6;font-family:inherit}.md-izg{display:grid;grid-template-columns:1fr 1fr;align-items:start;gap:20px 12px;margin-bottom:34px}.md-izg button{all:unset;cursor:pointer;display:block;min-width:0}.md-izg .gen{grid-column:1/-1}.md-izg img{display:block;width:100%;aspect-ratio:3/2;object-fit:cover;border-radius:8px;background:#1a2242}.md-izg .gen img{aspect-ratio:2/1;object-position:50% 45%}.md-izg b{display:block;font-weight:600;font-size:16.5px;margin-top:8px;color:#fff}.md-izg small{display:block;color:#aab3cc;font-size:14px;line-height:1.35}',
      '.md-mgz{display:grid;gap:12px;margin:0 0 30px}.md-kmp,.md-bas{all:unset;box-sizing:border-box;width:100%;cursor:pointer;color:#fff}.md-kmp{display:flex;align-items:center;gap:12px;min-height:64px;padding:10px 14px;border-radius:11px;background:#5b0f1c}.md-kmp .ik{flex:none;width:26px;height:26px;color:#ffcf62}.md-kmp .ik svg{width:26px;height:26px}.md-kmp .yz{flex:1;min-width:0}.md-kmp b{display:block;font-size:16px;font-weight:600;line-height:1.3}.md-kmp small{display:block;font-size:14px;line-height:1.35;color:#f3cdd2;margin-top:2px}.md-kmp .md-ok{color:#f3cdd2!important}.md-bas{display:block;padding:18px 16px 16px;border-radius:13px;background:#1b2348;box-shadow:inset 0 0 0 1.500px #c9a14a}.md-bas>span{display:block}.md-bas .tek{font-size:13.5px;color:#ffd987}.md-bas b{display:block;font-size:20px;font-weight:600;margin-top:2px}.md-bas .tut{font-size:32px;font-weight:700;line-height:1.15;margin-top:8px;color:#ffcf62;font-variant-numeric:tabular-nums}.md-bas .alt{font-size:15.5px;line-height:1.4;color:#d5daea;margin-top:3px}.md-bas .md-git{max-width:none;margin-top:14px;min-height:48px;background:#ffcf62;color:#241a05;font-size:16.5px}',
      '.md-ayar p{margin:-6px 0 12px;font-size:15px;line-height:1.45;color:#aab3cc}.md-cip{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:22px}.md-cip button{all:unset;box-sizing:border-box;cursor:pointer;min-height:44px;display:inline-flex;align-items:center;gap:7px;padding:0 14px;border-radius:9px;box-shadow:inset 0 0 0 1px rgba(255,255,255,.24);font-weight:500;font-size:15px;color:#fff}.md-cip button svg{width:17px;height:17px}.md-cip button[aria-pressed=true]{background:#f3f4f6;color:#0b1026;font-weight:600}',
      '.md-dz{all:unset;box-sizing:border-box;display:flex;align-items:center;gap:13px;width:100%;min-height:56px;border-top:1px solid rgba(255,255,255,.1);cursor:pointer;color:#fff;font-size:16px;font-weight:500}.md-dz:last-child{border-bottom:1px solid rgba(255,255,255,.1)}.md-dz svg{width:21px;height:21px;flex:none;color:#aab3cc}.md-ok{margin-left:auto;width:16px!important;height:16px!important;color:#7f89a8!important;flex:none}',
      /* arama ve anıt ekranı */
      '.md-ek{max-width:560px;margin:0 auto;color:#f3f4f6}.md-in{width:100%;box-sizing:border-box;height:48px;border-radius:9px;border:1px solid rgba(255,255,255,.28)!important;padding:0 14px!important;font-size:16px!important;background:#151e3d!important;color:#fff!important}.md-in::placeholder{color:#a3acc8}.md-ek h3{font-size:14px;font-weight:600;color:#aab3cc;margin:22px 0 2px;letter-spacing:0;text-transform:none}',
      '.md-sat{all:unset;box-sizing:border-box;display:flex;align-items:center;gap:14px;width:100%;min-height:62px;padding:10px 0;border-bottom:1px solid rgba(255,255,255,.1);cursor:pointer}.md-sat>svg:first-child{width:22px;height:22px;flex:none;color:var(--r,#aab3cc)}.md-sat span{flex:1;min-width:0}.md-sat b{display:block;font-weight:600;font-size:16.5px;line-height:1.3;color:#fff}.md-sat small{display:block;font-size:14px;line-height:1.35;color:#aab3cc;margin-top:1px}.md-sat em{flex:none;font-style:normal;font-weight:600;font-size:14px;line-height:32px;padding:0 11px;border-radius:7px;background:#f3f4f6;color:#0b1026}.md-bos{font-size:16px;line-height:1.5;color:#c6cde0;margin:18px 0}',
      '.md-an-f{margin:-14px -16px 0;height:290px;position:relative;background:#1a2242}.md-an-f img{width:100%;height:100%;object-fit:cover;object-position:72% 50%;display:block}.md-an-f::after{content:"";position:absolute;inset:0;background:linear-gradient(transparent 42%,rgba(14,21,48,.72) 72%,var(--bg))}.md-an-f div{position:absolute;z-index:1;left:16px;right:16px;bottom:8px}.md-an-f h2{font-size:32px;margin:0 0 4px}.md-an-f p{margin:0;font-size:15.5px;line-height:1.4;color:#e6e9f4}',
      '.md-an blockquote{margin:22px 0 30px;font-size:25px;line-height:1.28;font-weight:500;letter-spacing:-.01em}.md-an cite{display:block;font-style:normal;font-size:15px;color:#aab3cc;margin-top:8px}.md-an dl{margin:6px 0 28px}.md-an dl div{display:grid;grid-template-columns:122px 1fr;gap:12px;padding:12px 0;border-top:1px solid rgba(255,255,255,.1)}.md-an dt{font-weight:600;font-size:15px}.md-an dd{margin:0;font-size:15.5px;line-height:1.4;color:#c6cde0}.md-an figure{margin:0 0 22px}.md-an figure img{width:100%;border-radius:8px;display:block}.md-an figcaption{font-size:14.5px;line-height:1.45;color:#aab3cc;margin-top:8px}',
      /* bölüm sayfalarının başındaki fotoğraf */
      'html.md-m .am-m .am-hero.md-foto{min-height:248px;display:flex;flex-direction:column;justify-content:flex-end;border-radius:14px;border:0;box-shadow:none;background:linear-gradient(rgba(9,13,30,.08),rgba(9,13,30,.12) 24%,rgba(9,13,30,.78) 52%,rgba(9,13,30,.95) 78%),var(--md-f) center/cover,#1a2242!important}html.md-m .am-hero.md-foto .am-hi,html.md-m .am-hero.md-foto>small{display:none}html.md-m .am-hero.md-foto h2{font-size:30px;font-weight:600}',
      '.md-koy{all:unset;box-sizing:border-box;position:absolute;top:12px;right:12px;min-height:44px;display:flex;align-items:center;gap:7px;padding:0 13px 0 10px;border-radius:9px;background:rgba(9,13,30,.84);border:1px solid rgba(255,255,255,.18);color:#fff;font-weight:600;font-size:14.5px;cursor:pointer}.md-koy svg{width:19px;height:19px}',
      '.md-hsp{margin:0 0 14px;padding:14px;border-radius:14px;background:rgba(255,255,255,.05);border:1px solid rgba(255,255,255,.1)}.md-hsp b{display:block;font-size:16.5px}.md-hsp small{display:block;margin-top:9px;font-size:13.5px;line-height:1.4;color:#c6cde0}.md-sec{display:grid;grid-template-columns:1fr 1fr;gap:4px;margin-top:10px;padding:4px;border-radius:12px;background:rgba(0,0,0,.28)}.md-sec button{all:unset;box-sizing:border-box;cursor:pointer;min-height:44px;padding:4px 6px;border-radius:9px;text-align:center;font-size:15px;font-weight:600;color:#c6cde0}.md-sec button[aria-checked=true]{background:#f3f4f6;color:#0b1026}.md-sec button:focus-visible{outline:2px solid #fff;outline-offset:2px}',
      '.md-donus{flex:none;display:flex;align-items:center;gap:8px;padding:6px 6px 6px 14px;background:#1b2447;border-bottom:1px solid rgba(255,255,255,.1);color:#fff}.md-donus span{flex:1;min-width:0;font-size:14.5px;line-height:1.3}.md-donus .md-git{white-space:nowrap;max-width:none}.pa-cekmece .md-hsp{margin-top:12px}.md-kpt{all:unset;box-sizing:border-box;cursor:pointer;flex:none;width:44px;height:44px;display:grid;place-items:center;font-size:24px;line-height:1;color:#c6cde0}',
      '@media (prefers-reduced-motion:reduce){.md-ad.hedef::after{animation:none}.md-durum,.md-kap.gir .md-sahne{transition:none}}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- alt çubuk (alt_menu.js navKur buraya devreder) */
  function rozetSayi(n) { var f = g('sayiRozet'); return f ? f(n) : (n > 0 ? '<span class="sayi">' + (n > 99 ? '99+' : n) + '</span>' : ''); }
  function sohbetSayi() { var f = g('sohbetOkunmamisSayi'), d = Dx(); try { return f ? f(d && d.okunmamis || {}) : 0; } catch (_) { return 0; } }
  function secimRz() { var d = Dx(), r = d && d._secimRozet; return r ? '<span class="am-srz' + (r === 'sonuc' ? ' sonuc' : '') + '">' + (r === 'sonuc' ? 'SONUÇ' : 'CANLI') + '</span>' : ''; }
  function navKur(nav) {
    stil(); document.documentElement.classList.add('md-m');
    var d = Dx() || {}, ak = SO_ALT_MENU.aktif(), dm = sohbetSayi(), bi = d._bekleyenIs || {}, cz = profil().cuzdan || {}, y = yer(), md = d.sekme === 'meydan' && !(d.yigin && d.yigin.length);
    var hd = md && hedefBolum();
    nav.innerHTML = ['gundem', 'sohbet', 'meydan', y, 'ben'].map(function (k) {
      if (k === 'meydan') return '<button type="button" class="am-t' + (md ? ' aktif' : '') + '" data-md-ev aria-label="Meydan, ana ekran"' + (md ? ' aria-current="page"' : '') + '><span class="md-i">' + I.ev + '</span><span class="md-a">Meydan</span></button>';
      var s = sek(k), on = ak === k && !md, ek = '', id = '', aria = s.ad;
      if (k === 'sohbet') { id = ' id="sohbetSekme"'; ek = '<span id="dmSayi">' + rozetSayi(dm) + '</span>'; aria = 'Sohbet, ' + dm + ' okunmamış mesaj'; }
      else if (k === 'secim' && d._secimRozet) { ek = secimRz(); aria += d._secimRozet === 'sonuc' ? ', seçim sonuçları açıklandı' : ', seçim sonuçları canlı açıklanıyor'; }
      else if (bi[k] > 0) { ek = rozetSayi(bi[k]); aria += ', ' + bi[k] + ' bekleyen iş'; }
      else if (k === 'ben' && (cz.dolu || cz.gunun_ilki)) ek = '<span class="am-nokta" title="Maaşın hazır"></span>';
      return '<button type="button"' + id + ' class="am-t' + (on ? ' aktif' : '') + (hd === k ? ' hedef' : '') + '" data-am-sekme="' + k + '"' + (on ? ' aria-current="page"' : '') + ' aria-label="' + esc(aria) + '"><span class="md-i">' + svg(s.ik) + ek + '</span><span class="md-a">' + esc(s.ad) + '</span></button>';
    }).join('');
    nav.classList.remove('am-sol-var', 'am-sag-var');
    nav.classList.add('pa-nav', 'am-nav', 'md-nav'); nav.setAttribute('aria-label', 'Ana menü');
    nav.onclick = function (ev) {
      var b = ev.target.closest && ev.target.closest('button'); if (!b) return;
      if (b.hasAttribute('data-md-ev')) { var x = Dx(); if (x && x.sekme === 'meydan' && !(x.yigin && x.yigin.length)) { var ic = document.getElementById('icerik'); if (ic) ic.scrollTo({ top: 0, behavior: azHareket() ? 'auto' : 'smooth' }); } else git('meydan'); }
      else git(b.getAttribute('data-am-sekme'));
    };
    if (md && document.querySelector('#icerik .md')) { levhalar(); serit(); }
    return true;
  }
  function git(k) {
    try { var mk = g('soPaMenuKapat'), pm = document.getElementById('paMenu'); if (mk && pm && !pm.hidden) mk(); } catch (_) {}
    if (k === 'magaza') { var pa = g('soPa'), ek = g('ekranAc'); if (pa) pa('magaza'); else if (ek && g('magazaEkrani')) ek(window.magazaEkrani); return; }
    var sa = g('sekmeAc'); if (!sa) return;
    try { document.querySelectorAll('nav.md-nav .am-t').forEach(function (b) { b.classList.toggle('aktif', (b.getAttribute('data-am-sekme') || 'meydan') === k); b.classList.remove('hedef'); }); } catch (_) {}
    sa(k === 'meydan' ? 'meydan' : sek(k).ac);
  }

  /* ---------------------------------------------------------------- bekleyen işler */
  var B = { isler: [], zaman: 0, okunuyor: false, ia: null, iaZ: 0, acilis: 0 };
  function canli() { return window.SO_MEYDAN_CANLI || null; }
  function tazele() {
    if (canli()) canli().tazele();
    var api = typeof API !== 'undefined' ? API : null; if (!api || !api.rpc) return;
    if (!B.okunuyor && Date.now() - B.zaman > 90000) {
      B.okunuyor = true;
      api.rpc('bekleyen_islerim').then(function (v) { B.isler = Array.isArray(v) ? v : []; }, function () {}).then(function () { B.zaman = Date.now(); B.okunuyor = false; serit(); });
    }
    var ia = B.ia || (window.REHBER && REHBER.durum ? REHBER.durum() : null);
    if (ia && ia.yeni && !(ia.bitti && !ia.odul_hazir) && Date.now() - B.iaZ > 20000) {
      B.iaZ = Date.now();
      api.rpc('ilk_adimlar').then(function (v) { if (v && typeof v === 'object') { B.ia = window.REHBER && REHBER.sirala ? REHBER.sirala(v) : v; serit(); levhalar(); navTaze(); } }, function () {});
    }
  }
  function navTaze() { var nav = document.querySelector('#app>nav.md-nav'); if (!nav || nav._mdT) return; nav._mdT = 1; try { navKur(nav); } finally { nav._mdT = 0; } }
  function ia() { var v = B.ia || (window.REHBER && REHBER.durum ? REHBER.durum() : null); return v && v.yeni && Array.isArray(v.adimlar) && v.adimlar.length && !(v.bitti && !v.odul_hazir) && !((v.rehber || {}).kart_gizle && !v.odul_hazir) ? v : null; }
  function siradaki(v) { var y = window.REHBER && REHBER.yolAdimi ? REHBER.yolAdimi(v) : null; if (y) return y; var i, l = v.adimlar; for (i = 0; i < l.length; i++) if (!l[i].tamam && l[i].cekirdek !== false) return l[i]; for (i = 0; i < l.length; i++) if (!l[i].tamam) return l[i]; return null; }
  var ADIM_YER = { maas: 'ben', kimlik: 'ben', sohbet: 'sohbet', parti: 'parti', ek_is: 'ben', anket: 'secim', oy: 'secim' };
  function hedefBolum() { var v = ia(); if (!v || v.odul_hazir || (Dx() || {})._secimRozet === 'canli') return null; var a = siradaki(v); return a && ADIM_YER[a.kod] || null; }
  function kalan(x) { var dk = Math.max(0, Math.round((new Date(x).getTime() - Date.now()) / 60000)); return dk < 60 ? dk + ' dakika' : dk < 2880 ? Math.floor(dk / 60) + ' saat' : Math.floor(dk / 1440) + ' gün'; }
  var IS_DUG = { juri: 'Oy ver', heyet: 'Karar ver', aym: 'Oy ver', secim_itiraz: 'Karar ver', oylama: 'Oy ver', odenek: 'Karar ver', kurucu: 'Yanıtla', ittifak: 'Yanıtla', il_teklif: 'Yanıtla', vali_teklif: 'Yanıtla', gelen_para: 'Yanıtla', kitap_itiraz: 'Yanıtla', mazeret: 'Karar ver', kardes: 'Yanıtla', golge: 'Kur', hedef: 'Bak' };
  function temiz(x) { return String(x || '').replace(/[\u{1F000}-\u{1FAFF}\u2600-\u27BF\uFE0F]/gu, '').trim(); }
  function isGit(x) {
    var ek = g('ekranAc'), sa = g('sekmeAc');
    if (x.git === 'dava' && g('adliyeDosya')) return ek(function () { return adliyeDosya(x.id); });
    if (x.git === 'il_teklif' && window.ONP) return ONP.teklif();
    if (x.git === 'vali_teklif' && g('valilikEkrani')) return ek(window.valilikEkrani);
    if (x.git === 'gelen_para' && window.ONP) return ONP.gelenPara();
    if (window.ONP && { kitap_itiraz: 1, devam: 1, kardes: 1 }[x.git]) return x.git === 'devam' ? ONP.devam() : x.git === 'kardes' ? ONP.kardes() : ONP.itirazlar();
    if (x.git === 'adliye') return sa('adliye');
    if (x.git === 'meclis') return sa('k_meclis');
    if (x.git === 'kurucu' && g('kurucuDavetModal')) return kurucuDavetModal();
    if (x.git === 'butce' && g('devletButcesiEkrani')) return ek(window.devletButcesiEkrani);
    if ((x.git === 'golge' || x.git === 'hedef') && g('siyasetArenasiEkrani')) { ek(window.siyasetArenasiEkrani); if (g('saSekme')) setTimeout(function () { try { saSekme(x.git); } catch (_) {} }, 60); return; }
    sa('k_parti');
  }
  // [başlık, açıklama, düğme, eylem, en acil mi]
  function isListesi() {
    var d = Dx() || {}, p = profil(), cz = p.cuzdan || {}, l = [], ek = g('ekranAc'), an = g('simdi') ? simdi() : Date.now();
    ((d.durum || {}).takvim || []).forEach(function (s) {
      if (s.asama !== 'oy' || s.oy_verdim || s.oy_engeli) return;
      if (s.oy_bit && new Date(s.oy_bit).getTime() < an) return;
      l.push([(g('secimTakvimAdi') ? temiz(secimTakvimAdi(s)) : 'Seçim'), 'Sandık açık' + (s.oy_bit ? ', ' + kalan(s.oy_bit) + ' kaldı' : ''), 'Oy ver', function () { ek(function () { return secimEkrani(s.id); }); }, 1]);
    });
    if (p.kredi_uyari) l.push(['Kredi borcun gecikmede', temiz(p.kredi_uyari), 'Bak', function () { if (g('bankaEkrani')) ek(window.bankaEkrani); }, 1]);
    B.isler.slice().sort(function (a, b) { return (a.oncelik || 9) - (b.oncelik || 9); }).forEach(function (x) {
      if (x.bit && new Date(x.bit).getTime() < an) return;
      l.push([temiz(x.baslik), x.bit ? kalan(x.bit) + ' kaldı' : temiz(x.alt), IS_DUG[x.tur] || 'Aç', function () { isGit(x); }]);
    });
    try { if (window.CCK && CCK.acik()) { CCK.ozet(); var ck = CCK.is(); if (ck) l.push([ck === 1 ? 'Sana bir çiçek geldi' : 'Sana ' + ck + ' çiçek geldi', 'Kimden geldiğini gör ve teşekkür et', 'Aç', function () { CCK.ac({ gelen: 1 }); }]); } } catch (_) {}
    if (cz.dolu || cz.gunun_ilki) l.push([cz.dolu ? 'Maaş kumbaran doldu' : 'Bugünkü maaşın hazır', cz.birikmis && g('tlYaz') ? tlYaz(cz.birikmis) + ' birikti' : 'Topla, kıdemin de artsın', 'Topla', function () { g('sekmeAc')('hayat'); }]);
    var an2 = 0; try { an2 = window.SO_GOREV_ANKET && SO_GOREV_ANKET.acik() ? SO_GOREV_ANKET.bekleyen() : 0; } catch (_) {}
    if (an2 > 0 && g('anketlerAc')) l.push([an2 + ' anket oyunu bekliyor', 'Partinin ve kurumlarının sorduğu sorular', 'Oy ver', function () { anketlerAc(); }]);
    return l;
  }
  var EYLEM = {};
  function serit() {
    var el = document.getElementById('mdDurum'); if (!el) return;
    var d = Dx() || {}, v = ia(), h = '', l, bek = window.REHBER && REHBER.durum ? REHBER.durum() : null; EYLEM = {};
    var satir = function (b, a, dug, f, cub, hepsi) { EYLEM.git = f; return (cub || '') + (hepsi ? '<button type="button" class="yz" data-md-e="hepsi">' : '<div class="yz">') + '<b>' + esc(b) + '</b><small>' + esc(a) + '</small>' + (hepsi ? '</button>' : '</div>') + '<button type="button" class="md-git" data-md-e="git">' + esc(dug) + '</button>'; };
    el.classList.remove('tanit');
    // Rehber bilgisi gelene kadar (en çok 3 sn) satır boş kalır; oyuncu dokunurken içerik değişmesin
    var bekle = !bek && Date.now() - B.acilis < 3000 && d._secimRozet !== 'canli'; el.style.visibility = bekle ? 'hidden' : ''; if (bekle) { clearTimeout(B.bz); B.bz = setTimeout(function () { serit(); levhalar(); navTaze(); }, 300); return; }
    if (d._secimRozet === 'canli') h = satir('Seçim sonuçları açıklanıyor', 'Oylar il il sayılıyor', 'Canlı izle', function () { g('sekmeAc')('k_secim'); });
    else if (!T.tanitim && bek && !bek.yeni) {
      el.classList.add('tanit');
      h = '<div class="yz"><b>Yeni ana ekranın: Meydan</b><small>Alt menüdeki on bölüm artık on bina. Bölümlerin içi aynı, hiçbir şey silinmedi.</small></div><div class="md-iki"><button type="button" class="md-git iki" data-md-e="eski">Eski menü</button><button type="button" class="md-git" data-md-e="tamam">Tamam</button></div>';
      EYLEM.tamam = function () { T.tanitim = 1; yaz(); serit(); }; EYLEM.eski = function () { modSec('eski'); };
    } else if (v && v.odul_hazir) h = satir('Başlangıç ödülün hazır', 'İlk adımlarını bitirdin', 'Ödülü al', function (b) { REHBER.odulAl(b); setTimeout(function () { B.iaZ = 0; tazele(); }, 1500); });
    else if (v && siradaki(v)) {
      var a = siradaki(v), n = v.adimlar.filter(function (x) { return x.tamam; }).length;
      h = satir(a.ad, a.neden || 'İlk adımların: ' + n + ' / ' + v.adimlar.length, 'Git', function () { REHBER.git(a.kod); }, '<div class="md-cub" role="img" aria-label="İlk adımların, ' + n + ' / ' + v.adimlar.length + ' tamam">' + v.adimlar.map(function (x) { return '<i class="' + (x.tamam ? 't' : '') + '"></i>'; }).join('') + '</div>');
    } else {
      l = isListesi();
      if (l.length) { h = satir(l[0][0], l.length > 1 ? l.length + ' iş bekliyor, hepsini gör' : l[0][1], l[0][2], l[0][3], '', l.length > 1); EYLEM.hepsi = function () { g('ekranAc')(islerEkrani); }; }
      else if (d._secimRozet === 'sonuc') h = satir('Seçim sonuçları açıklandı', 'Türkiye geneli ve il il sonuçlar', 'Gör', function () { g('sekmeAc')('k_secim'); });
      else if (magazaBilgi() && magazaBilgi().bas && !(canli() && canli().yilbasi())) { var mb = magazaBilgi().bas; h = satir('Başlangıç Paketi seni bekliyor', para(Number(mb.miktar) + Number(mb.ikram || 0) + Number(mb.kampanya_ek || 0)) + ' ve ' + mb.gun + ' günlük Siyaset Kartı', 'İncele', function () { git('magaza'); }); }
      else if (canli() && canli().yilbasi()) h = satir('Mutlu yıllar!', 'Gökyüzüne dokun, havai fişek at', 'Kutla', function () { canli().kutla(); });
      else h = satir('Bugün ülkede neler oldu?', 'Haberler, seçim takvimi ve gelişmeler', 'Gündem', function () { git('gundem'); });
    }
    if (el._h !== h) { el._h = h; el.innerHTML = h; }
  }
  function islerEkrani() {
    stil(); var l = isListesi();
    g('iskelet')('Seni bekleyenler', '<div class="md-ek">' + (l.length ? l.map(function (x, i) { return '<button type="button" class="md-sat" data-i="' + i + '"><span><b>' + esc(x[0]) + '</b><small>' + esc(x[1]) + '</small></span><em>' + esc(x[2]) + '</em></button>'; }).join('') : '<p class="md-bos">Seni bekleyen bir iş kalmadı.</p>') + '</div>', { geri: true });
    var k = document.querySelector('#icerik .md-ek'); if (k) k.onclick = function (ev) { var b = ev.target.closest('[data-i]'); if (b && l[+b.getAttribute('data-i')]) l[+b.getAttribute('data-i')][3](); };
  }

  /* ---------------------------------------------------------------- ana ekran */
  function rozet(k) {
    var d = Dx() || {}, bi = d._bekleyenIs || {}, n;
    if (k === 'magaza') { n = magazaBilgi(); return n && n.rozet ? '<em class="mgz">' + esc(n.rozet) + '</em>' : ''; }
    if (k === 'secim') { if (d._secimRozet) return '<em class="' + (d._secimRozet === 'sonuc' ? 'sonuc' : '') + '">' + (d._secimRozet === 'sonuc' ? 'Sonuç' : 'Canlı') + '</em>'; n = ((d.durum || {}).takvim || []).filter(function (s) { return s.asama === 'oy' && !s.oy_verdim && !s.oy_engeli; }).length; }
    else if (k === 'sohbet') n = sohbetSayi();
    else if (k === 'meclis') n = Math.max(bi.meclis || 0, B.isler.filter(function (x) { return x.tur === 'oylama'; }).length);
    else n = bi[k] || 0;
    return n > 0 ? '<em>' + (n > 99 ? '99+' : n) + '</em>' : '';
  }
  function levhalar() {
    var y = document.getElementById('mdBina'); if (!y) return;
    var hd = hedefBolum();
    var h = '<button type="button" class="md-b" data-md-anit aria-label="Anıtkabir: ' + ANIT_ALT + '" style="left:8%;top:13.5%;width:84%;height:15.5%"></button><span class="md-ad" aria-hidden="true" style="left:50%;top:27.9%;--r:#e8e4da">' + I.anit + 'Anıtkabir</span>' +
      SIRA.map(function (k) { var s = sek(k), q = YER[k]; return '<button type="button" class="md-b" data-md-b="' + k + '" aria-label="' + esc(s.ad) + ': ' + esc(ALT[k]) + '" style="left:' + q[2] + '%;top:' + q[3] + '%;width:' + q[4] + '%;height:' + q[5] + '%"><span class="md-gizli" aria-hidden="true">' + esc(s.ad) + '</span></button><span class="md-ad' + (hd === k ? ' hedef' : '') + '" aria-hidden="true" style="left:' + q[0] + '%;top:' + q[1] + '%;--r:' + s.r[0] + '">' + svg(s.ik) + esc(s.ad) + rozet(k) + '</span>'; }).join('');
    if (y._h !== h) { y._h = h; y.innerHTML = h; }
    var W = y.clientWidth; if (W) y.querySelectorAll('.md-ad').forEach(function (e) { var q = e.offsetWidth / 2, x = parseFloat(e.style.left) / (e.style.left.indexOf('%') > 0 ? 100 / W : 1); var n = Math.min(W - q - 6, Math.max(q + 6, x)); if (Math.abs(n - x) > .5) e.style.left = n + 'px'; });
  }
  /* ---------------------------------------------------------------- mağaza (30.12.2026): kampanya ve Başlangıç Paketi
     Bilgi magaza.js'in zaten okuduğu durumdan gelir (MGZ.durum); ayrı istek yok. Başlangıç Paketi'ni alana kart bir daha çıkmaz. */
  function para(n) { return Math.round(Number(n) || 0).toLocaleString('tr-TR') + ' ₺'; }
  function magazaBilgi() {
    var m = window.MGZ && MGZ.durum; if (!m || m.satis_acik === false) return null;
    var an = Date.now(), kp = m.kampanya && new Date(m.kampanya.bit).getTime() > an ? m.kampanya : null, bas = (m.paketler || []).filter(function (p) { return p.baslangic && p.alinabilir; })[0] || null;
    return { kampanya: kp, bas: bas, rozet: kp ? '%' + kp.oran + ' hediye' : bas && Number(bas.ikram) > 0 ? 'Hediye' : '' };
  }
  function magazaKart() {
    var b = magazaBilgi(), h = ''; if (!b) return '';
    if (b.kampanya) h += '<button type="button" class="md-kmp" data-md-b="magaza"><span class="ik">' + I.hediye + '</span><span class="yz"><b>' + esc(b.kampanya.ad) + ': %' + esc(b.kampanya.oran) + ' fazla oyun parası</b><small>Bütün para paketlerinde. ' + esc(b.kampanya.son) + ' biter.</small></span>' + I.ok + '</button>';
    if (b.bas) {
      var p = b.bas, top = Number(p.miktar) + Number(p.ikram || 0) + Number(p.kampanya_ek || 0), f = window.MGZ && MGZ.fiyat ? MGZ.fiyat(p) : '';
      h += '<button type="button" class="md-bas" data-md-b="magaza"><span class="tek">Yalnız bir kez alınır</span><b>Başlangıç Paketi</b><span class="tut">' + esc(para(top)) + '</span><span class="alt">ve ' + esc(p.gun) + ' günlük Siyaset Kartı' + (m2Gunluk() ? ': her gün ' + esc(para(m2Gunluk())) : '') + '</span><span class="md-git">' + (f ? esc(f) + ' · İncele' : 'İncele') + '</span></button>';
    }
    return h ? '<div class="md-mgz" id="mdMgz">' + h + '</div>' : '';
  }
  function m2Gunluk() { var m = window.MGZ && MGZ.durum; return m && m.kart ? Number(m.kart.gunluk) || 0 : 0; }
  function magazaTaze() { var bi = magazaBilgi(), r = document.getElementById('mdMgzRz'), z = bi && bi.kampanya ? '%' + bi.kampanya.oran : ''; if (r && r.textContent !== z) r.textContent = z; var y = document.getElementById('mdMgzYer'); if (!y) return; var h = magazaKart(); if (y._h !== h) { y._h = h; y.innerHTML = h; } }
  function rol() {
    var p = profil(), m = (p.makamlar || [])[0], ad = '', il = p.il_ad || '';
    try { if (p.gb) ad = 'Genel Başkan'; else if (m && typeof MAKAM_AD !== 'undefined') ad = MAKAM_AD[m.tur] || ''; } catch (_) {}
    if (!ad && p.parti) ad = p.parti.kisa || p.parti.ad;
    return [ad || (p.parti ? '' : 'Vatandaş'), il].filter(Boolean).join(', ');
  }
  function boy() {
    var k = document.querySelector('#icerik .md-kap'), u = document.getElementById('mdUst'); if (!k || !u) return;
    k.style.paddingTop = Math.max(0, Math.ceil(u.offsetHeight + 8 - k.clientWidth * 2060 / 1014 * .137)) + (canli() ? canli().ekGok() : 0) + 'px'; if (canli()) canli().olc(); if (window.SO_M3D) SO_M3D.olc();
  }
  function meydanEkrani() {
    if (!acik()) { var sa = g('sekmeAc'); return sa ? sa('gundem') : null; }
    stil();
    var d = Dx() || {}, p = profil(), cz = p.cuzdan || {}, app = document.getElementById('app'), por = '';
    try { por = g('portre') && p.kad ? portre(p.kad, p.parti && p.parti.renk) : ''; } catch (_) {}
    app.classList.add('md-acik');
    var gun = zaman() === 'gun';
    g('iskelet')('Meydan\u2060', '<div class="md" style="--md-gok:' + (gun ? '#a9bfd2' : '#a5a2ab') + '"><div class="md-kap"><div class="md-sahne"><img src="' + ana() + '" onerror="this.onerror=null;this.src=\'' + UZAK + ana().slice(7) + '\'" alt="Başkentin üstten görünümü: tepede Anıtkabir, önünde Meclis ve on bina" fetchpriority="high"><div id="mdBina" style="position:absolute;inset:0"></div></div></div>' +
      '<div class="md-alt"><div id="mdMgzYer"></div><h2>Bütün bölümler</h2><div class="md-izg"><button type="button" class="gen" data-md-anit><img src="' + foto('anitkabir') + '" alt="" loading="lazy"><b>Anıtkabir</b><small>' + ANIT_ALT + '</small></button>' +
      SIRA.map(function (k) { return '<button type="button" data-md-b="' + k + '"><img src="' + foto(k) + '" alt="" loading="lazy"><b>' + esc(sek(k).ad) + '</b><small>' + esc(ALT[k]) + '</small></button>'; }).join('') + '</div>' +
      '<div class="md-ayar"><h2>Alt menündeki yer</h2><p>En çok girdiğin bölümü seç, alt menüde hep dursun.</p><div class="md-cip" id="mdCip">' + cipler() + '</div>' +
      (g('soPaMenu') ? '<button type="button" class="md-dz" data-md-x="menu">' + I.menu + 'Tüm menü listesi' + I.ok + '</button>' : '') +
      (g('yardimMerkeziAc') ? '<button type="button" class="md-dz" data-md-x="yardim">' + svg('soru') + 'Nasıl yapılır?' + I.ok + '</button>' : '') +
      (canli() ? canli().ayarDugmesi(I.ok) : '') + (window.SO_M3D ? SO_M3D.ayarDugmesi() : '') +
      '<button type="button" class="md-dz" data-md-x="eski">' + svg('akis') + 'Eski menüye dön' + I.ok + '</button></div></div></div>');
    app.classList.add('md-acik');
    var ic = document.getElementById('icerik'); if (!ic) return;
    var es = document.getElementById('zilSayi'); if (es) es.removeAttribute('id');   // gizli üst çubuktaki sayaç; asıl sayaç aşağıda
    ['mdUst', 'mdDurum'].forEach(function (x) { var e = document.getElementById(x); if (e) e.remove(); });
    ic.insertAdjacentHTML('afterend', '<div class="md-ust" id="mdUst"><div class="md-s"><button type="button" class="md-por" data-md-x="ben" aria-label="Profilim">' + por + '</button><button type="button" class="md-kim" data-md-x="ben" aria-label="Profilim"><b>' + esc(p.kad || '') + '</b><small>' + esc(rol()) + '</small></button>' +
      '<button type="button" class="md-para' + (cz.dolu || cz.gunun_ilki ? ' dolu' : '') + '" data-md-x="para" aria-label="Cüzdan">' + (g('paraKisa') ? paraKisa(cz.para) : '') + '</button>' +
      (g('magazaEkrani') ? '<button type="button" class="md-ik" data-md-x="magaza" aria-label="Mağaza">' + I.canta + '<i id="mdMgzRz"></i></button>' : '') +
      '<button type="button" class="md-ik" data-md-x="zil" aria-label="Bildirimler">' + I.zil + '<span id="zilSayi">' + rozetSayi((d.okunmamis || {}).bildirim) + '</span></button></div>' +
      '<button type="button" class="md-araB" data-md-x="ara">' + I.ara + '<span>Ne yapmak istiyorsun?</span></button>' + (window.YBK ? YBK.meydan() : '') + '</div><div class="md-durum" id="mdDurum"></div>');
    app.classList.toggle('asagi', ic.scrollTop > 30);
    ic.addEventListener('scroll', function () { app.classList.toggle('asagi', ic.scrollTop > 30); }, { passive: true });
    ic.querySelector('.md').onclick = tikla; document.getElementById('mdUst').onclick = tikla;
    document.getElementById('mdDurum').onclick = function (ev) { var b = ev.target.closest('[data-md-e]'), f = b && EYLEM[b.getAttribute('data-md-e')]; if (f) f(b); };
    if (!B.acilis) B.acilis = Date.now();
    if (canli()) canli().kur(ic.querySelector('.md-kap'));
    if (window.MGZ && !MGZ.durum && MGZ.durumYukle) MGZ.durumYukle().then(function () { levhalar(); serit(); magazaTaze(); }, function () {});
    boy(); levhalar(); serit(); magazaTaze(); tazele(); if (window.SO_M3D) SO_M3D.kur(ic.querySelector('.md-kap'));
    try { if (g('portreleriTazele')) portreleriTazele(document.getElementById('mdUst')); } catch (_) {}
  }
  function cipler() { var y = YERLER.indexOf(T.yer) >= 0 ? T.yer : 'ekonomi'; return YERLER.map(function (k) { return '<button type="button" data-md-yer="' + k + '" aria-pressed="' + (k === y) + '">' + svg(sek(k).ik) + esc(sek(k).ad) + '</button>'; }).join(''); }
  function yerSec(k) {
    if (YERLER.indexOf(k) < 0) return; T.yer = k; yaz();
    var c = document.getElementById('mdCip'); if (c) c.innerHTML = cipler();
    navTaze(); var t = g('toast'); if (t) t(sek(k).ad + ' artık alt menünde.');
  }
  function tikla(ev) {
    var b = ev.target.closest && ev.target.closest('button'); if (!b) return;
    var k = b.getAttribute('data-md-b'), x = b.getAttribute('data-md-x'), ek = g('ekranAc'), pa = g('soPa');
    if (b.hasAttribute('data-md-yer')) return yerSec(b.getAttribute('data-md-yer'));
    if (k || b.hasAttribute('data-md-anit')) {
      var f = function () { if (k) git(k); else ek(anitkabirEkrani); }, kap = document.querySelector('#icerik .md-kap');
      if (!b.classList.contains('md-b') || azHareket() || !kap) return f();
      if (window.SO_M3D && SO_M3D.ucus(k || 'anitkabir', f)) return;   // 3B şehirde kamera binaya uçar
      var q = k ? YER[k] : [0, 0, 8, 13.5, 84, 15.5]; kap.firstElementChild.style.transformOrigin = (q[2] + q[4] / 2) + '% ' + (q[3] + q[5] / 2) + '%'; kap.classList.add('gir'); setTimeout(f, 170); return;
    }
    if (x === 'ben') git('ben');
    else if (x === 'para') g('sekmeAc')('hayat');
    else if (x === 'magaza') { if (pa) pa('magaza'); else ek(window.magazaEkrani); }
    else if (x === 'zil') { if (pa) pa('bildirim'); else ek(bildirimEkrani); }
    else if (x === 'ara') { ek(aramaEkrani); var i = document.getElementById('mdAra'); if (i) i.focus(); }
    else if (x === 'menu') soPaMenu();
    else if (x === 'yardim') yardimMerkeziAc();
    else if (x === 'hareket') canli().hareketDegis();
    else if (x === 'uc') SO_M3D.degis();
    else if (x === 'eski') modSec('eski');
  }

  /* ---------------------------------------------------------------- arama */
  function norm(x) { return String(x || '').toLocaleLowerCase('tr-TR').replace(/ı/g, 'i').replace(/ğ/g, 'g').replace(/ü/g, 'u').replace(/ş/g, 's').replace(/ö/g, 'o').replace(/ç/g, 'c').replace(/[âà]/g, 'a').replace(/î/g, 'i').replace(/û/g, 'u').replace(/[^a-z0-9 ]/g, ' '); }
  var DOLGU = ' bir ben bana beni benim icin nasil nerede nereden nerden nereye istiyorum ediyorum edicem edecegim ederim yapacagim yapicam yaparim yapabilirim bulamadim bulamiyorum alamadim alamiyorum goremiyorum var yok mi mu ne neden olur olurum olmak gelen geldi lutfen hocam merhaba ve ya da ile ';
  var KEL = { 'Bildirimler': 'teklif kabul davet onay cevap yanıt', 'Valilik': 'vali olmak sınav', 'Adliye ve Yargı': 'avukat olmak ruhsat dava aç şikayet mahkeme', 'Kitaplar ve Yayınevleri': 'kitap yaz roman', 'Sandık': 'oy kullan aday ol başvuru takvim', 'Hayat': 'maaş topla para kumbara statü kıdem', 'Profilim': 'ad değiştir taşın portre çıkış ayar', 'Partiler': 'partiye katıl parti kur üye ol ittifak', 'Dernekler': 'dernek kur vakıf', 'Yönetime yaz': 'destek yardım hata şikayet öneri', 'Ekonomi': 'şirket kur banka kredi para gönder altın döviz borsa emlak ev arsa ihale', 'Sohbet': 'özel mesaj konuş tavla okey satranç oyun salonu dama', 'Gündem': 'haber seçim takvimi' };
  function dizin() {
    var m = SO_ALT_MENU.merkezler(), l = [], var1 = {};
    var ekle = function (x, k) { try { if (x.gor && !x.gor()) return; } catch (_) { return; } var a = k + '|' + x.ad; if (var1[a]) return; var1[a] = 1; l.push({ ad: x.ad, alt: x.alt || '', ik: x.ik, k: k, git: x.git, m: norm(x.ad + ' ' + (x.alt || '') + ' ' + (KEL[x.ad] || '')) }); };
    ['gundem', 'sohbet', 'ekonomi'].forEach(function (k) { ekle({ ad: sek(k).ad, alt: ALT[k], ik: sek(k).ik, git: function () { git(k); } }, k); });
    Object.keys(m).forEach(function (k) { (m[k].vitrin || []).forEach(function (x) { ekle(x, k); }); m[k].bolumler.forEach(function (b) { b[1].forEach(function (x) { ekle(x, k); (x.alt_kartlar || []).forEach(function (y) { ekle(y, k); }); }); }); });
    return l;
  }
  function aramaEkrani() {
    stil(); var liste = dizin(), eylem = [];
    g('iskelet')('Ara', '<div class="md-ek"><input id="mdAra" class="md-in" type="search" enterkeyhint="search" autocomplete="off" autocorrect="off" spellcheck="false" placeholder="Örneğin: partiye katıl, maaş, avukat" aria-label="Ne yapmak istiyorsun?"><div id="mdSon" aria-live="polite"></div></div>', { geri: true });
    var ipt = document.getElementById('mdAra'), son = document.getElementById('mdSon'); if (!ipt || !son) return;
    var sat = function (ad, alt, ik, renk, f) { return '<button type="button" class="md-sat" data-i="' + (eylem.push(f) - 1) + '"' + (renk ? ' style="--r:' + renk + '"' : '') + '>' + ik + '<span><b>' + esc(ad) + '</b><small>' + esc(alt) + '</small></span>' + I.ok + '</button>'; };
    var soru = function (x) { return sat(x.s, 'Adım adım anlatım', svg('soru'), '', function () { SO_YARDIM.cevap(x.id); }); };
    var yaz_ = function () {
      eylem = []; var q = ipt.value, n = norm(q).trim(), h = '', Y = window.SO_YARDIM;
      if (!n) {
        var ls = Y && Y.sorular ? Y.sorular() : [], yeni = !!ia(), ids = yeni ? ['maas', 'para', 'partikatil', 'takvim', 'sohbet', 'oysart'] : ['paragonder', 'aday', 'sirketlerim', 'sonuc', 'makam', 'cuzdan'];
        h = ls.length ? '<h3>' + (yeni ? 'Yeni başlayanlar bunları soruyor' : 'Çok sorulanlar') + '</h3>' + ids.map(function (i) { return ls.filter(function (x) { return x.id === i; })[0]; }).filter(Boolean).map(soru).join('') : '';
      } else {
        var kel = n.split(/\s+/).filter(function (w) { return w.length > 1 && DOLGU.indexOf(' ' + w + ' ') < 0; }); if (!kel.length) kel = n.split(/\s+/);
        var puan = function (m, ad) { var w = m.split(' '), a = norm(ad).split(' '), p = 0; for (var i = 0; i < kel.length; i++) { var x = kel[i], ko = x.length > 4 ? x.slice(0, 4) : x, t = 0; if (w.indexOf(x) >= 0) t = 4; else if (w.some(function (z) { return z.length > 3 && x.indexOf(z) === 0; })) t = 3.5; else if (w.some(function (z) { return z.indexOf(x) === 0; })) t = 3; else if (x.length > 4 && w.some(function (z) { return z.indexOf(ko) === 0; })) t = 1.5; if (t && a.some(function (z) { return z.length > 2 && (z.indexOf(x) === 0 || (z.length > 3 && x.indexOf(z) === 0)); })) t += 2; p += t; } return p; };
        var bl = liste.map(function (o) { return [puan(o.m, o.ad), o]; }).filter(function (o) { return o[0] >= 1.5; }).sort(function (a, b) { return b[0] - a[0]; });
        if (bl.length) bl = bl.filter(function (o) { return o[0] >= bl[0][0] * .45; }).slice(0, 8);
        var yr = []; try { yr = Y && Y.ara ? Y.ara(q, 4) : []; } catch (_) {}
        if (kel.some(function (w) { return /^(anitk|anit$|ataturk|atam$)/.test(w); })) h += sat('Anıtkabir', ANIT_ALT, I.anit, '#e8e4da', function () { g('ekranAc')(anitkabirEkrani); });
        if (bl.length) h += '<h3>Bölümler</h3>' + bl.map(function (o) { return sat(o[1].ad, o[1].alt && o[1].alt.length < 60 ? o[1].alt : sek(o[1].k).ad + ' bölümünde', svg(o[1].ik), sek(o[1].k).r[0], o[1].git); }).join('');
        if (yr.length) h += '<h3>Nasıl yapılır?</h3>' + yr.map(soru).join('');
        if (!h) h = '<p class="md-bos">“' + esc(q) + '” için bir yer bulamadım. Başka bir kelime dene ya da aşağıdakileri kullan.</p>';
        h += '<h3>Bunlar da var</h3>' + (g('soPaMenu') ? sat('Bütün menüde ara', 'Ekonomi ve Adliye’nin içindeki işlemler dahil', I.menu, '', function () { var s = ipt.value; soPaMenu(); setTimeout(function () { var k2 = document.getElementById('paAraKutu'); if (k2) { k2.value = s; if (g('soPaAra')) soPaAra(s); } }, 260); }) : '') +
          (g('oyuncuAramaAc') ? sat('Oyuncu ara', 'Bir oyuncuyu adıyla bul', I.ara, '', function () { oyuncuAramaAc(); }) : '') + (g('yonetimeYazEkrani') ? sat('Yönetime sor', 'Soru, hata ve şikâyet', svg('zarf'), '', function () { g('ekranAc')(window.yonetimeYazEkrani); }) : '');
      }
      son.innerHTML = h;
    };
    ipt.value = B.sorgu || ''; ipt.oninput = function () { B.sorgu = ipt.value; yaz_(); }; son.onclick = function (ev) { var b = ev.target.closest('[data-i]'), f = b && eylem[+b.getAttribute('data-i')]; if (f) try { f(); } catch (_) { var t = g('toast'); if (t) t('Bu bölüm şu an açılamadı.', true); } };
    yaz_();
  }

  /* ---------------------------------------------------------------- Anıtkabir */
  function anitkabirEkrani() {
    stil();
    g('iskelet')('Anıtkabir', '<div class="md-ek md-an"><div class="md-an-f"><img src="' + foto('anitkabir') + '" alt="Anıtkabir mozolesi ve tören meydanı"><div><h2>Anıtkabir</h2><p>' + ANIT_ALT + '</p></div></div><blockquote>“Yurtta sulh, cihanda sulh.”<cite>K. Atatürk</cite></blockquote>' + (window.ANI ? ANI.anitKapi() : '') + '<h3>Atatürk ve Cumhuriyet</h3><dl>' +
      TARIH.map(function (t) { return '<div><dt>' + t[0] + '</dt><dd>' + t[1] + '</dd></div>'; }).join('') + '</dl><figure><img src="' + foto('atli') + '" alt="Meclis önündeki atlı Atatürk Anıtı" loading="lazy"><figcaption>Meclis’in önündeki Atatürk Anıtı. Cephede onun sözü yazar: “Egemenlik kayıtsız şartsız milletindir.”</figcaption></figure></div>', { geri: true });
  }

  /* ---------------------------------------------------------------- her çizimde: bölüm fotoğrafı, "Alt menüye koy", Hesabım'daki tercih */
  function isle() {
    var app = document.getElementById('app'), d = Dx(); if (!app || !d) return;
    var md = !!app.querySelector('#icerik .md');
    if (app.classList.contains('md-acik') !== md) app.classList.toggle('md-acik', md);
    if (!md) { app.classList.remove('asagi'); }
    document.documentElement.classList.toggle('md-m', acik());
    donusSatiri(app, d);
    var kok = app.querySelector('[data-am-merkez]'); if (!kok || kok._md) return; kok._md = 1; stil();
    var k = kok.getAttribute('data-am-merkez');
    if (acik()) {
      var hr = kok.querySelector('.am-hero');
      if (hr) {
        hr.style.setProperty('--md-f', 'url("' + foto(k) + '")'); hr.classList.add('md-foto');
        if (YERLER.indexOf(k) >= 0 && yer() !== k) { var b = document.createElement('button'); b.type = 'button'; b.className = 'md-koy'; b.innerHTML = I.igne + 'Alt menüye koy'; b.onclick = function (ev) { ev.stopPropagation(); b.remove(); yerSec(k); }; hr.appendChild(b); }
      }
    }
    if (k === 'ben' && !T.kapali) {
      var y = document.createElement('div'); y.innerHTML = secHtml(); y = y.firstChild;
      var hero = kok.querySelector('.am-hero'); if (hero) hero.insertAdjacentElement('afterend', y); else kok.insertBefore(y, kok.firstChild);
    }
  }
  // 29.12.2026 (Ercan: "eski yeni arası değiştirme seçeneği aç, istediği zaman değiştirebilsin"): iki seçenekli düğme.
  // Yerleri: Hesabım'ın en üstü ve Menü çekmecesinin üstü (premium_arayuz.js menuHtml).
  function secHtml() {
    if (!window.SO_ALT_MENU || kapali()) return '';
    stil(); var yeni = acik(), d = function (m, ad, sec) { return '<button type="button" role="radio" aria-checked="' + sec + '" onclick="SO_MEYDAN.sec(\'' + m + '\')">' + ad + '</button>'; };
    return '<section class="md-hsp"><b id="mdSecAd">Ana ekran ve menü</b><div class="md-sec" role="radiogroup" aria-labelledby="mdSecAd">' + d('yeni', 'Yeni (Meydan)', yeni) + d('eski', 'Eski menü', !yeni) + '</div><small>İstediğin zaman değiştirebilirsin.</small></section>';
  }
  function sec(m) { if ((m !== 'eski') !== acik()) modSec(m); }
  // Eski menüdeyken Gündem'in üstünde dönüş satırı: yanlışlıkla basan hemen geri döner; çarpıya basınca bir daha çıkmaz
  function donusSatiri(app, d) {
    var var_ = document.getElementById('mdDonus'), goster = T.mod === 'eski' && !T.bant && !kapali() && !!window.SO_ALT_MENU && d.sekme === 'gundem' && !(d.yigin && d.yigin.length);
    var ic = goster && app.querySelector(':scope > #icerik'), nv = goster && app.querySelector(':scope > nav.sekmeler');
    if (!ic || !nv) { if (var_) var_.remove(); return; }
    if (var_) return;
    stil(); var b = document.createElement('div'); b.id = 'mdDonus'; b.className = 'md-donus';
    b.innerHTML = '<span>Eski menüdesin</span><button type="button" class="md-git">Yeni menüye geç</button><button type="button" class="md-kpt" aria-label="Bu satırı kapat">×</button>';
    b.querySelector('.md-git').onclick = function () { modSec('yeni'); };
    b.querySelector('.md-kpt').onclick = function () { T.bant = 1; yaz(); b.remove(); var t = g('toast'); if (t) t('Fikrin değişirse: Hesabım’ın en üstü.'); };
    ic.insertAdjacentElement('beforebegin', b);
  }
  // Rehber metinlerindeki "alt menüyü kaydır" anlatımları yeni düzene göre
  function yolCevir(t) {
    if (!acik() || typeof t !== 'string') return t;
    return t.replace('Alt menüyü sağa sola kaydır: Gündem, Sohbet, Ekonomi, Devlet, Meclis, Parti, Seçim, Medya, Toplum ve Hesabım.', 'Alt menüden Meydan’a dokun: Gündem, Sohbet, Ekonomi, Devlet, Meclis, Parti, Seçim, Medya, Toplum ve Hesabım birer bina olarak durur.').replace('Her sekme kendi konusundaki', 'Her bina kendi konusundaki')
      .replace(/Alt menü › Menü › arama kutusu/g, 'Meydan › Ne yapmak istiyorsun?').replace(/Alt menü › Menü › /g, 'Menü › ').replace(/Alt menüyü sola kaydır, en sondaki Hesabım/g, 'Alt menüde en sağdaki Hesabım')
      .replace(/Alt menü › (Ekonomi|Devlet|Meclis|Parti|Seçim|Medya|Toplum)/g, 'Meydan › $1').replace(/Alt menüden (Ekonomi|Devlet|Meclis|Parti|Seçim|Medya|Toplum)/g, 'Meydan’dan $1').replace(/Alt menüde (Ekonomi|Devlet|Meclis|Parti|Seçim|Medya|Toplum) sekmesine/g, 'Meydan’da $1 binasına');
  }
  function tanimla() { try { if (typeof EKRAN === 'object' && EKRAN) EKRAN.meydan = function () { return meydanEkrani(); }; } catch (_) {} }
  tanimla();
  function kur() {
    var app = document.getElementById('app'); if (!app) return;
    tanimla();
    // Oyun, bu dosya okunmadan önce Gündem'le açıldıysa (çok hızlı bağlantı) ilk ekranı Meydan yap
    try { var d0 = Dx(); if (acik() && d0 && d0.durum && d0.durum.profil && d0.sekme === 'gundem' && !(d0.yigin && d0.yigin.length) && (d0._ekranNo || 0) <= 1) sekmeAc('meydan'); } catch (_) {}
    new MutationObserver(isle).observe(app, { childList: true });
    addEventListener('resize', function () { if (app.classList.contains('md-acik')) { boy(); var y = document.getElementById('mdBina'); if (y) y._h = ''; levhalar(); } });
    // Meydan açıkken: iş satırı ve sayaçlar (çizim yok, sunucuya en çok 90 sn'de bir istek)
    setInterval(function () { if (document.hidden || !app.classList.contains('md-acik')) return; if (!acik()) { g('sekmeAc')('gundem'); return; } levhalar(); serit(); magazaTaze(); tazele(); }, 6000);
    isle();
  }
  window.SO_MEYDAN = { boy: boy, acik: acik, navKur: navKur, ekran: meydanEkrani, arama: aramaEkrani, anitkabir: anitkabirEkrani, mod: modSec, sec: sec, secHtml: secHtml, yer: yer, yerSec: yerSec, yol: yolCevir, ev: function () { return acik() ? 'meydan' : 'gundem'; } };
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', kur); else kur();
})();
