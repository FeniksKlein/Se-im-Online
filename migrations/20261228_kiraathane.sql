-- 28.12.2026 · KIRAATHANE: OYUNCULAR ARASI TAVLA (Ercan: "Paralı değil keyfi … Başla")
-- Ekran: www/kiraathane.js. Kural motoru ekranda (JS) ve burada (SQL) ayrı ayrı vardır; son söz sunucunundur.
-- KALICI KURALLAR
--  1) Para, kıdem ve bahis yoktur. Yalnız puan, sıra ve unvan. Bu dosya para_islem çağırmaz.
--  2) Zarı sunucu atar (gen_random_uuid baytları). Her hamle sunucuda denetlenir.
--  3) Bir oyuncu aynı anda tek masada oynar. Hamle süresi 45 sn; üst üste üç kez dolan maçı kaybeder.
--  4) Tabloya yazılmayan maç: 10 turdan kısa, aynı ikilinin gündeki 4. ve sonraki maçı, iki hesabın aynı cihazdan oynadığı maç.
--  5) kht_ayar.acik=false iken yalnız kht_deneme listesindekiler görür. Yayına alma: update oyun.kht_ayar set acik=true;
-- Canlı sinyal anahtarları: 'yayin:kht:salon' ve 'yayin:kht:<masa>' (var olan 'yayin:' öneki; sinyal işlevlerine dokunulmaz).
create table if not exists oyun.kht_ayar (
  id boolean primary key default true check (id), acik boolean not null default false, yeni_masa boolean not null default true,
  hamle_sn int not null default 45, pay_sn int not null default 6, ikili_gunluk int not null default 3, en_az_tur int not null default 10,
  hafta_en_az int not null default 5, genel_en_az int not null default 10, davet_gunluk int not null default 20
);
insert into oyun.kht_ayar(id) values (true) on conflict (id) do nothing;
create table if not exists oyun.kht_deneme (user_id uuid primary key references oyun.profiller(id) on delete cascade, sahip boolean not null default false, eklenme timestamptz not null default now());
create table if not exists oyun.kht_masa (
  id bigint generated always as identity primary key,
  hedef smallint not null check (hedef in (1,3,5)), davetli boolean not null default false,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','oyunda','bitti','iptal')),
  a uuid not null references oyun.profiller(id) on delete cascade, b uuid references oyun.profiller(id) on delete cascade,
  skor_a smallint not null default 0, skor_b smallint not null default 0, mars_a smallint not null default 0, mars_b smallint not null default 0,
  konum int[] not null default '{}', sira smallint, zar int[], son_at timestamptz, ih_a smallint not null default 0, ih_b smallint not null default 0,
  el smallint not null default 0, tur int not null default 0, n int not null default 0, gunluk jsonb not null default '[]', soz jsonb not null default '[]',
  kazanan smallint, neden text, sayilir boolean not null default false,
  olusturma timestamptz not null, gorulme timestamptz not null, baslama timestamptz, bitis timestamptz, check (a <> b)
);
create unique index if not exists kht_masa_tek_a on oyun.kht_masa(a) where durum in ('bekliyor','oyunda');
create unique index if not exists kht_masa_tek_b on oyun.kht_masa(b) where durum in ('bekliyor','oyunda');
create index if not exists kht_masa_acik on oyun.kht_masa(durum, son_at) where durum in ('bekliyor','oyunda');
create index if not exists kht_masa_ikili on oyun.kht_masa(least(a,b), greatest(a,b), bitis) where sayilir;
create index if not exists kht_masa_bitis on oyun.kht_masa(bitis) where durum in ('bitti','iptal');
create index if not exists kht_masa_b on oyun.kht_masa(b);
create table if not exists oyun.kht_davet (masa_id bigint not null references oyun.kht_masa(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, davet_eden uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, red boolean not null default false, primary key (masa_id, user_id));
create index if not exists kht_davet_kisi on oyun.kht_davet(user_id, zaman desc);
create index if not exists kht_davet_eden on oyun.kht_davet(davet_eden, zaman desc);
create unlogged table if not exists oyun.kht_izle (masa_id bigint not null, user_id uuid not null, son timestamptz not null, primary key (masa_id, user_id));
create table if not exists oyun.kht_puan (user_id uuid not null references oyun.profiller(id) on delete cascade, donem date not null, puan int not null default 0, g int not null default 0, k int not null default 0, mars int not null default 0, son timestamptz not null, primary key (user_id, donem));
create index if not exists kht_puan_sira on oyun.kht_puan(donem, puan desc, son);
do $g$ declare r text; begin
  foreach r in array array['kht_ayar','kht_deneme','kht_masa','kht_davet','kht_izle','kht_puan'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

-- ---------------------------------------------------------------- TAVLA KURALI
-- konum: 1..24 haneler (a artı, b eksi), 25/26 kırık taş (a/b), 27/28 toplanan taş (a/b).
-- f ve t oyuncunun kendi gözünden: 25 kırık, 24..1 hane, 0 toplandı. o: 0 = a, 1 = b.
create or replace function oyun.tvl_ilk() returns int[] language sql immutable set search_path = '' as $f$
  select array[-2,0,0,0,0,5,0,3,0,0,0,-5,5,0,0,0,-3,0,-5,0,0,0,0,2,0,0,0,0] $f$;
create or replace function oyun.tvl_tek(k int[], o int, f int, d int) returns int language plpgsql immutable set search_path = '' as $f$
declare i int := case o when 0 then 1 else -1 end; t int := f - d; q int;
begin
  if k is null or f is null or d is null or d < 1 or d > 6 or f < 1 or f > 25 then return -1; end if;
  if f = 25 then if k[25+o] < 1 then return -1; end if;
  elsif k[25+o] > 0 or i * k[case o when 0 then f else 25-f end] < 1 then return -1; end if;
  if t > 0 then return case when -i * k[case o when 0 then t else 25-t end] > 1 then -1 else t end; end if;
  for q in 7..24 loop if i * k[case o when 0 then q else 25-q end] > 0 then return -1; end if; end loop;
  if t < 0 then for q in f+1..6 loop if i * k[case o when 0 then q else 25-q end] > 0 then return -1; end if; end loop; end if;
  return 0;
end $f$;
create or replace function oyun.tvl_oyna(k int[], o int, f int, t int) returns int[] language plpgsql immutable set search_path = '' as $f$
declare i int := case o when 0 then 1 else -1 end; x int;
begin
  if f = 25 then k[25+o] := k[25+o] - 1; else x := case o when 0 then f else 25-f end; k[x] := k[x] - i; end if;
  if t = 0 then k[27+o] := k[27+o] + 1;
  else x := case o when 0 then t else 25-t end; if k[x] = -i then k[x] := 0; k[26-o] := k[26-o] + 1; end if; k[x] := k[x] + i; end if;
  return k;
end $f$;
-- Kalan zarlarla en uzun hamle dizisi: {f,d, f,d, …}. Çift zarda yüksek haneden başlamak yeterlidir (p_ust).
create or replace function oyun.tvl_en(k int[], o int, z int[], p_ust int default 25) returns int[] language plpgsql immutable set search_path = '' as $f$
declare en int[] := '{}'; y int[]; f int; t int; d int; dz int[]; kalan int[]; cift boolean; n int := coalesce(array_length(z,1),0); s int;
begin
  if n = 0 then return en; end if;
  cift := n > 1 and z[1] = z[2];
  if n = 2 and not cift then dz := array[greatest(z[1],z[2]), least(z[1],z[2])]; else dz := array[z[1]]; end if;
  foreach d in array dz loop
    kalan := case when n = 1 then '{}'::int[] when cift then z[2:n] else array[z[1]+z[2]-d] end;
    for f in reverse (case when cift then p_ust else 25 end)..1 loop
      t := oyun.tvl_tek(k, o, f, d); continue when t < 0;
      y := array[f, d] || oyun.tvl_en(oyun.tvl_oyna(k, o, f, t), o, kalan, f);
      s := coalesce(array_length(y,1),0);
      if s > coalesce(array_length(en,1),0) then en := y; end if;   -- eşitlikte ilk bulunan (büyük zar) kalır
      if s = 2*n then return en; end if;
    end loop;
  end loop;
  return en;
end $f$;
create or replace function oyun.tvl_var(k int[], o int, z int[]) returns boolean language sql immutable set search_path = '' as $f$
  select exists (select 1 from unnest(z) d, generate_series(1,25) f where oyun.tvl_tek(k, o, f, d) >= 0) $f$;
create or replace function oyun.tvl_zar() returns int language plpgsql volatile set search_path = '' as $f$
declare b bytea; i int;
begin loop b := uuid_send(gen_random_uuid()); for i in 0..5 loop if get_byte(b, i) < 252 then return get_byte(b, i) % 6 + 1; end if; end loop; end loop; end $f$;
create or replace function oyun.tvl_zarlar(z int[]) returns int[] language sql immutable set search_path = '' as $f$
  select case when z[1] = z[2] then array[z[1],z[1],z[1],z[1]] else z end $f$;

-- ---------------------------------------------------------------- MASA
create or replace function oyun.kht_gorur(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select coalesce((select acik from oyun.kht_ayar where id), false) or exists (select 1 from oyun.kht_deneme where user_id = u) $f$;
create or replace function oyun.kht_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin if not oyun.kht_gorur(p.id) then raise exception 'Kıraathane henüz açılmadı.'; end if; return p; end $f$;
create or replace function oyun.kht_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)) from oyun.profiller p where p.id = u $f$;
create or replace function oyun.kht_sinyal(p_masa bigint, p_salon boolean) returns void language plpgsql set search_path = '' as $f$
begin perform oyun.canli_sinyal('yayin:kht:' || p_masa); if p_salon then perform oyun.canli_sinyal('yayin:kht:salon'); end if; end $f$;
create or replace function oyun.kht_yaz(m oyun.kht_masa, e jsonb) returns oyun.kht_masa language plpgsql immutable set search_path = '' as $f$
begin
  m.n := m.n + 1; m.gunluk := m.gunluk || jsonb_build_array(e || jsonb_build_object('n', m.n));
  while jsonb_array_length(m.gunluk) > 10 loop m.gunluk := m.gunluk - 0; end loop;
  return m;
end $f$;
-- Sıradakinin zarını atar; oynayacak yer yoksa "gele" yazıp sırayı geçirir.
create or replace function oyun.kht_zar(m oyun.kht_masa, p_ek int default 0) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
declare s oyun.kht_ayar; i int;
begin
  select * into s from oyun.kht_ayar where id;
  for i in 0..200 loop
    m.zar := array[oyun.tvl_zar(), oyun.tvl_zar()]; m.tur := m.tur + 1;
    if oyun.tvl_var(m.konum, m.sira, m.zar) then exit; end if;
    m := oyun.kht_yaz(m, jsonb_build_object('t', 'h', 'o', m.sira, 'z', to_jsonb(m.zar), 'h', '[]'::jsonb)); m.sira := 1 - m.sira; p_ek := p_ek + 3;
  end loop;
  m.son_at := clock_timestamp() + make_interval(secs => s.hamle_sn + s.pay_sn + least(p_ek, 30));
  return m;
end $f$;
create or replace function oyun.kht_el(m oyun.kht_masa) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
declare x int; y int;
begin
  loop x := oyun.tvl_zar(); y := oyun.tvl_zar(); exit when x <> y; end loop;
  m.konum := oyun.tvl_ilk(); m.el := m.el + 1; m.sira := case when x > y then 0 else 1 end;
  m := oyun.kht_yaz(m, jsonb_build_object('t', 'el', 'el', m.el, 'z', jsonb_build_array(x, y), 'o', m.sira));
  return oyun.kht_zar(m, 8);
end $f$;
create or replace function oyun.kht_bitir(m oyun.kht_masa, p_kazanan int, p_neden text) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
declare s oyun.kht_ayar; t timestamptz := oyun.simdi(); w uuid; l uuid; d date; gun date := (t at time zone 'Europe/Istanbul')::date; c1 text; c2 text;
begin
  select * into s from oyun.kht_ayar where id;
  m.durum := 'bitti'; m.kazanan := p_kazanan; m.neden := p_neden; m.bitis := t; m.son_at := null; m.zar := null;
  w := case p_kazanan when 0 then m.a else m.b end; l := case p_kazanan when 0 then m.b else m.a end;
  c1 := oyun.son_cihaz(m.a); c2 := oyun.son_cihaz(m.b);
  perform pg_advisory_xact_lock(hashtextextended('kht2:' || least(m.a, m.b) || greatest(m.a, m.b), 0));
  m.sayilir := m.tur >= s.en_az_tur and (c1 is null or c2 is null or c1 <> c2)
    and (select count(*) from oyun.kht_masa q where q.sayilir and least(q.a, q.b) = least(m.a, m.b) and greatest(q.a, q.b) = greatest(m.a, m.b)
           and q.bitis >= (gun::timestamp at time zone 'Europe/Istanbul')) < s.ikili_gunluk;
  m := oyun.kht_yaz(m, jsonb_build_object('t', 'son', 'o', p_kazanan, 'neden', p_neden, 'skor', jsonb_build_array(m.skor_a, m.skor_b)));
  if m.sayilir then
    foreach d in array array[date_trunc('week', gun::timestamp)::date, date '2000-01-01'] loop
      insert into oyun.kht_puan as x (user_id, donem, puan, g, k, mars, son)
        select v.u, d, v.p, v.g, v.k, v.m, t from (values (w, m.hedef::int, 1, 0, (case p_kazanan when 0 then m.mars_a else m.mars_b end)::int), (l, 0, 0, 1, (case p_kazanan when 0 then m.mars_b else m.mars_a end)::int)) v(u, p, g, k, m) order by v.u
        on conflict (user_id, donem) do update set puan = x.puan + excluded.puan, g = x.g + excluded.g, k = x.k + excluded.k, mars = x.mars + excluded.mars, son = excluded.son;
    end loop;
  end if;
  return m;
end $f$;
create or replace function oyun.kht_kaydet(m oyun.kht_masa) returns void language sql volatile set search_path = '' as $f$
  update oyun.kht_masa set b = m.b, durum = m.durum, skor_a = m.skor_a, skor_b = m.skor_b, mars_a = m.mars_a, mars_b = m.mars_b, konum = m.konum, sira = m.sira, zar = m.zar, son_at = m.son_at,
    ih_a = m.ih_a, ih_b = m.ih_b, el = m.el, tur = m.tur, n = m.n, gunluk = m.gunluk, soz = m.soz, kazanan = m.kazanan, neden = m.neden, sayilir = m.sayilir, baslama = m.baslama, bitis = m.bitis, gorulme = m.gorulme
  where id = m.id $f$;
-- Denetlenmiş hamleyi işler: h = [[f,t,d],…]
create or replace function oyun.kht_isle(m oyun.kht_masa, k int[], h jsonb, p_oto boolean) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
declare mars boolean; o int := m.sira;
begin
  m := oyun.kht_yaz(m, jsonb_build_object('t', 'h', 'o', o, 'z', to_jsonb(m.zar), 'h', h, 'oto', p_oto)); m.konum := k;
  if k[27+o] < 15 then m.sira := 1 - o; return oyun.kht_zar(m, 2 + jsonb_array_length(h)); end if;
  mars := k[28-o] = 0;
  if o = 0 then m.skor_a := m.skor_a + 1 + mars::int; m.mars_a := m.mars_a + mars::int; else m.skor_b := m.skor_b + 1 + mars::int; m.mars_b := m.mars_b + mars::int; end if;
  m := oyun.kht_yaz(m, jsonb_build_object('t', 'bit', 'o', o, 'mars', mars, 'skor', jsonb_build_array(m.skor_a, m.skor_b)));
  if greatest(m.skor_a, m.skor_b) >= m.hedef then return oyun.kht_bitir(m, o, 'oyun'); end if;
  return oyun.kht_el(m);
end $f$;
-- Süresi dolan turu oynar. Kilit alınamazsa beklemez; başkası zaten ilerletiyordur.
create or replace function oyun.kht_sure(p_masa bigint) returns void language plpgsql volatile set search_path = '' as $f$
declare m oyun.kht_masa; en int[]; k int[]; h jsonb := '[]'; i int; t int; ih int;
begin
  select * into m from oyun.kht_masa where id = p_masa and durum = 'oyunda' and son_at < clock_timestamp() for update skip locked;
  if m.id is null then return; end if;
  if m.sira = 0 then m.ih_a := m.ih_a + 1; ih := m.ih_a; else m.ih_b := m.ih_b + 1; ih := m.ih_b; end if;
  if ih >= 3 then m := oyun.kht_bitir(m, 1 - m.sira, 'sure');
  else
    k := m.konum; en := oyun.tvl_en(k, m.sira, oyun.tvl_zarlar(m.zar));
    for i in 1..coalesce(array_length(en,1),0)/2 loop
      t := oyun.tvl_tek(k, m.sira, en[2*i-1], en[2*i]); k := oyun.tvl_oyna(k, m.sira, en[2*i-1], t); h := h || jsonb_build_array(jsonb_build_array(en[2*i-1], t, en[2*i]));
      exit when k[27+m.sira] = 15;
    end loop;
    m := oyun.kht_isle(m, k, h, true);
  end if;
  perform oyun.kht_kaydet(m); perform oyun.kht_sinyal(m.id, m.durum = 'bitti');
end $f$;
create or replace function oyun.kht_json(m oyun.kht_masa, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', m.id, 'hedef', m.hedef, 'davetli', m.davetli, 'durum', m.durum, 'a', oyun.kht_kisi(m.a), 'b', oyun.kht_kisi(m.b),
    'ben', case u when m.a then 0 when m.b then 1 end, 'skor', jsonb_build_array(m.skor_a, m.skor_b), 'konum', to_jsonb(m.konum), 'sira', m.sira, 'zar', to_jsonb(m.zar), 'el', m.el, 'n', m.n, 'gunluk', m.gunluk, 'soz', m.soz,
    'kalan', case when m.durum = 'oyunda' then round(greatest(0, extract(epoch from m.son_at - clock_timestamp()))::numeric, 1) end, 'sn', (select hamle_sn from oyun.kht_ayar where id),
    'izleyen', (select count(*) from oyun.kht_izle z where z.masa_id = m.id and z.son > clock_timestamp() - interval '100 seconds'), 'kazanan', m.kazanan, 'neden', m.neden, 'sayilir', m.sayilir) $f$;
create or replace function oyun.kht_kilit(u uuid) returns void language sql volatile set search_path = '' as $f$
  select pg_advisory_xact_lock(hashtextextended('kht:' || u, 0)) $f$;
create or replace function oyun.kht_bos(u uuid) returns void language plpgsql volatile set search_path = '' as $f$
declare s oyun.kht_ayar;
begin
  select * into s from oyun.kht_ayar where id;
  if exists (select 1 from oyun.kht_masa where a = u and durum in ('bekliyor','oyunda')) or exists (select 1 from oyun.kht_masa where b = u and durum in ('bekliyor','oyunda')) then raise exception 'Zaten bir masadasın. Önce o masayı bitir ya da kalk.'; end if;
  if not s.yeni_masa or oyun.yuk_seviye() >= 2 then raise exception 'Seçim yoğunluğu nedeniyle kısa süre yeni masa açılmıyor. Birazdan yeniden dene.'; end if;
end $f$;
create or replace function oyun.kht_basla(m oyun.kht_masa, u uuid) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
begin m.b := u; m.durum := 'oyunda'; m.baslama := oyun.simdi(); m := oyun.kht_el(m); perform oyun.kht_kaydet(m); perform oyun.kht_sinyal(m.id, true); return m; end $f$;
create or replace function oyun.kht_cagir(m oyun.kht_masa, p oyun.profiller, p_kad text) returns void language plpgsql volatile set search_path = '' as $f$
declare h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi();
begin
  if h.id = p.id then raise exception 'Kendini davet edemezsin.'; end if;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if not oyun.kht_gorur(h.id) then raise exception 'Kıraathane bu oyuncuya henüz açık değil.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = h.id) then raise exception 'Bu oyuncuyu bu masaya zaten davet ettin.'; end if;
  if (select count(*) from oyun.kht_davet where davet_eden = p.id and zaman > t - interval '24 hours') >= (select davet_gunluk from oyun.kht_ayar where id) then raise exception 'Bugünlük davet hakkın doldu.'; end if;
  if (select count(*) from oyun.kht_davet where davet_eden = p.id and user_id = h.id and zaman > t - interval '1 hour') >= 2 then raise exception 'Bu oyuncuyu son bir saatte iki kez davet ettin. Biraz bekle.'; end if;
  insert into oyun.kht_davet(masa_id, user_id, davet_eden, zaman) values (m.id, h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s seni tavlaya çağırıyor. Toplum › Kıraathane''den masaya oturabilirsin.', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)));
end $f$;
create or replace function oyun.kht_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare r record; t timestamptz := clock_timestamp();
begin
  for r in select id from oyun.kht_masa where durum = 'oyunda' and son_at < t - interval '4 seconds' order by son_at limit 200 loop
    begin perform oyun.kht_sure(r.id); exception when others then raise warning 'kht_sure %: %', r.id, sqlerrm; end;
  end loop;
  update oyun.kht_masa set durum = 'iptal', bitis = t, n = n + 1 where durum = 'bekliyor' and gorulme < t - interval '3 minutes';
  if found then perform oyun.canli_sinyal('yayin:kht:salon'); end if;
  if extract(minute from t)::int = 7 then
    delete from oyun.kht_izle where son < t - interval '1 hour';
    delete from public.canli_sinyal s where s.anahtar ~ '^yayin:kht:[0-9]+$' and s.zaman < t - interval '1 day';
    delete from oyun.kht_masa where id in (select id from oyun.kht_masa where durum in ('bitti','iptal') and bitis < t - interval '30 days' limit 1000);
  end if;
end $f$;

-- ---------------------------------------------------------------- EKRANIN ÇAĞIRDIKLARI
create or replace function public.kht_salon() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  if not oyun.kht_gorur(p.id) then return jsonb_build_object('gorunur', false); end if;
  return jsonb_build_object('gorunur', true, 'acik', (select acik from oyun.kht_ayar where id), 'sahip', exists (select 1 from oyun.kht_deneme where user_id = p.id and sahip),
    'deneme', case when exists (select 1 from oyun.kht_deneme where user_id = p.id and sahip) then (select jsonb_agg(oyun.kht_kisi(user_id) order by eklenme) from oyun.kht_deneme) end,
    'masam', (select jsonb_build_object('id', id, 'durum', durum) from oyun.kht_masa where durum in ('bekliyor','oyunda') and p.id in (a, b) limit 1),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('masa', q.id, 'kim', oyun.kht_kisi(q.a), 'hedef', q.hedef) order by d.zaman desc) from oyun.kht_davet d join oyun.kht_masa q on q.id = d.masa_id and q.durum = 'bekliyor' where d.user_id = p.id and not d.red and d.zaman > t - interval '1 day'), '[]'::jsonb),
    'masalar', coalesce((select jsonb_agg(x.j order by x.s, x.id desc) from (
        select q.id, (q.durum <> 'bekliyor')::int s, jsonb_build_object('id', q.id, 'durum', q.durum, 'hedef', q.hedef, 'a', oyun.kht_kisi(q.a), 'b', oyun.kht_kisi(q.b), 'skor', jsonb_build_array(q.skor_a, q.skor_b),
            'izleyen', (select count(*) from oyun.kht_izle z where z.masa_id = q.id and z.son > clock_timestamp() - interval '100 seconds')) j
          from oyun.kht_masa q where q.durum in ('bekliyor','oyunda') and not q.davetli and q.a <> p.id and q.b is distinct from p.id
           and (q.durum = 'oyunda' or q.gorulme > clock_timestamp() - interval '3 minutes') order by (q.durum <> 'bekliyor'), q.id desc limit 40) x), '[]'::jsonb),
    'benim', (select jsonb_build_object('puan', puan, 'g', g, 'k', k, 'mars', mars) from oyun.kht_puan where user_id = p.id and donem = date '2000-01-01'));
end $f$;
create or replace function public.kht_ac(p_hedef int, p_davetli boolean default false, p_kad text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp();
begin
  if p_hedef is null or p_hedef not in (1,3,5) then raise exception 'Maç uzunluğu 1, 3 ya da 5 olabilir.'; end if;
  perform oyun.kht_kilit(p.id); perform oyun.kht_bos(p.id);
  insert into oyun.kht_masa(hedef, davetli, a, olusturma, gorulme) values (p_hedef, coalesce(p_davetli, false), p.id, t, t) returning * into m;
  if nullif(btrim(p_kad), '') is not null then perform oyun.kht_cagir(m, p, p_kad); end if;
  perform oyun.canli_sinyal('yayin:kht:salon');
  return oyun.kht_json(m, p.id);
end $f$;
create or replace function public.kht_katil(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa;
begin
  perform oyun.kht_kilit(p.id);
  select * into m from oyun.kht_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'bekliyor' then raise exception 'Bu masa artık boş değil.'; end if;
  if m.a = p.id then return oyun.kht_json(m, p.id); end if;
  if m.davetli and not exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = p.id) then raise exception 'Bu masa yalnız davetlilere açık.'; end if;
  if oyun.engelli(m.a, p.id) or oyun.engelli(p.id, m.a) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  perform oyun.kht_bos(p.id);
  return oyun.kht_json(oyun.kht_basla(m, p.id), p.id);
end $f$;
-- Bekleyen açık masa varsa oturur, yoksa masa açar.
create or replace function public.kht_hemen(p_hedef int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa;
begin
  if p_hedef is null or p_hedef not in (1,3,5) then raise exception 'Maç uzunluğu 1, 3 ya da 5 olabilir.'; end if;
  perform oyun.kht_kilit(p.id); perform oyun.kht_bos(p.id);
  select q.* into m from oyun.kht_masa q where q.durum = 'bekliyor' and not q.davetli and q.hedef = p_hedef and q.a <> p.id and q.gorulme > clock_timestamp() - interval '45 seconds'
     and not oyun.engelli(q.a, p.id) and not oyun.engelli(p.id, q.a) order by q.id limit 1 for update of q skip locked;
  if m.id is null then return public.kht_ac(p_hedef); end if;
  return oyun.kht_json(oyun.kht_basla(m, p.id), p.id);
end $f$;
create or replace function public.kht_masa(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp();
begin
  select * into m from oyun.kht_masa where id = p_masa;
  if m.id is null then raise exception 'Masa bulunamadı.'; end if;
  if m.davetli and p.id is distinct from m.a and p.id is distinct from m.b and not exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = p.id) then raise exception 'Bu masa yalnız davetlilere açık.'; end if;
  if m.durum = 'oyunda' and m.son_at < t then perform oyun.kht_sure(m.id); select * into m from oyun.kht_masa where id = p_masa; end if;
  if m.durum = 'bekliyor' and m.a = p.id and m.gorulme < t - interval '15 seconds' then update oyun.kht_masa set gorulme = t where id = m.id and durum = 'bekliyor'; end if;
  if m.durum = 'oyunda' and p.id <> m.a and p.id <> m.b then
    insert into oyun.kht_izle as z (masa_id, user_id, son) values (m.id, p.id, t) on conflict (masa_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '40 seconds';
  end if;
  return oyun.kht_json(m, p.id);
end $f$;
create or replace function public.kht_oyna(p_masa bigint, p_n int, p_hamle jsonb) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; o int; z int[]; k int[]; x jsonb; f int; d int; t int; i int; h jsonb := '[]'; en int[]; c int;
begin
  select * into m from oyun.kht_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'oyunda' or p.id not in (m.a, m.b) then raise exception 'Bu masada oynayamazsın.'; end if;
  o := case when p.id = m.a then 0 else 1 end;
  if m.sira <> o or m.n is distinct from p_n then return oyun.kht_json(m, p.id) || jsonb_build_object('gec', true); end if;   -- süre dolmuş ya da çift gönderim
  if p_hamle is null or jsonb_typeof(p_hamle) <> 'array' or jsonb_array_length(p_hamle) not between 1 and 4 then raise exception 'Hamle okunamadı.'; end if;
  z := oyun.tvl_zarlar(m.zar); k := m.konum;
  for x in select value from jsonb_array_elements(p_hamle) loop
    if jsonb_typeof(x) <> 'array' or coalesce(x ->> 0, '') !~ '^[0-9]{1,2}$' or coalesce(x ->> 1, '') !~ '^[1-6]$' then raise exception 'Hamle okunamadı.'; end if;
    f := (x ->> 0)::int; d := (x ->> 1)::int; i := array_position(z, d);
    if i is null or k[27+o] = 15 then raise exception 'Bu zar elinde yok.'; end if;
    t := oyun.tvl_tek(k, o, f, d); if t < 0 then raise exception 'Bu hamle kurala uymuyor.'; end if;
    k := oyun.tvl_oyna(k, o, f, t); z := z[1:i-1] || z[i+1:array_length(z,1)]; h := h || jsonb_build_array(jsonb_build_array(f, t, d));
  end loop;
  c := jsonb_array_length(h);
  if coalesce(array_length(z,1), 0) > 0 and k[27+o] < 15 then
    en := oyun.tvl_en(m.konum, o, oyun.tvl_zarlar(m.zar));
    if coalesce(array_length(en,1),0)/2 > c then raise exception 'Oynayabileceğin zar var, önce onu oyna.'; end if;
    if c = 1 and m.zar[1] <> m.zar[2] and d < greatest(m.zar[1], m.zar[2]) and oyun.tvl_var(m.konum, o, array[greatest(m.zar[1], m.zar[2])]) then raise exception 'Yalnız bir zar oynanabiliyorsa büyüğünü oynamalısın.'; end if;
  end if;
  if o = 0 then m.ih_a := 0; else m.ih_b := 0; end if;
  m := oyun.kht_isle(m, k, h, false); perform oyun.kht_kaydet(m); perform oyun.kht_sinyal(m.id, m.durum = 'bitti');
  return oyun.kht_json(m, p.id);
end $f$;
-- Bekleyen masayı kapatır; oyundaysa pes sayılır.
create or replace function public.kht_kalk(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.kht_masa;
begin
  select * into m from oyun.kht_masa where id = p_masa for update;
  if m.id is null or (p.id <> m.a and p.id is distinct from m.b) then raise exception 'Bu masada değilsin.'; end if;
  if m.durum = 'bekliyor' then update oyun.kht_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where id = m.id; perform oyun.kht_sinyal(m.id, true);
  elsif m.durum = 'oyunda' then m := oyun.kht_bitir(m, case when p.id = m.a then 1 else 0 end, 'pes'); perform oyun.kht_kaydet(m); perform oyun.kht_sinyal(m.id, true); end if;
  select * into m from oyun.kht_masa where id = p_masa; return oyun.kht_json(m, p.id);
end $f$;
-- Hazır söz: yazı girilmez, yalnız sıra numarası. İzleyen de söyleyebilir.
create or replace function public.kht_soz(p_masa bigint, p_kod int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp(); s jsonb;
begin
  if p_kod is null or p_kod not between 0 and 11 then raise exception 'Söz bulunamadı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an söz söyleyemezsin.'; end if;
  select * into m from oyun.kht_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if m.davetli and p.id <> m.a and p.id <> m.b and not exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = p.id) then raise exception 'Bu masa yalnız davetlilere açık.'; end if;
  if exists (select 1 from jsonb_array_elements(m.soz) q where q ->> 'kad' = p.kad and (q ->> 'z')::numeric > extract(epoch from t) - case when p.id in (m.a, m.b) then 4 else 20 end) then raise exception 'Biraz bekle, sonra yeniden söyle.'; end if;
  s := m.soz || jsonb_build_array(jsonb_build_object('kad', p.kad, 'ad', oyun.kht_kisi(p.id) ->> 'ad', 'o', case p.id when m.a then 0 when m.b then 1 end, 'k', p_kod, 'z', round(extract(epoch from t)::numeric, 1)));
  while jsonb_array_length(s) > 8 loop s := s - 0; end loop;
  update oyun.kht_masa set soz = s where id = m.id; perform oyun.kht_sinyal(m.id, false);
end $f$;
create or replace function public.kht_davet_et(p_masa bigint, p_kad text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa;
begin
  perform oyun.kht_kilit(p.id); select * into m from oyun.kht_masa where id = p_masa;
  if m.id is null or m.a <> p.id or m.durum <> 'bekliyor' then raise exception 'Yalnız kendi açtığın ve rakip bekleyen masaya davet edebilirsin.'; end if;
  perform oyun.kht_cagir(m, p, p_kad);
end $f$;
create or replace function public.kht_davet_red(p_masa bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin update oyun.kht_davet set red = true where masa_id = p_masa and user_id = p.id; end $f$;
-- p_tur: hafta (pazartesi sıfırlanır), tum (hiç sıfırlanmaz), il (her ilin birincisi)
create or replace function public.kht_siralama(p_tur text default 'hafta') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); s oyun.kht_ayar; gun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; d date; mn int;
begin
  select * into s from oyun.kht_ayar where id;
  d := case when p_tur = 'hafta' then date_trunc('week', gun::timestamp)::date else date '2000-01-01' end; mn := case when p_tur = 'hafta' then s.hafta_en_az else s.genel_en_az end;
  if p_tur = 'il' then
    return jsonb_build_object('tur', 'il', 'en_az', mn, 'liste', coalesce((select jsonb_agg(oyun.kht_kisi(x.user_id) || jsonb_build_object('puan', x.puan, 'g', x.g, 'k', x.k, 'mars', x.mars, 'il', i.ad, 'ben', x.user_id = p.id) order by i.ad)
      from (select distinct on (h.il_id) q.*, h.il_id from oyun.kht_puan q join oyun.profiller h on h.id = q.user_id and not coalesce(h.yasakli, false) where q.donem = d and q.g + q.k >= mn and h.il_id is not null order by h.il_id, q.puan desc, q.g::numeric / (q.g + q.k) desc, q.son) x join oyun.iller i on i.id = x.il_id), '[]'::jsonb));
  end if;
  return jsonb_build_object('tur', case when p_tur = 'hafta' then 'hafta' else 'tum' end, 'en_az', mn,
    'liste', coalesce((select jsonb_agg(oyun.kht_kisi(x.user_id) || jsonb_build_object('puan', x.puan, 'g', x.g, 'k', x.k, 'mars', x.mars, 'il', x.il, 'ben', x.user_id = p.id) order by x.puan desc, x.oran desc, x.son)
      from (select q.*, i.ad il, q.g::numeric / (q.g + q.k) oran from oyun.kht_puan q join oyun.profiller h on h.id = q.user_id and not coalesce(h.yasakli, false) left join oyun.iller i on i.id = h.il_id where q.donem = d and q.g + q.k >= mn order by q.puan desc, oran desc, q.son limit 50) x), '[]'::jsonb),
    'benim', (select jsonb_build_object('puan', puan, 'g', g, 'k', k, 'mars', mars) from oyun.kht_puan where user_id = p.id and donem = d));
end $f$;
-- Kapalı denemede oyuncu ekleme/çıkarma (yalnız deneme sahibi)
create or replace function public.kht_deneme(p_kad text, p_ekle boolean default true) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller;
begin
  if not exists (select 1 from oyun.kht_deneme where user_id = p.id and sahip) then raise exception 'Bunu yalnız oyunun sahibi yapabilir.'; end if;
  h := oyun.profil_bul(p_kad);
  if p_ekle then insert into oyun.kht_deneme(user_id) values (h.id) on conflict do nothing; else delete from oyun.kht_deneme where user_id = h.id and not sahip; end if;
  return (select jsonb_agg(oyun.kht_kisi(user_id) order by eklenme) from oyun.kht_deneme);
end $f$;
insert into oyun.kht_deneme(user_id, sahip) select id, true from oyun.profiller where lower(kad) = 'feniksklein' and yonetici on conflict (user_id) do nothing;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('kiraathane', 'select oyun.kht_tick()', 1, 0, 143, true) on conflict (adim) do nothing;
  end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'kht\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'kht\_%' or p.proname like 'tvl\_%') loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
