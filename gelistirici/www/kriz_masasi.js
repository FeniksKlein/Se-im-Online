/* =====================================================================
   22.12.2026 · CUMHURBAŞKANLIĞI KRİZ MASASI
   Arka uç: sql/zz_20261222_kriz_masasi.sql (kriz_masasi_*, kriz_karar_*; oda = görüşme odası altyapısı, kanal gr:<id>).
   İstek (Ercan): "Cumhurbaşkanına istediği makamlarla (bakanlar, valiler, belediye başkanları vs.) kriz masası kurma
   dinamiği getir. Belirlediği saate acil toplantı kararı alınıp belirlediği süre kadar anlık sohbet açılsın. Çağrılan
   makamdaki kişilere 'Cumhurbaşkanı kriz masasına çağırdı' diye bildirim gitsin, nerede olduğu tarif edilsin. Devlet
   menüsünde Kriz Masası ekranı olsun; Katıl'a tıkladığında orada belirlenen süre kadar sohbet yapılıp kararlar alınabilsin."
   - krizMasasiAc(): Devlet › Kriz Masası. Cumhurbaşkanı toplar; çağrılanlar "Katıl" ile toplantı odasına girer.
   - Toplantı odası sohbet ekranıdır (sohbetEkrani('gr:<id>')); üstüne süre sayacı ve karar düğmeleri eklenir.
   - Kararları Cumhurbaşkanı toplantı sürerken yazar; katılan makamlar imzalar ya da şerh düşer.
   - Gündem kartı: gorev_anket.js'in özetinden (kurum_anket_ozet → kriz) beslenir; ayrı sunucu çağrısı yapmaz.
   Sunucu yoksa giriş görünmez. Oyuncuya giden hiçbir metinde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_KRIZ_MASASI) return;

  var S = { yok: false, merkez: null, detay: null, detayId: 0, oda: null, kur: null, sayac: 0 };

  /* ---------------------------------------------------------------- yardımcılar */
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (e) { return m; } }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function ms(t) { return t ? new Date(t).getTime() : 0; }
  function iki(n) { return (n < 10 ? '0' : '') + n; }
  function ts(t) { try { return tarihSaat(t); } catch (e) { return new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } }
  function st(t) { try { return saatYaz(t); } catch (e) { return new Date(t).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }); } }
  function kisaKalan(m) { if (m <= 0) return '00:00'; var s = Math.floor(m / 1000), sa = Math.floor(s / 3600), d = Math.floor(s % 3600 / 60); return (sa > 0 ? sa + ':' + iki(d) : iki(d)) + ':' + iki(s % 60); }
  function uzunKalan(m) {
    if (m <= 0) return 'şimdi'; var d = Math.floor(m / 60000);
    if (d < 60) return d < 1 ? '1 dakikadan az' : d + ' dakika'; var sa = Math.floor(d / 60);
    if (sa < 24) return sa + ' saat' + (d % 60 ? ' ' + (d % 60) + ' dk' : ''); return Math.floor(sa / 24) + ' gün ' + (sa % 24) + ' saat';
  }
  function ekranNo() { try { return D._ekranNo; } catch (e) { return 0; } }
  function modalGovde(m) { return m && m.querySelector('.modal'); }
  function yokMu(err) { return /kriz_masasi|could not find|404|schema cache/i.test(String(err && err.message)); }
  function sv(p) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + p + '</svg>'; }
  var IK = { kriz: sv('<path d="M12 3 2 20h20z"/><path d="M12 10v4M12 17h.01"/>'), ok: sv('<path d="M9 6l6 6-6 6"/>') };
  var GRUP = { cby: 'Cumhurbaşkanı Yardımcıları', bakan: 'Bakanlar', tbmm: 'TBMM Başkanı', vali: 'Valiler', bel: 'Belediye Başkanları', elci: 'Büyükelçiler' };
  var GRUP_SIRA = ['cby', 'bakan', 'tbmm', 'vali', 'bel', 'elci'];

  function stil() {
    if (document.getElementById('kmStil')) return;
    var s = document.createElement('style'); s.id = 'kmStil';
    s.textContent = [
      '.km-hero{position:relative;overflow:hidden;border-radius:20px;padding:18px 16px 16px;margin-bottom:12px;color:#fff;background:radial-gradient(120% 100% at 100% 0%,rgba(232,40,60,.34),transparent 60%),linear-gradient(140deg,#3a1420 0%,#2a1638 55%,#16224a 100%);border:1px solid rgba(255,120,130,.32)}',
      '.km-hero small.km-ust{display:block;font-size:12.5px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;opacity:.82;margin-bottom:4px}',
      '.km-hero h2{font-size:21px;line-height:1.2;margin:0 0 6px;font-weight:850;overflow-wrap:anywhere}.km-hero p{font-size:14.5px;line-height:1.5;margin:0;opacity:.93}',
      '.km-b{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;box-sizing:border-box;min-height:48px;padding:11px 14px;border-radius:13px;border:0;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;cursor:pointer;background:#e8283c;color:#fff;text-align:center;overflow-wrap:anywhere}',
      '.km-b:disabled{opacity:.5;cursor:default}.km-b.iki{background:transparent;border:1px solid var(--line2,rgba(255,255,255,.2));color:var(--txt,#fff)}.km-b.yesil{background:#2fae7b}.km-b.altin{background:linear-gradient(135deg,#f1c35b,#d79a2a);color:#2a1a02}.km-b.kc{min-height:44px;font-size:14.5px}',
      '.km-hero .km-b{margin-top:14px}.km-not{font-size:13.5px;line-height:1.45;opacity:.85;margin-top:8px}',
      '.km-bas{display:flex;align-items:baseline;justify-content:space-between;gap:8px;margin:18px 2px 8px}.km-bas h3{margin:0;font-size:12.5px;font-weight:800;letter-spacing:.09em;text-transform:uppercase;color:var(--mut,#9aa6cc)}.km-bas small{font-size:13px;color:var(--mut,#9aa6cc)}',
      '.km-k{border-radius:16px;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));padding:13px 13px 12px;margin-bottom:10px}',
      '.km-k.canli{border-color:rgba(232,40,60,.6);box-shadow:0 0 0 1px rgba(232,40,60,.25) inset}.km-k.planli{border-color:rgba(241,195,91,.45)}',
      '.km-ku{display:flex;align-items:center;gap:7px;flex-wrap:wrap}.km-zmn{margin-left:auto;font-size:13px;color:var(--mut,#9aa6cc);font-weight:700}',
      '.km-rz{display:inline-flex;align-items:center;gap:5px;font-size:12px;font-weight:850;letter-spacing:.04em;padding:4px 9px;border-radius:999px;background:rgba(255,255,255,.1);color:var(--txt2,#cfd6ee);white-space:nowrap}',
      '.km-rz.canli{background:#e8283c;color:#fff}.km-rz.canli i{width:7px;height:7px;border-radius:50%;background:#fff;animation:kmYan 1.1s infinite}.km-rz.sari{background:rgba(241,195,91,.2);color:#f3d48a}.km-rz.yesil{background:rgba(47,174,123,.22);color:#7fe0b6}.km-rz.kirmizi{background:rgba(232,40,60,.2);color:#ff9aa5}',
      '@keyframes kmYan{0%,100%{opacity:1}50%{opacity:.25}}@media (prefers-reduced-motion:reduce){.km-rz.canli i,.km-oda-ust b i{animation:none}}',
      '.km-konu{font-size:17px;font-weight:850;line-height:1.3;margin:9px 0 0;overflow-wrap:anywhere}.km-alt{font-size:14px;line-height:1.5;color:var(--txt2,#cfd6ee);margin-top:6px;overflow-wrap:anywhere}',
      '.km-say{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px;margin-top:10px}.km-say div{background:var(--panel2,rgba(255,255,255,.05));border-radius:11px;padding:8px 4px;text-align:center;min-width:0}',
      '.km-say b{display:block;font-size:18px;font-weight:850;line-height:1.1;font-variant-numeric:tabular-nums}.km-say small{display:block;font-size:12px;line-height:1.2;color:var(--mut,#9aa6cc);margin-top:3px;overflow-wrap:anywhere}',
      '.km-ey{display:flex;flex-direction:column;gap:7px;margin-top:11px}.km-ey2{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:7px}@media (max-width:339px){.km-ey2{grid-template-columns:1fr}}',
      '.km-karar{border-radius:14px;background:var(--panel2,rgba(255,255,255,.05));border:1px solid var(--line2,rgba(255,255,255,.1));padding:11px 12px;margin-bottom:8px}',
      '.km-karar b.km-no{display:inline-block;font-size:12px;font-weight:850;letter-spacing:.06em;color:var(--gold2,#e8cf8f)}.km-karar p{margin:4px 0 0;font-size:15px;line-height:1.5;overflow-wrap:anywhere}',
      '.km-karar .km-im{font-size:13px;color:var(--mut,#9aa6cc);margin-top:7px}.km-karar .km-ey2{margin-top:9px}',
      '.km-kisi{display:flex;align-items:center;gap:9px;padding:9px 2px;border-bottom:1px solid var(--line2,rgba(255,255,255,.08))}.km-kisi:last-child{border-bottom:0}',
      '.km-kisi>span:first-child{flex:1;min-width:0}.km-kisi b{display:block;font-size:14.5px;line-height:1.3;overflow-wrap:anywhere}.km-kisi small{display:block;font-size:13px;line-height:1.35;color:var(--mut,#9aa6cc);overflow-wrap:anywhere}',
      '.km-form label{display:block;font-size:13.5px;font-weight:800;color:var(--txt2,#cfd6ee);margin:14px 0 6px}',
      '.km-form input[type=text],.km-form textarea,.km-form input[type=datetime-local],.km-form input[type=search]{width:100%;box-sizing:border-box;min-height:48px;padding:11px 12px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.18));background:var(--panel2,rgba(255,255,255,.05));color:var(--txt,#fff);font:inherit;font-size:16px}',
      '.km-form textarea{min-height:84px;resize:vertical;line-height:1.45}',
      '.km-cip{display:flex;gap:7px;flex-wrap:wrap}.km-cip button{min-height:44px;padding:0 13px;border-radius:999px;border:1px solid var(--line2,rgba(255,255,255,.16));background:transparent;color:var(--txt2,#cfd6ee);font:inherit;font-size:14.5px;font-weight:800;cursor:pointer}',
      '.km-cip button.aktif{background:#e8283c;border-color:#e8283c;color:#fff}',
      '.km-grup{border-radius:14px;border:1px solid var(--line2,rgba(255,255,255,.12));background:var(--panel,#151b3a);margin-bottom:8px;overflow:hidden}',
      '.km-grup-u{display:flex;align-items:center;gap:8px;padding:8px 10px 8px 12px}.km-grup-u>span{flex:1;min-width:0}.km-grup-u b{display:block;font-size:15px;line-height:1.3}.km-grup-u small{display:block;font-size:13px;color:var(--mut,#9aa6cc)}',
      '.km-grup-u button{flex:none;min-height:44px;padding:0 12px;border-radius:11px;border:1px solid var(--line2,rgba(255,255,255,.18));background:transparent;color:var(--txt,#fff);font:inherit;font-size:14px;font-weight:800;cursor:pointer}',
      '.km-grup-u button.dolu{background:#2fae7b;border-color:#2fae7b;color:#04241a}',
      '.km-grup-l{border-top:1px solid var(--line2,rgba(255,255,255,.1));padding:2px 12px 6px;max-height:320px;overflow-y:auto}',
      '.km-form label.km-sec{display:flex;align-items:center;gap:10px;min-height:48px;margin:0;padding:5px 0;border-bottom:1px solid var(--line2,rgba(255,255,255,.07));cursor:pointer;font-weight:400;color:var(--txt,#fff)}.km-form label.km-sec:last-child{border-bottom:0}',
      '.km-sec input{flex:none;width:22px;height:22px;accent-color:#e8283c}.km-sec span{flex:1;min-width:0}.km-sec b{display:block;font-size:14.5px;line-height:1.3;overflow-wrap:anywhere}.km-sec small{display:block;font-size:13px;color:var(--mut,#9aa6cc);overflow-wrap:anywhere}',
      '.km-form label.km-onay{display:flex;align-items:flex-start;gap:10px;margin:14px 0 0;font-size:14.5px;font-weight:400;line-height:1.45;color:var(--txt2,#cfd6ee);cursor:pointer}.km-onay input{flex:none;width:22px;height:22px;margin-top:1px;accent-color:#e8283c}',
      '.km-alt-cubuk{position:sticky;bottom:0;margin:14px -2px 0;padding:10px 2px calc(10px + env(safe-area-inset-bottom,0px));background:linear-gradient(180deg,transparent,var(--bg,#0b1026) 28%)}',
      '.km-oda{flex:none;padding:9px 12px 10px;background:linear-gradient(180deg,#3a1420,#22143a);border-bottom:1px solid rgba(255,120,130,.3);color:#fff}',
      '.km-oda.bitti{background:linear-gradient(180deg,#2a2f45,#1c2036);border-bottom-color:rgba(255,255,255,.12)}',
      '.km-oda-ust{display:flex;align-items:center;justify-content:space-between;gap:10px}.km-oda-ust b{font-size:14px;font-weight:800;display:flex;align-items:center;gap:7px;min-width:0}',
      '.km-oda-ust b i{width:8px;height:8px;border-radius:50%;background:#e8283c;flex:none;animation:kmYan 1.1s infinite}.km-oda.bekliyor .km-oda-ust b i{background:#f1c35b}.km-oda.bitti .km-oda-ust b i{background:#8f9bbd;animation:none}',
      '.km-oda-ust>span{font-size:15px;font-weight:850;font-variant-numeric:tabular-nums;white-space:nowrap}',
      '.km-oda-k{font-size:13px;line-height:1.35;opacity:.88;margin-top:4px;overflow-wrap:anywhere}',
      '.km-oda-dug{display:flex;gap:7px;margin-top:8px;flex-wrap:wrap}.km-oda-dug button{flex:1 1 auto;min-height:44px;padding:0 11px;border-radius:11px;border:1px solid rgba(255,255,255,.2);background:rgba(255,255,255,.08);color:#fff;font:inherit;font-size:14px;font-weight:800;cursor:pointer}',
      '.km-oda-dug button.ana{background:#e8283c;border-color:#e8283c}',
      '.km-g{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:60px;margin:4px 0 12px;padding:10px 12px;border-radius:18px;border:1px solid rgba(255,120,130,.45);background:linear-gradient(140deg,#3a1420,#22143a);color:#fff;font:inherit;text-align:left;cursor:pointer}',
      '.km-g .km-gi{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;background:rgba(232,40,60,.3);color:#ffc2c8}.km-g .km-gi svg{width:22px;height:22px}',
      '.km-g>span:nth-child(2){flex:1;min-width:0}.km-g b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.km-g small{display:block;font-size:13px;line-height:1.35;opacity:.85;overflow-wrap:anywhere}',
      '.km-g .km-go{flex:none;font-size:13px;font-weight:850;padding:7px 11px;border-radius:999px;background:#e8283c;white-space:nowrap}',
      '.km-bos{border-radius:16px;border:1px dashed var(--line2,rgba(255,255,255,.18));padding:18px 14px;text-align:center;color:var(--mut,#9aa6cc);font-size:14.5px;line-height:1.5}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- Gündem kartı (özet gorev_anket.js'ten gelir) */
  function gundemKart(k) {
    if (!k || !k.id || S.yok || k.mazeret) return '';
    stil();
    var t = an(), canli = t >= ms(k.bas) && t < ms(k.bit);
    if (t >= ms(k.bit)) return '';
    return '<button type="button" class="km-g" data-km-g="1"><span class="km-gi">' + IK.kriz + '</span><span><b>' +
      (canli ? 'Kriz Masası şu an toplantıda' : (k.cb_miyim ? 'Kriz Masan ' : 'Kriz Masası’na çağrıldın · ') + st(k.bas)) + '</b><small>“' + esc(k.konu) + '”</small></span><span class="km-go">' +
      (canli && !k.girdi ? 'Katıl' : 'Aç') + '</span></button>';
  }

  /* ================================================================ ANA EKRAN */
  function durumRozet(m) {
    if (m.durum === 'canli') return '<span class="km-rz canli"><i></i>TOPLANTIDA</span>';
    if (m.durum === 'planli') return '<span class="km-rz sari">Planlandı</span>';
    if (m.durum === 'iptal') return '<span class="km-rz">İptal edildi</span>';
    if (m.sonuc === 'gerceklesti') return '<span class="km-rz yesil">Toplandı</span>';
    if (m.sonuc === 'acan_gelmedi') return '<span class="km-rz kirmizi">Cumhurbaşkanı gelmedi</span>';
    return '<span class="km-rz kirmizi">Katılım olmadı</span>';
  }
  function kartHtml(m, kamu) {
    var t = an(), aktif = m.durum === 'canli' || m.durum === 'planli', ben = m.benim;
    var h = '<div class="km-k ' + m.durum + '" data-km-id="' + m.id + '"><div class="km-ku">' + durumRozet(m) +
      (m.kamu === false ? '<span class="km-rz">Kapalı oturum</span>' : '') +
      '<span class="km-zmn">' + ts(m.bas) + ' · ' + m.sure_dk + ' dk</span></div>' +
      '<div class="km-konu">' + esc(m.konu) + '</div>';
    if (m.gundem && !kamu) h += '<div class="km-alt">' + esc(m.gundem) + '</div>';
    if (kamu) h += '<div class="km-alt">Cumhurbaşkanı ' + esc((m.cb && m.cb.ad) || '') + ' başkanlığında · ' + m.giren + ' makam katıldı</div>';
    else if (ben) h += '<div class="km-alt">' + esc(ben.unvan) + ' sıfatınla çağrıldın' + (ben.yanit === 'gelecek' ? ' · <b style="color:#7fe0b6">Geleceğini bildirdin</b>' : ben.yanit === 'mazeret' ? ' · <b style="color:#f3d48a">Mazeret bildirdin</b>' : '') + '</div>';
    else if (m.cb_miyim) h += '<div class="km-alt">Bu toplantıyı sen topladın.</div>';
    if (m.durum === 'iptal' && m.iptal_neden) h += '<div class="km-alt">Gerekçe: ' + esc(m.iptal_neden) + '</div>';
    if (!kamu && m.durum !== 'iptal') {
      h += '<div class="km-say"><div><b>' + m.davetli + '</b><small>çağrılan</small></div>' +
        (aktif && m.durum === 'planli' ? '<div><b>' + m.gelecek + '</b><small>gelecek</small></div><div><b>' + m.mazeret + '</b><small>mazeret</small></div>'
          : '<div><b>' + m.giren + '</b><small>katılan</small></div><div><b>' + m.mazeret + '</b><small>mazeret</small></div>') +
        '<div><b>' + m.karar + '</b><small>karar</small></div></div>';
    }
    if (kamu) {
      h += (m.kararlar || []).map(function (k) { return '<div class="km-karar" style="margin:9px 0 0"><b class="km-no">KARAR ' + k.sira + '</b><p>' + esc(k.metin) + '</p></div>'; }).join('');
      return h + '<div class="km-ey"><button type="button" class="km-b iki kc" data-km-ey="detay">Kimler katıldı?</button></div></div>';
    }
    h += '<div class="km-ey">';
    if (m.durum === 'canli') h += '<div class="km-alt" style="margin-top:0">Bitmesine <b data-km-kalan="' + ms(m.bit) + '">' + kisaKalan(ms(m.bit) - t) + '</b></div>';
    else if (m.durum === 'planli') h += '<div class="km-alt" style="margin-top:0">Başlamasına <b data-km-uzun="' + ms(m.bas) + '">' + uzunKalan(ms(m.bas) - t) + '</b>' + (m.girebilir ? '' : ' · oda ' + ((S.merkez && S.merkez.ayar && S.merkez.ayar.erken_giris_dk) || 5) + ' dakika kala açılır') + '</div>';
    if (aktif && m.girebilir) h += '<button type="button" class="km-b" data-km-ey="gir">' + (m.durum === 'canli' ? 'Katıl' : 'Katıl (oda açık, toplantı birazdan)') + '</button>';
    if (m.durum === 'planli' && ben && !ben.girdi) {
      h += '<div class="km-ey2"><button type="button" class="km-b ' + (ben.yanit === 'gelecek' ? 'yesil' : 'iki') + ' kc" data-km-ey="gelecek">' + (ben.yanit === 'gelecek' ? '✓ Geleceğim' : 'Geleceğim') + '</button>' +
        '<button type="button" class="km-b iki kc" data-km-ey="mazeret">' + (ben.yanit === 'mazeret' ? '✓ Mazeretliyim' : 'Mazeret bildir') + '</button></div>';
    }
    if (m.durum === 'bitti' && m.girebilir && m.sonuc !== 'kimse_gelmedi') h += '<button type="button" class="km-b iki kc" data-km-ey="gir">Toplantı odasını oku</button>';
    h += '<button type="button" class="km-b iki kc" data-km-ey="detay">' + (m.karar > 0 ? 'Kararlar ve katılanlar' : 'Ayrıntı ve çağrılanlar') + '</button>';
    if (m.durum === 'planli' && m.cb_miyim) h += '<button type="button" class="km-b iki kc" data-km-ey="iptal" style="color:#ff9aa5">Toplantıyı iptal et</button>';
    return h + '</div></div>';
  }
  function anaHtml(v) {
    var ms0 = v.masalar || [], aktif = ms0.filter(function (m) { return m.durum === 'canli' || m.durum === 'planli'; }), gecmis = ms0.filter(function (m) { return m.durum !== 'canli' && m.durum !== 'planli'; });
    var cbAd = v.cb ? v.cb.ad : null;
    var h = '<div class="km-hero"><small class="km-ust">Cumhurbaşkanlığı</small><h2>Kriz Masası</h2><p>' +
      (v.cb_miyim ? 'Acil bir durumda istediğin makamları — bakanları, valileri, belediye başkanlarını — belirlediğin saatte toplantıya çağır. Toplantı odası belirlediğin süre kadar açık kalır; orada konuşur, kararları yazarsın.'
        : 'Cumhurbaşkanı acil durumlarda makam sahiplerini buraya toplantıya çağırır. ' + (v.cagrilabilir_miyim ? 'Makamın gereği sen de çağrılabilirsin: çağrıldığında bildirim gelir, toplantı bu ekranda görünür ve “Katıl” düğmesiyle odaya girersin.' : 'Toplantıya yalnız çağrılan makamlar girer; kamuoyuna duyurulan kararları herkes buradan okur.')) + '</p>';
    if (v.cb_miyim) {
      var engel = !v.acik ? 'Kriz Masası şu an kapalı.' : aktif.some(function (m) { return m.cb_miyim; }) ? 'Planlı ya da süren bir toplantın var; yenisini o bitince kurabilirsin.' : v.bugun_kalan < 1 ? 'Bugünkü toplantı hakkın doldu (günde ' + v.ayar.gunluk + ').' : '';
      h += '<button type="button" class="km-b altin" id="kmKur"' + (engel ? ' disabled' : '') + '>Kriz Masası’nı topla</button><div class="km-not">' + (engel || 'Bugün ' + v.bugun_kalan + ' toplantı hakkın var.') + '</div>';
    } else if (!cbAd) h += '<div class="km-not">Şu an görevde bir Cumhurbaşkanı yok.</div>';
    h += '</div>';
    if (aktif.length) h += '<div class="km-bas"><h3>Toplantı</h3></div>' + aktif.map(function (m) { return kartHtml(m); }).join('');
    else if (!v.cb_miyim) h += '<div class="km-bos">Şu an çağrıldığın bir Kriz Masası yok.<br>Çağrılırsan bildirim gelir ve toplantı burada görünür.</div>';
    if (gecmis.length) h += '<div class="km-bas"><h3>Geçmiş toplantıların</h3><small>son 14 gün</small></div>' + gecmis.map(function (m) { return kartHtml(m); }).join('');
    if ((v.kamu || []).length) h += '<div class="km-bas"><h3>Kamuoyuna duyurulan kararlar</h3><small>son 30 gün</small></div>' + v.kamu.map(function (m) { return kartHtml(m, true); }).join('');
    return h;
  }
  function krizMasasiEkrani() {
    stil();
    if (typeof iskelet === 'function') iskelet('Kriz Masası', '<div id="kmAna"><div class="km-bos">Yükleniyor…</div></div>', { geri: true });
    return rpc('kriz_masasi_merkez').then(function (v) {
      S.merkez = v || {};
      var k = document.getElementById('kmAna'); if (!k) return;
      k.innerHTML = anaHtml(S.merkez); sayacBaslat();
    }, function (err) {
      if (yokMu(err)) S.yok = true;
      var k = document.getElementById('kmAna'); if (k) k.innerHTML = '<div class="km-bos">' + esc(hataYaz(err)) + '</div>';
    });
  }
  function krizMasasiAc() { if (typeof ekranAc === 'function') ekranAc(krizMasasiEkrani); }
  function anaYenile() { if (document.getElementById('kmAna')) return krizMasasiEkrani(); return Promise.resolve(); }
  function masaBul(id) { var l = (S.merkez && (S.merkez.masalar || []).concat(S.merkez.kamu || [])) || []; for (var i = 0; i < l.length; i++) if (l[i].id === id) return l[i]; return null; }

  /* ---------------------------------------------------------------- sayaç (kartlar + oda şeridi) */
  function sayacBaslat() {
    if (S.sayac) return;
    S.sayac = setInterval(function () {
      var t = an(), var_ = false;
      document.querySelectorAll('[data-km-kalan]').forEach(function (e) { var_ = true; var b = +e.getAttribute('data-km-kalan'); e.textContent = kisaKalan(b - t); if (b - t <= 0 && !e.getAttribute('data-bitti')) { e.setAttribute('data-bitti', '1'); setTimeout(anaYenile, 2500); } });
      document.querySelectorAll('[data-km-uzun]').forEach(function (e) { var_ = true; var b = +e.getAttribute('data-km-uzun'); e.textContent = uzunKalan(b - t); if (b - t <= 0 && !e.getAttribute('data-bitti')) { e.setAttribute('data-bitti', '1'); setTimeout(anaYenile, 1500); } });
      if (S.oda) { var_ = true; odaSaniye(t); }
      if (!var_) { clearInterval(S.sayac); S.sayac = 0; }
    }, 1000);
  }

  /* ================================================================ TOPLANTI KUR (Cumhurbaşkanı) */
  var ZAMAN = [['acil', 'Hemen'], ['15', '15 dk sonra'], ['30', '30 dk sonra'], ['60', '1 saat sonra'], ['ozel', 'Saat seç']];
  var SURE = [15, 30, 45, 60, 90];
  function kurAc() {
    S.kur = { zaman: 'acil', sure: 30, sec: {}, acik: {}, kisiler: null, kamu: true, ara: '' };
    if (typeof ekranAc === 'function') ekranAc(kurEkrani);
  }
  function kurEkrani() {
    stil();
    var K = S.kur || (S.kur = { zaman: 'acil', sure: 30, sec: {}, acik: {}, kisiler: null, kamu: true, ara: '' });
    iskelet('Kriz Masası’nı topla', '<div class="km-form" id="kmForm">' +
      '<label for="kmKonu">Toplantının konusu</label><input type="text" id="kmKonu" maxlength="120" placeholder="Örn. Deprem sonrası acil durum" value="' + esc(K.konu || '') + '">' +
      '<label for="kmGundem">Gündem notu (isteğe bağlı)</label><textarea id="kmGundem" maxlength="500" placeholder="Çağrılanlar ne hazırlayıp gelsin?">' + esc(K.gundem || '') + '</textarea>' +
      '<label>Ne zaman?</label><div class="km-cip" id="kmZaman">' + ZAMAN.map(function (z) { return '<button type="button" data-z="' + z[0] + '" class="' + (K.zaman === z[0] ? 'aktif' : '') + '">' + z[1] + '</button>'; }).join('') + '</div>' +
      '<div id="kmOzel" style="margin-top:8px;' + (K.zaman === 'ozel' ? '' : 'display:none') + '"><input type="datetime-local" id="kmSaat" value="' + esc(K.saat || '') + '"></div>' +
      '<div class="km-not" id="kmZamanNot" style="color:var(--mut,#9aa6cc)"></div>' +
      '<label>Oda ne kadar açık kalsın?</label><div class="km-cip" id="kmSure">' + SURE.map(function (d) { return '<button type="button" data-s="' + d + '" class="' + (K.sure === d ? 'aktif' : '') + '">' + d + ' dk</button>'; }).join('') + '</div>' +
      '<label>Kimleri çağırıyorsun?</label><input type="search" id="kmAra" placeholder="İsim, makam ya da il ara" value="' + esc(K.ara || '') + '" style="margin-bottom:8px">' +
      '<div id="kmKisiler"><div class="km-bos">Makamlar yükleniyor…</div></div>' +
      '<label class="km-onay"><input type="checkbox" id="kmKamu"' + (K.kamu ? ' checked' : '') + '><span>Toplantı ve alınan kararlar kamuoyuna duyurulsun. (İşareti kaldırırsan kapalı oturum olur; kararları yalnız çağrılanlar görür.)</span></label>' +
      '<div class="km-alt-cubuk"><button type="button" class="km-b" id="kmGonder">Çağrıyı gönder</button></div></div>', { geri: true });
    zamanNot();
    var al = K.kisiler ? Promise.resolve({ kisiler: K.kisiler }) : rpc('kriz_masasi_adaylar');
    return al.then(function (v) { K.kisiler = (v && v.kisiler) || []; kisilerCiz(); gonderYaz(); },
      function (err) { var k = document.getElementById('kmKisiler'); if (k) k.innerHTML = '<div class="km-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function yuvarla5(t) { var b = 300000; return Math.ceil(t / b) * b; }
  function kurBas() {
    var K = S.kur; if (!K || K.zaman === 'acil') return null;
    if (K.zaman === 'ozel') { var e = document.getElementById('kmSaat'), d = e && e.value ? new Date(e.value) : null; return d && !isNaN(d.getTime()) ? d : false; }
    return new Date(yuvarla5(an() + (+K.zaman) * 60000));
  }
  function zamanNot() {
    var e = document.getElementById('kmZamanNot'), K = S.kur; if (!e || !K) return;
    var erken = (S.merkez && S.merkez.ayar && S.merkez.ayar.en_erken_dk) || 5, b = kurBas();
    e.textContent = K.zaman === 'acil' ? 'Toplantı ' + erken + '–' + (erken + 5) + ' dakika içinde başlar; çağrılanlara hemen bildirim gider.'
      : b === false ? 'Gün ve saati seç.' : b ? 'Toplantı ' + ts(b) + ' saatinde başlar.' : '';
  }
  function gruplu() {
    var K = S.kur, ara = (K.ara || '').toLocaleLowerCase('tr'), g = {};
    (K.kisiler || []).forEach(function (k) {
      if (ara && (k.ad + ' ' + k.kad + ' ' + k.unvan + ' ' + (k.il || '')).toLocaleLowerCase('tr').indexOf(ara) < 0) return;
      (g[k.grup] = g[k.grup] || []).push(k);
    });
    return g;
  }
  function kisilerCiz() {
    var K = S.kur, k = document.getElementById('kmKisiler'); if (!k || !K) return;
    var g = gruplu(), ara = !!(K.ara || '').trim(), h = '';
    GRUP_SIRA.forEach(function (kod) {
      var l = g[kod]; if (!l || !l.length) return;
      var secili = l.filter(function (x) { return K.sec[x.kad]; }).length, acik = ara || K.acik[kod] || l.length <= 3;
      h += '<div class="km-grup" data-km-grup="' + kod + '"><div class="km-grup-u"><span data-km-ac="' + kod + '" style="cursor:pointer"><b>' + GRUP[kod] + '</b><small>' + secili + ' / ' + l.length + ' seçili' + (l.length > 3 && !ara ? ' · ' + (acik ? 'gizle' : 'tek tek seç') : '') + '</small></span>' +
        '<button type="button" data-km-hepsi="' + kod + '" class="' + (secili === l.length ? 'dolu' : '') + '">' + (secili === l.length ? '✓ Hepsi' : 'Hepsini çağır') + '</button></div>';
      if (acik) h += '<div class="km-grup-l">' + l.map(function (x) {
        return '<label class="km-sec"><input type="checkbox" data-km-kad="' + esc(x.kad) + '"' + (K.sec[x.kad] ? ' checked' : '') + '><span><b>' + esc(x.unvan) + '</b><small>' + esc(x.ad) + (x.parti ? ' · ' + esc(x.parti) : '') + (x.aktif ? '' : ' · bugün girmedi') + '</small></span></label>';
      }).join('') + '</div>';
      h += '</div>';
    });
    k.innerHTML = h || '<div class="km-bos">' + (ara ? 'Aramana uyan makam yok.' : 'Çağrılabilecek makam sahibi yok.') + '</div>';
  }
  function secSay() { var K = S.kur, n = 0; if (K) for (var a in K.sec) if (K.sec[a]) n++; return n; }
  function gonderYaz() { var b = document.getElementById('kmGonder'), n = secSay(); if (b) b.textContent = n ? n + ' makamı toplantıya çağır' : 'Çağrıyı gönder'; }
  function kurGonder(b) {
    var K = S.kur; if (!K) return;
    var konu = (document.getElementById('kmKonu').value || '').trim(), gundem = (document.getElementById('kmGundem').value || '').trim(), n = secSay();
    if (konu.length < 10) return tst('Konu en az 10 karakter olmalı.', true);
    if (!n) return tst('En az bir makam çağırmalısın.', true);
    var bas = kurBas(); if (bas === false) return tst('Toplantının gün ve saatini seç.', true);
    var kap = (S.merkez && S.merkez.ayar && S.merkez.ayar.kapasite) || 200; if (n > kap) return tst('Bir toplantıya en çok ' + kap + ' makam çağrılabilir.', true);
    var kisiler = []; for (var a in K.sec) if (K.sec[a]) kisiler.push(a);
    var kamu = !!document.getElementById('kmKamu').checked;
    var metin = '“' + konu + '” konusuyla ' + n + ' makam ' + (bas ? ts(bas) + ' saatindeki' : 'birkaç dakika içinde başlayacak') + ' toplantıya çağrılacak. Oda ' + K.sure + ' dakika açık kalır. Hepsine şimdi bildirim gider.';
    Promise.resolve(typeof onayla === 'function' ? onayla('Kriz Masası toplansın mı?', metin, 'Çağır', false) : true).then(function (ok) {
      if (!ok) return;
      b.disabled = true;
      return rpc('kriz_masasi_kur', { p_konu: konu, p_gundem: gundem || null, p_bas: bas ? bas.toISOString() : null, p_sure: K.sure, p_kisiler: kisiler, p_kamu: kamu }).then(function (r) {
        tst(r.davetli + ' makam çağrıldı. Toplantı ' + st(r.bas) + '’de.'); S.kur = null; ozetTazele();
        if (typeof geriGit === 'function') { try { geriGit(); return; } catch (e) {} }
        krizMasasiAc();
      }, function (err) { b.disabled = false; tst(hataYaz(err), true); });
    });
  }

  /* ================================================================ AYRINTI */
  function detayAc(id) { S.detayId = id; if (typeof ekranAc === 'function') ekranAc(detayEkrani); }
  function yanitYaz(k) { return k.girdi ? '<span class="km-rz yesil">' + (k.soz ? 'Katıldı' : 'Odaya girdi') + '</span>' : k.yanit === 'gelecek' ? '<span class="km-rz sari">Gelecek</span>' : k.yanit === 'mazeret' ? '<span class="km-rz">Mazeretli</span>' : '<span class="km-rz">Yanıt yok</span>'; }
  function kararHtml(k, d) {
    var yap = d.yapabilirim || {};
    return '<div class="km-karar" data-km-karar="' + k.id + '"><b class="km-no">KARAR ' + k.sira + '</b><p>' + esc(k.metin) + '</p>' +
      '<div class="km-im">' + k.imza + ' imza' + (k.serh ? ' · ' + k.serh + ' şerh' : '') + (k.benim ? ' · sen: <b style="color:var(--txt,#fff)">' + (k.benim === 'imza' ? 'imzaladın' : 'şerh düştün') + '</b>' : '') + '</div>' +
      (yap.tutum ? '<div class="km-ey2"><button type="button" class="km-b ' + (k.benim === 'imza' ? 'yesil' : 'iki') + ' kc" data-km-tutum="imza">' + (k.benim === 'imza' ? '✓ İmzaladım' : 'İmzala') + '</button>' +
        '<button type="button" class="km-b iki kc" data-km-tutum="serh"' + (k.benim === 'serh' ? ' style="border-color:#f1c35b;color:#f3d48a"' : '') + '>' + (k.benim === 'serh' ? '✓ Şerh düştüm' : 'Şerh düş') + '</button></div>' : '') + '</div>';
  }
  function detayHtml(d) {
    var yap = d.yapabilirim || {}, t = an();
    var h = '<div class="km-k ' + d.durum + '" data-km-id="' + d.id + '"><div class="km-ku">' + durumRozet(d) + (d.kamu === false ? '<span class="km-rz">Kapalı oturum</span>' : '') + '<span class="km-zmn">' + ts(d.bas) + ' · ' + d.sure_dk + ' dk</span></div>' +
      '<div class="km-konu">' + esc(d.konu) + '</div>' + (d.gundem ? '<div class="km-alt">' + esc(d.gundem) + '</div>' : '') +
      '<div class="km-alt">Toplayan: Cumhurbaşkanı ' + esc((d.cb && d.cb.ad) || '') + (d.durum === 'bitti' ? (d.cb_girdi ? '' : ' · <b style="color:#ff9aa5">toplantıya gelmedi</b>') : '') + '</div>' +
      (d.durum === 'iptal' && d.iptal_neden ? '<div class="km-alt">İptal gerekçesi: ' + esc(d.iptal_neden) + '</div>' : '') +
      '<div class="km-say"><div><b>' + d.davetli + '</b><small>çağrılan</small></div><div><b>' + d.giren + '</b><small>katılan</small></div><div><b>' + d.mazeret + '</b><small>mazeret</small></div><div><b>' + d.karar + '</b><small>karar</small></div></div><div class="km-ey">';
    if (d.durum === 'canli') h += '<div class="km-alt" style="margin-top:0">Bitmesine <b data-km-kalan="' + ms(d.bit) + '">' + kisaKalan(ms(d.bit) - t) + '</b></div>';
    if ((d.durum === 'canli' || d.durum === 'planli') && d.girebilir) h += '<button type="button" class="km-b" data-km-ey="gir">Katıl</button>';
    if (d.durum === 'bitti' && d.girebilir && d.sonuc !== 'kimse_gelmedi') h += '<button type="button" class="km-b iki kc" data-km-ey="gir">Toplantı odasını oku</button>';
    if (yap.karar) h += '<button type="button" class="km-b altin kc" data-km-ey="karar">Karar yaz</button>';
    if (yap.uzat || yap.bitir) h += '<div class="km-ey2">' + (yap.uzat ? '<button type="button" class="km-b iki kc" data-km-ey="uzat">Süreyi uzat</button>' : '') + (yap.bitir ? '<button type="button" class="km-b iki kc" data-km-ey="bitir">Toplantıyı bitir</button>' : '') + '</div>';
    if (yap.iptal) h += '<button type="button" class="km-b iki kc" data-km-ey="iptal" style="color:#ff9aa5">Toplantıyı iptal et</button>';
    h += '</div></div>';
    h += '<div class="km-bas"><h3>Kararlar</h3>' + (yap.tutum && (d.kararlar || []).length ? '<small>imza için son: ' + ts(d.tutum_son) + '</small>' : '') + '</div>';
    h += (d.kararlar || []).length ? d.kararlar.map(function (k) { return kararHtml(k, d); }).join('')
      : '<div class="km-bos">' + (d.durum === 'bitti' ? 'Bu toplantıda karar alınmadı.' : d.durum === 'iptal' ? 'Toplantı yapılmadı.' : 'Henüz karar yok. Kararları Cumhurbaşkanı toplantı sürerken yazar; yazıldıkça burada ve toplantı odasında görünür.') + '</div>';
    var gr = {}; (d.katilimcilar || []).forEach(function (k) { (gr[k.grup] = gr[k.grup] || []).push(k); });
    h += '<div class="km-bas"><h3>Çağrılan makamlar</h3><small>' + (d.katilimcilar || []).length + '</small></div><div class="km-k" style="padding-top:4px;padding-bottom:4px">';
    GRUP_SIRA.forEach(function (kod) {
      (gr[kod] || []).forEach(function (k) {
        h += '<div class="km-kisi"><span><b>' + esc(k.unvan) + '</b><small>' + esc(k.ad) + (k.yanit === 'mazeret' && k.yanit_not ? ' · “' + esc(k.yanit_not) + '”' : '') + '</small></span>' + yanitYaz(k) + '</div>';
      });
    });
    return h + '</div>';
  }
  function detayEkrani() {
    stil();
    iskelet('Kriz Masası', '<div id="kmDetay"><div class="km-bos">Yükleniyor…</div></div>', { geri: true });
    return rpc('kriz_masasi_detay', { p_id: S.detayId }).then(function (d) {
      S.detay = d; var k = document.getElementById('kmDetay'); if (!k) return;
      k.innerHTML = detayHtml(d); sayacBaslat();
    }, function (err) { var k = document.getElementById('kmDetay'); if (k) k.innerHTML = '<div class="km-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function herYerYenile() {
    ozetTazele();
    if (document.getElementById('kmDetay')) return detayEkrani();
    if (document.getElementById('kmAna')) return krizMasasiEkrani();
    if (S.oda && document.getElementById('kmOda')) return odaBilgiTazele();
  }
  function ozetTazele() { try { if (window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.ozetAl) window.SO_GOREV_ANKET.ozetAl(true); } catch (e) {} }

  /* ---------------------------------------------------------------- işlemler */
  function yanitVer(id, yanit, b) {
    function gonder(not) {
      if (b) b.disabled = true;
      return rpc('kriz_masasi_yanit', { p_id: id, p_yanit: yanit, p_not: not || null }).then(function () {
        try { modalKapat(); } catch (e) {}
        tst(yanit === 'gelecek' ? 'Geleceğin Cumhurbaşkanı’na bildirildi.' : 'Mazeretin iletildi.'); herYerYenile();
      }, function (err) { if (b) b.disabled = false; tst(hataYaz(err), true); });
    }
    if (yanit === 'gelecek') return gonder();
    var m = modal('<h3>Mazeret bildir</h3><p style="font-size:14.5px;line-height:1.5">Toplantıya katılamayacağını Cumhurbaşkanı’na bildirirsin. İstersen kısa bir not ekle; notu toplantıya çağrılanlar görür.</p>' +
      '<div class="km-form"><textarea id="kmMazeret" maxlength="200" placeholder="Örn. Şehir dışındayım (isteğe bağlı)"></textarea></div>' +
      '<button type="button" class="km-b" id="kmMazeretGonder" style="margin-top:12px">Mazereti gönder</button>');
    var md = modalGovde(m) || document; stil();
    md.querySelector('#kmMazeretGonder').onclick = function () { b = this; gonder((md.querySelector('#kmMazeret').value || '').trim()); };
  }
  function kararYaz(id) {
    var m = modal('<h3>Karar yaz</h3><p style="font-size:14.5px;line-height:1.5">Karar toplantı odasına düşer, tutanağa geçer. Katılan makamlar imzalar ya da şerh düşer. Yazdıktan sonra değiştirilemez.</p>' +
      '<div class="km-form"><textarea id="kmKararM" maxlength="400" placeholder="Örn. Afet bölgesine 48 saat içinde ek çadır ve gıda sevk edilecek."></textarea></div>' +
      '<button type="button" class="km-b altin" id="kmKararG" style="margin-top:12px">Kararı tutanağa geçir</button>');
    var md = modalGovde(m) || document; stil();
    md.querySelector('#kmKararG').onclick = function () {
      var b = this, v = (md.querySelector('#kmKararM').value || '').trim();
      if (v.length < 10) return tst('Karar en az 10 karakter olmalı.', true);
      b.disabled = true;
      rpc('kriz_karar_yaz', { p_id: id, p_metin: v }).then(function (r) { try { modalKapat(); } catch (e) {} tst('Karar ' + r.sira + ' tutanağa geçti.'); herYerYenile(); },
        function (err) { b.disabled = false; tst(hataYaz(err), true); });
    };
  }
  function tutum(kararId, t, b) {
    var k = null; ((S.detay && S.detay.kararlar) || (S.oda && S.oda.kararlar) || []).forEach(function (x) { if (x.id === kararId) k = x; });
    var yeni = k && k.benim === t ? null : t;
    b.disabled = true;
    rpc('kriz_karar_tutum', { p_karar: kararId, p_tutum: yeni }).then(function () { tst(yeni === 'imza' ? 'Kararı imzaladın.' : yeni === 'serh' ? 'Karara şerh düştün.' : 'Geri alındı.'); try { modalKapat(); } catch (e) {} herYerYenile(); },
      function (err) { b.disabled = false; tst(hataYaz(err), true); });
  }
  function onayliIslem(baslik, metin, dugme, tehlike, fn, a, tamam) {
    Promise.resolve(typeof onayla === 'function' ? onayla(baslik, metin, dugme, tehlike) : true).then(function (ok) {
      if (!ok) return;
      rpc(fn, a).then(function () { tst(tamam); herYerYenile(); }, function (err) { tst(hataYaz(err), true); });
    });
  }
  function uzat(id) { var dk = (S.merkez && S.merkez.ayar && S.merkez.ayar.uzatma_dk) || 15; onayliIslem('Süre uzatılsın mı?', 'Toplantı odası ' + dk + ' dakika daha açık kalır. Bir toplantı yalnız bir kez uzatılır.', 'Uzat', false, 'kriz_masasi_uzat', { p_id: id }, 'Toplantı ' + dk + ' dakika uzatıldı.'); }
  function bitir(id) { onayliIslem('Toplantı bitirilsin mi?', 'Oda yazmaya kapanır, tutanak kesinleşir ve katılanlara bildirim gider. Geri alınamaz.', 'Bitir', true, 'kriz_masasi_bitir', { p_id: id }, 'Toplantı bitti.'); }
  function iptal(id) {
    var m = modal('<h3>Toplantıyı iptal et</h3><p style="font-size:14.5px;line-height:1.5">Çağrılan bütün makamlara “toplantı yapılmayacak” bildirimi gider. İptal edilen toplantı da günlük hakkından sayılır.</p>' +
      '<div class="km-form"><textarea id="kmIptalN" maxlength="200" placeholder="Gerekçe (isteğe bağlı)"></textarea></div>' +
      '<button type="button" class="km-b" id="kmIptalG" style="margin-top:12px">İptal et ve bildir</button>');
    var md = modalGovde(m) || document; stil();
    md.querySelector('#kmIptalG').onclick = function () {
      var b = this; b.disabled = true;
      rpc('kriz_masasi_iptal', { p_id: id, p_neden: (md.querySelector('#kmIptalN').value || '').trim() || null }).then(function () { try { modalKapat(); } catch (e) {} tst('Toplantı iptal edildi.'); herYerYenile(); },
        function (err) { b.disabled = false; tst(hataYaz(err), true); });
    };
  }

  /* ================================================================ TOPLANTI ODASI */
  function odaAc(id, b) {
    stil();
    if (typeof window.sohbetEkrani !== 'function') return tst('Sohbet ekranı açılamadı. Uygulamayı kapatıp yeniden aç.', true);
    if (b) b.disabled = true;
    return rpc('kriz_masasi_gir', { p_id: id }).then(function (r) {
      if (b) b.disabled = false;
      try { modalKapat(); } catch (e) {}
      S.oda = { id: id, bas: ms(r.bas), bit: ms(r.bit), konu: r.konu, cb: !!r.cb_miyim, kararlar: [], yap: {}, evre: null, no: 0, say: 0 };
      ozetTazele();
      ekranAc(function () { return odaCiz(id); });
    }, function (err) { if (b) b.disabled = false; tst(hataYaz(err), true); });
  }
  function odaCiz(id) {
    var o = S.oda; if (!o || o.id !== id) { S.oda = o = { id: id, bas: 0, bit: 0, konu: '', cb: false, kararlar: [], yap: {}, evre: null, no: 0, say: 0 }; }
    var p = window.sohbetEkrani('gr:' + id);
    o.no = ekranNo(); odaSerit();
    Promise.resolve(p).then(function () { o.no = ekranNo(); odaSerit(); odaYazi(); odaBilgiTazele(); sayacBaslat(); }, function () {});
    return p;
  }
  function odaEvre(t) { var o = S.oda; return !o.bit ? 'once' : t < o.bas ? 'once' : t < o.bit ? 'canli' : 'bitti'; }
  function odaSerit() {
    var o = S.oda, ust = document.querySelector('.shk-kanal .shk-ust'); if (!o || !ust) return;
    var e = document.getElementById('kmOda');
    if (!e) { e = document.createElement('div'); e.id = 'kmOda'; ust.insertAdjacentElement('afterend', e); }
    var t = an(), ev = odaEvre(t), cev = document.getElementById('shkCev');
    if (cev) cev.style.display = 'none';
    o.evre = ev;
    e.className = 'km-oda ' + (ev === 'once' ? 'bekliyor' : ev === 'bitti' ? 'bitti' : '');
    e.innerHTML = '<div class="km-oda-ust"><b><i></i><span>' + (ev === 'once' ? 'Toplantı ' + (o.bas ? st(o.bas) + '’de başlar' : 'birazdan başlar') : ev === 'canli' ? 'Kriz Masası toplantıda' : 'Toplantı bitti · oda salt okunur') + '</span></b><span id="kmOdaSure">' +
      (ev === 'once' ? kisaKalan(o.bas - t) : ev === 'canli' ? kisaKalan(o.bit - t) : st(o.bas) + '–' + st(o.bit)) + '</span></div>' +
      (o.konu ? '<div class="km-oda-k">' + esc(o.konu) + '</div>' : '') +
      '<div class="km-oda-dug">' + (o.yap.karar ? '<button type="button" class="ana" data-km-oda="karar">Karar yaz</button>' : '') +
      '<button type="button" data-km-oda="kararlar">Kararlar' + (o.kararlar.length ? ' (' + o.kararlar.length + ')' : '') + '</button>' +
      (o.yap.uzat ? '<button type="button" data-km-oda="uzat">Uzat</button>' : '') + (o.yap.bitir ? '<button type="button" data-km-oda="bitir">Bitir</button>' : '') +
      '<button type="button" data-km-oda="detay">Katılanlar</button></div>';
  }
  function odaYazi() {
    var o = S.oda, yb = document.getElementById('yazbar'); if (!o || !document.getElementById('kmOda')) return;
    var ta = document.getElementById('yaz'), ev = odaEvre(an());
    if (ta && ev === 'canli') { ta.placeholder = 'Toplantıya yaz'; ta.maxLength = 1500; }
    if (!yb || ta) return;
    yb.innerHTML = '<div class="shk-not"><span>' + (ev === 'once' ? 'Oda toplantı saatinde yazmaya açılır. Diğer makamları burada bekleyebilirsin.' : 'Toplantı bitti; oda yazmaya kapalı. Konuşulanlar 30 gün boyunca burada okunabilir.') + '</span></div>';
  }
  function odaBilgiTazele() {
    var o = S.oda; if (!o) return;
    return rpc('kriz_masasi_detay', { p_id: o.id }).then(function (d) {
      if (!S.oda || S.oda.id !== o.id) return;
      S.detay = d;
      o.bas = ms(d.bas); o.bit = d.durum === 'bitti' ? Math.min(ms(d.bit), an()) : ms(d.bit); o.konu = d.konu; o.kararlar = d.kararlar || []; o.yap = d.yapabilirim || {}; o.cb = !!d.cb_miyim;
      if (document.getElementById('kmOda')) odaSerit();
    }, function () {});
  }
  function odaSaniye(t) {
    var o = S.oda; if (!o) return;
    var e = document.getElementById('kmOda');
    if (!e) { if (o.no !== ekranNo()) S.oda = null; return; }
    var ev = odaEvre(t), sure = document.getElementById('kmOdaSure');
    if (ev !== o.evre) {
      var onceki = o.evre; o.evre = ev;
      if (onceki === 'once' && ev === 'canli') { try { yenidenCiz(); } catch (er) { odaSerit(); } return; }
      odaSerit();
      if (ev === 'bitti') { var yb = document.getElementById('yazbar'); if (yb) yb.innerHTML = '<div class="shk-not"><span>Süre doldu; oda yazmaya kapandı. Kararlar ve tutanak Devlet › Kriz Masası ekranında.</span></div>'; odaBilgiTazele(); ozetTazele(); }
      return;
    }
    if (sure) sure.textContent = ev === 'once' ? kisaKalan(o.bas - t) : ev === 'canli' ? kisaKalan(o.bit - t) : st(o.bas) + '–' + st(o.bit);
    if (++o.say % 30 === 0 && ev !== 'bitti') odaBilgiTazele();
  }
  function odaKararlar() {
    var o = S.oda; if (!o) return;
    Promise.resolve(odaBilgiTazele()).then(function () {
      var d = S.detay || { kararlar: [], yapabilirim: {} };
      modal('<h3>Toplantı kararları</h3>' + ((d.kararlar || []).length ? d.kararlar.map(function (k) { return kararHtml(k, d); }).join('')
        : '<div class="km-bos">Henüz karar yok. Kararları Cumhurbaşkanı toplantı sürerken yazar.</div>') +
        (d.yapabilirim && d.yapabilirim.karar ? '<button type="button" class="km-b altin" data-km-oda="karar" style="margin-top:6px">Karar yaz</button>' : ''));
      stil();
    });
  }

  /* ---------------------------------------------------------------- tıklamalar */
  document.addEventListener('click', function (ev) {
    var h = ev.target && ev.target.closest; if (!h) return;
    var b;
    if ((b = ev.target.closest('[data-km-g]'))) { ev.preventDefault(); return krizMasasiAc(); }
    if ((b = ev.target.closest('#kmKur'))) { ev.preventDefault(); return kurAc(); }
    if ((b = ev.target.closest('#kmGonder'))) { ev.preventDefault(); return kurGonder(b); }
    if ((b = ev.target.closest('[data-km-oda]'))) {
      ev.preventDefault(); if (!S.oda) return; var ne = b.getAttribute('data-km-oda'), oid = S.oda.id;
      if (ne === 'karar') { try { modalKapat(); } catch (e) {} return kararYaz(oid); }
      if (ne === 'kararlar') return odaKararlar();
      if (ne === 'uzat') return uzat(oid);
      if (ne === 'bitir') return bitir(oid);
      return detayAc(oid);
    }
    if ((b = ev.target.closest('[data-km-tutum]'))) {
      ev.preventDefault(); var kk = b.closest('[data-km-karar]'); if (!kk) return;
      return tutum(+kk.getAttribute('data-km-karar'), b.getAttribute('data-km-tutum'), b);
    }
    if ((b = ev.target.closest('[data-km-ey]'))) {
      ev.preventDefault(); var k = b.closest('[data-km-id]'); if (!k) return;
      var id = +k.getAttribute('data-km-id'), ey = b.getAttribute('data-km-ey');
      if (ey === 'gir') return odaAc(id, b);
      if (ey === 'detay') return detayAc(id);
      if (ey === 'gelecek') return yanitVer(id, 'gelecek', b);
      if (ey === 'mazeret') return yanitVer(id, 'mazeret', b);
      if (ey === 'karar') return kararYaz(id);
      if (ey === 'uzat') return uzat(id);
      if (ey === 'bitir') return bitir(id);
      if (ey === 'iptal') return iptal(id);
      return;
    }
    var K = S.kur; if (!K || !document.getElementById('kmForm')) return;
    if ((b = ev.target.closest('#kmZaman [data-z]'))) {
      K.zaman = b.getAttribute('data-z');
      document.querySelectorAll('#kmZaman button').forEach(function (x) { x.classList.toggle('aktif', x === b); });
      var oz = document.getElementById('kmOzel'); if (oz) oz.style.display = K.zaman === 'ozel' ? '' : 'none';
      return zamanNot();
    }
    if ((b = ev.target.closest('#kmSure [data-s]'))) { K.sure = +b.getAttribute('data-s'); document.querySelectorAll('#kmSure button').forEach(function (x) { x.classList.toggle('aktif', x === b); }); return; }
    if ((b = ev.target.closest('[data-km-hepsi]'))) {
      var kod = b.getAttribute('data-km-hepsi'), l = gruplu()[kod] || [], hepsi = l.every(function (x) { return K.sec[x.kad]; });
      l.forEach(function (x) { K.sec[x.kad] = !hepsi; }); kisilerCiz(); return gonderYaz();
    }
    if ((b = ev.target.closest('[data-km-ac]'))) { var kd = b.getAttribute('data-km-ac'); K.acik[kd] = !K.acik[kd]; return kisilerCiz(); }
  });
  document.addEventListener('change', function (ev) {
    var K = S.kur, e = ev.target; if (!K || !e || !e.getAttribute) return;
    if (e.getAttribute('data-km-kad')) {
      K.sec[e.getAttribute('data-km-kad')] = !!e.checked; gonderYaz();
      var gk = e.closest('[data-km-grup]'); if (gk) { var kod = gk.getAttribute('data-km-grup'), l = gruplu()[kod] || [], n = l.filter(function (x) { return K.sec[x.kad]; }).length, sm = gk.querySelector('.km-grup-u small'), hb = gk.querySelector('[data-km-hepsi]');
        if (sm) sm.textContent = n + ' / ' + l.length + ' seçili' + (l.length > 3 && !(K.ara || '').trim() ? ' · gizle' : ''); if (hb) { hb.classList.toggle('dolu', n === l.length); hb.textContent = n === l.length ? '✓ Hepsi' : 'Hepsini çağır'; } }
      return;
    }
    if (e.id === 'kmSaat') { K.saat = e.value; return zamanNot(); }
    if (e.id === 'kmKamu') K.kamu = !!e.checked;
  });
  document.addEventListener('input', function (ev) {
    var K = S.kur, e = ev.target; if (!K || !e) return;
    if (e.id === 'kmAra') { K.ara = e.value; kisilerCiz(); }
    else if (e.id === 'kmKonu') K.konu = e.value; else if (e.id === 'kmGundem') K.gundem = e.value; else if (e.id === 'kmSaat') { K.saat = e.value; zamanNot(); }
  });

  window.krizMasasiAc = krizMasasiAc;
  window.krizMasasiEkrani = krizMasasiEkrani;
  window.krizMasasiOda = odaAc;
  window.SO_KRIZ_MASASI = {
    acik: function () { return !S.yok; },
    gundemKart: gundemKart,
    cagriVar: function () { try { var o = window.SO_GOREV_ANKET && window.SO_GOREV_ANKET.ozet && window.SO_GOREV_ANKET.ozet(); return !!(o && o.kriz && !o.kriz.mazeret); } catch (e) { return false; } }
  };
})();
