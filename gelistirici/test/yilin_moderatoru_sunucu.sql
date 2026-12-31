-- Yılın Moderatörü sunucu sınaması (yerel, taklit tablolarla). Çalıştır: createdb ymd && psql -d ymd -v ON_ERROR_STOP=1 -f bu_dosya (depo kökünden). CANLIDA ÇALIŞTIRMA.
\set QUIET 1
do $$ begin if current_database() <> 'ymd' then raise exception 'yalnız yerel ymd veritabanında'; end if; end $$;
do $$ declare r text; begin foreach r in array array['anon','authenticated','service_role'] loop if not exists (select 1 from pg_roles where rolname = r) then execute 'create role ' || r; end if; end loop; end $$;
create schema oyun; create schema auth;
create table oyun.saat(t timestamptz); insert into oyun.saat values ('2026-12-31 22:30+03');
create function oyun.simdi() returns timestamptz language sql stable as 'select t from oyun.saat';
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('sinama.ben', true), '')::uuid $$;
create table oyun.profiller(id uuid primary key, kad text, olusturma timestamptz, yasakli boolean default false, yonetici boolean default false, son_gorulme timestamptz);
create function oyun.profilim() returns oyun.profiller language sql stable as 'select * from oyun.profiller where id = auth.uid()';
create table oyun.moderatorler(user_id uuid, kod_no int, ana_gorev text, rutbe text);
create table oyun.oturumlar(id bigint generated always as identity, user_id uuid, cihaz text, iz text, ip text, ilk timestamptz, son timestamptz, sayi int);
create table oyun.hesap_onay(user_id uuid); create table oyun.destek_talep(id bigint, user_id uuid); create table oyun.destek_mesaj(id bigint generated always as identity, talep_id bigint, yazan uuid, gorevli boolean);
create table oyun.bildirimler(user_id uuid, zaman timestamptz, metin text); create table oyun.olaylar(tur text, metin text, zaman timestamptz); create table oyun.kalkan2_okuma(ad text primary key, kaynak text);
create table oyun.zamanlayici_adim(adim text primary key, komut text, periyot_dk int, ofset_dk int, sira int, aktif boolean);
create function oyun.bildir(u uuid, m text, z timestamptz) returns void language sql as 'insert into oyun.bildirimler values (u, z, m)';
create function oyun.olay(tr text, m text, i smallint, p bigint, z timestamptz) returns void language sql as 'insert into oyun.olaylar values (tr, m, z)';
create function oyun.ye_aktife_bildir(m text, z timestamptz) returns void language sql as $$ insert into oyun.bildirimler select id, z, m from oyun.profiller where not yasakli and son_gorulme > z - interval '7 days' $$;
create function oyun.ye_cihazlar(u uuid, t timestamptz) returns setof text language sql stable as $$ select x.cihaz from oyun.oturumlar x where x.user_id = u and coalesce(x.cihaz, '') <> '' and x.cihaz is distinct from x.iz group by x.cihaz
  having sum(case when x.son >= t - interval '14 days' then x.sayi else 0 end) >= 2 or x.cihaz = (select o.cihaz from oyun.oturumlar o where o.user_id = u and coalesce(o.cihaz, '') <> '' and o.cihaz is distinct from o.iz order by o.son desc limit 1) $$;
create function u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid $$;
insert into oyun.profiller select u(g), 'gizliad' || g, '2026-12-01', false, false, '2026-12-31' from generate_series(1, 60) g;
insert into oyun.moderatorler select u(g), g, (array['icerik','oyuncu','finans'])[1 + g % 3], 'moderator' from generate_series(1, 13) g;
insert into oyun.oturumlar(user_id, cihaz, iz, son, sayi) select u(g), 'c' || g, 'i', '2026-12-31', 9 from generate_series(1, 60) g;
insert into oyun.oturumlar(user_id, cihaz, iz, son, sayi) values (u(59), 'c20', 'i', '2026-12-31', 9);
update oyun.profiller set olusturma = '2026-12-31 20:00+03' where id = u(58);
insert into oyun.destek_talep values (1, u(20)), (2, u(20)), (3, u(21)); insert into oyun.destek_mesaj(talep_id, yazan, gorevli) values (1, u(7), true), (1, u(7), true), (2, u(7), true), (2, u(20), false), (3, u(4), true);
\i gelistirici/sql/zz_20261231_yilin_moderatoru.sql
\i gelistirici/sql/zz_20261231_yilin_moderatoru.sql
create function oyla(n int, k text) returns text language plpgsql as $$ begin perform set_config('sinama.ben', u(n)::text, true); return public.yilin_moderatoru_oyla(k) ->> 'oyum'; exception when raise_exception then return sqlerrm; end $$;
create function gor(n int) returns jsonb language plpgsql as $$ begin perform set_config('sinama.ben', u(n)::text, true); return public.yilin_moderatoru_durum(); end $$;
do $$ declare d jsonb; i int; begin
  assert gor(20) ->> 'var' = 'false', 'baslamadan gorundu';
  perform oyun.yms_baslat('2026-12-31 23:45+03'); perform oyun.yms_tick(); perform oyun.yms_tick();
  assert (select count(*) from oyun.bildirimler) = 60, 'acilis bildirimi bir kez degil';
  d := gor(20); assert jsonb_array_length(d -> 'adaylar') = 13; assert d -> 'adaylar' -> 0 ->> 'kod' = 'G-01'; assert d -> 'adaylar' -> 12 ->> 'kod' = 'G-13';
  assert (select string_agg(k, ',' order by k) from jsonb_object_keys(d -> 'adaylar' -> 0) k) = 'kazandi,kod,oy', 'adayda fazladan alan';
  assert d::text !~ 'gizliad|0000-|rutbe', 'kimlik sizdi';
  assert oyla(20, 'G-07') = 'G-07'; assert oyla(20, 'G-08') = 'Oyunu zaten kullandın.'; assert oyla(59, 'G-07') like 'Bu cihazdan%'; assert oyla(58, 'G-07') like '%24 saatlik%';
  assert oyla(7, 'G-07') = 'Kendine oy veremezsin.'; assert oyla(7, 'G-04') = 'G-04'; assert oyla(21, 'G-14') = 'Aday bulunamadı.';
  for i in 22..25 loop assert oyla(i, 'G-07') = 'G-07'; end loop; for i in 26..30 loop assert oyla(i, 'G-04') = 'G-04'; end loop; assert oyla(31, 'G-09') = 'G-09';
  update oyun.profiller set yasakli = true where id = u(30);
  d := gor(40); assert d -> 'adaylar' -> 6 ->> 'oy' = '5' and d -> 'adaylar' -> 3 ->> 'oy' = '5' and d ->> 'oyum' is null, 'canli sayi'; -- yasakli oy canlida da sayilmaz
  assert oyla(41, 'G-04') = 'G-04'; assert gor(40) -> 'adaylar' -> 3 ->> 'oy' = '6';
  update oyun.saat set t = '2026-12-31 23:44:59+03'; perform oyun.yms_tick(); assert not (select sonuc from oyun.yms_oylama), 'erken sonuc';
  update oyun.saat set t = '2026-12-31 23:45+03'; assert oyla(32, 'G-04') = 'Oylama kapandı.'; perform oyun.yms_tick(); perform oyun.yms_tick();
  assert (select string_agg(kod_no::text, ',') from oyun.yms_aday where kazandi) = '4'; assert (select count(*) from oyun.olaylar) = 1; assert (select count(*) from oyun.bildirimler where metin like '%Tebrikler%' and user_id = u(4)) = 1;
  d := gor(23); assert d -> 'adaylar' -> 0 ->> 'kod' = 'G-04' and d ->> 'sonuc' = 'true'; assert d::text !~ 'gizliad|0000-';
  -- eşitlik: ödül paylaşılır
  update oyun.yms_oylama set sonuc = false; insert into oyun.yms_oy values ((select id from oyun.yms_oylama), u(42), 7, now()); perform oyun.yms_tick();
  assert (select string_agg(kod_no::text, ',' order by kod_no) from oyun.yms_aday where kazandi) = '4,7' and exists (select 1 from oyun.olaylar where metin like '%G-04 ve G-07%'), 'esitlik';
  update oyun.saat set t = '2027-01-02 23:46+03'; assert gor(23) ->> 'var' = 'false';
  assert not has_function_privilege('anon', 'public.yilin_moderatoru_durum()', 'execute') and has_function_privilege('authenticated', 'public.yilin_moderatoru_oyla(text)', 'execute') and not has_function_privilege('authenticated', 'oyun.yms_baslat(timestamptz)', 'execute') and not has_table_privilege('authenticated', 'oyun.yms_aday', 'select');
end $$;
select metin from oyun.olaylar union all select distinct metin from oyun.bildirimler;
\echo TAMAM
