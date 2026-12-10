/* =====================================================================
   İŞÇİ SENDİKALARI (29.11.2026 · sunucu: sql/zz_20261129_isci_sendikalari.sql)
   - İşçi Sendikaları ekranı (isciSendikaEkrani): sendikalar, sendikam, masam (işveren / arabulucu / hükümet), eylemler.
   - Sendika ekranı (isciSendikaDetay): üyeler, aylık başkanlık seçimi, toplu iş sözleşmeleri (TİS), grev oylaması,
     eylemler (miting / sokak / iş bırakma), hükümetle uzlaşma, kasa; başkan masası.
   - İş Hayatı ekranına sendika kartı eklenir.
   Yetki ve bütün kurallar sunucuda doğrulanır; bu dosya yalnız gösterir. Eski sunucuda (RPC yoksa) hata kartı görünür.
   ===================================================================== */
(function () {
  "use strict";
  if (window.ISCI_SENDIKA_YUKLENDI) return;
  window.ISCI_SENDIKA_YUKLENDI = true;

  const esc = (s) => String(s == null ? "" : s).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const tl = (n) => Math.round(Number(n) || 0).toLocaleString("tr-TR") + " ₺";
  const yz = (n) => "%" + String(Math.round((Number(n) || 0) * 10) / 10).replace(".", ",");
  const rpc = (ad, arg) => API.rpc(ad, arg || {});
  const hataYaz = (err) => (typeof hataCevir === "function" ? hataCevir((err && err.message) || String(err)) : ((err && err.message) || String(err)));
  const uyar = (err) => { if (typeof toast === "function") toast(hataYaz(err), true); };
  const zaman = (t) => { if (!t) return "—"; try { return typeof tarihSaat === "function" ? tarihSaat(t) : new Date(t).toLocaleString("tr-TR", { timeZone: "Europe/Istanbul" }); } catch (_) { return ""; } };
  const kalan = (t) => {
    const ms = new Date(t).getTime() - Date.now(); if (!(ms > 0)) return "süre doldu";
    const s = Math.floor(ms / 3600000), d = Math.floor((ms % 3600000) / 60000);
    return s >= 24 ? Math.floor(s / 24) + " gün " + (s % 24) + " sa" : s + " sa " + d + " dk";
  };
  const iller = () => (typeof VERI === "object" && Array.isArray(VERI.iller) ? VERI.iller.slice().sort((a, b) => a.ad.localeCompare(b.ad, "tr")) : []);
  const DURUM = { muzakere: ["sari", "Müzakere"], arabulucu: ["sari", "Arabulucuda"], grev_hakki: ["kirmizi", "Grev kararı bekleniyor"],
    grev_oylama: ["kirmizi", "Grev oylaması"], grev: ["kirmizi", "GREV"], imzali: ["", "İmzalandı"], dustu: ["gri", "Düştü"], geri: ["gri", "Geri çekildi"] };
  const EYLEM = { miting: "📣 Miting", sokak: "🚩 Sokak eylemi", is_birakma: "✋ İş bırakma" };
  const UZ_TUR = { asgari_ucret: "Asgari ücret", issizlik: "İşsizlik", vergi: "Vergi", genel: "Genel talep" };
  const UZ_DURUM = { talep: "Hükümetin yanıtı bekleniyor", teklif: "Hükümet teklif verdi", imzali: "İmzalandı · takipte", reddedildi: "Reddedildi",
    cevapsiz: "Yanıtsız kaldı", tutuldu: "Taahhüt tutuldu ✅", tutulmadi: "Taahhüt tutulmadı ❌", kapandi: "Kapandı" };

  const stil = document.createElement("style");
  stil.textContent = `
  .isn-kapak{background:linear-gradient(135deg,rgba(198,58,58,.22),rgba(120,30,30,.08));border:1px solid rgba(235,87,87,.28)}
  .isn-kapak h2{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
  .isn-sayilar{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin-top:12px}
  .isn-sayilar span{background:rgba(0,0,0,.18);border-radius:10px;padding:9px 8px;min-width:0}
  .isn-sayilar small{display:block;font-size:12px;opacity:.75}
  .isn-sayilar b{display:block;font-size:17px;margin-top:3px;overflow-wrap:anywhere}
  .isn-sekme{display:flex;gap:6px;overflow-x:auto;margin:4px 0 10px;padding-bottom:2px}
  .isn-sekme button{flex:0 0 auto;min-height:44px;padding:8px 14px;border-radius:999px;background:var(--panel2,rgba(255,255,255,.06));color:var(--txt);font-weight:700;font-size:14px;border:1.5px solid transparent}
  .isn-sekme button.aktif{border-color:#EB5757;color:#FF9C9C}
  .isn-satir{display:flex;align-items:center;gap:10px;padding:12px 0;border-top:1px solid rgba(255,255,255,.08)}
  .isn-satir:first-of-type{border-top:0}
  .isn-satir .isn-orta{flex:1;min-width:0}
  .isn-satir .isn-orta b{display:block;overflow-wrap:anywhere}
  .isn-satir .isn-orta span{display:block;font-size:14px;opacity:.8;line-height:1.45;overflow-wrap:anywhere}
  .isn-satir .btn{width:auto;min-height:44px;padding:8px 14px;flex:0 0 auto;margin:0}
  .isn-etk{display:inline-block;font-size:12px;font-weight:800;padding:2px 8px;border-radius:99px;background:rgba(63,178,127,.18);color:#6FD3A4;vertical-align:1px}
  .isn-etk.sari{background:rgba(242,201,76,.18);color:#F2C94C}
  .isn-etk.kirmizi{background:rgba(235,87,87,.2);color:#FF8A8A}
  .isn-etk.gri{background:rgba(255,255,255,.1);color:var(--mut,#aaa)}
  .isn-not{font-size:14px;line-height:1.5;opacity:.85;margin:8px 0 0}
  .isn-form label{display:block;font-size:15px;margin:12px 0 4px}
  .isn-form input,.isn-form select,.isn-form textarea{width:100%;min-width:0;box-sizing:border-box;font-size:16px;color-scheme:dark}
  .isn-form textarea{min-height:76px;resize:vertical}
  .isn-form .isn-onay{display:flex;align-items:center;gap:10px;margin-top:12px;font-size:15px}
  .isn-form .isn-onay input{width:22px;height:22px;flex:none}
  .isn-dugmeler{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}
  .isn-dugmeler .btn{flex:1 1 150px;min-height:48px;margin:0}
  .isn-adim{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0 2px}
  .isn-adim i{font-style:normal;font-size:12px;padding:3px 8px;border-radius:99px;background:rgba(255,255,255,.07);opacity:.6}
  .isn-adim i.on{opacity:1;background:rgba(235,87,87,.25);color:#FFB3B3;font-weight:800}
  .isn-tis{padding:12px 0;border-top:1px solid rgba(255,255,255,.08)}
  .isn-tis:first-of-type{border-top:0}
  `;
  document.head.appendChild(stil);

  /* ---------------- ortak parçalar ---------------- */
  function etiket(d) { const x = DURUM[d] || ["gri", d]; return `<span class="isn-etk ${x[0]}">${esc(x[1])}</span>`; }
  function adimlar(d) {
    const sira = ["muzakere", "arabulucu", "grev_hakki", "grev_oylama", "grev", "imzali"], ad = ["Müzakere", "Arabulucu", "Grev kararı", "Grev oylaması", "Grev", "İmza"];
    const i = sira.indexOf(d);
    return `<div class="isn-adim">${ad.map((a, k) => `<i class="${k === i ? "on" : ""}">${a}</i>`).join("")}</div>`;
  }
  function kosul(z, g) { return z == null ? "—" : yz(z) + " zam" + (g ? " + iş güvencesi" : ""); }

  function tisHtml(x, ctx) {
    const acik = ["muzakere", "arabulucu", "grev_hakki", "grev_oylama", "grev"].includes(x.durum);
    let h = `<div class="isn-tis"><b>${esc(ctx === "sendika" ? x.muhatap_ad : x.sendika + " → " + x.muhatap_ad)}</b> ${etiket(x.durum)}${x.ertelendi ? ' <span class="isn-etk gri">Ertelendi</span>' : ""}`;
    if (acik) h += adimlar(x.durum);
    h += `<div class="kv"><span>Sendikanın talebi</span><b>${kosul(x.talep_zam, x.talep_guvence)}</b></div>`;
    if (x.talep_metin) h += `<p class="isn-not">“${esc(x.talep_metin)}”</p>`;
    if (x.karsi_zam != null) h += `<div class="kv"><span>İşverenin karşı teklifi</span><b>${kosul(x.karsi_zam, x.karsi_guvence)}</b></div>`;
    if (x.oneri_zam != null) h += `<div class="kv"><span>Arabulucu önerisi${x.arabulucu ? " (" + esc(x.arabulucu) + ")" : ""}</span><b>${kosul(x.oneri_zam, x.oneri_guvence)}</b></div>` +
      (x.durum === "arabulucu" ? `<p class="isn-not">Kabul: sendika ${x.oneri_sendika ? "✅" : "⏳"} · işveren ${x.oneri_isveren ? "✅" : "⏳"}</p>` : "");
    if (x.grev_oy) h += `<div class="kv"><span>Grev oylaması</span><b>Evet ${x.grev_oy.evet} · Hayır ${x.grev_oy.hayir}</b></div>`;
    if (x.durum === "grev") h += `<div class="kv"><span>Grevin en geç bitişi</span><b>${zaman(x.grev_son)}</b></div>`;
    if (acik && x.durum !== "grev") h += `<div class="kv"><span>Bu aşamanın süresi</span><b>${kalan(x.son_tarih)}</b></div>`;
    if (x.durum === "imzali") h += `<div class="kv"><span>Uygulanan</span><b>${kosul(x.uygulanan_zam, x.uygulanan_guvence)} · ${x.kapsam_sayi || 0} kişi</b></div><div class="kv"><span>Geçerlilik</span><b>${zaman(x.bitis)}</b></div>`;
    else if (acik) h += `<div class="kv"><span>Kapsamdaki çalışan üye</span><b>${x.kapsam}</b></div>`;
    if (x.neden && !acik) h += `<p class="isn-not">${esc(x.neden)}</p>`;
    const d = [];
    if (acik && x.ben_baskan) {
      if (x.durum === "muzakere" && x.karsi_zam != null) d.push(["karsi_kabul", "Karşı teklifi kabul et", "altin"], ["karsi_ret", "Reddet → arabulucu", "ikinci"]);
      if (["arabulucu", "grev_hakki", "grev_oylama", "grev"].includes(x.durum) && x.oneri_zam != null && !(x.durum === "arabulucu" && x.oneri_sendika)) d.push(["oneri_kabul", "Arabulucu önerisini kabul et", "altin"]);
      if (x.durum === "grev_hakki") d.push(["grev_oylama", "✊ Grev oylaması aç", "altin"]);
      if (x.durum === "grev") d.push(["grev_bitir", "Grevi bitir (Yüksek Hakem Kurulu)", "ikinci"]);
      if (["muzakere", "arabulucu", "grev_hakki"].includes(x.durum)) d.push(["geri", "Talebi geri çek", "ikinci"]);
    }
    let dh = d.map(b => `<button type="button" class="btn ${b[2]}" data-tis-sendika="${x.id}" data-karar="${b[0]}">${b[1]}</button>`).join("");
    if (acik && x.ben_muhatap) {
      dh += `<button type="button" class="btn altin" data-tis-isveren="${x.id}" data-karar="kabul">Talebi kabul et</button>`;
      if (x.durum === "muzakere" && x.karsi_zam == null) dh += `<button type="button" class="btn ikinci" data-tis-karsi="${x.id}">Karşı teklif ver</button>`;
      if (x.durum === "muzakere") dh += `<button type="button" class="btn ikinci" data-tis-isveren="${x.id}" data-karar="ret">Reddet → arabulucu</button>`;
      if (x.oneri_zam != null && x.durum !== "muzakere" && !(x.durum === "arabulucu" && x.oneri_isveren)) dh += `<button type="button" class="btn ikinci" data-tis-isveren="${x.id}" data-karar="oneri_kabul">Arabulucu önerisini kabul et</button>`;
    }
    if (x.durum === "arabulucu" && x.ben_arabulucu) dh += `<button type="button" class="btn ikinci" data-tis-arabulucu="${x.id}">Arabulucu önerisi yaz</button>`;
    if (x.durum === "grev_oylama" && x.grev_oy && x.grev_oy.hakkim && x.grev_oy.benim == null)
      dh += `<button type="button" class="btn altin" data-grev-oy="${x.id}" data-oy="1">Greve evet</button><button type="button" class="btn ikinci" data-grev-oy="${x.id}" data-oy="0">Greve hayır</button>`;
    if (x.durum === "grev" && x.ben_cb) dh += `<button type="button" class="btn ikinci" data-grev-ertele="${x.id}">Grevi ertele (Cumhurbaşkanı)</button>`;
    if (dh) h += `<div class="isn-dugmeler">${dh}</div>`;
    return h + `</div>`;
  }

  function eylemHtml(e, hukumetRol) {
    const aktif = e.durum === "aktif";
    let h = `<div class="isn-satir"><div class="isn-orta"><b>${EYLEM[e.tur] || esc(e.tur)} · ${esc(e.baslik)}</b>
      <span>${esc(e.sendika)} · ${esc(e.il || "")} · ${e.katilimci} katılımcı · ${aktif ? "bitiş " + kalan(e.bit) : ({ bitti: "sona erdi", dagitildi: "dağıtıldı", uzlasildi: "uzlaşmayla bitti", kapatildi: "kapatıldı" })[e.durum] || esc(e.durum)}</span>
      ${e.talep ? `<span>Talep: ${esc(e.talep)}</span>` : ""}
      ${e.tur !== "miting" && Number(e.toplam_kayip) ? `<span>Ekonomiye maliyeti: ${tl(e.toplam_kayip)}</span>` : ""}
      ${e.mudahale ? `<span>Müdahale: ${esc(e.mudahale)} — ${esc(e.mudahale_neden || "")}</span>` : ""}</div>`;
    if (aktif && !e.katildim) h += `<button type="button" class="btn altin" data-eylem-katil="${e.id}">Katıl</button>`;
    else if (aktif) h += `<span class="isn-etk">Katıldın</span>`;
    h += `</div>`;
    if (aktif && e.tur !== "miting" && ["cb", "cby", "icisleri"].includes(hukumetRol))
      h += `<div class="isn-dugmeler"><button type="button" class="btn ikinci" data-eylem-dagit="${e.id}">Eylemi sona erdir (memnuniyet düşer)</button></div>`;
    return h;
  }

  function uzlasmaHtml(z, baskan, hukumet) {
    let h = `<div class="isn-tis"><b>${esc(UZ_TUR[z.tur] || z.tur)}${hukumet ? " · " + esc(z.sendika) : ""}</b> <span class="isn-etk ${z.durum === "tutulmadi" || z.durum === "reddedildi" ? "kirmizi" : z.durum === "talep" || z.durum === "teklif" ? "sari" : ""}">${esc(UZ_DURUM[z.durum] || z.durum)}</span>
      <p class="isn-not">“${esc(z.talep)}”</p>`;
    if (z.teklif_metin || z.hedef != null) h += `<div class="kv"><span>${esc(z.hukumet_rol || "Hükümet")}${z.hukumet ? " (" + esc(z.hukumet) + ")" : ""}</span><b>${z.hedef != null ? (z.tur === "asgari_ucret" ? tl(z.hedef) : "%" + z.hedef) : ""}${z.sure_gun ? " · " + z.sure_gun + " gün" : ""}</b></div>${z.teklif_metin ? `<p class="isn-not">${esc(z.teklif_metin)}</p>` : ""}`;
    if (z.durum === "imzali") h += `<div class="kv"><span>Taahhüt son günü</span><b>${zaman(z.son_tarih)}</b></div>`;
    if (z.sonuc_deger != null) h += `<div class="kv"><span>Süre sonunda ölçülen</span><b>${z.tur === "asgari_ucret" ? tl(z.sonuc_deger) : "%" + z.sonuc_deger}</b></div>`;
    if (baskan && z.durum === "teklif") h += `<div class="isn-dugmeler"><button type="button" class="btn altin" data-uz-sendika="${z.id}" data-karar="imzala">Protokolü imzala</button><button type="button" class="btn ikinci" data-uz-sendika="${z.id}" data-karar="ret">Reddet</button></div>`;
    if (hukumet && z.durum === "talep") h += `<div class="isn-dugmeler"><button type="button" class="btn altin" data-uz-teklif="${z.id}" data-tur="${esc(z.tur)}">Teklif ver</button><button type="button" class="btn ikinci" data-uz-ret="${z.id}">Reddet</button></div>`;
    return h + `</div>`;
  }

  /* ---------------- ana ekran ---------------- */
  let SEKME = "genel";
  window.isciSendikaEkrani = async function isciSendikaEkrani(sekme) {
    if (sekme) SEKME = sekme;
    if (typeof yukleniyor === "function") yukleniyor("İşçi Sendikaları");
    let d;
    try { d = await rpc("isen_panel"); }
    catch (err) { iskelet("İşçi Sendikaları", `<div class="kart"><p class="alt">${esc(hataYaz(err))}</p></div>`, { geri: true }); return; }
    panelCiz(d);
  };

  function panelCiz(d) {
    const u = d.uyelik, sendikam = u ? (d.sendikalar || []).find(s => Number(s.id) === Number(u.sendika_id)) : null;
    const masaSayi = (d.masam || []).length + (d.uzlasma_bekleyen || []).length;
    let h = `<section class="kart isn-kapak"><h2>✊ İşçi Sendikaları</h2>
      <p class="alt">Şirketlerde çalışan oyuncular sendika kurar, aylık aidatla güçlenir, her ay başkanını seçer. Sendika işverenden ya da ticaret odasından zam ve iş güvencesi ister; anlaşma olmazsa arabulucu, grev oylaması ve grev gelir. Miting, sokak ve iş bırakma eylemleri hükümeti uzlaşma masasına çağırır.</p>
      <div class="isn-sayilar"><span><small>Sendika</small><b>${(d.sendikalar || []).length}</b></span><span><small>Süren eylem</small><b>${(d.eylemler || []).length}</b></span><span><small>Masam</small><b>${masaSayi}</b></span></div></section>`;
    h += `<div class="isn-sekme" role="tablist">${[["genel", "Sendikalar"], ["masa", "Masam" + (masaSayi ? " (" + masaSayi + ")" : "")], ["eylem", "Eylemler"], ["nasil", "Nasıl işler?"]]
      .map(([k, a]) => `<button type="button" role="tab" class="${SEKME === k ? "aktif" : ""}" data-sekme="${k}">${a}</button>`).join("")}</div>`;
    if (d.acik === false) h += `<div class="kart"><p class="alt">Sendikalar şu an kapalı.</p></div>`;
    if (SEKME === "genel") {
      if (sendikam) h += `<section class="kart"><h2>Sendikam</h2><div class="isn-satir"><div class="isn-orta"><b>${esc(sendikam.ad)} ${u.baskan ? '<span class="isn-etk">Başkansın</span>' : ""}</b>
          <span>${esc(sendikam.kol_ad)} · ${sendikam.uye} üye · aylık aidat ${tl(sendikam.aidat)}${Number(u.aidat_borc) ? ` · <b style="display:inline;color:#FF8A8A">borç ${tl(u.aidat_borc)}</b>` : ""}</span>
          ${u.issiz_bas ? `<span>İşsizsin: ${d.ayar.issiz_gun} gün içinde bir işe girmezsen üyeliğin düşer.</span>` : ""}</div>
          <button type="button" class="btn altin" data-sendika="${sendikam.id}">Aç</button></div></section>`;
      else h += `<section class="kart"><h2>Sendikalı ol</h2>
          ${d.isim ? `<p class="alt">${esc(d.isim.sirket)} şirketinde çalışıyorsun. Bir sendikaya katıl ya da kendi sendikanı kur (kuruluş bedeli ${tl(d.ayar.kurulus_bedeli)}).</p>
            <div class="isn-dugmeler"><button type="button" class="btn altin" id="isnKur">Sendika kur</button></div>`
          : `<p class="alt">Sendikaya yalnız bir şirkette çalışan işçiler üye olabilir. Önce İş Hayatı'ndan bir işe gir.</p>
            <div class="isn-dugmeler"><button type="button" class="btn ikinci" id="isnIsHayati">İş ilanlarına bak</button></div>`}</section>`;
      const liste = d.sendikalar || [];
      h += `<section class="kart"><h2>Sendikalar <span class="kucuk">${liste.length}</span></h2>${liste.length ? liste.map(s => `<div class="isn-satir"><div class="isn-orta">
          <b>${esc(s.ad)} ${s.grev ? '<span class="isn-etk kirmizi">Grevde</span>' : ""}${s.eylem ? ' <span class="isn-etk sari">Eylemde</span>' : ""}</b>
          <span>${esc(s.kol_ad)} · Başkan ${esc(s.baskan || "—")} · ${s.uye} üye (${s.calisan_uye} çalışıyor) · itibar ${s.itibar}${Number(s.tis_imzali) ? " · " + s.tis_imzali + " yürürlükte TİS" : ""}</span></div>
          <button type="button" class="btn ikinci" data-sendika="${s.id}">Aç</button></div>`).join("")
        : '<p class="alt">Henüz sendika yok. İlk sendikayı sen kur.</p>'}</section>`;
      if ((d.gecmis_tis || []).length) h += `<section class="kart"><h2>Son imzalanan toplu sözleşmeler</h2>${d.gecmis_tis.map(x => `<div class="kv"><span>${esc(x.sendika)} → ${esc(x.muhatap_ad)}</span><b>${kosul(x.uygulanan_zam, x.uygulanan_guvence)}</b></div>`).join("")}</section>`;
    } else if (SEKME === "masa") {
      const m = d.masam || [];
      h += `<section class="kart"><h2>İşveren ve arabulucu masam</h2>${m.length ? m.map(x => tisHtml(x, "masa")).join("")
        : '<p class="alt">Şirketin, oda başkanlığın ya da makamın için bekleyen bir toplu sözleşme yok. Bir sendika şirketine ya da odana talep gönderince burada görünür.</p>'}</section>`;
      if (d.hukumet_rol) {
        const z = d.uzlasma_bekleyen || [];
        h += `<section class="kart"><h2>Hükümet masası · ${esc(d.hukumet_rol_ad)}</h2>${z.length ? z.map(x => uzlasmaHtml(x, false, ["cb", "cby", "calisma"].includes(d.hukumet_rol))).join("")
          : '<p class="alt">Yanıt bekleyen sendika talebi yok.</p>'}
          <p class="isn-not">Süren sokak ve iş bırakma eylemleri her saat Hazine'ye ve ülke memnuniyetine zarar verir. Uzlaşma protokolü imzalanınca sendikanın eylemleri biter; Cumhurbaşkanı ve İçişleri Bakanı eylemi sona erdirebilir (memnuniyet düşer).</p></section>`;
      }
    } else if (SEKME === "eylem") {
      const e = d.eylemler || [];
      h += `<section class="kart"><h2>Süren eylemler</h2>${e.length ? e.map(x => eylemHtml(x, d.hukumet_rol)).join("") : '<p class="alt">Şu an süren sendika eylemi yok.</p>'}
        <p class="isn-not">Mitinge herkes katılabilir. İş bırakma eylemine yalnız sendikanın üyeleri katılır; katılan üye eylem boyunca mesai yapamaz.</p></section>`;
    } else {
      const a = d.ayar || {};
      h += `<section class="kart"><h2>Nasıl işler?</h2>
        <div class="kv"><span>Kuruluş</span><b>Çalışan oyuncu · ${tl(a.kurulus_bedeli)}</b></div>
        <div class="kv"><span>Üyelik</span><b>Tek sendika · işsiz kalınca ${a.issiz_gun} gün</b></div>
        <div class="kv"><span>Aidat</span><b>Aylık, en çok ${tl(a.aidat_max)}</b></div>
        <div class="kv"><span>Başkanlık seçimi</span><b>${a.secim_gun} günde bir · üye başına 1 oy</b></div>
        <div class="kv"><span>Şirketle TİS</span><b>Çalışanların en az yarısı üye</b></div>
        <div class="kv"><span>İl odasıyla TİS</span><b>O ilde en az ${a.oda_min_uye} çalışan üye</b></div>
        <div class="kv"><span>Odalar Birliği ile TİS</span><b>${a.birlik_min_uye} üye, en az 2 il</b></div>
        <div class="kv"><span>Zam talebi</span><b>En çok ${yz(a.zam_max)}</b></div>
        <div class="kv"><span>Grev</span><b>Oylamayla · en çok ${a.grev_max_gun} gün</b></div>
        <div class="kv"><span>Sözleşme süresi</span><b>${a.tis_sure_gun} gün</b></div>
        <div class="kv"><span>Miting / sokak / iş bırakma</span><b>${tl(a.miting_bedel)} / ${tl(a.sokak_bedel)} / ${tl(a.isbirakma_bedel)}</b></div>
        <p class="isn-not">Süreç: talep → işveren 72 saatte yanıt verir (kabul / karşı teklif / ret) → anlaşma yoksa 48 saat arabulucu (şirket davasında il ticaret odası başkanı, yoksa Çalışma Bakanı) → sendika grev oylaması açabilir → grev → işveren her an kabul edebilir; Cumhurbaşkanı grevi erteleyebilir. Ertelenen ya da süresi dolan grev Yüksek Hakem Kurulu kararıyla (arabulucu önerisi) imzalanır.</p>
        <p class="isn-not">İmzalanan sözleşme: kapsamdaki üyelerin maaşı zamlanır, ${a.tis_sure_gun} gün maaş düşürülemez; iş güvencesi varsa işten çıkarılamaz. Grevdeki şirket yerine işçi alamaz.</p></section>`;
    }
    iskelet("İşçi Sendikaları", h, { geri: true });
    document.querySelectorAll("[data-sekme]").forEach(b => b.onclick = () => { SEKME = b.dataset.sekme; panelCiz(d); });
    document.querySelectorAll("[data-sendika]").forEach(b => b.onclick = () => { const id = Number(b.dataset.sendika); ekranAc(() => window.isciSendikaDetay(id)); });
    const kur = document.getElementById("isnKur"); if (kur) kur.onclick = () => kurModal(d);
    const ih = document.getElementById("isnIsHayati"); if (ih) ih.onclick = () => { if (typeof window.istihdamEkrani === "function") ekranAc(window.istihdamEkrani); };
    ortakDugmeler(() => window.isciSendikaEkrani());
  }

  function kurModal(d) {
    const m = modal(`<h3>✊ Sendika kur</h3><div class="isn-form">
      <label for="isnAd">Sendika adı</label><input id="isnAd" maxlength="60" placeholder="Örn. Birleşik Metal-İş Sendikası">
      <label for="isnKol">İş kolu</label><select id="isnKol">${(d.kollar || []).map(k => `<option value="${esc(k.kod)}">${esc(k.ad)}</option>`).join("")}</select>
      <label for="isnAmac">Amaç (isteğe bağlı)</label><textarea id="isnAmac" maxlength="500" placeholder="Sendikanın amacı ve ilkeleri"></textarea></div>
      <p class="isn-not">Kuruluş bedeli ${tl(d.ayar.kurulus_bedeli)} cüzdanından alınır. Kurucu başkan sen olursun; ilk başkanlık seçimi ${d.ayar.secim_gun} gün sonra yapılır.</p>
      <button type="button" class="btn altin" id="isnKurOnay" style="min-height:48px">Kur</button>`);
    const o = m.querySelector("#isnKurOnay");
    o.onclick = async () => {
      o.disabled = true;
      try {
        const r = await rpc("isen_kur", { p_ad: m.querySelector("#isnAd").value.trim(), p_kol: m.querySelector("#isnKol").value, p_amac: m.querySelector("#isnAmac").value.trim() });
        modalKapat(); toast("Sendikan kuruldu."); if (typeof durumYenile === "function") durumYenile().catch(() => {});
        ekranAc(() => window.isciSendikaDetay(Number(r.id)));
      } catch (err) { uyar(err); o.disabled = false; }
    };
  }

  /* ---------------- sendika ekranı ---------------- */
  window.isciSendikaDetay = async function isciSendikaDetay(id) {
    if (typeof yukleniyor === "function") yukleniyor("Sendika");
    let d;
    try { d = await rpc("isen_detay", { p_sendika: Number(id) }); }
    catch (err) { iskelet("Sendika", `<div class="kart"><p class="alt">${esc(hataYaz(err))}</p></div>`, { geri: true }); return; }
    detayCiz(d);
  };

  function detayCiz(d) {
    const yenile = () => window.isciSendikaDetay(d.id);
    let h = `<section class="kart isn-kapak"><h2>✊ ${esc(d.ad)} ${d.kapali ? '<span class="isn-etk gri">Kapandı</span>' : ""}${d.grev ? '<span class="isn-etk kirmizi">Grevde</span>' : ""}</h2>
      <p class="alt">${esc(d.kol_ad)} · Başkan <b>${esc(d.baskan || "—")}</b>${d.amac ? " · " + esc(d.amac) : ""}</p>
      <div class="isn-sayilar"><span><small>Üye</small><b>${d.uye}</b></span><span><small>İtibar</small><b>${d.itibar}/100</b></span><span><small>Aylık aidat</small><b>${tl(d.aidat)}</b></span></div>
      ${d.kasa != null ? `<div class="kv" style="margin-top:10px"><span>Sendika kasası</span><b>${tl(d.kasa)}</b></div><div class="kv"><span>Günlük grev ödeneği</span><b>${tl(d.odenek)}</b></div>` : ""}
      ${d.kapali && d.kapanis_neden ? `<p class="isn-not">${esc(d.kapanis_neden)}</p>` : ""}
      <p class="isn-not">İtibar mitingler, eylemler ve kazanılan sözleşmelerle artar; arabulucu önerisi ve Yüksek Hakem Kurulu kararı itibarı yüksek sendikanın lehine kayar.</p>
      <div class="isn-dugmeler">${!d.kapali && !d.uyeyim ? `<button type="button" class="btn altin" id="isnKatil">Üye ol (${tl(d.aidat)})</button>` : ""}
        ${!d.kapali ? `<button type="button" class="btn ikinci" id="isnBagis">Bağış yap</button>` : ""}
        ${d.uyeyim ? `<button type="button" class="btn ikinci" id="isnAyril">Sendikadan ayrıl</button>` : ""}</div></section>`;

    // seçim
    const sc = d.secim;
    if (sc && (sc.durum === "aday" || sc.durum === "oy")) {
      h += `<section class="kart"><h2>🗳️ Başkanlık seçimi ${sc.durum === "aday" ? '<span class="isn-etk sari">Adaylık</span>' : '<span class="isn-etk kirmizi">Oylama</span>'}</h2>
        <p class="alt">${sc.durum === "aday" ? "Oylama " + zaman(sc.oy_bas) + " tarihinde başlar." : "Oylama " + zaman(sc.oy_son) + " tarihinde biter."}</p>
        ${(sc.adaylar || []).map(a => `<div class="isn-satir"><div class="isn-orta"><b>${esc(a.ad)}</b>${a.vaat ? `<span>${esc(a.vaat)}</span>` : ""}</div>
          ${sc.durum === "oy" && sc.hakkim && !sc.oyum ? `<button type="button" class="btn altin" data-oy-aday="${esc(a.id)}">Oy ver</button>` : ""}</div>`).join("") || '<p class="alt">Henüz aday yok.</p>'}
        ${sc.oyum ? `<p class="isn-not">Oyunu ${esc(sc.oyum)} için kullandın.</p>` : ""}
        ${d.uyeyim && sc.durum === "aday" ? `<div class="isn-dugmeler">${sc.adayim ? `<button type="button" class="btn ikinci" id="isnCekil">Adaylıktan çekil</button>` : `<button type="button" class="btn altin" id="isnAday">Aday ol</button>`}</div>` : ""}
        ${d.uyeyim && !sc.hakkim ? `<p class="isn-not">Aday olmak ve oy vermek için en az 24 saatlik üye olmalısın.</p>` : ""}</section>`;
    } else {
      h += `<section class="kart"><h2>🗳️ Başkanlık seçimi</h2><div class="kv"><span>Sonraki seçim</span><b>${zaman(d.sonraki_secim)}</b></div>
        ${sc && sc.durum === "bitti" ? `<div class="kv"><span>Son seçim</span><b>${esc(sc.kazanan || "aday çıkmadı")}</b></div>${(sc.sonuc || []).map(r => `<div class="kv"><span>${esc(r.ad)}</span><b>${r.oy} oy</b></div>`).join("")}` : ""}</section>`;
    }

    // başkan masası
    if (d.baskanim && !d.kapali) {
      const hd = d.hedefler || {}, sk = hd.sirketler || [], il = hd.iller || [];
      h += `<section class="kart" style="box-shadow:inset 0 0 0 1.5px rgba(235,87,87,.5)"><h2>Başkan masası</h2>
        <div class="isn-form"><label for="isnIslem">İşlem</label><select id="isnIslem">
          <option value="tis">Toplu iş sözleşmesi talebi aç</option>
          <option value="eylem">Miting / sokak / iş bırakma eylemi</option>
          <option value="uzlasma">Hükümete uzlaşma talebi</option>
          <option value="duyuru">Kamuoyu açıklaması (6 saatte 1)</option>
          <option value="aidat">Aylık aidatı belirle</option>
          <option value="odenek">Günlük grev ödeneğini belirle</option>
          <option value="amac">Amacı güncelle</option></select></div>
        <div id="isnIslemAlan" class="isn-form"></div>
        <button type="button" class="btn altin" id="isnIslemUygula" style="min-height:48px;margin-top:12px">Uygula</button>
        <p class="isn-not">Örgütlü olduğun işyerleri: ${sk.length ? sk.map(s => `${esc(s.ad)} (${s.uye}/${s.calisan})`).join(", ") : "henüz yok"}.</p></section>`;
      d._sk = sk; d._il = il;
    }

    // TİS
    const ts = d.tisler || [];
    h += `<section class="kart"><h2>📜 Toplu iş sözleşmeleri</h2>${ts.length ? ts.map(x => tisHtml(x, "sendika")).join("") : '<p class="alt">Henüz toplu sözleşme süreci yok.</p>'}</section>`;
    // eylemler
    const ey = d.eylemler || [];
    if (ey.length) h += `<section class="kart"><h2>Eylemler</h2>${ey.map(x => eylemHtml(x, null)).join("")}</section>`;
    // uzlaşma
    const uz = d.uzlasmalar || [];
    if (uz.length) h += `<section class="kart"><h2>🤝 Hükümetle uzlaşma</h2>${uz.map(z => uzlasmaHtml(z, d.baskanim, false)).join("")}</section>`;
    // üyeler
    const uy = d.uyeler || [];
    h += `<section class="kart"><details><summary><b>Üyeler (${d.uye})</b></summary>${uy.map(m => `<div class="kv"><span>${esc(m.ad)}${m.baskan ? " · Başkan" : ""}${m.issiz ? " · işsiz" : ""}</span><b style="font-weight:500">${esc(m.isyeri || "—")}${m.il ? " · " + esc(m.il) : ""}</b></div>`).join("")}</details></section>`;
    if ((d.hareketler || []).length) h += `<section class="kart"><details><summary><b>Kasa hareketleri</b></summary>${d.hareketler.map(x => `<div class="kv"><span>${esc(x.aciklama || x.tur)} · ${zaman(x.zaman)}</span><b>${tl(x.tutar)}</b></div>`).join("")}</details></section>`;

    iskelet(d.ad, h, { geri: true });
    const $id = (i) => document.getElementById(i);
    const calis = async (fn, mesaj) => { try { await fn(); if (mesaj) toast(mesaj); if (typeof durumYenile === "function") durumYenile().catch(() => {}); yenile(); } catch (err) { uyar(err); } };
    if ($id("isnKatil")) $id("isnKatil").onclick = () => calis(() => rpc("isen_katil", { p_sendika: d.id }), "Sendikaya üye oldun.");
    if ($id("isnAyril")) $id("isnAyril").onclick = async () => { if (typeof onayla === "function" && !(await onayla("Sendikadan ayrıl", "Üyeliğin hemen sona erer; ödenen aidat iade edilmez.", "Ayrıl", true))) return; calis(() => rpc("isen_ayril"), "Sendikadan ayrıldın."); };
    if ($id("isnBagis")) $id("isnBagis").onclick = () => {
      const m = modal(`<h3>${esc(d.ad)} · bağış</h3><div class="isn-form"><label for="isnBT">Tutar (₺)</label><input id="isnBT" type="number" inputmode="numeric" min="100" step="100" value="1000"></div>
        <p class="isn-not">Bağış sendika kasasına girer; kasa yalnız grev ödeneğine ve eylem giderlerine harcanır.</p><button type="button" class="btn altin" id="isnBO" style="min-height:48px">Bağışla</button>`);
      m.querySelector("#isnBO").onclick = () => { modalKapat(); calis(() => rpc("isen_bagis", { p_sendika: d.id, p_tutar: Number(m.querySelector("#isnBT").value) }), "Bağışın sendika kasasına geçti."); };
    };
    if ($id("isnAday")) $id("isnAday").onclick = () => {
      const m = modal(`<h3>Başkanlığa aday ol</h3><div class="isn-form"><label for="isnVaat">Vaadin (isteğe bağlı)</label><textarea id="isnVaat" maxlength="400" placeholder="Üyelere ne söz veriyorsun?"></textarea></div><button type="button" class="btn altin" id="isnAO" style="min-height:48px">Aday ol</button>`);
      m.querySelector("#isnAO").onclick = () => { const v = m.querySelector("#isnVaat").value; modalKapat(); calis(() => rpc("isen_aday_ol", { p_vaat: v }), "Adaylığın açıklandı."); };
    };
    if ($id("isnCekil")) $id("isnCekil").onclick = () => calis(() => rpc("isen_aday_cekil"), "Adaylıktan çekildin.");
    document.querySelectorAll("[data-oy-aday]").forEach(b => b.onclick = () => calis(() => rpc("isen_oy_ver", { p_aday: b.dataset.oyAday }), "Oyun kaydedildi."));
    if (d.baskanim && !d.kapali) baskanMasasi(d, calis);
    ortakDugmeler(yenile);
  }

  function baskanMasasi(d, calis) {
    const sec = document.getElementById("isnIslem"), alan = document.getElementById("isnIslemAlan"), btn = document.getElementById("isnIslemUygula");
    const ilSec = (id, sec2) => `<select id="${id}">${iller().map(i => `<option value="${i.id}" ${Number(i.id) === Number(sec2) ? "selected" : ""}>${esc(i.ad)}</option>`).join("")}</select>`;
    const ciz = () => {
      const t = sec.value;
      if (t === "tis") {
        alan.innerHTML = `<label for="isnMuh">Muhatap</label><select id="isnMuh">
            ${(d._sk || []).map(s => `<option value="sirket:${s.id}">Şirket · ${esc(s.ad)} (${s.uye}/${s.calisan} üye)</option>`).join("")}
            ${(d._il || []).map(i => `<option value="oda:${i.il_id}">${esc(i.il)} Ticaret Odası · ${i.uye} üye · başkan ${esc(i.baskan || "yok")}</option>`).join("")}
            <option value="oda:0">Türkiye Odalar Birliği (ulusal çerçeve) · başkan ${esc((d.hedefler || {}).birlik_baskan || "yok")}</option></select>
          <label for="isnZam">Zam talebi (%)</label><input id="isnZam" type="number" inputmode="decimal" min="1" max="50" step="0.5" value="15">
          <div class="isn-onay"><input type="checkbox" id="isnGuv" checked><label for="isnGuv" style="margin:0">İş güvencesi de iste (sözleşme süresince işten çıkarma yok)</label></div>
          <label for="isnTM">Gerekçe (isteğe bağlı)</label><textarea id="isnTM" maxlength="800" placeholder="Hayat pahalılığı, verimlilik artışı…"></textarea>
          <p class="isn-not">Şirketle sözleşme için çalışanların en az yarısı üye olmalı. Oda sözleşmesi o ildeki şirketlerde çalışan bütün üyeleri kapsar ve oda başkanı işverenleri temsil eder.</p>`;
      } else if (t === "eylem") {
        alan.innerHTML = `<label for="isnET">Eylem türü</label><select id="isnET"><option value="miting">📣 Miting (3 saat, itibar kazandırır)</option><option value="sokak">🚩 Sokak eylemi (24 saat)</option><option value="is_birakma">✋ İş bırakma eylemi (24 saat, katılan üye mesai yapmaz)</option></select>
          <label for="isnEI">İl</label>${ilSec("isnEI", (D && D.durum && D.durum.profil && D.durum.profil.il_id) || 6)}
          <label for="isnEB">Başlık</label><input id="isnEB" maxlength="90" placeholder="Örn. Hayat pahalılığına karşı büyük yürüyüş">
          <label for="isnETa">Talep (isteğe bağlı)</label><textarea id="isnETa" maxlength="600"></textarea>
          <p class="isn-not">Bedel sendika kasasından ödenir. Sokak ve iş bırakma eylemleri her saat Hazine'ye ve ülke memnuniyetine zarar verir; hükümet uzlaşabilir ya da eylemi sona erdirebilir.</p>`;
      } else if (t === "uzlasma") {
        alan.innerHTML = `<label for="isnUT">Talep türü</label><select id="isnUT">${Object.entries(UZ_TUR).map(([k, a]) => `<option value="${k}">${a}</option>`).join("")}</select>
          <label for="isnUM">Talebin</label><textarea id="isnUM" maxlength="800" placeholder="Örn. Asgari ücret 30 gün içinde 35.000 ₺'ye çıkarılsın."></textarea>
          <p class="isn-not">Cumhurbaşkanı, CB yardımcısı ya da Çalışma Bakanı ölçülebilir bir hedef ve süre teklif eder. İmzalarsan süren eylemlerin biter; süre sonunda hedef tutulmazsa hükümet memnuniyet kaybeder.</p>`;
      } else if (t === "duyuru") {
        alan.innerHTML = `<label for="isnDB">Başlık</label><input id="isnDB" maxlength="90"><label for="isnDM">Metin</label><textarea id="isnDM" maxlength="1000"></textarea>`;
      } else if (t === "aidat") {
        alan.innerHTML = `<label for="isnTu">Aylık aidat (₺, 0–3.000)</label><input id="isnTu" type="number" inputmode="numeric" min="0" max="3000" step="50" value="${Number(d.aidat) || 0}">`;
      } else if (t === "odenek") {
        alan.innerHTML = `<label for="isnTu">Günlük grev ödeneği (₺, 0–5.000)</label><input id="isnTu" type="number" inputmode="numeric" min="0" max="5000" step="100" value="${Number(d.odenek) || 0}"><p class="isn-not">Grevdeki her üyeye her gün kasadan ödenir; kasa yetmezse ödenmez.</p>`;
      } else {
        alan.innerHTML = `<label for="isnAm">Amaç</label><textarea id="isnAm" maxlength="500">${esc(d.amac || "")}</textarea>`;
      }
    };
    sec.onchange = ciz; ciz();
    btn.onclick = async () => {
      const t = sec.value, v = (i) => (document.getElementById(i) || {}).value;
      btn.disabled = true;
      try {
        if (t === "tis") {
          const [muh, hedef] = String(v("isnMuh") || "").split(":");
          if (!muh) throw new Error("Önce örgütlendiğin bir işyeri ya da oda seç.");
          await calis(() => rpc("isen_tis_ac", { p_sendika: d.id, p_muhatap: muh, p_hedef: Number(hedef), p_zam: Number(v("isnZam")), p_guvence: !!document.getElementById("isnGuv").checked, p_metin: v("isnTM") }), "Toplu sözleşme talebi gönderildi.");
        } else if (t === "eylem") {
          await calis(() => rpc("isen_eylem_ac", { p_sendika: d.id, p_tur: v("isnET"), p_il: Number(v("isnEI")), p_baslik: v("isnEB"), p_talep: v("isnETa") }), "Eylem başladı.");
        } else if (t === "uzlasma") {
          await calis(() => rpc("isen_uzlasma_talep", { p_sendika: d.id, p_tur: v("isnUT"), p_talep: v("isnUM") }), "Talep hükümete iletildi.");
        } else if (t === "duyuru") {
          await calis(() => rpc("isen_baskan_islem", { p_sendika: d.id, p_islem: "duyuru", p_veri: { baslik: v("isnDB"), metin: v("isnDM") } }), "Açıklama yayımlandı.");
        } else if (t === "aidat" || t === "odenek") {
          await calis(() => rpc("isen_baskan_islem", { p_sendika: d.id, p_islem: t, p_veri: { tutar: Number(v("isnTu")) } }), "Kaydedildi.");
        } else {
          await calis(() => rpc("isen_baskan_islem", { p_sendika: d.id, p_islem: "amac", p_veri: { metin: v("isnAm") } }), "Kaydedildi.");
        }
      } catch (err) { uyar(err); }
      finally { btn.disabled = false; }
    };
  }

  /* ---------------- ortak düğmeler (TİS, eylem, uzlaşma) ---------------- */
  function ortakDugmeler(yenile) {
    const is = async (fn, mesaj) => { try { await fn(); if (mesaj) toast(mesaj); yenile(); } catch (err) { uyar(err); } };
    document.querySelectorAll("[data-tis-sendika]").forEach(b => b.onclick = async () => {
      const k = b.dataset.karar;
      if (["geri", "grev_bitir", "grev_oylama"].includes(k) && typeof onayla === "function") {
        const m = { geri: ["Talebi geri çek", "Toplu sözleşme süreci kapanır."], grev_bitir: ["Grevi bitir", "Uyuşmazlık Yüksek Hakem Kurulu kararıyla (arabulucu önerisi) imzalanır."], grev_oylama: ["Grev oylaması aç", "Kapsamdaki üyeler 24 saat oy verir; evet çoğunluğu ve üçte bir katılım olursa grev başlar."] }[k];
        if (!(await onayla(m[0], m[1], "Onayla", k !== "grev_oylama"))) return;
      }
      b.disabled = true; is(() => rpc("isen_tis_sendika", { p_tis: Number(b.dataset.tisSendika), p_karar: k }), "İşlem tamam.");
    });
    document.querySelectorAll("[data-tis-isveren]").forEach(b => b.onclick = async () => {
      const k = b.dataset.karar;
      if (k === "kabul" && typeof onayla === "function" && !(await onayla("Talebi kabul et", "Sözleşme hemen imzalanır; kapsamdaki çalışanların maaşı zamlanır ve sözleşme süresince düşürülemez.", "Kabul et"))) return;
      b.disabled = true; is(() => rpc("isen_tis_isveren", { p_tis: Number(b.dataset.tisIsveren), p_karar: k }), "İşlem tamam.");
    });
    document.querySelectorAll("[data-tis-karsi],[data-tis-arabulucu]").forEach(b => b.onclick = () => {
      const ara = !!b.dataset.tisArabulucu, id = Number(b.dataset.tisKarsi || b.dataset.tisArabulucu);
      const m = modal(`<h3>${ara ? "Arabulucu önerisi" : "Karşı teklif"}</h3><div class="isn-form">
        <label for="isnKZ">Zam (%)</label><input id="isnKZ" type="number" inputmode="decimal" min="0" max="50" step="0.5" value="5">
        <div class="isn-onay"><input type="checkbox" id="isnKG"><label for="isnKG" style="margin:0">İş güvencesi</label></div>
        <label for="isnKM">Açıklama (isteğe bağlı)</label><textarea id="isnKM" maxlength="600"></textarea></div>
        <p class="isn-not">${ara ? "Öneri karşı teklif ile talep arasında olmalı. İki taraf kabul ederse imzalanır." : "Karşı teklif talepten düşük olmalı ve bir kez verilir."}</p>
        <button type="button" class="btn altin" id="isnKO" style="min-height:48px">Gönder</button>`);
      m.querySelector("#isnKO").onclick = () => {
        const a = { p_tis: id, p_zam: Number(m.querySelector("#isnKZ").value), p_guvence: !!m.querySelector("#isnKG").checked, p_metin: m.querySelector("#isnKM").value };
        modalKapat();
        is(() => ara ? rpc("isen_tis_arabulucu", a) : rpc("isen_tis_isveren", Object.assign({ p_karar: "karsi" }, a)), "Gönderildi.");
      };
    });
    document.querySelectorAll("[data-grev-oy]").forEach(b => b.onclick = () => { b.disabled = true; is(() => rpc("isen_grev_oy", { p_tis: Number(b.dataset.grevOy), p_oy: b.dataset.oy === "1" }), "Oyun kaydedildi."); });
    document.querySelectorAll("[data-grev-ertele],[data-eylem-dagit],[data-uz-ret]").forEach(b => b.onclick = () => {
      const tur = b.dataset.grevErtele ? "ertele" : b.dataset.eylemDagit ? "dagit" : "ret";
      const m = modal(`<h3>${tur === "ertele" ? "Grevi ertele" : tur === "dagit" ? "Eylemi sona erdir" : "Talebi reddet"}</h3><div class="isn-form"><label for="isnGer">Gerekçe</label><textarea id="isnGer" maxlength="300"></textarea></div>
        <p class="isn-not">${tur === "ertele" ? "Ertelenen grev Yüksek Hakem Kurulu kararıyla imzalanır; ülke memnuniyeti biraz düşer, sendikanın itibarı artar." : tur === "dagit" ? "Eylem hemen biter; ülke memnuniyeti düşer, sendikanın itibarı artar." : "Sendikanın itibarı artar."}</p>
        <button type="button" class="btn altin" id="isnGO" style="min-height:48px">Onayla</button>`);
      m.querySelector("#isnGO").onclick = () => {
        const g = m.querySelector("#isnGer").value; modalKapat();
        if (tur === "ertele") is(() => rpc("isen_grev_ertele", { p_tis: Number(b.dataset.grevErtele), p_gerekce: g }), "Grev ertelendi.");
        else if (tur === "dagit") is(() => rpc("isen_eylem_mudahale", { p_eylem: Number(b.dataset.eylemDagit), p_gerekce: g }), "Eylem sona erdirildi.");
        else is(() => rpc("isen_uzlasma_hukumet", { p_id: Number(b.dataset.uzRet), p_karar: "ret", p_metin: g }), "Talep reddedildi.");
      };
    });
    document.querySelectorAll("[data-eylem-katil]").forEach(b => b.onclick = () => { b.disabled = true; is(() => rpc("isen_eylem_katil", { p_eylem: Number(b.dataset.eylemKatil) }), "Eyleme katıldın."); });
    document.querySelectorAll("[data-uz-sendika]").forEach(b => b.onclick = () => { b.disabled = true; is(() => rpc("isen_uzlasma_sendika", { p_id: Number(b.dataset.uzSendika), p_karar: b.dataset.karar }), "İşlem tamam."); });
    document.querySelectorAll("[data-uz-teklif]").forEach(b => b.onclick = () => {
      const tur = b.dataset.tur;
      const m = modal(`<h3>Uzlaşma teklifi</h3><div class="isn-form">
        ${tur !== "genel" ? `<label for="isnUH">${tur === "asgari_ucret" ? "Asgari ücret hedefi (₺, bugünkünden yüksek)" : tur === "issizlik" ? "İşsizlik hedefi (%, bugünkünden düşük)" : "Vergi oranı hedefi (%, bugünkünden düşük)"}</label><input id="isnUH" type="number" inputmode="decimal" step="any">` : ""}
        <label for="isnUG">Süre (gün, 3–30)</label><input id="isnUG" type="number" inputmode="numeric" min="3" max="30" value="14">
        <label for="isnUMt">Teklif metni</label><textarea id="isnUMt" maxlength="800"></textarea></div>
        <p class="isn-not">Sendika imzalarsa eylemleri biter ve memnuniyet artar. Süre sonunda hedef tutulmazsa memnuniyet düşer.</p>
        <button type="button" class="btn altin" id="isnUO" style="min-height:48px">Teklif ver</button>`);
      m.querySelector("#isnUO").onclick = () => {
        const hedefEl = m.querySelector("#isnUH");
        const a = { p_id: Number(b.dataset.uzTeklif), p_karar: "teklif", p_hedef: hedefEl ? Number(hedefEl.value) : null, p_gun: Number(m.querySelector("#isnUG").value), p_metin: m.querySelector("#isnUMt").value };
        modalKapat(); is(() => rpc("isen_uzlasma_hukumet", a), "Teklif sendikaya iletildi.");
      };
    });
  }

  /* ---------------- İş Hayatı'na sendika kartı ---------------- */
  function isHayatiKart() {
    const kart = document.getElementById("kiIsKart");
    if (!kart || document.getElementById("isnIsKart") || document.querySelector(".ei-ust")) return;
    kart.insertAdjacentHTML("afterend", `<section class="kart" id="isnIsKart"><h2>✊ İşçi Sendikaları</h2>
      <p class="alt">Sendikalı ol ya da kendi sendikanı kur: işverenden zam ve iş güvencesi iste, grev ve eylemlerle hakkını ara, başkanını her ay seç.</p>
      <div class="isn-dugmeler"><button type="button" class="btn ikinci" id="isnIsGit">Sendikalara git</button></div></section>`);
    const b = document.getElementById("isnIsGit"); if (b) b.onclick = () => ekranAc(() => window.isciSendikaEkrani("genel"));
  }
  let bekle = null;
  try { new MutationObserver(() => { if (!bekle) bekle = setTimeout(() => { bekle = null; try { isHayatiKart(); } catch (_) {} }, 150); }).observe(document.body, { childList: true, subtree: true }); } catch (_) {}
})();
