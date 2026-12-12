/* =====================================================================
   12.12.2026 (Ercan): Türkiye haritası Seçim sekmesinin içinde (shr-)
   "Türkiye menüsü geride kaldı; burada çok güzel interaktifler var, daha kalıcı bir yere alalım."
   Seçim sekmesinde sonuç vitrininin altında: Belediye · Vekil · Gelişmişlik · Oyuncu düğmeleri, dokunulabilir harita,
   seçilen ilin kısa kartı (baştan oyuncunun kendi ili), "İlin tüm ayrıntıları" (ilDetay) ve
   "81 il listesi ve oyuncu arama" (eski Türkiye ekranı). Veri: harita RPC'si (D.harita ile ortak, 5 dk önbellek).
   ===================================================================== */
(function () {
  'use strict';
  var S = { t: 0, bekleyen: null, secili: null };
  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function sayi(n) { return Number(n || 0).toLocaleString('tr-TR'); }
  function renkOk(r) { return /^#[0-9a-f]{3,8}$/i.test(String(r || '')) ? r : '#8E97B5'; }
  function Dx() { try { return typeof D === 'object' && D ? D : null; } catch (_) { return null; } }
  function mod() { var d = Dx(); var m = d && d.haritaMod; return ['belediye', 'vekil', 'gelisim', 'oyuncu'].indexOf(m) >= 0 ? m : 'belediye'; }
  function benimIl() { try { var d = Dx(); return d && d.durum && d.durum.profil ? +d.durum.profil.il_id || null : null; } catch (_) { return null; } }

  function stil() {
    if (document.getElementById('shrStil')) return;
    var s = document.createElement('style'); s.id = 'shrStil';
    s.textContent = [
      '.shr{background:var(--panel);border:1px solid var(--line2);border-radius:20px;padding:16px 14px 14px;margin:0 0 16px}',
      '.shr-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:0 2px 12px}',
      '.shr-bas h3{margin:0;font-family:var(--disp);font-size:22px;font-weight:800;color:var(--txt)}.shr-bas span{font-size:12.5px;color:var(--mut)}',
      '.shr-seg{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:2px;padding:4px;border-radius:14px;background:rgba(8,12,30,.6);border:1px solid var(--line)}',
      '.shr-seg button{min-height:44px;border-radius:10px;border:0;background:transparent;color:var(--txt2);font-family:inherit;font-weight:600;font-size:13.5px;line-height:1.15;cursor:pointer;padding:4px 2px;transition:background .18s,color .18s}',
      '.shr-seg button.on{background:rgba(255,255,255,.95);color:#0b1130;box-shadow:0 2px 8px -2px rgba(0,0,0,.5)}',
      '.shr-seg button:focus-visible,.shr-dug button:focus-visible{outline:2px solid var(--txt2);outline-offset:2px}',
      '@media (max-width:370px){.shr-seg{grid-template-columns:repeat(2,minmax(0,1fr))}}',
      '.shr-h{margin-top:12px;border-radius:14px;background:radial-gradient(120% 100% at 50% 0%,rgba(120,140,255,.07),transparent 70%),rgba(8,12,30,.5);border:1px solid var(--line);padding:8px}',
      '.shr-h svg{display:block;width:100%;height:auto}.shr-h path{cursor:pointer;transition:fill-opacity .2s}.shr-h path.sec{stroke:#fff;stroke-width:3.2}',
      '.shr-lej{display:flex;flex-wrap:wrap;gap:6px;margin:10px 0 0;font-size:12.5px;color:var(--txt2);line-height:1.3}',
      '.shr-lej span{display:inline-flex;align-items:center;gap:6px;padding:5px 9px;border-radius:999px;background:rgba(255,255,255,.045)}.shr-lej i{width:8px;height:8px;border-radius:50%;display:inline-block}',
      '.shr-lej span b{color:var(--txt);font-weight:700}',
      '.shr-il{margin-top:14px;padding-top:14px;border-top:1px solid var(--line)}',
      '.shr-il-bas{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin:0 2px}',
      '.shr-il-bas b{font-family:var(--disp);font-size:24px;font-weight:800;color:var(--txt)}',
      '.shr-ben{font-size:11px;font-weight:800;letter-spacing:.8px;color:#f2c14e;border-radius:999px;padding:4px 9px;box-shadow:inset 0 0 0 1px rgba(242,193,78,.55);background:rgba(242,193,78,.1)}',
      '.shr-kutu{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}',
      '.shr-kt{min-width:0;padding:11px 12px;border-radius:14px;background:rgba(255,255,255,.035);border:1px solid var(--line)}.shr-kt.gen{grid-column:1/3}',
      '.shr-kt small{display:block;font-size:11.5px;font-weight:700;letter-spacing:1px;text-transform:uppercase;color:var(--mut)}',
      '.shr-kt strong{display:block;margin-top:4px;font-size:16px;font-weight:700;line-height:1.3;color:var(--txt);overflow-wrap:anywhere}',
      '.shr-kt strong.buyuk{font-family:var(--disp);font-size:26px;font-weight:800;line-height:1.1}',
      '.shr-kt span.alt{display:block;margin-top:3px;font-size:12.5px;color:var(--txt2);line-height:1.35}',
      '.shr-cip{display:inline-flex;align-items:center;gap:5px;margin-left:6px;padding:2px 8px;border-radius:999px;font-size:12px;font-weight:700;background:rgba(255,255,255,.07);color:var(--txt2);vertical-align:middle}',
      '.shr-nok{display:inline-block;width:8px;height:8px;border-radius:50%;flex:none}',
      '.shr-bar{display:flex;gap:2px;height:8px;margin-top:8px;border-radius:4px;overflow:hidden;background:rgba(255,255,255,.08)}.shr-bar u{display:block;height:100%}',
      '.shr-vl{display:flex;flex-wrap:wrap;gap:4px 12px;margin-top:7px;font-size:13px;color:var(--txt2)}.shr-vl span{display:inline-flex;align-items:center;gap:5px}.shr-vl b{color:var(--txt)}',
      '.shr-ince{height:4px;margin-top:8px;border-radius:2px;background:rgba(255,255,255,.08);overflow:hidden}.shr-ince u{display:block;height:100%;border-radius:2px;background:#32D74B}',
      '.shr-dug{display:grid;grid-template-columns:1fr;gap:8px;margin-top:12px}',
      '.shr-dug button{display:flex;align-items:center;justify-content:space-between;gap:10px;min-height:48px;padding:8px 14px;border-radius:13px;font-family:inherit;font-weight:600;font-size:15px;line-height:1.25;text-align:left;cursor:pointer;border:1px solid var(--line2);background:transparent;color:var(--txt);transition:background .15s}',
      '.shr-dug button:active{background:rgba(255,255,255,.07)}',
      '.shr-dug button.ana{background:rgba(255,255,255,.95);color:#0b1130;border-color:transparent;font-weight:700}',
      '.shr-dug button::after{content:"›";font-size:20px;line-height:1;opacity:.6}',
      '@media (prefers-reduced-motion:reduce){.shr-seg button,.shr-h path,.shr-dug button{transition:none}}',
      '.shr-not{font-size:13.5px;color:var(--mut);margin:12px 2px 0;line-height:1.45}'
    ].join('');
    document.head.appendChild(s);
  }

  function getir(zorla) {
    var d = Dx();
    if (!zorla && d && Array.isArray(d.harita) && d.harita.length && Date.now() - S.t < 300000) return Promise.resolve(d.harita);
    if (S.bekleyen) return S.bekleyen;
    if (typeof API === 'undefined' || !API || typeof API.rpc !== 'function') return Promise.resolve(null);
    S.bekleyen = Promise.resolve(API.rpc('harita')).then(function (h) {
      S.bekleyen = null; S.t = Date.now();
      if (Array.isArray(h) && d) d.harita = h;
      return h;
    }, function (e) { S.bekleyen = null; throw e; });
    return S.bekleyen;
  }

  function boya(liste) {
    var m = mod(), maxO = Math.max.apply(null, [1].concat(liste.map(function (x) { return x.oyuncu || 0; })));
    var gl = liste.map(function (x) { return +x.gelisim || 0; }), gMin = Math.min.apply(null, gl), gMax = Math.max.apply(null, gl);
    return function (v) {
      if (!v) return { f: '#1A2347', o: 1 };
      if (m === 'gelisim') return { f: '#32D74B', o: .12 + .86 * ((+v.gelisim || 0) - gMin) / Math.max(1, gMax - gMin) };
      if (m === 'belediye') return v.bel ? { f: renkOk(v.bel.parti ? v.bel.parti.renk : '#888'), o: .92 } : { f: '#2a2a33', o: 1 };
      if (m === 'vekil') {
        var n = (v.vekil || []).reduce(function (t, x) { return t + (+x.n || 0); }, 0);
        return (v.vekil || []).length ? { f: renkOk(v.vekil[0].renk), o: .35 + .6 * Math.min(1, n / Math.max(1, v.mv || 1)) } : { f: '#2a2a33', o: 1 };
      }
      return v.oyuncu ? { f: '#FF453A', o: .15 + .85 * Math.sqrt(v.oyuncu / maxO) } : { f: '#2a2a33', o: 1 };
    };
  }

  function lejant(liste) {
    var m = mod();
    if (m === 'gelisim') return '<span>Yeşil ne kadar koyuysa il o kadar gelişmiş.</span>';
    if (m === 'oyuncu') return '<span>Renk ne kadar koyuysa o ilde o kadar çok oyuncu var.</span>';
    var p = {};
    liste.forEach(function (v) {
      if (m === 'belediye' && v.bel && v.bel.parti) p[v.bel.parti.kisa] = { r: renkOk(v.bel.parti.renk), n: (p[v.bel.parti.kisa] ? p[v.bel.parti.kisa].n : 0) + 1 };
      if (m === 'vekil' && v.vekil && v.vekil[0]) p[v.vekil[0].kisa] = { r: renkOk(v.vekil[0].renk), n: (p[v.vekil[0].kisa] ? p[v.vekil[0].kisa].n : 0) + 1 };
    });
    return Object.keys(p).sort(function (a, b) { return p[b].n - p[a].n; }).map(function (k) {
      return '<span><i style="background:' + p[k].r + '"></i>' + esc(k) + ' <b>' + p[k].n + '</b></span>';
    }).join('') + '<span><i style="background:#2a2a33"></i>' + (m === 'belediye' ? 'Başkan yok' : 'Vekil yok') + '</span>';
  }

  function ilKart(v, gMax) {
    if (!v) return '';
    var ben = +v.id === benimIl(), bp = v.bel && v.bel.parti;
    var vk = (v.vekil || []).filter(function (x) { return +x.n > 0; }), dolu = vk.reduce(function (t, x) { return t + (+x.n || 0); }, 0), mv = Math.max(+v.mv || 0, dolu, 1);
    var bar = vk.map(function (x) { return '<u style="flex:' + (+x.n) + ';background:' + renkOk(x.renk) + '"></u>'; }).join('') + (mv > dolu ? '<u style="flex:' + (mv - dolu) + ';background:transparent"></u>' : '');
    var g = +v.gelisim || 0;
    return '<div class="shr-il"><div class="shr-il-bas"><b>' + esc(v.ad) + '</b>' + (ben ? '<span class="shr-ben">SENİN İLİN</span>' : '') + '</div><div class="shr-kutu">' +
      '<div class="shr-kt gen"><small>Belediye başkanı</small><strong>' + (v.bel ? esc(v.bel.kad) + '<span class="shr-cip"><i class="shr-nok" style="background:' + renkOk(bp ? bp.renk : '#888') + '"></i>' + esc(bp ? bp.kisa : 'Bağımsız') + '</span>' : 'Başkan yok') + '</strong></div>' +
      '<div class="shr-kt gen"><small>Milletvekilleri · ' + sayi(v.mv) + ' sandalye</small>' + (vk.length ? '<div class="shr-bar" aria-hidden="true">' + bar + '</div><div class="shr-vl">' + vk.map(function (x) { return '<span><i class="shr-nok" style="background:' + renkOk(x.renk) + '"></i>' + esc(x.kisa || 'Bağımsız') + ' <b>' + sayi(x.n) + '</b></span>'; }).join('') + '</div>' : '<span class="alt">Seçilmiş vekil yok</span>') + '</div>' +
      '<div class="shr-kt"><small>Gelişmişlik</small><strong class="buyuk">' + g.toLocaleString('tr-TR', { maximumFractionDigits: 0 }) + '</strong><div class="shr-ince"><u style="width:' + Math.max(4, Math.min(100, 100 * g / Math.max(1, gMax || 100))).toFixed(0) + '%"></u></div></div>' +
      '<div class="shr-kt"><small>Oyuncu</small><strong class="buyuk">' + sayi(v.oyuncu) + '</strong>' + (v.oyuncu < v.mv ? '<span class="alt" style="color:var(--good)">Fırsat ili</span>' : '<span class="alt">kayıtlı</span>') + '</div></div>' +
      '<div class="shr-dug"><button type="button" class="ana" data-shr-detay="' + (+v.id) + '">' + esc(v.ad) + ' ilinin tüm ayrıntıları</button></div></div>';
  }

  function ciz(el, liste) {
    var H = window.VERI && VERI.harita;
    if (!H || !Array.isArray(liste) || !liste.length) { el.innerHTML = ''; return; }
    var veri = {}; liste.forEach(function (x) { veri[x.id] = x; });
    if (!S.secili || !veri[S.secili]) S.secili = veri[benimIl()] ? benimIl() : null;
    var r = boya(liste), m = mod(), yol = '', ust = '';
    Object.keys(H.il).forEach(function (id) {
      var c = r(veri[id]), sec = +id === +S.secili;
      var p = '<path data-shr-il="' + (+id) + '"' + (sec ? ' class="sec"' : '') + ' d="' + H.il[id].d + '" fill="' + esc(c.f) + '" fill-opacity="' + c.o.toFixed(2) + '"><title>' + esc(veri[id] ? veri[id].ad : '') + '</title></path>';
      if (sec) ust += p; else yol += p;   // seçili il en üstte: kenarlığı kesilmesin
    });
    var top = liste.reduce(function (t, x) { return t + (+x.oyuncu || 0); }, 0);
    el.innerHTML = '<section class="shr"><div class="shr-bas"><h3>Türkiye haritası</h3><span>81 il · ' + sayi(top) + ' oyuncu</span></div>' +
      '<div class="shr-seg" role="tablist">' + [['belediye', 'Belediye'], ['vekil', 'Vekil'], ['gelisim', 'Gelişmişlik'], ['oyuncu', 'Oyuncu']].map(function (k) {
        return '<button type="button" role="tab" aria-selected="' + (m === k[0]) + '" class="' + (m === k[0] ? 'on' : '') + '" data-shr-mod="' + k[0] + '">' + k[1] + '</button>';
      }).join('') + '</div>' +
      '<div class="shr-h"><svg viewBox="0 0 ' + H.w + ' ' + H.h + '" role="img" aria-label="Türkiye haritası, illere dokun"><g stroke="#0b0b0f" stroke-width="1.2">' + yol + ust + '</g></svg></div>' +
      '<div class="shr-lej">' + lejant(liste) + '</div>' +
      (S.secili ? ilKart(veri[S.secili], Math.max.apply(null, liste.map(function (x) { return +x.gelisim || 0; }))) : '<p class="shr-not">Bir ile dokun: belediye başkanı, vekiller, gelişmişlik ve oyuncu sayısı burada açılır.</p>') +
      '<div class="shr-dug"><button type="button" data-shr-liste="1">81 il listesi ve oyuncu arama</button></div></section>';
  }

  function bagla(el) {
    if (el._shrBagli) return; el._shrBagli = true;
    el.addEventListener('click', function (ev) {
      var t = ev.target;
      var md = t.closest && t.closest('[data-shr-mod]');
      if (md) { var d = Dx(); if (d) d.haritaMod = md.getAttribute('data-shr-mod'); yenile(el); return; }
      var il = t.closest && t.closest('[data-shr-il]');
      if (il) { S.secili = +il.getAttribute('data-shr-il'); yenile(el); return; }
      var dt = t.closest && t.closest('[data-shr-detay]');
      if (dt) { if (typeof ilDetay === 'function') ilDetay(+dt.getAttribute('data-shr-detay')); return; }
      var ls = t.closest && t.closest('[data-shr-liste]');
      if (ls) { if (typeof sekmeAc === 'function') sekmeAc('harita'); }
    });
  }
  function yenile(el) { var d = Dx(); if (d && Array.isArray(d.harita)) try { ciz(el, d.harita); } catch (_) {} }

  window.secimHaritasi = function (el) {
    if (!el) return;
    stil(); bagla(el);
    var d = Dx();
    if (d && Array.isArray(d.harita) && d.harita.length) yenile(el);
    getir(false).then(function (h) { if (el.isConnected && Array.isArray(h)) ciz(el, h); }, function () { if (!el.innerHTML) el.innerHTML = ''; });
  };
})();
