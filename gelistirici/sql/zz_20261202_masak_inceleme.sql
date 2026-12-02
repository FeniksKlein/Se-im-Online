-- 02.12.2026 — MASAK OYUNCU İNCELEMESİ ("İncelemeye al")
-- İstek (Ercan): MASAK bir oyuncuyu incelemeye alınca oyuncunun işlemleri ve dosyaları yan yana gelsin; oyuncu ayrıca
-- "bu işlemi yaptı, bu devri yaptı" diye yakından izlensin; gerektiğinde oyuncuya mesaj gidebilsin; inceleme sırasında
-- para çıkışı durdurulabilsin ve paraya el konulabilsin; MASAK ekranında "İncelemede" sekmesi olsun.
-- Yetki: 'ekonomi' (Finans Masası + kurucu) — diğer MASAK araçlarıyla aynı. Oyuncuya inceleme kendiliğinden bildirilmez.
-- El koyma / ihtar mevcut admin_masak_karar üzerinden yürür (hız freni, çıkar çatışması, hazine, herkese açık liste aynen).
-- Para çıkışını durdurma mevcut mod_kisit_uygula('mali') üzerinden (masa sınırları aynen).
-- Oyuncu verisi değiştirilmez; yalnız yeni tablo ve yeni fonksiyonlar. zz_20261128_masak_duzen.sql'den SONRA gelir.

create table if not exists oyun.masak_inceleme (
  id bigserial primary key,
  user_id uuid not null,
  acan uuid,
  neden text not null,
  acilis timestamptz not null default now(),
  durum text not null default 'acik',
  kapatan uuid,
  kapanis timestamptz,
  sonuc text,
  son_bakis timestamptz
);
alter table oyun.masak_inceleme drop constraint if exists masak_inceleme_durum_check;
alter table oyun.masak_inceleme add constraint masak_inceleme_durum_check check (durum = any (array['acik','kapali']));
create unique index if not exists masak_inceleme_acik_tek on oyun.masak_inceleme(user_id) where durum = 'acik';
create index if not exists masak_inceleme_durum_idx on oyun.masak_inceleme(durum, acilis desc);
alter table oyun.masak_inceleme enable row level security;

create table if not exists oyun.masak_inceleme_kayit (
  id bigserial primary key,
  inceleme_id bigint not null references oyun.masak_inceleme(id),
  yapan uuid,
  tur text not null,
  metin text,
  tutar numeric,
  masak_id bigint,
  zaman timestamptz not null default now()
);
alter table oyun.masak_inceleme_kayit drop constraint if exists masak_inceleme_kayit_tur_check;
alter table oyun.masak_inceleme_kayit add constraint masak_inceleme_kayit_tur_check
  check (tur = any (array['ac','not','mesaj','dondur','ihtar','el_koy','oneri','kapat','yeniden_ac']));
create index if not exists masak_inceleme_kayit_idx on oyun.masak_inceleme_kayit(inceleme_id, zaman desc);
alter table oyun.masak_inceleme_kayit enable row level security;
revoke all on oyun.masak_inceleme, oyun.masak_inceleme_kayit from anon, authenticated;

-- Hareket dizinleri (oyuncu akışı tarih sırasıyla okunur)
create index if not exists hesap_hareket_user_zaman_idx on oyun.hesap_hareket(user_id, zaman desc);
create index if not exists banka_hareket_user_zaman_idx on oyun.banka_hareket(user_id, zaman desc);
create index if not exists ticaret_devir_satici_idx on oyun.ticaret_devir_kayit(satici, zaman desc);
create index if not exists ticaret_devir_alici_idx on oyun.ticaret_devir_kayit(alici, zaman desc);

-- Görevlinin imzası (oyuncuya giden mesajlarda kullanıcı adı yerine görev kodu)
create or replace function oyun.masak_imza(p oyun.profiller) returns text language sql stable security definer set search_path to 'oyun','public','pg_temp' as $$
  select case when coalesce(p.yonetici, false) then 'MASAK · Oyun Yönetimi'
              else 'MASAK · ' || coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), 'Oyun Yönetimi') end $$;
revoke all on function oyun.masak_imza(oyun.profiller) from public, anon, authenticated;

-- Açık incelemeyi kilitleyerek getirir, yetki ve çıkar kontrolü yapar
create or replace function oyun.masak_inceleme_al(p oyun.profiller, p_id bigint, p_acik boolean default true)
returns oyun.masak_inceleme language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $$
declare i oyun.masak_inceleme;
begin
  select * into i from oyun.masak_inceleme where id = p_id for update;
  if i.id is null then raise exception 'İnceleme bulunamadı.'; end if;
  if p_acik and i.durum <> 'acik' then raise exception 'Bu inceleme kapatılmış.'; end if;
  if not coalesce(p.yonetici, false) and i.user_id = p.id then raise exception 'Çıkar çatışması: bu inceleme seninle ilgili.'; end if;
  return i;
end $$;
revoke all on function oyun.masak_inceleme_al(oyun.profiller, bigint, boolean) from public, anon, authenticated;

-- ---------------------------------------------------------------- İncelemeye al
create or replace function public.masak_incele_ac(p_kad text, p_neden text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi();
        g text := btrim(coalesce(p_neden, '')); v_id bigint; eski oyun.masak_inceleme;
begin
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if not coalesce(p.yonetici, false) then
    if h.id = p.id then raise exception 'Kendini incelemeye alamazsın.'; end if;
    perform oyun.mod_koruma(p, h.id);
    if (select count(*) from oyun.masak_inceleme where acan = p.id and acilis > t - interval '24 hours') >= 20 then
      raise exception 'Bir günde en çok 20 oyuncuyu incelemeye alabilirsin.';
    end if;
  end if;
  if char_length(g) < 10 or char_length(g) > 400 then raise exception 'İnceleme nedenini 10-400 karakterle yaz.'; end if;
  select * into eski from oyun.masak_inceleme where user_id = h.id and durum = 'acik';
  if eski.id is not null then
    return jsonb_build_object('tamam', true, 'id', eski.id, 'zaten', true);
  end if;
  insert into oyun.masak_inceleme(user_id, acan, neden, acilis) values (h.id, p.id, g, t) returning id into v_id;
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, zaman) values (v_id, p.id, 'ac', g, t);
  perform oyun.mod_log(p, 'masak_inceleme_ac', h.kad, format('#%s %s', v_id, left(g, 200)));
  return jsonb_build_object('tamam', true, 'id', v_id);
end $function$;

-- ---------------------------------------------------------------- İncelemedeki oyuncular
create or replace function public.masak_incele_liste(p_durum text default 'acik')
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); t timestamptz := oyun.simdi();
        d text := case when p_durum = 'kapali' then 'kapali' else 'acik' end;
begin
  return jsonb_build_object(
    'yonetici', coalesce(p.yonetici, false),
    'acik_sayi', (select count(*) from oyun.masak_inceleme where durum = 'acik' and (p.yonetici or user_id is distinct from p.id)),
    'kapali_sayi', (select count(*) from oyun.masak_inceleme where durum = 'kapali' and (p.yonetici or user_id is distinct from p.id)),
    'mali_sinir', (select row_to_json(s) from oyun.mod_sinir(p.id, 'mali') s),
    'kayitlar', coalesce((select jsonb_agg(jsonb_build_object(
        'id', i.id, 'kad', pr.kad, 'ad_soyad', pr.ad_soyad, 'neden', i.neden, 'acilis', i.acilis,
        'acan', case when i.acan = p.id then 'Sen' when coalesce((select yonetici from oyun.profiller where id = i.acan), false) then 'Kurucu' else coalesce(oyun.mod_kod(i.acan), oyun.kad(i.acan)) end,
        'durum', i.durum, 'kapanis', i.kapanis, 'sonuc', i.sonuc,
        'para', coalesce((select para from oyun.cuzdan where user_id = i.user_id), 0),
        'banka', coalesce((select vadesiz from oyun.banka_musteri where user_id = i.user_id), 0),
        'dondurulmus', oyun.mod_kisit_aktif(i.user_id, 'mali'), 'kapali', coalesce(pr.yasakli, false),
        'acik_dosya', (select count(*) from oyun.masak where user_id = i.user_id and durum = 'yeni'),
        'risk', oyun.masak_risk(i.user_id),
        'son_gorulme', pr.son_gorulme,
        'h24', (select jsonb_build_object('adet', count(*), 'giris', coalesce(sum(tutar) filter (where tutar > 0), 0), 'cikis', coalesce(-sum(tutar) filter (where tutar < 0), 0), 'son', max(zaman))
                  from oyun.hesap_hareket where user_id = i.user_id and zaman > t - interval '24 hours'),
        'yeni_hareket', (select count(*) from oyun.hesap_hareket where user_id = i.user_id and zaman > coalesce(i.son_bakis, i.acilis)),
        'kayit_sayi', (select count(*) from oyun.masak_inceleme_kayit where inceleme_id = i.id))
      order by case when d = 'acik' then i.acilis end desc, i.kapanis desc)
      from (select * from oyun.masak_inceleme
             where durum = d and (p.yonetici or user_id is distinct from p.id)
             order by case when d = 'acik' then acilis end desc, kapanis desc limit 60) i
      join oyun.profiller pr on pr.id = i.user_id), '[]'::jsonb));
end $function$;

-- ---------------------------------------------------------------- Oyuncunun yaptıkları (tek akış: cüzdan, banka, özel banka, devirler)
create or replace function public.masak_incele_akis(p_id bigint, p_gun integer default 7, p_offset integer default 0, p_tur text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; t timestamptz := oyun.simdi();
        g int := greatest(1, least(30, coalesce(p_gun, 7))); t0 timestamptz; off int := greatest(coalesce(p_offset, 0), 0); lim int := 50;
        f text := nullif(btrim(coalesce(p_tur, '')), ''); v jsonb; n int;
begin
  i := oyun.masak_inceleme_al(p, p_id, false);
  t0 := t - make_interval(days => g);
  with akis as (
    select 'cuzdan'::text kaynak, h.tur, h.tutar, h.aciklama, h.zaman, null::text karsi from oyun.hesap_hareket h where h.user_id = i.user_id and h.zaman > t0
    union all
    select 'banka', b.hesap, b.tutar, b.aciklama, b.zaman, null from oyun.banka_hareket b where b.user_id = i.user_id and b.zaman > t0
    union all
    select 'ozel_banka', 'ozel_banka', x.tutar, coalesce(x.aciklama, '') || coalesce(' · ' || (select ad from oyun.sirketler where id = x.banka_id), ''), x.zaman, null
      from oyun.ib_hareket x where x.user_id = i.user_id and x.zaman > t0
    union all
    select 'devir', d.tur, case when d.satici = i.user_id then d.bedel else -d.bedel end,
           case when d.satici = i.user_id then 'Devretti (sattı): ' else 'Devraldı (aldı): ' end || coalesce(d.aciklama, d.tur), d.zaman,
           oyun.kad(case when d.satici = i.user_id then d.alici else d.satici end)
      from oyun.ticaret_devir_kayit d where (d.satici = i.user_id or d.alici = i.user_id) and d.zaman > t0)
  select count(*) filter (where f is null or kaynak = f),
         coalesce(jsonb_agg(jsonb_build_object('kaynak', kaynak, 'tur', tur, 'tutar', tutar, 'aciklama', aciklama, 'zaman', zaman, 'karsi', karsi) order by zaman desc)
                  filter (where rn > off and rn <= off + lim), '[]'::jsonb)
    into n, v
    from (select a.*, row_number() over (order by a.zaman desc) rn from akis a where f is null or a.kaynak = f) z;
  if i.durum = 'acik' and off = 0 then update oyun.masak_inceleme set son_bakis = t where id = i.id; end if;
  return jsonb_build_object('gun', g, 'offset', off, 'limit', lim, 'toplam', n, 'tur', f, 'kayitlar', v);
end $function$;

-- ---------------------------------------------------------------- İnceleme dosyası (özet + dosyalar + görevli kayıtları)
create or replace function public.masak_incele_detay(p_id bigint)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; h oyun.profiller; t timestamptz := oyun.simdi();
begin
  i := oyun.masak_inceleme_al(p, p_id, false);
  select * into h from oyun.profiller where id = i.user_id;
  return jsonb_build_object(
    'id', i.id, 'durum', i.durum, 'neden', i.neden, 'acilis', i.acilis, 'kapanis', i.kapanis, 'sonuc', i.sonuc,
    'acan', case when i.acan = p.id then 'Sen' when coalesce((select yonetici from oyun.profiller where id = i.acan), false) then 'Kurucu' else coalesce(oyun.mod_kod(i.acan), oyun.kad(i.acan)) end,
    'kapatan', case when i.kapatan is null then null when i.kapatan = p.id then 'Sen' when coalesce((select yonetici from oyun.profiller where id = i.kapatan), false) then 'Kurucu' else coalesce(oyun.mod_kod(i.kapatan), oyun.kad(i.kapatan)) end,
    'yonetici', coalesce(p.yonetici, false),
    'mali_sinir', (select row_to_json(s) from oyun.mod_sinir(p.id, 'mali') s),
    'oyuncu', jsonb_build_object('kad', h.kad, 'ad_soyad', h.ad_soyad, 'olusturma', h.olusturma, 'son_gorulme', h.son_gorulme, 'kapali', coalesce(h.yasakli, false),
       'parti', (select kisa from oyun.partiler where id = h.parti_id),
       'cuzdan', coalesce((select para from oyun.cuzdan where user_id = h.id), 0),
       'banka_vadesiz', coalesce((select vadesiz from oyun.banka_musteri where user_id = h.id), 0),
       'banka_toplam', coalesce(oyun.mevduat_toplam(h.id), 0),
       'ozel_banka', coalesce((select sum(bakiye) from oyun.ib_vadesiz where user_id = h.id), 0),
       'kredi_borc', coalesce((select sum(kalan) from oyun.krediler where user_id = h.id and durum in ('aktif','takip')), 0)
                   + coalesce((select sum(kalan) from oyun.oyb_kredi where borclu = h.id and durum in ('aktif','takip')), 0),
       'dondurulmus', oyun.mod_kisit_aktif(h.id, 'mali'),
       'dondurma_bitis', (select max(bitis) from oyun.mod_kisit where hedef = h.id and kod = 'mali' and kalkis is null and (bitis is null or bitis > t)),
       'risk', oyun.masak_risk(h.id),
       'bagli', coalesce((select jsonb_agg(pr.kad) from oyun.bagli_hesaplar(h.id) b join oyun.profiller pr on pr.id = b), '[]'::jsonb),
       'sirketler', coalesce((select jsonb_agg(jsonb_build_object('ad', s.ad, 'sektor', s.sektor, 'kasa', s.kasa, 'rol', case when s.kurucu = h.id then 'kurucu' else 'yönetici' end) order by s.kasa desc nulls last)
          from (select * from oyun.sirketler where coalesce(aktif, true) and h.id in (kurucu, yonetici) order by kasa desc nulls last limit 12) s), '[]'::jsonb)),
    'ozet7', (select jsonb_build_object('giris', coalesce(sum(tutar) filter (where tutar > 0), 0), 'cikis', coalesce(-sum(tutar) filter (where tutar < 0), 0), 'adet', count(*))
       from oyun.hesap_hareket where user_id = h.id and zaman > t - interval '7 days'),
    'karsi_taraflar', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(z.k), 'gonderdi', z.gonderdi, 'aldi', z.aldi, 'adet', z.n,
                                  'bagli', exists (select 1 from oyun.bagli_hesaplar(h.id) b where b = z.k)) order by z.gonderdi + z.aldi desc)
       from (select x.k, sum(x.gonderdi) gonderdi, sum(x.aldi) aldi, count(*) n from (
               select bt.alici k, bt.tutar gonderdi, 0::numeric aldi from oyun.banka_transfer bt where bt.gonderen = h.id and bt.zaman > t - interval '7 days'
               union all select bt.gonderen, 0, bt.tutar from oyun.banka_transfer bt where bt.alici = h.id and bt.zaman > t - interval '7 days'
               union all select sb.alici_id::uuid, sb.tutar, 0 from oyun.serbest_bagis_kayit sb
                          where sb.gonderen = h.id and sb.alici_tur = 'oyuncu' and sb.zaman > t - interval '7 days' and sb.alici_id ~ '^[0-9a-f]{8}-[0-9a-f-]{27}$'
               union all select sb.gonderen, 0, sb.tutar from oyun.serbest_bagis_kayit sb
                          where sb.alici_tur = 'oyuncu' and sb.alici_id = h.id::text and sb.zaman > t - interval '7 days'
               union all select case when d.satici = h.id then d.alici else d.satici end, case when d.satici = h.id then 0 else d.bedel end, case when d.satici = h.id then d.bedel else 0 end
                          from oyun.ticaret_devir_kayit d where (d.satici = h.id or d.alici = h.id) and d.zaman > t - interval '7 days') x
              where x.k is not null
              group by x.k order by sum(x.gonderdi) + sum(x.aldi) desc limit 12) z), '[]'::jsonb),
    'dosyalar', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'tur_ad', oyun.masak_tur_ad(x.tur), 'tutar', x.tutar, 'aciklama', x.aciklama, 'durum', x.durum,
                         'zaman', x.zaman, 'el_koyulan', x.el_koyulan, 'karar_not', x.karar_not, 'taraf', case when x.user_id = h.id then 'kayit' else 'karsi' end,
                         'karsi', oyun.kad(case when x.user_id = h.id then x.karsi_id else x.user_id end)) order by (x.durum = 'yeni') desc, x.zaman desc)
       from (select * from oyun.masak where user_id = h.id or karsi_id = h.id order by zaman desc limit 30) x), '[]'::jsonb),
    'kayitlar', coalesce((select jsonb_agg(jsonb_build_object('tur', k.tur, 'metin', k.metin, 'tutar', k.tutar, 'masak_id', k.masak_id, 'zaman', k.zaman,
                         'yapan', case when k.yapan = p.id then 'Sen' when coalesce((select yonetici from oyun.profiller where id = k.yapan), false) then 'Kurucu' else coalesce(oyun.mod_kod(k.yapan), oyun.kad(k.yapan)) end)
                         order by k.zaman desc)
       from (select * from oyun.masak_inceleme_kayit where inceleme_id = i.id order by zaman desc limit 80) k), '[]'::jsonb));
end $function$;

-- ---------------------------------------------------------------- Görevli notu (oyuncu görmez)
create or replace function public.masak_incele_not(p_id bigint, p_metin text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_metin, ''));
begin
  i := oyun.masak_inceleme_al(p, p_id, true);
  if char_length(g) < 3 or char_length(g) > 600 then raise exception 'Not 3-600 karakter olmalı.'; end if;
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, zaman) values (i.id, p.id, 'not', g, oyun.simdi());
  return jsonb_build_object('tamam', true);
end $function$;

-- ---------------------------------------------------------------- Oyuncuya MASAK mesajı (gerektiğinde)
create or replace function public.masak_incele_mesaj(p_id bigint, p_metin text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_metin, '')); t timestamptz := oyun.simdi();
begin
  i := oyun.masak_inceleme_al(p, p_id, true);
  if char_length(g) < 10 or char_length(g) > 500 then raise exception 'Mesaj 10-500 karakter olmalı.'; end if;
  if g ~* '(https?://|www\.)' then raise exception 'Mesajda bağlantı olamaz.'; end if;
  if (select count(*) from oyun.masak_inceleme_kayit where inceleme_id = i.id and tur = 'mesaj' and zaman > t - interval '1 hour') >= 6 then
    raise exception 'Bu oyuncuya bir saatte en çok 6 MASAK mesajı gidebilir.';
  end if;
  perform oyun.bildir(i.user_id, format('%s: %s', oyun.masak_imza(p), g), t);
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, zaman) values (i.id, p.id, 'mesaj', g, t);
  perform oyun.mod_log(p, 'masak_inceleme_mesaj', oyun.kad(i.user_id), format('#%s %s', i.id, left(g, 200)));
  return jsonb_build_object('tamam', true);
end $function$;

-- ---------------------------------------------------------------- İnceleme sırasında para çıkışını durdur (masa sınırları aynen)
create or replace function public.masak_incele_dondur(p_id bigint, p_saat numeric, p_gerekce text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_gerekce, '')); r jsonb;
begin
  i := oyun.masak_inceleme_al(p, p_id, true);
  if char_length(g) < 10 then raise exception 'Gerekçeyi en az 10 karakterle yaz.'; end if;
  r := public.mod_kisit_uygula(oyun.kad(i.user_id), 'mali', p_saat, 'MASAK incelemesi #' || i.id || ': ' || g, null);
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, tutar, zaman) values (i.id, p.id, 'dondur', g, p_saat, oyun.simdi());
  return coalesce(r, '{}'::jsonb) || jsonb_build_object('tamam', true);
end $function$;

-- ---------------------------------------------------------------- İnceleme sırasında ihtar / el koyma (mevcut karar yolu)
create or replace function public.masak_incele_karar(p_id bigint, p_karar text, p_tutar numeric default null, p_not text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_not, '')); t timestamptz := oyun.simdi();
        v_mid bigint; r jsonb; m oyun.masak; imza text;
begin
  i := oyun.masak_inceleme_al(p, p_id, true);
  if p_karar not in ('ihtar','el_koy') then raise exception 'Karar ihtar ya da el_koy olmalı.'; end if;
  if char_length(g) < 10 or char_length(g) > 400 then raise exception 'Gerekçeyi 10-400 karakterle yaz.'; end if;
  if p_karar = 'el_koy' and (p_tutar is null or p_tutar <= 0 or p_tutar > 1e12) then raise exception 'El konulacak tutarı yaz.'; end if;
  imza := case when coalesce(p.yonetici, false) then 'Kurucu' else coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), 'Görevli') end;
  insert into oyun.masak(tur, user_id, tutar, aciklama, zaman, acan)
    values ('elle', i.user_id, case when p_karar = 'el_koy' then round(p_tutar) end,
            format('MASAK incelemesi #%s sırasında %s: %s', i.id, imza, g), t, p.id)
    returning id into v_mid;
  r := public.admin_masak_karar(v_mid, p_karar, p_tutar, g);
  select * into m from oyun.masak where id = v_mid;
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, tutar, masak_id, zaman)
    values (i.id, p.id, case when m.durum = 'yeni' then 'oneri' else p_karar end, g, coalesce(m.el_koyulan, case when m.durum = 'yeni' then round(p_tutar) end), v_mid, t);
  return jsonb_build_object('tamam', true, 'masak_id', v_mid, 'durum', m.durum, 'el_koyulan', m.el_koyulan, 'cift_onay', r -> 'cift_onay');
end $function$;

-- ---------------------------------------------------------------- İncelemeyi kapat / yeniden aç
create or replace function public.masak_incele_kapat(p_id bigint, p_sonuc text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_sonuc, '')); t timestamptz := oyun.simdi();
begin
  i := oyun.masak_inceleme_al(p, p_id, true);
  if char_length(g) < 10 or char_length(g) > 400 then raise exception 'Sonucu 10-400 karakterle yaz.'; end if;
  update oyun.masak_inceleme set durum = 'kapali', kapatan = p.id, kapanis = t, sonuc = g where id = i.id;
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, zaman) values (i.id, p.id, 'kapat', g, t);
  perform oyun.mod_log(p, 'masak_inceleme_kapat', oyun.kad(i.user_id), format('#%s %s', i.id, left(g, 200)));
  return jsonb_build_object('tamam', true);
end $function$;

create or replace function public.masak_incele_yeniden_ac(p_id bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); i oyun.masak_inceleme; g text := btrim(coalesce(p_neden, '')); t timestamptz := oyun.simdi();
begin
  i := oyun.masak_inceleme_al(p, p_id, false);
  if i.durum = 'acik' then return jsonb_build_object('tamam', true, 'id', i.id); end if;
  if char_length(g) < 10 or char_length(g) > 400 then raise exception 'Yeniden açma nedenini 10-400 karakterle yaz.'; end if;
  if exists (select 1 from oyun.masak_inceleme where user_id = i.user_id and durum = 'acik') then
    raise exception 'Bu oyuncu için zaten açık bir inceleme var.';
  end if;
  if not coalesce(p.yonetici, false) then perform oyun.mod_koruma(p, i.user_id); end if;
  update oyun.masak_inceleme set durum = 'acik', kapatan = null, kapanis = null, sonuc = null where id = i.id;
  insert into oyun.masak_inceleme_kayit(inceleme_id, yapan, tur, metin, zaman) values (i.id, p.id, 'yeniden_ac', g, t);
  perform oyun.mod_log(p, 'masak_inceleme_ac', oyun.kad(i.user_id), format('#%s yeniden: %s', i.id, left(g, 200)));
  return jsonb_build_object('tamam', true, 'id', i.id);
end $function$;

-- Oyuncu adına göre açık inceleme (kart ve mali dosyada düğme durumu için)
create or replace function public.masak_incele_durum(p_kad text)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); h oyun.profiller := oyun.profil_bul(p_kad);
begin
  if h.id is null or (not coalesce(p.yonetici, false) and h.id = p.id) then return jsonb_build_object('id', null); end if;
  return jsonb_build_object('id', (select id from oyun.masak_inceleme where user_id = h.id and durum = 'acik'));
end $function$;

-- ---------------------------------------------------------------- İzinler (159_rpc_yuzey.sql listesinde de var)
do $$
declare f text;
begin
  foreach f in array array['public.masak_incele_ac(text,text)', 'public.masak_incele_liste(text)', 'public.masak_incele_akis(bigint,integer,integer,text)',
                           'public.masak_incele_detay(bigint)', 'public.masak_incele_not(bigint,text)', 'public.masak_incele_mesaj(bigint,text)',
                           'public.masak_incele_dondur(bigint,numeric,text)', 'public.masak_incele_karar(bigint,text,numeric,text)',
                           'public.masak_incele_kapat(bigint,text)', 'public.masak_incele_yeniden_ac(bigint,text)', 'public.masak_incele_durum(text)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
