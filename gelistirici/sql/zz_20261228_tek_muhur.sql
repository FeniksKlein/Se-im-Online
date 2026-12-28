-- 28.12.2026 · TEK MÜHÜR: günde bir sayı, kimsenin seçmediği en küçük sayı kazanır (Oyun Salonu'nun 5. oyunu; Ercan: "Tek mühürü yayına al")
-- Ekran: www/tek_muhur.js (window.TMH), lobi: www/oyun_salonu.js. zz_20261228_parti_oyunlari.sql'den SONRA çalışır (salon_sayilar / salon_oyunlar'ı yeniden yazar).
-- KALICI KURALLAR
--  1) Günün kazananı 50.000 ₺ alır (tmh_ayar.odul) ve ilan edilir: oyun ekranı + Gündem haberi (oyun.olay) + kazanana bildirim (Ercan, 28.12.2026; önceki "ödül olmasın" kararının yerine). Puan ve sıralama yok.
--  2) Günlük düzen (Türkiye saati): 00.00 yeni tur, 21.45 tahminler kapanır, 22.00 kazanan belirlenir ve ilan edilir. Oyuncu günde bir kez mühür basar; geri alınmaz.
--  3) Tur bitmeden sayılar hiçbir çağrıyla dışarı verilmez (oyuncu yalnız kendi sayısını, herkes yalnız kaç mühür basıldığını görür).
--  4) Bir cihazdan turda bir hesap oynar (Yılın Enleri'nin cihaz ölçüsü; yönetimin onayladığı ortak cihazlar serbest). Engelli hesabın mührü sayılmaz.
--  5) Tek kalan sayı yoksa o gün kazanan çıkmaz, ödül verilmez ve devretmez.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{muhur}' where not 'muhur' = any(oyunlar);   Kapatma: update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'muhur');
create table if not exists oyun.tmh_ayar (id boolean primary key default true check (id), saat int not null default 21 check (saat between 0 and 23), en_buyuk int not null default 999 check (en_buyuk between 9 and 9999), min_surum text not null default '2026.12.28-18');
insert into oyun.tmh_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.tmh_tur (
  id int generated always as identity primary key, baslama timestamptz not null, bitis timestamptz not null, durum text not null default 'acik' check (durum in ('acik','bitti')),
  kazanan uuid references oyun.profiller(id) on delete set null, sayi int, kisi int
);
alter table oyun.tmh_ayar add column if not exists kapanis time not null default '21:45';   -- saat kolonu artık kullanılmaz
alter table oyun.tmh_ayar add column if not exists ilan time not null default '22:00';
alter table oyun.tmh_ayar add column if not exists odul numeric not null default 50000 check (odul >= 0);
alter table oyun.tmh_ayar alter column min_surum set default '2026.12.28-18';
update oyun.tmh_ayar set min_surum = '2026.12.28-18' where min_surum = '2026.12.28-17';
alter table oyun.tmh_tur add column if not exists gun date;            -- turun günü; bitis = tahminlerin kapanışı, ilan = kazananın açıklanması
alter table oyun.tmh_tur add column if not exists ilan timestamptz;
alter table oyun.tmh_tur add column if not exists odul numeric;
update oyun.tmh_tur set gun = (baslama at time zone 'Europe/Istanbul')::date, bitis = ((baslama at time zone 'Europe/Istanbul')::date + time '21:45') at time zone 'Europe/Istanbul', ilan = ((baslama at time zone 'Europe/Istanbul')::date + time '22:00') at time zone 'Europe/Istanbul' where gun is null;
create unique index if not exists tmh_tur_gun on oyun.tmh_tur(gun);
create unique index if not exists tmh_tur_tek on oyun.tmh_tur(durum) where durum = 'acik';
create index if not exists tmh_tur_kazanan on oyun.tmh_tur(kazanan) where kazanan is not null;
create table if not exists oyun.tmh_muhur (
  tur_id int not null references oyun.tmh_tur(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade,
  sayi int not null check (sayi > 0), zaman timestamptz not null default clock_timestamp(), primary key (tur_id, user_id)
);
create index if not exists tmh_muhur_kisi on oyun.tmh_muhur(user_id);
do $g$ declare r text; begin
  foreach r in array array['tmh_ayar','tmh_tur','tmh_muhur'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

create or replace function oyun.tmh_gorur(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select coalesce((select 'muhur' = any(oyunlar) from oyun.kht_ayar where id), false) or exists (select 1 from oyun.kht_deneme where user_id = u) $f$;
create or replace function oyun.tmh_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin if not oyun.tmh_gorur(p.id) then raise exception 'Tek Mühür şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.tmh_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare d oyun.tmh_tur; a oyun.tmh_ayar; t timestamptz := clock_timestamp(); k record; v_ad text; n int; g date := (t at time zone 'Europe/Istanbul')::date;
begin
  select * into d from oyun.tmh_tur order by gun desc limit 1;
  if d.id is not null and ((d.durum = 'acik' and d.ilan > t) or (d.durum = 'bitti' and d.gun >= g)) then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('tmh', 0));   -- son anda basılan mühür ya sayıma girer ya reddedilir; ödül bir kez ödenir
  select * into a from oyun.tmh_ayar where id; select * into d from oyun.tmh_tur order by gun desc limit 1;
  if d.durum = 'acik' and d.ilan <= t then
    select m.sayi, (array_agg(m.user_id))[1] u into k from oyun.tmh_muhur m join oyun.profiller p on p.id = m.user_id and not coalesce(p.yasakli, false)
     where m.tur_id = d.id group by m.sayi having count(*) = 1 order by m.sayi limit 1;
    select count(*) into n from oyun.tmh_muhur where tur_id = d.id;
    update oyun.tmh_tur set durum = 'bitti', kazanan = k.u, sayi = k.sayi, kisi = n, odul = case when k.u is not null then a.odul else 0 end where id = d.id;
    if k.u is not null then
      select coalesce(nullif(btrim(ad_soyad), ''), kad) into v_ad from oyun.profiller where id = k.u;
      if a.odul > 0 then perform oyun.para_islem(k.u, a.odul, 'odul', format('Tek Mühür · günün kazananı (sayı: %s)', k.sayi), t); end if;
      perform oyun.bildir(k.u, format('Tek Mühür''de günün kazananı sensin! Tuttuğun sayı: %s.', k.sayi) || case when a.odul > 0 then format(' %s ₺ ödül cüzdanına geçti.', oyun.tl(a.odul)) else '' end, t);
      perform oyun.olay('duyuru', format('Tek Mühür''de günün kazananı: %s. Tuttuğu sayı: %s.', v_ad, k.sayi) || case when a.odul > 0 then format(' %s ₺ ödül kazandı.', oyun.tl(a.odul)) else '' end, null, null, t);
    elsif n > 0 then
      perform oyun.olay('duyuru', 'Tek Mühür''de bugün tek kalan sayı çıkmadı, kazanan yok. Yeni tur 00.00''da başlıyor.', null, null, t);
    end if;
    delete from oyun.tmh_muhur where tur_id < d.id - 60; d.durum := 'bitti';
  end if;
  -- Yeni gün: önceki tur bitmişse ve bugünün kapanışı geçmemişse açılır
  if (d.id is null or (d.durum = 'bitti' and d.gun < g)) and t < (g + a.kapanis) at time zone 'Europe/Istanbul' then
    insert into oyun.tmh_tur(gun, baslama, bitis, ilan) values (g, t, (g + a.kapanis) at time zone 'Europe/Istanbul', (g + a.ilan) at time zone 'Europe/Istanbul');
  end if;
end $f$;
create or replace function oyun.tmh_say() returns int language sql stable set search_path = '' as $f$
  select count(*)::int from oyun.tmh_muhur m where m.tur_id = (select id from oyun.tmh_tur order by gun desc limit 1) $f$;
-- evre: acik (tahmin alınıyor) | sayim (kapandı, ilan bekleniyor) | bitti (kazanan açıklandı). sn = bu evrenin kalan süresi, ilan_sn = açıklamaya kalan.
create or replace function oyun.tmh_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('tur', d.id, 'evre', e.v, 'sn', greatest(0, ceil(extract(epoch from case e.v when 'acik' then d.bitis when 'sayim' then d.ilan else (d.gun + 1)::timestamp at time zone 'Europe/Istanbul' end - clock_timestamp())))::int,
    'ilan_sn', greatest(0, ceil(extract(epoch from d.ilan - clock_timestamp())))::int, 'kapanis', to_char(a.kapanis, 'HH24.MI'), 'ilan', to_char(a.ilan, 'HH24.MI'), 'saat', extract(hour from a.ilan)::int, 'odul', a.odul, 'enb', a.en_buyuk, 'kisi', oyun.tmh_say(),
    'benim', (select sayi from oyun.tmh_muhur where tur_id = d.id and user_id = u),
    'son', (select jsonb_build_object('tur', s.id, 'sayi', s.sayi, 'odul', s.odul, 'ben', s.kazanan is not distinct from u, 'ad', case when s.sayi is not null then coalesce(nullif(btrim(p.ad_soyad), ''), p.kad, 'Ayrılan oyuncu') end)
              from oyun.tmh_tur s left join oyun.profiller p on p.id = s.kazanan where s.durum = 'bitti' order by s.gun desc limit 1))
    from oyun.tmh_ayar a left join lateral (select * from oyun.tmh_tur order by gun desc limit 1) d on true
    cross join lateral (select case when d.durum = 'bitti' then 'bitti' when d.bitis > clock_timestamp() then 'acik' else 'sayim' end v) e where a.id $f$;
create or replace function public.tmh_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.tmh_oyuncu(); begin return oyun.tmh_json(p.id); end $f$;
create or replace function public.tmh_bas(p_tur int, p_sayi int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.tmh_oyuncu(); d oyun.tmh_tur; t timestamptz; v_en int := (select en_buyuk from oyun.tmh_ayar where id); benim text[]; r record;
begin
  if p_sayi is null or p_sayi < 1 or p_sayi > v_en then raise exception '1 ile % arasında bir sayı seç.', v_en; end if;
  perform pg_advisory_xact_lock(hashtextextended('tmh', 0)); t := clock_timestamp();
  select * into d from oyun.tmh_tur where durum = 'acik';
  if d.id is null or d.bitis <= t or d.id is distinct from p_tur then raise exception 'Bugünün tahminleri kapandı. Yeni tur 00.00''da başlıyor.'; end if;
  if exists (select 1 from oyun.tmh_muhur where tur_id = d.id and user_id = p.id) then raise exception 'Bugünkü mührünü zaten bastın.'; end if;
  if not exists (select 1 from oyun.hesap_onay h where h.user_id = p.id) then
    select array_agg(c) into benim from oyun.ye_cihazlar(p.id, t) c;
    if benim is not null then
      for r in select distinct y.user_id from oyun.oturumlar y join oyun.tmh_muhur m on m.tur_id = d.id and m.user_id = y.user_id where y.cihaz = any(benim) and y.user_id <> p.id loop
        if exists (select 1 from oyun.ye_cihazlar(r.user_id, t) c where c = any(benim)) then raise exception 'Bu cihazdan bugün başka bir hesapla mühür basıldı. Her cihazdan günde bir mühür basılır.'; end if;
      end loop;
    end if;
  end if;
  insert into oyun.tmh_muhur(tur_id, user_id, sayi, zaman) values (d.id, p.id, p_sayi, t);
  return oyun.tmh_json(p.id);
end $f$;

-- Lobi: Tek Mühür kartında bugün basılan mühür sayısı. Öteki oyunların sayıları ve kuralları aynen korunur.
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('duvar', oyun.dvr_say_izleyen(), 'muhur', oyun.tmh_say()) || coalesce((select jsonb_object_agg(oyun, n) from (select o.oyun, count(*) n from oyun.po_oda o join oyun.po_uye y on y.oda_id = o.id and y.user_id is not null and y.acik where o.durum in ('bekliyor','oyunda') group by o.oyun) q), '{}'::jsonb) $f$;
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$
  select array(select x from unnest(s.oyunlar) x where x not in ('duvar','manset','tercuman','muhur')) || case when oyun.dvr_gorur(u) and oyun.istemci_en_az(u, a.min_surum) then '{duvar}'::text[] else '{}'::text[] end
      || case when oyun.istemci_en_az(u, y.min_surum) then array(select x from unnest('{manset,tercuman}'::text[]) x where x = any(s.oyunlar) or exists (select 1 from oyun.kht_deneme where user_id = u)) else '{}'::text[] end
      || case when oyun.tmh_gorur(u) and oyun.istemci_en_az(u, m.min_surum) then '{muhur}'::text[] else '{}'::text[] end
    from oyun.kht_ayar s, oyun.dvr_ayar a, oyun.po_ayar y, oyun.tmh_ayar m where s.id and a.id and y.id and m.id $f$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('tek_muhur', 'select oyun.tmh_tick()', 1, 0, 148, true) on conflict (adim) do nothing;
  end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'tmh\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'tmh\_%' or p.proname in ('salon_sayilar','salon_oyunlar')) loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
select oyun.tmh_tick();
