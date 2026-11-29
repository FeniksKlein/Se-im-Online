-- 29.11.2026 · İŞÇİ SENDİKALARI — sürüm 2026.11.29-2
-- İstek (Ercan): "Oyuna işçi getirmişsin ya sendika da getir; oyuncular işçi sendikası kurabilsin, bununla
--   işverenlerden maaş zammı, daha iyi koşullar talep edebilsin; sendikaların her ay başkanlık seçimi olsun,
--   işçilerden aidat alabilsin; iş bırakma eylemi, miting, sokak eylemleri gerçekleştirebilsin; hükümetle uzlaşma
--   yapabilsin; işveren olarak da ticaret odası başkanıyla muhatap olsun sendika başkanı."
--
-- Gerçek dayanak: 6356 sayılı Sendikalar ve Toplu İş Sözleşmesi Kanunu (işyerinde yetki için çalışanların salt
-- çoğunluğu, arabuluculuk, grev oylaması, grev ertelemesi ve Yüksek Hakem Kurulu, grev süresince yerine işçi
-- alınamaması, toplu sözleşme süresince iş güvencesi). Oyuna uyarlanmış, yayın ölçeğinde (binlerce oyuncu) kuruldu.
--
-- 1) SENDİKA: yalnız bir şirkette çalışan (İş Hayatı'nda aktif sözleşmesi olan) oyuncu kurar ve üye olur. Kuruluş
--    bedeli cüzdandan (yanar). Oyuncu tek sendikaya üye olur. İşini kaybeden üyenin üyeliği 30 gün sürer, sonra düşer.
-- 2) AİDAT: aylık, başkan belirler (0–azami). 30 günde bir cüzdandan alınır, sendika kasasına girer. Ödenemezse borç
--    yazılır; iki aylık borçta üyelik düşer. Kasa yalnız grevdeki üyelere eşit grev ödeneğine ve miting/eylem
--    giderine harcanır; kasadan kişilere başka ödeme yoktur.
-- 3) SEÇİM: her 30 günde bir başkanlık seçimi — 48 saat adaylık, 24 saat oylama, üye başına 1 oy (en az 3 günlük
--    üyelik). Sonuç adayların oylarıyla haber olarak yayımlanır. Aday çıkmazsa başkan görevine devam eder.
-- 4) TOPLU İŞ SÖZLEŞMESİ (TİS): başkan iki muhataba talep açar — (a) bir şirket (şirketteki çalışanların en az
--    yarısı sendikalı olmalı) ya da (b) il ticaret odası başkanı / Odalar Birliği başkanı (o ildeki tüm şirketlerde
--    çalışan üyeler için çerçeve sözleşme). Talep: % maaş zammı + iş güvencesi. Muhatap 72 saatte kabul / karşı
--    teklif / ret verir. Anlaşma olmazsa 48 saat ARABULUCU: şirket davasında il oda başkanı (yoksa Çalışma Bakanı),
--    oda davasında Çalışma Bakanı arabulucudur; sistem baştan makul bir öneri yazar, arabulucu değiştirebilir.
--    Öneri iki tarafça kabul edilirse imzalanır. Olmazsa sendika 48 saat içinde GREV OYLAMASI açabilir (24 saat;
--    kapsamdaki üyelerin en az üçte biri katılmalı, evet > hayır). Grev en çok 7 gün: grevdeki üye mesai yapamaz,
--    işveren her gün grevci başına üretim kaybı yaşar, şirket grevde yerine işçi alamaz; sendika kasasından grev
--    ödeneği ödenir. İşveren her an talebi ya da öneriyi kabul ederek grevi bitirebilir. Cumhurbaşkanı grevi bir kez
--    erteleyebilir. Ertelenen ya da 7 günü dolan grev YÜKSEK HAKEM KURULU kararıyla (arabulucu önerisi, sendikanın
--    itibarına göre) kendiliğinden imzalanır. İmzalanan TİS: kapsamdaki üyelerin maaşı zamlanır (tavan korunur),
--    60 gün maaş düşürülemez; iş güvencesi varsa 60 gün işten çıkarılamaz.
-- 5) EYLEMLER (başkan, kasadan bedelle): MİTİNG (3 saat, itibar kazandırır), SOKAK EYLEMİ (24 saat) ve İŞ BIRAKMA
--    EYLEMİ (24 saat; katılan üye o gün mesai yapamaz, işvereni üretim kaybeder). Sokak ve iş bırakma süresince
--    katılımcı sayısına göre her saat Hazine'den kayıp ve ülke memnuniyetinden düşüş olur (tavanlı); hükümet ne
--    kadar erken uzlaşır ya da dağıtırsa etkisi o kadar az olur. Dağıtmak memnuniyete mal olur, sendikaya itibar yazar.
-- 6) HÜKÜMETLE UZLAŞMA: başkan hükümete talep yollar (asgari ücret, işsizlik, vergi ya da genel). Cumhurbaşkanı,
--    CB yardımcısı ya da Çalışma Bakanı ölçülebilir hedef + süre teklif eder; başkan imzalarsa sendikanın süren
--    eylemleri biter. Süre dolunca hedef tutulduysa memnuniyet artar, tutulmadıysa düşer ve sendikaya itibar yazar.
-- Ayarlar oyun.isen_ayar (yönetici değiştirebilir). Oyuncu verisi DEĞİŞMEZ: yalnız tablo/işlev/tetikleyici eklenir.
-- Mevcut işlevler yeniden yazılmaz; istihdam kuralları (grev, iş güvencesi, maaş koruması) tetikleyiciyle uygulanır.

-- ============ AYARLAR ============
create table if not exists oyun.isen_ayar (
  id int primary key default 1 check (id = 1),
  aktif boolean not null default true,
  kurulus_bedeli numeric not null default 25000,
  aidat_max numeric not null default 3000,
  aidat_varsayilan numeric not null default 500,
  odenek_max numeric not null default 5000,
  issiz_gun int not null default 30,
  secim_gun int not null default 30,
  aday_saat int not null default 48,
  oy_saat int not null default 24,
  min_uyelik_gun int not null default 3,
  min_hesap_gun int not null default 3,
  zam_max numeric not null default 50,
  tis_yanit_saat int not null default 72,
  arabulucu_saat int not null default 48,
  grev_karar_saat int not null default 48,
  grev_oy_saat int not null default 24,
  grev_max_gun int not null default 7,
  tis_sure_gun int not null default 60,
  oda_min_uye int not null default 3,
  birlik_min_uye int not null default 5,
  miting_bedel numeric not null default 15000,
  sokak_bedel numeric not null default 40000,
  isbirakma_bedel numeric not null default 30000,
  miting_saat int not null default 3,
  eylem_saat int not null default 24,
  eylem_ara_saat int not null default 72,
  miting_ara_saat int not null default 12,
  ulke_eylem_max int not null default 5,
  saatlik_kayip numeric not null default 600,        -- katılımcı başına saatlik Hazine kaybı (₺)
  memnuniyet_saat_max numeric not null default 0.05, -- eylem başına saatlik en çok memnuniyet düşüşü
  dagit_bedel numeric not null default 0.3,
  bagis_gunluk_max numeric not null default 100000,
  son_aidat date,
  guncelleme timestamptz not null default now()
);
insert into oyun.isen_ayar(id) values (1) on conflict (id) do nothing;

-- ============ TABLOLAR ============
create table if not exists oyun.isen (
  id bigint generated always as identity primary key,
  ad text not null,
  kol text not null default 'genel',
  amac text not null default '',
  kurucu uuid not null references oyun.profiller(id),
  baskan uuid references oyun.profiller(id),
  baskan_bas timestamptz,
  kurulus timestamptz not null default now(),
  kasa numeric not null default 0 check (kasa >= 0),
  aidat numeric not null default 500,
  odenek numeric not null default 0,
  itibar numeric not null default 50,
  sonraki_secim timestamptz not null,
  son_miting timestamptz,
  son_eylem timestamptz,
  kapali boolean not null default false,
  kapanis_neden text
);
create unique index if not exists isen_ad_tek on oyun.isen(lower(ad)) where not kapali;
create table if not exists oyun.isen_uye (
  user_id uuid primary key references oyun.profiller(id) on delete cascade,
  sendika_id bigint not null references oyun.isen(id),
  katilim timestamptz not null default now(),
  aidat_son date not null,
  aidat_borc numeric not null default 0,
  toplam_aidat numeric not null default 0,
  issiz_bas timestamptz
);
create index if not exists isen_uye_s on oyun.isen_uye(sendika_id);
create table if not exists oyun.isen_hareket (
  id bigint generated always as identity primary key,
  sendika_id bigint not null, zaman timestamptz not null, tutar numeric not null, tur text not null, aciklama text, user_id uuid);
create index if not exists isen_hareket_s on oyun.isen_hareket(sendika_id, id desc);
create table if not exists oyun.isen_secim (
  id bigint generated always as identity primary key,
  sendika_id bigint not null references oyun.isen(id),
  aday_bas timestamptz not null, oy_bas timestamptz not null, oy_son timestamptz not null,
  durum text not null default 'aday' check (durum in ('aday','oy','bitti','iptal')),
  kazanan uuid, katilim int, sonuc jsonb);
create index if not exists isen_secim_s on oyun.isen_secim(sendika_id, id desc);
create index if not exists isen_secim_acik on oyun.isen_secim(durum) where durum in ('aday','oy');
create table if not exists oyun.isen_aday (
  secim_id bigint not null references oyun.isen_secim(id), user_id uuid not null, vaat text not null default '',
  cekildi boolean not null default false, zaman timestamptz not null, primary key (secim_id, user_id));
create table if not exists oyun.isen_oy (
  secim_id bigint not null references oyun.isen_secim(id), user_id uuid not null, aday uuid not null,
  zaman timestamptz not null, primary key (secim_id, user_id));
create table if not exists oyun.isen_tis (
  id bigint generated always as identity primary key,
  sendika_id bigint not null references oyun.isen(id),
  muhatap text not null check (muhatap in ('sirket','oda')),
  sirket_id bigint references oyun.sirketler(id),
  oda_il smallint,
  acan uuid not null,
  talep_zam numeric not null, talep_guvence boolean not null default false, talep_metin text not null default '',
  karsi_zam numeric, karsi_guvence boolean, karsi_metin text, karsi_zaman timestamptz,
  arabulucu uuid, oneri_zam numeric, oneri_guvence boolean, oneri_metin text,
  oneri_sendika boolean not null default false, oneri_isveren boolean not null default false,
  durum text not null default 'muzakere' check (durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev','imzali','dustu','geri')),
  son_tarih timestamptz not null,
  grev_bas timestamptz, grev_son timestamptz, grev_gun date, ertelendi boolean not null default false,
  imza_zaman timestamptz, imza_yol text, uygulanan_zam numeric, uygulanan_guvence boolean, kapsam_sayi int,
  bitis timestamptz, neden text,
  olusturma timestamptz not null default now());
create index if not exists isen_tis_s on oyun.isen_tis(sendika_id, id desc);
create index if not exists isen_tis_acik on oyun.isen_tis(durum) where durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev');
create index if not exists isen_tis_sirket on oyun.isen_tis(sirket_id, id desc);
create table if not exists oyun.isen_kapsam (
  tis_id bigint not null references oyun.isen_tis(id), istihdam_id bigint not null, user_id uuid not null, sirket_id bigint not null,
  taban_maas numeric not null, guvence boolean not null, bitis timestamptz not null, primary key (tis_id, istihdam_id));
create index if not exists isen_kapsam_ist on oyun.isen_kapsam(istihdam_id, bitis);
create table if not exists oyun.isen_grev_oy (
  tis_id bigint not null references oyun.isen_tis(id), user_id uuid not null, oy boolean not null, zaman timestamptz not null,
  primary key (tis_id, user_id));
create table if not exists oyun.isen_eylem (
  id bigint generated always as identity primary key,
  sendika_id bigint not null references oyun.isen(id),
  tur text not null check (tur in ('miting','sokak','is_birakma')),
  il_id smallint not null,
  baslik text not null, talep text not null default '',
  tis_id bigint,
  baslatan uuid not null,
  bas timestamptz not null, bit timestamptz not null,
  durum text not null default 'aktif' check (durum in ('aktif','bitti','dagitildi','uzlasildi','kapatildi')),
  katilimci int not null default 0,
  son_etki timestamptz, toplam_kayip numeric not null default 0, toplam_memnuniyet numeric not null default 0,
  mudahale uuid, mudahale_neden text, kapandi timestamptz);
create index if not exists isen_eylem_aktif on oyun.isen_eylem(durum, bit) where durum = 'aktif';
create index if not exists isen_eylem_s on oyun.isen_eylem(sendika_id, id desc);
create table if not exists oyun.isen_eylem_katilim (
  eylem_id bigint not null references oyun.isen_eylem(id), user_id uuid not null, zaman timestamptz not null,
  primary key (eylem_id, user_id));
create index if not exists isen_eylem_katilim_u on oyun.isen_eylem_katilim(user_id);
create table if not exists oyun.isen_uzlasma (
  id bigint generated always as identity primary key,
  sendika_id bigint not null references oyun.isen(id),
  tur text not null check (tur in ('asgari_ucret','issizlik','vergi','genel')),
  talep text not null,
  durum text not null default 'talep' check (durum in ('talep','teklif','imzali','reddedildi','cevapsiz','tutuldu','tutulmadi','kapandi')),
  olusturma timestamptz not null default now(),
  hukumet uuid, hukumet_rol text, teklif_metin text, baslangic numeric, hedef numeric, sure_gun int, teklif_zaman timestamptz,
  imza_zaman timestamptz, son_tarih timestamptz, sonuc_zaman timestamptz, sonuc_deger numeric);
create index if not exists isen_uzlasma_s on oyun.isen_uzlasma(sendika_id, id desc);
create index if not exists isen_uzlasma_acik on oyun.isen_uzlasma(durum) where durum in ('talep','teklif','imzali');

do $r$ declare x text; begin
  foreach x in array array['isen_ayar','isen','isen_uye','isen_hareket','isen_secim','isen_aday','isen_oy','isen_tis','isen_kapsam',
                           'isen_grev_oy','isen_eylem','isen_eylem_katilim','isen_uzlasma'] loop
    execute format('alter table oyun.%I enable row level security', x);
    execute format('revoke all on oyun.%I from public, anon, authenticated', x);
  end loop;
end $r$;

insert into oyun.kidem_kaynak(kod, ad, puan, gunluk_tavan, sira) values ('sendika', 'Sendika faaliyeti (oy, miting, eylem)', 0.3, 0.6, 41)
on conflict (kod) do nothing;

-- ============ YARDIMCILAR ============
create or replace function oyun.isen_a() returns oyun.isen_ayar
language sql stable set search_path = '' as $$ select * from oyun.isen_ayar where id = 1 $$;

create or replace function oyun.isen_yz(x numeric) returns text
language sql immutable set search_path = '' as $$ select replace(trim_scale(round(coalesce(x, 0), 1))::text, '.', ',') $$;

create or replace function oyun.isen_gun() returns date
language sql stable set search_path = '' as $$ select (oyun.simdi() at time zone 'Europe/Istanbul')::date $$;

-- Hükümetteki rolü: cb / cby / calisma / icisleri (yoksa null)
create or replace function oyun.isen_hukumet(u uuid) returns text
language sql stable set search_path = '' as $$
  select case
    when exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'cb') then 'cb'
    when exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'cb_yardimcisi') then 'cby'
    when exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'bakan' and m.bakanlik = 'calisma') then 'calisma'
    when exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'bakan' and m.bakanlik = 'icisleri') then 'icisleri'
  end
$$;

create or replace function oyun.isen_rol_ad(r text) returns text
language sql immutable set search_path = '' as $$
  select case r when 'cb' then 'Cumhurbaşkanı' when 'cby' then 'Cumhurbaşkanı Yardımcısı' when 'calisma' then 'Çalışma ve Sosyal Güvenlik Bakanı'
    when 'icisleri' then 'İçişleri Bakanı' else 'Hükümet' end
$$;

create or replace function oyun.isen_kol_ad(k text) returns text
language sql immutable set search_path = '' as $$
  select case k when 'gida' then 'Gıda ve tarım' when 'metal' then 'Metal ve sanayi' when 'insaat' then 'İnşaat'
    when 'ticaret' then 'Ticaret, büro ve hizmet' when 'enerji' then 'Enerji' when 'tasimacilik' then 'Taşımacılık ve lojistik'
    when 'saglik' then 'Sağlık ve eğitim' when 'basin' then 'Basın ve yayın' when 'banka' then 'Banka, finans ve sigorta'
    when 'konaklama' then 'Konaklama ve turizm' when 'iletisim' then 'İletişim ve teknoloji' when 'tekstil' then 'Tekstil ve giyim'
    else 'Genel işler' end
$$;

-- Şirketin ticaret odası ili
create or replace function oyun.isen_sirket_il(p_sirket bigint) returns smallint
language sql stable set search_path = '' as $$
  select coalesce((select u.il_id from oyun.oda_uye u where u.sirket_id = p_sirket), oyun.sirket_merkez_il(p_sirket))
$$;

-- Bir TİS'in kapsadığı aktif istihdam kayıtları (sendika üyesi + hedef şirket / hedef ildeki şirketler)
create or replace function oyun.isen_kapsam_liste(p_tis bigint)
returns table(istihdam_id bigint, user_id uuid, sirket_id bigint, maas numeric)
language sql stable set search_path = '' as $$
  select i.id, i.user_id, i.sirket_id, i.maas
  from oyun.isen_tis t
  join oyun.isen_uye m on m.sendika_id = t.sendika_id
  join oyun.istihdam i on i.user_id = m.user_id and i.durum = 'aktif'
  join oyun.sirketler s on s.id = i.sirket_id and s.aktif
  where t.id = p_tis
    and ((t.muhatap = 'sirket' and i.sirket_id = t.sirket_id)
      or (t.muhatap = 'oda' and (t.oda_il = 0 or oyun.isen_sirket_il(i.sirket_id) = t.oda_il)))
$$;

-- Üyenin grevde olduğu TİS (şirket bazında)
create or replace function oyun.isen_grev_tis(u uuid, p_sirket bigint) returns bigint
language sql stable set search_path = '' as $$
  select t.id from oyun.isen_tis t join oyun.isen_uye m on m.sendika_id = t.sendika_id and m.user_id = u
  where t.durum = 'grev'
    and ((t.muhatap = 'sirket' and t.sirket_id = p_sirket)
      or (t.muhatap = 'oda' and (t.oda_il = 0 or oyun.isen_sirket_il(p_sirket) = t.oda_il)))
  limit 1
$$;

-- Şirkette sendikalı çalışanı greve çıkmış bir TİS var mı?
create or replace function oyun.isen_sirket_grev(p_sirket bigint) returns bigint
language sql stable set search_path = '' as $$
  select t.id from oyun.isen_tis t
  where t.durum = 'grev'
    and ((t.muhatap = 'sirket' and t.sirket_id = p_sirket)
      or (t.muhatap = 'oda' and (t.oda_il = 0 or oyun.isen_sirket_il(p_sirket) = t.oda_il)
          and exists (select 1 from oyun.istihdam i join oyun.isen_uye m on m.user_id = i.user_id and m.sendika_id = t.sendika_id
                       where i.sirket_id = p_sirket and i.durum = 'aktif')))
  limit 1
$$;

create or replace function oyun.isen_kasa(p_sendika bigint, p_tutar numeric, p_tur text, p_aciklama text, u uuid, t timestamptz) returns void
language plpgsql set search_path = '' as $$
begin
  update oyun.isen set kasa = kasa + round(p_tutar) where id = p_sendika and kasa + round(p_tutar) >= 0;
  if not found then raise exception 'Sendika kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(abs(p_tutar)); end if;
  insert into oyun.isen_hareket(sendika_id, zaman, tutar, tur, aciklama, user_id) values (p_sendika, t, round(p_tutar), p_tur, p_aciklama, u);
end $$;

create or replace function oyun.isen_duyur(p_sendika bigint, p_metin text, t timestamptz) returns void
language sql set search_path = '' as $$
  insert into oyun.bildirimler(user_id, zaman, metin) select m.user_id, t, p_metin from oyun.isen_uye m where m.sendika_id = p_sendika
$$;

create or replace function oyun.isen_hukumete_bildir(p_metin text, p_roller text[], t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare u uuid;
begin
  for u in select distinct m.user_id from oyun.makamlar m where m.bit is null
      and ((m.tur = 'cb' and 'cb' = any(p_roller)) or (m.tur = 'cb_yardimcisi' and 'cby' = any(p_roller))
        or (m.tur = 'bakan' and m.bakanlik = 'calisma' and 'calisma' = any(p_roller))
        or (m.tur = 'bakan' and m.bakanlik = 'icisleri' and 'icisleri' = any(p_roller))) loop
    perform oyun.bildir(u, p_metin, t);
  end loop;
end $$;

create or replace function oyun.isen_baskan_zorunlu(p_sendika bigint, u uuid) returns oyun.isen
language plpgsql set search_path = '' as $$
declare s oyun.isen;
begin
  select * into s from oyun.isen where id = p_sendika for update;
  if s.id is null or s.kapali then raise exception 'Böyle faal bir sendika yok.'; end if;
  if s.baskan is distinct from u then raise exception 'Bu işlemi yalnız sendika başkanı yapabilir.'; end if;
  return s;
end $$;

-- TİS muhatabı (işveren tarafı) mı?
create or replace function oyun.isen_muhatap_mi(x oyun.isen_tis, u uuid) returns boolean
language sql stable set search_path = '' as $$
  select case when x.muhatap = 'sirket' then oyun.ist_yetkili(x.sirket_id, u)
              else coalesce((select o.baskan = u from oyun.oda o where o.il_id = x.oda_il), false)
                or coalesce((select p.yonetici from oyun.profiller p where p.id = u), false) end
$$;

-- Arabulucu olabilir mi? (şirket davasında il oda başkanı; her davada Çalışma Bakanı / CB / CB yrd.)
create or replace function oyun.isen_arabulucu_mi(x oyun.isen_tis, u uuid) returns boolean
language sql stable set search_path = '' as $$
  select (oyun.isen_hukumet(u) in ('cb','cby','calisma'))
      or (x.muhatap = 'sirket' and not oyun.ist_yetkili(x.sirket_id, u)
          and exists (select 1 from oyun.oda o where o.il_id = oyun.isen_sirket_il(x.sirket_id) and o.baskan = u))
$$;

create or replace function oyun.isen_muhatap_bildir(x oyun.isen_tis, p_metin text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare b uuid;
begin
  if x.muhatap = 'sirket' then perform oyun.ist_bildir_yetkililer(x.sirket_id, p_metin, t);
  else select baskan into b from oyun.oda where il_id = x.oda_il; if b is not null then perform oyun.bildir(b, p_metin, t); end if;
  end if;
end $$;

create or replace function oyun.isen_muhatap_ad(x oyun.isen_tis) returns text
language sql stable set search_path = '' as $$
  select case when x.muhatap = 'sirket' then coalesce((select s.ad from oyun.sirketler s where s.id = x.sirket_id), 'Şirket')
              else oyun.oda_ad(x.oda_il) end
$$;

-- Sistem arabulucu önerisi: karşı teklif ile talep arası, sendikanın itibarına göre
create or replace function oyun.isen_oneri(x oyun.isen_tis) returns numeric
language sql stable set search_path = '' as $$
  select round((coalesce(x.karsi_zam, 0) + (x.talep_zam - coalesce(x.karsi_zam, 0))
         * oyun.sinir(0.5 + ((select s.itibar from oyun.isen s where s.id = x.sendika_id) - 50) / 200, 0.25, 0.75))::numeric, 1)
$$;

-- TİS'i imzala: kapsamdaki üyelere zam, 60 gün maaş koruması (+ iş güvencesi)
create or replace function oyun.isen_imzala(p_tis bigint, p_zam numeric, p_guvence boolean, p_yol text, t timestamptz) returns int
language plpgsql set search_path = '' as $$
declare x oyun.isen_tis; a oyun.isen_ayar := oyun.isen_a(); kg oyun.kg_ayar := oyun.kg_a(); r record; yeni numeric; n int := 0;
  s_ad text; z numeric := greatest(0, least(coalesce(p_zam, 0), a.zam_max)); bit_t timestamptz := t + make_interval(days => a.tis_sure_gun);
begin
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.id is null or x.durum in ('imzali','dustu','geri') then return 0; end if;
  select ad into s_ad from oyun.isen where id = x.sendika_id;
  for r in select * from oyun.isen_kapsam_liste(p_tis) loop
    yeni := least(kg.maas_tavan, round(r.maas * (1 + z / 100)));
    if yeni > r.maas then update oyun.istihdam set maas = yeni where id = r.istihdam_id; end if;
    insert into oyun.isen_kapsam(tis_id, istihdam_id, user_id, sirket_id, taban_maas, guvence, bitis)
      values (p_tis, r.istihdam_id, r.user_id, r.sirket_id, greatest(yeni, r.maas), coalesce(p_guvence, false), bit_t)
      on conflict do nothing;
    perform oyun.bildir(r.user_id, format('%s toplu iş sözleşmesini imzaladı: günlük maaşın %s ₺ → %s ₺ (%%%s zam)%s. Sözleşme %s gün geçerli.',
      s_ad, oyun.tl(r.maas), oyun.tl(greatest(yeni, r.maas)), oyun.isen_yz(z),
      case when p_guvence then ', iş güvencesi var' else '' end, a.tis_sure_gun), t);
    perform oyun.kidem_ekle(r.user_id, 'sendika');
    n := n + 1;
  end loop;
  update oyun.isen_tis set durum = 'imzali', imza_zaman = t, imza_yol = p_yol, uygulanan_zam = z, uygulanan_guvence = coalesce(p_guvence, false),
    kapsam_sayi = n, bitis = bit_t, grev_son = case when durum = 'grev' then t else grev_son end where id = p_tis;
  update oyun.isen set itibar = oyun.sinir(itibar + case p_yol when 'anlasma' then 2 when 'arabulucu' then 1 else 0 end, 0, 100) where id = x.sendika_id;
  perform oyun.isen_duyur(x.sendika_id, format('📜 %s ile toplu iş sözleşmesi imzalandı (%s): %%%s zam%s, %s üye kapsamda.',
    oyun.isen_muhatap_ad(x), case p_yol when 'anlasma' then 'anlaşma' when 'arabulucu' then 'arabulucu önerisi' else 'Yüksek Hakem Kurulu kararı' end,
    oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end, n), t);
  perform oyun.isen_muhatap_bildir(x, format('%s ile toplu iş sözleşmesi imzalandı: %%%s zam%s, %s çalışan kapsamda, %s gün geçerli.',
    s_ad, oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end, n, a.tis_sure_gun), t);
  perform oyun.olay('ekonomi', format('📜 %s ile %s arasında toplu iş sözleşmesi imzalandı: %%%s zam%s (%s).', s_ad, oyun.isen_muhatap_ad(x),
    oyun.isen_yz(z), case when p_guvence then ' ve iş güvencesi' else '' end,
    case p_yol when 'anlasma' then 'anlaşmayla' when 'arabulucu' then 'arabulucu önerisiyle' else 'Yüksek Hakem Kurulu kararıyla' end),
    case when x.muhatap = 'sirket' then oyun.isen_sirket_il(x.sirket_id) when x.oda_il > 0 then x.oda_il end);
  return n;
end $$;

-- Sendikayı kapat (üyelikler düşer, açık süreçler biter)
create or replace function oyun.isen_kapat(p_sendika bigint, p_neden text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
begin
  perform oyun.isen_duyur(p_sendika, format('Sendikan kapandı: %s', p_neden), t);
  update oyun.isen set kapali = true, kapanis_neden = p_neden, baskan = null where id = p_sendika and not kapali;
  update oyun.isen_tis set durum = 'dustu', neden = 'sendika kapandı', grev_son = case when durum = 'grev' then t else grev_son end
   where sendika_id = p_sendika and durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev');
  update oyun.isen_eylem set durum = 'kapatildi', kapandi = t where sendika_id = p_sendika and durum = 'aktif';
  update oyun.isen_secim set durum = 'iptal' where sendika_id = p_sendika and durum in ('aday','oy');
  update oyun.isen_uzlasma set durum = 'kapandi' where sendika_id = p_sendika and durum in ('talep','teklif','imzali');
  delete from oyun.isen_uye where sendika_id = p_sendika;
end $$;

-- Üyelikten çıkış (başkan çıkarsa en eski üye geçici başkan olur ve seçim hemen açılır)
create or replace function oyun.isen_uye_cikar(u uuid, p_neden text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare m oyun.isen_uye; s oyun.isen; yeni uuid; a oyun.isen_ayar := oyun.isen_a();
begin
  delete from oyun.isen_uye where user_id = u returning * into m;
  if m.user_id is null then return; end if;
  perform oyun.bildir(u, format('Sendika üyeliğin sona erdi: %s', p_neden), t);
  select * into s from oyun.isen where id = m.sendika_id for update;
  if s.baskan = u then
    select user_id into yeni from oyun.isen_uye where sendika_id = s.id order by katilim, user_id limit 1;
    if yeni is null then perform oyun.isen_kapat(s.id, 'son üye de ayrıldı.', t); return; end if;
    update oyun.isen set baskan = yeni, baskan_bas = t where id = s.id;
    perform oyun.isen_duyur(s.id, format('%s başkanlıktan ayrıldı; en kıdemli üye %s geçici başkan oldu. Başkanlık seçimi açılıyor.', oyun.ist_ad(u), oyun.ist_ad(yeni)), t);
    if not exists (select 1 from oyun.isen_secim where sendika_id = s.id and durum in ('aday','oy')) then
      update oyun.isen set sonraki_secim = t where id = s.id;
    end if;
  end if;
  delete from oyun.isen_aday a2 using oyun.isen_secim sc where a2.secim_id = sc.id and sc.sendika_id = m.sendika_id and sc.durum = 'aday' and a2.user_id = u;
end $$;

-- ============ TETİKLEYİCİLER (istihdam kuralları) ============
-- TİS süresince: maaş tabanın altına düşürülemez; iş güvencesi varsa işten çıkarılamaz.
create or replace function oyun.isen_istihdam_koru() returns trigger
language plpgsql set search_path = '' as $$
declare t timestamptz := oyun.simdi(); k oyun.isen_kapsam;
begin
  if old.durum = 'aktif' and new.durum = 'cikarildi' then
    select * into k from oyun.isen_kapsam where istihdam_id = old.id and guvence and bitis > t order by bitis desc limit 1;
    if k.tis_id is not null then
      raise exception 'Bu çalışan toplu iş sözleşmesindeki iş güvencesi kapsamında; % tarihine kadar işten çıkarılamaz.',
        to_char(k.bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
    end if;
  end if;
  if new.durum = 'aktif' and new.maas < old.maas then
    select * into k from oyun.isen_kapsam where istihdam_id = old.id and bitis > t and taban_maas > new.maas order by taban_maas desc limit 1;
    if k.tis_id is not null then
      raise exception 'Toplu iş sözleşmesi gereği bu çalışanın günlük maaşı % tarihine kadar % ₺''nin altına düşürülemez.',
        to_char(k.bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY'), oyun.tl(k.taban_maas);
    end if;
  end if;
  return new;
end $$;
drop trigger if exists isen_istihdam_koru on oyun.istihdam;
create trigger isen_istihdam_koru before update on oyun.istihdam for each row execute function oyun.isen_istihdam_koru();

-- Grev kırıcılık yasağı: grevdeki şirket yeni işçi alamaz.
create or replace function oyun.isen_istihdam_grev() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.durum = 'aktif' and oyun.isen_sirket_grev(new.sirket_id) is not null then
    raise exception 'Bu şirkette grev sürüyor; grev süresince yerine yeni işçi alınamaz (6356 s. Kanun m.65).';
  end if;
  return new;
end $$;
drop trigger if exists isen_istihdam_grev on oyun.istihdam;
create trigger isen_istihdam_grev before insert on oyun.istihdam for each row execute function oyun.isen_istihdam_grev();

-- Grevdeki ya da iş bırakma eylemindeki üye mesai yapamaz.
create or replace function oyun.isen_mesai_engel() returns trigger
language plpgsql set search_path = '' as $$
begin
  if oyun.isen_grev_tis(new.user_id, new.sirket_id) is not null then
    raise exception 'Sendikan bu işyerinde grevde. Grev süresince mesai yapamazsın; grev ödeneği sendika kasasından ödenir.';
  end if;
  if exists (select 1 from oyun.isen_eylem_katilim k join oyun.isen_eylem e on e.id = k.eylem_id
              where k.user_id = new.user_id and e.tur = 'is_birakma' and e.durum = 'aktif') then
    raise exception 'İş bırakma eylemine katıldın; eylem süresince mesai yapamazsın.';
  end if;
  return new;
end $$;
drop trigger if exists isen_mesai_engel on oyun.istihdam_mesai;
create trigger isen_mesai_engel before insert on oyun.istihdam_mesai for each row execute function oyun.isen_mesai_engel();

-- ============ JSON ============
create or replace function oyun.isen_ozet_json(s oyun.isen) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', s.id, 'ad', s.ad, 'kol', s.kol, 'kol_ad', oyun.isen_kol_ad(s.kol), 'amac', s.amac,
    'baskan', oyun.ist_ad(s.baskan), 'baskan_id', s.baskan, 'kurulus', s.kurulus, 'itibar', round(s.itibar),
    'uye', (select count(*) from oyun.isen_uye m where m.sendika_id = s.id),
    'calisan_uye', (select count(*) from oyun.isen_uye m join oyun.istihdam i on i.user_id = m.user_id and i.durum = 'aktif' where m.sendika_id = s.id),
    'aidat', s.aidat, 'sonraki_secim', s.sonraki_secim,
    'grev', exists (select 1 from oyun.isen_tis t where t.sendika_id = s.id and t.durum = 'grev'),
    'eylem', exists (select 1 from oyun.isen_eylem e where e.sendika_id = s.id and e.durum = 'aktif'),
    'tis_imzali', (select count(*) from oyun.isen_tis t where t.sendika_id = s.id and t.durum = 'imzali' and t.bitis > oyun.simdi()))
$$;

create or replace function oyun.isen_tis_json(x oyun.isen_tis, u uuid) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', x.id, 'sendika_id', x.sendika_id, 'sendika', (select s.ad from oyun.isen s where s.id = x.sendika_id),
    'muhatap', x.muhatap, 'muhatap_ad', oyun.isen_muhatap_ad(x), 'sirket_id', x.sirket_id, 'oda_il', x.oda_il,
    'talep_zam', x.talep_zam, 'talep_guvence', x.talep_guvence, 'talep_metin', x.talep_metin,
    'karsi_zam', x.karsi_zam, 'karsi_guvence', x.karsi_guvence, 'karsi_metin', x.karsi_metin,
    'arabulucu', oyun.ist_ad(x.arabulucu), 'oneri_zam', x.oneri_zam, 'oneri_guvence', x.oneri_guvence, 'oneri_metin', x.oneri_metin,
    'oneri_sendika', x.oneri_sendika, 'oneri_isveren', x.oneri_isveren,
    'durum', x.durum, 'son_tarih', x.son_tarih, 'grev_bas', x.grev_bas, 'grev_son', x.grev_son, 'ertelendi', x.ertelendi,
    'imza_zaman', x.imza_zaman, 'imza_yol', x.imza_yol, 'uygulanan_zam', x.uygulanan_zam, 'uygulanan_guvence', x.uygulanan_guvence,
    'kapsam_sayi', x.kapsam_sayi, 'bitis', x.bitis, 'neden', x.neden, 'olusturma', x.olusturma,
    'kapsam', (select count(*) from oyun.isen_kapsam_liste(x.id)),
    'grev_oy', case when x.durum in ('grev_oylama','grev') or x.grev_bas is not null then jsonb_build_object(
        'evet', (select count(*) from oyun.isen_grev_oy g where g.tis_id = x.id and g.oy),
        'hayir', (select count(*) from oyun.isen_grev_oy g where g.tis_id = x.id and not g.oy),
        'benim', (select g.oy from oyun.isen_grev_oy g where g.tis_id = x.id and g.user_id = u),
        'hakkim', exists (select 1 from oyun.isen_kapsam_liste(x.id) k where k.user_id = u)) end,
    'ben_muhatap', oyun.isen_muhatap_mi(x, u), 'ben_arabulucu', oyun.isen_arabulucu_mi(x, u),
    'ben_baskan', exists (select 1 from oyun.isen s where s.id = x.sendika_id and s.baskan = u),
    'ben_cb', oyun.isen_hukumet(u) in ('cb','cby'))
$$;

create or replace function oyun.isen_eylem_json(e oyun.isen_eylem, u uuid) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', e.id, 'sendika_id', e.sendika_id, 'sendika', (select s.ad from oyun.isen s where s.id = e.sendika_id),
    'tur', e.tur, 'il_id', e.il_id, 'il', (select i.ad from oyun.iller i where i.id = e.il_id), 'baslik', e.baslik, 'talep', e.talep,
    'bas', e.bas, 'bit', e.bit, 'durum', e.durum, 'katilimci', e.katilimci, 'toplam_kayip', e.toplam_kayip,
    'toplam_memnuniyet', round(e.toplam_memnuniyet, 2), 'mudahale', oyun.ist_ad(e.mudahale), 'mudahale_neden', e.mudahale_neden,
    'katildim', exists (select 1 from oyun.isen_eylem_katilim k where k.eylem_id = e.id and k.user_id = u))
$$;

create or replace function oyun.isen_uzlasma_json(z oyun.isen_uzlasma) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', z.id, 'sendika_id', z.sendika_id, 'sendika', (select s.ad from oyun.isen s where s.id = z.sendika_id),
    'tur', z.tur, 'talep', z.talep, 'durum', z.durum, 'olusturma', z.olusturma,
    'hukumet', oyun.ist_ad(z.hukumet), 'hukumet_rol', oyun.isen_rol_ad(z.hukumet_rol), 'teklif_metin', z.teklif_metin,
    'baslangic', z.baslangic, 'hedef', z.hedef, 'sure_gun', z.sure_gun, 'imza_zaman', z.imza_zaman, 'son_tarih', z.son_tarih,
    'sonuc_deger', z.sonuc_deger)
$$;

-- Uzlaşmada ölçülen gösterge
create or replace function oyun.isen_olcum(p_tur text) returns numeric
language sql stable set search_path = '' as $$
  select case p_tur when 'asgari_ucret' then u.asgari when 'issizlik' then round(u.issizlik::numeric, 2) when 'vergi' then u.vergi end
  from oyun.ulke u where u.id = 1
$$;

-- ============ PANEL ============
create or replace function public.isen_panel() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); m oyun.isen_uye; i oyun.istihdam; rol text := oyun.isen_hukumet(p.id);
begin
  select * into m from oyun.isen_uye where user_id = p.id;
  select * into i from oyun.istihdam where user_id = p.id and durum = 'aktif';
  return jsonb_build_object(
    'acik', a.aktif,
    'ayar', jsonb_build_object('kurulus_bedeli', a.kurulus_bedeli, 'aidat_max', a.aidat_max, 'odenek_max', a.odenek_max, 'zam_max', a.zam_max,
      'secim_gun', a.secim_gun, 'tis_sure_gun', a.tis_sure_gun, 'grev_max_gun', a.grev_max_gun, 'miting_bedel', a.miting_bedel,
      'sokak_bedel', a.sokak_bedel, 'isbirakma_bedel', a.isbirakma_bedel, 'oda_min_uye', a.oda_min_uye, 'birlik_min_uye', a.birlik_min_uye,
      'min_hesap_gun', a.min_hesap_gun, 'issiz_gun', a.issiz_gun),
    'isim', case when i.id is null then null else jsonb_build_object('sirket_id', i.sirket_id, 'sirket', (select s.ad from oyun.sirketler s where s.id = i.sirket_id), 'maas', i.maas) end,
    'uyelik', case when m.user_id is null then null else jsonb_build_object('sendika_id', m.sendika_id, 'katilim', m.katilim, 'aidat_son', m.aidat_son,
      'aidat_borc', m.aidat_borc, 'issiz_bas', m.issiz_bas, 'baskan', exists (select 1 from oyun.isen s where s.id = m.sendika_id and s.baskan = p.id)) end,
    'sendikalar', coalesce((select jsonb_agg(oyun.isen_ozet_json(q.s) order by q.n desc, (q.s).id)
      from (select s, (select count(*) from oyun.isen_uye x where x.sendika_id = s.id) n from oyun.isen s where not s.kapali order by 2 desc, s.id limit 200) q), '[]'::jsonb),
    'eylemler', coalesce((select jsonb_agg(oyun.isen_eylem_json(e, p.id) order by e.bas desc) from oyun.isen_eylem e where e.durum = 'aktif'), '[]'::jsonb),
    'hukumet_rol', rol, 'hukumet_rol_ad', case when rol is null then null else oyun.isen_rol_ad(rol) end,
    'uzlasma_bekleyen', case when rol in ('cb','cby','calisma') then coalesce((select jsonb_agg(oyun.isen_uzlasma_json(z) order by z.id)
      from oyun.isen_uzlasma z where z.durum = 'talep'), '[]'::jsonb) else '[]'::jsonb end,
    'masam', coalesce((select jsonb_agg(oyun.isen_tis_json(x, p.id) order by x.id desc) from oyun.isen_tis x
      where x.durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev') and (oyun.isen_muhatap_mi(x, p.id) or oyun.isen_arabulucu_mi(x, p.id)
        or (x.durum = 'grev' and oyun.isen_hukumet(p.id) in ('cb','cby')))), '[]'::jsonb),
    'gecmis_tis', coalesce((select jsonb_agg(oyun.isen_tis_json(q.y, p.id) order by (q.y).id desc) from (select y from oyun.isen_tis y where y.durum = 'imzali' order by y.id desc limit 10) q), '[]'::jsonb),
    'kollar', (select jsonb_agg(jsonb_build_object('kod', k, 'ad', oyun.isen_kol_ad(k))) from unnest(array['genel','gida','metal','insaat','ticaret','enerji',
      'tasimacilik','saglik','basin','banka','konaklama','iletisim','tekstil']) k));
end $$;

create or replace function public.isen_detay(p_sendika bigint) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.isen; uye boolean; sc oyun.isen_secim; t timestamptz := oyun.simdi(); a oyun.isen_ayar := oyun.isen_a();
begin
  select * into s from oyun.isen where id = p_sendika;
  if s.id is null then raise exception 'Böyle bir sendika yok.'; end if;
  uye := exists (select 1 from oyun.isen_uye where user_id = p.id and sendika_id = s.id);
  select * into sc from oyun.isen_secim where sendika_id = s.id order by id desc limit 1;
  return oyun.isen_ozet_json(s) || jsonb_build_object(
    'kapali', s.kapali, 'kapanis_neden', s.kapanis_neden, 'odenek', s.odenek,
    'kasa', case when uye or p.yonetici then s.kasa end,
    'uyeyim', uye, 'baskanim', s.baskan = p.id,
    'uyeler', coalesce((select jsonb_agg(jsonb_build_object('ad', oyun.ist_ad(m.user_id), 'il', (select il.ad from oyun.profiller pr join oyun.iller il on il.id = pr.il_id where pr.id = m.user_id),
        'isyeri', (select sr.ad from oyun.istihdam ix join oyun.sirketler sr on sr.id = ix.sirket_id where ix.user_id = m.user_id and ix.durum = 'aktif'),
        'katilim', m.katilim, 'baskan', m.user_id = s.baskan, 'issiz', m.issiz_bas is not null) order by (m.user_id = s.baskan) desc, m.katilim)
      from (select * from oyun.isen_uye where sendika_id = s.id order by katilim limit 150) m), '[]'::jsonb),
    'secim', case when sc.id is null then null else jsonb_build_object('id', sc.id, 'durum', sc.durum, 'aday_bas', sc.aday_bas, 'oy_bas', sc.oy_bas, 'oy_son', sc.oy_son,
      'kazanan', oyun.ist_ad(sc.kazanan), 'katilim', sc.katilim, 'sonuc', sc.sonuc,
      'adaylar', coalesce((select jsonb_agg(jsonb_build_object('id', ad.user_id, 'ad', oyun.ist_ad(ad.user_id), 'vaat', ad.vaat,
          'oy', case when sc.durum = 'bitti' then (select count(*) from oyun.isen_oy o where o.secim_id = sc.id and o.aday = ad.user_id) end) order by ad.zaman)
        from oyun.isen_aday ad where ad.secim_id = sc.id and not ad.cekildi), '[]'::jsonb),
      'adayim', exists (select 1 from oyun.isen_aday ad where ad.secim_id = sc.id and ad.user_id = p.id and not ad.cekildi),
      'oyum', (select oyun.ist_ad(o.aday) from oyun.isen_oy o where o.secim_id = sc.id and o.user_id = p.id),
      'hakkim', uye and exists (select 1 from oyun.isen_uye m where m.user_id = p.id and m.katilim <= t - make_interval(days => a.min_uyelik_gun))) end,
    'tisler', coalesce((select jsonb_agg(oyun.isen_tis_json(q.y, p.id) order by (q.y).id desc) from (select y from oyun.isen_tis y where y.sendika_id = s.id order by y.id desc limit 20) q), '[]'::jsonb),
    'eylemler', coalesce((select jsonb_agg(oyun.isen_eylem_json(q.y, p.id) order by (q.y).id desc) from (select y from oyun.isen_eylem y where y.sendika_id = s.id order by y.id desc limit 15) q), '[]'::jsonb),
    'uzlasmalar', coalesce((select jsonb_agg(oyun.isen_uzlasma_json(q.y) order by (q.y).id desc) from (select y from oyun.isen_uzlasma y where y.sendika_id = s.id order by y.id desc limit 10) q), '[]'::jsonb),
    'hareketler', case when uye or p.yonetici then coalesce((select jsonb_agg(jsonb_build_object('zaman', h.zaman, 'tutar', h.tutar, 'tur', h.tur, 'aciklama', h.aciklama) order by h.id desc)
      from (select * from oyun.isen_hareket where sendika_id = s.id order by id desc limit 30) h), '[]'::jsonb) end,
    'hedefler', case when s.baskan = p.id then jsonb_build_object(
      'sirketler', coalesce((select jsonb_agg(q) from (select jsonb_build_object('id', sr.id, 'ad', sr.ad,
          'uye', count(*) filter (where m.user_id is not null), 'calisan', count(*)) q
        from oyun.istihdam ix join oyun.sirketler sr on sr.id = ix.sirket_id and sr.aktif
        left join oyun.isen_uye m on m.user_id = ix.user_id and m.sendika_id = s.id
        where ix.durum = 'aktif' and ix.sirket_id in (select i2.sirket_id from oyun.istihdam i2 join oyun.isen_uye m2 on m2.user_id = i2.user_id and m2.sendika_id = s.id where i2.durum = 'aktif')
        group by sr.id, sr.ad) z), '[]'::jsonb),
      'iller', coalesce((select jsonb_agg(jsonb_build_object('il_id', q.il, 'il', (select il.ad from oyun.iller il where il.id = q.il), 'uye', q.n,
          'baskan', (select oyun.ist_ad(o.baskan) from oyun.oda o where o.il_id = q.il))) from (select oyun.isen_sirket_il(ix.sirket_id) il, count(*) n
        from oyun.isen_uye m join oyun.istihdam ix on ix.user_id = m.user_id and ix.durum = 'aktif' where m.sendika_id = s.id group by 1) q), '[]'::jsonb),
      'birlik_baskan', (select oyun.ist_ad(o.baskan) from oyun.oda o where o.il_id = 0)) end);
end $$;

-- ============ KURULUŞ / ÜYELİK ============
create or replace function public.isen_kur(p_ad text, p_kol text, p_amac text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); v_ad text; v_amac text; sid bigint;
  k text := coalesce(nullif(btrim(p_kol), ''), 'genel');
begin
  if not a.aktif then raise exception 'Sendika kuruluşu şu an kapalı.'; end if;
  perform 1 from oyun.profiller where id = p.id for update;
  if not exists (select 1 from oyun.istihdam where user_id = p.id and durum = 'aktif') then
    raise exception 'Sendikayı yalnız bir şirkette çalışan işçiler kurabilir. Önce İş Hayatı''ndan bir işe gir.';
  end if;
  if p.olusturma > t - make_interval(days => a.min_hesap_gun) then raise exception 'Hesabın en az % günlük olmalı.', a.min_hesap_gun; end if;
  if exists (select 1 from oyun.isen_uye where user_id = p.id) then raise exception 'Zaten bir sendikaya üyesin. Yeni sendika kurmak için önce ayrıl.'; end if;
  v_ad := oyun.metin_temizle(p_ad, 60);
  if length(v_ad) < 3 then raise exception 'Sendika adı en az 3 karakter olmalı.'; end if;
  if oyun.ist_uygunsuz(v_ad) then raise exception 'Sendika adında uygunsuz ifade var.'; end if;
  if exists (select 1 from oyun.isen where lower(ad) = lower(v_ad) and not kapali) then raise exception 'Bu adla faal bir sendika zaten var.'; end if;
  if k not in ('genel','gida','metal','insaat','ticaret','enerji','tasimacilik','saglik','basin','banka','konaklama','iletisim','tekstil') then k := 'genel'; end if;
  v_amac := oyun.metin_ops(p_amac, 500);
  perform oyun.para_islem(p.id, -a.kurulus_bedeli, 'sendika_kurulus', format('%s kuruluş bedeli', v_ad), t);
  insert into oyun.isen(ad, kol, amac, kurucu, baskan, baskan_bas, kurulus, aidat, sonraki_secim)
    values (v_ad, k, v_amac, p.id, p.id, t, t, a.aidat_varsayilan, t + make_interval(days => a.secim_gun)) returning id into sid;
  insert into oyun.isen_uye(user_id, sendika_id, katilim, aidat_son) values (p.id, sid, t, oyun.isen_gun() + a.secim_gun);
  perform oyun.olay('ekonomi', format('✊ Yeni işçi sendikası kuruldu: %s (%s). Kurucu başkan %s.', v_ad, oyun.isen_kol_ad(k), oyun.ist_ad(p.id)), p.il_id);
  perform oyun.kidem_ekle(p.id, 'sendika');
  return jsonb_build_object('id', sid);
end $$;

create or replace function public.isen_katil(p_sendika bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); s oyun.isen;
begin
  if not a.aktif then raise exception 'Sendikalar şu an kapalı.'; end if;
  perform 1 from oyun.profiller where id = p.id for update;
  select * into s from oyun.isen where id = p_sendika and not kapali;
  if s.id is null then raise exception 'Böyle faal bir sendika yok.'; end if;
  if not exists (select 1 from oyun.istihdam where user_id = p.id and durum = 'aktif') then
    raise exception 'Sendikaya yalnız bir şirkette çalışan işçiler üye olabilir. Önce İş Hayatı''ndan bir işe gir.';
  end if;
  if p.olusturma > t - make_interval(days => a.min_hesap_gun) then raise exception 'Hesabın en az % günlük olmalı.', a.min_hesap_gun; end if;
  if exists (select 1 from oyun.isen_uye where user_id = p.id) then raise exception 'Zaten bir sendikaya üyesin; aynı anda yalnız bir sendikaya üye olunabilir.'; end if;
  if s.aidat > 0 then perform oyun.para_islem(p.id, -s.aidat, 'sendika_aidat', format('%s ilk aylık aidat', s.ad), t);
    perform oyun.isen_kasa(s.id, s.aidat, 'aidat', 'İlk aidat: ' || oyun.ist_ad(p.id), p.id, t); end if;
  insert into oyun.isen_uye(user_id, sendika_id, katilim, aidat_son, toplam_aidat) values (p.id, s.id, t, oyun.isen_gun() + a.secim_gun, s.aidat);
  if s.baskan is not null then perform oyun.bildir(s.baskan, format('%s sendikanıza üye oldu.', oyun.ist_ad(p.id)), t); end if;
  return public.isen_detay(s.id);
end $$;

create or replace function public.isen_ayril() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.isen_uye;
begin
  select * into m from oyun.isen_uye where user_id = p.id;
  if m.user_id is null then raise exception 'Bir sendikaya üye değilsin.'; end if;
  if exists (select 1 from oyun.isen_tis t where t.sendika_id = m.sendika_id and t.durum = 'grev') and oyun.isen_hukumet(p.id) is null
     and exists (select 1 from oyun.istihdam i where i.user_id = p.id and i.durum = 'aktif' and oyun.isen_grev_tis(p.id, i.sirket_id) is not null) then
    raise exception 'Grevdeyken sendikadan ayrılamazsın; grev bitince ayrılabilirsin.';
  end if;
  perform oyun.isen_uye_cikar(p.id, 'kendi isteğinle ayrıldın.', oyun.simdi());
  return public.isen_panel();
end $$;

-- Sendikaya bağış (cüzdandan; kasa yalnız grev ödeneği ve eylem giderine harcanır)
create or replace function public.isen_bagis(p_sendika bigint, p_tutar numeric) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); s oyun.isen; x numeric := round(coalesce(p_tutar, 0)); bugun numeric;
begin
  select * into s from oyun.isen where id = p_sendika and not kapali;
  if s.id is null then raise exception 'Böyle faal bir sendika yok.'; end if;
  if x < 100 then raise exception 'Bağış en az 100 ₺ olmalı.'; end if;
  select coalesce(sum(tutar), 0) into bugun from oyun.isen_hareket where user_id = p.id and tur = 'bagis' and zaman >= date_trunc('day', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
  if bugun + x > a.bagis_gunluk_max then raise exception 'Sendikalara günde en çok % ₺ bağış yapabilirsin.', oyun.tl(a.bagis_gunluk_max); end if;
  perform oyun.para_islem(p.id, -x, 'sendika_bagis', format('%s sendikasına bağış', s.ad), t);
  perform oyun.isen_kasa(s.id, x, 'bagis', 'Bağış: ' || oyun.ist_ad(p.id), p.id, t);
  return public.isen_detay(s.id);
end $$;

-- ============ BAŞKAN İŞLEMLERİ ============
create or replace function public.isen_baskan_islem(p_sendika bigint, p_islem text, p_veri jsonb default '{}'::jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); s oyun.isen; x numeric; m text; b text;
begin
  s := oyun.isen_baskan_zorunlu(p_sendika, p.id);
  if p_islem = 'aidat' then
    x := round(coalesce((p_veri->>'tutar')::numeric, -1));
    if x < 0 or x > a.aidat_max then raise exception 'Aylık aidat 0 ile % ₺ arasında olmalı.', oyun.tl(a.aidat_max); end if;
    update oyun.isen set aidat = x where id = s.id;
    perform oyun.isen_duyur(s.id, format('%s aylık aidatı %s ₺ olarak belirledi (önceki %s ₺). Bir sonraki aidat gününden geçerlidir.', s.ad, oyun.tl(x), oyun.tl(s.aidat)), t);
  elsif p_islem = 'odenek' then
    x := round(coalesce((p_veri->>'tutar')::numeric, -1));
    if x < 0 or x > a.odenek_max then raise exception 'Günlük grev ödeneği 0 ile % ₺ arasında olmalı.', oyun.tl(a.odenek_max); end if;
    update oyun.isen set odenek = x where id = s.id;
  elsif p_islem = 'amac' then
    update oyun.isen set amac = oyun.metin_ops(p_veri->>'metin', 500) where id = s.id;
  elsif p_islem = 'duyuru' then
    b := oyun.metin_temizle(p_veri->>'baslik', 90); m := oyun.metin_temizle(p_veri->>'metin', 1000);
    if exists (select 1 from oyun.isen_hareket where sendika_id = s.id and tur = 'duyuru' and zaman > t - interval '6 hours') then
      raise exception 'Sendika 6 saatte bir kamuoyu açıklaması yapabilir.';
    end if;
    insert into oyun.isen_hareket(sendika_id, zaman, tutar, tur, aciklama, user_id) values (s.id, t, 0, 'duyuru', b, p.id);
    perform oyun.isen_duyur(s.id, format('📢 %s: %s — %s', s.ad, b, m), t);
    perform oyun.olay('ekonomi', format('📢 %s basın açıklaması: %s — %s', s.ad, b, left(m, 300)), p.il_id);
  else
    raise exception 'Bilinmeyen işlem.';
  end if;
  return public.isen_detay(s.id);
end $$;

-- ============ SEÇİM ============
create or replace function public.isen_aday_ol(p_vaat text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); m oyun.isen_uye; sc oyun.isen_secim;
begin
  select * into m from oyun.isen_uye where user_id = p.id;
  if m.user_id is null then raise exception 'Bir sendikaya üye değilsin.'; end if;
  if m.katilim > t - make_interval(days => a.min_uyelik_gun) then raise exception 'Aday olmak için en az % günlük üye olmalısın.', a.min_uyelik_gun; end if;
  if m.issiz_bas is not null then raise exception 'İşsizken başkanlığa aday olamazsın.'; end if;
  if m.aidat_borc > 0 then raise exception 'Aidat borcun varken aday olamazsın.'; end if;
  select * into sc from oyun.isen_secim where sendika_id = m.sendika_id and durum = 'aday' order by id desc limit 1 for update;
  if sc.id is null then raise exception 'Şu an adaylık açık değil. Sendika seçimleri ayda bir yapılır.'; end if;
  insert into oyun.isen_aday(secim_id, user_id, vaat, zaman) values (sc.id, p.id, oyun.metin_ops(p_vaat, 400), t)
    on conflict (secim_id, user_id) do update set cekildi = false, vaat = excluded.vaat, zaman = excluded.zaman;
  perform oyun.isen_duyur(m.sendika_id, format('%s sendika başkanlığına aday oldu.', oyun.ist_ad(p.id)), t);
  return public.isen_detay(m.sendika_id);
end $$;

create or replace function public.isen_aday_cekil() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.isen_uye;
begin
  select * into m from oyun.isen_uye where user_id = p.id;
  if m.user_id is null then raise exception 'Bir sendikaya üye değilsin.'; end if;
  update oyun.isen_aday a2 set cekildi = true from oyun.isen_secim sc
   where a2.secim_id = sc.id and sc.sendika_id = m.sendika_id and sc.durum in ('aday','oy') and a2.user_id = p.id and not a2.cekildi;
  if not found then raise exception 'Açık bir seçimde adaylığın yok.'; end if;
  return public.isen_detay(m.sendika_id);
end $$;

create or replace function public.isen_oy_ver(p_aday uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); m oyun.isen_uye; sc oyun.isen_secim;
begin
  select * into m from oyun.isen_uye where user_id = p.id;
  if m.user_id is null then raise exception 'Bir sendikaya üye değilsin.'; end if;
  if m.katilim > t - make_interval(days => a.min_uyelik_gun) then raise exception 'Oy kullanmak için en az % günlük üye olmalısın.', a.min_uyelik_gun; end if;
  select * into sc from oyun.isen_secim where sendika_id = m.sendika_id and durum = 'oy' and oy_son > t order by id desc limit 1;
  if sc.id is null then raise exception 'Şu an oylama açık değil.'; end if;
  if not exists (select 1 from oyun.isen_aday where secim_id = sc.id and user_id = p_aday and not cekildi) then raise exception 'Böyle bir aday yok.'; end if;
  insert into oyun.isen_oy(secim_id, user_id, aday, zaman) values (sc.id, p.id, p_aday, t);
  perform oyun.kidem_ekle(p.id, 'sendika');
  return public.isen_detay(m.sendika_id);
exception when unique_violation then
  raise exception 'Bu seçimde zaten oy kullandın.';
end $$;

-- ============ TOPLU İŞ SÖZLEŞMESİ ============
create or replace function public.isen_tis_ac(p_sendika bigint, p_muhatap text, p_hedef bigint, p_zam numeric, p_guvence boolean, p_metin text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); s oyun.isen; z numeric := round(coalesce(p_zam, 0), 1);
  calisan int; uye int; x oyun.isen_tis; tid bigint; il_say int;
begin
  s := oyun.isen_baskan_zorunlu(p_sendika, p.id);
  if z <= 0 or z > a.zam_max then raise exception 'Zam talebi %%0 ile %%% arasında olmalı.', a.zam_max; end if;
  if p_muhatap = 'sirket' then
    if not exists (select 1 from oyun.sirketler where id = p_hedef and aktif) then raise exception 'Şirket faaliyette değil.'; end if;
    select count(*), count(*) filter (where m.user_id is not null) into calisan, uye
      from oyun.istihdam i left join oyun.isen_uye m on m.user_id = i.user_id and m.sendika_id = s.id where i.sirket_id = p_hedef and i.durum = 'aktif';
    if uye = 0 or uye * 2 < calisan then
      raise exception 'Yetki için şirketteki çalışanların en az yarısı sendikanıza üye olmalı (şu an %/%).', uye, calisan;
    end if;
    if exists (select 1 from oyun.isen_tis where sirket_id = p_hedef and muhatap = 'sirket' and durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev')) then
      raise exception 'Bu şirketle süren bir toplu sözleşme süreci var.';
    end if;
    if exists (select 1 from oyun.isen_tis where sirket_id = p_hedef and muhatap = 'sirket' and durum = 'imzali' and bitis > t) then
      raise exception 'Bu şirkette yürürlükte bir toplu iş sözleşmesi var; süresi bitmeden yenisi açılamaz.';
    end if;
    insert into oyun.isen_tis(sendika_id, muhatap, sirket_id, acan, talep_zam, talep_guvence, talep_metin, son_tarih)
      values (s.id, 'sirket', p_hedef, p.id, z, coalesce(p_guvence, false), oyun.metin_ops(p_metin, 800), t + make_interval(hours => a.tis_yanit_saat)) returning * into x;
  elsif p_muhatap = 'oda' then
    if p_hedef is null or p_hedef < 0 or p_hedef > 81 then raise exception 'Geçersiz oda.'; end if;
    if not exists (select 1 from oyun.oda where il_id = p_hedef and baskan is not null) then
      raise exception '% başkansız; çerçeve sözleşme için muhatap yok. Oda seçilince yeniden dene.', oyun.oda_ad(p_hedef::smallint);
    end if;
    select count(*), count(distinct oyun.isen_sirket_il(i.sirket_id)) into uye, il_say
      from oyun.isen_uye m join oyun.istihdam i on i.user_id = m.user_id and i.durum = 'aktif'
      where m.sendika_id = s.id and (p_hedef = 0 or oyun.isen_sirket_il(i.sirket_id) = p_hedef);
    if p_hedef = 0 and (uye < a.birlik_min_uye or il_say < 2) then
      raise exception 'Odalar Birliği ile ulusal çerçeve sözleşme için en az % çalışan üye ve en az 2 ilde örgütlenme gerekir (şu an % üye, % il).', a.birlik_min_uye, uye, il_say;
    elsif p_hedef > 0 and uye < a.oda_min_uye then
      raise exception 'Bu ildeki şirketlerde en az % çalışan üyeniz olmalı (şu an %).', a.oda_min_uye, uye;
    end if;
    if exists (select 1 from oyun.isen_tis where sendika_id = s.id and muhatap = 'oda' and oda_il = p_hedef and (durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev') or (durum = 'imzali' and bitis > t))) then
      raise exception 'Bu odayla süren ya da yürürlükte bir sözleşmeniz var.';
    end if;
    insert into oyun.isen_tis(sendika_id, muhatap, oda_il, acan, talep_zam, talep_guvence, talep_metin, son_tarih)
      values (s.id, 'oda', p_hedef, p.id, z, coalesce(p_guvence, false), oyun.metin_ops(p_metin, 800), t + make_interval(hours => a.tis_yanit_saat)) returning * into x;
  else
    raise exception 'Muhatap şirket ya da ticaret odası olmalı.';
  end if;
  if (select count(*) from oyun.isen_tis where sendika_id = s.id and durum in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev')) > 5 then
    raise exception 'Bir sendikanın aynı anda en çok 5 açık toplu sözleşme süreci olabilir.';
  end if;
  perform oyun.isen_muhatap_bildir(x, format('✊ %s toplu iş sözleşmesi talebi gönderdi: %%%s zam%s. %s saat içinde kabul, karşı teklif ya da ret vermelisin; yoksa arabulucuya gider. Ekonomi › İşçi Sendikaları › Masam.',
    s.ad, oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end, a.tis_yanit_saat), t);
  perform oyun.isen_duyur(s.id, format('%s ile toplu sözleşme müzakeresi başladı: %%%s zam talebi.', oyun.isen_muhatap_ad(x), oyun.isen_yz(z)), t);
  perform oyun.olay('ekonomi', format('✊ %s, %s''ndan %%%s zam talep etti; toplu sözleşme müzakeresi başladı.', s.ad, oyun.isen_muhatap_ad(x), oyun.isen_yz(z)),
    case when x.muhatap = 'sirket' then oyun.isen_sirket_il(x.sirket_id) when x.oda_il > 0 then x.oda_il end);
  return oyun.isen_tis_json(x, p.id);
end $$;

-- Arabulucuya geçiş (zaman aşımı, ret ya da karşı teklifin reddi)
create or replace function oyun.isen_arabulucuya(p_tis bigint, p_neden text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare x oyun.isen_tis; a oyun.isen_ayar := oyun.isen_a(); o numeric; ara uuid; s_ad text;
begin
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.durum <> 'muzakere' then return; end if;
  o := oyun.isen_oneri(x);
  if x.muhatap = 'sirket' then select baskan into ara from oyun.oda where il_id = oyun.isen_sirket_il(x.sirket_id); end if;
  if ara is not null and oyun.ist_yetkili(x.sirket_id, ara) then ara := null; end if;
  update oyun.isen_tis set durum = 'arabulucu', son_tarih = t + make_interval(hours => a.arabulucu_saat), arabulucu = ara,
    oneri_zam = o, oneri_guvence = case when (select itibar from oyun.isen where id = x.sendika_id) >= 50 then talep_guvence else coalesce(karsi_guvence, false) end,
    oneri_metin = 'Sistem arabulucu önerisi (karşı teklif ile talep arasında, sendikanın itibarına göre).', oneri_sendika = false, oneri_isveren = false,
    neden = p_neden where id = p_tis returning * into x;
  select ad into s_ad from oyun.isen where id = x.sendika_id;
  perform oyun.isen_duyur(x.sendika_id, format('%s müzakeresi arabulucuya gitti (%s). Arabulucu önerisi: %%%s zam. İki taraf kabul ederse imzalanır.', oyun.isen_muhatap_ad(x), p_neden, oyun.isen_yz(o)), t);
  perform oyun.isen_muhatap_bildir(x, format('%s ile müzakere arabulucuya gitti. Arabulucu önerisi: %%%s zam. %s saat içinde kabul edebilirsin.', s_ad, oyun.isen_yz(o), a.arabulucu_saat), t);
  if ara is not null then
    perform oyun.bildir(ara, format('İl ticaret odası başkanı olarak %s ile %s arasındaki toplu sözleşmede arabulucusun. %s saat içinde öneriyi değiştirebilirsin.', s_ad, oyun.isen_muhatap_ad(x), a.arabulucu_saat), t);
  else
    perform oyun.isen_hukumete_bildir(format('%s ile %s arasındaki toplu sözleşme arabulucuda; Çalışma Bakanlığı olarak öneriyi değiştirebilirsin.', s_ad, oyun.isen_muhatap_ad(x)), array['calisma'], t);
  end if;
end $$;

-- İşveren tarafı (şirket yetkilisi / oda başkanı)
create or replace function public.isen_tis_isveren(p_tis bigint, p_karar text, p_zam numeric default null, p_guvence boolean default null, p_metin text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); x oyun.isen_tis; z numeric; s_ad text;
begin
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.id is null then raise exception 'Böyle bir toplu sözleşme süreci yok.'; end if;
  if not oyun.isen_muhatap_mi(x, p.id) then raise exception 'Bu sözleşmede işveren tarafı değilsin.'; end if;
  select ad into s_ad from oyun.isen where id = x.sendika_id;
  if p_karar = 'kabul' then
    if x.durum not in ('muzakere','arabulucu','grev_hakki','grev_oylama','grev') then raise exception 'Bu süreç kapanmış.'; end if;
    perform oyun.isen_imzala(x.id, x.talep_zam, x.talep_guvence, 'anlasma', t);
  elsif p_karar = 'oneri_kabul' then
    if x.durum not in ('arabulucu','grev_hakki','grev_oylama','grev') or x.oneri_zam is null then raise exception 'Kabul edilecek bir arabulucu önerisi yok.'; end if;
    if x.durum = 'arabulucu' and not x.oneri_sendika then
      update oyun.isen_tis set oneri_isveren = true where id = x.id;
      perform oyun.isen_duyur(x.sendika_id, format('%s arabulucu önerisini (%%%s) kabul etti. Başkan da kabul ederse sözleşme imzalanır.', oyun.isen_muhatap_ad(x), oyun.isen_yz(x.oneri_zam)), t);
    else
      perform oyun.isen_imzala(x.id, x.oneri_zam, x.oneri_guvence, 'arabulucu', t);
    end if;
  elsif p_karar = 'karsi' then
    if x.durum <> 'muzakere' then raise exception 'Karşı teklif yalnız müzakere aşamasında verilir.'; end if;
    if x.karsi_zaman is not null then raise exception 'Karşı teklifi bir kez verebilirsin.'; end if;
    z := round(coalesce(p_zam, -1), 1);
    if z < 0 or z >= x.talep_zam then raise exception 'Karşı teklif %%0 ile talep edilen %%% arasında olmalı.', x.talep_zam; end if;
    update oyun.isen_tis set karsi_zam = z, karsi_guvence = coalesce(p_guvence, false), karsi_metin = oyun.metin_ops(p_metin, 800), karsi_zaman = t,
      son_tarih = greatest(son_tarih, t + interval '24 hours') where id = x.id;
    perform oyun.bildir((select baskan from oyun.isen where id = x.sendika_id), format('%s karşı teklif verdi: %%%s zam%s. Kabul edebilir ya da reddedip arabulucuya gidebilirsin.',
      oyun.isen_muhatap_ad(x), oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end), t);
  elsif p_karar = 'ret' then
    if x.durum <> 'muzakere' then raise exception 'Ret yalnız müzakere aşamasında verilir.'; end if;
    perform oyun.isen_arabulucuya(x.id, 'işveren talebi reddetti', t);
  else
    raise exception 'Bilinmeyen karar.';
  end if;
  return oyun.isen_tis_json((select y from oyun.isen_tis y where y.id = x.id), p.id);
end $$;

-- Arabulucu önerisini değiştir (il oda başkanı / Çalışma Bakanı / CB)
create or replace function public.isen_tis_arabulucu(p_tis bigint, p_zam numeric, p_guvence boolean, p_metin text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.isen_tis; z numeric := round(coalesce(p_zam, -1), 1);
begin
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.id is null or x.durum <> 'arabulucu' then raise exception 'Bu süreç arabulucu aşamasında değil.'; end if;
  if not oyun.isen_arabulucu_mi(x, p.id) then raise exception 'Bu sözleşmede arabulucu değilsin.'; end if;
  if z < coalesce(x.karsi_zam, 0) or z > x.talep_zam then
    raise exception 'Öneri karşı teklif (%%%) ile talep (%%%) arasında olmalı.', coalesce(x.karsi_zam, 0), x.talep_zam;
  end if;
  update oyun.isen_tis set oneri_zam = z, oneri_guvence = coalesce(p_guvence, false), oneri_metin = oyun.metin_ops(p_metin, 600),
    arabulucu = p.id, oneri_sendika = false, oneri_isveren = false where id = x.id returning * into x;
  perform oyun.isen_duyur(x.sendika_id, format('Arabulucu %s yeni öneri yaptı: %%%s zam%s.', oyun.ist_ad(p.id), oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end), t);
  perform oyun.isen_muhatap_bildir(x, format('Arabulucu %s yeni öneri yaptı: %%%s zam%s.', oyun.ist_ad(p.id), oyun.isen_yz(z), case when p_guvence then ' + iş güvencesi' else '' end), t);
  return oyun.isen_tis_json(x, p.id);
end $$;

-- Sendika tarafı (başkan)
create or replace function public.isen_tis_sendika(p_tis bigint, p_karar text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); x oyun.isen_tis; n int;
begin
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.id is null then raise exception 'Böyle bir toplu sözleşme süreci yok.'; end if;
  perform oyun.isen_baskan_zorunlu(x.sendika_id, p.id);
  if p_karar = 'karsi_kabul' then
    if x.durum <> 'muzakere' or x.karsi_zaman is null then raise exception 'Kabul edilecek bir karşı teklif yok.'; end if;
    perform oyun.isen_imzala(x.id, x.karsi_zam, x.karsi_guvence, 'anlasma', t);
  elsif p_karar = 'karsi_ret' then
    if x.durum <> 'muzakere' or x.karsi_zaman is null then raise exception 'Reddedilecek bir karşı teklif yok.'; end if;
    perform oyun.isen_arabulucuya(x.id, 'sendika karşı teklifi reddetti', t);
  elsif p_karar = 'oneri_kabul' then
    if x.durum not in ('arabulucu','grev_hakki','grev_oylama','grev') or x.oneri_zam is null then raise exception 'Kabul edilecek bir arabulucu önerisi yok.'; end if;
    if x.durum = 'arabulucu' and not x.oneri_isveren then
      update oyun.isen_tis set oneri_sendika = true where id = x.id;
      perform oyun.isen_muhatap_bildir(x, format('Sendika arabulucu önerisini (%%%s) kabul etti. Sen de kabul edersen sözleşme imzalanır.', oyun.isen_yz(x.oneri_zam)), t);
    else
      perform oyun.isen_imzala(x.id, x.oneri_zam, x.oneri_guvence, 'arabulucu', t);
    end if;
  elsif p_karar = 'grev_oylama' then
    if x.durum <> 'grev_hakki' then raise exception 'Grev oylaması arabuluculuk sonuçsuz kalınca açılabilir.'; end if;
    select count(*) into n from oyun.isen_kapsam_liste(x.id);
    if n = 0 then raise exception 'Bu sözleşmenin kapsamında çalışan üyeniz kalmadı.'; end if;
    update oyun.isen_tis set durum = 'grev_oylama', son_tarih = t + make_interval(hours => a.grev_oy_saat) where id = x.id;
    insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t,
      format('🗳️ %s grev oylaması açtı (%s). %s saat içinde oy ver: Ekonomi › İşçi Sendikaları.', (select ad from oyun.isen where id = x.sendika_id), oyun.isen_muhatap_ad(x), a.grev_oy_saat)
      from oyun.isen_kapsam_liste(x.id) k;
    perform oyun.isen_muhatap_bildir(x, format('Sendika grev oylaması açtı. Oylama %s saat sürer; grev kararı çıkmadan talebi ya da arabulucu önerisini kabul edebilirsin.', a.grev_oy_saat), t);
  elsif p_karar = 'grev_bitir' then
    if x.durum <> 'grev' then raise exception 'Süren bir grev yok.'; end if;
    perform oyun.isen_imzala(x.id, coalesce(x.oneri_zam, oyun.isen_oneri(x)), coalesce(x.oneri_guvence, false), 'yhk', t);
  elsif p_karar = 'geri' then
    if x.durum not in ('muzakere','arabulucu','grev_hakki') then raise exception 'Bu aşamada talep geri çekilemez.'; end if;
    update oyun.isen_tis set durum = 'geri', neden = 'sendika talebi geri çekti' where id = x.id;
    perform oyun.isen_muhatap_bildir(x, format('%s toplu sözleşme talebini geri çekti.', (select ad from oyun.isen where id = x.sendika_id)), t);
  else
    raise exception 'Bilinmeyen karar.';
  end if;
  return oyun.isen_tis_json((select y from oyun.isen_tis y where y.id = x.id), p.id);
end $$;

create or replace function public.isen_grev_oy(p_tis bigint, p_oy boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.isen_tis;
begin
  select * into x from oyun.isen_tis where id = p_tis;
  if x.id is null or x.durum <> 'grev_oylama' or x.son_tarih <= t then raise exception 'Grev oylaması açık değil.'; end if;
  if p_oy is null then raise exception 'Oyunu seç.'; end if;
  if not exists (select 1 from oyun.isen_kapsam_liste(x.id) k where k.user_id = p.id) then
    raise exception 'Yalnız bu sözleşmenin kapsamındaki işyerlerinde çalışan üyeler oy verebilir.';
  end if;
  insert into oyun.isen_grev_oy(tis_id, user_id, oy, zaman) values (x.id, p.id, p_oy, t);
  perform oyun.kidem_ekle(p.id, 'sendika');
  return oyun.isen_tis_json(x, p.id);
exception when unique_violation then
  raise exception 'Bu grev oylamasında zaten oy verdin.';
end $$;

-- Grev ertelemesi (Cumhurbaşkanı; ertelenen grev Yüksek Hakem Kurulu kararıyla sonuçlanır)
create or replace function public.isen_grev_ertele(p_tis bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.isen_tis; g text; rol text := oyun.isen_hukumet(p.id);
begin
  if rol not in ('cb','cby') or rol is null then raise exception 'Grevi yalnız Cumhurbaşkanı erteleyebilir.'; end if;
  select * into x from oyun.isen_tis where id = p_tis for update;
  if x.id is null or x.durum <> 'grev' then raise exception 'Süren bir grev yok.'; end if;
  g := oyun.metin_temizle(p_gerekce, 300);
  update oyun.isen_tis set ertelendi = true, neden = 'grev ertelendi: ' || g where id = x.id;
  update oyun.isen set itibar = oyun.sinir(itibar + 3, 0, 100) where id = x.sendika_id;
  update oyun.ulke set memnuniyet = greatest(0, memnuniyet - 0.3) where id = 1;
  perform oyun.olay('hukumet', format('⚖️ %s, %s grevini erteledi (%s). Uyuşmazlık Yüksek Hakem Kurulu kararıyla sonuçlandı.', oyun.isen_rol_ad(rol),
    (select ad from oyun.isen where id = x.sendika_id), g));
  perform oyun.isen_imzala(x.id, coalesce(x.oneri_zam, oyun.isen_oneri(x)), coalesce(x.oneri_guvence, false), 'yhk', t);
  return oyun.isen_tis_json((select y from oyun.isen_tis y where y.id = x.id), p.id);
end $$;

-- ============ EYLEMLER ============
create or replace function public.isen_eylem_ac(p_sendika bigint, p_tur text, p_il int, p_baslik text, p_talep text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); s oyun.isen; bedel numeric; sure int; eid bigint; b text; tl text;
begin
  s := oyun.isen_baskan_zorunlu(p_sendika, p.id);
  if p_tur not in ('miting','sokak','is_birakma') then raise exception 'Eylem türü miting, sokak eylemi ya da iş bırakma olmalı.'; end if;
  if not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Geçersiz il.'; end if;
  if exists (select 1 from oyun.isen_eylem where sendika_id = s.id and durum = 'aktif') then raise exception 'Sendikanın süren bir eylemi var.'; end if;
  if p_tur = 'miting' and s.son_miting > t - make_interval(hours => a.miting_ara_saat) then
    raise exception 'Yeni miting için % saat beklemelisin.', a.miting_ara_saat;
  end if;
  if p_tur <> 'miting' then
    if s.son_eylem > t - make_interval(hours => a.eylem_ara_saat) then raise exception 'Yeni sokak/iş bırakma eylemi için % saat beklemelisin.', a.eylem_ara_saat; end if;
    if (select count(*) from oyun.isen_eylem where durum = 'aktif' and tur <> 'miting') >= a.ulke_eylem_max then
      raise exception 'Ülkede aynı anda en çok % sendika eylemi olabilir. Biri bitince yeniden dene.', a.ulke_eylem_max;
    end if;
  end if;
  b := oyun.metin_temizle(p_baslik, 90);
  bedel := case p_tur when 'miting' then a.miting_bedel when 'sokak' then a.sokak_bedel else a.isbirakma_bedel end;
  sure := case p_tur when 'miting' then a.miting_saat else a.eylem_saat end;
  tl := case p_tur when 'miting' then 'Miting' when 'sokak' then 'Sokak eylemi' else 'İş bırakma eylemi' end;
  perform oyun.isen_kasa(s.id, -bedel, 'eylem', tl || ': ' || b, p.id, t);
  insert into oyun.isen_eylem(sendika_id, tur, il_id, baslik, talep, baslatan, bas, bit, son_etki)
    values (s.id, p_tur, p_il, b, oyun.metin_ops(p_talep, 600), p.id, t, t + make_interval(hours => sure), t) returning id into eid;
  insert into oyun.isen_eylem_katilim(eylem_id, user_id, zaman) values (eid, p.id, t);
  update oyun.isen_eylem set katilimci = 1 where id = eid;
  if p_tur = 'miting' then update oyun.isen set son_miting = t where id = s.id; else update oyun.isen set son_eylem = t where id = s.id; end if;
  perform oyun.isen_duyur(s.id, format('✊ %s: %s (%s, %s saat). Katılmak için Ekonomi › İşçi Sendikaları.%s', tl, b, (select ad from oyun.iller where id = p_il), sure,
    case when p_tur = 'is_birakma' then ' Katılan üyeler eylem boyunca mesai yapmaz.' else '' end), t);
  perform oyun.olay(case when p_tur = 'miting' then 'ekonomi' else 'siyaset' end, format('✊ %s %s düzenliyor: %s%s', s.ad,
    lower(tl), b, case when btrim(coalesce(p_talep, '')) <> '' then ' — Talep: ' || left(p_talep, 200) else '' end), p_il::smallint);
  if p_tur <> 'miting' then
    perform oyun.isen_hukumete_bildir(format('✊ %s %s başlattı (%s): %s. Uzlaşma masası ya da müdahale: Ekonomi › İşçi Sendikaları.', s.ad, lower(tl),
      (select ad from oyun.iller where id = p_il), b), array['cb','cby','calisma','icisleri'], t);
  end if;
  return oyun.isen_eylem_json((select e from oyun.isen_eylem e where e.id = eid), p.id);
end $$;

create or replace function public.isen_eylem_katil(p_eylem bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); e oyun.isen_eylem;
begin
  select * into e from oyun.isen_eylem where id = p_eylem for update;
  if e.id is null or e.durum <> 'aktif' or e.bit <= t then raise exception 'Eylem sürmüyor.'; end if;
  if p.olusturma > t - make_interval(days => a.min_hesap_gun) then raise exception 'Hesabın en az % günlük olmalı.', a.min_hesap_gun; end if;
  if e.tur = 'is_birakma' and not exists (select 1 from oyun.isen_uye where user_id = p.id and sendika_id = e.sendika_id) then
    raise exception 'İş bırakma eylemine yalnız sendikanın üyeleri katılabilir.';
  end if;
  if e.tur <> 'miting' and oyun.isen_hukumet(p.id) is not null then raise exception 'Hükümet üyeleri sendika eylemine katılamaz.'; end if;
  insert into oyun.isen_eylem_katilim(eylem_id, user_id, zaman) values (e.id, p.id, t);
  update oyun.isen_eylem set katilimci = katilimci + 1 where id = e.id returning * into e;
  perform oyun.kidem_ekle(p.id, 'sendika');
  -- iş bırakma: katılan çalışanın işvereni bir günlük üretim kaybı yaşar
  if e.tur = 'is_birakma' then
    update oyun.sirketler s set kasa = greatest(0, s.kasa - (select round(least(i.maas, k.piyasa_ucret) * k.katma_kat) from oyun.kg_ayar k where k.id = 1))
      from oyun.istihdam i where i.user_id = p.id and i.durum = 'aktif' and s.id = i.sirket_id;
  end if;
  return oyun.isen_eylem_json(e, p.id);
exception when unique_violation then
  raise exception 'Bu eyleme zaten katıldın.';
end $$;

create or replace function public.isen_eylem_mudahale(p_eylem bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); a oyun.isen_ayar := oyun.isen_a(); t timestamptz := oyun.simdi(); e oyun.isen_eylem; rol text := oyun.isen_hukumet(p.id); g text;
begin
  if rol is null or rol not in ('cb','cby','icisleri') then raise exception 'Eylemi yalnız Cumhurbaşkanı ya da İçişleri Bakanı sona erdirebilir.'; end if;
  select * into e from oyun.isen_eylem where id = p_eylem for update;
  if e.id is null or e.durum <> 'aktif' then raise exception 'Eylem sürmüyor.'; end if;
  if e.tur = 'miting' then raise exception 'Yasal miting dağıtılamaz; süresi dolunca kendiliğinden biter.'; end if;
  g := oyun.metin_temizle(p_gerekce, 300);
  update oyun.isen_eylem set durum = 'dagitildi', kapandi = t, mudahale = p.id, mudahale_neden = g where id = e.id;
  update oyun.ulke set memnuniyet = greatest(0, memnuniyet - a.dagit_bedel) where id = 1;
  update oyun.isen set itibar = oyun.sinir(itibar + 3, 0, 100) where id = e.sendika_id;
  perform oyun.isen_duyur(e.sendika_id, format('%s eylemi %s tarafından sona erdirildi: %s', e.baslik, oyun.isen_rol_ad(rol), g), t);
  perform oyun.olay('siyaset', format('🚨 %s, "%s" eylemini (%s) sona erdirdi: %s', oyun.isen_rol_ad(rol), e.baslik, (select ad from oyun.isen where id = e.sendika_id), g), e.il_id);
  return oyun.isen_eylem_json((select x from oyun.isen_eylem x where x.id = e.id), p.id);
end $$;

-- ============ HÜKÜMETLE UZLAŞMA ============
create or replace function public.isen_uzlasma_talep(p_sendika bigint, p_tur text, p_talep text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.isen; zid bigint;
begin
  s := oyun.isen_baskan_zorunlu(p_sendika, p.id);
  if p_tur not in ('asgari_ucret','issizlik','vergi','genel') then raise exception 'Talep türü geçersiz.'; end if;
  if exists (select 1 from oyun.isen_uzlasma where sendika_id = s.id and durum in ('talep','teklif','imzali')) then
    raise exception 'Hükümetle açık bir uzlaşma süreciniz var.';
  end if;
  if exists (select 1 from oyun.isen_uzlasma where sendika_id = s.id and olusturma > t - interval '72 hours') then
    raise exception 'Hükümete 72 saatte bir talep yollanabilir.';
  end if;
  insert into oyun.isen_uzlasma(sendika_id, tur, talep, olusturma) values (s.id, p_tur, oyun.metin_temizle(p_talep, 800), t) returning id into zid;
  perform oyun.isen_hukumete_bildir(format('✊ %s hükümetten uzlaşma talep ediyor (%s). Teklif ya da ret: Ekonomi › İşçi Sendikaları.', s.ad,
    case p_tur when 'asgari_ucret' then 'asgari ücret' when 'issizlik' then 'işsizlik' when 'vergi' then 'vergi' else 'genel talep' end), array['cb','cby','calisma'], t);
  perform oyun.olay('ekonomi', format('✊ %s hükümete uzlaşma çağrısı yaptı: %s', s.ad, left(p_talep, 250)));
  return oyun.isen_uzlasma_json((select z from oyun.isen_uzlasma z where z.id = zid));
end $$;

create or replace function public.isen_uzlasma_hukumet(p_id bigint, p_karar text, p_hedef numeric default null, p_gun int default null, p_metin text default '') returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); z oyun.isen_uzlasma; rol text := oyun.isen_hukumet(p.id); b numeric; h numeric;
begin
  if rol is null or rol not in ('cb','cby','calisma') then raise exception 'Uzlaşma masasında yalnız Cumhurbaşkanı, CB yardımcısı ya da Çalışma Bakanı hükümeti temsil eder.'; end if;
  select * into z from oyun.isen_uzlasma where id = p_id for update;
  if z.id is null or z.durum <> 'talep' then raise exception 'Bu talep yanıt beklemiyor.'; end if;
  if p_karar = 'ret' then
    update oyun.isen_uzlasma set durum = 'reddedildi', hukumet = p.id, hukumet_rol = rol, teklif_metin = oyun.metin_ops(p_metin, 600), teklif_zaman = t where id = z.id;
    update oyun.isen set itibar = oyun.sinir(itibar + 2, 0, 100) where id = z.sendika_id;
    perform oyun.isen_duyur(z.sendika_id, format('%s sendikanın uzlaşma talebini reddetti.', oyun.isen_rol_ad(rol)), t);
  elsif p_karar = 'teklif' then
    if coalesce(p_gun, 0) < 3 or p_gun > 30 then raise exception 'Taahhüt süresi 3–30 gün olmalı.'; end if;
    b := oyun.isen_olcum(z.tur);
    if z.tur <> 'genel' then
      h := round(coalesce(p_hedef, -1), 2);
      if z.tur = 'asgari_ucret' and h <= b then raise exception 'Asgari ücret hedefi bugünkü değerden (% ₺) yüksek olmalı.', oyun.tl(b); end if;
      if z.tur in ('issizlik','vergi') and (h >= b or h < 0) then raise exception 'Hedef bugünkü değerden (%) düşük olmalı.', b; end if;
    end if;
    update oyun.isen_uzlasma set durum = 'teklif', hukumet = p.id, hukumet_rol = rol, teklif_metin = oyun.metin_ops(p_metin, 800), baslangic = b,
      hedef = h, sure_gun = p_gun, teklif_zaman = t where id = z.id;
    perform oyun.bildir((select baskan from oyun.isen where id = z.sendika_id), format('%s uzlaşma teklifi verdi%s, süre %s gün. İmzala ya da reddet: Ekonomi › İşçi Sendikaları.',
      oyun.isen_rol_ad(rol), case when z.tur = 'asgari_ucret' then format(': asgari ücret %s ₺', oyun.tl(h)) when z.tur = 'issizlik' then format(': işsizlik %%%s', h)
        when z.tur = 'vergi' then format(': vergi %%%s', h) else '' end, p_gun), t);
  else
    raise exception 'Bilinmeyen karar.';
  end if;
  return oyun.isen_uzlasma_json((select y from oyun.isen_uzlasma y where y.id = z.id));
end $$;

create or replace function public.isen_uzlasma_sendika(p_id bigint, p_karar text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); z oyun.isen_uzlasma; s_ad text;
begin
  select * into z from oyun.isen_uzlasma where id = p_id for update;
  if z.id is null then raise exception 'Böyle bir uzlaşma yok.'; end if;
  perform oyun.isen_baskan_zorunlu(z.sendika_id, p.id);
  select ad into s_ad from oyun.isen where id = z.sendika_id;
  if p_karar = 'imzala' then
    if z.durum <> 'teklif' then raise exception 'İmzalanacak bir teklif yok.'; end if;
    update oyun.isen_uzlasma set durum = 'imzali', imza_zaman = t, son_tarih = t + make_interval(days => z.sure_gun) where id = z.id;
    update oyun.isen_eylem set durum = 'uzlasildi', kapandi = t where sendika_id = z.sendika_id and durum = 'aktif' and tur <> 'miting';
    update oyun.ulke set memnuniyet = least(100, memnuniyet + 0.5) where id = 1;
    update oyun.isen set itibar = oyun.sinir(itibar + 3, 0, 100) where id = z.sendika_id;
    perform oyun.isen_duyur(z.sendika_id, format('🤝 %s hükümetle uzlaşma protokolü imzaladı. Süren eylemler sona erdi.', s_ad), t);
    perform oyun.bildir(z.hukumet, format('%s uzlaşma protokolünü imzaladı. Taahhüt %s gün içinde yerine getirilmeli.', s_ad, z.sure_gun), t);
    perform oyun.olay('hukumet', format('🤝 Hükümet ile %s arasında uzlaşma protokolü imzalandı%s.', s_ad,
      case when z.tur = 'asgari_ucret' then format(': asgari ücret %s gün içinde %s ₺', z.sure_gun, oyun.tl(z.hedef)) when z.tur = 'issizlik' then format(': işsizlik %s gün içinde %%%s', z.sure_gun, z.hedef)
        when z.tur = 'vergi' then format(': vergi %s gün içinde %%%s', z.sure_gun, z.hedef) else '' end));
  elsif p_karar = 'ret' then
    if z.durum not in ('teklif','talep') then raise exception 'Bu süreç kapanmış.'; end if;
    update oyun.isen_uzlasma set durum = 'reddedildi' where id = z.id;
    if z.hukumet is not null then perform oyun.bildir(z.hukumet, format('%s uzlaşma teklifini reddetti.', s_ad), t); end if;
  else
    raise exception 'Bilinmeyen karar.';
  end if;
  return public.isen_detay(z.sendika_id);
end $$;

-- ============ YÖNETİM ============
create or replace function public.isen_yonetim_kapat(p_sendika bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); g text := btrim(coalesce(p_gerekce, ''));
begin
  if length(g) < 5 then raise exception 'Gerekçe en az 5 karakter olmalı.'; end if;
  if not exists (select 1 from oyun.isen where id = p_sendika and not kapali) then raise exception 'Böyle faal bir sendika yok.'; end if;
  perform oyun.isen_kapat(p_sendika, 'oyun yönetimi kararı: ' || g, oyun.simdi());
  return jsonb_build_object('tamam', true);
end $$;

-- ============ ZAMANLAYICI ============
create or replace function oyun.isen_tick() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare a oyun.isen_ayar := oyun.isen_a(); kg oyun.kg_ayar := oyun.kg_a(); t timestamptz := oyun.simdi(); g date := oyun.isen_gun();
  r record; r2 record; x oyun.isen_tis; sc oyun.isen_secim; n int := 0; hata int := 0; evet int; hayir int; hak int; kaz uuid; v_sonuc jsonb; metin text;
  saat numeric; kayip numeric; mem numeric; tlm numeric := oyun.pazar_tl_milyar(); s_ad text; k int; o numeric;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.isen_tick')) then return jsonb_build_object('kilitli', true); end if;
  if not a.aktif then return jsonb_build_object('kapali', true); end if;

  -- 1) Seçim aç / oylamaya geç / sonuçlandır
  for r in select s.id from oyun.isen s where not s.kapali and s.sonraki_secim <= t
             and not exists (select 1 from oyun.isen_secim e where e.sendika_id = s.id and e.durum in ('aday','oy')) order by s.id limit 100 loop
    begin
      insert into oyun.isen_secim(sendika_id, aday_bas, oy_bas, oy_son) values (r.id, t, t + make_interval(hours => a.aday_saat), t + make_interval(hours => a.aday_saat + a.oy_saat));
      update oyun.isen set sonraki_secim = t + make_interval(days => a.secim_gun) where id = r.id;
      perform oyun.isen_duyur(r.id, format('🗳️ Sendika başkanlık seçimi başladı: %s saat adaylık, ardından %s saat oylama. Aday olabilir ya da oy verebilirsin.', a.aday_saat, a.oy_saat), t);
      n := n + 1;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;
  update oyun.isen_secim set durum = 'oy' where durum = 'aday' and oy_bas <= t;
  for r in select e.id from oyun.isen_secim e where e.durum = 'oy' and e.oy_son <= t order by e.id limit 100 loop
    begin
      select * into sc from oyun.isen_secim where id = r.id for update;
      select coalesce(jsonb_agg(jsonb_build_object('ad', oyun.ist_ad(q.user_id), 'oy', q.oy) order by q.oy desc, q.zaman), '[]'::jsonb),
             (array_agg(q.user_id order by q.oy desc, (q.user_id = (select baskan from oyun.isen where id = sc.sendika_id)) desc, q.zaman))[1]
        into v_sonuc, kaz
        from (select ad.user_id, ad.zaman, (select count(*) from oyun.isen_oy o where o.secim_id = sc.id and o.aday = ad.user_id) oy
                from oyun.isen_aday ad where ad.secim_id = sc.id and not ad.cekildi
                  and exists (select 1 from oyun.isen_uye m where m.user_id = ad.user_id and m.sendika_id = sc.sendika_id)) q;
      select ad into s_ad from oyun.isen where id = sc.sendika_id;
      update oyun.isen_secim set durum = 'bitti', kazanan = kaz, sonuc = v_sonuc, katilim = (select count(*) from oyun.isen_oy o where o.secim_id = sc.id) where id = sc.id;
      if kaz is null then
        perform oyun.isen_duyur(sc.sendika_id, 'Sendika seçiminde aday çıkmadı; başkan görevine devam ediyor.', t);
      else
        update oyun.isen set baskan = kaz, baskan_bas = case when baskan is distinct from kaz then t else baskan_bas end where id = sc.sendika_id;
        select string_agg(format('%s %s oy', q->>'ad', q->>'oy'), ', ') into metin from jsonb_array_elements(v_sonuc) q;
        perform oyun.isen_duyur(sc.sendika_id, format('🗳️ Sendika seçimi sonuçlandı: başkan %s. Sonuçlar: %s.', oyun.ist_ad(kaz), metin), t);
        perform oyun.olay('ekonomi', format('🗳️ %s başkanlık seçimi: %s kazandı (%s).', s_ad, oyun.ist_ad(kaz), metin));
      end if;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;

  -- 2) Toplu sözleşme aşamaları
  for r in select id, durum from oyun.isen_tis where durum in ('muzakere','arabulucu','grev_hakki','grev_oylama') and son_tarih <= t order by id limit 200 loop
    begin
      select * into x from oyun.isen_tis where id = r.id for update;
      select ad into s_ad from oyun.isen where id = x.sendika_id;
      if x.durum = 'muzakere' then
        perform oyun.isen_arabulucuya(x.id, case when x.karsi_zaman is null then 'işveren süresinde yanıt vermedi' else 'karşı teklif süresinde kabul edilmedi' end, t);
      elsif x.durum = 'arabulucu' then
        update oyun.isen_tis set durum = 'grev_hakki', son_tarih = t + make_interval(hours => a.grev_karar_saat) where id = x.id;
        perform oyun.isen_duyur(x.sendika_id, format('%s ile arabuluculuk sonuçsuz kaldı. Başkan %s saat içinde grev oylaması açabilir; açılmazsa süreç düşer.', oyun.isen_muhatap_ad(x), a.grev_karar_saat), t);
        perform oyun.isen_muhatap_bildir(x, format('%s ile arabuluculuk sonuçsuz kaldı; sendika grev oylamasına gidebilir. Talebi ya da arabulucu önerisini hâlâ kabul edebilirsin.', s_ad), t);
      elsif x.durum = 'grev_hakki' then
        update oyun.isen_tis set durum = 'dustu', neden = 'grev kararı süresinde alınmadı' where id = x.id;
        perform oyun.isen_duyur(x.sendika_id, format('%s ile toplu sözleşme süreci düştü: grev oylaması süresinde açılmadı.', oyun.isen_muhatap_ad(x)), t);
      else
        select count(*) filter (where g2.oy), count(*) filter (where not g2.oy) into evet, hayir from oyun.isen_grev_oy g2 where g2.tis_id = x.id;
        select count(*) into hak from oyun.isen_kapsam_liste(x.id);
        if evet > hayir and (evet + hayir) * 3 >= greatest(1, hak) then
          update oyun.isen_tis set durum = 'grev', grev_bas = t, grev_son = t + make_interval(days => a.grev_max_gun), grev_gun = g where id = x.id;
          perform oyun.isen_duyur(x.sendika_id, format('✊ GREV: %s işyerlerinde grev başladı (evet %s, hayır %s). Grevdeki üyeler mesai yapmaz; grev ödeneği sendika kasasından ödenir. En çok %s gün sürer.',
            oyun.isen_muhatap_ad(x), evet, hayir, a.grev_max_gun), t);
          perform oyun.isen_muhatap_bildir(x, format('✊ %s grev kararı aldı. Grev süresince sendikalı çalışanlar mesai yapmaz, yerine işçi alınamaz ve her gün üretim kaybı yaşarsın. Talebi ya da arabulucu önerisini kabul ederek grevi bitirebilirsin.', s_ad), t);
          perform oyun.olay('ekonomi', format('✊ %s, %s işyerlerinde greve çıktı.', s_ad, oyun.isen_muhatap_ad(x)),
            case when x.muhatap = 'sirket' then oyun.isen_sirket_il(x.sirket_id) when x.oda_il > 0 then x.oda_il end);
          perform oyun.isen_hukumete_bildir(format('✊ %s, %s işyerlerinde greve çıktı. Cumhurbaşkanı grevi erteleyebilir (Yüksek Hakem Kurulu).', s_ad, oyun.isen_muhatap_ad(x)), array['cb','cby','calisma'], t);
        else
          update oyun.isen_tis set durum = 'dustu', neden = format('grev oylamasında karar çıkmadı (evet %s, hayır %s, %s üyeden)', evet, hayir, hak) where id = x.id;
          perform oyun.isen_duyur(x.sendika_id, format('Grev oylamasında karar çıkmadı (evet %s, hayır %s). Süreç düştü.', evet, hayir), t);
        end if;
      end if;
      n := n + 1;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;

  -- 3) Süren grevler: günlük kayıp ve grev ödeneği; süre dolunca Yüksek Hakem Kurulu
  for r in select id from oyun.isen_tis where durum = 'grev' order by id limit 100 loop
    begin
      select * into x from oyun.isen_tis where id = r.id for update;
      if x.grev_son <= t then
        perform oyun.isen_imzala(x.id, coalesce(x.oneri_zam, oyun.isen_oneri(x)), coalesce(x.oneri_guvence, false), 'yhk', t);
      elsif x.grev_gun is distinct from g then
        update oyun.isen_tis set grev_gun = g where id = x.id;
        k := 0;
        for r2 in select * from oyun.isen_kapsam_liste(x.id) loop
          update oyun.sirketler set kasa = greatest(0, kasa - round(least(r2.maas, kg.piyasa_ucret) * kg.katma_kat)) where id = r2.sirket_id;
          if (select odenek from oyun.isen where id = x.sendika_id) > 0 then
            begin
              perform oyun.isen_kasa(x.sendika_id, -(select odenek from oyun.isen where id = x.sendika_id), 'odenek', 'Grev ödeneği: ' || oyun.ist_ad(r2.user_id), r2.user_id, t);
              perform oyun.para_islem(r2.user_id, (select odenek from oyun.isen where id = x.sendika_id), 'grev_odenegi', 'Grev ödeneği', t);
            exception when others then null; end;
          end if;
          k := k + 1;
        end loop;
        if k > 0 then
          perform oyun.isen_muhatap_bildir(x, format('Grev sürüyor: bugün %s grevci nedeniyle üretim kaybı yaşandı.', k), t);
        end if;
      end if;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;

  -- 4) Eylemler: saatlik etki ve bitiş
  for r in select id from oyun.isen_eylem where durum = 'aktif' order by id limit 100 loop
    begin
      perform 1 from oyun.isen_eylem where id = r.id for update;
      declare e oyun.isen_eylem; begin
        select * into e from oyun.isen_eylem where id = r.id;
        saat := floor(extract(epoch from (least(t, e.bit) - coalesce(e.son_etki, e.bas))) / 3600);
        if e.tur <> 'miting' and saat >= 1 then
          kayip := round(e.katilimci * a.saatlik_kayip * saat * case when e.tur = 'is_birakma' then 1.5 else 1 end);
          mem := least(a.memnuniyet_saat_max, e.katilimci * 0.002) * saat;
          update oyun.ulke set hazine = hazine - kayip / tlm, memnuniyet = greatest(0, memnuniyet - mem) where id = 1;
          update oyun.isen_eylem set son_etki = coalesce(son_etki, bas) + make_interval(hours => saat::int), toplam_kayip = toplam_kayip + kayip,
            toplam_memnuniyet = toplam_memnuniyet + mem where id = e.id;
        end if;
        if e.bit <= t then
          update oyun.isen_eylem set durum = 'bitti', kapandi = t where id = e.id;
          if e.tur = 'miting' then
            update oyun.isen set itibar = oyun.sinir(itibar + least(10, 1 + e.katilimci / 3.0), 0, 100) where id = e.sendika_id;
          else
            update oyun.isen set itibar = oyun.sinir(itibar + least(6, e.katilimci / 5.0), 0, 100) where id = e.sendika_id;
          end if;
          select * into e from oyun.isen_eylem where id = r.id;
          perform oyun.isen_duyur(e.sendika_id, format('%s sona erdi: %s katılımcı%s.', e.baslik, e.katilimci,
            case when e.tur <> 'miting' then format(', ekonomiye maliyeti %s ₺', oyun.tl(e.toplam_kayip)) else '' end), t);
          perform oyun.olay(case when e.tur = 'miting' then 'ekonomi' else 'siyaset' end, format('%s: "%s" %s katılımcıyla sona erdi.',
            (select ad from oyun.isen where id = e.sendika_id), e.baslik, e.katilimci), e.il_id);
        end if;
      end;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;

  -- 5) Uzlaşma: yanıtsız talepler ve taahhüt takibi
  update oyun.isen_uzlasma set durum = 'cevapsiz' where durum in ('talep','teklif') and olusturma < t - interval '7 days';
  for r in select id from oyun.isen_uzlasma where durum = 'imzali' and son_tarih <= t order by id limit 50 loop
    begin
      declare z oyun.isen_uzlasma; v numeric; ok boolean; begin
        select * into z from oyun.isen_uzlasma where id = r.id for update;
        v := oyun.isen_olcum(z.tur);
        ok := case z.tur when 'asgari_ucret' then v >= z.hedef when 'issizlik' then v <= z.hedef when 'vergi' then v <= z.hedef else true end;
        update oyun.isen_uzlasma set durum = case when ok then 'tutuldu' else 'tutulmadi' end, sonuc_zaman = t, sonuc_deger = v where id = z.id;
        select ad into s_ad from oyun.isen where id = z.sendika_id;
        if ok then
          update oyun.ulke set memnuniyet = least(100, memnuniyet + 0.5) where id = 1;
          perform oyun.olay('hukumet', format('✅ Hükümet %s ile imzaladığı uzlaşma protokolündeki taahhüdü yerine getirdi.', s_ad));
        else
          update oyun.ulke set memnuniyet = greatest(0, memnuniyet - 1) where id = 1;
          update oyun.isen set itibar = oyun.sinir(itibar + 5, 0, 100) where id = z.sendika_id;
          perform oyun.olay('hukumet', format('❌ Hükümet %s ile imzaladığı uzlaşma protokolündeki taahhüdü süresinde yerine getirmedi.', s_ad));
        end if;
        perform oyun.isen_duyur(z.sendika_id, format('Hükümetle imzalanan uzlaşma protokolünün süresi doldu: taahhüt %s.', case when ok then 'tutuldu' else 'tutulmadı' end), t);
      end;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;

  -- 6) Üyelik: işsizlik süresi ve günlük aidat
  update oyun.isen_uye m set issiz_bas = t where m.issiz_bas is null and not exists (select 1 from oyun.istihdam i where i.user_id = m.user_id and i.durum = 'aktif');
  update oyun.isen_uye m set issiz_bas = null where m.issiz_bas is not null and exists (select 1 from oyun.istihdam i where i.user_id = m.user_id and i.durum = 'aktif');
  for r in select user_id from oyun.isen_uye where issiz_bas < t - make_interval(days => a.issiz_gun) order by user_id limit 200 loop
    begin perform oyun.isen_uye_cikar(r.user_id, format('%s gündür bir işte çalışmıyorsun.', a.issiz_gun), t); exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;
  for r in select m.user_id, m.sendika_id, s.aidat, s.ad, m.aidat_borc from oyun.isen_uye m join oyun.isen s on s.id = m.sendika_id
           where m.aidat_son <= g order by m.aidat_son, m.user_id limit 500 loop
    begin
      if r.aidat > 0 then
        begin
          perform oyun.para_islem(r.user_id, -r.aidat, 'sendika_aidat', format('%s aylık aidat', r.ad), t);
          perform oyun.isen_kasa(r.sendika_id, r.aidat, 'aidat', 'Aylık aidat: ' || oyun.ist_ad(r.user_id), r.user_id, t);
          update oyun.isen_uye set aidat_son = g + a.secim_gun, toplam_aidat = toplam_aidat + r.aidat where user_id = r.user_id;
        exception when others then
          update oyun.isen_uye set aidat_son = g + a.secim_gun, aidat_borc = aidat_borc + r.aidat where user_id = r.user_id;
          if r.aidat_borc + r.aidat >= r.aidat * 2 then
            perform oyun.isen_uye_cikar(r.user_id, 'iki aylık sendika aidatı ödenmedi.', t);
          else
            perform oyun.bildir(r.user_id, format('%s aylık aidatı (%s ₺) cüzdanından alınamadı; borç yazıldı. İki aylık borçta üyelik düşer.', r.ad, oyun.tl(r.aidat)), t);
          end if;
        end;
      else
        update oyun.isen_uye set aidat_son = g + a.secim_gun where user_id = r.user_id;
      end if;
    exception when others then hata := hata + 1; raise warning 'isen_tick: %', sqlerrm; end;
  end loop;
  return jsonb_build_object('islem', n, 'hata', hata);
end $$;

-- Aidat borcunu öde
create or replace function public.isen_borc_ode() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.isen_uye;
begin
  select * into m from oyun.isen_uye where user_id = p.id for update;
  if m.user_id is null or m.aidat_borc <= 0 then raise exception 'Aidat borcun yok.'; end if;
  perform oyun.para_islem(p.id, -m.aidat_borc, 'sendika_aidat', 'Sendika aidat borcu', t);
  perform oyun.isen_kasa(m.sendika_id, m.aidat_borc, 'aidat', 'Aidat borcu: ' || oyun.ist_ad(p.id), p.id, t);
  update oyun.isen_uye set aidat_borc = 0, toplam_aidat = toplam_aidat + m.aidat_borc where user_id = p.id;
  return public.isen_detay(m.sendika_id);
end $$;

-- Zamanlayıcıya kayıt (10 dakikada bir)
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then
    insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
    values ('isci_sendika', 'select oyun.isen_tick()', 10, 6, 129, true)
    on conflict (adim) do nothing;
  end if;
end $z$;

-- Yetkiler: iç işlevler istemciye kapalı; istemcinin çağırdığı RPC'ler açık.
do $g$ declare f record; begin
  for f in select p.oid::regprocedure sig, n.nspname, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname like 'isen\_%') or (n.nspname = 'public' and p.proname like 'isen\_%') loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
    if f.nspname = 'public' then execute format('grant execute on function %s to authenticated', f.sig); end if;
  end loop;
end $g$;
