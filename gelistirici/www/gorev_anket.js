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
    if (document.getElementById('gorevAnketStil')) return;
    var s = document.createElement('style'); s.id = 'gorevAnketStil';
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
      /* 22.12.2026: Anketler yeni görünüm (sekmeli, sade) */
      '.an-tab{display:flex;gap:4px;padding:4px;margin:0 0 14px;border-radius:15px;background:rgba(255,255,255,.06)}',
      '.an-tab button{flex:1 1 auto;min-width:0;min-height:44px;padding:0 6px;border:0;border-radius:12px;background:transparent;color:var(--mut,#9aa6cc);font:inherit;font-size:15px;font-weight:750;cursor:pointer;white-space:nowrap}',
      '.an-tab button[aria-selected=true]{background:rgba(255,255,255,.13);color:var(--txt,#fff)}',
      '.an-tab i{display:inline-block;min-width:20px;box-sizing:border-box;margin-left:6px;padding:2px 6px;border-radius:999px;background:#8b6cff;color:#fff;font-size:12px;font-weight:800;font-style:normal;line-height:1.35;text-align:center}',
      '.an-k{box-sizing:border-box;padding:16px;margin:0 0 12px;border-radius:18px;background:var(--panel,#151b3a);border:1px solid var(--line2,rgba(255,255,255,.1));color:var(--txt,#fff)}',
      '.an-ust{display:flex;align-items:center;justify-content:space-between;gap:12px;font-size:13.5px;line-height:1.35;color:var(--mut,#9aa6cc)}.an-ust span{min-width:0;overflow-wrap:anywhere}.an-ust b{color:var(--txt2,#cfd6ee);font-weight:750}.an-ust em{flex:none;font-style:normal;white-space:nowrap}',
      '.an-s{margin:8px 0 0;font-size:18.5px;font-weight:800;line-height:1.32;overflow-wrap:anywhere}.an-a{margin:6px 0 0;font-size:14.5px;line-height:1.5;color:var(--txt2,#cfd6ee);overflow-wrap:anywhere}',
      '.an-k .ga-ops{margin-top:14px}.an-k .ga-op{min-height:52px;font-size:16px;font-weight:650}.an-k .ga-b{margin-top:12px}',
      '.an-son{display:flex;flex-direction:column;gap:14px;margin-top:16px}.an-r>div{display:flex;align-items:baseline;justify-content:space-between;gap:12px;font-size:15.5px;line-height:1.35;color:var(--txt2,#cfd6ee)}.an-r>div span{min-width:0;overflow-wrap:anywhere}.an-r>div b{flex:none;font-weight:750;font-variant-numeric:tabular-nums}',
      '.an-r u{display:block;height:8px;margin-top:7px;border-radius:99px;background:rgba(255,255,255,.08);overflow:hidden;text-decoration:none}.an-r u i{display:block;height:100%;border-radius:99px;background:rgba(150,140,200,.55)}',
      '.an-r.on>div{color:var(--txt,#fff);font-weight:800}.an-r.on u i{background:#8b6cff}.an-r small{margin-left:8px;font-size:12.5px;font-weight:750;color:#8fe6bd;white-space:nowrap}',
      '.an-alt{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-top:14px;font-size:13.5px;line-height:1.45;color:var(--mut,#9aa6cc)}.an-alt span{min-width:0;overflow-wrap:anywhere}',
      '.an-alt button{flex:none;min-height:44px;margin:-10px -8px -10px 0;padding:0 8px;border:0;background:transparent;color:#ff9ea3;font:inherit;font-size:14px;font-weight:750;cursor:pointer}',
      '.an-not{margin:14px 0 0;padding:11px 13px;border-radius:12px;background:rgba(255,255,255,.05);font-size:14.5px;line-height:1.45;color:var(--txt2,#cfd6ee);overflow-wrap:anywhere}',
      '.an-k details{margin-top:12px}.an-k summary{min-height:44px;display:flex;align-items:center;font-size:14.5px;font-weight:750;color:#c3b3ff;cursor:pointer;list-style:none}.an-k summary::-webkit-details-marker{display:none}.an-k details .an-son{margin-top:4px}',
      '.an-bant{display:flex;align-items:center;justify-content:space-between;gap:10px;width:100%;box-sizing:border-box;min-height:52px;margin:0 0 12px;padding:10px 15px;border-radius:15px;border:1px solid rgba(241,195,91,.45);background:rgba(241,195,91,.1);color:#f3d48a;font:inherit;font-size:15px;font-weight:750;text-align:left;cursor:pointer}.an-bant svg{width:18px;height:18px;flex:none}',
      '.an-yeni{margin-bottom:14px}.an-iki{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:14px}.an-iki .ga-b{margin:0;padding:11px 6px}.an-k [data-ga-oy]{scroll-margin-bottom:110px}',
      '@media (max-width:359px){.an-iki{grid-template-columns:1fr}.an-ch{gap:6px}.an-ch button{padding:0 8px;font-size:14.5px}}',
      '.an-ch{display:flex;flex-wrap:wrap;gap:8px}.an-ch button{flex:1 1 auto;min-height:46px;padding:0 13px;border-radius:12px;border:1px solid var(--line2,rgba(255,255,255,.16));background:transparent;color:var(--txt2,#cfd6ee);font:inherit;font-size:15px;font-weight:700;cursor:pointer}',
      '.an-ch button[aria-pressed=true]{border-color:#8b6cff;background:rgba(139,108,255,.22);color:#fff}',
      '.an-link{display:block;min-height:44px;padding:0;border:0;background:transparent;color:#c3b3ff;font:inherit;font-size:14.5px;font-weight:750;cursor:pointer;text-align:left}',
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
    // 25.12.2026: Masandaki Dosya (makam_dosya.js)
    if (o.dosya && ms(o.dosya.bitis) > an()) kz += '<button type="button" class="ga-g" data-ga-g="masa"><span class="ga-gi">' + IK.masa + '</span><span><b>Masanda bir dosya var</b><small>“' + esc(o.dosya.baslik) + '” · ' + esc(kalan(ms(o.dosya.bitis) - an())) + ' kaldı</small></span><span class="ga-go">Karar ver</span></button>';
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
        kapsam: a.tur === 'ym_uye' ? 'Yüksek Mahkeme adayı' : a.kapsam === 'il' ? (a.il || 'İl') + ' üyeleri' : a.kapsam === 'yonetim' ? 'Yönetim' : a.kurum === 'baro' ? 'Tüm avukatlar' : 'Tüm üyeler' });
    });
    (v.dernek || []).forEach(function (d) {
      (d.oylamalar || []).forEach(function (x) { l.push({ k: 'dernek', id: x.id, dernek: d.id, a: x, renk: 'dernek', etiket: d.ad, kapsam: x.kapsam === 'yk' ? 'Yönetim kurulu' : 'Tüm üyeler' }); });
    });
    return l;
  }
  function oyBekler(x) { return !x.a.bitti && x.a.oyum == null && !x.a.engel; }
  function kalanKisa(m) {
    if (m <= 0) return 'Bitti'; var d = Math.ceil(m / 60000);
    if (d < 60) return d + ' dk kaldı'; var sa = Math.round(d / 60);
    return sa < 48 ? sa + ' saat kaldı' : Math.round(sa / 24) + ' gün kaldı';
  }
  function gunAy(t) { try { return new Date(t).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }); } catch (e) { return ts(t); } }
  function cubuklar(sec, say, oyum) {
    var top = 0, enc = 0; say.forEach(function (c) { top += +c || 0; enc = Math.max(enc, +c || 0); });
    return '<div class="an-son">' + sec.map(function (s, n) {
      var c = +say[n] || 0, yz = top ? Math.round(100 * c / top) : 0;
      return '<div class="an-r' + (top && c === enc ? ' on' : '') + '"><div><span>' + esc(s) + (oyum === n + 1 ? '<small>✓ Senin oyun</small>' : '') + '</span><b>%' + yz + '</b></div><u><i style="width:' + yz + '%"></i></u></div>';
    }).join('') + '</div>';
  }
  function sonucHtml(x) {
    var a = x.a, oy = a.oyum != null ? '✓ Verdiğin oy: <b>' + esc(a.secenekler[a.oyum - 1] || '') + '</b><br>' : '';
    if (a.sayim) return cubuklar(a.secenekler, a.sayim, a.oyum) + (a.engel && !a.bitti ? '<p class="an-not">' + esc(a.engel) + '</p>' : '');
    return '<p class="an-not">' + (a.engel ? esc(a.engel) + '<br>' : oy) + (a.sonuc_kapali ? 'Sonucu yalnız yönetim görür.' : a.bitti ? 'Sonuç hazırlanıyor.' : 'Sonuç, anket bitince açıklanır.') + '</p>';
  }
  function kartHtml(x) {
    var a = x.a, an_ = x.k + ':' + x.id, bek = oyBekler(x), sec = S.sec[an_] || 0, n = +a.toplam || 0;
    var h = '<div class="an-k' + (bek ? ' bekle' : '') + '" data-ga-kart="' + esc(an_) + '"' + (x.dernek ? ' data-ga-dernek="' + Number(x.dernek) + '"' : '') + '>' +
      '<div class="an-ust"><span><b>' + esc(x.etiket) + '</b> · ' + esc(x.kapsam) + '</span><em>' + (a.bitti ? esc(gunAy(a.bit)) : esc(kalanKisa(ms(a.bit) - an()))) + '</em></div>' +
      '<h4 class="an-s">' + esc(a.soru) + '</h4>' + (a.aciklama ? '<p class="an-a">' + esc(a.aciklama) + '</p>' : '');
    if (bek) {
      h += '<div class="ga-ops">' + a.secenekler.map(function (s, i) {
        return '<button type="button" class="ga-op" data-ga-op="' + (i + 1) + '" aria-pressed="' + (sec === i + 1 ? 'true' : 'false') + '"><i></i><span>' + esc(s) + '</span></button>';
      }).join('') + '</div><button type="button" class="ga-b" data-ga-oy' + (sec ? '' : ' hidden style="display:none"') + '>Oyumu gönder</button>' +
        (a.sayim ? '<details><summary>Şu anki sonucu gör</summary>' + cubuklar(a.secenekler, a.sayim, null) + '</details>' : '');
    } else h += sonucHtml(x);
    var alt = bek ? 'Oyun gizlidir, sonradan değişmez.' + (a.sonuc_kapali ? ' Sonucu yalnız yönetim görür.' : '') : n + ' oy' + (a.acan ? ' · Açan: ' + esc(a.acan) : '');
    var kap = x.k === 'kurum' && a.benim && !a.bitti && !(a.tur === 'ym_uye' && n > 0);
    return h + '<div class="an-alt"><span>' + alt + '</span>' + (kap ? '<button type="button" data-ga-kapat>' + (n === 0 ? 'Geri çek' : 'Anketi bitir') + '</button>' : '') + '</div></div>';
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
    var y = b.ym;
    return '<div class="an-k"><div class="an-ust"><span><b>' + esc(b.ad || 'Baro') + '</b> · Yüksek Mahkeme koltuğu</span><em>' + (y.koltuk_dolu ? 'Dolu' : 'Boş') + '</em></div>' +
      '<h4 class="an-s">' + (y.koltuk_dolu ? esc(y.uye || 'Koltuk dolu') : 'Üye bekleniyor') + '</h4>' +
      (y.koltuk_dolu ? (y.gorev_bit ? '<p class="an-a">Görevi ' + esc(ts(y.gorev_bit)) + ' tarihinde bitiyor.</p>' : '') : (y.sure_son ? '<p class="an-a">Atama için son saat: ' + esc(ts(y.sure_son)) + '</p>' : '')) +
      (y.belirlenen ? '<p class="an-not">Avukatların adayı: <b>' + esc(y.belirlenen.ad) + '</b> (' + (+y.belirlenen.oy || 0) + ' oy). Koltuk boşalınca kendiliğinden atanır.</p>' : '') +
      (b.baskan ? '<button type="button" class="ga-b iki" data-ga-ana="ym"' + (y.acik_anket ? ' disabled' : '') + '>' + (y.acik_anket ? 'Aday anketi sürüyor' : 'Aday anketi aç') + '</button>' : '') + '</div>';
  }
  function yetkiHtml(v) {
    var p = v.parti; if (!p || !p.genel_baskan) return '';
    var l = p.yardimcilar || [];
    return '<div class="an-k"><h4 class="an-s" style="margin:0 0 6px">Kimler anket açabilsin?</h4>' +
      (l.length ? l.map(function (y) {
        return '<div class="ga-sat"><span><b>' + esc(y.ad || y.kad) + '</b><small>' + esc(y.gorev || 'Genel Başkan Yardımcısı') + '</small></span>' +
          '<button type="button" class="' + (y.yetkili ? 'on' : '') + '" data-ga-yetki="' + esc(y.kad) + '" data-ga-var="' + (y.yetkili ? '1' : '0') + '">' + (y.yetkili ? 'Geri al' : 'Yetki ver') + '</button></div>';
      }).join('') : '<p class="an-a">Önce bir genel başkan yardımcısı ata.</p>') + '</div>';
  }
  /* ---------------------------------------------------------------- 22.12.2026: kurum kararı (sql/zz_20261222_kurum_karar.sql)
     Anket bitince kurumun başkanı sonucu uygular ya da uygulamaz; Baro'nun taban ücret anketi uygulanırsa sunucu alt sınırı kendisi işletir. */
  function para(n) { return Number(n || 0).toLocaleString('tr-TR') + ' ₺'; }
  function kararAl() { return rpc('kurum_karar_merkez').then(function (k) { S.karar = k || null; }, function () { S.karar = null; }); }
  function enCoklar(b) { var e = Math.max.apply(null, b.sayim), l = []; b.sayim.forEach(function (c, i) { if (c === e) l.push(i + 1); }); return l; }
  function kararBekleyenHtml() {
    return ((S.karar && S.karar.bekleyen) || []).map(function (b) {
      var kz = enCoklar(b), an_ = b.kaynak + ':' + b.id, esit = kz.length > 1, sec = esit ? (S.kararSec || {})[an_] || 0 : kz[0];
      return '<div class="an-k" data-ga-karar="' + esc(an_) + '"><div class="an-ust"><span><b>' + esc(b.kurum_ad) + '</b> · Kararın bekleniyor</span><em>' + esc(kalanKisa(ms(b.son) - an())) + '</em></div>' +
        '<h4 class="an-s">' + esc(b.soru) + '</h4>' + cubuklar(b.secenekler, b.sayim, null) +
        (esit ? '<p class="an-not">Oylar eşit. Hangisi uygulansın?</p><div class="ga-ops">' + kz.map(function (n) {
          return '<button type="button" class="ga-op" data-ga-ksec="' + n + '" aria-pressed="' + (sec === n) + '"><i></i><span>' + esc(b.secenekler[n - 1]) + '</span></button>'; }).join('') + '</div>' : '') +
        '<div class="an-iki"><button type="button" class="ga-b iki" data-ga-kver="0">Uygulanmasın</button><button type="button" class="ga-b" data-ga-kver="1"' + (sec ? '' : ' disabled') + '>Sonucu uygula</button></div>' +
        '<div class="an-alt"><span>' + (b.etki === 'avukat_taban' ? 'Uygularsan bu tutarın altında avukatlık teklifi verilemez.' : 'Üyelere bildirilir.') + ' Karar sonradan değişmez.</span></div></div>';
    }).join('');
  }
  function tabanHtml(v) {
    var k = S.karar; if (!k || !v.baro) return '';
    var tb = k.taban || {};
    return '<div class="an-k"><div class="an-ust"><span><b>' + esc(v.baro.ad || 'Baro') + '</b> · Avukatlık taban ücreti</span></div><h4 class="an-s">' + (tb.tutar > 0 ? 'En az ' + para(tb.tutar) : 'Henüz belirlenmedi') + '</h4>' +
      '<p class="an-a">' + (tb.tutar > 0 ? 'Bunun altında teklif verilemez.' : 'Taban ücret anketi uygulanınca yürürlüğe girer.') + ' Baro görevlendirmesi, bakanlık avukatlığı ve danışmanlık bunun dışındadır.</p>' +
      (tb.baskan ? '<button type="button" class="ga-b iki" data-ga-ana="taban">Taban ücret anketi aç</button>' : '') + '</div>';
  }
  function kararlarHtml() {
    var l = (S.karar && S.karar.kararlar) || []; if (!l.length) return '';
    return '<div class="ga-bas"><h3>Alınan kararlar</h3></div><div class="an-k">' + l.map(function (x) {
      return '<div class="ga-sat"><span><b>' + esc(x.soru) + '</b><small>' + esc(x.kurum_ad) + ' · ' + esc(gunAy(x.zaman)) + (x.veren ? ' · ' + esc(x.veren) : '') + '</small></span><span style="flex:0 1 40%;text-align:right"><b>' +
        (x.uygula ? esc(x.secenek) : '—') + '</b><small>' + (x.uygula ? 'Uygulandı' : 'Uygulanmadı') + '</small></span></div>'; }).join('') + '</div>';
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
    var l = hepsi(v), acik = l.filter(function (x) { return !x.a.bitti; }), biten = l.filter(function (x) { return x.a.bitti; });
    var ac = acabilirler(v), kb = ((S.karar && S.karar.bekleyen) || []).length, yon = !!(ac.length || kb), baro = !!v.baro;
    // Oy verince kart yerinden oynamasın: sıra ekran açılırken bir kez kurulur (önce oyunu bekleyenler, sonra en yakın biten)
    var ad = function (x) { return x.k + ':' + x.id; };
    acik.sort(function (a, b) { return (oyBekler(b) - oyBekler(a)) || ms(a.a.bit) - ms(b.a.bit); });
    if (!S.sira) S.sira = acik.map(ad);
    acik.sort(function (a, b) { return S.sira.indexOf(ad(a)) - S.sira.indexOf(ad(b)); });
    biten.sort(function (a, b) { return ms(b.a.bit) - ms(a.a.bit); });
    var bek = acik.filter(oyBekler).length, sk = S.sekme || 'acik'; if (sk === 'yonet' && !yon && !baro) sk = 'acik';
    function tab(k, t, n) { return '<button type="button" role="tab" data-an-tab="' + k + '" aria-selected="' + (sk === k) + '">' + t + (n ? '<i>' + n + '</i>' : '') + '</button>'; }
    var h = '<div class="an-tab" role="tablist">' + tab('acik', 'Açık', bek) + tab('biten', 'Sonuçlar', 0) + (yon || baro ? tab('yonet', yon ? 'Yönetim' : 'Baro', kb) : '') + '</div>';
    if (sk === 'acik') {
      if (kb) h += '<button type="button" class="an-bant" data-an-tab="yonet"><span>' + kb + ' anket sonucu kararını bekliyor</span>' + IK.ok + '</button>';
      if (ac.length) h += '<button type="button" class="ga-b iki an-yeni" data-ga-ana="ac">' + IK.arti + 'Yeni anket</button>';
      h += acik.length ? acik.map(kartHtml).join('') : '<div class="ga-bos">' + (v.parti || baro || (v.dernek || []).length ? 'Şu an açık anket yok.' : 'Bir partiye ya da derneğe katılınca anketleri burada görürsün.') + '</div>';
    } else if (sk === 'biten') {
      h += (biten.length ? biten.map(kartHtml).join('') : '<div class="ga-bos">Son iki haftada biten anket yok.</div>') + kararlarHtml();
    } else {
      h += kararBekleyenHtml() + (ac.length ? '<button type="button" class="ga-b iki an-yeni" data-ga-ana="ac">' + IK.arti + 'Yeni anket</button>' : '') + yetkiHtml(v) + ymHtml(v) + tabanHtml(v);
    }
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
    stil(); S.sekme = 'acik'; S.sira = null;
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
    calistir(b, is, 'Oyun alındı.').then(function (v) { delete S.sec[an_]; anketTazele(v); }).catch(function () {});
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
    function grup(ad, l, sec) { return '<div class="an-ch" role="group" data-an-grup="' + ad + '">' + l.map(function (x) { return '<button type="button" data-v="' + esc(x[0]) + '" aria-pressed="' + (String(x[0]) === String(sec)) + '">' + esc(x[1]) + '</button>'; }).join('') + '</div>'; }
    function sureAd(x) { return x >= 24 && x % 24 === 0 ? (x / 24) + ' gün' : x + ' saat'; }
    var m = modal('<div class="ga-f"><h3 class="ga-h3">Yeni anket</h3>' +
      '<label for="gaSoru">Sorun ne?</label><input type="text" id="gaSoru" maxlength="200" autocomplete="off" placeholder="Örn. Yerel seçimde ittifak yapalım mı?">' +
      '<div id="gaAcikKap"><button type="button" class="an-link" id="gaAcikGoster">+ Açıklama ekle</button><textarea id="gaAcik" maxlength="500" style="display:none;margin-top:8px" aria-label="Açıklama" placeholder="Kısa bilgi (isteğe bağlı)"></textarea></div>' +
      '<label style="margin-top:6px">Şıkları yaz</label><div id="gaSecler"></div><button type="button" class="an-link" id="gaSecEkle">+ Şık ekle</button>' +
      '<label for="gaKime">Kime soruyorsun?</label><select id="gaKime">' + ac.map(function (a) { return '<option value="' + esc(a[0]) + '"' + (a[0] === onSecim ? ' selected' : '') + '>' + esc(a[1]) + '</option>'; }).join('') + '</select>' +
      '<label>Ne kadar sürsün?</label>' + grup('sure', sure.map(function (x) { return [x, sureAd(x)]; }), 24) +
      '<label>Sonucu kim görsün?</label>' + grup('gizli', [['0', 'Herkes'], ['1', 'Yalnız yönetim']], '0') +
      '<small class="ip" id="gaYonetimKim"></small></div>' +
      '<button type="button" class="ga-b" id="gaGonder" style="margin-top:16px">Anketi başlat</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>' +
      '<small class="ga-ip" id="gaKural" style="text-align:center"></small>'), md = modalGovde(m);
    var kime = md.querySelector('#gaKime'), secler = md.querySelector('#gaSecler'), n = 0;
    function deger(ad) { return md.querySelector('[data-an-grup="' + ad + '"] [aria-pressed=true]').getAttribute('data-v'); }
    function enCok() { return kime.value.indexOf('dernek|') === 0 ? (ay.dernek_secenek_en_cok || 5) : (ay.secenek_en_cok || 6); }
    function ekle() { if (n >= enCok()) return; n++; var i = document.createElement('input'); i.type = 'text'; i.className = 'ga-secenek'; i.maxLength = 60; i.autocomplete = 'off'; i.placeholder = n + '. şık'; i.setAttribute('aria-label', n + '. şık'); secler.appendChild(i); return i; }
    function kural() {
      var d = kime.value.indexOf('dernek|') === 0;
      md.querySelector('#gaAcikKap').style.display = d ? 'none' : '';
      md.querySelector('#gaSecEkle').style.display = n >= enCok() ? 'none' : '';
      md.querySelector('#gaYonetimKim').textContent = deger('gizli') === '0' ? 'Oy veren herkes sonucu görür.' : 'Üyeler sonucu hiç göremez. Görenler: ' + (d ? 'dernek başkanı ve yönetim kurulu.' : kime.value === 'baro|uye' ? 'baro başkanı.'
        : 'Genel Başkan ve yardımcıları' + (kime.value === 'parti|il' ? ', bir de ilin başkanı.' : '.'));
      md.querySelector('#gaKural').textContent = d ? 'Yalnız şu anki üyeler oy kullanır.'
        : kime.value === 'parti|il' ? 'Yalnız ilinde yaşayan üyeler oy kullanır. Aynı anda 1 il anketi açılabilir.'
        : kime.value === 'baro|uye' ? 'Aynı anda en çok 2 baro anketi açılabilir.' : 'Yalnız şu anki üyeler oy kullanır. Aynı anda en çok 2 anket açılabilir.';
    }
    ekle(); ekle(); kural();
    kime.addEventListener('change', kural);
    md.addEventListener('click', function (e) {
      var b = e.target.closest && e.target.closest('[data-an-grup] button'); if (!b) return;
      b.parentNode.querySelectorAll('button').forEach(function (x) { x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); }); kural();
    });
    md.querySelector('#gaSecEkle').onclick = function () { var i = ekle(); kural(); if (i) i.focus(); };
    md.querySelector('#gaAcikGoster').onclick = function () { this.style.display = 'none'; var t = md.querySelector('#gaAcik'); t.style.display = ''; t.focus(); };
    md.querySelector('#gaGonder').onclick = function () {
      var b = this, k = kime.value.split('|'), soru = md.querySelector('#gaSoru').value.trim(), sure_ = +deger('sure'), gizli = deger('gizli') === '1';
      var sec = [].map.call(secler.querySelectorAll('input'), function (i) { return i.value.trim(); }).filter(Boolean);
      if (soru.length < 10) return tst('Soruyu en az 10 karakterle yaz.', true);
      if (sec.length < 2) return tst('En az 2 şık yaz.', true);
      if (sec.length > enCok()) return tst('En çok ' + enCok() + ' şık olabilir.', true);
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
    gb: { ad: 'Genel Başkanlık', tanim: 'Partini toplar, illerde teşkilatla buluşur, sahaya çıkar, genel merkezde kabul yapar ve emek verene onur beratı verirsin.', kisa: [['Genel Başkanlık Makamı', 'gbm'], ['Parti kadrosu', 'kadro'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    gby: { ad: 'Genel Başkan Yardımcılığı', tanim: 'İllerde teşkilatla toplanır, siyaset akademisi düzenler, sahayı Genel Başkana raporlar, emek verene berat verirsin.', kisa: [['Parti makamım', 'gbm'], ['Parti kadrosu', 'kadro'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    il_bsk: { ad: 'İl Başkanlığı', tanim: 'İlinin danışma meclisini toplar, mahalle ve esnaf ziyareti yapar, yeni üyeye rozet takar, genel merkeze rapor sunarsın. İlindeki üyelere anket de açabilirsin.', kisa: [['İl başkanlığı masası', 'ilmasa'], ['İlimdeki üyeler', 'kadro'], ['İl anketi aç', 'ilanket'], ['Teşkilat ziyareti planla', 'randevu'], ['Anketler', 'anket'], ['Parti makamım', 'gbm']] },
    oda_bsk: { ad: 'Ticaret Odası Başkanlığı', tanim: 'İş dünyasını bir araya getirir, üye işyerlerini ve sanayi bölgesini gezer, talepleri vali ve belediye başkanına iletirsin.', kisa: [['Ticaret Odası', 'oda'], ['Randevu ve Ziyaret', 'randevu']] },
    baro_bsk: { ad: 'Baro Başkanlığı', tanim: 'Avukatlara seminer ve cübbe töreni düzenler, vatandaşa hukuk danışma günü açar, cezaevlerini inceler; Yüksek Mahkeme adayını avukatların oyuyla belirlersin.', kisa: [['Baro', 'baro'], ['Yüksek Mahkeme adayı anketi', 'ymanket'], ['Baro anketi aç', 'baroanket'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    // 25.12.2026: daha önce görevi olmayan makamlar
    bskv: { ad: 'TBMM Başkanvekilliği', tanim: 'Oturumun düzenini korur, grupları uzlaştırır, Meclis Başkanına yardımcı olursun.', kisa: [['Meclis', 'meclis'], ['Randevu ve Ziyaret', 'randevu']] },
    grup_bskv: { ad: 'Grup Başkanvekilliği', tanim: 'Partinin Meclis çalışmasını yönetir, vekilleri toplar, öteki gruplarla uzlaşma ararsın.', kisa: [['Meclis', 'meclis'], ['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    ym_uye: { ad: 'Yüksek Mahkeme Üyeliği', tanim: 'Dosyalarını hazırlar, içtihat çalışması yapar, yargıyı halka ve gençlere anlatırsın.', kisa: [['Randevu ve Ziyaret', 'randevu']] },
    tcmb_bsk: { ad: 'Merkez Bankası Başkanlığı', tanim: 'Fiyat istikrarını korur, rezervi yönetir, piyasaya yol gösterirsin.', kisa: [['Randevu ve Ziyaret', 'randevu']] },
    cb_sozcu: { ad: 'Cumhurbaşkanlığı Sözcülüğü', tanim: 'Cumhurbaşkanının sözünü halka taşır, soruları cevaplar, basını bilgilendirirsin.', kisa: [['Randevu ve Ziyaret', 'randevu']] },
    hk_sozcu: { ad: 'Hükûmet Sözcülüğü', tanim: 'Bakanların çalışmalarını açıklar, yanlış bilgiyi düzeltir, basını bilgilendirirsin.', kisa: [['Randevu ve Ziyaret', 'randevu']] },
    parti_sozcu: { ad: 'Parti Sözcülüğü', tanim: 'Partinin görüşünü açıklar, eleştirilere cevap verir, basınla ilişkiyi yürütürsün.', kisa: [['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    kol_bsk: { ad: 'Parti Kolu Başkanlığı', tanim: 'Kolunu toplar, kampüs ve mahalle çalışması yapar, Genel Başkana rapor sunarsın.', kisa: [['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    pdk_uye: { ad: 'Disiplin Kurulu Üyeliği', tanim: 'Dosyaları inceler, tarafları uzlaştırır, tüzüğü üyelere anlatırsın.', kisa: [['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    dernek_bsk: { ad: 'Dernek Başkanlığı', tanim: 'Gönüllüleri toplar, yardım ve eğitim çalışması yapar, derneğini kurumlara tanıtırsın.', kisa: [['Anketler', 'anket'], ['Randevu ve Ziyaret', 'randevu']] },
    sendika_bsk: { ad: 'Sendika Başkanlığı', tanim: 'İşyerlerini ziyaret eder, çalışanın hakkını anlatır, işverenle masaya oturursun.', kisa: [['Randevu ve Ziyaret', 'randevu']] }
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
      h = '<div class="ga-hero"><small class="ga-ust">Görev Masası</small><h2>Şu an bir makamın yok</h2><p>Bir makama seçildiğinde ya da atandığında (milletvekili, belediye başkanı, il başkanı, kol başkanı, dernek ya da sendika başkanı, sözcü, büyükelçi…) o makamın görevleri burada görünür.</p></div>';
    } else {
      h = '<div class="ga-hero"><small class="ga-ust">Görev Masası</small><h2>' + esc(roller.length === 1 ? m.unvan : roller.length + ' makamın var') + '</h2>' +
        '<p>Makamının sana verdiği işler tek ekranda. Her görevin bir bekleme süresi var; “Düzenlenebilir” yazanları şimdi yapabilirsin. Yaptığın her iş resmî kayda geçer.</p>' +
        '<div class="ga-kpi"><div><b>' + hazir + '</b><small>hazır görev</small></div><div><b>' + acik.length + '</b><small>açık program</small></div><div><b>' + bek + '</b><small>oy bekleyen anket</small></div></div></div><div class="msTam"></div><div class="mdYer"></div>';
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
    try { if (window.makamDosyaYukle) window.makamDosyaYukle(); } catch (_) {}
    try { window.MSI && MSI.yaz(); } catch (_) {}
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
    var gk = h.closest('[data-ga-g]'); if (gk) { ev.preventDefault(); if (gk.getAttribute('data-ga-g') === 'masa') window.gorevMasasiAc(); else window.anketlerAc(); return; }
    var kok = h.closest('#gaAnket,#gaMasa'); if (!kok) return;
    var b;
    if ((b = h.closest('[data-an-tab]'))) { ev.preventDefault(); S.sekme = b.getAttribute('data-an-tab'); S.sira = null; if (S.merkez) anketCiz(document.getElementById('gaAnket'), S.merkez); var ic = document.getElementById('icerik'); if (ic) ic.scrollTop = 0; return; }
    if ((b = h.closest('[data-ga-op]'))) {
      ev.preventDefault(); var kart = b.closest('[data-ga-kart]'); if (!kart) return;
      S.sec[kart.getAttribute('data-ga-kart')] = +b.getAttribute('data-ga-op');
      kart.querySelectorAll('[data-ga-op]').forEach(function (x) { x.setAttribute('aria-pressed', x === b ? 'true' : 'false'); });
      var oy = kart.querySelector('[data-ga-oy]'); if (oy) { oy.hidden = false; oy.style.display = ''; try { oy.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); } catch (_) {} } return;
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
