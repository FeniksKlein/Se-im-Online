-- 10.12.2026 — AKTİFLİK PAKETİ (canlıya uygulandı: hesap_yasi_24_saat_her_yerde, hesap_yasi_mesajlari_saat,
-- pasif_oyuncu_temel_ve_aday_ayiklama, yedek_getir_pasif_atla, mv_devamsizlik_a..e, pasif_il_baskani(+gecis_suresi),
-- aktif_uye_sayilari_ve_pasif_isaret, oyuncu_kart_pasif, geri_cagirma_bildirimleri(+degisken_adi, metin),
-- rehber_aday_24_saat, hesap_yasi_acilis_zamani_mesaj(+ek)).
-- Ercan (10.12.2026): "24 saat şartı genel seçim, kurultay vs her şeye", "hepsini uygula" (aktif olmayanların görevleri düşsün, pasif statü).
--  1) Hesap yaşı şartları (oy, adaylık, kurultay oyu, imza, yardımcılık, PDK adaylığı, sendika, işe girme, bilgi yarışması) 24 saat.
--  2) Pasif oyuncu = ayarlar.pasif_gun (7) gündür girmeyen. Oyuna girince kalkar (son_gorulme). Aday listelerinden düşer
--     (mv/cb/bel sandıktan 24 saat, diğerleri 2 saat önce), yedek vekil olamaz, parti sayfasında aktif üye sayılmaz.
--  3) Milletvekili devamsızlığı (Anayasa m.84): son 30 günde devamsizlik_esik (5) birleşim günü katılmayan vekile dosya;
--     48 saat savunma; dönerse kapanır; Genel Kurul toplu işaret oylaması (katılanların salt çoğunluğu, en az 20 oy);
--     3 birleşimde karar yoksa ya da 96 saatte oylanamazsa Başkanlık Divanı tespiti kesinleşir. Sayım 10.12.2026'dan başlar.
--  4) İl başkanı: pasif il başkanı gerekçesiz görevden alınabilir; 14 gün girmeyenin görevi düşer (pasif_dusme_bas'tan sonra).
--  5) Geri çağırma: 2., 4., 6. gün duruma özel tek push (oyun.geri_cagir_tick, zamanlayıcı 'geri_cagir').
-- Mevcut işlevlerdeki değişiklikler metin değiştirme ile yapılır: metin bulunamazsa ya da değişiklik zaten varsa atlanır.

-- ───────────── Ayarlar ─────────────
alter table oyun.ayarlar add column if not exists pasif_gun integer not null default 7;
alter table oyun.ayarlar add column if not exists devamsizlik_bas date not null default date '2026-12-10';
alter table oyun.ayarlar add column if not exists devamsizlik_esik integer not null default 5;
alter table oyun.ayarlar add column if not exists devamsizlik_savunma_saat integer not null default 48;
alter table oyun.ayarlar add column if not exists devamsizlik_gk_min integer not null default 20;
alter table oyun.ayarlar add column if not exists devamsizlik_gk_deneme integer not null default 3;
alter table oyun.ayarlar add column if not exists il_baskan_pasif_dusme_gun integer not null default 14;
alter table oyun.ayarlar add column if not exists pasif_dusme_bas timestamptz not null default timestamptz '2026-12-13 21:00:00+03';

update oyun.ayarlar set min_hesap_gun = 1 where id = 1 and min_hesap_gun > 1;
update oyun.ayarlar set kurultay_uyelik_saat = 24 where id = 1 and kurultay_uyelik_saat > 24;
update oyun.sy_ayar set min_gun = 1 where min_gun > 1;
update oyun.isen_ayar set min_uyelik_gun = 1 where min_uyelik_gun > 1;
update oyun.kg_ayar set min_hesap_gun = 1 where min_hesap_gun > 1;

create table if not exists bakim.fonksiyon_yedek_20261210 (ad text, tanim text, zaman timestamptz default now());

-- ───────────── Mevcut işlevlerde metin değişiklikleri ─────────────
do $$
declare e jsonb; d text; r record;
  degisim jsonb := jsonb_build_array(
    jsonb_build_array('makam_yrd_engel', 'h.olusturma > oyun.simdi() - interval ''3 days'' then return ''Yardımcı olmak için hesabın en az 3 günlük olması gerekir.''', 'h.olusturma > oyun.simdi() - interval ''24 hours'' then return ''Yardımcı olmak için hesabın en az 24 saatlik olması gerekir.'''),
    jsonb_build_array('pkd_aktif_uye', 'p.olusturma <= p_t - interval ''3 days''', 'p.olusturma <= p_t - interval ''24 hours'''),
    jsonb_build_array('pkd_aktif_uye', '(3 günlük hesap;', '(24 saatlik hesap;'),
    jsonb_build_array('sokak_gercek_katilimci', 'p.olusturma<oyun.simdi()-interval ''3 days''', 'p.olusturma<oyun.simdi()-interval ''24 hours'''),
    jsonb_build_array('sokak_saha_dokum', 'p.olusturma<t-interval ''3 days''', 'p.olusturma<t-interval ''24 hours'''),
    jsonb_build_array('sokak_tick', 'olusturma<t-interval ''3 days''', 'olusturma<t-interval ''24 hours'''),
    jsonb_build_array('gazete_tiraj_hesap', 'p.olusturma <= (o.gun::timestamp at time zone ''Europe/Istanbul'') - interval ''72 hours''', 'p.olusturma <= (o.gun::timestamp at time zone ''Europe/Istanbul'') - interval ''24 hours'''),
    jsonb_build_array('gazete_tiraj_hesap', 'p.olusturma <= c.zaman - interval ''72 hours''', 'p.olusturma <= c.zaman - interval ''24 hours'''),
    jsonb_build_array('kitap_imza_hedef', 'p.olusturma <= c.zaman - interval ''72 hours''', 'p.olusturma <= c.zaman - interval ''24 hours'''),
    jsonb_build_array('pdk_s', 'when ''kidem_gun'' then 3', 'when ''kidem_gun'' then 1'),
    jsonb_build_array('uyari', 'then format(''Hesabın en az %s günlük olmalı.'', a.min_hesap_gun) end',
      'then format(''Hesabın en az %s saatlik olmalı. Hakkın açılış zamanı: %s.'', a.min_hesap_gun * 24,
         to_char((p.olusturma + make_interval(days => a.min_hesap_gun)) at time zone ''Europe/Istanbul'', ''DD.MM.YYYY HH24:MI'')) end'),
    jsonb_build_array('oy_uyari', 'en az %s saat önce açılmış olmalı.''', 'en az %s saat önce açılmış olmalı. Hesabın sandık açılışından önce bu süreyi doldurmadığı için bu seçimde oy kullanamazsın; sonraki seçimlerde kullanabilirsin.'''),
    jsonb_build_array('pdk_aday_uygun', 'then ''Aday olmak için hesabın en az '' || oyun.pdk_s(''kidem_gun'') || '' günlük olmalı.''', 'then ''Aday olmak için hesabın en az '' || (oyun.pdk_s(''kidem_gun'') * 24)::int || '' saatlik olmalı.'''),
    jsonb_build_array('pdk_aday_uygun', 'then ''Aday olmak için en az '' || oyun.pdk_s(''kidem_gun'') || '' gündür partinin üyesi olmalısın.''', 'then ''Aday olmak için en az '' || (oyun.pdk_s(''kidem_gun'') * 24)::int || '' saattir partinin üyesi olmalısın.'''),
    jsonb_build_array('yedek_getir', 'join oyun.profiller pr on pr.id = a.user_id and pr.parti_id = p_parti
', 'join oyun.profiller pr on pr.id = a.user_id and pr.parti_id = p_parti and not coalesce(pr.yasakli, false) and not oyun.pasif_mi(pr.son_gorulme, p_zaman) /*PASIF_YEDEK*/
'),
    jsonb_build_array('yo_soru_cevap', 'kisa := ''Başvuru günlerinde Gündem › Sandık''''ta seçimin kartında başvuru düğmesi çıkar. Şartların: Menü › Profilim › Seçmen kartım.'';',
      'kisa := ''Başvuru günlerinde Gündem › Sandık''''ta seçimin kartında başvuru düğmesi çıkar. Hesabının 24 saatlik olması yeter; şartların: Menü › Profilim › Seçmen kartım.'';')
  );
begin
  for e in select * from jsonb_array_elements(degisim) loop
    for r in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = e->>0 loop
      d := pg_get_functiondef(r.oid);
      if strpos(d, e->>1) > 0 and strpos(d, e->>2) = 0 then
        insert into bakim.fonksiyon_yedek_20261210(ad, tanim) values (e->>0, d);
        execute replace(d, e->>1, e->>2);
      end if;
    end loop;
  end loop;
end $$;

-- ───────────── Pasif oyuncu ─────────────
create or replace function oyun.pasif_mi(p_son timestamptz, t timestamptz default null)
returns boolean language sql stable set search_path to '' as $$
  select p_son is null or p_son < coalesce(t, oyun.simdi()) - make_interval(days => coalesce((select a.pasif_gun from oyun.ayarlar a where a.id = 1), 7))
$$;

create or replace function oyun.oyuncu_pasif(u uuid, t timestamptz default null)
returns boolean language sql stable set search_path to '' as $$
  select coalesce((select oyun.pasif_mi(p.son_gorulme, t) from oyun.profiller p where p.id = u), true)
$$;

create table if not exists oyun.pasif_aday_islem (
  secim_id bigint primary key,
  zaman timestamptz not null default now(),
  dusen integer not null default 0
);
alter table oyun.pasif_aday_islem enable row level security;

create or replace function oyun.pasif_aday_ayikla()
returns integer language plpgsql security definer set search_path to '' as $$
declare
  t timestamptz := oyun.simdi(); s record; r record; n int; top int := 0; v_ad text; v_tur text; gun int;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.pasif_aday_ayikla')) then return 0; end if;
  gun := coalesce((select a.pasif_gun from oyun.ayarlar a where a.id = 1), 7);
  for s in
    select x.* from oyun.secimler x
     where x.durum = 'bekliyor'
       and x.tur in ('mv', 'mv_on', 'mv_ara', 'cb', 'cb_on', 'bel', 'bel_on', 'kurultay')
       and t < x.oy_bas
       and t >= x.oy_bas - case when x.tur in ('mv', 'cb', 'bel') then interval '24 hours' else interval '2 hours' end
       and not exists (select 1 from oyun.pasif_aday_islem i where i.secim_id = x.id)
     order by x.oy_bas limit 20
  loop
    n := 0;
    v_tur := oyun.yp_tur_ad(s.tur);
    for r in
      select a.*, pa.gb as parti_gb
        from oyun.adaylar a
        join oyun.profiller pr on pr.id = a.user_id
        left join oyun.partiler pa on pa.id = a.parti_id
       where (a.secim_id = s.id
              or (s.tur = 'mv' and a.secim_id in (select o.id from oyun.secimler o where o.tur = 'mv_on' and o.donem = s.donem)))
         and oyun.pasif_mi(pr.son_gorulme, t)
         and not coalesce(pr.yonetici, false)
       for update of a
    loop
      begin
        select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) into v_ad from oyun.profiller pr where pr.id = r.user_id;
        insert into oyun.gb_mv_cb_iptal_arsivi(aday_id, user_id, secim_id, aday_json, tanitim_json, sebep, iptal_zamani)
        values (r.id, r.user_id, r.secim_id,
                (select to_jsonb(a) from oyun.adaylar a where a.id = r.id),
                (select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb) from oyun.parti_aday_tanitim x where x.aday_id = r.id),
                format('Pasif aday: %s gündür oyuna girmedi', gun), t)
        on conflict (aday_id) do update set aday_json = excluded.aday_json, tanitim_json = excluded.tanitim_json,
                                            sebep = excluded.sebep, iptal_zamani = excluded.iptal_zamani;
        if s.tur = 'cb' and r.parti_id is not null then
          delete from oyun.cb_kararlar k where k.donem = s.donem and k.parti_id = r.parti_id and k.aday = r.user_id and k.yontem in ('kendisi', 'baskasi');
        end if;
        delete from oyun.adaylar a where a.id = r.id;
        perform oyun.bildir(r.user_id, format('%s gündür oyuna girmediğin için %s adaylığın düştü. Oyuna döndüğünde sonraki seçimlerde yeniden aday olabilirsin.', gun, v_tur), t);
        if r.parti_gb is not null and r.parti_gb <> r.user_id then
          perform oyun.bildir(r.parti_gb, format('%s, %s gündür oyuna girmediği için %s adaylığından düştü. Listede boşalan sırayı süre içinde doldurabilirsin.', v_ad, gun, v_tur), t);
        end if;
        n := n + 1;
      exception when others then
        perform oyun.tick_hata_yaz('pasif_aday_ayikla #' || s.id || '/' || r.id, sqlerrm, null);
      end;
    end loop;
    insert into oyun.pasif_aday_islem(secim_id, zaman, dusen) values (s.id, t, n) on conflict (secim_id) do nothing;
    if n > 0 then
      perform oyun.olay('secim', format('%s: %s gündür oyuna girmeyen %s aday listeden düştü.', v_tur, gun, n), null, null, t);
    end if;
    top := top + n;
  end loop;
  return top;
end $$;
revoke all on function oyun.pasif_aday_ayikla() from public, anon, authenticated;

-- ───────────── Milletvekili devamsızlığı (Anayasa m.84) ─────────────
create index if not exists kanun_oylari_vekil_zaman on oyun.kanun_oylari (vekil, zaman);
create index if not exists gk_oy_user_zaman on oyun.gk_oy (user_id, zaman);
create index if not exists meclis_yoklama_user_gun on oyun.meclis_yoklama (user_id, gun);
create index if not exists gk_salonda_user on oyun.gk_salonda (user_id, birlesim_id);

create table if not exists oyun.mv_devamsizlik (
  id bigserial primary key,
  user_id uuid not null,
  makam_id bigint not null,
  il_id smallint,
  parti_id bigint,
  gunler date[] not null default '{}',
  acilis timestamptz not null,
  asama text not null default 'savunma',
  savunma_bit timestamptz,
  gk_deneme integer not null default 0,
  oylama_id bigint,
  sayim jsonb not null default '{}'::jsonb,
  sonuc text,
  karar_at timestamptz,
  constraint mv_devamsizlik_asama_check check (asama in ('savunma', 'genel_kurul', 'dondu', 'dustu', 'reddedildi', 'gecersiz'))
);
create index if not exists mv_devamsizlik_acik on oyun.mv_devamsizlik (asama) where asama in ('savunma', 'genel_kurul');
create index if not exists mv_devamsizlik_user on oyun.mv_devamsizlik (user_id, acilis desc);
alter table oyun.mv_devamsizlik enable row level security;

create table if not exists oyun.mv_devamsizlik_uyari (
  user_id uuid not null,
  makam_id bigint not null,
  pencere date not null,
  esik integer not null,
  zaman timestamptz not null default now(),
  primary key (user_id, makam_id, pencere, esik)
);
alter table oyun.mv_devamsizlik_uyari enable row level security;

create or replace function oyun.mv_gun_katildi(u uuid, b_id bigint, g date)
returns boolean language sql stable set search_path to '' as $$
  select exists (select 1 from oyun.meclis_yoklama y where y.gun = g and y.user_id = u)
      or exists (select 1 from oyun.gk_salonda s where s.birlesim_id = b_id and s.user_id = u and s.vekil)
      or exists (select 1 from oyun.gk_oy o join oyun.gk_oylama ol on ol.id = o.oylama_id where ol.birlesim_id = b_id and o.user_id = u)
      or exists (select 1 from oyun.kanun_oylari k where k.vekil = u
                   and k.zaman >= (g::timestamp at time zone 'Europe/Istanbul')
                   and k.zaman <  ((g + 1)::timestamp at time zone 'Europe/Istanbul'))
$$;

create or replace function oyun.mv_meclise_dondu(u uuid, since timestamptz)
returns boolean language sql stable set search_path to '' as $$
  select exists (select 1 from oyun.meclis_yoklama y where y.user_id = u and y.zaman >= since)
      or exists (select 1 from oyun.gk_salonda s where s.user_id = u and s.vekil and s.son >= since)
      or exists (select 1 from oyun.gk_oy o where o.user_id = u and o.zaman >= since)
      or exists (select 1 from oyun.kanun_oylari k where k.vekil = u and k.zaman >= since)
$$;

create or replace function oyun.mv_devamsiz_gunler(u uuid, p_makam bigint, t timestamptz default null)
returns date[] language sql stable set search_path to '' as $$
  with ayar as (select a.devamsizlik_bas from oyun.ayarlar a where a.id = 1),
  m as (select mk.* from oyun.makamlar mk where mk.id = p_makam),
  bas as (
    select greatest(
      (select devamsizlik_bas from ayar),
      ((select m.bas from m) at time zone 'Europe/Istanbul')::date,
      ((coalesce(t, oyun.simdi()) at time zone 'Europe/Istanbul')::date - 29),
      coalesce((select ((d.acilis at time zone 'Europe/Istanbul')::date + 1) from oyun.mv_devamsizlik d
                 where d.user_id = u order by d.acilis desc limit 1), date '2000-01-01')
    ) g),
  gunler as (
    select b.gun, bool_or(oyun.mv_gun_katildi(u, b.id, b.gun)) katildi
      from oyun.gk_birlesim b
     where b.gun >= (select g from bas)
       and b.durum in ('kapandi', 'toplanamadi')
       and b.acilis is not null
       and b.acilis >= (select m.bas from m)
     group by b.gun)
  select coalesce(array_agg(gun order by gun) filter (where not katildi), '{}'::date[]) from gunler
$$;
revoke all on function oyun.mv_devamsiz_gunler(uuid, bigint, timestamptz) from public, anon;
grant execute on function oyun.mv_devamsiz_gunler(uuid, bigint, timestamptz) to authenticated;

create or replace function oyun.mv_devamsizlik_dusur(p_id bigint, t timestamptz, p_gerekce text)
returns void language plpgsql security definer set search_path to '' as $$
declare d oyun.mv_devamsizlik; v_ad text; v_il text;
begin
  select * into d from oyun.mv_devamsizlik where id = p_id for update;
  if d.id is null or d.asama not in ('savunma', 'genel_kurul') then return; end if;
  if not exists (select 1 from oyun.makamlar m where m.id = d.makam_id and m.bit is null) then
    update oyun.mv_devamsizlik set asama = 'gecersiz', karar_at = t, sonuc = 'Vekillik zaten sona ermişti.' where id = d.id;
    return;
  end if;
  select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) into v_ad from oyun.profiller pr where pr.id = d.user_id;
  select ad into v_il from oyun.iller where id = d.il_id;
  update oyun.mv_devamsizlik set asama = 'dustu', karar_at = t, sonuc = p_gerekce where id = d.id;
  perform oyun.makam_bitir(m.id, t, 'devamsizlik') from oyun.makamlar m
    where m.user_id = d.user_id and m.bit is null and m.tur in ('bskv', 'grup_bskv');
  perform oyun.makam_bitir(d.makam_id, t, 'devamsizlik');
  perform oyun.bildir(d.user_id, format('Meclis çalışmalarına bir ay içinde %s birleşim günü katılmadığın için %s milletvekilliğin düştü (Anayasa m.84). %s',
    cardinality(d.gunler), coalesce(v_il, ''), p_gerekce), t);
  perform oyun.push_kisiye_tur(d.user_id, 'kisisel', 'kisisel', 'Milletvekilliğin düştü',
    format('Devamsızlık nedeniyle %s milletvekilliğin düştü (Anayasa m.84).', coalesce(v_il, '')), jsonb_build_object('ekran', 'meclis'));
  perform oyun.olay('meclis', format('%s milletvekili %s, devamsızlık nedeniyle milletvekilliğini kaybetti (Anayasa m.84). Sandalyeye listedeki sıradaki aktif aday geçer.',
    coalesce(v_il, ''), v_ad), d.il_id, d.parti_id, t);
  if d.parti_id is not null then
    perform oyun.bildir(pa.gb, format('Partinin %s milletvekili %s devamsızlık nedeniyle vekilliğini kaybetti.', coalesce(v_il, ''), v_ad), t)
      from oyun.partiler pa where pa.id = d.parti_id and pa.gb is not null and pa.gb <> d.user_id;
  end if;
end $$;
revoke all on function oyun.mv_devamsizlik_dusur(bigint, timestamptz, text) from public, anon, authenticated;

create or replace function oyun.mv_devamsizlik_tick()
returns integer language plpgsql security definer set search_path to '' as $$
declare
  t timestamptz := oyun.simdi(); a oyun.ayarlar; d record; r record; g date[]; n int := 0; v_ad text; v_il text; pen date; kalan int;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.mv_devamsizlik_tick')) then return 0; end if;
  select * into a from oyun.ayarlar where id = 1;
  if (t at time zone 'Europe/Istanbul')::date < a.devamsizlik_bas then return 0; end if;

  -- 1) Açık dosyalar: vekil döndüyse dosya kapanır; savunma süresi bitenler Genel Kurul'a gider
  for d in select * from oyun.mv_devamsizlik where asama in ('savunma', 'genel_kurul') order by id limit 300 loop
    begin
      if not exists (select 1 from oyun.makamlar m where m.id = d.makam_id and m.bit is null) then
        update oyun.mv_devamsizlik set asama = 'gecersiz', karar_at = t, sonuc = 'Vekillik başka bir nedenle sona erdi.' where id = d.id;
      elsif oyun.mv_meclise_dondu(d.user_id, d.acilis) then
        update oyun.mv_devamsizlik set asama = 'dondu', karar_at = t, sonuc = 'Milletvekili Meclis çalışmalarına döndü; dosya kapatıldı.' where id = d.id;
        perform oyun.bildir(d.user_id, 'Meclis çalışmalarına döndüğün için devamsızlık dosyan kapatıldı. Vekilliğin devam ediyor.', t);
      elsif d.asama = 'genel_kurul' and t >= d.savunma_bit + interval '96 hours' and not exists (select 1 from oyun.gk_oylama o where o.id = d.oylama_id and o.durum = 'acik') then /*DIVAN_YEDEK*/
        perform oyun.mv_devamsizlik_dusur(d.id, t, 'Genel Kurul dört gün içinde karar veremedi; Başkanlık Divanı tespiti kesinleşti.');
      elsif d.asama = 'savunma' and t >= d.savunma_bit then
        update oyun.mv_devamsizlik set asama = 'genel_kurul' where id = d.id;
        select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) into v_ad from oyun.profiller pr where pr.id = d.user_id;
        select ad into v_il from oyun.iller where id = d.il_id;
        perform oyun.bildir(d.user_id, 'Süre içinde Meclis''e dönmediğin için devamsızlık dosyan Genel Kurul gündemine alındı. Oylamadan önce Genel Kurul''a katılır ya da bir yasa oylamasında oy kullanırsan dosya kapanır.', t);
        perform oyun.push_kisiye_tur(d.user_id, 'kisisel', 'kisisel', 'Vekilliğin Genel Kurul''da oylanacak',
          'Devamsızlık dosyan Genel Kurul gündeminde. Oylamadan önce Meclis''e dönersen dosya kapanır.', jsonb_build_object('ekran', 'meclis'));
        perform oyun.olay('meclis', format('%s milletvekili %s hakkındaki devamsızlık dosyası Genel Kurul gündemine alındı (Anayasa m.84).', coalesce(v_il, ''), v_ad), d.il_id, d.parti_id, t);
      end if;
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('mv_devamsizlik #' || d.id, sqlerrm, null);
    end;
  end loop;

  -- 2) Görevdeki vekiller: devamsız gün sayısı
  for r in
    select m.id makam_id, m.user_id, m.il_id, m.parti_id from oyun.makamlar m
     where m.tur = 'mv' and m.bit is null
       and not exists (select 1 from oyun.mv_devamsizlik x where x.user_id = m.user_id and x.asama in ('savunma', 'genel_kurul'))
  loop
    begin
      g := oyun.mv_devamsiz_gunler(r.user_id, r.makam_id, t);
      if cardinality(g) >= a.devamsizlik_esik then
        insert into oyun.mv_devamsizlik(user_id, makam_id, il_id, parti_id, gunler, acilis, asama, savunma_bit)
        values (r.user_id, r.makam_id, r.il_id, r.parti_id, g, t, 'savunma', t + make_interval(hours => a.devamsizlik_savunma_saat));
        select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) into v_ad from oyun.profiller pr where pr.id = r.user_id;
        select ad into v_il from oyun.iller where id = r.il_id;
        perform oyun.bildir(r.user_id, format('Başkanlık Divanı: Son bir ay içinde %s birleşim gününe katılmadın (%s). Anayasa m.84 uyarınca devamsızlık dosyan açıldı. %s saat içinde Genel Kurul''a katılır ya da bir yasa oylamasında oy kullanırsan dosyan kapanır; katılmazsan Genel Kurul vekilliğinin düşmesini oylar.',
          cardinality(g), array_to_string(array(select to_char(x, 'DD.MM') from unnest(g) x), ', '), a.devamsizlik_savunma_saat), t);
        perform oyun.push_kisiye_tur(r.user_id, 'kisisel', 'kisisel', 'Devamsızlık dosyan açıldı',
          format('%s birleşime katılmadın. %s saat içinde Meclis''e dönmezsen vekilliğin oylanacak.', cardinality(g), a.devamsizlik_savunma_saat), jsonb_build_object('ekran', 'meclis'));
        perform oyun.bildir(pa.gb, format('Partinin %s milletvekili %s hakkında devamsızlık dosyası açıldı (%s birleşim günü katılmadı).', coalesce(v_il, ''), v_ad, cardinality(g)), t)
          from oyun.partiler pa where pa.id = r.parti_id and pa.gb is not null and pa.gb <> r.user_id;
        perform oyun.olay('meclis', format('Başkanlık Divanı, %s milletvekili %s hakkında devamsızlık tespiti yaptı (%s birleşim günü). Vekilin %s saat savunma süresi var.',
          coalesce(v_il, ''), v_ad, cardinality(g), a.devamsizlik_savunma_saat), r.il_id, r.parti_id, t);
        n := n + 1;
      elsif cardinality(g) >= greatest(1, a.devamsizlik_esik - 2) then
        pen := g[1];
        kalan := a.devamsizlik_esik - cardinality(g);
        insert into oyun.mv_devamsizlik_uyari(user_id, makam_id, pencere, esik) values (r.user_id, r.makam_id, pen, cardinality(g))
          on conflict do nothing;
        if found then
          perform oyun.bildir(r.user_id, format('Meclis devamsızlık uyarısı: Son bir ay içinde %s birleşim gününe katılmadın. %s gün daha katılmazsan Anayasa m.84 uyarınca devamsızlık dosyan açılır. Genel Kurul her akşam 21.00''de toplanır; yasa oylamalarında oy kullanman da katılım sayılır.',
            cardinality(g), kalan), t);
          perform oyun.push_kisiye_tur(r.user_id, 'kisisel', 'kisisel', 'Meclis devamsızlık uyarısı',
            format('%s birleşime katılmadın. %s gün daha katılmazsan devamsızlık dosyan açılır.', cardinality(g), kalan), jsonb_build_object('ekran', 'meclis'));
        end if;
      end if;
    exception when others then perform oyun.tick_hata_yaz('mv_devamsizlik_vekil ' || r.user_id, sqlerrm, null);
    end;
  end loop;
  return n;
end $$;
revoke all on function oyun.mv_devamsizlik_tick() from public, anon, authenticated;

-- Genel Kurul: toplu işaret oylaması
alter table oyun.gk_gundem drop constraint if exists gk_gundem_tur_check;
alter table oyun.gk_gundem add constraint gk_gundem_tur_check check (tur = any (array['yemin','sunus','gundem_disi','grup_onerisi','genel_gorusme_on','genel_gorusme','kanun','kanun_oylama','serbest','devamsizlik']));
alter table oyun.gk_oylama drop constraint if exists gk_oylama_konu_check;
alter table oyun.gk_oylama add constraint gk_oylama_konu_check check (konu = any (array['grup_onerisi','genel_gorusme','uzatma','kapali_oturum','disiplin','devamsizlik']));

create or replace function oyun.mv_devamsizlik_madde(b oyun.gk_birlesim, g oyun.gk_gundem, t timestamptz)
returns void language plpgsql security definer set search_path to '' as $$
declare liste text; n int;
begin
  update oyun.mv_devamsizlik d set asama = 'dondu', karar_at = t, sonuc = 'Milletvekili Meclis çalışmalarına döndü; dosya kapatıldı.'
   where d.asama = 'genel_kurul' and oyun.mv_meclise_dondu(d.user_id, d.acilis);
  select count(*), string_agg(format('%s (%s, %s gün)', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), coalesce(i.ad, '-'), cardinality(d.gunler)), '; ' order by i.ad, pr.kad)
    into n, liste
    from oyun.mv_devamsizlik d join oyun.profiller pr on pr.id = d.user_id left join oyun.iller i on i.id = d.il_id
   where d.asama = 'genel_kurul';
  if coalesce(n, 0) = 0 then
    perform oyun.gk_baskan(b.id, 'Devamsızlık dosyası bulunan milletvekillerimiz Meclis çalışmalarına dönmüştür; bu madde düşmüştür.', null, t);
    perform oyun.gk_madde_bitir(b.id, g.id, t);
    return;
  end if;
  perform oyun.gk_baskan(b.id, format('Başkanlık Divanınca, bir ay içinde toplam %s ve daha fazla birleşim gününe özürsüz katılmadığı tespit edilen %s milletvekilinin durumu Anayasanın 84''üncü maddesi uyarınca Genel Kurulun bilgisine sunulmuştur.',
    (select devamsizlik_esik from oyun.ayarlar where id = 1), n), null, t);
  perform oyun.gk_yaz(b.id, 'sistem', null, format('Devamsızlık cetveli: %s', left(liste, 3500)), jsonb_build_object('devamsizlik', n), null, null, t);
  perform oyun.gk_baskan(b.id, 'Bu milletvekillerinin milletvekilliğinin düşmesini birazdan oylarınıza sunacağım. Oylamadan önce Genel Kurula katılan milletvekilinin dosyası kapanır.', null, t);
end $$;

create or replace function oyun.mv_devamsizlik_oylama_ac(p_b bigint, p_g bigint, t timestamptz)
returns bigint language plpgsql security definer set search_path to '' as $$
declare n int; v_oy bigint;
begin
  update oyun.mv_devamsizlik d set asama = 'dondu', karar_at = t, sonuc = 'Milletvekili Meclis çalışmalarına döndü; dosya kapatıldı.'
   where d.asama = 'genel_kurul' and oyun.mv_meclise_dondu(d.user_id, d.acilis);
  select count(*) into n from oyun.mv_devamsizlik where asama = 'genel_kurul';
  if n = 0 then
    perform oyun.gk_baskan(p_b, 'Devamsızlık dosyası kalmamıştır; madde düşmüştür.', null, t);
    perform oyun.gk_madde_bitir(p_b, p_g, t);
    return null;
  end if;
  v_oy := oyun.gk_oylama_ac(p_b, 'devamsizlik', null, format('Devamsızlık nedeniyle %s milletvekilinin milletvekilliğinin düşmesini (Anayasa m.84)', n), null, t);
  update oyun.mv_devamsizlik set oylama_id = v_oy where asama = 'genel_kurul';
  return v_oy;
end $$;

create or replace function oyun.mv_devamsizlik_oylama_sonuc(p_o bigint, a int, r int, c int, t timestamptz)
returns void language plpgsql security definer set search_path to '' as $$
declare s oyun.ayarlar; d record; top int := a + r + c; v_kabul boolean;
begin
  select * into s from oyun.ayarlar where id = 1;
  v_kabul := a > top / 2.0;
  for d in select * from oyun.mv_devamsizlik where oylama_id = p_o and asama = 'genel_kurul' for update loop
    update oyun.mv_devamsizlik set sayim = sayim || jsonb_build_object('oylama_' || p_o, jsonb_build_object('kabul', a, 'ret', r, 'cekimser', c)) where id = d.id;
    if oyun.mv_meclise_dondu(d.user_id, d.acilis) then
      update oyun.mv_devamsizlik set asama = 'dondu', karar_at = t, sonuc = 'Milletvekili oylamadan önce Meclis çalışmalarına döndü; dosya kapatıldı.' where id = d.id;
    elsif top >= s.devamsizlik_gk_min and v_kabul then
      perform oyun.mv_devamsizlik_dusur(d.id, t, format('Genel Kurul kararı: %s kabul, %s ret, %s çekimser.', a, r, c));
    elsif top >= s.devamsizlik_gk_min then
      update oyun.mv_devamsizlik set asama = 'reddedildi', karar_at = t, sonuc = format('Genel Kurul vekilliğin düşmesini kabul etmedi (%s kabul, %s ret, %s çekimser).', a, r, c) where id = d.id;
      perform oyun.bildir(d.user_id, format('Genel Kurul devamsızlık nedeniyle vekilliğinin düşmesini kabul etmedi (%s kabul, %s ret). Vekilliğin sürüyor; Meclis çalışmalarına katılmaya devam et.', a, r), t);
    else
      update oyun.mv_devamsizlik set gk_deneme = gk_deneme + 1, oylama_id = null where id = d.id;
      if d.gk_deneme + 1 >= s.devamsizlik_gk_deneme then
        perform oyun.mv_devamsizlik_dusur(d.id, t, format('Genel Kurul %s birleşimde karar için yeterli katılıma ulaşamadı; Başkanlık Divanı tespiti kesinleşti.', s.devamsizlik_gk_deneme));
      end if;
    end if;
  end loop;
end $$;

revoke all on function oyun.mv_devamsizlik_madde(oyun.gk_birlesim, oyun.gk_gundem, timestamptz) from public, anon, authenticated;
revoke all on function oyun.mv_devamsizlik_oylama_ac(bigint, bigint, timestamptz) from public, anon, authenticated;
revoke all on function oyun.mv_devamsizlik_oylama_sonuc(bigint, int, int, int, timestamptz) from public, anon, authenticated;

do $$
declare d text; e jsonb; r record;
  degisim jsonb := jsonb_build_array(
    jsonb_build_array('gk_gundem_kur',
      '  for r in select k.id, k.no, k.baslik from oyun.kanunlar k where k.durum = ''gorusmede''',
      '  /*DEVAMSIZLIK_GUNDEM*/ if exists (select 1 from oyun.mv_devamsizlik d where d.asama = ''genel_kurul'') then
    perform oyun.gk_madde_ekle(b.id, ''devamsizlik'', null, format(''Devamsızlık nedeniyle milletvekilliğinin düşmesi (Anayasa m.84) — %s dosya'', (select count(*) from oyun.mv_devamsizlik d where d.asama = ''genel_kurul'')), false);
  end if;
  for r in select k.id, k.no, k.baslik from oyun.kanunlar k where k.durum = ''gorusmede''', 'DEVAMSIZLIK_GUNDEM'),
    jsonb_build_array('gk_madde_baslat',
      '  elsif g.tur = ''kanun_oylama'' then',
      '  elsif g.tur = ''devamsizlik'' then /*DEVAMSIZLIK_MADDE*/
    perform oyun.mv_devamsizlik_madde(b, g, t);
  elsif g.tur = ''kanun_oylama'' then', 'DEVAMSIZLIK_MADDE'),
    jsonb_build_array('gk_ilerlet',
      'if g.tur in (''grup_onerisi'', ''genel_gorusme_on'') and not exists (select 1 from oyun.gk_oylama x where x.gundem_id = g.id) then',
      'if g.tur in (''grup_onerisi'', ''genel_gorusme_on'', ''devamsizlik'') and not exists (select 1 from oyun.gk_oylama x where x.gundem_id = g.id) then', '''genel_gorusme_on'', ''devamsizlik'''),
    jsonb_build_array('gk_ilerlet',
      'v_oy := oyun.gk_oylama_ac(b.id, ''genel_gorusme'', g.ref_id, ''Genel görüşme açılıp açılmamasını'', null, t);',
      'if g.tur = ''devamsizlik'' then v_oy := oyun.mv_devamsizlik_oylama_ac(b.id, g.id, t); /*DEVAMSIZLIK_OYLAMA*/
                    else v_oy := oyun.gk_oylama_ac(b.id, ''genel_gorusme'', g.ref_id, ''Genel görüşme açılıp açılmamasını'', null, t); end if;', 'DEVAMSIZLIK_OYLAMA'),
    jsonb_build_array('gk_oylama_sonuc',
      '  elsif o.konu = ''disiplin'' then',
      '  elsif o.konu = ''devamsizlik'' then /*DEVAMSIZLIK_SONUC*/
    perform oyun.mv_devamsizlik_oylama_sonuc(o.id, a, r, c, t);
  elsif o.konu = ''disiplin'' then', 'DEVAMSIZLIK_SONUC'),
    jsonb_build_array('gk_oylama_sonuc',
      'if o.konu in (''grup_onerisi'', ''genel_gorusme'') and o.gundem_id is not null then',
      'if o.konu in (''grup_onerisi'', ''genel_gorusme'', ''devamsizlik'') and o.gundem_id is not null then', '''genel_gorusme'', ''devamsizlik'') and o.gundem_id')
  );
begin
  for e in select * from jsonb_array_elements(degisim) loop
    for r in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = e->>0 loop
      d := pg_get_functiondef(r.oid);
      if strpos(d, e->>1) > 0 and strpos(d, e->>3) = 0 then
        insert into bakim.fonksiyon_yedek_20261210(ad, tanim) values (e->>0, d);
        execute replace(d, e->>1, e->>2);
      end if;
    end loop;
  end loop;
end $$;

-- ───────────── Parti ekranları: aktif üye, pasif işaret ─────────────
do $$
declare d text; f text;
begin
  foreach f in array array['public.partiler()', 'public.parti_detay(bigint)'] loop
    d := pg_get_functiondef(f::regprocedure);
    if strpos(d, 'AKTIF_UYE') = 0 and strpos(d, '''uye'',(select count(*) from oyun.profiller where parti_id=pa.id),') > 0 then
      d := replace(d, '''uye'',(select count(*) from oyun.profiller where parti_id=pa.id),',
        '''uye'',(select count(*) from oyun.profiller where parti_id=pa.id),
    ''aktif_uye'',(select count(*) from oyun.profiller x where x.parti_id=pa.id and not coalesce(x.yasakli,false) and not oyun.pasif_mi(x.son_gorulme)), /*AKTIF_UYE*/');
      if f = 'public.parti_detay(bigint)' then
        d := replace(d, '''kad'',pr.kad,''il'',i.ad,', '''kad'',pr.kad,''il'',i.ad,''pasif'',oyun.pasif_mi(pr.son_gorulme),');
      end if;
      execute d;
    end if;
  end loop;
  d := pg_get_functiondef('public.oyuncu_kart(text)'::regprocedure);
  if strpos(d, 'PASIF_KART') = 0 and strpos(d, '''borclu'', oyun.takipte(h.id),') > 0 then
    execute replace(d, '''borclu'', oyun.takipte(h.id),', '''borclu'', oyun.takipte(h.id), ''pasif'', oyun.pasif_mi(h.son_gorulme), /*PASIF_KART*/');
  end if;
end $$;

-- ───────────── İl başkanı ─────────────
do $$
declare d text := pg_get_functiondef('public.il_baskan_gorevden_al(integer,text)'::regprocedure);
  eski text := '  if char_length(btrim(coalesce(p_gerekce,''''))) < enaz then';
  yeni text := '  /*PASIF_IL_BASKANI*/
  h := oyun.il_baskani(pa.id,p_il::smallint);
  if h is not null and oyun.oyuncu_pasif(h, t) and char_length(btrim(coalesce(p_gerekce,''''))) < enaz then
    p_gerekce := format(''%s gündür oyuna girmiyor (pasif)'', coalesce((select a.pasif_gun from oyun.ayarlar a where a.id = 1), 7));
  end if;
  if char_length(btrim(coalesce(p_gerekce,''''))) < enaz then';
begin
  if strpos(d, 'PASIF_IL_BASKANI') = 0 and strpos(d, eski) > 0 then execute replace(d, eski, yeni); end if;
end $$;

create table if not exists oyun.pasif_il_baskani_bildirim (
  parti_id bigint not null,
  gun date not null,
  primary key (parti_id, gun)
);
alter table oyun.pasif_il_baskani_bildirim enable row level security;

create or replace function oyun.pasif_il_baskani_tick()
returns integer language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; a oyun.ayarlar;
  pa record; r record; liste text; n int := 0; alici uuid;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.pasif_il_baskani_tick')) then return 0; end if;
  select * into a from oyun.ayarlar where id = 1;

  -- 1) Uzun süre girmeyen il başkanının görevi düşer
  for r in
    select g.parti_id, g.il_id, g.user_id, pr.son_gorulme, i.ad il_ad, coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, p.gb
      from oyun.parti_teskilat_gorev g join oyun.profiller pr on pr.id = g.user_id
      join oyun.partiler p on p.id = g.parti_id and not coalesce(p.kapali, false)
      join oyun.iller i on i.id = g.il_id
     where g.aktif and (pr.son_gorulme is null or pr.son_gorulme < t - make_interval(days => a.il_baskan_pasif_dusme_gun))
       and t >= a.pasif_dusme_bas /*GECIS_SURESI: duyurudan sonra oyunculara dönme süresi*/
     limit 200
  loop
    begin
      perform oyun.il_baskan_yaz(r.parti_id, r.il_id::smallint, null, null, null, r.gb, format('pasif: %s gün oyuna girmedi', a.il_baskan_pasif_dusme_gun));
      perform oyun.bildir(r.user_id, format('%s gündür oyuna girmediğin için %s il başkanlığı görevin kendiliğinden sona erdi.', a.il_baskan_pasif_dusme_gun, r.il_ad), t);
      if r.gb is not null then
        perform oyun.bildir(r.gb, format('%s il başkanı %s, %s gündür oyuna girmediği için görevden düştü. Teşkilat ekranından yeni il başkanı atayabilirsin.', r.il_ad, r.ad, a.il_baskan_pasif_dusme_gun), t);
      end if;
      if oyun.il_yontem(r.parti_id) <> 'atama' and r.gb is not null then
        begin perform oyun.il_kongre_ac_ic(r.parti_id, r.il_id::smallint, 'olaganustu', r.gb); exception when others then null; end;
      end if;
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('pasif_il_baskani ' || r.parti_id || '/' || r.il_id, sqlerrm, null);
    end;
  end loop;

  -- 2) Günlük liste: pasif il başkanları
  for pa in
    select p.id, p.gb from oyun.partiler p
     where not coalesce(p.kapali, false)
       and not exists (select 1 from oyun.pasif_il_baskani_bildirim b where b.parti_id = p.id and b.gun = bugun)
       and exists (select 1 from oyun.parti_teskilat_gorev g join oyun.profiller pr on pr.id = g.user_id
                    where g.parti_id = p.id and g.aktif and oyun.pasif_mi(pr.son_gorulme, t))
  loop
    select count(*), string_agg(i.ad, ', ' order by i.ad) into n, liste
      from oyun.parti_teskilat_gorev g join oyun.profiller pr on pr.id = g.user_id join oyun.iller i on i.id = g.il_id
     where g.parti_id = pa.id and g.aktif and oyun.pasif_mi(pr.son_gorulme, t);
    insert into oyun.pasif_il_baskani_bildirim(parti_id, gun) values (pa.id, bugun) on conflict do nothing;
    for alici in
      select pa.gb where pa.gb is not null
      union select y.user_id from oyun.parti_gby y where y.parti_id = pa.id and y.user_id is not null and oyun.gby_yetkili(y.user_id, pa.id, 'teskilat')
    loop
      perform oyun.bildir(alici, format('Teşkilat uyarısı: %s ilde il başkanı %s gündür oyuna girmiyor (%s). Teşkilat ekranından gerekçe yazmadan görevden alıp yerine geçici il başkanı atayabilirsin; %s gün girmeyenin görevi kendiliğinden düşer.',
        n, a.pasif_gun, left(liste, 600), a.il_baskan_pasif_dusme_gun), t);
    end loop;
  end loop;
  return n;
end $$;
revoke all on function oyun.pasif_il_baskani_tick() from public, anon, authenticated;

-- ───────────── Geri çağırma bildirimleri ─────────────
create table if not exists oyun.geri_cagir (
  user_id uuid not null,
  asama smallint not null,
  son_gorulme timestamptz not null,
  zaman timestamptz not null default now(),
  primary key (user_id, asama, son_gorulme)
);
alter table oyun.geri_cagir enable row level security;

create or replace function oyun.geri_cagir_tick()
returns integer language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); r record; n int := 0; bas text; govde text; v_asama smallint; gun int;
  mv boolean; ilb text; aday text; acik_dosya boolean;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.geri_cagir_tick')) then return 0; end if;
  if not oyun.push_acik() then return 0; end if;
  gun := coalesce((select a.pasif_gun from oyun.ayarlar a where a.id = 1), 7);
  for r in
    select pr.id, pr.son_gorulme,
           case when pr.son_gorulme < t - make_interval(days => gun - 1) then 3
                when pr.son_gorulme < t - interval '4 days' then 2 else 1 end::smallint asama
      from oyun.profiller pr
     where not coalesce(pr.yasakli, false) and not coalesce(pr.yonetici, false)
       and pr.son_gorulme < t - interval '2 days'
       and pr.son_gorulme >= t - make_interval(days => gun)
       and exists (select 1 from oyun.cihazlar c where c.user_id = pr.id)
     order by pr.son_gorulme desc
     limit 600
  loop
    v_asama := r.asama;
    continue when exists (select 1 from oyun.geri_cagir g where g.user_id = r.id and g.asama = v_asama and g.son_gorulme = r.son_gorulme);
    mv := exists (select 1 from oyun.makamlar m where m.user_id = r.id and m.tur = 'mv' and m.bit is null);
    acik_dosya := exists (select 1 from oyun.mv_devamsizlik d where d.user_id = r.id and d.asama in ('savunma', 'genel_kurul'));
    select i.ad into ilb from oyun.parti_teskilat_gorev g join oyun.iller i on i.id = g.il_id where g.user_id = r.id and g.aktif limit 1;
    select oyun.yp_tur_ad(s.tur) into aday from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
     where a.user_id = r.id and s.durum = 'bekliyor' order by s.oy_bas limit 1;
    if acik_dosya then
      bas := 'Vekilliğin Genel Kurul''da oylanacak';
      govde := 'Devamsızlık dosyan açık. Meclis''e dönersen dosya kapanır; dönmezsen vekilliğin düşebilir.';
    elsif v_asama = 3 then
      bas := 'Yarın pasif oyuncu sayılacaksın';
      govde := case when mv then 'Bugün oyuna gir: pasif oyuncu yedek vekil olamaz, adaylığı düşer. Genel Kurul her akşam 21.00''de.'
                    when aday is not null then format('%s adaylığın, 7 gündür girmeyen adaylar listeden düştüğü için risk altında. Bugün oyuna gir.', aday)
                    when ilb is not null then format('%s il başkanlığın: pasif il başkanı gerekçesiz görevden alınabilir. Bugün oyuna gir.', ilb)
                    else 'Bugün oyuna gir: pasif oyuncular aday listelerinden düşer ve partisinde aktif üye sayılmaz.' end;
    elsif mv then
      bas := 'Meclis seni bekliyor';
      govde := 'Genel Kurul her akşam 21.00''de toplanır. Bir ayda 5 birleşime katılmayan vekilin vekilliği oylanır (Anayasa m.84).';
    elsif aday is not null then
      bas := 'Adaylığın sürüyor';
      govde := format('%s adaylığın için seçmenlerin seni bekliyor. 7 gün girmeyen adaylar listeden düşer.', aday);
    elsif ilb is not null then
      bas := 'İl teşkilatın seni bekliyor';
      govde := format('%s il başkanı olarak teşkilatın senden haber bekliyor.', ilb);
    elsif v_asama = 1 then
      bas := 'Türkiye gündemi seni bekliyor';
      govde := 'Maaşın ve günlük ek iş hakların seni bekliyor. Gir, gündemi yakala.';
    else
      continue;
    end if;
    insert into oyun.geri_cagir(user_id, asama, son_gorulme, zaman) values (r.id, v_asama, r.son_gorulme, t) on conflict do nothing;
    perform oyun.push_kisiye_tur(r.id, 'kisisel', 'kisisel', bas, govde, jsonb_build_object('ekran', 'gundem', 'tur', 'geri_cagir'));
    n := n + 1;
  end loop;
  delete from oyun.geri_cagir where zaman < t - interval '30 days';
  return n;
end $$;
revoke all on function oyun.geri_cagir_tick() from public, anon, authenticated;

-- ───────────── Zamanlayıcı ─────────────
-- pasif_il_baskani ve geri_cagir, oyunculara duyuru yapılınca açılır (canlıda Ercan'ın onayıyla).
insert into oyun.zamanlayici_adim(adim, sira, periyot_dk, ofset_dk, aktif, komut) values
  ('pasif_aday_ayikla', 9, 5, 1, true, 'select oyun.pasif_aday_ayikla()'),
  ('mv_devamsizlik', 132, 30, 12, true, 'select oyun.mv_devamsizlik_tick()'),
  ('pasif_il_baskani', 122, 60, 41, false, 'select oyun.pasif_il_baskani_tick()'),
  ('geri_cagir', 202, 60, 33, false, 'select oyun.geri_cagir_tick()')
on conflict (adim) do update set komut = excluded.komut;
