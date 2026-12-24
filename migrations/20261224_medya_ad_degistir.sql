-- 24.12.2026 (Destek #3534, kurtx): gazete ve TV kanalı adı değiştirilebilir. Sahibi, 50.000 ₺ harç, 7 günde bir.
-- CANLIDA: medya_ad_degistir_20261224 (geri alınan testler yalnız canlı göçün içinde çalıştırıldı).
create table if not exists oyun.medya_ad_gecmis (
  id bigint generated always as identity primary key,
  tur text not null check (tur in ('gazete', 'tv')),
  kurum_id bigint not null,
  eski text not null, yeni text not null,
  degistiren uuid references oyun.profiller(id) on delete set null,
  tutar numeric not null default 0,
  zaman timestamptz not null default now());
create index if not exists medya_ad_gecmis_ix on oyun.medya_ad_gecmis (tur, kurum_id, zaman desc);
alter table oyun.medya_ad_gecmis enable row level security;

create or replace function oyun.medya_ad_hata(p_tur text, p_id bigint, p_ad text)
returns text language plpgsql stable security definer set search_path = '' as $f$
declare y text := btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')); m text; d text; enaz int := case when p_tur = 'gazete' then 4 else 3 end;
begin
  if char_length(y) not between enaz and 40 then return format('Ad %s-40 karakter olmalı.', enaz); end if;
  if y !~ '[[:alpha:]çğıöşüÇĞİÖŞÜ]' then return 'Adda en az bir harf olmalı.'; end if;
  if y ~* '(https?://|www\.|\.(com|net|org|tr|io|gg|me)\M|discord|t\.me)' then return 'Adda link ya da site adresi olamaz.'; end if;
  if oyun.kufurlu(y) then return 'Adda uygunsuz bir ifade var.'; end if;
  if oyun.bolucu(y) then return 'Bu ad oyun kurallarına aykırı.'; end if;
  m := oyun.yasakli_marka(y);
  if m is null then
    -- Gerçek yayın adları yalnız birebir (sondaki gazete/tv/haber eki atılarak) engellenir; "Yeni Sabah" gibi adlar serbesttir.
    d := btrim(regexp_replace(lower(translate(y, 'İIŞĞÜÖÇ', 'iışğüöç')), '\s*(gazetesi|gazete|televizyonu|tv|haber)$', ''));
    if d = any (array['hürriyet','milliyet','sabah','cumhuriyet','sözcü','posta','yeni şafak','akşam','takvim','birgün','evrensel','karar','star','yeniçağ','fanatik','fotomaç',
                      'korkusuz','aydınlık','türkgün','dünya','yeni akit','akit','nefes','halk','halktv','a','tele1','tele 1','fox','now','kanal 7','beyaz','tgrt','ulusal kanal','flash',
                      'szc','krt','tv100','teve2','360','ekol','ülke','global','haber global','bloomberg ht','bengütürk','24']) then m := y; end if;
  end if;
  if m is not null then return format('Gerçek bir yayın kuruluşunun ya da markanın adı (%s) kullanılamaz. Oyun kurgudur; kendi adını yarat.', m); end if;
  if exists (select 1 from oyun.mod_icerik_arsiv a where a.tur = 'kurum_ad' and a.kurum_tur = p_tur and a.kurum_id = p_id and a.geri_zaman is null and lower(a.baslik) = lower(y)) then
    return 'Bu ad oyun yönetimi tarafından kaldırılmıştı; yeniden kullanılamaz.'; end if;
  if (p_tur = 'gazete' and exists (select 1 from oyun.oyuncu_gazeteleri g where g.aktif and g.id <> p_id and lower(g.ad) = lower(y)))
     or (p_tur = 'tv' and exists (select 1 from oyun.tv_kanal k where k.aktif and k.id <> p_id and lower(k.ad) = lower(y))) then
    return 'Bu ad kullanılıyor.'; end if;
  return null;
end $f$;

create or replace function oyun.medya_ad_bilgi(p_tur text, p_id bigint)
returns jsonb language sql stable security definer set search_path = '' as $f$
  select jsonb_build_object('harc', oyun.sirket_ad_harc(),
    'bekleme', (select max(g.zaman) + interval '7 days' from oyun.medya_ad_gecmis g where g.tur = p_tur and g.kurum_id = p_id and g.zaman > oyun.simdi() - interval '7 days'))
$f$;

create or replace function public.medya_ad_degistir(p_tur text, p_id bigint, p_ad text)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y text := btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g'));
  v_eski text; v_sahip uuid; v_bek timestamptz; h text; tutar numeric := oyun.sirket_ad_harc(); v_turad text;
begin
  if p_tur = 'gazete' then select ad, sahip into v_eski, v_sahip from oyun.oyuncu_gazeteleri where id = p_id and aktif for update; v_turad := 'gazetesi';
  elsif p_tur = 'tv' then select ad, sahip into v_eski, v_sahip from oyun.tv_kanal where id = p_id and aktif for update; v_turad := 'TV kanalı';
  else raise exception 'Tür geçersiz.'; end if;
  if v_eski is null then raise exception 'Yayın kuruluşu bulunamadı.'; end if;
  if v_sahip is distinct from p.id then raise exception 'Adı yalnız sahibi değiştirebilir.'; end if;
  if y = v_eski then raise exception 'Yeni ad şimdikiyle aynı.'; end if;
  v_bek := (oyun.medya_ad_bilgi(p_tur, p_id) ->> 'bekleme')::timestamptz;
  if v_bek is not null then raise exception 'Ad 7 günde bir değiştirilebilir. Yeniden değiştirebileceğin tarih: %.', to_char(v_bek at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
  h := oyun.medya_ad_hata(p_tur, p_id, y);
  if h is not null then raise exception '%', h; end if;
  perform oyun.para_islem(p.id, -tutar, 'vergi', format('%s · ad değişikliği harcı', v_eski), t);
  perform oyun.hazine_kaydet('diger_gelir', tutar / greatest(oyun.pazar_tl_milyar(), 1), 'Yayın kuruluşu ad değişikliği harcı');
  begin
    if p_tur = 'gazete' then update oyun.oyuncu_gazeteleri set ad = y where id = p_id; else update oyun.tv_kanal set ad = y where id = p_id; end if;
  exception when unique_violation then raise exception 'Bu ad kullanılıyor.'; end;
  perform set_config('oyun.mkd_sistem', '1', true);
  update oyun.pano_yayin set sahip_ad = y where sahip_tur = p_tur and sahip_id = p_id and durum = 'aktif';
  update oyun.akis set kurum_ad = y where kurum_tur = p_tur and kurum_id = p_id::text and kurum_ad is distinct from y;
  perform set_config('oyun.mkd_sistem', '', true);
  insert into oyun.medya_ad_gecmis(tur, kurum_id, eski, yeni, degistiren, tutar, zaman) values (p_tur, p_id, v_eski, y, p.id, tutar, t);
  perform oyun.olay('basin', format('%s %s adını %s olarak değiştirdi.', v_eski, v_turad, y), null, null, t);
  return jsonb_build_object('tamam', true, 'ad', y, 'eski', v_eski, 'tutar', tutar);
end $f$;

select oyun.yama_tek('public.gazete_detay(bigint)'::regprocedure, '''ad_degis''',
  array[$a$    'sahibim', g.sahip = p.id,$a$],
  array[$b$    'sahibim', g.sahip = p.id,
    'ad_degis', case when g.sahip = p.id then oyun.medya_ad_bilgi('gazete', g.id) end,$b$], array[1]);
select oyun.yama_tek('public.tv_kanal_detay(bigint)'::regprocedure, '''ad_degis''',
  array[$a$    'benim', sahip,$a$],
  array[$b$    'benim', sahip, 'ad_degis', case when sahip then oyun.medya_ad_bilgi('tv', k.id) end,$b$], array[1]);

revoke all on function oyun.medya_ad_hata(text, bigint, text), oyun.medya_ad_bilgi(text, bigint) from public, anon, authenticated;
revoke all on function public.medya_ad_degistir(text, bigint, text) from public, anon;
grant execute on function public.medya_ad_degistir(text, bigint, text) to authenticated, service_role;
