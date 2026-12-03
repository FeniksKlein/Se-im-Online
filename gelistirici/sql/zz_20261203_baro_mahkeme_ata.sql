-- 2026-12-03 · Canlı veritabanına uygulandı.
-- Baro başkanı (ya da kanuni geçici baro yetkilisi) baroya ait Yüksek Mahkeme 2. üye koltuğuna baro adına üye atar.
-- Hata: baro_mahkeme_ata, oyun.mahkeme_oturt(smallint,...) yerine integer ile çağırdığı için her denemede
-- "function does not exist" veriyordu; 2. üye koltuğu 22.11'den beri boş kalmıştı.
-- Ek: baro_durum'a 'mahkeme_koltuk_bos' alanı (Baro › Pano'daki atama kartı için).

create or replace function public.baro_mahkeme_ata(p_kad text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); v uuid; eng text; t timestamptz := oyun.simdi();
begin
  if u is null or u is distinct from oyun.baro_baskan() or not oyun.baro_uyesi(u) then
    raise exception 'Yüksek Mahkeme üyesini yalnız baro başkanı (ya da kanuni geçici baro yetkilisi) atayabilir.'; end if;
  select id into v from oyun.profiller where lower(kad) = lower(btrim(p_kad)) and not yasakli;
  if v is null then begin v := (oyun.profil_bul(p_kad)).id; exception when others then v := null; end; end if;
  if v is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if v = u then raise exception 'Kendini Yüksek Mahkeme üyesi atayamazsın.'; end if;
  if not exists (select 1 from oyun.mahkeme_aday_riza where aday = v and aktif) then
    raise exception 'Bu oyuncu mahkeme üyeliği için adaylık onayı vermemiş.'; end if;
  eng := oyun.yargic_uygunluk(v);
  if eng is not null then raise exception '%', eng; end if;
  perform 1 from oyun.mahkeme_uye where sira = 2 and user_id is null and kaynak = 'baro' for update;
  if not found then raise exception 'Baroya ait mahkeme koltuğu dolu.'; end if;
  perform oyun.mahkeme_oturt(2::smallint, v, u, t);
  perform oyun.gazete_ekle('duyuru', 'Yüksek Mahkeme 2. üye ataması',
    format('%s, Baro kararıyla Yüksek Mahkeme 2. üyesi olarak atanmıştır.', oyun.kad(v)), null, t);
  return jsonb_build_object('tamam', true, 'kisi', oyun.kad(v), 'sira', 2);
end $function$;

do $$
declare d text;
begin
  d := pg_get_functiondef('public.baro_durum()'::regprocedure);
  if position('mahkeme_koltuk_bos' in d) = 0 then
    d := replace(d, $x$  'kasa_hareket',($x$,
      $x$  'mahkeme_koltuk_bos',exists(select 1 from oyun.mahkeme_uye mu where mu.sira=2 and mu.kaynak='baro' and mu.user_id is null),
  'kasa_hareket',($x$);
    execute d;
  end if;
end $$;
