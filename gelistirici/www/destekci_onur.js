/* =====================================================================
   09.12.2026 · Destekçiler Onur Listesi
   Oyunu mağazadan destekleyenlerin kalıcı listesi: bu ayın Destekçiler Duvarı, Kurucu Destekçiler,
   tüm zamanların duvar destekçileri (en yüksek kademe ve kaç ay), Destekçi Rozeti sahipleri.
   Gerçek para tutarı hiçbir yerde gösterilmez. Oyun avantajı vermez; yalnız teşekkürdür.
   Kural: oyuncuya giden hiçbir metinde oyunun web adresi yer almaz.
   ===================================================================== */
(function () {
  if (window.SO_DESTEKCI_ONUR_V1) return; window.SO_DESTEKCI_ONUR_V1 = true;
  var SERIF = '"Iowan Old Style","Palatino Linotype","Book Antiqua",Palatino,Georgia,"Noto Serif",serif';
  function k(v) { return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function ayAd(a) {
    var m = /^(\d{4})-(\d{2})$/.exec(a || ""); if (!m) return "";
    return ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"][+m[2] - 1] + " " + m[1];
  }
  function tarih(z) { try { return new Date(z).toLocaleDateString("tr-TR", { day: "numeric", month: "long", year: "numeric", timeZone: "Europe/Istanbul" }); } catch (_) { return ""; } }
  var KADEME = { 3: ["Altın", "#f2d68a", "#7a5a12"], 2: ["Gümüş", "#e3e7ee", "#59606e"], 1: ["Bronz", "#e7b48a", "#7a4520"] };
  var TAC = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"><path d="M3 8l4.5 4L12 5l4.5 7L21 8l-2 11H5z"/><path d="M5 19h14"/></svg>';
  var DEFNE = '<svg viewBox="0 0 64 40" fill="none" stroke="currentColor" stroke-width="1.5"><path d="M32 36C20 34 10 26 8 12M32 36c12-2 22-10 24-24" stroke-linecap="round"/>'
    + '<g fill="currentColor" stroke="none"><ellipse cx="10" cy="15" rx="2" ry="4" transform="rotate(-25 10 15)"/><ellipse cx="13" cy="22" rx="2" ry="4" transform="rotate(-45 13 22)"/><ellipse cx="19" cy="28" rx="2" ry="4" transform="rotate(-62 19 28)"/>'
    + '<ellipse cx="54" cy="15" rx="2" ry="4" transform="rotate(25 54 15)"/><ellipse cx="51" cy="22" rx="2" ry="4" transform="rotate(45 51 22)"/><ellipse cx="45" cy="28" rx="2" ry="4" transform="rotate(62 45 28)"/></g></svg>';

  function stil() {
    if (document.getElementById("doStil")) return;
    var s = document.createElement("style"); s.id = "doStil";
    s.textContent = ""
      + ".do{color:#EFE9DA;--altin:#e3c789}.do *{box-sizing:border-box}.do .serif{font-family:" + SERIF + "}"
      + ".do-bas{position:relative;text-align:center;border-radius:22px;padding:22px 16px 18px;overflow:hidden;background:radial-gradient(120% 90% at 50% 0%,#3a2c12 0%,#1a1408 60%,#0d0a05 100%);border:1px solid #e3c78966;box-shadow:0 18px 40px rgba(0,0,0,.45)}"
      + ".do-bas:before{content:'';position:absolute;inset:8px;border:1px solid #e3c78933;border-radius:16px;pointer-events:none}"
      + ".do-bas .tac{display:block;width:46px;height:46px;margin:0 auto;color:var(--altin);filter:drop-shadow(0 0 12px rgba(227,199,137,.45))}"
      + ".do-bas small{display:block;font-size:11px;letter-spacing:3px;font-weight:800;color:var(--altin);margin-top:8px}"
      + ".do-bas h1{margin:6px 0 6px;font-size:28px;line-height:1.15;color:#fbf3df}.do-bas p{margin:0 auto;max-width:440px;font-size:14px;line-height:1.55;color:#d8ceb6}"
      + ".do-bas .defne{display:block;width:120px;height:40px;margin:12px auto 0;color:var(--altin);opacity:.85}"
      + ".do-sayilar{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin:20px 0 0}.do-sayilar div{border-radius:12px;padding:10px 6px;text-align:center;background:#00000040;border:1px solid #e3c78933}"
      + ".do-sayilar b{display:block;font-size:22px;color:#fbe9b8}.do-sayilar span{display:block;font-size:11.5px;color:#c9bfa8;margin-top:2px;line-height:1.3}"
      + ".do-bolum{margin:18px 0 0;border-radius:18px;padding:16px 14px;background:linear-gradient(180deg,#1a2038,#10152a);border:1px solid #ffffff14}"
      + ".do-bolum h2{margin:0 0 4px;font-size:20px;color:#fbf3df;display:flex;align-items:center;gap:8px}.do-bolum h2 i{flex:none;width:6px;height:22px;border-radius:3px;background:linear-gradient(180deg,#f3dfaa,#b8954f)}"
      + ".do-bolum>p{margin:0 0 10px;font-size:13px;color:#b9b09b;line-height:1.5}"
      + ".do-plaka{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}"
      + ".do-pl{all:unset;box-sizing:border-box;cursor:pointer;display:block;border-radius:6px;padding:9px 10px;min-height:56px;text-align:center;background:linear-gradient(180deg,#e9d39e,#c4a25e);color:#2a1d07;border:1px solid #8d6c2f;box-shadow:inset 0 1px 0 #fff8,0 4px 10px rgba(0,0,0,.35)}"
      + ".do-pl small{display:block;font-size:9.5px;letter-spacing:1.5px;font-weight:800;opacity:.75}.do-pl b{display:block;font-size:14.5px;line-height:1.25;margin-top:2px;overflow-wrap:anywhere}"
      + ".do-pl.gumus{background:linear-gradient(180deg,#eef0f4,#b8bec9);border-color:#6d7380;color:#1b1e25}"
      + ".do-satir{all:unset;box-sizing:border-box;cursor:pointer;display:flex;align-items:center;gap:10px;width:100%;padding:10px 4px;min-height:52px;border-bottom:1px solid #ffffff12}.do-satir:last-child{border-bottom:0}"
      + ".do-satir .sira{flex:none;width:30px;height:30px;border-radius:50%;display:grid;place-items:center;font-size:13px;font-weight:800;color:#2a1d07;background:var(--kb,#e3c789)}"
      + ".do-satir .orta{flex:1;min-width:0}.do-satir b{display:block;font-size:15px;overflow-wrap:anywhere;color:#f3ead4}.do-satir small{display:block;font-size:12px;color:#a99f88;margin-top:1px}"
      + ".do-cip{flex:none;font-size:11.5px;font-weight:800;padding:4px 9px;border-radius:9px;color:var(--kc);background:var(--kb)}"
      + ".do-parti{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:5px;vertical-align:1px}"
      + ".do-bos{border-radius:14px;padding:16px 12px;text-align:center;border:1px dashed #e3c78966;background:#e3c7890d}"
      + ".do-bos b{display:block;font-size:16px;color:#fbf3df}.do-bos span{display:block;font-size:13px;color:#c9bfa8;margin-top:4px;line-height:1.5}"
      + ".do-kademeler{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;margin-top:12px}.do-kademeler div{border-radius:10px;padding:8px 4px;text-align:center;font-size:12px;font-weight:800;color:var(--kc);background:var(--kb)}"
      + ".do-btn{display:flex;align-items:center;justify-content:center;width:100%;min-height:50px;margin-top:12px;border:0;border-radius:14px;background:linear-gradient(180deg,#f3dfaa,#c9a85f);color:#2a1d07;font-weight:800;font-size:15px;cursor:pointer;box-shadow:0 8px 20px rgba(0,0,0,.35),inset 0 1px 0 #fff8}"
      + ".do-dip{text-align:center;font-size:12px;color:#8c8572;margin:16px 0 6px;line-height:1.6}"
      + "@media(max-width:350px){.do-bas h1{font-size:24px}.do-plaka{gap:6px}.do-pl b{font-size:13.5px}.do-sayilar b{font-size:19px}}";
    document.head.appendChild(s);
  }
  function kartAc(kad) { return kad ? ' onclick="oyuncuKart(decodeURIComponent(\'' + encodeURIComponent(kad).replace(/'/g, "%27") + '\'))"' : ""; }
  function partiNokta(p) { return p ? '<span class="do-parti" style="background:' + k(p.renk || "#8a94b0") + '"></span>' + k(p.kisa) : "Bağımsız"; }
  function cip(kd) { var x = KADEME[kd] || KADEME[1]; return '<span class="do-cip" style="--kb:' + x[1] + ";--kc:" + x[2] + '">' + x[0] + "</span>"; }
  function magazaBtn(metin) { return typeof window.magazaEkrani === "function" ? '<button type="button" class="do-btn" onclick="ekranAc(magazaEkrani)">' + metin + "</button>" : ""; }

  function ciz(kap, d) {
    var bu = d.bu_ay || [], ku = d.kurucular || [], dv = d.duvar || [], de = d.destekciler || [];
    var tekil = {}; ku.concat(dv, de).forEach(function (x) { tekil[x.kad] = 1; });
    var h = '<div class="do">';
    h += '<div class="do-bas"><span class="tac">' + TAC + '</span><small>ONUR LİSTESİ</small><h1 class="serif">Oyunu Ayakta Tutanlar</h1>'
      + "<p>Bu ülkenin sunucuları, yeni özellikleri ve her güncellemesi onların desteğiyle var. Adları burada kalıcı olarak anılır.</p>"
      + '<span class="defne">' + DEFNE + "</span>"
      + '<div class="do-sayilar"><div><b class="serif">' + ku.length + "</b><span>kurucu destekçi</span></div><div><b class=\"serif\">" + dv.length + "</b><span>duvara giren</span></div><div><b class=\"serif\">" + Object.keys(tekil).length + "</b><span>toplam destekçi</span></div></div></div>";

    // Bu ayın duvarı
    h += '<section class="do-bolum"><h2 class="serif"><i></i>' + k(d.ay_ad || "Bu ay") + " Duvarı</h2><p>Bu ay Destekçiler Duvarı'na girenler; Gündem ekranında ve sohbette adlarının yanında anılırlar.</p>";
    if (bu.length) {
      h += bu.map(function (x, i) {
        var kd = KADEME[x.kademe] || KADEME[1];
        return '<button type="button" class="do-satir"' + kartAc(x.kad) + '><span class="sira" style="--kb:' + kd[1] + '">' + (i + 1) + '</span><span class="orta"><b>' + k(x.ad) + "</b></span>" + cip(x.kademe) + "</button>";
      }).join("");
    } else {
      h += '<div class="do-bos"><b class="serif">Duvar bu ay henüz boş</b><span>Bu ayın ilk destekçisinin adı duvarın en üstüne yazılır ve ay boyunca Gündem ekranında görünür.</span></div>'
        + '<div class="do-kademeler"><div style="--kb:' + KADEME[1][1] + ";--kc:" + KADEME[1][2] + '">Bronz</div><div style="--kb:' + KADEME[2][1] + ";--kc:" + KADEME[2][2] + '">Gümüş</div><div style="--kb:' + KADEME[3][1] + ";--kc:" + KADEME[3][2] + '">Altın</div></div>';
    }
    h += magazaBtn("Destekçiler Duvarı'na katıl") + "</section>";

    // Kurucu destekçiler
    h += '<section class="do-bolum"><h2 class="serif"><i></i>Kurucu Destekçiler</h2><p>Oyunun ilk günlerinde Kurucu Destekçi Paketi ile yanında duranlar. Katılım sırasıyla.</p>';
    h += ku.length ? '<div class="do-plaka">' + ku.map(function (x, i) {
      return '<button type="button" class="do-pl serif"' + kartAc(x.kad) + "><small>KURUCU NO " + String(i + 1).padStart(3, "0") + "</small><b>" + k(x.ad) + "</b></button>";
    }).join("") + "</div>" : '<div class="do-bos"><b class="serif">Henüz kurucu destekçi yok</b></div>';
    h += "</section>";

    // Tüm zamanların duvarı
    if (dv.length) {
      h += '<section class="do-bolum"><h2 class="serif"><i></i>Tüm Zamanların Duvarı</h2><p>Destekçiler Duvarı\'na en az bir kez girenler; ulaştıkları en yüksek kademe ve duvarda kaldıkları ay sayısıyla.</p>'
        + dv.map(function (x, i) {
          var kd = KADEME[x.kademe] || KADEME[1];
          return '<button type="button" class="do-satir"' + kartAc(x.kad) + '><span class="sira" style="--kb:' + kd[1] + '">' + (i + 1) + '</span><span class="orta"><b>' + k(x.ad) + "</b><small>" + partiNokta(x.parti) + " · " + (x.ay_sayi || 1) + " ay · ilk " + k(ayAd(x.ilk)) + "</small></span>" + cip(x.kademe) + "</button>";
        }).join("") + "</section>";
    }

    // Destekçi rozeti
    if (de.length) {
      h += '<section class="do-bolum"><h2 class="serif"><i></i>Destekçi Rozeti Sahipleri</h2><p>Adının yanında kalıcı altın destekçi yıldızı taşıyanlar.</p><div class="do-plaka">'
        + de.map(function (x) { return '<button type="button" class="do-pl gumus serif"' + kartAc(x.kad) + "><small>" + k(tarih(x.zaman)).toLocaleUpperCase("tr-TR") + "</small><b>" + k(x.ad) + "</b></button>"; }).join("") + "</div></section>";
    }

    h += '<div class="do-dip serif">Destek, oyunda hiçbir avantaj vermez: oy, makam, para ya da seçim gücü sağlamaz. Yalnızca teşekkürdür.<br>Kapatılan hesaplar listede yer almaz.</div></div>';
    kap.innerHTML = h;
  }

  window.destekciOnurEkrani = function () {
    stil();
    iskelet("Destekçiler Onur Listesi", '<div id="doKap"><div class="yukleniyor">Yükleniyor…</div></div>', { geri: true });
    var kap = document.getElementById("doKap");
    API.rpc("destekci_onur", {}).then(function (d) { if (kap.isConnected) ciz(kap, d || {}); }, function (e) {
      kap.innerHTML = '<div class="bos">' + k(typeof hataCevir === "function" ? hataCevir(e.message) : e.message) + "</div>";
    });
  };
  window.destekciOnurAc = function () { ekranAc(window.destekciOnurEkrani); };
})();
