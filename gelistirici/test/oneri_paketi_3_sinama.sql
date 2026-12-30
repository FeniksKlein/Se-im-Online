-- Öneri paketi 3 (görünüm) sınaması. Canlının yapı kopyasında çalışır; sonunda ROLLBACK. psql -d <kopya> -f bu_dosya
\set ON_ERROR_STOP 1
\set QUIET 1
begin;
create temp table sonuc(sira serial, ad text, ok boolean, ek text);
create or replace function pg_temp.d(p_ad text, p_ok boolean, p_ek text default '') returns void language plpgsql as $$ begin insert into sonuc(ad, ok, ek) values (p_ad, coalesce(p_ok, false), p_ek); end $$;
create or replace function pg_temp.u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create or replace function pg_temp.ben(n int) returns void language sql as $$ select set_config('t.u', pg_temp.u(n)::text, true) $$;
create or replace function pg_temp.hata(q text) returns text language plpgsql as $$ begin execute q; return 'HATA YOK'; exception when others then return sqlerrm; end $$;
set local session_replication_role = replica;
insert into auth.users(id) select pg_temp.u(n) from generate_series(1, 12) n on conflict do nothing;
insert into oyun.profiller(id, kad, il_id, ad_soyad, son_gorulme) select pg_temp.u(n), 'deneme' || n, 6, 'Deneme ' || chr(64 + n), oyun.simdi() from generate_series(1, 12) n;
insert into oyun.partiler(id, ad, kisa, gb, renk, amblem) overriding system value values (901, 'Bir Parti', 'BİR', pg_temp.u(1), '#167884', 'yildiz');
update oyun.profiller set parti_id = 901 where kad in ('deneme1','deneme2');
insert into oyun.cuzdan(user_id, para, son_toplama) select pg_temp.u(n), 500000, oyun.simdi() from generate_series(1, 12) n on conflict (user_id) do update set para = 500000;
insert into oyun.dernekler(id, ad, baskan, kurucu, kurulus) overriding system value values (801, 'Çevre Gönüllüleri', pg_temp.u(5), pg_temp.u(5), oyun.simdi() - interval '20 days');
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, kurulus, aktif) overriding system value values (701, 'Ortak Market', 'market', pg_temp.u(1), 1500000, 900000, oyun.simdi(), true);
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (701, pg_temp.u(1), 100);
insert into oyun.moderatorler(user_id, zaman) values (pg_temp.u(9), oyun.simdi()) on conflict do nothing;
set local session_replication_role = origin;
update oyun.krk_ayar set acik = true;
do $t$ declare j jsonb; h text; v bigint; k text; n int;
begin
  perform pg_temp.ben(1); perform public.krk_olustur((select kod from oyun.krk_yuz where aktif and cins = 'e' order by sira limit 1), 2, 'kisa', 1, '', -1);
  j := public.krk_satin_al('[["esk",0],["e25",3]]', array['bayrak_parti','sol_logo','sol_tugra'], 24500 + 89000 + 48000);
  perform pg_temp.d('68 kasket, haki palto, tuğra birlikte alınır', (j ->> 'para')::numeric = 500000 - 161500, j ->> 'para');
  k := public.krk_giy('{"ust":["e25",3],"alt":["ea1",0],"ayak":["es1",0],"sapka":["esk",0]}') ->> 'kod';
  perform pg_temp.d('68 kod şapkayı taşır, göz boş yer tutar', k like '%~e25.3~ea1.0~es1.0~~~~~~~esk.0', k);
  perform pg_temp.d('68 afişte kabul edilir', k ~ '^K1~[ek][0-9]{2}~([0-9]|1[01])~[a-z]{0,12}~1?[0-9]~[a-z]{0,12}(~([a-z0-9]{1,10}[.][0-9])?){8}(~[0-7]?(~[a-z0-9]{1,10}[.][0-9])?)?$' and position('(~[0-7]?(~[a-z0-9]{1,10}[.][0-9])?)?' in pg_get_functiondef('oyun.afis_dogrula(jsonb)'::regprocedure)) > 0);
  k := public.krk_giy('{"ust":["e7",0],"alt":["ea1",0],"ayak":["es1",0]}') ->> 'kod';
  perform pg_temp.d('68 şapkasız kod eskisi gibi', k like '%~e7.0~ea1.0~es1.0~~~~~', k);
  j := public.krk_oda((public.krk_durum() -> 'oda') || '{"parti":"bayrak_parti","sol":"sol_logo","poz":"p3"}');
  perform pg_temp.d('66+67 oda kaydedilir, parti bilgisi saklanmaz', j ->> 'parti' = 'bayrak_parti' and j ->> 'poz' = 'p3' and not j ? '_parti', j::text);
  perform pg_temp.ben(2); j := public.krk_makam('deneme1') -> 'oda';
  perform pg_temp.d('66 gezen partinin rengini görür', j #>> '{_parti,renk}' = '#167884', j::text);
  perform pg_temp.ben(1); update oyun.profiller set parti_id = null where id = pg_temp.u(1);
  perform pg_temp.d('66 partisizde parti bilgisi boş', coalesce(public.krk_makam('deneme1') #>> '{oda,_parti}', '') = '');
  perform pg_temp.d('67 geçersiz duruş atılır', not public.krk_oda((public.krk_durum() -> 'oda') || '{"poz":"p9"}') ? 'poz');
  perform pg_temp.d('66 olmayan eşya konmaz', pg_temp.hata($q$select public.krk_oda((public.krk_durum() -> 'oda') || '{"orta":"orta_cini"}')$q$) like 'Bu eşya sende yok%');
  -- 28
  perform pg_temp.ben(6); perform pg_temp.d('28 başkan olmayan yükleyemez', pg_temp.hata('select public.kurum_logo_hazirla(''dernek'', 801)') like 'Logoyu dernek başkanı%');
  perform pg_temp.ben(5); j := public.kurum_logo_hazirla('dernek', 801); v := (j ->> 'id')::bigint;
  perform pg_temp.d('28 dosya yalnız o kişiye açılır', public.parti_logo_dosya_yuklenebilir(j ->> 'yol'), j ->> 'yol');
  perform pg_temp.d('28 dosya gelmeden gönderilmez', pg_temp.hata('select public.kurum_logo_gonder(' || v || ')') like 'Logo sunucuya ulaşmadı%');
  insert into storage.objects(bucket_id, name, metadata) values ('parti-logo', j ->> 'yol', '{"size":"20000"}'); perform public.kurum_logo_gonder(v);
  perform pg_temp.d('28 inceleme sırasında ikinci gönderilmez', pg_temp.hata('select public.kurum_logo_hazirla(''dernek'', 801)') like '%incelemesinde%');
  perform pg_temp.d('28 onaysız logo görünmez', (public.kurum_logolari() -> 'dernek') = '{}'::jsonb);
  perform pg_temp.d('28 oyuncu karar veremez', pg_temp.hata('select public.mod_kurum_logo_karar(' || v || ', ''kabul'')') like '%yalnız oyun yönetimi%');
  perform pg_temp.ben(9); perform pg_temp.d('28 moderatör sayacı', public.mod_parti_logo_sayi() = 1); perform pg_temp.d('28 gerekçesiz ret olmaz', pg_temp.hata('select public.mod_kurum_logo_karar(' || v || ', ''ret'')') like 'Gerekçe yaz%');
  perform public.mod_kurum_logo_karar(v, 'kabul'); perform pg_temp.d('28 onaylanan görünür', public.kurum_logolari() #>> '{dernek,801}' = j ->> 'yol');
  perform pg_temp.ben(5); perform pg_temp.d('28 ayda bir değişir', public.kurum_logo_durum('dernek', 801) ->> 'engel' like 'Logo ayda bir%');
  perform public.kurum_logo_geri('dernek', 801, true); perform pg_temp.d('28 kaldırınca baş harfe döner', (public.kurum_logolari() -> 'dernek') = '{}'::jsonb);
  perform pg_temp.d('28 kaldırınca yenisi gönderilebilir', (public.kurum_logo_durum('dernek', 801) ->> 'gonderebilir')::boolean);
  perform pg_temp.ben(1); perform pg_temp.d('28 şirket 7 Ocakta', case when oyun.simdi() < '2027-01-07 12:00+03' then public.kurum_logo_durum('sirket', 701) ->> 'engel' like '%07.01.2027%' else true end);
end $t$;
select case when ok then '✓ ' else '✗ ' end || ad || case when ok then '' else '  → ' || coalesce(ek, '') end from sonuc order by sira;
select count(*) filter (where ok) || '/' || count(*) || ' geçti' from sonuc;
rollback;
