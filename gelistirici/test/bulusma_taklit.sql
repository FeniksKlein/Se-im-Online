-- Buluşma fotoğrafı sınaması için ek taklitler (kht + gerçek karakter_magaza + hatira_taklit + hatira_foto + devir_teslim üstüne)
alter table oyun.krk drop constraint if exists krk_yuz_fkey; alter table oyun.krk drop constraint if exists krk_ten_check; -- yüz kataloğu bu sınamada yok
create table if not exists oyun.gorusme (id bigserial primary key, tur text, durum text default 'kabul', sonuc text, acan uuid, acan_unvan text default 'Vatandaş', acan_kurum text, muhatap uuid, muhatap_unvan text, ziyaret_tur text, il_id smallint, konu text default 'Konu', bas timestamptz, bit timestamptz, gizli boolean default false);
create table if not exists oyun.gorusme_katilimci (gorusme_id bigint references oyun.gorusme(id) on delete cascade, user_id uuid, taraf text, bas boolean default false, girdi timestamptz, ilk_mesaj timestamptz, mesaj int default 0, primary key (gorusme_id, user_id));
create or replace function oyun.gr_ziyaret_ad(p_tur text) returns text language sql immutable as $$ select case p_tur when 'esnaf' then 'Esnaf Ziyareti' when 'halk' then 'Halk Buluşması' when 'stk' then 'STK Ziyareti' when 'teskilat' then 'Teşkilat Ziyareti' else 'Ziyaret' end $$;
create or replace function oyun.gr_kisi(u uuid) returns jsonb language sql stable as $$ select jsonb_build_object('kad', p.kad, 'ad', p.ad_soyad, 'unvan', oyun.unvan(p.id), 'parti', null) from oyun.profiller p where p.id = u $$;
create or replace function oyun.gr_metin(p_metin text, p_en int, p_ad text, p_asgari int default 0) returns text language sql as $$ select nullif(btrim(p_metin), '') $$;
create or replace function oyun.kufurlu(m text) returns boolean language sql immutable as 'select false';
alter table oyun.akis add column if not exists gizli boolean not null default false;
insert into oyun.krk_ayar(id) values (true) on conflict do nothing; update oyun.krk_ayar set acik = true;
