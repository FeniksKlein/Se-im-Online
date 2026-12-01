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
