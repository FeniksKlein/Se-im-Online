/* =====================================================================
   31.12.2026 · CUMHURBAŞKANLIĞI MAKAM ODALARI VE BAŞDANIŞMAN (window.KLY)
   Ercan: "Cumhurbaşkanı ve cb yardımcıları için yeni makam odaları oluştur, cb ninki çok şaşalı olsun · cb başdanışmanı diye makam oluştur, randevuları ayarlasın ·
   kabul et reddet olsun · Cumhurbaşkanına ve atayacağı kişiye görev anlatılsın."
   - Sunucu: sql/zz_20261231_kulliye.sql (kulliye_odalar, basd_*). Canlı Oyun Yönetimi › "kulliye" kapalıyken hiçbir giriş görünmez.
   - Görseller docs/kulliye/ (Pages'ten iner, pakete girmez); çizim kaynağı gelistirici/kulliye/OKU.md. Her oda: <ad>.webp (oda) + <ad>_on.webp (masa ve öndeki eşya) + <ad>_k.webp (küçük).
     Karakter (KRK.az) ikisinin arasına çizilir; KAM sayıları çizimdeki kamerayla aynı kalmalı. Görsel değişirse SUR artırılır.
   - randevu.js'ten (window.RV) ve karakter.js'ten SONRA yüklenir.
   ===================================================================== */
(function () {
  'use strict';
  if (window.KLY) return;
  var ADR = 'https://feniksklein.github.io/Se-im-Online/kulliye/', SUR = '1';
  var KY = -8.4, KZ = 1.62, GEN = 4.55, EN = 1200, KAM = { cb: [1700, .166, .17, 3.02], cby1: [1500, .085, 0, 3.0], cby2: [1500, .085, 0, 3.0], basd: [1500, .085, 0, 2.98] };   /* yükseklik, dikey kayma, zemin, karakterin derinliği */
  var ODA = {
    cb: { ad: 'Cumhurbaşkanlığı Makamı', kisa: 'Cumhur\u00ADbaşkanı', unvan: 'Cumhurbaşkanı', sifat: 'cb', yazi: 'Devletin en yüksek makamı. Kabuller, heyet görüşmeleri ve resmî törenler burada yapılır.' },
    cby1: { ad: 'Birinci Yardımcının Makamı', kisa: '1. Yardımcı', unvan: 'Cumhurbaşkanı Yardımcısı', sifat: 'cby', yazi: 'Lacivert ve ceviz çalışma odası. Cumhurbaşkanı yokken devlet işleri buradan yürür.' },
    cby2: { ad: 'İkinci Yardımcının Makamı', kisa: '2. Yardımcı', unvan: 'Cumhurbaşkanı Yardımcısı', sifat: 'cby', yazi: 'Bahçeye bakan zümrüt renkli makam odası.' },
    basd: { ad: 'Başdanışmanın Odası', kisa: 'Baş\u00ADdanışman', unvan: 'Cumhurbaşkanı Başdanışmanı', sifat: null, yazi: 'Cumhurbaşkanının kapısı. Randevular burada yazılır, program burada tutulur.' }
  };
  var SIRA = ['cb', 'cby1', 'cby2', 'basd'], GUN = ['', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  var S = { v: null, t: 0, oda: 'cb', yakin: false, m: null, sek: 'gelen', yok: false };
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var ts = function (t) { try { return tarihSaat(t); } catch (_) { return ''; } };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var varF = function (a) { return typeof window[a] === 'function'; };
  function acik() { try { return !S.yok && !!window.KRK && window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.moduller && UZAKTAN.durum.moduller.kulliye === true; } catch (_) { return false; } }
  function makamVar(t) { try { return D.durum.profil.makamlar.some(function (m) { return m.tur === t; }); } catch (_) { return false; } }
  function kalan(z) { var s = Math.max(0, (new Date(z).getTime() - an()) / 36e5); return s < 1 ? Math.max(1, Math.round(s * 60)) + ' dakika' : Math.floor(s) + ' saat'; }
  function gorevde(b) { var g = Math.floor((an() - new Date(b).getTime()) / 864e5); return g < 1 ? 'bugün başladı' : g + ' gündür görevde'; }

  function stil() {
    if (document.getElementById('klyStil')) return; var s = document.createElement('style'); s.id = 'klyStil';
    s.textContent = [
      '.kly{--kg:#d9b25b;--kg2:#f0dca6;--kc:rgba(217,178,91,.28)}.kly *{box-sizing:border-box;min-width:0}',
      '.kly-sh{position:relative;margin:0 0 10px;border-radius:18px;overflow:hidden;background:#17100c;box-shadow:0 0 0 1px var(--kc),0 26px 50px -30px #000}',
      '.kly-sh canvas{display:block;width:100%;height:auto;opacity:0;transition:opacity .35s}.kly-sh canvas.var{opacity:1}',
      '.kly-kun{position:absolute;left:0;right:0;bottom:0;padding:54px 16px 14px;background:linear-gradient(0deg,rgba(10,6,4,.92),rgba(10,6,4,.66) 48%,transparent);color:#fff;pointer-events:none}',
      '.kly-kun b{display:block;font-family:var(--disp);font-size:25px;line-height:1.12;font-weight:800;overflow-wrap:anywhere}.kly-kun span{display:block;margin-top:3px;font-size:14.5px;line-height:1.35;color:var(--kg2);font-weight:700}',
      '.kly-yk{position:absolute;right:10px;top:10px;min-height:44px;padding:0 14px;border-radius:999px;border:1px solid rgba(255,255,255,.28);background:rgba(16,10,6,.62);color:#fff;font:inherit;font-size:14px;font-weight:700;cursor:pointer}',
      '.kly-kap{display:grid;grid-template-columns:repeat(4,1fr);gap:7px;margin:0 0 14px}',
      '.kly-kap button{position:relative;display:flex;flex-direction:column;justify-content:flex-start;align-items:center;padding:0 0 7px;text-align:center;border:0;border-radius:12px;overflow:hidden;background:var(--panel,#151E3D);color:var(--txt2,#c9d1e6);font:inherit;font-size:12.5px;line-height:1.2;font-weight:700;cursor:pointer;box-shadow:inset 0 0 0 1px var(--line2,rgba(255,255,255,.12))}',
      '.kly-kap img{display:block;width:100%;aspect-ratio:1/1;object-fit:cover;object-position:50% 42%;margin-bottom:6px;background:#22180f}.kly-kap button.on{color:#fff;box-shadow:inset 0 0 0 2px var(--kg)}.kly-kap button.on::after{content:"";position:absolute;inset:0;border-radius:12px;box-shadow:inset 0 0 0 2px var(--kg);pointer-events:none}',
      '.kly-kap em{position:absolute;right:5px;top:5px;min-width:22px;height:22px;padding:0 6px;border-radius:11px;background:#e8283c;color:#fff;font-style:normal;font-size:12.5px;line-height:22px}',
      '.kly-k{padding:15px;margin-bottom:12px;border-radius:16px;background:var(--panel,#151E3D);border:1px solid var(--line2,rgba(255,255,255,.1))}.kly-k.al{border-color:var(--kc)}',
      '.kly-k h3{margin:0 0 6px;font-family:var(--disp);font-size:20px;line-height:1.2;font-weight:800;color:var(--txt,#fff);overflow-wrap:anywhere}.kly-k p{margin:0;font-size:15px;line-height:1.5;color:var(--txt2,#c9d1e6);overflow-wrap:anywhere}.kly-k p+p{margin-top:8px}',
      '.kly-k h4{margin:14px 0 5px;font-size:15px;font-weight:800;color:var(--kg2)}.kly-k ul{margin:0;padding:0;list-style:none}.kly-k li{position:relative;padding:5px 0 5px 24px;font-size:15px;line-height:1.45;color:var(--txt2,#c9d1e6)}',
      '.kly-k li::before{content:"";position:absolute;left:3px;top:11px;width:11px;height:6px;border:solid #4fd08c;border-width:0 0 2.5px 2.5px;transform:rotate(-45deg)}.kly-k ul.x li::before{border:0;top:14px;left:3px;width:12px;height:2.5px;background:#ff8a8f;transform:none}.kly-k ul.n li::before{border:0;top:12px;left:5px;width:7px;height:7px;border-radius:50%;background:var(--kg);transform:none}',
      '.kly-b{display:flex;align-items:center;justify-content:center;width:100%;min-height:48px;margin-top:10px;padding:11px 14px;border-radius:13px;border:0;background:linear-gradient(135deg,#f0dca6,#c0943e);color:#221503;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;text-align:center;cursor:pointer;overflow-wrap:anywhere}',
      '.kly-b.iki{background:rgba(255,255,255,.07);color:var(--txt,#fff);box-shadow:inset 0 0 0 1px var(--line2,rgba(255,255,255,.16))}.kly-b.kir{background:transparent;color:#ff9ea3;box-shadow:inset 0 0 0 1px rgba(240,69,75,.5)}.kly-b[disabled]{opacity:.55}.kly-b:active{transform:scale(.985)}',
      '.kly-sat{display:flex;align-items:center;gap:12px;width:100%;min-height:56px;padding:10px 2px;border:0;border-top:1px solid var(--line,rgba(255,255,255,.08));background:none;color:var(--txt,#fff);font:inherit;text-align:left;cursor:pointer}.kly-sat:first-of-type{border-top:0}.kly-sat span{flex:1}.kly-sat b{display:block;font-size:16px;line-height:1.3;overflow-wrap:anywhere}.kly-sat small{display:block;font-size:13.5px;line-height:1.4;color:var(--mut,#98A4C4);overflow-wrap:anywhere}.kly-sat i{font-style:normal;font-size:21px;color:var(--kg)}.kly-sat em{flex:none;min-width:26px;height:26px;padding:0 8px;border-radius:13px;background:#e8283c;color:#fff;font-style:normal;font-weight:800;font-size:14px;line-height:26px;text-align:center}',
      '.kly-sek{display:flex;gap:6px;margin:0 0 12px;overflow-x:auto;scrollbar-width:none}.kly-sek button{flex:1 1 auto;min-height:44px;padding:0 6px;border-radius:12px;border:0;background:var(--panel,#151E3D);color:var(--mut,#98A4C4);font:inherit;font-size:14px;font-weight:800;cursor:pointer;white-space:nowrap;box-shadow:inset 0 0 0 1px var(--line2,rgba(255,255,255,.12))}.kly-sek button.on{background:linear-gradient(135deg,#f0dca6,#c0943e);color:#221503;box-shadow:none}',
      '.kly-zm{font-size:14.5px;font-weight:800;color:var(--kg2);font-variant-numeric:tabular-nums}.kly-ki{display:flex;align-items:center;gap:11px;margin:8px 0}.kly-ki>span:last-child{flex:1}.kly-ki b{display:block;font-size:16.5px;line-height:1.25;overflow-wrap:anywhere}.kly-ki small{display:block;font-size:13.5px;color:var(--mut,#98A4C4);line-height:1.35;overflow-wrap:anywhere}',
      '.kly-uy{margin-top:8px!important;padding:9px 11px;border-radius:11px;background:rgba(240,150,60,.13);color:#ffcf9a!important;font-size:14px!important;line-height:1.4!important}.kly-k .kly-kc{font-size:13.5px;color:var(--mut,#98A4C4)}',
      '.kly-gun{display:grid;grid-template-columns:repeat(7,1fr);gap:5px}.kly-gun button{min-height:46px;padding:0;border-radius:11px;border:0;background:var(--panel2,#1D2850);color:var(--mut,#98A4C4);font:inherit;font-size:13.5px;font-weight:800;cursor:pointer}.kly-gun button.on{background:var(--kg);color:#221503}',
      '.kly-f label{display:block;margin:14px 0 6px;font-size:15px;font-weight:700;color:var(--txt,#fff)}.kly-f input,.kly-f select,.kly-f textarea{display:block;width:100%;padding:13px 14px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.16));background:var(--bg,#0b1026);color:var(--txt,#fff);font:inherit;font-size:16px;color-scheme:dark}.kly-f textarea{min-height:92px;resize:vertical}.kly-f select option{background:#141a38;color:#fff}',
      '.kly-ad{display:flex;align-items:center;gap:11px;width:100%;min-height:60px;padding:9px 11px;margin-top:7px;border-radius:13px;border:1px solid var(--line2,rgba(255,255,255,.12));background:var(--panel2,#1D2850);color:var(--txt,#fff);font:inherit;text-align:left;cursor:pointer}.kly-ad>span:last-child{flex:1}.kly-ad b{display:block;font-size:16px;overflow-wrap:anywhere}.kly-ad small{display:block;font-size:13.5px;line-height:1.35;color:var(--mut,#98A4C4);overflow-wrap:anywhere}.kly-ad small.u{color:#ffcf9a}.kly-ad[disabled]{opacity:.6;cursor:default}',
      '.kly-gi{position:relative;display:block;width:100%;height:128px;margin:0 0 12px;padding:0;border:0;border-radius:18px;overflow:hidden;background:#22180f center 40%/cover;color:#fff;font:inherit;text-align:left;cursor:pointer;box-shadow:0 0 0 1px var(--kc,rgba(217,178,91,.3))}.kly-gi::before{content:"";position:absolute;inset:0;background:linear-gradient(90deg,rgba(14,8,5,.9) 0,rgba(14,8,5,.62) 55%,rgba(14,8,5,.12))}.kly-gi span{position:absolute;left:16px;right:26%;top:50%;transform:translateY(-50%)}.kly-gi b{display:block;font-family:var(--disp);font-size:20px;line-height:1.15;font-weight:800}.kly-gi small{display:block;margin-top:4px;font-size:14px;line-height:1.35;color:#f0dca6}',
      '.kly-bos{padding:22px 14px;border-radius:14px;border:1px dashed var(--line2,rgba(255,255,255,.18));color:var(--mut,#98A4C4);font-size:15px;line-height:1.5;text-align:center;margin-bottom:12px}',
      '@media(max-width:350px){.kly-kap{gap:5px}.kly-kap button{font-size:12px}.kly-kun b{font-size:21px}.kly-gun button{font-size:12px}}@media(prefers-reduced-motion:reduce){.kly-sh canvas{transition:none}}'
    ].join(''); document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- oda çizimi */
  var im = {};
  function al(y) { return im[y] || (im[y] = new Promise(function (ok) { var i = new Image(); i.onload = function () { ok(i); }; i.onerror = function () { delete im[y]; ok(null); }; i.src = ADR + y + '.webp?v=' + SUR; })); }
  function boyaYap(maske, renk, H) {
    var h = String(renk).replace('#', ''); if (h.length === 3) h = h.replace(/./g, '$&$&'); if (!/^[0-9a-f]{6}$/i.test(h)) return null;
    var n = [0, 2, 4].map(function (i) { return Math.max(34, parseInt(h.substr(i, 2), 16)); }), k = document.createElement('canvas'); k.width = EN; k.height = H; var q = k.getContext('2d');
    q.drawImage(maske, 0, 0, EN, H); q.globalCompositeOperation = 'source-in'; q.fillStyle = 'rgb(' + n.join(',') + ')'; q.fillRect(0, 0, EN, H); return k;
  }
  function ciz(c, oda, kod, yakin, renk) {   /* renk: parti renginin geleceği yüzeyler (<oda>_p.webp) boyanır; yalnız il başkanı odası */
    var K = KAM[oda] || KAM.cby1, H = K[0], no = c._no = (c._no || 0) + 1;
    Promise.all([al(oda), al(oda + '_on'), kod && KRK.kodMu(kod) ? KRK.az(kod).catch(function () { return null; }) : null, renk ? al(oda + '_p') : null]).then(function (r) {
      if (c._no !== no || !r[0]) { if (!r[0] && c.parentNode) c.parentNode.style.minHeight = '120px'; return; }
      var t = document.createElement('canvas'); t.width = EN; t.height = H; var x = t.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(r[0], 0, 0, EN, H); var boya = r[3] ? boyaYap(r[3], renk, H) : null; if (boya) { x.globalCompositeOperation = 'multiply'; x.drawImage(boya, 0, 0); x.globalCompositeOperation = 'source-over'; }
      if (r[2]) {
        var pm = EN / (GEN * (K[3] - KY) / (2.4 - KY)), yer = H / 2 - (K[2] - KZ) * pm + K[1] * EN, k = document.createElement('canvas'); k.width = EN; k.height = H; var q = k.getContext('2d'); q.imageSmoothingQuality = 'high';
        var hr = String(kod).charAt(3) === 'e' ? .909 : .8686, o = pm / 878; q.drawImage(r[2], EN / 2 - 450 * o, yer - hr * pm - 900 * o, 900 * o, 1800 * o); q.globalCompositeOperation = 'source-atop'; q.fillStyle = 'rgba(255,205,150,.09)'; q.fillRect(0, 0, EN, H);
        x.drawImage(k, 0, 0); k.width = 1;
      }
      if (r[1] && boya) { var f = document.createElement('canvas'); f.width = EN; f.height = H; var fx = f.getContext('2d'); fx.drawImage(r[1], 0, 0, EN, H); fx.globalCompositeOperation = 'multiply'; fx.drawImage(boya, 0, 0); fx.globalCompositeOperation = 'destination-in'; fx.drawImage(r[1], 0, 0, EN, H); x.drawImage(f, 0, 0); f.width = 1; boya.width = 1; }
      else if (r[1]) x.drawImage(r[1], 0, 0, EN, H);
      /* yakın: masa ve makam sahibi */
      var w = yakin ? 640 : EN, h = Math.round(w * H / EN), sx = (EN - w) / 2, sy = yakin ? Math.max(0, Math.min(H - h, H * (oda === 'cb' ? .665 : .62) - h * .56)) : 0; c.width = yakin ? 960 : EN; c.height = Math.round(c.width * H / EN); var z = c.getContext('2d'); z.imageSmoothingQuality = 'high'; z.drawImage(t, sx, sy, w, h, 0, 0, c.width, c.height); t.width = 1; c.classList.add('var');
    });
  }

  /* ---------------------------------------------------------------- veri */
  function getir(zorla) {
    if (!zorla && S.v && Date.now() - S.t < 20000) return Promise.resolve(S.v);
    return rpc('kulliye_odalar').then(function (v) { S.v = v; S.t = Date.now(); return v; }, function (h) { if (/could not find|schema cache|404|does not exist/i.test(String(h && h.message))) S.yok = true; throw h; });
  }
  function odaV(k) { return (S.v && S.v.odalar || []).filter(function (o) { return o.oda === k; })[0] || {}; }
  function ek() { return document.getElementById('klyKap'); }

  /* ---------------------------------------------------------------- odalar ekranı */
  function ekran() { stil(); iskelet('Makam odaları', '<div class="kly" id="klyKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); return getir(true).then(odaCiz, function (h) { var k = ek(); if (k) k.innerHTML = '<div class="kly-bos">' + esc(hata(h)) + '</div>'; }); }
  function ac(oda) { if (oda && ODA[oda]) S.oda = oda; S.yakin = false; try { modalKapat(); } catch (_) {} ekranAc(ekran); }
  function liste(l, c) { return '<ul class="' + (c || '') + '">' + (l || []).map(function (x) { return '<li>' + esc(x) + '</li>'; }).join('') + '</ul>'; }
  function tarifHtml(t) { return '<p>' + esc(t.ozet) + '</p><h4>Neler yapar?</h4>' + liste(t.yapar) + '<h4>Neler yapamaz?</h4>' + liste(t.yapamaz, 'x') + '<h4>Bilmen gerekenler</h4>' + liste(t.sart, 'n'); }
  function sat(a, b, k, n) { return '<button type="button" class="kly-sat" data-kly="' + a + '"><span><b>' + b + '</b><small>' + k + '</small></span>' + (n ? '<em>' + n + '</em>' : '<i>›</i>') + '</button>'; }
  function odaCiz() {
    var k = ek(), v = S.v; if (!k || !v) return; if (!v.acik) { k.innerHTML = '<div class="kly-bos">Cumhurbaşkanlığı makam odaları şu an kapalı.</div>'; return; }
    var o = odaV(S.oda), O = ODA[S.oda], kisi = o.kisi, h = '', t = v.teklifim, H = KAM[S.oda][0];
    if (t) h += teklifHtml(t, v.tarif);
    h += '<div class="kly-sh"><canvas id="klyOda" width="' + EN + '" height="' + H + '" role="img" aria-label="' + esc(O.ad + (kisi ? ', ' + kisi.ad : '')) + '"></canvas><button type="button" class="kly-yk" data-kly="yakin">' + (S.yakin ? 'Bütün oda' : 'Yakından bak') + '</button><div class="kly-kun"><b>' + esc(kisi ? kisi.ad : 'Makam boş') + '</b><span>' + esc(kisi ? O.unvan + (o.bas ? ' · ' + gorevde(o.bas) : '') : O.ad) + '</span></div></div>';
    h += '<div class="kly-kap">' + SIRA.map(function (x) { return '<button type="button" data-kly="oda" data-k="' + x + '" class="' + (x === S.oda ? 'on' : '') + '" aria-pressed="' + (x === S.oda) + '"><img src="' + ADR + x + '_k.webp?v=' + SUR + '" alt="" loading="lazy">' + '<span style="padding:0 4px;width:100%">' + esc(ODA[x].kisa) + '</span>' + (x === 'basd' && v.gelen ? '<em>' + v.gelen + '</em>' : '') + '</button>'; }).join('') + '</div>';
    h += '<div class="kly-k al"><h3>' + esc(O.ad) + '</h3><p>' + esc(O.yazi) + '</p>' + (kisi && o.kod == null ? '<p class="kly-kc">' + (o.ben ? 'Karakterini oluşturursan makamında sen görünürsün.' : esc(kisi.ad) + ' henüz karakterini oluşturmadı.') + '</p>' : '') +
      (o.ben && o.kod == null && window.KRKE ? '<button type="button" class="kly-b iki" data-kly="karakter">Karakterimi oluştur</button>' : '') +
      (kisi && !o.ben ? (O.sifat && varF('randevuIste') ? '<button type="button" class="kly-b" data-kly="iste" data-kad="' + esc(kisi.kad) + '" data-s="' + O.sifat + '">Randevu iste</button>' : '') + '<button type="button" class="kly-b iki" data-kly="kart" data-kad="' + esc(kisi.kad) + '">' + esc(kisi.ad) + ' kimdir?</button>' : '') + '</div>';
    if (S.oda === 'cb' && v.ben === 'cb') h += '<div class="kly-k"><h3>Makamındaki işler</h3>' + sat('masa', 'Randevu masası', 'Gelen talepler, programın ve görüşme saatlerin', v.gelen) + sat('odabasd', 'Cumhurbaşkanı Başdanışmanı', odaV('basd').kisi ? esc(odaV('basd').kisi.ad) + ' görevde' : v.bekleyen ? esc(v.bekleyen.kisi.ad) + ' teklifini düşünüyor' : 'Makam boş. Görevi oku, birini ata') +
      (varF('krizMasasiAc') ? sat('kriz', 'Kriz Masası', 'Bakan, vali ve başkanları acil toplantıya çağır') : '') + sat('hukumet', 'Kabine, kararname ve ekonomi', 'Atamalar, kanun onayları, ekonomi masası') + '</div>';
    if (/^cby/.test(S.oda) && o.ben) h += '<div class="kly-k"><h3>Makamındaki işler</h3>' + sat('hukumet', 'Yardımcılık masası', 'Görev dosyaları, toplantılar, takip ettiğin alan') + (varF('randevuAc') ? sat('randevu', 'Randevu ve Ziyaret', 'Sana gelen talepler ve görüşmelerin') : '') + '</div>';
    if (S.oda === 'basd') h += basdHtml(v, o, kisi);
    if (window.MKO && MKO.acik()) h += '<div class="kly-k"><h3>Diğer makamlar</h3>' + '<button type="button" class="kly-sat" data-mko="ac"><span><b>Makam odaları</b><small>Bakanlar, valiler, belediye başkanları, il başkanları, Meclis</small></span><i>›</i></button></div>';
    k.innerHTML = h; ciz(document.getElementById('klyOda'), S.oda, o.kod, S.yakin);
  }
  function basdHtml(v, o, kisi) {
    var h = '';
    if (v.ben === 'cb') {
      if (v.bekleyen) h += '<div class="kly-k al"><h3>' + esc(v.bekleyen.kisi.ad) + ' yanıt verecek</h3><p>Teklifin iletildi. Yanıt için ' + kalan(v.bekleyen.son) + ' kaldı.</p><button type="button" class="kly-b iki" data-kly="geri">Teklifi geri çek</button></div>';
      h += '<div class="kly-k"><h3>' + (kisi ? 'Başdanışmanın görevde' : 'Başdanışman ata') + '</h3><p>' + (kisi ? 'Gelen randevuları o da yanıtlar; yaptığı her işlem sana bildirilir. Yetkisi yalnız randevularındır.' : 'Randevularını düzenlemesi için güvendiğin birini seç. Teklif göndermeden önce görevi oku: neyi yapabileceği aşağıda yazıyor.') + '</p>' +
        (kisi ? '<button type="button" class="kly-b" data-kly="masa">Randevu masasını aç</button><button type="button" class="kly-b iki" data-kly="ata">Başkasını ata</button><button type="button" class="kly-b kir" data-kly="al">Görevden al</button>' : v.bekleyen ? '' : '<button type="button" class="kly-b" data-kly="ata">Aday seç</button>') + '</div>';
    } else if (v.ben === 'basd') h += '<div class="kly-k"><h3>Masan</h3>' + sat('masa', 'Randevu masası', 'Talepleri yanıtla, Cumhurbaşkanı adına görüşme iste, programı tut', v.gelen) + '<button type="button" class="kly-b kir" data-kly="istifa">Görevden istifa et</button></div>';
    return h + '<div class="kly-k"><h3>Başdanışman ne iş yapar?</h3>' + tarifHtml(v.tarif) + '</div>';
  }
  function gorevAd(l) { return (l || []).map(function (g) { return g.ad; }).join(', '); }
  function teklifHtml(t, tarif) {
    var oto = (t.gorevler || []).filter(function (g) { return g.oto; }), el = (t.gorevler || []).filter(function (g) { return !g.oto; });
    return '<div class="kly-k al"><h3>Cumhurbaşkanı seni başdanışmanı yapmak istiyor</h3><p>' + esc(t.kim.ad) + ' sana Cumhurbaşkanı Başdanışmanlığı teklif etti. Yanıt için ' + kalan(t.son) + ' kaldı.</p>' + tarifHtml(tarif) +
      (el.length ? '<p class="kly-uy">Kabul edebilmek için önce şu görevinden ayrılman gerekiyor: ' + esc(gorevAd(el)) + '.</p>' : oto.length ? '<p class="kly-uy">Şu an başka görevin var: ' + esc(gorevAd(oto)) + '. Kabul edersen ' + (oto.length > 1 ? 'bu görevlerden' : 'bu görevden') + ' istifa etmiş olursun.</p>' : '') +
      (el.length ? '' : '<button type="button" class="kly-b" data-kly="kabul">' + (oto.length ? 'İstifa et ve kabul et' : 'Kabul et') + '</button>') + '<button type="button" class="kly-b iki" data-kly="ret">Reddet</button></div>';
  }

  /* ---------------------------------------------------------------- aday seçimi */
  function adayPencere() {
    stil(); var m = modal('<div class="kly"><div class="kly-k" style="padding:0;border:0;background:none"><h3>Başdanışman seç</h3><p>Listede her adayın şu anki görevi de yazar. Başka görevi olan kişi, kabul ederken o görevden istifa eder.</p></div><div class="kly-f"><label for="klyAra">Oyuncu ara</label><input id="klyAra" maxlength="40" autocomplete="off" autocapitalize="off" spellcheck="false" placeholder="Ad soyad ya da kullanıcı adı"></div><div id="klyL"></div><button type="button" class="kly-b iki" onclick="modalKapat()">Kapat</button></div>');
    var l = m.querySelector('#klyL'), i = m.querySelector('#klyAra'), z = null, son = [], no = 0;
    i.oninput = function () { clearTimeout(z); z = setTimeout(function () {
      var q = i.value.trim(), n = ++no; if (q.length < 2) { l.innerHTML = ''; return; }
      rpc('basd_adaylari', { p_ara: q }).then(function (r) { if (n !== no || !l.isConnected) return; son = r || []; l.innerHTML = son.map(function (x, k) { var el = x.gorevler.filter(function (g) { return !g.oto; }), oto = x.gorevler.filter(function (g) { return g.oto; });
        return '<button type="button" class="kly-ad" data-n="' + k + '"' + (el.length ? ' disabled' : '') + '>' + av(x) + '<span><b>' + esc(x.ad) + '</b><small>' + esc([x.parti ? x.parti.kisa : 'Bağımsız', x.il].filter(Boolean).join(' · ')) + '</small>' + (el.length ? '<small class="u">Atanamaz: ' + esc(gorevAd(el)) + ' sürüyor</small>' : oto.length ? '<small class="u">Bırakacağı görev: ' + esc(gorevAd(oto)) + '</small>' : '<small>Başka görevi yok</small>') + '</span></button>'; }).join('') || '<div class="kly-bos" style="margin-top:10px">Bu adla oyuncu bulunamadı.</div>'; }, function (h) { if (n === no) l.innerHTML = '<div class="kly-bos" style="margin-top:10px">' + esc(hata(h)) + '</div>'; }); }, 300); };
    l.onclick = function (ev) { var b = ev.target.closest('[data-n]'); if (!b || b.disabled) return; var x = son[+b.dataset.n], oto = x.gorevler.filter(function (g) { return g.oto; });
      onayla('Teklif gönderilsin mi?', esc(x.ad) + ' başdanışmanın olsun istiyorsun. Teklifle birlikte görevin ne olduğu ona da anlatılacak; 48 saat içinde kabul eder ya da reddeder.' + (oto.length ? '<br><br>Kabul ederse şu görevlerini bırakacak: ' + esc(gorevAd(oto)) + '.' : ''), 'Teklifi gönder').then(function (e) { if (e) calis(null, function () { return rpc('basd_ata', { p_kad: x.kad }); }, 'Teklif ' + x.ad + ' adlı oyuncuya iletildi.').then(yenile, function () {}); }); };
    setTimeout(function () { try { i.focus(); } catch (_) {} }, 80);
  }
  function av(k) { try { return '<span>' + portre(k.kad, k.parti && k.parti.renk, 44) + '</span>'; } catch (_) { return ''; } }
  function calis(b, is, ok) { if (b) b.disabled = true; return is().then(function (r) { if (b) b.disabled = false; if (r && r.tamam === false && r.mesaj) tst(r.mesaj, true); else if (ok) tst(ok); return r; }, function (h) { if (b) b.disabled = false; tst(hata(h), true); throw h; }); }
  function yenile() { S.t = 0; if (document.getElementById('klyMasa')) return masaGetir(); if (ek()) return getir(true).then(odaCiz, function () {}); }

  /* ---------------------------------------------------------------- randevu masası (Cumhurbaşkanı ve başdanışman) */
  function masaEkran() { stil(); iskelet('Randevu masası', '<div class="kly" id="klyMasa"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); return masaGetir(); }
  function masaAc(sek) { S.sek = sek || 'gelen'; try { modalKapat(); } catch (_) {} ekranAc(masaEkran); }
  function masaGetir() { return rpc('basd_masa').then(function (v) { S.m = v; masaCiz(); }, function (h) { var k = document.getElementById('klyMasa'); if (k) k.innerHTML = '<div class="kly-bos">' + esc(hata(h)) + '</div>'; }); }
  function saatYaz2(d) { d = +d; return d === 1440 ? '24.00' : ('0' + Math.floor(d / 60)).slice(-2) + '.' + ('0' + d % 60).slice(-2); }
  function saatOzet(s) { return s ? (s.gunler.length === 7 ? 'Her gün' : s.gunler.map(function (g) { return GUN[g]; }).join(', ')) + ' · ' + saatYaz2(s.bas) + ' – ' + saatYaz2(s.bit) : 'Her gün, her saat'; }
  function karsi(g) { return g.acan_sifat === 'cb' && g.muhatap ? [g.muhatap, g.muhatap_unvan] : [g.acan, g.acan_kurum ? g.acan_kurum + ' heyeti' : g.acan_unvan]; }
  function kisiH(g) { var q = karsi(g); return '<div class="kly-ki">' + av(q[0] || {}) + '<span><b>' + esc((q[0] || {}).ad || g.baslik) + '</b><small>' + esc(q[1] || '') + '</small></span></div>'; }
  function dug(a, id, ad, c) { return '<button type="button" class="kly-b ' + (c || '') + '" data-kly="' + a + '" data-id="' + id + '">' + ad + '</button>'; }
  function masaCiz() {
    var k = document.getElementById('klyMasa'), v = S.m; if (!k || !v) return; var b = v.ben === 'basd', h = '', n = v.gelen.length, kr = v.giden.filter(function (g) { return g.durum === 'karsi' && g.acan_sifat === 'cb'; }).length;
    h += '<div class="kly-sek" role="tablist">' + [['gelen', 'Talepler' + (n ? ' ' + n : '')], ['program', 'Program'], ['giden', 'İstenen' + (kr ? ' ' + kr : '')], ['ayar', b ? 'Talimat' : 'Saatlerim']].map(function (s) { return '<button type="button" role="tab" aria-selected="' + (s[0] === S.sek) + '" class="' + (s[0] === S.sek ? 'on' : '') + '" data-kly="sek" data-k="' + s[0] + '">' + s[1] + '</button>'; }).join('') + '</div>';
    if (v.kapali) h += '<p class="kly-uy" style="margin:0 0 12px!important">' + (b ? 'Cumhurbaşkanı şu an yeni randevu talebi almıyor.' : 'Şu an yeni randevu talebi almıyorsun. Randevu ve Ziyaret ekranından açabilirsin.') + '</p>';
    if (S.sek === 'gelen') {
      if (b && v.saat && v.saat.talimat) h += '<div class="kly-k al"><h3>Cumhurbaşkanının talimatı</h3><p>' + esc(v.saat.talimat) + '</p></div>';
      h += v.gelen.map(function (g) { return '<div class="kly-k"><div class="kly-zm">' + ts(g.bas) + ' · ' + (g.tur === 'heyet' ? 'Heyet' : 'Bire bir') + '</div>' + kisiH(g) + '<p><b>' + esc(g.konu) + '</b></p>' + (g.aciklama ? '<p>' + esc(g.aciklama) + '</p>' : '') + (g.heyet && g.heyet.length ? '<p class="kly-kc">Heyette: ' + esc(g.heyet.join(', ')) + '</p>' : '') + (g.dolu ? '<p class="kly-uy">Bu saatte başka bir görüşme var. Başka saat öner.</p>' : '') + '<p class="kly-kc">Yanıt için son: ' + ts(g.son_tarih) + '</p>' + (g.dolu ? '' : dug('rkabul', g.id, 'Kabul et')) + dug('rkarsi', g.id, 'Başka saat öner', g.dolu ? '' : 'iki') + dug('rred', g.id, 'Reddet', 'kir') + '</div>'; }).join('') || '<div class="kly-bos">Yanıt bekleyen randevu talebi yok. Yeni talep gelince ' + (b ? 'ikinize de' : v.danisman ? 'sana ve başdanışmanına' : 'sana') + ' bildirim gider.</div>';
    } else if (S.sek === 'program') {
      var gun = ''; h += v.program.map(function (g) { var d = new Date(g.bas).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', weekday: 'long' }), s = new Date(g.bas).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }).replace(':', '.'), e = new Date(g.bit).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }).replace(':', '.'), y = d !== gun ? '<h4 style="margin:16px 2px 8px;font-size:15px;font-weight:800">' + esc(d) + '</h4>' : ''; gun = d;
        if (!g.id) return y + '<div class="kly-k"><div class="kly-zm">' + s + ' – ' + e + '</div><p>Dolu (kişisel görüşme)</p></div>';
        return y + '<div class="kly-k"><div class="kly-zm">' + s + ' – ' + e + (g.canli ? ' · şu an sürüyor' : '') + '</div>' + (g.tur === 'randevu' || g.tur === 'heyet' ? kisiH(g) : '<p><b>' + esc(g.baslik) + '</b></p>') + '<p>' + esc(g.konu) + '</p>' + (g.yanimda ? '<p class="kly-kc">Başdanışman da heyette.</p>' : '') + (g.benim_taraf && !b && varF('randevuDetay') || g.yanimda && varF('randevuDetay') ? dug('ayrinti', g.id, 'Görüşmeyi aç', 'iki') : '') + (g.iptal ? dug('riptal', g.id, 'İptal et', 'kir') : '') + '</div>'; }).join('') || '<div class="kly-bos">Kesinleşmiş görüşme yok.</div>';
      if (b && v.program.length) h += '<button type="button" class="kly-b" data-kly="ilet">Programı Cumhurbaşkanına ilet</button>';
    } else if (S.sek === 'giden') {
      h += '<div class="kly-k al"><h3>Cumhurbaşkanı adına görüşme iste</h3><p>' + (b ? 'Bakan, vali, genel başkan, dernek ya da başka bir makam sahibini seç. Görüşmeye Cumhurbaşkanı katılır.' : 'Bir makam sahibini seç; görüşmeye sen katılırsın.') + '</p><button type="button" class="kly-b" data-kly="yeni">Kiminle?</button></div>';
      h += v.giden.map(function (g) { var krs = g.durum === 'karsi', ben = g.acan_sifat === 'cb'; return '<div class="kly-k"><div class="kly-zm">' + ts(krs ? g.oneri_bas : g.bas) + '</div>' + kisiH(g) + '<p>' + esc(g.konu) + '</p>' + (krs && ben ? '<p class="kly-uy">Karşı taraf bu saati önerdi.' + (g.yanit_not ? ' Notu: ' + esc(g.yanit_not) : '') + '</p>' + dug('okabul', g.id, 'Bu saati onayla') + dug('oret', g.id, 'Vazgeç', 'kir') : '<p class="kly-kc">' + (krs ? 'Önerdiğiniz saatin onaylanması bekleniyor.' : 'Yanıt bekleniyor.') + '</p>' + dug('riptal', g.id, 'Geri çek', 'kir')) + '</div>'; }).join('');
    } else {
      if (b) h += '<div class="kly-k"><h3>Görüşme saatleri</h3><p>' + saatOzet(v.saat) + '</p><h4>Talimat</h4><p>' + esc(v.saat && v.saat.talimat || 'Cumhurbaşkanı henüz talimat yazmadı.') + '</p><p class="kly-kc">Bu saatlerin dışına randevu veremezsin; saatleri yalnız Cumhurbaşkanı değiştirir.</p></div>'; else h += ayarHtml(v.saat);
      h += '<div class="kly-k"><h3>Son 30 gün</h3><p>' + v.ay.gorusme + ' görüşme yapıldı, ' + v.ay.yanitsiz + ' talep yanıtsız kaldı.</p>' + (v.defter.length ? '<h4>Başdanışmanın defteri</h4>' + v.defter.map(function (d) { return '<p>' + esc(d.kisi) + ': ' + esc(d.metin) + ' <span class="kly-kc">' + ts(d.zaman) + '</span></p>'; }).join('') : '') + '</div>';
    }
    k.innerHTML = h;
  }
  function ayarHtml(s) {
    s = s || { gunler: [1, 2, 3, 4, 5, 6, 7], bas: 0, bit: 1440, talimat: '' }; var o = function (sec, a, z) { var h = ''; for (var i = a; i <= z; i += 30) h += '<option value="' + i + '"' + (i === +sec ? ' selected' : '') + '>' + saatYaz2(i) + '</option>'; return h; };
    return '<div class="kly-k kly-f"><h3>Görüşme saatlerin</h3><p>Başdanışmanın yalnız bu gün ve saatlere randevu verebilir. Sen istediğin saati kabul edebilirsin.</p><label>Günler</label><div class="kly-gun" id="klyGun">' + [1, 2, 3, 4, 5, 6, 7].map(function (g) { var v = s.gunler.indexOf(g) >= 0; return '<button type="button" data-g="' + g + '" class="' + (v ? 'on' : '') + '" aria-pressed="' + v + '">' + GUN[g] + '</button>'; }).join('') + '</div><label for="klyBas">Başlangıç</label><select id="klyBas">' + o(s.bas, 0, 1410) + '</select><label for="klyBit">Bitiş</label><select id="klyBit">' + o(s.bit, 30, 1440) + '</select><label for="klyTal">Başdanışmana talimat (isteğe bağlı)</label><textarea id="klyTal" maxlength="500" placeholder="Örn. Önce deprem bölgesindeki belediye başkanlarını al">' + esc(s.talimat || '') + '</textarea><button type="button" class="kly-b" data-kly="saatkaydet">Kaydet</button></div>';
  }
  function bulG(id) { var v = S.m || {}; return [].concat(v.gelen || [], v.giden || [], v.program || []).filter(function (g) { return g.id === id; })[0] || { id: id }; }
  /* Cumhurbaşkanı kendi işlevini, başdanışman onun adına çalışan işlevi çağırır */
  function yanit(id, karar, not, bas, katil) { return S.m.ben === 'cb' ? rpc('gorusme_yanit', { p_id: id, p_karar: karar, p_not: not || null, p_bas: bas || null, p_heyet: null }) : rpc('basd_randevu_yanit', { p_id: id, p_karar: karar, p_not: not || null, p_bas: bas || null, p_katil: !!katil }); }
  function pencere(o) {
    stil(); if (window.RV) RV.stil(); var m = modal('<div class="kly"><div class="kly-k" style="padding:0;border:0;background:none;margin:0"><h3>' + o.b + '</h3><p>' + o.p + '</p></div><div class="kly-f rv-f">' + (o.ust || '') + (o.zaman ? RV.zamanHtml('klyZ', o.zaman[0], o.zaman[1], o.zaman[2]) : '') + (o.not === false ? '' : '<label for="klyNot">' + (o.notAd || 'Not (isteğe bağlı)') + '</label><input id="klyNot" maxlength="' + (o.en || 300) + '" autocomplete="off" placeholder="' + esc(o.ip || '') + '">') + '</div><button type="button" class="kly-b ' + (o.c || '') + '" id="klyT">' + o.d + '</button><button type="button" class="kly-b iki" onclick="modalKapat()">Vazgeç</button></div>');
    m.querySelector('#klyT').onclick = function () { var b = this, bas = null, n = m.querySelector('#klyNot'); n = n ? n.value.trim() : ''; if (o.asgari && n.length < o.asgari) return tst('Kısa bir gerekçe yaz.', true); try { if (o.zaman) bas = RV.zamanOku(m, 'klyZ'); } catch (h) { return tst(hata(h), true); }
      var is; try { is = o.is(n, bas, m); } catch (h2) { return tst(hata(h2), true); } calis(b, function () { return is; }, o.ok).then(function () { modalKapat(); yenile(); }, function () {}); }; return m;
  }
  /* öneri saati: istenenden bir saat sonra; Cumhurbaşkanının saatlerinin dışına düşerse ertesi gün başlangıç saati */
  function oneriSaat(x) { var t = new Date(x.bas).getTime() + 36e5, s = S.m.saat; if (!s) return t; var y = new Date(t + 108e5), d = y.getUTCHours() * 60 + y.getUTCMinutes(); return d >= s.bas && d + 30 <= s.bit ? t : t + 864e5 + (s.bas - d) * 6e4; }
  function gorusmeIste(kad, sifat, ad, unvan) {
    var a = S.m.ayar; pencere({ b: 'Görüşme iste', p: '<b>' + esc(ad) + '</b> (' + esc(unvan) + ') ile Cumhurbaşkanı adına ' + a.randevu_dk + ' dakikalık görüşme. Görüşme saatleri: ' + esc(saatOzet(S.m.saat)) + '.', ust: '<label for="klyKonu">Konu</label><input id="klyKonu" maxlength="120" autocomplete="off" placeholder="Örn. Kış hazırlıkları">', zaman: [a.en_erken_dk, a.en_gec_gun], en: 500, d: 'Talebi gönder', ok: 'Talep iletildi.',
      is: function (n, bas, m) { var k = m.querySelector('#klyKonu').value.trim(); if (k.length < 5) throw new Error('Konuyu en az 5 karakterle yaz.'); return S.m.ben === 'cb' ? rpc('gorusme_iste', { p_kad: kad, p_muhatap_sifat: sifat, p_sifat: 'cb', p_konu: k, p_not: n || null, p_bas: bas, p_heyet: null }) : rpc('basd_randevu_iste', { p_kad: kad, p_muhatap_sifat: sifat, p_konu: k, p_not: n || null, p_bas: bas }); } });
  }

  /* ---------------------------------------------------------------- dokunuşlar */
  document.addEventListener('click', function (ev) {
    var g = ev.target.closest && ev.target.closest('.kly-gun [data-g]'); if (g) { var on = g.classList.toggle('on'); g.setAttribute('aria-pressed', on); return; }
    var b = ev.target.closest && ev.target.closest('[data-kly]'); if (!b) return; ev.preventDefault(); var a = b.getAttribute('data-kly'), id = +b.getAttribute('data-id'), x = id ? bulG(id) : null, T = S.v && S.v.teklifim, kad = b.getAttribute('data-kad'), basd = S.m && S.m.ben === 'basd';
    switch (a) {
      case 'ac': return ac(b.getAttribute('data-k'));
      case 'oda': S.oda = b.getAttribute('data-k'); S.yakin = false; return odaCiz();
      case 'odabasd': S.oda = 'basd'; S.yakin = false; odaCiz(); try { document.getElementById('icerik').scrollTo(0, 0); } catch (_) {} return;
      case 'yakin': S.yakin = !S.yakin; b.textContent = S.yakin ? 'Bütün oda' : 'Yakından bak'; return ciz(document.getElementById('klyOda'), S.oda, odaV(S.oda).kod, S.yakin);
      case 'iste': return window.randevuIste(kad, b.getAttribute('data-s'));
      case 'kart': return oyuncuKart(kad);
      case 'karakter': return KRKE.ac('olustur');
      case 'masa': return masaAc('gelen');
      case 'kriz': return krizMasasiAc();
      case 'randevu': return randevuAc();
      case 'hukumet': D.devletSekme = 'hukumet'; return sekmeAc('devlet');
      case 'ata': return adayPencere();
      case 'geri': return calis(b, function () { return rpc('basd_teklif_geri'); }, 'Teklif geri çekildi.').then(yenile, function () {});
      case 'al': return onayla('Başdanışman görevden alınsın mı?', 'Randevu talepleri yeniden yalnız sana düşer. Kararın ona bildirilir.', 'Görevden al', true).then(function (e) { if (e) calis(null, function () { return rpc('basd_gorevden_al'); }, 'Başdanışman görevden alındı.').then(yenile, function () {}); });
      case 'istifa': return onayla('Başdanışmanlıktan istifa', 'Görevin hemen biter ve Cumhurbaşkanına bildirilir.', 'İstifa et', true).then(function (e) { if (e) calis(null, function () { return rpc('basd_istifa'); }, 'İstifan iletildi.').then(function () { try { durumYenile(); } catch (_) {} yenile(); }, function () {}); });
      case 'kabul': var oto = (T.gorevler || []).filter(function (q) { return q.oto; });
        return onayla(oto.length ? 'İstifa edip kabul ediyor musun?' : 'Görevi kabul ediyor musun?', oto.length ? 'Şu görevlerin hemen sona erecek: <b>' + esc(gorevAd(oto)) + '</b>. Bu geri alınamaz.' : 'Cumhurbaşkanı Başdanışmanı olarak hemen göreve başlarsın. Dilediğin an istifa edebilirsin.', oto.length ? 'İstifa et ve kabul et' : 'Kabul et', oto.length > 0).then(function (e) { if (e) calis(null, function () { return rpc('basd_yanit', { p_teklif: T.id, p_kabul: true, p_istifa: oto.length > 0 }); }, 'Göreve başladın.').then(function () { S.oda = 'basd'; try { durumYenile(); } catch (_) {} yenile(); }, function () { yenile(); }); });
      case 'ret': return onayla('Teklif reddedilsin mi?', 'Cumhurbaşkanına kabul etmediğin bildirilir.', 'Reddet', true).then(function (e) { if (e) calis(null, function () { return rpc('basd_yanit', { p_teklif: T.id, p_kabul: false }); }, 'Teklifi reddettin.').then(yenile, function () {}); });
      case 'sek': S.sek = b.getAttribute('data-k'); return masaCiz();
      case 'rkabul': return pencere({ b: 'Randevuyu kabul et', p: ts(x.bas) + ' · ' + esc(karsi(x)[0].ad) + '. ' + (basd ? 'Görüşmeye Cumhurbaşkanı katılır; ona da haber gider.' : 'O saatte görüşme odası açılır.'), ust: basd && x.tur === 'heyet' ? '<label class="rv-sec"><input type="checkbox" id="klyKat"><span><b>Ben de katılayım</b><small>Heyette Cumhurbaşkanının yanında oturursun</small></span></label>' : '', ip: 'Örn. Dosyanızı hazır getirin', d: 'Kabul et', ok: 'Görüşme kesinleşti.', is: function (n, z, m) { var c = m.querySelector('#klyKat'); return yanit(id, 'kabul', n, null, c && c.checked); } });
      case 'rkarsi': return pencere({ b: 'Başka saat öner', p: 'İstenen saat: ' + ts(x.bas) + '. Görüşme saatleri: ' + esc(saatOzet(S.m.saat)) + '.', zaman: [10, S.m.ayar.en_gec_gun, oneriSaat(x)], d: 'Bu saati öner', ok: 'Önerin iletildi.', is: function (n, z) { return yanit(id, 'karsi', n, z); } });
      case 'rred': return pencere({ b: 'Talebi reddet', p: esc(karsi(x)[0].ad) + ' bilgilendirilir.', notAd: basd ? 'Gerekçe' : 'Gerekçe (isteğe bağlı)', asgari: basd ? 5 : 0, ip: 'Örn. Bu konu Sağlık Bakanlığının görevinde', c: 'kir', d: 'Reddet', ok: 'Talep reddedildi.', is: function (n) { return yanit(id, 'red', n); } });
      case 'riptal': return pencere({ b: x.durum === 'kabul' ? 'Görüşmeyi iptal et' : 'Talebi geri çek', p: 'Karşı tarafa bildirilir.', notAd: basd ? 'Gerekçe' : 'Gerekçe (isteğe bağlı)', asgari: basd ? 5 : 0, en: 200, c: 'kir', d: x.durum === 'kabul' ? 'İptal et' : 'Geri çek', ok: 'Tamam, karşı tarafa bildirildi.', is: function (n) { return basd ? rpc('basd_randevu_iptal', { p_id: id, p_neden: n }) : rpc('gorusme_iptal', { p_id: id, p_neden: n || null }); } });
      case 'okabul': case 'oret': return calis(b, function () { return rpc(basd ? 'basd_oneri_yanit' : 'gorusme_karsi_yanit', { p_id: id, p_kabul: a === 'okabul' }); }, a === 'okabul' ? 'Görüşme kesinleşti.' : 'Talep kapatıldı.').then(yenile, function () {});
      case 'ayrinti': return randevuDetay(id);
      case 'yeni': return RV.muhatapSec(function (k, s, ad, u) { gorusmeIste(k, s, ad, u); });
      case 'ilet': return calis(b, function () { return rpc('basd_program_ilet'); }, 'Program Cumhurbaşkanına iletildi.').then(yenile, function () {});
      case 'saatkaydet': var gs = [].map.call(document.querySelectorAll('#klyGun .on'), function (q) { return +q.dataset.g; }); return calis(b, function () { return rpc('basd_saat_ayarla', { p_gunler: gs, p_bas: +document.getElementById('klyBas').value, p_bit: +document.getElementById('klyBit').value, p_talimat: document.getElementById('klyTal').value.trim() || null }); }, 'Görüşme saatlerin kaydedildi.').then(yenile, function () {});
    }
  });

  /* ---------------------------------------------------------------- Gündem: yalnız Cumhurbaşkanı ve başdanışman için istek gider */
  function gundemHtml() {
    var v = S.v; if (!v || !v.acik || !(v.ben === 'cb' || v.ben === 'basd')) return '';
    var y = v.ben === 'cb' ? (v.gelen ? [v.gelen + ' randevu talebi bekliyor', 'Randevu masanı aç', 'masa'] : v.tanit ? ['Makam odan hazır', 'Randevuların için bir başdanışman atayabilirsin', 'basd'] : null) : v.gelen ? [v.gelen + ' randevu talebi bekliyor', 'Cumhurbaşkanı adına yanıtla', 'masa'] : null; if (!y) return '';
    return '<button type="button" class="kly-gi" style="background-image:url(' + ADR + (v.ben === 'cb' ? 'cb' : 'basd') + '_k.webp?v=' + SUR + ')" ' + (y[2] === 'masa' ? 'data-kly="masa"' : 'data-kly="ac" data-k="basd"') + '><span><b>' + y[0] + '</b><small>' + y[1] + '</small></span></button>';
  }
  function gundemDoldur() { var y = document.getElementById('klyGundem'); if (!y || !acik() || !(makamVar('cb') || makamVar('cb_basdanisman'))) return; getir(Date.now() - S.t > 120000).then(function () { var z = document.getElementById('klyGundem'); if (z) { stil(); z.innerHTML = gundemHtml(); } if (S.v.tanit && S.v.ben === 'cb') tanit(); }, function () {}); }
  var eskiG = window.sandikGundemHtml;
  window.sandikGundemHtml = function () { var o = ''; try { o = typeof eskiG === 'function' ? eskiG.apply(this, arguments) || '' : ''; } catch (_) {} try { setTimeout(gundemDoldur, 0); return o + '<div id="klyGundem"></div>'; } catch (_) { return o; } };
  /* Cumhurbaşkanına bir kez: yeni makam ne işe yarar */
  function tanit() {
    if (S.tanitti || document.getElementById('modal')) return; S.tanitti = true; stil(); var m = modal('<div class="kly"><div class="kly-sh" style="margin-bottom:14px"><img src="' + ADR + 'basd_k.webp?v=' + SUR + '" alt="" style="display:block;width:100%;height:170px;object-fit:cover;object-position:50% 38%"></div><div class="kly-k" style="padding:0;border:0;background:none"><h3>Yeni makam: Cumhurbaşkanı Başdanışmanı</h3>' + tarifHtml(S.v.tarif) + '</div><button type="button" class="kly-b" id="klyTa">Aday seç</button><button type="button" class="kly-b iki" id="klyTk">Sonra bakarım</button></div>');
    var gor = function () { S.v.tanit = false; rpc('basd_tanitim_gordum').catch(function () {}); }; m.querySelector('#klyTa').onclick = function () { gor(); ac('basd'); setTimeout(adayPencere, 500); }; m.querySelector('#klyTk').onclick = function () { gor(); modalKapat(); };
  }

  /* ---------------------------------------------------------------- Devlet › Hükümet ekranında kapı, oyuncu kartında düğme, menü araması */
  try {
    if (typeof hukumetHtml === 'function') { var eskiH = hukumetHtml; window.hukumetHtml = hukumetHtml = async function () { var h = await eskiH.apply(this, arguments); if (!acik()) return h; stil(); return '<button type="button" class="kly-gi" style="background-image:url(' + ADR + 'cb_k.webp?v=' + SUR + ')" data-kly="ac" data-k="cb"><span><b>Cumhurbaşkanlığı makam odaları</b><small>Cumhurbaşkanı, yardımcıları ve başdanışmanı makamında gör</small></span></button>' + h; }; }
    if (typeof oyuncuKart === 'function') { var eskiK = oyuncuKart; window.oyuncuKart = oyuncuKart = async function (kad) {
      var r = await eskiK.apply(this, arguments); try { if (!acik()) return r; var md = document.querySelector('#modal .modal'); if (!md || md.querySelector('#klyKart')) return r; if (!/Cumhurbaşkanı/.test(md.textContent)) return r; await getir(false); var o = (S.v.odalar || []).filter(function (q) { return q.kisi && String(q.kisi.kad).toLocaleLowerCase('tr') === String(kad).toLocaleLowerCase('tr'); })[0]; if (!o || !md.isConnected) return r;
        var y = md.querySelector('#krkMakam') || md.querySelector('button.btn.ikinci[onclick*="modalKapat"]'); if (!y) return r; var b = document.createElement('button'); b.type = 'button'; b.id = 'klyKart'; b.className = 'btn altin'; b.textContent = 'Resmî makamına git'; b.onclick = function () { ac(o.oda); }; y.insertAdjacentElement(y.id ? 'beforebegin' : 'beforebegin', b); } catch (_) {} return r; }; }
  } catch (_) {}
  window.KLY = { ac: ac, masa: masaAc, acik: acik, bekleyen: function () { return S.v && S.v.gelen || 0; }, _ciz: ciz, stil: stil, ADR: ADR, SUR: SUR, EN: EN };
  window.kulliyeAc = function (o) { ac(typeof o === 'string' ? o : null); };
})();
