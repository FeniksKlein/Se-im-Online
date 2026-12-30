-- Çiçekçi sınaması için ek taklitler (kht + devir_teslim_taklit.sql üstüne, zz_20261230_devir_teslim.sql'den sonra)
alter table oyun.profiller add column if not exists engel_bitis timestamptz;
create table if not exists oyun.uzaktan_modul_ayar(kod text primary key, ad text, acik boolean, aciklama text);
create or replace function oyun.uzaktan_modul_acik(k text) returns boolean language sql stable as $$ select coalesce((select acik from oyun.uzaktan_modul_ayar where kod = k), false) $$;
create table if not exists oyun.tarife(kod text primary key, deger numeric, birim text, kategori text, ad text, aciklama text, sira int);
create or replace function oyun.tf(k text) returns numeric language sql stable as $$ select coalesce((select deger from oyun.tarife where kod = k), 0) $$;
create table if not exists oyun.cuzdan(user_id uuid primary key references oyun.profiller(id) on delete cascade, para numeric not null default 0 check (para >= 0), kidem numeric default 0);
create or replace function oyun.para_islem(u uuid, p_tutar numeric, p_tur text, p_aciklama text, t timestamptz, p_vergi numeric default 0) returns void language plpgsql as $$ begin
  update oyun.cuzdan set para = para + round(p_tutar) where user_id = u and para + round(p_tutar) >= 0; if not found then raise exception 'Cüzdanında yeterli para yok (% ₺ gerekli).', oyun.tl(abs(p_tutar)); end if; insert into oyun.para_t values(u,p_tutar,p_tur,p_aciklama); end $$;
create or replace function oyun.statu_ad(i int) returns text language sql immutable as $$ select (array['Yeni Gelen','Vatandaş','Saygın Vatandaş'])[i+1] $$;
create or replace function oyun.statu_esik(i int) returns int language sql immutable as $$ select (array[0,10,30])[i+1] $$;
create or replace function oyun.statum(u uuid) returns int language sql stable as $$ select case when k>=30 then 2 when k>=10 then 1 else 0 end from (select coalesce((select kidem from oyun.cuzdan where user_id=u),0) k) q $$;
create or replace function oyun.statu_kontrol(u uuid, p_kod text, p_is text) returns void language plpgsql stable as $$ begin if oyun.statum(u) < oyun.tf(p_kod) then raise exception '% için en az "%" statüsü gerekiyor', p_is, oyun.statu_ad(oyun.tf(p_kod)::int); end if; end $$;
create or replace function oyun.gr_kisi(u uuid) returns jsonb language sql stable as $$ select jsonb_build_object('kad',p.kad,'ad',coalesce(nullif(btrim(p.ad_soyad),''),p.kad),'unvan',case when exists(select 1 from oyun.makamlar m where m.user_id=u and m.bit is null) then 'İzmir Belediye Başkanı' else 'Vatandaş' end,'parti',null) from oyun.profiller p where p.id=u $$;
create table if not exists oyun.oyuncu_aktif_gun(user_id uuid, gun date, primary key(user_id,gun));
create table if not exists oyun.genel_onbellek(anahtar text primary key, veri jsonb, bitis timestamptz);
create or replace function oyun.onbellek_yaz(a text, v jsonb, s interval) returns void language sql as $$ insert into oyun.genel_onbellek values(a,v,clock_timestamp()+s) on conflict(anahtar) do update set veri=excluded.veri,bitis=excluded.bitis $$;
create table if not exists oyun.hazine_t(kalem text, tutar numeric, a text); create or replace function oyun.hazine_kaydet(k text, t numeric, a text default null) returns numeric language sql as $$ insert into oyun.hazine_t values(k,t,a) returning tutar $$;
create or replace function oyun.pazar_tl_milyar() returns numeric language sql stable as 'select 1000000::numeric';
create table if not exists oyun.krk_oda(user_id uuid primary key references oyun.profiller(id) on delete cascade, yerlesim jsonb, foto_kapali boolean default false);
create table if not exists oyun.hayir_tur(kod text primary key, ad text); insert into oyun.hayir_tur values('okul','Okul') on conflict do nothing;
create table if not exists oyun.hayir_kampanya(id bigint primary key, il_id smallint, tur text, hedef numeric, toplanan numeric default 0, durum text, bitis timestamptz); insert into oyun.hayir_kampanya values(5,35,'okul',500000,120000,'acik','2030-01-01') on conflict do nothing;
create or replace function public.hayir_katki(p_kampanya bigint, p_tutar numeric) returns jsonb language plpgsql security definer as $$ declare p oyun.profiller := oyun.profilim(); begin if not exists(select 1 from oyun.hayir_kampanya where id=p_kampanya and durum='acik') then raise exception 'Bu kampanya kapandı.'; end if; perform oyun.para_islem(p.id,-p_tutar,'hayir','x',now()); update oyun.hayir_kampanya set toplanan=toplanan+p_tutar where id=p_kampanya; return '{}'; end $$;
insert into oyun.cuzdan(user_id,para,kidem) select id,200000,50 from oyun.profiller on conflict do nothing;
