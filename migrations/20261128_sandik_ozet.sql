-- 2026-11-28 · SANDIK — bütün seçimler tek panelde (Ercan: "Sandık diye bir buton; panel açılıp orada
-- rahatlıkla oy kullanılabilsin, seçim takvimi ve gerekli bilgiler orada olsun. Bunu diğer seçimlerde de
-- olacak şekilde ayarla.")
--
-- Genel / yerel / parti içi takvim seçimleri (oyun.secimler) zaten public.durum() → takvim ile istemcide.
-- Bu RPC, oyuncuyu ilgilendiren DİĞER seçimleri tek çağrıda, tek biçimde verir:
--   il_kongre  · partinin il kongresi (il başkanı seçimi)
--   pdk        · parti Disiplin Kurulu seçimi
--   oda        · ticaret odası / odalar birliği başkanlık seçimi (şirket başına 1 oy)
--   dernek     · üyesi olunan derneklerin genel kurulu
--   baro       · Türkiye Barosu başkanlık seçimi
--   meclis     · TBMM Başkanlığı ve Meclis grubu seçimleri (yalnız milletvekillerine)
--   referandum · halk oylaması
--
-- Yayın ölçeği: salt okunur (STABLE), hiçbir şey yazmaz, tick çalıştırmaz; her bölüm oyuncunun kendi
-- parti / il / şirket / dernek anahtarıyla dizinden okur. Bölümler hata yalıtımlıdır: bir modülün tablosu
-- değişirse yalnız o bölüm boş döner, panel açılmaya devam eder.
-- Oy verme kuralları DEĞİŞMEZ: oy yine her seçimin kendi RPC'siyle (oy_ver, il_kongre_oy, pdk_secim_oy,
-- oda_oy_ver, sos_dernek_oyla, baro_oy_ver, meclis_oy, referandum_oy) ve kendi sunucu denetimiyle verilir.
-- Eski uygulama sürümleri etkilenmez (yeni ad; mevcut hiçbir RPC değişmedi).

create or replace function public.sandik_ozet()
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  u uuid := auth.uid();
  p oyun.profiller;
  t timestamptz := oyun.simdi();
  liste jsonb := '[]'::jsonb;
  x jsonb;
  v_vekil boolean := false;
  v_mv_parti bigint;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  select * into p from oyun.profiller where id = u;
  if p.id is null then return jsonb_build_object('simdi', t, 'liste', liste); end if;

  -- 1) Partinin il kongresi (oyuncunun kendi ilinde)
  if p.parti_id is not null then
    begin
      select coalesce(jsonb_agg(jsonb_build_object(
          'kaynak', 'il_kongre', 'id', k.id,
          'baslik', coalesce((select ad from oyun.iller where id = k.il_id), '') || ' İl Kongresi',
          'kurum', coalesce((select kisa from oyun.partiler where id = k.parti_id), 'Parti') || ' · il başkanı seçimi',
          'asama', case when t < k.aday_bit then 'aday' else 'oy' end,
          'aday_bit', k.aday_bit, 'oy_bas', k.aday_bit, 'oy_bit', k.oy_bit,
          'oy_hakki', oyun.il_kongre_secmen_mi(k, u),
          'engel', case when not oyun.il_kongre_secmen_mi(k, u)
                        then 'Kongre açılmadan önce bu ilde partiye üye ve kayıtlı olanlar oy kullanabilir.' end,
          'oy_verdim', exists (select 1 from oyun.il_kongre_oy o where o.kongre_id = k.id and o.secmen = u),
          'adayim', exists (select 1 from oyun.il_kongre_aday a where a.kongre_id = k.id and a.user_id = u and not a.cekildi),
          'aday_sayisi', (select count(*) from oyun.il_kongre_aday a where a.kongre_id = k.id and not a.cekildi),
          'parti_id', k.parti_id, 'il_id', k.il_id) order by k.oy_bit), '[]'::jsonb)
        into x
        from oyun.il_kongre k
       where k.parti_id = p.parti_id and k.il_id = p.il_id and k.durum in ('aday', 'oy') and k.oy_bit > t;
      liste := liste || x;
    exception when others then null; end;

    -- 2) Parti Disiplin Kurulu seçimi
    begin
      select coalesce(jsonb_agg(jsonb_build_object(
          'kaynak', 'pdk', 'id', s.id,
          'baslik', 'Disiplin Kurulu Seçimi',
          'kurum', coalesce((select kisa from oyun.partiler where id = s.parti_id), 'Parti') || ' · parti içi kurul',
          'asama', case when s.durum = 'aday' and t < s.aday_bit then 'aday' else 'oy' end,
          'aday_bit', s.aday_bit, 'oy_bas', s.aday_bit, 'oy_bit', s.oy_bit,
          'oy_hakki', oyun.pdk_secmen_uygun(u, s.parti_id, t) is null,
          'engel', oyun.pdk_secmen_uygun(u, s.parti_id, t),
          'oy_verdim', exists (select 1 from oyun.pdk_secim_oy o where o.secim_id = s.id and o.user_id = u),
          'adayim', exists (select 1 from oyun.pdk_aday a where a.secim_id = s.id and a.user_id = u),
          'aday_sayisi', (select count(*) from oyun.pdk_aday a where a.secim_id = s.id),
          'parti_id', s.parti_id) order by s.oy_bit), '[]'::jsonb)
        into x
        from oyun.pdk_secim s
       where s.parti_id = p.parti_id and s.durum in ('aday', 'oy') and s.oy_bit > t;
      liste := liste || x;
    exception when others then null; end;
  end if;

  -- 3) Ticaret odası ve odalar birliği (yöneticisi olduğu, odaya üye şirketleriyle)
  begin
    with benim as (
      select m.sirket_id, m.il_id, m.aidat_borc
        from oyun.oda_uye m
        join oyun.sirketler c on c.id = m.sirket_id and c.aktif
       where m.aktif
         and m.sirket_id in (select id from oyun.sirketler where yonetici = u
                             union
                             select sirket_id from oyun.sirket_ortaklari where user_id = u and pay > 0)
         and oyun.sirket_yonetici_mi(c.id, u)
    ), sec as (
      select s.*,
             (select count(*) from benim b where (s.il_id = 0 or b.il_id = s.il_id) and b.aidat_borc <= 0) hak,
             (select count(*) from benim b where (s.il_id = 0 or b.il_id = s.il_id) and b.aidat_borc <= 0
                 and not exists (select 1 from oyun.oda_oy y where y.secim_id = s.id and y.sirket_id = b.sirket_id)) bekleyen
        from oyun.oda_secim s
       where s.durum in ('aday', 'oy') and s.oy_son > t
         and ((s.il_id = 0 and exists (select 1 from benim)) or s.il_id in (select b.il_id from benim b))
    )
    select coalesce(jsonb_agg(jsonb_build_object(
        'kaynak', 'oda', 'id', s.id,
        'baslik', coalesce(oyun.oda_ad(s.il_id), 'Ticaret Odası') || ' Başkanlık Seçimi',
        'kurum', 'Şirket başına 1 oy · ' || s.hak || ' oy hakkın var',
        'asama', case when s.durum = 'aday' or t < s.oy_bas then 'aday' else 'oy' end,
        'aday_bit', s.oy_bas, 'oy_bas', s.oy_bas, 'oy_bit', s.oy_son,
        'oy_hakki', s.hak > 0,
        'engel', case when s.hak = 0 then 'Aidat borcu olan şirket oy kullanamaz. Önce odaya aidat borcunu öde.' end,
        'oy_verdim', s.hak > 0 and s.bekleyen = 0,
        'bekleyen', s.bekleyen,
        'adayim', exists (select 1 from oyun.oda_aday a where a.secim_id = s.id and a.user_id = u and not a.cekildi),
        'aday_sayisi', (select count(*) from oyun.oda_aday a where a.secim_id = s.id and not a.cekildi),
        'il_id', s.il_id) order by s.oy_son), '[]'::jsonb)
      into x from sec s;
    liste := liste || x;
  exception when others then null; end;

  -- 4) Üyesi olunan derneklerin genel kurulu
  begin
    select coalesce(jsonb_agg(jsonb_build_object(
        'kaynak', 'dernek', 'id', s.id,
        'baslik', d.ad || ' Genel Kurulu',
        'kurum', 'Dernek · başkan ve yönetim kurulu seçimi',
        'asama', case when t < s.aday_bit then 'aday' else 'oy' end,
        'aday_bit', s.aday_bit, 'oy_bas', s.aday_bit, 'oy_bit', s.oy_bit,
        'oy_hakki', m.katilim <= s.bas,
        'engel', case when m.katilim > s.bas then 'Genel kurul açıldıktan sonra üye olanlar bu seçimde oy kullanamaz.' end,
        'oy_verdim', exists (select 1 from oyun.sos_dernek_oy v where v.secim_id = s.id and v.user_id = u)
                     and not exists (select 1 from oyun.sos_dernek_aday a where a.secim_id = s.id
                                       and not exists (select 1 from oyun.sos_dernek_oy v
                                                        where v.secim_id = s.id and v.user_id = u and v.gorev = a.gorev)),
        'adayim', exists (select 1 from oyun.sos_dernek_aday a where a.secim_id = s.id and a.user_id = u),
        'aday_sayisi', (select count(*) from oyun.sos_dernek_aday a where a.secim_id = s.id),
        'dernek_id', d.id) order by s.oy_bit), '[]'::jsonb)
      into x
      from oyun.dernek_uyeler m
      join oyun.dernekler d on d.id = m.dernek_id and not d.kapali
      join oyun.sos_dernek_secim s on s.dernek_id = d.id and s.durum = 'acik' and s.oy_bit > t
     where m.user_id = u;
    liste := liste || x;
  exception when others then null; end;

  -- 5) Türkiye Barosu başkanlık seçimi (yalnız baro levhasına kayıtlı avukatlar)
  begin
    select coalesce(jsonb_agg(jsonb_build_object(
        'kaynak', 'baro', 'id', s.id,
        'baslik', 'Türkiye Barosu Başkanlık Seçimi',
        'kurum', 'Baro · yalnız levhaya kayıtlı avukatlar',
        'asama', case when s.durum = 'aday' or t < s.oy_bas then 'aday' else 'oy' end,
        'aday_bit', s.oy_bas, 'oy_bas', s.oy_bas, 'oy_bit', s.oy_son,
        'oy_hakki', b.kayit_at < s.oy_bas,
        'engel', case when b.kayit_at >= s.oy_bas then 'Oylama başladıktan sonra kaydolan üyeler bu seçimde oy kullanamaz.' end,
        'oy_verdim', exists (select 1 from oyun.baro_oylar o where o.secim_id = s.id and o.secmen = u),
        'adayim', exists (select 1 from oyun.baro_adaylar a where a.secim_id = s.id and a.user_id = u and not a.cekildi),
        'aday_sayisi', (select count(*) from oyun.baro_adaylar a where a.secim_id = s.id and not a.cekildi)) order by s.oy_son), '[]'::jsonb)
      into x
      from oyun.baro_uyeleri b
      join oyun.baro_secimler s on s.durum in ('aday', 'oy') and s.oy_son > t
     where b.user_id = u and b.durum = 'aktif';
    liste := liste || x;
  exception when others then null; end;

  -- 6) TBMM Başkanlığı ve Meclis grubu seçimleri (yalnız milletvekilleri)
  begin
    v_vekil := coalesce(oyun.aktif_vekil(u), false);
    if v_vekil then
      v_mv_parti := oyun.aktif_mv_parti(u);
      select coalesce(jsonb_agg(jsonb_build_object(
          'kaynak', 'meclis', 'id', s.id,
          'baslik', case when s.tur = 'baskan' then 'TBMM Başkanlığı Seçimi'
                         else coalesce((select kisa from oyun.partiler where id = s.parti_id), 'Parti') || ' Meclis Grubu Seçimi' end,
          'kurum', case when s.tur = 'baskan' then 'Meclis · ' || coalesce(s.tur_no, 1) || '. tur · gizli oylama'
                        else 'Meclis · grup başkanvekilleri' end,
          'asama', case when s.durum = 'aday' then 'aday'
                        when s.tur = 'baskan' and t < coalesce(s.tur_bas, s.aday_bit) then 'bekle'
                        else 'oy' end,
          'aday_bit', s.aday_bit,
          'oy_bas', case when s.tur = 'baskan' then coalesce(s.tur_bas, s.aday_bit) else s.aday_bit end,
          'oy_bit', case when s.tur = 'baskan' then coalesce(s.tur_bit, s.oy_bit) else s.oy_bit end,
          'oy_hakki', not exists (select 1 from oyun.makamlar mk where mk.user_id = u and mk.tur = 'tbmm' and mk.bit is null),
          'engel', case when exists (select 1 from oyun.makamlar mk where mk.user_id = u and mk.tur = 'tbmm' and mk.bit is null)
                        then 'Meclis Başkanı oylamalara katılamaz (Anayasa md. 94).' end,
          'oy_verdim', exists (select 1 from oyun.meclis_oy o where o.secim_id = s.id and o.secmen = u
                                 and o.tur_no = case when s.tur = 'baskan' then s.tur_no else 0 end),
          'adayim', exists (select 1 from oyun.meclis_aday a where a.secim_id = s.id and a.user_id = u and not a.elendi),
          'aday_sayisi', (select count(*) from oyun.meclis_aday a where a.secim_id = s.id and not a.elendi))
          order by (s.tur = 'baskan') desc, s.id), '[]'::jsonb)
        into x
        from oyun.meclis_secim s
       where s.durum in ('aday', 'oylama') and (s.tur = 'baskan' or s.parti_id = v_mv_parti);
      liste := liste || x;
    end if;
  exception when others then null; end;

  -- 7) Halk oylaması (referandum)
  begin
    select coalesce(jsonb_agg(jsonb_build_object(
        'kaynak', 'referandum', 'id', r.id,
        'baslik', 'Halk Oylaması',
        'kurum', r.baslik,
        'asama', case when t < r.oy_bas then 'bekle' else 'oy' end,
        'oy_bas', r.oy_bas, 'oy_bit', r.oy_bit,
        'oy_hakki', oyun.ref_engeli(p, r) is null,
        'engel', oyun.ref_engeli(p, r),
        'oy_verdim', exists (select 1 from oyun.referandum_katilim k where k.ref_id = r.id and k.secmen = u),
        'adayim', false, 'aday_sayisi', null) order by r.oy_bit), '[]'::jsonb)
      into x
      from (select * from oyun.referandumlar where durum <> 'sonuclandi' and oy_bit > t order by oy_bas limit 5) r;
    liste := liste || x;
  exception when others then null; end;

  return jsonb_build_object('simdi', t, 'liste', liste, 'vekil', v_vekil);
end $$;

revoke all on function public.sandik_ozet() from public, anon;
grant execute on function public.sandik_ozet() to authenticated;
