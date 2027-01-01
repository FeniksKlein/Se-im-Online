-- 01.01.2027 · OTOMOTİV: 2. EL PAZARI VE ARAÇ KİRALAMA ŞİRKETİ
-- Ercan: "araç ı çarşıdan alalım otomotiv diye ayrı menü … 0 araç bayileri, 2. el pazarı, araç kiralama şirketi" · "belli bir üst limitin üstüne çıkamadan araç kiralama (yıpranma payı da olsun) en az 1 gün en fazla 1 hafta, ödemesi peşin" · "sahibinden gibi site vardı ya oraya bağlansın" · "kaç makam ziyaretine gittiği yazsın (km gibi)" · "yıpranmaya göre belli rakamın üstüne ilan açamasınlar"
-- KALICI KURALLAR
--  1) Arabanın bugünkü değeri (oto_deger) = tavsiye fiyatından ilk satışta %8, her gün %0,3 (en çok %30), her makam ziyareti %0,05 (en çok %30) düşer; yani tavsiyenin %32’sinin altına inmez. Ziyaret, kapısına ilk kez gidilen her kişi için günde bir, araba başına günde en çok 10 sayılır.
--  2) 2. el ilanı İlan Meydanı'nın kendisidir (oyun.ilanlar, varlik 'arac', kategori 'otomobil'). Fiyat bugünkü değerin %80-105'i; değer düşünce ilan fiyatı da tavana iner (oto_tick). Satıcı %3 noter öder. Plaka satıcıda kalır, alıcının boştaki plakası kendiliğinden takılır.
--  3) Araç kiralama şirketi (sektor 'arac_kiralama') arabayı bayiden ya da 2. elden KENDİ KASASIYLA alır, en çok 50 araba. Günlük kira, arabanın bugünkü değerinin %0,8-2,5'i; 1-7 gün, peşin. Kiranın yıpranma payı (tavsiyenin günde %0,4'ü) gider yazılır, günlük kâr dağıtımında ortaklara ödenmez, yeni araba almak için kasada kalır.
--  4) Şirketin arabası crs_arac.sahip_sirket ile tutulur; user_id o an kullanan kiracıdır (boştaysa null). Yapay müşteri yoktur: pazar_hesapla ve pazar_tick bu sektörü atlar.
--  5) Ortak ya da yönetici kendi şirketinden kiralayamaz, alamaz; aynı cihazdakiler de (crs_yasak, iliskili).
-- oto_bayi'den SONRA çalışır, iki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
alter table oyun.crs_arac add column if not exists sahip_sirket bigint references oyun.sirketler(id) on delete set null;
alter table oyun.crs_arac add column if not exists ziyaret int not null default 0;
alter table oyun.crs_arac add column if not exists ilk_zaman timestamptz;
alter table oyun.crs_arac add column if not exists sahip_sayisi int not null default 1;
alter table oyun.crs_arac add column if not exists defter numeric;
alter table oyun.crs_arac add column if not exists kira_gunluk numeric;
alter table oyun.crs_arac add column if not exists kira_acik boolean not null default true;
alter table oyun.crs_arac alter column user_id drop not null;
do $g$ begin if exists (select 1 from pg_constraint where conrelid = 'oyun.crs_arac'::regclass and conname = 'crs_arac_user_id_fkey' and confdeltype = 'c') then
  alter table oyun.crs_arac drop constraint crs_arac_user_id_fkey; alter table oyun.crs_arac add constraint crs_arac_user_id_fkey foreign key (user_id) references oyun.profiller(id) on delete set null; end if; end $g$;
create index if not exists crs_arac_filo on oyun.crs_arac(sahip_sirket) where sahip_sirket is not null;
alter table oyun.plk_ayar add column if not exists filo_alt numeric not null default .008;
alter table oyun.plk_ayar add column if not exists filo_ust numeric not null default .025;
alter table oyun.plk_ayar add column if not exists filo_yipranma numeric not null default .004;
alter table oyun.plk_ayar add column if not exists filo_en_cok int not null default 50;
alter table oyun.plk_ayar add column if not exists el2_alt numeric not null default .80;
alter table oyun.plk_ayar add column if not exists el2_ust numeric not null default 1.05;

-- ------------------------------------------------------------------ yeni şirket türü
do $g$ begin
  if not exists (select 1 from pg_constraint where conrelid = 'oyun.sirketler'::regclass and conname = 'sirketler_sektor_check' and pg_get_constraintdef(oid) like '%arac_kiralama%') and exists (select 1 from pg_constraint where conrelid = 'oyun.sirketler'::regclass and conname = 'sirketler_sektor_check') then
    execute (select format('alter table oyun.sirketler drop constraint sirketler_sektor_check, add constraint sirketler_sektor_check %s not valid', replace(replace(pg_get_constraintdef(oid), ' NOT VALID', ''), '''oto_galeri''::text', '''oto_galeri''::text, ''arac_kiralama''::text')) from pg_constraint where conrelid = 'oyun.sirketler'::regclass and conname = 'sirketler_sektor_check');
    alter table oyun.sirketler validate constraint sirketler_sektor_check;
  end if;
  insert into oyun.pazar_sektor(kod, ad, aciklama, bakanlik, min_sermaye, taban, esneklik, kapasite, personel, sabit, dis, sira)
    select 'arac_kiralama', 'Araç Kiralama Şirketi', 'Bayiden ya da 2. elden araba alır, oyunculara 1-7 günlüğüne kiraya verir. Kira peşin ödenir.', bakanlik, 500000, taban, esneklik, kapasite, personel, sabit, dis, 36 from oyun.pazar_sektor where kod = 'oto_galeri' on conflict (kod) do nothing;
  insert into oyun.sektor_yetki(sektor, ad, bakanlik) select 'arac_kiralama', 'Araç Kiralama Şirketi', 'ticaret' where not exists (select 1 from oyun.sektor_yetki where sektor = 'arac_kiralama');
end $g$;
select oyun_yonetim.yama('oyun.ilan_sektor_ad(text)', $a$when 'oto_galeri' then 'Oto galeri'$a$, $b$when 'oto_galeri' then 'Oto galeri' when 'arac_kiralama' then 'Araç kiralama'$b$);
select oyun_yonetim.yama('oyun.sokak_sektor_kanal(text)', $a$'oto_galeri','oto_servis'$a$, $b$'oto_galeri','arac_kiralama','oto_servis'$b$);
-- Yapay pazar geliri yok; kâr dağıtımı stoklu işletmelerle aynı saatte
select oyun_yonetim.yama('oyun.pazar_hesapla(bigint)', $a$if exists(select 1 from oyun.npc_urun_katalog n where n.sektor=s.sektor) then return; end if;$a$, $b$if s.sektor='arac_kiralama' or exists(select 1 from oyun.npc_urun_katalog n where n.sektor=s.sektor) then return; end if;$b$);
select oyun_yonetim.yama('oyun.pazar_tick()', $a$where np.sektor=s.sektor)$a$, $b$where np.sektor=s.sektor) and s.sektor<>'arac_kiralama'$b$);
select oyun_yonetim.yama('oyun.npc_kar_dagitim_tick()', $a$   WHERE c.aktif
     AND EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor)$a$, $b$   WHERE c.aktif
     AND (c.sektor='arac_kiralama' OR EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor))$b$);
select oyun_yonetim.yama('oyun.npc_kar_dagitim_tick()', $a$       AND EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor)
    ORDER BY c.id$a$, $b$       AND (c.sektor='arac_kiralama' OR EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor))
    ORDER BY c.id$b$);
select oyun_yonetim.yama('public.pazar_detay(bigint)', $a$'npc_magaza', exists ($a$, $b$'npc_magaza', s.sektor = 'arac_kiralama' or exists ($b$);
select oyun_yonetim.yama('public.sirket_sube_ac_ilde(bigint,integer)', $a$ select ad into city from oyun.iller where id=p_il;$a$, $b$ if s.sektor='arac_kiralama' then raise exception 'Araç kiralama şirketinin şubeye ihtiyacı yok: arabaların her ilden kiralanır.';end if;
 select ad into city from oyun.iller where id=p_il;$b$);

-- ------------------------------------------------------------------ değer
create or replace function oyun.oto_deger(p_model text, p_ilk timestamptz, p_ziyaret int) returns numeric language sql stable set search_path = '' as $f$
  select round(m.fiyat * greatest(.30, .92 - least(.30, .003 * greatest(0, floor(extract(epoch from oyun.simdi() - p_ilk) / 86400))) - least(.30, .0005 * p_ziyaret))) from oyun.plk_model m where m.kod = p_model $f$;
create or replace function oyun.oto_deger(x oyun.crs_arac) returns numeric language sql stable set search_path = '' as $f$ select oyun.oto_deger(x.model, coalesce(x.ilk_zaman, x.zaman), x.ziyaret) $f$;
-- Oyuna hızlı satış: ödenen ile bugünkü değerin küçüğünün %85'i (noter ayrıca düşülür)
create or replace function oyun.oto_geri(x oyun.crs_arac) returns numeric language sql stable set search_path = '' as $f$ select floor(least(x.fiyat, oyun.oto_deger(x)) * a.sat_oran) from oyun.plk_ayar a where a.id $f$;
-- Günlük kira: sahibinin yazdığı, yazmadıysa değerin %1,5'i; her durumda değerin %2,5'ini geçmez
create or replace function oyun.oto_kira(x oyun.crs_arac) returns numeric language sql stable set search_path = '' as $f$ select least(coalesce(x.kira_gunluk, round(oyun.oto_deger(x) * .015)), floor(oyun.oto_deger(x) * a.filo_ust)) from oyun.plk_ayar a where a.id $f$;
create or replace function oyun.oto_renk_ad(p_model text, p_renk int) returns text language sql immutable set search_path = '' as $f$
  select case p_model when 'halk' then (array['Şeker beyazı','Mercan','Gök mavisi'])[p_renk + 1] when 'aile' then (array['Gümüş','Gece mavisi','Kiremit'])[p_renk + 1] when 'suv' then (array['Lacivert','Zümrüt','Kar beyazı'])[p_renk + 1] when 'luks' then (array['Siyah inci','Bordo','Şampanya'])[p_renk + 1] when 'makam' then 'Siyah' end $f$;
create or replace function oyun.oto_json(x oyun.crs_arac) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', x.id, 'model', x.model, 'renk', x.renk, 'ad', m.ad, 'gun', greatest(0, floor(extract(epoch from oyun.simdi() - coalesce(x.ilk_zaman, x.zaman)) / 86400)), 'ilk', coalesce(x.ilk_zaman, x.zaman), 'ziyaret', x.ziyaret, 'sahip', x.sahip_sayisi, 'deger', oyun.oto_deger(x), 'sifir', m.fiyat, 'sirket', (select s.ad from oyun.sirketler s where s.id = x.sahip_sirket)) from oyun.plk_model m where m.kod = x.model $f$;
create or replace function oyun.oto_filo_deger(p_sirket bigint) returns numeric language sql stable set search_path = '' as $f$ select coalesce(sum(least(coalesce(x.defter, x.fiyat), oyun.oto_deger(x))), 0) from oyun.crs_arac x where x.sahip_sirket = p_sirket and x.model is not null $f$;
-- Filo şirketin malıdır: defter değeri ve tasfiye bunu sayar
select oyun_yonetim.yama('oyun.sirket_defter(bigint)', $a$   + coalesce((SELECT sum(adet * alis_ortalama) FROM oyun.npc_stok WHERE sirket_id=s.id),0)$a$, $b$   + coalesce((SELECT sum(adet * alis_ortalama) FROM oyun.npc_stok WHERE sirket_id=s.id),0) + oyun.oto_filo_deger(s.id)$b$);
select oyun_yonetim.yama('oyun.sm_tasfiye_hesap(bigint)', $a$floor(0.9 * (oyun.tasfiye_stok_degeri(s.id)$a$, $b$floor(0.9 * (oyun.tasfiye_stok_degeri(s.id) + oyun.oto_filo_deger(s.id)$b$);
select oyun_yonetim.yama('oyun.genel_kurul_kapat(bigint,boolean)', $a$          oyun.tasfiye_stok_degeri(s.id)
$a$, $b$          oyun.tasfiye_stok_degeri(s.id) + oyun.oto_filo_deger(s.id)
$b$);

-- ------------------------------------------------------------------ garaj, makam ziyareti
-- Ercan 21.03/21.05: "makam ziyaretine makam aracı değil diğer araçlarla da gidilebilsin" · "makam aracı sadece cumhurbaşkanı, bakanlar ve cumhurbaşkanı yardımcılarında olsun" · "makam arabası da diğer oyunculara satılabilsin"
-- Makam aracı ve arabadaki kırmızı plaka yalnız Cumhurbaşkanı, yardımcıları, bakan, milletvekili ve belediye başkanına verilir (21.11: "milletvekili ve belediye başkanlarında makam arabası olsun"). Sohbetteki makam plakası (m2_makamda) değişmedi.
create or replace function oyun.oto_makamli(u uuid) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur in ('cb', 'cb_yardimcisi', 'bakan', 'mv', 'bel') and (m.bit is null or m.bit > oyun.simdi())) $f$;
-- Ziyarete gidilen araba: oyuncunun seçtiği; seçmediyse Cumhurbaşkanında makam aracı, öbürlerinde kendi arabası
create table if not exists oyun.plk_secim (user_id uuid primary key references oyun.profiller(id) on delete cascade, ref text not null, zaman timestamptz not null default now());
alter table oyun.plk_secim enable row level security; revoke all on oyun.plk_secim from public, anon, authenticated;
create or replace function oyun.plk_binek(u uuid) returns jsonb language sql stable set search_path to '' as $f$
  with b as (select coalesce(oyun.cb_kim() = u, false) cb, oyun.oto_makamli(u) mk, coalesce((select x.ref from oyun.plk_secim x where x.user_id = u), '') sec),
    s as (select g.ref, g.arac_id, g.model, g.renk, q.metin, q.tur from b cross join oyun.plk_araclar(u) g left join oyun.plk_plaka q on q.user_id = u and (q.arac_id = g.arac_id or q.eser_id = g.eser_id) where g.borc = 0 order by g.ref = b.sec desc, coalesce(q.tur, '') = 'seckin' desc, q.id is not null desc, g.fiyat desc limit 1)
  select case when not oyun.uzaktan_modul_acik('araba') then null
    when (b.cb or b.mk) and (b.sec = 'makam' or not exists (select 1 from s) or b.cb and not exists (select 1 from s where s.ref = b.sec)) then
      case when b.cb then jsonb_build_object('ref', 'makam', 'model', 'makam', 'renk', 0, 'plaka', null, 'tur', 'cb')
      else jsonb_build_object('ref', 'makam', 'model', 'makam', 'renk', 0, 'plaka', (select metin from oyun.plk_plaka where user_id = u and ana), 'tur', case (select tur from oyun.plk_plaka where user_id = u and ana) when 'seckin' then 'makam_seckin' else 'makam' end) end
    else (select jsonb_build_object('ref', s.ref, 'arac', s.arac_id, 'model', s.model, 'renk', s.renk, 'plaka', s.metin, 'tur', case when s.metin is null then null when b.mk then case s.tur when 'seckin' then 'makam_seckin' else 'makam' end else s.tur end) from s) end from b $f$;
create or replace function public.carsi_binek_sec(p_ref text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu();
begin
  if p_ref = 'makam' then if not oyun.oto_makamli(p.id) then raise exception 'Makam aracı yalnız Cumhurbaşkanı, yardımcıları, bakanlar, milletvekilleri ve belediye başkanlarına verilir.'; end if;
  elsif p_ref is null or not exists (select 1 from oyun.plk_araclar(p.id) g where g.ref = p_ref) then raise exception 'Bu araba garajında değil.';
  elsif exists (select 1 from oyun.plk_araclar(p.id) g where g.ref = p_ref and g.borc > 0) then raise exception 'Önce bu arabanın borcunu öde.'; end if;
  insert into oyun.plk_secim(user_id, ref, zaman) values (p.id, p_ref, oyun.simdi()) on conflict (user_id) do update set ref = excluded.ref, zaman = excluded.zaman;
  return oyun.plk_binek(p.id);
end $f$;
select oyun_yonetim.yama('public.carsi_garajim()', $a$'makam', oyun.m2_makamda(p.id)$a$, $b$'makam', oyun.oto_makamli(p.id)$b$);
select oyun_yonetim.yama('public.carsi_garaj(text)', $a$mk := oyun.m2_makamda(h.id);$a$, $b$mk := oyun.oto_makamli(h.id);$b$);
-- Makam aracının modeli bayilerde herkese satılır (Başkent, yalnız siyah). Alanın plakası kendi plakasıdır; kırmızı plaka göreve aittir
insert into oyun.npc_urun_katalog(kod, sektor, ad, alis_ref, satis_ref, gunluk_talep) values ('oto_makam', 'oto_galeri', 'Başkent (adet)', 2040000, 2400000, 2) on conflict (kod) do nothing;
insert into oyun.plk_model(kod, ad, tip, tur, sira, urun, fiyat, satilik) values ('makam', 'Başkent', 0, 'Makam sedanı', 5, 'oto_makam', 2400000, true) on conflict (kod) do nothing;
select oyun_yonetim.yama('oyun.plk_galeri_al(oyun.profiller,text,integer,integer,numeric,bigint)', $a$p_renk not between 0 and 2 then$a$, $b$p_renk not between 0 and (case m.kod when 'makam' then 0 else 2 end) then$b$);
create or replace function public.carsi_gelis(p_kad text) returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad); b jsonb := oyun.plk_binek(p.id); t timestamptz := oyun.simdi(); g date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; v_yeni boolean;
begin
  if h.id is null or b is null then return null; end if;
  if h.id <> p.id then
    insert into oyun.plk_gelis(ev, konuk, gun, zaman, model, renk, plaka, tur) values (h.id, p.id, g, t, b ->> 'model', (b ->> 'renk')::smallint, b ->> 'plaka', b ->> 'tur')
      on conflict (ev, konuk, gun) do update set zaman = excluded.zaman, model = excluded.model, renk = excluded.renk, plaka = excluded.plaka, tur = excluded.tur returning xmax = 0 into v_yeni;
    if v_yeni and b ->> 'arac' is not null and (select count(*) from oyun.plk_gelis x where x.konuk = p.id and x.gun = g) <= 10 then update oyun.crs_arac set ziyaret = ziyaret + 1 where id = (b ->> 'arac')::bigint; end if;
  end if;
  return b - 'arac' - 'ref';
end $f$;
select oyun_yonetim.yama('oyun.plk_gider_tick()', $a$where x.model is not null and x.kira_bitis is null$a$, $b$where x.model is not null and x.user_id is not null and x.kira_bitis is null$b$);
select oyun_yonetim.yama('oyun.plk_gider_tick()', $a$(Çarşı › Garajım)$a$, $b$(Otomotiv › Garajım)$b$);
select oyun_yonetim.yama('oyun.plk_ver(uuid,text,text,timestamptz)', $a$(Çarşı › Garajım)$a$, $b$(Otomotiv › Garajım)$b$);
select oyun_yonetim.yama('oyun.plk_bayi_tick()', $a$where x.kira_bitis <= t$a$, $b$where x.kira_maliyet is not null and x.kira_bitis <= t$b$);
select oyun_yonetim.yama('public.carsi_garajim()', $a$'kira', g.kira_bitis, 'satis', case when g.satilir then oyun.plk_geri(g.model, g.fiyat) - round(oyun.plk_geri(g.model, g.fiyat) * a.noter_oran) end,$a$,
  $b$'kira', g.kira_bitis, 'ek', (select oyun.oto_json(x) || jsonb_build_object('ilan', (select i.id from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda' limit 1)) from oyun.crs_arac x where x.id = g.arac_id), 'satis', case when g.satilir then (select oyun.oto_geri(x) - round(oyun.oto_geri(x) * a.noter_oran) from oyun.crs_arac x where x.id = g.arac_id) end,$b$);
select oyun_yonetim.yama('public.carsi_garajim()', $a$'gelen', coalesce($a$, $b$'filo', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'ad', s.ad) order by s.id) from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif and s.sektor = 'arac_kiralama' where o.user_id = p.id and oyun.sirket_yonetici_mi(s.id, p.id)), '[]'), 'gelen', coalesce($b$);
create or replace function public.carsi_arac_sat(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; x oyun.crs_arac; b numeric; nt numeric; od numeric;
begin
  select * into a from oyun.plk_ayar where id; perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text));
  select * into x from oyun.crs_arac where id = p_id and user_id = p.id for update; if x.id is null then raise exception 'Bu araba garajında değil.'; end if; if x.kira_bitis is not null or x.sahip_sirket is not null then raise exception 'Kiralık araba satılamaz.'; end if; if x.model is null then raise exception 'Bu araba geri satılamaz.'; end if;
  b := oyun.oto_geri(x); nt := round(b * a.noter_oran); od := greatest(0, b - nt - x.borc); perform oyun.ilan_kapat(i.id, 'gecersiz', false) from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda';
  delete from oyun.crs_arac where id = x.id; if od > 0 then perform oyun.para_islem(p.id, od, 'arac', format('Hızlı araç satışı: %s', (select ad from oyun.plk_model where kod = x.model)), t); end if;
  perform oyun.hazine_kaydet('dolayli_vergi', (nt + least(x.borc, b - nt)) / oyun.pazar_tl_milyar(), 'Araç noter harcı');
  return jsonb_build_object('tutar', od);
end $f$;

-- ------------------------------------------------------------------ İlan Meydanı: otomobil
alter table oyun.ilanlar drop constraint if exists ilanlar_kategori_check, add constraint ilanlar_kategori_check check (kategori in ('konut','isyeri','arsa','sirket','hisse','gazete','tv','dergi','otomobil'));
alter table oyun.ilanlar drop constraint if exists ilanlar_varlik_check, add constraint ilanlar_varlik_check check (varlik in ('tapu','bolum','sirket','hisse','gazete','tv','dergi','arac'));
insert into oyun.ilan_ayar(kod, ad, tutar, gun, aciklama, sira) select 'ilan_arac', 'Otomobil ilanı', 500, 30, 'Otomobil ilanı 30 gün yayında kalır.', 7 where not exists (select 1 from oyun.ilan_ayar where kod = 'ilan_arac');
create or replace function oyun.oto_ilan_engel(p_arac bigint, p_satici uuid) returns text language sql stable set search_path = '' as $f$
  select case when x.id is null or x.model is null then 'Bu araba satılamaz.' when x.sahip_sirket is null then case when x.user_id is distinct from p_satici then 'Bu araba sana ait değil.' when x.kira_bitis is not null then 'Kiralık araba satılamaz.' end
    when not oyun.sirket_yonetici_mi(x.sahip_sirket, p_satici) or not exists (select 1 from oyun.sirketler s where s.id = x.sahip_sirket and s.aktif) then 'Bu araba sana ait değil.' when x.user_id is not null then 'Bu araba şu an kirada. Süresi bitince satılığa çıkarabilirsin.' end
  from (select 1) b left join oyun.crs_arac x on x.id = p_arac $f$;
create or replace function oyun.oto_alici(p_arac bigint, u uuid) returns void language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); en int; x oyun.crs_arac;
begin
  select * into x from oyun.crs_arac where id = p_arac; if x.sahip_sirket is not null and oyun.crs_yasak(x.sahip_sirket, u) then raise exception 'Ortağı ya da yöneticisi olduğun şirketin arabasını alamazsın.'; end if;
  select arac_en_cok into en from oyun.crs_ayar where id; if (select count(*) from oyun.crs_arac where user_id = u and (kira_bitis is null or kira_bitis > t)) >= en then raise exception 'Garajda en çok % araç durabilir. Önce birini sat.', en; end if;
end $f$;
-- 2. el devri. Alıcı şirketse (oturum ayarı oyun.oto_sirket) para şirket kasasından çıkar, araba filoya girer
create or replace function oyun.oto_devret(i oyun.ilanlar, p_alici uuid, p_bedel numeric, p_emanet numeric, p_teklif bigint) returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); a oyun.plk_ayar; x oyun.crs_arac; m oyun.plk_model; al bigint := nullif(current_setting('oyun.oto_sirket', true), '')::bigint; sa oyun.sirketler; ss oyun.sirketler; nt numeric; od numeric; ad text; sad text; r record; v_engel text; k bigint;
begin
  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if; select * into a from oyun.plk_ayar where id;
  perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p_alici::text)); select * into x from oyun.crs_arac where id = i.varlik_id;
  for k in select z from unnest(array[al, x.sahip_sirket]) z where z is not null order by z loop perform pg_advisory_xact_lock(98763, hashtext(k::text)); end loop;
  select * into x from oyun.crs_arac where id = i.varlik_id for update; v_engel := oyun.oto_ilan_engel(i.varlik_id, i.satici); if v_engel is not null then raise exception 'Satıcı bu arabayı artık satamıyor; ilan geçersiz.'; end if;
  select * into m from oyun.plk_model where kod = x.model; select kad into ad from oyun.profiller where id = p_alici; select kad into sad from oyun.profiller where id = i.satici; nt := round(p_bedel * a.noter_oran);
  if al is null then perform oyun.oto_alici(x.id, p_alici); od := p_bedel - coalesce(p_emanet, 0);
    if od <> 0 then perform oyun.para_islem(p_alici, -od, case when od > 0 then 'arac' else 'iade' end, format('İlan #%s: %s', oyun.ilan_no(i.id), case when od > 0 then '2. el ' || m.ad || ' alımı' else 'emanet farkı iade edildi' end), t); end if;
  else
    select * into sa from oyun.sirketler where id = al and aktif and sektor = 'arac_kiralama' for update; if sa.id is null or not oyun.sirket_yonetici_mi(al, p_alici) then raise exception 'Bu şirketi yönetme yetkin yok.'; end if;
    if oyun.crs_yasak(al, i.satici) or x.sahip_sirket is not null and oyun.crs_yasak(x.sahip_sirket, p_alici) then raise exception 'Kendi araban ya da ortağının arabası şirkete satılamaz.'; end if;
    if (select count(*) from oyun.crs_arac where sahip_sirket = al) >= a.filo_en_cok then raise exception 'Filoda en çok % araba olabilir.', a.filo_en_cok; end if;
    if sa.kasa < p_bedel then raise exception 'Şirket kasasında % ₺ var, araba % ₺.', oyun.tl(floor(sa.kasa)), oyun.tl(p_bedel); end if;
    update oyun.sirketler set kasa = kasa - p_bedel, son_islem = t where id = al; insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (al, t, -p_bedel, format('Filoya araba alındı: 2. el %s (%s). Gider değil, şirketin malı.', m.ad, sad), 0, 0, 0);
  end if;
  if x.sahip_sirket is null then
    od := greatest(0, p_bedel - nt - x.borc); perform oyun.para_islem(i.satici, od, 'arac', format('İlan #%s: 2. el %s satışı (%%3 noter%s düşüldü)', oyun.ilan_no(i.id), m.ad, case when x.borc > 0 then ' ve vergi borcu' else '' end), t, nt);
    perform oyun.hazine_kaydet('dolayli_vergi', (nt + least(x.borc, p_bedel - nt)) / oyun.pazar_tl_milyar(), 'Araç noter harcı');
  else select * into ss from oyun.sirketler where id = x.sahip_sirket for update; od := p_bedel - nt; perform oyun.plk_gelir(ss, m.urun, p_bedel, coalesce(x.defter, x.fiyat), nt, format('Filodan araba satışı: %s, %s', m.ad, ad), t); end if;
  update oyun.plk_plaka set arac_id = null where arac_id = x.id;
  update oyun.crs_arac set user_id = case when al is null then p_alici end, sahip_sirket = al, fiyat = p_bedel, defter = case when al is not null then p_bedel end, zaman = t, ilk_zaman = coalesce(x.ilk_zaman, x.zaman), sahip_sayisi = x.sahip_sayisi + 1, borc = 0, vergi_son = t, kira_bitis = null, kira_gunluk = null, kira_acik = true where id = x.id;
  if al is null then perform oyun.plk_oto(p_alici, null, x.id); end if;
  update oyun.ilanlar set durum = 'satildi', alici = p_alici, satis_bedeli = p_bedel, kapanis = t where id = i.id;
  if p_teklif is not null then update oyun.ilan_teklifler set durum = 'kabul', emanet = 0, sonuc = t where id = p_teklif; end if;
  for r in select tk.id from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.durum in ('bekliyor', 'karsi') and tk.id is distinct from p_teklif loop perform oyun.ilan_teklif_kapat(r.id, 'kapandi', format('“%s” ilanı başka bir alıcıya satıldı; teklif emanetin iade edildi.', i.baslik)); end loop;
  if nt > 0 then perform oyun.masak_cift_kontrol(i.satici, p_alici, p_bedel); end if;
  perform oyun.bildir(i.satici, format('Araban satıldı: %s, %s ₺. Alan: %s. Noter düşülünce %s %s ₺ geçti.', m.ad, oyun.tl(p_bedel), coalesce(sa.ad, ad), case when ss.id is null then 'eline' else ss.ad || ' şirketine' end, oyun.tl(od)), t);
  perform oyun.bildir(p_alici, format('Hayırlı olsun! 2. el %s artık %s. Ödenen %s ₺, satan %s.', m.ad, case when al is null then 'garajında' else sa.ad || ' filosunda' end, oyun.tl(p_bedel), coalesce(ss.ad, sad)), t);
  return jsonb_build_object('tamam', true, 'ilan', i.id, 'bedel', p_bedel, 'odenen', p_bedel, 'saticiya', od, 'harc', 0, 'arac', x.id);
end $f$;
select oyun_yonetim.yama('oyun.ilan_devret(bigint,uuid,numeric,numeric,bigint)', $a$perform oyun.iliskili_hata(); end if;$a$, $b$perform oyun.iliskili_hata(); end if;
  if i.varlik = 'arac' then return oyun.oto_devret(i, p_alici, p_bedel, p_emanet, p_teklif); end if;$b$);
select oyun_yonetim.yama('oyun.ilan_gecerli(bigint)', $a$  if i.varlik = 'tapu' then$a$, $b$  if i.varlik = 'arac' then return oyun.oto_ilan_engel(i.varlik_id, i.satici) is null;
  elsif i.varlik = 'tapu' then$b$);
select oyun_yonetim.yama('oyun.ilan_varlik_temizle(text,bigint)', $a$'gazete','tv','dergi')$a$, $b$'gazete','tv','dergi','arac')$b$);
select oyun_yonetim.yama('oyun.ilan_tip_ad(text)', $a$when 'dergi' then 'Karikatür dergisi'$a$, $b$when 'dergi' then 'Karikatür dergisi' when 'arac' then 'Otomobil'$b$);
select oyun_yonetim.yama('oyun.ilan_bant(text,bigint,numeric)', $a$  elsif p_varlik = 'tv' then$a$, $b$  elsif p_varlik = 'arac' then
    select oyun.oto_deger(x), ceil(oyun.oto_deger(x) * a.el2_alt), floor(oyun.oto_deger(x) * a.el2_ust) into rayic, alt, ust from oyun.crs_arac x, oyun.plk_ayar a where x.id = p_id and a.id;
  elsif p_varlik = 'tv' then$b$);
select oyun_yonetim.yama('oyun.ilan_ozet(bigint,uuid)', $a$declare i oyun.ilanlar; v_t$a$, $b$declare i oyun.ilanlar; v_ar jsonb; v_t$b$);
select oyun_yonetim.yama('oyun.ilan_ozet(bigint,uuid)', $a$  if i.varlik = 'tapu' then$a$, $b$  if i.varlik = 'arac' then
    v_gorsel := 'arac'; select oyun.oto_json(x) into v_ar from oyun.crs_arac x where x.id = i.varlik_id and x.model is not null;
    v_oz := case when v_ar is null then 'Otomobil' else format('%s · %s · %s · %s makam ziyareti', v_ar ->> 'ad', oyun.oto_renk_ad(v_ar ->> 'model', (v_ar ->> 'renk')::int), case when (v_ar ->> 'gun')::int = 0 then 'bugün alınmış' else (v_ar ->> 'gun') || ' günlük' end, v_ar ->> 'ziyaret') end;
  elsif i.varlik = 'tapu' then$b$);
select oyun_yonetim.yama('oyun.ilan_ozet(bigint,uuid)', $a$'satis_bedeli', i.satis_bedeli);$a$, $b$'satis_bedeli', i.satis_bedeli, 'arac', v_ar);$b$);
select oyun_yonetim.yama('public.ilan_detay(bigint)', $a$  if i.varlik = 'tapu' then$a$, $b$  if i.varlik = 'arac' then
    select jsonb_build_array(jsonb_build_array('Model', j ->> 'ad'), jsonb_build_array('Renk', oyun.oto_renk_ad(j ->> 'model', (j ->> 'renk')::int)), jsonb_build_array('İlk satış', oyun.ilan_tarih((j ->> 'ilk')::timestamptz)), jsonb_build_array('Yaşı', j ->> 'gun' || ' gün'),
        jsonb_build_array('Makam ziyareti', j ->> 'ziyaret'), jsonb_build_array('Kaçıncı sahibinde', (j ->> 'sahip') || '. sahibinde'), jsonb_build_array('Bugünkü değeri', oyun.tl((j ->> 'deger')::numeric) || ' ₺'), jsonb_build_array('Sıfırının tavsiye fiyatı', oyun.tl((j ->> 'sifir')::numeric) || ' ₺'), jsonb_build_array('Satan', coalesce(j ->> 'sirket', 'Sahibinden')), jsonb_build_array('Plaka', 'Satıcıda kalır'))
      into v_bilgi from oyun.crs_arac x cross join lateral oyun.oto_json(x) j where x.id = i.varlik_id; v_bilgi := coalesce(v_bilgi, '[]'::jsonb);
  elsif i.varlik = 'tapu' then$b$);
select oyun_yonetim.yama('public.ilan_detay(bigint)', $a$'satici_harc_oran', case when$a$, $b$'satici_harc_oran', case when i.varlik = 'arac' then 3 when$b$);
select oyun_yonetim.yama('public.ilan_meydani(jsonb)', $a$'gazete','tv','dergi']
                     when 'emlak'$a$, $b$'gazete','tv','dergi','otomobil']
                     when 'emlak'$b$);
select oyun_yonetim.yama('public.ilan_meydani(jsonb)', $a$      'acil',   count(*)$a$, $b$      'otomobil', count(*) filter (where i.kategori = 'otomobil'),
      'acil',   count(*)$b$);
select oyun_yonetim.yama('public.ilan_meydani(jsonb)', $a$            or exists (select 1 from oyun.tv_kanal tk$a$, $b$            or exists (select 1 from oyun.crs_arac ca join oyun.plk_model cm on cm.kod = ca.model where i.varlik = 'arac' and ca.id = i.varlik_id and oyun.arama_katla(cm.ad) like v_desen)
            or exists (select 1 from oyun.tv_kanal tk$b$);
select oyun_yonetim.yama('public.ilan_varliklarim()', $a$    'aktif', (select count(*)$a$, $b$    'araclar', case when not oyun.uzaktan_modul_acik('araba') then '[]'::jsonb else coalesce((select jsonb_agg(oyun.oto_json(x) || jsonb_build_object('varlik', 'arac', 'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.oto_ilan_engel(x.id, p.id),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda')) order by x.sahip_sirket nulls first, x.id)
      from oyun.crs_arac x cross join lateral oyun.ilan_bant('arac', x.id, null) b where x.model is not null and (x.user_id = p.id and x.kira_bitis is null and x.sahip_sirket is null
        or x.sahip_sirket in (select o.sirket_id from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif and s.sektor = 'arac_kiralama' where o.user_id = p.id and oyun.sirket_yonetici_mi(s.id, p.id)))), '[]'::jsonb) end,
    'aktif', (select count(*)$b$);
select oyun_yonetim.yama('public.ilan_ver(jsonb)', $a$'gazete','tv','dergi') or v_id is null$a$, $b$'gazete','tv','dergi','arac') or v_id is null$b$);
select oyun_yonetim.yama('public.ilan_ver(jsonb)', $a$  if v_varlik = 'tapu' then$a$, $b$  if v_varlik = 'arac' then
    if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if;
    perform 1 from oyun.crs_arac where id = v_id for update; if oyun.oto_ilan_engel(v_id, p.id) is not null then raise exception '%', oyun.oto_ilan_engel(v_id, p.id); end if;
    v_kategori := 'otomobil'; v_il := p.il_id; v_pay := null;
  elsif v_varlik = 'tapu' then$b$);
select oyun_yonetim.yama('public.ilan_ver(jsonb)', $a$v_kod := case when$a$, $b$v_kod := case when v_varlik = 'arac' then 'ilan_arac' when$b$);
select oyun_yonetim.yama('public.ilan_teklif_ver(bigint,numeric,text)', $a$perform oyun.ilan_gazete_alici(p.id); end if;$a$, $b$perform oyun.ilan_gazete_alici(p.id); end if;
  if i.varlik = 'arac' then perform oyun.oto_alici(i.varlik_id, p.id); end if;$b$);
select oyun_yonetim.yama('public.ilan_teklif_ver(bigint,numeric,text)', $a$then 'emlak' else 'sirket' end;$a$, $b$then 'emlak' when i.varlik = 'arac' then 'arac' else 'sirket' end;$b$);

-- ------------------------------------------------------------------ Otomotiv ekranları
create or replace function oyun.oto_musait(x oyun.crs_arac) returns boolean language sql stable set search_path = '' as $f$
  select x.sahip_sirket is not null and x.model is not null and x.user_id is null and x.kira_acik and not exists (select 1 from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda') and exists (select 1 from oyun.sirketler s where s.id = x.sahip_sirket and s.aktif) $f$;
create or replace function public.oto_ozet() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('sifir', (select jsonb_build_object('bayi', count(distinct x.sirket_id), 'adet', coalesce(sum(x.adet), 0), 'en_ucuz', min(x.satis_fiyati)) from oyun.npc_stok x join oyun.plk_model m on m.urun = x.urun and m.satilik join oyun.sirketler s on s.id = x.sirket_id and s.aktif and s.sektor = 'oto_galeri' where x.adet > 0 and x.satis_fiyati > 0),
    'el2', (select jsonb_build_object('adet', count(*), 'en_ucuz', min(i.fiyat)) from oyun.ilanlar i where i.varlik = 'arac' and i.durum = 'yayinda' and i.bitis > t),
    'kiralik', (select jsonb_build_object('adet', count(*), 'en_ucuz', min(oyun.oto_kira(x)), 'sirket', count(distinct x.sahip_sirket)) from oyun.crs_arac x where x.sahip_sirket is not null and oyun.oto_musait(x)));
end $f$;
create or replace function public.oto_ilanlar() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu();
begin return coalesce((select jsonb_agg(oyun.ilan_ozet(q.id, p.id) order by q.fiyat, q.id) from (select i.id, i.fiyat from oyun.ilanlar i where i.varlik = 'arac' and i.durum = 'yayinda' and i.bitis > oyun.simdi() order by i.fiyat, i.id limit 200) q), '[]'); end $f$;
create or replace function public.oto_kiraliklar() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu();
begin
  return coalesce((select jsonb_agg(oyun.oto_json(x) || jsonb_build_object('kira', oyun.oto_kira(x), 'sirket_id', x.sahip_sirket, 'kisi', oyun.crs_kisi(oyun.sirket_karar_sahibi(x.sahip_sirket)), 'yasak', oyun.crs_yasak(x.sahip_sirket, p.id)) order by oyun.oto_kira(x), x.id)
    from (select * from oyun.crs_arac c where c.sahip_sirket is not null and c.user_id is null order by c.id limit 400) q join oyun.crs_arac x on x.id = q.id where oyun.oto_musait(x)), '[]');
end $f$;
create or replace function public.oto_kirala(p_arac bigint, p_gun int, p_fiyat numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; x oyun.crs_arac; m oyun.plk_model; s oyun.sirketler; en int; f numeric; yp numeric; net numeric; h uuid; bit timestamptz; v_kisi text := oyun.crs_kisi(p.id) ->> 'ad';
begin
  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araç kiralama şu an kapalı.'; end if; if p_gun is null or p_gun not between 1 and 7 then raise exception 'Araba en az 1, en çok 7 günlüğüne kiralanır.'; end if;
  perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text)); select arac_en_cok into en from oyun.crs_ayar where id;
  if (select count(*) from oyun.crs_arac where user_id = p.id and (kira_bitis is null or kira_bitis > t)) >= en then raise exception 'Garajında en çok % araç durabilir. Önce birini sat.', en; end if;
  select * into x from oyun.crs_arac where id = p_arac; if x.sahip_sirket is null then raise exception 'Bu araba artık kiralık değil.'; end if; if oyun.crs_yasak(x.sahip_sirket, p.id) then raise exception 'Ortağı ya da yöneticisi olduğun şirketten araba kiralayamazsın.'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(x.sahip_sirket::text)); select * into s from oyun.sirketler where id = x.sahip_sirket for update; select * into x from oyun.crs_arac where id = p_arac for update; if x.id is null or not oyun.oto_musait(x) then raise exception 'Bu araba az önce kiralandı ya da çekildi. Başka birini seç.'; end if;
  select * into a from oyun.plk_ayar where id; select * into m from oyun.plk_model where kod = x.model; f := oyun.oto_kira(x); if p_fiyat is distinct from f then raise exception 'Fiyat değişti: günlüğü % ₺. Yeniden bak.', oyun.tl(f); end if;
  bit := t + make_interval(days => p_gun); yp := least(coalesce(x.defter, x.fiyat), round(m.fiyat * a.filo_yipranma * p_gun));
  perform oyun.para_islem(p.id, -f * p_gun, 'arac', format('Araç kirası: %s, %s gün peşin (%s)', m.ad, p_gun, s.ad), t);
  net := oyun.plk_gelir(s, m.urun, f * p_gun, yp, round(m.fiyat * a.gider_oran * p_gun / 7), format('%s günlük kira: %s, %s', p_gun, m.ad, v_kisi), t);
  update oyun.crs_arac set user_id = p.id, kira_bitis = bit, defter = coalesce(x.defter, x.fiyat) - yp, borc = 0, vergi_son = t where id = x.id; h := oyun.sirket_karar_sahibi(s.id);
  if h is not null then perform oyun.bildir(h, format('%s, %s şirketinden %s kiraladı: %s gün, peşin %s ₺. Yıpranma payı %s ₺ kasada ayrıldı, vergiden sonra net %s ₺ kâr kaldı.', v_kisi, s.ad, m.ad, p_gun, oyun.tl(f * p_gun), oyun.tl(yp), oyun.tl(net)), t); end if;
  return jsonb_build_object('bitis', bit, 'plakali', oyun.plk_oto(p.id, null, x.id) is not null);
end $f$;
create or replace function oyun.oto_filo_sirket(p_sirket bigint, u uuid) returns oyun.sirketler language plpgsql stable set search_path = '' as $f$
declare s oyun.sirketler; begin select * into s from oyun.sirketler where id = p_sirket and aktif and sektor = 'arac_kiralama'; if s.id is null then raise exception 'Araç kiralama şirketi bulunamadı.'; end if; if not oyun.sirket_yonetici_mi(s.id, u) then raise exception 'Bu şirketi yönetme yetkin yok.'; end if; return s; end $f$;
create or replace function public.oto_filo(p_sirket bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); s oyun.sirketler := oyun.oto_filo_sirket(p_sirket, p.id); a oyun.plk_ayar;
begin
  select * into a from oyun.plk_ayar where id;
  return jsonb_build_object('id', s.id, 'ad', s.ad, 'kasa', floor(s.kasa), 'alt', a.filo_alt, 'ust', a.filo_ust, 'yipranma', a.filo_yipranma, 'gider', a.gider_oran, 'en_cok', a.filo_en_cok, 'kdv', oyun.eko_vergi_oran('kdv'), 'kurumlar', oyun.eko_vergi_oran('kurumlar'),
    'hafta', (select jsonb_build_object('kira', count(*), 'net', round(coalesce(sum(k.tutar - k.maliyet - k.vergi - k.isletme_gideri), 0))) from oyun.npc_satis_kayit k where k.sirket_id = s.id and k.tur = 'npc_satis' and k.zaman > oyun.simdi() - interval '7 days'),
    'arac', coalesce((select jsonb_agg(oyun.oto_json(x) || jsonb_build_object('kira', oyun.oto_kira(x), 'acik', x.kira_acik, 'bitis', x.kira_bitis, 'kiraci', case when x.user_id is not null then oyun.crs_kisi(x.user_id) end, 'defter', coalesce(x.defter, x.fiyat), 'hizli', oyun.oto_geri(x) - round(oyun.oto_geri(x) * a.noter_oran),
      'ilan', (select i.id from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda' limit 1)) order by x.id) from oyun.crs_arac x where x.sahip_sirket = s.id and x.model is not null), '[]'));
end $f$;
-- Sıfır araba: kendi kasasından, bayinin fiyatıyla, tek seferde en çok 10
create or replace function public.oto_filo_al(p_sirket bigint, p_model text, p_renk int, p_adet int, p_fiyat numeric, p_bayi bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; m oyun.plk_model; s oyun.sirketler; b oyun.sirketler; x oyun.npc_stok; k bigint; net numeric := 0; h uuid; sip int;
begin
  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if; perform oyun.oto_filo_sirket(p_sirket, p.id); select * into a from oyun.plk_ayar where id;
  select * into m from oyun.plk_model where kod = p_model and satilik; if m.kod is null then raise exception 'Bu araba satılmıyor.'; end if; if p_renk is null or p_renk not between 0 and (case m.kod when 'makam' then 0 else 2 end) then raise exception 'Bir renk seç.'; end if; if p_adet is null or p_adet not between 1 and 10 then raise exception 'Bir seferde 1 ile 10 araba alabilirsin.'; end if;
  if p_bayi is null or oyun.crs_yasak(p_bayi, p.id) or exists (select 1 from oyun.sirket_ortaklari o join oyun.sirket_ortaklari q on q.user_id = o.user_id where o.sirket_id = p_sirket and q.sirket_id = p_bayi) then raise exception 'Bu bayiden araba alamazsın. Ortağı olmadığın bir bayi seç.'; end if;
  for k in select z from unnest(array[p_sirket, p_bayi]) z order by z loop perform pg_advisory_xact_lock(98763, hashtext(k::text)); end loop;
  select * into s from oyun.sirketler where id = p_sirket for update; select * into b from oyun.sirketler where id = p_bayi and aktif and sektor = 'oto_galeri' for update; if b.id is null then raise exception 'Bu bayi kapanmış. Başka bir bayi seç.'; end if;
  if (select count(*) from oyun.crs_arac where sahip_sirket = s.id) + p_adet > a.filo_en_cok then raise exception 'Filoda en çok % araba olabilir.', a.filo_en_cok; end if;
  select * into x from oyun.npc_stok where sirket_id = b.id and urun = m.urun for update; if x.sirket_id is null or x.adet < p_adet or x.satis_fiyati <= 0 then raise exception 'Bu bayide % adet % yok.', p_adet, m.ad; end if;
  if p_fiyat is distinct from x.satis_fiyati then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(x.satis_fiyati); end if; if s.kasa < x.satis_fiyati * p_adet then raise exception 'Şirket kasasında % ₺ var, toplam % ₺.', oyun.tl(floor(s.kasa)), oyun.tl(x.satis_fiyati * p_adet); end if;
  update oyun.sirketler set kasa = kasa - x.satis_fiyati * p_adet, son_islem = t where id = s.id; update oyun.npc_stok set adet = adet - p_adet, son_guncelleme = t where sirket_id = b.id and urun = m.urun;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, -x.satis_fiyati * p_adet, format('Filoya araba alındı: %s sıfır %s (%s). Gider değil, şirketin malı.', p_adet, m.ad, b.ad), 0, 0, 0);
  for k in 1..p_adet loop
    net := net + oyun.plk_gelir(b, m.urun, x.satis_fiyati, x.alis_ortalama, 0, format('Araba satışı: %s, %s', m.ad, s.ad), t);
    insert into oyun.crs_arac(user_id, sirket_id, sahip_sirket, tip, fiyat, defter, zaman, ilk_zaman, model, renk, vergi_son) values (null, b.id, s.id, m.tip, x.satis_fiyati, x.satis_fiyati, t, t, m.kod, p_renk, t);
  end loop;
  sip := oyun.plk_oto_siparis(b.id, m.kod, t); h := oyun.sirket_karar_sahibi(b.id); if h is not null then perform oyun.bildir(h, format('%s, %s bayinden %s adet %s aldı. Bayiye net %s ₺ kaldı, stokta %s var.', s.ad, b.ad, p_adet, m.ad, oyun.tl(net), x.adet - p_adet + sip), t); end if;
  delete from oyun.genel_onbellek where anahtar = 'crs_vitrin'; return jsonb_build_object('adet', p_adet);
end $f$;
create or replace function public.oto_filo_ilan_al(p_sirket bigint, p_ilan bigint, p_fiyat numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); i oyun.ilanlar; r jsonb;
begin
  perform oyun.oto_filo_sirket(p_sirket, p.id); select * into i from oyun.ilanlar where id = p_ilan for update; if i.id is null or i.durum <> 'yayinda' or i.varlik <> 'arac' then raise exception 'Bu ilan artık yayında değil.'; end if;
  if i.fiyat <> p_fiyat then raise exception 'İlan fiyatı değişti; güncel fiyat % ₺. Yeniden bak.', oyun.tl(i.fiyat); end if;
  perform set_config('oyun.oto_sirket', p_sirket::text, true); r := oyun.ilan_devret(i.id, p.id, i.fiyat, 0, null); perform set_config('oyun.oto_sirket', '', true); return r;
end $f$;
-- p_hepsi: aynı modelin bütün arabalarına uygulanır (her arabada kendi tavanını geçmez)
create or replace function public.oto_filo_ayar(p_arac bigint, p_kira numeric, p_acik boolean, p_hepsi boolean) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); x oyun.crs_arac; a oyun.plk_ayar; lo numeric; hi numeric; n int;
begin
  select * into x from oyun.crs_arac where id = p_arac; perform oyun.oto_filo_sirket(x.sahip_sirket, p.id); select * into a from oyun.plk_ayar where id; lo := ceil(oyun.oto_deger(x) * a.filo_alt); hi := floor(oyun.oto_deger(x) * a.filo_ust);
  if p_kira is null or p_kira <> round(p_kira) or p_kira < lo or p_kira > hi then raise exception 'Bu arabanın günlük kirası % ₺ ile % ₺ arasında olmalı.', oyun.tl(lo), oyun.tl(hi); end if;
  update oyun.crs_arac c set kira_gunluk = p_kira, kira_acik = coalesce(p_acik, true) where c.sahip_sirket = x.sahip_sirket and (c.id = x.id or coalesce(p_hepsi, false) and c.model = x.model); get diagnostics n = row_count; return jsonb_build_object('adet', n);
end $f$;
create or replace function public.oto_filo_sat(p_arac bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); x oyun.crs_arac; s oyun.sirketler; a oyun.plk_ayar; b numeric; nt numeric;
begin
  select * into x from oyun.crs_arac where id = p_arac; perform oyun.oto_filo_sirket(x.sahip_sirket, p.id); perform pg_advisory_xact_lock(98763, hashtext(x.sahip_sirket::text)); select * into s from oyun.sirketler where id = x.sahip_sirket for update;
  select * into x from oyun.crs_arac where id = p_arac and sahip_sirket = s.id for update; if x.id is null then raise exception 'Bu araba filoda değil.'; end if; if x.user_id is not null then raise exception 'Bu araba şu an kirada. Süresi bitince satabilirsin.'; end if;
  select * into a from oyun.plk_ayar where id; b := oyun.oto_geri(x); nt := round(b * a.noter_oran); perform oyun.ilan_kapat(i.id, 'gecersiz', false) from oyun.ilanlar i where i.varlik = 'arac' and i.varlik_id = x.id and i.durum = 'yayinda';
  delete from oyun.crs_arac where id = x.id; perform oyun.plk_gelir(s, (select urun from oyun.plk_model where kod = x.model), b, coalesce(x.defter, x.fiyat), nt, format('Filodan hızlı satış: %s', (select ad from oyun.plk_model where kod = x.model)), t); return jsonb_build_object('tutar', b - nt);
end $f$;

-- 10 dakikada bir: süresi biten kira şirkete döner, sahipsiz kalan araba silinir, değeri düşen arabanın ilan fiyatı tavana iner
create or replace function oyun.oto_tick() returns int language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; v numeric;
begin
  for r in select x.id, x.user_id, m.ad from oyun.crs_arac x join oyun.plk_model m on m.kod = x.model where x.kira_maliyet is null and x.kira_bitis <= t order by x.kira_bitis limit 500 loop
    begin
      update oyun.crs_arac set user_id = null, kira_bitis = null where id = r.id and kira_bitis <= t; if not found then continue; end if; update oyun.plk_plaka set arac_id = null where arac_id = r.id;
      if r.user_id is not null then perform oyun.bildir(r.user_id, format('%s kiranın süresi bitti, araba şirketine döndü. Plakan sende duruyor.', r.ad), t); end if; n := n + 1;
    exception when others then raise warning 'oto_tick kira %: %', r.id, sqlerrm; end;
  end loop;
  delete from oyun.crs_arac x where x.user_id is null and not exists (select 1 from oyun.sirketler s where s.id = x.sahip_sirket and s.aktif);
  for r in select i.id, i.varlik_id, i.fiyat from oyun.ilanlar i where i.varlik = 'arac' and i.durum = 'yayinda' loop
    begin select b.ust into v from oyun.ilan_bant('arac', r.varlik_id, null) b; if r.fiyat > v then update oyun.ilanlar set onceki_fiyat = fiyat, fiyat = v where id = r.id and durum = 'yayinda'; end if;
    exception when others then raise warning 'oto_tick ilan %: %', r.id, sqlerrm; end;
  end loop;
  return n;
end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) select 'otomotiv', 'select oyun.oto_tick()', 10, 6, 207, true where not exists (select 1 from oyun.zamanlayici_adim where adim = 'otomotiv');

do $g$ declare f regprocedure; begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname in ('oto_ozet','oto_ilanlar','oto_kiraliklar','oto_kirala','oto_filo','oto_filo_al','oto_filo_ilan_al','oto_filo_ayar','oto_filo_sat','carsi_arac_sat','carsi_gelis','carsi_binek_sec')) loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'oto\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
notify pgrst, 'reload schema';
