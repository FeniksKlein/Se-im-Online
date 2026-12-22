/* =====================================================================
   22.12.2026 · GÖREV MASASI + ANKETLER
   Arka uç: sql/zz_20261222_makam_gorev_anket.sql (kurum_anket_*, baro_ym_anket_ac; makam ajandasına yeni makamlar).
   İstek (Ercan): "Genel başkan yardımcısı, Cumhurbaşkanı yardımcısı, belediye başkan yardımcısı, vali yardımcısı,
   ticaret odası başkanı, baro başkanı: bunlara yeni görevler ver. Baronun mahkemeye seçeceği üyeyi baro içinde anketle
   seçebilecekleri bir sistem hazırla. Partilerin kendi içlerinde görüş alabilecekleri, genel başkanın veya onun
   yetkilendirdiği GBY'nin açabileceği bir anket sistemi getir; derneklere de. İl başkanlarına yeni görevler, menüler;
   işleri artsın, menüleri kolaylaşsın. Büyükelçilere yeni menüler, görevler, hizmet alanları."
   - Görev Masası (gorevMasasiAc): kişinin bütün makamları sekme sekme; her makamın kısayolları ve görevleri tek ekranda.
     Görev kartları makam_kurumsal.js'in ajandasıdır (SO_DK.ajandaHtml); form, onay ve kutlama oradan gelir.
   - Anketler (anketlerAc): parti, baro ve dernek anketleri tek listede; oy gizli, değiştirilemez.
     Anket açma: Genel Başkan / anket yetkili yardımcı (parti geneli, yönetim), il başkanı (kendi ili), baro başkanı, dernek yönetimi.
     Genel Başkan aynı ekrandan yardımcılarına "anket yetkisi" verir / geri alır (gby_yetki_ver / gby_yetki_al).
     Baro başkanı "Yüksek Mahkeme üye adayı anketi" açar (baro_ym_anket_ac).
   - Sonucu kimin göreceğini anketi açan seçer (22.12.2026): herkese açık / yalnız yönetim (sql/zz_20261222_anket_sonuc_gorunurluk.sql).
   - Gündem'de kart: oyunu bekleyen anket varsa.
   Sunucu yoksa hiçbir giriş görünmez. Oyuncuya giden hiçbir metinde oyunun web adresi yok.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_GOREV_ANKET) return;

  var S = { yok: false, ozet: null, ozetT: 0, ozetIstek: null, merkez: null, panel: null, rol: 0, sec: {} };

  /* ---------------------------------------------------------------- yardımcılar */
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (e) { return m; } }
  function an() { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (e) { return Date.now(); } }
  function ms(t) { return t ? new Date(t).getTime() : 0; }
  function ts(t) { try { return tarihSaat(t); } catch (e) { return new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } }
  function kalan(m) {
    if (m <= 0) return 'bitti'; var d = Math.floor(m / 60000);
    if (d < 60) return d < 1 ? '1 dakikadan az' : d + ' dk'; var sa = Math.floor(d / 60);
    if (sa < 24) return sa + ' saat' + (d % 60 ? ' ' + (d % 60) + ' dk' : ''); return Math.floor(sa / 24) + ' gün ' + (sa % 24) + ' saat';
  }
  function g(ad) { return typeof window[ad] === 'function' ? window[ad] : null; }
  function modalGovde(m) { return m && m.querySelector('.modal'); }
  function profil() { try { return (D.durum && D.durum.profil) || {}; } catch (e) { return {}; } }
  function yokMu(err) { return /kurum_anket|could not find|404|schema cache/i.test(String(err && err.message)); }
  function sv(p) { return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + p + '</svg>'; }
  var IK = {
    oy: sv('<rect x="3" y="3" width="18" height="18" rx="3"/><path d="M7 12l3 3 7-7"/>'),
    masa: sv('<path d="M12 3 4 7v5c0 4 3.4 7.6 8 9 4.6-1.4 8-5 8-9V7z"/><path d="M9 12l2 2 4-4"/>'),
    ok: sv('<path d="M9 6l6 6-6 6"/>'),
    arti: sv('<path d="M12 5v14M5 12h14"/>')
  };

  function stil() {
    if (document.getElementById('gaStil')) return;
    var s = document.createElement('style'); s.id = 'gaStil';
    s.textContent = [
      '.ga-hero{position:relative;overflow:hidden;border-radius:20px;padding:18px 16px 16px;margin-bottom:12px;color:#fff;background:radial-gradient(120% 100% at 100% 0%,rgba(241,195,91,.30),transparent 60%),linear-gradient(140deg,#2a2140 0%,#1b2452 60%,#16324a 100%);border:1px solid rgba(241,195,91,.30)}',
      '.ga-hero.anket{background:radial-gradient(120% 100% at 100% 0%,rgba(139,108,255,.38),transparent 60%),linear-gradient(140deg,#231a4a 0%,#1b2452 60%,#16324a 100%);border-color:rgba(160,140,255,.35)}',
      '.ga-hero small.ga-ust{display:block;font-size:12.5px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;opacity:.8;margin-bottom:4px}',
      '.ga-hero h2{font-size:21px;line-height:1.2;margin:0 0 6px;font-weight:850;overflow-wrap:anywhere}.ga-hero p{font-size:14.5px;line-height:1.5;margin:0;opacity:.92}',
      '.ga-kpi{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:14px}.ga-kpi div{background:rgba(255,255,255,.09);border-radius:12px;padding:9px 6px;text-align:center;min-width:0}',
      '.ga-kpi b{display:block;font-size:20px;font-weight:850;line-height:1.1;font-variant-numeric:tabular-nums}.ga-kpi small{display:block;font-size:12px;line-height:1.25;opacity:.82;margin-top:3px;overflow-wrap:anywhere}',
      '.ga-dug{display:flex;flex-direction:column;gap:8px;margin-top:14px}',
      '.ga-b{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;box-sizing:border-box;min-height:48px;padding:11px 14px;border-radius:13px;border:0;font:inherit;font-size:15.5px;font-weight:800;line-height:1.25;cursor:pointer;background:#8b6cff;color:#fff;text-align:center;overflow-wrap:anywhere}',
      '.ga-b:active{transform:scale(.985)}.ga-b[disabled]{opacity:.5}',
      '.ga-b.altin{background:linear-gradient(135deg,#f1c35b,#d79a2a);color:#2a1a02}',
      '.ga-b.iki{background:rgba(255,255,255,.08);color:var(--txt,#fff);border:1px solid var(--line2,rgba(255,255,255,.16))}',
      '.ga-b.kir{background:transparent;color:#ff8a8f;border:1px solid rgba(240,69,75,.5)}',
      '.ga-b.kc{min-height:44px;font-size:14.5px;padding:9px 12px}.ga-b svg{width:19px;height:19px;flex:none}',
      '.ga-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:20px 2px 8px}.ga-bas h3{font-size:16.5px;font-weight:850;margin:0}.ga-bas small{font-size:13px;color:var(--mut,#9aa6cc);text-align:right}',
      '.ga-k{display:block;width:100%;box-sizing:border-box;text-align:left;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));border-radius:16px;padding:14px 13px 13px;margin-bottom:10px;color:var(--txt,#fff);font:inherit}',
      '.ga-k.bekle{border-color:rgba(160,140,255,.7);box-shadow:0 0 0 3px rgba(139,108,255,.14)}',
      '.ga-ku{display:flex;align-items:center;gap:7px;flex-wrap:wrap;margin-bottom:9px}',
      '.ga-rz{display:inline-flex;align-items:center;gap:5px;padding:4px 9px;border-radius:999px;font-size:12px;font-weight:800;letter-spacing:.02em;background:rgba(139,108,255,.2);color:#c3b3ff;max-width:100%;overflow-wrap:anywhere}',
      '.ga-rz.baro{background:rgba(241,195,91,.18);color:#f3d48a}.ga-rz.dernek{background:rgba(63,184,166,.18);color:#7fe3d3}.ga-rz.gri{background:rgba(255,255,255,.08);color:var(--mut,#9aa6cc)}.ga-rz.yesil{background:rgba(52,201,138,.18);color:#7fe0b3}.ga-rz.kirmizi{background:rgba(240,69,75,.16);color:#ff9ea3}',
      '.ga-zmn{font-size:13px;font-weight:700;color:var(--txt2,#cfd6ee);font-variant-numeric:tabular-nums;margin-left:auto}',
      '.ga-soru{font-size:17px;font-weight:800;line-height:1.35;margin:0;overflow-wrap:anywhere}.ga-acik{font-size:14.5px;line-height:1.5;color:var(--txt2,#cfd6ee);margin:7px 0 0;overflow-wrap:anywhere}',
      '.ga-alt{display:block;font-size:13px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:8px;overflow-wrap:anywhere}',
      '.ga-ops{display:flex;flex-direction:column;gap:8px;margin-top:12px}',
      '.ga-op{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:50px;padding:10px 12px;border-radius:13px;border:1px solid var(--line2,rgba(255,255,255,.16));background:var(--panel2,rgba(255,255,255,.05));color:var(--txt,#fff);font:inherit;font-size:15.5px;font-weight:700;line-height:1.3;text-align:left;cursor:pointer;overflow-wrap:anywhere}',
      '.ga-op i{flex:none;width:22px;height:22px;border-radius:50%;border:2px solid rgba(190,200,235,.55);box-sizing:border-box;display:block}',
      '.ga-op[aria-pressed=true]{border-color:#8b6cff;background:rgba(139,108,255,.18)}.ga-op[aria-pressed=true] i{border-color:#a893ff;background:radial-gradient(circle,#a893ff 0 45%,transparent 50%)}',
      '.ga-op>span{min-width:0;flex:1}',
      '.ga-ip{display:block;font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:8px;overflow-wrap:anywhere}',
      '.ga-son{margin-top:12px;display:flex;flex-direction:column;gap:9px}',
      '.ga-cub{position:relative;border-radius:11px;background:rgba(255,255,255,.06);overflow:hidden;min-height:44px;display:flex;align-items:center}',
      '.ga-cub em{position:absolute;left:0;top:0;bottom:0;background:rgba(139,108,255,.32);border-radius:11px 0 0 11px}.ga-cub.kazan em{background:rgba(241,195,91,.38)}',
      '.ga-cub div{position:relative;display:flex;align-items:center;justify-content:space-between;gap:10px;width:100%;padding:9px 11px;font-size:14.5px;line-height:1.3}',
      '.ga-cub div span{min-width:0;overflow-wrap:anywhere;font-weight:700}.ga-cub div b{flex:none;font-variant-numeric:tabular-nums;font-weight:850;white-space:nowrap}',
      '.ga-cub .ben{display:inline-block;margin-left:6px;font-size:11.5px;font-weight:800;padding:2px 7px;border-radius:999px;background:rgba(52,201,138,.22);color:#8fe6bd;white-space:nowrap}',
      '.ga-bos{padding:16px 14px;border-radius:14px;border:1px dashed var(--line2,rgba(255,255,255,.16));color:var(--mut,#9aa6cc);font-size:14.5px;line-height:1.5;text-align:center;margin-bottom:10px}',
      '.ga-f label{display:block;font-size:15px;font-weight:700;margin:14px 0 6px;color:var(--txt,#fff)}.ga-f small.ip{display:block;font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc);margin-top:5px}',
      '.ga-f input[type=text],.ga-f select,.ga-f textarea{display:block;width:100%;min-width:0;box-sizing:border-box;padding:13px 14px;border-radius:12px;background:var(--bg,#0b1026);border:1px solid var(--line2,rgba(255,255,255,.16));color:var(--txt,#fff);font:inherit;font-size:16px;line-height:1.4;outline:none;color-scheme:dark}',
      '.ga-f select option{background:#141a38;color:#fff}.ga-f textarea{min-height:84px;resize:vertical}.ga-f input::placeholder,.ga-f textarea::placeholder{color:rgba(190,200,235,.55)}',
      '.ga-f input:focus,.ga-f select:focus,.ga-f textarea:focus{border-color:#8b6cff}',
      '.ga-f .ga-secenek{margin-bottom:8px}',
      '.ga-f label.ga-tik{display:flex;align-items:center;gap:10px;min-height:52px;padding:9px 12px;border-radius:13px;border:1px solid var(--line2,rgba(255,255,255,.12));background:var(--panel2,rgba(255,255,255,.05));margin:0 0 8px;font-weight:400;cursor:pointer}',
      '.ga-f label.ga-tik input{width:22px;height:22px;flex:none;margin:0;accent-color:#8b6cff}.ga-f label.ga-tik>span{min-width:0;flex:1}.ga-f label.ga-tik b{display:block;font-size:15.5px;overflow-wrap:anywhere}.ga-f label.ga-tik small{display:block;font-size:13px;color:var(--mut,#9aa6cc);overflow-wrap:anywhere}',
      '.ga-h3{font-size:19px;font-weight:850;line-height:1.25;margin:0;overflow-wrap:anywhere}.ga-p{font-size:14.5px;line-height:1.5;color:var(--mut,#9aa6cc);margin:6px 0 0}',
      '.ga-sat{display:flex;align-items:center;gap:10px;padding:10px 0;border-top:1px solid var(--line,rgba(255,255,255,.08))}.ga-sat:first-of-type{border-top:0}',
      '.ga-sat>span{min-width:0;flex:1}.ga-sat b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.ga-sat small{display:block;font-size:13px;color:var(--mut,#9aa6cc);overflow-wrap:anywhere}',
      '.ga-sat button{flex:none;min-height:44px;padding:0 13px;border-radius:11px;border:1px solid var(--line2,rgba(255,255,255,.16));background:transparent;color:var(--txt,#fff);font:inherit;font-size:14px;font-weight:800;cursor:pointer}',
      '.ga-sat button.on{background:rgba(52,201,138,.16);border-color:rgba(52,201,138,.6);color:#8fe6bd}',
      '.ga-tab{display:flex;gap:6px;overflow-x:auto;scrollbar-width:none;margin:0 0 12px;padding-bottom:2px}.ga-tab::-webkit-scrollbar{display:none}',
      '.ga-tab button{flex:none;max-width:78vw;min-height:44px;padding:0 15px;border-radius:999px;border:1px solid var(--line2,rgba(255,255,255,.14));background:transparent;color:var(--mut,#9aa6cc);font:inherit;font-size:14.5px;font-weight:800;cursor:pointer;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}',
      '.ga-tab button.aktif{background:linear-gradient(135deg,#f1c35b,#d79a2a);border-color:#e0ad45;color:#2a1a02}',
      '.ga-rol{border-radius:16px;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));padding:14px 13px;margin-bottom:12px}',
      '.ga-rol small.ga-ust{display:block;font-size:12.5px;font-weight:800;letter-spacing:.06em;text-transform:uppercase;color:var(--gold2,#e8cf8f)}.ga-rol h3{font-size:18px;font-weight:850;line-height:1.25;margin:3px 0 0;overflow-wrap:anywhere}',
      '.ga-rol p{font-size:14.5px;line-height:1.5;color:var(--txt2,#cfd6ee);margin:7px 0 0}',
      '.ga-kisa{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:12px}',
      '.ga-kisa button{display:flex;align-items:center;justify-content:space-between;gap:6px;min-height:52px;padding:9px 11px;border-radius:13px;border:1px solid var(--line2,rgba(255,255,255,.14));background:var(--panel2,rgba(255,255,255,.05));color:var(--txt,#fff);font:inherit;font-size:14.5px;font-weight:800;line-height:1.25;text-align:left;cursor:pointer;min-width:0}',
      '.ga-kisa button span{min-width:0;overflow-wrap:anywhere}.ga-kisa button svg{width:16px;height:16px;flex:none;opacity:.6}',
      '@media (max-width:339px){.ga-kisa{grid-template-columns:1fr}}',
      '#gaGundem:empty{display:none}',
      '.ga-g{display:flex;align-items:center;gap:11px;width:100%;box-sizing:border-box;min-height:60px;margin:4px 0 12px;padding:10px 12px;border-radius:18px;border:1px solid rgba(160,140,255,.4);background:linear-gradient(140deg,#231a4a,#1b2452);color:#fff;font:inherit;text-align:left;cursor:pointer}',
      '.ga-g .ga-gi{flex:none;width:40px;height:40px;border-radius:12px;display:grid;place-items:center;background:rgba(139,108,255,.3);color:#d6ccff}.ga-g .ga-gi svg{width:22px;height:22px}',
      '.ga-g>span:nth-child(2){flex:1;min-width:0}.ga-g b{display:block;font-size:15px;line-height:1.3;overflow-wrap:anywhere}.ga-g small{display:block;font-size:13px;line-height:1.35;opacity:.82;overflow-wrap:anywhere}',
      '.ga-g .ga-go{flex:none;font-size:13px;font-weight:850;padding:7px 11px;border-radius:999px;background:#8b6cff;white-space:nowrap}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- özet (Gündem kartı + menü) */
  function ozetAl(zorla) {
    if (S.yok) return Promise.resolve(null);
    if (!zorla && S.ozet && Date.now() - S.ozetT < 300000) return Promise.resolve(S.ozet);
    if (S.ozetIstek) return S.ozetIstek;
    S.ozetIstek = rpc('kurum_anket_ozet').then(function (v) { S.ozet = v || {}; S.ozetT = Date.now(); S.ozetIstek = null; gundemTazele(); return S.ozet; },
      function (err) { S.ozetIstek = null; if (yokMu(err)) S.yok = true; return null; });
    return S.ozetIstek;
  }
  function gundemHtml() {
    var o = S.ozet, kz = ''; if (!o) return '';
    // 22.12.2026: Cumhurbaşkanlığı Kriz Masası kartı (kriz_masasi.js çizer; veri aynı özetten gelir)
    try { if (o.kriz && window.SO_KRIZ_MASASI) kz = window.SO_KRIZ_MASASI.gundemKart(o.kriz) || ''; } catch (_) {}
    if (!(o.bekleyen > 0)) return kz;
    return kz + '<button type="button" class="ga-g" data-ga-g="anket"><span class="ga-gi">' + IK.oy + '</span><span><b>' + (o.bekleyen === 1 ? 'Oyunu bekleyen bir anket var' : 'Oyunu bekleyen ' + o.bekleyen + ' anket var') +
      '</b><small>' + (o.ornek ? '“' + esc(o.ornek) + '”' : 'Derneğinin oylaması seni bekliyor') + '</small></span><span class="ga-go">Oy ver</span></button>';
  }
  function gundemTazele() {
    var y = document.getElementById('gaGundem'); if (!y) return;
    var h = gundemHtml(); if (y.getAttribute('data-h') === String(h.length)) return;
    stil(); y.innerHTML = h; y.setAttribute('data-h', String(h.length));
  }
  var eskiGundem = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ''; try { once = typeof eskiGundem === 'function' ? eskiGundem.apply(this, arguments) || '' : ''; } catch (_) {}
    if (S.yok) return once;
    try { stil(); ozetAl(false); var h = gundemHtml(); return once + '<div id="gaGundem" data-h="' + h.length + '">' + h + '</div>'; } catch (_) { return once; }
  };

  /* ================================================================ ANKETLER */
  function hepsi(v) {
    var l = [];
    (v.acik || []).concat(v.biten || []).forEach(function (a) {
      l.push({ k: 'kurum', id: a.id, a: a, renk: a.kurum === 'baro' ? 'baro' : '', etiket: a.kurum_ad || (a.kurum === 'baro' ? 'Baro' : 'Parti'),
        kapsam: a.tur === 'ym_uye' ? 'Yüksek Mahkeme üye adayı' : a.kapsam === 'il' ? (a.il || 'İl') + ' il anketi' : a.kapsam === 'yonetim' ? 'Yönetim anketi' : a.kurum === 'baro' ? 'Bütün avukatlar' : 'Bütün üyeler' });
    });
    (v.dernek || []).forEach(function (d) {
      (d.oylamalar || []).forEach(function (x) { l.push({ k: 'dernek', id: x.id, dernek: d.id, a: x, renk: 'dernek', etiket: d.ad, kapsam: x.kapsam === 'yk' ? 'Yönetim kurulu oylaması' : 'Üye oylaması' }); });
    });
    return l;
  }
  function oyBekler(x) { return !x.a.bitti && x.a.oyum == null && !x.a.engel; }
  function sonucHtml(x) {
    var a = x.a, say = a.sayim, top = 0, enc = 0, i;
    if (!say && a.sonuc_kapali) {
      return '<small class="ga-ip">' + (a.engel ? esc(a.engel) + ' ' : a.oyum != null ? 'Oyun kaydedildi: <b>' + esc(a.secenekler[a.oyum - 1] || '') + '</b>. ' : '') + 'Bu anketin sonucunu yalnız yönetim görür.</small>';
    }
    if (!say) {
      return '<small class="ga-ip">' + (a.engel ? esc(a.engel) : a.oyum != null ? 'Oyun kaydedildi: <b>' + esc(a.secenekler[a.oyum - 1] || '') + '</b>. Sonuçlar anket bitince açıklanır.' : 'Sonuçlar anket bitince açıklanır.') + '</small>';
    }
    for (i = 0; i < say.length; i++) { top += +say[i] || 0; if ((+say[i] || 0) > enc) enc = +say[i] || 0; }
    return '<div class="ga-son">' + a.secenekler.map(function (s, n) {
      var c = +say[n] || 0, yz = top ? Math.round(100 * c / top) : 0;
      return '<div class="ga-cub' + (a.bitti && top > 0 && c === enc ? ' kazan' : '') + '"><em style="width:' + yz + '%"></em><div><span>' + esc(s) + (a.oyum === n + 1 ? '<i class="ben">senin oyun</i>' : '') + '</span><b>' + c + ' · %' + yz + '</b></div></div>';
    }).join('') + '</div>' + (a.engel && !a.bitti ? '<small class="ga-ip">' + esc(a.engel) + '</small>' : '');
  }
  // ym_uye (Yüksek Mahkeme aday anketi) seçime girmez: sonucu bitince herkese açıklanır
  function gorunurluk(a) {
    if (a.tur === 'ym_uye' || a.sonuc_kapali == null) return '';
    return '<span class="ga-rz ' + (a.sonuc_kapali ? 'kirmizi' : 'yesil') + '">' + (a.sonuc_kapali ? 'Sonuç: yalnız yönetim' : 'Sonuç: herkese açık') + '</span>';
  }
  function kartHtml(x) {
    var a = x.a, an_ = x.k + ':' + x.id, bek = oyBekler(x), sec = S.sec[an_] || 0;
    var h = '<div class="ga-k' + (bek ? ' bekle' : '') + '" data-ga-kart="' + esc(an_) + '"' + (x.dernek ? ' data-ga-dernek="' + Number(x.dernek) + '"' : '') + '>' +
      '<div class="ga-ku"><span class="ga-rz ' + x.renk + '">' + esc(x.etiket) + '</span><span class="ga-rz gri">' + esc(x.kapsam) + '</span>' + gorunurluk(a) +
      '<span class="ga-zmn">' + (a.bitti ? 'Bitti · ' + esc(ts(a.bit)) : 'Kalan: ' + esc(kalan(ms(a.bit) - an()))) + '</span></div>' +
      '<h4 class="ga-soru">' + esc(a.soru) + '</h4>' + (a.aciklama ? '<p class="ga-acik">' + esc(a.aciklama) + '</p>' : '');
    if (bek) {
      h += '<div class="ga-ops">' + a.secenekler.map(function (s, n) {
        return '<button type="button" class="ga-op" data-ga-op="' + (n + 1) + '" aria-pressed="' + (sec === n + 1 ? 'true' : 'false') + '"><i></i><span>' + esc(s) + '</span></button>';
      }).join('') + '</div><button type="button" class="ga-b" data-ga-oy style="margin-top:10px"' + (sec ? '' : ' disabled') + '>Oyumu kullan</button>' +
        '<small class="ga-ip">Oyun gizlidir; kime oy verdiğini kimse göremez. Verilen oy sonradan değiştirilemez.' + (a.sonuc_kapali ? ' Bu anketin sonucunu yalnız yönetim görür.' : a.gizli ? '' : ' Oyunu kullanınca sonucu görürsün.') + '</small>' +
        (a.sayim ? '<small class="ga-ip"><b>Şu ana kadarki sonuç</b>' + (a.sonuc_kapali ? ' (yalnız yönetim görür)' : '') + '</small>' + sonucHtml(x) : '');
    } else h += sonucHtml(x);
    h += '<small class="ga-alt">' + (a.acan ? 'Açan: ' + esc((a.acan_unvan ? a.acan_unvan + ' ' : '') + a.acan) + ' · ' : '') + (+a.toplam || 0) + ' oy' + (a.gizli && !a.bitti ? ' · sonuç bitince açıklanır' : '') + '</small>';
    if (x.k === 'kurum' && a.benim && !a.bitti) h += '<button type="button" class="ga-b iki kc" data-ga-kapat style="margin-top:10px">' + ((+a.toplam || 0) === 0 ? 'Anketi geri çek' : a.tur === 'ym_uye' ? 'Aday anketi süresi dolunca biter' : 'Anketi şimdi bitir') + '</button>';
    return h + '</div>';
  }
  function acabilirler(v) {
    var l = [], p = v.parti, b = v.baro;
    if (p && p.yetkili) { l.push(['parti|uye', p.kisa + ': bütün üyeler']); l.push(['parti|yonetim', p.kisa + ': yönetim (yardımcılar ve il başkanları)']); }
    if (p && p.il_baskani) l.push(['parti|il', p.kisa + ': ' + p.il_baskani.il + ' ilindeki üyeler']);
    if (b && b.baskan) l.push(['baro|uye', (b.ad || 'Baro') + ': bütün avukatlar']);
    (v.dernek || []).forEach(function (d) { if (d.acabilir) { l.push(['dernek|' + d.id + '|uye', d.ad + ': bütün üyeler']); l.push(['dernek|' + d.id + '|yk', d.ad + ': yönetim kurulu']); } });
    return l;
  }
  function ymHtml(v) {
    var b = v.baro; if (!b || !b.ym) return '';
    var y = b.ym, h = '<div class="ga-bas"><h3>Yüksek Mahkeme’de Baro koltuğu</h3></div><div class="ga-k">';
    h += '<div class="ga-ku"><span class="ga-rz baro">' + esc(b.ad || 'Baro') + '</span><span class="ga-rz ' + (y.koltuk_dolu ? 'yesil' : 'kirmizi') + '">' + (y.koltuk_dolu ? 'Koltuk dolu' : 'Koltuk boş') + '</span></div>';
    h += '<p class="ga-acik" style="margin-top:0">' + (y.koltuk_dolu ? 'Şu anki üye: <b>' + esc(y.uye || '') + '</b>' + (y.gorev_bit ? ' · görev bitişi ' + esc(ts(y.gorev_bit)) : '') + '.'
      : 'Baroya ait 2. üyelik boş.' + (y.sure_son ? ' Atama için son saat: <b>' + esc(ts(y.sure_son)) + '</b>.' : '')) + '</p>';
    h += '<p class="ga-acik">' + (y.belirlenen ? 'Avukatların anketle belirlediği aday: <b>' + esc(y.belirlenen.ad) + '</b> (' + (+y.belirlenen.oy || 0) + ' oy). Koltuk boşaldığı an kendiliğinden atanır.'
      : 'Henüz anketle belirlenmiş bir aday yok.') + '</p>';
    if (b.baskan) {
      h += '<button type="button" class="ga-b altin" data-ga-ana="ym" style="margin-top:12px"' + (y.acik_anket ? ' disabled' : '') + '>' + (y.acik_anket ? 'Aday anketi sürüyor' : 'Aday anketi aç') + '</button>' +
        '<small class="ga-ip">Adayları sen seçersin, baroya kayıtlı avukatlar oy verir. En çok oyu alan Baro’nun adayı olur: koltuk boşsa hemen, doluysa boşaldığı an atanır. Eşitlik çıkarsa karar senindir.</small>';
    } else h += '<small class="ga-ip">Baro başkanı aday anketi açtığında oyunu bu ekrandan kullanırsın.</small>';
    return h + '</div>';
  }
  function yetkiHtml(v) {
    var p = v.parti; if (!p || !p.genel_baskan) return '';
    var l = p.yardimcilar || [];
    return '<div class="ga-bas"><h3>Anket yetkisi</h3><small>Genel başkan yardımcıların</small></div><div class="ga-k">' +
      (l.length ? l.map(function (y) {
        return '<div class="ga-sat"><span><b>' + esc(y.ad || y.kad) + '</b><small>' + esc(y.gorev ? y.gorev + ' Genel Başkan Yardımcısı' : 'Genel Başkan Yardımcısı') + (y.yetkili ? ' · anket açabilir' : '') + '</small></span>' +
          '<button type="button" class="' + (y.yetkili ? 'on' : '') + '" data-ga-yetki="' + esc(y.kad) + '" data-ga-var="' + (y.yetkili ? '1' : '0') + '">' + (y.yetkili ? 'Geri al' : 'Yetki ver') + '</button></div>';
      }).join('') : '<p class="ga-acik" style="margin:0">Henüz genel başkan yardımcın yok. Yardımcı atadığında ona anket açma yetkisi verebilirsin.</p>') +
      '<small class="ga-ip">Parti geneli anketi sen ve yetki verdiğin yardımcılar açar. İl başkanları yalnız kendi illerindeki üyelere anket açabilir.</small></div>';
  }
  /* ---------------------------------------------------------------- 22.12.2026: kurum kararı (sql/zz_20261222_kurum_karar.sql)
     Anket bitince kurumun başkanı sonucu uygular ya da uygulamaz; Baro'nun taban ücret anketi uygulanırsa sunucu alt sınırı kendisi işletir. */
  function para(n) { return Number(n || 0).toLocaleString('tr-TR') + ' ₺'; }
  function kararAl() { return rpc('kurum_karar_merkez').then(function (k) { S.karar = k || null; }, function () { S.karar = null; }); }
  function enCoklar(b) { var e = Math.max.apply(null, b.sayim), l = []; b.sayim.forEach(function (c, i) { if (c === e) l.push(i + 1); }); return l; }
  function kurumRenk(k) { return k === 'baro' ? 'baro' : k === 'dernek' ? 'dernek' : ''; }
  function kararBekleyenHtml() {
    var l = (S.karar && S.karar.bekleyen) || []; if (!l.length) return '';
    return '<div class="ga-bas"><h3>Kararını bekleyenler</h3><small>' + l.length + ' sonuç</small></div>' + l.map(function (b) {
      var kz = enCoklar(b), an_ = b.kaynak + ':' + b.id, esit = kz.length > 1, sec = esit ? (S.kararSec || {})[an_] || 0 : kz[0];
      return '<div class="ga-k bekle" data-ga-karar="' + esc(an_) + '"><div class="ga-ku"><span class="ga-rz ' + kurumRenk(b.kurum) + '">' + esc(b.kurum_ad) + '</span><span class="ga-zmn">Son: ' + esc(ts(b.son)) + '</span></div>' +
        '<h4 class="ga-soru">' + esc(b.soru) + '</h4>' + sonucHtml({ a: { secenekler: b.secenekler, sayim: b.sayim, bitti: true } }) +
        (esit ? '<small class="ga-ip">Sonuç eşit çıktı. Uygulanacak seçeneği sen belirle:</small><div class="ga-ops">' + kz.map(function (n) {
          return '<button type="button" class="ga-op" data-ga-ksec="' + n + '" aria-pressed="' + (sec === n) + '"><i></i><span>' + esc(b.secenekler[n - 1]) + '</span></button>'; }).join('') + '</div>' : '') +
        '<small class="ga-ip">' + (b.etki === 'avukat_taban' ? 'Uygularsan yeni avukatlık teklifleri bu tutarın altında verilemez.' : 'Uygularsan sonuç kurumun resmî kararı olarak yayımlanır.') + ' İki durumda da ilgili üyelere bildirim gider; karar sonradan değiştirilemez.</small>' +
        '<div class="ga-dug"><button type="button" class="ga-b altin" data-ga-kver="1"' + (sec ? '' : ' disabled') + '>Sonucu uygula</button><button type="button" class="ga-b iki" data-ga-kver="0">Uygulanmasın</button></div></div>';
    }).join('');
  }
  function kararlarHtml(v) {
    var k = S.karar; if (!k) return '';
    var h = '', tb = k.taban || {}, l = k.kararlar || [];
    if (v.baro) h += '<div class="ga-bas"><h3>Avukatlık taban ücreti</h3></div><div class="ga-k"><h4 class="ga-soru">' + (tb.tutar > 0 ? 'En az ' + para(tb.tutar) : 'Henüz belirlenmedi') + '</h4>' +
      '<p class="ga-acik">' + (tb.tutar > 0 ? 'Avukatlar bu tutarın altında teklif veremez, müvekkiller altında karşı teklif sunamaz.' : 'Baro başkanı taban ücret anketinin sonucunu uyguladığında yürürlüğe girer.') + ' Baro görevlendirmeleri, bakanlık avukatlığı ve danışmanlık sözleşmeleri bu kuralın dışındadır.</p>' +
      (tb.baskan ? '<button type="button" class="ga-b iki" data-ga-ana="taban" style="margin-top:12px">Taban ücret anketi aç</button><small class="ga-ip">Tutarlar ' + para(tb.en_az) + ' ile ' + para(tb.en_cok) + ' arasında olabilir.</small>' : '') + '</div>';
    if (l.length) h += '<div class="ga-bas"><h3>Kurum kararları</h3><small>son iki ay</small></div>' + l.map(function (x) {
      return '<div class="ga-k"><div class="ga-ku"><span class="ga-rz ' + kurumRenk(x.kurum) + '">' + esc(x.kurum_ad) + '</span><span class="ga-rz ' + (x.uygula ? 'yesil' : 'gri') + '">' + (x.uygula ? 'Uygulandı' : 'Uygulanmadı') + '</span></div>' +
        '<h4 class="ga-soru">' + esc(x.soru) + '</h4>' + (x.uygula ? '<p class="ga-acik">Karar: <b>' + esc(x.secenek) + '</b></p>' : '') +
        '<small class="ga-alt">' + esc((x.unvan ? x.unvan + ' ' : '') + (x.veren || '')) + ' · ' + esc(ts(x.zaman)) + '</small></div>'; }).join('');
    return h;
  }
  function kararVer(kart, b) {
    var p = kart.getAttribute('data-ga-karar').split(':'), uyg = b.getAttribute('data-ga-kver') === '1';
    var x = ((S.karar && S.karar.bekleyen) || []).find(function (z) { return z.kaynak === p[0] && z.id === +p[1]; }); if (!x) return;
    var kz = enCoklar(x), sec = kz.length > 1 ? (S.kararSec || {})[p.join(':')] : kz[0]; if (uyg && !sec) return;
    onayla(uyg ? 'Sonuç uygulansın mı?' : 'Sonuç uygulanmasın mı?', uyg ? 'Karar: ' + x.secenekler[sec - 1] + '. Hemen yürürlüğe girer ve üyelere bildirilir.' : 'Anket sonucu uygulanmayacak ve üyelere bildirilecek.', uyg ? 'Uygula' : 'Uygulanmasın', !uyg).then(function (e) {
      if (!e) return;
      calistir(b, function () { return rpc('kurum_karar_ver', { p_kaynak: p[0], p_id: +p[1], p_uygula: uyg, p_secenek: uyg ? sec : null }); }, uyg ? 'Karar yürürlüğe girdi.' : 'Karar kaydedildi.')
        .then(function (r) { S.karar = r; var kap = document.getElementById('gaAnket'); if (kap && S.merkez) anketCiz(kap, S.merkez); }).catch(function () {});
    });
  }
  function tabanPencere() {
    var tb = S.karar && S.karar.taban; if (!tb || !tb.baskan) return;
    stil();
    var sure = (S.merkez && S.merkez.ayar && S.merkez.ayar.sureler) || [12, 24, 48, 72];
    var m = modal('<div class="ga-f"><h3 class="ga-h3">Taban ücret anketi</h3><p class="ga-p">Avukatların oylayacağı tutarları yaz (2–6 tutar). Her tutar ' + para(tb.en_az) + ' ile ' + para(tb.en_cok) + ' arasında olmalı.</p>' +
      '<label>Tutarlar (₺)</label>' + [1, 2, 3, 4, 5, 6].map(function (i) { return '<input type="text" inputmode="numeric" class="ga-secenek" data-ga-tutar maxlength="9" autocomplete="off" aria-label="' + i + '. tutar" placeholder="' + i + '. tutar' + (i > 2 ? ' (isteğe bağlı)' : '') + '">'; }).join('') +
      '<label for="gaTabanSure">Anket süresi</label><select id="gaTabanSure">' + sure.map(function (s) { return '<option value="' + s + '"' + (s === 48 ? ' selected' : '') + '>' + s + ' saat</option>'; }).join('') + '</select></div>' +
      '<button type="button" class="ga-b altin" id="gaTabanGonder" style="margin-top:14px">Anketi aç</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#gaTabanGonder').onclick = function () {
      var l = [].map.call(md.querySelectorAll('[data-ga-tutar]'), function (i) { return +i.value.replace(/[^0-9]/g, ''); }).filter(Boolean);
      if (l.length < 2) return tst('En az 2 tutar yaz.', true);
      if (l.some(function (x) { return x < tb.en_az || x > tb.en_cok; })) return tst('Tutarlar ' + para(tb.en_az) + ' ile ' + para(tb.en_cok) + ' arasında olmalı.', true);
      calistir(this, function () { return rpc('baro_taban_anket_ac', { p_tutarlar: l, p_saat: +md.querySelector('#gaTabanSure').value }); }, 'Anket açıldı; avukatlara bildirim gönderildi.')
        .then(function (r) { modalKapat(); anketTazele(r); }).catch(function () {});
    };
  }
  function anketCiz(kap, v) {
    S.merkez = v;
    var l = hepsi(v), bek = l.filter(oyBekler), acik = l.filter(function (x) { return !x.a.bitti && !oyBekler(x); }), biten = l.filter(function (x) { return x.a.bitti; });
    biten.sort(function (a, b) { return ms(b.a.bit) - ms(a.a.bit); });
    var ac = acabilirler(v), uye = !!(v.parti || v.baro || (v.dernek || []).length);
    var h = '<div class="ga-hero anket"><small class="ga-ust">Parti · Baro · Dernek</small><h2>Anketler</h2><p>Üyesi olduğun kurumlar sana soruyor, sen oyunla yön veriyorsun. Oy gizlidir: kimin hangi seçeneği işaretlediği görünmez, yalnız toplamlar görünür. Toplamları herkesin mi yoksa yalnız yönetimin mi göreceğini anketi açan belirler.</p>' +
      (ac.length ? '<div class="ga-dug"><button type="button" class="ga-b" data-ga-ana="ac">' + IK.arti + 'Anket aç</button></div>' : '') + '</div>';
    if (!uye) h += '<div class="ga-bos">Anketler bir partinin, baronun ya da derneğin üyelerine açılır. Bir partiye ya da derneğe katıldığında oradaki anketler burada görünür.</div>';
    h += kararBekleyenHtml();
    h += '<div class="ga-bas"><h3>Oyunu bekleyenler</h3><small>' + bek.length + ' anket</small></div>' +
      (bek.length ? bek.map(kartHtml).join('') : '<div class="ga-bos">Şu an oyunu bekleyen bir anket yok.' + (ac.length ? ' İstersen yukarıdan yeni bir anket açabilirsin.' : '') + '</div>');
    if (acik.length) h += '<div class="ga-bas"><h3>Süren anketler</h3><small>oy kullandıkların ve izlediklerin</small></div>' + acik.map(kartHtml).join('');
    h += ymHtml(v) + kararlarHtml(v) + yetkiHtml(v);
    if (biten.length) h += '<div class="ga-bas"><h3>Sonuçlananlar</h3><small>son iki hafta</small></div>' + biten.map(kartHtml).join('');
    kap.innerHTML = h;
  }
  function anketYukle() {
    var kap = document.getElementById('gaAnket'); if (!kap) return Promise.resolve();
    return Promise.all([rpc('kurum_anket_merkez'), kararAl()]).then(function (r) { var v = r[0], k2 = document.getElementById('gaAnket'); if (k2) anketCiz(k2, v || {}); },
      function (err) { if (yokMu(err)) S.yok = true; var k2 = document.getElementById('gaAnket'); if (k2) k2.innerHTML = '<div class="ga-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  function anketTazele(v) {
    ozetAl(true);
    var kap = document.getElementById('gaAnket');
    if (kap && v && (v.acik || v.biten)) { anketCiz(kap, v); return Promise.resolve(); }
    if (kap) return anketYukle();
    if (document.getElementById('gaMasa')) return masaYukle();
    return Promise.resolve();
  }
  window.anketlerEkrani = function () {
    stil();
    iskelet('Anketler', '<div id="gaAnket"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    anketYukle();
  };
  window.anketlerAc = function () { try { if (typeof modalKapat === 'function') modalKapat(); } catch (e) {} ekranAc(window.anketlerEkrani); };

  function calistir(b, is, basari) {
    if (b) b.disabled = true;
    return is().then(function (r) { if (b) b.disabled = false; if (basari) tst(basari); return r; }, function (err) { if (b) b.disabled = false; tst(hataYaz(err), true); throw err; });
  }
  function oyVer(kart, b) {
    var an_ = kart.getAttribute('data-ga-kart'), p = an_.split(':'), sec = S.sec[an_]; if (!sec) return;
    var is = p[0] === 'dernek' ? function () { return rpc('dernek_oylama_oy', { p_id: +p[1], p_secenek: sec }).then(function () { return null; }); }
                               : function () { return rpc('kurum_anket_oyla', { p_id: +p[1], p_secenek: sec }); };
    calistir(b, is, 'Oyun kaydedildi.').then(function (v) { delete S.sec[an_]; anketTazele(v); }).catch(function () {});
  }
  function kapat(kart, b) {
    var p = kart.getAttribute('data-ga-kart').split(':'), x = hepsi(S.merkez || {}).find(function (z) { return z.k === 'kurum' && z.id === +p[1]; });
    if (!x) return;
    if (x.a.tur === 'ym_uye' && (+x.a.toplam || 0) > 0) return tst('Oy kullanılmaya başlanan aday anketi erken bitirilemez.', true);
    var bos = (+x.a.toplam || 0) === 0;
    onayla(bos ? 'Anket geri çekilsin mi?' : 'Anket şimdi bitirilsin mi?', bos ? 'Henüz oy kullanılmadı; anket listeden kalkar.' : 'Oy verme kapanır ve sonuç bu hâliyle kesinleşir.', bos ? 'Geri çek' : 'Şimdi bitir', true).then(function (e) {
      if (!e) return;
      calistir(b, function () { return rpc('kurum_anket_kapat', { p_id: +p[1] }); }, bos ? 'Anket geri çekildi.' : 'Anket bitirildi; sonuç birkaç dakika içinde kesinleşir.').then(anketTazele).catch(function () {});
    });
  }
  function yetkiDegis(b) {
    var kad = b.getAttribute('data-ga-yetki'), varmi = b.getAttribute('data-ga-var') === '1';
    calistir(b, function () { return varmi ? rpc('gby_yetki_al', { p_kad: kad, p_yetki: 'anket' }) : rpc('gby_yetki_ver', { p_kad: kad, p_yetki: 'anket', p_gunluk_limit: null }); },
      varmi ? 'Anket yetkisi geri alındı.' : 'Anket yetkisi verildi.').then(function () { anketTazele(null); }).catch(function () {});
  }

  /* ---------------------------------------------------------------- anket açma penceresi */
  function anketAcPencere(onSecim) {
    var v = S.merkez;
    if (!v) { rpc('kurum_anket_merkez').then(function (r) { S.merkez = r || {}; anketAcPencere(onSecim); }, function (err) { tst(hataYaz(err), true); }); return; }
    var ac = acabilirler(v);
    if (!ac.length) return tst('Anket açma yetkin yok. Parti geneli anketi Genel Başkan ve yetki verdiği yardımcılar, il anketini il başkanı, baro anketini baro başkanı, dernek oylamasını dernek yönetimi açar.', true);
    stil();
    var ay = v.ayar || {}, sure = ay.sureler || [12, 24, 48, 72];
    var m = modal('<div class="ga-f"><h3 class="ga-h3">Anket aç</h3><p class="ga-p">Sorunu yaz, seçenekleri belirle. Üyelere bildirim gider; oylar gizli kullanılır.</p>' +
      '<label for="gaKime">Kime soruyorsun?</label><select id="gaKime">' + ac.map(function (a) { return '<option value="' + esc(a[0]) + '"' + (a[0] === onSecim ? ' selected' : '') + '>' + esc(a[1]) + '</option>'; }).join('') + '</select>' +
      '<label for="gaSoru">Soru</label><input type="text" id="gaSoru" maxlength="200" autocomplete="off" placeholder="Örn. Yerel seçimde ittifak yapalım mı?">' +
      '<div id="gaAcikKap"><label for="gaAcik">Açıklama (isteğe bağlı)</label><textarea id="gaAcik" maxlength="500" placeholder="Üyelerin karar verirken bilmesi gereken kısa bilgi"></textarea></div>' +
      '<label>Seçenekler</label><div id="gaSecler"></div>' +
      '<button type="button" class="ga-b iki kc" id="gaSecEkle">' + IK.arti + 'Seçenek ekle</button>' +
      '<button type="button" class="ga-b iki kc" id="gaHazir" style="margin-top:8px">Evet · Hayır · Kararsızım olarak doldur</button>' +
      '<label for="gaSure">Anket ne kadar açık kalsın?</label><select id="gaSure">' + sure.map(function (s) { return '<option value="' + s + '"' + (s === 24 ? ' selected' : '') + '>' + s + ' saat</option>'; }).join('') + '</select>' +
      '<label>Sonucu kim görsün?</label><div id="gaGizliKap" role="radiogroup" aria-label="Sonucu kim görsün?">' +
      '<label class="ga-tik"><input type="radio" name="gaGizli" value="0"><span><b>Herkese açık</b><small>Ankete katılabilen herkes sonucu görür: oyunu kullanınca o ana kadarki durumu, bitince kesin sonucu.</small></span></label>' +
      '<label class="ga-tik"><input type="radio" name="gaGizli" value="1"><span><b>Yalnız yönetim</b><small id="gaYonetimKim"></small></span></label></div>' +
      '<small class="ip" id="gaKural"></small></div>' +
      '<button type="button" class="ga-b" id="gaGonder" style="margin-top:14px">Anketi aç</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    var kime = md.querySelector('#gaKime'), secler = md.querySelector('#gaSecler'), n = 0;
    function enCok() { return kime.value.indexOf('dernek|') === 0 ? (ay.dernek_secenek_en_cok || 5) : (ay.secenek_en_cok || 6); }
    function ekle(d) { if (n >= enCok()) return tst('En çok ' + enCok() + ' seçenek olabilir.', true); n++; var i = document.createElement('input'); i.type = 'text'; i.className = 'ga-secenek'; i.maxLength = 60; i.autocomplete = 'off'; i.placeholder = n + '. seçenek'; i.value = d || ''; secler.appendChild(i); }
    function kural() {
      var d = kime.value.indexOf('dernek|') === 0;
      md.querySelector('#gaAcikKap').style.display = d ? 'none' : '';
      md.querySelector('#gaYonetimKim').textContent = 'Üyeler anket bittikten sonra da sonucu göremez. Görebilenler: ' + (d ? 'dernek başkanı ve yönetim kurulu.' : kime.value === 'baro|uye' ? 'baro başkanı.'
        : 'Genel Başkan ve yardımcıları' + (kime.value === 'parti|il' ? ', bir de ilin başkanı.' : '.'));
      md.querySelector('#gaKural').textContent = d ? 'Dernek oylaması: 2–5 seçenek. Oylama açıldıktan sonra üye olanlar oy kullanamaz.'
        : kime.value === 'parti|il' ? 'İl anketi: yalnız ilinde yaşayan parti üyeleri oy kullanır. Bir ilde aynı anda 1 anket açık olabilir.'
        : kime.value === 'baro|uye' ? 'Baro anketi: baroya kayıtlı avukatlar oy kullanır. Aynı anda en çok 2 anket açık olabilir.'
        : 'Parti anketi: anket açıldıktan sonra partiye katılanlar oy kullanamaz. Aynı anda en çok 2 genel anket açık olabilir.';
    }
    ekle(''); ekle(''); kural();
    kime.addEventListener('change', kural);
    md.querySelector('#gaSecEkle').onclick = function () { ekle(''); };
    md.querySelector('#gaHazir').onclick = function () { secler.innerHTML = ''; n = 0; ekle('Evet'); ekle('Hayır'); ekle('Kararsızım'); };
    md.querySelector('#gaGonder').onclick = function () {
      var b = this, k = kime.value.split('|'), soru = md.querySelector('#gaSoru').value.trim(), sure_ = +md.querySelector('#gaSure').value;
      var sec = [].map.call(secler.querySelectorAll('input'), function (i) { return i.value.trim(); }).filter(Boolean);
      if (soru.length < 10) return tst('Soruyu en az 10 karakterle yaz.', true);
      if (sec.length < 2) return tst('En az 2 seçenek yaz.', true);
      var gor = md.querySelector('input[name=gaGizli]:checked'); if (!gor) return tst('Sonucu kimin göreceğini seç.', true);
      var gizli = gor.value === '1';
      var is = k[0] === 'dernek' ? function () { return rpc('dernek_oylama_ac', { p_dernek: +k[1], p_kapsam: k[2], p_soru: soru, p_secenekler: sec, p_saat: sure_, p_gizli: gizli }).then(function () { return null; }); }
        : function () { return rpc('kurum_anket_ac', { p_kurum: k[0], p_kapsam: k[1], p_soru: soru, p_secenekler: sec, p_saat: sure_, p_aciklama: md.querySelector('#gaAcik').value.trim() || null, p_gizli: gizli, p_il: null }); };
      calistir(b, is, 'Anket açıldı; üyelere bildirim gönderildi.').then(function (r) { modalKapat(); if (!document.getElementById('gaAnket')) { window.anketlerAc(); } else anketTazele(r); }).catch(function () {});
    };
  }
  function ymPencere() {
    var v = S.merkez, y = v && v.baro && v.baro.ym; if (!y || !v.baro.baskan) return tst('Aday anketini yalnız baro başkanı açabilir.', true);
    stil();
    var l = y.adaylar || [], sure = (v.ayar && v.ayar.ym_sureler) || [6, 12, 24, 48];
    var m = modal('<div class="ga-f"><h3 class="ga-h3">Yüksek Mahkeme üye adayı anketi</h3><p class="ga-p">2 ile 6 arasında aday seç. Listede yalnız adaylık onayı vermiş, partisiz ve makamsız oyuncular görünür. Sonuçlar anket bitince açıklanır.</p>' +
      (!y.koltuk_dolu && y.sure_son ? '<p class="ga-p"><b>Koltuk şu an boş.</b> Anket ' + esc(ts(y.sure_son)) + ' saatinden en az 15 dakika önce bitmeli; yoksa süre dolunca atama kurayla yapılır.</p>' : '') +
      '<label>Adaylar</label>' + (l.length ? l.map(function (a) {
        return '<label class="ga-tik"><input type="checkbox" data-ga-aday="' + esc(a.kad) + '"><span><b>' + esc(a.ad || a.kad) + '</b><small>' + (a.avukat ? 'Baroya kayıtlı avukat' : 'Baro üyesi değil') + (a.son ? ' · son görülme ' + esc(ts(a.son)) : '') + '</small></span></label>';
      }).join('') : '<div class="ga-bos">Şartları taşıyan, adaylık onayı vermiş kimse yok. Avukatlar Adliye › Mahkeme ekranından adaylık onayı verebilir.</div>') +
      '<label for="gaYmSure">Anket süresi</label><select id="gaYmSure">' + sure.map(function (s) { return '<option value="' + s + '"' + (s === 24 ? ' selected' : '') + '>' + s + ' saat</option>'; }).join('') + '</select></div>' +
      '<button type="button" class="ga-b altin" id="gaYmGonder" style="margin-top:14px"' + (l.length < 2 ? ' disabled' : '') + '>Aday anketini aç</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>'), md = modalGovde(m);
    md.querySelector('#gaYmGonder').onclick = function () {
      var b = this, sec = [].map.call(md.querySelectorAll('[data-ga-aday]:checked'), function (i) { return i.getAttribute('data-ga-aday'); });
      if (sec.length < 2 || sec.length > 6) return tst('2 ile 6 arasında aday seç.', true);
      calistir(b, function () { return rpc('baro_ym_anket_ac', { p_adaylar: sec, p_saat: +md.querySelector('#gaYmSure').value }); }, 'Aday anketi açıldı; avukatlara bildirim gönderildi.')
        .then(function (r) { modalKapat(); if (!document.getElementById('gaAnket')) window.anketlerAc(); else anketTazele(r); }).catch(function () {});
    };
  }

  /* ================================================================ GÖREV MASASI */
  // kısayol: [ad, kod]; kod aşağıdaki GIT tablosunda. Karşılığı olan ekran yoksa kısayol görünmez.
  var ROL = {
    cb: { ad: 'Cumhurbaşkanlığı', tanim: 'Devletin başı olarak tören, yurt gezisi, kabul ve nişan programların.', kisa: [['Yönetim masam', 'yonetim'], ['Randevu ve Ziyaret', 'randevu']] },
    cb_yardimcisi: { ad: 'Cumhurbaşkanı Yardımcılığı', tanim: 'Cumhurbaşkanı adına bakanlıkları koordine eder, illeri ziyaret eder, heyet kabul eder ve brifing sunarsın.', kisa: [['Hükümet ve dosyalarım', 'devlet'], ['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    tbmm: { ad: 'TBMM Başkanlığı', tanim: 'Meclis adına özel oturum, kabul ve onur ödülü programların.', kisa: [['Meclis', 'meclis'], ['Randevu ve Ziyaret', 'randevu']] },
    bakan: { ad: 'Bakanlık', tanim: 'Bakanlığının tören, çalıştay, denetim ve kabul programları.', kisa: [['Bakanlık masam', 'bakanlik'], ['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    bel: { ad: 'Belediye Başkanlığı', tanim: 'Şehrin halk günü, festival, hizmet ve tören programları.', kisa: [['Belediyem', 'belediye'], ['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    elci: { ad: 'Büyükelçilik', tanim: 'Üç hizmet alanın var: konsolosluk (vatandaş işleri), ticaret (yatırımcı ve ihracat) ve kültür-tanıtım. Yaptığın her iş görev yaptığın ülkeyle ilişkiyi güçlendirir.', kisa: [['Dünya Masası', 'dunya'], ['Randevu ve Ziyaret', 'randevu']] },
    bakan_yrd: { ad: 'Bakan Yardımcılığı', tanim: 'Bakan adına kabul ve saha ziyareti yaparsın.', kisa: [['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    vali_yrd: { ad: 'Vali Yardımcılığı', tanim: 'Vali adına kurumları denetler, muhtarları dinler, okul ve çarşı ziyareti yapar, valiye il raporu sunarsın.', kisa: [['Valilik', 'valilik'], ['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    bel_yrd: { ad: 'Belediye Başkan Yardımcılığı', tanim: 'Başkan adına sahaya çıkar, şantiye ve pazar denetler, sosyal yardımları ulaştırır, başkana rapor sunarsın.', kisa: [['CİMER başvuruları', 'cimer'], ['Randevu ve Ziyaret', 'randevu']] },
    mv: { ad: 'Milletvekilliği', tanim: 'Seçim bölgendeki buluşma, dostluk grubu ve teşekkür programların.', kisa: [['Meclis', 'meclis'], ['Randevu ve Ziyaret', 'randevu']] },
    gby: { ad: 'Genel Başkan Yardımcılığı', tanim: 'İllerde teşkilatla toplanır, siyaset akademisi düzenler, sahayı Genel Başkana raporlar, emek verene berat verirsin.', kisa: [['Parti makamım', 'gbm'], ['Parti kadrosu', 'kadro'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    il_bsk: { ad: 'İl Başkanlığı', tanim: 'İlinin danışma meclisini toplar, mahalle ve esnaf ziyareti yapar, yeni üyeye rozet takar, genel merkeze rapor sunarsın. İlindeki üyelere anket de açabilirsin.', kisa: [['İl başkanlığı masası', 'ilmasa'], ['İlimdeki üyeler', 'kadro'], ['İl anketi aç', 'ilanket'], ['Teşkilat ziyareti planla', 'randevu'], ['Anketler', 'anket'], ['Parti makamım', 'gbm']] },
    oda_bsk: { ad: 'Ticaret Odası Başkanlığı', tanim: 'İş dünyasını bir araya getirir, üye işyerlerini ve sanayi bölgesini gezer, talepleri vali ve belediye başkanına iletirsin.', kisa: [['Ticaret Odası', 'oda'], ['Randevu ve Ziyaret', 'randevu']] },
    baro_bsk: { ad: 'Baro Başkanlığı', tanim: 'Avukatlara seminer ve cübbe töreni düzenler, vatandaşa hukuk danışma günü açar, cezaevlerini inceler; Yüksek Mahkeme adayını avukatların oyuyla belirlersin.', kisa: [['Baro', 'baro'], ['Yüksek Mahkeme adayı anketi', 'ymanket'], ['Baro anketi aç', 'baroanket'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] }
  };
  var GIT = {
    yonetim: { v: function () { try { return typeof EKRAN === 'object' && EKRAN && !!EKRAN.yonetim; } catch (e) { return false; } }, a: function () { sekmeAc('yonetim'); } },
    devlet: { v: function () { return typeof sekmeAc === 'function'; }, a: function () { sekmeAc('devlet'); } },
    meclis: { v: function () { return typeof sekmeAc === 'function'; }, a: function () { sekmeAc('meclis'); } },
    cimer: { v: function () { return typeof cimerEkrani === 'function'; }, a: function () { ekranAc(cimerEkrani); } },
    randevu: { v: function () { return !!g('randevuAc'); }, a: function () { g('randevuAc')(); } },
    valilik: { v: function () { return !!g('valilikEkrani'); }, a: function () { window._vlIlkSekme = 'makam'; ekranAc(g('valilikEkrani')); } },
    bakanlik: { v: function () { return !!g('bakanlikMasamAc'); }, a: function () { g('bakanlikMasamAc')(); } },
    belediye: { v: function () { return !!g('soMakamGit'); }, a: function () { g('soMakamGit')('bel'); } },
    gbm: { v: function () { return !!g('gbmAc'); }, a: function () { g('gbmAc')(); } },
    kadro: { v: function () { return !!g('gbmKadroAc'); }, a: function () { g('gbmKadroAc')(); } },
    anket: { v: function () { return true; }, a: function () { window.anketlerAc(); } },
    ilmasa: { v: function () { return !!g('ilBaskanligiGiris'); }, a: function () { g('ilBaskanligiGiris')(); } },
    ilanket: { v: function () { return true; }, a: function () { S.merkez = null; anketAcPencere('parti|il'); } },
    baroanket: { v: function () { return true; }, a: function () { S.merkez = null; anketAcPencere('baro|uye'); } },
    ymanket: { v: function () { return true; }, a: function () { rpc('kurum_anket_merkez').then(function (r) { S.merkez = r || {}; ymPencere(); }, function (err) { tst(hataYaz(err), true); }); } },
    oda: { v: function () { return !!g('ticaretOdasiEkrani'); }, a: function (m) { var il = m && m.bakanlik != null ? +m.bakanlik : undefined; ekranAc(function () { return g('ticaretOdasiEkrani')(il); }); } },
    baro: { v: function () { return !!g('baroAc'); }, a: function () { g('baroAc')(); } },
    dunya: { v: function () { return !!g('dunyaMasasiEkrani'); }, a: function () { ekranAc(g('dunyaMasasiEkrani')); } }
  };
  function ozelProg(p) { return /_yrd_(ata|al|yetki_ver|yetki_geri)$|_istifa$|^au_oy$/.test(p.kod); }
  function hazirSay(m) { var t = an(); return (m.programlar || []).filter(function (p) { return !ozelProg(p) && (!p.hazir || ms(p.hazir) <= t); }).length; }
  function masaCiz(kap, v) {
    S.panel = v;
    var roller = (v.makamlar || []).filter(function (m) { return m.makam !== 'asgari_kom'; });
    var acik = v.acik || [], bek = (S.ozet && S.ozet.bekleyen) || 0, hazir = 0;
    roller.forEach(function (m) { hazir += hazirSay(m); });
    if (S.rol >= roller.length) S.rol = 0;
    var m = roller[S.rol], h;
    if (!roller.length) {
      h = '<div class="ga-hero"><small class="ga-ust">Görev Masası</small><h2>Şu an bir makamın yok</h2><p>Bir makama seçildiğinde ya da atandığında (milletvekili, belediye başkanı, il başkanı, genel başkan yardımcısı, oda ya da baro başkanı, büyükelçi, yardımcılıklar…) o makamın görevleri burada görünür.</p></div>';
    } else {
      h = '<div class="ga-hero"><small class="ga-ust">Görev Masası</small><h2>' + esc(roller.length === 1 ? m.unvan : roller.length + ' makamın var') + '</h2>' +
        '<p>Makamının sana verdiği işler tek ekranda. Her görevin bir bekleme süresi var; “Düzenlenebilir” yazanları şimdi yapabilirsin. Yaptığın her iş resmî kayda geçer.</p>' +
        '<div class="ga-kpi"><div><b>' + hazir + '</b><small>hazır görev</small></div><div><b>' + acik.length + '</b><small>açık program</small></div><div><b>' + bek + '</b><small>oy bekleyen anket</small></div></div></div>';
      if (roller.length > 1) h += '<div class="ga-tab">' + roller.map(function (r, i) { return '<button type="button" class="' + (i === S.rol ? 'aktif' : '') + '" data-ga-rol="' + i + '">' + esc(r.unvan || '') + '</button>'; }).join('') + '</div>';
      var bilgi = ROL[m.makam] || { ad: 'Makam', tanim: '', kisa: [['Randevu ve Ziyaret', 'randevu']] };
      var kisa = (m.makam === 'vali' ? [['Valilik › Makamım', 'valilik'], ['Randevu ve Ziyaret', 'randevu']] : bilgi.kisa).filter(function (k) { return GIT[k[1]] && GIT[k[1]].v(); });
      h += '<div class="ga-rol"><small class="ga-ust">' + esc(m.makam === 'vali' ? 'Valilik' : bilgi.ad) + '</small><h3>' + esc(m.unvan || '') + '</h3>' +
        (m.makam === 'vali' ? '<p>Valilik programların ve il emirlerin Valilik › Makamım ekranında.</p>' : bilgi.tanim ? '<p>' + esc(bilgi.tanim) + '</p>' : '') +
        (m.kasa_tl != null ? '<p><b>Kurum kasası:</b> ' + Number(m.kasa_tl).toLocaleString('tr-TR') + ' ₺</p>' : '') +
        (kisa.length ? '<div class="ga-kisa">' + kisa.map(function (k) { return '<button type="button" data-ga-git="' + esc(k[1]) + '"><span>' + esc(k[0]) + '</span>' + IK.ok + '</button>'; }).join('') + '</div>' : '') + '</div>';
      if (m.makam !== 'vali') {
        var aj = '';
        try { aj = window.SO_DK && SO_DK.ajandaHtml ? SO_DK.ajandaHtml(v, [m.makam], { baslik: (bilgi.ad || 'Makam') + ' · görevlerin', not: 'Bir göreve dokun, ayrıntısını oku ve onayla. Rapor görevlerinde yazdığın not ilgili üst makama bildirim olarak gider; katılıma açık programlarda üyelere ve ilgililere haber verilir.' }) : ''; } catch (_) { aj = ''; }
        h += aj ? '<div class="dk-resmi">' + aj + '</div>' : '<div class="ga-bos">Bu makamın görev listesi şu an açılamadı. Devlet › Makamım ekranından da ulaşabilirsin.</div>';
      }
    }
    if (acik.length) {
      var ben = profil(), sat = '';
      try { sat = window.SO_DK && SO_DK.akisSatir ? acik.map(function (x) { return SO_DK.akisSatir(x, ben); }).join('') : ''; } catch (_) { sat = ''; }
      h += '<div class="ga-bas"><h3>Katılabileceğin programlar</h3><small>' + acik.length + ' açık</small></div>' +
        (sat ? '<div class="dk-resmi"><div class="dk-akis acik">' + sat + '</div></div>' : '<button type="button" class="ga-b iki kc" data-ga-git2="protokol">Devlet protokolünü aç</button>');
    }
    h += '<div class="ga-bas"><h3>Anketler</h3><small>' + (bek ? bek + ' oy bekliyor' : '') + '</small></div><button type="button" class="ga-b' + (bek ? '' : ' iki') + '" data-ga-git="anket">' + IK.oy + (bek ? 'Oyunu kullan' : 'Anketleri aç') + '</button>';
    kap.innerHTML = h;
    try { if (window.SO_DK && SO_DK.tazele) SO_DK.tazele(kap); } catch (_) {}
  }
  function masaYukle(hazir) {
    var kap = document.getElementById('gaMasa'); if (!kap) return Promise.resolve();
    var al = window.SO_DK && SO_DK.panelAl ? SO_DK.panelAl(!hazir) : rpc('resmi_program_panel');
    return Promise.all([al, ozetAl(false)]).then(function (r) { var k2 = document.getElementById('gaMasa'); if (k2) masaCiz(k2, r[0] || {}); },
      function (err) { var k2 = document.getElementById('gaMasa'); if (k2) k2.innerHTML = '<div class="ga-bos">' + esc(hataYaz(err)) + '</div>'; });
  }
  window.gorevMasasiEkrani = function () {
    stil();
    iskelet('Görev Masası', '<div id="gaMasa"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    masaYukle();
  };
  window.gorevMasasiAc = function () { try { if (typeof modalKapat === 'function') modalKapat(); } catch (e) {} ekranAc(window.gorevMasasiEkrani); };
  // makam_kurumsal.js: bir görev onaylanınca ya da törene katılınca burası çağrılır (ekran yerinde tazelenir).
  window.gorevMasasiYenile = function () { return masaYukle(true); };

  /* ---------------------------------------------------------------- tıklamalar */
  document.addEventListener('click', function (ev) {
    var h = ev.target && ev.target.closest ? ev.target : null; if (!h) return;
    var gk = h.closest('[data-ga-g]'); if (gk) { ev.preventDefault(); window.anketlerAc(); return; }
    var kok = h.closest('#gaAnket,#gaMasa'); if (!kok) return;
    var b;
    if ((b = h.closest('[data-ga-op]'))) {
      ev.preventDefault(); var kart = b.closest('[data-ga-kart]'); if (!kart) return;
      S.sec[kart.getAttribute('data-ga-kart')] = +b.getAttribute('data-ga-op');
      kart.querySelectorAll('[data-ga-op]').forEach(function (x) { x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); });
      var oy = kart.querySelector('[data-ga-oy]'); if (oy) oy.disabled = false; return;
    }
    if ((b = h.closest('[data-ga-oy]'))) { ev.preventDefault(); return oyVer(b.closest('[data-ga-kart]'), b); }
    if ((b = h.closest('[data-ga-ksec]'))) {
      ev.preventDefault(); var kk = b.closest('[data-ga-karar]'); S.kararSec = S.kararSec || {}; S.kararSec[kk.getAttribute('data-ga-karar')] = +b.getAttribute('data-ga-ksec');
      kk.querySelectorAll('[data-ga-ksec]').forEach(function (x) { x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); });
      kk.querySelector('[data-ga-kver="1"]').disabled = false; return;
    }
    if ((b = h.closest('[data-ga-kver]'))) { ev.preventDefault(); return kararVer(b.closest('[data-ga-karar]'), b); }
    if ((b = h.closest('[data-ga-kapat]'))) { ev.preventDefault(); return kapat(b.closest('[data-ga-kart]'), b); }
    if ((b = h.closest('[data-ga-yetki]'))) { ev.preventDefault(); return yetkiDegis(b); }
    if ((b = h.closest('[data-ga-ana]'))) { ev.preventDefault(); var ana = b.getAttribute('data-ga-ana'); return ana === 'ym' ? ymPencere() : ana === 'taban' ? tabanPencere() : anketAcPencere(); }
    if ((b = h.closest('[data-ga-rol]'))) { ev.preventDefault(); S.rol = +b.getAttribute('data-ga-rol'); if (S.panel) masaCiz(document.getElementById('gaMasa'), S.panel); return; }
    if ((b = h.closest('[data-ga-git2]'))) { ev.preventDefault(); var f = g('protokolEkrani'); if (f) ekranAc(f); return; }
    if ((b = h.closest('[data-ga-git]'))) {
      ev.preventDefault(); var kod = b.getAttribute('data-ga-git'), gt = GIT[kod]; if (!gt) return;
      var roller = ((S.panel && S.panel.makamlar) || []).filter(function (m) { return m.makam !== 'asgari_kom'; });
      try { gt.a(roller[S.rol]); } catch (err) { tst(hataYaz(err), true); }
    }
  });

  window.SO_GOREV_ANKET = {
    rolVar: function () { return !S.yok && !!(S.ozet && S.ozet.gorev); },
    bekleyen: function () { return (S.ozet && S.ozet.bekleyen) || 0; },
    acik: function () { return !S.yok; },
    ozet: function () { return S.ozet; },
    ozetAl: ozetAl
  };

  var acilisDeneme = 0;
  (function acilis() {
    acilisDeneme++;
    var hazir = false; try { hazir = typeof API !== 'undefined' && API && API.rpc && typeof D !== 'undefined' && D && D.durum && D.durum.profil; } catch (e) {}
    if (!hazir) { if (acilisDeneme < 60) setTimeout(acilis, 2500); return; }
    ozetAl(true);
  })();
})();
