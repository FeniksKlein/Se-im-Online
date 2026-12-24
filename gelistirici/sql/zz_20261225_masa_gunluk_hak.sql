-- 25.12.2026 (Destek #3539): Şirket Masası, ortağın çekebileceği birikmiş günlük kâr payını da döndürür (gunluk_hak).
create or replace function oyun.sm_gunluk_hak(p_sirket bigint, u uuid) returns numeric
language sql stable set search_path to '' as $f$
  select case when exists (select 1 from oyun.eko_isletmeler e where e.sirket_id = s.id) then
    floor(greatest(0, least(
      coalesce((select sum(h.hak - h.cekilen) from oyun.eko_ortak_gunluk_hak h
                 where h.sirket_id = s.id and h.user_id = u
                   and h.gun < (oyun.simdi() at time zone 'Europe/Istanbul')::date), 0),
      s.kasa - s.sermaye - coalesce((select sum(round(bm.anapara * (1 + bm.faiz / 100), 2)) from oyun.banka_mevduat bm
                 where bm.banka_id = s.id and not bm.kapandi), 0)))) else 0 end
  from oyun.sirketler s where s.id = p_sirket and s.aktif
$f$;
revoke all on function oyun.sm_gunluk_hak(bigint, uuid) from public, anon, authenticated;

do $yama$
declare d text := pg_get_functiondef('public.sirket_masasi()'::regprocedure); y text;
begin
  if d like '%gunluk_hak%' then return; end if;
  y := replace(d, $k$      'kar_kasada', coalesce(r.kar_kasada, false),$k$,
$k$      'gunluk_hak', coalesce(oyun.sm_gunluk_hak(r.id, p.id), 0),
      'kar_kasada', coalesce(r.kar_kasada, false),$k$);
  if y = d then raise exception 'sirket_masasi yamalanamadı'; end if;
  execute y;
end $yama$;
