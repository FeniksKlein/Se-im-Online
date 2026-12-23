-- 23.12.2026 · KÜTÜPHANEM (Ercan: "satın aldığımız kitapların olduğu ve istediğimizde okuyabileceğimiz kütüphane")
-- Yalnız okur; tablo ve oyuncu verisi değişmez.
--  kutuphanem()          → oyuncunun satın aldığı bütün kitaplar (metinsiz, hafif liste). Vitrinden kalkan
--                          (hakları geri alınan / yayınevi kapanan) kitaplar da burada kalır.
--  kutuphane_oku(p_id)   → tek kitabın metni; yalnız satın alana (ya da yazarına). Yönetimin kaldırdığı kitap açılmaz.
create or replace function public.kutuphanem() returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare u uuid := auth.uid();
begin
  perform oyun.profilim();
  return jsonb_build_object('kitaplar', coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', k.id, 'baslik', k.baslik, 'tur', k.tur, 'yazar', oyun.gorunen_ad(k.yazar), 'yayinevi_ad', s.ad,
      'alim', a.zaman, 'imzali', a.imza_id is not null, 'harf', length(k.icerik),
      'vitrinde', k.durum = 'yayinda', 'kaldirildi', oyun.mmd_kaldirildi('kitap', k.id)) order by a.zaman desc, a.id desc)
    from oyun.uc_kitap_satis a
    join oyun.uc_kitap k on k.id = a.kitap_id
    left join oyun.sirketler s on s.id = k.yayinevi
    where a.alici = u), '[]'::jsonb));
end $f$;

create or replace function public.kutuphane_oku(p_id bigint) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare u uuid := auth.uid(); k oyun.uc_kitap;
begin
  perform oyun.profilim();
  select * into k from oyun.uc_kitap where id = p_id;
  if k.id is null or not (k.yazar = u or exists (select 1 from oyun.uc_kitap_satis a where a.kitap_id = k.id and a.alici = u)) then
    raise exception 'Bu kitap kütüphanende yok. Okumak için önce satın alman gerekiyor.';
  end if;
  if oyun.mmd_kaldirildi('kitap', k.id) then
    raise exception 'Bu kitap oyun yönetimi tarafından yayından kaldırıldığı için okunamıyor.';
  end if;
  return jsonb_build_object('id', k.id, 'baslik', k.baslik, 'icerik', k.icerik);
end $f$;

revoke all on function public.kutuphanem(), public.kutuphane_oku(bigint) from public, anon, authenticated;
grant execute on function public.kutuphanem(), public.kutuphane_oku(bigint) to authenticated, service_role;
do $k$ begin
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('kutuphanem', 'elle'), ('kutuphane_oku', 'elle') on conflict (ad) do nothing;
  end if;
end $k$;
