-- 22.12.2026 (Ercan: "önerilerini uygula") — Yönetime Yaz #3227, #3222, #3231. Canlıda: oneri_uc_kural_20261222.
-- 1) Siyasi geçmişte Genel Başkanlık ve GBY'lik  2) Süresi biten kendi panosuna yeniden teklif  3) Belediye ara seçiminde en az 24 saat başvuru

-- ============ 1) PARTİ GÖREV GEÇMİŞİ ============
create table if not exists oyun.parti_gorev_gecmis (
  id bigint generated always as identity primary key,
  user_id uuid not null references oyun.profiller(id) on delete cascade,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  tur text not null check (tur in ('gb', 'gby')),
  bas timestamptz not null,
  bit timestamptz
);
create index if not exists parti_gorev_gecmis_user on oyun.parti_gorev_gecmis(user_id, bas desc);
create unique index if not exists parti_gorev_gecmis_acik on oyun.parti_gorev_gecmis(parti_id, user_id, tur) where bit is null;
alter table oyun.parti_gorev_gecmis enable row level security;
revoke all on oyun.parti_gorev_gecmis from anon, authenticated;

-- Görev başlar. Kadro kaydedilirken sil+ekle yapıldığı için 10 dakika içinde geri gelen görev aynı satırdan sürer.
create or replace function oyun.parti_gorev_basla(p_user uuid, p_parti bigint, p_tur text, t timestamptz) returns void
language plpgsql security definer set search_path to '' as $f$
begin
  if p_user is null or exists (select 1 from oyun.parti_gorev_gecmis g where g.user_id = p_user and g.parti_id = p_parti and g.tur = p_tur and g.bit is null) then return; end if;
  update oyun.parti_gorev_gecmis set bit = null where id = (select g.id from oyun.parti_gorev_gecmis g
    where g.user_id = p_user and g.parti_id = p_parti and g.tur = p_tur and g.bit >= t - interval '10 minutes' order by g.bit desc limit 1);
  if not found then insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas) values (p_user, p_parti, p_tur, t) on conflict do nothing; end if;
end $f$;
create or replace function oyun.parti_gorev_bitir(p_user uuid, p_parti bigint, p_tur text, t timestamptz) returns void
language sql security definer set search_path to '' as $f$
  update oyun.parti_gorev_gecmis set bit = greatest(t, bas) where user_id = p_user and parti_id = p_parti and tur = p_tur and bit is null
$f$;
revoke all on function oyun.parti_gorev_basla(uuid, bigint, text, timestamptz), oyun.parti_gorev_bitir(uuid, bigint, text, timestamptz) from public, anon, authenticated;

-- Kayıt tutma asıl işlemi hiçbir koşulda durdurmaz.
create or replace function oyun.parti_gorev_gb_tg() returns trigger language plpgsql security definer set search_path to '' as $f$
declare t timestamptz := oyun.simdi();
begin
  begin
    if tg_op = 'UPDATE' and old.gb is not null and (new.gb is distinct from old.gb or (coalesce(new.kapali, false) and not coalesce(old.kapali, false))) then
      perform oyun.parti_gorev_bitir(old.gb, new.id, 'gb', t);
    end if;
    if new.gb is not null and not coalesce(new.kapali, false) then perform oyun.parti_gorev_basla(new.gb, new.id, 'gb', t); end if;
  exception when others then raise warning 'parti_gorev_gb_tg: %', sqlerrm;
  end;
  return null;
end $f$;
drop trigger if exists parti_gorev_gecmis_gb on oyun.partiler;
create trigger parti_gorev_gecmis_gb after insert or update of gb, kapali on oyun.partiler for each row execute function oyun.parti_gorev_gb_tg();

create or replace function oyun.parti_gorev_gby_tg() returns trigger language plpgsql security definer set search_path to '' as $f$
declare t timestamptz := oyun.simdi();
begin
  begin
    if tg_op = 'DELETE' or (tg_op = 'UPDATE' and (old.user_id is distinct from new.user_id or old.parti_id is distinct from new.parti_id)) then
      if not exists (select 1 from oyun.parti_gby g where g.user_id = old.user_id and g.parti_id = old.parti_id) then
        perform oyun.parti_gorev_bitir(old.user_id, old.parti_id, 'gby', t);
      end if;
    end if;
    if tg_op <> 'DELETE' then perform oyun.parti_gorev_basla(new.user_id, new.parti_id, 'gby', t); end if;
  exception when others then raise warning 'parti_gorev_gby_tg: %', sqlerrm;
  end;
  return null;
end $f$;
drop trigger if exists parti_gorev_gecmis_gby on oyun.parti_gby;
create trigger parti_gorev_gecmis_gby after insert or delete or update of user_id, parti_id on oyun.parti_gby for each row execute function oyun.parti_gorev_gby_tg();

-- Geçmişi doldur (bir kez): GB = kurultay kazananları; bitiş = sonraki boşalma/kazanan/başkan değişikliği/partiden ayrılma. GBY = şu an görevde olanlar.
do $d$
declare r record; v_bit timestamptz;
begin
  if exists (select 1 from oyun.parti_gorev_gecmis) then return; end if;
  for r in
    with w as (
      select coalesce(k.parti_id, s.hedef_parti_id) parti, k.user_id, coalesce(s.goreve_bas, s.sonuc_at) bas
        from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id
       where s.tur = 'kurultay' and coalesce(k.parti_id, s.hedef_parti_id) is not null and coalesce(s.goreve_bas, s.sonuc_at) <= oyun.simdi()),
    x as (select w.*, lag(user_id) over (partition by parti order by bas) onceki from w),
    y as (select * from x where onceki is distinct from user_id)
    select y.parti, y.user_id, y.bas, lead(y.bas) over (partition by y.parti order by y.bas) sonraki, p.gb, p.kapali
      from y join oyun.partiler p on p.id = y.parti order by y.parti, y.bas
  loop
    if r.gb = r.user_id and r.sonraki is null and not coalesce(r.kapali, false) then v_bit := null;
    else
      v_bit := least(r.sonraki,
        (select min(s.basvuru_bas) from oyun.secimler s where s.tur = 'kurultay' and s.ara and s.hedef_parti_id = r.parti and s.ara_neden = 'genel_baskan_istifa'
            and s.basvuru_bas > r.bas and s.basvuru_bas > coalesce((select max(coalesce(s2.goreve_bas, s2.sonuc_at)) from oyun.kazananlar k2 join oyun.secimler s2 on s2.id = k2.secim_id
                 where s2.tur = 'kurultay' and k2.user_id = r.user_id and coalesce(k2.parti_id, s2.hedef_parti_id) = r.parti and coalesce(s2.goreve_bas, s2.sonuc_at) < coalesce(r.sonraki, 'infinity')), r.bas)),
        (select min(g.zaman) from oyun.parti_gb_degisim g where g.parti_id = r.parti and g.zaman > r.bas),
        (select min(g.zaman) from oyun.parti_gecis g where g.user_id = r.user_id and g.eski_parti = r.parti and g.zaman > r.bas));
      continue when v_bit is null;
    end if;
    insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas, bit) values (r.user_id, r.parti, 'gb', r.bas, v_bit) on conflict do nothing;
  end loop;
  insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas)
    select p.gb, p.id, 'gb', greatest(coalesce((select max(g.zaman) from oyun.parti_gb_degisim g where g.parti_id = p.id), case when p.gb = p.kurucu then p.kurulus end, oyun.simdi()), coalesce(p.kurulus, '-infinity'))
      from oyun.partiler p where p.gb is not null and not coalesce(p.kapali, false)
       and not exists (select 1 from oyun.parti_gorev_gecmis g where g.parti_id = p.id and g.user_id = p.gb and g.tur = 'gb' and g.bit is null);
  insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas)
    select g.user_id, g.parti_id, 'gby', min(coalesce(g.atama, oyun.simdi())) from oyun.parti_gby g where g.user_id is not null group by 1, 2 on conflict do nothing;
end $d$;

do $d$
declare d text := pg_get_functiondef('public.oyuncu_kart(text)'::regprocedure); y text;
begin
  if position('SIYASI_GECMIS_PARTI' in d) = 0 then
    y := replace(d, '                          ) x order by x.bas desc limit 20) g)', '                            union all
                            /*SIYASI_GECMIS_PARTI*/
                            select (select pt.kisa from oyun.partiler pt where pt.id = pg.parti_id) || case pg.tur when ''gb'' then '' Genel Başkanı'' else '' Genel Başkan Yardımcısı'' end, pg.bas, pg.bit
                              from oyun.parti_gorev_gecmis pg where pg.user_id = h.id
                          ) x order by x.bas desc limit 20) g)');
    if y = d then raise exception 'oyuncu_kart çapası yok'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.milletvekili_ozgecmis(text)'::regprocedure);
  if position('SIYASI_GECMIS_PARTI' in d) = 0 then
    y := replace(d, 'jsonb_build_object(''makam'', oyun.makam_ad(m.tur, m.il_id, m.bakanlik), ''bas'', m.bas, ''bit'', m.bit) order by m.bas desc)
        from oyun.makamlar m where m.user_id = pr.id and m.tur <> ''mv'')', 'jsonb_build_object(''makam'', m.makam, ''bas'', m.bas, ''bit'', m.bit) order by m.bas desc)
        from (select oyun.makam_ad(m0.tur, m0.il_id, m0.bakanlik) makam, m0.bas, m0.bit from oyun.makamlar m0 where m0.user_id = pr.id and m0.tur <> ''mv''
              union all /*SIYASI_GECMIS_PARTI*/
              select (select pt.kisa from oyun.partiler pt where pt.id = pg.parti_id) || case pg.tur when ''gb'' then '' Genel Başkanı'' else '' Genel Başkan Yardımcısı'' end, pg.bas, pg.bit
                from oyun.parti_gorev_gecmis pg where pg.user_id = pr.id) m)');
    if y = d then raise exception 'milletvekili_ozgecmis çapası yok'; end if;
    execute y;
  end if;
end $d$;

-- ============ 2) KENDİ PANOSUNU YENİLEME ============
-- Hak, işletme satırıyla değil farklı YERLE (il / ülke geneli) sayılır ve teklif verilen yer hariç tutulur: 3 + 3 sınırı aynı kalır,
-- hakkı dolu olan yalnız zaten elinde tuttuğu yerin yeni dönemine teklif verebilir.
create or replace function oyun.pano_tekel_yer(u uuid, p_tur text, p_kapsam text, p_il smallint) returns integer
language sql stable security definer set search_path to '' as $f$
  with sirketlerim as (select s.id from oyun.sirketler s where s.yonetici = u or s.kurucu = u),
  yer as (
    select z.kapsam, z.il_id from oyun.pano_isletme z where z.durum = 'aktif' and z.bit > now()
       and case when p_tur = 'sirket' then z.isletmeci_tur = 'sirket' and z.isletmeci_id in (select id from sirketlerim)
                else z.isletmeci_tur = 'oyuncu' and z.isletmeci_user = u end
    union
    select i.kapsam, i.il_id from oyun.pano_ihale i
     cross join lateral (select t.* from oyun.pano_ihale_teklif t where t.ihale_id = i.id and t.durum = 'bekliyor' order by t.tutar desc, t.zaman asc limit 1) t
     where i.durum = 'acik' and case when p_tur = 'sirket' then t.teklif_tur = 'sirket' and t.teklif_id in (select id from sirketlerim)
                else t.teklif_tur = 'oyuncu' and t.user_id = u end)
  select count(*)::int from yer where not (kapsam = p_kapsam and il_id is not distinct from p_il)
$f$;
revoke all on function oyun.pano_tekel_yer(uuid, text, text, smallint) from public, anon, authenticated;
do $d$
declare d text := pg_get_functiondef('public.pano_ihale_teklif_ver(bigint,text,bigint,numeric)'::regprocedure); y text;
begin
  if position('pano_tekel_yer' in d) = 0 then
    y := replace(d, 'n := oyun.pano_tekel_sayi(p.id, tur);', 'n := oyun.pano_tekel_yer(p.id, tur, i.kapsam, i.il_id::smallint); /*PANO_YENILEME*/');
    if y = d then raise exception 'pano çapası yok'; end if;
    execute y;
  end if;
end $d$;

-- ============ 3) BELEDİYE ARA SEÇİMİ: EN AZ 24 SAAT BAŞVURU ============
do $d$
declare d text := pg_get_functiondef('oyun.ara_secim_olustur(text,bigint,smallint,timestamptz)'::regprocedure); y text;
begin
  if position('ARA_BEL_24SAAT' in d) = 0 then
    y := replace(d, 'ilk_gun := (t at time zone ''Europe/Istanbul'')::date + 1; ikinci_gun := ilk_gun + 1; /*ARA_BEL_UZUN*/',
'ilk_gun := (t at time zone ''Europe/Istanbul'')::date + 1; /*ARA_BEL_UZUN*/
    /*ARA_BEL_24SAAT: basvuru en az 24 saat acik kalir; uzatma olagan belediye secimine denk gelecekse uzatilmaz*/
    if oyun.tr_an(ilk_gun,12) < t + interval ''24 hours'' and not exists (select 1 from oyun.secimler s where s.tur = ''bel'' and not s.ara and s.durum <> ''tamam''
         and s.oy_bas > t and s.oy_bas <= oyun.tr_an(ilk_gun + 2, 23)) then
      ilk_gun := ilk_gun + 1;
    end if;
    ikinci_gun := ilk_gun + 1;');
    if y = d then raise exception 'ara seçim çapası yok'; end if;
    execute y;
  end if;
end $d$;

-- Sonradan kurulan partilerin kurucu genel başkanları: kuruluştan ilk boşalmaya/kurultaya kadar. Canlıda: parti_kurucu_gb_gecmisi_20261222.
update oyun.parti_gorev_gecmis g set bas = p.kurulus
  from oyun.partiler p
 where p.id = g.parti_id and not coalesce(p.sistem, false) and g.tur = 'gb' and g.user_id = p.kurucu and p.kurulus < g.bas
   and not exists (select 1 from oyun.parti_gorev_gecmis x where x.parti_id = g.parti_id and x.tur = 'gb' and x.bas < g.bas);
insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas, bit)
select k.uid, p.id, 'gb', p.kurulus,
       least((select min(g.bas) from oyun.parti_gorev_gecmis g where g.parti_id = p.id and g.tur = 'gb'),
             (select min(s.basvuru_bas) from oyun.secimler s where s.tur = 'kurultay' and s.ara and s.hedef_parti_id = p.id),
             (select min(g.zaman) from oyun.parti_gecis g where g.user_id = k.uid and g.eski_parti = p.id))
  from oyun.partiler p
  cross join lateral (select coalesce(p.kurucu, case when p.kisa = 'DETP' then (select pr.id from oyun.profiller pr where lower(pr.kad) = 'cemdogan') end) uid) k
 where not coalesce(p.sistem, false) and k.uid is not null
   and p.kurulus < (select min(g.bas) from oyun.parti_gorev_gecmis g where g.parti_id = p.id and g.tur = 'gb')
   and not exists (select 1 from oyun.parti_gorev_gecmis g where g.parti_id = p.id and g.tur = 'gb' and g.user_id = k.uid);
