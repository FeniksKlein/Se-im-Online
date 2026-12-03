-- 2026-12-03 · Canlı veritabanına uygulandı.
-- 1) CİMER: Cumhurbaşkanına giden (ve boş bakanlık nedeniyle CB'ye düşen) başvuruları
--    görevdeki Cumhurbaşkanı Yardımcıları da görüp yanıtlayabilir. Bildirimde yanıtlayan CBY'nin adı yazar.
-- 2) Valilik: vali atama ve görevden alma yetkisi Cumhurbaşkanına ek olarak İçişleri Bakanında da var.
--    Uygulama değişmeden çalışır: vali_durum/vali_ozet içindeki 'cb' bayrağı artık "atama yetkisi var" demek.

create or replace function oyun.cimer_yanitlayabilir(b oyun.cimer_basvuru, u uuid)
returns boolean language sql stable set search_path to '' as $$
  select u is not null and (
    oyun.cimer_muhatap(b) = u
    or (oyun.cimer_muhatap(b) = (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1)
        and exists (select 1 from oyun.makamlar where tur = 'cb_yardimcisi' and user_id = u and bit is null)))
$$;

create or replace function oyun.cimer_json(b oyun.cimer_basvuru, ben uuid)
 returns jsonb language sql stable set search_path to '' as $function$
  select jsonb_build_object('id', b.id, 'kurum', oyun.cimer_kurum_ad(b), 'hedef', b.hedef, 'bakanlik', b.bakanlik, 'il_id', b.il_id,
    'kategori', b.kategori, 'konu', b.konu, 'metin', b.metin, 'imza_sayisi', b.imza_sayisi, 'zaman', b.zaman,
    'durum', b.durum, 'sonuc', b.sonuc, 'cevap', b.cevap, 'cevaplayan', oyun.kad(b.cevaplayan), 'cevaplayan_unvan', oyun.unvan(b.cevaplayan),
    'cevap_at', b.cevap_at, 'memnun', b.memnun,
    'gonderen', oyun.kad(b.gonderen), 'gonderen_il', (select i.ad from oyun.profiller p join oyun.iller i on i.id = p.il_id where p.id = b.gonderen),
    'benim', b.gonderen = ben, 'suresi_gecti', b.durum <> 'sonuclandi' and b.zaman < oyun.simdi() - interval '72 hours',
    'yanitlayabilirim', b.durum <> 'sonuclandi' and oyun.cimer_yanitlayabilir(b, ben))
$function$;

create or replace function public.cimer()
 returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'basvurularim', coalesce((select jsonb_agg(oyun.cimer_json(b, p.id) order by b.id desc)
        from (select * from oyun.cimer_basvuru where gonderen = p.id order by id desc limit 50) b), '[]'::jsonb),
    'gelen', coalesce((select jsonb_agg(oyun.cimer_json(b, p.id) order by (b.durum = 'sonuclandi'), b.id desc)
        from (select * from oyun.cimer_basvuru b0 where oyun.cimer_yanitlayabilir(b0, p.id)
                and (b0.durum <> 'sonuclandi' or b0.cevap_at > t - interval '7 days') order by id desc limit 100) b), '[]'::jsonb),
    'kurumlar', jsonb_build_object(
       'cb', (select oyun.kad(user_id) from oyun.makamlar where tur = 'cb' and bit is null limit 1),
       'bakanliklar', coalesce((select jsonb_agg(jsonb_build_object('kod', bk.kod, 'ad', bk.ad,
            'bakan', (select oyun.kad(m.user_id) from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik = bk.kod and m.bit is null limit 1)) order by bk.sira)
          from oyun.bakanliklar bk), '[]'::jsonb),
       'belediye_baskani', (select oyun.kad(m.user_id) from oyun.makamlar m where m.tur = 'bel' and m.il_id = p.il_id and m.bit is null limit 1),
       'il_id', p.il_id),
    'bugun_kalan', greatest(0, 3 - (select count(*) from oyun.cimer_basvuru where gonderen = p.id and imza_sayisi is null and zaman > t - interval '24 hours'))
  );
end $function$;

create or replace function public.cimer_yanitla(p_id bigint, p_durum text, p_sonuc text, p_cevap text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b oyun.cimer_basvuru; c text := btrim(coalesce(p_cevap, ''));
  kim text;
begin
  select * into b from oyun.cimer_basvuru where id = p_id for update;
  if b.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if not oyun.cimer_yanitlayabilir(b, p.id) then raise exception 'Bu başvuruyu yanıtlama yetkin yok.'; end if;
  if b.durum = 'sonuclandi' then raise exception 'Bu başvuru zaten sonuçlandırıldı.'; end if;
  kim := oyun.cimer_kurum_ad(b) || case when oyun.cimer_muhatap(b) is distinct from p.id then ' (Cumhurbaşkanı Yardımcısı ' || oyun.kad(p.id) || ')' else '' end;
  if p_durum = 'inceleniyor' then
    update oyun.cimer_basvuru set durum = 'inceleniyor', okundu_at = coalesce(okundu_at, t) where id = b.id;
    perform oyun.bildir(b.gonderen, format('CİMER: “%s” başvurun %s tarafından incelemeye alındı.', b.konu, kim), t);
    return jsonb_build_object('tamam', true);
  end if;
  if p_durum <> 'sonuclandi' or p_sonuc not in ('olumlu', 'olumsuz', 'bilgi') then raise exception 'Sonuç seç: olumlu, olumsuz ya da bilgi verildi.'; end if;
  if char_length(c) not between 10 and 5000 then raise exception 'Resmî yanıt 10–5000 karakter olmalı.'; end if;
  if oyun.kufurlu(c) then raise exception 'Yanıtında uygunsuz bir ifade var.'; end if;
  update oyun.cimer_basvuru set durum = 'sonuclandi', sonuc = p_sonuc, cevap = c, cevaplayan = p.id, cevap_at = t, okundu_at = coalesce(okundu_at, t) where id = b.id;
  perform oyun.bildir(b.gonderen, format('CİMER: “%s” başvurun %s tarafından yanıtlandı (%s).', b.konu, kim,
    case p_sonuc when 'olumlu' then 'olumlu' when 'olumsuz' then 'olumsuz' else 'bilgi verildi' end), t);
  return jsonb_build_object('tamam', true);
end $function$;

-- Vali atama / görevden alma: Cumhurbaşkanı veya İçişleri Bakanı
create or replace function oyun.vali_atama_yetkili(u uuid)
returns text language sql stable set search_path to '' as $$
  select case
    when exists (select 1 from oyun.makamlar where tur = 'cb' and user_id = u and bit is null) then 'cb'
    when exists (select 1 from oyun.makamlar where tur = 'bakan' and bakanlik = 'icisleri' and user_id = u and bit is null) then 'icisleri'
  end
$$;

create or replace function oyun.vali_gorevlendir(u uuid, p_il smallint, p_atayan uuid, p_kaynak text)
 returns bigint language plpgsql security definer set search_path to '' as $function$
declare t timestamptz := oyun.simdi(); r record; i bigint; ilad text; engel text;
  makam text := case when p_kaynak = 'icisleri' then 'İçişleri Bakanı' else 'Cumhurbaşkanı' end;
begin
  select ad into ilad from oyun.iller where id = p_il;
  if ilad is null then raise exception 'İl bulunamadı.'; end if;
  if not exists (select 1 from oyun.vali_havuz h where h.user_id = u and h.durum = 'aday') then
    raise exception 'Bu oyuncu vali havuzunda değil. Vali olabilmek için valilik sınavını geçip havuza girmek gerekir.'; end if;
  if exists (select 1 from oyun.profiller where id = u and yasakli) then raise exception 'Bu oyuncu atanamaz.'; end if;
  engel := oyun.vali_siyasi_engel(u);
  if engel is not null then raise exception 'Valilik, seçilmiş ya da siyasi bir makamla birlikte yürütülemez (%).', engel; end if;
  perform pg_advisory_xact_lock(77118, 1);
  if exists (select 1 from oyun.icisleri_atama a where a.hedef = u and a.tur = 'vali' and a.il_id = p_il and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)) then
    raise exception 'Bu oyuncu zaten % valisi.', ilad; end if;
  for r in update oyun.icisleri_atama a set durum = 'alindi', bitis = t, kapatma_gerekce = format('Yerine yeni vali atandı (%s kararı).', makam)
            where a.tur = 'vali' and a.il_id = p_il and a.durum = 'aktif' and a.hedef <> u returning a.hedef loop
    perform oyun.vali_kayit(r.hedef, 'alindi', p_il, p_atayan, 'Yerine yeni vali atandı');
    perform oyun.bildir(r.hedef, format('%s Valiliği görevinden alındın; yerine yeni vali atandı. Vali havuzunda aday olarak kalıyorsun.', ilad), t);
  end loop;
  for r in update oyun.icisleri_atama a set durum = 'alindi', bitis = t, kapatma_gerekce = format('%s Valiliğine atandı (%s kararı).', ilad, makam)
            where a.tur = 'vali' and a.hedef = u and a.durum = 'aktif' returning a.il_id loop
    perform oyun.vali_kayit(u, 'nakil', r.il_id, p_atayan, 'Başka ile atandı: ' || ilad);
  end loop;
  update oyun.icisleri_atama set durum = 'suresi_doldu' where tur = 'vali' and durum = 'teklif' and (il_id = p_il or hedef = u);
  insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, olusturma, cevap_at, bas, bitis)
    values (p_il, 'vali', u, p_atayan, format('%s kararıyla vali havuzundan valilik ataması.', makam), 'aktif', t, t, t, null) returning id into i;
  update oyun.vali_havuz set atama_sayisi = atama_sayisi + 1, son_maas = (t at time zone 'Europe/Istanbul')::date where user_id = u;
  if p_kaynak <> 'kamu' then
    update oyun.kamu_kurum_atama set durum = 'gorevden_alindi', yanit_at = now()
     where gorev = 'vali' and durum = 'aktif' and (il_id = p_il or aday = u);
  end if;
  perform oyun.vali_kayit(u, 'atama', p_il, p_atayan, ilad || ' Valiliğine atandı');
  perform oyun.bildir(u, format('%s seni %s Valiliğine atadı. Valilik makamı: Devlet › Valilik.', makam, ilad), t);
  perform oyun.olay('makam', format('%s, %s kararıyla %s Valiliğine atandı.', oyun.kad(u), makam, ilad), p_il, null, t);
  perform oyun.gazete_ekle('duyuru', 'Valilik ataması #' || i, format('%s, %s Valiliğine atanmıştır.', oyun.kad(u), ilad), i, t);
  return i;
end $function$;

create or replace function public.vali_ata(p_kad text, p_il integer)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; y text := oyun.vali_atama_yetkili(p.id);
begin
  if y is null then raise exception 'Valileri Cumhurbaşkanı veya İçişleri Bakanı atar.'; end if;
  h := oyun.profil_bul(p_kad);
  if h.id = p.id then raise exception 'Kendini vali atayamazsın.'; end if;
  perform oyun.vali_gorevlendir(h.id, p_il::smallint, p.id, y);
  return public.vali_durum();
end $function$;

create or replace function public.vali_gorevden_al(p_il integer, p_gerekce text default null)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); x oyun.icisleri_atama; g text; y text := oyun.vali_atama_yetkili(p.id);
  makam text;
begin
  if y is null then raise exception 'Valileri Cumhurbaşkanı veya İçişleri Bakanı görevden alır.'; end if;
  makam := case y when 'icisleri' then 'İçişleri Bakanı' else 'Cumhurbaşkanı' end;
  x := oyun.il_valisi(p_il::smallint);
  if x.id is null then raise exception 'Bu ilin görevde bir valisi yok.'; end if;
  g := coalesce(nullif(oyun.metin_ops(p_gerekce, 300), ''), makam || ' kararıyla görevden alındı.');
  perform oyun.vali_gorev_bitir(x.id, 'alindi', g, p.id);
  perform oyun.bildir(x.hedef, format('%s seni %s Valiliği görevinden aldı. Vali havuzunda aday olarak kalıyorsun. Gerekçe: %s', makam, (select ad from oyun.iller where id = x.il_id), g));
  return public.vali_durum();
end $function$;

-- vali_durum / vali_ozet: 'cb' bayrağı = atama yetkisi (CB veya İçişleri Bakanı); vali_durum'a 'atama_yetkisi' eklendi
do $$
declare d text;
begin
  d := pg_get_functiondef('public.vali_durum()'::regprocedure);
  if position('vali_atama_yetkili' in d) = 0 then
    d := replace(d, $x$cb := exists (select 1 from oyun.makamlar where tur = 'cb' and user_id = p.id and bit is null);$x$,
                    $x$cb := oyun.vali_atama_yetkili(p.id) is not null;$x$);
    d := replace(d, $x$'cb', cb,$x$, $x$'cb', cb, 'atama_yetkisi', oyun.vali_atama_yetkili(p.id),$x$);
    execute d;
  end if;
  d := pg_get_functiondef('public.vali_ozet()'::regprocedure);
  if position('vali_atama_yetkili' in d) = 0 then
    d := replace(d, $x$'cb', exists (select 1 from oyun.makamlar where tur = 'cb' and user_id = u and bit is null),$x$,
                    $x$'cb', oyun.vali_atama_yetkili(u) is not null,$x$);
    execute d;
  end if;
end $$;
