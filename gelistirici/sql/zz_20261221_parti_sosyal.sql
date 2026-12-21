-- =====================================================================
--  21.12.2026 · PARTİ SOSYAL MEDYA HESAPLARI (moderatör onaylı)
--  Ercan: "Partilerin sosyal medya hesaplarını (X ve Instagram) ekleyip parti sayfasında gözükme
--          özelliği gelsin; link atsınlar, moderatörler kabul etsin, sonucunda parti ekranında gözüksün."
--
--  Akış: Genel başkan Parti › "Parti kimliğini yönet" › "Sosyal medya hesapları" ile X ya da Instagram
--  bağlantısını (ya da kullanıcı adını) yazar → moderatör hesabı açıp bakar, onaylar/reddeder →
--  onaylanan hesap parti sayfasında herkese "X @ad" / "Instagram @ad" düğmesi olarak görünür.
--
--  Güvenlik: Oyunda link yasağı sürer. Oyuncunun yazdığı adres SAKLANMAZ; yalnız kullanıcı adı
--  çıkarılır ve bağlantıyı sunucu kurar (https://x.com/<ad>, https://www.instagram.com/<ad>/).
--  Böylece sahte/yönlendirme linki parti sayfasına giremez.
--  Kurallar (yayın ölçeği): yalnız görevdeki GB; platform başına tek bekleyen başvuru; parti başına
--  24 saatte en çok 6 gönderim; aynı hesap iki partide onaylı olamaz; ret gerekçesi zorunlu, GB'ye gider;
--  moderatör onaylı hesabı sonradan kaldırabilir; GB de kaldırabilir.
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.parti_sosyal (
  id bigserial primary key,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  platform text not null check (platform in ('x', 'instagram')),
  hesap text not null,
  gonderen uuid not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'ret', 'iptal', 'kaldirildi', 'degisti')),
  zaman timestamptz not null default now(),
  karar_veren uuid,
  karar_at timestamptz,
  neden text
);
create index if not exists parti_sosyal_parti_ix on oyun.parti_sosyal(parti_id, id desc);
create index if not exists parti_sosyal_bekleyen_ix on oyun.parti_sosyal(zaman) where durum = 'bekliyor';
create unique index if not exists parti_sosyal_tek_bekleyen on oyun.parti_sosyal(parti_id, platform) where durum = 'bekliyor';
create unique index if not exists parti_sosyal_tek_aktif on oyun.parti_sosyal(parti_id, platform) where durum = 'kabul';
create unique index if not exists parti_sosyal_hesap_tek on oyun.parti_sosyal(platform, lower(hesap)) where durum = 'kabul';
alter table oyun.parti_sosyal enable row level security;
-- RLS açık, politika yok: tabloya yalnız aşağıdaki SECURITY DEFINER fonksiyonlar dokunur.

-- Yazılan bağlantı ya da @ad → kullanıcı adı (geçersizse hata).
create or replace function oyun.sosyal_hesap_coz(p_platform text, p_girdi text)
returns text language plpgsql immutable set search_path = '' as $$
declare s text := btrim(coalesce(p_girdi, '')); m text[];
begin
  if p_platform not in ('x', 'instagram') then raise exception 'Platform X ya da Instagram olmalı.'; end if;
  if s = '' then raise exception 'Hesap bağlantısını ya da kullanıcı adını yaz.'; end if;
  s := regexp_replace(s, '^\s*https?://', '', 'i');
  s := regexp_replace(s, '^(www\.|mobile\.|m\.)', '', 'i');
  if p_platform = 'x' then
    m := regexp_match(s, '^(?:x\.com|twitter\.com)/@?([A-Za-z0-9_]{1,15})(?:[/?#].*)?$', 'i');
    if m is null then m := regexp_match(s, '^@?([A-Za-z0-9_]{1,15})$'); end if;
    if m is null then raise exception 'Geçerli bir X hesabı yaz (ör. x.com/partiadi ya da @partiadi).'; end if;
    if lower(m[1]) in ('home', 'search', 'explore', 'settings', 'i', 'intent', 'share', 'messages', 'notifications', 'login', 'signup', 'hashtag')
      then raise exception 'Bu bir X hesabı değil; partinin profil bağlantısını yaz.'; end if;
  else
    m := regexp_match(s, '^instagram\.com/@?([A-Za-z0-9._]{1,30})/?(?:[?#].*)?$', 'i');
    if m is null then m := regexp_match(s, '^@?([A-Za-z0-9._]{1,30})$'); end if;
    if m is null then raise exception 'Geçerli bir Instagram hesabı yaz (ör. instagram.com/partiadi ya da @partiadi).'; end if;
    if lower(m[1]) in ('p', 'reel', 'reels', 'explore', 'stories', 'accounts', 'direct', 'tv') or m[1] ~ '^\.|\.$|\.\.'
      then raise exception 'Bu bir Instagram hesabı değil; partinin profil bağlantısını yaz.'; end if;
  end if;
  return m[1];
end $$;

create or replace function oyun.sosyal_url(p_platform text, p_hesap text)
returns text language sql immutable set search_path = '' as $$
  select case p_platform when 'x' then 'https://x.com/' || p_hesap
                         when 'instagram' then 'https://www.instagram.com/' || p_hesap || '/' end
$$;

create or replace function oyun.sosyal_json(x oyun.parti_sosyal)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('id', x.id, 'platform', x.platform, 'hesap', x.hesap, 'url', oyun.sosyal_url(x.platform, x.hesap),
    'durum', x.durum, 'zaman', x.zaman, 'karar_at', x.karar_at, 'neden', x.neden)
$$;

-- ---------------------------------------------------------------- herkes: parti sayfası
create or replace function public.parti_sosyal(p_parti bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; v_gb boolean;
begin
  select * into pa from oyun.partiler where id = p_parti;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  v_gb := pa.gb is not distinct from p.id and not pa.kapali;
  return jsonb_build_object(
    'gb_miyim', v_gb,
    'hesaplar', coalesce((select jsonb_agg(jsonb_build_object('platform', x.platform, 'hesap', x.hesap, 'url', oyun.sosyal_url(x.platform, x.hesap)) order by x.platform desc)
       from oyun.parti_sosyal x where x.parti_id = pa.id and x.durum = 'kabul'), '[]'::jsonb),
    'bekleyen', case when v_gb then coalesce((select jsonb_agg(oyun.sosyal_json(x) order by x.id)
       from oyun.parti_sosyal x where x.parti_id = pa.id and x.durum = 'bekliyor'), '[]'::jsonb) end,
    'son_ret', case when v_gb then (select jsonb_agg(oyun.sosyal_json(x)) from (
       select * from oyun.parti_sosyal y where y.parti_id = pa.id and y.durum = 'ret' and y.karar_at > now() - interval '7 days'
          and not exists (select 1 from oyun.parti_sosyal z where z.parti_id = y.parti_id and z.platform = y.platform and z.id > y.id)
        order by y.id desc limit 2) x) end);
end $$;

-- ---------------------------------------------------------------- genel başkan
create or replace function public.parti_sosyal_gonder(p_platform text, p_hesap text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; v_hesap text; v_id bigint; r record; t timestamptz := oyun.simdi();
        v_ad text := case p_platform when 'x' then 'X' else 'Instagram' end;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali for update;
  if pa.id is null then raise exception 'Sosyal medya hesabını yalnız görevdeki parti genel başkanı ekleyebilir.'; end if;
  v_hesap := oyun.sosyal_hesap_coz(p_platform, p_hesap);
  if exists (select 1 from oyun.parti_sosyal x where x.parti_id = pa.id and x.platform = p_platform and x.durum = 'bekliyor') then
    raise exception 'Bu platform için incelemede bekleyen başvurun var; önce sonucu bekle ya da geri çek.';
  end if;
  if exists (select 1 from oyun.parti_sosyal x where x.parti_id = pa.id and x.platform = p_platform and x.durum = 'kabul' and lower(x.hesap) = lower(v_hesap)) then
    raise exception 'Bu hesap zaten partinin sayfasında görünüyor.';
  end if;
  if exists (select 1 from oyun.parti_sosyal x where x.parti_id <> pa.id and x.platform = p_platform and x.durum = 'kabul' and lower(x.hesap) = lower(v_hesap)) then
    raise exception 'Bu hesap başka bir partinin sayfasında onaylı; aynı hesap iki partide kullanılamaz.';
  end if;
  if (select count(*) from oyun.parti_sosyal x where x.parti_id = pa.id and x.zaman > now() - interval '24 hours') >= 6 then
    raise exception '24 saatte en çok 6 hesap başvurusu yapılabilir; biraz sonra yeniden dene.';
  end if;
  insert into oyun.parti_sosyal(parti_id, platform, hesap, gonderen) values (pa.id, p_platform, v_hesap, p.id) returning id into v_id;
  begin
    for r in select m.user_id u from oyun.moderatorler m union select pr.id from oyun.profiller pr where pr.yonetici loop
      perform oyun.bildir(r.u, format('Parti sosyal medya hesabı onay bekliyor: %s · %s @%s. Moderasyon Merkezi › Parti sosyal medya.', pa.kisa, v_ad, v_hesap), t);
    end loop;
  exception when others then null;
  end;
  return jsonb_build_object('tamam', true, 'id', v_id, 'hesap', v_hesap);
end $$;

create or replace function public.parti_sosyal_geri_cek(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; n int;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali;
  if pa.id is null then raise exception 'Yalnız görevdeki genel başkan geri çekebilir.'; end if;
  update oyun.parti_sosyal set durum = 'iptal', karar_at = now(), neden = 'Genel başkan geri çekti'
   where id = p_id and parti_id = pa.id and durum = 'bekliyor';
  get diagnostics n = row_count;
  if n = 0 then raise exception 'İncelemede bekleyen böyle bir başvuru yok.'; end if;
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.parti_sosyal_kaldir(p_platform text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; n int;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali;
  if pa.id is null then raise exception 'Hesabı yalnız görevdeki genel başkan kaldırabilir.'; end if;
  update oyun.parti_sosyal set durum = 'kaldirildi', karar_veren = p.id, karar_at = now(), neden = 'Genel başkan kaldırdı'
   where parti_id = pa.id and platform = p_platform and durum = 'kabul';
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Bu platformda partinin onaylı hesabı yok.'; end if;
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- moderatör
create or replace function public.mod_parti_sosyal_sayi()
returns integer language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then return 0; end if;
  return (select count(*) from oyun.parti_sosyal where durum = 'bekliyor');
end $$;

create or replace function public.mod_parti_sosyal_liste(p_tur text default 'bekleyen')
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu ekran yalnız oyun yönetimine açıktır.'; end if;
  return jsonb_build_object(
    'bekleyen_sayi', (select count(*) from oyun.parti_sosyal where durum = 'bekliyor'),
    'liste', coalesce((select jsonb_agg(z order by s) from (
      select oyun.sosyal_json(x) || jsonb_build_object('parti_id', pa.id, 'parti', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk, 'amblem', pa.amblem,
               'gonderen', oyun.kad(x.gonderen),
               'karar_veren', case when x.karar_veren is null then null else (select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = x.karar_veren) end,
               'mevcut', (select y.hesap from oyun.parti_sosyal y where y.parti_id = x.parti_id and y.platform = x.platform and y.durum = 'kabul' and y.id <> x.id limit 1)) z,
             case when p_tur = 'bekleyen' then extract(epoch from x.zaman) else -x.id end s
        from oyun.parti_sosyal x join oyun.partiler pa on pa.id = x.parti_id
       where case when p_tur = 'bekleyen' then x.durum = 'bekliyor'
                  when p_tur = 'aktif' then x.durum = 'kabul'
                  else x.durum in ('kabul', 'ret', 'kaldirildi', 'degisti') end
       order by s limit 100) q), '[]'::jsonb));
end $$;

create or replace function public.mod_parti_sosyal_karar(p_id bigint, p_kabul boolean, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.parti_sosyal; pa oyun.partiler; v_neden text; t timestamptz := oyun.simdi();
        v_ad text;
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu kararı yalnız oyun yönetimi verir.'; end if;
  select * into x from oyun.parti_sosyal where id = p_id for update;
  if x.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Bu başvuru artık beklemede değil (başka bir görevli karar vermiş ya da geri çekilmiş).'; end if;
  select * into pa from oyun.partiler where id = x.parti_id;
  v_ad := case x.platform when 'x' then 'X' else 'Instagram' end;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) > 300 then raise exception 'Gerekçe en çok 300 karakter olmalı.'; end if;
  if pa.id is null or pa.kapali then
    update oyun.parti_sosyal set durum = 'iptal', karar_veren = p.id, karar_at = now(), neden = 'Parti kapandı' where id = x.id;
    raise exception 'Parti kapanmış; başvuru düşürüldü.';
  end if;
  if p_kabul then
    if exists (select 1 from oyun.parti_sosyal y where y.parti_id <> x.parti_id and y.platform = x.platform and y.durum = 'kabul' and lower(y.hesap) = lower(x.hesap)) then
      raise exception 'Bu hesap başka bir partide onaylı; reddet ve gerekçe yaz.';
    end if;
    update oyun.parti_sosyal set durum = 'degisti', karar_at = now() where parti_id = x.parti_id and platform = x.platform and durum = 'kabul';
    update oyun.parti_sosyal set durum = 'kabul', karar_veren = p.id, karar_at = now(), neden = v_neden where id = x.id;
    perform oyun.bildir(x.gonderen, format('Partinin %s hesabı (@%s) onaylandı; artık parti sayfasında görünüyor.', v_ad, x.hesap), t);
    perform oyun.mod_log(p, 'parti_sosyal_kabul', pa.kisa, format('%s @%s onaylandı', v_ad, x.hesap));
  else
    if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Ret gerekçesi yaz (en az 5 harf); genel başkana iletilir.'; end if;
    update oyun.parti_sosyal set durum = 'ret', karar_veren = p.id, karar_at = now(), neden = v_neden where id = x.id;
    perform oyun.bildir(x.gonderen, format('Partinin %s hesabı (@%s) reddedildi. Gerekçe: %s (%s)', v_ad, x.hesap, v_neden, oyun.mod_imza(p)), t);
    perform oyun.mod_log(p, 'parti_sosyal_ret', pa.kisa, format('%s @%s reddedildi: %s', v_ad, x.hesap, v_neden));
  end if;
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.mod_parti_sosyal_kaldir(p_id bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.parti_sosyal; pa oyun.partiler; v_neden text; t timestamptz := oyun.simdi(); v_ad text;
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Hesabı yalnız oyun yönetimi kaldırabilir.'; end if;
  select * into x from oyun.parti_sosyal where id = p_id for update;
  if x.id is null or x.durum <> 'kabul' then raise exception 'Kaldırılacak onaylı hesap bulunamadı.'; end if;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Kaldırma gerekçesi yaz (en az 5 harf).'; end if;
  select * into pa from oyun.partiler where id = x.parti_id;
  v_ad := case x.platform when 'x' then 'X' else 'Instagram' end;
  update oyun.parti_sosyal set durum = 'kaldirildi', karar_veren = p.id, karar_at = now(), neden = 'Oyun yönetimi kaldırdı: ' || left(v_neden, 270) where id = x.id;
  if pa.gb is not null then
    perform oyun.bildir(pa.gb, format('Partinin %s hesabı (@%s) oyun yönetimince parti sayfasından kaldırıldı. Gerekçe: %s (%s)', v_ad, x.hesap, v_neden, oyun.mod_imza(p)), t);
  end if;
  perform oyun.mod_log(p, 'parti_sosyal_kaldir', pa.kisa, left(format('%s @%s: %s', v_ad, x.hesap, v_neden), 250));
  return jsonb_build_object('tamam', true);
end $$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('sosyal_hesap_coz', 'sosyal_url', 'sosyal_json'))
        or (n.nspname = 'public' and p.proname in ('parti_sosyal', 'parti_sosyal_gonder', 'parti_sosyal_geri_cek', 'parti_sosyal_kaldir',
              'mod_parti_sosyal_sayi', 'mod_parti_sosyal_liste', 'mod_parti_sosyal_karar', 'mod_parti_sosyal_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.fn); end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
