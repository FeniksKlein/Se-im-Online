/* =====================================================================
   29.12.2026 · MEYDAN 3B (Ercan: "Yayına al telefon eskiyse kaldırmıyorsa otomatik düşür")
   Ana ekrandaki resmin yerine gerçek zamanlı üç boyutlu şehir. Motor, three.js ve şehir verisi docs/meydan/3b/ altında (~1,3 MB,
   bir kez iner, Pages'ten); pakete girmez. Kaynak: gelistirici/meydan/3b/OKU.md
   · Önce her zaman bugünkü resim görünür; 3B arkada hazırlanır, hazır olunca yumuşakça yerine geçer. Hazır olmazsa resim kalır.
   · Otomatik düşürme: telefon yetişemezse kademe 0→1→2→3 iner (netlik, ışın izleme, yansıma, sis), 3 de ağır gelirse 3B kapanır
     ve o telefonda 30 gün denenmez. Kademe telefonda saklanır, sonraki girişte oradan başlar (14 günde bir bir üst kademe denenir).
     Belleği 2 GB ve altı, WebGL2'si olmayan, "hareketi azalt" ya da "veri tasarrufu" açık telefonda hiç yüklenmez.
   · Çökme koruması: 3B açılırken uygulama kapandıysa sonraki giriş 2. kademeden başlar; ikinci kez olursa 30 gün denenmez.
   · Pil: boşta 30 kare; ekran gizliyken, başka bölümdeyken, aşağı kayınca ve 90 sn dokunulmayınca durur.
   · Kapatma: oyuncu Meydan'ın altından; herkes için Canlı Oyun Yönetimi › "Meydan 3B" (kod meydan_3b).
   · Kural: Anıtkabir ve Atatürk anıtının üstüne hiçbir şey çizilmez, hiçbir partiye bağlanmaz.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_M3D) return;
  var UZAK = 'https://feniksklein.github.io/Se-im-Online/meydan/3b/', SUR = '2', GUN = 864e5;
  var M = null, tuval = null, kap = null, hazir = false, yukleniyor = null, zmn = 0, dok = 0, kayip = 0, ucuyor = 0, olcu = [0, 0, 0], sonAci = 0, onayZ = 0, sonOlay = '', yer = null;
  var L = {}; try { L = JSON.parse(localStorage.getItem('so_m3') || '{}') || {}; } catch (_) { L = {}; }
  if (L.v !== SUR) L = { v: SUR, kapali: L.kapali, tanit: L.tanit };   // motor yenilenince eski telefon kararı sıfırlanır
  function yaz() { try { localStorage.setItem('so_m3', JSON.stringify(L)); } catch (_) {} }
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function canli() { return window.SO_MEYDAN_CANLI || null; }
  function sakin() { try { if (localStorage.getItem('so_meydan_dur') === '1') return true; } catch (_) {} try { return matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (_) { return false; } }
  function sunucuAcik() { try { return !(window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.rev != null) || UZAKTAN.modulAcik('meydan_3b'); } catch (_) { return true; } }
  function zayif() { var n = navigator, b = n.connection || {}; return (n.deviceMemory && n.deviceMemory <= 2) || !window.WebGL2RenderingContext; }
  function baglanti() { var b = navigator.connection || {}; return !b.saveData && !/^(slow-2g|2g)$/.test(b.effectiveType || ''); }
  function uygun() { return sunucuAcik() && !L.kapali && !sakin() && !zayif() && !(L.y > Date.now()); }
  function var_() { return !!(M && hazir && kap && kap.isConnected && kap.classList.contains('m3')); }

  function stil() {
    if (document.getElementById('m3Stil')) return; var s = document.createElement('style'); s.id = 'm3Stil';
    s.textContent = '#m3Tuval{position:absolute;left:0;width:100%;display:block;opacity:0;transition:opacity .8s;pointer-events:none}.md-kap.m3 #m3Tuval{opacity:1}.md-kap.m3b .md-sahne{touch-action:pan-y;-webkit-user-select:none;user-select:none}' +
      '.md-kap.m3s .md-sahne>img,.md-kap.m3s #mdcTuval,.md-kap.m3s #mdcLed,.md-kap.m3s #mdcPerde{visibility:hidden!important}.md-kap.ucs .md-ad,.md-kap.ucs #mdcOlay{opacity:0;transition:opacity .15s}.md-kap.ucs .md-b{pointer-events:none}';
    document.head.appendChild(s);
  }
  function betik(ad) { return new Promise(function (ok, no) { var s = document.createElement('script'); s.src = UZAK + ad + '?v=' + SUR; s.onload = ok; s.onerror = function () { s.remove(); no(new Error(ad)); }; document.head.appendChild(s); }); }
  function indir() {   // three.js, şehir verisi ve motor: bir oturumda bir kez
    if (window.SO_M3 && window.SO_M3_VERI && window.THREE) return Promise.resolve();
    if (!yukleniyor) yukleniyor = Promise.all([window.THREE ? null : betik('three.min.js'), betik('veri.js'), betik('motor.js')]).catch(function (e) { yukleniyor = null; throw e; });
    return yukleniyor;
  }
  function ekranda() { return !!(kap && kap.isConnected && !document.hidden); }
  function kur(k) {
    kap = k; if (!kap) return; stil(); dok = Date.now(); ucuyor = 0; clearTimeout(zmn); sonOlay = ''; yer = new WeakMap();
    if (!uygun()) { if (M) kapat(); return; }
    surukle();
    if (M) { yerlestir(); if (hazir) goster(true); return; }
    if (baglanti()) zmn = setTimeout(baslat, 900);   // önce ekran otursun
  }
  function yerlestir() { var s = kap.querySelector('.md-sahne'), o = document.getElementById('mdcTuval') || document.getElementById('mdBina'); s.insertBefore(tuval, o); olc(); }
  function olc() { if (!tuval || !kap || !kap.isConnected) return; var s = kap.querySelector('.md-sahne'), p = parseFloat(kap.style.paddingTop) || 0; olcu = [s.clientWidth, s.clientHeight, p]; tuval.style.top = -p + 'px'; tuval.style.height = s.clientHeight + p + 'px'; if (hazir) { yer = new WeakMap(); sonAci = 9; } }
  function baslat() {
    if (M || !ekranda() || !uygun()) return;
    indir().then(function () {
      if (M || !ekranda() || !uygun()) return;
      // önceki deneme sırasında uygulama kapandıysa
      if (L.d) { L.c = (L.c || 0) + 1; L.d = 0; if (L.c >= 2) { L.y = Date.now() + 30 * GUN; L.c = 0; yaz(); return; } L.k = Math.max(L.k || 0, 2); }
      if (L.k && L.kt && Date.now() - L.kt > 14 * GUN) { L.k--; L.kt = Date.now(); }
      if (L.k == null) { L.k = navigator.deviceMemory && navigator.deviceMemory < 4 ? 2 : navigator.deviceMemory && navigator.deviceMemory < 6 ? 1 : 0; }
      L.d = Date.now(); yaz();
      tuval = document.createElement('canvas'); tuval.id = 'm3Tuval'; tuval.setAttribute('aria-hidden', 'true'); yerlestir(); hazir = false;
      var bu = tuval, C = canli();
      M = SO_M3.kur(tuval, { zaman: C ? C.baz() : 'aksam', baslangic: L.k, sakin: true, zorla: !!window.SO_M3_DENEME, sabit: !!window.SO_M3_DENEME, cizildi: etiketler,
        hazir: function () { if (bu !== tuval) return; hazir = true; onay(); if (kap && kap.isConnected) goster(false); if (!L.tanit) { L.tanit = 1; yaz(); var t = g('toast'); if (t) setTimeout(function () { t('Şehir artık üç boyutlu. Parmağını sağa sola kaydır, şehir döner.'); }, 1200); } },
        kademe: function (k) { if (k > (L.k || 0)) { L.k = k; L.kt = Date.now(); yaz(); } }, olmadi: function (n) { if (bu === tuval) dustu(n); } });
      if (!M && tuval) dustu('webgl2');
    }).catch(function () { /* inmedi: resim kalır, sonraki girişte yeniden denenir */ });
  }
  function onay() { clearTimeout(onayZ); onayZ = setTimeout(function () { if (M) { L.d = 0; L.c = 0; yaz(); } }, 6000); }
  addEventListener('pagehide', function () { if (L.d) { L.d = 0; yaz(); } });
  document.addEventListener('visibilitychange', function () { if (document.hidden && L.d) { L.d = 0; yaz(); } });
  function goster(hemen) {
    var C = canli(), b = C ? C.baz() : 'aksam'; M.sifirla(); if (M.zamani() !== b) M.zaman(b); sonOlay = ''; sonAci = 9;
    if (hemen) tuval.style.transition = 'none'; kap.classList.add('m3', 'm3b'); var k = kap;
    if (hemen) { k.classList.add('m3s'); setTimeout(function () { if (tuval) tuval.style.transition = ''; }, 60); } else setTimeout(function () { if (k.classList.contains('m3')) k.classList.add('m3s'); }, 850);
    if (C) { C.ciz(); C.sus(); } M.basla();
  }
  function temizle() { clearTimeout(onayZ); L.d = 0; yaz(); M = null; hazir = false; if (tuval) tuval.remove(); tuval = null; if (kap) { kap.classList.remove('m3', 'm3s', 'm3b', 'ucs'); kap.querySelectorAll('.md-ad,.md-b,.mdc-l').forEach(function (e) { e.style.transform = ''; }); } if (canli() && kap && kap.isConnected) canli().ciz(); dugme(); }
  function dustu(n) {   // yavas: telefon kaldıramadı · webgl2: desteklemiyor · kayip: sistem görüntüyü geri aldı
    if (n === 'yavas' || n === 'webgl2') L.y = Date.now() + 30 * GUN; else if (n === 'kayip') { L.k = Math.min(3, (L.k || 0) + 1); L.kt = Date.now(); if (++kayip > 1) L.y = Date.now() + GUN; } else L.y = Date.now() + GUN;
    temizle();
  }
  function kapat() { var m = M; if (!m) return; tuval = tuval || null; var t = tuval; M = null; temizle(); try { m.bitti('kapat'); } catch (_) {} if (t) t.remove(); }

  /* ------------------------------------------------ şehirle birlikte kayan adlar ve dokunma alanları */
  function etiketler() {
    if (!M || !hazir || !kap || ucuyor) return; var a = M.acisi(); if (Math.abs(a) < 2e-4) a = 0; if (a === sonAci) return; var W = olcu[0], H = olcu[1] + olcu[2], p = olcu[2]; if (!W) return; sonAci = a;
    kap.querySelectorAll('.md-ad,.md-b,.mdc-l').forEach(function (e) {
      var ort = e.classList.contains('md-b') ? '' : 'translate(-50%,-50%)'; if (!a) { e.style.transform = ''; yer.delete(e); return; }
      var q = yer.get(e); if (!q) { q = [e.offsetLeft, e.offsetTop, e.offsetWidth, e.offsetHeight]; if (!ort) q = [q[0] + q[2] / 2, q[1] + q[3] * .85, 0, 0]; q[4] = nokta(q[0] / W, (q[1] + p) / H, q[1] / olcu[1] < .3 ? 2.1 : .3); yer.set(e, q); }
      var s = M.ekranda(q[4][0], q[4][1], q[4][2]), x = s[0] * W, y = s[1] * H - p; if (ort) x = Math.max(q[2] / 2 + 5, Math.min(W - q[2] / 2 - 5, x)); e.style.transform = ort + ' translate(' + (x - q[0]).toFixed(1) + 'px,' + (y - q[1]).toFixed(1) + 'px)';
    });
  }
  // düz görünümdeki ekran noktası → şehirde z yüksekliğindeki yer (motorun ana kamerası: 25° eğim, 10 birim yükseklik)
  function nokta(u, v, z) { var tx = .2339, T = 2 * tx * (olcu[1] + olcu[2]) / olcu[0], A = 25 * Math.PI / 180, a = (u * 2 - 1) * tx, b = T - .38386 - v * T, dy = Math.cos(A) + b * Math.sin(A), dz = -Math.sin(A) + b * Math.cos(A), t = (z - 10) / Math.min(dz, -.02); return [a * t, dy * t, z]; }

  function surukle() {
    if (kap._m3) return; kap._m3 = 1; var s = kap.querySelector('.md-sahne'), b = null, oldu = false, don = 0;
    s.addEventListener('pointerdown', function (e) { oldu = false; if (var_()) { b = { x: e.clientX, y: e.clientY, a: M.yon(), k: 0 }; clearTimeout(don); } });
    s.addEventListener('pointermove', function (e) { if (!b || !var_()) return; var d = e.clientX - b.x; if (!b.k && Math.abs(d) > 9 && Math.abs(d) > Math.abs(e.clientY - b.y)) { b.k = 1; oldu = true; } if (b.k) { M.dokun(); dokundu(); M.cevir(b.a - d / olcu[0] * .3); } });
    var birak = function () { if (!b) return; b = null; clearTimeout(don); don = setTimeout(function () { if (M) { M.dokun(); M.cevir(0); } }, 3500); };
    s.addEventListener('pointerup', birak); s.addEventListener('pointercancel', birak); s.addEventListener('pointerleave', birak);
    kap.addEventListener('click', function (e) { if (oldu) { oldu = false; e.stopPropagation(); e.preventDefault(); } }, true);
  }
  function dokundu() { dok = Date.now(); if (M && hazir && ekranda()) M.basla(); }
  document.addEventListener('touchstart', dokundu, { passive: true }); document.addEventListener('mousemove', dokundu, { passive: true });
  function ucus(k, f) {
    if (!var_() || !M.calisiyor()) return false; if (ucuyor) return true; ucuyor = 1; kap.classList.add('ucs'); M.dokun(); M.ucus(k, false, .85);
    setTimeout(function () { ucuyor = 0; try { f(); } finally { if (kap && kap.isConnected) { kap.classList.remove('ucs'); if (M) M.sifirla(); sonAci = 9; } } }, 640); return true;
  }

  // Çalışma/durma: yalnız Meydan ekrandayken, üstteyken ve son 90 saniyede dokunulduysa
  setInterval(function () {
    if (!M) return; if (!sunucuAcik() || sakin()) return kapat(); if (!hazir) return;
    var ic = document.getElementById('icerik'), C = canli(), ol = ekranda() && ic && ic.scrollTop < (olcu[1] + olcu[2]) * .75 && (Date.now() - dok < 90000 || (C && C.geriSayim()));
    if (ol) M.basla(); else if (M.calisiyor()) M.dur();
  }, 700);

  /* ------------------------------------------------ oyuncunun düğmesi */
  function yazi() { return L.kapali || L.y > Date.now() ? '3D şehri aç' : '3D şehri kapat'; }
  function ayarDugmesi() { return sunucuAcik() && !zayif() && !sakin() ? '<button type="button" class="md-dz" data-md-x="uc" id="m3Ayar"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3l8 4.500v9L12 21l-8-4.500v-9zM12 12l8-4.500M12 12v9M12 12L4 7.500"/></svg><span>' + yazi() + '</span></button>' : ''; }
  function dugme() { var b = document.querySelector('#m3Ayar span'); if (b) b.textContent = yazi(); }
  function degis() {
    var t = g('toast'), kpl = L.kapali || L.y > Date.now(); if (kpl) { L.kapali = 0; L.y = 0; L.c = 0; L.d = 0; if (L.k === 3) L.k = 2; yaz(); dugme(); if (kap) kur(kap); if (t) t('3D şehir açılıyor.'); } else { L.kapali = 1; yaz(); kapat(); clearTimeout(zmn); dugme(); if (t) t('3D şehir kapandı, sade görünüm açıldı.'); }
    var ic = document.getElementById('icerik'); if (ic) ic.scrollTo({ top: 0, behavior: 'smooth' });
  }
  window.SO_M3D = { var: var_, kur: kur, olc: olc, ucus: ucus, ayarDugmesi: ayarDugmesi, degis: degis,
    olay: function (o) { if (!M) return; var m = o.miting && o.miting[0], n = { eylem: !!(o.eylem && o.eylem.length), miting: m ? { kisa: m.kisa, renk: m.renk } : null, kuyruk: !!o.kuyruk }, k = JSON.stringify(n); if (k !== sonOlay) { sonOlay = k; M.olay(n); } sonAci = 9; yer = new WeakMap(); },
    led: function (x) { if (M) M.led(x ? x[0] : '', x ? x[1] : '', x && ['EYLEM', 'MİTİNG', 'SEÇİM'].indexOf(x[0]) < 0); },
    fisek: function (x, y) { if (M) { M.dokun(); dokundu(); M.fisek(x, Math.min(.16, y)); } }, durum: function () { return { M: M, hazir: hazir, L: L, kap: kap }; } };
})();
