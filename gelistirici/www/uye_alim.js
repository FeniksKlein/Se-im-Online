/* 27.12.2026 · ONAYLI ÜYE ALIMI (Ercan: "İsteyen parti üye alımını onayla yapabilsin").
   Arka uç: sql/zz_20261227_uye_alim_onay.sql → parti_uye_alim (okur), parti_uye_alim_ayar, parti_uye_basvur, parti_uye_basvuru_geri_al, parti_uye_karar.
   · Parti sayfası: başvuranda "Üyelik başvurun" kartı (geri çekme), yetkilide "Üye alımı" kapısı.
   · uyeAlimAc(partiId): ayar + bekleyen başvurular + son kararlar. Makam'daki "Masandaki işler" de buraya getirir.
   · partiyeKatil'i ve partiDetay'ı EN DIŞTAN sarar (mv_parti_basvuru.js, parti_sekmeler.js ve genel_baskanlik.js'ten SONRA).
   Yetki sunucuda doğrulanır. Eski sunucuda (parti_uye_alim yoksa) ekran eskisi gibi davranır. */
(function () {
  'use strict';
  if (window.SO_UYE_ALIM_V1) return;
  window.SO_UYE_ALIM_V1 = true;

  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); };
  var hata = function (err) { var m = String((err && err.message) || err || ''); return typeof hataCevir === 'function' ? hataCevir(m) : m; };
  var zaman = function (x) { try { return new Date(x).toLocaleString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); } catch (_) { return ''; } };
  var profil = function () { try { return (D && D.durum && D.durum.profil) || {}; } catch (_) { return {}; } };
  var al = function (pid) { return API.rpc('parti_uye_alim', { p_parti: Number(pid) }); };

  function css() {
    if (document.getElementById('uaCss')) return;
    var s = document.createElement('style'); s.id = 'uaCss';
    s.textContent = '.ua *{box-sizing:border-box}.ua-sec{display:flex;gap:12px;align-items:flex-start;width:100%;min-height:48px;text-align:left;padding:12px;margin-top:8px;border-radius:12px;border:1px solid var(--line2,var(--line));background:var(--bg);color:inherit}' +
      '.ua-sec.sec{border-color:var(--ink)}.ua-sec i{flex:0 0 20px;height:20px;border-radius:50%;border:2px solid var(--line2,var(--line));margin-top:1px}.ua-sec.sec i{border:6px solid var(--ink)}' +
      '.ua-sec b,.ua-kapi b{display:block;font-size:15px;line-height:1.3;color:var(--txt)}.ua-sec small,.ua-kapi small{display:block;font-size:14px;line-height:1.4;color:var(--mut);margin-top:2px}' +
      '.ua-kapi{display:flex;align-items:center;gap:12px;width:100%;min-height:56px;text-align:left;color:inherit}.ua-kapi span{flex:1;min-width:0}.ua-kapi em{font-style:normal;min-width:26px;height:26px;padding:0 8px;border-radius:13px;background:var(--al);color:#fff;font-size:13px;font-weight:800;display:flex;align-items:center;justify-content:center}' +
      '.ua-b{padding:14px 0;border-top:1px solid var(--line)}.ua-b:first-of-type{border-top:0}.ua-b>b{font-size:16px;overflow-wrap:anywhere}.ua-not{margin:8px 0 0;padding:10px 12px;border-radius:10px;background:var(--panel2);font-size:14.5px;line-height:1.5;overflow-wrap:anywhere;white-space:pre-wrap}' +
      '.ua-d{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:10px}.ua-d .btn{margin:0;min-height:46px;min-width:0}.ua-d .btn.genis{grid-column:1/-1}';
    document.head.appendChild(s);
  }

  /* ---------- Katıl düğmesi ---------- */
  var eskiKatil = window.partiyeKatil;
  if (typeof eskiKatil === 'function') {
    window.partiyeKatil = async function (id) {
      var v; try { v = await al(id); } catch (_) { return eskiKatil.apply(this, arguments); }
      if (!v || !v.gerek) return eskiKatil.apply(this, arguments);
      if (v.basvurum && Number(v.basvurum.parti_id) === Number(id)) return toast('Bu partiye zaten başvurdun; karar bekleniyor.');
      if (v.ret_bitis) return toast('Bu parti başvurunu reddetti. ' + zaman(v.ret_bitis) + ' tarihinden sonra yeniden başvurabilirsin.', true);
      css();
      var ben = profil();
      var m = modal('<div class="ua"><h3 style="font-size:19px;font-weight:800">' + esc(v.kisa) + ' üyelik başvurusu</h3>' +
        '<p class="alt" style="margin-top:6px">Bu parti üyelerini başvuruyla alıyor. Kabul edilince üye olursun; 48 saat içinde karar verilmezse başvurun kabul edilmiş sayılır.</p>' +
        (ben.parti ? '<p class="alt">Kabul edilene kadar ' + esc(ben.parti.kisa) + ' üyesi kalırsın. Kabul edildiği an ondan ayrılırsın; sonuçlanmamış adaylıkların' + (ben.gb ? ', <b>genel başkanlığın</b>' : '') + (ben.gby ? ', yardımcılığın' : '') + ' düşer.</p>' : '<p class="alt">Bağımsız adaylığın varsa kabul edildiğin an düşer.</p>') +
        (v.basvurum ? '<p class="alt"><b>' + esc(v.basvurum.parti) + ' partisindeki bekleyen başvurun iptal olur.</b> Aynı anda tek partiye başvurabilirsin.</p>' : '') +
        '<div class="alan"><label for="uaNot">Kendini tanıt (isteğe bağlı)</label><textarea class="alanmetin" id="uaNot" maxlength="300" style="width:100%;min-height:96px;font-size:16px" placeholder="Neden bu partiye katılmak istiyorsun?"></textarea></div>' +
        '<div class="hata-metin" id="uaHata"></div><button class="btn altin" id="uaGonder">Başvur</button><button class="btn ikinci" id="uaVazgec">Vazgeç</button></div>');
      m.querySelector('#uaVazgec').onclick = function () { modalKapat(); };
      m.querySelector('#uaGonder').onclick = async function () {
        var b = m.querySelector('#uaGonder'); b.disabled = true; m.querySelector('#uaHata').textContent = '';
        try {
          var r = await API.rpc('parti_uye_basvur', { p_parti: Number(id), p_mesaj: m.querySelector('#uaNot').value });
          modalKapat();
          toast(r && r.uye_basvuru ? 'Başvurun iletildi. Kabul edilince bildirim gelir.' : 'Partiye katıldın.');
          try { await durumYenile(); } catch (_) {}
          yenidenCiz(); kartKoy(Number(id)).catch(function () {});
        } catch (err) { b.disabled = false; m.querySelector('#uaHata').textContent = hata(err); }
      };
    };
  }

  window.uyeBasvuruGeriAl = async function () {
    if (!(await onayla('Başvurunu geri çek', 'Üyelik başvurun iptal edilir. İstersen daha sonra yeniden başvurabilirsin.', 'Geri çek', true))) return;
    var pid = null;
    try { pid = (await API.rpc('parti_uye_basvuru_geri_al')).parti_id; toast('Başvurun geri çekildi.'); } catch (err) { toast(hata(err), true); }
    yenidenCiz(); if (pid) kartKoy(Number(pid)).catch(function () {});
  };

  /* ---------- Parti sayfasındaki kart ---------- */
  function kartHtml(v, pid) {
    if (v.karar_verebilir) {
      var n = Number(v.bekleyen || 0);
      return '<div class="kart ua" id="uyeAlimKart"><button type="button" class="ua-kapi" onclick="uyeAlimAc(' + pid + ')"><span><b>Üye alımı</b><small>' +
        (v.onay ? (n ? n + ' başvuru karar bekliyor' : 'Başvuru ve onayla · bekleyen yok') : 'Herkese açık' + (v.ayarlayabilir ? ' · onaya bağlayabilirsin' : '')) + '</small></span>' + (n ? '<em>' + n + '</em>' : '') + '<b aria-hidden="true">›</b></button></div>';
    }
    if (v.uyeyim) return '';
    var b = v.basvurum;
    if (b && Number(b.parti_id) === Number(pid)) return '<div class="kart ua" id="uyeAlimKart"><h3>Üyelik başvurun bekliyor</h3><p class="alt">En geç ' + esc(zaman(b.son)) + ' tarihinde sonuçlanır. Beklerken başka bir partiye geçersen bu başvuru kendiliğinden düşer.</p>' +
      (b.mesaj ? '<div class="ua-not">' + esc(b.mesaj) + '</div>' : '') + '<button class="btn tehlike" style="min-height:46px" onclick="uyeBasvuruGeriAl()">Başvurumu geri çek</button></div>';
    if (v.gerek) return '<div class="kart ua" id="uyeAlimKart"><h3>Üyelik başvuruyla</h3><p class="alt">Bu parti yeni üyeleri başvurularını değerlendirerek alıyor.' + (v.ret_bitis ? ' Son başvurun reddedildi; ' + esc(zaman(v.ret_bitis)) + ' tarihinden sonra yeniden başvurabilirsin.' : '') + '</p></div>';
    return '';
  }
  async function kartKoy(pid) {
    var v; try { v = await al(pid); } catch (_) { return; }
    var kok = document.getElementById('icerik'), im = kok && kok.querySelector('[onclick^="aliciBagisModal(\'parti\',' + pid + ',"]');
    if (!v || !im) return;   // bu arada başka ekrana geçilmiş
    var eski = document.getElementById('uyeAlimKart'); if (eski) eski.remove();
    var bekliyor = v.basvurum && Number(v.basvurum.parti_id) === Number(pid);
    if (v.gerek) kok.querySelectorAll('[onclick="partiyeKatil(' + pid + ')"]').forEach(function (d) { d.style.display = bekliyor ? 'none' : ''; d.textContent = 'Üyelik başvurusu yap'; });
    var h = kartHtml(v, pid); if (!h) return;
    css();
    var bar = kok.querySelector('.ps-bar') || im.closest('.kart');
    bar.insertAdjacentHTML('afterend', h);
  }
  function sar() {
    if (typeof window.partiDetay !== 'function' || window.partiDetay._ua) return;
    var eski = window.partiDetay;
    var yeni = async function (id) { var r = await eski.apply(this, arguments); kartKoy(Number(id)).catch(function () {}); return r; };
    Object.keys(eski).forEach(function (k) { yeni[k] = eski[k]; });
    yeni._ua = true; window.partiDetay = yeni; try { partiDetay = yeni; } catch (_) {}
  }
  sar();

  /* ---------- Üye alımı ekranı ---------- */
  var DURUM = { kabul: 'Kabul edildi', ret: 'Reddedildi', iptal: 'Düştü', otomatik: 'Kendiliğinden kabul edildi' };
  function secenek(ad, alt, secili, is) { return '<button type="button" class="ua-sec' + (secili ? ' sec' : '') + '" aria-pressed="' + !!secili + '" onclick="' + is + '"><i></i><span><b>' + ad + '</b><small>' + alt + '</small></span></button>'; }
  function ciz(v) {
    css();
    var pid = Number(v.parti_id), l = v.liste || [], g = v.gecmis || [], h = '<div class="ua">';
    if (v.ayarlayabilir) {
      h += '<div class="kart"><h2>Partiye nasıl üye olunur?</h2>' +
        secenek('Herkese açık', 'Katıl düğmesine basan hemen üye olur.', !v.onay, 'uyeAlimAyar(' + pid + ',false)') +
        secenek('Başvuru ve onayla', 'Oyuncu başvurur, kabul edersen üye olur. 48 saat karar verilmezse kabul edilmiş sayılır.', v.onay, 'uyeAlimAyar(' + pid + ',true,\'' + (v.karar === 'myk' ? 'myk' : 'gb') + '\')') + '</div>';
      if (v.onay) h += '<div class="kart"><h2>Kim karar verir?</h2>' +
        secenek('Ben ve yetki verdiğim yardımcılar', 'Yardımcının yetkilerinden “Üye kabulü”nü işaretle.', v.karar !== 'myk', 'uyeAlimAyar(' + pid + ',true,\'gb\')') +
        secenek('Bütün MYK', 'Genel başkan ve bütün yardımcılar; birinin kararı yeter.', v.karar === 'myk', 'uyeAlimAyar(' + pid + ',true,\'myk\')') +
        '<p class="alt" style="margin-top:10px">Şu an karar verebilenler: <b>' + esc((v.yetkililer || []).join(', ')) + '</b></p>' +
        (v.karar !== 'myk' && typeof window.gbmKurmayAc === 'function' ? '<button class="btn ikinci" onclick="gbmKurmayAc()">Yardımcıya yetki ver</button>' : '') + '</div>';
    }
    h += '<div class="kart"><h2>Bekleyen başvurular' + (v.bekleyen ? ' (' + Number(v.bekleyen) + ')' : '') + '</h2>' + (l.length ? l.map(function (x) {
      return '<div class="ua-b"><b>' + esc(x.ad || x.kad) + '</b><div class="kucuk">' + esc(x.il || '') + ' · ' + (x.parti ? 'şu an ' + esc(x.parti) + ' üyesi' : 'bağımsız') + ' · ' + (Number(x.gun) ? Number(x.gun) + ' gündür oyunda' : 'bugün başladı') + '</div>' +
        '<div class="kucuk">Son karar: ' + esc(zaman(x.son)) + '</div>' + (x.mesaj ? '<div class="ua-not">' + esc(x.mesaj) + '</div>' : '') +
        '<div class="ua-d">' + (typeof window.gbmCvKat === 'function' ? '<button class="btn ikinci genis" data-ua-cv="' + esc(x.kad) + '">Özgeçmişine bak</button>' : '') +
        '<button class="btn altin" onclick="uyeAlimKarar(' + Number(x.id) + ',true,this)">Kabul et</button><button class="btn tehlike" onclick="uyeAlimKarar(' + Number(x.id) + ',false,this)">Reddet</button></div></div>';
    }).join('') + (v.bekleyen > l.length ? '<p class="kucuk">İlk ' + l.length + ' başvuru gösteriliyor; karar verdikçe diğerleri gelir.</p>' : '') : '<div class="bos">Bekleyen başvuru yok.</div>') + '</div>';
    if (g.length) h += '<div class="kart"><h2>Son 7 günün kararları</h2>' + g.map(function (x) {
      return '<div class="liste-satir"><div class="orta" style="min-width:0"><b>' + esc(x.ad || x.kad) + '</b><div class="kucuk">' + esc(DURUM[x.durum] || x.durum) + (x.durum === 'iptal' && x.neden ? ': ' + esc(x.neden) : '') + (x.karar_veren ? ' · ' + esc(x.karar_veren) : '') + ' · ' + esc(zaman(x.karar_at)) + '</div></div></div>'; }).join('') + '</div>';
    iskelet('Üye alımı', h + '</div>', { geri: true });
    document.querySelectorAll('[data-ua-cv]').forEach(function (b) { b.onclick = function () { window.gbmCvKat(b.getAttribute('data-ua-cv')); }; });
  }
  async function ekran(pid) {
    yukleniyor('Üye alımı');
    var v; try { v = await al(pid); } catch (err) { return iskelet('Üye alımı', '<div class="bos">' + esc(hata(err)) + '</div>', { geri: true }); }
    if (!v || !v.karar_verebilir) return iskelet('Üye alımı', '<div class="bos">Üyelik başvurularını genel başkan ve üye kabulü yetkisi verdiği yardımcılar görür.</div>', { geri: true });
    ciz(v);
  }
  window.uyeAlimAc = function (pid) { pid = pid || (profil().parti && profil().parti.id); if (pid) ekranAc(function () { return ekran(Number(pid)); }); };
  window.uyeAlimAyar = async function (pid, onay, karar) {
    var v; try { v = await al(pid); } catch (err) { return toast(hata(err), true); }
    if (!!v.onay === !!onay && (!onay || v.karar === karar)) return;
    if (!onay && Number(v.bekleyen) > 0 && !(await onayla('Üyeliği herkese aç', 'Bekleyen ' + Number(v.bekleyen) + ' başvuru birkaç dakika içinde kabul edilir. İstemediklerini önce reddet.', 'Herkese aç'))) return;
    try { ciz(await API.rpc('parti_uye_alim_ayar', { p_onay: !!onay, p_karar: karar || v.karar || 'gb' })); toast(onay ? 'Üye alımı başvuru ve onayla.' : 'Üye alımı herkese açık.'); }
    catch (err) { toast(hata(err), true); }
  };
  window.uyeAlimKarar = async function (id, kabul, dugme) {
    if (!kabul && !(await onayla('Başvuruyu reddet', 'Oyuncu aynı partiye 24 saat boyunca yeniden başvuramaz.', 'Reddet', true))) return;
    if (dugme) dugme.disabled = true;
    try { ciz(await API.rpc('parti_uye_karar', { p_id: id, p_kabul: !!kabul })); toast(kabul ? 'Başvuru kabul edildi; oyuncu partine katıldı.' : 'Başvuru reddedildi.'); }
    catch (err) { toast(hata(err), true); yenidenCiz(); }
  };
})();
