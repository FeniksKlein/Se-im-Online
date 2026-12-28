-- 29.12.2026 · AZINLIKTA KAL: iki seçenekten az kişinin seçtiği taraf kalır, çoğunluk elenir (Oyun Salonu'nun 18. oyunu; Ercan: "Yayına al hep aynı saat olsun oyun ve her 5 dk kala bildirim gitsin oyunculara")
-- Ekran: www/azinlik.js (window.AZK), lobi www/oyun_salonu.js. zz_20261229_okey.sql'den SONRA, listenin EN SONUNDA: salon_oyunlar, salon_sayilar ve push_konuya'yı yerinde yamalar.
-- Salon dosyalarından biri (tek_muhur, satranc, ikili_oyunlar, alti_oyun, okey) ya da push_acilis yeniden çalışırsa bu dosya da ardından çalıştırılmalı.
-- KALICI KURALLAR
--  1) Her gün 21.15'te bir oyun (azk_ayar.saat). Bekleme odası 21.00'de açılır, ilk sorunun süresi bitene kadar girilir. Seçim, yarışma ya da özel gün saati değiştirmez.
--  2) 21.10'da bütün oyunculara tek telefon bildirimi gider ("duyuru" konusu; duyuru bildirimini kapatan almaz). Yönetim duyurularının günlük bildirim sınırından yemez.
--  3) Soru 10 saniye açıktır, bu sürede seçim değiştirilebilir. Az kişinin seçtiği taraf kalır. Eşitlikte ve herkes aynı tarafı seçince kimse elenmez. Seçmeyen elenir.
--  4) 1 ya da 2 kişi kalınca oyun biter; 50.000 ₺ bölüşülür. 30. soruda hâlâ bitmediyse kalanlar bölüşür. Üst üste iki soruda hiç kimse seçmezse kazanan olmaz.
--  5) 10 kişiden az katılım olursa oyun yapılmaz (ödül verilmez). Bir cihazdan bir hesap girer (Tek Mühür'ün cihaz ölçüsü).
--  6) Sayılar süre bitmeden hiçbir çağrıyla dışarı verilmez.
--  7) Saniyelik zamanlayıcı YOK: süresi biten soruyu ilk soran telefon saydırır (azk_ilerle, kilitle bir kez); kimse yoksa dakikalık adım sayar.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{azinlik}' where not 'azinlik' = any(oyunlar);   Kapatma: update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'azinlik');   (kapalıyken oyun açılmaz, bildirim gitmez)
create table if not exists oyun.azk_ayar (
  id boolean primary key default true check (id), saat time not null default '21:15', oda_dk int not null default 15 check (oda_dk between 5 and 60), hatirlat_dk int not null default 5 check (hatirlat_dk between 1 and 30),
  sure int not null default 10 check (sure between 5 and 30), ara numeric not null default 8 check (ara between 6 and 20), odul numeric not null default 50000 check (odul >= 0), en_az int not null default 10 check (en_az >= 3), en_tur int not null default 30 check (en_tur between 10 and 60),
  min_surum text not null default '2026.12.29-3'
);
insert into oyun.azk_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.azk_soru (id int generated always as identity primary key, a text not null, b text not null, acik boolean not null default true, son timestamptz, unique (a, b));
insert into oyun.azk_soru(a, b) values
 ('Çay','Kahve'),('Deniz','Dağ'),('Kedi','Köpek'),('Yaz','Kış'),('Baklava','Künefe'),('Sabah','Gece'),('Simit','Poğaça'),('Lahmacun','Pide'),('Otobüs','Tren'),('Kitap','Film'),('Ayran','Şalgam'),('Yazı','Tura'),
 ('Köfte','Döner'),('Tatlı','Tuzlu'),('Kiraz','Çilek'),('Mantı','İskender'),('Fındık','Fıstık'),('Zeytin','Peynir'),('Balkon','Bahçe'),('Kaşık','Çatal'),('Karpuz','Kavun'),('Elma','Armut'),('Merdiven','Asansör'),('Ekmek','Pilav'),
 ('Limon','Portakal'),('Bal','Reçel'),('Menemen','Omlet'),('Sucuk','Pastırma'),('Yoğurt','Cacık'),('Dondurma','Sütlaç'),('Lokum','Helva'),('Turşu','Salata'),('Mısır','Kestane'),('Çorba','Makarna'),('Börek','Gözleme'),('Kumpir','Tantuni'),
 ('Uçak','Gemi'),('Bisiklet','Motosiklet'),('Çadır','Otel'),('Göl','Nehir'),('Orman','Çöl'),('Yağmur','Kar'),('Pazartesi','Cuma'),('İlkbahar','Sonbahar'),('Masa','Koltuk'),('Yastık','Yorgan'),('Perde','Halı'),('Şapka','Atkı'),
 ('Çorap','Eldiven'),('Terlik','Ayakkabı'),('Kalem','Silgi'),('Defter','Dosya'),('Mektup','Telefon'),('Radyo','Televizyon'),('Tiyatro','Sinema'),('Tavla','Satranç'),('Basketbol','Voleybol'),('Yüzme','Koşu'),('Saz','Gitar'),('Davul','Zurna'),
 ('Aslan','Kaplan'),('Kartal','Şahin'),('Penguen','Fok'),('Tavşan','Sincap'),('Arı','Kelebek'),('Gül','Papatya'),('Çınar','Zeytin ağacı'),('Altın','Gümüş'),('Anahtar','Kilit'),('Pencere','Kapı'),('Sol cep','Sağ cep'),('Tek','Çift')
on conflict do nothing;
create table if not exists oyun.azk_oyun (
  id int generated always as identity primary key, gun date not null unique, bas timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor','oyunda','bitti','iptal')),
  tur int not null default 1, kisi int, kalan int, odul numeric, pay numeric, kazanan uuid[] not null default '{}', hatirlat boolean not null default false, bitti timestamptz
);
create table if not exists oyun.azk_tur (
  oyun_id int not null references oyun.azk_oyun(id) on delete cascade, tur int not null, a text not null, b text not null, acilis timestamptz not null, kapanis timestamptz not null,
  sayildi boolean not null default false, na int, nb int, bos int, kim smallint check (kim in (0, 1)), kalan int, primary key (oyun_id, tur)
);
create table if not exists oyun.azk_kisi (
  oyun_id int not null references oyun.azk_oyun(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, elendi int, zaman timestamptz not null default clock_timestamp(), primary key (oyun_id, user_id)
);
create index if not exists azk_kisi_kisi on oyun.azk_kisi(user_id);
create index if not exists azk_kisi_kalan on oyun.azk_kisi(oyun_id) where elendi is null;
create table if not exists oyun.azk_secim (
  oyun_id int not null, tur int not null, user_id uuid not null, secim smallint not null check (secim in (0, 1)), primary key (oyun_id, tur, user_id), foreign key (oyun_id, user_id) references oyun.azk_kisi(oyun_id, user_id) on delete cascade
);
do $g$ declare r text; begin
  foreach r in array array['azk_ayar','azk_soru','azk_oyun','azk_tur','azk_kisi','azk_secim'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

create or replace function oyun.azk_acik() returns boolean language sql stable set search_path = '' as $f$ select coalesce((select acik and 'azinlik' = any(oyunlar) from oyun.kht_ayar where id), false) $f$;
create or replace function oyun.azk_gorur(u uuid) returns boolean language sql stable set search_path = '' as $f$ select oyun.azk_acik() or exists (select 1 from oyun.kht_deneme where user_id = u) $f$;
create or replace function oyun.azk_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin if not oyun.azk_gorur(p.id) then raise exception 'Azınlıkta Kal şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.azk_ad(u uuid) returns text language sql stable set search_path = '' as $f$ select coalesce((select coalesce(nullif(btrim(ad_soyad), ''), kad) from oyun.profiller where id = u), 'Ayrılan oyuncu') $f$;
-- Sıradaki soru: en eski sorulanlardan rastgele biri (aynı oyunda tekrar etmez)
create or replace function oyun.azk_soru_ac(p_oyun int, p_tur int, p_acilis timestamptz) returns void language plpgsql volatile set search_path = '' as $f$
declare s oyun.azk_soru; begin
  select * into s from (select * from oyun.azk_soru where acik order by son nulls first, random() limit 12) q order by random() limit 1;
  update oyun.azk_soru set son = clock_timestamp() where id = s.id;
  insert into oyun.azk_tur(oyun_id, tur, a, b, acilis, kapanis) select p_oyun, p_tur, s.a, s.b, p_acilis, p_acilis + make_interval(secs => a.sure) from oyun.azk_ayar a where a.id;
end $f$;

-- Oyunu bitirir: ödül, ilan, bildirim (bir kez; çağıran kilidi tutar)
create or replace function oyun.azk_bitir(p_oyun int) returns void language plpgsql volatile set search_path = '' as $f$
declare o oyun.azk_oyun; l uuid[]; n int; v_pay numeric := 0; v_odul numeric; t timestamptz := clock_timestamp(); u uuid; adlar text;
begin
  select * into o from oyun.azk_oyun where id = p_oyun for update; if o.durum in ('bitti','iptal') then return; end if;
  select coalesce(array_agg(user_id order by zaman), '{}') into l from oyun.azk_kisi where oyun_id = p_oyun and elendi is null; n := cardinality(l); v_odul := (select odul from oyun.azk_ayar where id);
  if n > 0 then v_pay := floor(v_odul / n); end if;
  update oyun.azk_oyun set durum = 'bitti', kalan = n, kazanan = l, odul = v_odul, pay = v_pay, bitti = t where id = p_oyun;
  if n = 0 then perform oyun.olay('duyuru', 'Azınlıkta Kal''da bu akşam kazanan çıkmadı. Yeni oyun yarın ' || to_char((select saat from oyun.azk_ayar where id), 'HH24.MI') || '''te.', null, null, t); return; end if;
  foreach u in array l loop
    if v_pay > 0 then perform oyun.para_islem(u, v_pay, 'odul', 'Azınlıkta Kal · sona kalan', t); end if;
    perform oyun.bildir(u, 'Azınlıkta Kal''da ' || case when n = 1 then 'sona bir tek sen kaldın!' else 'sona kalanlardansın!' end || case when v_pay > 0 then format(' %s ₺ ödül cüzdanına geçti.', oyun.tl(v_pay)) else '' end, t);
  end loop;
  select string_agg(oyun.azk_ad(x), ', ') into adlar from unnest(l[1:5]) x;
  perform oyun.olay('duyuru', format('Azınlıkta Kal''da %s oyuncudan sona %s: %s%s.', coalesce(o.kisi, n), case when n = 1 then 'kalan' else 'kalanlar' end, adlar, case when n > 5 then ' ve ' || (n - 5) || ' kişi' else '' end)
    || case when v_pay > 0 then case when n = 1 then format(' %s ₺ ödül kazandı.', oyun.tl(v_pay)) else format(' Kişi başı %s ₺ ödül kazandılar.', oyun.tl(v_pay)) end else '' end, null, null, t);
end $f$;

-- Süresi biten soruyu sayar, eler, sıradaki soruyu açar ya da oyunu bitirir. Kilit alınamazsa (sayım sürüyor ya da seçim yazılıyor) hiçbir şey yapmaz; soran telefon az sonra yeniden sorar.
-- enable_nestloop kapalı: yeni dolan tabloda istatistik yokken 1000 kişilik sayım 1 sn'yi buluyordu, böyle ~10 ms.
create or replace function oyun.azk_ilerle(p_oyun int) returns void language plpgsql volatile set search_path = '' set enable_nestloop = off as $f$
declare o oyun.azk_oyun; r oyun.azk_tur; a oyun.azk_ayar; t timestamptz; x int; y int; hep int; k smallint; n int; v_once int;
begin
  if not pg_try_advisory_xact_lock(hashtextextended('azk', p_oyun)) then return; end if;
  t := clock_timestamp(); select * into o from oyun.azk_oyun where id = p_oyun; if o.id is null or o.durum in ('bitti','iptal') then return; end if;
  select * into r from oyun.azk_tur where oyun_id = p_oyun and tur = o.tur; if r.sayildi or t < r.kapanis + interval '0.6 seconds' then return; end if;
  select * into a from oyun.azk_ayar where id;
  select count(*), count(*) filter (where s.secim = 0 and not coalesce(p.yasakli, false)), count(*) filter (where s.secim = 1 and not coalesce(p.yasakli, false)) into hep, x, y
    from oyun.azk_kisi q join oyun.profiller p on p.id = q.user_id left join oyun.azk_secim s on s.oyun_id = p_oyun and s.tur = r.tur and s.user_id = q.user_id where q.oyun_id = p_oyun and q.elendi is null;
  if r.tur = 1 and hep < a.en_az then
    update oyun.azk_tur set sayildi = true, na = x, nb = y, bos = hep - x - y, kalan = hep where oyun_id = p_oyun and tur = 1; update oyun.azk_oyun set durum = 'iptal', kisi = hep, kalan = hep, bitti = t where id = p_oyun; return;
  end if;
  if x + y > 0 then
    k := case when x = y or x = 0 or y = 0 then null when x < y then 0 else 1 end;
    update oyun.azk_kisi q set elendi = r.tur from (
        select w.user_id from oyun.azk_kisi w join oyun.profiller p on p.id = w.user_id left join oyun.azk_secim s on s.oyun_id = p_oyun and s.tur = r.tur and s.user_id = w.user_id
         where w.oyun_id = p_oyun and w.elendi is null and (s.secim is null or coalesce(p.yasakli, false) or s.secim <> k)) e
      where q.oyun_id = p_oyun and q.user_id = e.user_id;
  end if;
  select count(*) into n from oyun.azk_kisi where oyun_id = p_oyun and elendi is null;
  update oyun.azk_tur set sayildi = true, na = x, nb = y, bos = hep - x - y, kim = k, kalan = n where oyun_id = p_oyun and tur = r.tur;
  update oyun.azk_oyun set durum = 'oyunda', kisi = coalesce(kisi, hep), kalan = n where id = p_oyun;
  if x + y = 0 then
    select na + nb into v_once from oyun.azk_tur where oyun_id = p_oyun and tur = r.tur - 1;
    if v_once = 0 then update oyun.azk_kisi set elendi = r.tur where oyun_id = p_oyun and elendi is null; perform oyun.azk_bitir(p_oyun); return; end if;
  elsif n <= 2 or r.tur >= a.en_tur then perform oyun.azk_bitir(p_oyun); return; end if;
  perform oyun.azk_soru_ac(p_oyun, r.tur + 1, greatest(r.kapanis + make_interval(secs => a.ara), t + interval '6 seconds')); update oyun.azk_oyun set tur = r.tur + 1 where id = p_oyun;
end $f$;

-- Dakikalık adım: günün oyununu açar, 5 dakika kala bildirim gönderir, telefonsuz kalan oyunu yürütür
create or replace function oyun.azk_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare a oyun.azk_ayar; o oyun.azk_oyun; t timestamptz := clock_timestamp(); g date := (t at time zone 'Europe/Istanbul')::date; v_bas timestamptz; v_id int;
begin
  select * into a from oyun.azk_ayar where id; v_bas := (g + a.saat) at time zone 'Europe/Istanbul';
  for v_id in select id from oyun.azk_oyun where durum in ('bekliyor','oyunda') and bas <= t loop perform oyun.azk_ilerle(v_id); end loop;
  if not (oyun.azk_acik() or exists (select 1 from oyun.kht_deneme)) then return; end if;
  if t < v_bas - interval '30 seconds' and not exists (select 1 from oyun.azk_oyun where gun = g) then
    insert into oyun.azk_oyun(gun, bas) values (g, v_bas) on conflict do nothing returning id into v_id; if v_id is not null then perform oyun.azk_soru_ac(v_id, 1, v_bas); end if;
    delete from oyun.azk_oyun where gun < g - 60;
  end if;
  if not oyun.azk_acik() then return; end if;
  update oyun.azk_oyun set hatirlat = true where gun = g and durum = 'bekliyor' and not hatirlat and t >= bas - make_interval(mins => a.hatirlat_dk) - interval '3 seconds' and t < bas returning * into o;
  if o.id is not null and oyun.push_acik() then
    insert into oyun.push_kuyruk(konu, tur, baslik, govde, veri) values ('duyuru', 'oyun', 'Azınlıkta Kal ' || greatest(1, round(extract(epoch from o.bas - t) / 60))::int || ' dakika sonra başlıyor',
      format('Bekleme odası açık, yerini al. Az kişinin seçtiği tarafı bul, sona kal, %s ₺ kazan.', oyun.tl(a.odul)), '{"ekran":"salon","oyun":"azinlik"}');
  end if;
end $f$;

create or replace function oyun.azk_sayi() returns int language sql stable set search_path = '' as $f$
  select count(*)::int from oyun.azk_kisi k where k.oyun_id = (select id from oyun.azk_oyun where durum in ('bekliyor','oyunda') order by gun desc limit 1) $f$;
create or replace function oyun.azk_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('simdi', clock_timestamp(), 'saat', to_char(a.saat, 'HH24.MI'), 'odaSaat', to_char(a.saat - make_interval(mins => a.oda_dk), 'HH24.MI'), 'odul', a.odul, 'enAz', a.en_az, 'sure', a.sure,
      'sonraki', ((case when d.gun = b.g or b.t >= b.bas - interval '30 seconds' then b.g + 1 else b.g end) + a.saat) at time zone 'Europe/Istanbul',
      'oyun', case when d.id is not null then jsonb_build_object('id', d.id, 'durum', d.durum, 'bas', d.bas, 'oda', d.bas - make_interval(mins => a.oda_dk), 'tur', d.tur, 'kisi', coalesce(d.kisi, (select count(*) from oyun.azk_kisi where oyun_id = d.id)), 'kalan', d.kalan,
        'ben', (select jsonb_build_object('elendi', k.elendi) from oyun.azk_kisi k where k.oyun_id = d.id and k.user_id = u),
        'soru', case when d.durum in ('bekliyor','oyunda') and r.acilis < b.t + interval '60 seconds' then jsonb_build_object('tur', r.tur, 'a', r.a, 'b', r.b, 'acilis', r.acilis, 'kapanis', r.kapanis, 'secimim', (select secim from oyun.azk_secim s where s.oyun_id = d.id and s.tur = r.tur and s.user_id = u)) end,
        'onceki', (select jsonb_build_object('tur', q.tur, 'a', q.a, 'b', q.b, 'na', q.na, 'nb', q.nb, 'bos', q.bos, 'kim', q.kim, 'kalan', q.kalan, 'kapanis', q.kapanis, 'secimim', (select secim from oyun.azk_secim s where s.oyun_id = d.id and s.tur = q.tur and s.user_id = u))
            from oyun.azk_tur q where q.oyun_id = d.id and q.sayildi order by q.tur desc limit 1),
        'sonuc', case when d.durum = 'bitti' then jsonb_build_object('kisi', d.kisi, 'n', cardinality(d.kazanan), 'pay', d.pay, 'ben', u = any(d.kazanan), 'adlar', (select coalesce(jsonb_agg(oyun.azk_ad(x)), '[]') from unnest(d.kazanan[1:5]) x), 'benim', (select elendi from oyun.azk_kisi k where k.oyun_id = d.id and k.user_id = u)) end) end,
      'son', (select jsonb_build_object('id', s.id, 'gun', to_char(s.gun, 'DD.MM.YYYY'), 'kisi', s.kisi, 'n', cardinality(s.kazanan), 'pay', s.pay, 'ben', u = any(s.kazanan), 'adlar', (select coalesce(jsonb_agg(oyun.azk_ad(x)), '[]') from unnest(s.kazanan[1:5]) x))
          from oyun.azk_oyun s where s.durum = 'bitti' and cardinality(s.kazanan) > 0 order by s.gun desc limit 1))
    from oyun.azk_ayar a cross join lateral (select clock_timestamp() t, (clock_timestamp() at time zone 'Europe/Istanbul')::date g, ((clock_timestamp() at time zone 'Europe/Istanbul')::date + a.saat) at time zone 'Europe/Istanbul' bas) b
    left join lateral (select * from oyun.azk_oyun o where o.gun >= b.g or o.durum in ('bekliyor','oyunda') order by o.gun desc limit 1) d on true
    left join oyun.azk_tur r on r.oyun_id = d.id and r.tur = d.tur where a.id $f$;

create or replace function public.azk_durum() returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.azk_oyuncu(); v_id int;
begin
  select o.id into v_id from oyun.azk_oyun o join oyun.azk_tur r on r.oyun_id = o.id and r.tur = o.tur and not r.sayildi and r.kapanis + interval '0.6 seconds' <= clock_timestamp() where o.durum in ('bekliyor','oyunda') limit 1;
  if v_id is not null then perform oyun.azk_ilerle(v_id); end if;
  return oyun.azk_json(p.id);
end $f$;
create or replace function public.azk_gir(p_oyun int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.azk_oyuncu(); o oyun.azk_oyun; k timestamptz; t timestamptz := clock_timestamp(); benim text[]; r record; a oyun.azk_ayar;
begin
  select * into a from oyun.azk_ayar where id; select * into o from oyun.azk_oyun where id = p_oyun; select kapanis into k from oyun.azk_tur where oyun_id = p_oyun and tur = 1;
  if exists (select 1 from oyun.azk_kisi where oyun_id = p_oyun and user_id = p.id) then return oyun.azk_json(p.id); end if;
  if o.id is null or o.durum <> 'bekliyor' or k <= t then raise exception 'Bu akşamın oyunu başladı, artık girilemez. İzleyebilirsin.'; end if;
  if t < o.bas - make_interval(mins => a.oda_dk) then raise exception 'Bekleme odası %''de açılır.', to_char(a.saat - make_interval(mins => a.oda_dk), 'HH24.MI'); end if;
  if not exists (select 1 from oyun.hesap_onay h where h.user_id = p.id) then
    select array_agg(c) into benim from oyun.ye_cihazlar(p.id, t) c;
    if benim is not null then
      perform pg_advisory_xact_lock(hashtextextended('azk_gir', p_oyun));
      for r in select distinct y.user_id from oyun.oturumlar y join oyun.azk_kisi m on m.oyun_id = p_oyun and m.user_id = y.user_id where y.cihaz = any(benim) and y.user_id <> p.id loop
        if exists (select 1 from oyun.ye_cihazlar(r.user_id, t) c where c = any(benim)) then raise exception 'Bu cihazdan bu akşam başka bir hesap yerini aldı. Her cihazdan bir kişi oynar.'; end if;
      end loop;
    end if;
  end if;
  if clock_timestamp() >= k then raise exception 'Bu akşamın oyunu başladı, artık girilemez. İzleyebilirsin.'; end if;
  insert into oyun.azk_kisi(oyun_id, user_id) values (p_oyun, p.id) on conflict do nothing;
  return oyun.azk_json(p.id);
end $f$;
-- Seçim: süre bitene kadar değiştirilebilir (yarım saniye bağlantı payı). Sayımla çakışmasın diye paylaşımlı kilit.
create or replace function public.azk_sec(p_oyun int, p_tur int, p_secim int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.azk_oyuncu(); r oyun.azk_tur;
begin
  if p_secim is null or p_secim not in (0, 1) then raise exception 'Seçim okunamadı.'; end if;
  select * into r from oyun.azk_tur where oyun_id = p_oyun and tur = p_tur;
  if r.tur is null or clock_timestamp() < r.acilis - interval '1 second' then raise exception 'Bu soru henüz açılmadı.'; end if;
  if clock_timestamp() > r.kapanis + interval '0.5 seconds' then raise exception 'Süre doldu, seçimin sayılmadı.'; end if;
  perform pg_advisory_xact_lock_shared(hashtextextended('azk', p_oyun));
  if clock_timestamp() > r.kapanis + interval '0.5 seconds' or (select sayildi from oyun.azk_tur where oyun_id = p_oyun and tur = p_tur) then raise exception 'Süre doldu, seçimin sayılmadı.'; end if;
  if not exists (select 1 from oyun.azk_kisi where oyun_id = p_oyun and user_id = p.id and elendi is null) then raise exception 'Bu oyunda değilsin, izleyebilirsin.'; end if;
  insert into oyun.azk_secim(oyun_id, tur, user_id, secim) values (p_oyun, p_tur, p.id, p_secim) on conflict (oyun_id, tur, user_id) do update set secim = excluded.secim where azk_secim.secim <> excluded.secim;
  return jsonb_build_object('tur', p_tur, 'secim', p_secim);
end $f$;

-- ---------------------------------------------------------------- LOBİ VE BİLDİRİM (yerinde yama; yeniden çalışınca bir şey değişmez)
do $y$
declare d text; r record;
begin
  for r in select * from (values
    ('oyun.salon_oyunlar(uuid)', 'x not in (''satranc''', 'x not in (''azinlik'',''satranc'''),
    ('oyun.salon_oyunlar(uuid)', 'array(select a.oyun from oyun.yo_ayar a', 'case when oyun.azk_gorur(u) and oyun.istemci_en_az(u, (select min_surum from oyun.azk_ayar where id)) then ''{azinlik}''::text[] else ''{}''::text[] end || array(select a.oyun from oyun.yo_ayar a'),
    ('oyun.salon_sayilar()', 'jsonb_build_object(''satranc'',', 'jsonb_build_object(''azinlik'', oyun.azk_sayi(), ''satranc'','),
    ('oyun.push_konuya(text,text,text,text,jsonb)', 'and coalesce(kosul, konu) = k
          and olusturma > now() - interval ''24 hours'')', 'and coalesce(kosul, konu) = k and coalesce(push_kuyruk.tur, '''') <> ''oyun''
          and olusturma > now() - interval ''24 hours'')')
  ) t(f, eski, yeni) loop
    if to_regprocedure(r.f) is null then continue; end if;
    d := pg_get_functiondef(r.f::regprocedure); continue when position(r.yeni in d) > 0;
    if position(r.eski in d) = 0 then raise exception 'YAMA TUTMADI: % › %', r.f, left(r.eski, 60); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $y$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('azinlikta_kal', 'select oyun.azk_tick()', 1, 0, 9, true) on conflict (adim) do nothing;
  end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'azk\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'azk\_%' or p.proname in ('salon_sayilar','salon_oyunlar')) loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
