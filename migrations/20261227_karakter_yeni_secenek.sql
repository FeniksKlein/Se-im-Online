set local lock_timeout = '5s'; set local statement_timeout = '40s';
-- 27.12.2026 · KARAKTERDE YENİ SEÇENEKLER (Ercan: "Yeni yüz örneklerini onaylıyorum / Şimdiye kadar tipini belirleyenlere 1 hak daha ver")
-- 28 yeni yüz, 18 yeni saç, 7 yeni sakal-bıyık, 6 yeni ten, 10 yeni saç rengi, göz rengi (8). Çizim: www/karakter.js, kaynak: gelistirici/karakter/OKU.md
-- KALICI KURALLAR
--  1) Cinsiyet hiçbir yoldan değişmez. Görünüş bir kez seçilir.
--  2) Yeni seçeneklerden önce karakterini oluşturan oyuncunun bir kerelik yeniden seçme hakkı vardır (krk.hak). Kullanınca biter, yenisi verilmez.
--     Hak, güncellenmemiş eski ekrandan (göz rengi göndermeyen) oluşturana da verilir; yeni ekrandan oluşturana verilmez.
--  3) Kıyafet, dolap, kombin, oda ve albüm yeniden seçmede aynen kalır.
alter table oyun.krk add column if not exists goz smallint;
alter table oyun.krk add column if not exists hak boolean not null default true;   -- var olanlar: hak verilir
alter table oyun.krk alter column hak set default false;
alter table oyun.krk add column if not exists yenileme timestamptz;
alter table oyun.krk drop constraint if exists krk_ten_check; alter table oyun.krk add constraint krk_ten_check check (ten between 0 and 11);
alter table oyun.krk drop constraint if exists krk_sac_renk_check; alter table oyun.krk add constraint krk_sac_renk_check check (sac_renk between 0 and 19);
alter table oyun.krk drop constraint if exists krk_sakal_check; alter table oyun.krk add constraint krk_sakal_check check (sakal in ('','kirli','kisa','gur','biyik','pos','keci','uzun','cene','kirlibiyik','pala','hilal','badem','ince'));
alter table oyun.krk drop constraint if exists krk_goz_check; alter table oyun.krk add constraint krk_goz_check check (goz between 0 and 7);
insert into oyun.krk_yuz(kod,cins,yas,saclar,sira) values
  ('e21','e','genc','{}',21),
  ('e22','e','genc','{}',22),
  ('e23','e','genc','{}',23),
  ('e24','e','genc','{}',24),
  ('e25','e','genc','{}',25),
  ('e26','e','genc','{}',26),
  ('e27','e','orta','{}',27),
  ('e28','e','ileri','{}',28),
  ('e29','e','orta','{}',29),
  ('e30','e','genc','{}',30),
  ('e31','e','genc','{}',31),
  ('e32','e','orta','{}',32),
  ('e33','e','genc','{}',33),
  ('e34','e','orta','{}',34),
  ('e35','e','ileri','{}',35),
  ('e36','e','ileri','{}',36),
  ('k21','k','genc','{}',21),
  ('k22','k','genc','{}',22),
  ('k23','k','orta','{}',23),
  ('k24','k','orta','{}',24),
  ('k25','k','genc','{}',25),
  ('k26','k','orta','{}',26),
  ('k27','k','orta','{}',27),
  ('k28','k','genc','{}',28),
  ('k29','k','ileri','{}',29),
  ('k30','k','ileri','{}',30),
  ('k31','k','genc','{}',31),
  ('k32','k','orta','{}',32)
on conflict (kod) do update set cins=excluded.cins, yas=excluded.yas, sira=excluded.sira;
update oyun.krk_yuz set saclar = case when cins = 'e'
  then array['','kisa','asker','yan','yansol','geri','modern','kabarik','firca','kahkul','perde','dalgali','kivircik','afro','uzune','topuze','seyrek']
  else array['uzundalga','uzun','uzunkivir','uzunkahkul','omuz','kut','kutkahkul','orgu','atkuyrugu','topuz','altopuz','kisakadin','pixie','kivircik'] end;

--#ISLEVLER
create or replace function oyun.krk_kod(k oyun.krk, g jsonb) returns text language sql immutable set search_path = '' as $f$
  select 'K1~' || k.yuz || '~' || k.ten || '~' || k.sac || '~' || k.sac_renk || '~' || k.sakal || '~' ||
    (select string_agg(coalesce((g -> y ->> 0) || '.' || (g -> y ->> 1), ''), '~' order by n)
       from unnest(array['ust','alt','ayak','gozluk','kravat','ortu','kolye','canta']) with ordinality z(y, n)) || coalesce('~' || k.goz, '')
$f$;
-- Seçim denetimi: oluşturma ve yeniden seçme aynı kuralı okur.
create or replace function oyun.krk_secim(p_yuz text, p_ten int, p_sac text, p_sac_renk int, p_sakal text, p_goz int) returns oyun.krk_yuz
language plpgsql stable set search_path = '' as $f$
declare y oyun.krk_yuz;
begin
  select * into y from oyun.krk_yuz where kod = p_yuz and aktif;
  if y.kod is null then raise exception 'Bir yüz seç.'; end if;
  if p_ten is null or p_ten not between 0 and 11 then raise exception 'Ten rengini seç.'; end if;
  if p_sac is null or not (p_sac = any (y.saclar)) then raise exception 'Saç modelini seç.'; end if;
  if p_sac_renk is null or p_sac_renk not between 0 and 19 then raise exception 'Saç rengini seç.'; end if;
  if p_goz is not null and p_goz not between -1 and 7 then raise exception 'Göz rengini seç.'; end if;
  if y.cins = 'k' and coalesce(p_sakal, '') <> '' or coalesce(p_sakal, '') not in ('','kirli','kisa','gur','biyik','pos','keci','uzun','cene','kirlibiyik','pala','hilal','badem','ince') then raise exception 'Sakal seçimi geçersiz.'; end if;
  return y;
end $f$;
create or replace function oyun.krk_ozet(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('acik', a.acik, 'karakter', case when k.user_id is not null then jsonb_build_object('cins', k.cins, 'yuz', k.yuz, 'ten', k.ten, 'sac', k.sac, 'sac_renk', k.sac_renk, 'sakal', k.sakal, 'goz', k.goz) end, 'hak', coalesce(k.hak, false),
    'giy', g.giy, 'kod', g.kod, 'para', coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0),
    'dolap', coalesce((select jsonb_agg(jsonb_build_array(d.urun, d.renk) order by d.alinma desc, d.urun) from oyun.krk_dolap d where d.user_id = u), '[]'::jsonb),
    'kombin', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'giy', x.giy) order by x.id desc) from oyun.krk_kombin x where x.user_id = u), '[]'::jsonb),
    'oda', o.yerlesim, 'foto_kapali', coalesce(o.foto_kapali, false),
    'esya', coalesce((select jsonb_agg(e.urun order by e.alinma desc, e.urun) from oyun.krk_oda_esya e where e.user_id = u), '[]'::jsonb),
    'istek', (select count(*) from oyun.krk_foto f where f.sahip = u and f.durum = 'bekliyor' and f.istek > oyun.simdi() - make_interval(hours => a.foto_istek_saat)),
    'katalog', (select md5(string_agg(z, '' order by z)) from (select kod || fiyat || aktif || renkler::text || ad z from oyun.krk_urun union all select kod || fiyat || aktif || ad from oyun.krk_oda_urun) q))
  from oyun.krk_ayar a left join oyun.krk k on k.user_id = u left join oyun.krk_giyim g on g.user_id = u left join oyun.krk_oda o on o.user_id = u where a.id
$f$;
drop function if exists public.krk_olustur(text, int, text, int, text);
-- Bir kez çağrılır. p_goz: -1 = yüzün kendi göz rengi, null = eski ekran (yeni seçenekleri görmedi, hakkı durur).
create or replace function public.krk_olustur(p_yuz text, p_ten int, p_sac text, p_sac_renk int, p_sakal text default '', p_goz int default null) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y oyun.krk_yuz; k oyun.krk; g jsonb;
begin
  perform oyun.krk_acik();
  if exists (select 1 from oyun.krk where user_id = p.id) then raise exception 'Karakterini daha önce oluşturdun. Cinsiyet ve görünüş değiştirilemez.'; end if;
  y := oyun.krk_secim(p_yuz, p_ten, p_sac, p_sac_renk, p_sakal, p_goz);
  insert into oyun.krk(user_id, cins, yuz, ten, sac, sac_renk, sakal, olusturma, goz, hak) values (p.id, y.cins, y.kod, p_ten, p_sac, p_sac_renk, coalesce(p_sakal, ''), t, nullif(p_goz, -1), p_goz is null)
    on conflict (user_id) do nothing returning * into k;
  if k.user_id is null then raise exception 'Karakterini daha önce oluşturdun. Cinsiyet ve görünüş değiştirilemez.'; end if;
  insert into oyun.krk_dolap(user_id, urun, renk, alinma)
    select p.id, x, 0, t from unnest(case when k.cins = 'e' then array['e7','ea1','es1'] else array['k11','ka1','ks4','kes','k20','ks5'] end) x;
  g := case when k.cins = 'e' then '{"ust":["e7",0],"alt":["ea1",0],"ayak":["es1",0]}'::jsonb else '{"ust":["k11",0],"alt":["ka1",0],"ayak":["ks4",0]}'::jsonb end;
  insert into oyun.krk_giyim(user_id, giy, kod, guncelleme) values (p.id, g, oyun.krk_kod(k, g), t);
  insert into oyun.krk_oda_esya(user_id, urun, alinma) select p.id, kod, t from oyun.krk_oda_urun where ucretsiz;
  insert into oyun.krk_oda(user_id, yerlesim, guncelleme) values (p.id, (select jsonb_object_agg(yer, kod) from oyun.krk_oda_urun where ucretsiz), t);
  -- "Portreni seç" rehber adımı ve eski uygulama sürümleri için
  insert into oyun.oyuncu_kimlik(user_id, avatar, guncelleme) values (p.id, '1-1-0-0-0-0', t)
    on conflict (user_id) do update set avatar = coalesce(oyun.oyuncu_kimlik.avatar, excluded.avatar);
  return oyun.krk_ozet(p.id);
end $f$;
-- Bir kerelik yeniden seçme: cinsiyet aynı kalır, kıyafet ve eşyalara dokunulmaz.
create or replace function public.krk_yenile(p_yuz text, p_ten int, p_sac text, p_sac_renk int, p_sakal text default '', p_goz int default null) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); y oyun.krk_yuz; t timestamptz := oyun.simdi();
begin
  select * into k from oyun.krk where user_id = p.id for update;
  if not k.hak then raise exception 'Yeniden seçme hakkın yok. Cinsiyet ve görünüş değiştirilemez.'; end if;
  y := oyun.krk_secim(p_yuz, p_ten, p_sac, p_sac_renk, p_sakal, p_goz);
  if y.cins <> k.cins then raise exception 'Cinsiyet değiştirilemez.'; end if;
  perform set_config('oyun.krk_duzelt', 'evet', true);
  update oyun.krk set yuz = y.kod, ten = p_ten, sac = p_sac, sac_renk = p_sac_renk, sakal = coalesce(p_sakal, ''), goz = nullif(p_goz, -1), hak = false, yenileme = t where user_id = p.id returning * into k;
  perform set_config('oyun.krk_duzelt', '', true);
  update oyun.krk_giyim g set kod = oyun.krk_kod(k, g.giy), guncelleme = t where g.user_id = p.id;
  return oyun.krk_ozet(p.id);
end $f$;
-- Afiş portresi yeni kodları da kabul eder (yerinde yama; ikinci kez çalıştırmak zararsız)
do $yama$ declare f text; e text := $a$K1~[ek][0-9]{2}~[0-5]~[a-z]{0,12}~[0-9]~[a-z]{0,8}(~([a-z0-9]{1,10}[.][0-9])?){8})$$a$; y text := $a$K1~[ek][0-9]{2}~([0-9]|1[01])~[a-z]{0,12}~1?[0-9]~[a-z]{0,12}(~([a-z0-9]{1,10}[.][0-9])?){8}(~[0-7])?)$$a$; begin
  select pg_get_functiondef(p.oid) into strict f from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'afis_dogrula';
  if position(y in f) > 0 then return; elsif position(e in f) > 0 then execute replace(f, e, y); else raise exception 'afis_dogrula yama yeri yok'; end if;
end $yama$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'krk\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'krk%' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
