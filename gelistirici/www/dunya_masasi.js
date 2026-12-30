/* =====================================================================
   DÜNYA MASASI (20.12.2026) — Dış politika ve savunma, 1. aşama.
   Sunucu: oyun.dunya_* (12 ülke, günde iki kez 03.05/15.05 dünya saati),
   RPC: dunya_durum(), dunya_islem(p_islem, p_veri).
   • Dışişleri Bakanı: resmî ziyaret, nota, büyükelçi çağırma (bakanlık boşsa CB vekâleten)
   • Dışişleri Bakanı ya da yardımcısı: yabancı heyet ağırlama (il seçilir)
   • Milli Savunma Bakanı: ulusal / ortak (müttefik) / sınır (komşu) tatbikatı;
     ulusal tatbikatı bakan yardımcısı da yapabilir
   • Herkes: ülkeleri, endeksi ve dünya haberlerini görür
   Sistem kapalıyken (dunya_ayar.aktif=false) oyunculara hiçbir giriş görünmez;
   yalnız yönetici görür ve "Oyunculara aç" düğmesiyle açar.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_DUNYA_MASASI_V1) return;
  window.SO_DUNYA_MASASI_V1 = true;

  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var sayi = function (n, d) { return Number(n || 0).toLocaleString('tr-TR', { minimumFractionDigits: 0, maximumFractionDigits: d == null ? 1 : d }); };
  var mr = function (n) { return sayi(n, 1) + ' milyar ₺'; };
  var hata = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var bildir = function (m, h) { try { if (typeof toast === 'function') toast(m, h); } catch (_) {} };
  var simdiMs = function () { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } };
  var MUHUR = '<svg viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="22" fill="none" stroke="currentColor" stroke-width="1.3" opacity=".6"/><circle cx="24" cy="24" r="18.6" fill="none" stroke="currentColor" stroke-width=".8" stroke-dasharray="1.1 2.1" opacity=".7"/><circle cx="24" cy="24" r="9.5" fill="none" stroke="currentColor" stroke-width="1.6"/><path d="M14.5 24h19M24 14.5c3 2.8 4.4 6 4.4 9.5S27 30.7 24 33.5M24 14.5c-3 2.8-4.4 6-4.4 9.5s1.4 6.7 4.4 9.5" fill="none" stroke="currentColor" stroke-width="1.3"/></svg>';
  var AY = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
  var parca = function (ts) {
    var d = new Date(ts); if (isNaN(d)) return null; var p = {};
    new Intl.DateTimeFormat('tr-TR', { timeZone: 'Europe/Istanbul', year: 'numeric', month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' })
      .formatToParts(d).forEach(function (x) { p[x.type] = x.value; });
    return { g: +p.day, a: +p.month, s: p.hour, d: p.minute };
  };
  var tarih = function (ts) { var p = parca(ts); return p ? p.g + ' ' + AY[p.a - 1] + ' ' + p.s + '.' + p.d : ''; };
  var once = function (ts) {
    var f = (simdiMs() - new Date(ts).getTime()) / 60000; if (!(f >= 0)) return tarih(ts);
    if (f < 2) return 'az önce'; if (f < 60) return Math.round(f) + ' dk önce'; if (f < 24 * 60) return Math.round(f / 60) + ' sa önce'; return tarih(ts);
  };
  // bekleme bitişi (ms) — null: hazır
  var bitis = function (ts, saat) { if (!ts) return null; var b = new Date(ts).getTime() + saat * 3600000; return b > simdiMs() ? b : null; };

  /* ---------------- stil ---------------- */
  (function () {
    if (document.getElementById('dm-stil')) return;
    var css = [
      '.dm{display:flex;flex-direction:column;gap:12px}',
      '.dm .dm-kunye{position:relative;padding:16px 14px 14px;border-radius:18px;background:radial-gradient(120% 90% at 0% 0%,rgba(84,148,214,.22),transparent 55%),linear-gradient(160deg,#152a4d,#0d1630);border:1px solid rgba(120,170,230,.3);overflow:hidden}',
      '.dm .dm-ust{display:flex;align-items:center;gap:12px}',
      '.dm .dm-muhur{width:46px;height:46px;flex:none;color:#9cc4f0}',
      '.dm .dm-ust small{display:block;font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:#9cc4f0;opacity:.9}',
      '.dm .dm-ust b{display:block;font-size:20px;font-weight:800;line-height:1.15}',
      '.dm .dm-ust span{display:block;font-size:12.5px;opacity:.75;margin-top:2px}',
      '.dm .dm-kpiler{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:12px}',
      '.dm .dm-kpi{padding:9px 10px;border-radius:12px;background:rgba(255,255,255,.05);border:1px solid rgba(255,255,255,.06)}',
      '.dm .dm-kpi small{display:block;font-size:11px;opacity:.7}',
      '.dm .dm-kpi b{display:block;font-size:16px;font-weight:800;margin-top:2px}',
      '.dm .iyi,.dm-m .iyi{color:#5fd39a}.dm .kotu,.dm-m .kotu{color:#ff7b7b}.dm .orta,.dm-m .orta{color:#f0c35a}',
      '.dm .dm-yetki{padding:10px 12px;border-radius:14px;background:rgba(95,211,154,.08);border:1px solid rgba(95,211,154,.25);font-size:13px;line-height:1.45}',
      '.dm .dm-yetki.yok{background:rgba(255,255,255,.04);border-color:rgba(255,255,255,.08);opacity:.85}',
      '.dm .dm-kutu{padding:14px 12px;border-radius:18px;background:var(--panel,#151E3D);border:1px solid rgba(255,255,255,.07)}',
      '.dm .dm-kutu h3{display:flex;justify-content:space-between;align-items:baseline;margin:0 0 10px;font-size:15px;font-weight:800}',
      '.dm .dm-kutu h3 small{font-size:12px;font-weight:600;opacity:.65}',
      '.dm .dm-sekmeler{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px}',
      '.dm .dm-anl{padding:10px 0;border-bottom:1px solid rgba(255,255,255,.06)}','.dm .dm-anl:last-child{border-bottom:0}',
      '.dm .dm-anl b{font-size:14px}','.dm .dm-anl small{display:block;font-size:12px;opacity:.72;line-height:1.4;margin-top:2px}',
      '.dm .dm-girdi,.dm-m .dm-girdi{width:100%;padding:11px 12px;border-radius:10px;background:var(--bg,#0E1530);border:1px solid rgba(164,184,255,.16);color:var(--txt);font:inherit;font-size:15px;margin-top:6px}',
      '.dm .dm-aday{display:flex;align-items:center;gap:8px;padding:8px 0;border-bottom:1px solid rgba(255,255,255,.06)}','.dm .dm-aday > div{flex:1;min-width:0}','.dm .dm-aday small{display:block;font-size:11.5px;opacity:.7}',
      '.dm .dm-sekmeler button{padding:9px 4px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;border-radius:12px;border:1px solid rgba(255,255,255,.08);background:var(--panel,#151E3D);color:var(--txt);font:inherit;font-size:13.5px;font-weight:700}',
      '.dm .dm-sekmeler button.secili{background:linear-gradient(145deg,#2f6db5,#1b3f73);border-color:transparent;color:#fff}',
      '.dm .dm-ulke{display:flex;align-items:center;gap:10px;width:100%;padding:10px 6px;border:0;border-bottom:1px solid rgba(255,255,255,.06);background:none;color:var(--txt);font:inherit;text-align:left;cursor:pointer}',
      '.dm .dm-ulke:last-child{border-bottom:0}',
      '.dm .dm-bayrak{font-size:26px;line-height:1;width:34px;text-align:center;flex:none}',
      '.dm .dm-orta{flex:1;min-width:0}',
      '.dm .dm-orta b{display:block;font-size:15px}',
      '.dm .dm-orta small b{display:inline;font-size:inherit}',
      '.dm .dm-not{font-size:12px;opacity:.65;margin:8px 0 0;line-height:1.4}',
      '.dm .dm-orta small{display:block;font-size:12px;opacity:.7;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.dm .dm-etiket{display:inline-block;margin:3px 4px 0 0;padding:1px 7px;border-radius:999px;font-size:10.5px;font-weight:700;background:rgba(255,255,255,.07)}',
      '.dm .dm-etiket.mt{background:rgba(84,148,214,.2);color:#9cc4f0}.dm .dm-etiket.km{background:rgba(240,195,90,.16);color:#f0c35a}',
      '.dm .dm-puan{flex:none;width:46px;text-align:center}',
      '.dm .dm-puan b{display:block;font-size:18px;font-weight:800}',
      '.dm .dm-puan small{display:block;font-size:10px;opacity:.6}',
      '.dm .dm-cubuk{position:relative;height:7px;border-radius:6px;background:rgba(255,255,255,.08);margin-top:6px;overflow:hidden}',
      '.dm .dm-cubuk i{position:absolute;top:0;bottom:0;border-radius:6px}',
      '.dm .dm-cubuk.iki::after{content:"";position:absolute;left:50%;top:-2px;bottom:-2px;width:1px;background:rgba(255,255,255,.35)}',
      '.dm .dm-haber{padding:10px 0;border-bottom:1px solid rgba(255,255,255,.06)}',
      '.dm .dm-haber:last-child{border-bottom:0}',
      '.dm .dm-haber b{display:block;font-size:14px}',
      '.dm .dm-haber p{margin:3px 0 0;font-size:12.5px;opacity:.78;line-height:1.4}',
      '.dm .dm-haber small{font-size:11px;opacity:.55}',
      '.dm .dm-elcipano{padding:12px;border-radius:18px;background:linear-gradient(160deg,rgba(84,148,214,.16),rgba(255,255,255,.03));border:1px solid rgba(120,170,230,.28)}',
      '.dm .dm-elcipano h3{display:flex;justify-content:space-between;align-items:center;margin:0 0 8px;font-size:15px;font-weight:800}',
      '.dm .dm-elcipano h3 button{border:0;background:rgba(84,148,214,.25);color:#cfe3fa;font:inherit;font-size:12px;font-weight:700;padding:6px 10px;border-radius:999px;min-height:32px}',
      '.dm .dm-elciliste{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:6px}',
      '.dm .dm-elcikart{display:flex;align-items:center;gap:7px;min-width:0;padding:7px 8px;border-radius:12px;background:rgba(255,255,255,.05);border:1px solid rgba(255,255,255,.06);color:var(--txt);font:inherit;text-align:left;min-height:44px}',
      '.dm .dm-elcikart .bf{font-size:20px;line-height:1;flex:none}',
      '.dm .dm-elcikart span{display:flex;flex-direction:column;min-width:0}',
      '.dm .dm-elcikart small{font-size:11px;opacity:.7;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.dm .dm-elcikart b{font-size:13px;font-weight:800;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.dm .dm-elcikart.bos{opacity:.5}.dm .dm-elcikart.bos b{font-weight:600;font-style:italic}',
      '.dm .dm-tat{display:flex;align-items:center;gap:10px;padding:10px 0;border-bottom:1px solid rgba(255,255,255,.06)}',
      '.dm .dm-tat:last-child{border-bottom:0}',
      '.dm .dm-tat .dm-orta small{white-space:normal}',
      '.dm .dm-btn{flex:none;padding:8px 12px;border-radius:11px;border:0;font:inherit;font-size:13px;font-weight:800;color:#fff;background:linear-gradient(145deg,#2f6db5,#1b3f73);cursor:pointer}',
      '.dm .dm-btn:disabled{opacity:.42;cursor:default}',
      '.dm .dm-btn.sert{background:linear-gradient(145deg,#b33a3a,#6e1b1b)}',
      '.dm .dm-sss details{padding:9px 0;border-bottom:1px solid rgba(255,255,255,.06)}',
      '.dm .dm-sss summary{font-weight:700;font-size:14px;cursor:pointer}',
      '.dm .dm-sss p{margin:6px 0 0;font-size:13px;opacity:.82;line-height:1.5}',
      '.dm .dm-yon{padding:12px;border-radius:16px;border:1px dashed rgba(240,195,90,.5);background:rgba(240,195,90,.06)}',
      '.dm .dm-yon p{margin:0 0 8px;font-size:13px;line-height:1.45}',
      '.dm .dm-yon .dm-btn{margin:0 6px 6px 0}',
      '.dm-m .dm-m-ust{display:flex;align-items:center;gap:12px;margin-bottom:8px}',
      '.dm-m .dm-m-ust span{font-size:40px;line-height:1}',
      '.dm-m .dm-m-ust b{display:block;font-size:20px;font-weight:800}',
      '.dm-m .dm-m-ust small{display:block;font-size:12.5px;opacity:.7}',
      '.dm-m .dm-m-olc{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin:10px 0}',
      '.dm-m .dm-m-olc div{padding:8px 10px;border-radius:12px;background:rgba(255,255,255,.05)}',
      '.dm-m .dm-m-olc small{display:block;font-size:11px;opacity:.7}',
      '.dm-m .dm-m-olc b{font-size:16px}',
      '.dm-m .dm-m-is{display:flex;align-items:center;gap:10px;padding:10px 0;border-top:1px solid rgba(255,255,255,.07)}',
      '.dm-m .dm-m-is > div{flex:1;min-width:0}',
      '.dm-m .dm-m-is b{display:block;font-size:14px}',
      '.dm-m .dm-m-is small{display:block;font-size:12px;opacity:.72;line-height:1.35}',
      '.dm-m .dm-btn{flex:none;padding:8px 12px;border-radius:11px;border:0;font:inherit;font-size:13px;font-weight:800;color:#fff;background:linear-gradient(145deg,#2f6db5,#1b3f73);cursor:pointer}',
      '.dm-m .dm-btn:disabled{opacity:.42;cursor:default}',
      '.dm-m .dm-btn.sert{background:linear-gradient(145deg,#b33a3a,#6e1b1b)}',
      '.dm-m .dm-not{font-size:12px;opacity:.65;margin:8px 0 0;line-height:1.4}',
      '.dm-kart{display:flex;align-items:center;gap:11px;width:100%;margin:0 0 12px;padding:12px;border-radius:16px;border:1px solid rgba(120,170,230,.35);background:linear-gradient(135deg,rgba(84,148,214,.16),rgba(84,148,214,.03)),var(--panel,#151E3D);color:var(--txt);font:inherit;text-align:left;cursor:pointer}',
      '.dm-kart .dm-kart-ik{width:40px;height:40px;flex:none;color:#9cc4f0}',
      '.dm-kart .dm-kart-g{flex:1;min-width:0}',
      '.dm-kart small{display:block;font-size:11px;opacity:.7;text-transform:uppercase;letter-spacing:.06em}',
      '.dm-kart b{display:block;font-size:15px}',
      '.dm-kart em{display:block;font-style:normal;font-size:12.5px;opacity:.75}',
      '.dm-kart .dm-ok{font-size:22px;opacity:.6}'
    ].join('\n');
    var st = document.createElement('style'); st.id = 'dm-stil'; st.textContent = css; document.head.appendChild(st);
  })();

  /* ---------------- durum ---------------- */
  var DM = { v: null, sekme: 'ulkeler' };
  var yetki = function () { return (DM.v && DM.v.yetki) || {}; };
  var disYetkili = function () { var y = yetki(); return !!y.dis_bakan; };
  var agirlamaYetkili = function () { var y = yetki(); return !!(y.dis_bakan || y.dis_yrd); };
  var savYetkili = function () { var y = yetki(); return !!y.sav_bakan; };
  var ulusalYetkili = function () { var y = yetki(); return !!(y.sav_bakan || y.sav_yrd); };
  var gorunur = function (v) { return !!(v && (v.aktif || v.yonetici)); };
  var faz2 = function () { var v = DM.v || {}; return !!(v.faz2 || v.yonetici); };

  var renkPuan = function (p) { return p >= 70 ? 'iyi' : p >= 50 ? 'orta' : 'kotu'; };
  var renkGerilim = function (g) { return g >= 60 ? 'kotu' : g >= 30 ? 'orta' : 'iyi'; };
  var iliskiCubuk = function (n) {
    n = Math.max(-100, Math.min(100, Number(n || 0)));
    var sol = n >= 0 ? 50 : 50 + n / 2, gen = Math.abs(n) / 2;
    return '<div class="dm-cubuk iki"><i style="left:' + sol + '%;width:' + gen + '%;background:' + (n >= 0 ? '#5fd39a' : '#ff7b7b') + '"></i></div>';
  };
  var duzCubuk = function (n, renk) { n = Math.max(0, Math.min(100, Number(n || 0))); return '<div class="dm-cubuk"><i style="left:0;width:' + n + '%;background:' + renk + '"></i></div>'; };
  var katkiYazi = function (n) { n = Number(n || 0); return (n > 0 ? '+' : n < 0 ? '−' : '') + sayi(Math.abs(n), 2) + ' milyar ₺/gün'; };
  var katkiEtiket = function (n) { if (n == null) return ''; n = Number(n); return '<span class="dm-etiket ' + (n > 0.005 ? 'iyi' : n < -0.005 ? 'kotu' : '') + '">Hazine ' + katkiYazi(n) + '</span>'; };
  var dengeHtml = function (u) {
    var d = u.denge || []; if (!d.length) return '<p class="dm-not">Bu ülkeyle ilişkin başka ülkeleri doğrudan etkilemez.</p>';
    var rakip = d.filter(function (x) { return Number(x.oran) < 0; }), dost = d.filter(function (x) { return Number(x.oran) > 0; });
    var ad = function (l) { return l.map(function (x) { return esc(x.bayrak + ' ' + x.ad); }).join(', '); };
    return '<p class="dm-not" style="opacity:.85">' + (rakip.length ? '<b>Rakipleri:</b> ' + ad(rakip) + '. ' + esc(u.ad) + ' ile yakınlaşırsan bunlarla ilişkin biraz düşer; sert çıkarsan biraz artar.' : '') +
      (dost.length ? (rakip.length ? '<br>' : '') + '<b>Yakın dostları:</b> ' + ad(dost) + '. ' + esc(u.ad) + ' ile ilişkin bunlarla ilişkini de aynı yönde biraz etkiler.' : '') + '</p>';
  };
  var isaretli = function (n) { n = Number(n || 0); return (n > 0 ? '+' : '') + sayi(n, 0); };

  async function yukle() {
    DM.v = await API.rpc('dunya_durum', {});
    return DM.v;
  }

  async function ekran(sekme) {
    if (sekme) DM.sekme = sekme;
    try { yukleniyor('Dünya Masası'); } catch (_) {}
    try { await yukle(); } catch (err) { iskelet('Dünya Masası', '<div class="kart"><p class="alt">' + esc(hata(err)) + '</p></div>', { geri: true }); return; }
    if (!gorunur(DM.v)) { iskelet('Dünya Masası', '<div class="kart"><p class="alt">Dış politika sistemi henüz açılmadı.</p></div>', { geri: true }); return; }
    ciz();
  }
  window.dunyaMasasiEkrani = ekran;
  try { if (typeof MAKAM_AD === 'object' && MAKAM_AD && !MAKAM_AD.elci) MAKAM_AD.elci = 'Büyükelçi'; } catch (_) {}

  function ciz() {
    var v = DM.v || {}, y = yetki();
    var kur = Number(v.kur_yuzde || 0), hz = Number(v.hazine_gunluk || 0), hazirlik = Number(v.hazirlik || 0);
    var kpi = function (ad, deger, cls) { return '<div class="dm-kpi"><small>' + esc(ad) + '</small><b' + (cls ? ' class="' + cls + '"' : '') + '>' + deger + '</b></div>'; };
    var kunye = '<section class="dm-kunye"><div class="dm-ust"><span class="dm-muhur">' + MUHUR + '</span><div><small>Dışişleri · Milli Savunma</small><b>Dünya Masası</b><span>' +
      (v.ulkeler || []).length + ' ülke · dünya her gün 03.00 ve 15.00\'te güncellenir</span></div></div><div class="dm-kpiler">' +
      kpi('Dış Politika Endeksi', sayi(v.endeks, 1) + ' / 100', renkPuan(Number(v.endeks || 0))) +
      kpi('Ordunun hazırlığı', sayi(hazirlik, 0) + ' / 100', hazirlik >= 60 ? 'iyi' : hazirlik >= 40 ? 'orta' : 'kotu') +
      kpi('Hazineye günlük etki' + (Number(v.anlasma_gunluk) > 0 ? ' (anlaşmalar +' + sayi(v.anlasma_gunluk, 2) + ')' : ''), (hz > 0 ? '+' : '') + sayi(hz, 2) + ' milyar ₺', hz > 0 ? 'iyi' : hz < 0 ? 'kotu' : '') +
      kpi('Döviz kuruna etki', (kur > 0 ? '+%' : kur < 0 ? '−%' : '%') + sayi(Math.abs(kur), 2), kur < 0 ? 'iyi' : kur > 0 ? 'kotu' : '') +
      '</div></section>';

    var yetkiMetin = [];
    if (y.dis_bakan) yetkiMetin.push('<b>Dışişleri yetkin var:</b> ziyaret, heyet ağırlama, nota, büyükelçi çağırma ve anlaşma imzalama.');
    else if (y.dis_yrd) yetkiMetin.push('<b>Dışişleri Bakan Yardımcısısın:</b> yabancı heyet ağırlayabilirsin.');
    if (y.sav_bakan) yetkiMetin.push('<b>Milli Savunma yetkin var:</b> tatbikatlar ve savunma ihaleleri.');
    if (y.cb) yetkiMetin.push('<b>Cumhurbaşkanısın:</b> büyükelçileri sen atarsın; Meclis\'ten geçen anlaşmaları onaylar ya da veto edersin.');
    else if (y.sav_yrd) yetkiMetin.push('<b>Milli Savunma Bakan Yardımcısısın:</b> ulusal tatbikat düzenleyebilirsin.');
    var kasa = v.kasa ? ' Kasalar: Dışişleri ' + mr(v.kasa.disisleri) + ' · Milli Savunma ' + mr(v.kasa.savunma) + '.' : '';
    var gunluk = (y.dis_bakan || y.dis_yrd) ? ' Bugünkü diplomatik işlem: ' + Number(v.bugun_diplomasi || 0) + ' / ' + Number((v.kurallar || {}).diplomasi_gunluk_max || 6) + '.' : '';
    var yetkiKutu = yetkiMetin.length
      ? '<div class="dm-yetki">' + yetkiMetin.join('<br>') + '<br><small style="opacity:.75">' + esc((kasa + gunluk).trim()) + '</small></div>'
      : '<div class="dm-yetki yok">Ülkeleri ve dünya haberlerini herkes izler. Ülkelerle işlemi <b>Dışişleri Bakanı</b>, tatbikatları <b>Milli Savunma Bakanı</b> yapar.' + (y.cb ? ' Cumhurbaşkanı olarak bakanlık boşken vekâleten işlem yapabilirsin.' : '') + '</div>';

    var yon = '';
    if (v.yonetici) {
      yon = '<div class="dm-yon"><p><b>Yönetici</b> · Sistem şu an <b class="' + (v.aktif ? 'iyi' : 'kotu') + '">' + (v.aktif ? 'AÇIK — oyuncular görüyor' : 'KAPALI — yalnız sen görüyorsun') + '</b>.' +
        (v.son_tick ? ' Son dünya güncellemesi: ' + esc(tarih(v.son_tick)) + '.' : ' Dünya henüz hiç güncellenmedi.') + '</p>' +
        (v.aktif ? '<button class="dm-btn sert" onclick="dunyaYon(\'yon_kapat\')">Oyunculara kapat</button>' : '<button class="dm-btn" onclick="dunyaYon(\'yon_ac\')">Oyunculara aç</button>') +
        '<p style="margin-top:8px"><b>Anlaşmalar, büyükelçiler, savunma ihaleleri:</b> <b class="' + (v.faz2 ? 'iyi' : 'kotu') + '">' + (v.faz2 ? 'AÇIK' : 'KAPALI — yalnız sen görüyorsun') + '</b></p>' +
        (v.faz2 ? '<button class="dm-btn sert" onclick="dunyaYon(\'yon_faz2_kapat\')">Bu bölümleri kapat</button>' : '<button class="dm-btn" onclick="dunyaYon(\'yon_faz2_ac\')">Bu bölümleri oyunculara aç</button>') +
        '</div>';
    }

    var sekmeler = faz2() ? [['ulkeler', 'Ülkeler'], ['anlasma', 'Anlaşmalar'], ['elci', 'Büyükelçiler'], ['savunma', 'Savunma'], ['haberler', 'Haberler'], ['nasil', 'Nasıl işler?']]
      : [['ulkeler', 'Ülkeler'], ['savunma', 'Savunma'], ['haberler', 'Haberler'], ['nasil', 'Nasıl işler?']];
    if (!faz2() && (DM.sekme === 'anlasma' || DM.sekme === 'elci')) DM.sekme = 'ulkeler';
    var sek = '<div class="dm-sekmeler"' + (faz2() ? '' : ' style="grid-template-columns:repeat(4,minmax(0,1fr))"') + '>' + sekmeler.map(function (s) { return '<button type="button" class="' + (DM.sekme === s[0] ? 'secili' : '') + '" onclick="dunyaMasasiEkrani(\'' + s[0] + '\')">' + s[1] + '</button>'; }).join('') + '</div>';

    var govde = DM.sekme === 'savunma' ? savunmaHtml() : DM.sekme === 'haberler' ? haberHtml(25) : DM.sekme === 'nasil' ? nasilHtml() : DM.sekme === 'anlasma' ? anlasmaHtml() : DM.sekme === 'elci' ? elciHtml() : ulkeHtml();
    iskelet('Dünya Masası', '<div class="dm">' + kunye + yon + (faz2() ? elciKutu() + elciPano() : '') + yetkiKutu + sek + govde + '</div>', { geri: true });
    if (v0elci()) try { window.makamDosyaYukle && window.makamDosyaYukle(); } catch (_) {}
  }

  function elciPano() {
    var v = DM.v || {}, ul = v.ulkeler || [], el = v.elciler || {};
    if (!ul.length) return '';
    var dolu = ul.filter(function (u) { return el[u.kod]; }), bos = ul.filter(function (u) { return !el[u.kod]; });
    var kart = function (u) {
      var e = el[u.kod];
      return '<button type="button" class="dm-elcikart' + (e ? '' : ' bos') + '" onclick="dunyaMasasiEkrani(\'elci\')"><i class="bf">' + esc(u.bayrak) + '</i><span><small>' + esc(u.ad) + '</small><b>' + esc(e ? (e.ad || e.kad) : 'Atanmadı') + '</b></span></button>';
    };
    return '<section class="dm-elcipano"><h3><span>Büyükelçilerimiz · ' + dolu.length + ' / ' + ul.length + '</span><button type="button" onclick="dunyaMasasiEkrani(\'elci\')">Tümü ›</button></h3>' +
      '<div class="dm-elciliste">' + dolu.concat(bos).map(kart).join('') + '</div></section>';
  }

  var ANL_KISA = { ticaret: 'Ticaret', turizm: 'Turizm', enerji: 'Enerji', savunma: 'Savunma' };
  var anlTur = function (kod) { return ((DM.v || {}).anlasma_turleri || []).filter(function (t) { return t.kod === kod; })[0] || null; };
  var anlAd = function (kod, kisa) { if (kisa) return (ANL_KISA[kod] || kod) + ' anl.'; var t = anlTur(kod); return t ? t.ad : kod; };
  var ulkeBul = function (kod) { return ((DM.v || {}).ulkeler || []).filter(function (u) { return u.kod === kod; })[0] || null; };
  var elciAd = function (kod) { var e = ((DM.v || {}).elciler || {})[kod]; return e ? (e.ad || e.kad) : ''; };
  var ANL_DURUM = { mecliste: ['Meclis\'te', 'orta'], yururlukte: ['Yürürlükte', 'iyi'], reddedildi: ['Onaylanmadı', 'kotu'], sona_erdi: ['Süresi doldu', ''] };
  var KANUN_DURUM = { gorusmede: 'görüşmede', oylamada: 'oylamada', cb_onayinda: 'Cumhurbaşkanı onayında', israr: 'veto sonrası ısrar oylamasında' };

  // Bir ülke için anlaşma uygunluğu: [uygun mu, neden]
  function anlUygun(u, t) {
    var v = DM.v || {}, akt = (v.anlasmalar || []).filter(function (a) { return a.ulke === u.kod && a.tur === t.kod && (a.durum === 'mecliste' || a.durum === 'yururlukte'); })[0];
    if (akt) return [false, akt.durum === 'mecliste' ? 'Meclis\'te bekliyor' : 'Yürürlükte (' + tarih(akt.bitis).split(' ').slice(0, 2).join(' ') + '\'a kadar)'];
    if (t.sektor && (u.sektorler || []).indexOf(t.sektor) < 0)
      return [false, 'Bu ülkeyle ' + (t.sektor === 'turizm' ? 'turizm' : 'enerji') + ' bağı yok'];
    var min = u.ittifak && t.muttefik_min != null ? Number(t.muttefik_min) : Number(t.min_iliski);
    if (Number(u.iliski) < min) return [false, 'İlişki en az ' + sayi(min, 0) + ' olmalı'];
    if (Number(u.gerilim) > Number(t.max_gerilim)) return [false, 'Gerilim en çok ' + sayi(t.max_gerilim, 0) + ' olmalı'];
    var bekleyen = (v.anlasmalar || []).filter(function (a) { return a.durum === 'mecliste'; }).length;
    if (bekleyen >= 2) return [false, 'Meclis\'te zaten 2 anlaşma bekliyor'];
    return [true, ''];
  }
  function anlEtki(t, u) {
    var g = Number(t.gunluk) * Number((u && u.agirlik) || 1);
    var p = [];
    if (Number(t.gunluk) > 0) p.push('30 gün Hazine\'ye günde ' + (u && u.agirlik ? '~' + sayi(g, 2) : '+') + ' milyar ₺');
    p.push('ilişki +' + sayi(t.iliski, 0)); if (Number(t.ticaret)) p.push('ticaret +' + sayi(t.ticaret, 0));
    if (Number(t.hazirlik)) p.push('ordunun hazırlığı +' + sayi(t.hazirlik, 0));
    return p.join(', ');
  }

  function anlasmaHtml() {
    var v = DM.v || {}, liste = v.anlasmalar || [];
    var satir = function (a) {
      var u = ulkeBul(a.ulke) || {}, d = ANL_DURUM[a.durum] || [a.durum, ''];
      var ek = a.durum === 'mecliste' ? ' · ' + esc(KANUN_DURUM[a.kanun_durum] || 'Meclis gündeminde')
        : a.durum === 'yururlukte' ? ' · ' + esc(tarih(a.bitis)) + '\'a kadar · günde +' + sayi(a.gunluk, 2) + ' milyar ₺'
        : a.sonuc ? ' · ' + esc(a.sonuc) : '';
      return '<div class="dm-anl"><b>' + esc((u.bayrak || '') + ' ' + (u.ad || a.ulke)) + ' · ' + esc(anlAd(a.tur)) + '</b><small><span class="' + d[1] + '">' + esc(d[0]) + '</span>' + ek + ' · imzalayan ' + esc(a.imzalayan || '-') + '</small></div>';
    };
    var akt = liste.filter(function (a) { return a.durum === 'yururlukte' || a.durum === 'mecliste'; }), eski = liste.filter(function (a) { return a.durum !== 'yururlukte' && a.durum !== 'mecliste'; });
    var turler = (v.anlasma_turleri || []).map(function (t) {
      return '<div class="dm-anl"><b>' + esc(t.ad) + '</b><small>' + esc(t.aciklama) + ' Kabul edilirse: ' + esc(anlEtki(t)) + ' (büyük ülkelerde daha fazla). İmza bedeli ' + mr(t.bedel) + ' (Dışişleri kasasından).</small></div>';
    }).join('');
    return '<section class="dm-kutu"><h3><span>Yürürlükte ve Meclis\'te</span><small>günde +' + sayi(v.anlasma_gunluk, 2) + ' milyar ₺</small></h3>' +
      (akt.length ? akt.map(satir).join('') : '<p class="alt" style="margin:0">Şu an yürürlükte ya da Meclis\'te bekleyen anlaşma yok.</p>') +
      (disYetkili() ? '<p class="dm-not" style="margin-top:8px">Anlaşma imzalamak için <b>Ülkeler</b> sekmesinden bir ülkeye dokun.</p>' : '') + '</section>' +
      (eski.length ? '<section class="dm-kutu"><h3><span>Son 14 gün</span></h3>' + eski.map(satir).join('') + '</section>' : '') +
      '<section class="dm-kutu"><h3><span>Anlaşma türleri</span><small>nasıl işler</small></h3>' + turler +
      '<p class="dm-not" style="margin-top:8px">Dışişleri Bakanı imzalar → "…Onaylanmasının Uygun Bulunduğuna Dair Kanun" Meclis\'e gelir → vekiller oylar → Cumhurbaşkanı onaylar ya da veto eder. Meclis reddederse o ülkeyle ilişki 4, güven 3 puan düşer.</p></section>';
  }

  function v0elci() { return !!((DM.v || {}).benim_elci); }
  function elciKutu() {
    var v = DM.v || {}, h = '';
    (v.elci_tekliflerim || []).forEach(function (t) {
      var u = ulkeBul(t.ulke) || {};
      h += '<div class="dm-yetki"><b>Büyükelçilik teklifi:</b> Cumhurbaşkanı ' + esc(t.teklif_eden) + ' seni <b>' + esc((u.bayrak || '') + ' ' + (u.ad || t.ulke)) + ' Büyükelçisi</b> yapmak istiyor. Maaş günde ' + sayi(v.elci_maas, 0) + ' ₺. Büyükelçi vali gibi bağımsız ve tek görevlidir: partiye üye olamaz, aday olamaz, başka görev alamaz.' +
        ((t.dusecek || []).length ? '<p class="dm-not kotu" style="margin-top:6px">⚠️ <b>Kabul edersen şunlar düşer:</b> ' + esc(t.dusecek.join(', ')) + '</p>' : '') +
        (t.engel ? '<p class="dm-not kotu" style="margin-top:6px">Şu an kabul edemezsin: ' + esc(t.engel) + '.</p>' : '') +
        '<div style="margin-top:8px"><button class="dm-btn" onclick="dunyaElciYanit(' + Number(t.id) + ',true)">Kabul et</button> <button class="dm-btn sert" onclick="dunyaElciYanit(' + Number(t.id) + ',false)">Reddet</button></div></div>';
    });
    var b = v.benim_elci;
    if (b) {
      var u = ulkeBul(b.ulke) || {}, son = b.son || {};
      var is = function (tur, ad, acik, saat) {
        var bt = bitis(son[tur], saat);
        return '<div class="dm-tat"><div class="dm-orta"><b>' + ad + '</b><small>' + acik + (bt ? ' <span class="orta">Yeniden: ' + esc(tarih(bt)) + '</span>' : '') + '</small></div><button class="dm-btn" ' + (bt ? 'disabled' : '') + ' onclick="dunyaElciIs(\'' + tur + '\')">Yap</button></div>';
      };
      h += '<section class="dm-kutu"><h3><span>' + esc((u.bayrak || '') + ' ' + (u.ad || b.ulke)) + ' Büyükelçiliğim</span><small>' + esc(tarih(b.bas).split(' ').slice(0, 2).join(' ')) + '\'dan beri</small></h3><div class="mdYer"></div>' +
        is('elci_kultur', 'Türk kültür haftası', 'İlişki +1,5, güven +0,5. Dışişleri kasasından 0,1 milyar ₺. Günde bir.', 24) +
        is('elci_ticaret', 'Ticaret heyeti ağırla', 'Ticaret +3, ilişki +0,5. Dışişleri kasasından 0,15 milyar ₺. İki günde bir.', 48) +
        is('elci_rapor', 'Durum raporu gönder', 'Cumhurbaşkanı ve Dışişleri Bakanına rapor; güven +1. Günde bir.', 24) +
        '<p class="dm-not">Son 3 günde oyuna girdiğin sürece görev yaptığın ülkeyle ilişki her gün kendiliğinden +0,3 artar.</p>' +
        '<button class="btn ikinci" style="margin-top:8px" onclick="dunyaElciIs(\'elci_istifa\')">Görevden istifa et</button></section>';
    }
    return h;
  }

  function elciHtml() {
    var v = DM.v || {}, y = yetki(), bekleyen = v.elci_bekleyen || {};
    var dolu = Object.keys(v.elciler || {}).length;
    return '<section class="dm-kutu"><h3><span>Büyükelçiler</span><small>' + dolu + ' / ' + (v.ulkeler || []).length + ' dolu · maaş günde ' + sayi(v.elci_maas, 0) + ' ₺</small></h3>' +
      (v.ulkeler || []).map(function (u) {
        var e = (v.elciler || {})[u.kod], bk = bekleyen[u.kod];
        var sag = '';
        if (y.cb) sag = e ? '<button class="dm-btn sert" onclick="dunyaElciAl(\'' + esc(u.kod) + '\')">Görevden al</button>' : '<button class="dm-btn" onclick="dunyaElciAta(\'' + esc(u.kod) + '\')">Ata</button>';
        return '<div class="dm-tat"><span class="dm-bayrak">' + esc(u.bayrak) + '</span><div class="dm-orta"><b>' + esc(u.ad) + '</b><small>' +
          (e ? 'Büyükelçi: <b>' + esc(e.ad || e.kad) + '</b> · ' + esc(tarih(e.bas).split(' ').slice(0, 2).join(' ')) + '\'dan beri' : 'Büyükelçi atanmadı') +
          (bk ? ' · <span class="orta">' + esc(bk.aday) + ' teklifi bekliyor</span>' : '') + '</small></div>' + sag + '</div>';
      }).join('') +
      '<p class="dm-not" style="margin-top:8px">Büyükelçileri Cumhurbaşkanı atar; aday 72 saat içinde kabul ederse göreve başlar. Büyükelçi başka kamu görevi (vekillik, bakanlık, belediye başkanlığı…) yapamaz; başka bir göreve gelirse elçiliği kendiliğinden biter.</p></section>';
  }

  function ulkeHtml() {
    var u = (DM.v.ulkeler || []).slice().sort(function (a, b) { return Number(b.puan) - Number(a.puan); });
    return '<section class="dm-kutu"><h3><span>Ülkeler</span><small>dokun: ayrıntı ve işlemler</small></h3>' + u.map(function (x) {
      return '<button type="button" class="dm-ulke" onclick="dunyaUlke(\'' + esc(x.kod) + '\')"><span class="dm-bayrak">' + esc(x.bayrak) + '</span><span class="dm-orta"><b>' + esc(x.ad) + '</b><small>' + esc(x.aciklama) + ' · Lider: ' + esc(x.lider) + '</small>' +
        (x.ittifak ? '<span class="dm-etiket mt">Müttefik</span>' : '') + (x.komsu ? '<span class="dm-etiket km">Komşu</span>' : '') +
        '<span class="dm-etiket">İlişki ' + isaretli(x.iliski) + '</span><span class="dm-etiket ' + renkGerilim(x.gerilim) + '">Gerilim ' + sayi(x.gerilim, 0) + '</span>' + katkiEtiket(Number(x.katki || 0) + Number(x.anlasma_katki || 0)) + (faz2() ? (x.anlasmalar || []) : []).map(function (a) { return '<span class="dm-etiket mt">' + esc(anlAd(a, true)) + '</span>'; }).join('') +
        (faz2() && elciAd(x.kod) ? '<span class="dm-etiket">Elçi: ' + esc(elciAd(x.kod)) + '</span>' : '') +
        iliskiCubuk(x.iliski) + '</span><span class="dm-puan"><b class="' + renkPuan(x.puan) + '">' + sayi(x.puan, 0) + '</b><small>puan</small></span></button>';
    }).join('') + '</section>';
  }

  function haberHtml(adet) {
    var h = (DM.v.haberler || []).slice(0, adet);
    var bay = {}; (DM.v.ulkeler || []).forEach(function (u) { bay[u.kod] = u.bayrak; });
    return '<section class="dm-kutu"><h3><span>Dünya haberleri</span><small>son 30 gün</small></h3>' + (h.length ? h.map(function (x) {
      return '<div class="dm-haber"><b>' + (bay[x.ulke] ? bay[x.ulke] + ' ' : '🌍 ') + esc(x.baslik) + '</b><p>' + esc(x.metin) + '</p><small>' + esc(once(x.zaman)) + '</small></div>';
    }).join('') : '<p class="alt" style="margin:0">Henüz dünya haberi yok. Dünya günde iki kez güncellendikçe ve bakanlar işlem yaptıkça burada görünür.</p>') + '</section>';
  }

  function savunmaHtml() {
    var v = DM.v, k = (v.kurallar || {}).tatbikat || {}, son = v.tatbikat_son || {}, hz = Number(v.hazirlik || 0);
    var satir = function (tur, ad, aciklama) {
      var t = k[tur] || {}, b = bitis(son[tur], Number(t.bekleme_gun || 7) * 24);
      var yetkili = tur === 'ulusal' ? ulusalYetkili() : savYetkili();
      var etki = [];
      if (t.hazirlik) etki.push('hazırlık +' + t.hazirlik);
      if (t.iliski) etki.push('ilişki ' + isaretli(t.iliski));
      if (t.gerilim) etki.push('gerilim ' + isaretli(t.gerilim));
      return '<div class="dm-tat"><div class="dm-orta"><b>' + ad + '</b><small>' + aciklama + ' Bedel ' + mr(t.bedel) + ' · ' + etki.join(', ') + ' · ' + Number(t.bekleme_gun || 7) + ' günde bir.' +
        (b ? ' <span class="orta">Yeniden: ' + esc(tarih(b)) + '</span>' : '') + '</small></div>' +
        '<button class="dm-btn" ' + (!yetkili || b ? 'disabled' : '') + ' onclick="dunyaTatbikat(\'' + tur + '\')">Düzenle</button></div>';
    };
    return '<section class="dm-kutu"><h3><span>Ordunun hazırlığı</span><small>' + sayi(hz, 0) + ' / 100</small></h3>' + duzCubuk(hz, hz >= 60 ? '#5fd39a' : hz >= 40 ? '#f0c35a' : '#ff7b7b') +
      '<p class="alt" style="margin:8px 0 0;font-size:12.5px">Hazırlık her gün biraz erir; Milli Savunma kasasından günde ' + mr((v.kurallar || {}).bakim_gunluk) + ' bakım parası çıkar. Kasa yetmezse hazırlık daha hızlı düşer. 40\'ın altında halkın memnuniyeti azalır. Hazırlık yüksekken komşularla gerilim daha çabuk söner.</p>' + (window.GNK ? GNK.dugme('ikinci') : '') + '</section>' +
      '<section class="dm-kutu"><h3><span>Tatbikatlar</span><small>Milli Savunma Bakanı</small></h3>' +
      satir('ulusal', 'Ulusal tatbikat', 'Ordunun hazırlığını artırır; bakan yardımcısı da düzenleyebilir.') +
      satir('ortak', 'Ortak tatbikat', 'Müttefik bir ülkeyle yapılır; hazırlık ve o ülkeyle ilişki artar.') +
      satir('sinir', 'Sınırda gövde gösterisi', 'Komşu bir ülkeye karşı yapılır; o ülkedeki gerilimi düşürür ama ilişki zarar görür.') +
      '</section>' + (!faz2() ? '' :
      '<section class="dm-kutu"><h3><span>Savunma ihaleleri</span><small>Milli Savunma Bakanı açar</small></h3>' +
      '<p class="alt" style="margin:0 0 6px;font-size:12.5px">Bakan kendi kasasından ihale açar; şirketler kapalı zarfla teklif verir, en düşük geçerli teklif kazanır. İş teslim edilince ordunun hazırlığı artar.</p>' +
      [['Zırhlı araç üretimi', 'sanayi', 4], ['İnsansız hava aracı (İHA)', 'sanayi ve bilişim · 1 iş deneyimi', 6], ['Siber güvenlik yazılımı', 'bilişim', 3], ['Mühimmat ve teçhizat', 'sanayi', 4], ['Askerî tesis yenileme', 'inşaat', 2]]
        .map(function (x) { return '<div class="dm-anl"><b>' + x[0] + '</b><small>Girebilen şirketler: ' + x[1] + ' · hazırlık +' + x[2] + '</small></div>'; }).join('') +
      (typeof window.ihaleEkrani === 'function' || typeof ihaleEkrani === 'function' ? '<button class="btn" style="margin-top:10px" onclick="dunyaIhaleAc()">Savunma ihalelerine git</button>' : '') + '</section>');
  }

  function nasilHtml() {
    var k = DM.v.kurallar || {};
    var sss = [
      ['Bu masa ne işe yarar?', 'Türkiye\'nin 12 ülkeyle ilişkileri burada izlenir. <b>Her ülke Hazine\'ye kendi payını getirir ya da götürür:</b> ilişkisi, gerilimi ve ticareti iyi olan ülke her gün gelir kazandırır, kötü olan para kaybettirir. Ülke ne kadar büyükse (ABD, Rusya, Almanya gibi) etkisi o kadar büyüktür. Dünya genelde Türkiye\'ye para kazandırır: ilişkiler orta hâlliyken bile çoğu ülke küçük de olsa gelir getirir. Bütün ülkeler birlikte günde en çok 5 milyar ₺ kazandırabilir; kayıp ise en kötü durumda bile günde 2,5 milyar ₺\'yi geçmez. Para kaybettiren yalnız ilişkisi gerçekten kötü olan ülkelerdir. İlişkilerin genel durumu <b>Dış Politika Endeksi</b>\'ni oluşturur; endeks iyiyse büyüme hızlanır ve Türk lirası güçlenir, kötüyse tersi olur.'],
      ['Dünya dengeleri nedir?', 'Gerçek dünyadaki gibi ülkelerin rakipleri ve dostları vardır. Örneğin ABD ile yakınlaşırsan Rusya, Çin ve İran biraz soğur, Birleşik Krallık biraz ısınır. ABD\'ye nota verirsen tersi olur. Etki, yaptığın değişikliğin bir kısmı kadardır (ör. ABD +6 → Rusya yaklaşık −2). Hangi ülkenin kime rakip ya da dost olduğu ülke penceresinde yazar. Bu yüzden her ülkeyle aynı anda çok iyi olmak zordur; denge kurmak gerekir.'],
      ['Şirketlere etkisi var mı?', 'Evet. Turizm, lojistik, ticaret ve akaryakıt şirketlerinin kazancı, o sektörle bağlantılı ülkelerle ilişkiye göre en çok %5 artar ya da azalır. Örneğin Rusya ve İran ile ilişkiler turizm ve akaryakıtı etkiler.'],
      ['Ülkeler kendiliğinden değişir mi?', 'Evet. Dünya günde iki kez (03.00 ve 15.00) güncellenir. İlgilenilmeyen dostluk zamanla söner, gerilim yavaş yavaş azalır. Her ülkenin lideri 1–2 ayda bir değişir; yeni liderin tavrı (dostane, sert, pragmatik…) ilişkinin gidişini etkiler. Ara sıra ekonomik canlanma, seçim, sınır hareketliliği gibi dünya haberleri çıkar.'],
      ['Dışişleri Bakanı neler yapar?', '<b>Resmî ziyaret</b> (' + mr(k.ziyaret_bedel) + ', aynı ülkeye ' + (k.ziyaret_bekleme_saat || 48) + ' saatte bir): ilişki 3–8 puan artar, gerilim düşer. Sert liderli ülkede kazanç azdır. ' +
        '<b>Heyet ağırlama</b> (' + mr(k.agirlama_bedel) + ', ' + (k.agirlama_bekleme_saat || 72) + ' saatte bir): ilişki +2, heyetin ağırlandığı il gelişir; bakan yardımcısı da yapabilir. ' +
        '<b>Nota</b> (' + mr(k.nota_bedel) + ', ' + (k.nota_bekleme_saat || 24) + ' saatte bir): ilişki −6, gerilim +4. ' +
        '<b>Büyükelçiyi çağırma</b> (' + mr(k.cagri_bedel) + ', ' + (k.cagri_bekleme_gun || 7) + ' günde bir): ilişki −12, güven −5, gerilim +8. Sert çıkışlar halkta biraz memnuniyet yaratır ama bu artış günde yalnız bir kez sayılır. Dışişleri günde en çok ' + (k.diplomasi_gunluk_max || 6) + ' diplomatik işlem yapabilir.'],
      ['Milli Savunma Bakanı neler yapar?', 'Ulusal, ortak (müttefikle) ve sınır (komşuya karşı) tatbikatları düzenler' + (faz2() ? ' ve savunma ihaleleri açar (zırhlı araç, İHA, siber güvenlik, mühimmat). Bu ihalelere sanayi ve bilişim şirketleri teklif verir; iş teslim edilince ordunun hazırlığı artar' : '; ordunun hazırlığını yüksek tutar') + '. Bütün bedeller bakanlık kasasından ödenir.'],
      ['Anlaşmalar nasıl işler?', 'Dışişleri Bakanı bir ülkeyle ticaret, turizm, enerji ya da savunma anlaşması imzalar. Gerçekteki gibi "…Anlaşmasının Onaylanmasının Uygun Bulunduğuna Dair Kanun" Meclis\'e gelir; vekiller oylar, Cumhurbaşkanı onaylar ya da veto eder. Yürürlüğe giren anlaşma 30 gün boyunca Hazine\'ye her gün ek para getirir ve ilişkiyi artırır; süre bitince yeniden imzalanabilir. Meclis reddederse o ülkeyle ilişki 4, güven 3 puan düşer. Meclis\'te aynı anda en çok 2 anlaşma bekleyebilir.'],
      ['Büyükelçiler ne yapar?', 'Her ülkeye bir büyükelçi atanabilir. Büyükelçiyi Cumhurbaşkanı atar, aday kabul edince göreve başlar ve maaş alır. Elçi kültür haftası (ilişki), ticaret heyeti (ticaret) ve durum raporu (güven) yapar; oyuna girdiği sürece ilişki her gün kendiliğinden biraz artar. Büyükelçi başka kamu görevi yapamaz.'],
      ['Bakanlık boşsa ne olur?', 'Dışişleri boşken Cumhurbaşkanı vekâleten işlem yapar. Bakan yardımcıları yalnız kendilerine açık işlemleri yapabilir.'],
      ['Savaş var mı?', 'Hayır. Gerilim 3 gün boyunca 80\'in üstünde kalırsa uluslararası arabulucular devreye girer ve gerilimi düşürür.']
    ];
    if (!faz2()) sss = sss.filter(function (x) { return !/^(Anlaşmalar nasıl|Büyükelçiler ne)/.test(x[0]); });
    return '<section class="dm-kutu dm-sss"><h3><span>Nasıl işler?</span></h3>' + sss.map(function (x) { return '<details><summary>' + esc(x[0]) + '</summary><p>' + x[1] + '</p></details>'; }).join('') + '</section>';
  }

  /* ---------------- ülke penceresi ---------------- */
  window.dunyaUlke = function (kod) {
    var v = DM.v || {}, k = v.kurallar || {}, u = (v.ulkeler || []).filter(function (x) { return x.kod === kod; })[0];
    if (!u) return;
    var islem = function (tur, ad, acik, bedel, bekSaat, sonTs, yetkili, sert, ekVeri) {
      var b = bitis(sonTs, bekSaat);
      var not = !yetkili ? '' : b ? '<span class="orta">Yeniden: ' + esc(tarih(b)) + '</span>' : '';
      return '<div class="dm-m-is"><div><b>' + ad + '</b><small>' + acik + ' Bedel ' + mr(bedel) + '. ' + not + '</small></div><button class="dm-btn' + (sert ? ' sert' : '') + '" ' + (!yetkili || b ? 'disabled' : '') +
        ' onclick="dunyaIslem(\'' + tur + '\',\'' + esc(u.kod) + '\')">' + (tur === 'agirlama' ? 'Ağırla' : tur === 'ziyaret' ? 'Ziyaret et' : tur === 'nota' ? 'Nota ver' : 'Çağır') + '</button></div>';
    };
    var olc = function (ad, deger, cls) { return '<div><small>' + ad + '</small><b class="' + (cls || '') + '">' + deger + '</b></div>'; };
    var html = '<div class="dm-m"><div class="dm-m-ust"><span>' + esc(u.bayrak) + '</span><div><b>' + esc(u.ad) + '</b><small>' + esc(u.aciklama) + '</small><small>Lider: ' + esc(u.lider) +
      (u.lider_bit ? ' · yaklaşık ' + esc(tarih(u.lider_bit).split(' ').slice(0, 2).join(' ')) + '\'a kadar' : '') + (u.ittifak ? ' · Müttefik' : '') + (u.komsu ? ' · Komşu' : '') + '</small></div></div>' +
      '<div class="dm-m-olc">' + olc('İlişki (−100 / +100)', isaretli(u.iliski), u.iliski >= 20 ? 'iyi' : u.iliski < 0 ? 'kotu' : 'orta') + olc('Gerilim', sayi(u.gerilim, 0), renkGerilim(u.gerilim)) +
      olc('Güven', sayi(u.guven, 0), u.guven >= 55 ? 'iyi' : u.guven < 35 ? 'kotu' : 'orta') + olc('Ticaret', sayi(u.ticaret, 0), u.ticaret >= 55 ? 'iyi' : u.ticaret < 35 ? 'kotu' : 'orta') + '</div>' +
      iliskiCubukModal(u.iliski) +
      '<p class="dm-not" style="opacity:1">Hazine\'ye katkısı: <b class="' + (Number(u.katki) > 0.005 ? 'iyi' : Number(u.katki) < -0.005 ? 'kotu' : '') + '">' + katkiYazi(u.katki) + '</b> · ilişki, gerilim ve ticaret iyileştikçe artar, kötüleştikçe zarara döner.</p>' +
      '<h4 style="margin:12px 0 2px;font-size:14px">Dünya dengeleri</h4>' + dengeHtml(u) +
      (!faz2() ? '' : '<p class="dm-not" style="opacity:1">Büyükelçi: <b>' + esc(elciAd(u.kod) || 'atanmadı') + '</b></p>' +
      '<h4 style="margin:12px 0 2px;font-size:14px">Anlaşmalar</h4>' +
      ((DM.v || {}).anlasma_turleri || []).map(function (t) {
        var uy = anlUygun(u, t), yet = disYetkili();
        return '<div class="dm-m-is"><div><b>' + esc(t.ad) + '</b><small>Kabul edilirse: ' + esc(anlEtki(t, u)) + '. İmza bedeli ' + mr(t.bedel) + '.' + (uy[0] ? '' : ' <span class="orta">' + esc(uy[1]) + '</span>') + '</small></div>' +
          '<button class="dm-btn" ' + (!yet || !uy[0] ? 'disabled' : '') + ' onclick="dunyaAnlasma(\'' + esc(u.kod) + '\',\'' + esc(t.kod) + '\')">İmzala</button></div>';
      }).join('') +
      (!disYetkili() ? '<p class="dm-not">Anlaşmayı Dışişleri Bakanı imzalar, Meclis oylar.</p>' : '')) +
      '<h4 style="margin:12px 0 2px;font-size:14px">Dışişleri işlemleri</h4>' +
      islem('ziyaret', 'Resmî ziyaret', 'İlişki 3–8 artar, gerilim −3, güven +1. Sert liderde kazanç az, gerilim 60\'ı aşmışsa yarıya iner.', k.ziyaret_bedel, Number(k.ziyaret_bekleme_saat || 48), u.son_ziyaret, disYetkili()) +
      islem('agirlama', 'Heyet ağırla', 'İlişki +2 ve seçtiğin il gelişir.', k.agirlama_bedel, Number(k.agirlama_bekleme_saat || 72), u.son_agirlama, agirlamaYetkili()) +
      islem('nota', 'Diplomatik nota', 'İlişki −6, gerilim +4; halkta küçük memnuniyet.', k.nota_bedel, Number(k.nota_bekleme_saat || 24), u.son_nota, disYetkili(), true) +
      islem('cagri', 'Büyükelçiyi çağır', 'İlişki −12, güven −5, gerilim +8; halkta küçük memnuniyet.', k.cagri_bedel, Number(k.cagri_bekleme_gun || 7) * 24, u.son_cagri, disYetkili(), true) +
      (!(disYetkili() || agirlamaYetkili()) ? '<p class="dm-not">Bu işlemleri Dışişleri Bakanı yapar (heyet ağırlamayı bakan yardımcısı da yapabilir).</p>' : '') +
      '<button class="btn ikinci" style="margin-top:10px" onclick="modalKapat()">Kapat</button></div>';
    modal(html);
  };
  function iliskiCubukModal(n) {
    n = Math.max(-100, Math.min(100, Number(n || 0)));
    var sol = n >= 0 ? 50 : 50 + n / 2, gen = Math.abs(n) / 2;
    return '<div style="position:relative;height:8px;border-radius:6px;background:rgba(255,255,255,.08);overflow:hidden"><i style="position:absolute;top:0;bottom:0;left:' + sol + '%;width:' + gen + '%;border-radius:6px;background:' + (n >= 0 ? '#5fd39a' : '#ff7b7b') + '"></i><i style="position:absolute;left:50%;top:0;bottom:0;width:1px;background:rgba(255,255,255,.4)"></i></div>';
  }

  var ilSecici = function () {
    var il = []; try { il = VERI.iller.slice().sort(function (a, b) { return a.ad.localeCompare(b.ad, 'tr'); }); } catch (_) {}
    var benim = null; try { benim = D.durum.profil.il_id; } catch (_) {}
    return '<select id="dmIl">' + il.map(function (i) { return '<option value="' + i.id + '"' + (Number(i.id) === Number(benim) ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join('') + '</select>';
  };

  async function gonder(islem, veri, basari) {
    try {
      var r = await API.rpc('dunya_islem', { p_islem: islem, p_veri: veri || {} });
      try { modalKapat(); } catch (_) {}
      bildir((r && r.mesaj) || basari || 'İşlem tamamlandı.');
      await ekran();
    } catch (err) { bildir(hata(err), true); }
  }

  window.dunyaIslem = function (tur, kod) {
    var u = ((DM.v || {}).ulkeler || []).filter(function (x) { return x.kod === kod; })[0]; if (!u) return;
    var ad = { ziyaret: 'Resmî ziyaret', agirlama: 'Heyet ağırlama', nota: 'Diplomatik nota', cagri: 'Büyükelçiyi çağırma' }[tur];
    var uyar = tur === 'nota' || tur === 'cagri' ? '<p class="alt">Bu sert bir adımdır: ' + esc(u.ad) + ' ile ilişki düşer, gerilim artar. Dünya haberlerinde ve gazetede yayımlanır.</p>' : '<p class="alt">İşlem dünya haberlerinde ve gazetede yayımlanır.</p>';
    modal('<h3>' + esc(u.bayrak + ' ' + u.ad + ' · ' + ad) + '</h3>' + uyar +
      (tur === 'agirlama' ? '<div class="alan"><label>Heyet hangi ilde ağırlanacak?</label>' + ilSecici() + '</div>' : '') +
      '<button class="btn altin" id="dmOnay">Onayla</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var b = document.getElementById('dmOnay');
    if (b) b.onclick = function () {
      b.disabled = true;
      var veri = { ulke: kod }; if (tur === 'agirlama') { var s = document.getElementById('dmIl'); veri.il = s ? s.value : null; }
      gonder(tur, veri);
    };
  };

  window.dunyaAnlasma = function (kod, tur) {
    var u = ulkeBul(kod), t = anlTur(tur); if (!u || !t) return;
    modal('<h3>' + esc(u.bayrak + ' ' + u.ad + ' · ' + t.ad) + '</h3><p class="alt">' + esc(t.aciklama) + '</p>' +
      '<p class="alt">İmza bedeli ' + mr(t.bedel) + ' Dışişleri kasasından ödenir. Anlaşma "Onaylanmasının Uygun Bulunduğuna Dair Kanun" olarak Meclis\'e gider; vekiller oylar, Cumhurbaşkanı onaylar ya da veto eder.</p>' +
      '<p class="alt"><b>Kabul edilirse:</b> ' + esc(anlEtki(t, u)) + '. Rakip ülkeler biraz soğuyabilir.<br><b>Reddedilirse:</b> ' + esc(u.ad) + ' ile ilişki 4, güven 3 puan düşer.</p>' +
      '<button class="btn altin" id="dmOnay">İmzala ve Meclis\'e gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var b = document.getElementById('dmOnay');
    if (b) b.onclick = function () { b.disabled = true; DM.sekme = 'anlasma'; gonder('anlasma', { ulke: kod, tur: tur }); };
  };
  window.dunyaElciYanit = function (id, kabul) {
    var f = function () { gonder('elci_yanit', { teklif: id, kabul: !!kabul }); };
    var t = ((DM.v || {}).elci_tekliflerim || []).filter(function (x) { return Number(x.id) === Number(id); })[0] || {};
    if (kabul && (t.dusecek || []).length) {
      try { if (typeof onayla === 'function') return onayla('Büyükelçiliği kabul ediyor musun?', 'Büyükelçi bağımsız ve tek görevlidir. Kabul edersen şunlar düşer: ' + t.dusecek.join(', ') + '. Bu geri alınamaz.', 'Kabul et', true).then(function (e) { if (e) f(); }); } catch (_) {}
    }
    f();
  };
  window.dunyaElciIs = function (tur) {
    if (tur === 'elci_istifa') {
      try { if (typeof onayla === 'function') return onayla('Büyükelçilikten istifa', 'Görevin ve maaşın sona erer.', 'İstifa et', true).then(function (e) { if (e) gonder('elci_istifa', {}); }); } catch (_) {}
      return gonder('elci_istifa', {});
    }
    if (tur === 'elci_rapor') {
      modal('<h3>Durum raporu</h3><p class="alt">Rapor, ülkenin güncel durumuyla birlikte Cumhurbaşkanı ve Dışişleri Bakanına bildirim olarak gider.</p><div class="alan"><label>Notun (isteğe bağlı)</label><textarea id="dmRapor" class="dm-girdi" rows="4" maxlength="600"></textarea></div>' +
        '<button class="btn altin" id="dmOnay">Gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
      var b = document.getElementById('dmOnay');
      if (b) b.onclick = function () { b.disabled = true; gonder('elci_rapor', { metin: (document.getElementById('dmRapor') || {}).value || '' }); };
      return;
    }
    gonder(tur, {});
  };
  window.dunyaElciAl = function (kod) {
    var u = ulkeBul(kod) || {};
    var f = function () { DM.sekme = 'elci'; gonder('elci_al', { ulke: kod }); };
    try { if (typeof onayla === 'function') return onayla(esc(u.ad) + ' Büyükelçisi görevden alınsın mı?', 'Elçinin görevi ve maaşı sona erer.', 'Görevden al', true).then(function (e) { if (e) f(); }); } catch (_) {}
    f();
  };
  window.dunyaElciAta = function (kod) {
    var u = ulkeBul(kod) || {};
    modal('<h3>' + esc(u.bayrak + ' ' + u.ad) + ' Büyükelçisi ata</h3><p class="alt">Adını ya da kullanıcı adını yaz, listeden seç. Teklif adaya gider; 72 saat içinde kabul ederse göreve başlar. Büyükelçi vali gibi bağımsız ve tek görevlidir: aday kabul ederse milletvekilliği, belediye başkanlığı, bakanlığı, parti üyeliği gibi diğer görevleri düşer; ona bu yazılı uyarı gider.</p>' +
      '<input id="dmAra" class="dm-girdi" placeholder="En az 2 harf yaz…" autocomplete="off"><div id="dmAdaylar" style="margin-top:6px"></div><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var zam = null, kutu = document.getElementById('dmAdaylar'), inp = document.getElementById('dmAra');
    if (!inp) return;
    inp.oninput = function () {
      clearTimeout(zam);
      zam = setTimeout(function () {
        var q = inp.value.trim(); if (q.length < 2) { kutu.innerHTML = ''; return; }
        API.rpc('dunya_islem', { p_islem: 'elci_aday', p_veri: { ara: q } }).then(function (l) {
          kutu.innerHTML = (l || []).map(function (a) {
            return '<div class="dm-aday"><div><b>' + esc(a.ad) + '</b><small>@' + esc(a.kad) + (a.il ? ' · ' + esc(a.il) : '') + (a.gorev ? ' · <span class="kotu">' + esc(a.gorev) + '</span>' : '') + (a.dusecek ? '<br><span class="orta">Kabul ederse düşer: ' + esc(a.dusecek) + '</span>' : '') + '</small></div>' +
              '<button class="dm-btn" ' + (a.gorev ? 'disabled' : '') + ' data-kad="' + esc(a.kad) + '">Teklif et</button></div>';
          }).join('') || '<p class="alt">Sonuç yok.</p>';
          kutu.querySelectorAll('button[data-kad]').forEach(function (bt) { bt.onclick = function () { bt.disabled = true; DM.sekme = 'elci'; gonder('elci_ata', { ulke: kod, kad: bt.getAttribute('data-kad') }); }; });
        }).catch(function (err) { kutu.innerHTML = '<p class="alt">' + esc(hata(err)) + '</p>'; });
      }, 300);
    };
    inp.focus();
  };

  window.dunyaTatbikat = function (tur) {
    var v = DM.v || {}, ulkeler = (v.ulkeler || []).filter(function (u) { return tur === 'ortak' ? u.ittifak : tur === 'sinir' ? u.komsu : false; });
    var ad = { ulusal: 'Ulusal tatbikat', ortak: 'Ortak tatbikat', sinir: 'Sınırda gövde gösterisi' }[tur];
    var t = ((v.kurallar || {}).tatbikat || {})[tur] || {};
    modal('<h3>' + esc(ad) + '</h3><p class="alt">Bedel ' + mr(t.bedel) + ' Milli Savunma kasasından ödenir.</p>' +
      (ulkeler.length ? '<div class="alan"><label>' + (tur === 'ortak' ? 'Hangi müttefikle?' : 'Hangi komşuya karşı?') + '</label><select id="dmTatUlke">' + ulkeler.map(function (u) { return '<option value="' + esc(u.kod) + '">' + esc(u.bayrak + ' ' + u.ad) + '</option>'; }).join('') + '</select></div>' : '') +
      '<button class="btn altin" id="dmOnay">Tatbikatı başlat</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var b = document.getElementById('dmOnay');
    if (b) b.onclick = function () {
      b.disabled = true;
      var veri = { tur: tur }; var s = document.getElementById('dmTatUlke'); if (s) veri.ulke = s.value;
      DM.sekme = 'savunma'; gonder('tatbikat', veri);
    };
  };

  window.dunyaIhaleAc = function () {
    try { if (typeof PZ === 'object' && PZ) PZ.ihaleSekme = savYetkili() ? 'masa' : 'acik'; } catch (_) {}
    try { ekranAc(window.ihaleEkrani || ihaleEkrani); } catch (_) {}
  };

  window.dunyaYon = function (islem) {
    if (islem === 'yon_faz2_ac' || islem === 'yon_faz2_kapat') {
      var ac2 = islem === 'yon_faz2_ac', f2 = function () { gonder(islem, {}); };
      try { if (typeof onayla === 'function') return onayla(ac2 ? 'Yeni bölümler açılsın mı?' : 'Yeni bölümler kapatılsın mı?', ac2 ? 'Anlaşmalar, büyükelçiler ve savunma ihaleleri bütün oyunculara açılır.' : 'Oyuncular bu bölümleri göremez.', ac2 ? 'Aç' : 'Kapat', !ac2).then(function (e) { if (e) f2(); }); } catch (_) {}
      return f2();
    }
    var acik = islem === 'yon_ac';
    var f = function () { gonder(islem, {}, acik ? 'Dünya Masası oyunculara açıldı.' : 'Dünya Masası oyunculara kapatıldı.'); };
    try { if (typeof onayla === 'function') return onayla(acik ? 'Oyunculara açılsın mı?' : 'Oyunculara kapatılsın mı?', acik ? 'Bütün oyuncular Dünya Masası\'nı görür; dünya günde iki kez güncellenmeye ve ekonomiyi etkilemeye başlar.' : 'Oyuncular Dünya Masası\'nı göremez; dünya donar.', acik ? 'Aç' : 'Kapat', !acik).then(function (e) { if (e) f(); }); } catch (_) {}
    f();
  };

  /* ---------------- girişler: bakanlık masası, Devlet, menü araması ---------------- */
  var durumSessiz = function () { try { return API.rpc('dunya_durum', {}); } catch (e) { return Promise.reject(e); } };
  var KART_IK = MUHUR.replace('<svg ', '<svg class="dm-kart-ik" ');
  function kartHtml(v, kisa) {
    var u = (v.ulkeler || []);
    var enIyi = u.slice().sort(function (a, b) { return b.puan - a.puan; })[0], enKotu = u.slice().sort(function (a, b) { return a.puan - b.puan; })[0];
    return '<button type="button" class="dm-kart" onclick="ekranAc(dunyaMasasiEkrani)">' + KART_IK + '<span class="dm-kart-g"><small>' + (kisa || 'Dış politika · savunma') + '</small><b>Dünya Masası · endeks ' + sayi(v.endeks, 0) + '</b><em>' +
      ((v.elci_tekliflerim || []).length ? '<span style="color:#f0c35a">Sana büyükelçilik teklifi var! Dokun ve yanıtla.</span>' : enIyi && enKotu ? 'En iyi: ' + esc(enIyi.bayrak + ' ' + enIyi.ad) + ' · en gergin: ' + esc(enKotu.bayrak + ' ' + enKotu.ad) : '12 ülke, tatbikatlar ve dünya haberleri') + '</em></span><span class="dm-ok">›</span></button>';
  }
  function kartEkle(baslik) {
    var ic = document.getElementById('icerik'); if (!ic || ic.querySelector('.dm-kart')) return;
    durumSessiz().then(function (v) {
      if (!gorunur(v)) return;
      var ic2 = document.getElementById('icerik'); if (!ic2 || ic2.querySelector('.dm-kart')) return;
      var d = document.createElement('div'); d.innerHTML = kartHtml(v, baslik);
      ic2.insertBefore(d.firstChild, ic2.firstChild);
    }).catch(function () {});
  }
  function bagla() {
    var bm = window.bakanlikMasasiEkrani;
    if (typeof bm === 'function' && !bm._dm) {
      var yeniBm = async function (kod) {
        var r = await bm.apply(this, arguments);
        try { if (kod === 'disisleri' || kod === 'savunma') kartEkle(kod === 'disisleri' ? 'Bakanlığının dünya işleri' : 'Tatbikatlar ve ordunun hazırlığı'); } catch (_) {}
        return r;
      };
      yeniBm._dm = true; window.bakanlikMasasiEkrani = yeniBm;
    }
    var dv = window.devletEkrani;
    if (typeof dv === 'function' && !dv._dm) {
      var yeniDv = async function () { var r = await dv.apply(this, arguments); try { kartEkle('Türkiye ve dünya'); } catch (_) {} return r; };
      yeniDv._dm = true; window.devletEkrani = yeniDv; try { devletEkrani = yeniDv; } catch (_) {}
    }
  }
  bagla(); setTimeout(bagla, 1700); setTimeout(bagla, 4000);

  // Devlet sekmesi artık "konu merkezi" sayfası (data-am-merkez="devlet"): kartı oraya, ilk bölümün önüne koy.
  var DURUM_ON = { v: null, t: 0, bekliyor: false };
  function masaKart() {
    var bm = document.getElementById('bmMasa');
    if (!bm || bm.querySelector('.dm-kart')) return false;
    var kn = bm.querySelector('.bmv-k-ad h2') || bm.querySelector('[data-dk="kunye"] h2');
    var t = String((kn && kn.textContent) || '');
    var tur = /Dışişleri/i.test(t) ? 'Bakanlığının dünya işleri' : /Milli Savunma/i.test(t) ? 'Tatbikatlar ve ordunun hazırlığı' : null;
    if (!tur) return false;
    var koy = function (v) {
      if (!gorunur(v)) return;
      var bm2 = document.getElementById('bmMasa'); if (!bm2 || bm2.querySelector('.dm-kart')) return;
      var d = document.createElement('div'); d.innerHTML = kartHtml(v, tur);
      var k = d.firstChild; k.style.marginTop = '10px';
      var gv = document.getElementById('bmGovde');
      if (gv && gv.parentNode) gv.parentNode.insertBefore(k, gv); else bm2.appendChild(k);
    };
    if (DURUM_ON.v && Date.now() - DURUM_ON.t < 5 * 60000) { koy(DURUM_ON.v); return true; }
    if (!DURUM_ON.bekliyor) { DURUM_ON.bekliyor = true; durumSessiz().then(function (v) { DURUM_ON = { v: v, t: Date.now(), bekliyor: false }; koy(v); }).catch(function () { DURUM_ON.bekliyor = false; }); }
    return true;
  }
  function merkezKart() {
    try { masaKart(); } catch (_) {}
    var m = document.querySelector('[data-am-merkez="devlet"]');
    if (!m || m.querySelector('.dm-kart')) return;
    var koy = function (v) {
      if (!gorunur(v)) return;
      var m2 = document.querySelector('[data-am-merkez="devlet"]'); if (!m2 || m2.querySelector('.dm-kart')) return;
      var d = document.createElement('div'); d.innerHTML = kartHtml(v, 'Türkiye ve dünya');
      var k = d.firstChild; k.style.marginTop = '4px';
      var once = m2.querySelector('section.am-bolum');
      if (once && once.parentNode) once.parentNode.insertBefore(k, once); else m2.appendChild(k);
    };
    if (DURUM_ON.v && Date.now() - DURUM_ON.t < 5 * 60000) return koy(DURUM_ON.v);
    if (DURUM_ON.bekliyor) return;
    DURUM_ON.bekliyor = true;
    durumSessiz().then(function (v) { DURUM_ON = { v: v, t: Date.now(), bekliyor: false }; koy(v); })
      .catch(function () { DURUM_ON.bekliyor = false; });
  }
  var mkPlan = false;
  try {
    new MutationObserver(function () {
      if (mkPlan) return; mkPlan = true;
      (window.requestAnimationFrame || setTimeout)(function () { mkPlan = false; try { merkezKart(); } catch (_) {} });
    }).observe(document.body || document.documentElement, { childList: true, subtree: true });
  } catch (_) {}
  setTimeout(merkezKart, 1500);

  function aramaEkle() {
    var ind = window.SO_MENU_ARAMA_INDEKSI; if (!ind) return false;
    var hedef = ind.devlet || ind.siyaset || ind.ekonomi; if (!hedef) return false;
    if (hedef.some(function (x) { return x[1] === 'Dünya Masası'; })) return true;
    durumSessiz().then(function (v) {
      if (!gorunur(v) || hedef.some(function (x) { return x[1] === 'Dünya Masası'; })) return;
      hedef.unshift(['🌍', 'Dünya Masası', 'Yabancı ülkeler, dış politika, tatbikatlar ve dünya haberleri', "soMenuGit('dunyaMasasiEkrani')",
        'dünya dış politika dışişleri savunma ülke yabancı abd rusya çin almanya yunanistan iran büyükelçi nota ziyaret tatbikat ordu']);
    }).catch(function () {});
    return true;
  }
  setTimeout(function () { if (!aramaEkle()) setTimeout(aramaEkle, 4000); }, 6000);
})();
