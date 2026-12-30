/* =====================================================================
   31.12.2026 · GENELKURMAY (window.GNK): subaylık, rütbeler, görevler ve Askerî Şûra (oyuncu önerisi 17)
   Sunucu: sql/zz_20261231_genelkurmay.sql. Modül 'genelkurmay' kapalıyken yalnız yöneticiler görür. Rütbe işaretleri kendi çizimimizdir, gerçek kurum amblemi kullanılmaz.
   ===================================================================== */
(function () {
  'use strict';
  if (window.GNK) return;
  var esc = function (v) { return String(v == null ? '' : v).replace(/[&<>"']/g, function (c) { return '&#' + c.charCodeAt(0) + ';'; }); };
  var rpc = function (f, a) { return API.rpc(f, a || {}); };
  var hata = function (x) { var m = (x && x.message) || String(x || ''); try { return hataCevir(m); } catch (_) { return m; } };
  var tst = function (m, k) { try { toast(m, k); } catch (_) {} };
  var tl = function (n) { return Math.round(+n || 0).toLocaleString('tr-TR') + '\u00a0₺'; };
  var zaman = function (z) { try { var d = new Date(z), o = { timeZone: 'Europe/Istanbul' }; return d.toLocaleDateString('tr-TR', { timeZone: o.timeZone, day: 'numeric', month: 'long', weekday: 'long' }) + ' ' + d.toLocaleTimeString('tr-TR', { timeZone: o.timeZone, hour: '2-digit', minute: '2-digit' }).replace(':', '.'); } catch (_) { return ''; } };
  var gun = function (z) { try { return new Date(z).toLocaleDateString('tr-TR', { timeZone: 'Europe/Istanbul', day: 'numeric', month: 'long', year: 'numeric' }); } catch (_) { return ''; } };
  var an = function () { try { return simdi(); } catch (_) { return Date.now(); } };
  var kalan = function (z) { var s = Math.max(0, new Date(z).getTime() - an()) / 36e5; return s >= 24 ? Math.floor(s / 24) + ' gün ' + Math.floor(s % 24) + ' saat' : s >= 1 ? Math.floor(s) + ' saat' : Math.ceil(s * 60) + ' dakika'; };
  var KURAL = 'Subay partiye giremez, aday olamaz, mitinge ve eyleme katılamaz. Seçimlerde oy kullanır, şirketi ve evi kendisinde kalır. İstediğin an ayrılırsın, 7 gün sonra siyasete girebilirsin.';
  var S = { d: null, t: 'gorev' };
  function acik() { try { return !!D.durum.profil.yonetici || !!(window.UZAKTAN && UZAKTAN.durum && UZAKTAN.durum.rev != null && UZAKTAN.durum.moduller.genelkurmay === true); } catch (_) { return false; } }

  function stil() {
    if (document.getElementById('gnkStil')) return;
    var s = document.createElement('style'); s.id = 'gnkStil';
    s.textContent = [
      '.gn-ust{display:flex;gap:14px;align-items:center;padding:16px;border-radius:18px;background:linear-gradient(150deg,#3c4a2c,#1f2a1c);border:1px solid rgba(210,171,92,.4);color:#f3ead2;margin-bottom:12px}.gn-ust>div{flex:1;min-width:0}.gn-ust small{display:block;font-size:14px;line-height:1.35;color:#d9d2b4}.gn-ust b{display:block;font-size:22px;line-height:1.15;font-weight:800;overflow-wrap:anywhere;margin:1px 0 3px}',
      '.gn-cb{height:10px;border-radius:6px;background:rgba(0,0,0,.4);overflow:hidden;margin:8px 0 5px}.gn-cb i{display:block;height:100%;background:#d2ab5c}.gn-p{font-size:15px;line-height:1.45;color:var(--txt2,#c9d1e6);margin:6px 0 0}.gn-p b{color:inherit;font-weight:750}.gn-u{color:#ffd98a}',
      '.gn-sek{display:flex;gap:7px;margin:0 0 12px}.gn-sek button{flex:1;min-height:46px;border-radius:14px;border:1px solid rgba(255,255,255,.14);background:rgba(255,255,255,.05);color:inherit;font:inherit;font-size:16px;font-weight:700;cursor:pointer}.gn-sek button[aria-pressed=true]{background:#f3ead2;color:#22301a;border-color:#f3ead2}',
      '.gn-g{display:flex;gap:12px;align-items:center;padding:12px 0;border-top:1px solid rgba(255,255,255,.1)}.gn-g:first-of-type{border-top:0}.gn-g>div{flex:1;min-width:0}.gn-g b{display:block;font-size:16.5px;overflow-wrap:anywhere}.gn-g small{display:block;font-size:14px;line-height:1.35;color:var(--txt2,#b9c3de)}.gn-g .btn{width:auto;flex:none;margin:0;min-height:46px;padding:0 16px}.gn-ok{flex:none;font-weight:700;font-size:15px;color:#7be8bd}',
      '.gn-r{border-radius:12px;background:rgba(255,255,255,.05);margin:6px auto 0;overflow:hidden}.gn-r summary{display:flex;align-items:center;gap:10px;min-height:50px;padding:5px 12px;cursor:pointer;list-style:none;font-size:16px;font-weight:700}.gn-r summary::-webkit-details-marker{display:none}.gn-r summary span{flex:1;min-width:0}.gn-r summary i{font-style:normal;font-weight:600;color:var(--txt2,#b9c3de);font-variant-numeric:tabular-nums}.gn-r[open]{width:100%!important}.gn-r div{padding:0 12px 10px}.gn-r button{display:flex;width:100%;min-height:44px;align-items:center;gap:8px;background:none;border:0;border-top:1px solid rgba(255,255,255,.08);color:inherit;font:inherit;font-size:15.5px;text-align:left;cursor:pointer}.gn-r button span{flex:1;min-width:0;overflow-wrap:anywhere}.gn-r button small{color:var(--txt2,#b9c3de);font-size:14px}',
      '.gn-m{padding:12px 0;border-top:1px solid rgba(255,255,255,.1)}.gn-m>b{font-size:16.5px}.gn-m .iki{display:flex;gap:8px;margin-top:9px}.gn-m .iki button{flex:1;min-height:46px;border-radius:12px;border:1px solid rgba(255,255,255,.18);background:rgba(255,255,255,.06);color:inherit;font:inherit;font-size:16px;font-weight:700;cursor:pointer}.gn-m .iki button[aria-pressed=true].e{background:#1f9d6b;border-color:#7be8bd;color:#fff}.gn-m .iki button[aria-pressed=true].h{background:#8b2f35;border-color:#ff9a9f;color:#fff}.gn-m .iki button:disabled{opacity:.6}',
      '.gn-uy{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}.gn-uy span{padding:6px 10px;border-radius:10px;background:rgba(255,255,255,.06);font-size:14px;line-height:1.3}.gn-uy .o{background:rgba(31,157,107,.28)}.gn-uy small{display:block;color:var(--txt2,#b9c3de);font-size:13px}.gn-emir{border-left:4px solid #d2ab5c;padding:4px 0 4px 12px;font-size:16px;line-height:1.45;overflow-wrap:anywhere}.gn-i{flex:none;display:block}'
    ].join('\n');
    document.head.appendChild(s);
  }

  /* rütbe işareti: teğmen–yüzbaşı 1–3 baklava, binbaşı–albay dallı 1–2 baklava, generaller dallı 1–3 yıldız */
  function isaret(no, boy) {
    boy = boy || 40; var n = no <= 3 ? no : no <= 5 ? no - 3 : no - 5, y = no >= 6, dal = no >= 4, a = n === 1 ? [32] : n === 2 ? [24, 40] : [18, 32, 46], cy = dal ? 28 : 32;
    var yil = function (x) { var p = ''; for (var i = 0; i < 10; i++) { var r = i % 2 ? 3.4 : 8, t = -Math.PI / 2 + i * Math.PI / 5; p += (i ? 'L' : 'M') + (x + r * Math.cos(t)).toFixed(1) + ' ' + (cy + r * Math.sin(t)).toFixed(1); } return '<path d="' + p + 'z"/>'; };
    return '<svg class="gn-i" width="' + boy + '" height="' + boy + '" viewBox="0 0 64 64" aria-hidden="true"><path d="M32 2 58 11v22c0 15-11 24-26 29C17 57 6 48 6 33V11z" fill="#54663a" stroke="#d2ab5c" stroke-width="3"/><g fill="#f0cf86">' + a.map(function (x) { return y ? yil(x) : '<path d="M' + x + ' ' + (cy - 8) + 'l6 8-6 8-6-8z"/>'; }).join('') + '</g>' + (dal ? '<path d="M18 42c4 8 10 10 14 11 4-1 10-3 14-11M21 47l-5 1M26 51l-3 4M43 47l5 1M38 51l3 4" fill="none" stroke="#f0cf86" stroke-width="2.6" stroke-linecap="round"/>' : '') + '</svg>';
  }
  function rut(no) { return (S.d.rutbeler || []).filter(function (r) { return r.no === no; })[0] || {}; }

  async function ekran() {
    stil(); if (!S.d) yukleniyor('Genelkurmay');
    try { S.d = await rpc('asker_durum'); } catch (x) { return iskelet('Genelkurmay', '<div class="kart"><p class="alt">' + esc(hata(x)) + '</p></div>', { geri: true }); }
    ciz();
  }
  function ciz() {
    var d = S.d, b = d.ben, h = (d.acik ? '' : '<div class="kart"><p class="gn-p gn-u" style="margin:0">Bu bölüm henüz açılmadı. Şu an yalnız yöneticiler bakabiliyor, işlem yapılamıyor.</p></div>');
    if (d.gkb_secim && d.yetki.cb) h += '<div class="kart"><h2>Genelkurmay Başkanı\'nı seç</h2><p class="gn-p">Askerî Şûra bu adları önerdi. ' + kalan(d.gkb_secim.son) + ' içinde seçmezsen en çok oy alan göreve gelir.</p>' + (d.gkb_secim.adaylar || []).map(function (a) { return '<div class="gn-g"><div><b>' + esc(a.ad) + '</b><small>' + esc(a.rutbe) + ' · ' + esc(a.il) + '</small></div><button type="button" class="btn" data-gn="ata" data-k="' + esc(a.kad) + '" data-a="' + esc(a.ad) + '">Ata</button></div>'; }).join('') + '</div>';
    if (b) {
      var r = rut(b.rutbe), g = b.gerekli, y = g ? Math.min(100, Math.round(b.puan * 100 / g)) : 100;
      h += '<div class="gn-ust">' + isaret(b.rutbe, 72) + '<div><small>' + esc(r.ad) + (b.rutbe === 8 ? ' · Genelkurmay Başkanı' : '') + '</small><b>' + esc(b.ad) + '</b>' + (g ? '<div class="gn-cb"><i style="width:' + y + '%"></i></div><small>' + (b.puan >= g ? b.puan + ' puan. ' + esc(rut(b.rutbe + 1).ad) + ' için Şûra listesine gireceksin.' : b.puan + ' puan. ' + esc(rut(b.rutbe + 1).ad) + ' için ' + (g - b.puan) + ' puan kaldı.') + '</small>' : '<small>' + (b.rutbe === 8 ? 'Görevin ' + gun(b.gorev_bit) + ' gününe kadar.' : b.puan + ' puan. Genelkurmay Başkanlığı için Şûra önerir, Cumhurbaşkanı atar.') + '</small>') + '</div></div>';
    } else if (d.engel) h += '<div class="gn-ust">' + isaret(8, 64) + '<div><b>Genelkurmay</b><small>' + doluluk() + ' / ' + d.kadro + ' subay görevde. Partisi ve makamı olmayan oyuncular subay olabilir.</small></div></div>';
    else h += '<div class="gn-ust">' + isaret(1, 72) + '<div><small>' + doluluk() + ' / ' + d.kadro + ' subay görevde</small><b>Subay ol</b><small>Siyaset dışında bir kariyer. Teğmen başlar, görev yaptıkça yükselirsin.</small></div></div><div class="kart"><button type="button" class="btn" style="margin-top:0" data-gn="ol">Teğmen olarak başla</button><p class="gn-p">' + KURAL + '</p></div>';
    h += '<div class="gn-sek">' + [['gorev', 'Görevler'], ['kadro', 'Kadro'], ['sura', 'Şûra']].map(function (x) { return '<button type="button" data-gn="sek" data-k="' + x[0] + '" aria-pressed="' + (S.t === x[0]) + '">' + x[1] + '</button>'; }).join('') + '</div>' + (S.t === 'kadro' ? kadro() : S.t === 'sura' ? sura() : gorev());
    iskelet('Genelkurmay', h, { geri: true });
  }
  function doluluk() { return (S.d.rutbeler || []).reduce(function (a, r) { return a + r.kisi.length; }, 0); }

  function gorev() {
    var d = S.d, b = d.ben, y = d.yetki || {}, h = d.emir ? '<div class="kart"><h2>Genelkurmay Başkanı\'nın emri</h2><p class="gn-emir">' + esc(d.emir.metin) + '</p><p class="gn-p">' + zaman(d.emir.zaman) + '</p></div>' : '';
    (y.afet || []).forEach(function (f) { h += '<div class="kart"><h2>' + esc(f.il) + ': ' + esc(f.olay) + '</h2><p class="gn-p">Askerî birlik isteyebilirsin. En az 3 subay gelirse işletmelerin zararı %10 daha azalır. Son ' + kalan(f.bit) + '.</p><button type="button" class="btn" data-gn="birlik" data-id="' + (+f.id) + '">Birlik iste</button></div>'; });
    h += '<div class="kart"><h2>' + (b ? 'Bugünkü görevlerin' : 'Açık görevler') + '</h2>';
    if (b) h += '<div class="gn-g"><div><b>Nöbet</b><small>Günde bir kez, 4 puan</small></div>' + (b.nobet ? '<span class="gn-ok">Tutuldu</span>' : '<button type="button" class="btn" data-gn="nobet">Nöbet tut</button>') + '</div>';
    h += (d.gorevler || []).map(function (g) { return '<div class="gn-g"><div><b>' + esc(g.baslik) + '</b><small>' + (g.il && g.tur === 'toren' ? esc(g.il) + ' · ' : '') + g.puan + ' puan · ' + g.kisi + ' subay katıldı · son ' + kalan(g.bit) + '</small></div>' + (b ? (g.katildim ? '<span class="gn-ok">Katıldın</span>' : '<button type="button" class="btn" data-gn="katil" data-id="' + (+g.id) + '">Katıl</button>') : '') + '</div>'; }).join('');
    if (!(d.gorevler || []).length) h += '<p class="gn-p">' + (b ? 'Şu an başka görev yok. ' : 'Şu an açık görev yok. ') + 'Bakan tatbikat yapınca, tören düzenlenince ya da vali afet için birlik isteyince burada görünür.</p>';
    if (b) h += '<div class="gn-cb" style="margin-top:14px"><i style="width:' + Math.min(100, Math.round(b.hafta * 100 / d.hafta_sinir)) + '%"></i></div><p class="gn-p" style="margin-top:0">Bu hafta <b>' + b.hafta + ' / ' + d.hafta_sinir + ' puan</b>. ' + (b.rutbe === 8 ? 'Maaşın günde ' + tl(b.maas) + '.' : (b.hafta >= d.odenek_puan ? 'Haftalık ödeneğin hazır: ' : d.odenek_puan + ' puanı geçince haftalık ödenek alırsın: ') + tl(rut(b.rutbe).odenek) + '. Pazartesi 09.00\'da Millî Savunma kasasından ödenir.') + '</p>';
    h += '</div>';
    if (y.toren) h += '<div class="kart"><h2>Tören düzenle</h2><p class="gn-p">Katılan her subay 10 puan alır. Haftada bir tören düzenlenir.</p>' + (y.toren_engel ? '<p class="gn-p gn-u">Yeni tören ' + esc(y.toren_engel) + ' sonrasında.</p>' : '<button type="button" class="btn ikinci" data-gn="toren">Tören düzenle</button>') + '</div>';
    if (y.emir) h += '<div class="kart"><h2>Günlük emir</h2><p class="gn-p">Bütün subayların bu ekranında görünür. Günde bir kez.</p><button type="button" class="btn ikinci" data-gn="emir">Emir yayımla</button></div>';
    if (!b && d.engel) h += '<div class="kart"><h2>Subaylık</h2><p class="gn-p gn-u">' + esc(d.engel) + '</p><p class="gn-p">' + KURAL + '</p></div>';
    if (b) h += '<div class="kart"><p class="gn-p" style="margin-top:0">Görevden ayrılmak serbest. Rütben ve puanın sıfırlanır, 7 gün sonra siyasete girebilir ya da yeniden başvurabilirsin.</p><button type="button" class="btn tehlike" data-gn="ayril">Subaylıktan ayrıl</button></div>';
    return h;
  }
  function kadro() {
    var l = S.d.rutbeler || [];
    return '<div class="kart"><h2>' + doluluk() + ' / ' + S.d.kadro + ' subay</h2><p class="gn-p">Rütbeye dokununca adlar açılır.</p>' + l.map(function (r, i) {
      var genis = 62 + i * (38 / Math.max(1, l.length - 1));
      return '<details class="gn-r" style="width:' + genis.toFixed(0) + '%"><summary>' + isaret(r.no, 32) + '<span>' + esc(r.ad) + '</span><i>' + r.kisi.length + ' / ' + r.kadro + '</i></summary><div>' + (r.kisi.map(function (k) { return '<button type="button" data-gn="kisi" data-k="' + esc(k.kad) + '"><span>' + esc(k.ad) + '</span><small>' + (r.no < 8 ? k.puan + ' puan' : esc(k.il)) + '</small></button>'; }).join('') || '<p class="gn-p">Bu rütbede kimse yok.</p>') + (r.puan ? '<p class="gn-p">Şûra listesine girmek için ' + (S.d.kurulus ? Math.ceil(r.puan / 4) : r.puan) + ' puan. Haftalık ödenek ' + tl(r.odenek) + '.</p>' : r.no === 8 ? '<p class="gn-p">Şûra üç ad önerir, Cumhurbaşkanı atar. Görev süresi 60 gün.</p>' : '<p class="gn-p">Herkes buradan başlar. Haftalık ödenek ' + tl(r.odenek) + '.</p>') + '</div></details>';
    }).join('') + (S.d.kurulus ? '<p class="gn-p" style="margin-top:12px">Kuruluş dönemi: ilk üç Şûra\'da puan şartı dörtte bire iner, böylece üst rütbeler boş kalmaz.</p>' : '') + '</div>';
  }
  function sura() {
    var d = S.d, s = d.sura, h = '';
    if (!s || s.durum === 'bitti') h += '<div class="kart"><h2>Sıradaki Şûra</h2><p class="gn-p"><b>' + zaman(d.sonraki_sura) + '</b></p><p class="gn-p">Ayda iki kez toplanır. Liste bir gün önce açılır, üyeler 20.00\'ye kadar oy verir. Başkanı Cumhurbaşkanı, üyeleri Savunma, İçişleri, Dışişleri, Adalet ve Maliye bakanları ile en kıdemli beş subaydır.</p></div>';
    if (!s) return h;
    var ac = s.durum === 'acik', te = s.maddeler.filter(function (m) { return m.tur === 'terfi'; }), gk = s.maddeler.filter(function (m) { return m.tur === 'gkb'; });
    h += '<div class="kart"><h2>' + (ac ? 'Askerî Şûra toplantıda' : 'Son Şûra: ' + gun(s.bit)) + '</h2>' + (ac ? '<p class="gn-p">Oylama ' + zaman(s.bit) + ' saatinde biter. ' + (s.uyeyim ? '<b>Üyesin, oyunu ver.</b>' : 'Oyları yalnız üyeler verir. Sayılar bitince açıklanır.') + '</p>' : '') + '<div class="gn-uy">' + (s.uyeler || []).map(function (u) { return '<span' + (u.oy ? ' class="o"' : '') + '>' + esc(u.ad) + '<small>' + esc(String(u.unvan || '').split(' · ')[0]) + (ac ? (u.oy ? ' · oy verdi' : ' · bekleniyor') : '') + '</small></span>'; }).join('') + '</div></div>';
    h += '<div class="kart"><h2>Terfi listesi</h2>' + (te.map(function (m) { return madde(m, s); }).join('') || '<p class="gn-p">Puanı yeten subay olmadı.</p>') + (ac ? '<p class="gn-p">Terfi için oy verenlerin çoğunluğu gerekir. Kadro doluysa puanı yüksek olan önce geçer.</p>' : '') + '</div>';
    if (gk.length) h += '<div class="kart"><h2>Genelkurmay Başkanlığı önerisi</h2>' + (ac ? '<p class="gn-p">' + (s.uyeyim ? 'En çok üç ad öner. ' : '') + 'En çok oy alan üç ad Cumhurbaşkanı\'na sunulur.</p>' : '') + gk.map(function (m) { return madde(m, s); }).join('') + '</div>';
    return h;
  }
  function madde(m, s) {
    var ac = s.durum === 'acik', g = m.tur === 'gkb', oy = '';
    if (ac && s.uyeyim) oy = m.ben ? '<p class="gn-p">Kendin için oy kullanamazsın.</p>' : g ? '<div class="iki"><button type="button" class="e" data-gn="oy" data-id="' + (+m.id) + '" data-v="' + (m.oyum ? 0 : 1) + '" aria-pressed="' + !!m.oyum + '">' + (m.oyum ? 'Önerdin' : 'Öner') + '</button></div>' : '<div class="iki"><button type="button" class="e" data-gn="oy" data-id="' + (+m.id) + '" data-v="1" aria-pressed="' + (m.oyum === true) + '">Terfi etsin</button><button type="button" class="h" data-gn="oy" data-id="' + (+m.id) + '" data-v="0" aria-pressed="' + (m.oyum === false) + '">Beklesin</button></div>';
    var so = ac ? '' : g ? m.evet + ' öneri' : m.evet + ' evet, ' + m.hayir + ' hayır · ' + ({ terfi: '<span style="color:#7be8bd">Terfi etti</span>', kadro: 'Kadro dolu, bekliyor', kaldi: 'Terfi etmedi' }[m.sonuc] || '');
    return '<div class="gn-m"><b>' + esc(m.ad) + '</b><p class="gn-p" style="margin-top:2px">' + esc(m.simdi || '') + (g ? '' : ' → ' + esc(m.rutbe)) + ' · ' + m.puan + ' puan' + (so ? '<br>' + so : '') + '</p>' + oy + '</div>';
  }

  function yap(b, f, a, m) { if (b.disabled) return; b.disabled = true; return rpc(f, a).then(function (r) { S.d = r; ciz(); tst(typeof m === 'function' ? m(r) : m); }, function (x) { b.disabled = false; tst(hata(x), true); }); }
  var kazan = function (r) { return r.kazandin ? r.kazandin + ' puan kazandın.' : 'Katılımın yazıldı. Bu haftaki 100 puan sınırına ulaştın.'; };
  function torenAc() {
    var il = [].concat((typeof VERI !== 'undefined' && VERI.iller) || []).sort(function (a, b) { return a.ad.localeCompare(b.ad, 'tr'); });
    var m = modal('<h3 style="font-size:20px;font-weight:800">Tören düzenle</h3><div class="alan"><label for="gnB">Törenin adı</label><input id="gnB" maxlength="60" autocomplete="off" style="font-size:16px" placeholder="Örneğin: Şehitleri anma töreni"></div><div class="alan"><label for="gnI">İl</label><select id="gnI" style="font-size:16px">' + il.map(function (i) { return '<option value="' + (+i.id) + '"' + (i.ad === 'Ankara' ? ' selected' : '') + '>' + esc(i.ad) + '</option>'; }).join('') + '</select></div><button type="button" class="btn" id="gnT">Töreni başlat</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelector('#gnT').onclick = function () { var b = this; b.disabled = true; rpc('asker_toren_ac', { p_baslik: m.querySelector('#gnB').value, p_il: +m.querySelector('#gnI').value }).then(function (r) { modalKapat(); S.d = r; ciz(); tst('Tören başladı. Subaylar 24 saat içinde katılır.'); }, function (x) { b.disabled = false; tst(hata(x), true); }); };
  }
  function emirAc() {
    var m = modal('<h3 style="font-size:20px;font-weight:800">Günlük emir</h3><div class="alan"><label for="gnE">Metin (en çok 240 karakter)</label><textarea id="gnE" rows="4" maxlength="240" style="font-size:16px"></textarea></div><button type="button" class="btn" id="gnY">Yayımla</button><button type="button" class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
    m.querySelector('#gnY').onclick = function () { var b = this; b.disabled = true; rpc('asker_emir', { p_metin: m.querySelector('#gnE').value }).then(function (r) { modalKapat(); S.d = r; ciz(); tst('Emir yayımlandı.'); }, function (x) { b.disabled = false; tst(hata(x), true); }); };
  }
  document.addEventListener('click', function (ev) {
    var b = ev.target.closest && ev.target.closest('[data-gn]'); if (!b || b.disabled) return; var k = b.getAttribute('data-gn'), id = +b.getAttribute('data-id');
    if (k === 'ac') return ekranAc(ekran);
    if (k === 'sek') { S.t = b.getAttribute('data-k'); return ciz(); }
    if (k === 'kisi') return oyuncuKart(b.getAttribute('data-k'));
    if (k === 'ol') return onayla('Subay ol', 'Görevdeyken partiye giremez, aday olamaz, mitinge ve eyleme katılamazsın. Oy kullanırsın. İstediğin an ayrılabilirsin.', 'Başla').then(function (o) { if (o) return yap(b, 'asker_ol', {}, 'Teğmen olarak göreve başladın.'); });
    if (k === 'ayril') return onayla('Subaylıktan ayrıl', 'Rütben ve puanın sıfırlanır. 7 gün sonra partiye girebilir, aday olabilir ya da yeniden subay olabilirsin.', 'Ayrıl', true).then(function (o) { if (o) return yap(b, 'asker_ayril', {}, 'Görevden ayrıldın.'); });
    if (k === 'nobet') return yap(b, 'asker_nobet', {}, kazan);
    if (k === 'katil') return yap(b, 'asker_gorev_katil', { p_gorev: id }, kazan);
    if (k === 'birlik') return yap(b, 'asker_birlik_iste', { p_afet: id }, 'Birlik istendi. Subaylara haber gitti.');
    if (k === 'oy') return yap(b, 'asker_sura_oyla', { p_madde: id, p_oy: b.getAttribute('data-v') === '1' }, 'Oyun kaydedildi.');
    if (k === 'ata') return onayla('Genelkurmay Başkanı ata', '<b>' + esc(b.getAttribute('data-a')) + '</b> 60 gün görev yapar.', 'Ata').then(function (o) { if (o) return yap(b, 'asker_gkb_ata', { p_kad: b.getAttribute('data-k') }, 'Genelkurmay Başkanı atandı.'); });
    if (k === 'toren') return torenAc();
    if (k === 'emir') return emirAc();
  });

  /* girişler: Dünya Masası › Savunma, Afet Merkezi (vali) ve menü araması */
  function dugme(y) { if (!acik()) return ''; stil(); return '<button type="button" class="btn' + (y ? ' ' + y : '') + '" data-gn="ac" style="margin-top:10px">Genelkurmay ve Askerî Şûra</button>'; }
  function ara() {
    if (!acik()) return; var ind = window.SO_MENU_ARAMA_INDEKSI, h = ind && (ind.devlet || ind.siyaset || ind.ekonomi); if (!h || h.some(function (x) { return x[1] === 'Genelkurmay'; })) return;
    h.unshift(['🎖️', 'Genelkurmay', 'Subay ol, rütbe al, Askerî Şûra', "soMenuGit('genelkurmayEkrani')", 'asker subay ordu rütbe teğmen yüzbaşı albay general şura nöbet tatbikat genelkurmay başkanı']);
  }
  setTimeout(ara, 7000); setTimeout(ara, 20000);
  window.genelkurmayEkrani = ekran;
  window.GNK = { acik: acik, dugme: dugme, isaret: isaret };
})();
