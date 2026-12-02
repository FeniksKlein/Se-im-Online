-- =====================================================================
-- 2026.12.02-1 · MİLLETVEKİLİ ARA SEÇİMİ (boş sandalyeler)
-- Ercan'ın kararı (02.12.2026):
--   * Boş milletvekillikleri için ara seçim. Başvuru: boş sandalyesi olan iller listesinden
--     il seçilerek; ikamet şartı yok (Muğla'da oturan Denizli'den aday olabilir).
--     Milletvekili olanlar aday olamaz. Bağımsızlar da istediği boş ilden aday olur.
--   * Başvuru bitince sıralamayı genel başkanlar yapar (sıra süresi sonuna kadar).
--   * Yalnız ara seçim yapılan illerde oturan oyuncular oy kullanır.
--   * Baraj (%7, oyun.ayarlar.baraj) ara seçimin kendi oylarına göre; iller içinde D'Hondt.
-- Tasarım: seçim satırının türü 'mv_ara'. Böylece 'mv' (genel seçim) arayan onlarca kural
-- (yeni yasama dönemi, hazine yardımı, CB adayı gösterme hakkı, hükümet, beyanname...)
-- bu seçimi GÖRMEZ. İstemciye ise 'mv' diye sunulur; telefondaki mevcut oy pusulası ve
-- sonuç ekranı aynen çalışır. Başvuru ve sıralama ekranı: www/ara_secim.js.
-- Dosya tekrar çalıştırılabilir (idempotent).
-- =====================================================================

-- 0) Seçim türü listesi yalnız genişler
do $$
begin
  if not exists (select 1 from pg_constraint where conrelid = 'oyun.secimler'::regclass
                 and conname = 'secimler_tur_check' and pg_get_constraintdef(oid) like '%mv_ara%') then
    alter table oyun.secimler drop constraint if exists secimler_tur_check;
    alter table oyun.secimler add constraint secimler_tur_check
      check (tur = any (array['mv_on','mv','cb_on','cb','cb2','bel_on','bel','kurultay','mv_ara']));
  end if;
end $$;

-- 1) Tablolar
create table if not exists oyun.ara_mv_secim(
  secim_id bigint primary key references oyun.secimler(id) on delete cascade,
  sira_bit timestamptz not null,           -- genel başkanların sıralama süresi sonu
  kutuk_at timestamptz not null,           -- seçmen kütüğü: bu andan sonra ile taşınan oy kullanamaz
  kesin_at timestamptz,                    -- listeler kesinleşti
  duyuru jsonb not null default '{}'::jsonb,
  olusturma timestamptz not null default now()
);
create table if not exists oyun.ara_mv_il(
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  il_id smallint not null references oyun.iller(id),
  sandalye int not null,
  primary key (secim_id, il_id)
);
create table if not exists oyun.ara_mv_basvuru(
  id bigserial primary key,
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  user_id uuid not null,
  parti_id bigint references oyun.partiler(id),     -- null = bağımsız
  il_id smallint not null references oyun.iller(id),
  basvuru_at timestamptz not null,
  sira int,
  ucret numeric not null default 0,
  durum text not null default 'aktif' check (durum in ('aktif','cekildi','dustu')),
  neden text,
  unique (secim_id, user_id)
);
create index if not exists ara_mv_basvuru_liste on oyun.ara_mv_basvuru(secim_id, il_id, parti_id) where durum = 'aktif';
create table if not exists oyun.ara_mv_sira_karar(
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  parti_id bigint not null references oyun.partiler(id),
  il_id smallint not null references oyun.iller(id),
  karar_at timestamptz not null,
  karar_veren uuid,
  primary key (secim_id, parti_id, il_id)
);
alter table oyun.ara_mv_secim enable row level security;
alter table oyun.ara_mv_il enable row level security;
alter table oyun.ara_mv_basvuru enable row level security;
alter table oyun.ara_mv_sira_karar enable row level security;
revoke all on oyun.ara_mv_secim, oyun.ara_mv_il, oyun.ara_mv_basvuru, oyun.ara_mv_sira_karar from anon, authenticated;

-- 2) Yardımcılar
-- Bir ilde şu an boş sandalye (Meclis ekranındaki sayımla aynı: engelli hesap sayılmaz)
create or replace function oyun.ara_mv_bos(p_il smallint) returns int
language sql stable set search_path = '' as $$
  select greatest(coalesce(i.mv_secim, i.mv) - (
    select count(distinct m.user_id) from oyun.makamlar m join oyun.profiller p on p.id = m.user_id
    where m.tur = 'mv' and m.bit is null and m.il_id = i.id and not coalesce(p.yasakli, false)), 0)::int
  from oyun.iller i where i.id = p_il
$$;

create or replace function oyun.ara_mv_aktif() returns oyun.secimler
language sql stable set search_path = '' as $$
  select s.* from oyun.secimler s
  where s.tur = 'mv_ara' and not coalesce(s.sonuc ? 'iptal', false)
    and coalesce(s.goreve_bas, s.sonuc_at) > oyun.simdi() - interval '3 days'
  order by s.id desc limit 1
$$;

create or replace function oyun.ara_mv_asama(s oyun.secimler, a oyun.ara_mv_secim, t timestamptz) returns text
language sql stable set search_path = '' as $$
  select case
    when s.id is null then null
    when s.durum <> 'bekliyor' then 'bitti'
    when t < s.basvuru_bas then 'yakinda'
    when t < s.basvuru_bit then 'basvuru'
    when t < a.sira_bit and a.kesin_at is null then 'sira'
    when t < s.oy_bas then 'kesin'
    when t < s.oy_bit then 'oy'
    else 'sayim' end
$$;

-- Adaylık engeli (yoksa null). p_il: aday olunmak istenen il.
create or replace function oyun.ara_mv_uygunluk(pr oyun.profiller, p_il smallint, t timestamptz) returns text
language plpgsql stable set search_path = '' as $$
declare pa oyun.partiler; e text;
begin
  if pr.id is null then return 'Oyuncu bulunamadı.'; end if;
  if coalesce(pr.yasakli, false) then return 'Hesap engelli.'; end if;
  if exists (select 1 from oyun.makamlar m where m.user_id = pr.id and m.tur = 'mv' and m.bit is null) then
    return 'Milletvekilleri ara seçimde aday olamaz.'; end if;
  if exists (select 1 from oyun.makamlar m where m.user_id = pr.id and m.tur = 'cb' and m.bit is null)
     or exists (select 1 from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id
                where k.user_id = pr.id and s.durum = 'sonuclandi' and s.tur in ('cb','cb2')) then
    return 'Cumhurbaşkanı milletvekili adayı olamaz.'; end if;
  e := oyun.uyari(pr, t);
  if e is not null then return e; end if;
  if pr.adaylik_yasagi_bitis is not null and pr.adaylik_yasagi_bitis > t then
    return format('Adaylık yasağın %s tarihine kadar sürüyor.', oyun.tr_tarih_saat(pr.adaylik_yasagi_bitis)); end if;
  if exists (select 1 from oyun.mahkeme_uye where sira in (1, 2) and user_id = pr.id) then
    return 'Yüksek Mahkemenin 1. ve 2. üyeleri aday olamaz.'; end if;
  if exists (select 1 from oyun.mod_kisit k where k.hedef = pr.id and k.kod = 'secim' and k.kalkis is null
             and (k.bitis is null or k.bitis > t)) then
    return 'Hesabın seçim incelemesinde; aday olamazsın.'; end if;
  if pr.parti_id is not null then
    select * into pa from oyun.partiler where id = pr.parti_id;
    if coalesce(pa.kapali, false) then return 'Partin kapalı.'; end if;
    if pa.kurulus_bit is not null then return 'Partin kuruluş aşamasında; seçime katılamaz.'; end if;
    e := oyun.teskilat_engeli(pr, 'mv_on');
    if e is not null then return e; end if;
  end if;
  if p_il is not null and coalesce(oyun.ara_mv_bos(p_il), 0) <= 0 then
    return 'Bu ilde boş milletvekilliği yok.'; end if;
  return null;
end $$;

-- Oyuncunun ödeyeceği net başvuru ücreti (siyasi katılım fonu düşülmüş)
create or replace function oyun.ara_mv_net_ucret(p_parti bigint, p_il smallint) returns numeric
language sql stable set search_path = '' as $$
  select greatest(0, oyun.aday_ucreti(p_parti, 'mv_on', p_il)
                   - round(oyun.aday_ucreti(p_parti, 'mv_on', p_il) * oyun.duz('aday_destek') / 100))
$$;

-- 3) Ara seçimi aç (yalnız yönetim/SQL)
create or replace function oyun.ara_mv_ac(p_basvuru_bas timestamptz, p_basvuru_bit timestamptz, p_sira_bit timestamptz,
  p_oy_bas timestamptz, p_oy_bit timestamptz, p_sonuc_at timestamptz, p_goreve_bas timestamptz) returns bigint
language plpgsql set search_path = '' as $$
declare sid bigint; t timestamptz := oyun.simdi(); dm text; n int; il_n int;
begin
  if not (p_basvuru_bas < p_basvuru_bit and p_basvuru_bit <= p_sira_bit and p_sira_bit < p_oy_bas
          and p_oy_bas < p_oy_bit and p_oy_bit <= p_sonuc_at and p_sonuc_at <= p_goreve_bas) then
    raise exception 'Ara seçim takvimi sırasız.'; end if;
  if exists (select 1 from oyun.secimler where tur = 'mv_ara' and durum <> 'tamam' and not coalesce(sonuc ? 'iptal', false)) then
    raise exception 'Süren bir milletvekili ara seçimi var.'; end if;
  dm := 'ara-mv-' || to_char(p_oy_bas at time zone 'Europe/Istanbul', 'YYYYMMDD');
  insert into oyun.secimler(tur, donem, basvuru_bas, basvuru_bit, oy_bas, oy_bit, sonuc_at, goreve_bas, ara, ara_neden)
  values ('mv_ara', dm, p_basvuru_bas, p_basvuru_bit, p_oy_bas, p_oy_bit, p_sonuc_at, p_goreve_bas, true, 'mv_ara')
  returning id into sid;
  insert into oyun.ara_mv_secim(secim_id, sira_bit, kutuk_at, olusturma) values (sid, p_sira_bit, t, t);
  select coalesce(sum(b), 0), count(*) filter (where b > 0) into n, il_n
    from (select oyun.ara_mv_bos(i.id) b from oyun.iller i) x;
  perform oyun.olay('secim', format(
    'Milletvekili ara seçimi ilan edildi: %s ilde %s boş sandalye. Başvuru %s – %s; genel başkanların sıralaması %s''e kadar; oylama %s, %s–%s. Yalnız boş sandalyesi olan illerde oturanlar oy kullanır; milletvekili olmayan herkes, oturduğu ile bakılmaksızın boş sandalyesi olan bir ilden aday olabilir.',
    il_n, n, oyun.tr_tarih_saat(p_basvuru_bas), oyun.tr_tarih_saat(p_basvuru_bit), oyun.tr_tarih_saat(p_sira_bit),
    to_char(p_oy_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY'), to_char(p_oy_bas at time zone 'Europe/Istanbul', 'HH24:MI'),
    to_char(p_oy_bit at time zone 'Europe/Istanbul', 'HH24:MI')), null, null, t);
  return sid;
end $$;

-- 4) Ekran verisi
create or replace function public.ara_mv_durum() returns jsonb
language plpgsql stable security definer set search_path = oyun, public, pg_temp as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
  s oyun.secimler := oyun.ara_mv_aktif(); a oyun.ara_mv_secim; asama text; pa oyun.partiler;
  b oyun.ara_mv_basvuru; yetkili boolean := false; j_iller jsonb; j_gb jsonb; j_liste jsonb; kesin boolean;
begin
  if s.id is null then return jsonb_build_object('var', false); end if;
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  asama := oyun.ara_mv_asama(s, a, t);
  kesin := a.kesin_at is not null;
  select * into b from oyun.ara_mv_basvuru where secim_id = s.id and user_id = p.id;
  if p.parti_id is not null then
    select * into pa from oyun.partiler where id = p.parti_id;
    yetkili := oyun.liste_tamamlama_yetkili(p.id, pa);
  end if;

  if kesin then
    select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'bos', x.sandalye,
        'basvuru', (select count(*) from oyun.adaylar c where c.secim_id = s.id and c.il_id = i.id),
        'ucret', 0) order by i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
      into j_iller from oyun.ara_mv_il x join oyun.iller i on i.id = x.il_id where x.secim_id = s.id;
  else
    select coalesce(jsonb_agg(jsonb_build_object('il_id', x.id, 'ad', x.ad, 'bos', x.bos,
        'basvuru', (select count(*) from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.il_id = x.id and c.durum = 'aktif'),
        'ucret', oyun.ara_mv_net_ucret(p.parti_id, x.id)) order by x.ad collate "tr-TR-x-icu"), '[]'::jsonb)
      into j_iller from (select i.id, i.ad, oyun.ara_mv_bos(i.id) bos from oyun.iller i) x where x.bos > 0;
  end if;

  if yetkili then
    select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'bos', oyun.ara_mv_bos(i.id),
        'karar', exists (select 1 from oyun.ara_mv_sira_karar k where k.secim_id = s.id and k.parti_id = pa.id and k.il_id = i.id),
        'basvurular', x.l) order by i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
      into j_gb
      from (select c.il_id, jsonb_agg(jsonb_build_object('id', c.id, 'kad', pr.kad,
                'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'il_ad', (select ad from oyun.iller where id = pr.il_id),
                'basvuru_at', c.basvuru_at, 'sira', c.sira) order by c.sira nulls last, c.basvuru_at, c.id) l
            from oyun.ara_mv_basvuru c join oyun.profiller pr on pr.id = c.user_id
            where c.secim_id = s.id and c.parti_id = pa.id and c.durum = 'aktif' group by c.il_id) x
      join oyun.iller i on i.id = x.il_id;
  end if;

  if kesin then
    select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'sandalye', x.sandalye,
        'partiler', coalesce((select jsonb_agg(z.j order by z.kisa) from (
            select pt.kisa, oyun.parti_json(c.parti_id) || jsonb_build_object('liste',
                     jsonb_agg(jsonb_build_object('sira', c.sira, 'kad', pr.kad,
                       'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)) order by c.sira)) j
            from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id join oyun.partiler pt on pt.id = c.parti_id
            where c.secim_id = s.id and c.il_id = i.id and c.parti_id is not null and c.sira is not null
            group by c.parti_id, pt.kisa) z), '[]'::jsonb),
        'bagimsizlar', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad,
                       'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)) order by c.basvuru_at, c.id)
            from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
            where c.secim_id = s.id and c.il_id = i.id and c.parti_id is null), '[]'::jsonb)
      ) order by i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
      into j_liste from oyun.ara_mv_il x join oyun.iller i on i.id = x.il_id where x.secim_id = s.id;
  end if;

  return jsonb_build_object(
    'var', true,
    'secim', jsonb_build_object('id', s.id, 'asama', asama, 'kesin', kesin,
      'basvuru_bas', s.basvuru_bas, 'basvuru_bit', s.basvuru_bit, 'sira_bit', a.sira_bit,
      'oy_bas', s.oy_bas, 'oy_bit', s.oy_bit, 'sonuc_at', s.sonuc_at, 'goreve_bas', s.goreve_bas,
      'baraj', (select baraj from oyun.ayarlar where id = 1)),
    'iller', j_iller,
    'toplam_bos', (select coalesce(sum((x->>'bos')::int), 0) from jsonb_array_elements(j_iller) x),
    'ben', jsonb_build_object(
      'il_id', p.il_id, 'parti', oyun.parti_json(p.parti_id),
      'vekil', exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'mv' and m.bit is null),
      'engel', case when asama in ('yakinda', 'basvuru') then oyun.ara_mv_uygunluk(p, null, t) end,
      'oy_il', exists (select 1 from oyun.ara_mv_il x where x.secim_id = s.id and x.il_id = p.il_id),
      'basvuru', case when b.id is not null then jsonb_build_object('id', b.id, 'il_id', b.il_id,
          'il_ad', (select ad from oyun.iller where id = b.il_id), 'parti', oyun.parti_json(b.parti_id),
          'durum', b.durum, 'neden', b.neden, 'sira', b.sira, 'basvuru_at', b.basvuru_at, 'ucret', b.ucret,
          'listede', exists (select 1 from oyun.adaylar c where c.secim_id = s.id and c.user_id = p.id),
          'liste_sira', (select c.sira from oyun.adaylar c where c.secim_id = s.id and c.user_id = p.id)) end),
    'gb', case when yetkili then jsonb_build_object('parti', oyun.parti_json(pa.id),
        'acik', asama = 'sira', 'iller', coalesce(j_gb, '[]'::jsonb)) end,
    'listeler', j_liste,
    'sonuc', case when s.durum <> 'bekliyor' then s.sonuc end);
end $$;

-- 5) Başvuru / geri çekme
create or replace function public.ara_mv_basvur(p_il int) returns jsonb
language plpgsql security definer set search_path = oyun, public, pg_temp as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
  s oyun.secimler := oyun.ara_mv_aktif(); e text; pc oyun.profiller; ucret numeric := 0; brut numeric; b oyun.ara_mv_basvuru;
begin
  if s.id is null or s.durum <> 'bekliyor' or t < s.basvuru_bas or t >= s.basvuru_bit then
    raise exception 'Ara seçim başvurusu şu anda açık değil.'; end if;
  if p_il is null or not exists (select 1 from oyun.iller where id = p_il) then raise exception 'İl seçmelisin.'; end if;
  perform 1 from oyun.profiller where id = p.id for update;
  e := oyun.ara_mv_uygunluk(p, p_il::smallint, t);
  if e is not null then raise exception '%', e; end if;
  select * into b from oyun.ara_mv_basvuru where secim_id = s.id and user_id = p.id for update;
  if b.id is not null and b.durum = 'aktif' then
    raise exception 'Zaten başvurun var (%). İl değiştirmek için önce başvurunu geri çek.', (select ad from oyun.iller where id = b.il_id);
  end if;
  if p.parti_id is not null then
    pc := p; pc.il_id := p_il::smallint;
    ucret := oyun.aday_ucreti_al(pc, 'mv_on', t);
  else
    brut := oyun.aday_ucreti(null, 'mv_on', p_il::smallint);
    ucret := oyun.ara_mv_net_ucret(null, p_il::smallint);
    if ucret > 0 then
      perform oyun.para_islem(p.id, -ucret, 'aday', format('Bağımsız milletvekili adaylığı başvuru harcı (ara seçim, %s)%s',
        (select ad from oyun.iller where id = p_il),
        case when brut > ucret then format(' (%s ₺ siyasi katılım fonu desteği)', oyun.tl(brut - ucret)) else '' end), t);
    end if;
  end if;
  insert into oyun.ara_mv_basvuru(secim_id, user_id, parti_id, il_id, basvuru_at, ucret)
  values (s.id, p.id, p.parti_id, p_il::smallint, t, coalesce(ucret, 0))
  on conflict (secim_id, user_id) do update
    set parti_id = excluded.parti_id, il_id = excluded.il_id, basvuru_at = excluded.basvuru_at,
        ucret = oyun.ara_mv_basvuru.ucret + excluded.ucret, durum = 'aktif', neden = null, sira = null;
  perform oyun.olay('secim', format('%s, ara seçimde %s milletvekilliği için %s başvuru yaptı.', p.kad,
    (select ad from oyun.iller where id = p_il),
    case when p.parti_id is null then 'bağımsız aday olarak' else (select kisa from oyun.partiler where id = p.parti_id) || ' aday adayı olarak' end),
    p_il::smallint, p.parti_id, t);
  return public.ara_mv_durum();
end $$;

create or replace function public.ara_mv_geri_cek() returns jsonb
language plpgsql security definer set search_path = oyun, public, pg_temp as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
  s oyun.secimler := oyun.ara_mv_aktif(); a oyun.ara_mv_secim; n int;
begin
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  if s.id is null or s.durum <> 'bekliyor' or a.kesin_at is not null or t >= a.sira_bit then
    raise exception 'Aday listeleri kesinleşti; başvuru artık geri çekilemez.'; end if;
  update oyun.ara_mv_basvuru set durum = 'cekildi', neden = 'Aday kendi isteğiyle çekildi', sira = null
   where secim_id = s.id and user_id = p.id and durum = 'aktif';
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Geri çekilecek başvurun yok.'; end if;
  perform oyun.bildir(p.id, 'Ara seçim adaylık başvurunu geri çektin. Başvuru ücreti iade edilmez.', t);
  return public.ara_mv_durum();
end $$;

-- 6) Genel başkanın sıralaması: p_ids = o ildeki başvuru kimlikleri, listedeki sırayla.
--    Dizide olmayan başvuru listeye alınmaz. Süre: başvuru bitişi → sıra süresi sonu.
create or replace function public.ara_mv_sirala(p_il int, p_ids bigint[]) returns jsonb
language plpgsql security definer set search_path = oyun, public, pg_temp as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
  s oyun.secimler := oyun.ara_mv_aktif(); a oyun.ara_mv_secim; pa oyun.partiler; n int; ids bigint[] := coalesce(p_ids, '{}'::bigint[]);
begin
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  select * into pa from oyun.partiler where id = p.parti_id;
  if pa.id is null or not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Aday sıralamasını yalnız Genel Başkan (ya da seçim/teşkilat yetkili Genel Başkan Yardımcısı) yapabilir.'; end if;
  if s.id is null or s.durum <> 'bekliyor' then raise exception 'Süren bir ara seçim yok.'; end if;
  if t < s.basvuru_bit then
    raise exception 'Sıralama, başvurular kapanınca (%) başlar.', oyun.tr_tarih_saat(s.basvuru_bit); end if;
  if a.kesin_at is not null or t >= a.sira_bit then raise exception 'Sıralama süresi doldu; listeler kesinleşti.'; end if;
  if (select count(*) from unnest(ids) x) <> (select count(distinct x) from unnest(ids) x) then
    raise exception 'Aynı aday listede iki kez yer alamaz.'; end if;
  select count(*) into n from oyun.ara_mv_basvuru c
   where c.id = any(ids) and c.secim_id = s.id and c.parti_id = pa.id and c.il_id = p_il and c.durum = 'aktif';
  if n <> coalesce(array_length(ids, 1), 0) then
    raise exception 'Listede bu ile ve partine ait olmayan ya da geri çekilmiş bir başvuru var; ekranı yenileyip yeniden dene.'; end if;
  perform 1 from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.parti_id = pa.id and c.il_id = p_il for update;
  update oyun.ara_mv_basvuru c set sira = null where c.secim_id = s.id and c.parti_id = pa.id and c.il_id = p_il;
  update oyun.ara_mv_basvuru c set sira = x.ord::int
    from unnest(ids) with ordinality x(id, ord) where c.id = x.id;
  insert into oyun.ara_mv_sira_karar(secim_id, parti_id, il_id, karar_at, karar_veren)
  values (s.id, pa.id, p_il::smallint, t, p.id)
  on conflict (secim_id, parti_id, il_id) do update set karar_at = excluded.karar_at, karar_veren = excluded.karar_veren;
  return public.ara_mv_durum();
end $$;

-- 7) Listeleri kesinleştir (sıra süresi bitince zamanlayıcı çağırır; tekrar çağrılabilir)
create or replace function oyun.ara_mv_kesinlestir(p_sid bigint) returns int
language plpgsql set search_path = '' as $$
declare s oyun.secimler; a oyun.ara_mv_secim; t timestamptz := oyun.simdi(); r record; pr oyun.profiller; e text; n int := 0; h text;
begin
  select * into s from oyun.secimler where id = p_sid and tur = 'mv_ara' for update;
  select * into a from oyun.ara_mv_secim where secim_id = p_sid for update;
  if s.id is null or a.secim_id is null or a.kesin_at is not null or s.durum <> 'bekliyor' then return 0; end if;

  insert into oyun.ara_mv_il(secim_id, il_id, sandalye)
  select s.id, x.id, x.bos from (select i.id, oyun.ara_mv_bos(i.id) bos from oyun.iller i) x where x.bos > 0
  on conflict (secim_id, il_id) do update set sandalye = excluded.sandalye;

  -- Geçersizleşen başvurular düşer
  for r in select c.* from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.durum = 'aktif' loop
    select * into pr from oyun.profiller where id = r.user_id;
    e := case
      when not exists (select 1 from oyun.ara_mv_il x where x.secim_id = s.id and x.il_id = r.il_id) then 'Başvurduğun ilde boş sandalye kalmadı'
      when pr.parti_id is distinct from r.parti_id then 'Başvurudan sonra parti durumun değişti'
      else oyun.ara_mv_uygunluk(pr, null, t) end;
    if e is not null then
      update oyun.ara_mv_basvuru set durum = 'dustu', neden = e, sira = null where id = r.id;
      if pr.id is not null then perform oyun.bildir(r.user_id, format('Ara seçim adaylığın düştü: %s.', e), t); end if;
    end if;
  end loop;

  -- Parti listeleri: genel başkan karar verdiyse onun sırası (sıra verilmeyen listede yok);
  -- karar vermediyse bütün başvuranlar başvuru sırasıyla.
  for r in
    select q.* from (
      select c.*, row_number() over (partition by c.parti_id, c.il_id order by c.sira nulls last, c.basvuru_at, c.id)::int as liste_sira
      from oyun.ara_mv_basvuru c
      where c.secim_id = s.id and c.durum = 'aktif' and c.parti_id is not null
        and (c.sira is not null or not exists (select 1 from oyun.ara_mv_sira_karar k
               where k.secim_id = s.id and k.parti_id = c.parti_id and k.il_id = c.il_id))) q
    order by q.parti_id, q.il_id, q.liste_sira
  loop
    begin
      insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, sira)
      values (s.id, r.user_id, r.parti_id, r.il_id, r.basvuru_at, r.liste_sira)
      on conflict (secim_id, user_id) do nothing;
      n := n + 1;
      perform oyun.bildir(r.user_id, format('Ara seçim aday listesi kesinleşti: %s %s listesinde %s. sıradasın. Sandık %s''de açılıyor.',
        (select ad from oyun.iller where id = r.il_id), (select kisa from oyun.partiler where id = r.parti_id), r.liste_sira,
        oyun.tr_tarih_saat(s.oy_bas)), t);
    exception when others then
      get stacked diagnostics h = message_text;
      update oyun.ara_mv_basvuru set durum = 'dustu', neden = left(h, 300) where id = r.id;
      perform oyun.bildir(r.user_id, format('Ara seçim adaylığın listeye alınamadı: %s', h), t);
    end;
  end loop;
  -- Genel başkanın listeye almadıkları
  for r in select c.* from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.durum = 'aktif' and c.parti_id is not null
            and not exists (select 1 from oyun.adaylar x where x.secim_id = s.id and x.user_id = c.user_id) loop
    update oyun.ara_mv_basvuru set durum = 'dustu', neden = 'Genel Başkan seni aday listesine almadı' where id = r.id;
    perform oyun.bildir(r.user_id, 'Partinin Genel Başkanı ara seçim aday listesine seni almadı; bu seçimde aday değilsin.', t);
  end loop;
  -- Bağımsızlar
  for r in select c.* from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.durum = 'aktif' and c.parti_id is null order by c.basvuru_at, c.id loop
    begin
      insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at)
      values (s.id, r.user_id, null, r.il_id, r.basvuru_at) on conflict (secim_id, user_id) do nothing;
      n := n + 1;
      perform oyun.bildir(r.user_id, format('Ara seçimde %s bağımsız milletvekili adaylığın kesinleşti. Sandık %s''de açılıyor.',
        (select ad from oyun.iller where id = r.il_id), oyun.tr_tarih_saat(s.oy_bas)), t);
    exception when others then
      get stacked diagnostics h = message_text;
      update oyun.ara_mv_basvuru set durum = 'dustu', neden = left(h, 300) where id = r.id;
      perform oyun.bildir(r.user_id, format('Ara seçim adaylığın listeye alınamadı: %s', h), t);
    end;
  end loop;

  update oyun.ara_mv_secim set kesin_at = t where secim_id = s.id;
  perform oyun.olay('secim', format('Ara seçim aday listeleri kesinleşti: %s ilde %s sandalye için %s aday yarışacak. Sandık %s''de açılıyor.',
    (select count(*) from oyun.ara_mv_il where secim_id = s.id), (select coalesce(sum(sandalye), 0) from oyun.ara_mv_il where secim_id = s.id),
    n, oyun.tr_tarih_saat(s.oy_bas)), null, null, t);
  return n;
end $$;

-- 8) Zamanlayıcı adımı: duyurular + kesinleştirme
create or replace function oyun.ara_mv_tick() returns void
language plpgsql set search_path = '' as $$
declare s oyun.secimler := oyun.ara_mv_aktif(); a oyun.ara_mv_secim; t timestamptz := oyun.simdi();
begin
  if s.id is null or s.durum <> 'bekliyor' then return; end if;
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  if a.secim_id is null then return; end if;

  if t >= s.basvuru_bas and not (a.duyuru ? 'basvuru') then
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('basvuru', t) where secim_id = s.id;
    perform oyun.olay('secim', format('Milletvekili ara seçimi başvuruları açıldı. Milletvekili olmayan herkes, boş sandalyesi olan illerden birini seçerek %s''e kadar başvurabilir.',
      oyun.tr_tarih_saat(s.basvuru_bit)), null, null, s.basvuru_bas);
  end if;

  if t >= s.basvuru_bit and not (a.duyuru ? 'sira') then
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('sira', t) where secim_id = s.id;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select distinct u.uid, s.basvuru_bit, format('Ara seçim başvuruları kapandı. Partinin il il aday sıralamasını %s''e kadar yapmalısın (Ara Seçim ekranı). Sıralama yapmazsan başvuranlar başvuru sırasıyla listeye girer.',
        oyun.tr_tarih_saat(a.sira_bit))
    from oyun.partiler pa cross join lateral (values (pa.gb), (pa.gb_vekil)) u(uid)
    where not coalesce(pa.kapali, false) and u.uid is not null
      and exists (select 1 from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.parti_id = pa.id and c.durum = 'aktif');
    perform oyun.olay('secim', format('Ara seçim başvuruları kapandı: %s başvuru. Genel başkanlar aday sıralamasını %s''e kadar yapacak.',
      (select count(*) from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.durum = 'aktif'), oyun.tr_tarih_saat(a.sira_bit)), null, null, s.basvuru_bit);
  end if;

  if t >= a.sira_bit and a.kesin_at is null then
    perform oyun.ara_mv_kesinlestir(s.id);
    select * into a from oyun.ara_mv_secim where secim_id = s.id;
  end if;

  if t >= s.oy_bas and a.kesin_at is not null and not (a.duyuru ? 'oy') then
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('oy', t) where secim_id = s.id;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select pr.id, s.oy_bas, format('%s milletvekili ara seçimi için sandık açıldı. %s''e kadar oyunu kullanabilirsin (Gündem › Genel Seçim).',
        i.ad, to_char(s.oy_bit at time zone 'Europe/Istanbul', 'HH24:MI'))
    from oyun.profiller pr join oyun.ara_mv_il x on x.secim_id = s.id and x.il_id = pr.il_id join oyun.iller i on i.id = pr.il_id
    where not coalesce(pr.yasakli, false) and pr.son_gorulme >= t - interval '14 days';
  end if;
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('ara_mv', 'select oyun.ara_mv_tick()', 1, 0, 9, true)
on conflict (adim) do update set komut = excluded.komut, aktif = true;

-- 9) Oy
create or replace function oyun.ara_mv_oy_engeli(p oyun.profiller, s oyun.secimler) returns text
language sql stable set search_path = '' as $$
  select case
    when a.secim_id is null or a.kesin_at is null then null
    when not exists (select 1 from oyun.ara_mv_il x where x.secim_id = s.id and x.il_id = p.il_id)
      then format('Bu ara seçim yalnız boş milletvekilliği olan illerde yapılıyor; %s bu seçimde yok.',
                  coalesce((select ad from oyun.iller where id = p.il_id), 'ilin'))
    when p.il_at is not null and p.il_at > a.kutuk_at
      then format('Seçmen kütüğü: %s iline ara seçim ilan edildikten sonra taşındın; bu ara seçimde oy kullanamazsın.',
                  (select ad from oyun.iller where id = p.il_id))
  end
  from (select 1) q left join oyun.ara_mv_secim a on a.secim_id = s.id
$$;

create or replace function oyun.ara_mv_oy(p oyun.profiller, s oyun.secimler, p_hedef bigint, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare c oyun.adaylar;
begin
  if exists (select 1 from oyun.oylar where secim_id = s.id and secmen = p.id) then
    raise exception 'Bu seçimde zaten oy kullandın.'; end if;
  if p_hedef < 0 then
    select * into c from oyun.adaylar where id = -p_hedef and secim_id = s.id and parti_id is null and il_id = p.il_id;
    if c.id is null then raise exception 'Bağımsız aday bulunamadı.'; end if;
    insert into oyun.oylar(secim_id, secmen, il_id, parti_id, aday_id, zaman) values (s.id, p.id, p.il_id, null, c.id, t);
  else
    if not exists (select 1 from oyun.adaylar where secim_id = s.id and il_id = p.il_id and parti_id = p_hedef and sira is not null) then
      raise exception 'Bu partinin ilinde aday listesi yok.'; end if;
    insert into oyun.oylar(secim_id, secmen, il_id, parti_id, zaman) values (s.id, p.id, p.il_id, p_hedef, t);
  end if;
end $$;

-- 10) Oy pusulası / seçim ayrıntısı (istemciye 'mv' olarak sunulur)
create or replace function oyun.ara_mv_detay(s oyun.secimler, p oyun.profiller, t timestamptz) returns jsonb
language plpgsql stable set search_path = '' as $$
declare secenek jsonb;
begin
  select coalesce(jsonb_agg(z.x order by z.x->>'kisa'), '[]'::jsonb) into secenek
  from (
    select oyun.parti_json(c.parti_id) || jsonb_build_object('hedef', c.parti_id, 'bagimsiz', false, 'beyanname', null,
      'liste', jsonb_agg(jsonb_build_object('kad', oyun.kad(c.user_id), 'sira', c.sira, 'vaat', c.vaat,
               'vaatler', oyun.aday_vaatleri(c.user_id, s.id)) order by c.sira)) x
    from oyun.adaylar c
    where c.secim_id = s.id and c.il_id = p.il_id and c.parti_id is not null and c.sira is not null
    group by c.parti_id) z;
  select secenek || coalesce(jsonb_agg(jsonb_build_object('hedef', -c.id, 'bagimsiz', true, 'ad', pr.kad, 'kad', pr.kad,
      'kisa', null, 'renk', '#8e8e93', 'amblem', null, 'il_id', c.il_id, 'vaat', c.vaat,
      'vaatler', oyun.aday_vaatleri(c.user_id, s.id), 'beyanname', null,
      'liste', jsonb_build_array(jsonb_build_object('kad', pr.kad, 'sira', 1, 'vaat', c.vaat,
               'vaatler', oyun.aday_vaatleri(c.user_id, s.id)))) order by c.basvuru_at, c.id), '[]'::jsonb)
    into secenek
  from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
  where c.secim_id = s.id and c.parti_id is null and c.il_id = p.il_id;
  return oyun.secim_ozet(s, p, t) || jsonb_build_object('tur', 'mv', 'ara_tur', 'mv_ara',
    'secenekler', secenek, 'sonuc', s.sonuc, 'benim_il', p.il_id, 'benim_parti', p.parti_id, 'destekler', null);
end $$;

-- 11) Sonuç: baraj ara seçimin kendi oylarına göre, il içinde D'Hondt
create or replace function oyun._sonuc_mv_ara(s oyun.secimler) returns jsonb
language plpgsql set search_path = '' as $$
declare
  baraj numeric := (select baraj from oyun.ayarlar where id = 1);
  toplam bigint; il record; l record; k int; ana bigint; koltuk int;
  iller_j jsonb := '{}'::jsonb; ilj jsonb; dolu int := 0; sandalye_top int := 0; bag_oy bigint; bag_sandalye int;
begin
  select count(*) into toplam from oyun.oylar where secim_id = s.id;

  create temp table if not exists _ara_ulusal(parti_id bigint primary key, oy bigint, yuzde numeric, gecti boolean, sandalye int default 0) on commit drop;
  truncate _ara_ulusal;
  insert into _ara_ulusal(parti_id, oy)
  select parti_id, count(*) from oyun.oylar where secim_id = s.id and parti_id is not null group by parti_id;
  update _ara_ulusal set yuzde = case when toplam > 0 then round(oy * 100.0 / toplam, 2) else 0 end;
  update _ara_ulusal u
  set gecti = (coalesce(u.oy * 100.0 / nullif(toplam, 0), 0) >= baraj) or coalesce((
    select sum(u2.oy) * 100.0 / nullif(toplam, 0) >= baraj
    from oyun.ittifak_uyeler iu
    join oyun.ittifak_uyeler iu2 on iu2.ittifak_id = iu.ittifak_id
    join _ara_ulusal u2 on u2.parti_id = iu2.parti_id
    where iu.parti_id = u.parti_id), false);

  create temp table if not exists _ara_kaz(user_id uuid, il_id smallint, parti_id bigint, aday_id bigint) on commit drop;
  truncate _ara_kaz;
  create temp table if not exists _ara_liste(anahtar bigint primary key, parti_id bigint, aday_id bigint, oy bigint, lim int, kaz int default 0) on commit drop;

  for il in select i.id, i.ad, oyun.ara_mv_bos(i.id) as bos
            from oyun.ara_mv_il x join oyun.iller i on i.id = x.il_id where x.secim_id = s.id order by i.id loop
    koltuk := coalesce(il.bos, 0);
    update oyun.ara_mv_il set sandalye = koltuk where secim_id = s.id and il_id = il.id;
    sandalye_top := sandalye_top + koltuk;
    truncate _ara_liste;

    -- Barajı geçen partilerin listeleri (yalnız hâlâ o partinin üyesi olan, engelsiz adaylar sayılır)
    insert into _ara_liste(anahtar, parti_id, aday_id, oy, lim)
    select x.parti_id, x.parti_id, null, x.oy, x.lim
    from (select o.parti_id, count(*)::bigint oy,
                 (select count(*)::int from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
                   where c.secim_id = s.id and c.il_id = il.id and c.parti_id = o.parti_id and c.sira is not null
                     and pr.parti_id = c.parti_id and not coalesce(pr.yasakli, false)) lim
          from oyun.oylar o join _ara_ulusal u on u.parti_id = o.parti_id and u.gecti
          where o.secim_id = s.id and o.il_id = il.id and o.parti_id is not null
          group by o.parti_id) x
    where x.lim > 0 and x.oy > 0;

    insert into _ara_liste(anahtar, parti_id, aday_id, oy, lim)
    select -c.id, null, c.id, count(o.aday_id)::bigint, 1
    from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id and pr.parti_id is null and not coalesce(pr.yasakli, false)
    left join oyun.oylar o on o.secim_id = s.id and o.aday_id = c.id
    where c.secim_id = s.id and c.parti_id is null and c.il_id = il.id
    group by c.id;

    for k in 1..koltuk loop
      ana := null;
      select anahtar into ana from _ara_liste where kaz < lim and oy > 0
      order by oy::numeric / (kaz + 1) desc, oy desc, anahtar limit 1;
      exit when ana is null;
      update _ara_liste set kaz = kaz + 1 where anahtar = ana;
    end loop;

    for l in select * from _ara_liste where parti_id is not null and kaz > 0 loop
      insert into _ara_kaz(user_id, il_id, parti_id, aday_id)
      select c.user_id, il.id, c.parti_id, c.id
      from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
      where c.secim_id = s.id and c.il_id = il.id and c.parti_id = l.parti_id and c.sira is not null
        and pr.parti_id = c.parti_id and not coalesce(pr.yasakli, false)
      order by c.sira, c.id limit l.kaz;
    end loop;
    insert into _ara_kaz(user_id, il_id, parti_id, aday_id)
    select c.user_id, il.id, null, c.id from _ara_liste bl join oyun.adaylar c on c.id = bl.aday_id
    where bl.parti_id is null and bl.kaz > 0;

    select jsonb_build_object(
      'gecerli', (select count(*) from oyun.oylar where secim_id = s.id and il_id = il.id),
      'partiler', coalesce((select jsonb_object_agg(o.parti_id::text, jsonb_build_object('oy', o.n,
            'sandalye', (select count(*) from _ara_kaz z where z.il_id = il.id and z.parti_id = o.parti_id)))
          from (select parti_id, count(*) n from oyun.oylar where secim_id = s.id and il_id = il.id and parti_id is not null group by parti_id) o), '{}'::jsonb),
      'bagimsizlar', coalesce((select jsonb_agg(jsonb_build_object('aday_id', c.id, 'kad', pr.kad,
            'oy', (select count(*) from oyun.oylar o where o.secim_id = s.id and o.aday_id = c.id),
            'sandalye', case when exists (select 1 from _ara_kaz z where z.aday_id = c.id) then 1 else 0 end)
            order by (select count(*) from oyun.oylar o where o.secim_id = s.id and o.aday_id = c.id) desc, c.id)
          from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
          where c.secim_id = s.id and c.parti_id is null and c.il_id = il.id), '[]'::jsonb),
      'secilen', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'parti_id', z.parti_id, 'bagimsiz', z.parti_id is null)
            order by z.parti_id nulls last, pr.kad)
          from _ara_kaz z join oyun.profiller pr on pr.id = z.user_id where z.il_id = il.id), '[]'::jsonb),
      'mv', koltuk) into ilj;
    iller_j := iller_j || jsonb_build_object(il.id::text, ilj);
  end loop;

  update _ara_ulusal u set sandalye = (select count(*) from _ara_kaz z where z.parti_id = u.parti_id);
  insert into oyun.kazananlar(secim_id, user_id, il_id, parti_id)
  select s.id, user_id, il_id, parti_id from _ara_kaz on conflict do nothing;

  select count(*) into dolu from _ara_kaz;
  select count(*) into bag_oy from oyun.oylar where secim_id = s.id and parti_id is null and aday_id is not null;
  select count(*) into bag_sandalye from _ara_kaz where parti_id is null;

  perform oyun.olay('secim', format('Milletvekili ara seçimi sonuçlandı: %s oy kullanıldı, %s sandalyeden %s tanesi doldu%s.',
    toplam, sandalye_top, dolu, case when sandalye_top - dolu > 0 then format(', %s sandalye boş kaldı', sandalye_top - dolu) else '' end),
    null, null, s.sonuc_at);

  return jsonb_build_object(
    'ara', true, 'toplam', toplam, 'baraj', baraj, 'sandalye_toplam', sandalye_top, 'dolu', dolu, 'bos', sandalye_top - dolu,
    'bagimsiz_oy', bag_oy, 'bagimsiz_sandalye', bag_sandalye,
    'bagimsizlar', coalesce((select jsonb_agg(jsonb_build_object('aday_id', c.id, 'kad', pr.kad, 'il_id', c.il_id,
          'oy', (select count(*) from oyun.oylar o where o.secim_id = s.id and o.aday_id = c.id),
          'sandalye', case when exists (select 1 from _ara_kaz z where z.aday_id = c.id) then 1 else 0 end)
          order by (select count(*) from oyun.oylar o where o.secim_id = s.id and o.aday_id = c.id) desc, c.id)
        from oyun.adaylar c join oyun.profiller pr on pr.id = c.user_id
        where c.secim_id = s.id and c.parti_id is null), '[]'::jsonb),
    'ulusal', coalesce((select jsonb_agg(jsonb_build_object('parti_id', u.parti_id, 'kisa', pt.kisa, 'ad', pt.ad, 'renk', pt.renk,
          'oy', u.oy, 'yuzde', u.yuzde, 'gecti', u.gecti, 'sandalye', u.sandalye) order by u.oy desc)
        from _ara_ulusal u join oyun.partiler pt on pt.id = u.parti_id), '[]'::jsonb),
    'iller', iller_j);
end $$;

-- 12) Göreve başlama: yalnız kazananlar eklenir; mevcut vekillere, Meclis'e, hükümete dokunulmaz
create or replace function oyun.ara_mv_goreve_baslat(p_sid bigint) returns void
language plpgsql set search_path = '' as $$
declare s oyun.secimler; k record; pr oyun.profiller; y oyun.adaylar; t timestamptz := oyun.simdi(); h text; d text; n int := 0; engel text;
begin
  select * into s from oyun.secimler where id = p_sid and tur = 'mv_ara' for update;
  if s.id is null or s.durum <> 'sonuclandi' then return; end if;
  if s.goreve_bas is null or s.goreve_bas > t then return; end if;
  for k in select * from oyun.kazananlar where secim_id = s.id order by il_id, user_id loop
    begin
      select * into pr from oyun.profiller where id = k.user_id;
      engel := case
        when pr.id is null or coalesce(pr.yasakli, false) then 'hesap kapalı'
        when pr.parti_id is distinct from k.parti_id then 'parti değişti'
        when exists (select 1 from oyun.makamlar m where m.user_id = k.user_id and m.tur = 'mv' and m.bit is null) then 'zaten milletvekili'
        when exists (select 1 from oyun.mahkeme_uye where user_id = k.user_id and sira in (1, 2)) then 'Yüksek Mahkeme üyesi'
        when coalesce(oyun.ara_mv_bos(k.il_id), 0) <= 0 then 'ilde boş sandalye kalmadı' end;
      if engel is not null then
        if pr.id is not null then
          perform oyun.bildir(k.user_id, format('Ara seçimde kazandığın milletvekilliğine başlayamadın: %s.', engel), t);
        end if;
        -- Parti listesinden sıradaki geçerli aday
        if k.parti_id is not null and engel <> 'ilde boş sandalye kalmadı' then
          select c.* into y from oyun.adaylar c join oyun.profiller p2 on p2.id = c.user_id
          where c.secim_id = s.id and c.il_id = k.il_id and c.parti_id = k.parti_id and c.sira is not null
            and p2.parti_id = c.parti_id and not coalesce(p2.yasakli, false)
            and not exists (select 1 from oyun.kazananlar z where z.secim_id = s.id and z.user_id = c.user_id)
            and not exists (select 1 from oyun.makamlar m where m.user_id = c.user_id and m.bit is null)
            and not exists (select 1 from oyun.mahkeme_uye mu where mu.user_id = c.user_id and mu.sira in (1, 2))
          order by c.sira limit 1;
          if y.id is not null then
            insert into oyun.kazananlar(secim_id, user_id, il_id, parti_id) values (s.id, y.user_id, k.il_id, k.parti_id) on conflict do nothing;
            insert into oyun.makamlar(tur, user_id, il_id, parti_id, secim_id, kaynak, bas) values ('mv', y.user_id, k.il_id, k.parti_id, s.id, 'yedek', t);
            perform oyun.bildir(y.user_id, format('%s Milletvekili olarak göreve başladın (ara seçim listesinden sıradaki aday).', (select ad from oyun.iller where id = k.il_id)), t);
            n := n + 1;
          end if;
        end if;
        continue;
      end if;
      insert into oyun.makamlar(tur, user_id, il_id, parti_id, secim_id, bas) values ('mv', k.user_id, k.il_id, k.parti_id, s.id, t);
      perform oyun.bildir(k.user_id, format('%s Milletvekili olarak göreve başladın.', (select ad from oyun.iller where id = k.il_id)), t);
      n := n + 1;
    exception when others then
      get stacked diagnostics h = message_text, d = pg_exception_context;
      perform oyun.tick_hata_yaz('ara_mv_goreve_baslat #' || s.id || ' aday', h, d);
      perform oyun.bildir(k.user_id, 'Seçildiğin göreve geçişte teknik veya hukuki engel oluştu. Diğer oyuncuların seçim işlemleri devam ediyor.', t);
    end;
  end loop;
  update oyun.secimler set durum = 'tamam' where id = s.id;
  perform oyun.olay('meclis', format('Ara seçimde seçilen %s milletvekili göreve başladı.', n), null, null, t);
end $$;

-- 13) Mevcut motor yamaları (metin değişimiyle; çapası bulunamazsa hata verir, iki kez uygulanmaz)
create or replace function oyun._ara_mv_yama(p_fn regprocedure, p_isaret text, p_eski text, p_yeni text) returns void
language plpgsql set search_path = '' as $$
declare d text := pg_get_functiondef(p_fn);
begin
  if position(p_isaret in d) > 0 then return; end if;
  if position(p_eski in d) = 0 then raise exception 'ara_mv yaması: % içinde çapa bulunamadı: %', p_fn, left(p_eski, 80); end if;
  execute replace(d, p_eski, p_yeni);
end $$;

select oyun._ara_mv_yama('oyun.sonuclandir(bigint)'::regprocedure, '_sonuc_mv_ara',
  $a$when 'mv'       then oyun._sonuc_mv(s)$a$,
  $b$when 'mv'       then oyun._sonuc_mv(s)
    when 'mv_ara'   then oyun._sonuc_mv_ara(s)$b$);

select oyun._ara_mv_yama('oyun.goreve_baslat(bigint)'::regprocedure, 'ara_mv_goreve_baslat',
  $a$ IF s.id IS NULL OR s.durum<>'sonuclandi' THEN RETURN; END IF;$a$,
  $b$ IF s.id IS NULL OR s.durum<>'sonuclandi' THEN RETURN; END IF;
 IF s.tur='mv_ara' THEN PERFORM oyun.ara_mv_goreve_baslat(s.id); RETURN; END IF;$b$);

select oyun._ara_mv_yama('public.oy_ver(bigint,bigint)'::regprocedure, 'ara_mv_oy',
  $a$  if s.tur='mv_on' then
    perform oyun.mv_on_tercih_ekle(p, s, array[p_hedef], t);$a$,
  $b$  if s.tur='mv_ara' then
    perform oyun.ara_mv_oy(p, s, p_hedef, t);
    return public.durum();
  end if;
  if s.tur='mv_on' then
    perform oyun.mv_on_tercih_ekle(p, s, array[p_hedef], t);$b$);

select oyun._ara_mv_yama('oyun.oy_engeli(oyun.profiller,oyun.secimler)'::regprocedure, 'ara_mv_oy_engeli',
  $a$  oyun.uyari(p,s.oy_bas),$a$,
  $b$  oyun.uyari(p,s.oy_bas),
  CASE WHEN s.tur='mv_ara' THEN oyun.ara_mv_oy_engeli(p,s) END,$b$);

select oyun._ara_mv_yama('oyun.oy_engeli(oyun.profiller,oyun.secimler)'::regprocedure, '''mv_ara'',''cb''',
  $a$CASE WHEN s.tur IN ('mv','cb','cb2','bel') THEN NULL::text$a$,
  $b$CASE WHEN s.tur IN ('mv','mv_ara','cb','cb2','bel') THEN NULL::text$b$);

select oyun._ara_mv_yama('oyun._secim_detay_ham(bigint)'::regprocedure, 'ara_mv_detay',
  $a$  if s.id is null then raise exception 'Seçim bulunamadı.'; end if;$a$,
  $b$  if s.id is null then raise exception 'Seçim bulunamadı.'; end if;
  if s.tur='mv_ara' then return oyun.ara_mv_detay(s, p, t); end if;$b$);

select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/* ara_mv */',
  $a$'id', s.id, 'tur', s.tur, 'donem', s.donem,$a$,
  $b$'id', s.id, 'tur', /* ara_mv */ case when s.tur = 'mv_ara' then 'mv' else s.tur end, 'donem', s.donem,$b$);

select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/* ara_mv_gorunur */',
  $a$        or s.hedef_il_id = p.il_id$a$,
  $b$        or /* ara_mv_gorunur */ s.tur = 'mv_ara'
        or s.hedef_il_id = p.il_id$b$);

-- 14) Yetkiler
revoke all on function public.ara_mv_durum(), public.ara_mv_basvur(int), public.ara_mv_geri_cek(), public.ara_mv_sirala(int, bigint[]) from public, anon;
grant execute on function public.ara_mv_durum(), public.ara_mv_basvur(int), public.ara_mv_geri_cek(), public.ara_mv_sirala(int, bigint[]) to authenticated, service_role;
