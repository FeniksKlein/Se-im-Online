-- =====================================================================
--  03.12.2026 · Şirket adı değiştirme (destek #737 üzerine)
--  - Kuruluştan sonraki ilk 24 saatte bir kez ücretsiz (yazım hatası düzeltme).
--  - Sonrası: mağazadaki "Ad Değiştirme" hakkı (jeton 'ad_degis') ya da cüzdandan
--    50.000 ₺ ticaret sicil harcı (Hazine'ye 'diger_gelir').
--  - İki değişiklik arasında 7 gün. Yalnız şirketi yöneten (oyun.sirket_yonetici_mi).
--  - Ad: 3-50 karakter, küfür / bölücü / link / gerçek marka (tetikleyici) yok,
--    başka bir aktif şirketin birebir aynısı olamaz.
--  - Ortaklara bildirim, ekonomi olayı, geçmiş kaydı; aktif pano yayınlarında ve
--    belediye ruhsat kayıtlarında ad kopyaları güncellenir.
-- =====================================================================

create table if not exists oyun.sirket_ad_gecmis (
  id bigserial primary key,
  sirket_id bigint not null references oyun.sirketler(id),
  eski text not null,
  yeni text not null,
  degistiren uuid,
  odeme text not null default 'ucretsiz',
  tutar numeric not null default 0,
  zaman timestamptz not null default now()
);
create index if not exists sirket_ad_gecmis_sirket on oyun.sirket_ad_gecmis (sirket_id, zaman desc);
alter table oyun.sirket_ad_gecmis enable row level security;
revoke all on oyun.sirket_ad_gecmis from public, anon, authenticated;

create or replace function oyun.sirket_ad_harc() returns numeric language sql immutable as $$ select 50000::numeric $$;

create or replace function oyun.sirket_ad_hata(p_ad text, p_sirket bigint)
returns text language plpgsql stable set search_path to '' as $$
declare y text := btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')); m text;
begin
  if char_length(y) not between 3 and 50 then return 'Şirket adı 3-50 karakter olmalı.'; end if;
  if y ~* '(https?://|www\.|\.(com|net|org|tr|io|gg|me)\b|discord|t\.me)' then return 'Şirket adında link ya da site adresi olamaz.'; end if;
  if oyun.kufurlu(y) then return 'Şirket adında uygunsuz bir ifade var.'; end if;
  if oyun.bolucu(y) then return 'Şirket adı oyun kurallarına aykırı.'; end if;
  m := oyun.yasakli_marka(y);
  if m is not null then return format('Gerçek bir şirketin ya da markanın adı (%s) kullanılamaz. Oyun kurgudur; kendi markanı yarat.', m); end if;
  if exists (select 1 from oyun.sirketler s where s.aktif and s.id <> p_sirket and lower(s.ad) = lower(y)) then
    return 'Bu adla kayıtlı başka bir şirket var.'; end if;
  return null;
end $$;

create or replace function public.sirket_ad_bilgi(p_sirket bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare u uuid := auth.uid(); s oyun.sirketler; t timestamptz := oyun.simdi(); son timestamptz; ilk boolean;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  if u is null or s.id is null then raise exception 'Şirket bulunamadı.'; end if;
  select max(zaman) into son from oyun.sirket_ad_gecmis where sirket_id = s.id;
  ilk := son is null and s.kurulus > t - interval '24 hours';
  return jsonb_build_object(
    'ad', s.ad,
    'yetkili', s.aktif and oyun.sirket_yonetici_mi(s.id, u),
    'ucretsiz', ilk,
    'ucretsiz_bitis', case when ilk then s.kurulus + interval '24 hours' end,
    'bekleme_bitis', case when son is not null and son > t - interval '7 days' then son + interval '7 days' end,
    'harc', oyun.sirket_ad_harc(),
    'jeton', coalesce((select adet from oyun.magaza_jeton where user_id = u and kod = 'ad_degis'), 0),
    'gecmis', coalesce((select jsonb_agg(jsonb_build_object('eski', g.eski, 'yeni', g.yeni, 'zaman', g.zaman) order by g.id desc)
                        from (select * from oyun.sirket_ad_gecmis where sirket_id = s.id order by id desc limit 5) g), '[]'::jsonb));
end $$;

create or replace function public.sirket_ad_degistir(p_sirket bigint, p_ad text, p_odeme text default 'ucretsiz')
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.sirketler;
  y text := btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')); h text; son timestamptz; odeme text; tutar numeric := 0;
begin
  select * into s from oyun.sirketler where id = p_sirket for update;
  if s.id is null or not s.aktif then raise exception 'Şirket bulunamadı.'; end if;
  if not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Şirketin adını yalnız şirketi yöneten (en az %%50 pay ya da atanmış yönetici) değiştirebilir.'; end if;
  if y = s.ad then raise exception 'Yeni ad şimdikiyle aynı.'; end if;
  h := oyun.sirket_ad_hata(y, s.id);
  if h is not null then raise exception '%', h; end if;
  select max(zaman) into son from oyun.sirket_ad_gecmis where sirket_id = s.id;
  if son is not null and son > t - interval '7 days' then
    raise exception 'Şirketin adı en son % tarihinde değişti; 7 gün dolmadan yeniden değiştirilemez.', to_char(son at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;

  if son is null and s.kurulus > t - interval '24 hours' then
    odeme := 'ucretsiz';
  elsif p_odeme = 'jeton' then
    update oyun.magaza_jeton set adet = adet - 1 where user_id = p.id and kod = 'ad_degis' and adet > 0;
    if not found then raise exception 'Ad değiştirme hakkın yok. Mağaza › Ad Değiştirme ürününden alabilir ya da harcı oyun parasıyla ödeyebilirsin.'; end if;
    odeme := 'jeton';
  elsif p_odeme = 'para' then
    tutar := oyun.sirket_ad_harc();
    perform oyun.para_islem(p.id, -tutar, 'sirket', format('%s · şirket adı değişikliği ticaret sicil harcı', s.ad), t);
    perform oyun.hazine_kaydet('diger_gelir', round(tutar / greatest(oyun.pazar_tl_milyar(), 1), 6) /*harc_birim_20261211*/, 'Ticaret sicil harcı (şirket adı değişikliği)');
    odeme := 'para';
  else
    raise exception 'Ücretsiz değişiklik süresi geçti. Ödeme yolunu seç: ad değiştirme hakkı ya da % ₺ harç.', oyun.tl(oyun.sirket_ad_harc());
  end if;

  insert into oyun.sirket_ad_gecmis(sirket_id, eski, yeni, degistiren, odeme, tutar, zaman) values (s.id, s.ad, y, p.id, odeme, tutar, t);
  update oyun.sirketler set ad = y where id = s.id;
  update oyun.bel_yatirim_ruhsat set sirket_adi = y where sirket_id = s.id;
  update oyun.pano_yayin set sahip_ad = y where sahip_tur = 'sirket' and sahip_id = s.id and (bit is null or bit > t);

  insert into oyun.bildirimler(user_id, zaman, metin)
  select o.user_id, t, format('Ortağı olduğun %s şirketinin adı %s olarak değiştirildi.', s.ad, y)
    from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.pay > 0 and o.user_id <> p.id;
  perform oyun.bildir(p.id, format('Şirketinin adı %s olarak değiştirildi.', y), t);
  perform oyun.olay('ekonomi', format('%s şirketi adını %s olarak değiştirdi.', s.ad, y), null, null, t);
  return public.sirket_ad_bilgi(s.id) || jsonb_build_object('odeme', odeme, 'tutar', tutar);
end $$;

revoke all on function public.sirket_ad_bilgi(bigint), public.sirket_ad_degistir(bigint, text, text) from public, anon;
grant execute on function public.sirket_ad_bilgi(bigint), public.sirket_ad_degistir(bigint, text, text) to authenticated;
revoke all on function oyun.sirket_ad_hata(text, bigint), oyun.sirket_ad_harc() from public, anon, authenticated;

-- Mağaza açıklaması: aynı hak şirket adı için de kullanılır
update oyun.paketler set aciklama = 'Bir hak, bir değişiklik: oyunda görünen ad soyadını (Profilim › Ad soyad), kullanıcı adını (Mağaza › Hizmetler) ya da yönettiğin bir şirketin adını (Şirketim › Özet) değiştirirsin. Değişiklik herkese duyurulur.'
 where urun_id = 'secimonline.username_change';
