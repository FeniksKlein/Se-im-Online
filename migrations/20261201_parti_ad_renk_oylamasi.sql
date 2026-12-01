-- 01.12.2026 — Parti adı, kısa adı ve rengi üyelerin oylamasıyla değişir
-- Ercan: "Oyuna da üyelerin oylaması ile parti ismi ve rengi değiştirme seçeneği gelsin, logoda olduğu gibi."
--
-- Kurallar (yayın ölçeği: yüzlerce üyeli partiler):
--   • Öneriyi yalnız görevdeki genel başkan açar: yeni ad, kısa ad, renk (en az biri değişmeli) + isteğe bağlı gerekçe.
--   • Oylama 48 saat sürer. Oy hakkı: öneri açıldığında partide olan, engelli olmayan üyeler (sonradan katılan oy veremez).
--   • Geçerlilik: oy hakkı olanların en az %15'i (en az 3 üye) oy kullanmalı; Evet > Hayır ise değişiklik yürürlüğe girer.
--   • Erken karar: oy hakkı olanların yarısından fazlası Evet derse hemen kabul; yarısı ya da fazlası Hayır derse hemen ret.
--   • Bekleme: kabul edilen değişiklikten sonra 30 gün, reddedilen/geçersiz kalan öneriden sonra 7 gün yeni öneri açılamaz.
--   • Renk: geçerli #RRGGBB, okunabilir (çok koyu/çok açık değil) ve başka bir partinin rengine fazla yakın değil.
--   • Ad/kısa ad: mevcut kurallar (5–40 harf, 2–6 büyük harf, gerçek partiyi çağrıştıran adlar yasak, başka partide kullanılmıyor).
--   • Eski uygulamalarla uyum: oylama, var olan "Parti tüzüğü ve üye oylamaları" ekranında da görünür ve oy verilebilir
--     (aracı kayıt parti_tuzuk_teklifleri; tüzük metni değişmez). Eski "Parti adını değiştir" düğmesi (parti_ad_degistir)
--     artık doğrudan değiştirmez, oylamayı açar. Yönetimin verdiği tek kullanımlık özel ad hakkı yine doğrudan çalışır.

create table if not exists oyun.parti_kimlik_degisim (
  id bigserial primary key,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  teklif_id bigint unique references oyun.parti_tuzuk_teklifleri(id) on delete set null,
  teklif_eden uuid references oyun.profiller(id) on delete set null,
  eski_ad text not null, eski_kisa text not null, eski_renk text not null,
  yeni_ad text not null, yeni_kisa text not null, yeni_renk text not null,
  gerekce text,
  bas timestamptz not null, bit timestamptz not null,
  durum text not null default 'oylama',
  uye_sayisi int not null default 0, yeter int not null default 3,
  evet int not null default 0, hayir int not null default 0, katilim int not null default 0,
  sonuc_at timestamptz, sonuc_not text
);
do $$ begin
  alter table oyun.parti_kimlik_degisim add constraint parti_kimlik_degisim_durum_chk
    check (durum in ('oylama','kabul','ret','yetersiz','iptal'));
exception when duplicate_object then null; end $$;
create index if not exists parti_kimlik_degisim_parti_idx on oyun.parti_kimlik_degisim(parti_id, id desc);
create index if not exists parti_kimlik_degisim_acik_idx on oyun.parti_kimlik_degisim(bit) where durum = 'oylama';
alter table oyun.parti_kimlik_degisim enable row level security;

create table if not exists oyun.parti_renk_gecmis (
  id bigserial primary key,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  eski_renk text, yeni_renk text not null,
  degistiren uuid references oyun.profiller(id) on delete set null,
  kaynak text not null default 'oylama',
  zaman timestamptz not null
);
create index if not exists parti_renk_gecmis_parti_idx on oyun.parti_renk_gecmis(parti_id, zaman desc);
alter table oyun.parti_renk_gecmis enable row level security;

-- ---------------------------------------------------------------------
-- Renk denetimi
-- ---------------------------------------------------------------------
create or replace function oyun.renk_rgb(p text)
returns int[] language sql immutable set search_path to '' as $$
  select case when p ~* '^#[0-9a-f]{6}$' then array[
    ('x' || substr(p, 2, 2))::bit(8)::int, ('x' || substr(p, 4, 2))::bit(8)::int, ('x' || substr(p, 6, 2))::bit(8)::int] end
$$;

create or replace function oyun.renk_parlaklik(p text)
returns numeric language sql immutable set search_path to '' as $$
  -- WCAG göreli parlaklık (0 siyah – 1 beyaz)
  select 0.2126 * l[1] + 0.7152 * l[2] + 0.0722 * l[3]
  from (select array(select case when c / 255.0 <= 0.03928 then c / 255.0 / 12.92 else power((c / 255.0 + 0.055) / 1.055, 2.4) end
                     from unnest(oyun.renk_rgb(p)) with ordinality u(c, i) order by i) l) x
$$;

create or replace function oyun.renk_uzaklik(a text, b text)
returns numeric language sql immutable set search_path to '' as $$
  select sqrt(power(x[1] - y[1], 2) + power(x[2] - y[2], 2) + power(x[3] - y[3], 2))
  from (select oyun.renk_rgb(a) x, oyun.renk_rgb(b) y) z
$$;

-- Hata metni döndürür; uygunsa null.
create or replace function oyun.parti_renk_hata(p_renk text, p_parti bigint)
returns text language plpgsql stable set search_path to '' as $$
declare v numeric; r record;
begin
  if p_renk is null or p_renk !~* '^#[0-9a-f]{6}$' then return 'Renk #RRGGBB biçiminde olmalı.'; end if;
  v := oyun.renk_parlaklik(lower(p_renk));
  if v < 0.03 then return 'Bu renk çok koyu; parti adı ve amblemi okunmaz. Daha açık bir ton seç.'; end if;
  if v > 0.55 then return 'Bu renk çok açık; beyaz yazı okunmaz. Daha koyu bir ton seç.'; end if;
  select pa.ad, pa.kisa, oyun.renk_uzaklik(lower(p_renk), lower(pa.renk)) u into r
    from oyun.partiler pa
   where not pa.kapali and pa.id is distinct from p_parti and pa.renk ~* '^#[0-9a-f]{6}$'
   order by oyun.renk_uzaklik(lower(p_renk), lower(pa.renk)) limit 1;
  if r.u is not null and r.u < 60 then
    return format('Bu renk %s (%s) partisinin rengine çok yakın; haritada ve seçim ekranında karışır. Başka bir ton seç.', r.ad, r.kisa);
  end if;
  return null;
end $$;

-- ---------------------------------------------------------------------
-- Ad / kısa ad denetimi (parti_ad_degistir ile aynı kurallar)
-- ---------------------------------------------------------------------
create or replace function oyun.parti_ad_hata(p_ad text, p_kisa text, p_parti bigint)
returns text language plpgsql stable set search_path to '' as $$
begin
  if length(p_ad) < 5 or length(p_ad) > 40 then return 'Parti adı 5-40 karakter olmalı.'; end if;
  if p_ad !~ '^[A-Za-zçğıöşüÇĞİÖŞÜâîûÂÎÛ'' .-]+$' then return 'Parti adında yalnızca harf kullanılabilir.'; end if;
  if p_kisa !~ '^[A-ZÇĞİÖŞÜ]{2,6}$' then return 'Kısa ad 2-6 büyük harf olmalı.'; end if;
  if oyun.yasakli_ad(p_ad) or oyun.yasakli_kisa(p_kisa) then return 'Gerçek bir partiyi çağrıştıran veya uygunsuz adlar kullanılamaz.'; end if;
  if exists (select 1 from oyun.partiler where id <> p_parti and not kapali and lower(ad) = lower(p_ad)) then return 'Bu adla bir parti zaten var.'; end if;
  if exists (select 1 from oyun.partiler where id <> p_parti and not kapali and lower(kisa) = lower(p_kisa)) then return 'Bu kısa ad kullanılıyor.'; end if;
  return null;
end $$;

-- ---------------------------------------------------------------------
-- Öneri durumu (ekran)
-- ---------------------------------------------------------------------
create or replace function oyun.parti_kimlik_json(k oyun.parti_kimlik_degisim)
returns jsonb language sql stable set search_path to '' as $$
  select jsonb_build_object('id', k.id, 'teklif_id', k.teklif_id, 'durum', k.durum,
    'eski_ad', k.eski_ad, 'eski_kisa', k.eski_kisa, 'eski_renk', k.eski_renk,
    'yeni_ad', k.yeni_ad, 'yeni_kisa', k.yeni_kisa, 'yeni_renk', k.yeni_renk,
    'gerekce', k.gerekce, 'bas', k.bas, 'bit', k.bit, 'teklif_eden', oyun.kad(k.teklif_eden),
    'uye_sayisi', k.uye_sayisi, 'yeter', k.yeter, 'evet', k.evet, 'hayir', k.hayir, 'katilim', k.katilim,
    'sonuc_at', k.sonuc_at, 'sonuc_not', k.sonuc_not)
$$;

create or replace function oyun.parti_kimlik_bekleme(p_parti bigint)
returns timestamptz language sql stable set search_path to '' as $$
  select max(case when durum = 'kabul' then sonuc_at + interval '30 days'
                  when durum in ('ret','yetersiz') then sonuc_at + interval '7 days' end)
  from oyun.parti_kimlik_degisim where parti_id = p_parti and sonuc_at is not null
$$;

-- ---------------------------------------------------------------------
-- Sonuçlandırma (zamanlayıcı + her ekran açılışı)
-- ---------------------------------------------------------------------
create or replace function oyun.parti_kimlik_tick(t timestamptz default null)
returns int language plpgsql security definer set search_path to '' as $$
declare k oyun.parti_kimlik_degisim; pa oyun.partiler; e int; h int; c int; v_durum text; v_not text; n int := 0; hata text;
begin
  t := coalesce(t, oyun.simdi());
  for k in
    select * from oyun.parti_kimlik_degisim where durum = 'oylama' order by id limit 200 for update skip locked
  loop
    begin
      select * into pa from oyun.partiler where id = k.parti_id for update;
      -- Yalnız hâlâ partide olan, engellenmemiş oy hakkı sahiplerinin oyu sayılır.
      select count(*) filter (where o.oy = 'evet'), count(*) filter (where o.oy = 'hayir'), count(*)
        into e, h, c
        from oyun.parti_tuzuk_oylari o join oyun.profiller pr on pr.id = o.user_id
       where o.teklif_id = k.teklif_id and pr.parti_id = k.parti_id and pr.parti_at <= k.bas and not pr.yasakli;
      v_durum := null; v_not := null;
      if pa.id is null or pa.kapali then
        v_durum := 'iptal'; v_not := 'Parti kapandığı için oylama düştü.';
      elsif t >= k.bit then
        if c < k.yeter then v_durum := 'yetersiz';
          v_not := format('Katılım yetersiz: %s oy kullanıldı, en az %s gerekiyordu.', c, k.yeter);
        elsif e > h then v_durum := 'kabul';
        else v_durum := 'ret'; end if;
      elsif e * 2 > k.uye_sayisi then v_durum := 'kabul'; v_not := 'Üyelerin yarısından fazlası Evet dedi; erken kabul.';
      elsif h * 2 >= k.uye_sayisi and k.uye_sayisi > 0 then v_durum := 'ret'; v_not := 'Üyelerin en az yarısı Hayır dedi; erken ret.';
      end if;
      if v_durum is null then
        update oyun.parti_kimlik_degisim set evet = e, hayir = h, katilim = c where id = k.id;
        continue;
      end if;
      if v_durum = 'kabul' then
        hata := oyun.parti_ad_hata(k.yeni_ad, k.yeni_kisa, k.parti_id);
        if hata is null and k.yeni_renk <> lower(pa.renk) then hata := oyun.parti_renk_hata(k.yeni_renk, k.parti_id); end if;
        if hata is not null then v_durum := 'iptal'; v_not := 'Oylama kabul edildi ama değişiklik uygulanamadı: ' || hata; end if;
      end if;

      update oyun.parti_kimlik_degisim set durum = v_durum, evet = e, hayir = h, katilim = c, sonuc_at = t, sonuc_not = v_not
       where id = k.id;
      if k.teklif_id is not null then
        update oyun.parti_tuzuk_teklifleri set durum = case when v_durum = 'kabul' then 'kabul' else 'ret' end,
               evet = e, hayir = h, katilim = c, sonuc_at = t, bit = least(bit, t)
         where id = k.teklif_id and durum = 'oylama';
      end if;

      if v_durum = 'kabul' then
        if lower(pa.ad) <> lower(k.yeni_ad) or pa.kisa <> k.yeni_kisa then
          insert into oyun.parti_ad_gecmis(parti_id, eski_ad, eski_kisa, yeni_ad, yeni_kisa, degistiren, zaman)
          values (pa.id, pa.ad, pa.kisa, k.yeni_ad, k.yeni_kisa, k.teklif_eden, t);
        end if;
        if lower(pa.renk) <> k.yeni_renk then
          insert into oyun.parti_renk_gecmis(parti_id, eski_renk, yeni_renk, degistiren, kaynak, zaman)
          values (pa.id, pa.renk, k.yeni_renk, k.teklif_eden, 'oylama', t);
        end if;
        update oyun.partiler set ad = k.yeni_ad, kisa = k.yeni_kisa, renk = k.yeni_renk,
               son_ad_degis = case when lower(ad) <> lower(k.yeni_ad) or kisa <> k.yeni_kisa then t else son_ad_degis end
         where id = pa.id;
        insert into oyun.bildirimler(user_id, zaman, metin)
        select id, t, format('Üye oylaması sonuçlandı (%s Evet, %s Hayır): partimizin yeni adı %s (%s).', e, h, k.yeni_ad, k.yeni_kisa)
          from oyun.profiller where parti_id = pa.id;
        perform oyun.olay('parti', format('%s (%s), üyelerin oyuyla adını ve rengini değiştirdi: %s (%s).', pa.ad, pa.kisa, k.yeni_ad, k.yeni_kisa), null, pa.id, t);
        begin
          perform oyun.ajans_yayinla('parti-kimlik-' || k.id, 'siyaset',
            format('%s artık %s: üyeler yeni adı ve rengi onayladı', pa.kisa, k.yeni_kisa),
            format('%s, üye oylamasıyla adını %s (%s) olarak değiştirdi. %s Evet, %s Hayır, %s katılım.', pa.ad, k.yeni_ad, k.yeni_kisa, e, h, c),
            coalesce(k.gerekce, ''), 70, pa.id, null, t);
        exception when others then null; end;
      else
        insert into oyun.bildirimler(user_id, zaman, metin)
        select id, t, format('Parti adı/rengi oylaması sonuçlandı: %s (%s Evet, %s Hayır, %s katılım).%s',
                 case v_durum when 'ret' then 'REDDEDİLDİ' when 'yetersiz' then 'GEÇERSİZ' else 'DÜŞTÜ' end, e, h, c,
                 coalesce(' ' || v_not, ''))
          from oyun.profiller where parti_id = k.parti_id;
      end if;
      n := n + 1;
    exception when others then
      raise warning 'parti_kimlik_tick %: %', k.id, sqlerrm;
    end;
  end loop;
  return n;
end $$;

-- Tüzük zamanlayıcısı ad/renk oylamalarına dokunmaz (onları yukarıdaki fonksiyon sonuçlandırır).
create or replace function oyun.parti_tuzuk_tick(t timestamp with time zone)
returns void language plpgsql set search_path to '' as $$
declare x oyun.parti_tuzuk_teklifleri; e int; h int; k int; kabul boolean;
begin
  /* kimlik_oylama */
  perform oyun.parti_kimlik_tick(t);
  for x in
    select * from oyun.parti_tuzuk_teklifleri tt
    where tt.durum = 'oylama' and tt.bit <= t
      and not exists (select 1 from oyun.parti_kimlik_degisim kd where kd.teklif_id = tt.id)
    order by tt.id
    for update
  loop
    select count(*) filter(where oy='evet'), count(*) filter(where oy='hayir'), count(*)
      into e, h, k
    from oyun.parti_tuzuk_oylari where teklif_id = x.id;
    kabul := e > h and e > 0;
    update oyun.parti_tuzuk_teklifleri
       set durum = case when kabul then 'kabul' else 'ret' end, evet = e, hayir = h, katilim = k, sonuc_at = t
     where id = x.id;
    if kabul then
      update oyun.partiler set tuzuk = x.metin, tuzuk_at = t where id = x.parti_id;
    end if;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select id, t, format('Parti tüzük oylaması sonuçlandı: %s — %s Evet, %s Hayır.', case when kabul then 'KABUL' else 'RET' end, e, h)
    from oyun.profiller where parti_id = x.parti_id;
    perform oyun.olay('parti', format('%s tüzük oylaması sonuçlandı: %s (%s Evet / %s Hayır).',
        (select kisa from oyun.partiler where id = x.parti_id), case when kabul then 'kabul' else 'ret' end, e, h), null, x.parti_id, t);
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- RPC'ler
-- ---------------------------------------------------------------------
create or replace function public.parti_kimlik_durum(p_parti bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; k oyun.parti_kimlik_degisim; v_bek timestamptz;
begin
  perform oyun.parti_kimlik_tick(t);
  select * into pa from oyun.partiler where id = p_parti and not kapali;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  select * into k from oyun.parti_kimlik_degisim where parti_id = pa.id and durum = 'oylama' order by id desc limit 1;
  v_bek := oyun.parti_kimlik_bekleme(pa.id);
  return jsonb_build_object(
    'parti', oyun.parti_json(pa.id), 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
    'gb_mi', pa.gb = p.id, 'uyeyim', p.parti_id = pa.id,
    'aktif', case when k.id is null then null else oyun.parti_kimlik_json(k) || jsonb_build_object(
        'uygun', p.parti_id = k.parti_id and p.parti_at <= k.bas and not p.yasakli,
        'benim_oy', (select oy from oyun.parti_tuzuk_oylari o where o.teklif_id = k.teklif_id and o.user_id = p.id)) end,
    'tuzuk_oylamasi', exists (select 1 from oyun.parti_tuzuk_teklifleri x where x.parti_id = pa.id and x.durum = 'oylama'
                               and not exists (select 1 from oyun.parti_kimlik_degisim d where d.teklif_id = x.id)),
    'bekleme_bit', case when v_bek > t then v_bek end,
    'gecmis', coalesce((select jsonb_agg(oyun.parti_kimlik_json(d) order by d.id desc)
                          from (select * from oyun.parti_kimlik_degisim where parti_id = pa.id and durum <> 'oylama' order by id desc limit 10) d), '[]'::jsonb),
    'diger_renkler', coalesce((select jsonb_agg(jsonb_build_object('kisa', x.kisa, 'renk', x.renk) order by x.id)
                                 from oyun.partiler x where not x.kapali and x.id <> pa.id), '[]'::jsonb),
    'kural', jsonb_build_object('sure_saat', 48, 'yeter_yuzde', 15, 'yeter_en_az', 3, 'kabul_bekleme_gun', 30, 'ret_bekleme_gun', 7, 'renk_uzaklik', 60));
end $$;

create or replace function public.parti_kimlik_teklif(p_ad text, p_kisa text, p_renk text default null, p_gerekce text default null)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; hata text; g text;
  v_uye int; v_yeter int; v_bek timestamptz; v_teklif bigint; v_id bigint; v_metin text;
begin
  perform oyun.parti_tuzuk_tick(t);
  select * into pa from oyun.partiler where id = p.parti_id and not kapali for update;
  if pa.id is null or pa.gb is distinct from p.id then
    raise exception 'Ad ve renk değişikliğini yalnızca görevdeki genel başkan üyelerin oyuna sunabilir.';
  end if;
  p_ad := btrim(regexp_replace(coalesce(p_ad, pa.ad), '\s+', ' ', 'g'));
  p_kisa := upper(btrim(coalesce(nullif(btrim(p_kisa), ''), pa.kisa)));
  p_renk := lower(btrim(coalesce(nullif(btrim(p_renk), ''), pa.renk)));
  if p_ad = pa.ad and p_kisa = pa.kisa and p_renk = lower(pa.renk) then
    raise exception 'Önerin partinin bugünkü adı ve rengiyle aynı. En az birini değiştir.';
  end if;
  hata := oyun.parti_ad_hata(p_ad, p_kisa, pa.id);
  if hata is not null then raise exception '%', hata; end if;
  if p_renk <> lower(pa.renk) then
    hata := oyun.parti_renk_hata(p_renk, pa.id);
    if hata is not null then raise exception '%', hata; end if;
  end if;
  if exists (select 1 from oyun.parti_kimlik_degisim d where d.parti_id <> pa.id and d.durum = 'oylama'
              and (lower(d.yeni_ad) = lower(p_ad) or d.yeni_kisa = p_kisa)) then
    raise exception 'Bu ad ya da kısa ad başka bir partinin süren oylamasında öneriliyor.';
  end if;
  if exists (select 1 from oyun.parti_tuzuk_teklifleri where parti_id = pa.id and durum = 'oylama') then
    raise exception 'Partide süren bir üye oylaması (tüzük ya da ad/renk) var. Sonuçlanınca yeniden dene.';
  end if;
  v_bek := oyun.parti_kimlik_bekleme(pa.id);
  if v_bek > t then
    raise exception 'Yeni ad/renk önerisi % tarihinden sonra açılabilir.', to_char(v_bek at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;
  g := nullif(btrim(left(coalesce(p_gerekce, ''), 1000)), '');
  if g is not null and oyun.kufurlu(g) then raise exception 'Gerekçede uygunsuz ifade var.'; end if;

  select count(*) into v_uye from oyun.profiller where parti_id = pa.id and parti_at <= t and not yasakli;
  v_yeter := greatest(least(3, v_uye), ceil(v_uye * 0.15)::int);

  v_metin := format(E'Genel Başkan partinin kimliğinin değiştirilmesini üyelerin oyuna sundu.\n\nBugün: %s (%s) · renk %s\nÖneri: %s (%s) · renk %s%s\n\nKurallar: Oylama 48 saat sürer. En az %s üye (oy hakkı olanların %%15''i) oy kullanmalı; Evet oyları Hayır oylarından fazla olursa değişiklik yürürlüğe girer. Oy hakkı olan %s üyenin yarısından fazlası Evet derse oylama erken kabul edilir. Bu oylama tüzük metnini değiştirmez.',
    pa.ad, pa.kisa, lower(pa.renk), p_ad, p_kisa, p_renk, coalesce(E'\n\nGerekçe: ' || g, ''), v_yeter, v_uye);

  insert into oyun.parti_tuzuk_teklifleri(parti_id, baslik, metin, teklif_eden, bas, bit)
  values (pa.id, left(format('Ad ve renk değişikliği: %s (%s)', p_ad, p_kisa), 100), v_metin, p.id, t, t + interval '48 hours')
  returning id into v_teklif;
  insert into oyun.parti_kimlik_degisim(parti_id, teklif_id, teklif_eden, eski_ad, eski_kisa, eski_renk, yeni_ad, yeni_kisa, yeni_renk,
                                        gerekce, bas, bit, uye_sayisi, yeter)
  values (pa.id, v_teklif, p.id, pa.ad, pa.kisa, lower(pa.renk), p_ad, p_kisa, p_renk, g, t, t + interval '48 hours', v_uye, v_yeter)
  returning id into v_id;

  insert into oyun.bildirimler(user_id, zaman, metin)
  select id, t, format('%s Genel Başkanı partinin adını/rengini değiştirmeyi oylamaya sundu: %s (%s). 48 saat içinde Parti › Ad ve renk oylaması ekranından (ya da Parti tüzüğü ve üye oylamaları) oyunu kullan.', pa.kisa, p_ad, p_kisa)
    from oyun.profiller where parti_id = pa.id and id <> p.id and parti_at <= t and not yasakli;
  perform oyun.bildir(p.id, format('Önerin üyelerin oyuna sunuldu: %s (%s). Oylama 48 saat sürer; en az %s üyenin katılımı gerekiyor.', p_ad, p_kisa, v_yeter), t);
  perform oyun.olay('parti', format('%s, parti adı ve rengini değiştirme önerisini üyelerin oyuna sundu.', pa.kisa), null, pa.id, t);
  return public.parti_kimlik_durum(pa.id);
end $$;

create or replace function public.parti_kimlik_oyla(p_degisim bigint, p_oy text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.parti_kimlik_degisim;
begin
  select * into k from oyun.parti_kimlik_degisim where id = p_degisim;
  if k.id is null or k.durum <> 'oylama' or k.teklif_id is null then raise exception 'Bu oylama açık değil.'; end if;
  if p.yasakli then raise exception 'Bu oylamada oy hakkın yok.'; end if;
  perform public.parti_tuzuk_oyla(k.teklif_id, p_oy);
  perform oyun.parti_kimlik_tick(t);
  return public.parti_kimlik_durum(k.parti_id);
end $$;

create or replace function public.parti_kimlik_geri_cek(p_degisim bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.parti_kimlik_degisim; pa oyun.partiler;
begin
  select * into k from oyun.parti_kimlik_degisim where id = p_degisim for update;
  if k.id is null or k.durum <> 'oylama' then raise exception 'Bu oylama açık değil.'; end if;
  select * into pa from oyun.partiler where id = k.parti_id;
  if pa.gb is distinct from p.id then raise exception 'Öneriyi yalnızca genel başkan geri çekebilir.'; end if;
  update oyun.parti_kimlik_degisim set durum = 'iptal', sonuc_at = t, sonuc_not = 'Genel başkan öneriyi geri çekti.' where id = k.id;
  update oyun.parti_tuzuk_teklifleri set durum = 'ret', sonuc_at = t, bit = least(bit, t),
         katilim = (select count(*) from oyun.parti_tuzuk_oylari where teklif_id = k.teklif_id)
   where id = k.teklif_id and durum = 'oylama';
  insert into oyun.bildirimler(user_id, zaman, metin)
  select id, t, format('%s Genel Başkanı ad/renk değişikliği önerisini (%s) geri çekti.', pa.kisa, k.yeni_ad)
    from oyun.profiller where parti_id = pa.id and id <> p.id;
  return public.parti_kimlik_durum(pa.id);
end $$;

-- Eski uygulamadaki "Parti adını değiştir" düğmesi: özel hak yoksa oylamayı açar (renk aynı kalır).
create or replace function public.parti_ad_degistir(p_ad text, p_kisa text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  p oyun.profiller := oyun.profilim();
  t timestamptz := oyun.simdi();
  pa oyun.partiler;
  ozel_hak boolean;
  eski_ad text;
  eski_kisa text;
  hata text;
begin
  /* kimlik_oylama */
  select * into pa from oyun.partiler where id = p.parti_id and not kapali for update;
  if pa.id is null or pa.gb is distinct from p.id then
    raise exception 'Partinin adını yalnızca genel başkan değiştirebilir.';
  end if;
  select exists(select 1 from oyun.parti_ozel_ad_hakki where parti_id = pa.id and kullanildi is null) into ozel_hak;
  if not ozel_hak then
    perform public.parti_kimlik_teklif(p_ad, p_kisa, null, null);
    return public.parti_detay(pa.id);
  end if;

  p_ad := btrim(regexp_replace(coalesce(p_ad,''), '\s+', ' ', 'g'));
  p_kisa := upper(btrim(coalesce(p_kisa,'')));
  hata := oyun.parti_ad_hata(p_ad, p_kisa, pa.id);
  if hata is not null then raise exception '%', hata; end if;
  if lower(pa.ad) = lower(p_ad) and lower(pa.kisa) = lower(p_kisa) then raise exception 'Partinin adı zaten bu.'; end if;

  eski_ad := pa.ad; eski_kisa := pa.kisa;
  insert into oyun.parti_ad_gecmis(parti_id, eski_ad, eski_kisa, yeni_ad, yeni_kisa, degistiren, zaman)
  values (pa.id, eski_ad, eski_kisa, p_ad, p_kisa, p.id, t);
  update oyun.partiler set ad = p_ad, kisa = p_kisa, son_ad_degis = t where id = pa.id;
  update oyun.parti_ozel_ad_hakki set kullanildi = t where parti_id = pa.id and kullanildi is null;

  insert into oyun.bildirimler(user_id, zaman, metin)
  select id, t, format('%s (%s) partisinin adı %s (%s) olarak değiştirildi.', eski_ad, eski_kisa, p_ad, p_kisa)
  from oyun.profiller where parti_id = pa.id and id <> p.id;
  perform oyun.olay('parti', format('%s (%s), adını %s (%s) olarak değiştirdi.', eski_ad, eski_kisa, p_ad, p_kisa), null, pa.id, t);
  return public.parti_detay(pa.id);
end $$;

revoke all on function public.parti_kimlik_durum(bigint) from public, anon;
revoke all on function public.parti_kimlik_teklif(text, text, text, text) from public, anon;
revoke all on function public.parti_kimlik_oyla(bigint, text) from public, anon;
revoke all on function public.parti_kimlik_geri_cek(bigint) from public, anon;
grant execute on function public.parti_kimlik_durum(bigint) to authenticated;
grant execute on function public.parti_kimlik_teklif(text, text, text, text) to authenticated;
grant execute on function public.parti_kimlik_oyla(bigint, text) to authenticated;
grant execute on function public.parti_kimlik_geri_cek(bigint) to authenticated;
revoke all on function oyun.parti_kimlik_tick(timestamptz) from public, anon, authenticated;

do $$ begin
  if to_regnamespace('cron') is not null then
    perform cron.unschedule(jobid) from cron.job where jobname = 'parti-kimlik';
    perform cron.schedule('parti-kimlik', '*/5 * * * *', 'select oyun.parti_kimlik_tick()');
  end if;
end $$;
