/* =====================================================================
   ADAYLIK TEKLİFLERİ — bütün milletvekili ve belediye başkanlığı seçimleri (25.12.2026, Ercan, kalıcı kural)
   Genel Başkan ya da yetkili yardımcısı başvurmamış üyeye adaylık teklif eder; üye kabul ederse aday olur, etmezse olmaz.
   Milletvekili ara seçiminin teklif masası ara_secim.js'tedir. Sunucu: sql/zz_20261225_aday_teklif_kalici.sql
   Giriş: Partiler › Aday belirleme kartı ve Aday belirleme ekranı. Üyeye gelen teklif Bildirimler kartında da çıkar.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_ADAY_TEKLIF_V1) return;
  window.SO_ADAY_TEKLIF_V1 = true;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hata = function (err) { var m = (err && err.message) || String(err || ''); try { return typeof hataCevir === 'function' ? hataCevir(m) : m; } catch (_) { return m; } };
  var zaman = function (t) { try { return typeof tarihSaat === 'function' ? tarihSaat(t) : new Date(t).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul' }); } catch (_) { return ''; } };
  var GOREV = { mv: 'milletvekili adaylığı', bel: 'belediye başkanı adaylığı' };
  var DURUM = { bekliyor: 'yanıt bekleniyor', kabul: 'kabul etti', kabul_bekliyor: 'kabul etti · ön seçim sonucu bekleniyor', ret: 'reddetti', gecersiz: 'geçersiz' };
  var S = { d: null, sec: '', il: 0, ara: '', no: 0, liste: [] }, bekle = 0;

  function css() {
    if (document.getElementById('at-css')) return;
    var s = document.createElement('style'); s.id = 'at-css';
    s.textContent = '.at label{display:block;font-size:15px;font-weight:700;margin:14px 0 6px}' +
      '.at select,.at input{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:48px;padding:0 12px;border-radius:12px;border:1px solid var(--line2,#2a3045);background:#141a33;color:#eef1f8;color-scheme:dark;font:inherit;font-size:16px}' +
      '.at option{background:#141a33;color:#eef1f8}.at p{font-size:14.5px;line-height:1.5;margin:6px 0}' +
      '.at-satir{display:flex;align-items:center;gap:10px;padding:10px 0;border-bottom:1px solid var(--line2,#2a3045)}.at-satir:last-child{border-bottom:0}' +
      '.at-satir .o{flex:1;min-width:0;overflow-wrap:anywhere}.at-satir b{font-size:15.5px}.at-satir small{display:block;font-size:14px;line-height:1.4;opacity:.85}' +
      '.at-satir button{flex:none;min-height:46px;padding:0 14px;border-radius:11px;border:1px solid var(--line2,#2a3045);background:transparent;color:inherit;font:inherit;font-size:14.5px;font-weight:750}' +
      '.at-satir.soluk{opacity:.6}.at-not{font-size:14.5px;line-height:1.5;padding:12px;border-radius:12px;background:rgba(255,255,255,.06);margin-top:10px}';
    document.head.appendChild(s);
  }
  function anahtar(s) { return s.ara && s.tur === 'bel' ? 'bel-ara' : String(s.id); }

  /* Belediye ara seçimleri il il ayrı seçimdir; oyuncu tek "Belediye ara seçimleri" başlığı görür, ili seçince doğru seçim bulunur. */
  function gruplar() {
    var g = {}, sira = [];
    ((S.d && S.d.masa && S.d.masa.secimler) || []).forEach(function (s) {
      var k = anahtar(s);
      if (!g[k]) { g[k] = { k: k, tur: s.tur, ad: k === 'bel-ara' ? 'Belediye ara seçimleri' : (s.tur === 'mv' ? 'Milletvekili genel seçimi' : 'Belediye başkanlığı seçimi') + ' · ' + zaman(s.oy_bas), iller: [] }; sira.push(g[k]); }
      (s.iller || []).forEach(function (i) { g[k].iller.push({ il_id: i.il_id, ad: i.ad, bos: i.bos, s: s }); });
    });
    sira.forEach(function (x) { x.iller.sort(function (a, b) { return a.ad.localeCompare(b.ad, 'tr'); }); });
    return sira;
  }
  function secili() {
    var g = gruplar().filter(function (x) { return x.k === S.sec; })[0]; if (!g) return null;
    var i = g.iller.filter(function (x) { return x.il_id === S.il; })[0];
    return { g: g, il: i || null };
  }
  function usulNotu(s) {
    var n = s.yontem !== 'onsecim' ? 'Kabul eden üye aday listesine girer.'
      : s.asama === 'bas' ? 'Partin ön seçim yapıyor: ' + zaman(s.on_bas) + ' öncesinde kabul eden üye ön seçime girer, sonra kabul eden ön seçim bitince boş yere eklenir.'
      : s.asama === 'oylama' ? 'Ön seçim sürüyor: kabul eden üye, sonuç çıkınca (' + zaman(s.on_sonuc) + ') boş yere eklenir.'
      : 'Ön seçim bitti: kabul eden üye boş yere eklenir.';
    return n + ' Son: ' + zaman(s.son) + '.';
  }

  function gelenHtml(d) {
    return (d.gelen || []).map(function (x) {
      var bek = x.durum === 'kabul';
      return '<div class="kart at"><h2>' + (bek ? 'Kabul ettiğin teklif' : 'Sana adaylık teklifi var') + '</h2><p><b>' + esc(x.il_ad) + ' ' + GOREV[x.tur] + ' · ' + esc(x.parti.kisa) + '</b><br>' +
        (bek ? 'Partinin ön seçimi bitince aday olarak ekleneceksin.' : esc(x.unvan) + ' ' + esc(x.gonderen) + ' teklif etti. O ilde yaşaman gerekmez, ücret ödemezsin. Kabul etmezsen aday olmazsın. Son yanıt: ' + esc(zaman(x.son_tarih)) + '.') + '</p>' +
        (bek ? '' : '<p>Varsa il teşkilatı, oda, baro, sendika, vali ve hâkim görevlerin adaylıkla sona erer.</p><button type="button" class="btn altin" onclick="adayTeklifYanit(' + Number(x.id) + ',true)">Kabul et, aday ol</button>') +
        '<button type="button" class="btn ikinci" onclick="adayTeklifYanit(' + Number(x.id) + ',false)">' + (bek ? 'Vazgeç' : 'Reddet') + '</button></div>';
    }).join('');
  }
  function masaHtml(d) {
    var m = d.masa; if (!m) return '';
    var gr = gruplar(), h = '<div class="kart at"><h2>Üyeye adaylık teklif et</h2>';
    if (!gr.length) h += '<div class="bos">Şu anda adaylık teklifi dönemi açık olan bir seçim yok. Teklif, adaylık başvuruları açılınca başlar.</div>';
    else {
      if (!gr.some(function (x) { return x.k === S.sec; })) { S.sec = gr[0].k; S.il = 0; }
      var c = secili();
      h += '<p>Başvurmamış bir üyene teklif gönder. Kabul ederse aday olur, etmezse olmaz.</p>' +
        '<label for="at-sec">1. Seçim</label><select id="at-sec" onchange="adayTeklifSec(this.value)">' + gr.map(function (x) { return '<option value="' + esc(x.k) + '"' + (x.k === S.sec ? ' selected' : '') + '>' + esc(x.ad) + '</option>'; }).join('') + '</select>' +
        '<label for="at-il">2. İl</label>' + (c.g.iller.length ? '<select id="at-il" onchange="adayTeklifIl(this.value)"><option value="0">İl seç</option>' + c.g.iller.map(function (i) {
          return '<option value="' + Number(i.il_id) + '"' + (i.il_id === S.il ? ' selected' : '') + '>' + esc(i.ad) + (c.g.tur === 'mv' ? ' · ' + Number(i.bos) + ' boş yer' : '') + '</option>'; }).join('') + '</select>'
          : '<div class="at-not">Partinin bu seçimde boş yeri kalmadı.</div>') +
        (c.il ? '<div class="at-not">' + esc(usulNotu(c.il.s)) + '</div><label for="at-ara">3. Üye</label><input id="at-ara" type="search" autocomplete="off" placeholder="Üye adı ara" value="' + esc(S.ara) + '" oninput="adayTeklifAra(this.value)"><div id="at-liste" aria-live="polite"></div>' : '');
    }
    if ((m.liste || []).length) h += '<h3 style="margin:16px 0 0;font-size:16px">Gönderilen teklifler</h3>' + m.liste.map(function (x) {
      return '<div class="at-satir' + (x.durum === 'ret' || x.durum === 'gecersiz' ? ' soluk' : '') + '"><div class="o"><b>' + esc(x.ad) + '</b><small>' + esc(x.il_ad) + ' · ' + GOREV[x.tur] + ' · ' + esc(DURUM[x.durum] || x.durum) + '</small></div>' +
        (x.durum === 'bekliyor' ? '<button type="button" onclick="adayTeklifGeri(' + Number(x.id) + ')">Geri al</button>' : '') + '</div>';
    }).join('');
    return h + '</div>';
  }
  function ciz() {
    css(); var d = S.d || {};
    iskelet('Adaylık teklifleri', gelenHtml(d) + masaHtml(d) || '<div class="kart"><div class="bos">Sana gelen bir adaylık teklifi yok.</div></div>', { geri: true });
    uyeler();
  }
  function yerinde() { var y = window.scrollY; ciz(); try { window.scrollTo(0, y); } catch (_) {} }
  function uyeler() {
    var y = document.getElementById('at-liste'), c = secili(); if (!y || !c || !c.il) return;
    var no = ++S.no; y.innerHTML = '<p>Üyeler yükleniyor…</p>';
    API.rpc('aday_teklif_uyeler', { p_secim: c.il.s.id, p_il: S.il, p_ara: S.ara || null }).then(function (l) {
      var k = document.getElementById('at-liste'); if (no !== S.no || !k) return;
      S.liste = l || [];
      k.innerHTML = S.liste.map(function (x, i) {
        return '<div class="at-satir' + (x.engel ? ' soluk' : '') + '"><div class="o"><b>' + esc(x.ad) + '</b><small>' + (x.engel ? esc(x.engel) : 'Oturduğu il: ' + esc(x.il_ad || '–')) + '</small></div>' +
          (x.engel ? '' : '<button type="button" onclick="adayTeklifEt(' + i + ')">Teklif et</button>') + '</div>';
      }).join('') + (S.liste.length >= 40 ? '<p>İlk 40 üye gösteriliyor; diğerleri için adını ara.</p>' : '') ||
        '<div class="bos">' + (S.ara ? 'Bu adla uygun üye bulunamadı.' : 'Teklif gönderilebilecek üye yok.') + ' Başvurusu olanlar ve uzun süredir girmeyenler listelenmez.</div>';
    }).catch(function (err) { var k = document.getElementById('at-liste'); if (no === S.no && k) k.innerHTML = '<div class="at-not">' + esc(hata(err)) + '</div>'; });
  }
  async function sor(b, m, d, t) { return typeof onayla === 'function' ? await onayla(b, m, d, t) : true; }
  async function yap(ad, arg, mesaj, yer) {
    try { S.d = await API.rpc(ad, arg); toast(mesaj); yer ? yerinde() : ciz(); } catch (err) { toast(hata(err), true); }
  }

  window.adayTeklifSec = function (v) { S.sec = v; S.il = 0; S.ara = ''; yerinde(); };
  window.adayTeklifIl = function (v) { S.il = Number(v) || 0; yerinde(); };
  window.adayTeklifAra = function (v) { S.ara = String(v || '').trim(); clearTimeout(bekle); bekle = setTimeout(uyeler, 350); };
  window.adayTeklifEt = async function (i) {
    var x = S.liste[i], c = secili(); if (!x || !c || !c.il) return;
    if (!await sor('Adaylık teklifi', '<b>' + esc(x.ad) + '</b> adlı üyene <b>' + esc(c.il.ad) + '</b> ' + GOREV[c.g.tur] + ' teklif edeceksin. Kabul ederse aday olur.', 'Teklif gönder')) return;
    var arg = { p_secim: c.il.s.id, p_il: c.il.il_id, p_kad: x.kad }; S.ara = '';
    await yap('aday_teklif_et', arg, 'Teklif gönderildi: ' + x.ad, true);
  };
  window.adayTeklifGeri = async function (id) {
    if (await sor('Teklifi geri al', 'Yanıt bekleyen bu adaylık teklifini geri alacaksın.', 'Geri al', true)) await yap('aday_teklif_geri', { p_id: id }, 'Teklif geri alındı.', true);
  };
  window.adayTeklifYanit = async function (id, kabul) {
    var x = ((S.d && S.d.gelen) || []).filter(function (z) { return z.id === id; })[0]; if (!x) return;
    if (!await sor(kabul ? 'Teklifi kabul et' : x.durum === 'kabul' ? 'Adaylıktan vazgeç' : 'Teklifi reddet', kabul ? '<b>' + esc(x.il_ad) + '</b> ilinde <b>' + esc(x.parti.kisa) + '</b> için ' + GOREV[x.tur] + ' teklifini kabul ediyorsun.' : 'Aday olmayacaksın. Aynı ilden yeniden teklif gelmez.', kabul ? 'Kabul et' : 'Onayla', !kabul)) return;
    await yap('aday_teklif_yanit', { p_id: id, p_kabul: !!kabul }, kabul ? 'Teklifi kabul ettin.' : 'Aday olmayacaksın.');
  };
  window.adayTeklifEkrani = async function () {
    css(); try { if (typeof yukleniyor === 'function') yukleniyor('Adaylık teklifleri'); } catch (_) {}
    S.il = 0; S.ara = '';
    try { S.d = await API.rpc('aday_teklif_durum'); ciz(); }
    catch (err) { iskelet('Adaylık teklifleri', '<div class="kart"><div class="bos">' + esc(hata(err)) + '</div></div>', { geri: true }); }
  };
  window.adayTeklifAc = function () { ekranAc(window.adayTeklifEkrani); };
  window.adayTeklifDugme = function (p) { return p && p.teklif_acik ? '<button type="button" class="btn ' + (p.gb_mi ? 'ikinci' : 'altin') + '" onclick="adayTeklifAc()">Adaylık teklifleri</button>' : ''; };
})();
