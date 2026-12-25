-- 25.12.2026 · MAKAM GÖREVLERİ (Ercan: "oyundaki tüm makamlara yeni bir sürü görevler getir, hükümet kabinesindekilere de hazineye para getirecek yeni görevler… en basit makama dahi")
-- 1) GELİR İCRAATLARI: her bakanlığa Hazine'ye para getiren icraatlar (oyun.icraatlar; ad "Gelir: …").
-- 2) MAKAM GÖREVLERİ: resmi_program_tur kataloğuna yeni görevler + daha önce görevi olmayan 11 makam (Meclis başkanvekili, grup başkanvekili, Yüksek Mahkeme
--    üyesi, Merkez Bankası başkanı, Hükûmet ve Cumhurbaşkanlığı sözcüsü, parti sözcüsü, kol başkanı, disiplin kurulu üyesi, dernek ve sendika başkanı).
-- 3) MASANDAKİ DOSYA: her makam sahibine günde en çok bir olay; üç yol, bir sonuç. Kapalı kurulur: update oyun.makam_dosya_ayar set acik = true;
-- Bu dosya elle düzenlenmez: içerik gelistirici/icerik altındaki listelerden üretilir (build/makam_gorev_uret.py).

-- ================================================================ 1. GELİR İCRAATLARI
insert into oyun.icraatlar (kod, bakanlik, ad, aciklama, maliyet, bekleme_saat, il_gerekli, etki)
select v.* from (values
--@GELIR@
) v(kod, bakanlik, ad, aciklama, maliyet, bekleme_saat, il_gerekli, etki)
where exists (select 1 from oyun.bakanliklar b where b.kod = v.bakanlik)
on conflict (kod) do update set ad = excluded.ad, aciklama = excluded.aciklama, maliyet = excluded.maliyet, bekleme_saat = excluded.bekleme_saat, il_gerekli = excluded.il_gerekli, etki = excluded.etki;
-- Görevlerden Hazine'ye giren para "Bakanlık icraatlarından gelir" kaleminde görünsün (gider yine 'program').
update oyun.hazine_kaynak set giris = 'icraat_gelir' where fonk = 'resmi_program_yap' and giris is distinct from 'icraat_gelir';

-- ================================================================ 2. MAKAM GÖREVLERİ
insert into oyun.resmi_program_tur (kod, makam, kategori, ad, aciklama, sira, bekleme_saat, kaynak, maliyet, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, secenekler, metin_ipucu, ek) values
--@GOREV@
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira, bekleme_saat = excluded.bekleme_saat,
  kaynak = excluded.kaynak, maliyet = excluded.maliyet, il_mod = excluded.il_mod, katilim_saat = excluded.katilim_saat, etki = excluded.etki, il_etki = excluded.il_etki,
  kidem_yapan = excluded.kidem_yapan, kidem_katilim = excluded.kidem_katilim, metin_ipucu = excluded.metin_ipucu, ek = excluded.ek;

-- Yeni makamlar: tek kişinin (u) ya da herkesin (u boş) makamları. rp_makamlar'a eklenir; Masandaki Dosya da bunu kullanır.
create or replace function oyun.ek_makamlar(u uuid default null) returns table(user_id uuid, makam text, il_id smallint, bakanlik text, unvan text)
language sql stable security definer set search_path to '' as $f$
  select m.user_id, m.tur, null::smallint, null::text, 'TBMM Başkanvekili' from oyun.makamlar m where m.bit is null and m.tur = 'bskv' and (u is null or m.user_id = u)
  union all select m.user_id, m.tur, null, null, coalesce(pa.kisa || ' ', '') || 'Grup Başkanvekili' from oyun.makamlar m left join oyun.partiler pa on pa.id = m.parti_id
     where m.bit is null and m.tur = 'grup_bskv' and (u is null or m.user_id = u)
  union all select y.user_id, 'ym_uye', null, null, 'Yüksek Mahkeme Üyesi' from oyun.mahkeme_uye y where y.user_id is not null and (u is null or y.user_id = u)
  union all select b.baskan, 'tcmb_bsk', null, null, 'Merkez Bankası Başkanı' from oyun.merkez_bankasi b where b.id = 1 and b.baskan is not null and (u is null or b.baskan = u)
  union all select m.user_id, case m.tur when 'cb_sozcu' then 'cb_sozcu' else 'hk_sozcu' end, null, null, case m.tur when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcüsü' else 'Hükûmet Sözcüsü' end
     from oyun.makamlar m where m.bit is null and m.tur in ('cb_sozcu', 'hukumet_sozcu') and (u is null or m.user_id = u)
  union all select s.user_id, 'parti_sozcu', null, s.parti_id::text, pa.kisa || ' Parti Sözcüsü' from oyun.parti_sozcu s join oyun.partiler pa on pa.id = s.parti_id and not pa.kapali
     join oyun.profiller p on p.id = s.user_id and p.parti_id = s.parti_id where u is null or s.user_id = u
  union all select k.baskan, 'kol_bsk', null, k.parti_id::text, pa.kisa || ' ' || oyun.kol_ad(k.tur) || ' Başkanı' from oyun.parti_kol k join oyun.partiler pa on pa.id = k.parti_id and not pa.kapali
     join oyun.profiller p on p.id = k.baskan and p.parti_id = k.parti_id where k.baskan is not null and (u is null or k.baskan = u)
  union all select d.user_id, 'pdk_uye', null, d.parti_id::text, pa.kisa || ' Disiplin Kurulu Üyesi' from oyun.pdk_uye d join oyun.partiler pa on pa.id = d.parti_id and not pa.kapali
     join oyun.profiller p on p.id = d.user_id and p.parti_id = d.parti_id where d.bit is null and d.tur = 'asil' and (u is null or d.user_id = u)
  union all (select distinct on (d.baskan) d.baskan, 'dernek_bsk', d.merkez_il::smallint, d.id::text, d.ad || ' Başkanı' from oyun.dernekler d
     where d.baskan is not null and not coalesce(d.kapali, false) and (u is null or d.baskan = u) order by d.baskan, d.kurulus, d.id)
  union all (select distinct on (s.baskan) s.baskan, 'sendika_bsk', null::smallint, s.id::text, s.ad || ' Başkanı' from oyun.sendika s
     where s.baskan is not null and not coalesce(s.kapali, false) and (u is null or s.baskan = u) order by s.baskan, s.kurulus, s.id)
$f$;
-- Bütün makam sahipleri tek sorguda (zamanlayıcı kişi kişi rp_makamlar çağırmasın).
create or replace function oyun.makam_sahipleri() returns table(user_id uuid, makam text, il_id smallint, bakanlik text)
language sql stable security definer set search_path to '' as $f$
  select m.user_id, m.tur, m.il_id, m.bakanlik from oyun.makamlar m where m.bit is null and m.tur in ('cb', 'cb_yardimcisi', 'bakan', 'tbmm', 'mv', 'bel', 'elci')
  union all select a.hedef, 'vali', a.il_id::smallint, null from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.hedef is not null and (a.bitis is null or a.bitis > oyun.simdi())
  union all select y.user_id, y.tur || '_yrd', y.il_id, y.bakanlik from oyun.makam_yardimci y where y.bitis is null and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)
  union all select pa.gb, 'gb', null, pa.id::text from oyun.partiler pa join oyun.profiller p on p.id = pa.gb and p.parti_id = pa.id where not pa.kapali
  union all select g.user_id, 'gby', null, g.parti_id::text from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id and not pa.kapali join oyun.profiller p on p.id = g.user_id and p.parti_id = g.parti_id
  union all select i.user_id, 'il_bsk', i.il_id, i.parti_id::text from oyun.il_baskanlik i join oyun.partiler pa on pa.id = i.parti_id and not pa.kapali join oyun.profiller p on p.id = i.user_id and p.parti_id = i.parti_id where i.aktif
  union all select o.baskan, 'oda_bsk', nullif(o.il_id, 0)::smallint, o.il_id::text from oyun.oda o where o.baskan is not null
  union all select b.u, 'baro_bsk', null, null from (select oyun.baro_baskan() u) b where b.u is not null
  union all select e.user_id, e.makam, e.il_id, e.bakanlik from oyun.ek_makamlar(null) e
$f$;

do $y$
declare d text;
begin
  -- rp_makamlar: yeni makamlar sona eklenir
  d := pg_get_functiondef('oyun.rp_makamlar(uuid)'::regprocedure);
  if position('MK_YENI' in d) = 0 then
    d := regexp_replace(d, '\s*\$function\$\s*$', chr(10) || '  union all /*MK_YENI*/ select e.makam, e.il_id, e.bakanlik, e.unvan from oyun.ek_makamlar(u) e where u is not null' || chr(10) || '$function$');
    execute d;
  end if;
  -- resmi_program_yap: küçük (sessiz) görevler Akış'ı doldurmasın; devlet makamı olmayanlar Resmî Gazete'ye düşmesin
  d := pg_get_functiondef('public.resmi_program_yap(text, integer, text, text)'::regprocedure);
  if position('MK_SESSIZ' in d) = 0 then
    if position('  perform oyun.olay(''makam'', ozet, il, p.parti_id, t);' in d) = 0 or position('''oda_bsk'', ''baro_bsk'') /*MG_GAZETE*/' in d) = 0 then raise exception 'resmi_program_yap: yama yeri yok'; end if;
    d := replace(d, '  perform oyun.olay(''makam'', ozet, il, p.parti_id, t);', '  if not coalesce((k.ek->>''sessiz'')::boolean, false) then /*MK_SESSIZ*/ perform oyun.olay(''makam'', ozet, il, p.parti_id, t); end if;');
    d := replace(d, '''oda_bsk'', ''baro_bsk'') /*MG_GAZETE*/', '''oda_bsk'', ''baro_bsk'', ''kol_bsk'', ''pdk_uye'', ''parti_sozcu'', ''dernek_bsk'', ''sendika_bsk'') and not coalesce((k.ek->>''sessiz'')::boolean, false) /*MG_GAZETE*/');
    execute d;
  end if;
  -- panel: makam sırası + protokol akışında sessiz görevler görünmez
  d := pg_get_functiondef('oyun.resmi_program_panel_asil()'::regprocedure);
  if position('MK_PANEL' in d) = 0 then
    if position('''oda_bsk'',''baro_bsk''], r.makam)' in d) = 0 or position('(select * from oyun.resmi_program order by zaman desc limit 30) x' in d) = 0 then raise exception 'resmi_program_panel_asil: yama yeri yok'; end if;
    d := replace(d, '''oda_bsk'',''baro_bsk''], r.makam)', '''oda_bsk'',''baro_bsk'',''tcmb_bsk'',''ym_uye'',''bskv'',''grup_bskv'',''cb_sozcu'',''hk_sozcu'',''parti_sozcu'',''kol_bsk'',''pdk_uye'',''dernek_bsk'',''sendika_bsk''] /*MK_PANEL*/, r.makam)');
    d := replace(d, '(select * from oyun.resmi_program order by zaman desc limit 30) x',
      '(select z.* from oyun.resmi_program z where not exists (select 1 from oyun.resmi_program_tur kt where kt.kod = z.kod and coalesce((kt.ek->>''sessiz'')::boolean, false)) order by z.zaman desc limit 30) x');
    execute d;
  end if;
  -- parti makamları: rapor, kitle ve bekleme kuralları kol başkanı, sözcü ve disiplin üyesini de tanısın
  d := pg_get_functiondef('oyun.rp_ek_once_tg()'::regprocedure);
  if position('''kol_bsk''' in d) = 0 then
    if position('(''gb'', ''gby'', ''il_bsk'')' in d) = 0 then raise exception 'rp_ek_once_tg: yama yeri yok'; end if;
    execute replace(d, '(''gb'', ''gby'', ''il_bsk'')', '(''gb'', ''gby'', ''il_bsk'', ''kol_bsk'', ''pdk_uye'', ''parti_sozcu'')');
  end if;
  d := pg_get_functiondef('oyun.rp_ek_sonra_tg()'::regprocedure);
  if position('''kol_bsk''' in d) = 0 then
    if position('(''gb'', ''gby'', ''il_bsk'')' in d) = 0 then raise exception 'rp_ek_sonra_tg: yama yeri yok'; end if;
    execute replace(d, '(''gb'', ''gby'', ''il_bsk'')', '(''gb'', ''gby'', ''il_bsk'', ''kol_bsk'', ''pdk_uye'', ''parti_sozcu'')');
  end if;
end $y$;

-- Belediyeye gelir getiren görevler: ek.bel_gelir × ilin günlük geliri; kasa 60 günlük geliri aşamaz (14.11 kuralı).
create or replace function oyun.rp_bel_gelir_tg() returns trigger language plpgsql security definer set search_path to '' as $f$
declare x numeric; g numeric;
begin
  select nullif(k.ek->>'bel_gelir', '')::numeric into x from oyun.resmi_program_tur k where k.kod = new.kod;
  if x is null or x <= 0 or new.il_id is null then return null; end if;
  -- Aynı şehirde aynı gelir görevi, kişi değişse de bekleme süresi dolmadan ikinci kez para getirmez.
  if exists (select 1 from oyun.resmi_program p join oyun.resmi_program_tur k on k.kod = p.kod where p.kod = new.kod and p.il_id = new.il_id and p.id <> new.id and p.zaman > new.zaman - make_interval(hours => k.bekleme_saat)) then return null; end if;
  g := oyun.il_gunluk_gelir((select mv from oyun.iller where id = new.il_id)) * (select endeks from oyun.ulke where id = 1);
  update oyun.il_durum set kasa = greatest(kasa, least(kasa + round(x * g, 4), 60 * g)) where il_id = new.il_id and kasa < 60 * g;
  if not found then perform oyun.bildir(new.user_id, 'Belediye kasası zaten dolu (60 günlük gelirden fazla), bu yüzden bu görev kasaya para eklemedi. Kasadaki parayı şehre harcarsan sonraki gelirler yeniden birikir.', new.zaman); end if;
  return null;
end $f$;
drop trigger if exists rp_bel_gelir on oyun.resmi_program;
create trigger rp_bel_gelir after insert on oyun.resmi_program for each row execute function oyun.rp_bel_gelir_tg();

-- Hazine'ye gelir getiren görev, makam el değiştirse de süresi dolmadan ikinci kez yapılamaz.
create or replace function oyun.rp_hazine_gelir_tg() returns trigger language plpgsql security definer set search_path to '' as $f$
declare k oyun.resmi_program_tur; son timestamptz;
begin
  select * into k from oyun.resmi_program_tur where kod = new.kod;
  if coalesce((k.etki->>'hazine')::numeric, 0) <= 0 then return new; end if;
  select max(p.zaman) into son from oyun.resmi_program p where p.kod = new.kod and p.bakanlik is not distinct from new.bakanlik and p.il_id is not distinct from new.il_id;
  if son is not null and son + make_interval(hours => k.bekleme_saat) > new.zaman then
    raise exception 'Bu görev bu makamda yakın zamanda yapıldı; % tarihinden sonra yeniden yapılabilir.', to_char((son + make_interval(hours => k.bekleme_saat)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  return new;
end $f$;
drop trigger if exists rp_hazine_gelir on oyun.resmi_program;
create trigger rp_hazine_gelir before insert on oyun.resmi_program for each row execute function oyun.rp_hazine_gelir_tg();
create index if not exists resmi_program_kod_zaman on oyun.resmi_program (kod, zaman desc);

-- ================================================================ 3. MASANDAKİ DOSYA
create table if not exists oyun.makam_dosya_ayar (id boolean primary key default true check (id), acik boolean not null default false, sure_saat int not null default 24, ara_saat int not null default 20,
  parti int not null default 60, hazine_gunluk_tavan numeric not null default 6);
insert into oyun.makam_dosya_ayar default values on conflict do nothing;
create table if not exists oyun.makam_dosya_katalog (kod text primary key, makamlar text[] not null, bakanlik text, kosul text not null default 'hepsi' check (kosul in ('hepsi', 'komsu', 'gergin')), baslik text not null, metin text not null, secenek jsonb not null);
create table if not exists oyun.makam_dosya (id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, makam text not null, il_id smallint, bakanlik text, kod text not null,
  zaman timestamptz not null, bitis timestamptz not null, secim int, iyi boolean, etki jsonb, cevap timestamptz, kapandi boolean not null default false);
create index if not exists makam_dosya_user on oyun.makam_dosya (user_id, zaman desc);
create unique index if not exists makam_dosya_tek_acik on oyun.makam_dosya (user_id) where not kapandi;
create index if not exists makam_dosya_cevap on oyun.makam_dosya (cevap) where cevap is not null;
alter table oyun.makam_dosya_ayar enable row level security; alter table oyun.makam_dosya_katalog enable row level security; alter table oyun.makam_dosya enable row level security;
revoke all on oyun.makam_dosya_ayar, oyun.makam_dosya_katalog, oyun.makam_dosya from public, anon, authenticated;
-- Dosya para ya da kıdem vermez (Ercan'ın elçilik kararı, 25.12); ödülü karne, unvan ve ülkeye/ile etkisidir.
insert into oyun.makam_dosya_katalog (kod, makamlar, bakanlik, kosul, baslik, metin, secenek) values
--@DOSYA@
on conflict (kod) do update set makamlar = excluded.makamlar, bakanlik = excluded.bakanlik, kosul = excluded.kosul, baslik = excluded.baslik, metin = excluded.metin, secenek = excluded.secenek;

create or replace function oyun.makam_dosya_karne(u uuid) returns jsonb language sql stable set search_path to '' as $f$
  with s as (select count(*) filter (where d.secim is not null)::int cevap, count(*) filter (where d.iyi)::int iyi, count(*) filter (where d.kapandi and d.secim is null)::int cevapsiz from oyun.makam_dosya d where d.user_id = u)
  select jsonb_build_object('cevap', cevap, 'iyi', iyi, 'cevapsiz', cevapsiz,
    'unvan', case when iyi >= 60 then 'Duayen' when iyi >= 25 then 'Usta Yönetici' when iyi >= 8 then 'Deneyimli Yönetici' when cevap >= 1 then 'Çaylak Yönetici' end,
    'sonraki', case when iyi >= 60 then null when iyi >= 25 then jsonb_build_object('ad', 'Duayen', 'kalan', 60 - iyi) when iyi >= 8 then jsonb_build_object('ad', 'Usta Yönetici', 'kalan', 25 - iyi)
               else jsonb_build_object('ad', 'Deneyimli Yönetici', 'kalan', 8 - iyi) end) from s
$f$;
-- Büyükelçide ülkeyle güven şansı ±10 puan oynatır; diğer makamlarda katalogdaki oran geçerlidir.
create or replace function oyun.makam_dosya_sans(p int, p_makam text, p_bakanlik text) returns numeric language sql stable set search_path to '' as $f$
  select case when p_makam = 'elci' then greatest(10, least(95, p + greatest(-10, least(10, (coalesce((select guven from oyun.dunya_ulke where kod = p_bakanlik), 50) - 50) / 3)))) else p end::numeric $f$;

create or replace function oyun.makam_dosya_tick() returns integer language plpgsql security definer set search_path to '' as $f$
declare a oyun.makam_dosya_ayar; t timestamptz := oyun.simdi(); r record; k oyun.makam_dosya_katalog; n int := 0; yer text;
begin
  select * into a from oyun.makam_dosya_ayar where id;
  if not coalesce(a.acik, false) then return 0; end if;
  -- Süresi dolan dosya cezasız kapanır; yalnız büyükelçide ülkeyle güven 0,5 puan düşer.
  for r in update oyun.makam_dosya d set kapandi = true where not d.kapandi and d.bitis <= t returning d.makam, d.bakanlik loop
    if r.makam = 'elci' then update oyun.dunya_ulke set guven = oyun.sinir(guven - 0.5, 0, 100) where kod = r.bakanlik; end if;
  end loop;
  if extract(hour from t at time zone 'Europe/Istanbul') not between 9 and 21 then return 0; end if;
  for r in
    with s as materialized (select * from oyun.makam_sahipleri()),
    uy as (select s.* from s join oyun.profiller p on p.id = s.user_id
            where not coalesce(p.yasakli, false) and p.son_gorulme > t - interval '36 hours'
              and not exists (select 1 from oyun.makam_dosya d where d.user_id = s.user_id and (not d.kapandi or d.zaman > t - make_interval(hours => a.ara_saat))))
    select distinct on (uy.user_id) uy.* from uy order by uy.user_id, random()   -- birden çok makamı olana her gün birinden
    limit greatest(1, a.parti)
  loop
    begin
      -- Kişiye hiç gelmemiş, yoksa en eski gelmiş dosya; yalnız bu makama özgü olanlar biraz öncelikli.
      select c.* into k from oyun.makam_dosya_katalog c
        left join (select d.kod, max(d.zaman) son from oyun.makam_dosya d where d.user_id = r.user_id group by d.kod) g on g.kod = c.kod
        left join oyun.dunya_ulke u on r.makam = 'elci' and u.kod = r.bakanlik
       where r.makam = any(c.makamlar) and (c.bakanlik is null or c.bakanlik = r.bakanlik)
         and (c.kosul = 'hepsi' or (c.kosul = 'komsu' and u.komsu) or (c.kosul = 'gergin' and u.gerilim >= 14))
       order by (g.son is not null), date_trunc('week', g.son), random() * (case when cardinality(c.makamlar) <= 6 then 0.6 else 1 end) limit 1;
      if k.kod is null then continue; end if;
      insert into oyun.makam_dosya (user_id, makam, il_id, bakanlik, kod, zaman, bitis) values (r.user_id, r.makam, r.il_id, r.bakanlik, k.kod, t, t + make_interval(hours => a.sure_saat)) on conflict do nothing;
      if not found then continue; end if;
      perform oyun.bildir(r.user_id, format('📁 Masanda yeni bir dosya var: "%s". Kararını vermek için %s saatin var. Görev Masası ekranını aç.', k.baslik, a.sure_saat), t);
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('makam_dosya', sqlerrm, r.user_id::text);
    end;
  end loop;
  return n;
end $f$;

create or replace function public.makam_dosyam() returns jsonb language plpgsql stable security definer set search_path to '' as $f$
declare u uuid := auth.uid(); d oyun.makam_dosya; k oyun.makam_dosya_katalog;
begin
  if u is null or not coalesce((select acik from oyun.makam_dosya_ayar where id), false) then return jsonb_build_object('acik', false); end if;
  select * into d from oyun.makam_dosya where user_id = u and not kapandi and bitis > oyun.simdi() limit 1;
  if d.id is not null then select * into k from oyun.makam_dosya_katalog where kod = d.kod; end if;
  if d.id is null and not exists (select 1 from oyun.rp_makamlar(u) r where r.makam <> 'asgari_kom') and not exists (select 1 from oyun.makam_dosya x where x.user_id = u) then return jsonb_build_object('acik', false); end if;
  return jsonb_build_object('acik', true, 'karne', oyun.makam_dosya_karne(u),
    'dosya', case when d.id is not null then jsonb_build_object('id', d.id, 'makam', d.makam, 'unvan', (select r.unvan from oyun.rp_makamlar(u) r where r.makam = d.makam and r.bakanlik is not distinct from d.bakanlik and r.il_id is not distinct from d.il_id limit 1),
      'baslik', k.baslik, 'metin', k.metin, 'bitis', d.bitis,
      'secenekler', (select jsonb_agg(jsonb_build_object('m', x.v->>'m', 'risk', case when oyun.makam_dosya_sans((x.v->>'p')::int, d.makam, d.bakanlik) >= 78 then 'güvenli' when oyun.makam_dosya_sans((x.v->>'p')::int, d.makam, d.bakanlik) >= 60 then 'dengeli' else 'riskli' end) order by x.n)
                       from jsonb_array_elements(k.secenek) with ordinality x(v, n))) end,
    'gecmis', (select coalesce(jsonb_agg(jsonb_build_object('baslik', c.baslik, 'zaman', z.zaman, 'iyi', z.iyi, 'secim', c.secenek->(z.secim - 1)->>'m',
        'sonuc', c.secenek->(z.secim - 1)->>(case when z.iyi then 'im' else 'km' end), 'etki', z.etki) order by z.zaman desc), '[]'::jsonb)
      from (select * from oyun.makam_dosya where user_id = u and kapandi order by zaman desc limit 5) z join oyun.makam_dosya_katalog c on c.kod = z.kod));
end $f$;

create or replace function public.makam_dosya_cevap(p_id bigint, p_secim integer) returns jsonb language plpgsql security definer set search_path to '' as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); a oyun.makam_dosya_ayar; d oyun.makam_dosya; k oyun.makam_dosya_katalog; w oyun.dunya_ulke; o jsonb; v_iyi boolean; e jsonb; son text; r record; h numeric; bugun numeric;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  select * into a from oyun.makam_dosya_ayar where id;
  if not coalesce(a.acik, false) then raise exception 'Bu özellik şu an kapalı.'; end if;
  if coalesce((select yasakli from oyun.profiller where id = u), true) then raise exception 'Bu işlemi yapamazsın.'; end if;
  select * into d from oyun.makam_dosya where id = p_id and user_id = u for update;
  if d.id is null then raise exception 'Dosya bulunamadı.'; end if;
  if d.kapandi then raise exception 'Bu dosya kapanmış.'; end if;
  if d.bitis <= t then raise exception 'Bu dosyanın süresi doldu.'; end if;
  select * into r from oyun.rp_makamlar(u) x where x.makam = d.makam and x.bakanlik is not distinct from d.bakanlik and x.il_id is not distinct from d.il_id limit 1;
  if r.makam is null then update oyun.makam_dosya set kapandi = true where id = d.id; return jsonb_build_object('kapandi', true, 'karne', oyun.makam_dosya_karne(u)); end if;
  select * into k from oyun.makam_dosya_katalog where kod = d.kod;
  o := k.secenek->(p_secim - 1);
  if p_secim is null or p_secim < 1 or o is null then raise exception 'Bir seçenek seçmelisin.'; end if;
  v_iyi := random() * 100 < oyun.makam_dosya_sans((o->>'p')::int, d.makam, d.bakanlik);
  e := coalesce(case when v_iyi then o->'ie' else o->'ke' end, '{}'::jsonb);
  son := case when v_iyi then o->>'im' else o->>'km' end;
  -- Hazine: bütün dosyalardan bir günde girecek para sınırlı (hazine_gunluk_tavan, milyar ₺).
  h := coalesce((e->>'hazine')::numeric, 0);
  if h > 0 then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('makam_dosya_hazine'));
    select coalesce(sum(greatest(0, (z.etki->>'hazine')::numeric)), 0) into bugun from oyun.makam_dosya z where z.cevap >= (date_trunc('day', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul') and z.etki ? 'hazine';
    h := least(h, greatest(0, a.hazine_gunluk_tavan - bugun));
    e := case when h > 0 then jsonb_set(e, '{hazine}', to_jsonb(h)) else e - 'hazine' end;
  end if;
  if h <> 0 then perform oyun.hazine_kaydet(case when h > 0 then 'icraat_gelir' else 'program' end, h, r.unvan || ' · ' || k.baslik); end if;
  if (e - 'hazine') ?| array['memnuniyet', 'buyume', 'enflasyon', 'issizlik'] and d.makam <> 'elci' then perform oyun.etki_uygula(e - 'hazine', null::smallint); end if;
  if d.il_id is not null and e ?| array['il_memnuniyet', 'il_gelisim'] then
    update oyun.il_durum set memnuniyet = oyun.sinir(memnuniyet + coalesce((e->>'il_memnuniyet')::numeric, 0), 0, 100), gelisim = oyun.sinir(gelisim + coalesce((e->>'il_gelisim')::numeric, 0), 0, 100) where il_id = d.il_id;
  end if;
  if d.makam = 'elci' then
    update oyun.dunya_ulke set iliski = oyun.sinir(iliski + coalesce((e->>'iliski')::numeric, 0), -100, 100), guven = oyun.sinir(guven + coalesce((e->>'guven')::numeric, 0), 0, 100),
           gerilim = oyun.sinir(gerilim + coalesce((e->>'gerilim')::numeric, 0), 0, 100), ticaret = oyun.sinir(ticaret + coalesce((e->>'ticaret')::numeric, 0), 0, 100) where kod = d.bakanlik returning * into w;
  end if;
  update oyun.makam_dosya set secim = p_secim, iyi = v_iyi, etki = e, cevap = t, kapandi = true where id = d.id;
  -- Dikkat çeken sonuçlar herkese görünür: elçilikte dünya haberi, üst makamlarda Akış.
  if d.makam = 'elci' and abs(coalesce((e->>'iliski')::numeric, 0)) >= 1.5 then
    perform oyun.dunya_haber_ekle(d.bakanlik, 'elci', format('%s Büyükelçiliği: %s', w.ad, k.baslik), format('Büyükelçi %s karar verdi: %s. %s', oyun.kad(u), o->>'m', son), e);
  elsif d.makam in ('cb', 'cb_yardimcisi', 'bakan', 'tbmm', 'vali', 'bel', 'tcmb_bsk') then
    perform oyun.olay('makam', format('📁 %s %s · %s: %s. %s', r.unvan, oyun.kad(u), k.baslik, o->>'m', son), d.il_id, null, t);
  end if;
  return jsonb_build_object('iyi', v_iyi, 'sonuc', son, 'etki', e, 'karne', oyun.makam_dosya_karne(u));
end $f$;

-- Gündem kartı: hafif özet (kurum_anket_ozet) içinde "dosya"
do $y$
declare d text := pg_get_functiondef('public.kurum_anket_ozet()'::regprocedure);
begin
  if position('MK_DOSYA' in d) > 0 then return; end if;
  if position('''kriz'', oyun.km_ozet(u, t) /*KM_GUNDEM*/' in d) = 0 then raise exception 'kurum_anket_ozet: yama yeri yok'; end if;
  execute replace(d, '''kriz'', oyun.km_ozet(u, t) /*KM_GUNDEM*/', '''kriz'', oyun.km_ozet(u, t) /*KM_GUNDEM*/, ''dosya'' /*MK_DOSYA*/, (select jsonb_build_object(''baslik'', c.baslik, ''bitis'', x.bitis) from oyun.makam_dosya x join oyun.makam_dosya_katalog c on c.kod = x.kod where x.user_id = u and not x.kapandi and x.bitis > t and (select ay.acik from oyun.makam_dosya_ayar ay where ay.id) limit 1)');
end $y$;

revoke all on function oyun.ek_makamlar(uuid), oyun.makam_sahipleri(), oyun.makam_dosya_karne(uuid), oyun.makam_dosya_sans(int, text, text), oyun.makam_dosya_tick(), oyun.rp_bel_gelir_tg(), oyun.rp_hazine_gelir_tg() from public, anon, authenticated;
revoke all on function public.makam_dosyam(), public.makam_dosya_cevap(bigint, integer) from public, anon;
grant execute on function public.makam_dosyam(), public.makam_dosya_cevap(bigint, integer) to authenticated;
insert into oyun.zamanlayici_adim (adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('makam_dosya', 'select oyun.makam_dosya_tick()', 10, 3, 145, true) on conflict (adim) do nothing;
