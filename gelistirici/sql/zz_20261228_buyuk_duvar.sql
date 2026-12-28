-- 28.12.2026 · BÜYÜK DUVAR: bütün oyuncuların birlikte boyadığı ortak resim (Oyun Salonu'nun 2. oyunu; Ercan: "Tüm oyunları sırası ile yapmaya başla yayına al … oynamayanlar da izleyebilsin")
-- Ekran: www/duvar.js (window.DVR), lobi: www/oyun_salonu.js. zz_20261228_oyun_salonu.sql'den SONRA çalışır.
-- KALICI KURALLAR
--  1) Para, kıdem ve bahis yoktur. Hak satılmaz.
--  2) Herkes izler (hak harcamadan). Boyamak için hak gerekir: hak_dk dakikada 1 dolar, en çok hak_en birikir (dvr_ayar).
--  3) Duvar satır satır saklanır (128 satır x 128 bayt): aynı anda boyayanlar birbirini bekletmez, her boyama yalnız 128 baytlık bir satırı yazar.
--  4) Telefon duvarı bir kez bütün alır, sonra yalnız değişen kareleri sorar (dvr_fark). Sinyal yayılmaz; ekran 4-12 sn'de bir sorar.
--  5) Ay bitince duvar müzeye kalkar, yenisi açılır (dvr_tick). İlk duvar 28.12.2026-31.01.2027.
--  6) Susturulan, gözaltındaki ya da duvardan uzaklaştırılan boyayamaz. Görevli: geri alma, bölge silme, uzaklaştırma (hepsi mod_kayit'a yazılır).
-- Kapatma: update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'duvar');  (lobide "Çok yakında" olur) · boyamayı durdurma: update oyun.dvr_ayar set boyama=false;
create table if not exists oyun.dvr_ayar (id boolean primary key default true check (id), boyama boolean not null default true, hak_dk int not null default 20, hak_en int not null default 12);
insert into oyun.dvr_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.dvr_duvar (
  id int generated always as identity primary key, ad text not null, en smallint not null default 128, boy smallint not null default 128,
  baslama timestamptz not null, bitis timestamptz not null, durum text not null default 'acik' check (durum in ('acik','muze')), boyanan int, kisi int
);
create unique index if not exists dvr_duvar_tek on oyun.dvr_duvar(durum) where durum = 'acik';
create table if not exists oyun.dvr_satir (duvar_id int not null references oyun.dvr_duvar(id) on delete cascade, y smallint not null, kare bytea not null, primary key (duvar_id, y));
create table if not exists oyun.dvr_iz (
  id bigint generated always as identity primary key, duvar_id int not null references oyun.dvr_duvar(id) on delete cascade, x smallint not null, y smallint not null,
  renk smallint not null, eski smallint not null, user_id uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null default clock_timestamp()
);
create index if not exists dvr_iz_kare on oyun.dvr_iz(duvar_id, y, x, id desc);
create index if not exists dvr_iz_kisi on oyun.dvr_iz(user_id, id desc);
create table if not exists oyun.dvr_hak (user_id uuid primary key references oyun.profiller(id) on delete cascade, hak smallint not null, zaman timestamptz not null, yasak timestamptz);
create table if not exists oyun.dvr_say (duvar_id int not null references oyun.dvr_duvar(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, n int not null default 0, son timestamptz not null, primary key (duvar_id, user_id));
create index if not exists dvr_say_sira on oyun.dvr_say(duvar_id, n desc, son);
create table if not exists oyun.dvr_anlik (duvar_id int not null references oyun.dvr_duvar(id) on delete cascade, zaman timestamptz not null, resim bytea not null, primary key (duvar_id, zaman));
create unlogged table if not exists oyun.dvr_izle (user_id uuid primary key, son timestamptz not null);
do $g$ declare r text; begin
  foreach r in array array['dvr_ayar','dvr_duvar','dvr_satir','dvr_iz','dvr_hak','dvr_say','dvr_anlik','dvr_izle'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

create or replace function oyun.dvr_resim(p_duvar int) returns bytea language sql stable set search_path = '' as $f$
  select string_agg(kare, ''::bytea order by y) from oyun.dvr_satir where duvar_id = p_duvar $f$;
-- Bir kareyi yazar; önceki rengi döndürür (satır kilidi: aynı satıra aynı anda gelenler sıraya girer)
create or replace function oyun.dvr_yaz(p_duvar int, p_x int, p_y int, p_renk int, u uuid) returns int language plpgsql volatile set search_path = '' as $f$
declare e int;
begin
  select get_byte(kare, p_x) into e from oyun.dvr_satir where duvar_id = p_duvar and y = p_y for update;
  if e is null then raise exception 'Bu kare duvarda yok.'; end if;
  if e = p_renk then return e; end if;
  update oyun.dvr_satir set kare = set_byte(kare, p_x, p_renk) where duvar_id = p_duvar and y = p_y;
  insert into oyun.dvr_iz(duvar_id, x, y, renk, eski, user_id) values (p_duvar, p_x, p_y, p_renk, e, u);
  return e;
end $f$;
create or replace function oyun.dvr_ac(p_bas timestamptz, p_bit timestamptz) returns int language plpgsql volatile set search_path = '' as $f$
declare d int; v timestamp := (p_bit - interval '1 day') at time zone 'Europe/Istanbul';
begin
  insert into oyun.dvr_duvar(ad, baslama, bitis) values ((array['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran','Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'])[extract(month from v)::int] || ' ' || extract(year from v)::int, p_bas, p_bit) returning id into d;
  insert into oyun.dvr_satir(duvar_id, y, kare) select d, g, decode(repeat('00', 128), 'hex') from generate_series(0, 127) g;
  return d;
end $f$;
-- Güncel hak: zamanla dolar. dolum = sıradaki hakka kalan sn.
create or replace function oyun.dvr_hakkim(u uuid) returns jsonb language plpgsql stable set search_path = '' as $f$
declare s oyun.dvr_ayar; h oyun.dvr_hak; t timestamptz := clock_timestamp(); sn int; k int; n int;
begin
  select * into s from oyun.dvr_ayar where id; select * into h from oyun.dvr_hak where user_id = u; sn := s.hak_dk * 60;
  if h.user_id is null then return jsonb_build_object('hak', s.hak_en, 'en', s.hak_en, 'dk', s.hak_dk); end if;
  k := floor(extract(epoch from t - h.zaman) / sn); n := least(s.hak_en, h.hak + greatest(k, 0));
  return jsonb_build_object('hak', n, 'en', s.hak_en, 'dk', s.hak_dk, 'dolum', case when n < s.hak_en then ceil(sn - extract(epoch from t - h.zaman) + greatest(k, 0) * sn) end, 'yasak', case when h.yasak > t then h.yasak end);
end $f$;
create or replace function oyun.dvr_gorevli(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$
  select coalesce(p.yonetici, false) or 'sikayet' = any(oyun.mod_etkin_yetkiler(p.id)) $f$;
create or replace function oyun.dvr_say_izleyen() returns int language sql stable set search_path = '' as $f$
  select count(*)::int from oyun.dvr_izle where son > clock_timestamp() - interval '100 seconds' $f$;
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$ select jsonb_build_object('duvar', oyun.dvr_say_izleyen()) $f$;
-- Son boyayanlar (izleyiciye canlı akış)
create or replace function oyun.dvr_akis(p_duvar int, p_n int) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'x', q.x, 'y', q.y, 'r', q.renk, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 's', round(extract(epoch from clock_timestamp() - q.zaman))) order by q.id desc), '[]'::jsonb)
    from (select * from oyun.dvr_iz where duvar_id = p_duvar order by id desc limit p_n) q join oyun.profiller p on p.id = q.user_id $f$;

create or replace function public.dvr_ac_ekran() returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); d oyun.dvr_duvar; t timestamptz := clock_timestamp(); v_son bigint;
begin
  select * into d from oyun.dvr_duvar where durum = 'acik'; if d.id is null then raise exception 'Duvar şu an kapalı.'; end if;
  insert into oyun.dvr_izle as z values (p.id, t) on conflict (user_id) do update set son = t;
  v_son := coalesce((select max(id) from oyun.dvr_iz where duvar_id = d.id), 0);  -- resimden ÖNCE okunur: arada boyanan kare farkta yeniden gelir
  return jsonb_build_object('id', d.id, 'ad', d.ad, 'en', d.en, 'boy', d.boy, 'gun', least(greatest(1, (t at time zone 'Europe/Istanbul')::date - (d.baslama at time zone 'Europe/Istanbul')::date + 1), (d.bitis at time zone 'Europe/Istanbul')::date - (d.baslama at time zone 'Europe/Istanbul')::date),
    'gunS', (d.bitis at time zone 'Europe/Istanbul')::date - (d.baslama at time zone 'Europe/Istanbul')::date, 'son', v_son, 'resim', encode(oyun.dvr_resim(d.id), 'base64'), 'hakkim', oyun.dvr_hakkim(p.id),
    'izleyen', oyun.dvr_say_izleyen(), 'akis', oyun.dvr_akis(d.id, 8), 'benim', coalesce((select n from oyun.dvr_say where duvar_id = d.id and user_id = p.id), 0), 'gorevli', oyun.dvr_gorevli(p), 'boyama', (select boyama from oyun.dvr_ayar where id));
end $f$;
-- Değişen kareler. Aynı anda boyananların numarası sırasız kesinleşebilir; bu yüzden son 60 iz hep yeniden gönderilir ve renk izden değil duvardan okunur.
create or replace function public.dvr_fark(p_duvar int, p_son bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); t timestamptz := clock_timestamp(); v_son bigint; k jsonb;
begin
  if not exists (select 1 from oyun.dvr_duvar where id = p_duvar and durum = 'acik') then return jsonb_build_object('bitti', true); end if;
  insert into oyun.dvr_izle as z values (p.id, t) on conflict (user_id) do update set son = t where z.son < t - interval '40 seconds';
  v_son := coalesce((select max(id) from oyun.dvr_iz where duvar_id = p_duvar), 0);
  if v_son = p_son then return jsonb_build_object('son', v_son, 'izleyen', oyun.dvr_say_izleyen()); end if;
  if v_son - p_son > 3000 or p_son > v_son then return jsonb_build_object('tam', true); end if;
  select jsonb_agg(v) into k from (select unnest(array[q.x::int, q.y::int, get_byte(s.kare, q.x)]) v
    from (select distinct x, y from oyun.dvr_iz where duvar_id = p_duvar and id > p_son - 60) q join oyun.dvr_satir s on s.duvar_id = p_duvar and s.y = q.y) z;
  return jsonb_build_object('son', v_son, 'k', coalesce(k, '[]'::jsonb), 'izleyen', oyun.dvr_say_izleyen(), 'akis', oyun.dvr_akis(p_duvar, 8));
end $f$;
create or replace function public.dvr_boya(p_duvar int, p_x int, p_y int, p_renk int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); d oyun.dvr_duvar; s oyun.dvr_ayar; h oyun.dvr_hak; t timestamptz := clock_timestamp(); sn int; k int; e int;
begin
  select * into s from oyun.dvr_ayar where id; select * into d from oyun.dvr_duvar where id = p_duvar and durum = 'acik' and bitis > t;
  if d.id is null then raise exception 'Bu duvar bitti. Yeni duvarı açmak için geri dönüp yeniden gir.'; end if;
  if not s.boyama then raise exception 'Boyama kısa süreliğine durduruldu. İzlemeye devam edebilirsin.'; end if;
  if p_x is null or p_y is null or p_x < 0 or p_y < 0 or p_x >= d.en or p_y >= d.boy or p_renk is null or p_renk not between 1 and 16 then raise exception 'Bu kare boyanamaz.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an boyayamazsın. İzlemeye devam edebilirsin.'; end if;
  insert into oyun.dvr_hak(user_id, hak, zaman) values (p.id, s.hak_en, t) on conflict (user_id) do nothing;
  select * into h from oyun.dvr_hak where user_id = p.id for update; sn := s.hak_dk * 60;
  if h.yasak > t then raise exception 'Duvardan uzaklaştırıldın. % tarihinden sonra yeniden boyayabilirsin.', to_char(h.yasak at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  k := greatest(0, floor(extract(epoch from t - h.zaman) / sn));
  if h.hak + k >= s.hak_en then h.hak := s.hak_en; h.zaman := t; else h.hak := h.hak + k; h.zaman := h.zaman + make_interval(secs => k * sn); end if;
  if h.hak < 1 then raise exception 'Kare hakkın bitti. Sıradaki hak % dakika sonra.', greatest(1, ceil((sn - extract(epoch from t - h.zaman)) / 60)); end if;
  e := oyun.dvr_yaz(d.id, p_x, p_y, p_renk, p.id);
  if e = p_renk then raise exception 'Bu kare zaten bu renkte.'; end if;
  update oyun.dvr_hak set hak = h.hak - 1, zaman = h.zaman where user_id = p.id;
  insert into oyun.dvr_say as z values (d.id, p.id, 1, t) on conflict (duvar_id, user_id) do update set n = z.n + 1, son = t;
  return jsonb_build_object('hakkim', oyun.dvr_hakkim(p.id), 'benim', (select n from oyun.dvr_say where duvar_id = d.id and user_id = p.id));
end $f$;
create or replace function public.dvr_kim(p_duvar int, p_x int, p_y int) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); i oyun.dvr_iz;
begin
  select * into i from oyun.dvr_iz where duvar_id = p_duvar and y = p_y and x = p_x order by id desc limit 1;
  if i.id is null or i.renk = 0 then return jsonb_build_object('bos', true); end if;
  return coalesce(oyun.kht_kisi(i.user_id), '{}'::jsonb) || jsonb_build_object('ben', i.user_id is not distinct from p.id, 's', round(extract(epoch from clock_timestamp() - i.zaman)), 'n', (select count(*) from oyun.dvr_iz where duvar_id = p_duvar and y = p_y and x = p_x));
end $f$;
-- Ustalar ve boya savaşı: son 10 dakikada dolu kareleri en çok değişen 16x16 bölge
create or replace function public.dvr_sira(p_duvar int) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); t timestamptz := clock_timestamp();
begin
  return jsonb_build_object('liste', coalesce((select jsonb_agg(oyun.kht_kisi(q.user_id) || jsonb_build_object('n', q.n, 'ben', q.user_id = p.id) order by q.n desc, q.son) from (select * from oyun.dvr_say where duvar_id = p_duvar order by n desc, son limit 20) q), '[]'::jsonb),
    'kisi', (select count(*) from oyun.dvr_say where duvar_id = p_duvar),
    'savas', (select jsonb_build_object('x', (x/16)*16 + 8, 'y', (y/16)*16 + 8, 'n', count(*)) from (select x, y, eski, user_id, zaman from oyun.dvr_iz where duvar_id = p_duvar order by id desc limit 2000) q where zaman > t - interval '10 minutes' and eski > 0 and user_id is not null group by x/16, y/16 having count(*) >= 8 and count(distinct user_id) > 1 order by count(*) desc limit 1));
end $f$;
-- Müze: duvarlar + seçilenin boyanışı (en çok 40 kare eşit aralıklı)
create or replace function public.dvr_muze(p_duvar int default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); v int := coalesce(p_duvar, (select id from oyun.dvr_duvar order by (durum = 'acik'), id desc limit 1));
begin
  return jsonb_build_object('id', v, 'duvarlar', (select jsonb_agg(jsonb_build_object('id', id, 'ad', ad, 'durum', durum) order by id desc) from oyun.dvr_duvar),
    'kisi', coalesce((select kisi from oyun.dvr_duvar where id = v), (select count(*) from oyun.dvr_say where duvar_id = v)), 'boyanan', coalesce((select boyanan from oyun.dvr_duvar where id = v), (select sum(n) from oyun.dvr_say where duvar_id = v), 0),
    'kareler', coalesce((select jsonb_agg(jsonb_build_object('z', zaman, 'r', encode(resim, 'base64')) order by zaman) from (select zaman, resim, row_number() over (order by zaman) n, count(*) over () s from oyun.dvr_anlik where duvar_id = v) q where s <= 40 or n = s or n % ceil(s / 39.0)::int = 1), '[]'::jsonb),
    'liste', coalesce((select jsonb_agg(oyun.kht_kisi(q.user_id) || jsonb_build_object('n', q.n) order by q.n desc, q.son) from (select * from oyun.dvr_say where duvar_id = v order by n desc, son limit 10) q), '[]'::jsonb));
end $f$;

-- ---------------------------------------------------------------- GÖREVLİ
-- Bir oyuncunun son p_saat saatte boyadığı ve hâlâ duran kareleri önceki hâline döndürür
create or replace function public.dvr_geri_al(p_kad text, p_saat int default 24) returns int language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); h oyun.profiller; d int; r record; n int := 0;
begin
  if not oyun.dvr_gorevli(p) then raise exception 'Bu işlem için yetkin yok.'; end if;
  h := oyun.profil_bul(p_kad); select id into d from oyun.dvr_duvar where durum = 'acik'; p_saat := least(greatest(coalesce(p_saat, 24), 1), 1000);
  for r in select distinct x, y from oyun.dvr_iz where user_id = h.id and duvar_id = d and zaman > clock_timestamp() - make_interval(hours => p_saat) order by y, x loop
    if (select user_id from oyun.dvr_iz where duvar_id = d and y = r.y and x = r.x order by id desc limit 1) is not distinct from h.id then
      perform oyun.dvr_yaz(d, r.x, r.y, coalesce((select renk from oyun.dvr_iz where duvar_id = d and y = r.y and x = r.x and user_id is distinct from h.id order by id desc limit 1), 0), null); n := n + 1;
    end if;
  end loop;
  perform oyun.mod_log(p, 'duvar_geri_al', h.kad, n || ' kare, son ' || p_saat || ' saat'); return n;
end $f$;
create or replace function public.dvr_sil(p_x int, p_y int, p_en int, p_boy int) returns int language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); d int; i int; j int; n int := 0;
begin
  if not oyun.dvr_gorevli(p) then raise exception 'Bu işlem için yetkin yok.'; end if;
  if p_en not between 1 and 48 or p_boy not between 1 and 48 then raise exception 'Bir seferde en çok 48 x 48 kare silinebilir.'; end if;
  select id into d from oyun.dvr_duvar where durum = 'acik';
  for j in greatest(p_y,0)..least(p_y+p_boy-1,127) loop for i in greatest(p_x,0)..least(p_x+p_en-1,127) loop if oyun.dvr_yaz(d, i, j, 0, null) > 0 then n := n + 1; end if; end loop; end loop;
  perform oyun.mod_log(p, 'duvar_sil', p_x || ',' || p_y, p_en || 'x' || p_boy || ', ' || n || ' kare'); return n;
end $f$;
create or replace function public.dvr_uzaklastir(p_kad text, p_saat int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); h oyun.profiller; b timestamptz := case when p_saat > 0 then clock_timestamp() + make_interval(hours => least(p_saat, 720)) end;
begin
  if not oyun.dvr_gorevli(p) then raise exception 'Bu işlem için yetkin yok.'; end if;
  h := oyun.profil_bul(p_kad); if coalesce(h.yonetici, false) then raise exception 'Bu oyuncu uzaklaştırılamaz.'; end if;
  insert into oyun.dvr_hak(user_id, hak, zaman, yasak) values (h.id, 0, clock_timestamp(), b) on conflict (user_id) do update set yasak = excluded.yasak;
  if b is not null then perform oyun.bildir(h.id, 'Büyük Duvar kurallarına uymayan bir çizim yüzünden duvardan ' || p_saat || ' saat uzaklaştırıldın. İzlemeye devam edebilirsin.'); end if;
  perform oyun.mod_log(p, 'duvar_uzaklastir', h.kad, coalesce(p_saat::text, '0') || ' saat');
end $f$;

-- ---------------------------------------------------------------- DÜZENLİ İŞ (5 dakikada bir)
create or replace function oyun.dvr_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare d oyun.dvr_duvar; t timestamptz := clock_timestamp(); a timestamptz; r record; v timestamp := t at time zone 'Europe/Istanbul';
begin
  select * into d from oyun.dvr_duvar where durum = 'acik';
  if d.id is not null and (d.bitis <= t or not exists (select 1 from oyun.dvr_anlik where duvar_id = d.id and zaman > t - interval '3 hours')) then
    -- değişiklik yoksa aynı resim yeniden saklanmaz
    select max(zaman) into a from oyun.dvr_anlik where duvar_id = d.id;
    if a is null or exists (select 1 from oyun.dvr_iz where duvar_id = d.id and id > (select max(id) - 1 from oyun.dvr_iz where duvar_id = d.id) and zaman > a) then insert into oyun.dvr_anlik values (d.id, t, oyun.dvr_resim(d.id)) on conflict do nothing; end if;
  end if;
  if d.id is null or d.bitis <= t then
    if d.id is not null then
      update oyun.dvr_duvar set durum = 'muze', kisi = (select count(*) from oyun.dvr_say where duvar_id = d.id), boyanan = (select coalesce(sum(n), 0) from oyun.dvr_say where duvar_id = d.id) where id = d.id;
      for r in select user_id, n from oyun.dvr_say where duvar_id = d.id order by n desc, son limit 10 loop perform oyun.bildir(r.user_id, format('%s duvarı müzeye kalktı. %s kare boyayarak en çok emek veren 10 oyuncudan biri oldun. Sohbet › Oyun Salonu › Büyük Duvar.', d.ad, r.n)); end loop;
    end if;
    perform oyun.dvr_ac(t, (date_trunc('month', v) + interval '1 month') at time zone 'Europe/Istanbul');
  end if;
  if extract(minute from t)::int < 5 then
    delete from oyun.dvr_izle where son < t - interval '1 hour';
    -- müzedeki duvarın kare izleri 14 gün sonra parça parça silinir (resim ve sıralama kalır)
    delete from oyun.dvr_iz where id in (select i.id from oyun.dvr_iz i join oyun.dvr_duvar w on w.id = i.duvar_id where w.durum = 'muze' and w.bitis < t - interval '14 days' limit 20000);
  end if;
end $f$;
-- İlk duvar: şubat başına kadar; ortasında "2027" ile başlar
do $i$ declare d int; f text[]; k int; j int; i int; begin
  if not exists (select 1 from oyun.dvr_duvar) then
    d := oyun.dvr_ac(clock_timestamp(), timestamptz '2027-02-01 00:00+03');
    for k in 1..4 loop
      f := case k when 1 then array['###','..#','###','#..','###'] when 2 then array['###','#.#','#.#','#.#','###'] when 3 then array['###','..#','###','#..','###'] else array['###','..#','.#.','.#.','.#.'] end;
      for j in 0..9 loop for i in 0..5 loop if substr(f[j/2+1], i/2+1, 1) = '#' then perform oyun.dvr_yaz(d, 49 + (k-1)*8 + i, 59 + j, 7, null); end if; end loop; end loop;
    end loop;
    insert into oyun.dvr_anlik values (d, clock_timestamp(), oyun.dvr_resim(d));
  end if;
end $i$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('buyuk_duvar', 'select oyun.dvr_tick()', 5, 2, 146, true) on conflict (adim) do nothing;
  end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'dvr\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'dvr\_%' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
