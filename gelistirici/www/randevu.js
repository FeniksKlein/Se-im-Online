/* =====================================================================
   22.12.2026 · RANDEVU VE ZİYARET (görüşme sistemi)
   Arka uç: sql/zz_20261222_gorusme.sql + zz_20261222_gorusme_kanal.sql (gorusme_*).
   İstek (Ercan): "Ekipler arası anlık sohbet ve ziyaret; planlı olsun. Vatandaş bakandan randevu istesin,
   o saatte ikisine özel sohbet açılsın (15 dk). Dernek/parti yönetimi CB'den, bakandan, genel başkandan
   görüşme istesin. Milletvekili esnaf ziyaretini saatiyle planlasın; o ilde şirketi olanlar katılıp yazsın.
   Sonunda iki taraf da 'görüştük' diye açıklasın."
   - Menü › Randevu ve Ziyaret (randevuAc): gelen talepler, yaklaşan görüşmeler, ilindeki ziyaretler, geçmiş.
   - Randevu iste: makam seç (Devlet · İlim · Partiler · Kurumlar) ya da oyuncu kartından "Randevu iste".
   - Oda: sohbet ekranı "gr:<id>" (küfür/link süzgeci, gözaltı, susturma, mesaj silme sohbetle aynı);
     üstte geri sayım şeridi. Oda yalnız görüşme saatinde yazmaya açıktır.
   - Gündem'de kart: canlı/yaklaşan görüşme, yanıt bekleyen talep, ilindeki ziyaret.
   Sunucu yoksa hiçbir şey görünmez. Oyuncuya giden hiçbir metinde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_RANDEVU) return;
  window.SO_RANDEVU = true;

  var S = { yok: false, ozet: null, ozetT: 0, ozetIstek: null, merkez: null, oda: null };
  var TUR_ZIY = { esnaf: ['Esnaf ziyareti', 'O ilde şirketi, şubesi ya da dükkânı olanlar katılır.'], halk: ['Halk buluşması', 'O ilde yaşayan herkes katılır.'],
    stk: ['STK ziyareti', 'Merkezi ya da şubesi o ilde olan dernek üyeleri ve o ilde yaşayan sendika üyeleri katılır.'], teskilat: ['Teşkilat ziyareti', 'Partinin o ilde yaşayan üyeleri katılır.'] };
  var TALEP_DURUM = { acik: ['Yanıt bekliyor', ''], not_alindi: ['Not alındı', 'mavi'], takipte: ['Takibe alındı', 'sari'], cozuldu: ['Çözüldü', 'yesil'], olumsuz: ['Olumsuz', 'kirmizi'] };

  /* ---------------------------------------------------------------- yardımcılar */
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (e) { return m; } }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function ms(t) { return t ? new Date(t).getTime() : 0; }
  function iki(n) { return String(n).padStart(2, '0'); }
  function ts(t) { try { return tarihSaat(t); } catch (e) { return new Date(t).toLocaleString('tr-TR'); } }
  function st(t) { try { return saatYaz(t); } catch (e) { return ''; } }
  function dk(g) { return Math.max(1, Math.round((ms(g.bit) - ms(g.bas)) / 60000)); }
  function kisaKalan(m) { if (m <= 0) return '00:00'; var s = Math.floor(m / 1000), sa = Math.floor(s / 3600), d = Math.floor(s % 3600 / 60); return (sa > 0 ? sa + ':' + iki(d) : iki(d)) + ':' + iki(s % 60); }
  function uzunKalan(m) {
    if (m <= 0) return 'şimdi'; var d = Math.floor(m / 60000);
    if (d < 60) return d < 1 ? '1 dakikadan az' : d + ' dakika'; var sa = Math.floor(d / 60);
    if (sa < 24) return sa + ' saat' + (d % 60 ? ' ' + (d % 60) + ' dk' : ''); return Math.floor(sa / 24) + ' gün ' + (sa % 24) + ' saat';
  }
  function av(k, boy) { try { if (typeof portre === 'function') return portre(k.kad, k.parti && k.parti.renk, boy || 40); } catch (e) {} return '<span class="rv-av" style="width:' + (boy || 40) + 'px;height:' + (boy || 40) + 'px"></span>'; }
  function ekranNo() { try { return D._ekranNo; } catch (e) { return 0; } }
  function profil() { try { return (D.durum && D.durum.profil) || {}; } catch (e) { return {}; } }
  function modalGovde(m) { return m && m.querySelector('.modal'); }
  function turAd(g) { return g.tur === 'ziyaret' ? (g.ziyaret_ad || 'Ziyaret') : g.tur === 'heyet' ? 'Heyet görüşmesi' : 'Randevu'; }
  function unv(u) { return u && u !== 'Vatandaş' ? u : ''; }

  function stil() {
    if (document.getElementById('rvStil')) return;
    var s = document.createElement('style'); s.id = 'rvStil';
    s.textContent = [
      '.rv-hero{position:relative;overflow:hidden;border-radius:20px;padding:18px 16px 16px;margin-bottom:12px;color:#fff;background:radial-gradient(120% 100% at 100% 0%,rgba(63,184,166,.35),transparent 60%),linear-gradient(140deg,#16324a 0%,#1b2452 60%,#231a4a 100%);border:1px solid rgba(120,220,200,.28)}',
      '.rv-hero h2{font-size:21px;line-height:1.2;margin:0 0 6px;font-weight:850}.rv-hero p{font-size:14.5px;line-height:1.5;margin:0;opacity:.9}',
      '.rv-hero .rv-dug{display:flex;flex-direction:column;gap:8px;margin-top:14px}',
      '.rv-b{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;box-sizing:border-box;min-height:48px;padding:11px 14px;border-radius:13px;border:0;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;cursor:pointer;background:#3fb8a6;color:#06231f;text-align:center;overflow-wrap:anywhere}',
      '.rv-b:active{transform:scale(.985)}.rv-b[disabled]{opacity:.55}',
      '.rv-b.iki{background:rgba(255,255,255,.1);color:var(--txt,#fff);border:1px solid var(--line2,rgba(255,255,255,.16))}',
      '.rv-b.kir{background:transparent;color:#ff8a8f;border:1px solid rgba(240,69,75,.5)}',
      '.rv-b.altin{background:linear-gradient(135deg,#f1c35b,#d79a2a);color:#2a1a02}',
      '.rv-b.kc{min-height:44px;font-size:14.5px;padding:9px 12px}',
      '.rv-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:18px 2px 8px}.rv-bas h3{font-size:16px;font-weight:850;margin:0}.rv-bas small{font-size:13px;color:var(--mut,#9aa6cc)}',
      '.rv-k{display:block;width:100%;box-sizing:border-box;text-align:left;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));border-radius:16px;padding:13px 13px 12px;margin-bottom:10px;color:var(--txt,#fff);font:inherit}',
      '.rv-k.canli{border-color:rgba(240,69,75,.7);box-shadow:0 0 0 3px rgba(240,69,75,.14)}.rv-k.bekle{border-color:rgba(241,195,91,.55)}',
      '.rv-ku{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:9px}',
      '.rv-rz{display:inline-flex;align-items:center;gap:5px;padding:4px 9px;border-radius:999px;font-size:12px;font-weight:800;letter-spacing:.02em;background:rgba(63,184,166,.18);color:#7fe3d3;white-space:nowrap}',
      '.rv-rz.heyet{background:rgba(139,108,255,.2);color:#c3b3ff}.rv-rz.ziy{background:rgba(241,195,91,.18);color:#f3d48a}.rv-rz.canli{background:#e8283c;color:#fff}.rv-rz.canli i{width:7px;height:7px;border-radius:50%;background:#fff;animation:rvYan 1.1s infinite}',
      '.rv-rz.gri{background:rgba(255,255,255,.08);color:var(--mut,#9aa6cc)}.rv-rz.yesil{background:rgba(52,201,138,.18);color:#7fe0b3}.rv-rz.kirmizi{background:rgba(240,69,75,.16);color:#ff9ea3}.rv-rz.sari{background:rgba(241,195,91,.18);color:#f3d48a}.rv-rz.mavi{background:rgba(90,169,230,.18);color:#9fd0f5}',
      '@keyframes rvYan{50%{opacity:.25}}',
      '.rv-zmn{font-size:13.5px;font-weight:700;color:var(--txt2,#cfd6ee);font-variant-numeric:tabular-nums}',
      '.rv-kisi{display:flex;align-items:center;gap:10px;min-width:0}.rv-kisi>span:last-child{min-width:0;display:block}.rv-kisi b{display:block;font-size:16px;line-height:1.25;overflow-wrap:anywhere}.rv-kisi small{display:block;font-size:13px;color:var(--gold2,#e8cf8f);font-weight:700;line-height:1.3;overflow-wrap:anywhere}',
      '.rv-av{display:inline-block;border-radius:50%;background:var(--panel2,#222a55);flex:none}',
      '.rv-konu{font-size:15px;line-height:1.45;margin:9px 0 0;overflow-wrap:anywhere}.rv-konu em{font-style:normal;color:var(--mut,#9aa6cc);font-size:13px;font-weight:700;display:block;margin-bottom:1px}',
      '.rv-alt{font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:7px;overflow-wrap:anywhere}',
      '.rv-ey{display:flex;flex-direction:column;gap:8px;margin-top:11px}',
      '.rv-bos{padding:16px 14px;border-radius:14px;border:1px dashed var(--line2,rgba(255,255,255,.16));color:var(--mut,#9aa6cc);font-size:14.5px;line-height:1.5;text-align:center;margin-bottom:10px}',
      '.rv-f label{display:block;font-size:15px;font-weight:700;margin:14px 0 6px;color:var(--txt,#fff)}.rv-f small.ip{display:block;font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:5px}',
      '.rv-f input,.rv-f select,.rv-f textarea{display:block;width:100%;min-width:0;box-sizing:border-box;padding:13px 14px;border-radius:12px;background:var(--bg,#0b1026);border:1px solid var(--line2,rgba(255,255,255,.16));color:var(--txt,#fff);font:inherit;font-size:16px;line-height:1.4;outline:none;color-scheme:dark}',
      '.rv-f select option{background:#141a38;color:#fff}.rv-f textarea{min-height:92px;resize:vertical}.rv-f input::placeholder,.rv-f textarea::placeholder{color:rgba(190,200,235,.55)}',
      '.rv-f input:focus,.rv-f select:focus,.rv-f textarea:focus{border-color:#3fb8a6}',
      '.rv-sec{display:flex;align-items:center;gap:10px;width:100%;box-sizing:border-box;min-height:52px;padding:9px 12px;border-radius:13px;border:1px solid var(--line2,rgba(255,255,255,.12));background:var(--panel2,rgba(255,255,255,.05));color:var(--txt,#fff);font:inherit;text-align:left;margin-bottom:8px;cursor:pointer}',
      '.rv-f label.rv-sec{display:flex;align-items:center;gap:10px;margin:0 0 8px;font-weight:400}.rv-f .rv-sec input[type=checkbox]{width:22px;height:22px;min-height:0;flex:none;padding:0;margin:0;accent-color:#3fb8a6}', '.rv-sec input{width:22px;height:22px;flex:none;accent-color:#3fb8a6}.rv-sec>span{min-width:0;flex:1}.rv-sec b{display:block;font-size:15.5px;overflow-wrap:anywhere}.rv-sec small{display:block;font-size:13px;color:var(--mut,#9aa6cc);overflow-wrap:anywhere}',
      '.rv-tab{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:12px 0 10px;padding-bottom:2px}.rv-tab::-webkit-scrollbar{display:none}',
      '.rv-tab button{flex:none;min-height:44px;padding:0 15px;border-radius:999px;border:1px solid var(--line2,rgba(255,255,255,.14));background:transparent;color:var(--mut,#9aa6cc);font:inherit;font-size:14.5px;font-weight:800;cursor:pointer}',
      '.rv-tab button.aktif{background:#3fb8a6;border-color:#3fb8a6;color:#06231f}',
      '.rv-h3{font-size:19px;font-weight:850;line-height:1.25;margin:0;overflow-wrap:anywhere}.rv-p{font-size:14.5px;line-height:1.5;color:var(--mut,#9aa6cc);margin:6px 0 0}',
      '.rv-kutu{border-radius:14px;background:var(--panel2,rgba(255,255,255,.05));padding:12px 13px;margin-top:12px}.rv-kutu h4{font-size:13px;letter-spacing:.06em;text-transform:uppercase;color:var(--mut,#9aa6cc);margin:0 0 8px;font-weight:800}',
      '.rv-beyan{font-size:15px;line-height:1.5;overflow-wrap:anywhere}.rv-beyan b{color:var(--gold2,#e8cf8f)}',
      '.rv-tl{border-top:1px solid var(--line,rgba(255,255,255,.08));padding:11px 0}.rv-tl:first-child{border-top:0;padding-top:2px}.rv-tl p{font-size:15px;line-height:1.45;margin:6px 0 0;overflow-wrap:anywhere}',
      '.rv-tl .rv-tu{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap}.rv-tl .rv-tu b{font-size:14.5px;overflow-wrap:anywhere}',
      '.rv-tl .yn{margin-top:7px;padding:8px 10px;border-left:3px solid #3fb8a6;background:rgba(63,184,166,.08);border-radius:0 10px 10px 0;font-size:14.5px;line-height:1.45;overflow-wrap:anywhere}',
      '.rv-tl .dg{display:flex;flex-wrap:wrap;gap:8px;margin-top:9px}.rv-tl .dg button{min-height:44px;padding:0 13px;border-radius:11px;border:1px solid var(--line2,rgba(255,255,255,.16));background:transparent;color:var(--txt,#fff);font:inherit;font-size:14px;font-weight:700;cursor:pointer}',
      '.rv-tl .dg button.on{background:rgba(63,184,166,.2);border-color:#3fb8a6;color:#9fecdf}',
      /* oda şeridi */
      '.rv-oda{flex:none;padding:9px 12px 10px;background:linear-gradient(180deg,#16324a,#12213f);border-bottom:1px solid rgba(120,220,200,.25);color:#fff}',
      '.rv-oda.bitti{background:linear-gradient(180deg,#2a2f45,#1c2036);border-bottom-color:rgba(255,255,255,.12)}',
      '.rv-oda-ust{display:flex;align-items:center;justify-content:space-between;gap:10px}.rv-oda-ust b{font-size:14px;font-weight:800;display:flex;align-items:center;gap:7px;min-width:0}',
      '.rv-oda-ust b i{width:8px;height:8px;border-radius:50%;background:#e8283c;flex:none;animation:rvYan 1.1s infinite}.rv-oda.bekliyor .rv-oda-ust b i{background:#f1c35b}.rv-oda.bitti .rv-oda-ust b i{background:#8f9bbd;animation:none}',
      '.rv-oda-ust span{font-size:15px;font-weight:850;font-variant-numeric:tabular-nums;white-space:nowrap}',
      '.rv-oda-k{font-size:13px;line-height:1.35;opacity:.85;margin-top:4px;overflow-wrap:anywhere}',
      '.rv-oda-dug{display:flex;gap:7px;margin-top:8px;flex-wrap:wrap}.rv-oda-dug button{flex:1 1 auto;min-height:44px;padding:0 11px;border-radius:11px;border:1px solid rgba(255,255,255,.2);background:rgba(255,255,255,.08);color:#fff;font:inherit;font-size:14px;font-weight:800;cursor:pointer}',
      '.rv-oda-dug button.ana{background:#3fb8a6;border-color:#3fb8a6;color:#06231f}',
      /* gündem kartı */
      '#rvGundem:empty{display:none}',
      '.rv-g{border-radius:18px;margin:4px 0 12px;padding:6px;background:linear-gradient(140deg,#16324a,#1b2452);border:1px solid rgba(120,220,200,.3)}',
      '.rv-g button{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:56px;padding:9px 11px;border:0;border-radius:13px;background:transparent;color:#fff;font:inherit;text-align:left;cursor:pointer}',
      '.rv-g button+button{border-top:1px solid rgba(255,255,255,.08);border-radius:0 0 13px 13px}',
      '.rv-g button .rv-gi{flex:none;width:38px;height:38px;border-radius:12px;display:grid;place-items:center;background:rgba(63,184,166,.22);color:#7fe3d3}.rv-g button.canli .rv-gi{background:#e8283c;color:#fff;animation:rvNabiz 1.6s ease-in-out infinite}',
      '@keyframes rvNabiz{50%{box-shadow:0 0 0 7px rgba(232,40,60,.18)}}',
      '.rv-g button .rv-gi svg{width:21px;height:21px}.rv-g button>span:nth-child(2){flex:1;min-width:0}.rv-g button b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.rv-g button small{display:block;font-size:13px;line-height:1.35;opacity:.8;overflow-wrap:anywhere}',
      '.rv-g button .rv-go{flex:none;font-size:13px;font-weight:850;padding:7px 11px;border-radius:999px;background:rgba(255,255,255,.12);white-space:nowrap}.rv-g button.canli .rv-go{background:#fff;color:#b0182a}',
      '@media (prefers-reduced-motion:reduce){.rv-rz.canli i,.rv-oda-ust b i,.rv-g button.canli .rv-gi{animation:none}}'
    ].join('');
    document.head.appendChild(s);
  }
  var IK_TAKVIM = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/><path d="M8.5 15l2.2 2.2 4.8-4.8"/></svg>';

  /* ---------------------------------------------------------------- gün / saat seçici (Türkiye saati) */
  function zamanHtml(on, enErkenDk, gunSayi, varsayilan) {
    var t0 = an() + (enErkenDk + 5) * 60000, v = varsayilan ? ms(varsayilan) : Math.ceil(t0 / 300000) * 300000, vp = trParca(v), gun = '', sa = '', dd = '', i, p;
    for (i = 0; i <= gunSayi; i++) {
      p = trParca(an() + i * 864e5);
      gun += '<option value="' + p.y + '-' + iki(p.a) + '-' + iki(p.g) + '"' + (p.g === vp.g && p.a === vp.a ? ' selected' : '') + '>' + (i === 0 ? 'Bugün · ' : i === 1 ? 'Yarın · ' : '') + p.g + ' ' + AYLAR[p.a - 1] + ' ' + esc(p.hg) + '</option>';
    }
    for (i = 0; i < 24; i++) sa += '<option value="' + iki(i) + '"' + (i === +vp.s ? ' selected' : '') + '>' + iki(i) + '</option>';
    for (i = 0; i < 60; i += 5) dd += '<option value="' + iki(i) + '"' + (i === +vp.d ? ' selected' : '') + '>' + iki(i) + '</option>';
    return '<label for="' + on + 'Gun">Gün</label><select id="' + on + 'Gun">' + gun + '</select>' +
      '<label for="' + on + 'Saat">Saat</label><select id="' + on + 'Saat">' + sa + '</select>' +
      '<label for="' + on + 'Dk">Dakika</label><select id="' + on + 'Dk">' + dd + '</select>' +
      '<small class="ip">Türkiye saatiyle.</small>';
  }
  function zamanOku(kok, on) {
    var g = kok.querySelector('#' + on + 'Gun'), s = kok.querySelector('#' + on + 'Saat'), d = kok.querySelector('#' + on + 'Dk');
    if (!g || !s || !d) throw new Error('Günü ve saati seç.');
    return g.value + 'T' + s.value + ':' + d.value + ':00+03:00';
  }

  /* ---------------------------------------------------------------- özet (Gündem kartı) */
  function ozetAl(zorla) {
    if (S.yok) return Promise.resolve(null);
    var o = S.ozet, yakin = o && o.yaklasan && ms(o.yaklasan.bas) - an() < 30 * 60000;
    if (!zorla && o && Date.now() - S.ozetT < (yakin ? 20000 : o.yaklasan ? 60000 : 150000)) return Promise.resolve(o);
    if (S.ozetIstek) return S.ozetIstek;
    S.ozetIstek = rpc('gorusme_ozet').then(function (v) { S.ozet = v || {}; S.ozetT = Date.now(); S.ozetIstek = null; gundemTazele(); return S.ozet; },
      function (err) { S.ozetIstek = null; if (/gorusme_ozet|could not find|404|schema cache/i.test(String(err && err.message))) S.yok = true; return null; });
    return S.ozetIstek;
  }
  function gundemSatir(cls, b, k, ok, ey) {
    return '<button type="button" class="' + cls + '" data-rv-g="' + esc(ey) + '"><span class="rv-gi">' + IK_TAKVIM + '</span><span><b>' + b + '</b><small>' + k + '</small></span><span class="rv-go">' + ok + '</span></button>';
  }
  function gundemHtml() {
    var o = S.ozet; if (!o || o.acik === false) return '';
    var t = an(), sat = [], y = o.yaklasan;
    if (y) {
      var bas = ms(y.bas), bit = ms(y.bit), erken = (o.erken_giris_dk || 5) * 60000;
      if (t >= bas && t < bit) sat.push(gundemSatir('canli', esc(y.baslik), 'Şu an sürüyor · <span data-rv-kalan="' + bit + '">' + kisaKalan(bit - t) + '</span> kaldı', 'Odaya gir', 'oda:' + y.id));
      else if (t < bas) sat.push(gundemSatir(bas - t < erken ? 'canli' : '', esc(y.baslik), ts(y.bas) + ' · başlamasına <span data-rv-uzun="' + bas + '">' + uzunKalan(bas - t) + '</span>', bas - t < erken ? 'Odaya gir' : 'Aç', bas - t < erken ? 'oda:' + y.id : 'detay:' + y.id));
    }
    if (o.gelen > 0) sat.push(gundemSatir('', o.gelen + ' görüşme talebi yanıtını bekliyor', 'Kabul et, başka saat öner ya da reddet', 'Aç', 'merkez'));
    if (o.karsi > 0) sat.push(gundemSatir('', 'Görüşmen için yeni saat önerildi', 'Önerilen saati onayla ya da vazgeç', 'Aç', 'merkez'));
    if (o.beyan > 0 && sat.length < 2) sat.push(gundemSatir('', 'Görüşmeni kamuoyuna duyur', '“Görüştük” açıklaması yapabilirsin', 'Aç', 'merkez'));
    if (o.ziyaret && sat.length < 2) {
      var z = o.ziyaret, zb = ms(z.bas), canli = t >= zb && t < ms(z.bit);
      sat.push(gundemSatir(canli ? 'canli' : '', esc(z.baslik) + ' · ' + esc((z.acan && z.acan.ad) || ''), canli ? 'Şu an sürüyor: odaya gir, talebini ilet' : ts(z.bas) + ' · ' + esc(z.konu || ''), canli ? 'Katıl' : 'Aç', canli ? 'oda:' + z.id : 'detay:' + z.id));
    }
    return sat.length ? '<div class="rv-g">' + sat.slice(0, 2).join('') + '</div>' : '';
  }
  function gundemTazele() {
    var y = document.getElementById('rvGundem'); if (!y) return;
    var h = gundemHtml(); if (y.getAttribute('data-h') === String(h.length) && h.length < 5) return;
    stil(); y.innerHTML = h; y.setAttribute('data-h', String(h.length));
  }
  var gunSay = 0;
  var eskiGundem = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ''; try { once = typeof eskiGundem === 'function' ? eskiGundem.apply(this, arguments) || '' : ''; } catch (_) {}
    if (S.yok) return once;
    try { stil(); ozetAl(false); var h = gundemHtml(); return once + '<div id="rvGundem" data-h="' + h.length + '">' + h + '</div>'; } catch (_) { return once; }
  };
  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest('[data-rv-g]'); if (!b) return;
    ev.preventDefault(); var p = b.getAttribute('data-rv-g').split(':');
    if (p[0] === 'oda') odaAc(+p[1]); else if (p[0] === 'detay') detayAc(+p[1]); else window.randevuAc();
  }, true);
  setInterval(function () {
    if (document.hidden) return;
    var t = an();
    document.querySelectorAll('[data-rv-kalan]').forEach(function (x) { x.textContent = kisaKalan(+x.getAttribute('data-rv-kalan') - t); });
    document.querySelectorAll('[data-rv-uzun]').forEach(function (x) { x.textContent = uzunKalan(+x.getAttribute('data-rv-uzun') - t); });
    odaSaniye(t);
    // Gündem açıkken kart kendiliğinden güncellenir (yaklaşan → canlı geçişi; yeni talep). İstek ozetAl'ın süresine bağlı.
    if (++gunSay % 15 === 0 && document.getElementById('rvGundem')) ozetAl(false).then(gundemTazele, function () {});
  }, 1000);
  var acilisDeneme = 0;
  (function acilis() {
    acilisDeneme++;
    var hazir = false; try { hazir = typeof API !== 'undefined' && API && API.rpc && typeof D !== 'undefined' && D && D.durum && D.durum.profil; } catch (e) {}
    if (!hazir) { if (acilisDeneme < 60) setTimeout(acilis, 2500); return; }
    ozetAl(true);
  })();
  document.addEventListener('visibilitychange', function () { if (!document.hidden && typeof API !== 'undefined' && API && API.rpc) ozetAl(false); });

  /* ---------------------------------------------------------------- kartlar */
  function kisiSatir(k, unvan, boy) {
    if (!k) return '';
    return '<span class="rv-kisi">' + av(k, boy || 40) + '<span><b>' + esc(k.ad || k.kad) + '</b>' + (unvan ? '<small>' + esc(unvan) + '</small>' : '') + '</span></span>';
  }
  function durumRozet(g) {
    var t = an();
    if (g.durum === 'kabul' && t >= ms(g.bas) && t < ms(g.bit)) return '<span class="rv-rz canli"><i></i>CANLI</span>';
    if (g.durum === 'kabul') return '<span class="rv-rz yesil">Kesinleşti</span>';
    if (g.durum === 'bekliyor') return '<span class="rv-rz sari">Yanıt bekliyor</span>';
    if (g.durum === 'karsi') return '<span class="rv-rz sari">Yeni saat önerildi</span>';
    if (g.durum === 'red') return '<span class="rv-rz kirmizi">Kabul edilmedi</span>';
    if (g.durum === 'iptal') return '<span class="rv-rz gri">İptal</span>';
    if (g.durum === 'suresi_doldu') return '<span class="rv-rz gri">Süresi doldu</span>';
    if (g.durum === 'bitti') {
      if (g.sonuc === 'gerceklesti') return '<span class="rv-rz yesil">Görüşüldü</span>';
      if (g.tur === 'ziyaret') return '<span class="rv-rz gri">' + (g.sonuc === 'acan_gelmedi' ? 'Ev sahibi gelmedi' : 'Katılım olmadı') + '</span>';
      return '<span class="rv-rz kirmizi">' + (g.sonuc === 'kimse_gelmedi' ? 'Kimse gelmedi' : g.sonuc === 'acan_gelmedi' ? 'Talep eden gelmedi' : 'Muhatap gelmedi') + '</span>';
    }
    return '';
  }
  function kartHtml(g, bolum) {
    var benAcan = g.benim_taraf === 'acan', ziy = g.tur === 'ziyaret', t = an();
    var karsi = ziy ? kisiSatir(g.acan, g.acan_unvan) : benAcan ? kisiSatir(g.muhatap, unv(g.muhatap_unvan)) : kisiSatir(g.acan, g.acan_kurum ? g.acan_kurum + ' heyeti · ' + g.acan_unvan : unv(g.acan_unvan));
    var canli = g.durum === 'kabul' && t >= ms(g.bas) && t < ms(g.bit);
    var h = '<div class="rv-k' + (canli ? ' canli' : bolum === 'gelen' || g.durum === 'karsi' ? ' bekle' : '') + '" data-rv-id="' + g.id + '">' +
      '<div class="rv-ku"><span class="rv-rz ' + (ziy ? 'ziy' : g.tur === 'heyet' ? 'heyet' : '') + '">' + esc(turAd(g)) + (ziy && g.il ? ' · ' + esc(g.il) : '') + '</span>' + durumRozet(g) +
      '<span class="rv-zmn">' + ts(g.durum === 'karsi' && g.oneri_bas ? g.oneri_bas : g.bas) + ' · ' + dk(g) + ' dk</span></div>' + karsi +
      '<div class="rv-konu">' + esc(g.konu) + '</div>';
    if (bolum === 'gelen') {
      if (g.aciklama) h += '<div class="rv-alt">Not: ' + esc(g.aciklama) + '</div>';
      if (g.heyet_sayi > 0) h += '<div class="rv-alt">Heyet: başkan ve ' + g.heyet_sayi + ' kişi</div>';
      h += '<div class="rv-alt">Yanıt için son: ' + ts(g.son_tarih) + '</div><div class="rv-ey"><button type="button" class="rv-b" data-rv-ey="kabul">Kabul et</button><button type="button" class="rv-b iki" data-rv-ey="karsi">Başka saat öner</button><button type="button" class="rv-b kir" data-rv-ey="red">Reddet</button><button type="button" class="rv-b iki kc" data-rv-ey="detay">Ayrıntı</button></div>';
    } else if (g.durum === 'karsi' && benAcan) {
      h += '<div class="rv-alt">İstediğin saat: ' + ts(g.bas) + ' · Önerilen: <b style="color:#f3d48a">' + ts(g.oneri_bas) + '</b>' + (g.yanit_not ? ' · Not: ' + esc(g.yanit_not) : '') + '</div>' +
        '<div class="rv-ey"><button type="button" class="rv-b" data-rv-ey="onay">Önerilen saati onayla</button><button type="button" class="rv-b kir" data-rv-ey="vazgec">Vazgeç</button></div>';
    } else if (g.durum === 'kabul') {
      var erken = ((S.merkez && S.merkez.ayar && S.merkez.ayar.erken_giris_dk) || 5) * 60000;
      if (canli) h += '<div class="rv-alt">Bitmesine <span data-rv-kalan="' + ms(g.bit) + '">' + kisaKalan(ms(g.bit) - t) + '</span>' + (ziy ? ' · ' + (g.katilimci || 0) + ' katılımcı · ' + (g.talep || 0) + ' talep' : '') + '</div>';
      else h += '<div class="rv-alt">Başlamasına <span data-rv-uzun="' + ms(g.bas) + '">' + uzunKalan(ms(g.bas) - t) + '</span>' + (ziy ? ' · ' + (g.katilimci || 0) + ' kişi katılacak' : '') + '</div>';
      var girer = canli || ms(g.bas) - t < erken, uygun = !ziy || g.benim_taraf || g.uygun !== false;
      h += '<div class="rv-ey">' + (girer && uygun ? '<button type="button" class="rv-b' + (canli ? '' : ' iki') + '" data-rv-ey="gir">Odaya gir</button>' : '') +
        (ziy && !canli && g.benim_taraf !== 'acan' && uygun ? '<button type="button" class="rv-b iki" data-rv-ey="hatirlat">' + (g.hatirlatiyorum ? '✓ Katılacağım (vazgeç)' : 'Katılacağım, haber ver') + '</button>' : '') +
        '<button type="button" class="rv-b iki kc" data-rv-ey="detay">Ayrıntı</button></div>';
      if (ziy && !uygun) h += '<div class="rv-alt">Bu ziyaret sana açık değil; ayrıntıda kimlerin katılabildiği yazar.</div>';
    } else if (bolum === 'giden') {
      h += '<div class="rv-alt">Yanıt bekleniyor · son: ' + ts(g.son_tarih) + '</div><div class="rv-ey"><button type="button" class="rv-b iki kc" data-rv-ey="detay">Ayrıntı</button><button type="button" class="rv-b kir kc" data-rv-ey="iptal">Talebi geri çek</button></div>';
    } else {
      if (g.yanit_not && g.durum === 'red') h += '<div class="rv-alt">Not: ' + esc(g.yanit_not) + '</div>';
      if (g.iptal_neden && g.durum === 'iptal') h += '<div class="rv-alt">' + esc(g.iptal_neden) + '</div>';
      if (ziy && g.durum === 'bitti') h += '<div class="rv-alt">' + (g.katilimci || 0) + ' katılımcı · ' + (g.talep || 0) + ' talep' + (g.yanitsiz_talep > 0 ? ' · <b style="color:#f3d48a">' + g.yanitsiz_talep + ' talep yanıt bekliyor</b>' : '') + '</div>';
      if (!ziy && g.beyan && (g.beyan.acan || g.beyan.muhatap)) h += '<div class="rv-alt">' + (g.beyan.acan && g.beyan.muhatap ? 'İki taraf da görüşmeyi duyurdu.' : 'Taraflardan biri görüşmeyi duyurdu.') + '</div>';
      h += '<div class="rv-ey">' + (g.beyan_yapabilirim ? '<button type="button" class="rv-b altin" data-rv-ey="beyan">“Görüştük” açıklaması yap</button>' : '') +
        '<button type="button" class="rv-b iki kc" data-rv-ey="detay">' + (ziy && g.durum === 'bitti' ? 'Ziyaret tutanağı' : 'Ayrıntı') + '</button></div>';
    }
    return h + '</div>';
  }
  function bolumHtml(baslik, alt, liste, bolum, bos) {
    if (!liste.length && !bos) return '';
    return '<div class="rv-bas"><h3>' + baslik + '</h3>' + (alt ? '<small>' + alt + '</small>' : '') + '</div>' +
      (liste.length ? liste.map(function (g) { return kartHtml(g, bolum); }).join('') : '<div class="rv-bos">' + bos + '</div>');
  }

  /* ---------------------------------------------------------------- ana ekran */
  function merkezCiz(kap, v) {
    S.merkez = v;
    var sif = v.sifatlarim || [], ziyHak = sif.some(function (s) { return s.ziyaret; }), muhHak = sif.some(function (s) { return s.muhatap; });
    var karsi = (v.giden || []).filter(function (g) { return g.durum === 'karsi'; }), bekleyen = (v.giden || []).filter(function (g) { return g.durum !== 'karsi'; });
    var h = '<div class="rv-hero"><h2>Yüz yüze siyaset</h2><p>Makam sahiplerinden randevu iste, kurumun adına heyet görüşmesi ayarla, ilindeki ziyaretlere katıl. Görüşme odası yalnız kararlaştırılan saatte açılır: randevu ' +
      v.ayar.randevu_dk + ', heyet ' + v.ayar.heyet_dk + ', ziyaret ' + v.ayar.ziyaret_dk + ' dakika.</p><div class="rv-dug"><button type="button" class="rv-b" data-rv-ana="iste">Randevu / görüşme iste</button>' +
      (ziyHak ? '<button type="button" class="rv-b altin" data-rv-ana="ziyaret">Ziyaret planla</button>' : '') + '</div></div>';
    if (v.acik === false) h += '<div class="rv-bos">Randevu ve Ziyaret sistemi şu an kapalı.</div>';
    h += bolumHtml('Yanıtını bekleyenler', (v.gelen.length + karsi.length) + ' talep', v.gelen, 'gelen', '') + (karsi.length ? karsi.map(function (g) { return kartHtml(g, 'giden'); }).join('') : '');
    h += bolumHtml('Yaklaşan görüşmelerim', '', v.yaklasan, 'yaklasan', 'Kesinleşmiş bir görüşmen yok. Bir makam sahibinden randevu isteyebilir ya da ilindeki bir ziyarete katılabilirsin.');
    h += bolumHtml('Gönderdiğim talepler', '', bekleyen, 'giden', '');
    h += bolumHtml('Yakındaki ziyaretler', esc(v.il || ''), v.ziyaretler, 'ziyaret', ziyHak ? 'Yakında planlanmış ziyaret yok. İlk ziyareti sen planlayabilirsin.' : 'İlinde ve şirketinin, derneğinin bulunduğu illerde planlanmış ziyaret yok.');
    h += '<button type="button" class="rv-b iki kc" data-rv-ana="takvim">' + esc(v.il || 'İl') + ' ziyaret takvimi ve tutanakları</button>';
    h += bolumHtml('Geçmiş', 'son 30 gün', v.gecmis, 'gecmis', '');
    if (muhHak) h += '<div class="rv-bas"><h3>Randevu defterim</h3></div><div class="rv-k"><div class="rv-konu">' + (v.kapali ? 'Şu an <b>randevu kabul etmiyorsun</b>.' + (v.kapali.not ? ' Notun: ' + esc(v.kapali.not) : '') : 'Makamın gereği sana randevu talebi gelebilir. Yanıtlamadığın talepler kendiliğinden düşer; hakkında işlem yapılmaz.') +
      '</div><div class="rv-ey"><button type="button" class="rv-b iki kc" data-rv-ana="kapali">' + (v.kapali ? 'Yeniden randevu kabul et' : 'Bir süre randevu kabul etme') + '</button></div></div>';
    kap.innerHTML = h;
  }
  function merkezYukle() {
    var kap = document.getElementById('rvKap'); if (!kap) return Promise.resolve();
    return rpc('gorusme_merkez').then(function (v) { var k2 = document.getElementById('rvKap'); if (k2) merkezCiz(k2, v); }, function (err) { var k2 = document.getElementById('rvKap'); if (k2) k2.innerHTML = '<div class="rv-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function bul(id) {
    var v = S.merkez, hepsi = v ? [].concat(v.gelen || [], v.giden || [], v.yaklasan || [], v.ziyaretler || [], v.gecmis || [], S.takvim || []) : (S.takvim || []);
    return hepsi.find(function (g) { return g.id === id; });
  }
  function tazele() { ozetAl(true); if (document.getElementById('rvKap')) return merkezYukle(); if (document.getElementById('rvTakvim')) return takvimYukle(S.takvimIl); return Promise.resolve(); }
  window.randevuEkrani = function () {
    stil();
    iskelet('Randevu ve Ziyaret', '<div id="rvKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    merkezYukle();
  };
  window.RV = { stil: stil, zamanHtml: zamanHtml, zamanOku: zamanOku, muhatapSec: muhatapSec };
  window.randevuAc = function () { try { if (typeof modalKapat === 'function') modalKapat(); } catch (e) {} ekranAc(window.randevuEkrani); };

  document.addEventListener('click', function (ev) {
    var h = ev.target && ev.target.closest ? ev.target : null; if (!h) return;
    var ana = h.closest('[data-rv-ana]');
    if (ana) { ev.preventDefault(); var a = ana.getAttribute('data-rv-ana'); if (a === 'iste') muhatapSec(); else if (a === 'ziyaret') ziyaretPlanla(); else if (a === 'takvim') ekranAc(function () { return takvimEkrani(S.merkez && S.merkez.il_id); }); else if (a === 'kapali') kapaliAyar(); return; }
    var b = h.closest('[data-rv-ey]'); if (!b) return;
    var kart = b.closest('[data-rv-id]'); if (!kart) return;
    ev.preventDefault(); eylem(b.getAttribute('data-rv-ey'), +kart.getAttribute('data-rv-id'), b);
  });

  function calistir(b, is, basari) {
    if (b) b.disabled = true;
    return is().then(function (r) { if (b) b.disabled = false; if (r && r.tamam === false && r.mesaj) tst(r.mesaj, true); else if (basari) tst(basari); tazele(); return r; },
      function (err) { if (b) b.disabled = false; tst(hataYaz(err), true); throw err; });
  }
  function eylem(ne, id, b) {
    var g = bul(id);
    if (ne === 'detay') return detayAc(id);
    if (ne === 'gir') return odaAc(id, b);
    if (ne === 'kabul') return kabulPencere(g || { id: id });
    if (ne === 'karsi') return karsiPencere(g || { id: id });
    if (ne === 'red') return redPencere(id);
    if (ne === 'beyan') return beyanPencere(id);
    if (ne === 'onay') return calistir(b, function () { return rpc('gorusme_karsi_yanit', { p_id: id, p_kabul: true }); }, 'Görüşme kesinleşti.').catch(function () {});
    if (ne === 'vazgec') return onayla('Görüşmeden vazgeçilsin mi?', 'Önerilen saati kabul etmezsen talep kapanır; daha sonra yeniden isteyebilirsin.', 'Vazgeç', true).then(function (e) { if (e) calistir(b, function () { return rpc('gorusme_karsi_yanit', { p_id: id, p_kabul: false }); }, 'Talep kapatıldı.').catch(function () {}); });
    if (ne === 'iptal') return iptalPencere(id, g);
    if (ne === 'hatirlat') return calistir(b, function () { return rpc('gorusme_hatirlat', { p_id: id }); }).then(function (r) { if (r && r.tamam) tst(r.hatirlat ? 'Kaydedildi: ziyaret başlamadan haber vereceğiz.' : 'Katılım kaydın kaldırıldı.'); }).catch(function () {});
  }

  /* ---------------------------------------------------------------- muhatap seçimi */
  function muhatapSec(sec) {   /* 31.12.2026: sec(kad, sifat, ad, makam) verilirse seçileni ona bildirir (kulliye.js) */
    stil();
    var m = modal('<h3 class="rv-h3">Kiminle görüşmek istiyorsun?</h3><p class="rv-p">Makam sahibini seç. Başka bir oyuncuyu arıyorsan oyuncu kartındaki “Randevu / görüşme iste” düğmesini de kullanabilirsin.</p>' +
      '<div class="rv-tab" role="tablist"><button type="button" class="aktif" data-rv-tab="devlet">Devlet</button><button type="button" data-rv-tab="ilim">İlim</button><button type="button" data-rv-tab="parti">Partiler</button><button type="button" data-rv-tab="kurum">Kurumlar</button></div>' +
      '<div id="rvMuhAra"></div><div id="rvMuhListe"><div class="yukleniyor">Yükleniyor…</div></div><button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>');
    var liste = m.querySelector('#rvMuhListe'), araKap = m.querySelector('#rvMuhAra'), sekme = 'devlet', zz = null;
    function satir(k) { return '<button type="button" class="rv-sec" data-rv-kad="' + esc(k.kad) + '" data-rv-sifat="' + esc(k.sifat) + '">' + av(k, 40) + '<span><b>' + esc(k.ad || k.kad) + '</b><small>' + esc(k.makam || k.unvan || '') + '</small></span></button>'; }
    function yukle(grup, ara) {
      liste.innerHTML = '<div class="yukleniyor">Yükleniyor…</div>';
      rpc('gorusme_muhataplar', { p_grup: grup, p_ara: ara || null }).then(function (l) {
        if (!document.body.contains(liste) || sekme !== grup) return;
        l = l || [];
        if (grup === 'parti' && !ara) {
          liste.innerHTML = l.length ? l.map(function (x) { var p = x.parti || {}; return '<button type="button" class="rv-sec" data-rv-parti="' + esc(p.id) + '"><span class="rv-av" style="width:40px;height:40px;background:' + esc(/^#[0-9a-f]{6}$/i.test(p.renk || '') ? p.renk : '#555') + '"></span><span><b>' + esc(p.ad) + '</b><small>' + esc(x.gb ? 'Genel Başkan: ' + x.gb : 'Genel başkanı yok') + ' · ' + (x.uye || 0) + ' üye</small></span></button>'; }).join('') : '<div class="rv-bos">Parti bulunamadı.</div>';
          return;
        }
        liste.innerHTML = (grup === 'parti' ? '<button type="button" class="rv-b iki kc" data-rv-geri="1" style="margin-bottom:10px">‹ Bütün partiler</button>' : '') +
          (l.length ? l.map(satir).join('') : '<div class="rv-bos">' + (grup === 'ilim' ? 'İlinde görevde olan vali, belediye başkanı ya da milletvekili yok.' : grup === 'kurum' ? 'Kurum bulunamadı.' : 'Kimse bulunamadı.') + '</div>');
      }, function (err) { if (document.body.contains(liste)) liste.innerHTML = '<div class="rv-bos">' + esc(hataYaz(err)) + '</div>'; });
    }
    function sekmeAc_(k) {
      sekme = k; m.querySelectorAll('[data-rv-tab]').forEach(function (x) { x.classList.toggle('aktif', x.getAttribute('data-rv-tab') === k); });
      araKap.innerHTML = k === 'kurum' ? '<div class="rv-f"><input id="rvKurumAra" type="search" maxlength="40" placeholder="Dernek, sendika, baro adı ara" aria-label="Kurum ara"></div><div style="height:10px"></div>' : '';
      var inp = araKap.querySelector('#rvKurumAra'); if (inp) inp.addEventListener('input', function () { clearTimeout(zz); zz = setTimeout(function () { yukle('kurum', inp.value.trim()); }, 300); });
      yukle(k);
    }
    m.addEventListener('click', function (ev) {
      var t = ev.target.closest('[data-rv-tab]'); if (t) { sekmeAc_(t.getAttribute('data-rv-tab')); return; }
      var p = ev.target.closest('[data-rv-parti]'); if (p) { yukle('parti', p.getAttribute('data-rv-parti')); return; }
      if (ev.target.closest('[data-rv-geri]')) { yukle('parti'); return; }
      var s = ev.target.closest('[data-rv-kad]'); if (s && typeof sec === 'function') { var q = s.querySelector('b'), w = s.querySelector('small'); return sec(s.getAttribute('data-rv-kad'), s.getAttribute('data-rv-sifat'), q ? q.textContent : '', w ? w.textContent : ''); } if (s) window.randevuIste(s.getAttribute('data-rv-kad'), s.getAttribute('data-rv-sifat'));
    });
    sekmeAc_('devlet');
  }

  /* ---------------------------------------------------------------- talep formu */
  window.randevuIste = function (kad, msifat) {
    stil();
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>'), md = modalGovde(m);
    rpc('gorusme_muhatap', { p_kad: kad }).then(function (v) {
      if (!document.body.contains(md)) return;
      var hs = v.sifatlar || [], bs = v.benim || [], k = v.kisi || {};
      if (v.ben) { md.innerHTML = '<div class="rv-bos">Kendinle görüşme ayarlayamazsın.</div><button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>'; return; }
      var engel = v.engel ? 'Bu oyuncuyla aranızda engelleme var; görüşme ayarlanamaz.' : v.kapali ? 'Bu oyuncu şu an randevu kabul etmiyor.' + (v.kapali_not ? ' Notu: ' + v.kapali_not : '') :
        (!hs.length && !bs.length) ? 'Randevu, taraflardan en az biri makam ya da kurum sahibi olduğunda ayarlanır. Bu oyuncuya özel mesaj yazabilirsin.' : '';
      var ust = '<h3 class="rv-h3">' + (hs.length ? 'Randevu iste' : 'Görüşmeye davet et') + '</h3><div style="margin-top:12px">' + kisiSatir(k, hs.length === 1 ? hs[0].unvan : (k.unvan || ''), 52) + '</div>';
      if (engel) { md.innerHTML = ust + '<div class="rv-bos" style="margin-top:14px">' + esc(engel) + '</div><button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>'; return; }
      var kr = v.karne || {}, karne = kr.yapilan || kr.gelmedi ? '<p class="rv-p">Son 30 günde ' + (kr.yapilan || 0) + ' görüşme yaptı' + (kr.gelmedi ? ', ' + kr.gelmedi + ' görüşmeye katılmadı' : '') + '.</p>' : '';
      var secenek = [];
      if (hs.length) secenek.push(['vatandas|r', 'Vatandaş olarak · bire bir randevu (' + v.ayar.randevu_dk + ' dk)']);
      bs.forEach(function (s) {
        secenek.push([s.sifat + '|r', s.unvan + ' olarak · bire bir (' + v.ayar.randevu_dk + ' dk)']);
        if (s.heyet) secenek.push([s.sifat + '|h', (s.kurum || s.unvan) + ' adına · heyet görüşmesi (' + v.ayar.heyet_dk + ' dk)']);
      });
      md.innerHTML = ust + karne + '<div class="rv-f">' +
        (hs.length > 1 ? '<label for="rvMS">Hangi makamıyla?</label><select id="rvMS">' + hs.map(function (s) { return '<option value="' + esc(s.sifat) + '"' + (s.sifat === msifat ? ' selected' : '') + '>' + esc(s.unvan) + '</option>'; }).join('') + '</select>' : '') +
        '<label for="rvBS">Hangi sıfatla istiyorsun?</label><select id="rvBS">' + secenek.map(function (s) { return '<option value="' + esc(s[0]) + '">' + esc(s[1]) + '</option>'; }).join('') + '</select>' +
        '<div id="rvHeyet"></div>' +
        '<label for="rvKonu">Görüşmenin konusu</label><input id="rvKonu" maxlength="120" placeholder="Örn. İlimizdeki okul servisi ücretleri" autocomplete="off">' +
        '<label for="rvNot">Not (isteğe bağlı)</label><textarea id="rvNot" maxlength="500" placeholder="Karşı tarafın önceden bilmesini istediğin ayrıntı"></textarea>' +
        zamanHtml('rvZ', v.ayar.en_erken_dk, v.ayar.en_gec_gun) +
        '<small class="ip">Karşı taraf kabul edebilir, başka saat önerebilir ya da reddedebilir. Kabul edilirse o saatte yalnız size özel görüşme odası açılır; süre dolunca oda yazmaya kapanır.' + (hs.some(function (s) { return s.sifat === 'cb'; }) && window.KLY && KLY.acik() ? ' Cumhurbaşkanının başdanışmanı varsa talebini o da görür ve yanıtlayabilir.' : '') + '</small></div>' +
        '<button type="button" class="rv-b" id="rvGonder" style="margin-top:14px">Talebi gönder</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
      var bsEl = md.querySelector('#rvBS'), heyet = md.querySelector('#rvHeyet');
      function heyetCiz() {
        var d = bsEl.value.split('|'); heyet.innerHTML = '';
        if (d[1] !== 'h') return;
        heyet.innerHTML = '<label>Heyetin</label><div class="yukleniyor">Yükleniyor…</div>';
        rpc('gorusme_ekip', { p_sifat: d[0] }).then(function (l) {
          if (bsEl.value !== d.join('|')) return; l = (l || []).filter(function (x) { return x.kad !== k.kad; });
          heyet.innerHTML = '<label>Heyetin</label><label class="rv-sec" style="margin-top:0"><input type="checkbox" checked disabled><span><b>Sen</b><small>Heyet başkanı</small></span></label>' +
            (l.length ? l.map(function (x) { return '<label class="rv-sec"><input type="checkbox" data-rv-uye="' + esc(x.kad) + '"><span><b>' + esc(x.ad || x.kad) + '</b><small>' + esc(x.unvan || '') + '</small></span></label>'; }).join('') +
              '<small class="ip">Yanına en çok ' + v.ayar.heyet_sinir + ' kişi alabilirsin. Kimseyi seçmezsen kurumun adına tek başına görüşürsün.</small>'
              : '<small class="ip">Kurumunun yönetiminde başka kimse yok; kurumun adına tek başına görüşeceksin.</small>');
        }, function () { heyet.innerHTML = ''; });
      }
      bsEl.addEventListener('change', heyetCiz); heyetCiz();
      md.querySelector('#rvGonder').onclick = function () {
        var b = this, d = bsEl.value.split('|'), msEl = md.querySelector('#rvMS'), ms_ = hs.length ? (msEl ? msEl.value : hs[0].sifat) : null, bas;
        try { bas = zamanOku(md, 'rvZ'); } catch (err) { return tst(hataYaz(err), true); }
        var konu = md.querySelector('#rvKonu').value.trim(); if (konu.length < 5) return tst('Konuyu en az 5 karakterle yaz.', true);
        var uye = d[1] === 'h' ? [].map.call(md.querySelectorAll('[data-rv-uye]:checked'), function (x) { return x.getAttribute('data-rv-uye'); }) : null;
        if (uye && uye.length > v.ayar.heyet_sinir) return tst('Heyete en çok ' + v.ayar.heyet_sinir + ' kişi ekleyebilirsin.', true);
        calistir(b, function () { return rpc('gorusme_iste', { p_kad: k.kad, p_muhatap_sifat: ms_, p_sifat: d[0], p_konu: konu, p_not: md.querySelector('#rvNot').value.trim() || null, p_bas: bas, p_heyet: uye }); })
          .then(function () { modalKapat(); tst('Talebin iletildi. Yanıt gelince bildirim alacaksın.'); if (!document.getElementById('rvKap')) window.randevuAc(); }).catch(function () {});
      };
    }, function (err) { if (document.body.contains(md)) md.innerHTML = '<div class="rv-bos">' + esc(hataYaz(err)) + '</div><button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>'; });
  };

  /* ---------------------------------------------------------------- yanıt pencereleri */
  function kabulPencere(g) {
    stil();
    var heyet = g.tur === 'heyet';
    var m = modal('<h3 class="rv-h3">Görüşmeyi kabul et</h3><p class="rv-p">' + ts(g.bas) + ' · ' + dk(g) + ' dakika. O saatte görüşme odası açılır; iki taraf da bildirim alır.</p><div class="rv-f"><div id="rvKEkip"></div>' +
      '<label for="rvKNot">Not (isteğe bağlı)</label><input id="rvKNot" maxlength="300" placeholder="Örn. Dosyanızı hazır getirin" autocomplete="off"></div>' +
      '<button type="button" class="rv-b" id="rvKTamam" style="margin-top:14px">Kabul et</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    if (heyet && g.muhatap_sifat) rpc('gorusme_ekip', { p_sifat: g.muhatap_sifat }).then(function (l) {
      var kap = md.querySelector('#rvKEkip'); if (!kap || !l || !l.length) return;
      kap.innerHTML = '<label>Yanına ekip al (isteğe bağlı)</label>' + l.map(function (x) { return '<label class="rv-sec"><input type="checkbox" data-rv-uye="' + esc(x.kad) + '"><span><b>' + esc(x.ad || x.kad) + '</b><small>' + esc(x.unvan || '') + '</small></span></label>'; }).join('');
    }, function () {});
    md.querySelector('#rvKTamam').onclick = function () {
      var uye = [].map.call(md.querySelectorAll('[data-rv-uye]:checked'), function (x) { return x.getAttribute('data-rv-uye'); });
      calistir(this, function () { return rpc('gorusme_yanit', { p_id: g.id, p_karar: 'kabul', p_not: md.querySelector('#rvKNot').value.trim() || null, p_bas: null, p_heyet: uye.length ? uye : null }); })
        .then(function (r) { modalKapat(); if (r && r.tamam) tst('Görüşme kesinleşti.'); }).catch(function () {});
    };
  }
  function karsiPencere(g) {
    stil();
    var a = (S.merkez && S.merkez.ayar) || { en_gec_gun: 7 };
    var m = modal('<h3 class="rv-h3">Başka saat öner</h3><p class="rv-p">İstenen saat: ' + (g.bas ? ts(g.bas) : '') + '. Önerini talep eden onaylarsa görüşme kesinleşir.</p><div class="rv-f">' + zamanHtml('rvO', 10, a.en_gec_gun, g.bas ? ms(g.bas) + 3600000 : null) +
      '<label for="rvONot">Not (isteğe bağlı)</label><input id="rvONot" maxlength="300" placeholder="Örn. O saatte Genel Kurul var" autocomplete="off"></div>' +
      '<button type="button" class="rv-b" id="rvOTamam" style="margin-top:14px">Bu saati öner</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvOTamam').onclick = function () {
      var bas; try { bas = zamanOku(md, 'rvO'); } catch (err) { return tst(hataYaz(err), true); }
      calistir(this, function () { return rpc('gorusme_yanit', { p_id: g.id, p_karar: 'karsi', p_not: md.querySelector('#rvONot').value.trim() || null, p_bas: bas, p_heyet: null }); })
        .then(function (r) { modalKapat(); if (r && r.tamam) tst('Önerin iletildi.'); }).catch(function () {});
    };
  }
  function redPencere(id) {
    stil();
    var m = modal('<h3 class="rv-h3">Talebi reddet</h3><p class="rv-p">Talep eden bilgilendirilir. İstersen kısa bir not ekle.</p><div class="rv-f"><label for="rvRNot">Not (isteğe bağlı)</label><input id="rvRNot" maxlength="300" placeholder="Örn. Bu konuda il başkanlığımıza başvurun" autocomplete="off"></div>' +
      '<button type="button" class="rv-b kir" id="rvRTamam" style="margin-top:14px">Reddet</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvRTamam').onclick = function () {
      calistir(this, function () { return rpc('gorusme_yanit', { p_id: id, p_karar: 'red', p_not: md.querySelector('#rvRNot').value.trim() || null, p_bas: null, p_heyet: null }); })
        .then(function () { modalKapat(); tst('Talep reddedildi.'); }).catch(function () {});
    };
  }
  function iptalPencere(id, g) {
    stil();
    var kesin = g && g.durum === 'kabul', ziy = g && g.tur === 'ziyaret';
    var m = modal('<h3 class="rv-h3">' + (ziy ? 'Ziyareti iptal et' : kesin ? 'Görüşmeyi iptal et' : 'Talebi geri çek') + '</h3><p class="rv-p">' + (kesin || ziy ? 'Katılımcılar bilgilendirilir.' : 'Talep kapanır; daha sonra yeniden isteyebilirsin.') + '</p>' +
      '<div class="rv-f"><label for="rvINot">Gerekçe (isteğe bağlı)</label><input id="rvINot" maxlength="200" autocomplete="off"></div>' +
      '<button type="button" class="rv-b kir" id="rvITamam" style="margin-top:14px">' + (kesin || ziy ? 'İptal et' : 'Geri çek') + '</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvITamam').onclick = function () {
      calistir(this, function () { return rpc('gorusme_iptal', { p_id: id, p_neden: md.querySelector('#rvINot').value.trim() || null }); })
        .then(function () { modalKapat(); tst(kesin || ziy ? 'İptal edildi.' : 'Talep geri çekildi.'); }).catch(function () {});
    };
  }
  /* ---------------------------------------------------------------- 30.12.2026: hatıra fotoğrafı (ani_gorusme*, çizim ve paylaşma hatira.js)
     Randevu ve heyette iki taraf da isterse çekilir; açık ziyarette ev sahibi çeker, söz alan konuklar görünür. */
  function fotoVar() { return !!(window.ANI && ANI.bulusma && ANI.bulusma()); }
  function fotoAl(id) { return fotoVar() ? rpc('ani_gorusme', { p_id: id }).catch(function () { return null; }) : Promise.resolve(null); }
  function fotoDug(ne, ad, cls) { return '<button type="button" class="' + cls + '" data-rv-foto="' + ne + '">' + ad + '</button>'; }
  function fotoSoru(s) { return '<b>' + esc(s.kim || 'Karşı taraf') + '</b> bu görüşmeden bir hatıra fotoğrafı istiyor. Çekilirse Kürsü’de paylaşılabilir, konuştuklarınız görünmez.'; }
  function fotoKutu(s) {
    if (!s || s.d === 'yok') return '';
    var n = function (m) { return '<div class="rv-alt">' + m + '</div>'; }, ic = s.d === 'cekildi' ? fotoDug('ac', 'Fotoğrafı aç', 'rv-b') + n('Fotoğraftaki herkes Kürsü’de paylaşabilir.')
      : s.d === 'iste' ? fotoDug('iste', 'Fotoğraf iste', 'rv-b') + n('Karşı taraf kabul edince çekilir. Konuştuklarınız görünmez.')
      : s.d === 'cek' ? fotoDug('iste', 'Konuklarla fotoğraf çek', 'rv-b') + n('Söz alan konuklar görünür. Bir kez çekilir.')
      : s.d === 'bana' ? n(fotoSoru(s)) + '<div class="rv-ey">' + fotoDug('kabul', 'Fotoğraf çektir', 'rv-b') + fotoDug('red', 'İstemiyorum', 'rv-b iki') + '</div>'
      : n(s.d === 'bekliyor' ? 'İsteğin iletildi, yanıt bekleniyor.' : s.d === 'karsi_yok' ? 'Karşı taraf odaya girince fotoğraf isteyebilirsin.' : s.d === 'konuk_yok' ? 'Bir konuk söz alınca fotoğraf çekebilirsin.' : 'Karşı taraf fotoğraf istemedi.');
    return '<div class="rv-kutu"><h4>Hatıra fotoğrafı</h4>' + ic + '</div>';
  }
  function fotoIs(ne, id, b, s) {
    if (ne === 'ac') { try { modalKapat(); } catch (e) {} ANI.fotoAc(s.foto); return Promise.resolve(s); }
    b.disabled = true;
    return (ne === 'iste' ? rpc('ani_gorusme_iste', { p_id: id }) : rpc('ani_gorusme_yanit', { p_id: id, p_kabul: ne === 'kabul' })).then(function (r) {
      if (r.d === 'cekildi') { try { modalKapat(); } catch (e) {} ANI.fotoAc(r.foto); } else tst(r.d === 'bekliyor' ? 'İsteğin iletildi.' : 'Yanıtın iletildi.');
      return r;
    }, function (err) { b.disabled = false; var m = hataYaz(err); tst(m, true); if (/karakterini oluştur/i.test(m) && window.KRKE) { try { modalKapat(); } catch (e) {} KRKE.ac('olustur'); } return s; });
  }
  function beyanPencere(id) {
    stil();
    var m = modal('<h3 class="rv-h3">“Görüştük” açıklaması</h3><p class="rv-p">Görüşme, tarafları ve konusuyla Gündem akışında duyurulur. İstersen kısa bir açıklama ekle; karşı taraf da kendi açıklamasını yapabilir.</p>' +
      '<div class="rv-f"><label for="rvBMetin">Açıklaman (isteğe bağlı)</label><textarea id="rvBMetin" maxlength="400" placeholder="Örn. Verimli bir görüşme oldu; talebimizi ilettik."></textarea></div>' +
      '<button type="button" class="rv-b altin" id="rvBTamam" style="margin-top:14px">Kamuoyuna duyur</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvBTamam').onclick = function () {
      calistir(this, function () { return rpc('gorusme_beyan', { p_id: id, p_metin: md.querySelector('#rvBMetin').value.trim() || null }); })
        .then(function (r) { modalKapat(); tst(r && r.ikisi ? 'Duyuruldu: iki taraf da görüşmeyi doğruladı.' : 'Görüşme kamuoyuna duyuruldu.'); }).catch(function () {});
    };
  }
  function kapaliAyar() {
    stil();
    var v = S.merkez || {};
    if (v.kapali) return calistir(null, function () { return rpc('gorusme_kapali_ayarla', { p_kapali: false, p_not: null }); }, 'Yeniden randevu kabul ediyorsun.').catch(function () {});
    var m = modal('<h3 class="rv-h3">Randevu kabul etme</h3><p class="rv-p">Açıkken sana yeni randevu talebi gönderilemez. Kesinleşmiş görüşmelerin etkilenmez; istediğin an yeniden açabilirsin.</p>' +
      '<div class="rv-f"><label for="rvKpNot">Talep edenlerin göreceği not (isteğe bağlı)</label><input id="rvKpNot" maxlength="160" placeholder="Örn. Seçim haftası; il başkanlığımıza başvurun" autocomplete="off"></div>' +
      '<button type="button" class="rv-b" id="rvKpTamam" style="margin-top:14px">Randevu kabulünü kapat</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvKpTamam').onclick = function () {
      calistir(this, function () { return rpc('gorusme_kapali_ayarla', { p_kapali: true, p_not: md.querySelector('#rvKpNot').value.trim() || null }); }).then(function () { modalKapat(); tst('Randevu kabulü kapatıldı.'); }).catch(function () {});
    };
  }

  /* ---------------------------------------------------------------- ziyaret planla */
  function ziyaretPlanla() {
    stil();
    var v = S.merkez, sif = ((v && v.sifatlarim) || []).filter(function (s) { return s.ziyaret; });
    if (!sif.length) return tst('Ziyareti makam sahipleri planlar.', true);
    var iller = ''; try { iller = VERI.iller.slice().sort(function (a, b) { return String(a.ad).localeCompare(String(b.ad), 'tr'); }).map(function (i) { return '<option value="' + i.id + '"' + (v.il_id === i.id ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join(''); } catch (e) {}
    var m = modal('<h3 class="rv-h3">Ziyaret planla</h3><p class="rv-p">Günü ve saati belirle; o saatte ' + v.ayar.ziyaret_dk + ' dakikalık ziyaret odası açılır. Katılabilecek oyunculara ziyaret başlarken bildirim gider; odada seninle yazışır, taleplerini iletirler.</p><div class="rv-f">' +
      (sif.length > 1 ? '<label for="rvZS">Hangi makamınla?</label><select id="rvZS">' + sif.map(function (s) { return '<option value="' + esc(s.sifat) + '">' + esc(s.unvan) + '</option>'; }).join('') + '</select>' : '') +
      '<label for="rvZT">Ziyaret türü</label><select id="rvZT"></select><small class="ip" id="rvZTip"></small>' +
      '<div id="rvZIlKap"><label for="rvZIl">İl</label><select id="rvZIl">' + iller + '</select></div>' +
      '<label for="rvZB">Başlık</label><input id="rvZB" maxlength="100" placeholder="Örn. Çarşı esnafıyla kira ve kredi sorunları" autocomplete="off">' +
      '<label for="rvZN">Açıklama (isteğe bağlı)</label><textarea id="rvZN" maxlength="600" placeholder="Neyi konuşmak istiyorsun, kimleri bekliyorsun?"></textarea>' +
      zamanHtml('rvZZ', v.ayar.ziyaret_en_erken_dk, v.ayar.en_gec_gun) +
      '<small class="ip">Bir günde 1, haftada en çok 3 ziyaret planlayabilirsin. Konuklar söz alırsa kıdem kazanırsın; ilin memnuniyeti artar.</small></div>' +
      '<button type="button" class="rv-b altin" id="rvZTamam" style="margin-top:14px">Ziyareti planla</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    var sEl = md.querySelector('#rvZS'), tEl = md.querySelector('#rvZT'), ilKap = md.querySelector('#rvZIlKap'), ip = md.querySelector('#rvZTip');
    function secili() { return sEl ? sif.find(function (s) { return s.sifat === sEl.value; }) : sif[0]; }
    function ipucu() { var x = TUR_ZIY[tEl.value]; ip.textContent = x ? x[1] : ''; }
    function sifatCiz() {
      var s = secili(); tEl.innerHTML = (s.ziyaret_turleri || []).map(function (k) { return '<option value="' + k + '">' + esc((TUR_ZIY[k] || [k])[0]) + '</option>'; }).join('');
      ilKap.style.display = s.il_sabit ? 'none' : ''; ipucu();
      if (s.il_sabit) ip.textContent = (ip.textContent ? ip.textContent + ' ' : '') + 'Ziyaret ' + (s.il || 'kendi ilinde') + ' ilinde yapılır.';
    }
    if (sEl) sEl.addEventListener('change', sifatCiz); tEl.addEventListener('change', function () { ipucu(); var s = secili(); if (s.il_sabit) ip.textContent += ' Ziyaret ' + (s.il || 'kendi ilinde') + ' ilinde yapılır.'; }); sifatCiz();
    md.querySelector('#rvZTamam').onclick = function () {
      var s = secili(), bas; try { bas = zamanOku(md, 'rvZZ'); } catch (err) { return tst(hataYaz(err), true); }
      var baslik = md.querySelector('#rvZB').value.trim(); if (baslik.length < 5) return tst('Başlığı en az 5 karakterle yaz.', true);
      calistir(this, function () { return rpc('gorusme_ziyaret_planla', { p_sifat: s.sifat, p_tur: tEl.value, p_il: s.il_sabit ? null : +md.querySelector('#rvZIl').value, p_baslik: baslik, p_not: md.querySelector('#rvZN').value.trim() || null, p_bas: bas }); })
        .then(function () { modalKapat(); tst('Ziyaretin planlandı ve duyuruldu.'); }).catch(function () {});
    };
  }

  /* ---------------------------------------------------------------- il ziyaret takvimi */
  function takvimYukle(il) {
    var kap = document.getElementById('rvTakvim'); if (!kap) return Promise.resolve();
    return rpc('gorusme_ziyaretler', { p_il: il || null }).then(function (v) {
      var k2 = document.getElementById('rvTakvim'); if (!k2) return;
      S.takvim = [].concat(v.yaklasan || [], v.gecmis || []); S.takvimIl = v.il_id;
      var iller = ''; try { iller = VERI.iller.slice().sort(function (a, b) { return String(a.ad).localeCompare(String(b.ad), 'tr'); }).map(function (i) { return '<option value="' + i.id + '"' + (v.il_id === i.id ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join(''); } catch (e) {}
      k2.innerHTML = '<div class="rv-f"><label for="rvTIl">İl</label><select id="rvTIl">' + iller + '</select></div>' +
        bolumHtml('Planlanan ziyaretler', '', v.yaklasan || [], 'ziyaret', esc(v.il || 'Bu il') + ' için planlanmış ziyaret yok.') +
        bolumHtml('Yapılan ziyaretler', 'tutanaklar', v.gecmis || [], 'gecmis', 'Henüz yapılmış ziyaret yok.');
      var sel = k2.querySelector('#rvTIl'); if (sel) sel.onchange = function () { k2.innerHTML = '<div class="yukleniyor">Yükleniyor…</div>'; takvimYukle(+sel.value); };
    }, function (err) { var k2 = document.getElementById('rvTakvim'); if (k2) k2.innerHTML = '<div class="rv-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function takvimEkrani(il) {
    stil(); iskelet('Ziyaret Takvimi', '<div id="rvTakvim"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    return takvimYukle(S.takvimIl || il);
  }
  window.randevuZiyaretTakvimi = function (il) { S.takvimIl = il || null; ekranAc(function () { return takvimEkrani(il); }); };

  /* ---------------------------------------------------------------- ayrıntı penceresi */
  function talepHtml(x, d) {
    var ds = TALEP_DURUM[x.durum] || TALEP_DURUM.acik, y = d.yapabilirim || {};
    var h = '<div class="rv-tl" data-rv-talep="' + x.id + '"><div class="rv-tu"><b>' + esc((x.kisi && (x.kisi.ad || x.kisi.kad)) || '') + (x.benim ? ' (sen)' : '') + '</b><span class="rv-rz ' + (ds[1] || 'gri') + '">' + ds[0] + '</span></div><p>' + esc(x.metin) + '</p>' +
      (x.yanit ? '<div class="yn">' + esc(x.yanit) + '</div>' : '') + '<div class="dg">';
    if (y.destek && !x.benim) h += '<button type="button" class="' + (x.destekledim ? 'on' : '') + '" data-rv-tey="destek">' + (x.destekledim ? '✓ Destekliyorum' : 'Destekle') + ' · ' + (x.destek || 0) + '</button>';
    else h += '<button type="button" disabled style="opacity:.7">' + (x.destek || 0) + ' destek</button>';
    if (y.talep_yanit) h += '<button type="button" data-rv-tey="not_alindi">Not aldım</button><button type="button" data-rv-tey="takipte">Takip edeceğim</button><button type="button" data-rv-tey="cozuldu">Çözüldü</button><button type="button" data-rv-tey="olumsuz">Olumsuz</button>';
    if (d.mod) h += '<button type="button" data-rv-tey="kaldir" style="color:#ff9ea3">Yönetim: kaldır</button>';
    return h + '</div></div>';
  }
  function detayHtml(d) {
    var ziy = d.tur === 'ziyaret', y = d.yapabilirim || {}, t = an(), canli = d.durum === 'kabul' && t >= ms(d.bas) && t < ms(d.bit), bekleKapanis = d.durum === 'kabul' && t >= ms(d.bit);
    var h = '<div class="rv-ku" style="margin-bottom:8px"><span class="rv-rz ' + (ziy ? 'ziy' : d.tur === 'heyet' ? 'heyet' : '') + '">' + esc(turAd(d)) + (ziy && d.il ? ' · ' + esc(d.il) : '') + '</span>' + durumRozet(d) + '</div>' +
      '<h3 class="rv-h3">' + esc(d.konu) + '</h3><p class="rv-p">' + ts(d.durum === 'karsi' && d.oneri_bas ? d.oneri_bas : d.bas) + ' – ' + st(d.durum === 'karsi' && d.oneri_bas ? ms(d.oneri_bas) + (ms(d.bit) - ms(d.bas)) : d.bit) + ' · ' + dk(d) + ' dakika</p>';
    if (d.aciklama) h += '<p class="rv-konu">' + esc(d.aciklama) + '</p>';
    h += '<div class="rv-kutu"><h4>' + (ziy ? 'Ev sahibi' : 'Taraflar') + '</h4>' + kisiSatir(d.acan, ziy ? d.acan_unvan : (d.acan_kurum ? d.acan_kurum + ' heyeti · ' + d.acan_unvan : unv(d.acan_unvan)));
    if (!ziy) {
      (d.heyet && d.heyet.acan || []).forEach(function (k) { h += '<div style="margin:8px 0 0 12px">' + kisiSatir(k, k.unvan, 30) + '</div>'; });
      h += '<div style="height:12px"></div>' + kisiSatir(d.muhatap, unv(d.muhatap_unvan));
      (d.heyet && d.heyet.muhatap || []).forEach(function (k) { h += '<div style="margin:8px 0 0 12px">' + kisiSatir(k, k.unvan, 30) + '</div>'; });
    }
    h += '</div>';
    if (ziy) {
      var tz = TUR_ZIY[d.ziyaret_tur];
      h += '<div class="rv-alt">' + esc(tz ? tz[1] : '') + (d.uygun === false && d.uygun_degil ? ' <b style="color:#ff9ea3">' + esc(d.uygun_degil) + '</b>' : '') + '</div>' +
        '<div class="rv-alt">' + (d.durum === 'bitti' ? (d.katilimci || 0) + ' katılımcı' : (d.giren || 0) + ' kişi odada' + (d.katilimci > d.giren ? ' · ' + d.katilimci + ' kişi katılacağını bildirdi' : '')) + ' · ' + (d.soz_alan || 0) + ' kişi söz aldı</div>';
    }
    if (d.yanit_not) h += '<div class="rv-alt">Yanıt notu: ' + esc(d.yanit_not) + '</div>';
    if (d.iptal_neden && d.durum === 'iptal') h += '<div class="rv-alt">İptal: ' + esc(d.iptal_neden) + '</div>';
    if (d.durum === 'karsi') h += '<div class="rv-alt">İstenen saat ' + ts(d.bas) + ' idi; muhatap <b style="color:#f3d48a">' + ts(d.oneri_bas) + '</b> saatini önerdi.</div>';
    if (bekleKapanis) h += '<div class="rv-alt">Süre doldu; sonuç bir dakika içinde işlenir.</div>';
    if (d.gizli) h += '<div class="rv-bos" style="margin-top:12px">Bu kayıt oyun yönetimince kaldırıldı.</div>';
    var b = d.beyanlar || {};
    if (b.acan || b.muhatap) {
      h += '<div class="rv-kutu"><h4>Görüştük açıklamaları</h4>';
      if (b.acan) h += '<div class="rv-beyan"><b>' + esc(d.acan && d.acan.ad) + ':</b> ' + (b.acan.metin ? esc(b.acan.metin) : 'Görüşmeyi doğruladı.') + '</div>';
      if (b.muhatap) h += '<div class="rv-beyan" style="margin-top:8px"><b>' + esc(d.muhatap && d.muhatap.ad) + ':</b> ' + (b.muhatap.metin ? esc(b.muhatap.metin) : 'Görüşmeyi doğruladı.') + '</div>';
      h += '</div>';
    } else if (!ziy && d.durum === 'bitti' && d.sonuc === 'gerceklesti' && !d.gizli) h += '<div class="rv-alt">Taraflar görüşmeyi ' + ts(d.beyan_son) + ' tarihine kadar “Görüştük” açıklamasıyla kamuoyuna duyurabilir.</div>';
    h += '<div class="rv-ey" data-rv-id="' + d.id + '">';
    if (y.yanitla) h += '<button type="button" class="rv-b" data-rv-ey="kabul">Kabul et</button><button type="button" class="rv-b iki" data-rv-ey="karsi">Başka saat öner</button><button type="button" class="rv-b kir" data-rv-ey="red">Reddet</button>';
    if (y.karsi_yanit) h += '<button type="button" class="rv-b" data-rv-ey="onay">Önerilen saati onayla</button><button type="button" class="rv-b kir" data-rv-ey="vazgec">Vazgeç</button>';
    if (y.gir) h += '<button type="button" class="rv-b' + (canli ? '' : ' iki') + '" data-rv-ey="gir">' + (d.durum === 'bitti' ? 'Görüşme kaydını aç' : 'Odaya gir') + '</button>';
    if (y.hatirlat) h += '<button type="button" class="rv-b iki" data-rv-ey="hatirlat">' + (d.hatirlatiyorum ? '✓ Katılacağım (vazgeç)' : 'Katılacağım, haber ver') + '</button>';
    if (y.beyan) h += '<button type="button" class="rv-b altin" data-rv-ey="beyan">“Görüştük” açıklaması yap</button>';
    if (y.bitir) h += '<button type="button" class="rv-b kir" data-rv-ey="bitir">Ziyareti şimdi bitir</button>';
    if (y.iptal) h += '<button type="button" class="rv-b kir kc" data-rv-ey="iptal">' + (ziy ? 'Ziyareti iptal et' : d.durum === 'kabul' ? 'Görüşmeyi iptal et' : d.benim_taraf === 'acan' ? 'Talebi geri çek' : 'Görüşmeyi iptal et') + '</button>';
    h += '</div><div data-rv-foto-yer></div>';
    if (ziy) {
      var tl = d.talepler || [];
      h += '<div class="rv-kutu"><h4>Talepler (' + tl.length + ')</h4>' + (y.talep ? '<button type="button" class="rv-b kc" data-rv-talep-yeni="1" style="margin-bottom:10px">Talep ilet</button>' : '') +
        (tl.length ? tl.map(function (x) { return talepHtml(x, d); }).join('') : '<div class="rv-alt" style="margin-top:0">' + (d.durum === 'bitti' ? 'Bu ziyarette talep iletilmedi.' : 'Henüz talep yok. Ziyaret sürerken katılan herkes bir talep iletebilir; ev sahibi yanıtlar.') + '</div>') + '</div>';
    }
    if (d.mod && !d.gizli) h += '<button type="button" class="rv-b kir kc" data-rv-mod="1" style="margin-top:12px">Yönetim: bu kaydı kaldır</button>';
    return h + '<button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>';
  }
  function detayAc(id) {
    stil();
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>'), md = modalGovde(m), d = null;
    function yukle() {
      return rpc('gorusme_detay', { p_id: id }).then(function (v) { d = v; if (document.body.contains(md)) md.innerHTML = '<div class="tutamak"></div>' + detayHtml(v); fotoYukle(); },
        function (err) { if (document.body.contains(md)) md.innerHTML = '<div class="rv-bos">' + esc(hataYaz(err)) + '</div><button type="button" class="btn ikinci" onclick="modalKapat()">Kapat</button>'; });
    }
    var fs = null;
    function fotoYukle(r) { return (r ? Promise.resolve(r) : fotoAl(id)).then(function (s) { fs = s; var y = md.querySelector('[data-rv-foto-yer]'); if (y) y.innerHTML = fotoKutu(s); }); }
    m.addEventListener('click', function (ev) {
      var b = ev.target.closest('[data-rv-ey]');
      var fb = ev.target.closest('[data-rv-foto]'); if (fb) { ev.preventDefault(); ev.stopPropagation(); fotoIs(fb.getAttribute('data-rv-foto'), id, fb, fs).then(fotoYukle); return; }
      if (b && d) {
        ev.preventDefault(); ev.stopPropagation(); var ne = b.getAttribute('data-rv-ey');
        if (ne === 'kabul') return kabulPencere(d);
        if (ne === 'karsi') return karsiPencere(d);
        if (ne === 'iptal') return iptalPencere(id, d);
        if (ne === 'bitir') return onayla('Ziyaret şimdi bitsin mi?', 'Oda yazmaya kapanır, tutanak yayımlanır. Talepleri sonra da yanıtlayabilirsin.', 'Ziyareti bitir', true).then(function (e) { if (e) calistir(b, function () { return rpc('gorusme_iptal', { p_id: id, p_neden: null }); }, 'Ziyaret bitiriliyor.').then(function () { modalKapat(); }).catch(function () {}); });
        if (ne === 'onay' || ne === 'hatirlat') { var pr = eylem(ne, id, b); if (pr && pr.then) pr.then(yukle, function () {}); return; }
        return eylem(ne, id, b);
      }
      if (ev.target.closest('[data-rv-talep-yeni]')) { ev.preventDefault(); return talepPencere(id); }
      var te = ev.target.closest('[data-rv-tey]');
      if (te && d) {
        ev.preventDefault(); var tid = +te.closest('[data-rv-talep]').getAttribute('data-rv-talep'), ne2 = te.getAttribute('data-rv-tey');
        if (ne2 === 'destek') return calistir(te, function () { return rpc('gorusme_talep_destek', { p_talep: tid }); }).then(yukle, function () {});
        if (ne2 === 'kaldir') { var g1 = prompt('Kaldırma gerekçesi (oyuncuya bildirilir):', ''); if (!g1) return; return calistir(te, function () { return rpc('mod_gorusme_kaldir', { p_id: id, p_talep: tid, p_gerekce: g1 }); }, 'Talep kaldırıldı.').then(yukle, function () {}); }
        return talepYanitPencere(tid, ne2, id);
      }
      if (ev.target.closest('[data-rv-mod]')) { var g2 = prompt('Kaldırma gerekçesi (kaydın sahibine bildirilir):', ''); if (!g2) return; calistir(null, function () { return rpc('mod_gorusme_kaldir', { p_id: id, p_talep: null, p_gerekce: g2 }); }, 'Kayıt kaldırıldı.').then(yukle, function () {}); }
    });
    return yukle();
  }
  window.randevuDetay = detayAc;
  function talepPencere(id) {
    stil();
    var m = modal('<h3 class="rv-h3">Talep ilet</h3><p class="rv-p">Bu ziyarette bir talep iletebilirsin. Talebin odada herkese görünür, tutanağa geçer; ev sahibi yanıtlar, diğer katılımcılar destekleyebilir.</p>' +
      '<div class="rv-f"><label for="rvTMetin">Talebin</label><textarea id="rvTMetin" maxlength="300" placeholder="Örn. Çarşıdaki otopark sorunu için Meclis’te önerge verilsin"></textarea></div>' +
      '<button type="button" class="rv-b" id="rvTTamam" style="margin-top:14px">Talebi ilet</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#rvTTamam').onclick = function () {
      var mt = md.querySelector('#rvTMetin').value.trim(); if (mt.length < 10) return tst('Talebini en az 10 karakterle yaz.', true);
      calistir(this, function () { return rpc('gorusme_talep_ilet', { p_id: id, p_metin: mt }); }).then(function () { modalKapat(); tst('Talebin iletildi.'); if (S.oda && S.oda.id === id) odaBilgiTazele(); }).catch(function () {});
    };
  }
  function talepYanitPencere(tid, durum, gid) {
    stil();
    var ad = TALEP_DURUM[durum] ? TALEP_DURUM[durum][0] : 'Yanıtla';
    var m = modal('<h3 class="rv-h3">Talebi yanıtla: ' + esc(ad) + '</h3><p class="rv-p">Yanıtın talep sahibine bildirilir ve ziyaret tutanağında herkese görünür.</p>' +
      '<div class="rv-f"><label for="rvYMetin">Açıklama' + (durum === 'olumsuz' ? '' : ' (isteğe bağlı)') + '</label><textarea id="rvYMetin" maxlength="300" placeholder="Ne yapacağını kısaca yaz"></textarea></div>' +
      '<button type="button" class="rv-b" id="rvYTamam" style="margin-top:14px">Yanıtı kaydet</button><button type="button" class="btn ikinci" id="rvYGeri">Geri</button>'), md = modalGovde(m);
    md.querySelector('#rvYGeri').onclick = function () { detayAc(gid); };
    md.querySelector('#rvYTamam').onclick = function () {
      calistir(this, function () { return rpc('gorusme_talep_yanit', { p_talep: tid, p_durum: durum, p_metin: md.querySelector('#rvYMetin').value.trim() || null }); }, 'Yanıt kaydedildi.').then(function () { detayAc(gid); }).catch(function () {});
    };
  }

  /* ---------------------------------------------------------------- görüşme odası (sohbet ekranı + geri sayım şeridi) */
  function odaAc(id, b) {
    stil();
    if (typeof window.sohbetEkrani !== 'function') return tst('Sohbet ekranı açılamadı. Uygulamayı kapatıp yeniden aç.', true);
    if (b) b.disabled = true;
    return rpc('gorusme_gir', { p_id: id }).then(function (r) {
      if (b) b.disabled = false;
      try { modalKapat(); } catch (e) {}
      ozetAl(true);
      ekranAc(function () { return odaCiz(id, r); });
    }, function (err) { if (b) b.disabled = false; tst(hataYaz(err), true); });
  }
  window.randevuOda = odaAc;
  function odaCiz(id, r) {
    // Ekran yeniden çizilirken (geri dönüş, yenileme) oda bilgisi tazelenir.
    var bilgi = S.oda && S.oda.id === id ? S.oda : { id: id, bas: ms(r.bas), bit: ms(r.bit), tur: r.tur, baslik: r.baslik, talep: 0, evre: null };
    S.oda = bilgi; bilgi.no = ekranNo();
    var p = window.sohbetEkrani('gr:' + id);
    odaSerit();
    Promise.resolve(p).then(function () { odaSerit(); odaYazi(); odaBilgiTazele(); }, function () {});
    return p;
  }
  function odaEvre(t) { var o = S.oda; return t < o.bas ? 'once' : t < o.bit ? 'canli' : 'bitti'; }
  function odaSerit() {
    var o = S.oda, ust = document.querySelector('.shk-kanal .shk-ust'); if (!o || !ust) return;
    var e = document.getElementById('rvOda');
    if (!e) { e = document.createElement('div'); e.id = 'rvOda'; ust.insertAdjacentElement('afterend', e); }
    var t = an(), ev = odaEvre(t), ziy = o.tur === 'ziyaret', cev = document.getElementById('shkCev');
    if (cev) cev.style.display = 'none';   // genel "çevrimiçi oyuncular" listesi bu odayla ilgili değil
    o.evre = ev;
    e.className = 'rv-oda ' + (ev === 'once' ? 'bekliyor' : ev === 'bitti' ? 'bitti' : '');
    e.innerHTML = '<div class="rv-oda-ust"><b><i></i><span id="rvOdaDurum">' + (ev === 'once' ? 'Oda ' + st(o.bas) + '’de açılır' : ev === 'canli' ? (ziy ? 'Ziyaret sürüyor' : 'Görüşme sürüyor') : 'Süre doldu · oda salt okunur') + '</span></b><span id="rvOdaSure">' + (ev === 'once' ? kisaKalan(o.bas - t) : ev === 'canli' ? kisaKalan(o.bit - t) : st(o.bas) + '–' + st(o.bit)) + '</span></div>' +
      (o.konu ? '<div class="rv-oda-k">' + esc(o.konu) + '</div>' : '') +
      '<div class="rv-oda-dug">' + (ziy && ev === 'canli' && o.talepHak ? '<button type="button" class="ana" data-rv-oda="talep">Talep ilet</button>' : '') +
      (ziy ? '<button type="button" data-rv-oda="detay">Talepler' + (o.talep ? ' (' + o.talep + ')' : '') + '</button>' : '') +
      '<button type="button" data-rv-oda="detay">' + (ziy ? 'Ziyaret bilgisi' : ev === 'bitti' ? 'Görüşme sayfası' : 'Görüşme bilgisi') + '</button>' + odaFoto(o) + '</div>' + (o.foto && o.foto.d === 'bana' ? '<div class="rv-oda-k" style="opacity:1;font-size:14px">' + fotoSoru(o.foto) + '</div><div class="rv-oda-dug"><button type="button" class="ana" data-rv-ofoto="kabul">Fotoğraf çektir</button><button type="button" data-rv-ofoto="red">İstemiyorum</button></div>' : '');
  }
  function odaFoto(o) {
    var s = o.foto; if (!s) return '';
    return s.d === 'cekildi' ? '<button type="button" class="ana" data-rv-ofoto="ac">Fotoğrafı aç</button>' : s.d === 'iste' ? '<button type="button" data-rv-ofoto="iste">Fotoğraf iste</button>' : s.d === 'cek' ? '<button type="button" data-rv-ofoto="iste">Fotoğraf çek</button>' : s.d === 'bekliyor' ? '<button type="button" disabled style="opacity:.6">Fotoğraf yanıtı bekleniyor</button>' : '';
  }
  function odaFotoTazele(r) {
    var o = S.oda; if (!o) return;
    (r ? Promise.resolve(r) : fotoAl(o.id)).then(function (s) { if (S.oda !== o || JSON.stringify(s) === JSON.stringify(o.foto)) return; o.foto = s; if (document.getElementById('rvOda')) odaSerit(); });
  }
  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest('[data-rv-ofoto]'); if (!b || !S.oda || !S.oda.foto) return;
    ev.preventDefault(); fotoIs(b.getAttribute('data-rv-ofoto'), S.oda.id, b, S.oda.foto).then(odaFotoTazele);
  });
  function odaYazi() {
    var o = S.oda, yb = document.getElementById('yazbar'); if (!o || !document.getElementById('rvOda')) return;
    var ta = document.getElementById('yaz'); if (ta && odaEvre(an()) === 'canli') { ta.placeholder = o.tur === 'ziyaret' ? 'Ziyarette söz al' : 'Görüşmeye yaz'; ta.maxLength = 1500; }
    if (!yb || ta) return;
    var ev = odaEvre(an());
    yb.innerHTML = '<div class="shk-not"><span>' + (ev === 'once' ? 'Oda ' + st(o.bas) + '’de yazmaya açılır. Karşı tarafı burada bekleyebilirsin.' : 'Süre doldu; bu oda artık yazmaya kapalı. Konuşulanlar 30 gün boyunca burada okunabilir.') + '</span></div>';
  }
  function odaBilgiTazele() {
    var o = S.oda; if (!o) return; odaFotoTazele();
    rpc('gorusme_detay', { p_id: o.id }).then(function (d) {
      if (!S.oda || S.oda.id !== o.id) return;
      o.bas = ms(d.bas); o.bit = d.durum === 'bitti' ? Math.min(ms(d.bit), an()) : ms(d.bit); o.konu = d.konu; o.talep = (d.talepler || []).length; o.talepHak = !!(d.yapabilirim && d.yapabilirim.talep); o.tur = d.tur;
      if (document.getElementById('rvOda')) odaSerit();
    }, function () {});
  }
  var odaSay = 0;
  function odaSaniye(t) {
    var o = S.oda; if (!o) return;
    var e = document.getElementById('rvOda');
    if (!e) { if (o.no !== ekranNo()) S.oda = null; return; }
    var ev = odaEvre(t), sure = document.getElementById('rvOdaSure');
    if (ev !== o.evre) {
      var onceki = o.evre; o.evre = ev;
      if (onceki === 'once' && ev === 'canli') { try { yenidenCiz(); } catch (er) {} return; }   // yazma kutusu açılsın
      odaSerit();
      if (ev === 'bitti') { var yb = document.getElementById('yazbar'); if (yb) yb.innerHTML = '<div class="shk-not"><span>Süre doldu; oda yazmaya kapandı. ' + (o.tur === 'ziyaret' ? 'Talepler ve yanıtları ziyaret tutanağında.' : 'Görüşme sayfasından “Görüştük” açıklaması yapabilirsin.') + '</span></div>'; ozetAl(true); }
      return;
    }
    if (sure) sure.textContent = ev === 'once' ? kisaKalan(o.bas - t) : ev === 'canli' ? kisaKalan(o.bit - t) : st(o.bas) + '–' + st(o.bit);
    if (++odaSay % 40 === 0 && ev !== 'bitti') odaBilgiTazele(); else if (odaSay % 10 === 0 && o.foto && !/^(yok|cekildi|red)$/.test(o.foto.d)) odaFotoTazele();   // istek ve yanıt 10 sn içinde görünür; yalnız görüşmenin iki başı sorar
  }
  document.addEventListener('click', function (ev) {
    var b = ev.target && ev.target.closest && ev.target.closest('[data-rv-oda]'); if (!b || !S.oda) return;
    ev.preventDefault(); var ne = b.getAttribute('data-rv-oda');
    if (ne === 'talep') talepPencere(S.oda.id); else detayAc(S.oda.id);
  });

  /* ---------------------------------------------------------------- oyuncu kartı: "Randevu / görüşme iste" */
  try {
    if (typeof oyuncuKart === 'function') {
      var asilKart = oyuncuKart;
      window.oyuncuKart = oyuncuKart = async function (kad) {
        var r = await asilKart.apply(this, arguments);
        try {
          if (S.yok) return r;
          var md = document.querySelector('#modal .modal'), ko = md && md.querySelector('#ko');
          if (ko && !md.querySelector('#rvKo')) {
            var b = document.createElement('button'); b.className = 'btn altin'; b.id = 'rvKo'; b.type = 'button'; b.textContent = 'Randevu / görüşme iste';
            ko.insertAdjacentElement('afterend', b);
            b.onclick = function () { window.randevuIste(kad); };
          }
        } catch (_) {}
        return r;
      };
    }
  } catch (_) {}
})();
