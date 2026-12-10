-- 10.12.2026 (Ercan): Erken seçimde Cumhurbaşkanı aday adaylığı takvimde görünür; GB kararı ön seçim günü 22.00'ye kadar;
-- bağımsız CB imza hedefi = son 72 saatte aktif oyuncuların %3'ü (asgari 10), seçim başına bir kez sabitlenir.
-- Canlı migration: erken_secim_cb_adaylik_takvim_ve_sabit_imza_hedefi. Tekrar çalıştırılabilir.
create table if not exists oyun.cb_imza_hedef(
  secim_id bigint primary key, hedef integer not null, aktif integer not null, hesap_at timestamptz not null);
alter table oyun.cb_imza_hedef enable row level security;

create or replace function oyun.cb_imza_hedef_hesapla(t timestamptz)
returns table(hedef integer, aktif integer) language sql stable set search_path to '' as $f$
  select greatest(10, ceil(count(*) * 0.03)::int), count(*)::int
  from oyun.profiller pr where not pr.yasakli and pr.son_gorulme >= t - interval '72 hours'
$f$;
create or replace function oyun.cb_imza_hedefi(p_secim bigint, t timestamptz)
returns integer language sql stable set search_path to '' as $f$
  select coalesce((select h.hedef from oyun.cb_imza_hedef h where h.secim_id = p_secim),
                  (select x.hedef from oyun.cb_imza_hedef_hesapla(t) x))
$f$;
create or replace function oyun.cb_imza_hedef_sabitle(p_secim bigint, t timestamptz)
returns integer language plpgsql set search_path to '' as $f$
declare v integer;
begin
  insert into oyun.cb_imza_hedef(secim_id, hedef, aktif, hesap_at)
  select p_secim, x.hedef, x.aktif, t from oyun.cb_imza_hedef_hesapla(t) x on conflict (secim_id) do nothing;
  select h.hedef into v from oyun.cb_imza_hedef h where h.secim_id = p_secim;
  return v;
end $f$;
create or replace function oyun.cb_imza_hedef_tick()
returns integer language plpgsql set search_path to '' as $f$
declare t timestamptz := oyun.simdi(); r record; n integer := 0;
begin
  for r in select s.id from oyun.secimler s
           where s.tur = 'cb' and s.durum = 'bekliyor' and s.oy_bas > t and not coalesce(s.sonuc ? 'iptal', false)
             and exists (select 1 from oyun.secimler o where o.donem = s.donem and o.tur = 'cb_on' and o.basvuru_bas is not null and o.basvuru_bas <= t)
             and not exists (select 1 from oyun.cb_imza_hedef h where h.secim_id = s.id)
           limit 20 loop
    perform oyun.cb_imza_hedef_sabitle(r.id, t); n := n + 1;
  end loop;
  return n;
end $f$;
revoke all on function oyun.cb_imza_hedef_sabitle(bigint, timestamptz) from public, anon, authenticated;
revoke all on function oyun.cb_imza_hedef_tick() from public, anon, authenticated;

do $$
declare d text; y text;
begin
  d := pg_get_functiondef('public.bagimsiz_aday_ol(bigint)'::regprocedure);
  if position('cb_imza_hedef_sabitle' in d) = 0 then
    y := replace(d, $x$greatest(least(o.basvuru_bit,t+interval '72 hours'),least(t+interval '72 hours',h.oy_bas-interval '6 hours'))$x$,
      $x$case when h.ara_neden='erken_secim' and h.basvuru_bit>t then h.basvuru_bit else greatest(least(o.basvuru_bit,t+interval '72 hours'),least(t+interval '72 hours',h.oy_bas-interval '6 hours')) end$x$);
    y := replace(y, $x$greatest(10,ceil((select count(*) from oyun.profiller pr where not pr.yasakli and pr.son_gorulme>=t-interval '7 days')*0.03)::int)$x$,
      $x$oyun.cb_imza_hedef_sabitle(h.id,t)$x$);
    if y = d then raise exception 'bagimsiz_aday_ol: satır bulunamadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.durum_takvim'::regproc);
  if position('cb_imza_hedefi' in d) = 0 then
    y := replace(d, $x$s.ara_neden = 'erken_secim' and s.tur in ('mv_on','mv'))$x$, $x$s.ara_neden = 'erken_secim' and s.tur in ('mv_on','mv','cb_on'))$x$);
    y := replace(y, $x$'hedef_il_ad', (select i.ad from oyun.iller i where i.id = s.hedef_il_id),$x$,
      $x$'hedef_il_ad', case when s.tur = 'cb_on' and v.a = 'basvuru' and oyun.gercekci_siyaset()
          then 'Bağımsız adaylık için ' || oyun.cb_imza_hedefi((select bh.id from oyun.secimler bh where bh.donem = s.donem and bh.tur = 'cb' limit 1), t)::text || ' imza gerekir'
          else (select i.ad from oyun.iller i where i.id = s.hedef_il_id) end,$x$);
    if y = d then raise exception 'durum_takvim: satır bulunamadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.erken_genel_secim_olustur'::regproc);
  if position($x$('cb',dm,t,oyun.tr_an(ongun,22)$x$ in d) = 0 then
    y := replace(d, $x$('cb',dm,t,oyun.tr_an(ongun,8),oyun.tr_an(secgun,8)$x$, $x$('cb',dm,t,oyun.tr_an(ongun,22),oyun.tr_an(secgun,8)$x$);
    if y = d then raise exception 'erken_genel_secim_olustur: satır bulunamadı'; end if;
    execute y;
  end if;
end $$;

select cron.schedule('cb-imza-hedef', '*/5 * * * *', 'select oyun.cb_imza_hedef_tick()');
