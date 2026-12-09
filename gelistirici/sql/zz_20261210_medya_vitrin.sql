-- 10.12.2026 · Medya merkezi vitrini: sektörlerin canlı sayıları (Kürsü, TV, gazete, kitap, sinema-dizi, müzik).
-- 1000 aktif oyuncu için: tek satırlık önbellek, en çok 2 dakikada bir yeniden sayılır; okuma yalnız önbellekten.
create table if not exists oyun.medya_vitrin_onbellek (id smallint primary key default 1 check (id = 1), veri jsonb not null, t timestamptz not null);
alter table oyun.medya_vitrin_onbellek enable row level security;

create or replace function oyun.medya_vitrin_hesapla() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'kursu_24s', (select count(*) from oyun.akis a where not a.gizli and a.yanit_id is null and a.zaman > now() - interval '24 hours'),
    'tv_kanal',  (select count(*) from oyun.tv_kanal k where k.aktif),
    'tv_canli',  (select count(*) from oyun.tv_program p where p.durum = 'canli'),
    'tv_planli', (select count(*) from oyun.tv_program p where p.durum = 'planli' and p.bas > now()),
    'gazete',    (select count(*) from oyun.oyuncu_gazeteleri g where g.aktif),
    'kitap',     (select count(*) from oyun.uc_kitap b where b.durum = 'yayinda'),
    'sn_isletme',(select count(*) from oyun.sn_isletme i where i.aktif),
    'sn_vizyon', (select count(*) from oyun.sn_film f where f.durum = 'vizyon'),
    'sn_yapim',  (select count(*) from oyun.sn_film f where f.durum in ('kadro','cekim','hazir')),
    'sn_aktor',  (select count(*) from oyun.sn_aktor x where x.durum = 'aktif'),
    'mz_sarkici',(select count(*) from oyun.mzk_sarkici s where s.durum = 'aktif'),
    'mz_eser',   (select count(*) from oyun.mzk_eser e where e.durum = 'yayin'),
    'mz_konser', (select count(*) from oyun.mzk_konser c where c.durum = 'planli' and c.zaman > now()));
$$;
revoke all on function oyun.medya_vitrin_hesapla() from public, anon, authenticated;

create or replace function public.medya_vitrin() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; vt timestamptz;
begin
  if auth.uid() is null then raise exception 'Giriş yapmalısın.'; end if;
  select o.veri, o.t into v, vt from oyun.medya_vitrin_onbellek o where o.id = 1;
  if v is null or vt < now() - interval '2 minutes' then
    -- Aynı anda yüzlerce istek gelse de yalnız biri sayar; diğerleri eski önbelleği alır
    if pg_try_advisory_xact_lock(hashtext('medya_vitrin')) then
      v := oyun.medya_vitrin_hesapla();
      insert into oyun.medya_vitrin_onbellek (id, veri, t) values (1, v, now())
        on conflict (id) do update set veri = excluded.veri, t = excluded.t;
    elsif v is null then
      v := oyun.medya_vitrin_hesapla();
    end if;
  end if;
  return v;
end $$;
revoke all on function public.medya_vitrin() from public, anon;
grant execute on function public.medya_vitrin() to authenticated;
