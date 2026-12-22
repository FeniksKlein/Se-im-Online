-- =====================================================================
-- 22.12.2026 · RANDEVU VE ZİYARET (görüşme sistemi)
-- İstek (Ercan): "Ekipler arası anlık sohbet ve ziyaret. Milletvekili Muğla'da esnaf ziyareti oluşturuyor ama havada
-- kalıyor; planlı olsun: tarih/saat belirlesin, o saatte o ilde şirketi olanlar sohbete katılıp yazabilsin. Vatandaş
-- bakandan randevu isteyebilsin; o saatte ikisine özel sohbet açılsın (15 dakika). Dernek/parti yönetimi CB'den,
-- bakandan, genel başkandan görüşme isteyebilsin; sonunda iki taraf da 'görüştük' diye açıklayabilsin."
--
-- Üç tür:
--   randevu : iki kişi (en az biri makam/kurum sahibi), 15 dk, ikisine özel oda
--   heyet   : kurum heyeti ↔ makam/kurum (ve isterse onun heyeti), 30 dk
--   ziyaret : makam sahibinin planladığı açık ziyaret (esnaf / halk / STK / teşkilat), 30 dk; uygun herkes odaya girer
-- Oda = sohbet kanalı "gr:<id>" (oyun.mesajlar). Küfür/bölücü/link süzgeci, gözaltı ve susturma engeli, mesaj silme,
-- 30 gün saklama, moderatör görünürlüğü sohbetle AYNI altyapıdan gelir. Oda yalnız görüşme saatinde yazmaya açıktır.
-- Yalnız ekler; oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.gorusme_ayar (
  id boolean primary key default true check (id),
  acik boolean not null default true,
  randevu_dk int not null default 15,
  heyet_dk int not null default 30,
  ziyaret_dk int not null default 30,
  en_erken_dk int not null default 15,          -- randevu/heyet en erken kaç dakika sonrası
  ziyaret_en_erken_dk int not null default 60,
  en_gec_gun int not null default 7,
  yanit_saat int not null default 72,           -- yanıtlanmayan talep bu sürede düşer
  hesap_saat int not null default 24,           -- talep için en az hesap yaşı
  acik_talep int not null default 3,            -- kişi başı aynı anda bekleyen talep
  gunluk_talep int not null default 5,
  gelen_sinir int not null default 30,          -- bir muhatabın bekleyen kutusu
  gunluk_gorusme int not null default 12,       -- bir kişinin bir günde kabul edebileceği görüşme
  ayni_muhatap_gun int not null default 3,      -- ret ya da görüşmeden sonra aynı kişiye yeniden talep
  heyet_sinir int not null default 5,           -- baş hariç heyet üyesi
  ziyaret_gun int not null default 1,
  ziyaret_hafta int not null default 3,
  ziyaret_il_ayni_an int not null default 3,
  ziyaret_il_gun int not null default 8,
  ziyaret_kapasite int not null default 200,
  yavas_mod_sn int not null default 15,         -- ziyarette konuk mesaj aralığı
  beyan_saat int not null default 24,           -- "görüştük" açıklaması süresi
  talep_yanit_saat int not null default 48,
  erken_giris_dk int not null default 5,
  hatirlat_dk int not null default 10,
  odul_konuk int not null default 2             -- ziyarette ev sahibine kıdem için söz alan konuk sayısı
);
insert into oyun.gorusme_ayar(id) values (true) on conflict (id) do nothing;

create table if not exists oyun.gorusme (
  id bigserial primary key,
  tur text not null check (tur in ('randevu', 'heyet', 'ziyaret')),
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'karsi', 'kabul', 'red', 'iptal', 'suresi_doldu', 'bitti')),
  sonuc text check (sonuc in ('gerceklesti', 'acan_gelmedi', 'muhatap_gelmedi', 'kimse_gelmedi')),
  acan uuid not null,
  acan_sifat text not null default 'vatandas',
  acan_unvan text not null default 'Vatandaş',
  acan_kurum text,
  muhatap uuid,
  muhatap_sifat text,
  muhatap_unvan text,
  muhatap_kurum text,
  ziyaret_tur text check (ziyaret_tur in ('esnaf', 'halk', 'stk', 'teskilat')),
  il_id smallint,
  parti_id bigint,
  konu text not null,
  aciklama text,
  bas timestamptz not null,
  bit timestamptz not null,
  oneri_bas timestamptz,
  yanit_not text,
  yanit_at timestamptz,
  son_tarih timestamptz,
  olusturma timestamptz not null default now(),
  iptal_eden uuid,
  iptal_neden text,
  iptal_at timestamptz,
  hatirlatildi boolean not null default false,
  acildi boolean not null default false,
  acan_beyan text,
  acan_beyan_at timestamptz,
  muhatap_beyan text,
  muhatap_beyan_at timestamptz,
  katilimci_sayi int not null default 0,
  talep_sayi int not null default 0,
  gizli boolean not null default false,
  gizleyen uuid,
  gizli_neden text
);
create index if not exists gorusme_aktif_ix on oyun.gorusme(bas) where durum in ('bekliyor', 'karsi', 'kabul');
create index if not exists gorusme_acan_ix on oyun.gorusme(acan, olusturma desc);
create index if not exists gorusme_muhatap_ix on oyun.gorusme(muhatap, durum, bas);
create index if not exists gorusme_il_ix on oyun.gorusme(il_id, bas) where tur = 'ziyaret';

create table if not exists oyun.gorusme_katilimci (
  gorusme_id bigint not null references oyun.gorusme(id),
  user_id uuid not null,
  taraf text not null check (taraf in ('acan', 'muhatap', 'konuk')),
  bas boolean not null default false,
  eklenme timestamptz not null default now(),
  girdi timestamptz,
  ilk_mesaj timestamptz,
  son_mesaj timestamptz,
  mesaj int not null default 0,
  hatirlat boolean not null default false,
  primary key (gorusme_id, user_id)
);
create index if not exists gorusme_katilimci_k_ix on oyun.gorusme_katilimci(user_id, gorusme_id);

create table if not exists oyun.gorusme_talep (
  id bigserial primary key,
  gorusme_id bigint not null references oyun.gorusme(id),
  user_id uuid not null,
  metin text not null,
  zaman timestamptz not null default now(),
  destek int not null default 0,
  durum text not null default 'acik' check (durum in ('acik', 'not_alindi', 'takipte', 'cozuldu', 'olumsuz')),
  yanit text,
  yanit_at timestamptz,
  gizli boolean not null default false,
  unique (gorusme_id, user_id)
);
create table if not exists oyun.gorusme_talep_destek (
  talep_id bigint not null references oyun.gorusme_talep(id),
  user_id uuid not null,
  primary key (talep_id, user_id)
);
create table if not exists oyun.gorusme_kapali (
  user_id uuid primary key,
  not_metin text,
  zaman timestamptz not null default now()
);
create table if not exists oyun.gorusme_bildirim_gun (
  user_id uuid not null,
  gun date not null,
  primary key (user_id, gun)
);
alter table oyun.gorusme_ayar enable row level security;
alter table oyun.gorusme enable row level security;
alter table oyun.gorusme_katilimci enable row level security;
alter table oyun.gorusme_talep enable row level security;
alter table oyun.gorusme_talep_destek enable row level security;
alter table oyun.gorusme_kapali enable row level security;
alter table oyun.gorusme_bildirim_gun enable row level security;

insert into oyun.kidem_kaynak(kod, ad, puan, gunluk_tavan, sira) values
  ('gorusme', 'Randevu ya da heyet görüşmesi yapmak', 0.5, 0.5, 210),
  ('ziyaret_duzenle', 'Planlı ziyaret düzenlemek (konuklar söz aldıysa)', 1, 1, 211),
  ('ziyaret_katil', 'Planlı ziyarete katılıp söz almak', 0.5, 0.5, 212)
on conflict (kod) do update set ad = excluded.ad, puan = excluded.puan, gunluk_tavan = excluded.gunluk_tavan, sira = excluded.sira;

-- ===================================================================== yardımcılar
create or replace function oyun.gr_ayar() returns oyun.gorusme_ayar
language sql stable set search_path = '' as $$ select a from oyun.gorusme_ayar a where a.id $$;

-- Bir oyuncunun görüşmede kullanabileceği sıfatlar.
--   muhatap : bu sıfatla randevu talebi alabilir
--   heyet   : kurumu adına heyet görüşmesi açabilir
--   ziyaret : açık ziyaret planlayabilir
create or replace function oyun.gr_sifatlar(u uuid)
returns table(sifat text, unvan text, kurum text, sinif text, il_id smallint, parti_id bigint, muhatap boolean, heyet boolean, ziyaret boolean, sira int)
language sql stable set search_path = '' as $$
  select 'cb'::text, 'Cumhurbaşkanı'::text, 'Cumhurbaşkanlığı'::text, 'makam'::text, null::smallint, null::bigint, true, true, true, 1
    from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'cb'
  union all
  select 'cby', 'Cumhurbaşkanı Yardımcısı', 'Cumhurbaşkanlığı', 'makam', null, null, true, true, true, 2
    from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'cb_yardimcisi'
  union all
  select 'tbmm', 'TBMM Başkanı', 'Türkiye Büyük Millet Meclisi', 'makam', null, null, true, true, true, 3
    from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur = 'tbmm'
  union all
  select 'bakan:' || m.bakanlik, replace(b.ad, 'Bakanlığı', 'Bakanı'), b.ad, 'makam', null, null, true, true, true, 4
    from oyun.makamlar m join oyun.bakanliklar b on b.kod = m.bakanlik where m.user_id = u and m.bit is null and m.tur = 'bakan'
  union all
  select 'vali:' || a.il_id, i.ad || ' Valisi', i.ad || ' Valiliği', 'makam', a.il_id, null, true, true, true, 5
    from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
   where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
  union all
  select 'bel:' || m.il_id, i.ad || ' Belediye Başkanı', i.ad || ' Belediyesi', 'makam', m.il_id, null, true, true, true, 6
    from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.user_id = u and m.bit is null and m.tur = 'bel'
  union all
  select 'mv:' || m.il_id, i.ad || ' Milletvekili', 'Türkiye Büyük Millet Meclisi', 'makam', m.il_id, m.parti_id, true, false, true, 7
    from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.user_id = u and m.bit is null and m.tur = 'mv'
  union all
  select 'gb:' || pa.id, pa.kisa || ' Genel Başkanı', pa.ad, 'parti', null, pa.id, true, true, true, 8
    from oyun.partiler pa where pa.gb = u and not pa.kapali
  union all
  select 'gby:' || pa.id, pa.kisa || ' Genel Başkan Yardımcısı' || coalesce(' (' || nullif(btrim(g.gorev), '') || ')', ''), pa.ad, 'parti', null, pa.id, true,
         coalesce(g.gorev ilike 'Dış İlişki%', false), true, 9
    from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id where g.user_id = u and not pa.kapali and pa.gb is distinct from u
  union all
  select 'dernek:' || d.id, d.ad || ' Başkanı', d.ad, 'kurum', d.merkez_il, null, true, true, false, 10
    from oyun.dernekler d where d.baskan = u and not d.kapali
  union all
  select 'dernek:' || d.id, d.ad || ' Yönetim Kurulu Üyesi', d.ad, 'kurum', d.merkez_il, null, false, true, false, 11
    from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id
   where du.user_id = u and du.rol = 'yonetim' and not d.kapali and d.baskan is distinct from u
  union all
  select 'isen:' || s.id, s.ad || ' Genel Başkanı', s.ad, 'kurum', null, null, true, true, false, 12
    from oyun.isen s where s.baskan = u and not s.kapali
  union all
  select 'sendika:' || s.id, s.ad || ' Başkanı', s.ad, 'kurum', null, null, true, true, false, 13
    from oyun.sendika s where s.baskan = u and not s.kapali
  union all
  select 'oda:' || o.il_id, i.ad || ' Ticaret Odası Başkanı', i.ad || ' Ticaret Odası', 'kurum', o.il_id, null, true, true, false, 14
    from oyun.oda o join oyun.iller i on i.id = o.il_id where o.baskan = u
  union all
  select 'baro:' || b.id, b.ad || ' Başkanı', b.ad, 'kurum', null, null, true, true, false, 15
    from oyun.baro b where b.baskan = u
$$;

create or replace function oyun.gr_sifat(u uuid, p_sifat text)
returns table(sifat text, unvan text, kurum text, sinif text, il_id smallint, parti_id bigint, muhatap boolean, heyet boolean, ziyaret boolean, sira int)
language sql stable set search_path = '' as $$
  select * from oyun.gr_sifatlar(u) s where s.sifat = p_sifat order by s.sira limit 1
$$;

-- Bir sıfatın heyete alabileceği ekip (kendisi dahil).
create or replace function oyun.gr_ekip(u uuid, p_sifat text)
returns setof uuid language plpgsql stable set search_path = '' as $$
declare v_tur text := split_part(coalesce(p_sifat, ''), ':', 1); v_ref text := split_part(coalesce(p_sifat, ''), ':', 2); n bigint;
begin
  if v_ref ~ '^[0-9]{1,12}$' then n := v_ref::bigint; end if;
  return query select u;
  if v_tur in ('gb', 'gby') and n is not null then
    return query select pa.gb from oyun.partiler pa where pa.id = n and pa.gb is not null
      union select g.user_id from oyun.parti_gby g where g.parti_id = n
      union select s.user_id from oyun.parti_sozcu s where s.parti_id = n;
  elsif v_tur = 'dernek' and n is not null then
    return query select du.user_id from oyun.dernek_uyeler du where du.dernek_id = n and du.rol in ('baskan', 'yonetim');
  elsif v_tur in ('cb', 'cby') then
    return query select m.user_id from oyun.makamlar m where m.bit is null and m.tur in ('cb', 'cb_yardimcisi', 'bakan');
  elsif v_tur = 'tbmm' then
    return query select m.user_id from oyun.makamlar m where m.bit is null and m.tur in ('tbmm', 'bskv');
  elsif v_tur = 'bakan' then
    return query select y.user_id from oyun.makam_yardimci y where y.bitis is null and y.tur = 'bakan' and y.bakanlik = v_ref;
  elsif v_tur in ('bel', 'vali') and n is not null then
    return query select y.user_id from oyun.makam_yardimci y where y.bitis is null and y.tur = v_tur and y.il_id = n;
  end if;
end $$;

create or replace function oyun.gr_kisi(u uuid) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'unvan', oyun.unvan(p.id), 'parti', oyun.parti_json(p.parti_id))
    from oyun.profiller p where p.id = u
$$;

create or replace function oyun.gr_tr(t timestamptz) returns text
language sql stable set search_path = '' as $$
  select to_char(t at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24.MI')
$$;

create or replace function oyun.gr_ziyaret_ad(p_tur text) returns text
language sql immutable set search_path = '' as $$
  select case p_tur when 'esnaf' then 'Esnaf Ziyareti' when 'halk' then 'Halk Buluşması' when 'stk' then 'STK Ziyareti' when 'teskilat' then 'Teşkilat Ziyareti' else 'Ziyaret' end
$$;

create or replace function oyun.gr_baslik(gid bigint) returns text
language sql stable set search_path = '' as $$
  select case g.tur
    when 'ziyaret' then oyun.gr_ziyaret_ad(g.ziyaret_tur) || ' · ' || coalesce((select i.ad from oyun.iller i where i.id = g.il_id), '')
    when 'heyet' then 'Heyet Görüşmesi · ' || coalesce(g.acan_kurum, oyun.gorunen_ad(g.acan)) || ' ↔ ' || coalesce(g.muhatap_unvan, oyun.gorunen_ad(g.muhatap))
    else 'Görüşme · ' || oyun.gorunen_ad(g.acan) || ' ↔ ' || oyun.gorunen_ad(g.muhatap) end
  from oyun.gorusme g where g.id = gid
$$;

-- "O ilin esnafı": o ilde odaya kayıtlı şirketi, şubesi, işletmesi ya da dükkânı olan (kurucu, yönetici, ortak).
create or replace function oyun.gr_esnaf_mi(u uuid, p_il smallint) returns boolean
language sql stable set search_path = '' as $$
  select exists (
      select 1 from oyun.sirketler s
       where s.aktif and (s.kurucu = u or s.yonetici = u or exists (select 1 from oyun.sirket_ortaklari so where so.sirket_id = s.id and so.user_id = u and so.pay > 0))
         and (exists (select 1 from oyun.oda_uye o where o.sirket_id = s.id and o.il_id = p_il and o.aktif)
           or exists (select 1 from oyun.eko_isletmeler e where e.sirket_id = s.id and e.il_id = p_il)
           or exists (select 1 from oyun.sirket_il_subeleri b where b.sirket_id = s.id and b.il_id = p_il)))
    or exists (select 1 from oyun.meslek_dukkan d where d.sahibi = u and d.il_id = p_il and d.aktif)
    or exists (select 1 from oyun.sn_isletme n where n.kurucu = u and n.il_id = p_il and n.aktif)
$$;

-- Bir ilin esnafı (ziyaret başlarken bildirim için küme hâlinde)
create or replace function oyun.gr_esnaf_listesi(p_il smallint) returns setof uuid
language sql stable set search_path = '' as $$
  with sir as (
    select o.sirket_id from oyun.oda_uye o where o.il_id = p_il and o.aktif
    union select e.sirket_id from oyun.eko_isletmeler e where e.il_id = p_il
    union select b.sirket_id from oyun.sirket_il_subeleri b where b.il_id = p_il)
  select s.kurucu from oyun.sirketler s join sir on sir.sirket_id = s.id where s.aktif and s.kurucu is not null
  union select s.yonetici from oyun.sirketler s join sir on sir.sirket_id = s.id where s.aktif and s.yonetici is not null
  union select so.user_id from oyun.sirket_ortaklari so join sir on sir.sirket_id = so.sirket_id join oyun.sirketler s on s.id = so.sirket_id where s.aktif and so.pay > 0
  union select d.sahibi from oyun.meslek_dukkan d where d.il_id = p_il and d.aktif
  union select n.kurucu from oyun.sn_isletme n where n.il_id = p_il and n.aktif
$$;

-- Ziyarete katılabilir mi? null = evet; değilse sebep.
create or replace function oyun.gr_ziyaret_uygun(g oyun.gorusme, p oyun.profiller) returns text
language plpgsql stable set search_path = '' as $$
declare il_ad text;
begin
  if g.acan = p.id then return null; end if;
  select i.ad into il_ad from oyun.iller i where i.id = g.il_id;
  if g.ziyaret_tur = 'esnaf' then
    if oyun.gr_esnaf_mi(p.id, g.il_id) then return null; end if;
    return format('Bu ziyaret %s esnafı içindir: bu ilde şirketi, şubesi ya da dükkânı olanlar katılabilir.', il_ad);
  elsif g.ziyaret_tur = 'halk' then
    if p.il_id = g.il_id then return null; end if;
    return format('Bu buluşmaya yalnız %s ilinde yaşayanlar katılabilir.', il_ad);
  elsif g.ziyaret_tur = 'stk' then
    if exists (select 1 from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id
                where du.user_id = p.id and not d.kapali
                  and (d.merkez_il = g.il_id or exists (select 1 from oyun.dernek_sube s where s.dernek_id = d.id and s.il_id = g.il_id)))
       or (p.il_id = g.il_id and exists (select 1 from oyun.isen_uye x where x.user_id = p.id)) then return null; end if;
    return format('Bu ziyaret %s ilindeki sivil toplum içindir: merkezi ya da şubesi bu ilde olan bir derneğin üyeleri ve bu ilde yaşayan sendika üyeleri katılabilir.', il_ad);
  elsif g.ziyaret_tur = 'teskilat' then
    if p.parti_id is not distinct from g.parti_id and p.il_id = g.il_id then return null; end if;
    return format('Bu ziyaret partinin %s teşkilatı içindir: o ilde yaşayan parti üyeleri katılabilir.', il_ad);
  end if;
  return 'Bu ziyarete katılamazsın.';
end $$;

-- Sıfat hâlâ geçerli mi? (vatandaş her zaman geçerli)
create or replace function oyun.gr_sifat_gecerli(u uuid, p_sifat text) returns boolean
language sql stable set search_path = '' as $$
  select u is not null and (coalesce(p_sifat, 'vatandas') = 'vatandas' or exists (select 1 from oyun.gr_sifatlar(u) s where s.sifat = p_sifat))
$$;

-- İki zaman aralığında kişinin başka kabul edilmiş görüşmesi var mı?
create or replace function oyun.gr_cakisma(u uuid, p_bas timestamptz, p_bit timestamptz, p_haric bigint) returns boolean
language sql stable set search_path = '' as $$
  select exists (select 1 from oyun.gorusme_katilimci k join oyun.gorusme g on g.id = k.gorusme_id
                  where k.user_id = u and k.taraf <> 'konuk' and g.durum = 'kabul' and g.id is distinct from p_haric
                    and g.bas < p_bit and g.bit > p_bas)
$$;

create or replace function oyun.gr_oda_okur(gid bigint, u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.gorusme_katilimci k join oyun.gorusme g on g.id = k.gorusme_id
                  where k.gorusme_id = gid and k.user_id = u and g.durum in ('kabul', 'bitti')
                    and (k.taraf <> 'konuk' or k.girdi is not null)
                    and oyun.simdi() >= g.bas - make_interval(mins => (select a.erken_giris_dk from oyun.gorusme_ayar a where a.id)))
$$;
create or replace function oyun.gr_oda_yazar(gid bigint, u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.gorusme_katilimci k join oyun.gorusme g on g.id = k.gorusme_id
                  where k.gorusme_id = gid and k.user_id = u and g.durum = 'kabul'
                    and (k.taraf <> 'konuk' or k.girdi is not null)
                    and oyun.simdi() >= g.bas and oyun.simdi() < g.bit)
$$;

-- Oda mesajı: yalnız görüşme saatinde, yalnız katılımcı; ziyarette konuklara yavaş mod. Katılım sayacı burada tutulur.
create or replace function oyun.gr_mesaj_trg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); g oyun.gorusme; k oyun.gorusme_katilimci; t timestamptz := oyun.simdi(); a oyun.gorusme_ayar; gid bigint;
begin
  if new.gorevli or u is null or new.user_id is distinct from u then return new; end if;
  if new.kanal !~ '^gr:[0-9]{1,18}$' then raise exception 'Görüşme odası bulunamadı.'; end if;
  gid := substr(new.kanal, 4)::bigint;
  select * into g from oyun.gorusme where id = gid;
  if g.id is null or g.durum <> 'kabul' or t < g.bas or t >= g.bit then
    raise exception 'Görüşme odası şu an yazmaya kapalı. Oda yalnız görüşme saatinde açıktır.' using errcode = 'P0001';
  end if;
  select * into k from oyun.gorusme_katilimci where gorusme_id = gid and user_id = u;
  if k.user_id is null or (k.taraf = 'konuk' and k.girdi is null) then
    raise exception 'Bu görüşmenin katılımcısı değilsin.' using errcode = 'P0001';
  end if;
  a := oyun.gr_ayar();
  if g.tur = 'ziyaret' and k.taraf = 'konuk' and coalesce(current_setting('oyun.gr_sistem', true), '') <> '1'
     and k.son_mesaj is not null and k.son_mesaj > t - make_interval(secs => a.yavas_mod_sn) then
    raise exception 'Ziyarette herkes söz alabilsin diye % saniyede bir yazabilirsin.', a.yavas_mod_sn using errcode = 'P0001';
  end if;
  update oyun.gorusme_katilimci set mesaj = mesaj + 1, ilk_mesaj = coalesce(ilk_mesaj, t), son_mesaj = t, girdi = coalesce(girdi, t)
   where gorusme_id = gid and user_id = u;
  return new;
end $$;
drop trigger if exists gr_mesaj on oyun.mesajlar;
create trigger gr_mesaj before insert on oyun.mesajlar for each row when (new.kanal like 'gr:%') execute function oyun.gr_mesaj_trg();

-- Metin: sohbet süzgeci + link yasağı; tek satır.
create or replace function oyun.gr_metin(p_metin text, p_en int, p_ad text, p_asgari int default 0) returns text
language plpgsql set search_path = '' as $$
declare m text := btrim(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'));
begin
  if m = '' then
    if p_asgari > 0 then raise exception '% boş olamaz.', p_ad; end if;
    return null;
  end if;
  if char_length(m) < p_asgari then raise exception '% en az % karakter olmalı.', p_ad, p_asgari; end if;
  if char_length(m) > p_en then raise exception '% en çok % karakter olabilir.', p_ad, p_en; end if;
  m := oyun.metin_temizle(m, p_en);
  if oyun.baglanti_var(m) then raise exception 'Bağlantı (link) paylaşmak yasaktır; bağlantıyı kaldırıp yeniden dene.'; end if;
  return m;
end $$;

-- Saat: dakikaya yuvarla, 5'in katına indir.
create or replace function oyun.gr_saat(p timestamptz) returns timestamptz
language sql immutable set search_path = '' as $$
  select date_trunc('hour', p) + make_interval(mins => (extract(minute from p)::int / 5) * 5)
$$;

-- Ortak engeller (talep eden / ziyaret planlayan)
create or replace function oyun.gr_engel(p oyun.profiller, t timestamptz) returns void
language plpgsql stable set search_path = '' as $$
declare a oyun.gorusme_ayar := oyun.gr_ayar();
begin
  if not a.acik and not coalesce(p.yonetici, false) then raise exception 'Randevu ve Ziyaret sistemi şu an kapalı.'; end if;
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken randevu ya da ziyaret işlemi yapamazsın.'; end if;
  if p.susturma_bitis is not null and p.susturma_bitis > t then
    raise exception 'Hesabın % tarihine kadar susturulmuş; bu sürede görüşme ayarlayamazsın.', oyun.gr_tr(p.susturma_bitis); end if;
  if p.adliye_susturma_bitis is not null and p.adliye_susturma_bitis > t then
    raise exception 'Mahkeme kararıyla % tarihine kadar susturuldun; bu sürede görüşme ayarlayamazsın.', oyun.gr_tr(p.adliye_susturma_bitis); end if;
  if p.olusturma > t - make_interval(hours => a.hesap_saat) and not coalesce(p.yonetici, false) then
    raise exception 'Randevu ve ziyaret için hesabın en az % saatlik olmalı. Açılış: %.', a.hesap_saat, oyun.gr_tr(p.olusturma + make_interval(hours => a.hesap_saat)); end if;
end $$;

-- ===================================================================== JSON
create or replace function oyun.gr_ozet(g oyun.gorusme, u uuid, t timestamptz) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', g.id, 'tur', g.tur, 'durum', g.durum, 'sonuc', g.sonuc, 'baslik', oyun.gr_baslik(g.id),
    'konu', case when g.gizli then 'Bu içerik oyun yönetimince kaldırıldı.' else g.konu end,
    'bas', g.bas, 'bit', g.bit, 'oneri_bas', g.oneri_bas, 'son_tarih', g.son_tarih, 'olusturma', g.olusturma,
    'canli', g.durum = 'kabul' and t >= g.bas and t < g.bit,
    'acan', oyun.gr_kisi(g.acan), 'acan_unvan', g.acan_unvan, 'acan_kurum', g.acan_kurum, 'acan_sifat', g.acan_sifat,
    'muhatap', case when g.muhatap is not null then oyun.gr_kisi(g.muhatap) end, 'muhatap_unvan', g.muhatap_unvan, 'muhatap_kurum', g.muhatap_kurum, 'muhatap_sifat', g.muhatap_sifat,
    'ziyaret_tur', g.ziyaret_tur, 'ziyaret_ad', case when g.tur = 'ziyaret' then oyun.gr_ziyaret_ad(g.ziyaret_tur) end,
    'il_id', g.il_id, 'il', (select i.ad from oyun.iller i where i.id = g.il_id),
    'benim_taraf', (select k.taraf from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = u),
    'bas_miyim', coalesce((select k.bas from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = u), false),
    'hatirlatiyorum', coalesce((select k.hatirlat from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = u), false),
    'katilimci', case when g.tur = 'ziyaret' then
        case when g.durum = 'bitti' then g.katilimci_sayi else (select count(*) from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.taraf = 'konuk' and (k.girdi is not null or k.hatirlat)) end end,
    'talep', case when g.tur = 'ziyaret' then (select count(*) from oyun.gorusme_talep x where x.gorusme_id = g.id and not x.gizli) end,
    'beyan', jsonb_build_object('acan', g.acan_beyan_at is not null, 'muhatap', g.muhatap_beyan_at is not null))
$$;

-- ===================================================================== RANDEVU / HEYET
create or replace function public.gorusme_muhatap(p_kad text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); v_not text;
begin
  h := oyun.profil_bul(p_kad);
  if h.yasakli then raise exception 'Oyuncu bulunamadı.'; end if;
  select k.not_metin into v_not from oyun.gorusme_kapali k where k.user_id = h.id;
  return jsonb_build_object('simdi', t, 'kisi', oyun.gr_kisi(h.id), 'ben', h.id = p.id,
    'sifatlar', coalesce((select jsonb_agg(jsonb_build_object('sifat', s.sifat, 'unvan', s.unvan, 'kurum', s.kurum, 'sinif', s.sinif) order by s.sira)
                            from oyun.gr_sifatlar(h.id) s where s.muhatap), '[]'::jsonb),
    'benim', coalesce((select jsonb_agg(jsonb_build_object('sifat', s.sifat, 'unvan', s.unvan, 'kurum', s.kurum, 'sinif', s.sinif, 'heyet', s.heyet) order by s.sira)
                         from oyun.gr_sifatlar(p.id) s), '[]'::jsonb),
    'kapali', exists (select 1 from oyun.gorusme_kapali k where k.user_id = h.id) or exists (select 1 from oyun.ozel_mesaj_kapali k where k.user_id = h.id),
    'kapali_not', v_not,
    'engel', oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id),
    'karne', jsonb_build_object(
      'yapilan', (select count(*) from oyun.gorusme g where (g.muhatap = h.id or g.acan = h.id) and g.tur <> 'ziyaret' and g.sonuc = 'gerceklesti' and g.bas > t - interval '30 days'),
      'gelmedi', (select count(*) from oyun.gorusme g where g.tur <> 'ziyaret' and g.bas > t - interval '30 days'
                    and ((g.muhatap = h.id and g.sonuc in ('muhatap_gelmedi', 'kimse_gelmedi')) or (g.acan = h.id and g.sonuc in ('acan_gelmedi', 'kimse_gelmedi'))))),
    'ayar', jsonb_build_object('randevu_dk', a.randevu_dk, 'heyet_dk', a.heyet_dk, 'en_erken_dk', a.en_erken_dk, 'en_gec_gun', a.en_gec_gun, 'heyet_sinir', a.heyet_sinir));
end $$;

create or replace function public.gorusme_ekip(p_sifat text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.gr_sifat_gecerli(p.id, p_sifat) or coalesce(p_sifat, 'vatandas') = 'vatandas' then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(oyun.gr_kisi(x.u) order by oyun.gorunen_ad(x.u))
                     from (select distinct e as u from oyun.gr_ekip(p.id, p_sifat) e) x
                     join oyun.profiller pr on pr.id = x.u and not pr.yasakli
                    where x.u <> p.id), '[]'::jsonb);
end $$;

-- Muhatap seçici: devlet / ilim / parti / kurum
create or replace function public.gorusme_muhataplar(p_grup text, p_ara text default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); ara text := nullif(btrim(coalesce(p_ara, '')), ''); n bigint;
begin
  if p_grup = 'devlet' then
    return coalesce((select jsonb_agg(oyun.gr_kisi(x.u) || jsonb_build_object('sifat', x.sifat, 'makam', x.unvan) order by x.sira, x.unvan) from (
        select m.user_id u, 'cb'::text sifat, 'Cumhurbaşkanı'::text unvan, 1 sira from oyun.makamlar m where m.bit is null and m.tur = 'cb'
        union all select m.user_id, 'cby', 'Cumhurbaşkanı Yardımcısı', 2 from oyun.makamlar m where m.bit is null and m.tur = 'cb_yardimcisi'
        union all select m.user_id, 'tbmm', 'TBMM Başkanı', 3 from oyun.makamlar m where m.bit is null and m.tur = 'tbmm'
        union all select m.user_id, 'bakan:' || m.bakanlik, replace(b.ad, 'Bakanlığı', 'Bakanı'), 4
                    from oyun.makamlar m join oyun.bakanliklar b on b.kod = m.bakanlik where m.bit is null and m.tur = 'bakan') x
      where x.u is not null and x.u <> p.id), '[]'::jsonb);
  elsif p_grup = 'ilim' then
    return coalesce((select jsonb_agg(oyun.gr_kisi(x.u) || jsonb_build_object('sifat', x.sifat, 'makam', x.unvan) order by x.sira, oyun.gorunen_ad(x.u)) from (
        select a.hedef u, 'vali:' || a.il_id sifat, i.ad || ' Valisi' unvan, 1 sira
          from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
         where a.il_id = p.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
        union all select m.user_id, 'bel:' || m.il_id, i.ad || ' Belediye Başkanı', 2 from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.bit is null and m.tur = 'bel' and m.il_id = p.il_id
        union all select m.user_id, 'mv:' || m.il_id, i.ad || ' Milletvekili', 3 from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.bit is null and m.tur = 'mv' and m.il_id = p.il_id
        union all select o.baskan, 'oda:' || o.il_id, i.ad || ' Ticaret Odası Başkanı', 4 from oyun.oda o join oyun.iller i on i.id = o.il_id where o.il_id = p.il_id and o.baskan is not null) x
      where x.u is not null and x.u <> p.id), '[]'::jsonb);
  elsif p_grup = 'parti' then
    if ara ~ '^[0-9]{1,12}$' then
      n := ara::bigint;
      return coalesce((select jsonb_agg(oyun.gr_kisi(x.u) || jsonb_build_object('sifat', x.sifat, 'makam', x.unvan) order by x.sira, oyun.gorunen_ad(x.u)) from (
          select pa.gb u, 'gb:' || pa.id sifat, pa.kisa || ' Genel Başkanı' unvan, 1 sira from oyun.partiler pa where pa.id = n and not pa.kapali and pa.gb is not null
          union all select g.user_id, 'gby:' || pa.id, pa.kisa || ' Genel Başkan Yardımcısı' || coalesce(' (' || nullif(btrim(g.gorev), '') || ')', ''), 2
                      from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id where pa.id = n and not pa.kapali and pa.gb is distinct from g.user_id) x
        where x.u <> p.id), '[]'::jsonb);
    end if;
    return coalesce((select jsonb_agg(jsonb_build_object('parti', oyun.parti_json(pa.id), 'gb', case when pa.gb is not null then oyun.gorunen_ad(pa.gb) end,
                                'uye', (select count(*) from oyun.profiller pr where pr.parti_id = pa.id and not pr.yasakli)) order by pa.ad)
                       from oyun.partiler pa where not pa.kapali), '[]'::jsonb);
  elsif p_grup = 'kurum' then
    return coalesce((select jsonb_agg(oyun.gr_kisi(x.u) || jsonb_build_object('sifat', x.sifat, 'makam', x.unvan) order by x.sira, x.unvan) from (
        select * from (
          select b.baskan u, 'baro:' || b.id sifat, b.ad || ' Başkanı' unvan, 1 sira from oyun.baro b where b.baskan is not null
          union all select s.baskan, 'isen:' || s.id, s.ad || ' Genel Başkanı', 2 from oyun.isen s where s.baskan is not null and not s.kapali
          union all select s.baskan, 'sendika:' || s.id, s.ad || ' Başkanı', 3 from oyun.sendika s where s.baskan is not null and not s.kapali
          union all select d.baskan, 'dernek:' || d.id, d.ad || ' Başkanı', 4 from oyun.dernekler d where d.baskan is not null and not d.kapali) y
        where y.u <> p.id and (ara is null or y.unvan ilike '%' || replace(replace(ara, '%', ''), '_', '') || '%')
        order by y.sira, y.unvan limit 40) x), '[]'::jsonb);
  end if;
  return '[]'::jsonb;
end $$;

create or replace function public.gorusme_iste(p_kad text, p_muhatap_sifat text, p_sifat text, p_konu text, p_not text, p_bas timestamptz, p_heyet text[] default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); h oyun.profiller;
        ks_var boolean := false; ks_unvan text; ks_kurum text; ks_heyet boolean := false; ms_var boolean := false; ms_unvan text; ms_kurum text; v_sifat text := coalesce(nullif(btrim(p_sifat), ''), 'vatandas'); v_msifat text := nullif(btrim(coalesce(p_muhatap_sifat, '')), '');
        v_tur text := case when p_heyet is not null then 'heyet' else 'randevu' end; v_bas timestamptz; v_bit timestamptz; v_konu text; v_not text;
        v_id bigint; x text; hu oyun.profiller; uyeler uuid[] := '{}'; son timestamptz; v_gun date; v_knot text;
begin
  perform oyun.gr_engel(p, t);
  h := oyun.profil_bul(p_kad);
  if h.yasakli then raise exception 'Oyuncu bulunamadı.'; end if;
  if h.id = p.id then raise exception 'Kendinle görüşme ayarlayamazsın.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla görüşme ayarlanamaz (engelleme var).'; end if;
  if exists (select 1 from oyun.ozel_mesaj_kapali k where k.user_id = h.id) then raise exception 'Bu oyuncu randevu kabul etmiyor.'; end if;
  select k.not_metin into v_knot from oyun.gorusme_kapali k where k.user_id = h.id;
  if found then raise exception 'Bu oyuncu şu an randevu kabul etmiyor.%', coalesce(' Notu: ' || v_knot, ''); end if;

  if v_sifat <> 'vatandas' then
    select true, s.unvan, s.kurum, s.heyet into ks_var, ks_unvan, ks_kurum, ks_heyet from oyun.gr_sifat(p.id, v_sifat) s;
    if not coalesce(ks_var, false) then raise exception 'Seçtiğin sıfat artık sende değil. Ekranı yenileyip yeniden dene.'; end if;
  end if;
  if v_msifat is not null and v_msifat <> 'vatandas' then
    select true, s.unvan, s.kurum into ms_var, ms_unvan, ms_kurum from oyun.gr_sifatlar(h.id) s where s.sifat = v_msifat and s.muhatap order by s.sira limit 1;
    if not coalesce(ms_var, false) then raise exception 'Bu oyuncu artık o makamda değil. Ekranı yenileyip yeniden dene.'; end if;
  else
    v_msifat := null;
  end if;
  if v_msifat is null and v_sifat = 'vatandas' then
    raise exception 'Randevu, taraflardan en az biri makam ya da kurum sahibi olduğunda ayarlanır. Bu oyuncuya özel mesaj yazabilirsin.';
  end if;
  if v_tur = 'heyet' then
    if not coalesce(ks_var, false) or not coalesce(ks_heyet, false) then
      raise exception 'Heyet görüşmesini kurum adına; genel başkan, dış ilişkilerden sorumlu genel başkan yardımcısı, dernek yönetimi ve kurum başkanları açabilir.'; end if;
    if cardinality(p_heyet) > a.heyet_sinir then raise exception 'Heyete en çok % kişi ekleyebilirsin.', a.heyet_sinir; end if;
    foreach x in array p_heyet loop
      hu := oyun.profil_bul(x);
      if hu.id = p.id or hu.id = h.id or hu.id = any(uyeler) then continue; end if;
      if hu.yasakli or not exists (select 1 from oyun.gr_ekip(p.id, v_sifat) e where e = hu.id) then
        raise exception '% bu kurumun yönetiminde değil; heyete eklenemez.', oyun.gorunen_ad(hu.id); end if;
      uyeler := uyeler || hu.id;
    end loop;
  end if;

  if p_bas is null then raise exception 'Görüşme gününü ve saatini seç.'; end if;
  v_bas := oyun.gr_saat(p_bas);
  if v_bas < t + make_interval(mins => a.en_erken_dk) then raise exception 'Görüşme en erken % dakika sonrasına ayarlanabilir.', a.en_erken_dk; end if;
  if v_bas > t + make_interval(days => a.en_gec_gun) then raise exception 'Görüşme en geç % gün sonrasına ayarlanabilir.', a.en_gec_gun; end if;
  v_bit := v_bas + make_interval(mins => case when v_tur = 'heyet' then a.heyet_dk else a.randevu_dk end);
  v_konu := oyun.gr_metin(p_konu, 120, 'Konu', 5);
  v_not := oyun.gr_metin(p_not, 500, 'Not');

  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('gorusme'), pg_catalog.hashtext(p.id::text));
  if (select count(*) from oyun.gorusme g where g.acan = p.id and g.durum in ('bekliyor', 'karsi')) >= a.acik_talep then
    raise exception 'Aynı anda en çok % yanıt bekleyen talebin olabilir. Birini geri çek ya da yanıtını bekle.', a.acik_talep; end if;
  v_gun := (t at time zone 'Europe/Istanbul')::date;
  if (select count(*) from oyun.gorusme g where g.acan = p.id and g.tur <> 'ziyaret' and (g.olusturma at time zone 'Europe/Istanbul')::date = v_gun) >= a.gunluk_talep then
    raise exception 'Bir günde en çok % görüşme talebi gönderebilirsin.', a.gunluk_talep; end if;
  if exists (select 1 from oyun.gorusme g where g.tur <> 'ziyaret' and g.durum in ('bekliyor', 'karsi', 'kabul')
               and ((g.acan = p.id and g.muhatap = h.id) or (g.acan = h.id and g.muhatap = p.id))) then
    raise exception 'Bu oyuncuyla zaten bekleyen ya da planlanmış bir görüşmen var.'; end if;
  select max(coalesce(g.yanit_at, g.bit)) into son from oyun.gorusme g
   where g.acan = p.id and g.muhatap = h.id and g.tur <> 'ziyaret' and (g.durum = 'red' or g.sonuc = 'gerceklesti');
  if son is not null and son > t - make_interval(days => a.ayni_muhatap_gun) and not coalesce(p.yonetici, false) then
    raise exception 'Bu oyuncudan % tarihinden sonra yeniden görüşme isteyebilirsin.', oyun.gr_tr(son + make_interval(days => a.ayni_muhatap_gun)); end if;
  if (select count(*) from oyun.gorusme g where g.muhatap = h.id and g.durum = 'bekliyor') >= a.gelen_sinir then
    raise exception 'Bu oyuncunun randevu defteri dolu (yanıt bekleyen % talep var). Daha sonra yeniden dene.', a.gelen_sinir; end if;
  if oyun.gr_cakisma(p.id, v_bas, v_bit, null) then raise exception 'O saatte başka bir görüşmen var. Başka bir saat seç.'; end if;

  insert into oyun.gorusme(tur, durum, acan, acan_sifat, acan_unvan, acan_kurum, muhatap, muhatap_sifat, muhatap_unvan, muhatap_kurum,
                           konu, aciklama, bas, bit, son_tarih, olusturma, parti_id)
  values (v_tur, 'bekliyor', p.id, v_sifat, coalesce(ks_unvan, 'Vatandaş'), case when v_tur = 'heyet' then ks_kurum end,
          h.id, coalesce(v_msifat, 'vatandas'), coalesce(ms_unvan, 'Vatandaş'), ms_kurum,
          v_konu, v_not, v_bas, v_bit, least(v_bas - interval '5 minutes', t + make_interval(hours => a.yanit_saat)), t, p.parti_id)
  returning id into v_id;
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) values (v_id, p.id, 'acan', true, t), (v_id, h.id, 'muhatap', true, t);
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) select v_id, e, 'acan', false, t from unnest(uyeler) e;

  perform oyun.bildir(h.id, format('%s: %s (%s) seninle %s tarihinde görüşmek istiyor. Konu: %s. Randevu ve Ziyaret ekranından kabul et, başka saat öner ya da reddet.',
    case when v_tur = 'heyet' then 'Heyet görüşmesi talebi' when v_msifat is null then 'Görüşme daveti' else 'Randevu talebi' end,
    oyun.gorunen_ad(p.id), case when v_tur = 'heyet' then ks_kurum || ' adına' else coalesce(ks_unvan, 'Vatandaş') end, oyun.gr_tr(v_bas), v_konu), t);
  insert into oyun.bildirimler(user_id, zaman, metin)
  select e, t, format('%s seni %s heyetine ekledi: %s ile %s tarihinde görüşme istendi. Kabul edilirse Randevu ve Ziyaret ekranında görünecek.',
    oyun.gorunen_ad(p.id), ks_kurum, coalesce(ms_unvan || ' ', '') || oyun.gorunen_ad(h.id), oyun.gr_tr(v_bas)) from unnest(uyeler) e;
  return jsonb_build_object('tamam', true, 'id', v_id);
end $$;

create or replace function public.gorusme_yanit(p_id bigint, p_karar text, p_not text default null, p_bas timestamptz default null, p_heyet text[] default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); g oyun.gorusme;
        v_not text; v_bas timestamptz; dk int; x text; hu oyun.profiller; uyeler uuid[] := '{}'; v_gun date;
begin
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null or g.muhatap is distinct from p.id or g.tur = 'ziyaret' then raise exception 'Talep bulunamadı.'; end if;
  if g.durum <> 'bekliyor' then raise exception 'Bu talep artık yanıt beklemiyor.'; end if;
  if g.son_tarih <= t then
    update oyun.gorusme set durum = 'suresi_doldu' where id = g.id;
    return jsonb_build_object('tamam', false, 'durum', 'suresi_doldu', 'mesaj', 'Talebin süresi dolmuş.');
  end if;
  v_not := oyun.gr_metin(p_not, 300, 'Not');
  dk := extract(epoch from (g.bit - g.bas))::int / 60;
  if p_karar = 'red' then
    update oyun.gorusme set durum = 'red', yanit_not = v_not, yanit_at = t where id = g.id;
    perform oyun.bildir(g.acan, format('%s %s görüşme talebini kabul etmedi.%s', g.muhatap_unvan, oyun.gorunen_ad(p.id), coalesce(' Notu: ' || v_not, '')), t);
    return jsonb_build_object('tamam', true, 'durum', 'red');
  end if;
  if not oyun.gr_sifat_gecerli(p.id, g.muhatap_sifat) then
    update oyun.gorusme set durum = 'iptal', iptal_at = t, iptal_neden = 'Makam sahibi değişti.' where id = g.id;
    perform oyun.bildir(g.acan, format('%s ile görüşme talebin düştü: makam sahibi değişti. Yeni makam sahibinden yeniden isteyebilirsin.', g.muhatap_unvan), t);
    return jsonb_build_object('tamam', false, 'durum', 'iptal', 'mesaj', 'Bu makam artık sende değil; talep düştü.');
  end if;
  if p_karar = 'karsi' then
    if p_bas is null then raise exception 'Önerdiğin günü ve saati seç.'; end if;
    v_bas := oyun.gr_saat(p_bas);
    if v_bas = g.bas then raise exception 'İstenen saatle aynı saati önerdin; doğrudan kabul edebilirsin.'; end if;
    if v_bas < t + interval '5 minutes' then raise exception 'Önerdiğin saat en az 5 dakika sonrası olmalı.'; end if;
    if v_bas > t + make_interval(days => a.en_gec_gun) then raise exception 'Görüşme en geç % gün sonrasına ayarlanabilir.', a.en_gec_gun; end if;
    if oyun.gr_cakisma(p.id, v_bas, v_bas + make_interval(mins => dk), g.id) then raise exception 'Önerdiğin saatte başka bir görüşmen var.'; end if;
    update oyun.gorusme set durum = 'karsi', oneri_bas = v_bas, yanit_not = v_not, yanit_at = t,
           son_tarih = least(v_bas - interval '2 minutes', t + make_interval(hours => a.yanit_saat)) where id = g.id;
    perform oyun.bildir(g.acan, format('%s %s görüşme için başka bir saat önerdi: %s.%s Randevu ve Ziyaret ekranından onayla ya da vazgeç.',
      g.muhatap_unvan, oyun.gorunen_ad(p.id), oyun.gr_tr(v_bas), coalesce(' Notu: ' || v_not, '')), t);
    return jsonb_build_object('tamam', true, 'durum', 'karsi');
  end if;
  if p_karar <> 'kabul' then raise exception 'Geçersiz yanıt.'; end if;
  if g.bas <= t then raise exception 'İstenen saat geçti; başka bir saat önerebilirsin.'; end if;
  v_gun := (g.bas at time zone 'Europe/Istanbul')::date;
  if (select count(*) from oyun.gorusme_katilimci k join oyun.gorusme y on y.id = k.gorusme_id
       where k.user_id = p.id and k.bas and y.tur <> 'ziyaret' and y.durum in ('kabul', 'bitti') and (y.bas at time zone 'Europe/Istanbul')::date = v_gun) >= a.gunluk_gorusme then
    raise exception 'O gün için % görüşmen dolu. Başka bir gün öner.', a.gunluk_gorusme; end if;
  if oyun.gr_cakisma(p.id, g.bas, g.bit, g.id) then raise exception 'O saatte başka bir görüşmen var; başka bir saat öner.'; end if;
  if oyun.gr_cakisma(g.acan, g.bas, g.bit, g.id) then raise exception 'Talep edenin o saatte başka bir görüşmesi olmuş; başka bir saat öner.'; end if;
  if p_heyet is not null and cardinality(p_heyet) > 0 then
    if g.tur <> 'heyet' then raise exception 'Yanına ekip alabilmen için talebin heyet görüşmesi olması gerekir.'; end if;
    if cardinality(p_heyet) > a.heyet_sinir then raise exception 'Heyete en çok % kişi ekleyebilirsin.', a.heyet_sinir; end if;
    foreach x in array p_heyet loop
      hu := oyun.profil_bul(x);
      if hu.id = p.id or hu.id = any(uyeler) or exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = hu.id) then continue; end if;
      if hu.yasakli or not exists (select 1 from oyun.gr_ekip(p.id, g.muhatap_sifat) e where e = hu.id) then
        raise exception '% senin ekibinde değil; heyete eklenemez.', oyun.gorunen_ad(hu.id); end if;
      uyeler := uyeler || hu.id;
    end loop;
    insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) select g.id, e, 'muhatap', false, t from unnest(uyeler) e;
  end if;
  update oyun.gorusme set durum = 'kabul', yanit_not = v_not, yanit_at = t, son_tarih = null where id = g.id;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select k.user_id, t, format('Görüşme kesinleşti: %s ↔ %s %s · %s. O saatte Randevu ve Ziyaret ekranından odaya gir; oda %s dakika açık kalır.',
      coalesce(g.acan_kurum, oyun.gorunen_ad(g.acan)), g.muhatap_unvan, oyun.gorunen_ad(p.id), oyun.gr_tr(g.bas), dk)
    from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id <> p.id;
  return jsonb_build_object('tamam', true, 'durum', 'kabul');
end $$;

-- Talep edenin karşı teklife cevabı
create or replace function public.gorusme_karsi_yanit(p_id bigint, p_kabul boolean)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; dk int; v_bit timestamptz;
begin
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null or g.acan is distinct from p.id or g.durum <> 'karsi' then raise exception 'Yanıt bekleyen bir saat önerisi bulunamadı.'; end if;
  if not coalesce(p_kabul, false) then
    update oyun.gorusme set durum = 'iptal', iptal_eden = p.id, iptal_at = t, iptal_neden = 'Önerilen saat uygun bulunmadı.' where id = g.id;
    perform oyun.bildir(g.muhatap, format('%s önerdiğin saati uygun bulmadı; görüşme talebi kapandı.', oyun.gorunen_ad(p.id)), t);
    return jsonb_build_object('tamam', true, 'durum', 'iptal');
  end if;
  if g.oneri_bas <= t then
    update oyun.gorusme set durum = 'suresi_doldu' where id = g.id;
    return jsonb_build_object('tamam', false, 'durum', 'suresi_doldu', 'mesaj', 'Önerilen saat geçmiş.');
  end if;
  dk := extract(epoch from (g.bit - g.bas))::int / 60; v_bit := g.oneri_bas + make_interval(mins => dk);
  if oyun.gr_cakisma(p.id, g.oneri_bas, v_bit, g.id) then raise exception 'O saatte başka bir görüşmen var.'; end if;
  if oyun.gr_cakisma(g.muhatap, g.oneri_bas, v_bit, g.id) or not oyun.gr_sifat_gecerli(g.muhatap, g.muhatap_sifat) then
    update oyun.gorusme set durum = 'iptal', iptal_at = t, iptal_neden = 'Muhatap o saatte uygun değil.' where id = g.id;
    return jsonb_build_object('tamam', false, 'durum', 'iptal', 'mesaj', 'Muhatap artık o saatte uygun değil; talep kapandı. Yeniden isteyebilirsin.');
  end if;
  update oyun.gorusme set durum = 'kabul', bas = g.oneri_bas, bit = v_bit, oneri_bas = null, son_tarih = null where id = g.id;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select k.user_id, t, format('Görüşme kesinleşti: %s ↔ %s %s · %s. O saatte Randevu ve Ziyaret ekranından odaya gir; oda %s dakika açık kalır.',
      coalesce(g.acan_kurum, oyun.gorunen_ad(g.acan)), g.muhatap_unvan, oyun.gorunen_ad(g.muhatap), oyun.gr_tr(g.oneri_bas), dk)
    from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id <> p.id;
  return jsonb_build_object('tamam', true, 'durum', 'kabul');
end $$;

-- İptal / geri çekme (başlamadan önce). Ziyarette ev sahibi canlıyken de "bitir" diyebilir.
create or replace function public.gorusme_iptal(p_id bigint, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; v_neden text; ad text;
begin
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null or not exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = p.id and k.bas) then
    raise exception 'Bu görüşmeyi yalnız tarafların başı iptal edebilir.'; end if;
  v_neden := oyun.gr_metin(p_neden, 200, 'Gerekçe');
  ad := oyun.gorunen_ad(p.id);
  if g.tur = 'ziyaret' and g.durum = 'kabul' and t >= g.bas and t < g.bit then
    if t < g.bas + interval '10 minutes' then raise exception 'Ziyareti başladıktan en az 10 dakika sonra bitirebilirsin.'; end if;
    update oyun.gorusme set bit = t where id = g.id;
    return jsonb_build_object('tamam', true, 'durum', 'bitiyor');
  end if;
  if g.durum not in ('bekliyor', 'karsi', 'kabul') or (g.durum = 'kabul' and t >= g.bas) then raise exception 'Bu görüşme artık iptal edilemez.'; end if;
  update oyun.gorusme set durum = 'iptal', iptal_eden = p.id, iptal_at = t, iptal_neden = v_neden where id = g.id;
  if g.tur = 'ziyaret' then
    insert into oyun.bildirimler(user_id, zaman, metin)
    select k.user_id, t, format('%s tarihindeki "%s" ziyareti iptal edildi.%s', oyun.gr_tr(g.bas), g.konu, coalesce(' Gerekçe: ' || v_neden, ''))
      from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id <> p.id and k.hatirlat limit 500;
  else
    insert into oyun.bildirimler(user_id, zaman, metin)
    select k.user_id, t, format('%s, %s tarihli görüşmeyi %s.%s', ad, oyun.gr_tr(g.bas), case when g.durum = 'kabul' then 'iptal etti' else 'geri çekti' end, coalesce(' Gerekçe: ' || v_neden, ''))
      from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id <> p.id and (g.durum = 'kabul' or k.bas);
  end if;
  return jsonb_build_object('tamam', true, 'durum', 'iptal');
end $$;

-- ===================================================================== ZİYARET
create or replace function public.gorusme_ziyaret_planla(p_sifat text, p_tur text, p_il integer, p_baslik text, p_not text, p_bas timestamptz)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); s record;
        v_il smallint; il_ad text; v_bas timestamptz; v_bit timestamptz; v_baslik text; v_not text; v_id bigint; yerel time; v_gun date; mk text;
begin
  perform oyun.gr_engel(p, t);
  select * into s from oyun.gr_sifat(p.id, p_sifat);
  if s.sifat is null or not s.ziyaret then raise exception 'Ziyareti makam sahipleri planlar: Cumhurbaşkanı ve yardımcıları, bakanlar, TBMM Başkanı, valiler, belediye başkanları, milletvekilleri, genel başkanlar ve yardımcıları.'; end if;
  mk := split_part(s.sifat, ':', 1);
  if p_tur not in ('esnaf', 'halk', 'stk', 'teskilat') then raise exception 'Ziyaret türünü seç.'; end if;
  if p_tur = 'teskilat' and mk not in ('gb', 'gby') then raise exception 'Teşkilat ziyaretini genel başkan ve genel başkan yardımcıları planlar.'; end if;
  if p_tur = 'halk' and mk = 'mv' then raise exception 'Milletvekilleri halk buluşmasını Meclis › Halk Buluşması ekranından planlar; buradan esnaf ya da STK ziyareti planlayabilirsin.'; end if;
  v_il := case when mk in ('mv', 'bel', 'vali') then s.il_id else p_il::smallint end;
  select i.ad into il_ad from oyun.iller i where i.id = v_il;
  if il_ad is null then raise exception 'Ziyaret edeceğin ili seç.'; end if;
  if p_bas is null then raise exception 'Ziyaret gününü ve saatini seç.'; end if;
  v_bas := oyun.gr_saat(p_bas); v_bit := v_bas + make_interval(mins => a.ziyaret_dk);
  if v_bas < t + make_interval(mins => a.ziyaret_en_erken_dk) then raise exception 'Ziyaret en erken % dakika sonrasına planlanır; katılacaklar haberdar olabilsin.', a.ziyaret_en_erken_dk; end if;
  if v_bas > t + make_interval(days => a.en_gec_gun) then raise exception 'Ziyaret en geç % gün sonrasına planlanır.', a.en_gec_gun; end if;
  yerel := (v_bas at time zone 'Europe/Istanbul')::time;
  if mk = 'mv' and yerel >= time '20:30' and yerel < time '23:00' then raise exception 'Genel Kurul akşam 21.00''de toplanır; ziyareti 20.30–23.00 dışına planla.'; end if;
  v_baslik := oyun.gr_metin(p_baslik, 100, 'Başlık', 5);
  v_not := oyun.gr_metin(p_not, 600, 'Açıklama');
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('gorusme_ziyaret'), v_il::int);
  v_gun := (v_bas at time zone 'Europe/Istanbul')::date;
  if (select count(*) from oyun.gorusme g where g.acan = p.id and g.tur = 'ziyaret' and g.durum in ('kabul', 'bitti') and (g.bas at time zone 'Europe/Istanbul')::date = v_gun) >= a.ziyaret_gun then
    raise exception 'Bir günde en çok % ziyaret planlayabilirsin.', a.ziyaret_gun; end if;
  if (select count(*) from oyun.gorusme g where g.acan = p.id and g.tur = 'ziyaret' and g.durum in ('kabul', 'bitti') and g.bas > v_bas - interval '7 days' and g.bas < v_bas + interval '7 days') >= a.ziyaret_hafta then
    raise exception 'Bir haftada en çok % ziyaret planlayabilirsin.', a.ziyaret_hafta; end if;
  if (select count(*) from oyun.gorusme g where g.il_id = v_il and g.tur = 'ziyaret' and g.durum = 'kabul' and g.bas < v_bit and g.bit > v_bas) >= a.ziyaret_il_ayni_an then
    raise exception 'O saatte % ilinde % ziyaret var; başka bir saat seç.', il_ad, a.ziyaret_il_ayni_an; end if;
  if (select count(*) from oyun.gorusme g where g.il_id = v_il and g.tur = 'ziyaret' and g.durum in ('kabul', 'bitti') and (g.bas at time zone 'Europe/Istanbul')::date = v_gun) >= a.ziyaret_il_gun then
    raise exception '% ilinde o gün için ziyaret takvimi dolu (%); başka bir gün seç.', il_ad, a.ziyaret_il_gun; end if;
  if oyun.gr_cakisma(p.id, v_bas, v_bit, null) then raise exception 'O saatte başka bir görüşmen var.'; end if;
  insert into oyun.gorusme(tur, durum, acan, acan_sifat, acan_unvan, acan_kurum, ziyaret_tur, il_id, parti_id, konu, aciklama, bas, bit, olusturma)
  values ('ziyaret', 'kabul', p.id, s.sifat, s.unvan, s.kurum, p_tur, v_il, case when p_tur = 'teskilat' then s.parti_id else p.parti_id end, v_baslik, v_not, v_bas, v_bit, t)
  returning id into v_id;
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) values (v_id, p.id, 'acan', true, t);
  perform oyun.olay('yerel', format('%s %s, %s tarihinde %s ilinde %s yapacak: "%s". Katılmak isteyenler Randevu ve Ziyaret ekranından haber verebilir.',
    s.unvan, oyun.gorunen_ad(p.id), oyun.gr_tr(v_bas), il_ad, lower(oyun.gr_ziyaret_ad(p_tur)), v_baslik), v_il, p.parti_id, t);
  return jsonb_build_object('tamam', true, 'id', v_id);
end $$;

-- "Katılacağım" (başlamadan önce hatırlatma aç/kapat)
create or replace function public.gorusme_hatirlat(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; e text; v boolean;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.tur <> 'ziyaret' or g.durum <> 'kabul' or t >= g.bit then raise exception 'Ziyaret bulunamadı ya da bitti.'; end if;
  if g.acan = p.id then raise exception 'Bu ziyaretin ev sahibisin.'; end if;
  e := oyun.gr_ziyaret_uygun(g, p);
  if e is not null then raise exception '%', e; end if;
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme, hatirlat) values (g.id, p.id, 'konuk', false, t, true)
  on conflict (gorusme_id, user_id) do update set hatirlat = not oyun.gorusme_katilimci.hatirlat
  returning hatirlat into v;
  return jsonb_build_object('tamam', true, 'hatirlat', v);
end $$;

-- Odaya gir: katılımı işaretler, oda kanalını döner. Ziyarette uygunluk burada denetlenir.
create or replace function public.gorusme_gir(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); g oyun.gorusme; k oyun.gorusme_katilimci; e text;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.durum not in ('kabul', 'bitti') then raise exception 'Görüşme odası bulunamadı.'; end if;
  select * into k from oyun.gorusme_katilimci where gorusme_id = g.id and user_id = p.id;
  if t < g.bas - make_interval(mins => a.erken_giris_dk) then
    raise exception 'Oda % saatinde açılır; en erken % dakika önce girebilirsin.', to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), a.erken_giris_dk; end if;
  if g.tur = 'ziyaret' and (k.user_id is null or (k.taraf = 'konuk' and k.girdi is null)) then
    if g.durum <> 'kabul' or t >= g.bit then raise exception 'Bu ziyaret bitti; odaya yalnız katılmış olanlar bakabilir.'; end if;
    if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken ziyarete katılamazsın.'; end if;
    e := oyun.gr_ziyaret_uygun(g, p);
    if e is not null then raise exception '%', e; end if;
    if (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.girdi is not null) >= a.ziyaret_kapasite then
      raise exception 'Ziyaret odası dolu (% kişi).', a.ziyaret_kapasite; end if;
    insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme, girdi) values (g.id, p.id, 'konuk', false, t, t)
    on conflict (gorusme_id, user_id) do update set girdi = coalesce(oyun.gorusme_katilimci.girdi, excluded.girdi);
  elsif k.user_id is null then
    raise exception 'Bu görüşme taraflarına özeldir.';
  elsif k.girdi is null and g.durum = 'kabul' and t < g.bit then
    update oyun.gorusme_katilimci set girdi = t where gorusme_id = g.id and user_id = p.id;
  end if;
  return jsonb_build_object('tamam', true, 'kanal', 'gr:' || g.id, 'bas', g.bas, 'bit', g.bit, 'simdi', t, 'tur', g.tur,
    'yazabilir', g.durum = 'kabul' and t >= g.bas and t < g.bit, 'baslik', oyun.gr_baslik(g.id));
end $$;

-- Ziyarette talep ilet (kişi başı bir talep; odada da görünür)
create or replace function public.gorusme_talep_ilet(p_id bigint, p_metin text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; m text; v_id bigint;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.tur <> 'ziyaret' then raise exception 'Ziyaret bulunamadı.'; end if;
  if g.durum <> 'kabul' or t < g.bas or t >= g.bit then raise exception 'Talep yalnız ziyaret sürerken iletilir.'; end if;
  if not exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = p.id and k.taraf = 'konuk' and k.girdi is not null) then
    raise exception 'Talep iletmek için önce ziyaret odasına gir.'; end if;
  if exists (select 1 from oyun.gorusme_talep x where x.gorusme_id = g.id and x.user_id = p.id) then raise exception 'Bu ziyarette bir talep iletmiştin; herkes bir talep iletebilir.'; end if;
  perform oyun.yazabilir_mi(p, t);
  m := oyun.gr_metin(p_metin, 300, 'Talep', 10);
  insert into oyun.gorusme_talep(gorusme_id, user_id, metin, zaman) values (g.id, p.id, m, t) returning id into v_id;
  perform set_config('oyun.gr_sistem', '1', true);
  insert into oyun.mesajlar(kanal, user_id, metin, zaman) values ('gr:' || g.id, p.id, 'TALEP: ' || m, t);
  perform set_config('oyun.gr_sistem', '', true);
  update oyun.profiller set son_mesaj = t where id = p.id;
  return jsonb_build_object('tamam', true, 'id', v_id);
end $$;

create or replace function public.gorusme_talep_destek(p_talep bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.gorusme_talep; g oyun.gorusme; v boolean;
begin
  select * into x from oyun.gorusme_talep where id = p_talep for update;
  if x.id is null or x.gizli then raise exception 'Talep bulunamadı.'; end if;
  select * into g from oyun.gorusme where id = x.gorusme_id;
  if t >= g.bit + interval '24 hours' then raise exception 'Bu ziyaretin talepleri desteğe kapandı.'; end if;
  if x.user_id = p.id then raise exception 'Kendi talebini destekleyemezsin.'; end if;
  if not exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = p.id and k.taraf = 'konuk' and k.girdi is not null) then
    raise exception 'Talebi, ziyarete katılanlar destekleyebilir.'; end if;
  if exists (select 1 from oyun.gorusme_talep_destek d where d.talep_id = x.id and d.user_id = p.id) then
    delete from oyun.gorusme_talep_destek where talep_id = x.id and user_id = p.id; v := false;
  else
    insert into oyun.gorusme_talep_destek(talep_id, user_id) values (x.id, p.id); v := true;
  end if;
  update oyun.gorusme_talep set destek = (select count(*) from oyun.gorusme_talep_destek d where d.talep_id = x.id) where id = x.id;
  return jsonb_build_object('tamam', true, 'destekledim', v, 'destek', (select destek from oyun.gorusme_talep where id = x.id));
end $$;

create or replace function public.gorusme_talep_yanit(p_talep bigint, p_durum text, p_metin text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); x oyun.gorusme_talep; g oyun.gorusme; m text; dad text;
begin
  select * into x from oyun.gorusme_talep where id = p_talep for update;
  if x.id is null or x.gizli then raise exception 'Talep bulunamadı.'; end if;
  select * into g from oyun.gorusme where id = x.gorusme_id;
  if g.acan is distinct from p.id then raise exception 'Talebi ziyaretin ev sahibi yanıtlar.'; end if;
  if t >= g.bit + make_interval(hours => a.talep_yanit_saat) then raise exception 'Talepler ziyaretten sonra % saat içinde yanıtlanır.', a.talep_yanit_saat; end if;
  if p_durum not in ('not_alindi', 'takipte', 'cozuldu', 'olumsuz') then raise exception 'Yanıt türünü seç.'; end if;
  m := oyun.gr_metin(p_metin, 300, 'Yanıt', case when p_durum = 'olumsuz' then 10 else 0 end);
  update oyun.gorusme_talep set durum = p_durum, yanit = m, yanit_at = t where id = x.id;
  dad := case p_durum when 'not_alindi' then 'not alındı' when 'takipte' then 'takibe alındı' when 'cozuldu' then 'çözüldü' else 'olumsuz yanıtlandı' end;
  perform oyun.bildir(x.user_id, format('%s %s, "%s" ziyaretindeki talebini yanıtladı: %s.%s', g.acan_unvan, oyun.gorunen_ad(p.id), g.konu, dad, coalesce(' ' || m, '')), t);
  if g.durum = 'kabul' and t >= g.bas and t < g.bit then
    insert into oyun.mesajlar(kanal, user_id, metin, zaman)
    values ('gr:' || g.id, p.id, left(format('%s adlı katılımcının talebi %s.%s', oyun.gorunen_ad(x.user_id), dad, coalesce(' ' || m, '')), 480), t);
  end if;
  return jsonb_build_object('tamam', true);
end $$;

-- ===================================================================== GÖRÜŞTÜK AÇIKLAMASI
create or replace function public.gorusme_beyan(p_id bigint, p_metin text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); g oyun.gorusme; m text; ben_acan boolean;
        ben text; karsi text; diger uuid; onemli boolean;
begin
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null or g.tur = 'ziyaret' or (g.acan is distinct from p.id and g.muhatap is distinct from p.id) then raise exception 'Açıklamayı görüşmenin tarafları yapar.'; end if;
  if g.durum <> 'bitti' or g.sonuc is distinct from 'gerceklesti' then raise exception 'Açıklama yalnız gerçekleşen görüşmeler için yapılır.'; end if;
  if g.gizli then raise exception 'Bu görüşme oyun yönetimince kapatıldı.'; end if;
  if t >= g.bit + make_interval(hours => a.beyan_saat) then raise exception 'Açıklama süresi doldu (görüşmeden sonra % saat).', a.beyan_saat; end if;
  ben_acan := g.acan = p.id;
  if (ben_acan and g.acan_beyan_at is not null) or (not ben_acan and g.muhatap_beyan_at is not null) then raise exception 'Bu görüşme için açıklamanı yapmıştın.'; end if;
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken açıklama yapamazsın.'; end if;
  perform oyun.yazabilir_mi(p, t);
  m := oyun.gr_metin(p_metin, 400, 'Açıklama');
  if ben_acan then update oyun.gorusme set acan_beyan = m, acan_beyan_at = t where id = g.id; g.acan_beyan := m; g.acan_beyan_at := t;
  else update oyun.gorusme set muhatap_beyan = m, muhatap_beyan_at = t where id = g.id; g.muhatap_beyan := m; g.muhatap_beyan_at := t; end if;
  ben := btrim(coalesce(case when ben_acan then nullif(g.acan_unvan, 'Vatandaş') else nullif(g.muhatap_unvan, 'Vatandaş') end, '') || ' ' || oyun.gorunen_ad(p.id))
         || case when ben_acan and g.acan_kurum is not null then ' ve heyeti' else '' end;
  diger := case when ben_acan then g.muhatap else g.acan end;
  karsi := btrim(coalesce(case when ben_acan then nullif(g.muhatap_unvan, 'Vatandaş') else nullif(g.acan_unvan, 'Vatandaş') end, '') || ' ' || oyun.gorunen_ad(diger));
  perform oyun.olay('siyaset', format('%s, %s ile görüştü. Konu: %s.%s', ben, karsi, g.konu, coalesce(' Açıklama: "' || m || '"', '')), null, p.parti_id, t);
  perform oyun.bildir(diger, format('%s, %s tarihli görüşmenizi kamuoyuna duyurdu.%s', oyun.gorunen_ad(p.id), oyun.gr_tr(g.bas),
    case when (ben_acan and g.muhatap_beyan_at is null) or (not ben_acan and g.acan_beyan_at is null) then ' Sen de Randevu ve Ziyaret ekranından "Görüştük" açıklaması yapabilirsin.' else '' end), t);
  onemli := g.tur = 'heyet' or split_part(g.acan_sifat, ':', 1) in ('cb', 'cby', 'tbmm', 'bakan', 'gb') or split_part(coalesce(g.muhatap_sifat, ''), ':', 1) in ('cb', 'cby', 'tbmm', 'bakan', 'gb');
  if g.acan_beyan_at is not null and g.muhatap_beyan_at is not null and onemli then
    perform oyun.ajans_yayinla('gorusme-' || g.id, 'siyaset',
      format('%s ile %s görüştü', btrim(coalesce(g.acan_kurum, nullif(g.acan_unvan, 'Vatandaş'), '') || ' ' || case when g.acan_kurum is null then oyun.gorunen_ad(g.acan) else 'heyeti' end),
             btrim(coalesce(nullif(g.muhatap_unvan, 'Vatandaş'), '') || ' ' || oyun.gorunen_ad(g.muhatap))),
      'Görüşmenin konusu: ' || g.konu,
      format('%s tarihinde yapılan görüşmeyi iki taraf da doğruladı. Konu: %s.%s%s', oyun.gr_tr(g.bas), g.konu,
             case when g.acan_beyan is not null then format(' %s: "%s"', oyun.gorunen_ad(g.acan), g.acan_beyan) else '' end,
             case when g.muhatap_beyan is not null then format(' %s: "%s"', oyun.gorunen_ad(g.muhatap), g.muhatap_beyan) else '' end),
      case when split_part(coalesce(g.muhatap_sifat, ''), ':', 1) in ('cb', 'cby') or split_part(g.acan_sifat, ':', 1) in ('cb', 'cby') then 70 else 50 end, null, null, t);
  end if;
  return jsonb_build_object('tamam', true, 'ikisi', g.acan_beyan_at is not null and g.muhatap_beyan_at is not null);
end $$;

-- ===================================================================== OKUMA
create or replace function public.gorusme_detay(p_id bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); g oyun.gorusme; k oyun.gorusme_katilimci;
        v_mod boolean; v_acik boolean; canli boolean; uygun text; r jsonb;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null then raise exception 'Görüşme bulunamadı.'; end if;
  select * into k from oyun.gorusme_katilimci where gorusme_id = g.id and user_id = p.id;
  v_mod := coalesce(p.yonetici, false) or coalesce(oyun.yetkili(p.id, 'sikayet'), false);
  v_acik := g.acan_beyan_at is not null or g.muhatap_beyan_at is not null;
  if g.tur <> 'ziyaret' and (k.user_id is null) and not v_mod and not (v_acik and not g.gizli) then raise exception 'Bu görüşme taraflarına özeldir.'; end if;
  canli := g.durum = 'kabul' and t >= g.bas and t < g.bit;
  if g.tur = 'ziyaret' and g.acan <> p.id then uygun := oyun.gr_ziyaret_uygun(g, p); end if;
  r := oyun.gr_ozet(g, p.id, t) || jsonb_build_object('simdi', t, 'mod', v_mod, 'gizli', g.gizli,
    'aciklama', case when g.gizli or (g.tur <> 'ziyaret' and k.user_id is null and not v_mod) then null else g.aciklama end,
    'yanit_not', case when k.user_id is not null or v_mod then g.yanit_not end,
    'iptal_neden', g.iptal_neden,
    'heyet', case when g.tur = 'ziyaret' then null else jsonb_build_object(
        'acan', coalesce((select jsonb_agg(oyun.gr_kisi(x.user_id) order by x.eklenme) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'acan' and not x.bas), '[]'::jsonb),
        'muhatap', coalesce((select jsonb_agg(oyun.gr_kisi(x.user_id) order by x.eklenme) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and not x.bas), '[]'::jsonb)) end,
    'beyanlar', case when g.gizli then null else jsonb_build_object(
        'acan', case when g.acan_beyan_at is not null then jsonb_build_object('metin', g.acan_beyan, 'zaman', g.acan_beyan_at) end,
        'muhatap', case when g.muhatap_beyan_at is not null then jsonb_build_object('metin', g.muhatap_beyan, 'zaman', g.muhatap_beyan_at) end) end,
    'beyan_son', g.bit + make_interval(hours => a.beyan_saat),
    'uygun', uygun is null, 'uygun_degil', uygun,
    'yapabilirim', jsonb_build_object(
      'yanitla', g.durum = 'bekliyor' and g.muhatap = p.id and g.son_tarih > t,
      'karsi_yanit', g.durum = 'karsi' and g.acan = p.id and g.son_tarih > t,
      'iptal', coalesce(k.bas, false) and (g.durum in ('bekliyor', 'karsi') or (g.durum = 'kabul' and t < g.bas)),
      'bitir', g.tur = 'ziyaret' and g.acan = p.id and canli and t >= g.bas + interval '10 minutes',
      'gir', g.durum in ('kabul', 'bitti') and t >= g.bas - make_interval(mins => a.erken_giris_dk)
             and ((k.user_id is not null and (k.taraf <> 'konuk' or k.girdi is not null)) or (g.tur = 'ziyaret' and g.durum = 'kabul' and t < g.bit and uygun is null)),
      'hatirlat', g.tur = 'ziyaret' and g.durum = 'kabul' and t < g.bas and g.acan <> p.id and uygun is null,
      'talep', g.tur = 'ziyaret' and canli and k.taraf = 'konuk' and k.girdi is not null and not exists (select 1 from oyun.gorusme_talep x where x.gorusme_id = g.id and x.user_id = p.id),
      'talep_yanit', g.tur = 'ziyaret' and g.acan = p.id and t < g.bit + make_interval(hours => a.talep_yanit_saat),
      'destek', g.tur = 'ziyaret' and k.taraf = 'konuk' and k.girdi is not null and t < g.bit + interval '24 hours',
      'beyan', g.tur <> 'ziyaret' and g.durum = 'bitti' and g.sonuc = 'gerceklesti' and not g.gizli and t < g.bit + make_interval(hours => a.beyan_saat)
               and ((g.acan = p.id and g.acan_beyan_at is null) or (g.muhatap = p.id and g.muhatap_beyan_at is null))));
  if g.tur = 'ziyaret' then
    r := r || jsonb_build_object(
      'giren', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'konuk' and x.girdi is not null),
      'soz_alan', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'konuk' and x.mesaj > 0),
      'talepler', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kisi', oyun.gr_kisi(x.user_id), 'metin', x.metin, 'zaman', x.zaman, 'destek', x.destek,
            'durum', x.durum, 'yanit', x.yanit, 'yanit_at', x.yanit_at, 'benim', x.user_id = p.id,
            'destekledim', exists (select 1 from oyun.gorusme_talep_destek d where d.talep_id = x.id and d.user_id = p.id)) order by x.destek desc, x.id)
          from (select * from oyun.gorusme_talep y where y.gorusme_id = g.id and not y.gizli order by y.destek desc, y.id limit 200) x), '[]'::jsonb));
  end if;
  return r;
end $$;

-- Benim sayfam
create or replace function public.gorusme_merkez()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); iller smallint[];
begin
  select array_agg(distinct x.il) into iller from (
    select p.il_id il
    union select o.il_id from oyun.oda_uye o join oyun.sirketler s on s.id = o.sirket_id
           where o.aktif and s.aktif and (s.kurucu = p.id or s.yonetici = p.id or exists (select 1 from oyun.sirket_ortaklari so where so.sirket_id = s.id and so.user_id = p.id and so.pay > 0))
    union select d.il_id from oyun.meslek_dukkan d where d.sahibi = p.id and d.aktif
    union select d.merkez_il from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id where du.user_id = p.id and not d.kapali) x where x.il is not null;
  return jsonb_build_object('simdi', t, 'acik', a.acik,
    'ayar', jsonb_build_object('randevu_dk', a.randevu_dk, 'heyet_dk', a.heyet_dk, 'ziyaret_dk', a.ziyaret_dk, 'en_erken_dk', a.en_erken_dk,
      'ziyaret_en_erken_dk', a.ziyaret_en_erken_dk, 'en_gec_gun', a.en_gec_gun, 'heyet_sinir', a.heyet_sinir, 'erken_giris_dk', a.erken_giris_dk, 'beyan_saat', a.beyan_saat),
    'il_id', p.il_id, 'il', (select i.ad from oyun.iller i where i.id = p.il_id),
    'sifatlarim', coalesce((select jsonb_agg(jsonb_build_object('sifat', s.sifat, 'unvan', s.unvan, 'kurum', s.kurum, 'sinif', s.sinif, 'il_id', s.il_id,
          'il', (select i.ad from oyun.iller i where i.id = s.il_id), 'muhatap', s.muhatap, 'heyet', s.heyet, 'ziyaret', s.ziyaret,
          'il_sabit', split_part(s.sifat, ':', 1) in ('mv', 'bel', 'vali'),
          'ziyaret_turleri', case when not s.ziyaret then '[]'::jsonb
             when split_part(s.sifat, ':', 1) = 'mv' then '["esnaf","stk"]'::jsonb
             when split_part(s.sifat, ':', 1) in ('gb', 'gby') then '["esnaf","halk","stk","teskilat"]'::jsonb
             else '["esnaf","halk","stk"]'::jsonb end) order by s.sira) from oyun.gr_sifatlar(p.id) s), '[]'::jsonb),
    'kapali', (select jsonb_build_object('not', k.not_metin, 'zaman', k.zaman) from oyun.gorusme_kapali k where k.user_id = p.id),
    'gelen', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) || jsonb_build_object('aciklama', g.aciklama,
          'heyet_sayi', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'acan' and not x.bas)) order by g.bas)
        from oyun.gorusme g where g.muhatap = p.id and g.durum = 'bekliyor' and g.son_tarih > t), '[]'::jsonb),
    'giden', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) || jsonb_build_object('yanit_not', g.yanit_not) order by g.bas)
        from oyun.gorusme g where g.acan = p.id and g.tur <> 'ziyaret' and g.durum in ('bekliyor', 'karsi') and g.son_tarih > t), '[]'::jsonb),
    'yaklasan', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) order by g.bas)
        from oyun.gorusme g join oyun.gorusme_katilimci k on k.gorusme_id = g.id and k.user_id = p.id
       where g.durum = 'kabul' and g.bit > t and (k.taraf <> 'konuk' or k.hatirlat or k.girdi is not null)), '[]'::jsonb),
    'ziyaretler', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) || jsonb_build_object('uygun', oyun.gr_ziyaret_uygun(g, p) is null) order by g.bas)
        from (select * from oyun.gorusme g where g.tur = 'ziyaret' and g.durum = 'kabul' and g.bit > t and g.il_id = any(coalesce(iller, '{}')) and g.acan <> p.id and not g.gizli
               order by g.bas limit 30) g), '[]'::jsonb),
    'gecmis', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) || jsonb_build_object('yanit_not', g.yanit_not, 'iptal_neden', g.iptal_neden,
          'beyan_yapabilirim', g.tur <> 'ziyaret' and g.durum = 'bitti' and g.sonuc = 'gerceklesti' and not g.gizli and t < g.bit + make_interval(hours => a.beyan_saat)
             and ((g.acan = p.id and g.acan_beyan_at is null) or (g.muhatap = p.id and g.muhatap_beyan_at is null)),
          'yanitsiz_talep', case when g.tur = 'ziyaret' and g.acan = p.id and t < g.bit + make_interval(hours => a.talep_yanit_saat)
             then (select count(*) from oyun.gorusme_talep x where x.gorusme_id = g.id and x.durum = 'acik' and not x.gizli) end) order by g.bas desc)
        from (select g.* from oyun.gorusme g join oyun.gorusme_katilimci k on k.gorusme_id = g.id and k.user_id = p.id
               where (g.durum in ('bitti', 'red', 'iptal', 'suresi_doldu') or (g.durum in ('bekliyor', 'karsi') and g.son_tarih <= t))
                 and (k.taraf <> 'konuk' or k.girdi is not null) and g.bas > t - interval '30 days'
               order by g.bas desc limit 20) g), '[]'::jsonb));
end $$;

-- Gündem kartı için hafif özet
create or replace function public.gorusme_ozet()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.gorusme_ayar := oyun.gr_ayar(); y oyun.gorusme; z oyun.gorusme;
begin
  if not a.acik then return jsonb_build_object('acik', false); end if;
  select g.* into y from oyun.gorusme g join oyun.gorusme_katilimci k on k.gorusme_id = g.id and k.user_id = p.id
   where g.durum = 'kabul' and g.bit > t and g.bas < t + interval '24 hours' and (k.taraf <> 'konuk' or k.hatirlat or k.girdi is not null)
   order by g.bas limit 1;
  select g.* into z from oyun.gorusme g
   where g.tur = 'ziyaret' and g.durum = 'kabul' and g.il_id = p.il_id and g.bit > t and g.bas < t + interval '6 hours' and g.acan <> p.id and not g.gizli
     and not exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = p.id)
   order by g.bas limit 1;
  return jsonb_build_object('acik', true, 'simdi', t, 'erken_giris_dk', a.erken_giris_dk,
    'gelen', (select count(*) from oyun.gorusme g where g.muhatap = p.id and g.durum = 'bekliyor' and g.son_tarih > t),
    'karsi', (select count(*) from oyun.gorusme g where g.acan = p.id and g.durum = 'karsi' and g.son_tarih > t),
    'beyan', (select count(*) from oyun.gorusme g where g.tur <> 'ziyaret' and g.durum = 'bitti' and g.sonuc = 'gerceklesti' and not g.gizli
                and g.bit > t - make_interval(hours => a.beyan_saat)
                and ((g.acan = p.id and g.acan_beyan_at is null) or (g.muhatap = p.id and g.muhatap_beyan_at is null))),
    'yaklasan', case when y.id is not null then oyun.gr_ozet(y, p.id, t) end,
    'ziyaret', case when z.id is not null and oyun.gr_ziyaret_uygun(z, p) is null then oyun.gr_ozet(z, p.id, t) end);
end $$;

-- Bir ilin ziyaret takvimi ve tutanakları (herkese açık)
create or replace function public.gorusme_ziyaretler(p_il integer default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v_il smallint := coalesce(p_il, p.il_id)::smallint;
begin
  return jsonb_build_object('simdi', t, 'il_id', v_il, 'il', (select i.ad from oyun.iller i where i.id = v_il),
    'yaklasan', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) || jsonb_build_object('uygun', oyun.gr_ziyaret_uygun(g, p) is null) order by g.bas)
        from (select * from oyun.gorusme g where g.tur = 'ziyaret' and g.durum = 'kabul' and g.il_id = v_il and g.bit > t and not g.gizli order by g.bas limit 30) g), '[]'::jsonb),
    'gecmis', coalesce((select jsonb_agg(oyun.gr_ozet(g, p.id, t) order by g.bas desc)
        from (select * from oyun.gorusme g where g.tur = 'ziyaret' and g.durum = 'bitti' and g.il_id = v_il and not g.gizli order by g.bas desc limit 15) g), '[]'::jsonb));
end $$;

create or replace function public.gorusme_kapali_ayarla(p_kapali boolean, p_not text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m text;
begin
  if coalesce(p_kapali, false) then
    m := oyun.gr_metin(p_not, 160, 'Not');
    insert into oyun.gorusme_kapali(user_id, not_metin, zaman) values (p.id, m, t)
    on conflict (user_id) do update set not_metin = excluded.not_metin, zaman = excluded.zaman;
  else
    delete from oyun.gorusme_kapali where user_id = p.id;
  end if;
  return jsonb_build_object('tamam', true, 'kapali', coalesce(p_kapali, false));
end $$;

-- Moderatör: uygunsuz görüşme metnini ya da talebi kaldır
create or replace function public.mod_gorusme_kaldir(p_id bigint, p_talep bigint, p_gerekce text)
returns jsonb language plpgsql security definer set search_path = 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); g oyun.gorusme; x oyun.gorusme_talep; v_neden text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(v_neden) < 5 then raise exception 'Gerekçe en az 5 karakter olmalı.'; end if;
  if p_talep is not null then
    select * into x from oyun.gorusme_talep where id = p_talep for update;
    if x.id is null then raise exception 'Talep bulunamadı.'; end if;
    update oyun.gorusme_talep set gizli = true where id = x.id;
    perform oyun.bildir(x.user_id, format('Ziyarette ilettiğin talep oyun yönetimince kaldırıldı. Gerekçe: %s (%s)', left(v_neden, 250), oyun.mod_imza(p)), t);
    perform oyun.mod_log(p, 'gorusme_talep_kaldir', x.id::text, left(v_neden, 250));
    return jsonb_build_object('tamam', true);
  end if;
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null then raise exception 'Görüşme bulunamadı.'; end if;
  update oyun.gorusme set gizli = true, gizleyen = p.id, gizli_neden = left(v_neden, 250),
         durum = case when durum in ('bekliyor', 'karsi') or (durum = 'kabul' and t < bas) then 'iptal' else durum end,
         iptal_at = case when durum in ('bekliyor', 'karsi') or (durum = 'kabul' and t < bas) then t else iptal_at end,
         iptal_neden = case when durum in ('bekliyor', 'karsi') or (durum = 'kabul' and t < bas) then 'Oyun yönetimince kaldırıldı.' else iptal_neden end,
         bit = case when durum = 'kabul' and t >= bas and t < bit then t else bit end
   where id = g.id;
  perform oyun.bildir(g.acan, format('"%s" başlıklı görüşme/ziyaret kaydın oyun yönetimince kaldırıldı. Gerekçe: %s (%s)', left(g.konu, 60), left(v_neden, 250), oyun.mod_imza(p)), t);
  perform oyun.mod_log(p, 'gorusme_kaldir', g.id::text, left(v_neden, 250));
  return jsonb_build_object('tamam', true);
end $$;

-- ===================================================================== ZAMANLAYICI
create or replace function oyun.gorusme_kapat(p_id bigint, t timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare g oyun.gorusme; a oyun.gorusme_ayar := oyun.gr_ayar(); acan_var boolean; muh_var boolean; acan_soz boolean; muh_soz boolean; v_sonuc text;
        n_giren int; n_soz int; n_talep int; il_ad text; r record;
begin
  select * into g from oyun.gorusme where id = p_id for update;
  if g.id is null or g.durum <> 'kabul' or g.bit > t then return; end if;
  if g.tur = 'ziyaret' then
    select count(*) filter (where k.girdi is not null), count(*) filter (where k.mesaj > 0) into n_giren, n_soz
      from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.taraf = 'konuk';
    select count(*) into n_talep from oyun.gorusme_talep x where x.gorusme_id = g.id and not x.gizli;
    acan_soz := exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = g.acan and k.mesaj > 0);
    v_sonuc := case when acan_soz and n_soz > 0 then 'gerceklesti' when not acan_soz and n_giren > 0 then 'acan_gelmedi' when acan_soz then 'muhatap_gelmedi' else 'kimse_gelmedi' end;
    update oyun.gorusme set durum = 'bitti', sonuc = v_sonuc, katilimci_sayi = n_giren, talep_sayi = n_talep where id = g.id;
    select i.ad into il_ad from oyun.iller i where i.id = g.il_id;
    if v_sonuc = 'gerceklesti' and not g.gizli then
      if n_soz >= a.odul_konuk then
        begin perform oyun.kidem_ekle(g.acan, 'ziyaret_duzenle'); exception when others then null; end;
        if split_part(g.acan_sifat, ':', 1) not in ('gb', 'gby') then
          update oyun.il_durum set memnuniyet = oyun.sinir(memnuniyet + least(0.5, 0.1 * n_soz), 0, 100) where il_id = g.il_id;
        end if;
      end if;
      for r in select k.user_id from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.taraf = 'konuk' and k.mesaj > 0 limit 300 loop
        begin perform oyun.kidem_ekle(r.user_id, 'ziyaret_katil'); exception when others then null; end;
      end loop;
      perform oyun.olay('yerel', format('%s %s, %s ilinde %s yaptı: "%s". %s katılımcı, %s talep.', g.acan_unvan, oyun.gorunen_ad(g.acan), il_ad,
        lower(oyun.gr_ziyaret_ad(g.ziyaret_tur)), g.konu, n_giren, n_talep), g.il_id, g.parti_id, t);
      if n_giren >= 5 then
        perform oyun.ajans_yayinla('ziyaret-' || g.id, 'yerel',
          format('%s %s, %s ilinde %s yaptı', g.acan_unvan, oyun.gorunen_ad(g.acan), il_ad, lower(oyun.gr_ziyaret_ad(g.ziyaret_tur))),
          format('"%s" · %s katılımcı, %s talep', g.konu, n_giren, n_talep),
          format('%s %s, "%s" başlıklı ziyarette %s kişiyle bir araya geldi. Ziyarette %s talep iletildi; taleplerin yanıtları ziyaret tutanağında izlenebilir.',
                 g.acan_unvan, oyun.gorunen_ad(g.acan), g.konu, n_giren, n_talep), 45, g.parti_id, g.il_id, t);
      end if;
    end if;
    perform oyun.bildir(g.acan, case when v_sonuc = 'gerceklesti' or n_giren > 0
      then format('"%s" ziyaretin bitti: %s katılımcı, %s talep. Talepleri %s saat içinde Randevu ve Ziyaret ekranından yanıtlayabilirsin.', g.konu, n_giren, n_talep, a.talep_yanit_saat)
      else format('"%s" ziyaretin bitti; katılan olmadı. Daha kalabalık bir saat deneyebilirsin.', g.konu) end, t);
    return;
  end if;
  select bool_or(k.girdi is not null) filter (where k.taraf = 'acan'), bool_or(k.girdi is not null) filter (where k.taraf = 'muhatap'),
         bool_or(k.mesaj > 0) filter (where k.taraf = 'acan'), bool_or(k.mesaj > 0) filter (where k.taraf = 'muhatap')
    into acan_var, muh_var, acan_soz, muh_soz from oyun.gorusme_katilimci k where k.gorusme_id = g.id;
  v_sonuc := case when coalesce(acan_soz, false) and coalesce(muh_soz, false) then 'gerceklesti'
                  when coalesce(acan_var, false) and not coalesce(muh_var, false) then 'muhatap_gelmedi'
                  when coalesce(muh_var, false) and not coalesce(acan_var, false) then 'acan_gelmedi'
                  when coalesce(acan_soz, false) then 'muhatap_gelmedi' when coalesce(muh_soz, false) then 'acan_gelmedi'
                  else 'kimse_gelmedi' end;
  update oyun.gorusme set durum = 'bitti', sonuc = v_sonuc where id = g.id;
  if v_sonuc = 'gerceklesti' then
    for r in select k.user_id from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.mesaj > 0 loop
      begin perform oyun.kidem_ekle(r.user_id, 'gorusme'); exception when others then null; end;
    end loop;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select k.user_id, t, format('Görüşme tamamlandı. İstersen %s saat içinde Randevu ve Ziyaret ekranından "Görüştük" açıklaması yapıp kamuoyuna duyurabilirsin.', a.beyan_saat)
      from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.bas;
  elsif v_sonuc = 'muhatap_gelmedi' then
    perform oyun.bildir(g.acan, format('%s %s, %s tarihli görüşmeye katılmadı.', g.muhatap_unvan, oyun.gorunen_ad(g.muhatap), oyun.gr_tr(g.bas)), t);
    perform oyun.bildir(g.muhatap, format('%s tarihli görüşmeye katılmadın; %s seni bekledi.', oyun.gr_tr(g.bas), oyun.gorunen_ad(g.acan)), t);
  elsif v_sonuc = 'acan_gelmedi' then
    perform oyun.bildir(g.muhatap, format('%s, %s tarihli görüşmeye katılmadı.', oyun.gorunen_ad(g.acan), oyun.gr_tr(g.bas)), t);
    perform oyun.bildir(g.acan, format('%s tarihli görüşmeye katılmadın; %s %s seni bekledi.', oyun.gr_tr(g.bas), g.muhatap_unvan, oyun.gorunen_ad(g.muhatap)), t);
  end if;
end $$;

create or replace function oyun.gorusme_tick(t timestamptz default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare g oyun.gorusme; a oyun.gorusme_ayar := oyun.gr_ayar(); n_dus int := 0; n_hat int := 0; n_ac int := 0; n_kap int := 0; v_gun date; il_ad text; dk int;
begin
  t := coalesce(t, oyun.simdi());
  if not pg_try_advisory_xact_lock(hashtext('gorusme_tick')) then return jsonb_build_object('mesgul', true); end if;
  v_gun := (t at time zone 'Europe/Istanbul')::date;
  -- 1) Yanıtlanmayan talepler düşer
  for g in select * from oyun.gorusme x where x.durum in ('bekliyor', 'karsi') and x.son_tarih <= t order by x.son_tarih limit 200 loop
    begin
      update oyun.gorusme set durum = 'suresi_doldu' where id = g.id;
      perform oyun.bildir(g.acan, case when g.durum = 'karsi'
        then format('%s ile görüşme talebin kapandı: önerilen saati süresinde onaylamadın.', oyun.gorunen_ad(g.muhatap))
        else format('%s %s görüşme talebini süresinde yanıtlamadı; talep kapandı. Yeniden isteyebilirsin.', g.muhatap_unvan, oyun.gorunen_ad(g.muhatap)) end, t);
      n_dus := n_dus + 1;
    exception when others then raise warning 'gorusme_tick düş %: %', g.id, sqlerrm;
    end;
  end loop;
  -- 2) Hatırlatma (başlamaya 10 dk kala) + makam değiştiyse iptal
  for g in select * from oyun.gorusme x where x.durum = 'kabul' and not x.hatirlatildi and x.bas > t and x.bas <= t + make_interval(mins => a.hatirlat_dk) order by x.bas limit 100 loop
    begin
      if not oyun.gr_sifat_gecerli(g.acan, g.acan_sifat) or (g.tur <> 'ziyaret' and not oyun.gr_sifat_gecerli(g.muhatap, g.muhatap_sifat)) then
        update oyun.gorusme set durum = 'iptal', iptal_at = t, iptal_neden = 'Taraflardan birinin makamı değişti.', hatirlatildi = true where id = g.id;
        insert into oyun.bildirimler(user_id, zaman, metin)
        select k.user_id, t, format('%s tarihli "%s" görüşmesi iptal oldu: taraflardan birinin makamı değişti.', oyun.gr_tr(g.bas), g.konu)
          from oyun.gorusme_katilimci k where k.gorusme_id = g.id and (k.taraf <> 'konuk' or k.hatirlat) limit 500;
        continue;
      end if;
      update oyun.gorusme set hatirlatildi = true where id = g.id;
      insert into oyun.bildirimler(user_id, zaman, metin)
      select k.user_id, t, format('Saat %s: "%s" %s dakika içinde başlıyor. Randevu ve Ziyaret ekranından odaya gir.',
          to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), oyun.gr_baslik(g.id), a.hatirlat_dk)
        from oyun.gorusme_katilimci k where k.gorusme_id = g.id and (k.taraf <> 'konuk' or k.hatirlat) limit 1000;
      n_hat := n_hat + 1;
    exception when others then raise warning 'gorusme_tick hatırlat %: %', g.id, sqlerrm;
    end;
  end loop;
  -- 3) Açılış: ziyarette ilin uygun oyuncularına günde bir bildirim
  for g in select * from oyun.gorusme x where x.durum = 'kabul' and not x.acildi and x.bas <= t order by x.bas limit 100 loop
    begin
      update oyun.gorusme set acildi = true, hatirlatildi = true where id = g.id;
      if t < g.bit and g.tur = 'ziyaret' and not g.gizli then
        select i.ad into il_ad from oyun.iller i where i.id = g.il_id; dk := extract(epoch from (g.bit - g.bas))::int / 60;
        with aday as (
          select pr.id from oyun.profiller pr
           where not pr.yasakli and pr.id <> g.acan and pr.son_gorulme > t - interval '3 days'
             and case g.ziyaret_tur
                   when 'halk' then pr.il_id = g.il_id
                   when 'teskilat' then pr.il_id = g.il_id and pr.parti_id is not distinct from g.parti_id
                   when 'esnaf' then pr.id in (select e from oyun.gr_esnaf_listesi(g.il_id) e)
                   else exists (select 1 from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id where du.user_id = pr.id and not d.kapali and d.merkez_il = g.il_id) end
             and not exists (select 1 from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.user_id = pr.id and k.hatirlat)
             and not exists (select 1 from oyun.gorusme_bildirim_gun b where b.user_id = pr.id and b.gun = v_gun)
           limit 1500),
        kayit as (insert into oyun.gorusme_bildirim_gun(user_id, gun) select id, v_gun from aday on conflict do nothing returning user_id)
        insert into oyun.bildirimler(user_id, zaman, metin)
        select user_id, t, format('Saat %s: %s %s şu an %s ilinde %s yapıyor — "%s". %s dakika sürecek; Randevu ve Ziyaret ekranından odaya gir, talebini ilet.',
            to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), g.acan_unvan, oyun.gorunen_ad(g.acan), il_ad, lower(oyun.gr_ziyaret_ad(g.ziyaret_tur)), g.konu, dk) from kayit;
      end if;
      if t < g.bit and g.tur <> 'ziyaret' then
        insert into oyun.bildirimler(user_id, zaman, metin)
        select k.user_id, t, format('Saat %s: "%s" odası açıldı; karşı taraf seni bekliyor. Randevu ve Ziyaret ekranından odaya gir (%s dakika).',
            to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), oyun.gr_baslik(g.id), extract(epoch from (g.bit - g.bas))::int / 60)
          from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.girdi is null;
      end if;
      n_ac := n_ac + 1;
    exception when others then raise warning 'gorusme_tick aç %: %', g.id, sqlerrm;
    end;
  end loop;
  -- 4) Kapanış
  for g in select * from oyun.gorusme x where x.durum = 'kabul' and x.bit <= t order by x.bit limit 100 loop
    begin
      perform oyun.gorusme_kapat(g.id, t);
      n_kap := n_kap + 1;
    exception when others then raise warning 'gorusme_tick kapat %: %', g.id, sqlerrm;
    end;
  end loop;
  delete from oyun.gorusme_bildirim_gun where gun < v_gun - 2;
  return jsonb_build_object('dusen', n_dus, 'hatirlatilan', n_hat, 'acilan', n_ac, 'kapanan', n_kap);
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('gorusme', 'select oyun.gorusme_tick()', 1, 0, 140, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, aktif = true;
