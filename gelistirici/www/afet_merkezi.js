/* Afet ve Sigorta Merkezi (16.12.2026)
   Şehir afetleri, makam müdahalesi, afet yardım fonu ve işletme sigortası tek ekranda.
   Sunucu: afet_merkezi_panel, afet_mudahale_uygula, afet_bagis_yap, sigorta_isletme_police_al2 */
(function () {
  "use strict";
  var esc = function (x) {
    return String(x === null || x === undefined ? "" : x).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  };
  var tl = function (x) { return Math.round(Number(x) || 0).toLocaleString("tr-TR") + " ₺"; };
  var mr = function (x) { return (Math.round((Number(x) || 0) * 100) / 100).toLocaleString("tr-TR") + " milyar ₺"; };
  var g = function (ad) { return typeof window[ad] === "function" ? window[ad] : null; };
  var VERI = null;

  function sat(k, v) { return '<div class="kv"><span>' + esc(k) + '</span><b>' + esc(v) + '</b></div>'; }

  function kalan(bitis) {
    var fark = new Date(bitis).getTime() - Date.now();
    if (!(fark > 0)) return "süre doldu";
    var sa = Math.floor(fark / 3600000), dk = Math.floor((fark % 3600000) / 60000);
    return sa > 0 ? sa + " saat " + dk + " dakika" : dk + " dakika";
  }

  function siddetYazi(k) {
    return ["", "çok hafif", "hafif", "orta", "ağır", "yıkıcı"][Number(k) || 0] || "orta";
  }

  function afetKart(a) {
    var mudahaleDe = a.durum === "mudahale" && new Date(a.mudahale_son).getTime() > Date.now();
    var h = '<section class="kart"><h3>' + esc(a.il) + " · " + esc(a.olay) + '</h3>' +
      '<p class="alt">Şiddet ' + Number(a.kademe) + "/5 (" + siddetYazi(a.kademe) + ")." +
      (mudahaleDe ? " Müdahale için kalan süre: " + esc(kalan(a.mudahale_son)) + "."
        : a.durum === "mudahale" ? " Hasar birazdan işlenecek." : " Hasar işlendi.") + '</p>' +
      sat("Hasar azalması", "%" + Math.round(Number(a.azaltma || 0) * 100)) +
      (a.durum === "hasar" ? sat("Hasar gören işletme", Number(a.etkilenen || 0)) +
        sat("Toplam zarar", tl(a.zarar)) + sat("Ödenen tazminat", tl(a.tazminat)) : "") +
      sat("Yardım fonu", tl(a.bagis_fon));

    if ((a.verilen || []).length) {
      h += '<p class="alt">Verilen kararlar:</p>';
      (a.verilen || []).forEach(function (v) {
        h += '<div class="kv"><span>' + esc(v.ad) + "</span><b>" + esc(v.kisi || "—") + " · " + esc(mr(v.maliyet)) + "</b></div>";
      });
    }

    if (mudahaleDe && (a.bel_yetkim || a.vali_yetkim)) {
      var verilmis = {};
      (a.verilen || []).forEach(function (v) { verilmis[v.makam] = true; });
      var secenekler = (VERI.katalog || []).filter(function (k) {
        if (k.makam === "bel") return a.bel_yetkim && !verilmis.bel;
        return a.vali_yetkim && !verilmis.vali;
      });
      if (secenekler.length) {
        h += '<p class="alt">Müdahale kararın (makam başına bir kez):</p>';
        secenekler.forEach(function (k) {
          h += '<button class="btn altin" style="width:100%;min-width:0;box-sizing:border-box;margin-bottom:8px" ' +
            'onclick="afetMudahaleAc(' + Number(a.id) + ",'" + esc(k.kod) + "')\">" +
            esc(k.ad) + " · hasarı %" + Math.round(Number(k.azaltma) * 100) + " azaltır</button>";
        });
      }
    }

    if (mudahaleDe && a.vali_yetkim && window.GNK) h += GNK.dugme('ikinci'); // 31.12.2026: vali askerî birlik ister
    if (!a.bagis_dagitildi) {
      h += '<button class="btn ikinci" style="width:100%;min-width:0;box-sizing:border-box" onclick="afetBagisAc(' +
        Number(a.id) + ')">Yardım fonuna bağış yap</button>';
    }

    if ((a.bagiscilar || []).length) {
      h += '<p class="alt">Bağış yapanlar:</p>';
      (a.bagiscilar || []).forEach(function (b) {
        h += '<div class="kv"><span>' + esc(b.kisi || "—") + "</span><b>" + esc(tl(b.tutar)) + "</b></div>";
      });
    }
    return h + "</section>";
  }

  function sirketKart(s) {
    var p = s.police;
    var h = '<section class="kart"><h3>' + esc(s.ad) + "</h3>" +
      '<p class="alt">' + esc(s.il || "—") + '</p>' +
      sat("Sermaye", tl(s.sermaye)) + sat("Kasa", tl(s.kasa)) +
      sat("Sigorta", p ? "Aktif" : "Yok");
    if (p) {
      h += sat("Teminat", tl(p.teminat)) + sat("Ödenen prim", tl(p.prim)) +
        '<p class="alt">Bitiş: ' + esc(new Date(p.bit).toLocaleString("tr-TR")) + "</p>";
    } else {
      h += '<p class="alt">En yüksek teminat: ' + esc(tl(s.teminat_tavan)) + " (sermayenin 1,5 katı, tavan 5.000.000 ₺).</p>" +
        '<button class="btn altin" style="width:100%;min-width:0;box-sizing:border-box" onclick="afetPoliceAc(' +
        Number(s.id) + ')">Bu işletmeyi sigortala</button>';
    }
    return h + "</section>";
  }

  async function ac() {
    if (g("yukleniyor")) window.yukleniyor("Afet ve Sigorta Merkezi");
    try {
      VERI = await API.rpc("afet_merkezi_panel");
      var v = VERI, acik = v.acik || [], sirket = v.sirketlerim || [],
        hasar = v.hasarlarim || [], gecmis = v.gecmis || [], sigortaci = v.sigortacilar || [];

      var out = '<section class="kart"><h2>🌊 Afet ve sigorta</h2>' +
        '<p class="alt">Bir ilde deprem, sel, fırtına, orman yangını ya da dolu olabilir. Afet önce ilan edilir; ' +
        'belediye başkanı ve vali/İçişleri Bakanlığı 6 saat içinde müdahale kararı verirse hasar azalır, ' +
        'kimse karar vermezse hasar tam uygulanır ve ilin memnuniyeti düşer. Hasar işletmelerin kasasından çıkar; ' +
        'poliçesi olan işletme muafiyet ve teminat sınırları içinde tazminat alır.</p>' +
        '<p class="alt">Ayda en çok 3 afet olur, aynı il 45 gün içinde iki kez vurulmaz. Her işletme aynı gün yalnız bir hasar alır.</p>' +
        '</section>';

      out += '<div class="bolum-bas"><h2>Süren afetler</h2></div>';
      if (!acik.length) {
        out += '<section class="kart"><p class="alt">Şu an süren bir afet yok. Afet çekilişi her akşam 20.00\'de yapılır.</p></section>';
      } else {
        acik.forEach(function (a) { out += afetKart(a); });
      }

      out += '<div class="bolum-bas"><h2>İşletmelerim ve poliçeler</h2></div>';
      if (!sirket.length) {
        out += '<section class="kart"><p class="alt">Yöneticisi olduğun bir işletme yok. Ekonomi bölümünden şirket kurabilirsin.</p></section>';
      } else if (!sigortaci.length) {
        out += '<section class="kart"><p class="alt">Henüz lisanslı sigorta şirketi yok; poliçe satın alınamıyor.</p></section>';
        sirket.forEach(function (s) { out += sirketKart(s); });
      } else {
        sirket.forEach(function (s) { out += sirketKart(s); });
      }

      out += '<div class="bolum-bas"><h2>Hasar dosyalarım</h2></div>';
      if (!hasar.length) {
        out += '<section class="kart"><p class="alt">Henüz hasar kaydın yok.</p></section>';
      } else {
        hasar.forEach(function (h) {
          out += '<section class="kart"><h3>' + esc(h.olay) + "</h3>" +
            '<p class="alt">' + esc(h.sirket) + " · " + esc(h.gun) + "</p>" +
            sat("Zarar", tl(h.zarar)) + sat("Hak edilen tazminat", tl(h.tazminat)) +
            sat("Ödenen", tl(h.odenen)) + "</section>";
        });
      }

      out += '<div class="bolum-bas"><h2>Sigorta şirketleri</h2></div>';
      if (!sigortaci.length) {
        out += '<section class="kart"><p class="alt">Sigorta şirketi kurmak için İş Dünyası › Sigorta bölümünü kullanabilirsin.</p></section>';
      } else {
        sigortaci.forEach(function (s) {
          out += '<section class="kart"><h3>' + esc(s.ad) + "</h3>" +
            sat("Kasa", tl(s.kasa)) + sat("Üstlendiği teminat", tl(s.teminat_yuku)) + "</section>";
        });
      }

      out += '<div class="bolum-bas"><h2>Son afetler</h2></div>';
      if (!gecmis.length) {
        out += '<section class="kart"><p class="alt">Kayıtlı afet yok.</p></section>';
      } else {
        gecmis.forEach(function (a) {
          out += '<section class="kart"><h3>' + esc(a.il) + " · " + esc(a.olay) + "</h3>" +
            '<p class="alt">' + esc(a.gun) + " · şiddet " + Number(a.kademe) + "/5</p>" +
            sat("Hasar gören işletme", Number(a.etkilenen || 0)) +
            sat("Toplam zarar", tl(a.zarar)) + sat("Ödenen tazminat", tl(a.tazminat)) +
            sat("Müdahale etkisi", "%" + Math.round(Number(a.azaltma || 0) * 100)) + "</section>";
        });
      }

      window.iskelet("Afet ve Sigorta Merkezi", out, { geri: true });
    } catch (err) {
      window.iskelet("Afet ve Sigorta Merkezi",
        '<section class="kart"><p class="alt">' + esc((err && err.message) || String(err)) + "</p>" +
        '<button class="btn ikinci" onclick="afetMerkeziAc()">Tekrar dene</button></section>', { geri: true });
    }
  }

  function mudahaleAc(afetId, kod) {
    var k = (VERI.katalog || []).filter(function (x) { return x.kod === kod; })[0];
    var a = (VERI.acik || []).filter(function (x) { return Number(x.id) === Number(afetId); })[0];
    if (!k || !a) { if (g("toast")) window.toast("Seçenek bulunamadı.", true); return; }
    window.modal('<h3>' + esc(k.ad) + "</h3>" +
      '<p class="alt">' + esc(k.aciklama) + "</p>" +
      '<p class="alt">Beklenen hasar azalması: %' + Math.round(Number(k.azaltma) * 100) +
      ". Maliyet, ilin günlük gelirinin " + String(k.gun_kat).replace(".", ",") + " katıdır ve " +
      (k.makam === "bel" ? "belediye kasasından" : "valilik ödeneğinden ya da İçişleri Bakanlığı kasasından") +
      " düşer. Bu karar bir kez verilir.</p>" +
      '<button class="btn altin" id="afMdBtn" style="width:100%;min-width:0;box-sizing:border-box">Kararı uygula</button>' +
      '<button class="btn ikinci" style="width:100%;min-width:0;box-sizing:border-box" onclick="modalKapat()">Vazgeç</button>');
    var btn = document.getElementById("afMdBtn");
    if (!btn) return;
    btn.onclick = async function () {
      btn.disabled = true;
      try {
        var r = await API.rpc("afet_mudahale_uygula", { p_afet: Number(afetId), p_secim: kod });
        window.modalKapat();
        if (g("toast")) window.toast("Müdahale başladı. Hasar azalması: %" + Math.round(Number(r.azaltma) * 100));
        await ac();
      } catch (ex) {
        if (g("toast")) window.toast(String((ex && ex.message) || ex), true);
        btn.disabled = false;
      }
    };
  }

  function bagisAc(afetId) {
    window.modal('<h3>Afet yardım fonu</h3>' +
      '<p class="alt">Bağışın cüzdanından düşer. Fon, hasardan 24 saat sonra zarar oranına göre hasar gören ' +
      'işletmelere dağıtılır. Bağış yapanların adı herkese görünür.</p>' +
      '<div class="alan"><label for="afBgTutar">Bağış tutarı (₺)</label>' +
      '<input id="afBgTutar" type="number" inputmode="numeric" min="1000" step="1000" value="10000" ' +
      'style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></div>' +
      '<button class="btn altin" id="afBgBtn" style="width:100%;min-width:0;box-sizing:border-box">Bağışı gönder</button>' +
      '<button class="btn ikinci" style="width:100%;min-width:0;box-sizing:border-box" onclick="modalKapat()">Vazgeç</button>');
    var btn = document.getElementById("afBgBtn"), alan = document.getElementById("afBgTutar");
    if (!btn || !alan) return;
    btn.onclick = async function () {
      var t = Number(alan.value);
      if (!Number.isSafeInteger(t) || t < 1000) { if (g("toast")) window.toast("En az 1.000 ₺ bağış yapabilirsin.", true); return; }
      btn.disabled = true;
      try {
        await API.rpc("afet_bagis_yap", { p_afet: Number(afetId), p_tutar: t });
        window.modalKapat();
        if (g("toast")) window.toast("Bağışın fona eklendi.");
        if (g("durumYenile")) window.durumYenile().catch(function () {});
        await ac();
      } catch (ex) {
        if (g("toast")) window.toast(String((ex && ex.message) || ex), true);
        btn.disabled = false;
      }
    };
  }

  function policeAc(sirketId) {
    var s = (VERI.sirketlerim || []).filter(function (x) { return Number(x.id) === Number(sirketId); })[0];
    var ins = VERI.sigortacilar || [];
    if (!s) { if (g("toast")) window.toast("İşletme bulunamadı.", true); return; }
    if (!ins.length) { if (g("toast")) window.toast("Henüz sigorta şirketi yok.", true); return; }
    window.modal('<h3>İşletme sigortası</h3>' +
      '<p class="alt">Prim işletmenin kasasından ödenir. Hasarda muafiyet (hasarın %10\'u, en az 1.000 ₺) sende kalır, ' +
      'kalanı teminat sınırına kadar sigortacının kasasından ödenir.</p>' +
      '<div class="alan"><label for="afPlS">Sigorta şirketi</label>' +
      '<select id="afPlS" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px;color-scheme:dark">' +
      ins.map(function (x) {
        return '<option value="' + Number(x.id) + '">' + esc(x.ad) + " · kasa " + esc(tl(x.kasa)) + "</option>";
      }).join("") + "</select></div>" +
      '<div class="alan"><label for="afPlG">Poliçe süresi</label>' +
      '<select id="afPlG" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px;color-scheme:dark">' +
      '<option value="3">3 gün · prim teminatın %2\'si</option>' +
      '<option value="7">7 gün · prim teminatın %4\'ü</option></select></div>' +
      '<div class="alan"><label for="afPlT">Teminat (₺)</label>' +
      '<input id="afPlT" type="number" inputmode="numeric" min="10000" step="10000" value="' +
      Math.min(250000, Math.max(10000, Math.floor(Number(s.teminat_tavan) || 10000))) +
      '" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></div>' +
      '<p id="afPlBilgi" class="alt"></p>' +
      '<button class="btn altin" id="afPlBtn" style="width:100%;min-width:0;box-sizing:border-box">Poliçeyi satın al</button>' +
      '<button class="btn ikinci" style="width:100%;min-width:0;box-sizing:border-box" onclick="modalKapat()">Vazgeç</button>');
    var sel = document.getElementById("afPlS"), gun = document.getElementById("afPlG"),
      tem = document.getElementById("afPlT"), bilgi = document.getElementById("afPlBilgi"),
      btn = document.getElementById("afPlBtn");
    if (!sel || !gun || !tem || !bilgi || !btn) return;
    var tavan = Math.floor(Number(s.teminat_tavan) || 0);
    tem.max = String(tavan);
    var yenile = function () {
      var t = Number(tem.value), gn = Number(gun.value);
      var prim = Math.max(gn === 7 ? 600 : 300, Math.round(t * (gn === 7 ? 0.04 : 0.02)));
      var uygun = Number.isSafeInteger(t) && t >= 10000 && t <= tavan;
      bilgi.textContent = "En fazla " + tl(tavan) + " teminat · Prim " + tl(prim) +
        " · Muafiyet %10 (en az 1.000 ₺)." + (uygun ? "" : " Teminat sınırların dışında.");
      btn.disabled = !uygun;
    };
    tem.oninput = yenile; gun.onchange = yenile; yenile();
    btn.onclick = async function () {
      if (btn.disabled) return;
      btn.disabled = true;
      try {
        var r = await API.rpc("sigorta_isletme_police_al2", {
          p_isletme: Number(sirketId), p_sigortaci: Number(sel.value),
          p_teminat: Number(tem.value), p_gun: Number(gun.value)
        });
        window.modalKapat();
        if (g("toast")) window.toast("Poliçe başladı. Prim: " + tl(r.prim));
        await ac();
      } catch (ex) {
        if (g("toast")) window.toast(String((ex && ex.message) || ex), true);
        btn.disabled = false;
      }
    };
  }

  window.afetMerkeziAc = ac;
  window.afetMudahaleAc = mudahaleAc;
  window.afetBagisAc = bagisAc;
  window.afetPoliceAc = policeAc;
})();
