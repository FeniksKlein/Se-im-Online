/* 11.11.2026 · Valilik: Mülki İdare Akademisi, valilik sınavı, vali havuzu, Cumhurbaşkanı ataması — sunucu modülü 197.
   Avukatlıktaki akış: başvuru → 24 saat eğitim → 20 soruluk sınav (16 doğru) → vali havuzu. Mevcut ekranlara dokunmaz. */
(function () {
  "use strict";
  if (window.SO_VALILIK_V1) return;
  window.SO_VALILIK_V1 = true;

  const rpc = (fn, a) => API.rpc(fn, a);
  const tl = x => (Number(x) || 0).toLocaleString("tr-TR", { maximumFractionDigits: 0 }) + " ₺";
  const kv = (a, b) => `<div class="kv"><span class="k">${a}</span><span class="v">${b}</span></div>`;
  const bos = m => `<div class="bos" style="padding:10px 0">${m}</div>`;
  const kisi = k => k ? `<b>${e(k.kad)}</b>${k.unvan ? ` <span class="kucuk" style="color:var(--gold2)">${e(k.unvan)}</span>` : ""}` : "—";
  const OLAY = { atama: "Atandı", alindi: "Görevden alındı", istifa: "İstifa etti", nakil: "Başka ile atandı", dustu: "Görevi sona erdi" };
  /* 04.12.2026: bedel artık sunucudan (valilik_butce.bedeller, milyar ₺) gelir; valinin emirleri valilik ödeneğinden ödenir. */
  const EMIR = { devriye: ["Devriye ve asayiş", "Memnuniyet +0,3 · gelişim +0,2"], takviye: ["Takviye güvenlik kuvveti", "Gelişim +0,6 · memnuniyet −0,5 · Bakanlıktan istenir, gideri Bakanlık karşılar"], uzlasma: ["Uzlaşma masası", "Memnuniyet +0,8"],
    afet_hazirlik: ["Afet tatbikatı ve hazırlık", "Gelişim +0,4 · memnuniyet +0,1"], trafik: ["Trafik denetimi", "Memnuniyet +0,2 · gelişim +0,2"],
    piyasa: ["Fiyat ve piyasa denetimi", "Memnuniyet +0,5"], kis: ["Kış tedbirleri", "Memnuniyet +0,3 · gelişim +0,2"] };
  const mly = x => (Number(x) || 0).toLocaleString("tr-TR", { minimumFractionDigits: 2, maximumFractionDigits: 3 }) + " milyar ₺";

  const NOTLAR = [
    ["İl ve vali", "Türkiye'de 81 il vardır. Mülki idare bölümleri il ve ilçedir. İlin genel idaresinin başı validir; ilçenin başında kaymakam, köyün başında muhtar bulunur. İl yönetiminin temel kanunu 5442 sayılı İl İdaresi Kanunu'dur."],
    ["Valinin konumu", "Vali, ilde Cumhurbaşkanı'nın temsilcisi ve idari yürütme vasıtasıdır. Valileri Cumhurbaşkanı atar ve görevden alır; oyunda İçişleri Bakanı da vali atayıp görevden alabilir. İllerde hükümet politikasının uygulanmasından ve kamu hizmetlerinin eşgüdümünden vali sorumludur. Vali görevi başında olmadığında kendisine vali yardımcısı vekâlet eder."],
    ["Anayasa", "İdare, kuruluş ve görevleriyle bir bütündür; merkezden yönetim ve yerinden yönetim esaslarına dayanır. İllerin idaresi yetki genişliği esasına dayanır. Mahalli idareler il özel idaresi, belediye ve köydür; merkezî idarenin bunlar üzerindeki denetim yetkisine idari vesayet denir. Belediye başkanı seçimle gelir; kanun yapmak TBMM'nin işidir, valinin değil."],
    ["Yetkiler", "İldeki genel kolluk (emniyet ve jandarma) valinin emrindedir; ilin huzur ve güvenliğinden vali sorumludur. Vali, adli ve askerî kuruluşlar dışındaki devlet dairelerini denetler. Kanun ve Cumhurbaşkanlığı kararnamelerinin verdiği yetkiyi kullanmak için genel emir çıkarabilir. İl idare kuruluna vali başkanlık eder. İlde görevli memurlar hakkında soruşturma iznini vali verir."],
    ["Kamu düzeni ve afet", "Vali bir toplantı ya da gösteri yürüyüşünü en çok bir ay erteleyebilir; kamu düzeni için ildeki belirli yerlere giriş ve çıkışı en çok 15 gün sınırlayabilir. İlde afet ve acil durum yönetiminin sorumlusu validir."],
    ["İl özel idaresi", "Büyükşehir olmayan illerde il özel idaresinin başı validir. Büyükşehir olan illerde il özel idaresi kaldırılmış, yerine valiye bağlı Yatırım İzleme ve Koordinasyon Başkanlığı kurulmuştur. Bir ilin kurulması, kaldırılması ya da adının değiştirilmesi kanunla yapılır."],
    ["Olağanüstü hâl", "Olağanüstü hâli Cumhurbaşkanı ilan eder; süresi altı ayı geçemez ve karar TBMM'nin onayına sunulur."],
    ["Oyundaki kurallar", "Vali olabilmek için valilik sınavını geçip vali havuzuna girmek gerekir. Akademiye başvurduktan sonra 24 saat eğitim görülür; sınav 20 sorudur, en az 16 doğru gerekir; başarısız olan 24 saat sonra yeniden girer. Cumhurbaşkanı ya da İçişleri Bakanı havuzdaki adaya valilik teklif eder; aday 24 saat içinde kabul ederse göreve başlar, etmezse hiçbir şey değişmez. Görevdeki vali dilediği zaman görevden alınabilir ya da başka ile atanabilir. Bir ilde tek vali olur. Milletvekili, bakan ya da belediye başkanı gibi seçilmiş/siyasi makam sahipleri vali olamaz. Havuzda bekleyen aday dilediğinde çıkar ve sınava yeniden girmeden geri dönebilir; görevdeki vali havuzdan çıkmak için önce istifa etmelidir. Vali, ilindeki toplumsal olaylarda kamu düzeni için sert önlem alabilir ve milletvekili maaşı düzeyinde günlük maaş alır."]
  ];

  const KX = () => window.SO_KX;
  const n = x => (Number(x) || 0).toLocaleString("tr-TR");
  const plaka = id => String(Number(id) || 0).padStart(2, "0");

  function stil() {
    if (KX()) KX().stil();
    if (document.getElementById("vlStil")) return;
    const s = document.createElement("style"); s.id = "vlStil";
    s.textContent = `
      .vlx{--kx:#4C7BD9}
      .vlx .bos{padding:12px 2px;color:var(--mut)}
      .vlx-kapak{padding:15px 14px 14px;border-radius:20px;margin:0 0 12px;background:radial-gradient(120% 90% at 100% 0%,rgba(76,123,217,.30),transparent 60%),linear-gradient(170deg,#152349,#101833);box-shadow:inset 0 0 0 1px rgba(150,180,255,.22),0 16px 30px -24px #000}
      .vlx-kapak h2{font-family:var(--disp);font-size:24px;line-height:1.1;margin:0;color:#fff}
      .vlx-kapak>p{margin:4px 0 0;font-size:13px;color:#C3CFEE;line-height:1.4}
      .vlx-harita{display:block;width:100%;height:auto;margin:12px 0 4px;touch-action:manipulation}
      .vlx-harita path{fill:#24305A;stroke:#0E1530;stroke-width:.9;stroke-linejoin:round;cursor:pointer;transition:fill .2s}
      .vlx-harita path.dolu{fill:#4C7BD9}
      .vlx-harita path.ev{fill:#33437A}
      .vlx-harita path.dolu.ev{fill:#6C96F0}
      .vlx-harita path.ben{fill:#F2B33D}
      .vlx-harita path.sec{stroke:#fff;stroke-width:2.4;paint-order:stroke}
      .vlx-lejant{display:flex;gap:12px;flex-wrap:wrap;font-size:12px;color:#C3CFEE;margin:2px 0 0}
      .vlx-lejant span{display:inline-flex;align-items:center;gap:6px}
      .vlx-lejant i{width:11px;height:11px;border-radius:3px;display:inline-block}
      .vlx-bilgi{margin-top:12px;padding:12px;border-radius:14px;background:rgba(0,0,0,.25);box-shadow:inset 0 0 0 1px rgba(150,180,255,.18)}
      .vlx-bilgi .vlx-b-ust{display:flex;align-items:center;gap:11px}
      .vlx-plaka{flex:none;display:inline-grid;place-items:center;min-width:44px;height:30px;padding:0 6px;border-radius:6px;font-family:var(--disp);font-size:17px;font-weight:700;color:#10142a;background:#F4F6FB;box-shadow:inset 6px 0 0 #2D5BD0}
      .vlx-bilgi b{font-size:16px}
      .vlx-bilgi p{margin:6px 0 0;font-size:13.5px;line-height:1.45;color:var(--txt2)}
      .vlx-bilgi .tv-iki,.vlx-bilgi .vl-iki{margin-top:10px}
      .vl-satir{display:flex;gap:11px;align-items:center;padding:11px 0;border-bottom:1px solid var(--line2);overflow-wrap:anywhere}
      .vl-satir:last-child{border-bottom:0}
      .vl-satir .vlx-s-g{flex:1;min-width:0}
      .vl-satir .vlx-s-g .kucuk{display:block;margin-top:2px}
      .vl-satir .btn{width:auto;flex:none;margin:0;padding:8px 12px;min-height:40px;font-size:13.5px}
      .vl-iki{display:flex;gap:8px;flex-wrap:wrap}
      .vl-iki .btn{flex:1;min-width:130px;margin:0}
      .vlx-kart{background:var(--panel);border-radius:16px;padding:14px 14px 13px;margin:0 0 10px;box-shadow:inset 0 0 0 1px var(--line)}
      .vlx-kart h2{font-size:17px;line-height:1.25;margin:0 0 6px}
      .vlx-makam{background:linear-gradient(165deg,rgba(242,179,61,.14),transparent 55%),var(--panel);box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.5)}
      .vlx-makam .vlx-m-ust{display:flex;gap:12px;align-items:center;margin-bottom:10px}
      .vlx-makam h2{font-family:var(--disp);font-size:23px;margin:0}
      .vlx-emir{display:grid;gap:8px;margin:8px 0 12px}
      .vlx-emir button{display:flex;flex-direction:column;align-items:flex-start;gap:2px;padding:11px 12px;border-radius:12px;text-align:left;background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2);color:var(--txt)}
      .vlx-emir button b{font-size:14.5px}
      .vlx-emir button small{font-size:12.5px;color:var(--mut)}
      .vlx-emir button[aria-pressed=true]{box-shadow:inset 0 0 0 2px #F2B33D;background:linear-gradient(160deg,rgba(242,179,61,.14),transparent 70%),var(--panel2)}
      .vlx-bekle{padding:10px 12px;border-radius:12px;background:rgba(242,179,61,.10);font-size:13.5px;color:#FFD98C;margin:0 0 10px}
      .vlx-harf{flex:none;width:38px;height:38px;border-radius:50%;display:grid;place-items:center;font-weight:800;font-size:14px;color:#fff;background:linear-gradient(150deg,hsl(var(--h) 50% 48%),hsl(calc(var(--h) + 35) 45% 28%))}
      .vlx-ozet{display:flex;gap:12px;align-items:center;padding:12px;border-radius:12px;background:var(--panel2);margin:0 0 12px}
      .vlx-ozet b{font-family:var(--disp);font-size:28px;line-height:1;color:#fff}
      .vlx-ozet span{font-size:13px;color:var(--txt2);line-height:1.35}
      /* sınav */
      .vl-sinav-ust{position:sticky;top:0;z-index:2;background:var(--panel,#151E3D);padding:6px 0 10px}
      .vl-sinav-ust .to-bar,.vl-sinav-ust .vlx-bar{height:6px;border-radius:4px;background:var(--panel2);overflow:hidden}
      .vl-sinav-ust .vlx-bar i{display:block;height:100%;width:0;background:#4C7BD9;transition:width .2s}
      .vl-soru{padding:12px 0;border-bottom:1px solid var(--line2)}
      .vl-soru>b{display:block;margin-bottom:8px;font-size:15px;line-height:1.4}
      .vl-soru label{display:flex;gap:10px;align-items:flex-start;padding:10px 11px;margin:0 0 6px;border-radius:11px;background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2);font-size:14.5px;line-height:1.35;cursor:pointer}
      .vl-soru label:has(input:checked){box-shadow:inset 0 0 0 2px #4C7BD9;background:rgba(76,123,217,.14)}
      .vl-soru input{flex:none;width:18px;height:18px;margin-top:1px;accent-color:#4C7BD9}
      .vl-not h4{margin:12px 0 4px;font-size:14px;color:var(--gold2)}
      .vl-not p{margin:0;font-size:14.5px;line-height:1.5}
      @media (max-width:350px){.vlx-kapak h2{font-size:21px}}`;
    document.head.appendChild(s);
  }

  // Türkiye haritası: valisi olan iller mavi, oyuncunun valisi olduğu il altın, ikamet ili açık ton
  function haritaHtml(d) {
    const H = (window.VERI && VERI.harita) || null; if (!H || !H.il) return "";
    const vali = {}; (d.valiler || []).forEach(v => { vali[v.il_id] = v; });
    const gorev = d.gorevim ? Number(d.gorevim.il_id) : 0, ev = Number(((D.durum || {}).profil || {}).il_id) || 0;
    const ad = {}; (d.iller || []).forEach(i => { ad[i.id] = i.ad; });
    return `<svg class="vlx-harita" viewBox="0 0 ${H.w || 1000} ${H.h || 429}" role="img" aria-label="Türkiye valilik haritası" onclick="vlHaritaTik(event)">${Object.keys(H.il).map(id => {
      const c = [vali[id] ? "dolu" : "", Number(id) === gorev ? "ben" : "", Number(id) === ev ? "ev" : "", Number(id) === Number(window._vlSecIl) ? "sec" : ""].filter(Boolean).join(" ");
      return `<path d="${H.il[id].d}" data-id="${Number(id)}"${c ? ` class="${c}"` : ""}><title>${e(ad[id] || "")}${vali[id] ? " · " + e(vali[id].vali) : ""}</title></path>`; }).join("")}</svg>`;
  }
  function ilBilgiHtml(d, id) {
    if (!id) return `<p class="kucuk" style="color:#C3CFEE;margin-top:8px">Bir ile dokun: valisi, göreve başlama tarihi${d.cb ? " ve atama işlemleri" : ""} burada görünür.</p>`;
    const il = (d.iller || []).find(i => Number(i.id) === Number(id)), v = (d.valiler || []).find(x => Number(x.il_id) === Number(id));
    if (!il) return "";
    return `<div class="vlx-bilgi"><div class="vlx-b-ust"><span class="vlx-plaka">${plaka(id)}</span><div style="min-width:0"><b>${e(il.ad)} Valiliği</b>
        <div class="kucuk">${v ? `Vali <b style="font-size:inherit">${e(v.vali)}</b> · ${tarihSaat(v.bas)} tarihinden beri` : "Vali atanmadı"}</div></div></div>
      ${d.cb ? `<div class="vl-iki"><button class="btn altin" onclick="vlBuIleAta(${Number(id)})">${v ? "Yerine vali ata" : "Bu ile vali ata"}</button>${v ? `<button class="btn ikinci" onclick="vlGorevdenAl(${v.il_id},'${e(v.il)}','${e(v.vali)}')">Görevden al</button>` : ""}</div>`
        : !v ? `<p>Bu ilin valisi yok. Valilik sınavını geçen oyuncular arasından Cumhurbaşkanı atama yapar.</p>` : ""}</div>`;
  }
  window.vlHaritaTik = ev => {
    const p = ev.target && ev.target.closest && ev.target.closest("path[data-id]"); if (!p) return;
    const id = Number(p.dataset.id); window._vlSecIl = id;
    document.querySelectorAll(".vlx-harita path.sec").forEach(x => x.classList.remove("sec")); p.classList.add("sec");
    const b = document.getElementById("vlIlBilgi"); if (b && window._vlDurum) b.innerHTML = ilBilgiHtml(window._vlDurum, id);
  };
  window.vlBuIleAta = id => {
    window._vlSecIl = Number(id);
    if (KX()) KX().gec("vl", "atama");
    setTimeout(() => { const s = document.getElementById("vlIl"); if (s) s.value = String(id); atamaDisSecim(null, Number(id));
      const a = document.getElementById("vlAdayAra"); if (a) a.scrollIntoView({ block: "center", behavior: "smooth" }); }, 60);
  };

  function kariyerHtml(d) {
    const a = d.akademi, h = d.havuz, t = simdi();
    let ic, no;
    if (!a) {
      no = 0;
      ic = `<p class="alt">Vali olmak için önce Mülki İdare Akademisi'ne kaydolur, 24 saatlik eğitimin ardından 20 soruluk valilik sınavına girersin. 16 doğruyla sınavı geçen oyuncu vali havuzuna alınır; Cumhurbaşkanı havuzdan dilediğini dilediği ile atar.</p>
        ${kv("Kayıt harcı", tl(d.harc))}${kv("Hesap yaşı (en az 7 gün)", d.hesap_uygun ? "Uygun" : "Henüz dolmadı")}${kv("Vali maaşı", tl(d.gunluk_maas) + " / gün")}
        <div class="vl-iki" style="margin-top:12px"><button class="btn altin" ${d.hesap_uygun ? "" : "disabled"} onclick="vlBasvur()">Akademiye kaydol</button><button class="btn ikinci" onclick="vlNotlar()">Ders notları</button></div>`;
    } else if (!a.sinav_gecildi && new Date(a.egitim_bitti).getTime() > t) {
      no = 1;
      ic = `<div class="vlx-ozet"><b>${kalan(new Date(a.egitim_bitti).getTime() - t).replace(/:\d\d$/, "")}</b><span>eğitimin bitmesine<br>Sınav ${tarihSaat(a.egitim_bitti)} tarihinde açılır.</span></div>
        <p class="alt">Bu sürede ders notlarını oku; sınav soruları bu notlardan çıkar.</p>
        <button class="btn ikinci" onclick="vlNotlar()">Ders notlarını oku</button>`;
    } else if (!a.sinav_gecildi) {
      no = 2;
      const bekle = a.son_sinav && new Date(a.son_sinav).getTime() + 864e5 > t;
      ic = `<p class="alt">Eğitimi tamamladın. Sınav 20 sorudur; en az 16 doğru gerekir. Her denemede soru seti değişir.</p>
        ${a.son_puan != null ? kv("Son sınav", a.son_puan + " / 20 · " + a.deneme + ". deneme") : ""}
        ${bekle ? kv("Yeni deneme", tarihSaat(new Date(new Date(a.son_sinav).getTime() + 864e5))) : ""}
        <div class="vl-iki" style="margin-top:12px"><button class="btn altin" ${bekle ? "disabled" : ""} onclick="vlSinav()">Sınava gir</button><button class="btn ikinci" onclick="vlNotlar()">Ders notları</button></div>`;
    } else if (d.gorevim) {
      no = 4;
      ic = `<p class="alt">Valilik sınavını geçtin ve şu an görevdesin. İstifa edersen havuzda kalırsın; dilersen görevini bırakıp havuzdan tamamen de çıkabilirsin.</p>${kv("Sınav", a.son_puan + " / 20")}${kv("Toplam atama", (h || {}).atama_sayisi || 0)}
        <button class="btn ikinci" style="margin-top:10px" onclick="vlHavuzCik(true)">Görevi bırak ve havuzdan çık</button>`;
    } else if (h && h.durum === "aday") {
      no = 3;
      ic = `<p class="alt">Vali havuzundasın. Cumhurbaşkanı ya da İçişleri Bakanı sana valilik teklif edebilir. Sen kabul etmeden atanmazsın; kabul edersen partin ve partideki görevlerin düşer.</p>
        ${kv("Havuza giriş", tarihSaat(h.giris))}${kv("Toplam atama", h.atama_sayisi)}${kv("Sınav puanın", a.son_puan + " / 20")}
        ${d.siyasi_engel ? `<p class="kucuk" style="color:var(--bad);margin-top:8px">Şu an ${e(d.siyasi_engel)} görevindesin; bu makamı bırakmadan vali atanamazsın.</p>` : ""}
        <button class="btn ikinci" style="margin-top:10px" onclick="vlHavuzCik()">Havuzdan çık</button>`;
    } else {
      no = 3;
      ic = `<p class="alt">Valilik sınavını geçtin ama vali havuzunda değilsin. Sınava yeniden girmeden havuza dönebilirsin.</p>
        <button class="btn altin" onclick="vlHavuzGir()">Havuza dön</button>`;
    }
    return `<section class="vlx-kart"><h2>Valilik kariyerim</h2>${KX() ? KX().adimlar(["Akademi kaydı", "24 saat eğitim", "Sınav", "Vali havuzu", "Göreve atanma"], no) : ""}${ic}</section>`;
  }

  /* 31.12.2026: Valilik önce teklif olarak gelir (vali_teklif_yanit). Kart sayfanın en üstünde durur; neyin biteceği açıkça yazar. */
  const sonKalan = x => { const dk = Math.max(1, Math.ceil((new Date(x).getTime() - simdi()) / 6e4)); return dk < 60 ? dk + " dakika" : Math.floor(dk / 60) + " saat"; };
  function teklifHtml(x) {
    if (!x) return "";
    const k = x.kayip || [];
    return `<section class="vlx-kart vlx-makam" id="vlTeklif"><div class="vlx-m-ust"><span class="vlx-plaka">${plaka(x.il_id)}</span><div style="min-width:0"><h2>${e(x.il)} Valiliği teklifi</h2><span class="kucuk">${e(x.makam)} ${e(x.eden)} · cevap için ${sonKalan(x.son)} kaldı</span></div></div>
      ${k.length ? `<div class="vlx-bekle"><b>Kabul edersen şunlar sona erer:</b><ul style="margin:6px 0 0;padding-left:18px">${k.map(a => `<li>${e(a)}</li>`).join("")}</ul></div>` : ""}
      <p class="alt">${x.ikamet ? `İkametin ${e(x.ikamet)} ilinden ${e(x.il)} iline taşınır. ` : ""}${x.avukat ? "Görevin boyunca avukatlık yapamazsın. " : ""}Vali olduğun sürece partiye giremez, aday olamazsın. Geri çevirirsen ya da cevap vermezsen hiçbir şey değişmez.</p>
      <div class="vl-iki" style="margin-top:12px"><button class="btn altin" onclick="vlTeklifYanit(${Number(x.id)},true)">Kabul et</button><button class="btn ikinci" onclick="vlTeklifYanit(${Number(x.id)},false)">Geri çevir</button></div></section>`;
  }
  function gidenTeklifHtml(d) {
    const l = d.teklifler || []; if (!l.length) return "";
    return `<section class="vlx-kart"><h2>Cevap bekleyen teklifler <span class="kucuk">${n(l.length)}</span></h2>${l.map(x => `<div class="vl-satir"><span class="vlx-plaka" aria-hidden="true">${plaka(x.il_id)}</span><div class="vlx-s-g"><b>${e(x.il)}</b> · ${e(x.kad)}<span class="kucuk">${e(x.makam)} teklif etti · ${sonKalan(x.son)} kaldı</span></div><button class="btn ikinci" onclick="vlTeklifGeri(${Number(x.id)})">Geri çek</button></div>`).join("")}</section>`;
  }

  /* ------------------------------------------------------------------ 03.12.2026 · Görev masası, İl Koordinasyon Kurulu, karne */
  const GIKON = { kurul: "🏛", asayis_rapor: "🛡", denetim: "🔎", eylem: "📢", afet: "🚨", miting: "🎤", secim: "🗳", cimer: "✉", toren: "🇹🇷", halk: "🤝" };
  const kalanYazi = t => { const ms = new Date(t).getTime() - simdi(); if (!(ms > 0)) return "süre doldu"; const dk = Math.ceil(ms / 6e4), sa = Math.floor(dk / 60), g = Math.floor(sa / 24);
    return g >= 1 ? `${g} gün ${sa % 24} sa` : sa ? `${sa} sa ${dk % 60} dk` : `${dk} dk`; };
  const karneRozet = k => { if (!k || k.puan == null) return `<span class="vlx-karne yok">karne yok</span>`;
    const p = Number(k.puan), c = p >= 80 ? "iyi" : p >= 50 ? "orta" : "kotu"; return `<span class="vlx-karne ${c}">%${p}</span>`; };
  function gorevStil() {
    if (document.getElementById("vlGorevStil")) return;
    const s = document.createElement("style"); s.id = "vlGorevStil";
    s.textContent = `
      .vlx-karne{display:inline-flex;align-items:center;font-size:12px;font-weight:800;padding:3px 8px;border-radius:8px;white-space:nowrap}
      .vlx-karne.iyi{background:rgba(60,190,120,.16);color:#7EE0A8}.vlx-karne.orta{background:rgba(242,179,61,.16);color:#FFD98C}
      .vlx-karne.kotu{background:rgba(230,80,80,.16);color:#FF9C9C}.vlx-karne.yok{background:var(--panel2);color:var(--mut)}
      .vlx-brif{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin:8px 0 4px}
      .vlx-brif div{padding:10px 11px;border-radius:12px;background:var(--panel2);min-width:0}
      .vlx-brif b{display:block;font-family:var(--disp);font-size:21px;line-height:1.1;color:#fff}
      .vlx-brif span{display:block;font-size:12.5px;color:var(--txt2);margin-top:2px;line-height:1.3}
      .vlx-gorev{display:flex;gap:11px;align-items:flex-start;padding:12px;border-radius:14px;background:var(--panel2);margin:0 0 8px;box-shadow:inset 0 0 0 1px var(--line2)}
      .vlx-gorev.acil{box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.6)}
      .vlx-gorev .vlx-gi{flex:none;width:36px;height:36px;border-radius:11px;display:grid;place-items:center;font-size:18px;background:rgba(76,123,217,.18)}
      .vlx-gorev .vlx-gg{flex:1;min-width:0;overflow-wrap:anywhere}
      .vlx-gorev .vlx-gg b{display:block;font-size:14.5px;line-height:1.3}
      .vlx-gorev .vlx-gg p{margin:4px 0 0;font-size:13px;line-height:1.4;color:var(--txt2)}
      .vlx-gorev .vlx-gs{display:block;font-size:12.5px;margin-top:5px;color:#FFD98C}
      .vlx-gorev .btn{width:100%;margin:9px 0 0;min-height:44px}
      .vlx-secenek{display:grid;gap:8px;margin:8px 0 10px}
      .vlx-secenek label{display:flex;gap:10px;align-items:flex-start;padding:11px 12px;border-radius:12px;background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2);font-size:14.5px;line-height:1.35;cursor:pointer}
      .vlx-secenek label:has(input:checked){box-shadow:inset 0 0 0 2px #F2B33D;background:rgba(242,179,61,.10)}
      .vlx-secenek input{flex:none;width:18px;height:18px;margin-top:2px;accent-color:#F2B33D}
      .vlx-secenek small{display:block;color:var(--mut);font-size:12.5px;margin-top:2px}
      .vlx-modal textarea,.vlx-kart textarea,.vlx-kart input[type=text]{width:100%;min-width:0;box-sizing:border-box;font-size:16px;color-scheme:dark}
      .vlx-uye{display:flex;justify-content:space-between;gap:8px;padding:8px 0;border-bottom:1px solid var(--line2);font-size:13.5px;overflow-wrap:anywhere}
      .vlx-uye:last-child{border-bottom:0}
      .vlx-uye em{font-style:normal;color:var(--mut);font-size:12.5px}`;
    document.head.appendChild(s);
  }
  function gorevKart(g) {
    const ms = new Date(g.son).getTime() - simdi(), acil = ms < 6 * 36e5;
    const btn = g.elle ? `<button class="btn altin" onclick="vlGorevAc(${Number(g.id)})">Görevi yerine getir</button>`
      : g.kod === "kurul" ? `<button class="btn ikinci" onclick="vlKurulForm()">Kurulu topla</button>`
      : g.kod === "cimer" ? `<button class="btn ikinci" onclick="typeof cimerEkrani==='function'?ekranAc(cimerEkrani):toast('CİMER ekranını aç',true)">CİMER'de yanıtla</button>`
      : g.kod === "himaye" && g.kaynak === "etkinlik" && g.kaynak_id ? `<button class="btn altin" onclick="vlHimaye(${Number(g.kaynak_id)})">Himayene al</button>` /* VALI_HIMAYE_20261215 */ : "";
    return `<div class="vlx-gorev${acil ? " acil" : ""}"><span class="vlx-gi" aria-hidden="true">${GIKON[g.kod] || "•"}</span><div class="vlx-gg"><b>${e(g.baslik)}</b><p>${e(g.aciklama || "")}</p>
      <span class="vlx-gs">Son: ${tarihSaat(g.son)} · kalan ${kalanYazi(g.son)}</span>${btn}</div></div>`;
  }
  function gorevHtml(m) {
    if (!m) return `<section class="vlx-kart">${bos("Görev masası yüklenemedi. Sayfayı yenile.")}</section>`;
    gorevStil();
    const k = m.karne || {}, acik = m.acik || [], kur = m.kurul;
    const kurulAcik = kur && kur.durum === "acik" && new Date(kur.bit).getTime() > simdi();
    const sonraki = m.kurul_sonraki && new Date(m.kurul_sonraki).getTime() > simdi() ? m.kurul_sonraki : null;
    return `<section class="vlx-kart vlx-makam"><h2>${e(m.il)} Valiliği · görev masası</h2>
        <p class="alt">Görevler otomatik gelir: haftalık kurul, asayiş raporu ve denetim; ilindeki eylem, afet, miting, seçim, CİMER başvurusu, resmî tören ve halk günü. Zamanında yaptığın görev karneni yükseltir ve kıdem kazandırır (günde en çok 2). Kaçırılan görevler Cumhurbaşkanı ve İçişleri Bakanı'na bildirilir.</p>
        <div class="vlx-brif">
          <div><b>${k.puan == null ? "—" : "%" + Number(k.puan)}</b><span>karne (30 gün)</span></div>
          <div><b>${n(k.tamam || 0)} / ${n(k.kacirildi || 0)}</b><span>tamamlanan / kaçırılan</span></div>
          <div><b>%${(m.il_durum || {}).memnuniyet ?? "—"}</b><span>il memnuniyeti</span></div>
          <div><b>%${(m.il_durum || {}).gelisim ?? "—"}</b><span>il gelişimi</span></div>
          <div><b>${n(m.aktif_eylem || 0)}</b><span>aktif eylem</span></div>
          <div><b>${n(m.cimer_bekleyen || 0)}</b><span>bekleyen CİMER</span></div>
        </div>
        ${kv("Belediye başkanı", m.belediye_baskani ? kisi(m.belediye_baskani) : "—")}${kv("Milletvekilleri", n((m.milletvekilleri || []).length))}${kv("Ticaret odası başkanı", m.oda_baskani ? kisi(m.oda_baskani) : "—")}
        ${(m.yakin_miting || []).length ? `<p class="kucuk" style="margin-top:8px">Yaklaşan mitingler: ${(m.yakin_miting || []).map(x => `${e(x.baslik || "miting")} (${tarihSaat(x.bas)})`).join(" · ")}</p>` : ""}
      </section>
      <section class="vlx-kart"><h2>Açık görevler <span class="kucuk">${acik.length}</span></h2>${acik.map(gorevKart).join("") || bos("Şu an açık görevin yok. Yeni görevler her 5 dakikada bir kontrol edilir.")}</section>
      <section class="vlx-kart"><h2>İl Koordinasyon Kurulu</h2>
        ${kurulAcik ? `<div class="vlx-bekle">Kurul toplantı hâlinde · ${kalanYazi(kur.bit)} kaldı · ${(kur.uyeler || []).filter(u => u.katildi).length}/${(kur.uyeler || []).length} katılım</div>
            <b>${e(kur.konu)}</b><p class="alt" style="margin:4px 0 8px">${e(kur.gundem)}</p>
            ${(kur.uyeler || []).map(u => `<div class="vlx-uye"><span>${e(u.kad)} <em>${e(u.rol)}</em>${u.gorus ? `<br><em>“${e(u.gorus)}”</em>` : ""}</span><span>${u.katildi ? "✓ katıldı" : "bekleniyor"}</span></div>`).join("") || bos("Davetli yok.")}`
          : `<p class="alt">Kurul 2 saat toplantıda kalır. Belediye başkanı, milletvekilleri, ticaret odası başkanı ve partilerin il başkanları (${n(m.kurul_davetli || 0)} kişi) davet edilir; katılım arttıkça il gelişimi artar. 3 günde bir toplanabilir.</p>
            ${kur ? kv("Son kurul", `${e(kur.konu)} · ${tarihSaat(kur.bas)}${kur.sonuc ? " · " + e(kur.sonuc) : ""}`) : ""}
            ${sonraki ? `<div class="vlx-bekle">Yeni kurul ${tarihSaat(sonraki)} tarihinde toplanabilir.</div>` : `<button class="btn altin" onclick="vlKurulForm()">Kurulu topla</button>`}`}
      </section>
      <section class="vlx-kart"><h2>Son görevler</h2>${(m.gecmis || []).map(g => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(g.baslik)}</b><span class="kucuk">${g.durum === "tamam" ? "✓ tamamlandı " + tarihSaat(g.tamam_at) : "✗ kaçırıldı · son " + tarihSaat(g.son)}</span></div></div>`).join("") || bos("Henüz kapanan görev yok.")}</section>`;
  }
  /* ------------------------------------------------------------------ 01.01.2027 · Masandaki işler (Destek #4501, TUGAYB)
     Randevu, halk buluşması talebi, CİMER, halktan haber, görev, davet ve mesajlar ayrı ekranlardaydı; vali hepsini burada görür,
     satıra dokununca doğrudan o işe gider. Yeni sunucu işlevi yok: vali_masa, vali_yetki_durum, gorusme_merkez, resmi_kabul_davetlerim. */
  window.vlMasaGit = k => { if (!KX()) return; KX().gec("vl", k); const b = document.querySelector('[data-kx="vl"]'); if (b) b.scrollIntoView({ block: "start", behavior: "smooth" }); };
  window.vlMasaAc = (ne, id) => {
    if (ne === "cimer") { if (typeof cimerEkrani !== "function") return; try { CIMER.sekme = "gelen"; } catch (_) {} return ekranAc(cimerEkrani); }
    if (ne === "sohbet") return ekranAc(() => window.sohbetEkrani("il"));
    if (ne === "ozel") return sekmeAc("sohbet");
    if (ne === "davet") return ekranAc(bildirimEkrani);
    if (ne === "oda") return window.randevuOda(Number(id));
    if (ne === "gorusme") return window.randevuDetay(Number(id));
    return window.randevuAc();
  };
  function masaIsleri(m, yt, gr, dv) {
    const t = simdi(), l = [], ek = (ik, b, k, js, son, canli) => l.push({ ik, b, k, js, son: son ? new Date(son).getTime() : Infinity, canli });
    const kim = g => { const x = g.benim_taraf === "acan" ? g.muhatap : g.acan, u = g.benim_taraf === "acan" ? g.muhatap_unvan : g.acan_unvan; return x ? (x.ad || x.kad) + (u && u !== "Vatandaş" ? " · " + u : "") : ""; };
    const rv = typeof window.randevuAc === "function" && gr && gr.acik !== false;
    if (rv) {
      const erken = ((gr.ayar || {}).erken_giris_dk || 5) * 6e4;
      (gr.yaklasan || []).forEach(g => { const bas = new Date(g.bas).getTime(), gir = bas - t < erken;
        ek("🗓", g.konu, `${g.tur === "ziyaret" ? "Halk buluşman" : "Görüşme · " + kim(g)} · ${gir ? (bas <= t ? "şu an sürüyor" : "birazdan başlıyor") : tarihSaat(g.bas)}`, `vlMasaAc('${gir ? "oda" : "gorusme"}',${Number(g.id)})`, g.bas, gir); });
      (gr.gelen || []).forEach(g => ek("🤝", g.konu, `Görüşme talebi · ${kim(g)} · ${tarihSaat(g.bas)} için`, "vlMasaAc('randevu')", g.son_tarih));
      (gr.giden || []).filter(g => g.durum === "karsi").forEach(g => ek("🤝", g.konu, `Yeni saat önerildi · ${kim(g)}`, "vlMasaAc('randevu')", g.son_tarih));
      (gr.gecmis || []).filter(g => Number(g.yanitsiz_talep) > 0).forEach(g => ek("💬", `${n(g.yanitsiz_talep)} halk talebi yanıt bekliyor`, `Buluşman: ${g.konu}`, `vlMasaAc('gorusme',${Number(g.id)})`, new Date(g.bit).getTime() + 48 * 36e5));
    }
    if (yt && yt.halk) ek("📣", yt.halk.baslik, "Halktan haber · karar ver", "vlMasaGit('yetki')", yt.halk.son);
    if (yt && yt.proje && !(new Date(yt.proje.sonraki).getTime() > t)) ek("🏗", yt.proje.ad, "İl yatırımı · hakediş ödenebilir", "vlMasaGit('yetki')", yt.proje.durum === "durdu" ? null : yt.proje.son);
    const cm = Number(m.cimer_bekleyen) || 0, cg = (m.acik || []).filter(g => g.kod === "cimer").map(g => g.son).sort()[0];
    if (cm) ek("✉", `${n(cm)} CİMER başvurusu yanıt bekliyor`, "Vatandaşın talep ve şikâyetleri", "vlMasaAc('cimer')", cg);
    (m.acik || []).forEach(g => { if (g.kod === "cimer" && cm) return;
      ek(GIKON[g.kod] || "•", g.baslik, "Valilik görevi", g.elle ? `vlGorevAc(${Number(g.id)})` : g.kod === "kurul" ? "vlKurulForm()" : g.kod === "cimer" ? "vlMasaAc('cimer')" : g.kod === "himaye" && g.kaynak === "etkinlik" && g.kaynak_id ? `vlHimaye(${Number(g.kaynak_id)})` : "vlMasaGit('gorev')", g.son); });
    const dg = ((dv || {}).gelen || []).length; if (dg) ek("🏛", `${n(dg)} davet ve teklif yanıt bekliyor`, "Kabul et ya da reddet", "vlMasaAc('davet')");
    const oz = Number(((D.okunmamis || {}).ozel)) || 0; if (oz) ek("✉", `${n(oz)} okunmamış özel mesaj`, "Sohbet", "vlMasaAc('ozel')");
    return l.sort((a, b) => (b.canli ? 1 : 0) - (a.canli ? 1 : 0) || (a.son === b.son ? 0 : a.son - b.son));
  }
  function masaYapilan(m, yt, gr) {
    const l = [];
    (m.gecmis || []).forEach(g => l.push([g.durum === "tamam", g.baslik, "Görev", g.tamam_at || g.son]));
    ((yt || {}).halk_son || []).forEach(h => l.push([!!h.karar, h.baslik, h.karar || "Yanıtsız kaldı", h.zaman]));
    ((gr || {}).gecmis || []).filter(g => g.durum === "bitti").forEach(g => l.push([g.sonuc === "gerceklesti", g.konu, g.tur === "ziyaret" ? "Halk buluşması" : "Görüşme", g.bit]));
    return l.filter(x => x[3]).sort((a, b) => new Date(b[3]) - new Date(a[3])).slice(0, 10);
  }
  function masamHtml(d, m, yt, gr, dv) {
    if (!d.gorevim || !m) return "";
    gorevStil();
    if (!document.getElementById("vlMasamStil")) { const s = document.createElement("style"); s.id = "vlMasamStil";
      s.textContent = `.vlm-l{margin:10px 0 0}.vlm-l button{display:flex;align-items:center;gap:11px;width:100%;min-height:58px;padding:9px 11px;margin:0 0 8px;border:0;border-radius:13px;text-align:left;font:inherit;color:var(--txt);background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2)}
        .vlm-l button.acil{box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.6)}.vlm-l button.canli{box-shadow:inset 0 0 0 2px #e8283c}
        .vlm-l i{flex:none;width:34px;height:34px;border-radius:10px;display:grid;place-items:center;font-style:normal;font-size:17px;background:rgba(76,123,217,.2)}
        .vlm-l span{flex:1;min-width:0;overflow-wrap:anywhere}.vlm-l b{display:block;font-size:15px;line-height:1.3}.vlm-l small{display:block;margin-top:2px;font-size:13.5px;line-height:1.35;color:var(--txt2)}
        .vlm-l em{display:block;margin-top:2px;font-style:normal;font-size:13px;color:#FFD98C}.vlm-l u{flex:none;text-decoration:none;font-size:20px;color:var(--mut)}
        .vlm-k{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin:12px 0 0}.vlm-k button{min-height:46px;padding:8px;border:0;border-radius:12px;font:inherit;font-size:14px;font-weight:700;color:var(--txt);background:rgba(255,255,255,.07)}
        .vlm-y summary{min-height:46px;display:flex;align-items:center;font-size:14.5px;font-weight:700;cursor:pointer;margin-top:6px}`; document.head.appendChild(s); }
    const l = masaIsleri(m, yt, gr, dv), y = masaYapilan(m, yt, gr), t = simdi();
    const satir = x => `<button type="button" class="${x.canli ? "canli" : x.son - t < 6 * 36e5 ? "acil" : ""}" onclick="${x.js}"><i aria-hidden="true">${x.ik}</i><span><b>${e(x.b || "")}</b><small>${e(x.k)}</small>${!x.canli && x.son < Infinity ? `<em>kalan ${kalanYazi(x.son)}</em>` : ""}</span><u aria-hidden="true">›</u></button>`;
    const kis = [[typeof window.randevuAc === "function", "Randevularım", "vlMasaAc('randevu')"], [typeof cimerEkrani === "function", "CİMER", "vlMasaAc('cimer')"], [typeof window.sohbetEkrani === "function", "İl sohbeti", "vlMasaAc('sohbet')"], [!!(yt && yt.vali), "İl yatırımları", "vlMasaGit('yetki')"]].filter(x => x[0]);
    return `<section class="vlx-kart vlx-makam" id="vlMasam"><h2>Masandaki işler <span class="kucuk">${l.length}</span></h2>
      <p class="alt">Randevular, halkın talepleri, CİMER, görevler ve mesajlar tek listede. Dokununca o işe gidersin.</p>
      <div class="vlm-l">${l.slice(0, 6).map(satir).join("") || bos("Masan temiz, bekleyen işin yok.")}</div>
      ${l.length > 6 ? `<details class="vlm-y"><summary>${n(l.length - 6)} iş daha</summary><div class="vlm-l">${l.slice(6).map(satir).join("")}</div></details>` : ""}
      <div class="vlm-k">${kis.map(x => `<button type="button" onclick="${x[2]}">${x[1]}</button>`).join("")}</div>
      ${y.length ? `<details class="vlm-y"><summary>Yapılan ve kaçırılan işler</summary>${y.map(x => `<div class="vl-satir"><div class="vlx-s-g"><b>${x[0] ? "✓" : "✗"} ${e(x[1] || "")}</b><span class="kucuk">${e(x[2])} · ${tarihSaat(x[3])}</span></div></div>`).join("")}</details>` : ""}</section>`;
  }
  function davetHtml(list) {
    if (!(list || []).length) return "";
    gorevStil();
    return list.map(k => `<section class="vlx-kart vlx-makam"><h2>İl Koordinasyon Kurulu daveti</h2>
      <p class="alt">${e(k.il)} Valisi ${e(k.vali)} seni kurula davet etti (${e(k.rol)}). Toplantı ${tarihSaat(k.bit)} tarihinde biter · ${k.katilan}/${k.davetli} katılım.</p>
      <b>${e(k.konu)}</b><p class="alt" style="margin:4px 0 8px">${e(k.gundem)}</p>
      ${k.katildi ? `<div class="vlx-bekle">Kurula katıldın${k.gorus ? ": “" + e(k.gorus) + "”" : "."}</div>`
        : `<div class="alan"><label for="vlKG${Number(k.id)}">Görüşün (isteğe bağlı, en çok 600 karakter)</label><textarea id="vlKG${Number(k.id)}" rows="3" maxlength="600" placeholder="Kurula sunacağın görüş ya da öneri"></textarea></div>
           <button class="btn altin" onclick="vlKurulKatil(${Number(k.id)})">Kurula katıl</button>`}</section>`).join("");
  }
  /* VALI_HIMAYE_20261215 · Destek #2211: dernek etkinliğini valilik himayesine al */
  window.vlHimaye = async id => { if (!await onayla("Valilik himayesi", "Etkinlik valilik himayesine alınır: ile katkısı ve derneğin kazanacağı etki puanı 1,5 katına çıkar. Haftada en çok 2 etkinlik himaye edilebilir.", "Himayene al")) return; return calis(() => rpc("vali_himaye_ver", { p_etkinlik: Number(id) }), "Etkinlik valilik himayesine alındı."); };
  window.vlGorevAc = id => {
    const m = window._vlMasa || {}, g = (m.acik || []).find(x => Number(x.id) === Number(id)); if (!g) return toast("Görev bulunamadı.", true);
    const sec = g.secenekler || [];
    const olc = Number(((window._vlButce || {}).olcek)) || 0;
    const tl0 = x => Number(x) ? ` · ${olc ? mly(Number(x) / olc) : tl(x)} (valilik ödeneğinden)` : " · bedelsiz";
    const etki = x => [Number(x.memnuniyet) ? `memnuniyet ${x.memnuniyet > 0 ? "+" : ""}${String(x.memnuniyet).replace(".", ",")}` : "", Number(x.gelisim) ? `gelişim +${String(x.gelisim).replace(".", ",")}` : ""].filter(Boolean).join(" · ");
    const mm = modal(`<div class="vlx-modal"><h3 style="font-size:19px;font-weight:800">${e(g.baslik)}</h3><p class="alt" style="margin-top:6px">${e(g.aciklama || "")}</p>
      ${sec.length ? `<div class="vlx-secenek" role="radiogroup" aria-label="Valilik kararı">${sec.map((x, i) => `<label><input type="radio" name="vlGS" value="${e(x.kod)}"${i === 0 ? " checked" : ""}><span><b>${e(x.ad)}</b><small>${e(x.aciklama || "")}${etki(x) ? " · " + etki(x) : ""}${tl0(x.maliyet)}</small></span></label>`).join("")}</div>` : ""}
      ${g.rapor_min > 0 ? `<div class="alan"><label for="vlGR">${g.kod === "asayis_rapor" ? "Asayiş raporu" : g.kod === "toren" ? "Tören konuşman" : "Rapor / açıklama"} (en az ${g.rapor_min} karakter)</label><textarea id="vlGR" rows="5" maxlength="2000" placeholder="Ne yaptığını ve aldığın önlemleri yaz. Denetim, eylem ve afet açıklamaları gazetede yayımlanır."></textarea><div class="kucuk" id="vlGRS">0 / ${g.rapor_min}</div></div>` : ""}
      <button class="btn altin" id="vlGT">Tamamla</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>`);
    const ta = mm.querySelector("#vlGR"); if (ta) ta.oninput = () => { mm.querySelector("#vlGRS").textContent = ta.value.trim().length + " / " + g.rapor_min; };
    mm.querySelector("#vlGT").onclick = async ev => {
      const s = mm.querySelector('input[name="vlGS"]:checked'), r = ta ? ta.value.trim() : "";
      if (g.rapor_min > 0 && r.length < g.rapor_min) return toast(`En az ${g.rapor_min} karakter yazmalısın.`, true);
      ev.target.disabled = true;
      try { const d = await rpc("vali_gorev_tamamla", { p_gorev: Number(g.id), p_secim: s ? s.value : null, p_rapor: r });
        modalKapat(); toast(`Görev tamamlandı${Number(d.kidem) > 0 ? " · +" + String(d.kidem).replace(".", ",") + " kıdem" : ""}.`); ozetOn.t = 0; await window.valilikEkrani();
      } catch (err) { toast(hataCevir(err.message), true); ev.target.disabled = false; }
    };
  };
  window.vlKurulForm = () => {
    const mm = modal(`<div class="vlx-modal"><h3 style="font-size:19px;font-weight:800">İl Koordinasyon Kurulu</h3>
      <p class="alt" style="margin-top:6px">Kurul 2 saat toplantıda kalır; davetliler bildirim alır, katılıp görüş yazabilir. Katılan her üye il gelişimini artırır.</p>
      <div class="alan"><label for="vlKK">Konu</label><input type="text" id="vlKK" maxlength="120" placeholder="Ör. Kış hazırlıkları ve ulaşım"></div>
      <div class="alan"><label for="vlKGd">Gündem (en az 30 karakter)</label><textarea id="vlKGd" rows="4" maxlength="1500" placeholder="Kurulda görüşülecek maddeler"></textarea></div>
      <button class="btn altin" id="vlKT">Kurulu topla</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>`);
    mm.querySelector("#vlKT").onclick = async ev => {
      ev.target.disabled = true;
      try { const d = await rpc("vali_kurul_ac", { p_konu: mm.querySelector("#vlKK").value, p_gundem: mm.querySelector("#vlKGd").value });
        modalKapat(); toast(`Kurul toplandı · ${n(d.davet || 0)} kişi davet edildi.`); await window.valilikEkrani();
      } catch (err) { toast(hataCevir(err.message), true); ev.target.disabled = false; }
    };
  };
  window.vlKurulKatil = id => calis(() => rpc("vali_kurul_katil", { p_kurul: Number(id), p_gorus: (document.getElementById("vlKG" + Number(id)) || {}).value || null }), "Kurula katıldın.");

  function emirBedel(k) {
    const b = ((window._vlButce || {}).bedeller || {})[k]; if (b == null) return "";
    return k === "takviye" ? ` · Bakanlık gideri ${mly(b)}` : ` · valilik ödeneğinden ${mly(b)}`;
  }
  function makamHtml(d) {
    const g = d.gorevim; if (!g) return "";
    const sonraki = g.son_karar ? new Date(g.son_karar).getTime() + 6 * 36e5 : 0, bekle = sonraki > simdi();
    const ilk = Object.keys(EMIR)[0];
    return `<section class="vlx-kart vlx-makam"><div class="vlx-m-ust"><span class="vlx-plaka" style="height:38px;min-width:54px;font-size:21px">${plaka(g.il_id)}</span><div><h2>${e(g.il)} Valiliği</h2><div class="kucuk">Atayan ${e(g.atayan || "—")} · ${tarihSaat(g.bas)} tarihinden beri</div></div></div>
      <p class="alt">İlin valisisin. İl emirleri ve görev kararlarının gideri, İçişleri Bakanlığının ilin emrine gönderdiği <b>valilik ödeneğinden</b> karşılanır (Bütçe sekmesi); ödenek yetmezse gerekçeli ek ödenek istersin, Bakanlık kabul ya da ret eder. Tören, ziyaret, kurul, denetim, rapor ve CİMER gibi rutin valilik işleri bedelsizdir. Takviye güvenlik kuvveti Bakanlıktan istenir. İki emir arasında 6 saat gerekir. İlindeki toplumsal olaylarda sert önlem yetkin vardır (gideri yine valilik ödeneğinden). Vali kamu görevlisidir ve tek görevlidir (siyaset yasağı): görevdeyken partiye üye olamaz, bağımsızdır; avukatlık yapamaz, dernek, sendika ya da ticaret odası başkanlığı yürütemez. Aday olursan ya da başka bir devlet görevine geçersen valiliğin kendiliğinden sona erer. Kürsü'de "T.C. ${e(g.il)} Valiliği" kurumsal kimliğiyle paylaşım yapabilirsin; adının yanında her yerde valilik unvanın görünür.</p>
      ${kv("Görev süresi", g.bitis ? tarihSaat(g.bitis) + " tarihine kadar" : "Süresiz (Cumhurbaşkanı görevden alana kadar)")}${kv("Günlük maaş", tl(d.gunluk_maas))}${g.son_karar ? kv("Son il emri", tarihSaat(g.son_karar)) : ""}
      <h3 style="font-size:15px;margin:14px 0 2px">İl emri</h3>
      ${bekle ? `<div class="vlx-bekle">Yeni emir ${tarihSaat(sonraki)} tarihinde verilebilir (kalan ${kalan(sonraki - simdi()).replace(/:\d\d$/, "")}).</div>` : ""}
      <input type="hidden" id="vlEmir" value="${ilk}">
      <div class="vlx-emir" role="group" aria-label="İl emri türü">${Object.keys(EMIR).map(k => `<button type="button" data-vl-emir="${k}" aria-pressed="${k === ilk}" onclick="vlEmirSec('${k}')"><b>${EMIR[k][0]}</b><small>${EMIR[k][1]}${emirBedel(k)}</small></button>`).join("")}</div>
      <div class="alan"><label for="vlGerekce">Gerekçe (en az 25 karakter)</label><textarea id="vlGerekce" maxlength="1500" rows="3" placeholder="Neden bu önlemi alıyorsun? Gündem'de ve kayıtlarda görünür."></textarea></div>
      <div class="vl-iki"><button class="btn altin" ${bekle ? "disabled" : ""} onclick="vlEmirVer(${g.atama_id})">Emri ver</button><button class="btn tehlike" onclick="vlIstifa()">Valilikten istifa et</button></div></section>`;
  }
  window.vlEmirSec = k => { const h = $("#vlEmir"); if (h) h.value = k; document.querySelectorAll("[data-vl-emir]").forEach(b => b.setAttribute("aria-pressed", String(b.dataset.vlEmir === k))); };

  /* ------------------------------------------------------------------ 04.12.2026 · Valilik ödeneği (sunucu: zz_20261204_valilik_odenek.sql) */
  const TALEP_DURUM = { bekliyor: "Karar bekliyor", kabul: "Kabul edildi", kismi: "Kısmen kabul", red: "Reddedildi", dustu: "Süresi doldu", iptal: "Geri çekildi" };
  const HAREKET = { odenek: "Ödenek", gider: "Harcama", iade: "Geri çekildi" };
  function talepSatir(v) {
    const ad = v.tur === "takviye" ? "Takviye güvenlik kuvveti" : `Ek ödenek · ${mly(v.tutar)}`;
    return `<div class="vl-satir"><div class="vlx-s-g"><b>${ad}</b> · ${e(TALEP_DURUM[v.durum] || v.durum)}${v.onaylanan != null && v.tur !== "takviye" && v.durum !== "red" ? " · " + mly(v.onaylanan) : ""}
      <span class="kucuk">${tarihSaat(v.olusturma)}${v.karar_veren_ad ? " · karar " + e(v.karar_veren_ad) : ""}${v.karar_notu ? " · “" + e(v.karar_notu) + "”" : ""}</span></div></div>`;
  }
  function butceHtml(b) {
    const v = b.vali, lim = b.limit || {};
    return `<section class="vlx-kart vlx-makam"><h2>${e(v.il)} Valiliği ödeneği</h2>
      <div class="vlx-ozet"><b>${mly(v.kasa)}</b><span>kullanılabilir ödenek<br>İçişleri Bakanlığı ilin emrine gönderir</span></div>
      <p class="alt">Gerçekte olduğu gibi valilik, bakanlık kasasını doğrudan kullanmaz: Bakanlık ödeneği ilin emrine gönderir, vali bu ödenek kadar harcar. Ödenek yetmezse gerekçeli ek ödenek istersin; Bakanlık kabul eder, kısmen kabul eder ya da reddeder. Karar verilmeyen talep 48 saatte düşer.</p>
      ${v.acik ? `<div class="vlx-bekle"><b>${v.acik.tur === "takviye" ? "Takviye güvenlik talebi" : "Ek ödenek talebi · " + mly(v.acik.tutar)}</b> İçişleri Bakanlığının kararını bekliyor (son ${tarihSaat(v.acik.son)}).<br><button class="btn ikinci" style="margin-top:8px" onclick="vlTalepGeriCek(${Number(v.acik.id)})">Talebi geri çek</button></div>`
        : `<h3 style="font-size:15px;margin:14px 0 2px">Ek ödenek iste</h3>
      <div class="alan"><label for="vlOT">Tutar (milyar ₺, ${String(lim.en_az || 0.05).replace(".", ",")}–${lim.en_cok || 5})</label><input type="number" id="vlOT" inputmode="decimal" min="${lim.en_az || 0.05}" max="${lim.en_cok || 5}" step="0.05" value="0.5"></div>
      <div class="alan"><label for="vlOG">Gerekçe (en az 30 karakter)</label><textarea id="vlOG" rows="3" maxlength="1500" placeholder="Ödeneği hangi işte kullanacaksın? Ör. kış tedbirleri, afet hazırlığı, asayiş uygulamaları"></textarea></div>
      <button class="btn altin" onclick="vlOdenekIste()">Talebi Bakanlığa gönder</button>`}
      <h3 style="font-size:15px;margin:16px 0 4px">Hareketler</h3>
      ${(v.hareketler || []).map(h => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(HAREKET[h.tur] || h.tur)}</b> · <span style="color:${Number(h.tutar) < 0 ? "#ff8a8a" : "#7ddc9a"}">${Number(h.tutar) > 0 ? "+" : ""}${mly(h.tutar)}</span><span class="kucuk">${tarihSaat(h.zaman)} · ${e(h.aciklama || "")} · bakiye ${mly(h.bakiye)}</span></div></div>`).join("") || bos("Henüz hareket yok. Bakanlık ödenek gönderince burada görünür.")}
      <h3 style="font-size:15px;margin:16px 0 4px">Talepler</h3>
      ${(v.talepler || []).map(talepSatir).join("") || bos("Henüz talep yok.")}</section>`;
  }
  function odenekHtml(b) {
    const k = b.bakanlik;
    return `<section class="vlx-kart" style="box-shadow:inset 0 0 0 1.5px rgba(76,123,217,.55)"><h2>İçişleri Bakanlığı · valilik ödenekleri</h2>
      <div class="vlx-ozet"><b>${mly(k.kasa)}</b><span>bakanlık kasası<br>valiliklere buradan ödenek gönderilir</span></div>
      <p class="alt">Valiler yalnız illerine gönderdiğin ödenek kadar harcama yapabilir. Ek ödenek taleplerini kabul eder, tutarı düşürerek kısmen kabul eder ya da reddedersin. Talepsiz ödenek gönderebilir, kullanılmayan ödeneği geri çekebilirsin.</p>
      <h3 style="font-size:15px;margin:12px 0 4px">Bekleyen talepler <span class="kucuk">${(k.bekleyen || []).length}</span></h3>
      ${(k.bekleyen || []).map(v => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(v.il)}</b> · ${e(v.vali || "")} · ${v.tur === "takviye" ? "Takviye güvenlik kuvveti (Bakanlık gideri " + mly(v.tutar) + ")" : "Ek ödenek " + mly(v.tutar)}
        <span class="kucuk">Gerekçe: ${e(v.gerekce)}</span><span class="kucuk">İl ödeneği şu an ${mly(v.il_kasa)} · son karar ${tarihSaat(v.son)}</span>
        <div class="vl-iki" style="margin-top:8px"><button class="btn altin" onclick="vlTalepKarar(${Number(v.id)},true)">${v.tur === "takviye" ? "Onayla, sevk et" : "Kabul et"}</button><button class="btn ikinci" onclick="vlTalepKarar(${Number(v.id)},false)">Reddet</button></div></div></div>`).join("") || bos("Bekleyen talep yok.")}
      <h3 style="font-size:15px;margin:16px 0 4px">İl ödenekleri</h3>
      ${(k.iller || []).map(i => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(i.il)}</b> · ${mly(i.kasa)}<span class="kucuk">${i.vali ? "Vali " + e(i.vali) : "vali yok"} · son 7 günde harcanan ${mly(i.harcanan_7g)}</span>
        <div class="vl-iki" style="margin-top:6px"><button class="btn ikinci" onclick="vlOdenekGonder(${Number(i.il_id)},'${e(i.il)}')">Ödenek gönder</button>${Number(i.kasa) > 0 ? `<button class="btn ikinci" onclick="vlOdenekGeriAl(${Number(i.il_id)},'${e(i.il)}',${Number(i.kasa)})">Geri çek</button>` : ""}</div></div></div>`).join("") || bos("Görevde vali olan il yok.")}
      <h3 style="font-size:15px;margin:16px 0 4px">Son kararlar</h3>
      ${(k.son_kararlar || []).map(v => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(v.il)}</b> · ${v.tur === "takviye" ? "Takviye" : "Ödenek " + mly(v.tutar)} · ${e(TALEP_DURUM[v.durum] || v.durum)}${v.onaylanan != null && v.tur !== "takviye" ? " · " + mly(v.onaylanan) : ""}<span class="kucuk">${v.karar_at ? tarihSaat(v.karar_at) : ""}${v.karar_veren ? " · " + e(v.karar_veren) : ""}</span></div></div>`).join("") || bos("Henüz karar yok.")}</section>`;
  }
  const sayiOku = v => Number(String(v || "").replace(",", "."));
  window.vlOdenekIste = () => { const t = sayiOku($("#vlOT").value), g = ($("#vlOG").value || "").trim();
    if (!(t > 0)) return toast("Geçerli bir tutar yaz.", true); if (g.length < 30) return toast("Gerekçe en az 30 karakter olmalı.", true);
    return calis(() => rpc("vali_odenek_iste", { p_tur: "odenek", p_tutar: t, p_gerekce: g }), "Ödenek talebi İçişleri Bakanlığına gönderildi."); };
  window.vlTalepGeriCek = async id => { if (!await onayla("Talebi geri çek", "Talep Bakanlığın listesinden kalkar.", "Geri çek", true)) return; return calis(() => rpc("vali_odenek_geri_cek", { p_talep: id }), "Talep geri çekildi."); };
  const tutarModal = (baslik, aciklama, varsay, dugme, cb, notEtiket) => {
    const mm = modal(`<div class="vlx-modal"><h3 style="font-size:19px;font-weight:800">${baslik}</h3><p class="alt" style="margin-top:6px">${aciklama}</p>
      ${varsay != null ? `<div class="alan"><label for="vlMT">Tutar (milyar ₺)</label><input type="number" id="vlMT" inputmode="decimal" min="0.01" step="0.05" value="${varsay}"></div>` : ""}
      <div class="alan"><label for="vlMN">${notEtiket || "Not (isteğe bağlı)"}</label><textarea id="vlMN" rows="2" maxlength="600"></textarea></div>
      <button class="btn altin" id="vlMOk">${dugme}</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button></div>`);
    mm.querySelector("#vlMOk").onclick = async ev => { ev.target.disabled = true; const t = mm.querySelector("#vlMT"); modalKapat();
      await cb(t ? sayiOku(t.value) : null, mm.querySelector("#vlMN").value.trim() || null); };
  };
  window.vlTalepKarar = (id, kabul) => {
    const v = (((window._vlButce || {}).bakanlik || {}).bekleyen || []).find(x => Number(x.id) === Number(id)); if (!v) return toast("Talep bulunamadı.", true);
    if (!kabul) return tutarModal(`${e(v.il)} · talebi reddet`, "Vali gerekçeni bildirim olarak görür.", null, "Reddet", (_, nt) => calis(() => rpc("icisleri_odenek_karar", { p_talep: id, p_kabul: false, p_tutar: null, p_not: nt }), "Talep reddedildi."), "Ret gerekçesi (isteğe bağlı)");
    if (v.tur === "takviye") return tutarModal(`${e(v.il)} · takviye güvenlik`, `Kuvvet iline sevk edilir; gider (${mly(v.tutar)}) bakanlık kasasından karşılanır.`, null, "Onayla, sevk et", (_, nt) => calis(() => rpc("icisleri_odenek_karar", { p_talep: id, p_kabul: true, p_tutar: null, p_not: nt }), "Takviye kuvvet sevk edildi."));
    tutarModal(`${e(v.il)} · ek ödenek`, `Talep edilen ${mly(v.tutar)}. Tutarı düşürürsen kısmen kabul etmiş olursun.`, v.tutar, "Ödeneği gönder",
      (t, nt) => calis(() => rpc("icisleri_odenek_karar", { p_talep: id, p_kabul: true, p_tutar: t, p_not: nt }), "Ödenek valiliğe aktarıldı."));
  };
  window.vlOdenekGonder = (il, ad) => tutarModal(`${e(ad)} Valiliğine ödenek`, "Tutar bakanlık kasasından ilin valilik ödeneğine aktarılır.", 0.5, "Gönder",
    (t, nt) => calis(() => rpc("icisleri_odenek_gonder", { p_il: il, p_tutar: t, p_not: nt }), "Ödenek gönderildi."));
  window.vlOdenekGeriAl = (il, ad, kasa) => tutarModal(`${e(ad)} · ödeneği geri çek`, `Valilikte ${mly(kasa)} kullanılmamış ödenek var. Geri çekilen tutar bakanlık kasasına döner.`, kasa, "Geri çek",
    (t, nt) => calis(() => rpc("icisleri_odenek_geri_al", { p_il: il, p_tutar: t, p_not: nt }), "Ödenek geri çekildi."));

  /* 08.12.2026: Valiler Kararnamesi — bütün valilerin yeri tek kararla değişir; başarılı vali büyük ile gider, sıralamada küçük bir kura payı vardır. */
  function kararnameHtml(k) {
    if (!k || !k.yetkili) return "";
    const l = k.valiler || [], bekle = k.sonraki && new Date(k.sonraki).getTime() > Date.now();
    return `<section class="vlx-kart" id="vlKararname" style="box-shadow:inset 0 0 0 1.5px rgba(242,179,61,.6)"><h2>Valiler Kararnamesi <span class="kucuk">tek tuşla bütün valilerin yeri değişir</span></h2>
      <p class="alt">Tek kararla görevdeki bütün valilerin yeri değişir. Sistem son 30 gündeki görev karnesine, faaliyetlere ve aktifliğe bakar: başarılı valiler daha büyük illere atanır, sıralamada küçük bir kura payı vardır. Kimse aynı ilde kalmaz, kimse görevden alınmaz. ${n(k.bekleme_gun)} günde bir çıkarılabilir.</p>
      ${l.length ? `<details><summary class="kucuk" style="cursor:pointer;padding:8px 0">Valilerin başarı puanları (${n(l.length)})</summary>${l.map(v => `<div class="kv"><span class="k">${e(v.vali)} · ${e(v.il)}</span><span class="v">${n(v.puan)}</span></div>`).join("")}</details>` : ""}
      ${k.son ? `<p class="kucuk">Son kararname: ${tarihSaat(k.son.zaman)} · ${e(k.son.makam)} ${e(k.son.imzalayan)} · ${n(k.son.vali_sayi)} vali</p>` : ""}
      ${bekle ? `<p class="kucuk">Yeni kararname ${tarihSaat(k.sonraki)} tarihinden sonra çıkarılabilir.</p>`
        : l.length < k.en_az ? `<p class="kucuk">Kararname için görevde en az ${n(k.en_az)} vali olmalı.</p>`
        : `<div class="alan"><label for="vlKarGerekce">Gerekçe (en az 20 karakter)</label><textarea id="vlKarGerekce" maxlength="500" rows="3" placeholder="Örnek: Valilerimizin tecrübesinden farklı illerde yararlanılması"></textarea></div>
        <button class="btn altin" onclick="vlKararnameCikar()">Kararnameyi imzala</button>`}</section>`;
  }
  window.vlKararnameCikar = async () => {
    const g = (($("#vlKarGerekce") || {}).value || "").trim(), k = window._vlKararname || {};
    if (g.length < 20) return toast("Gerekçe en az 20 karakter olmalı.", true);
    if (!await onayla("Valiler Kararnamesi", `Görevdeki ${n((k.valiler || []).length)} valinin ili hemen değişecek ve karar Resmî Gazete'de yayımlanacak. Geri alınamaz; yeni kararname ${n(k.bekleme_gun)} gün sonra çıkarılabilir.`, "İmzala", true)) return;
    return calis(() => rpc("vali_kararname", { p_gerekce: g }), "Valiler Kararnamesi yayımlandı.");
  };

  /* 10.12.2026: Vali atama ekranı sadeleştirildi — aranabilir aday ve il listeleri, Türkçe alfabetik sıra, filtre düğmeleri.
     Uzun yerel <select> listeleri kaldırıldı; #vlAday / #vlIl gizli alanları korunur (vlAdayAta, vlBuIleAta, vlAta onları kullanır). */
  const TRK = new Intl.Collator("tr-TR", { sensitivity: "base", numeric: true });
  const ara = x => String(x || "").toLocaleLowerCase("tr-TR").replace(/[çğıöşüâîû]/g, c => ({ ç: "c", ğ: "g", ı: "i", ö: "o", ş: "s", ü: "u", â: "a", î: "i", û: "u" })[c]).replace(/̇/g, "");
  if (!window._vlAtaF) window._vlAtaF = { aday: "bekleyen", il: "bos", adayAra: "", ilAra: "" };
  function atamaStil() {
    if (document.getElementById("vlAtaStil")) return;
    const s = document.createElement("style"); s.id = "vlAtaStil";
    s.textContent = `
      .vla-adim{display:flex;align-items:center;gap:8px;margin:14px 0 8px;font-size:15px;font-weight:800}
      .vla-adim i{font-style:normal;flex:none;width:24px;height:24px;border-radius:50%;display:grid;place-items:center;font-size:13px;background:#4C7BD9;color:#fff}
      .vla-ara{width:100%;min-width:0;box-sizing:border-box;font-size:16px;min-height:46px;padding:10px 12px;border-radius:12px;border:0;background:var(--panel2);color:var(--txt);box-shadow:inset 0 0 0 1px var(--line2);color-scheme:dark}
      .vla-ara::placeholder{color:var(--mut)}
      .vla-ara:focus{outline:none;box-shadow:inset 0 0 0 2px #4C7BD9}
      .vla-fil{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0}
      .vla-fil button{flex:1 1 auto;min-height:40px;padding:6px 10px;border-radius:999px;font-size:13.5px;font-weight:700;color:var(--txt2);background:var(--panel2);box-shadow:inset 0 0 0 1px var(--line2)}
      .vla-fil button[aria-pressed=true]{color:#fff;background:rgba(76,123,217,.30);box-shadow:inset 0 0 0 1.5px #4C7BD9}
      .vla-liste{max-height:300px;overflow-y:auto;-webkit-overflow-scrolling:touch;border-radius:12px;background:rgba(0,0,0,.18);box-shadow:inset 0 0 0 1px var(--line2)}
      .vla-oge{display:flex;width:100%;align-items:center;gap:10px;padding:10px 12px;min-height:52px;text-align:left;background:transparent;color:var(--txt);border-bottom:1px solid var(--line2)}
      .vla-oge:last-child{border-bottom:0}
      .vla-oge .vla-g{flex:1;min-width:0;overflow-wrap:anywhere}
      .vla-oge b{display:block;font-size:15px;line-height:1.3}
      .vla-oge small{display:block;font-size:12.5px;color:var(--mut);line-height:1.35;margin-top:1px}
      .vla-oge .vla-tik{flex:none;width:22px;height:22px;border-radius:50%;box-shadow:inset 0 0 0 2px var(--line)}
      .vla-oge[aria-selected=true]{background:rgba(76,123,217,.18)}
      .vla-oge[aria-selected=true] .vla-tik{box-shadow:inset 0 0 0 7px #4C7BD9}
      .vla-oge .vlx-plaka{min-width:38px;height:26px;font-size:14px}
      .vla-etk{flex:none;white-space:nowrap;font-size:11.5px;font-weight:700;padding:3px 8px;border-radius:999px;background:rgba(76,123,217,.18);color:#B5CBFF}
      .vla-etk.bos{background:rgba(242,179,61,.16);color:#FFD98C}
      .vla-say{font-size:12.5px;color:var(--mut);margin:6px 2px 0}
      .vla-ozet{margin:14px 0 10px;padding:12px;border-radius:12px;background:var(--panel2);font-size:14.5px;line-height:1.45;box-shadow:inset 0 0 0 1px var(--line2)}
      .vla-ozet.hazir{box-shadow:inset 0 0 0 1.5px #F2B33D;background:linear-gradient(160deg,rgba(242,179,61,.12),transparent 70%),var(--panel2)}`;
    document.head.appendChild(s);
  }
  function atamaVeri() {
    const d = window._vlDurum || {}, vali = {};
    (d.valiler || []).forEach(v => { vali[v.il_id] = v; });
    const adaylar = (d.adaylar || []).filter(a => !a.engel && !/^Silinmis_/i.test(a.kad || "")).slice().sort((x, y) => TRK.compare(x.kad || "", y.kad || ""));
    const iller = (d.iller || []).slice().sort((x, y) => TRK.compare(x.ad || "", y.ad || ""));
    const tek = {}, tekIl = {}; (d.teklifler || []).forEach(x => { tek[x.kad] = x; tekIl[x.il_id] = x; });
    return { adaylar, iller, vali, tek, tekIl };
  }
  function adayListeHtml() {
    const { adaylar, tek } = atamaVeri(), f = window._vlAtaF, q = ara(f.adayAra), sec = (document.getElementById("vlAday") || {}).value || "";
    const l = adaylar.filter(a => (f.aday === "hepsi" || (f.aday === "bekleyen" ? !a.il : !!a.il)) && (!q || ara(a.kad).includes(q) || ara(a.il).includes(q) || ara(a.ev_il).includes(q)));
    return (l.length ? l.map(a => `<button type="button" class="vla-oge" role="option" aria-selected="${a.kad === sec}" data-kad="${e(a.kad)}" onclick="vlAdaySec(this.dataset.kad)">
        <span class="vla-tik" aria-hidden="true"></span><span class="vla-g"><b>${e(a.kad)}</b><small>${a.il ? e(a.il) + " Valisi" : tek[a.kad] ? e(tek[a.kad].il) + " teklifine cevap bekleniyor" : "Atama bekliyor"}${a.ev_il ? " · ikamet " + e(a.ev_il) : ""}</small></span>
        ${a.il ? `<span class="vla-etk">görevde</span>` : `<span class="vla-etk bos">${tek[a.kad] ? "teklif gitti" : "bekliyor"}</span>`}</button>`).join("")
      : `<div class="bos" style="padding:14px 12px">${q ? "Aramana uyan aday yok." : "Bu filtrede aday yok."}</div>`) ;
  }
  function ilListeHtml() {
    const { iller, vali, tekIl } = atamaVeri(), f = window._vlAtaF, q = ara(f.ilAra), sec = Number((document.getElementById("vlIl") || {}).value) || 0;
    const l = iller.filter(i => (f.il === "hepsi" || (f.il === "bos" ? !vali[i.id] : !!vali[i.id])) && (!q || ara(i.ad).includes(q) || plaka(i.id) === q.padStart(2, "0") || (vali[i.id] && ara(vali[i.id].vali).includes(q))));
    return l.length ? l.map(i => `<button type="button" class="vla-oge" role="option" aria-selected="${Number(i.id) === sec}" onclick="vlIlSec(${Number(i.id)})">
        <span class="vlx-plaka" aria-hidden="true">${plaka(i.id)}</span><span class="vla-g"><b>${e(i.ad)}</b><small>${vali[i.id] ? "Vali: " + e(vali[i.id].vali) : "Valisi yok"}${tekIl[i.id] ? " · teklif gitti: " + e(tekIl[i.id].kad) : ""}</small></span>
        <span class="vla-tik" aria-hidden="true"></span></button>`).join("")
      : `<div class="bos" style="padding:14px 12px">${q ? "Aramana uyan il yok." : "Bu filtrede il yok."}</div>`;
  }
  function atamaOzetHtml() {
    const { adaylar, iller, vali, tekIl } = atamaVeri(), k = (document.getElementById("vlAday") || {}).value || "", id = Number((document.getElementById("vlIl") || {}).value) || 0;
    const a = adaylar.find(x => x.kad === k), il = iller.find(x => Number(x.id) === id), v = il && vali[il.id];
    if (!a && !il) return `<div class="vla-ozet">Önce bir aday, sonra bir il seç.</div>`;
    return `<div class="vla-ozet${a && il ? " hazir" : ""}"><b>${a ? e(a.kad) : "Aday seçilmedi"}</b> → <b>${il ? e(il.ad) + " Valiliği" : "il seçilmedi"}</b>
      ${a && a.il ? `<br><span class="kucuk">${e(a.il)} Valiliğinden ayrılıp yeni iline geçer.</span>` : ""}${a && !a.il ? `<br><span class="kucuk">Önce teklif gider. ${e(a.kad)} 24 saat içinde kabul ederse göreve başlar.</span>` : ""}${v ? `<br><span class="kucuk">${a && a.il ? `${e(il.ad)} Valisi ${e(v.vali)} görevden alınmış olur.` : `Kabul edilene kadar ${e(il.ad)} Valisi ${e(v.vali)} görevinde kalır.`}</span>` : ""}${a && !a.il && il && tekIl[il.id] ? `<br><span class="kucuk">${e(tekIl[il.id].kad)} adına bu il için bekleyen teklif geri çekilir.</span>` : ""}</div>`;
  }
  function atamaYenile(ne) {
    const L = id => document.getElementById(id);
    if ((!ne || ne === "aday") && L("vlAdayListe")) L("vlAdayListe").innerHTML = adayListeHtml();
    if ((!ne || ne === "il") && L("vlIlListe")) L("vlIlListe").innerHTML = ilListeHtml();
    if (L("vlAtaOzet")) L("vlAtaOzet").innerHTML = atamaOzetHtml();
    if (L("vlAtaDug")) { const s = (L("vlAday") || {}).value || "", a = atamaVeri().adaylar.find(x => x.kad === s); L("vlAtaDug").textContent = a && a.il ? "Bu ile ata" : "Valilik teklif et"; }
    document.querySelectorAll("[data-vla-f]").forEach(b => { const [t, v] = b.dataset.vlaF.split(":"); b.setAttribute("aria-pressed", String(window._vlAtaF[t] === v)); });
  }
  window.vlAtaFiltre = (t, v) => { window._vlAtaF[t] = v; atamaYenile(t); };
  window.vlAtaAra = (t, v) => { window._vlAtaF[t === "aday" ? "adayAra" : "ilAra"] = v; atamaYenile(t); };
  window.vlAdaySec = kad => { const h = document.getElementById("vlAday"); if (h) h.value = kad; atamaYenile("aday");
    const il = document.getElementById("vlIlAra"); if (il && !(document.getElementById("vlIl") || {}).value) setTimeout(() => il.scrollIntoView({ block: "center", behavior: "smooth" }), 60); };
  window.vlIlSec = id => { const h = document.getElementById("vlIl"); if (h) h.value = String(id); window._vlSecIl = id; atamaYenile("il"); };
  /* Dışarıdan (harita / havuz) gelen seçim: filtre seçileni gizliyorsa "Hepsi"ye geç */
  function atamaDisSecim(kad, il) {
    const { adaylar, vali } = atamaVeri(), f = window._vlAtaF;
    if (kad != null) { const a = adaylar.find(x => x.kad === kad); if (a && ((f.aday === "bekleyen" && a.il) || (f.aday === "gorevde" && !a.il))) f.aday = "hepsi"; f.adayAra = ""; const s = document.getElementById("vlAdayAra"); if (s) s.value = ""; }
    if (il != null) { if ((f.il === "bos" && vali[il]) || (f.il === "dolu" && !vali[il])) f.il = "hepsi"; f.ilAra = ""; const s = document.getElementById("vlIlAra"); if (s) s.value = ""; }
    atamaYenile();
  }

  function cbHtml(d) {
    if (!d.cb) return "";
    atamaStil();
    const { adaylar, iller, vali } = atamaVeri(), f = window._vlAtaF;
    const bosIl = iller.filter(i => !vali[i.id]).length, doluIl = iller.length - bosIl;
    const bekleyen = adaylar.filter(a => !a.il).length, gorevde = adaylar.length - bekleyen;
    if (f.aday === "bekleyen" && !bekleyen && gorevde) f.aday = "hepsi";
    if (f.il === "bos" && !bosIl) f.il = "hepsi";
    const sec = Number(window._vlSecIl) || 0;
    const fb = (t, v, ad, say) => `<button type="button" data-vla-f="${t}:${v}" aria-pressed="${f[t] === v}" onclick="vlAtaFiltre('${t}','${v}')">${ad} (${n(say)})</button>`;
    return gidenTeklifHtml(d) + kararnameHtml(window._vlKararname) + `<section class="vlx-kart" style="box-shadow:inset 0 0 0 1.5px rgba(76,123,217,.55)"><h2>Vali ataması</h2>
      <p class="alt">Havuzdaki bir adayı seç, sonra ili seç. Adaya teklif gider, 24 saat içinde kabul ederse göreve başlar. Görevdeki bir valiyi başka ile atarsan hemen geçer.</p>
      <div class="vlx-ozet"><b>${n(bosIl)}</b><span>ilde vali yok<br>${n(bekleyen)} aday atama bekliyor</span></div>
      ${adaylar.length ? `<input type="hidden" id="vlAday" value=""><input type="hidden" id="vlIl" value="${sec || ""}">
        <div class="vla-adim"><i>1</i>Aday seç</div>
        <input id="vlAdayAra" class="vla-ara" type="search" inputmode="search" autocomplete="off" placeholder="İsim, il ya da ikamet ara…" value="${e(f.adayAra)}" oninput="vlAtaAra('aday',this.value)" aria-label="Aday ara">
        <div class="vla-fil">${fb("aday", "bekleyen", "Bekleyen", bekleyen)}${fb("aday", "gorevde", "Görevde", gorevde)}${fb("aday", "hepsi", "Hepsi", adaylar.length)}</div>
        <div id="vlAdayListe" class="vla-liste" role="listbox" aria-label="Adaylar"></div>
        <div class="vla-adim"><i>2</i>İl seç</div>
        <input id="vlIlAra" class="vla-ara" type="search" inputmode="search" autocomplete="off" placeholder="İl adı, plaka ya da vali ara…" value="${e(f.ilAra)}" oninput="vlAtaAra('il',this.value)" aria-label="İl ara">
        <div class="vla-fil">${fb("il", "bos", "Valisi yok", bosIl)}${fb("il", "dolu", "Valisi var", doluIl)}${fb("il", "hepsi", "81 il", iller.length)}</div>
        <div id="vlIlListe" class="vla-liste" role="listbox" aria-label="İller"></div>
        <div id="vlAtaOzet"></div>
        <button class="btn altin" id="vlAtaDug" onclick="vlAta()">Valilik teklif et</button>` : bos("Havuzda atanabilecek aday yok. Oyuncular valilik sınavını geçince burada görünür.")}</section>`;
  }

  /* ------------------------------------------------------------------ Devlet › Hükümet: öne çıkan Valilik kartı (60 sn önbellek) */
  let ozetOn = { t: 0, d: null };
  function devletKartVeri(d) {
    const o = { id: "vlDevletKart", ikon: "vali", renk: "76,123,217", acik: "#b5cbff", etiket: "Valilik", git: "Aç", onclick: "ekranAc(valilikEkrani)" };
    if (!d) { o.baslik = "Sınavı geç, vali ol"; o.alt = "Valilik sınavını geçenler vali havuzuna girer; Cumhurbaşkanı havuzdan dilediğini bir ile atar."; return o; }
    const genel = `${d.vali} / 81 ilde vali görevde · havuzda ${d.havuz} aday`;
    if (d.durum === "vali") { o.baslik = `${d.il} Valisisin`; o.alt = "İl emri ver, makamını yönet. " + genel + "."; o.git = "Makamım"; o.onclick = "window._vlIlkSekme='makam';ekranAc(valilikEkrani)"; }
    else if (d.cb) { o.etiket = "Valilik · Cumhurbaşkanlığı"; o.baslik = Number(d.bekleyen) > 0 ? `${d.bekleyen} aday atama bekliyor` : "Vali atamaları sende"; o.alt = genel + ". Havuzdan dilediğini dilediğin ile ata ya da Valiler Kararnamesi ile bütün valilerin yerini tek tuşla değiştir."; o.git = "Ata"; o.onclick = "window._vlIlkSekme='atama';ekranAc(valilikEkrani)"; }
    else if (d.durum === "sinav") { o.baslik = "Valilik sınavın açık"; o.alt = "20 soru, en az 16 doğru. Geçersen vali havuzuna girersin."; o.git = "Sınava gir"; }
    else if (d.durum === "egitim") { o.baslik = "Akademi eğitimin sürüyor"; o.alt = `Sınav ${tarihSaat(d.egitim_bitti)} tarihinde açılır. Ders notlarını oku.`; }
    else if (d.durum === "bekle") { o.baslik = "Sınava yeniden girebileceksin"; o.alt = `Yeni deneme ${tarihSaat(d.yeni_sinav)} tarihinde açılır.`; }
    else if (d.durum === "havuz") { o.baslik = "Vali havuzundasın"; o.alt = "Cumhurbaşkanı seni bir ile atayabilir. " + genel + "."; }
    else if (d.durum === "ayrildi") { o.baslik = "Vali havuzundan çıktın"; o.alt = "Sınava yeniden girmeden havuza dönebilirsin."; o.git = "Dön"; }
    else { o.baslik = "Sınavı geç, vali ol"; o.alt = genel + ". Cumhurbaşkanı havuzdan dilediğini bir ile atar."; o.git = "Başvur"; }
    return o;
  }
  const devlette = () => { try { const h = document.querySelector("header.ust h1"); return D.sekme === "devlet" && (D.devletSekme || "hukumet") === "hukumet" && !(D.yigin || []).length && !!h && h.textContent.trim() === "Devlet"; } catch (_) { return false; } };
  function devletKartKoy(d) {
    if (!window.SO_ONE_CIKAN || !devlette()) return;
    window.SO_ONE_CIKAN.koy(devletKartVeri(d), ic => {
      const hz = ic.querySelector('.pa-hizli[data-pa-hizli="devlet"]'); if (hz) return { el: hz, yer: "afterend" };
      const sg = ic.querySelector(".segment"); if (sg) return { el: sg, yer: "beforebegin" };
      return { el: ic, yer: "afterbegin" };
    });
  }
  window.valilikDevletKart = async function () {
    try {
      if (!window.SO_ONE_CIKAN) return;
      window.SO_ONE_CIKAN.tekrarla(() => devletKartKoy(ozetOn.d));
      if (ozetOn.d && Date.now() - ozetOn.t < 60000) return;
      ozetOn = { t: Date.now(), d: ozetOn.d };
      const d = await rpc("vali_ozet"); ozetOn = { t: Date.now(), d }; devletKartKoy(d);
    } catch (_) {}
  };

  window.valilikEkrani = async function () {
    stil();
    if (!document.getElementById("vlKok")) yukleniyor("Valilik");
    let d; try { d = await rpc("vali_durum"); } catch (err) { return iskelet("Valilik", `<div class="bos">${e(hataCevir(err.message))}</div><button class="btn ikinci" onclick="yenidenCiz()">Tekrar dene</button>`, { geri: true }); }
    window._vlDurum = d;
    window._vlKararname = d.cb ? await rpc("vali_kararname_durum").catch(() => null) : null;
    const [masa, karneler, davetler, grm, dvt] = await Promise.all([
      d.gorevim ? rpc("vali_masa").catch(() => null) : Promise.resolve(null),
      rpc("vali_karneler").catch(() => null), rpc("vali_kurul_davetlerim").catch(() => []),
      d.gorevim ? rpc("gorusme_merkez").catch(() => null) : null, d.gorevim ? rpc("resmi_kabul_davetlerim").catch(() => null) : null]);
    window._vlMasa = masa;
    const butce = await rpc("valilik_butce").catch(() => null);
    window._vlButce = butce;
    /* 09.12.2026: vali yetkileri (vali_yetkileri.js) — Yetkiler / Yasaklar / İlim sekmeleri */
    const yt = window.SO_VYT ? await rpc("vali_yetki_durum").catch(() => null) : null;
    const bk = butce && butce.bakanlik, bv = butce && butce.vali;
    const karneIl = {}; ((karneler || {}).valiler || []).forEach(v => { karneIl[v.il_id] = v; });
    const valiler = d.valiler || [], adaylar = d.adaylar || [];
    if (window._vlSecIl == null && d.gorevim) window._vlSecIl = Number(d.gorevim.il_id);
    const SEK = [].concat(d.gorevim ? [["gorev", "Görevler", masa && (masa.acik || []).length ? String(masa.acik.length) : ""], ["makam", "Makamım"]] : [])
      .concat(yt && yt.vali ? [["yetki", "Yetkiler", (yt.etkinlikler || []).length + (yt.halk ? 1 : 0) ? String((yt.etkinlikler || []).length + (yt.halk ? 1 : 0)) : ""]] : [])
      .concat(yt && yt.bakan ? [["yasaklar", "Yasaklar", (yt.yasaklar || []).length ? String(yt.yasaklar.length) : ""]] : [])
      .concat(bv ? [["butce", "Bütçe", bv.acik ? "1" : ""]] : [])
      .concat(bk ? [["odenek", "Ödenekler", (bk.bekleyen || []).length ? String(bk.bekleyen.length) : ""]] : [])
      .concat(d.cb ? [["atama", "Atama", adaylar.filter(a => !a.engel && !a.il).length ? String(adaylar.filter(a => !a.engel && !a.il).length) : ""]] : [])
      .concat(yt ? [["il", "İlim", yt.yasak ? "!" : ""]] : [])
      .concat([["kariyer", "Kariyerim"], ["valiler", "Valiler", String(valiler.length)], ["havuz", "Vali havuzu", String(adaylar.length)], ["kararlar", "Kararlar"]]);
    const varsay = SEK[0][0];
    /* 17.12.2026: Devlet › Makam Ajandası'ndaki "Valilik" kartından gelindiyse Makamım sekmesiyle açılır */
    if (window._vlIlkSekme && KX() && KX().SEC) { KX().SEC.vl = window._vlIlkSekme; window._vlIlkSekme = null; }
    const akt = KX() ? KX().secili("vl", SEK, varsay) : varsay;
    const pano = (k, h) => KX() ? KX().pano("vl", k, akt, h) : h;
    const kisiSatir = (ad, alt, sag) => `<div class="vl-satir"><span class="vlx-harf" style="--h:${KX() ? KX().ton(ad) : 220}" aria-hidden="true">${e(KX() ? KX().harfler(ad, 1) : "?")}</span><div class="vlx-s-g">${alt}</div>${sag || ""}</div>`;
    iskelet("Valilik", `<div id="vlKok" class="vlx">
      ${teklifHtml(d.teklifim)}
      ${masamHtml(d, masa, yt, grm, dvt)}
      <section class="vlx-kapak"><h2>Türkiye valilikleri</h2><p>Valiyi Cumhurbaşkanı ya da İçişleri Bakanı atar; il genel idaresinin ve kamu düzeninin başıdır.</p>
        ${haritaHtml(d)}
        <div class="vlx-lejant"><span><i style="background:#4C7BD9"></i>Vali görevde</span><span><i style="background:#24305A;box-shadow:inset 0 0 0 1px #3a4778"></i>Vali yok</span>${d.gorevim ? '<span><i style="background:#F2B33D"></i>Senin ilin</span>' : ""}${Number(((D.durum || {}).profil || {}).il_id) && !(d.gorevim && Number(d.gorevim.il_id) === Number(D.durum.profil.il_id)) ? '<span><i style="background:#33437A;box-shadow:inset 0 0 0 1px #4a5c9a"></i>İkamet ilin</span>' : ""}</div>
        ${KX() ? KX().sayilar([[`${n(valiler.length)}<span style="font-size:14px;color:#C3CFEE"> / 81</span>`, "ilde vali görevde"], [n(adaylar.length), "havuzdaki aday"], [tl(d.gunluk_maas).replace(" ₺", "₺"), "günlük vali maaşı"]]) : ""}
        <div id="vlIlBilgi">${ilBilgiHtml(d, window._vlSecIl)}</div></section>
      ${davetHtml(davetler)}
      ${KX() ? KX().sekmeler("vl", SEK, akt, "#4C7BD9") : ""}
      ${d.gorevim ? pano("gorev", gorevHtml(masa)) : ""}
      ${d.gorevim ? pano("makam", `<div id="vlAjanda"></div>` + makamHtml(d)) : ""}
      ${yt && yt.vali ? pano("yetki", `<div id="vlYrdAjanda"></div>` + (window.ON2 ? ON2.valiYer() : "") + window.SO_VYT.yetkiHtml(yt)) : ""}
      ${yt && yt.bakan ? pano("yasaklar", window.SO_VYT.yasaklarHtml(yt)) : ""}
      ${yt ? pano("il", window.SO_VYT.ilHtml(yt)) : ""}
      ${bv ? pano("butce", butceHtml(butce)) : ""}
      ${bk ? pano("odenek", odenekHtml(butce)) : ""}
      ${d.cb ? pano("atama", cbHtml(d)) : ""}
      ${pano("kariyer", kariyerHtml(d))}
      ${pano("valiler", `<section class="vlx-kart"><h2>Görevdeki valiler <span class="kucuk">${valiler.length} / 81 il</span></h2>
        ${(karneler && (karneler.ayin_valisi || []).length) ? `<div class="vlx-bekle">Ayın Valisi (${e(String(karneler.ayin_valisi[0].ay).slice(0, 7))}): <b>${e(karneler.ayin_valisi[0].vali)}</b> · ${e(karneler.ayin_valisi[0].il || "")} · karne %${karneler.ayin_valisi[0].karne}</div>` : ""}
        <p class="kucuk" style="margin:0 0 6px">Karne: son 30 günde zamanında tamamlanan görevlerin oranı.</p>
        ${valiler.slice().sort((x, y) => TRK.compare(x.il || "", y.il || "")).map(v => { const kv2 = karneIl[v.il_id] || {}; gorevStil(); return kisiSatir(v.vali, `<b>${e(v.il)}</b> · ${e(v.vali)} ${karneRozet(kv2.karne)}<span class="kucuk">göreve başlama ${tarihSaat(v.bas)}${v.sureli ? " · bitiş " + tarihSaat(v.bitis) : ""}${kv2.karne ? ` · ${n(kv2.karne.tamam || 0)} tamam / ${n(kv2.karne.kacirildi || 0)} kaçırılan` : ""}</span>${kv2.son_rapor && kv2.son_rapor.metin ? `<span class="kucuk">Son asayiş raporu (${tarihSaat(kv2.son_rapor.zaman)}): ${e(String(kv2.son_rapor.metin).slice(0, 400))}</span>` : ""}`,
          d.cb ? `<button class="btn ikinci" onclick="vlGorevdenAl(${v.il_id},'${e(v.il)}','${e(v.vali)}')">Görevden al</button>` : ""); }).join("") || bos("Henüz atanmış vali yok.")}</section>`)}
      ${pano("havuz", `<section class="vlx-kart"><h2>Vali havuzu <span class="kucuk">${adaylar.length} aday</span></h2>
        <p class="alt">Valilik sınavını geçen oyuncular. Cumhurbaşkanı ya da İçişleri Bakanı bu listeden atama yapar.</p>
        ${adaylar.slice().sort((x, y) => TRK.compare(x.kad || "", y.kad || "")).map(a => kisiSatir(a.kad, `${kisi(a)}<span class="kucuk">${a.il ? e(a.il) + " Valisi" : "atama bekliyor"} · havuza giriş ${tarih(a.giris)}${a.atama_sayisi ? " · " + a.atama_sayisi + " atama" : ""}${a.engel ? " · siyasi görevde, atanamaz" : ""}${a.ev_il ? " · ikamet " + e(a.ev_il) : ""}</span>`,
          d.cb && !a.engel ? `<button class="btn ikinci" onclick="vlAdayAta('${e(a.kad)}')">${a.il ? "Ata" : "Teklif et"}</button>` : "")).join("") || bos("Havuz boş.")}</section>`)}
      ${pano("kararlar", `<section class="vlx-kart"><h2>Son kararlar</h2>${(d.gecmis || []).map(g => `<div class="vl-satir"><div class="vlx-s-g"><b>${e(g.kisi || "")}</b> · ${e(OLAY[g.olay] || g.olay)}${g.il ? " · " + e(g.il) : ""} <span class="kucuk">${tarihSaat(g.zaman)}</span>${g.aciklama ? `<span class="kucuk">${e(g.aciklama)}</span>` : ""}</div></div>`).join("") || bos("Henüz karar yok.")}</section>`)}
    </div>`, { geri: D.yigin.length > 0 });
    if (d.cb) atamaYenile();
    if (d.gorevim) vlAjandaDoldur();
  };

  /* 17.12.2026 (moderatör önerisi, Ercan onayı): valinin makam ajandası Devlet sekmesinden Valilik'e taşındı.
     Makamım: kabul, ziyaret, program kartları; Yetkiler: vali yardımcısı seç / görevden al / yetki ver / geri al.
     Kartlar makam_kurumsal.js (SO_DK) ile çizilir; tıklama ve form aynı (resmi_program_yap). Yetkiler sekmesi yoksa yardımcı işlemleri de Makamım'da durur. */
  const YRD = p => /^vl_yrd_/.test(p.kod || "");
  async function vlAjandaDoldur() {
    const DK = window.SO_DK; if (!DK) return;
    let v; try { v = await DK.panelAl(true); } catch (_) { return; }
    const a = document.getElementById("vlAjanda"); if (!a) return;
    const y = document.getElementById("vlYrdAjanda");
    const yrdHtml = DK.ajandaHtml(v, ["vali"], { suz: YRD, baslik: "Vali yardımcısı · atama ve yetki devri",
      not: "Yardımcını sen seçersin (partisiz bir oyuncu). Yetki verirsen valilik yetkilerini kullanır, her işlemi sana bildirilir; istediğin an geri alırsın." });
    a.innerHTML = `<div class="dk-resmi">${DK.ajandaHtml(v, ["vali"], { suz: p => !YRD(p), baslik: "Valilik · makam programı" })}${y ? "" : yrdHtml}</div>`;
    if (y) y.innerHTML = `<div class="dk-resmi">${yrdHtml}</div>`;
    try { DK.tazele(a); if (y) DK.tazele(y); } catch (_) {}
  }
  window.vlAdayAta = kad => { if (KX()) KX().gec("vl", "atama");
    setTimeout(() => { const a = document.getElementById("vlAday"); if (a) a.value = kad; atamaDisSecim(kad, null);
      const il = document.getElementById("vlIlAra"); if (il) il.scrollIntoView({ block: "center", behavior: "smooth" }); }, 60); };

  const calis = async (fn, basari) => { try { const r = await fn(); ozetOn.t = 0; if (basari) toast(basari); await window.valilikEkrani(); return r; } catch (err) { toast(hataCevir(err.message), true); } };
  window.vlBasvur = async () => { if (!await onayla("Mülki İdare Akademisi", `Kayıt harcı ${tl((window._vlDurum || {}).harc || 25000)} cüzdanından alınır. 24 saatlik eğitimden sonra valilik sınavına girebilirsin.`, "Kaydol")) return; return calis(() => rpc("vali_basvur"), "Akademiye kaydoldun."); };
  window.vlHavuzCik = async gorevde => { if (!await onayla("Havuzdan çık", (gorevde === true ? "Valilik görevin hemen sona erer ve vali havuzundan çıkarsın. " : "") + "Vali havuzundan çıkarsan Cumhurbaşkanı ya da İçişleri Bakanı seni atayamaz. Sınava yeniden girmeden dilediğinde geri dönebilirsin.", gorevde === true ? "Görevi bırak ve çık" : "Havuzdan çık", true)) return; return calis(() => rpc("vali_havuz_cik"), "Havuzdan çıktın."); };
  window.vlHavuzGir = () => calis(() => rpc("vali_havuz_gir"), "Vali havuzuna döndün.");
  window.vlIstifa = async () => { if (!await onayla("Valilikten istifa", "Görevin sona erer; vali havuzunda aday olarak kalırsın.", "İstifa et", true)) return; return calis(() => rpc("vali_istifa"), "Valilik görevinden ayrıldın."); };
  window.vlAta = async () => { const k = ($("#vlAday") || {}).value || "", il = Number(($("#vlIl") || {}).value) || 0;
    if (!k) return toast("Önce listeden bir aday seç.", true);
    if (!il) return toast("Atanacağı ili seç.", true);
    const ad = ((window._vlDurum || {}).iller || []).find(i => Number(i.id) === il)?.ad || "";
    const vd = atamaVeri(), gorevde = (vd.adaylar.find(x => x.kad === k) || {}).il, v = vd.vali[il];
    if (!await onayla(gorevde ? "Vali ataması" : "Valilik teklifi", gorevde ? `${e(k)}, ${e(gorevde)} Valiliğinden ${e(ad)} Valiliğine geçecek. Atama hemen yürürlüğe girer.${v ? ` ${e(ad)} Valisi ${e(v.vali)} görevden alınır.` : ""}`
      : `${e(k)} adlı oyuncuya ${e(ad)} Valiliği teklif edilecek. 24 saat içinde kabul ederse göreve başlar.${v ? ` O zamana kadar ${e(v.vali)} görevinde kalır.` : ""}`, gorevde ? "Ata" : "Teklif gönder")) return;
    return calis(() => rpc("vali_ata", { p_kad: k, p_il: il }), gorevde ? "Atama yapıldı." : "Teklif gönderildi."); };
  window.vlTeklifYanit = async (id, kabul) => { const x = (window._vlDurum || {}).teklifim || {}, k = x.kayip || [];
    if (!await onayla(kabul ? "Valiliği kabul ediyor musun?" : "Teklif geri çevrilsin mi?", kabul ? `${e(x.il || "")} Valisi olacaksın.${k.length ? ` Şunlar hemen sona erer: <b>${k.map(e).join(", ")}</b>. Bu geri alınamaz.` : ""}` : "Teklifi yapana kabul etmediğin bildirilir. Vali havuzunda kalırsın.", kabul ? "Kabul et" : "Geri çevir", !kabul || k.length > 0)) return;
    return calis(() => rpc("vali_teklif_yanit", { p_id: id, p_kabul: !!kabul }), kabul ? `Hayırlı olsun, ${x.il || ""} Valisi oldun.` : "Teklifi geri çevirdin."); };
  window.vlTeklifGeri = async id => { if (!await onayla("Teklif geri çekilsin mi?", "Oyuncuya teklifin geri çekildiği bildirilir.", "Geri çek", true)) return; return calis(() => rpc("vali_teklif_geri", { p_id: id }), "Teklif geri çekildi."); };
  window.vlGorevdenAl = async (il, ad, vali) => { if (!await onayla("Görevden al", `${e(ad)} Valisi ${e(vali)} görevden alınacak ve vali havuzuna dönecek.`, "Görevden al", true)) return; return calis(() => rpc("vali_gorevden_al", { p_il: il, p_gerekce: null }), "Vali görevden alındı."); };
  window.vlEmirVer = async id => { const g = ($("#vlGerekce").value || "").trim(); if (g.length < 25) return toast("Gerekçe en az 25 karakter olmalı.", true);
    const tur = $("#vlEmir").value, b = window._vlButce || {};
    if (tur === "takviye" && b.vali && !b.yetkili) {
      if (g.length < 30) return toast("Takviye talebinin gerekçesi en az 30 karakter olmalı.", true);
      if (!await onayla("Takviye güvenlik kuvveti iste", "Talep İçişleri Bakanlığına gider. Bakanlık 48 saat içinde onaylarsa kuvvet iline sevk edilir ve gideri Bakanlık karşılar.", "Talebi gönder")) return;
      return calis(() => rpc("vali_odenek_iste", { p_tur: "takviye", p_tutar: null, p_gerekce: g }), "Takviye talebi İçişleri Bakanlığına gönderildi.");
    }
    return calis(() => rpc("icisleri_il_emir_ver", { p_atama: id, p_tur: tur, p_gerekce: g }), "İl emri verildi."); };

  window.vlNotlar = function () {
    modal(`<h3 style="font-size:19px;font-weight:800">Mülki İdare ders notları</h3>
      <p class="alt" style="margin-top:6px">Sınav soruları bu notlardan çıkar. Notlar oyun içindir; resmî mevzuat metni değildir.</p>
      <div class="vl-not" style="max-height:60vh;overflow-y:auto">${NOTLAR.map(n => `<h4>${n[0]}</h4><p>${n[1]}</p>`).join("")}</div>
      <button class="btn ikinci" style="margin-top:12px" onclick="modalKapat()">Kapat</button>`);
  };
  window.vlSinav = function () {
    const sorular = (window._vlDurum || {}).sorular || [];
    if (!sorular.length) return toast("Sınav henüz açılmadı.", true);
    const m = modal(`<h3 style="font-size:19px;font-weight:800">Valilik sınavı</h3>
      <div class="vl-sinav-ust"><p class="alt" style="margin:4px 0 8px"><b id="vlIlerleme">0 / ${sorular.length}</b> cevaplandı · en az 16 doğru gerekir. Puan sunucuda hesaplanır.</p><div class="vlx-bar"><i id="vlIlerlemeB"></i></div></div>
      <div style="max-height:56vh;overflow-y:auto;overscroll-behavior:contain">${sorular.map((q, i) => `<fieldset class="vl-soru" style="border:0;margin:0"><b>${i + 1}. ${e(q.soru)}</b>
        ${q.secenekler.map((s, j) => `<label><input type="radio" name="vlS${q.id}" value="${j + 1}"><span>${e(s)}</span></label>`).join("")}</fieldset>`).join("")}</div>
      <button class="btn altin" id="vlGonder" style="margin-top:12px">Sınavı teslim et</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>`);
    const say = () => { const k = sorular.filter(q => m.querySelector(`input[name="vlS${q.id}"]:checked`)).length;
      const t = m.querySelector("#vlIlerleme"), b = m.querySelector("#vlIlerlemeB"); if (t) t.textContent = k + " / " + sorular.length; if (b) b.style.width = Math.round(100 * k / sorular.length) + "%"; };
    m.addEventListener("change", say);
    $("#vlGonder", m).onclick = async () => {
      const cevap = {};
      for (const q of sorular) { const v = m.querySelector(`input[name="vlS${q.id}"]:checked`);
        if (!v) { const ilk = m.querySelector(`input[name="vlS${q.id}"]`); if (ilk) ilk.closest("fieldset").scrollIntoView({ block: "center" }); return toast("Lütfen bütün soruları cevapla.", true); }
        cevap[q.id] = Number(v.value); }
      $("#vlGonder", m).disabled = true;
      try {
        const r = await rpc("vali_sinav_gonder", { p_cevaplar: cevap });
        modalKapat();
        modal(`<h3 style="font-size:19px;font-weight:800">${r.gecti ? "Sınavı geçtin" : "Sınav sonucu"}</h3>
          <div class="vlx-ozet" style="margin-top:10px"><b>${r.puan} / ${r.toplam}</b><span>doğru<br>${r.gecti ? "Vali havuzuna alındın" : "Geçmek için 16 doğru gerekir"}</span></div>
          <p class="alt">${r.gecti ? "Cumhurbaşkanı seni bir ile atayabilir." : "24 saat sonra yeniden deneyebilirsin; soru seti değişir."}</p>
          ${(r.yanlislar || []).length ? `<details><summary class="kucuk" style="cursor:pointer">Yanlış yanıtladığın sorular</summary>${r.yanlislar.map(x => `<p class="kucuk" style="margin:6px 0">${e(x)}</p>`).join("")}</details>` : ""}
          <button class="btn altin" style="margin-top:12px" onclick="modalKapat();valilikEkrani()">Tamam</button>`);
      } catch (err) { toast(hataCevir(err.message), true); $("#vlGonder", m).disabled = false; }
    };
  };
})();
