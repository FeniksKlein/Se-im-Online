/* 09.12.2026 · SİYASET MÜZESİ (Onur Galerisi) + PAYLAŞILABİLİR KARİYER KARTI
   Arka uç: sql/zz_20261209_siyaset_muzesi.sql (siyaset_muzesi — 10 dk önbellek, kariyer_karti).
   Girişler: Menü › Siyaset › Siyaset Müzesi, arama; müzede "Kariyer kartımı oluştur".
   Kart görseli 1080×1350 PNG; telefonun paylaş menüsüyle X/Instagram'a gider. Kartta oyunun web adresi YOKTUR (kural).
   Sınıf öneki sm-. */
(function () {
  "use strict";
  if (window.SO_SIYASET_MUZESI_V1) return;
  window.SO_SIYASET_MUZESI_V1 = true;

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function el(id) { return document.getElementById(id); }
  function tarih(z) { try { return new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "long", year: "numeric", timeZone: "Europe/Istanbul" }); } catch (_) { return ""; } }
  function bas(s) { s = String(s || ""); return s ? s.charAt(0).toLocaleUpperCase("tr-TR") + s.slice(1) : s; }
  function hata(err) { var m = String(err && err.message || err); toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function kisiLink(p) {
    if (!p) return "—";
    var ad = k(p.ad || p.kad) + (p.kapali ? ' <small class="sm-kapali">(hesap kapalı)</small>' : "");
    return p.kapali || !p.kad ? "<b>" + ad + "</b>" : '<b class="sm-link" onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(p.kad).replace(/'/g, "%27") + '\'))">' + ad + "</b>";
  }
  function portreHtml(p, boy) { try { return typeof portre === "function" && p && p.kad ? portre(p.kad, (p.makam_parti || p.parti || {}).renk, boy) : ""; } catch (_) { return ""; } }
  function cip(pa) { return pa && pa.kisa ? '<span class="sm-cip" style="--r:' + k(pa.renk || "#6e7fb8") + '">' + k(pa.kisa) + "</span>" : '<span class="sm-cip" style="--r:#6e7fb8">Bağımsız</span>'; }

  var SERIF = '"Iowan Old Style","Palatino Linotype","Book Antiqua",Palatino,Georgia,"Noto Serif","Times New Roman",serif';
  var ROMA = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
  function sayi(n) { return Number(n || 0).toLocaleString("tr-TR"); }
  function yuzde(n) { return n == null ? "—" : "%" + String(n).replace(".", ","); }
  function tarihKisa(z) { try { return new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "short", year: "numeric", timeZone: "Europe/Istanbul" }); } catch (_) { return ""; } }

  function stil() {
    if (el("smStil2")) return;
    var s = document.createElement("style"); s.id = "smStil2";
    s.textContent = ""
      + ".smm{color:#EFE9DA;margin:-4px -2px 0;--altin:#e3c789;--altin2:#b8954f;--koyu:#0b0f1d}"
      + ".smm *{box-sizing:border-box}"
      + ".smm .serif{font-family:" + SERIF + "}"
      /* giriş */
      + ".sm-giris{position:relative;border-radius:22px;overflow:hidden;background:radial-gradient(120% 90% at 50% 0%,#24304f 0%,#111729 55%,#0a0d18 100%);border:1px solid #e3c78955;padding:0 0 18px;box-shadow:0 20px 50px rgba(0,0,0,.45)}"
      + ".sm-giris svg.bina{display:block;width:100%;height:auto}"
      + ".sm-giris .isik{position:absolute;inset:0;pointer-events:none;background:conic-gradient(from 200deg at 50% -10%,transparent 0deg,rgba(227,199,137,.10) 12deg,transparent 24deg,rgba(227,199,137,.07) 38deg,transparent 52deg);animation:smIsik 9s ease-in-out infinite alternate}"
      + "@keyframes smIsik{from{transform:translateX(-6%)}to{transform:translateX(6%)}}"
      + ".sm-giris .metin{text-align:center;padding:0 16px;margin-top:-4px;position:relative}"
      + ".sm-giris .ust{font-size:11.5px;letter-spacing:3.2px;color:var(--altin);font-weight:700}"
      + ".sm-giris h1{margin:6px 0 4px;font-size:30px;line-height:1.1;font-weight:700;letter-spacing:.5px;color:#fbf3df}"
      + ".sm-giris .alt{font-size:14px;color:#cfc6b1;line-height:1.5;margin:0 auto;max-width:520px}"
      + ".sm-cizgi{display:flex;align-items:center;gap:10px;justify-content:center;margin:12px auto 0;color:var(--altin)}.sm-cizgi i{display:block;height:1px;width:64px;background:linear-gradient(90deg,transparent,var(--altin))}.sm-cizgi i:last-child{transform:scaleX(-1)}"
      /* bilet */
      + ".sm-bilet{display:flex;margin:16px 12px 0;border-radius:14px;overflow:hidden;background:linear-gradient(100deg,#f2e3bd,#e2c88d);color:#2a1d07;box-shadow:0 10px 24px rgba(0,0,0,.35);position:relative}"
      + ".sm-bilet .sol{flex:1;min-width:0;padding:12px 14px}.sm-bilet .sag{flex:none;width:104px;padding:12px 10px;border-left:2px dashed #8d6c2f88;text-align:center;display:flex;flex-direction:column;justify-content:center}"
      + ".sm-bilet small{display:block;font-size:10.5px;letter-spacing:1.6px;font-weight:800;color:#6b5020}.sm-bilet b{display:block;font-size:16px;margin-top:2px;overflow-wrap:anywhere}.sm-bilet .no{font-size:20px;letter-spacing:1px}"
      + ".sm-bilet:before,.sm-bilet:after{content:'';position:absolute;right:96px;width:16px;height:16px;border-radius:50%;background:#111729}.sm-bilet:before{top:-8px}.sm-bilet:after{bottom:-8px}"
      /* kat planı */
      + ".sm-plan{margin:18px 0 6px}.sm-plan h3{font-size:12px;letter-spacing:2.6px;color:var(--altin);margin:0 2px 8px;font-weight:800}"
      + ".sm-plan-izgara{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}"
      + ".sm-plan-izgara button{all:unset;cursor:pointer;display:flex;gap:10px;align-items:center;padding:11px 12px;border-radius:14px;background:#151b2e;border:1px solid #e3c78933;min-height:56px}"
      + ".sm-plan-izgara button:active{transform:scale(.98)}.sm-plan-izgara em{font-style:normal;flex:none;width:34px;height:34px;border-radius:50%;display:grid;place-items:center;border:1px solid var(--altin);color:var(--altin);font-size:13px;font-weight:700}"
      + ".sm-plan-izgara span{min-width:0}.sm-plan-izgara b{display:block;font-size:13.5px;line-height:1.25;overflow-wrap:break-word;hyphens:manual;color:#f3ead4}.sm-plan-izgara small{display:block;font-size:11.5px;color:#a99f88;margin-top:2px}"
      /* salon */
      + ".sm-salon{margin:22px 0 0;border-radius:22px;padding:18px 14px 16px;position:relative;overflow:hidden;border:1px solid #ffffff14;scroll-margin-top:10px}"
      + ".sm-salon:before{content:'';position:absolute;inset:0;pointer-events:none;background-image:radial-gradient(circle at 20px 20px,rgba(255,255,255,.035) 2px,transparent 3px),radial-gradient(circle at 0 0,rgba(255,255,255,.02) 2px,transparent 3px);background-size:40px 40px}"
      + ".sm-salon>*{position:relative}"
      + ".sm-duvar-lacivert{background:linear-gradient(180deg,#1a2342,#10162b)}.sm-duvar-bordo{background:linear-gradient(180deg,#3a1522,#1f0c14)}.sm-duvar-yesil{background:linear-gradient(180deg,#14302a,#0b1a17)}"
      + ".sm-duvar-kum{background:linear-gradient(180deg,#2d2618,#17130c)}.sm-duvar-gri{background:linear-gradient(180deg,#22252e,#121419)}.sm-duvar-gece{background:linear-gradient(180deg,#141a33,#0a0d1a)}"
      + ".sm-salon-bas{text-align:center;margin-bottom:14px}.sm-salon-bas .no{display:inline-grid;place-items:center;width:40px;height:40px;border-radius:50%;border:1.5px solid var(--altin);color:var(--altin);font-size:15px;font-weight:700}"
      + ".sm-salon-bas small{display:block;font-size:11px;letter-spacing:3px;color:var(--altin);font-weight:800;margin-top:8px}.sm-salon-bas h2{margin:4px 0 4px;font-size:24px;font-weight:700;color:#fbf3df;line-height:1.2}"
      + ".sm-salon-bas p{margin:0 auto;font-size:13.5px;color:#c9c0aa;line-height:1.5;max-width:460px}"
      /* çerçeve + künye */
      + ".sm-duvar{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px 12px}.sm-duvar .buyuk{grid-column:1/-1;max-width:280px;width:100%;justify-self:center}"
      + ".sm-eser{position:relative;display:flex;flex-direction:column;align-items:center;cursor:pointer}"
      + ".sm-eser .spot{position:absolute;top:-18px;left:0;width:100%;height:70%;background:radial-gradient(50% 60% at 50% 0%,rgba(255,236,190,.16),transparent 70%);pointer-events:none}"
      + ".sm-cerceve{width:100%;padding:9px;border-radius:4px;background:linear-gradient(145deg,#7d5f28,#e8cf94 22%,#9c7a38 46%,#f6e6b4 70%,#7d5f28);box-shadow:inset 0 0 0 2px #4b3816,inset 0 0 0 5px #c9a85f55,0 16px 30px rgba(0,0,0,.55)}"
      + ".sm-cerceve.gumus{background:linear-gradient(145deg,#5d6170,#dfe3ea 22%,#8a8f9c 46%,#f2f4f7 70%,#5d6170);box-shadow:inset 0 0 0 2px #2c2f37,inset 0 0 0 5px #ffffff33,0 16px 30px rgba(0,0,0,.55)}"
      + ".sm-cerceve .ic{aspect-ratio:4/5;border:3px solid #2c200b;background:radial-gradient(90% 70% at 50% 28%,#3b4566,#151b2e 70%);display:grid;place-items:center;overflow:hidden;position:relative}"
      + ".sm-cerceve.gumus .ic{border-color:#1c1e24;background:radial-gradient(90% 70% at 50% 28%,#5a2a39,#1d0c13 70%)}"
      + ".sm-cerceve .ic .portre,.sm-cerceve .ic svg{width:72%!important;height:auto!important;max-width:150px;filter:drop-shadow(0 8px 14px rgba(0,0,0,.5))}"
      + ".sm-cerceve .ic:after{content:'';position:absolute;inset:0;background:linear-gradient(115deg,rgba(255,255,255,.10),transparent 35%);pointer-events:none}"
      + ".sm-kurdele{position:absolute;top:12px;right:-30px;transform:rotate(38deg);background:#1f8a4c;color:#fff;font-size:10.5px;font-weight:800;letter-spacing:1.2px;padding:3px 34px;box-shadow:0 2px 6px rgba(0,0,0,.4);z-index:2}"
      + ".sm-kunye{width:92%;margin-top:10px;padding:8px 10px 9px;border-radius:3px;text-align:center;background:linear-gradient(180deg,#e9d39e,#c4a25e);color:#2a1d07;box-shadow:0 1px 0 #fff7 inset,0 4px 10px rgba(0,0,0,.4);border:1px solid #8d6c2f}"
      + ".sm-kunye.gumus{background:linear-gradient(180deg,#e9ecf1,#b8bec9);border-color:#6d7380;color:#1b1e25}"
      + ".sm-kunye small{display:block;font-size:9.5px;letter-spacing:1.8px;font-weight:800;opacity:.8}.sm-kunye b{display:block;font-size:15px;line-height:1.2;margin:3px 0 2px;overflow-wrap:anywhere}.sm-kunye span{display:block;font-size:11.5px;line-height:1.35;opacity:.9}"
      + ".sm-duvar .buyuk .sm-kunye b{font-size:18px}.sm-duvar .buyuk .sm-kunye span{font-size:12.5px}"
      + ".sm-bos-cerceve .ic{background:repeating-linear-gradient(135deg,#151b2e 0 10px,#11162a 10px 20px)}.sm-bos-cerceve .ic em{font-style:normal;font-size:12px;color:#a99f88;text-align:center;padding:0 10px;line-height:1.45}"
      + ".sm-bos-cerceve{opacity:.75;cursor:default}"
      /* zaman şeridi */
      + ".sm-zaman{margin:16px 0 2px;padding:10px 12px;border-radius:14px;background:#0000002e;border:1px solid #ffffff12}.sm-zaman small{display:block;font-size:10.5px;letter-spacing:1.8px;color:var(--altin);font-weight:800;margin-bottom:8px}"
      + ".sm-zaman .cizgi{position:relative;height:30px}.sm-zaman .cizgi:before{content:'';position:absolute;left:0;right:0;top:14px;height:2px;background:linear-gradient(90deg,#e3c78933,#e3c789)}"
      + ".sm-zaman .nokta{position:absolute;top:7px;width:16px;height:16px;margin-left:-8px;border-radius:50%;border:2px solid #0b0f1d;box-shadow:0 0 0 2px var(--altin)}"
      + ".sm-zaman .uclar{display:flex;justify-content:space-between;font-size:11px;color:#a99f88}"
      /* madalyon (genel başkanlar) */
      + ".sm-kanat{margin-top:12px;border-radius:16px;background:#00000033;border:1px solid #ffffff12;overflow:hidden}"
      + ".sm-kanat .bayrak{display:flex;align-items:center;gap:10px;padding:10px 12px;background:linear-gradient(90deg,var(--r),transparent);border-bottom:1px solid #ffffff14}"
      + ".sm-kanat .bayrak b{font-size:15px;color:#fff;text-shadow:0 1px 2px #0008;overflow-wrap:anywhere}.sm-kanat .bayrak em{font-style:normal;flex:none;font-size:12px;font-weight:800;background:#0006;color:#fff;padding:2px 8px;border-radius:8px}"
      + ".sm-zincir{display:flex;gap:12px;overflow-x:auto;padding:14px 12px 12px;scrollbar-width:thin}"
      + ".sm-madalyon{flex:none;width:112px;text-align:center;cursor:pointer}.sm-madalyon .yuz{width:78px;height:78px;margin:0 auto;border-radius:50%;padding:4px;background:conic-gradient(from 0deg,#8d6c2f,#f1dca6,#8d6c2f,#f1dca6,#8d6c2f)}"
      + ".sm-madalyon .yuz>div{width:100%;height:100%;border-radius:50%;overflow:hidden;display:grid;place-items:center;background:#151b2e}.sm-madalyon .yuz .portre,.sm-madalyon .yuz svg{width:100%!important;height:100%!important}"
      + ".sm-madalyon b{display:block;font-size:13px;margin-top:6px;line-height:1.25;overflow-wrap:anywhere;color:#f3ead4}.sm-madalyon small{display:block;font-size:11px;color:#b9b09b;line-height:1.35;margin-top:2px}"
      + ".sm-madalyon .gor{display:inline-block;margin-top:4px;font-size:10px;font-weight:800;letter-spacing:1px;color:#0b2a17;background:#5fd08f;border-radius:7px;padding:1px 6px}"
      /* seçim arşivi */
      + ".sm-belge{background:linear-gradient(180deg,#f4ead1,#e5d5ac);color:#2a1d07;border-radius:6px;padding:14px 14px 12px;margin-top:12px;box-shadow:0 10px 24px rgba(0,0,0,.45);position:relative}"
      + ".sm-belge:before{content:'';position:absolute;inset:6px;border:1px solid #8d6c2f66;border-radius:3px;pointer-events:none}"
      + ".sm-belge .bas{display:flex;justify-content:space-between;gap:10px;align-items:baseline;border-bottom:1px solid #8d6c2f66;padding-bottom:8px;margin-bottom:10px}"
      + ".sm-belge .bas b{font-size:16px;line-height:1.25}.sm-belge .bas small{flex:none;font-size:11.5px;color:#6b5020;font-weight:700;text-align:right}"
      + ".sm-aday{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:4px 10px;align-items:center;margin:8px 0}.sm-aday b{font-size:14.5px;overflow-wrap:anywhere}.sm-aday .oran{font-size:15px;font-weight:800}"
      + ".sm-aday .bar{grid-column:1/-1;height:8px;border-radius:4px;background:#00000014;overflow:hidden}.sm-aday .bar i{display:block;height:100%;border-radius:4px}"
      + ".sm-belge.muhurlu{padding-bottom:88px}.sm-muhur{position:absolute;right:16px;bottom:10px;width:74px;height:74px;border-radius:50%;border:3px solid #b03a2e;color:#b03a2e;display:grid;place-items:center;text-align:center;font-size:11px;font-weight:900;letter-spacing:1px;transform:rotate(-14deg);opacity:.85;line-height:1.1}"
      + ".sm-belge .dip{font-size:11.5px;color:#6b5020;margin-top:6px}"
      + ".sm-meclis svg{display:block;width:100%;height:auto;margin-top:4px}"
      + ".sm-lejant{display:flex;flex-wrap:wrap;gap:6px 12px;margin-top:6px;font-size:12px}.sm-lejant span{display:inline-flex;align-items:center;gap:5px}.sm-lejant i{width:10px;height:10px;border-radius:50%;display:inline-block}"
      /* kanunlar */
      + ".sm-gazete{background:#f4ecd8;color:#211708;border-radius:6px;padding:12px 12px 6px;box-shadow:0 10px 24px rgba(0,0,0,.45)}"
      + ".sm-gazete .baslik{text-align:center;border-top:3px double #211708;border-bottom:3px double #211708;padding:6px 0 5px;margin-bottom:8px}.sm-gazete .baslik b{display:block;font-size:22px;letter-spacing:2px}.sm-gazete .baslik small{font-size:11px;letter-spacing:1px}"
      + ".sm-kanun{display:flex;gap:10px;padding:9px 0;border-bottom:1px solid #21170822}.sm-kanun:last-child{border-bottom:0}.sm-kanun .n{flex:none;width:52px;font-size:11px;font-weight:800;color:#7a5a1f;line-height:1.3}"
      + ".sm-kanun div{min-width:0}.sm-kanun b{display:block;font-size:14px;line-height:1.3;overflow-wrap:anywhere}.sm-kanun small{display:block;font-size:11.5px;color:#5c4a2b;margin-top:2px;line-height:1.35}"
      /* vitrin (ilkler) */
      + ".sm-vitrinler{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}"
      + ".sm-vitrin{position:relative;border-radius:10px;padding:14px 10px 10px;text-align:center;background:linear-gradient(180deg,rgba(255,255,255,.08),rgba(255,255,255,.02));border:1px solid rgba(255,255,255,.18);box-shadow:inset 0 1px 0 rgba(255,255,255,.2)}"
      + ".sm-vitrin:after{content:'';position:absolute;top:0;left:12%;width:30%;height:100%;background:linear-gradient(100deg,transparent,rgba(255,255,255,.07),transparent);pointer-events:none}"
      + ".sm-vitrin .obje{width:54px;height:54px;margin:0 auto 6px;color:var(--altin)}.sm-vitrin .kaide{height:8px;margin:0 18% 8px;border-radius:3px;background:linear-gradient(180deg,#e3c789,#8d6c2f)}"
      + ".sm-vitrin .env{font-size:9.5px;letter-spacing:1.6px;color:#a99f88;font-weight:800}.sm-vitrin b{display:block;font-size:12.5px;letter-spacing:.6px;color:var(--altin);margin:4px 0 4px;line-height:1.3}"
      + ".sm-vitrin p{margin:0;font-size:13.5px;color:#f3ead4;line-height:1.35;overflow-wrap:anywhere;font-weight:650}.sm-vitrin small{display:block;font-size:11.5px;color:#b9b09b;margin-top:4px;line-height:1.35}"
      /* rekorlar */
      + ".sm-rekor{display:flex;gap:12px;align-items:center;padding:12px;border-radius:14px;background:linear-gradient(120deg,#2b2412,#171309);border:1px solid #e3c78944;margin-top:10px}"
      + ".sm-rekor .defne{flex:none;width:54px;height:54px;color:var(--altin)}.sm-rekor div{flex:1;min-width:0}.sm-rekor small{display:block;font-size:10.5px;letter-spacing:1.4px;color:var(--altin);font-weight:800;line-height:1.35}"
      + ".sm-rekor p{margin:4px 0 0;font-size:14px;color:#f3ead4;overflow-wrap:anywhere}.sm-rekor .deger{flex:none;max-width:38%;text-align:right;font-size:19px;font-weight:700;color:#fbf3df;overflow-wrap:anywhere}"
      /* hatıra */
      + ".sm-hatira{margin:22px 0 4px;border-radius:22px;padding:18px 14px;text-align:center;background:linear-gradient(135deg,#3b2a12,#1a2140);border:1px solid #e3c78966}"
      + ".sm-hatira h2{margin:6px 0 4px;font-size:22px;color:#fbf3df}.sm-hatira p{margin:0 0 12px;font-size:13.5px;color:#d6ccb4;line-height:1.5}.sm-hatira .btn{margin:0;min-height:50px}"
      + ".sm-dip{text-align:center;font-size:11.5px;color:#8c8572;margin:14px 0 4px;line-height:1.6}"
      + ".sm-link{cursor:pointer}.sm-kapali{opacity:.75;font-weight:500}"
      + ".sm-bos{font-size:13.5px;color:#b9b09b;text-align:center;padding:14px 6px;line-height:1.5}"
      + ".sm-onizle{width:100%;border-radius:14px;display:block;margin:6px 0 10px;border:1px solid #ffffff22}"
      + ".sm-form label{display:block;font-size:15px;font-weight:650;margin:12px 0 6px}.sm-form input{width:100%;min-width:0;box-sizing:border-box;font-size:16px!important;min-height:48px}"
      + ".sm-gir{animation:smGir .7s ease both}@keyframes smGir{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}"
      + "@media(prefers-reduced-motion:reduce){.sm-giris .isik,.sm-gir{animation:none}}"
      + "@media(max-width:350px){.sm-duvar{gap:12px 8px}.sm-kunye b{font-size:13.5px}.sm-giris h1{font-size:26px}.sm-plan-izgara b{font-size:12.5px}.sm-vitrinler{gap:8px}}";
    document.head.appendChild(s);
  }

  /* ---------- SVG süsler ---------- */
  function binaSvg() {
    var kolon = "";
    for (var i = 0; i < 6; i++) {
      var x = 58 + i * 50;
      kolon += '<g><rect x="' + (x - 9) + '" y="122" width="18" height="104" fill="url(#smKolon)"/><rect x="' + (x - 13) + '" y="116" width="26" height="7" rx="1.5" fill="#e3c789"/><rect x="' + (x - 12) + '" y="226" width="24" height="6" fill="#c9a85f"/>'
        + '<line x1="' + (x - 4) + '" y1="124" x2="' + (x - 4) + '" y2="224" stroke="#0000001f"/><line x1="' + (x + 4) + '" y1="124" x2="' + (x + 4) + '" y2="224" stroke="#0000001f"/></g>';
    }
    return '<svg class="bina" viewBox="0 0 360 262" role="img" aria-label="Siyaset Müzesi binası"><defs>'
      + '<linearGradient id="smKolon" x1="0" x2="1"><stop offset="0" stop-color="#cdb27a"/><stop offset=".45" stop-color="#f6e7c0"/><stop offset="1" stop-color="#b8954f"/></linearGradient>'
      + '<linearGradient id="smAlin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f3dfaa"/><stop offset="1" stop-color="#b8954f"/></linearGradient>'
      + '<radialGradient id="smKapi" cx=".5" cy=".3" r=".8"><stop offset="0" stop-color="#ffe9b5"/><stop offset=".6" stop-color="#d4a24a"/><stop offset="1" stop-color="#5a3d12"/></radialGradient>'
      + '<radialGradient id="smGok" cx=".5" cy="0" r="1"><stop offset="0" stop-color="#2d3a63"/><stop offset="1" stop-color="#0d1222" stop-opacity="0"/></radialGradient></defs>'
      + '<rect width="360" height="262" fill="url(#smGok)"/>'
      + '<g fill="#ffffff" opacity=".5"><circle cx="30" cy="28" r=".9"/><circle cx="78" cy="14" r=".7"/><circle cx="300" cy="22" r="1"/><circle cx="332" cy="54" r=".7"/><circle cx="250" cy="10" r=".6"/><circle cx="118" cy="40" r=".6"/></g>'
      + '<polygon points="180,34 330,94 30,94" fill="url(#smAlin)"/><polygon points="180,44 314,90 46,90" fill="#1b2340"/>'
      + '<g transform="translate(180 70)" fill="none" stroke="#e3c789" stroke-width="1.6"><circle r="13"/><path d="M-20 6 q6 -14 0 -26 M20 6 q-6 -14 0 -26" stroke-linecap="round"/><path d="M-6 -2 l6 -7 l6 7 l-6 7z" fill="#e3c789"/></g>'
      + '<rect x="26" y="94" width="308" height="22" fill="#e3c789"/><rect x="26" y="94" width="308" height="22" fill="none" stroke="#8d6c2f"/>'
      + '<text x="180" y="110" text-anchor="middle" font-family=' + "'" + SERIF + "'" + ' font-size="12.5" font-weight="700" letter-spacing="5" fill="#2a1d07">SİYASET MÜZESİ</text>'
      + kolon
      + '<rect x="160" y="160" width="40" height="66" rx="20" fill="url(#smKapi)"/><rect x="179" y="168" width="2" height="58" fill="#5a3d1288"/>'
      + '<rect x="16" y="232" width="328" height="8" fill="#c9a85f"/><rect x="8" y="240" width="344" height="8" fill="#b8954f"/><rect x="0" y="248" width="360" height="14" fill="#8d6c2f"/>'
      + '</svg>';
  }
  var OBJE = {
    "1": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 8h22l6 6v32H14z"/><path d="M36 8v6h6"/><path d="M19 20h18M19 26h18M19 32h12"/><circle cx="34" cy="40" r="5"/></svg>',
    "2": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><path d="M14 46V8"/><path d="M14 9c8-4 14 4 24 0v18c-10 4-16-4-24 0"/></svg>',
    "3": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><path d="M8 46V24l10 6v-6l10 6v-6l10 6V12h8v34z"/><path d="M14 38h4M24 38h4M34 38h4"/></svg>',
    "4": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><rect x="8" y="10" width="38" height="34" rx="2"/><path d="M14 18h26M14 24h12M14 30h12M14 36h12M30 24h10v12H30z"/></svg>',
    "5": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><circle cx="18" cy="18" r="6"/><circle cx="36" cy="18" r="6"/><path d="M8 42c0-8 5-12 10-12s10 4 10 12M26 42c0-8 5-12 10-12s10 4 10 12"/></svg>',
    "6": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><path d="M27 8L8 18h38z"/><path d="M12 20v18M20 20v18M34 20v18M42 20v18M27 20v18"/><path d="M6 40h42M4 46h46"/></svg>',
    "7": '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="2"><path d="M8 46V20l12-8 12 8v26"/><path d="M32 46V26h14v20"/><path d="M15 28h10M15 35h10M37 32h4M37 38h4"/></svg>'
  };
  var DEFNE = '<svg viewBox="0 0 54 54" fill="none" stroke="currentColor" stroke-width="1.8"><path d="M27 46c-10-3-17-12-17-24M27 46c10-3 17-12 17-24" stroke-linecap="round"/>'
    + '<g fill="currentColor" stroke="none" opacity=".9"><ellipse cx="11" cy="22" rx="2.2" ry="4.2" transform="rotate(-20 11 22)"/><ellipse cx="12.5" cy="30" rx="2.2" ry="4.2" transform="rotate(-40 12.5 30)"/><ellipse cx="17" cy="37" rx="2.2" ry="4.2" transform="rotate(-60 17 37)"/>'
    + '<ellipse cx="43" cy="22" rx="2.2" ry="4.2" transform="rotate(20 43 22)"/><ellipse cx="41.5" cy="30" rx="2.2" ry="4.2" transform="rotate(40 41.5 30)"/><ellipse cx="37" cy="37" rx="2.2" ry="4.2" transform="rotate(60 37 37)"/></g>'
    + '<path d="M27 14l3 6 6.5.8-4.8 4.4 1.3 6.4L27 28.4l-6 3.2 1.3-6.4-4.8-4.4 6.5-.8z" fill="currentColor" stroke="none"/></svg>';

  /* Meclis yarım dairesi: her sandalye bir nokta */
  function meclisSvg(dagilim, toplam) {
    var N = 0, renkler = [];
    (dagilim || []).forEach(function (d) { for (var i = 0; i < d.n; i++) renkler.push(d.renk || "#8a94b0"); N += d.n; });
    if (!N) return "";
    var satir = Math.max(4, Math.min(14, Math.round(Math.sqrt(N / 3.2)))), r0 = 0.34, r1 = 1.0, oranlar = [], top = 0, i, j;
    for (i = 0; i < satir; i++) { var r = r0 + (r1 - r0) * i / (satir - 1); oranlar.push(r); top += r; }
    var yer = [], kalan = N;
    for (i = 0; i < satir; i++) { var n = i === satir - 1 ? kalan : Math.round(N * oranlar[i] / top); n = Math.max(1, Math.min(n, kalan)); kalan -= n; yer.push(n); }
    var noktalar = [];
    for (i = 0; i < satir; i++) for (j = 0; j < yer[i]; j++) { var a = Math.PI * (yer[i] === 1 ? 0.5 : j / (yer[i] - 1)); noktalar.push({ a: a, r: oranlar[i] }); }
    noktalar.sort(function (p, q) { return q.a - p.a || p.r - q.r; });
    var W = 360, H = 190, cx = 180, cy = 182, R = 168, rr = Math.max(1.6, Math.min(5, 0.55 * R / satir));
    var h = '<svg viewBox="0 0 ' + W + " " + H + '" role="img" aria-label="Meclis sandalye dağılımı">';
    noktalar.forEach(function (p, k2) { h += '<circle cx="' + (cx + Math.cos(p.a) * p.r * R).toFixed(1) + '" cy="' + (cy - Math.sin(p.a) * p.r * R).toFixed(1) + '" r="' + rr.toFixed(2) + '" fill="' + k(renkler[k2]) + '"/>'; });
    h += '<text x="180" y="176" text-anchor="middle" font-family=' + "'" + SERIF + "'" + ' font-size="20" font-weight="700" fill="#2a1d07">' + sayi(toplam || N) + "</text>";
    return h + "</svg>";
  }

  /* ---------- bileşenler ---------- */
  function cerceve(x, o) {
    o = o || {};
    var mp = x.makam_parti || x.parti;
    return '<div class="sm-eser' + (o.buyuk ? " buyuk" : "") + '" ' + (x.kad && !x.kapali ? 'onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(x.kad).replace(/'/g, "%27") + '\'))"' : "") + '><span class="spot"></span>'
      + '<div class="sm-cerceve' + (o.gumus ? " gumus" : "") + '" style="position:relative;overflow:hidden">' + (x.gorevde ? '<span class="sm-kurdele">GÖREVDE</span>' : "") + '<div class="ic">' + portreHtml(x, 150) + "</div></div>"
      + '<div class="sm-kunye serif' + (o.gumus ? " gumus" : "") + '"><small>' + x.sira + ". " + o.unvan + "</small><b>" + k(x.ad || x.kad) + (x.kapali ? " <span class=\"sm-kapali\" style=\"display:inline;font-size:11px\">(hesap kapalı)</span>" : "") + "</b>"
      + "<span>" + (mp && mp.kisa ? k(mp.kisa) + " · " : "") + tarihKisa(x.bas) + " – " + (x.gorevde ? "görevde" : tarihKisa(x.bit)) + "</span>"
      + "<span>" + sayi(x.gun) + " gün" + (x.oy_orani != null ? " · oy " + yuzde(x.oy_orani) : "") + "</span></div></div>";
  }
  function bosCerceve(sira, unvan, gumus) {
    return '<div class="sm-eser sm-bos-cerceve"><div class="sm-cerceve' + (gumus ? " gumus" : "") + '"><div class="ic"><em class="serif">Bu çerçeve, tarihin yazılmasını bekliyor.</em></div></div>'
      + '<div class="sm-kunye serif' + (gumus ? " gumus" : "") + '"><small>' + sira + ". " + unvan + "</small><b>—</b><span>Gelecekteki makam sahibi</span></div></div>";
  }
  function zamanSeridi(liste, acilis) {
    if (!liste.length) return "";
    var bas0 = new Date(acilis || liste[0].bas).getTime(), son = Date.now(), aralik = Math.max(1, son - bas0);
    return '<div class="sm-zaman"><small>GÖREV ZAMAN ÇİZELGESİ</small><div class="cizgi">' + liste.map(function (x) {
      var p = Math.max(2, Math.min(98, (new Date(x.bas).getTime() - bas0) / aralik * 100));
      return '<span class="nokta" title="' + k(x.ad) + '" style="left:' + p.toFixed(1) + "%;background:" + k((x.makam_parti || {}).renk || "#e3c789") + '"></span>';
    }).join("") + '</div><div class="uclar"><span>' + tarihKisa(bas0) + "</span><span>bugün</span></div></div>";
  }
  function salon(id, no, renk, ust, baslik, alt, ic) {
    return '<section class="sm-salon sm-gir ' + renk + '" id="' + id + '"><div class="sm-salon-bas"><span class="no serif">' + ROMA[no] + "</span><small>" + ust + '</small><h2 class="serif">' + baslik + "</h2><p>" + alt + "</p></div>" + ic + "</section>";
  }

  function ciz(kap) {
    API.rpc("siyaset_muzesi").then(function (m) {
      var sy = m.sayilar || {}, zv = m.ziyaret || {}, cb = m.cb || [], tb = m.tbmm || [], gb = m.genel_baskanlar || [], cs = m.cb_secimleri || [], gs = m.genel_secimler || [], kn = m.kanunlar || {}, il = m.ilkler || [], rk = m.rekorlar || [];
      var salonlar = [
        ["smS1", "Cumhur\u00adbaşkanları", cb.length + " portre"], ["smS2", "Meclis Başkan\u00adları", tb.length + " portre"], ["smS3", "Genel Başkanlar", gb.length + " parti"],
        ["smS4", "Seçim Arşivi", (cs.length + gs.length) + " belge"], ["smS5", "Kanunlar", sayi(kn.toplam) + " kanun"], ["smS6", "İlkler Vitrini", il.length + " eser"], ["smS7", "Rekorlar", rk.length + " rekor"], ["smS8", "Hatıra Köşesi", "kariyer kartı"]
      ];
      var h = '<div class="smm">';
      // GİRİŞ
      h += '<div class="sm-giris sm-gir"><span class="isik"></span>' + binaSvg() + '<div class="metin"><div class="ust">MİLLÎ SİYASİ TARİH KOLEKSİYONU</div><h1 class="serif">Siyaset Müzesi</h1>'
        + '<p class="alt">Bu ülkeyi yönetenlerin, kürsüye çıkanların ve tarihe ilk adı yazılanların hikâyesi. Burada yazılan tarih silinmez.</p>'
        + '<div class="sm-cizgi"><i></i><span class="serif" style="font-size:12px;letter-spacing:2px">KURULUŞ · ' + k(tarih(m.acilis)).toLocaleUpperCase("tr-TR") + "</span><i></i></div></div>"
        + '<div class="sm-bilet"><div class="sol"><small>GİRİŞ BİLETİ · ZİYARETÇİ</small><b class="serif">' + k((window.D && D.durum && D.durum.profil && (D.durum.profil.ad_soyad || D.durum.profil.kad)) || "Değerli Ziyaretçi") + "</b>"
        + '<small style="margin-top:6px">BUGÜN ' + sayi(zv.bugun) + " ZİYARETÇİ · " + sayi(sy.oyuncu) + ' VATANDAŞ</small></div><div class="sag"><small>NO</small><b class="no serif">' + String(zv.toplam || 1).padStart(6, "0") + '</b><small style="margin-top:4px">ÜCRETSİZ</small></div></div></div>';
      // KAT PLANI
      h += '<div class="sm-plan sm-gir"><h3>KAT PLANI · SALONLAR</h3><div class="sm-plan-izgara">' + salonlar.map(function (s2, i) {
        return '<button type="button" onclick="smSalonaGit(\'' + s2[0] + '\')"><em class="serif">' + ROMA[i + 1] + "</em><span><b>" + s2[1] + "</b><small>" + s2[2] + "</small></span></button>";
      }).join("") + "</div></div>";
      // I. CUMHURBAŞKANLARI
      var cbIc = '<div class="sm-duvar">';
      var sirala = function (l) { return l.slice().sort(function (a, b) { return (b.gorevde ? 1 : 0) - (a.gorevde ? 1 : 0) || new Date(b.bas) - new Date(a.bas); }); };
      var cbTers = sirala(cb);
      if (cbTers.length) { cbIc += cerceve(cbTers[0], { buyuk: true, unvan: "CUMHURBAŞKANI" }); cbTers.slice(1).forEach(function (x) { cbIc += cerceve(x, { unvan: "CUMHURBAŞKANI" }); }); }
      cbIc += bosCerceve(cb.length + 1, "CUMHURBAŞKANI");
      cbIc += "</div>" + zamanSeridi(cb, m.acilis);
      h += salon("smS1", 1, "sm-duvar-lacivert", "BİRİNCİ SALON", "Cumhurbaşkanları", "Devletin başı, milletin birliğinin temsilcisi. Halkın oyuyla seçilen her Cumhurbaşkanı bu duvarda yaldızlı çerçevesiyle yer alır.", cbIc);
      // II. MECLİS BAŞKANLARI
      var tbIc = '<div class="sm-duvar">', tbTers = sirala(tb);
      if (tbTers.length) { tbIc += cerceve(tbTers[0], { buyuk: true, gumus: true, unvan: "TBMM BAŞKANI" }); tbTers.slice(1).forEach(function (x) { tbIc += cerceve(x, { gumus: true, unvan: "TBMM BAŞKANI" }); }); }
      tbIc += bosCerceve(tb.length + 1, "TBMM BAŞKANI", true) + "</div>" + zamanSeridi(tb, m.acilis);
      h += salon("smS2", 2, "sm-duvar-bordo", "İKİNCİ SALON", "Türkiye Büyük Millet Meclisi Başkanları", "Genel Kurul'u yöneten, Meclis'i temsil eden ve devlet protokolünde ikinci sırada yer alan başkanlar.", tbIc);
      // III. GENEL BAŞKANLAR
      var gbIc = gb.length ? gb.map(function (g) {
        var pa = g.parti || {};
        return '<div class="sm-kanat" style="--r:' + k(pa.renk || "#6e7fb8") + '"><div class="bayrak"><b class="serif">' + k(pa.ad) + "</b><em>" + k(pa.kisa) + (pa.kapali ? " · kapandı" : "") + '</em></div><div class="sm-zincir">'
          + g.liste.map(function (x, i) {
            return '<div class="sm-madalyon" ' + (x.kad && !x.kapali ? 'onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(x.kad).replace(/'/g, "%27") + '\'))"' : "") + '><div class="yuz"><div>' + portreHtml({ kad: x.kad, parti: pa }, 70) + "</div></div><b>" + k(x.ad) + "</b><small>" + (i + 1) + ". Genel Başkan<br>" + tarihKisa(x.tarih) + "<br>kurultay oyu " + yuzde(x.oy_orani) + "</small>" + (x.gorevde ? '<span class="gor">GÖREVDE</span>' : "") + "</div>";
          }).join("") + "</div></div>";
      }).join("") : '<div class="sm-bos">Kurultaylar sonuçlandıkça genel başkanlar bu salona girer.</div>';
      h += salon("smS3", 3, "sm-duvar-yesil", "ÜÇÜNCÜ SALON", "Genel Başkanlar", "Partilerini kurultayda kazanarak yöneten liderler. Her parti kendi kanadında, seçildikleri sırayla.", gbIc);
      // IV. SEÇİM ARŞİVİ
      var sIc = "";
      cs.forEach(function (s2) {
        var kazanan = (s2.adaylar || []).filter(function (a) { return a.kazandi; })[0];
        sIc += '<div class="sm-belge serif' + (kazanan ? " muhurlu" : "") + '"><div class="bas"><b>Cumhurbaşkanlığı Seçimi · ' + (s2.tur === "cb2" ? "İkinci Tur" : "Birinci Tur") + "</b><small>" + tarihKisa(s2.tarih) + "<br>" + sayi(s2.katilim) + " oy</small></div>"
          + (s2.adaylar || []).map(function (a) {
            var renk = (a.aday_parti || {}).renk || "#6b5020";
            return '<div class="sm-aday"><b>' + k(a.ad) + (a.aday_parti ? ' <span style="font-size:12px;color:' + k(renk) + '">' + k(a.aday_parti.kisa) + "</span>" : "") + '</b><span class="oran">' + yuzde(a.oran) + '</span><span class="bar"><i style="width:' + Math.max(2, Number(a.oran || 0)) + "%;background:" + k(renk) + '"></i></span></div>';
          }).join("")
          + '<div class="dip">' + (kazanan ? k(kazanan.ad) + " Cumhurbaşkanı seçildi." : "Hiçbir aday salt çoğunluğa ulaşamadı; seçim ikinci tura kaldı.") + "</div>"
          + (kazanan ? '<span class="sm-muhur">SEÇİLDİ<br>' + new Date(s2.tarih).getFullYear() + "</span>" : "") + "</div>";
      });
      gs.forEach(function (s2) {
        sIc += '<div class="sm-belge serif sm-meclis"><div class="bas"><b>Milletvekili Genel Seçimi</b><small>' + tarihKisa(s2.tarih) + "<br>" + sayi(s2.katilim) + " oy</small></div>" + meclisSvg(s2.dagilim, s2.sandalye)
          + '<div class="sm-lejant">' + (s2.dagilim || []).map(function (d) { return '<span><i style="background:' + k(d.renk) + '"></i>' + k(d.kisa) + " <b>" + sayi(d.n) + "</b></span>"; }).join("") + '</div><div class="dip">Seçimle dolan sandalye: ' + sayi(s2.sandalye) + " / 600</div></div>";
      });
      h += salon("smS4", 4, "sm-duvar-kum", "DÖRDÜNCÜ SALON", "Seçim Arşivi", "Sandıktan çıkan millî iradenin belgeleri: oy oranları, ikinci turlar ve Meclis'in sandalye dağılımı.", sIc || '<div class="sm-bos">İlk seçim sonuçlandığında belgesi buraya konacak.</div>');
      // V. KANUNLAR
      var kIc = '<div class="sm-gazete serif"><div class="baslik"><b>KANUNLAR ARŞİVİ</b><small>Yürürlükteki kanun sayısı: ' + sayi(kn.toplam) + " · ilk " + (kn.ilk || []).length + " kanun</small></div>"
        + ((kn.ilk || []).length ? kn.ilk.map(function (x) {
          return '<div class="sm-kanun"><span class="n">' + x.sira + ". KANUN" + (x.no ? "<br>No " + k(x.no) : "") + "</span><div><b>" + k(x.baslik) + "</b><small>Teklif: " + k(x.kisi ? x.kisi.ad : "—") + " · " + tarihKisa(x.tarih) + "</small></div></div>";
        }).join("") : '<div class="sm-kanun"><div><b>Henüz yürürlüğe giren kanun yok.</b></div></div>') + "</div>";
      h += salon("smS5", 5, "sm-duvar-gri", "BEŞİNCİ SALON", "Kanunlar Salonu", "Meclis'te kabul edilip yürürlüğe giren ilk kanunlar ve onları teklif eden milletvekilleri.", kIc);
      // VI. İLKLER
      var iIc = il.length ? '<div class="sm-vitrinler">' + il.map(function (x, i) {
        return '<div class="sm-vitrin"><div class="obje">' + (OBJE[x.sira] || OBJE["1"]) + '</div><div class="kaide"></div><span class="env">ENV. NO ' + String(i + 1).padStart(3, "0") + '</span><b class="serif">' + k(String(x.baslik).toLocaleUpperCase("tr-TR")) + "</b><p>" + k(x.ne) + "</p><small>" + (x.kisi ? k(x.kisi.ad) + " · " : "") + tarihKisa(x.zaman) + "</small></div>";
      }).join("") + "</div>" : '<div class="sm-bos">İlkler yazıldıkça bu vitrinlere konacak.</div>';
      h += salon("smS6", 6, "sm-duvar-gece", "ALTINCI SALON", "İlkler Vitrini", "Tarihe ilk adı yazılanlar: ilk kanun, ilk parti, ilk şirket, ilk gazete ve daha fazlası. Her biri envanter numarasıyla korunur.", iIc);
      // VII. REKORLAR
      var rIc = rk.length ? rk.map(function (x) {
        var kim = x.kisi ? k(x.kisi.ad) : '<span style="color:' + k(x.renk || "#e3c789") + '">●</span> ' + k(x.ne || "");
        return '<div class="sm-rekor"><span class="defne">' + DEFNE + "</span><div><small>" + k(String(x.baslik).toLocaleUpperCase("tr-TR")) + "</small><p>" + kim + '</p></div><span class="deger serif">' + k(x.deger) + "</span></div>";
      }).join("") : '<div class="sm-bos">Rekorlar kırıldıkça bu salona girer.</div>';
      h += salon("smS7", 7, "sm-duvar-kum", "YEDİNCİ SALON", "Rekorlar Salonu", "Kırılmayı bekleyen rekorlar. Her rekorun sahibi, defne çelengiyle onurlandırılır.", rIc);
      // VIII. HATIRA
      h += '<section class="sm-hatira sm-gir" id="smS8"><span class="no serif" style="display:inline-grid;place-items:center;width:40px;height:40px;border-radius:50%;border:1.5px solid #e3c789;color:#e3c789">VIII</span>'
        + '<h2 class="serif">Hatıra Köşesi</h2><p>Müzeden çıkmadan kendi kariyer kartını al: makamların, zaferlerin ve rozetlerin tek bir zarif görselde. X ve Instagram\'da paylaş.</p>'
        + '<button class="btn altin" onclick="kariyerKartiAc()">Kariyer kartımı oluştur</button></section>';
      h += '<div class="sm-dip serif">Siyaset Müzesi Müdürlüğü · Koleksiyon 10 dakikada bir güncellenir.<br>Makam galerileri tarihtir; kapatılan hesaplar da kayıtta kalır. Rekor listelerinde yer almaz.</div>';
      h += "</div>";
      kap.innerHTML = h;
      try { if (typeof portreleriTazele === "function") portreleriTazele(kap); } catch (_) {}
    }, function (err) { kap.innerHTML = '<div class="sm-bos">' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</div>"; });
  }
  window.smSalonaGit = function (id) { var x = el(id); if (x) x.scrollIntoView({ behavior: "smooth", block: "start" }); };
  /* ---------- Kariyer kartı görseli ---------- */
  function renkAc(hex, oran) {
    var m = /^#?([0-9a-f]{6})$/i.exec(String(hex || "")); if (!m) return "#2b3a6b";
    var n = parseInt(m[1], 16), r = n >> 16, g = (n >> 8) & 255, b = n & 255;
    var f = function (c) { return Math.round(c * (1 - oran)); };
    return "rgb(" + f(r) + "," + f(g) + "," + f(b) + ")";
  }
  function kartCiz(d) {
    var W = 1080, H = 1350, c = document.createElement("canvas"); c.width = W; c.height = H;
    var x = c.getContext("2d"), renk = (d.parti && d.parti.renk) || "#3b4f9a";
    var fam = 'system-ui, -apple-system, "Segoe UI", Roboto, sans-serif';
    var gr = x.createLinearGradient(0, 0, W, H); gr.addColorStop(0, renkAc(renk, 0.35)); gr.addColorStop(0.55, "#141b3a"); gr.addColorStop(1, "#0b1024");
    x.fillStyle = gr; x.fillRect(0, 0, W, H);
    x.strokeStyle = "rgba(217,181,106,.75)"; x.lineWidth = 4; x.strokeRect(40, 40, W - 80, H - 80);
    x.fillStyle = "#efd59a"; x.font = "800 30px " + fam; x.fillText("KARİYER KARTI", 90, 130);
    if (d.muze) { x.textAlign = "right"; x.fillText("🏛️ SİYASET MÜZESİNDE", W - 90, 130); x.textAlign = "left"; }
    var ad = String(d.ad || d.kad || ""), boy = 92;
    x.font = "850 " + boy + "px " + fam; while (x.measureText(ad).width > W - 180 && boy > 48) { boy -= 4; x.font = "850 " + boy + "px " + fam; }
    x.fillStyle = "#ffffff"; x.fillText(ad, 90, 250);
    x.fillStyle = "rgba(255,255,255,.78)"; x.font = "500 38px " + fam;
    x.fillText([d.parti ? d.parti.ad : "Bağımsız", d.il].filter(Boolean).join(" · "), 90, 315, W - 180);
    var gorev = (d.simdiki || []).map(bas).join(" · ") || "Vatandaş";
    x.fillStyle = renk; x.fillRect(90, 360, 8, 70);
    x.fillStyle = "#ffffff"; x.font = "700 44px " + fam; x.fillText(gorev, 120, 412, W - 220);
    var g = d.gecmis || {};
    var kutu = [[d.zafer || 0, "seçim zaferi"], [d.kanun || 0, "kanun"], [g.mv || 0, "vekillik dönemi"],
                [(g.cb || 0) + (g.bakan || 0) + (g.tbmm || 0), "üst düzey görev"], [d.kidem || 0, "kıdem puanı"], [d.eser || 0, "hayır eseri"]];
    kutu.forEach(function (q, i) {
      var bx = 90 + (i % 3) * 305, by = 490 + Math.floor(i / 3) * 230;
      x.fillStyle = "rgba(255,255,255,.08)"; x.beginPath(); if (x.roundRect) x.roundRect(bx, by, 285, 200, 24); else x.rect(bx, by, 285, 200); x.fill();
      x.textAlign = "center"; x.fillStyle = "#ffffff"; x.font = "800 84px " + fam; x.fillText(String(q[0]), bx + 142, by + 112, 250);
      x.fillStyle = "rgba(255,255,255,.72)"; x.font = "500 30px " + fam; x.fillText(q[1], bx + 142, by + 162, 260); x.textAlign = "left";
    });
    // rozetler
    var ry = 1000, rx = 90; x.font = "600 28px " + fam;
    (d.rozetler || []).slice(0, 10).forEach(function (r) {
      var t = String(r), w = Math.min(x.measureText(t).width + 40, W - 180);
      if (rx + w > W - 90) { rx = 90; ry += 62; }
      if (ry > 1150) return;
      x.fillStyle = "rgba(239,213,154,.16)"; x.beginPath(); if (x.roundRect) x.roundRect(rx, ry, w, 48, 24); else x.rect(rx, ry, w, 48); x.fill();
      x.fillStyle = "#efd59a"; x.fillText(t, rx + 20, ry + 33, w - 40); rx += w + 12;
    });
    x.fillStyle = "rgba(255,255,255,.5)"; x.font = "500 28px " + fam;
    x.fillText(d.kayit ? "Vatandaşlık: " + tarih(d.kayit) : "", 90, 1235);
    x.textAlign = "right"; x.fillStyle = "#ffffff"; x.font = "800 36px " + fam; x.fillText("Seçim Simülasyonu Online", W - 90, 1235); x.textAlign = "left";
    return c;
  }
  function kartPaylas(d) {
    try {
      var c = kartCiz(d);
      c.toBlob(async function (blob) {
        if (!blob) return toast("Görsel oluşturulamadı.", true);
        var dosya = null; try { dosya = new File([blob], "kariyer-karti.png", { type: "image/png" }); } catch (_) {}
        var metin = (d.ad || d.kad) + " · " + ((d.simdiki || []).map(bas).join(", ") || "Vatandaş") + " — Seçim Simülasyonu Online";
        if (dosya && navigator.canShare && navigator.canShare({ files: [dosya] })) {
          try { await navigator.share({ files: [dosya], title: "Kariyer kartım", text: metin }); return; } catch (e) { if (e && e.name === "AbortError") return; }
        }
        var url = URL.createObjectURL(blob);
        modal('<h3>Kariyer kartı görseli</h3><p class="alt">Görsele basılı tutup kaydedebilir ya da indirip X ve Instagram\'da paylaşabilirsin.</p><img class="sm-onizle" src="' + url + '" alt="Kariyer kartı">'
          + '<a class="btn altin" href="' + url + '" download="kariyer-karti.png" style="display:block;text-align:center;min-height:48px;line-height:28px">Görseli indir</a><button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
      }, "image/png");
    } catch (err) { hata(err); }
  }
  window.kariyerKartiAc = function (kad) {
    stil();
    var m = modal('<div class="yukleniyor">Kartın hazırlanıyor…</div>');
    API.rpc("kariyer_karti", { p_kad: kad || null }).then(function (d) {
      var url = ""; try { url = kartCiz(d).toDataURL("image/png"); } catch (_) {}
      m.querySelector(".modal").innerHTML = '<div class="tutamak"></div><div class="sm"><h3 style="font-size:20px;font-weight:800">' + (d.benim ? "Kariyer kartın" : "Kariyer kartı · " + k(d.ad)) + '</h3><p class="alt">Makamların, zaferlerin, kanunların ve rozetlerin tek görselde. Kartta oyunun adı yazar.</p>'
        + (url ? '<img class="sm-onizle" src="' + url + '" alt="Kariyer kartı önizlemesi">' : "")
        + '<button class="btn altin" id="smPaylas">Görsel olarak paylaş</button>'
        + (d.benim ? "" : '<button class="btn ikinci" onclick="modalKapat();kariyerKartiAc()">Kendi kartımı göster</button>')
        + '<div class="sm-form"><label for="smKad">Başka bir oyuncunun kartı</label><input id="smKad" type="text" autocomplete="off" autocapitalize="off" maxlength="40" placeholder="kullanıcı adı"></div>'
        + '<button class="btn ikinci" id="smBaska">Kartı göster</button><button class="btn ikinci" onclick="modalKapat()">Kapat</button></div>';
      el("smPaylas").onclick = function () { kartPaylas(d); };
      el("smBaska").onclick = function () { var v = String(el("smKad").value || "").trim(); if (!v) return toast("Kullanıcı adını yaz.", true); modalKapat(); kariyerKartiAc(v); };
    }, function (err) { modalKapat(); hata(err); });
  };

  window.siyasetMuzesiEkrani = function () { stil(); iskelet("Siyaset Müzesi", '<div id="smKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true }); ciz(el("smKap")); };
  window.siyasetMuzesiAc = function () { if (typeof modalKapat === "function") modalKapat(); ekranAc(window.siyasetMuzesiEkrani); };
})();
