/* =====================================================================
   31.12.2026 · YILBAŞI KUTUSU (window.YBK) — Ercan onayladı: 31.12 11.00 – 01.01 gece 24.00
   Meydan'ın üst alanında ve Gündem'in en üstünde kırmızı düğme; oyuncu bir kere açar, hediyeyi sunucu çeker.
   Sunucu: sql/zz_20261231_yilbasi_kutusu.sql (yilbasi_kutu_durum, yilbasi_kutu_ac). Sunucu yoksa ya da süre bittiyse hiçbir şey görünmez.
   ===================================================================== */
(function () {
  'use strict';
  if (window.YBK) return;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var tl = function (n) { return Math.round(+n || 0).toLocaleString('tr-TR') + '\u00a0₺'; };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var ben = function () { try { return D.durum.profil || {}; } catch (_) { return {}; } };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var PAGES = 'https://feniksklein.github.io/Se-im-Online/', BIT = Date.UTC(2027, 0, 1, 21);
  var S = null, engel = false, z = null, is = false;
  var KUTU = '<svg class="ybk-svg" viewBox="0 0 120 120" aria-hidden="true"><g class="kp"><rect x="14" y="38" width="92" height="22" rx="5" fill="#e3223a"/><rect x="14" y="53" width="92" height="7" fill="#a80f24"/><rect x="51" y="38" width="18" height="22" fill="#ffd36b"/><path d="M60 38C48 12 22 14 25 28c2 9 20 10 35 10zM60 38c12-26 38-24 35-10-2 9-20 10-35 10z" fill="#ffd36b" stroke="#c98f1e" stroke-width="2.500"/><circle cx="60" cy="36" r="7" fill="#ffe7a6" stroke="#c98f1e" stroke-width="2"/></g><rect x="20" y="60" width="80" height="50" rx="5" fill="#c9152c"/><rect x="20" y="60" width="80" height="7" fill="#8d0b1d"/><rect x="51" y="60" width="18" height="50" fill="#f2b93f"/></svg>';

  function stil() {
    if (document.getElementById('ybkStil')) return;
    var s = document.createElement('style'); s.id = 'ybkStil';
    s.textContent = [
      '.ybk-b{all:unset;box-sizing:border-box;pointer-events:auto;position:relative;overflow:hidden;display:flex;align-items:center;gap:12px;width:100%;min-height:66px;margin:9px 0 0;padding:8px 12px 8px 10px;border-radius:14px;cursor:pointer;color:#fff;background:#c9152c;border:2px solid #ffd36b;-webkit-tap-highlight-color:transparent}',
      '.ybk-b:active{transform:scale(.985)}.ybk-b:focus-visible,.ybk-ac:focus-visible{outline:3px solid #fff;outline-offset:2px}',
      '.ybk-b .ybk-svg{width:46px;height:46px;flex:none;filter:drop-shadow(0 2px 3px rgba(0,0,0,.35))}.ybk-b>span{flex:1;min-width:0}.ybk-b b{display:block;font-size:18px;font-weight:800;line-height:1.2}.ybk-b small{display:block;font-size:14px;line-height:1.3;margin-top:2px;color:#ffe3e6}',
      '.ybk-b i{flex:none;font-style:normal;font-weight:800;font-size:16px;color:#7a0a1a;background:#ffd36b;border-radius:10px;padding:10px 16px}',
      '.asagi .md-ust .ybk-b{display:none}',
      '.ybk-g .ybk-b{margin:4px 0 14px}.ybk-s{all:unset;box-sizing:border-box;display:flex;align-items:center;gap:11px;width:100%;min-height:54px;margin:4px 0 14px;padding:8px 13px;border-radius:12px;cursor:pointer;background:rgba(201,21,44,.2);border:1px solid rgba(255,211,107,.45);font-size:15px;line-height:1.35}.ybk-s .ybk-svg{width:30px;height:30px;flex:none}.ybk-s span{min-width:0;overflow-wrap:anywhere}',
      '.ybk-p{text-align:center}.ybk-p .ybk-svg{display:block;width:150px;height:150px;margin:6px auto 8px}.ybk-p h3{font-size:25px;font-weight:800;margin:0 0 6px}.ybk-p p{margin:0 auto 10px;font-size:16px;line-height:1.45;color:var(--txt2,#c9d1e6);max-width:34ch}',
      '.ybk-ac{all:unset;box-sizing:border-box;display:block;width:100%;min-height:62px;margin:14px 0 6px;padding:16px;border-radius:15px;text-align:center;font-size:21px;font-weight:800;color:#fff;background:#d3162e;border:2px solid #ffd36b;cursor:pointer}.ybk-ac[disabled]{opacity:.75}',
      '.ybk-bu{list-style:none;margin:12px 0 0;padding:0;text-align:left}.ybk-bu li{display:flex;justify-content:space-between;gap:12px;padding:10px 0;border-top:1px solid rgba(255,255,255,.12);font-size:15px;line-height:1.35}.ybk-bu li b{white-space:nowrap}.ybk-bu li span{min-width:0;text-align:right;overflow-wrap:anywhere;color:var(--txt2,#c9d1e6)}.ybk-bu li span.k{color:#ffd98a}',
      '.ybk-or{text-align:left;margin-top:6px}.ybk-or summary{min-height:48px;display:flex;align-items:center;font-size:15px;font-weight:700;cursor:pointer}.ybk-or .ybk-bu{margin:0}',
      '.ybk-od{font-size:34px;font-weight:850;line-height:1.15;color:#ffd36b;margin:4px 0 10px;overflow-wrap:anywhere}.ybk-p img{display:block;width:100%;max-width:250px;aspect-ratio:1;object-fit:cover;border-radius:18px;margin:4px auto 12px;background:#22345a}',
      '@media(prefers-reduced-motion:no-preference){.ybk-b::after{content:"";position:absolute;top:0;bottom:0;left:-40%;width:28%;background:linear-gradient(100deg,transparent,rgba(255,255,255,.38),transparent);animation:ybkP 3.4s ease-in-out infinite;pointer-events:none}@keyframes ybkP{0%,55%{left:-40%}100%{left:120%}}.ybk-sal .ybk-svg{animation:ybkS .22s linear infinite}@keyframes ybkS{0%,100%{transform:rotate(-5deg)}50%{transform:rotate(5deg) scale(1.04)}}.ybk-acik .ybk-svg .kp{animation:ybkK .5s ease-out forwards;transform-origin:50% 40%}@keyframes ybkK{to{transform:translateY(-60px) rotate(18deg);opacity:0}}.ybk-son{animation:ybkG .35s ease-out}@keyframes ybkG{from{transform:scale(.8);opacity:0}}}'
    ].join('\n');
    document.head.appendChild(s);
  }
  var acikMi = function () { return !!(S && S.var && !engel && !S.actim && new Date(S.bas).getTime() <= an() && new Date(S.bit).getTime() > an()); };
  function dugme() { stil(); return '<button type="button" class="ybk-b" data-ybk="ac">' + KUTU + '<span><b>Yılbaşı Kutun hazır</b><small>Bir kere aç, hediyen çıksın</small></span><i>Aç</i></button>'; }
  function baslik(a) { return a.kod === 'buyuk' ? tl(a.deger) : a.tur === 'para' ? tl(a.deger) : a.tur === 'cek' ? tl(a.deger) + ' çek' : a.tur === 'kidem' ? '+' + (+a.deger) + ' kıdem' : a.tur === 'esya' ? 'Makam eşyası' : a.tur === 'kart' ? '7 günlük Siyaset Kartı' : a.tur === 'jeton' ? 'İsim değiştirme hakkı' : '2027’nin Şanslısı'; }
  function gundemHtml() { return acikMi() ? dugme() : S && S.var && S.actim ? (stil(), '<button type="button" class="ybk-s" data-ybk="ac">' + KUTU + '<span>Yılbaşı Kutundan çıkan: <b>' + esc(baslik(S.actim)) + '</b></span></button>') : ''; }
  function ciz() {
    var g = document.getElementById('ybkKart'), h; if (g) { h = gundemHtml(); if (g._h !== h) { g._h = h; g.innerHTML = h; } }
    var m = document.getElementById('ybkM'); if (m) { h = acikMi() ? dugme() : ''; if (m._h !== h) { m._h = h; m.innerHTML = h; try { SO_MEYDAN.boy(); } catch (_) {} } }
  }
  function durum() {
    if (is || !ben().id || an() > BIT) return Promise.resolve(); is = true; clearTimeout(z);
    return API.rpc('yilbasi_kutu_durum', {}).then(function (r) {
      S = r; ciz(); if (!r || !r.var) return;
      var b = new Date(r.bas).getTime() - an(), s = new Date(r.bit).getTime() - an(), k = b > 0 ? b + 500 + Math.random() * 20000 : s + 500;
      if (k < 864e5 * 2) z = setTimeout(function () { b > 0 ? durum() : ciz(); }, k);
    }, function () {}).then(function () { is = false; });
  }
  function buyukler() {
    return '<ul class="ybk-bu">' + (S.buyuk || []).map(function (b) { return '<li><b>' + tl(b.tutar) + '</b><span' + (b.ad ? '' : ' class="k"') + '>' + (b.ad ? 'Kazanan: ' + esc(b.ad) : 'Sahibini bekliyor') + '</span></li>'; }).join('') + '</ul>';
  }
  function oranlar() {
    return '<details class="ybk-or"><summary>Şans oranları</summary><ul class="ybk-bu">' + (S.oranlar || []).map(function (o) { return '<li><b style="white-space:normal">' + esc(o.ad) + '</b><span style="white-space:nowrap">%' + (+o.sans).toLocaleString('tr-TR') + '</span></li>'; }).join('') + '<li><b>Büyük ödüller</b><span>1 kişiye 1.000.000 ₺, 4 kişiye 250.000 ₺</span></li></ul><p style="text-align:left;max-width:none;font-size:14px;margin-top:8px">Makam karakteri olmayana çek ve eşya yerine para çıkar.</p></details>';
  }
  function ac() {
    if (!S || !S.var) return; if (S.actim) return sonuc(S.actim); stil();
    var m = modal('<div class="ybk-p">' + KUTU + '<h3>Yılbaşı Kutusu</h3><p>Boş çıkmaz. Yalnız bir kere açabilirsin, her telefondan bir kutu açılır.</p>' + (S.yeni ? '<p>Kutu başladıktan sonra açılan hesaplara yılbaşı kokinası ve +1 kıdem çıkar.</p>' : '') +
      '<button type="button" class="ybk-ac">Kutuyu aç</button>' + buyukler() + oranlar() + '<p style="margin-top:12px;font-size:14px">1 Ocak gece yarısına kadar açık.</p></div>');
    var b = m.querySelector('.ybk-ac'), p = m.querySelector('.ybk-p');
    b.onclick = function () {
      if (b.disabled) return; b.disabled = true; b.textContent = 'Açılıyor…'; p.classList.add('ybk-sal'); try { p.closest('.modal').scrollTop = 0; } catch (_) {}
      var t0 = Date.now();
      API.rpc('yilbasi_kutu_ac', {}).then(function (r) {
        S.actim = r; try { if (r.para != null && D.durum.profil.cuzdan) D.durum.profil.cuzdan.para = r.para; } catch (_) {}
        setTimeout(function () {
          p.classList.remove('ybk-sal'); p.classList.add('ybk-acik'); ciz();
          setTimeout(function () { if (m.isConnected) sonuc(r, true); }, 520);
          try { if (window.MGZ && MGZ.durumYukle && /kart|jeton/.test(r.tur)) MGZ.durumYukle(); } catch (_) {}
        }, Math.max(0, 1300 - (Date.now() - t0)));
      }, function (x) {
        var h = hata(x); if (/telefondan/.test(h)) { engel = true; ciz(); modalKapat(); try { toast(h, true); } catch (_) {} return; }
        p.classList.remove('ybk-sal'); b.disabled = false; b.textContent = 'Yeniden dene'; try { toast(h, true); } catch (_) {}
      });
    };
  }
  function sonuc(a, yeni) {
    stil();
    var git = /^(cek|esya)$/.test(a.tur) || a.tur === 'unvan' ? (window.KRKE && KRKE.varMi && KRKE.varMi() ? ['Mağazaya git', function () { KRKE.ac('magaza'); }] : null) : null;
    if (a.tur === 'esya' && git) git[0] = 'Odama git', git[1] = function () { KRKE.ac('oda'); };
    var m = modal('<div class="ybk-p ybk-son">' + (a.tur === 'esya' && a.urun ? '<img src="' + PAGES + 'karakter/foto/' + esc(a.urun) + '.webp?v=1" alt="">' : KUTU) + '<h3>' + (a.kod === 'buyuk' ? 'Büyük ödül senin!' : yeni ? 'Hediyen çıktı!' : 'Yılbaşı hediyen') + '</h3><div class="ybk-od">' + esc(baslik(a)) + '</div><p>' + esc(a.metin) + '</p><p>Yılbaşı kokinası da senin. Yeni yılın kutlu olsun!</p>' +
      (git ? '<button type="button" class="btn" data-y="git">' + git[0] + '</button>' : '') + '<button type="button" class="btn' + (git ? ' ikinci' : '') + '" data-y="kapa">Tamam</button></div>');
    m.addEventListener('click', function (ev) { var b = ev.target.closest && ev.target.closest('[data-y]'); if (!b) return; modalKapat(); if (b.getAttribute('data-y') === 'git') try { git[1](); } catch (_) {} });
  }
  document.addEventListener('click', function (ev) { var b = ev.target.closest && ev.target.closest('[data-ybk]'); if (b) { ev.stopPropagation(); ac(); } }, true);
  document.addEventListener('visibilitychange', function () { if (!document.hidden && S && S.var && !S.actim) ciz(); });

  if (typeof window.sandikGundemHtml === 'function') { var e0 = window.sandikGundemHtml; window.sandikGundemHtml = function () { var h = ''; try { h = e0.apply(this, arguments) || ''; } catch (_) {} return '<div id="ybkKart" class="ybk-g">' + gundemHtml() + '</div>' + h; }; }
  window.YBK = { meydan: function () { return '<div id="ybkM">' + (acikMi() ? dugme() : '') + '</div>'; }, bekliyor: function () { return !!(S && S.var && !engel && an() < new Date(S.bit).getTime()); }, durum: durum, ac: ac, _: function () { return S; } };
  if (an() < BIT) { var bz = setInterval(function () { if (!ben().id) return; clearInterval(bz); durum(); }, 1200); }
})();
