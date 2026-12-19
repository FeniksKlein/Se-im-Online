-- =====================================================================
--  20.12.2026 · ADLİYE DELİL DOSYASI (Ercan: "İkisi birlikte")
--
--  Mahkemeye iki tür delil sunulur:
--   1) OYUN KAYDI (ana delil): sohbet mesajı, özel mesaj, para hareketi,
--      Kürsü gönderisi. Kayıt sunucudan alınır, eklendiği anın kopyası
--      (icerik) saklanır; mesaj sonradan silinse / düzenlense de delil değişmez.
--      Oyuncu yalnız kendi görebildiği kaydı ekleyebilir.
--   2) FOTOĞRAF / EKRAN GÖRÜNTÜSÜ (ek delil): yalnız JPEG/PNG/WEBP, en çok 2 MB,
--      özel (herkese kapalı) depo: adliye-delil. Telefon resmi 1600 px JPEG'e
--      küçültüp yükler.
--
--  Kim ekler : davacı, davalı (parti GB'si, kurum yetkilisi dahil) ve aktif avukatları.
--              Dava açıkken ya da karar kesinleşmemişken (istinaf aşaması).
--  Kim görür : taraflar, avukatları, ilgili (ek taraf), Yüksek Mahkeme üyeleri,
--              o dosyanın İstinaf Dairesi, moderatörler ve kurucu. Herkes yalnız
--              "X delil sunuldu" sayısını görür.
--  Sınır     : kişi başı dava başına 5 fotoğraf + 10 oyun kaydı (yönetim ayarı).
--  Denetim   : her delilde "Uygunsuz içerik bildir" → Yönetime Yaz (İçerik masası).
--              Moderatör / kurucu delili kaldırır; ekleyen dava sürerken geri çeker.
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.adliye_delil_ayar (
  id boolean primary key default true check (id),
  acik boolean not null default true,
  foto_acik boolean not null default true,
  foto_limit integer not null default 5,
  kayit_limit integer not null default 10,
  foto_bayt integer not null default 2097152
);
insert into oyun.adliye_delil_ayar(id) values (true) on conflict do nothing;
alter table oyun.adliye_delil_ayar enable row level security;

create table if not exists oyun.adliye_delil (
  id bigserial primary key,
  dava_id bigint not null references oyun.adliye_davalar(id),
  ekleyen uuid not null,
  taraf text not null check (taraf in ('davaci', 'davali')),
  tur text not null check (tur in ('foto', 'mesaj', 'ozel', 'para', 'kursu')),
  kaynak_id bigint,
  icerik jsonb,
  yol text unique,
  aciklama text,
  durum text not null default 'aktif' check (durum in ('bekliyor', 'aktif', 'kaldirildi')),
  zaman timestamptz not null default now(),
  kaldiran uuid,
  kaldirma_at timestamptz,
  kaldirma_neden text
);
create index if not exists adliye_delil_dava_ix on oyun.adliye_delil(dava_id, id);
create index if not exists adliye_delil_ekleyen_ix on oyun.adliye_delil(ekleyen, dava_id);
create unique index if not exists adliye_delil_kayit_tek on oyun.adliye_delil(dava_id, tur, kaynak_id)
  where tur <> 'foto' and durum <> 'kaldirildi';
alter table oyun.adliye_delil enable row level security;
-- RLS açık, politika yok: tabloya yalnız aşağıdaki SECURITY DEFINER fonksiyonlar dokunur.

-- ---------------------------------------------------------------- yardımcılar
create or replace function oyun.delil_taraf(d oyun.adliye_davalar, u uuid)
returns text language sql stable set search_path = '' as $$
  select case
    when u is null or d.id is null then null
    when oyun.dava_muvekkil_mi(d, 'davaci', u) then 'davaci'
    when oyun.dava_muvekkil_mi(d, 'davali', u) then 'davali'
    else (select v.taraf from oyun.avukat_vekaletleri v
           where v.dava_id = d.id and v.avukat_id = u and v.aktif and v.taraf in ('davaci', 'davali')
           order by v.id desc limit 1)
  end
$$;

create or replace function oyun.delil_yonetim_mi(u uuid)
returns boolean language sql stable set search_path = '' as $$
  select u is not null and (exists (select 1 from oyun.moderatorler m where m.user_id = u)
      or coalesce((select pr.yonetici from oyun.profiller pr where pr.id = u), false))
$$;

create or replace function oyun.delil_gorebilir(d oyun.adliye_davalar, u uuid)
returns boolean language sql stable set search_path = '' as $$
  select u is not null and d.id is not null and (
       oyun.delil_taraf(d, u) is not null
    or exists (select 1 from oyun.adliye_ek_taraf e where e.dava_id = d.id and e.user_id = u)
    or d.hakim is not distinct from u
    or exists (select 1 from oyun.mahkeme_uye mu where mu.user_id = u)
    or exists (select 1 from oyun.adliye_juri j where j.dava_id = d.id and j.user_id = u)
    or oyun.delil_yonetim_mi(u))
$$;

create or replace function oyun.delil_dava_acik(d oyun.adliye_davalar)
returns boolean language sql stable set search_path = '' as $$
  select d.id is not null and (d.durum = 'acik'
      or (d.durum = 'karar' and not coalesce(d.kesin, false) and coalesce(d.karar, '') <> 'dusme'))
$$;

-- Ekleme yetkisi: taraf/avukat + açık dosya. Hata mesajıyla döner, sorun yoksa taraf.
create or replace function oyun.delil_ekleme_kontrol(d oyun.adliye_davalar, p oyun.profiller)
returns text language plpgsql stable set search_path = '' as $$
declare v_taraf text;
begin
  if not coalesce((select a.acik from oyun.adliye_delil_ayar a), true) then raise exception 'Delil ekleme şu anda kapalı.'; end if;
  if d.id is null then raise exception 'Dava bulunamadı.'; end if;
  v_taraf := oyun.delil_taraf(d, p.id);
  if v_taraf is null then raise exception 'Bu davaya yalnız davacı, davalı ya da avukatları delil ekleyebilir.'; end if;
  if not oyun.delil_dava_acik(d) then raise exception 'Bu dosya kapandı (karar kesinleşti); yeni delil eklenemez.'; end if;
  return v_taraf;
end $$;

create or replace function oyun.delil_bildir_karsi(d oyun.adliye_davalar, v_taraf text, v_ekleyen uuid, v_metin text, t timestamptz)
returns void language plpgsql set search_path = '' as $$
declare r record;
begin
  for r in
    select distinct x.u from (
      select case when v_taraf = 'davaci' then d.davali else d.davaci end u
      union all
      select pa.gb from oyun.partiler pa where pa.id = case when v_taraf = 'davaci' then d.davali_parti else d.davaci_parti end
      union all
      select v.avukat_id from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.aktif and v.taraf <> v_taraf
    ) x where x.u is not null and x.u <> v_ekleyen
  loop
    perform oyun.bildir(r.u, v_metin, t);
  end loop;
exception when others then null;
end $$;

-- ------------------------------------------------- depo (Storage) erişim koşulları
-- Storage politikaları oyuncunun rolüyle çalışır ve oyuncunun oyun şemasına erişimi yoktur;
-- bu yüzden bu iki koşul public şemadadır (159 izin listesinde). Yalnız oyuncunun KENDİ
-- erişimi için evet/hayır döndürür, başka bilgi vermez.
create or replace function public.adliye_delil_dosya_yuklenebilir(p_yol text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.adliye_delil x
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'bekliyor'
                    and x.ekleyen = auth.uid() and x.zaman > now() - interval '30 minutes')
$$;

create or replace function public.adliye_delil_dosya_gorebilir(p_yol text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.adliye_delil x join oyun.adliye_davalar d on d.id = x.dava_id
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'aktif'
                    and oyun.delil_gorebilir(d, auth.uid()))
$$;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('adliye-delil', 'adliye-delil', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "adliye_delil_yukle" on storage.objects;
create policy "adliye_delil_yukle" on storage.objects for insert to authenticated
  with check (bucket_id = 'adliye-delil' and public.adliye_delil_dosya_yuklenebilir(name));
drop policy if exists "adliye_delil_gor" on storage.objects;
create policy "adliye_delil_gor" on storage.objects for select to authenticated
  using (bucket_id = 'adliye-delil' and public.adliye_delil_dosya_gorebilir(name));

-- ---------------------------------------------------------------- RPC'ler
create or replace function public.adliye_delil_liste(p_dava bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.adliye_davalar; a oyun.adliye_delil_ayar;
        v_taraf text; v_yon boolean; v_ekle boolean;
begin
  select * into d from oyun.adliye_davalar where id = p_dava;
  if d.id is null then raise exception 'Dava bulunamadı.'; end if;
  select * into a from oyun.adliye_delil_ayar limit 1;
  if not oyun.delil_gorebilir(d, p.id) then
    return jsonb_build_object('gorebilir', false,
      'sayi', (select count(*) from oyun.adliye_delil x where x.dava_id = d.id and x.durum = 'aktif'));
  end if;
  v_taraf := oyun.delil_taraf(d, p.id);
  v_yon := oyun.delil_yonetim_mi(p.id);
  v_ekle := coalesce(a.acik, true) and v_taraf is not null and oyun.delil_dava_acik(d);
  return jsonb_build_object(
    'gorebilir', true, 'taraf', v_taraf, 'ekleyebilir', v_ekle, 'yonetim', v_yon,
    'foto_acik', coalesce(a.acik, true) and coalesce(a.foto_acik, true),
    'foto_limit', coalesce(a.foto_limit, 5), 'kayit_limit', coalesce(a.kayit_limit, 10), 'foto_bayt', coalesce(a.foto_bayt, 2097152),
    'benim_foto', (select count(*) from oyun.adliye_delil x where x.dava_id = d.id and x.ekleyen = p.id and x.tur = 'foto' and x.durum = 'aktif'),
    'benim_kayit', (select count(*) from oyun.adliye_delil x where x.dava_id = d.id and x.ekleyen = p.id and x.tur <> 'foto' and x.durum = 'aktif'),
    'deliller', coalesce((select jsonb_agg(jsonb_build_object(
        'id', x.id, 'tur', x.tur, 'taraf', x.taraf, 'ekleyen', oyun.kad(x.ekleyen),
        'aciklama', x.aciklama, 'icerik', x.icerik, 'yol', x.yol, 'zaman', x.zaman,
        'benim', x.ekleyen = p.id,
        'kaldirabilir', v_yon or (x.ekleyen = p.id and oyun.delil_dava_acik(d))) order by x.id)
      from oyun.adliye_delil x where x.dava_id = d.id and x.durum = 'aktif'), '[]'::jsonb));
end $$;

-- Fotoğraf 1. adım: yükleme yeri ayrılır (30 dk geçerli). Depo yalnız bu yola yüklemeye izin verir.
create or replace function public.adliye_delil_foto_hazirla(p_dava bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.adliye_davalar; a oyun.adliye_delil_ayar; v_taraf text; v_yol text; v_id bigint; n int;
begin
  select * into d from oyun.adliye_davalar where id = p_dava;
  v_taraf := oyun.delil_ekleme_kontrol(d, p);
  select * into a from oyun.adliye_delil_ayar limit 1;
  if not coalesce(a.foto_acik, true) then raise exception 'Fotoğraf delili şu anda kapalı; oyun kaydı ekleyebilirsin.'; end if;
  select count(*) into n from oyun.adliye_delil x where x.dava_id = d.id and x.ekleyen = p.id and x.tur = 'foto'
     and (x.durum = 'aktif' or (x.durum = 'bekliyor' and x.zaman > now() - interval '30 minutes'));
  if n >= coalesce(a.foto_limit, 5) then raise exception 'Bu davaya en çok % fotoğraf ekleyebilirsin.', coalesce(a.foto_limit, 5); end if;
  if (select count(*) from oyun.adliye_delil x where x.ekleyen = p.id and x.tur = 'foto' and x.zaman > now() - interval '10 minutes') >= 6 then
    raise exception 'Çok hızlı fotoğraf ekliyorsun; birkaç dakika sonra yeniden dene.';
  end if;
  v_yol := d.id || '/' || p.id || '/' || replace(gen_random_uuid()::text, '-', '') || '.jpg';
  insert into oyun.adliye_delil(dava_id, ekleyen, taraf, tur, yol, durum, zaman)
  values (d.id, p.id, v_taraf, 'foto', v_yol, 'bekliyor', now()) returning id into v_id;
  return jsonb_build_object('id', v_id, 'yol', v_yol, 'kova', 'adliye-delil', 'foto_bayt', coalesce(a.foto_bayt, 2097152));
end $$;

-- Fotoğraf 2. adım: dosya depoya ulaştıysa delil dosyaya girer.
create or replace function public.adliye_delil_foto_onayla(p_id bigint, p_aciklama text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.adliye_delil; d oyun.adliye_davalar; o record; v_ac text; t timestamptz := oyun.simdi();
begin
  select * into x from oyun.adliye_delil where id = p_id and ekleyen = p.id and tur = 'foto' for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'Fotoğraf yükleme kaydı bulunamadı; yeniden dene.'; end if;
  select * into d from oyun.adliye_davalar where id = x.dava_id;
  perform oyun.delil_ekleme_kontrol(d, p);
  select ob.metadata into o from storage.objects ob where ob.bucket_id = 'adliye-delil' and ob.name = x.yol;
  if o.metadata is null then raise exception 'Fotoğraf sunucuya ulaşmadı; internetini kontrol edip yeniden dene.'; end if;
  if coalesce((o.metadata->>'size')::bigint, 0) > coalesce((select a.foto_bayt from oyun.adliye_delil_ayar a), 2097152) then
    raise exception 'Fotoğraf çok büyük (en çok 2 MB).';
  end if;
  v_ac := nullif(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_ac, '')) > 300 then raise exception 'Açıklama en çok 300 karakter olmalı.'; end if;
  update oyun.adliye_delil set durum = 'aktif', aciklama = v_ac, zaman = t,
    icerik = jsonb_build_object('boyut', (o.metadata->>'size')::bigint, 'tip', o.metadata->>'mimetype')
   where id = x.id;
  perform oyun.delil_bildir_karsi(d, x.taraf, p.id, format('Adliye #%s: karşı taraf dosyaya fotoğraf delili ekledi. Dava ekranındaki "Delil dosyası" bölümünden görebilirsin.', d.id), t);
  return jsonb_build_object('tamam', true, 'id', x.id);
end $$;

-- Oyun kaydı: mesaj (kanal), ozel (özel mesaj), para (cüzdan hareketi), kursu (Kürsü gönderisi).
create or replace function public.adliye_delil_kayit_ekle(p_dava bigint, p_tur text, p_kaynak bigint, p_kanal text default null, p_aciklama text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.adliye_davalar; a oyun.adliye_delil_ayar; v_taraf text; v_ic jsonb; v_ac text; v_id bigint;
        t timestamptz := oyun.simdi(); m oyun.mesajlar; oz oyun.ozel; hh oyun.hesap_hareket; ak oyun.akis; k text; pr oyun.profiller;
begin
  select * into d from oyun.adliye_davalar where id = p_dava for update;
  v_taraf := oyun.delil_ekleme_kontrol(d, p);
  select * into a from oyun.adliye_delil_ayar limit 1;
  if (select count(*) from oyun.adliye_delil x where x.dava_id = d.id and x.ekleyen = p.id and x.tur <> 'foto' and x.durum = 'aktif') >= coalesce(a.kayit_limit, 10) then
    raise exception 'Bu davaya en çok % oyun kaydı ekleyebilirsin.', coalesce(a.kayit_limit, 10);
  end if;
  if exists (select 1 from oyun.adliye_delil x where x.ekleyen = p.id and x.zaman > t - interval '5 seconds') then
    raise exception 'Biraz yavaş: birkaç saniye sonra yeniden dene.';
  end if;
  if p_kaynak is null then raise exception 'Delil olacak kayıt seçilmedi.'; end if;

  if p_tur = 'mesaj' then
    select * into m from oyun.mesajlar where id = p_kaynak;
    k := oyun.kanal_coz(p, coalesce(p_kanal, ''));
    if m.id is null or m.gizli or k is null or m.kanal <> k then
      raise exception 'Bu mesaj bulunamadı ya da bu sohbeti göremiyorsun.';
    end if;
    select * into pr from oyun.profiller where id = m.user_id;
    v_ic := jsonb_build_object('yazan', case when m.gorevli then 'Oyun Yönetimi' else coalesce(pr.kad, '(silinmiş)') end,
      'ad', case when m.gorevli then null else nullif(btrim(pr.ad_soyad), '') end,
      'yer', coalesce(oyun.kanal_baslik(p, p_kanal), p_kanal), 'metin', m.metin, 'zaman', m.zaman,
      'duzenlendi', m.duzenlendi is not null);
  elsif p_tur = 'ozel' then
    select * into oz from oyun.ozel where id = p_kaynak and (gonderen = p.id or alici = p.id);
    if oz.id is null or oz.herkesten_sildi is not null or oz.gizli then raise exception 'Bu özel mesaj bulunamadı.'; end if;
    v_ic := jsonb_build_object('yazan', oyun.kad(oz.gonderen), 'alan', oyun.kad(oz.alici), 'yer', 'Özel mesaj',
      'metin', oz.metin, 'zaman', oz.zaman, 'duzenlendi', oz.duzenlendi is not null);
  elsif p_tur = 'para' then
    select * into hh from oyun.hesap_hareket where id = p_kaynak and user_id = p.id;
    if hh.id is null then raise exception 'Bu para hareketi bulunamadı (yalnız kendi cüzdan hareketini ekleyebilirsin).'; end if;
    v_ic := jsonb_build_object('sahibi', oyun.kad(hh.user_id), 'tutar', hh.tutar, 'tur', hh.tur, 'metin', hh.aciklama, 'zaman', hh.zaman, 'yer', 'Cüzdan hareketi');
  elsif p_tur = 'kursu' then
    select * into ak from oyun.akis where id = p_kaynak;
    if ak.id is null or ak.gizli then raise exception 'Bu Kürsü gönderisi bulunamadı.'; end if;
    v_ic := jsonb_build_object('yazan', coalesce(nullif(ak.kurum_ad, ''), oyun.kad(ak.user_id)), 'metin', ak.metin, 'zaman', ak.zaman, 'yer', 'Kürsü');
  else
    raise exception 'Geçersiz delil türü.';
  end if;

  v_ac := nullif(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_ac, '')) > 300 then raise exception 'Açıklama en çok 300 karakter olmalı.'; end if;
  if exists (select 1 from oyun.adliye_delil x where x.dava_id = d.id and x.tur = p_tur and x.kaynak_id = p_kaynak and x.durum <> 'kaldirildi') then
    raise exception 'Bu kayıt bu davaya zaten delil olarak eklendi.';
  end if;
  insert into oyun.adliye_delil(dava_id, ekleyen, taraf, tur, kaynak_id, icerik, aciklama, durum, zaman)
  values (d.id, p.id, v_taraf, p_tur, p_kaynak, v_ic, v_ac, 'aktif', t) returning id into v_id;
  perform oyun.delil_bildir_karsi(d, v_taraf, p.id, format('Adliye #%s: karşı taraf dosyaya oyun kaydı delili ekledi (%s). Dava ekranındaki "Delil dosyası" bölümünden görebilirsin.',
    d.id, case p_tur when 'mesaj' then 'sohbet mesajı' when 'ozel' then 'özel mesaj' when 'para' then 'para hareketi' else 'Kürsü gönderisi' end), t);
  return jsonb_build_object('tamam', true, 'id', v_id, 'dava', d.id);
end $$;

create or replace function public.adliye_delil_kaldir(p_id bigint, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.adliye_delil; d oyun.adliye_davalar; v_yon boolean; v_n text; t timestamptz := oyun.simdi();
begin
  select * into x from oyun.adliye_delil where id = p_id for update;
  if x.id is null or x.durum <> 'aktif' then raise exception 'Delil bulunamadı.'; end if;
  select * into d from oyun.adliye_davalar where id = x.dava_id;
  v_yon := oyun.delil_yonetim_mi(p.id);
  v_n := nullif(btrim(coalesce(p_neden, '')), '');
  if v_yon and x.ekleyen <> p.id then
    if char_length(coalesce(v_n, '')) < 5 then raise exception 'Kaldırma gerekçesi yaz (en az 5 karakter).'; end if;
  elsif x.ekleyen = p.id then
    if not oyun.delil_dava_acik(d) then raise exception 'Karar kesinleşti; delil artık geri çekilemez.'; end if;
  else
    raise exception 'Bu delili kaldırma yetkin yok.';
  end if;
  update oyun.adliye_delil set durum = 'kaldirildi', kaldiran = p.id, kaldirma_at = t, kaldirma_neden = left(v_n, 300) where id = x.id;
  if v_yon and x.ekleyen <> p.id then
    perform oyun.bildir(x.ekleyen, format('Adliye #%s dosyasına eklediğin bir delil oyun yönetimi tarafından kaldırıldı. Gerekçe: %s', x.dava_id, v_n), t);
    begin perform oyun.mod_log(p, 'delil_kaldir', oyun.kad(x.ekleyen), format('Dava #%s delil #%s · %s', x.dava_id, x.id, v_n)); exception when others then null; end;
  end if;
  return jsonb_build_object('tamam', true);
end $$;

-- Uygunsuz delil bildirimi → Yönetime Yaz, İçerik masası (oyuncu şikâyeti konusu)
create or replace function public.adliye_delil_bildir(p_id bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.adliye_delil; d oyun.adliye_davalar; v_n text;
begin
  select * into x from oyun.adliye_delil where id = p_id and durum = 'aktif';
  select * into d from oyun.adliye_davalar where id = x.dava_id;
  if x.id is null or not oyun.delil_gorebilir(d, p.id) then raise exception 'Delil bulunamadı.'; end if;
  if x.ekleyen = p.id then raise exception 'Kendi delilini bildiremezsin; istersen geri çekebilirsin.'; end if;
  v_n := btrim(coalesce(p_neden, ''));
  if char_length(v_n) < 3 then raise exception 'Bildirme nedenini seç ya da yaz.'; end if;
  return public.yonetime_yaz('sikayet',
    left(format('Adliye #%s dosyasındaki delil #%s (%s) uygunsuz bildirildi. Neden: %s. Moderatörler dava ekranındaki Delil dosyası bölümünden delili görüp kaldırabilir.',
      x.dava_id, x.id, case x.tur when 'foto' then 'fotoğraf' when 'mesaj' then 'sohbet mesajı' when 'ozel' then 'özel mesaj' when 'para' then 'para hareketi' else 'Kürsü gönderisi' end, v_n), 2000),
    oyun.kad(x.ekleyen), null, null);
end $$;

-- Sohbet / Kürsü'den "Davaya delil ekle" için: delil ekleyebileceğim açık davalar
create or replace function public.adliye_delil_davalarim()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'tur', d.tur, 'taraf', oyun.delil_taraf(d, p.id),
      'davaci', coalesce((select pa.ad from oyun.partiler pa where pa.id = d.davaci_parti), oyun.kad(d.davaci), d.davaci_bakanlik),
      'davali', coalesce(d.davali_kurum_ad, (select pa.ad from oyun.partiler pa where pa.id = d.davali_parti), oyun.kad(d.davali)),
      'durum', d.durum) order by d.id desc)
    from oyun.adliye_davalar d
   where (d.durum = 'acik' or (d.durum = 'karar' and not coalesce(d.kesin, false) and coalesce(d.karar, '') <> 'dusme'))
     and oyun.delil_taraf(d, p.id) is not null), '[]'::jsonb);
end $$;

-- Dava ekranından kayıt seçmek için: son cüzdan hareketlerim
create or replace function public.adliye_delil_para_hareketlerim()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', h.id, 'tutar', h.tutar, 'tur', h.tur, 'aciklama', h.aciklama, 'zaman', h.zaman) order by h.id desc)
    from (select * from oyun.hesap_hareket where user_id = p.id order by id desc limit 40) h), '[]'::jsonb);
end $$;

-- Bekleyen (yarım kalmış) fotoğraf kayıtlarını temizle (zamanlayıcı, saatte bir)
create or replace function oyun.adliye_delil_tick()
returns void language sql set search_path = '' as $$
  update oyun.adliye_delil set durum = 'kaldirildi', kaldirma_at = now(), kaldirma_neden = 'Yükleme tamamlanmadı'
   where durum = 'bekliyor' and zaman < now() - interval '2 hours';
$$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('adliye_delil', 'select oyun.adliye_delil_tick()', 60, 17, 50, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = 60, aktif = true;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s, p.proname ad from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('delil_taraf', 'delil_yonetim_mi', 'delil_gorebilir', 'delil_dava_acik', 'delil_ekleme_kontrol',
              'delil_bildir_karsi', 'adliye_delil_tick'))
        or (n.nspname = 'public' and p.proname in ('adliye_delil_liste', 'adliye_delil_foto_hazirla', 'adliye_delil_foto_onayla', 'adliye_delil_kayit_ekle',
              'adliye_delil_kaldir', 'adliye_delil_bildir', 'adliye_delil_davalarim', 'adliye_delil_para_hareketlerim',
              'adliye_delil_dosya_yuklenebilir', 'adliye_delil_dosya_gorebilir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then
      execute format('grant execute on function %s to authenticated', r.fn);
    end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
-- İlk sürümde (aynı gün) oyun şemasına konan koşullar kaldırılır.
drop function if exists oyun.delil_dosya_yuklenebilir(text);
drop function if exists oyun.delil_dosya_gorebilir(text);
