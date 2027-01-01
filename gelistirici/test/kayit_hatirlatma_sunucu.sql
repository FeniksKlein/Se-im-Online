-- Yerel boş veritabanında taklit tablolarla: yarım kayıt hatırlatması ve cihaz_kaydet (01.01.2027)
\set ON_ERROR_STOP on
set client_min_messages = warning;
create role anon; create role authenticated;
create schema oyun; create schema oyun_yonetim; create schema auth;
create table oyun.saat(t timestamptz); insert into oyun.saat values ('2027-01-02 13:00+03');
create function oyun.simdi() returns timestamptz language sql stable as 'select t from oyun.saat';
create function auth.uid() returns uuid language sql stable as $$select current_setting('t.u')::uuid$$;
create function oyun.push_acik() returns boolean language sql as 'select true';
create table oyun.yeni_oyuncu_ayar(id boolean primary key, aktif boolean); insert into oyun.yeni_oyuncu_ayar values (true, true);
create table oyun.profiller(id uuid primary key);
create function oyun.profilim() returns oyun.profiller language plpgsql as $$declare p oyun.profiller; begin select * into p from oyun.profiller where id = auth.uid(); if p.id is null then raise exception 'Profil yok.'; end if; return p; end$$;
create table oyun.cihazlar(token text primary key, user_id uuid, platform text, guncelleme timestamptz);
create table oyun.akilli_bildirim(user_id uuid, anahtar text, zaman timestamptz, primary key(user_id, anahtar));
create table oyun.push_kuyruk(id bigserial primary key, user_id uuid, tur text, anahtar text, baslik text, govde text, veri jsonb);
create table oyun.zamanlayici_adim(adim text primary key, komut text, periyot_dk int, ofset_dk int, sira int, aktif boolean);
create table oyun_yonetim.kayit_basvurulari(user_id uuid primary key, durum text, olusturma timestamptz, basvuru_at timestamptz);
\i :yama
\i :yama
create function pg_temp.u(n int) returns uuid language sql immutable as $$select ('00000000-0000-0000-0000-' || lpad(n::text, 12, '0'))::uuid$$;
-- 1 yarım+cihaz · 2 yarım, cihazsız · 3 formu göndermiş · 4 bugün açmış · 5 önceki gün · 6 profili var · 7 reddedilmiş · 8 dün 23.30
insert into oyun_yonetim.kayit_basvurulari values
 (pg_temp.u(1),'beklemede','2027-01-01 15:00+03',null),(pg_temp.u(2),'beklemede','2027-01-01 15:00+03',null),
 (pg_temp.u(3),'beklemede','2027-01-01 15:00+03','2027-01-01 15:02+03'),(pg_temp.u(4),'beklemede','2027-01-02 00:10+03',null),
 (pg_temp.u(5),'beklemede','2026-12-31 20:00+03',null),(pg_temp.u(6),'beklemede','2027-01-01 15:00+03',null),
 (pg_temp.u(7),'reddedildi','2027-01-01 15:00+03',null),(pg_temp.u(8),'beklemede','2027-01-01 23:30+03',null);
insert into oyun.profiller values (pg_temp.u(6)), (pg_temp.u(9));
do $$ declare i int; begin
  foreach i in array array[1,3,4,5,8,9] loop perform set_config('t.u', pg_temp.u(i)::text, false); perform public.cihaz_kaydet(repeat('k', 30) || i, 'ios'); end loop;
  perform set_config('t.u', pg_temp.u(7)::text, false);
  begin perform public.cihaz_kaydet(repeat('k', 30) || 7, 'ios'); raise exception 'reddedilen kaydedildi'; exception when others then if sqlerrm <> 'Profil yok.' then raise; end if; end;
  insert into oyun.cihazlar values ('x6', pg_temp.u(6), 'ios', now()), ('x7', pg_temp.u(7), 'ios', now());
  update oyun.saat set t = '2027-01-02 11:59+03'; if oyun.kayit_yarim_hatirlat_tick() <> 0 then raise exception 'erken gitti'; end if;
  update oyun.saat set t = '2027-01-02 13:00+03'; if oyun.kayit_yarim_hatirlat_tick() <> 2 then raise exception 'beklenen 2, kuyruk %', (select count(*) from oyun.push_kuyruk); end if;
  if (select array_agg(user_id order by user_id) from oyun.push_kuyruk) <> array[pg_temp.u(1), pg_temp.u(8)] then raise exception 'yanlış kişi'; end if;
  if oyun.kayit_yarim_hatirlat_tick() <> 0 then raise exception 'ikinci kez gitti'; end if;
  update oyun.saat set t = '2027-01-02 21:00+03'; insert into oyun.cihazlar values ('x2', pg_temp.u(2), 'ios', now());
  if oyun.kayit_yarim_hatirlat_tick() <> 0 then raise exception 'geç gitti'; end if;
  update oyun.saat set t = '2027-01-02 20:00+03'; update oyun.yeni_oyuncu_ayar set yarim_hatirlat = false; if oyun.kayit_yarim_hatirlat_tick() <> 0 then raise exception 'kapalıyken gitti'; end if;
end $$;
select 'kayit_hatirlatma_sunucu: TAMAM' sonuc;
