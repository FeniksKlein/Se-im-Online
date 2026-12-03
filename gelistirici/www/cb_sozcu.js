// 03.12.2026 · Cumhurbaşkanlığı Sözcüsü: Devlet › Hükümet ekranında makam kartı (Hükümet Sözcüsü kartının üstü), atama/teklif, açıklama, istifa.
// hukumet_sozcu.js ile aynı yapı. Yetki denetimi yalnız Supabase RPC içinde yapılır (cb_sozcu_*).
(function () {
  if (typeof window.cbsAtaAc === 'function') return;
  if (typeof hukumetHtml !== 'function') return;
  let son = null;
  const zaman = t => t ? tarihSaat(t) : '—';
  const GOREV = { mv:'milletvekilliğin', tbmm:'TBMM Başkanlığın', bskv:'TBMM Başkanvekilliğin', grup_bskv:'grup başkanvekilliğin',
    bel:'belediye başkanlığın', bakan:'bakanlığın', cb_yardimcisi:'Cumhurbaşkanı Yardımcılığın', hukumet_sozcu:'Cumhurbaşkanlığı Sözcülüğün' };

  function kartHtml(p) {
    son = p;
    const s = p.sozcu;
    const sahip = s ? `<div class="liste-satir" style="cursor:pointer" onclick="oyuncuKart('${e(s.kad)}')">
        <div class="orta"><b>${e(s.ad || s.kad)}</b><div class="kucuk">${s.parti ? partiRozet(s.parti) + ' · ' : ''}${zaman(s.bas)} tarihinden beri</div></div></div>`
      : `<p class="alt">Makam boş. Cumhurbaşkanlığı Sözcüsünü ${e(p.yurutme_unvan || 'Cumhurbaşkanı')} atar.</p>`;
    let eylem = '';
    if (p.yetkili) {
      eylem += `<button class="btn ${s ? 'ikinci' : 'altin'}" onclick="cbsAtaAc()">${s ? 'Sözcüyü değiştir' : 'Cumhurbaşkanlığı Sözcüsü ata'}</button>`;
      if (p.bekleyen) eylem += `<p class="kucuk" style="margin-top:8px">Bekleyen teklif: <b>${e(p.bekleyen.aday)}</b> · ${zaman(p.bekleyen.zaman)}</p>
        <button class="btn ikinci" onclick="cbsTeklifGeri()">Teklifi geri çek</button>`;
      if (s) eylem += `<button class="btn tehlike" onclick="cbsGorevdenAl()">Görevden al</button>`;
    }
    if (p.teklifim) {
      const kayip = (p.gorevlerim || []).map(g => GOREV[g]).filter(Boolean);
      eylem += `<div class="olay basvuru" style="margin-top:10px"><div class="baslik"><b>Sana Cumhurbaşkanlığı Sözcülüğü teklif edildi</b></div>
        <p class="alt" style="margin-top:6px">${e(p.teklifim.teklif_eden)} teklif etti. Son yanıt: ${zaman(p.teklifim.son)}.
        ${kayip.length ? `Kabul edersen ${e(kayip.join(', '))} sona erer.` : ''}</p>
        <button class="btn altin" onclick="cbsYanit(${Number(p.teklifim.id)},true)">Kabul et</button>
        <button class="btn ikinci" onclick="cbsYanit(${Number(p.teklifim.id)},false)">Reddet</button></div>`;
    }
    if (p.benim) {
      const kalan = Math.max(0, Number(p.gunluk_sinir || 6) - Number(p.bugun || 0));
      eylem += `<button class="btn altin" onclick="cbsAciklamaAc()">Cumhurbaşkanlığı adına açıklama yap</button>
        <p class="kucuk" style="margin-top:6px">Bugün kalan hak: ${kalan}/${Number(p.gunluk_sinir || 6)} · iki açıklama arası en az 30 dakika</p>
        <button class="btn ikinci" onclick="cbsIstifa()">Sözcülükten istifa et</button>`;
    }
    const ac = (p.aciklamalar || []).map(a => `<details class="vekil-bakanlik" style="margin-top:8px"><summary><b>${e(a.baslik)}</b>
        <span class="kucuk"> · ${zaman(a.zaman)}</span></summary><p style="margin-top:8px;white-space:pre-wrap">${e(a.metin)}</p>
        <div class="kucuk">— ${e(a.kad)}</div></details>`).join('');
    return `<div class="kart cb-sozcu"><h2>Cumhurbaşkanlığı Sözcüsü</h2>
      <p class="alt">Cumhurbaşkanlığı adına resmî açıklama yapar; Cumhurbaşkanı atar. Açıklamalar Gündem'de ve gazetelerde duyuru olarak yayımlanır.</p>
      ${sahip}${eylem}
      ${ac ? `<h3 style="margin-top:12px;font-size:15px">Son açıklamalar</h3>${ac}` : ''}</div>`;
  }

  async function yenile() { if (typeof devletEkrani === 'function') await devletEkrani(); }

  window.cbsAtaAc = function () {
    const m = modal(`<h3>Cumhurbaşkanlığı Sözcüsü ata</h3>
      <p class="alt">Oyuncuya teklif gider; 48 saat içinde kabul ederse göreve başlar. Kabul edenin milletvekilliği, belediye başkanlığı, bakanlığı, Hükümet Sözcülüğü gibi bağdaşmayan görevleri sona erer.</p>
      <div class="alan"><label for="cbsara">Oyuncu ara (ad soyad veya kullanıcı adı)</label>
      <input id="cbsara" maxlength="40" autocomplete="off" placeholder="En az 2 harf" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></div>
      <div id="cbsliste"></div>`);
    let zam = null;
    $('#cbsara', m).oninput = () => {
      clearTimeout(zam);
      zam = setTimeout(async () => {
        const q = $('#cbsara', m).value.trim();
        if (q.length < 2) { $('#cbsliste', m).innerHTML = ''; return; }
        try {
          const l = await API.rpc('cb_sozcu_adaylari', { p_ara: q });
          $('#cbsliste', m).innerHTML = (l || []).map(x => `<div class="liste-satir"><div class="orta"><b>${e(x.ad)}</b>
            <div class="kucuk">@${e(x.kad)}${x.il ? ' · ' + e(x.il) : ''}${x.gorev ? ' · ' + e(x.gorev) : ''}</div></div>
            <button class="rozet altin" style="min-height:44px" data-kad="${e(x.kad)}">Teklif et</button></div>`).join('')
            || '<p class="alt">Oyuncu bulunamadı.</p>';
          $('#cbsliste', m).querySelectorAll('[data-kad]').forEach(b => b.onclick = async () => {
            try { await islem(() => API.rpc('cb_sozcu_ata', { p_kad: b.dataset.kad }), 'Teklif gönderildi.'); modalKapat(); await yenile(); } catch (_) {}
          });
        } catch (err) { $('#cbsliste', m).innerHTML = `<p class="alt">${e(hataCevir(err.message))}</p>`; }
      }, 300);
    };
  };
  window.cbsTeklifGeri = async function () {
    try { await islem(() => API.rpc('cb_sozcu_teklif_geri'), 'Teklif geri çekildi.'); await yenile(); } catch (_) {}
  };
  window.cbsGorevdenAl = async function () {
    if (!await onayla('Sözcüyü görevden al', 'Cumhurbaşkanlığı Sözcüsü görevden alınacak. Onaylıyor musun?', 'Görevden al', true)) return;
    try { await islem(() => API.rpc('cb_sozcu_gorevden_al'), 'Sözcü görevden alındı.'); await yenile(); } catch (_) {}
  };
  window.cbsYanit = async function (id, kabul) {
    if (kabul) {
      const kayip = ((son && son.gorevlerim) || []).map(g => GOREV[g]).filter(Boolean);
      const uyari = kayip.length ? `Kabul edersen ${kayip.join(', ')} sona erecek. Devam edilsin mi?` : 'Cumhurbaşkanlığı Sözcülüğünü kabul ediyor musun?';
      if (!await onayla('Sözcülüğü kabul et', e(uyari), 'Kabul et', kayip.length > 0)) return;
    }
    try { await islem(() => API.rpc('cb_sozcu_yanit', { p_teklif: id, p_kabul: kabul }), kabul ? 'Görevin başladı.' : 'Teklif reddedildi.'); await yenile(); } catch (_) {}
  };
  window.cbsIstifa = async function () {
    if (!await onayla('Sözcülükten istifa', 'Cumhurbaşkanlığı Sözcülüğünden istifa etmek istediğine emin misin?', 'İstifa et', true)) return;
    try { await islem(() => API.rpc('cb_sozcu_istifa'), 'İstifan kaydedildi.'); await yenile(); } catch (_) {}
  };
  window.cbsAciklamaAc = function () {
    const m = modal(`<h3>Cumhurbaşkanlığı adına resmî açıklama</h3>
      <p class="alt">Açıklama Gündem'de ve gazetelerde "Cumhurbaşkanlığı Sözcüsü" duyurusu olarak yayımlanır. Bağlantı, küfür ve kurallara aykırı içerik kabul edilmez.</p>
      <div class="alan"><label for="cbsbas">Başlık</label><input id="cbsbas" maxlength="120" placeholder="5-120 karakter" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></div>
      <div class="alan"><label for="cbsmet">Açıklama</label><textarea id="cbsmet" rows="6" maxlength="2000" placeholder="20-2000 karakter" style="width:100%;min-width:0;box-sizing:border-box;font-size:16px"></textarea></div>
      <button class="btn altin" id="cbsgon">Yayımla</button>`);
    $('#cbsgon', m).onclick = async () => {
      try { await islem(() => API.rpc('cb_sozcu_aciklama', { p_baslik: $('#cbsbas', m).value, p_metin: $('#cbsmet', m).value }), 'Açıklama yayımlandı.'); modalKapat(); await yenile(); } catch (_) {}
    };
  };

  const asil = hukumetHtml;
  window.hukumetHtml = hukumetHtml = async function () {
    const govde = await asil.apply(this, arguments);
    try {
      const k = kartHtml(await API.rpc('cb_sozcu_panel'));
      let yer = govde.indexOf('<div class="kart hukumet-sozcu">');
      if (yer < 0) yer = govde.indexOf('<div class="kart"><h2>Kabine');
      return yer >= 0 ? govde.slice(0, yer) + k + govde.slice(yer) : govde + k; // Hükümet Sözcüsü kartının (yoksa Kabine'nin) hemen üstü
    }
    catch (_) { return govde; } // Sunucu henüz güncellenmediyse ekran kesintisiz çalışır.
  };
})();
