/* =====================================================================
   31.12.2026 (Ercan): TAM EKRAN YÖNETİM DUYURUSU — oyuna ilk girişte bir kez görünür.
   İçerik sunucudadır: oyun.uygulama_ayar 'tam_duyuru' (herkese_acik) =
     {kod, acik, bas, bit, resim, resim_alt, ust, baslik, metin:[paragraf…], vurgu, imza, dugme}
   - Satır yoksa, acik=false ise ya da süre dışındaysa hiçbir şey görünmez. Yeni duyuru = yeni kod.
   - resim yalnız docs/duyuru/ içindeki dosyanın adıdır (Pages'ten iner). İnmezse yazı tek başına görünür.
   - Görüldü bilgisi telefonda tutulur; sayım için sunucuya tanitim_tamam(kod) yazılır.
   - Başka pencere, öğretici ya da yazı yazma sürerken bekler; açıkken data-tam-ekran öbür pencereleri bekletir.
   ===================================================================== */
(function () {
  'use strict';
  if (window.SO_TAM_DUYURU) return;
  var RESIM = 'https://feniksklein.github.io/Se-im-Online/duyuru/';
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var ben = function () { try { return D.durum.profil || {}; } catch (_) { return {}; } };
  var anahtar = function (d) { return 'so_tam_duyuru_' + d.kod + '_' + ben().id; };
  var goruldu = {};

  function duyuru() {
    var d = (window.SO_UYGULAMA_AYAR || {}).tam_duyuru;
    if (!d || typeof d !== 'object' || d.acik === false || !/^[a-z0-9_]{3,40}$/.test(d.kod || '') || !d.baslik) return null;
    var t = +an();
    if ((d.bas && t < Date.parse(d.bas)) || (d.bit && t >= Date.parse(d.bit))) return null;
    return d;
  }
  function gorduMu(d) { try { return !!(goruldu[d.kod] || localStorage.getItem(anahtar(d))); } catch (_) { return !!goruldu[d.kod]; } }
  function isaretle(d) {
    goruldu[d.kod] = 1;
    try { localStorage.setItem(anahtar(d), '1'); } catch (_) {}
    try { API.rpc('tanitim_tamam', { p_anahtar: d.kod }).catch(function () {}); } catch (_) {}
  }
  function mesgul() {
    var a = document.activeElement;
    return document.hidden || document.querySelector('#acilis,#modal,.md-tam,[data-tam-ekran],.rh-katman,#ogIsik') || (a && /INPUT|TEXTAREA/.test(a.tagName)) || (window.OYK && document.querySelector('[id$="Ev"]'));
  }
  function stil() {
    if (document.getElementById('tdyStil')) return;
    var s = document.createElement('style'); s.id = 'tdyStil';
    s.textContent = [
      '#tamDuyuru{position:fixed;inset:0;z-index:8900;display:flex;flex-direction:column;background:#101a3a;color:#fff;animation:tdyGel .3s ease-out}',
      '#tamDuyuru .tdy-kay{flex:1;min-height:0;overflow-y:auto;-webkit-overflow-scrolling:touch;overscroll-behavior:contain;padding:calc(env(safe-area-inset-top,0px) + 18px) 18px 24px}',
      '#tamDuyuru .tdy-ic{max-width:520px;margin:0 auto}',
      '#tamDuyuru img{display:block;width:100%;height:auto;border-radius:14px;background:#fff;box-shadow:0 14px 40px rgba(0,0,0,.4)}',
      '#tamDuyuru h2{margin:0 0 16px;font-size:25px;line-height:1.22;font-weight:800;text-wrap:balance;color:#fff}',
      '#tamDuyuru p{margin:16px 0 0;font-size:17px;line-height:1.55;color:#dfe5f6;overflow-wrap:anywhere}',
      '#tamDuyuru p.tdy-v{font-size:19px;line-height:1.4;font-weight:700;color:#ffd98a}',
      '#tamDuyuru p.tdy-i{font-weight:700;color:#fff}',
      '#tamDuyuru .tdy-alt{flex:none;padding:12px 18px calc(env(safe-area-inset-bottom,0px) + 14px);background:#101a3a;border-top:1px solid rgba(255,255,255,.14)}',
      '#tamDuyuru .tdy-alt button{display:block;width:100%;max-width:520px;margin:0 auto;min-height:52px;border:0;border-radius:14px;background:#fff;color:#101a3a;font:inherit;font-size:17px;font-weight:800;cursor:pointer}',
      '#tamDuyuru .tdy-alt button:focus-visible{outline:3px solid #ffd98a;outline-offset:2px}',
      '@keyframes tdyGel{from{opacity:0}to{opacity:1}}@media(prefers-reduced-motion:reduce){#tamDuyuru{animation:none}}'
    ].join('\n');
    document.head.appendChild(s);
  }
  function goster(d) {
    stil();
    var k = document.createElement('div'), r = /^[a-z0-9_-]+\.webp$/.test(d.resim || '') ? d.resim : '';
    k.id = 'tamDuyuru'; k.setAttribute('data-tam-ekran', '1'); k.setAttribute('role', 'dialog'); k.setAttribute('aria-modal', 'true'); k.setAttribute('aria-labelledby', 'tdyBaslik');
    k.innerHTML = '<div class="tdy-kay" tabindex="0"><div class="tdy-ic"><h2 id="tdyBaslik">' + esc(d.baslik) + '</h2>' +
      (r ? '<img src="' + RESIM + r + '?v=1" width="1080" height="1530" alt="' + esc(d.resim_alt) + '">' : '') +
      [].concat(d.metin || []).map(function (x) { return '<p>' + esc(x) + '</p>'; }).join('') +
      (d.vurgu ? '<p class="tdy-v">' + esc(d.vurgu) + '</p>' : '') + (d.imza ? '<p class="tdy-i">' + esc(d.imza) + '</p>' : '') +
      '</div></div><div class="tdy-alt"><button type="button">' + esc(d.dugme || 'Devam et') + '</button></div>';
    var im = k.querySelector('img'); if (im) im.onerror = function () { im.remove(); };
    k.querySelector('button').onclick = function () { isaretle(d); k.remove(); };
    document.body.appendChild(k);
    return k;
  }
  function dene() {
    if (!ben().id || document.getElementById('tamDuyuru')) return;
    var d = duyuru(); if (!d || gorduMu(d) || mesgul()) return;
    goster(d);
  }
  setInterval(dene, 1200);
  window.SO_TAM_DUYURU = { geri: function () { var b = document.querySelector('#tamDuyuru button'); if (!b) return false; b.click(); return true; }, dene: dene, goster: goster, duyuru: duyuru };
})();
