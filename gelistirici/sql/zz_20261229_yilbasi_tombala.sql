-- 29.12.2026 · YILBAŞI TOMBALASI: 31 Aralık gecesi iki tur, bedava kart (Oyun Salonu; Ercan: "Ekle")
-- Ekran: www/tombala.js (window.TMB), lobi: www/oyun_salonu.js. zz_20261229_azinlikta_kal.sql'den SONRA, listenin EN SONUNDA çalışır (salon_oyunlar, salon_sayilar ve rozetler'i yerinde yamalar).
-- KALICI KURALLAR
--  1) Kart hep bedavadır, turda kişi başı bir tanedir; ek kart hiçbir şekilde satılmaz. Ödül PARA DEĞİLDİR ve mağazada satılmaz (kumar tartışması çıkmasın diye; Ercan'la konuşuldu).
--  2) Ödüller: birinci çinko → kar küresi, ikinci çinko → ışıklı çam (makam odası eşyası), tombala → "2027 Tombala Şampiyonu" rozeti; kart alan herkes → "Yılbaşı 2027" rozeti.
--     Aynı sayıda tamamlayan herkes ödülü alır. Karakteri olmayanın eşyası bekler, karakterini oluşturunca odasına gelir (tmb_krk tetikleyicisi).
--  3) Sayı sırası ancak kart dağıtımı KAPANINCA üretilir; o ana kadar hiçbir yerde yoktur. Çekilmemiş sayı, kazananın kim olacağı ve turun ne zaman biteceği hiçbir çağrıyla dışarı verilmez.
--  4) Oyuncunun ekranda olması gerekmez: sonuç sunucuda hesaplanır, bağlantı kopsa da hak yanmaz.
--  5) Bir cihazdan turda bir hesap oynar (Tek Mühür'le aynı ölçü; yönetimin onayladığı ortak cihazlar serbest). Engelli hesabın kartı sayılmaz.
-- Açma: update oyun.tmb_ayar set acik = true;   Kapatma: update oyun.tmb_ayar set acik = false;   (kapalıyken yalnız kht_deneme listesi görür)
create table if not exists oyun.tmb_ayar (id boolean primary key default true check (id), acik boolean not null default false, min_surum text not null default '2026.12.29-5',
  ara_sn int not null default 30 check (ara_sn between 2 and 120), goster_sn int not null default 16 check (goster_sn between 0 and 60), gorunur_bit timestamptz not null default '2027-01-02 00:00+03');
insert into oyun.tmb_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.tmb_tur (
  id int primary key, ad text not null, dagitim timestamptz not null, kapanis timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor','cekiliyor','bitti')),
  bas timestamptz, ara int, sira int[], z int[], tek int[], kaz jsonb, kisi int not null default 0, odul int not null default 0, check (dagitim < kapanis)
);
create table if not exists oyun.tmb_kart (
  tur_id int not null references oyun.tmb_tur(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade,
  kart int[] not null check (array_length(kart, 1) = 27), zaman timestamptz not null default clock_timestamp(), primary key (tur_id, user_id)
);
create index if not exists tmb_kart_kisi on oyun.tmb_kart(user_id);
create table if not exists oyun.tmb_odul (
  user_id uuid not null references oyun.profiller(id) on delete cascade, kod text not null check (kod in ('katilim','ust_karkure','yer_cam','sampiyon')), tur_id int not null, zaman timestamptz not null default clock_timestamp(), primary key (user_id, kod)
);
-- İkinci turun kartı, birinci çekiliş başlarken açılır: birinci tura yetişemeyen hemen ikincinin kartını alır.
insert into oyun.tmb_tur(id, ad, dagitim, kapanis) values (1, 'Birinci tur', '2026-12-31 12:00+03', '2026-12-31 22:30+03'), (2, 'İkinci tur', '2026-12-31 22:30+03', '2026-12-31 23:15+03') on conflict (id) do nothing;
-- Satışta olmayan (aktif=false) iki oda eşyası: mağazada görünmez, satın alınamaz, kazanan odasına koyar.
insert into oyun.krk_oda_urun(kod, ad, yer, fiyat, aciklama, ucretsiz, yeni, sira, aktif) values
  ('ust_karkure', 'Kar küresi 2027', 'masa_sag', 0, 'Yılbaşı tombalasında birinci çinko yapanlara verildi. Satılmaz.', false, false, 90, false),
  ('yer_cam', 'Işıklı yılbaşı çamı', 'yer', 0, 'Yılbaşı tombalasında ikinci çinko yapanlara verildi. Satılmaz.', false, false, 91, false)
  on conflict (kod) do nothing;
do $g$ declare r text; begin
  foreach r in array array['tmb_ayar','tmb_tur','tmb_kart','tmb_odul'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

create or replace function oyun.tmb_gorur(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select coalesce((select (a.acik or exists (select 1 from oyun.kht_deneme where user_id = u)) and clock_timestamp() < a.gorunur_bit and oyun.istemci_en_az(u, a.min_surum) from oyun.tmb_ayar a where a.id), false) $f$;
create or replace function oyun.tmb_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin if not oyun.tmb_gorur(p.id) then raise exception 'Yılbaşı Tombalası şu an kapalı.'; end if; return p; end $f$;
-- Klasik kart: 3 sıra x 9 sütun (0 = boş), her sırada 5 sayı; 1. sütun 1-9, son sütun 80-90, boş sütun yok, sütunda sayılar yukarıdan aşağı büyür.
create or replace function oyun.tmb_kart_uret() returns int[] language plpgsql volatile set search_path = '' as $f$
declare k int[]; s int[]; c int; r int; n int; h int[]; i int; a int; b int;
begin
  loop
    k := array_fill(0, array[27]);
    for r in 0..2 loop
      for c in select x from generate_series(1, 9) x order by random() limit 5 loop k[r * 9 + c] := 1; end loop;
    end loop;
    s := null;
    for c in 1..9 loop
      n := k[c] + k[9 + c] + k[18 + c]; exit when n = 0;
      a := case c when 1 then 1 else (c - 1) * 10 end; b := case c when 9 then 90 else c * 10 - 1 end;
      select array_agg(x order by x) into h from (select x from generate_series(a, b) x order by random() limit n) q; i := 0;
      for r in 0..2 loop if k[r * 9 + c] = 1 then i := i + 1; k[r * 9 + c] := h[i]; end if; end loop;
      if c = 9 then s := k; end if;
    end loop;
    if s is not null then return s; end if;
  end loop;
end $f$;
create or replace function oyun.tmb_ver(u uuid, p_kod text, p_tur int) returns void language plpgsql volatile set search_path = '' as $f$
begin
  insert into oyun.tmb_odul(user_id, kod, tur_id) values (u, p_kod, p_tur) on conflict do nothing;
  if p_kod in ('ust_karkure','yer_cam') and exists (select 1 from oyun.krk where user_id = u) then
    insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) values (u, p_kod, 0, clock_timestamp()) on conflict do nothing;
  end if;
end $f$;
create or replace function oyun.tmb_krk() returns trigger language plpgsql set search_path = '' as $f$
begin
  insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) select new.user_id, o.kod, 0, clock_timestamp() from oyun.tmb_odul o where o.user_id = new.user_id and o.kod in ('ust_karkure','yer_cam') on conflict do nothing;
  return null;
end $f$;
drop trigger if exists tmb_krk on oyun.krk;
create trigger tmb_krk after insert on oyun.krk for each row execute function oyun.tmb_krk();
-- Şu an kaç sayı çekilmiş (tombala çıkınca durur)
create or replace function oyun.tmb_n(d oyun.tmb_tur) returns int language sql stable set search_path = '' as $f$
  select case when d.bas is null or clock_timestamp() < d.bas then 0 else least(d.z[3], floor(extract(epoch from clock_timestamp() - d.bas) / d.ara)::int + 1) end $f$;

-- Dağıtım kapanınca: sayı sırası üretilir, bütün turun sonucu bir kez hesaplanır ve gizli durur.
create or replace function oyun.tmb_baslat(p_tur int) returns void language plpgsql volatile set search_path = '' as $f$
declare a oyun.tmb_ayar; v_s int[]; v_y int[]; v_z int[]; v_k jsonb; v_t int[]; n int;
begin
  select * into a from oyun.tmb_ayar where id;
  select count(*) into n from oyun.tmb_kart k join oyun.profiller p on p.id = k.user_id and not coalesce(p.yasakli, false) where k.tur_id = p_tur;
  if n = 0 then update oyun.tmb_tur set durum = 'bitti', kisi = 0, odul = 3 where id = p_tur; return; end if;
  select array_agg(x order by gen_random_uuid()) into v_s from generate_series(1, 90) x;
  select array_agg(o order by x) into v_y from unnest(v_s) with ordinality q(x, o);   -- v_y[sayı] = kaçıncı çekilişte çıkacağı
  create temp table if not exists tmb_g (u uuid, r int, m int, s2 int, sn int) on commit drop; truncate tmb_g;
  -- her kartın her sırası: son sayısı kaçıncıda (m), sondan bir önceki kaçıncıda (s2); sn = kartta kaçıncı tamamlanan sıra
  insert into tmb_g select u, r, m, s2, row_number() over (partition by u order by m) from (
    select k.user_id u, (e.o - 1) / 9 r, max(v_y[e.x]) m, (array_agg(v_y[e.x] order by v_y[e.x] desc))[2] s2
      from oyun.tmb_kart k join oyun.profiller p on p.id = k.user_id and not coalesce(p.yasakli, false) cross join lateral unnest(k.kart) with ordinality e(x, o)
     where k.tur_id = p_tur and e.x > 0 group by 1, 2) q;
  select array_agg(m order by sn) into v_z from (select sn, min(m) m from tmb_g group by sn) q;
  select jsonb_agg(jsonb_build_object('n', q.n, 'ad', q.ad, 'u', q.u) order by q.sn) into v_k from (
    select g.sn, count(*) n, to_jsonb((array_agg(coalesce(nullif(btrim(p.ad_soyad), ''), p.kad) order by k.zaman))[1:6]) ad, to_jsonb(array_agg(g.u)) u
      from tmb_g g join oyun.profiller p on p.id = g.u join oyun.tmb_kart k on k.tur_id = p_tur and k.user_id = g.u where g.m = v_z[g.sn] group by g.sn) q;
  -- tek[i]: i. sayıdan sonra sıradaki ödüle tek sayısı kalan kişi. Birinci: herhangi bir sırası tek sayıya kalan. İkinci: bir sırası dolu, başka sırası tek kalan. Tombala: iki sırası dolu, sonuncusu tek kalan.
  select array_agg((select count(distinct g.u) from tmb_g g where g.s2 <= i and i < g.m and
      case when i < v_z[1] then true when i < v_z[2] then exists (select 1 from tmb_g d where d.u = g.u and d.m <= i) when i < v_z[3] then g.sn = 3 and exists (select 1 from tmb_g d where d.u = g.u and d.sn = 2 and d.m <= i) else false end) order by i)
    into v_t from generate_series(1, v_z[3]) i;
  update oyun.tmb_tur set durum = 'cekiliyor', bas = clock_timestamp() + interval '15 seconds', ara = a.ara_sn, sira = v_s, z = v_z, kaz = v_k, tek = v_t, kisi = n where id = p_tur;
end $f$;
create or replace function oyun.tmb_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare d oyun.tmb_tur; t timestamptz := clock_timestamp(); q int; v uuid; k jsonb; v_kod text; v_ne text; v_ad text;
begin
  if not exists (select 1 from oyun.tmb_tur where durum = 'cekiliyor' or (durum = 'bekliyor' and kapanis <= t)) then return; end if;
  if not pg_try_advisory_xact_lock(hashtextextended('tmb', 0)) then return; end if;
  select * into d from oyun.tmb_tur where durum = 'cekiliyor' order by id limit 1;
  if d.id is null then
    select * into d from oyun.tmb_tur where durum = 'bekliyor' and kapanis <= t order by id limit 1; if d.id is null then return; end if;
    perform 1 from oyun.tmb_tur where id = d.id for update;   -- yarıda kalan kart alma bitsin (tmb_kart_al aynı satırı paylaşımlı kilitler)
    perform oyun.tmb_baslat(d.id); return;
  end if;
  -- Ödüller, sayı ekranlarda göründükten sonra verilir
  while d.odul < 3 and d.bas + make_interval(secs => (d.z[d.odul + 1] - 1) * d.ara + (select goster_sn from oyun.tmb_ayar where id)) <= t loop
    q := d.odul + 1; k := d.kaz -> (q - 1); v_kod := (array['ust_karkure','yer_cam','sampiyon'])[q]; v_ne := (array['birinci çinkoyu','ikinci çinkoyu','tombalayı'])[q];
    for v in select x::uuid from jsonb_array_elements_text(k -> 'u') x join oyun.profiller p on p.id = x::uuid loop
      perform oyun.tmb_ver(v, v_kod, d.id);
      perform oyun.bildir(v, format('Yılbaşı Tombalası''nda %s sen yaptın! ', v_ne) || case q when 3 then '2027 Tombala Şampiyonu rozetin profiline işlendi.'
        else (case q when 1 then 'Kar küresi' else 'Işıklı yılbaşı çamı' end) || case when exists (select 1 from oyun.krk where user_id = v) then ' makam odana gönderildi. Odanı döşe ekranından yerine koyabilirsin.' else ' seni bekliyor. Karakterini oluşturunca makam odana gelecek.' end end, t);
    end loop;
    select string_agg(x, ', ' order by o) into v_ad from jsonb_array_elements_text(k -> 'ad') with ordinality e(x, o) where o <= 3;
    perform oyun.olay('duyuru', format('Yılbaşı Tombalası, %s: %s yapan%s %s%s.', lower(replace(d.ad, 'İ', 'i')), v_ne, case when (k ->> 'n')::int > 1 then 'lar' else '' end, v_ad, case when (k ->> 'n')::int > 3 then format(' ve %s kişi daha', (k ->> 'n')::int - 3) else '' end), null, null, t);
    d.odul := q; update oyun.tmb_tur set odul = q, durum = case when q = 3 then 'bitti' else durum end where id = d.id;
  end loop;
end $f$;

-- Herkese ortak çekiliş bilgisi: yalnız çekilmiş sayılar ve çıkmış ödüller. sn = ilk sayıya kalan (eksi ise geçen) saniye; goster = sayının ekranda görüneceği gecikme.
create or replace function oyun.tmb_cekilis_json(d oyun.tmb_tur) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('tur', d.id, 'durum', d.durum, 'n', n, 'sira', to_jsonb(d.sira[1:n]), 'tek', to_jsonb(d.tek[1:n]), 'kisi', d.kisi, 'ara', d.ara, 'goster', (select goster_sn from oyun.tmb_ayar where id), 'sn', round(extract(epoch from d.bas - clock_timestamp())::numeric, 2),
    'z', coalesce((select jsonb_agg(x order by o) from unnest(d.z) with ordinality e(x, o) where x <= n), '[]'::jsonb),
    'kaz', coalesce((select jsonb_agg((x - 'u') order by o) from jsonb_array_elements(d.kaz) with ordinality e(x, o) where d.z[o] <= n), '[]'::jsonb))
    from (select oyun.tmb_n(d) n) q $f$;
create or replace function oyun.tmb_say(p_tur int) returns int language sql stable set search_path = '' as $f$ select count(*)::int from oyun.tmb_kart where tur_id = p_tur $f$;
create or replace function oyun.tmb_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('turlar', (select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad, 'durum', d.durum, 'saat', to_char(d.kapanis at time zone 'Europe/Istanbul', 'HH24.MI'), 'dag', to_char(d.dagitim at time zone 'Europe/Istanbul', 'HH24.MI'),
      'gun', (d.kapanis at time zone 'Europe/Istanbul')::date - (clock_timestamp() at time zone 'Europe/Istanbul')::date,
      'dag_sn', ceil(extract(epoch from d.dagitim - clock_timestamp()))::int, 'sn', ceil(extract(epoch from d.kapanis - clock_timestamp()))::int, 'kisi', case when d.durum = 'bekliyor' then oyun.tmb_say(d.id) else d.kisi end, 'kart', (select to_jsonb(k.kart) from oyun.tmb_kart k where k.tur_id = d.id and k.user_id = u)) order by d.id) from oyun.tmb_tur d),
    'cekilis', (select oyun.tmb_cekilis_json(d) from oyun.tmb_tur d where d.durum <> 'bekliyor' order by d.id desc limit 1), 'karakter', exists (select 1 from oyun.krk where user_id = u), 'odul', coalesce((select jsonb_agg(kod) from oyun.tmb_odul where user_id = u), '[]'::jsonb)) $f$;
create or replace function public.tmb_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.tmb_oyuncu(); begin return oyun.tmb_json(p.id); end $f$;
-- Çekiliş sürerken her sayıda sorulan hafif çağrı: tek satır okur
create or replace function public.tmb_cekilis(p_tur int) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare d oyun.tmb_tur;
begin
  if auth.uid() is null then raise exception 'Oturum gerekli'; end if;
  select * into d from oyun.tmb_tur where id = p_tur and durum <> 'bekliyor'; if d.id is null then return null; end if; return oyun.tmb_cekilis_json(d);
end $f$;
create or replace function public.tmb_kart_al(p_tur int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.tmb_oyuncu(); d oyun.tmb_tur; t timestamptz := clock_timestamp(); benim text[]; r record;
begin
  select * into d from oyun.tmb_tur where id = p_tur for share;
  if d.id is null then raise exception 'Tur bulunamadı.'; end if;
  if exists (select 1 from oyun.tmb_kart where tur_id = d.id and user_id = p.id) then return oyun.tmb_json(p.id); end if;
  if t < d.dagitim then raise exception 'Kartlar % dağıtılmaya başlayacak.', to_char(d.dagitim at time zone 'Europe/Istanbul', 'DD.MM "günü saat" HH24.MI''"den itibaren"'); end if;
  if d.durum <> 'bekliyor' or clock_timestamp() >= d.kapanis then raise exception 'Bu turun kartları dağıtıldı, çekiliş başladı.'; end if;
  if not exists (select 1 from oyun.hesap_onay h where h.user_id = p.id) then
    select array_agg(c) into benim from oyun.ye_cihazlar(p.id, t) c;
    if benim is not null then
      for r in select distinct y.user_id from oyun.oturumlar y join oyun.tmb_kart m on m.tur_id = d.id and m.user_id = y.user_id where y.cihaz = any(benim) and y.user_id <> p.id loop
        if exists (select 1 from oyun.ye_cihazlar(r.user_id, t) c where c = any(benim)) then raise exception 'Bu cihazdan bu tur için başka bir hesapla kart alındı. Her cihaza bir kart verilir.'; end if;
      end loop;
    end if;
  end if;
  insert into oyun.tmb_kart(tur_id, user_id, kart) values (d.id, p.id, oyun.tmb_kart_uret()) on conflict do nothing;
  perform oyun.tmb_ver(p.id, 'katilim', d.id);
  return oyun.tmb_json(p.id);
end $f$;

-- Rozetler: profildeki rozet listesine eklenir
create or replace function oyun.tmb_rozet_liste(u uuid) returns setof jsonb language sql stable security definer set search_path = '' as $f$
  select case o.kod when 'sampiyon' then jsonb_build_object('sira', '199', 'ad', '2027 Tombala Şampiyonu', 'aciklama', 'Yılbaşı gecesi tombala yaptı') else jsonb_build_object('sira', '200', 'ad', 'Yılbaşı 2027', 'aciklama', 'Yeni yıla oyunda, tombala kartıyla girdi') end
    from oyun.tmb_odul o where o.user_id = u and o.kod in ('sampiyon','katilim') $f$;
do $y$ declare f text; g text; begin
  f := pg_get_functiondef('oyun.rozetler(uuid)'::regprocedure);
  if f not like '%tmb_rozet_liste%' then
    g := replace(f, 'union all select hr from oyun.hayir_rozet_liste(u) hr', 'union all select hr from oyun.hayir_rozet_liste(u) hr union all select tr from oyun.tmb_rozet_liste(u) tr');
    if g = f then raise exception 'rozetler yaması tutmadı'; end if; execute g;
  end if;
  f := pg_get_functiondef('oyun.salon_oyunlar(uuid)'::regprocedure);
  if f not like '%tmb_gorur%' then
    g := regexp_replace(f, 'AS (\$function\$)(.*)(\$function\$)', E'AS \\1 select (q.l) || case when oyun.tmb_gorur(u) then ''{tombala}''::text[] else ''{}''::text[] end from (\\2) q(l) \\3');
    if g = f then raise exception 'salon_oyunlar yaması tutmadı'; end if; execute g;
  end if;
  f := pg_get_functiondef('oyun.salon_sayilar()'::regprocedure);
  if f not like '%tmb_say%' then
    g := regexp_replace(f, 'AS (\$function\$)(.*)(\$function\$)', E'AS \\1 select (q.l) || jsonb_build_object(''tombala'', coalesce((select case when d.durum = ''bekliyor'' then oyun.tmb_say(d.id) else d.kisi end from oyun.tmb_tur d where d.durum <> ''bitti'' order by d.id limit 1), 0)) from (\\2) q(l) \\3');
    if g = f then raise exception 'salon_sayilar yaması tutmadı'; end if; execute g;
  end if;
end $y$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('yilbasi_tombala', 'select oyun.tmb_tick()', 1, 0, 1, true) on conflict (adim) do nothing;
  end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'tmb\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'tmb\_%' or p.proname in ('salon_sayilar','salon_oyunlar','rozetler')) loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
