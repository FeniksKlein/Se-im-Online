-- 31.12.2026 · YILBAŞI KUTUSU (Ercan onayladı: 31.12 11.00 – 01.01 gece 24.00). Oyuncu bir kere açar, hediye sunucuda çekilir.
-- Hesap başına bir (yk_acan birincil anahtar), telefon başına bir (cihaz tekil dizin). Büyük ödüller sabit sayıda (yk_buyuk), yöneticiye ve moderatöre çıkmaz.
-- Kutu açıldıktan sonra kurulan hesap: yalnız kokina ve +1 kıdem. İstemci: www/yilbasi_kutusu.js (window.YBK)
create table if not exists oyun.yk_ayar(id boolean primary key default true check (id), acik boolean not null default true, bas timestamptz not null, bit timestamptz not null, check (bit > bas));
create table if not exists oyun.yk_odul(kod text primary key, ad text not null, tur text not null, deger numeric not null default 0, sans numeric not null check (sans > 0), sira int not null);
create table if not exists oyun.yk_buyuk(id int primary key, tutar numeric not null, sira int not null, en_gec timestamptz not null, user_id uuid references oyun.profiller(id) on delete set null, ad text, zaman timestamptz);
create table if not exists oyun.yk_acan(user_id uuid primary key references oyun.profiller(id) on delete cascade, cihaz text, no int, kod text, tur text, deger numeric, urun text, metin text, zaman timestamptz not null);
create unique index if not exists yk_acan_cihaz on oyun.yk_acan(cihaz) where cihaz is not null;
create table if not exists oyun.yk_cek(user_id uuid primary key references oyun.profiller(id) on delete cascade, verilen numeric not null default 0, kalan numeric not null default 0 check (kalan >= 0));
create sequence if not exists oyun.yk_no;

insert into oyun.yk_ayar(id, acik, bas, bit) values (true, true, '2026-12-31 11:00+03', '2027-01-02 00:00+03') on conflict (id) do nothing;
insert into oyun.yk_odul(kod, ad, tur, deger, sans, sira) values
  ('p25', '25.000 ₺', 'para', 25000, 30, 1), ('p50', '50.000 ₺', 'para', 50000, 6, 2), ('p100', '100.000 ₺', 'para', 100000, 1.5, 3),
  ('c25', '25.000 ₺ giyim ve makam çeki', 'cek', 25000, 22, 4), ('c50', '50.000 ₺ giyim ve makam çeki', 'cek', 50000, 8, 5), ('esya', 'Sürpriz makam eşyası', 'esya', 25000, 9, 6),
  ('k2', '+2 kıdem', 'kidem', 2, 9, 7), ('k3', '+3 kıdem', 'kidem', 3, 6, 8), ('k5', '+5 kıdem', 'kidem', 5, 3, 9),
  ('sansli', '2027''nin Şanslısı rozeti ve 25.000 ₺ çek', 'unvan', 25000, 2, 10), ('kart', '7 günlük Siyaset Kartı', 'kart', 7, 2, 11), ('ad', 'İsim değiştirme hakkı', 'jeton', 1, 1.25, 12) on conflict (kod) do nothing;
-- 1 kişiye 1 milyon, 4 kişiye 250 bin: kaçıncı kutudan çıkacağı rastgele; o sıraya gelinmezse en geç son günün akşamı rastgele bir anda.
insert into oyun.yk_buyuk(id, tutar, sira, en_gec)
  select g, case when g = 1 then 1000000 else 250000 end, 1 + floor(random() * 1300)::int, '2027-01-01 17:00+03'::timestamptz + random() * interval '6 hours' from generate_series(1, 5) g on conflict (id) do nothing;
-- Adın yanında çıkan rozet (satılmaz; magaza_rozetler 'rozet_%' haklarını paket adıyla gösterir)
insert into oyun.paketler(urun_id, ad, miktar, sira, tur, gun, hak, aciklama, aktif) values ('hediye_sansli_2027', '2027''nin Şanslısı Rozeti', 0, 999, 'kalici', 0, 'rozet_sansli27', 'Yılbaşı Kutusu''ndan çıktı. Satılmaz.', false) on conflict (urun_id) do nothing;

create or replace function oyun.yk_sonuc(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('kod', a.kod, 'tur', a.tur, 'deger', a.deger, 'urun', a.urun, 'metin', a.metin, 'zaman', a.zaman) from oyun.yk_acan a where a.user_id = u and a.kod is not null
$f$;

create or replace function public.yilbasi_kutu_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a oyun.yk_ayar; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.yk_ayar;
  if a.id is null or not a.acik or t >= a.bit then return jsonb_build_object('var', false); end if;
  return jsonb_build_object('var', true, 'basladi', t >= a.bas, 'bas', a.bas, 'bit', a.bit, 'yeni', p.olusturma >= a.bas, 'actim', oyun.yk_sonuc(p.id),
    'buyuk', (select jsonb_agg(jsonb_build_object('tutar', b.tutar, 'ad', b.ad) order by b.tutar desc, b.zaman nulls last) from oyun.yk_buyuk b),
    'oranlar', (select jsonb_agg(jsonb_build_object('ad', o.ad, 'sans', o.sans) order by o.sira) from oyun.yk_odul o));
end $f$;

create or replace function public.yilbasi_kutu_ac() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a oyun.yk_ayar; o oyun.yk_odul; b oyun.yk_buyuk; t timestamptz := oyun.simdi(); c text := oyun.son_cihaz(p.id);
  v_no int; r numeric; krk boolean; e record; m text; k text; tr text; d numeric; v_urun text; h oyun.hediye;
begin
  select * into a from oyun.yk_ayar;
  if a.id is null or not a.acik or t >= a.bit then raise exception 'Yılbaşı Kutusu''nun süresi doldu.'; end if;
  if t < a.bas then raise exception 'Yılbaşı Kutusu henüz açılmadı.'; end if;
  if oyun.yk_sonuc(p.id) is not null then return oyun.yk_sonuc(p.id) || jsonb_build_object('once', true); end if;
  if c is null then raise exception 'Telefonun tanınamadı. Oyunu tamamen kapatıp yeniden aç ve tekrar dene.'; end if;
  insert into oyun.yk_acan(user_id, cihaz, zaman) values (p.id, c, t) on conflict do nothing;
  if not found then
    if oyun.yk_sonuc(p.id) is not null then return oyun.yk_sonuc(p.id) || jsonb_build_object('once', true); end if;
    raise exception 'Bu telefondan Yılbaşı Kutusu zaten açıldı. Her telefondan bir kutu açılabilir.';
  end if;
  krk := exists (select 1 from oyun.krk x where x.user_id = p.id);

  if p.olusturma >= a.bas then k := 'yeni'; tr := 'kidem'; d := 1;
  else
    v_no := nextval('oyun.yk_no');
    if not coalesce(p.yonetici, false) and not exists (select 1 from oyun.moderatorler x where x.user_id = p.id) then
      select * into b from oyun.yk_buyuk x where x.zaman is null and (x.sira <= v_no or t >= x.en_gec) order by x.sira limit 1 for update skip locked;
    end if;
    if b.id is not null then k := 'buyuk'; tr := 'para'; d := b.tutar;
      update oyun.yk_buyuk set user_id = p.id, ad = oyun.m2_ad(p.id), zaman = t where id = b.id;
    else
      r := random()::numeric * (select sum(sans) from oyun.yk_odul);
      select q.kod, q.tur, q.deger into e from (select x.*, sum(x.sans) over (order by x.sira) ust from oyun.yk_odul x) q where q.ust > r order by q.sira limit 1;
      k := e.kod; tr := e.tur; d := e.deger;
    end if;
  end if;

  -- Karakteri olmayan çeki ve eşyayı kullanamaz: aynı değerde para
  if tr = 'esya' then
    if krk then select x.kod, x.ad into e from oyun.krk_oda_urun x where x.aktif and not x.ucretsiz and x.fiyat >= d and not exists (select 1 from oyun.krk_oda_esya y where y.user_id = p.id and y.urun = x.kod) order by random() limit 1; v_urun := e.kod; end if;
    if v_urun is null then tr := 'para'; end if;
  elsif tr = 'cek' and not krk then tr := 'para'; end if;

  if tr = 'para' then
    perform oyun.para_islem(p.id, d, case when k = 'buyuk' then 'yonetici' else 'odul' end, 'Yılbaşı Kutusu hediyesi', t);
    m := oyun.tl(d) || ' ₺ cüzdanına yattı.';
  elsif tr = 'kidem' then
    perform oyun.cuzdanim(p.id);
    perform set_config('oyun.kidem_ham', '1', true);
    update oyun.cuzdan set kidem = kidem + d where user_id = p.id;
    perform set_config('oyun.kidem_ham', '', true);
    m := 'Kıdemine ' || d::int || ' puan eklendi.';
  elsif tr = 'esya' then
    insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) values (p.id, v_urun, 0, t) on conflict do nothing;
    m := e.ad || ' makam odanın eşyalarına kondu.';
  elsif tr = 'kart' then
    insert into oyun.magaza_hesap(user_id, kart_bitis) values (p.id, t + make_interval(days => d::int))
      on conflict (user_id) do update set kart_bitis = greatest(coalesce(oyun.magaza_hesap.kart_bitis, t), t) + make_interval(days => d::int);
    m := d::int || ' günlük Siyaset Kartın başladı. Her gün Mağaza''dan günlük paranı al.';
  elsif tr = 'jeton' then
    insert into oyun.magaza_jeton(user_id, kod, adet) values (p.id, 'ad_degis', 1) on conflict (user_id, kod) do update set adet = oyun.magaza_jeton.adet + 1;
    m := 'Bir kez isim değiştirme hakkın var. Mağaza''dan kullanabilirsin.';
  elsif tr = 'unvan' then
    insert into oyun.oyuncu_hak(user_id, hak, kaynak, aktif, zaman) values (p.id, 'rozet_sansli27', 'hediye', true, t) on conflict (user_id, hak) do nothing;
    m := '“2027''nin Şanslısı” rozeti artık adının yanında.';
    if not krk then perform oyun.para_islem(p.id, d, 'odul', 'Yılbaşı Kutusu hediyesi', t); m := m || ' ' || oyun.tl(d) || ' ₺ de cüzdanına yattı.'; end if;
  end if;
  if tr = 'cek' or (tr = 'unvan' and krk) then
    insert into oyun.yk_cek(user_id, verilen, kalan) values (p.id, d, d) on conflict (user_id) do update set verilen = oyun.yk_cek.verilen + d, kalan = oyun.yk_cek.kalan + d;
    m := concat_ws(' ', m, oyun.tl(d) || ' ₺ çekin hazır. Giyin Kuşan mağazasında ödemende kendiliğinden düşer.');
  end if;

  -- Herkese verilecek kokina da kutudan çıkar; ayrıca 18.00 penceresi açılmaz
  select * into h from oyun.hediye where kod = 'yilbasi2027';
  if h.kod is not null then
    insert into oyun.hediye_alan(kod, user_id, zaman) values (h.kod, p.id, t) on conflict do nothing;
    if found and krk then insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) values (p.id, h.urun, 0, t) on conflict do nothing; end if;
  end if;

  update oyun.yk_acan set no = v_no, kod = k, tur = tr, deger = d, urun = v_urun, metin = m where user_id = p.id;
  perform oyun.bildir(p.id, 'Yılbaşı Kutun açıldı: ' || m, t);
  if k = 'buyuk' then perform oyun.olay('duyuru', format('%s, Yılbaşı Kutusu''ndan %s ₺ kazandı!', oyun.m2_ad(p.id), oyun.tl(d)), null::smallint, null::bigint, t); end if;
  return oyun.yk_sonuc(p.id) || jsonb_build_object('para', (select x.para from oyun.cuzdan x where x.user_id = p.id));
end $f$;

-- Çek: Giyin Kuşan alışverişinde önce çek, kalanı cüzdan öder
do $y$ begin
  perform oyun_yonetim.yama('public.krk_satin_al(jsonb,text[],numeric)', 'v_os int := 0; ist int;', 'v_os int := 0; v_cek numeric := 0; ist int;');
  perform oyun_yonetim.yama('public.krk_satin_al(jsonb,text[],numeric)',
    $a$if v_kt + v_ot > 0 then perform oyun.para_islem(p.id, -(v_kt + v_ot), 'alisveris', 'Giyin Kuşan alışverişi: ' || m, t); end if;$a$,
    $b$select least(c.kalan, v_kt + v_ot) into v_cek from oyun.yk_cek c where c.user_id = p.id for update; v_cek := coalesce(v_cek, 0); /*YK_CEK*/
  if v_cek > 0 then update oyun.yk_cek set kalan = kalan - v_cek where user_id = p.id; end if;
  if v_kt + v_ot - v_cek > 0 then perform oyun.para_islem(p.id, -(v_kt + v_ot - v_cek), 'alisveris', 'Giyin Kuşan alışverişi: ' || m || case when v_cek > 0 then ' (' || oyun.tl(v_cek) || ' ₺ hediye çeki düşüldü)' else '' end, t); end if;$b$);
  perform oyun_yonetim.yama('oyun.krk_ozet(uuid)', $a$'giy', g.giy, 'kod', g.kod, 'para',$a$, $b$'cek', coalesce((select y.kalan from oyun.yk_cek y where y.user_id = u), 0), 'giy', g.giy, 'kod', g.kod, 'para',$b$);
end $y$;

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['yk_ayar','yk_odul','yk_buyuk','yk_acan','yk_cek'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  revoke all on sequence oyun.yk_no from public, anon, authenticated;
  revoke all on function oyun.yk_sonuc(uuid) from public, anon, authenticated;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('yilbasi_kutu_durum','yilbasi_kutu_ac') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
end $g$;
