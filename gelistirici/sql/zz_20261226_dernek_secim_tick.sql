-- 26.12.2026 (Destek #3690): dernek seçimi yalnız biri ekranı açınca sonuçlanıyordu; artık süre dolunca kendiliğinden sonuçlanır.
-- 26.12.2026 öncesinde süresi dolmuş, sonuçlanmamış 7 eski seçime bilerek dokunmaz (yönetim kararı bekliyor).
create or replace function oyun.sos_dernek_tick() returns integer language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; t timestamptz := oyun.simdi();
begin
  for r in select id from oyun.sos_dernek_secim where durum = 'acik' and oy_bit <= t and oy_bit > timestamptz '2026-12-26 11:00+00' order by oy_bit limit 50 loop
    begin
      perform oyun.sos_dernek_bitir(r.id, t); n := n + 1;
    exception when others then
      perform oyun.tick_hata_yaz('sos_dernek', sqlerrm, r.id::text);
    end;
  end loop;
  return n;
end $$;
revoke all on function oyun.sos_dernek_tick() from public;
do $cron$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('dernek-secim-bitir', '*/5 * * * *', 'select oyun.sos_dernek_tick()');
  end if;
end $cron$;
