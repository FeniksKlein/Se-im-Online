-- 01.01.2027 · ARABALAR, PLAKALAR VE MAKAMA GELİŞ
-- Ercan: "Yayına al" · "plaka satın alınca direkt tanımlansın birbirine" · "Her arabaya 1 plaka takılabilir, oyuncu isterse çıkartabilsin" · "sınırsız plaka da alabilsin, istediği araçtan çıkartıp geri takabilsin"
-- KALICI KURALLAR
--  1) Plaka yalnız satın alınır. Bir arabada en çok bir plaka, bir plaka en çok bir arabada.
--  2) Plaka alınınca plakasız arabaya, araba alınınca boştaki plakaya kendiliğinden takılır. Oyuncu sonra çıkarır, başka arabaya takar.
--  3) oyun.m2_plaka artık "sohbette görünen plaka"nın AYNASIDIR (kişi başına tek satır); asıl kayıt oyun.plk_plaka. İkisini plk_esitle ve m2_plaka_plk tetikleyicisi eşit tutar.
--  4) Araba oy, kıdem ya da güç kazandırmaz. Satın alma bedelinin KDV'si Hazine'ye, %4'ü seçilen galeriye gider, kalanı oyundan çıkar.
--  5) İkinci el: yalnız sisteme, ödenen bedelin %90'ı eksi %3 noter. Oyuncudan oyuncuya satış YOK (para aktarma açığı olur).
--  6) Haftalık vergi ve bakım: bedelin %1'i. Ödenmezse borç birikir (en çok 4 hafta); borçlu araba makama gelmez, silinmez.
--  7) Numaralı klasik (Boğaz 62) yalnız Müzayede Evi'nde; kaydı muzayede_eserler'dir.
--  8) Ek plaka satışı plk_ayar.ek_ozel / ek_seckin boşken KAPALIDIR.
-- carsi (30.12), magaza_paket2, plaka_seckin_hane ve öneri paketinden (oyun_yonetim.yama) SONRA çalışır. İki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
create table if not exists oyun.plk_ayar (id boolean primary key default true check (id), gider_oran numeric not null default .01, sat_oran numeric not null default .90 check (sat_oran between 0 and .9), noter_oran numeric not null default .03, komisyon_oran numeric not null default .04 check (komisyon_oran between 0 and .05), borc_hafta int not null default 4, ek_ozel numeric check (ek_ozel > 0), ek_seckin numeric check (ek_seckin > 0));
insert into oyun.plk_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.plk_model (kod text primary key, ad text not null, tur text not null, fiyat numeric not null check (fiyat > 0), tip smallint not null check (tip between 0 and 2), sira int not null, satilik boolean not null default true);
insert into oyun.plk_model(kod, ad, tur, fiyat, tip, sira) values ('halk', 'Kırlangıç', 'Halk arabası', 120000, 1, 1), ('aile', 'Poyraz', 'Aile sedanı', 280000, 0, 2), ('suv', 'Kaçkar', 'Lüks SUV', 700000, 2, 3), ('luks', 'Payitaht', 'Lüks sedan', 1600000, 0, 4) on conflict (kod) do nothing;
alter table oyun.crs_arac add column if not exists model text references oyun.plk_model(kod);
alter table oyun.crs_arac add column if not exists renk smallint not null default 0;
alter table oyun.crs_arac add column if not exists borc numeric not null default 0;
alter table oyun.crs_arac add column if not exists vergi_son timestamptz;
create index if not exists crs_arac_vergi on oyun.crs_arac((coalesce(vergi_son, zaman))) where model is not null;
create table if not exists oyun.plk_plaka (id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null check (tur in ('ozel', 'seckin')), il smallint not null, harf text not null, rakam text not null, metin text not null, secildi boolean not null default false,
  ana boolean not null default false, arac_id bigint references oyun.crs_arac(id) on delete set null, eser_id bigint, kaynak text not null default 'magaza' check (kaynak in ('magaza', 'ek')), zaman timestamptz not null default now(), check (arac_id is null or eser_id is null));
create unique index if not exists plk_plaka_tekil on oyun.plk_plaka(il, harf, (rakam::integer));
create unique index if not exists plk_plaka_ana on oyun.plk_plaka(user_id) where ana;
create unique index if not exists plk_plaka_arac on oyun.plk_plaka(arac_id) where arac_id is not null;
create unique index if not exists plk_plaka_eser on oyun.plk_plaka(eser_id) where eser_id is not null;
create index if not exists plk_plaka_kisi on oyun.plk_plaka(user_id);
create table if not exists oyun.plk_gelis (ev uuid not null references oyun.profiller(id) on delete cascade, konuk uuid not null references oyun.profiller(id) on delete cascade, gun date not null, zaman timestamptz not null, model text not null, renk smallint not null, plaka text, tur text, primary key (ev, konuk, gun));
create index if not exists plk_gelis_son on oyun.plk_gelis(ev, zaman desc);
create index if not exists plk_gelis_gun on oyun.plk_gelis(gun);

create or replace function oyun.plk_seckin_mi(h text, r text) returns boolean language sql immutable set search_path = '' as $f$ select length(h) = 1 or length(r) <= 2 $f$;
-- Oyuncunun bütün arabaları: galeriden alınanlar + müzayededen alınan Boğaz 62'ler. ref = 'a<id>' ya da 'e<id>'
drop function if exists oyun.plk_araclar(uuid); -- oto_bayi dönüş tipini genişletir; yeniden kurulumda çakışmasın
create or replace function oyun.plk_araclar(u uuid) returns table(ref text, arac_id bigint, eser_id bigint, model text, renk smallint, tip smallint, fiyat numeric, zaman timestamptz, borc numeric, satilir boolean, no text) language sql stable set search_path = '' as $f$
  select 'a' || x.id, x.id, null::bigint, coalesce(x.model, 'suv'), x.renk, x.tip, x.fiyat, x.zaman, x.borc, x.model is not null, null from oyun.crs_arac x where x.user_id = u
  union all
  select 'e' || e.id, null, e.id, 'klasik', case e.katalog when 'o_b62_kiraz' then 0 when 'o_b62_krem' then 1 else 2 end::smallint, 0::smallint, coalesce(e.alis_bedeli, 0), coalesce(e.alis_zaman, e.olusturma), 0, false, e.no::text from oyun.muzayede_eserler e where e.sahip = u and e.katalog in ('o_b62_kiraz', 'o_b62_krem', 'o_b62_cam') and e.durum in ('kasa', 'sergide', 'artirmada') $f$;
-- Asıl kayıttan sohbet plakasına (m2_plaka)
create or replace function oyun.plk_esitle(u uuid) returns void language plpgsql set search_path = '' as $f$
declare x oyun.plk_plaka;
begin
  if not exists (select 1 from oyun.plk_plaka where user_id = u and ana) then
    update oyun.plk_plaka set ana = true where id = (select id from oyun.plk_plaka where user_id = u order by tur = 'seckin' desc, id limit 1);
  end if;
  select * into x from oyun.plk_plaka where user_id = u and ana;
  perform set_config('oyun.plk_esit', '1', true);
  if x.id is null then delete from oyun.m2_plaka where user_id = u;
  else insert into oyun.m2_plaka(user_id, il, harf, rakam, metin, secildi, zaman) values (u, x.il, x.harf, x.rakam, x.metin, x.secildi, x.zaman)
    on conflict (user_id) do update set il = excluded.il, harf = excluded.harf, rakam = excluded.rakam, metin = excluded.metin, secildi = excluded.secildi, zaman = excluded.zaman;
  end if;
  perform set_config('oyun.plk_esit', '', true);
end $f$;
-- Eski uygulama plakayı m2_plaka üzerinden değiştirir (plaka_kaydet): asıl kayda yansıt
create or replace function oyun.plk_aynala() returns trigger language plpgsql security definer set search_path = '' as $f$
declare x oyun.plk_plaka;
begin
  if coalesce(current_setting('oyun.plk_esit', true), '') = '1' then return null; end if;
  select * into x from oyun.plk_plaka where user_id = new.user_id and ana;
  if x.id is null then return null; end if;
  if x.tur = 'ozel' and oyun.plk_seckin_mi(new.harf, new.rakam) then raise exception 'Sohbette görünen plakan Özel Plaka. Tek harfli ya da 1–2 haneli numarayı Seçkin Plakan için Garajım''dan seç.'; end if;
  if exists (select 1 from oyun.plk_plaka where il = new.il and harf = new.harf and rakam::integer = new.rakam::integer and id <> x.id) then raise exception 'Bu plaka alınmış. Başka bir harf ya da numara dene.'; end if;
  update oyun.plk_plaka set il = new.il, harf = new.harf, rakam = new.rakam, metin = new.metin, secildi = new.secildi where id = x.id;
  return null;
end $f$;
drop trigger if exists m2_plaka_plk on oyun.m2_plaka;
create trigger m2_plaka_plk after insert or update on oyun.m2_plaka for each row execute function oyun.plk_aynala();

-- Boştaki plaka ile plakasız arabayı eşler. p_plaka verilirse o plakayı, p_arac verilirse o arabayı
create or replace function oyun.plk_oto(u uuid, p_plaka bigint, p_arac bigint) returns text language plpgsql set search_path = '' as $f$
declare a record; v bigint := p_plaka;
begin
  if v is null then select id into v from oyun.plk_plaka where user_id = u and arac_id is null and eser_id is null order by tur = 'seckin' desc, ana desc, id limit 1; end if;
  if v is null then return null; end if;
  select g.* into a from oyun.plk_araclar(u) g where (p_arac is null or g.arac_id = p_arac) and not exists (select 1 from oyun.plk_plaka q where q.user_id = u and (q.arac_id = g.arac_id or q.eser_id = g.eser_id)) order by g.fiyat desc, g.zaman limit 1;
  if a.ref is null then return null; end if;
  if a.eser_id is not null then update oyun.plk_plaka set eser_id = null where eser_id = a.eser_id; end if;
  update oyun.plk_plaka set arac_id = a.arac_id, eser_id = a.eser_id where id = v and arac_id is null and eser_id is null;
  return a.ref;
end $f$;
-- Yeni plaka. 'magaza' kaynağında aynı türden ikinci kez vermez (mağaza "satın almaları geri yükle" aynı ürünü yeniden bildirebilir)
create or replace function oyun.plk_ver(u uuid, p_tur text, p_kaynak text, t timestamptz) returns bigint language plpgsql set search_path = '' as $f$
declare pr oyun.profiller; v_il smallint; h text; parca text[]; r text; v bigint; ref text;
begin
  perform pg_advisory_xact_lock(hashtext('m2_plaka'));
  if p_kaynak = 'magaza' then select id into v from oyun.plk_plaka where user_id = u and tur = p_tur and kaynak = 'magaza' limit 1; if v is not null then return v; end if; end if;
  select * into pr from oyun.profiller where id = u; v_il := coalesce(pr.il_id, 6);
  parca := regexp_split_to_array(btrim(oyun.m2_ascii(coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad))), '[^A-Z]+');
  h := left(coalesce(parca[1], ''), 1) || left(coalesce(parca[array_length(parca, 1)], ''), 1);
  for i in 1..300 loop
    if i > 30 or h !~ '^[ABCDEFGHIJKLMNOPRSTUVYZ]{2}$' or oyun.m2_plaka_yasak(h) then h := substr('BDEFGHKLMNPRTVYZ', 1 + floor(random() * 16)::int, 1) || substr('BDEFGHKLMNPRTVYZ', 1 + floor(random() * 16)::int, 1); end if;
    if oyun.m2_plaka_yasak(h) then continue; end if;
    r := case when p_tur = 'seckin' then lpad((1 + floor(random() * 99))::int::text, 2, '0') else (1000 + floor(random() * 9000))::int::text end;
    if not exists (select 1 from oyun.plk_plaka x where x.il = v_il and x.harf = h and x.rakam::integer = r::integer) and not exists (select 1 from oyun.m2_plaka x where x.il = v_il and x.harf = h and x.rakam::integer = r::integer) then
      insert into oyun.plk_plaka(user_id, tur, il, harf, rakam, metin, kaynak, zaman) values (u, p_tur, v_il, h, r, lpad(v_il::text, 2, '0') || ' ' || h || ' ' || r, p_kaynak, t) returning id into v; exit;
    end if;
  end loop;
  if v is null then raise exception 'Plaka verilemedi, biraz sonra yeniden dene.'; end if;
  -- ilk Seçkin Plaka sohbette öne geçer
  if p_tur = 'seckin' and exists (select 1 from oyun.plk_plaka where user_id = u and ana and tur = 'ozel') then update oyun.plk_plaka set ana = false where user_id = u and ana; update oyun.plk_plaka set ana = true where id = v; end if;
  perform oyun.plk_esitle(u); ref := oyun.plk_oto(u, v, null);
  perform oyun.bildir(u, format('%s hazır: %s. %s Harfini ve numarasını bir kez ücretsiz seçebilirsin (Çarşı › Garajım).', case p_tur when 'seckin' then 'Seçkin Plakan' else 'Özel Plakan' end, (select metin from oyun.plk_plaka where id = v), case when ref is null then 'Araba alınca kendiliğinden takılır.' else 'Arabana takıldı.' end), t);
  return v;
end $f$;
create or replace function oyun.plk_iade(u uuid, p_hak text) returns void language plpgsql set search_path = '' as $f$
begin
  delete from oyun.plk_plaka where user_id = u and kaynak = 'magaza' and tur = case p_hak when 'plaka_seckin' then 'seckin' else 'ozel' end;
  perform oyun.plk_esitle(u);
end $f$;
-- Makama hangi arabayla gelir: Cumhurbaşkanı makam aracıyla; öbürleri kendi arabasıyla (plakalı ve değerli olan önce); arabası olmayan makam sahibi makam aracıyla
create or replace function oyun.plk_binek(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  with b as (select oyun.cb_kim() = u cb, oyun.m2_makamda(u) mk), s as (select g.model, g.renk, q.metin, q.tur from oyun.plk_araclar(u) g left join oyun.plk_plaka q on q.user_id = u and (q.arac_id = g.arac_id or q.eser_id = g.eser_id) where g.borc = 0 order by coalesce(q.tur, '') = 'seckin' desc, q.id is not null desc, g.fiyat desc limit 1)
  select case when coalesce(b.cb, false) then jsonb_build_object('model', 'makam', 'renk', 0, 'plaka', null, 'tur', 'cb')
    when (select count(*) from s) > 0 then (select jsonb_build_object('model', s.model, 'renk', s.renk, 'plaka', s.metin, 'tur', case when s.metin is null then null when b.mk then case s.tur when 'seckin' then 'makam_seckin' else 'makam' end else s.tur end) from s)
    when b.mk then jsonb_build_object('model', 'makam', 'renk', 0, 'plaka', (select metin from oyun.plk_plaka where user_id = u and ana), 'tur', case (select tur from oyun.plk_plaka where user_id = u and ana) when 'seckin' then 'makam_seckin' else 'makam' end) end from b $f$;

-- ------------------------------------------------------------------ oyuncu işlemleri
create or replace function public.carsi_garajim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); a oyun.plk_ayar; c oyun.crs_ayar;
begin
  select * into a from oyun.plk_ayar where id; select * into c from oyun.crs_ayar where id;
  return jsonb_build_object('kisi', oyun.crs_kisi(p.id), 'cuz', coalesce((select x.para from oyun.cuzdan x where x.user_id = p.id), 0), 'en_cok', c.arac_en_cok, 'gider', a.gider_oran, 'sat', a.sat_oran, 'noter', a.noter_oran, 'ek', jsonb_build_object('ozel', a.ek_ozel, 'seckin', a.ek_seckin),
    'modeller', (select jsonb_agg(jsonb_build_object('kod', m.kod, 'ad', m.ad, 'tur', m.tur, 'fiyat', m.fiyat) order by m.sira) from oyun.plk_model m where m.satilik),
    'arac', coalesce((select jsonb_agg(jsonb_build_object('ref', g.ref, 'id', g.arac_id, 'tip', g.tip, 'model', g.model, 'renk', g.renk, 'fiyat', g.fiyat, 'zaman', g.zaman, 'borc', g.borc, 'no', g.no, 'satis', case when g.satilir then floor(g.fiyat * a.sat_oran) - round(floor(g.fiyat * a.sat_oran) * a.noter_oran) end, 'plaka', q.id) order by g.fiyat desc, g.zaman) from oyun.plk_araclar(p.id) g left join oyun.plk_plaka q on q.user_id = p.id and (q.arac_id = g.arac_id or q.eser_id = g.eser_id)), '[]'),
    'plaka', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'metin', q.metin, 'tur', q.tur, 'il', q.il, 'harf', q.harf, 'rakam', q.rakam, 'secildi', q.secildi, 'ana', q.ana) order by q.ana desc, q.tur = 'seckin' desc, q.id) from oyun.plk_plaka q where q.user_id = p.id), '[]'),
    'hak', coalesce((select j.adet from oyun.magaza_jeton j where j.user_id = p.id and j.kod = 'plaka_degis'), 0), 'makam', oyun.m2_makamda(p.id), 'cb', coalesce(oyun.cb_kim() = p.id, false), 'binek', oyun.plk_binek(p.id),
    'gelen', coalesce((select jsonb_agg(jsonb_build_object('kisi', oyun.crs_kisi(x.konuk), 'zaman', x.zaman, 'model', x.model, 'renk', x.renk, 'plaka', x.plaka, 'tur', x.tur) order by x.zaman desc) from (select * from oyun.plk_gelis g where g.ev = p.id order by g.zaman desc limit 12) x), '[]'));
end $f$;
create or replace function public.carsi_garaj(p_kad text) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad); mk boolean;
begin
  if h.id is null or coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if; mk := oyun.m2_makamda(h.id);
  return jsonb_build_object('kisi', oyun.crs_kisi(h.id), 'arac', coalesce((select jsonb_agg(jsonb_build_object('tip', g.tip, 'zaman', g.zaman, 'model', g.model, 'renk', g.renk, 'no', g.no, 'plaka', q.metin, 'tur', case when q.id is null then null when mk then case q.tur when 'seckin' then 'makam_seckin' else 'makam' end else q.tur end) order by g.fiyat desc, g.zaman) from oyun.plk_araclar(h.id) g left join oyun.plk_plaka q on q.user_id = h.id and (q.arac_id = g.arac_id or q.eser_id = g.eser_id)), '[]'));
end $f$;
create or replace function public.carsi_arac_yeni(p_model text, p_renk int, p_fiyat numeric, p_galeri bigint default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; m oyun.plk_model; s oyun.sirketler; n int; k numeric; kur numeric; kdv numeric; v_oran numeric := oyun.eko_vergi_oran('kdv'); v_kv numeric := oyun.eko_vergi_oran('kurumlar'); v bigint; h uuid;
begin
  select * into a from oyun.plk_ayar where id; select * into m from oyun.plk_model where kod = p_model and satilik; if m.kod is null then raise exception 'Bu araba satılmıyor.'; end if;
  if p_renk is null or p_renk not between 0 and 2 then raise exception 'Bir renk seç.'; end if; if p_fiyat is distinct from m.fiyat then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(m.fiyat); end if;
  perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text)); select count(*) into n from oyun.crs_arac where user_id = p.id; if n >= (select arac_en_cok from oyun.crs_ayar where id) then raise exception 'Garajında en çok % araç durabilir. Önce birini sat.', (select arac_en_cok from oyun.crs_ayar where id); end if;
  if p_galeri is not null then
    if oyun.crs_yasak(p_galeri, p.id) then raise exception 'Bu galeriden araç alamazsın. Başka bir galeri seç.'; end if;
    select * into s from oyun.sirketler where id = p_galeri and aktif and sektor = 'oto_galeri' for update; if s.id is null then raise exception 'Bu galeri kapanmış. Başka bir galeri seç.'; end if;
  end if;
  perform oyun.para_islem(p.id, -m.fiyat, 'arac', format('Araç alımı: %s', m.ad), t);
  kdv := round(m.fiyat * v_oran / (100 + v_oran), 2);
  if s.id is not null then
    k := round(m.fiyat * a.komisyon_oran, 2); kur := round(k * v_kv / 100, 2); update oyun.sirketler set kasa = kasa + k - kur, son_islem = t where id = s.id;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, k - kur, format('Araç satış komisyonu: %s (%s)', m.ad, oyun.crs_kisi(p.id) ->> 'ad'), k, kur, 0);
    if kur > 0 then insert into oyun.eko_vergi_hareket(sirket_id, kod, matrah, oran, tutar, kaynak, kaynak_id, zaman) values (s.id, 'kurumlar', k, v_kv, kur, 'arac_komisyon', null, t); end if;
    h := oyun.sirket_karar_sahibi(s.id); if h is not null then perform oyun.bildir(h, format('%s, %s galerinden %s aldı. Kasana %s ₺ komisyon girdi.', oyun.crs_kisi(p.id) ->> 'ad', s.ad, m.ad, oyun.tl(k - kur)), t); end if;
  end if;
  perform oyun.hazine_kaydet('dolayli_vergi', (kdv + coalesce(kur, 0)) / oyun.pazar_tl_milyar(), 'Araç satışları');
  insert into oyun.crs_arac(user_id, sirket_id, tip, fiyat, zaman, model, renk, vergi_son) values (p.id, s.id, m.tip, m.fiyat, t, m.kod, p_renk, t) returning id into v;
  return jsonb_build_object('id', v, 'plakali', oyun.plk_oto(p.id, null, v) is not null);
end $f$;
create or replace function public.carsi_arac_sat(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; x oyun.crs_arac; b numeric; nt numeric; od numeric;
begin
  select * into a from oyun.plk_ayar where id; perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text));
  select * into x from oyun.crs_arac where id = p_id and user_id = p.id for update; if x.id is null then raise exception 'Bu araba garajında değil.'; end if; if x.model is null then raise exception 'Bu araba geri satılamaz.'; end if;
  b := floor(x.fiyat * a.sat_oran); nt := round(b * a.noter_oran); od := greatest(0, b - nt - x.borc);
  delete from oyun.crs_arac where id = x.id; if od > 0 then perform oyun.para_islem(p.id, od, 'arac', format('İkinci el araç satışı: %s', (select ad from oyun.plk_model where kod = x.model)), t); end if;
  perform oyun.hazine_kaydet('dolayli_vergi', (nt + least(x.borc, b - nt)) / oyun.pazar_tl_milyar(), 'Araç noter harcı');
  return jsonb_build_object('tutar', od);
end $f$;
create or replace function public.carsi_arac_borc(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); x oyun.crs_arac;
begin
  select * into x from oyun.crs_arac where id = p_id and user_id = p.id for update; if x.id is null then raise exception 'Bu araba garajında değil.'; end if; if x.borc <= 0 then raise exception 'Bu arabanın borcu yok.'; end if;
  perform oyun.para_islem(p.id, -x.borc, 'arac', 'Araç vergi ve bakım borcu', oyun.simdi()); update oyun.crs_arac set borc = 0 where id = x.id;
  perform oyun.hazine_kaydet('dolayli_vergi', x.borc / oyun.pazar_tl_milyar(), 'Araç vergi ve bakım'); return jsonb_build_object('tutar', x.borc);
end $f$;
-- p_arac: 'a12', 'e7' ya da boş (çıkar)
create or replace function public.carsi_plaka_tak(p_plaka bigint, p_arac text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); g record;
begin
  perform pg_advisory_xact_lock(hashtext('plk'), hashtext(p.id::text)); if not exists (select 1 from oyun.plk_plaka where id = p_plaka and user_id = p.id) then raise exception 'Bu plaka senin değil.'; end if;
  if nullif(p_arac, '') is null then update oyun.plk_plaka set arac_id = null, eser_id = null where id = p_plaka; return jsonb_build_object('takili', false); end if;
  select * into g from oyun.plk_araclar(p.id) where ref = p_arac; if g.ref is null then raise exception 'Bu araba garajında değil.'; end if;
  update oyun.plk_plaka set arac_id = null, eser_id = null where id <> p_plaka and (arac_id = g.arac_id or eser_id = g.eser_id);
  update oyun.plk_plaka set arac_id = g.arac_id, eser_id = g.eser_id where id = p_plaka; return jsonb_build_object('takili', true);
end $f$;
create or replace function public.carsi_plaka_ana(p_plaka bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu();
begin
  perform pg_advisory_xact_lock(hashtext('m2_plaka')); if not exists (select 1 from oyun.plk_plaka where id = p_plaka and user_id = p.id) then raise exception 'Bu plaka senin değil.'; end if;
  update oyun.plk_plaka set ana = false where user_id = p.id and ana and id <> p_plaka; update oyun.plk_plaka set ana = true where id = p_plaka and not ana; perform oyun.plk_esitle(p.id); return jsonb_build_object('tamam', true);
end $f$;
-- Harf ve numara seçimi: ilk seçim ücretsiz, sonrası Plaka Değiştirme hakkı (kurallar public.plaka_kaydet ile aynı)
create or replace function public.carsi_plaka_sec(p_plaka bigint, p_il int, p_harf text, p_rakam text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); x oyun.plk_plaka; h text := upper(btrim(coalesce(p_harf, ''))); rk text := btrim(coalesce(p_rakam, '')); mt text;
begin
  perform pg_advisory_xact_lock(hashtext('m2_plaka')); select * into x from oyun.plk_plaka where id = p_plaka and user_id = p.id for update; if x.id is null then raise exception 'Bu plaka senin değil.'; end if;
  if p_il is null or p_il not between 1 and 81 then raise exception 'İl kodu 01 ile 81 arasında olmalı.'; end if;
  if h !~ '^[ABCDEFGHIJKLMNOPRSTUVYZ]{1,3}$' then raise exception 'Plakada 1–3 harf olur; Ç, Ğ, İ, Ö, Ş, Ü, Q, W ve X kullanılmaz.'; end if;
  if rk !~ '^[0-9]{1,4}$' or rk::int < 1 then raise exception 'Plaka numarası 1–4 rakam olmalı, 0 olamaz.'; end if;
  if x.tur = 'ozel' and oyun.plk_seckin_mi(h, rk) then raise exception 'Tek harfli ya da 1–2 haneli numaralı plakalar Seçkin Plaka ister.'; end if;
  if oyun.m2_plaka_yasak(h) or oyun.kufurlu(h) or oyun.bolucu(h) then raise exception 'Bu harf grubu plakada kullanılamaz.'; end if;
  mt := lpad(p_il::text, 2, '0') || ' ' || h || ' ' || rk; if mt = x.metin and x.secildi then return jsonb_build_object('plaka', mt); end if;
  if exists (select 1 from oyun.plk_plaka where il = p_il and harf = h and rakam::int = rk::int and id <> x.id) then raise exception 'Bu plaka alınmış. Başka bir harf ya da numara dene.'; end if;
  if x.secildi and not oyun.m2_jeton_harca(p.id, 'plaka_degis') then raise exception 'Plakanı yeniden değiştirmek için Plaka Değiştirme hakkı gerekir.'; end if;
  update oyun.plk_plaka set il = p_il, harf = h, rakam = rk, metin = mt, secildi = true where id = x.id; if x.ana then perform oyun.plk_esitle(p.id); end if; return jsonb_build_object('plaka', mt);
end $f$;
create or replace function public.carsi_plaka_ek(p_tur text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); f numeric; v bigint; t timestamptz := oyun.simdi();
begin
  select case p_tur when 'ozel' then ek_ozel when 'seckin' then ek_seckin end into f from oyun.plk_ayar where id; if f is null then raise exception 'Ek plaka satışı şu an kapalı.'; end if;
  perform oyun.para_islem(p.id, -f, 'plaka', case p_tur when 'seckin' then 'Ek Seçkin Plaka' else 'Ek Özel Plaka' end, t);
  insert into oyun.oyuncu_hak(user_id, hak, kaynak, aktif, zaman) values (p.id, case p_tur when 'seckin' then 'plaka_seckin' else 'plaka' end, 'oyun_parasi', true, t) on conflict (user_id, hak) do update set aktif = true where not oyun.oyuncu_hak.aktif;
  v := oyun.plk_ver(p.id, p_tur, 'ek', t); return jsonb_build_object('id', v);
end $f$;
-- Makama geliş: ziyaret edenin arabası ev sahibinin "Kapıma gelenler" listesine düşer (kişi başına günde bir satır, bildirim yok)
create or replace function public.carsi_gelis(p_kad text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad); b jsonb := oyun.plk_binek(p.id); t timestamptz := oyun.simdi();
begin
  if h.id is null or b is null then return null; end if;
  if h.id <> p.id then insert into oyun.plk_gelis(ev, konuk, gun, zaman, model, renk, plaka, tur) values (h.id, p.id, (t at time zone 'Europe/Istanbul')::date, t, b ->> 'model', (b ->> 'renk')::smallint, b ->> 'plaka', b ->> 'tur')
    on conflict (ev, konuk, gun) do update set zaman = excluded.zaman, model = excluded.model, renk = excluded.renk, plaka = excluded.plaka, tur = excluded.tur; end if;
  return b;
end $f$;

-- ------------------------------------------------------------------ haftalık vergi ve bakım (saatte bir, en çok 400 araba)
create or replace function oyun.plk_gider_tick() returns int language plpgsql set search_path = '' as $f$
declare a oyun.plk_ayar; t timestamptz := oyun.simdi(); r record; g numeric; n int := 0; top numeric := 0;
begin
  select * into a from oyun.plk_ayar where id;
  for r in select x.id, x.user_id, x.fiyat, x.borc, x.model, x.vergi_son from oyun.crs_arac x where x.model is not null and coalesce(x.vergi_son, x.zaman) <= t - interval '7 days' order by coalesce(x.vergi_son, x.zaman) limit 400 for update skip locked loop
    begin
      g := round(r.fiyat * a.gider_oran);
      if r.borc = 0 and coalesce((select c.para from oyun.cuzdan c where c.user_id = r.user_id), 0) >= g then perform oyun.para_islem(r.user_id, -g, 'arac', 'Haftalık araç vergisi ve bakımı', t); top := top + g;
      else
        update oyun.crs_arac set borc = least(r.borc + g, g * a.borc_hafta) where id = r.id;
        if r.borc = 0 then perform oyun.bildir(r.user_id, format('%s için haftalık %s ₺ vergi ve bakım ödenemedi. Borç kapanana kadar araban makama gelmez (Çarşı › Garajım).', (select ad from oyun.plk_model where kod = r.model), oyun.tl(g)), t); end if;
      end if;
      update oyun.crs_arac set vergi_son = t where id = r.id; n := n + 1;
    exception when others then raise warning 'plk_gider %: %', r.id, sqlerrm; end;
  end loop;
  if top > 0 then perform oyun.hazine_kaydet('dolayli_vergi', top / oyun.pazar_tl_milyar(), 'Araç vergi ve bakım'); end if;
  delete from oyun.plk_gelis where (ev, konuk, gun) in (select ev, konuk, gun from oyun.plk_gelis where gun < (t at time zone 'Europe/Istanbul')::date - 30 limit 2000);
  return n;
end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) select 'arac_gider', 'select oyun.plk_gider_tick()', 60, 23, 205, true where not exists (select 1 from oyun.zamanlayici_adim where adim = 'arac_gider');

-- ------------------------------------------------------------------ mağaza, rozet, müzayede bağlantıları
select oyun_yonetim.yama('oyun.m2_uygula(uuid,oyun.paketler,integer,timestamptz)', $a$perform oyun.m2_plaka_ver(u, t);$a$, $b$perform oyun.plk_ver(u, case pk.hak when 'plaka_seckin' then 'seckin' else 'ozel' end, 'magaza', t); /*PLK_20270101*/$b$);
select oyun_yonetim.yama('oyun.m2_uygula(uuid,oyun.paketler,integer,timestamptz)', $a$    if not oyun.hak_var(u, 'plaka') and not oyun.hak_var(u, 'plaka_seckin') then
      delete from oyun.m2_plaka where user_id = u;
    end if;$a$, $b$    perform oyun.plk_iade(u, pk.hak); /*PLK_IADE_20270101*/$b$);
select oyun_yonetim.yama('oyun.magaza_rozetler_asil()', $a$          select c.u, 'cbp' from$a$, $b$          select q.user_id, 'ps' from oyun.plk_plaka q where q.ana and q.tur = 'seckin' /*PLK seçkin plaka*/
          union all
          select c.u, 'cbp' from$b$);
select oyun_yonetim.yama('oyun.m2_magaza_ek(uuid)', $a$'secildi', pl.secildi,$a$, $b$'secildi', pl.secildi, 'seckin', exists (select 1 from oyun.plk_plaka q where q.user_id = u and q.ana and q.tur = 'seckin'),$b$);
update oyun.paketler set aciklama = 'Profilinde, sohbette ve arabanın üstünde kişisel plakan. Araban varsa kendiliğinden takılır. Her plaka yalnız bir kişide olur; makamdayken kırmızı makam plakasına döner. Harfini ve numarasını ilk seçişin ücretsizdir.' where hak = 'plaka';
update oyun.paketler set aciklama = 'Siyah zemin, altın harf ve altın çerçeve. Tek harfli ya da 01–99 numaralı kıt plakalar (örneğin 06 K 07). Araban makama altın ışıkla gelir.' where hak = 'plaka_seckin';
insert into oyun.muzayede_katalog(kod, ad, kategori, seri, nadirlik, taban, adet, motif, renk, donem, aciklama) values
 ('o_b62_kiraz', 'Boğaz 62 · Kiraz', 'otomobil', 'Boğaz 62', 'efsanevi', 3300000, 3, 'araba', '#7a1420', '1962', 'Numaralı klasik. Kazananın garajına girer, plaka takılır, makama onunla gelinir.'),
 ('o_b62_krem', 'Boğaz 62 · Krem', 'otomobil', 'Boğaz 62', 'efsanevi', 3300000, 3, 'araba', '#cfc3a2', '1962', 'Numaralı klasik. Kazananın garajına girer, plaka takılır, makama onunla gelinir.'),
 ('o_b62_cam', 'Boğaz 62 · Çam Yeşili', 'otomobil', 'Boğaz 62', 'efsanevi', 3300000, 3, 'araba', '#1c5a42', '1962', 'Numaralı klasik. Kazananın garajına girer, plaka takılır, makama onunla gelinir.') on conflict (kod) do nothing;

-- ------------------------------------------------------------------ mevcut plakalar (kimsenin plakası değişmez; iki ürünü de almış olana ikinci plakası verilir)
do $g$ declare r record; begin
  for r in select m.* from oyun.m2_plaka m where (oyun.hak_var(m.user_id, 'plaka') or oyun.hak_var(m.user_id, 'plaka_seckin')) and not exists (select 1 from oyun.plk_plaka q where q.user_id = m.user_id) loop
    insert into oyun.plk_plaka(user_id, tur, il, harf, rakam, metin, secildi, ana, kaynak, zaman) values (r.user_id, case when oyun.hak_var(r.user_id, 'plaka_seckin') then 'seckin' else 'ozel' end, r.il, r.harf, r.rakam, r.metin, r.secildi, true, 'magaza', r.zaman);
  end loop;
  for r in select h.user_id from oyun.oyuncu_hak h where h.aktif and h.hak in ('plaka', 'plaka_seckin') group by 1 having count(distinct h.hak) = 2 loop perform oyun.plk_ver(r.user_id, 'ozel', 'magaza', oyun.simdi()); end loop;
end $g$;
do $g$ declare r text; f regprocedure; begin
  foreach r in array array['plk_ayar','plk_model','plk_plaka','plk_gelis'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('carsi_garajim','carsi_garaj','carsi_arac_yeni','carsi_arac_sat','carsi_arac_borc','carsi_plaka_tak','carsi_plaka_ana','carsi_plaka_sec','carsi_plaka_ek','carsi_gelis') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'plk\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then insert into oyun.kalkan2_okuma(ad, kaynak) values ('carsi_gelis', 'elle') on conflict (ad) do nothing; end if;
end $g$;
notify pgrst, 'reload schema';
