-- 02.12.2026: TELEFON BİLDİRİMLERİ (FCM) AÇILIŞI + BİLDİRİM SÜZGECİ
-- Altyapı 08_asama3.sql'de vardı (kuyruk, konu aboneliği, push_al/push_bitti, push-gonder fonksiyonu) ama hiç açılmamıştı.
-- Ölçüm (canlı, 01–02.12): oyun içi bildirim kişi başı günde medyan 12, %90'lık dilim 81 (her kanun teklifi 550 vekile,
-- "X partimizden ayrıldı" gibi parti haberleri yüzlerce üyeye). Hepsi telefona giderse oyuncu uygulamayı siler.
-- Süzgeç (1.000+ aktif oyuncu ölçeği; ayarlar tek satır oyun.push_ayar):
--   * Düşük öncelik (kanun teklifi duyuruları, toplantı yeter sayısı) telefona gitmez, oyun içinde kalır.
--   * Aynı metin aynı anda 20+ kişiye yazıldıysa "toplu": kişi başı günde 2, aralarında 3 saat. Önemli toplu
--     bildirimler (Meclis yoklaması, oylama başladı) kişisel sayılır.
--   * Kişisel: aynı kişiye 10 dakikada en çok 1, günde 8. Kişisel + toplu günde en çok 10.
--   * Özel mesaj: aynı göndericiden 10 dakikada 1, günde 15.
--   * Konu (herkese/ile/partiye): propaganda konusu başına günde 3 ve 60 dk ara; duyuru günde 4; seçim (s_tum) günde 10.
--   * Sessiz saat 00:00–08:00 (TR): seçim, duyuru ve kişisel bildirimler 08:00'e ertelenir; özel mesaj, propaganda
--     ve toplu bildirimler gönderilmez (oyun içinde durur).
-- Oyuncu verisine dokunmaz. Gizli anahtar (push_gizli) depoya yazılmaz; sunucuda rastgele üretilir.

create extension if not exists pg_net with schema extensions;

create table if not exists oyun.push_ayar(
  id int primary key default 1 check (id = 1),
  sessiz_bas int not null default 0,
  sessiz_bit int not null default 8,
  kisisel_gun int not null default 8,
  kisisel_ara_dk int not null default 10,
  toplu_gun int not null default 2,
  toplu_ara_dk int not null default 180,
  toplu_esik int not null default 20,
  kisi_gun int not null default 10,
  ozel_gun int not null default 15,
  ozel_ara_dk int not null default 10,
  propaganda_gun int not null default 3,
  propaganda_ara_dk int not null default 60,
  secim_konu_gun int not null default 4,
  secim_tum_gun int not null default 10,
  duyuru_gun int not null default 4,
  dusuk_oncelik text not null default '^(Yeni kanun teklifi|Yeni vergi kanunu teklifi|Anayasa değişikliği teklifi|TBMM Genel Kurulunda toplantı yeter sayısı)',
  onemli_toplu text not null default '(^Zil çaldı|oylama başladı|^TBMM Genel Kurulu bu akşam)',
  guncelleme timestamptz not null default now()
);
insert into oyun.push_ayar(id) values (1) on conflict (id) do nothing;
alter table oyun.push_ayar enable row level security;

alter table oyun.push_kuyruk add column if not exists tur text;
alter table oyun.push_kuyruk add column if not exists anahtar text;
alter table oyun.push_kuyruk add column if not exists gonder_at timestamptz;
create index if not exists push_kuyruk_kisi_zaman on oyun.push_kuyruk(user_id, olusturma) where user_id is not null;
create index if not exists push_kuyruk_konu_zaman on oyun.push_kuyruk((coalesce(kosul, konu)), olusturma) where user_id is null;

-- Sessiz saatteyse sessizliğin bittiği an, değilse null
create or replace function oyun.push_sessiz_bitis(t timestamptz default now())
returns timestamptz language plpgsql stable
set search_path to 'oyun', 'public', 'pg_temp' as $$
declare a oyun.push_ayar; yerel timestamp := t at time zone 'Europe/Istanbul'; h int; gun timestamp;
begin
  select * into a from oyun.push_ayar where id = 1;
  if a.id is null or a.sessiz_bas = a.sessiz_bit then return null; end if;
  h := extract(hour from yerel)::int; gun := date_trunc('day', yerel);
  if a.sessiz_bas < a.sessiz_bit then
    if h >= a.sessiz_bas and h < a.sessiz_bit then return (gun + make_interval(hours => a.sessiz_bit)) at time zone 'Europe/Istanbul'; end if;
  else
    if h >= a.sessiz_bas then return (gun + interval '1 day' + make_interval(hours => a.sessiz_bit)) at time zone 'Europe/Istanbul'; end if;
    if h < a.sessiz_bit then return (gun + make_interval(hours => a.sessiz_bit)) at time zone 'Europe/Istanbul'; end if;
  end if;
  return null;
end $$;

-- Kişiye bildirim: tür = kisisel | toplu | ozel (tercih: profildeki bildirim_ayar anahtarı)
create or replace function oyun.push_kisiye_tur(u uuid, tercih text, p_tur text, p_baslik text, p_govde text, p_veri jsonb)
returns void language plpgsql
set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
declare a oyun.push_ayar; anh text; ertele timestamptz; ara int; gun int;
begin
  if u is null or not oyun.push_acik() then return; end if;
  if not exists (select 1 from oyun.cihazlar where user_id = u) then return; end if;
  if not coalesce((select (bildirim_ayar ->> tercih)::boolean from oyun.profiller where id = u and not yasakli), false) then return; end if;
  select * into a from oyun.push_ayar where id = 1;
  if a.id is not null then
    if p_tur <> 'ozel' and coalesce(p_govde, '') ~* a.dusuk_oncelik then return; end if;
    ertele := oyun.push_sessiz_bitis();
    if ertele is not null and p_tur in ('ozel', 'toplu') then return; end if;
    if p_tur = 'ozel' then
      anh := 'ozel:' || coalesce(p_veri ->> 'kad', p_baslik, '');
      ara := a.ozel_ara_dk; gun := a.ozel_gun;
    else
      anh := p_tur;
      ara := case when p_tur = 'toplu' then a.toplu_ara_dk else a.kisisel_ara_dk end;
      gun := case when p_tur = 'toplu' then a.toplu_gun else a.kisisel_gun end;
      if (select count(*) from oyun.push_kuyruk where user_id = u and olusturma > now() - interval '24 hours'
            and coalesce(tur, 'kisisel') in ('kisisel', 'toplu')) >= a.kisi_gun then return; end if;
    end if;
    if exists (select 1 from oyun.push_kuyruk where user_id = u and anahtar = anh
                and olusturma > now() - make_interval(mins => ara)) then return; end if;
    if (select count(*) from oyun.push_kuyruk where user_id = u and olusturma > now() - interval '24 hours'
          and coalesce(tur, 'kisisel') = case when p_tur = 'ozel' then 'ozel' else p_tur end) >= gun then return; end if;
  end if;
  insert into oyun.push_kuyruk(user_id, tur, anahtar, gonder_at, baslik, govde, veri)
  values (u, p_tur, anh, ertele, left(p_baslik, 80), left(p_govde, 180), p_veri);
end $$;

-- Eski imza aynen kalır (bütün oyun fonksiyonları bunu çağırıyor)
create or replace function oyun.push_kisiye(u uuid, tercih text, p_baslik text, p_govde text, p_veri jsonb)
returns void language plpgsql
set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
begin
  perform oyun.push_kisiye_tur(u, tercih, case when tercih = 'ozel' then 'ozel' else 'kisisel' end, p_baslik, p_govde, p_veri);
end $$;

create or replace function oyun.push_konuya(p_konu text, p_kosul text, p_baslik text, p_govde text, p_veri jsonb)
returns void language plpgsql
set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
declare a oyun.push_ayar; k text := coalesce(p_kosul, p_konu); tur text; ertele timestamptz; gun int; ara int := 0;
begin
  if k is null or not oyun.push_acik() then return; end if;
  select * into a from oyun.push_ayar where id = 1;
  tur := case when k = 'duyuru' then 'duyuru'
              when k = 's_tum' and p_kosul is null then 'secim_tum'
              when k like '%p\_%' then 'propaganda'
              else 'secim' end;
  if a.id is not null then
    ertele := oyun.push_sessiz_bitis();
    if ertele is not null and tur = 'propaganda' then return; end if;
    gun := case tur when 'duyuru' then a.duyuru_gun when 'secim_tum' then a.secim_tum_gun
                    when 'propaganda' then a.propaganda_gun else a.secim_konu_gun end;
    if tur = 'propaganda' then ara := a.propaganda_ara_dk; end if;
    if ara > 0 and exists (select 1 from oyun.push_kuyruk where user_id is null and coalesce(kosul, konu) = k
                             and olusturma > now() - make_interval(mins => ara)) then return; end if;
    if (select count(*) from oyun.push_kuyruk where user_id is null and coalesce(kosul, konu) = k
          and olusturma > now() - interval '24 hours') >= gun then return; end if;
  end if;
  insert into oyun.push_kuyruk(konu, kosul, tur, gonder_at, baslik, govde, veri)
  values (p_konu, p_kosul, tur, ertele, left(p_baslik, 80), left(p_govde, 180), p_veri);
end $$;

-- Oyun içi bildirimler: satır satır değil, ifade (statement) düzeyinde. Aynı metin aynı anda çok kişiye yazıldıysa "toplu".
create or replace function oyun.tg_bildirim_push_toplu()
returns trigger language plpgsql
set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
declare r record; a oyun.push_ayar;
begin
  if not oyun.push_acik() then return null; end if;
  select * into a from oyun.push_ayar where id = 1;
  for r in
    select x.user_id, x.metin, x.es from (
      select y.user_id, y.metin, count(*) over (partition by y.metin) es from yeni y where y.user_id is not null) x
    where exists (select 1 from oyun.cihazlar c where c.user_id = x.user_id)
  loop
    perform oyun.push_kisiye_tur(r.user_id, 'kisisel',
      case when r.es >= coalesce(a.toplu_esik, 20) and not (r.metin ~* coalesce(a.onemli_toplu, '$^')) then 'toplu' else 'kisisel' end,
      'Seçim Online', r.metin, '{"ekran":"bildirim"}'::jsonb);
  end loop;
  return null;
end $$;

drop trigger if exists bildirim_push on oyun.bildirimler;
drop trigger if exists bildirim_push_toplu on oyun.bildirimler;
create trigger bildirim_push_toplu after insert on oyun.bildirimler
  referencing new table as yeni for each statement execute function oyun.tg_bildirim_push_toplu();

-- Kuyruktan alma: ertelenenler vaktinde, süre 6 saat (erteleme anından itibaren)
create or replace function public.push_al(p_limit integer default 500)
returns jsonb language plpgsql security definer
set search_path to 'oyun', 'public', 'pg_temp' as $$
declare j jsonb;
begin
  with secilen as (
    select id from oyun.push_kuyruk
    where gonderildi is null and deneme < 3 and (alindi is null or alindi < now() - interval '2 minutes')
      and coalesce(gonder_at, olusturma) <= now()
      and coalesce(gonder_at, olusturma) > now() - interval '6 hours'
    order by id limit least(greatest(p_limit, 1), 1000) for update skip locked
  ), al as (
    update oyun.push_kuyruk k set alindi = now(), deneme = deneme + 1 from secilen where k.id = secilen.id returning k.*
  )
  select coalesce(jsonb_agg(jsonb_build_object('id', al.id, 'konu', al.konu, 'kosul', al.kosul, 'baslik', al.baslik, 'govde', al.govde, 'veri', al.veri,
           'tokenlar', case when al.user_id is null then null else
              coalesce((select jsonb_agg(c.token) from oyun.cihazlar c where c.user_id = al.user_id), '[]'::jsonb) end) order by al.id), '[]'::jsonb)
  into j from al;
  update oyun.push_kuyruk set gonderildi = now(), hata = 'süresi doldu'
   where gonderildi is null and coalesce(gonder_at, olusturma) <= now() - interval '6 hours';
  return j;
end $$;

create or replace function oyun.push_tetikle()
returns void language plpgsql
set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
declare a oyun.ayarlar;
begin
  select * into a from oyun.ayarlar where id = 1;
  if not a.push_aktif or a.push_url is null then return; end if;
  if not exists (select 1 from oyun.push_kuyruk where gonderildi is null and deneme < 3
                   and coalesce(gonder_at, olusturma) <= now()) then return; end if;
  begin
    execute format('select net.http_post(url := %L, body := %L::jsonb, headers := %L::jsonb, timeout_milliseconds := 30000)',
                   a.push_url, '{}', json_build_object('Content-Type', 'application/json', 'x-gizli', a.push_gizli)::text);
  exception when others then
    null;  -- pg_net yoksa veya istek kurulamazsa oyun motoru durmaz
  end;
end $$;

create or replace function oyun.yp_push_durum()
returns jsonb language sql stable
set search_path to 'oyun', 'public', 'pg_temp' as $$
  select jsonb_build_object(
    'aktif', coalesce((select push_aktif from oyun.ayarlar where id = 1), false),
    'adres_var', (select push_url is not null from oyun.ayarlar where id = 1),
    'cihaz', (select count(*) from oyun.cihazlar),
    'cihaz_7g', (select count(*) from oyun.cihazlar where guncelleme > now() - interval '7 days'),
    'cihaz_platform', (select coalesce(jsonb_object_agg(platform, n), '{}'::jsonb) from (select platform, count(*) n from oyun.cihazlar group by 1) x),
    'bekleyen', (select count(*) from oyun.push_kuyruk where gonderildi is null),
    'ertelenen', (select count(*) from oyun.push_kuyruk where gonderildi is null and gonder_at > now()),
    'gonderilen_24s', (select count(*) from oyun.push_kuyruk where gonderildi > now() - interval '24 hours' and hata is null),
    'hatali_24s', (select count(*) from oyun.push_kuyruk where olusturma > now() - interval '24 hours' and hata is not null),
    'son_gonderim', (select max(gonderildi) from oyun.push_kuyruk where hata is null))
$$;

-- Gönderici adresi (gizli anahtar sunucuda üretilir, depoya yazılmaz). push_aktif ayrı ve bilinçli açılır.
update oyun.ayarlar set push_url = 'https://viewlouzlzxteygtnsgd.supabase.co/functions/v1/push-gonder'
 where id = 1 and push_url is null;
update oyun.ayarlar set push_gizli = encode(extensions.gen_random_bytes(24), 'hex')
 where id = 1 and push_gizli is null;

revoke all on function oyun.push_sessiz_bitis(timestamptz) from public, anon, authenticated;
revoke all on function oyun.push_kisiye_tur(uuid, text, text, text, text, jsonb) from public, anon, authenticated;
revoke all on function oyun.push_kisiye(uuid, text, text, text, jsonb) from public, anon, authenticated;
revoke all on function oyun.push_konuya(text, text, text, text, jsonb) from public, anon, authenticated;
revoke all on function oyun.tg_bildirim_push_toplu() from public, anon, authenticated;
revoke all on function public.push_al(integer) from public, anon, authenticated;
revoke all on function oyun.push_tetikle() from public, anon, authenticated;

-- push-gonder fonksiyonu gizli anahtarı PUSH_GIZLI ortam değişkeni yoksa buradan doğrular (yalnız sunucu anahtarı çağırabilir)
create or replace function public.push_gizli_dogru(p_gizli text)
returns boolean language sql stable security definer
set search_path to 'oyun', 'public', 'pg_temp' as $$
  select coalesce((select push_gizli is not null and length(push_gizli) >= 32 and push_gizli = p_gizli from oyun.ayarlar where id = 1), false)
$$;
revoke all on function public.push_gizli_dogru(text) from public, anon, authenticated;
grant execute on function public.push_gizli_dogru(text) to service_role;
