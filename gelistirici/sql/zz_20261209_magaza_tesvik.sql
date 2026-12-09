-- =====================================================================
--  09.12.2026 · MAĞAZA TEŞVİK PAKETİ (finans raporu önerileri 2–12)
--
--  • Başlangıç Paketi görünür: eski uygulamalar ürünü "baslangic_paketi" adıyla
--    arıyordu, ürünün adı secimonline.starter_pack. magaza_durum onu alınabilir
--    olduğu sürece "Oyun parası" listesinin başında da verir (baslangic: true).
--  • Hoş geldin ikramı: hesabın ilk 72 saatinde alınan Başlangıç Paketi cüzdana
--    50.000 ₺ fazla koyar (uygulama_ayar: baslangic_ikram, baslangic_ikram_saat).
--  • Siyaset Kartı bitmeden 3 gün ve 1 gün önce hatırlatma; yeni oyuncuya ikram
--    hatırlatması (oyun.magaza_tesvik_tick, zamanlayıcıda 30 dakikada bir).
--  • Abonelik hazırlığı: odeme_isle RENEWAL olayını da işler.
--  • Yeni ürün satırları KAPALI eklenir; mağazalarda ürün açılınca aktif edilir.
--  • "Bizi nereden duydun?" (kayit_kaynak_bildir), hesap silme nedeni
--    (hesap_silme_nedeni, kimliksiz), partiler arası destek ligi (parti_destek_ligi).
--  • Destek kutusunda çok alışveriş yapan oyuncunun talebi "öncelikli" işaretlenir.
--  Oyuncu verisini silmez, tekrar çalıştırmak güvenlidir.
-- =====================================================================

insert into oyun.uygulama_ayar(anahtar, deger) values ('baslangic_ikram', '50000'::jsonb), ('baslangic_ikram_saat', '72'::jsonb)
on conflict (anahtar) do nothing;

create or replace function oyun.baslangic_ikram(u uuid, t timestamptz) returns numeric
language sql stable set search_path to '' as $$
  select case when p.olusturma > t - make_interval(hours => coalesce((select (a.deger #>> '{}')::int from oyun.uygulama_ayar a where a.anahtar = 'baslangic_ikram_saat'), 72))
              then coalesce((select (a.deger #>> '{}')::numeric from oyun.uygulama_ayar a where a.anahtar = 'baslangic_ikram'), 0) else 0 end
    from oyun.profiller p where p.id = u
$$;

create table if not exists oyun.kayit_kaynak (
  user_id uuid primary key, kaynak text not null, zaman timestamptz not null default now());
alter table oyun.kayit_kaynak enable row level security;

create table if not exists oyun.hesap_silme_neden (
  id bigint generated always as identity primary key, zaman timestamptz not null default now(),
  neden text not null, metin text, odeme_adet integer not null default 0, hesap_gun integer not null default 0);
alter table oyun.hesap_silme_neden enable row level security;

create or replace function public.kayit_kaynak_bildir(p_kaynak text) returns jsonb
language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if p_kaynak is null or p_kaynak not in ('arkadas', 'magaza', 'tiktok', 'instagram', 'youtube', 'x', 'discord', 'reklam', 'eski_oyun', 'diger', 'gec') then
    raise exception 'Geçersiz seçim.';
  end if;
  insert into oyun.kayit_kaynak(user_id, kaynak, zaman) values (p.id, p_kaynak, oyun.simdi()) on conflict (user_id) do nothing;
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.hesap_silme_nedeni(p_neden text, p_metin text default null) returns jsonb
language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  if p_neden is null or p_neden not in ('karisik', 'zaman', 'sikildim', 'pahali', 'haksizlik', 'teknik', 'diger') then raise exception 'Geçersiz seçim.'; end if;
  insert into oyun.hesap_silme_neden(zaman, neden, metin, odeme_adet, hesap_gun)
  values (t, p_neden, nullif(left(btrim(coalesce(p_metin, '')), 300), ''),
          (select count(*) from oyun.satin_almalar s where s.user_id = p.id and not coalesce(s.iade, false)),
          greatest(extract(day from t - p.olusturma)::int, 0));
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.parti_destek_ligi() returns jsonb
language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
        ay timestamptz := date_trunc('month', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  return (
    with d as (
      select k.parti_id, k.user_id from oyun.m2_gm_katki k where k.zaman >= ay
      union
      select b.parti_id, b.user_id from oyun.m2_bagisci b where b.bitis > t),
    s as (
      select pa.id, pa.ad, pa.kisa, count(distinct d.user_id) destekci,
             row_number() over (order by count(distinct d.user_id) desc, pa.id) sira
        from d join oyun.partiler pa on pa.id = d.parti_id and not pa.kapali group by pa.id, pa.ad, pa.kisa)
    select jsonb_build_object(
      'liste', coalesce((select jsonb_agg(jsonb_build_object('sira', s.sira, 'parti_id', s.id, 'ad', s.ad, 'kisa', s.kisa, 'destekci', s.destekci, 'benim', s.id = p.parti_id) order by s.sira)
                           from s where s.sira <= 10), '[]'::jsonb),
      'benim', (select jsonb_build_object('sira', s.sira, 'destekci', s.destekci, 'kisa', s.kisa) from s where s.id = p.parti_id),
      'partim', (select jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa) from oyun.partiler pa where pa.id = p.parti_id and not pa.kapali)));
end $$;

-- Hatırlatmalar: 10.00–22.00 arası, kişi başına her biri bir kez (akilli_bildirim anahtarı).
create or replace function oyun.magaza_tesvik_tick() returns jsonb
language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare t timestamptz := oyun.simdi(); saat int := extract(hour from t at time zone 'Europe/Istanbul')::int;
        r record; n_kart int := 0; n_bas int := 0; gunluk numeric := oyun.kart_gunluk(); kalan int; ikram numeric; ikram_saat int;
begin
  if saat < 10 or saat >= 22 then return jsonb_build_object('atlandi', 'saat'); end if;
  if coalesce((select deger from oyun.uygulama_ayar where anahtar = 'satis_acik') = 'false'::jsonb, false) then return jsonb_build_object('atlandi', 'satis_kapali'); end if;
  for r in select h.user_id, h.kart_bitis from oyun.magaza_hesap h join oyun.profiller p on p.id = h.user_id
            where h.kart_bitis > t and h.kart_bitis <= t + interval '3 days' and not p.yasakli
            order by h.kart_bitis limit 300 loop
    begin
      kalan := case when r.kart_bitis <= t + interval '1 day' then 1 else 3 end;
      if oyun.yo_bildir(r.user_id, 'kart_bitis' || kalan || ':' || to_char(r.kart_bitis at time zone 'Europe/Istanbul', 'YYYYMMDD'),
           case when kalan = 1 then format('Siyaset Kartın yarın bitiyor (%s). Yenilersen süre üstüne eklenir; günlük %s ₺ ve reklamsız ödüller kesilmez. Mağaza › Siyaset Kartı.', to_char(r.kart_bitis at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), oyun.tl(gunluk))
                else format('Siyaset Kartının bitmesine 3 gün kaldı (%s). Şimdi yenilersen kalan günlerin yanmaz, süre üstüne eklenir. Mağaza › Siyaset Kartı.', to_char(r.kart_bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY')) end,
           case when kalan = 1 then 'Siyaset Kartın yarın bitiyor' else 'Siyaset Kartına 3 gün kaldı' end,
           format('Yenilersen süre üstüne eklenir; günlük %s ₺ kesilmez.', oyun.tl(gunluk)),
           jsonb_build_object('ekran', 'magaza')) then n_kart := n_kart + 1; end if;
    exception when others then null;
    end;
  end loop;
  ikram := coalesce((select (deger #>> '{}')::numeric from oyun.uygulama_ayar where anahtar = 'baslangic_ikram'), 0);
  ikram_saat := coalesce((select (deger #>> '{}')::int from oyun.uygulama_ayar where anahtar = 'baslangic_ikram_saat'), 72);
  if ikram > 0 then
    for r in select p.id, p.olusturma, k.miktar, k.gun from oyun.profiller p
               cross join lateral (select miktar, gun from oyun.paketler where tur = 'paket' and aktif order by sira limit 1) k
              where p.olusturma > t - make_interval(hours => ikram_saat - 12) and p.olusturma <= t - interval '6 hours' and not p.yasakli
                and not exists (select 1 from oyun.magaza_hesap h where h.user_id = p.id and h.baslangic_alindi)
              order by p.olusturma limit 300 loop
      begin
        if oyun.yo_bildir(r.id, 'baslangic_ikram',
             format('Hoş geldin ikramı: Başlangıç Paketi''ni %s tarihine kadar alırsan cüzdanına %s ₺ yerine %s ₺ girer, %s günlük Siyaset Kartı da yanında. Mağaza › Oyun parası.',
               to_char((r.olusturma + make_interval(hours => ikram_saat)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), oyun.tl(r.miktar), oyun.tl(r.miktar + ikram), r.gun),
             'Hoş geldin ikramı', format('Başlangıç Paketi şimdi %s ₺ fazla veriyor.', oyun.tl(ikram)),
             jsonb_build_object('ekran', 'magaza')) then n_bas := n_bas + 1; end if;
      exception when others then null;
      end;
    end loop;
  end if;
  return jsonb_build_object('kart', n_kart, 'baslangic', n_bas);
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('magaza_tesvik', 'select oyun.magaza_tesvik_tick()', 30, 7, 131, true)
on conflict (adim) do nothing;

-- Yeni ürünler: mağazalarda (App Store Connect, Play Console, RevenueCat) aynı kimlikle açılana kadar KAPALI.
insert into oyun.paketler(urun_id, ad, miktar, sira, tur, gun, hak, aciklama, etiket, fiyat, aktif, satis_bas, satis_bit) values
  ('secimonline.cash_2500000', 'Devlet Hazinesi', 2500000, 15, 'para', 0, null, 'Cüzdanına 2.500.000 ₺.', '%130 fazla', '₺1.299,99', false, null, null),
  ('secimonline.cash_5000000', 'Merkez Bankası', 5000000, 16, 'para', 0, null, 'Cüzdanına 5.000.000 ₺. Lira başına en avantajlı paket.', '%140 fazla', '₺2.499,99', false, null, null),
  ('secimonline.election_pack', 'Seçim Paketi', 250000, 6, 'kart', 14, null, 'Cüzdanına 250.000 ₺ ve 14 günlük Siyaset Kartı. Yalnız seçim döneminde satılır.', 'Seçime özel', '₺149,99', false,
     '2026-12-26 00:00+03', '2027-01-02 00:00+03'),
  ('secimonline.politics_card_monthly', 'Siyaset Kartı · Aylık abonelik', 30000, 7, 'kart', 31, null, 'Her ay kendiliğinden yenilenir: her yenilemede 30.000 ₺ ve bir aylık Siyaset Kartı. Dilediğin an mağaza hesabından iptal edersin.', 'Abonelik', '₺89,99', false, null, null)
on conflict (urun_id) do nothing;
update oyun.paketler set etiket = 'Tek sefer · 7 gün Kart' where urun_id = 'secimonline.starter_pack' and etiket = 'Tek sefer';

-- Canlı fonksiyonlara yama (her biri tek seferde; ikinci çalıştırmada atlanır)
do $yama$
declare d text;
begin
  -- magaza_durum: Başlangıç Paketi görünür + ikram + "nereden duydun" sorusu
  d := pg_get_functiondef('public.magaza_durum()'::regprocedure);
  if position('''baslangic''' in d) = 0 then
    if position($a$'tur', k.tur, $a$ in d) = 0 or position($a$from oyun.paketler k where k.aktif$a$ in d) = 0 or position($a$'para', (select para from oyun.cuzdan where user_id = p.id)$a$ in d) = 0 then
      raise exception 'magaza_durum: beklenen satırlar yok';
    end if;
    d := replace(d, $a$'tur', k.tur, $a$, $a$'tur', case when k.tur = 'paket' then 'para' else k.tur end, 'baslangic', k.tur = 'paket',
        'ikram', case when k.tur = 'paket' then oyun.baslangic_ikram(p.id, t) else 0 end,
        'ikram_bitis', case when k.tur = 'paket' and oyun.baslangic_ikram(p.id, t) > 0 then p.olusturma + make_interval(hours => coalesce((select (a.deger #>> '{}')::int from oyun.uygulama_ayar a where a.anahtar = 'baslangic_ikram_saat'), 72)) end,
        $a$);
    d := replace(d, $a$from oyun.paketler k where k.aktif$a$, $a$from oyun.paketler k where k.aktif and (k.tur <> 'paket' or not coalesce(h.baslangic_alindi, false))$a$);
    d := replace(d, $a$'para', (select para from oyun.cuzdan where user_id = p.id)$a$,
                    $a$'para', (select para from oyun.cuzdan where user_id = p.id),
    'kaynak_sor', not exists (select 1 from oyun.kayit_kaynak kk where kk.user_id = p.id)$a$);
    execute d;
  end if;

  -- odeme_isle: abonelik yenilemesi + ilk 72 saat ikramı
  d := pg_get_functiondef('public.odeme_isle(jsonb)'::regprocedure);
  if position('baslangic_ikram' in d) = 0 then
    if position($a$if tur in ('NON_RENEWING_PURCHASE', 'INITIAL_PURCHASE') then$a$ in d) = 0 or position($a$    if islem is null then return jsonb_build_object('durum', 'islem_yok'); end if;$a$ in d) = 0 then
      raise exception 'odeme_isle: beklenen satırlar yok';
    end if;
    d := replace(d, $a$if tur in ('NON_RENEWING_PURCHASE', 'INITIAL_PURCHASE') then$a$, $a$if tur in ('NON_RENEWING_PURCHASE', 'INITIAL_PURCHASE', 'RENEWAL') then$a$);
    d := replace(d, $a$    if islem is null then return jsonb_build_object('durum', 'islem_yok'); end if;$a$,
                    $a$    if islem is null then return jsonb_build_object('durum', 'islem_yok'); end if;
    if pk.tur = 'paket' then pk.miktar := pk.miktar + oyun.baslangic_ikram(u, t); end if; -- hoş geldin ikramı (iade de aynı tutarı düşer)$a$);
    execute d;
  end if;

  -- Destek kutusu: çok alışveriş yapan oyuncunun talebi öncelikli
  d := pg_get_functiondef('oyun.destek_talep_json(oyun.destek_talep,boolean)'::regprocedure);
  if position('oncelikli' in d) = 0 then
    if position($a$'bana_atandi', x.atanan is not null and x.atanan = auth.uid())$a$ in d) = 0 then raise exception 'destek_talep_json: beklenen satır yok'; end if;
    d := replace(d, $a$'bana_atandi', x.atanan is not null and x.atanan = auth.uid())$a$,
                    $a$'bana_atandi', x.atanan is not null and x.atanan = auth.uid(),
                 'oncelikli', (select count(*) from oyun.satin_almalar sa where sa.user_id = x.user_id and not coalesce(sa.iade, false)) >= 5)$a$);
    execute d;
  end if;
  d := pg_get_functiondef('public.mod_kutu(text)'::regprocedure);
  if position('oncelikli' in d) = 0 then
    if position($a$order by q.ben desc, q.yeni desc, q.s)$a$ in d) = 0 then raise exception 'mod_kutu: beklenen satır yok'; end if;
    d := replace(d, $a$order by q.ben desc, q.yeni desc, q.s)$a$, $a$order by q.ben desc, q.yeni desc, coalesce((q.j ->> 'oncelikli')::boolean, false) desc, q.s)$a$);
    execute d;
  end if;
end $yama$;

revoke all on function public.kayit_kaynak_bildir(text), public.hesap_silme_nedeni(text, text), public.parti_destek_ligi() from public, anon;
grant execute on function public.kayit_kaynak_bildir(text), public.hesap_silme_nedeni(text, text), public.parti_destek_ligi() to authenticated;
revoke all on function oyun.magaza_tesvik_tick(), oyun.baslangic_ikram(uuid, timestamptz) from public, anon, authenticated;
