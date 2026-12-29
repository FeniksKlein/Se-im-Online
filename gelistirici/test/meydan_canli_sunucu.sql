-- Yaşayan Meydan sunucu sınaması: boş bir yerel veritabanında (taklit tablolarla) çalışır. psql -v ON_ERROR_STOP=1 -f …
create schema oyun; create schema auth; do $$ begin create role anon; exception when duplicate_object then null; end $$; do $$ begin create role authenticated; exception when duplicate_object then null; end $$; do $$ begin create role service_role; exception when duplicate_object then null; end $$;
create function auth.uid() returns uuid language sql as $$ select nullif(current_setting('t.u', true), '')::uuid $$; create function oyun.simdi() returns timestamptz language sql stable as $$ select now() $$;
create table oyun.uzaktan_modul_ayar(kod text primary key, ad text, acik boolean, aciklama text, guncelleme timestamptz default now());
create table oyun.iller(id smallint primary key, ad text); insert into oyun.iller values (6,'Ankara'),(35,'İzmir'),(65,'Van');
create table oyun.partiler(id bigint primary key, kisa text, renk text); insert into oyun.partiler values (1,'JÖN','#1d4ed8');
create table oyun.mitingler(id bigint primary key, il_id smallint, parti_id bigint, baslik text, bas timestamptz, bit timestamptz); create table oyun.miting_katilim(miting_id bigint, user_id uuid);
create table oyun.sokak_eylem(id bigint primary key, il_id smallint, durum text, gerekce text, bitis timestamptz); create table oyun.sokak_eylem_destek(eylem_id bigint, destekci_tur text, destek_turu text, taraf text);
\ir ../sql/zz_20261229_meydan_canli.sql
\ir ../sql/zz_20261229_meydan_canli.sql
insert into oyun.mitingler values (1,6,1,'gizli kalmalı',now()-interval '10 min',now()+interval '1 hour'),(2,35,null,'x',now()-interval '1 min',now()+interval '1 hour'),(3,65,1,'bitti',now()-interval '2 hour',now()-interval '1 min'),(4,65,1,'gelecek',now()+interval '1 min',now()+interval '1 hour');
insert into oyun.miting_katilim select 2, gen_random_uuid() from generate_series(1,3);
insert into oyun.sokak_eylem values (1,65,'aktif','gizli kalmalı',now()+interval '1 day'),(2,6,'aktif','süresi dolmuş',now()-interval '1 min'),(3,6,'bitti','x',now()+interval '1 day');
insert into oyun.sokak_eylem_destek values (1,'oyuncu','katilim','muhalefet'),(1,'oyuncu','katilim','muhalefet'),(1,'oyuncu','katilim','hukumet'),(1,'parti','katilim','muhalefet');
do $$ declare v jsonb; begin
  begin perform public.meydan_canli(); raise exception 'OTURUMSUZ ÇALIŞTI'; exception when others then if sqlerrm <> 'Oturum gerekli' then raise; end if; end;
  perform set_config('t.u', gen_random_uuid()::text, false); v := public.meydan_canli();
  assert jsonb_array_length(v->'miting') = 2 and v#>>'{miting,0,il}' = 'İzmir' and (v#>>'{miting,0,n}')::int = 3 and v#>>'{miting,1,kisa}' = 'JÖN', v::text;
  assert jsonb_array_length(v->'eylem') = 1 and v#>>'{eylem,0,il}' = 'Van' and (v#>>'{eylem,0,n}')::int = 2, v::text;
  assert v::text not like '%gizli%', 'oyuncu yazısı sızdı';
  assert not has_function_privilege('anon', 'public.meydan_canli()', 'execute') and has_function_privilege('authenticated', 'public.meydan_canli()', 'execute');
  raise notice 'TAMAM %', v;
end $$;
