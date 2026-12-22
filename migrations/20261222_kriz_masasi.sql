-- 22.12.2026 · CUMHURBAŞKANLIĞI KRİZ MASASI + moderatörler için anket denetimi
--
-- Kriz Masası: Cumhurbaşkanı seçtiği makam sahiplerini (CB yardımcıları, bakanlar, TBMM Başkanı, valiler,
-- belediye başkanları, büyükelçiler) belirlediği saatte, belirlediği süre kadar açık kalan bir toplantı odasına çağırır.
-- Oda, Randevu ve Ziyaret'in görüşme odası altyapısını kullanır (oyun.gorusme, tur = 'kriz', kanal gr:<id>):
-- böylece sohbet kapıları, moderasyon ve oda saatleri tek yerde kalır. Kriz Masası'na özgü veriler (çağrılan makam,
-- yanıt, kararlar, imza/şerh) ayrı tablolardadır. Randevu ekranlarında kriz masaları listelenmez.
--
-- Moderasyon: parti/baro anketlerini listeleyen mod_kurum_anketler() (kaldırma işlevi mod_kurum_anket_kaldir zaten vardı).

-- ---------------------------------------------------------------- 0. yedek
do $yedek$
begin
  insert into bakim.fonksiyon_yedek(zaman, aciklama, ad, tanim)
  select now(), '2026-12-22 kriz masası', n.nspname || '.' || p.proname, pg_get_functiondef(p.oid)
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where ((n.nspname = 'oyun' and p.proname in ('gr_baslik', 'gorusme_kapat', 'gorusme_tick'))
       or (n.nspname = 'public' and p.proname in ('gorusme_merkez', 'gorusme_ozet', 'gorusme_beyan', 'kurum_anket_ozet')))
     and position('/*KM_' in pg_get_functiondef(p.oid)) = 0;
exception when undefined_table then null;
end $yedek$;

-- ---------------------------------------------------------------- 1. tablolar
alter table oyun.gorusme drop constraint if exists gorusme_tur_check;
alter table oyun.gorusme add constraint gorusme_tur_check check (tur in ('randevu', 'heyet', 'ziyaret', 'kriz'));

create table if not exists oyun.kriz_masasi_ayar (
  id boolean primary key default true check (id),
  acik boolean not null default true,
  en_erken_dk int not null default 5,      -- en erken kaç dakika sonrasına toplanır
  en_gec_saat int not null default 48,     -- en geç kaç saat sonrasına
  gunluk int not null default 3,           -- Cumhurbaşkanı günde en çok kaç masa kurar
  kapasite int not null default 200,       -- bir masaya en çok kaç makam çağrılır
  karar_sinir int not null default 10,     -- bir toplantıda en çok kaç karar
  hatirlat_dk int not null default 10,
  uzatma_dk int not null default 15,       -- toplantı bir kez bu kadar uzatılabilir
  tutum_saat int not null default 12       -- kararlar toplantıdan sonra kaç saat imzalanabilir
);
insert into oyun.kriz_masasi_ayar(id) values (true) on conflict do nothing;

create table if not exists oyun.kriz_masasi (
  gorusme_id bigint primary key references oyun.gorusme(id),
  kamu boolean not null default true,      -- kararlar kamuoyuna duyurulur
  uzatildi boolean not null default false,
  davetli int not null default 0
);
create table if not exists oyun.kriz_cagri (
  gorusme_id bigint not null references oyun.gorusme(id),
  user_id uuid not null,
  unvan text not null,
  grup text not null,
  sira int not null default 9,
  yanit text check (yanit in ('gelecek', 'mazeret')),
  yanit_not text,
  yanit_at timestamptz,
  primary key (gorusme_id, user_id)
);
create table if not exists oyun.kriz_karar (
  id bigint generated always as identity primary key,
  gorusme_id bigint not null references oyun.gorusme(id),
  sira smallint not null,
  metin text not null,
  zaman timestamptz not null,
  unique (gorusme_id, sira)
);
create table if not exists oyun.kriz_karar_tutum (
  karar_id bigint not null references oyun.kriz_karar(id),
  user_id uuid not null,
  tutum text not null check (tutum in ('imza', 'serh')),
  zaman timestamptz not null,
  primary key (karar_id, user_id)
);
create index if not exists gorusme_kriz_ix on oyun.gorusme(bit desc) where tur = 'kriz';
alter table oyun.kriz_masasi_ayar enable row level security;
alter table oyun.kriz_masasi enable row level security;
alter table oyun.kriz_cagri enable row level security;
alter table oyun.kriz_karar enable row level security;
alter table oyun.kriz_karar_tutum enable row level security;

-- ---------------------------------------------------------------- 2. yardımcılar
create or replace function oyun.km_ayar() returns oyun.kriz_masasi_ayar
language sql stable security definer set search_path = '' as $$ select a from oyun.kriz_masasi_ayar a where a.id $$;

create or replace function oyun.km_cb() returns uuid
language sql stable security definer set search_path = '' as $$
  select m.user_id from oyun.makamlar m where m.tur = 'cb' and m.bit is null order by m.bas desc limit 1
$$;

-- Kriz Masası'na çağrılabilecek makam sahipleri (bir kişi birden çok makamdaysa en üst makamıyla, bir kez)
create or replace function oyun.kriz_makam_listesi()
returns table(user_id uuid, grup text, unvan text, sira int, il text)
language sql stable security definer set search_path = '' as $$
  select distinct on (h.user_id) h.user_id, h.grup, h.unvan, h.sira, h.il
  from (
    select m.user_id,
           case m.tur when 'cb_yardimcisi' then 'cby' else m.tur end as grup,
           case m.tur when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcısı'
                      when 'bakan' then coalesce((select replace(b.ad, 'Bakanlığı', 'Bakanı') from oyun.bakanliklar b where b.kod = m.bakanlik), 'Bakan')
                      when 'tbmm' then 'TBMM Başkanı'
                      when 'bel' then coalesce((select i.ad from oyun.iller i where i.id = m.il_id), '') || ' Belediye Başkanı'
                      else coalesce((select du.ad from oyun.dunya_ulke du where du.kod = m.bakanlik), '') || ' Büyükelçisi' end as unvan,
           case m.tur when 'cb_yardimcisi' then 1 when 'bakan' then 2 when 'tbmm' then 3 when 'bel' then 5 else 6 end as sira,
           (select i.ad from oyun.iller i where i.id = m.il_id) as il
      from oyun.makamlar m
     where m.bit is null and m.tur in ('cb_yardimcisi', 'bakan', 'tbmm', 'bel', 'elci')
    union all
    select a.hedef, 'vali', i.ad || ' Valisi', 4, i.ad
      from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
     where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
  ) h join oyun.profiller p on p.id = h.user_id and not p.yasakli
  order by h.user_id, h.sira, h.unvan
$$;

create or replace function oyun.km_durum(g oyun.gorusme, t timestamptz) returns text
language sql immutable set search_path = '' as $$
  select case when g.durum = 'iptal' then 'iptal' when g.durum = 'bitti' or t >= g.bit then 'bitti' when t >= g.bas then 'canli' else 'planli' end
$$;

create or replace function oyun.km_kararlar(gid bigint, u uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'sira', k.sira, 'metin', k.metin, 'zaman', k.zaman,
      'imza', (select count(*) from oyun.kriz_karar_tutum x where x.karar_id = k.id and x.tutum = 'imza'),
      'serh', (select count(*) from oyun.kriz_karar_tutum x where x.karar_id = k.id and x.tutum = 'serh'),
      'benim', (select x.tutum from oyun.kriz_karar_tutum x where x.karar_id = k.id and x.user_id = u)) order by k.sira), '[]'::jsonb)
    from oyun.kriz_karar k where k.gorusme_id = gid
$$;

create or replace function oyun.km_json(g oyun.gorusme, u uuid, t timestamptz) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', g.id,
    'konu', case when g.gizli then 'Bu içerik oyun yönetimince kaldırıldı.' else g.konu end,
    'gundem', case when g.gizli then null else g.aciklama end,
    'bas', g.bas, 'bit', g.bit, 'sure_dk', (extract(epoch from (g.bit - g.bas)) / 60)::int,
    'durum', oyun.km_durum(g, t), 'sonuc', g.sonuc, 'iptal_neden', g.iptal_neden,
    'kamu', k.kamu, 'uzatildi', k.uzatildi, 'davetli', k.davetli,
    'cb', oyun.gr_kisi(g.acan), 'cb_miyim', g.acan = u,
    'gelecek', (select count(*) from oyun.kriz_cagri c where c.gorusme_id = g.id and c.yanit = 'gelecek'),
    'mazeret', (select count(*) from oyun.kriz_cagri c where c.gorusme_id = g.id and c.yanit = 'mazeret'),
    'giren', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and x.girdi is not null),
    'karar', (select count(*) from oyun.kriz_karar x where x.gorusme_id = g.id),
    'benim', (select jsonb_build_object('unvan', c.unvan, 'yanit', c.yanit, 'girdi', x.girdi is not null)
                from oyun.kriz_cagri c join oyun.gorusme_katilimci x on x.gorusme_id = c.gorusme_id and x.user_id = c.user_id
               where c.gorusme_id = g.id and c.user_id = u),
    'girebilir', g.durum in ('kabul', 'bitti') and t >= g.bas - make_interval(mins => (select a.erken_giris_dk from oyun.gorusme_ayar a where a.id))
                 and exists (select 1 from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.user_id = u))
    from oyun.kriz_masasi k where k.gorusme_id = g.id
$$;

-- Gündem kartı için: oyuncunun sıradaki (planlı ya da süren) Kriz Masası
create or replace function oyun.km_ozet(u uuid, t timestamptz) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', g.id, 'konu', g.konu, 'bas', g.bas, 'bit', g.bit, 'cb_miyim', g.acan = u, 'girdi', x.girdi is not null,
           'mazeret', coalesce((select c.yanit = 'mazeret' from oyun.kriz_cagri c where c.gorusme_id = g.id and c.user_id = u), false))
    from oyun.gorusme_katilimci x join oyun.gorusme g on g.id = x.gorusme_id
   where x.user_id = u and g.tur = 'kriz' and g.durum = 'kabul' and g.bit > t and not g.gizli
   order by g.bas limit 1
$$;

create or replace function oyun.km_engel(p oyun.profiller, t timestamptz) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken Kriz Masası işlemi yapamazsın.'; end if;
  if p.susturma_bitis is not null and p.susturma_bitis > t then
    raise exception 'Hesabın % tarihine kadar susturulmuş; bu sürede Kriz Masası işlemi yapamazsın.', oyun.gr_tr(p.susturma_bitis); end if;
  if p.adliye_susturma_bitis is not null and p.adliye_susturma_bitis > t then
    raise exception 'Mahkeme kararıyla % tarihine kadar susturuldun; bu sürede Kriz Masası işlemi yapamazsın.', oyun.gr_tr(p.adliye_susturma_bitis); end if;
end $$;

-- ---------------------------------------------------------------- 3. oyuncu işlevleri
create or replace function public.kriz_masasi_adaylar() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if oyun.km_cb() is distinct from p.id then raise exception 'Kriz Masası''nı yalnız Cumhurbaşkanı toplar.'; end if;
  return jsonb_build_object('kisiler', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad),
        'unvan', l.unvan, 'grup', l.grup, 'il', l.il, 'parti', (select pa.kisa from oyun.partiler pa where pa.id = pr.parti_id),
        'aktif', pr.son_gorulme > oyun.simdi() - interval '24 hours') order by l.sira, l.unvan)
      from oyun.kriz_makam_listesi() l join oyun.profiller pr on pr.id = l.user_id where l.user_id <> p.id), '[]'::jsonb));
end $$;

create or replace function public.kriz_masasi_kur(p_konu text, p_gundem text, p_bas timestamptz, p_sure integer, p_kisiler text[], p_kamu boolean default true)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar();
        v_konu text; v_gundem text; v_bas timestamptz; v_bit timestamptz; gid bigint; n int; n_istenen int; v_ad text; v_gun date;
begin
  if not a.acik and not coalesce(p.yonetici, false) then raise exception 'Kriz Masası şu an kapalı.'; end if;
  if oyun.km_cb() is distinct from p.id then raise exception 'Kriz Masası''nı yalnız Cumhurbaşkanı toplar.'; end if;
  perform oyun.km_engel(p, t);
  v_konu := oyun.gr_metin(p_konu, 120, 'Konu', 10);
  v_gundem := oyun.gr_metin(p_gundem, 500, 'Gündem notu');
  if p_sure is null or p_sure not in (15, 30, 45, 60, 90) then raise exception 'Süre 15, 30, 45, 60 ya da 90 dakika olabilir.'; end if;
  -- Saat verilmezse "acil": en erken saate (5'in katına yuvarlanır)
  v_bas := case when p_bas is null then oyun.gr_saat(t + make_interval(mins => a.en_erken_dk + 4, secs => 59)) else oyun.gr_saat(p_bas) end;
  if v_bas < t + make_interval(mins => a.en_erken_dk - 1) then
    raise exception 'Toplantı en erken % dakika sonrasına kurulur; çağrılanların bildirimi görüp gelmesi için.', a.en_erken_dk; end if;
  if v_bas > t + make_interval(hours => a.en_gec_saat) then raise exception 'Toplantı en geç % saat sonrasına kurulabilir.', a.en_gec_saat; end if;
  v_bit := v_bas + make_interval(mins => p_sure);
  perform pg_advisory_xact_lock(hashtext('kriz_masasi_kur'));
  if exists (select 1 from oyun.gorusme g where g.tur = 'kriz' and g.acan = p.id and g.durum = 'kabul' and g.bit > t) then
    raise exception 'Planlı ya da süren bir Kriz Masan var. Yenisini o bittikten (ya da iptal edildikten) sonra kurabilirsin.'; end if;
  v_gun := (t at time zone 'Europe/Istanbul')::date;
  if (select count(*) from oyun.gorusme g where g.tur = 'kriz' and g.acan = p.id and (g.olusturma at time zone 'Europe/Istanbul')::date = v_gun) >= a.gunluk then
    raise exception 'Bir günde en çok % Kriz Masası toplanabilir. Yarın yeniden kurabilirsin.', a.gunluk; end if;
  select count(distinct x) into n_istenen from unnest(coalesce(p_kisiler, '{}')) x where btrim(x) <> '';
  if n_istenen < 1 then raise exception 'En az bir makam çağırmalısın.'; end if;
  if n_istenen > a.kapasite then raise exception 'Bir Kriz Masası''na en çok % makam çağrılabilir.', a.kapasite; end if;
  insert into oyun.gorusme(tur, durum, acan, acan_sifat, acan_unvan, acan_kurum, konu, aciklama, bas, bit, yanit_at, olusturma, hatirlatildi)
  values ('kriz', 'kabul', p.id, 'cb', 'Cumhurbaşkanı', 'Cumhurbaşkanlığı', v_konu, v_gundem, v_bas, v_bit, t, t,
          v_bas <= t + make_interval(mins => a.hatirlat_dk + 5))
  returning id into gid;
  insert into oyun.kriz_cagri(gorusme_id, user_id, unvan, grup, sira)
  select gid, l.user_id, l.unvan, l.grup, l.sira
    from oyun.kriz_makam_listesi() l join oyun.profiller pr on pr.id = l.user_id
   where pr.kad = any(p_kisiler) and l.user_id <> p.id;
  get diagnostics n = row_count;
  if n <> n_istenen then raise exception 'Seçtiklerinden biri artık o makamda değil. Listeyi yenileyip yeniden dene.'; end if;
  insert into oyun.kriz_masasi(gorusme_id, kamu, davetli) values (gid, coalesce(p_kamu, true), n);
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) values (gid, p.id, 'acan', true, t);
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme)
  select gid, c.user_id, 'muhatap', false, t from oyun.kriz_cagri c where c.gorusme_id = gid;
  v_ad := oyun.gorunen_ad(p.id);
  insert into oyun.bildirimler(user_id, zaman, metin)
  select c.user_id, t, format('Cumhurbaşkanı %s seni Cumhurbaşkanlığı Kriz Masası''na çağırdı (%s sıfatınla). Konu: "%s". Toplantı %s tarihinde başlar, %s dakika sürer. Nerede: Menü › Devlet › Kriz Masası. Saati gelince oradaki "Katıl" düğmesine dokun, toplantı odası açılır. Gelemeyeceksen aynı ekrandan mazeret bildir.',
           v_ad, c.unvan, v_konu, oyun.gr_tr(v_bas), p_sure)
    from oyun.kriz_cagri c where c.gorusme_id = gid;
  if coalesce(p_kamu, true) then
    perform oyun.olay('makam', format('Cumhurbaşkanı %s, "%s" gündemiyle Kriz Masası''nı topluyor: %s makam %s tarihli toplantıya çağrıldı.', v_ad, v_konu, n, oyun.gr_tr(v_bas)), null, null, t);
  end if;
  return jsonb_build_object('tamam', true, 'id', gid, 'bas', v_bas, 'bit', v_bit, 'davetli', n);
end $$;

create or replace function public.kriz_masasi_merkez() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar(); v_cb uuid := oyun.km_cb(); v_gun date; n_bugun int := 0;
begin
  v_gun := (t at time zone 'Europe/Istanbul')::date;
  if v_cb = p.id then
    select count(*) into n_bugun from oyun.gorusme g where g.tur = 'kriz' and g.acan = p.id and (g.olusturma at time zone 'Europe/Istanbul')::date = v_gun;
  end if;
  return jsonb_build_object('simdi', t, 'acik', a.acik, 'cb_miyim', v_cb is not null and v_cb = p.id,
    'cb', case when v_cb is not null then oyun.gr_kisi(v_cb) end,
    'cagrilabilir_miyim', exists (select 1 from oyun.kriz_makam_listesi() l where l.user_id = p.id),
    'ayar', jsonb_build_object('en_erken_dk', a.en_erken_dk, 'en_gec_saat', a.en_gec_saat, 'gunluk', a.gunluk, 'kapasite', a.kapasite, 'karar_sinir', a.karar_sinir,
      'uzatma_dk', a.uzatma_dk, 'tutum_saat', a.tutum_saat, 'erken_giris_dk', (select x.erken_giris_dk from oyun.gorusme_ayar x where x.id)),
    'bugun_kalan', greatest(0, a.gunluk - n_bugun),
    'masalar', coalesce((select jsonb_agg(oyun.km_json(g, p.id, t) order by (g.durum = 'kabul' and g.bit > t) desc, case when g.durum = 'kabul' and g.bit > t then g.bas end, g.bas desc)
        from (select g.* from oyun.gorusme g join oyun.gorusme_katilimci x on x.gorusme_id = g.id and x.user_id = p.id
               where g.tur = 'kriz' and ((g.durum = 'kabul' and g.bit > t) or g.bas > t - interval '14 days')
               order by g.bas desc limit 30) g), '[]'::jsonb),
    'kamu', coalesce((select jsonb_agg(oyun.km_json(g, p.id, t) || jsonb_build_object('kararlar', oyun.km_kararlar(g.id, p.id)) order by g.bit desc)
        from (select g.* from oyun.gorusme g join oyun.kriz_masasi k on k.gorusme_id = g.id
               where g.tur = 'kriz' and g.durum = 'bitti' and g.sonuc = 'gerceklesti' and k.kamu and not g.gizli and g.bit > t - interval '30 days'
                 and exists (select 1 from oyun.kriz_karar kk where kk.gorusme_id = g.id)
                 and not exists (select 1 from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.user_id = p.id)
               order by g.bit desc limit 10) g), '[]'::jsonb));
end $$;

create or replace function public.kriz_masasi_detay(p_id bigint) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar(); g oyun.gorusme; k oyun.kriz_masasi; x oyun.gorusme_katilimci;
        v_ic boolean; v_mod boolean; canli boolean;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz';
  if g.id is null then raise exception 'Kriz Masası bulunamadı.'; end if;
  select * into k from oyun.kriz_masasi where gorusme_id = g.id;
  select * into x from oyun.gorusme_katilimci where gorusme_id = g.id and user_id = p.id;
  v_ic := x.user_id is not null;
  v_mod := coalesce(p.yonetici, false) or coalesce(oyun.yetkili(p.id, 'sikayet'), false);
  if not v_ic and not v_mod and not (k.kamu and g.durum = 'bitti' and g.sonuc = 'gerceklesti' and not g.gizli) then
    raise exception 'Bu Kriz Masası''nın ayrıntısı yalnız çağrılanlara açıktır.'; end if;
  canli := g.durum = 'kabul' and t >= g.bas and t < g.bit;
  return oyun.km_json(g, p.id, t) || jsonb_build_object('simdi', t, 'ic', v_ic,
    'kararlar', case when g.gizli and not v_mod then '[]'::jsonb else oyun.km_kararlar(g.id, p.id) end,
    'katilimcilar', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'unvan', c.unvan, 'grup', c.grup,
          'yanit', c.yanit, 'yanit_not', case when v_ic or v_mod then c.yanit_not end, 'girdi', y.girdi is not null, 'soz', y.mesaj > 0) order by c.sira, c.unvan)
        from oyun.kriz_cagri c join oyun.profiller pr on pr.id = c.user_id
        join oyun.gorusme_katilimci y on y.gorusme_id = c.gorusme_id and y.user_id = c.user_id
       where c.gorusme_id = g.id), '[]'::jsonb),
    'cb_girdi', (select y.girdi is not null from oyun.gorusme_katilimci y where y.gorusme_id = g.id and y.user_id = g.acan),
    'tutum_son', g.bit + make_interval(hours => a.tutum_saat),
    'yapabilirim', jsonb_build_object(
      'karar', g.acan = p.id and canli and (select count(*) from oyun.kriz_karar kk where kk.gorusme_id = g.id) < a.karar_sinir,
      'uzat', g.acan = p.id and canli and not k.uzatildi,
      'bitir', g.acan = p.id and canli and t >= g.bas + interval '5 minutes',
      'iptal', g.acan = p.id and g.durum = 'kabul' and t < g.bas,
      'yanit', v_ic and g.acan <> p.id and g.durum = 'kabul' and t < g.bit and x.girdi is null,
      'tutum', v_ic and g.acan <> p.id and x.girdi is not null and g.durum in ('kabul', 'bitti') and t < g.bit + make_interval(hours => a.tutum_saat)));
end $$;

create or replace function public.kriz_masasi_yanit(p_id bigint, p_yanit text, p_not text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; v_not text;
begin
  if p_yanit is null or p_yanit not in ('gelecek', 'mazeret') then raise exception 'Geçersiz yanıt.'; end if;
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz';
  if g.id is null or not exists (select 1 from oyun.kriz_cagri c where c.gorusme_id = p_id and c.user_id = p.id) then raise exception 'Bu Kriz Masası''na çağrılmadın.'; end if;
  if g.durum <> 'kabul' or t >= g.bit then raise exception 'Bu toplantı bitti ya da iptal edildi.'; end if;
  v_not := case when p_yanit = 'mazeret' then oyun.gr_metin(p_not, 200, 'Mazeret notu') end;
  update oyun.kriz_cagri set yanit = p_yanit, yanit_not = v_not, yanit_at = t where gorusme_id = p_id and user_id = p.id;
  return jsonb_build_object('tamam', true, 'yanit', p_yanit);
end $$;

create or replace function public.kriz_masasi_gir(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); g oyun.gorusme;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz';
  if g.id is null then raise exception 'Kriz Masası bulunamadı.'; end if;
  if g.durum = 'iptal' then raise exception 'Bu toplantı iptal edildi.'; end if;
  if not exists (select 1 from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.user_id = p.id) then
    raise exception 'Bu Kriz Masası''na çağrılmadın; toplantı odası yalnız çağrılan makamlara açıktır.'; end if;
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken toplantıya katılamazsın.'; end if;
  return public.gorusme_gir(p_id) || jsonb_build_object('konu', g.konu, 'cb_miyim', g.acan = p.id);
end $$;

create or replace function public.kriz_karar_yaz(p_id bigint, p_metin text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar(); g oyun.gorusme; m text; v_sira int; v_id bigint;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz' for update;
  if g.id is null then raise exception 'Kriz Masası bulunamadı.'; end if;
  if g.acan <> p.id then raise exception 'Kararı toplantıyı yöneten Cumhurbaşkanı yazar.'; end if;
  if g.durum <> 'kabul' or t < g.bas or t >= g.bit then raise exception 'Karar yalnız toplantı sürerken yazılır.'; end if;
  perform oyun.km_engel(p, t);
  select coalesce(max(k.sira), 0) + 1 into v_sira from oyun.kriz_karar k where k.gorusme_id = g.id;
  if v_sira > a.karar_sinir then raise exception 'Bir toplantıda en çok % karar alınabilir.', a.karar_sinir; end if;
  m := oyun.gr_metin(p_metin, 400, 'Karar', 10);
  insert into oyun.kriz_karar(gorusme_id, sira, metin, zaman) values (g.id, v_sira, m, t) returning id into v_id;
  -- Karar toplantı odasına da düşer: herkes anında görür
  perform set_config('oyun.gr_sistem', '1', true);
  insert into oyun.mesajlar(kanal, user_id, metin, zaman) values ('gr:' || g.id, p.id, 'KARAR ' || v_sira || ': ' || m, t);
  perform set_config('oyun.gr_sistem', '', true);
  return jsonb_build_object('tamam', true, 'id', v_id, 'sira', v_sira);
end $$;

create or replace function public.kriz_karar_tutum(p_karar bigint, p_tutum text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar(); k oyun.kriz_karar; g oyun.gorusme;
begin
  if p_tutum is not null and p_tutum not in ('imza', 'serh') then raise exception 'Geçersiz seçim.'; end if;
  select * into k from oyun.kriz_karar where id = p_karar;
  if k.id is null then raise exception 'Karar bulunamadı.'; end if;
  select * into g from oyun.gorusme where id = k.gorusme_id;
  if not exists (select 1 from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.user_id = p.id and x.taraf = 'muhatap' and x.girdi is not null) then
    raise exception 'Kararları yalnız toplantıya katılan makamlar imzalar ya da şerh düşer.'; end if;
  if g.durum not in ('kabul', 'bitti') or t >= g.bit + make_interval(hours => a.tutum_saat) then raise exception 'Bu karar için imza süresi doldu.'; end if;
  if p_tutum is null then
    delete from oyun.kriz_karar_tutum where karar_id = k.id and user_id = p.id;
  else
    insert into oyun.kriz_karar_tutum(karar_id, user_id, tutum, zaman) values (k.id, p.id, p_tutum, t)
    on conflict (karar_id, user_id) do update set tutum = excluded.tutum, zaman = excluded.zaman;
  end if;
  return jsonb_build_object('tamam', true, 'tutum', p_tutum);
end $$;

create or replace function public.kriz_masasi_uzat(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kriz_masasi_ayar := oyun.km_ayar(); g oyun.gorusme; k oyun.kriz_masasi;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz' for update;
  if g.id is null or g.acan <> p.id then raise exception 'Toplantıyı yalnız toplayan Cumhurbaşkanı uzatır.'; end if;
  if g.durum <> 'kabul' or t < g.bas or t >= g.bit then raise exception 'Yalnız süren toplantı uzatılır.'; end if;
  select * into k from oyun.kriz_masasi where gorusme_id = g.id;
  if k.uzatildi then raise exception 'Toplantı bir kez uzatılabilir.'; end if;
  update oyun.gorusme set bit = bit + make_interval(mins => a.uzatma_dk) where id = g.id;
  update oyun.kriz_masasi set uzatildi = true where gorusme_id = g.id;
  return jsonb_build_object('tamam', true, 'bit', g.bit + make_interval(mins => a.uzatma_dk));
end $$;

create or replace function public.kriz_masasi_bitir(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz' for update;
  if g.id is null or g.acan <> p.id then raise exception 'Toplantıyı yalnız toplayan Cumhurbaşkanı bitirir.'; end if;
  if g.durum <> 'kabul' or t < g.bas or t >= g.bit then raise exception 'Yalnız süren toplantı bitirilir.'; end if;
  if t < g.bas + interval '5 minutes' then raise exception 'Toplantıyı başladıktan en az 5 dakika sonra bitirebilirsin.'; end if;
  update oyun.gorusme set bit = t where id = g.id;
  perform oyun.gorusme_kapat(g.id, t);
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.kriz_masasi_iptal(p_id bigint, p_neden text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme; v_neden text;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'kriz' for update;
  if g.id is null or g.acan <> p.id then raise exception 'Toplantıyı yalnız toplayan Cumhurbaşkanı iptal eder.'; end if;
  if g.durum <> 'kabul' or t >= g.bas then raise exception 'Başlamış ya da bitmiş toplantı iptal edilemez.'; end if;
  v_neden := oyun.gr_metin(p_neden, 200, 'Gerekçe');
  update oyun.gorusme set durum = 'iptal', iptal_eden = p.id, iptal_at = t, iptal_neden = v_neden where id = g.id;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select c.user_id, t, format('Cumhurbaşkanlığı Kriz Masası iptal edildi: %s tarihli "%s" toplantısı yapılmayacak.%s', oyun.gr_tr(g.bas), g.konu, coalesce(' Gerekçe: ' || v_neden, ''))
    from oyun.kriz_cagri c where c.gorusme_id = g.id;
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- 4. kapanış ve zamanlayıcı
create or replace function oyun.kriz_masasi_kapat(g oyun.gorusme, t timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare k oyun.kriz_masasi; a oyun.kriz_masasi_ayar := oyun.km_ayar(); n_giren int; cb_var boolean; n_karar int; v_sonuc text; r record; v_kararlar text; v_ad text;
begin
  select * into k from oyun.kriz_masasi where gorusme_id = g.id;
  select count(*) filter (where x.taraf = 'muhatap' and x.girdi is not null), coalesce(bool_or(x.girdi is not null) filter (where x.taraf = 'acan'), false)
    into n_giren, cb_var from oyun.gorusme_katilimci x where x.gorusme_id = g.id;
  select count(*), string_agg(kk.sira || ') ' || kk.metin, E'\n' order by kk.sira) into n_karar, v_kararlar from oyun.kriz_karar kk where kk.gorusme_id = g.id;
  v_sonuc := case when cb_var and n_giren > 0 then 'gerceklesti' when cb_var then 'muhatap_gelmedi' when n_giren > 0 then 'acan_gelmedi' else 'kimse_gelmedi' end;
  update oyun.gorusme set durum = 'bitti', sonuc = v_sonuc, katilimci_sayi = n_giren where id = g.id;
  v_ad := oyun.gorunen_ad(g.acan);
  if v_sonuc = 'gerceklesti' then
    for r in select x.user_id from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.mesaj > 0 loop
      begin perform oyun.kidem_ekle(r.user_id, 'gorusme'); exception when others then null; end;
    end loop;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select x.user_id, t, case when n_karar > 0
        then format('Cumhurbaşkanlığı Kriz Masası sona erdi ("%s"): %s karar alındı. Kararları Menü › Devlet › Kriz Masası ekranında okuyabilir, %s saat içinde imzalayabilir ya da şerh düşebilirsin.', g.konu, n_karar, a.tutum_saat)
        else format('Cumhurbaşkanlığı Kriz Masası sona erdi ("%s"). Toplantıda karar alınmadı; konuşulanlar Menü › Devlet › Kriz Masası ekranındaki toplantı odasında 30 gün okunabilir.', g.konu) end
      from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and x.girdi is not null;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select x.user_id, t, format('Cumhurbaşkanlığı Kriz Masası''na ("%s") çağrılmıştın ama katılmadın. %s', g.konu,
        case when n_karar > 0 then 'Alınan ' || n_karar || ' kararı Menü › Devlet › Kriz Masası ekranında okuyabilirsin.' else 'Toplantıda karar alınmadı.' end)
      from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and x.girdi is null;
    perform oyun.bildir(g.acan, format('Kriz Masan sona erdi ("%s"): çağırdığın %s makamdan %s tanesi katıldı, %s karar alındı. Tutanak: Menü › Devlet › Kriz Masası.', g.konu, k.davetli, n_giren, n_karar), t);
    if k.kamu and not g.gizli then
      perform oyun.olay('makam', format('Cumhurbaşkanlığı Kriz Masası toplandı: "%s". %s makam katıldı, %s karar alındı.', g.konu, n_giren, n_karar), null, null, t);
      if n_karar > 0 then
        perform oyun.ajans_yayinla('kriz-masasi-' || g.id, 'gundem',
          format('Cumhurbaşkanlığı Kriz Masası toplandı: "%s"', g.konu),
          format('Cumhurbaşkanı %s başkanlığındaki toplantıya %s makam katıldı; %s karar alındı.', v_ad, n_giren, n_karar),
          format(E'Cumhurbaşkanı %s, "%s" gündemiyle Kriz Masası''nı topladı. Çağrılan %s makamdan %s tanesi toplantıya katıldı.\n\nAlınan kararlar:\n%s', v_ad, g.konu, k.davetli, n_giren, v_kararlar),
          70, null, null, t);
      end if;
    end if;
  elsif v_sonuc = 'acan_gelmedi' then
    perform oyun.bildir(g.acan, format('Topladığın Kriz Masası''na ("%s") katılmadın; %s makam seni bekledi.', g.konu, n_giren), t);
    insert into oyun.bildirimler(user_id, zaman, metin)
    select x.user_id, t, format('Cumhurbaşkanlığı Kriz Masası ("%s") yapılamadı: Cumhurbaşkanı toplantıya katılmadı.', g.konu)
      from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and x.girdi is not null;
  else
    perform oyun.bildir(g.acan, format('Kriz Masan ("%s") sona erdi; çağırdığın makamlardan katılan olmadı.', g.konu), t);
  end if;
end $$;

create or replace function oyun.kriz_masasi_tick(t timestamptz default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g oyun.gorusme; a oyun.kriz_masasi_ayar := oyun.km_ayar(); n_hat int := 0; n_ac int := 0; n_ipt int := 0;
begin
  t := coalesce(t, oyun.simdi());
  if not pg_try_advisory_xact_lock(hashtext('kriz_masasi_tick')) then return jsonb_build_object('mesgul', true); end if;
  -- 1) Hatırlatma (başlamaya 10 dk kala); Cumhurbaşkanı değiştiyse toplantı düşer
  for g in select * from oyun.gorusme x where x.tur = 'kriz' and x.durum = 'kabul' and not x.hatirlatildi and x.bas > t and x.bas <= t + make_interval(mins => a.hatirlat_dk) order by x.bas limit 20 loop
    begin
      if oyun.km_cb() is distinct from g.acan then
        update oyun.gorusme set durum = 'iptal', iptal_at = t, iptal_neden = 'Cumhurbaşkanı değişti.', hatirlatildi = true where id = g.id;
        insert into oyun.bildirimler(user_id, zaman, metin)
        select x.user_id, t, format('Cumhurbaşkanlığı Kriz Masası iptal oldu: %s tarihli "%s" toplantısı, Cumhurbaşkanı değiştiği için yapılmayacak.', oyun.gr_tr(g.bas), g.konu)
          from oyun.gorusme_katilimci x where x.gorusme_id = g.id;
        n_ipt := n_ipt + 1;
        continue;
      end if;
      update oyun.gorusme set hatirlatildi = true where id = g.id;
      insert into oyun.bildirimler(user_id, zaman, metin)
      select x.user_id, t, format('Cumhurbaşkanlığı Kriz Masası %s dakika içinde başlıyor (saat %s, "%s"). Menü › Devlet › Kriz Masası ekranından "Katıl"a dokun.',
          a.hatirlat_dk, to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), g.konu)
        from oyun.gorusme_katilimci x
       where x.gorusme_id = g.id and not exists (select 1 from oyun.kriz_cagri c where c.gorusme_id = g.id and c.user_id = x.user_id and c.yanit = 'mazeret');
      n_hat := n_hat + 1;
    exception when others then raise warning 'kriz_masasi_tick hatırlat %: %', g.id, sqlerrm;
    end;
  end loop;
  -- 2) Açılış: henüz odaya girmeyenlere haber
  for g in select * from oyun.gorusme x where x.tur = 'kriz' and x.durum = 'kabul' and not x.acildi and x.bas <= t order by x.bas limit 20 loop
    begin
      update oyun.gorusme set acildi = true, hatirlatildi = true where id = g.id;
      if t < g.bit then
        insert into oyun.bildirimler(user_id, zaman, metin)
        select x.user_id, t, format('Cumhurbaşkanlığı Kriz Masası başladı ("%s"); toplantı odası %s dakika açık. Menü › Devlet › Kriz Masası ekranından "Katıl"a dokun.',
            g.konu, greatest(1, (extract(epoch from (g.bit - t)) / 60)::int))
          from oyun.gorusme_katilimci x
         where x.gorusme_id = g.id and x.girdi is null
           and not exists (select 1 from oyun.kriz_cagri c where c.gorusme_id = g.id and c.user_id = x.user_id and c.yanit = 'mazeret');
      end if;
      n_ac := n_ac + 1;
    exception when others then raise warning 'kriz_masasi_tick aç %: %', g.id, sqlerrm;
    end;
  end loop;
  return jsonb_build_object('hatirlatilan', n_hat, 'acilan', n_ac, 'iptal', n_ipt);
end $$;

insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select 'kriz_masasi', 139, true, 'select oyun.kriz_masasi_tick()', 0, 1
where not exists (select 1 from oyun.zamanlayici_adim where adim = 'kriz_masasi');

-- ---------------------------------------------------------------- 5. görüşme altyapısına yamalar
create or replace function oyun.gr_baslik(gid bigint) returns text
language sql stable set search_path = '' as $$
  select case g.tur
    when 'kriz' then 'Kriz Masası · ' || case when g.gizli then 'Cumhurbaşkanlığı' else g.konu end /*KM_BASLIK*/
    when 'ziyaret' then oyun.gr_ziyaret_ad(g.ziyaret_tur) || ' · ' || coalesce((select i.ad from oyun.iller i where i.id = g.il_id), '')
    when 'heyet' then 'Heyet Görüşmesi · ' || coalesce(g.acan_kurum, oyun.gorunen_ad(g.acan)) || ' ↔ ' || coalesce(g.muhatap_unvan, oyun.gorunen_ad(g.muhatap))
    else 'Görüşme · ' || oyun.gorunen_ad(g.acan) || ' ↔ ' || oyun.gorunen_ad(g.muhatap) end
  from oyun.gorusme g where g.id = gid
$$;

do $yama$
declare r record; d text; y text; i int;
  -- (şema, işlev, işaret, [aranan, yerine]...)
  yamalar constant jsonb := jsonb_build_array(
    jsonb_build_object('s', 'oyun', 'f', 'gorusme_kapat', 'm', '/*KM_KAPAT*/', 'y', jsonb_build_array(
      jsonb_build_array('  if g.id is null or g.durum <> ''kabul'' or g.bit > t then return; end if;',
                        E'  if g.id is null or g.durum <> ''kabul'' or g.bit > t then return; end if;\n  if g.tur = ''kriz'' then perform oyun.kriz_masasi_kapat(g, t); return; end if; /*KM_KAPAT*/'))),
    jsonb_build_object('s', 'oyun', 'f', 'gorusme_tick', 'm', '/*KM_TICK*/', 'y', jsonb_build_array(
      jsonb_build_array('where x.durum = ''kabul'' and not x.hatirlatildi and', 'where x.tur <> ''kriz'' /*KM_TICK*/ and x.durum = ''kabul'' and not x.hatirlatildi and'),
      jsonb_build_array('where x.durum = ''kabul'' and not x.acildi and', 'where x.tur <> ''kriz'' and x.durum = ''kabul'' and not x.acildi and'))),
    jsonb_build_object('s', 'public', 'f', 'gorusme_merkez', 'm', '/*KM_MERKEZ*/', 'y', jsonb_build_array(
      jsonb_build_array('where g.durum = ''kabul'' and g.bit > t and (k.taraf', 'where g.tur <> ''kriz'' /*KM_MERKEZ*/ and g.durum = ''kabul'' and g.bit > t and (k.taraf'),
      jsonb_build_array('where (g.durum in (''bitti'', ''red'', ''iptal'', ''suresi_doldu'') or', 'where g.tur <> ''kriz'' and (g.durum in (''bitti'', ''red'', ''iptal'', ''suresi_doldu'') or'))),
    jsonb_build_object('s', 'public', 'f', 'gorusme_ozet', 'm', '/*KM_OZET*/', 'y', jsonb_build_array(
      jsonb_build_array('where g.durum = ''kabul'' and g.bit > t and g.bas < t + interval ''24 hours'' and (k.taraf', 'where g.tur <> ''kriz'' /*KM_OZET*/ and g.durum = ''kabul'' and g.bit > t and g.bas < t + interval ''24 hours'' and (k.taraf'),
      jsonb_build_array('from oyun.gorusme g where g.tur <> ''ziyaret'' and g.durum = ''bitti''', 'from oyun.gorusme g where g.tur not in (''ziyaret'', ''kriz'') and g.durum = ''bitti'''))),
    jsonb_build_object('s', 'public', 'f', 'gorusme_beyan', 'm', '/*KM_BEYAN*/', 'y', jsonb_build_array(
      jsonb_build_array('if g.id is null or g.tur = ''ziyaret'' or', 'if g.id is null or g.tur in (''ziyaret'', ''kriz'') /*KM_BEYAN*/ or'))),
    jsonb_build_object('s', 'public', 'f', 'kurum_anket_ozet', 'm', '/*KM_GUNDEM*/', 'y', jsonb_build_array(
      jsonb_build_array('''gorev'', exists (select 1 from oyun.rp_makamlar(u) r where r.makam <> ''asgari_kom''));',
                        '''gorev'', exists (select 1 from oyun.rp_makamlar(u) r where r.makam <> ''asgari_kom''), ''kriz'', oyun.km_ozet(u, t) /*KM_GUNDEM*/);'))));
begin
  for r in select x from jsonb_array_elements(yamalar) x loop
    select pg_get_functiondef(p.oid) into d from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = r.x->>'s' and p.proname = r.x->>'f';
    if d is null then raise exception 'Yama: %.% bulunamadı.', r.x->>'s', r.x->>'f'; end if;
    if position(r.x->>'m' in d) > 0 then continue; end if;
    y := d;
    for i in 0 .. jsonb_array_length(r.x->'y') - 1 loop
      if (length(d) - length(replace(d, r.x->'y'->i->>0, ''))) / length(r.x->'y'->i->>0) <> 1 then
        raise exception 'Yama: %.% içinde % numaralı yama noktası tek değil ya da yok.', r.x->>'s', r.x->>'f', i + 1; end if;
      y := replace(y, r.x->'y'->i->>0, r.x->'y'->i->>1);
    end loop;
    execute y;
  end loop;
end $yama$;

-- ---------------------------------------------------------------- 6. moderasyon: anket denetimi
create or replace function public.mod_kurum_anketler() returns jsonb
language plpgsql stable security definer set search_path = 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('simdi', t,
    'acik', coalesce((select jsonb_agg(x.j order by x.zaman desc) from (
        select a.zaman, jsonb_build_object('id', a.id, 'kurum', a.kurum, 'kapsam', a.kapsam, 'tur', a.tur,
            'kurum_ad', case a.kurum when 'parti' then (select pa.kisa from oyun.partiler pa where pa.id = a.kurum_id) else 'Baro' end,
            'il', (select i.ad from oyun.iller i where i.id = a.il_id),
            'soru', a.soru, 'aciklama', a.aciklama, 'secenekler', to_jsonb(a.secenekler), 'zaman', a.zaman, 'bit', a.bit, 'bitti', a.bit <= t,
            'acan', (select pr.kad from oyun.profiller pr where pr.id = a.acan), 'acan_unvan', a.acan_unvan,
            'oy', (select count(*) from oyun.kurum_anket_oy o where o.anket_id = a.id)) j
          from oyun.kurum_anket a where not a.kaldirildi and (a.bit > t or a.zaman > t - interval '7 days')
        union all
        select x.zaman, jsonb_build_object('id', x.id, 'kurum', 'dernek', 'kapsam', x.kapsam, 'tur', 'gorus',
            'kurum_ad', (select d.ad from oyun.dernekler d where d.id = x.dernek_id), 'il', null,
            'soru', x.soru, 'aciklama', null, 'secenekler', to_jsonb(x.secenekler), 'zaman', x.zaman, 'bit', x.bit, 'bitti', x.bit <= t,
            'acan', (select pr.kad from oyun.profiller pr where pr.id = x.acan), 'acan_unvan', 'Dernek yönetimi',
            'oy', (select count(*) from oyun.dernek_oylama_oy o where o.oylama_id = x.id)) j
          from oyun.dernek_oylama x where not x.kaldirildi and (x.bit > t or x.zaman > t - interval '7 days')
         order by 1 desc limit 200) x), '[]'::jsonb),
    'kaldirilan', coalesce((select jsonb_agg(x.j order by x.zaman desc) from (
        select a.zaman, jsonb_build_object('id', a.id, 'kurum_ad', case a.kurum when 'parti' then (select pa.kisa from oyun.partiler pa where pa.id = a.kurum_id) else 'Baro' end,
            'soru', a.soru, 'zaman', a.zaman,
            'acan', (select pr.kad from oyun.profiller pr where pr.id = a.acan),
            'kaldiran', (select pr.kad from oyun.profiller pr where pr.id = a.kaldiran)) j
          from oyun.kurum_anket a where a.kaldirildi and a.zaman > t - interval '14 days'
        union all
        select x.zaman, jsonb_build_object('id', x.id, 'kurum_ad', (select d.ad from oyun.dernekler d where d.id = x.dernek_id),
            'soru', x.soru, 'zaman', x.zaman, 'acan', (select pr.kad from oyun.profiller pr where pr.id = x.acan), 'kaldiran', null) j
          from oyun.dernek_oylama x where x.kaldirildi and x.zaman > t - interval '14 days'
         order by 1 desc limit 60) x), '[]'::jsonb));
end $$;

-- Dernek oylamasını kaldırma (parti/baro anketindeki mod_kurum_anket_kaldir'in dernek karşılığı)
create or replace function public.mod_dernek_oylama_kaldir(p_id bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); x oyun.dernek_oylama; g text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(g) < 5 or char_length(g) > 250 then raise exception 'Gerekçe 5-250 karakter olmalı (oylamayı açan görür).'; end if;
  select * into x from oyun.dernek_oylama where id = p_id for update;
  if x.id is null or x.kaldirildi then raise exception 'Oylama bulunamadı ya da zaten kaldırılmış.'; end if;
  update oyun.dernek_oylama set kaldirildi = true where id = x.id;
  if x.acan is not null then
    perform oyun.bildir(x.acan, format('Derneğinde açtığın oylama (“%s”) oyun yönetimince kaldırıldı. Gerekçe: %s (%s)', left(x.soru, 120), g, oyun.mod_imza(p)), t);
  end if;
  perform oyun.mod_log(p, 'icerik_kaldir', oyun.kad(x.acan), format('dernek oylaması #%s · “%s” · %s', x.id, left(x.soru, 60), left(g, 120)));
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- 7. izinler
do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('km_ayar', 'km_cb', 'kriz_makam_listesi', 'km_durum', 'km_kararlar', 'km_json', 'km_ozet', 'km_engel',
                     'kriz_masasi_kapat', 'kriz_masasi_tick'))
               or (n.nspname = 'public' and p.proname in ('kriz_masasi_adaylar', 'kriz_masasi_kur', 'kriz_masasi_merkez', 'kriz_masasi_detay', 'kriz_masasi_yanit',
                     'kriz_masasi_gir', 'kriz_karar_yaz', 'kriz_karar_tutum', 'kriz_masasi_uzat', 'kriz_masasi_bitir', 'kriz_masasi_iptal', 'mod_kurum_anketler', 'mod_dernek_oylama_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;

-- ---------------------------------------------------------------- 8. kendi kendini sınama (başarısızsa hepsi geri alınır)
do $sinama$
declare n int;
begin
  select count(*) into n from pg_proc p join pg_namespace ns on ns.oid = p.pronamespace
   where ((ns.nspname = 'oyun' and p.proname in ('gorusme_kapat', 'gorusme_tick')) or (ns.nspname = 'public' and p.proname in ('gorusme_merkez', 'gorusme_ozet', 'gorusme_beyan', 'kurum_anket_ozet')))
     and position('/*KM_' in pg_get_functiondef(p.oid)) > 0;
  if n <> 6 then raise exception 'Kriz Masası: yamalı işlev sayısı % (6 olmalı).', n; end if;
  perform 1 from oyun.kriz_makam_listesi() limit 1;
  perform oyun.gorusme_tick();
  perform oyun.kriz_masasi_tick();
  if oyun.gr_baslik(-1) is not null then raise exception 'gr_baslik beklenmeyen sonuç.'; end if;
end $sinama$;
