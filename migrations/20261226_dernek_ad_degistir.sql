-- 26.12.2026 (Destek #3758, #3759 · Ercan onayı): dernek başkanı derneğin adını değiştirebilir.
-- Şirket adıyla aynı kurallar: kuruluştan sonraki ilk 24 saatte bir kez ücretsiz; sonra Ad Değiştirme hakkı ya da harç; 7 günde bir.
create table if not exists oyun.dernek_ad_gecmis(id bigint generated always as identity primary key, dernek_id bigint not null references oyun.dernekler(id) on delete cascade,
  eski text not null, yeni text not null, degistiren uuid, odeme text not null, tutar numeric not null default 0, zaman timestamptz not null);
create index if not exists dernek_ad_gecmis_ix on oyun.dernek_ad_gecmis(dernek_id, id desc);
alter table oyun.dernek_ad_gecmis enable row level security;
revoke all on oyun.dernek_ad_gecmis from public, anon, authenticated;

create or replace function public.dernek_ad_bilgi(p_dernek bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare u uuid := auth.uid(); d oyun.dernekler; t timestamptz := oyun.simdi(); son timestamptz; ilk boolean;
begin
  select * into d from oyun.dernekler where id = p_dernek;
  if u is null or d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  select max(zaman) into son from oyun.dernek_ad_gecmis where dernek_id = d.id;
  ilk := son is null and d.kurulus > t - interval '24 hours';
  return jsonb_build_object('ad', d.ad, 'yetkili', not d.kapali and d.baskan = u, 'ucretsiz', ilk, 'ucretsiz_bitis', case when ilk then d.kurulus + interval '24 hours' end,
    'bekleme_bitis', case when son > t - interval '7 days' then son + interval '7 days' end, 'harc', oyun.sirket_ad_harc(),
    'jeton', coalesce((select adet from oyun.magaza_jeton where user_id = u and kod = 'ad_degis'), 0));
end $f$;

create or replace function public.dernek_ad_degistir(p_dernek bigint, p_ad text, p_odeme text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; y text := btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g'));
  son timestamptz; odeme text; tutar numeric := 0; dur bigint;
begin
  if p.id is null then raise exception 'Oturum açmalısın.'; end if;
  select * into d from oyun.dernekler where id = p_dernek for update;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if d.kapali then raise exception 'Kapanmış derneğin adı değiştirilemez.'; end if;
  if d.baskan is distinct from p.id then raise exception 'Derneğin adını yalnız başkan değiştirebilir.'; end if;
  if to_regprocedure('oyun.kurum_durdurma_aktif(text,bigint)') is not null then
    execute 'select (oyun.kurum_durdurma_aktif($1, $2)).id' into dur using 'dernek', d.id;
    if dur is not null then raise exception 'Derneğin faaliyetleri oyun yönetimi kararıyla durduruldu; adı şu an değiştirilemez.'; end if;
  end if;
  if y = d.ad then raise exception 'Yeni ad şimdikiyle aynı.'; end if;
  if char_length(y) < 4 or char_length(y) > 50 then raise exception 'Dernek adı 4-50 karakter olmalı.'; end if;
  if y !~ '^[A-Za-zçğıöşüÇĞİÖŞÜâîûÂÎÛ0-9'' .,&-]+$' then raise exception 'Dernek adında yalnız harf, rakam ve noktalama kullanılabilir.'; end if;
  if oyun.yasakli_ad(y) then raise exception 'Gerçek kurumları çağrıştıran ya da uygunsuz adlar kullanılamaz.'; end if;
  perform oyun.metin_temizle(y, 50);
  if exists (select 1 from oyun.dernekler x where x.id <> d.id and not x.kapali and lower(x.ad) = lower(y)) then raise exception 'Bu adla bir dernek zaten var.'; end if;
  select max(zaman) into son from oyun.dernek_ad_gecmis where dernek_id = d.id;
  if son > t - interval '7 days' then raise exception 'Derneğin adı en son % tarihinde değişti; 7 gün dolmadan yeniden değiştirilemez.', to_char(son at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
  if son is null and d.kurulus > t - interval '24 hours' then odeme := 'ucretsiz';
  elsif p_odeme = 'jeton' then
    update oyun.magaza_jeton set adet = adet - 1 where user_id = p.id and kod = 'ad_degis' and adet > 0;
    if not found then raise exception 'Ad değiştirme hakkın yok. Mağazadan alabilir ya da harcı cüzdanından ödeyebilirsin.'; end if;
    odeme := 'jeton';
  elsif p_odeme = 'para' then
    tutar := oyun.sirket_ad_harc();
    perform oyun.para_islem(p.id, -tutar, 'dernek', format('%s · dernek adı değişikliği harcı', d.ad), t);
    perform oyun.hazine_kaydet('diger_gelir', round(tutar / greatest(oyun.pazar_tl_milyar(), 1), 6), 'Dernek adı değişikliği harcı');
    odeme := 'para';
  else raise exception 'Ödeme yolunu seç: ad değiştirme hakkı ya da % ₺ harç.', oyun.tl(oyun.sirket_ad_harc());
  end if;
  insert into oyun.dernek_ad_gecmis(dernek_id, eski, yeni, degistiren, odeme, tutar, zaman) values (d.id, d.ad, y, p.id, odeme, tutar, t);
  update oyun.dernekler set ad = y where id = d.id;
  update oyun.pano_yayin set sahip_ad = y where sahip_tur = 'dernek' and sahip_id = d.id and (bit is null or bit > t);
  perform set_config('oyun.mkd_sistem', '1', true);
  update oyun.akis set kurum_ad = y where kurum_tur = 'dernek' and kurum_id = d.id::text and kurum_ad is distinct from y;
  perform set_config('oyun.mkd_sistem', '', true);
  insert into oyun.bildirimler(user_id, zaman, metin) select u.user_id, t, format('Üyesi olduğun %s derneğinin yeni adı: %s.', d.ad, y) from oyun.dernek_uyeler u where u.dernek_id = d.id and u.user_id <> p.id;
  perform oyun.olay('dernek', format('%s derneği adını %s olarak değiştirdi.', d.ad, y), d.merkez_il, null, t);
  return jsonb_build_object('tamam', true, 'ad', y, 'odeme', odeme, 'tutar', tutar);
end $f$;
revoke all on function public.dernek_ad_bilgi(bigint), public.dernek_ad_degistir(bigint, text, text) from public, anon;
grant execute on function public.dernek_ad_bilgi(bigint), public.dernek_ad_degistir(bigint, text, text) to authenticated, service_role;
