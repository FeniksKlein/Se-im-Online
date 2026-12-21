-- =====================================================================
--  22.12.2026 · GENEL BAŞKANLIK MAKAMI (gbm_*)
--  Ercan: "Genel başkanlar için özel panel… aday belirlerken CV gibi görebildiği: kaç gün önce
--  başladı, en son ne zaman aktif oldu, aktiflik oranı, parti geçmişi, hangi partide ne görev yaptı,
--  ön seçime girdiyse kaç oy aldı… seçimden sorumlu GBY'ye de aynı ekran… tanıtımdan sorumlu GBY'nin
--  Kürsü ve diğerlerini görebileceği menü."
--
--  Bu dosya YALNIZ OKUR: dört yeni okuma işlevi + okuma hızını koruyan dizinler.
--    • gbm_panel()  — makam özeti: rol, parti nabzı, masadaki işler, kurmaylar, teşkilat, seçim takvimi, disiplin
--    • gbm_kadro()  — kadro listesi (arama, il, süzgeç, sıralama; sayfa sayfa)
--    • gbm_cv()     — tek oyuncunun özgeçmişi (aktiflik, parti geçmişi, görevler, seçim karnesi, disiplin sicili)
--    • gbm_medya()  — tanıtım ve medya masası (parti Kürsü hesabı, etkili üyeler, yetkililer)
--  Yetki sunucuda: kadro ve özgeçmiş Genel Başkan, Başkan Vekili ve Genel Başkan Yardımcılarına bütün
--  parti için; il başkanına yalnız kendi ili için; disiplin heyetine yalnız dosyasına baktığı üye için açılır.
--  Para, mesaj, IP gibi özel veri döndürülmez. Atama/görev/karar işlemleri mevcut işlevlerle yapılır
--  (gby_ata, gby_gorev_ver, gby_yetki_ver, il_baskan_ata, parti_aday_ata, pdk_*): kurallar değişmez.
--  Yük: hepsi STABLE (istemci kısa süre önbellekler), sayfa başı en çok 60 satır, dizinli okuma.
--  Oyuncu verisi değişmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create index if not exists parti_gecis_eski_ix on oyun.parti_gecis(eski_parti, zaman desc) where eski_parti is not null;
create index if not exists adaylar_user_ix on oyun.adaylar(user_id, id desc);
create index if not exists makamlar_user_tum_ix on oyun.makamlar(user_id, bas desc);
create index if not exists il_baskanlik_kisi_tum_ix on oyun.il_baskanlik(user_id, bas desc);

-- Partiyi yönetenler: Genel Başkan, Başkan Vekili, Genel Başkan Yardımcıları (hepsi partinin üyesi olmalı)
create or replace function oyun.gbm_yonetici(u uuid, p_parti bigint)
returns boolean language sql stable set search_path to '' as $$
  select exists (
    select 1 from oyun.partiler pa join oyun.profiller p on p.id = u and p.parti_id = pa.id and not coalesce(p.yasakli, false)
     where pa.id = p_parti and not pa.kapali
       and (pa.gb = u or (pa.gb_vekil is not null and pa.gb_vekil = u)
            or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = u)))
$$;

-- Oyuncunun parti içindeki rolleri
create or replace function oyun.gbm_rol(u uuid, p_parti bigint)
returns jsonb language sql stable set search_path to '' as $$
  select jsonb_build_object(
    'gb', pa.gb is not distinct from u,
    'gb_vekil', pa.gb_vekil is not null and pa.gb_vekil = u,
    'gby', (select jsonb_build_object('sira', g.sira, 'gorev', g.gorev, 'atama', g.atama)
              from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = u),
    'alanlar', to_jsonb(array(select y.yetki from oyun.parti_gby_yetki y
                               join oyun.parti_gby g on g.parti_id = y.parti_id and g.user_id = y.user_id
                              where y.parti_id = pa.id and y.user_id = u and y.aktif order by y.yetki)),
    'il_baskani', (select jsonb_build_object('il_id', i.il_id, 'il', (select ad from oyun.iller where id = i.il_id), 'statu', i.statu)
                     from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = u and i.aktif limit 1),
    'kurul', (select k.tur from oyun.pdk_uye k where k.parti_id = pa.id and k.user_id = u and k.bit is null limit 1),
    'myk', u = any(oyun.pdk_myk(pa.id)),
    'sozcu', exists (select 1 from oyun.parti_sozcu s where s.parti_id = pa.id and s.user_id = u))
  from oyun.partiler pa where pa.id = p_parti and not pa.kapali
$$;

-- Görev etiketi (kadro satırı ve özgeçmiş başlığı)
create or replace function oyun.gbm_gorev_etiket(u uuid, p_parti bigint)
returns text language sql stable set search_path to '' as $$
  select nullif(concat_ws(' · ',
    (select 'Genel Başkan' from oyun.partiler pa where pa.id = p_parti and pa.gb = u),
    (select 'Başkan Vekili' from oyun.partiler pa where pa.id = p_parti and pa.gb_vekil = u and pa.gb is distinct from u),
    (select coalesce(nullif(btrim(g.gorev), '') || ' ', '') || 'Genel Başkan Yardımcısı' from oyun.parti_gby g where g.parti_id = p_parti and g.user_id = u),
    (select (select ad from oyun.iller where id = i.il_id) || ' İl Başkanı' || case when i.statu = 'gecici' then ' (geçici)' else '' end
       from oyun.il_baskanlik i where i.parti_id = p_parti and i.user_id = u and i.aktif limit 1),
    (select 'Parti Sözcüsü' from oyun.parti_sozcu s where s.parti_id = p_parti and s.user_id = u),
    (select 'Disiplin Kurulu ' || case when k.tur = 'yedek' then 'Yedek Üyesi' else 'Üyesi' end
       from oyun.pdk_uye k where k.parti_id = p_parti and k.user_id = u and k.bit is null limit 1)), '')
$$;

-- ---------------------------------------------------------------------
--  MAKAM ÖZETİ
-- ---------------------------------------------------------------------
create or replace function public.gbm_panel()
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler;
  rol jsonb; yon boolean; gb boolean; tes boolean; sec boolean; tz oyun.parti_tuzuk_ayar;
  bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
  nabiz jsonb; seri jsonb; yrd jsonb := '[]'::jsonb; tk jsonb; takvim jsonb; dis jsonb; isler jsonb := '[]'::jsonb;
  n int; n2 int; r record; dolu int; asil_eksik int;
begin
  select * into pa from oyun.partiler where id = p.parti_id and not kapali;
  if pa.id is null then return jsonb_build_object('parti', null); end if;
  rol := oyun.gbm_rol(p.id, pa.id);
  gb := pa.gb = p.id or (pa.gb_vekil is not null and pa.gb_vekil = p.id);
  yon := oyun.gbm_yonetici(p.id, pa.id);
  tes := gb or oyun.gby_yetkili(p.id, pa.id, 'teskilat');
  sec := gb or oyun.gby_yetkili(p.id, pa.id, 'secim') or oyun.gby_yetkili(p.id, pa.id, 'teskilat');
  tz := oyun.parti_tuzuk(pa.id);

  -- Parti nabzı (herkese açık sayılar; ayrıntı yönetime)
  select jsonb_build_object(
      'uye', count(*),
      'bugun', count(*) filter (where pr.son_gorulme >= t - interval '24 hours'),
      'uc_gun', count(*) filter (where pr.son_gorulme >= t - interval '3 days'),
      'aktif', count(*) filter (where not oyun.pasif_mi(pr.son_gorulme, t)),
      'yeni_7g', count(*) filter (where pr.parti_at >= t - interval '7 days'),
      'risk', count(*) filter (where pr.son_gorulme < t - interval '4 days' and not oyun.pasif_mi(pr.son_gorulme, t)))
    into nabiz
    from oyun.profiller pr where pr.parti_id = pa.id and not coalesce(pr.yasakli, false);
  nabiz := nabiz || jsonb_build_object(
      'ayrilan_7g', (select count(*) from oyun.parti_gecis g where g.eski_parti = pa.id and g.zaman >= t - interval '7 days'),
      'vekil', (select count(*) from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id and pr.parti_id = pa.id where m.tur = 'mv' and m.bit is null),
      'belediye', (select count(*) from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id and pr.parti_id = pa.id where m.tur = 'bel' and m.bit is null),
      'kasa', case when yon then pa.kasa end);

  if yon then
    -- Son 14 günde her gün kaç üye oyuna girdi (bugünkü üyeler üzerinden)
    select coalesce(jsonb_agg(coalesce(x.adet, 0) order by g.gun), '[]'::jsonb) into seri
      from (select generate_series(bugun - 13, bugun, interval '1 day')::date gun) g
      left join (select a.gun, count(*) adet from oyun.profiller pr
                   join oyun.oyuncu_aktif_gun a on a.user_id = pr.id and a.gun >= bugun - 13
                  where pr.parti_id = pa.id and not coalesce(pr.yasakli, false) group by a.gun) x on x.gun = g.gun;

    select coalesce(jsonb_agg(jsonb_build_object('sira', g.sira, 'kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'gorev', g.gorev,
             'atama', g.atama, 'son', pr.son_gorulme, 'pasif', oyun.pasif_mi(pr.son_gorulme, t),
             'aktif14', (select count(*) from oyun.oyuncu_aktif_gun a where a.user_id = pr.id and a.gun >= bugun - 13),
             'yetkiler', (select coalesce(jsonb_agg(y.yetki order by y.yetki), '[]'::jsonb) from oyun.parti_gby_yetki y
                           where y.parti_id = pa.id and y.user_id = g.user_id and y.aktif)) order by g.sira), '[]'::jsonb)
      into yrd
      from oyun.parti_gby g join oyun.profiller pr on pr.id = g.user_id and pr.parti_id = g.parti_id where g.parti_id = pa.id;

    -- Teşkilat: üyesi olan iller, il başkanı olan/olmayanlar
    with il as (
      select pr.il_id, count(*) uye, count(*) filter (where not oyun.pasif_mi(pr.son_gorulme, t)) aktif
        from oyun.profiller pr where pr.parti_id = pa.id and not coalesce(pr.yasakli, false) group by pr.il_id),
    b as (
      select i.il_id, i.user_id, i.statu, pr.son_gorulme
        from oyun.il_baskanlik i join oyun.profiller pr on pr.id = i.user_id where i.parti_id = pa.id and i.aktif)
    select jsonb_build_object(
        'uyeli_il', (select count(*) from il),
        'baskanli_il', (select count(*) from b),
        'gecici', (select count(*) from b where statu = 'gecici'),
        'yontem', (select y.yontem from oyun.il_baskanlik_ayar y where y.parti_id = pa.id),
        'bos', coalesce((select jsonb_agg(jsonb_build_object('il_id', x.il_id, 'il', x.ad, 'uye', x.uye, 'aktif', x.aktif) order by x.aktif desc, x.uye desc)
                 from (select il.il_id, i2.ad, il.uye, il.aktif from il join oyun.iller i2 on i2.id = il.il_id
                        where not exists (select 1 from b where b.il_id = il.il_id) and il.aktif >= 1
                        order by il.aktif desc, il.uye desc limit 12) x), '[]'::jsonb),
        'bos_sayi', (select count(*) from il where not exists (select 1 from b where b.il_id = il.il_id) and il.aktif >= 1),
        'durgun_baskan', coalesce((select jsonb_agg(jsonb_build_object('il_id', b.il_id, 'il', (select ad from oyun.iller where id = b.il_id),
                    'kad', oyun.kad(b.user_id), 'ad', oyun.gorunen_ad(b.user_id), 'son', b.son_gorulme) order by b.son_gorulme nulls first)
                 from b where b.son_gorulme is null or b.son_gorulme < t - interval '3 days'), '[]'::jsonb))
      into tk;
  end if;

  -- Seçim takvimi: partiyi ilgilendiren, önümüzdeki 30 gün
  select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'tur', s.tur, 'ara', s.ara, 'donem', s.donem,
           'il', (select ad from oyun.iller where id = s.hedef_il_id),
           'basvuru_bas', s.basvuru_bas, 'basvuru_bit', s.basvuru_bit, 'oy_bas', s.oy_bas, 'oy_bit', s.oy_bit,
           'aday', (select count(*) from oyun.adaylar a where a.secim_id = s.id and a.parti_id = pa.id))
           order by coalesce(s.basvuru_bas, s.oy_bas), s.id), '[]'::jsonb)
    into takvim
    from (select * from oyun.secimler s0
           where s0.durum = 'bekliyor' and s0.oy_bit > t
             and (s0.hedef_parti_id is null or s0.hedef_parti_id = pa.id)
             and coalesce(s0.basvuru_bas, s0.oy_bas) < t + interval '30 days'
           order by coalesce(s0.basvuru_bas, s0.oy_bas), s0.id limit 12) s;

  -- Disiplin: açık dosyalar ve benden beklenen oylar
  select jsonb_build_object(
      'myk', count(*) filter (where d.durum = 'myk'),
      'savunma', count(*) filter (where d.durum = 'savunma'),
      'kurul', count(*) filter (where d.durum = 'kurul'),
      'itiraz', count(*) filter (where d.durum = 'itiraz'),
      'karar_30g', count(*) filter (where d.durum in ('karar', 'kesin') and d.sonuc_at >= t - interval '30 days'),
      'myk_oyum', count(*) filter (where d.durum = 'myk' and d.hedef <> p.id and (rol->>'myk')::boolean
                     and not exists (select 1 from oyun.pdk_oy o where o.dosya_id = d.id and o.asama = 'myk' and o.user_id = p.id)),
      'kurul_oyum', count(*) filter (where d.durum = 'kurul' and p.id = any(d.heyet)
                     and not exists (select 1 from oyun.pdk_oy o where o.dosya_id = d.id and o.asama = 'kurul' and o.user_id = p.id)))
    into dis
    from oyun.pdk_dosya d where d.parti_id = pa.id and d.durum in ('myk', 'savunma', 'kurul', 'itiraz', 'karar', 'kesin');
  asil_eksik := greatest(0, oyun.pdk_s('asil')::int - oyun.pdk_gecerli_asil(pa.id));
  dis := dis || jsonb_build_object(
      'asil', oyun.pdk_gecerli_asil(pa.id), 'asil_gereken', oyun.pdk_s('asil')::int,
      'yedek', (select count(*) from oyun.pdk_uye k join oyun.profiller pr on pr.id = k.user_id and pr.parti_id = k.parti_id
                 where k.parti_id = pa.id and k.bit is null and k.tur = 'yedek'),
      'itiraz_oyum', (select count(*) from oyun.pdk_dosya d where d.durum = 'itiraz' and p.id = any(d.itiraz_heyet)
                       and not exists (select 1 from oyun.pdk_oy o where o.dosya_id = d.id and o.asama = 'itiraz' and o.user_id = p.id)),
      'hakkimda', (select count(*) from oyun.pdk_dosya d where d.hedef = p.id and d.durum in ('savunma', 'kurul', 'karar', 'itiraz')));

  -- Masadaki işler: yalnız çağıranın yetkisine giren, somut ve sayılabilir işler
  n := (dis->>'myk_oyum')::int;
  if n > 0 then isler := isler || jsonb_build_object('kod', 'myk_oy', 'n', n, 'onem', 3); end if;
  n := (dis->>'kurul_oyum')::int;
  if n > 0 then isler := isler || jsonb_build_object('kod', 'kurul_oy', 'n', n, 'onem', 3); end if;
  n := (dis->>'itiraz_oyum')::int;
  if n > 0 then isler := isler || jsonb_build_object('kod', 'itiraz_oy', 'n', n, 'onem', 3); end if;
  n := (dis->>'hakkimda')::int;
  if n > 0 then isler := isler || jsonb_build_object('kod', 'hakkimda', 'n', n, 'onem', 3); end if;

  if sec then
    for r in select s.tur, s.ara, s.oy_bit, s.basvuru_bit, (select ad from oyun.iller where id = s.hedef_il_id) il
               from oyun.secimler s
              where s.durum = 'bekliyor' and s.tur in ('mv_on', 'bel_on', 'cb_on') and s.basvuru_bas <= t and s.oy_bit > t
                and (s.hedef_parti_id is null or s.hedef_parti_id = pa.id)
              order by s.oy_bit limit 4 loop
      isler := isler || jsonb_build_object('kod', 'aday_donemi', 'tur', r.tur, 'ara', r.ara, 'il', r.il, 'son', r.oy_bit, 'onem', 3);
    end loop;
  end if;

  if gb then
    select count(*) into n from oyun.mv_parti_basvuru b where b.parti_id = pa.id and b.durum = 'bekliyor';
    if n > 0 then isler := isler || jsonb_build_object('kod', 'mv_basvuru', 'n', n, 'onem', 3); end if;
    select coalesce(max(g.sira), 0), count(*) filter (where nullif(btrim(g.gorev), '') is null) into dolu, n2
      from oyun.parti_gby g join oyun.profiller pr on pr.id = g.user_id and pr.parti_id = g.parti_id where g.parti_id = pa.id;
    select count(*) into n from oyun.parti_gby g join oyun.profiller pr on pr.id = g.user_id and pr.parti_id = g.parti_id where g.parti_id = pa.id;
    if tz.gby_azami - n > 0 then isler := isler || jsonb_build_object('kod', 'gby_bos', 'n', tz.gby_azami - n, 'onem', 2); end if;
    if n2 > 0 then isler := isler || jsonb_build_object('kod', 'gby_gorevsiz', 'n', n2, 'onem', 2); end if;
    select count(*) into n from oyun.parti_gby g join oyun.profiller pr on pr.id = g.user_id and pr.parti_id = g.parti_id
     where g.parti_id = pa.id and (pr.son_gorulme is null or pr.son_gorulme < t - interval '3 days');
    if n > 0 then isler := isler || jsonb_build_object('kod', 'gby_durgun', 'n', n, 'onem', 2); end if;
    if asil_eksik > 0 then isler := isler || jsonb_build_object('kod', 'kurul_eksik', 'n', asil_eksik, 'onem', 2); end if;
    if not exists (select 1 from oyun.parti_sozcu s join oyun.profiller pr on pr.id = s.user_id and pr.parti_id = s.parti_id where s.parti_id = pa.id) then
      isler := isler || jsonb_build_object('kod', 'sozcu_yok', 'onem', 1); end if;
    if nullif(btrim(coalesce(pa.tuzuk, '')), '') is null then isler := isler || jsonb_build_object('kod', 'tuzuk_yok', 'onem', 1); end if;
  end if;
  if tes and tk is not null then
    if (tk->>'bos_sayi')::int > 0 then isler := isler || jsonb_build_object('kod', 'il_bos', 'n', (tk->>'bos_sayi')::int, 'onem', 2); end if;
    if jsonb_array_length(tk->'durgun_baskan') > 0 then isler := isler || jsonb_build_object('kod', 'il_durgun', 'n', jsonb_array_length(tk->'durgun_baskan'), 'onem', 1); end if;
  end if;
  if yon and (nabiz->>'risk')::int > 0 then
    isler := isler || jsonb_build_object('kod', 'risk_uye', 'n', (nabiz->>'risk')::int, 'onem', 1); end if;

  return jsonb_build_object(
    'parti', jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk, 'amblem', pa.amblem,
               'gb', oyun.kad(pa.gb), 'gb_ad', oyun.gorunen_ad(pa.gb), 'tuzuk_var', nullif(btrim(coalesce(pa.tuzuk, '')), '') is not null,
               'tuzuk_at', pa.tuzuk_at),
    'ben', jsonb_build_object('kad', p.kad, 'ad', oyun.gorunen_ad(p.id), 'etiket', oyun.gbm_gorev_etiket(p.id, pa.id)),
    'rol', rol, 'yonetici', yon,
    'nabiz', nabiz, 'seri', seri,
    'yardimcilar', yrd, 'gby_azami', tz.gby_azami,
    'teskilat', tk,
    'takvim', takvim,
    'yontem', jsonb_build_object('mv', oyun.parti_yontem(pa.id, 'mv'), 'bel', oyun.parti_yontem(pa.id, 'bel')),
    'disiplin', dis,
    'isler', isler,
    'pasif_gun', coalesce((select a.pasif_gun from oyun.ayarlar a where a.id = 1), 7),
    'zaman', t);
end $$;

-- ---------------------------------------------------------------------
--  KADRO LİSTESİ
-- ---------------------------------------------------------------------
create or replace function public.gbm_kadro(p_ara text default null, p_il integer default null, p_filtre text default null,
                                            p_sirala text default null, p_limit integer default 40, p_ofset integer default 0)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler;
  yon boolean; ilb smallint; il smallint := p_il::smallint;
  q text := left(btrim(coalesce(p_ara, '')), 40); desen text;
  lim int := least(greatest(coalesce(p_limit, 40), 1), 60); ofs int := greatest(coalesce(p_ofset, 0), 0);
  flt text := coalesce(p_filtre, ''); sir text := coalesce(p_sirala, 'aktif');
  bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; sonuc jsonb;
begin
  select * into pa from oyun.partiler where id = p.parti_id and not kapali;
  if pa.id is null then raise exception 'Bir partiye üye değilsin.'; end if;
  yon := oyun.gbm_yonetici(p.id, pa.id);
  if not yon then
    select i.il_id into ilb from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = p.id and i.aktif limit 1;
    if ilb is null then
      raise exception 'Kadro dosyaları Genel Başkana, Genel Başkan Yardımcılarına ve (kendi ili için) il başkanlarına açıktır.';
    end if;
    il := ilb;
  end if;
  if char_length(q) >= 2 then
    desen := '%' || replace(replace(replace(q, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  end if;

  with temel as (
    select pr.id, pr.kad, coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, pr.il_id, pr.olusturma, pr.parti_at, pr.son_gorulme,
           (select count(*) from oyun.oyuncu_aktif_gun a where a.user_id = pr.id and a.gun >= bugun - 13)::int aktif14,
           coalesce((select c.kidem from oyun.cuzdan c where c.user_id = pr.id), 0) kidem_ham
      from oyun.profiller pr
     where pr.parti_id = pa.id and not coalesce(pr.yasakli, false)
       and (il is null or pr.il_id = il)
       and (desen is null or pr.kad ilike desen or pr.ad_soyad ilike desen)),
  suz as (
    select x.* from temel x
     where case flt
       when 'aktif' then x.son_gorulme >= t - interval '3 days'
       when 'yeni' then x.parti_at >= t - interval '7 days'
       when 'risk' then x.son_gorulme is null or x.son_gorulme < t - interval '4 days'
       when 'gorevsiz' then x.id is distinct from pa.gb
            and not exists (select 1 from oyun.makamlar m where m.user_id = x.id and m.bit is null)
            and not exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = x.id)
            and not exists (select 1 from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = x.id and i.aktif)
       when 'gorevli' then x.id = pa.gb
            or exists (select 1 from oyun.makamlar m where m.user_id = x.id and m.bit is null)
            or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = x.id)
            or exists (select 1 from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = x.id and i.aktif)
       else true end),
  sayfa as (
    select s.*, count(*) over () toplam,
           row_number() over (order by
             case when sir = 'kidem' then -s.kidem_ham end,
             case when sir = 'eski' then extract(epoch from s.parti_at) end,
             case when sir = 'yeni' then -extract(epoch from s.parti_at) end,
             case when sir = 'ad' then 0 else -s.aktif14 end,
             case when sir = 'ad' then null else s.son_gorulme end desc nulls last,
             s.ad) sn
      from suz s
     order by sn limit lim offset ofs)
  select jsonb_build_object(
      'toplam', coalesce(max(y.toplam), 0),
      'liste', coalesce(jsonb_agg(jsonb_build_object(
          'kad', y.kad, 'ad', y.ad, 'il_id', y.il_id, 'il', (select ad from oyun.iller where id = y.il_id),
          'hesap_gun', greatest(0, floor(extract(epoch from (t - y.olusturma)) / 86400))::int,
          'uyelik_gun', greatest(0, floor(extract(epoch from (t - coalesce(y.parti_at, y.olusturma))) / 86400))::int,
          'son', y.son_gorulme, 'pasif', oyun.pasif_mi(y.son_gorulme, t), 'aktif14', y.aktif14,
          'kidem', oyun.kidem_puani(y.id),
          'gorev', oyun.gbm_gorev_etiket(y.id, pa.id),
          'makam', (select string_agg(oyun.makam_ad(m.tur, m.il_id, m.bakanlik), ' · ' order by m.bas) from oyun.makamlar m where m.user_id = y.id and m.bit is null),
          'aday', (select count(*) from oyun.adaylar a where a.user_id = y.id),
          'zafer', (select count(*) from oyun.kazananlar k where k.user_id = y.id),
          'sicil', (select count(*) from oyun.pdk_dosya d where d.parti_id = pa.id and d.hedef = y.id and d.durum in ('karar', 'kesin')
                      and d.sonuc is not null and d.sonuc <> 'beraat')) order by y.sn), '[]'::jsonb))
    into sonuc from sayfa y;

  return sonuc || jsonb_build_object('kapsam', case when yon then 'parti' else 'il' end, 'il_id', il,
     'il', (select ad from oyun.iller where id = il), 'limit', lim, 'ofset', ofs, 'zaman', t);
end $$;

-- ---------------------------------------------------------------------
--  ÖZGEÇMİŞ (CV)
-- ---------------------------------------------------------------------
create or replace function public.gbm_cv(p_kad text)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; h oyun.profiller;
  yon boolean; izin boolean := false; bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
  hesap_gun int; pencere int; g7 int; g14 int; g30 int;
begin
  select * into h from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, '')));
  if h.id is null or (coalesce(h.yasakli, false) and h.id is distinct from p.id) then raise exception 'Oyuncu bulunamadı.'; end if;
  select * into pa from oyun.partiler where id = p.parti_id and not kapali;
  yon := pa.id is not null and oyun.gbm_yonetici(p.id, pa.id);
  if h.id = p.id then izin := true;
  elsif pa.id is null then izin := false;
  elsif h.parti_id = pa.id then
    izin := yon
      or exists (select 1 from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = p.id and i.aktif and i.il_id = h.il_id)
      or exists (select 1 from oyun.pdk_dosya d where d.parti_id = pa.id and d.hedef = h.id
                   and d.durum in ('myk', 'savunma', 'kurul', 'karar', 'itiraz') and (p.id = any(d.heyet) or p.id = any(d.yedek)));
  else
    -- Partiye geçmek için başvurmuş milletvekili: kararı verecek Genel Başkan görür
    izin := pa.gb = p.id and exists (select 1 from oyun.mv_parti_basvuru b where b.user_id = h.id and b.parti_id = pa.id and b.durum = 'bekliyor');
  end if;
  if not izin then
    raise exception 'Bu özgeçmişi görme yetkin yok. Özgeçmişler Genel Başkana, Genel Başkan Yardımcılarına, kendi ilindeki üyeler için il başkanına ve dosyaya bakan disiplin heyetine açıktır.';
  end if;

  hesap_gun := greatest(0, floor(extract(epoch from (t - h.olusturma)) / 86400))::int;
  pencere := least(30, hesap_gun + 1);
  select count(*) filter (where a.gun >= bugun - 6), count(*) filter (where a.gun >= bugun - 13), count(*)
    into g7, g14, g30 from oyun.oyuncu_aktif_gun a where a.user_id = h.id and a.gun >= bugun - 29;

  return jsonb_build_object(
    'kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad), 'benim', h.id = p.id,
    'il', (select ad from oyun.iller where id = h.il_id), 'il_id', h.il_id,
    'parti', (select jsonb_build_object('id', x.id, 'kisa', x.kisa, 'ad', x.ad, 'renk', x.renk) from oyun.partiler x where x.id = h.parti_id),
    'etiket', case when h.parti_id is not null then oyun.gbm_gorev_etiket(h.id, h.parti_id) end,
    'kayit', h.olusturma, 'hesap_gun', hesap_gun,
    'uyelik', h.parti_at, 'uyelik_gun', case when h.parti_id is not null and h.parti_at is not null then greatest(0, floor(extract(epoch from (t - h.parti_at)) / 86400))::int end,
    'kidem', oyun.kidem_puani(h.id),
    'aktiflik', jsonb_build_object(
        'son', h.son_gorulme, 'pasif', oyun.pasif_mi(h.son_gorulme, t),
        'cevrimici', h.son_gorulme is not null and h.son_gorulme >= t - interval '10 minutes',
        'gun7', g7, 'gun14', g14, 'gun30', g30, 'pencere', pencere,
        'oran', case when pencere > 0 then round(100.0 * least(g30, pencere) / pencere)::int else 0 end,
        'seri', (select jsonb_agg(exists (select 1 from oyun.oyuncu_aktif_gun a where a.user_id = h.id and a.gun = d.gun) order by d.gun)
                   from (select generate_series(bugun - 29, bugun, interval '1 day')::date gun) d),
        'ilk_gun', bugun - 29),
    'katilim', jsonb_build_object(
        'oy_toplam', (select count(*) from oyun.oylar o where o.secmen = h.id),
        'son_secimler', coalesce((select jsonb_agg(jsonb_build_object('tur', s.tur, 'donem', s.donem, 'zaman', s.oy_bit,
                              'oy', exists (select 1 from oyun.oylar o where o.secim_id = s.id and o.secmen = h.id)) order by s.oy_bit desc)
                            from (select * from oyun.secimler s0 where s0.durum = 'tamam' and not s0.ara and s0.tur in ('mv', 'cb', 'bel')
                                     and s0.oy_bit >= h.olusturma order by s0.oy_bit desc limit 6) s), '[]'::jsonb)),
    'parti_gecmisi', coalesce((select jsonb_agg(jsonb_build_object('zaman', g.zaman,
                          'eski', (select kisa from oyun.partiler where id = g.eski_parti),
                          'yeni', (select kisa from oyun.partiler where id = g.yeni_parti),
                          'yeni_renk', (select renk from oyun.partiler where id = g.yeni_parti), 'makam', g.makam) order by g.zaman desc)
                        from (select * from oyun.parti_gecis g0 where g0.user_id = h.id order by g0.zaman desc limit 16) g), '[]'::jsonb),
    'parti_sayisi', (select count(distinct g.yeni_parti) from oyun.parti_gecis g where g.user_id = h.id and g.yeni_parti is not null),
    'ayrilma_sayisi', (select count(*) from oyun.parti_gecis g where g.user_id = h.id and g.eski_parti is not null),
    'makamlar', coalesce((select jsonb_agg(jsonb_build_object('ad', oyun.makam_ad(m.tur, m.il_id, m.bakanlik), 'tur', m.tur,
                          'bas', m.bas, 'bit', m.bit, 'neden', m.bitis_neden, 'parti', (select kisa from oyun.partiler where id = m.parti_id)) order by m.bas desc)
                        from (select * from oyun.makamlar m0 where m0.user_id = h.id order by m0.bas desc limit 20) m), '[]'::jsonb),
    'parti_gorevleri', jsonb_build_object(
        'gb_simdi', (select kisa from oyun.partiler x where x.gb = h.id and not x.kapali limit 1),
        'gb_kazanma', (select count(*) from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id where k.user_id = h.id and s.tur = 'kurultay'),
        'gby', (select jsonb_build_object('parti', (select kisa from oyun.partiler where id = g.parti_id), 'gorev', g.gorev, 'atama', g.atama,
                   'yetkiler', (select coalesce(jsonb_agg(k.ad order by k.sira), '[]'::jsonb) from oyun.parti_gby_yetki y join oyun.parti_yetki_katalog k on k.kod = y.yetki
                                 where y.parti_id = g.parti_id and y.user_id = g.user_id and y.aktif))
                  from oyun.parti_gby g where g.user_id = h.id and g.parti_id = h.parti_id limit 1),
        'il_baskanlik', coalesce((select jsonb_agg(jsonb_build_object('il', (select ad from oyun.iller where id = i.il_id),
                             'parti', (select kisa from oyun.partiler where id = i.parti_id), 'statu', i.statu, 'bas', i.bas,
                             'bit', i.bitis, 'aktif', i.aktif, 'neden', split_part(coalesce(i.bitis_neden, ''), ':', 1)) order by i.bas desc)
                           from (select * from oyun.il_baskanlik i0 where i0.user_id = h.id order by i0.bas desc limit 10) i), '[]'::jsonb),
        'kurul', coalesce((select jsonb_agg(jsonb_build_object('parti', (select kisa from oyun.partiler where id = k.parti_id), 'tur', k.tur,
                             'bas', k.bas, 'bit', k.bit, 'atama', k.atama, 'oy', k.oy) order by k.bas desc)
                           from (select * from oyun.pdk_uye k0 where k0.user_id = h.id order by k0.bas desc limit 6) k), '[]'::jsonb),
        'sozcu', (select (select kisa from oyun.partiler where id = s.parti_id) from oyun.parti_sozcu s where s.user_id = h.id and s.parti_id = h.parti_id limit 1)),
    'secim_karnesi', coalesce((select jsonb_agg(jsonb_build_object('tur', s.tur, 'ara', s.ara, 'donem', s.donem, 'zaman', coalesce(s.oy_bit, s.sonuc_at),
                          'il', (select ad from oyun.iller where id = a.il_id), 'parti', (select kisa from oyun.partiler where id = a.parti_id),
                          'sira', a.sira, 'oy', a.oy, 'atama', a.atama_sira is not null or coalesce(a.atama_ekleme, false) or coalesce(a.tamamlama, false),
                          'bitti', s.durum = 'tamam',
                          'kazandi', exists (select 1 from oyun.kazananlar k where k.secim_id = a.secim_id and k.user_id = a.user_id)) order by a.id desc)
                        from (select * from oyun.adaylar a0 where a0.user_id = h.id order by a0.id desc limit 24) a
                        join oyun.secimler s on s.id = a.secim_id), '[]'::jsonb),
    'aday_sayisi', (select count(*) from oyun.adaylar a where a.user_id = h.id),
    'zafer', (select count(*) from oyun.kazananlar k where k.user_id = h.id),
    -- Disiplin sicili: yalnız bakanın kendi partisindeki dosyalar
    'disiplin', case when pa.id is not null and (yon or h.id = p.id or h.parti_id = pa.id) then jsonb_build_object(
        'acik', (select count(*) from oyun.pdk_dosya d where d.parti_id = pa.id and d.hedef = h.id and d.durum in ('savunma', 'kurul', 'itiraz')),
        'kararlar', coalesce((select jsonb_agg(jsonb_build_object('sonuc', d.sonuc, 'sonuc_ad', oyun.pdk_ceza_ad(d.sonuc), 'tarih', d.sonuc_at,
                         'sebep', (select x->>'ad' from jsonb_array_elements(oyun.pdk_sebepler()) x where x->>'kod' = d.sebep),
                         'itiraz', d.itiraz_sonuc) order by d.id desc)
                       from (select * from oyun.pdk_dosya d0 where d0.parti_id = pa.id and d0.hedef = h.id and d0.durum in ('karar', 'kesin')
                                and d0.sonuc is not null order by d0.id desc limit 8) d), '[]'::jsonb)) end,
    'uygunluk', jsonb_build_object(
        'engel', oyun.uyari_aday(h, t),
        'adaylik_yasagi', case when h.adaylik_yasagi_bitis > t then h.adaylik_yasagi_bitis end,
        'aday_simdi', coalesce((select jsonb_agg(jsonb_build_object('tur', s.tur, 'ara', s.ara, 'il', (select ad from oyun.iller where id = a.il_id), 'sira', coalesce(a.sira, a.atama_sira)))
                         from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id and s.durum = 'bekliyor' where a.user_id = h.id), '[]'::jsonb)),
    'zaman', t);
end $$;

-- ---------------------------------------------------------------------
--  TANITIM VE MEDYA MASASI
-- ---------------------------------------------------------------------
create or replace function public.gbm_medya()
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler;
begin
  select * into pa from oyun.partiler where id = p.parti_id and not kapali;
  if pa.id is null then raise exception 'Bir partiye üye değilsin.'; end if;
  if not oyun.gbm_yonetici(p.id, pa.id)
     and not exists (select 1 from oyun.parti_sozcu s where s.parti_id = pa.id and s.user_id = p.id) then
    raise exception 'Tanıtım ve Medya Masası Genel Başkana, Genel Başkan Yardımcılarına ve Parti Sözcüsüne açıktır.';
  end if;
  return jsonb_build_object(
    'parti', jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad, 'renk', pa.renk),
    'yetkim', jsonb_build_object(
        'kursu', pa.gb = p.id or oyun.gby_yetkili(p.id, pa.id, 'kursu')
                 or exists (select 1 from oyun.parti_sozcu s where s.parti_id = pa.id and s.user_id = p.id and s.kursu_yetki),
        'tanitim', pa.gb = p.id or oyun.gby_yetkili(p.id, pa.id, 'tanitim'),
        'miting', pa.gb = p.id or oyun.gby_yetkili(p.id, pa.id, 'miting')),
    -- Partinin Kürsü hesabı
    'hesap', jsonb_build_object(
        'gonderi_7g', (select count(*) from oyun.akis a where a.kurum_tur = 'parti' and a.kurum_id = pa.id::text and not a.gizli and a.zaman >= t - interval '7 days'),
        'gonderi_onceki_7g', (select count(*) from oyun.akis a where a.kurum_tur = 'parti' and a.kurum_id = pa.id::text and not a.gizli
                                 and a.zaman >= t - interval '14 days' and a.zaman < t - interval '7 days'),
        'son', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'metin', left(a.metin, 160), 'zaman', a.zaman, 'rol', a.kurum_rol,
                           'yazan', oyun.gorunen_ad(a.user_id),
                           'begeni', (select count(*) from oyun.akis_begeni b where b.akis_id = a.id),
                           'yanit', (select count(*) from oyun.akis y where y.yanit_id = a.id and not y.gizli)) order by a.id desc)
                         from (select * from oyun.akis a0 where a0.kurum_tur = 'parti' and a0.kurum_id = pa.id::text and not a0.gizli and a0.yanit_id is null
                                order by a0.id desc limit 5) a), '[]'::jsonb),
        'yetkililer', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.u), 'ad', oyun.gorunen_ad(x.u), 'unvan', x.unvan) order by x.sn)
                         from (select pa.gb u, 'Genel Başkan' unvan, 0 sn where pa.gb is not null
                               union all
                               select g.user_id, coalesce(nullif(btrim(g.gorev), '') || ' ', '') || 'Genel Başkan Yardımcısı', 1
                                 from oyun.parti_gby g where g.parti_id = pa.id and oyun.gby_yetkili(g.user_id, pa.id, 'kursu')
                               union all
                               select s.user_id, 'Parti Sözcüsü', 2 from oyun.parti_sozcu s where s.parti_id = pa.id and s.user_id is not null and s.kursu_yetki) x), '[]'::jsonb)),
    -- Üyelerin Kürsü'deki sesi (son 7 gün)
    'uyeler', (
      with uye as (select pr.id from oyun.profiller pr where pr.parti_id = pa.id and not coalesce(pr.yasakli, false)),
      yazan as (select u.id, (select count(*) from oyun.akis a where a.user_id = u.id and not a.gizli and a.kurum_tur is null and a.zaman >= t - interval '7 days') n from uye u),
      takip as (select u.id, (select count(*) from oyun.kursu_takip k where k.takip_edilen = u.id) n from uye u)
      select jsonb_build_object(
        'gonderi_7g', (select coalesce(sum(n), 0) from yazan),
        'yazan_uye', (select count(*) from yazan where n > 0),
        'en_cok_yazan', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(z.id), 'ad', oyun.gorunen_ad(z.id), 'n', z.n) order by z.n desc)
                          from (select * from yazan where n > 0 order by n desc limit 5) z), '[]'::jsonb),
        'en_cok_takip', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(z.id), 'ad', oyun.gorunen_ad(z.id), 'n', z.n) order by z.n desc)
                          from (select * from takip where n > 0 order by n desc limit 5) z), '[]'::jsonb))),
    -- Parti içi yayınlar
    'yayin', jsonb_build_object(
        'son_sirkuler', (select max(zaman) from oyun.parti_sirkuler where parti_id = pa.id),
        'sirkuler_30g', (select count(*) from oyun.parti_sirkuler where parti_id = pa.id and zaman >= t - interval '30 days'),
        'son_konusma', (select max(zaman) from oyun.parti_grup_duyuru where parti_id = pa.id),
        'konusma_30g', (select count(*) from oyun.parti_grup_duyuru where parti_id = pa.id and zaman >= t - interval '30 days'),
        'son_aciklama', (select max(zaman) from oyun.parti_aciklamalar where parti_id = pa.id and not silindi),
        'miting_yaklasan', (select count(*) from oyun.mitingler m where m.parti_id = pa.id and m.bas > t)),
    'kimlik', jsonb_build_object(
        'logo', (select l.durum from oyun.parti_logo l where l.parti_id = pa.id order by l.id desc limit 1),
        'sosyal', coalesce((select jsonb_agg(jsonb_build_object('platform', s.platform, 'hesap', s.hesap, 'durum', s.durum) order by s.id desc)
                     from (select distinct on (platform) * from oyun.parti_sosyal where parti_id = pa.id order by platform, id desc) s), '[]'::jsonb)),
    'zaman', t);
end $$;

revoke all on function oyun.gbm_yonetici(uuid, bigint) from public, anon, authenticated;
revoke all on function oyun.gbm_rol(uuid, bigint) from public, anon, authenticated;
revoke all on function oyun.gbm_gorev_etiket(uuid, bigint) from public, anon, authenticated;
revoke all on function public.gbm_panel() from public, anon;
revoke all on function public.gbm_kadro(text, integer, text, text, integer, integer) from public, anon;
revoke all on function public.gbm_cv(text) from public, anon;
revoke all on function public.gbm_medya() from public, anon;
grant execute on function public.gbm_panel() to authenticated;
grant execute on function public.gbm_kadro(text, integer, text, text, integer, integer) to authenticated;
grant execute on function public.gbm_cv(text) to authenticated;
grant execute on function public.gbm_medya() to authenticated;
