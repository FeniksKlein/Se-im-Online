-- 26.12.2026 (Destek #3705 incelenirken bulundu): seçim barajı kanunu, süren milletvekili ARA seçiminin kuralını oy verilirken değiştirebiliyordu.
-- Genel seçimde zaten "seçim bitince uygulanır" kuralı vardı; ara seçim de aynı kurala bağlandı (kanun, anayasa değişikliği ve zamanlayıcı).
create or replace function oyun.baraj_kilit(t timestamptz) returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from oyun.secimler o join oyun.secimler g on g.donem = o.donem and g.tur = 'mv'
                  where o.tur = 'mv_on' and t >= o.basvuru_bas and g.durum = 'bekliyor')
      or exists (select 1 from oyun.secimler s where s.tur = 'mv_ara' and s.durum = 'bekliyor' and t >= s.basvuru_bas)
$$;
revoke all on function oyun.baraj_kilit(timestamptz) from public, anon, authenticated;
do $y$
declare d text; y text; f text;
begin
  select pg_get_functiondef(p.oid) into strict d from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanun_yururluk';
  if d not like '%baraj_kilit%' then
    y := replace(d, 'if pencere then', 'pencere := oyun.baraj_kilit(t);' || E'\n    if pencere then');
    if y = d then raise exception 'kanun_yururluk yamalanamadı'; end if; execute y;
  end if;
  select pg_get_functiondef(p.oid) into strict d from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanun_tick';
  if d not like '%baraj_kilit%' then
    f := 'if (select bekleyen_baraj from oyun.ulke where id = 1) is not null';
    y := replace(d, f, 'if not oyun.baraj_kilit(t) and (select bekleyen_baraj from oyun.ulke where id = 1) is not null');
    if y = d then raise exception 'kanun_tick yamalanamadı'; end if; execute y;
  end if;
  select pg_get_functiondef(p.oid) into strict d from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'anayasa_uygula';
  if d not like '%baraj_kilit%' then
    f := $k$if exists(select 1 from oyun.secimler o join oyun.secimler g on g.donem=o.donem and g.tur='mv' where o.tur='mv_on' and t>=o.basvuru_bas and g.durum='bekliyor') then update oyun.ulke set bekleyen_baraj$k$;
    y := replace(d, f, 'if oyun.baraj_kilit(t) then update oyun.ulke set bekleyen_baraj');
    if y = d then raise exception 'anayasa_uygula yamalanamadı'; end if; execute y;
  end if;
end $y$;
