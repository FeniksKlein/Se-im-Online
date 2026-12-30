/* =====================================================================
   21.12.2026 · PARTİ LOGOSU (moderatör onaylı)
   Arka uç: sql/zz_20261221_parti_logo.sql
   - Onaylanan logo partinin "amblem" alanına 'logo/<yol>' olarak yazılır. Amblem her ekrana aynı
     alandan gittiği için burada yalnız ÇİZİCİ genişletilir: amblemSvg (ve VERI.amblem.find)
     'logo/…' gelince resim çizer. Böylece parti sayfası, oy pusulası, Meclis, sonuç ekranları,
     haritalar, aday listeleri, rozetler… hepsinde logo görünür.
   - Genel başkan: Parti › "Parti kimliğini yönet" › "Logo yükle" (window.partiLogoModal).
   - Moderatör: Moderasyon Merkezi › Parti logoları (window.modPartiLogoEkrani).
   - 21.12.2026 (-6) LOGO STANDARDI: yüklenen logo kutuyu tam doldurur (svg.pl-logo); yükleme "kırp ve yerleştir"
     ekranından geçer (kirpEkrani: sürükle, yakınlaştır, otomatik boşluk kırpma, 512×512 çıktı).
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
    if (!/^(k\/)?[0-9]+\/[0-9a-f]{32}\.png$/.test(y)) return '';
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
          return '<svg viewBox="0 0 24 24" class="pl-logo" fill="currentColor" style="color:' + esc(renk || '#fff') + '">' + ic(id) + '</svg>';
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

  /* ---------- LOGO STANDARDI (21.12.2026): logo kutuyu TAM doldurur ----------
     Eskiden yüklenen logo, hazır amblem gibi kutunun ortasında küçük bir simge boyunda (kutunun ~yarısı)
     çiziliyordu; yazılı logolar okunmuyordu. Artık yüklenen logo, profil resmi gibi kutunun tamamını kaplar;
     köşeler kutunun köşe yuvarlağını alır. Hazır amblemler değişmez. */
  function logoCss() {
    if (document.getElementById('partiLogoCizimCss')) return;
    var st = document.createElement('style'); st.id = 'partiLogoCizimCss';
    st.textContent = '.amb>svg.pl-logo,.kik>svg.pl-logo,.sh-kik>svg.pl-logo{width:100%!important;height:100%!important;display:block;border-radius:inherit;overflow:hidden}' +
      '.parti>span>svg.pl-logo{border-radius:4px;overflow:hidden}.parti>span:has(>svg.pl-logo){width:20px!important;height:20px!important}.parti>span:has(>svg.pl-logo)>svg.pl-logo{width:20px!important;height:20px!important}' +
      '.pl-kutu{display:block;flex:none;overflow:hidden;background-color:var(--panel2)}.pl-kutu>img,.pl-kutu>canvas{display:block;width:100%;height:100%;object-fit:contain}' +
      '.pl-sahne{position:relative;margin:10px auto 0;overflow:hidden;border-radius:14px;touch-action:none;cursor:grab;-webkit-user-select:none;user-select:none;background-color:var(--panel2)}' +
      '.pl-sahne:active{cursor:grabbing}.pl-sahne>canvas{position:absolute;left:0;top:0;transform-origin:0 0;max-width:none;pointer-events:none}' +
      '.pl-maske{position:absolute;inset:0;pointer-events:none;border-radius:28%;box-shadow:0 0 0 400px rgba(6,10,26,.62),inset 0 0 0 2px rgba(255,255,255,.9),inset 0 0 0 3px rgba(0,0,0,.35)}' +
      '.pl-daire{position:absolute;inset:0;pointer-events:none;border-radius:50%;border:1.5px dashed rgba(140,140,150,.95)}' +
      '.pl-yak{display:flex;align-items:center;gap:10px;margin:12px 0 0}.pl-yak button{flex:none;width:48px;height:48px;border-radius:14px;border:0;background:var(--panel2);color:var(--txt,#fff);font:inherit;font-size:26px;font-weight:700;line-height:1;cursor:pointer}' +
      '.pl-yak input{flex:1;min-width:0;height:48px;margin:0;accent-color:var(--ink2,#a895ff)}' +
      '.pl-hazir{display:flex;gap:8px;margin:10px 0 0}.pl-hazir .btn{margin:0;flex:1;min-width:0;min-height:48px;padding:8px 6px;white-space:normal;line-height:1.2}' +
      '.pl-ornek{display:flex;gap:8px;justify-content:center;align-items:flex-end;margin:14px 0 4px}.pl-ornek>div:first-child{flex:0 0 76px}.pl-ornek>div{flex:1 1 0;min-width:0;display:flex;flex-direction:column;align-items:center;gap:6px;font-size:14px;line-height:1.25;color:var(--mut);text-align:center}';
    (document.head || document.documentElement).appendChild(st);
  }
  logoCss();

  /* ---------- resim → çalışma tuvali ---------- */
  var CIKTI = 512, TUVAL_SINIR = 1600;
  function resimAc(kaynak) {
    return new Promise(function (res, rej) {
      var dosya = typeof kaynak !== 'string', url = dosya ? URL.createObjectURL(kaynak) : kaynak, img = new Image();
      if (!dosya) img.crossOrigin = 'anonymous';
      img.onload = function () { if (dosya) URL.revokeObjectURL(url); res(img); };
      img.onerror = function () { if (dosya) URL.revokeObjectURL(url); rej(new Error(dosya ? 'Bu dosya resim olarak açılamadı. PNG ya da JPEG seç.' : 'Logo açılamadı; internet bağlantını kontrol edip yeniden dene.')); };
      img.src = url;
    });
  }
  function tuvaleAl(img) {
    var en = img.naturalWidth || img.width, boy = img.naturalHeight || img.height;
    if (!en || !boy) throw new Error('Resim okunamadı.');
    if (Math.min(en, boy) < 64) throw new Error('Resim çok küçük; en az 64×64 piksel bir logo seç.');
    var o = Math.min(1, TUVAL_SINIR / Math.max(en, boy)), c = document.createElement('canvas');
    c.width = Math.max(1, Math.round(en * o)); c.height = Math.max(1, Math.round(boy * o));
    var x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; x.drawImage(img, 0, 0, c.width, c.height);
    return c;
  }
  /* Logonun asıl dolu kısmını bulur: şeffaf kenarları ya da tek renk (ör. beyaz) boşluğu saymaz.
     Dönen: { x, y, w, h (tuval pikseli), zemin: 'rgb(…)' | null, seffaf: bool } */
  function icerikKutusu(c) {
    var tam = { x: 0, y: 0, w: c.width, h: c.height, zemin: null, seffaf: false };
    try {
      var o = Math.min(1, 160 / Math.max(c.width, c.height)), w = Math.max(2, Math.round(c.width * o)), h = Math.max(2, Math.round(c.height * o));
      var k = document.createElement('canvas'); k.width = w; k.height = h;
      var kx = k.getContext('2d'); kx.drawImage(c, 0, 0, w, h);
      var d = kx.getImageData(0, 0, w, h).data, i, x, y;
      function px(x, y) { var j = (y * w + x) * 4; return [d[j], d[j + 1], d[j + 2], d[j + 3]]; }
      var kose = [px(0, 0), px(w - 1, 0), px(0, h - 1), px(w - 1, h - 1)];
      var seffafKose = kose.filter(function (p) { return p[3] < 24; }).length;
      var dolu;
      if (seffafKose >= 2) {
        tam.seffaf = true;
        dolu = function (j) { return d[j + 3] > 24; };
      } else {
        var z = [0, 0, 0];
        kose.forEach(function (p) { z[0] += p[0] / 4; z[1] += p[1] / 4; z[2] += p[2] / 4; });
        var fark = function (r, g, b) { return Math.max(Math.abs(r - z[0]), Math.abs(g - z[1]), Math.abs(b - z[2])); };
        var koseAyni = kose.every(function (p) { return p[3] > 240 && fark(p[0], p[1], p[2]) < 20; });
        if (!koseAyni) return tam;
        // kenar çizgisinin büyük kısmı zemin renginde olmalı (fotoğrafları eler)
        var ken = 0, kenTop = 0, p;
        for (x = 0; x < w; x++) { p = px(x, 0); kenTop++; if (fark(p[0], p[1], p[2]) < 26) ken++; p = px(x, h - 1); kenTop++; if (fark(p[0], p[1], p[2]) < 26) ken++; }
        for (y = 0; y < h; y++) { p = px(0, y); kenTop++; if (fark(p[0], p[1], p[2]) < 26) ken++; p = px(w - 1, y); kenTop++; if (fark(p[0], p[1], p[2]) < 26) ken++; }
        if (ken / kenTop < 0.92) return tam;
        tam.zemin = 'rgb(' + Math.round(z[0]) + ',' + Math.round(z[1]) + ',' + Math.round(z[2]) + ')';
        dolu = function (j) { return d[j + 3] > 24 && fark(d[j], d[j + 1], d[j + 2]) > 30; };
      }
      var x0 = w, y0 = h, x1 = -1, y1 = -1;
      for (y = 0; y < h; y++) for (x = 0; x < w; x++) { if (dolu((y * w + x) * 4)) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; } }
      if (x1 < x0 || y1 < y0) return tam;
      var bw = (x1 - x0 + 1) / o, bh = (y1 - y0 + 1) / o;
      if (bw < 24 || bh < 24) return tam;
      tam.x = x0 / o; tam.y = y0 / o; tam.w = Math.min(c.width - tam.x, bw); tam.h = Math.min(c.height - tam.y, bh);
      return tam;
    } catch (e) { return tam; }
  }
  /* Çok küçültürken bulanıklaşmasın/tırtıklanmasın diye yarı yarıya indirir. */
  function yariya(c, oran) {
    var kaynak = c, o = oran;
    while (o < 0.5 && Math.min(kaynak.width, kaynak.height) > 2) {
      var t = document.createElement('canvas'); t.width = Math.max(1, Math.round(kaynak.width / 2)); t.height = Math.max(1, Math.round(kaynak.height / 2));
      var tx = t.getContext('2d'); tx.imageSmoothingQuality = 'high'; tx.drawImage(kaynak, 0, 0, t.width, t.height);
      kaynak = t; o *= 2;
    }
    return kaynak;
  }

  var KURALLAR = '<ul class="kucuk" style="margin:6px 0 10px;padding-left:18px;line-height:1.5">' +
    '<li>Logo her yerde <b>kare kutunun tamamını</b> kaplar. Yüklerken çerçeveye sen yerleştirirsin; çerçevede ne görüyorsan oyunda o görünür.</li>' +
    '<li>Gerçek bir siyasi partinin logosu ya da ona benzeyen logo kabul edilmez.</li>' +
    '<li><b>Atatürk</b> resmi/silüeti/imzası, <b>Türk bayrağı</b>, devlet arması ve <b>eski Türk devletlerinin</b> bayrak ya da amblemleri kullanılamaz.</li>' +
    '<li><b>Dinî</b> semboller ve <b>ırk</b> ayrımı ya da üstünlüğü çağrıştıran semboller kullanılamaz.</li>' +
    '<li>Bölücü, yasa dışı, hakaret içeren, müstehcen semboller ve gerçek kişi fotoğrafları kabul edilmez.</li>' +
    '<li>Logo oyun yönetimi onaylayınca yayına girer; onaydan sonra 3 gün yeni logo gönderilemez.</li></ul>';

  /* Logo oyunda nasıl görünüyorsa öyle: kutuyu tam doldurur, köşeler yuvarlak. zemin: 'beyaz' → oy pusulası. */
  function onizle(src, renk, boy, zemin) {
    boy = boy || 96;
    return '<span class="pl-kutu" style="width:' + boy + 'px;height:' + boy + 'px;border-radius:' + Math.round(boy * 0.28) + 'px;margin:0 auto;' +
      (zemin === 'beyaz' ? 'background:#fff' : 'background-image:linear-gradient(' + esc(renk || '#888') + '22,' + esc(renk || '#888') + '22)') + '">' +
      '<img src="' + esc(src) + '" alt="Logo"></span>';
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
          if (d.logo_var) h += '<button class="btn altin" data-pl="ayarla">Şimdiki logoyu yeniden yerleştir</button>' +
            '<p class="kucuk" style="margin:6px 0 0">Logon küçük ya da kenarı boş görünüyorsa aynı logoyu çerçeveye yeniden yerleştirip gönderebilirsin; yeni dosya gerekmez.</p>';
          if (izin) h += '<button class="btn ' + (d.logo_var ? 'ikinci' : 'altin') + '" data-pl="sec">' + (d.logo_var ? 'Başka bir logo seç' : 'Logo seç ve yerleştir') + '</button>';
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
      if ((b = kutu.querySelector('[data-pl="ayarla"]'))) b.onclick = function () { kaynaktanAc(pid, d, adres(d.amblem) + '?kirp=1'); };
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
      kaynaktanAc(pid, d, f);
    };
    inp.click();
  }
  function kaynaktanAc(pid, d, kaynak) {
    modal('<div class="yukleniyor">Logo hazırlanıyor…</div>');
    resimAc(kaynak).then(function (img) {
      var c = tuvaleAl(img);
      if (typeof kaynak === 'string') { try { c.getContext('2d').getImageData(0, 0, 1, 1); } catch (e) { throw new Error('Şimdiki logo açılamadı; "Başka bir logo seç" ile dosyadan yükle.'); } }
      var kutu = icerikKutusu(c);
      kirpEkrani(pid, d, { tuval: c, kutu: kutu });
    }).catch(function (err) { modalKapat(); tst(hataYaz(err), true); });
  }

  /* ---------- 2b) kırp ve yerleştir (profil resmi ayarlar gibi) ----------
     K: çerçevenin ekrandaki kenarı (px). Görünüm: s = ölçek (ekran px / tuval px), tx,ty = resmin sol üst köşesi.
     Çerçevenin tamamı çıktıdır (512×512); köşe yuvarlağı ve kesik daire yalnız kılavuzdur. */
  function kirpEkrani(pid, d, R) {
    var c = R.tuval, b = R.kutu, W = c.width, H = c.height;
    var m = modal('<div class="yukleniyor">Logo hazırlanıyor…</div>');
    var kutu = m.querySelector('.modal'); if (!kutu) return;
    var bosluk = 36;
    try { var cs = getComputedStyle(kutu); bosluk = (parseFloat(cs.paddingLeft) || 0) + (parseFloat(cs.paddingRight) || 0); } catch (e) {}
    var K = Math.floor(Math.max(180, Math.min(300, (kutu.clientWidth || 320) - bosluk)));
    var sMin = 0.35 * K / Math.max(b.w, b.h), sMax = Math.max(sMin * 4, K / Math.max(40, Math.min(b.w, b.h) / 6));
    var V = R.gorunum || null, cizSira = 0;
    var renk = d.renk || '#888';
    kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Logoyu yerleştir</h3>' +
      '<p class="alt">Logoyu parmağınla <b>sürükle</b>, iki parmakla ya da alttaki çubukla <b>yakınlaştır</b>. Çerçevede ne görüyorsan oyunda o görünür.</p>' +
      '<div class="pl-sahne" id="plSahne" style="width:' + K + 'px;height:' + K + 'px" role="img" aria-label="Logo yerleştirme çerçevesi"><div class="pl-maske"></div><div class="pl-daire"></div></div>' +
      '<div class="pl-yak"><button type="button" id="plEksi" aria-label="Uzaklaştır">−</button>' +
      '<input type="range" id="plYak" min="0" max="1000" step="1" aria-label="Yakınlaştırma"><button type="button" id="plArti" aria-label="Yakınlaştır">+</button></div>' +
      '<div class="pl-hazir"><button type="button" class="btn ikinci" id="plSigdir">Tamamı görünsün</button><button type="button" class="btn ikinci" id="plDoldur">Çerçeveyi doldur</button></div>' +
      '<p class="kucuk" id="plUyari" style="color:var(--gold2);margin:8px 0 0;min-height:0"></p>' +
      '<div class="pl-ornek"><div><canvas class="pl-kutu" data-o="72" width="144" height="144" style="width:72px;height:72px;border-radius:20px"></canvas>Parti sayfası</div>' +
      '<div><canvas class="pl-kutu" data-o="40" width="120" height="120" style="width:40px;height:40px;border-radius:12px"></canvas>Listeler</div>' +
      '<div><canvas class="pl-kutu" data-o="40" data-z="beyaz" width="120" height="120" style="width:40px;height:40px;border-radius:12px;background:#fff"></canvas>Oy pusulası</div>' +
      '<div><canvas class="pl-kutu" data-o="40" width="120" height="120" style="width:40px;height:40px;border-radius:50%"></canvas>Sohbet</div></div>' +
      '<p class="kucuk" style="margin:6px 0 0">Kesik çizgili daire: sohbet gibi yuvarlak gösterilen yerlerde görünen kısım. Yazı ve simge dairenin içinde kalırsa her yerde tam görünür.</p>' +
      '<button class="btn altin" id="plDevam">Devam</button><button class="btn ikinci" id="plVazgec">Vazgeç</button>';
    var sahne = kutu.querySelector('#plSahne'), yak = kutu.querySelector('#plYak'), uyari = kutu.querySelector('#plUyari');
    sahne.insertBefore(c, sahne.firstChild);
    c.style.width = W + 'px'; c.style.height = H + 'px';
    if (b.zemin) sahne.style.backgroundColor = b.zemin;
    else sahne.style.backgroundImage = 'linear-gradient(' + renk + '22,' + renk + '22)';
    kutu.querySelectorAll('.pl-ornek canvas').forEach(function (o) { if (!o.getAttribute('data-z')) o.style.backgroundImage = 'linear-gradient(' + renk + '22,' + renk + '22)'; });

    function sinirla() {
      V.s = Math.max(sMin, Math.min(sMax, V.s));
      // içerik çerçeveden tamamen çıkmasın: en az dörtte biri çerçevede kalsın
      var x0 = V.tx + b.x * V.s, x1 = x0 + b.w * V.s, y0 = V.ty + b.y * V.s, y1 = y0 + b.h * V.s, pay = K * 0.25;
      if (x1 < pay) V.tx += pay - x1; if (x0 > K - pay) V.tx -= x0 - (K - pay);
      if (y1 < pay) V.ty += pay - y1; if (y0 > K - pay) V.ty -= y0 - (K - pay);
    }
    function ortala(s) { V = { s: s, tx: K / 2 - (b.x + b.w / 2) * s, ty: K / 2 - (b.y + b.h / 2) * s }; }
    function sigdir() { ortala(K / (Math.max(b.w, b.h) * 1.12)); }           // logonun tamamı, kenarda %6 nefes payı
    function doldur() { ortala(K / Math.min(b.w, b.h)); }                    // çerçeve dolsun, taşan kenar kesilir
    function yakla(s, fx, fy) {
      s = Math.max(sMin, Math.min(sMax, s));
      if (fx == null) { fx = K / 2; fy = K / 2; }
      V.tx = fx - (fx - V.tx) * s / V.s; V.ty = fy - (fy - V.ty) * s / V.s; V.s = s;
    }
    function ciktiCiz(hedef, k) {
      var x = hedef.getContext('2d'), f = k / K;
      x.clearRect(0, 0, k, k);
      if (b.zemin) { x.fillStyle = b.zemin; x.fillRect(0, 0, k, k); }
      var oran = V.s * f, kay = oran < 0.5 ? yariya(c, oran) : c, e2 = oran * (c.width / kay.width);
      x.imageSmoothingEnabled = true; x.imageSmoothingQuality = 'high';
      x.drawImage(kay, V.tx * f, V.ty * f, kay.width * e2, kay.height * e2);
    }
    function ciz() {
      sinirla();
      c.style.transform = 'translate(' + V.tx + 'px,' + V.ty + 'px) scale(' + V.s + ')';
      yak.value = String(Math.round(1000 * Math.log(V.s / sMin) / Math.log(sMax / sMin)));
      // çerçeveye düşen kaynak pikseli azsa logo bulanık çıkar
      var kaynakPx = K / V.s;
      uyari.textContent = kaynakPx < 150 ? 'Bu kadar yakınlaştırınca logo bulanık görünebilir; biraz uzaklaştır ya da daha büyük bir görsel seç.' : '';
      if (cizSira) return;
      cizSira = window.requestAnimationFrame(function () {
        cizSira = 0;
        if (!document.body.contains(sahne)) return;
        kutu.querySelectorAll('.pl-ornek canvas').forEach(function (o) { ciktiCiz(o, o.width); });
      });
    }
    if (!V) { if (b.zemin || b.seffaf) sigdir(); else doldur(); }
    ciz();

    /* dokunma: tek parmak sürükle, iki parmak yakınlaştır; fare tekerleği de çalışır */
    var P = {}, say = 0, onceki = null;
    function yer(ev) { var r = sahne.getBoundingClientRect(); return { x: ev.clientX - r.left, y: ev.clientY - r.top }; }
    function ozet() {
      var k = Object.keys(P); if (!k.length) return null;
      if (k.length === 1) return { x: P[k[0]].x, y: P[k[0]].y, u: 0 };
      var a = P[k[0]], z = P[k[1]];
      return { x: (a.x + z.x) / 2, y: (a.y + z.y) / 2, u: Math.hypot(a.x - z.x, a.y - z.y) };
    }
    sahne.addEventListener('pointerdown', function (ev) {
      if (say >= 2) return;
      try { sahne.setPointerCapture(ev.pointerId); } catch (e) {}
      P[ev.pointerId] = yer(ev); say = Object.keys(P).length; onceki = ozet(); ev.preventDefault();
    });
    sahne.addEventListener('pointermove', function (ev) {
      if (!P[ev.pointerId]) return;
      P[ev.pointerId] = yer(ev);
      var o = ozet(); if (!o || !onceki) { onceki = o; return; }
      V.tx += o.x - onceki.x; V.ty += o.y - onceki.y;
      if (o.u > 8 && onceki.u > 8) yakla(V.s * o.u / onceki.u, o.x, o.y);
      onceki = o; ciz(); ev.preventDefault();
    });
    function birak(ev) { if (!P[ev.pointerId]) return; delete P[ev.pointerId]; say = Object.keys(P).length; onceki = ozet(); }
    sahne.addEventListener('pointerup', birak); sahne.addEventListener('pointercancel', birak);
    sahne.addEventListener('wheel', function (ev) { var y = yer(ev); yakla(V.s * (ev.deltaY < 0 ? 1.08 : 1 / 1.08), y.x, y.y); ciz(); ev.preventDefault(); }, { passive: false });
    yak.addEventListener('input', function () { yakla(sMin * Math.pow(sMax / sMin, Number(yak.value) / 1000)); ciz(); });
    kutu.querySelector('#plArti').onclick = function () { yakla(V.s * 1.1); ciz(); };
    kutu.querySelector('#plEksi').onclick = function () { yakla(V.s / 1.1); ciz(); };
    kutu.querySelector('#plSigdir').onclick = function () { sigdir(); ciz(); };
    kutu.querySelector('#plDoldur').onclick = function () { doldur(); ciz(); };
    kutu.querySelector('#plVazgec').onclick = function () { modalKapat(); };
    kutu.querySelector('#plDevam').onclick = function () {
      var dug = this; dug.disabled = true; dug.textContent = 'Hazırlanıyor…';
      R.gorunum = V;
      var sinir = Number(d.bayt) || 1048576, olcu = [CIKTI, 384, 256];
      (function dene(i) {
        var t = document.createElement('canvas'); t.width = olcu[i]; t.height = olcu[i]; ciktiCiz(t, olcu[i]);
        return new Promise(function (r) { t.toBlob(r, 'image/png'); }).then(function (bl) {
          if (!bl) throw new Error('Resim hazırlanamadı.');
          if (bl.size <= sinir) return { blob: bl, url: t.toDataURL('image/png') };
          if (i + 1 < olcu.length) return dene(i + 1);
          throw new Error('Logo çok karmaşık/büyük; daha sade bir görsel seç.');
        });
      })(0).then(function (r) { gonderEkrani(pid, d, r, R); }, function (err) { dug.disabled = false; dug.textContent = 'Devam'; tst(hataYaz(err), true); });
    };
  }

  /* ---------- 2d) dernek ve şirket logosu (31.12.2026, öneri 28). Sunucu: sql/zz_20261231_oneri_paketi_3.sql (kurum_logo_*) ----------
     Onaylanan logolar tek listede gelir (kurum_logolari); listelerde baş harflerin yerine geçer. */
  var KL = {}, klSon = 0, KK = '<ul class="kucuk" style="margin:6px 0 10px;padding-left:18px;line-height:1.5"><li>Her logo moderatör onayından geçer.</li><li>Gerçek marka ya da dernek logosu, gerçek kişi fotoğrafı, bayrak ve dinî simge kabul edilmez.</li><li>Logo ayda bir değiştirilebilir.</li><li>Kare resim en güzel durur.</li></ul>';
  function kurumlariGetir(z) {
    if (!z && Date.now() - klSon < 540000 || typeof API === 'undefined' || !API || !API.rpc) return; klSon = Date.now();
    rpc('kurum_logolari').then(function (j) { KL = j || {}; try { document.querySelectorAll('[data-kl]').forEach(function (x) { var a = x.getAttribute('data-kl').split(':'), h = window.kurumLogo(a[0], a[1]); if (h && !x.querySelector('img')) x.innerHTML = h; }); } catch (e) {} }, function () {});
  }
  setTimeout(kurumlariGetir, 5000); setInterval(function () { if (!document.hidden) kurumlariGetir(); }, 600000);
  window.kurumLogo = function (tur, id) { var y = KL[tur] && KL[tur][id], u = y && adres(y); return u ? '<img src="' + esc(u) + '" alt="" loading="lazy" style="display:block;width:100%;height:100%;object-fit:cover;border-radius:inherit">' : ''; };
  window.kurumLogoTazele = function () { kurumlariGetir(1); };
  window.kurumLogoModal = function (tur, id) {
    var m = modal('<div class="yukleniyor">Yükleniyor…</div>'), dn = tur === 'dernek';
    Promise.all([rpc('kurum_logo_durum', { p_tur: tur, p_id: Number(id) }), fotoIzin()]).then(function (r) {
      var d = r[0] || {}, kutu = m.querySelector('.modal'); if (!kutu) return; d.kurum = { tur: tur, id: Number(id) }; d.renk = dn ? '#df7f45' : '#5a6fd0'; d.kisa = d.ad;
      var h = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">' + (dn ? 'Dernek' : 'Şirket') + ' logosu</h3><p class="alt">' + (dn ? 'Derneğinin' : 'Şirketinin') + ' logosu listede ve sayfasında görünür. Logosu olmayanda baş harfleri kalır.</p>';
      if (d.yol) h += '<div class="kart" style="text-align:center;margin:8px 0">' + onizle(adres(d.yol), d.renk, 88) + '<div class="kucuk" style="margin-top:8px">Şimdiki logo</div></div>';
      if (d.bekleyen) h += '<div class="kart" style="margin:8px 0;text-align:center">' + onizle(adres(d.bekleyen.yol), d.renk, 88) + '<p class="kucuk" style="margin-top:8px">İncelemede. Karar verilince bildirim alırsın.</p><button class="btn ikinci" data-kl="geri">Başvuruyu geri çek</button></div>';
      if (d.son && d.son.durum === 'ret' && !d.bekleyen) h += '<div class="kart" style="margin:8px 0;border-color:#e5574f66"><b style="color:#ff8d86">Son logo kabul edilmedi</b><p class="kucuk" style="overflow-wrap:anywhere">' + esc(d.son.neden || '') + '</p></div>';
      h += KK;
      if (d.gonderebilir) h += r[1] ? '<button class="btn altin" data-kl="sec">Resim seç</button>' : '<p class="kucuk">iPhone uygulamasında logo yükleme 1.0.28 sürümüyle açıldı. Uygulamayı App Store\'dan güncelleyince buradan yükleyebilirsin.</p>';
      else if (d.engel && !d.bekleyen) h += '<p class="kucuk" style="color:var(--gold2)">' + esc(d.engel) + '</p>';
      if (d.yol && d.yetki) h += '<button class="btn ikinci" data-kl="kaldir">Logoyu kaldır</button>';
      kutu.innerHTML = h + '<button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
      var b = kutu.querySelector('[data-kl="sec"]'); if (b) b.onclick = function () { dosyaSec(id, d); };
      ['geri', 'kaldir'].forEach(function (k) { var x = kutu.querySelector('[data-kl="' + k + '"]'); if (x) x.onclick = function () { x.disabled = true; rpc('kurum_logo_geri', { p_tur: tur, p_id: Number(id), p_kaldir: k === 'kaldir' }).then(function () { kurumlariGetir(1); window.kurumLogoModal(tur, id); }, function (e) { tst(hataYaz(e), true); window.kurumLogoModal(tur, id); }); }; });
    }, function (e) { modalKapat(); tst(hataYaz(e), true); });
  };

  /* ---------- 2c) son bakış ve onaya gönder ---------- */
  function gonderEkrani(pid, d, r, R) {
    var m = modal('<div class="yukleniyor">Logo hazırlanıyor…</div>');
    var kutu = m.querySelector('.modal'); if (!kutu) return;
    kutu.innerHTML = '<div class="tutamak"></div><h3 style="font-size:19px;font-weight:800">Logoyu gönder</h3>' +
      '<p class="alt">Logon oyunda böyle görünecek:</p>' +
      '<div style="display:flex;gap:16px;justify-content:center;align-items:flex-end;margin:10px 0 6px;flex-wrap:wrap">' + onizle(r.url, d.renk, 96) + onizle(r.url, d.renk, 44) + onizle(r.url, d.renk, 44, 'beyaz') +
      '<span class="parti" style="display:inline-flex;align-items:center;gap:6px"><img src="' + r.url + '" alt="" style="width:17px;height:17px;object-fit:contain;border-radius:4px">' + esc(d.kisa || '') + '</span></div>' +
      (d.kurum ? KK : KURALLAR) +
      '<button class="btn altin" id="plGonder">Onaya gönder</button><button class="btn ikinci" id="plGeri">Yeniden yerleştir</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>';
    kutu.querySelector('#plGeri').onclick = function () { kirpEkrani(pid, d, R); };
    var gb = kutu.querySelector('#plGonder');
    gb.onclick = function () {
      gb.disabled = true; gb.textContent = 'Yükleniyor…';
      var k;
      rpc(d.kurum ? 'kurum_logo_hazirla' : 'parti_logo_hazirla', d.kurum ? { p_tur: d.kurum.tur, p_id: d.kurum.id } : {}).then(function (x) {
        k = x;
        var sb = API.realtimeClient;
        if (!sb || !sb.storage) throw new Error('Logo yükleme bu sürümde kullanılamıyor.');
        return sb.storage.from(k.kova || KOVA).upload(k.yol, r.blob, { contentType: 'image/png', upsert: false, cacheControl: '31536000' });
      }).then(function (u) {
        if (u && u.error) throw new Error('Logo yüklenemedi: ' + (u.error.message || 'bilinmeyen hata'));
        return rpc(d.kurum ? 'kurum_logo_gonder' : 'parti_logo_gonder', { p_id: Number(k.id) });
      }).then(function () {
        modalKapat(); tst('Logon oyun yönetiminin onayına gönderildi. Karar verilince bildirim alacaksın.');
      }, function (err) { gb.disabled = false; gb.textContent = 'Yeniden dene'; tst(hataYaz(err), true); });
    };
  }

  /* ---------- 3) moderatör ekranı ---------- */
  var MD = { sekme: 'bekleyen' };
  var RET = ['Atatürk resmi/silüeti/imzası içeriyor; parti logosunda kullanılamaz.', 'Türk bayrağı ya da devlet arması içeriyor; parti logosunda kullanılamaz.',
    'Eski Türk devletlerine ait bayrak/amblem içeriyor; parti logosunda kullanılamaz.', 'Dinî sembol ya da ırk ayrımı/üstünlüğü çağrıştıran sembol içeriyor.',
    'Gerçek bir siyasi partinin logosuna benziyor.', 'Bölücü ya da yasa dışı sembol içeriyor.', 'Hakaret, müstehcen ya da uygunsuz içerik.',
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
        ' · Koyu ve açık zeminde: <span class="pl-kutu" style="width:40px;height:40px;border-radius:12px;background:#111"><img src="' + esc(adres(x.yol)) + '" alt=""></span>' +
        '<span class="pl-kutu" style="width:40px;height:40px;border-radius:12px;background:#f4f4f4"><img src="' + esc(adres(x.yol)) + '" alt=""></span>' +
        '<span class="pl-kutu" style="width:40px;height:40px;border-radius:50%;background:#111"><img src="' + esc(adres(x.yol)) + '" alt=""></span>' +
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
      '<label for="plNeden" style="display:block;font-size:15px;font-weight:700;margin:10px 0 6px">Gerekçe (gönderene iletilir)</label>' +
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
    if (MD.sekme === 'kurum') return modKurum();
    rpc('mod_parti_logo_liste', { p_tur: MD.sekme }).then(function (d) {
      var l = d.liste || [];
      var sek = [['bekleyen', 'Bekleyen' + (d.bekleyen_sayi ? ' (' + d.bekleyen_sayi + ')' : '')], ['aktif', 'Kullanılanlar'], ['gecmis', 'Geçmiş'], ['kurum', 'Dernek ve şirket']];
      var govde = '<div class="pl-sekme" id="plSek">' + sek.map(function (s) { return '<button class="' + (MD.sekme === s[0] ? 'on' : '') + '" data-s="' + s[0] + '">' + s[1] + '</button>'; }).join('') + '</div>' +
        (MD.sekme === 'bekleyen' ? '<p class="alt" style="margin:0 2px 10px">Genel başkanların gönderdiği logolar. Onaylanan logo partinin amblemi yerine oyunun her yerinde görünür. Atatürk resmi/silüeti, Türk bayrağı, devlet arması, eski Türk devletlerinin bayrak ve amblemleri, dinî semboller ve ırk çağrışımlı semboller; gerçek parti logosu, bölücü/yasa dışı sembol, hakaret, müstehcenlik ve gerçek kişi fotoğrafı reddedilir. Ret gerekçesi genel başkana gider.</p>' : '') +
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
  var MK = 'bekleyen';
  function modKurum() {
    rpc('mod_kurum_logo_liste', { p_tur: MK }).then(function (d) {
      var l = d.liste || [], sek = [['bekleyen', 'Bekleyen' + (d.bekleyen_sayi ? ' (' + d.bekleyen_sayi + ')' : '')], ['aktif', 'Kullanılanlar'], ['gecmis', 'Geçmiş']];
      iskelet('Dernek ve şirket logoları', '<div class="pl-sekme" id="plSek"><button data-s="parti">Partiler</button>' + sek.map(function (s) { return '<button class="' + (MK === s[0] ? 'on' : '') + '" data-s="' + s[0] + '">' + s[1] + '</button>'; }).join('') + '</div>' + (MK === 'bekleyen' ? '<p class="alt" style="margin:0 2px 10px">Gerçek marka ya da dernek logosu, gerçek kişi fotoğrafı, bayrak, devlet arması ve dinî simge reddedilir. Gerekçe gönderene gider.</p>' : '') +
        (l.length ? l.map(function (x) { return '<div class="kart" style="margin:0 0 10px"><div style="display:flex;gap:14px;align-items:center">' + onizle(adres(x.yol), '#888', 84).replace('margin:0 auto', 'margin:0;flex:none') + '<div style="flex:1;min-width:0"><b style="font-size:17px;overflow-wrap:anywhere">' + esc(x.ad || '') + '</b><div class="kucuk">' + (x.tur === 'dernek' ? 'Dernek' : 'Şirket') + ' · gönderen ' + esc(x.gonderen || '') + '</div><div class="kucuk">' + esc(zaman(x.zaman)) + (MK === 'bekleyen' ? '' : ' · ' + esc(DURUM[x.durum] || x.durum)) + '</div>' + (x.neden ? '<div class="kucuk" style="overflow-wrap:anywhere">' + esc(x.neden) + '</div>' : '') + '</div></div>' +
          (MK === 'bekleyen' ? '<div style="display:flex;gap:8px;margin-top:10px"><button class="btn altin" style="flex:1;margin:0" data-k="kabul" data-id="' + Number(x.id) + '">Onayla</button><button class="btn ikinci" style="flex:1;margin:0" data-k="ret" data-id="' + Number(x.id) + '">Reddet</button></div>' : MK === 'aktif' ? '<button class="btn ikinci" style="margin-top:8px" data-k="kaldir" data-id="' + Number(x.id) + '">Logoyu kaldır</button>' : '') + '</div>'; }).join('') : '<div class="kart">' + (MK === 'bekleyen' ? 'Onay bekleyen logo yok.' : 'Kayıt yok.') + '</div>'), { geri: true });
      var kok = document.getElementById('icerik') || document;
      kok.querySelectorAll('#plSek [data-s]').forEach(function (b) { b.onclick = function () { var k = b.getAttribute('data-s'); if (k === 'parti') MD.sekme = 'bekleyen'; else MK = k; modPartiLogoEkrani(); }; });
      kok.querySelectorAll('[data-k]').forEach(function (b) { b.onclick = function () {
        var k = b.getAttribute('data-k'), git = function (n, dug) { dug.disabled = true; rpc('mod_kurum_logo_karar', { p_id: Number(b.getAttribute('data-id')), p_karar: k, p_neden: n }).then(function () { if (n) modalKapat(); tst(k === 'kabul' ? 'Logo onaylandı.' : k === 'ret' ? 'Logo reddedildi.' : 'Logo kaldırıldı.'); kurumlariGetir(1); modPartiLogoEkrani(); }, function (e) { dug.disabled = false; tst(hataYaz(e), true); }); };
        if (k === 'kabul') git(null, b); else gerekceSor(k === 'ret' ? 'Logoyu reddet' : 'Logoyu kaldır', 'Gönderen bu gerekçeyi görür.', git);
      }; });
    }, function (err) { iskelet('Dernek ve şirket logoları', '<div class="kart">' + esc(hataYaz(err)) + '</div>', { geri: true }); });
  }
  window.modPartiLogoEkrani = modPartiLogoEkrani;
})();
