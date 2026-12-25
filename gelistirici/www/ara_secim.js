/* =====================================================================
   ARA SEÇİM — boş milletvekillikleri için başvuru, genel başkan sıralaması, listeler (02.12.2026)
   İstek (Ercan): "Başvuran milletvekili olmayan oyunculara hangi ilde kaç vekilliğin boş olduğu gösterilsin,
   içinden seçsinler, başvuru yapsınlar; bunlar genel başkanın önüne düşsün; adaylık süresi bitince sıralamayı
   genel başkanlar yapsın; bağımsızlar da istediği ilden aday olabilsin. Kendi ilinde vekil sayısı tam olan,
   tam olmayan bir ilden aday olabilsin."
   Ne yapar:
     - Gündem'in üstünde "Ara Seçim" kartı (süren bir ara seçim varsa).
     - araSecimEkrani(): takvim, boş sandalyeli iller (il seçerek başvuru), başvurum / geri çekme,
       genel başkan için il il sıralama masası, kesinleşen aday listeleri, kurallar.
   Oy verme ayrı ekran DEĞİL: sandık açılınca mevcut "Genel Seçim" oy pusulası kullanılır (sunucu ara seçimi
   istemciye 'mv' olarak sunar). Sunucu: sql/zz_20261202_ara_mv_secim.sql (public.ara_mv_*).
   Yetki ve bütün kurallar sunucuda denetlenir. sandik.js'ten SONRA yüklenir (sandikGundemHtml'i sarar).
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_ARA_SECIM_V1) return;
  window.SO_ARA_SECIM_V1 = true;

  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hataYaz = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var simdiMs = function () { try { return typeof simdi === 'function' ? simdi() : Date.now(); } catch (_) { return Date.now(); } };
  var zaman = function (t) { try { return typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var saat = function (t) { try { return typeof saatYaz === 'function' ? saatYaz(t) : new Date(t).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var para = function (n) { try { return Number(n || 0).toLocaleString('tr-TR') + ' ₺'; } catch (_) { return n + ' ₺'; } };
  var bildir = function (m, hata) { try { if (typeof toast === 'function') toast(m, !!hata); } catch (_) {} };
  var ac = function (fn) { if (typeof ekranAc === 'function') ekranAc(fn); else fn(); };
  var rpc = function (ad, arg) { return API.rpc(ad, arg || {}); };

  var S = { d: null, at: 0, istek: null, sira: {}, on: [], tk: { il: 0, ara: '', no: 0 } };

  var ASAMA = {
    yakinda: ['Başvurular yakında', 'altin'], basvuru: ['Başvuru açık', 'altin'], onsecim: ['Parti ön seçimleri', 'altin'], sira: ['Genel başkanlar sıralıyor', ''],
    kesin: ['Listeler kesinleşti', 'yesil'], oy: ['Sandık açık', 'kirmizi'], sayim: ['Sayım sürüyor', ''], bitti: ['Sonuçlandı', '']
  };

  function css() {
    if (document.getElementById('as-css')) return;
    var s = document.createElement('style'); s.id = 'as-css';
    s.textContent = [
      '.as-giris{display:flex;align-items:center;gap:12px;width:100%;min-width:0;box-sizing:border-box;min-height:64px;margin:6px 0 10px;padding:12px 14px;border-radius:18px;border:1px solid rgba(255,206,92,.45);background:linear-gradient(135deg,#3a2a12 0%,#2a1f4d 100%);color:var(--txt,#eef1f8);font:inherit;text-align:left;cursor:pointer}',
      '.as-giris b{display:block;font-size:17px;font-weight:850;line-height:1.2}.as-giris small{display:block;font-size:13.5px;line-height:1.4;opacity:.92;margin-top:3px;overflow-wrap:anywhere}',
      '.as-giris .as-ok{flex:none;font-size:24px;opacity:.7;margin-left:auto}',
      '.as-ust{border-radius:18px;padding:16px;margin-bottom:12px;background:linear-gradient(135deg,#3a2a12 0%,#2a1f4d 70%,#1d2a5c 100%);border:1px solid rgba(255,206,92,.35)}',
      '.as-ust h2{margin:0 0 4px;font-size:22px}.as-ust p{margin:6px 0 0;font-size:14.5px;line-height:1.5}',
      '.as-takvim{margin-top:12px;display:grid;gap:6px}',
      '.as-takvim div{display:flex;flex-wrap:wrap;justify-content:space-between;gap:2px 10px;font-size:14.5px;line-height:1.4;padding:8px 10px;border-radius:10px;background:rgba(255,255,255,.06);min-width:0}',
      '.as-takvim div.simdi{background:rgba(255,206,92,.18);font-weight:800}',
      '.as-takvim span{min-width:0;overflow-wrap:anywhere}.as-takvim span:last-child{text-align:right;margin-left:auto}',
      '.as-il{display:flex;align-items:center;gap:10px;padding:12px 0;border-bottom:1px solid var(--line,rgba(164,184,255,.14))}',
      '.as-il:last-child{border-bottom:0}.as-il .o{flex:1;min-width:0}.as-il b{font-size:16.5px}',
      '.as-il .k{font-size:14px;line-height:1.45;opacity:.9;overflow-wrap:anywhere}',
      '.as-il button{flex:none;min-height:46px;padding:0 16px;border-radius:12px;border:0;background:var(--gold,#ffce5c);color:#1a1405;font:inherit;font-weight:850;font-size:15px;cursor:pointer}',
      '.as-il button[disabled]{opacity:.45}',
      '.as-koltuk{flex:none;min-width:44px;height:44px;border-radius:12px;display:flex;align-items:center;justify-content:center;background:rgba(255,206,92,.16);color:var(--gold2,#ffce5c);font-weight:850;font-size:18px}',
      '.as-not{font-size:14.5px;line-height:1.5;padding:12px;border-radius:12px;background:rgba(255,255,255,.06);margin-top:10px}',
      '.as-not.uyari{background:rgba(240,69,75,.14)}.as-not.iyi{background:rgba(72,199,142,.14)}',
      '.as-sira{border:1px solid var(--line,rgba(164,184,255,.16));border-radius:14px;padding:12px;margin-top:12px}',
      '.as-sira h3{margin:0;font-size:17px}.as-sira .alt{font-size:14px}',
      '.as-aday{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 0;border-bottom:1px dashed var(--line,rgba(164,184,255,.14))}','.as-aday .dug{flex-basis:100%;display:flex;gap:8px;justify-content:flex-end}',
      '.as-aday:last-of-type{border-bottom:0}.as-aday .no{flex:none;width:30px;height:30px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:rgba(255,255,255,.1);font-weight:850;font-size:14px}',
      '.as-aday.disari{opacity:.55}.as-aday.disari .no{background:transparent;border:1px dashed currentColor}',
      '.as-aday .o{flex:1;min-width:0}.as-aday .o b{font-size:15.5px;overflow-wrap:anywhere}.as-aday .o div{font-size:13.5px;opacity:.85}',
      '.as-aday button{flex:none;width:44px;height:44px;border-radius:11px;border:1px solid var(--line2,rgba(164,184,255,.22));background:transparent;color:inherit;font-size:18px;font-weight:800;cursor:pointer}',
      '.as-aday button.cik{width:auto;padding:0 10px;font-size:13.5px}',
      '.as-aday button[disabled]{opacity:.3}',
      '.as-tk label{display:block;font-size:15px;font-weight:700;margin:12px 0 6px}',
      '.as-tk select,.as-tk input{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:48px;padding:0 12px;border-radius:12px;border:1px solid var(--line2,rgba(164,184,255,.22));background:#141a33;color:#eef1f8;color-scheme:dark;font:inherit;font-size:16px}',
      '.as-tk option{background:#141a33;color:#eef1f8}.as-tk .as-aday button.cik{min-height:46px;padding:0 14px}',
      '.as-liste-parti{margin-top:8px;font-size:14.5px;line-height:1.5}'
    ].join('');
    document.head.appendChild(s);
  }

  /* ---------- veri ---------- */
  function yukle(zorla) {
    if (!zorla && S.d && Date.now() - S.at < 45000) return Promise.resolve(S.d);
    if (S.istek) return S.istek;
    S.istek = rpc('ara_mv_durum').then(function (d) { S.d = d || { var: false }; S.at = Date.now(); S.istek = null; girisTazele(); return S.d; })
      .catch(function (err) { S.istek = null; S.at = Date.now(); if (!S.d) S.d = { var: false, hata: hataYaz(err) }; return S.d; });
    return S.istek;
  }

  /* ---------- Gündem kartı ---------- */
  function onAcik(d) { var o = d.onsecim; return !!(o && o.yontem === 'onsecim' && o.acik && !o.engel && !o.oyum); }
  // Sıradaki ara seçim (önceki bitince sunucu kendiliğinden açar)
  function planGiris(pl) {
    return '<button type="button" class="as-giris" onclick="araSecimAc()"><div style="flex:1;min-width:0"><b>Yeni Milletvekili Ara Seçimi</b><small>Başvurular ' + esc(zaman(pl.basvuru_bas)) + ' · Oylama ' + esc(zaman(pl.oy_bas)) + '</small></div><span class="as-ok">›</span></button>';
  }
  function planHtml(pl) {
    if (!pl) return '';
    return '<section class="as-ust"><h2>Sıradaki ara seçim</h2><p>Boş kalan milletvekillikleri için yeniden seçim yapılacak. Milletvekili olmayan herkes aday olabilir.</p>' +
      takvimHtml(Object.assign({ asama: '' }, pl)) + '</section>';
  }
  function girisIc() {
    var d = S.d;
    if (!d) return '';
    if (d.plan) return planGiris(d.plan);
    if (!d.var) return '';
    var gt = (d.ben && d.ben.teklifler) || [];
    if (gt.length) return '<button type="button" class="as-giris" onclick="araSecimAc()"><div style="flex:1;min-width:0"><b>Sana milletvekili adaylığı teklif edildi</b><small>' + esc(gt[0].il_ad) + ' · ' + esc(gt[0].parti.kisa) + ' · dokun, kabul et ya da reddet · son ' + esc(zaman(gt[0].son_tarih)) + '</small></div><span class="as-ok">›</span></button>';
    var s = d.secim, a = ASAMA[s.asama] || ['', ''], alt = '';
    if (s.asama === 'yakinda') alt = d.toplam_bos + ' boş sandalye · başvuru ' + zaman(s.basvuru_bas) + '’de açılıyor';
    else if (s.asama === 'basvuru') alt = d.toplam_bos + ' boş sandalye · il seç, başvur · son ' + zaman(s.basvuru_bit);
    else if (s.asama === 'onsecim') alt = onAcik(d) ? 'Partinin aday sırası için oy ver · son ' + zaman(s.onsecim_bit)
      : simdiMs() < new Date(s.onsecim_bas).getTime() ? 'Üyelerin oylaması ' + zaman(s.onsecim_bas) + '’de başlıyor' : 'Ön seçim sonucu ' + zaman(s.onsecim_sonuc) + '’de';
    else if (s.asama === 'sira') alt = (d.gb ? 'Partinin aday sıralamasını yap · son ' : 'Genel başkanlar sıralama yapıyor · son ') + zaman(s.sira_bit);
    else if (s.asama === 'kesin') alt = 'Aday listeleri belli · sandık ' + zaman(s.oy_bas) + '’de açılıyor';
    else if (s.asama === 'oy') alt = d.ben && d.ben.oy_il ? 'İlinde sandık açık · ' + saat(s.oy_bit) + '’e kadar oyunu kullan' : 'Sandıklar ' + saat(s.oy_bit) + '’e kadar açık';
    else if (s.asama === 'sayim') alt = 'Sonuçlar ' + saat(s.sonuc_at) + '’de';
    else alt = 'Sonuçları ve seçilenleri gör';
    return '<button type="button" class="as-giris" onclick="araSecimAc()"><div style="flex:1;min-width:0"><b>Milletvekili Ara Seçimi</b><small>' + esc(a[0]) + ' · ' + esc(alt) + '</small></div><span class="as-ok">›</span></button>';
  }
  function girisTazele() { var y = document.getElementById('as-giris-yer'); if (y) y.innerHTML = girisIc(); }
  function girisHtml() { css(); yukle(false); return '<div id="as-giris-yer">' + girisIc() + '</div>'; }

  var eskiSandik = window.sandikGundemHtml;
  window.sandikGundemHtml = function () {
    var kart = ''; try { kart = girisHtml(); } catch (_) {}
    var gerisi = ''; try { gerisi = typeof eskiSandik === 'function' ? (eskiSandik() || '') : ''; } catch (_) {}
    return kart + gerisi;
  };

  /* ---------- ekran ---------- */
  function takvimHtml(s) {
    var satir = function (ad, deger, kod) { return '<div' + (kod.indexOf(s.asama) >= 0 ? ' class="simdi"' : '') + '><span>' + ad + '</span><span>' + esc(deger) + '</span></div>'; };
    return '<div class="as-takvim">' +
      satir('Başvuru (il seçerek)', zaman(s.basvuru_bas) + ' – ' + saat(s.basvuru_bit), ['yakinda', 'basvuru']) +
      (s.onsecim_bas ? satir('Parti ön seçimi (üyeler oy verir)', zaman(s.onsecim_bas) + ' – ' + saat(s.onsecim_bit), ['onsecim']) +
        satir('Ön seçim sonucu', zaman(s.onsecim_sonuc), []) + satir('Genel başkanların son sıralaması', zaman(s.sira_bit) + '’ya kadar', ['sira'])
        : satir('Genel başkanların sıralaması', zaman(s.basvuru_bit) + ' – ' + zaman(s.sira_bit), ['sira'])) +
      satir('Oylama', zaman(s.oy_bas) + ' – ' + saat(s.oy_bit), ['kesin', 'oy']) +
      satir('Sonuç', zaman(s.sonuc_at), ['sayim']) +
      satir('Göreve başlama', zaman(s.goreve_bas), ['bitti']) + '</div>';
  }

  function benHtml(d) {
    var s = d.secim, b = d.ben || {}, bv = b.basvuru, h = '', onlu = !!(d.onsecim && d.onsecim.yontem === 'onsecim');
    if (bv && bv.durum === 'aktif') {
      var kim = bv.parti ? esc(bv.parti.kisa) + ' aday adayı' : 'Bağımsız aday';
      h += '<div class="as-not iyi"><b>Başvurun alındı: ' + esc(bv.il_ad) + ' · ' + kim + '</b><br>' +
        (bv.listede ? (bv.liste_sira ? 'Listede ' + bv.liste_sira + '. sıradasın.' : 'Adaylığın kesinleşti.')
          : bv.on_disi ? 'Teklifi ön seçim başladıktan sonra kabul ettin; ön seçim sırasının altına eklenirsin. Genel Başkan sırayı ' + esc(zaman(s.sira_bit)) + '’ya kadar değiştirebilir.'
          : bv.parti && onlu ? (d.onsecim.sonuclar ? 'Ön seçim sonuçlandı' + (bv.sira ? '; listede ' + bv.sira + '. sıradasın.' : '.') + ' Listeler ' + esc(zaman(s.sira_bit)) + '’de kesinleşir.'
              : 'Sıralamayı parti üyeleri ön seçimde belirleyecek (' + esc(zaman(s.onsecim_bas)) + ' – ' + esc(saat(s.onsecim_bit)) + ').')
          : bv.parti ? (s.asama === 'basvuru' ? 'Başvurular kapanınca sıralamayı Genel Başkan yapacak.' : 'Sıralamayı Genel Başkan yapıyor; listeler ' + zaman(s.sira_bit) + '’de kesinleşir.')
          : 'Adaylığın ' + zaman(s.sira_bit) + '’de kesinleşir.') + '</div>';
      if (!s.kesin && (s.asama === 'basvuru' || s.asama === 'onsecim' || s.asama === 'sira'))
        h += '<button type="button" class="btn ikinci" onclick="araSecimGeriCek()">Başvuruyu geri çek</button>';
    } else if (bv && bv.durum === 'dustu') {
      h += '<div class="as-not uyari"><b>Adaylığın düştü.</b> ' + esc(bv.neden || '') + '</div>';
    } else if (b.vekil) {
      h += '<div class="as-not">Milletvekilisin; ara seçimde aday olamazsın.' + (s.asama === 'sira' || s.asama === 'basvuru' || s.asama === 'yakinda' ? '' : '') + '</div>';
    } else if (b.engel && (s.asama === 'basvuru' || s.asama === 'yakinda')) {
      h += '<div class="as-not uyari"><b>Şu an aday olamazsın.</b> ' + esc(b.engel) + '</div>';
    } else if (s.asama === 'basvuru') {
      h += '<div class="as-not">Aşağıdaki listeden boş sandalyesi olan bir il seçip başvurabilirsin. Oturduğun il önemli değil. ' +
        (b.parti ? 'Başvurun <b>' + esc(b.parti.kisa) + '</b> ' + (onlu ? 'ön seçimine girer; sırayı parti üyeleri oylar.' : 'Genel Başkanının önüne düşer.') : 'Partin olmadığı için <b>bağımsız aday</b> olursun.') + '</div>';
    } else if (s.asama === 'yakinda') {
      h += '<div class="as-not">Başvurular ' + esc(zaman(s.basvuru_bas)) + '’de açılacak. Milletvekili olmayan herkes, oturduğu ile bakılmaksızın boş sandalyesi olan bir ilden aday olabilir.</div>';
    }
    if (s.asama === 'oy' || s.asama === 'kesin') {
      h += b.oy_il
        ? '<div class="as-not iyi">İlinde ara seçim var. ' + (s.asama === 'oy' ? 'Oyunu Gündem’deki <b>Genel Seçim</b> kartından ya da Sandık’tan kullanabilirsin.' : 'Sandık ' + esc(zaman(s.oy_bas)) + '’de açılınca Gündem’de oy kartı çıkacak.') + '</div>'
        : '<div class="as-not">Oturduğun ilde boş sandalye yok; bu ara seçimde oy kullanmıyorsun.</div>';
    }
    return h ? '<div class="kart"><h2>Senin durumun</h2>' + h + '</div>' : '';
  }

  function illerHtml(d) {
    var s = d.secim, b = d.ben || {}, bv = b.basvuru;
    var basvurabilir = s.asama === 'basvuru' && !b.vekil && !b.engel && !(bv && bv.durum === 'aktif');
    var l = (d.iller || []).map(function (i) {
      return '<div class="as-il"><div class="as-koltuk">' + Number(i.bos) + '</div><div class="o"><b>' + esc(i.ad) + '</b>' +
        '<div class="k">' + Number(i.bos) + ' boş sandalye · ' + Number(i.basvuru) + (s.kesin ? ' aday' : ' başvuru') +
        (s.asama === 'basvuru' && !b.vekil ? ' · başvuru ' + (Number(i.ucret) > 0 ? para(i.ucret) : 'ücretsiz') : '') + '</div></div>' +
        (basvurabilir ? '<button type="button" onclick="araSecimBasvur(' + Number(i.il_id) + ')">Başvur</button>' : '') + '</div>';
    }).join('');
    return '<div class="kart"><h2>Boş sandalyeler</h2><div class="alt">' + (d.iller || []).length + ' ilde toplam ' + Number(d.toplam_bos) + ' sandalye</div>' +
      (l || '<div class="bos">Boş sandalye yok.</div>') + '</div>';
  }

  /* ---------- adaylık teklifi (25.12.2026) ---------- */
  function gelenTeklifHtml(d) {
    var l = (d.ben && d.ben.teklifler) || [];
    if (!l.length) return '';
    return '<div class="kart as-tk"><h2>Sana adaylık teklifi var</h2>' + l.map(function (x) {
      return '<div class="as-not iyi"><b>' + esc(x.il_ad) + ' milletvekili adaylığı · ' + esc(x.parti.kisa) + '</b><br>' + esc(x.unvan) + ' ' + esc(x.gonderen) + ' teklif etti. O ilde yaşaman gerekmez, ücret ödemezsin. Kabul etmezsen aday olmazsın. Son yanıt: ' + esc(zaman(x.son_tarih)) + '.' +
        (x.gorev ? '<br><b>Dikkat:</b> Seçilirsen ' + esc(x.gorev) + ' sona erer ve geri verilmez.' : '') + '</div>' +
        '<button type="button" class="btn altin" style="margin-top:10px" onclick="araSecimTeklifYanit(' + Number(x.id) + ',true)">Kabul et, aday ol</button>' +
        '<button type="button" class="btn ikinci" onclick="araSecimTeklifYanit(' + Number(x.id) + ',false)">Reddet</button>';
    }).join('') + '</div>';
  }
  var TK_DURUM = { bekliyor: 'yanıt bekleniyor', kabul: 'kabul etti', ret: 'reddetti', gecersiz: 'geçersiz' };
  function teklifMasaHtml(d) {
    var m = d.gb && d.gb.teklif; if (!m || (!m.acik && !(m.liste || []).length)) return '';
    var h = '<div class="kart as-tk"><h2>Üyeye adaylık teklif et</h2>';
    if (m.acik) {
      var il = d.iller || [];
      if (!il.some(function (x) { return x.il_id === S.tk.il; })) S.tk.il = 0;
      h += '<div class="as-not">Başvurmamış bir üyeni milletvekili adayı yapmak için teklif gönder. Kabul ederse aday olur, etmezse olmaz. Son: ' + esc(zaman(m.son)) + '.</div>' +
        '<label for="as-tk-il">1. İl seç</label><select id="as-tk-il" onchange="araSecimTeklifIl(this.value)"><option value="0">Boş sandalyesi olan il</option>' +
        il.map(function (x) { return '<option value="' + Number(x.il_id) + '"' + (x.il_id === S.tk.il ? ' selected' : '') + '>' + esc(x.ad) + ' · ' + Number(x.bos) + ' boş</option>'; }).join('') + '</select>' +
        '<div id="as-tk-uye"' + (S.tk.il ? '' : ' hidden') + '><label for="as-tk-ara">2. Üye seç</label><input id="as-tk-ara" type="search" autocomplete="off" placeholder="Üye adı ara" value="' + esc(S.tk.ara) + '" oninput="araSecimTeklifAra(this.value)"><div id="as-tk-liste" aria-live="polite"></div></div>';
    }
    if ((m.liste || []).length) h += '<div class="alt" style="margin-top:14px">Gönderdiğin teklifler</div>' + m.liste.map(function (x) {
      return '<div class="as-aday' + (x.durum === 'bekliyor' || x.durum === 'kabul' ? '' : ' disari') + '"><div class="o"><b>' + esc(x.ad) + '</b><div>' + esc(x.il_ad) + ' · ' + esc(TK_DURUM[x.durum] || x.durum) + '</div></div>' +
        (x.durum === 'bekliyor' && m.acik ? '<button type="button" class="cik" onclick="araSecimTeklifGeri(' + Number(x.id) + ')">Geri al</button>' : '') + '</div>';
    }).join('');
    return h + '</div>';
  }
  function teklifUyeler() {
    var y = document.getElementById('as-tk-liste'); if (!y || !S.tk.il) return;
    var no = ++S.tk.no; y.innerHTML = '<div class="alt" style="padding:12px 0">Üyeler yükleniyor…</div>';
    rpc('ara_mv_teklif_adaylar', { p_il: S.tk.il, p_ara: S.tk.ara || null }).then(function (l) {
      var k = document.getElementById('as-tk-liste'); if (no !== S.tk.no || !k) return;
      S.tk.liste = l || [];
      k.innerHTML = S.tk.liste.map(function (x, i) {
        return '<div class="as-aday' + (x.engel ? ' disari' : '') + '"><div class="o"><b>' + esc(x.ad) + '</b><div>' + (x.engel ? esc(x.engel) : 'Oturduğu il: ' + esc(x.il_ad || '–')) + '</div></div>' +
          (x.engel ? '' : '<button type="button" class="cik" onclick="araSecimTeklifEt(' + i + ')">Teklif et</button>') + '</div>';
      }).join('') + (S.tk.liste.length >= 40 ? '<div class="alt">İlk 40 üye gösteriliyor; diğerleri için adını ara.</div>' : '') ||
        '<div class="bos">' + (S.tk.ara ? 'Bu adla uygun üye bulunamadı.' : 'Teklif gönderilebilecek üye yok.') + ' Milletvekilleri, başvurusu olanlar ve uzun süredir girmeyenler listelenmez.</div>';
    }).catch(function (err) { var k = document.getElementById('as-tk-liste'); if (no === S.tk.no && k) k.innerHTML = '<div class="as-not uyari">' + esc(hataYaz(err)) + '</div>'; });
  }
  window.araSecimTeklifIl = function (v) {
    S.tk.il = Number(v) || 0; var u = document.getElementById('as-tk-uye'); if (u) u.hidden = !S.tk.il; teklifUyeler();
  };
  var tkBekle = 0;
  window.araSecimTeklifAra = function (v) { S.tk.ara = String(v || '').trim(); clearTimeout(tkBekle); tkBekle = setTimeout(teklifUyeler, 350); };
  function yerindeCiz() { var y = window.scrollY; ciz(); try { window.scrollTo(0, y); } catch (_) {} }
  window.araSecimTeklifEt = async function (i) {
    var x = (S.tk.liste || [])[i], ilId = S.tk.il, il = ((S.d && S.d.iller) || []).filter(function (z) { return z.il_id === ilId; })[0]; if (!x || !il) return;
    var tamam = typeof onayla === 'function' ? await onayla('Adaylık teklifi', '<b>' + esc(x.ad) + '</b> adlı üyene <b>' + esc(il.ad) + '</b> milletvekili adaylığı teklif edeceksin. Kabul ederse aday olur.', 'Teklif gönder') : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_teklif_et', { p_il: ilId, p_kad: x.kad }); S.at = Date.now(); S.tk.ara = ''; bildir('Teklif gönderildi: ' + x.ad); yerindeCiz(); }
    catch (err) { bildir(hataYaz(err), true); }
  };
  window.araSecimTeklifGeri = async function (id) {
    var tamam = typeof onayla === 'function' ? await onayla('Teklifi geri al', 'Yanıt bekleyen bu adaylık teklifini geri alacaksın.', 'Geri al', true) : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_teklif_geri', { p_id: id }); S.at = Date.now(); bildir('Teklif geri alındı.'); yerindeCiz(); }
    catch (err) { bildir(hataYaz(err), true); }
  };
  window.araSecimTeklifYanit = async function (id, kabul) {
    var x = ((S.d && S.d.ben && S.d.ben.teklifler) || []).filter(function (z) { return z.id === id; })[0]; if (!x) return;
    var metin = kabul ? '<b>' + esc(x.il_ad) + '</b> ilinde <b>' + esc(x.parti.kisa) + '</b> milletvekili adayı olacaksın.' + (x.gorev ? '<br><br><b style="color:var(--gold2)">Dikkat:</b> Seçilirsen <b>' + esc(x.gorev) + '</b> sona erer ve geri verilmez.' : '')
      : 'Teklifi reddedersen aday olmazsın.';
    var tamam = typeof onayla === 'function' ? await onayla(kabul ? 'Teklifi kabul et' : 'Teklifi reddet', metin, kabul ? 'Kabul et' : 'Reddet', !kabul) : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_teklif_yanit', { p_id: id, p_kabul: !!kabul }); S.at = Date.now(); bildir(kabul ? 'Aday oldun: ' + x.il_ad : 'Teklifi reddettin.'); ciz(); }
    catch (err) { bildir(hataYaz(err), true); }
  };

  /* ---------- parti ön seçimi ---------- */
  function onHtml(d) {
    var s = d.secim, o = d.onsecim;
    if (!s.onsecim_bas || !o || s.asama === 'yakinda' || s.asama === 'basvuru' || s.kesin && !o.sonuclar) return '';
    var bas = '<div class="kart"><h2>Parti ön seçimi</h2>';
    if (o.yontem !== 'onsecim') return s.asama === 'onsecim' ? bas + '<div class="as-not">Partin adaylarını Genel Başkan ataması ile belirliyor; üye oylaması yapılmıyor.</div></div>' : '';
    if (o.sonuclar) {
      return bas + (o.sonuclar.length ? '<div class="alt">Üyelerin oylarıyla çıkan sıra. Son sözü listeler kesinleşene kadar Genel Başkan söyler.</div>' + o.sonuclar.map(function (il) {
        return '<div class="as-sira"><h3>' + esc(il.ad) + '</h3>' + (il.adaylar || []).map(function (x) {
          return '<div class="as-aday"><div class="no">' + Number(x.sira) + '</div><div class="o"><b>' + esc(x.ad) + '</b><div>' + Number(x.oy) + ' oy</div></div></div>'; }).join('') + '</div>';
      }).join('') : '<div class="bos">Partinin aday adayı yoktu.</div>') + '</div>';
    }
    if (o.engel) return bas + '<div class="as-not">' + esc(o.engel) + '</div></div>';
    var ad = (o.adaylar || []);
    if (o.oyum) {
      var sec = ad.filter(function (x) { return o.oyum.indexOf(x.id) >= 0; }).map(function (x) { return esc(x.ad); }).join(', ');
      return bas + '<div class="as-not iyi"><b>Oyun alındı.</b> ' + (sec ? 'Seçtiklerin: ' + sec + '. ' : '') + 'Sonuç ' + esc(zaman(s.onsecim_sonuc)) + '’de.</div></div>';
    }
    if (!o.acik) return bas + '<div class="as-not">' + (simdiMs() < new Date(s.onsecim_bas).getTime() ? esc(o.il_ad) + ' listesinde ' + ad.length + ' aday adayı var. Sandık ' + esc(zaman(s.onsecim_bas)) + '’de açılacak.' : 'Sandık kapandı. Sonuç ' + esc(zaman(s.onsecim_sonuc)) + '’de.') + '</div></div>';
    S.on = S.on.filter(function (id) { return ad.some(function (x) { return x.id === id; }); });
    var kac = o.en_az === o.en_cok ? o.en_az + ' aday seç' : 'en az ' + o.en_az + ', en fazla ' + o.en_cok + ' aday seç';
    return bas + '<div class="as-not">' + esc(o.il_ad) + ' listesinden <b>' + kac + '</b>. En çok oy alan listenin başına geçer. Oyun sonradan değişmez. Son: ' + esc(zaman(s.onsecim_bit)) + '.</div>' +
      ad.map(function (x) {
        var v = S.on.indexOf(x.id) >= 0;
        return '<div class="as-aday"><div class="no">' + (v ? '✓' : '') + '</div><div class="o"><b>' + esc(x.ad) + '</b></div><button type="button" class="cik" aria-pressed="' + v + '" onclick="araSecimOnSec(' + Number(x.id) + ')">' + (v ? 'Çıkar' : 'Seç') + '</button></div>';
      }).join('') +
      '<button type="button" class="btn altin" style="margin-top:10px" ' + (S.on.length < o.en_az || S.on.length > o.en_cok ? 'disabled' : '') + ' onclick="araSecimOnOy()">Oyumu ver (' + S.on.length + ' aday)</button></div>';
  }
  window.araSecimOnSec = function (id) {
    var o = S.d && S.d.onsecim; if (!o) return;
    var i = S.on.indexOf(id);
    if (i >= 0) S.on.splice(i, 1);
    else if (S.on.length >= o.en_cok) { bildir('En fazla ' + o.en_cok + ' aday seçebilirsin.', true); return; }
    else S.on.push(id);
    var y = window.scrollY; ciz(); try { window.scrollTo(0, y); } catch (_) {}
  };
  window.araSecimOnOy = async function () {
    var o = S.d && S.d.onsecim; if (!o) return;
    var ad = (o.adaylar || []).filter(function (x) { return S.on.indexOf(x.id) >= 0; }).map(function (x) { return esc(x.ad); }).join(', ');
    var tamam = typeof onayla === 'function' ? await onayla('Ön seçim oyu', 'Oy vereceklerin: <b>' + ad + '</b>. Oyun sonradan değiştirilemez.', 'Oy ver') : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_on_oy', { p_ids: S.on.slice() }); S.at = Date.now(); S.on = []; bildir('Oyun alındı.'); ciz(); }
    catch (err) { bildir(hataYaz(err), true); }
  };

  function siraDurum(il) {
    if (!S.sira[il.il_id]) {
      var karar = !!il.karar, ic = [], dis = [];
      (il.basvurular || []).forEach(function (x) { if (!karar || x.sira != null) ic.push(x.id); else dis.push(x.id); });
      S.sira[il.il_id] = { ic: ic, dis: dis, degisti: false };
    }
    return S.sira[il.il_id];
  }
  function gbHtml(d) {
    var g = d.gb; if (!g) return '';
    var s = d.secim;
    var bas = '<div class="kart"><h2>Aday sıralama masası · ' + esc(g.parti.kisa) + '</h2>';
    if (s.kesin) return '';
    if (!(g.iller || []).length) return bas + '<div class="as-not">Partine henüz başvuru yok. Başvurular geldikçe burada il il görünür.</div></div>';
    var not = g.acik
      ? '<div class="as-not iyi">Sıralama açık. Her il için sırayı belirleyip <b>Sıralamayı kaydet</b>’e bas. Listeden çıkardığın aday seçime giremez. Son: ' + esc(zaman(s.sira_bit)) + '. ' + (g.yontem === 'onsecim' ? 'Değiştirmediğin illerde ön seçim sırası geçerli olur.' : 'Sıralama yapmadığın illerde başvuranlar başvuru sırasıyla listeye girer.') + '</div>'
      : g.yontem === 'onsecim' ? '<div class="as-not">Partinde sırayı üyeler ön seçimle belirliyor. Sonuç ' + esc(zaman(s.onsecim_sonuc)) + '’de çıkınca ' + esc(zaman(s.sira_bit)) + '’ya kadar sırayı değiştirebilirsin. Şimdilik gelen başvuruları görebilirsin.</div>'
      : '<div class="as-not">Sıralama, başvurular kapanınca (' + esc(zaman(s.basvuru_bit)) + ') açılır. Şimdilik gelen başvuruları görebilirsin.</div>';
    var iller = g.iller.map(function (il) {
      var st = siraDurum(il), harita = {}; (il.basvurular || []).forEach(function (x) { harita[x.id] = x; });
      var satir = function (id, n, disari) {
        var x = harita[id]; if (!x) return '';
        var dug = !g.acik ? '' : disari
          ? '<button type="button" class="cik" onclick="araSecimSira(' + il.il_id + ',' + id + ',\'al\')">Listeye al</button>'
          : '<button type="button" aria-label="Yukarı" ' + (n === 1 ? 'disabled' : '') + ' onclick="araSecimSira(' + il.il_id + ',' + id + ',\'yukari\')">↑</button>' +
            '<button type="button" aria-label="Aşağı" ' + (n === st.ic.length ? 'disabled' : '') + ' onclick="araSecimSira(' + il.il_id + ',' + id + ',\'asagi\')">↓</button>' +
            '<button type="button" class="cik" onclick="araSecimSira(' + il.il_id + ',' + id + ',\'cikar\')">Çıkar</button>';
        return '<div class="as-aday' + (disari ? ' disari' : '') + '"><div class="no">' + (disari ? '–' : n) + '</div><div class="o"><b>' + esc(x.ad || x.kad) + '</b><div>' +
          (x.il_ad ? 'Oturduğu il: ' + esc(x.il_ad) + ' · ' : '') + (x.on_oy != null ? 'ön seçimde ' + Number(x.on_oy) + ' oy · ' : '') + 'başvuru ' + esc(zaman(x.basvuru_at)) + '</div></div>' + (dug ? '<div class="dug">' + dug + '</div>' : '') + '</div>';
      };
      var ic = st.ic.map(function (id, i) { return satir(id, i + 1, false); }).join('');
      var dis = st.dis.map(function (id) { return satir(id, 0, true); }).join('');
      return '<div class="as-sira"><h3>' + esc(il.ad) + '</h3><div class="alt">' + Number(il.bos) + ' boş sandalye · ' + (il.basvurular || []).length + ' başvuru' +
        (il.karar ? ' · sıralama kaydedildi' : '') + '</div>' + ic + (dis ? '<div class="alt" style="margin-top:10px">Listeye alınmayanlar</div>' + dis : '') +
        (g.acik ? '<button type="button" class="btn ' + (st.degisti || !il.karar ? 'altin' : 'ikinci') + '" style="margin-top:10px" onclick="araSecimSiraKaydet(' + il.il_id + ')">' +
          (st.degisti ? 'Sıralamayı kaydet' : il.karar ? 'Kaydedildi · yeniden kaydet' : 'Bu sırayla kaydet') + '</button>' : '') + '</div>';
    }).join('');
    return bas + not + iller + '</div>';
  }

  function listelerHtml(d) {
    if (!d.listeler) return '';
    var l = d.listeler.map(function (il) {
      var p = (il.partiler || []).map(function (x) {
        return '<div class="as-liste-parti"><b style="color:' + esc(x.renk || 'inherit') + '">' + esc(x.kisa) + '</b>: ' +
          (x.liste || []).map(function (a) { return a.sira + '. ' + esc(a.ad || a.kad); }).join(', ') + '</div>';
      }).join('');
      var b = (il.bagimsizlar || []).length ? '<div class="as-liste-parti"><b>Bağımsız</b>: ' + il.bagimsizlar.map(function (a) { return esc(a.ad || a.kad); }).join(', ') + '</div>' : '';
      return '<div class="as-sira"><h3>' + esc(il.ad) + '</h3><div class="alt">' + Number(il.sandalye) + ' sandalye</div>' + (p + b || '<div class="alt">Bu ilde aday çıkmadı.</div>') + '</div>';
    }).join('');
    return '<div class="kart"><h2>Kesinleşen aday listeleri</h2>' + l + '</div>';
  }

  function kuralHtml(d) {
    var s = d.secim;
    return '<details class="kart"><summary style="cursor:pointer;font-weight:800;font-size:17px">Ara seçim kuralları</summary><div class="as-not">' +
      '• Yalnız milletvekilliği boşalan illerde seçim yapılır; bu illerde oturanlar oy kullanır. Ara seçim ilan edildikten sonra ile taşınanlar oy kullanamaz.<br>' +
      '• Milletvekili olmayan herkes aday olabilir; adayın o ilde oturması gerekmez. Bir oyuncu tek ilden başvurur.<br>' +
      (s.onsecim_bas ? '• Aday yöntemi ön seçim olan partide sırayı, o ilde oturan parti üyeleri ' + esc(zaman(s.onsecim_bas)) + ' – ' + esc(saat(s.onsecim_bit)) + ' arasında oylar; en geç oylamadan 24 saat önce üye olmak gerekir. Aday yöntemi atama olan partide sırayı Genel Başkan belirler. Genel başkanlar ' + esc(zaman(s.sira_bit)) + '’ya kadar sırayı değiştirebilir. Partisizler bağımsız aday olur.<br>' :
      '• Parti üyelerinin başvurusu Genel Başkana gider; sırayı o belirler, listeye almadığı aday seçime giremez. Partisizler bağımsız aday olur.<br>') +
      '• Genel Başkan ya da seçim/teşkilat yetkili yardımcısı, başvurmamış bir üyeye ' + esc(zaman(s.sira_bit)) + '’ya kadar adaylık teklif edebilir; üye kabul ederse ücretsiz aday olur, etmezse olmaz.' + (s.onsecim_bas ? ' Ön seçim başladıktan sonra kabul eden, ön seçim sırasının altına eklenir.' : '') + '<br>' +
      '• Başvuru ücreti genel seçimdeki milletvekili aday adaylığı ücretiyle aynıdır ve iade edilmez.<br>' +
      '• Ara seçimde kullanılan oyların %' + esc(s.baraj) + '’sini (ittifakıyla birlikte) geçen partiler sandalye alır; sandalyeler il içinde D’Hondt usulüyle dağıtılır.<br>' +
      '• Seçilenler ' + esc(zaman(s.goreve_bas)) + '’de göreve başlar; mevcut milletvekilleri, Meclis görevleri ve hükümet değişmez.</div></details>';
  }

  function ciz() {
    css();
    var d = S.d;
    if (d && !d.var && d.plan) { iskelet('Ara Seçim', planHtml(d.plan), { geri: true }); return; }
    if (!d || !d.var) {
      iskelet('Ara Seçim', '<div class="kart"><div class="bos">' + esc((d && d.hata) || 'Şu anda süren bir milletvekili ara seçimi yok.') + '</div></div>', { geri: true });
      return;
    }
    var s = d.secim, a = ASAMA[s.asama] || ['', ''];
    var ust = '<section class="as-ust"><h2>Milletvekili Ara Seçimi</h2><span class="rozet ' + a[1] + '">' + esc(a[0]) + '</span>' +
      '<p>' + (d.iller || []).length + ' ilde ' + Number(d.toplam_bos) + ' boş sandalye için seçim yapılıyor.</p>' + takvimHtml(s) + '</section>';
    var sonuc = s.asama === 'bitti' ? '<div class="kart"><button type="button" class="btn altin" onclick="ekranAc(function(){secimEkrani(' + Number(s.id) + ')})">Sonuçları gör</button></div>' : '';
    iskelet('Ara Seçim', ust + sonuc + planHtml(d.plan) + gelenTeklifHtml(d) + benHtml(d) + onHtml(d) + teklifMasaHtml(d) + gbHtml(d) + (s.kesin ? listelerHtml(d) : '') + illerHtml(d) + kuralHtml(d), { geri: true });
    if (S.tk.il) teklifUyeler();
  }

  window.araSecimEkrani = async function () {
    try { if (typeof yukleniyor === 'function') yukleniyor('Ara Seçim'); } catch (_) {}
    S.sira = {}; S.on = [];
    await yukle(true);
    ciz();
  };
  window.araSecimAc = function () { ac(window.araSecimEkrani); };

  // 25.12.2026: Sandık ekranı ara seçimin bütün takvimini (ön seçim dahil) planlandığı andan itibaren gösterir.
  window.araSecimVeri = function () { return yukle(false); };
  window.araSecimSandikHtml = function () {
    var d = S.d, tk = null, baslik = 'Milletvekili Ara Seçimi', alt = '';
    if (!d) return '';
    if (d.plan) { tk = Object.assign({ asama: '' }, d.plan); alt = 'Başvurular ' + zaman(d.plan.basvuru_bas) + '’de açılıyor. Milletvekili olmayan herkes aday olabilir.'; }
    else if (d.var && d.secim && d.secim.asama !== 'bitti') {
      tk = d.secim;
      alt = (d.iller || []).length + ' ilde ' + Number(d.toplam_bos) + ' boş sandalye.' + (d.secim.asama === 'basvuru' ? ' Milletvekili olmayan herkes, oturduğu ile bakılmadan aday olabilir.' : '');
    }
    if (!tk) return '';
    css();
    return '<section class="as-ust" id="snAraSecim"><h2>' + baslik + '</h2><p>' + esc(alt) + '</p>' + takvimHtml(tk) +
      '<button type="button" class="sn-btn ikinci" onclick="araSecimAc()">' + (tk.asama === 'basvuru' ? 'Boş illeri gör ve başvur' : 'Ara seçim ekranını aç') + '</button></section>';
  };

  window.araSecimBasvur = async function (ilId) {
    var d = S.d; if (!d || !d.var) return;
    var il = (d.iller || []).filter(function (x) { return x.il_id === ilId; })[0]; if (!il) return;
    var b = d.ben || {};
    var metin = '<b>' + esc(il.ad) + '</b> milletvekilliği için ' + (b.parti ? '<b>' + esc(b.parti.kisa) + '</b> aday adayı' : '<b>bağımsız aday</b>') + ' olarak başvuracaksın. ' +
      (Number(il.ucret) > 0 ? 'Başvuru ücreti <b>' + para(il.ucret) + '</b>; iade edilmez. ' : 'Başvuru ücretsiz. ') +
      'Yalnız bir ilden başvurabilirsin. ' + (!b.parti ? '' : d.onsecim && d.onsecim.yontem === 'onsecim' ? 'Sıralamayı parti üyeleri ön seçimde oylar.' : 'Sıralamayı Genel Başkan yapar.');
    // 25.12.2026 (Destek #3565): makamı olan oyuncu, seçilirse o görevin biteceğini başvurmadan önce görsün.
    var dusen = []; try { dusen = typeof gorevCakisma === 'function' ? gorevCakisma('mv') : []; } catch (_) {}
    if (dusen.length) metin += '<br><br><b style="color:var(--gold2)">Dikkat:</b> Kimse aynı anda iki görev taşıyamaz. Seçilirsen <b>' + esc(dusen.join(' ve ')) + '</b> sona erer ve geri verilmez. Vazgeçersen başvuru süresi bitene kadar başvurunu geri çekebilirsin.';
    var tamam = typeof onayla === 'function' ? await onayla('Ara seçim başvurusu', metin, dusen.length ? 'Biliyorum, başvur' : 'Başvur') : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_basvur', { p_il: ilId }); S.at = Date.now(); bildir('Başvurun alındı: ' + il.ad); ciz(); try { if (typeof durumYenile === 'function') durumYenile(); } catch (_) {} }
    catch (err) { bildir(hataYaz(err), true); }
  };

  window.araSecimGeriCek = async function () {
    var tamam = typeof onayla === 'function' ? await onayla('Başvuruyu geri çek', 'Ara seçim başvurunu geri çekeceksin. Başvuru ücreti iade edilmez. Başvuru süresi bitmediyse başka bir ilden yeniden başvurabilirsin.', 'Geri çek', true) : true;
    if (!tamam) return;
    try { S.d = await rpc('ara_mv_geri_cek'); S.at = Date.now(); bildir('Başvurun geri çekildi.'); ciz(); }
    catch (err) { bildir(hataYaz(err), true); }
  };

  window.araSecimSira = function (ilId, id, islem) {
    var st = S.sira[ilId]; if (!st) return;
    var i = st.ic.indexOf(id);
    if (islem === 'yukari' && i > 0) { st.ic.splice(i, 1); st.ic.splice(i - 1, 0, id); }
    else if (islem === 'asagi' && i >= 0 && i < st.ic.length - 1) { st.ic.splice(i, 1); st.ic.splice(i + 1, 0, id); }
    else if (islem === 'cikar' && i >= 0) { st.ic.splice(i, 1); st.dis.push(id); }
    else if (islem === 'al') { var j = st.dis.indexOf(id); if (j >= 0) { st.dis.splice(j, 1); st.ic.push(id); } }
    else return;
    st.degisti = true;
    var y = window.scrollY; ciz(); try { window.scrollTo(0, y); } catch (_) {}
  };

  window.araSecimSiraKaydet = async function (ilId) {
    var st = S.sira[ilId]; if (!st) return;
    var il = ((S.d && S.d.gb && S.d.gb.iller) || []).filter(function (x) { return x.il_id === ilId; })[0];
    if (!st.ic.length) {
      var tamam = typeof onayla === 'function' ? await onayla('Liste boş', (il ? esc(il.ad) : 'Bu il') + ' için hiçbir adayı listeye almadın. Partin bu ilde seçime girmeyecek. Emin misin?', 'Boş kaydet', true) : true;
      if (!tamam) return;
    }
    try {
      S.d = await rpc('ara_mv_sirala', { p_il: ilId, p_ids: st.ic });
      S.at = Date.now(); delete S.sira[ilId];
      bildir((il ? il.ad + ' ' : '') + 'sıralaması kaydedildi.');
      var y = window.scrollY; ciz(); try { window.scrollTo(0, y); } catch (_) {}
    } catch (err) { bildir(hataYaz(err), true); }
  };
})();
