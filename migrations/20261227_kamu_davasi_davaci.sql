-- 27.12.2026 · Fezlekeden açılan kamu davasında davacı kişi değil kamudur.
-- adliye_davalar.davaci fezlekeyi yazan üyeyi tutmaya devam eder (dava_heyeti onu bu sayede heyetten çıkarır, oy veremez).
-- kamu=true olan davada: ekranlarda "Kamu (Cumhuriyet Başsavcılığı)" yazar, dava geri çekilemez.
set local lock_timeout = '5s';
alter table oyun.adliye_davalar add column if not exists kamu boolean not null default false;

update oyun.adliye_davalar d set kamu = true
 where not d.kamu and exists (select 1 from oyun.mv_fezleke f where f.dava_id = d.id);

do $yama$
declare y jsonb; f text; k text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array('oyun.mvf_dava_ac(bigint,text,timestamptz)', $a$karar_son, harc, kesin)$a$, $a$karar_son, harc, kesin, kamu)$a$),
    jsonb_build_array('oyun.mvf_dava_ac(bigint,text,timestamptz)', $a$make_interval(hours=>s+k), 0, false)$a$, $a$make_interval(hours=>s+k), 0, false, true)$a$),
    jsonb_build_array('public.adliye_dava_geri_cek(bigint)', $a$  if d.davaci is distinct from p.id then$a$,
      $a$  if d.kamu then raise exception 'Bu bir kamu davasıdır; davacı kamudur, geri çekilemez.'; end if;
  if d.davaci is distinct from p.id then$a$),
    jsonb_build_array('oyun.adliye_durum_asil()', $a$'davaci',oyun.kad(d.davaci)$a$, $a$'kamu',d.kamu,'davaci',case when d.kamu then 'Kamu (Cumhuriyet Başsavcılığı)' else oyun.kad(d.davaci) end$a$),
    jsonb_build_array('oyun.adliye_durum_asil()', $a$'davacimiyim',d.davaci=p.id$a$, $a$'davacimiyim',(d.davaci=p.id and not d.kamu)$a$),
    jsonb_build_array('public.adliye_delil_davalarim()', $a$'davaci', coalesce($a$, $a$'davaci', coalesce(case when d.kamu then 'Kamu (Cumhuriyet Başsavcılığı)' end, $a$),
    jsonb_build_array('oyun.dava_taraf_ad(oyun.adliye_davalar,text)', $a$when p_taraf = 'davaci' then coalesce($a$, $a$when p_taraf = 'davaci' then coalesce(case when d.kamu then 'Kamu (Cumhuriyet Başsavcılığı)' end,$a$),
    jsonb_build_array('oyun.dava_taraf_metni(oyun.adliye_davalar)', $a$coalesce((select pa.ad from oyun.partiler pa where pa.id = d.davaci_parti)$a$, $a$coalesce(case when d.kamu then 'Kamu (Cumhuriyet Başsavcılığı)' end, (select pa.ad from oyun.partiler pa where pa.id = d.davaci_parti)$a$),
    jsonb_build_array('oyun.baro_durum_asil()', $a$'davaci',coalesce($a$, $a$'davaci',coalesce(case when d.kamu then 'Kamu (Cumhuriyet Başsavcılığı)' end,$a$),
    jsonb_build_array('oyun.baro_durum_asil()', $a$'davaci_bos',not exists$a$, $a$'davaci_bos',not d.kamu and not exists$a$),
    jsonb_build_array('oyun.baro_durum_asil()', $a$d.durum='acik' and (
      not exists$a$, $a$d.durum='acik' and (
      not d.kamu and not exists$a$)))
  loop
    select pg_get_functiondef((y->>0)::regprocedure) into strict f;
    k := y->>2;
    if position(k in f) > 0 then continue; end if;  -- tekrar çalıştırılabilir
    if (length(f) - length(replace(f, y->>1, ''))) / length(y->>1) <> 1 then
      raise exception 'Yama yeri bulunamadı ya da tek değil: % / %', y->>0, y->>1;
    end if;
    execute replace(f, y->>1, k);
  end loop;
end $yama$;
