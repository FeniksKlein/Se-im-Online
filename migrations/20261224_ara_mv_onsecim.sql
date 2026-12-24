-- 24.12.2026 · 27 Aralık Pazar milletvekili ara seçimi (Ercan'ın Instagram takvimi; "Gönder" ile onaylandı).
-- 1) Ara seçimde PARTİ ÖN SEÇİMİ: aday yöntemi "ön seçim" olan partide sırayı üyeler oyla belirler; sonra genel başkan
--    listeler kesinleşene kadar sırayı değiştirebilir (kalıcı 06.00 kuralı). "Atama" partilerinde genel başkan,
--    başvurular kapanınca hemen sıralar. Ön seçim saatleri boş olan ara seçimlerde eski usul aynen sürer.
-- 2) PLANLI AÇILIŞ: oyun.ara_mv_plan satırı, önceki ara seçim 'tamam' olunca kendiliğinden açılır.
alter table oyun.ara_mv_secim add column if not exists onsecim_bas timestamptz;
alter table oyun.ara_mv_secim add column if not exists onsecim_bit timestamptz;
alter table oyun.ara_mv_secim add column if not exists onsecim_sonuc timestamptz;
alter table oyun.ara_mv_basvuru add column if not exists on_oy integer;
alter table oyun.ara_mv_basvuru add column if not exists on_sira integer;

create table if not exists oyun.ara_mv_plan (
  id bigint generated always as identity primary key,
  basvuru_bas timestamptz not null, basvuru_bit timestamptz not null,
  onsecim_bas timestamptz, onsecim_bit timestamptz, onsecim_sonuc timestamptz,
  sira_bit timestamptz not null, oy_bas timestamptz not null unique, oy_bit timestamptz not null,
  sonuc_at timestamptz not null, goreve_bas timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'acildi', 'iptal')),
  secim_id bigint references oyun.secimler(id) on delete set null,
  olusturma timestamptz not null default now(),
  check (onsecim_bas is null or (basvuru_bit <= onsecim_bas and onsecim_bas < onsecim_bit and onsecim_bit <= onsecim_sonuc and onsecim_sonuc < sira_bit)));
create table if not exists oyun.ara_mv_yontem (
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  yontem text not null, primary key (secim_id, parti_id));
create table if not exists oyun.ara_mv_on_oy (
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  secmen uuid not null, parti_id bigint not null, il_id smallint not null,
  ids bigint[] not null, zaman timestamptz not null, primary key (secim_id, secmen));
alter table oyun.ara_mv_plan enable row level security;
alter table oyun.ara_mv_yontem enable row level security;
alter table oyun.ara_mv_on_oy enable row level security;
revoke all on oyun.ara_mv_plan, oyun.ara_mv_yontem, oyun.ara_mv_on_oy from public, anon, authenticated;

-- Yöntem, başvurular kapanınca sabitlenir (ortada değiştirilemesin); ön seçimsiz ara seçimde hep 'atama'.
create or replace function oyun.ara_mv_parti_yontem(p_sid bigint, p_parti bigint)
returns text language sql stable set search_path to '' as $f$
  select case when (select a.onsecim_bas from oyun.ara_mv_secim a where a.secim_id = p_sid) is null then 'atama'
    else coalesce((select y.yontem from oyun.ara_mv_yontem y where y.secim_id = p_sid and y.parti_id = p_parti),
                  oyun.parti_yontem(p_parti, 'mv')) end
$f$;

create or replace function oyun.ara_mv_asama(s oyun.secimler, a oyun.ara_mv_secim, t timestamptz)
returns text language sql stable set search_path to '' as $f$
  select case
    when s.id is null then null
    when s.durum <> 'bekliyor' then 'bitti'
    when t < s.basvuru_bas then 'yakinda'
    when t < s.basvuru_bit then 'basvuru'
    when a.kesin_at is null and a.onsecim_sonuc is not null and t < a.onsecim_sonuc then 'onsecim'
    when t < a.sira_bit and a.kesin_at is null then 'sira'
    when t < s.oy_bas then 'kesin'
    when t < s.oy_bit then 'oy'
    else 'sayim' end
$f$;

-- Ön seçimde oy engeli: genel seçimdeki ön seçimle aynı kurallar (hesap yaşı, kıdem, partiye giriş zamanı, seçmen kütüğü).
create or replace function oyun.ara_mv_on_engel(p oyun.profiller, s oyun.secimler, a oyun.ara_mv_secim)
returns text language plpgsql stable set search_path to '' as $f$
declare v oyun.secimler := s; n int; ad text := (select i.ad from oyun.iller i where i.id = p.il_id);
begin
  if p.parti_id is null then return 'Ön seçimde oy kullanmak için bir partiye üye olmalısın.'; end if;
  if oyun.ara_mv_parti_yontem(s.id, p.parti_id) = 'atama' then
    return 'Partin adaylarını Genel Başkan ataması ile belirliyor; üye oylaması yapılmaz.'; end if;
  select count(*) into n from oyun.ara_mv_basvuru b
   where b.secim_id = s.id and b.parti_id = p.parti_id and b.il_id = p.il_id and b.durum = 'aktif';
  if n = 0 then return format('Oturduğun ilde (%s) partinin aday adayı yok.', ad); end if;
  if n = 1 then return format('Oturduğun ilde (%s) partinin tek aday adayı var; oylamaya gerek yok.', ad); end if;
  if p.il_at is not null and p.il_at > a.kutuk_at then
    return format('Seçmen kütüğü: %s iline ara seçim ilan edildikten sonra taşındın; bu ön seçimde oy kullanamazsın.', ad); end if;
  v.tur := 'mv_on'; v.ara := false; v.oy_bas := a.onsecim_bas; v.oy_bit := a.onsecim_bit;
  return oyun.oy_engeli(p, v);
end $f$;

create or replace function oyun.ara_mv_on_durum(p oyun.profiller, s oyun.secimler, a oyun.ara_mv_secim, t timestamptz)
returns jsonb language plpgsql stable set search_path to '' as $f$
declare n int; oy oyun.ara_mv_on_oy; y text; j jsonb; r jsonb; e text; bitti boolean;
begin
  if a.onsecim_bas is null or p.parti_id is null then return null; end if;
  y := oyun.ara_mv_parti_yontem(s.id, p.parti_id);
  if y = 'atama' then return jsonb_build_object('yontem', y); end if;
  bitti := a.duyuru ? 'on_sonuc';
  select * into oy from oyun.ara_mv_on_oy where secim_id = s.id and secmen = p.id;
  if t >= s.basvuru_bit and not bitti then
    e := oyun.ara_mv_on_engel(p, s, a);
    select count(*), coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad))
             order by coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) collate "tr-TR-x-icu", b.id), '[]'::jsonb)
      into n, j from oyun.ara_mv_basvuru b join oyun.profiller pr on pr.id = b.user_id
     where b.secim_id = s.id and b.parti_id = p.parti_id and b.il_id = p.il_id and b.durum = 'aktif';
  end if;
  if bitti then
    select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'adaylar', x.l) order by (i.id = p.il_id) desc, i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
      into r from (select b.il_id, jsonb_agg(jsonb_build_object('sira', b.on_sira, 'oy', b.on_oy,
                       'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)) order by b.on_sira) l
                     from oyun.ara_mv_basvuru b join oyun.profiller pr on pr.id = b.user_id
                    where b.secim_id = s.id and b.parti_id = p.parti_id and b.on_sira is not null group by b.il_id) x
      join oyun.iller i on i.id = x.il_id;
  end if;
  return jsonb_build_object('yontem', y, 'acik', t >= a.onsecim_bas and t < a.onsecim_bit, 'engel', e,
    'il_ad', (select i.ad from oyun.iller i where i.id = p.il_id), 'adaylar', j,
    'en_az', least(2, least(5, greatest(1, n - 1))), 'en_cok', least(5, greatest(1, n - 1)),
    'oyum', case when oy.secmen is not null then to_jsonb(oy.ids) end, 'sonuclar', r);
end $f$;

create or replace function public.ara_mv_on_oy(p_ids bigint[])
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler := oyun.ara_mv_aktif();
  a oyun.ara_mv_secim; e text; n int := coalesce(cardinality(p_ids), 0); c int; v_az int; v_cok int;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  if s.id is null or s.durum <> 'bekliyor' or a.onsecim_bas is null or t < a.onsecim_bas or t >= a.onsecim_bit then
    raise exception 'Ön seçim sandığı şu anda kapalı.'; end if;
  if exists (select 1 from oyun.ara_mv_on_oy where secim_id = s.id and secmen = p.id) then
    raise exception 'Bu ön seçimde zaten oy kullandın.'; end if;
  e := oyun.ara_mv_on_engel(p, s, a);
  if e is not null then raise exception '%', e; end if;
  select count(*) into c from oyun.ara_mv_basvuru b
   where b.secim_id = s.id and b.parti_id = p.parti_id and b.il_id = p.il_id and b.durum = 'aktif';
  v_cok := least(5, greatest(1, c - 1)); v_az := least(2, v_cok);
  if n < v_az or n > v_cok then
    raise exception '%', case when v_az = v_cok then format('Bu listede %s aday seçmelisin.', v_az)
      else format('Bu listede en az %s, en fazla %s aday seçmelisin.', v_az, v_cok) end; end if;
  if (select count(distinct x) from unnest(p_ids) x) <> n
     or (select count(*) from oyun.ara_mv_basvuru b where b.id = any(p_ids) and b.secim_id = s.id
           and b.parti_id = p.parti_id and b.il_id = p.il_id and b.durum = 'aktif') <> n then
    raise exception 'Seçtiğin adaylardan biri artık listede değil; ekranı yenileyip yeniden dene.'; end if;
  insert into oyun.ara_mv_on_oy(secim_id, secmen, parti_id, il_id, ids, zaman)
  values (s.id, p.id, p.parti_id, p.il_id, p_ids, t) on conflict do nothing;
  if not found then raise exception 'Bu ön seçimde zaten oy kullandın.'; end if;
  return public.ara_mv_durum();
end $f$;
revoke all on function public.ara_mv_on_oy(bigint[]) from public, anon;
grant execute on function public.ara_mv_on_oy(bigint[]) to authenticated;

-- Ön seçim sonucu: çok oy önde; eşitlikte adayın kendi oyu dışındaki oylar, sonra başvuru sırası.
create or replace function oyun.ara_mv_on_sonuclandir(p_sid bigint)
returns integer language plpgsql set search_path to '' as $f$
declare s oyun.secimler; a oyun.ara_mv_secim; t timestamptz := oyun.simdi(); n int; k int;
begin
  select * into s from oyun.secimler where id = p_sid for update;
  select * into a from oyun.ara_mv_secim where secim_id = p_sid for update;
  if s.id is null or a.onsecim_sonuc is null or a.kesin_at is not null or a.duyuru ? 'on_sonuc' then return 0; end if;
  update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('on_sonuc', t) where secim_id = s.id;
  with oy as materialized (
    select o.* from oyun.ara_mv_on_oy o join oyun.profiller pr on pr.id = o.secmen and not coalesce(pr.yasakli, false) where o.secim_id = s.id
  ), d as (
    select b.id, b.il_id, b.parti_id, b.basvuru_at,
      (select count(*)::int from oy where b.id = any(oy.ids)) oy,
      (select count(*)::int from oy where b.id = any(oy.ids) and oy.secmen <> b.user_id) dis
    from oyun.ara_mv_basvuru b
    where b.secim_id = s.id and b.durum = 'aktif' and b.parti_id is not null and oyun.ara_mv_parti_yontem(s.id, b.parti_id) = 'onsecim'
  ), r as (select d.*, row_number() over (partition by d.parti_id, d.il_id order by d.oy desc, d.dis desc, d.basvuru_at, d.id)::int sr from d)
  update oyun.ara_mv_basvuru b set sira = r.sr, on_sira = r.sr, on_oy = r.oy from r where b.id = r.id;
  get diagnostics n = row_count;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select b.user_id, t, format('Ara seçim ön seçim sonucu: %s listesinde %s oyla %s. sıradasın. Genel Başkan %s''e kadar sırayı değiştirebilir.',
      (select i.ad from oyun.iller i where i.id = b.il_id), b.on_oy, b.on_sira, oyun.tr_tarih_saat(a.sira_bit))
    from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.durum = 'aktif' and b.on_sira is not null;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select distinct u.uid, t, format('Partinin ara seçim ön seçimi sonuçlandı. Sıralamalar Ara Seçim ekranında; istersen %s''e kadar değiştirebilirsin. Değiştirmezsen ön seçim sırası geçerli olur.', oyun.tr_tarih_saat(a.sira_bit))
    from oyun.partiler pa cross join lateral (values (pa.gb), (pa.gb_vekil)) u(uid)
   where u.uid is not null and not coalesce(pa.kapali, false)
     and exists (select 1 from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.parti_id = pa.id and b.on_sira is not null);
  select count(*) into k from oyun.ara_mv_on_oy where secim_id = s.id;
  perform oyun.olay('secim', format('Ara seçimde parti ön seçimleri sonuçlandı: %s üye oy kullandı, %s aday adayı sıralandı. Genel başkanlar listelere %s''e kadar son şeklini verebilir.',
    k, n, oyun.tr_tarih_saat(a.sira_bit)), null, null, t);
  return n;
end $f$;

create or replace function oyun.ara_mv_plan_ac()
returns bigint language plpgsql set search_path to '' as $f$
declare pl oyun.ara_mv_plan; t timestamptz := oyun.simdi(); sid bigint;
begin
  select * into pl from oyun.ara_mv_plan where durum = 'bekliyor' and basvuru_bas <= t order by oy_bas limit 1 for update skip locked;
  if pl.id is null then return null; end if;
  if exists (select 1 from oyun.secimler x where x.tur = 'mv_ara' and x.durum <> 'tamam' and not coalesce(x.sonuc ? 'iptal', false)) then return null; end if;
  begin
    sid := oyun.ara_mv_ac(pl.basvuru_bas, pl.basvuru_bit, pl.sira_bit, pl.oy_bas, pl.oy_bit, pl.sonuc_at, pl.goreve_bas);
    update oyun.ara_mv_secim set onsecim_bas = pl.onsecim_bas, onsecim_bit = pl.onsecim_bit, onsecim_sonuc = pl.onsecim_sonuc where secim_id = sid;
    update oyun.ara_mv_plan set durum = 'acildi', secim_id = sid where id = pl.id;
    perform oyun.kalkan2_secim_imza_yenile();
  exception when others then
    perform oyun.tick_hata_yaz('ara_mv_plan_ac #' || pl.id, sqlerrm, null); return null;
  end;
  return sid;
end $f$;

create or replace function oyun.ara_mv_tick()
returns void language plpgsql set search_path to '' as $f$
declare s oyun.secimler; a oyun.ara_mv_secim; t timestamptz := oyun.simdi();
begin
  perform oyun.ara_mv_plan_ac();
  s := oyun.ara_mv_aktif();
  if s.id is null or s.durum <> 'bekliyor' then return; end if;
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  if a.secim_id is null then return; end if;

  if t >= s.basvuru_bas and not (a.duyuru ? 'basvuru') then
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('basvuru', t) where secim_id = s.id;
    perform oyun.olay('secim', format('Milletvekili ara seçimi başvuruları açıldı. Milletvekili olmayan herkes, boş sandalyesi olan illerden birini seçerek %s''e kadar başvurabilir.%s',
      oyun.tr_tarih_saat(s.basvuru_bit),
      case when a.onsecim_bas is not null then format(' Aday yöntemi ön seçim olan partilerde üyeler %s – %s arasında oy verir.', oyun.tr_tarih_saat(a.onsecim_bas), oyun.tr_tarih_saat(a.onsecim_bit)) else '' end),
      null, null, s.basvuru_bas);
  end if;

  if t >= s.basvuru_bit and not (a.duyuru ? 'sira') then
    if a.onsecim_bas is not null then
      insert into oyun.ara_mv_yontem(secim_id, parti_id, yontem)
      select s.id, pa.id, oyun.parti_yontem(pa.id, 'mv') from oyun.partiler pa where not coalesce(pa.kapali, false) on conflict do nothing;
    end if;
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('sira', t) where secim_id = s.id;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select distinct u.uid, s.basvuru_bit, case when oyun.ara_mv_parti_yontem(s.id, pa.id) = 'onsecim'
      then format('Ara seçim başvuruları kapandı. Partinin aday sırasını üyeler ön seçimle belirleyecek (%s – %s). Sonuç çıkınca %s''e kadar sırayı değiştirebilirsin.',
        oyun.tr_tarih_saat(a.onsecim_bas), oyun.tr_tarih_saat(a.onsecim_bit), oyun.tr_tarih_saat(a.sira_bit))
      else format('Ara seçim başvuruları kapandı. Partinin il il aday sıralamasını %s''e kadar yapmalısın (Ara Seçim ekranı). Sıralama yapmazsan başvuranlar başvuru sırasıyla listeye girer.',
        oyun.tr_tarih_saat(a.sira_bit)) end
    from oyun.partiler pa cross join lateral (values (pa.gb), (pa.gb_vekil)) u(uid)
    where not coalesce(pa.kapali, false) and u.uid is not null
      and exists (select 1 from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.parti_id = pa.id and c.durum = 'aktif');
    perform oyun.olay('secim', format('Ara seçim başvuruları kapandı: %s başvuru. %sGenel başkanlar aday sıralamasını %s''e kadar yapacak.',
      (select count(*) from oyun.ara_mv_basvuru c where c.secim_id = s.id and c.durum = 'aktif'),
      case when a.onsecim_bas is not null then format('Parti ön seçimleri %s''de başlıyor. ', oyun.tr_tarih_saat(a.onsecim_bas)) else '' end,
      oyun.tr_tarih_saat(a.sira_bit)), null, null, s.basvuru_bit);
    select * into a from oyun.ara_mv_secim where secim_id = s.id;
  end if;

  if a.onsecim_bas is not null and t >= a.onsecim_bas and t < a.onsecim_bit and not (a.duyuru ? 'on_oy') then
    update oyun.ara_mv_secim set duyuru = duyuru || jsonb_build_object('on_oy', t) where secim_id = s.id;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select pr.id, a.onsecim_bas, format('Partinin %s milletvekili ön seçimi başladı. Aday sırasını üyeler belirliyor; %s''e kadar oyunu ver (Gündem › Milletvekili Ara Seçimi).',
        i.ad, to_char(a.onsecim_bit at time zone 'Europe/Istanbul', 'HH24:MI'))
    from (select b.parti_id, b.il_id from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.durum = 'aktif' and b.parti_id is not null
           group by 1, 2 having count(*) > 1) g
    join oyun.profiller pr on pr.parti_id = g.parti_id and pr.il_id = g.il_id join oyun.iller i on i.id = g.il_id
    where oyun.ara_mv_parti_yontem(s.id, g.parti_id) = 'onsecim' and not coalesce(pr.yasakli, false)
      and pr.son_gorulme >= t - interval '14 days' and oyun.ara_mv_on_engel(pr, s, a) is null;
  end if;

  if a.onsecim_sonuc is not null and t >= a.onsecim_sonuc and a.kesin_at is null and not (a.duyuru ? 'on_sonuc') then
    perform oyun.ara_mv_on_sonuclandir(s.id);
    select * into a from oyun.ara_mv_secim where secim_id = s.id;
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
end $f$;

revoke all on function oyun.ara_mv_parti_yontem(bigint, bigint), oyun.ara_mv_on_engel(oyun.profiller, oyun.secimler, oyun.ara_mv_secim),
  oyun.ara_mv_on_durum(oyun.profiller, oyun.secimler, oyun.ara_mv_secim, timestamptz), oyun.ara_mv_on_sonuclandir(bigint),
  oyun.ara_mv_plan_ac(), oyun.ara_mv_tick(), oyun.ara_mv_asama(oyun.secimler, oyun.ara_mv_secim, timestamptz) from public, anon, authenticated;

create or replace function oyun.ara_mv_plan_json()
returns jsonb language sql stable set search_path to '' as $f$
  select to_jsonb(x) from (select l.basvuru_bas, l.basvuru_bit, l.onsecim_bas, l.onsecim_bit, l.onsecim_sonuc, l.sira_bit, l.oy_bas, l.oy_bit, l.sonuc_at, l.goreve_bas
    from oyun.ara_mv_plan l where l.durum = 'bekliyor' order by l.oy_bas limit 1) x
$f$;
revoke all on function oyun.ara_mv_plan_json() from public, anon, authenticated;

select oyun.yama_tek('public.ara_mv_sirala(integer,bigint[])'::regprocedure, '/*ARA_MV_ONSECIM*/',
  array[$x$  if a.kesin_at is not null or t >= a.sira_bit then$x$],
  array[$x$  /*ARA_MV_ONSECIM*/ if oyun.ara_mv_parti_yontem(s.id, pa.id) = 'onsecim' and not (a.duyuru ? 'on_sonuc') then
    raise exception 'Partinde sırayı üyeler ön seçimle belirliyor; sonuç çıkınca (%) değiştirebilirsin.', oyun.tr_tarih_saat(a.onsecim_sonuc); end if;
  if a.kesin_at is not null or t >= a.sira_bit then$x$], array[1]);

select oyun.yama_tek('oyun.ara_mv_durum_asil()'::regprocedure, '/*ARA_MV_ONSECIM*/',
  array[$x$return jsonb_build_object('var', false);$x$,
        $x$'basvuru_at', c.basvuru_at, 'sira', c.sira) order by$x$,
        $x$'sira_bit', a.sira_bit,$x$,
        $x$'acik', asama = 'sira',$x$,
        $x$    'listeler', j_liste,$x$],
  array[$x$/*ARA_MV_ONSECIM*/ return jsonb_build_object('var', false, 'plan', oyun.ara_mv_plan_json());$x$,
        $x$'basvuru_at', c.basvuru_at, 'sira', c.sira, 'on_oy', c.on_oy, 'on_sira', c.on_sira) order by$x$,
        $x$'sira_bit', a.sira_bit, 'onsecim_bas', a.onsecim_bas, 'onsecim_bit', a.onsecim_bit, 'onsecim_sonuc', a.onsecim_sonuc,$x$,
        $x$'yontem', oyun.ara_mv_parti_yontem(s.id, pa.id),
        'acik', (asama = 'sira' and (oyun.ara_mv_parti_yontem(s.id, pa.id) = 'atama' or a.duyuru ? 'on_sonuc'))
             or (asama = 'onsecim' and oyun.ara_mv_parti_yontem(s.id, pa.id) = 'atama'),$x$,
        $x$    'onsecim', oyun.ara_mv_on_durum(p, s, a, t), 'plan', case when s.durum <> 'bekliyor' then oyun.ara_mv_plan_json() end,
    'listeler', j_liste,$x$], array[1,1,1,1,1]);

-- Hazır yanıtlar ön seçim ve sıralama saatlerinde de yenilensin.
select oyun.yama_tek('oyun.kalkan2_secim_imza_yenile()'::regprocedure, '/*ARA_MV_ONSECIM*/',
  array[$x$    from oyun.secimler s, unnest(array[s.basvuru_bas, s.basvuru_bit, s.oy_bas, s.oy_bit, s.sonuc_at, s.goreve_bas]) x$x$],
  array[$x$    /*ARA_MV_ONSECIM*/ from oyun.secimler s left join oyun.ara_mv_secim am on am.secim_id = s.id
         cross join lateral unnest(array[s.basvuru_bas, s.basvuru_bit, s.oy_bas, s.oy_bit, s.sonuc_at, s.goreve_bas,
           am.onsecim_bas, am.onsecim_bit, am.onsecim_sonuc, am.sira_bit]) x$x$], array[1]);

-- 27 Aralık 2026 Pazar takvimi (Türkiye saatiyle).
insert into oyun.ara_mv_plan(basvuru_bas, basvuru_bit, onsecim_bas, onsecim_bit, onsecim_sonuc, sira_bit, oy_bas, oy_bit, sonuc_at, goreve_bas)
select oyun.tr_an(date '2026-12-25', 0, 0), oyun.tr_an(date '2026-12-25', 23, 59), oyun.tr_an(date '2026-12-26', 8, 0), oyun.tr_an(date '2026-12-26', 22, 0),
       oyun.tr_an(date '2026-12-26', 22, 30), oyun.tr_an(date '2026-12-27', 6, 0), oyun.tr_an(date '2026-12-27', 8, 0), oyun.tr_an(date '2026-12-27', 22, 0),
       oyun.tr_an(date '2026-12-27', 22, 30), oyun.tr_an(date '2026-12-28', 0, 0)
 where oyun.simdi() < oyun.tr_an(date '2026-12-25', 15, 0)
on conflict (oy_bas) do nothing;
