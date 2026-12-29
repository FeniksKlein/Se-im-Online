-- Meclis Salonu sunucu sınaması: boş bir yerel veritabanında (taklit tablolarla) çalışır. psql -v ON_ERROR_STOP=1 -f …
create schema oyun; create schema auth; do $$ begin create role anon; exception when duplicate_object then null; end $$; do $$ begin create role authenticated; exception when duplicate_object then null; end $$; do $$ begin create role service_role; exception when duplicate_object then null; end $$;
create function auth.uid() returns uuid language sql as $$ select nullif(current_setting('t.u', true), '')::uuid $$; create function oyun.simdi() returns timestamptz language sql stable as $$ select now() $$;
create function oyun.gercekci_siyaset() returns boolean language sql as $$ select true $$; create function oyun.tbmm_tamsayi() returns int language sql as $$ select 600 $$;
create table oyun.uzaktan_modul_ayar(kod text primary key, ad text, acik boolean, aciklama text, guncelleme timestamptz default now());
create table oyun.genel_onbellek(anahtar text primary key, veri jsonb, bitis timestamptz);
create function oyun.onbellek_oku(p_anahtar text) returns jsonb language sql stable as $$ select g.veri from oyun.genel_onbellek g where g.anahtar = p_anahtar and g.bitis > clock_timestamp() $$;
create function oyun.onbellek_yaz(p_anahtar text, p_veri jsonb, p_sure interval) returns void language sql as $$ insert into oyun.genel_onbellek values (p_anahtar, p_veri, clock_timestamp() + p_sure) on conflict (anahtar) do update set veri = excluded.veri, bitis = excluded.bitis $$;
create table oyun.kanunlar(id bigint primary key, no int, tur text, baslik text, durum text, teklif_at timestamptz default now(), oy_bas timestamptz, oy_bit timestamptz, israr_bit timestamptz, anayasa_tur smallint);
create table oyun.kanun_oylari(kanun_id bigint, asama text, vekil uuid, parti_id bigint, oy text, zaman timestamptz default now(), primary key (kanun_id, asama, vekil));
create table oyun.makamlar(id bigserial primary key, user_id uuid, tur text, il_id int, bit timestamptz);
\ir ../sql/zz_20261229_meclis_salonu.sql
\ir ../sql/zz_20261229_meclis_salonu.sql
create function pg_temp.u(i int) returns uuid language sql as $$ select ('00000000-0000-0000-0000-' || lpad(i::text, 12, '0'))::uuid $$;
insert into oyun.makamlar(id, user_id, tur) select 1000 + i, pg_temp.u(i), 'mv' from generate_series(1, 20) i; update oyun.makamlar set bit = now() where id = 1020;   -- 20 numara artık vekil değil
insert into oyun.makamlar(id, user_id, tur) values (5000, pg_temp.u(19), 'tbmm');
insert into oyun.kanunlar(id, tur, baslik, durum, oy_bit, israr_bit, anayasa_tur) values
 (1, 'serbest', 'süren', 'oylamada', now() + interval '2 hour', null, null), (2, 'anayasa', 'gizli', 'oylamada', now() + interval '1 hour', null, 1), (3, 'serbest', 'biten', 'yururlukte', now() - interval '1 hour', null, null),
 (4, 'serbest', 'eski', 'ret', now() - interval '3 day', null, null), (5, 'serbest', 'görüşmede', 'gorusmede', now() + interval '1 day', null, null), (6, 'serbest', 'ısrar', 'israr', now() - interval '1 day', now() + interval '3 hour', null),
 (7, 'serbest', 'ısrarda düştü', 'ret', now() - interval '2 hour', null, null), (8, 'serbest', 'oysuz', 'ret', now() - interval '2 hour', null, null), (9, 'anayasa', 'biten gizli', 'ret', now() - interval '2 hour', null, 0);
insert into oyun.kanun_oylari select 1, 'ilk', pg_temp.u(i), 1, case when i <= 6 then 'kabul' when i <= 9 then 'ret' else 'cekimser' end, now() + i * interval '1 second' from generate_series(1, 11) i;
insert into oyun.kanun_oylari values (1, 'ilk', pg_temp.u(20), 1, 'ret', now() + interval '1 minute');
insert into oyun.kanun_oylari select 2, 'ilk', pg_temp.u(i), 1, 'ret' from generate_series(1, 3) i; insert into oyun.kanun_oylari select 2, 'ikinci', pg_temp.u(i), 1, 'kabul' from generate_series(1, 5) i;
insert into oyun.kanun_oylari select 3, 'ilk', pg_temp.u(i), 1, 'kabul' from generate_series(1, 4) i; insert into oyun.kanun_oylari select 9, 'ilk', pg_temp.u(i), 1, 'kabul' from generate_series(1, 4) i;
insert into oyun.kanun_oylari select 6, 'ilk', pg_temp.u(i), 1, 'kabul' from generate_series(1, 9) i; insert into oyun.kanun_oylari select 6, 'israr', pg_temp.u(i), 1, 'ret' from generate_series(1, 2) i;
insert into oyun.kanun_oylari select 7, 'ilk', pg_temp.u(i), 1, 'kabul' from generate_series(1, 9) i; insert into oyun.kanun_oylari select 7, 'israr', pg_temp.u(i), 1, 'ret' from generate_series(1, 5) i;
do $$ declare v jsonb; w jsonb; x jsonb; begin
  begin perform public.meclis_salonu(); raise exception 'OTURUMSUZ ÇALIŞTI'; exception when others then if sqlerrm <> 'Oturum gerekli' then raise; end if; end;
  perform set_config('t.u', pg_temp.u(2)::text, false); v := public.meclis_salonu(1);
  assert (select string_agg(q->>'id', ',') from jsonb_array_elements(v->'liste') q) = '6,2,1,3,7', v::text;   -- görüşmede, eski, oysuz ve biten gizli yok
  assert (v->>'secili')::int = 1 and v->>'imza' = '1.oylamada.6.4.2', v::text;
  assert v->>'oy' = '1001k,1002k,1003k,1004k,1005k,1006k,1007r,1008r,1009r,1010c,1011c', v->>'oy';   -- veriliş sırası; görevi biten vekil haritada yok, sayıda var
  select q into x from jsonb_array_elements(v->'liste') q where q->>'id' = '1'; assert (x->>'yeter')::int = 7, x::text;
  assert v#>>'{ben,mk}' = '1002' and v#>>'{ben,oylar,1}' = 'k' and v#>>'{ben,oylar,2}' = 'k' and v#>>'{ben,oylar,6}' = 'r' and v#>>'{ben,baskan}' = 'false', v->>'ben';
  w := public.meclis_salonu(1, v->>'imza'); assert w->>'oy' is null and w->>'imza' = v->>'imza', 'değişmeyince harita gitmemeli';
  -- GİZLİ oylama: harita yok, sayı var, eşik beşte üç, 2. tur sayılır
  w := public.meclis_salonu(2); assert (w->>'secili')::int = 2 and w->>'oy' is null and w->>'imza' = '2.oylamada.5.0.0', w::text;
  assert not exists (select 1 from oyun.genel_onbellek where anahtar = 'meclis_salonu_oy_2'), 'gizli oy önbelleğe yazıldı';
  select q into x from jsonb_array_elements(w->'liste') q where q->>'id' = '2'; assert (x->>'yeter')::int = 360 and (x->>'gizli')::boolean, x::text;
  w := public.meclis_salonu(6); assert w->>'oy' in ('1001r,1002r') and w->>'imza' = '6.israr.0.2.0', w::text;
  w := public.meclis_salonu(7); assert w->>'imza' = '7.ret.0.5.0', w::text;   -- ısrarda reddedilen, ısrar oylarıyla görünür
  w := public.meclis_salonu(999); assert (w->>'secili')::int = 6, w::text;
  -- oy değişince 5 saniyelik liste dolunca yeni harita
  update oyun.kanun_oylari set oy = 'ret' where kanun_id = 1 and vekil = pg_temp.u(2) and asama = 'ilk'; delete from oyun.genel_onbellek where anahtar = 'meclis_salonu_liste';
  w := public.meclis_salonu(1, v->>'imza'); assert w->>'oy' like '%1002r%' and w#>>'{ben,oylar,1}' = 'r', w::text;
  perform set_config('t.u', pg_temp.u(19)::text, false); w := public.meclis_salonu(); assert w#>>'{ben,baskan}' = 'true', w->>'ben';
  perform set_config('t.u', pg_temp.u(500)::text, false); w := public.meclis_salonu(); assert w#>>'{ben,mk}' is null and w#>'{ben,oylar}' = '{}'::jsonb, w->>'ben';
  delete from oyun.kanun_oylari; delete from oyun.kanunlar; delete from oyun.genel_onbellek; w := public.meclis_salonu(1); assert w->'liste' = '[]'::jsonb and w->>'secili' is null, w::text;
  assert not has_function_privilege('anon', 'public.meclis_salonu(bigint,text)', 'execute') and has_function_privilege('authenticated', 'public.meclis_salonu(bigint,text)', 'execute') and not has_function_privilege('authenticated', 'oyun.meclis_salonu_liste()', 'execute');
  raise notice 'TAMAM';
end $$;
