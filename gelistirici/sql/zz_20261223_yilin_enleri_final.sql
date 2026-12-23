-- 23.12.2026 · YILIN ENLERİ: BİRİNCİLİKTE EŞİTLİK → KISA FİNAL OYLAMASI (Ercan: "kısa süreli final oylaması olsun eşitlik çıkınca").
--  • Oylama kapanınca birincilikte eşitlik varsa o dalda yalnız eşit kalanlar arasında yeni oylama açılır: tören günü 10.00–20.00
--    (fin_bas / fin_bit; boşsa törenden 11,5 saat önce – 1,5 saat önce). Herkesin o dalda yeniden 1 oy hakkı olur.
--  • Final de eşit biterse: daha çok aday gösterilen, o da eşitse daha önce finale kalan kazanır (eski kural).
--  • Oy sayıları törene kadar gizli kalır. Eşitlik yoksa hiçbir şey değişmez.

alter table oyun.ye_etkinlik add column if not exists fin_bas timestamptz;
alter table oyun.ye_etkinlik add column if not exists fin_bit timestamptz;
alter table oyun.ye_etkinlik add column if not exists final_var boolean not null default false;
alter table oyun.ye_etkinlik add column if not exists final_bildirildi boolean not null default false;
alter table oyun.ye_aday add column if not exists final boolean not null default false;
alter table oyun.ye_aday add column if not exists final_oy integer;
create table if not exists oyun.ye_final_oy (
  etkinlik_id bigint not null, dal text not null, user_id uuid not null,
  aday_id bigint not null references oyun.ye_aday(id), zaman timestamptz not null default now(),
  primary key (etkinlik_id, dal, user_id));
create index if not exists ye_final_oy_aday on oyun.ye_final_oy (aday_id);
alter table oyun.ye_final_oy enable row level security;
revoke all on oyun.ye_final_oy from public, anon, authenticated;

create or replace function oyun.ye_evre(e oyun.ye_etkinlik, t timestamp with time zone)
 returns text language sql stable security definer set search_path to ''
as $f$
  select case
    when t < e.aday_bas then 'yakinda'
    when t < e.aday_bit then 'aday'
    when t < e.oy_bas or not e.finalist_tamam then 'ara'
    when t < e.oy_bit then 'oy'
    when e.final_var and not e.sonuc_hesap and t >= e.fin_bas and t < e.fin_bit then 'final'
    when t < e.toren or not e.sonuc_hesap then 'bekle'
    when t < e.toren + make_interval(secs => ((select count(*) from oyun.ye_dal d where d.etkinlik_id = e.id) + 1) * e.dal_ara_sn) then 'toren'
    else 'bitti' end
$f$;

create or replace function oyun.ye_sayim(p_etkinlik bigint)
 returns void language plpgsql security definer set search_path to ''
as $f$
declare e oyun.ye_etkinlik; t timestamptz := oyun.simdi(); f1 timestamptz; f2 timestamptz; n int := 0;
begin
  select * into e from oyun.ye_etkinlik where id = p_etkinlik for update;
  if e.id is null or e.sonuc_hesap or e.final_var or not e.finalist_tamam then return; end if;
  update oyun.ye_aday y set oy = s.n, sonuc_sira = s.rn
    from (select a.id, coalesce(c.n, 0) n,
                 row_number() over (partition by a.dal order by coalesce(c.n, 0) desc, a.oneri desc, a.sira) rn
            from oyun.ye_aday a
            left join (select o.aday_id, count(*) n from oyun.ye_oy o join oyun.profiller pr on pr.id = o.user_id
                        where o.etkinlik_id = e.id and not pr.yasakli group by o.aday_id) c on c.aday_id = a.id
           where a.etkinlik_id = e.id) s
   where y.id = s.id;
  f1 := greatest(e.oy_bit, coalesce(e.fin_bas, e.toren - interval '690 minutes'));
  f2 := least(e.toren, coalesce(e.fin_bit, e.toren - interval '90 minutes'));
  if f2 > f1 and t < f2 - interval '30 minutes' then
    update oyun.ye_aday y set final = true
      from (select a.id, count(*) over (partition by a.dal) kac
              from (select a0.id, a0.dal, rank() over (partition by a0.dal order by a0.oy desc) r from oyun.ye_aday a0 where a0.etkinlik_id = e.id) a
             where a.r = 1) s
     where y.id = s.id and s.kac > 1;
    get diagnostics n = row_count;
  end if;
  if n > 0 then
    update oyun.ye_etkinlik set final_var = true, fin_bas = f1, fin_bit = f2 where id = e.id;
  else
    update oyun.ye_etkinlik set sonuc_hesap = true where id = e.id;
  end if;
end $f$;

create or replace function oyun.ye_final_sayim(p_etkinlik bigint)
 returns void language plpgsql security definer set search_path to ''
as $f$
declare e oyun.ye_etkinlik;
begin
  select * into e from oyun.ye_etkinlik where id = p_etkinlik for update;
  if e.id is null or e.sonuc_hesap or not e.final_var then return; end if;
  update oyun.ye_aday y set final_oy = coalesce((select count(*) from oyun.ye_final_oy o join oyun.profiller pr on pr.id = o.user_id
                                                  where o.aday_id = y.id and not pr.yasakli), 0)
   where y.etkinlik_id = e.id and y.final;
  update oyun.ye_aday y set sonuc_sira = s.rn
    from (select a.id, row_number() over (partition by a.dal order by a.oy desc, a.final_oy desc nulls last, a.oneri desc, a.sira) rn
            from oyun.ye_aday a where a.etkinlik_id = e.id) s
   where y.id = s.id;
  update oyun.ye_etkinlik set sonuc_hesap = true where id = e.id;
end $f$;

create or replace function public.yilin_enleri_final_oyla(p_dal text, p_aday bigint)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik := oyun.ye_gecerli(); y oyun.ye_aday; engel text;
begin
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  if not e.final_var or e.sonuc_hesap or t < e.fin_bas or t >= e.fin_bit then raise exception 'Final oylaması şu an açık değil.'; end if;
  select * into y from oyun.ye_aday where id = p_aday and etkinlik_id = e.id and dal = p_dal and final;
  if y.id is null then raise exception 'Bu aday final oylamasında değil.'; end if;
  engel := oyun.ye_engel(p, e, 'final', p_dal);
  if engel is not null then raise exception '%', engel; end if;
  insert into oyun.ye_final_oy (etkinlik_id, dal, user_id, aday_id, zaman) values (e.id, p_dal, p.id, y.id, t)
    on conflict (etkinlik_id, dal, user_id) do nothing;
  if not found then raise exception 'Bu dalın finalinde oyunu zaten kullandın.'; end if;
  return jsonb_build_object('tamam', true, 'dal', p_dal, 'aday', y.id);
end $f$;

revoke all on function oyun.ye_evre(oyun.ye_etkinlik, timestamptz), oyun.ye_sayim(bigint), oyun.ye_final_sayim(bigint), public.yilin_enleri_final_oyla(text, bigint) from public, anon, authenticated;
grant execute on function public.yilin_enleri_final_oyla(text, bigint) to authenticated, service_role;

do $yama$
declare r record; f text; y text; i int;
begin
  for r in select * from (values
    ('oyun.ye_engel(oyun.profiller,oyun.ye_etkinlik,text,text)', array[
      $a$    if p_tablo = 'oy' then
      var :=$a$, $b$    if p_tablo = 'final' then
      var := exists (select 1 from oyun.ye_final_oy o where o.etkinlik_id = e.id and o.dal = p_dal and o.user_id = r.user_id);
    elsif p_tablo = 'oy' then
      var :=$b$,
      $a$case when p_tablo = 'oy' then 'Bu cihazdan$a$, $b$case when p_tablo in ('oy', 'final') then 'Bu cihazdan$b$]),
    ('oyun.ye_ortak(oyun.ye_etkinlik)', array[
      $a$'finalist', d.finalist,$a$, $b$'finalist', d.finalist,
        'final', e.final_var and exists (select 1 from oyun.ye_aday y where y.etkinlik_id = e.id and y.dal = d.kod and y.final),$b$,
      $a$'metin', y.metin)$a$, $b$'metin', y.metin)
                     || case when y.final then jsonb_build_object('final', true) || case when z.acik then jsonb_build_object('final_oy', coalesce(y.final_oy, 0)) else '{}'::jsonb end else '{}'::jsonb end$b$]),
    ('public.yilin_enleri_detay()', array[
      $a$    'alkis', (select coalesce(jsonb_agg(k.dal)$a$, $b$    'final', (select coalesce(jsonb_object_agg(o.dal, o.aday_id), '{}'::jsonb) from oyun.ye_final_oy o where o.user_id = u and o.etkinlik_id = e.id),
    'alkis', (select coalesce(jsonb_agg(k.dal)$b$]),
    ('public.yilin_enleri_durum()', array[
      $a$    'dal_sayi', n,$a$, $b$    'dal_sayi', n,
    'final_var', e.final_var, 'fin_bas', case when e.final_var then e.fin_bas end, 'fin_bit', case when e.final_var then e.fin_bit end,
    'final_dal', case when e.final_var then (select count(distinct y.dal) from oyun.ye_aday y where y.etkinlik_id = e.id and y.final) else 0 end,
    'final_oy', case when e.final_var then (select count(*) from oyun.ye_final_oy o where o.user_id = u and o.etkinlik_id = e.id) else 0 end,$b$]),
    ('oyun.ye_tick()', array[
      $a$    if e.finalist_tamam and not e.sonuc_hesap and t >= e.oy_bit then
      perform oyun.ye_sayim(e.id);
      e.sonuc_hesap := true;
    end if;$a$, $b$    if e.finalist_tamam and not e.sonuc_hesap and not e.final_var and t >= e.oy_bit then
      perform oyun.ye_sayim(e.id);
      select * into e from oyun.ye_etkinlik x where x.id = e.id;
    end if;

    -- 23.12.2026: birincilikte eşitlik çıkan dallarda kısa final oylaması
    if e.final_var and not e.final_bildirildi and t >= e.fin_bas then
      if t < e.fin_bit then
        select count(distinct a.dal) into n from oyun.ye_aday a where a.etkinlik_id = e.id and a.final;
        perform oyun.ye_aktife_bildir(format('🗳️ %s: %s dalda birincilik eşit bitti! Final oylaması açıldı, bugün %s''e kadar yeniden oy ver. Gündem''in üstündeki Yılın Enleri kartına dokun.',
                                             e.ad, n, to_char(e.fin_bit at time zone 'Europe/Istanbul', 'HH24:MI')), t);
      end if;
      update oyun.ye_etkinlik set final_bildirildi = true where id = e.id;
    end if;
    if e.final_var and not e.sonuc_hesap and t >= e.fin_bit then
      perform oyun.ye_final_sayim(e.id);
      e.sonuc_hesap := true;
    end if;$b$,
      $a$d.ad, y.ad, yuzde, y.oy), null::smallint$a$, $b$d.ad, y.ad, yuzde, y.oy) || case when y.final then ' · eşitlik final oylamasıyla bozuldu' else '' end, null::smallint$b$])
  ) v(ad, parca) loop
    f := pg_get_functiondef(r.ad::regprocedure);
    if position('final' in replace(f, 'finalist', '')) > 0 then continue; end if;
    y := f;
    for i in 1 .. array_length(r.parca, 1) / 2 loop
      if position(r.parca[2 * i - 1] in y) = 0 then raise exception '%: yama yeri % bulunamadı', r.ad, i; end if;
      y := replace(y, r.parca[2 * i - 1], r.parca[2 * i]);
    end loop;
    execute y;
  end loop;
end $yama$;
