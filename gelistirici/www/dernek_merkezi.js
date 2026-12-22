/* =====================================================================
   22.12.2026 · DERNEK MERKEZİ
   Arka uç: sql/zz_20261222_dernek_merkez.sql + zz_20261222_dernek_merkez_onarim.sql (dernek_merkez, dernek_ozetim, dernek_yk_*,
   dernek_yayin_*, dernek_aidat_*, dernek_vitrin_al, dernek_toplanti_*, dernek_oylama_*, dernek_imza*).
   - Dernek sayfası (dernek_vitrini.js detayCiz) #dmKap'ı koyar → dmDernekCiz(d): teklif, canlı toplantı, bölümler.
   - Dernekler ana sayfası #dmKok'u koyar → dmKokCiz(): bana gelen kurul teklifi, yanıtımı bekleyen kampanya, vitrin, Kampanyalar, Yayınlar.
   - Bölümler: Yönetim kurulu · Gündem (toplantı + oylama) · Yayınlar · İmza kampanyaları · Aidat ve tanıtım. Sohbet: dernek:<id>, dyk:<id>.
   - Randevu: ayrı sistem yok; "Randevu ve Ziyaret" (randevu.js) kullanılır.
   Yetki sunucudadır; ekran yalnız gösterir. Sunucu yoksa hiçbir şey görünmez. Metinlerde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_DERNEK_MERKEZI) return;
  window.SO_DERNEK_MERKEZI = true;

  var S = { yok: false, m: {}, ozet: null, ozetT: 0 };
  var ALAN_AD = { mali: 'Aidat ve tanıtım', yayin: 'Yayınlar', protokol: 'İmza kampanyası', toplanti: 'Toplantı ve oylama', teskilat: 'İl başkanları' };
  var YTUR = { bulten: ['Bülten', ''], rapor: ['Rapor', 'mavi'], odul: ['Ödül', 'altin'] };
  var SONUC = { olumlu: ['Olumlu karşılandı', 'yesil'], degerlendirilecek: ['Değerlendirmeye alındı', 'altin'], olumsuz: ['Kabul edilmedi', 'kirmizi'] };
  var KALEM = { bagis: 'Bağışlar', aidat: 'Üye aidatları', tanitim: 'Tanıtım', sube: 'Şube açılışları', kurulus: 'Kuruluş', kampanya: 'Kampanyalar', proje: 'Projeler', destek: 'Üye yardımları' };

  /* ---------------------------------------------------------------- yardımcılar */
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function dizi(v) { return Array.isArray(v) ? v : []; }
  function say(v) { return Math.max(0, Number(v) || 0).toLocaleString('tr-TR', { maximumFractionDigits: 0 }); }
  function para(v) { return say(v) + ' ₺'; }
  function rpc(f, a) { return API.rpc(f, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (e) { return m; } }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function ms(t) { return t ? new Date(t).getTime() : 0; }
  function iki(n) { return String(n).padStart(2, '0'); }
  function zmn(t) { var p = trParca(ms(t)); return p.g + ' ' + AYLAR[p.a - 1] + ' ' + iki(+p.s) + ':' + iki(+p.d); }
  function kalan(m) {
    if (m <= 0) return 'şimdi'; var d = Math.max(1, Math.floor(m / 60000)); if (d < 60) return d + ' dakika';
    var s = Math.floor(d / 60); if (s < 24) return s + ' saat'; return Math.floor(s / 24) + ' gün' + (s % 24 ? ' ' + (s % 24) + ' saat' : '');
  }
  function no() { try { return D._ekranNo; } catch (e) { return 0; } }
  // Oyuncunun kendi işleminden sonra ekranı yeniler. yenidenCiz kullanılmaz: kesintisiz_ekran.js onu otomatik tazeleme sayıp dokunuştan sonraki 4 sn erteler.
  function tazele() { var f = D.yigin[D.yigin.length - 1]; if (f) f(); else EKRAN[D.sekme](); }
  function kapat() { try { modalKapat(); } catch (e) {} }
  function modYetki() { try { var y = D.durum.profil.yetkiler || {}; return !!(D.durum.profil.yonetici || y.yonetici || dizi(y.liste).indexOf('sikayet') >= 0); } catch (e) { return false; } }
  function yetkim(m, a) { return dizi(m && m.alanlarim).indexOf(a) >= 0; }
  function ykde(m) { return !!m && (m.rolum === 'baskan' || m.rolum === 'yonetim'); }
  function av(kad, b) { try { if (typeof portre === 'function') return portre(kad, null, b || 40); } catch (e) {} return ''; }

  function svg(p) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + p + '</svg>'; }
  var IK = {
    sohbet: svg('<path d="M4 5h16v11H9l-5 4z"/>'), kurul: svg('<circle cx="12" cy="7" r="3"/><circle cx="5" cy="10" r="2"/><circle cx="19" cy="10" r="2"/><path d="M6 20a6 6 0 0 1 12 0M2 18a3.5 3.5 0 0 1 3-3.5M22 18a3.5 3.5 0 0 0-3-3.5"/>'),
    gundem: svg('<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>'), yayin: svg('<path d="M4 4h13v16H6a2 2 0 0 1-2-2z"/><path d="M17 8h3v10a2 2 0 0 1-2 2M8 8h5M8 12h5M8 16h3"/>'),
    imza: svg('<path d="M4 20h16M6 16l1-4 8-8 3 3-8 8z"/>'), kasa: svg('<rect x="3" y="6" width="18" height="13" rx="2"/><path d="M3 10h18M7 15h3"/>'),
    randevu: svg('<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>'), ok: svg('<path d="m9 6 6 6-6 6"/>'), kilit: svg('<rect x="5" y="11" width="14" height="10" rx="2"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>')
  };

  function stil() {
    if (document.getElementById('dmStil')) return;
    var s = document.createElement('style'); s.id = 'dmStil';
    s.textContent = [
      '#dmKap:empty,#dmKok:empty{display:none}#dmKap,#dmKok{margin:0 0 14px}',
      '.dm-bas{display:flex;align-items:center;justify-content:space-between;gap:10px;margin:18px 2px 9px}.dm-bas h3{margin:0;font-size:17px;font-weight:850}.dm-bas small{font-size:13px;color:var(--mut)}',
      '.dm-iz{display:grid;grid-template-columns:1fr 1fr;gap:8px}',
      '.dm-kr{display:flex;flex-direction:column;align-items:flex-start;gap:8px;min-width:0;min-height:98px;box-sizing:border-box;padding:12px;border-radius:16px;border:1px solid var(--line2);background:var(--panel);color:var(--txt);font:inherit;text-align:left;cursor:pointer;position:relative}',
      '.dm-kr:active,.dm-b:active{transform:scale(.985)}.dm-kr i{width:34px;height:34px;border-radius:11px;display:grid;place-items:center;background:rgba(223,127,69,.18);color:#f2b38e}.dm-kr i svg{width:19px;height:19px}',
      '.dm-kr span{min-width:0;max-width:100%}.dm-kr b{display:block;font-size:15px;line-height:1.25;overflow-wrap:anywhere}.dm-kr small{display:block;margin-top:2px;font-size:13px;line-height:1.35;color:var(--mut);overflow-wrap:anywhere}',
      '.dm-n{position:absolute;top:12px;right:12px;min-width:22px;height:22px;box-sizing:border-box;padding:0 6px;border-radius:11px;background:#e8283c;color:#fff;font-size:12.5px;font-weight:800;line-height:22px;text-align:center}',
      '.dm-k{background:var(--panel);border:1px solid var(--line2);border-radius:16px;padding:14px;margin-bottom:10px;color:var(--txt)}.dm-k.vurgu{border-color:rgba(241,195,91,.6);background:linear-gradient(150deg,rgba(241,195,91,.13),transparent 60%),var(--panel)}.dm-k.canli{border-color:rgba(240,69,75,.7)}',
      '.dm-k h4{margin:7px 0 0;font-size:16.5px;font-weight:800;line-height:1.3;overflow-wrap:anywhere}.dm-k p{margin:7px 0 0;font-size:14.5px;line-height:1.5;color:var(--txt2);white-space:pre-line;overflow-wrap:anywhere}.dm-k p.k{font-size:13.5px;color:var(--mut)}',
      '.dm-ust{display:flex;align-items:center;gap:7px;flex-wrap:wrap}.dm-ust time{margin-left:auto;font-size:13px;color:var(--mut)}',
      '.dm-rz{display:inline-flex;align-items:center;padding:4px 9px;border-radius:999px;font-size:12.5px;font-weight:800;background:rgba(255,255,255,.08);color:var(--txt2)}.dm-rz.altin{background:rgba(241,195,91,.18);color:#f3d48a}.dm-rz.yesil{background:rgba(52,201,138,.18);color:#7fe0b3}.dm-rz.kirmizi{background:rgba(240,69,75,.18);color:#ff9ea3}.dm-rz.mavi{background:rgba(90,169,230,.18);color:#9fd0f5}',
      '.dm-b{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;box-sizing:border-box;min-height:48px;margin-top:10px;padding:11px 14px;border:0;border-radius:13px;background:#df7f45;color:#2a1206;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;text-align:center;cursor:pointer;overflow-wrap:anywhere}',
      '.dm-b[disabled]{opacity:.55}.dm-b.iki{background:rgba(255,255,255,.08);color:var(--txt);border:1px solid var(--line2)}.dm-b.kir{background:transparent;color:#ff8a8f;border:1px solid rgba(240,69,75,.5)}',
      '.dm-tk{flex:none;min-height:44px;padding:0 15px;border-radius:999px;border:1px solid var(--line2);background:rgba(255,255,255,.07);color:var(--txt);font:inherit;font-size:14px;font-weight:800;cursor:pointer}.dm-tk.on{background:rgba(52,201,138,.16);color:#7fe0b3}',
      '.dm-bos{padding:20px 16px;border:1px dashed var(--line2);border-radius:14px;text-align:center;color:var(--mut);font-size:14.5px;line-height:1.5;margin-bottom:10px}',
      '.dm-ks{display:flex;align-items:center;gap:11px;padding:11px 0;border-top:1px solid var(--line)}.dm-ks:first-child{border-top:0}.dm-ks>span{flex:1;min-width:0}.dm-ks b{display:block;font-size:15.5px;line-height:1.3;overflow-wrap:anywhere}.dm-ks small{display:block;font-size:13.5px;line-height:1.4;color:var(--mut);overflow-wrap:anywhere}.dm-ks .dm-tk{padding:0 12px}',
      '.dm-cb{height:9px;border-radius:9px;background:rgba(255,255,255,.09);overflow:hidden;margin:11px 0 6px}.dm-cb i{display:block;height:100%;border-radius:9px;background:linear-gradient(90deg,#df7f45,#f3b06d)}.dm-ca{display:flex;justify-content:space-between;gap:10px;font-size:13.5px;color:var(--mut)}.dm-ca b{color:var(--txt)}',
      '.dm-oy{position:relative;display:flex;align-items:center;justify-content:space-between;gap:10px;width:100%;box-sizing:border-box;min-height:46px;margin-top:8px;padding:10px 13px;border-radius:12px;border:1px solid var(--line2);background:rgba(255,255,255,.04);color:var(--txt);font:inherit;font-size:15px;text-align:left;overflow:hidden}.dm-oy>i{position:absolute;left:0;top:0;bottom:0;background:rgba(223,127,69,.25)}.dm-oy>*:not(i){position:relative;min-width:0;overflow-wrap:anywhere}.dm-oy.sen{border-color:#df7f45}button.dm-oy{cursor:pointer}',
      '.dm-yn{margin-top:11px;padding:10px 12px;border-left:3px solid #df7f45;border-radius:0 11px 11px 0;background:rgba(223,127,69,.09);font-size:14.5px;line-height:1.5;overflow-wrap:anywhere;white-space:pre-line}',
      '.dm-vt{display:flex;gap:9px;overflow-x:auto;scrollbar-width:none;margin:0 -16px;padding:0 16px 4px}.dm-vt::-webkit-scrollbar{display:none}.dm-vt button{flex:0 0 78%;max-width:300px;box-sizing:border-box;padding:14px;border-radius:16px;border:1px solid rgba(241,195,91,.4);background:linear-gradient(145deg,#4a2a1c,#1d2550);color:#fff;font:inherit;text-align:left;cursor:pointer}.dm-vt b{display:block;font-size:16px;line-height:1.3;overflow-wrap:anywhere}.dm-vt em{display:block;margin-top:5px;font-style:normal;font-size:14.5px;line-height:1.4;overflow-wrap:anywhere}.dm-vt small{display:block;margin-top:7px;font-size:13px;opacity:.8}',
      '.dm-f label{display:block;margin:14px 0 6px;font-size:15px;font-weight:700}.dm-f input,.dm-f select,.dm-f textarea{display:block;width:100%;min-width:0;box-sizing:border-box;padding:13px 14px;border-radius:12px;border:1px solid var(--line2);background:var(--bg);color:var(--txt);font:inherit;font-size:16px;line-height:1.4;color-scheme:dark}.dm-f textarea{min-height:120px;resize:vertical}.dm-f select option{background:#141a38;color:#fff}.dm-f input::placeholder,.dm-f textarea::placeholder{color:rgba(190,200,235,.6)}',
      '.dm-f .ip{display:block;margin-top:6px;font-size:14px;line-height:1.45;color:var(--mut)}.dm-f label.dm-se,.dm-se{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:50px;margin:0 0 7px;padding:9px 12px;border-radius:12px;border:1px solid var(--line2);background:rgba(255,255,255,.04);font-weight:400;cursor:pointer}.dm-f .dm-se input{width:22px;height:22px;flex:none;margin:0;padding:0;accent-color:#df7f45}.dm-se span{min-width:0;flex:1}.dm-se b{display:block;font-size:15px;overflow-wrap:anywhere}.dm-se small{display:block;font-size:13.5px;color:var(--mut);overflow-wrap:anywhere}',
      '.dm-ht{min-height:20px;margin-top:10px;font-size:14.5px;line-height:1.45;color:#ff9ea3}.dm-ht:empty{display:none}.dm-h3{margin:0;font-size:19px;font-weight:850;line-height:1.3;overflow-wrap:anywhere}.dm-p{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:var(--mut)}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- veri ve ekran iskeleti */
  function yukle(id) {
    return rpc('dernek_merkez', { p_dernek: id }).then(function (v) { if (v && v.id) S.m[id] = v; return v; }, function (err) {
      if (/could not find|schema cache|404|dernek_merkez\(/i.test(String(err && err.message))) S.yok = true; throw err;
    });
  }
  function dAd(id) { try { if (D._stk && Number(D._stk.id) === Number(id)) return D._stk.ad; } catch (e) {} return ''; }
  var BOLUM = { kurul: ['Yönetim kurulu', kurulHtml], gundem: ['Dernek gündemi', gundemHtml], yayin: ['Dernek yayınları', yayinHtml], imza: ['İmza kampanyaları', imzaHtml], mali: ['Aidat ve tanıtım', maliHtml] };
  function bolumAc(id, b) { kapat(); ekranAc(function () { return bolumCiz(id, b); }); }
  window.dmBolumAc = function (id, b) { if (BOLUM[b]) bolumAc(Number(id), b); };
  function bolumYaz(id, b) {
    var k = document.getElementById('dmEkran'), m = S.m[id];
    if (!k || !m || k.getAttribute('data-id') !== String(id) || k.getAttribute('data-b') !== b) return;
    var ad = dAd(id); k.innerHTML = (ad ? '<p class="dm-p" style="margin:0 2px 12px">' + esc(ad) + '</p>' : '') + BOLUM[b][1](m);
  }
  function bolumCiz(id, b) {
    stil();
    iskelet(BOLUM[b][0], '<div id="dmEkran" data-id="' + id + '" data-b="' + b + '"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    if (S.m[id]) bolumYaz(id, b);
    var n = no();
    return yukle(id).then(function () { if (n === no()) bolumYaz(id, b); }, function (err) {
      var k = document.getElementById('dmEkran'); if (n === no() && k && !S.m[id]) k.innerHTML = '<div class="dm-bos">' + esc(hataYaz(err)) + '</div>';
    });
  }
  function yeniVeri(v) {                       // işlem sonrası sunucunun döndürdüğü güncel dernek_merkez
    if (!v || !v.id) return; S.m[v.id] = v;
    var k = document.getElementById('dmEkran'); if (k && k.getAttribute('data-id') === String(v.id)) bolumYaz(v.id, k.getAttribute('data-b'));
    dKapYaz(v.id);
  }
  function calistir(b, f, mesaj, sonra) {      // düğme kilidi + hata + başarı mesajı
    if (b && b.disabled) return Promise.resolve();
    if (b) b.disabled = true;
    var md = b && b.closest && b.closest('.modal'), ht = md && md.querySelector('.dm-ht'); if (ht) ht.textContent = '';
    return Promise.resolve().then(f).then(function (v) {
      if (b) b.disabled = false; if (md) kapat(); if (mesaj) tst(mesaj); if (sonra) sonra(v); else yeniVeri(v); return v;
    }, function (err) { if (b) b.disabled = false; if (ht) { ht.textContent = hataYaz(err); ht.scrollIntoView({ block: 'nearest' }); } else tst(hataYaz(err), true); });
  }
  function form(baslik, alt, ic, dugme, gonder) {
    stil();
    var a = modal('<h3 class="dm-h3">' + baslik + '</h3>' + (alt ? '<p class="dm-p">' + alt + '</p>' : '') + '<div class="dm-f">' + ic + '</div><div class="dm-ht" role="alert"></div>' +
      '<button type="button" class="dm-b" data-dm-gonder>' + dugme + '</button><button type="button" class="dm-b iki" data-dm-kapat>Vazgeç</button>'), md = a.querySelector('.modal');
    md.querySelector('[data-dm-kapat]').onclick = kapat;
    md.querySelector('[data-dm-gonder]').onclick = function () { gonder(md, this); };
    return md;
  }
  function val(md, s) { var e = md.querySelector(s); return e ? String(e.value).trim() : ''; }
  function sec(id, l, v) { return '<select id="' + id + '">' + l.map(function (x) { return '<option value="' + esc(x[0]) + '"' + (String(x[0]) === String(v) ? ' selected' : '') + '>' + esc(x[1]) + '</option>'; }).join('') + '</select>'; }

  /* ---------------------------------------------------------------- dernek sayfası */
  function teklifKart(t, dernekAd) {
    return '<div class="dm-k vurgu"><div class="dm-ust"><span class="dm-rz altin">Yönetim kurulu teklifi</span><time>' + kalan(ms(t.son) - an()) + ' kaldı</time></div>' +
      '<h4>' + (dernekAd ? esc(dernekAd) + ': ' : '') + esc(t.gorev_ad) + '</h4><p>' + esc(t.teklif_eden) + ' seni yönetim kuruluna davet ediyor.</p>' + (t.mesaj ? '<div class="dm-yn">' + esc(t.mesaj) + '</div>' : '') +
      '<button type="button" class="dm-b" data-dm="teklif-kabul" data-id="' + t.id + '">Kabul et</button><button type="button" class="dm-b kir" data-dm="teklif-red" data-id="' + t.id + '">Kabul etme</button></div>';
  }
  function kare(ik, ad, alt, ey, id, n) {
    return '<button type="button" class="dm-kr" data-dm="' + ey + '" data-id="' + id + '"><i>' + IK[ik] + '</i>' + (n > 0 ? '<em class="dm-n" style="font-style:normal" aria-label="' + n + ' yeni">' + (n > 98 ? '99+' : n) + '</em>' : '') + '<span><b>' + ad + '</b><small>' + alt + '</small></span></button>';
  }
  function dKapYaz(id) {
    var k = document.getElementById('dmKap'), m = S.m[id]; if (!k || !m || k.getAttribute('data-id') !== String(id)) return;
    var d = (D._stk && Number(D._stk.id) === Number(id)) ? D._stk : {}, h = '';
    if (d.kapali) { k.innerHTML = ''; return; }
    if (m.kurul.teklifim) h += teklifKart(m.kurul.teklifim);
    dizi(m.toplantilar).filter(function (x) { return x.canli; }).forEach(function (x) { h += toplantiKart(x, m); });
    h += '<div class="dm-bas"><h3>Dernek Merkezi</h3><button type="button" class="dm-tk' + (m.takip.ben ? ' on' : '') + '" data-dm="takip" data-id="' + id + '" aria-pressed="' + !!m.takip.ben + '">' + (m.takip.ben ? 'Takiptesin' : 'Takip et') + (m.takip.sayi > 0 ? ' · ' + say(m.takip.sayi) : '') + '</button></div><div class="dm-iz">';
    var acik = dizi(m.oylamalar).filter(function (x) { return !x.bitti && x.oyum == null && x.oy_hakki; }).length, top = dizi(m.toplantilar).filter(function (x) { return !x.bitti; }).length;
    var kamp = dizi(m.imza).filter(function (x) { return x.durum === 'acik'; })[0];
    if (m.sohbet) h += kare('sohbet', 'Dernek sohbeti', 'Yalnız üyeler görür', 'sohbet', id, m.sohbet.okunmamis);
    if (m.sohbet && m.sohbet.yk_kanal) h += kare('kilit', 'Yönetim odası', 'Başkan ve kurul', 'yksohbet', id, m.sohbet.yk_okunmamis);
    if (m.rolum) h += kare('gundem', 'Gündem', acik ? acik + ' oylama oyunu bekliyor' : top ? top + ' toplantı planlı' : 'Toplantılar ve oylamalar', 'b:gundem', id, acik);
    h += kare('kurul', 'Yönetim kurulu', dizi(m.kurul.liste).filter(function (x) { return x.rol !== 'baskan'; }).length + ' / ' + m.kurul.sinir + ' üye', 'b:kurul', id);
    h += kare('yayin', 'Yayınlar', dizi(m.yayinlar).length ? 'Bülten, rapor, ödül' : yetkim(m, 'yayin') ? 'İlk bülteni yayımla' : 'Henüz yayın yok', 'b:yayin', id);
    h += kare('imza', 'İmza kampanyaları', kamp ? say(kamp.imza) + ' / ' + say(kamp.hedef) + ' imza' : yetkim(m, 'protokol') ? 'Kampanya başlat' : 'Açık kampanya yok', 'b:imza', id);
    if (m.rolum) h += kare('kasa', yetkim(m, 'mali') ? 'Aidat ve tanıtım' : 'Aidat', m.mali.aidat > 0 ? (m.mali.odedim ? 'Bu hafta ödedin' : 'Haftalık ' + para(m.mali.aidat)) : 'Aidat yok', 'b:mali', id);
    if (typeof window.randevuAc === 'function') h += ykde(m) ? kare('randevu', 'Görüşme iste', 'Makamdan dernek adına', 'randevu', id) : d.baskan ? kare('randevu', 'Başkanla görüş', 'Dernek başkanından randevu', 'basrandevu', id) : '';
    k.innerHTML = h + '</div>';
  }
  window.dmDernekCiz = function (d) {
    var k = document.getElementById('dmKap'); if (!k || !d || S.yok) return;
    var id = Number(d.id); k.setAttribute('data-id', id); stil();
    if (S.m[id]) dKapYaz(id);
    yukle(id).then(function () { dKapYaz(id); }, function () {});
  };

  /* ---------------------------------------------------------------- Dernekler ana sayfası */
  function ozetAl(zorla) {
    if (!zorla && S.ozet && Date.now() - S.ozetT < 30000) return Promise.resolve(S.ozet);
    return rpc('dernek_ozetim').then(function (v) { if (v && typeof v === 'object') { S.ozet = v; S.ozetT = Date.now(); } return S.ozet; });
  }
  function kokYaz() {
    var k = document.getElementById('dmKok'), o = S.ozet; if (!k || !o) return;
    var im = dizi(o.imza), h = dizi(o.teklifler).map(function (t) { return teklifKart(t, t.dernek && t.dernek.ad); }).join('');
    im.filter(function (x) { return x.yanitlayabilir; }).forEach(function (x) { h += imzaKart(x, true); });
    if (dizi(o.vitrin).length) h += '<div class="dm-bas"><h3>Tanıtımdaki dernekler</h3></div><div class="dm-vt">' + o.vitrin.map(function (v) {
      return '<button type="button" data-dm="dernek" data-id="' + v.dernek.id + '"><b>' + esc(v.dernek.ad) + '</b><em>' + esc(v.slogan) + '</em><small>' + say(v.uye) + ' üye' + (v.uyesiyim ? ' · Üyesin' : '') + '</small></button>'; }).join('') + '</div>';
    var ac = im.filter(function (x) { return x.durum === 'acik'; }), imzasiz = ac.filter(function (x) { return !x.imzaladim; }).length;
    h += '<div class="dm-iz" style="margin-top:12px">' + kare('imza', 'Kampanyalar', ac.length ? ac.length + ' açık imza kampanyası' : 'Açık kampanya yok', 'kampanyalar', 0, imzasiz) + kare('yayin', 'Yayınlar', 'Bülten, rapor ve ödüller', 'yayinlar', 0) + '</div>';
    k.innerHTML = h;
  }
  window.dmKokCiz = function () {
    if (S.yok || !document.getElementById('dmKok')) return; stil(); kokYaz();
    ozetAl(false).then(kokYaz, function (err) { if (/could not find|schema cache|404/i.test(String(err && err.message))) S.yok = true; });
  };
  function kampanyalarCiz() {
    stil(); iskelet('İmza kampanyaları', '<div id="dmKampanya"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    var yaz = function () {
      var k = document.getElementById('dmKampanya'), l = dizi(S.ozet && S.ozet.imza); if (!k) return;
      var a = l.filter(function (x) { return x.durum === 'acik'; }), b = l.filter(function (x) { return x.durum !== 'acik'; });
      k.innerHTML = '<p class="dm-p" style="margin:0 2px 12px">Hedefe ulaşan kampanya muhatabına teslim edilir; verdiği yanıt burada herkese görünür.</p>' +
        (a.length ? a.map(function (x) { return imzaKart(x, true); }).join('') : '<div class="dm-bos">Şu an açık imza kampanyası yok. Dernek yönetimleri dernek sayfasından başlatabilir.</div>') +
        (b.length ? '<div class="dm-bas"><h3>Teslim edilenler</h3></div>' + b.map(function (x) { return imzaKart(x, true); }).join('') : '');
    };
    if (S.ozet) yaz();
    var n = no(); return ozetAl(true).then(function () { if (n === no()) yaz(); }, function (err) { tst(hataYaz(err), true); });
  }
  window.dernekKampanyalariAc = function () { ekranAc(kampanyalarCiz); };
  function yayinlarCiz(id) {
    stil(); iskelet('Dernek yayınları', '<div id="dmYayinlar"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    var n = no(), son = null, k = document.getElementById('dmYayinlar');
    function getir(ilk) {
      return rpc('dernek_yayinlar', { p_dernek: id || null, p_once: ilk ? null : son, p_limit: 20 }).then(function (l) {
        if (n !== no() || !document.body.contains(k)) return; l = dizi(l); if (ilk) k.innerHTML = ''; var e = k.querySelector('[data-dm-daha]'); if (e) e.remove();
        if (ilk && !l.length) { k.innerHTML = '<div class="dm-bos">Henüz yayın yok. Dernekler bülten, rapor ve ödül yayımladığında burada görünür.</div>'; return; }
        if (l.length) son = l[l.length - 1].id;
        k.insertAdjacentHTML('beforeend', l.map(function (y) { return yayinKart(y, true); }).join('') + (l.length >= 20 ? '<button type="button" class="dm-b iki" data-dm-daha>Daha eski yayınlar</button>' : ''));
        var d = k.querySelector('[data-dm-daha]'); if (d) d.onclick = function () { d.disabled = true; getir(false); };
      }, function (err) { if (n === no()) { if (ilk) k.innerHTML = '<div class="dm-bos">' + esc(hataYaz(err)) + '</div>'; else tst(hataYaz(err), true); } });
    }
    return getir(true);
  }

  /* ---------------------------------------------------------------- yönetim kurulu */
  function kurulHtml(m) {
    var l = dizi(m.kurul.liste), b = m.baskan_mi, t = dizi(m.kurul.teklifler), n = l.filter(function (x) { return x.rol !== 'baskan'; }).length;
    var h = '<div class="dm-bas" style="margin-top:0"><h3>Kurul</h3><small>' + n + ' / ' + m.kurul.sinir + ' üye</small></div><div class="dm-k">' + l.map(function (x) {
      var ek = dizi(x.ek_alan).map(function (a) { return ALAN_AD[a] || a; });
      return '<div class="dm-ks">' + av(x.kad) + '<span><b>' + esc(x.ad) + '</b><small>' + esc(x.gorev_ad) + (x.il ? ' · ' + esc(x.il) : '') + (ek.length ? '<br>Ek yetki: ' + esc(ek.join(', ')) : '') + '</small></span>' +
        (b && x.rol !== 'baskan' ? '<button type="button" class="dm-tk" data-dm="gorev" data-id="' + m.id + '" data-kad="' + esc(x.kad) + '">Görev</button>' : '') + '</div>'; }).join('') + '</div>';
    if (b) h += '<button type="button" class="dm-b" data-dm="teklif" data-id="' + m.id + '">Kurula üye davet et</button>';
    if (t.length) h += '<div class="dm-bas"><h3>Yanıt bekleyen davetler</h3></div><div class="dm-k">' + t.map(function (x) {
      return '<div class="dm-ks">' + av(x.kad) + '<span><b>' + esc(x.ad) + '</b><small>' + esc(x.gorev_ad) + ' · ' + kalan(ms(x.son) - an()) + ' kaldı</small></span>' + (b ? '<button type="button" class="dm-tk" data-dm="teklif-geri" data-id="' + x.id + '">Geri çek</button>' : '') + '</div>'; }).join('') + '</div>';
    return h + '<div class="dm-bas"><h3>Görevler ne yapar?</h3></div><div class="dm-k">' + dizi(m.gorevler).map(function (g) { return '<div class="dm-ks"><span><b>' + esc(g.ad) + '</b><small>' + esc(g.aciklama) + '</small></span></div>'; }).join('') + '</div>';
  }
  function gorevSec(m, v) { return '<label for="dmGorev">Görevi</label>' + sec('dmGorev', dizi(m.gorevler).map(function (g) { return [g.kod, g.ad]; }), v || 'uye') + '<small class="ip" id="dmGorevAc"></small>'; }
  function gorevAciklama(md, m) { var s = md.querySelector('#dmGorev'), a = md.querySelector('#dmGorevAc'), f = function () { var g = dizi(m.gorevler).filter(function (x) { return x.kod === s.value; })[0]; a.textContent = g ? g.aciklama : ''; }; s.addEventListener('change', f); f(); }
  function teklifForm(id) {
    var m = S.m[id]; if (!m) return; var kad = null;
    var md = form('Kurula üye davet et', 'Oyuncu 72 saat içinde yanıtlar. Derneğe üye değilse kabul edince üye de olur.', '<label for="dmAra">Oyuncu</label><input id="dmAra" autocomplete="off" placeholder="Adını ya da kullanıcı adını yaz"><div id="dmSonuc" style="margin-top:8px"></div>' + gorevSec(m) +
      '<label for="dmMesaj">Mesaj (isteğe bağlı)</label><textarea id="dmMesaj" maxlength="300" style="min-height:80px" placeholder="Neden kurulda olmasını istiyorsun?"></textarea>', 'Daveti gönder', function (md, b) {
      if (!kad) { md.querySelector('.dm-ht').textContent = 'Önce listeden bir oyuncu seç.'; return; }
      calistir(b, function () { return rpc('dernek_yk_teklif_gonder', { p_dernek: id, p_kad: kad, p_gorev: val(md, '#dmGorev'), p_mesaj: val(md, '#dmMesaj') || null }); }, 'Davet gönderildi.');
    });
    gorevAciklama(md, m); aramaBagla(md, '#dmAra', '#dmSonuc', 'kisi', null, function (x) { kad = x ? x.ref : null; });
  }
  function gorevForm(id, kad) {
    var m = S.m[id], x = m && dizi(m.kurul.liste).filter(function (u) { return u.kad === kad; })[0]; if (!x) return;
    var md = form(esc(x.ad), 'Görevini ve ek yetkilerini belirle.', gorevSec(m, x.gorev) + '<label>Ek yetkiler</label><div>' + Object.keys(ALAN_AD).map(function (a) {
      return '<label class="dm-se"><input type="checkbox" value="' + a + '"' + (dizi(x.ek_alan).indexOf(a) >= 0 ? ' checked' : '') + '><span><b>' + ALAN_AD[a] + '</b></span></label>'; }).join('') + '</div><small class="ip">Görevin kendi yetkileri zaten açıktır; buradan yalnız fazladan yetki verirsin.</small>', 'Kaydet', function (md, b) {
      var ek = [].map.call(md.querySelectorAll('.dm-se input:checked'), function (c) { return c.value; });
      calistir(b, function () { return rpc('dernek_yk_gorev_ver', { p_dernek: id, p_kad: kad, p_gorev: val(md, '#dmGorev'), p_ek: ek }); }, 'Görev güncellendi.');
    });
    gorevAciklama(md, m);
  }

  /* ---------------------------------------------------------------- gündem: toplantı ve oylama */
  function toplantiKart(x, m) {
    return '<div class="dm-k' + (x.canli ? ' canli' : '') + '"><div class="dm-ust"><span class="dm-rz ' + (x.canli ? 'kirmizi' : x.bitti ? '' : 'yesil') + '">' + (x.canli ? 'Toplantı sürüyor' : x.bitti ? 'Bitti' : 'Planlı') + '</span><span class="dm-rz">' + (x.tur === 'yk' ? 'Yönetim kurulu' : 'Bütün üyeler') + '</span></div><h4>' + esc(x.baslik) + '</h4>' +
      '<p class="k">' + zmn(x.bas) + ' · ' + Math.round((ms(x.bit) - ms(x.bas)) / 60000) + ' dakika' + (x.canli || x.bitti ? ' · ' + say(x.katilim) + ' katılımcı' : '') + '</p>' + (x.gundem ? '<p>' + esc(x.gundem) + '</p>' : '') +
      (x.canli ? '<button type="button" class="dm-b" data-dm="salon" data-id="' + x.id + '">Salona gir</button>' : '') +
      (!x.canli && !x.bitti ? '<p class="k">Salon, toplantıdan 5 dakika önce açılır.</p>' + (yetkim(m, 'toplanti') ? '<button type="button" class="dm-b kir" data-dm="toplanti-iptal" data-id="' + x.id + '">Toplantıyı iptal et</button>' : '') : '') + '</div>';
  }
  function oylamaKart(x) {
    var s = dizi(x.sonuc), top = Number(x.toplam) || 0, goster = Array.isArray(x.sonuc), oyver = x.oy_hakki && x.oyum == null && !x.bitti;
    return '<div class="dm-k"><div class="dm-ust"><span class="dm-rz ' + (x.bitti ? '' : 'altin') + '">' + (x.bitti ? 'Sonuçlandı' : 'Oylama açık') + '</span><span class="dm-rz">' + (x.kapsam === 'yk' ? 'Yönetim kurulu' : 'Bütün üyeler') + '</span>' + (x.sonuc_kapali == null ? '' : '<span class="dm-rz">Sonuç: ' + (x.sonuc_kapali ? 'yalnız yönetim' : 'herkese açık') + '</span>') + '</div><h4>' + esc(x.soru) + '</h4>' +
      dizi(x.secenekler).map(function (o, i) {
        if (oyver) return '<button type="button" class="dm-oy" data-dm="oy" data-id="' + x.id + '" data-s="' + (i + 1) + '"><span>' + esc(o) + '</span>' + (goster ? '<b>' + say(s[i]) + ' oy</b>' : '') + '</button>';
        var y = goster && top ? Math.round(100 * (Number(s[i]) || 0) / top) : 0;
        return '<div class="dm-oy' + (x.oyum === i + 1 ? ' sen' : '') + '"><i style="width:' + y + '%"></i><span>' + esc(o) + (x.oyum === i + 1 ? ' (oyun)' : '') + '</span>' + (goster ? '<b>%' + y + ' · ' + say(s[i]) + '</b>' : '') + '</div>';
      }).join('') + '<p class="k">' + say(top) + ' oy · ' + (x.bitti ? zmn(x.bit) + ' tarihinde bitti' : 'bitmesine ' + kalan(ms(x.bit) - an())) + (x.sonuc_kapali ? ' · sonucu yalnız dernek yönetimi görür' : '') + '</p></div>';
  }
  function gundemHtml(m) {
    if (!m.rolum) return '<div class="dm-bos">Derneğin gündemini yalnız üyeler görür.</div>';
    var y = yetkim(m, 'toplanti'), t = dizi(m.toplantilar).slice().sort(function (a, b) { return (a.bitti - b.bitti) || (a.bitti ? ms(b.bas) - ms(a.bas) : ms(a.bas) - ms(b.bas)); }), o = dizi(m.oylamalar);
    return '<div class="dm-bas" style="margin-top:0"><h3>Toplantılar</h3></div>' + (t.length ? t.map(function (x) { return toplantiKart(x, m); }).join('') : '<div class="dm-bos">Planlanmış toplantı yok.</div>') +
      (y ? '<button type="button" class="dm-b" data-dm="toplanti" data-id="' + m.id + '">Toplantı planla</button>' : '') +
      '<div class="dm-bas"><h3>Oylamalar</h3></div>' + (o.length ? o.map(oylamaKart).join('') : '<div class="dm-bos">Açık oylama yok.</div>') + (y ? '<button type="button" class="dm-b" data-dm="oylama" data-id="' + m.id + '">Oylama aç</button>' : '');
  }
  function toplantiForm(id) {
    var v = trParca(Math.ceil((an() + 30 * 60000) / 300000) * 300000), g = [], s = [], d = [], i, p;
    for (i = 0; i <= 6; i++) { p = trParca(an() + i * 864e5); g.push([p.y + '-' + iki(p.a) + '-' + iki(p.g), (i === 0 ? 'Bugün · ' : i === 1 ? 'Yarın · ' : '') + p.g + ' ' + AYLAR[p.a - 1]]); }
    for (i = 0; i < 24; i++) s.push([iki(i), iki(i)]); for (i = 0; i < 60; i += 5) d.push([iki(i), iki(i)]);
    form('Toplantı planla', 'Katılacaklara bildirim gider. Toplantı saatinde sohbet odasında buluşursunuz; katılanlar yoklamaya yazılır.', '<label for="dmTur">Kimler katılsın?</label>' + sec('dmTur', [['uye', 'Bütün üyeler'], ['yk', 'Yalnız yönetim kurulu']]) +
      '<label for="dmBaslik">Başlık</label><input id="dmBaslik" maxlength="100" autocomplete="off" placeholder="Örn. Olağan üye toplantısı"><label for="dmGun">Gün</label>' + sec('dmGun', g, v.y + '-' + iki(v.a) + '-' + iki(v.g)) + '<label for="dmSaat">Saat</label>' + sec('dmSaat', s, iki(+v.s)) + '<label for="dmDk">Dakika</label>' + sec('dmDk', d, iki(+v.d)) +
      '<label for="dmSure">Süre</label>' + sec('dmSure', [[30, '30 dakika'], [45, '45 dakika'], [60, '60 dakika'], [90, '90 dakika']], 45) + '<label for="dmMetin">Gündem maddeleri (isteğe bağlı)</label><textarea id="dmMetin" maxlength="1000"></textarea>', 'Toplantıyı planla', function (md, b) {
      calistir(b, function () { return rpc('dernek_toplanti_ac', { p_dernek: id, p_tur: val(md, '#dmTur'), p_baslik: val(md, '#dmBaslik'), p_gundem: val(md, '#dmMetin') || null, p_bas: val(md, '#dmGun') + 'T' + val(md, '#dmSaat') + ':' + val(md, '#dmDk') + ':00+03:00', p_sure: Number(val(md, '#dmSure')) }); }, 'Toplantı planlandı.');
    });
  }
  function oylamaForm(id) {
    form('Oylama aç', 'Herkes bir oy kullanır, oy değiştirilemez. Sonucu kimin göreceğini sen seçersin.', '<label for="dmKapsam">Kimler oy kullansın?</label>' + sec('dmKapsam', [['uye', 'Bütün üyeler'], ['yk', 'Yalnız yönetim kurulu']]) + '<label for="dmSoru">Soru</label><input id="dmSoru" maxlength="200" autocomplete="off" placeholder="Örn. İzmir’de şube açalım mı?">' +
      [1, 2, 3, 4, 5].map(function (n) { return '<label for="dmS' + n + '">' + n + '. seçenek' + (n > 2 ? ' (isteğe bağlı)' : '') + '</label><input id="dmS' + n + '" data-dm-secenek maxlength="60" autocomplete="off"' + (n === 1 ? ' value="Evet"' : n === 2 ? ' value="Hayır"' : '') + '>'; }).join('') +
      '<label for="dmSaat">Süre</label>' + sec('dmSaat', [[12, '12 saat'], [24, '24 saat'], [48, '48 saat'], [72, '72 saat']], 24) + '<label for="dmGizli">Sonucu kim görsün?</label>' + sec('dmGizli', [['', 'Seç…'], ['0', 'Herkese açık: bütün üyeler görür'], ['1', 'Gizli: yalnız dernek yönetimi görür']], ''), 'Oylamayı aç', function (md, b) {
      if (!val(md, '#dmGizli')) { md.querySelector('.dm-ht').textContent = 'Sonucu kimin göreceğini seç.'; return; }
      var l = [].map.call(md.querySelectorAll('[data-dm-secenek]'), function (x) { return x.value.trim(); }).filter(Boolean);
      calistir(b, function () { return rpc('dernek_oylama_ac', { p_dernek: id, p_kapsam: val(md, '#dmKapsam'), p_soru: val(md, '#dmSoru'), p_secenekler: l, p_saat: Number(val(md, '#dmSaat')), p_gizli: val(md, '#dmGizli') === '1' }); }, 'Oylama açıldı.');
    });
  }

  /* ---------------------------------------------------------------- yayınlar */
  function yayinKart(y, dernekli) {
    var t = YTUR[y.tur] || YTUR.bulten;
    return '<div class="dm-k" data-dm="yayin-oku" data-id="' + y.id + '" role="button" tabindex="0" style="cursor:pointer"><div class="dm-ust"><span class="dm-rz ' + t[1] + '">' + t[0] + (y.puan ? ' · ' + y.puan + '/10' : '') + '</span><time>' + zmn(y.zaman) + '</time></div><h4>' + esc(y.baslik) + '</h4>' +
      '<p class="k">' + (dernekli && y.dernek ? esc(y.dernek.ad) : esc(y.yazan)) + (y.hedef_ad ? ' · ' + (y.tur === 'odul' ? 'Ödülü alan: ' : 'Hakkında: ') + esc(y.hedef_ad) : '') + '</p><p>' + esc(y.metin) + (y.uzun ? '…' : '') + '</p><p class="k">' + say(y.okunma) + ' okunma · ' + say(y.alkis) + ' alkış</p></div>';
  }
  function yayinHtml(m) {
    var l = dizi(m.yayinlar);
    return (yetkim(m, 'yayin') ? '<button type="button" class="dm-b" style="margin:0 0 12px" data-dm="yayin-yaz" data-id="' + m.id + '">Yeni yayın</button>' : '') + (l.length ? l.map(function (y) { return yayinKart(y); }).join('') : '<div class="dm-bos">Derneğin henüz yayını yok.</div>') +
      (l.length >= 8 ? '<button type="button" class="dm-b iki" data-dm="yayinlar" data-id="' + m.id + '">Bütün yayınlar</button>' : '');
  }
  function yayinOkuCiz(id) {
    stil(); iskelet('Yayın', '<div id="dmYayin"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    var n = no(), k = document.getElementById('dmYayin');
    return rpc('dernek_yayin_oku', { p_id: id }).then(function (y) {
      if (n !== no() || !document.body.contains(k)) return; var t = YTUR[y.tur] || YTUR.bulten;
      k.innerHTML = '<div class="dm-k"><div class="dm-ust"><span class="dm-rz ' + t[1] + '">' + t[0] + (y.puan ? ' · Not: ' + y.puan + '/10' : '') + '</span><time>' + zmn(y.zaman) + '</time></div><h4 style="font-size:21px">' + esc(y.baslik) + '</h4><p class="k">' + esc(y.dernek && y.dernek.ad) + ' · ' + esc(y.yazan) + '</p>' + (y.hedef_ad ? '<p class="k">' + (y.tur === 'odul' ? 'Ödülü alan: ' : 'Hakkında: ') + '<b>' + esc(y.hedef_ad) + '</b></p>' : '') +
        '<p style="font-size:16px;line-height:1.6;color:var(--txt);user-select:text;-webkit-user-select:text">' + esc(y.metin) + '</p><p class="k">' + say(y.okunma) + ' okunma</p></div><button type="button" class="dm-b' + (y.alkisladim ? ' iki' : '') + '" id="dmAlkis" aria-pressed="' + !!y.alkisladim + '">' + (y.alkisladim ? 'Alkışladın' : 'Alkışla') + ' · ' + say(y.alkis) + '</button>' +
        '<button type="button" class="dm-b iki" data-dm="dernek" data-id="' + y.dernek.id + '">Derneğin sayfası</button>' + (y.kaldirabilir || y.mod ? '<button type="button" class="dm-b kir" id="dmYKal">Yayını kaldır</button>' : '');
      k.querySelector('#dmAlkis').onclick = function () { var b = this; calistir(b, function () { return rpc('dernek_yayin_alkis', { p_id: id }); }, null, function (v) { b.className = 'dm-b' + (v.alkisladim ? ' iki' : ''); b.setAttribute('aria-pressed', !!v.alkisladim); b.textContent = (v.alkisladim ? 'Alkışladın' : 'Alkışla') + ' · ' + say(v.alkis); }); };
      var kb = k.querySelector('#dmYKal'); if (kb) kb.onclick = function () {
        var modla = !y.kaldirabilir;
        form('Yayını kaldır', 'Yayın herkesten gizlenir, geri alınamaz.', modla ? '<label for="dmGer">Gerekçe</label><textarea id="dmGer" maxlength="300" placeholder="Yayımlayan bunu görür"></textarea>' : '', 'Kaldır', function (md, b) {
          calistir(b, function () { return rpc('dernek_yayin_kaldir', { p_id: id, p_gerekce: modla ? val(md, '#dmGer') : null }); }, 'Yayın kaldırıldı.', function () { S.ozetT = 0; geriGit(); });
        });
      };
    }, function (err) { if (n === no()) k.innerHTML = '<div class="dm-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function yayinForm(id) {
    var hedef = null, md = form('Yeni yayın', 'Üyelere ve takipçilere bildirim gider.', '<label for="dmTur">Tür</label>' + sec('dmTur', [['bulten', 'Bülten · günde 1'], ['rapor', 'Rapor · 3 günde 1'], ['odul', 'Ödül · 14 günde 1']]) + '<small class="ip" id="dmTurAc"></small><div id="dmHedef"></div><div id="dmPuanK" hidden><label for="dmPuan">10 üzerinden notun</label>' +
      sec('dmPuan', [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(function (n) { return [n, n + ' / 10']; }), 5) + '</div><label for="dmBaslik">Başlık</label><input id="dmBaslik" maxlength="100" autocomplete="off"><label for="dmMetin" id="dmMetinL">Metin</label><textarea id="dmMetin" style="min-height:180px"></textarea>', 'Yayımla', function (md, b) {
      var t = val(md, '#dmTur'); if (t !== 'bulten' && !hedef) { md.querySelector('.dm-ht').textContent = t === 'rapor' ? 'Raporun kimin hakkında olduğunu seç.' : 'Ödülün kime verildiğini seç.'; return; }
      calistir(b, function () { return rpc('dernek_yayin_yaz', { p_dernek: id, p_tur: t, p_baslik: val(md, '#dmBaslik'), p_metin: val(md, '#dmMetin'), p_hedef_tur: t === 'bulten' ? null : hedef.tur, p_hedef_ref: t === 'bulten' ? null : hedef.ref, p_puan: t === 'rapor' ? Number(val(md, '#dmPuan')) : null }); }, 'Yayımlandı.', function (v) { S.ozetT = 0; yeniVeri(v); });
    });
    var s = md.querySelector('#dmTur'); function degis() {
      var t = s.value; hedef = null; md.querySelector('#dmPuanK').hidden = t !== 'rapor'; md.querySelector('#dmMetinL').textContent = t === 'odul' ? 'Gerekçe' : 'Metin'; md.querySelector('#dmMetin').maxLength = t === 'odul' ? 1000 : 6000;
      md.querySelector('#dmTurAc').textContent = t === 'bulten' ? 'Derneğin haberlerini ve çalışmalarını anlat. En az 60 karakter.' : t === 'rapor' ? 'Bir makamı, kurumu, partiyi ya da oyuncuyu değerlendir ve not ver. En az 60 karakter.' : 'Bir oyuncuya, makama ya da kuruma ödül ver. Gerekçe en az 20 karakter.';
      var h = md.querySelector('#dmHedef'); h.innerHTML = ''; if (t !== 'bulten') hedefSecici(h, t === 'rapor' ? 'Kimin hakkında?' : 'Ödül kime?', true, function (x) { hedef = x; });
    } s.addEventListener('change', degis); degis();
  }

  /* ---------------------------------------------------------------- hedef seçici (makam, kurum, parti, dernek, oyuncu) */
  function listeYaz(kutu, l, sonuc) {
    kutu.innerHTML = l.length ? l.slice(0, 40).map(function (x, i) { return '<label class="dm-se"><input type="radio" name="dmHd" value="' + i + '"><span><b>' + esc(x.ad) + '</b><small>' + esc(x.tur === 'kisi' ? (x.unvan || '') + ' · @' + x.ref : (x.tur_ad ? x.tur_ad + ' · ' : '') + (x.bos ? 'Görevli yok' : x.yetkili || '')) + '</small></span></label>'; }).join('') : '<small class="ip">Sonuç bulunamadı.</small>';
    kutu.onchange = function (ev) { sonuc(l[Number(ev.target.value)] || null); };
  }
  function aramaBagla(md, giris, kutu, grup, il, sonuc) {
    var g = md.querySelector(giris), k = md.querySelector(kutu), z = null, sira = 0;
    function ara() {
      var q = g ? g.value.trim() : '', n = ++sira; sonuc(null); if (grup === 'kisi' && q.length < 2) { k.innerHTML = ''; return; }
      k.innerHTML = '<small class="ip">Aranıyor…</small>';
      rpc('randevu_muhataplar', { p_grup: grup, p_ara: q || null, p_il: il ? Number(il()) : null }).then(function (l) { if (n === sira && document.body.contains(k)) listeYaz(k, dizi(l), sonuc); }, function (err) { if (n === sira) k.innerHTML = '<small class="ip">' + esc(hataYaz(err)) + '</small>'; });
    }
    if (g) g.addEventListener('input', function () { clearTimeout(z); z = setTimeout(ara, 350); });
    if (grup !== 'kisi') ara(); return ara;
  }
  function hedefSecici(kap, baslik, kisiVar, sonuc) {
    var gr = [['devlet', 'Devlet makamları'], ['il', 'İl makamları'], ['parti', 'Partiler'], ['dernek', 'Dernekler'], ['kurum', 'Baro, sendika, gazete, TV']]; if (kisiVar) gr.unshift(['kisi', 'Oyuncu']);
    kap.innerHTML = '<label for="dmHg">' + baslik + '</label>' + sec('dmHg', gr) + '<div id="dmHi"></div><div id="dmHl" style="margin-top:8px;max-height:270px;overflow-y:auto"></div>';
    var s = kap.querySelector('#dmHg'); function ciz() {
      sonuc(null); var g = s.value, i = kap.querySelector('#dmHi'); kap.querySelector('#dmHl').innerHTML = '';
      if (g === 'il') {
        var il0 = 0; try { il0 = D.durum.profil.il_id || (D.durum.profil.il && D.durum.profil.il.id) || 0; } catch (e) {}
        i.innerHTML = '<label for="dmHil">İl</label>' + sec('dmHil', dizi(typeof VERI !== 'undefined' && VERI.iller).map(function (x) { return [x.id, x.ad]; }), il0);
        var ara = aramaBagla(kap, '#dmYok', '#dmHl', 'il', function () { return kap.querySelector('#dmHil').value; }, sonuc); kap.querySelector('#dmHil').addEventListener('change', ara);
      } else { i.innerHTML = g === 'devlet' ? '' : '<label for="dmHa">Ara</label><input id="dmHa" autocomplete="off" placeholder="' + (g === 'kisi' ? 'En az 2 harf yaz' : 'Adını yaz') + '">'; aramaBagla(kap, '#dmHa', '#dmHl', g, null, sonuc); }
    } s.addEventListener('change', ciz); ciz();
  }

  /* ---------------------------------------------------------------- imza kampanyaları */
  function imzaKart(x, dernekli) {
    var y = Math.min(100, Math.round(100 * x.imza / Math.max(1, x.hedef))), d = x.durum, s = SONUC[x.yanit_sonuc];
    var rz = d === 'acik' ? ['İmzaya açık', 'yesil'] : d === 'teslim' ? ['Teslim edildi', 'altin'] : d === 'yanitlandi' ? (s || ['Yanıtlandı', 'yesil']) : ['Hedefe ulaşmadı', ''];
    return '<div class="dm-k' + (x.yanitlayabilir ? ' vurgu' : '') + '"><div class="dm-ust"><span class="dm-rz ' + rz[1] + '">' + rz[0] + '</span>' + (d === 'acik' ? '<time>' + kalan(ms(x.bit) - an()) + ' kaldı</time>' : '') + '</div><h4>' + esc(x.baslik) + '</h4><p class="k">' + (dernekli ? esc(x.dernek && x.dernek.ad) + ' · ' : '') + 'Muhatap: ' + esc(x.muhatap_ad) + '</p><p>' + esc(x.metin) + '</p>' +
      '<div class="dm-cb"><i style="width:' + y + '%"></i></div><div class="dm-ca"><span><b>' + say(x.imza) + '</b> / ' + say(x.hedef) + ' imza</span><span>%' + y + '</span></div>' +
      (x.yanit ? '<div class="dm-yn"><b>' + esc(x.yanitlayan || x.muhatap_ad) + ' yanıtladı</b><br>' + esc(x.yanit) + '</div>' : '') +
      (d === 'acik' ? (x.imzaladim ? '<button type="button" class="dm-b iki" disabled>İmzaladın</button>' : '<button type="button" class="dm-b" data-dm="imzala" data-id="' + x.id + '">İmzala</button>') : '') +
      (x.yanitlayabilir ? '<button type="button" class="dm-b" data-dm="imza-yanit" data-id="' + x.id + '">Yanıtla</button>' : '') + (dernekli ? '<button type="button" class="dm-b iki" data-dm="dernek" data-id="' + x.dernek.id + '">Derneğin sayfası</button>' : '') +
      (modYetki() ? '<button type="button" class="dm-b kir" data-dm="imza-kaldir" data-id="' + x.id + '">Yönetim: kampanyayı kaldır</button>' : '') + '</div>';
  }
  function imzaHtml(m) {
    var l = dizi(m.imza), acik = l.some(function (x) { return x.durum === 'acik'; });
    return (yetkim(m, 'protokol') && !acik ? '<button type="button" class="dm-b" style="margin:0 0 12px" data-dm="imza-ac" data-id="' + m.id + '">Kampanya başlat</button>' : '') + (l.length ? l.map(function (x) { return imzaKart(x); }).join('') : '<div class="dm-bos">Derneğin imza kampanyası yok.</div>');
  }
  function imzaForm(id) {
    var hedef = null, md = form('İmza kampanyası başlat', 'Kampanya 7 gün açık kalır. Hedefe ulaşınca muhatabına teslim edilir, yanıtı herkese görünür.', '<div id="dmHedef"></div><label for="dmBaslik">Başlık</label><input id="dmBaslik" maxlength="120" autocomplete="off" placeholder="Örn. Okullara ücretsiz yemek"><label for="dmMetin">Talebiniz</label><textarea id="dmMetin" maxlength="2000" placeholder="Ne istiyorsunuz, neden? En az 40 karakter."></textarea><label for="dmSayi">İmza hedefi</label>' +
      sec('dmSayi', [25, 50, 100, 250, 500].map(function (n) { return [n, n + ' imza']; }), 50), 'Kampanyayı başlat', function (md, b) {
      if (!hedef) { md.querySelector('.dm-ht').textContent = 'Kampanyanın kime yapıldığını seç.'; return; }
      calistir(b, function () { return rpc('dernek_imza_ac', { p_dernek: id, p_baslik: val(md, '#dmBaslik'), p_metin: val(md, '#dmMetin'), p_muh_tur: hedef.tur, p_muh_ref: hedef.ref, p_hedef: Number(val(md, '#dmSayi')) }); }, 'Kampanya başladı.', function (v) { S.ozetT = 0; yeniVeri(v); });
    });
    hedefSecici(md.querySelector('#dmHedef'), 'Kampanya kime?', false, function (x) { hedef = x; });
  }
  function imzaYeni(v) {                       // tek kampanya değişti: açık ekranları güncelle
    S.ozetT = 0; if (S.ozet) S.ozet.imza = dizi(S.ozet.imza).map(function (x) { return v && x.id === v.id ? v : x; });
    if (v && v.dernek && S.m[v.dernek.id]) S.m[v.dernek.id].imza = dizi(S.m[v.dernek.id].imza).map(function (x) { return x.id === v.id ? v : x; });
    tazele();
  }

  /* ---------------------------------------------------------------- aidat ve tanıtım */
  function maliHtml(m) {
    var a = m.mali, y = yetkim(m, 'mali'), f = m.vitrin.fiyat, v = m.vitrin.aktif, h = '<div class="dm-k"><div class="dm-ust"><span class="dm-rz altin">Haftalık aidat</span></div><h4>' + (a.aidat > 0 ? para(a.aidat) : 'Aidat yok') + '</h4>' +
      (a.aidat > 0 ? '<p class="k">Bu hafta ' + say(a.odeyen) + ' / ' + say(a.uye) + ' üye ödedi. Aidat gönüllüdür, dernek kasasına girer.</p>' : '<p class="k">Dernek aidat istemiyor.</p>') +
      (a.aidat > 0 && m.rolum ? (a.odedim ? '<button type="button" class="dm-b iki" disabled>Bu haftanın aidatını ödedin</button>' : '<button type="button" class="dm-b" data-dm="aidat-ode" data-id="' + m.id + '">' + para(a.aidat) + ' öde</button>') : '') +
      (y ? (a.degisim_at ? '<p class="k">Aidat ' + zmn(a.degisim_at) + ' tarihinden sonra değiştirilebilir.</p>' : '<button type="button" class="dm-b iki" data-dm="aidat" data-id="' + m.id + '">Aidatı belirle</button>') : '') + '</div>';
    if (v || y) h += '<div class="dm-bas"><h3>Tanıtım</h3></div><div class="dm-k">' + (v ? '<div class="dm-ust"><span class="dm-rz ' + (v.yayinda ? 'yesil">Yayında' : 'altin">Sırada') + '</span></div><h4>' + esc(v.slogan) + '</h4><p class="k">' + (v.yayinda ? zmn(v.bit) + ' tarihine kadar yayında' : zmn(v.bas) + ' tarihinde başlar') + '</p>'
      : '<p style="margin-top:0">Derneğin, Dernekler sayfasının üstünde tanıtılır. Bedel dernek kasasından ödenir.</p><p class="k">1 gün ' + para(f['1']) + ' · 3 gün ' + para(f['3']) + ' · 7 gün ' + para(f['7']) + '</p><button type="button" class="dm-b" data-dm="vitrin" data-id="' + m.id + '">Tanıtım al</button>') + '</div>';
    if (Array.isArray(a.kalemler)) h += '<div class="dm-bas"><h3>Son 30 gün</h3><small>Yalnız kurul görür</small></div><div class="dm-k">' + (a.kalemler.length ? a.kalemler.map(function (k) { return '<div class="dm-ks"><span><b>' + esc(KALEM[k.tur] || String(k.tur || 'Diğer').replace(/_/g, ' ').replace(/^./, function (c) { return c.toLocaleUpperCase('tr-TR'); })) + '</b></span><span style="text-align:right">' + (k.gelir > 0 ? '<b style="color:#7fe0b3">+' + para(k.gelir) + '</b>' : '') + (k.gider > 0 ? '<b style="color:#ff9ea3">−' + para(k.gider) + '</b>' : '') + '</span></div>'; }).join('') : '<p style="margin:0">Hareket yok.</p>') + '</div>';
    return h;
  }
  function aidatForm(id) {
    var m = S.m[id]; form('Haftalık aidat', '100 ile 5.000 ₺ arasında, 50’nin katı olmalı. 0 yazarsan aidat kalkar. Haftada bir değiştirilebilir.', '<label for="dmTutar">Tutar (₺)</label><input id="dmTutar" type="number" inputmode="numeric" min="0" max="5000" step="50" value="' + ((m && m.mali.aidat) || 250) + '">', 'Kaydet', function (md, b) {
      calistir(b, function () { return rpc('dernek_aidat_belirle', { p_dernek: id, p_tutar: Number(val(md, '#dmTutar')) }); }, 'Aidat güncellendi.'); });
  }
  function vitrinForm(id) {
    var f = S.m[id].vitrin.fiyat; form('Tanıtım al', 'Yer doluysa sıraya girer; en geç 7 gün içinde başlar.', '<label for="dmGunS">Süre</label>' + sec('dmGunS', [[1, '1 gün · ' + para(f['1'])], [3, '3 gün · ' + para(f['3'])], [7, '7 gün · ' + para(f['7'])]]) + '<label for="dmSlogan">Tanıtım cümlesi</label><input id="dmSlogan" maxlength="90" autocomplete="off" placeholder="10 ile 90 karakter arası">', 'Kasadan öde ve yayımla', function (md, b) {
      calistir(b, function () { return rpc('dernek_vitrin_al', { p_dernek: id, p_gun: Number(val(md, '#dmGunS')), p_slogan: val(md, '#dmSlogan') }); }, 'Tanıtım alındı.', function (v) { S.ozetT = 0; yeniVeri(v); }); });
  }

  /* ---------------------------------------------------------------- dokunuşlar */
  function sohbetAc(kanal) { if (typeof window.sohbetEkrani !== 'function') return tst('Sohbet açılamadı. Uygulamayı kapatıp yeniden aç.', true); ekranAc(function () { return window.sohbetEkrani(kanal); }); }
  function sor(b, m, d, t) { return typeof onayla === 'function' ? onayla(b, m, d, t) : Promise.resolve(true); }
  var EYLEM = {
    sohbet: function (id) { if (S.m[id]) S.m[id].sohbet.okunmamis = 0; sohbetAc('dernek:' + id); }, yksohbet: function (id) { if (S.m[id]) S.m[id].sohbet.yk_okunmamis = 0; sohbetAc('dyk:' + id); },
    dernek: function (id) { if (typeof window.dvDernekAc === 'function') window.dvDernekAc(id); }, randevu: function () { window.randevuAc(); }, basrandevu: function (id) { if (D._stk && D._stk.baskan) window.randevuIste(D._stk.baskan, 'dernek:' + id); },
    kampanyalar: function () { ekranAc(kampanyalarCiz); }, yayinlar: function (id) { ekranAc(function () { return yayinlarCiz(id); }); }, 'yayin-oku': function (id) { ekranAc(function () { return yayinOkuCiz(id); }); },
    takip: function (id, b) { var m = S.m[id]; if (m) calistir(b, function () { return rpc('dernek_takip_et', { p_dernek: id, p_takip: !m.takip.ben }); }, m.takip.ben ? 'Takibi bıraktın.' : 'Takip ediyorsun. Yeni yayınlarında haber alacaksın.', function (v) { m.takip = v; dKapYaz(id); }); },
    'teklif-kabul': function (id, b) { teklifYanit(id, b, true); }, 'teklif-red': function (id, b) { sor('Teklifi reddet', 'Dernek başkanına kabul etmediğin bildirilecek.', 'Kabul etme', true).then(function (e) { if (e) teklifYanit(id, b, false); }); },
    'teklif-geri': function (id, b) { calistir(b, function () { return rpc('dernek_yk_teklif_geri', { p_teklif: id }); }, 'Davet geri çekildi.'); }, teklif: teklifForm, gorev: function (id, b) { gorevForm(id, b.getAttribute('data-kad')); },
    salon: function (id, b) { calistir(b, function () { return rpc('dernek_toplanti_katil', { p_id: id }); }, null, function (v) { if (v.canli) tst('Yoklamaya yazıldın.'); sohbetAc(v.kanal); }); },
    toplanti: toplantiForm, 'toplanti-iptal': function (id, b) { sor('Toplantıyı iptal et', 'Katılacaklara iptal bildirimi gider.', 'İptal et', true).then(function (e) { if (e) calistir(b, function () { return rpc('dernek_toplanti_iptal', { p_id: id }); }, 'Toplantı iptal edildi.'); }); },
    oylama: oylamaForm, oy: function (id, b) { var s = Number(b.getAttribute('data-s')); sor('Oyunu kullan', 'Oyun: ' + esc(b.textContent) + '. Oy değiştirilemez.', 'Oy ver').then(function (e) { if (e) calistir(b, function () { return rpc('dernek_oylama_oy', { p_id: id, p_secenek: s }); }, 'Oyun kaydedildi.'); }); },
    'yayin-yaz': yayinForm, 'imza-ac': imzaForm, imzala: function (id, b) { calistir(b, function () { return rpc('dernek_imzala', { p_id: id }); }, 'İmzan eklendi.', imzaYeni); },
    'imza-yanit': function (id) { form('Kampanyayı yanıtla', 'Yanıtın herkese açık görünür.', '<label for="dmSonucS">Kararın</label>' + sec('dmSonucS', [['olumlu', 'Olumlu karşılıyorum'], ['degerlendirilecek', 'Değerlendirmeye alıyorum'], ['olumsuz', 'Kabul etmiyorum']]) + '<label for="dmMetin">Yanıtın</label><textarea id="dmMetin" maxlength="1000" placeholder="En az 20 karakter"></textarea>', 'Yanıtı yayımla', function (md, b) { calistir(b, function () { return rpc('dernek_imza_yanit', { p_id: id, p_sonuc: val(md, '#dmSonucS'), p_metin: val(md, '#dmMetin') }); }, 'Yanıtın yayımlandı.', imzaYeni); }); },
    'imza-kaldir': function (id) { form('Kampanyayı kaldır', 'Oyun yönetimi işlemi. Kampanya herkesten gizlenir.', '<label for="dmGer">Gerekçe</label><textarea id="dmGer" maxlength="300" placeholder="Başlatan bunu görür"></textarea>', 'Kaldır', function (md, b) { calistir(b, function () { return rpc('dernek_imza_kaldir', { p_id: id, p_gerekce: val(md, '#dmGer') }); }, 'Kampanya kaldırıldı.', function () { S.ozetT = 0; S.m = {}; if (S.ozet) S.ozet.imza = dizi(S.ozet.imza).filter(function (x) { return x.id !== id; }); tazele(); }); }); },
    aidat: aidatForm, 'aidat-ode': function (id, b) { var m = S.m[id]; sor('Aidat öde', 'Cüzdanından ' + para(m.mali.aidat) + ' dernek kasasına geçecek.', 'Öde').then(function (e) { if (e) calistir(b, function () { return rpc('dernek_aidat_ode', { p_dernek: id }); }, 'Aidatın ödendi.'); }); }, vitrin: vitrinForm
  };
  function teklifYanit(id, b, kabul) {
    calistir(b, function () { return rpc('dernek_yk_teklif_yanit', { p_teklif: id, p_kabul: kabul }); }, null, function (v) {
      tst(v.tamam === false ? v.mesaj : kabul ? 'Hayırlı olsun! ' + v.dernek + ' yönetim kurulundasın.' : 'Teklif reddedildi.'); S.ozetT = 0; if (S.ozet) S.ozet.teklifler = dizi(S.ozet.teklifler).filter(function (x) { return x.id !== id; }); if (v.dernek_id) delete S.m[v.dernek_id]; tazele();
    });
  }
  function dokun(b, ev) {
    ev.preventDefault(); var e = b.getAttribute('data-dm'), id = Number(b.getAttribute('data-id'));
    if (e.slice(0, 2) === 'b:') bolumAc(id, e.slice(2)); else if (EYLEM[e]) EYLEM[e](id, b);
  }
  document.addEventListener('click', function (ev) { var b = ev.target && ev.target.closest && ev.target.closest('[data-dm]'); if (b) dokun(b, ev); });
  document.addEventListener('keydown', function (ev) { if (ev.key === 'Enter' && ev.target && ev.target.matches && ev.target.matches('div[data-dm]')) dokun(ev.target, ev); });
})();
