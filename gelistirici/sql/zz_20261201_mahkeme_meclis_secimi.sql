-- 01.12.2026 — Yüksek Mahkeme 3. üye (TBMM kontenjanı) için tarihli Meclis seçimi
-- Ercan: "TBMM başkanlığından bir gün sonraya seçim koy, başkanlıkla aynı saat ve aynı usul olsun,
--         genel başkanlar belirlesin adayı."
-- * Seçim günü: TBMM Başkanlığı seçiminin ertesi günü 20.00 (tur 20.00 / 21.00 / 22.00 / 23.00, her tur 45 dk).
-- * Usul: gizli oy; 1. ve 2. turda üye tamsayısının 2/3'ü, 3. turda salt çoğunluk,
--         4. turda 3. turun ilk iki adayı arasında en çok oy (eşitlikte 4. tur yenilenir).
-- * Adayları siyasi partilerin genel başkanları gösterir (parti başına bir aday; partinin en az bir
--   milletvekili olmalı). Aday partisiz, makamsız olmalı ve mahkeme adaylığını kendi hesabından kabul etmiş olmalı.
-- * Eski "istediği an 301 oy toplayan oturur" yolu kapandı.
-- * Koltuk TBMM seçimi dışında boşalırsa (görev süresi, istifa, görevden alma): 24 saat adaylık, ardından ilk 20.00.

create table if not exists oyun.mahkeme_meclis_secim(
  id bigserial primary key,
  sira smallint not null default 3,
  meclis_secim_id bigint,
  olusturma timestamptz not null,
  aday_bit timestamptz not null,
  tur_bas_ilk timestamptz not null,
  tur_no integer not null default 0,
  tur_bas timestamptz,
  tur_bit timestamptz,
  durum text not null default 'aday' check (durum in ('aday','oylama','bitti')),
  uzatma integer not null default 0,
  turlar jsonb not null default '[]'::jsonb,
  sonuc text,
  secilen uuid
);
create unique index if not exists mahkeme_meclis_secim_acik_tek on oyun.mahkeme_meclis_secim(sira) where durum <> 'bitti';

create table if not exists oyun.mahkeme_meclis_aday(
  secim_id bigint not null references oyun.mahkeme_meclis_secim(id),
  parti_id bigint not null,
  aday uuid not null,
  gb uuid not null,
  zaman timestamptz not null,
  elendi boolean not null default false,
  primary key (secim_id, parti_id),
  unique (secim_id, aday)
);

create table if not exists oyun.mahkeme_meclis_tur_oy(
  secim_id bigint not null references oyun.mahkeme_meclis_secim(id),
  tur_no integer not null,
  vekil uuid not null,
  aday uuid not null,
  zaman timestamptz not null,
  primary key (secim_id, tur_no, vekil)
);

alter table oyun.mahkeme_meclis_secim enable row level security;
alter table oyun.mahkeme_meclis_aday enable row level security;
alter table oyun.mahkeme_meclis_tur_oy enable row level security;
revoke all on oyun.mahkeme_meclis_secim, oyun.mahkeme_meclis_aday, oyun.mahkeme_meclis_tur_oy from anon, authenticated;

-- Seçim gününün 20.00'si
create or replace function oyun.mahkeme_meclis_oy_saati(p_gun date) returns timestamptz
language sql immutable set search_path = '' as $$
  select ((p_gun + time '20:00') at time zone 'Europe/Istanbul')
$$;

-- Partinin aktif milletvekili var mı?
create or replace function oyun.parti_vekili_var(p_parti bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id
                 where m.tur = 'mv' and m.bit is null and pr.parti_id = p_parti and not pr.yasakli)
$$;

-- Gerekirse yeni seçim planla
create or replace function oyun.mahkeme_meclis_planla(t timestamptz) returns bigint
language plpgsql security definer set search_path = '' as $$
declare b oyun.meclis_secim; u oyun.mahkeme_uye; oy timestamptz; ab timestamptz; sid bigint;
begin
  if exists (select 1 from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti') then return null; end if;
  select * into u from oyun.mahkeme_uye where sira = 3;
  if u.sira is null then return null; end if;

  -- 1) Açık TBMM Başkanlığı seçimi varsa: onun ertesi günü 20.00
  select * into b from oyun.meclis_secim s where s.tur = 'baskan' and s.durum <> 'bitti'
    and not exists (select 1 from oyun.mahkeme_meclis_secim x where x.meclis_secim_id = s.id)
    order by s.id desc limit 1;
  if b.id is not null then
    oy := oyun.mahkeme_meclis_oy_saati(((oyun.meclis_oylama_bas(b.aday_bit, b.mv_secim_id) at time zone 'Europe/Istanbul')::date) + 1);
    if u.user_id is null or (u.gorev_bit is not null and u.gorev_bit <= oy) then
      ab := greatest(oy - interval '2 hours', t + interval '1 hour');
      insert into oyun.mahkeme_meclis_secim(sira, meclis_secim_id, olusturma, aday_bit, tur_bas_ilk)
        values (3, b.id, t, ab, oy) returning id into sid;
    end if;
  -- 2) TBMM seçimi yokken koltuk boşsa: 24 saat adaylık, sonra ilk 20.00
  elsif u.user_id is null and not exists (select 1 from oyun.mahkeme_meclis_secim where sira = 3 and durum = 'bitti'
                                           and coalesce(tur_bit, aday_bit) > t - interval '24 hours') then
    ab := t + interval '24 hours';
    oy := oyun.meclis_oylama_bas(ab);
    insert into oyun.mahkeme_meclis_secim(sira, olusturma, aday_bit, tur_bas_ilk) values (3, t, ab, oy) returning id into sid;
  end if;

  if sid is not null then
    perform oyun.olay('adliye', format('Yüksek Mahkeme 3. üye (TBMM kontenjanı) seçimi açıldı. Adayları parti genel başkanları %s saatine kadar gösterir; Meclis %s akşamı 20.00''de gizli oyla seçer (2/3, 2/3, salt çoğunluk, ilk iki aday).',
      to_char(ab at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), to_char(oy at time zone 'Europe/Istanbul', 'DD.MM.YYYY')), null, null, t);
    perform oyun.bildir(pa.gb, format('Yüksek Mahkeme 3. üye seçimi: partin adına bir aday gösterebilirsin (Adliye › Yüksek Mahkeme). Son: %s. Aday partisiz, makamsız olmalı ve mahkeme adaylığını kabul etmiş olmalı.',
      to_char(ab at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t)
      from oyun.partiler pa where not pa.kapali and pa.gb is not null and oyun.parti_vekili_var(pa.id);
  end if;
  return sid;
end $$;

-- Aday kaydı (yalnız genel başkan)
create or replace function oyun.mahkeme_meclis_aday_kaydet(p_parti bigint, p_aday uuid, p_gb uuid, t timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare s oyun.mahkeme_meclis_secim; eng text; diger bigint;
begin
  select * into s from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti' for update;
  if s.id is null then raise exception 'Şu anda açık bir Yüksek Mahkeme Meclis seçimi yok.'; end if;
  if s.durum <> 'aday' or t >= s.aday_bit then raise exception 'Yüksek Mahkeme adaylık süresi bitti.'; end if;
  if not exists (select 1 from oyun.partiler where id = p_parti and gb = p_gb and not kapali) then
    raise exception 'Yüksek Mahkeme adayını parti adına yalnız genel başkan gösterebilir.'; end if;
  if not oyun.parti_vekili_var(p_parti) then raise exception 'Aday gösterebilmek için partinin en az bir milletvekili olmalı.'; end if;
  if p_aday is null then
    delete from oyun.mahkeme_meclis_aday where secim_id = s.id and parti_id = p_parti;
    return;
  end if;
  if not exists (select 1 from oyun.mahkeme_aday_riza where aday = p_aday and aktif) then
    raise exception 'Aday, Yüksek Mahkeme adaylığını önce kendi hesabından kabul etmeli (Adliye › "Tarafsız mahkeme üyesi adayı ol").'; end if;
  eng := oyun.yargic_uygunluk(p_aday);
  if eng is not null then raise exception '%', eng; end if;
  select parti_id into diger from oyun.mahkeme_meclis_aday where secim_id = s.id and aday = p_aday and parti_id <> p_parti;
  if diger is not null then raise exception 'Bu kişiyi başka bir parti zaten aday gösterdi.'; end if;
  insert into oyun.mahkeme_meclis_aday(secim_id, parti_id, aday, gb, zaman) values (s.id, p_parti, p_aday, p_gb, t)
  on conflict (secim_id, parti_id) do update set aday = excluded.aday, gb = excluded.gb, zaman = excluded.zaman, elendi = false;
  perform oyun.olay('adliye', format('%s, Yüksek Mahkeme 3. üyeliği için %s''i aday gösterdi.',
    (select kisa from oyun.partiler where id = p_parti), oyun.kad(p_aday)), null, p_parti, t);
end $$;

create or replace function public.mahkeme_meclis_aday_goster(p_parti bigint, p_kad text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v uuid;
begin
  if nullif(btrim(coalesce(p_kad, '')), '') is not null then
    select id into v from oyun.profiller where (lower(kad) = lower(btrim(p_kad)) or lower(coalesce(ad_soyad, '')) = lower(btrim(p_kad))) and not yasakli
      order by (lower(kad) = lower(btrim(p_kad))) desc limit 1;
    if v is null then raise exception 'Aday bulunamadı.'; end if;
  end if;
  perform oyun.mahkeme_meclis_aday_kaydet(p_parti, v, p.id, t);
  return public.mahkeme_meclis_secim_durum();
end $$;

-- Oy (eski imza korunur; eski "her an 301 oy" yolu yerine turlu sandık)
create or replace function public.mahkeme_meclis_oy(p_sira integer, p_kad text) returns jsonb
language plpgsql security definer set search_path = oyun, public, pg_temp as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.mahkeme_meclis_secim; a uuid;
begin
  if p_sira <> 3 then raise exception 'TBMM yalnızca 3. mahkeme üyesini seçer. 2. üyeyi Baro atar.'; end if;
  select * into s from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti';
  if s.id is null then raise exception 'Şu anda açık bir Yüksek Mahkeme Meclis seçimi yok.'; end if;
  if s.durum <> 'oylama' or t < s.tur_bas then
    raise exception 'Sandık henüz açılmadı. Oylama % saatinde başlar.', to_char(coalesce(s.tur_bas, s.tur_bas_ilk) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  if t >= s.tur_bit then raise exception 'Bu tur sona erdi; sonraki tur birazdan açılacak.'; end if;
  if not exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null) then raise exception 'Yalnız milletvekilleri oy verebilir.'; end if;
  if oyun.gercekci_siyaset() and exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'tbmm' and bit is null) then
    raise exception 'Meclis Başkanı TBMM oylamalarına katılamaz (Anayasa md. 94).'; end if;
  select x.aday into a from oyun.mahkeme_meclis_aday x join oyun.profiller pr on pr.id = x.aday
   where x.secim_id = s.id and not x.elendi
     and (lower(pr.kad) = lower(btrim(coalesce(p_kad, ''))) or lower(coalesce(pr.ad_soyad, '')) = lower(btrim(coalesce(p_kad, ''))))
   limit 1;
  if a is null then raise exception 'Bu turda böyle bir aday yok.'; end if;
  insert into oyun.mahkeme_meclis_tur_oy(secim_id, tur_no, vekil, aday, zaman) values (s.id, s.tur_no, p.id, a, t) on conflict do nothing;
  if not found then raise exception 'Bu turda oyunu zaten kullandın.'; end if;
  return jsonb_build_object('tamam', true, 'secildi', false, 'gizli', true, 'tur', s.tur_no, 'oy', 'gizli', 'gerekli', s.tur_no);
end $$;

-- Tur sayımı (yalnız görevdeki milletvekillerinin oyları)
create or replace function oyun.mahkeme_meclis_sayim(p_secim bigint, p_tur integer)
returns table(aday uuid, oy integer)
language sql stable security definer set search_path = '' as $$
  select a.aday, count(o.vekil)::int
  from oyun.mahkeme_meclis_aday a
  left join oyun.mahkeme_meclis_tur_oy o on o.secim_id = a.secim_id and o.tur_no = p_tur and o.aday = a.aday
       and exists (select 1 from oyun.makamlar m where m.user_id = o.vekil and m.tur = 'mv' and m.bit is null)
  where a.secim_id = p_secim and not a.elendi
  group by a.aday, a.zaman
  order by count(o.vekil) desc, a.zaman
$$;

create or replace function oyun.mahkeme_meclis_secim_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); s oyun.mahkeme_meclis_secim; dolu int; gerek int; ust record; ikinci int; katilim int; dongu int := 0; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.mahkeme_meclis_secim')) then return 0; end if;
  perform oyun.mahkeme_meclis_planla(t);
  select * into s from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti';
  if s.id is null then return 0; end if;

  if s.durum = 'aday' and t >= s.aday_bit then
    delete from oyun.mahkeme_meclis_aday a where a.secim_id = s.id
      and (oyun.yargic_uygunluk(a.aday) is not null or not exists (select 1 from oyun.mahkeme_aday_riza r where r.aday = a.aday and r.aktif));
    if not exists (select 1 from oyun.mahkeme_meclis_aday where secim_id = s.id) then
      if s.uzatma < 2 then
        update oyun.mahkeme_meclis_secim set aday_bit = aday_bit + interval '24 hours',
          tur_bas_ilk = oyun.meclis_oylama_bas(aday_bit + interval '24 hours'), uzatma = uzatma + 1 where id = s.id;
        perform oyun.olay('adliye', 'Yüksek Mahkeme 3. üye seçimi için aday gösterilmedi; adaylık 24 saat uzatıldı.', null, null, t);
      else
        update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Aday gösterilmediği için seçim yapılamadı; koltuk boş.' where id = s.id;
      end if;
      return 1;
    end if;
    update oyun.mahkeme_meclis_secim set durum = 'oylama', tur_no = 1, tur_bas = tur_bas_ilk, tur_bit = tur_bas_ilk + interval '45 minutes'
      where id = s.id returning * into s;
    perform oyun.bildir(m.user_id, format('Yüksek Mahkeme 3. üye seçimi %s akşamı 20.00''de Meclis''te; dört tur aynı akşam (20.00, 21.00, 22.00, 23.00). Oy pusulan Adliye › Yüksek Mahkeme ekranında.',
      to_char(s.tur_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY')), t)
      from oyun.makamlar m where m.tur = 'mv' and m.bit is null;
    n := n + 1;
  end if;

  while s.durum = 'oylama' and t >= s.tur_bit and dongu < 6 loop
    dongu := dongu + 1;
    dolu := oyun.tbmm_tamsayi();
    gerek := case when s.tur_no <= 2 then ceil(dolu * 2 / 3.0)::int when s.tur_no = 3 then floor(dolu / 2.0)::int + 1 else 0 end;
    select x.aday, x.oy into ust from oyun.mahkeme_meclis_sayim(s.id, s.tur_no) x limit 1;
    select x.oy into ikinci from oyun.mahkeme_meclis_sayim(s.id, s.tur_no) x offset 1 limit 1;
    select count(*) into katilim from oyun.mahkeme_meclis_tur_oy o where o.secim_id = s.id and o.tur_no = s.tur_no;
    update oyun.mahkeme_meclis_secim set turlar = turlar || jsonb_build_array(jsonb_build_object('tur', s.tur_no, 'gerek', gerek, 'katilim', katilim,
        'sonuc', (select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.aday), 'oy', x.oy)) from oyun.mahkeme_meclis_sayim(s.id, s.tur_no) x)))
      where id = s.id;

    if ust.aday is null then
      update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Adaylar şartları kaybettiği için seçim sonuçsuz kaldı.' where id = s.id;
    elsif (s.tur_no < 4 and ust.oy >= gerek)
       or (s.tur_no >= 4 and ust.oy > 0 and ust.oy > coalesce(ikinci, -1)
           and (not oyun.gercekci_siyaset() or katilim >= ceil(dolu / 3.0))) then
      if oyun.yargic_uygunluk(ust.aday) is null and exists (select 1 from oyun.mahkeme_uye where sira = 3 and user_id is null) then
        perform oyun.mahkeme_oturt(3::smallint, ust.aday, null, s.tur_bit);
        update oyun.mahkeme_meclis_secim set durum = 'bitti', secilen = ust.aday,
          sonuc = format('%s %s. turda %s oyla Yüksek Mahkeme 3. üyesi seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy) where id = s.id;
        perform oyun.olay('adliye', format('%s, Meclis''te %s. turda %s oyla Yüksek Mahkeme üyeliğine seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy), null, null, s.tur_bit);
        perform oyun.gazete_ekle('atama', format('Yüksek Mahkeme üyeliğine %s seçildi', oyun.kad(ust.aday)),
          format('TBMM Genel Kurulu''nun gizli oylamasında %s. turda %s oy.', s.tur_no, ust.oy), null, s.tur_bit);
      else
        update oyun.mahkeme_meclis_aday set elendi = true where secim_id = s.id and aday = ust.aday;
        update oyun.mahkeme_meclis_secim set tur_no = tur_no + 1, tur_bas = tur_bit + interval '15 minutes', tur_bit = tur_bit + interval '60 minutes' where id = s.id;
      end if;
    elsif s.tur_no >= 6 then
      update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Son turda eşitlik bozulmadı; seçim sonuçsuz kaldı, koltuk için yeni seçim açılacak.' where id = s.id;
    else
      if s.tur_no = 3 then
        update oyun.mahkeme_meclis_aday set elendi = true where secim_id = s.id
          and aday not in (select x.aday from oyun.mahkeme_meclis_sayim(s.id, 3) x limit 2);
      end if;
      update oyun.mahkeme_meclis_secim set tur_no = tur_no + 1, tur_bas = tur_bit + interval '15 minutes', tur_bit = tur_bit + interval '60 minutes' where id = s.id;
      perform oyun.olay('adliye', format('Yüksek Mahkeme üye seçiminin %s. turunda sonuç çıkmadı; %s. tur %s''te başlıyor.',
        s.tur_no, s.tur_no + 1, to_char((s.tur_bit + interval '15 minutes') at time zone 'Europe/Istanbul', 'HH24:MI')), null, null, s.tur_bit);
    end if;
    n := n + 1;
    select * into s from oyun.mahkeme_meclis_secim where id = s.id;
  end loop;
  return n;
end $$;

-- Ekran verisi
create or replace function public.mahkeme_meclis_secim_durum() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.mahkeme_meclis_secim; son oyun.mahkeme_meclis_secim; vekil boolean; dolu int := oyun.tbmm_tamsayi();
begin
  vekil := exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null);
  select * into s from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti';
  select * into son from oyun.mahkeme_meclis_secim where sira = 3 and durum = 'bitti' order by id desc limit 1;
  return jsonb_build_object(
    'secim', case when s.id is null then null else jsonb_build_object(
      'id', s.id, 'durum', s.durum, 'aday_bit', s.aday_bit, 'oylama_bas', coalesce(s.tur_bas, s.tur_bas_ilk),
      'tur_no', s.tur_no, 'tur_bas', s.tur_bas, 'tur_bit', s.tur_bit,
      'gerek', case when s.durum <> 'oylama' then null when s.tur_no <= 2 then ceil(dolu * 2 / 3.0)::int when s.tur_no = 3 then floor(dolu / 2.0)::int + 1 else null end,
      'turlar', s.turlar,
      'adaylar', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', pr.ad_soyad, 'elendi', a.elendi,
                   'parti', jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad, 'renk', pa.renk)) order by a.elendi, a.zaman)
                 from oyun.mahkeme_meclis_aday a join oyun.profiller pr on pr.id = a.aday join oyun.partiler pa on pa.id = a.parti_id
                 where a.secim_id = s.id), '[]'::jsonb),
      'oyum', exists (select 1 from oyun.mahkeme_meclis_tur_oy o where o.secim_id = s.id and o.tur_no = s.tur_no and o.vekil = p.id)) end,
    'son', case when son.id is null then null else jsonb_build_object('sonuc', son.sonuc, 'turlar', son.turlar) end,
    'vekil_miyim', vekil,
    'gb_partilerim', coalesce((select jsonb_agg(jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad,
          'aday', (select oyun.kad(a.aday) from oyun.mahkeme_meclis_aday a where a.secim_id = s.id and a.parti_id = pa.id)))
        from oyun.partiler pa where pa.gb = p.id and not pa.kapali and oyun.parti_vekili_var(pa.id)), '[]'::jsonb),
    'uygun_adaylar', case when exists (select 1 from oyun.partiler pa where pa.gb = p.id and not pa.kapali) then
        coalesce((select jsonb_agg(pr.kad order by pr.kad) from oyun.mahkeme_aday_riza r join oyun.profiller pr on pr.id = r.aday
                  where r.aktif and not pr.yasakli and oyun.yargic_uygunluk(pr.id) is null), '[]'::jsonb) else '[]'::jsonb end);
end $$;

revoke all on function oyun.mahkeme_meclis_oy_saati(date), oyun.parti_vekili_var(bigint), oyun.mahkeme_meclis_planla(timestamptz),
  oyun.mahkeme_meclis_aday_kaydet(bigint, uuid, uuid, timestamptz), oyun.mahkeme_meclis_sayim(bigint, integer), oyun.mahkeme_meclis_secim_tick()
  from public, anon, authenticated;
revoke all on function public.mahkeme_meclis_aday_goster(bigint, text), public.mahkeme_meclis_secim_durum(), public.mahkeme_meclis_oy(integer, text) from public, anon;
grant execute on function public.mahkeme_meclis_aday_goster(bigint, text), public.mahkeme_meclis_secim_durum(), public.mahkeme_meclis_oy(integer, text) to authenticated;

-- Eski telefon uygulamasında genel başkanın "Yüksek Yargıç aday önerisi" düğmesi, açık seçimde adaylık da kaydeder
do $$
declare d text; o text := $q$ return jsonb_build_object('tamam',true,'aday',u.kad$q$;
begin
  select pg_get_functiondef('public.adliye_yargic_oner(bigint,text,text)'::regprocedure) into d;
  if position('mahkeme_meclis_aday_kaydet' in d) = 0 then
    if position(o in d) = 0 then raise exception 'adliye_yargic_oner beklenen metni içermiyor'; end if;
    d := replace(d, o, $q$ if exists(select 1 from oyun.mahkeme_meclis_secim where sira=3 and durum='aday' and aday_bit>t) then
   perform oyun.mahkeme_meclis_aday_kaydet(p_parti,u.id,p.id,t);
 end if;
$q$ || o);
    execute d;
  end if;
end $$;

select cron.unschedule(jobid) from cron.job where jobname = 'mahkeme_meclis_secim';
select cron.schedule('mahkeme_meclis_secim', '* * * * *', 'select oyun.mahkeme_meclis_secim_tick()');
select oyun.mahkeme_meclis_secim_tick();
