/* =====================================================================
   22.12.2026 · ŞİRKET MASASI
   Arka uç: sql/zz_20261222_sirket_masasi.sql (sirket_masasi, sirket_kapat_onizle, sirket_toplu).
   İstek (Ercan): "Şirket sahipleri bir ya da birden çok şirketini çok basit, sade, şık, en anlamayanın bile
   neyin nerede olduğunu anladığı, neyi nasıl yapacağını yönlendiren tek menüden yönetsin; her şeye hâkim
   olsun, gerekirse toplu karar alsın. Borçsuz kredi kartını, şirketini, dükkânını/şubesini kapatabilsin;
   yatırım araçlarını satabilsin."
   - sirketMasasiAc(): özet + 4 bölüm (Şirketler · Şube/Dükkân · Yatırım · Kartlar) + "Sıradaki işlerin".
   - smzSirketAc(id): tek şirket — durum, "Şimdi ne yapmalıyım?", hızlı işlemler, tüm bölümler, şirketi kapat.
   - smzTopluAc(): birden çok şirkette tek onay (kâr payı çek / para koy / zarardaki şubeleri kapat).
   - smzKapatAc(id): 3 adım — kontrol › hesap › onay. Kapatma genel kurul tasfiyesidir (para hesabı aynı).
   Eski ekranlar (sirketTekSirketEkrani sekmeleri, Mobil Şube, Kasam, Yatırım Tesisleri) yerinde durur;
   Masa onlara götürür. Sunucu işlevi yoksa eski "Şirketlerim" listesi açılır.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_SIRKET_MASASI) return;
  window.SO_SIRKET_MASASI = true;

  var S = { veri: null, veriT: 0, seg: 'sirket', yok: false, kart: null, yat: null, tesis: null, ekT: {}, toplu: null };
  var eskiListe = window.sirketlerimMerkezi, eskiMenuSirket = window.soMenuSirket;
  var OLGUN_GUN = 21;

  /* ---------------------------------------------------------------- yardımcılar */
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (e) { return m; } }
  function n(x) { var v = Number(x); return isFinite(v) ? v : 0; }
  function tl(x) { return x == null ? '—' : Math.round(n(x)).toLocaleString('tr-TR') + ' ₺'; }
  function isaretli(x) { if (x == null) return '—'; var v = Math.round(n(x)); return (v > 0 ? '+' : v < 0 ? '−' : '') + Math.abs(v).toLocaleString('tr-TR') + ' ₺'; }
  function renk(x) { return x == null ? '' : n(x) > 0 ? ' yesil' : n(x) < 0 ? ' kirmizi' : ''; }
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function ac(fn) { if (typeof ekranAc === 'function') ekranAc(fn); else fn(); }
  function git(ad) { var a = [].slice.call(arguments, 1), f = g(ad); if (!f) return tst('Bu bölüm şu an açılamadı.', true); ac(function () { return f.apply(null, a); }); }
  function gun(t) { return t ? (Date.now() - new Date(t).getTime()) / 864e5 : 999; }
  function tarih(t) { try { return new Date(t).toLocaleString('tr-TR', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' }); } catch (e) { return ''; } }
  function kap() { return document.getElementById('smzKap'); }
  function modalGovde(m) { return m && m.querySelector('.modal'); }
  function sirket(id) { return ((S.veri && S.veri.sirketler) || []).filter(function (x) { return n(x.id) === n(id); })[0] || null; }
  function sunucuYok(err) { var m = String((err && (err.code || '')) + ' ' + ((err && err.message) || err)); return /PGRST202|Could not find the function|does not exist|schema cache/i.test(m); }

  var DURUM = {
    karda: ['Kârda', 'yesil'], basabas: ['Başa baş', 'gri'], zararda: ['Zararda', 'kirmizi'], stok: ['Stok yok', 'sari'],
    konkordato: ['Konkordatoda', 'kirmizi'], belirsiz: ['Faal', 'gri']
  };

  function stil() {
    if (document.getElementById('smzStil')) return;
    var s = document.createElement('style'); s.id = 'smzStil';
    s.textContent = [
      '.smz{display:flex;flex-direction:column;gap:14px;padding-bottom:18px}',
      '.smz-ozet{border-radius:20px;padding:16px;background:linear-gradient(140deg,#1b2a5c 0%,#151e3d 70%);border:1px solid var(--line2,rgba(164,184,255,.19))}',
      '.smz-ozet>small{display:block;font-size:13px;font-weight:700;color:var(--txt2,#c9d1e6);margin-bottom:10px}',
      '.smz-uc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}.smz-uc span{display:block;font-size:12px;color:var(--txt2,#c9d1e6);line-height:1.3}.smz-uc b{display:block;font-size:17px;font-weight:850;margin-top:3px;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}',
      '.smz .yesil{color:#6ee7a0}.smz .kirmizi{color:#fb8a9a}.smz .sari{color:#fbcf5e}.smz .gri{color:var(--txt2,#c9d1e6)}',
      '.smz-seg{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:5px;padding:5px;border-radius:16px;background:var(--panel,#151e3d)}',
      '.smz-seg button{min-height:46px;border:0;border-radius:12px;background:transparent;color:var(--txt2,#c9d1e6);font:inherit;font-size:13px;font-weight:800;line-height:1.15;padding:4px 2px;cursor:pointer;overflow-wrap:anywhere}',
      '.smz-seg button.aktif{background:var(--ink,#7b61ff);color:#fff}',
      '.smz-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:2px 2px -4px}.smz-bas h3{font-size:16px;font-weight:850;margin:0}.smz-bas small{font-size:13px;color:var(--txt2,#c9d1e6)}',
      '.smz-is{display:flex;align-items:center;gap:10px;padding:11px 12px;border-radius:16px;background:var(--panel2,#1d2850)}',
      '.smz-is i{width:10px;height:10px;border-radius:50%;flex:none;background:#8ea8ff}.smz-is i.kirmizi{background:#fb7185}.smz-is i.sari{background:#fbbf24}.smz-is i.yesil{background:#4ade80}',
      '.smz-is>span{flex:1;min-width:0}.smz-is b{display:block;font-size:14.5px;line-height:1.3;overflow-wrap:anywhere}.smz-is small{display:block;font-size:13px;line-height:1.4;color:var(--txt2,#c9d1e6);margin-top:2px;overflow-wrap:anywhere}',
      '.smz-b{display:flex;align-items:center;justify-content:center;width:100%;box-sizing:border-box;min-height:48px;padding:10px 14px;border-radius:14px;border:0;background:var(--ink,#7b61ff);color:#fff;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;text-align:center;cursor:pointer;overflow-wrap:anywhere}',
      '.smz-b:active{transform:scale(.985)}.smz-b[disabled]{opacity:.5}',
      '.smz-b.kc{width:auto;flex:none;min-height:44px;padding:0 13px;font-size:13.5px;border-radius:12px}',
      '.smz-b.iki{background:transparent;color:var(--txt,#eef1f8);border:1px solid var(--line2,rgba(164,184,255,.3))}',
      '.smz-b.kir{background:transparent;color:#fda4b4;border:1px solid rgba(251,113,133,.55)}.smz-b.kirdolu{background:#e11d48;color:#fff}',
      '.smz-b.cizgi{background:transparent;color:#d9d1ff;border:1px dashed rgba(164,184,255,.45)}',
      '.smz-k{display:block;width:100%;box-sizing:border-box;text-align:left;padding:14px;border-radius:18px;background:var(--panel,#151e3d);border:1px solid var(--line2,rgba(164,184,255,.19));color:var(--txt,#eef1f8);font:inherit}',
      'button.smz-k{cursor:pointer}',
      '.smz-ku{display:flex;align-items:flex-start;gap:8px}.smz-ku b{flex:1;min-width:0;font-size:17px;font-weight:850;line-height:1.25;overflow-wrap:anywhere}',
      '.smz-rz{flex:none;font-size:12px;font-weight:800;padding:5px 9px;border-radius:999px;border:1px solid currentColor;background:rgba(255,255,255,.06);white-space:nowrap}',
      '.smz-alt{display:block;font-size:13px;line-height:1.45;color:var(--txt2,#c9d1e6);margin-top:5px;overflow-wrap:anywhere}',
      '.smz-iki{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}.smz-iki span{display:block;font-size:12px;color:var(--txt2,#c9d1e6)}.smz-iki b{display:block;font-size:16px;font-weight:850;margin-top:2px;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}',
      '.smz-sat{display:flex;align-items:flex-start;gap:10px}.smz-sat>span:first-child{flex:1;min-width:0}.smz-sat>span:first-child b{display:block;font-size:16px;font-weight:850;line-height:1.3;overflow-wrap:anywhere}',
      '.smz-sat>span:last-child{flex:none;text-align:right;max-width:46%}.smz-sat>span:last-child b{display:block;font-size:16px;font-weight:850;font-variant-numeric:tabular-nums;overflow-wrap:anywhere}.smz-sat>span:last-child small{display:block;font-size:12px;font-weight:700;margin-top:3px}',
      '.smz-uy{font-size:13.5px;line-height:1.45;padding:10px 12px;border-radius:12px;background:rgba(251,191,36,.13);color:#fcd98a;margin-top:10px;overflow-wrap:anywhere}',
      '.smz-k .smz-b{margin-top:10px}',
      '.smz-not{font-size:13.5px;line-height:1.5;color:var(--txt2,#c9d1e6);margin:0 2px;overflow-wrap:anywhere}',
      '.smz-bos{padding:16px 14px;border-radius:14px;border:1px dashed var(--line2,rgba(164,184,255,.3));color:var(--txt2,#c9d1e6);font-size:14.5px;line-height:1.5;text-align:center}',
      '.smz-oneri{padding:14px;border-radius:18px;background:var(--inkbg,rgba(123,97,255,.16));border:1px solid var(--ink,#7b61ff)}.smz-oneri small{display:block;font-size:13px;font-weight:800;color:#d9d1ff}.smz-oneri p{font-size:15px;font-weight:600;line-height:1.45;margin:8px 0 0;overflow-wrap:anywhere}.smz-oneri .smz-b{margin-top:10px}',
      '.smz-hiz{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}',
      '.smz-hiz button{min-height:74px;padding:9px 5px;border-radius:16px;border:1px solid var(--line2,rgba(164,184,255,.19));background:var(--panel2,#1d2850);color:var(--txt,#eef1f8);font:inherit;cursor:pointer;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;text-align:center}',
      '.smz-hiz b{font-size:14px;font-weight:850;line-height:1.2;overflow-wrap:anywhere}.smz-hiz small{font-size:12px;color:var(--txt2,#c9d1e6);line-height:1.2}',
      '.smz-liste{border-radius:18px;background:var(--panel,#151e3d);border:1px solid var(--line2,rgba(164,184,255,.19));overflow:hidden}',
      '.smz-liste button{display:flex;align-items:center;gap:10px;width:100%;box-sizing:border-box;min-height:58px;padding:9px 14px;border:0;border-bottom:1px solid var(--line,rgba(164,184,255,.1));background:transparent;color:var(--txt,#eef1f8);font:inherit;text-align:left;cursor:pointer}',
      '.smz-liste button:last-child{border-bottom:0}.smz-liste span{flex:1;min-width:0}.smz-liste b{display:block;font-size:15px;font-weight:800;line-height:1.3;overflow-wrap:anywhere}.smz-liste small{display:block;font-size:13px;color:var(--txt2,#c9d1e6);margin-top:2px;line-height:1.35;overflow-wrap:anywhere}.smz-liste em{font-style:normal;color:var(--ink2,#a895ff);font-size:20px;flex:none}',
      '.smz-sec{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:52px;padding:8px 14px;border-radius:14px;background:var(--panel,#151e3d);border:1px solid var(--line2,rgba(164,184,255,.19));color:var(--txt,#eef1f8);font:inherit;text-align:left;cursor:pointer}',
      '.smz-sec.on{background:var(--inkbg,rgba(123,97,255,.16));border-color:var(--ink,#7b61ff)}.smz-sec>i{width:22px;height:22px;border-radius:7px;flex:none;border:2px solid rgba(164,184,255,.45);box-sizing:border-box;display:flex;align-items:center;justify-content:center;font-style:normal;font-size:14px;font-weight:900;color:#fff}',
      '.smz-sec.on>i{background:var(--ink,#7b61ff);border-color:var(--ink,#7b61ff)}.smz-sec>i.yuv{border-radius:50%}.smz-sec>span{flex:1;min-width:0}.smz-sec b{display:block;font-size:15px;font-weight:800;line-height:1.3;overflow-wrap:anywhere}.smz-sec small{display:block;font-size:13px;color:var(--txt2,#c9d1e6);margin-top:2px;line-height:1.35;overflow-wrap:anywhere}',
      '.smz-grup{display:flex;flex-direction:column;gap:8px}',
      '.smz-f label{display:block;font-size:15px;font-weight:700;margin:0 0 6px}.smz-f input{display:block;width:100%;min-width:0;box-sizing:border-box;padding:13px 14px;border-radius:12px;background:var(--bg,#0e1530);border:1px solid var(--line2,rgba(164,184,255,.3));color:var(--txt,#eef1f8);font:inherit;font-size:16px;outline:none;color-scheme:dark}.smz-f input::placeholder{color:rgba(190,200,235,.55)}',
      '.smz-son{display:flex;gap:10px;align-items:flex-start;font-size:14px;line-height:1.45;padding:9px 0;border-top:1px solid var(--line,rgba(164,184,255,.1))}.smz-son:first-child{border-top:0;padding-top:0}.smz-son span{flex:1;min-width:0;overflow-wrap:anywhere}.smz-son b{display:block;font-size:14.5px}.smz-son em{font-style:normal;flex:none;font-size:12px;font-weight:800;padding:4px 8px;border-radius:999px;background:rgba(255,255,255,.08)}',
      '.smz-adim{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;margin:12px 0}.smz-adim span{padding:8px 4px;border-radius:10px;font-size:13px;font-weight:800;text-align:center;background:var(--panel,#151e3d);color:var(--txt2,#c9d1e6)}.smz-adim span.on{background:var(--ink,#7b61ff);color:#fff}',
      '.smz-kv{display:flex;gap:10px;font-size:14.5px;line-height:1.4;padding:5px 0}.smz-kv span{flex:1;min-width:0;color:var(--txt2,#c9d1e6);overflow-wrap:anywhere}.smz-kv b{flex:none;font-variant-numeric:tabular-nums}.smz-kv.top{border-top:1px solid var(--line2,rgba(164,184,255,.19));margin-top:6px;padding-top:10px;font-size:16px}.smz-kv.top span{color:var(--txt,#eef1f8);font-weight:800}',
      '.smz-m h3{font-size:19px;font-weight:850;line-height:1.25;margin:0;overflow-wrap:anywhere}.smz-m p{font-size:14.5px;line-height:1.5;color:var(--txt2,#c9d1e6);margin:6px 0 0;overflow-wrap:anywhere}.smz-m .smz-b{margin-top:10px}',
      '.smz-tehlike{padding:13px 14px;border-radius:14px;background:rgba(251,113,133,.12);border:1px solid rgba(251,113,133,.5);font-size:14.5px;line-height:1.55;overflow-wrap:anywhere}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- veri */
  function masaAl(zorla) {
    if (!zorla && S.veri && Date.now() - S.veriT < 20000) return Promise.resolve(S.veri);
    return rpc('sirket_masasi').then(function (d) { S.veri = d || {}; S.veriT = Date.now(); return S.veri; });
  }
  function ekAl(ad, fn, zorla) {
    if (!zorla && S[ad] && Date.now() - (S.ekT[ad] || 0) < 30000) return Promise.resolve(S[ad]);
    return fn().then(function (d) { S[ad] = d || {}; S.ekT[ad] = Date.now(); return S[ad]; });
  }

  /* ---------------------------------------------------------------- "sıradaki işler" */
  function isler(liste, onergeler) {
    var out = [];
    (liste || []).forEach(function (s) {
      var id = n(s.id), yetkili = !!s.yonetici || n(s.pay) >= 50;
      if (s.durum === 'konkordato') out.push({ o: 0, r: 'kirmizi', ad: s.ad, alt: 'Kasa ekside (konkordato). ' + (s.konkordato_bitis ? tarih(s.konkordato_bitis) + ' tarihine kadar' : 'Süre dolmadan') + ' kasayı artıya çıkar, yoksa iflas eder.', d: 'Para koy', f: 'smzBolum(' + id + ',\'para\')' });
      if (s.durum === 'stok' && yetkili) out.push({ o: 1, r: 'sari', ad: s.ad, alt: 'Satacak mal kalmadı; satış duruyor.', d: 'Mal al', f: 'smzBolum(' + id + ',\'faaliyet\')' });
      if (s.durum === 'zararda') out.push({ o: 2, r: 'kirmizi', ad: s.ad, alt: 'Haftada yaklaşık ' + tl(-n(s.haftalik_net)) + ' zarar ediyor.', d: 'Ne yapmalı?', f: 'smzSirketAc(' + id + ')' });
      var zs = (s.subeler || []).filter(function (b) { return b.net != null && n(b.net) < 0 && gun(b.acilis) >= OLGUN_GUN; });
      if (zs.length && s.yonetici) out.push({ o: 3, r: 'sari', ad: s.ad, alt: zs.length === 1 ? zs[0].il + ' şubesi zarar ediyor.' : zs.length + ' şube zarar ediyor (' + zs.slice(0, 3).map(function (b) { return b.il; }).join(', ') + (zs.length > 3 ? '…' : '') + ').', d: 'Şubeler', f: 'smzSegAc(\'sube\')' });
      if (n(s.gunluk_hak) >= 10000) out.push({ o: 5, r: 'yesil', ad: s.ad, alt: tl(s.gunluk_hak) + ' günlük kâr payın kasada seni bekliyor.', d: 'Kâr çek', f: 'smzKarCek(' + id + ')' });
      else if (n(s.pay) >= 50 && n(s.dagitilabilir) >= 10000) out.push({ o: 5, r: 'yesil', ad: s.ad, alt: tl(s.dagitilabilir) + ' dağıtılabilir kâr kasada bekliyor.', d: 'Kâr çek', f: 'smzKarCek(' + id + ')' });
    });
    (onergeler || []).forEach(function (o) {
      out.push({ o: 4, r: '', ad: o.sirket, alt: 'Oyunu bekleyen önerge: ' + o.baslik, d: 'Oy ver', f: 'smzKarne(' + n(o.sirket_id) + ')' });
    });
    out.sort(function (a, b) { return a.o - b.o; });
    return out;
  }
  function isSatir(i) {
    return '<div class="smz-is"><i class="' + i.r + '"></i><span><b>' + esc(i.ad) + '</b><small>' + esc(i.alt) + '</small></span>' +
      '<button type="button" class="smz-b kc" onclick="' + i.f + '">' + esc(i.d) + '</button></div>';
  }

  /* ---------------------------------------------------------------- MASA */
  function ciz() {
    var k = kap(); if (!k) return;
    var d = S.veri || {}, l = d.sirketler || [], hak = d.hak || {}, dk = d.dukkanlar || [];
    var kasaTop = 0, kasaVar = false, gunTop = 0, gunVar = false, subeSay = 0;
    l.forEach(function (s) { if (s.kasa != null) { kasaTop += n(s.kasa); kasaVar = true; } if (s.gunluk_net != null) { gunTop += n(s.gunluk_net) * n(s.pay) / 100; gunVar = true; } /* 27.12.2026: yalnız oyuncunun payı */ subeSay += (s.subeler || []).length; });
    var h = '<div class="smz">';
    h += '<div class="smz-ozet"><small>Bütün işlerim, tek bakışta</small><div class="smz-uc">' +
      '<div><span>Toplam kasa</span><b>' + (kasaVar ? tl(kasaTop) : '—') + '</b></div>' +
      '<div><span>Payına düşen günlük net</span><b class="' + renk(gunVar ? gunTop : null).trim() + '">' + (gunVar ? isaretli(gunTop) : '—') + '</b></div>' +
      '<div><span>Şirket hakkı</span><b>' + n(hak.kullanilan) + ' / ' + n(hak.hak) + '</b></div></div></div>';
    var segler = [['sirket', 'Şirketler', l.length], ['sube', 'Şube / Dükkân', subeSay + dk.length], ['yatirim', 'Yatırım', null], ['kart', 'Kartlar', null]];
    h += '<div class="smz-seg" role="tablist">' + segler.map(function (x) {
      return '<button type="button" role="tab" aria-selected="' + (S.seg === x[0]) + '" class="' + (S.seg === x[0] ? 'aktif' : '') + '" onclick="smzSegAc(\'' + x[0] + '\')">' + x[1] + (x[2] ? ' · ' + x[2] : '') + '</button>';
    }).join('') + '</div>';
    h += '<div id="smzGovde" class="smz" style="padding-bottom:0"></div></div>';
    k.innerHTML = h;
    segCiz();
  }
  function segCiz() {
    var gv = document.getElementById('smzGovde'); if (!gv) return;
    if (S.seg === 'sube') return subeCiz(gv);
    if (S.seg === 'yatirim') return yatirimCiz(gv);
    if (S.seg === 'kart') return kartCiz(gv);
    sirketlerCiz(gv);
  }

  function sirketKart(s) {
    var dr = DURUM[s.durum] || DURUM.belirsiz, sb = (s.subeler || []).length;
    return '<button type="button" class="smz-k" onclick="smzSirketAc(' + n(s.id) + ')">' +
      '<span class="smz-ku"><b>' + esc(s.ad) + '</b><span class="smz-rz ' + dr[1] + '">' + dr[0] + '</span></span>' +
      '<span class="smz-alt">' + esc(s.sektor_ad || s.sektor) + (s.il ? ' · ' + esc(s.il) : '') + (sb ? ' · ' + sb + ' şube' : '') + (n(s.pay) < 100 ? ' · payın %' + n(s.pay).toLocaleString('tr-TR') : '') + '</span>' +
      '<span class="smz-iki"><span><span>Kasa</span><b>' + tl(s.kasa) + '</b></span>' +
      '<span><span>Günlük tahmini net</span><b class="' + renk(s.gunluk_net).trim() + '">' + isaretli(s.gunluk_net) + '</b></span></span></button>';
  }
  function sirketlerCiz(gv) {
    var d = S.veri || {}, l = d.sirketler || [], hak = d.hak || {}, is = isler(l, d.onergeler), h = '';
    if (is.length) h += '<div class="smz-bas"><h3>Sıradaki işlerin</h3><small>' + is.length + ' iş</small></div><div class="smz-grup">' + is.slice(0, 6).map(isSatir).join('') + '</div>';
    else if (l.length) h += '<div class="smz-is"><i class="yesil"></i><span><b>Bekleyen iş yok</b><small>Şirketlerinde acil bir durum görünmüyor.</small></span></div>';
    h += '<div class="smz-bas"><h3>Şirketlerim</h3>' + (l.length > 1 ? '<small>Dokun, yönet</small>' : '') + '</div>';
    if (l.length) h += '<div class="smz-grup">' + l.map(sirketKart).join('') + '</div>';
    else h += '<div class="smz-bos">Henüz şirketin yok. Aşağıdaki düğmeyle ilk şirketini kurabilirsin; oyun seni adım adım yönlendirir.</div>';
    if (l.length > 1) h += '<button type="button" class="smz-b" onclick="smzTopluAc()">Toplu işlem: hepsine birden</button>';
    var dolu = n(hak.hak) > 0 && n(hak.kullanilan) >= n(hak.hak);
    h += '<button type="button" class="smz-b cizgi" onclick="smzYeniSirket()">+ Yeni şirket kur</button>';
    if (dolu) h += '<p class="smz-not">Şirket hakkın dolu (' + n(hak.kullanilan) + '/' + n(hak.hak) + ').' + (hak.sonraki_ad ? ' “' + esc(hak.sonraki_ad) + '” rütbesinde ' + n(hak.sonraki_hak) + ' şirket hakkın olur.' : '') + ' Yer açmak için bir şirketi kapatabilir ya da devredebilirsin.</p>';
    h += '<div class="smz-bas"><h3>Diğer</h3></div><div class="smz-liste">' +
      satirLink('Ortaklık ve davetler', 'Birlikte şirket kur, hisse devret, gelen teklifler', 'smzGit(\'ortaklikEkrani\')') +
      (g('soSirketGelirRaporlari') ? satirLink('Gelir raporları', 'Şirketlerinin kâr ve zarar dökümü', 'soSirketGelirRaporlari()') : '') +
      (g('sirketAlimSatimEkrani') ? satirLink('Şirket alım-satım pazarı', 'Satılık şirketler, şirketini satışa çıkar', 'sirketAlimSatimEkrani()') : '') +
      (g('belediyeHizmetIhaleEkrani') ? satirLink('Belediye hizmet ihaleleri', 'Şirketinle belediye işlerine teklif ver', 'smzGit(\'belediyeHizmetIhaleEkrani\')') : '') +
      (g('istihdamEkrani') ? satirLink('İş ilanları ve çalışanlar', 'İlan ver, başvuruları değerlendir, maaş öde', 'smzGit(\'istihdamEkrani\')') : '') +
      '</div>';
    gv.innerHTML = h;
  }
  function satirLink(ad, alt, f) { return '<button type="button" onclick="' + f + '"><span><b>' + esc(ad) + '</b><small>' + esc(alt) + '</small></span><em aria-hidden="true">›</em></button>'; }

  /* ---------------------------------------------------------------- ŞUBE / DÜKKÂN */
  function subeCiz(gv) {
    var d = S.veri || {}, l = d.sirketler || [], dk = d.dukkanlar || [], h = '', say = 0;
    h += '<p class="smz-not">Şirketlerinin şubeleri ve kendi adına açtığın dükkânlar burada. Kapatmadan önce eline geçecek para gösterilir; onay vermeden hiçbir şey kapanmaz.</p>';
    l.forEach(function (s) {
      (s.subeler || []).forEach(function (b) {
        say++;
        var yeni = gun(b.acilis) < OLGUN_GUN, zarar = b.net != null && n(b.net) < 0;
        h += '<div class="smz-k"><div class="smz-sat"><span><b>' + esc(b.il) + ' şubesi</b><span class="smz-alt">' + esc(s.ad) + '</span></span>' +
          '<span><b class="' + renk(b.net).trim() + '">' + isaretli(b.net) + '</b><small class="gri">haftalık tahmini katkı</small></span></div>' +
          (yeni ? '<div class="smz-uy">Bu şube ' + Math.max(1, Math.ceil(OLGUN_GUN - gun(b.acilis))) + ' gün daha kuruluş döneminde; verimi her gün artıyor. Şimdi zararda görünmesi normal.</div>' :
            zarar ? '<div class="smz-uy">Bu şube kuruluş dönemini bitirdi ama hâlâ zarar ediyor.</div>' : '') +
          (s.yonetici ? '<button type="button" class="smz-b ' + (zarar && !yeni ? '' : 'iki') + '" onclick="smzSubeKapat(' + n(s.id) + ',' + n(b.id) + ')">Şubeyi kapat</button>' : '<p class="smz-not" style="margin-top:8px">Şubeyi yalnız şirketin yöneticisi kapatabilir.</p>') +
          '</div>';
      });
    });
    dk.forEach(function (x) {
      say++;
      h += '<div class="smz-k"><div class="smz-sat"><span><b>' + esc(x.ad || (x.tur === 'doviz' ? 'Döviz bürosu' : 'Kuyumcu')) + '</b><span class="smz-alt">' + (x.tur === 'doviz' ? 'Döviz bürosu' : x.tur === 'kuyumcu' ? 'Kuyumcu' : esc(x.tur)) + (x.il ? ' · ' + esc(x.il) : '') + ' · kendi adına</span></span>' +
        '<span><b>' + tl(x.kasa) + '</b><small class="gri">dükkân kasası</small></span></div>' +
        (g('meslekOfisEkrani') ? '<button type="button" class="smz-b iki" onclick="smzGit(\'meslekOfisEkrani\')">Dükkâna git</button>' : '') +
        '<button type="button" class="smz-b iki" onclick="smzDukkanKapat(' + n(x.id) + ')">Dükkânı kapat</button></div>';
    });
    if (!say) h += '<div class="smz-bos">Şuben ya da dükkânın yok. Şube açmak için bir şirketine gir, “Şubeler”e dokun.</div>';
    gv.innerHTML = h;
  }
  window.smzSubeKapat = function (sid, bid) {
    rpc('sirket_sube_kapat', { p_sirket: n(sid), p_sube: n(bid), p_onay: false }).then(function (d) {
      var metin = esc(d.il) + ' şubesi kapanacak.<br><br>' +
        'Kira depozitosu iadesi: <b>' + tl(d.depozito_iade) + '</b><br>Donanım ikinci el satışı (%50): <b>' + tl(d.donanim_satis) + '</b><br>' +
        'Personel tazminatı (1 haftalık maaş): <b>−' + tl(d.personel_tazminati) + '</b><br>Şirket kasasına net: <b>' + tl(d.net) + '</b>' +
        (d.haftalik_katki != null ? '<br><br>Bu şubenin şu anki haftalık katkısı: ' + isaretli(d.haftalik_katki) + '.' + (n(d.haftalik_katki) > 0 ? ' Kapanınca bu gelir de biter.' : '') : '') +
        (n(d.kredi_kalan) > 0 ? '<br><br><b>Dikkat:</b> Bu şube için çekilen kredinin ' + tl(d.kredi_kalan) + ' borcu kapanmaz; taksitler şirket kasasından ödenmeye devam eder.' : '') +
        '<br><br>Bu işlem geri alınmaz; aynı ilde yeniden şube açmak tam açılış bedelini ister.';
      return onayla('Şubeyi kapat', metin, 'Şubeyi kapat', true).then(function (e) {
        if (!e) return;
        return rpc('sirket_sube_kapat', { p_sirket: n(sid), p_sube: n(bid), p_onay: true }).then(function (r) {
          tst(r.il + ' şubesi kapatıldı. Kasaya net ' + tl(r.net) + '.'); return tazele();
        });
      });
    }).catch(function (err) { tst(hataYaz(err), true); });
  };
  window.smzDukkanKapat = function (id) {
    var x = ((S.veri && S.veri.dukkanlar) || []).filter(function (q) { return n(q.id) === n(id); })[0]; if (!x) return;
    onayla('Dükkânı kapat', 'Dükkân kapanır ve yeniden açılmaz. Kasadaki <b>' + tl(x.kasa) + '</b> ile stoktaki altın ve döviz (güncel kurun %99’u üzerinden bozdurulur) şahsi cüzdanına aktarılır. Bu işlem geri alınmaz.', 'Dükkânı kapat', true).then(function (e) {
      if (!e) return;
      return rpc('meslek_dukkan_kapat', { p_dukkan: n(id) }).then(function (r) {
        tst('Dükkân kapatıldı' + (r && r.toplam != null ? ' · cüzdanına ' + tl(r.toplam) + ' aktarıldı.' : '.')); return tazele();
      });
    }).catch(function (err) { tst(hataYaz(err), true); });
  };

  /* ---------------------------------------------------------------- YATIRIM */
  function yatirimCiz(gv) {
    gv.innerHTML = '<div class="yukleniyor">Yatırımların yükleniyor…</div>';
    var tesisAcik = false; try { tesisAcik = !!(g('yatirimTesisleriAcik') && window.yatirimTesisleriAcik()); } catch (e) {}
    Promise.all([
      ekAl('yat', function () { return rpc('yatirim_kasam'); }).catch(function () { return null; }),
      tesisAcik ? ekAl('tesis', function () { return rpc('tesis_durum'); }).catch(function () { return null; }) : Promise.resolve(null)
    ]).then(function (a) {
      if (S.seg !== 'yatirim' || !document.getElementById('smzGovde')) return;
      var y = a[0], t = a[1], v = (y && y.varliklar) || [], ts = (t && t.tesislerim) || [], h = '';
      h += '<p class="smz-not">Paranı bağladığın her şey tek listede. “Sat”a dokununca satış ekranı açılır; satmadan önce eline geçecek tutarı görürsün.</p>';
      if (y) h += '<div class="smz-ozet"><div class="smz-uc" style="grid-template-columns:repeat(2,minmax(0,1fr))"><div><span>Yatırımların değeri</span><b>' + tl(y.yatirim_degeri) + '</b></div><div><span>Nakit cüzdan</span><b>' + tl(y.nakit) + '</b></div></div></div>';
      v.forEach(function (x, i) {
        var birim = x.kaynak === 'sirket' ? '% pay' : x.sinif === 'altin' ? 'gram' : x.sinif === 'doviz' ? (x.kod || '') : 'adet';
        h += '<div class="smz-k"><div class="smz-sat"><span><b>' + esc(x.ad) + '</b><span class="smz-alt">' + n(x.miktar).toLocaleString('tr-TR', { maximumFractionDigits: 4 }) + ' ' + esc(birim) + '</span></span>' +
          '<span><b>' + tl(x.deger) + '</b>' + (x.kar != null ? '<small class="' + renk(x.kar).trim() + '">' + isaretli(x.kar) + (n(x.kar) >= 0 ? ' kârda' : ' zararda') + '</small>' : '') + '</span></div>' +
          '<button type="button" class="smz-b iki" onclick="smzVarlikSat(' + i + ')">' + (x.kaynak === 'sirket' && !x.islem_acik ? 'Payı incele / devret' : 'Sat') + '</button></div>';
      });
      ts.forEach(function (x) {
        h += '<div class="smz-k"><div class="smz-sat"><span><b>' + esc(x.ad) + '</b><span class="smz-alt">Yatırım tesisi' + (x.il ? ' · ' + esc(x.il) : '') + '</span></span>' +
          '<span><b class="yesil">~' + tl(x.gunluk) + '</b><small class="gri">günlük gelir</small></span></div>' +
          '<button type="button" class="smz-b iki" onclick="smzTesisSok(' + n(x.id) + ')">Sök ve devlete sat (' + tl(x.sokum) + ')</button></div>';
      });
      if (!v.length && !ts.length) h += '<div class="smz-bos">Henüz yatırımın yok. Aşağıdaki bölümlerden altın, döviz, hisse alabilir ya da tesis kurabilirsin.</div>';
      h += '<div class="smz-bas"><h3>Diğer yatırımlar</h3></div><div class="smz-liste">' +
        (g('mobilSubeEkrani') ? satirLink('Vadeli hesaplarım', 'Birikimini gör, vadeyi boz', 'smzGit(\'mobilSubeEkrani\',\'birikim\')') : '') +
        (g('belediyeTahvilEkrani') ? satirLink('Belediye tahvilleri', 'Aldığın tahviller ve vadeleri', 'smzGit(\'belediyeTahvilEkrani\')') : '') +
        (g('yatirimPazarEkrani') ? satirLink('Emlak ve mülklerim', 'Daire, dükkân, arsa: sat ya da ilana koy', 'smzGit(\'yatirimPazarEkrani\')') : '') +
        (tesisAcik ? satirLink('Yatırım tesisleri', 'Güneş, rüzgâr, maden: kur, tahsil et, yenile', 'smzGit(\'yatirimTesisleriEkrani\')') : '') +
        (g('yatirimKasamEkrani') ? satirLink('Kasam (ayrıntılı)', 'Maliyet, kâr-zarar ve fiyat zamanı', 'smzGit(\'yatirimKasamEkrani\')') : '') +
        '</div>';
      gv.innerHTML = h;
    });
  }
  window.smzVarlikSat = function (i) {
    var x = ((S.yat && S.yat.varliklar) || [])[i]; if (!x) return;
    if (x.kaynak === 'piyasa') return git('piyasaEkrani');
    if (x.kaynak === 'carsi') return git('meslekOfisEkrani', 'pazar');
    if (x.islem_acik) return git('borsaSirketEkrani', n(x.sirket_id));
    if (g('sirketDetayEkrani')) return git('sirketDetayEkrani', n(x.sirket_id));
    return git('borsaEkrani');
  };
  window.smzTesisSok = function (id) {
    var x = ((S.tesis && S.tesis.tesislerim) || []).filter(function (q) { return n(q.id) === n(id); })[0]; if (!x) return;
    onayla('Tesisi sök, devlete sat', 'Devlet kalan ömre göre <b>' + tl(x.sokum) + '</b> öder' + (n(x.kasa) >= 1 ? '; tesis kasasındaki ' + tl(x.kasa) + ' de cüzdanına geçer' : '') + '. Tesis kapanır, ildeki yeri boşalır. Bu işlem geri alınmaz.', 'Sök ve sat', true).then(function (e) {
      if (!e) return;
      return rpc('tesis_islem', { p_islem: 'sok', p_veri: { tesis: n(id) } }).then(function () { tst('Tesis söküldü ve satıldı.'); S.tesis = null; S.yat = null; segCiz(); });
    }).catch(function (err) { tst(hataYaz(err), true); });
  };

  /* ---------------------------------------------------------------- KARTLAR */
  function kartCiz(gv) {
    gv.innerHTML = '<div class="yukleniyor">Kartların yükleniyor…</div>';
    ekAl('kart', function () { return rpc('kart_panel'); }).then(function (p) {
      if (S.seg !== 'kart' || !document.getElementById('smzGovde')) return;
      var l = (p.kartlar || []).filter(function (k) { return k.durum !== 'iptal'; }), h = '';
      h += '<p class="smz-not">Borcu olmayan kartını buradan kapatabilirsin. Borç varsa önce ödenir; sonra aynı düğme “Kartı kapat” olur.</p>';
      l.forEach(function (k) {
        var acikEkstre = (k.ekstreler || []).some(function (e) { return n(e.toplam) > n(e.odenen); });
        var borc = n(k.borc) + n(k.nakit_avans_bakiye), borclu = borc > 0 || n(k.gecikmis_asgari) > 0 || acikEkstre;
        var st = k.durum === 'aktif' ? 'Aktif' : k.durum === 'donduruldu' ? 'Donduruldu' : k.durum === 'takip' ? 'Yasal takipte' : 'Kısıtlı';
        h += '<div class="smz-k"><div class="smz-sat"><span><b>' + esc(k.banka || 'Kredi kartı') + '</b><span class="smz-alt">•••• ' + esc(k.son_dort || '') + ' · Limit ' + tl(k.limit) + ' · ' + st + '</span></span>' +
          '<span><b class="' + (borclu ? 'kirmizi' : 'yesil') + '">' + tl(n(k.borc)) + '</b><small class="' + (borclu ? 'kirmizi' : 'yesil') + '">' + (borclu ? 'borç var' : 'borç yok') + '</small></span></div>' +
          (borclu ? '<div class="smz-uy">Kartta borç ya da ödenmemiş ekstre varken kart kapatılamaz. Önce borcu öde.</div><button type="button" class="smz-b" onclick="smzGit(\'kartlarimEkrani\')">Borcu öde</button>'
                  : '<button type="button" class="smz-b iki" onclick="smzKartKapat(' + n(k.id) + ')">Kartı kapat</button>') +
          '</div>';
      });
      if (!l.length) h += '<div class="smz-bos">Kredi kartın yok.</div>';
      h += '<div class="smz-liste">' + satirLink('Kartlarım (ayrıntılı)', 'Ekstre, ödeme, nakit avans, dondurma, yeni kart başvurusu', 'smzGit(\'kartlarimEkrani\')') + '</div>';
      gv.innerHTML = h;
    }).catch(function (err) { if (S.seg === 'kart' && document.getElementById('smzGovde')) gv.innerHTML = '<div class="smz-bos">Kartlar açılamadı: ' + esc(hataYaz(err)) + '</div>'; });
  }
  window.smzKartKapat = function (id) {
    onayla('Kartı kapat', 'Kartın kalıcı olarak kapanır ve yeniden açılmaz; istersen sonra yeni kart başvurusu yapabilirsin. Kartta borç, nakit avans ya da ödenmemiş ekstre varsa işlem yapılmaz.', 'Kartı kapat', true).then(function (e) {
      if (!e) return;
      return rpc('kart_iptal', { p_kart: n(id) }).then(function () { tst('Kart kapatıldı.'); S.kart = null; segCiz(); });
    }).catch(function (err) { tst(hataYaz(err), true); });
  };

  /* ---------------------------------------------------------------- TEK ŞİRKET */
  function oneri(s) {
    var id = n(s.id), yetkili = !!s.yonetici || n(s.pay) >= 50;
    if (s.durum === 'konkordato') return ['Şirketin kasası ekside ve konkordatoda. ' + (s.konkordato_bitis ? tarih(s.konkordato_bitis) + ' tarihine kadar' : 'Süre dolmadan') + ' kasayı artıya çıkarmazsan şirket iflas eder.', 'Kasaya para koy', 'smzBolum(' + id + ',\'para\')'];
    if (s.durum === 'stok' && yetkili) return ['Satacak malın kalmadı; satış duruyor. Mal alırsan şirket yeniden kazanmaya başlar.', 'Mal al', 'smzBolum(' + id + ',\'faaliyet\')'];
    if (s.durum === 'zararda') return ['Şirket haftada yaklaşık ' + tl(-n(s.haftalik_net)) + ' zarar ediyor. Fiyat, kalite ve reklam ayarını gözden geçir; danışman en kazançlı ayarı gösterir.' + ((s.subeler || []).some(function (b) { return n(b.net) < 0 && gun(b.acilis) >= OLGUN_GUN; }) ? ' Zarar eden şubeleri kapatmak da kasayı rahatlatır.' : ''), 'Ayarları aç', 'smzBolum(' + id + ',\'faaliyet\')'];
    if (n(s.gunluk_hak) >= 10000) return [tl(s.gunluk_hak) + ' günlük kâr payın kasada seni bekliyor. İstediğin zaman cüzdanına çekebilirsin.', 'Kâr çek', 'smzKarCek(' + id + ')'];
    if (n(s.pay) >= 50 && n(s.dagitilabilir) >= 10000) return [tl(s.dagitilabilir) + ' dağıtılabilir kâr kasada bekliyor. İstersen kâr payı olarak cüzdanına çekebilirsin; istersen şube açıp büyüyebilirsin.', 'Kâr payını çek', 'smzKarCek(' + id + ')'];
    if (s.durum === 'karda') return ['Şirket kârda, acil bir iş yok. Büyümek istersen yeni şube açabilir ya da kasaya sermaye koyabilirsin.', 'Şubeleri aç', 'smzBolum(' + id + ',\'sube\')'];
    return ['Acil bir durum görünmüyor. Gelir ve giderleri finans raporundan izleyebilirsin.', 'Finans raporu', 'smzBolum(' + id + ',\'finans\')'];
  }
  function sirketCiz(id) {
    var k = document.getElementById('smzSirket'); if (!k) return;
    var s = sirket(id);
    if (!s) { k.innerHTML = '<div class="smz-bos">Bu şirket artık listende yok (kapanmış ya da devredilmiş olabilir).</div><button type="button" class="smz-b" style="margin-top:12px" onclick="geriGit()">Masaya dön</button>'; return; }
    var dr = DURUM[s.durum] || DURUM.belirsiz, o = oneri(s), yetkili = !!s.yonetici || n(s.pay) >= 50, h = '<div class="smz">';
    h += '<div class="smz-ozet"><small>' + esc(s.sektor_ad || s.sektor) + (s.il ? ' · ' + esc(s.il) : '') + ' · <span class="' + dr[1] + '">' + dr[0] + '</span>' + (n(s.pay) < 100 ? ' · payın %' + n(s.pay).toLocaleString('tr-TR') : '') + '</small><div class="smz-uc">' +
      '<div><span>Kasa</span><b>' + tl(s.kasa) + '</b></div>' +
      '<div><span>Günlük tahmini net</span><b class="' + renk(s.gunluk_net).trim() + '">' + isaretli(s.gunluk_net) + '</b></div>' +
      '<div><span>Haftalık tahmini net</span><b class="' + renk(s.haftalik_net).trim() + '">' + isaretli(s.haftalik_net) + '</b></div></div></div>';
    h += '<div class="smz-oneri"><small>Şimdi ne yapmalıyım?</small><p>' + esc(o[0]) + '</p><button type="button" class="smz-b" onclick="' + o[2] + '">' + esc(o[1]) + '</button></div>';
    h += '<div class="smz-bas"><h3>Hızlı işlemler</h3></div><div class="smz-hiz">' +
      hiz('Para koy', 'cüzdandan kasaya', 'smzBolum(' + id + ',\'para\')') +
      hiz('Kâr çek', 'kasadan cüzdana', 'smzKarCek(' + id + ')') +
      hiz('Mal ve fiyat', 'stok, satış, ayar', 'smzBolum(' + id + ',\'faaliyet\')') +
      hiz('Şubeler', (s.subeler || []).length + ' şube', 'smzBolum(' + id + ',\'sube\')') +
      hiz('Çalışanlar', n(s.calisan) + ' kişi', 'smzGit(\'istihdamEkrani\')') +
      hiz('Rapor', 'gelir ve gider', 'smzBolum(' + id + ',\'finans\')') + '</div>';
    h += '<div class="smz-bas"><h3>Tüm bölümler</h3></div><div class="smz-liste">' +
      (n(s.pay) > 0 ? satirLink('Kâr payım nereye gelsin?', s.kar_kasada ? 'Şu an şirket kasasında birikiyor' : 'Şu an şahsi cüzdanına geliyor', 'smzKarTercih(' + id + ')') : '') +
      satirLink('Genel ayrıntılar', 'Merkez, yetki, ad değişikliği ve diğer ayarlar', 'smzBolum(' + id + ',\'genel\')') +
      (s.sektor === 'ulasim' && window.ONP ? satirLink('Miting otobüsü ihaleleri', 'Partilerin seferlerine teklif ver, kazan', 'ONP.otobus(' + id + ')') : '') +
      (yetkili && window.kurumLogoModal ? satirLink('Şirket logosu', 'Logonu yükle, moderatör onaylayınca görünür', 'kurumLogoModal(\'sirket\',' + id + ')') : '') +
      satirLink('Kasa ve sermaye', 'Kasaya para koy, payını büyüt, sermaye azalt' + (n(s.kredi_borc) > 0 ? ' · kredi borcu ' + tl(s.kredi_borc) : ''), 'smzBolum(' + id + ',\'para\')') +
      satirLink('Mal ve faaliyet', 'Stok, fiyat, tedarikçi, üretim', 'smzBolum(' + id + ',\'faaliyet\')') +
      satirLink('Şubeler', 'Yeni şube aç, şube raporu, şube kapat', 'smzBolum(' + id + ',\'sube\')') +
      (s.sektor === 'insaat' ? satirLink('Arsa ve inşaat', 'Arsa al, proje başlat, bölüm sat', 'smzBolum(' + id + ',\'insaat\')') : '') +
      (s.sektor === 'banka' ? satirLink('Banka yönetimi', 'POS, kart, kredi, mevduat', 'smzBolum(' + id + ',\'banka\')') : '') +
      satirLink('Ortaklık ve hisseler', 'Ortaklar, pay devri, yeni ortak', 'smzBolum(' + id + ',\'ortak\')') +
      (g('sirketKarnesiAc') ? satirLink('Karne ve genel kurul', 'Şirket değeri, önergeler, oylama, halka arz', 'smzKarne(' + id + ')') : '') +
      satirLink('Finans raporu', 'Gelir, gider, kâr payı ve son hareketler', 'smzBolum(' + id + ',\'finans\')') +
      satirLink('POS ve kartlı satış', 'POS cihazı al, kartla tahsilat yap', 'smzBolum(' + id + ',\'pos\')') +
      '</div>';
    h += '<button type="button" class="smz-b kir" onclick="smzKapatAc(' + id + ')">Şirketi kapat</button>';
    if (!yetkili) h += '<p class="smz-not">Bu şirkette azınlık ortağısın: yönetim kararlarını yönetici ve çoğunluk ortağı verir; sen genel kurulda oy kullanırsın.</p>';
    k.innerHTML = h + '</div>';
  }
  function hiz(ad, alt, f) { return '<button type="button" onclick="' + f + '"><b>' + esc(ad) + '</b><small>' + esc(alt) + '</small></button>'; }
  window.smzSirketEkrani = function (id) {
    stil();
    var s = sirket(id);
    iskelet(s ? esc(s.ad) : 'Şirket', '<div id="smzSirket"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    S.acikSirket = n(id);
    masaAl(false).then(function () { sirketCiz(id); }).catch(function (err) { var k = document.getElementById('smzSirket'); if (k) k.innerHTML = '<div class="smz-bos">' + esc(hataYaz(err)) + '</div>'; });
  };
  window.smzSirketAc = function (id) { id = n(id); if (!id) return; try { if (typeof modalKapat === 'function') modalKapat(); } catch (e) {} ac(function () { return window.smzSirketEkrani(id); }); };
  window.smzBolum = function (id, sekme) {
    var f = g('sirketTekSirketEkrani'); if (!f) return tst('Şirket paneli açılamadı.', true);
    S.veriT = 0;
    ac(function () { return f(n(id), sekme || 'genel'); });
  };
  window.smzKarne = function (id) { var f = g('sirketKarnesiAc'); if (!f) return tst('Bu bölüm şu an açılamadı.', true); S.veriT = 0; f(n(id)); };
  window.smzGit = function () { S.veriT = 0; git.apply(null, arguments); };
  window.smzYeniSirket = function () { S.veriT = 0; var f = g('sirketKurulumFormuAc') || g('sirketTumTurKur'); if (!f) return tst('Şirket kurma ekranı açılamadı.', true); f(); };

  /* ---------------------------------------------------------------- KÂR ÇEK */
  // 25.12.2026 (Destek #3539): günlük kâr payı hakkı biriken ortak, parayı doğrudan buradan cüzdanına çeker.
  // Önceden burada yalnız "Dağıtılabilir kâr yok" yazıyor, günlük kâr payı ekranına yol gösterilmiyordu.
  window.smzGunlukKarCek = function (id) {
    var s = sirket(id); if (!s) return;
    stil();
    var hak = Math.floor(n(s.gunluk_hak)), toplu = n(s.pay) >= 50 && Math.floor(n(s.dagitilabilir)) >= 1;
    var m = modal('<div class="smz-m smz-f"><h3>Kâr payını çek</h3><p>' + esc(s.ad) + ' kasasında sana ayrılmış <b>' + tl(hak) + '</b> günlük kâr payı birikti. Bu para yalnız senindir; kâr payı vergisi varsa kesilir, kalanı cüzdanına geçer.</p>' +
      '<label for="smzGunT" style="margin-top:14px">Çekilecek tutar (₺)</label><input id="smzGunT" type="number" inputmode="numeric" min="100" max="' + hak + '" step="1" value="' + hak + '">' +
      '<button type="button" class="smz-b" id="smzGunB">Cüzdanıma çek</button>' +
      (toplu ? '<button type="button" class="smz-b iki" onclick="modalKapat();smzKarToplu(' + n(id) + ')">Ortaklara toplu kâr dağıt</button>' : '') +
      '<button type="button" class="smz-b iki" onclick="modalKapat()">Vazgeç</button></div>');
    var md = modalGovde(m), b = md.querySelector('#smzGunB');
    b.onclick = function () {
      var t = Math.floor(n(md.querySelector('#smzGunT').value));
      if (!(t >= 100) || t > hak) return tst('100 ile ' + hak.toLocaleString('tr-TR') + ' arasında tutar gir.', true);
      b.disabled = true;
      rpc('eko_gunluk_kar_cek', { p_sirket: n(id), p_tutar: t }).then(function (r) {
        modalKapat(); tst(tl(r && r.net != null ? r.net : t) + ' cüzdanına geçti.' + (r && n(r.stopaj) > 0 ? ' Vergi kesintisi ' + tl(r.stopaj) + '.' : '')); return tazele();
      }).catch(function (err) { b.disabled = false; tst(hataYaz(err), true); });
    };
    return m;
  };
  window.smzKarCek = function (id) {
    var s = sirket(id); if (!s) return;
    return n(s.gunluk_hak) >= 100 ? window.smzGunlukKarCek(id) : window.smzKarToplu(id);
  };
  window.smzKarToplu = function (id) {
    var s = sirket(id); if (!s) return;
    stil();
    if (n(s.pay) < 50) {
      var m0 = modal('<div class="smz-m"><h3>Kâr payı</h3><p>Kâr payını doğrudan dağıtmak için en az %50 pay gerekir. Senin payın %' + n(s.pay).toLocaleString('tr-TR') + '. Genel kurulda temettü önergesi verebilirsin; ortakların çoğu “evet” derse dağıtılır.</p>' +
        (g('sirketKarnesiAc') ? '<button type="button" class="smz-b" onclick="modalKapat();smzKarne(' + n(id) + ')">Genel kurula git</button>' : '') + '<button type="button" class="smz-b iki" onclick="modalKapat()">Kapat</button></div>');
      return m0;
    }
    if (s.sektor === 'banka') return window.smzBolum(id, 'banka');
    var en = Math.floor(n(s.dagitilabilir));
    if (en < 1) {
      return modal('<div class="smz-m"><h3>Dağıtılabilir kâr yok</h3><p>Kuruluş sermayesi, kredi borcu ve ortakların bekleyen günlük hakları dağıtılamaz. Kasa ' + tl(s.kasa) + ', sermaye ' + tl(s.sermaye) + (n(s.kredi_borc) > 0 ? ', kredi borcu ' + tl(s.kredi_borc) : '') + '. Şirket kâr ettikçe burada tutar birikir.</p>' +
        (s.kar_kasada ? '' : '<p>Günlük net kârın zaten her gün kendiliğinden cüzdanına geçiyor.</p>') + '<button type="button" class="smz-b iki" onclick="modalKapat()">Tamam</button></div>');
    }
    var m = modal('<div class="smz-m smz-f"><h3>Kâr payını çek</h3><p>' + esc(s.ad) + ' kasasından en çok <b>' + tl(en) + '</b> dağıtılabilir. Tutar bütün ortaklara payı oranında dağıtılır; senin payın %' + n(s.pay).toLocaleString('tr-TR') + '.</p>' +
      '<label for="smzKarT" style="margin-top:14px">Dağıtılacak tutar (₺)</label><input id="smzKarT" type="number" inputmode="numeric" min="1" max="' + en + '" step="1" value="' + en + '">' +
      '<button type="button" class="smz-b" id="smzKarB">Dağıt</button><button type="button" class="smz-b iki" onclick="modalKapat()">Vazgeç</button></div>');
    var md = modalGovde(m), b = md.querySelector('#smzKarB');
    b.onclick = function () {
      var t = Math.floor(n(md.querySelector('#smzKarT').value));
      if (!(t >= 1) || t > en) return tst('1 ile ' + en.toLocaleString('tr-TR') + ' arasında tutar gir.', true);
      b.disabled = true;
      rpc('sirket_kar_payi', { p_sirket: n(id), p_tutar: t }).then(function (r) {
        modalKapat(); tst(tl(r && r.dagitilan != null ? r.dagitilan : t) + ' kâr payı dağıtıldı.'); return tazele();
      }).catch(function (err) { b.disabled = false; tst(hataYaz(err), true); });
    };
  };

  /* ---------------------------------------------------------------- KÂR PAYIM NEREYE GELSİN? */
  // 02.01.2027 (Celal Kara): tercih yalnız Halka arz ekranının altındaydı, bulunamıyordu. Kural aynı (sirket_kar_birikim_ayarla).
  // kasada verilmezse Şirket Masası'ndaki değer kullanılır; finans raporu kendi bildiği değeri verir.
  window.smzKarTercih = function (id, kasada, sonra) {
    stil();
    var s = sirket(id), simdi = kasada == null ? !!(s && s.kar_kasada) : !!kasada;
    var sec = function (k, ad, alt) {
      return '<button type="button" class="smz-b' + (simdi === k ? '' : ' iki') + '" data-kasada="' + (k ? 1 : 0) + '" aria-pressed="' + (simdi === k) + '">' + (simdi === k ? '✓ ' : '') + ad + '</button><p>' + alt + '</p>';
    };
    var m = modal('<div class="smz-m"><h3>Kâr payım nereye gelsin?</h3>' + (s ? '<p>' + esc(s.ad) + '</p>' : '') +
      sec(false, 'Şahsi cüzdanıma gelsin', 'Şirket kâr ettikçe payın kendiliğinden cüzdanına geçer.') +
      sec(true, 'Şirket kasasında kalsın', 'Payın kasada birikir; mal almak ve büyümek için kullanılır.') +
      '<p class="smz-not">Yalnız senin payını etkiler, diğer ortaklar kendi seçimini yapar. Bundan sonraki kâr için geçerlidir; kasada birikmiş para yerinde kalır.</p>' +
      '<button type="button" class="smz-b iki" onclick="modalKapat()">Kapat</button></div>');
    var md = modalGovde(m), dg = md.querySelectorAll('[data-kasada]');
    Array.prototype.forEach.call(dg, function (b) {
      b.onclick = function () {
        var k = b.getAttribute('data-kasada') === '1';
        if (k === simdi) return modalKapat();
        Array.prototype.forEach.call(dg, function (x) { x.disabled = true; });
        rpc('sirket_kar_birikim_ayarla', { p_sirket: n(id), p_kasada: k }).then(function () {
          modalKapat(); tst(k ? 'Bundan sonraki kâr payın şirket kasasında kalacak.' : 'Bundan sonraki kâr payın cüzdanına gelecek.');
          S.veriT = 0;
          return typeof sonra === 'function' ? sonra() : tazele();
        }).catch(function (err) { Array.prototype.forEach.call(dg, function (x) { x.disabled = false; }); tst(hataYaz(err), true); });
      };
    });
    return m;
  };

  /* ---------------------------------------------------------------- ŞİRKETİ KAPAT (3 adım) */
  window.smzKapatAc = function (id) {
    stil();
    var m = modal('<div class="smz-m"><div class="yukleniyor">Kontrol ediliyor…</div></div>'), md = modalGovde(m), adim = 1, d = null, onayli = false;
    function adimlar() { return '<div class="smz-adim">' + ['1. Kontrol', '2. Hesap', '3. Onay'].map(function (a, i) { return '<span class="' + (adim === i + 1 ? 'on' : '') + '">' + a + '</span>'; }).join('') + '</div>'; }
    function ciz2() {
      if (!document.body.contains(md)) return;
      var h = '<div class="smz smz-m" style="gap:0;padding:0"><h3>Şirketi kapat</h3><p>' + esc(d.ad) + '</p>' + adimlar();
      if (adim === 1) {
        h += '<p style="margin:0 0 10px">Önce kapanmaya engel bir şey var mı diye bakıyoruz.</p><div class="smz-grup">' + (d.kontrol || []).map(function (x) {
          return '<div class="smz-is" style="background:var(--panel,#151e3d)"><i class="' + (x.tur === 'engel' ? 'kirmizi' : x.tur === 'tamam' ? 'yesil' : 'sari') + '"></i><span><small style="color:var(--txt,#eef1f8);font-size:14px;margin:0">' + esc(x.metin) + '</small></span></div>';
        }).join('') + '</div>';
        if (d.engel) {
          var borc = (d.kontrol || []).some(function (x) { return x.kod === 'borc'; });
          h += '<p>Kırmızı satır çözülmeden şirket kapatılamaz.</p>' + (borc ? '<button type="button" class="smz-b" onclick="modalKapat();smzBolum(' + n(d.id) + ',\'para\')">Kasaya para koy</button>' : '');
        } else if (d.yol === 'acik_onerge') {
          h += (g('sirketKarnesiAc') ? '<button type="button" class="smz-b" onclick="modalKapat();smzKarne(' + n(d.id) + ')">Oylamaya git</button>' : '');
        } else h += '<button type="button" class="smz-b" id="smzIleri">Engel yok, devam</button>';
      } else if (adim === 2) {
        var hs = d.hesap || {};
        h += '<div class="smz-k" style="padding:12px 14px">' +
          kv('Şirket kasası', isaretli(hs.kasa)) +
          (n(hs.stok) ? kv('Stok ve mallar (hızlı satış, %90)', isaretli(hs.stok)) : '') +
          (n(hs.sube) ? kv('Şubeler (depozito + donanımın yarısı)', isaretli(hs.sube)) : '') +
          (n(hs.arsa) ? kv('Arsalar (%90)', isaretli(hs.arsa)) : '') +
          (n(hs.tasinmaz) ? kv('Satılmamış taşınmaz ve projeler (%90)', isaretli(hs.tasinmaz)) : '') +
          (n(hs.kredi) ? kv('Kalan yatırım kredisi borcu', isaretli(-n(hs.kredi))) : '') +
          '<div class="smz-kv top"><span>Ortaklara dağıtılacak</span><b>' + tl(hs.havuz) + '</b></div>' +
          '<div class="smz-kv top" style="border-top:0;margin-top:0;padding-top:2px"><span>Senin cüzdanına (%' + n(d.pay).toLocaleString('tr-TR') + ')</span><b class="yesil">' + (d.yaklasik ? '~' : '') + tl(d.benim_tutar) + '</b></div></div>' +
          '<p>Rakamlar şu anki duruma göredir; onay anında yeniden hesaplanır.' + (d.yol === 'oylama' ? ' Oylama kabul edilirse o günkü rakamlar geçerli olur.' : '') + '</p>' +
          '<button type="button" class="smz-b" id="smzIleri">Hesabı gördüm, devam</button>';
      } else {
        h += '<div class="smz-tehlike">' + (d.yol === 'hemen'
          ? 'Onay verdiğin an şirket kapanır ve <b>geri açılmaz</b>. Adı, şubeleri, ilanları ve çalışan sözleşmeleri biter; para ortakların cüzdanına geçer.'
          : 'Ortaklara kapatma oylaması açılır (24 saat); senin oyun “evet” sayılır. Payların %75’i “evet” derse şirket kapanır ve <b>geri açılmaz</b>. Girmeyen ortak varsa oylama 72 saat sürer ve süre sonunda o ortaklar sayılmaz, payları yine ödenir.') + '</div>' +
          '<button type="button" class="smz-sec' + (onayli ? ' on' : '') + '" id="smzAnladim" style="margin-top:12px" aria-pressed="' + onayli + '"><i>' + (onayli ? '✓' : '') + '</i><span><b>Anladım, bu işlem geri alınmaz</b></span></button>' +
          '<button type="button" class="smz-b kirdolu" id="smzSon"' + (onayli ? '' : ' disabled') + '>' + (d.yol === 'hemen' ? 'Evet, şirketi kapat' : 'Kapatma oylamasını başlat') + '</button>';
      }
      h += '<button type="button" class="smz-b iki" onclick="modalKapat()">Vazgeç</button></div>';
      md.innerHTML = '<div class="tutamak"></div>' + h;
      var ileri = md.querySelector('#smzIleri'); if (ileri) ileri.onclick = function () { adim++; ciz2(); };
      var an = md.querySelector('#smzAnladim'); if (an) an.onclick = function () { onayli = !onayli; ciz2(); };
      var son = md.querySelector('#smzSon'); if (son) son.onclick = function () {
        if (!onayli) return; son.disabled = true;
        rpc('genel_kurul_ac', { p_sirket: n(d.id), p_tur: 'tasfiye', p_veri: {} }).then(function (r) {
          modalKapat(); S.veri = null; S.veriT = 0;
          if (r && r.durum === 'kabul') {
            tst(d.ad + ' kapatıldı. Payına düşen tutar cüzdanına geçti; şirket hakkın boşaldı.');
            if (document.getElementById('smzSirket') && typeof geriGit === 'function') geriGit(); else tazele();
          } else if (r && r.durum === 'ret') { tst('Kapatma önergesi reddedildi.', true); tazele(); }
          else { tst('Kapatma oylaması açıldı. Ortaklar 24 saat içinde oy verecek; sonuç bildirimle gelir.'); tazele(); }
        }).catch(function (err) { son.disabled = false; tst(hataYaz(err), true); });
      };
    }
    function kv(a, b) { return '<div class="smz-kv"><span>' + esc(a) + '</span><b>' + b + '</b></div>'; }
    rpc('sirket_kapat_onizle', { p_sirket: n(id) }).then(function (r) { d = r; ciz2(); })
      .catch(function (err) { if (document.body.contains(md)) md.innerHTML = '<div class="tutamak"></div><div class="smz-m"><h3>Şirketi kapat</h3><p>' + esc(hataYaz(err)) + '</p><button type="button" class="smz-b iki" onclick="modalKapat()">Kapat</button></div>'; });
  };

  /* ---------------------------------------------------------------- TOPLU İŞLEM */
  var EYLEM = [
    ['kar', 'Dağıtılabilir kârı çek', 'Kasada bekleyen kâr, ortaklara payı oranında dağıtılır. Sermaye ve borçlara dokunulmaz.'],
    ['para', 'Her şirkete para koy', 'Cüzdanından, seçtiğin her şirkete aynı tutar sermaye olarak konur.'],
    ['sube_zarar', 'Zarar eden şubeleri kapat', 'Yalnız 21 günlük kuruluş dönemini bitirmiş ve hâlâ zarar eden şubeler kapanır.']
  ];
  function topluCiz() {
    var k = document.getElementById('smzToplu'); if (!k) return;
    var T = S.toplu, l = (S.veri && S.veri.sirketler) || [], h = '<div class="smz">';
    if (T.sonuc) {
      var r = T.sonuc, tamam = r.onay;
      h += '<div class="smz-bas"><h3>' + (tamam ? 'Sonuç' : '3. Olacaklar') + '</h3><small>' + (tamam ? 'işlem bitti' : 'henüz hiçbir şey yapılmadı') + '</small></div><div class="smz-k">' +
        (r.satirlar || []).map(function (x) {
          var et = x.durum === 'tamam' ? ['Yapıldı', 'yesil'] : x.durum === 'yapilacak' ? ['Yapılacak', 'yesil'] : x.durum === 'hata' ? ['Olmadı', 'kirmizi'] : ['Atlanır', 'gri'];
          return '<div class="smz-son"><span><b>' + esc(x.ad) + '</b>' + esc(x.metin || '') + '</span><em class="' + et[1] + '">' + et[0] + '</em></div>';
        }).join('') + (!(r.satirlar || []).length ? '<p class="smz-not">Seçtiğin şirketlerde işlem yapılacak bir şey bulunamadı.</p>' : '') + '</div>';
      var ozet = T.eylem === 'kar' ? 'Cüzdanına toplam ' + tl(r.toplam) + (tamam ? ' geçti.' : ' geçecek.')
        : T.eylem === 'para' ? 'Cüzdanından toplam ' + tl(r.toplam) + (tamam ? ' çıktı.' : ' çıkacak.')
        : n(r.adet) + ' şube ' + (tamam ? 'kapandı' : 'kapanacak') + '; şirket kasalarına toplam ' + tl(r.toplam) + (tamam ? ' girdi.' : ' girecek.');
      h += '<p class="smz-not"><b style="color:var(--txt,#eef1f8)">' + ozet + '</b></p>';
      if (tamam) h += '<button type="button" class="smz-b" onclick="geriGit()">Masaya dön</button>';
      else h += (n(r.adet) > 0 ? '<button type="button" class="smz-b' + (T.eylem === 'sube_zarar' ? ' kirdolu' : '') + '" id="smzTopluOnay">Onayla ve uygula</button>' : '') +
        '<button type="button" class="smz-b iki" id="smzTopluGeri">Seçimi değiştir</button>';
    } else {
      var secSay = l.filter(function (s) { return T.sec[s.id]; }).length;
      h += '<div class="smz-bas"><h3>1. Hangi şirketler?</h3><small>' + secSay + ' / ' + l.length + ' seçili</small></div><div class="smz-grup">' + l.map(function (s) {
        var on = !!T.sec[s.id];
        return '<button type="button" class="smz-sec' + (on ? ' on' : '') + '" aria-pressed="' + on + '" data-sec="' + n(s.id) + '"><i>' + (on ? '✓' : '') + '</i><span><b>' + esc(s.ad) + '</b><small>Kasa ' + tl(s.kasa) + (n(s.pay) < 100 ? ' · payın %' + n(s.pay).toLocaleString('tr-TR') : '') + '</small></span></button>';
      }).join('') + '</div>';
      h += '<div class="smz-bas"><h3>2. Ne yapılsın?</h3></div><div class="smz-grup">' + EYLEM.map(function (e) {
        var on = T.eylem === e[0];
        return '<button type="button" class="smz-sec' + (on ? ' on' : '') + '" aria-pressed="' + on + '" data-eylem="' + e[0] + '"><i class="yuv">' + (on ? '•' : '') + '</i><span><b>' + e[1] + '</b><small>' + e[2] + '</small></span></button>';
      }).join('') + '</div>';
      if (T.eylem === 'para') h += '<div class="smz-f"><label for="smzTopluT">Her şirkete konacak tutar (₺)</label><input id="smzTopluT" type="number" inputmode="numeric" min="1000" step="1000" placeholder="Örneğin 50.000" value="' + esc(T.tutar || '') + '"></div>';
      h += '<button type="button" class="smz-b" id="smzTopluOn"' + (secSay ? '' : ' disabled') + '>Önce göster: ne olacak?</button>' +
        '<p class="smz-not">Bu düğme hiçbir şey yapmaz; yalnız her şirkette ne olacağını gösterir. Onayı bir sonraki adımda verirsin.</p>';
    }
    k.innerHTML = h + '</div>';
    [].forEach.call(k.querySelectorAll('[data-sec]'), function (b) { b.onclick = function () { tutarOku(); var id = b.getAttribute('data-sec'); T.sec[id] = !T.sec[id]; topluCiz(); }; });
    [].forEach.call(k.querySelectorAll('[data-eylem]'), function (b) { b.onclick = function () { tutarOku(); T.eylem = b.getAttribute('data-eylem'); topluCiz(); }; });
    var on2 = k.querySelector('#smzTopluOn'); if (on2) on2.onclick = function () { topluCalis(false, on2); };
    var onay = k.querySelector('#smzTopluOnay'); if (onay) onay.onclick = function () { topluCalis(true, onay); };
    var geri = k.querySelector('#smzTopluGeri'); if (geri) geri.onclick = function () { T.sonuc = null; topluCiz(); };
  }
  function tutarOku() { var i = document.getElementById('smzTopluT'); if (i) S.toplu.tutar = i.value; }
  function topluCalis(onay, dugme) {
    var T = S.toplu; tutarOku();
    var ids = ((S.veri && S.veri.sirketler) || []).filter(function (s) { return T.sec[s.id]; }).map(function (s) { return n(s.id); });
    if (!ids.length) return tst('En az bir şirket seç.', true);
    var tutar = null;
    if (T.eylem === 'para') { tutar = Math.floor(n(T.tutar)); if (!(tutar >= 1000)) return tst('Her şirkete konacak tutarı gir (en az 1.000 ₺).', true); }
    if (dugme) dugme.disabled = true;
    rpc('sirket_toplu', { p_eylem: T.eylem, p_sirketler: ids, p_tutar: tutar, p_onay: !!onay }).then(function (r) {
      T.sonuc = r || {}; if (onay) { S.veri = null; S.veriT = 0; S.yat = null; }
      topluCiz(); var ic = document.getElementById('icerik'); if (ic) ic.scrollTop = 0;
    }).catch(function (err) { if (dugme) dugme.disabled = false; tst(hataYaz(err), true); });
  }
  window.smzTopluEkrani = function () {
    stil();
    iskelet('Toplu işlem', '<div id="smzToplu"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    masaAl(false).then(function (d) {
      if (!S.toplu || S.toplu.sonuc) { var sec = {}; (d.sirketler || []).forEach(function (s) { if (n(s.pay) >= 50 || s.yonetici) sec[s.id] = true; }); S.toplu = { sec: sec, eylem: (S.toplu && S.toplu.eylem) || 'kar', tutar: '', sonuc: null }; }
      topluCiz();
    }).catch(function (err) { var k = document.getElementById('smzToplu'); if (k) k.innerHTML = '<div class="smz-bos">' + esc(hataYaz(err)) + '</div>'; });
  };
  window.smzTopluAc = function () { S.toplu = null; ac(window.smzTopluEkrani); };

  /* ---------------------------------------------------------------- ekranlar */
  function tazele() {
    S.veriT = 0;
    return masaAl(true).then(function () {
      if (kap()) ciz();
      if (document.getElementById('smzSirket') && S.acikSirket) sirketCiz(S.acikSirket);
    }).catch(function (err) { tst(hataYaz(err), true); });
  }
  window.smzSegAc = function (seg) {
    S.seg = seg || 'sirket';
    if (kap()) { ciz(); var ic = document.getElementById('icerik'); if (ic && S.seg !== 'sirket') ic.scrollTop = 0; return; }
    window.sirketMasasiAc(S.seg);
  };
  window.sirketMasasiEkrani = function () {
    stil();
    iskelet('Şirket Masası', '<div id="smzKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    return masaAl(false).then(function () { ciz(); }).catch(function (err) {
      if (sunucuYok(err)) { S.yok = true; if (typeof eskiListe === 'function') return eskiListe(); }
      var k = kap(); if (k) k.innerHTML = '<div class="smz-bos">Şirket Masası açılamadı: ' + esc(hataYaz(err)) + '</div>' + (typeof eskiListe === 'function' ? '<button type="button" class="smz-b iki" style="margin-top:12px" id="smzEski">Eski şirket listesini aç</button>' : '');
      var b = document.getElementById('smzEski'); if (b) b.onclick = function () { eskiListe(); };
    });
  };
  window.sirketMasasiAc = function (seg) {
    if (seg) S.seg = seg;
    try { if (typeof modalKapat === 'function') modalKapat(); } catch (e) {}
    if (S.yok && typeof eskiListe === 'function') return ac(eskiListe);
    ac(window.sirketMasasiEkrani);
  };

  /* Eski girişler Masa'ya çıkar; eski liste yedek olarak durur. */
  window.sirketlerimMerkeziEski = eskiListe;
  window.sirketlerimMerkezi = function () { if (S.yok && typeof eskiListe === 'function') return eskiListe(); S.seg = 'sirket'; return window.sirketMasasiEkrani(); };
  window.soMenuSirket = function (id, sekme) {
    if (S.yok || (sekme && sekme !== 'genel')) return typeof eskiMenuSirket === 'function' ? eskiMenuSirket(id, sekme) : window.smzBolum(id, sekme);
    return window.smzSirketAc(id);
  };
})();
