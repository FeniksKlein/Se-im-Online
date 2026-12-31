/* =====================================================================
   31.12.2026 · OYUNCU ÖNERİLERİ (window.ON2; Yönetime Yaz'dan derlendi, Ercan ön izlemeyi onayladı)
   Sunucu: sql/zz_20261231_oyuncu_onerileri_1.sql. Sunucu eskiyse ilgili parça sessizce görünmez.
   Büyük ekranlar (sohbet_tasarim, index oyuncuKart, valilik, kursu, tbmm_salon, ticaret_gercekci, ekonomi_borsa, ilan_meydani, basin, oyuncu_arama) buradaki işlevleri çağırır.
   ===================================================================== */
(function () {
  'use strict';
  if (window.ON2) return;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var tl = function (n) { return Math.round(+n || 0).toLocaleString('tr-TR') + '\u00a0₺'; };
  var say = function (n, k) { return (+n || 0).toLocaleString('tr-TR', { maximumFractionDigits: k || 0 }); };
  var saat = function (z) { try { return new Date(z).toLocaleTimeString('tr-TR', { timeZone: 'Europe/Istanbul', hour: '2-digit', minute: '2-digit' }).replace(':', '.'); } catch (_) { return ''; } };
  var gun = function (z) { try { return new Date(z).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', year: 'numeric' }); } catch (_) { return ''; } };
  var ben = function () { try { return D.durum.profil || {}; } catch (_) { return {}; } };
  var kck = function (v) { return String(v || '').toLocaleLowerCase('tr-TR'); };
  var PAGES = 'https://feniksklein.github.io/Se-im-Online/';

  function stil() {
    if (document.getElementById('on2Stil')) return;
    var s = document.createElement('style'); s.id = 'on2Stil';
    s.textContent = [
      '.on2-not{display:block;font-size:13.5px;line-height:1.35;color:#b7a8ff;font-weight:650;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}',
      '.on2-nb{display:flex;align-items:center;gap:8px;width:100%;min-height:44px;margin-top:10px;padding:8px 12px;border-radius:12px;border:1px dashed rgba(183,168,255,.5);background:none;color:#cfc4ff;font:inherit;font-size:15px;text-align:left;cursor:pointer;overflow-wrap:anywhere}',
      '.on2-tb{width:100%;border-collapse:collapse;font-size:14px;margin-top:8px}.on2-tb th{font-weight:600;color:var(--txt2,#b9c3de);text-align:right;padding:4px 0;font-size:13px}.on2-tb td{padding:9px 0;border-top:1px solid rgba(255,255,255,.1);text-align:right;font-variant-numeric:tabular-nums;vertical-align:middle}.on2-tb th:first-child,.on2-tb td:first-child{text-align:left}.on2-tb td+td,.on2-tb th+th{padding-left:9px}.on2-tb small{display:block;color:var(--txt2,#b9c3de)}.on2-tb .p{color:#7be8bd;font-weight:700}.on2-tb .z{color:#ffd98a}@media(max-width:350px){.on2-tb{font-size:12.5px}.on2-tb th{font-size:11.5px}.on2-tb td+td,.on2-tb th+th{padding-left:6px}}',
      '.on2-cub{height:9px;border-radius:6px;background:rgba(0,0,0,.35);overflow:hidden;margin:8px 0}.on2-cub i{display:block;height:100%;background:#7B61FF}',
      '.on2-cp{display:flex;gap:7px;flex-wrap:wrap;margin:8px 0}.on2-cp button{flex:1 0 auto;border:1px solid rgba(255,255,255,.18);background:rgba(255,255,255,.06);border-radius:20px;min-height:44px;padding:0 14px;font:inherit;font-weight:650;font-size:15px;color:inherit;cursor:pointer}.on2-cp button[aria-pressed=true]{background:#7B61FF;border-color:#cfc4ff;color:#fff}',
      '.on2-var{margin:0 0 12px;padding:11px 13px;border-radius:12px;font-size:15px;line-height:1.4}.on2-var.i{background:#12402f;color:#c5f5df}.on2-var.u{background:#3a2c0b;color:#ffe9b8}',
      '.on2-bel{display:flex;gap:12px;align-items:flex-start;padding:10px 0;border-top:1px solid rgba(255,255,255,.1)}.on2-bel>div{flex:1;min-width:0;font-size:15px;line-height:1.4;overflow-wrap:anywhere}.on2-bel small{display:block;color:var(--txt2,#b9c3de);font-size:13.5px;margin-top:2px}.on2-amb{flex:none;display:block}',
      '.on2-kag{background:#f7efdc;color:#3a2c15;border-radius:12px;padding:16px;text-align:center;border:2px solid #c9a55a;display:grid;gap:6px;justify-items:center;margin:12px 0}.on2-kag b{font-size:20px}.on2-kag p{margin:0;font-size:15px;line-height:1.4;overflow-wrap:anywhere;max-width:100%}',
      '.on2-hd{text-align:center}.on2-hd img{display:block;width:100%;max-width:330px;aspect-ratio:1;object-fit:cover;margin:4px auto 14px;border-radius:18px;background:#22345a}.on2-hd h3{font-size:24px;font-weight:800;margin:0 0 6px}.on2-hd p{margin:0 auto 6px;font-size:16px;line-height:1.45;color:var(--txt2,#c9d1e6);max-width:34ch}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* ---------------------------------------------------------------- 1 · hediye */
  var H = { bak: false, z: null };
  function hediyeBak() {
    if (H.bak || !ben().id) return; if (window.YBK && YBK.bekliyor()) return; /* kokina Yılbaşı Kutusu'ndan çıkar */ H.bak = true;
    rpc('hediye_durum').then(function (h) {
      if (h && h.var) return hediyeGoster(h, 0);
      var s = h && h.sonraki ? new Date(h.sonraki).getTime() - an() : 0;
      if (s > 0 && s < 12 * 36e5) H.z = setTimeout(function () { H.bak = false; hediyeBak(); }, s + 5000 + Math.random() * 90000);
    }, function () {});
  }
  function hediyeGoster(h, n) {
    var a = document.activeElement, mesgul = document.getElementById('modal') || document.querySelector('.md-tam,[data-tam-ekran]') || (a && /INPUT|TEXTAREA/.test(a.tagName)) || (window.OYK && document.querySelector('[id$="Ev"]'));
    if (mesgul || document.hidden) { if (n < 200) setTimeout(function () { hediyeGoster(h, n + 1); }, 4000); return; }
    stil();
    var m = modal('<div class="on2-hd"><img src="' + PAGES + 'karakter/foto/' + esc(h.urun) + '.webp?v=1" alt="Vazoda kırmızı meyveli kokina"><h3>' + esc(h.baslik) + '</h3><p>' + esc(h.metin) + '</p>' +
      (h.karakter ? '<button type="button" class="btn" data-h="1">Odama koy</button><button type="button" class="btn ikinci" data-h="0">Sakla, sonra koyarım</button>' : '<p>Henüz karakterin yok. Hediyen seni bekler, karakterini oluşturunca odana gelir.</p><button type="button" class="btn" data-h="0">Teşekkürler, al</button>') + '</div>');
    m.addEventListener('click', function (ev) {
      var b = ev.target.closest && ev.target.closest('[data-h]'); if (!b || b.disabled) return; m.querySelectorAll('[data-h]').forEach(function (x) { x.disabled = true; });
      rpc('hediye_al', { p_kod: h.kod, p_koy: b.getAttribute('data-h') === '1' }).then(function (r) {
        modalKapat(); tst(r.kondu ? 'Kokina makam masana kondu.' : r.karakter ? 'Hediyen odanın eşyalarında duruyor.' : 'Hediyen alındı, karakterini bekliyor.');
      }, function (x) { modalKapat(); tst(hata(x), true); });
    });
  }

  /* ---------------------------------------------------------------- 2 · bu akşamki devamım */
  var G = { v: null, z: 0, is: false };
  function gkHtml() {
    if (Date.now() - G.z > 45000 && !G.is) {
      G.is = true; rpc('gk_bugun').then(function (v) { G.v = v; }, function () {}).then(function () { G.z = Date.now(); G.is = false; var e = document.getElementById('on2Gk'); if (e) e.innerHTML = gkIc(); });
    }
    stil(); return '<div id="on2Gk">' + gkIc() + '</div>';
  }
  function gkIc() {
    var v = G.v; if (!v || !v.vekil || v.acik == null || (!v.acik && !v.var)) return '';
    if (v.var) return '<div class="on2-var i"><b>Bu akşam var yazıldın</b><br>Saat ' + saat(v.var) + (v.gec ? '. Yoklama bitmişti ama geç gelmen devamsızlık sayılmaz.' : '. Yoklama yalnız toplantının başlaması içindir.') + '</div>';
    return '<div class="on2-var u"><b>Bu akşam henüz yok görünüyorsun</b><br>Yoklama sürüyorsa “Buradayım” de. Yoklama bittiyse salonda durman yeter, birazdan var yazılırsın.</div>';
  }

  /* ---------------------------------------------------------------- 3 · Toptancı Hali kâr tablosu */
  function toptDugme(id) { stil(); return '<button type="button" class="btn ikinci" style="margin-top:8px" data-on2="topt" data-id="' + (+id) + '" data-g="7">Ürün ürün kâr tablosu</button><div data-on2-topt="' + (+id) + '"></div>'; }
  function topt(id, g) {
    var y = document.querySelector('[data-on2-topt="' + id + '"]'); if (!y) return; y.innerHTML = '<p class="tc-not">Hesaplanıyor…</p>';
    rpc('toptanci_kar', { p_sirket: id, p_gun: g }).then(function (v) {
      var l = v.liste || [], h = v.hak, t = h ? h.kalan + h.kullanilan : 0, net = l.reduce(function (a, x) { return a + (+x.net || 0); }, 0);
      y.innerHTML = '<div class="on2-cp">' + [[7, 'Son 7 gün'], [1, 'Bugün']].map(function (x) { return '<button type="button" data-on2="topt" data-id="' + id + '" data-g="' + x[0] + '" aria-pressed="' + (x[0] === g) + '">' + x[1] + '</button>'; }).join('') + '</div>' +
        (l.length ? '<table class="on2-tb"><tr><th>Ürün</th><th>Maliyet</th><th>Satış</th><th>Net kâr</th></tr>' + l.map(function (x) { return '<tr><td><b>' + esc(x.ad) + '</b><small>' + say(x.adet) + ' adet</small></td><td>' + say(x.maliyet, 2) + '</td><td>' + say(x.satis, 2) + '</td><td class="' + (x.net > 0 ? 'p">+' + tl(x.net) : 'z">Maliyetine') + '</td></tr>'; }).join('') + '</table><p class="tc-not">Maliyet ve satış bir adet içindir, ₺. Net kâr vergiden sonradır. Toplam <b>' + tl(net) + '</b>.</p>' : '<p class="tc-not">Bu sürede Toptancı Hali satışı yok.</p>') +
        (h ? '<b>Bugünkü kâr hakkın</b><div class="on2-cub"><i style="width:' + (t > 0 ? Math.min(100, Math.round(h.kullanilan * 100 / t)) : 0) + '%"></i></div><p class="tc-not">' + tl(h.kullanilan) + ' kullandın, ' + tl(h.kalan) + ' kaldı. Hak dolunca Toptancı stoğunu maliyetine alır, gece yarısı yenilenir. Mağazalara satışta bu sınır yoktur.</p>' : '');
    }, function (x) { y.innerHTML = '<p class="tc-not">' + esc(hata(x)) + '</p>'; });
  }

  /* ---------------------------------------------------------------- 4 · kişiye özel not */
  var N = {}, nVar = false;
  function notKoy(v) { if (!v || typeof v !== 'object' || Array.isArray(v)) return; N = {}; Object.keys(v).forEach(function (k) { N[kck(k)] = [k, v[k]]; }); nVar = true; }
  function notAl() { return rpc('kisi_notlarim').then(notKoy, function () {}); }
  function not(kad) { var x = N[kck(kad)]; return x ? x[1] : ''; }
  function notHtml(kad) { var x = not(kad); if (!x) return ''; stil(); return '<span class="on2-not">' + esc(x) + '</span>'; }
  function notBul(q) { q = kck(q); return q.length < 2 ? [] : Object.keys(N).filter(function (k) { return kck(N[k][1]).indexOf(q) >= 0; }).map(function (k) { return { kad: N[k][0], not: N[k][1] }; }); }
  function notYaz(kad, sonra) {
    stil();
    var m = modal('<h3 style="font-size:20px;font-weight:800">' + esc(kad) + ' için notun</h3><p class="alt" style="margin-top:6px">Yalnız sen görürsün. Karşı tarafa bildirilmez.</p><div class="alan"><label for="on2N">Not</label><input id="on2N" maxlength="40" autocomplete="off" style="font-size:16px" placeholder="Örneğin: Eski Adana il başkanı" value="' + esc(not(kad)) + '"></div><p class="kucuk" id="on2Ns"></p><button type="button" class="btn" id="on2Nk">Kaydet</button>' + (not(kad) ? '<button type="button" class="btn ikinci" id="on2Nx">Notu sil</button>' : '') + '<button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var i = m.querySelector('#on2N'), s = function () { m.querySelector('#on2Ns').textContent = i.value.trim().length + ' / 40 karakter'; }; i.oninput = s; s(); setTimeout(function () { try { i.focus(); } catch (_) {} }, 60);
    var yap = function (v) { return rpc('kisi_notu_yaz', { p_kad: kad, p_metin: v }).then(function (r) { notKoy(r); modalKapat(); tst(v.trim() ? 'Notun kaydedildi.' : 'Notun silindi.'); if (sonra) sonra(); }, function (x) { tst(hata(x), true); }); };
    m.querySelector('#on2Nk').onclick = function () { yap(i.value); }; if (m.querySelector('#on2Nx')) m.querySelector('#on2Nx').onclick = function () { yap(''); };
  }
  function sohbetBaslik(kad) { var b = document.getElementById('sbBaslik'); if (!b || !b.parentNode) return; var e = b.parentNode.querySelector('.on2-not'); if (e) e.remove(); var h = notHtml(kad); if (h) b.insertAdjacentHTML('afterend', h); }

  /* ---------------------------------------------------------------- 6 · valilik amblemi ve takdir belgesi (gerçek valilik logosu kullanılmaz) */
  var BOL = 'agedkiakemmddkammikegmdddigkkdaaamedkimimiedeagediikkmkgkimkkdgedikikiiggkddmkgak', BR = { m: ['#2a6fb0', '#14375f'], e: ['#2c8a7a', '#134740'], a: ['#d07a2c', '#6e3a10'], i: ['#b08a35', '#5b4413'], k: ['#3a8a4a', '#174422'], d: ['#7a56b8', '#38245e'], g: ['#b84a4a', '#5c1c1f'] }, ambN = 0;
  function amblem(il, boy) {
    il = +il; if (!(il >= 1 && il <= 81)) return ''; var r = BR[BOL.charAt(il - 1)] || BR.m, g = 'on2g' + (++ambN); boy = boy || 40;
    return '<svg class="on2-amb" width="' + boy + '" height="' + boy + '" viewBox="0 0 64 64" role="img" aria-label="Valilik amblemi, ' + il + '"><defs><linearGradient id="' + g + '" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="' + r[0] + '"/><stop offset="1" stop-color="' + r[1] + '"/></linearGradient></defs><circle cx="32" cy="32" r="31" fill="#f3ead2"/><circle cx="32" cy="32" r="28" fill="url(#' + g + ')"/><path d="M14 28 32 16l18 12z" fill="#f3ead2"/><g fill="#f3ead2"><rect x="18" y="30" width="4" height="9"/><rect x="26" y="30" width="4" height="9"/><rect x="34" y="30" width="4" height="9"/><rect x="42" y="30" width="4" height="9"/></g><text x="32" y="54" text-anchor="middle" font-family="Arial Narrow,Roboto Condensed,sans-serif" font-weight="700" font-size="16" fill="#fff">' + (il < 10 ? '0' : '') + il + '</text></svg>';
  }
  function belgeler(t) { return (t.son || []).map(function (x) { return '<div class="on2-bel">' + amblem(x.il_id, 44) + '<div>“' + esc(x.gerekce) + '”<small>' + esc(x.il) + ' Valiliği · ' + esc(x.vali || '') + ' · ' + gun(x.zaman) + '</small></div></div>'; }).join(''); }
  function kart(k) {
    stil(); var h = '';
    if (!k.ben && nVar) h += '<button type="button" class="on2-nb" data-on2="not" data-kad="' + esc(k.kad) + '">' + (not(k.kad) ? '<span><b>Notun:</b> ' + esc(not(k.kad)) + '</span>' : 'Bu kişiye özel not ekle') + '</button>';
    if (k.takdir && k.takdir.n) h += '<div class="kart" style="margin-top:12px"><h2>Takdir belgeleri' + (k.takdir.n > 1 ? ' (' + (+k.takdir.n) + ')' : '') + '</h2>' + belgeler(k.takdir) + '</div>';
    return h;
  }
  var V = null;
  function valiYer() { stil(); setTimeout(valiAl, 0); return '<div id="on2Vali"></div>'; }
  function valiAl() { rpc('vali_yetki_masa').then(function (v) { V = v; valiCiz(); }, function () {}); }
  function valiCiz() {
    var y = document.getElementById('on2Vali'); if (!y || !V || !V.takdir) return; var k = +V.takdir.kalan || 0, s = V.takdir.son || [];
    y.innerHTML = '<section class="vlx-kart"><h2>Takdir belgesi</h2><p class="vyt-p">İlinde yaşayan bir oyuncuya ya da ilinde şubesi olan bir derneğe teşekkür belgesi ver. Belge oyuncunun kartında kalır. Para ve kıdem kazandırmaz.</p>' +
      (k ? '<button type="button" class="btn" data-on2="takdir">Belge ver</button><p class="kucuk">Bu hafta kalan hakkın: ' + k + '</p>' : '<div class="vyt-not">Bu haftaki 2 belge hakkını kullandın. Pazartesi yenilenir.</div>') +
      s.slice(0, 4).map(function (x) { return '<div class="on2-bel">' + amblem(V.il_id, 40) + '<div><b>' + esc(x.hedef) + '</b><br>“' + esc(x.gerekce) + '”<small>' + gun(x.zaman) + '</small></div></div>'; }).join('') + '</section>';
  }
  function takdirAc() {
    var d = V.dernekler || [];
    var m = modal('<h3 style="font-size:20px;font-weight:800">Takdir belgesi ver</h3><div class="alan"><label for="on2Tt">Kime?</label><select id="on2Tt" style="font-size:16px"><option value="oyuncu">Oyuncuya</option>' + (d.length ? '<option value="dernek">Derneğe</option>' : '') + '</select></div><div class="alan" id="on2To"><label for="on2Tk">Oyuncunun kullanıcı adı</label><input id="on2Tk" maxlength="20" autocomplete="off" autocapitalize="off" style="font-size:16px"></div><div class="alan" id="on2Td" hidden><label for="on2Tn">Dernek</label><select id="on2Tn" style="font-size:16px">' + d.map(function (x) { return '<option value="' + (+x.id) + '">' + esc(x.ad) + '</option>'; }).join('') + '</select></div>' +
      '<div class="alan"><label for="on2Tg">Gerekçe (20–300 karakter)</label><textarea id="on2Tg" rows="3" maxlength="300" style="font-size:16px" placeholder="Örneğin: Sel sonrası yardım çalışmalarında gece gündüz görev aldığı için."></textarea></div><div class="on2-kag">' + amblem(V.il_id, 60) + '<b>Takdir Belgesi</b><p>' + esc(V.il) + ' Valiliği, <strong id="on2Ta">…</strong> için.</p><p id="on2Tm"></p></div><button type="button" class="btn" id="on2Tv">Belgeyi ver</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    var q = function (i) { return m.querySelector('#' + i); }, dr = function () { return q('on2Tt').value === 'dernek'; }, f = function () { q('on2To').hidden = dr(); q('on2Td').hidden = !dr(); q('on2Ta').textContent = dr() ? q('on2Tn').selectedOptions[0].textContent : q('on2Tk').value.trim() || '…'; q('on2Tm').textContent = q('on2Tg').value; };
    m.addEventListener('input', f); m.addEventListener('change', f); f();
    q('on2Tv').onclick = function () { var b = q('on2Tv'); b.disabled = true; rpc('vali_takdir_ver', { p_tur: dr() ? 'dernek' : 'oyuncu', p_hedef: dr() ? q('on2Tn').value : q('on2Tk').value.trim(), p_gerekce: q('on2Tg').value }).then(function (v) { V = v; modalKapat(); tst('Takdir belgesi verildi.'); valiCiz(); }, function (x) { b.disabled = false; tst(hata(x), true); }); };
  }

  /* ---------------------------------------------------------------- 7 · hisse: hızlı oranlar */
  function oranHtml(id, ust) { ust = +ust || 0; if (!(ust > 0)) return ''; stil(); return '<div class="on2-cp">' + [[.25, '%25'], [.5, '%50'], [.75, '%75'], [1, 'Hepsi']].map(function (x) { return '<button type="button" data-on2="oran" data-h="' + esc(id) + '" data-v="' + (x[0] === 1 ? ust : Math.round(ust * x[0] * 100) / 100) + '"' + (x[0] === 1 ? ' data-tam="1"' : '') + '>' + x[1] + '</button>'; }).join('') + '</div>'; }

  /* ---------------------------------------------------------------- 9 · yazara günlük sınır + yazı taslağı */
  function yazarSinir(g, y, el, sonra) {
    if (!('sinir' in y)) return; stil(); var id = 'on2Y' + String(y.kad).replace(/\W/g, '_');
    el.insertAdjacentHTML('beforeend', '<div class="alan" style="margin:8px 0"><label for="' + id + '">Günde en çok kaç yazı? (bugün ' + (+y.bugun || 0) + ' yazdı)</label><select id="' + id + '" style="font-size:16px;min-height:46px">' + [['', 'Sınırsız'], [1, '1 yazı'], [2, '2 yazı'], [3, '3 yazı'], [5, '5 yazı']].map(function (x) { return '<option value="' + x[0] + '"' + (String(y.sinir == null ? '' : y.sinir) === String(x[0]) ? ' selected' : '') + '>' + x[1] + '</option>'; }).join('') + '</select></div>');
    var s = el.querySelector('#' + id); s.onchange = function () { s.disabled = true; rpc('gazete_yazar_sinir', { p_gazete: g.id, p_kad: y.kad, p_sinir: s.value ? +s.value : null }).then(function (r) { tst(s.value ? y.kad + ' günde en çok ' + s.value + ' yazı yayımlar.' : 'Sınır kaldırıldı.'); if (sonra) sonra(r); }, function (x) { s.disabled = false; tst(hata(x), true); }); };
  }
  function taslak(m, g) {
    var a = 'on2_taslak_' + g.id, b = m.querySelector('#gazBaslik'), t = m.querySelector('#gazMetin'); if (!b || !t) return;
    try { var v = JSON.parse(localStorage.getItem(a) || 'null'); if (v && (v.b || v.t)) { b.value = v.b || ''; t.value = v.t || ''; t.dispatchEvent(new Event('input')); t.insertAdjacentHTML('beforebegin', '<p class="kucuk" style="color:#7be8bd">Yarım kalan yazın geri getirildi.</p>'); } } catch (_) {}
    var y = function () { try { if (b.value || t.value) localStorage.setItem(a, JSON.stringify({ b: b.value, t: t.value })); else localStorage.removeItem(a); } catch (_) {} }; b.addEventListener('input', y); t.addEventListener('input', y);
  }
  function taslakSil(id) { try { localStorage.removeItem('on2_taslak_' + id); } catch (_) {} }

  /* ---------------------------------------------------------------- tek dinleyici */
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-on2]'); if (!b) return; var k = b.getAttribute('data-on2');
    if (k === 'topt') return topt(+b.getAttribute('data-id'), +b.getAttribute('data-g'));
    if (k === 'not') { var kad = b.getAttribute('data-kad'); return notYaz(kad, function () { try { oyuncuKart(kad); } catch (_) {} }); }
    if (k === 'takdir') return takdirAc();
    if (k === 'oran') { var i = document.getElementById(b.getAttribute('data-h')); if (!i) return; var v = b.getAttribute('data-v'); if (b.getAttribute('data-tam')) i.dataset.tam = v; else delete i.dataset.tam; i.value = i.type === 'number' ? (b.getAttribute('data-tam') ? Math.floor(+v * 100) / 100 || v : v) : String(Math.floor(+v * 100 + 1e-6) / 100).replace('.', ','); var tam = i.dataset.tam; i.dispatchEvent(new Event('input', { bubbles: true })); if (tam) i.dataset.tam = tam; b.parentNode.querySelectorAll('button').forEach(function (x) { x.setAttribute('aria-pressed', x === b); }); }
  });
  document.addEventListener('input', function (ev) { if (ev.isTrusted && ev.target && ev.target.dataset && ev.target.dataset.tam) delete ev.target.dataset.tam; }, true);

  /* açılış: profil gelince notlar ve hediye (hediye yalnız olduğu günlerde sorulur) */
  var bz = setInterval(function () {
    if (!ben().id) return; clearInterval(bz);
    setTimeout(function () { notAl(); var t = an(); if (t > Date.UTC(2026, 11, 31, 3) && t < Date.UTC(2027, 0, 2, 21)) setTimeout(hediyeBak, 2500 + Math.random() * 4000); }, 1500);
  }, 1500);

  window.ON2 = { hediyeBak: function () { H.bak = false; hediyeBak(); }, gkHtml: gkHtml, toptDugme: toptDugme, notAl: notAl, not: not, notHtml: notHtml, notBul: notBul, notYaz: notYaz, sohbetBaslik: sohbetBaslik, amblem: amblem, kart: kart, valiYer: valiYer, oranHtml: oranHtml, yazarSinir: yazarSinir, taslak: taslak, taslakSil: taslakSil };
  stil();
})();
