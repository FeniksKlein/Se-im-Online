-- 11.12.2026 — YÜK KALKANI 2: sık yoklanan okuma çağrıları için sunucu tarafı yanıt önbelleği
--
-- Teşhis (10.12 belediye seçimi, 22.30): yalnız 293 oyuncu dakikada ~14.000 istek gönderdi (oyuncu başına ~45/dk).
-- Ana ekranın her tazelenişi ~25 ayrı çağrı ve ~250 ms veritabanı işi demek; 2 çekirdekli sunucu saniyede en çok
-- ~8 tazeleme kaldırır, sonuç saatinde saniyede 6+ tazeleme ve 5 dakikada 1.400 uygulama açılışı geldi.
-- Çözümün sunucu ayağı: aynı oyuncunun aynı sorusu kısa süre içinde yeniden HESAPLANMAZ, hazır yanıt döner.
--
-- Doğruluk kuralları (bir yanıt ancak hepsi sağlanırsa önbellekten döner):
--   1) Süre: kademe 0 / 1 / 2 için işlev başına ayrı süre (oyun.kalkan2_fn). Yoğunlukta süre uzar.
--   2) Oyuncunun kendi işlemi: oyuncu bir işlem (oy, başvuru, katılım…) yaptıysa o andan SONRA hesaplanmış
--      yanıt gerekir (PostgREST ön-istek kancası oyun.kalkan2_yazma'ya zaman yazar). Kendi yaptığını hemen görür.
--   3) Seçim durumu: bir seçimin durumu/sonucu/takvimi değişince ya da bir seçim saati (başvuru, oy, sonuç,
--      göreve başlama) geçince bütün önbellek geçersizdir (oyun.kalkan2_ayar.secim_imza + sinirlar).
--   4) Canlı sinyal: işleve bir sinyal bağlıysa (kalkan2_fn.sinyal) o sinyalin sayacı değişince yanıt yenilenir.
-- Kademeli geçiş (yalnız 2. kademe = seçim anı): 3. kural bütün oyuncuların yanıtını AYNI SANİYEDE geçersiz kılar ve
--   herkes aynı anda yeniden hesap ister. 2. kademede her oyuncu kendine özgü kısa bir süre (seçim ekranı en çok 15 sn,
--   diğer panolar 15-75 sn) bir önceki yanıtı görmeye devam eder; yeniden hesap bir dakikaya yayılır.
-- Kritik an: oyun.yuk_nabiz sandık kapanışından ve sonuç saatinden 90 sn ÖNCE 2. kademeye geçer (ölçümü beklemez).
-- Önbellek tabloları UNLOGGED: WAL üretmez; sunucu çökerse boşalır, hiçbir oyun verisi içermez.
-- Kapatma düğmesi: update oyun.kalkan2_ayar set aktif = false;  (sarmalayıcılar doğrudan asıl işleve gider)
-- Güvenli taraf: ön-istek kancası bir istekte çalışmadıysa (rol ayarı silinmiş, kanca = false, çağrı uygulamadan gelmiyor)
--   o istekte hazır yanıt verilmez. Kanca ayarı ve çalıştırma izni kalkan2_bakim ile 5 dakikada bir denetlenip onarılır.
-- DİKKAT: public.kalkan2_kapi() HER istekte çağrılır; anon ve authenticated çalıştırabilmelidir (159_rpc_yuzey.sql listesinde).
-- DİKKAT: Seçim akşamları (21.30-23.00) sunucuya işlev güncellemesi YAPILMAZ: her güncelleme API'nin bütün bağlantılarını
--   yeniden kurdurur, soğuk bağlantılar istekleri birkaç kat yavaşlatır (10.12 akşamı 32 kez oldu).

create unlogged table if not exists oyun.kalkan2_yanit (
  user_id uuid not null,
  anahtar text not null,
  gimza   text not null,
  veri    jsonb not null,
  zaman   timestamptz not null,
  primary key (user_id, anahtar)
) with (fillfactor = 70, autovacuum_vacuum_scale_factor = 0.02, autovacuum_vacuum_threshold = 500,
        autovacuum_analyze_scale_factor = 0.2, autovacuum_vacuum_cost_delay = 2);
-- Yanıtlar lz4 ile sıkıştırılır (pglz'ye göre çok daha az işlemci; tablo ~3 kat küçük kalır).
alter table oyun.kalkan2_yanit alter column veri set compression lz4;
alter table oyun.kalkan2_yanit alter column veri set storage extended;

create unlogged table if not exists oyun.kalkan2_yazma (
  user_id uuid primary key,
  zaman   timestamptz not null
) with (fillfactor = 50, autovacuum_vacuum_scale_factor = 0.05, autovacuum_vacuum_threshold = 200);

create table if not exists oyun.kalkan2_fn (
  ad     text primary key,
  imza   text not null,
  kapsam text not null default 'kisi' check (kapsam in ('kisi', 'genel')),
  sn0    int  not null default 20,
  sn1    int  not null default 75,
  sn2    int  not null default 240,
  aktif  boolean not null default true,
  aciklama text
);

create table if not exists oyun.kalkan2_okuma (
  ad text primary key,
  kaynak text not null default 'elle'
);

create table if not exists oyun.kalkan2_ayar (
  id boolean primary key default true check (id),
  aktif boolean not null default true,
  kanca boolean not null default true,
  secim_imza text not null default '',
  sinirlar timestamptz[] not null default '{}',
  guncelleme timestamptz not null default now()
);
insert into oyun.kalkan2_ayar (id) values (true) on conflict (id) do nothing;

-- Sonradan eklenen sütunlar (dosya yeniden çalıştırılabilir kalsın diye ayrı).
--   kalkan2_fn.sinyal : public.canli_sinyal anahtarı; o sinyalin sayacı değişince yanıt yenilenir (ör. 'kursu:akis').
--   kalkan2_fn.ozel   : genel kalıpla sarılmaz, kendi kurucusu vardır (yalnız 'durum').
--   kalkan2_fn.secim  : 0 seçimden bağımsız · 1 seçim kaydı değişince yenilenir · 2 ayrıca her seçim saatinde yenilenir ·
--                       3 = 2 gibi, ama yoğun anda en çok 15 sn gecikir (seçim ekranının kendisi: durum, secim_detay, sandik_ozet).
--   kalkan2_ayar.onceki_imza / imza_zaman : kademeli geçiş için bir önceki seçim imzası ve değişim anı.
alter table oyun.kalkan2_fn add column if not exists sinyal text;
alter table oyun.kalkan2_fn add column if not exists ozel boolean not null default false;
alter table oyun.kalkan2_fn add column if not exists secim smallint not null default 2;
alter table oyun.kalkan2_fn drop constraint if exists kalkan2_fn_secim_check;
alter table oyun.kalkan2_fn add constraint kalkan2_fn_secim_check check (secim between 0 and 3);
alter table oyun.kalkan2_ayar add column if not exists onceki_imza text;
alter table oyun.kalkan2_ayar add column if not exists imza_zaman timestamptz;

alter table oyun.kalkan2_yanit enable row level security;
alter table oyun.kalkan2_yazma enable row level security;
alter table oyun.kalkan2_fn    enable row level security;
alter table oyun.kalkan2_okuma enable row level security;
alter table oyun.kalkan2_ayar  enable row level security;
revoke all on oyun.kalkan2_yanit, oyun.kalkan2_yazma, oyun.kalkan2_fn, oyun.kalkan2_okuma, oyun.kalkan2_ayar from public, anon, authenticated;

-- Seçim imzası: seçimlerin durumu/sonucu/takvimi değişince güncellenir (aynı işlemde, satır kilidi kısa).
create or replace function oyun.kalkan2_secim_imza_yenile() returns void
language plpgsql security definer set search_path to '' as $$
declare v_imza text; v_sinir timestamptz[]; e record; z timestamptz := clock_timestamp();
begin
  select md5(coalesce(string_agg(s.id::text || ':' || s.durum || ':' || (s.sonuc is not null)::text || ':'
               || coalesce(extract(epoch from s.basvuru_bas)::text, '') || ':' || coalesce(extract(epoch from s.basvuru_bit)::text, '') || ':'
               || coalesce(extract(epoch from s.oy_bas)::text, '') || ':' || coalesce(extract(epoch from s.oy_bit)::text, '') || ':'
               || coalesce(extract(epoch from s.sonuc_at)::text, '') || ':' || coalesce(extract(epoch from s.goreve_bas)::text, ''), ',' order by s.id), ''))
    into v_imza from oyun.secimler s;
  -- Yalnız yakın saatler tutulur (liste kısa kalsın); imza "şu ana kadarki son saat" olduğundan eski saatlerin düşmesi önbelleği boşaltmaz.
  select coalesce(array_agg(distinct x order by x), '{}'::timestamptz[]) into v_sinir
    from oyun.secimler s, unnest(array[s.basvuru_bas, s.basvuru_bit, s.oy_bas, s.oy_bit, s.sonuc_at, s.goreve_bas]) x
   where x is not null and x > now() - interval '3 days' and x < now() + interval '3 days';
  select a.secim_imza, a.sinirlar, a.imza_zaman into e from oyun.kalkan2_ayar a where a.id;
  if e.secim_imza is distinct from v_imza then
    -- 11.12.2026 kademeli geçiş: bir önceki imza ve değişim anı saklanır (kalkan2_oku yoğun anda kısa süre eski yanıtı verebilsin).
    -- Art arda değişimlerde (sayım birkaç adımda yazılır) ilk değişimin öncesi korunur; 2 dk sonra yeni bir dönem başlar.
    if e.imza_zaman is null or z - e.imza_zaman > interval '120 seconds' then
      update oyun.kalkan2_ayar a set onceki_imza = e.secim_imza, imza_zaman = z, secim_imza = v_imza, sinirlar = v_sinir, guncelleme = now() where a.id;
    else
      update oyun.kalkan2_ayar a set secim_imza = v_imza, sinirlar = v_sinir, guncelleme = now() where a.id;
    end if;
  elsif e.sinirlar is distinct from v_sinir then
    update oyun.kalkan2_ayar a set sinirlar = v_sinir, guncelleme = now() where a.id;
  end if;
end $$;

create or replace function oyun.kalkan2_secim_tetik() returns trigger
language plpgsql security definer set search_path to '' as $$
begin
  perform oyun.kalkan2_secim_imza_yenile();
  return null;
exception when others then
  return null;  -- önbellek imzası hiçbir zaman seçim işlemini durdurmaz
end $$;

drop trigger if exists kalkan2_secim_degisti on oyun.secimler;
create trigger kalkan2_secim_degisti after insert or update or delete on oyun.secimler
  for each statement execute function oyun.kalkan2_secim_tetik();
select oyun.kalkan2_secim_imza_yenile();

-- Okuma: geçerli bir kayıt varsa yanıtı, yoksa NULL döner.
create or replace function oyun.kalkan2_oku(p_fn text, p_arg text default ''::text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare a record; f record; ku uuid; u uuid; sev int; sn int; c record; y timestamptz; g text; gk text := 'oyun.k2g_' || p_fn;
        t timestamptz := now(); b1 timestamptz; b2 timestamptz; b1m text := ''; b2m text; ek text := ''; j int; uygun boolean := false; eski boolean;
begin
  perform set_config(gk, '', true);
  -- Güvenli taraf: ön-istek kancası BU istekte çalışmadıysa (ayar kaybolmuş, kanca kapatılmış ya da çağrı uygulamadan
  -- gelmiyor) hazır yanıt verilmez ve saklanmaz. Kanca olmadan oyuncunun kendi işlemi önbelleği geçersiz kılamaz.
  if coalesce(current_setting('oyun.k2kapi', true), '') <> '1' then return null; end if;
  select k.aktif, k.kanca, k.secim_imza, k.sinirlar, k.onceki_imza, k.imza_zaman into a from oyun.kalkan2_ayar k where k.id;
  if not found or not a.aktif or not a.kanca then return null; end if;
  select x.kapsam, x.sn0, x.sn1, x.sn2, x.aktif, x.sinyal, x.secim into f from oyun.kalkan2_fn x where x.ad = p_fn;
  if not found or not f.aktif then return null; end if;
  ku := auth.uid();
  u := case when f.kapsam = 'genel' then '00000000-0000-0000-0000-000000000000'::uuid else ku end;
  if u is null then return null; end if;
  sev := oyun.yuk_seviye();
  sn := case sev when 0 then f.sn0 when 1 then f.sn1 else f.sn2 end;
  if sn <= 0 then return null; end if;
  -- İmza: yanıtın hangi "dünya durumu" için geçerli olduğu. Hesaptan ÖNCE okunur, yazarken aynısı kullanılır.
  -- secim: 0 seçimden bağımsız · 1 seçim kaydı değişince · 2 ve 3 ayrıca her seçim saatinde (sandık açılış/kapanış, sonuç) yenilenir.
  if f.secim >= 2 then
    select max(s) into b1 from unnest(a.sinirlar) s where s <= t;
    b1m := coalesce(extract(epoch from b1)::text, '');
  end if;
  if f.sinyal is not null then
    ek := ':' || coalesce((select s.rev from public.canli_sinyal s where s.anahtar = f.sinyal), 0)::text;
  end if;
  g := case f.secim when 0 then '-' when 1 then a.secim_imza else a.secim_imza || ':' || b1m end || ek;
  perform set_config(gk, coalesce(p_arg, '') || chr(1) || u::text || chr(1) || g, true);
  select k.veri, k.zaman, k.gimza into c from oyun.kalkan2_yanit k where k.user_id = u and k.anahtar = p_fn || coalesce(p_arg, '');
  if not found then return null; end if;
  if c.zaman <= t - make_interval(secs => sn) then return null; end if;
  if c.gimza <> g then
    -- 11.12.2026 KADEMELİ GEÇİŞ (yalnız 2. kademede, kişiye özel yanıtlarda): seçim saati gelince ya da sonuç yazılınca
    -- bütün oyuncuların hazır yanıtı AYNI SANİYEDE geçersiz olur ve herkes aynı anda yeniden hesap ister; çöküşü başlatan
    -- dalga budur. Bunun yerine her oyuncu, kendine özgü kısa bir süre daha bir önceki yanıtı görür: seçim ekranının
    -- kendisi (secim=3) en çok 15 sn, diğer panolar 15-75 sn. Böylece yeniden hesap bir dakikaya yayılır.
    if sev < 2 or f.secim = 0 or f.kapsam <> 'kisi' then return null; end if;
    j := case when f.secim = 3 then mod(abs(hashtext(u::text)::bigint), 16)::int else 15 + mod(abs(hashtext(u::text)::bigint), 61)::int end;
    eski := a.onceki_imza is not null and a.imza_zaman is not null and t < a.imza_zaman + make_interval(secs => j);
    if f.secim = 1 then
      uygun := eski and c.gimza = a.onceki_imza || ek;
    else
      uygun := eski and c.gimza = a.onceki_imza || ':' || b1m || ek;
      if not uygun and b1 is not null and t < b1 + make_interval(secs => j) then
        select max(s) into b2 from unnest(a.sinirlar) s where s < b1;
        b2m := coalesce(extract(epoch from b2)::text, '');
        uygun := c.gimza = a.secim_imza || ':' || b2m || ek or (eski and c.gimza = a.onceki_imza || ':' || b2m || ek);
      end if;
    end if;
    if not coalesce(uygun, false) then return null; end if;
  end if;
  if ku is not null then
    select w.zaman into y from oyun.kalkan2_yazma w where w.user_id = ku;
    -- İşlem çağrısı en geç 8 sn'de biter (statement_timeout); 9 sn sonrası hesaplanan yanıt işlemi kesin görmüştür.
    if y is not null and c.zaman <= y + interval '9 seconds' then return null; end if;
  end if;
  -- Üst düzey 'simdi' (sunucu saati) her zaman güncel döner; telefonun geri sayımları buna göre hesaplanır.
  if jsonb_typeof(c.veri) = 'object' and c.veri ? 'simdi' then
    return c.veri || jsonb_build_object('simdi', oyun.simdi());
  end if;
  return c.veri;
exception when others then
  return null;
end $$;

-- Yazma: hesaplanan yanıtı saklar. Hata olursa (salt-okunur işlem, kilit) sessizce atlar; yanıt yine döner.
create or replace function oyun.kalkan2_yaz(p_fn text, p_arg text, p_veri jsonb) returns void
language plpgsql security definer set search_path to '' as $$
declare s text := current_setting('oyun.k2g_' || p_fn, true); p text[];
begin
  if p_veri is null or s is null or s = '' then return; end if;
  p := string_to_array(s, chr(1));
  if cardinality(p) <> 3 or p[1] <> coalesce(p_arg, '') then return; end if;
  if pg_column_size(p_veri) > 800000 then return; end if;
  insert into oyun.kalkan2_yanit (user_id, anahtar, gimza, veri, zaman) values (p[2]::uuid, p_fn || coalesce(p_arg, ''), p[3], p_veri, now())
  on conflict (user_id, anahtar) do update set gimza = excluded.gimza, veri = excluded.veri, zaman = excluded.zaman
    where oyun.kalkan2_yanit.zaman < excluded.zaman;
exception when others then
  null;
end $$;

-- Aynı anda yüzlerce oyuncu aynı ORTAK yanıtı isterse yalnız biri hesaplar; diğerleri bir önceki yanıtı alır.
create or replace function oyun.kalkan2_bayat(p_fn text, p_arg text default '') returns jsonb
language sql stable security definer set search_path to '' as $$
  select k.veri from oyun.kalkan2_yanit k
   where k.user_id = '00000000-0000-0000-0000-000000000000'::uuid and k.anahtar = p_fn || p_arg
     and k.zaman > now() - interval '10 minutes'
$$;

revoke all on function oyun.kalkan2_oku(text, text), oyun.kalkan2_yaz(text, text, jsonb), oyun.kalkan2_bayat(text, text),
  oyun.kalkan2_secim_imza_yenile(), oyun.kalkan2_secim_tetik() from public, anon, authenticated;

-- PostgREST ön-istek kancası: OKUMA listesinde olmayan her /rpc çağrısı o oyuncu için "işlem yaptı" sayılır.
-- Gövde bilerek küçüktür; hata olursa isteği ASLA durdurmaz.
create or replace function public.kalkan2_kapi() returns void
language plpgsql security definer set search_path to '' as $$
declare yol text; fn text; u uuid;
begin
  -- Bu istekte kancanın çalıştığını işaretler; oyun.kalkan2_oku işaret yoksa hazır yanıt vermez.
  perform set_config('oyun.k2kapi', '1', true);
  yol := current_setting('request.path', true);
  if yol is null or left(yol, 5) <> '/rpc/' then return; end if;
  fn := substr(yol, 6);
  if exists (select 1 from oyun.kalkan2_okuma o where o.ad = fn) then return; end if;
  if not coalesce((select k.kanca from oyun.kalkan2_ayar k where k.id), false) then return; end if;
  u := auth.uid();
  if u is null then return; end if;
  insert into oyun.kalkan2_yazma (user_id, zaman) values (u, clock_timestamp())
  on conflict (user_id) do update set zaman = excluded.zaman;
exception when others then
  null;
end $$;
revoke all on function public.kalkan2_kapi() from public;
grant execute on function public.kalkan2_kapi() to anon, authenticated, service_role;

-- public.durum() için özel sarmalayıcı (kalkan2_fn.ozel = true). Genel kalıp kullanılamaz: durum her çağrıda
-- yasak/bakım/ad onayı denetimi yapar, son görülmeyi işler, sunucu saatini ve okunmamış sayılarını taze döndürür.
create or replace function oyun.kalkan2_durum_kur() returns text
language plpgsql set search_path to '' as $$
begin
  if to_regprocedure('public.durum()') is null then return 'işlev yok'; end if;
  if position('/* yuk_kalkani */' in pg_get_functiondef('public.durum()'::regprocedure)) > 0 then return 'zaten sarılı'; end if;
  if not oyun._kalkan_asil('public.durum()', 'durum_asil') then return 'asıl kopyalanamadı'; end if;
  execute $w$
create or replace function public.durum() returns jsonb
language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $fn$
/* yuk_kalkani */ /* kalkan2:durum */
-- Sarmalayıcı (11.12.2026). Asıl hesap: oyun.durum_asil(). Oyunun en sık çağrılan işlevi (oyuncu başına dakikada 1,5+).
-- Hazır yanıt dönerken de şunlar HER çağrıda yapılır: cihaz/IP yasağı, engel, bakım, ad onayı denetimi, son görülme,
-- sunucu saati ve okunmamış sayıları. Olağan dışı her durumda (profil yok, engelli, bakım, ad bekliyor) asıl işleve gidilir.
declare u uuid := auth.uid(); p oyun.profiller; t timestamptz; r jsonb;
begin
  if u is null then return oyun.durum_asil(); end if;
  r := oyun.kalkan2_oku('durum', '');
  if r is null then
    r := oyun.durum_asil();
    if jsonb_typeof(r -> 'profil') = 'object' and not (r ? 'ad_bekliyor') then
      perform oyun.kalkan2_yaz('durum', '', r);
    end if;
    return r;
  end if;
  select * into p from oyun.profiller where id = u;
  if p.id is null or coalesce(p.yasakli, false) then return oyun.durum_asil(); end if;
  perform oyun.cihaz_yasak_kapi(u, true);
  if not p.yonetici and oyun.bakim_acik() then return oyun.durum_asil(); end if;
  if exists (select 1 from oyun_yonetim.kayit_basvurulari b where b.user_id = u and b.ad_bekliyor) then return oyun.durum_asil(); end if;
  t := oyun.simdi();
  if p.son_gorulme is null or p.son_gorulme < t - interval '5 minutes' then
    update oyun.profiller set son_gorulme = t where id in (select x.id from oyun.profiller x where x.id = p.id for update skip locked);
  end if;
  return r || jsonb_build_object('simdi', t, 'okunmamis', oyun.kalkan_okunmamis(p));
end $fn$;
  $w$;
  return 'sarıldı';
end $$;
revoke all on function oyun.kalkan2_durum_kur() from public, anon, authenticated;

-- Bir işlevi sarmalar: asıl gövde oyun.<ad>_asil olur, public.<ad> önbellekli sarmalayıcıya döner.
-- Yalnız jsonb dönen işlevler. Yeniden çalıştırılabilir; sarmalayıcı zaten yerindeyse dokunmaz.
create or replace function oyun.kalkan2_sar(p_ad text) returns text
language plpgsql set search_path to '' as $$
declare f record; r regprocedure; o oid; args text; adlar text[]; cagri text := ''; anahtar text; i int; n int; govde text; asil text;
begin
  select * into f from oyun.kalkan2_fn x where x.ad = p_ad;
  if not found then return 'kayıt yok'; end if;
  if f.ozel then
    if p_ad = 'durum' then return oyun.kalkan2_durum_kur(); end if;
    return 'özel';
  end if;
  r := to_regprocedure(f.imza);
  if r is null then return 'işlev yok: ' || f.imza; end if;
  o := r::oid;
  if (select pg_get_function_result(o)) <> 'jsonb' then return 'jsonb değil'; end if;
  if position('/* yuk_kalkani */' in pg_get_functiondef(o)) > 0 then return 'zaten sarılı'; end if;
  asil := p_ad || '_asil';
  if not oyun._kalkan_asil(f.imza, asil) then return 'asıl kopyalanamadı'; end if;
  select pg_get_function_arguments(o), p.proargnames, p.pronargs into args, adlar, n from pg_proc p where p.oid = o;
  if n > 0 then
    if adlar is null or cardinality(adlar) < n then return 'adsız parametre'; end if;
    for i in 1 .. n loop
      if adlar[i] is null or adlar[i] = '' then return 'adsız parametre'; end if;
      cagri := cagri || case when i > 1 then ', ' else '' end || quote_ident(adlar[i]);
    end loop;
    anahtar := $q$'|' || md5(row($q$ || cagri || $q$)::text)$q$;
  else
    anahtar := $q$''$q$;
  end if;
  if f.kapsam = 'genel' then
    govde := format($w$
create or replace function public.%1$I(%2$s) returns jsonb
language plpgsql security definer set search_path to '' as $fn$
/* yuk_kalkani */ /* kalkan2:genel */
-- Sarmalayıcı (11.12.2026). Asıl hesap: oyun.%3$I. Yanıt bütün oyuncular için ortaktır; süreler oyun.kalkan2_fn'de.
declare a text := %4$s; r jsonb;
begin
  r := oyun.kalkan2_oku(%5$L, a);
  if r is not null then return r; end if;
  if not pg_try_advisory_xact_lock(hashtext('kalkan2:' || %5$L || a)) then
    r := oyun.kalkan2_bayat(%5$L, a);
    if r is not null then return r; end if;
  end if;
  r := oyun.%3$I(%6$s);
  perform oyun.kalkan2_yaz(%5$L, a, r);
  return r;
end $fn$;
$w$, p_ad, args, asil, anahtar, p_ad, cagri);
  else
    govde := format($w$
create or replace function public.%1$I(%2$s) returns jsonb
language plpgsql security definer set search_path to '' as $fn$
/* yuk_kalkani */ /* kalkan2:kisi */
-- Sarmalayıcı (11.12.2026). Asıl hesap: oyun.%3$I. Yanıt oyuncuya özeldir; oyuncu bir işlem yapınca,
-- bir seçim saati geçince ya da süre dolunca yeniden hesaplanır. Süreler oyun.kalkan2_fn'de.
declare a text := %4$s; r jsonb;
begin
  r := oyun.kalkan2_oku(%5$L, a);
  if r is not null then return r; end if;
  r := oyun.%3$I(%6$s);
  perform oyun.kalkan2_yaz(%5$L, a, r);
  return r;
end $fn$;
$w$, p_ad, args, asil, anahtar, p_ad, cagri);
  end if;
  execute govde;
  return 'sarıldı';
end $$;

-- Sarmayı geri alır: asıl gövde yeniden public.<ad> olur (acil durum / geliştirme için).
create or replace function oyun.kalkan2_coz(p_ad text) returns text
language plpgsql set search_path to '' as $$
declare f record; r regprocedure; asil regprocedure; d text; eski text; kon int;
begin
  select * into f from oyun.kalkan2_fn x where x.ad = p_ad;
  if not found then return 'kayıt yok'; end if;
  r := to_regprocedure(f.imza);
  if r is null then return 'işlev yok'; end if;
  if position('/* kalkan2:' in pg_get_functiondef(r)) = 0 then return 'sarılı değil'; end if;
  select to_regprocedure('oyun.' || quote_ident(p.proname || '_asil') || '(' || oidvectortypes(p.proargtypes) || ')') into asil from pg_proc p where p.oid = r;
  if asil is null then return 'asıl yok'; end if;
  d := pg_get_functiondef(asil);
  eski := 'FUNCTION oyun.' || quote_ident(p_ad || '_asil') || '(';
  kon := position(eski in d);
  if kon = 0 then return 'başlık bulunamadı'; end if;
  execute overlay(d placing 'FUNCTION public.' || quote_ident(p_ad) || '(' from kon for length(eski));
  return 'çözüldü';
end $$;

-- Kendini onarma + bakım: başka bir güncelleme sarmalayıcıyı ezerse yeniden sarar; eski kayıtları siler;
-- yeni eklenen salt-okunur (STABLE/IMMUTABLE) işlevleri okuma listesine alır.
create or replace function oyun.kalkan2_bakim() returns jsonb
language plpgsql security definer set search_path to '' as $$
declare f record; s text; onarilan text[] := '{}'; silinen int; eklenen int;
begin
  -- Ön-istek kancası HER istekte çalışır. Çalıştırma izni alınırsa (ör. 159_rpc_yuzey yeniden uygulanır ve listede yoksa)
  -- BÜTÜN istekler düşer; rol ayarı silinirse önbellek kendini kapatır (kalkan2_oku) ve yük koruması kalkar.
  -- İkisi de burada kendiliğinden onarılır (en geç 5 dk). Kancayı bilerek kapatmak için: kalkan2_ayar.kanca = false.
  begin
    if not has_function_privilege('authenticated', 'public.kalkan2_kapi()', 'execute')
       or not has_function_privilege('anon', 'public.kalkan2_kapi()', 'execute') then
      grant execute on function public.kalkan2_kapi() to anon, authenticated, service_role;
      onarilan := onarilan || 'izin:kalkan2_kapi'::text;
    end if;
    if coalesce((select k.kanca from oyun.kalkan2_ayar k where k.id), false)
       and not exists (select 1 from pg_roles r where r.rolname = 'authenticator'
                        and 'pgrst.db_pre_request=public.kalkan2_kapi' = any (coalesce(r.rolconfig, '{}'::text[]))) then
      alter role authenticator set pgrst.db_pre_request = 'public.kalkan2_kapi';
      notify pgrst, 'reload config';
      onarilan := onarilan || 'ayar:on_istek_kancasi'::text;
    end if;
  exception when others then
    raise warning 'kalkan2_bakim: kanca onarımı: %', sqlerrm;
  end;
  for f in select x.ad from oyun.kalkan2_fn x where x.aktif loop
    begin
      s := oyun.kalkan2_sar(f.ad);
      if s = 'sarıldı' then onarilan := onarilan || f.ad; end if;
    exception when others then
      raise warning 'kalkan2_bakim: % sarılamadı: %', f.ad, sqlerrm;
    end;
  end loop;
  delete from oyun.kalkan2_yanit k where k.zaman < now() - interval '30 minutes';
  get diagnostics silinen = row_count;
  delete from oyun.kalkan2_yazma w where w.zaman < now() - interval '2 hours';
  insert into oyun.kalkan2_okuma (ad, kaynak)
  select p.proname, 'otomatik' from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prokind = 'f'
   group by p.proname having bool_and(p.provolatile in ('s', 'i'))
  on conflict (ad) do nothing;
  get diagnostics eklenen = row_count;
  perform oyun.kalkan2_secim_imza_yenile();
  return jsonb_build_object('onarilan', onarilan, 'silinen', silinen, 'okuma_eklenen', eklenen);
end $$;
revoke all on function oyun.kalkan2_sar(text), oyun.kalkan2_coz(text), oyun.kalkan2_bakim() from public, anon, authenticated;

-- ───────────────────────── KAYIT: hangi işlev, hangi sürelerle ─────────────────────────
-- (ad, imza, kapsam, kademe 0/1/2 süresi sn, aktif, açıklama, sinyal, özel, seçim bağı 0-3)
insert into oyun.kalkan2_fn (ad, imza, kapsam, sn0, sn1, sn2, aktif, aciklama, sinyal, ozel, secim) values
  ('adayliklarim', 'public.adayliklarim()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('adliye_durum', 'public.adliye_durum()', 'kisi', 90, 300, 900, true, 'Adliye', null, false, 1),
  ('akis_gundem', 'public.akis_gundem()', 'genel', 60, 180, 600, true, 'Gündem etiketleri (ortak)', null, false, 0),
  ('akis_liste', 'public.akis_liste(text, text, bigint, integer)', 'kisi', 90, 300, 600, true, 'Kürsü listesi; yeni paylaşım sinyaliyle yenilenir', 'kursu:akis', false, 0),
  ('ara_mv_durum', 'public.ara_mv_durum()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('avukat_durum', 'public.avukat_durum()', 'kisi', 90, 300, 900, true, 'Adliye', null, false, 1),
  ('bakan_tekliflerim', 'public.bakan_tekliflerim()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1),
  ('bakanlik_etkinlikleri', 'public.bakanlik_etkinlikleri(integer)', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('baro_durum', 'public.baro_durum()', 'kisi', 90, 300, 900, true, 'Adliye', null, false, 0),
  ('bekleyen_islerim', 'public.bekleyen_islerim()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 2),
  ('bildirim_yeniler', 'public.bildirim_yeniler(integer)', 'kisi', 20, 60, 180, false, 'KAPALI: bildirim kutusu açılınca hemen sıfırlanmalı', null, false, 2),
  ('bos_makam_firsatlari', 'public.bos_makam_firsatlari()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('cb_yardimcisi_tekliflerim', 'public.cb_yardimcisi_tekliflerim()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1),
  ('cimer', 'public.cimer()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 1),
  ('denge_paneli', 'public.denge_paneli()', 'kisi', 90, 300, 900, true, 'Ekonomi', null, false, 0),
  ('dernek_akis', 'public.dernek_akis(integer)', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('durum', 'public.durum()', 'kisi', 8, 30, 150, true, 'Ana durum; özel sarmalayıcı (yasak/bakım denetimi, son görülme, saat ve okunmamışlar her çağrıda)', null, true, 3),
  ('ek_is_ozet', 'public.ek_is_ozet()', 'kisi', 90, 300, 600, false, 'KAPALI: süre dolunca düğme açan yanıt (hazır bayrağı), önbelleğe alınmaz', null, false, 2),
  ('fiyat_tarifesi', 'public.fiyat_tarifesi()', 'kisi', 90, 300, 900, true, 'Ekonomi', null, false, 0),
  ('gorev_tercihi_bekleyen', 'public.gorev_tercihi_bekleyen()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1),
  ('gozalti_durumum', 'public.gozalti_durumum()', 'kisi', 15, 45, 180, true, 'Bana gelenler', null, false, 1),
  ('gun_ozeti', 'public.gun_ozeti()', 'genel', 60, 180, 600, true, 'Günün özeti (ortak)', null, false, 0),
  ('gundem_dernek_secimler', 'public.gundem_dernek_secimler()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('haberler', 'public.haberler(integer)', 'genel', 20, 45, 120, true, 'Haber akışı (ortak)', null, false, 1),
  ('ifade_cagrilari', 'public.ifade_cagrilari()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1),
  ('ihaleler', 'public.ihaleler()', 'kisi', 20, 60, 180, true, 'Gündem', null, false, 0),
  ('ilk_adimlar', 'public.ilk_adimlar()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('ittifak_bilgi', 'public.ittifak_bilgi(bigint)', 'kisi', 90, 300, 600, true, 'Parti', null, false, 2),
  ('kanunlar', 'public.kanunlar(integer)', 'kisi', 30, 90, 300, true, 'Kanun listesi', null, false, 1),
  ('kitap_rekabet', 'public.kitap_rekabet()', 'kisi', 30, 180, 600, true, 'Kitap (hesabı ~0,6-1 sn süren pano)', null, false, 0),
  ('kriz_merkezi', 'public.kriz_merkezi()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 1),
  ('kursu_akis', 'public.kursu_akis(text, text, integer)', 'kisi', 90, 300, 600, true, 'Kürsü akışı; yeni paylaşım sinyaliyle yenilenir', 'kursu:akis', false, 0),
  ('kursu_gundem', 'public.kursu_gundem()', 'kisi', 90, 300, 600, true, 'Kürsü', null, false, 0),
  ('m2_genel', 'public.m2_genel()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('magaza_rozetler', 'public.magaza_rozetler()', 'genel', 60, 180, 600, true, 'Mağaza rozetleri (ortak)', null, false, 0),
  ('mazbatalar', 'public.mazbatalar(text)', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('meclis', 'public.meclis()', 'genel', 60, 180, 600, true, 'Meclis sandalye dağılımı (ortak)', null, false, 1),
  ('meclis_baskanlik', 'public.meclis_baskanlik()', 'kisi', 12, 45, 120, true, 'Meclis', null, false, 0),
  ('meclis_oturum', 'public.meclis_oturum()', 'kisi', 15, 45, 240, true, 'Meclis oturum durumu', null, false, 1),
  ('miting_haklarim', 'public.miting_haklarim()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('mitingler', 'public.mitingler()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 1),
  ('muzik_durum', 'public.muzik_durum()', 'kisi', 20, 60, 120, true, 'Medya', null, false, 1),
  ('nobetci_panel', 'public.nobetci_panel()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1),
  ('ogretici_durum', 'public.ogretici_durum()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 1),
  ('oyuncu_nisanlari', 'public.oyuncu_nisanlari(text)', 'genel', 60, 180, 600, true, 'Oyuncu nişanları (ortak)', null, false, 0),
  ('oyuncu_parti_gecmisi', 'public.oyuncu_parti_gecmisi(text)', 'kisi', 90, 300, 900, true, 'Profil', null, false, 0),
  ('parti_kimlikleri', 'public.parti_kimlikleri()', 'genel', 60, 180, 600, true, 'Parti kimlikleri (ortak)', null, false, 1),
  ('partiler', 'public.partiler()', 'genel', 60, 180, 600, true, 'Parti listesi (ortak)', null, false, 1),
  ('piyasa_panosu', 'public.piyasa_panosu()', 'kisi', 45, 180, 600, true, 'Ekonomi', null, false, 0),
  ('referandumlar', 'public.referandumlar(integer)', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('resmi_kabul_davetlerim', 'public.resmi_kabul_davetlerim()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 0),
  ('resmi_program_panel', 'public.resmi_program_panel()', 'kisi', 90, 300, 900, true, 'Devlet', null, false, 1),
  ('sandik_ozet', 'public.sandik_ozet()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 3),
  ('secim_ayrintili_sonuclar', 'public.secim_ayrintili_sonuclar(bigint)', 'kisi', 90, 300, 900, true, 'Seçim sonuç ayrıntısı', null, false, 1),
  ('secim_detay', 'public.secim_detay(bigint)', 'kisi', 5, 25, 40, true, 'Klasik seçim ekranı (eski telefon sürümleri 15-19 sn''de bir yoklar)', null, false, 3),
  ('sinema_durum', 'public.sinema_durum()', 'kisi', 20, 60, 120, true, 'Medya', null, false, 1),
  ('siyaset_merkezi_ozet', 'public.siyaset_merkezi_ozet()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 2),
  ('siyasi_hafta', 'public.siyasi_hafta()', 'kisi', 90, 300, 600, true, 'Gündem', null, false, 0),
  ('tbmm_ozet', 'public.tbmm_ozet()', 'kisi', 90, 300, 900, true, 'Meclis', null, false, 1),
  ('tesis_durum', 'public.tesis_durum(smallint)', 'kisi', 20, 60, 120, true, 'Ekonomi', null, false, 1),
  ('tv_canli_ozet', 'public.tv_canli_ozet()', 'kisi', 20, 60, 180, true, 'Canlı TV özeti', null, false, 0),
  ('yayin_haklari', 'public.yayin_haklari()', 'kisi', 90, 300, 600, true, 'Medya', null, false, 1),
  ('yonetim_gozalti_kota', 'public.yonetim_gozalti_kota()', 'kisi', 20, 60, 180, true, 'Bana gelenler', null, false, 1)
on conflict (ad) do update set imza = excluded.imza, kapsam = excluded.kapsam, sn0 = excluded.sn0, sn1 = excluded.sn1, sn2 = excluded.sn2,
  aktif = excluded.aktif, aciklama = excluded.aciklama, sinyal = excluded.sinyal, ozel = excluded.ozel, secim = excluded.secim;

-- ───────────────────────── OKUMA LİSTESİ: "oyuncu işlem yaptı" SAYILMAYAN çağrılar ─────────────────────────
-- Listede OLMAYAN her /rpc çağrısı o oyuncunun bütün hazır yanıtlarını geçersiz kılar (güvenli taraf).
-- Listede olanlar: salt-okunur panolar, kaldırılmış/yalnız hata veren eski işlevler, hesap/teklif önizlemeleri,
-- sohbet-mesaj çağrıları (hiçbir pano yanıtını değiştirmez) ve uygulamanın her açılışta yaptığı kayıt çağrıları.
-- STABLE/IMMUTABLE tanımlı işlevler kalkan2_bakim tarafından kendiliğinden eklenir ('otomatik').
-- YENİ bir işlem (yazma) işlevi eklerken bir şey yapmak gerekmez. Yeni bir salt-okunur VOLATILE pano sık yoklanıyorsa buraya eklenir.
insert into oyun.kalkan2_okuma (ad, kaynak)
select btrim(x), 'elle' from unnest(string_to_array(
'adliye_hakim_al,adliye_temsil_yetkisi,admin_akis_sikayetleri,admin_kayit_basvurulari,admin_masak,admin_mod_ekip,admin_mod_kayit,admin_mod_tarafsizlik,admin_moderatorler,admin_oyuncu,admin_ozet,admin_sikayetler,admin_supheler,admin_transferler,ajans_gundem,ajans_haberler,ajans_liste,aktarim_hakki,anket_durum,arsa_teklif,ay_raporu,bagis_gecmisim,bagis_hedefleri,bakan_adaylari,bakan_sorulari,bakan_tekliflerim,bakanlik_paneli,banka_mevduat_teklif,banka_mevduat_yatir,banka_sube,banka_yonetilen_liste,banka_yonetim_panel,basarimlar,basin,basin_tiraj,bel_destek_durum,belediye_paneli,belediye_tahvilleri,bildirim_kutusu,bildirim_yeniler,borc_affi_karar,borc_affi_kararname,borc_affi_onizle,borsa_liste,borsa_sirket,bos_makamlar,butce_raporu,canli_yayin_tepki,canli_yayin_yaz,cb_bagimsiz_kampanyalar,cb_destek_secenekleri,cek_ek_panel,cek_hedef_ara,cek_panel,cek_ticaret_panel,cek_toptan_panel,cevrimici_oyuncular,cihaz_kaydet,davet_bilgim,dergi_kazanc_cek,dergi_raf,dergi_sayi_detay,dernek_detay,destek_taleplerim,destekci_duvari,disiplin_durum,durum,ek_is_paneli,eko_emlak_panel,eko_otomasyon_panel,eko_panel,eko_ticaret_panel,eko_vergi_panel,ekonomi_yasa_durum,engellenenler,finans_denetim_ozet,gazete,gazete_detay,gazete_kose_yorumlar,gb_istifa_adaylar,gecmis_secimler,genel_merkez,gk_birlesimler,gk_durum,gk_gg_liste,gk_salon_harita,gk_tutanak_oku,gorevlerim,grup_duyurulari,haberler,halka_arz_durum,halka_arz_hesapla,halka_arz_liste,harita,hayat,hayir_il,hb_detay,hb_liste,ib_hesap_ozet,icisleri_anlasma_rapor,icra_baslatilabilir,icra_dosya_panel,icra_varliklar,ihale_ekrani,ihaleler,il_bagis_durum,il_detay,il_tasinma_bilgisi,ilan_detay,ilan_hesabim,ilan_meydani,ilan_varliklarim,ilk_adimlar,isen_aday_cekil,istemci_bildir,ittifak_bilgi,ittifak_masasi,kabine,kalkan2_kapi,kamu_butce_panel,kamu_kurum_panel,kamu_toptan_panel,kanun_detay,kanunlar,kararnameler,kariyer_karti,kart_panel,kart_pos_bekleyen,kayit_basvur,kazikazan_durum,kazikazan_oyna,kitap_rekabet,kom_salon,komisyon_kanun,komisyon_rapor,komisyonlar,konkordato_durum,konkordato_ekrani,kredi_uygunluk,kriz_merkezi,kursu_bildirimler,kutlama_goruldu,maas_durum,magaza,magaza_durum,mahkeme_meclis_secim_durum,mahkeme_toplu_durum,manset_onay_liste,masak_incele_detay,masak_incele_durum,masak_incele_liste,masak_liste,masak_mali_dosya,masak_riskli,mazbatalar,meclis,meclis_arastirma_detay,meclis_arastirma_rapor,meclis_baskanlik,meclis_rehber,medya_devirlerim,medya_vitrin,merkez_bankasi,mesaj_duzenleme_gecmisi,mesaj_tepki_ver,meslek_panel,mevzuat,mevzuat_onizle,mod_cihaz_yasaklari,mod_destek,mod_dosya,mod_kursu_kaldirilanlar,mod_merkez,mod_sohbet_nobeti,mod_talepler,mulk_il_satin_al,mulk_ilan_satin_al,mulk_ilan_ver,mulk_liste,mulk_satin_al,muzayede_koleksiyonum,muzayede_lot,muzayede_salon,muzayede_siralama,npc_isletme_panel,oda_panel,ogretici_durum,onsecim_esitlik_bekleyen,ortak_sirket_panel,oturum_kaydet,oyb_bilgi_bekleyen,oyb_bilgi_dokumu,oyb_hesap_bilgi_dokum,oyb_icra_dosyalar,oyb_icra_haciz_liste,oyb_kredi_ekler,oyb_kredi_masasi,oyb_kredi_plan,oyb_liste,oyb_teklif,oyb_urunler,oyb_yonetim,oyuncu_banka_liste,oyuncu_kart,ozel_liste,ozel_oku,ozel_yanitla,ozel_yasa_durum,ozel_yaz,pano_vitrin,parti_aday_il,parti_aday_kart,parti_aday_panel,parti_destek,parti_detay,parti_finans_durum,parti_isbirligi_durum,parti_kapatma_davalari,parti_kasa,parti_kasa_defteri,parti_kimlik_durum,parti_kur,parti_miting_bilgi,parti_tuzuk,parti_ucret_tarife,partiler,pazar_danisman,pazar_detay,pazar_harita,pazar_katalog,pdk_benim,pdk_panel,piyango_bilet_al,piyango_durum,piyasa_durum,piyasa_panosu,piyasa_raporu,politika_onizle,pos_banka_panel,push_al,push_bitti,referandum_detay,referandumlar,rekabet_ekrani,rozetler,secim_detay,secim_gecesi_aktif,secim_gecesi_aktif_bel,secim_sonuc_vitrini,secim_yayini,secim_yayini_tekrar,sendika_panel,siralamalar,sirket_finans_ozeti,sirket_hisse_pazar,sirket_insaat_portfoyu,sirket_insaat_ruhsat_teklif,sirket_insaat_teklif,sirket_karnesi,sirket_kasa_bilgi,sirket_liste,sirket_sube_finans,sirket_sube_teklif,sirket_yerleri,siyasi_bagislar,siyasi_sistem,sohbet_grup_kesfet,sohbet_oku,sohbet_ozet,sohbet_yanitla,sohbet_yaz,sokak_bedel_ozet,sokak_bedel_panel,sokak_denetim_oku,sokak_denge_panel,sokak_doruk_ozet,sokak_doruk_panel,sokak_ek_panel,sokak_eylem_detay_panel,sokak_eylem_merkezi,sokak_eylemler,sokak_finans_panel,sokak_heyet_rapor,sokak_hukumet_panel,sokak_katilim_liste,sokak_kaynak_ozet,sokak_kriz_harita,sokak_masa_panel,sokak_merkez_panel,sokak_meydan_panel,sokak_org_panel,sokak_saha_panel,sokak_sert_panel,sokak_sohbet_oku,sokak_tedbir_panel,sokak_uzlasma_panel,sos_dernek_durum,sos_dilekce_gonder,sos_dilekceler,sos_haberler,sos_imza_kampanyalari,sos_parti_imza_durum,sos_roportajlar,spk_ekrani,surum,tbmm_meclis_siralama,tbmm_ozet,tbmm_sorular,tbmm_vekil_karne,teskilatlar,ticaret_gecmisim,tv_canli,tv_detay,tv_emoji,tv_kanal_detay,tv_kanal_ek,tv_kutu_durum,tv_liste,tv_liste_ek,tv_reklam_kaynak,tv_soru_listesi,tv_tepki,tv_yaz,tv_yorum_yaz,uc_etkinlik_panel,uc_kitap_panel,uc_medya_panel,uc_tarim_panel,ulke_karnesi,ulusal_kriz,uzaktan_kontrol_ayarlari,vaat_hesapla,vaat_secenekleri,vaatlerim,valilik_butce,vatandaslik,vekalet_paneli,vekil_oy_kaydi,vergi_karnem,yatirim_kasam,yatirim_kredisi_panel,yatirim_pazar_panel,yayin_haklari,yk_degisiklikler,yk_ek_is_liste,yk_makamlar,yk_oyuncu,yk_oyuncular,yk_ozet,yk_satislar,yk_secimler,yk_sistem_hatalari,yk_tablo,yk_tablolar,yk_uygulama_ayarlari,yonetim_hediyeleri,yp_asistan_gecmis,yp_ayar_gecmis,yp_ayarlar,yp_ben,yp_dernekler,yp_destek,yp_duyurular,yp_ekonomi,yp_islemler,yp_olaylar,yp_oy_teshis,yp_oyuncu,yp_oyuncu_ara,yp_oyuncular,yp_pano,yp_parti,yp_secim,yp_secimler,yp_sirketler,yp_sistem,yp_siyaset,yp_sozluk,yp_tutarlilik'
, ',')) x
on conflict (ad) do nothing;

-- ───────────────────────── SARMA ─────────────────────────
-- Kayıttaki bütün etkin işlevleri sarar (zaten sarılı olana dokunmaz). Kapalı (aktif=false) olanlar sarılmaz.
do $$
declare f record; s text;
begin
  for f in select ad from oyun.kalkan2_fn where aktif order by ad loop
    begin
      s := oyun.kalkan2_sar(f.ad);
      if s not in ('sarıldı', 'zaten sarılı') then raise notice 'kalkan2: % -> %', f.ad, s; end if;
    exception when others then
      raise notice 'kalkan2: % sarılamadı: %', f.ad, sqlerrm;
    end;
  end loop;
end $$;

-- PostgREST ön-istek kancası (rol ayarı; her bağlantıda geçerli olur).
alter role authenticator set pgrst.db_pre_request = 'public.kalkan2_kapi';
notify pgrst, 'reload config';

-- ───────────────────────── YÜK NABZI: kritik anda kalabalık GELMEDEN 2. kademe ─────────────────────────
create or replace function oyun.yuk_nabiz() returns integer
language plpgsql security definer set search_path to '' as $$
declare a int; y int; top numeric := 0; ymax int := 0; i int; olc numeric; sev int; d oyun.yuk_durum; pen boolean; krit boolean; yeni int; sak int;
begin
  for i in 1..3 loop
    perform pg_stat_clear_snapshot();
    select count(*) filter (where s.state = 'active'),
           count(*) filter (where s.state = 'active' and clock_timestamp() - s.query_start > interval '1 second')
      into a, y from pg_stat_activity s where s.usename = 'authenticator';
    top := top + a; ymax := greatest(ymax, y);
    if i < 3 then perform pg_sleep(0.7); end if;
  end loop;
  olc := round(top / 3, 1);
  -- Sunucu 2 çekirdekli: ortalama 4 eşzamanlı istek "iki kat dolu" demektir.
  sev := case when ymax >= 6 or olc >= 10 then 2 when ymax >= 2 or olc >= 4 then 1 else 0 end;
  -- Seçim saatleri: sandık kapanmadan 2 saat önce başlar, sonuçtan 25 dk sonra biter; bu aralıkta en az 1. kademe.
  pen := exists (select 1 from oyun.secimler s
                  where s.oy_bit is not null
                    and now() >= s.oy_bit - interval '2 hours'
                    and now() <= coalesce(s.sonuc_at, s.oy_bit) + interval '25 minutes'
                    and not coalesce(s.sonuc ? 'iptal', false));
  -- 11.12.2026 KRİTİK AN: sandığın kapanışı ve sonuç saati herkesin aynı anda geldiği iki andır. Kalabalık GELMEDEN
  -- 2. kademeye geçilir (kapanıştan 90 sn önce - 6 dk sonra; sonuçtan 90 sn önce - 12 dk sonra). Ölçüme göre davranmak
  -- 10-30 sn geç kalıyordu; o sürede kuyruk oluşuyor ve sunucu toparlanamıyordu. Yalnız geniş katılımlı seçimlerde.
  krit := exists (select 1 from oyun.secimler s
                   where not coalesce(s.sonuc ? 'iptal', false)
                     and ((s.oy_bit is not null and now() >= s.oy_bit - interval '90 seconds' and now() <= s.oy_bit + interval '6 minutes')
                       or (s.sonuc_at is not null and now() >= s.sonuc_at - interval '90 seconds' and now() <= s.sonuc_at + interval '12 minutes'))
                     and (s.tur in ('mv', 'cb', 'cb2', 'mv_ara', 'mv_on', 'cb_on')
                       or (s.hedef_il_id is null and s.hedef_parti_id is null)
                       or (select count(*) from oyun.secimler c where c.oy_bit = s.oy_bit) >= 3));
  if pen then sev := greatest(sev, 1); end if;
  if krit then sev := 2; end if;
  select * into d from oyun.yuk_durum where id = 1;
  if not found then
    insert into oyun.yuk_durum(id, seviye, olcum, yavas, sakin, pencere, zaman) values (1, sev, olc, ymax, 0, pen, now())
    on conflict (id) do nothing;
    return sev;
  end if;
  if sev >= d.seviye then yeni := sev; sak := 0;
  elsif d.sakin >= 2 then yeni := d.seviye - 1; sak := 0;   -- üç sakin ölçümden sonra bir kademe iner
  else yeni := d.seviye; sak := d.sakin + 1; end if;
  if pen then yeni := greatest(yeni, 1); end if;
  if krit then yeni := 2; end if;
  update oyun.yuk_durum set seviye = yeni, olcum = olc, yavas = ymax, sakin = sak, pencere = pen, zaman = now() where id = 1;
  if yeni is distinct from d.seviye then
    insert into oyun.yuk_gecmis(seviye, olcum, yavas, pencere) values (yeni, olc, ymax, pen);
  end if;
  return yeni;
end $$;

-- ───────────────────────── MEVCUT İŞLEVLERE KÜÇÜK YAMALAR (yeniden çalıştırılabilir) ─────────────────────────
do $$
declare d text;
begin
  -- Canlı seçim yayını: bir sandık açılınca yalnız BİR istek yeni tabloyu hesaplar; diğerleri bir öncekini alır.
  d := pg_get_functiondef('public.secim_yayini(bigint)'::regprocedure);
  if position('/* tek_hesap */' in d) = 0 then
    d := replace(d,
      $a$    if govde is null then
      govde := oyun.secim_yayini_yaris($a$,
      $b$    /* tek_hesap */
    -- 11.12.2026: bir sandık açılınca bütün izleyiciler aynı saniyede yeni tabloyu ister. Yalnız BİR istek hesaplar;
    -- diğerleri bir önceki tabloyu alır (birkaç saniye sonra yenisini görür). Kesin sonuçta herkes kesin tabloyu alır.
    if govde is null and not kesin and not pg_try_advisory_xact_lock(hashtext('secim_yayini:' || r.id)) then
      govde := oyun.onbellek_oku('secim_yayini_son:' || r.id);
    end if;
    if govde is null then
      govde := oyun.secim_yayini_yaris($b$);
    d := replace(d,
      $a$interval '20 seconds' else interval '90 seconds' end);
    end if;$a$,
      $b$interval '20 seconds' else interval '90 seconds' end);
      if not kesin then perform oyun.onbellek_yaz('secim_yayini_son:' || r.id, govde, interval '10 minutes'); end if;
    end if;$b$);
    if position('/* tek_hesap */' in d) > 0 and position('secim_yayini_son:' in d) > 0 then execute d; end if;
  end if;

  -- Sohbet listeleri (kalkan v1): yoğunlukta daha uzun süre aynı yanıt. Kendi kutusu/üyeliği değişince imza zaten değişir.
  d := pg_get_functiondef('public.ozel_liste()'::regprocedure);
  if position('case sev when 0 then 30 when 1 then 60 else 120 end' in d) > 0 then
    d := replace(d, 'case sev when 0 then 30 when 1 then 60 else 120 end', 'case sev when 0 then 90 when 1 then 240 else 600 end');
    d := replace(d, 'en çok 30 sn (yoğunlukta 60/120 sn)', 'en çok 90 sn (yoğunlukta 240/600 sn)');
    execute d;
  end if;
  d := pg_get_functiondef('public.sohbet_ozet()'::regprocedure);
  if position('case sev when 0 then 0 when 1 then 15 else 30 end' in d) > 0 or position('case sev when 0 then 12 when 1 then 30 else 60 end' in d) > 0 then
    d := replace(d, 'case sev when 0 then 0 when 1 then 15 else 30 end', 'case sev when 0 then 12 when 1 then 45 else 150 end');
    d := replace(d, 'case sev when 0 then 12 when 1 then 30 else 60 end', 'case sev when 0 then 12 when 1 then 45 else 150 end');
    execute d;
  end if;
  d := pg_get_functiondef('oyun.kalkan_kur()'::regprocedure);
  d := replace(d, 'case sev when 0 then 30 when 1 then 60 else 120 end', 'case sev when 0 then 90 when 1 then 240 else 600 end');
  d := replace(d, 'en çok 30 sn (yoğunlukta 60/120 sn)', 'en çok 90 sn (yoğunlukta 240/600 sn)');
  d := replace(d, 'case sev when 0 then 0 when 1 then 15 else 30 end', 'case sev when 0 then 12 when 1 then 45 else 150 end');
  d := replace(d, 'case sev when 0 then 12 when 1 then 30 else 60 end', 'case sev when 0 then 12 when 1 then 45 else 150 end');
  execute d;
  d := pg_get_functiondef('oyun.kalkan_okunmamis(oyun.profiller)'::regprocedure);
  if position('case sev when 0 then 0 when 1 then 30 else 60 end' in d) > 0 then
    execute replace(d, 'case sev when 0 then 0 when 1 then 30 else 60 end', 'case sev when 0 then 0 when 1 then 30 else 120 end');
  end if;
end $$;

-- ───────────────────────── ZAMANLANMIŞ İŞLER ─────────────────────────
-- Bakım 5 dakikada bir. Ağır yenileme işleri 2. kademede (seçim anı) bekler ya da seyrekleşir.
do $$
declare j record;
begin
  if not exists (select 1 from cron.job where jobname = 'kalkan2-bakim') then
    perform cron.schedule('kalkan2-bakim', '4-59/5 * * * *', 'select oyun.kalkan2_bakim()');
  end if;
  for j in select * from (values
      ('meclis_onbellek', 'select oyun.meclis_onbellek_yenile() where oyun.yuk_seviye() < 2 or extract(second from now()) < 15'),
      ('kursu-skor-onbellek', 'select oyun.kursu_skor_hesapla() where oyun.yuk_seviye() < 2 or extract(minute from now())::int % 5 = 0'),
      ('baro-baskan-onbellek', 'select oyun.baro_baskan_onbellek_yenile() where oyun.yuk_seviye() < 2 or extract(minute from now())::int % 5 = 0'),
      ('siralamalar-onbellek', 'select oyun.siralamalar_yenile() where oyun.yuk_seviye() < 2')) v(ad, komut) loop
    perform cron.alter_job(job_id := c.jobid, command := j.komut) from cron.job c where c.jobname = j.ad and c.command is distinct from j.komut;
  end loop;
end $$;
