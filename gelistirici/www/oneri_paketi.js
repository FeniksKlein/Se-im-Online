/* =====================================================================
   30.12.2026 · ÖNERİ PAKETİ (window.ONP; Halil ile Dursun'un önerilerinden Ercan'ın seçtikleri)
   - Sunucu: sql/zz_20261230_oneri_paketi_1.sql, zz_20261231_oneri_paketi_2.sql, _3.sql, _4.sql. Sunucu eskiyse ilgili parça sessizce görünmez.
   - Küçük ekran parçaları burada durur; büyük ekranlar (sohbet_tasarim, kursu, il_baskanligi_masasi, adliye, ekonomi_pazar, kitap_vitrini,
     bildirim_merkezi, meydan, index.html) buradaki işlevleri çağırır. Oyuncu yazıları hep esc ile basılır.
   ===================================================================== */
(function () {
  'use strict';
  if (window.ONP) return;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var g = function (k) { return typeof window[k] === 'function' ? window[k] : null; };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var tl = function (n) { return (n < 0 ? '−' : '') + Math.abs(Math.round(+n || 0)).toLocaleString('tr-TR') + ' ₺'; };
  var say = function (n) { return Math.round(+n || 0).toLocaleString('tr-TR'); };
  var tar = function (z) { try { return new Date(z).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }).replace(/(\d\d):(\d\d)$/, '$1.$2'); } catch (_) { return ''; } };
  var kalan = function (z) { var dk = Math.max(0, Math.round((new Date(z).getTime() - an()) / 60000)); return dk < 60 ? dk + ' dakika' : Math.floor(dk / 60) + ' saat' + (dk % 60 ? ' ' + dk % 60 + ' dakika' : ''); };
  var yuz = function (kad, boy) { return typeof portre === 'function' ? portre(kad, null, boy || 44) : ''; };
  var tazele = function (k) { try { portreleriTazele(k); } catch (_) {} };
  var ben = function () { try { return D.durum.profil; } catch (_) { return {}; } };
  var ekran = function (f) { var e = g('ekranAc') || (typeof ekranAc === 'function' ? ekranAc : null); if (e) e(f); };
  var ICN = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 16v5M8 3h8l-1.200 6 3.200 4v2H6v-2l3.200-4z"/></svg>';

  function stil() {
    if (document.getElementById('onpStil')) return;
    var s = document.createElement('style'); s.id = 'onpStil';
    s.textContent = ['.onp-ub{padding:10px 14px 6px;font-size:14px;font-weight:700;color:var(--txt2)}',
      '.onp-k{margin:0 0 12px;padding:14px;border-radius:16px;background:var(--panel,#182145);color:var(--txt,#f3f4f6)}.onp-k h3{margin:0 0 4px;font-size:17px;font-weight:800}.onp-k p{margin:4px 0;font-size:15px;line-height:1.45;color:var(--txt2,#b9c3de)}',
      '.sh .onp-k{margin:0 14px 14px}.sh label.anahtar{margin:12px 14px 4px!important}',
      '.onp-iki{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-top:10px}.onp-iki .btn{margin:0;min-height:46px}.onp-tek{display:block;width:100%;min-height:44px;margin-top:6px;background:none;border:0;color:var(--txt2,#b9c3de);font:inherit;font-size:15px;text-decoration:underline;cursor:pointer}',
      '.onp-uy{margin:10px 0 0;padding:10px 12px;border-radius:12px;background:#4a1b26;color:#ffd5db;font-size:15px;line-height:1.4}',
      '.onp-s{display:flex;align-items:center;gap:12px;width:100%;min-height:56px;padding:8px 0;border:0;border-top:1px solid rgba(255,255,255,.09);background:none;color:inherit;font:inherit;text-align:left;cursor:pointer}.onp-s>span{flex:1;min-width:0}.onp-s b{display:block;font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.onp-s small{display:block;font-size:14px;line-height:1.35;color:var(--txt2,#b9c3de)}.onp-s>em{flex:none;font-style:normal;font-weight:700;font-size:15px;font-variant-numeric:tabular-nums}',
      '.onp-y{color:#7be8bd}.onp-r{color:#ff9aa8}.onp-g{color:var(--txt2,#b9c3de)}',
      '.onp-sayi{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px;margin-bottom:12px}.onp-sayi>div{padding:12px 14px;border-radius:16px;background:var(--panel,#182145)}.onp-sayi b{display:block;font-size:30px;line-height:1.1;font-variant-numeric:tabular-nums}.onp-sayi small{font-size:14px;color:var(--txt2,#b9c3de)}',
      '.onp-cub{height:14px;border-radius:7px;background:#5a6fd0;overflow:hidden;margin:10px 0}.onp-cub i{display:block;height:100%;background:#F2B33D}',
      '.onp-ara{display:flex;gap:8px;margin-top:8px}.onp-ara input{flex:1;min-width:0;font-size:16px}.onp-ara .btn{flex:none;width:auto;margin:0;padding:0 18px;min-height:46px}',
      '.onp-saat{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}.onp-saat label{font-size:15px}.onp-saat select{width:100%;font-size:16px;min-height:46px}',
      '#onpSy textarea,#modal .alan textarea{display:block;width:100%;box-sizing:border-box;font-size:16px}',
      '.onp-tk{display:block;margin:-4px 14px 10px auto;min-height:44px;padding:0 14px;border-radius:12px;border:1px solid rgba(255,255,255,.2);background:none;color:var(--txt2,#b9c3de);font:inherit;font-size:15px;cursor:pointer}',
      '.sh-es svg,.sh-gb-tam svg{flex:none}.onp-rh{margin:10px 0 0}.onp-rh>b{display:block;font-size:15px;margin-bottom:2px}'].join('\n');
    document.head.appendChild(s);
  }
  function pencere(h) { stil(); var m = modal(h); tazele(m); return m; }
  function kapat() { try { modalKapat(); } catch (_) {} }

  /* ---------------------------------------------------------------- 2 · bildirim türleri */
  var TUR = [['il', 'İlinden haberler', 'Belediye, vali ve vekil çalışmaları, tanıtımlar'], ['aday', 'Aday ve seçim', 'Aday tanıtımları ve seçim haberleri'], ['meclis', 'Meclis', 'Kanun teklifi, zil, grup kararı'], ['parti', 'Parti', 'Duyurular, katılan ve ayrılanlar'],
    ['miting', 'Mitingler', 'Miting başlangıcı ve otobüs'], ['tv', 'TV yayınları', 'Takip ettiğin kanallar'], ['sirket', 'Şirketler', 'Stok, sipariş, bilanço'], ['dernek', 'Dernekler', 'Etkinlik ve yayınlar'], ['kitap', 'Kitaplar', 'İmza günü, satış ve baskı'], ['kursu', 'Kürsü', 'Takip, beğeni ve alıntı']];
  function turHtml(ayar) {
    stil(); var t = ayar.t || {};
    return '<details style="margin-top:8px"><summary style="min-height:44px;display:flex;align-items:center;cursor:pointer;font-weight:700">Türüne göre seç</summary>' + TUR.map(function (x) {
      return '<label class="anahtar"><span><b>' + x[1] + '</b><div class="kucuk">' + x[2] + '</div></span><input type="checkbox" data-ayar-t="' + x[0] + '" ' + (t[x[0]] !== false ? 'checked' : '') + ' onchange="bildirimAyarKaydet()"></label>';
    }).join('') + '<p class="kucuk" style="margin-top:6px">Kapattığın tür telefonuna gelmez, oyundaki bildirim listende durur. Para, ceza, uyarı ve görev teklifleri her zaman gelir.</p></details>';
  }

  /* ---------------------------------------------------------------- 10, 12 · sohbet: sabitleme ve grup daveti */
  var S = { ust: [], davet: [], dogrudan: false, var: false };
  function al(v) { if (!v) return; if (Array.isArray(v.ust)) S.ust = v.ust; if (Array.isArray(v.liste)) { S.davet = v.liste; S.dogrudan = !!v.dogrudan; S.var = true; } }
  function sohbetAl() { return rpc('sohbet_ekim').then(al, function () {}); }
  function ustMu(a) { return S.ust.indexOf(a) >= 0; }
  function ustDegis(a) {
    var ac = !ustMu(a);
    return rpc('sohbet_ust_ayarla', { p_anahtar: a, p_ac: ac }).then(function (l) { S.ust = l || []; tst(ac ? 'En üste sabitlendi.' : 'Sabitleme kaldırıldı.'); }, function (x) { tst(hata(x), true); });
  }
  function davetHtml() {
    if (!S.davet.length) return ''; stil();
    return S.davet.map(function (d) {
      return '<div class="onp-k"><h3>' + esc(d.grup) + '</h3><p>' + esc(d.eden || 'Grup kurucusu') + ' seni bu sohbet grubuna çağırıyor. ' + say(d.uye) + ' üye var, cevap için ' + kalan(d.son) + ' kaldı.</p>' +
        '<div class="onp-iki"><button type="button" class="btn altin" data-onp="davet" data-id="' + (+d.id) + '" data-y="kabul">Katıl</button><button type="button" class="btn ikinci" data-onp="davet" data-id="' + (+d.id) + '" data-y="ret">Reddet</button></div>' +
        '<button type="button" class="onp-tek" data-onp="davet" data-id="' + (+d.id) + '" data-y="engel">Bu gruptan bir daha davet gelmesin</button></div>';
    }).join('');
  }
  function tercihHtml() {
    if (!S.var) return ''; stil();
    return '<label class="anahtar" style="margin:12px 4px 4px"><span><b>Beni gruplara herkes ekleyebilsin</b><div class="kucuk">Kapalıyken önce sana sorulur, istersen katılırsın.</div></span><input type="checkbox" data-onp-tercih ' + (S.dogrudan ? 'checked' : '') + '></label>';
  }

  /* ---------------------------------------------------------------- 13, 23 · parti */
  function partiKart() {
    var el = document.getElementById('onpParti'); if (!el) return; stil();
    el.innerHTML = '<div class="kart"><h2>Üye hareketleri</h2><p class="alt">Son 30 günde partine kimler katıldı, kimler ayrıldı.</p><button class="btn ikinci" data-onp="uyeler">Giren ve ayrılanları gör</button><div id="onpGece"></div></div>';
    rpc('parti_gece_durum').then(function (v) { var k = document.getElementById('onpGece'); if (k && v) k.innerHTML = geceHtml(v); }, function () {});
  }
  var ss = function (n) { return (n < 10 ? '0' : '') + n + '.00'; };
  function geceHtml(v) {
    var ne = v.acik ? 'Her gece ' + ss(v.bas) + ' ile ' + ss(v.bit) + ' arasında yalnız genel başkan, yardımcıları ve sözcü yazar.' : 'Kapalı. Parti sohbetine her saat yazılabilir.';
    return '<h2 style="margin-top:16px">Parti sohbetinde gece kilidi</h2><p class="alt">' + ne + '</p>' + (v.yetkili ? '<button class="btn ikinci" data-onp="gece" data-a="' + (v.acik ? 1 : 0) + '" data-b="' + v.bas + '" data-c="' + v.bit + '">Kilidi ayarla</button>' : '');
  }
  function geceAyar(b) {
    var ops = function (sec) { var h = ''; for (var i = 0; i < 24; i++) h += '<option value="' + i + '"' + (i === +sec ? ' selected' : '') + '>' + ss(i) + '</option>'; return h; }, acik = b.getAttribute('data-a') === '1';
    var m = pencere('<h3 style="font-size:19px;font-weight:800">Gece kilidi</h3><p class="alt">Kilitliyken mesajlar okunur ama yazılmaz. En çok 10 saat sürebilir. Kurultay ve parti seçimi günlerinde kilit çalışmaz.</p>' +
      '<div class="onp-saat"><label>Başlangıç<select id="onpB">' + ops(b.getAttribute('data-b')) + '</select></label><label>Bitiş<select id="onpC">' + ops(b.getAttribute('data-c')) + '</select></label></div>' +
      '<button class="btn altin" id="onpAc">' + (acik ? 'Saatleri kaydet' : 'Kilidi aç') + '</button>' + (acik ? '<button class="btn ikinci" id="onpKp">Kilidi kaldır</button>' : ''));
    var yap = function (ac, d) { d.disabled = true; rpc('parti_gece_ayar', { p_acik: ac, p_bas: +m.querySelector('#onpB').value, p_bit: +m.querySelector('#onpC').value }).then(function (v) { kapat(); tst(ac ? 'Gece kilidi ayarlandı.' : 'Gece kilidi kaldırıldı.'); var k = document.getElementById('onpGece'); if (k) k.innerHTML = geceHtml(v); }, function (x) { d.disabled = false; tst(hata(x), true); }); };
    m.querySelector('#onpAc').onclick = function () { yap(true, this); }; var kp = m.querySelector('#onpKp'); if (kp) kp.onclick = function () { yap(false, this); };
  }
  function geceSohbet() {
    rpc('parti_gece_durum').then(function (v) {
      var y = document.querySelector('.shk-kanal #yazbar'); if (!v || !v.kilitli || v.muaf || !y) return;
      y.innerHTML = '<div class="shk-not"><span>Gece kilidi açık. Saat ' + esc(v.kilitli) + '’de yeniden yazabilirsin.</span></div>';
    }, function () {});
  }
  function uyeler() {
    stil(); ekran(function () {
      yukleniyor('Üye hareketleri');
      rpc('parti_uye_hareketleri').then(function (v) {
        var l = v.liste || [];
        iskelet('Üye hareketleri', '<div class="onp-sayi"><div><b class="onp-y">+' + say(v.katilan) + '</b><small>30 günde katılan</small></div><div><b class="onp-r">−' + say(v.ayrilan) + '</b><small>30 günde ayrılan</small></div></div>' +
          (l.length ? '<div class="kart"><p class="alt" style="margin:0 0 6px">Yazmak için adına dokun.</p>' + l.map(function (x) {
            var d = x.diger && (x.diger.ad || x.diger.kisa), alt = tar(x.zaman) + (x.pasif ? ' · 7 gün girmedi' : x.giris ? (d ? ' · ' + d + ' partisinden geldi' : '') : d ? ' · ' + d + ' partisine geçti' : '');
            return '<button type="button" class="onp-s" data-onp="yaz" data-kad="' + esc(x.kad) + '">' + yuz(x.kad) + '<span><b>' + esc(x.kad) + '</b><small>' + esc(alt) + '</small></span><em class="' + (x.giris ? 'onp-y">Katıldı' : x.pasif ? 'onp-g">Pasif düştü' : 'onp-r">Ayrıldı') + '</em></button>';
          }).join('') + '</div>' : '<div class="bos">Son 30 günde giren ya da ayrılan olmadı.</div>'), { geri: true });
        tazele(document.getElementById('icerik'));
      }, function (x) { iskelet('Üye hareketleri', '<div class="bos">' + esc(hata(x)) + '</div>', { geri: true }); });
    });
  }

  /* ---------------------------------------------------------------- 21, 22 · il başkanı istifası ve teklifi */
  function istifa(b) {
    var il = b.getAttribute('data-il'), sec = b.getAttribute('data-st') === 'secilmis';
    var m = pencere('<h3 style="font-size:19px;font-weight:800">İstifa etmek istiyor musun?</h3><p class="alt">' + esc(il) + ' İl Başkanlığı görevin hemen biter. Partide üye olarak kalırsın.' + (sec ? ' Seçimle geldiğin için yeni il kongresi açılır.' : '') + ' Aynı ile 24 saat geçmeden yeniden önerilemezsin.</p>' +
      '<div class="alan"><label for="onpNot">Veda notu (isteğe bağlı)</label><input id="onpNot" maxlength="200" autocomplete="off"></div><button class="btn tehlike" id="onpIs">İstifa et</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelector('#onpIs').onclick = function () { var d = this; d.disabled = true; rpc('il_baskan_istifa', { p_not: m.querySelector('#onpNot').value.trim() || null }).then(function () { kapat(); tst('İstifan genel merkeze iletildi.'); try { geriGit(); } catch (_) {} }, function (x) { d.disabled = false; tst(hata(x), true); }); };
  }
  function teklifler(l) {
    return l.length ? l.map(function (x) {
      return '<div class="onp-k"><h3>' + esc(x.il) + ' İl Başkanlığı</h3><p>' + esc(x.parti) + ' adına ' + esc(x.eden || 'genel merkez') + ' teklif ediyor. Cevap için ' + kalan(x.son) + ' kaldı.</p>' +
        (x.dusecek ? '<div class="onp-uy">Kabul edersen şu görevin biter: <b>' + esc(x.dusecek) + '</b></div>' : '') +
        '<div class="onp-iki"><button type="button" class="btn altin" data-onp="ilYanit" data-id="' + (+x.id) + '" data-y="1">Kabul et</button><button type="button" class="btn ikinci" data-onp="ilYanit" data-id="' + (+x.id) + '" data-y="0">Reddet</button></div></div>';
    }).join('') : '<div class="bos">Bekleyen görev teklifin yok.</div>';
  }
  function teklif() {
    stil(); ekran(function () { yukleniyor('Görev teklifi'); rpc('il_baskan_tekliflerim').then(function (l) { iskelet('Görev teklifi', '<div id="onpTek">' + teklifler(l || []) + '</div>', { geri: true }); }, function (x) { iskelet('Görev teklifi', '<div class="bos">' + esc(hata(x)) + '</div>', { geri: true }); }); });
  }
  function teklifKart(yer) { rpc('il_baskan_tekliflerim').then(function (l) { if (!l || !l.length || !yer.isConnected || document.getElementById('onpTek')) return; stil(); var d = document.createElement('div'); d.id = 'onpTek'; d.innerHTML = teklifler(l); yer.insertBefore(d, yer.firstChild); }, function () {}); }

  /* ---------------------------------------------------------------- 16 · takipçi çıkarma */
  function takipciDugme(sahip, kad) { if (String(sahip) !== String(ben().kad)) return ''; stil(); return '<button type="button" class="onp-tk" data-onp="takipci" data-kad="' + esc(kad) + '">Takipçilerimden çıkar</button>'; }
  function takipci(b) {
    var kad = b.getAttribute('data-kad'), m = pencere('<h3 style="font-size:19px;font-weight:800">' + esc(kad) + ' takipçilerinden çıksın mı?</h3><p class="alt">Kendisine bildirim gitmez.</p><button class="btn altin" data-c="0">Çıkar</button><button class="btn ikinci" data-c="1">Çıkar, bir daha takip edemesin</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelectorAll('[data-c]').forEach(function (d) { d.onclick = function () { d.disabled = true; rpc('kursu_takipci_cikar', { p_kad: kad, p_yasak: d.getAttribute('data-c') === '1' }).then(function () { kapat(); tst(kad + ' takipçilerinden çıkarıldı.'); var s = b.previousElementSibling; if (s) s.remove(); b.remove(); }, function (x) { d.disabled = false; tst(hata(x), true); }); }; });
  }

  /* ---------------------------------------------------------------- 17 · kartını başkasının gözünden gör */
  var GOZ = 0;
  function goz() { GOZ = Date.now(); oyuncuKart(ben().kad); }
  function gozKart(k, m) {
    if (!GOZ || Date.now() - GOZ > 15000 || !k || !k.ben) return k; GOZ = 0; stil();
    m.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('button,a,[onclick]'); if (!b || /^Kapat$/.test(b.textContent.trim()) || !m.contains(b) || b === m) return;
      ev.preventDefault(); ev.stopImmediatePropagation(); tst('Bu yalnız görünüm, işlem yapılmaz.');
    }, true);
    var bek = setInterval(function () { var mo = m.querySelector('.modal'), t = mo && mo.querySelector('.tutamak'); if (!m.isConnected) return clearInterval(bek); if (!t) return; clearInterval(bek); t.insertAdjacentHTML('afterend', '<div class="onp-k" style="margin-top:8px"><p style="margin:0">Kartına şu an başka bir oyuncu gibi bakıyorsun. Paran ve özel bilgilerin burada görünmez.</p></div>'); }, 60);
    return Object.assign({}, k, { ben: false, takip_ediyorum: k.takip_ediyorum === undefined ? false : k.takip_ediyorum });
  }

  /* ---------------------------------------------------------------- 1 · Yönetime Yaz: soru yazarken rehber */
  var rz = 0;
  function rehber() {
    var y = document.getElementById('yyRehber'), ta = document.getElementById('yyMetin'); if (!y || !ta) return; stil();
    var on = document.querySelector('#yyKonular .on'), konu = on && on.getAttribute('data-k'), q = ta.value.trim();
    var l = window.SO_YARDIM && (!konu || konu === 'soru' || konu === 'hesap' || konu === 'diger') && q.length >= 6 ? SO_YARDIM.ara(q, 3) : [];
    var h = l.length ? '<div class="onp-k onp-rh"><b>Cevabın burada olabilir</b>' + l.map(function (x) { return '<button type="button" class="onp-s" data-onp="rehber" data-id="' + esc(x.id) + '"><span><b style="white-space:normal">' + esc(x.s) + '</b></span><em>Aç</em></button>'; }).join('') + '<p>Aradığın burada yoksa talebini yine gönderebilirsin.</p></div>' : '';
    if (y._h !== h) { y._h = h; y.innerHTML = h; }
  }
  document.addEventListener('input', function (ev) { if (ev.target && ev.target.id === 'yyMetin') { clearTimeout(rz); rz = setTimeout(rehber, 250); } });
  document.addEventListener('click', function (ev) { if (ev.target.closest && ev.target.closest('#yyKonular')) setTimeout(rehber, 60); });

  /* ---------------------------------------------------------------- 39 · eski dava arama */
  function davaAraHtml() { stil(); return '<div class="kart"><b>Eski dava ara</b><p class="kucuk" style="margin-top:4px">Listede son davalar durur. Daha eskisi için dosya numarası ya da taraflardan birinin adını yaz.</p><form class="onp-ara" data-onp-dava><input class="yy-girdi" type="search" enterkeyhint="search" autocomplete="off" autocapitalize="off" maxlength="40" placeholder="Örneğin 371" aria-label="Dosya numarası ya da oyuncu adı"><button class="btn" type="submit">Ara</button></form><div class="onp-dv"></div></div>'; }
  document.addEventListener('submit', function (ev) {
    var f = ev.target; if (!f || !f.hasAttribute || !f.hasAttribute('data-onp-dava')) return; ev.preventDefault();
    var y = f.parentElement.querySelector('.onp-dv'), q = f.querySelector('input').value.trim(), d = f.querySelector('button'); if (!q) return; d.disabled = true; y.innerHTML = '<p class="kucuk" style="margin-top:10px">Aranıyor…</p>';
    rpc('adliye_dava_ara', { p_q: q }).then(function (l) { d.disabled = false; y.innerHTML = l && l.length ? l.map(function (x) { return '<div style="margin-top:10px">' + adlDavaKart(x) + '</div>'; }).join('') : '<p class="kucuk" style="margin-top:10px">Bu arama için dava bulunamadı.</p>'; }, function (x) { d.disabled = false; y.innerHTML = '<p class="kucuk" style="margin-top:10px">' + esc(hata(x)) + '</p>'; });
  });

  /* ---------------------------------------------------------------- 7 · taşınma karşılaştırması */
  function tasi(id) {
    var m = pencere('<h3 style="font-size:19px;font-weight:800">Bütün iller</h3><div id="onpTl"><p class="alt">81 il hesaplanıyor…</p></div>'), y = m.querySelector('#onpTl'), sira = 'net';
    rpc('pazar_tasi_iller', { p_sirket: id }).then(function (v) {
      var ciz = function () {
        var l = v.liste.slice().sort(function (a, b) { return sira === 'net' ? b.net - a.net : a.rakip - b.rakip || b.net - a.net; });
        y.innerHTML = '<p class="alt">Şirketinin türünde kaç rakip var ve haftada ne kazanırsın. Tahmindir, söz değildir; taşınınca markanın yüzde 60’ı erir, hesap buna göre yapıldı.</p><div class="onp-iki"><button type="button" class="btn ' + (sira === 'net' ? 'altin' : 'ikinci') + '" data-s="net">Kazanca göre</button><button type="button" class="btn ' + (sira === 'net' ? 'ikinci' : 'altin') + '" data-s="rakip">Rakibe göre</button></div><div style="margin-top:8px">' +
          l.map(function (x) { return '<button type="button" class="onp-s" data-il="' + x.il + '"' + (x.il === v.il ? ' disabled' : '') + '><span><b>' + esc(x.ad) + (x.il === v.il ? ' · şimdi buradasın' : '') + '</b><small>' + (x.rakip ? x.rakip + ' rakip' : 'Rakip yok') + '</small></span><em class="' + (x.net < 0 ? 'onp-r' : 'onp-y') + '">' + tl(x.net) + '</em></button>'; }).join('') + '</div>';
      };
      ciz(); y.onclick = function (ev) {
        var s = ev.target.closest('[data-s]'), i = ev.target.closest('[data-il]'); if (s) { sira = s.getAttribute('data-s'); ciz(); return; } if (!i) return;
        var sec = document.getElementById('pzTasiIl'), ad = i.querySelector('b').textContent; if (sec) sec.value = i.getAttribute('data-il'); kapat(); tst(ad + ' seçildi. Taşımak için “Şirketi taşı”ya bas, bedeli ' + tl(v.bedel) + '.');
      };
    }, function (x) { y.innerHTML = '<div class="bos">' + esc(hata(x)) + '</div>'; });
  }

  /* ---------------------------------------------------------------- 57 · kitabı kimler almış */
  function kitap(id) {
    var m = pencere('<div id="onpKt"><p class="alt">Yükleniyor…</p></div>'), y = m.querySelector('#onpKt');
    rpc('kitap_satis_dokum', { p_id: id }).then(function (v) {
      var top = v.oyuncu + v.npc, kv = function (a, b) { return '<div class="kv"><span class="k">' + a + '</span><span class="v">' + b + '</span></div>'; };
      y.innerHTML = '<h3 style="font-size:19px;font-weight:800">' + esc(v.baslik) + '</h3><div class="kart" style="margin-top:12px"><h2>Bugün</h2>' + kv('Oyuncular', say(v.bugun_oyuncu) + ' kitap') + kv('NPC okurlar', say(v.bugun_npc) + ' kitap') + kv('Telif', tl(v.bugun_telif)) + '</div>' +
        '<div class="kart"><h2>Toplam ' + say(top) + ' kitap</h2><div class="onp-cub" role="img" aria-label="Oyuncuların payı yüzde ' + (top ? Math.round(v.oyuncu / top * 100) : 0) + '"><i style="width:' + (top ? v.oyuncu / top * 100 : 0) + '%"></i></div>' + kv('Oyuncular', say(v.oyuncu)) + kv('NPC okurlar', say(v.npc)) + kv('Telif', tl(v.telif)) + '</div><p class="kucuk">Alan oyuncuların adı görünmez, yalnız sayısı yazar.</p><button class="btn ikinci" onclick="modalKapat()">Kapat</button>';
    }, function (x) { y.innerHTML = '<div class="bos">' + esc(hata(x)) + '</div>'; });
  }

  /* ================================================================ PAKET 2 · EKONOMİ (sql/zz_20261231_oneri_paketi_2.sql) */
  function sayfa(ad, f, h) { stil(); ekran(function () { yukleniyor(ad); f().then(function (v) { iskelet(ad, '<div id="onpSy">' + h(v) + '</div>', { geri: true }); tazele(document.getElementById('icerik')); }, function (x) { iskelet(ad, '<div class="bos">' + esc(hata(x)) + '</div>', { geri: true }); }); }); }
  function yerine(h) { var y = document.getElementById('onpSy'); if (y) { y.innerHTML = h; tazele(y); } }
  var kv = function (a, b) { return '<div class="kv"><span class="k">' + a + '</span><span class="v">' + b + '</span></div>'; };
  var yz = function (n) { return '%' + (Math.round(+n * 100) / 100).toLocaleString('tr-TR'); };

  /* 4 · gelen para */
  function paraHtml(v, kisa) {
    var h = (v.gelen || []).map(function (x) {
      return '<div class="onp-k"><h3>' + esc(x.ad || x.kim) + ' sana ' + tl(x.tutar) + ' gönderdi</h3><p>' + (x.not ? '“' + esc(x.not) + '”<br>' : '') + 'Cevap için ' + kalan(x.son) + ' var. Cevap vermezsen para geri döner.</p>' +
        '<div class="onp-iki"><button type="button" class="btn altin" data-onp="para" data-id="' + (+x.id) + '" data-y="1">Kabul et</button><button type="button" class="btn ikinci" data-onp="para" data-id="' + (+x.id) + '" data-y="0">Geri gönder</button></div></div>';
    }).join('');
    if (kisa) return h;
    var g = v.giden || [], DR = { bekliyor: ['onp-g', 'Bekliyor'], kabul: ['onp-y', 'Kabul edildi'], ret: ['onp-r', 'Geri gönderdi'], doldu: ['onp-r', 'Süre doldu'] };
    return (h || '<div class="bos">Cevap bekleyen paran yok.</div>') + (g.length ? '<div class="kart"><h2>Senin gönderdiklerin</h2>' + g.map(function (x) { var d = DR[x.durum]; return '<div class="onp-s" style="cursor:default"><span><b>' + esc(x.kim) + '</b><small>' + tl(x.tutar) + ' · ' + tar(x.zaman) + '</small></span><em class="' + d[0] + '">' + d[1] + '</em></div>'; }).join('') + '</div>' : '') +
      '<p class="kucuk" style="padding:0 4px">' + tl(v.esik) + ' ve üstü para, alan kabul edince geçer. Maaş, satış, kira ve kâr payı bu kurala girmez.</p>';
  }
  function gelenPara() { sayfa('Gelen para', function () { return rpc('gelen_paralarim'); }, paraHtml); }
  function paraKart() { var no = D._ekranNo; rpc('gelen_paralarim').then(function (v) { var ic = document.getElementById('icerik'); if (!v || !(v.gelen || []).length || !ic || no !== D._ekranNo || document.getElementById('onpPara')) return; stil(); var d = document.createElement('div'); d.id = 'onpPara'; d.innerHTML = paraHtml(v, true); ic.insertBefore(d, ic.firstChild); }, function () {}); }
  try { if (typeof bankaEkrani === 'function') { var eskiBanka = bankaEkrani; window.bankaEkrani = bankaEkrani = async function () { var r = await eskiBanka.apply(this, arguments); paraKart(); return r; }; } } catch (_) {}

  /* 5, 6 · pay artışı ve sermaye azaltma (Şirketlerim › Para) */
  function payYer(id) { stil(); setTimeout(function () { payYukle(id); }, 30); return '<div id="onpPay" data-s="' + (+id) + '"></div>'; }
  function payYukle(id) { rpc('pay_artis_bilgi', { p_sirket: id }).then(function (v) { payCiz(id, v); }, function () {}); }
  function payCiz(id, v) {
    var y = document.getElementById('onpPay'); if (!y || +y.getAttribute('data-s') !== +id) return; var h = '', a = v.acik, z = v.azalt || {};
    if (a) h += '<div class="kart"><h2>Oylanan pay artışı</h2><p class="alt">' + esc(a.kim) + ' kasaya ' + tl(a.tutar) + ' koyup payını ' + yz(a.yeni_pay) + ' yapmak istiyor. Kalan süre ' + kalan(a.bit) + '.</p>' + (a.benim ? '<p class="alt">Öteki ortakların cevabı bekleniyor. Kabul etmezlerse paran cüzdanına döner.</p>' :
      '<p class="alt">Kabul edersen öteki ortakların payı aynı oranda küçülür, şirkete para girer.' + (a.oyum != null ? ' Oyun: ' + (a.oyum ? 'kabul' : 'ret') + '.' : '') + '</p><div class="onp-iki"><button class="btn altin" data-onp="payOy" data-id="' + a.id + '" data-s="' + id + '" data-y="1">Kabul</button><button class="btn ikinci" data-onp="payOy" data-id="' + a.id + '" data-s="' + id + '" data-y="0">Ret</button></div>') + '</div>';
    else if (v.olur) h += '<div class="kart"><h2>Para koy, payın büyüsün</h2><p class="alt">Ortaklarına sorulur. 48 saat içinde öteki ortakların paylarının yarısından fazlası kabul ederse payın büyür, etmezse paran cüzdanına döner.</p>' + kv('Payın', yz(v.pay)) + kv('Şirketin değeri', tl(v.deger)) +
      '<div class="alan"><label for="onpPt">Koyacağın para (₺)</label><input id="onpPt" type="number" inputmode="numeric" min="10000" step="1000" data-d="' + (+v.deger) + '" data-p="' + (+v.pay) + '"></div><p class="kucuk" id="onpPy" aria-live="polite">En az 10.000 ₺.</p><button class="btn altin" data-onp="payAc" data-s="' + id + '">Ortaklara sor</button></div>';
    h += '<div class="kart"><h2>Sermayeyi azalt</h2><p class="alt">Şirkete konan fazla para, ortaklara payları oranında vergisiz geri döner. Genel kurul kararı gerekir, para karardan 48 saat sonra ödenir.</p>' + kv('Sermaye', tl(z.sermaye)) + kv('Kasa', tl(z.kasa)) +
      (v.iade ? kv('Ödenecek', tl(v.iade.tutar) + ', ' + tar(v.iade.odeme)) : z.engel ? '<p class="alt">' + esc(z.engel) + '</p>' : kv('En çok', tl(z.en_cok)) + '<div class="onp-uy">Sermaye küçülünce şirketin satış ve kazanç tavanı da küçülür.</div><div class="alan"><label for="onpAz">Azaltılacak tutar (₺)</label><input id="onpAz" type="number" inputmode="numeric" min="10000" max="' + (+z.en_cok) + '" step="1000"></div><button class="btn ikinci" data-onp="azalt" data-s="' + id + '">Genel kurula sun</button>') + '</div>';
    y.innerHTML = h;
  }
  document.addEventListener('input', function (ev) { var i = ev.target; if (!i || i.id !== 'onpPt') return; var y = document.getElementById('onpPy'), m = +i.value, d = Math.max(10000, +i.dataset.d), p = +i.dataset.p; if (y) y.textContent = m >= 10000 ? 'Payın yaklaşık ' + yz(p) + ' iken ' + yz((p / 100 * d + m) / (d + m) * 100) + ' olur.' : 'En az 10.000 ₺.'; });

  /* 26 · dernekten partiye yardım */
  function dernekHtml(v, id) {
    var h = '';
    if (v.kurul) h += '<div class="kart"><h2>Yardım öner</h2><p class="alt">Yönetim kurulunun çoğunluğu kabul edince para parti kasasına geçer. Haftada kasanın en çok yüzde 10’u ve en çok 50.000 ₺. Yardım Gündem’de ve parti defterinde görünür.</p>' + (v.engel ? '<div class="onp-uy">' + esc(v.engel) + '</div>' : kv('Bu hafta kalan', tl(v.kalan)) +
      '<div class="alan"><label for="onpDp">Parti</label><select id="onpDp">' + (v.partiler || []).map(function (p) { return '<option value="' + (+p.id) + '">' + esc(p.kisa + ' · ' + p.ad) + '</option>'; }).join('') + '</select></div><div class="alan"><label for="onpDt">Tutar (₺)</label><input id="onpDt" type="number" inputmode="numeric" min="1000" step="500"></div><button class="btn altin" data-onp="derOner" data-d="' + id + '">Kurula sun</button>') + '</div>';
    return h + ((v.liste || []).length ? '<div class="kart"><h2>Yardımlar</h2>' + v.liste.map(function (x) {
      return '<div class="onp-s" style="cursor:default;flex-wrap:wrap"><span><b>' + esc(x.parti) + ' · ' + tl(x.tutar) + '</b><small>' + esc(x.oneren || '') + ' önerdi, ' + tar(x.zaman) + (x.durum === 'acik' ? ' · ' + x.evet + ' / ' + x.kurul + ' kabul, ' + kalan(x.bit) + ' kaldı' : x.sonuc ? ' · ' + esc(x.sonuc) : '') + '</small></span><em class="' + (x.durum === 'kabul' ? 'onp-y">Yapıldı' : x.durum === 'ret' ? 'onp-r">Olmadı' : 'onp-g">Oylanıyor') + '</em>' +
        (x.durum === 'acik' && v.kurul && x.oyum == null ? '<div class="onp-iki" style="width:100%;margin:0 0 6px"><button class="btn altin" data-onp="derOy" data-d="' + id + '" data-id="' + x.id + '" data-y="1">Kabul</button><button class="btn ikinci" data-onp="derOy" data-d="' + id + '" data-id="' + x.id + '" data-y="0">Ret</button></div>' : '') + '</div>'; }).join('') + '</div>' : '<div class="bos">Bu dernek henüz bir partiye yardım yapmadı.</div>');
  }
  function dernek(id) { sayfa('Partiye yardım', function () { return rpc('dernek_yardim_durum', { p_dernek: id }); }, function (v) { return dernekHtml(v, id); }); }

  /* 31 · miting otobüsü ihaleleri */
  function otobusHtml(v, id) {
    return '<div class="kart"><h2>Nasıl işler?</h2><p class="alt">Partiler miting otobüsü kaldırınca 30 dakika teklif toplanır, en ucuz teklif kazanır. Para miting başlayınca kasana geçer. Bu hafta daha ' + tl(v.kalan) + ' kazanabilirsin.</p></div>' +
      ((v.acik || []).length ? v.acik.map(function (x) { return '<div class="onp-k"><h3>' + esc(x.nereden) + ' → ' + esc(x.nereye) + '</h3><p>' + esc(x.parti || 'Bağımsız aday') + ' mitingi, ' + x.adet + ' otobüs. En çok ' + tl(x.tavan) + '. ' + (x.teklif ? x.teklif + ' teklif var, ' : 'Henüz teklif yok, ') + kalan(x.bit) + ' kaldı.</p>' + (x.iliskili ? '<div class="onp-uy">Ortaklarından biri bu partinin yönetiminde olduğu için teklif veremezsin.</div>' :
        '<div class="onp-ara"><input type="number" inputmode="numeric" class="yy-girdi" aria-label="Teklifin (₺)" placeholder="Teklifin (₺)" min="100" max="' + x.tavan + '" value="' + (x.benim ? +x.benim : '') + '"><button class="btn" data-onp="otTeklif" data-s="' + id + '" data-id="' + x.id + '">' + (x.benim ? 'Değiştir' : 'Teklif ver') + '</button></div>') + '</div>'; }).join('') : '<div class="bos">Şu an açık ihale yok. Yeni ihale açılınca bildirim gelir.</div>') +
      ((v.kazanilan || []).length ? '<div class="kart"><h2>Kazandıkların</h2>' + v.kazanilan.map(function (x) { return kv(esc(x.nereden) + ' → ' + esc(x.nereye), tl(x.fiyat) + (x.odendi ? '' : ', miting başlayınca')); }).join('') + '</div>' : '');
  }
  function otobus(id) { sayfa('Miting otobüsü', function () { return rpc('otobus_ihaleler', { p_sirket: id }); }, function (v) { return otobusHtml(v, id); }); }

  /* 52 · reyting geliri */
  function tvKazanc() {
    rpc('tv_reyting_kazanc').then(function (v) {
      var y = document.getElementById('onpTv'); if (!y || !v) return; stil(); var l = (v.bu_hafta || []).slice(0, 8), sat = function (x) { return '<div class="onp-s" style="cursor:default"><span><b>' + (x.sira ? x.sira + '. ' : '') + esc(x.ad) + '</b><small>' + say(x.gecerli) + ' geçerli izlenme</small></span><em class="onp-y">' + tl(x.tutar) + '</em></div>'; };
      y.innerHTML = '<section class="kart"><h2>Reyting geliri</h2><p class="alt">En az 3 dakika izleyen her oyuncu kanala 150 ₺ kazandırır. Haftanın ilk beş kanalı üstüne 60, 40, 25, 15 ve 10 bin ₺ alır. Para pazartesi 12.00’de kanal kasasına yatar.</p>' + (l.length ? '<h3 style="font-size:16px;margin:12px 0 0">Bu hafta şimdiye kadar</h3>' + l.map(sat).join('') : '<p class="alt">Bu hafta henüz geçerli izlenme yok.</p>') +
        ((v.son || []).length ? '<details style="margin-top:8px"><summary style="min-height:44px;display:flex;align-items:center;cursor:pointer;font-weight:700">Son ödeme</summary>' + v.son.map(sat).join('') + '</details>' : '') + '<p class="kucuk">Sahip, sunucu, konuklar ve aynı cihazdaki hesaplar sayılmaz. İlk beş için en az 20 geçerli izlenme gerekir, bir kanal haftada en çok 150.000 ₺ alır.</p></section>';
    }, function () {});
  }

  /* 63 · ajansın kendi araştırması */
  function ajansYer(id) { stil(); setTimeout(function () { ajansYukle(id); }, 30); return '<div id="onpAj" data-s="' + (+id) + '"></div>'; }
  function ajansYukle(id) {
    rpc('ajans_kendi_bilgi', { p_sirket: id }).then(function (v) {
      var y = document.getElementById('onpAj'); if (!y || !v) return;
      y.innerHTML = '<div class="kart"><h2>Kendi araştırman</h2><p class="alt">Sipariş beklemeden anket yap ve yayımla. Bedeli şirket kasasından çıkar, marka puanı kazandırmaz, yayımlanınca “kendi araştırması” yazar.</p>' + (v.kalan ? '<button class="btn altin" data-onp="ajKendi" data-s="' + id + '" data-il="' + (+v.il_id) + '">' + esc(v.il_ad) + ' anketi, ' + tl(v.il) + '</button><button class="btn ikinci" data-onp="ajKendi" data-s="' + id + '" data-il="">Türkiye anketi, ' + tl(v.turkiye) + '</button><p class="kucuk">Bu hafta ' + v.kalan + ' hakkın var.</p>' : '<p class="alt">Bu haftaki 2 hakkını kullandın.</p>') +
        (v.liste || []).map(function (x) { var p = x.sonuc && x.sonuc.partiler || []; return '<div class="onp-s" style="cursor:default"><span><b>' + esc(x.il) + '</b><small>' + (x.durum === 'yayinda' ? x.katilim + ' katılımcı, ' + kalan(x.bit) + ' kaldı' : p.slice(0, 3).map(function (q) { return esc(q.kisa) + ' ' + yz(q.yuzde); }).join(', ') || 'Katılım olmadı') + '</small></span>' + (x.durum === 'bitti' && !x.yayimlandi ? '<button class="btn" style="width:auto;margin:0;min-height:44px;padding:0 14px" data-onp="ajYayin" data-s="' + id + '" data-id="' + x.id + '">Yayımla</button>' : '<em class="onp-g">' + (x.yayimlandi ? 'Yayımlandı' : 'Sürüyor') + '</em>') + '</div>'; }).join('') + '</div>';
    }, function () {});
  }

  /* 64 · ev kiralama */
  var evIl = null;
  function evHtml(v) {
    var h = '<p class="kucuk" style="padding:0 4px 10px">Kirada oturanın günlük geçim masrafı yüzde 20 azalır, kartında oturduğu il yazar. Kira haftalık ve peşindir.</p>';
    h += v.evim ? '<div class="onp-k"><h3>Evin ' + esc(v.evim.il) + ' ilinde</h3><p>Haftalık kira ' + tl(v.evim.kira) + ', ev sahibi ' + esc(v.evim.sahip) + '. Sıradaki ödeme ' + tar(v.evim.sonraki) + '.' + (v.evim.kacirilan ? ' <b class="onp-r">Son kiran ödenemedi, cüzdanına para koy.</b>' : '') + '</p><button class="btn ikinci" data-onp="evBirak" data-id="' + v.evim.id + '">Evden çık</button></div>' : '';
    h += '<div class="kart"><h2>Kiralık evler</h2><div class="alan"><label for="onpEvIl">İl</label><select id="onpEvIl">' + '<option value="' + v.il + '">' + esc(v.il_ad) + '</option>' + (v.iller || []).filter(function (x) { return +x.id !== +v.il; }).map(function (x) { return '<option value="' + x.id + '">' + esc(x.ad) + ' (' + x.n + ')</option>'; }).join('') + '</select></div>' +
      ((v.ilanlar || []).length ? v.ilanlar.map(function (x) { return '<div class="onp-s" style="cursor:default"><span><b>' + tl(x.kira) + ' / hafta</b><small>' + esc(x.yapi) + ', ' + x.m2 + ' m², ' + esc(x.sahip) + '</small></span>' + (x.benim ? '<em class="onp-g">Senin</em>' : '<button class="btn" style="width:auto;margin:0;min-height:44px;padding:0 14px" data-onp="evTut" data-id="' + x.id + '" data-k="' + x.kira + '"' + (v.evim ? ' disabled' : '') + '>Kirala</button>') + '</div>'; }).join('') : '<p class="alt">Bu ilde kiralık ev yok.' + ((v.iller || []).length ? ' Başka bir il seç.' : '') + '</p>') + '</div>';
    return h + ((v.dairelerim || []).length ? '<div class="kart"><h2>Dairelerim</h2>' + v.dairelerim.map(function (x) {
      var s = x.sozlesme; return '<div class="onp-s" style="cursor:default;flex-wrap:wrap"><span><b>' + esc(x.il) + ' · ' + esc(x.yapi) + '</b><small>' + (s ? 'Kiracın ' + esc(s.kiraci) + ', haftalık ' + tl(s.kira) + ', sıradaki ' + tar(s.sonraki) : x.ilan ? 'İlanda, haftalık ' + tl(x.ilan) : 'Kendiliğinden kira getiriyor') + '</small></span>' +
        (s ? '<button class="btn ikinci" style="width:auto;margin:0;min-height:44px;padding:0 14px" data-onp="evBirak" data-id="' + s.id + '">Bitir</button>' : '<button class="btn ikinci" style="width:auto;margin:0;min-height:44px;padding:0 14px" data-onp="evIlan" data-id="' + x.id + '" data-o="' + x.olagan + '" data-k="' + (x.ilan || '') + '">' + (x.ilan ? 'İlanı değiştir' : 'İlana koy') + '</button>') + '</div>'; }).join('') + '</div>' : '');
  }
  function ev() { sayfa('Kiralık evler', function () { return rpc('daire_kira_panel', evIl ? { p_il: evIl } : {}); }, evHtml); }
  document.addEventListener('change', function (ev2) { var i = ev2.target; if (!i || i.id !== 'onpEvIl') return; evIl = +i.value; rpc('daire_kira_panel', { p_il: evIl }).then(function (v) { yerine(evHtml(v)); }, function (x) { tst(hata(x), true); }); });
  function evIlan(b) {
    var o = +b.getAttribute('data-o'), k = b.getAttribute('data-k'), id = +b.getAttribute('data-id'), en = Math.ceil(o * .7), ust = Math.floor(o * 1.3);
    var m = pencere('<h3 style="font-size:19px;font-weight:800">Daireni ilana koy</h3><p class="alt">Bu ilde olağan kira ' + tl(o) + '. Sen ' + tl(en) + ' ile ' + tl(ust) + ' arasında belirleyebilirsin. Kiradan yüzde 8 vergi kesilir.</p><div class="alan"><label for="onpEk">Haftalık kira (₺)</label><input id="onpEk" type="number" inputmode="numeric" min="' + en + '" max="' + ust + '" value="' + (k || Math.round(o)) + '"></div><button class="btn altin" id="onpEo">İlana koy</button>' + (k ? '<button class="btn ikinci" id="onpEs">İlanı kaldır</button>' : ''));
    var yap = function (v, d) { d.disabled = true; rpc('daire_ilan_ver', { p_daire: id, p_kira: v }).then(function (r) { kapat(); tst(v ? 'İlanın yayında.' : 'İlan kaldırıldı.'); yerine(evHtml(r)); }, function (x) { d.disabled = false; tst(hata(x), true); }); };
    m.querySelector('#onpEo').onclick = function () { yap(Math.round(+m.querySelector('#onpEk').value), this); }; var s = m.querySelector('#onpEs'); if (s) s.onclick = function () { yap(null, this); };
  }

  /* ================= PAKET 4 ================= */
  var gn = function (d) { try { return new Date(d + 'T12:00:00+03:00').toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long' }); } catch (_) { return ''; } };
  var aralik = function (a, b) { return a === b ? gn(a) : gn(a) + ' ile ' + gn(b) + ' arası'; };
  var cubuk = function (n, t, r) { return '<div style="height:12px;border-radius:6px;background:rgba(255,255,255,.1);overflow:hidden;margin:10px 0 6px"><div style="height:100%;border-radius:6px;background:' + (r || '#34C98A') + ';width:' + Math.max(2, Math.min(100, t ? n / t * 100 : 0)) + '%"></div></div>'; };
  var iki = function (a, b) { return '<div class="onp-iki">' + a + b + '</div>'; }, dg = function (ad, k, o, y) { return '<button type="button" class="btn ' + (y || 'altin') + '" data-onp="' + k + '"' + Object.keys(o || {}).map(function (x) { return ' data-' + x + '="' + esc(o[x]) + '"'; }).join('') + '>' + ad + '</button>'; };
  var alan = function (id, ad, ic) { return '<div class="alan"><label for="' + id + '">' + ad + '</label>' + ic + '</div>'; }, deg = function (id) { var x = document.getElementById(id); return x ? x.value : ''; };

  /* 33 · devam durumu ve mazeret */
  var MD = { bekliyor: ['onp-g', 'Bekliyor'], kabul: ['onp-y', 'Kabul edildi'], ret: ['onp-r', 'Kabul edilmedi'], geri: ['onp-g', 'Geri çekildi'] };
  function devamHtml(v) {
    var h = '';
    if (v.vekil) h += '<div class="onp-k"><h3>Son bir ayda ' + v.gunum + ' birleşime gelmedin</h3>' + cubuk(v.gunum, v.esik, v.gunum >= v.esik - 1 ? '#ff6b7d' : v.gunum >= v.esik - 2 ? '#F2B33D' : '#34C98A') + '<p>' + v.esik + ' olunca devamsızlık dosyan açılır. Genel Kurul her akşam 21.00’de toplanır.</p></div>';
    if ((v.bekleyen || []).length) h += '<div class="kart"><h2>Karar bekleyen mazeretler</h2>' + v.bekleyen.map(function (x) { return '<div style="padding:12px 0;border-top:1px solid rgba(255,255,255,.09)"><b style="font-size:16px">' + esc(x.ad) + (x.kisa ? ' · ' + esc(x.kisa) : '') + '</b><p class="alt" style="overflow-wrap:anywhere">' + aralik(x.bas, x.bit) + '. ' + esc(x.sebep) + '</p><p class="kucuk">' + kalan(x.son) + ' içinde bakılmazsa kabul sayılır.</p>' + (x.ben ? '<p class="kucuk">Kendi mazeretine öteki Başkanlık üyeleri karar verir.</p>' : iki(dg('Kabul et', 'mazKarar', { id: x.id, y: 1 }), dg('Reddet', 'mazKarar', { id: x.id, y: 0 }, 'ikinci'))) + '</div>'; }).join('') + '</div>';
    if (v.liste) h += '<div class="kart"><h2>' + (v.baskan ? 'Gelmeyen vekiller' : 'Grubunda gelmeyenler') + '</h2>' + (v.liste.length ? v.liste.slice(0, 200).map(function (x) {
      return '<div class="onp-s" style="cursor:default"><span><b>' + esc(x.ad) + '</b><small>' + esc([x.il, x.kisa].filter(Boolean).join(' · ')) + (x.izin ? ' · mazeretli, ' + gn(x.izin) + ' dâhil' : x.son ? ' · son geliş ' + tar(x.son) : ' · hiç gelmedi') + '</small></span><em class="' + (x.izin ? 'onp-y">İzinli' : (x.gun >= v.esik - 1 ? 'onp-r' : 'onp-g') + '">' + x.gun + ' / ' + v.esik) + '</em></div>'; }).join('') +
      (v.hatirlatma ? '<p class="kucuk">Hatırlatma gönderildi. Yenisi ' + tar(v.hatirlatma) + ' sonrası gönderilir.</p>' : dg('Sınıra yaklaşanlara hatırlat', 'devHat', {})) : '<p class="alt">Herkes geliyor, liste boş.</p>') + '</div>';
    if (v.vekil) h += '<div class="kart"><h2>Mazeret bildir</h2><p class="alt">Mazeretin kabul edilirse o günler devamsızlık sayılmaz ve maaşından kesilmez. Bu ay ' + v.kalan + ' hakkın var, her biri en çok 3 gün.</p>' + (v.kalan > 0 ? alan('onpMs', 'Sebep', '<textarea id="onpMs" rows="3" maxlength="300" placeholder="Örnek: İki gün şehir dışındayım."></textarea>') + iki(alan('onpMb', 'Başlangıç', '<select id="onpMb">' + [0, 1, 2, 3, 4, 5, 6, 7].map(function (i) { var d = new Date(v.bugun + 'T12:00:00Z'); d.setUTCDate(d.getUTCDate() + i); var k = d.toISOString().slice(0, 10); return '<option value="' + k + '">' + (i === 0 ? 'Bugün' : i === 1 ? 'Yarın' : gn(k)) + '</option>'; }).join('') + '</select>'), alan('onpMg', 'Kaç gün?', '<select id="onpMg"><option value="1">1 gün</option><option value="2">2 gün</option><option value="3">3 gün</option></select>')) + dg('Başkanlığa gönder', 'mazVer', {}) : '') +
      (v.mazeretim || []).map(function (x) { var d = MD[x.durum]; return '<div class="onp-s" style="cursor:default"><span><b>' + aralik(x.bas, x.bit) + '</b><small style="overflow-wrap:anywhere">' + esc(x.sebep) + '</small></span><em class="' + d[0] + '">' + d[1] + '</em></div>' + (x.durum === 'bekliyor' ? dg('Geri çek', 'mazKarar', { id: x.id, y: 0 }, 'ikinci') : ''); }).join('') + '</div>';
    return h || '<div class="bos">Bu bölüm milletvekilleri içindir.</div>';
  }
  function devam() { sayfa('Devam durumu', function () { return rpc('devam_paneli'); }, devamHtml); }

  /* 44 · kardeş şehir */
  var kIl = null;
  function kardesHtml(v) {
    var k = v.kardes, h = '';
    if (v.kilit && v.baskan) h += '<div class="onp-uy" style="margin-bottom:12px">' + esc(v.kilit) + '</div>';
    if (k) {
      var gun = Math.max(0, Math.ceil((new Date(k.bit).getTime() - an()) / 864e5)), gec = Math.max(1, Math.floor((an() - new Date(k.bas).getTime()) / 864e5) + 1), p = k.proje, b = k.bulusma;
      h += '<div class="onp-k"><div style="display:grid;grid-template-columns:1fr auto 1fr;gap:10px;align-items:center;text-align:center"><div style="min-width:0"><h3 style="font-size:22px">' + esc(v.il_ad) + '</h3><p>' + esc(k.baskan || 'Başkan yok') + '</p></div><b style="font-size:26px;color:#F2B33D">+</b><div style="min-width:0"><h3 style="font-size:22px">' + esc(k.il_ad) + '</h3><p>' + esc(k.obaskan || 'Başkan yok') + '</p></div></div><p style="text-align:center">Kardeşliğin ' + gec + '. günü, ' + gun + ' gün kaldı</p></div>';
      if (k.surdur) h += '<div class="onp-k"><h3>Bu kardeşlik sürsün mü?</h3><p>Göreve yeni geldin. ' + tar(k.surdur) + ' tarihine kadar karar vermezsen kardeşlik biter.</p>' + iki(dg('Sürdür', 'kSurdur', { id: k.id, y: 1 }), dg('Bitir', 'kSurdur', { id: k.id, y: 0 }, 'ikinci')) + '</div>';
      if (p) { var t = +p.ben + +p.o; h += '<div class="kart"><h2>' + esc(p.ad) + '</h2>' + kv(esc(v.il_ad), tl(p.ben)) + kv(esc(k.il_ad), tl(p.o)) + cubuk(t, p.hedef) + '<p class="alt">%' + Math.floor(t / p.hedef * 100) + ' tamamlandı, bedeli ' + tl(p.hedef) + '. Bitince iki ilde de memnuniyet artar.</p>' + (v.yonet && !k.surdur ? (k.kalan >= 100 ? alan('onpKt', 'Katkın (₺)', '<input id="onpKt" type="number" inputmode="numeric" min="100" step="100" max="' + Math.min(k.kalan, p.hedef - t) + '">') + '<p class="kucuk">Şu an en çok ' + tl(Math.min(k.kalan, p.hedef - t)) + ' verebilirsin (ayda kasanın yüzde 5’i).</p>' + dg('Projeye katkı ver', 'kKatki', { id: p.id }) : '<p class="kucuk">Bu ay verebileceğin katkının sınırına ulaştın.</p>') : '') + '</div>'; }
      else if (v.yonet && !k.surdur) h += '<div class="kart"><h2>Ortak proje</h2>' + (k.yeni_proje ? '<p class="alt">Yeni proje ' + tar(k.yeni_proje) + ' sonrası açılabilir.</p>' : '<p class="alt">İki belediye birlikte öder, para yalnız projeye gider.</p>' + alan('onpPa', 'Projenin adı', '<input id="onpPa" maxlength="60" placeholder="Kadın üreticiler pazarı">') + alan('onpPh', 'Bedeli (₺)', '<input id="onpPh" type="number" inputmode="numeric" min="10000" max="1000000" step="1000" value="20000">') + dg('Projeyi aç', 'kProje', { id: k.id })) + '</div>';
      if (b) h += '<div class="kart"><h2>' + esc(b.baslik) + '</h2><p class="alt">' + esc(b.il) + ', ' + tar(b.bas) + '. ' + b.n + ' kişi katılıyor.</p>' + (k.hemsehri ? dg(b.ben ? 'Katılmaktan vazgeç' : 'Katılıyorum', 'kKatil', { id: b.id }, b.ben ? 'ikinci' : 'altin') : '') + '</div>';
      else if (v.yonet && !k.surdur && !k.bulusma_yeni) h += '<div class="kart"><h2>Halk buluşması düzenle</h2><p class="alt">İki ilin oyuncularına davet gider. Haftada bir yapılır.</p>' + alan('onpBb', 'Başlık', '<input id="onpBb" maxlength="80" placeholder="Kardeş şehirler buluşuyor">') + alan('onpBz', 'Gün ve saat', '<input id="onpBz" type="datetime-local">') + alan('onpBy', 'Nerede?', '<select id="onpBy"><option value="1">' + esc(v.il_ad) + '</option><option value="0">' + esc(k.il_ad) + '</option></select>') + dg('Davet gönder', 'kBulusma', { id: k.id }) + '</div>';
      if ((k.biten || []).length) h += '<div class="kart"><h2>Biten projeler</h2>' + k.biten.map(function (x) { return kv(esc(x.ad), tl(x.hedef)); }).join('') + '</div>';
      if (v.yonet && !k.surdur) h += dg('Kardeşliği bitir', 'kSurdur', { id: k.id, y: 0 }, 'ikinci');
    } else if (v.baskan) {
      h += (v.gelen || []).map(function (x) { return '<div class="onp-k"><h3>' + esc(x.il_ad) + ' kardeş şehir olmak istiyor</h3><p>Başkan ' + esc(x.baskan || '') + '. Cevap için ' + kalan(x.son) + ' kaldı.</p>' + iki(dg('Kabul et', 'kYanit', { id: x.id, y: 1 }), dg('Geri çevir', 'kYanit', { id: x.id, y: 0 }, 'ikinci')) + '</div>'; }).join('');
      h += '<div class="kart"><h2>Kardeş şehir seç</h2><p class="alt">İki belediye 30 gün boyunca ortak proje yapar. Güçlü şehir, gelişen şehre destek olur.</p>' + (v.giden ? '<p class="alt">' + esc(v.giden.il_ad) + ' Belediyesinin cevabı bekleniyor, ' + kalan(v.giden.son) + ' kaldı.</p>' + dg('Teklifi geri çek', 'kYanit', { id: v.giden.id, y: 0 }, 'ikinci') : (v.iller || []).length ? alan('onpKi', 'İl', '<select id="onpKi">' + v.iller.map(function (x) { return '<option value="' + (+x.id) + '">' + esc(x.ad) + ' (gelişmişlik ' + x.gelisim + ')</option>'; }).join('') + '</select>') + dg('Teklif gönder', 'kTeklif', {}) : '<p class="alt">Şu an uygun belediye yok.</p>') + '</div>';
    } else h += '<div class="bos">' + esc(v.il_ad) + ' ilinin şu an kardeş şehri yok. Teklifi belediye başkanı yapar.</div>';
    return h + '<p class="kucuk" style="padding:0 4px">Destek yalnız ortak projeye gider, öteki belediyenin kasasına geçmez. Yarım kalan projenin parası kasalara döner.</p>';
  }
  function kardes(il) { kIl = il || null; sayfa('Kardeş şehir', function () { return rpc('kardes_panel', kIl ? { p_il: +kIl } : {}); }, kardesHtml); }

  /* 58 · kitapta hak itirazı */
  var ID = { bekliyor: ['onp-g', 'Yazarın cevabı bekleniyor'], cevap: ['onp-g', 'Yazar cevap verdi'], mahkeme: ['onp-g', 'Mahkemede'], duzeltildi: ['onp-y', 'Düzeltildi'], anlasma: ['onp-y', 'Anlaşıldı'], hakli: ['onp-y', 'İtiraz haklı bulundu'], haksiz: ['onp-r', 'İtiraz haksız bulundu'], geri: ['onp-g', 'Kapandı'] };
  function itirazHtml(v) {
    return (v.ceza ? '<div class="onp-uy" style="margin-bottom:12px">İki itirazın haksız bulunduğu için ' + tar(v.ceza) + ' tarihine kadar yeni itiraz açamazsın.</div>' : '') + ((v.liste || []).length ? v.liste.map(function (x) {
      var d = ID[x.durum], doldu = new Date(x.son).getTime() <= an(), o = { id: x.id }, h = '<div class="kart"><h2 style="overflow-wrap:anywhere">' + esc(x.kitap) + '</h2><p class="kucuk">' + (x.yazarim ? esc(x.eden) + ' itiraz etti' : 'Yazan ' + esc(x.yazar)) + ' · ' + (x.tur === 'izinsiz' ? 'Yazım izinsiz kullanılmış' : 'Yalan ya da hakaret var') + '</p><p class="alt" style="overflow-wrap:anywhere">Kitaptaki cümle: “' + esc(x.alinti) + '”</p><p class="alt" style="overflow-wrap:anywhere">' + esc(x.metin) + '</p>' + (x.cevap ? '<p class="alt" style="overflow-wrap:anywhere"><b>Yazarın cevabı:</b> ' + esc(x.cevap) + '</p>' : '') + '<p class="' + d[0] + '" style="font-weight:700">' + d[1] + '</p>';
      if (x.yazarim && x.durum === 'bekliyor') h += '<p class="kucuk">' + (doldu ? 'Cevap süren doldu, dosya mahkemeye gidebilir.' : 'Cevap için ' + kalan(x.son) + ' kaldı.') + '</p>' + alan('onpIc' + x.id, 'Cevabın ya da cümlenin yeni hâli', '<textarea id="onpIc' + x.id + '" rows="3" maxlength="1000"></textarea>') + dg('Cevap gönder', 'itCevap', o) + iki(dg('Cümleyi bununla değiştir', 'itDuzelt', o, 'ikinci'), dg('Kitabı satıştan kaldır', 'itKaldir', o, 'ikinci'));
      if (x.benim && x.durum === 'cevap') h += '<p class="kucuk">' + kalan(x.son) + ' içinde karar ver, yoksa itiraz kapanır.</p>' + iki(dg('Cevabı kabul et', 'itKabul', o), dg('Mahkemeye götür', 'itMahkeme', o, 'ikinci'));
      if (x.benim && x.durum === 'bekliyor') h += doldu ? '<p class="kucuk">Yazar 24 saatte cevap vermedi.</p>' + iki(dg('Mahkemeye götür', 'itMahkeme', o), dg('Geri çek', 'itGeri', o, 'ikinci')) : dg('Geri çek', 'itGeri', o, 'ikinci');
      if (x.durum === 'mahkeme' && x.dava && g('adliyeDosya')) h += '<button type="button" class="btn ikinci" onclick="ekranAc(function(){return adliyeDosya(' + (+x.dava) + ')})">Dava dosyasını aç</button>';
      return h + '</div>'; }).join('') : '<div class="bos">Hak itirazın yok. İtirazı kitabın sayfasındaki “Hak itirazı” düğmesinden açarsın.</div>');
  }
  function itirazlar() { sayfa('Hak itirazları', function () { return rpc('kitap_itirazlarim', {}); }, itirazHtml); }
  function itiraz(id, ad) {
    var m = pencere('<h3 style="font-size:19px;font-weight:800">Hak itirazı</h3><p class="alt" style="overflow-wrap:anywhere">' + esc(ad || '') + '. Yazarın cevap ya da düzeltme için 24 saati olur. Anlaşamazsanız mahkemeye gidersin. Yalnız adının geçmesi yetmez, haksız itirazı tekrarlayanın hakkı 30 gün kapanır.</p>' + alan('onpIt', 'İtirazın ne?', '<select id="onpIt"><option value="izinsiz">Yazım izinsiz kullanılmış</option><option value="hakaret">Hakkımda yalan ya da hakaret var</option></select>') + alan('onpIa', 'Kitaptaki cümle (aynen)', '<textarea id="onpIa" rows="3" maxlength="600"></textarea>') + alan('onpIm', 'Anlat', '<textarea id="onpIm" rows="3" maxlength="1000"></textarea>') + '<button class="btn altin" id="onpIg">Gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelector('#onpIg').onclick = function () { var b = this; b.disabled = true; rpc('kitap_itiraz_ac', { p_kitap: +id, p_tur: deg('onpIt'), p_alinti: deg('onpIa'), p_metin: deg('onpIm') }).then(function () { kapat(); tst('İtirazın yazara iletildi, 24 saati var.'); itirazlar(); }, function (x) { b.disabled = false; tst(hata(x), true); }); };
  }

  /* 25 · bağımsız aday seçim ofisi (14 Ocak 2027'de açılır) */
  var OT = { mv: 'Milletvekili adayı', mv_ara: 'Milletvekili adayı', bel: 'Belediye başkan adayı', cb: 'Cumhurbaşkanı adayı', cb2: 'Cumhurbaşkanı adayı' };
  function ofisHtml(v) {
    if (v.acilis) return '<div class="bos">Bağımsız aday seçim ofisleri ' + tar(v.acilis).replace(/ 00\.00$/, '') + ' günü açılıyor.</div>';
    var o = v.ofis, h = '';
    if (v.acabilir) h += '<div class="kart"><h2>Seçim ofisini aç</h2><p class="alt">Oyuncular sana bağış yapar ve gönüllü olur. Para yalnız afiş, miting ve otobüste kullanılır, cüzdanına geçmez. Seçimden sonra kalan para bağışçılara döner.</p>' + dg('Ofisimi aç', 'ofAc', {}) + '</div>';
    if (o) {
      var k = o.aday || {}, m = o.miting;
      h += '<div class="onp-k"><div style="display:flex;gap:12px;align-items:center">' + yuz(k.kad, 52) + '<div style="min-width:0"><h3>' + esc(k.ad || k.kad) + '</h3><p>' + (OT[o.secim] || 'Bağımsız aday') + (o.il ? ', ' + esc(o.il) : '') + '</p></div></div>' + kv('Kampanya kasası', tl(o.kasa)) + cubuk(o.kasa, 500000, '#F2B33D') + '<p>Üst sınır 500.000 ₺. ' + (o.durum === 'acik' ? 'Sandık ' + tar(o.oy_bas) + ' açılır.' : 'Ofis kapandı, kalan para bağışçılara döndü.') + '</p>' + kv('Gönüllü', o.gonullu + ' kişi') + (m ? kv('Sıradaki miting', esc(m.il) + ', ' + tar(m.bas)) : '') + '</div>';
      if (o.durum === 'acik' && !o.benim) h += '<div class="kart"><h2>Destek ol</h2>' + (+o.bagisim < 25000 ? alan('onpOt', 'Bağışın (₺)', '<input id="onpOt" type="number" inputmode="numeric" min="100" max="' + (25000 - (+o.bagisim || 0)) + '" step="100">') + '<p class="kucuk">' + (o.bagisim ? 'Şimdiye kadar ' + tl(o.bagisim) + ' verdin. ' : '') + 'Bir kişi en çok 25.000 ₺ bağışlar. Adın ve tutar herkese görünür.</p>' + dg('Bağış yap', 'ofBagis', { id: o.id }) : '<p class="alt">En çok bağışı yaptın, teşekkürler.</p>') + dg(o.gonulluyum ? 'Gönüllülükten ayrıl' : 'Gönüllü ol', 'ofGonul', { id: o.id }, 'ikinci') + '</div>';
      if (o.benim && o.durum === 'acik') h += '<p class="kucuk" style="padding:0 4px 10px">Afiş, miting ya da otobüs aldığında bedel önce ofis kasandan ödenir, yetmezse kalanı cüzdanından çıkar.</p>';
      h += '<div class="kart"><h2>Bağışlar</h2>' + ((o.bagislar || []).length ? '<p class="alt">' + o.bagis_n + ' kişi, toplam ' + tl(o.toplam) + '</p>' + o.bagislar.map(function (x) { return kv(esc(x.ad), tl(x.tutar)); }).join('') : '<p class="alt">Henüz bağış yok.</p>') + '</div>' + ((o.giderler || []).length ? '<div class="kart"><h2>Harcamalar</h2>' + o.giderler.map(function (x) { return kv(esc(x.ne), (x.tutar < 0 ? '+' : '') + tl(Math.abs(x.tutar))); }).join('') + '</div>' : '');
    }
    var l = (v.liste || []).filter(function (x) { return !o || x.id !== o.id; });
    if (l.length) h += '<div class="kart"><h2>Bağımsız aday ofisleri</h2>' + l.map(function (x) { return '<button type="button" class="onp-s" data-onp="ofGit" data-id="' + x.id + '">' + yuz(x.aday.kad, 42) + '<span><b>' + esc(x.aday.ad || x.aday.kad) + '</b><small>' + (OT[x.secim] || '') + (x.il ? ', ' + esc(x.il) : '') + ' · ' + x.gonullu + ' gönüllü</small></span><em class="onp-y">' + tl(x.kasa) + '</em></button>'; }).join('') + '</div>';
    return h || '<div class="bos">Şu an açık bağımsız aday ofisi yok.</div>';
  }
  function ofis(id) { sayfa('Seçim ofisi', function () { return rpc('bag_ofis_panel', id ? { p_id: +id } : {}); }, ofisHtml); }
  var ofisAcik = function () { return an() >= Date.parse('2027-01-14T00:00:00+03:00'); };

  function sor(b, m, d) { return typeof onayla === 'function' ? onayla(b, m, d) : Promise.resolve(window.confirm(b)); }
  function itI(b, k, mt, q, son) { var id = b.getAttribute('data-id'); return { q: q, f: 'kitap_itiraz_islem', a: { p_id: +id, p_islem: k, p_metin: mt ? deg('onpIc' + id) : null }, s: function (v) { tst(son); yerine(itirazHtml(v)); } }; }
  /* Paket 2 düğmeleri: [istek, onay sorusu, sonra] */
  var IS = {
    para: function (b) { var y = b.getAttribute('data-y') === '1'; return { f: 'gelen_para_yanit', a: { p_id: +b.getAttribute('data-id'), p_kabul: y }, s: function (v) { tst(y ? 'Para hesabına geçti.' : 'Para geri gönderildi.'); var p = document.getElementById('onpPara'); if (p) p.innerHTML = paraHtml(v, true); else yerine(paraHtml(v)); } }; },
    payAc: function (b) { var id = +b.getAttribute('data-s'), m = Math.round(+document.getElementById('onpPt').value); return { q: ['Ortaklara sorulsun mu?', tl(m) + ' cüzdanından çıkar ve 48 saat bekler. Kabul edilmezse geri döner.', 'Sor'], f: 'pay_artis_ac', a: { p_sirket: id, p_tutar: m }, s: function (v) { tst('Teklifin ortaklarına gitti.'); payCiz(id, v); } }; },
    payOy: function (b) { var id = +b.getAttribute('data-s'); return { f: 'pay_artis_oyla', a: { p_id: +b.getAttribute('data-id'), p_oy: b.getAttribute('data-y') === '1' }, s: function () { tst('Oyun kaydedildi.'); payYukle(id); } }; },
    azalt: function (b) { var id = +b.getAttribute('data-s'), m = Math.round(+document.getElementById('onpAz').value); return { q: ['Sermaye azaltılsın mı?', tl(m) + ' ortaklara payları oranında döner. Satış ve kazanç tavanı küçülür.', 'Genel kurula sun'], f: 'genel_kurul_ac', a: { p_sirket: id, p_tur: 'sermaye_azalt', p_veri: { tutar: m } }, s: function (r) { tst(r && r.durum === 'kabul' ? 'Kabul edildi. Para 48 saat sonra ödenecek.' : r && r.durum === 'ret' ? 'Önerge reddedildi.' : 'Önerge ortakların oyuna sunuldu.'); payYukle(id); } }; },
    derOner: function (b) { var d = +b.getAttribute('data-d'); return { f: 'dernek_yardim_oner', a: { p_dernek: d, p_parti: +document.getElementById('onpDp').value, p_tutar: Math.round(+document.getElementById('onpDt').value) }, s: function (v) { tst('Öneri yönetim kuruluna sunuldu.'); yerine(dernekHtml(v, d)); } }; },
    derOy: function (b) { var d = +b.getAttribute('data-d'); return { f: 'dernek_yardim_oy', a: { p_id: +b.getAttribute('data-id'), p_oy: b.getAttribute('data-y') === '1' }, s: function (v) { tst('Oyun kaydedildi.'); yerine(dernekHtml(v, d)); } }; },
    otTeklif: function (b) { var id = +b.getAttribute('data-s'); return { f: 'otobus_teklif_ver', a: { p_ihale: +b.getAttribute('data-id'), p_sirket: id, p_fiyat: Math.round(+b.parentElement.querySelector('input').value) }, s: function (v) { tst('Teklifin kaydedildi.'); yerine(otobusHtml(v, id)); } }; },
    ajKendi: function (b) { var id = +b.getAttribute('data-s'), il = b.getAttribute('data-il'); return { q: ['Araştırma başlasın mı?', b.textContent + '. Bedel şirket kasasından çıkar, anket 24 saat sürer.', 'Başlat'], f: 'ajans_kendi_anket', a: { p_sirket: id, p_il: il ? +il : null }, s: function () { tst('Araştırman başladı.'); ajansYukle(id); } }; },
    ajYayin: function (b) { var id = +b.getAttribute('data-s'); return { f: 'ajans_anket_yayimla', a: { p_is: +b.getAttribute('data-id') }, s: function () { tst('Araştırma yayımlandı.'); ajansYukle(id); } }; },
    evTut: function (b) { var k = +b.getAttribute('data-k'); return { q: ['Bu evi kirala', 'İlk haftanın kirası ' + tl(k) + ' şimdi ödenir. Sözleşme her hafta uzar, istediğin zaman çıkabilirsin.', 'Kirala'], f: 'daire_kirala', a: { p_daire: +b.getAttribute('data-id'), p_kira: k }, s: function (v) { tst('Yeni evin hayırlı olsun.'); yerine(evHtml(v)); } }; },
    mazVer: function () { return { f: 'mazeret_bildir', a: { p_sebep: deg('onpMs'), p_bas: deg('onpMb'), p_gun: +deg('onpMg') }, s: function (v) { tst('Mazeretin Başkanlığa iletildi.'); yerine(devamHtml(v)); } }; },
    mazKarar: function (b) { var y = b.getAttribute('data-y') === '1'; return { f: 'mazeret_karar', a: { p_id: +b.getAttribute('data-id'), p_kabul: y }, s: function (v) { tst('Kaydedildi.'); yerine(devamHtml(v)); } }; },
    devHat: function () { return { q: ['Hatırlatma gitsin mi?', 'Sınıra iki gün ya da daha az kalan ve mazereti olmayan vekillere bildirim gider.', 'Gönder'], f: 'devam_hatirlat', a: {}, s: function (v) { tst(v.gonderilen + ' vekile hatırlatma gitti.'); yerine(devamHtml(v)); } }; },
    kTeklif: function () { return { f: 'kardes_teklif', a: { p_il: +deg('onpKi') }, s: function (v) { tst('Teklifin gönderildi.'); yerine(kardesHtml(v)); } }; },
    kYanit: function (b) { var y = b.getAttribute('data-y') === '1'; return { f: 'kardes_yanit', a: { p_id: +b.getAttribute('data-id'), p_kabul: y }, s: function (v) { tst(y ? 'Artık kardeş şehirsiniz.' : 'Kaydedildi.'); yerine(kardesHtml(v)); } }; },
    kSurdur: function (b) { var y = b.getAttribute('data-y') === '1'; return { q: y ? null : ['Kardeşlik bitsin mi?', 'Yarım kalan ortak projenin parası iki belediyenin kasasına döner.', 'Bitir'], f: 'kardes_surdur', a: { p_id: +b.getAttribute('data-id'), p_surdur: y }, s: function (v) { tst(y ? 'Kardeşlik sürüyor.' : 'Kardeşlik bitti.'); yerine(kardesHtml(v)); } }; },
    kProje: function (b) { return { f: 'kardes_proje_ac', a: { p_id: +b.getAttribute('data-id'), p_ad: deg('onpPa'), p_hedef: Math.round(+deg('onpPh')) }, s: function (v) { tst('Ortak proje açıldı.'); yerine(kardesHtml(v)); } }; },
    kKatki: function (b) { var m = Math.round(+deg('onpKt')); return { q: ['Katkı verilsin mi?', tl(m) + ' belediye kasasından ortak projeye geçer.', 'Ver'], f: 'kardes_katki_ver', a: { p_proje: +b.getAttribute('data-id'), p_tutar: m }, s: function (v) { tst('Katkın projeye eklendi.'); yerine(kardesHtml(v)); } }; },
    kBulusma: function (b) { var z = deg('onpBz'); return { q: ['Davet gitsin mi?', 'İki ilin oyuncularına bildirim gider.', 'Gönder'], f: 'kardes_bulusma_ac', a: { p_id: +b.getAttribute('data-id'), p_burada: deg('onpBy') === '1', p_baslik: deg('onpBb'), p_bas: z ? z + ':00+03:00' : null }, s: function (v) { tst('Davet gönderildi.'); yerine(kardesHtml(v)); } }; },
    kKatil: function (b) { return { f: 'kardes_katil', a: { p_bulusma: +b.getAttribute('data-id') }, s: function (v) { tst('Kaydedildi.'); yerine(kardesHtml(v)); } }; },
    itCevap: function (b) { return itI(b, 'cevap', 1, null, 'Cevabın iletildi.'); }, itDuzelt: function (b) { return itI(b, 'duzelt', 1, ['Cümle değişsin mi?', deg('onpIc' + b.getAttribute('data-id')).trim() ? 'İtiraz edilen cümlenin yerine yazdığın metin girer.' : 'Kutu boş olduğu için cümle kitaptan çıkar.', 'Değiştir'], 'Kitabın düzeltildi.'); },
    itKaldir: function (b) { return itI(b, 'kaldir', 0, ['Kitap satıştan kalksın mı?', 'Elde kalan baskı satılamaz ve kitap başka yayınevine gönderilemez.', 'Kaldır'], 'Kitap satıştan kalktı.'); }, itKabul: function (b) { return itI(b, 'kabul', 0, null, 'İtiraz kapandı.'); }, itGeri: function (b) { return itI(b, 'geri', 0, null, 'İtirazını geri çektin.'); },
    itMahkeme: function (b) { return itI(b, 'mahkeme', 0, ['Mahkemeye götür', 'Tazminat davası açılır, dava harcı cüzdanından çıkar. Haklı çıkarsan harç geri döner.', 'Dava aç'], 'Dava açıldı.'); },
    ofAc: function () { return { f: 'bag_ofis_ac', a: {}, s: function (v) { tst('Ofisin açıldı, hayırlı olsun.'); yerine(ofisHtml(v)); } }; },
    ofBagis: function (b) { var m = Math.round(+deg('onpOt')); return { q: ['Bağış yapılsın mı?', tl(m) + ' cüzdanından çıkar. Adın ve tutar herkese görünür.', 'Bağışla'], f: 'bag_ofis_bagisla', a: { p_id: +b.getAttribute('data-id'), p_tutar: m }, s: function (v) { tst('Bağışın ulaştı.'); yerine(ofisHtml(v)); } }; },
    ofGonul: function (b) { return { f: 'bag_ofis_gonullu_ol', a: { p_id: +b.getAttribute('data-id') }, s: function (v) { tst('Kaydedildi.'); yerine(ofisHtml(v)); } }; },
    evBirak: function (b) { return { q: ['Sözleşme bitsin mi?', 'Kalan günlerin kirası geri ödenmez.', 'Bitir'], f: 'daire_sozlesme_birak', a: { p_id: +b.getAttribute('data-id') }, s: function (v) { tst('Sözleşme bitti.'); yerine(evHtml(v)); } }; }
  };
  document.addEventListener('click', async function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-onp]'); if (!b) return; var k = b.getAttribute('data-onp'); if (k === 'evIlan') return evIlan(b); if (k === 'ofGit') return ofis(b.getAttribute('data-id')); if (!IS[k] || b.disabled) return;
    var i = IS[k](b); b.disabled = true; try { if (i.q && !(await sor(i.q[0], i.q[1], i.q[2]))) return; i.s(await rpc(i.f, i.a)); } catch (x) { tst(hata(x), true); } finally { b.disabled = false; }
  });

  /* ---------------------------------------------------------------- tek dinleyici */
  var kilit = false;
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-onp]'); if (!b) return; var k = b.getAttribute('data-onp');
    if (k === 'uyeler') return uyeler(); if (k === 'gece') return geceAyar(b); if (k === 'ilIstifa') return istifa(b); if (k === 'takipci') { ev.stopPropagation(); return takipci(b); }
    if (k === 'yaz') { var kad = b.getAttribute('data-kad'); return kad === ben().kad ? null : ekran(function () { return ozelEkrani(kad); }); }
    if (k === 'rehber') return SO_YARDIM.cevap(b.getAttribute('data-id'));
    if (IS[k] || k === 'evIlan' || k === 'ofGit' || kilit) return; kilit = true; b.disabled = true; var ac = function () { kilit = false; b.disabled = false; };
    if (k === 'ust') ustDegis(b.getAttribute('data-a')).then(function () { ac(); kapat(); });
    else if (k === 'davet') { var y = b.getAttribute('data-y'); rpc('sohbet_davet_yanit', { p_id: +b.getAttribute('data-id'), p_yanit: y }).then(function (v) { al(v); ac(); tst(y === 'kabul' ? 'Gruba katıldın.' : y === 'ret' ? 'Davet reddedildi.' : 'Bu gruptan bir daha davet gelmeyecek.'); try { sekmeAc('sohbet'); } catch (_) {} }, function (x) { ac(); tst(hata(x), true); }); }
    else if (k === 'ilYanit') { var e = b.getAttribute('data-y') === '1'; rpc('il_baskan_teklif_yanit', { p_id: +b.getAttribute('data-id'), p_kabul: e }).then(function (l) { ac(); tst(e ? 'Görevin başladı, hayırlı olsun.' : 'Teklif geri çevrildi.'); var t = document.getElementById('onpTek'); if (t) t.innerHTML = (l || []).length ? teklifler(l) : ''; if (e && g('ilBaskanligiGiris')) ilBaskanligiGiris(); }, function (x) { ac(); tst(hata(x), true); }); }
    else ac();
  });
  document.addEventListener('change', function (ev) { var i = ev.target; if (!i || !i.hasAttribute || !i.hasAttribute('data-onp-tercih')) return; rpc('sohbet_davet_tercih', { p_dogrudan: i.checked }).then(function (v) { al(v); tst(S.dogrudan ? 'Artık herkes seni gruplara ekleyebilir.' : 'Artık gruba girmeden önce sana sorulur.'); }, function (x) { i.checked = !i.checked; tst(hata(x), true); }); });

  window.ONP = { devam: devam, kardes: kardes, itiraz: itiraz, itirazlar: itirazlar, ofis: ofis, ofisAcik: ofisAcik, gelenPara: gelenPara, payYer: payYer, dernek: dernek, otobus: otobus, tvKazanc: tvKazanc, ajansYer: ajansYer, ev: ev, igne: ICN, turHtml: turHtml, sohbetAl: sohbetAl, get ust() { return S.ust; }, ustMu: ustMu, ustDegis: ustDegis, davetHtml: davetHtml, tercihHtml: tercihHtml, partiKart: partiKart, geceSohbet: geceSohbet, uyeler: uyeler,
    teklif: teklif, teklifKart: teklifKart, takipciDugme: takipciDugme, goz: goz, gozKart: gozKart, davaAraHtml: davaAraHtml, tasi: tasi, kitap: kitap, kitaplar: function () { ucYeniAc('kitap'); }, kitapVar: function () { return typeof ucYeniAc === 'function'; } };
  stil();
})();
