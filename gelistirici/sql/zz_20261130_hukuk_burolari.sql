-- 30.11.2026 — HUKUK BÜROLARI (canlı migration: hukuk_buro_a..e_20261130 + buro_davetle_gecis)
-- İstek (Ercan): avukat yeni dava almak için büroya bağlı olsun; ücret ve başarı primi %80 avukat / %20 büro kasası;
-- şirket/parti davalarında ve istinafta avukat zorunlu (24 saat, sonra Baro); kurumsal danışmanlık; itibar ve sıralama;
-- hepsi Süper Yönetici Portalı'ndan ayarlanır (yp_ayar_katalog 'hukuk.*').
-- Kurallar 1.12.2026 09.01'de portal üzerinden açıldı (oyun.yp_ayar_gecmis). Bu dosya AYARLARA DOKUNMAZ:
--   hukuk_ayar satırı yalnız yoksa varsayılanla (bütün anahtarlar kapalı) oluşturulur; canlı ayarlar korunur.
-- Depo sürümünde canlıdan iki fark var (canlı migration dosyaları migrations/20261130_*.sql altında birebir duruyor):
--   1) B'deki "adli_yardim_haftalik = 50" geçiş satırı çıkarıldı (yeniden çalıştırmada canlı ayarı ezmesin).
--   2) Her oyun.fn_yama çağrısı kendi bloğunda: hedef işlev beklenen metni içermezse kurulum durmaz, uyarı yazılır.
-- Tekrar çalıştırılabilir: yamalar işaretlidir (/* hukuk_buro */, /* kasa_duzeltme */, /* sade */), tablolar "if not exists".


-- ============ A · tablolar, ayarlar, yardımcılar ============
-- Hukuk büroları ve avukatlık sistemi geliştirmesi · A: tablolar, ayarlar, yardımcılar
-- Bütün anahtarlar KAPALI gelir: bu dosya tek başına hiçbir oyuncu davranışını değiştirmez.

create table if not exists oyun.hukuk_ayar(
  id smallint primary key default 1 check (id = 1),
  buro_zorunlu boolean not null default false,
  buro_zorunlu_bas timestamptz,
  gecis_saat integer not null default 72 check (gecis_saat between 0 and 720),
  buro_kurulus_ucret numeric not null default 250000 check (buro_kurulus_ucret >= 0 and buro_kurulus_ucret < 1000000000000),
  pay_acik boolean not null default false,
  pay_bas timestamptz,
  buro_pay_yuzde numeric not null default 20 check (buro_pay_yuzde between 0 and 50),
  kasa_otomatik_aktar boolean not null default false,
  kurum_avukat_zorunlu boolean not null default false,
  kurum_zorunlu_bas timestamptz,
  zorunlu_sirket boolean not null default true,
  zorunlu_parti boolean not null default true,
  zorunlu_dernek boolean not null default false,
  zorunlu_gazete boolean not null default false,
  istinaf_avukat_zorunlu boolean not null default false,
  istinaf_zorunlu_bas timestamptz,
  avukat_bulma_saat integer not null default 24 check (avukat_bulma_saat between 1 and 168),
  adli_yardim_banka_dahil boolean not null default false,
  adli_yardim_haftalik integer not null default 3 check (adli_yardim_haftalik between 1 and 50),
  danismanlik_acik boolean not null default false,
  danismanlik_gunluk_tavan numeric not null default 50000 check (danismanlik_gunluk_tavan >= 0 and danismanlik_gunluk_tavan < 1000000000000),
  itibar_taban numeric not null default 50 check (itibar_taban between 0 and 1000),
  itibar_kazanma numeric not null default 6 check (itibar_kazanma between 0 and 100),
  itibar_kaybetme numeric not null default 3 check (itibar_kaybetme between 0 and 100),
  itibar_tamamlama numeric not null default 1 check (itibar_tamamlama between 0 and 100),
  itibar_istinaf numeric not null default 4 check (itibar_istinaf between 0 and 100),
  itibar_danismanlik numeric not null default 3 check (itibar_danismanlik between 0 and 100),
  itibar_avukat numeric not null default 1 check (itibar_avukat between 0 and 100),
  itibar_disiplin numeric not null default 8 check (itibar_disiplin between 0 and 100),
  guncelleme timestamptz not null default now()
);
insert into oyun.hukuk_ayar(id) values (1) on conflict (id) do nothing;
alter table oyun.hukuk_ayar enable row level security;

-- Büro kasası ve mali işlem geçmişi
alter table oyun.hukuk_burolari add column if not exists kasa numeric not null default 0 check (kasa >= 0 and kasa < 'Infinity');
alter table oyun.hukuk_burolari add column if not exists toplam_gelir numeric not null default 0 check (toplam_gelir >= 0 and toplam_gelir < 'Infinity');
alter table oyun.hukuk_burolari add column if not exists kapanis timestamptz;

create table if not exists oyun.hukuk_buro_hareket(
  id bigint generated always as identity primary key,
  buro_id bigint not null references oyun.hukuk_burolari(id),
  zaman timestamptz not null default now(),
  tutar numeric not null check (tutar > '-Infinity' and tutar < 'Infinity'),
  tur text not null check (tur in ('pay','prim_payi','danismanlik','sahip_cekim','prim_odeme','otomatik_aktarim','kapanis','iade')),
  aciklama text not null default '',
  avukat_id uuid references oyun.profiller(id),
  dava_id bigint,
  sozlesme_id bigint,
  bakiye numeric not null
);
create index if not exists hukuk_buro_hareket_buro on oyun.hukuk_buro_hareket(buro_id, id desc);
create index if not exists hukuk_buro_hareket_avukat on oyun.hukuk_buro_hareket(avukat_id) where avukat_id is not null;
alter table oyun.hukuk_buro_hareket enable row level security;

-- Vekâlette büro kaydı (sözleşme anındaki büro ve pay oranı; geriye dönük değişmez)
alter table oyun.avukat_vekaletleri add column if not exists buro_id bigint references oyun.hukuk_burolari(id);
alter table oyun.avukat_vekaletleri add column if not exists buro_pay numeric not null default 0 check (buro_pay between 0 and 50);
alter table oyun.avukat_vekaletleri add column if not exists kaynak text;
alter table oyun.avukat_vekaletleri add column if not exists sozlesme_id bigint;
create index if not exists avukat_vekaletleri_buro on oyun.avukat_vekaletleri(buro_id) where buro_id is not null;

-- Kurumsal hukuk danışmanlığı sözleşmeleri
create table if not exists oyun.hukuk_danismanlik(
  id bigint generated always as identity primary key,
  buro_id bigint not null references oyun.hukuk_burolari(id),
  kurum_tur text not null check (kurum_tur in ('sirket','parti')),
  kurum_id bigint not null,
  kurum_ad text not null,
  gun integer not null check (gun in (7,15,30)),
  ucret numeric not null check (ucret >= 0 and ucret < 1000000000000),
  aciklama text not null default '',
  durum text not null default 'teklif' check (durum in ('teklif','aktif','ret','iptal','bitti')),
  teklif_eden uuid not null references oyun.profiller(id),
  karar_veren uuid references oyun.profiller(id),
  olusturma timestamptz not null default now(),
  bas timestamptz,
  bit timestamptz
);
create index if not exists hukuk_danismanlik_buro on oyun.hukuk_danismanlik(buro_id, id desc);
create index if not exists hukuk_danismanlik_kurum on oyun.hukuk_danismanlik(kurum_tur, kurum_id, id desc);
create unique index if not exists hukuk_danismanlik_tek_aktif on oyun.hukuk_danismanlik(kurum_tur, kurum_id) where durum = 'aktif';
create unique index if not exists hukuk_danismanlik_tek_teklif on oyun.hukuk_danismanlik(buro_id, kurum_tur, kurum_id) where durum = 'teklif';
alter table oyun.hukuk_danismanlik enable row level security;

-- Sözleşme kapsamında dava görevlendirmeleri (büro sahibi teklif eder, avukat kabul eder, gerekirse müvekkil onaylar)
create table if not exists oyun.hukuk_gorevlendirme(
  id bigint generated always as identity primary key,
  sozlesme_id bigint not null references oyun.hukuk_danismanlik(id),
  dava_id bigint not null references oyun.adliye_davalar(id),
  taraf text not null check (taraf in ('davaci','davali')),
  avukat_id uuid not null references oyun.profiller(id),
  durum text not null default 'avukat_bekliyor' check (durum in ('avukat_bekliyor','muvekkil_bekliyor','atandi','ret','iptal')),
  olusturma timestamptz not null default now(),
  karar_at timestamptz
);
create unique index if not exists hukuk_gorevlendirme_tek on oyun.hukuk_gorevlendirme(dava_id, taraf) where durum in ('avukat_bekliyor','muvekkil_bekliyor');
create index if not exists hukuk_gorevlendirme_avukat on oyun.hukuk_gorevlendirme(avukat_id, id desc);
create index if not exists hukuk_gorevlendirme_sozlesme on oyun.hukuk_gorevlendirme(sozlesme_id);
alter table oyun.hukuk_gorevlendirme enable row level security;

-- İtibar ve sıralama önbelleği (toplu hesap; oyuncu isteğinde yeniden hesaplanmaz)
create table if not exists oyun.hukuk_buro_itibar(
  buro_id bigint primary key references oyun.hukuk_burolari(id),
  puan numeric not null default 0,
  kazanilan integer not null default 0,
  kaybedilen integer not null default 0,
  tamamlanan integer not null default 0,
  istinaf_basari integer not null default 0,
  danismanlik_tamam integer not null default 0,
  danismanlik_aktif integer not null default 0,
  aktif_avukat integer not null default 0,
  disiplin integer not null default 0,
  hesap_at timestamptz not null default now()
);
alter table oyun.hukuk_buro_itibar enable row level security;
create table if not exists oyun.hukuk_avukat_karne(
  avukat_id uuid primary key references oyun.profiller(id),
  tamamlanan integer not null default 0,
  kazanilan integer not null default 0,
  puan numeric not null default 0,
  hesap_at timestamptz not null default now()
);
alter table oyun.hukuk_avukat_karne enable row level security;

-- Zorunlu temsil izleme (bildirim ve otomatik baro talebi yalnız bir kez)
create table if not exists oyun.hukuk_zorunlu_izle(
  dava_id bigint not null references oyun.adliye_davalar(id) on delete cascade,
  taraf text not null check (taraf in ('davaci','davali')),
  asama text not null check (asama in ('ilk','istinaf')),
  bildirim_at timestamptz not null default now(),
  talep_at timestamptz,
  primary key (dava_id, taraf, asama)
);
alter table oyun.hukuk_zorunlu_izle enable row level security;
alter table oyun.baro_adli_yardim add column if not exists zorunlu boolean not null default false;

-- ---------- yardımcılar ----------
create or replace function oyun.avukat_aktif_buro(u uuid) returns bigint
language sql stable set search_path to '' as $$
  select y.buro_id from oyun.hukuk_buro_uyeleri y join oyun.hukuk_burolari b on b.id = y.buro_id and b.aktif
   where y.avukat_id = u and y.durum = 'aktif' limit 1
$$;

create or replace function oyun.avukat_buro_engel(u uuid) returns text
language sql stable set search_path to '' as $$
  select case when a.buro_zorunlu and a.buro_zorunlu_bas is not null and oyun.simdi() >= a.buro_zorunlu_bas
                   and oyun.avukat_aktif_buro(u) is null
    then format('Yeni dava alabilmek için aktif bir hukuk bürosuna bağlı olmalısın. Kendi büronu aç (Adliye › Hukuk bürosu işlemleri, kuruluş %s ₺) ya da bir büronun davetini kabul et. Devam eden davaların ve Baro görevlendirmelerin bundan etkilenmez.', oyun.tl(a.buro_kurulus_ucret)) end
  from oyun.hukuk_ayar a where a.id = 1
$$;

create or replace function oyun.buro_kasa_islem(p_buro bigint, p_tutar numeric, p_tur text, p_aciklama text,
  p_avukat uuid default null, p_dava bigint default null, p_sozlesme bigint default null) returns numeric
language plpgsql set search_path to '' as $$
declare t numeric; b numeric;
begin
  if p_tutar is null or p_tutar = 'NaN'::numeric or p_tutar = 'Infinity'::numeric or p_tutar = '-Infinity'::numeric then
    raise exception 'Geçersiz tutar.'; end if;
  t := round(p_tutar);
  if t = 0 then return null; end if;
  update oyun.hukuk_burolari set kasa = kasa + t,
         toplam_gelir = toplam_gelir + case when t > 0 and p_tur in ('pay','prim_payi','danismanlik') then t else 0 end
   where id = p_buro and kasa + t >= 0 returning kasa into b;
  if not found then raise exception 'Büro kasasında yeterli para yok.'; end if;
  insert into oyun.hukuk_buro_hareket(buro_id, zaman, tutar, tur, aciklama, avukat_id, dava_id, sozlesme_id, bakiye)
  values (p_buro, oyun.simdi(), t, p_tur, left(coalesce(p_aciklama,''), 300), p_avukat, p_dava, p_sozlesme, b);
  return b;
end $$;

-- Avukatlık ücretini / primi avukat ve büro arasında böler. Dönen değer: büro payı.
-- p_oran verilirse (vekâletteki kayıtlı oran) o kullanılır; verilmezse sözleşme zamanı pay başlangıcından sonraysa güncel oran.
create or replace function oyun.avukat_ucret_dagit(p_avukat uuid, p_tutar numeric, p_dava bigint, p_aciklama text, t timestamptz,
  p_sozlesme timestamptz default null, p_buro bigint default null, p_oran numeric default null, p_tur text default 'pay') returns numeric
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; b bigint := p_buro; oran numeric := p_oran; pay numeric := 0; tutar numeric := round(p_tutar);
begin
  if tutar is null or tutar <= 0 then return 0; end if;
  if oran is null then
    select * into a from oyun.hukuk_ayar where id = 1;
    if a.pay_acik and a.pay_bas is not null and coalesce(p_sozlesme, t) >= a.pay_bas then
      b := oyun.avukat_aktif_buro(p_avukat); oran := a.buro_pay_yuzde;
    end if;
  end if;
  if b is not null and coalesce(oran, 0) > 0 and exists (select 1 from oyun.hukuk_burolari where id = b and aktif) then
    pay := least(tutar, round(tutar * oran / 100));
  end if;
  if tutar - pay > 0 then
    perform oyun.para_islem(p_avukat, tutar - pay, 'adliye',
      p_aciklama || case when pay > 0 then format(' (büro payı %%%s düşüldü)', trim_scale(oran)) else '' end, t);
  end if;
  if pay > 0 then perform oyun.buro_kasa_islem(b, pay, p_tur, p_aciklama, p_avukat, p_dava, null); end if;
  return pay;
end $$;

create or replace function oyun.avukat_prim_aktar2(u uuid, a uuid, istenen numeric, p_dava bigint, t timestamptz, p_vekalet bigint) returns numeric
language plpgsql set search_path to '' as $$
declare var numeric; tutar numeric; v_buro bigint; v_pay numeric;
begin
  if u = a or istenen is null or istenen <= 0 then return 0; end if;
  perform oyun.cuzdanim(u);
  select para into var from oyun.cuzdan where user_id = u for update;
  tutar := least(greatest(0, coalesce(var, 0)), round(istenen));
  if tutar > 0 then
    select buro_id, buro_pay into v_buro, v_pay from oyun.avukat_vekaletleri where id = p_vekalet;
    perform oyun.para_islem(u, -tutar, 'adliye', 'Dava #' || p_dava || ' kazanma primi', t);
    perform oyun.avukat_ucret_dagit(a, tutar, p_dava, 'Dava #' || p_dava || ' kazanma primi', t, null, v_buro, coalesce(v_pay, 0), 'prim_payi');
  end if;
  return tutar;
end $$;

create or replace function oyun.tg_avukat_vekalet_buro() returns trigger
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; tk timestamptz;
begin
  begin
    if new.kaynak is null then new.kaynak := nullif(current_setting('oyun.vekalet_kaynak', true), ''); end if;
    if new.buro_id is null then new.buro_id := oyun.avukat_aktif_buro(new.avukat_id); end if;
    if new.buro_id is not null and coalesce(new.kaynak, '') not in ('baro','danismanlik') then
      select * into a from oyun.hukuk_ayar where id = 1;
      select olusturma into tk from oyun.avukat_teklifleri where id = new.teklif_id;
      if a.pay_acik and a.pay_bas is not null and coalesce(tk, oyun.simdi()) >= a.pay_bas then new.buro_pay := a.buro_pay_yuzde; end if;
    end if;
  exception when others then
    raise warning 'tg_avukat_vekalet_buro: %', sqlerrm;   -- büro kaydı yazılamazsa vekâlet yine kurulur
  end;
  return new;
end $$;
drop trigger if exists avukat_vekalet_buro on oyun.avukat_vekaletleri;
create trigger avukat_vekalet_buro before insert on oyun.avukat_vekaletleri for each row execute function oyun.tg_avukat_vekalet_buro();

-- Zorunlu temsil: yalnız anahtar açıldıktan SONRA açılan davalarda, kurum tarafı için
create or replace function oyun.dava_taraf_zorunlu(d oyun.adliye_davalar, p_taraf text) returns boolean
language sql stable set search_path to '' as $$
  select coalesce((select a.kurum_avukat_zorunlu and a.kurum_zorunlu_bas is not null and d.acilis >= a.kurum_zorunlu_bas and
    case when p_taraf = 'davali' then (d.davali_parti is not null and a.zorunlu_parti)
           or (d.davali_kurum_tur = 'sirket' and a.zorunlu_sirket) or (d.davali_kurum_tur = 'dernek' and a.zorunlu_dernek)
           or (d.davali_kurum_tur = 'gazete' and a.zorunlu_gazete)
         when p_taraf = 'davaci' then (d.davaci_parti is not null and a.zorunlu_parti)
         else false end
   from oyun.hukuk_ayar a where a.id = 1), false)
$$;
create or replace function oyun.dava_istinaf_zorunlu(d oyun.adliye_davalar) returns boolean
language sql stable set search_path to '' as $$
  select coalesce((select a.istinaf_avukat_zorunlu and a.istinaf_zorunlu_bas is not null and d.acilis >= a.istinaf_zorunlu_bas
   from oyun.hukuk_ayar a where a.id = 1), false)
$$;

-- Anahtar açılınca başlangıç anını kaydet (geriye dönük uygulanmaması için) ve ilgililere haber ver
create or replace function oyun.tg_hukuk_ayar_once() returns trigger
language plpgsql set search_path to '' as $$
declare t timestamptz := oyun.simdi();
begin
  if new.buro_zorunlu and not old.buro_zorunlu then new.buro_zorunlu_bas := t + make_interval(hours => new.gecis_saat);
  elsif not new.buro_zorunlu then new.buro_zorunlu_bas := null; end if;
  if new.pay_acik and not old.pay_acik then new.pay_bas := t; elsif not new.pay_acik then new.pay_bas := null; end if;
  if new.kurum_avukat_zorunlu and not old.kurum_avukat_zorunlu then new.kurum_zorunlu_bas := t;
  elsif not new.kurum_avukat_zorunlu then new.kurum_zorunlu_bas := null; end if;
  if new.istinaf_avukat_zorunlu and not old.istinaf_avukat_zorunlu then new.istinaf_zorunlu_bas := t;
  elsif not new.istinaf_avukat_zorunlu then new.istinaf_zorunlu_bas := null; end if;
  return new;
end $$;
drop trigger if exists hukuk_ayar_once on oyun.hukuk_ayar;
create trigger hukuk_ayar_once before update on oyun.hukuk_ayar for each row execute function oyun.tg_hukuk_ayar_once();

create or replace function oyun.tg_hukuk_ayar_sonra() returns trigger
language plpgsql set search_path to '' as $$
declare t timestamptz := oyun.simdi();
begin
  begin
    if new.buro_zorunlu and not old.buro_zorunlu then
      perform oyun.bildir(r.user_id, format('Avukatlık kuralı değişti: %s tarihinden itibaren yeni dava alabilmek için bir hukuk bürosuna bağlı olman gerekiyor. Kendi büronu açabilir (Adliye › Hukuk bürosu işlemleri) ya da bir büronun davetini kabul edebilirsin. Devam eden davaların, ruhsatın ve Baro görevlendirmelerin etkilenmez.',
          to_char(new.buro_zorunlu_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), t)
        from oyun.avukat_ruhsat r where r.durum = 'aktif' and oyun.avukat_aktif_buro(r.user_id) is null;
    end if;
    if new.pay_acik and not old.pay_acik then
      perform oyun.bildir(r.user_id, format('Hukuk büroları artık gelir paylaşıyor: bugünden sonra vereceğin tekliflerden doğan avukatlık ücreti ve başarı priminin %%%s''i bağlı olduğun büronun kasasına, kalanı sana yatar. Bugüne kadar verdiğin teklifler ve süren vekâletlerin eski şartlarla devam eder.', trim_scale(new.buro_pay_yuzde)), t)
        from oyun.avukat_ruhsat r where r.durum = 'aktif';
    end if;
  exception when others then raise warning 'tg_hukuk_ayar_sonra: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists hukuk_ayar_sonra on oyun.hukuk_ayar;
create trigger hukuk_ayar_sonra after update on oyun.hukuk_ayar for each row execute function oyun.tg_hukuk_ayar_sonra();

-- Geçmiş vekâletlerin büro kaydı: yalnız vekâlet kurulurken avukat o büronun üyesiyse (itibar hesabı için; para etkisi yok)
update oyun.avukat_vekaletleri v set buro_id = y.buro_id
  from oyun.hukuk_buro_uyeleri y join oyun.hukuk_burolari b on b.id = y.buro_id and b.aktif
 where v.buro_id is null and y.avukat_id = v.avukat_id and y.durum = 'aktif' and y.tarih <= v.tarih;

-- Süper Yönetici Portalı: ayarlar kataloğu (yetki denetimi portalın kendi RPC'lerinde)
insert into oyun.yp_ayar_katalog(anahtar, tablo, sutun, satir, grup, baslik, aciklama, tur, birim, en_az, en_cok, risk, etki, sira) values
 ('hukuk.buro_zorunlu','oyun.hukuk_ayar','buro_zorunlu',null,'diger','Avukatlar büroya bağlı çalışsın','Açıkken bürosuz avukat yeni dava alamaz (ruhsatı ve süren davaları etkilenmez; Baro görevlendirmeleri muaftır). Açıldığı anda geçiş süresi işlemeye başlar.','evet_hayir',null,null,null,'yuksek','Geçiş süresi dolunca.',60),
 ('hukuk.gecis_saat','oyun.hukuk_ayar','gecis_saat',null,'diger','Büro zorunluluğu geçiş süresi','Zorunluluk açıldıktan sonra bürosuz avukatlara tanınan süre. Anahtarı açmadan ÖNCE ayarla.','tamsayi','saat',0,720,'orta','Zorunluluk bir sonraki açılışında.',61),
 ('hukuk.buro_kurulus_ucret','oyun.hukuk_ayar','buro_kurulus_ucret',null,'diger','Hukuk bürosu kuruluş ücreti','Yeni büro açarken ödenen bedel.','para','₺',0,100000000,'orta','Yeni açılan bürolarda.',62),
 ('hukuk.pay_acik','oyun.hukuk_ayar','pay_acik',null,'diger','Büro gelir payı uygulansın','Açıkken, açıldıktan sonra verilen tekliflerden doğan avukatlık ücreti ve başarı primi avukat ile bürosu arasında bölünür. Eski sözleşmeler değişmez.','evet_hayir',null,null,null,'yuksek','Açıldıktan sonra verilen tekliflerde.',63),
 ('hukuk.buro_pay_yuzde','oyun.hukuk_ayar','buro_pay_yuzde',null,'diger','Büro gelir payı oranı','Büro kasasına giden pay. Avukatın payı = 100 − bu oran (ör. 20 → avukat %80, büro %20).','yuzde','%',0,50,'yuksek','Yeni vekâlet sözleşmelerinde.',64),
 ('hukuk.kasa_otomatik_aktar','oyun.hukuk_ayar','kasa_otomatik_aktar',null,'diger','Büro kasası sahibine kendiliğinden aktarılsın','Açıkken büro kasasında biriken para yarım saatte bir büro sahibinin cüzdanına aktarılır (kasa ekranı olmayan eski uygulamalar için). Kapalıyken sahip kasadan kendisi çeker.','evet_hayir',null,null,null,'orta','Bir sonraki yarım saatlik turda.',65),
 ('hukuk.kurum_avukat_zorunlu','oyun.hukuk_ayar','kurum_avukat_zorunlu',null,'diger','Kurum davalarında avukat zorunlu','Açıkken aşağıda seçili kurum türlerinin taraf olduğu YENİ davalarda kurum kendi beyanını veremez; avukatla temsil edilir. Bireysel oyuncular etkilenmez.','evet_hayir',null,null,null,'yuksek','Açıldıktan sonra açılan davalarda.',66),
 ('hukuk.zorunlu_sirket','oyun.hukuk_ayar','zorunlu_sirket',null,'diger','Zorunlu avukat: şirketler','Şirketlerin taraf olduğu davalar.','evet_hayir',null,null,null,'orta','Yeni davalarda.',67),
 ('hukuk.zorunlu_parti','oyun.hukuk_ayar','zorunlu_parti',null,'diger','Zorunlu avukat: siyasi partiler','Siyasi partilerin taraf olduğu davalar.','evet_hayir',null,null,null,'orta','Yeni davalarda.',68),
 ('hukuk.zorunlu_dernek','oyun.hukuk_ayar','zorunlu_dernek',null,'diger','Zorunlu avukat: dernekler','Derneklerin davalı olduğu davalar.','evet_hayir',null,null,null,'orta','Yeni davalarda.',69),
 ('hukuk.zorunlu_gazete','oyun.hukuk_ayar','zorunlu_gazete',null,'diger','Zorunlu avukat: gazeteler','Gazetelerin davalı olduğu davalar.','evet_hayir',null,null,null,'orta','Yeni davalarda.',70),
 ('hukuk.istinaf_avukat_zorunlu','oyun.hukuk_ayar','istinaf_avukat_zorunlu',null,'diger','İstinaf başvurusunda avukat zorunlu','Açıkken istinafa yalnız kaybeden tarafın avukatı başvurabilir. Ödeme gücü olmayan oyuncu Baro''dan avukat ister.','evet_hayir',null,null,null,'yuksek','Açıldıktan sonra açılan davalarda.',71),
 ('hukuk.avukat_bulma_saat','oyun.hukuk_ayar','avukat_bulma_saat',null,'diger','Avukat bulma süresi','Avukat zorunlu olan tarafa tanınan süre; bu kadar süre ilgili süreye eklenir, dolunca Baro görevlendirmesi kendiliğinden başlar.','tamsayi','saat',1,168,'orta','Yeni davalarda.',72),
 ('hukuk.adli_yardim_banka_dahil','oyun.hukuk_ayar','adli_yardim_banka_dahil',null,'diger','Adli yardımda banka parası da sayılsın','Açıkken ücretsiz avukat uygunluğunda cüzdanla birlikte banka hesapları da hesaba katılır (parayı bankaya saklayıp ücretsiz avukat almayı önler).','evet_hayir',null,null,null,'orta','Yeni taleplerde.',73),
 ('hukuk.adli_yardim_haftalik','oyun.hukuk_ayar','adli_yardim_haftalik',null,'diger','Haftalık ücretsiz avukat talebi sınırı','Bir oyuncunun 7 günde yapabileceği ücretsiz Baro avukatı talebi (zorunlu müdafilik hariç).','tamsayi','talep',1,50,'dusuk','Yeni taleplerde.',74),
 ('hukuk.adli_yardim_sinir','oyun.baro','adli_yardim_sinir',null,'diger','Adli yardım varlık sınırı','Parası bu tutarın altında olan bireysel oyuncu ücretsiz avukat alır.','para','₺',0,100000000,'orta','Yeni taleplerde.',75),
 ('hukuk.adli_yardim_ucret','oyun.baro','adli_yardim_ucret',null,'diger','Baro görevlendirme ücreti','Baro tarifesi: ücretli görevlendirmede müvekkilden, adli yardımda baro kasasından avukata ödenir.','para','₺',0,10000000,'orta','Yeni görevlendirmelerde.',76),
 ('hukuk.danismanlik_acik','oyun.hukuk_ayar','danismanlik_acik',null,'diger','Kurumsal hukuk danışmanlığı açık','Bürolar şirket ve partilere 7/15/30 günlük danışmanlık sözleşmesi teklif edebilir. Ekranı olan uygulama sürümü yayımlanınca aç.','evet_hayir',null,null,null,'yuksek','Hemen.',77),
 ('hukuk.danismanlik_gunluk_tavan','oyun.hukuk_ayar','danismanlik_gunluk_tavan',null,'diger','Danışmanlık ücreti günlük tavanı','Sözleşme bedeli gün başına bu tutarı aşamaz (kurum kasasını boşaltma hilesine karşı). 0 = sınırsız.','para','₺',0,100000000,'yuksek','Yeni tekliflerde.',78),
 ('hukuk.itibar_taban','oyun.hukuk_ayar','itibar_taban',null,'diger','İtibar: başlangıç puanı','Her büronun başladığı itibar puanı.','sayi','puan',0,1000,'dusuk','Bir sonraki toplu hesapta.',80),
 ('hukuk.itibar_kazanma','oyun.hukuk_ayar','itibar_kazanma',null,'diger','İtibar: kazanılan dava','Kesinleşen her kazanılmış dava için eklenen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',81),
 ('hukuk.itibar_kaybetme','oyun.hukuk_ayar','itibar_kaybetme',null,'diger','İtibar: kaybedilen dava','Kesinleşen her kaybedilmiş dava için düşülen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',82),
 ('hukuk.itibar_tamamlama','oyun.hukuk_ayar','itibar_tamamlama',null,'diger','İtibar: tamamlanan dava','Sonucu ne olursa olsun kesinleşen her dava için eklenen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',83),
 ('hukuk.itibar_istinaf','oyun.hukuk_ayar','itibar_istinaf',null,'diger','İtibar: başarılı istinaf','Kararı bozduran her istinaf başvurusu için eklenen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',84),
 ('hukuk.itibar_danismanlik','oyun.hukuk_ayar','itibar_danismanlik',null,'diger','İtibar: tamamlanan danışmanlık','Süresi dolarak tamamlanan her danışmanlık sözleşmesi için eklenen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',85),
 ('hukuk.itibar_avukat','oyun.hukuk_ayar','itibar_avukat',null,'diger','İtibar: aktif avukat','Bürodaki çalışabilir her avukat için eklenen puan (en çok 10 avukat sayılır).','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',86),
 ('hukuk.itibar_disiplin','oyun.hukuk_ayar','itibar_disiplin',null,'diger','İtibar: disiplin cezası','Büro avukatlarının kesinleşmiş her Baro disiplin cezası için düşülen puan.','sayi','puan',0,100,'dusuk','Bir sonraki toplu hesapta.',87)
on conflict (anahtar) do update set tablo = excluded.tablo, sutun = excluded.sutun, grup = excluded.grup, baslik = excluded.baslik,
  aciklama = excluded.aciklama, tur = excluded.tur, birim = excluded.birim, en_az = excluded.en_az, en_cok = excluded.en_cok,
  risk = excluded.risk, etki = excluded.etki, sira = excluded.sira;


-- ============ B · kural kapıları, zamanlayıcı, işaretli yamalar ============
-- Hukuk büroları · B: kural kapıları (hepsi anahtara bağlı; anahtarlar kapalıyken davranış aynıdır)

create or replace function oyun.avukat_buro_uyari(u uuid) returns text
language sql stable set search_path to '' as $$
  select case when not a.buro_zorunlu or a.buro_zorunlu_bas is null or oyun.avukat_aktif_buro(u) is not null then null
    when oyun.simdi() >= a.buro_zorunlu_bas then oyun.avukat_buro_engel(u)
    else format('Dikkat: %s tarihinden sonra yeni dava alabilmek için bir hukuk bürosuna bağlı olmalısın. Aşağıdaki "Hukuk bürosu işlemleri"nden kendi büronu aç (%s ₺) ya da bir büronun davetini kabul et. Süren davaların ve ruhsatın etkilenmez.',
      to_char(a.buro_zorunlu_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'), oyun.tl(a.buro_kurulus_ucret)) end
  from oyun.hukuk_ayar a where a.id = 1
$$;

create or replace function oyun.hukuk_buro_kural_json(u uuid) returns jsonb
language sql stable set search_path to '' as $$
  select jsonb_build_object('buro_zorunlu', a.buro_zorunlu, 'buro_zorunlu_bas', a.buro_zorunlu_bas, 'burom', oyun.avukat_aktif_buro(u),
    'yeni_dava_alabilir', oyun.avukat_buro_engel(u) is null, 'pay_acik', a.pay_acik, 'buro_pay_yuzde', a.buro_pay_yuzde,
    'kurulus_ucret', a.buro_kurulus_ucret, 'kurum_avukat_zorunlu', a.kurum_avukat_zorunlu, 'istinaf_avukat_zorunlu', a.istinaf_avukat_zorunlu,
    'avukat_bulma_saat', a.avukat_bulma_saat, 'danismanlik_acik', a.danismanlik_acik, 'kasa_otomatik_aktar', a.kasa_otomatik_aktar)
  from oyun.hukuk_ayar a where a.id = 1
$$;

-- Büro listesi: önbellekten, itibara göre sıralı. "sehir" metni eski uygulamada da itibarı gösterir; yeni ekran sehir_ad kullanır.
create or replace function oyun.hukuk_burolar_json() returns jsonb
language sql stable set search_path to '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu),
      'sehir', i.ad || case when it.buro_id is not null then format(' · İtibar %s · %s kazanılan / %s kaybedilen', round(it.puan), it.kazanilan, it.kaybedilen) else '' end,
      'sehir_ad', i.ad, 'uye_sayi', (select count(*) from oyun.hukuk_buro_uyeleri u where u.buro_id = b.id and u.durum = 'aktif'),
      'kurulus', b.acilis, 'itibar', coalesce(it.puan, 0), 'kazanilan', coalesce(it.kazanilan, 0), 'kaybedilen', coalesce(it.kaybedilen, 0),
      'tamamlanan', coalesce(it.tamamlanan, 0), 'danismanlik_aktif', coalesce(it.danismanlik_aktif, 0))
    order by coalesce(it.puan, 0) desc, b.id), '[]'::jsonb)
  from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
  where b.aktif
$$;

create or replace function oyun.adli_yardim_varlik(u uuid) returns numeric
language sql stable set search_path to '' as $$
  select case when coalesce((select a.adli_yardim_banka_dahil from oyun.hukuk_ayar a where a.id = 1), false)
    then greatest(coalesce((select n.nakit from oyun.net_servet_kisi(u) n), 0), coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0))
    else coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0) end
$$;

create or replace function oyun.hukuk_zorunlu_temsilci(d oyun.adliye_davalar, p_taraf text) returns uuid
language sql stable set search_path to '' as $$
  select case when p_taraf = 'davaci' then d.davaci
    when d.davali_parti is not null then (select coalesce(pa.gb, pa.gb_vekil) from oyun.partiler pa where pa.id = d.davali_parti)
    when d.davali_kurum_tur = 'sirket' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select coalesce(s.yonetici, s.kurucu) from oyun.sirketler s where s.id = d.davali_kurum_id::bigint)
    when d.davali_kurum_tur = 'dernek' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select coalesce(x.baskan, x.kurucu) from oyun.dernekler x where x.id = d.davali_kurum_id::bigint)
    when d.davali_kurum_tur = 'gazete' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select g.sahip from oyun.oyuncu_gazeteleri g where g.id = d.davali_kurum_id::bigint)
  end
$$;

create or replace function oyun.hukuk_zorunlu_mesaj(d oyun.adliye_davalar, p_taraf text) returns text
language sql stable set search_path to '' as $$
  select format('Bu dosyada %s avukatla temsil edilmek zorunda; kurum adına doğrudan beyan verilemez. Dosyadaki avukat tekliflerinden birini kabul et ya da aynı dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini iste. %s tarihine kadar avukat tutulmazsa Baro kendiliğinden avukat görevlendirir; savunma süren buna göre uzatıldı, hak kaybın olmaz.',
    case when p_taraf = 'davaci' or d.davali_parti is not null then 'siyasi parti' else coalesce(d.davali_kurum_ad, 'kurum') end,
    to_char((d.acilis + make_interval(hours => a.avukat_bulma_saat)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
  from oyun.hukuk_ayar a where a.id = 1
$$;

-- Avukatlık ücretinin tahsili: varsayılan müvekkilin cüzdanı; "kurum" kaynağı seçilirse parti / şirket kasası (yetki sunucuda denetlenir)
create or replace function oyun.hukuk_ucret_tahsil(p_user uuid, d oyun.adliye_davalar, p_taraf text, p_tutar numeric, p_aciklama text, t timestamptz) returns void
language plpgsql set search_path to '' as $$
declare kaynak text := nullif(current_setting('oyun.ucret_kaynak', true), ''); v_parti bigint; k bigint; tutar numeric := round(p_tutar);
begin
  if tutar is null or tutar <= 0 then return; end if;
  if kaynak = 'kurum' then
    v_parti := case when p_taraf = 'davali' then d.davali_parti else d.davaci_parti end;
    if v_parti is not null then
      if not exists (select 1 from oyun.partiler pa where pa.id = v_parti and not pa.kapali and pa.gb = p_user) then
        raise exception 'Parti kasasından avukatlık ücretini yalnız genel başkan ödeyebilir.'; end if;
      update oyun.partiler set kasa = kasa - tutar where id = v_parti and kasa >= tutar;
      if not found then raise exception 'Parti kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (v_parti, t, -tutar, p_aciklama, 'hukuk');
      return;
    elsif p_taraf = 'davali' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then
      k := d.davali_kurum_id::bigint;
      if not oyun.sirket_yonetici_mi(k, p_user) then raise exception 'Şirket kasasından avukatlık ücretini yalnız şirket yöneticisi ödeyebilir.'; end if;
      update oyun.sirketler set kasa = kasa - tutar where id = k and kasa >= tutar;
      if not found then raise exception 'Şirket kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (k, t, -tutar, p_aciklama);
      return;
    else
      raise exception 'Bu dosyada ücret kurum kasasından ödenemez; cüzdanından ödeyebilirsin.';
    end if;
  end if;
  perform oyun.para_islem(p_user, -tutar, 'adliye', p_aciklama, t);
end $$;

-- Yeni dava: kurum tarafı avukat zorunluysa savunma süresine avukat bulma süresi eklenir, yetkiliye bildirilir
create or replace function oyun.tg_hukuk_zorunlu_once() returns trigger
language plpgsql set search_path to '' as $$
declare s integer;
begin
  begin
    if oyun.dava_taraf_zorunlu(new, 'davali') then
      select a.avukat_bulma_saat into s from oyun.hukuk_ayar a where a.id = 1;
      new.savunma_son := new.savunma_son + make_interval(hours => s);
      if new.karar_son is not null then new.karar_son := new.karar_son + make_interval(hours => s); end if;
    end if;
  exception when others then raise warning 'tg_hukuk_zorunlu_once: %', sqlerrm;
  end;
  return new;
end $$;
drop trigger if exists hukuk_zorunlu_once on oyun.adliye_davalar;
create trigger hukuk_zorunlu_once before insert on oyun.adliye_davalar for each row execute function oyun.tg_hukuk_zorunlu_once();

create or replace function oyun.tg_hukuk_zorunlu_sonra() returns trigger
language plpgsql set search_path to '' as $$
declare tr text; u uuid; t timestamptz := oyun.simdi();
begin
  begin
    foreach tr in array array['davali','davaci'] loop
      if oyun.dava_taraf_zorunlu(new, tr) then
        insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at) values (new.id, tr, 'ilk', t) on conflict do nothing;
        u := oyun.hukuk_zorunlu_temsilci(new, tr);
        if u is not null then perform oyun.bildir(u, 'Adliye #' || new.id || ': ' || oyun.hukuk_zorunlu_mesaj(new, tr), t); end if;
      end if;
    end loop;
  exception when others then raise warning 'tg_hukuk_zorunlu_sonra: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists hukuk_zorunlu_sonra on oyun.adliye_davalar;
create trigger hukuk_zorunlu_sonra after insert on oyun.adliye_davalar for each row execute function oyun.tg_hukuk_zorunlu_sonra();

-- Zamanlayıcı: zorunlu temsil (ilk derece otomatik baro talebi, istinafta süre uzatma), sözleşme bitişleri, kasa aktarımı
create or replace function oyun.hukuk_zorunlu_tick() returns void
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; d oyun.adliye_davalar; tr text; u uuid; t timestamptz := oyun.simdi(); b oyun.baro; alinan numeric; kayb text; r record; bas uuid;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  -- 1) İlk derece: süresinde avukat tutmayan kurum tarafı için Baro talebi (savunma hakkı düşmez)
  if a.kurum_avukat_zorunlu and a.kurum_zorunlu_bas is not null then
    for d in select x.* from oyun.adliye_davalar x where x.durum = 'acik' and x.acilis >= a.kurum_zorunlu_bas
               and x.acilis <= t - make_interval(hours => a.avukat_bulma_saat) order by x.id limit 50 loop
      foreach tr in array array['davali','davaci'] loop
        begin
          if oyun.dava_taraf_zorunlu(d, tr)
             and not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr and v.aktif)
             and not exists (select 1 from oyun.baro_adli_yardim y where y.dava_id = d.id and y.taraf = tr and (y.durum = 'bekliyor' or y.zorunlu))
             and not exists (select 1 from oyun.hukuk_zorunlu_izle z where z.dava_id = d.id and z.taraf = tr and z.asama = 'ilk' and z.talep_at is not null) then
            u := oyun.hukuk_zorunlu_temsilci(d, tr);
            if u is null or exists (select 1 from oyun.profiller q where q.id = u and q.yasakli) then continue; end if;
            select * into b from oyun.baro where id = 1;
            alinan := 0;
            if tr = 'davali' and d.davali_kurum_tur is not null then
              alinan := oyun.adliye_kurum_kes(d.davali_kurum_tur, d.davali_kurum_id, b.adli_yardim_ucret);
            elsif coalesce(case when tr = 'davali' then d.davali_parti else d.davaci_parti end, 0) > 0 then
              update oyun.partiler pa set kasa = pa.kasa - least(pa.kasa, b.adli_yardim_ucret)
               where pa.id = case when tr = 'davali' then d.davali_parti else d.davaci_parti end and pa.kasa > 0
               returning least(pa.kasa + least(pa.kasa, b.adli_yardim_ucret), b.adli_yardim_ucret) into alinan;
              alinan := coalesce(alinan, 0);
              if alinan > 0 then
                insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
                values (case when tr = 'davali' then d.davali_parti else d.davaci_parti end, t, -alinan, 'Adliye #' || d.id || ' zorunlu avukat: Baro görevlendirme ücreti', 'hukuk');
              end if;
            end if;
            if alinan > 0 then perform oyun.baro_kasa(alinan, 'zorunlu_temsil', format('Dava #%s zorunlu temsil ücreti (kurum kasasından)', d.id), u); end if;
            insert into oyun.baro_adli_yardim(dava_id, taraf, talep_eden, gerekce, ucretli, cmk, zorunlu)
            values (d.id, tr, u, 'Kurum davasında avukat zorunlu; süresinde avukat tutulmadığı için sistem görevlendirme talebi açtı.', false, false, true);
            insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at, talep_at) values (d.id, tr, 'ilk', t, t)
              on conflict (dava_id, taraf, asama) do update set talep_at = excluded.talep_at;
            perform oyun.bildir(u, format('Adliye #%s: avukat tutma süresi doldu. Savunma hakkı düşmesin diye Türkiye Barosu''ndan avukat görevlendirilmesi istendi%s. Görevlendirme yapılınca haber verilecek.', d.id,
              case when alinan > 0 then format('; %s ₺ Baro tarifesi kurum kasasından tahsil edildi', oyun.tl(alinan)) else '' end), t);
            bas := oyun.baro_baskan();
            if bas is not null then perform oyun.bildir(bas, format('Dava #%s için zorunlu temsil görevlendirme talebi geldi (kurum davası). 3 saat içinde Türkiye Barosu > Davalar bölümünden görevlendir; karar verilmezse sistem uygun avukatı atar.', d.id), t); end if;
          end if;
        exception when others then raise warning 'hukuk_zorunlu_tick ilk #%/%: %', d.id, tr, sqlerrm;
        end;
      end loop;
    end loop;
  end if;
  -- 2) İstinaf: avukatı olmayan kaybeden tarafa bir kez avukat bulma süresi eklenir ve yol gösterilir
  if a.istinaf_avukat_zorunlu and a.istinaf_zorunlu_bas is not null then
    for d in select x.* from oyun.adliye_davalar x where x.durum = 'karar' and not x.kesin and x.karar <> 'dusme' and x.acilis >= a.istinaf_zorunlu_bas
               and x.istinaf_son > t and not exists (select 1 from oyun.adliye_istinaf i where i.dava_id = x.id)
               and not exists (select 1 from oyun.hukuk_zorunlu_izle z where z.dava_id = x.id and z.asama = 'istinaf') order by x.id limit 50 loop
      begin
        kayb := case when d.karar = 'beraat' then 'davaci' else 'davali' end;
        insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at) values (d.id, kayb, 'istinaf', t) on conflict do nothing;
        if not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = kayb and v.aktif) then
          update oyun.adliye_davalar set istinaf_son = istinaf_son + make_interval(hours => a.avukat_bulma_saat) where id = d.id;
          u := oyun.hukuk_zorunlu_temsilci(d, kayb);
          if kayb = 'davali' and d.davali is not null then u := d.davali; end if;
          if u is not null then
            perform oyun.bildir(u, format('Adliye #%s: karara istinaf başvurusu yalnız avukatla yapılabilir. Avukat bulabilmen için istinaf süren %s tarihine kadar uzatıldı. Dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini isteyebilirsin (ödeme gücün yoksa ücretsizdir); görevlendirilen avukat başvuruyu senin adına yapar.', d.id,
              to_char((d.istinaf_son + make_interval(hours => a.avukat_bulma_saat)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), t);
          end if;
        end if;
      exception when others then raise warning 'hukuk_zorunlu_tick istinaf #%: %', d.id, sqlerrm;
      end;
    end loop;
  end if;
  -- 3) Danışmanlık: süresi dolan sözleşmeler ve 72 saat yanıtsız teklifler
  begin
    for r in update oyun.hukuk_danismanlik s set durum = 'bitti' where s.durum = 'aktif' and s.bit <= t returning s.id, s.buro_id, s.kurum_ad, s.karar_veren loop
      perform oyun.bildir((select kurucu from oyun.hukuk_burolari where id = r.buro_id), format('%s ile hukuk danışmanlığı sözleşmesi (#%s) süresini doldurdu ve tamamlandı.', r.kurum_ad, r.id), t);
      if r.karar_veren is not null then perform oyun.bildir(r.karar_veren, format('%s: hukuk danışmanlığı sözleşmesi (#%s) süresini doldurdu. Süren davalarda görevli avukatlar görevine devam eder.', r.kurum_ad, r.id), t); end if;
    end loop;
    update oyun.hukuk_danismanlik set durum = 'iptal' where durum = 'teklif' and olusturma < t - interval '72 hours';
    update oyun.hukuk_gorevlendirme set durum = 'iptal', karar_at = t where durum in ('avukat_bekliyor','muvekkil_bekliyor') and olusturma < t - interval '48 hours';
  exception when others then raise warning 'hukuk_zorunlu_tick danismanlik: %', sqlerrm;
  end;
end $$;

create or replace function oyun.hukuk_itibar_hesapla() returns integer
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; n integer; t timestamptz := oyun.simdi(); r record;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  -- Büro kasasının sahibine kendiliğinden aktarımı (ayar açıksa)
  if a.kasa_otomatik_aktar then
    for r in select b.id, b.kurucu, b.kasa, b.ad from oyun.hukuk_burolari b where b.aktif and b.kasa > 0 loop
      begin
        perform oyun.buro_kasa_islem(r.id, -r.kasa, 'otomatik_aktarim', 'Büro kasası sahibine aktarıldı', r.kurucu);
        perform oyun.para_islem(r.kurucu, r.kasa, 'adliye', r.ad || ' büro kasası aktarımı', t);
      exception when others then raise warning 'hukuk kasa aktarim #%: %', r.id, sqlerrm;
      end;
    end loop;
  end if;
  with uygun as (
    select distinct on (v.buro_id, d.id) v.buro_id, d.id as dava_id,
      ((v.taraf = 'davaci' and d.karar not in ('beraat','dusme')) or (v.taraf = 'davali' and d.karar = 'beraat')) as kazandi,
      d.davaci, coalesce(d.davali::text, 'p' || d.davali_parti, 'k' || d.davali_kurum_tur || d.davali_kurum_id) as hedef
    from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
    where v.buro_id is not null and d.kesin and d.durum = 'karar' and d.karar <> 'dusme' and d.af_at is null
      and v.tarih <= d.karar_at and (v.iptal_at is null or v.iptal_at >= d.karar_at)
      and not (d.davali is not null and oyun.bagli_hesap_mi(d.davaci, d.davali))            -- danışıklı dava: iki taraf aynı cihaz
      and not oyun.bagli_hesap_mi(v.avukat_id, v.muvekkil)                                    -- yan hesap müvekkil
      and not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = v.buro_id and y.avukat_id = v.muvekkil and y.durum = 'aktif')
      and not exists (select 1 from oyun.avukat_vekaletleri k where k.dava_id = d.id and k.taraf <> v.taraf and k.buro_id = v.buro_id)
    order by v.buro_id, d.id, v.id desc),
  sirali as (select u.*, row_number() over (partition by u.buro_id, u.davaci, u.hedef order by u.dava_id) as rn from uygun u),
  dava as (select s.buro_id, count(*) as tamam, count(*) filter (where s.kazandi) as kazan, count(*) filter (where not s.kazandi) as kayip
             from sirali s where s.rn <= 2 group by s.buro_id),
  ist as (select v.buro_id, count(distinct i.dava_id) as n from oyun.adliye_istinaf i
            join oyun.avukat_vekaletleri v on v.dava_id = i.dava_id and v.muvekkil = i.basvuran and v.buro_id is not null
                 and v.tarih <= i.bas and (v.iptal_at is null or v.iptal_at >= i.bas)
           where i.durum = 'bozuldu' group by v.buro_id),
  dan as (select s.buro_id, count(*) filter (where s.durum = 'bitti') as tamam, count(*) filter (where s.durum = 'aktif') as aktif
            from oyun.hukuk_danismanlik s group by s.buro_id),
  uye as (select y.buro_id, count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif,
            (select count(*) from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y2 on y2.avukat_id = dd.avukat_id and y2.buro_id = y.buro_id and y2.durum = 'aktif'
              where dd.durum = 'karar' and dd.ceza in ('uyari','kinama') or (dd.durum = 'karar' and dd.ceza like 'isten_yasak%' and y2.buro_id = y.buro_id)) as disiplin_ham
            from oyun.hukuk_buro_uyeleri y where y.durum = 'aktif' group by y.buro_id),
  dis as (select y.buro_id, count(*) as n from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y on y.avukat_id = dd.avukat_id and y.durum = 'aktif'
           where dd.durum = 'karar' and (dd.ceza in ('uyari','kinama') or dd.ceza like 'isten_yasak%') and dd.karar_at >= y.tarih group by y.buro_id)
  insert into oyun.hukuk_buro_itibar as h (buro_id, puan, kazanilan, kaybedilen, tamamlanan, istinaf_basari, danismanlik_tamam, danismanlik_aktif, aktif_avukat, disiplin, hesap_at)
  select b.id,
    greatest(0, round(a.itibar_taban + a.itibar_kazanma * coalesce(dava.kazan, 0) - a.itibar_kaybetme * coalesce(dava.kayip, 0)
      + a.itibar_tamamlama * coalesce(dava.tamam, 0) + a.itibar_istinaf * coalesce(ist.n, 0) + a.itibar_danismanlik * coalesce(dan.tamam, 0)
      + a.itibar_avukat * least(coalesce(uye.aktif, 0), 10) - a.itibar_disiplin * coalesce(dis.n, 0), 1)),
    coalesce(dava.kazan, 0), coalesce(dava.kayip, 0), coalesce(dava.tamam, 0), coalesce(ist.n, 0), coalesce(dan.tamam, 0), coalesce(dan.aktif, 0),
    coalesce(uye.aktif, 0), coalesce(dis.n, 0), t
  from oyun.hukuk_burolari b left join dava on dava.buro_id = b.id left join ist on ist.buro_id = b.id left join dan on dan.buro_id = b.id
    left join uye on uye.buro_id = b.id left join dis on dis.buro_id = b.id
  where b.aktif
  on conflict (buro_id) do update set puan = excluded.puan, kazanilan = excluded.kazanilan, kaybedilen = excluded.kaybedilen, tamamlanan = excluded.tamamlanan,
    istinaf_basari = excluded.istinaf_basari, danismanlik_tamam = excluded.danismanlik_tamam, danismanlik_aktif = excluded.danismanlik_aktif,
    aktif_avukat = excluded.aktif_avukat, disiplin = excluded.disiplin, hesap_at = excluded.hesap_at;
  get diagnostics n = row_count;
  -- Bireysel avukat karnesi (aynı hile süzgeçleriyle)
  with uygun as (
    select distinct on (v.avukat_id, d.id) v.avukat_id, d.id as dava_id,
      ((v.taraf = 'davaci' and d.karar not in ('beraat','dusme')) or (v.taraf = 'davali' and d.karar = 'beraat')) as kazandi,
      d.davaci, coalesce(d.davali::text, 'p' || d.davali_parti, 'k' || d.davali_kurum_tur || d.davali_kurum_id) as hedef
    from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
    where d.kesin and d.durum = 'karar' and d.karar <> 'dusme' and d.af_at is null
      and v.tarih <= d.karar_at and (v.iptal_at is null or v.iptal_at >= d.karar_at)
      and not (d.davali is not null and oyun.bagli_hesap_mi(d.davaci, d.davali)) and not oyun.bagli_hesap_mi(v.avukat_id, v.muvekkil)
    order by v.avukat_id, d.id, v.id desc),
  sirali as (select u.*, row_number() over (partition by u.avukat_id, u.davaci, u.hedef order by u.dava_id) as rn from uygun u)
  insert into oyun.hukuk_avukat_karne as k (avukat_id, tamamlanan, kazanilan, puan, hesap_at)
  select s.avukat_id, count(*), count(*) filter (where s.kazandi),
    round(a.itibar_kazanma * count(*) filter (where s.kazandi) - a.itibar_kaybetme * count(*) filter (where not s.kazandi) + a.itibar_tamamlama * count(*), 1), t
  from sirali s where s.rn <= 2 group by s.avukat_id
  on conflict (avukat_id) do update set tamamlanan = excluded.tamamlanan, kazanilan = excluded.kazanilan, puan = excluded.puan, hesap_at = excluded.hesap_at;
  return n;
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values
  ('hukuk_zorunlu', 'select oyun.hukuk_zorunlu_tick()', 10, 6, 54, true),
  ('hukuk_itibar', 'select oyun.hukuk_itibar_hesapla()', 30, 17, 55, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, ofset_dk = excluded.ofset_dk, sira = excluded.sira;

insert into oyun.sirket_kasa_kaynak(fn, loglar, arti, eksi) values ('oyun.hukuk_ucret_tahsil', true, null, null), ('oyun.hukuk_kurum_ode', true, null, null)
on conflict (fn) do nothing;

-- ---------- mevcut işlevlere işaretli, tekrar çalıştırılabilir yamalar ----------
do $do$
begin
  begin perform oyun.fn_yama('public.avukat_teklif_ver(bigint,text,numeric,numeric,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;$q$,
    $q$if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;
 /* hukuk_buro */ engel:=oyun.avukat_buro_engel(p.id); if engel is not null then raise exception '%',engel; end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.hukuk_is_teklif_ver(bigint,numeric,numeric,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if engel is not null then raise exception '%',engel; end if;$q$,
    $q$ if engel is not null then raise exception '%',engel; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(p.id) is not null then raise exception '%',oyun.avukat_buro_engel(p.id); end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.avukat_teklif_karar(bigint,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;$q$,
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(t.avukat_id) is not null then raise exception 'Bu avukat şu anda bir hukuk bürosuna bağlı değil ve yeni dava alamıyor. Başka bir teklifi değerlendirebilir ya da Baro''dan avukat isteyebilirsin.'; end if;$q$,
    $q$perform oyun.para_islem(p.id,-t.tutar,'adliye','Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.hukuk_ucret_tahsil(p.id,d,t.taraf,t.tutar,'Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.para_islem(t.avukat_id,t.tutar,'adliye','Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.avukat_ucret_dagit(t.avukat_id,t.tutar,d.id,'Dava #'||d.id||' avukatlık ücreti',oyun.simdi(),t.olusturma);$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.hukuk_is_teklif_karar(bigint,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;$q$,
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(t.avukat_id) is not null then raise exception 'Bu avukat şu anda bir hukuk bürosuna bağlı değil ve yeni iş alamıyor. Başka bir teklifi değerlendirebilirsin.'; end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.hukuk_is_sun(bigint,text,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$if h.emanet>0 then perform oyun.para_islem(p.id,h.emanet,'adliye','Hukuki iş #'||h.id||' avukatlık ücreti',oyun.simdi()); end if;$q$,
    $q$if h.emanet>0 then /* hukuk_buro */ perform oyun.avukat_ucret_dagit(p.id,h.emanet,yeni,'Hukuki iş #'||h.id||' avukatlık ücreti',oyun.simdi(),h.atama_at); end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('oyun.tg_avukat_tazminat_prim()'::regprocedure, '/* hukuk_buro */', array[
    $q$al:=oyun.avukat_prim_aktar(v.muvekkil,v.avukat_id,tutar,new.id,oyun.simdi());$q$,
    $q$al:=oyun.avukat_prim_aktar2(v.muvekkil,v.avukat_id,tutar,new.id,oyun.simdi(),v.id); /* hukuk_buro */$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.avukat_prim_tahsil(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$al:=oyun.avukat_prim_aktar(k.muvekkil,k.avukat_id,k.prim-k.odenen,k.dava_id,oyun.simdi());$q$,
    $q$al:=oyun.avukat_prim_aktar2(k.muvekkil,k.avukat_id,k.prim-k.odenen,k.dava_id,oyun.simdi(),k.vekalet_id); /* hukuk_buro */$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.avukat_buro_ac(text,smallint)'::regprocedure, '/* hukuk_buro */', array[
    $q$perform oyun.para_islem(p.id,-250000,'adliye','Hukuk burosu kurulus gideri',oyun.simdi());$q$,
    $q$perform oyun.para_islem(p.id,-(select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),'adliye','Hukuk burosu kurulus gideri',oyun.simdi()); /* hukuk_buro */$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.kurulus_canli_kurallar()'::regprocedure, '/* hukuk_buro */', array[
    $q$'hukuk_buro_ucret', 250000,$q$,
    $q$'hukuk_buro_ucret', /* hukuk_buro */ (select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('oyun.baro_gorevlendir(bigint,uuid,uuid,text,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$ insert into oyun.avukat_vekaletleri(teklif_id,dava_id,avukat_id,muvekkil,taraf,ucret,prim_orani)$q$,
    $q$ perform set_config('oyun.vekalet_kaynak','baro',true); /* hukuk_buro */
 insert into oyun.avukat_vekaletleri(teklif_id,dava_id,avukat_id,muvekkil,taraf,ucret,prim_orani)$q$,
    $q$ update oyun.avukat_teklifleri set durum='iptal' where dava_id=d.id and taraf=y.taraf and id<>tid and durum='bekliyor';$q$,
    $q$ perform set_config('oyun.vekalet_kaynak','',true);
 update oyun.avukat_teklifleri set durum='iptal' where dava_id=d.id and taraf=y.taraf and id<>tid and durum='bekliyor';$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.adliye_beyan_ver(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if char_length(trim(coalesce(p_metin,''))) not between 10 and 6000 then raise exception 'Beyan 10-6000 karakter olmalı.'; end if;$q$,
    $q$ /* hukuk_buro */ if v_rol in ('davali','davaci') and oyun.dava_taraf_zorunlu(d,v_rol) then raise exception '%',oyun.hukuk_zorunlu_mesaj(d,v_rol); end if;
 if char_length(trim(coalesce(p_metin,''))) not between 10 and 6000 then raise exception 'Beyan 10-6000 karakter olmalı.'; end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.adliye_istinaf(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if d.id is null or d.durum<>'karar' or d.kesin or d.karar='dusme' then raise exception 'Bu karar istinafa açık değil.'; end if;$q$,
    $q$ if d.id is null or d.durum<>'karar' or d.kesin or d.karar='dusme' then raise exception 'Bu karar istinafa açık değil.'; end if;
 /* hukuk_buro */ if not vekil and not oyun.dava_muvekkil_mi(d,case when d.karar='beraat' then 'davaci' else 'davali' end,p.id)
   and exists(select 1 from oyun.avukat_vekaletleri vv where vv.dava_id=d.id and vv.avukat_id=p.id and vv.aktif and vv.taraf=case when d.karar='beraat' then 'davaci' else 'davali' end)
 then return public.avukat_istinaf(p_dava,p_gerekce); end if;$q$,
    $q$ if not oyun.dava_muvekkil_mi(d,kayb,p.id) then raise exception 'İstinafa yalnız kararı kaybeden taraf ya da avukatı başvurabilir.'; end if;$q$,
    $q$ if not oyun.dava_muvekkil_mi(d,kayb,p.id) then raise exception 'İstinafa yalnız kararı kaybeden taraf ya da avukatı başvurabilir.'; end if;
 if not vekil and oyun.dava_istinaf_zorunlu(d) then raise exception 'İstinaf başvurusunu avukat yapar: bu kararda istinafa yalnız kaybeden tarafın avukatı başvurabilir. Avukatın varsa dosyadan o başvurur; yoksa dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini iste (ödeme gücün yoksa ücretsizdir). Avukat bulabilmen için istinaf süren uzatılır; son gün dosyada yazar.'; end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.adliye_dava_ek(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$'istinaf_hakkim', d.durum = 'karar' and not d.kesin and i.dava_id is null and oyun.simdi() < d.istinaf_son and ($q$,
    $q$'istinaf_zorunlu', oyun.dava_istinaf_zorunlu(d), /* hukuk_buro */
    'istinaf_hakkim', d.durum = 'karar' and not d.kesin and i.dava_id is null and oyun.simdi() < d.istinaf_son
      and (not oyun.dava_istinaf_zorunlu(d) or exists (select 1 from oyun.avukat_vekaletleri vv where vv.dava_id = d.id and vv.avukat_id = p.id and vv.aktif and vv.taraf = case when d.karar = 'beraat' then 'davaci' else 'davali' end))
      and (exists (select 1 from oyun.avukat_vekaletleri vv where vv.dava_id = d.id and vv.avukat_id = p.id and vv.aktif and vv.taraf = case when d.karar = 'beraat' then 'davaci' else 'davali' end and d.karar <> 'dusme') or $q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.baro_dava_bilgi(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$'istinaf_acik',ist,'kaybeden',kayb,'istinaf_son',d.istinaf_son,$q$,
    $q$'istinaf_acik',ist and not (oyun.dava_istinaf_zorunlu(d) and mtr is not null and mtr is not distinct from kayb), /* hukuk_buro */
  'istinaf_zorunlu',oyun.dava_istinaf_zorunlu(d),'taraf_zorunlu',case when mtr is not null then oyun.dava_taraf_zorunlu(d,mtr) else false end,
  'kaybeden',kayb,'istinaf_son',d.istinaf_son,$q$,
    $q$coalesce(para,0)>=b.adli_yardim_sinir$q$,
    $q$oyun.adli_yardim_varlik(p.id)>=b.adli_yardim_sinir$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.baro_adli_yardim_iste(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ v_ucretli:=not v_cmk and (not kisi or coalesce(para,0)>=b.adli_yardim_sinir);$q$,
    $q$ v_ucretli:=not v_cmk and (not kisi or oyun.adli_yardim_varlik(p.id)>=b.adli_yardim_sinir);
 /* hukuk_buro */ if not v_ucretli and not v_cmk and (select count(*) from oyun.baro_adli_yardim yy where yy.talep_eden=p.id and not yy.ucretli and not yy.cmk and not yy.zorunlu and yy.zaman>t-interval '7 days')
      >=(select ha.adli_yardim_haftalik from oyun.hukuk_ayar ha where ha.id=1) then
  raise exception 'Ücretsiz adli yardım hakkını bu hafta doldurdun (7 günde en çok % talep). Dosyadaki avukat tekliflerini değerlendirebilirsin.',(select ha.adli_yardim_haftalik from oyun.hukuk_ayar ha where ha.id=1);
 end if;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.avukat_durum()'::regprocedure, '/* hukuk_buro */', array[
    $q$'engel',case when oyun.avukat_ruhsatli(p.id) then oyun.avukat_engel(p.id) end,$q$,
    $q$'engel',case when oyun.avukat_ruhsatli(p.id) then coalesce(oyun.avukat_engel(p.id),oyun.avukat_buro_uyari(p.id)) end, /* hukuk_buro */
  'buro_kural',oyun.hukuk_buro_kural_json(p.id),$q$,
    $q$'burolar',(select coalesce(jsonb_agg(jsonb_build_object('id',b.id,'ad',b.ad,'kurucu',oyun.kad(b.kurucu),'sehir',i.ad,'uye_sayi',(select count(*) from oyun.hukuk_buro_uyeleri u where u.buro_id=b.id and u.durum='aktif')) order by b.id desc),'[]'::jsonb) from oyun.hukuk_burolari b join oyun.iller i on i.id=b.sehir where b.aktif),$q$,
    $q$'burolar',oyun.hukuk_burolar_json(),$q$,
    $q$'benim_burom',(select jsonb_build_object('id',b.id,'ad',b.ad) from oyun.hukuk_burolari b where b.kurucu=p.id and b.aktif limit 1),$q$,
    $q$'benim_burom',(select jsonb_build_object('id',b.id,'ad',b.ad||case when b.kasa>0 then ' · Kasa: '||oyun.tl(b.kasa)||' ₺' else '' end,'ad_sade',b.ad,'kasa',b.kasa) from oyun.hukuk_burolari b where b.kurucu=p.id and b.aktif limit 1),
  'bagli_burom',(select jsonb_build_object('id',b.id,'ad',b.ad,'sahibi',b.kurucu=p.id) from oyun.hukuk_burolari b where b.id=oyun.avukat_aktif_buro(p.id)),$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
end $do$;

select oyun.hukuk_itibar_hesapla();


-- ============ C · yeni RPC'ler (büro, kasa, danışmanlık, sıralama) ============
-- Hukuk büroları · C: yeni RPC'ler (büro yönetimi, kasa, danışmanlık, sıralama) + iki iç düzeltme
do $do$
begin
  begin perform oyun.fn_yama('oyun.hukuk_zorunlu_tick()'::regprocedure, '/* kasa_duzeltme */', array[
    $q$update oyun.partiler pa set kasa = pa.kasa - least(pa.kasa, b.adli_yardim_ucret)$q$,
    $q$select least(greatest(px.kasa, 0), b.adli_yardim_ucret) into alinan from oyun.partiler px
               where px.id = case when tr = 'davali' then d.davali_parti else d.davaci_parti end for update; /* kasa_duzeltme */
              update oyun.partiler pa set kasa = pa.kasa - coalesce(alinan, 0)$q$,
    $q$returning least(pa.kasa + least(pa.kasa, b.adli_yardim_ucret), b.adli_yardim_ucret) into alinan;$q$,
    $q$;$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('oyun.hukuk_itibar_hesapla()'::regprocedure, '/* sade */', array[
    $q$count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif,$q$,
    $q$count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif /* sade */$q$,
    $q$(select count(*) from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y2 on y2.avukat_id = dd.avukat_id and y2.buro_id = y.buro_id and y2.durum = 'aktif'$q$, $q$$q$,
    $q$where dd.durum = 'karar' and dd.ceza in ('uyari','kinama') or (dd.durum = 'karar' and dd.ceza like 'isten_yasak%' and y2.buro_id = y.buro_id)) as disiplin_ham$q$, $q$$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
end $do$;

create or replace function oyun.hukuk_buro_sahibi(u uuid) returns oyun.hukuk_burolari
language sql stable set search_path to '' as $$
  select b from oyun.hukuk_burolari b where b.kurucu = u and b.aktif limit 1
$$;

-- Kurum (parti / şirket) adına hukuk harcaması yapma yetkisi
create or replace function oyun.hukuk_kurum_yetkili(p_tur text, p_id bigint, u uuid) returns boolean
language sql stable set search_path to '' as $$
  select case p_tur
    when 'parti' then exists (select 1 from oyun.partiler pa where pa.id = p_id and not pa.kapali and (pa.gb = u
           or exists (select 1 from oyun.parti_gby_yetki y where y.parti_id = pa.id and y.user_id = u and y.aktif and y.yetki in ('hukuk','mali'))))
    when 'sirket' then exists (select 1 from oyun.sirketler s where s.id = p_id and s.aktif) and oyun.sirket_yonetici_mi(p_id, u)
    else false end
$$;

create or replace function oyun.hukuk_kurum_ode(p_tur text, p_id bigint, p_tutar numeric, p_aciklama text, t timestamptz) returns void
language plpgsql set search_path to '' as $$
declare tutar numeric := round(p_tutar);
begin
  if tutar is null or tutar <= 0 then return; end if;
  if p_tur = 'parti' then
    update oyun.partiler set kasa = kasa - tutar where id = p_id and kasa >= tutar;
    if not found then raise exception 'Parti kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
    insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (p_id, t, -tutar, p_aciklama, 'hukuk');
  elsif p_tur = 'sirket' then
    update oyun.sirketler set kasa = kasa - tutar where id = p_id and kasa >= tutar;
    if not found then raise exception 'Şirket kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (p_id, t, -tutar, p_aciklama);
  else raise exception 'Kurum türü geçersiz.';
  end if;
end $$;

create or replace function public.hukuk_buro_panel() returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); bid bigint := oyun.avukat_aktif_buro(p.id); b oyun.hukuk_burolari; sahip boolean;
begin
  if bid is null then
    return jsonb_build_object('burom', null, 'kural', oyun.hukuk_buro_kural_json(p.id), 'avukat_miyim', oyun.avukat_mi(p.id),
      'gorevlendirmeler', '[]'::jsonb);
  end if;
  select * into b from oyun.hukuk_burolari where id = bid;
  sahip := b.kurucu = p.id;
  return jsonb_build_object(
    'burom', jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu), 'sehir', (select i.ad from oyun.iller i where i.id = b.sehir), 'kurulus', b.acilis, 'sahibi', sahip),
    'kural', oyun.hukuk_buro_kural_json(p.id),
    'itibar', (select to_jsonb(it) - 'buro_id' from oyun.hukuk_buro_itibar it where it.buro_id = b.id),
    'uyeler', (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(y.avukat_id), 'katilim', y.tarih, 'sahibi', y.avukat_id = b.kurucu,
        'calisabilir', oyun.avukat_mi(y.avukat_id),
        'acik_dava', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id where v.avukat_id = y.avukat_id and v.aktif and d.durum = 'acik'),
        'tamamlanan', coalesce(k.tamamlanan, 0), 'kazanilan', coalesce(k.kazanilan, 0),
        'katki', case when sahip or y.avukat_id = p.id then (select coalesce(sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.avukat_id = y.avukat_id and h.tur in ('pay','prim_payi')) end,
        'aldigi_prim', case when sahip or y.avukat_id = p.id then (select coalesce(-sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.avukat_id = y.avukat_id and h.tur = 'prim_odeme') end)
        order by (y.avukat_id = b.kurucu) desc, y.tarih), '[]'::jsonb)
      from oyun.hukuk_buro_uyeleri y left join oyun.hukuk_avukat_karne k on k.avukat_id = y.avukat_id where y.buro_id = b.id and y.durum = 'aktif'),
    'davetler', case when sahip then (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(y.avukat_id), 'zaman', y.tarih) order by y.tarih desc), '[]'::jsonb)
      from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'davet') end,
    'kasa', case when sahip then b.kasa end,
    'toplam_gelir', case when sahip then b.toplam_gelir end,
    'gelir_30g', case when sahip then (select coalesce(sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.tutar > 0 and h.tur in ('pay','prim_payi','danismanlik') and h.zaman > oyun.simdi() - interval '30 days') end,
    'gider_30g', case when sahip then (select coalesce(-sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.tutar < 0 and h.zaman > oyun.simdi() - interval '30 days') end,
    'hareketler', case when sahip then (select coalesce(jsonb_agg(to_jsonb(x) order by x.id desc), '[]'::jsonb) from
      (select h.id, h.zaman, h.tutar, h.tur, h.aciklama, oyun.kad(h.avukat_id) as avukat, h.dava_id, h.bakiye from oyun.hukuk_buro_hareket h where h.buro_id = b.id order by h.id desc limit 60) x) end,
    'sozlesmeler', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'kurum_tur', s.kurum_tur, 'kurum_id', s.kurum_id, 'kurum', s.kurum_ad, 'gun', s.gun,
        'ucret', case when sahip then s.ucret end, 'durum', s.durum, 'bas', s.bas, 'bit', s.bit, 'olusturma', s.olusturma) order by s.id desc), '[]'::jsonb)
      from (select * from oyun.hukuk_danismanlik x where x.buro_id = b.id and (x.durum in ('teklif','aktif') or x.olusturma > oyun.simdi() - interval '30 days') order by x.id desc limit 40) s),
    'gorevlendirmeler', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'sozlesme', g.sozlesme_id, 'kurum', s.kurum_ad, 'dava', g.dava_id, 'taraf', g.taraf,
        'avukat', oyun.kad(g.avukat_id), 'durum', g.durum, 'benim', g.avukat_id = p.id, 'zaman', g.olusturma) order by g.id desc), '[]'::jsonb)
      from oyun.hukuk_gorevlendirme g join oyun.hukuk_danismanlik s on s.id = g.sozlesme_id
      where s.buro_id = b.id and (sahip or g.avukat_id = p.id) and (g.durum in ('avukat_bekliyor','muvekkil_bekliyor') or g.olusturma > oyun.simdi() - interval '14 days'))
  );
end $$;

create or replace function public.hukuk_buro_kasa_cek(p_tutar numeric) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); t timestamptz := oyun.simdi(); kalan numeric;
begin
  if b.id is null then raise exception 'Büro kasasından yalnız büro sahibi para çekebilir.'; end if;
  if p_tutar is null or p_tutar <> trunc(p_tutar) or p_tutar < 1 or p_tutar > 1000000000000 then raise exception 'Tutar geçersiz.'; end if;
  kalan := oyun.buro_kasa_islem(b.id, -p_tutar, 'sahip_cekim', 'Büro sahibi kasadan çekti', p.id);
  perform oyun.para_islem(p.id, p_tutar, 'adliye', b.ad || ' büro kasasından çekim', t);
  return jsonb_build_object('tamam', true, 'cekilen', p_tutar, 'kasa', kalan);
end $$;

create or replace function public.hukuk_buro_prim_ode(p_kad text, p_tutar numeric, p_aciklama text default '') returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); u uuid; t timestamptz := oyun.simdi(); kalan numeric;
begin
  if b.id is null then raise exception 'Prim ödemesini yalnız büro sahibi yapar.'; end if;
  if p_tutar is null or p_tutar <> trunc(p_tutar) or p_tutar < 1 or p_tutar > 1000000000000 then raise exception 'Tutar geçersiz.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, ''))) and not q.yasakli;
  if u is null or u = p.id or not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.avukat_id = u and y.durum = 'aktif') then
    raise exception 'Prim yalnız büronda çalışan bir avukata ödenebilir.'; end if;
  kalan := oyun.buro_kasa_islem(b.id, -p_tutar, 'prim_odeme', coalesce(nullif(left(trim(coalesce(p_aciklama, '')), 200), ''), 'Çalışan primi'), u);
  perform oyun.para_islem(u, p_tutar, 'adliye', b.ad || ' büro primi', t);
  perform oyun.bildir(u, format('%s sana %s ₺ prim ödedi%s.', b.ad, oyun.tl(p_tutar), case when nullif(trim(coalesce(p_aciklama, '')), '') is not null then ': ' || left(trim(p_aciklama), 200) else '' end), t);
  return jsonb_build_object('tamam', true, 'kasa', kalan);
end $$;

create or replace function public.hukuk_buro_uye_cikar(p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); u uuid; t timestamptz := oyun.simdi();
begin
  if b.id is null then raise exception 'Avukatı bürodan yalnız büro sahibi çıkarabilir.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, '')));
  if u is null or u = p.id then raise exception 'Çıkarılacak avukat bulunamadı (kendini çıkaramazsın; büroyu kapatabilirsin).'; end if;
  update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = b.id and avukat_id = u and durum in ('aktif','davet');
  if not found then raise exception 'Bu avukat büronda değil.'; end if;
  update oyun.hukuk_gorevlendirme g set durum = 'iptal', karar_at = t from oyun.hukuk_danismanlik s
   where s.id = g.sozlesme_id and s.buro_id = b.id and g.avukat_id = u and g.durum in ('avukat_bekliyor','muvekkil_bekliyor');
  perform oyun.bildir(u, format('%s ile çalışma ilişkin sona erdi. Ruhsatın ve süren davaların etkilenmez; yeni dava almak için bir büroya bağlı olman gerekebilir.', b.ad), t);
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.hukuk_buro_kapat() returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari; t timestamptz := oyun.simdi(); kalan numeric;
begin
  select * into b from oyun.hukuk_burolari where kurucu = p.id and aktif for update;
  if b.id is null then raise exception 'Kapatılacak aktif büron yok.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.durum = 'aktif') then
    raise exception 'Süren danışmanlık sözleşmesi varken büro kapatılamaz; sözleşmelerin bitmesini bekle.'; end if;
  kalan := b.kasa;
  if kalan > 0 then
    perform oyun.buro_kasa_islem(b.id, -kalan, 'kapanis', 'Büro kapanışı: kasa sahibine devredildi', p.id);
    perform oyun.para_islem(p.id, kalan, 'adliye', b.ad || ' büro kapanışı kasa devri', t);
  end if;
  perform oyun.bildir(y.avukat_id, format('%s kapandı. Ruhsatın ve süren davaların etkilenmez; yeni dava almak için başka bir büroya katılabilir ya da kendi büronu açabilirsin.', b.ad), t)
    from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif' and y.avukat_id <> p.id;
  update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = b.id and durum in ('aktif','davet');
  update oyun.hukuk_danismanlik set durum = 'iptal' where buro_id = b.id and durum = 'teklif';
  update oyun.hukuk_burolari set aktif = false, kapanis = now() where id = b.id;
  return jsonb_build_object('tamam', true, 'devredilen', kalan);
end $$;

-- ---------- Kurumsal hukuk danışmanlığı ----------
create or replace function public.hukuk_danismanlik_teklif(p_kurum_tur text, p_kurum_id bigint, p_gun integer, p_ucret numeric, p_aciklama text default '') returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); a oyun.hukuk_ayar; ad text; yid bigint; t timestamptz := oyun.simdi(); u uuid;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  if not a.danismanlik_acik then raise exception 'Kurumsal hukuk danışmanlığı henüz açılmadı.'; end if;
  if b.id is null then raise exception 'Danışmanlık teklifini yalnız hukuk bürosu sahibi gönderebilir.'; end if;
  if not oyun.avukat_mi(p.id) then raise exception '%', coalesce(oyun.avukat_engel(p.id), 'Avukatlık ruhsatın aktif değil.'); end if;
  if p_gun not in (7, 15, 30) then raise exception 'Sözleşme süresi 7, 15 ya da 30 gün olabilir.'; end if;
  if p_ucret is null or p_ucret <> trunc(p_ucret) or p_ucret < 0 then raise exception 'Sözleşme bedeli geçersiz.'; end if;
  if a.danismanlik_gunluk_tavan > 0 and p_ucret > a.danismanlik_gunluk_tavan * p_gun then
    raise exception '% günlük sözleşmenin bedeli en çok % ₺ olabilir.', p_gun, oyun.tl(a.danismanlik_gunluk_tavan * p_gun); end if;
  if p_kurum_tur = 'parti' then select pa.ad, pa.gb into ad, u from oyun.partiler pa where pa.id = p_kurum_id and not pa.kapali;
  elsif p_kurum_tur = 'sirket' then select s.ad, coalesce(s.yonetici, s.kurucu) into ad, u from oyun.sirketler s where s.id = p_kurum_id and s.aktif;
  else raise exception 'Danışmanlık yalnız şirketlere ve siyasi partilere verilebilir.'; end if;
  if ad is null then raise exception 'Kurum bulunamadı.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'aktif') then
    raise exception 'Bu kurumun süren bir danışmanlık sözleşmesi var.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'teklif') then
    raise exception 'Bu kuruma bekleyen bir teklifin zaten var.'; end if;
  if (select count(*) from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.olusturma > t - interval '24 hours') >= 10 then
    raise exception 'Bir günde en çok 10 danışmanlık teklifi gönderilebilir.'; end if;
  insert into oyun.hukuk_danismanlik(buro_id, kurum_tur, kurum_id, kurum_ad, gun, ucret, aciklama, teklif_eden)
  values (b.id, p_kurum_tur, p_kurum_id, ad, p_gun, p_ucret, left(trim(coalesce(p_aciklama, '')), 500), p.id) returning id into yid;
  if u is not null then
    perform oyun.bildir(u, format('%s, %s için %s günlük hukuk danışmanlığı teklif etti: %s ₺ (kurum kasasından). Teklif 72 saat geçerli.', b.ad, ad, p_gun, oyun.tl(p_ucret)), t);
  end if;
  return jsonb_build_object('tamam', true, 'id', yid);
end $$;

create or replace function public.hukuk_danismanlik_karar(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik; b oyun.hukuk_burolari; a oyun.hukuk_ayar; t timestamptz := oyun.simdi();
begin
  select * into s from oyun.hukuk_danismanlik where id = p_id for update;
  if s.id is null or s.durum <> 'teklif' then raise exception 'Bekleyen teklif bulunamadı.'; end if;
  if not oyun.hukuk_kurum_yetkili(s.kurum_tur, s.kurum_id, p.id) then raise exception 'Bu kurum adına hukuk sözleşmesi imzalama yetkin yok.'; end if;
  select * into b from oyun.hukuk_burolari where id = s.buro_id;
  if not p_kabul then
    update oyun.hukuk_danismanlik set durum = 'ret', karar_veren = p.id where id = s.id;
    perform oyun.bildir(b.kurucu, format('%s danışmanlık teklifini (#%s) reddetti.', s.kurum_ad, s.id), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  select * into a from oyun.hukuk_ayar where id = 1;
  if not a.danismanlik_acik then raise exception 'Kurumsal hukuk danışmanlığı şu anda kapalı.'; end if;
  if not b.aktif then raise exception 'Hukuk bürosu artık faal değil.'; end if;
  -- Çıkar çatışması: kurum parasını kendi bürosuna (ya da yan hesabının bürosuna) aktaramaz
  if exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.avukat_id = p.id and y.durum in ('aktif','davet'))
     or oyun.bagli_hesap_mi(p.id, b.kurucu) then
    raise exception 'Çıkar çatışması: bağlı olduğun hukuk bürosuyla kurum adına sözleşme imzalayamazsın. Sözleşmeyi kurumun başka bir yetkilisi onaylamalı.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik x where x.kurum_tur = s.kurum_tur and x.kurum_id = s.kurum_id and x.durum = 'aktif') then
    raise exception 'Bu kurumun süren bir danışmanlık sözleşmesi var.'; end if;
  if a.danismanlik_gunluk_tavan > 0 and s.ucret > a.danismanlik_gunluk_tavan * s.gun then raise exception 'Sözleşme bedeli güncel tavanı aşıyor; büro yeni teklif göndermeli.'; end if;
  perform oyun.hukuk_kurum_ode(s.kurum_tur, s.kurum_id, s.ucret, format('%s hukuk danışmanlığı (%s gün, sözleşme #%s)', b.ad, s.gun, s.id), t);
  if s.ucret > 0 then perform oyun.buro_kasa_islem(b.id, s.ucret, 'danismanlik', format('%s danışmanlık sözleşmesi (%s gün)', s.kurum_ad, s.gun), null, null, s.id); end if;
  update oyun.hukuk_danismanlik set durum = 'aktif', karar_veren = p.id, bas = t, bit = t + make_interval(days => s.gun) where id = s.id;
  update oyun.hukuk_danismanlik set durum = 'iptal' where kurum_tur = s.kurum_tur and kurum_id = s.kurum_id and durum = 'teklif' and id <> s.id;
  perform oyun.bildir(b.kurucu, format('%s danışmanlık teklifini kabul etti: %s ₺ büro kasasına yattı. Sözleşme %s gün sürecek; kurumun davalarına büro avukatlarını görevlendirebilirsin.', s.kurum_ad, oyun.tl(s.ucret), s.gun), t);
  return jsonb_build_object('durum', 'aktif', 'bit', t + make_interval(days => s.gun));
end $$;

create or replace function public.hukuk_danismanlik_iptal(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik;
begin
  select * into s from oyun.hukuk_danismanlik where id = p_id for update;
  if s.id is null or s.durum <> 'teklif' or not exists (select 1 from oyun.hukuk_burolari b where b.id = s.buro_id and b.kurucu = p.id) then
    raise exception 'Geri çekilebilecek bir teklifin yok.'; end if;
  update oyun.hukuk_danismanlik set durum = 'iptal' where id = s.id;
  return jsonb_build_object('tamam', true);
end $$;

-- Kurum yetkilisinin gördüğü teklifler ve sözleşmeler
create or replace function public.hukuk_danismanlik_kurumum() returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'buro', b.ad, 'buro_id', b.id, 'itibar', coalesce(it.puan, 0), 'kurum_tur', s.kurum_tur, 'kurum_id', s.kurum_id,
      'kurum', s.kurum_ad, 'gun', s.gun, 'ucret', s.ucret, 'aciklama', s.aciklama, 'durum', s.durum, 'olusturma', s.olusturma, 'bas', s.bas, 'bit', s.bit) order by s.id desc)
    from oyun.hukuk_danismanlik s join oyun.hukuk_burolari b on b.id = s.buro_id left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
    where (s.durum in ('teklif','aktif') or s.olusturma > oyun.simdi() - interval '30 days')
      and ((s.kurum_tur = 'parti' and s.kurum_id in (select pa.id from oyun.partiler pa where pa.gb = p.id
              union select y.parti_id from oyun.parti_gby_yetki y where y.user_id = p.id and y.aktif and y.yetki in ('hukuk','mali')))
        or (s.kurum_tur = 'sirket' and s.kurum_id in (select x.id from oyun.sirketler x where x.aktif and (x.yonetici = p.id or x.kurucu = p.id)
              union select o.sirket_id from oyun.sirket_ortaklari o where o.user_id = p.id and o.pay >= 50)
            and oyun.sirket_yonetici_mi(s.kurum_id, p.id)))), '[]'::jsonb);
end $$;

-- Sözleşme kapsamında dava görevlendirmesi: büro sahibi önerir, avukat kabul eder (kurum sözleşmeyle önceden onay vermiştir; ek ücret yoktur)
create or replace function public.hukuk_gorev_teklif(p_sozlesme bigint, p_dava bigint, p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik; d oyun.adliye_davalar; u uuid; tr text; gid bigint; t timestamptz := oyun.simdi();
begin
  select * into s from oyun.hukuk_danismanlik where id = p_sozlesme;
  if s.id is null or s.durum <> 'aktif' or s.bit <= t or not exists (select 1 from oyun.hukuk_burolari b where b.id = s.buro_id and b.kurucu = p.id and b.aktif) then
    raise exception 'Görevlendirmeyi yalnız süren sözleşmenin büro sahibi yapabilir.'; end if;
  select * into d from oyun.adliye_davalar where id = p_dava;
  if d.id is null or not (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin and d.karar <> 'dusme' and t <= coalesce(d.istinaf_son, t))) then
    raise exception 'Dava görevlendirmeye açık değil.'; end if;
  tr := case when s.kurum_tur = 'parti' and d.davali_parti = s.kurum_id then 'davali'
             when s.kurum_tur = 'parti' and d.davaci_parti = s.kurum_id then 'davaci'
             when s.kurum_tur = 'sirket' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id = s.kurum_id::text then 'davali' end;
  if tr is null then raise exception 'Bu dava sözleşmeli kurumun davası değil.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr and v.aktif) then raise exception 'Kurumun bu davada zaten avukatı var.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, ''))) and not q.yasakli;
  if u is null or not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = s.buro_id and y.avukat_id = u and y.durum = 'aktif') then
    raise exception 'Görevlendirilecek avukat büronda çalışmıyor.'; end if;
  if not oyun.avukat_mi(u) then raise exception 'Bu avukat şu anda mesleği icra edemiyor.'; end if;
  if oyun.dava_muvekkil_mi(d, 'davaci', u) or oyun.dava_muvekkil_mi(d, 'davali', u)
     or exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.avukat_id = u and v.aktif) then
    raise exception 'Bu avukat davanın tarafı ya da karşı tarafın vekili.'; end if;
  if exists (select 1 from oyun.hukuk_gorevlendirme g where g.dava_id = d.id and g.taraf = tr and g.durum in ('avukat_bekliyor','muvekkil_bekliyor')) then
    raise exception 'Bu dava için yanıt bekleyen bir görevlendirme var.'; end if;
  insert into oyun.hukuk_gorevlendirme(sozlesme_id, dava_id, taraf, avukat_id) values (s.id, d.id, tr, u) returning id into gid;
  if u = p.id then return public.hukuk_gorev_yanit(gid, true); end if;
  perform oyun.bildir(u, format('Büron seni %s danışmanlık sözleşmesi kapsamında Dava #%s için görevlendirmek istiyor. Kabul edersen kurumun vekili olursun.', s.kurum_ad, d.id), t);
  return jsonb_build_object('tamam', true, 'id', gid, 'durum', 'avukat_bekliyor');
end $$;

create or replace function public.hukuk_gorev_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); g oyun.hukuk_gorevlendirme; s oyun.hukuk_danismanlik; d oyun.adliye_davalar; m uuid; tid bigint; t timestamptz := oyun.simdi();
begin
  select * into g from oyun.hukuk_gorevlendirme where id = p_id for update;
  if g.id is null or g.durum <> 'avukat_bekliyor' or g.avukat_id <> p.id then raise exception 'Yanıtlayabileceğin bir görevlendirme yok.'; end if;
  select * into s from oyun.hukuk_danismanlik where id = g.sozlesme_id;
  if not p_kabul then
    update oyun.hukuk_gorevlendirme set durum = 'ret', karar_at = t where id = g.id;
    perform oyun.bildir((select kurucu from oyun.hukuk_burolari where id = s.buro_id), format('Av. %s, Dava #%s görevlendirmesini kabul etmedi.', p.kad, g.dava_id), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  if s.durum <> 'aktif' or s.bit <= t then raise exception 'Danışmanlık sözleşmesi sona ermiş.'; end if;
  if not oyun.avukat_mi(p.id) then raise exception '%', coalesce(oyun.avukat_engel(p.id), 'Avukatlık ruhsatın aktif değil.'); end if;
  if oyun.avukat_aktif_buro(p.id) is distinct from s.buro_id then raise exception 'Artık bu büroda çalışmıyorsun.'; end if;
  select * into d from oyun.adliye_davalar where id = g.dava_id for update;
  if not (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin and d.karar <> 'dusme' and t <= coalesce(d.istinaf_son, t))) then raise exception 'Dava kapandı.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = g.taraf and v.aktif) then raise exception 'Kurum bu arada başka bir avukat tuttu.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.avukat_id = p.id and v.aktif) then raise exception 'Aynı avukat karşı tarafı temsil edemez.'; end if;
  m := oyun.hukuk_zorunlu_temsilci(d, g.taraf);
  if m is null then raise exception 'Kurumun yetkilisi bulunamadı.'; end if;
  insert into oyun.avukat_teklifleri(dava_id, avukat_id, taraf, tutar, prim_orani, aciklama, durum, kabul_at)
  values (d.id, p.id, g.taraf, 0, 0, format('Hukuk danışmanlığı sözleşmesi #%s kapsamında görevlendirme', s.id), 'kabul', now()) returning id into tid;
  perform set_config('oyun.vekalet_kaynak', 'danismanlik', true);
  insert into oyun.avukat_vekaletleri(teklif_id, dava_id, avukat_id, muvekkil, taraf, ucret, prim_orani, sozlesme_id) values (tid, d.id, p.id, m, g.taraf, 0, 0, s.id);
  perform set_config('oyun.vekalet_kaynak', '', true);
  update oyun.avukat_teklifleri set durum = 'iptal' where dava_id = d.id and taraf = g.taraf and id <> tid and durum = 'bekliyor';
  update oyun.hukuk_gorevlendirme set durum = 'atandi', karar_at = t where id = g.id;
  perform oyun.avukat_sure_koru(d.id, g.taraf, t, 12);
  perform oyun.bildir(m, format('Dava #%s: %s danışmanlık sözleşmesi kapsamında Av. %s vekiliniz olarak görevlendirildi (ek ücret yok).', d.id, s.kurum_ad, p.kad), t);
  return jsonb_build_object('durum', 'atandi', 'dava', d.id);
end $$;

-- Ücreti kurum kasasından ödeyerek teklif kabulü (yeni ekran); eski RPC cüzdandan ödemeye devam eder
create or replace function public.avukat_teklif_karar_kurum(p_teklif bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare r jsonb;
begin
  perform set_config('oyun.ucret_kaynak', 'kurum', true);
  r := public.avukat_teklif_karar(p_teklif, p_kabul);
  perform set_config('oyun.ucret_kaynak', '', true);
  return r || jsonb_build_object('kaynak', 'kurum');
end $$;

-- Sıralamalar ve büro profili: yalnız önbellek tablolarından okunur
create or replace function public.hukuk_siralama() returns jsonb
language sql stable security definer set search_path to '' as $$
  with x as (select b.id, b.ad, oyun.kad(b.kurucu) as kurucu, i.ad as sehir, b.acilis as kurulus, b.toplam_gelir,
      coalesce(it.puan, 0) as puan, coalesce(it.kazanilan, 0) as kazanilan, coalesce(it.kaybedilen, 0) as kaybedilen,
      coalesce(it.aktif_avukat, 0) as aktif_avukat, coalesce(it.danismanlik_aktif, 0) as danismanlik_aktif, it.hesap_at
    from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
    where b.aktif and oyun.ben() is not null)
  select jsonb_build_object(
    'hesap_at', (select max(hesap_at) from x),
    'itibar', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.puan desc, q.id), '[]'::jsonb) from (select * from x order by puan desc, id limit 20) q),
    'kazanan', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.kazanilan desc, q.id), '[]'::jsonb) from (select * from x order by kazanilan desc, id limit 20) q),
    'gelir', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.toplam_gelir desc, q.id), '[]'::jsonb) from (select * from x order by toplam_gelir desc, id limit 20) q),
    'avukat_sayisi', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.aktif_avukat desc, q.id), '[]'::jsonb) from (select * from x order by aktif_avukat desc, id limit 20) q),
    'avukatlar', (select coalesce(jsonb_agg(to_jsonb(q) order by q.puan desc, q.kad), '[]'::jsonb) from
      (select oyun.kad(k.avukat_id) as kad, (select b.ad from oyun.hukuk_burolari b where b.id = oyun.avukat_aktif_buro(k.avukat_id)) as buro,
              k.tamamlanan, k.kazanilan, case when k.tamamlanan > 0 then round(k.kazanilan * 100.0 / k.tamamlanan, 1) end as oran, k.puan
         from oyun.hukuk_avukat_karne k join oyun.avukat_ruhsat r on r.user_id = k.avukat_id and r.durum = 'aktif'
        order by k.puan desc limit 20) q))
$$;

create or replace function public.hukuk_buro_profil(p_buro bigint) returns jsonb
language sql stable security definer set search_path to '' as $$
  select jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu), 'sehir', i.ad, 'kurulus', b.acilis,
    'aktif_avukat', (select count(*) from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif'),
    'kazanilan', coalesce(it.kazanilan, 0), 'kaybedilen', coalesce(it.kaybedilen, 0), 'tamamlanan', coalesce(it.tamamlanan, 0),
    'itibar', coalesce(it.puan, 0), 'istinaf_basari', coalesce(it.istinaf_basari, 0), 'danismanlik_aktif', coalesce(it.danismanlik_aktif, 0),
    'avukatlar', (select coalesce(jsonb_agg(oyun.kad(y.avukat_id) order by (y.avukat_id = b.kurucu) desc, y.tarih), '[]'::jsonb) from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif'))
  from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
  where b.id = p_buro and b.aktif and oyun.ben() is not null
$$;

do $do$
declare f text;
begin
  foreach f in array array['hukuk_buro_panel()','hukuk_buro_kasa_cek(numeric)','hukuk_buro_prim_ode(text,numeric,text)','hukuk_buro_uye_cikar(text)','hukuk_buro_kapat()',
    'hukuk_danismanlik_teklif(text,bigint,integer,numeric,text)','hukuk_danismanlik_karar(bigint,boolean)','hukuk_danismanlik_iptal(bigint)','hukuk_danismanlik_kurumum()',
    'hukuk_gorev_teklif(bigint,bigint,text)','hukuk_gorev_yanit(bigint,boolean)','avukat_teklif_karar_kurum(bigint,boolean)','hukuk_siralama()','hukuk_buro_profil(bigint)'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
end $do$;


-- ============ D · dava_muvekkil_mi NULL açığı ============
-- 1) Mevcut hata düzeltmesi: davalı parti/kurum olduğunda (d.davali boş) işlev yabancı oyuncu için NULL dönüyordu.
--    "if not ... then raise" denetimleri NULL'da sessizce geçiyor (yabancı biri parti adına istinafa gidip teminatı parti kasasından düşürebiliyor,
--    parti adına avukat teklifi kabul edebiliyordu); baro otomatik görevlendirmesi de bu davalarda hiçbir avukatı uygun bulmuyordu.
create or replace function oyun.dava_muvekkil_mi(d oyun.adliye_davalar, p_taraf text, u uuid) returns boolean
language sql stable set search_path to '' as $$
 select coalesce(case when u is null then false
  when p_taraf='davaci' then (d.davaci=u or exists(select 1 from oyun.partiler pa where pa.id=d.davaci_parti and pa.gb=u))
  when p_taraf='davali' then (coalesce(d.davali=u,false) or exists(select 1 from oyun.partiler pa where pa.id=d.davali_parti and pa.gb=u)
     or (d.davali_kurum_tur is not null and coalesce(oyun.adliye_kurum_yetkili(d.davali_kurum_tur,d.davali_kurum_id,u),false)))
  else false end, false)
$$;

-- 2) Avukat zorunlu kurum davasında "isteğe bağlı avukat" yazan eski bildirim gönderilmez (yerine zorunluluk bildirimi gider)
do $do$
begin
  begin perform oyun.fn_yama('public.adliye_dava_ac(text,text,text,text,text,bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$   from oyun.partiler pa where pa.id=hedef_parti and pa.gb is not null;$q$,
    $q$   from oyun.partiler pa where pa.id=hedef_parti and pa.gb is not null /* hukuk_buro */
     and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
  begin perform oyun.fn_yama('public.adliye_kurum_dava_ac(text,text,text,text,text,bigint,numeric)'::regprocedure, '/* hukuk_buro */', array[
    $q$  from oyun.profiller q where oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.id) and q.id<>p.id;$q$,
    $q$  from oyun.profiller q where oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.id) and q.id<>p.id /* hukuk_buro */
    and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');$q$]); exception when others then raise warning 'hukuk_buro yama atlandı: %', sqlerrm; end;
end $do$;


-- ============ E · adli yardım varlık hesabı ============
-- Adli yardım uygunluğu: yalnız nakit (cüzdan + banka hesapları); şirket/mülk değerlemesi yapılmaz (dava dosyası her açıldığında çağrıldığı için hafif tutuldu)
create or replace function oyun.adli_yardim_varlik(u uuid) returns numeric
language sql stable set search_path to '' as $$
  select coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0)
    + case when coalesce((select a.adli_yardim_banka_dahil from oyun.hukuk_ayar a where a.id = 1), false) then
        coalesce((select b.vadesiz from oyun.banka_musteri b where b.user_id = u), 0)
      + coalesce((select sum(v.anapara) from oyun.vadeli v where v.user_id = u and v.durum = 'acik'), 0)
      + coalesce((select sum(i.bakiye) from oyun.ib_vadesiz i where i.user_id = u), 0)
      + coalesce((select sum(m.anapara) from oyun.banka_mevduat m where m.user_id = u and not m.kapandi), 0)
      else 0 end
$$;


-- ============ F · davetle büro geçişi (aynı gün, ayrı oturum) ============
create or replace function oyun.hukuk_buro_eski_birak(p_avukat uuid, p_yeni bigint)
returns void language plpgsql security definer set search_path to '' as $$
declare r record; t timestamptz := oyun.simdi(); yeni_ad text;
begin
  select ad into yeni_ad from oyun.hukuk_burolari where id = p_yeni;
  for r in select u.buro_id, b.ad, b.kurucu from oyun.hukuk_buro_uyeleri u join oyun.hukuk_burolari b on b.id = u.buro_id
           where u.avukat_id = p_avukat and u.durum = 'aktif' and u.buro_id <> p_yeni loop
    update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = r.buro_id and avukat_id = p_avukat;
    update oyun.hukuk_gorevlendirme g set durum = 'iptal', karar_at = t from oyun.hukuk_danismanlik s
     where s.id = g.sozlesme_id and s.buro_id = r.buro_id and g.avukat_id = p_avukat and g.durum in ('avukat_bekliyor','muvekkil_bekliyor');
    if r.kurucu is not null and r.kurucu <> p_avukat then
      perform oyun.bildir(r.kurucu, format('Av. %s bürondan ayrılıp %s bürosuna geçti. Süren davaları ve önceki sözleşmeleri etkilenmez.',
        (select coalesce(nullif(ad_soyad,''), kad) from oyun.profiller where id = p_avukat), coalesce(yeni_ad,'başka bir hukuk')), t);
    end if;
  end loop;
end $$;
revoke all on function oyun.hukuk_buro_eski_birak(uuid, bigint) from public, anon, authenticated;

create or replace function public.avukat_buro_davet(p_buro bigint, p_kad text)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim(); u uuid; baska boolean;
begin
 if not exists(select 1 from oyun.hukuk_burolari where id=p_buro and kurucu=p.id and aktif) then raise exception 'Büro sahibi değilsiniz.'; end if;
 select id into u from oyun.profiller where lower(kad)=lower(trim(p_kad)) and not yasakli;
 if u is null or not oyun.avukat_mi(u) or u=p.id then raise exception 'Davet edilecek ruhsatlı avukat bulunamadı.'; end if;
 if exists(select 1 from oyun.hukuk_buro_uyeleri where buro_id=p_buro and avukat_id=u and durum='aktif') then raise exception 'Bu avukat zaten büronda çalışıyor.'; end if;
 if exists(select 1 from oyun.hukuk_burolari where kurucu=u and aktif) then raise exception 'Bu avukat kendi bürosunun sahibi; önce kendi bürosunu kapatması gerekir.'; end if;
 baska := exists(select 1 from oyun.hukuk_buro_uyeleri where avukat_id=u and durum='aktif');
 insert into oyun.hukuk_buro_uyeleri(buro_id,avukat_id,durum) values(p_buro,u,'davet') on conflict(buro_id,avukat_id) do update set durum='davet',tarih=now();
 perform oyun.bildir(u, case when baska
   then 'Bir hukuk bürosundan çalışma daveti aldın. Kabul edersen mevcut bürondan otomatik ayrılıp yeni büroya geçersin (ruhsatın ve süren davaların etkilenmez). Adliye › Avukatlık ekranından cevaplayabilirsin.'
   else 'Bir hukuk bürosundan çalışma daveti aldın. Adliye › Avukatlık ekranından cevaplayabilirsin.' end, oyun.simdi());
 return jsonb_build_object('tamam',true,'gecis',baska);
end $function$;

create or replace function public.avukat_buro_davet_cevap(p_buro bigint, p_kabul boolean)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim();
begin
 if not exists(select 1 from oyun.hukuk_buro_uyeleri where buro_id=p_buro and avukat_id=p.id and durum='davet') then raise exception 'Bekleyen davet yok.'; end if;
 if p_kabul then
   if not oyun.avukat_mi(p.id) then raise exception 'Daveti kabul etmek için ruhsatın aktif olmalı.'; end if;
   if not exists(select 1 from oyun.hukuk_burolari where id=p_buro and aktif) then raise exception 'Bu büro artık faal değil.'; end if;
   if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Kendi büronun sahibisin; başka büroya geçmek için önce büronu kapatmalısın.'; end if;
   perform oyun.hukuk_buro_eski_birak(p.id, p_buro);
 end if;
 update oyun.hukuk_buro_uyeleri set durum=case when p_kabul then 'aktif' else 'ayrildi' end,tarih=now() where buro_id=p_buro and avukat_id=p.id;
 return jsonb_build_object('tamam',true);
end $function$;

create or replace function public.avukat_buro_ayril()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim();
begin
 if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Kurucu aktif bürodan ayrılamaz; önce büroyu kapatmalı.'; end if;
 perform oyun.hukuk_buro_eski_birak(p.id, 0);
 return jsonb_build_object('tamam',true);
end $function$;

create or replace function public.avukat_buro_ac(p_ad text, p_il smallint)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim(); bid bigint;
begin
 if not oyun.avukat_mi(p.id) then raise exception 'Hukuk bürosunu yalnız ruhsatlı avukat açabilir.'; end if;
 if char_length(trim(coalesce(p_ad,''))) not between 4 and 90 then raise exception 'Büro adı 4-90 karakter olmalı.'; end if;
 if not exists(select 1 from oyun.iller where id=p_il) then raise exception 'İl bulunamadı.'; end if;
 if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Zaten aktif bir hukuk büron var.'; end if;
 perform oyun.para_islem(p.id,-(select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),'adliye','Hukuk burosu kurulus gideri',oyun.simdi()); /* hukuk_buro */
 insert into oyun.hukuk_burolari(ad,sehir,kurucu) values(trim(p_ad),p_il,p.id) returning id into bid;
 perform oyun.hukuk_buro_eski_birak(p.id, bid);
 insert into oyun.hukuk_buro_uyeleri(buro_id,avukat_id,durum) values(bid,p.id,'aktif');
 return jsonb_build_object('id',bid,'tamam',true);
end $function$;
