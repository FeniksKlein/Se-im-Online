-- =====================================================================
--  20.12.2026 · DESTEK MASASINA DELİL (Ercan: "Destek masasına da bunu ekle, bize de gönderebilsinler")
--  Yönetime Yaz talebine oyuncu delil ekler: oyun kaydı (sohbet / özel mesaj / para hareketi / Kürsü)
--  ya da fotoğraf / ekran görüntüsü. Kurallar adliye delil dosyasıyla aynı (zz_20261220_adliye_delil.sql):
--   • ekleyen: talebin sahibi, talep kapanmadan; talep başına 5 fotoğraf + 10 oyun kaydı
--   • gören: talebin sahibi, bütün moderatörler, kurucu
--   • kayıt eklendiği hâliyle saklanır; fotoğraf aynı özel depoda (adliye-delil/destek/...)
--   • eklenince talep sohbetine "📎 Delil eklendi" satırı düşer, talep "yanıt bekliyor"a döner
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.destek_ek (
  id bigserial primary key,
  talep_id bigint not null references oyun.destek_talep(id),
  user_id uuid not null,
  tur text not null check (tur in ('foto', 'mesaj', 'ozel', 'para', 'kursu')),
  kaynak_id bigint,
  icerik jsonb,
  yol text unique,
  aciklama text,
  durum text not null default 'aktif' check (durum in ('bekliyor', 'aktif', 'kaldirildi')),
  zaman timestamptz not null default now(),
  kaldiran uuid,
  kaldirma_at timestamptz
);
create index if not exists destek_ek_talep_ix on oyun.destek_ek(talep_id, id);
create unique index if not exists destek_ek_kayit_tek on oyun.destek_ek(talep_id, tur, kaynak_id)
  where tur <> 'foto' and durum <> 'kaldirildi';
alter table oyun.destek_ek enable row level security;

-- Oyun kaydının değişmez kopyası (adliye ve destek ortak). Oyuncu yalnız görebildiği kaydı alabilir.
create or replace function oyun.delil_kayit_kopya(p oyun.profiller, p_tur text, p_kaynak bigint, p_kanal text)
returns jsonb language plpgsql stable set search_path = '' as $$
declare m oyun.mesajlar; oz oyun.ozel; hh oyun.hesap_hareket; ak oyun.akis; k text; pr oyun.profiller;
begin
  if p_kaynak is null then raise exception 'Delil olacak kayıt seçilmedi.'; end if;
  if p_tur = 'mesaj' then
    select * into m from oyun.mesajlar where id = p_kaynak;
    k := oyun.kanal_coz(p, coalesce(p_kanal, ''));
    if m.id is null or m.gizli or k is null or m.kanal <> k then raise exception 'Bu mesaj bulunamadı ya da bu sohbeti göremiyorsun.'; end if;
    select * into pr from oyun.profiller where id = m.user_id;
    return jsonb_build_object('yazan', case when m.gorevli then 'Oyun Yönetimi' else coalesce(pr.kad, '(silinmiş)') end,
      'ad', case when m.gorevli then null else nullif(btrim(pr.ad_soyad), '') end,
      'yer', coalesce(oyun.kanal_baslik(p, p_kanal), p_kanal), 'metin', m.metin, 'zaman', m.zaman, 'duzenlendi', m.duzenlendi is not null);
  elsif p_tur = 'ozel' then
    select * into oz from oyun.ozel where id = p_kaynak and (gonderen = p.id or alici = p.id);
    if oz.id is null or oz.herkesten_sildi is not null or oz.gizli then raise exception 'Bu özel mesaj bulunamadı.'; end if;
    return jsonb_build_object('yazan', oyun.kad(oz.gonderen), 'alan', oyun.kad(oz.alici), 'yer', 'Özel mesaj', 'metin', oz.metin, 'zaman', oz.zaman, 'duzenlendi', oz.duzenlendi is not null);
  elsif p_tur = 'para' then
    select * into hh from oyun.hesap_hareket where id = p_kaynak and user_id = p.id;
    if hh.id is null then raise exception 'Bu para hareketi bulunamadı (yalnız kendi cüzdan hareketini ekleyebilirsin).'; end if;
    return jsonb_build_object('sahibi', oyun.kad(hh.user_id), 'tutar', hh.tutar, 'tur', hh.tur, 'metin', hh.aciklama, 'zaman', hh.zaman, 'yer', 'Cüzdan hareketi');
  elsif p_tur = 'kursu' then
    select * into ak from oyun.akis where id = p_kaynak;
    if ak.id is null or ak.gizli then raise exception 'Bu Kürsü gönderisi bulunamadı.'; end if;
    return jsonb_build_object('yazan', coalesce(nullif(ak.kurum_ad, ''), oyun.kad(ak.user_id)), 'metin', ak.metin, 'zaman', ak.zaman, 'yer', 'Kürsü');
  end if;
  raise exception 'Geçersiz delil türü.';
end $$;

create or replace function oyun.destek_ek_gorebilir(p_talep bigint, u uuid)
returns boolean language sql stable set search_path = '' as $$
  select u is not null and (exists (select 1 from oyun.destek_talep t where t.id = p_talep and t.user_id = u) or oyun.delil_yonetim_mi(u))
$$;

create or replace function oyun.destek_ek_talep_kontrol(p_talep bigint, p oyun.profiller)
returns oyun.destek_talep language plpgsql set search_path = '' as $$
declare d oyun.destek_talep;
begin
  if not coalesce((select a.acik from oyun.adliye_delil_ayar a), true) then raise exception 'Delil ekleme şu anda kapalı.'; end if;
  select * into d from oyun.destek_talep where id = p_talep and user_id = p.id for update;
  if d.id is null then raise exception 'Talep bulunamadı.'; end if;
  if d.durum = 'kapali' then raise exception 'Bu talep kapatıldı. Yeni bir durum varsa yeni talep aç.'; end if;
  return d;
end $$;

create or replace function oyun.destek_ek_haber(d oyun.destek_talep, p oyun.profiller, v_metin text, t timestamptz)
returns void language plpgsql set search_path = '' as $$
begin
  insert into oyun.destek_mesaj (talep_id, yazan, gorevli, metin, zaman) values (d.id, p.id, false, v_metin, t);
  update oyun.destek_talep set durum = 'yeni', son_hareket = t, okundu = true where id = d.id;
end $$;

create or replace function public.destek_ek_liste(p_talep bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.destek_talep; a oyun.adliye_delil_ayar; v_yon boolean;
begin
  select * into d from oyun.destek_talep where id = p_talep;
  if d.id is null or not oyun.destek_ek_gorebilir(d.id, p.id) then raise exception 'Talep bulunamadı.'; end if;
  select * into a from oyun.adliye_delil_ayar limit 1;
  v_yon := oyun.delil_yonetim_mi(p.id) and d.user_id <> p.id;
  return jsonb_build_object('gorebilir', true, 'yonetim', v_yon,
    'ekleyebilir', d.user_id = p.id and d.durum <> 'kapali' and coalesce(a.acik, true),
    'foto_acik', coalesce(a.acik, true) and coalesce(a.foto_acik, true),
    'foto_limit', coalesce(a.foto_limit, 5), 'kayit_limit', coalesce(a.kayit_limit, 10), 'foto_bayt', coalesce(a.foto_bayt, 2097152),
    'benim_foto', (select count(*) from oyun.destek_ek x where x.talep_id = d.id and x.tur = 'foto' and x.durum = 'aktif'),
    'benim_kayit', (select count(*) from oyun.destek_ek x where x.talep_id = d.id and x.tur <> 'foto' and x.durum = 'aktif'),
    'deliller', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'tur', x.tur, 'ekleyen', oyun.kad(x.user_id), 'aciklama', x.aciklama,
        'icerik', x.icerik, 'yol', x.yol, 'zaman', x.zaman, 'benim', x.user_id = p.id,
        'kaldirabilir', (x.user_id = p.id and d.durum <> 'kapali') or v_yon) order by x.id)
      from oyun.destek_ek x where x.talep_id = d.id and x.durum = 'aktif'), '[]'::jsonb));
end $$;

-- Moderatör talep kutusu için: talep başına ek sayısı
create or replace function public.destek_ek_sayilar(p_talepler bigint[])
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.delil_yonetim_mi(p.id) then return '{}'::jsonb; end if;
  return coalesce((select jsonb_object_agg(z.talep_id::text, z.n) from (
    select x.talep_id, count(*) n from oyun.destek_ek x where x.talep_id = any (coalesce(p_talepler, '{}')) and x.durum = 'aktif' group by 1) z), '{}'::jsonb);
end $$;

create or replace function public.destek_ek_foto_hazirla(p_talep bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.destek_talep; a oyun.adliye_delil_ayar; v_yol text; v_id bigint; n int;
begin
  d := oyun.destek_ek_talep_kontrol(p_talep, p);
  select * into a from oyun.adliye_delil_ayar limit 1;
  if not coalesce(a.foto_acik, true) then raise exception 'Fotoğraf delili şu anda kapalı; oyun kaydı ekleyebilirsin.'; end if;
  select count(*) into n from oyun.destek_ek x where x.talep_id = d.id and x.tur = 'foto'
     and (x.durum = 'aktif' or (x.durum = 'bekliyor' and x.zaman > now() - interval '30 minutes'));
  if n >= coalesce(a.foto_limit, 5) then raise exception 'Bir talebe en çok % fotoğraf ekleyebilirsin.', coalesce(a.foto_limit, 5); end if;
  if (select count(*) from oyun.destek_ek x where x.user_id = p.id and x.tur = 'foto' and x.zaman > now() - interval '10 minutes')
   + (select count(*) from oyun.adliye_delil x where x.ekleyen = p.id and x.tur = 'foto' and x.zaman > now() - interval '10 minutes') >= 6 then
    raise exception 'Çok hızlı fotoğraf ekliyorsun; birkaç dakika sonra yeniden dene.';
  end if;
  v_yol := 'destek/' || d.id || '/' || p.id || '/' || replace(gen_random_uuid()::text, '-', '') || '.jpg';
  insert into oyun.destek_ek(talep_id, user_id, tur, yol, durum, zaman) values (d.id, p.id, 'foto', v_yol, 'bekliyor', now()) returning id into v_id;
  return jsonb_build_object('id', v_id, 'yol', v_yol, 'kova', 'adliye-delil', 'foto_bayt', coalesce(a.foto_bayt, 2097152));
end $$;

create or replace function public.destek_ek_foto_onayla(p_id bigint, p_aciklama text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.destek_ek; d oyun.destek_talep; o record; v_ac text; t timestamptz := oyun.simdi();
begin
  select * into x from oyun.destek_ek where id = p_id and user_id = p.id and tur = 'foto' for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'Fotoğraf yükleme kaydı bulunamadı; yeniden dene.'; end if;
  d := oyun.destek_ek_talep_kontrol(x.talep_id, p);
  select ob.metadata into o from storage.objects ob where ob.bucket_id = 'adliye-delil' and ob.name = x.yol;
  if o.metadata is null then raise exception 'Fotoğraf sunucuya ulaşmadı; internetini kontrol edip yeniden dene.'; end if;
  if coalesce((o.metadata->>'size')::bigint, 0) > coalesce((select a.foto_bayt from oyun.adliye_delil_ayar a), 2097152) then raise exception 'Fotoğraf çok büyük (en çok 2 MB).'; end if;
  v_ac := nullif(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_ac, '')) > 300 then raise exception 'Açıklama en çok 300 karakter olmalı.'; end if;
  update oyun.destek_ek set durum = 'aktif', aciklama = v_ac, zaman = t,
    icerik = jsonb_build_object('boyut', (o.metadata->>'size')::bigint, 'tip', o.metadata->>'mimetype') where id = x.id;
  perform oyun.destek_ek_haber(d, p, '📎 Delil eklendi: fotoğraf' || coalesce(' — ' || v_ac, ''), t);
  return jsonb_build_object('tamam', true, 'id', x.id);
end $$;

create or replace function public.destek_ek_kayit_ekle(p_talep bigint, p_tur text, p_kaynak bigint, p_kanal text default null, p_aciklama text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); d oyun.destek_talep; a oyun.adliye_delil_ayar; v_ic jsonb; v_ac text; v_id bigint; t timestamptz := oyun.simdi();
begin
  d := oyun.destek_ek_talep_kontrol(p_talep, p);
  select * into a from oyun.adliye_delil_ayar limit 1;
  if (select count(*) from oyun.destek_ek x where x.talep_id = d.id and x.tur <> 'foto' and x.durum = 'aktif') >= coalesce(a.kayit_limit, 10) then
    raise exception 'Bir talebe en çok % oyun kaydı ekleyebilirsin.', coalesce(a.kayit_limit, 10);
  end if;
  if exists (select 1 from oyun.destek_ek x where x.user_id = p.id and x.zaman > t - interval '5 seconds') then raise exception 'Biraz yavaş: birkaç saniye sonra yeniden dene.'; end if;
  v_ic := oyun.delil_kayit_kopya(p, p_tur, p_kaynak, p_kanal);
  v_ac := nullif(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_ac, '')) > 300 then raise exception 'Açıklama en çok 300 karakter olmalı.'; end if;
  if exists (select 1 from oyun.destek_ek x where x.talep_id = d.id and x.tur = p_tur and x.kaynak_id = p_kaynak and x.durum <> 'kaldirildi') then
    raise exception 'Bu kayıt bu talebe zaten eklendi.';
  end if;
  insert into oyun.destek_ek(talep_id, user_id, tur, kaynak_id, icerik, aciklama, durum, zaman)
  values (d.id, p.id, p_tur, p_kaynak, v_ic, v_ac, 'aktif', t) returning id into v_id;
  perform oyun.destek_ek_haber(d, p, '📎 Delil eklendi: ' || case p_tur when 'mesaj' then 'sohbet mesajı' when 'ozel' then 'özel mesaj' when 'para' then 'para hareketi' else 'Kürsü gönderisi' end
    || ' (' || coalesce(v_ic->>'yazan', v_ic->>'sahibi', '') || ')' || coalesce(' — ' || v_ac, ''), t);
  return jsonb_build_object('tamam', true, 'id', v_id, 'talep', d.id);
end $$;

create or replace function public.destek_ek_kaldir(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.destek_ek; d oyun.destek_talep; t timestamptz := oyun.simdi();
begin
  select * into x from oyun.destek_ek where id = p_id and durum = 'aktif' for update;
  if x.id is null then raise exception 'Delil bulunamadı.'; end if;
  select * into d from oyun.destek_talep where id = x.talep_id;
  if not ((x.user_id = p.id and d.durum <> 'kapali') or (oyun.delil_yonetim_mi(p.id) and x.user_id <> p.id)) then raise exception 'Bu delili kaldırma yetkin yok.'; end if;
  update oyun.destek_ek set durum = 'kaldirildi', kaldiran = p.id, kaldirma_at = t where id = x.id;
  return jsonb_build_object('tamam', true);
end $$;

-- Sohbet / Kürsü'den gönderirken: açık taleplerim
create or replace function public.destek_ek_taleplerim()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'konu', t.konu, 'hedef', oyun.kad(t.hedef), 'durum', t.durum,
      'ozet', left(t.metin, 90)) order by t.id desc)
    from (select * from oyun.destek_talep where user_id = p.id and durum <> 'kapali' order by id desc limit 10) t), '[]'::jsonb);
end $$;

-- Depo koşulları: destek fotoğrafları da aynı kovada (destek/ önekiyle)
create or replace function public.adliye_delil_dosya_yuklenebilir(p_yol text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.adliye_delil x
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'bekliyor'
                    and x.ekleyen = auth.uid() and x.zaman > now() - interval '30 minutes')
      or exists (select 1 from oyun.destek_ek x
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'bekliyor'
                    and x.user_id = auth.uid() and x.zaman > now() - interval '30 minutes')
$$;
create or replace function public.adliye_delil_dosya_gorebilir(p_yol text)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.adliye_delil x join oyun.adliye_davalar d on d.id = x.dava_id
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'aktif'
                    and oyun.delil_gorebilir(d, auth.uid()))
      or exists (select 1 from oyun.destek_ek x
                  where x.yol = p_yol and x.tur = 'foto' and x.durum = 'aktif'
                    and oyun.destek_ek_gorebilir(x.talep_id, auth.uid()))
$$;

create or replace function oyun.adliye_delil_tick()
returns void language sql set search_path = '' as $$
  update oyun.adliye_delil set durum = 'kaldirildi', kaldirma_at = now(), kaldirma_neden = 'Yükleme tamamlanmadı'
   where durum = 'bekliyor' and zaman < now() - interval '2 hours';
  update oyun.destek_ek set durum = 'kaldirildi', kaldirma_at = now()
   where durum = 'bekliyor' and zaman < now() - interval '2 hours';
$$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('delil_kayit_kopya', 'destek_ek_gorebilir', 'destek_ek_talep_kontrol', 'destek_ek_haber', 'adliye_delil_tick'))
        or (n.nspname = 'public' and p.proname in ('destek_ek_liste', 'destek_ek_sayilar', 'destek_ek_foto_hazirla', 'destek_ek_foto_onayla', 'destek_ek_kayit_ekle',
              'destek_ek_kaldir', 'destek_ek_taleplerim', 'adliye_delil_dosya_yuklenebilir', 'adliye_delil_dosya_gorebilir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.fn); end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
