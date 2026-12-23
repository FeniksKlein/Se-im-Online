/* 22.12.2026 · YILIN ENLERİ ÖDÜL GECESİ (Ercan: "Yayına al bunları"; dalları kendisi seçti; aynı gün Vali, Parti, Şirket, İl Başkanı eklendi: 18 dal)
   Akış: aday göster (23–26 Aralık) › oyla (27–30 Aralık) › 31 Aralık 21.30 canlı tören (dallar 2 dakikada bir açıklanır).
   - Gündem'de TEK kart (#yeKartYer; sırasını gundem_yayin_makam.js soGundemDomSirala belirler). Yeni menü YOK.
   - Karta dokununca tek ekran: yilinEnleriAc(). Evreye göre aynı ekran aday gösterme, oylama, tören ve sonuç olur.
   - Kürsü dalında aday gösterme yok: yılın en çok beğenilen 5 paylaşımı finalisttir.
   - Sonuçlar törene kadar gizlidir (sunucu açıklanmamış dalda oy sayısı göndermez).
   - Yük: kart tek hafif çağrı (yilin_enleri_durum, 60 sn'de bir); ekran açıkken tören sırasında 12–18 sn'de bir yenilenir.
   Arka uç: sql/zz_20261222_yilin_enleri.sql. Sunucu yoksa ya da etkinlik yoksa hiçbir şey görünmez. */
(function () {
  "use strict";
  if (window.SO_YILIN_ENLERI_V1) return;
  window.SO_YILIN_ENLERI_V1 = true;

  var S = { o: null, oAt: 0, oIstek: null, d: null, dAt: 0, dIstek: null, fark: 0, yok: false, gonder: false, bekle: 0, araNo: 0, sonraki: 0 };
  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function el(id) { return document.getElementById(id); }
  function ms(x) { return new Date(x).getTime(); }
  function an() { return Date.now() + S.fark; }
  function hata(err) { var m = String(err && err.message || err); if (typeof toast === "function") toast(typeof hataCevir === "function" ? hataCevir(m) : m, true); }
  function sayi(n) { return Number(n || 0).toLocaleString("tr-TR"); }
  function gunSaat(x) { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); }
  function gunAy(x) { return new Date(x).toLocaleDateString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long" }); }
  function gunNo(x) { return new Date(x).toLocaleDateString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric" }); }
  function aralik(bas, bit) { var son = ms(bit) - 60000; return gunAy(bas) === gunAy(son) ? gunAy(bas) : gunNo(bas) + "–" + gunAy(son); }
  function saat(x) { return new Date(x).toLocaleTimeString("tr-TR", { timeZone: "Europe/Istanbul", hour: "2-digit", minute: "2-digit" }); }
  function kalan(m) {
    var s = Math.max(0, Math.floor(m / 1000)), g = Math.floor(s / 86400), sa = Math.floor(s % 86400 / 3600), dk = Math.floor(s % 3600 / 60), sn = s % 60;
    return g ? g + " gün " + sa + " sa" : sa ? sa + " sa " + dk + " dk" : dk ? dk + " dk " + (sn < 10 ? "0" : "") + sn + " sn" : sn + " sn";
  }
  function yuzde(n, t) { return t > 0 ? Math.round(n * 1000 / t) / 10 : 0; }
  function yz(y) { return String(y).replace(".", ","); }
  function yerel(a, v) { try { if (v === undefined) return localStorage.getItem(a); localStorage.setItem(a, v); } catch (_) { return null; } }

  var KUPA = '<svg viewBox="0 0 64 64" aria-hidden="true"><defs><linearGradient id="yeG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a8"/><stop offset="1" stop-color="#e7a92c"/></linearGradient></defs>'
    + '<path d="M20 8h24v14c0 8-5 14-12 14s-12-6-12-14z" fill="url(#yeG)"/><path d="M20 12h-8c0 9 3 14 9 15M44 12h8c0 9-3 14-9 15" fill="none" stroke="#e7a92c" stroke-width="3.5" stroke-linecap="round"/>'
    + '<rect x="28.5" y="36" width="7" height="9" fill="#d9981f"/><rect x="20" y="45" width="24" height="6" rx="2" fill="#b97a12"/><rect x="16" y="51" width="32" height="6" rx="2" fill="#8d5a0b"/>'
    + '<path d="M32 13.5l2.2 4.6 5 .6-3.7 3.4 1 5-4.5-2.5-4.5 2.5 1-5-3.7-3.4 5-.6z" fill="#fff7d6"/></svg>';

  function stil() {
    if (el("yeStil")) return;
    var s = document.createElement("style"); s.id = "yeStil";
    s.textContent =
      "#yeKartYer:empty{display:none}"
      + ".ye-kart{position:relative;display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;margin:4px 0 14px;padding:13px 14px;border-radius:18px;border:1.5px solid rgba(255,206,92,.7);color:#fff;font:inherit;text-align:left;cursor:pointer;background:radial-gradient(120% 100% at 100% 0%,rgba(255,196,64,.26),transparent 60%),linear-gradient(135deg,#3a2408 0%,#2a1840 55%,#141b3f 100%)}"
      + ".ye-kart svg{width:52px;height:52px;flex:none}.ye-kart .ye-ic{min-width:0;flex:1}"
      + ".ye-kart .ye-us{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-bottom:3px}"
      + ".ye-rz{display:inline-flex;align-items:center;gap:6px;padding:3px 9px;border-radius:999px;background:#d88a12;color:#fff;font-size:11.5px;font-weight:850;letter-spacing:.06em;white-space:nowrap}"
      + ".ye-rz.ye-canli{background:#e8283c}.ye-rz.ye-canli i{width:7px;height:7px;border-radius:50%;background:#fff;animation:yeYan 1.1s infinite}@keyframes yeYan{50%{opacity:.25}}"
      + ".ye-rz.ye-yesil{background:#1e9e5a}.ye-rz.ye-mor{background:#6d4fd6}"
      + ".ye-kart b.ye-ad{display:block;font-size:17px;line-height:1.2;font-weight:850;font-family:Georgia,'Times New Roman',serif;color:#ffe3a1}"
      + ".ye-kart .ye-al{display:block;font-size:13.5px;line-height:1.4;color:rgba(255,255,255,.86);margin-top:2px;overflow-wrap:anywhere}"
      + ".ye-kart .ye-ok{flex:none;font-size:24px;color:#ffd36b}"
      + ".ye-kart.ye-canli{animation:yeNabiz 2.4s ease-in-out infinite}@keyframes yeNabiz{0%,100%{box-shadow:0 0 0 0 rgba(232,40,60,0)}50%{box-shadow:0 0 0 6px rgba(232,40,60,.25)}}"
      + ".ye-hero{position:relative;overflow:hidden;border-radius:20px;padding:18px 16px;margin-bottom:12px;color:#fff;text-align:center;border:1.5px solid rgba(255,206,92,.6);background:radial-gradient(90% 70% at 50% 0%,rgba(255,196,64,.3),transparent 70%),linear-gradient(160deg,#3a2408,#2a1840 55%,#141b3f)}"
      + ".ye-hero svg{width:72px;height:72px}.ye-hero h2{font-size:25px;font-weight:850;margin:6px 0 4px;font-family:Georgia,'Times New Roman',serif;color:#ffe3a1}"
      + ".ye-hero p{font-size:15px;line-height:1.5;margin:0;color:rgba(255,255,255,.9)}.ye-hero .ye-sure{display:block;margin-top:6px;font-size:14.5px;font-weight:750;color:#ffd36b;font-variant-numeric:tabular-nums}"
      + ".ye-adim{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;margin-top:14px}"
      + ".ye-adim div{padding:8px 4px;border-radius:12px;background:rgba(255,255,255,.07);font-size:12px;line-height:1.3;color:rgba(255,255,255,.7)}"
      + ".ye-adim div b{display:block;font-size:13.5px;color:#fff}.ye-adim div.ye-simdi{background:rgba(255,206,92,.22);box-shadow:inset 0 0 0 1.5px #ffd36b;color:#fff}.ye-adim div.ye-bitti b::after{content:' ✓';color:#5fe3a0}"
      + ".ye-uyari{padding:12px 14px;border-radius:14px;background:rgba(232,138,18,.16);border:1px solid rgba(232,138,18,.5);font-size:14.5px;line-height:1.45;margin-bottom:12px}"
      + ".ye-dal{border-radius:16px;background:var(--panel,#151e3d);padding:14px;margin-bottom:10px;border:1px solid rgba(255,255,255,.07)}"
      + ".ye-dal.ye-acik{border-color:rgba(255,206,92,.55);background:linear-gradient(180deg,rgba(255,206,92,.1),transparent 70%),var(--panel,#151e3d)}"
      + ".ye-dal h3{font-size:17.5px;font-weight:850;margin:0;line-height:1.25;display:flex;align-items:center;gap:8px;flex-wrap:wrap}"
      + ".ye-dal .ye-acl{font-size:13.5px;line-height:1.45;color:var(--mut,#98a4c4);margin:3px 0 0}"
      + ".ye-dal .btn{margin-top:10px;min-height:48px}"
      + ".ye-secim{display:flex;align-items:center;gap:10px;margin-top:10px;padding:10px 12px;border-radius:12px;background:rgba(95,227,160,.1);border:1px solid rgba(95,227,160,.35);font-size:15px;line-height:1.35}"
      + ".ye-secim b{min-width:0;flex:1;overflow-wrap:anywhere}.ye-secim button{flex:none;min-height:44px;padding:0 12px;border-radius:10px;border:1px solid rgba(255,255,255,.25);background:transparent;color:inherit;font:inherit;font-size:14px;cursor:pointer}"
      + ".ye-aday{display:flex;align-items:center;gap:10px;width:100%;box-sizing:border-box;min-height:54px;margin-top:8px;padding:10px 12px;border-radius:13px;border:1.5px solid rgba(255,255,255,.16);background:rgba(255,255,255,.05);color:inherit;font:inherit;text-align:left}"
      + "button.ye-aday{cursor:pointer}button.ye-aday:active{transform:scale(.985);border-color:#ffd36b}"
      + ".ye-aday .ye-ad{min-width:0;flex:1}.ye-aday .ye-ad b{display:block;font-size:15.5px;line-height:1.3;overflow-wrap:anywhere}.ye-aday .ye-ad small{display:block;font-size:13px;line-height:1.35;color:var(--mut,#98a4c4);overflow-wrap:anywhere}"
      + ".ye-aday .ye-ad q{display:block;quotes:none;font-size:13.5px;line-height:1.45;color:var(--txt2,#c9d1e6);margin-top:4px;overflow-wrap:anywhere;display:-webkit-box;-webkit-line-clamp:4;-webkit-box-orient:vertical;overflow:hidden}"
      + ".ye-aday .ye-oyrz{flex:none;font-size:13.5px;font-weight:800;color:#ffd36b;white-space:nowrap}.ye-aday.ye-benim{border-color:#5fe3a0;background:rgba(95,227,160,.1)}.ye-aday.ye-benim .oy{color:#5fe3a0}"
      + ".ye-kazanan{display:flex;align-items:center;gap:12px;margin-top:10px}.ye-kazanan svg{width:46px;height:46px;flex:none}"
      + ".ye-kazanan small{display:block;font-size:12px;font-weight:800;letter-spacing:.08em;color:#ffd36b}.ye-kazanan b{display:block;font-size:21px;line-height:1.2;font-weight:850;font-family:Georgia,'Times New Roman',serif;overflow-wrap:anywhere}.ye-kazanan span{display:block;font-size:13.5px;color:var(--mut,#98a4c4);overflow-wrap:anywhere}"
      + ".ye-cubuk{margin-top:9px}.ye-cubuk .ye-sat{display:flex;justify-content:space-between;gap:10px;font-size:14px;font-weight:700;margin-bottom:4px}.ye-cubuk .ye-sat span:first-child{min-width:0;overflow-wrap:anywhere}.ye-cubuk .ye-sat span:last-child{flex:none;font-variant-numeric:tabular-nums}"
      + ".ye-cubuk .ye-bar{height:10px;border-radius:6px;background:rgba(255,255,255,.1);overflow:hidden}.ye-cubuk .ye-bar u{display:block;height:100%;border-radius:6px;background:rgba(255,255,255,.4);text-decoration:none;transition:width .8s}.ye-cubuk.ye-bir .bar u{background:#ffd36b}"
      + ".ye-alkis{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;min-height:46px;margin-top:10px;border-radius:12px;border:1px solid rgba(255,206,92,.5);background:rgba(255,206,92,.1);color:#ffe3a1;font:inherit;font-size:15px;font-weight:750;cursor:pointer}"
      + ".ye-alkis[disabled]{opacity:.75;cursor:default}"
      + ".ye-zarf{display:flex;align-items:center;gap:10px;margin-top:10px;padding:11px 12px;border-radius:12px;background:rgba(255,255,255,.05);font-size:14.5px;line-height:1.4}.ye-zarf b{color:#ffd36b;font-variant-numeric:tabular-nums}"
      + ".ye-bos{font-size:14px;color:var(--mut,#98a4c4);margin:8px 0 0;line-height:1.45}"
      + ".ye-ara input{width:100%;min-width:0;box-sizing:border-box;min-height:50px;font-size:16px;padding:12px 14px;border-radius:12px;border:1.5px solid rgba(255,255,255,.22);background:rgba(255,255,255,.06);color:inherit;color-scheme:dark}"
      + ".ye-ara input::placeholder{color:var(--mut,#98a4c4)}.ye-ara label{display:block;font-size:15px;font-weight:700;margin:10px 0 6px}"
      + ".ye-say{margin:8px 0 0;font-size:14px;line-height:1.4;color:var(--mut,#98a4c4);min-height:20px}.ye-devam{min-height:48px;margin-top:10px}"
      + ".ye-liste{margin-top:6px;max-height:48vh;overflow:auto;-webkit-overflow-scrolling:touch}"
      + ".ye-ust2{font-size:13px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;color:var(--mut,#98a4c4);margin:16px 2px 8px}"
      + ".ye-dip{font-size:13px;line-height:1.5;color:var(--mut,#98a4c4);text-align:center;margin:14px 6px}"
      + ".ye-yil{font-size:20px;font-weight:850;font-family:Georgia,'Times New Roman',serif;color:#ffe3a1;margin:14px 2px 8px}";
    document.head.appendChild(s);
  }

  /* ---------- veri ---------- */
  function ozetAl(zorla) {
    if (S.oIstek) return S.oIstek;
    var omur = S.o && S.o.var && S.o.evre === "toren" ? 20000 : 60000;
    if (!zorla && S.o && Date.now() - S.oAt < omur) return Promise.resolve(S.o);
    if (typeof API === "undefined" || !API || !API.rpc) return Promise.resolve(null);
    var b = Date.now();
    S.oIstek = API.rpc("yilin_enleri_durum").then(function (v) {
      var son = Date.now(); if (v && v.simdi) S.fark = ms(v.simdi) - (b + son) / 2;
      S.o = v; S.oAt = son; S.oIstek = null; S.yok = false; return v;
    }, function (err) { S.oIstek = null; if (/yilin_enleri_durum|could not find|function|404/i.test(String(err && err.message || err))) S.yok = true; throw err; });
    return S.oIstek;
  }
  function detayAl() {
    if (S.dIstek) return S.dIstek;
    var b = Date.now();
    S.dIstek = API.rpc("yilin_enleri_detay").then(function (v) {
      var son = Date.now(); if (v && v.simdi) S.fark = ms(v.simdi) - (b + son) / 2;
      S.d = v; S.dAt = son; S.dIstek = null; S.o = v; S.oAt = son; return v;
    }, function (err) { S.dIstek = null; throw err; });
    return S.dIstek;
  }
  /* Evre telefonda saatten hesaplanır (sunucu bayrakları geç kalırsa sunucunun dediği geçerlidir). */
  function evre(o) {
    if (!o || !o.var) return "yok";
    var t = an();
    if (t < ms(o.aday_bas)) return "yakinda";
    if (t < ms(o.aday_bit)) return "aday";
    if (t < ms(o.oy_bas)) return "ara";
    if (t < ms(o.oy_bit)) return o.evre === "ara" ? "ara" : "oy";
    if (o.final_var && t >= ms(o.fin_bas) && t < ms(o.fin_bit) && o.evre !== "toren") return "final"; // 23.12.2026: birincilikte eşitlik › kısa final oylaması
    if (t < ms(o.toren)) return "bekle";
    if (t < ms(o.toren_bit)) return o.evre === "bekle" ? "bekle" : "toren";
    if (t < ms(o.kapanis)) return "bitti";
    return "yok";
  }
  function aciklanan(o) { return Math.max(0, Math.min(Number(o.dal_sayi || 0), Math.floor((an() - ms(o.toren)) / (Number(o.dal_ara_sn || 120) * 1000)))); }

  /* ---------- Gündem kartı ---------- */
  function kartBilgi() {
    var o = S.o, e = evre(o); if (e === "yok") return null;
    var rz, alt, canli = false;
    if (e === "yakinda") { rz = '<span class="ye-rz">YAKINDA</span>'; alt = "Aday gösterme " + gunSaat(o.aday_bas) + "'da başlıyor · <span data-ye-sure=\"aday_bas\">" + kalan(ms(o.aday_bas) - an()) + "</span>"; }
    else if (e === "aday") { rz = '<span class="ye-rz ye-mor">ADAY GÖSTER</span>'; alt = (Number(o.oneri) >= Number(o.oneri_dal) ? "Bütün dallarda aday gösterdin ✓" : Number(o.oneri) + " / " + Number(o.oneri_dal) + " dalda aday gösterdin") + " · kalan <span data-ye-sure=\"aday_bit\">" + kalan(ms(o.aday_bit) - an()) + "</span>"; }
    else if (e === "ara") { rz = '<span class="ye-rz">ADAYLAR BELİRLENİYOR</span>'; alt = "Oylama " + gunSaat(o.oy_bas) + "'da başlıyor"; }
    else if (e === "oy") { rz = '<span class="ye-rz ye-mor">OYLAMA</span>'; alt = (Number(o.oy_dal) > 0 && Number(o.oy) >= Number(o.oy_dal) ? "Bütün dallarda oy verdin ✓" : Number(o.oy) + " / " + Number(o.oy_dal || o.dal_sayi) + " dalda oy verdin") + " · kalan <span data-ye-sure=\"oy_bit\">" + kalan(ms(o.oy_bit) - an()) + "</span>"; }
    else if (e === "final") { rz = '<span class="ye-rz ye-mor">FİNAL OYLAMASI</span>'; alt = (Number(o.final_oy) >= Number(o.final_dal) ? "Finalde oyunu verdin ✓" : Number(o.final_dal) + " dalda eşitlik çıktı, yeniden oy ver") + " · kalan <span data-ye-sure=\"fin_bit\">" + kalan(ms(o.fin_bit) - an()) + "</span>"; }
    else if (e === "bekle" && o.final_var && an() < ms(o.fin_bas)) { rz = '<span class="ye-rz">EŞİTLİK ÇIKTI</span>'; alt = Number(o.final_dal) + " dalda final oylaması " + gunSaat(o.fin_bas) + "'da başlıyor"; }
    else if (e === "bekle") { rz = '<span class="ye-rz">ÖDÜL TÖRENİ</span>'; alt = "Tören " + gunSaat(o.toren) + "'da · <span data-ye-sure=\"toren\">" + kalan(ms(o.toren) - an()) + "</span>"; }
    else if (e === "toren") { canli = true; rz = '<span class="ye-rz ye-canli"><i></i>CANLI TÖREN</span>'; alt = "Ödüller açıklanıyor · " + aciklanan(o) + " / " + Number(o.dal_sayi) + " · töreni izle"; }
    else { rz = '<span class="ye-rz ye-yesil">SONUÇLAR</span>'; alt = "Kazananlar belli oldu · dokun, gör"; }
    return { rz: rz, alt: alt, canli: canli, e: e };
  }
  function kartHtml() {
    var b = kartBilgi(); if (!b) return "";
    return '<button type="button" class="ye-kart' + (b.canli ? " ye-canli" : "") + '" data-ye-ac="1" aria-label="' + k(S.o.ad) + '">' + KUPA
      + '<span class="ye-ic"><span class="ye-us">' + b.rz + '</span><b class="ye-ad">' + k(S.o.ad) + '</b><span class="ye-al">' + b.alt + '</span></span><span class="ye-ok" aria-hidden="true">›</span></button>';
  }
  function kartTazele() {
    var y = el("yeKartYer"); if (!y) return;
    var h = kartHtml(), imza = h.replace(/<span data-ye-sure[^>]*>[^<]*<\/span>/g, "");
    if (y.getAttribute("data-imza") !== imza) { y.innerHTML = h; y.setAttribute("data-imza", imza); }
  }

  /* ---------- etkinlik ekranı ---------- */
  function dalBul(kod) { var l = (S.d && S.d.dallar) || []; for (var i = 0; i < l.length; i++) if (l[i].kod === kod) return l[i]; return null; }
  function adayHtml(d, e) {
    var liste = d.adaylar || [], benim = (S.d.benim && S.d.benim.oy) || {}, oyum = benim[d.kod], oyVer = e === "oy" && oyum == null && !(S.d.benim && S.d.benim.engel);
    if (!liste.length) return '<p class="ye-bos">Bu dalda yeterli aday gösterilmedi; ödül bu yıl verilmiyor.</p>';
    return liste.map(function (a) {
      var ic = '<span class="ye-ad"><b>' + k(a.ad) + "</b>" + (a.alt ? "<small>" + k(a.alt) + "</small>" : "") + (a.metin ? "<q>" + k(a.metin) + "</q>" : "") + "</span>";
      if (oyum === a.id) return '<div class="ye-aday ye-benim">' + ic + '<span class="ye-oyrz">✓ Oyun</span></div>';
      if (oyVer) return '<button type="button" class="ye-aday" data-ye-oy="' + k(d.kod) + '" data-ye-aday="' + Number(a.id) + '">' + ic + '<span class="ye-oyrz">Oy ver</span></button>';
      return '<div class="ye-aday">' + ic + "</div>";
    }).join("");
  }
  /* Eşitlik finali: yalnız eşit kalanlar; herkesin o dalda yeniden 1 oy hakkı var. */
  function finalHtml(d, e) {
    var oyum = ((S.d.benim && S.d.benim.final) || {})[d.kod], liste = (d.adaylar || []).filter(function (a) { return a.final; });
    return '<p class="ye-bos" style="color:#ffe3a1">⚖️ Birincilik eşit bitti. ' + (e === "final" ? (oyum == null ? "Final için yeniden 1 oy hakkın var." : "Final oyun kaydedildi.") : an() < ms(S.d.fin_bas) ? "Final oylaması " + gunSaat(S.d.fin_bas) + "'da başlıyor." : "Final oylaması bitti; kazanan törende.") + "</p>"
      + liste.map(function (a) {
        var ic = '<span class="ye-ad"><b>' + k(a.ad) + "</b>" + (a.alt ? "<small>" + k(a.alt) + "</small>" : "") + (a.metin ? "<q>" + k(a.metin) + "</q>" : "") + "</span>";
        if (oyum === a.id) return '<div class="ye-aday ye-benim">' + ic + '<span class="ye-oyrz">✓ Oyun</span></div>';
        if (e === "final" && oyum == null && !(S.d.benim && S.d.benim.engel)) return '<button type="button" class="ye-aday" data-ye-oy="' + k(d.kod) + '" data-ye-aday="' + Number(a.id) + '">' + ic + '<span class="ye-oyrz">Oy ver</span></button>';
        return '<div class="ye-aday">' + ic + "</div>";
      }).join("");
  }
  function sonucHtml(d) {
    var liste = d.adaylar || [], t = Number(d.toplam || 0), kz = liste[0], oyum = ((S.d.benim && S.d.benim.oy) || {})[d.kod];
    if (!kz) return '<p class="ye-bos">Bu dalda aday çıkmadı; ödül bu yıl verilmedi.</p>';
    var alkisladim = ((S.d.benim && S.d.benim.alkis) || []).indexOf(d.kod) >= 0;
    return '<div class="ye-kazanan">' + KUPA + "<div><small>KAZANAN</small><b>" + k(kz.ad) + "</b>" + (kz.alt ? "<span>" + k(kz.alt) + "</span>" : "") + "</div></div>"
      + (kz.metin ? '<p class="ye-bos" style="color:var(--txt2,#c9d1e6)">“' + k(kz.metin) + "”</p>" : "")
      + liste.map(function (a, i) {
        var y = yuzde(Number(a.oy || 0), t);
        return '<div class="ye-cubuk' + (i === 0 ? " ye-bir" : "") + '"><div class="ye-sat"><span>' + k(a.ad) + (oyum === a.id ? " · ✓ oyun" : "") + "</span><span>%" + yz(y) + " · " + sayi(a.oy) + ' oy</span></div><div class="ye-bar"><u style="width:' + y + '%"></u></div></div>';
      }).join("")
      + (d.final ? '<p class="ye-bos">⚖️ Eşitlik final oylamasıyla bozuldu: ' + liste.filter(function (a) { return a.final; }).map(function (a) { return k(a.ad) + " " + sayi(a.final_oy); }).join(" · ") + "</p>" : "")
      + '<button type="button" class="ye-alkis" data-ye-alkis="' + k(d.kod) + '"' + (alkisladim ? " disabled" : "") + ">👏 " + (alkisladim ? "Alkışladın" : "Alkışla") + " · " + sayi(d.alkis) + "</button>";
  }
  function dalHtml(d, e) {
    var benim = S.d.benim || {}, h = "", acik = !!d.acik || ((e === "toren" || e === "bitti") && an() >= ms(d.acik_at) && d.toplam != null);
    if (acik) return '<section class="ye-dal ye-acik" data-ye-dal="' + k(d.kod) + '"><h3>' + k(d.ad) + "</h3>" + sonucHtml(d) + "</section>";
    h = "<h3>" + k(d.ad) + '</h3><p class="ye-acl">' + k(d.aciklama) + "</p>";
    if (e === "yakinda") { /* yalnız ad ve açıklama */ }
    else if (e === "aday") {
      if (d.tur === "kursu") h += '<p class="ye-bos">Bu dalda aday göstermene gerek yok: yılın en çok beğenilen ' + Number(d.finalist) + " Kürsü paylaşımı kendiliğinden aday olur.</p>";
      else {
        var o = (benim.oneri || {})[d.kod];
        if (o) h += '<div class="ye-secim"><b>Adayın: ' + k(o.ad) + '</b><button type="button" data-ye-oner="' + k(d.kod) + '">Değiştir</button></div>';
        else h += '<button type="button" class="btn" data-ye-oner="' + k(d.kod) + '"' + (benim.engel ? " disabled" : "") + ">Aday göster</button>";
      }
    }
    else if (e === "ara") h += d.adaylar ? adayHtml(d, e) : '<p class="ye-bos">Adaylar belirleniyor…</p>';
    else if ((e === "final" || e === "bekle") && d.final) h += finalHtml(d, e);
    else if (e === "oy" || e === "bekle" || e === "final") h += adayHtml(d, e);
    else {
      h += '<div class="ye-zarf">✉️ <span>Zarf <b data-ye-acik="' + k(d.acik_at) + '">' + (an() >= ms(d.acik_at) ? "açılıyor…" : kalan(ms(d.acik_at) - an())) + "</b> " + (an() >= ms(d.acik_at) ? "" : "sonra açılıyor") + "</span></div>"
        + ((d.adaylar || []).length ? '<p class="ye-bos">Adaylar: ' + d.adaylar.map(function (a) { return k(a.ad); }).join(" · ") + "</p>" : "");
    }
    return '<section class="ye-dal" data-ye-dal="' + k(d.kod) + '">' + h + "</section>";
  }
  function heroHtml(e) {
    var o = S.d, metin, sure = "";
    if (e === "yakinda") { metin = "Yılın en iyilerini oyuncular seçiyor. Önce aday göster, sonra oy ver; ödüller 31 Aralık gecesi canlı törenle açıklanacak."; sure = "Aday gösterme <span data-ye-sure=\"aday_bas\">" + kalan(ms(o.aday_bas) - an()) + "</span> sonra başlıyor"; }
    else if (e === "aday") { metin = "Her dalda <b>bir aday</b> göster. En çok gösterilen 3 isim finale kalır. Süre bitene kadar adayını değiştirebilirsin."; sure = "Aday gösterme için kalan: <span data-ye-sure=\"aday_bit\">" + kalan(ms(o.aday_bit) - an()) + "</span>"; }
    else if (e === "ara") { metin = "Aday gösterme bitti, finalistler belirleniyor."; sure = "Oylama " + gunSaat(o.oy_bas) + "'da başlıyor"; }
    else if (e === "oy") { metin = "Her dalda <b>1 oy</b> hakkın var. Oy verdikten sonra değiştirilemez. Sonuçlar törene kadar gizli. Birincilik eşit biterse kısa bir final oylaması yapılır."; sure = "Oylama için kalan: <span data-ye-sure=\"oy_bit\">" + kalan(ms(o.oy_bit) - an()) + "</span>"; }
    else if (e === "final") { metin = "<b>" + Number(o.final_dal) + " dalda</b> birincilik eşit bitti. Eşit kalanlar arasında yeniden <b>1 oy</b> hakkın var; en çok oyu alan ödülü kazanır."; sure = "Final oylaması için kalan: <span data-ye-sure=\"fin_bit\">" + kalan(ms(o.fin_bit) - an()) + "</span>"; }
    else if (e === "bekle" && o.final_var && an() < ms(o.fin_bas)) { metin = "Oylama kapandı. <b>" + Number(o.final_dal) + " dalda</b> birincilik eşit bitti; kısa bir final oylaması yapılacak."; sure = "Final oylaması: <span data-ye-sure=\"fin_bas\">" + kalan(ms(o.fin_bas) - an()) + "</span>"; }
    else if (e === "bekle") { metin = "Oylama kapandı. Zarflar hazır; ödüller törende birer birer açıklanacak."; sure = "Törene kalan: <span data-ye-sure=\"toren\">" + kalan(ms(o.toren) - an()) + "</span>"; }
    else if (e === "toren") { metin = "Tören başladı! Ödüller " + Math.round(Number(o.dal_ara_sn || 120) / 60) + " dakikada bir açıklanıyor. Bu ekranda kal, kazananları alkışla."; var sn = (o.dallar || []).filter(function (d) { return !d.acik; }).sort(function (x, y) { return x.sira - y.sira; })[0];
      sure = '<span class="ye-rz ye-canli"><i></i>CANLI</span> ' + aciklanan(o) + " / " + Number(o.dal_sayi) + " ödül açıklandı"
        + (sn ? "<br>Sıradaki: " + k(sn.ad) + ' · <span data-ye-acik="' + k(sn.acik_at) + '">' + (an() >= ms(sn.acik_at) ? "açılıyor…" : kalan(ms(sn.acik_at) - an())) + "</span>" : ""); }
    else { metin = "Tören bitti. Kazananların rozetleri profillerine eklendi, adları Siyaset Müzesi'ne yazıldı."; sure = sayi(o.oy_veren) + " oyuncu oy kullandı"; }
    var sira = { yakinda: 0, aday: 1, ara: 1.5, oy: 2, bekle: 2.5, final: 2.5, toren: 3, bitti: 4 }[e];
    function adim(no, ad, alt) { return '<div class="' + (sira === no ? "ye-simdi" : sira > no ? "ye-bitti" : "") + '"><b>' + ad + "</b>" + alt + "</div>"; }
    return '<div class="ye-hero">' + KUPA + "<h2>" + k(o.ad) + "</h2><p>" + metin + '</p><span class="ye-sure">' + sure + "</span>"
      + '<div class="ye-adim">' + adim(1, "1 · Aday göster", aralik(o.aday_bas, o.aday_bit)) + adim(2, "2 · Oy ver", aralik(o.oy_bas, o.oy_bit)) + adim(3, "3 · Tören", gunAy(o.toren) + " " + saat(o.toren)) + "</div></div>";
  }
  function ekranCiz() {
    var kap = el("yeKap"); if (!kap || !S.d) return;
    if (!S.d.var) { kap.innerHTML = '<div class="bos">Şu an süren bir Yılın Enleri etkinliği yok. Geçmiş ödüller Siyaset Müzesi\'nde.</div>' + (typeof window.yilinEnleriArsivAc === "function" ? '<button type="button" class="btn ikinci" data-ye-arsiv="1">Geçmiş ödüller</button>' : ""); return; }
    var e = evre(S.d), dallar = (S.d.dallar || []).slice(), h = heroHtml(e);
    if (S.d.benim && S.d.benim.engel && (e === "aday" || e === "oy" || e === "final")) h += '<div class="ye-uyari">' + k(S.d.benim.engel) + "</div>";
    if (e === "toren" || e === "bitti") {
      var acik = dallar.filter(function (d) { return d.acik; }).sort(function (a, b) { return b.sira - a.sira; });
      var kapali = dallar.filter(function (d) { return !d.acik; }).sort(function (a, b) { return a.sira - b.sira; });
      // Canlı yayın düzeni: en son açıklanan ödül en üstte; sıradaki zarfın geri sayımı başlıkta (hero) da görünür.
      if (acik.length) h += '<div class="ye-ust2">Açıklanan ödüller</div>' + acik.map(function (d) { return dalHtml(d, e); }).join("");
      if (kapali.length) h += '<div class="ye-ust2">Sıradaki ödüller</div>' + kapali.map(function (d) { return dalHtml(d, e); }).join("");
    } else {
      dallar.sort(function (a, b) { return (e === "final" || e === "bekle" ? Number(!!b.final) - Number(!!a.final) : 0) || b.sira - a.sira; });
      h += dallar.map(function (d) { return dalHtml(d, e); }).join("");
    }
    h += '<p class="ye-dip">Katılım: en az 24 saatlik hesap; her cihazdan aynı dalda bir kişi. Ödül para değildir: kalıcı rozet ve Siyaset Müzesi kaydı.</p>';
    var kay = kap.scrollTop; kap.innerHTML = h; kap.scrollTop = kay;
    S.sonEvre = e;
  }
  function ekranYenile(sessiz) {
    return detayAl().then(function () { ekranCiz(); kartTazele(); }, function (err) { if (!sessiz) { var kap = el("yeKap"); if (kap && !S.d) kap.innerHTML = '<div class="bos">' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</div>"; else hata(err); } });
  }
  window.yilinEnleriEkrani = function () {
    stil();
    iskelet("Yılın Enleri", '<div id="yeKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    if (S.d) ekranCiz();
    ekranYenile(false);
  };
  window.yilinEnleriTazele = function () { return ozetAl(true).then(function (v) { kartTazele(); return v; }); };
  window.yilinEnleriAc = function () { if (typeof modalKapat === "function") modalKapat(); if (typeof ekranAc === "function") ekranAc(window.yilinEnleriEkrani); };

  /* ---------- aday gösterme penceresi ---------- */
  function adayPencere(kod) {
    var d = dalBul(kod); if (!d || typeof modal !== "function") return;
    var makamIl = /^(bel|vali|mv|il_bsk)$/.test(d.kural), ne = { oyuncu: makamIl ? "oyuncu ya da il adı" : d.kural === "bakan" ? "oyuncu ya da bakanlık adı" : d.kural === "gb" ? "oyuncu ya da parti adı" : "oyuncunun adını", gazete: "gazetenin adını", tv: "kanalın adını", kitap: "kitabın adını", dernek: "derneğin adını", parti: "partinin adını", sirket: "şirketin adını" }[d.tur] || "adını";
    var m = modal('<div class="ye-ara"><h3 style="font-size:19px;font-weight:850;margin:0">' + k(d.ad) + '</h3><p class="alt" style="margin:4px 0 0">' + k(d.aciklama) + "</p>"
      + '<label for="yeAraKutu">Adayını ara</label><input id="yeAraKutu" type="search" inputmode="search" autocomplete="off" autocapitalize="off" spellcheck="false" maxlength="40" placeholder="' + k(ne.charAt(0).toUpperCase() + ne.slice(1)) + ' yaz">'
      + '<p class="ye-say" id="yeAraSay" aria-live="polite"></p><div class="ye-liste" id="yeAraListe"><p class="ye-bos">' + "Yükleniyor…" + "</p></div>"
      + '<button type="button" class="btn ikinci" data-ye-kapat="1">Vazgeç</button></div>');
    var kutu = m.querySelector("#yeAraKutu"), liste = m.querySelector("#yeAraListe"), zam = null;
    var say = m.querySelector("#yeAraSay"), q = "", hepsi = {}, gelen = 0, toplam = 0, yukleniyor = false;
    /* 23.12.2026: her dalda TAM liste — 50'şer gelir, aşağı kaydırınca ya da düğmeyle devamı yüklenir. */
    function satir(a) {
      return '<button type="button" class="ye-aday" data-ye-sec="' + k(a.hedef) + '"><span class="ye-ad"><b>' + k(a.ad) + "</b>" + (a.alt ? "<small>" + k(a.alt) + "</small>" : "") + '</span><span class="ye-oyrz">Seç</span></button>';
    }
    function getir(ilk) {
      if (!ilk && (yukleniyor || gelen >= toplam)) return;
      var no = ilk ? ++S.araNo : S.araNo; yukleniyor = true;
      if (ilk) { q = String(kutu.value || "").trim(); }
      API.rpc("yilin_enleri_liste", { p_dal: kod, p_q: q, p_ofset: ilk ? 0 : gelen, p_adet: 50 }).then(function (v) {
        if (no !== S.araNo || !liste.isConnected) return;
        yukleniyor = false;
        var l = (v && v.liste) || [];
        if (ilk) { hepsi = {}; gelen = 0; liste.innerHTML = ""; liste.scrollTop = 0; }
        toplam = l.length ? Number(v.toplam || 0) : gelen; gelen += l.length;
        var eski = liste.querySelector("[data-ye-devam]"); if (eski) eski.remove();
        var yeni = l.filter(function (a) { if (hepsi["h" + a.hedef]) return false; hepsi["h" + a.hedef] = 1; return true; });
        if (!gelen) { say.textContent = ""; liste.innerHTML = '<p class="ye-bos">' + (q ? "Bu dalda “" + k(q) + "” ile eşleşen aday yok. Bu dalın şartını taşıyanlar listelenir." : "Bu dalda henüz aday olabilecek kimse yok.") + "</p>"; return; }
        liste.insertAdjacentHTML("beforeend", yeni.map(satir).join("") + (gelen < toplam ? '<button type="button" class="btn ikinci ye-devam" data-ye-devam="1">Devamını göster · ' + sayi(toplam - gelen) + " aday daha</button>" : ""));
        say.textContent = (q ? "Bulunan: " : "Toplam ") + sayi(toplam) + (q ? "" : " aday") + (gelen < toplam ? " · aşağı kaydır, devamı gelir" : "");
      }, function (err) {
        if (no !== S.araNo || !liste.isConnected) return;
        yukleniyor = false; var ileti = typeof hataCevir === "function" ? hataCevir(err.message) : err.message;
        if (ilk) { say.textContent = ""; liste.innerHTML = '<p class="ye-bos">' + k(ileti) + "</p>"; } else hata(err);
      });
    }
    function ara() { getir(true); }
    liste.addEventListener("scroll", function () { if (liste.scrollHeight - liste.scrollTop - liste.clientHeight < 260) getir(false); }, { passive: true });
    kutu.addEventListener("input", function () { clearTimeout(zam); zam = setTimeout(ara, 380); });
    m.addEventListener("click", function (ev) {
      var t = ev.target && ev.target.closest ? ev.target.closest("[data-ye-sec],[data-ye-kapat],[data-ye-devam]") : null; if (!t) return;
      if (t.hasAttribute("data-ye-kapat")) { modalKapat(); return; }
      if (t.hasAttribute("data-ye-devam")) { getir(false); return; }
      if (S.gonder) return; S.gonder = true; t.disabled = true;
      API.rpc("yilin_enleri_oner", { p_dal: kod, p_hedef: t.getAttribute("data-ye-sec") }).then(function (v) {
        S.gonder = false;
        if (S.d && S.d.benim) { var yeni = !(S.d.benim.oneri || {})[kod]; S.d.benim.oneri = S.d.benim.oneri || {}; S.d.benim.oneri[kod] = { hedef: v.hedef, ad: v.ad }; if (yeni) { S.d.oneri = Number(S.d.oneri || 0) + 1; if (S.o) S.o.oneri = S.d.oneri; } }
        modalKapat(); if (typeof toast === "function") toast(d.ad + " adayın: " + v.ad);
        ekranCiz(); kartTazele();
      }, function (err) { S.gonder = false; t.disabled = false; hata(err); });
    });
    ara();
  }

  async function oyVer(kod, adayId) {
    var d = dalBul(kod); if (!d || S.gonder) return;
    var a = (d.adaylar || []).filter(function (x) { return x.id === adayId; })[0]; if (!a) return;
    var fin = evre(S.d) === "final" && !!d.final;
    var evet = typeof onayla === "function" ? await onayla(k(d.ad), "Oyun: <b>" + k(a.ad) + "</b>. Oy verdikten sonra değiştirilemez.", "Evet, oyumu ver") : true;
    if (!evet) return;
    S.gonder = true;
    try {
      await API.rpc(fin ? "yilin_enleri_final_oyla" : "yilin_enleri_oyla", { p_dal: kod, p_aday: adayId });
      if (fin && S.d && S.d.benim) { S.d.benim.final = S.d.benim.final || {}; S.d.benim.final[kod] = adayId; S.d.final_oy = Number(S.d.final_oy || 0) + 1; if (S.o) S.o.final_oy = S.d.final_oy; }
      else if (S.d && S.d.benim) { S.d.benim.oy = S.d.benim.oy || {}; S.d.benim.oy[kod] = adayId; S.d.oy = Number(S.d.oy || 0) + 1; if (S.o) S.o.oy = S.d.oy; }
      if (typeof toast === "function") toast("Oyun kaydedildi.");
      ekranCiz(); kartTazele();
    } catch (err) { hata(err); ekranYenile(true); }
    finally { S.gonder = false; }
  }
  function alkisla(kod, dugme) {
    var d = dalBul(kod); if (!d) return;
    dugme.disabled = true;
    API.rpc("yilin_enleri_alkisla", { p_dal: kod }).then(function (v) {
      if (S.d && S.d.benim) { S.d.benim.alkis = S.d.benim.alkis || []; if (S.d.benim.alkis.indexOf(kod) < 0) S.d.benim.alkis.push(kod); }
      d.alkis = Number(v && v.alkis || d.alkis || 0);
      dugme.textContent = "👏 Alkışladın · " + sayi(d.alkis);
    }, function (err) { dugme.disabled = false; hata(err); });
  }

  /* ---------- arşiv (Siyaset Müzesi'nden açılır) ---------- */
  window.yilinEnleriArsivEkrani = function () {
    stil();
    iskelet("Yılın Enleri · Ödüller", '<div id="yeArsiv"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    API.rpc("yilin_enleri_arsiv").then(function (v) {
      var kap = el("yeArsiv"); if (!kap) return;
      var y = (v && v.yillar) || [];
      kap.innerHTML = y.length ? y.map(function (g) {
        return '<div class="ye-yil">' + k(g.ad) + "</div>" + (g.oduller || []).map(function (o) {
          return '<section class="ye-dal ye-acik"><h3>' + k(o.dal) + '</h3><div class="ye-kazanan">' + KUPA + "<div><small>KAZANAN</small><b>" + k(o.kazanan) + "</b>" + (o.alt ? "<span>" + k(o.alt) + "</span>" : "")
            + "<span>%" + yz(yuzde(Number(o.oy || 0), Number(o.toplam || 0))) + " · " + sayi(o.oy) + " oy</span></div></div>" + (o.metin ? '<p class="ye-bos" style="color:var(--txt2,#c9d1e6)">“' + k(o.metin) + "”</p>" : "") + "</section>";
        }).join("");
      }).join("") : '<div class="bos">Henüz açıklanmış bir ödül yok. İlk tören 31 Aralık gecesi.</div>';
    }, function (err) { var kap = el("yeArsiv"); if (kap) kap.innerHTML = '<div class="bos">' + k(typeof hataCevir === "function" ? hataCevir(err.message) : err.message) + "</div>"; });
  };
  window.yilinEnleriArsivAc = function () { if (typeof modalKapat === "function") modalKapat(); if (typeof ekranAc === "function") ekranAc(window.yilinEnleriArsivEkrani); };

  /* ---------- olaylar ---------- */
  document.addEventListener("click", function (ev) {
    var t = ev.target && ev.target.closest ? ev.target.closest("[data-ye-ac],[data-ye-oner],[data-ye-oy],[data-ye-alkis],[data-ye-arsiv]") : null; if (!t) return;
    if (t.hasAttribute("data-ye-ac")) { ev.preventDefault(); window.yilinEnleriAc(); }
    else if (t.hasAttribute("data-ye-oner")) { if (!t.disabled) adayPencere(t.getAttribute("data-ye-oner")); }
    else if (t.hasAttribute("data-ye-oy")) oyVer(t.getAttribute("data-ye-oy"), Number(t.getAttribute("data-ye-aday")));
    else if (t.hasAttribute("data-ye-alkis")) { if (!t.disabled) alkisla(t.getAttribute("data-ye-alkis"), t); }
    else if (t.hasAttribute("data-ye-arsiv")) window.yilinEnleriArsivAc();
  });

  /* Gündem'e kart: sandikGundemHtml'i sarar (genel_anket.js ile aynı yöntem). */
  var eski = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var once = ""; try { once = typeof eski === "function" ? eski.apply(this, arguments) || "" : ""; } catch (_) {}
    if (S.yok) return once;
    try {
      stil();
      ozetAl(false).then(function () { kartTazele(); pencereDene(); }, function () {});
      var h = kartHtml();
      return once + '<div id="yeKartYer" data-imza="' + k(h.replace(/<span data-ye-sure[^>]*>[^<]*<\/span>/g, "")) + '">' + h + "</div>";
    } catch (_) { return once; }
  };

  /* Evre başına bir kez (cihazda) kısa hatırlatma penceresi: aday gösterme, oylama, tören. Hesabı 24 saatten yeni olana gösterilmez. */
  function pencereDene() {
    var o = S.o, e = evre(o); if (e !== "aday" && e !== "oy" && e !== "final" && e !== "toren") return;
    if (e === "aday" && Number(o.oneri) > 0) return;
    if (e === "oy" && Number(o.oy) > 0) return;
    if (e === "final" && Number(o.final_oy) > 0) return;
    try { var p = D.durum.profil; if (p && p.olusturma && Date.now() - ms(p.olusturma) < 864e5) return; } catch (_) {}
    var anahtar = "so_ye_" + o.id + "_" + e; if (yerel(anahtar)) return;
    if (typeof modal !== "function" || el("yeKap")) return;
    if (el("modal") || el("rhKatman")) { S.bekle++; if (S.bekle < 40) setTimeout(pencereDene, 4000); return; }
    S.bekle = 0; yerel(anahtar, "1"); stil();
    var b = { aday: ["Aday gösterme başladı", "Yılın siyasetçisi, gazetesi, belediye başkanı… " + Number(o.oneri_dal) + " dalda adayını göster. En çok gösterilen 3 isim finale kalır.", "Aday göster"],
              oy: ["Oylama başladı", "Finalistler belli oldu. Her dalda 1 oy hakkın var; sonuçlar 31 Aralık gecesi canlı törenle açıklanacak.", "Oy ver"],
              final: ["Eşitlik çıktı: final oylaması", Number(o.final_dal) + " dalda birincilik eşit bitti. Eşit kalanlar arasında yeniden 1 oy hakkın var; oylama " + gunSaat(o.fin_bit) + "'da kapanıyor.", "Final oyunu ver"],
              toren: ["Ödül töreni başladı", "Ödüller birer birer açıklanıyor. Töreni izle, kazananları alkışla.", "Töreni izle"] }[e];
    var m = modal('<div class="ye-hero" style="margin:0 0 4px">' + KUPA + "<h2>" + k(o.ad) + "</h2><p><b>" + b[0] + ".</b> " + b[1] + "</p></div>"
      + '<button type="button" class="btn" data-ye-ac="1">' + b[2] + '</button><button type="button" class="btn ikinci" id="yeSonra">Sonra</button>');
    var sn = m.querySelector("#yeSonra"); if (sn) sn.onclick = function () { modalKapat(); };
  }

  /* Açılış ve arka plan: oturum hazır olunca bir kez sor; sonra yalnız Gündem çizildikçe (60 sn önbellek). */
  var deneme = 0;
  function acilis() {
    deneme++;
    var hazir = typeof API !== "undefined" && API && API.rpc && typeof D !== "undefined" && D && D.durum && D.durum.profil;
    if (!hazir) { if (deneme < 60) setTimeout(acilis, 2500); return; }
    ozetAl(true).then(function () { kartTazele(); setTimeout(pencereDene, 9000); }, function () {});
  }
  setTimeout(acilis, 3500 + Math.random() * 2000);
  document.addEventListener("visibilitychange", function () {
    if (document.hidden || S.yok) return;
    if (el("yeKap")) ekranYenile(true); else if (el("yeKartYer")) ozetAl(false).then(kartTazele, function () {});
  });

  /* Saniyelik sayaç: yalnız ekrandaki metinleri günceller; evre ya da açıklanma anı gelince sunucudan tazeler (yük dağılsın diye 1,5–5 sn rastgele gecikmeyle). */
  setInterval(function () {
    if (document.hidden || !S.o || !S.o.var) return;
    var o = S.o, t = an();
    document.querySelectorAll("[data-ye-sure]").forEach(function (x) { var a = o[x.getAttribute("data-ye-sure")]; if (a) x.textContent = kalan(ms(a) - t); });
    document.querySelectorAll("[data-ye-acik]").forEach(function (x) { var a = ms(x.getAttribute("data-ye-acik")); x.textContent = t >= a ? "açılıyor…" : kalan(a - t); });
    var e = evre(o), kap = el("yeKap"), simdi = Date.now();
    // Saat bir evre sınırını geçtiyse (aday gösterme/oylama/tören başı-sonu) özet sunucudan tazelenir; herkes aynı saniyede sormasın diye 2–20 sn dağıtılır.
    var z = 0; ["aday_bas", "aday_bit", "oy_bas", "oy_bit", "fin_bas", "fin_bit", "toren", "toren_bit", "kapanis"].forEach(function (a) { if (o[a] && t >= ms(o[a])) z++; });
    if (S.z == null) S.z = z;
    else if (z !== S.z) {
      S.z = z;
      setTimeout(function () { ozetAl(true).then(function () { kartTazele(); if (el("yeKap")) ekranYenile(true); else pencereDene(); }, function () {}); }, 2000 + Math.random() * (t >= ms(o.toren) && t < ms(o.toren) + 60000 ? 4000 : 18000));
    }
    if (S.kartEvre !== e) { S.kartEvre = e; kartTazele(); }
    if (!kap || !S.d) return;
    var gerek = false;
    if (S.sonEvre && S.sonEvre !== e) gerek = true;
    if (e === "toren" || e === "bitti") (S.d.dallar || []).forEach(function (d) { if (!d.acik && t >= ms(d.acik_at)) gerek = true; });
    if (gerek && !S.planli) { S.planli = true; setTimeout(function () { S.planli = false; if (el("yeKap")) ekranYenile(true); }, 1500 + Math.random() * 3500); }
    // Tören sırasında (ve törene son 3 dakikada) ekran açıkken 12–18 sn'de bir tazele: alkış sayıları ve yeni açıklananlar.
    var yakin = e === "toren" || (e === "bekle" && ms(o.toren) - t < 180000);
    if (yakin && !S.planli && simdi >= S.sonraki && (typeof YUK === "undefined" || !YUK.otomatik || YUK.otomatik())) { S.sonraki = simdi + 12000 + Math.random() * 6000; ekranYenile(true); }
  }, 1000);
})();
