/* 13.12.2026 · MİLLETVEKİLİ PARTİ GEÇİŞİ (gerçek usul). Arka uç: sql/zz_20261213_mv_parti_basvuru.sql.
   · Görevdeki milletvekili başka partiye "Katıl" deyince başvuru o partinin Genel Başkanına gider; ekranda doğru mesaj gösterilir.
   · Genel Başkan kendi partisinin sayfasında "Milletvekili katılım başvuruları" kartından kabul / ret verir.
   Eski sunucuda (parti_basvuru alanı yoksa) ekran eskisi gibi davranır. */
(function () {
  "use strict";
  if (window.SO_MV_PARTI_BASVURU_V1) return;
  window.SO_MV_PARTI_BASVURU_V1 = true;

  function k(x) { return String(x == null ? "" : x).replace(/[&<>"']/g, function (c) { return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]; }); }
  function zaman(x) { try { return new Date(x).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul", day: "numeric", month: "long", hour: "2-digit", minute: "2-digit" }); } catch (_) { return ""; } }
  function hata(err) { var m = String(err && err.message || err); return typeof hataCevir === "function" ? hataCevir(m) : m; }
  function mvMiyim() { var p = typeof D !== "undefined" && D && D.durum && D.durum.profil; return !!(p && (p.makamlar || []).some(function (m) { return m && m.tur === "mv"; })); }

  /* ---------- Katıl düğmesi: vekil için başvuru mesajı ---------- */
  var eskiKatil = window.partiyeKatil;
  if (typeof eskiKatil === "function") {
    window.partiyeKatil = async function (id) {
      if (!mvMiyim()) return eskiKatil.apply(this, arguments);
      var ben = D.durum.profil || {};
      var not = ben.parti ? "Kabul edilene kadar " + k(ben.parti.kisa) + " üyesi olarak kalırsın. Kabul edilirse eski partinden ayrılır, yeni partiye geçersin. " : "";
      if (!(await onayla("Partiye katılma başvurusu", "Milletvekilisin. Gerçek hayattaki gibi başka bir partiye geçişin o partinin Genel Başkanının kabulüne bağlı. " + not + "Genel Başkan 48 saat içinde karar vermezse başvurun kabul edilmiş sayılır. Milletvekilliğin her durumda sürer.", "Başvur"))) return;
      try {
        var r = await API.rpc("partiye_katil", { p_parti: id });
        var b = r && r.parti_basvuru;
        if (b) toast(b.yeni ? b.parti + " Genel Başkanına başvurun iletildi. Karar " + zaman(b.son) + " tarihine kadar verilmezse kabul edilmiş sayılır." : "Bu partiye zaten başvurdun; Genel Başkanın kararı bekleniyor.");
        else toast("Partiye katıldın.");
        try { await durumYenile(); } catch (_) {}
        yenidenCiz();
      } catch (err) { toast(hata(err), true); }
    };
  }

  /* ---------- Genel Başkanın kartı ---------- */
  var DURUM = { bekliyor: "Karar bekliyor", kabul: "Kabul edildi", ret: "Reddedildi", iptal: "Düştü", otomatik: "Süre dolunca kabul edildi" };
  function kartHtml(v) {
    var l = (v && v.liste) || [];
    if (!l.length) return "";
    var bek = l.filter(function (x) { return x.durum === "bekliyor"; }).length;
    return '<div class="kart" id="mvBasvuruKart"><h3>Milletvekili katılım başvuruları' + (bek ? " (" + bek + ")" : "") + '</h3>'
      + '<p class="alt">Başka partiden ya da bağımsız milletvekilleri partine katılmak istiyor. Kabul edersen partine geçer; reddedersen sebep göstermen gerekmez. 48 saat içinde karar vermezsen başvuru kabul edilmiş sayılır.</p>'
      + l.map(function (x) {
        var bekliyor = x.durum === "bekliyor";
        return '<div class="liste-satir" style="flex-wrap:wrap;gap:8px"><div class="orta" style="min-width:0;flex:1 1 180px"><b>' + k(x.kad) + "</b>"
          + '<div class="kucuk">' + k(x.il ? x.il + " milletvekili" : "Milletvekili") + " · " + k(x.eski ? "şu an " + x.eski : "bağımsız") + "</div>"
          + '<div class="kucuk">' + (bekliyor ? "Son karar: " + k(zaman(x.son)) : k(DURUM[x.durum] || x.durum) + (x.karar_at ? " · " + k(zaman(x.karar_at)) : "")) + "</div></div>"
          + (bekliyor ? '<div style="display:flex;gap:8px;flex:1 1 100%"><button class="btn altin" style="flex:1;min-height:44px" onclick="mvBasvuruKarar(' + Number(x.id) + ',true)">Kabul et</button>'
            + '<button class="btn ikinci" style="flex:1;min-height:44px" onclick="mvBasvuruKarar(' + Number(x.id) + ',false)">Reddet</button></div>' : "")
          + "</div>";
      }).join("") + "</div>";
  }
  async function kartiKoy(pid) {
    var ben = typeof D !== "undefined" && D && D.durum && D.durum.profil;
    if (!ben || !ben.gb || !ben.parti || Number(ben.parti.id) !== Number(pid)) return;
    var v; try { v = await API.rpc("mv_parti_basvurulari"); } catch (_) { return; }
    if (!v || !v.gb || Number(v.parti_id) !== Number(pid)) return;
    var ic = document.getElementById("icerik"); if (!ic) return;
    var eski = document.getElementById("mvBasvuruKart"); if (eski) eski.remove();
    var h = kartHtml(v); if (!h) return;
    var ilk = ic.querySelector(".kart"); var d = document.createElement("div"); d.innerHTML = h; var el = d.firstChild;
    if (ilk && ilk.nextSibling) ilk.parentNode.insertBefore(el, ilk.nextSibling); else ic.appendChild(el);
  }
  // Parti sayfası başka modüllerce sonradan da sarıldığı için partiDetay'ı sarmak yerine ekranı izler:
  // parti sayfası çizilince (bağış düğmesi: aliciBagisModal('parti',ID…)) ve sayfa Genel Başkanın kendi partisiyse kart eklenir.
  var bekle = 0;
  function bak() {
    bekle = 0;
    var ben = typeof D !== "undefined" && D && D.durum && D.durum.profil; if (!ben || !ben.gb || !ben.parti) return;
    var b = document.querySelector('#icerik [onclick^="aliciBagisModal(\'parti\',"]'); if (!b || b.getAttribute("data-mvb")) return;
    var m = /aliciBagisModal\('parti',(\d+)/.exec(b.getAttribute("onclick") || ""); if (!m) return;
    b.setAttribute("data-mvb", "1");
    if (Number(m[1]) === Number(ben.parti.id)) kartiKoy(Number(m[1])).catch(function () {});
  }
  function izle() {
    try { new MutationObserver(function () { if (!bekle) bekle = setTimeout(bak, 400); }).observe(document.body, { childList: true, subtree: true }); } catch (_) {}
  }
  if (document.body) izle(); else document.addEventListener("DOMContentLoaded", izle);

  window.mvBasvuruKarar = async function (id, kabul) {
    if (!(await onayla(kabul ? "Başvuruyu kabul et" : "Başvuruyu reddet", kabul ? "Milletvekili partine geçecek ve eski partisinden ayrılacak." : "Milletvekili şu anki partisinde kalacak. Aynı başvuruyu 24 saat yeniden yapamaz.", kabul ? "Kabul et" : "Reddet", !kabul))) return;
    try {
      await API.rpc("mv_parti_basvuru_karar", { p_id: id, p_kabul: !!kabul });
      toast(kabul ? "Başvuru kabul edildi. Milletvekili partine katıldı." : "Başvuru reddedildi.");
      var pid = D.durum && D.durum.profil && D.durum.profil.parti && D.durum.profil.parti.id;
      if (pid) await kartiKoy(pid);
    } catch (err) { toast(hata(err), true); }
  };
})();
