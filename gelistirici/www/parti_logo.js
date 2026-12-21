/* =====================================================================
   21.12.2026 · PARTİ LOGOSU (moderatör onaylı)
   Arka uç: sql/zz_20261221_parti_logo.sql
   - Onaylanan logo partinin "amblem" alanına 'logo/<yol>' olarak yazılır. Amblem her ekrana aynı
     alandan gittiği için burada yalnız ÇİZİCİ genişletilir: amblemSvg (ve VERI.amblem.find)
     'logo/…' gelince resim çizer. Böylece parti sayfası, oy pusulası, Meclis, sonuç ekranları,
     haritalar, aday listeleri, rozetler… hepsinde logo görünür.
   - Genel başkan: Parti › "Parti kimliğini yönet" › "Logo yükle" (window.partiLogoModal).
   - Moderatör: Moderasyon Merkezi › Parti logoları (window.modPartiLogoEkrani).
   Sunucu yoksa hiçbir şey değişmez (hazır amblemler çalışmaya devam eder).
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_PARTI_LOGO) return;
  window.SO_PARTI_LOGO = true;

  var IOS_FOTO_SURUM = '1.0.28';
  var KOVA = 'parti-logo';
  var KAYIT = {};            // 'logo/…' → { id, ad, svg }
  var S = { fotoIzin: null, yok: false };

  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function rpc(fn, a) { return API.rpc(fn, a || {}); }
  function tst(m, h) { if (typeof toast === 'function') toast(m, h); }
  function hataYaz(err) { var m = String((err && err.message) || err || 'Bir hata oluştu.'); return typeof hataCevir === 'function' ? hataCevir(m) : m; }
  function zaman(t) { try { return t ? (typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR')) : ''; } catch (e) { return ''; } }
  function logoMu(a) { return typeof a === 'string' && a.indexOf('logo/') === 0; }
  function adres(yolVeyaAmblem) {
    var y = String(yolVeyaAmblem || '').replace(/^logo\//, '');
    if (!/^[0-9]+\/[0-9a-f]{32}\.png$/.test(y)) return '';
    var kok = (typeof AYAR !== 'undefined' && AYAR && AYAR.SUPABASE_URL) || 'https://viewlouzlzxteygtnsgd.supabase.co';
    return kok + '/storage/v1/object/public/' + KOVA + '/' + y;
  }
  window.partiLogoAdres = adres;
  function ic(amblem) {
    var u = adres(amblem);
    return u ? '<image href="' + esc(u) + '" x="0" y="0" width="24" height="24" preserveAspectRatio="xMidYMid meet"/>' : '';
  }
  function kaydet(amblem) {
    if (!logoMu(amblem) || KAYIT[amblem]) return;
    KAYIT[amblem] = { id: amblem, ad: 'Parti logosu', svg: ic(amblem) };
  }

  /* ---------- 1) çizici: amblemSvg + VERI.amblem.find ---------- */
  function cizicileriKur() {
    var asil = window.amblemSvg;
    if (typeof asil === 'function' && !asil.__logo) {
      var yeni = function (id, renk) {
        if (logoMu(id)) {
          kaydet(id);
          return '<svg viewBox="0 0 24 24" fill="currentColor" style="color:' + esc(renk || '#fff') + '">' + ic(id) + '</svg>';
        }
        return asil.apply(this, arguments);
      };
      yeni.__logo = true;
      window.amblemSvg = yeni;
      try { amblemSvg = yeni; } catch (e) {}
    }
    // Bazı ekranlar (afiş, kart) amblemi doğrudan VERI.amblem'den arar: logo kayıtları listeye girmeden bulunur.
    try {
      var L = window.VERI && VERI.amblem;
      if (L && !L.__logo) {
        var bul = L.find;
        Object.defineProperty(L, 'find', { configurable: true, writable: true, enumerable: false, value: function (fn, t) {
          var r = bul.call(this, fn, t);
          if (r !== undefined) return r;
          for (var k in KAYIT) { if (fn.call(t, KAYIT[k])) return KAYIT[k]; }
          return undefined;
        } });
        Object.defineProperty(L, '__logo', { value: true, enumerable: false });
      }
    } catch (e) {}
  }
  cizicileriKur();
  setTimeout(cizicileriKur, 0);

  function logolariGetir() {
    if (S.yok || typeof API === 'undefined' || !API || !API.rpc) return;
    rpc('parti_logolari').then(function (l) { (Array.isArray(l) ? l : []).forEach(function (x) { kaydet(x.amblem); }); },
      function (err) { if (/parti_logolari|could not find|404/i.test(String(err && err.message))) S.yok = true; });
  }
  setTimeout(logolariGetir, 4000);
  setInterval(function () { if (!document.hidden) logolariGetir(); }, 10 * 60 * 1000);

  /* ---------- iPhone: fotoğraf izni metni 1.0.28 ile geldi; öncesinde fotoğraf seçici çökebilir ---------- */
  function surumBuyukEsit(a, b) {
    var x = String(a || '0').split('.').map(Number), y = String(b).split('.').map(Number);
    for (var i = 0; i < 3; i++) { if ((x[i] || 0) > (y[i] || 0)) return true; if ((x[i] || 0) < (y[i] || 0)) return false; }
    return true;
  }
  function fotoIzin() {
    if (S.fotoIzin !== null) return Promise.resolve(S.fotoIzin);
    var C = window.Capacitor;
    try {
      if (!C || !C.isNativePlatform || !C.isNativePlatform() || C.getPlatform() !== 'ios') { S.fotoIzin = true; return Promise.resolve(true); }
      var app = C.Plugins && C.Plugins.App;
      if (!app || !app.getInfo) { S.fotoIzin = false; return Promise.resolve(false); }
      return Promise.resolve(app.getInfo()).then(function (i) { S.fotoIzin = surumBuyukEsit(i && i.version, IOS_FOTO_SURUM); return S.fotoIzin; }, function () { S.fotoIzin = false; return false; });
    } catch (e) { S.fotoIzin = false; return Promise.resolve(false); }
  }

  /* ---------- resim → 512×512 şeffaf PNG ---------- */
  function resimAc(dosya) {
    return new Promise(function (res, rej) {
      var url = URL.createObjectURL(dosya), img = new Image();
      img.onload = function () { URL.revokeObjectURL(url); res(img); };
      img.onerror = function () { URL.revokeObjectURL(url); rej(new Error('Bu dosya resim olarak açılamadı. PNG ya da JPEG seç.')); };
      img.src = url;
    });
  }
  function pngYap(img, sinir) {
    var en = img.naturalWidth || img.width, boy = img.naturalHeight || img.height;
    if (!en || !boy) return Promise.reject(new Error('Resim okunamadı.'));
    if (Math.min(en, boy) < 64) return Promise.reject(new Error('Resim çok küçük; en az 64×64 piksel bir logo seç.'));
    var olcu = [512, 384, 256];
    function dene(i) {
      var c = document.createElement('canvas'), k = olcu[i];
      c.width = k; c.height = k;
      var x = c.getContext('2d'), o = Math.min(k / en, k / boy), w = Math.round(en * o), h = Math.round(boy * o);
      x.imageSmoothingQuality = 'high';
      x.drawImage(img, Math.round((k - w) / 2), Math.round((k - h) / 2), w, h);
      return new Promise(function (r) { c.toBlob(r, 'image/png'); }).then(function (b) {
        if (!b) throw new Error('Resim hazırlanamadı.');
        if (b.size <= sinir) return { blob: b, url: c.toDataURL('image/png') };
        if (i + 1 < olcu.length) return dene(i + 1);
        throw new Error('Logo çok karmaşık/büyük; daha sade bir görsel seç.');
      });
    }
    return dene(0);
  }

  var KURALLAR = '<ul class="kucuk" style="margin:6px 0 10px;padding-left:18px;line-height:1.5">' +
    '<li>Kare, sade ve arka planı şeffaf (PNG) bir logo en iyi görünür.</li>' +
    '<li>Gerçek bir siyasi partinin logosu ya da ona benzeyen logo kabul edilmez.</li>' +
    '<li>Bölücü, yasa dışı, hakaret içeren, müstehcen semboller ve gerçek kişi fotoğrafları kabul edilmez.</li>' +
    '<li>Logo oyun yönetimi onaylayınca yayına girer; onaydan sonra 3 gün yeni logo gönderilemez.</li></ul>';

  function onizle(src, renk, boy) {
    boy = boy || 96;
    return '<div style="width:' + boy + 'px;height:' + boy + 'px;border-radius:' + Math.round(boy / 4) + 'px;background:' + esc(renk || '#888') + '22;display:grid;place-items:center;margin:0 auto">' +
      '<img src="' + esc(src) + '" alt="Logo" style="width:' + Math.round(boy * 0.8) + 'px;height:' + Math.round(boy * 0.8) + 'px;object-fit:contain"></div>';
  }

  /* ---------- 2) genel başkan ekranı ---------- */
  window.partiLogoModal = function (pid) {
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>');
    Promise.all([rpc('parti_logo_durum', { p_parti: Number(pid) }), fotoIzin()]).then(function (r) {
      var d = r[0] || {}, izin = r[1];
      var kutu = m.querySelector('.modal'); if (!kutu) return;
      var h = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Parti logosu</h3>' +
        '<p class="alt">Kendi logonu yükle. Oyun yönetimi inceleyip onaylayınca partinin amblemi yerine bu logo <b>oyunun her yerinde</b> görünür: parti sayfası, oy pusulası, Meclis, seçim sonuçları, haritalar ve aday listeleri.</p>';
      h += '<div class="kart" style="text-align:center;background:var(--panel2);margin:8px 0"><div class="kucuk" style="margin-bottom:8px">Şu anda kullanılan</div>' +
        (typeof amblemKutu === 'function' ? '<div style="display:flex;justify-content:center">' + amblemKutu({ renk: d.renk, amblem: d.amblem }, 72) + '</div>' : '') +
        '<div class="kucuk" style="margin-top:6px">' + (d.logo_var ? 'Yüklenmiş logo' : 'Hazır amblem') + '</div></div>';
      if (d.bekleyen) {
        h += '<div class="kart" style="margin:8px 0"><b>İncelemede</b><div style="margin:10px 0">' + onizle(adres(d.bekleyen.yol), d.renk, 88) + '</div>' +
          '<p class="kucuk">' + esc(zaman(d.bekleyen.zaman)) + ' tarihinde gönderildi. Oyun yönetimi karar verince bildirim alırsın.</p>' +
          '<button class="btn ikinci" data-pl="geri">Başvuruyu geri çek</button></div>';
      }
      if (d.son && d.son.durum === 'ret') {
        h += '<div class="kart" style="margin:8px 0;border-color:#e5574f66"><b style="color:#e5574f">Son logon reddedildi</b><p class="kucuk" style="overflow-wrap:anywhere">Gerekçe: ' + esc(d.son.neden || '—') + '</p></div>';
      }
      if (d.gb_miyim) {
        h += KURALLAR;
        if (d.gonderebilir) {
          if (izin) h += '<button class="btn altin" data-pl="sec">Logo seç ve gönder</button>';
          else h += '<p class="kucuk">iPhone uygulamasında logo yükleme 1.0.28 sürümüyle açıldı. Uygulamayı App Store\'dan güncelleyince buradan yükleyebilirsin.</p>';
        } else if (d.engel && !d.bekleyen) {
          h += '<p class="kucuk" style="color:var(--gold2)">' + esc(d.engel) + '</p>';
        }
        if (d.logo_var) h += '<button class="btn ikinci" data-pl="kaldir">Logoyu kaldır, hazır ambleme dön</button>';
      } else {
        h += '<p class="kucuk">Logoyu yalnız görevdeki genel başkan yükleyebilir.</p>';
      }
      h += '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
      kutu.innerHTML = h;
      var b;
      if ((b = kutu.querySelector('[data-pl="sec"]'))) b.onclick = function () { dosyaSec(pid, d); };
      if ((b = kutu.querySelector('[data-pl="geri"]'))) b.onclick = function () {
        this.disabled = true;
        rpc('parti_logo_geri_cek').then(function () { tst('Logo başvurusu geri çekildi.'); window.partiLogoModal(pid); }, function (err) { tst(hataYaz(err), true); window.partiLogoModal(pid); });
      };
      if ((b = kutu.querySelector('[data-pl="kaldir"]'))) b.onclick = function () {
        if (!confirm('Logo kaldırılsın ve parti önceki hazır amblemine dönsün mü? Yeniden logo için tekrar onay gerekir.')) return;
        this.disabled = true;
        rpc('parti_logo_kaldir').then(function () { modalKapat(); tst('Logo kaldırıldı; parti hazır amblemine döndü.'); yenile(pid); }, function (err) { tst(hataYaz(err), true); window.partiLogoModal(pid); });
      };
    }, function (err) { modalKapat(); tst(hataYaz(err), true); });
  };

  function yenile(pid) {
    try { if (typeof durumYenile === 'function') durumYenile(); } catch (e) {}
    try { if (typeof partiDetay === 'function') partiDetay(pid); } catch (e) {}
  }

  function dosyaSec(pid, d) {
    var inp = document.createElement('input');
    inp.type = 'file'; inp.accept = 'image/png,image/jpeg,image/webp,image/*';
    inp.style.display = 'none';
    document.body.appendChild(inp);
    inp.onchange = function () {
      var f = inp.files && inp.files[0]; inp.remove();
      if (!f) return;
      if (f.size > 25 * 1048576) { tst('Dosya çok büyük (en çok 25 MB seçilebilir).', true); return; }
      var m = modal('<div class="yukleniyor">Logo hazırlanıyor…</div>');
      resimAc(f).then(function (img) { return pngYap(img, Number(d.bayt) || 1048576); }).then(function (r) {
        var kutu = m.querySelector('.modal'); if (!kutu) return;
        kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Logoyu gönder</h3>' +
          '<p class="alt">Logon parti renginde böyle görünecek:</p>' +
          '<div style="display:flex;gap:18px;justify-content:center;align-items:flex-end;margin:10px 0 6px">' + onizle(r.url, d.renk, 96) + onizle(r.url, d.renk, 44) +
          '<span class="parti" style="display:inline-flex;align-items:center;gap:6px"><img src="' + r.url + '" alt="" style="width:17px;height:17px;object-fit:contain">' + esc(d.kisa || '') + '</span></div>' +
          KURALLAR +
          '<button class="btn altin" id="plGonder">Onaya gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
        var gb = kutu.querySelector('#plGonder');
        gb.onclick = function () {
          gb.disabled = true; gb.textContent = 'Yükleniyor…';
          var k;
          rpc('parti_logo_hazirla').then(function (x) {
            k = x;
            var sb = API.realtimeClient;
            if (!sb || !sb.storage) throw new Error('Logo yükleme bu sürümde kullanılamıyor.');
            return sb.storage.from(k.kova || KOVA).upload(k.yol, r.blob, { contentType: 'image/png', upsert: false, cacheControl: '31536000' });
          }).then(function (u) {
            if (u && u.error) throw new Error('Logo yüklenemedi: ' + (u.error.message || 'bilinmeyen hata'));
            return rpc('parti_logo_gonder', { p_id: Number(k.id) });
          }).then(function () {
            modalKapat(); tst('Logon oyun yönetiminin onayına gönderildi. Karar verilince bildirim alacaksın.');
          }, function (err) { gb.disabled = false; gb.textContent = 'Yeniden dene'; tst(hataYaz(err), true); });
        };
      }).catch(function (err) { modalKapat(); tst(hataYaz(err), true); });
    };
    inp.click();
  }

  /* ---------- 3) moderatör ekranı ---------- */
  var MD = { sekme: 'bekleyen' };
  var RET = ['Gerçek bir siyasi partinin logosuna benziyor.', 'Bölücü ya da yasa dışı sembol içeriyor.', 'Hakaret, müstehcen ya da uygunsuz içerik.',
    'Gerçek bir kişinin fotoğrafı ya da yüzü.', 'Logo okunmuyor / çok düşük kalite.', 'Logo değil (ekran görüntüsü, yazı, rastgele resim).'];
  var DURUM = { bekliyor: 'Bekliyor', kabul: 'Onaylandı', ret: 'Reddedildi', kaldirildi: 'Kaldırıldı', degisti: 'Yerine başkası geçti' };

  window.modPartiLogoSayi = function () { return rpc('mod_parti_logo_sayi').catch(function () { return 0; }); };

  function satirHtml(x) {
    var sekme = MD.sekme;
    var h = '<div class="kart" style="margin:0 0 10px"><div style="display:flex;gap:14px;align-items:center">' +
      onizle(adres(x.yol), x.renk, 84) +
      '<div style="flex:1;min-width:0"><b style="font-size:17px;overflow-wrap:anywhere">' + esc(x.parti) + ' (' + esc(x.kisa) + ')</b>' +
      '<div class="kucuk">' + Number(x.uye || 0) + ' üye · gönderen ' + esc(x.gonderen || '—') + '</div>' +
      '<div class="kucuk">' + esc(zaman(sekme === 'bekleyen' ? x.zaman : (x.karar_at || x.zaman))) + (sekme !== 'bekleyen' ? ' · ' + esc(DURUM[x.durum] || x.durum) + (x.karar_veren ? ' · ' + esc(x.karar_veren) : '') : '') + '</div>' +
      (x.neden && sekme !== 'bekleyen' ? '<div class="kucuk" style="overflow-wrap:anywhere">' + esc(x.neden) + '</div>' : '') + '</div></div>';
    if (sekme === 'bekleyen') {
      h += '<div class="kucuk" style="display:flex;gap:10px;align-items:center;margin:10px 0 4px;flex-wrap:wrap">Şimdiki: ' +
        (typeof amblemKutu === 'function' ? amblemKutu({ renk: x.renk, amblem: x.amblem }, 34) : '') +
        ' · Koyu ve açık zeminde: <span style="display:inline-grid;place-items:center;width:40px;height:40px;border-radius:10px;background:#111"><img src="' + esc(adres(x.yol)) + '" alt="" style="width:32px;height:32px;object-fit:contain"></span>' +
        '<span style="display:inline-grid;place-items:center;width:40px;height:40px;border-radius:10px;background:#f4f4f4"><img src="' + esc(adres(x.yol)) + '" alt="" style="width:32px;height:32px;object-fit:contain"></span>' +
        '<button type="button" class="btn ikinci" style="width:auto;margin:0;min-height:40px;padding:0 12px" data-buyut="' + esc(x.yol) + '">Büyüt</button></div>' +
        '<div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:8px"><button class="btn altin" style="flex:1;min-width:130px;margin:0" data-kabul="' + Number(x.id) + '">Onayla</button>' +
        '<button class="btn ikinci" style="flex:1;min-width:130px;margin:0" data-ret="' + Number(x.id) + '">Reddet</button></div>';
    } else if (sekme === 'aktif') {
      h += '<button class="btn ikinci" style="margin-top:8px" data-kaldir="' + Number(x.parti_id) + '" data-ad="' + esc(x.kisa) + '">Logoyu kaldır (uygunsuz)</button>';
    }
    return h + '</div>';
  }

  function gerekceSor(baslik, aciklama, cb) {
    var m = modal('<h3>' + esc(baslik) + '</h3><p class="alt">' + esc(aciklama) + '</p>' +
      '<div style="display:flex;flex-direction:column;gap:6px;margin:8px 0">' + RET.map(function (r, i) {
        return '<button type="button" class="btn ikinci" style="margin:0;text-align:left;white-space:normal" data-hazir="' + i + '">' + esc(r) + '</button>';
      }).join('') + '</div>' +
      '<label for="plNeden" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Gerekçe (genel başkana iletilir)</label>' +
      '<textarea id="plNeden" maxlength="300" rows="3" style="display:block;width:100%;min-width:0;box-sizing:border-box;font:inherit;font-size:16px;padding:10px 12px;border-radius:12px"></textarea>' +
      '<button class="btn altin" id="plTamam">Gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var ta = m.querySelector('#plNeden');
    m.querySelectorAll('[data-hazir]').forEach(function (b) { b.onclick = function () { ta.value = RET[Number(b.getAttribute('data-hazir'))]; }; });
    m.querySelector('#plTamam').onclick = function () {
      var v = (ta.value || '').trim();
      if (v.length < 5) { tst('Gerekçe yaz ya da hazır gerekçelerden birini seç.', true); return; }
      this.disabled = true; cb(v, this);
    };
  }

  function css() {
    if (document.getElementById('partiLogoCss')) return;
    var st = document.createElement('style'); st.id = 'partiLogoCss';
    st.textContent = '.pl-sekme{display:flex;gap:4px;background:var(--panel);border:1px solid var(--line2,rgba(255,255,255,.1));border-radius:14px;padding:4px;margin:0 0 12px;overflow-x:auto}' +
      '.pl-sekme button{flex:1 0 auto;min-height:40px;padding:6px 12px;border-radius:10px;border:0;background:transparent;color:var(--mut);font:inherit;font-size:14px;font-weight:700;cursor:pointer;white-space:nowrap}' +
      '.pl-sekme button.on{background:var(--panel3,rgba(255,255,255,.1));color:var(--txt,#fff)}';
    document.head.appendChild(st);
  }
  function modPartiLogoEkrani() {
    css();
    if (typeof yukleniyor === 'function') yukleniyor('Parti logoları');
    rpc('mod_parti_logo_liste', { p_tur: MD.sekme }).then(function (d) {
      var l = d.liste || [];
      var sek = [['bekleyen', 'Bekleyen' + (d.bekleyen_sayi ? ' (' + d.bekleyen_sayi + ')' : '')], ['aktif', 'Kullanılanlar'], ['gecmis', 'Geçmiş']];
      var govde = '<div class="pl-sekme" id="plSek">' + sek.map(function (s) { return '<button class="' + (MD.sekme === s[0] ? 'on' : '') + '" data-s="' + s[0] + '">' + s[1] + '</button>'; }).join('') + '</div>' +
        (MD.sekme === 'bekleyen' ? '<p class="alt" style="margin:0 2px 10px">Genel başkanların gönderdiği logolar. Onaylanan logo partinin amblemi yerine oyunun her yerinde görünür. Gerçek parti logosu, bölücü/yasa dışı sembol, hakaret, müstehcenlik ve gerçek kişi fotoğrafı reddedilir. Ret gerekçesi genel başkana gider.</p>' : '') +
        (l.length ? l.map(satirHtml).join('') : '<div class="kart">' + (MD.sekme === 'bekleyen' ? 'Onay bekleyen logo yok.' : 'Kayıt yok.') + '</div>');
      if (typeof iskelet === 'function') iskelet('Parti logoları', govde, { geri: true });
      var kok = document.getElementById('icerik') || document;
      kok.querySelectorAll('#plSek [data-s]').forEach(function (b) { b.onclick = function () { MD.sekme = b.getAttribute('data-s'); modPartiLogoEkrani(); }; });
      kok.querySelectorAll('[data-buyut]').forEach(function (b) {
        b.onclick = function () { modal('<img src="' + esc(adres(b.getAttribute('data-buyut'))) + '" alt="Logo" style="display:block;width:100%;height:auto;border-radius:10px;background:repeating-conic-gradient(#ccc 0 25%,#fff 0 50%) 0 0/20px 20px"><button class="btn ikinci" onclick="modalKapat()">Kapat</button>'); };
      });
      kok.querySelectorAll('[data-kabul]').forEach(function (b) {
        b.onclick = function () {
          b.disabled = true;
          rpc('mod_parti_logo_karar', { p_id: Number(b.getAttribute('data-kabul')), p_kabul: true, p_neden: null })
            .then(function () { tst('Logo onaylandı; parti artık bu logoyu kullanıyor.'); logolariGetir(); modPartiLogoEkrani(); },
                  function (err) { b.disabled = false; tst(hataYaz(err), true); modPartiLogoEkrani(); });
        };
      });
      kok.querySelectorAll('[data-ret]').forEach(function (b) {
        b.onclick = function () {
          gerekceSor('Logoyu reddet', 'Genel başkan gerekçeyi görür ve yeni logo gönderebilir.', function (v, dug) {
            rpc('mod_parti_logo_karar', { p_id: Number(b.getAttribute('data-ret')), p_kabul: false, p_neden: v })
              .then(function () { modalKapat(); tst('Logo reddedildi.'); modPartiLogoEkrani(); }, function (err) { dug.disabled = false; tst(hataYaz(err), true); });
          });
        };
      });
      kok.querySelectorAll('[data-kaldir]').forEach(function (b) {
        b.onclick = function () {
          gerekceSor(b.getAttribute('data-ad') + ' logosunu kaldır', 'Parti önceki hazır amblemine döner; genel başkana gerekçe gider.', function (v, dug) {
            rpc('mod_parti_logo_kaldir', { p_parti: Number(b.getAttribute('data-kaldir')), p_neden: v })
              .then(function () { modalKapat(); tst('Logo kaldırıldı.'); modPartiLogoEkrani(); }, function (err) { dug.disabled = false; tst(hataYaz(err), true); });
          });
        };
      });
    }, function (err) {
      if (typeof iskelet === 'function') iskelet('Parti logoları', '<div class="kart">' + esc(hataYaz(err)) + '</div>', { geri: true });
    });
  }
  window.modPartiLogoEkrani = modPartiLogoEkrani;
})();
