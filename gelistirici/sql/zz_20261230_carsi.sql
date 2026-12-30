-- 30.12.2026 · ÇARŞI: fotoğraflı ürün vitrini, oyuncu mağazaları, sepetle alım, araç alımı (Ercan: "mağazalar listesinde gezerken tek tek girer, fiyat karşılaştırır, stoğa göre girip alıp çıkar" · "Yayına al")
-- Ekran: www/carsi.js (window.CRS). Görseller docs/urun/ (Pages'ten; çizim kaynağı gelistirici/urun/).
-- VAR OLAN HİÇBİR İŞLEVİ DEĞİŞTİRMEZ. Mal alımı oyun.eko_urun_toptan'ı, sistem toptancısı npc_isletme_islem'i, altın/döviz meslek_ticaret'i kullanır (son ikisini ekran doğrudan çağırır).
-- cicekci'den SONRA çalışır (oyun.ck_ayni_cihaz).
-- KALICI KURALLAR
--  1) İşletme yalnız kendi alanındaki ürünü alır (katalog.kullanim = mağaza kategorisi).
--  2) Ortağı olduğun ya da aynı cihazdan yönetilen mağazadan Çarşı'da alışveriş yapılmaz. Kendi fabrikandan mal aktarmak Üretim ve Ticaret ekranında eskisi gibi sürer.
--  3) Bir ürün hiçbir fabrikada yoksa Devlet Toptancısı satar: fiyat = maliyet + (önerilen - maliyet) x %80; dükkân başına ürün başına günde crs_ayar.toptan_gun adet. Maliyetin üstü Hazine'ye.
--  4) Stok geri verme her zaman zarardır: maliyetin (en çok katalog maliyetinin / bugünkü piyasa alışının) yarısı.
--  5) Araç: kişi başı en çok crs_ayar.arac_en_cok. Geri satılmaz, oy/kıdem/güç kazandırmaz. Galerinin vergisi NPC satışıyla aynı hesaplanır.
-- Açma/kapama: Canlı Oyun Yönetimi › "Çarşı" ya da update oyun.uzaktan_modul_ayar set acik = true|false where kod = 'carsi';   (kapalıyken yalnız yöneticiler görür)
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('carsi', 'Çarşı', false, 'Fotoğraflı ürünler, oyuncu mağazaları, fiyat karşılaştırma ve araç alımı. Kapatılınca Çarşı görünmez; stoklar, şirketler ve alınan araçlar silinmez.') on conflict (kod) do nothing;
create table if not exists oyun.crs_ayar (id boolean primary key default true check (id), toptan_oran numeric not null default .80 check (toptan_oran between .5 and 1.2), toptan_gun int not null default 200 check (toptan_gun > 0), iade_oran numeric not null default .50 check (iade_oran between 0 and .7), arac_en_cok int not null default 3 check (arac_en_cok > 0));
insert into oyun.crs_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.crs_toptan_gun (sirket_id bigint not null references oyun.sirketler(id) on delete cascade, urun text not null, gun date not null, adet int not null default 0, primary key (sirket_id, urun, gun));
create table if not exists oyun.crs_arac (id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, sirket_id bigint references oyun.sirketler(id) on delete set null, tip smallint not null default 0 check (tip between 0 and 2), fiyat numeric not null, zaman timestamptz not null);
create index if not exists crs_arac_kisi on oyun.crs_arac(user_id, id desc);
create index if not exists crs_arac_sirket on oyun.crs_arac(sirket_id) where sirket_id is not null;

create or replace function oyun.crs_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin if p.id is null then raise exception 'Giriş yapmalısın.'; end if; if not coalesce(p.yonetici, false) and not oyun.uzaktan_modul_acik('carsi') then raise exception 'Çarşı şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.crs_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)) from oyun.profiller p where p.id = u $f$;
-- Ürün hiçbir faal fabrikada satılık değilse Devlet Toptancısı'nın fiyatı, varsa null
create or replace function oyun.crs_toptan_fiyat(p_urun text) returns numeric language sql stable set search_path = '' as $f$
  select round(k.maliyet + (k.onerilen_satis - k.maliyet) * a.toptan_oran) from oyun.eko_urun_katalog k, oyun.crs_ayar a where k.kod = p_urun and k.aktif
    and not exists (select 1 from oyun.eko_urun_stok x join oyun.eko_isletmeler e on e.sirket_id = x.sirket_id and e.tur = 'fabrika' join oyun.sirketler s on s.id = x.sirket_id and s.aktif where x.urun = k.kod and x.adet > 0 and x.satis_fiyati > 0) $f$;
create or replace function oyun.crs_yasak(p_satici bigint, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_satici and o.user_id = u) or oyun.sirket_yonetici_mi(p_satici, u) or coalesce(oyun.ck_ayni_cihaz(oyun.sirket_karar_sahibi(p_satici), u), false) $f$;
-- Herkese aynı olan bölüm: 20 saniye önbellek
create or replace function oyun.crs_ortak() returns jsonb language plpgsql volatile set search_path = '' as $f$
declare v jsonb;
begin
  select veri into v from oyun.genel_onbellek where anahtar = 'crs_vitrin' and bitis > clock_timestamp(); if v is not null then return v; end if;
  select jsonb_build_object(
    'u', (select jsonb_object_agg(k.kod, jsonb_build_array(k.ad, k.grup, k.kullanim, k.maliyet, k.onerilen_satis)) from oyun.eko_urun_katalog k where k.aktif),
    'n', (select jsonb_object_agg(k.kod, jsonb_build_array(k.ad, k.sektor)) from oyun.npc_urun_katalog k),
    'm', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'ad', q.ad, 'il', q.il, 'kisi', oyun.crs_kisi(oyun.sirket_karar_sahibi(q.id)), 'u', q.u) order by q.n desc, q.id) from (
        select s.id, s.ad, i.ad il, count(*) n, jsonb_object_agg(x.urun, jsonb_build_array(x.satis_fiyati, x.adet)) u from oyun.eko_urun_stok x join oyun.eko_isletmeler e on e.sirket_id = x.sirket_id and e.tur = 'fabrika' join oyun.sirketler s on s.id = x.sirket_id and s.aktif
          join oyun.eko_urun_katalog k on k.kod = x.urun and k.aktif join oyun.iller i on i.id = e.il_id where x.adet > 0 and x.satis_fiyati > 0 group by s.id, s.ad, i.ad) q), '[]'),
    'h', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'ad', q.ad, 'il', q.il, 'sek', q.sektor, 'kisi', oyun.crs_kisi(oyun.sirket_karar_sahibi(q.id)), 'u', q.u) order by q.n desc, q.id) from (
        select s.id, s.ad, s.sektor, i.ad il, sum(x.adet) n, jsonb_object_agg(x.urun, jsonb_build_array(x.satis_fiyati, x.adet)) u from oyun.npc_stok x join oyun.sirketler s on s.id = x.sirket_id and s.aktif join oyun.npc_urun_katalog k on k.kod = x.urun and k.sektor = s.sektor
          join oyun.pazar_sirket ps on ps.sirket_id = s.id join oyun.iller i on i.id = ps.il_id where x.adet > 0 and x.satis_fiyati > 0 group by s.id, s.ad, s.sektor, i.ad) q), '[]'),
    'k', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad, 'tur', d.tur, 'il', i.ad, 'kisi', oyun.crs_kisi(d.sahibi), 'u', (select coalesce(jsonb_object_agg(r.kod, jsonb_build_array(round(r.fiyat * (1 + d.makas / 100) * (1 + d.komisyon_orani / 100), 2), coalesce(st.miktar, 0), round(r.fiyat * (1 - d.makas / 100) * (1 - d.komisyon_orani / 100), 2))), '{}')
          from oyun.meslek_kur r left join oyun.meslek_stok st on st.dukkan_id = d.id and st.kod = r.kod where (d.tur = 'kuyumcu') = (r.kod = 'ALTIN'))) order by d.makas + d.komisyon_orani, d.id) from oyun.meslek_dukkan d left join oyun.iller i on i.id = d.il_id where d.aktif), '[]'),
    't', coalesce((select jsonb_object_agg(q.kod, q.f) from (select k.kod, oyun.crs_toptan_fiyat(k.kod) f from oyun.eko_urun_katalog k where k.aktif) q where q.f is not null), '{}')) into v;
  perform oyun.onbellek_yaz('crs_vitrin', v, interval '20 seconds'); return v;
end $f$;
create or replace function public.carsi_vitrin() returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); a oyun.crs_ayar;
begin
  select * into a from oyun.crs_ayar where id;
  return oyun.crs_ortak() || jsonb_build_object('cuz', coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0), 'iade', a.iade_oran, 'arac_en_cok', a.arac_en_cok,
    'ortak', coalesce((select jsonb_agg(o.sirket_id) from oyun.sirket_ortaklari o where o.user_id = p.id), '[]'),
    'port', coalesce((select jsonb_object_agg(x.kod, x.miktar) from oyun.meslek_portfoy x where x.user_id = p.id and x.miktar > 0), '{}'),
    'arac', coalesce((select jsonb_agg(jsonb_build_object('tip', x.tip, 'fiyat', x.fiyat, 'zaman', x.zaman) order by x.id desc) from oyun.crs_arac x where x.user_id = p.id), '[]'),
    'ben', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'ad', q.ad, 'il', (select i.ad from oyun.iller i where i.id = q.il_id), 'kasa', round(q.kasa), 'tur', q.tur, 'kat', q.kat, 'satis', q.satis_aktif,
        'u', case when q.tur = 'npc' then (select jsonb_object_agg(k.kod, jsonb_build_array(coalesce(x.adet, 0), coalesce(x.alis_ortalama, 0), coalesce(nullif(x.satis_fiyati, 0), oyun.npc_piyasa_fiyati(k.kod, q.il_id, 'satis')), oyun.npc_piyasa_fiyati(k.kod, q.il_id, 'alis'), oyun.npc_piyasa_fiyati(k.kod, q.il_id, 'satis'))) from oyun.npc_urun_katalog k left join oyun.npc_stok x on x.sirket_id = q.id and x.urun = k.kod where k.sektor = q.kat)
          else (select coalesce(jsonb_object_agg(x.urun, jsonb_build_array(x.adet, x.maliyet_birim, x.satis_fiyati)), '{}') from oyun.eko_urun_stok x join oyun.eko_urun_katalog k on k.kod = x.urun and k.aktif where x.sirket_id = q.id) end) order by q.sira, q.id)
      from (select s.id, s.ad, s.kasa, coalesce(e.tur, 'npc') tur, case when e.tur = 'magaza' then e.magaza_kategori when e.tur = 'fabrika' then e.urun else s.sektor end kat, coalesce(e.il_id, ps.il_id) il_id, coalesce(e.satis_aktif, true) satis_aktif, case when e.tur = 'magaza' then 0 when e.tur is null then 1 else 2 end sira
        from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif left join oyun.eko_isletmeler e on e.sirket_id = s.id left join oyun.pazar_sirket ps on ps.sirket_id = s.id
        where o.user_id = p.id and oyun.sirket_yonetici_mi(s.id, p.id) and (e.tur in ('magaza', 'fabrika') or (ps.sirket_id is not null and s.sektor in (select sektor from oyun.npc_urun_katalog)))) q), '[]'));
end $f$;

-- ------------------------------------------------------------------ alım
-- Bir üreticinin mağazasından sepetle alım: p_sepet = {"su":[50,43], ...} (adet, ekranda görülen fiyat). Hepsi ya da hiçbiri.
create or replace function public.carsi_al(p_magaza bigint, p_satici bigint, p_sepet jsonb) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); m oyun.eko_isletmeler; k oyun.eko_urun_katalog; r record; f numeric; n int; top numeric := 0; c int := 0; ne text := ''; ad1 text; ad2 text; h uuid;
begin
  if not oyun.sirket_yonetici_mi(p_magaza, p.id) then raise exception 'Bu işletmeyi yönetme yetkin yok.'; end if;
  select * into m from oyun.eko_isletmeler where sirket_id = p_magaza; if m.tur is distinct from 'magaza' then raise exception 'Buradan alım yapmak için market, lokanta ya da kahve işletmen olmalı.'; end if;
  if exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_satici and o.user_id = p.id) then raise exception 'Kendi mağazandan alışveriş yapamazsın. Kendi fabrikandan mal aktarmak için Üretim ve Ticaret ekranını kullan.'; end if;
  if oyun.crs_yasak(p_satici, p.id) then raise exception 'Bu mağazadan alışveriş yapamazsın. Başka bir mağaza seç.'; end if;
  if p_sepet is null or jsonb_typeof(p_sepet) <> 'object' or p_sepet = '{}'::jsonb then raise exception 'Sepetin boş.'; end if; if (select count(*) from jsonb_object_keys(p_sepet)) > 40 then raise exception 'Tek seferde en çok 40 çeşit alınır.'; end if;
  perform 1 from oyun.sirketler where id in (p_magaza, p_satici) order by id for update;
  for r in select key, value from jsonb_each(p_sepet) order by key loop
    select * into k from oyun.eko_urun_katalog where kod = r.key and aktif; if k.kod is null then raise exception 'Bu ürün artık satılmıyor.'; end if;
    if k.kullanim <> m.magaza_kategori then raise exception '% senin işletmenin alanına girmiyor.', k.ad; end if;
    if jsonb_typeof(r.value) <> 'array' or (r.value ->> 0) !~ '^[0-9]{1,3}$' or (r.value ->> 1) !~ '^[0-9]{1,12}(\.[0-9]{1,4})?$' then raise exception 'Sepeti yeniden hazırla.'; end if;
    n := (r.value ->> 0)::int; if n not between 1 and 500 then raise exception 'Bir üründen tek seferde en çok 500 adet alınır.'; end if;
    select x.satis_fiyati into f from oyun.eko_urun_stok x where x.sirket_id = p_satici and x.urun = k.kod and x.adet >= n; if f is null then raise exception '%: bu mağazada o kadar kalmadı.', k.ad; end if;
    if f <> (r.value ->> 1)::numeric then raise exception '% fiyatı değişti: % ₺. Yeniden bak.', k.ad, oyun.tl(f); end if;
    if (select s.kasa from oyun.sirketler s where s.id = p_magaza) < round(f * n) then raise exception 'İşletmenin kasasında yeterli para yok.'; end if;
    top := top + (oyun.eko_urun_toptan(p_magaza, p_satici, k.kod, n, p.id) ->> 'toplam')::numeric; c := c + 1; if c <= 3 then ne := ne || case when ne = '' then '' else ', ' end || n || ' ' || lower(k.ad); end if;
  end loop;
  select s.ad into ad1 from oyun.sirketler s where s.id = p_magaza; select s.ad into ad2 from oyun.sirketler s where s.id = p_satici; h := oyun.sirket_karar_sahibi(p_satici);
  if h is not null and h <> p.id then perform oyun.bildir(h, format('%s, Çarşı''daki %s mağazandan alışveriş yaptı: %s%s. Tutar %s ₺.', ad1, ad2, ne, case when c > 3 then ' ve ' || (c - 3) || ' çeşit daha' else '' end, oyun.tl(top)), oyun.simdi()); end if;
  delete from oyun.genel_onbellek where anahtar = 'crs_vitrin';
  return jsonb_build_object('toplam', top, 'cesit', c, 'kasa', (select round(s.kasa) from oyun.sirketler s where s.id = p_magaza));
end $f$;
-- Hiçbir fabrikada olmayan ürün: Devlet Toptancısı
create or replace function public.carsi_toptanci_al(p_magaza bigint, p_urun text, p_adet int, p_fiyat numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.crs_ayar; m oyun.eko_isletmeler; k oyun.eko_urun_katalog; f numeric; tut numeric; n int;
begin
  if not oyun.sirket_yonetici_mi(p_magaza, p.id) then raise exception 'Bu işletmeyi yönetme yetkin yok.'; end if; select * into a from oyun.crs_ayar where id;
  perform 1 from oyun.sirketler where id = p_magaza and aktif for update; if not found then raise exception 'İşletme faal değil.'; end if;
  select * into m from oyun.eko_isletmeler where sirket_id = p_magaza; if m.tur is distinct from 'magaza' then raise exception 'Buradan alım yapmak için market, lokanta ya da kahve işletmen olmalı.'; end if;
  select * into k from oyun.eko_urun_katalog where kod = p_urun and aktif; if k.kod is null then raise exception 'Bu ürün artık satılmıyor.'; end if; if k.kullanim <> m.magaza_kategori then raise exception '% senin işletmenin alanına girmiyor.', k.ad; end if;
  f := oyun.crs_toptan_fiyat(p_urun); if f is null then raise exception 'Bu ürünü satan oyuncu mağazası var. Oradan al.'; end if; if p_fiyat is distinct from f then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(f); end if;
  if p_adet is null or p_adet not between 1 and a.toptan_gun then raise exception 'Devlet Toptancısı''ndan günde bir üründen en çok % adet alınır.', a.toptan_gun; end if;
  insert into oyun.crs_toptan_gun(sirket_id, urun, gun, adet) values (p_magaza, p_urun, (t at time zone 'Europe/Istanbul')::date, p_adet) on conflict (sirket_id, urun, gun) do update set adet = oyun.crs_toptan_gun.adet + excluded.adet returning adet into n;
  if n > a.toptan_gun then raise exception 'Devlet Toptancısı''ndan günde bir üründen en çok % adet alınır. Bugün % adet hakkın kaldı.', a.toptan_gun, greatest(0, a.toptan_gun - n + p_adet); end if;
  tut := round(f * p_adet); update oyun.sirketler set kasa = kasa - tut, son_islem = t where id = p_magaza and kasa >= tut; if not found then raise exception 'İşletmenin kasasında yeterli para yok.'; end if;
  insert into oyun.eko_urun_stok(sirket_id, urun, adet, maliyet_birim, satis_fiyati) values (p_magaza, p_urun, p_adet, f, greatest(k.onerilen_satis, round(f * 1.05)))
    on conflict (sirket_id, urun) do update set maliyet_birim = round((oyun.eko_urun_stok.maliyet_birim * oyun.eko_urun_stok.adet + excluded.maliyet_birim * excluded.adet) / (oyun.eko_urun_stok.adet + excluded.adet), 2), adet = oyun.eko_urun_stok.adet + excluded.adet, guncelleme = now();
  insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama) values (p_magaza, null, p.id, 'devlet_toptancisi', -tut, format('%s x %s Devlet Toptancısı alımı', p_adet, k.ad));
  perform oyun.hazine_kaydet('dolayli_vergi', greatest(0, tut - round(k.maliyet * p_adet)) / oyun.pazar_tl_milyar(), 'Devlet Toptancısı satışları');
  return jsonb_build_object('toplam', tut, 'kasa', (select round(s.kasa) from oyun.sirketler s where s.id = p_magaza));
end $f$;
-- Satılmayan malı yarı fiyatına geri verme (mağaza ve NPC işletmeleri)
create or replace function public.carsi_iade(p_sirket bigint, p_urun text, p_adet int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.crs_ayar; s oyun.sirketler; e oyun.eko_isletmeler; x oyun.eko_urun_stok; y oyun.npc_stok; il smallint; ad text; f numeric; tut numeric;
begin
  if not oyun.sirket_yonetici_mi(p_sirket, p.id) then raise exception 'Bu işletmeyi yönetme yetkin yok.'; end if; if p_adet is null or p_adet not between 1 and 100000 then raise exception 'Adedi yeniden yaz.'; end if; select * into a from oyun.crs_ayar where id;
  perform pg_advisory_xact_lock(98763, hashtext(p_sirket::text)); select * into s from oyun.sirketler where id = p_sirket and aktif for update; if s.id is null then raise exception 'İşletme faal değil.'; end if; select * into e from oyun.eko_isletmeler where sirket_id = p_sirket;
  if e.tur = 'magaza' then
    select * into x from oyun.eko_urun_stok where sirket_id = p_sirket and urun = p_urun for update; if x.sirket_id is null or x.adet < p_adet then raise exception 'Stoğunda o kadar yok.'; end if;
    select k.ad, k.maliyet into ad, f from oyun.eko_urun_katalog k where k.kod = p_urun; f := round(least(x.maliyet_birim, f) * a.iade_oran, 2); tut := floor(f * p_adet);
    update oyun.eko_urun_stok set adet = adet - p_adet, guncelleme = t where sirket_id = p_sirket and urun = p_urun; update oyun.sirketler set kasa = kasa + tut, son_islem = t where id = p_sirket;
    insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama) values (p_sirket, null, p.id, 'stok_iade', tut, format('%s x %s toptancıya geri verildi', p_adet, ad));
  elsif e.sirket_id is null and exists (select 1 from oyun.npc_urun_katalog k where k.sektor = s.sektor and k.kod = p_urun) then
    select * into y from oyun.npc_stok where sirket_id = p_sirket and urun = p_urun for update; if y.sirket_id is null or y.adet < p_adet then raise exception 'Stoğunda o kadar yok.'; end if;
    select ps.il_id into il from oyun.pazar_sirket ps where ps.sirket_id = p_sirket; select regexp_replace(k.ad, ' \(.*\)$', '') into ad from oyun.npc_urun_katalog k where k.kod = p_urun;
    f := round(least(y.alis_ortalama, oyun.npc_piyasa_fiyati(p_urun, il, 'alis')) * a.iade_oran, 2); tut := floor(f * p_adet);
    update oyun.npc_stok set adet = adet - p_adet, son_guncelleme = t where sirket_id = p_sirket and urun = p_urun; update oyun.sirketler set kasa = kasa + tut, son_islem = t where id = p_sirket;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (p_sirket, t, tut - round(y.alis_ortalama * p_adet, 2), format('%s adet %s toptancıya yarı fiyatına geri verildi', p_adet, ad), tut, round(y.alis_ortalama * p_adet, 2), 0);
  else raise exception 'Bu işletmede stok geri verilemez.'; end if;
  return jsonb_build_object('tutar', tut, 'birim', f, 'kasa', round(s.kasa + tut));
end $f$;

-- ------------------------------------------------------------------ araç
create or replace function public.carsi_arac_al(p_galeri bigint, p_tip int, p_fiyat numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.crs_ayar; s oyun.sirketler; x oyun.npc_stok; v_oran numeric := oyun.eko_vergi_oran('kdv'); v_kv numeric := oyun.eko_vergi_oran('kurumlar'); kar numeric; kdv numeric; dg numeric; kur numeric; v_id bigint; h uuid; n int;
begin
  if p_tip is null or p_tip not between 0 and 2 then raise exception 'Bir araç seç.'; end if; select * into a from oyun.crs_ayar where id;
  if oyun.crs_yasak(p_galeri, p.id) then raise exception 'Bu galeriden araç alamazsın. Başka bir galeri seç.'; end if;
  perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text)); select count(*) into n from oyun.crs_arac where user_id = p.id; if n >= a.arac_en_cok then raise exception 'Garajında en çok % araç durabilir.', a.arac_en_cok; end if;
  perform pg_advisory_xact_lock(98763, hashtext(p_galeri::text)); select * into s from oyun.sirketler where id = p_galeri and aktif and sektor = 'oto_galeri' for update; if s.id is null then raise exception 'Bu galeri kapanmış.'; end if;
  select * into x from oyun.npc_stok where sirket_id = s.id and urun = 'oto' for update; if x.sirket_id is null or x.adet < 1 or x.satis_fiyati <= 0 then raise exception 'Bu galeride araç kalmadı.'; end if;
  if x.satis_fiyati is distinct from p_fiyat then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(x.satis_fiyati); end if;
  perform oyun.para_islem(p.id, -x.satis_fiyati, 'arac', format('Araç alımı: %s', s.ad), t);
  kar := greatest(0, x.satis_fiyati - x.alis_ortalama); kdv := round(kar * v_oran / (100 + v_oran), 2); dg := round(x.satis_fiyati * .006, 2); kur := round(greatest(0, kar - kdv - dg) * v_kv / 100, 2);
  update oyun.npc_stok set adet = adet - 1, son_guncelleme = t where sirket_id = s.id and urun = 'oto'; update oyun.sirketler set kasa = kasa + x.satis_fiyati - kdv - dg - kur, son_islem = t where id = s.id;
  insert into oyun.npc_satis_kayit(sirket_id, urun, adet, tutar, maliyet, vergi, isletme_gideri, tur, zaman) values (s.id, 'oto', 1, x.satis_fiyati, x.alis_ortalama, kdv + kur, dg, 'npc_satis', t) returning id into v_id;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, x.satis_fiyati - x.alis_ortalama - kdv - dg - kur, format('Oyuncuya araç satışı: %s · kasaya giren %s ₺', oyun.crs_kisi(p.id) ->> 'ad', oyun.tl(x.satis_fiyati - kdv - dg - kur)), x.satis_fiyati, x.alis_ortalama + kdv + dg + kur, 0);
  if kdv + kur > 0 then update oyun.ulke set hazine = hazine + (kdv + kur) / oyun.pazar_tl_milyar() where id = 1; end if;
  if kdv > 0 then insert into oyun.eko_vergi_hareket(sirket_id, kod, matrah, oran, tutar, kaynak, kaynak_id, zaman) values (s.id, 'kdv', x.satis_fiyati, v_oran, kdv, 'npc_satis', v_id, t); end if;
  if kur > 0 then insert into oyun.eko_vergi_hareket(sirket_id, kod, matrah, oran, tutar, kaynak, kaynak_id, zaman) values (s.id, 'kurumlar', greatest(0, kar - kdv - dg), v_kv, kur, 'npc_satis', v_id, t); end if;
  insert into oyun.crs_arac(user_id, sirket_id, tip, fiyat, zaman) values (p.id, s.id, p_tip, x.satis_fiyati, t); h := oyun.sirket_karar_sahibi(s.id);
  if h is not null and h <> p.id then perform oyun.bildir(h, format('%s, %s galerinden bir araç aldı. Tutar %s ₺.', oyun.crs_kisi(p.id) ->> 'ad', s.ad, oyun.tl(x.satis_fiyati)), t); end if;
  delete from oyun.genel_onbellek where anahtar = 'crs_vitrin'; return jsonb_build_object('cuz', (select c.para from oyun.cuzdan c where c.user_id = p.id));
end $f$;
create or replace function public.carsi_garaj(p_kad text) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad);
begin
  if h.id is null or coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  return jsonb_build_object('kisi', oyun.crs_kisi(h.id), 'arac', coalesce((select jsonb_agg(jsonb_build_object('tip', x.tip, 'zaman', x.zaman) order by x.id desc) from oyun.crs_arac x where x.user_id = h.id), '[]'));
end $f$;
do $g$ declare r text; f regprocedure; begin
  foreach r in array array['crs_ayar','crs_toptan_gun','crs_arac'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'carsi\_%' loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'crs\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
