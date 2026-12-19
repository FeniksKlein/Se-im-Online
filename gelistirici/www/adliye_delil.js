/* =====================================================================
   20.12.2026 · ADLİYE DELİL DOSYASI (adliye_delil_*)
   Arka uç: sql/zz_20261220_adliye_delil.sql
   - Dava ekranına "Delil dosyası" kartı (adliyeDosya sarılır).
   - Oyun kaydı delili (ana delil): sohbet/özel mesaj ve Kürsü'de yazıya dokun → "Davaya delil olarak ekle"
     (window.adliyeDelilEkleSec, sohbet_tasarim.js ve kursu.js çağırır); para hareketi dava ekranından seçilir.
   - Fotoğraf / ekran görüntüsü (ek delil): telefonda 1600 px JPEG'e küçültülür, özel depoya (adliye-delil) yüklenir.
     iPhone uygulamasında 1.0.28'den önce kamera izni metni olmadığından fotoğraf düğmesi gösterilmez.
   20.12.2026 (2): Destek masası — Yönetime Yaz talebine de aynı deliller eklenir (destek_ek_*, sql/zz_20261220_destek_delil.sql).
     Sohbet/Kürsü'deki "Delil olarak gönder" penceresi dava + açık talepler + "yeni talep aç" sunar.
     window.destekEkPanel(kok, talepId) talep sohbetine, window.destekEkGoster(talepId) moderatör Talep kutusuna.
   Sunucu yoksa kart hiç görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_ADLIYE_DELIL) return;
  window.SO_ADLIYE_DELIL = true;

  var IOS_FOTO_SURUM = '1.0.28';
  var S = { davaVar: null, davaZaman: 0, fotoIzin: null, yok: false };

  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function zaman(t) { try { return t ? (typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR')) : ''; } catch (e) { return ''; } }
  function para(n) { try { return typeof tlYaz === 'function' ? tlYaz(n) : Number(n).toLocaleString('tr-TR') + ' ₺'; } catch (e) { return String(n); } }
  function sunucuYok(err) { return /adliye_delil|could not find|404|function .* does not exist/i.test(String(err && err.message || err)); }

  /* ---------- iPhone: kamera izni metni 1.0.28 ile gelir; öncesinde fotoğraf seçici çökebilir ---------- */
  function surumBuyukEsit(a, b) {
    var x = String(a || '0').split('.').map(Number), y = String(b).split('.').map(Number);
    for (var i = 0; i < 3; i++) { if ((x[i] || 0) > (y[i] || 0)) return true; if ((x[i] || 0) < (y[i] || 0)) return false; }
    return true;
  }
  function fotoIzinHazirla() {
    var C = window.Capacitor;
    try {
      if (!C || !C.isNativePlatform || !C.isNativePlatform() || C.getPlatform() !== 'ios') { S.fotoIzin = true; return Promise.resolve(true); }
      var app = C.Plugins && C.Plugins.App;
      if (!app || !app.getInfo) { S.fotoIzin = false; return Promise.resolve(false); }
      return Promise.resolve(app.getInfo()).then(function (i) { S.fotoIzin = surumBuyukEsit(i && i.version, IOS_FOTO_SURUM); return S.fotoIzin; }, function () { S.fotoIzin = false; return false; });
    } catch (e) { S.fotoIzin = false; return Promise.resolve(false); }
  }
  fotoIzinHazirla();

  /* ---------- delil ekleyebileceğim açık dava var mı? (sohbet/Kürsü menüsünde düğmeyi göstermek için) ---------- */
  function davalarimGetir(zorla) {
    if (S.yok) return Promise.resolve([]);
    if (!zorla && S.davaListe && Date.now() - S.davaZaman < 120000) return Promise.resolve(S.davaListe);
    return rpc('adliye_delil_davalarim').then(function (l) {
      S.davaListe = Array.isArray(l) ? l : []; S.davaZaman = Date.now(); S.davaVar = S.davaListe.length > 0; return S.davaListe;
    }, function (err) { if (sunucuYok(err)) S.yok = true; return []; });
  }
  window.adliyeDelilVarMi = function () { return !S.yok; };
  setTimeout(function () { try { if (typeof API !== 'undefined' && API && API.rpc && typeof D !== 'undefined' && D.durum && D.durum.profil) davalarimGetir(true); } catch (e) {} }, 25000);

  var H = {
    dava: { liste: 'adliye_delil_liste', hazirla: 'adliye_delil_foto_hazirla', onayla: 'adliye_delil_foto_onayla', ekle: 'adliye_delil_kayit_ekle', kaldir: 'adliye_delil_kaldir', anahtar: 'p_dava' },
    talep: { liste: 'destek_ek_liste', hazirla: 'destek_ek_foto_hazirla', onayla: 'destek_ek_foto_onayla', ekle: 'destek_ek_kayit_ekle', kaldir: 'destek_ek_kaldir', anahtar: 'p_talep' }
  };
  function arg(tip, id, ek) { var a = {}; a[H[tip].anahtar] = Number(id); for (var k in (ek || {})) a[k] = ek[k]; return a; }
  var TUR_AD = { foto: 'Fotoğraf', mesaj: 'Sohbet mesajı', ozel: 'Özel mesaj', para: 'Para hareketi', kursu: 'Kürsü gönderisi' };
  var TARAF_AD = { davaci: 'Davacı', davali: 'Davalı' };

  /* ---------- sohbet / özel mesaj / Kürsü'den: "Davaya delil olarak ekle" ---------- */
  function kayitGonder(tip, hedefId, kayit, ac) {
    return rpc(H[tip].ekle, arg(tip, hedefId, { p_tur: kayit.tur, p_kaynak: Number(kayit.id), p_kanal: kayit.kanal || null, p_aciklama: ac || null }));
  }
  // Yeni talep açılınca bekleyen delil kendiliğinden eklenir (yonetime_yaz.js çağırır)
  window.destekBekleyenEkle = function (talepId) {
    var k = S.bekleyen; S.bekleyen = null;
    if (!k || !talepId) return Promise.resolve(false);
    return kayitGonder('talep', talepId, k, k.aciklama).then(function () { tst('Delilin talebe eklendi.'); return true; }, function (err) { tst(hataYaz(err), true); return false; });
  };
  window.adliyeDelilEkleSec = function (kayit) {
    if (!kayit || !kayit.id || !kayit.tur) return;
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>');
    Promise.all([davalarimGetir(true), rpc('destek_ek_taleplerim').catch(function () { return []; })]).then(function (r) {
      var davalar = r[0] || [], talepler = Array.isArray(r[1]) ? r[1] : [];
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      var satir = 'text-align:left;white-space:normal;line-height:1.35';
      kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Delil olarak gönder</h3>' +
        '<div class="kucuk" style="margin:8px 0;padding:10px 12px;border-radius:12px;background:rgba(255,255,255,.06);white-space:pre-wrap;overflow-wrap:anywhere">' + esc(kayit.onizle || '') + '</div>' +
        '<p class="alt">Kayıt sunucudan alınır ve gönderildiği hâliyle saklanır; sonradan silinse ya da düzenlense de değişmez.</p>' +
        '<label for="adlDlAc" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Açıklama (isteğe bağlı)</label>' +
        '<textarea id="adlDlAc" maxlength="300" rows="2" placeholder="Bu kayıt neyi kanıtlıyor?" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
        (davalar.length ? '<p style="font-size:15px;font-weight:700;margin:12px 0 6px">Davaya ekle</p>' + davalar.map(function (d) {
          return '<button class="btn ikinci" data-dl-hedef="dava" data-dl-id="' + Number(d.id) + '" style="' + satir + '">Dava #' + Number(d.id) + ' · ' + esc(d.davaci || '—') + ' – ' + esc(d.davali || '—') +
            '<br><small style="opacity:.75">' + esc(TARAF_AD[d.taraf] || '') + ' tarafısın' + (d.durum === 'karar' ? ' · istinaf aşaması' : '') + '</small></button>';
        }).join('') : '') +
        '<p style="font-size:15px;font-weight:700;margin:12px 0 6px">Oyun yönetimine gönder</p>' +
        talepler.map(function (t) {
          return '<button class="btn ikinci" data-dl-hedef="talep" data-dl-id="' + Number(t.id) + '" style="' + satir + '">Destek talebi #' + Number(t.id) + (t.hedef ? ' · hakkında: ' + esc(t.hedef) : '') +
            '<br><small style="opacity:.75;overflow-wrap:anywhere">' + esc(t.ozet || '') + '</small></button>';
        }).join('') +
        '<button class="btn altin" data-dl-yeni style="' + satir + '">Yeni destek talebi aç ve gönder<br><small style="opacity:.8">Olayı yazarsın; bu kayıt talebe kendiliğinden eklenir.</small></button>' +
        '<button class="btn ikinci" id="adlDlVaz">Vazgeç</button>';
      kutu.querySelector('#adlDlVaz').onclick = modalKapat;
      kutu.querySelector('[data-dl-yeni]').onclick = function () {
        S.bekleyen = { tur: kayit.tur, id: kayit.id, kanal: kayit.kanal || null, aciklama: (kutu.querySelector('#adlDlAc').value || '').trim() || null };
        modalKapat();
        if (typeof window.yonetimeYazAc === 'function') window.yonetimeYazAc(kayit.kad || '');
        else tst('Yönetime Yaz ekranı açılamadı.', true);
      };
      kutu.querySelectorAll('[data-dl-hedef]').forEach(function (b) {
        b.onclick = function () {
          var tip = b.getAttribute('data-dl-hedef'), hid = Number(b.getAttribute('data-dl-id'));
          kutu.querySelectorAll('button').forEach(function (x) { x.disabled = true; });
          kayitGonder(tip, hid, kayit, (kutu.querySelector('#adlDlAc').value || '').trim())
            .then(function () { modalKapat(); tst(tip === 'dava' ? 'Delil, Dava #' + hid + ' dosyasına eklendi.' : 'Delil, destek talebin #' + hid + ' ile oyun yönetimine gönderildi.'); },
                  function (err) { kutu.querySelectorAll('button').forEach(function (x) { x.disabled = false; }); tst(hataYaz(err), true); });
        };
      });
    });
  };

  /* ---------- dava ekranı kartı ---------- */
  function delilHtml(x, tip) {
    var ic = x.icerik || {}, govde = '';
    if (x.tur === 'foto') {
      govde = '<button type="button" data-dl-foto="' + esc(x.yol) + '" style="display:block;width:100%;min-height:120px;margin-top:8px;border:0;border-radius:12px;background:rgba(255,255,255,.06);padding:0;overflow:hidden;cursor:pointer">' +
        '<span class="kucuk" data-dl-yer style="display:block;padding:44px 0">Fotoğraf yükleniyor…</span></button>';
    } else if (x.tur === 'para') {
      govde = '<div style="margin-top:6px"><b>' + esc(para(ic.tutar)) + '</b> · ' + esc(ic.sahibi || '') + ' cüzdanı · ' + esc(zaman(ic.zaman)) + '</div>' +
        (ic.metin ? '<div class="kucuk" style="white-space:pre-wrap;overflow-wrap:anywhere">' + esc(ic.metin) + '</div>' : '');
    } else {
      govde = '<div class="kucuk" style="margin-top:6px">' + esc(ic.yazan || '') + (ic.ad ? ' (' + esc(ic.ad) + ')' : '') + (ic.alan ? ' → ' + esc(ic.alan) : '') + ' · ' + esc(ic.yer || '') + ' · ' + esc(zaman(ic.zaman)) + (ic.duzenlendi ? ' · düzenlenmiş' : '') + '</div>' +
        '<div style="margin-top:4px;padding:8px 10px;border-left:3px solid var(--gold2,#c9a227);background:rgba(255,255,255,.04);border-radius:8px;white-space:pre-wrap;overflow-wrap:anywhere">' + esc(ic.metin || '') + '</div>';
    }
    return '<div class="liste-satir" style="display:block"><div class="orta">' +
      '<div style="display:flex;flex-wrap:wrap;gap:6px;align-items:center"><span class="rozet">' + esc(TUR_AD[x.tur] || x.tur) + '</span>' + (x.taraf ? '<span class="rozet ' + (x.taraf === 'davaci' ? 'altin' : '') + '">' + esc(TARAF_AD[x.taraf] || '') + '</span>' : '') +
      '<span class="kucuk">' + esc(x.ekleyen || '') + ' · ' + esc(zaman(x.zaman)) + '</span></div>' + govde +
      (x.aciklama ? '<p class="kucuk" style="margin-top:6px;white-space:pre-wrap;overflow-wrap:anywhere"><b>Açıklama:</b> ' + esc(x.aciklama) + '</p>' : '') +
      '<div style="display:flex;flex-wrap:wrap;gap:8px;margin-top:6px">' +
      (x.kaldirabilir ? '<button class="btn ikinci" style="width:auto;margin:0;min-height:40px;padding:0 14px" data-dl-kaldir="' + Number(x.id) + '" data-dl-benim="' + (x.benim ? 1 : 0) + '">' + (x.benim ? 'Geri çek' : 'Kaldır') + '</button>' : '') +
      (!x.benim && tip !== 'talep' ? '<button class="btn ikinci" style="width:auto;margin:0;min-height:40px;padding:0 14px" data-dl-bildir="' + Number(x.id) + '">Uygunsuz içerik bildir</button>' : '') +
      '</div></div></div>';
  }

  function kartHtml(id, v) {
    if (!v.gorebilir) {
      return '<h3>Delil dosyası</h3><p class="alt">' + (Number(v.sayi) ? 'Bu dosyaya ' + Number(v.sayi) + ' delil sunuldu. ' : 'Bu dosyaya henüz delil sunulmadı. ') +
        'Deliller yalnız taraflara, avukatlarına, mahkemeye ve oyun yönetimine açıktır.</p>';
    }
    var l = v.deliller || [], h = '<h3>Delil dosyası</h3>' +
      '<p class="alt">Ana delil oyun kaydıdır (mesaj, para hareketi, Kürsü); sunucudan alınır, değiştirilemez. Fotoğraf ve ekran görüntüsü ek delildir. Sahte ya da uygunsuz delil sunmak yaptırım sebebidir.</p>';
    h += l.length ? l.map(function (x) { return delilHtml(x, 'dava'); }).join('') : '<p class="alt">Henüz delil eklenmedi.</p>';
    if (v.ekleyebilir) {
      h += '<div style="margin-top:10px">';
      if (v.foto_acik && S.fotoIzin) h += '<button class="btn altin" data-dl-fotoekle>Fotoğraf / ekran görüntüsü ekle (' + Number(v.benim_foto) + '/' + Number(v.foto_limit) + ')</button>';
      else if (v.foto_acik && S.fotoIzin === false) h += '<p class="kucuk">iPhone uygulamasında fotoğraf ekleme bir sonraki mağaza güncellemesiyle açılacak. Şimdilik oyun kaydı ekleyebilirsin.</p>';
      h += '<button class="btn ikinci" data-dl-para>Para hareketimi delil olarak ekle</button>' +
        '<p class="kucuk" style="margin-top:6px">Sohbet, özel mesaj ya da Kürsü\'deki bir yazıyı eklemek için o yazıya dokun ve <b>Davaya delil olarak ekle</b>\'yi seç. (' + Number(v.benim_kayit) + '/' + Number(v.kayit_limit) + ' oyun kaydı)</p></div>';
    }
    return h;
  }

  function fotolariYukle(kok) {
    var sb = (typeof API !== 'undefined' && API) ? API.realtimeClient : null;
    kok.querySelectorAll('[data-dl-foto]').forEach(function (b) {
      var yol = b.getAttribute('data-dl-foto');
      if (!sb || !sb.storage) { b.querySelector('[data-dl-yer]').textContent = 'Fotoğraf açılamadı.'; return; }
      sb.storage.from('adliye-delil').createSignedUrl(yol, 900).then(function (r) {
        if (!r || r.error || !r.data) throw new Error('imza');
        var url = r.data.signedUrl || r.data.signedURL;
        b.innerHTML = '<img src="' + esc(url) + '" alt="Delil fotoğrafı" style="display:block;width:100%;max-height:340px;object-fit:contain;background:#000">';
        b.onclick = function () {
          modal('<img src="' + esc(url) + '" alt="Delil fotoğrafı" style="display:block;width:100%;height:auto;border-radius:10px"><button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
        };
      }).catch(function () { var y = b.querySelector('[data-dl-yer]'); if (y) y.textContent = 'Fotoğraf açılamadı (yetkin yok ya da kaldırıldı).'; });
    });
  }

  var YENILE = { dava: function (id) { try { if (typeof adliyeDosya === 'function') adliyeDosya(id); } catch (e) {} } };
  function davaYenile(id, tip) { (YENILE[tip || 'dava'] || YENILE.dava)(id); }

  function kartBagla(kok, id, v, tip) {
    tip = tip || 'dava';
    fotolariYukle(kok);
    kok.querySelectorAll('[data-dl-kaldir]').forEach(function (b) {
      b.onclick = function () {
        var did = Number(b.getAttribute('data-dl-kaldir')), benim = b.getAttribute('data-dl-benim') === '1';
        if (benim) {
          onayla('Delili geri çek', 'Delil dosyadan çıkarılır. Sonra yeniden ekleyebilirsin.', 'Geri çek', true).then(function (ok) {
            if (!ok) return;
            rpc(H[tip].kaldir, tip === 'dava' ? { p_id: did, p_neden: null } : { p_id: did }).then(function () { tst('Delil geri çekildi.'); davaYenile(id, tip); }, function (err) { tst(hataYaz(err), true); });
          });
          return;
        }
        if (tip !== 'dava') {
          onayla('Delili kaldır', 'Delil talepten çıkarılır.', 'Kaldır', true).then(function (ok) {
            if (!ok) return;
            rpc(H[tip].kaldir, { p_id: did }).then(function () { tst('Delil kaldırıldı.'); davaYenile(id, tip); }, function (err) { tst(hataYaz(err), true); });
          });
          return;
        }
        var m = modal('<h3 style="font-size:19px;font-weight:800">Delili kaldır</h3><p class="alt">Oyun yönetimi olarak. Gerekçe, delili ekleyene bildirilir.</p>' +
          '<label for="adlDlGer" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Gerekçe</label>' +
          '<textarea id="adlDlGer" maxlength="300" rows="3" placeholder="Örnek: Uygunsuz görsel içerdiği için kaldırıldı." style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
          '<button class="btn tehlike" id="adlDlKal">Kaldır</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
        m.querySelector('#adlDlKal').onclick = function () {
          var g = (m.querySelector('#adlDlGer').value || '').trim();
          if (g.length < 5) { tst('Gerekçe yaz (en az 5 karakter).', true); return; }
          rpc('adliye_delil_kaldir', { p_id: did, p_neden: g }).then(function () { modalKapat(); tst('Delil kaldırıldı.'); davaYenile(id, tip); }, function (err) { tst(hataYaz(err), true); });
        };
      };
    });
    kok.querySelectorAll('[data-dl-bildir]').forEach(function (b) {
      b.onclick = function () {
        var did = Number(b.getAttribute('data-dl-bildir'));
        var NED = ['Uygunsuz / müstehcen görsel', 'Hakaret ya da küfür içeriyor', 'Sahte ya da oynanmış delil', 'Kişisel bilgi içeriyor', 'Davayla ilgisiz'];
        var m = modal('<h3 style="font-size:19px;font-weight:800">Delili bildir</h3><p class="alt">Bildirimin oyun yönetimine (İçerik masası) gider; kararı yönetim verir.</p>' +
          NED.map(function (n) { return '<button class="btn ikinci" data-dl-n="' + esc(n) + '">' + esc(n) + '</button>'; }).join('') +
          '<button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
        m.querySelectorAll('[data-dl-n]').forEach(function (nb) {
          nb.onclick = function () {
            rpc('adliye_delil_bildir', { p_id: did, p_neden: nb.getAttribute('data-dl-n') }).then(function () { modalKapat(); tst('Bildirimin alındı. Teşekkürler.'); }, function (err) { tst(hataYaz(err), true); });
          };
        });
      };
    });
    var pb = kok.querySelector('[data-dl-para]');
    if (pb) pb.onclick = function () { paraSec(id, tip); };
    var fb = kok.querySelector('[data-dl-fotoekle]');
    if (fb) fb.onclick = function () { fotoSec(id, v, tip); };
  }

  function paraSec(id, tip) {
    tip = tip || 'dava';
    var m = modal('<div class="yukleniyor">Cüzdan hareketlerin yükleniyor…</div>');
    rpc('adliye_delil_para_hareketlerim').then(function (l) {
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      l = Array.isArray(l) ? l : [];
      kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Para hareketi seç</h3><p class="alt">Son 40 cüzdan hareketin. Seçtiğin hareket, sunucudaki kaydıyla dosyaya girer.</p>' +
        (l.length ? l.map(function (h) {
          return '<button class="btn ikinci" data-dl-h="' + Number(h.id) + '" style="text-align:left;white-space:normal;line-height:1.35"><b>' + esc(para(h.tutar)) + '</b> · ' + esc(zaman(h.zaman)) +
            '<br><small style="opacity:.8;overflow-wrap:anywhere">' + esc(h.aciklama || h.tur || '') + '</small></button>';
        }).join('') : '<p class="alt">Cüzdan hareketin yok.</p>') +
        '<button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
      kutu.querySelectorAll('[data-dl-h]').forEach(function (b) {
        b.onclick = function () {
          var hid = Number(b.getAttribute('data-dl-h'));
          kutu.querySelectorAll('button').forEach(function (x) { x.disabled = true; });
          rpc(H[tip].ekle, arg(tip, id, { p_tur: 'para', p_kaynak: hid, p_kanal: null, p_aciklama: null }))
            .then(function () { modalKapat(); tst('Para hareketi delil olarak eklendi.'); davaYenile(id, tip); },
                  function (err) { kutu.querySelectorAll('button').forEach(function (x) { x.disabled = false; }); tst(hataYaz(err), true); });
        };
      });
    }, function (err) { modalKapat(); tst(hataYaz(err), true); });
  }

  /* ---------- fotoğraf: seç → küçült (JPEG) → önizle → yükle ---------- */
  function resimYukle(dosya) {
    return new Promise(function (res, rej) {
      var url = URL.createObjectURL(dosya), img = new Image();
      img.onload = function () { URL.revokeObjectURL(url); res(img); };
      img.onerror = function () { URL.revokeObjectURL(url); rej(new Error('Bu dosya resim olarak açılamadı. JPEG ya da PNG ekran görüntüsü seç.')); };
      img.src = url;
    });
  }
  function kucult(img, sinir) {
    var en = img.naturalWidth || img.width, boy = img.naturalHeight || img.height;
    if (!en || !boy) return Promise.reject(new Error('Resim okunamadı.'));
    var olc = Math.min(1, 1600 / Math.max(en, boy)), c = document.createElement('canvas');
    c.width = Math.max(1, Math.round(en * olc)); c.height = Math.max(1, Math.round(boy * olc));
    var x = c.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, c.width, c.height); x.drawImage(img, 0, 0, c.width, c.height);
    var kalite = [0.82, 0.7, 0.58, 0.45];
    function dene(i) {
      return new Promise(function (res) { c.toBlob(res, 'image/jpeg', kalite[i]); }).then(function (b) {
        if (!b) throw new Error('Resim hazırlanamadı.');
        if (b.size <= sinir || i === kalite.length - 1) { if (b.size > sinir) throw new Error('Resim çok büyük; daha küçük bir görüntü seç.'); return { blob: b, url: c.toDataURL('image/jpeg', 0.6) }; }
        return dene(i + 1);
      });
    }
    return dene(0);
  }
  function fotoSec(id, v, tip) {
    tip = tip || 'dava';
    var inp = document.createElement('input');
    inp.type = 'file'; inp.accept = 'image/jpeg,image/png,image/webp,image/heic,image/*';
    inp.style.display = 'none';
    document.body.appendChild(inp);
    inp.onchange = function () {
      var f = inp.files && inp.files[0]; inp.remove();
      if (!f) return;
      if (f.size > 25 * 1048576) { tst('Dosya çok büyük (en çok 25 MB seçilebilir).', true); return; }
      var m = modal('<div class="yukleniyor">Fotoğraf hazırlanıyor…</div>');
      resimYukle(f).then(function (img) { return kucult(img, Number(v.foto_bayt) || 2097152); }).then(function (r) {
        var kutu = m.querySelector('.modal'); if (!kutu) return;
        kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Fotoğraf delili</h3>' +
          '<img src="' + r.url + '" alt="Önizleme" style="display:block;width:100%;max-height:320px;object-fit:contain;border-radius:10px;background:#000;margin:8px 0">' +
          '<p class="alt">Yalnız davayla ilgili görüntü ekle. Fotoğrafı ' + (tip === 'talep' ? 'yalnız oyun yönetimi' : 'karşı taraf, mahkeme ve oyun yönetimi') + ' görür. Uygunsuz ya da sahte görüntü kaldırılır ve yaptırım uygulanır.</p>' +
          '<label for="adlDlFAc" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Açıklama (isteğe bağlı)</label>' +
          '<textarea id="adlDlFAc" maxlength="300" rows="2" placeholder="Bu görüntü neyi gösteriyor?" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
          '<button class="btn altin" id="adlDlGonder">Delil olarak gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
        var gb = kutu.querySelector('#adlDlGonder');
        gb.onclick = function () {
          gb.disabled = true; gb.textContent = 'Yükleniyor…';
          var ac = (kutu.querySelector('#adlDlFAc').value || '').trim() || null, kayit;
          rpc(H[tip].hazirla, arg(tip, id)).then(function (k) {
            kayit = k;
            var sb = API.realtimeClient;
            if (!sb || !sb.storage) throw new Error('Fotoğraf yükleme bu sürümde kullanılamıyor.');
            return sb.storage.from(k.kova || 'adliye-delil').upload(k.yol, r.blob, { contentType: 'image/jpeg', upsert: false, cacheControl: '3600' });
          }).then(function (u) {
            if (u && u.error) throw new Error('Fotoğraf yüklenemedi: ' + (u.error.message || 'bilinmeyen hata'));
            return rpc(H[tip].onayla, { p_id: Number(kayit.id), p_aciklama: ac });
          }).then(function () { modalKapat(); tst('Fotoğraf delil olarak eklendi.'); davaYenile(id, tip); },
            function (err) { gb.disabled = false; gb.textContent = 'Yeniden dene'; tst(hataYaz(err), true); });
        };
      }).catch(function (err) { modalKapat(); tst(hataYaz(err), true); });
    };
    inp.click();
  }

  /* ---------- destek talebi (Yönetime Yaz) ---------- */
  function talepKartHtml(v) {
    var l = v.deliller || [], h = '';
    if (!l.length && !v.ekleyebilir) return '';
    h += '<h3 style="margin:0 0 4px">Deliller' + (l.length ? ' (' + l.length + ')' : '') + '</h3>';
    if (v.ekleyebilir) h += '<p class="kucuk">Ekran görüntüsü, fotoğraf ya da oyun kaydı ekle; yalnız oyun yönetimi görür. Sohbet, özel mesaj ya da Kürsü\'deki bir yazıya dokunup <b>Delil olarak gönder</b>\'i seçerek de ekleyebilirsin.</p>';
    h += l.map(function (x) { return delilHtml(x, 'talep'); }).join('');
    if (v.ekleyebilir) {
      if (v.foto_acik && S.fotoIzin) h += '<button class="btn ikinci" data-dl-fotoekle>📎 Fotoğraf / ekran görüntüsü ekle (' + Number(v.benim_foto) + '/' + Number(v.foto_limit) + ')</button>';
      else if (v.foto_acik && S.fotoIzin === false) h += '<p class="kucuk">iPhone uygulamasında fotoğraf ekleme bir sonraki mağaza güncellemesiyle açılacak.</p>';
      h += '<button class="btn ikinci" data-dl-para>Para hareketimi ekle</button>';
    }
    return h;
  }
  window.destekEkPanel = async function (kok, talepId) {
    if (!kok || S.yok) return;
    try {
      if (S.fotoIzin === null) await fotoIzinHazirla();
      var v = await rpc('destek_ek_liste', { p_talep: Number(talepId) });
      var html = talepKartHtml(v || {});
      if (!html) { kok.style.display = 'none'; return; }
      kok.style.display = ''; kok.innerHTML = html;
      kartBagla(kok, Number(talepId), v, 'talep');
    } catch (err) { if (sunucuYok(err)) S.yok = true; kok.style.display = 'none'; }
  };
  YENILE.talep = function (id) { var k = document.getElementById('yyEkKok'); if (k && Number(k.getAttribute('data-talep')) === Number(id)) return window.destekEkPanel(k, id); if (S.modTalep === Number(id)) return window.destekEkGoster(id); };
  // Moderatör Talep kutusu: ekleri alt pencerede göster
  window.destekEkGoster = function (talepId) {
    S.modTalep = Number(talepId);
    var m = modal('<div class="yukleniyor">Deliller yükleniyor…</div>');
    rpc('destek_ek_liste', { p_talep: Number(talepId) }).then(function (v) {
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      var l = (v && v.deliller) || [];
      kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Talep #' + Number(talepId) + ' · deliller</h3>' +
        '<p class="alt">Oyun kayıtları oyuncunun gönderdiği andaki hâliyle saklanır.</p><div id="dlMod">' +
        (l.length ? l.map(function (x) { return delilHtml(x, 'talep'); }).join('') : '<p class="alt">Delil yok.</p>') + '</div>' +
        '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
      kartBagla(kutu.querySelector('#dlMod'), Number(talepId), v, 'talep');
    }, function (err) { modalKapat(); tst(hataYaz(err), true); });
  };

  /* ---------- adliyeDosya sarılır: kart iddia kartının hemen altına girer ---------- */
  function sar() {
    if (typeof window.adliyeDosya !== 'function' || window.adliyeDosya.__delil) return false;
    var onceki = window.adliyeDosya;
    var yeni = async function (id) {
      var sonuc = await onceki.apply(this, arguments);
      if (S.yok) return sonuc;
      try {
        if (S.fotoIzin === null) await fotoIzinHazirla();
        var v = await rpc('adliye_delil_liste', { p_dava: Number(id) });
        var root = document.getElementById('icerik');
        if (!root || !v) return sonuc;
        var eski = root.querySelector('#adlDelilKart'); if (eski) eski.remove();
        if (v.ekleyebilir) { S.davaVar = true; }
        var k = document.createElement('div'); k.className = 'kart'; k.id = 'adlDelilKart';
        k.innerHTML = kartHtml(Number(id), v);
        var ilk = root.querySelector('.kart');
        if (ilk) ilk.insertAdjacentElement('afterend', k); else root.appendChild(k);
        kartBagla(k, Number(id), v);
      } catch (err) { if (sunucuYok(err)) S.yok = true; }
      return sonuc;
    };
    yeni.__delil = true;
    window.adliyeDosya = yeni;
    try { adliyeDosya = yeni; } catch (e) {}
    return true;
  }
  if (!sar()) {
    var n = 0, t = setInterval(function () { if (sar() || ++n > 40) clearInterval(t); }, 500);
  }
})();
