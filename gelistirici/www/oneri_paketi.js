/* =====================================================================
   30.12.2026 · ÖNERİ PAKETİ (window.ONP; Halil ile Dursun'un önerilerinden Ercan'ın seçtikleri)
   - Sunucu: sql/zz_20261230_oneri_paketi_1.sql. Sunucu eskiyse ilgili parça sessizce görünmez.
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
  var kalan = function (z) { var dk = Math.max(0, Math.round((new Date(z).getTime() - an()) / 60000)); return dk < 60 ? dk + ' dakika' : Math.floor(dk / 60) + ' saat ' + (dk % 60 ? dk % 60 + ' dakika' : ''); };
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

  /* ---------------------------------------------------------------- tek dinleyici */
  var kilit = false;
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-onp]'); if (!b) return; var k = b.getAttribute('data-onp');
    if (k === 'uyeler') return uyeler(); if (k === 'gece') return geceAyar(b); if (k === 'ilIstifa') return istifa(b); if (k === 'takipci') { ev.stopPropagation(); return takipci(b); }
    if (k === 'yaz') { var kad = b.getAttribute('data-kad'); return kad === ben().kad ? null : ekran(function () { return ozelEkrani(kad); }); }
    if (k === 'rehber') return SO_YARDIM.cevap(b.getAttribute('data-id'));
    if (kilit) return; kilit = true; b.disabled = true; var ac = function () { kilit = false; b.disabled = false; };
    if (k === 'ust') ustDegis(b.getAttribute('data-a')).then(function () { ac(); kapat(); });
    else if (k === 'davet') { var y = b.getAttribute('data-y'); rpc('sohbet_davet_yanit', { p_id: +b.getAttribute('data-id'), p_yanit: y }).then(function (v) { al(v); ac(); tst(y === 'kabul' ? 'Gruba katıldın.' : y === 'ret' ? 'Davet reddedildi.' : 'Bu gruptan bir daha davet gelmeyecek.'); try { sekmeAc('sohbet'); } catch (_) {} }, function (x) { ac(); tst(hata(x), true); }); }
    else if (k === 'ilYanit') { var e = b.getAttribute('data-y') === '1'; rpc('il_baskan_teklif_yanit', { p_id: +b.getAttribute('data-id'), p_kabul: e }).then(function (l) { ac(); tst(e ? 'Görevin başladı, hayırlı olsun.' : 'Teklif geri çevrildi.'); var t = document.getElementById('onpTek'); if (t) t.innerHTML = (l || []).length ? teklifler(l) : ''; if (e && g('ilBaskanligiGiris')) ilBaskanligiGiris(); }, function (x) { ac(); tst(hata(x), true); }); }
    else ac();
  });
  document.addEventListener('change', function (ev) { var i = ev.target; if (!i || !i.hasAttribute || !i.hasAttribute('data-onp-tercih')) return; rpc('sohbet_davet_tercih', { p_dogrudan: i.checked }).then(function (v) { al(v); tst(S.dogrudan ? 'Artık herkes seni gruplara ekleyebilir.' : 'Artık gruba girmeden önce sana sorulur.'); }, function (x) { i.checked = !i.checked; tst(hata(x), true); }); });

  window.ONP = { igne: ICN, turHtml: turHtml, sohbetAl: sohbetAl, get ust() { return S.ust; }, ustMu: ustMu, ustDegis: ustDegis, davetHtml: davetHtml, tercihHtml: tercihHtml, partiKart: partiKart, geceSohbet: geceSohbet, uyeler: uyeler,
    teklif: teklif, teklifKart: teklifKart, takipciDugme: takipciDugme, goz: goz, gozKart: gozKart, davaAraHtml: davaAraHtml, tasi: tasi, kitap: kitap, kitaplar: function () { ucYeniAc('kitap'); }, kitapVar: function () { return typeof ucYeniAc === 'function'; } };
  stil();
})();
