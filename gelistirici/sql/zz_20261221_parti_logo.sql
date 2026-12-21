-- =====================================================================
--  21.12.2026 · PARTİ LOGOSU (moderatör onaylı)
--  Ercan: "Partilere kendi logolarını belirleme imkânı verelim (moderatör onayından sonra);
--          logo görünen her yerde kendi yükledikleri logo görünsün. Delil yükle gibi yüklesinler,
--          biz inceleyip kabul edelim."
--
--  Akış:
--   1) Görevdeki genel başkan Parti › "Parti kimliğini yönet" › "Logo yükle" ile resmi seçer.
--      Telefon resmi 512×512 PNG'ye çevirip (şeffaflık korunur) depoya yükler (parti-logo).
--   2) Başvuru moderatörlere düşer (Moderasyon Merkezi › Parti logoları). Her moderatör ve kurucu
--      kabul ya da gerekçeli ret verir. Genel başkana bildirim gider.
--   3) Kabulde partinin amblem alanı 'logo/<yol>' olur. Amblem bütün ekranlara (parti sayfası, oy
--      pusulası, Meclis, seçim sonuçları, haritalar, aday listeleri…) zaten aynı alandan gittiği için
--      logo HER YERDE görünür; ekran 'logo/' ile başlayan amblemi resim olarak çizer.
--      Önceki hazır amblem saklanır; "Logoyu kaldır" ya da moderatör kaldırması partiyi ona döndürür.
--
--  Kurallar (yayın ölçeği):
--   • Yalnız görevdeki genel başkan gönderir. Aynı anda partinin tek bekleyen başvurusu olur.
--   • 24 saatte en çok 3 başvuru (moderatörlere yük olmasın). Onaylı logodan sonra 3 gün yeni logo yok.
--   • Dosya: PNG/JPEG/WEBP, en çok 1 MB. Depo herkese açık okunur (logo zaten herkese görünür);
--     yükleme yalnız sunucunun ayırdığı tek kullanımlık yola, 30 dakika içinde yapılabilir.
--   • Ret gerekçesi zorunlu ve genel başkana iletilir. Onaylı logo uygunsuz çıkarsa moderatör kaldırır.
--  Oyuncu verisini değiştirmez (amblem yalnız kabul anında değişir). Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.parti_logo_ayar (
  id boolean primary key default true check (id),
  acik boolean not null default true,
  gunluk_limit integer not null default 3,
  bekleme_gun integer not null default 3,
  bayt integer not null default 1048576
);
insert into oyun.parti_logo_ayar(id) values (true) on conflict do nothing;
alter table oyun.parti_logo_ayar enable row level security;

create table if not exists oyun.parti_logo (
  id bigserial primary key,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  gonderen uuid not null,
  yol text not null unique,
  durum text not null default 'yukleniyor'
    check (durum in ('yukleniyor', 'bekliyor', 'kabul', 'ret', 'iptal', 'kaldirildi', 'degisti')),
  zaman timestamptz not null default now(),
  gonderim_at timestamptz,
  karar_veren uuid,
  karar_at timestamptz,
  neden text,
  eski_amblem text,
  boyut bigint
);
create index if not exists parti_logo_parti_ix on oyun.parti_logo(parti_id, id desc);
create index if not exists parti_logo_bekleyen_ix on oyun.parti_logo(gonderim_at) where durum = 'bekliyor';
create unique index if not exists parti_logo_tek_bekleyen on oyun.parti_logo(parti_id) where durum in ('yukleniyor', 'bekliyor');
alter table oyun.parti_logo enable row level security;
-- RLS açık, politika yok: tabloya yalnız aşağıdaki SECURITY DEFINER fonksiyonlar dokunur.

-- ---------------------------------------------------------------- yardımcılar
create or replace function oyun.logo_yonetim_mi(u uuid)
returns boolean language sql stable set search_path = '' as $$
  select u is not null and (exists (select 1 from oyun.moderatorler m where m.user_id = u)
      or coalesce((select pr.yonetici from oyun.profiller pr where pr.id = u), false))
$$;

create or replace function oyun.logo_mu(a text)
returns boolean language sql immutable set search_path = '' as $$ select coalesce(a, '') like 'logo/%' $$;

-- Partinin logo öncesi hazır amblemi (kaldırınca dönülecek olan).
create or replace function oyun.logo_onceki_amblem(p_parti bigint)
returns text language sql stable set search_path = '' as $$
  select coalesce(
    (select pa.amblem from oyun.partiler pa where pa.id = p_parti and not oyun.logo_mu(pa.amblem)),
    (select l.eski_amblem from oyun.parti_logo l where l.parti_id = p_parti and l.eski_amblem is not null
        and not oyun.logo_mu(l.eski_amblem) order by l.id desc limit 1),
    'a_yildiz')
$$;

-- Logo partiden kalkınca (kaldırma, ret değil) amblem önceki hazır ambleme döner.
create or replace function oyun.logo_geri_al(p_parti bigint, p_durum text, p_veren uuid, p_neden text)
returns text language plpgsql set search_path = '' as $$
declare v_eski text := oyun.logo_onceki_amblem(p_parti); v_aktif text;
begin
  select amblem into v_aktif from oyun.partiler where id = p_parti for update;
  if not oyun.logo_mu(v_aktif) then raise exception 'Bu partinin şu anda yüklenmiş bir logosu yok.'; end if;
  -- önce kayıt (tetikleyici "değişti" yazmasın), sonra amblem
  update oyun.parti_logo set durum = p_durum, karar_veren = coalesce(p_veren, karar_veren), karar_at = now(),
         neden = coalesce(p_neden, neden)
   where parti_id = p_parti and durum = 'kabul' and 'logo/' || yol = v_aktif;
  update oyun.partiler set amblem = v_eski where id = p_parti;
  return v_eski;
end $$;

-- GB hazır ambleme geçerse (parti_amblem_degistir) onaylı logo kaydı "değişti" olur.
create or replace function oyun.parti_logo_amblem_izle()
returns trigger language plpgsql set search_path = '' as $$
begin
  if oyun.logo_mu(old.amblem) and new.amblem is distinct from old.amblem then
    update oyun.parti_logo set durum = 'degisti', karar_at = coalesce(karar_at, now())
     where parti_id = new.id and durum = 'kabul' and 'logo/' || yol = old.amblem;
  end if;
  return new;
end $$;
drop trigger if exists parti_logo_amblem_izle on oyun.partiler;
create trigger parti_logo_amblem_izle after update of amblem on oyun.partiler
  for each row when (old.amblem is distinct from new.amblem) execute function oyun.parti_logo_amblem_izle();

-- ------------------------------------------------- depo (Storage)
-- Yükleme koşulu public şemada: Storage politikası oyuncunun rolüyle çalışır. Yalnız oyuncunun
-- KENDİ ayrılmış yolu için evet/hayır döndürür.
create or replace function public.parti_logo_dosya_yuklenebilir(p_yol text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.parti_logo x
                  where x.yol = p_yol and x.durum = 'yukleniyor'
                    and x.gonderen = auth.uid() and x.zaman > now() - interval '30 minutes')
$$;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('parti-logo', 'parti-logo', true, 1048576, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "parti_logo_yukle" on storage.objects;
create policy "parti_logo_yukle" on storage.objects for insert to authenticated
  with check (bucket_id = 'parti-logo' and public.parti_logo_dosya_yuklenebilir(name));

-- ---------------------------------------------------------------- oyuncu (genel başkan) RPC'leri
create or replace function public.parti_logo_durum(p_parti bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; a oyun.parti_logo_ayar; v_gb boolean; v_son oyun.parti_logo;
        v_bek oyun.parti_logo; v_kabul timestamptz; v_say int; v_engel text;
begin
  select * into pa from oyun.partiler where id = p_parti;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  select * into a from oyun.parti_logo_ayar limit 1;
  v_gb := pa.gb is not distinct from p.id and not pa.kapali;
  select * into v_bek from oyun.parti_logo where parti_id = pa.id and durum in ('yukleniyor', 'bekliyor') order by id desc limit 1;
  select * into v_son from oyun.parti_logo where parti_id = pa.id and durum in ('kabul', 'ret', 'kaldirildi') order by id desc limit 1;
  -- bekleme yalnız şu anda kullanılan onaylı logo için (kaldırılan logodan sonra hemen yenisi gönderilebilir)
  select max(karar_at) into v_kabul from oyun.parti_logo where parti_id = pa.id and durum = 'kabul';
  select count(*) into v_say from oyun.parti_logo where parti_id = pa.id and gonderim_at > now() - interval '24 hours';
  v_engel := case
    when not coalesce(a.acik, true) then 'Logo yükleme şu anda kapalı.'
    when not v_gb then 'Logoyu yalnız görevdeki genel başkan yükleyebilir.'
    when v_bek.durum = 'bekliyor' then 'Gönderdiğin logo moderatör incelemesinde.'
    when v_say >= coalesce(a.gunluk_limit, 3) then format('24 saatte en çok %s logo gönderilebilir; biraz sonra yeniden dene.', coalesce(a.gunluk_limit, 3))
    when v_kabul is not null and v_kabul > now() - make_interval(days => coalesce(a.bekleme_gun, 3)) and oyun.logo_mu(pa.amblem)
      then format('Logo yeni onaylandı; yeni logo %s tarihinden sonra gönderilebilir.', to_char((v_kabul + make_interval(days => coalesce(a.bekleme_gun, 3))) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
  end;
  return jsonb_build_object(
    'gb_miyim', v_gb, 'acik', coalesce(a.acik, true), 'bayt', coalesce(a.bayt, 1048576),
    'logo_var', oyun.logo_mu(pa.amblem), 'amblem', pa.amblem, 'renk', pa.renk, 'kisa', pa.kisa, 'ad', pa.ad,
    'onceki_amblem', oyun.logo_onceki_amblem(pa.id),
    'gonderebilir', v_engel is null, 'engel', v_engel,
    'bekleyen', case when v_bek.durum = 'bekliyor' then jsonb_build_object('id', v_bek.id, 'yol', v_bek.yol, 'zaman', v_bek.gonderim_at) end,
    'son', case when v_gb and v_son.id is not null then jsonb_build_object('durum', v_son.durum, 'neden', v_son.neden, 'zaman', v_son.karar_at, 'yol', v_son.yol) end);
end $$;

-- 1. adım: yükleme yeri ayrılır (30 dk geçerli).
create or replace function public.parti_logo_hazirla()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; d jsonb; v_yol text; v_id bigint;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali for update;
  if pa.id is null then raise exception 'Logoyu yalnız görevdeki parti genel başkanı yükleyebilir.'; end if;
  -- yarım kalan (yüklenmemiş) eski denemeyi kapat
  update oyun.parti_logo set durum = 'iptal', karar_at = now(), neden = 'Yükleme tamamlanmadı'
   where parti_id = pa.id and durum = 'yukleniyor';
  d := public.parti_logo_durum(pa.id);
  if not coalesce((d->>'gonderebilir')::boolean, false) then raise exception '%', d->>'engel'; end if;
  v_yol := pa.id || '/' || replace(gen_random_uuid()::text, '-', '') || '.png';
  insert into oyun.parti_logo(parti_id, gonderen, yol, durum, zaman)
  values (pa.id, p.id, v_yol, 'yukleniyor', now()) returning id into v_id;
  return jsonb_build_object('id', v_id, 'yol', v_yol, 'kova', 'parti-logo', 'bayt', d->'bayt');
end $$;

-- 2. adım: dosya depoya ulaştıysa başvuru moderatörlere düşer.
create or replace function public.parti_logo_gonder(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.parti_logo; pa oyun.partiler; o record; r record; t timestamptz := oyun.simdi();
begin
  select * into x from oyun.parti_logo where id = p_id and gonderen = p.id for update;
  if x.id is null or x.durum <> 'yukleniyor' then raise exception 'Logo yükleme kaydı bulunamadı; yeniden dene.'; end if;
  select * into pa from oyun.partiler where id = x.parti_id;
  if pa.gb is distinct from p.id or pa.kapali then raise exception 'Logoyu yalnız görevdeki parti genel başkanı gönderebilir.'; end if;
  select ob.metadata into o from storage.objects ob where ob.bucket_id = 'parti-logo' and ob.name = x.yol;
  if o.metadata is null then raise exception 'Logo sunucuya ulaşmadı; internetini kontrol edip yeniden dene.'; end if;
  if coalesce((o.metadata->>'size')::bigint, 0) > coalesce((select a.bayt from oyun.parti_logo_ayar a), 1048576) then
    raise exception 'Logo dosyası çok büyük (en çok 1 MB).';
  end if;
  update oyun.parti_logo set durum = 'bekliyor', gonderim_at = now(), boyut = (o.metadata->>'size')::bigint where id = x.id;
  begin
    for r in select m.user_id u from oyun.moderatorler m
             union select pr.id from oyun.profiller pr where pr.yonetici loop
      perform oyun.bildir(r.u, format('Parti logosu onay bekliyor: %s (%s). Moderasyon Merkezi › Parti logoları.', pa.ad, pa.kisa), t);
    end loop;
  exception when others then null;
  end;
  return jsonb_build_object('tamam', true, 'id', x.id);
end $$;

create or replace function public.parti_logo_geri_cek()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; n int;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali;
  if pa.id is null then raise exception 'Yalnız görevdeki genel başkan geri çekebilir.'; end if;
  update oyun.parti_logo set durum = 'iptal', karar_at = now(), neden = 'Genel başkan geri çekti'
   where parti_id = pa.id and durum in ('yukleniyor', 'bekliyor');
  get diagnostics n = row_count;
  if n = 0 then raise exception 'İncelemede bekleyen logo yok.'; end if;
  return jsonb_build_object('tamam', true);
end $$;

-- GB logoyu kaldırır: parti önceki hazır amblemine döner.
create or replace function public.parti_logo_kaldir()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; v text;
begin
  select * into pa from oyun.partiler where gb = p.id and not kapali;
  if pa.id is null then raise exception 'Logoyu yalnız görevdeki genel başkan kaldırabilir.'; end if;
  v := oyun.logo_geri_al(pa.id, 'kaldirildi', p.id, 'Genel başkan kaldırdı');
  perform oyun.olay('parti', pa.kisa || ' parti logosunu kaldırdı, eski amblemine döndü', null, pa.id, oyun.simdi());
  return jsonb_build_object('tamam', true, 'amblem', v);
end $$;

-- Ekranın logo listesi (bütün onaylı logolar; amblem değeri = 'logo/<yol>').
create or replace function public.parti_logolari()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', pa.id, 'amblem', pa.amblem, 'kisa', pa.kisa) order by pa.id), '[]'::jsonb)
    from oyun.partiler pa where oyun.logo_mu(pa.amblem)
$$;

-- ---------------------------------------------------------------- moderatör RPC'leri
create or replace function public.mod_parti_logo_liste(p_tur text default 'bekleyen')
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu ekran yalnız oyun yönetimine açıktır.'; end if;
  return jsonb_build_object(
    'bekleyen_sayi', (select count(*) from oyun.parti_logo where durum = 'bekliyor'),
    'liste', coalesce((select jsonb_agg(z order by z_sira) from (
      select jsonb_build_object('id', l.id, 'parti_id', pa.id, 'parti', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
               'amblem', pa.amblem, 'onceki', oyun.logo_onceki_amblem(pa.id), 'uye', (select count(*) from oyun.profiller u where u.parti_id = pa.id),
               'gonderen', oyun.kad(l.gonderen), 'yol', l.yol, 'durum', l.durum, 'zaman', coalesce(l.gonderim_at, l.zaman),
               'karar_at', l.karar_at, 'neden', l.neden, 'karar_veren', case when l.karar_veren is null then null
                  else coalesce((select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = l.karar_veren), '') end,
               'aktif', 'logo/' || l.yol = pa.amblem, 'boyut', l.boyut) z,
             case when p_tur = 'bekleyen' then extract(epoch from l.gonderim_at) else -l.id end z_sira
        from oyun.parti_logo l join oyun.partiler pa on pa.id = l.parti_id
       where case when p_tur = 'bekleyen' then l.durum = 'bekliyor'
                  when p_tur = 'aktif' then l.durum = 'kabul' and 'logo/' || l.yol = pa.amblem
                  else l.durum in ('kabul', 'ret', 'kaldirildi', 'degisti') end
       order by z_sira limit 100) s), '[]'::jsonb));
end $$;

create or replace function public.mod_parti_logo_sayi()
returns integer language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then return 0; end if;
  return (select count(*) from oyun.parti_logo where durum = 'bekliyor');
end $$;

create or replace function public.mod_parti_logo_karar(p_id bigint, p_kabul boolean, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.parti_logo; pa oyun.partiler; v_neden text; t timestamptz := oyun.simdi(); v_eski text;
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Logo kararını yalnız oyun yönetimi verir.'; end if;
  select * into x from oyun.parti_logo where id = p_id for update;
  if x.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Bu başvuru artık beklemede değil (başka bir görevli karar vermiş ya da geri çekilmiş).'; end if;
  select * into pa from oyun.partiler where id = x.parti_id for update;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) > 300 then raise exception 'Gerekçe en çok 300 karakter olmalı.'; end if;
  if pa.id is null or pa.kapali then
    update oyun.parti_logo set durum = 'iptal', karar_veren = p.id, karar_at = now(), neden = 'Parti kapandı' where id = x.id;
    raise exception 'Parti kapanmış; başvuru düşürüldü.';
  end if;
  if p_kabul then
    v_eski := oyun.logo_onceki_amblem(pa.id);
    -- önceki onaylı logo varsa "değişti" olur (tetikleyici)
    update oyun.partiler set amblem = 'logo/' || x.yol where id = pa.id;
    update oyun.parti_logo set durum = 'kabul', karar_veren = p.id, karar_at = now(), neden = v_neden, eski_amblem = v_eski where id = x.id;
    perform oyun.bildir(x.gonderen, format('Parti logon onaylandı. %s logosu artık oyunun her yerinde görünüyor.', pa.ad), t);
    perform oyun.olay('parti', pa.kisa || ' yeni parti logosunu kullanmaya başladı', null, pa.id, t);
    perform oyun.mod_log(p, 'parti_logo_kabul', pa.kisa, format('Logo #%s onaylandı', x.id));
  else
    if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Ret gerekçesi yaz (en az 5 harf); genel başkana iletilir.'; end if;
    update oyun.parti_logo set durum = 'ret', karar_veren = p.id, karar_at = now(), neden = v_neden where id = x.id;
    perform oyun.bildir(x.gonderen, format('Parti logon reddedildi. Gerekçe: %s — Kurallara uygun yeni bir logo gönderebilirsin (%s).', v_neden, oyun.mod_imza(p)), t);
    perform oyun.mod_log(p, 'parti_logo_ret', pa.kisa, format('Logo #%s reddedildi: %s', x.id, v_neden));
  end if;
  return jsonb_build_object('tamam', true);
end $$;

-- Onaylı logo sonradan uygunsuz çıkarsa: kaldır, parti önceki amblemine döner.
create or replace function public.mod_parti_logo_kaldir(p_parti bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; v_neden text; t timestamptz := oyun.simdi();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Logoyu yalnız oyun yönetimi kaldırabilir.'; end if;
  select * into pa from oyun.partiler where id = p_parti;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Kaldırma gerekçesi yaz (en az 5 harf).'; end if;
  perform oyun.logo_geri_al(pa.id, 'kaldirildi', p.id, 'Oyun yönetimi kaldırdı: ' || left(v_neden, 270));
  perform oyun.olay('parti', pa.kisa || ' parti logosu oyun yönetimince kaldırıldı', null, pa.id, t);
  if pa.gb is not null then
    perform oyun.bildir(pa.gb, format('Parti logon oyun yönetimince kaldırıldı. Gerekçe: %s — Parti eski amblemine döndü (%s).', v_neden, oyun.mod_imza(p)), t);
  end if;
  perform oyun.mod_log(p, 'parti_logo_kaldir', pa.kisa, left(v_neden, 250));
  return jsonb_build_object('tamam', true);
end $$;

-- Yarım kalan yüklemeleri temizle (zamanlayıcı, saatte bir)
create or replace function oyun.parti_logo_tick()
returns void language sql set search_path = '' as $$
  update oyun.parti_logo set durum = 'iptal', karar_at = now(), neden = 'Yükleme tamamlanmadı'
   where durum = 'yukleniyor' and zaman < now() - interval '2 hours';
$$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('parti_logo', 'select oyun.parti_logo_tick()', 60, 23, 51, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = 60, aktif = true;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('logo_yonetim_mi', 'logo_mu', 'logo_onceki_amblem', 'logo_geri_al', 'parti_logo_amblem_izle', 'parti_logo_tick'))
        or (n.nspname = 'public' and p.proname in ('parti_logo_dosya_yuklenebilir', 'parti_logo_durum', 'parti_logo_hazirla', 'parti_logo_gonder',
              'parti_logo_geri_cek', 'parti_logo_kaldir', 'parti_logolari', 'mod_parti_logo_liste', 'mod_parti_logo_sayi',
              'mod_parti_logo_karar', 'mod_parti_logo_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.fn); end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
