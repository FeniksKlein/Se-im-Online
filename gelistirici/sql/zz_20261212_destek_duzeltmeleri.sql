-- 12.12.2026 — Yönetime Yaz destek taleplerinden çıkan sunucu düzeltmeleri (canlıda uygulandı).
-- Her blok işaretine bakar; işaret zaten varsa (canlı sunucu) dokunmaz, yoksa aynı değişikliği yapar.
--
-- 1) ARA_BEL_ONCE_ADAYLIK (Destek #2018/#2029/#2032/#2044): belediye ara seçiminde ön seçim oylaması, adaylık
--    kapanmadan açılıyordu (adaylık 20.00'ye kadar, ön seçim 08.00'de başlıyordu). Kural: önce adaylık, sonra ön seçim,
--    sonra seçim → adaylık ertesi gün 12.00'de kapanır, ön seçim 12.00–20.00, seçim bir sonraki gün 08.00–22.00.
-- 2) SUSTUR_KAYIT_ESITLE (Destek #2053): şikâyet ekranındaki "Gizle + 1 gün/7 gün sustur" oyuncunun susturmasını
--    uzatıyor ama yaptırım kaydına (mod_kisit) yazmıyordu; görevliler eski bitiş saatini görüp oyuncuya yanlış bilgi
--    veriyordu, oyuncuya da bitiş saati söylenmiyordu. Artık kayıt yazılır ve bildirimde bitiş saati yer alır.
-- 3) VAAT_KISA_GOREV + VAAT_ILK_GUN_PAYI (Destek #2034): göreve gece 00.00'da başlayan başkanın sürekli vaadi aynı saniye
--    "tutulmadı" sayılıyordu; 7 günden kısa süren görevde (ör. MV adaylığıyla düşen başkan) tek seferlik proje vaatleri
--    bozulmuş sayılıp kıdem düşüyordu. Artık ilk 12 saat sayılmaz, 7 günden kısa görevde ceza yazılmaz.

do $$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.ara_secim_olustur'::regproc);
  if position('ARA_BEL_ONCE_ADAYLIK' in d) = 0 then
    y := replace(d, $a$values ('bel_on',dm,t,oyun.tr_an(ilk_gun,20),
      oyun.tr_an(ilk_gun,8),oyun.tr_an(ilk_gun,20),$a$, $a$values ('bel_on',dm,t,oyun.tr_an(ilk_gun,12),
      oyun.tr_an(ilk_gun,12),oyun.tr_an(ilk_gun,20), /*ARA_BEL_ONCE_ADAYLIK: adaylik 12.00'de kapanir, on secim 12-20*/$a$);
    y := replace(y, $a$'%s ilinde belediye başkanlığı boşaldı: %s 08.00–20.00 ön seçim, %s 08.00–22.00 seçim yapılacak.'$a$,
                    $a$'%s ilinde belediye başkanlığı boşaldı: adaylık %s 12.00''ye kadar, ön seçim %s 12.00–20.00, seçim %s 08.00–22.00.'$a$);
    y := replace(y, $a$(select ad from oyun.iller where id=p_il), to_char(ilk_gun,'DD.MM'), to_char(ikinci_gun,'DD.MM')),p_il,null,t);$a$,
                    $a$(select ad from oyun.iller where id=p_il), to_char(ilk_gun,'DD.MM'), to_char(ilk_gun,'DD.MM'), to_char(ikinci_gun,'DD.MM')),p_il,null,t);$a$);
    y := replace(y, $a$Atama yapmazsan ön seçime başvuran üyelerinden en çok oy alan (eşitlikte ilk başvuran) aday olur.$a$,
                    $a$Üyelerinin ön seçim başvurusu 12.00''de kapanır; atama yapmazsan başvuran üyelerinden en çok oy alan (eşitlikte ilk başvuran) aday olur.$a$);
    if position('ARA_BEL_ONCE_ADAYLIK' in y) > 0 then execute y; else raise notice 'ara_secim_olustur: beklenen metin bulunamadı, atlandı'; end if;
  end if;

  d := pg_get_functiondef('public.admin_sikayet_karar'::regproc);
  if position('SUSTUR_KAYIT_ESITLE' in d) = 0 then
    y := replace(d, $a$  if p_islem in ('gizle_sustur1','gizle_sustur7') then
    perform oyun.bildir(h.id, 'Topluluk kurallarını ihlal eden bir içeriğin kaldırıldı ve hesabın bir süre mesaj gönderemeyecek.', t);
  end if;$a$, $a$  if p_islem in ('gizle_sustur1','gizle_sustur7') then /*SUSTUR_KAYIT_ESITLE*/
    select * into h from oyun.profiller where id = h.id;
    perform oyun.mod_kisit_yaz(p, h.id, 'sustur', h.susturma_bitis,
      'Şikâyet kararı: kural dışı içerik gizlendi + ' || case p_islem when 'gizle_sustur1' then '1 gün' else '7 gün' end || ' susturma', null);
    perform oyun.bildir(h.id, format('Topluluk kurallarını ihlal eden bir içeriğin kaldırıldı ve %s tarihine kadar sohbette susturuldun.',
      to_char(h.susturma_bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), t);
  end if;$a$);
    if y <> d then execute y; else raise notice 'admin_sikayet_karar: beklenen metin bulunamadı, atlandı'; end if;
  end if;

  d := pg_get_functiondef('public.admin_akis_karar'::regproc);
  if position('SUSTUR_KAYIT_ESITLE' in d) = 0 then
    y := replace(d, $a$    perform oyun.bildir(h.id, 'Topluluk kurallarını ihlal eden bir paylaşımın kaldırıldı ve hesabın bir süre mesaj gönderemeyecek.');$a$,
    $a$    select * into h from oyun.profiller where id = h.id; /*SUSTUR_KAYIT_ESITLE*/
    perform oyun.mod_kisit_yaz(p, h.id, 'sustur', h.susturma_bitis, 'Kürsü şikâyeti: paylaşım gizlendi + 1 gün susturma', null);
    perform oyun.bildir(h.id, format('Topluluk kurallarını ihlal eden bir paylaşımın kaldırıldı ve %s tarihine kadar sohbette susturuldun.',
      to_char(h.susturma_bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')));$a$);
    if y <> d then execute y; else raise notice 'admin_akis_karar: beklenen metin bulunamadı, atlandı'; end if;
  end if;

  d := pg_get_functiondef('oyun.vaat_degerlendir'::regproc);
  if position('VAAT_KISA_GOREV' in d) = 0 then
    y := replace(d, $a$      -- dönem sonu: tek seferlik vaat yapılmadıysa, sürekli vaat günlerin yarısından azında tutulduysa söz bozulmuştur
      if tip = 'tek' then$a$, $a$      -- dönem sonu: tek seferlik vaat yapılmadıysa, sürekli vaat günlerin yarısından azında tutulduysa söz bozulmuştur
      -- VAAT_KISA_GOREV (12.12.2026, Destek #2034): 7 günden kısa süren görevde (ör. 11 saat sonra MV adaylığıyla düşen başkan)
      -- tek seferlik proje vaatleri yapılacak zaman olmadığı için bozulmuş sayılmaz; yalnız tutulduysa ödül zaten verilmiştir.
      if v.kapsam <> 'gb' and coalesce((select bit from oyun.makamlar where id = v.makam_id), t) - coalesce(v.aktif_bas, t) < interval '7 days' then
        if tip <> 'tek' and v.gun_toplam > 0 and v.gun_tutuldu * 2 >= v.gun_toplam then perform oyun.itibar_isle(sorumlu, true, vad, t); end if;
        continue;
      end if;
      if tip = 'tek' then$a$);
    y := replace(y, $a$    else
      update oyun.vaatler set gun_toplam = gun_toplam + 1,$a$, $a$    elsif t - coalesce(v.aktif_bas, t - interval '1 day') >= interval '12 hours' then /*VAAT_ILK_GUN_PAYI: göreve yeni başlayanın ilk gecesi sayılmaz*/
      update oyun.vaatler set gun_toplam = gun_toplam + 1,$a$);
    if position('VAAT_KISA_GOREV' in y) > 0 and position('VAAT_ILK_GUN_PAYI' in y) > 0 then execute y; else raise notice 'vaat_degerlendir: beklenen metin bulunamadı, atlandı'; end if;
  end if;
end $$;

-- 4) MENAJER_CIKAR (Destek #2004, Ercan "Sen uygula"): menajer, eğitime 3 gün içinde başlamayan ya da 3 gündür oyuna
--    girmeyen şarkıcıyı kadrodan çıkarabilir (süren kayıt / planlı konser varken çıkaramaz). muzik_islem('menajer_cikar').
do $$
declare d text; y text;
begin
  d := pg_get_functiondef('public.muzik_islem'::regproc);
  if position('menajer_cikar' in d) = 0 then
    y := replace(d, $a$when p_islem in ('basvur','menajer_karar','egitim','ayril') then$a$, $a$when p_islem in ('basvur','menajer_karar','egitim','ayril','menajer_cikar') then$a$);
    if y <> d then execute y; else raise notice 'muzik_islem: beklenen metin bulunamadı, atlandı'; end if;
  end if;
  d := pg_get_functiondef('oyun.mzk_sarkici_islem'::regproc);
  if position('MENAJER_CIKAR' in d) = 0 then
    y := replace(d, $a$  else raise exception 'Geçersiz işlem.';$a$, $a$  elsif p_islem = 'menajer_cikar' then /*MENAJER_CIKAR 12.12.2026 (Destek #2004)*/
    -- Menajer, eğitime 3 gün içinde başlamayan ya da 3 gündür oyuna girmeyen şarkıcıyı kadrodan çıkarabilir.
    h := (p_veri ->> 'sarkici')::uuid;
    select * into a from oyun.mzk_sarkici where user_id = h and durum <> 'basvuru' for update;
    if a.user_id is null then raise exception 'Bu şarkıcı kadronda değil.'; end if;
    i := oyun.sn_isletmem(a.menajer_id, u, 'menajer');
    if not ((a.durum = 'kabul' and a.kayit < t - interval '3 days')
            or coalesce((select son_gorulme from oyun.profiller where id = h), a.kayit) < t - interval '3 days') then
      raise exception 'Yalnız eğitime 3 gün içinde başlamayan ya da 3 gündür oyuna girmeyen şarkıcıyı kadrodan çıkarabilirsin.';
    end if;
    if exists (select 1 from oyun.mzk_eser where sarkici = h and durum in ('teklif','kayit')) or exists (select 1 from oyun.mzk_konser where sarkici = h and durum = 'planli') then
      raise exception 'Şarkıcının süren kaydı ya da planlı konseri varken kadrodan çıkaramazsın.'; end if;
    update oyun.mzk_sarkici set menajer_id = null, durum = 'basvuru' where user_id = h and eser > 0;
    if not found then delete from oyun.mzk_sarkici where user_id = h; end if;
    perform oyun.bildir(h, format('🎤 %s seni kadrosundan çıkardı (uzun süre etkin olmadığın için). İstersen başka bir menajerlik şirketine başvurabilirsin.', i.ad), t);
  else raise exception 'Geçersiz işlem.';$a$);
    if y <> d then execute y; else raise notice 'mzk_sarkici_islem: beklenen metin bulunamadı, atlandı'; end if;
  end if;
end $$;
