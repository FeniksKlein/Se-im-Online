/* =====================================================================
   20.12.2026 · ADLİYE DELİL DOSYASI (adliye_delil_*)
   Arka uç: sql/zz_20261220_adliye_delil.sql
   - Dava ekranına "Delil dosyası" kartı (adliyeDosya sarılır).
   - Oyun kaydı delili (ana delil): sohbet/özel mesaj ve Kürsü'de yazıya dokun → "Davaya delil olarak ekle"
     (window.adliyeDelilEkleSec, sohbet_tasarim.js ve kursu.js çağırır); para hareketi dava ekranından seçilir.
   - Fotoğraf / ekran görüntüsü (ek delil): telefonda 1600 px JPEG'e küçültülür, özel depoya (adliye-delil) yüklenir.
     iPhone uygulamasında 1.0.28'den önce kamera izni metni olmadığından fotoğraf düğmesi gösterilmez.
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
  window.adliyeDelilVarMi = function () { return !S.yok && !!S.davaVar; };
  setTimeout(function () { try { if (typeof API !== 'undefined' && API && API.rpc && typeof D !== 'undefined' && D.durum && D.durum.profil) davalarimGetir(true); } catch (e) {} }, 25000);

  var TUR_AD = { foto: 'Fotoğraf', mesaj: 'Sohbet mesajı', ozel: 'Özel mesaj', para: 'Para hareketi', kursu: 'Kürsü gönderisi' };
  var TARAF_AD = { davaci: 'Davacı', davali: 'Davalı' };

  /* ---------- sohbet / özel mesaj / Kürsü'den: "Davaya delil olarak ekle" ---------- */
  window.adliyeDelilEkleSec = function (kayit) {
    if (!kayit || !kayit.id || !kayit.tur) return;
    var m = modal('<div class="yukleniyor">Davaların yükleniyor…</div>');
    davalarimGetir(true).then(function (l) {
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      if (!l.length) {
        kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Davaya delil ekle</h3>' +
          '<p class="alt" style="margin-top:6px">Delil ekleyebileceğin açık bir davan yok. Delili yalnız davacı, davalı ya da avukatları, dava açıkken ekleyebilir.</p>' +
          '<button class="btn ikinci" id="adlDlKapat">Tamam</button>';
        kutu.querySelector('#adlDlKapat').onclick = modalKapat; return;
      }
      kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Davaya delil olarak ekle</h3>' +
        '<div class="kucuk" style="margin:8px 0;padding:10px 12px;border-radius:12px;background:rgba(255,255,255,.06);white-space:pre-wrap;overflow-wrap:anywhere">' + esc(kayit.onizle || '') + '</div>' +
        '<p class="alt">Kayıt sunucudan alınır ve eklendiği hâliyle dosyaya girer; sonradan silinse ya da düzenlense de delil değişmez. Karşı taraf, mahkeme ve oyun yönetimi görür.</p>' +
        '<label for="adlDlAc" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Açıklama (isteğe bağlı)</label>' +
        '<textarea id="adlDlAc" maxlength="300" rows="2" placeholder="Bu kayıt neyi kanıtlıyor?" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
        '<p style="font-size:15px;font-weight:700;margin:12px 0 6px">Hangi davaya?</p>' +
        l.map(function (d) {
          return '<button class="btn ikinci" data-dl-dava="' + Number(d.id) + '" style="text-align:left;white-space:normal;line-height:1.35">#' + Number(d.id) + ' · ' + esc(d.davaci || '—') + ' – ' + esc(d.davali || '—') +
            '<br><small style="opacity:.75">' + esc(TARAF_AD[d.taraf] || '') + ' tarafısın' + (d.durum === 'karar' ? ' · istinaf aşaması' : '') + '</small></button>';
        }).join('') +
        '<button class="btn ikinci" id="adlDlVaz">Vazgeç</button>';
      kutu.querySelector('#adlDlVaz').onclick = modalKapat;
      kutu.querySelectorAll('[data-dl-dava]').forEach(function (b) {
        b.onclick = function () {
          var dava = Number(b.getAttribute('data-dl-dava'));
          kutu.querySelectorAll('button').forEach(function (x) { x.disabled = true; });
          rpc('adliye_delil_kayit_ekle', { p_dava: dava, p_tur: kayit.tur, p_kaynak: Number(kayit.id), p_kanal: kayit.kanal || null, p_aciklama: (kutu.querySelector('#adlDlAc').value || '').trim() || null })
            .then(function () { modalKapat(); tst('Delil, Dava #' + dava + ' dosyasına eklendi.'); },
                  function (err) { kutu.querySelectorAll('button').forEach(function (x) { x.disabled = false; }); tst(hataYaz(err), true); });
        };
      });
    });
  };

  /* ---------- dava ekranı kartı ---------- */
  function delilHtml(x) {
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
      '<div style="display:flex;flex-wrap:wrap;gap:6px;align-items:center"><span class="rozet">' + esc(TUR_AD[x.tur] || x.tur) + '</span><span class="rozet ' + (x.taraf === 'davaci' ? 'altin' : '') + '">' + esc(TARAF_AD[x.taraf] || '') + '</span>' +
      '<span class="kucuk">' + esc(x.ekleyen || '') + ' · ' + esc(zaman(x.zaman)) + '</span></div>' + govde +
      (x.aciklama ? '<p class="kucuk" style="margin-top:6px;white-space:pre-wrap;overflow-wrap:anywhere"><b>Açıklama:</b> ' + esc(x.aciklama) + '</p>' : '') +
      '<div style="display:flex;flex-wrap:wrap;gap:8px;margin-top:6px">' +
      (x.kaldirabilir ? '<button class="btn ikinci" style="width:auto;margin:0;min-height:40px;padding:0 14px" data-dl-kaldir="' + Number(x.id) + '" data-dl-benim="' + (x.benim ? 1 : 0) + '">' + (x.benim ? 'Geri çek' : 'Kaldır') + '</button>' : '') +
      (!x.benim ? '<button class="btn ikinci" style="width:auto;margin:0;min-height:40px;padding:0 14px" data-dl-bildir="' + Number(x.id) + '">Uygunsuz içerik bildir</button>' : '') +
      '</div></div></div>';
  }

  function kartHtml(id, v) {
    if (!v.gorebilir) {
      return '<h3>Delil dosyası</h3><p class="alt">' + (Number(v.sayi) ? 'Bu dosyaya ' + Number(v.sayi) + ' delil sunuldu. ' : 'Bu dosyaya henüz delil sunulmadı. ') +
        'Deliller yalnız taraflara, avukatlarına, mahkemeye ve oyun yönetimine açıktır.</p>';
    }
    var l = v.deliller || [], h = '<h3>Delil dosyası</h3>' +
      '<p class="alt">Ana delil oyun kaydıdır (mesaj, para hareketi, Kürsü); sunucudan alınır, değiştirilemez. Fotoğraf ve ekran görüntüsü ek delildir. Sahte ya da uygunsuz delil sunmak yaptırım sebebidir.</p>';
    h += l.length ? l.map(delilHtml).join('') : '<p class="alt">Henüz delil eklenmedi.</p>';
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

  function davaYenile(id) { try { if (typeof adliyeDosya === 'function') adliyeDosya(id); } catch (e) {} }

  function kartBagla(kok, id, v) {
    fotolariYukle(kok);
    kok.querySelectorAll('[data-dl-kaldir]').forEach(function (b) {
      b.onclick = function () {
        var did = Number(b.getAttribute('data-dl-kaldir')), benim = b.getAttribute('data-dl-benim') === '1';
        if (benim) {
          onayla('Delili geri çek', 'Delil dosyadan çıkarılır. Sonra yeniden ekleyebilirsin.', 'Geri çek', true).then(function (ok) {
            if (!ok) return;
            rpc('adliye_delil_kaldir', { p_id: did, p_neden: null }).then(function () { tst('Delil geri çekildi.'); davaYenile(id); }, function (err) { tst(hataYaz(err), true); });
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
          rpc('adliye_delil_kaldir', { p_id: did, p_neden: g }).then(function () { modalKapat(); tst('Delil kaldırıldı.'); davaYenile(id); }, function (err) { tst(hataYaz(err), true); });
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
    if (pb) pb.onclick = function () { paraSec(id); };
    var fb = kok.querySelector('[data-dl-fotoekle]');
    if (fb) fb.onclick = function () { fotoSec(id, v); };
  }

  function paraSec(id) {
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
          rpc('adliye_delil_kayit_ekle', { p_dava: id, p_tur: 'para', p_kaynak: hid, p_kanal: null, p_aciklama: null })
            .then(function () { modalKapat(); tst('Para hareketi delil olarak eklendi.'); davaYenile(id); },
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
  function fotoSec(id, v) {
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
          '<p class="alt">Yalnız davayla ilgili görüntü ekle. Fotoğrafı karşı taraf, mahkeme ve oyun yönetimi görür. Uygunsuz ya da sahte görüntü kaldırılır ve yaptırım uygulanır.</p>' +
          '<label for="adlDlFAc" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Açıklama (isteğe bağlı)</label>' +
          '<textarea id="adlDlFAc" maxlength="300" rows="2" placeholder="Bu görüntü neyi gösteriyor?" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
          '<button class="btn altin" id="adlDlGonder">Delil olarak gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
        var gb = kutu.querySelector('#adlDlGonder');
        gb.onclick = function () {
          gb.disabled = true; gb.textContent = 'Yükleniyor…';
          var ac = (kutu.querySelector('#adlDlFAc').value || '').trim() || null, kayit;
          rpc('adliye_delil_foto_hazirla', { p_dava: id }).then(function (k) {
            kayit = k;
            var sb = API.realtimeClient;
            if (!sb || !sb.storage) throw new Error('Fotoğraf yükleme bu sürümde kullanılamıyor.');
            return sb.storage.from(k.kova || 'adliye-delil').upload(k.yol, r.blob, { contentType: 'image/jpeg', upsert: false, cacheControl: '3600' });
          }).then(function (u) {
            if (u && u.error) throw new Error('Fotoğraf yüklenemedi: ' + (u.error.message || 'bilinmeyen hata'));
            return rpc('adliye_delil_foto_onayla', { p_id: Number(kayit.id), p_aciklama: ac });
          }).then(function () { modalKapat(); tst('Fotoğraf delil olarak eklendi.'); davaYenile(id); },
            function (err) { gb.disabled = false; gb.textContent = 'Yeniden dene'; tst(hataYaz(err), true); });
        };
      }).catch(function (err) { modalKapat(); tst(hataYaz(err), true); });
    };
    inp.click();
  }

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
