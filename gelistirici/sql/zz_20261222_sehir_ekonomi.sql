-- =====================================================================
-- 22.12.2026 · ŞEHİR EKONOMİ MASASI (sehir_eko_*)
-- İstek (Ercan): "Belediye başkanlarına şehrin ekonomisine etki edecek yeni hizmetler, faaliyetler ekle; bunların il
-- ekonomilerine olumlu ve olumsuz etkileri de olsun; yepyeni menüler hazırla, kullanışlı olsun."
--
-- Ne getirir:
--   • Ekonomi POLİTİKALARI (süresiz; başkan durdurana ya da kasa bitene kadar sürer; her gece kasadan gider/gelir yazar).
--   • Ekonomi FAALİYETLERİ (süreli: festival, fuar, zirve; bedeli peşin, bitince bekleme süresi var).
--   • Her kararın olumlu VE olumsuz yanı vardır. Etkiler ilin gerçek ekonomi endekslerine işler (161_il_ekonomisi.sql):
--       talep (NPC müşteri sayısı), alım gücü (harcama), kuruluş (işyeri açma gideri), üretim (fabrika maliyeti),
--       fiyat (yerel raf/toptan fiyat düzeyi) + halk memnuniyeti + hizmet karnesi.
--   • Etkilerin toplamı sınırlıdır (oyun.sehir_eko_ayar.sinir): hiçbir il ekonomisi bu masayla uçurulamaz/batırılamaz.
--   • Bedeller ilin günlük belediye gelirine oranlıdır (İstanbul ile Bayburt aynı parayı ödemez).
--   • Milletvekili talebi: ilin vekilleri başkandan belirli bir kararı ister, diğer vekiller imzalar; başkan kabul/ret eder.
--   • Vitrin: bütün oyuncular illerdeki açık kararları ve etkisini görür (işyeri açacak oyuncu için fırsat listesi).
--
-- Kapatma anahtarı: update oyun.sehir_eko_ayar set aktif = false;  → etkiler anında sıfır sayılır, yeni karar alınamaz.
-- Oyuncu verisini dönüştürmez; iki kez çalıştırmak güvenlidir. oyun.il_endeks işaretli metin yamasıyla genişler
-- (161 yeniden çalışırsa bu dosya da ARDINDAN çalışmalı; sql_birlestir.js sırası bunu sağlar).
-- =====================================================================

-- ---------------------------------------------------------------------
-- A) TABLOLAR
-- ---------------------------------------------------------------------
create table if not exists oyun.sehir_eko_ayar (
  id                smallint primary key default 1 check (id = 1),
  aktif             boolean  not null default true,
  politika_slot     integer  not null default 3 check (politika_slot between 1 and 6),
  faaliyet_slot     integer  not null default 2 check (faaliyet_slot between 1 and 4),
  durdur_bekleme_gun integer not null default 3 check (durdur_bekleme_gun between 0 and 30),
  talep_saat        integer  not null default 72 check (talep_saat between 12 and 240),
  il_acik_talep     integer  not null default 3 check (il_acik_talep between 1 and 10),
  -- Bir ilde bütün kararların toplam etkisi bu aralığın dışına çıkamaz (oran; 0.08 = %8).
  sinir             jsonb    not null default '{"talep":[-0.08,0.08],"alim":[-0.06,0.06],"kurulus":[-0.15,0.10],"uretim":[-0.06,0.05],"fiyat":[-0.03,0.03]}'::jsonb
);
insert into oyun.sehir_eko_ayar(id) values (1) on conflict (id) do nothing;

create table if not exists oyun.sehir_eko_katalog (
  kod         text primary key,
  grup        text not null check (grup in ('politika', 'faaliyet')),
  alan        text not null,
  ad          text not null,
  aciklama    text not null,
  olumlu      text not null,
  olumsuz     text not null,
  acilis      numeric not null default 0 check (acilis >= 0),          -- açılış bedeli: kaç günlük belediye geliri
  gunluk      numeric not null default 0,                              -- her gece: günlük gelirin oranı (+ gider, − gelir)
  sure_gun    integer check (sure_gun is null or sure_gun between 1 and 14),
  bekleme_gun integer not null default 0 check (bekleme_gun between 0 and 60),
  etki        jsonb not null default '{}'::jsonb,                      -- {talep, alim, kurulus, uretim, fiyat} oran
  mem_gun     numeric not null default 0,                              -- her gece halk memnuniyeti
  karne       jsonb not null default '{}'::jsonb,                      -- {alan: puan} karar sürdükçe
  bitis_etki  jsonb not null default '{}'::jsonb,                      -- süresi kendiliğinden dolunca: {gelisim, memnuniyet, karne:{alan:puan}}
  celisen     text[] not null default '{}',
  sira        integer not null default 0,
  aktif       boolean not null default true
);

insert into oyun.sehir_eko_katalog(kod, grup, alan, ad, aciklama, olumlu, olumsuz, acilis, gunluk, sure_gun, bekleme_gun, etki, mem_gun, karne, bitis_etki, celisen, sira) values
-- ---- POLİTİKALAR (süresiz) ----
('esnaf_destek_hatti', 'politika', 'Ticaret', 'Esnafa faizsiz işletme desteği',
 'Belediye, çarşı esnafının kira ve stok yükünü hafifleten faizsiz destek hattı açar.',
 'Müşteri sayısı ve halkın harcaması artar; dükkânlar daha çok satar.',
 'Her gece kasadan pay gider; çarşıda fiyatlar bir miktar yükselir.',
 0.5, 0.06, null, 0, '{"talep":0.03,"alim":0.02,"fiyat":0.005}', 0.03, '{}', '{}', '{}', 10),
('yaya_carsi', 'politika', 'Ticaret', 'Trafiğe kapalı çarşı',
 'Şehir merkezindeki ana cadde araçlara kapatılır, yayalara ve vitrinlere bırakılır.',
 'Çarşıda gezen çoğalır: müşteri sayısı artar, halk memnun olur.',
 'Merkezde kiralar yükselir (işyeri açmak pahalılaşır); ulaşım karnesi düşer.',
 0.6, 0.02, null, 0, '{"talep":0.04,"kurulus":0.04}', 0.10, '{"ulasim":-3}', '{}', '{}', 11),
('ucretsiz_otopark', 'politika', 'Ticaret', 'Çarşıda ücretsiz otopark',
 'Belediye otoparkları alışveriş saatlerinde ücretsiz olur.',
 'Çarşıya gelen artar; müşteri sayısı ve memnuniyet yükselir.',
 'Otopark geliri gider (her gece kasadan düşer); merkezde trafik artar, ulaşım karnesi düşer.',
 0.2, 0.04, null, 0, '{"talep":0.025}', 0.06, '{"ulasim":-2}', '{}', '{isgaliye_zammi}', 12),
('isgaliye_zammi', 'politika', 'Maliye', 'Otopark ve işgaliye zammı',
 'Otopark, masa-sandalye işgaliyesi ve tabela harçlarına zam yapılır.',
 'Belediye kasasına her gece ek gelir girer.',
 'Çarşıya gelen azalır (müşteri sayısı düşer); halk ve esnaf memnuniyeti her gece geriler.',
 0, -0.08, null, 0, '{"talep":-0.03}', -0.15, '{}', '{}', '{ucretsiz_otopark}', 13),
('tasarruf_genelgesi', 'politika', 'Maliye', 'Tasarruf genelgesi',
 'Belediye harcamalarını kısar: temsil, tanıtım ve süsleme giderleri durur.',
 'Kasada her gece para kalır.',
 'Şehir sönükleşir: müşteri sayısı biraz düşer, temizlik ve yeşil alan karnesi geriler, memnuniyet düşer.',
 0, -0.05, null, 0, '{"talep":-0.01}', -0.12, '{"temizlik":-3,"yesil":-2}', '{}', '{}', 14),
('yatirim_ofisi', 'politika', 'Yatırım', 'Tek durak yatırım ofisi',
 'Ruhsat, imar ve altyapı işleri tek masada, birkaç günde bitirilir.',
 'İlde işyeri (fabrika, mağaza, şube) açmanın gideri düşer; şehre yatırımcı çeker.',
 'Ofisin giderleri her gece kasadan ödenir.',
 0.8, 0.05, null, 0, '{"kurulus":-0.08}', 0, '{}', '{}', '{}', 20),
('sanayi_tesviki', 'politika', 'Sanayi', 'Sanayiciye arsa ve altyapı teşviki',
 'Sanayi bölgesinde arsa, elektrik ve su altyapısı belediye desteğiyle verilir.',
 'Fabrikaların üretim maliyeti ve işyeri açma gideri düşer.',
 'Kasaya yük bindirir; çevre baskısı artar (yeşil alan karnesi düşer), halk memnuniyeti her gece biraz geriler.',
 1.0, 0.07, null, 0, '{"uretim":-0.04,"kurulus":-0.06}', -0.08, '{"yesil":-6}', '{}', '{yesil_sehir}', 21),
('yesil_sehir', 'politika', 'Çevre', 'Yeşil şehir kuralları',
 'Emisyon, atık ve gürültü kuralları sıkılaştırılır; denetim artar.',
 'Yeşil alan ve temizlik karnesi yükselir; halk memnuniyeti her gece artar.',
 'Fabrikada üretim maliyeti ve işyeri açma gideri artar.',
 0.3, 0.01, null, 0, '{"uretim":0.03,"kurulus":0.03}', 0.10, '{"yesil":8,"temizlik":3}', '{}', '{sanayi_tesviki}', 22),
('siki_denetim', 'politika', 'Tüketici', 'Sıkı zabıta ve fiyat denetimi',
 'Zabıta ekipleri etiket, gramaj ve fahiş fiyat denetimini sıklaştırır.',
 'Yerel fiyat düzeyi düşer (tüketici lehine); güvenlik karnesi ve memnuniyet artar.',
 'Esnafın kazancı daralır: müşteri sayısı biraz düşer, işyeri açmak zorlaşır.',
 0.2, 0.02, null, 0, '{"fiyat":-0.02,"talep":-0.02,"kurulus":0.02}', 0.12, '{"guvenlik":4}', '{}', '{gece_ekonomisi}', 30),
('gece_ekonomisi', 'politika', 'Ticaret', 'Gece ekonomisi izni',
 'Kafe, lokanta ve mağazalar gece geç saate kadar açık kalabilir.',
 'Satış saatleri uzar: müşteri sayısı ve harcama artar.',
 'Gürültü ve asayiş şikâyeti artar: güvenlik karnesi düşer, memnuniyet her gece geriler.',
 0.2, 0.01, null, 0, '{"talep":0.05,"alim":0.01}', -0.10, '{"guvenlik":-5}', '{}', '{siki_denetim}', 31),
('semt_pazari', 'politika', 'Tüketici', 'Semt pazarları ve üretici tezgâhı',
 'Her mahallede haftalık pazar kurulur; üretici aracısız satar.',
 'Fiyat düzeyi düşer, halkın alım gücü ve memnuniyeti artar.',
 'Market ve mağaza müşterisinin bir kısmı pazara kayar: müşteri sayısı biraz düşer.',
 0.3, 0.02, null, 0, '{"fiyat":-0.015,"alim":0.02,"talep":-0.015}', 0.08, '{}', '{}', '{}', 32),
('turizm_ofisi', 'politika', 'Turizm', 'Turizm ofisi ve tanıtım',
 'Şehir tanıtılır, tur şirketleriyle anlaşma yapılır, karşılama ofisi açılır.',
 'Şehre gelen ziyaretçi artar: müşteri sayısı ve harcama yükselir.',
 'Şehirde fiyatlar artar (pahalılık); halk memnuniyeti her gece biraz geriler; tanıtım her gece kasadan ödenir.',
 0.6, 0.05, null, 0, '{"talep":0.03,"alim":0.03,"fiyat":0.015}', -0.04, '{}', '{}', '{}', 40),
-- ---- FAALİYETLER (süreli) ----
('alisveris_festivali', 'faaliyet', 'Ticaret', 'Alışveriş festivali',
 'Üç gün boyunca çarşı süslenir, konserler ve çekilişler yapılır.',
 'Festival boyunca müşteri sayısı belirgin artar, harcama yükselir.',
 'Bedeli peşin ödenir; festival süresince fiyatlar bir miktar yükselir.',
 1.5, 0, 3, 10, '{"talep":0.08,"alim":0.02,"fiyat":0.01}', 0.15, '{}', '{}', '{}', 50),
('indirim_gunleri', 'faaliyet', 'Ticaret', 'Esnaf indirim günleri',
 'Belediye öncülüğünde iki gün şehir genelinde indirim kampanyası.',
 'Müşteri sayısı artar, halk ucuza alışveriş yapar.',
 'Fiyat düzeyi düşer: satış adedi artsa da ürün başına kazanç azalır.',
 0.6, 0, 2, 7, '{"talep":0.06,"fiyat":-0.03}', 0.20, '{}', '{}', '{}', 51),
('yoresel_fuar', 'faaliyet', 'Tarım', 'Yöresel ürünler ve tarım fuarı',
 'Üretici, kooperatif ve esnaf üç gün fuar alanında buluşur.',
 'Müşteri sayısı ve memnuniyet artar; şehrin tanınırlığı yükselir.',
 'Bedeli peşin ödenir; fuar alanı çevresinde trafik sıkışır (ulaşım karnesi düşer).',
 1.0, 0, 3, 10, '{"talep":0.05,"alim":0.01}', 0.30, '{"ulasim":-2}', '{}', '{}', 52),
('kultur_festivali', 'faaliyet', 'Kültür', 'Kültür ve sanat festivali',
 'Üç gün konser, tiyatro, sergi ve sokak gösterileri.',
 'Halk memnuniyeti her gece belirgin artar; eğitim ve kültür karnesi yükselir; çarşı canlanır.',
 'Pahalı bir faaliyettir; kalabalık yüzünden güvenlik karnesi düşer.',
 1.6, 0, 3, 10, '{"talep":0.04}', 0.50, '{"egitim":4,"guvenlik":-2}', '{}', '{}', 53),
('istihdam_fuari', 'faaliyet', 'İstihdam', 'İstihdam ve kariyer fuarı',
 'İşverenler ve iş arayanlar iki gün aynı çatı altında buluşur.',
 'İşe giren artar: alım gücü ve memnuniyet yükselir.',
 'Bedeli peşin ödenir; etkisi kısa sürer.',
 0.8, 0, 2, 7, '{"alim":0.03}', 0.30, '{}', '{}', '{}', 54),
('yatirimci_zirvesi', 'faaliyet', 'Yatırım', 'Yatırımcı zirvesi',
 'Dört gün boyunca yatırımcılara arsa, ruhsat ve harç kolaylığı sunulur.',
 'Zirve süresince ilde işyeri açma gideri belirgin düşer; yeni şirket ve şube çeker.',
 'Pahalıdır; "para ziyafete gitti" eleştirisiyle memnuniyet her gece biraz geriler.',
 2.0, 0, 4, 14, '{"kurulus":-0.12}', -0.10, '{}', '{}', '{}', 55),
('sanayi_bulusmasi', 'faaliyet', 'Sanayi', 'Sanayi tedarik buluşması',
 'Fabrikalar ile yerel tedarikçiler üç gün eşleştirilir; toplu alım anlaşmaları yapılır.',
 'Buluşma süresince fabrikaların üretim maliyeti düşer.',
 'Bedeli peşin ödenir; yoğun sevkiyat çevreyi yorar (yeşil alan karnesi düşer).',
 1.4, 0, 3, 10, '{"uretim":-0.05}', 0, '{"yesil":-3}', '{}', '{}', 56),
('carsi_yenileme', 'faaliyet', 'Altyapı', 'Çarşıda yol ve kaldırım yenileme',
 'Dört gün süren büyük çalışma: yollar kazılır, kaldırımlar ve aydınlatma yenilenir.',
 'Çalışma bitince şehrin gelişmişliği kalıcı artar, memnuniyet yükselir, ulaşım karnesi 14 gün artar.',
 'Çalışma sürerken çarşı kazı alanıdır: müşteri sayısı düşer, halk her gece söylenir. Yarıda durdurulursa kazanç gelmez.',
 1.8, 0, 4, 14, '{"talep":-0.05}', -0.20, '{"ulasim":-4}', '{"gelisim":0.6,"memnuniyet":1.5,"karne":{"ulasim":6}}', '{alisveris_festivali,indirim_gunleri}', 57)
on conflict (kod) do update set grup = excluded.grup, alan = excluded.alan, ad = excluded.ad, aciklama = excluded.aciklama,
  olumlu = excluded.olumlu, olumsuz = excluded.olumsuz, acilis = excluded.acilis, gunluk = excluded.gunluk, sure_gun = excluded.sure_gun,
  bekleme_gun = excluded.bekleme_gun, etki = excluded.etki, mem_gun = excluded.mem_gun, karne = excluded.karne,
  bitis_etki = excluded.bitis_etki, celisen = excluded.celisen, sira = excluded.sira;

create table if not exists oyun.sehir_eko_talep (
  id          bigint generated by default as identity primary key,
  il_id       smallint not null references oyun.iller(id),
  kod         text not null references oyun.sehir_eko_katalog(kod),
  acan        uuid not null references oyun.profiller(id),
  gerekce     text not null,
  olusturma   timestamptz not null default now(),
  son         timestamptz not null,
  durum       text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'ret', 'suresi_doldu', 'geri_cekildi')),
  yanit       text,
  yanitlayan  uuid references oyun.profiller(id),
  yanit_at    timestamptz
);
create index if not exists sehir_eko_talep_il_idx on oyun.sehir_eko_talep(il_id, durum, id desc);
create index if not exists sehir_eko_talep_acan_idx on oyun.sehir_eko_talep(acan, id desc);
create index if not exists sehir_eko_talep_son_idx on oyun.sehir_eko_talep(son) where durum = 'bekliyor';

create table if not exists oyun.sehir_eko_talep_imza (
  talep_id bigint not null references oyun.sehir_eko_talep(id),
  user_id  uuid not null references oyun.profiller(id),
  zaman    timestamptz not null default now(),
  primary key (talep_id, user_id)
);

create table if not exists oyun.sehir_eko_karar (
  id            bigint generated by default as identity primary key,
  il_id         smallint not null references oyun.iller(id),
  kod           text not null references oyun.sehir_eko_katalog(kod),
  baskan        uuid not null references oyun.profiller(id),
  bas           timestamptz not null default now(),
  bit           timestamptz,                       -- planlanan bitiş (süresiz politikada boş)
  kapanis       timestamptz,
  durum         text not null default 'aktif' check (durum in ('aktif', 'bitti', 'durduruldu', 'kasa')),
  son_gun       date not null,                     -- gecelik işlemin en son yapıldığı gün (TR)
  acilis_bedel  numeric not null default 0,
  toplam        numeric not null default 0,        -- kasadan çıkan (−ise giren) toplam
  talep_id      bigint references oyun.sehir_eko_talep(id)
);
create unique index if not exists sehir_eko_karar_tek on oyun.sehir_eko_karar(il_id, kod) where durum = 'aktif';
create index if not exists sehir_eko_karar_il_idx on oyun.sehir_eko_karar(il_id, id desc);
create index if not exists sehir_eko_karar_bit_idx on oyun.sehir_eko_karar(bit) where durum = 'aktif' and bit is not null;
create index if not exists sehir_eko_karar_gun_idx on oyun.sehir_eko_karar(son_gun) where durum = 'aktif';

-- İlin o anki toplam etkisi (sınırlanmış). oyun.il_endeks tek satır okur.
create table if not exists oyun.sehir_eko_ozet (
  il_id      smallint primary key references oyun.iller(id),
  talep      numeric not null default 0,
  alim       numeric not null default 0,
  kurulus    numeric not null default 0,
  uretim     numeric not null default 0,
  fiyat      numeric not null default 0,
  guncelleme timestamptz not null default now()
);

do $$ declare t text; begin
  foreach t in array array['sehir_eko_ayar', 'sehir_eko_katalog', 'sehir_eko_karar', 'sehir_eko_ozet', 'sehir_eko_talep', 'sehir_eko_talep_imza'] loop
    execute format('alter table oyun.%I enable row level security', t);
    execute format('revoke all on table oyun.%I from public, anon, authenticated', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- B) HESAP YARDIMCILARI
-- ---------------------------------------------------------------------
create or replace function oyun.sehir_eko_acik() returns boolean
language sql stable set search_path = '' as $$
  select coalesce((select a.aktif from oyun.sehir_eko_ayar a where a.id = 1), false)
$$;

-- Bedel: ilin günlük belediye geliri × oran (milyar ₺). Çok küçük illerde taban 5 milyon ₺ gelir sayılır.
create or replace function oyun.sehir_eko_bedel(p_il smallint, p_oran numeric) returns numeric
language sql stable set search_path = '' as $$
  select round(greatest(0.005, coalesce(oyun.il_gelir(p_il), 0)) * p_oran, 6)
$$;

create or replace function oyun.sehir_eko_tr(p timestamptz) returns text
language sql stable set search_path = '' as $$
  select to_char(p at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')
$$;

-- İlin açık kararlarının ham toplamı (sınırlanmamış)
create or replace function oyun.sehir_eko_ham(p_il smallint) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'talep',   coalesce(sum((k.etki ->> 'talep')::numeric), 0),
    'alim',    coalesce(sum((k.etki ->> 'alim')::numeric), 0),
    'kurulus', coalesce(sum((k.etki ->> 'kurulus')::numeric), 0),
    'uretim',  coalesce(sum((k.etki ->> 'uretim')::numeric), 0),
    'fiyat',   coalesce(sum((k.etki ->> 'fiyat')::numeric), 0))
  from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod
  where x.il_id = p_il and x.durum = 'aktif'
$$;

create or replace function oyun.sehir_eko_yenile(p_il smallint) returns void
language plpgsql set search_path = '' as $$
declare h jsonb := oyun.sehir_eko_ham(p_il); s jsonb := (select a.sinir from oyun.sehir_eko_ayar a where a.id = 1); v numeric[]; ad text; i int := 0;
begin
  v := array[0, 0, 0, 0, 0]::numeric[];
  foreach ad in array array['talep', 'alim', 'kurulus', 'uretim', 'fiyat'] loop
    i := i + 1;
    v[i] := round(greatest(coalesce((s -> ad ->> 0)::numeric, -0.05), least(coalesce((s -> ad ->> 1)::numeric, 0.05), coalesce((h ->> ad)::numeric, 0))), 4);
  end loop;
  insert into oyun.sehir_eko_ozet(il_id, talep, alim, kurulus, uretim, fiyat, guncelleme)
  values (p_il, v[1], v[2], v[3], v[4], v[5], now())
  on conflict (il_id) do update set talep = excluded.talep, alim = excluded.alim, kurulus = excluded.kurulus,
    uretim = excluded.uretim, fiyat = excluded.fiyat, guncelleme = excluded.guncelleme;
end $$;

-- Kararın hizmet karnesine etkisi: karar sürdükçe geçerli satırlar
create or replace function oyun.sehir_eko_karne_ac(p_il smallint, k oyun.sehir_eko_katalog, p_bit timestamptz) returns void
language sql set search_path = '' as $$
  insert into oyun.belediye_karne_etki(il_id, alan, puan, kaynak, bitis)
  select p_il, e.key, (e.value)::numeric, 'Ekonomi masası: ' || k.ad, coalesce(p_bit, now() + interval '10 years')
  from jsonb_each_text(k.karne) e
  where exists (select 1 from oyun.belediye_karne_alan a where a.kod = e.key) and (e.value)::numeric <> 0
$$;

create or replace function oyun.sehir_eko_karne_kapat(p_il smallint, k oyun.sehir_eko_katalog, t timestamptz) returns void
language sql set search_path = '' as $$
  update oyun.belediye_karne_etki set bitis = t
   where il_id = p_il and kaynak = 'Ekonomi masası: ' || k.ad and bitis > t
$$;

-- "müşteri +%4 · işyeri açma −%8" gibi kısa metin (haber ve bildirimler için)
create or replace function oyun.sehir_eko_etki_metin(p_etki jsonb) returns text
language sql stable set search_path = '' as $$
  select coalesce(string_agg(x.ad || ' ' || case when x.v > 0 then '+' else '−' end || '%' ||
           replace(rtrim(rtrim(to_char(abs(x.v) * 100, 'FM990.0'), '0'), '.'), '.', ','), ' · ' order by x.sn), '')
  from (values (1, 'müşteri', (p_etki ->> 'talep')::numeric), (2, 'alım gücü', (p_etki ->> 'alim')::numeric),
               (3, 'işyeri açma gideri', (p_etki ->> 'kurulus')::numeric), (4, 'üretim maliyeti', (p_etki ->> 'uretim')::numeric),
               (5, 'fiyat düzeyi', (p_etki ->> 'fiyat')::numeric)) x(sn, ad, v)
  where coalesce(x.v, 0) <> 0
$$;

-- ---------------------------------------------------------------------
-- C) İL ENDEKSİNE BAĞLAMA (oyun.il_endeks işaretli yama; işaret varsa dokunulmaz)
-- ---------------------------------------------------------------------
do $$
declare d text; yeni text;
begin
  select pg_get_functiondef('oyun.il_endeks(smallint)'::regprocedure) into d;
  if position('/* sehir_eko */' in d) > 0 then return; end if;
  if position('declare e oyun.il_ekonomi;' in d) = 0 or position('  ue := 0.80 + 0.20 * km;' in d) = 0 then
    raise exception 'oyun.il_endeks beklenen metinde değil; şehir ekonomi yaması uygulanmadı.';
  end if;
  yeni := replace(d, 'declare e oyun.il_ekonomi;', 'declare e oyun.il_ekonomi; se oyun.sehir_eko_ozet;');
  yeni := replace(yeni, '  ue := 0.80 + 0.20 * km;',
    '  ue := 0.80 + 0.20 * km;' || E'\n' ||
    '  /* sehir_eko */ select s.* into se from oyun.sehir_eko_ozet s where s.il_id = p_il;' || E'\n' ||
    '  if se.il_id is not null and oyun.sehir_eko_acik() then' || E'\n' ||
    '    km := km * (1 + se.kurulus); te := te * (1 + se.talep); ag := ag * (1 + se.alim);' || E'\n' ||
    '    fd := fd * (1 + se.fiyat); ue := ue * (1 + se.uretim);' || E'\n' ||
    '  end if;');
  execute yeni;
end $$;

-- ---------------------------------------------------------------------
-- D) KARAR BAŞLAT / DURDUR (iç işlevler)
-- ---------------------------------------------------------------------
create or replace function oyun.sehir_eko_baslat_ic(p oyun.profiller, m oyun.makamlar, p_kod text, p_talep bigint default null)
returns jsonb language plpgsql set search_path = '' as $$
declare a oyun.sehir_eko_ayar; k oyun.sehir_eko_katalog; t timestamptz := oyun.simdi(); bugun date; v_kasa numeric;
        n int; son record; bedel numeric; gunluk numeric; v_bit timestamptz; v_id bigint; il_ad text; c text;
begin
  select * into a from oyun.sehir_eko_ayar where id = 1;
  if not coalesce(a.aktif, false) then raise exception 'Şehir Ekonomi Masası şu an kapalı.'; end if;
  select * into k from oyun.sehir_eko_katalog where kod = p_kod and aktif;
  if k.kod is null then raise exception 'Bu karar listede yok.'; end if;
  perform pg_advisory_xact_lock(772922, m.il_id::integer);
  bugun := (t at time zone 'Europe/Istanbul')::date;
  select ad into il_ad from oyun.iller where id = m.il_id;
  if exists (select 1 from oyun.sehir_eko_karar x where x.il_id = m.il_id and x.kod = p_kod and x.durum = 'aktif') then
    raise exception '"%" zaten yürürlükte.', k.ad; end if;
  select count(*) into n from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog kk on kk.kod = x.kod
   where x.il_id = m.il_id and x.durum = 'aktif' and kk.grup = k.grup;
  if k.grup = 'politika' and n >= a.politika_slot then
    raise exception 'Aynı anda en çok % politika yürütülebilir. Önce birini durdur.', a.politika_slot; end if;
  if k.grup = 'faaliyet' and n >= a.faaliyet_slot then
    raise exception 'Aynı anda en çok % faaliyet düzenlenebilir. Biri bitince yenisini başlat.', a.faaliyet_slot; end if;
  select kk.ad into c from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog kk on kk.kod = x.kod
   where x.il_id = m.il_id and x.durum = 'aktif' and (x.kod = any(k.celisen) or p_kod = any(kk.celisen)) limit 1;
  if c is not null then raise exception '"%" yürürlükteyken "%" başlatılamaz; ikisi birbiriyle çelişir.', c, k.ad; end if;
  select x.* into son from oyun.sehir_eko_karar x where x.il_id = m.il_id and x.kod = p_kod and x.durum <> 'aktif' order by x.id desc limit 1;
  if son.id is not null then
    if k.grup = 'faaliyet' and son.kapanis + make_interval(days => k.bekleme_gun) > t then
      raise exception '"%" yeniden düzenlenebilmesi için % tarihini beklemelisin.', k.ad, oyun.sehir_eko_tr(son.kapanis + make_interval(days => k.bekleme_gun)); end if;
    if k.grup = 'politika' and son.kapanis + make_interval(days => a.durdur_bekleme_gun) > t then
      raise exception 'Durdurulan politika % gün dolmadan yeniden başlatılamaz. En erken: %.', a.durdur_bekleme_gun, oyun.sehir_eko_tr(son.kapanis + make_interval(days => a.durdur_bekleme_gun)); end if;
  end if;
  gunluk := oyun.sehir_eko_bedel(m.il_id, k.gunluk);
  -- Açılış bedeli + (gider yazan politikada) ilk günün payı peşin alınır. Gelir yazan politikada ilk gelir gece gelir.
  bedel := oyun.sehir_eko_bedel(m.il_id, k.acilis) + greatest(gunluk, 0);
  select d.kasa into v_kasa from oyun.il_durum d where d.il_id = m.il_id for update;
  if coalesce(v_kasa, 0) < bedel then
    raise exception 'Belediye kasası yetersiz. Gerekli: % milyon ₺; kasada: % milyon ₺.', round(bedel * 1000, 1), round(coalesce(v_kasa, 0) * 1000, 1); end if;
  if bedel > 0 then update oyun.il_durum set kasa = kasa - bedel where il_id = m.il_id; end if;
  v_bit := case when k.sure_gun is not null then t + make_interval(days => k.sure_gun) end;
  insert into oyun.sehir_eko_karar(il_id, kod, baskan, bas, bit, durum, son_gun, acilis_bedel, toplam, talep_id)
  values (m.il_id, p_kod, p.id, t, v_bit, 'aktif', bugun, bedel, bedel, p_talep) returning id into v_id;
  perform oyun.sehir_eko_karne_ac(m.il_id, k, v_bit);
  perform oyun.sehir_eko_yenile(m.il_id);
  insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman)
  values (m.il_id, 'ekonomi_masasi', -bedel, k.ad || case when k.grup = 'faaliyet' then ' başladı (' || k.sure_gun || ' gün)' else ' yürürlüğe girdi' end, t);
  perform oyun.olay('belediye', format('%s Belediyesi "%s" kararını aldı%s. Etkisi: %s.', il_ad, k.ad,
    case when p_talep is not null then ' (milletvekillerinin talebiyle)' else '' end,
    coalesce(nullif(oyun.sehir_eko_etki_metin(k.etki), ''), 'halk memnuniyeti ve hizmet karnesi')), m.il_id, p.parti_id, t);
  return jsonb_build_object('tamam', true, 'id', v_id, 'bedel', bedel, 'bit', v_bit);
end $$;

create or replace function oyun.sehir_eko_kapat_ic(p_id bigint, p_durum text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare x oyun.sehir_eko_karar; k oyun.sehir_eko_katalog; e record; il_ad text;
begin
  select * into x from oyun.sehir_eko_karar where id = p_id and durum = 'aktif' for update;
  if x.id is null then return; end if;
  select * into k from oyun.sehir_eko_katalog where kod = x.kod;
  update oyun.sehir_eko_karar set durum = p_durum, kapanis = t where id = x.id;
  perform oyun.sehir_eko_karne_kapat(x.il_id, k, t);
  perform oyun.sehir_eko_yenile(x.il_id);
  select ad into il_ad from oyun.iller where id = x.il_id;
  if p_durum = 'bitti' and k.bitis_etki <> '{}'::jsonb then
    update oyun.il_durum set gelisim = oyun.sinir(gelisim + coalesce((k.bitis_etki ->> 'gelisim')::numeric, 0), 0, 100),
           memnuniyet = oyun.sinir(memnuniyet + coalesce((k.bitis_etki ->> 'memnuniyet')::numeric, 0), 0, 100)
     where il_id = x.il_id;
    insert into oyun.belediye_karne_etki(il_id, alan, puan, kaynak, bitis)
    select x.il_id, j.key, (j.value)::numeric, k.ad || ' (tamamlandı)', t + interval '14 days'
      from jsonb_each_text(coalesce(k.bitis_etki -> 'karne', '{}'::jsonb)) j
     where exists (select 1 from oyun.belediye_karne_alan al where al.kod = j.key);
    perform oyun.olay('belediye', format('%s Belediyesi "%s" çalışmasını tamamladı.', il_ad, k.ad), x.il_id, null, t);
  end if;
  insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman)
  values (x.il_id, 'ekonomi_masasi', 0, k.ad || case p_durum when 'bitti' then ' sona erdi' when 'kasa' then ' kasa yetmediği için durdu' else ' durduruldu' end, t);
end $$;

-- ---------------------------------------------------------------------
-- E) ZAMANLAYICI: süresi dolanlar, gecelik gider/gelir ve memnuniyet, süresi geçen talepler
-- ---------------------------------------------------------------------
create or replace function oyun.sehir_eko_tick() returns jsonb
language plpgsql set search_path = '' as $$
declare t timestamptz := oyun.simdi(); bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
        r record; bedel numeric; v_kasa numeric; bas uuid; n_bit int := 0; n_gun int := 0; n_kasa int := 0; n_talep int := 0;
begin
  if not pg_try_advisory_xact_lock(772931, 1) then return jsonb_build_object('atlandi', true); end if;
  -- 1) Süresi dolan faaliyetler
  for r in select x.id, x.il_id, x.baskan, k.ad from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod
            where x.durum = 'aktif' and x.bit is not null and x.bit <= t order by x.bit limit 200 loop
    begin
      perform oyun.sehir_eko_kapat_ic(r.id, 'bitti', t);
      bas := (select m.user_id from oyun.makamlar m where m.tur = 'bel' and m.il_id = r.il_id and m.bit is null limit 1);
      if bas is not null then perform oyun.bildir(bas, format('Şehir Ekonomi Masası: "%s" sona erdi. Etkileri kalktı; yeniden düzenlemek için bekleme süresi başladı.', r.ad), t); end if;
      n_bit := n_bit + 1;
    exception when others then null;
    end;
  end loop;
  -- 2) Gecelik işlem (gün başına bir kez)
  for r in select x.id, x.il_id, x.kod, k.ad, k.gunluk, k.mem_gun, k.grup from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod
            where x.durum = 'aktif' and x.son_gun < bugun order by x.id limit 400 loop
    begin
      bedel := oyun.sehir_eko_bedel(r.il_id, r.gunluk);
      select d.kasa into v_kasa from oyun.il_durum d where d.il_id = r.il_id for update;
      if bedel > 0 and coalesce(v_kasa, 0) < bedel then
        perform oyun.sehir_eko_kapat_ic(r.id, 'kasa', t);
        bas := (select m.user_id from oyun.makamlar m where m.tur = 'bel' and m.il_id = r.il_id and m.bit is null limit 1);
        if bas is not null then perform oyun.bildir(bas, format('Şehir Ekonomi Masası: belediye kasası yetmediği için "%s" durdu.', r.ad), t); end if;
        n_kasa := n_kasa + 1;
      else
        update oyun.il_durum set kasa = kasa - bedel, memnuniyet = oyun.sinir(memnuniyet + r.mem_gun, 0, 100) where il_id = r.il_id;
        update oyun.sehir_eko_karar set son_gun = bugun, toplam = toplam + bedel where id = r.id;
        if bedel <> 0 then
          insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman)
          values (r.il_id, 'ekonomi_masasi', -bedel, r.ad || case when bedel > 0 then ' · günlük gider' else ' · günlük gelir' end, t);
        end if;
        n_gun := n_gun + 1;
      end if;
    exception when others then null;
    end;
  end loop;
  -- 3) Süresi geçen vekil talepleri
  update oyun.sehir_eko_talep set durum = 'suresi_doldu' where durum = 'bekliyor' and son <= t;
  get diagnostics n_talep = row_count;
  return jsonb_build_object('biten', n_bit, 'gunluk', n_gun, 'kasa', n_kasa, 'talep', n_talep);
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('sehir_eko', 'select oyun.sehir_eko_tick()', 5, 3, 141, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, aktif = true;

-- ---------------------------------------------------------------------
-- F) OYUNCU İŞLEVLERİ — BELEDİYE BAŞKANI
-- ---------------------------------------------------------------------
create or replace function oyun.sehir_eko_talep_json(x oyun.sehir_eko_talep, u uuid) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', x.id, 'il_id', x.il_id, 'kod', x.kod, 'ad', (select k.ad from oyun.sehir_eko_katalog k where k.kod = x.kod),
    'grup', (select k.grup from oyun.sehir_eko_katalog k where k.kod = x.kod),
    'acan', oyun.gk_kimlik(x.acan), 'gerekce', x.gerekce, 'olusturma', x.olusturma, 'son', x.son, 'durum', x.durum,
    'yanit', x.yanit, 'yanit_at', x.yanit_at, 'benim', x.acan = u,
    'imza', (select count(*) from oyun.sehir_eko_talep_imza i where i.talep_id = x.id),
    'imzaladim', exists (select 1 from oyun.sehir_eko_talep_imza i where i.talep_id = x.id and i.user_id = u),
    'imzacilar', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'kisa', pa.kisa, 'renk', pa.renk) order by i.zaman)
                   from oyun.sehir_eko_talep_imza i join oyun.profiller pr on pr.id = i.user_id left join oyun.partiler pa on pa.id = pr.parti_id
                  where i.talep_id = x.id), '[]'::jsonb))
$$;

-- İlin ekonomi görünümü (masa ve vitrin ortak kullanır)
create or replace function oyun.sehir_eko_il_json(p_il smallint, t timestamptz) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('il_id', i.id, 'il', i.ad, 'memnuniyet', round(d.memnuniyet, 1), 'gelisim', round(d.gelisim, 1),
    'endeks', (select jsonb_build_object('talep', e -> 'talep', 'alim', e -> 'alim_gucu', 'kurulus', e -> 'kurulus', 'uretim', e -> 'uretim', 'fiyat', e -> 'fiyat')
                 from (select oyun.il_endeks(i.id) e) q),
    'etki', case when oyun.sehir_eko_acik() then coalesce((select jsonb_build_object('talep', o.talep, 'alim', o.alim, 'kurulus', o.kurulus, 'uretim', o.uretim, 'fiyat', o.fiyat)
                   from oyun.sehir_eko_ozet o where o.il_id = i.id), '{}'::jsonb) else '{}'::jsonb end,
    'ham', oyun.sehir_eko_ham(i.id),
    'baskan', (select jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'kisa', pa.kisa, 'renk', pa.renk)
                 from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id left join oyun.partiler pa on pa.id = pr.parti_id
                where m.tur = 'bel' and m.il_id = i.id and m.bit is null limit 1),
    'kararlar', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kod', x.kod, 'grup', k.grup, 'alan', k.alan, 'ad', k.ad, 'olumlu', k.olumlu, 'olumsuz', k.olumsuz,
                    'etki', k.etki, 'mem_gun', k.mem_gun, 'bas', x.bas, 'bit', x.bit, 'talepli', x.talep_id is not null) order by k.grup desc, x.bas)
                  from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod where x.il_id = i.id and x.durum = 'aktif'), '[]'::jsonb))
  from oyun.iller i join oyun.il_durum d on d.il_id = i.id where i.id = p_il
$$;

create or replace function public.sehir_eko_masa()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi(); a oyun.sehir_eko_ayar; v_gelir numeric; d oyun.il_durum;
begin
  select * into m from oyun.makamlar where user_id = p.id and tur = 'bel' and bit is null limit 1;
  if m.id is null then return jsonb_build_object('baskan', false); end if;
  select * into a from oyun.sehir_eko_ayar where id = 1;
  select * into d from oyun.il_durum where il_id = m.il_id;
  v_gelir := oyun.il_gelir(m.il_id);
  return oyun.sehir_eko_il_json(m.il_id, t) || jsonb_build_object('baskan', true, 'acik', coalesce(a.aktif, false), 'zaman', t,
    'kasa', d.kasa, 'gunluk_gelir', v_gelir, 'gunluk_gider', oyun.il_gider(m.il_id),
    'slot', jsonb_build_object('politika', a.politika_slot, 'faaliyet', a.faaliyet_slot), 'sinir', a.sinir, 'durdur_bekleme_gun', a.durdur_bekleme_gun,
    'karne_ort', oyun.belediye_karne_ort(m.il_id),
    'isyeri', (select count(*) from oyun.eko_isletmeler e where e.il_id = m.il_id) + (select count(*) from oyun.sirket_il_subeleri s where s.il_id = m.il_id)
              + (select count(*) from oyun.meslek_dukkan md where md.il_id = m.il_id and md.aktif),
    'gecelik', coalesce((select sum(oyun.sehir_eko_bedel(m.il_id, k.gunluk)) from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod
                          where x.il_id = m.il_id and x.durum = 'aktif'), 0),
    'gecelik_mem', coalesce((select sum(k.mem_gun) from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog k on k.kod = x.kod
                          where x.il_id = m.il_id and x.durum = 'aktif'), 0),
    'katalog', (select jsonb_agg(jsonb_build_object('kod', k.kod, 'grup', k.grup, 'alan', k.alan, 'ad', k.ad, 'aciklama', k.aciklama, 'olumlu', k.olumlu, 'olumsuz', k.olumsuz,
        'acilis_bedel', oyun.sehir_eko_bedel(m.il_id, k.acilis) + greatest(oyun.sehir_eko_bedel(m.il_id, k.gunluk), 0),
        'gunluk_bedel', oyun.sehir_eko_bedel(m.il_id, k.gunluk), 'sure_gun', k.sure_gun, 'bekleme_gun', k.bekleme_gun,
        'etki', k.etki, 'mem_gun', k.mem_gun, 'karne', k.karne, 'bitis_etki', k.bitis_etki, 'celisen', to_jsonb(k.celisen),
        'karar_id', ak.id, 'bas', ak.bas, 'bit', ak.bit, 'harcanan', ak.toplam,
        'hazir_at', case when ak.id is null and sk.kapanis is not null then
                      sk.kapanis + make_interval(days => case when k.grup = 'faaliyet' then k.bekleme_gun else a.durdur_bekleme_gun end) end,
        'celisen_aktif', (select kk.ad from oyun.sehir_eko_karar x join oyun.sehir_eko_katalog kk on kk.kod = x.kod
                           where x.il_id = m.il_id and x.durum = 'aktif' and (x.kod = any(k.celisen) or k.kod = any(kk.celisen)) limit 1)) order by k.sira)
      from oyun.sehir_eko_katalog k
      left join oyun.sehir_eko_karar ak on ak.il_id = m.il_id and ak.kod = k.kod and ak.durum = 'aktif'
      left join lateral (select x.kapanis from oyun.sehir_eko_karar x where x.il_id = m.il_id and x.kod = k.kod and x.durum <> 'aktif' order by x.id desc limit 1) sk on true
      where k.aktif),
    'gecmis', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'ad', k.ad, 'grup', k.grup, 'bas', x.bas, 'kapanis', x.kapanis, 'durum', x.durum, 'toplam', x.toplam,
                  'baskan', oyun.gorunen_ad(x.baskan)) order by x.id desc)
                from (select * from oyun.sehir_eko_karar z where z.il_id = m.il_id and z.durum <> 'aktif' order by z.id desc limit 15) x
                join oyun.sehir_eko_katalog k on k.kod = x.kod), '[]'::jsonb),
    'talepler', coalesce((select jsonb_agg(oyun.sehir_eko_talep_json(x, p.id) order by x.id desc)
                from (select * from oyun.sehir_eko_talep z where z.il_id = m.il_id and (z.durum = 'bekliyor' or z.olusturma > t - interval '14 days') order by z.id desc limit 20) x), '[]'::jsonb));
end $$;

create or replace function public.sehir_eko_baslat(p_kod text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar := oyun.baskan_zorunlu(p);
begin
  return oyun.sehir_eko_baslat_ic(p, m, p_kod, null);
end $$;

create or replace function public.sehir_eko_durdur(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar := oyun.baskan_zorunlu(p); x oyun.sehir_eko_karar; t timestamptz := oyun.simdi();
begin
  perform pg_advisory_xact_lock(772922, m.il_id::integer);
  select * into x from oyun.sehir_eko_karar where id = p_id and il_id = m.il_id and durum = 'aktif';
  if x.id is null then raise exception 'Bu karar yürürlükte değil.'; end if;
  perform oyun.sehir_eko_kapat_ic(x.id, 'durduruldu', t);
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.sehir_eko_talep_yanit(p_id bigint, p_kabul boolean, p_not text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar := oyun.baskan_zorunlu(p); x oyun.sehir_eko_talep; t timestamptz := oyun.simdi();
        k oyun.sehir_eko_katalog; v_not text; r jsonb; u uuid; il_ad text;
begin
  select * into x from oyun.sehir_eko_talep where id = p_id and il_id = m.il_id for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'Bu talep artık beklemiyor.'; end if;
  select * into k from oyun.sehir_eko_katalog where kod = x.kod;
  select ad into il_ad from oyun.iller where id = m.il_id;
  v_not := oyun.gr_metin(p_not, 300, 'Yanıt', case when p_kabul then 0 else 10 end);
  if p_kabul then r := oyun.sehir_eko_baslat_ic(p, m, x.kod, x.id); end if;
  update oyun.sehir_eko_talep set durum = case when p_kabul then 'kabul' else 'ret' end, yanit = v_not, yanitlayan = p.id, yanit_at = t where id = x.id;
  for u in select x.acan union select i.user_id from oyun.sehir_eko_talep_imza i where i.talep_id = x.id loop
    perform oyun.bildir(u, format('%s Belediye Başkanı "%s" talebinizi %s.%s', il_ad, k.ad,
      case when p_kabul then 'kabul etti; karar yürürlüğe girdi' else 'reddetti' end, case when v_not is not null then ' Yanıt: ' || v_not else '' end), t);
  end loop;
  if not p_kabul then
    perform oyun.olay('belediye', format('%s Belediye Başkanı, milletvekillerinin "%s" talebini reddetti.', il_ad, k.ad), m.il_id, p.parti_id, t);
  end if;
  return jsonb_build_object('tamam', true, 'kabul', p_kabul) || coalesce(r, '{}'::jsonb);
end $$;

-- ---------------------------------------------------------------------
-- G) OYUNCU İŞLEVLERİ — MİLLETVEKİLİ TALEBİ
-- ---------------------------------------------------------------------
create or replace function public.mv_sehir_talep_ac(p_kod text, p_gerekce text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi(); a oyun.sehir_eko_ayar; k oyun.sehir_eko_katalog;
        v_g text; v_id bigint; bas uuid; il_ad text;
begin
  select * into m from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null and il_id is not null limit 1;
  if m.id is null then raise exception 'Bu talebi yalnız görevdeki milletvekilleri, kendi seçim illeri için verebilir.'; end if;
  select * into a from oyun.sehir_eko_ayar where id = 1;
  if not coalesce(a.aktif, false) then raise exception 'Şehir Ekonomi Masası şu an kapalı.'; end if;
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken talep veremezsin.'; end if;
  select * into k from oyun.sehir_eko_katalog where kod = p_kod and aktif;
  if k.kod is null then raise exception 'Bu karar listede yok.'; end if;
  v_g := oyun.gr_metin(p_gerekce, 400, 'Gerekçe', 20);
  perform pg_advisory_xact_lock(772932, m.il_id::integer);
  select mm.user_id into bas from oyun.makamlar mm where mm.tur = 'bel' and mm.il_id = m.il_id and mm.bit is null limit 1;
  if bas is null then raise exception 'İlinde görevde bir belediye başkanı yok; talep verilecek makam boş.'; end if;
  if bas = p.id then raise exception 'Kendi makamına talep veremezsin.'; end if;
  if exists (select 1 from oyun.sehir_eko_karar x where x.il_id = m.il_id and x.kod = p_kod and x.durum = 'aktif') then
    raise exception '"%" ilinde zaten yürürlükte.', k.ad; end if;
  if exists (select 1 from oyun.sehir_eko_talep x where x.il_id = m.il_id and x.kod = p_kod and x.durum = 'bekliyor') then
    raise exception 'Bu karar için bekleyen bir talep zaten var; onu imzalayabilirsin.'; end if;
  if exists (select 1 from oyun.sehir_eko_talep x where x.acan = p.id and x.durum = 'bekliyor') then
    raise exception 'Bekleyen bir talebin var. Yanıtlanmasını bekle ya da geri çek.'; end if;
  if (select count(*) from oyun.sehir_eko_talep x where x.il_id = m.il_id and x.durum = 'bekliyor') >= a.il_acik_talep then
    raise exception 'İlinde bekleyen talep sayısı sınırda (%). Başkan yanıtlayınca yenisini verebilirsin.', a.il_acik_talep; end if;
  if (select count(*) from oyun.sehir_eko_talep x where x.acan = p.id and x.olusturma > t - interval '7 days') >= 3 then
    raise exception 'Bir milletvekili haftada en çok 3 talep verebilir.'; end if;
  select ad into il_ad from oyun.iller where id = m.il_id;
  insert into oyun.sehir_eko_talep(il_id, kod, acan, gerekce, olusturma, son)
  values (m.il_id, p_kod, p.id, v_g, t, t + make_interval(hours => a.talep_saat)) returning id into v_id;
  insert into oyun.sehir_eko_talep_imza(talep_id, user_id, zaman) values (v_id, p.id, t);
  perform oyun.bildir(bas, format('%s Milletvekili %s, belediyeden "%s" kararını talep etti. Şehir Ekonomi Masası › Vekil talepleri.', il_ad, oyun.gorunen_ad(p.id), k.ad), t);
  return jsonb_build_object('tamam', true, 'id', v_id);
end $$;

create or replace function public.mv_sehir_talep_imza(p_id bigint, p_imza boolean default true)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; x oyun.sehir_eko_talep; t timestamptz := oyun.simdi();
begin
  select * into m from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null and il_id is not null limit 1;
  select * into x from oyun.sehir_eko_talep where id = p_id for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'Bu talep artık beklemiyor.'; end if;
  if m.id is null or m.il_id <> x.il_id then raise exception 'Talebi yalnız o ilin milletvekilleri imzalayabilir.'; end if;
  if x.acan = p.id and not p_imza then raise exception 'Talebin sahibisin; imzanı çekmek için talebi geri çek.'; end if;
  if p_imza then
    insert into oyun.sehir_eko_talep_imza(talep_id, user_id, zaman) values (x.id, p.id, t) on conflict do nothing;
  else
    delete from oyun.sehir_eko_talep_imza where talep_id = x.id and user_id = p.id;
  end if;
  return jsonb_build_object('tamam', true, 'imza', (select count(*) from oyun.sehir_eko_talep_imza i where i.talep_id = x.id));
end $$;

create or replace function public.mv_sehir_talep_geri_cek(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.sehir_eko_talep;
begin
  select * into x from oyun.sehir_eko_talep where id = p_id and acan = p.id for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'Geri çekilecek bekleyen talebin yok.'; end if;
  update oyun.sehir_eko_talep set durum = 'geri_cekildi', yanit_at = oyun.simdi() where id = x.id;
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------------
-- H) VİTRİN — herkes görür (yalnız okur)
-- ---------------------------------------------------------------------
create or replace function public.sehir_eko_vitrin(p_il integer default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare uid uuid := auth.uid(); v_il smallint; t timestamptz := oyun.simdi(); mv_il smallint;
begin
  if uid is null then raise exception 'Oturum açmalısın.'; end if;
  v_il := coalesce(p_il::smallint, (select pr.il_id from oyun.profiller pr where pr.id = uid));
  if v_il is null or v_il not between 1 and 81 then raise exception 'Geçersiz il.'; end if;
  select m.il_id into mv_il from oyun.makamlar m where m.user_id = uid and m.tur = 'mv' and m.bit is null limit 1;
  return oyun.sehir_eko_il_json(v_il, t) || jsonb_build_object('acik', oyun.sehir_eko_acik(), 'zaman', t,
    'vekilim', mv_il is not null and mv_il = v_il,
    'talepler', coalesce((select jsonb_agg(oyun.sehir_eko_talep_json(x, uid) order by x.id desc)
                from (select * from oyun.sehir_eko_talep z where z.il_id = v_il and (z.durum = 'bekliyor' or z.olusturma > t - interval '7 days') order by z.id desc limit 10) x), '[]'::jsonb),
    'firsat', case when oyun.sehir_eko_acik() then jsonb_build_object(
      'kurulus', coalesce((select jsonb_agg(jsonb_build_object('il_id', o.il_id, 'il', i.ad, 'oran', o.kurulus) order by o.kurulus)
                   from (select * from oyun.sehir_eko_ozet z where z.kurulus < 0 order by z.kurulus limit 6) o join oyun.iller i on i.id = o.il_id), '[]'::jsonb),
      'talep', coalesce((select jsonb_agg(jsonb_build_object('il_id', o.il_id, 'il', i.ad, 'oran', o.talep) order by o.talep desc)
                   from (select * from oyun.sehir_eko_ozet z where z.talep > 0 order by z.talep desc limit 6) o join oyun.iller i on i.id = o.il_id), '[]'::jsonb),
      'uretim', coalesce((select jsonb_agg(jsonb_build_object('il_id', o.il_id, 'il', i.ad, 'oran', o.uretim) order by o.uretim)
                   from (select * from oyun.sehir_eko_ozet z where z.uretim < 0 order by z.uretim limit 6) o join oyun.iller i on i.id = o.il_id), '[]'::jsonb))
      else '{}'::jsonb end);
end $$;

-- Milletvekili talep penceresi için kısa katalog (bedelsiz; herkes okuyabilir)
create or replace function public.sehir_eko_katalog()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('kod', k.kod, 'grup', k.grup, 'alan', k.alan, 'ad', k.ad, 'aciklama', k.aciklama, 'olumlu', k.olumlu,
           'olumsuz', k.olumsuz, 'sure_gun', k.sure_gun, 'etki', k.etki, 'mem_gun', k.mem_gun) order by k.sira), '[]'::jsonb)
  from oyun.sehir_eko_katalog k where k.aktif and auth.uid() is not null
$$;

-- ---------------------------------------------------------------------
-- I) YETKİLER (159_rpc_yuzey.sql izin listesinde de bu adlar var)
-- ---------------------------------------------------------------------
do $$ declare f text; begin
  foreach f in array array['oyun.sehir_eko_acik()', 'oyun.sehir_eko_bedel(smallint, numeric)', 'oyun.sehir_eko_tr(timestamptz)', 'oyun.sehir_eko_ham(smallint)',
    'oyun.sehir_eko_yenile(smallint)', 'oyun.sehir_eko_karne_ac(smallint, oyun.sehir_eko_katalog, timestamptz)',
    'oyun.sehir_eko_karne_kapat(smallint, oyun.sehir_eko_katalog, timestamptz)', 'oyun.sehir_eko_etki_metin(jsonb)',
    'oyun.sehir_eko_baslat_ic(oyun.profiller, oyun.makamlar, text, bigint)', 'oyun.sehir_eko_kapat_ic(bigint, text, timestamptz)',
    'oyun.sehir_eko_tick()', 'oyun.sehir_eko_talep_json(oyun.sehir_eko_talep, uuid)', 'oyun.sehir_eko_il_json(smallint, timestamptz)'] loop
    execute format('revoke all on function %s from public, anon, authenticated', f);
  end loop;
  foreach f in array array['public.sehir_eko_masa()', 'public.sehir_eko_baslat(text)', 'public.sehir_eko_durdur(bigint)',
    'public.sehir_eko_talep_yanit(bigint, boolean, text)', 'public.mv_sehir_talep_ac(text, text)', 'public.mv_sehir_talep_imza(bigint, boolean)',
    'public.mv_sehir_talep_geri_cek(bigint)', 'public.sehir_eko_vitrin(integer)', 'public.sehir_eko_katalog()'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
