/* 09.12.2026 · Milletvekili fezlekesi: suç duyurusu → fezleke → Karma Komisyon → Genel Kurul → AYM → kamu davası.
   Arka uç: sql/zz_20261209_mv_fezleke.sql. Adliye ekranına ve Meclis › Yasama sekmesine bölüm ekler. */
(function () {
  "use strict";
  if (window.SO_MV_FEZLEKE_V1) return;
  window.SO_MV_FEZLEKE_V1 = true;

  var ADIMLAR = [["hazirlik", "Hazırlık"], ["karma", "Karma"], ["genel_kurul", "Meclis"], ["aym", "AYM"], ["dava", "Dava"]];
  var YER = { havale: 0, hazirlik: 0, karma: 1, itiraz: 1, genel_kurul: 2, aym_sure: 3, aym: 3, dava: 4 };
  var SUC = { hakaret: "Hakaret", iftira: "İftira", rusvet: "Rüşvet", yolsuzluk: "Yolsuzluk", usulsuzluk: "Usulsüzlük", dolandiricilik: "Dolandırıcılık", diger: "Diğer" };
  var DUYURU = { bekliyor: "İnceleniyor", fezleke: "Fezleke düzenlendi", takipsiz: "Kovuşturmaya yer yok", suresi_doldu: "Süresi doldu" };
  var OY = { kabul: "Kabul", ret: "Ret", cekimser: "Çekimser" };

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function para(x) { return k(x).replace(/\n{2,}/g, "</p><p>").replace(/\n/g, "<br>"); }
  function kalan(x) {
    if (!x) return "";
    var ms = new Date(x) - Date.now(); if (ms <= 0) return "sonuç işleniyor";
    var s = Math.floor(ms / 36e5); return s >= 24 ? Math.floor(s / 24) + " gün " + (s % 24) + " sa kaldı" : s + " sa " + Math.floor((ms % 36e5) / 6e4) + " dk kaldı";
  }
  function hata(err) { toast(typeof hataCevir === "function" ? hataCevir(err && err.message || String(err)) : String(err && err.message || err), true); }
  function bitti(a) { return a === "ertelendi" || a === "bitti"; }
  function stil() {
    if (document.getElementById("mvfStil")) return;
    var s = document.createElement("style"); s.id = "mvfStil";
    s.textContent = ".mvf-adim{display:flex;gap:4px;margin:12px 0 6px}.mvf-adim>div{flex:1;min-width:0;text-align:center}.mvf-adim i{display:block;height:4px;border-radius:3px;background:var(--line2,#2a3350)}"
      + ".mvf-adim>div.tamam i{background:var(--ink2,#a99bff)}.mvf-adim>div.simdi i{background:var(--v5-altin,#d9b45b)}.mvf-adim span{display:block;font-size:11px;color:var(--faint,#7c849d);margin-top:5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}"
      + ".mvf-adim>div.simdi span{color:var(--txt,#fff);font-weight:650}.mvf-dosya{display:block;width:100%;text-align:left;margin-top:12px;padding:14px;overflow-wrap:anywhere;cursor:pointer;color:inherit;font:inherit}.mvf-dosya b.b{display:block;font-size:16px;line-height:1.3}"
      + ".mvf-rozet{display:inline-block;font-size:12px;font-weight:650;padding:3px 9px;border-radius:999px;background:rgba(217,180,91,.14);color:#F1D48A;margin-top:6px}.mvf-rozet.bitti{background:rgba(255,255,255,.06);color:var(--txt2,#c9cfdf)}"
      + ".mvf-metin{font-size:15px;line-height:1.6;overflow-wrap:anywhere}.mvf-metin p{margin:0 0 10px}.mvf-baslik{font-size:12.5px;font-weight:750;letter-spacing:.08em;text-transform:uppercase;color:var(--txt2,#c9cfdf);margin:16px 0 6px}"
      + ".mvf-oy{display:flex;gap:8px}.mvf-oy .btn{flex:1;min-width:0;margin:0!important;padding-left:6px;padding-right:6px}.mvf-islem{margin:14px 0 4px;display:grid;gap:8px}.mvf-islem .btn{margin:0!important}.mvf-bekle{color:var(--v5-altin2,#f1d48a);margin-top:6px;font-weight:650}"
      + "#mvfOyGer,.mvf-form textarea{font-size:16px!important}.mvf-form input,.mvf-form textarea,.mvf-form select{width:100%;box-sizing:border-box;display:block}.mvf-sayac{font-size:12.5px;color:var(--faint,#7c849d);text-align:right;margin:-6px 0 8px}.mvf-ad{font-size:13.5px;line-height:1.7;overflow-wrap:anywhere}"
      + ".mvf-usul{margin-top:10px}.mvf-usul summary{cursor:pointer;min-height:32px;font-weight:650;font-size:14px}.mvf-usul ol{margin:6px 0 0;padding-left:20px;font-size:14px;line-height:1.6}";
    document.head.appendChild(s);
  }
  function adim(f) {
    if (bitti(f.asama)) return "";
    var y = YER[f.asama];
    return '<div class="mvf-adim">' + ADIMLAR.map(function (a, j) { return '<div class="' + (j < y ? "tamam" : j === y ? "simdi" : "") + '"><i></i><span>' + a[1] + "</span></div>"; }).join("") + "</div>";
  }
  function rozet(f) { return '<span class="mvf-rozet ' + (bitti(f.asama) ? "bitti" : "") + '">' + k(f.asama_ad) + (f.asama_bit ? " · " + k(kalan(f.asama_bit)) : "") + "</span>"; }
  function ozet(f, esik) {
    if (f.asama === "havale") return "Anayasa ve Adalet komisyonları kurulunca inceleme başlar.";
    if (f.asama === "hazirlik") return "Ad çekmeyle seçilen 5 vekil inceliyor · " + Number(f.katilim || 0) + " / 5 oy";
    if (f.asama === "karma") return "Anayasa ve Adalet komisyonu üyeleri oyluyor · " + Number(f.katilim || 0) + " oy";
    if (f.asama === "itiraz") return "Komisyon kovuşturmayı erteledi. Bir vekil itiraz ederse dosya Genel Kurula gider.";
    if (f.asama === "genel_kurul") return "Açık oylama · " + Number(f.katilim || 0) + " vekil katıldı · en az " + esik + " kabul gerekli";
    if (f.asama === "aym_sure") return "İlgili vekil ya da başka bir vekil iptal için başvurabilir.";
    if (f.asama === "aym") return "Anayasa Mahkemesi iptal istemini inceliyor.";
    return f.sonuc || "";
  }
  function kart(f, esik) {
    var is = (f.oy_verebilirim && !f.oyum) || (f.savunabilirim && !f.savunma_var);
    return '<button type="button" class="kart mvf-dosya" onclick="mvFezlekeAc(' + Number(f.id) + ')"><span class="kucuk">Fezleke #' + Number(f.id) + " · " + k(SUC[f.suc] || f.suc) + '</span><b class="b">' + k(f.baslik) + "</b>"
      + '<span class="kucuk" style="display:block;margin-top:4px">Milletvekili: <b>' + k(f.hedef) + "</b>" + (f.parti ? " · " + k(f.parti) : "") + "</span>" + rozet(f) + adim(f)
      + '<span class="kucuk" style="display:block;margin-top:6px">' + k(ozet(f, esik)) + "</span>" + (is ? '<span class="kucuk mvf-bekle" style="display:block">İşlemin bekleniyor · dosyayı aç</span>' : "") + "</button>";
  }
  function duyuruKart(d) {
    return '<article class="kart" style="margin-top:12px;padding:14px;overflow-wrap:anywhere"><div class="kucuk">Suç duyurusu #' + Number(d.id) + " · " + k(SUC[d.suc] || d.suc) + "</div><b>" + k(d.hedef) + "</b>"
      + '<div class="kucuk">' + (d.benim ? "Senin başvurun" : "Başvuran: " + k(d.sikayetci)) + " · " + k(DUYURU[d.durum] || d.durum) + "</div>"
      + '<div class="mvf-metin" style="margin-top:8px"><p>' + para(d.metin) + "</p>" + (d.delil ? "<p><b>Deliller:</b> " + para(d.delil) + "</p>" : "") + (d.gerekce ? "<p><b>Karar gerekçesi:</b> " + para(d.gerekce) + "</p>" : "") + "</div>"
      + (d.islenebilir ? '<div class="mvf-islem"><button class="btn altin" onclick="mvFezlekeYaz(' + Number(d.id) + ')">Fezleke düzenle</button><button class="btn ikinci" onclick="mvDuyuruTakipsiz(' + Number(d.id) + ')">Kovuşturmaya yer yok</button></div>' : "")
      + (d.fezleke_id ? '<button class="btn ikinci" onclick="mvFezlekeAc(' + Number(d.fezleke_id) + ')">Fezleke #' + Number(d.fezleke_id) + "</button>" : "") + "</article>";
  }
  function usul(v) {
    var a = v.ayar || {};
    return '<details class="mvf-usul"><summary>Süreç nasıl işler?</summary><ol><li>Suç duyurusunu Yüksek Mahkeme üyesi inceler; fezleke düzenler ya da kovuşturmaya yer olmadığına karar verir.</li>'
      + "<li>Ad çekmeyle kurulan 5 kişilik Hazırlık Komisyonu rapor yazar (" + a.hazirlik_saat + " saat).</li><li>Anayasa ve Adalet komisyonlarından oluşan Karma Komisyon karar verir (" + a.karma_saat + " saat).</li>"
      + "<li>Komisyon ertelerse bir vekil " + a.itiraz_saat + " saat içinde itiraz edip dosyayı Genel Kurula götürebilir.</li><li>Genel Kurulda açık oylama yapılır (" + a.gk_saat + " saat). Katılanların yarısından fazlası ve en az " + v.gk_esik + " kabul gerekir. Parti grupları bu konuda karar alamaz (Anayasa m.83).</li>"
      + "<li>Karara karşı " + a.aym_basvuru_saat + " saat içinde Anayasa Mahkemesine başvurulabilir.</li><li>Dokunulmazlık yalnız o dosya için kalkar ve dava açılır. Fezlekeyi yazan üye davada hâkimlik yapamaz. Vekillik, yalnız mahkemenin kesin kararıyla düşer.</li>"
      + "<li>Dokunulmazlık kalkmazsa dosya silinmez; vekillik bitince mahkemeye gider.</li></ol></details>";
  }

  async function panel() { return API.rpc("mv_fezleke_panel"); }
  window.mvFezlekeHtml = function (v, yer) {
    stil();
    var l = v.dosyalar || [], acik = l.filter(function (f) { return !bitti(f.asama); }), son = l.filter(function (f) { return bitti(f.asama); }), d = v.duyurular || [];
    var bek = d.filter(function (x) { return x.islenebilir; }), ben = d.filter(function (x) { return x.benim; });
    var h = '<section class="kart" aria-label="Milletvekili fezlekeleri"><h3>⚖️ Milletvekili fezlekeleri</h3><p class="alt">Milletvekiline doğrudan ceza davası açılamaz. Suç iddiası fezlekeyle Meclise gelir; dokunulmazlığı Genel Kurul kaldırırsa dava açılır.</p>';
    if (yer === "adliye") h += '<div class="mvf-islem"><button class="btn altin" onclick="mvSucDuyurusu()">Suç duyurusu yap</button>' + (v.ym_uyesi ? '<button class="btn ikinci" onclick="mvFezlekeYaz()">Fezleke düzenle</button>' : "") + "</div>";
    h += usul(v);
    if (yer === "adliye" && bek.length) h += '<div class="mvf-baslik">İnceleme bekleyen suç duyuruları (' + bek.length + ")</div>" + bek.map(duyuruKart).join("");
    h += acik.length ? '<div class="mvf-baslik">Açık dosyalar</div>' + acik.map(function (f) { return kart(f, v.gk_esik); }).join("") : '<div class="bos" style="margin-top:12px">Açık milletvekili fezlekesi yok.</div>';
    if (son.length) h += '<details class="mvf-usul"><summary>Sonuçlanan ve ertelenen dosyalar (' + son.length + ")</summary>" + son.slice(0, 15).map(function (f) { return kart(f, v.gk_esik); }).join("") + "</details>";
    if (yer === "adliye" && ben.length) h += '<details class="mvf-usul"><summary>Suç duyurularım (' + ben.length + ")</summary>" + ben.slice(0, 10).map(duyuruKart).join("") + "</details>";
    return h + "</section>";
  };
  var DUY = {};
  async function bolum(yer) {
    try { var v = await panel(); (v.duyurular || []).forEach(function (d) { DUY[d.id] = d; }); return { v: v, h: window.mvFezlekeHtml(v, yer) }; }
    catch (err) { console.warn("Milletvekili fezlekeleri okunamadı", err); return null; }
  }
  if (typeof window.adliyeHtml === "function") {
    var eskiAdliye = window.adliyeHtml;
    window.adliyeHtml = async function () { var r = await Promise.all([eskiAdliye.apply(this, arguments), bolum("adliye")]); return (r[1] ? r[1].h : "") + r[0]; };
  }
  function yasamaBagla() {
    if (typeof window.meclisYasamaHtml !== "function") return false;
    if (window.meclisYasamaHtml._mvf) return true;
    var eski = window.meclisYasamaHtml;
    var yeni = async function () {
      var r = await Promise.all([eski.apply(this, arguments), bolum("meclis")]); if (!r[1]) return r[0];
      return (r[1].v.dosyalar || []).some(function (f) { return !bitti(f.asama); }) ? r[1].h + r[0] : r[0] + r[1].h;
    };
    yeni._mvf = true; yeni._ymf = true;
    window.meclisYasamaHtml = yeni; try { meclisYasamaHtml = yeni; } catch (_) {}
    return true;
  }
  /* ym_fezleke.js geç bağlanırsa (1,5 sn) onun ardından sarılır */
  if (!(window.meclisYasamaHtml && window.meclisYasamaHtml._ymf && yasamaBagla())) setTimeout(yasamaBagla, 1900);

  async function yenile() {
    try {
      if (typeof D !== "undefined" && D.sekme === "meclis" && typeof meclisEkrani === "function") return await meclisEkrani();
      if (typeof D !== "undefined" && D.sekme === "adliye" && typeof adliyeEkrani === "function") return await adliyeEkrani();
      if (typeof devletEkrani === "function") return await devletEkrani();
    } catch (_) {}
  }
  function alan(id, etiket, enAz, enCok, satir, ipucu) {
    return '<div class="alan"><label for="' + id + '">' + k(etiket) + '</label><textarea id="' + id + '" rows="' + satir + '" maxlength="' + enCok + '" placeholder="' + k(ipucu || "") + '"></textarea></div><div class="mvf-sayac" data-s="' + id + '" data-min="' + enAz + '" data-max="' + enCok + '"></div>';
  }
  function form(baslik, alt, govde, dugme, gonder) {
    stil();
    var m = modal('<div class="mvf-form"><h3 style="font-size:20px;margin:0 0 6px">' + k(baslik) + '</h3><p class="alt">' + alt + "</p>" + govde + '<button class="btn altin" id="mvfGonder">' + k(dugme) + '</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>');
    m.querySelectorAll("[data-s]").forEach(function (s) {
      var t = m.querySelector("#" + s.dataset.s), yaz = function () { var n = t.value.trim().length; s.textContent = n.toLocaleString("tr-TR") + " / " + (+s.dataset.max).toLocaleString("tr-TR") + (n < +s.dataset.min ? " · en az " + s.dataset.min : ""); };
      t.addEventListener("input", yaz); yaz(); t._sayac = yaz;
    });
    m.querySelector("#mvfGonder").onclick = async function () {
      var b = this, eksik = Array.prototype.find.call(m.querySelectorAll("[data-s]"), function (s) { return m.querySelector("#" + s.dataset.s).value.trim().length < +s.dataset.min; });
      if (eksik) { var t = m.querySelector("#" + eksik.dataset.s); t.focus(); return toast(m.querySelector('label[for="' + t.id + '"]').textContent + ": en az " + eksik.dataset.min + " karakter yaz.", true); }
      b.disabled = true;
      try { await gonder(function (id) { return m.querySelector("#" + id).value.trim(); }); modalKapat(); await yenile(); } catch (err) { b.disabled = false; hata(err); }
    };
    return m;
  }
  function sucSec(s) { return '<div class="alan"><label for="mvfSuc">Suç türü</label><select id="mvfSuc">' + Object.keys(SUC).map(function (x) { return '<option value="' + x + '"' + (x === s ? " selected" : "") + ">" + SUC[x] + "</option>"; }).join("") + "</select></div>"; }
  function hedefAlan() { return '<div class="alan"><label for="mvfHedef">Milletvekilinin kullanıcı adı</label><input id="mvfHedef" maxlength="40" autocomplete="off" autocapitalize="off"></div>'; }
  var SORUMSUZ = "Vekilin Meclis çalışmalarındaki oyu, sözü ve görüşü suç konusu yapılamaz (Anayasa m.83).";

  window.mvSucDuyurusu = function () {
    form("Suç duyurusu", "Başvurunu Yüksek Mahkeme üyeleri inceler. " + SORUMSUZ, hedefAlan() + sucSec() + alan("mvfMetin", "Ne oldu?", 50, 3000, 6, "Olayı tarih ve işlemleriyle anlat.") + alan("mvfDelil", "Deliller", 0, 3000, 3, "İşlem numarası, mesaj, tanık… (isteğe bağlı)"), "Suç duyurusunu gönder", async function (d) {
      await API.rpc("mv_suc_duyurusu", { p_hedef: d("mvfHedef"), p_suc: d("mvfSuc"), p_metin: d("mvfMetin"), p_delil: d("mvfDelil") }); toast("Suç duyurun alındı.");
    });
  };
  window.mvDuyuruTakipsiz = function (id) {
    form("Kovuşturmaya yer yok", "Gerekçen başvuran oyuncuya gönderilir.", alan("mvfGer", "Gerekçe", 20, 2000, 5), "Kararı ver", async function (d) { await API.rpc("mv_duyuru_takipsiz", { p_id: id, p_gerekce: d("mvfGer") }); toast("Karar kaydedildi."); });
  };
  window.mvFezlekeYaz = function (did) {
    var y = did && DUY[did];
    var m = form("Milletvekili fezlekesi", "Fezleke TBMM Başkanlığına gider. Yazdığın dosyanın davasında ve Anayasa Mahkemesi aşamasında oy kullanamazsın. " + SORUMSUZ,
      hedefAlan() + sucSec(y && y.suc) + '<div class="alan"><label for="mvfBas">Başlık</label><input id="mvfBas" maxlength="150" placeholder="Örn. İhale karşılığı para alma iddiası"></div>'
      + alan("mvfIsnat", "Suç isnadı ve olaylar", 100, 5000, 7) + alan("mvfDelil", "Deliller", 20, 5000, 4) + alan("mvfHuk", "Hukuki değerlendirme ve talep", 50, 5000, 5), "Fezlekeyi Meclise gönder", async function (d) {
        var r = await API.rpc("mv_fezleke_yaz", { p_hedef: d("mvfHedef"), p_suc: d("mvfSuc"), p_baslik: d("mvfBas"), p_isnat: d("mvfIsnat"), p_deliller: d("mvfDelil"), p_hukuki: d("mvfHuk"), p_duyuru: did || null });
        toast("Fezleke #" + r.id + " Meclise gönderildi.");
      });
    if (y) { var h = m.querySelector("#mvfHedef"); h.value = y.hedef; h.readOnly = true; [["#mvfIsnat", y.metin], ["#mvfDelil", y.delil]].forEach(function (x) { var t = m.querySelector(x[0]); t.value = x[1] || ""; t._sayac(); }); }
  };

  function oyListe(l, aym) {
    var g = { kabul: [], ret: [], cekimser: [], yok: [] };
    l.forEach(function (o) { g[o.oy || "yok"].push(k(o.kad) + (o.parti ? " (" + k(o.parti) + ")" : "")); });
    return ["kabul", "ret", "cekimser", "yok"].filter(function (x) { return g[x].length; }).map(function (x) {
      return '<div class="mvf-ad"><b>' + (x === "yok" ? "Oy kullanmadı" : aym ? { kabul: "İptal", ret: "İstemin reddi" }[x] : OY[x]) + " · " + g[x].length + "</b><br>" + g[x].join(", ") + "</div>";
    }).join("") + l.filter(function (o) { return o.gerekce; }).slice(0, 30).map(function (o) { return '<div class="mvf-metin" style="margin-top:8px"><b>' + k(o.kad) + ":</b> " + para(o.gerekce) + "</div>"; }).join("");
  }
  function blok(b, t) { return t ? '<div class="mvf-baslik">' + k(b) + '</div><div class="mvf-metin"><p>' + para(t) + "</p></div>" : ""; }
  window.mvFezlekeAc = async function (id) {
    var f; try { f = await API.rpc("mv_fezleke_detay", { p_id: id }); } catch (err) { return hata(err); }
    stil();
    var aym = f.asama === "aym", is = "", s = f.sayim || {}, o = f.oylar || {};
    if (f.oy_verebilirim) is += '<div class="mvf-baslik" style="margin:0">' + (aym ? "Meclis kararı iptal edilsin mi?" : "Dokunulmazlık kaldırılsın mı?") + "</div>"
      + (f.oyum ? '<p class="kucuk" style="margin:0">Oyun: <b>' + (aym ? (f.oyum === "kabul" ? "İptal" : "İstemin reddi") : OY[f.oyum]) + "</b> · süre bitene kadar değiştirebilirsin.</p>" : "") + '<p class="kucuk" style="margin:0">Oylama açıktır; oyun adınla görünür.</p>'
      + '<textarea id="mvfOyGer" rows="3" maxlength="2000" style="width:100%;box-sizing:border-box" aria-label="Oy gerekçesi" placeholder="' + (aym ? "Gerekçe (en az 20 karakter)" : "Gerekçe (isteğe bağlı)") + '"></textarea>'
      + '<div class="mvf-oy"><button class="btn altin" data-oy="kabul">' + (aym ? "İptal" : "Kabul") + '</button><button class="btn tehlike" data-oy="ret">Ret</button>' + (f.asama === "genel_kurul" ? '<button class="btn ikinci" data-oy="cekimser">Çekimser</button>' : "") + "</div>";
    if (f.itiraz_edebilirim) is += '<button class="btn altin" data-is="itiraz">' + (f.asama === "itiraz" ? "İtiraz et, Genel Kurula götür" : "Anayasa Mahkemesine başvur") + "</button>";
    if (f.savunabilirim) is += '<button class="btn ikinci" data-is="savunma">' + (f.savunma ? "Savunmayı güncelle" : "Savunma ver") + "</button>";
    var kv = function (a, b) { return '<div class="kv"><span class="k">' + a + '</span><span class="v">' + b + "</span></div>"; };
    var rap = function (x) { return x.rapor === "kaldirilsin" ? "kaldırılsın" : "ertelensin"; };
    var m = modal('<div class="kucuk">Fezleke #' + Number(f.id) + " · " + k(SUC[f.suc] || f.suc) + '</div><h3 style="font-size:20px;margin:4px 0 6px;overflow-wrap:anywhere">' + k(f.baslik) + "</h3>" + rozet(f) + adim(f)
      + '<p class="alt">' + k(ozet(f, f.gk_esik)) + "</p>" + kv("Milletvekili", k(f.hedef) + (f.parti ? " · " + k(f.parti) : "")) + kv("Düzenleyen", k(f.yazan))
      + (s.hazirlik ? kv("Hazırlık Komisyonu", s.hazirlik.kabul + " kabul · " + s.hazirlik.ret + " ret · " + rap(s.hazirlik)) : "") + (s.karma ? kv("Karma Komisyon", s.karma.kabul + " kabul · " + s.karma.ret + " ret · " + rap(s.karma)) : "")
      + (s.genel_kurul ? kv("Genel Kurul", s.genel_kurul.kabul + " kabul · " + s.genel_kurul.ret + " ret · " + s.genel_kurul.cekimser + " çekimser") : "") + (s.aym ? kv("Anayasa Mahkemesi", s.aym.kabul + " iptal · " + s.aym.ret + " ret") : "")
      + (f.dava_id ? kv("Dava", "Adliye #" + Number(f.dava_id)) : "") + (is ? '<div class="mvf-islem">' + is + "</div>" : "")
      + blok("Suç isnadı ve olaylar", f.isnat) + blok("Deliller", f.deliller) + blok("Hukuki değerlendirme", f.hukuki) + blok(f.hedef + " · savunma", f.savunma)
      + blok("Erteleme raporuna itiraz · " + (f.itiraz_eden || ""), f.itiraz_gerekce) + blok("Anayasa Mahkemesi başvurusu · " + (f.aym_eden || ""), f.aym_gerekce)
      + [["genel_kurul", "Genel Kurul oyları"], ["karma", "Karma Komisyon oyları"], ["hazirlik", "Hazırlık Komisyonu"], ["aym", "Anayasa Mahkemesi oyları"]].filter(function (x) { return o[x[0]]; }).map(function (x) { return '<details class="mvf-usul"><summary>' + x[1] + "</summary>" + oyListe(o[x[0]], x[0] === "aym") + "</details>"; }).join("")
      + '<button class="btn ikinci" style="margin-top:14px" onclick="modalKapat()">Kapat</button>');
    m.querySelectorAll("[data-oy]").forEach(function (b) {
      b.onclick = async function () {
        var g = m.querySelector("#mvfOyGer").value.trim(); if (aym && g.length < 20) return toast("En az 20 karakter gerekçe yaz.", true);
        b.disabled = true;
        try { await API.rpc("mv_fezleke_oy", { p_id: f.id, p_oy: b.dataset.oy, p_gerekce: g || null }); modalKapat(); toast("Oyun kaydedildi."); await yenile(); } catch (err) { b.disabled = false; hata(err); }
      };
    });
    m.querySelectorAll("[data-is]").forEach(function (b) {
      b.onclick = function () {
        modalKapat();
        if (b.dataset.is === "savunma") {
          var sm = form("Savunma", "Savunman dosyaya eklenir ve herkese açıktır.", alan("mvfSav", "Savunma metni", 20, 5000, 8), "Savunmayı gönder", async function (d) { await API.rpc("mv_fezleke_savunma", { p_id: f.id, p_metin: d("mvfSav") }); toast("Savunman dosyaya eklendi."); });
          if (f.savunma) { var t = sm.querySelector("#mvfSav"); t.value = f.savunma; t._sayac(); } return;
        }
        form(f.asama === "itiraz" ? "Erteleme raporuna itiraz" : "Anayasa Mahkemesine başvuru", f.asama === "itiraz" ? "İtirazınla dosya Genel Kurulda açık oylamaya sunulur." : "Meclis kararının iptalini istersin. Mahkeme reddederse dava açılır.", alan("mvfIt", "Gerekçe", 30, 3000, 6), "Başvuruyu gönder",
          async function (d) { await API.rpc("mv_fezleke_itiraz", { p_id: f.id, p_gerekce: d("mvfIt") }); toast("Başvurun alındı."); });
      };
    });
  };
})();
