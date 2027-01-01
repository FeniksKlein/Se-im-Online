/* =====================================================================
   Ekonomi güvenliği: şeffaflık (parti kasa defterleri, yönetim hediyeleri) ve MASAK paneli.
   Arka uç: 87_ekonomi_guvenligi.sql. İlişkili hesap kuralı ve fiyat bantları sunucuda tetikleyicilerle işler;
   ihlalde oyuncu açıklayıcı hata mesajı görür.
   ===================================================================== */
"use strict";
const GV = { sekme: "parti", parti: null, masakDurum: "yeni", masak: null, masakTur: null, masakAra: null, masakOff: 0, maliKad: null, maliGun: 7 };
const gvTL = (x) => tlYaz(Math.round(+x || 0));
const GV_TUR = { ani_servet: "Ani servet artışı", tekrarlayan_ticaret: "Tekrarlayan karşılıklı ticaret", parti_harcama: "Büyük parti harcaması", ihale_kayirma: "Aynı partiye ihale", kredi_sermaye: "Krediden hemen sonra şirkete sermaye", davet_suistimal: "Şüpheli davet zinciri" };
const GV_DURUM = { yeni: "İncelenmedi", temiz: "Temiz", ihtar: "İhtar verildi", el_koyuldu: "El konuldu", izleme: "İzleme kaydı" };
const GV_IKON = '<svg viewBox="0 0 24 24" width="28" height="28" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3 4 6v6c0 4.5 3.4 8.3 8 9 4.6-.7 8-4.5 8-9V6z"/><path d="m9 12 2 2 4-4"/></svg>';
function gvHata(baslik, err){ iskelet(baslik, `<div class="kart">${e(hataCevir(err.message))}</div>`, { geri: true }); }

/* ---------------- Şeffaflık ---------------- */
async function seffaflikEkrani(){
  yukleniyor("Şeffaflık");
  try {
    // 01.01.2027 (Ercan: "Kaldır"): Yönetim hediyeleri sekmesi yalnız yöneticide; sunucu da yalnız ona açıyor
    const yon = !!(D.durum && D.durum.profil && D.durum.profil.yonetici); if (!yon) GV.sekme = "parti";
    const sek = !yon ? "" : `<div class="segment" style="margin-bottom:12px">${[["parti", "Parti kasaları"], ["hediye", "Yönetim hediyeleri"]].map(([k, a]) => `<button class="${GV.sekme === k ? "aktif" : ""}" onclick="GV.sekme='${k}';seffaflikEkrani()">${a}</button>`).join("")}</div>`;
    const ust = `<div class="kart"><div class="pz-bas"><span class="pz-logo">${GV_IKON}</span><div><h2>Herkes görsün</h2>
      <p class="alt">Partilerin kasasına giren ve çıkan her kuruş burada herkese açık.</p></div></div>
      <p class="pz-not">Aynı cihazda açılmış hesaplar birbirleriyle alım-satım, ihale, sipariş ve anket işlemi yapamaz. Borsa, şirket ve emlak satışlarında fiyat bandı vardır. Şüpheli işlemleri MASAK inceler.</p></div>`;
    if (GV.sekme === "hediye") {
      const h = await API.rpc("yonetim_hediyeleri");
      iskelet("Şeffaflık", ust + sek + `
        <div class="kart"><h2>Yönetimin dağıttığı para</h2><div class="kv"><span>Toplam</span><b>${gvTL(h.toplam)}</b></div><div class="kv"><span>Alan oyuncu</span><b>${fmt(h.kisi)}</b></div>
          ${(h.liste || []).map(x => `<div class="kv"><span>${e(x.kad)}<span class="kucuk" style="display:block">${e(x.aciklama || "")} · ${tarihSaat(x.zaman)}</span></span><b>${gvTL(x.tutar)}</b></div>`).join("") || '<p class="alt">Kayıt yok.</p>'}</div>
        <div class="kart"><h2>MASAK el koyma kararları</h2>${(h.el_koyma || []).map(x => `<div class="kv"><span>${e(x.kad)}<span class="kucuk" style="display:block">${e(x.not || "")} · ${tarihSaat(x.zaman)}</span></span><b style="color:var(--al2)">${gvTL(x.tutar)}</b></div>`).join("") || '<p class="alt">El koyma kararı yok.</p>'}</div>`, { geri: true });
      return;
    }
    if (GV.parti == null) GV.parti = D.durum && D.durum.profil && D.durum.profil.parti ? D.durum.profil.parti.id : null;
    let d = null;
    if (GV.parti != null) d = await API.rpc("parti_kasa_defteri", { p_parti: GV.parti });
    else {
      const pl = await API.rpc("partiler").catch(() => []);
      const ilk = (pl || []).find(x => !x.kapali) || (pl || [])[0];
      if (ilk) { GV.parti = ilk.id; d = await API.rpc("parti_kasa_defteri", { p_parti: ilk.id }); }
    }
    if (!d) { iskelet("Şeffaflık", ust + sek + '<div class="kart"><p class="alt">Parti bulunamadı.</p></div>', { geri: true }); return; }
    iskelet("Şeffaflık", ust + sek + `
      <div class="alan"><label>Parti</label><select onchange="GV.parti=+this.value;seffaflikEkrani()">${(d.partiler || []).map(p => `<option value="${p.id}" ${p.id === d.id ? "selected" : ""}>${e(p.ad)} (${e(p.kisa)})</option>`).join("")}</select></div>
      <div class="kart"><h2>${e(d.ad)} kasası</h2><p class="alt">Genel başkan: ${e(d.gb || "-")}</p>
        <div class="pz-grid"><span><small>Kasada</small><b>${gvTL(d.kasa)}</b></span><span><small>30 günde giren</small><b style="color:var(--good)">${gvTL(d.giris_30g)}</b></span><span><small>30 günde çıkan</small><b style="color:var(--al2)">${gvTL(d.cikis_30g)}</b></span></div>
        ${(d.turler || []).length ? `<div style="margin-top:10px">${d.turler.map(x => `<div class="kv"><span>${e(x.tur)}</span><b>${+x.giris ? "+" + gvTL(x.giris) : ""}${+x.giris && +x.cikis ? " / " : ""}${+x.cikis ? "−" + gvTL(x.cikis) : ""}</b></div>`).join("")}</div>` : ""}</div>
      <div class="kart"><h2>Kasa defteri</h2>${(d.hareketler || []).map(h => `<div class="kv"><span>${e(h.aciklama)}<span class="kucuk" style="display:block">${tarihSaat(h.zaman)}</span></span><b style="color:${+h.tutar >= 0 ? "var(--good)" : "var(--al2)"}">${+h.tutar >= 0 ? "+" : "−"}${gvTL(Math.abs(h.tutar))}</b></div>`).join("") || '<p class="alt">Hareket yok.</p>'}</div>`, { geri: true });
  } catch (err) { gvHata("Şeffaflık", err); }
}

/* ---------------- MASAK paneli (28.11.2026: tür süzgeci, arama, mali dosya, dosya açma, para çıkışını durdurma) ---------------- */
const GV_KALEM = { maas: "Maaş", ek_is: "Ek iş", gorev: "Görev ödülü", kredi: "Kredi", bagis: "Bağış / hediye", piyasa: "Piyasa", banka: "Banka", sirket: "Şirket", gelir: "Gelir", gider: "Gider",
  satin_alma: "Mağaza (gerçek para)", davet: "Davet ödülü", muzayede: "Müzayede", emlak: "Emlak", vergi: "Vergi", ceza: "Ceza", iade: "İade", yonetici: "Yönetim", reklam: "Reklam", telif: "Telif", aday: "Adaylık", meslek: "Meslek" };
const gvAttr = (x) => e(String(x == null ? "" : x));
function gvTurAd(m){ return m.tur_ad || GV_TUR[m.tur] || m.tur; }
async function masakEkrani(){
  if (GV.masakSekme === "inceleme") return masakIncelemeListe();
  yukleniyor("MASAK");
  try {
    if (GV.masakOff == null) GV.masakOff = 0;
    const [v] = await Promise.all([API.rpc("masak_liste", { p_durum: GV.masakDurum, p_tur: GV.masakTur || null, p_ara: GV.masakAra || null, p_offset: GV.masakOff }), gvIncYukle()]);
    GV.masak = v;
    const say = v.sayilar || {}, ts = v.tur_sayilar || {}, tur = v.turler || {}, a = v.ayar || {}, en = +v.endeks || 1;
    const turler = Object.keys(tur).filter(k => ts[k] || k === GV.masakTur);
    const son = Math.min(+v.toplam || 0, (+v.offset || 0) + (v.kayitlar || []).length);
    iskelet("MASAK", `
      <div class="kart"><div class="pz-bas"><span class="pz-logo">${GV_IKON}</span><div><h2>Şüpheli işlem incelemesi</h2>
        <p class="alt">Buraya yalnız kanıtı olan işlemler düşer; en riskli üstte durur. Her dosyada bir <b>karar önerisi</b> vardır: katılıyorsan uygula, katılmıyorsan kendi kararını ver.</p></div></div>
        <details style="margin-top:8px"><summary class="kucuk" style="cursor:pointer;min-height:36px;display:flex;align-items:center;font-weight:700">Bir işlem ne zaman dosya olur?</summary><p class="pz-not">MASAK'ı yalnız Finans Masası ve kurucu görür ve karar verir. El konulan para hazineye geçer (cüzdan yetmezse banka vadesiz hesabından alınır) ve herkese açık listede görünür. Bir işlemin dosya olması için kanıt gerekir: iki hesabın aynı cihazı ya da bağlantıyı kullanması, davet bağı, verenin hiç para satın almadan kazancını tek yönlü aktarması, borçtan mal kaçırma, önceki ceza ya da birden çok besleme hesap. Büyük tutar ve yeni hesap tek başına dosya açtırmaz; o kayıtlar karar beklemeden "İzleme kaydı"nda durur. Kendi satın aldığı parayı hediye etmek ve karşılıklı ticaret şüphe sayılmaz. Aynı kişinin işaretleri tek dosyada toplanır. Dosya eşiği: ${fmt(a.masak_puan_esik || 40)} puan.</p></details>
        <div class="vit-dugme" style="margin-top:10px"><button class="btn altin yarim" id="gvDosyaAc">Dosya aç</button><button class="btn ikinci yarim" id="gvMaliAra">Mali dosya sorgula</button><button class="btn ikinci yarim" id="gvRisk">Risk listesi</button><button class="btn ikinci yarim" id="gvAglar">Para ağları</button>${v.yonetici ? `<button class="btn ikinci yarim" id="gvEsik">Eşikleri değiştir</button>` : ""}</div></div>
      ${gvSekmeHtml()}
      <div class="segment" style="margin-bottom:10px">${Object.keys(GV_DURUM).map(k => `<button class="${GV.masakDurum === k ? "aktif" : ""}" data-gvd="${k}">${GV_DURUM[k]} (${fmt(say[k] || 0)})</button>`).join("")}</div>
      <div class="gv-cipler" style="display:flex;gap:8px;overflow-x:auto;padding:2px 0 10px;-webkit-overflow-scrolling:touch">
        <button class="rozet ${!GV.masakTur ? "yesil" : ""}" style="flex:none;padding:10px 12px;min-height:44px" data-gvt="">Tümü</button>
        ${turler.map(k => `<button class="rozet ${GV.masakTur === k ? "yesil" : ""}" style="flex:none;padding:10px 12px;min-height:44px" data-gvt="${k}">${e(tur[k])} (${fmt(ts[k] || 0)})</button>`).join("")}</div>
      <div class="alan" style="margin-bottom:10px"><label for="gvAra">Oyuncuya göre ara</label>
        <input id="gvAra" type="search" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px" maxlength="40" placeholder="Kullanıcı adı ya da ad soyad" value="${gvAttr(GV.masakAra || "")}">
        <button class="btn ikinci" id="gvAraBtn" style="margin-top:8px">Ara</button></div>
      ${(v.kayitlar || []).map(m => `<div class="kart"><div style="display:flex;justify-content:space-between;gap:8px;align-items:flex-start"><div style="min-width:0"><b>${e(gvTurAd(m))}</b>
          <div class="kucuk">#${m.id} · ${tarihSaat(m.zaman)}${m.kad ? " · " + e(m.kad) : ""}${m.karsi ? " ↔ " + e(m.karsi) : ""}${m.parti ? " · " + e(m.parti) : ""}</div></div>${m.tutar ? `<b style="flex:none">${gvTL(m.tutar)}</b>` : ""}</div>
        ${gvRiskCip(m.risk)}${gvOneriKutu(m, v)}${m.inceleyen ? `<p class="pz-not">${m.bende ? "Bu dosyayı sen üstlendin." : e(m.inceleyen) + " üstlendi."}</p>` : ""}${m.kad && gvInc(m.kad) ? `<p class="pz-not" style="color:#e0a43a">${e(m.kad)} MASAK incelemesinde.</p>` : ""}
        ${m.dondurulmus ? `<p class="pz-not" style="color:var(--al2)">Para çıkışı durdurulmuş.</p>` : ""}${m.kapali ? `<p class="pz-not" style="color:var(--al2)">Hesap kapalı.</p>` : ""}
        <p style="margin-top:8px;font-size:14.5px;white-space:pre-line;overflow-wrap:anywhere">${e(m.aciklama)}</p>
        ${m.kad ? `<div class="kv"><span>${e(m.kad)} · cüzdan</span><b>${gvTL(m.para)}</b></div>${+m.banka ? `<div class="kv"><span>${e(m.kad)} · banka vadesiz</span><b>${gvTL(m.banka)}</b></div>` : ""}` : ""}
        ${m.karsi ? `<div class="kv"><span>${e(m.karsi)} · cüzdan</span><b>${gvTL(m.karsi_para)}</b></div>` : ""}
        ${(m.bagli || []).length ? `<div class="kv"><span>Aynı cihazdaki hesaplar</span><b>${m.bagli.map(e).join(", ")}</b></div>` : ""}
        ${(m.son_gelirler || []).length ? `<details style="margin-top:6px"><summary class="kucuk" style="cursor:pointer;min-height:32px">Son gelirleri</summary>${m.son_gelirler.map(h => `<div class="kv"><span>${e(GV_KALEM[h.tur] || h.tur)} · ${e(h.aciklama || "")}<span class="kucuk" style="display:block">${tarihSaat(h.zaman)}</span></span><b>${gvTL(h.tutar)}</b></div>`).join("")}</details>` : ""}
        ${(m.gecmis || []).length ? `<details style="margin-top:6px"><summary class="kucuk" style="cursor:pointer;min-height:32px">Dosya geçmişi (${m.gecmis.length})</summary>${m.gecmis.map(g => `<div class="kv"><span style="min-width:0;overflow-wrap:anywhere">${e(GV_GECMIS[g.islem] || g.islem)}${g.yapan ? " · " + e(g.yapan) : ""}${g.ayrinti && (g.ayrinti.not || g.ayrinti.neden) ? `<span class="kucuk" style="display:block">${e(g.ayrinti.not || g.ayrinti.neden)}</span>` : ""}</span><b class="kucuk" style="flex:none">${tarihSaat(g.zaman)}</b></div>`).join("")}</details>` : ""}
        ${m.kad || m.karsi ? `<div class="vit-dugme" style="margin-top:8px">${m.kad ? `<button class="btn ikinci yarim" data-gvmali="${gvAttr(m.kad)}">Mali dosya: ${e(m.kad)}</button>` : ""}${m.kad ? (gvInc(m.kad) ? `<button class="btn altin yarim" data-gvincid="${gvInc(m.kad)}">İnceleme dosyası</button>` : (!m.benimle_ilgili || v.yonetici ? `<button class="btn altin yarim" data-gvinc="${gvAttr(m.kad)}">İncelemeye al: ${e(m.kad)}</button>` : "")) : ""}${m.karsi ? `<button class="btn ikinci yarim" data-gvmali="${gvAttr(m.karsi)}">Mali dosya: ${e(m.karsi)}</button>` : ""}</div>` : ""}
        ${m.durum === "yeni" ? (m.benimle_ilgili && !v.yonetici ? `<p class="pz-not">Bu kayıt seninle ilgili; kararı başka bir görevli verir.</p>`
            : `<div class="vit-dugme"><button class="btn ikinci yarim" data-gvk="temiz" data-id="${m.id}">Temiz</button><button class="btn altin yarim" data-gvk="ihtar" data-id="${m.id}">İhtar</button>${m.kad ? `<button class="btn tehlike yarim" data-gvk="el_koy" data-id="${m.id}">El koy</button>` : ""}${m.kad && !m.dondurulmus && (v.mali_sinir || {}).var ? `<button class="btn ikinci yarim" data-gvdon="${gvAttr(m.kad)}">Para çıkışını durdur</button>` : ""}${m.bende ? `<button class="btn ikinci yarim" data-gvust="${m.id}" data-birak="1">Üstlenmeyi bırak</button>` : (!m.inceleyen ? `<button class="btn ikinci yarim" data-gvust="${m.id}">Dosyayı üstlen (30 dk)</button>` : "")}</div>`)
          : `<p class="pz-not">${GV_DURUM[m.durum]}${m.karar_veren ? " · " + e(m.karar_veren) : ""}${m.karar_zaman ? " · " + tarihSaat(m.karar_zaman) : ""}${m.el_koyulan ? " · " + gvTL(m.el_koyulan) : ""}${m.karar_not ? " · " + e(m.karar_not) : ""}</p>${v.yonetici && m.karar_veren ? `<button class="btn ikinci" data-gvgeri="${m.id}">Kararı geri al</button>` : ""}`}</div>`).join("")
        || '<div class="kart"><p class="alt">Bu süzgeçte kayıt yok.</p></div>'}
      ${+v.toplam > (v.limit || 30) ? `<div class="kucuk" style="margin:8px 0">Toplam ${fmt(v.toplam)} kayıt · ${fmt(v.toplam ? (+v.offset || 0) + 1 : 0)}–${fmt(son)} gösteriliyor</div>
        <div class="vit-dugme"><button class="btn ikinci yarim" id="gvOnce" ${(+v.offset || 0) <= 0 ? "disabled" : ""}>← Önceki</button><button class="btn ikinci yarim" id="gvSonra" ${son >= +v.toplam ? "disabled" : ""}>Sonraki →</button></div>` : ""}`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvd]").forEach(b => b.onclick = () => { GV.masakDurum = b.dataset.gvd; GV.masakOff = 0; masakEkrani(); });
    ic.querySelectorAll("[data-gvt]").forEach(b => b.onclick = () => { GV.masakTur = b.dataset.gvt || null; GV.masakOff = 0; masakEkrani(); });
    ic.querySelectorAll("[data-gvk]").forEach(b => b.onclick = () => masakKarar(+b.dataset.id, b.dataset.gvk));
    ic.querySelectorAll("[data-gvoneri]").forEach(b => b.onclick = () => gvOneriUygula(+b.dataset.gvoneri));
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
    ic.querySelectorAll("[data-gvdon]").forEach(b => b.onclick = () => masakDondur(b.dataset.gvdon, masakEkrani));
    const ara = () => { GV.masakAra = (($("#gvAra") || {}).value || "").trim() || null; GV.masakOff = 0; masakEkrani(); };
    if ($("#gvAraBtn")) $("#gvAraBtn").onclick = ara;
    if ($("#gvAra")) $("#gvAra").onkeydown = (ev) => { if (ev.key === "Enter") ara(); };
    if ($("#gvOnce")) $("#gvOnce").onclick = () => { GV.masakOff = Math.max(0, (+v.offset || 0) - (v.limit || 30)); masakEkrani(); };
    if ($("#gvSonra")) $("#gvSonra").onclick = () => { GV.masakOff = (+v.offset || 0) + (v.limit || 30); masakEkrani(); };
    if ($("#gvDosyaAc")) $("#gvDosyaAc").onclick = () => masakDosyaAc();
    if ($("#gvMaliAra")) $("#gvMaliAra").onclick = () => masakMaliSor();
    if ($("#gvEsik")) $("#gvEsik").onclick = () => masakEsik();
    if ($("#gvRisk")) $("#gvRisk").onclick = () => ekranAc(masakRiskEkrani);
    if ($("#gvAglar")) $("#gvAglar").onclick = () => ekranAc(masakAglarEkrani);
    ic.querySelectorAll("[data-gvust]").forEach(b => b.onclick = () => masakUstlen(+b.dataset.gvust, b.dataset.birak === "1"));
    ic.querySelectorAll("[data-gvgeri]").forEach(b => b.onclick = () => masakGeriAl(+b.dataset.gvgeri));
    gvIncBagla(ic, masakEkrani);
  } catch (err) { gvHata("MASAK", err); }
}
const GV_ALAN = 'style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"';
const GV_GECMIS = { karar_temiz: "Temiz kararı", karar_ihtar: "İhtar", karar_el_koy: "El koyma", ustlen: "Görevli üstlendi", birak: "Üstlenme bırakıldı", geri_al: "Karar geri alındı", yeniden_ac: "Dosya yeniden açıldı", izleme: "İzleme kaydına alındı" };
const GV_RISK = { yuksek: ["Yüksek risk", "var(--al2)"], orta: ["Orta risk", "#e0a43a"], dusuk: ["Düşük risk", "var(--good)"] };
/* 16.12.2026 · Karar önerisi (sunucu: oyun.masak_karar_oneri). Öneri bağlayıcı değildir; kararı görevli verir. */
const GV_ONERI = { temiz: ["Temiz", "var(--good)"], ihtar: ["İhtar ver", "#e0a43a"], el_koy: ["El koy", "var(--al2)"], incele: ["Elle incele", "#8fa3d8"] };
function gvOneriKutu(m, v){
  const o = m && m.karar_oneri; if (!o || m.durum !== "yeni") return "";
  const k = GV_ONERI[o.karar] || GV_ONERI.incele;
  const uygula = o.karar !== "incele" && !(m.benimle_ilgili && !(v && v.yonetici));
  return `<div class="gv-oneri" style="margin-top:10px;padding:11px 12px;border-radius:12px;border:1px solid ${k[1]};border-left-width:4px;background:rgba(255,255,255,.03)">
    <div style="display:flex;justify-content:space-between;gap:8px;align-items:baseline;flex-wrap:wrap"><b style="font-size:15.5px">Karar önerisi: <span style="color:${k[1]}">${e(o.baslik || k[0])}</span></b><span class="kucuk">güven: ${e(o.guven || "düşük")}</span></div>
    ${(o.gerekce || []).length ? `<ul style="margin:6px 0 0;padding-left:18px;font-size:14.5px;line-height:1.45">${o.gerekce.map(x => `<li style="overflow-wrap:anywhere">${e(x)}</li>`).join("")}</ul>` : ""}
    ${(o.adimlar || []).length ? `<div class="kucuk" style="margin-top:8px;font-weight:700">Karar vermeden önce bak:</div><ul style="margin:2px 0 0;padding-left:18px;font-size:14px;line-height:1.45;color:var(--mut)">${o.adimlar.map(x => `<li style="overflow-wrap:anywhere">${e(x)}</li>`).join("")}</ul>` : ""}
    ${uygula ? `<button class="btn ikinci" style="margin-top:10px" data-gvoneri="${m.id}">Öneriyi uygula: ${e(o.baslik || k[0])}</button>` : ""}</div>`;
}
function gvOneriUygula(id){
  const m = ((GV.masak || {}).kayitlar || []).find(x => x.id === id), o = m && m.karar_oneri; if (!o) return;
  if (o.karar === "temiz") return masakGonder(id, "temiz", null, "Öneriye göre temiz: " + (o.gerekce || []).join(" ").slice(0, 300));
  masakKarar(id, o.karar, { tutar: o.tutar, not: (o.gerekce || []).join(" ") });
}
function gvRiskCip(r){
  if (!r) return "";
  const k = GV_RISK[r.seviye] || GV_RISK.dusuk;
  return `<div style="margin-top:8px"><span class="rozet" style="border-color:${k[1]};color:${k[1]}">${k[0]} · ${fmt(r.puan)}/100</span>${(r.nedenler || []).length ? `<span class="kucuk" style="display:block;margin-top:4px;overflow-wrap:anywhere">${r.nedenler.map(e).join(" · ")}</span>` : ""}</div>`;
}
async function masakUstlen(id, birak){
  try { await API.rpc("masak_ustlen", { p_id: id, p_birak: !!birak }); toast(birak ? "Dosya bırakıldı." : "Dosya sende. 30 dakika boyunca başkası karar veremez."); masakEkrani(); }
  catch (err) { toast(hataCevir(err.message), true); }
}
function masakGeriAl(id){
  const m = ((GV.masak || {}).kayitlar || []).find(x => x.id === id) || {};
  const md = modal(`<h3 style="font-size:19px;font-weight:800">Kararı geri al</h3>
    <p class="alt" style="margin-top:6px">#${id} · ${e(m.kad || "")} · ${e(GV_DURUM[m.durum] || "")}${m.el_koyulan ? ". El konulan " + gvTL(m.el_koyulan) + " oyuncuya iade edilir, hazineden düşülür ve oyuncuya bildirim gider" : ""}.</p>
    <div class="alan"><label for="gvGSonuc">Dosya ne olsun?</label><select id="gvGSonuc" ${GV_ALAN}><option value="yeni">Yeniden incelensin</option><option value="temiz">Temiz olarak kapansın</option></select></div>
    <div class="alan"><label for="gvGNot">Neden (en az 10 karakter)</label><textarea id="gvGNot" ${GV_ALAN} rows="3" maxlength="300"></textarea></div>
    <button class="btn tehlike" id="gvGOnay">Geri al</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvGOnay", md).onclick = async () => {
    const n = $("#gvGNot", md).value.trim(); if (n.length < 10) { toast("Neden en az 10 karakter olmalı.", true); return; }
    try { const r = await API.rpc("masak_geri_al", { p_id: id, p_not: n, p_sonuc: $("#gvGSonuc", md).value }); modalKapat(); toast(+r.iade ? gvTL(r.iade) + " iade edildi." : "Karar geri alındı."); masakEkrani(); }
    catch (err) { toast(hataCevir(err.message), true); }
  };
}
async function masakRiskEkrani(){
  yukleniyor("Risk listesi");
  try {
    const v = await API.rpc("masak_riskli");
    iskelet("Risk listesi", `
      <div class="kart"><h2>En riskli oyuncular</h2><p class="alt">Son 30 günde MASAK'a konu olan oyuncular puanlanır: açık dosyalar, ihtar ve el koyma geçmişi, aynı cihazdaki hesaplar, yeni hesap, takipteki kredi, aktarım hacmi. 30 puan ve üstü listelenir.</p></div>
      ${(v.liste || []).map(x => `<div class="kart"><div style="display:flex;justify-content:space-between;gap:8px;align-items:flex-start"><div style="min-width:0"><b style="overflow-wrap:anywhere">${e(x.ad_soyad || x.kad)}</b><div class="kucuk">${e(x.kad)}${x.kapali ? " · hesap kapalı" : ""}</div></div><b style="flex:none">${gvTL((+x.cuzdan || 0) + (+x.banka || 0))}</b></div>
        ${gvRiskCip(x.risk)}
        <div class="vit-dugme" style="margin-top:8px"><button class="btn ikinci yarim" data-gvmali="${gvAttr(x.kad)}">Mali dosya</button><button class="btn ikinci yarim" data-gvizi="${gvAttr(x.kad)}">Para izi</button></div></div>`).join("") || '<div class="kart"><p class="alt">Şu an riskli görünen oyuncu yok.</p></div>'}`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
    ic.querySelectorAll("[data-gvizi]").forEach(b => b.onclick = () => ekranAc(() => masakParaIzi(b.dataset.gvizi)));
  } catch (err) { gvHata("Risk listesi", err); }
}
async function masakAglarEkrani(gun){
  GV.agGun = gun || GV.agGun || 7;
  yukleniyor("Para ağları");
  try {
    const v = await API.rpc("masak_aglar", { p_gun: GV.agGun });
    iskelet("Para ağları", `
      <div class="kart"><h2>Aralarında para dolaşan gruplar</h2><p class="alt">Birbirine ${gvTL(v.alt)} ve üstü para gönderen oyuncular zincir hâlinde birleştirilir; 3 ve daha fazla kişilik gruplar hacme göre sıralanır. Karşılıklı gidip gelen para ve yeni/kapalı hesaplar en önemli işarettir. Arkadaş grupları da burada çıkabilir; karar vermeden önce mali dosyalara bak.</p></div>
      <div class="segment" style="margin-bottom:10px">${[1, 7, 30].map(g => `<button class="${v.gun === g ? "aktif" : ""}" data-gvg="${g}">${g === 1 ? "24 saat" : g + " gün"}</button>`).join("")}</div>
      ${(v.aglar || []).map((a, i) => `<div class="kart"><div style="display:flex;justify-content:space-between;gap:8px"><b>Ağ ${i + 1} · ${fmt(a.uye_sayisi)} kişi</b><b style="flex:none">${gvTL(a.toplam)}</b></div>
        <div class="kucuk">${fmt(a.aktarim)} aktarım · ${fmt(a.karsilikli)} karşılıklı bağ${+a.yeni_hesap ? ` · <span style="color:var(--al2)">${fmt(a.yeni_hesap)} yeni hesap</span>` : ""}${+a.kapali ? ` · <span style="color:var(--al2)">${fmt(a.kapali)} kapalı hesap</span>` : ""}</div>
        <div style="display:flex;flex-wrap:wrap;gap:6px;margin-top:8px">${(a.uyeler || []).map(u => `<button class="rozet ${u.yeni || u.kapali ? "kirmizi" : ""}" style="padding:8px 10px;min-height:40px" data-gvmali="${gvAttr(u.kad)}">${e(u.kad)} · ${gvTL(u.hacim)}</button>`).join("")}${a.uye_sayisi > (a.uyeler || []).length ? `<span class="kucuk" style="align-self:center">+${fmt(a.uye_sayisi - a.uyeler.length)} kişi daha</span>` : ""}</div>
        <details style="margin-top:8px"><summary class="kucuk" style="cursor:pointer;min-height:32px">En büyük bağlar</summary>${(a.baglar || []).map(b => `<div class="kv"><span style="min-width:0;overflow-wrap:anywhere">${e(b.a)} ${+b.ab && +b.ba ? "⇄" : +b.ab ? "→" : "←"} ${e(b.b)}<span class="kucuk" style="display:block">${fmt(b.n)} aktarım</span></span><b style="flex:none;text-align:right">${+b.ab ? `<span style="display:block">→ ${gvTL(b.ab)}</span>` : ""}${+b.ba ? `<span style="display:block">← ${gvTL(b.ba)}</span>` : ""}</b></div>`).join("")}</details></div>`).join("") || '<div class="kart"><p class="alt">Bu dönemde 3 kişiyi aşan bir para ağı yok.</p></div>'}`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvg]").forEach(b => b.onclick = () => masakAglarEkrani(+b.dataset.gvg));
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
  } catch (err) { gvHata("Para ağları", err); }
}
async function masakParaIzi(kad, yon){
  GV.iziYon = yon || GV.iziYon || "cikis";
  yukleniyor("Para izi");
  try {
    const v = await API.rpc("masak_para_izi", { p_kad: kad, p_gun: GV.maliGun || 7, p_yon: GV.iziYon }), k = v.kenarlar || [];
    const AD = v.yon === "cikis" ? ["Doğrudan gönderdikleri", "Onların gönderdikleri (2. halka)", "3. halka"] : ["Doğrudan aldıkları", "Onlara gelenler (2. halka)", "3. halka"];
    iskelet("Para izi", `
      <div class="kart"><h2 style="overflow-wrap:anywhere">${e(v.kad)}</h2><p class="alt">Son ${fmt(v.gun)} günde paranın üç halka boyunca izlediği yol (${gvTL(v.alt)} ve üstü). "Geri dönüş" paranın çıktığı gruba döndüğünü gösterir.</p></div>
      <div class="segment" style="margin-bottom:10px"><button class="${v.yon === "cikis" ? "aktif" : ""}" data-gvy="cikis">Para nereye gitti</button><button class="${v.yon === "giris" ? "aktif" : ""}" data-gvy="giris">Para nereden geldi</button></div>
      ${[1, 2, 3].map(s => { const l = k.filter(x => x.seviye === s); return l.length ? `<div class="kart"><h2>${AD[s - 1]}</h2>${l.map(x => { const h = v.yon === "cikis" ? x.alici : x.gonderen; return `<div class="kv" style="align-items:flex-start"><span style="min-width:0"><span class="kucuk" style="display:block;overflow-wrap:anywhere">${e(x.gonderen)} → ${e(x.alici)}</span><button class="rozet" style="padding:8px 10px;min-height:40px;margin-top:4px" data-gvmali="${gvAttr(h)}">${e(h)}</button>${x.geri_donus ? ` <span class="rozet kirmizi">geri dönüş</span>` : ""}${x.yeni_hesap ? ` <span class="rozet kirmizi">yeni hesap</span>` : ""}${x.kapali ? ` <span class="rozet kirmizi">kapalı</span>` : ""}${x.bagli ? ` <span class="rozet kirmizi">aynı cihaz</span>` : ""}<span class="kucuk" style="display:block;margin-top:4px">${fmt(x.adet)} aktarım · son ${tarihSaat(x.son)}</span></span><b style="flex:none">${gvTL(x.tutar)}</b></div>`; }).join("")}</div>` : ""; }).join("") || '<div class="kart"><p class="alt">Bu dönemde izlenecek aktarım yok.</p></div>'}`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvy]").forEach(b => b.onclick = () => masakParaIzi(kad, b.dataset.gvy));
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
  } catch (err) { gvHata("Para izi", err); }
}
function masakKarar(id, karar, on){
  const m = ((GV.masak || {}).kayitlar || []).find(x => x.id === id) || {};
  if (karar === "temiz") return masakGonder(id, karar, null, null);
  const elde = (+m.para || 0) + (+m.banka || 0);
  const md = modal(`<h3 style="font-size:19px;font-weight:800">${karar === "ihtar" ? "İhtar ver" : "Paraya el koy"}</h3>
    <p class="alt" style="margin-top:6px">${e(m.kad || "")} · ${e(gvTurAd(m))}. Oyuncuya gerekçeyle bildirim gider${karar === "el_koy" ? "; para hazineye aktarılır ve karar herkese açık listede görünür. Önce cüzdandan, yetmezse banka vadesiz hesabından alınır" : ""}.</p>
    ${karar === "el_koy" ? `<div class="alan"><label for="gvTutar">El konulacak tutar (₺) · cüzdanında ${gvTL(m.para)}${+m.banka ? ", bankada " + gvTL(m.banka) : ""}</label><input id="gvTutar" ${GV_ALAN} type="number" inputmode="numeric" min="1" step="1000" value="${Math.round(Math.min(on && +on.tutar > 0 ? +on.tutar : (+m.tutar || elde), elde))}"></div>${on && +on.tutar > elde ? `<p class="pz-not" style="color:var(--al2)">Önerilen tutar ${gvTL(on.tutar)}; hesapta yalnız ${gvTL(elde)} var.</p>` : ""}` : ""}
    <div class="alan"><label for="gvNot">Gerekçe (en az 10 karakter, oyuncu görür)</label><textarea id="gvNot" ${GV_ALAN} rows="${on && on.not ? 6 : 3}" maxlength="1000">${on && on.not ? e(String(on.not).slice(0, 1000)) : ""}</textarea></div>
    ${on && on.not ? `<p class="pz-not">Gerekçe öneriden dolduruldu; oyuncu bu metni görür, göndermeden önce düzenleyebilirsin.</p>` : ""}
    <button class="btn ${karar === "el_koy" ? "tehlike" : ""}" id="gvOnay">${karar === "ihtar" ? "İhtarı gönder" : "El koy"}</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvOnay", md).onclick = () => { const n = $("#gvNot", md).value.trim(); if (n.length < 10) { toast("Gerekçe en az 10 karakter olmalı.", true); return; } modalKapat(); masakGonder(id, karar, karar === "el_koy" ? Math.round(+$("#gvTutar", md).value || 0) : null, n); };
}
async function masakGonder(id, karar, tutar, not){
  try { const r = await API.rpc("admin_masak_karar", { p_id: id, p_karar: karar, p_tutar: tutar, p_not: not }); toast(r && r.cift_onay ? r.cift_onay : "Karar kaydedildi."); masakEkrani(); }
  catch (err) { toast(hataCevir(err.message), true); }
}
function masakDosyaAc(kad){
  const md = modal(`<h3 style="font-size:19px;font-weight:800">MASAK dosyası aç</h3>
    <p class="alt" style="margin-top:6px">Sistemin yakalamadığı şüpheli bir durumu kendin kaydet. Dosya "İncelenmedi" listesine düşer; sonra temiz, ihtar ya da el koyma kararı verilir.</p>
    <div class="alan"><label for="gvDKad">Oyuncu (kullanıcı adı)</label><input id="gvDKad" ${GV_ALAN} maxlength="40" autocomplete="off" value="${gvAttr(kad || "")}"></div>
    <div class="alan"><label for="gvDKarsi">Karşı taraf (varsa, kullanıcı adı)</label><input id="gvDKarsi" ${GV_ALAN} maxlength="40" autocomplete="off"></div>
    <div class="alan"><label for="gvDTutar">Şüpheli tutar (₺, isteğe bağlı)</label><input id="gvDTutar" ${GV_ALAN} type="number" inputmode="numeric" min="0" step="1000"></div>
    <div class="alan"><label for="gvDNot">Şüphe nedeni (en az 15 karakter)</label><textarea id="gvDNot" ${GV_ALAN} rows="4" maxlength="600" placeholder="Ne gördün, hangi işlem, neden şüpheli?"></textarea></div>
    <button class="btn altin" id="gvDOnay">Dosyayı aç</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvDOnay", md).onclick = async () => {
    const k = $("#gvDKad", md).value.trim(), n = $("#gvDNot", md).value.trim(), ks = $("#gvDKarsi", md).value.trim(), tt = Math.round(+$("#gvDTutar", md).value || 0);
    if (!k) { toast("Oyuncunun kullanıcı adını yaz.", true); return; }
    if (n.length < 15) { toast("Şüphe nedeni en az 15 karakter olmalı.", true); return; }
    try { await API.rpc("masak_dosya_ac", { p_kad: k, p_aciklama: n, p_tutar: tt > 0 ? tt : null, p_karsi: ks || null }); modalKapat(); toast("Dosya açıldı."); GV.masakDurum = "yeni"; GV.masakTur = null; GV.masakAra = null; GV.masakOff = 0; masakEkrani(); }
    catch (err) { toast(hataCevir(err.message), true); }
  };
}
function masakMaliSor(){
  const md = modal(`<h3 style="font-size:19px;font-weight:800">Mali dosya sorgula</h3>
    <p class="alt" style="margin-top:6px">Bir oyuncunun para giriş-çıkışlarını, en çok para alıp verdiği kişileri ve varlıklarını gör.</p>
    <div class="alan"><label for="gvMKad">Oyuncu (kullanıcı adı)</label><input id="gvMKad" ${GV_ALAN} maxlength="40" autocomplete="off"></div>
    <button class="btn altin" id="gvMOnay">Dosyayı getir</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvMOnay", md).onclick = () => { const k = $("#gvMKad", md).value.trim(); if (!k) { toast("Kullanıcı adını yaz.", true); return; } modalKapat(); ekranAc(() => masakMaliDosya(k)); };
}
function masakDondur(kad, sonra){
  const tek = +((GV.masak || {}).mali_sinir || {}).tek || 0, sec = [6, 24, 48, 72].filter(s => !tek || s <= tek);
  const md = modal(`<h3 style="font-size:19px;font-weight:800">Para çıkışını durdur</h3>
    <p class="alt" style="margin-top:6px">${e(kad)} bu sürede cüzdanından, banka hesaplarından ve yönettiği işletme kasalarından para çıkaramaz; gelen ödemeler sürer. İnceleme bitene kadar paranın kaçırılmasını önler. Oyuncuya gerekçeyle bildirim gider.</p>
    <div class="alan"><label for="gvSSaat">Süre</label><select id="gvSSaat" ${GV_ALAN}>${(sec.length ? sec : [6]).map(s => `<option value="${s}" ${s === 24 ? "selected" : ""}>${s} saat</option>`).join("")}</select></div>
    <div class="alan"><label for="gvSNot">Gerekçe (en az 10 karakter, oyuncu görür)</label><textarea id="gvSNot" ${GV_ALAN} rows="3" maxlength="500"></textarea></div>
    <button class="btn tehlike" id="gvSOnay">Durdur</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvSOnay", md).onclick = async () => {
    const n = $("#gvSNot", md).value.trim(); if (n.length < 10) { toast("Gerekçe en az 10 karakter olmalı.", true); return; }
    try { await API.rpc("mod_kisit_uygula", { p_kad: kad, p_kod: "mali", p_saat: +$("#gvSSaat", md).value, p_gerekce: n, p_kanit: null }); modalKapat(); toast("Para çıkışı durduruldu."); (sonra || masakEkrani)(); }
    catch (err) { toast(hataCevir(err.message), true); }
  };
}
function masakEsik(){
  const a = (GV.masak || {}).ayar || {};
  const satir = (id, ad, deger, not) => `<div class="alan"><label for="${id}">${ad}</label><input id="${id}" ${GV_ALAN} type="number" inputmode="numeric" min="10000" step="10000" value="${Math.round(+deger || 0)}"><span class="kucuk" style="display:block;margin-top:4px">${not}</span></div>`;
  const md = modal(`<h3 style="font-size:19px;font-weight:800">MASAK eşikleri</h3>
    <p class="alt" style="margin-top:6px">Bu tutarların üstündeki hareketler MASAK'a kaydedilir; yalnız risk puanı yüksek olanlar dosya olur. Rakamlar enflasyonla birlikte yükselir.</p>
    ${satir("gvE1", "24 saatte gelir (₺)", a.masak_servet_esik, "Ani servet artışı")}
    ${satir("gvE2", "Tek seferde transfer (₺)", a.masak_havale_esik, "Havale, hediye, banka içi havale. Diğer aktarım kuralları bu rakama oranlıdır.")}
    ${satir("gvE3", "Şirket / emlak devri (₺)", a.masak_devir_esik, "Büyük bedelli devir")}
    ${satir("gvE4", "Parti kasasından harcama (₺)", a.parti_masak_esik, "Büyük parti harcaması")}
    <button class="btn altin" id="gvEOnay">Kaydet</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvEOnay", md).onclick = async () => {
    try { await API.rpc("masak_ayar_kaydet", { p_servet: +$("#gvE1", md).value, p_havale: +$("#gvE2", md).value, p_devir: +$("#gvE3", md).value, p_parti: +$("#gvE4", md).value }); modalKapat(); toast("Eşikler kaydedildi."); masakEkrani(); }
    catch (err) { toast(hataCevir(err.message), true); }
  };
}
async function masakMaliDosya(kad, gun){
  GV.maliKad = kad; GV.maliGun = gun || GV.maliGun || 7;
  yukleniyor("Mali dosya");
  try {
    const [d] = await Promise.all([API.rpc("masak_mali_dosya", { p_kad: kad, p_gun: GV.maliGun }), gvIncYukle()]), t = d.toplam || {};
    const D_AD = { yeni: "İncelenmedi", temiz: "Temiz", ihtar: "İhtar", el_koyuldu: "El konuldu", izleme: "İzleme kaydı" };
    iskelet("Mali dosya", `
      <div class="kart"><h2 style="overflow-wrap:anywhere">${e(d.ad_soyad || d.kad)}</h2>
        <p class="alt">${e(d.kad)}${d.parti ? " · " + e(d.parti) : ""} · kayıt ${tarihSaat(d.olusturma)}${d.son_gorulme ? " · son görülme " + tarihSaat(d.son_gorulme) : ""}</p>
        ${gvRiskCip(d.risk)}
        ${d.kapali ? `<p class="pz-not" style="color:var(--al2)">Hesap kapalı.</p>` : ""}${d.dondurulmus ? `<p class="pz-not" style="color:var(--al2)">Para çıkışı şu an durdurulmuş.</p>` : ""}${d.kredi_takip ? `<p class="pz-not" style="color:var(--al2)">Kredi borcu takipte.</p>` : ""}
        <div class="kv"><span>Cüzdan</span><b>${gvTL(d.cuzdan)}</b></div>
        <div class="kv"><span>Devlet bankası (vadesiz / toplam)</span><b>${gvTL(d.banka_vadesiz)} / ${gvTL(d.banka_toplam)}</b></div>
        ${+d.ozel_banka ? `<div class="kv"><span>Oyuncu bankalarında</span><b>${gvTL(d.ozel_banka)}</b></div>` : ""}
        <div class="kv"><span>Kredi borcu</span><b style="${+d.kredi_borc ? "color:var(--al2)" : ""}">${gvTL(d.kredi_borc)}</b></div>
        <div class="vit-dugme" style="margin-top:10px">${gvInc(d.kad) ? `<button class="btn altin yarim" data-gvincid="${gvInc(d.kad)}">İnceleme dosyası</button>` : `<button class="btn altin yarim" data-gvinc="${gvAttr(d.kad)}">İncelemeye al</button>`}<button class="btn ikinci yarim" id="gvMDosya">Dosya aç</button><button class="btn ikinci yarim" id="gvMIzi">Para izi</button>${!d.dondurulmus && ((GV.masak || {}).mali_sinir || {}).var ? `<button class="btn tehlike yarim" id="gvMDon">Para çıkışını durdur</button>` : ""}${typeof oyuncuKart === "function" ? `<button class="btn ikinci yarim" id="gvMKart">Oyuncu kartı</button>` : ""}</div></div>
      <div class="segment" style="margin-bottom:10px">${[1, 7, 30].map(g => `<button class="${d.gun === g ? "aktif" : ""}" data-gvg="${g}">${g === 1 ? "24 saat" : g + " gün"}</button>`).join("")}</div>
      <div class="kart"><h2>Para akışı</h2>
        <div class="pz-grid"><span><small>Giren</small><b style="color:var(--good)">${gvTL(t.giris)}</b></span><span><small>Çıkan</small><b style="color:var(--al2)">${gvTL(t.cikis)}</b></span><span><small>Hareket</small><b>${fmt(t.adet || 0)}</b></span></div>
        <div style="margin-top:10px">${(d.kalemler || []).map(x => `<div class="kv"><span>${e(GV_KALEM[x.tur] || x.tur)}<span class="kucuk" style="display:block">${fmt(x.adet)} hareket</span></span><b>${+x.giris ? `<span style="color:var(--good)">+${gvTL(x.giris)}</span>` : ""}${+x.giris && +x.cikis ? " / " : ""}${+x.cikis ? `<span style="color:var(--al2)">−${gvTL(x.cikis)}</span>` : ""}</b></div>`).join("") || '<p class="alt">Bu dönemde hareket yok.</p>'}</div></div>
      <div class="kart"><h2>Para alıp verdiği kişiler</h2><p class="alt">Havale ve hediyeler. Düğmeyle o kişinin dosyasına geç.</p>
        ${(d.karsi_taraflar || []).map(x => `<div class="kv" style="align-items:flex-start"><span style="min-width:0"><button class="rozet" style="padding:8px 10px;min-height:40px" data-gvmali="${gvAttr(x.kad)}">${e(x.kad)}</button>${x.bagli ? ` <span class="rozet kirmizi">aynı cihaz</span>` : ""}${x.yeni ? ` <span class="rozet kirmizi">yeni hesap</span>` : ""}<span class="kucuk" style="display:block;margin-top:4px">${fmt(x.adet)} aktarım</span></span>
          <b style="text-align:right;flex:none">${+x.gonderdi ? `<span style="color:var(--al2);display:block">gönderdi ${gvTL(x.gonderdi)}</span>` : ""}${+x.aldi ? `<span style="color:var(--good);display:block">aldı ${gvTL(x.aldi)}</span>` : ""}</b></div>`).join("") || '<p class="alt">Bu dönemde oyuncular arası aktarım yok.</p>'}</div>
      ${(d.sirketler || []).length ? `<div class="kart"><h2>Yönettiği şirketler</h2>${d.sirketler.map(s => `<div class="kv"><span>${e(s.ad)}<span class="kucuk" style="display:block">${e(s.sektor || "")} · sermaye ${gvTL(s.sermaye)}</span></span><b>kasa ${gvTL(s.kasa)}</b></div>`).join("")}</div>` : ""}
      ${(d.bagli || []).length ? `<div class="kart"><h2>Aynı cihazdaki hesaplar</h2>${d.bagli.map(b => `<div class="kv"><span><button class="rozet" style="padding:8px 10px;min-height:40px" data-gvmali="${gvAttr(b.kad)}">${e(b.kad)}</button>${b.kapali ? ` <span class="rozet kirmizi">kapalı</span>` : ""}</span><b class="kucuk">${tarihSaat(b.olusturma)}</b></div>`).join("")}</div>` : ""}
      <div class="kart"><h2>Büyük hareketler</h2><p class="alt">10.000 ₺ ve üstü, en büyük 25 hareket.</p>
        ${(d.buyuk_hareketler || []).map(h => `<div class="kv"><span style="min-width:0;overflow-wrap:anywhere">${e(GV_KALEM[h.tur] || h.tur)} · ${e(h.aciklama || "")}<span class="kucuk" style="display:block">${tarihSaat(h.zaman)}</span></span><b style="flex:none;color:${+h.tutar >= 0 ? "var(--good)" : "var(--al2)"}">${+h.tutar >= 0 ? "+" : "−"}${gvTL(Math.abs(h.tutar))}</b></div>`).join("") || '<p class="alt">Yok.</p>'}</div>
      <div class="kart"><h2>MASAK geçmişi</h2>${(d.masak || []).map(x => `<div class="kv" style="align-items:flex-start"><span style="min-width:0;overflow-wrap:anywhere"><b>${e(x.tur_ad)}</b>${x.taraf === "karsi" ? " (karşı taraf)" : ""}<span class="kucuk" style="display:block">#${x.id} · ${tarihSaat(x.zaman)} · ${e(x.aciklama || "")}</span></span><b style="flex:none;text-align:right">${D_AD[x.durum] || e(x.durum)}${x.el_koyulan ? `<span class="kucuk" style="display:block">${gvTL(x.el_koyulan)}</span>` : ""}</b></div>`).join("") || '<p class="alt">Kayıt yok.</p>'}</div>`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvg]").forEach(b => b.onclick = () => masakMaliDosya(kad, +b.dataset.gvg));
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
    if ($("#gvMDosya")) $("#gvMDosya").onclick = () => masakDosyaAc(d.kad);
    if ($("#gvMIzi")) $("#gvMIzi").onclick = () => ekranAc(() => masakParaIzi(d.kad));
    if ($("#gvMDon")) $("#gvMDon").onclick = () => masakDondur(d.kad, () => masakMaliDosya(d.kad));
    if ($("#gvMKart")) $("#gvMKart").onclick = () => oyuncuKart(d.kad);
    gvIncBagla(ic, () => masakMaliDosya(d.kad));
  } catch (err) { gvHata("Mali dosya", err); }
}

/* ---------------- MASAK oyuncu incelemesi (02.12.2026: "İncelemeye al", İncelemede sekmesi, yakın takip) ---------------- */
const GV_INC_KAYNAK = { cuzdan: ["Cüzdan", "#5aa9e6"], banka: ["Banka", "#8f7ae8"], ozel_banka: ["Oyuncu bankası", "#c58be8"], devir: ["Devir", "#e0a43a"] };
const GV_INC_KAYIT = { ac: "İncelemeye aldı", not: "Not", mesaj: "Oyuncuya mesaj", dondur: "Para çıkışını durdurdu", ihtar: "İhtar verdi", el_koy: "Paraya el koydu", oneri: "El koyma önerdi (ikinci imza bekliyor)", kapat: "İncelemeyi kapattı", yeniden_ac: "Yeniden açtı" };
function gvInc(kad){ return kad && GV.inc ? GV.inc[String(kad).toLowerCase()] || null : null; }
async function gvIncYukle(){
  try {
    const r = await API.rpc("masak_incele_liste", { p_durum: "acik" });
    GV.inc = {}; (r.kayitlar || []).forEach(x => { GV.inc[String(x.kad).toLowerCase()] = x.id; });
    GV.incSay = +r.acik_sayi || 0; GV.incKapali = +r.kapali_sayi || 0;
    return r;
  } catch (_) { GV.inc = GV.inc || {}; return null; }
}
function gvSekmeHtml(){
  const k = GV.masakSekme === "inceleme" ? "inceleme" : "dosya";
  return `<div class="segment" style="margin-bottom:10px"><button class="${k === "dosya" ? "aktif" : ""}" data-gvsek="dosya">Şüpheli işlemler</button><button class="${k === "inceleme" ? "aktif" : ""}" data-gvsek="inceleme">İncelemede (${fmt(GV.incSay || 0)})</button></div>`;
}
function gvIncBagla(ic, sonra){
  ic.querySelectorAll("[data-gvsek]").forEach(b => b.onclick = () => { GV.masakSekme = b.dataset.gvsek; masakEkrani(); });
  ic.querySelectorAll("[data-gvinc]").forEach(b => b.onclick = () => masakIncelemeyeAl(b.dataset.gvinc, sonra));
  ic.querySelectorAll("[data-gvincid]").forEach(b => b.onclick = () => ekranAc(() => masakIncelemeDosyasi(+b.dataset.gvincid)));
}
function masakIncelemeyeAl(kad, sonra){
  const md = modal(`<h3 style="font-size:19px;font-weight:800">İncelemeye al</h3>
    <p class="alt" style="margin-top:6px">${kad ? `<b>${e(kad)}</b> ` : ""}MASAK incelemesine alınır: yaptığı para hareketleri, devirleri ve MASAK dosyaları tek ekranda yan yana gelir; Finans Masası onu yakından izler. Oyuncuya kendiliğinden bildirim gitmez. İnceleme sırasında mesaj gönderebilir, para çıkışını durdurabilir, ihtar verebilir ya da paraya el koyabilirsin.</p>
    ${kad ? "" : `<div class="alan"><label for="gvIKad">Oyuncu (kullanıcı adı)</label><input id="gvIKad" ${GV_ALAN} maxlength="40" autocomplete="off"></div>`}
    <div class="alan"><label for="gvINeden">İnceleme nedeni (en az 10 karakter, oyuncu görmez)</label><textarea id="gvINeden" ${GV_ALAN} rows="3" maxlength="400" placeholder="Ne dikkatini çekti? Hangi işlemler izlenecek?"></textarea></div>
    <button class="btn altin" id="gvIOnay">İncelemeye al</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvIOnay", md).onclick = async () => {
    const k = kad || ($("#gvIKad", md).value || "").trim(), n = $("#gvINeden", md).value.trim();
    if (!k) { toast("Oyuncunun kullanıcı adını yaz.", true); return; }
    if (n.length < 10) { toast("İnceleme nedeni en az 10 karakter olmalı.", true); return; }
    try {
      const r = await API.rpc("masak_incele_ac", { p_kad: k, p_neden: n });
      modalKapat(); toast(r.zaten ? `${k} zaten incelemede; dosyası açılıyor.` : `${k} incelemeye alındı.`);
      GV.inc = GV.inc || {}; GV.inc[k.toLowerCase()] = r.id; GV.incSay = (GV.incSay || 0) + (r.zaten ? 0 : 1);
      ekranAc(() => masakIncelemeDosyasi(r.id));
    } catch (err) { toast(hataCevir(err.message), true); }
  };
}
async function masakIncelemeListe(){
  yukleniyor("MASAK");
  try {
    const d = GV.incDurum === "kapali" ? "kapali" : "acik";
    const r = await API.rpc("masak_incele_liste", { p_durum: d });
    if (d === "acik") { GV.inc = {}; (r.kayitlar || []).forEach(x => { GV.inc[String(x.kad).toLowerCase()] = x.id; }); }
    GV.incSay = +r.acik_sayi || 0; GV.incKapali = +r.kapali_sayi || 0;
    iskelet("MASAK", `
      <div class="kart"><div class="pz-bas"><span class="pz-logo">${GV_IKON}</span><div><h2>İncelemedeki oyuncular</h2>
        <p class="alt">MASAK'ın yakından izlediği oyuncular. Dosyaya girince oyuncunun ne yaptığı (havale, hediye, devir, kredi, şirket, banka) tarih sırasıyla, MASAK dosyaları ve görevli kayıtlarıyla yan yana görünür.</p></div></div>
        <div class="vit-dugme" style="margin-top:10px"><button class="btn altin" id="gvIYeni">Oyuncuyu incelemeye al</button></div></div>
      ${gvSekmeHtml()}
      <div class="segment" style="margin-bottom:10px"><button class="${d === "acik" ? "aktif" : ""}" data-gvid="acik">Açık (${fmt(GV.incSay)})</button><button class="${d === "kapali" ? "aktif" : ""}" data-gvid="kapali">Kapanan (${fmt(GV.incKapali)})</button></div>
      ${(r.kayitlar || []).map(x => `<div class="kart"><div style="display:flex;justify-content:space-between;gap:8px;align-items:flex-start"><div style="min-width:0"><b style="overflow-wrap:anywhere">${e(x.ad_soyad || x.kad)}</b>
          <div class="kucuk">${e(x.kad)} · #${x.id} · ${e(x.acan || "")} · ${tarihSaat(x.acilis)}</div></div>${+x.yeni_hareket && d === "acik" ? `<span class="rozet" style="flex:none;border-color:#e0a43a;color:#e0a43a">${fmt(x.yeni_hareket)} yeni hareket</span>` : ""}</div>
        ${gvRiskCip(x.risk)}
        <p style="margin-top:8px;font-size:14.5px;white-space:pre-line;overflow-wrap:anywhere">${e(x.neden)}</p>
        ${x.dondurulmus ? `<p class="pz-not" style="color:var(--al2)">Para çıkışı durdurulmuş.</p>` : ""}${x.kapali ? `<p class="pz-not" style="color:var(--al2)">Hesap kapalı.</p>` : ""}
        <div class="kv"><span>Cüzdan / banka vadesiz</span><b>${gvTL(x.para)} / ${gvTL(x.banka)}</b></div>
        <div class="kv"><span>Son 24 saat</span><b>${fmt((x.h24 || {}).adet || 0)} hareket · <span style="color:var(--good)">+${gvTL((x.h24 || {}).giris)}</span> / <span style="color:var(--al2)">−${gvTL((x.h24 || {}).cikis)}</span></b></div>
        ${+x.acik_dosya ? `<div class="kv"><span>Açık MASAK dosyası</span><b>${fmt(x.acik_dosya)}</b></div>` : ""}
        ${d === "kapali" ? `<p class="pz-not">Kapandı ${tarihSaat(x.kapanis)} · ${e(x.sonuc || "")}</p>` : ""}
        <div class="vit-dugme" style="margin-top:8px"><button class="btn altin" data-gvincid="${x.id}">İnceleme dosyası</button></div></div>`).join("")
        || `<div class="kart"><p class="alt">${d === "acik" ? "Şu an incelemede oyuncu yok. Şüpheli işlem kartlarından, mali dosyadan ya da oyuncu kartından \"İncelemeye al\" diyebilirsin." : "Kapanan inceleme yok."}</p></div>`}`, { geri: true });
    const ic = $("#icerik") || document;
    ic.querySelectorAll("[data-gvid]").forEach(b => b.onclick = () => { GV.incDurum = b.dataset.gvid; masakIncelemeListe(); });
    if ($("#gvIYeni")) $("#gvIYeni").onclick = () => masakIncelemeyeAl(null, masakIncelemeListe);
    gvIncBagla(ic, masakIncelemeListe);
  } catch (err) { gvHata("MASAK", err); }
}
function gvIncSatir(h){
  const k = GV_INC_KAYNAK[h.kaynak] || ["Hareket", "var(--muted)"], art = +h.tutar >= 0;
  const ad = h.kaynak === "cuzdan" || h.kaynak === "banka" ? (GV_KALEM[h.tur] || (h.kaynak === "banka" ? ({ vadesiz: "Vadesiz", vadeli: "Vadeli", kredi: "Kredi" }[h.tur] || h.tur) : h.tur)) : k[0];
  return `<div class="kv" style="align-items:flex-start"><span style="min-width:0;overflow-wrap:anywhere"><span class="rozet" style="border-color:${k[1]};color:${k[1]};padding:2px 8px;font-size:12.5px">${e(k[0])}</span> <b>${e(ad || "")}</b>
      <span style="display:block;font-size:14.5px;margin-top:2px">${e(h.aciklama || "")}${h.karsi ? ` → <button class="rozet" style="padding:4px 8px;min-height:32px" data-gvmali="${gvAttr(h.karsi)}">${e(h.karsi)}</button>` : ""}</span>
      <span class="kucuk" style="display:block">${tarihSaat(h.zaman)}</span></span>
    <b style="flex:none;text-align:right;color:${+h.tutar === 0 ? "inherit" : art ? "var(--good)" : "var(--al2)"}">${+h.tutar === 0 ? "—" : (art ? "+" : "−") + gvTL(Math.abs(h.tutar))}</b></div>`;
}
async function masakIncelemeDosyasi(id){
  if (GV._incSonId !== id) { GV.incOff = 0; GV.incTur = null; GV.incGun = 7; }
  GV._incSonId = id; GV.incGun = GV.incGun || 7; GV.incOff = GV.incOff || 0; if (GV.incTur === undefined) GV.incTur = null;
  yukleniyor("MASAK incelemesi");
  try {
    const [d, a] = await Promise.all([API.rpc("masak_incele_detay", { p_id: id }), API.rpc("masak_incele_akis", { p_id: id, p_gun: GV.incGun, p_offset: GV.incOff, p_tur: GV.incTur })]);
    const o = d.oyuncu || {}, acik = d.durum === "acik", ms = d.mali_sinir || {}, oz = d.ozet7 || {};
    const son = Math.min(+a.toplam || 0, (+a.offset || 0) + (a.kayitlar || []).length);
    const D_AD = { yeni: "İncelenmedi", temiz: "Temiz", ihtar: "İhtar", el_koyuldu: "El konuldu", izleme: "İzleme kaydı" };
    iskelet("MASAK incelemesi", `
      <style>.gv-inc-izgara{display:block}@media(min-width:900px){.gv-inc-izgara{display:grid;grid-template-columns:minmax(0,1.35fr) minmax(0,1fr);gap:14px;align-items:start}}</style>
      <div class="kart"><div class="pz-bas"><span class="pz-logo">${GV_IKON}</span><div style="min-width:0"><h2 style="overflow-wrap:anywhere">${e(o.ad_soyad || o.kad)}</h2>
        <p class="alt">${e(o.kad)}${o.parti ? " · " + e(o.parti) : ""} · kayıt ${tarihSaat(o.olusturma)}${o.son_gorulme ? " · son görülme " + tarihSaat(o.son_gorulme) : ""}</p></div></div>
        <p class="pz-not" style="${acik ? "color:#e0a43a" : ""}">${acik ? `İncelemede · #${d.id} · ${e(d.acan || "")} · ${tarihSaat(d.acilis)}` : `Kapandı · ${e(d.kapatan || "")} · ${tarihSaat(d.kapanis)} · ${e(d.sonuc || "")}`}</p>
        <p style="margin-top:6px;font-size:14.5px;white-space:pre-line;overflow-wrap:anywhere"><b>Neden:</b> ${e(d.neden)}</p>
        ${gvRiskCip(o.risk)}
        ${o.kapali ? `<p class="pz-not" style="color:var(--al2)">Hesap kapalı.</p>` : ""}${o.dondurulmus ? `<p class="pz-not" style="color:var(--al2)">Para çıkışı durdurulmuş${o.dondurma_bitis ? " · " + tarihSaat(o.dondurma_bitis) + " tarihine kadar" : ""}.</p>` : ""}
        <div class="kv"><span>Cüzdan</span><b>${gvTL(o.cuzdan)}</b></div>
        <div class="kv"><span>Devlet bankası (vadesiz / toplam)</span><b>${gvTL(o.banka_vadesiz)} / ${gvTL(o.banka_toplam)}</b></div>
        ${+o.ozel_banka ? `<div class="kv"><span>Oyuncu bankalarında</span><b>${gvTL(o.ozel_banka)}</b></div>` : ""}
        <div class="kv"><span>Kredi borcu</span><b style="${+o.kredi_borc ? "color:var(--al2)" : ""}">${gvTL(o.kredi_borc)}</b></div>
        <div class="kv"><span>Son 7 gün</span><b>${fmt(oz.adet || 0)} hareket · <span style="color:var(--good)">+${gvTL(oz.giris)}</span> / <span style="color:var(--al2)">−${gvTL(oz.cikis)}</span></b></div>
        ${(o.sirketler || []).length ? `<div class="kv" style="align-items:flex-start"><span>Şirketleri</span><b style="text-align:right">${o.sirketler.map(s => `${e(s.ad)} <span class="kucuk">(${e(s.rol)} · kasa ${gvTL(s.kasa)})</span>`).join("<br>")}</b></div>` : ""}
        ${(o.bagli || []).length ? `<div class="kv"><span>Aynı cihazdaki hesaplar</span><b>${o.bagli.map(b => `<button class="rozet kirmizi" style="padding:6px 8px;min-height:36px" data-gvmali="${gvAttr(b)}">${e(b)}</button>`).join(" ")}</b></div>` : ""}
        ${acik ? `<div class="vit-dugme" style="margin-top:10px">
            <button class="btn altin yarim" id="gvIMesaj">Oyuncuya mesaj</button><button class="btn ikinci yarim" id="gvINot">Not ekle</button>
            ${!o.dondurulmus && ms.var ? `<button class="btn tehlike yarim" id="gvIDon">Para çıkışını durdur</button>` : ""}
            <button class="btn altin yarim" id="gvIIhtar">İhtar ver</button><button class="btn tehlike yarim" id="gvIElKoy">Paraya el koy</button></div>` : ""}
        <div class="vit-dugme" style="margin-top:8px"><button class="btn ikinci yarim" data-gvmali="${gvAttr(o.kad)}">Mali dosya</button><button class="btn ikinci yarim" id="gvIIzi">Para izi</button>${typeof oyuncuKart === "function" ? `<button class="btn ikinci yarim" id="gvIKart">Oyuncu kartı</button>` : ""}
          ${acik ? `<button class="btn ikinci yarim" id="gvIKapat">İncelemeyi kapat</button>` : `<button class="btn ikinci yarim" id="gvIYeniden">Yeniden incelemeye al</button>`}</div></div>
      <div class="gv-inc-izgara"><div>
        <div class="kart"><h2>Yaptıkları</h2><p class="alt">Cüzdan, banka, oyuncu bankası hareketleri ve devirleri, en yenisi üstte. Karşı tarafa dokununca onun mali dosyası açılır.</p>
          <div class="segment" style="margin:8px 0">${[1, 7, 30].map(g => `<button class="${+a.gun === g ? "aktif" : ""}" data-gvig="${g}">${g === 1 ? "24 saat" : g + " gün"}</button>`).join("")}</div>
          <div style="display:flex;gap:8px;overflow-x:auto;padding:2px 0 8px;-webkit-overflow-scrolling:touch">
            <button class="rozet ${!GV.incTur ? "yesil" : ""}" style="flex:none;padding:10px 12px;min-height:44px" data-gvit="">Tümü</button>
            ${Object.keys(GV_INC_KAYNAK).map(k => `<button class="rozet ${GV.incTur === k ? "yesil" : ""}" style="flex:none;padding:10px 12px;min-height:44px" data-gvit="${k}">${GV_INC_KAYNAK[k][0]}</button>`).join("")}</div>
          ${(a.kayitlar || []).map(gvIncSatir).join("") || '<p class="alt">Bu dönemde hareket yok.</p>'}
          ${+a.toplam > (a.limit || 50) ? `<div class="kucuk" style="margin:8px 0">Toplam ${fmt(a.toplam)} hareket · ${fmt((+a.offset || 0) + 1)}–${fmt(son)}</div>
            <div class="vit-dugme"><button class="btn ikinci yarim" id="gvIOnce" ${(+a.offset || 0) <= 0 ? "disabled" : ""}>← Daha yeni</button><button class="btn ikinci yarim" id="gvISonra" ${son >= +a.toplam ? "disabled" : ""}>Daha eski →</button></div>` : ""}</div></div>
      <div>
        <div class="kart"><h2>MASAK dosyaları</h2>${(d.dosyalar || []).map(x => `<div class="kv" style="align-items:flex-start"><span style="min-width:0;overflow-wrap:anywhere"><b>${e(x.tur_ad)}</b>${x.taraf === "karsi" ? " (karşı taraf)" : ""}${x.karsi ? " ↔ " + e(x.karsi) : ""}
            <span class="kucuk" style="display:block">#${x.id} · ${tarihSaat(x.zaman)}${x.tutar ? " · " + gvTL(x.tutar) : ""}</span><span style="display:block;font-size:14px">${e(x.aciklama || "")}</span>${x.karar_not ? `<span class="kucuk" style="display:block">Karar: ${e(x.karar_not)}</span>` : ""}</span>
            <b style="flex:none;text-align:right;${x.durum === "yeni" ? "color:#e0a43a" : ""}">${D_AD[x.durum] || e(x.durum)}${x.el_koyulan ? `<span class="kucuk" style="display:block">${gvTL(x.el_koyulan)}</span>` : ""}</b></div>`).join("") || '<p class="alt">Bu oyuncu hakkında MASAK dosyası yok.</p>'}
          ${(d.dosyalar || []).some(x => x.durum === "yeni") ? `<button class="btn ikinci" id="gvIDosyalar" style="margin-top:8px">Açık dosyalara karar ver</button>` : ""}</div>
        <div class="kart"><h2>Para alıp verdiği kişiler (7 gün)</h2>${(d.karsi_taraflar || []).map(x => `<div class="kv" style="align-items:flex-start"><span style="min-width:0"><button class="rozet" style="padding:8px 10px;min-height:40px" data-gvmali="${gvAttr(x.kad)}">${e(x.kad)}</button>${x.bagli ? ` <span class="rozet kirmizi">aynı cihaz</span>` : ""}<span class="kucuk" style="display:block;margin-top:4px">${fmt(x.adet)} işlem</span></span>
            <b style="text-align:right;flex:none">${+x.gonderdi ? `<span style="color:var(--al2);display:block">verdi ${gvTL(x.gonderdi)}</span>` : ""}${+x.aldi ? `<span style="color:var(--good);display:block">aldı ${gvTL(x.aldi)}</span>` : ""}</b></div>`).join("") || '<p class="alt">Bu dönemde oyuncular arası aktarım ya da devir yok.</p>'}</div>
        <div class="kart"><h2>Görevli kayıtları</h2><p class="alt">Notlar, mesajlar ve kararlar. Notları oyuncu görmez.</p>${(d.kayitlar || []).map(k => `<div class="kv" style="align-items:flex-start"><span style="min-width:0;overflow-wrap:anywhere"><b>${e(GV_INC_KAYIT[k.tur] || k.tur)}</b>${k.tutar && k.tur !== "dondur" ? " · " + gvTL(k.tutar) : ""}${k.tur === "dondur" && k.tutar ? " · " + fmt(k.tutar) + " saat" : ""}${k.masak_id ? ` · #${k.masak_id}` : ""}
            ${k.metin ? `<span style="display:block;font-size:14px;white-space:pre-line">${e(k.metin)}</span>` : ""}<span class="kucuk" style="display:block">${e(k.yapan || "")} · ${tarihSaat(k.zaman)}</span></span></div>`).join("") || '<p class="alt">Kayıt yok.</p>'}</div>
      </div></div>`, { geri: true });
    const ic = $("#icerik") || document, yenile = () => masakIncelemeDosyasi(id);
    ic.querySelectorAll("[data-gvig]").forEach(b => b.onclick = () => { GV.incGun = +b.dataset.gvig; GV.incOff = 0; yenile(); });
    ic.querySelectorAll("[data-gvit]").forEach(b => b.onclick = () => { GV.incTur = b.dataset.gvit || null; GV.incOff = 0; yenile(); });
    ic.querySelectorAll("[data-gvmali]").forEach(b => b.onclick = () => ekranAc(() => masakMaliDosya(b.dataset.gvmali)));
    if ($("#gvIOnce")) $("#gvIOnce").onclick = () => { GV.incOff = Math.max(0, (+a.offset || 0) - (a.limit || 50)); yenile(); };
    if ($("#gvISonra")) $("#gvISonra").onclick = () => { GV.incOff = (+a.offset || 0) + (a.limit || 50); yenile(); };
    if ($("#gvIIzi")) $("#gvIIzi").onclick = () => ekranAc(() => masakParaIzi(o.kad));
    if ($("#gvIKart")) $("#gvIKart").onclick = () => oyuncuKart(o.kad);
    if ($("#gvIDosyalar")) $("#gvIDosyalar").onclick = () => { GV.masakSekme = "dosya"; GV.masakDurum = "yeni"; GV.masakTur = null; GV.masakAra = o.kad; GV.masakOff = 0; ekranAc(masakEkrani); };
    if ($("#gvIMesaj")) $("#gvIMesaj").onclick = () => gvIncYazi(id, "mesaj", o.kad, yenile);
    if ($("#gvINot")) $("#gvINot").onclick = () => gvIncYazi(id, "not", o.kad, yenile);
    if ($("#gvIKapat")) $("#gvIKapat").onclick = () => gvIncYazi(id, "kapat", o.kad, yenile);
    if ($("#gvIYeniden")) $("#gvIYeniden").onclick = () => gvIncYazi(id, "yeniden", o.kad, yenile);
    if ($("#gvIDon")) $("#gvIDon").onclick = () => gvIncDondur(id, o.kad, ms, yenile);
    if ($("#gvIIhtar")) $("#gvIIhtar").onclick = () => gvIncKarar(id, "ihtar", o, yenile);
    if ($("#gvIElKoy")) $("#gvIElKoy").onclick = () => gvIncKarar(id, "el_koy", o, yenile);
  } catch (err) { gvHata("MASAK incelemesi", err); }
}
function gvIncYazi(id, tur, kad, sonra){
  const T = {
    mesaj: ["Oyuncuya MASAK mesajı", `${e(kad)} bildirim olarak alır. İmza: MASAK ve görev kodun (kullanıcı adın görünmez). Yalnız gerektiğinde kullan: bilgi ya da belge isteme, uyarı.`, "Mesaj (10-500 karakter, oyuncu görür)", 500, 10, "Gönder", "masak_incele_mesaj", "p_metin", "Mesaj gönderildi."],
    not: ["Not ekle", "Yalnız MASAK görevlileri görür. Gördüğün işlemi, şüpheni ya da sonraki adımı yaz.", "Not (3-600 karakter)", 600, 3, "Kaydet", "masak_incele_not", "p_metin", "Not eklendi."],
    kapat: ["İncelemeyi kapat", "Oyuncu İncelemede listesinden çıkar; dosya ve kayıtlar silinmez, Kapanan sekmesinde durur. Para çıkışı durdurulduysa süresi dolana kadar sürer.", "Sonuç (10-400 karakter)", 400, 10, "Kapat", "masak_incele_kapat", "p_sonuc", "İnceleme kapatıldı."],
    yeniden: ["Yeniden incelemeye al", "Kapanan inceleme aynı dosyayla yeniden açılır.", "Neden (10-400 karakter)", 400, 10, "Yeniden aç", "masak_incele_yeniden_ac", "p_neden", "İnceleme yeniden açıldı."] }[tur];
  const md = modal(`<h3 style="font-size:19px;font-weight:800">${T[0]}</h3><p class="alt" style="margin-top:6px">${T[1]}</p>
    <div class="alan"><label for="gvIY">${T[2]}</label><textarea id="gvIY" ${GV_ALAN} rows="4" maxlength="${T[3]}"></textarea></div>
    <button class="btn altin" id="gvIYOnay">${T[5]}</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvIYOnay", md).onclick = async () => {
    const n = $("#gvIY", md).value.trim(); if (n.length < T[4]) { toast(`En az ${T[4]} karakter yaz.`, true); return; }
    try {
      await API.rpc(T[6], { p_id: id, [T[7]]: n }); modalKapat(); toast(T[8]);
      if (tur === "kapat" && GV.inc) { delete GV.inc[String(kad).toLowerCase()]; GV.incSay = Math.max(0, (GV.incSay || 1) - 1); }
      if (tur === "yeniden") { GV.inc = GV.inc || {}; GV.inc[String(kad).toLowerCase()] = id; GV.incSay = (GV.incSay || 0) + 1; }
      sonra();
    } catch (err) { toast(hataCevir(err.message), true); }
  };
}
function gvIncDondur(id, kad, ms, sonra){
  const tek = +ms.tek || 0, sec = [6, 24, 48, 72].filter(s => !tek || s <= tek);
  const md = modal(`<h3 style="font-size:19px;font-weight:800">Para çıkışını durdur</h3>
    <p class="alt" style="margin-top:6px">${e(kad)} bu sürede cüzdanından, banka hesaplarından ve yönettiği işletme kasalarından para çıkaramaz; gelen ödemeler sürer. İnceleme bitene kadar paranın kaçırılmasını önler. Oyuncuya gerekçeyle bildirim gider.</p>
    <div class="alan"><label for="gvIDS">Süre</label><select id="gvIDS" ${GV_ALAN}>${(sec.length ? sec : [6]).map(s => `<option value="${s}" ${s === 24 ? "selected" : ""}>${s} saat</option>`).join("")}</select></div>
    <div class="alan"><label for="gvIDN">Gerekçe (en az 10 karakter, oyuncu görür)</label><textarea id="gvIDN" ${GV_ALAN} rows="3" maxlength="400"></textarea></div>
    <button class="btn tehlike" id="gvIDOnay">Durdur</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvIDOnay", md).onclick = async () => {
    const n = $("#gvIDN", md).value.trim(); if (n.length < 10) { toast("Gerekçe en az 10 karakter olmalı.", true); return; }
    try { await API.rpc("masak_incele_dondur", { p_id: id, p_saat: +$("#gvIDS", md).value, p_gerekce: n }); modalKapat(); toast("Para çıkışı durduruldu."); sonra(); }
    catch (err) { toast(hataCevir(err.message), true); }
  };
}
function gvIncKarar(id, karar, o, sonra){
  const elde = (+o.cuzdan || 0) + (+o.banka_vadesiz || 0);
  const md = modal(`<h3 style="font-size:19px;font-weight:800">${karar === "ihtar" ? "İhtar ver" : "Paraya el koy"}</h3>
    <p class="alt" style="margin-top:6px">${e(o.kad)} · inceleme sırasında. Oyuncuya gerekçeyle bildirim gider${karar === "el_koy" ? "; para hazineye aktarılır ve karar herkese açık listede görünür. Önce cüzdandan, yetmezse devlet bankası vadesiz hesabından alınır" : ""}. Karar MASAK dosyası olarak da kaydedilir.</p>
    ${karar === "el_koy" ? `<div class="alan"><label for="gvIKT">El konulacak tutar (₺) · cüzdanında ${gvTL(o.cuzdan)}${+o.banka_vadesiz ? ", bankada " + gvTL(o.banka_vadesiz) : ""}</label><input id="gvIKT" ${GV_ALAN} type="number" inputmode="numeric" min="1" step="1000" value="${Math.round(elde)}"></div>` : ""}
    <div class="alan"><label for="gvIKN">Gerekçe (10-400 karakter, oyuncu görür)</label><textarea id="gvIKN" ${GV_ALAN} rows="3" maxlength="400"></textarea></div>
    <button class="btn ${karar === "el_koy" ? "tehlike" : "altin"}" id="gvIKOnay">${karar === "ihtar" ? "İhtarı gönder" : "El koy"}</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
  $("#gvIKOnay", md).onclick = async () => {
    const n = $("#gvIKN", md).value.trim(); if (n.length < 10) { toast("Gerekçe en az 10 karakter olmalı.", true); return; }
    const tt = karar === "el_koy" ? Math.round(+$("#gvIKT", md).value || 0) : null;
    if (karar === "el_koy" && !(tt > 0)) { toast("El konulacak tutarı yaz.", true); return; }
    try {
      const r = await API.rpc("masak_incele_karar", { p_id: id, p_karar: karar, p_tutar: tt, p_not: n }); modalKapat();
      toast(r && r.cift_onay ? r.cift_onay : r && r.durum === "yeni" ? "El koyma önerisi kaydedildi; ikinci görevlinin onayını bekliyor." : karar === "el_koy" ? gvTL(r.el_koyulan) + " el konuldu." : "İhtar gönderildi.");
      sonra();
    } catch (err) { toast(hataCevir(err.message), true); }
  };
}
/* Oyuncu kartında MASAK görevlisine "İncelemeye al" düğmesi */
(function(){
  if (typeof oyuncuKart !== "function") return;
  const eskiKart = oyuncuKart;
  window.oyuncuKart = oyuncuKart = async function (kad) {
    const r = await eskiKart.apply(this, arguments);
    try {
      const y = typeof yetkim === "function" ? yetkim() : null;
      if (!y || !y.var_("ekonomi") || !kad) return r;
      const ben = D.durum && D.durum.profil && D.durum.profil.kad;
      if (ben && String(ben).toLowerCase() === String(kad).toLowerCase() && !y.y.yonetici) return r;
      const st = await API.rpc("masak_incele_durum", { p_kad: kad }).catch(() => null);
      const kutu = document.querySelector("#modal .modal");
      if (!st || !kutu || kutu.querySelector(".gv-kart-inc")) return r;
      kutu.insertAdjacentHTML("beforeend", `<div class="gv-kart-inc" style="margin-top:10px;padding-top:10px;border-top:1px solid var(--line)"><div class="kucuk" style="margin-bottom:6px">MASAK (yalnız Finans Masası görür)</div>
        ${st.id ? `<button class="btn altin" data-gvkincid="${st.id}">MASAK inceleme dosyası</button>` : `<button class="btn altin" data-gvkinc="1">MASAK: İncelemeye al</button>`}</div>`);
      const b1 = kutu.querySelector("[data-gvkincid]"), b2 = kutu.querySelector("[data-gvkinc]");
      if (b1) b1.onclick = () => { modalKapat(); ekranAc(() => masakIncelemeDosyasi(+b1.dataset.gvkincid)); };
      if (b2) b2.onclick = () => { modalKapat(); masakIncelemeyeAl(kad); };
    } catch (_) {}
    return r;
  };
})();
window.masakIncelemeDosyasi = masakIncelemeDosyasi;
window.masakIncelemeyeAl = masakIncelemeyeAl;

/* ---------------- Giriş noktaları ---------------- */
(function(){
  if (typeof iskelet !== "function") return;
  const eski = iskelet;
  window.iskelet = iskelet = function(baslik){
    const r = eski.apply(this, arguments);
    try {
      if (baslik === "Ekonomi merkezi") { const g = $(".br-git"); if (g && !g.querySelector(".gv-git")) g.insertAdjacentHTML("beforeend", `<button class="gv-git" onclick="ekranAc(seffaflikEkrani)" style="grid-column:span 2">${GV_IKON}<span><b>Şeffaflık</b><small>Parti kasa defterleri</small></span></button>`); }
      if (baslik === "Yönetici paneli" || baslik === "Moderatör paneli") { const ic = $("#icerik"); if (ic && !ic.querySelector(".gv-ek")) ic.insertAdjacentHTML("afterbegin", `<div class="kart gv-ek"><h2>MASAK</h2><p class="alt">Şüpheli para hareketlerini incele; temiz, ihtar ya da el koyma kararı ver. Oyuncuyu incelemeye alıp yaptıklarını yakından izle. Moderatörlere "MASAK (ekonomi denetimi)" yetkisiyle açılır.</p><div class="vit-dugme"><button class="btn altin yarim" onclick="GV.masakSekme='dosya';ekranAc(masakEkrani)">Şüpheli işlemler</button><button class="btn ikinci yarim" onclick="GV.masakSekme='inceleme';ekranAc(masakEkrani)">İncelemedeki oyuncular</button></div></div>`); }
    } catch (_) {}
    return r;
  };
})();
window.seffaflikEkrani = seffaflikEkrani;
window.masakEkrani = masakEkrani;
window.masakMaliDosya = masakMaliDosya;
