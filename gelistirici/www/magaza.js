/* =====================================================================
   MAĞAZA (sunucu: sql/115_magaza.sql)
   - Mağazaya giriş: üst çubuktaki cüzdan (altın +, her ekranda), Gündem'in en üstündeki şerit,
     Hayat › Mağaza ve Profilim › Mağaza. Ürünler: Başlangıç Paketi, Siyaset Kartı (30 gün), ₺ paketleri,
     Reklamsız Ödüller ve Destekçi Rozeti. Fiyatlar telefonda App Store / Google Play'den gelir;
     web'de yalnız vitrin gösterilir.
   - Siyaset Kartı günlük ödülü (Hayat ve Mağaza ekranında).
   - Reklamsız Ödüller ya da aktif Kart: "Reklam izle" reklam göstermeden ödül verir.
   - Destekçi yıldızı ve Kart rozeti: sohbette, oyuncu kartında ve profilde adın yanında.
   - Yöneticiye satış özeti.
   ===================================================================== */
(function () {
  "use strict";
  if (window.MGZ_YUKLENDI) return;
  window.MGZ_YUKLENDI = true;

  const stil = document.createElement("style");
  stil.textContent = `
  .mg-rz{display:inline-flex;align-items:center;vertical-align:-2px;margin-left:5px;gap:3px}
  .mg-rz svg{width:14px;height:14px}
  .mg-rz .mg-yildiz{color:#F2C94C}
  .mg-rz .mg-kart{font-size:10.5px;font-weight:800;letter-spacing:.2px;padding:1px 6px;border-radius:6px;background:var(--inkbg);color:var(--ink2);line-height:1.5}
  .mg-rz .mg-kurucu{font-size:10.5px;font-weight:800;letter-spacing:.2px;padding:1px 6px;border-radius:6px;background:linear-gradient(160deg,#F5D06A,#E0A82E);color:#1a1530;line-height:1.5}
  h3 .mg-rz .mg-kurucu{font-size:12px;padding:2px 8px}
  .mg-rz .mg-unvan{font-size:11px;font-weight:700;font-style:italic;padding:1px 7px;border-radius:999px;border:1px solid rgba(242,201,76,.55);color:#F2C94C;line-height:1.5;white-space:nowrap}
  h3 .mg-rz .mg-unvan{font-size:13px;padding:2px 9px}
  .mg-rz .mg-sezon{color:#8FD3FF}
  .mg-isim{text-shadow:0 0 8px rgba(242,201,76,.8);font-weight:800}
  .mg-sahne{position:relative;border-radius:18px;padding:3px;margin-bottom:10px;background:linear-gradient(135deg,#F5D06A,#B8860B 45%,#F5D06A);box-shadow:0 0 18px rgba(242,201,76,.35)}
  .mg-sahne>:not(.mg-sahne-et){border-radius:15px;overflow:hidden}
  .mg-sahne-et{position:absolute;top:-9px;right:14px;z-index:2;font-size:11px;font-weight:800;padding:2px 9px;border-radius:999px;background:#F2C94C;color:#1a1530}
  .kart.mg-pk{border:2px solid #E0A82E;box-shadow:0 0 16px rgba(242,201,76,.28);overflow:hidden}
  .kart.mg-pk .amb{box-shadow:0 0 0 3px #F2C94C,0 0 14px rgba(242,201,76,.5)}
  .mg-pk-serit{display:flex;align-items:center;justify-content:center;gap:8px;margin:-15px -15px 14px;padding:6px 10px;background:linear-gradient(160deg,#F5D06A,#E0A82E);color:#1a1530;font-size:12.5px;font-weight:800;letter-spacing:1.5px;text-transform:none}
  .mg-pk-serit svg{width:13px;height:13px}
  .mg-ek{width:auto !important;min-height:44px;margin:8px 0 0 !important;padding:8px 14px !important;font-size:14px;white-space:normal;text-align:left}
  .mg-unvan-liste{display:grid;gap:8px;margin:12px 0}
  .mg-unvan-liste button{width:100%;min-height:48px;margin:0 !important;text-align:left;font-size:16px}
  .portre.mg-cerceve{box-shadow:0 0 0 2px #F2C94C,0 0 8px rgba(242,201,76,.55)}
  h3 .mg-rz svg{width:20px;height:20px} h3 .mg-rz .mg-kart{font-size:12px;padding:2px 8px}
  .mg-vitrin{position:relative;border-radius:18px;padding:18px 16px 16px;margin-bottom:12px;overflow:hidden;
    background:radial-gradient(120% 90% at 100% 0%,rgba(123,97,255,.35),transparent 60%),linear-gradient(160deg,var(--panel2),var(--panel));border:1px solid var(--line2)}
  .mg-vitrin.altin{background:radial-gradient(120% 90% at 100% 0%,rgba(242,201,76,.28),transparent 60%),linear-gradient(160deg,var(--panel2),var(--panel))}
  .mg-vitrin h2{font-size:22px;margin:2px 0 4px} .mg-vitrin .alt{margin:0 0 10px}
  .mg-etiket{display:inline-block;font-size:12px;font-weight:800;padding:3px 9px;border-radius:999px;background:var(--ink);color:#fff}
  .mg-vitrin.altin .mg-etiket{background:#F2C94C;color:#1a1530}
  .mg-liste{list-style:none;margin:0 0 12px;padding:0}
  .mg-liste li{display:flex;gap:9px;align-items:flex-start;padding:5px 0;font-size:15px;line-height:1.35}
  .mg-liste li svg{flex:0 0 18px;width:18px;height:18px;color:var(--good);margin-top:1px}
  .mg-fiyat{width:auto !important;flex:0 0 auto;min-width:104px;padding:10px 14px !important;margin:0 !important;font-weight:800;white-space:nowrap;display:inline-flex !important;justify-content:center;align-items:center}
  .mg-satir{display:flex;align-items:center;gap:12px;padding:12px 0;border-bottom:1px solid var(--line)}
  .mg-satir:last-child{border-bottom:0}
  .mg-satir .orta{flex:1;min-width:0}
  .mg-miktar{font-size:20px;font-weight:800;font-variant-numeric:tabular-nums}
  .mg-ikon{flex:0 0 44px;width:44px;height:44px;border-radius:12px;display:grid;place-items:center;background:var(--inkbg);color:var(--ink2)}
  .mg-ikon svg{width:24px;height:24px}
  .mg-kartdurum{background:var(--inkbg);border-radius:14px;padding:12px 14px;margin-bottom:12px;display:flex;gap:12px;align-items:center}
  .mg-kartdurum .orta{flex:1;min-width:0}
  .mg-not{font-size:12.5px;color:var(--faint);line-height:1.45;margin:10px 2px 0}
  .mg-sahip{color:var(--good);font-weight:800;font-size:14px;white-space:nowrap}
  .mg-not a{color:var(--ink2);font-weight:700}
  .ust .para-cip.mg-cip{display:inline-flex;align-items:center;gap:6px;padding:0 4px 0 10px}
  .mg-arti{width:24px;height:24px;border-radius:7px;background:linear-gradient(160deg,#F5D06A,#E0A82E);color:#1a1530;display:grid;place-items:center;flex:none}
  .mg-arti svg{width:15px;height:15px}
  .mg-cip .mg-nokta{position:absolute;top:-3px;right:-3px;width:10px;height:10px;border-radius:50%;background:var(--al);border:2px solid var(--bg)}
  .mg-serit{display:flex;align-items:center;gap:12px;width:100%;text-align:left;border-radius:16px;padding:12px 14px;margin:0 0 12px;cursor:pointer;color:inherit;font:inherit;
    background:radial-gradient(120% 140% at 100% 0%,rgba(242,201,76,.30),transparent 62%),linear-gradient(160deg,var(--panel2),var(--panel));border:1px solid rgba(242,201,76,.38)}
  .mg-serit .mg-ikon{background:rgba(242,201,76,.16);color:#F2C94C}
  .mg-serit .orta{flex:1;min-width:0} .mg-serit b{display:block;font-size:16px} .mg-serit .kucuk{display:block}
  .mg-serit .ok{color:#F2C94C;font-size:22px;font-weight:700}
  .mg-kmp{display:block;margin:0 0 12px;padding:14px 16px;border-radius:13px;background:#5b0f1c;color:#fff}.mg-kmp b{display:block;font-size:17px;line-height:1.3}.mg-kmp span{display:block;margin-top:3px;font-size:14.5px;line-height:1.4;color:#f3cdd2}
  .mg-eski{margin-left:4px;font-size:13.5px;font-weight:500;opacity:.62;white-space:nowrap}.mg-ekhed{font-size:14px;font-weight:700;color:#F2C94C;line-height:1.35}
  .km-band + .serit{margin-top:0}

  /* 31.12.2026: en üstte yeni gelenler */
  .mg-yeni{margin:0 0 16px}
  .mg-yeni>h2{font-size:19px;letter-spacing:-.35px;line-height:1.2;margin:2px 2px 10px}
  .mg-yeni-iz{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:10px}
  .mg-yn{display:flex;flex-direction:column;min-width:0;border-radius:18px;overflow:hidden;background:var(--panel2);border:1px solid var(--line2)}
  .mg-yn-res{height:112px;display:flex;align-items:center;justify-content:center;gap:6px;background:#e9e2d3;color:#3a2f1c}
  .mg-yn-res .portre{width:54px;height:54px;border-radius:50%;flex:none}
  .mg-yn-res .portre.yeni{width:70px;height:70px;box-shadow:0 0 0 3px #b8860b}
  .mg-yn-res>svg.ok{width:18px;height:18px;flex:none}
  .mg-yn-gec{width:calc(100% - 24px);max-width:170px;display:grid;gap:5px}
  .mg-yn-gec span{display:block;padding:5px 9px;border-radius:7px;font-size:12px;font-weight:700;line-height:1.25;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .mg-yn-gec .es{background:rgba(58,47,28,.1);color:#75684f;text-decoration:line-through}
  .mg-yn-gec .si{background:#fff;color:#2a2214;box-shadow:0 1px 4px rgba(58,47,28,.22)}
  .mg-yn-ic{flex:1;display:flex;flex-direction:column;padding:11px 12px 3px}
  .mg-yn-ic b{font-size:15px;line-height:1.25;letter-spacing:-.15px}
  .mg-yn-ic p{margin:5px 0 0;font-size:13px;line-height:1.4;color:var(--txt2);overflow-wrap:anywhere}
  .mg-yn-ic .mg-yn-not{color:#F2C94C;font-weight:600}
  .mg-yn-alt{margin-top:auto;padding-top:10px;display:grid;gap:2px}
  .mg-store .mg-yn .mg-fiyat{width:100% !important;max-width:none;min-width:0;min-height:44px;font-size:14.5px;white-space:normal}
  .mg-store .mg-yn .mg-sahip{text-align:center;white-space:normal;padding:8px 0;line-height:1.35;color:var(--mut)}
  .mg-yn-bilgi{min-height:44px;padding:0;border:0;background:none;color:var(--ink2);font:inherit;font-size:13px;font-weight:700;cursor:pointer}
  @media(max-width:350px){.mg-yn-res{gap:4px}.mg-yn-res .portre{width:44px;height:44px}.mg-yn-res .portre.yeni{width:58px;height:58px}.mg-yn-ic{padding:10px 9px 3px}.mg-yn-gec{width:calc(100% - 16px)}.mg-store .mg-yn .mg-fiyat{font-size:13px;max-width:none;white-space:normal}}

  /* App Store esintili, oyun temasını koruyan dar ve dokunmatik mağaza vitrini */
  .mg-store{width:100%;max-width:760px;min-width:0;margin:0 auto;padding:0 2px 28px;box-sizing:border-box}
  .mg-store .bolum-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:24px 2px 10px}
  .mg-store .bolum-bas h2{font-size:19px;letter-spacing:-.35px;line-height:1.2;margin:0}
  .mg-store .bolum-bas .kucuk{font-size:12px;text-align:right;line-height:1.35}
  .mg-store .kart{border-radius:20px;padding:3px 15px;overflow:hidden}
  .mg-store .mg-satir{display:grid;grid-template-columns:44px minmax(0,1fr) auto;align-items:center;gap:12px;min-height:78px;padding:13px 0;border-bottom:1px solid var(--line);box-sizing:border-box}
  .mg-store .mg-satir:last-child{border-bottom:0}
  .mg-store .mg-satir .orta{min-width:0;overflow-wrap:anywhere}
  .mg-store .mg-satir .orta>b{display:block;font-size:15.5px;line-height:1.28;letter-spacing:-.15px;margin:0 0 3px}
  .mg-store .mg-satir .orta>.kucuk,.mg-store .mg-satir .orta>div.kucuk{font-size:12.5px;line-height:1.42;opacity:.92}
  .mg-store .mg-satir .mg-miktar{font-size:18px;line-height:1.25}
  .mg-store .mg-ikon{width:44px;height:44px;flex:0 0 44px;border-radius:12px}
  .mg-store .mg-ikon svg{width:23px;height:23px}
  .mg-store .mg-fiyat{min-height:42px;min-width:92px;max-width:140px;padding:9px 12px !important;border-radius:999px !important;font-size:14px;line-height:1.15;font-weight:800;letter-spacing:-.15px;box-sizing:border-box;touch-action:manipulation}
  .mg-store .mg-fiyat.btn.altin{background:#207bff !important;color:#fff !important;border-color:#207bff !important;box-shadow:0 3px 11px rgba(32,123,255,.2)}
  .mg-store .mg-fiyat.btn.ikinci{background:rgba(32,123,255,.13) !important;color:#8fbeff !important;border-color:rgba(84,151,255,.28) !important;box-shadow:none}
  .mg-store .mg-fiyat:disabled{opacity:.82;cursor:not-allowed}
  .mg-store .mg-sahip{font-size:12.5px;text-align:right}
  .mg-store .mg-yakinda{color:var(--mut)}
  .mg-store .mg-etiket{font-size:11px;padding:3px 8px}
  .mg-store .mg-vitrin{border-radius:22px;padding:19px 18px 17px;margin-bottom:13px}
  .mg-store .mg-vitrin h2{font-size:21px;line-height:1.25;letter-spacing:-.4px}
  .mg-store .mg-vitrin .alt{font-size:13px;line-height:1.45}
  .mg-store .mg-liste li{font-size:13.5px;line-height:1.4;padding:5px 0}
  .mg-store .mg-kartdurum{border-radius:18px;padding:13px 14px;gap:11px}
  .mg-store .mg-kartdurum .kucuk{font-size:12.5px;line-height:1.4}
  .mg-store .mg-not{font-size:11.5px;line-height:1.5;margin:13px 4px}
  .mg-store .mg-ek{max-width:100%;border-radius:11px !important;font-size:12.5px;line-height:1.3}
  @media(max-width:520px){
    .mg-store{padding:0 0 24px}
    .mg-store .kart{padding:2px 11px;border-radius:17px}
    .mg-store .bolum-bas{margin:21px 3px 9px}
    .mg-store .bolum-bas h2{font-size:18px}
    .mg-store .bolum-bas .kucuk{font-size:11px;max-width:48%}
    .mg-store .mg-satir{grid-template-columns:40px minmax(0,1fr) auto;gap:9px;min-height:75px;padding:12px 0}
    .mg-store .mg-ikon{width:40px;height:40px;flex-basis:40px;border-radius:11px}
    .mg-store .mg-ikon svg{width:21px;height:21px}
    .mg-store .mg-satir .orta>b{font-size:14px}
    .mg-store .mg-satir .orta>.kucuk,.mg-store .mg-satir .orta>div.kucuk{font-size:11.5px}
    .mg-store .mg-satir .mg-miktar{font-size:16px}
    .mg-store .mg-fiyat{min-width:78px;max-width:106px;min-height:40px;padding:9px 8px !important;font-size:12.5px}
    .mg-store .mg-vitrin{padding:16px 14px;border-radius:19px}
    .mg-store .mg-vitrin h2{font-size:20px}
    .mg-store .mg-kartdurum{flex-wrap:wrap}
    .mg-store .mg-liste li{font-size:13px}
  }
  @media(max-width:350px){
    .mg-store .mg-satir{grid-template-columns:34px minmax(0,1fr) auto;gap:7px}
    .mg-store .mg-ikon{width:34px;height:34px;flex-basis:34px}
    .mg-store .mg-ikon svg{width:19px;height:19px}
    .mg-store .mg-fiyat{min-width:70px;max-width:92px;font-size:12px;padding:8px 6px !important}
  }
  `;
  document.head.appendChild(stil);

  const M = window.MGZ = window.MGZ || { durum: null, rozet: {}, rozetZaman: 0 };
  const hata = (err) => toast(hataCevir((err && err.message) || String(err)), true);
  const tl = (n) => fmt(Math.round(Number(n) || 0)) + "\u00a0₺";
  const SVG = {
    yildiz: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2.6l2.9 6.1 6.6.8-4.9 4.5 1.3 6.6L12 17.3l-5.9 3.3 1.3-6.6-4.9-4.5 6.6-.8z"/></svg>',
    tik: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.2 4.2L19 7"/></svg>',
    para: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><ellipse cx="12" cy="6" rx="7" ry="3"/><path d="M5 6v6c0 1.7 3.1 3 7 3s7-1.3 7-3V6"/><path d="M5 12v6c0 1.7 3.1 3 7 3s7-1.3 7-3v-6"/></svg>',
    kart: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="3"/><path d="M3 10h18M7 15h4"/></svg>',
    reklam: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="13" rx="3"/><path d="M10 9l5 2.5-5 2.5z"/><path d="M4 21L20 3"/></svg>',
    canta: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 8h14l-1.2 11.2a2 2 0 0 1-2 1.8H8.2a2 2 0 0 1-2-1.8z"/><path d="M9 8V6.5a3 3 0 0 1 6 0V8"/></svg>',
    arti: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3.2" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>',
    isilti: '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2l1.9 6.1L20 10l-6.1 1.9L12 18l-1.9-6.1L4 10l6.1-1.9z"/><path d="M19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8z"/></svg>',
    kalem: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20h4L19 9l-4-4L4 16z"/><path d="M13.5 6.5l4 4"/></svg>',
    firca: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="12" rx="2"/><path d="M7 20h10M12 16v4M7 12l3-3 3 3 2-2 2 2"/></svg>',
    bina: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21h18M5 21V9l7-5 7 5v12"/><path d="M9 21v-6h6v6"/></svg>',
    hediye: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="9" width="18" height="12" rx="2"/><path d="M3 13h18M12 9v12"/><path d="M12 9c-2-4-6-4-6-1.5S9 9 12 9zm0 0c2-4 6-4 6-1.5S15 9 12 9z"/></svg>'
  };

  /* ---------- Rozetler (sohbet, oyuncu kartı, profil) ---------- */
  const belirtec = (kad) => { const r = kad && kad.charAt(0) !== "#" ? M.rozet[kad] : null; return r ? String(r).split(",") : []; };
  const varMi = (kad, ne) => belirtec(kad).includes(ne);
  function rozetHtml(kad) {
    const l = belirtec(kad); if (!l.length) return "";
    const unv = l.find(x => x.startsWith("u:")), sezon = l.filter(x => x.startsWith("r:"));
    const ic = `${l.includes("destekci") ? `<span class="mg-yildiz" title="Destekçi">${SVG.yildiz}</span>` : ""}${l.includes("kurucu") ? `<span class="mg-kurucu" title="Kurucu Destekçi">Kurucu</span>` : ""}${sezon.map(x => `<span class="mg-sezon" title="${e(x.slice(2))}">${SVG.isilti}</span>`).join("")}${l.includes("kart") ? `<span class="mg-kart" title="Siyaset Kartı">Kart</span>` : ""}${unv ? `<span class="mg-unvan">${e(unv.slice(2))}</span>` : ""}${typeof window.M2_ROZET === "function" ? window.M2_ROZET(l, kad) : ""}`;
    return ic ? `<span class="mg-rz">${ic}</span>` : "";
  }
  M.rozetHtml = rozetHtml;
  const cerceveli = (kad) => varMi(kad, "cerceve");
  const imzali = (kad) => varMi(kad, "imza");
  const partiKimlikli = (id) => String(M.rozet["#partiler"] || "").split(",").includes(String(id));
  // Kampanya Tasarım Paketi: düzenleyenin mitinginde altın sahne
  function sahneSar() {
    if (typeof window.mtSahneHtml !== "function" || window.mtSahneHtml._mgz) return;
    const once = window.mtSahneHtml;
    const yeni = function (d) {
      const h = once.apply(this, arguments);
      return d && varMi(d.kad, "kampanya_tasarim") ? `<div class="mg-sahne"><span class="mg-sahne-et">Özel sahne</span>${h}</div>` : h;
    };
    yeni._mgz = true; if (once._bilet) yeni._bilet = true;
    window.mtSahneHtml = yeni; try { mtSahneHtml = yeni; } catch (_) {}
  }
  sahneSar(); setTimeout(sahneSar, 3000);
  // Parti Kimlik Paketi: parti sayfasının başlık kartı kurumsal kimlik görünümü alır
  function partiKimlikSus(id) {
    if (!partiKimlikli(id)) return;
    const amb = document.querySelector(".kart .amb"), k = amb && amb.closest(".kart");
    if (!k || k.classList.contains("mg-pk")) return;
    k.classList.add("mg-pk"); k.insertAdjacentHTML("afterbegin", `<div class="mg-pk-serit">${SVG.yildiz}<span>Kurumsal Kimlik</span>${SVG.yildiz}</div>`);
  }
  if (typeof partiDetay === "function") {
    const eskiParti = partiDetay;
    window.partiDetay = partiDetay = async function (id) {
      const r = await eskiParti.apply(this, arguments);
      try { await rozetleriYukle(); partiKimlikSus(id); } catch (_) {}
      return r;
    };
  }
  // Altın Portre Çerçevesi: portre nerede çizilirse çizilsin çevresine altın halka
  if (typeof portre === "function") {
    const eskiPortre = portre;
    window.portre = portre = function (kad) {
      const h = eskiPortre.apply(this, arguments);
      return cerceveli(kad) ? h.replace('class="portre"', 'class="portre mg-cerceve"') : h;
    };
  }
  async function rozetleriYukle(zorla) {
    if (!zorla && Date.now() - M.rozetZaman < 5 * 60 * 1000) return;
    M.rozetZaman = Date.now();
    try { M.rozet = (await API.rpc("magaza_rozetler")) || {}; M.rozetYuklendi = true; rozetleriUygula(); } catch (_) { /* eski sunucu */ }
  }
  // Ekranda zaten çizilmiş sohbet balonlarına rozet ekle (rozet listesi sonradan geldiyse)
  function rozetleriUygula() {
    document.querySelectorAll(".portre[data-portre]").forEach(s => s.classList.toggle("mg-cerceve", cerceveli(s.dataset.portre)));
    document.querySelectorAll(".balon[data-kad]").forEach(b => {
      const kim = b.querySelector(".kim"); if (!kim) return;
      const ad = kim.querySelector("span"); if (ad) ad.classList.toggle("mg-isim", imzali(b.dataset.kad));
      if (kim.querySelector(".mg-rz")) return;
      const rz = rozetHtml(b.dataset.kad);
      if (rz && ad) ad.insertAdjacentHTML("afterend", rz);
    });
  }
  if (typeof balonHtml === "function") {
    const eskiBalon = balonHtml;
    window.balonHtml = balonHtml = function (m, ozel) {
      let h = eskiBalon(m, ozel);
      if (!M.rozetYuklendi && !M._rozetIstek) { M._rozetIstek = true; rozetleriYukle(true).finally(() => { M._rozetIstek = false; }); }
      const rz = m && m.kad ? rozetHtml(m.kad) : "";
      if (m && m.kad && imzali(m.kad)) h = h.replace('<div class="kim"><span ', '<div class="kim"><span class="mg-isim" ');
      if (rz) { const i = h.indexOf('<div class="kim">'); if (i >= 0) { const j = h.indexOf("</span>", i); if (j > 0) h = h.slice(0, j + 7) + rz + h.slice(j + 7); } }
      return h;
    };
  }
  if (typeof oyuncuKart === "function") {
    const eskiKart = oyuncuKart;
    window.oyuncuKart = oyuncuKart = async function (kad) {
      const r = await eskiKart.apply(this, arguments);
      try {
        await rozetleriYukle();
        const rz = rozetHtml(kad), h3 = document.querySelector("#modal .modal h3");
        if (rz && h3 && !h3.querySelector(".mg-rz")) h3.insertAdjacentHTML("beforeend", rz);
      } catch (_) {}
      return r;
    };
  }
  if (typeof iskelet === "function") {
    const eskiIskelet = iskelet;
    window.iskelet = iskelet = function (baslik, govde, opt) {
      if (baslik === "Profilim" && typeof govde === "string" && D.durum && D.durum.profil) {
        const p = D.durum.profil, rz = rozetHtml(p.kad);
        if (rz) govde = govde.replace(`<h3>${e(p.kad)}</h3>`, `<h3>${e(p.kad)}${rz}</h3>`);
        govde = `<button class="giris-satir" onclick="ekranAc(magazaEkrani)" style="margin-bottom:12px"><span class="yik">${SVG.kart}</span><span class="orta"><b>Mağaza</b><span class="kucuk">Siyaset Kartı, ₺ paketleri, rozet ve görünüm</span></span><span class="ok">›</span></button>` + govde;
      }
      if (baslik === "Gündem" && typeof govde === "string") {
        // Haber şeridinin hemen altına (şerit yoksa en üste)
        const sr = gundemSeridi(), i = govde.indexOf('<div class="serit"'), j = i >= 0 ? govde.indexOf("</div></div>", i) : -1;
        govde = j > 0 ? govde.slice(0, j + 12) + sr + govde.slice(j + 12) : sr + govde;
      }
      const r = eskiIskelet.call(this, baslik, govde, opt);
      try { cipGuncelle(); } catch (_) {}
      return r;
    };
  }
  // Üst çubuktaki cüzdan: tutara dokununca cüzdan hareketleri (son 24 saat, kaynaklarıyla) açılır,
  // altın + işareti mağazayı açar (27.10.2026: eskiden ikisi de mağazayı açıyordu). Kart ödülü hazırsa kırmızı nokta.
  function cipGuncelle() {
    const c = document.querySelector(".ust .para-cip"); if (!c) return;
    if (!c.classList.contains("mg-cip")) {
      c.classList.add("mg-cip"); c.setAttribute("onclick", "ekranAc(typeof cuzdanEkrani==='function'?cuzdanEkrani:magazaEkrani)");
      c.setAttribute("aria-label", "Cüzdan: gelen ve giden paralar"); c.title = "Cüzdan";
      // 10.12.2026 (Ercan): + ile mağazaya giriş kaldırıldı; üst çubukta ayrı "Mağaza" düğmesi var (alt_menu.js)
      if (!window.SO_ALT_MENU) c.insertAdjacentHTML("beforeend", `<span class="mg-arti" role="button" aria-label="Mağaza: cüzdanına ₺ ekle" title="Mağaza" onclick="event.stopPropagation();ekranAc(magazaEkrani)">${SVG.arti}</span>`);
    }
    const nokta = !!(M.durum && M.durum.kart && M.durum.kart.odul_alinabilir);
    const hedef = (window.SO_ALT_MENU && document.querySelector(".ust .am-magaza")) || c;
    const n = hedef.querySelector(".mg-nokta");
    // 11.12.2026 (Destek #1915): nokta cüzdan çipindeyken çipe dokunmak cüzdan hareketlerini açıyordu; oyuncu ödülü bulamıyordu.
    // Nokta varken çipe dokunmak mağazayı (Kart ödülü) açar; nokta yokken eski davranış (cüzdan hareketleri) sürer.
    if (nokta && !n) hedef.insertAdjacentHTML("beforeend", `<span class="mg-nokta" role="button" aria-label="Günlük Kart ödülün hazır: almak için dokun" title="Günlük Kart ödülün hazır"></span>`); else if (!nokta && n) n.remove();
    if (hedef === c) {
      if (nokta && !c.dataset.mgOdul) { c.dataset.mgOdul = "1"; c.dataset.mgEskiTik = c.getAttribute("onclick") || ""; c.setAttribute("onclick", "ekranAc(magazaEkrani)"); c.setAttribute("title", "Günlük Kart ödülün hazır: almak için dokun"); }
      else if (!nokta && c.dataset.mgOdul) { c.setAttribute("onclick", c.dataset.mgEskiTik); delete c.dataset.mgOdul; delete c.dataset.mgEskiTik; c.removeAttribute("title"); }
    }
  }
  // Gündem'in en üstünde mağaza şeridi
  function gundemSeridi() {
    const d = M.durum;
    if (d && d.satis_acik === false) return "";
    const gunluk = d && d.kart ? d.kart.gunluk : 7500;
    if (d && d.kart && d.kart.aktif && d.kart.odul_alinabilir)
      return `<div class="mg-serit" id="mgSerit" role="button" onclick="ekranAc(magazaEkrani)"><span class="mg-ikon">${SVG.kart}</span><span class="orta"><b>Kart ödülün hazır</b><span class="kucuk">Bugünkü ${tl(gunluk)} seni bekliyor</span></span><button class="btn altin mg-fiyat" onclick="event.stopPropagation();MGZ.kartOdulAl()">${tl(gunluk)} al</button></div>`;
    const bas = d && (d.paketler || []).find(p => (p.baslangic || p.tur === "paket" || p.urun_id === "baslangic_paketi") && p.alinabilir);
    const alt = bas ? (Number(bas.ikram) > 0 ? `Hoş geldin ikramı: Başlangıç Paketi ${tl(Number(bas.miktar) + Number(bas.ikram))} ve ${bas.gun} günlük Siyaset Kartı`
        : `Başlangıç Paketi: ${tl(bas.miktar)} ve ${bas.gun} günlük Siyaset Kartı`)
      : d && d.kart && d.kart.aktif ? `Siyaset Kartın aktif · ${kalanGun(d.kart.bitis)}`
      : `Siyaset Kartı: her gün ${tl(gunluk)} · ₺ paketleri · Destekçi Rozeti`;
    return `<div class="mg-serit" id="mgSerit" role="button" onclick="ekranAc(magazaEkrani)"><span class="mg-ikon">${SVG.canta}</span><span class="orta"><b>Mağaza</b><span class="kucuk">${e(alt)}</span></span><span class="ok">›</span></div>`;
  }
  function seritTazele() {
    const s = document.querySelector("#mgSerit"); if (s) { const y = gundemSeridi(); if (y) s.outerHTML = y; else s.remove(); }
    try { cipGuncelle(); } catch (_) {}
  }
  M.seritTazele = seritTazele;

  /* ---------- Durum ---------- */
  async function durumYukle() {
    try { M.durum = await API.rpc("magaza_durum"); } catch (_) { M.durum = M.durum || null; }
    try { seritTazele(); } catch (_) {}
    return M.durum;
  }
  M.durumYukle = durumYukle;

  /* ---------- Reklamsız ödül ---------- */
  if (typeof REKLAM === "object" && REKLAM && typeof REKLAM.goster === "function") {
    const eskiGoster = REKLAM.goster;
    REKLAM.goster = async function () {
      const d = M.durum || await durumYukle();
      if (d && d.reklamsiz) return true;
      return eskiGoster.apply(this, arguments);
    };
  }

  /* ---------- Hayat ekranı: Kart ödülü, reklamsız etiketi, mağaza kısayolu ---------- */
  function hayatSus() {
    const d = M.durum; if (!d) return;
    const r = document.querySelector("#hReklam");
    if (r && d.reklamsiz && r.firstChild && r.firstChild.nodeType === 3) r.firstChild.textContent = "Ödülü al";
    const mg = document.querySelector("#hMagaza .kucuk"); if (mg) mg.textContent = "Kart ve ₺ paketleri";
    if (document.querySelector("#mgHayat")) return;
    const yer = r && r.closest(".satir"); if (!yer) return;
    let html = "";
    if (d.kart && d.kart.aktif) {
      html = `<div class="mg-kartdurum" id="mgHayat"><span class="mg-ikon">${SVG.kart}</span><div class="orta"><b>Siyaset Kartı</b><div class="kucuk">${kalanGun(d.kart.bitis)} · her gün ${tl(d.kart.gunluk)}</div></div>
        ${d.kart.odul_alinabilir ? `<button class="btn altin mg-fiyat" id="mgKartAl">${tl(d.kart.gunluk)} al</button>` : `<span class="mg-sahip">Bugün alındı</span>`}</div>`;
    } else if (d.satis_acik !== false) {
      html = `<button class="giris-satir" id="mgHayat" onclick="ekranAc(magazaEkrani)" style="margin:-2px 0 12px"><span class="yik">${SVG.kart}</span><span class="orta"><b>Siyaset Kartı</b><span class="kucuk">Her gün ${tl(d.kart ? d.kart.gunluk : 7500)}, reklamsız ödüller ve Kart rozeti</span></span><span class="ok">›</span></button>`;
    }
    if (!html) return;
    yer.insertAdjacentHTML("afterend", html);
    const b = document.querySelector("#mgKartAl"); if (b) b.onclick = kartOdulAl;
  }
  async function kartOdulAl() {
    const b = document.querySelector("#mgKartAl"); if (b) b.disabled = true;
    try {
      const r = await API.rpc("kart_odul_al"); M.durum = r;
      toast(`Siyaset Kartı ödülü: +${tl(r.sonuc.odul)}`);
      if (typeof rozetGuncelle === "function") rozetGuncelle();
      if (document.querySelector("#mgEkran")) magazaCiz(); else if (typeof hayatEkrani === "function" && document.querySelector("#hReklam")) hayatEkrani();
      seritTazele();
    } catch (err) { hata(err); if (b) b.disabled = false; }
  }
  M.kartOdulAl = kartOdulAl;
  if (typeof hayatCiz === "function") {
    const eskiHayat = hayatCiz;
    window.hayatCiz = hayatCiz = function (h) {
      const r = eskiHayat.apply(this, arguments);
      try { if (M.durum) hayatSus(); else durumYukle().then(hayatSus); } catch (_) {}
      return r;
    };
  }
  const kalanGun = (bitis) => {
    const ms = new Date(bitis).getTime() - (typeof simdi === "function" ? simdi() : Date.now());
    if (ms <= 0) return "süresi doldu";
    if (ms >= 86400000) return `${Math.ceil(ms / 86400000 - 0.01)} gün kaldı`;
    return `${Math.max(1, Math.ceil(ms / 3600000))} saat kaldı`;
  };

  /* ---------- Mağaza ekranı ---------- */
  let URUN = [];          // mağazadan gelen ürünler (fiyatlı)
  let MAGAZA_HATA = null; // satın almaya hazır değilse açıklama
  const yerel = () => typeof ODEME === "object" && ODEME && ODEME.eklenti();
  // 09.12.2026: hoş geldin ikramının bitimine kalan süre ("son 5 saat", "2 gün 3 saat kaldı")
  const ikramKalan = (bitis) => {
    const ms = new Date(bitis).getTime() - Date.now();
    if (!(ms > 0)) return "süresi doldu";
    const sa = Math.floor(ms / 3600000), g = Math.floor(sa / 24);
    return g >= 1 ? `${g} gün ${sa % 24} saat kaldı` : sa >= 1 ? `son ${sa} saat` : `son ${Math.max(1, Math.floor(ms / 60000))} dakika`;
  };

  window.magazaEkrani = async function magazaEkrani() {
    yukleniyor("Mağaza");
    const d = await durumYukle();
    if (!d) { iskelet("Mağaza", `<div class="bos">Mağaza yüklenemedi. Bağlantını kontrol edip yeniden dene.</div>`, { geri: true }); return; }
    URUN = []; MAGAZA_HATA = null;
    if (d.satis_acik === false) MAGAZA_HATA = "Mağaza şu an kapalı. Kısa süre sonra yeniden açılacak.";
    else if (yerel()) {
      try { await ODEME.hazirla(); URUN = await ODEME.urunler(d.paketler.map(p => p.urun_id)); }
      catch (err) { MAGAZA_HATA = hataCevir((err && err.message) || String(err)); }
    }
    magazaCiz();
  };
  // eski giriş noktaları yeni ekrana gider
  window.magazaModal = magazaModal = function () { modalKapat(); ekranAc(window.magazaEkrani); };

  // 30.12.2026: süreli kampanya (sunucudaki oyun.uygulama_ayar 'magaza_kampanya'); tutarı sunucu hesaplar, burada yalnız gösterilir
  const kampanya = (d) => d && d.kampanya && new Date(d.kampanya.bit).getTime() > Date.now() ? d.kampanya : null;
  M.fiyat = (p) => { const u = URUN.find(x => x.identifier === p.urun_id); return u ? u.priceString : ""; };
  function fiyatDugme(p) {
    if (p.sahip) return `<span class="mg-sahip">Sende var</span>`;
    if (!p.alinabilir) return `<span class="mg-sahip">Alındı</span>`;
    const u = URUN.find(x => x.identifier === p.urun_id);
    if (u) return `<button class="btn altin mg-fiyat" data-urun="${e(p.urun_id)}">${e(u.priceString)}</button>`;
    // 31.12.2026: App Store ürünü göndermiyorsa (onay bekliyor) basılamayan fiyat yerine açıklama; onay gelince düğme kendiliğinden açılır.
    // Hiç ürün gelmediyse (bağlantı, mağaza hatası) eskisi gibi gri fiyat kalır.
    if (URUN.length && yerel() && window.Capacitor && window.Capacitor.getPlatform() === "ios") return `<span class="mg-sahip mg-yakinda">iPhone'da yakında</span>`;
    return `<button class="btn ikinci mg-fiyat" disabled title="Satın alma telefondaki uygulamada">${e(p.fiyat || "—")}</button>`;
  }
  /* ---------- Yeni gelenler (31.12.2026): başlık, ürünler ve bitiş sunucudan (oyun.uygulama_ayar 'magaza_yeni') ---------- */
  const yeniBolum = (d) => {
    const y = d && d.yeni; if (!y || !(y.urunler || []).length || (y.bit && new Date(y.bit).getTime() <= Date.now())) return null;
    const l = y.urunler.map(id => (d.paketler || []).find(p => p.urun_id === id)).filter(p => p && (p.hak === "gorunum_degis" || p.hak === "parti_gecmis_sil"));
    return l.length ? { ...y, l } : null;
  };
  const gunAy = (z) => new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "long", timeZone: "Europe/Istanbul" });
  function yeniResim(p, y) {
    if (p.hak === "gorunum_degis") {
      const ok = '<svg class="ok" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 12h15M13 6l6 6-6 6"/></svg>';
      const K = window.KRK, ben = (K && K.kodMu(y.kod) && K.coz(y.kod)) ? y.kod : "K1~e01~2~yan~1~~e7.0~ea1.0~es1.0~~~~~";
      if (!K) return SVG.isilti;
      const b = ben.split("~"), kadin = b[1].charAt(0) === "k";   // aynı kıyafet, başka yüz ve saç
      const [yuz, sac, renk, sakal] = kadin ? (b[1] === "k08" ? ["k19", "omuz", "3", ""] : ["k08", "uzundalga", "3", ""]) : (b[1] === "e05" ? ["e12", "geri", "0", "kisa"] : ["e05", "modern", "3", "kisa"]);
      const n = b.slice(); n[1] = yuz; n[3] = sac; n[4] = renk; n[5] = sakal;
      return K.svg(ben, { ad: "Şimdiki görünüşün", renk: "#8d8069" }) + ok + K.svg(n.join("~"), { ad: "Yeni görünüş örneği", renk: "#5b0f1c" }).replace('class="portre"', 'class="portre yeni"');
    }
    const pr = (D.durum && D.durum.profil && D.durum.profil.parti) || null;
    return `<div class="mg-yn-gec" aria-hidden="true"><span class="es">Eski parti</span><span class="es">Eski parti</span><span class="si">${e(pr ? pr.kisa || pr.ad || "Şimdiki partin" : "Bağımsız")}</span></div>`;
  }
  function yeniMetin(p, y, d) {
    const hak = Number(d.jetonlar && d.jetonlar[p.hak]) || 0, kullan = (id, t) => `<button type="button" class="btn altin mg-fiyat" id="${id}">${t}</button>`;
    if (p.hak === "gorunum_degis") {
      const s = "Yüzünü, saçını, tenini ve göz rengini baştan seç.";
      if (hak) return { s, not: `${hak} hakkın var.`, dugme: kullan("mgGorunum", "Kullan") };
      if (y.gorunum === "ucretsiz") return { s, not: "Ücretsiz bir hakkın duruyor, önce onu kullan.", dugme: kullan("mgGorunum", "Ücretsiz değiştir") };
      if (y.gorunum === "yok") return { s, not: "Karakterin henüz yok. İlk seçimin ücretsiz.", dugme: kullan("mgGorunum", "Karakter oluştur") };
      return { s, dugme: fiyatDugme(p) };
    }
    const n = Number(y.eski_parti) || 0;
    const s = n ? `Kartında ${n} eski partin görünüyor. Tek dokunuşla gizle.` : "Eski partilerin kartında ve özgeçmişinde görünmez.";
    const kilit = y.kilit_bit ? `Seçim süreci sürüyor. ${gunAy(y.kilit_bit)} gecesinden sonra kullanılır.`
      : y.kilit_bas && new Date(y.kilit_bas).getTime() - Date.now() < 10 * 86400000 ? `${gunAy(new Date(y.kilit_bas).getTime() - 60000)} gece yarısına kadar kullanılır, sonra seçim bitince açılır.` : "";
    if (hak) return { s, not: kilit || `${hak} hakkın var.`, dugme: kullan("mgGecmis", "Kullan") };
    if (!n) return { s, dugme: `<span class="mg-sahip">Temizlenecek eski partin yok</span>` };
    return { s, not: kilit, dugme: fiyatDugme(p) };
  }
  function yeniHtml(y, d) {
    if (!y) return "";
    return `<section class="mg-yeni" id="mgYeni"><h2>${e(y.baslik || "Mağazaya yeni geldi")}</h2><div class="mg-yeni-iz">${y.l.map(p => { const m = yeniMetin(p, y, d);
      return `<article class="mg-yn"><div class="mg-yn-res">${yeniResim(p, y)}</div><div class="mg-yn-ic"><b>${e(p.ad)}</b><p>${e(m.s)}</p>${m.not ? `<p class="mg-yn-not">${e(m.not)}</p>` : ""}
        <div class="mg-yn-alt">${m.dugme}<button type="button" class="mg-yn-bilgi" data-yeni-bilgi="${e(p.urun_id)}">Nasıl çalışır?</button></div></div></article>`; }).join("")}</div></section>`;
  }
  function yeniBilgi(p) {
    const l = p.hak === "gorunum_degis"
      ? ["Yüzünü, tenini, saçını, sakalını ve göz rengini bir kez yeniden seçersin.", "Cinsiyetin değişmez. Kıyafetlerin ve eşyaların sende kalır.", "Kaydedene kadar eski hâlin durur."]
      : GECMIS_MADDE;
    modal(`<h3>${e(p.ad)}</h3><ul class="mg-liste">${l.map(t => `<li>${SVG.tik}<span>${t}</span></li>`).join("")}</ul><button type="button" class="btn ikinci" onclick="modalKapat()" style="min-height:48px">Tamam</button>`);
  }
  function magazaCiz() {
    const d = M.durum, P = d.paketler || [], yeni = MAGAZA_HATA ? null : yeniBolum(d), yeniMi = (hak) => !!(yeni && yeni.l.some(p => p.hak === hak));
    const bul = (id) => P.find(p => p.urun_id === id);
    // 09.12.2026: Başlangıç Paketi sunucudan "baslangic" işaretiyle gelir (ürün kimliği secimonline.starter_pack); para listesinde ikinci kez gösterilmez.
    const basMi = (p) => !!(p.baslangic || p.tur === "paket" || p.urun_id === "baslangic_paketi");
    const bas = P.find(basMi), kart = P.find(p => p.tur === "kart"), paralar = P.filter(p => p.tur === "para" && !basMi(p)), kalicilar = P.filter(p => p.tur === "kalici"), hizmetler = P.filter(p => p.tur === "jeton" && !yeniMi(p.hak)); // üst bölümde olan ürün burada yinelenmez
    const adHak = Number(d.jetonlar && d.jetonlar.ad_degis) || 0, gorHak = yeniMi("gorunum_degis") ? 0 : Number(d.jetonlar && d.jetonlar.gorunum_degis) || 0, gecHak = yeniMi("parti_gecmis_sil") ? 0 : Number(d.jetonlar && d.jetonlar.parti_gecmis_sil) || 0;
    const ikon = (p) => p.hak === "reklamsiz" ? SVG.reklam : p.hak === "kurucu" ? SVG.hediye : p.hak === "imza" ? SVG.kalem : p.hak === "kampanya_tasarim" ? SVG.firca : p.hak === "parti_kimlik" ? SVG.bina : String(p.hak || "").startsWith("rozet_") ? SVG.isilti : SVG.yildiz;
    const ek = (p) => {
      if (p.satis_bit && !p.sahip) return `<div class="kucuk" style="color:var(--gold2,#F2C94C);font-weight:700">Satış bitimine ${e(kalanGun(p.satis_bit).replace(" kaldı", ""))} kaldı</div>`;
      if (!p.sahip) return "";
      if (p.hak === "imza") return `<button type="button" class="btn ikinci mg-ek" id="mgUnvan">${d.unvan ? "Unvanın: " + e(d.unvan) + " · değiştir" : "Unvanını seç"}</button>`;
      if (p.hak === "parti_kimlik") {
        const pk = d.parti_kimlik || {};
        if (pk.parti) return `<div class="kucuk" style="color:var(--good);font-weight:700">Uygulandı: ${e(pk.parti)}</div>`;
        return pk.gb_parti ? `<button type="button" class="btn ikinci mg-ek" id="mgPartiKimlik">${e(pk.gb_parti)} partisine uygula</button>` : `<div class="kucuk">Uygulamak için bir partinin genel başkanı olmalısın.</div>`;
      }
      return "";
    };
    const gunluk = d.kart ? d.kart.gunluk : 7500;
    const madde = (t) => `<li>${SVG.tik}<span>${t}</span></li>`;
    const durumNot = MAGAZA_HATA ? `<div class="km-uyari" style="margin-bottom:12px">${e(MAGAZA_HATA)}</div>`
      : !yerel() ? `<div class="mg-kartdurum"><span class="mg-ikon">${SVG.kart}</span><div class="orta"><b>Satın alma telefonda</b><div class="kucuk">Ürünleri App Store ya da Google Play'deki Seçim Online uygulamasından alabilirsin. Aldıkların bu hesapta, web'de de geçerlidir.</div></div></div>` : "";
    const kartDurum = d.kart && d.kart.aktif ? `<div class="mg-kartdurum"><span class="mg-ikon">${SVG.kart}</span><div class="orta"><b>Siyaset Kartın aktif</b><div class="kucuk">${kalanGun(d.kart.bitis)} · her gün ${tl(gunluk)} · reklamsız ödüller</div></div>
      ${d.kart.odul_alinabilir ? `<button class="btn altin mg-fiyat" id="mgKartAl">${tl(gunluk)} al</button>` : `<span class="mg-sahip">Bugün alındı</span>`}</div>` : "";
    const kmp = kampanya(d), basEk = kmp ? Number(bas && bas.kampanya_ek) || 0 : 0;
    const kmpSerit = kmp && !MAGAZA_HATA ? `<section class="mg-kmp" id="mgKampanya"><b>${e(kmp.ad)}: %${e(kmp.oran)} fazla oyun parası</b><span>Bütün para paketlerinde. ${e(kmp.son)} biter.</span></section>` : "";
    const vitrinBas = bas && bas.alinabilir ? `<section class="mg-vitrin altin">
        <span class="mg-etiket">${e(bas.etiket || "Tek sefer")}</span><h2>${e(bas.ad)}</h2><p class="alt">Siyasete güçlü bir başlangıç. Hesap başına bir kez.</p>
        ${Number(bas.ikram) > 0 ? `<div class="kucuk" style="color:var(--gold2,#F2C94C);font-weight:800;margin:2px 0 8px">Hoş geldin ikramı: +${tl(bas.ikram)}${bas.ikram_bitis ? " · " + e(ikramKalan(bas.ikram_bitis)) : ""}</div>` : ""}
        <ul class="mg-liste">${madde(Number(bas.ikram) > 0 || basEk > 0 ? `Cüzdanına <b>${tl(Number(bas.miktar) + Number(bas.ikram) + basEk)}</b> (${tl(bas.miktar)}${Number(bas.ikram) > 0 ? ` + ${tl(bas.ikram)} ikram` : ""}${basEk > 0 ? ` + ${tl(basEk)} yılbaşı hediyesi` : ""})` : `Cüzdanına <b>${tl(bas.miktar)}</b>`)}${madde(`<b>${bas.gun} günlük</b> Siyaset Kartı: her gün ${tl(gunluk)}`)}${madde("Kart süresince reklamsız ödüller ve Kart rozeti")}</ul>
        <div style="display:flex;justify-content:flex-end">${fiyatDugme(bas)}</div></section>` : "";
    const vitrinKart = kart ? `<section class="mg-vitrin">
        <span class="mg-etiket">${e(kart.etiket || "En avantajlı")}</span><h2>Siyaset Kartı</h2><p class="alt">${kart.gun} gün boyunca her gün kazandırır. Kartın varken alırsan süre üstüne eklenir.</p>
        <ul class="mg-liste">${madde(`Hemen <b>${tl(kart.miktar)}</b>`)}${madde(`Her gün <b>${tl(gunluk)}</b> Kart ödülü (${kart.gun} günde ${tl(kart.miktar + gunluk * kart.gun)})`)}${madde("Reklam izlemeden günlük reklam ödülleri")}${madde(`Adının yanında ${`<span class="mg-rz"><span class="mg-kart">Kart</span></span>`} rozeti`)}</ul>
        <div style="display:flex;justify-content:space-between;align-items:center;gap:10px"><span class="kucuk">${kart.gun} gün · otomatik yenilenmez</span>${fiyatDugme(kart)}</div></section>` : "";
    const paraListe = paralar.length ? `<div class="bolum-bas"><h2>Oyun parası</h2><span class="kucuk">Cüzdan: ${tl(d.para)}</span></div>
      <div class="kart">${paralar.map(p => `<div class="mg-satir"><span class="mg-ikon">${SVG.para}</span><div class="orta"><div class="mg-miktar">${kmp && Number(p.kampanya_ek) > 0 ? `${tl(Number(p.miktar) + Number(p.kampanya_ek))} <s class="mg-eski">${tl(p.miktar)}</s>` : tl(p.miktar)}</div>${kmp && Number(p.kampanya_ek) > 0 ? `<div class="mg-ekhed">+${tl(p.kampanya_ek)} hediye</div>` : ""}<div class="kucuk">${e(p.ad)}${p.etiket && !(kmp && Number(p.kampanya_ek) > 0) ? ` · <span style="color:var(--good);font-weight:700">${e(p.etiket)}</span>` : ""}</div></div>${fiyatDugme(p)}</div>`).join("")}</div>` : "";
    const kaliciListe = kalicilar.length ? `<div class="bolum-bas"><h2>Kalıcı</h2><span class="kucuk">Bir kez al, hep senin</span></div>
      <div class="kart">${kalicilar.map(p => `<div class="mg-satir"><span class="mg-ikon" ${p.hak !== "reklamsiz" ? 'style="color:#F2C94C;background:rgba(242,201,76,.14)"' : ""}>${ikon(p)}</span><div class="orta"><b>${e(p.ad)}</b>${p.etiket && p.etiket !== "Kalıcı" ? ` <span class="mg-etiket" style="font-size:11px;padding:2px 7px;background:#F2C94C;color:#1a1530">${e(p.etiket)}</span>` : ""}<div class="kucuk">${e(p.aciklama || "")}</div>${ek(p)}</div>${fiyatDugme(p)}</div>`).join("")}</div>` : "";
    const hizmetListe = hizmetler.length || adHak || gorHak || gecHak ? `<div class="bolum-bas"><h2>Hizmetler</h2><span class="kucuk">Kullandıkça biter</span></div>
      <div class="kart">${hizmetler.map(p => `<div class="mg-satir"><span class="mg-ikon">${SVG.kalem}</span><div class="orta"><b>${e(p.ad)}</b><div class="kucuk">${e(p.aciklama || "")}</div></div>${fiyatDugme(p)}</div>`).join("")}
      ${adHak ? `<div class="mg-satir"><div class="orta"><b>${adHak} ad değiştirme hakkın var</b><div class="kucuk">Kullanıcı adını ya da ad soyadını değiştir</div></div><button type="button" class="btn altin mg-fiyat" id="mgAdDegis">Kullan</button></div>` : ""}
      ${gorHak ? `<div class="mg-satir"><span class="mg-ikon">${SVG.isilti}</span><div class="orta"><b>${gorHak} görünüm değiştirme hakkın var</b><div class="kucuk">Karakterinin görünüşünü yeniden seç</div></div><button type="button" class="btn altin mg-fiyat" id="mgGorunum">Kullan</button></div>` : ""}
      ${gecHak ? `<div class="mg-satir"><span class="mg-ikon">${SVG.isilti}</span><div class="orta"><b>${gecHak} parti geçmişi temizleme hakkın var</b><div class="kucuk">Eski partilerini kartından ve özgeçmişinden kaldır</div></div><button type="button" class="btn altin mg-fiyat" id="mgGecmis">Kullan</button></div>` : ""}</div>` : "";
    const yonetici = D.durum && D.durum.profil && D.durum.profil.yonetici ? `<div class="kart" id="mgSatis"><h2>Satış özeti · son 30 gün</h2><div class="kucuk">Yükleniyor…</div></div>` : "";
    const m2Ek = typeof window.M2_MAGAZA === "function" ? (function () { try { return window.M2_MAGAZA(d, fiyatDugme) || ""; } catch (_) { return ""; } })() : "";
    iskelet("Mağaza", `<div class="mg-store"><div id="mgEkran"></div>${durumNot}${yeniHtml(yeni, d)}${kmpSerit}${kartDurum}${vitrinBas}${vitrinKart}${paraListe}${kaliciListe}${hizmetListe}${m2Ek}
      ${yerel() ? `<button class="btn ikinci" id="mgGeri">Satın alımları geri yükle</button>` : ""}
      <p class="mg-not">Ödeme Apple ya da Google hesabından alınır ve mağazanın onayından sonra birkaç saniye içinde hesabına işlenir. Oyun parası gerçek paraya çevrilemez, devredilemez. Oy, makam ve seçim sonucu satılmaz; satın alınan para da oyunun günlük bağış ve yayın sınırlarına tabidir. <a href="https://feniksklein.github.io/Se-im-Online/gizlilik.html" target="_blank" rel="noopener">Gizlilik</a></p>
      ${yonetici}</div>`, { geri: true });
    document.querySelectorAll("[data-urun]").forEach(b => b.onclick = () => satinAl(b.dataset.urun, b));
    const ka = document.querySelector("#mgKartAl"); if (ka) ka.onclick = kartOdulAl;
    const gy = document.querySelector("#mgGeri"); if (gy) gy.onclick = geriYukle;
    const un = document.querySelector("#mgUnvan"); if (un) un.onclick = unvanModal;
    const pkb = document.querySelector("#mgPartiKimlik"); if (pkb) pkb.onclick = partiKimlikUygula;
    const adb = document.querySelector("#mgAdDegis"); if (adb) adb.onclick = adDegisModal;
    const grb = document.querySelector("#mgGorunum"); if (grb) grb.onclick = gorunumKullan;
    const gcb = document.querySelector("#mgGecmis"); if (gcb) gcb.onclick = gecmisModal;
    document.querySelectorAll("[data-yeni-bilgi]").forEach(b => b.onclick = () => yeniBilgi(P.find(p => p.urun_id === b.dataset.yeniBilgi)));
    if (yonetici) satisOzeti();
    if (typeof window.M2_MAGAZA_BAGLA === "function") { try { window.M2_MAGAZA_BAGLA(d); } catch (_) {} }
  }
  M.magazaCiz = magazaCiz;
  M.fiyatDugme = (p) => fiyatDugme(p);

  /* ---------- İmza Paketi: unvan seçimi ---------- */
  function unvanModal() {
    const d = M.durum, l = (d && d.unvanlar) || [];
    const m = modal(`<h3>Unvanını seç</h3><p class="alt">Seçtiğin unvan sohbette, oyuncu kartında ve profilinde adının yanında görünür. Dilediğin zaman değiştirebilirsin.</p>
      <div class="mg-unvan-liste">${l.map(u => `<button type="button" class="btn ${d.unvan === u ? "altin" : "ikinci"}" data-unvan="${e(u)}">${e(u)}</button>`).join("")}
      <button type="button" class="btn ikinci" data-unvan="">Unvansız kullan</button></div>`);
    m.querySelectorAll("[data-unvan]").forEach(b => b.onclick = async () => {
      m.querySelectorAll("button").forEach(x => x.disabled = true);
      try {
        M.durum = await API.rpc("magaza_unvan_sec", { p_unvan: b.dataset.unvan || null });
        await rozetleriYukle(true); modalKapat(); toast(b.dataset.unvan ? `Unvanın: ${b.dataset.unvan}` : "Unvan kaldırıldı.");
        if (document.querySelector("#mgEkran")) magazaCiz();
      } catch (err) { hata(err); m.querySelectorAll("button").forEach(x => x.disabled = false); }
    });
  }
  /* ---------- Parti Kimlik Paketi ---------- */
  async function partiKimlikUygula() {
    const b = document.querySelector("#mgPartiKimlik"); if (b) b.disabled = true;
    try {
      if (typeof onayla === "function" && !(await onayla("Parti Kimlik Paketi", "Paket genel başkanı olduğun partiye kalıcı olarak uygulanır ve başka partiye taşınamaz. Onaylıyor musun?", "Partime uygula"))) { if (b) b.disabled = false; return; }
      M.durum = await API.rpc("magaza_parti_kimlik_uygula"); await rozetleriYukle(true);
      toast("Partin kurumsal kimliğine kavuştu."); if (document.querySelector("#mgEkran")) magazaCiz();
    } catch (err) { hata(err); if (b) b.disabled = false; }
  }
  /* ---------- Ad değiştirme: kullanıcı adı ya da ad soyad (26.12.2026, Destek #3753: ekran yalnız kullanıcı adını soruyordu) ---------- */
  function adDegisModal() {
    const pr = (D.durum && D.durum.profil) || {};
    const TUR = {
      kad: { et: "Yeni kullanıcı adı", simdi: pr.kad, uz: 20, yer: "Yeni adını yaz", not: "3-20 karakter; yalnızca harf, rakam ve _ kullanılabilir.", buton: "Kullanıcı adımı değiştir" },
      soyad: { et: "Yeni ad soyad", simdi: pr.ad_soyad, uz: 40, yer: "Örn. Deniz Yıldırım", not: "Ad ve soyad olarak yaz. Gerçek siyasetçi ya da ünlü adı kullanılamaz.", buton: "Ad soyadımı değiştir" }
    };
    const m = modal(`<h3>Adını değiştir</h3>
      <p class="alt">Bir hak ile yalnız birini değiştirebilirsin. Değişiklik herkese duyurulur. Aday olduğun bir seçim sürerken ad değiştirilemez.</p>
      <div class="alan"><label for="mgAdTur" style="font-size:15px">Neyi değiştireceksin?</label><select id="mgAdTur"><option value="kad">Kullanıcı adım</option><option value="soyad">Ad soyadım</option></select></div>
      <div class="alan"><label for="mgYeniAd" id="mgAdEt" style="font-size:15px"></label>
      <input id="mgYeniAd" autocomplete="off" autocapitalize="words" spellcheck="false" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></div>
      <p class="kucuk" id="mgAdNot" style="overflow-wrap:anywhere"></p>
      <button type="button" class="btn altin" id="mgAdOnay" style="min-height:48px"></button>`);
    const b = m.querySelector("#mgAdOnay"), sec = m.querySelector("#mgAdTur"), g = m.querySelector("#mgYeniAd");
    const ciz = () => {
      const t = TUR[sec.value]; m.querySelector("#mgAdEt").textContent = t.et; g.maxLength = t.uz; g.placeholder = t.yer; g.value = "";
      m.querySelector("#mgAdNot").textContent = (t.simdi ? "Şimdiki: " + t.simdi + ". " : "") + t.not; b.textContent = t.buton;
    };
    sec.onchange = ciz; ciz();
    b.onclick = async () => {
      const y = g.value.trim().replace(/\s+/g, " "), kadMi = sec.value === "kad";
      if (kadMi && !/^[A-Za-z0-9_çğıöşüÇĞİÖŞÜ]{3,20}$/.test(y)) { toast("Ad 3-20 karakter olmalı; harf, rakam ve _ kullanılabilir.", true); return; }
      if (!kadMi && !/^\S{2,}( \S{2,})+$/.test(y)) { toast("Adını ve soyadını yaz.", true); return; }
      b.disabled = true;
      try {
        const r = kadMi ? await API.rpc("kad_degistir", { p_yeni: y }) : await API.rpc("ad_soyad_belirle", { p_ad_soyad: y });
        modalKapat(); toast(`Yeni adın: ${(r && (kadMi ? r.kad : r.ad_soyad)) || y}. Oyun yenileniyor…`);
        setTimeout(() => { try { location.reload(); } catch (_) {} }, 1200);
      } catch (err) { hata(err); b.disabled = false; }
    };
  }
  M.adDegisModal = adDegisModal;

  /* ---------- Görünüm değiştirme ve parti geçmişini temizleme (27.12.2026) ---------- */
  async function gorunumKullan() {
    if (!window.KRKE || typeof KRKE.ac !== "function") { toast("Karakter ekranı şu an kapalı. Hakkın duruyor.", true); return; }
    let o = null; try { o = await API.rpc("krk_durum"); } catch (err) { hata(err); return; }
    if (!o || !o.acik) { toast("Karakter ekranı şu an kapalı. Hakkın duruyor.", true); return; }
    KRKE.ac(o.karakter ? "yenile" : "hub"); // karakteri yoksa önce ücretsiz oluşturur, hak durur
  }
  const GECMIS_MADDE = ["Eski partilerin ve eski partilerdeki görevlerin oyuncu kartında ve özgeçmişinde görünmez.", "Şimdiki partin, görevlerin, kıdemin ve seçim sonuçların kalır.", "Genel başkanların gördüğü özgeçmişte <b>“Parti geçmişi temizlendi”</b> notu çıkar.", "Oyun yönetimi kayıtları görmeye devam eder. Parti değiştirme kuralları değişmez.", "Adayken ve seçim sürecinde kullanılamaz."];
  function gecmisModal() {
    const m = modal(`<h3>Parti geçmişini temizle</h3>
      <ul class="mg-liste">${GECMIS_MADDE.map(t => `<li>${SVG.tik}<span>${t}</span></li>`).join("")}</ul>
      <p class="kucuk">Bu işlem geri alınamaz ve bir hakkını kullanır.</p>
      <button type="button" class="btn altin" id="mgGecmisOnay" style="min-height:48px">Geçmişimi temizle</button>`);
    const b = m.querySelector("#mgGecmisOnay");
    b.onclick = async () => {
      b.disabled = true;
      try {
        await API.rpc("parti_gecmis_temizle"); modalKapat(); toast("Parti geçmişin temizlendi.");
        await durumYukle(); if (document.querySelector("#mgEkran")) magazaCiz();
      } catch (err) { hata(err); b.disabled = false; }
    };
  }

  const iz = (d) => d ? JSON.stringify([d.para, d.kart && d.kart.bitis, d.haklar, d.jetonlar, (d.paketler || []).map(p => p.alinabilir),
    d.m2 ? [d.m2.jeton, d.m2.destek, d.m2.plaka, d.m2.yillik_bitis, d.m2.parti && d.m2.parti.gm_katki, d.m2.parti && d.m2.parti.sahne, d.m2.parti && d.m2.parti.bagisci_bitis, d.m2.mazbata_sayi, d.m2.kongre] : null]) : "";
  // 12.12.2026 (Destek #2055): tek seferlik paket, ilk ödeme sunucuda işlenirken ikinci kez satın alınabiliyordu.
  const TEK_SEFER_ODENDI = new Set();
  async function satinAl(id, b) {
    const u = URUN.find(x => x.identifier === id); if (!u) return;
    const p = (M.durum.paketler || []).find(x => x.urun_id === id);
    const tekSefer = !!(p && (p.baslangic || p.tur === "paket"));
    if (tekSefer && TEK_SEFER_ODENDI.has(id)) { toast("Bu paketin ödemesi alındı, hesabına işleniyor. Tek seferlik paket ikinci kez alınamaz."); return; }
    b.disabled = true;
    const once = iz(M.durum);
    try { await ODEME.al(u); }
    catch (err) { b.disabled = false; if (!/cancel/i.test(String(err && (err.code || err.message)))) hata(err); return; }
    if (tekSefer) TEK_SEFER_ODENDI.add(id);
    toast("Ödeme alındı, hesabına işleniyor…");
    for (let i = 0; i < 20; i++) {
      await new Promise(r => setTimeout(r, 2000));
      await durumYukle();
      if (iz(M.durum) !== once) {
        await rozetleriYukle(true);
        if (document.querySelector("#mgEkran")) magazaCiz();
        if (typeof rozetGuncelle === "function") rozetGuncelle();
        toast(p && p.tur === "para" ? `Cüzdanına ${tl(p.miktar)} eklendi. Teşekkürler!` : `${p ? p.ad : "Ürün"} hesabına eklendi. Teşekkürler!`);
        if (typeof window.M2_SATIN_SONRA === "function") { try { window.M2_SATIN_SONRA(p, M.durum); } catch (_) {} }
        return;
      }
    }
    toast("Ödeme alındı; mağaza onayı biraz gecikebilir. Birkaç dakika içinde hesabında olacak.");
    if (document.querySelector("#mgEkran")) magazaCiz();
  }
  async function geriYukle() {
    const b = document.querySelector("#mgGeri"); if (b) b.disabled = true;
    try {
      await ODEME.hazirla(); await ODEME.eklenti().restorePurchases();
      toast("Satın alımların kontrol ediliyor…");
      await new Promise(r => setTimeout(r, 4000));
      await durumYukle(); await rozetleriYukle(true);
      if (document.querySelector("#mgEkran")) magazaCiz();
      toast("Satın alımların güncellendi.");
    } catch (err) { hata(err); if (b) b.disabled = false; }
  }
  async function satisOzeti() {
    const k = document.querySelector("#mgSatis"); if (!k) return;
    try {
      const s = await API.rpc("yk_satislar", { p_gun: 30 }), t = s.toplam;
      k.innerHTML = `<h2>Satış özeti · son 30 gün</h2>
        <div class="kv"><span class="k">Satış</span><span class="v">${fmt(t.adet)} adet · ${fmt(t.alici)} alıcı</span></div>
        <div class="kv"><span class="k">Brüt (mağaza fiyatı)</span><span class="v">${fmt(t.brut_try, 2)} ₺</span></div>
        <div class="kv"><span class="k">İade</span><span class="v">${fmt(t.iade)}</span></div>
        ${(s.urunler || []).map(u => `<div class="kv"><span class="k">${e(u.ad)}</span><span class="v">${fmt(u.adet)} · ${fmt(u.brut_try, 2)} ₺</span></div>`).join("")}
        <div class="kucuk" style="margin-top:6px">Brüt tutardan Apple/Google payı (%15–30) ve KDV düşülür. Ayrıntı: Kontrol Merkezi › Veri › satin_almalar.</div>`;
    } catch (err) { k.innerHTML = `<h2>Satış özeti</h2><div class="kucuk">${e(hataCevir(err.message))}</div>`; }
  }

  /* ---------- Açılış ---------- */
  const hazir = () => typeof API !== "undefined" && API && typeof D !== "undefined" && D && D.durum;
  setTimeout(() => { if (hazir()) { rozetleriYukle(); durumYukle(); } }, 2500);
  setInterval(() => { if (hazir() && !document.hidden) rozetleriYukle(); }, 5 * 60 * 1000);
})();
