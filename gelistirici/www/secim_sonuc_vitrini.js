/* =====================================================================
   10.12.2026 · SEÇİM SONUÇLARI VİTRİNİ (Seçim sekmesi, "Bu bölümde ara" kutusunun hemen altı)
   İstek (Ercan): "Seçim sonuçlarını bulmak her zaman çok zor oluyor. Canlı açıklanırken 22–22.30 arası ve
   sonrasında da sonuçları görmek isteyen oyuncular için, ne seçimi olursa olsun 24 saat boyunca seçim
   sonuçları Seçim menüsünde arama banner'ının altında gözüksün. Yerel seçimlerde de canlı açıklama kademe
   kademe, yüzdesel ve Türkiye geneli, hem açıklanırken hem açıklandıktan sonra görünsün: partilerin oyları,
   oy oranları, vekil sayıları, belediye sayıları, CB adaylarının aldığı oylar."

   · Sunucu: public.secim_sonuc_vitrini() (sql/zz_20261210_secim_sonuc_vitrini.sql). Sandığı kapanmış ve
     resmî sonucu son 24 saatte açıklanmış bütün seçimler: genel seçim (partilerin oyu, oranı, sandalyesi),
     Cumhurbaşkanlığı 1. ve 2. tur (adayların oyu ve oranı), belediye (Türkiye geneli oy, oran, önde olunan /
     kazanılan belediye), belediye tekrar seçimleri (il il), MV ara seçimi, kurultay, ön seçimler.
   · Sayım sürerken rakamlar yalnız açılmış sandıklardan gelir (seçim gecesi yayınıyla aynı veri) ve ekran
     açıkken 15 sn'de bir kendiliğinden yenilenir. Sunucu yanıtı herkes için ortak önbellekte tutar.
   · Karta dokununca seçimin kendi ekranı açılır (sayım sürerken ve sonuçtan sonraki 3 saat canlı yayın,
     sonra ayrıntılı sonuç + "Seçim gecesini baştan izle").
   · Oyuncuya giden hiçbir metinde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_SECIM_SONUC_VITRINI_V1) return;
  window.SO_SECIM_SONUC_VITRINI_V1 = true;

  function esc(v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function sayi(n) { return Number(n || 0).toLocaleString('tr-TR'); }
  function yz(n, b) { return Number(n || 0).toLocaleString('tr-TR', { minimumFractionDigits: b == null ? 1 : b, maximumFractionDigits: b == null ? 1 : b }); }
  function ms(x) { var n = x ? new Date(x).getTime() : NaN; return isFinite(n) ? n : null; }
  function simdiMs() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } }
  function saat(t) { try { return typeof saatYaz === 'function' ? saatYaz(t) : new Date(t).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } }
  function gun(t) { try { return typeof tarih === 'function' ? tarih(t) : new Date(t).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }); } catch (_) { return ''; } }
  function renk(r) { return /^#[0-9a-f]{3,8}$/i.test(String(r || '')) ? r : '#8E97B5'; }
  function pay(a, b) { return b > 0 ? Math.max(0, Math.min(100, 100 * a / b)) : 0; }

  /* ---------------------------------------------------------------- stil (önek: ssv-) */
  function stil() {
    if (document.getElementById('ssv-stil')) return;
    var s = document.createElement('style'); s.id = 'ssv-stil';
    s.textContent = [
      '.ssv{margin:0 0 14px;font-variant-numeric:tabular-nums}.ssv:empty{display:none}',
      '.ssv-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:0 2px 8px}',
      '.ssv-bas h3{font-family:var(--disp);font-size:20px;font-weight:700;line-height:1.1;margin:0;white-space:nowrap}',
      '.ssv-bas span{font-size:12.5px;color:var(--mut);text-align:right}',
      '.ssv-kart{position:relative;background:radial-gradient(130% 120% at 100% 0%,rgba(229,138,58,.13),transparent 55%),var(--panel);border:1px solid var(--line2);border-radius:18px;padding:14px 14px 12px;margin:0 0 10px;overflow:hidden}',
      '.ssv-kart.canli{border-color:rgba(240,69,75,.55);box-shadow:0 0 0 1px rgba(240,69,75,.18),0 14px 30px -18px rgba(240,69,75,.7)}',
      '.ssv-ust{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-bottom:6px}',
      '.ssv-rozet{display:inline-flex;align-items:center;gap:6px;padding:4px 9px 3px;border-radius:6px;font-family:var(--disp);font-weight:700;font-size:13px;letter-spacing:.7px;line-height:1.1;background:var(--panel3);color:var(--txt)}',
      '.ssv-rozet.canli{background:var(--al);color:#fff}.ssv-rozet.canli::before{content:"";width:7px;height:7px;border-radius:50%;background:#fff;animation:ssvNabiz 1.4s ease-in-out infinite}',
      '.ssv-rozet.kesin{background:rgba(52,201,138,.16);color:var(--good)}.ssv-rozet.kesin::before{content:"✓"}',
      '.ssv-rozet.bekle{background:rgba(242,179,61,.16);color:var(--warn)}',
      '@keyframes ssvNabiz{0%,100%{opacity:1}50%{opacity:.3}}',
      '@media (prefers-reduced-motion:reduce){.ssv-rozet.canli::before{animation:none}}',
      '.ssv-zaman{font-size:12.5px;color:var(--mut)}',
      '.ssv-kart h4{font-family:var(--disp);font-size:21px;font-weight:700;line-height:1.15;margin:2px 0 0;color:var(--txt)}',
      '.ssv-alt{font-size:13.5px;color:var(--txt2);margin:3px 0 0;line-height:1.4}',
      '.ssv-sayim{margin:10px 0 2px;padding:10px 11px;border-radius:12px;background:rgba(10,16,38,.55);border:1px solid var(--line)}',
      '.ssv-sayim-ust{display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap;font-size:13.5px;color:var(--txt2)}',
      '.ssv-sayim-ust b{font-family:var(--disp);font-size:19px;color:var(--txt)}',
      '.ssv-ilerle{height:7px;border-radius:4px;background:rgba(164,184,255,.12);overflow:hidden;margin-top:7px}',
      '.ssv-ilerle i{display:block;height:100%;border-radius:4px;background:linear-gradient(90deg,var(--al),var(--al2));transition:width .8s cubic-bezier(.2,.8,.2,1)}',
      '.ssv-kart.kesinK .ssv-ilerle i{background:var(--good)}',
      '.ssv-liste{margin-top:8px}',
      '.ssv-satir{display:grid;grid-template-columns:10px minmax(0,1fr) auto;column-gap:10px;row-gap:3px;align-items:center;padding:9px 0 10px;border-bottom:1px solid var(--line)}',
      '.ssv-satir:last-child{border-bottom:0}',
      '.ssv-nok{width:10px;height:10px;border-radius:50%;box-shadow:0 0 0 2px rgba(255,255,255,.08)}',
      '.ssv-ad{min-width:0;display:flex;align-items:center;gap:6px}',
      '.ssv-ad b{font-size:15.5px;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.ssv-cip{flex:none;font-size:11.5px;font-weight:800;letter-spacing:.3px;padding:2px 7px;border-radius:999px;background:var(--panel3);color:var(--txt2);white-space:nowrap}',
      '.ssv-cip.kaz{background:rgba(52,201,138,.18);color:var(--good)}.ssv-cip.onde{background:rgba(240,69,75,.18);color:var(--al2)}.ssv-cip.tur{background:rgba(242,179,61,.18);color:var(--warn)}.ssv-cip.alt{background:transparent;color:var(--faint);border:1px solid var(--line2)}',
      '.ssv-pay{font-family:var(--disp);font-size:21px;font-weight:700;text-align:right;line-height:1}',
      '.ssv-meta{grid-column:2/4;display:flex;justify-content:space-between;align-items:center;gap:8px;font-size:12.5px;color:var(--mut);min-width:0}',
      '.ssv-meta span{min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.ssv-meta em{font-style:normal;color:var(--txt2);font-weight:700;white-space:nowrap}',
      '.ssv-cubuk{grid-column:2/4;height:6px;border-radius:3px;background:rgba(164,184,255,.1);overflow:hidden}',
      '.ssv-cubuk i{display:block;height:100%;border-radius:3px;transition:width .8s cubic-bezier(.2,.8,.2,1)}',
      '.ssv-satir.kazandi .ssv-ad b{color:var(--good)}',
      '.ssv-diger summary{list-style:none;cursor:pointer;font-size:13.5px;font-weight:700;color:var(--ink2);padding:8px 0 2px;min-height:44px;display:flex;align-items:center}',
      '.ssv-diger summary::-webkit-details-marker{display:none}.ssv-diger[open] summary{display:none}',
      '.ssv-not{font-size:12.5px;color:var(--mut);margin-top:8px;line-height:1.45}',
      '.ssv-git{display:flex;align-items:center;justify-content:center;gap:6px;width:100%;min-height:46px;margin-top:10px;border-radius:12px;background:var(--inkbg);color:var(--txt);font-weight:800;font-size:15px;border:1px solid rgba(168,149,255,.35);cursor:pointer;padding:8px 12px;text-align:center;line-height:1.25;box-sizing:border-box}',
      '.ssv-kart.canli .ssv-git{background:var(--al);border-color:transparent;color:#fff}',
      '.ssv-il{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:3px 10px;align-items:center;padding:10px 0;border-bottom:1px solid var(--line);cursor:pointer}',
      '.ssv-il:last-child{border-bottom:0}',
      '.ssv-il>b{font-size:15.5px;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.ssv-il>span{font-size:12.5px;color:var(--mut);text-align:right;white-space:nowrap}',
      '.ssv-il>small{grid-column:1/3;font-size:13px;color:var(--txt2);line-height:1.4;min-width:0}',
      '.ssv-il>small .ssv-nok{display:inline-block;width:8px;height:8px;margin-right:4px;vertical-align:middle}',
      '.ssv-tp{display:flex;flex-wrap:wrap;gap:6px 12px;margin-top:8px;font-size:13.5px;color:var(--txt2)}',
      '.ssv-tp span{display:inline-flex;align-items:center;gap:5px}.ssv-tp b{color:var(--txt);font-size:15px}',
      '.ssv-tp .ssv-nok,.ssv-tc .ssv-nok{display:inline-block;width:9px;height:9px;flex:none}',
      '.ssv-th{margin-top:10px;border-radius:12px;background:rgba(10,16,38,.45);border:1px solid var(--line);padding:6px}',
      '.ssv-th svg{display:block;width:100%;height:auto}',
      '.ssv-th-il{cursor:pointer;transition:fill-opacity .2s}.ssv-th-il.sec{stroke:#fff;stroke-width:3.2}',
      '.ssv-tc{display:flex;flex-wrap:wrap;gap:6px;margin-top:10px}',
      '.ssv-tc button{display:inline-flex;align-items:center;gap:6px;min-height:46px;padding:6px 13px;border-radius:999px;border:1px solid var(--line2);background:rgba(10,16,38,.5);color:var(--txt);font-family:inherit;font-weight:600;font-size:14px;line-height:1.2;cursor:pointer}',
      '.ssv-tc button.sec{background:var(--txt);color:#0b1130;border-color:var(--txt)}',
      '.ssv-td{margin-top:12px;padding-top:10px;border-top:1px solid var(--line)}',
      '.ssv-td-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px}',
      '.ssv-td-bas b{font-family:var(--disp);font-size:20px;color:var(--txt)}.ssv-td-bas span{font-size:13px;color:var(--mut)}',
      '.ssv-ozet{display:flex;flex-wrap:wrap;gap:6px;margin-top:10px}',
      '.ssv-ozet span{font-size:13px;color:var(--txt2);background:rgba(10,16,38,.5);border:1px solid var(--line);border-radius:10px;padding:6px 9px}',
      '.ssv-ozet b{font-family:var(--disp);font-size:17px;color:var(--txt)}',
      /* 11.12.2026: Seçim sekmesinin en üstündeki dev giriş (önek: ssv-dev) */
      '.ssv-dev{margin:0 0 16px}.ssv-dev:empty{display:none}',
      /* 12.12.2026: profesyonel görünüm — koyu panel, ince vurgu, düzenli satırlar */
      '.ssv-dev-k{--vr:240,69,75;border-radius:20px;padding:16px 14px 14px;border:1px solid rgba(var(--vr),.38);background:linear-gradient(180deg,rgba(var(--vr),.13),rgba(var(--vr),0) 150px),var(--panel);box-shadow:0 18px 40px -28px rgba(var(--vr),.9)}',
      '.ssv-dev-k.kesin{--vr:52,201,138}.ssv-dev-k.bekle{--vr:242,179,61}',
      '.ssv-dev-ust{display:flex;align-items:center;gap:8px;flex-wrap:wrap}',
      '.ssv-dev-ust .ssv-rozet{font-size:12px;letter-spacing:1px;padding:5px 9px 4px}',
      '.ssv-dev-ust span.z{font-size:12.5px;color:var(--mut);margin-left:auto;text-align:right}',
      '.ssv-dev-k h3{font-family:var(--disp);font-size:24px;line-height:1.12;font-weight:800;color:var(--txt);margin:10px 2px 2px;text-wrap:balance}',
      '.ssv-dev-k p{font-size:14px;line-height:1.45;color:var(--txt2);margin:0 2px 6px}',
      '.ssv-dev-b{display:grid;grid-template-columns:auto minmax(0,1fr);align-items:center;gap:3px 12px;width:100%;box-sizing:border-box;min-height:64px;margin-top:8px;padding:12px;border:1px solid var(--line);border-radius:15px;background:rgba(255,255,255,.035);color:var(--txt);text-align:left;font-family:inherit;cursor:pointer;transition:background .15s,border-color .15s,transform .1s}',
      '.ssv-dev-b:active{transform:scale(.985);background:rgba(255,255,255,.07)}',
      '.ssv-dev-b:focus-visible{outline:2px solid rgba(var(--vr),.9);outline-offset:2px}',
      '.ssv-dev-ik{grid-row:1/3;width:42px;height:42px;border-radius:13px;display:grid;place-items:center;background:rgba(var(--vr),.14);color:rgb(var(--vr))}',
      '.ssv-dev-ik svg,.sgc-ik svg{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:1.9;stroke-linecap:round;stroke-linejoin:round}',
      '.ssv-dev-b b{font-size:16px;font-weight:700;line-height:1.25;min-width:0;overflow-wrap:anywhere}',
      '.ssv-dev-b small{grid-column:2;font-size:13px;line-height:1.35;color:var(--txt2);min-width:0}',
      '.ssv-dev-ilerle{grid-column:2;height:4px;border-radius:2px;background:rgba(255,255,255,.1);overflow:hidden;margin-top:6px}',
      '.ssv-dev-ilerle u{display:block;height:100%;background:rgb(var(--vr));border-radius:2px;transition:width .8s cubic-bezier(.2,.8,.2,1)}',
      '.ssv-dev-b i{grid-column:2;justify-self:start;display:inline-flex;align-items:center;gap:7px;margin-top:8px;font-style:normal;font-weight:700;font-size:13.5px;line-height:1;white-space:nowrap;border-radius:999px;padding:9px 13px;background:rgb(var(--vr));color:#fff}',
      '.ssv-dev-k.kesin .ssv-dev-b i,.ssv-dev-k.bekle .ssv-dev-b i{background:transparent;color:rgb(var(--vr));box-shadow:inset 0 0 0 1px rgba(var(--vr),.55)}',
      '.ssv-dev-b i em{width:7px;height:7px;border-radius:50%;background:#fff;animation:ssvNab 1.4s ease-in-out infinite}',
      '@keyframes ssvNab{0%,100%{opacity:1}50%{opacity:.25}}',
      '@media (prefers-reduced-motion:reduce){.ssv-dev-b i em{animation:none}.ssv-dev-b{transition:none}}',
      /* 12.12.2026: Geçmiş seçimler (önek: sgc) */
      '.sgc{background:var(--panel);border:1px solid var(--line2);border-radius:20px;padding:16px 14px 8px;margin:0 0 16px}',
      '.sgc-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:0 2px 12px}',
      '.sgc-bas h3{margin:0;font-family:var(--disp);font-size:22px;font-weight:800;color:var(--txt)}.sgc-bas span{font-size:12.5px;color:var(--mut)}',
      '.sgc-f{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:0 -14px 4px;padding:0 14px 4px}.sgc-f::-webkit-scrollbar{display:none}',
      '.sgc-f button{flex:none;display:inline-flex;align-items:center;gap:7px;min-height:44px;padding:6px 14px;border-radius:999px;border:1px solid var(--line2);background:transparent;color:var(--txt2);font-family:inherit;font-weight:600;font-size:14px;line-height:1.2;cursor:pointer;white-space:nowrap;transition:background .15s,color .15s}',
      '.sgc-f button u{text-decoration:none;font-size:12px;font-weight:700;min-width:20px;padding:2px 6px;border-radius:999px;background:rgba(255,255,255,.08);color:var(--txt2);text-align:center}',
      '.sgc-f button.on{background:rgba(255,255,255,.95);color:#0b1130;border-color:transparent}.sgc-f button.on u{background:rgba(11,17,48,.12);color:#0b1130}',
      '.sgc-gun{display:flex;align-items:center;gap:10px;font-size:11.5px;font-weight:700;letter-spacing:1.4px;color:var(--mut);margin:14px 2px 4px;text-transform:uppercase}',
      '.sgc-gun::after{content:"";flex:1;height:1px;background:var(--line)}',
      '.sgc-s{display:grid;grid-template-columns:auto minmax(0,1fr) auto;gap:2px 12px;align-items:center;width:100%;box-sizing:border-box;min-height:66px;padding:10px 8px;margin:0 -8px;width:calc(100% + 16px);border:0;border-radius:14px;background:none;color:inherit;text-align:left;font-family:inherit;cursor:pointer;transition:background .15s}',
      '.sgc-s:active{background:rgba(255,255,255,.06)}.sgc-s:focus-visible{outline:2px solid var(--txt2);outline-offset:-2px}',
      '.sgc-ik{grid-row:1/3;width:42px;height:42px;border-radius:13px;display:grid;place-items:center}',
      '.sgc-ik.cb{background:rgba(232,93,84,.15);color:#f08077}.sgc-ik.mv{background:rgba(120,130,255,.16);color:#99a3ff}.sgc-ik.bel{background:rgba(52,201,138,.14);color:#5fd8a8}.sgc-ik.kur{background:rgba(232,178,64,.15);color:#ecc163}',
      '.sgc-s b{font-size:15.5px;font-weight:700;line-height:1.25;color:var(--txt);min-width:0;overflow-wrap:anywhere}',
      '.sgc-s small{grid-column:2;font-size:13px;line-height:1.4;color:var(--txt2);min-width:0;overflow-wrap:anywhere}',
      '.sgc-s small i{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:5px;vertical-align:middle}',
      '.sgc-ok{grid-row:1/3;grid-column:3;color:var(--faint);font-size:20px}',
      '.sgc-tum{width:100%;min-height:46px;margin:8px 0 6px;border-radius:13px;border:1px solid var(--line2);background:transparent;color:var(--txt);font-family:inherit;font-weight:600;font-size:14.5px;cursor:pointer}',
      '.sgc-tum:active{background:rgba(255,255,255,.06)}',
      '@media (prefers-reduced-motion:reduce){.sgc-s,.sgc-f button{transition:none}}',
      '.sgc-bos{font-size:13.5px;color:var(--mut);padding:10px 2px 12px}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- adlar ve aşamalar */
  var ONSEC = { mv_on: 'Milletvekili Ön Seçimi', cb_on: 'Cumhurbaşkanı Aday Ön Seçimi', bel_on: 'Belediye Başkanı Ön Seçimi' };
  function baslik(y) {
    var erken = y.ara && y.ara_neden === 'erken_secim';
    switch (y.tur) {
      case 'cb': return (erken ? 'Erken ' : '') + 'Cumhurbaşkanlığı Seçimi';
      case 'cb2': return 'Cumhurbaşkanlığı Seçimi · 2. Tur';
      case 'mv': return (erken ? 'Erken Genel Seçim' : 'Genel Seçim') + ' · Milletvekili';
      case 'mv_ara': return 'Milletvekili Ara Seçimi';
      case 'bel': return y.il ? y.il + ' Belediye Başkanlığı · Tekrar Seçimi' : 'Belediye Başkanlığı Seçimi';
      case 'kurultay': return (y.parti ? y.parti.kisa + ' ' : '') + 'Kurultayı · Genel Başkan Seçimi';
      default: return ONSEC[y.tur] || 'Seçim';
    }
  }
  function altYazi(y) {
    switch (y.tur) {
      case 'cb': case 'cb2': return 'Türkiye geneli · adayların aldığı oylar';
      case 'mv': return 'Türkiye geneli · partilerin oyları ve Meclis\'teki sandalyeleri';
      case 'mv_ara': return 'Boş sandalyesi olan illerde · partilerin oyları ve kazandığı sandalyeler';
      case 'bel': return y.il ? 'Eşitlik çıkan ilde yeniden yapılan seçim' : 'Türkiye geneli · partilerin oyları ve belediye sayıları';
      case 'kurultay': return y.parti ? esc(y.parti.ad) + ' üyelerinin oyu' : 'Parti üyelerinin oyu';
      default: return 'Partilerin aday sıralaması ve listeleri';
    }
  }
  function rozet(y) {
    if (y.durum === 'sayim') return '<span class="ssv-rozet canli">CANLI SAYIM</span>';
    if (y.durum === 'kesin') return '<span class="ssv-rozet kesin">RESMÎ SONUÇ</span>';
    if (y.durum === 'sayim_bitti') return '<span class="ssv-rozet bekle">SAYIM TAMAMLANDI</span>';
    if (y.durum === 'hesaplaniyor') return '<span class="ssv-rozet bekle">SONUÇ YAZILIYOR</span>';
    return '<span class="ssv-rozet bekle">SANDIK KAPANDI</span>';
  }
  function zamanYazi(y) {
    var so = ms(y.sonuc_at), t = simdiMs();
    if (y.durum === 'kesin' && so) {
      var kalanSa = Math.max(0, Math.ceil((so + 864e5 - t) / 36e5));
      return saat(y.sonuc_at) + '\'te açıklandı · ' + (kalanSa > 1 ? kalanSa + ' saat daha burada' : 'son saat');
    }
    return so ? 'Resmî sonuç ' + (gun(y.sonuc_at) === gun(new Date(t).toISOString()) ? '' : gun(y.sonuc_at) + ' ') + saat(y.sonuc_at) : '';
  }
  function canliMi(y) { return y.durum === 'sayim' || y.durum === 'sayim_bitti'; }

  /* ---------------------------------------------------------------- satırlar */
  function satirHtml(y, x, i, liste) {
    var bel = y.tur === 'bel' && !y.il, mv = y.tur === 'mv' || y.tur === 'mv_ara', kesin = y.durum === 'kesin';
    var cip = '', meta = [], sag = '';
    if (bel) {
      if (x.il > 0) cip = '<span class="ssv-cip' + (kesin ? ' kaz' : ' onde') + '">' + x.il + (kesin ? ' belediye' : ' ilde önde') + '</span>';
      meta.push(sayi(x.oy) + ' oy');
      meta.push(x.bagimsiz ? x.aday + ' bağımsız aday' : x.aday + ' ilde aday');
    } else if (mv) {
      if (kesin && x.sandalye > 0) cip = '<span class="ssv-cip kaz">' + sayi(x.sandalye) + ' sandalye</span>';
      else if (kesin && x.gecti === false) cip = '<span class="ssv-cip alt">baraj altı</span>';
      meta.push(sayi(x.oy) + ' oy');
      if (x.tam && x.tam !== x.ad) meta.push(x.tam);
    } else {
      if (kesin && x.kazandi) cip = '<span class="ssv-cip kaz">' + (y.tur === 'kurultay' ? 'GENEL BAŞKAN' : 'KAZANDI') + '</span>';
      else if (kesin && y.ikinci_tur && i < 2) cip = '<span class="ssv-cip tur">2. TUR</span>';
      else if (!kesin && i === 0 && x.oy > 0 && !(liste[1] && liste[1].oy === x.oy)) cip = '<span class="ssv-cip onde">ÖNDE</span>';
      meta.push(sayi(x.oy) + ' oy');
      if (y.tur !== 'kurultay') meta.push(x.kisa || 'Bağımsız');
    }
    // Rozet (belediye/sandalye sayısı, KAZANDI, 2. TUR) alt satırın sağında: dar ekranda ad kısalmasın
    sag = cip;
    var r = renk(x.renk);
    return '<div class="ssv-satir' + (kesin && x.kazandi ? ' kazandi' : '') + '">' +
      '<i class="ssv-nok" style="background:' + r + '"></i>' +
      '<div class="ssv-ad"><b>' + esc(x.ad) + '</b></div>' +
      '<div class="ssv-pay">%' + yz(x.yuzde) + '</div>' +
      '<div class="ssv-meta"><span>' + esc(meta.join(' · ')) + '</span>' + sag + '</div>' +
      '<div class="ssv-cubuk"><i style="width:' + pay(x.yuzde, 100).toFixed(1) + '%;background:' + r + '"></i></div></div>';
  }
  function siraliSatirlar(y) {
    var l = (y.satirlar || []).slice();
    // MV: Türkiye geneli oy sırası (sandalye rozetle görünür); belediye: kazanılan/önde olunan belediye sırası
    if (y.tur === 'mv' || y.tur === 'mv_ara') l.sort(function (a, b) { return (a.bagimsiz ? 1 : 0) - (b.bagimsiz ? 1 : 0) || b.oy - a.oy; });
    return l;
  }
  function listeHtml(y, acik) {
    var l = siraliSatirlar(y); if (!l.length) return '';
    var ilk = l.slice(0, 5), kalan = l.slice(5);
    var h = '<div class="ssv-liste">' + ilk.map(function (x, i) { return satirHtml(y, x, i, l); }).join('');
    if (kalan.length) h += '<details class="ssv-diger" data-ssv-ac="' + y.secim_id + '"' + (acik[y.secim_id] ? ' open' : '') + '><summary>Tümünü göster (' + kalan.length + ' daha) ›</summary>' +
      kalan.map(function (x, i) { return satirHtml(y, x, i + 5, l); }).join('') + '</details>';
    return h + '</div>';
  }
  function sayimHtml(y) {
    if (!canliMi(y)) return '';
    var sp = pay(y.acilan_sandik, y.toplam_sandik);
    var ust = '<div class="ssv-sayim-ust"><span>Açılan sandık <b>%' + yz(sp) + '</b></span><span>' + sayi(y.acilan_sandik) + '/' + sayi(y.toplam_sandik) + ' sandık · ' + sayi(y.sayilan_oy) + (y.toplam_oy ? '/' + sayi(y.toplam_oy) : '') + ' oy</span></div>';
    var ek = '';
    if (y.tur === 'bel' && !y.il) ek = '<div class="ssv-not" style="margin-top:6px">' + sayi(y.acilan_il || 0) + '/' + sayi(y.il_aday || 81) + ' ilde sandık açıldı' + (y.esit_il ? ' · ' + y.esit_il + ' ilde şu an eşitlik var' : '') + '</div>';
    return '<div class="ssv-sayim">' + ust + '<div class="ssv-ilerle"><i style="width:' + sp.toFixed(1) + '%"></i></div>' + ek + '</div>';
  }
  function notHtml(y) {
    var n = [];
    if (y.durum === 'kapandi') n.push(['cb', 'cb2', 'mv', 'bel'].indexOf(y.tur) >= 0
      ? 'Sandıklar kapandı. Sayım birazdan başlıyor; sonuçlar burada sandık sandık, yüzdesiyle açıklanacak.'
      : 'Sandık kapandı. Sonuçlar saat ' + saat(y.sonuc_at) + '\'te burada açıklanacak.');
    else if (y.durum === 'sayim') n.push('Kesin olmayan sonuçlar. Rakamlar yalnız açılan sandıklardan; sayfa kendiliğinden yenilenir.');
    else if (y.durum === 'sayim_bitti') n.push('Bütün sandıklar açıldı. Resmî sonuç saat ' + saat(y.sonuc_at) + '\'te.');
    else if (y.durum === 'hesaplaniyor') n.push('Resmî sonuç birkaç saniye içinde burada.');
    if (y.durum === 'kesin') {
      if (y.tur === 'mv' || y.tur === 'mv_ara') {
        if (y.dolu != null) n.push(sayi(y.dolu) + ' sandalye doldu' + (y.bos ? ' · ' + sayi(y.bos) + ' boş' : '') + (y.baraj != null ? ' · baraj %' + yz(y.baraj, 0) : ''));
      } else if (y.tur === 'bel' && !y.il) {
        n.push(sayi(y.kazanan_il) + ' ilde başkan seçildi' + (y.esit_il ? ' · ' + y.esit_il + ' ilde eşitlik çıktı, tekrar seçim yapılacak' : '') + (y.katilim ? ' · ' + sayi(y.katilim) + ' kişi oy kullandı' : ''));
      } else if (y.tur === 'cb' && y.ikinci_tur) {
        n.push('Hiçbir aday %50\'yi geçemedi; ilk iki aday ikinci tura kaldı.');
      } else if (y.katilim) n.push(sayi(y.katilim) + ' kişi oy kullandı');
    } else if ((y.tur === 'mv') && canliMi(y) && y.baraj != null) n.push('Baraj %' + yz(y.baraj, 0) + ' · sandalye dağılımı il il D\'Hondt ile resmî sonuçta belirlenir.');
    return n.length ? '<div class="ssv-not">' + n.map(esc).join('<br>') + '</div>' : '';
  }
  function dugme(y) {
    var yazi = canliMi(y) ? 'Canlı yayını izle ›' : y.durum === 'kesin' ? (['cb', 'cb2', 'mv', 'bel'].indexOf(y.tur) >= 0 ? 'İl il sonuçlar ve harita ›' : 'Ayrıntılı sonuçlar ›') : 'Seçimi aç ›';
    return '<button type="button" class="ssv-git" data-ssv-git="' + (+y.secim_id) + '">' + yazi + '</button>';
  }
  function kartHtml(y, acik) {
    var sinif = 'ssv-kart' + (canliMi(y) ? ' canli' : '') + (y.durum === 'kesin' ? ' kesinK' : '');
    var govde;
    if (ONSEC[y.tur]) {
      var o = y.ozet || {}, p = [];
      if (o.aday != null) p.push('<span><b>' + sayi(o.aday) + '</b> aday</span>');
      if (o.liste != null) p.push('<span><b>' + sayi(o.liste) + '</b> il listesi</span>');
      if (o.kazanan != null && y.tur !== 'mv_on') p.push('<span><b>' + sayi(o.kazanan) + '</b> aday belirlendi</span>');
      if (o.katilim != null) p.push('<span><b>' + sayi(o.katilim) + '</b> oy kullanıldı</span>');
      govde = (y.durum === 'kesin' && p.length ? '<div class="ssv-ozet">' + p.join('') + '</div><div class="ssv-not">Partilerin aday listeleri ve sıralamaları seçimin ekranında.</div>' : notHtml(y));
    } else {
      govde = sayimHtml(y) + listeHtml(y, acik) + notHtml(y);
    }
    return '<section class="' + sinif + '"><div class="ssv-ust">' + rozet(y) + '<span class="ssv-zaman">' + esc(zamanYazi(y)) + '</span></div>' +
      '<h4>' + esc(baslik(y)) + '</h4><p class="ssv-alt">' + altYazi(y) + '</p>' + govde + dugme(y) + '</section>';
  }
  // Belediye tekrar seçimleri (aynı saatte birden çok il) tek kartta.
  // 12.12.2026 (Ercan): yalnız kazanan yazması istenmedi — Türkiye haritası (dokunulabilir), toplam oy,
  // partilerin kazandığı il sayısı ve seçilen ilde BÜTÜN adayların oyu ve yüzdesi kartın içinde.
  function tekrarKartHtml(grup) {
    var y0 = grup[0], key = String(y0.sonuc_at), hepsiKesin = grup.every(function (y) { return y.durum === 'kesin'; }), canli = grup.some(canliMi);
    var dz = canli ? 'sayim' : hepsiKesin ? 'kesin' : grup.some(function (y) { return y.durum === 'hesaplaniyor'; }) ? 'hesaplaniyor' : grup.some(function (y) { return y.durum === 'sayim_bitti'; }) ? 'sayim_bitti' : 'kapandi';
    var v = { durum: dz, sonuc_at: y0.sonuc_at };
    var iller = grup.slice().sort(function (a, b) { return String(a.il || '').localeCompare(String(b.il || ''), 'tr'); });
    var sirali = function (y) { return (y.satirlar || []).slice().sort(function (a, b) { return b.oy - a.oy; }); };
    var toplamIl = function (y) { return (y.satirlar || []).reduce(function (t, x) { return t + (+x.oy || 0); }, 0); };
    // İlin birincisi: resmî sonuçta kazanan; sayımda önde olan (eşitlikte yok)
    var lider = function (y) {
      var l = sirali(y);
      if (y.durum === 'kesin') return l.filter(function (x) { return x.kazandi; })[0] || null;
      return l[0] && l[0].oy > 0 && !(l[1] && l[1].oy === l[0].oy) ? l[0] : null;
    };
    if (!S.tsec) S.tsec = {};
    var sec = iller.filter(function (y) { return +y.il_id === +S.tsec[key]; })[0] || iller[0];
    S.tsec[key] = +sec.il_id;

    // Özet: toplam oy, il sayısı, partilerin kazandığı (sayımda önde olduğu) il sayısı
    var genelOy = iller.reduce(function (t, y) { return t + toplamIl(y); }, 0), parti = {};
    iller.forEach(function (y) {
      var L = lider(y); if (!L) return;
      var pk = L.kisa || 'Bağımsız'; if (!parti[pk]) parti[pk] = { ad: pk, renk: renk(L.renk), n: 0 };
      parti[pk].n++;
    });
    var pl = Object.keys(parti).map(function (k) { return parti[k]; }).sort(function (a, b) { return b.n - a.n || a.ad.localeCompare(b.ad, 'tr'); });
    var ozet = '<div class="ssv-ozet"><span><b>' + sayi(iller.length) + '</b> il</span><span><b>' + sayi(genelOy) + '</b> oy ' + (dz === 'kesin' ? 'kullanıldı' : 'sayıldı') + '</span></div>' +
      (pl.length ? '<div class="ssv-tp">' + pl.map(function (p) { return '<span><i class="ssv-nok" style="background:' + p.renk + '"></i>' + esc(p.ad) + ' <b>' + p.n + '</b> ' + (dz === 'kesin' ? 'il kazandı' : 'ilde önde') + '</span>'; }).join('') + '</div>' : '');

    // Harita: tekrar seçimi olan iller birincinin renginde, diğerleri sönük; ile dokununca o il seçilir
    var H = window.VERI && VERI.harita, harita = '';
    if (H && H.il) {
      var renkler = {}; iller.forEach(function (y) { var L = lider(y); renkler[+y.il_id] = L ? renk(L.renk) : (canliMi(y) || y.durum === 'kesin' ? '#B9C2DC' : '#34416F'); });
      var yollar = '', ust = '';
      Object.keys(H.il).forEach(function (id) {
        var p = H.il[id], r = renkler[+id];
        if (!r) { yollar += '<path d="' + p.d + '" fill="#1A2347" fill-opacity=".55"></path>'; return; }
        var path = '<path class="ssv-th-il' + (+id === +sec.il_id ? ' sec' : '') + '" data-ssv-tsec="' + esc(key) + '|' + (+id) + '" d="' + p.d + '" fill="' + r + '"></path>';
        if (+id === +sec.il_id) ust += path; else yollar += path;   // seçili il en üstte: kenarlığı kesilmesin
      });
      harita = '<div class="ssv-th"><svg viewBox="0 0 ' + H.w + ' ' + H.h + '" role="img" aria-label="Tekrar seçimi yapılan iller, birinci adayın partisi renginde"><g stroke="#0A1026" stroke-width="1.2">' + yollar + ust + '</g></svg></div>' +
        '<div class="ssv-not" style="margin-top:4px">Her il, ' + (dz === 'kesin' ? 'kazanan' : 'önde olan') + ' adayın partisi renginde. Haritada ya da aşağıda bir ile dokun.</div>';
    }

    // İl düğmeleri
    var cipler = '<div class="ssv-tc" role="tablist">' + iller.map(function (y) {
      var L = lider(y);
      return '<button type="button" role="tab" aria-selected="' + (y === sec) + '" class="' + (y === sec ? 'sec' : '') + '" data-ssv-tsec="' + esc(key) + '|' + (+y.il_id) + '"><i class="ssv-nok" style="background:' + (L ? renk(L.renk) : '#34416F') + '"></i>' + esc(y.il || 'İl') + '</button>';
    }).join('') + '</div>';

    // Seçilen ilde bütün adaylar
    var l = sirali(sec), top = toplamIl(sec), kesin = sec.durum === 'kesin';
    var durum = kesin ? (lider(sec) ? 'Resmî sonuç' : 'Sonuçlandı') : canliMi(sec) ? 'Sandık ' + sayi(sec.acilan_sandik) + '/' + sayi(sec.toplam_sandik) : 'Sonuç bekleniyor';
    var detay = '<div class="ssv-td"><div class="ssv-td-bas"><b>' + esc(sec.il || 'İl') + '</b><span>' + esc(durum) + '</span></div>' +
      '<div class="ssv-not" style="margin:2px 0 4px">' + sayi(l.length) + ' aday · ' + sayi(kesin && sec.katilim ? sec.katilim : top) + ' oy' + (kesin ? ' kullanıldı' : ' sayıldı') + '</div>' +
      (l.length ? '<div class="ssv-liste">' + l.map(function (x, i) { return satirHtml(sec, x, i, l); }).join('') + '</div>' : '<div class="ssv-not">Bu ilde aday bilgisi yok.</div>') +
      '<button type="button" class="ssv-git" data-ssv-git="' + (+sec.secim_id) + '">' + (canliMi(sec) ? esc(sec.il) + ' sayımını canlı izle ›' : esc(sec.il) + ' seçim ekranını aç ›') + '</button></div>';

    return '<section class="ssv-kart' + (canli ? ' canli' : '') + (dz === 'kesin' ? ' kesinK' : '') + '"><div class="ssv-ust">' + rozet(v) + '<span class="ssv-zaman">' + esc(zamanYazi(v)) + '</span></div>' +
      '<h4>Belediye Başkanlığı · ' + (grup.some(function (y) { return y.ara_neden === 'bel_esitlik'; }) || !grup.some(function (y) { return y.ara_neden; }) ? 'Tekrar Seçimleri' : 'Ara Seçimleri') + '</h4><p class="ssv-alt">' + (grup.some(function (y) { return y.ara_neden && y.ara_neden !== 'bel_esitlik'; }) ? grup.length + ' ilde yapılan seçim' : 'Eşitlik çıkan ' + grup.length + ' ilde yeniden yapılan seçim') + '</p>' +
      (canliMi(v) ? sayimHtml({ durum: 'sayim', tur: 'bel', il: 'x', acilan_sandik: grup.reduce(function (t, y) { return t + (+y.acilan_sandik || 0); }, 0), toplam_sandik: grup.reduce(function (t, y) { return t + (+y.toplam_sandik || 0); }, 0), sayilan_oy: genelOy }) : '') +
      ozet + harita + cipler + detay +
      (dz === 'kapandi' ? notHtml({ tur: 'bel', durum: 'kapandi', sonuc_at: y0.sonuc_at }) : '') + '</section>';
  }

  /* ---------------------------------------------------------------- çizim ve yenileme */
  var S = { veri: null, t: 0, bekleyen: null, acik: {} };
  function ciz(el, v) {
    var yl = (v && v.yarislar) || [];
    if (!yl.length) { el.innerHTML = ''; return; }
    var kartlar = [], tekrar = {};
    yl.forEach(function (y) {
      if (y.tur === 'bel' && y.il) {
        var k = String(y.sonuc_at);
        if (!tekrar[k]) { tekrar[k] = []; kartlar.push({ tekrar: tekrar[k] }); }
        tekrar[k].push(y);
      } else kartlar.push({ y: y });
    });
    var canli = yl.some(function (y) { return y.durum !== 'kesin'; });
    el.innerHTML = '<div class="ssv-bas"><h3>Seçim sonuçları</h3><span>' + (canli ? 'Canlı · kendiliğinden yenilenir' : 'Son 24 saat') + '</span></div>' +
      kartlar.map(function (k) { return k.tekrar ? (k.tekrar.length > 1 ? tekrarKartHtml(k.tekrar) : kartHtml(k.tekrar[0], S.acik)) : kartHtml(k.y, S.acik); }).join('');
  }
  function ac(id) {
    if (!id) return;
    var f = typeof window.secimEkrani === 'function' ? window.secimEkrani : null;
    if (!f) { if (typeof toast === 'function') toast('Seçim ekranı şu an açılamadı. Sayfayı yenileyip yeniden dene.', true); return; }
    if (typeof ekranAc === 'function') ekranAc(function () { return f(id); }); else f(id);
  }
  function bagla(el) {
    if (el._ssvBagli) return; el._ssvBagli = true;
    el.addEventListener('click', function (ev) {
      var t = ev.target.closest && ev.target.closest('[data-ssv-tsec]');
      if (t) {
        var pr = String(t.getAttribute('data-ssv-tsec')).split('|');
        if (!S.tsec) S.tsec = {};
        S.tsec[pr[0]] = +pr[1]; ev.preventDefault();
        if (S.veri) try { ciz(el, S.veri); } catch (_) {}
        return;
      }
      var b = ev.target.closest && ev.target.closest('[data-ssv-git]'); if (!b) return;
      ev.preventDefault(); ac(+b.getAttribute('data-ssv-git'));
    });
    el.addEventListener('keydown', function (ev) {
      if (ev.key !== 'Enter' && ev.key !== ' ') return;
      var b = ev.target.closest && ev.target.closest('.ssv-il[data-ssv-git]'); if (!b) return;
      ev.preventDefault(); ac(+b.getAttribute('data-ssv-git'));
    });
    el.addEventListener('toggle', function (ev) {
      var d = ev.target; if (!d || !d.getAttribute) return;
      var id = d.getAttribute('data-ssv-ac'); if (id) S.acik[id] = d.open;
    }, true);
  }
  function getir() {
    var api = typeof API !== 'undefined' ? API : null;
    if (!api || typeof api.rpc !== 'function') return Promise.resolve(null);
    var sure = S.veri ? Math.max(15, +S.veri.yenile_sn || 60) * 1000 : 0;
    // 11.12.2026: sunucunun bildirdiği sıradaki sandık kapanışı geçtiyse eldeki yanıt eskidir (yeni sayım başlamış olabilir)
    var kap = S.veri ? ms(S.veri.sonraki_at) : null, eski = kap && kap + 3000 < simdiMs() && S.t < kap + 3000;
    if (S.veri && !eski && Date.now() - S.t < sure) return Promise.resolve(S.veri);
    if (S.bekleyen) return S.bekleyen;
    S.bekleyen = Promise.resolve(api.rpc('secim_sonuc_vitrini')).then(function (v) {
      S.bekleyen = null; if (v && typeof v === 'object') { S.veri = v; S.t = Date.now(); } return S.veri;
    }, function () { S.bekleyen = null; return S.veri; });
    return S.bekleyen;
  }
  function dongu(el) {
    clearTimeout(el._ssvZaman);
    getir().then(function (v) {
      if (!document.body.contains(el)) return;
      try { ciz(el, v); } catch (_) { el.innerHTML = ''; }
      var sn = v ? Math.max(15, Math.min(60, +v.yenile_sn || 60)) : 60;
      el._ssvZaman = setTimeout(function () { if (document.body.contains(el)) dongu(el); }, sn * 1000 + 300);
    });
  }
  /* ---------------------------------------------------------------- 11.12.2026: dev giriş, sekme rozeti, izleme
     İstek (Ercan): "Seçim ekranını oyuncular bulamıyor. Sonuçlar açıklanırken açıklandığı ekrana, Seçim'e girince
     en üstte, kimsenin kaçıramayacağı bir yerden tek dokunuşla girilsin; oyuncular hemen bulsun, canlı izlesin."
     · Seçim sekmesinin EN ÜSTÜNDE (başlığın da üstünde) kocaman düğme: sayım sürerken kırmızı ve nabızlı
       "SONUÇLAR AÇIKLANIYOR · CANLI İZLE", sandık kapanıp sayım beklenirken sarı, resmî sonuçtan sonra 24 saat
       yeşil "SONUÇLAR AÇIKLANDI · SONUÇLARI GÖR". Her seçim için ayrı satır; dokununca seçimin ekranı açılır.
     · Alt menüdeki Seçim sekmesinde kırmızı "CANLI" / yeşil "SONUÇ" rozeti (alt_menu.js amSecimRozet) ve sayım
       başladığında bir kez bilgi notu. Böylece oyuncu hangi ekranda olursa olsun nereye dokunacağını görür.
     · Ek yük: oyun açıkken 5 dakikada bir tek ortak önbellekli istek (sandık kapanış saatinde bir kez daha). */
  var ANA = ['cb', 'cb2', 'mv', 'mv_ara', 'bel'];
  function gruplar(v) {
    var out = [], tekrar = {};
    ((v && v.yarislar) || []).forEach(function (y) {
      if (y.tur === 'bel' && y.il) {
        var k = String(y.sonuc_at);
        if (!tekrar[k]) { tekrar[k] = { l: [] }; out.push(tekrar[k]); }
        tekrar[k].l.push(y);
      } else out.push({ l: [y] });
    });
    out.forEach(function (gr) {
      var l = gr.l;
      gr.ana = ANA.indexOf(l[0].tur) >= 0;
      gr.kesin = l.every(function (y) { return y.durum === 'kesin'; });
      gr.sayim = l.some(canliMi);
      gr.sonuc_at = l[0].sonuc_at;
      gr.id = l.length === 1 ? +l[0].secim_id : 0;
      gr.ad = l.length === 1 ? baslik(l[0]) : 'Belediye Başkanlığı · Tekrar Seçimleri (' + l.length + ' il)';
      var as = 0, ts = 0; l.forEach(function (y) { as += +y.acilan_sandik || 0; ts += +y.toplam_sandik || 0; });
      gr.yuzde = gr.sayim ? pay(as, ts) : null;
    });
    return out;
  }
  var TIK = {
    cb: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 21h18M5 21V10M19 21V10M9.5 21V10M14.5 21V10M12 3l9 6H3z"/></svg>',
    gen: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M3 18a9 9 0 0 1 18 0M7.5 18a4.5 4.5 0 0 1 9 0M3 21h18"/><circle cx="12" cy="18" r=".6"/></svg>',
    bel: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 21V9l8-6 8 6v12M9.5 21v-6h5v6M3 21h18M9.5 10.5h5"/></svg>',
    kur: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 21V4M5 4h12l-2.5 4 2.5 4H5"/></svg>'
  };
  function turAnahtar(t) { return t === 'cb' || t === 'cb2' || t === 'cb_on' ? 'cb' : t === 'mv' || t === 'mv_ara' || t === 'mv_on' ? 'gen' : t === 'bel' || t === 'bel_on' ? 'bel' : 'kur'; }
  function devSatir(gr) {
    var alt, git, cubuk = '';
    if (gr.kesin) { alt = 'Resmî sonuç ' + saat(gr.sonuc_at) + '\'te açıklandı'; git = 'Sonuçları gör ›'; }
    else if (gr.sayim) {
      alt = 'Sandıkların %' + yz(gr.yuzde) + '\'i açıldı · resmî sonuç ' + saat(gr.sonuc_at);
      git = '<em></em>Seçimi canlı izle ›';
      cubuk = '<span class="ssv-dev-ilerle"><u style="width:' + gr.yuzde.toFixed(1) + '%"></u></span>';
    } else { alt = 'Sandıklar kapandı · sonuç ' + saat(gr.sonuc_at) + '\'te burada'; git = 'Seçimi aç ›'; }
    return '<button type="button" class="ssv-dev-b" ' + (gr.id ? 'data-ssv-git="' + gr.id + '"' : 'data-ssv-grup="' + esc(String(gr.sonuc_at)) + '"') + '><span class="ssv-dev-ik">' + TIK[turAnahtar(gr.l[0].tur)] + '</span><b>' + esc(gr.ad) + '</b><small>' + esc(alt) + '</small>' + cubuk + '<i>' + git + '</i></button>';
  }
  function devCiz(el, v) {
    var gl = gruplar(v);
    if (!gl.length) { el.innerHTML = ''; return; }
    var acik = gl.filter(function (x) { return !x.kesin; }), canli = acik.filter(function (x) { return x.sayim; });
    var liste, sinif, roz, bas, yazi;
    if (canli.length) {
      liste = acik; sinif = ''; roz = '<span class="ssv-rozet canli">CANLI</span>';
      bas = 'Seçim sonuçları şu an açıklanıyor';
      yazi = 'Sandıklar tek tek açılıyor. Bir seçime dokun, sayımı canlı izle.';
    } else if (acik.length) {
      liste = acik; sinif = ' bekle'; roz = '<span class="ssv-rozet bekle">SANDIKLAR KAPANDI</span>';
      bas = 'Sonuçlar birazdan açıklanacak';
      yazi = 'Oy verme bitti. Sayım başlayınca sonuçlar burada görünür; bu ekran kendiliğinden yenilenir.';
    } else {
      liste = gl; sinif = ' kesin'; roz = '<span class="ssv-rozet kesin">SONUÇLAR AÇIKLANDI</span>';
      bas = 'Seçim sonuçları açıklandı';
      yazi = 'Bir seçime dokun: kazanan, bütün oylar ve il il sonuçlar.';
    }
    // ana seçimler (CB, genel seçim, belediye) önce
    liste = liste.slice().sort(function (a, b) { return (b.ana ? 1 : 0) - (a.ana ? 1 : 0); });
    // 12.12.2026 (Ercan): alttaki sonuç kartları kalktı; üst kutu bütün seçimleri listeler, "aşağıda" notu yok
    var ilk = liste, kalan = 0;
    el.innerHTML = '<section class="ssv-dev-k' + sinif + '" aria-label="' + esc(bas) + '"><div class="ssv-dev-ust">' + roz +
      '<span class="z">' + (canli.length ? 'Kendiliğinden yenilenir' : sinif === ' kesin' ? 'Son 24 saat' : '') + '</span></div>' +
      '<h3>' + esc(bas) + '</h3><p>' + esc(yazi) + '</p>' + ilk.map(devSatir).join('') +
      (kalan > 0 ? '<div class="ssv-dev-alt">' + kalan + ' seçim daha aşağıda, "Seçim sonuçları" başlığında</div>' : '') + '</section>';
  }
  // Aynı saatte birden çok ilde tekrar/ara seçim: haritalı tekrar kartı pencerede (il seçimi, il ekranı)
  function grupAc(key, kaynak) {
    var bul = function () { return gruplar(kaynak || S.veri).filter(function (x) { return String(x.sonuc_at) === String(key) && x.l.length > 1; })[0]; };
    var gl = bul();
    if (!gl || typeof modal !== 'function') return;
    var m = modal('<div id="ssvGrupKap"></div>'), kap = m && m.querySelector ? m.querySelector('#ssvGrupKap') : document.getElementById('ssvGrupKap');
    if (!kap) return;
    var ciz2 = function () { try { var g2 = (kaynak ? null : bul()) || gl; kap.innerHTML = tekrarKartHtml(g2.l); } catch (_) {} };
    ciz2();
    kap.addEventListener('click', function (ev) {
      var t = ev.target.closest && ev.target.closest('[data-ssv-tsec]');
      if (t) { var pr = String(t.getAttribute('data-ssv-tsec')).split('|'); if (!S.tsec) S.tsec = {}; S.tsec[pr[0]] = +pr[1]; ev.preventDefault(); ciz2(); return; }
      var b = ev.target.closest && ev.target.closest('[data-ssv-git]'); if (!b) return;
      ev.preventDefault();
      try { if (typeof modalKapat === 'function') modalKapat(); } catch (_) {}
      ac(+b.getAttribute('data-ssv-git'));
    });
  }
  function devBagla(el) {
    if (el._ssvBagli) return; el._ssvBagli = true;
    el.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('.ssv-dev-b'); if (!b) return;
      ev.preventDefault();
      if (b.getAttribute('data-ssv-git')) return ac(+b.getAttribute('data-ssv-git'));
      if (b.getAttribute('data-ssv-grup')) return grupAc(b.getAttribute('data-ssv-grup'));
      var hedef = document.getElementById('amSonuc');
      if (hedef) try { hedef.scrollIntoView({ behavior: 'smooth', block: 'start' }); } catch (_) { hedef.scrollIntoView(); }
    });
  }
  function devDongu(el) {
    clearTimeout(el._ssvZaman);
    getir().then(function (v) {
      if (!document.body.contains(el)) return;
      try { devCiz(el, v); } catch (_) { el.innerHTML = ''; }
      rozetYaz(v, true);
      var sn = v ? Math.max(15, Math.min(60, +v.yenile_sn || 60)) : 60;
      el._ssvZaman = setTimeout(function () { if (document.body.contains(el)) devDongu(el); }, sn * 1000 + 600);
    });
  }
  // alt_menu.js Seçim merkezini çizince çağırır: el = sayfanın en üstündeki boş kap
  window.secimSonucDev = function (el) {
    if (!el) return;
    stil(); el.classList.add('ssv-dev'); devBagla(el);
    if (S.veri) try { devCiz(el, S.veri); } catch (_) {}
    devDongu(el);
  };

  /* Sekme rozeti ve arka plan izlemesi */
  var IZ = { zaman: null, gorulen: {}, haber: {}, kuruldu: false };
  try { IZ.gorulen = JSON.parse(localStorage.getItem('so_ssv_gorulen') || '{}') || {}; } catch (_) {}
  function rozetYaz(v, secimde) {
    var gl = gruplar(v).filter(function (x) { return x.ana; }), t = simdiMs();
    var canli = gl.filter(function (x) { return !x.kesin; });
    var yeni = gl.filter(function (x) { return x.kesin; });
    // Seçim sekmesi açıkken görülen resmî sonuçlar için yeşil rozet bir daha çıkmaz
    if (secimde && yeni.length) {
      var deg = false;
      yeni.forEach(function (x) { x.l.forEach(function (y) { if (!IZ.gorulen[y.secim_id]) { IZ.gorulen[y.secim_id] = t; deg = true; } }); });
      if (deg) try { Object.keys(IZ.gorulen).forEach(function (k) { if (t - IZ.gorulen[k] > 3 * 864e5) delete IZ.gorulen[k]; }); localStorage.setItem('so_ssv_gorulen', JSON.stringify(IZ.gorulen)); } catch (_) {}
    }
    var gorulmemis = yeni.some(function (x) { return x.l.some(function (y) { return !IZ.gorulen[y.secim_id]; }); });
    var durum = canli.length ? 'canli' : gorulmemis ? 'sonuc' : null;
    try { if (typeof window.amSecimRozet === 'function') window.amSecimRozet(durum, true); } catch (_) {}
    // sayım başladığında bir kez bilgi notu (Seçim sekmesinde değilse)
    // 12.12.2026: oyuncu canlı yayını zaten izliyorsa "Seçim sekmesine dokun" notu çıkmaz
    if (!secimde && !document.getElementById('yayinKok')) canli.forEach(function (x) {
      if (!x.sayim) return;
      var k = x.l[0].secim_id; if (IZ.haber[k]) return; IZ.haber[k] = 1;
      try { if (typeof toast === 'function') toast('Seçim sonuçları açıklanıyor. Canlı izlemek için alttaki Seçim sekmesine dokun.'); } catch (_) {}
    });
  }
  function hazir() { try { return typeof API !== 'undefined' && API && typeof D !== 'undefined' && D && D.durum && D.durum.profil; } catch (_) { return false; } }
  function izle() {
    clearTimeout(IZ.zaman);
    var sonra = function (ms2) { IZ.zaman = setTimeout(izle, ms2); };
    if (!hazir() || document.hidden) return sonra(20000);
    try { if (window.YUK && typeof YUK.otomatik === 'function' && !YUK.otomatik()) return sonra(60000); } catch (_) {}
    getir().then(function (v) {
      if (!v) return sonra(120000);
      var secimde = !!document.getElementById('amSonucUst');
      try { rozetYaz(v, secimde); } catch (_) {}
      var acik = ((v.yarislar) || []).some(function (y) { return y.durum !== 'kesin'; });
      var bekle = acik ? 60000 : 300000 + Math.floor(Math.random() * 30000);
      // sıradaki sandık kapanışı yakınsa tam o anda (birkaç saniye dağıtarak) bir kez daha bak
      var sn = ms(v.sonraki_at);
      if (sn) { var kalan = sn - simdiMs() + 4000 + Math.floor(Math.random() * 16000); if (kalan > 0 && kalan < bekle) bekle = kalan; }
      sonra(bekle);
    });
  }
  function izleKur() {
    if (IZ.kuruldu) return; IZ.kuruldu = true;
    IZ.zaman = setTimeout(izle, 9000 + Math.floor(Math.random() * 6000));
    document.addEventListener('visibilitychange', function () { if (!document.hidden) { clearTimeout(IZ.zaman); IZ.zaman = setTimeout(izle, 2500); } });
  }
  izleKur();

  /* ---------------------------------------------------------------- 12.12.2026: Geçmiş seçimler (sgc-)
     İstek (Ercan): "Geçmiş seçimler diye bir başlık olsun; bütün seçim sonuçları liste liste orada görünsün,
     oyuncu tıklayıp o seçimin ayrıntılı sonuçlarına bakabilsin." Veri: secim_arsivi (herkese ortak, sunucuda 10 dk önbellek;
     istemcide 10 dk). Tür süzgeci, gün başlıkları, her satırda tek cümlelik sonuç; dokununca seçimin ekranı
     (aynı saatteki çok illi tekrar/ara seçimler tek satır → haritalı pencere). */
  var G = { veri: null, t: 0, bekleyen: null, filtre: 'tum', acik: false };
  var GF = [['tum', 'Tümü'], ['gen', 'Genel seçim'], ['cb', 'Cumhurbaşkanı'], ['bel', 'Belediye'], ['kur', 'Kurultay']];
  function gTur(gr) { var t = gr.l[0].tur; return t === 'cb' || t === 'cb2' ? 'cb' : t === 'mv' || t === 'mv_ara' ? 'gen' : t === 'bel' ? 'bel' : 'kur'; }
  function gIkon(gr) { var k = gTur(gr); return [k === 'gen' ? 'mv' : k, TIK[k]]; }
  function nok(r) { return '<i style="background:' + renk(r) + '"></i>'; }
  function gOzet(gr) {
    var y = gr.l[0], l = (y.satirlar || []).slice();
    if (gr.l.length > 1) {
      var p = {}; gr.l.forEach(function (z) { var k = (z.satirlar || []).filter(function (x) { return x.kazandi; })[0]; if (!k) return; var a = k.kisa || 'Bağımsız'; p[a] = p[a] || { n: 0, r: k.renk }; p[a].n++; });
      var pl = Object.keys(p).sort(function (a, b) { return p[b].n - p[a].n; }).slice(0, 4);
      return pl.length ? pl.map(function (a) { return nok(p[a].r) + esc(a) + ' ' + p[a].n; }).join(' · ') : gr.l.length + ' il';
    }
    if (y.tur === 'mv' || y.tur === 'mv_ara') {
      l.sort(function (a, b) { return (b.sandalye || 0) - (a.sandalye || 0) || b.oy - a.oy; });
      return l.filter(function (x) { return x.sandalye > 0; }).slice(0, 3).map(function (x) { return nok(x.renk) + esc(x.ad) + ' ' + sayi(x.sandalye); }).join(' · ') + ' sandalye';
    }
    if (y.tur === 'bel' && !y.il) {
      l.sort(function (a, b) { return (b.il || 0) - (a.il || 0) || b.oy - a.oy; });
      return l.filter(function (x) { return x.il > 0; }).slice(0, 3).map(function (x) { return nok(x.renk) + esc(x.ad) + ' ' + sayi(x.il); }).join(' · ') + ' belediye';
    }
    l.sort(function (a, b) { return b.oy - a.oy; });
    var k = l.filter(function (x) { return x.kazandi; })[0];
    if (k) return nok(k.renk) + (y.tur === 'kurultay' ? 'Genel başkan: ' : 'Kazanan: ') + esc(k.ad) + (y.tur !== 'kurultay' ? ' (' + esc(k.kisa || 'Bağımsız') + ')' : '') + ' · %' + yz(k.yuzde);
    if (y.ikinci_tur && l[1]) return 'İkinci tura kaldı: ' + esc(l[0].ad) + ' ve ' + esc(l[1].ad);
    return l[0] ? nok(l[0].renk) + esc(l[0].ad) + ' · %' + yz(l[0].yuzde) : 'Sonuçlandı';
  }
  function gAd(gr) {
    if (gr.l.length > 1) return 'Belediye ' + (gr.l.some(function (y) { return y.ara_neden && y.ara_neden !== 'bel_esitlik'; }) ? 'Ara' : 'Tekrar') + ' Seçimleri · ' + gr.l.length + ' il';
    var y = gr.l[0];
    if (y.tur === 'bel' && y.il) return y.il + ' Belediye Başkanlığı · ' + (y.ara_neden === 'bel_esitlik' ? 'Tekrar Seçimi' : 'Ara Seçim');
    return baslik(y);
  }
  function gGun(t) { try { return new Date(t).toLocaleDateString('tr-TR', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'Europe/Istanbul' }); } catch (_) { return gun(t); } }
  function gCiz(el) {
    var gl = G.veri ? gruplar({ yarislar: G.veri.secimler || [] }) : [];
    var say = {}; gl.forEach(function (x) { var k = gTur(x); say[k] = (say[k] || 0) + 1; });
    var liste = gl.filter(function (x) { return G.filtre === 'tum' || gTur(x) === G.filtre; });
    var ilk = G.acik ? liste : liste.slice(0, 6), sonGun = '';
    var satirlar = ilk.map(function (gr) {
      var i = gl.indexOf(gr), ik = gIkon(gr), g1 = gGun(gr.sonuc_at), bas = g1 !== sonGun ? '<div class="sgc-gun">' + esc(g1) + '</div>' : ''; sonGun = g1;
      return bas + '<button type="button" class="sgc-s" data-sgc="' + i + '"><span class="sgc-ik ' + ik[0] + '" aria-hidden="true">' + ik[1] + '</span><b>' + esc(gAd(gr)) + '</b><span class="sgc-ok" aria-hidden="true">›</span><small>' + gOzet(gr) + '</small></button>';
    }).join('');
    el.innerHTML = '<section class="sgc"><div class="sgc-bas"><h3>Geçmiş seçimler</h3><span>' + (gl.length ? gl.length + ' seçim · dokun, sonucu aç' : '') + '</span></div>' +
      (gl.length ? '<div class="sgc-f" role="tablist">' + GF.filter(function (f) { return f[0] === 'tum' || say[f[0]]; }).map(function (f) {
        return '<button type="button" role="tab" aria-selected="' + (G.filtre === f[0]) + '" class="' + (G.filtre === f[0] ? 'on' : '') + '" data-sgc-f="' + f[0] + '">' + f[1] + (f[0] !== 'tum' ? '<u>' + say[f[0]] + '</u>' : '') + '</button>'; }).join('') + '</div>' : '') +
      (satirlar || '<div class="sgc-bos">' + (G.veri ? 'Henüz sonuçlanan seçim yok. İlk seçimin sonucu burada görünecek.' : 'Yükleniyor…') + '</div>') +
      (liste.length > 6 ? '<button type="button" class="sgc-tum" data-sgc-tum="1">' + (G.acik ? 'Daha az göster' : 'Tümünü göster (' + (liste.length - 6) + ' seçim daha)') + '</button>' : '') + '</section>';
  }
  function gGetir() {
    if (G.veri && Date.now() - G.t < 600000) return Promise.resolve(G.veri);
    if (G.bekleyen) return G.bekleyen;
    var api = typeof API !== 'undefined' ? API : null;
    if (!api || typeof api.rpc !== 'function') return Promise.resolve(null);
    G.bekleyen = Promise.resolve(api.rpc('secim_arsivi')).then(function (v) { G.bekleyen = null; if (v && Array.isArray(v.secimler)) { G.veri = v; G.t = Date.now(); } return G.veri; }, function () { G.bekleyen = null; return G.veri; });
    return G.bekleyen;
  }
  window.secimGecmisi = function (el) {
    if (!el) return;
    stil();
    if (!el._sgcBagli) { el._sgcBagli = true;
      el.addEventListener('click', function (ev) {
        var f = ev.target.closest && ev.target.closest('[data-sgc-f]');
        if (f) { G.filtre = f.getAttribute('data-sgc-f'); G.acik = false; gCiz(el); return; }
        if (ev.target.closest && ev.target.closest('[data-sgc-tum]')) { G.acik = !G.acik; gCiz(el); return; }
        var b = ev.target.closest && ev.target.closest('[data-sgc]'); if (!b || !G.veri) return;
        var kay = { yarislar: G.veri.secimler || [] }, gr = gruplar(kay)[+b.getAttribute('data-sgc')]; if (!gr) return;
        if (gr.l.length > 1) grupAc(gr.sonuc_at, kay); else ac(+gr.l[0].secim_id);
      });
    }
    gCiz(el);
    gGetir().then(function (v) { if (el.isConnected) { if (!v) el.innerHTML = ''; else gCiz(el); } });
  };

  // alt_menu.js Seçim merkezini çizince çağırır: el = arama kutusunun altındaki boş kap
  window.secimSonucVitrini = function (el) {
    if (!el) return;
    stil(); el.classList.add('ssv'); bagla(el);
    if (S.veri) try { ciz(el, S.veri); } catch (_) {}
    dongu(el);
  };
})();
