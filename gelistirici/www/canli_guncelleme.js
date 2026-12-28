/* =====================================================================
   12.12.2026 (Ercan): MAĞAZASIZ EKRAN GÜNCELLEMESİ (canlı paket)
   Telefon uygulaması (1.0.25 ve sonrası) açılışta ve öne her gelişte (en çok 10 dakikada bir) canlı paketin
   sürümüne bakar. Yeniyse arka planda indirir; oyuncu uygulamadan çıkınca ya da yeniden açınca yeni ekranlar
   devreye girer (oyuncunun o anki işi bölünmez).
   Güvenlik ağı: yeni paket açıldığında oyunun ana parçaları (sekmeAc, API, #app) hazır değilse
   notifyAppReady çağrılmaz; eklenti 20 saniye sonra telefondaki son çalışan pakete kendiliğinden döner.
   Paketin gerektirdiği en düşük uygulama sürümü (min_native) tutmuyorsa indirilmez.
   Web sürümünde ve eklentisi olmayan eski telefon sürümlerinde hiçbir şey yapmaz.
   Paket adresi yalnız burada; oyuncuya hiçbir ekranda gösterilmez.
   18.12.2026: indirme sha256 sağlama toplamıyla yapılır (eklenti onsuz indirmeyi reddeder). Bu düzeltme telefonlara
   ancak mağaza sürümüyle (1.0.27) ulaşır; 1.0.25/1.0.26 içindeki eski kod canlı paket indiremez.
   ===================================================================== */
(function () {
  'use strict';
  var C = window.Capacitor;
  if (!C || typeof C.isNativePlatform !== 'function' || !C.isNativePlatform()) return;
  var U = C.Plugins && C.Plugins.CapacitorUpdater;
  if (!U) return;
  var ADRES = 'https://feniksklein.github.io/Se-im-Online/canli/surum.json';
  var SON = 0, MESGUL = false;

  // "2026.12.12-5" → karşılaştırılabilir sayı
  function paketNo(s) { var m = String(s || '').match(/^(\d{4})\.(\d{1,2})\.(\d{1,2})-(\d+)/); return m ? ((+m[1] * 100 + +m[2]) * 100 + +m[3]) * 1000 + +m[4] : 0; }
  // "1.0.25" < "1.0.3" hatasına düşmeden karşılaştır
  function surumKucukMu(a, b) {
    var x = String(a || '0').split('.').map(Number), y = String(b || '0').split('.').map(Number);
    for (var i = 0; i < Math.max(x.length, y.length); i++) { var p = x[i] || 0, q = y[i] || 0; if (p !== q) return p < q; }
    return false;
  }
  function yaz(m) { try { if (window.console) console.log('[canlı paket] ' + m); } catch (_) {} }

  // 1) Bu paket sağlam açıldı mı? Ana parçalar hazırsa eklentiye "sorun yok" de.
  function hazirMi() { try { return typeof sekmeAc === 'function' && typeof API !== 'undefined' && !!document.getElementById('app'); } catch (_) { return false; } }
  var deneme = 0;
  (function onayla() {
    if (hazirMi()) { Promise.resolve(U.notifyAppReady()).then(function () { yaz('paket hazır: ' + window.UYGULAMA_SURUM); }, function () {}); return; }
    if (++deneme < 30) setTimeout(onayla, 500);   // 15 sn boyunca dene; olmazsa eklenti eski pakete döner
    else yaz('paket hazır değil; eklenti son çalışan pakete dönecek');
  })();

  // 2) Yeni paket var mı?
  function kontrol() {
    if (MESGUL || Date.now() - SON < 600000) return;
    MESGUL = true; SON = Date.now();
    var uyg = null;
    Promise.resolve(C.Plugins.App && C.Plugins.App.getInfo ? C.Plugins.App.getInfo() : null).then(function (i) { uyg = i && i.version; })
      .catch(function () {})
      .then(function () { return fetch(ADRES + '?t=' + Date.now(), { cache: 'no-store' }); })
      .then(function (r) { if (!r.ok) throw new Error('surum.json ' + r.status); return r.json(); })
      .then(function (j) {
        if (!j || !j.surum || !j.url) return null;
        if (paketNo(j.surum) <= paketNo(window.UYGULAMA_SURUM)) return null;
        if (j.min_native && uyg && surumKucukMu(uyg, j.min_native)) { yaz('paket ' + j.surum + ' için uygulama ' + j.min_native + ' gerekli'); return null; }
        return Promise.resolve(U.list()).then(function (l) {
          var var1 = ((l && l.bundles) || []).filter(function (b) { return b.version === j.surum && b.status !== 'error'; })[0];
          if (var1) return var1;
          // 18.12.2026: eklenti (8.54) sağlama toplamı (checksum) verilmeyen indirmeyi "Checksum required" diye reddediyor;
          // bu yüzden 1.0.25 ve 1.0.26'daki telefonlar hiçbir canlı paketi alamadı. surum.json'daki sha256 artık gönderilir.
          if (!j.sha256) { yaz('paket ' + j.surum + ' için sha256 yok; indirilmedi'); return null; }
          yaz('indiriliyor: ' + j.surum);
          return U.download({ url: j.url, version: j.surum, checksum: String(j.sha256).toLowerCase() });
        }).then(function (b) {
          if (!b || !b.id) return null;
          return Promise.resolve(U.next({ id: b.id })).then(function () { yaz('sıradaki paket: ' + j.surum + ' (uygulamadan çıkınca devreye girer)'); });
        });
      })
      .catch(function (e) { yaz('kontrol yapılamadı: ' + (e && e.message || e)); })
      .then(function () { MESGUL = false; });
  }
  // 28.12.2026: Maç sürerken telefon çalar ya da oyun alta alınırsa sıradaki paket o anda devreye girip oyunu baştan
  // açıyordu. Maç boyunca devreye girmesi ertelenir (20 dk'lık, 5 dk'da bir uzayan süre); maç bitince kalkar.
  var ERT = 0;
  window.SO_GUNCEL_ERTELE = function (v) {
    if (v ? Date.now() - ERT < 300000 : !ERT) return;
    ERT = v ? Date.now() : 0;
    try {
      Promise.resolve(v ? U.setMultiDelay({ delayConditions: [{ kind: 'date', value: new Date(Date.now() + 1200000).toISOString() }] }) : U.cancelDelay()).catch(function () { });
    } catch (_) {}
  };
  setTimeout(kontrol, 8000);
  try {
    if (C.Plugins.App && C.Plugins.App.addListener) C.Plugins.App.addListener('resume', function () { setTimeout(kontrol, 3000); });
  } catch (_) {}
})();
