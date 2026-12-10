-- 10.12.2026 · Belediye seçiminde canlı sayım (seçim gecesi yayını belediyeyi de kapsar)
--
-- İstek (Ercan): yerel seçim sonuçları da genel seçimdeki gibi sandık sandık canlı izlensin;
-- 10 Aralık belediye seçiminde sayım görünmediği için oyuncular şaibe düşündü.
--
-- Ne değişti (modül 165 üzerine; oy sayımı ve sonuç motoru oyun.sonuclandir DEĞİŞMEZ):
--  • oyun.secim_gecesi_hazirla / secim_gecesi_tick: 'bel' türü de canlı sayıma girer
--    (sandık kapanınca +2 dk başlar, resmî sonuçtan 1 dk önce biter). Belediyede eski
--    "sonuçtan sonra il il" düzeni yoktur; zamanlayıcı geç kalırsa gece, resmî sonuçtan
--    sonra yalnız yeniden izleme için kurulur ve bildirim göndermez.
--  • oyun.secim_gecesi_ozet: belediyede "önde" = en çok ilde önde olan parti ("X 23 ilde önde").
--  • oyun.secim_yayini_yaris: belediyede adaylar il_id ile, partiler bir kez "partiler" alanında.
--  • oyun.secim_yayini_kesin: belediyede il il seçilen başkanlar ("kazananlar").
--  • public.secim_yayini / secim_yayini_tekrar: 'bel' kabul edilir (tek yarış).
--  • public.secim_gecesi_aktif: yalnız mv/cb/cb2 döner (mağazadaki eski uygulama belediyeyi
--    "Cumhurbaşkanlığı" diye gösterirdi); yeni public.secim_gecesi_aktif_bel() belediyeyi verir.
--  mv / cb / cb2 için davranış aynıdır. Oyuncu verisine dokunmaz; tekrar çalıştırmak güvenlidir.

create or replace function oyun.secim_gecesi_hazirla(p_secim bigint) returns boolean
language plpgsql security definer set search_path = '' as $$
declare s oyun.secimler; t timestamptz := oyun.simdi(); sure int := oyun.secim_gecesi_sure(); top bigint; p jsonb;
        canli boolean; bas timestamptz; bit timestamptz; sec jsonb; gec boolean := false;
begin
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.tur not in ('mv','cb','cb2','bel') then return false; end if;
  if exists (select 1 from oyun.secim_gecesi where secim_id = s.id) then
    perform oyun.secim_gecesi_sandik_kur(s.id);
    return true;
  end if;
  canli := coalesce((select canli_sayim from oyun.secim_gecesi_ayar where id), true)
           and s.oy_bit is not null and s.sonuc_at - s.oy_bit >= interval '8 minutes';
  if canli then
    if t < s.oy_bit + interval '60 seconds' then return false; end if;   -- son oylar yazılsın
    bas := s.oy_bit + interval '2 minutes';
    bit := least(s.sonuc_at - interval '1 minute', bas + interval '40 minutes');
    if bit - greatest(bas, t) < interval '4 minutes' then canli := false; end if;   -- zamanlayıcı çok geç kaldı
  end if;
  if s.tur = 'bel' and not canli then
    -- Belediyede "sonuç saatinden sonra il il" eski düzeni yoktur. Zamanlayıcı geç kaldıysa gece,
    -- resmî sonuçtan sonra yalnız yeniden izleme için kurulur (bildirim gitmez: asama = 4).
    if not coalesce((select canli_sayim from oyun.secim_gecesi_ayar where id), true)
       or s.oy_bit is null or s.sonuc_at - s.oy_bit < interval '8 minutes' then return false; end if;
    if s.durum = 'bekliyor' or t < s.sonuc_at then return false; end if;
    bas := s.oy_bit + interval '2 minutes';
    bit := least(s.sonuc_at - interval '1 minute', bas + interval '40 minutes');
    canli := true; gec := true;
  end if;
  if not canli then
    if t < s.oy_bit then return false; end if;
    bas := s.sonuc_at;
    -- canlıdaki eski özel durumlar korunur
    if s.tur = 'cb2' and s.donem = '2026-11' then sure := 1; end if;
    if s.id in (118267, 118269) and (s.oy_bas at time zone 'Europe/Istanbul')::date = date '2026-10-23' then sure := 900; end if;
  else
    sure := extract(epoch from bit - bas)::int;
  end if;
  perform pg_advisory_xact_lock(hashtext('secim_gecesi_hazirla:' || s.id));
  if exists (select 1 from oyun.secim_gecesi where secim_id = s.id) then return true; end if;
  select count(*) into top from oyun.oylar where secim_id = s.id and il_id is not null;
  if top = 0 then return false; end if;
  if canli then
    -- aynı büyüklükteki iller plaka sırasıyla değil karışık açılır
    select jsonb_agg(jsonb_build_object('il', il_id, 'oy', oy,
             'sn', least(sure, greatest(20, ceil(sure * kum::numeric / top)::int))) order by kum, z)
      into p
    from (select il_id, oy, z, sum(oy) over (order by oy, z, il_id) kum
          from (select il_id, count(*) oy, md5(il_id || ':' || s.id) z from oyun.oylar
                where secim_id = s.id and il_id is not null group by il_id) x) y;
  else
    select jsonb_agg(jsonb_build_object('il', il_id, 'oy', oy,
             'sn', least(sure, greatest(15, ceil(sure * kum::numeric / top)::int))) order by kum, il_id)
      into p
    from (select il_id, oy, sum(oy) over (order by oy, il_id) kum
          from (select il_id, count(*) oy from oyun.oylar
                where secim_id = s.id and il_id is not null group by il_id) x) y;
  end if;
  select coalesce(jsonb_object_agg(il_id::text, n), '{}'::jsonb) into sec
    from (select il_id, count(*) n from oyun.profiller where not yasakli and il_id is not null group by il_id) x;
  insert into oyun.secim_gecesi(secim_id, baslangic, sure_sn, plan, toplam_oy, mod, secmen, asama)
  values (s.id, bas, sure, p, top, case when canli then 'canli' else 'sonuc' end, sec, case when gec then 4 else -1 end)
  on conflict (secim_id) do nothing;
  if not canli then
    -- eski düzen: genel "Sonuçlar açıklandı" bildirimi yerine kademeli bildirimler gider
    update oyun.secimler set hatirlatma = hatirlatma || '{"sonuc":true}'::jsonb where id = s.id;
  end if;
  perform oyun.secim_gecesi_sandik_kur(s.id);
  return true;
end $$;

create or replace function oyun.secim_gecesi_ozet(p_secim bigint) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare s oyun.secimler; g oyun.secim_gecesi; acik int[]; acilan_oy bigint; onde text; n int;
        gecen numeric; ts int; acs int; k1 text; c1 bigint; c2 bigint;
begin
  select * into s from oyun.secimler where id = p_secim;
  select * into g from oyun.secim_gecesi where secim_id = p_secim;
  if g.secim_id is null then return null; end if;
  if g.mod = 'canli' and exists (select 1 from oyun.secim_gecesi_sandik where secim_id = p_secim) then
    gecen := oyun.secim_gecesi_gecen(p_secim);
    select count(*), count(*) filter (where sn <= gecen), coalesce(sum(oy) filter (where sn <= gecen), 0)
      into ts, acs, acilan_oy from oyun.secim_gecesi_sandik where secim_id = p_secim;
    select count(*) into n from (select il_id from oyun.secim_gecesi_sandik where secim_id = p_secim
                                 group by il_id having max(sn) <= gecen) x;
    if acilan_oy > 0 and s.tur = 'bel' then
      -- belediye: her ilin lideri ayrı; "önde" en çok ilde önde olan partidir
      select (array_agg(ad order by c desc, ad))[1], (array_agg(c order by c desc, ad))[1], (array_agg(c order by c desc, ad))[2]
        into k1, c1, c2
      from (select coalesce(pa.kisa, 'Bağımsızlar') ad, count(*) c
            from (select distinct on (q.il_id) q.il_id, q.k
                  from (select sd.il_id, e.key k, sum(e.value::int) c
                        from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
                        where sd.secim_id = p_secim and sd.sn <= gecen group by sd.il_id, e.key) q
                  order by q.il_id, q.c desc, q.k) l
            left join oyun.adaylar a on a.id = case when l.k ~ '^a[0-9]+$' then substr(l.k, 2)::bigint end
            left join oyun.partiler pa on pa.id = a.parti_id
            group by 1) x;
      onde := case when c2 is not null and c2 = c1 then 'başa baş' else k1 || ' ' || c1 || ' ilde önde' end;
    elsif acilan_oy > 0 then
      select (array_agg(k order by c desc, k))[1], (array_agg(c order by c desc, k))[1], (array_agg(c order by c desc, k))[2]
        into k1, c1, c2
      from (select e.key k, sum(e.value::int) c from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
            where sd.secim_id = p_secim and sd.sn <= gecen group by e.key) x;
      onde := case when c2 is not null and c2 = c1 then 'başa baş'
                   else oyun.sg_ad(k1) || ' %' || replace(round(c1 * 100.0 / acilan_oy, 1)::text, '.', ',') end;
    end if;
    return jsonb_build_object('acilan_il', n, 'toplam_il', jsonb_array_length(g.plan),
      'acilan_oy', acilan_oy, 'toplam_oy', g.toplam_oy,
      'yuzde', case when ts > 0 then round(acs * 100.0 / ts, 1) else 0 end,
      'oy_yuzde', case when g.toplam_oy > 0 then round(acilan_oy * 100.0 / g.toplam_oy, 1) else 0 end,
      'acilan_sandik', acs, 'toplam_sandik', ts, 'onde', onde);
  end if;
  -- sandık kaydı olmayan eski geceler (değişmedi)
  acik := oyun.secim_gecesi_acik_iller(p_secim);
  select count(*), coalesce(sum((e->>'oy')::bigint), 0) into n, acilan_oy
  from jsonb_array_elements(g.plan) e where (e->>'il')::int = any(acik);
  if acilan_oy > 0 then
    if s.tur = 'mv' then
      select pa.kisa || ' %' || replace(round(c * 100.0 / acilan_oy, 1)::text, '.', ',') into onde
      from (select parti_id, count(*) c from oyun.oylar
            where secim_id = p_secim and il_id = any(acik) and parti_id is not null
            group by parti_id order by count(*) desc, parti_id limit 1) t
      join oyun.partiler pa on pa.id = t.parti_id;
    else
      select pr.kad || ' %' || replace(round(c * 100.0 / acilan_oy, 1)::text, '.', ',') into onde
      from (select aday_id, count(*) c from oyun.oylar
            where secim_id = p_secim and il_id = any(acik) and aday_id is not null
            group by aday_id order by count(*) desc, aday_id limit 1) t
      join oyun.adaylar a on a.id = t.aday_id
      join oyun.profiller pr on pr.id = a.user_id;
    end if;
  end if;
  return jsonb_build_object('acilan_il', n, 'toplam_il', jsonb_array_length(g.plan),
    'acilan_oy', acilan_oy, 'toplam_oy', g.toplam_oy,
    'yuzde', case when g.toplam_oy > 0 then round(acilan_oy * 100.0 / g.toplam_oy, 1) else 0 end,
    'onde', onde);
end $$;

create or replace function public.secim_gecesi_aktif() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  r := oyun.onbellek_oku('secim_gecesi_aktif');
  if r is not null then return r; end if;
  select coalesce(jsonb_agg(jsonb_build_object('secim_id', g.secim_id, 'tur', s.tur, 'mod', g.mod,
           'bitis', g.baslangic + make_interval(secs => g.sure_sn), 'sonuc_at', s.sonuc_at,
           'yuzde', oz->'yuzde', 'onde', oz->'onde', 'acilan_sandik', oz->'acilan_sandik',
           'toplam_sandik', oz->'toplam_sandik', 'acilan_oy', oz->'acilan_oy', 'toplam_oy', oz->'toplam_oy')
           order by case s.tur when 'mv' then 1 else 0 end, g.secim_id), '[]'::jsonb)
    into r
  from oyun.secim_gecesi g join oyun.secimler s on s.id = g.secim_id
  cross join lateral (select oyun.secim_gecesi_ozet(g.secim_id) oz) z
  where oyun.secim_gecesi_aktif_mi(g.secim_id) and s.tur in ('mv','cb','cb2');   -- mağazadaki eski uygulama belediyeyi tanımaz
  perform oyun.onbellek_yaz('secim_gecesi_aktif', r, interval '10 seconds');
  return r;
end $$;

create or replace function public.secim_gecesi_aktif_bel() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  r := oyun.onbellek_oku('secim_gecesi_aktif_bel');
  if r is not null then return r; end if;
  select coalesce(jsonb_agg(jsonb_build_object('secim_id', g.secim_id, 'tur', s.tur, 'mod', g.mod,
           'bitis', g.baslangic + make_interval(secs => g.sure_sn), 'sonuc_at', s.sonuc_at,
           'yuzde', oz->'yuzde', 'onde', oz->'onde', 'acilan_sandik', oz->'acilan_sandik',
           'toplam_sandik', oz->'toplam_sandik', 'acilan_oy', oz->'acilan_oy', 'toplam_oy', oz->'toplam_oy')
           order by case s.tur when 'mv' then 1 else 0 end, g.secim_id), '[]'::jsonb)
    into r
  from oyun.secim_gecesi g join oyun.secimler s on s.id = g.secim_id
  cross join lateral (select oyun.secim_gecesi_ozet(g.secim_id) oz) z
  where oyun.secim_gecesi_aktif_mi(g.secim_id) and s.tur = 'bel';
  perform oyun.onbellek_yaz('secim_gecesi_aktif_bel', r, interval '10 seconds');
  return r;
end $$;

create or replace function oyun.secim_yayini_yaris(p_secim bigint, p_gecen numeric) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare s oyun.secimler; g oyun.secim_gecesi; dag jsonb; secenek jsonb; iller jsonb; son jsonb; itt jsonb := '[]'::jsonb;
        sayilan bigint := 0; acilan int := 0; tsandik int := 0; toplam_oy bigint; secmen_top bigint; bag jsonb := '[]'::jsonb; par jsonb;
begin
  select * into s from oyun.secimler where id = p_secim;
  select * into g from oyun.secim_gecesi where secim_id = p_secim;
  select count(*), count(*) filter (where sn <= p_gecen), coalesce(sum(oy) filter (where sn <= p_gecen), 0)
    into tsandik, acilan, sayilan from oyun.secim_gecesi_sandik where secim_id = p_secim;
  select coalesce(jsonb_object_agg(k, n), '{}'::jsonb) into dag
    from (select e.key k, sum(e.value::int) n from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
          where sd.secim_id = p_secim and sd.sn <= p_gecen group by e.key) x;
  toplam_oy := coalesce(g.toplam_oy, (select count(*) from oyun.oylar where secim_id = p_secim and il_id is not null));
  select coalesce(sum(v::bigint), 0) into secmen_top from jsonb_each_text(coalesce(g.secmen, '{}'::jsonb)) e(k, v);
  if secmen_top = 0 then
    select count(*) into secmen_top from oyun.profiller where not yasakli and il_id is not null;
  end if;

  if s.tur = 'mv' then
    with pk as (
      select distinct a.parti_id id from oyun.adaylar a join oyun.secimler o on o.id = a.secim_id
       where o.tur = 'mv_on' and o.donem = s.donem and a.parti_id is not null and a.sira is not null
      union select substr(k, 2)::bigint from jsonb_object_keys(dag) k where k like 'p%'
    )
    select coalesce(jsonb_agg(jsonb_build_object('k', 'p' || pa.id, 'parti_id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad,
             'renk', coalesce(pa.renk, '#8E97B5'), 'amblem', pa.amblem, 'oy', coalesce((dag->>('p' || pa.id))::int, 0))
             order by coalesce((dag->>('p' || pa.id))::int, 0) desc, pa.kisa), '[]'::jsonb)
      into secenek from pk join oyun.partiler pa on pa.id = pk.id;
    select coalesce(jsonb_agg(jsonb_build_object('k', 'a' || a.id, 'kad', pr.kad, 'il_id', a.il_id,
             'oy', coalesce((dag->>('a' || a.id))::int, 0)) order by coalesce((dag->>('a' || a.id))::int, 0) desc, pr.kad), '[]'::jsonb)
      into bag from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
     where a.secim_id = p_secim and a.parti_id is null;
    -- ittifaklar: seçim günü anlık görüntüsü (modül 92) varsa o, yoksa bugünkü üyelik
    if to_regclass('oyun.secim_ittifak_anlik') is not null then
      execute $q$select coalesce(jsonb_agg(jsonb_build_object('ad', x.ad, 'partiler', x.partiler, 'oy', x.oy) order by x.oy desc, x.ad), '[]'::jsonb)
        from (select ia.ittifak_ad ad, jsonb_agg(ia.parti_kisa order by ia.parti_kisa) partiler,
                     sum(coalesce(($1->>('p' || ia.parti_id))::int, 0)) oy
              from oyun.secim_ittifak_anlik ia where ia.secim_id = $2 group by ia.ittifak_id, ia.ittifak_ad) x$q$
        into itt using dag, p_secim;
    else
      select coalesce(jsonb_agg(jsonb_build_object('ad', x.ad, 'partiler', x.partiler, 'oy', x.oy) order by x.oy desc, x.ad), '[]'::jsonb)
        into itt
      from (select i.ad, jsonb_agg(pa.kisa order by pa.kisa) partiler, sum(coalesce((dag->>('p' || pa.id))::int, 0)) oy
            from oyun.ittifaklar i join oyun.ittifak_uyeler u on u.ittifak_id = i.id join oyun.partiler pa on pa.id = u.parti_id
            group by i.id, i.ad) x;
    end if;
  elsif s.tur = 'bel' then
    -- belediye: 81 ayrı yarış. Her aday ilinin adayıdır; parti bilgisi (ad, amblem) bir kez "partiler"de gider.
    select coalesce(jsonb_agg(jsonb_build_object('k', 'a' || a.id, 'kad', coalesce(pr.kad, '(silinmiş)'), 'parti_id', a.parti_id,
             'kisa', pa.kisa, 'renk', coalesce(pa.renk, '#8E97B5'), 'il_id', a.il_id,
             'oy', coalesce((dag->>('a' || a.id))::int, 0))
             order by a.il_id, coalesce((dag->>('a' || a.id))::int, 0) desc, a.basvuru_at, a.id), '[]'::jsonb)
      into secenek
    from oyun.adaylar a left join oyun.profiller pr on pr.id = a.user_id left join oyun.partiler pa on pa.id = a.parti_id
    where a.secim_id = p_secim;
    select coalesce(jsonb_agg(jsonb_build_object('parti_id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad,
             'renk', coalesce(pa.renk, '#8E97B5'), 'amblem', pa.amblem) order by pa.kisa), '[]'::jsonb)
      into par
    from oyun.partiler pa where pa.id in (select a.parti_id from oyun.adaylar a where a.secim_id = p_secim);
  else
    select coalesce(jsonb_agg(jsonb_build_object('k', 'a' || a.id, 'kad', coalesce(pr.kad, '(silinmiş)'), 'parti_id', a.parti_id,
             'kisa', pa.kisa, 'ad', pa.ad, 'renk', coalesce(pa.renk, '#8E97B5'), 'amblem', pa.amblem,
             'oy', coalesce((dag->>('a' || a.id))::int, 0))
             order by coalesce((dag->>('a' || a.id))::int, 0) desc, a.basvuru_at, a.id), '[]'::jsonb)
      into secenek
    from oyun.adaylar a left join oyun.profiller pr on pr.id = a.user_id left join oyun.partiler pa on pa.id = a.parti_id
    where a.secim_id = p_secim;
  end if;

  -- il il: sandık sayısı herkese açıktır; içerik yalnız açılmış sandıklardan
  select coalesce(jsonb_agg(x order by x->>'ad'), '[]'::jsonb) into iller from (
    select jsonb_build_object('il_id', sd.il_id, 'ad', i.ad, 'mv', coalesce(i.mv_secim, i.mv),
             'sandik', count(*), 'acilan', count(*) filter (where sd.sn <= p_gecen),
             'oy', sum(sd.oy), 'sayilan', coalesce(sum(sd.oy) filter (where sd.sn <= p_gecen), 0),
             'secmen', (g.secmen->>sd.il_id::text)::int,
             'dagilim', (select coalesce(jsonb_object_agg(z.k, z.n), '{}'::jsonb)
                         from (select e.key k, sum(e.value::int) n from oyun.secim_gecesi_sandik s2, jsonb_each_text(s2.dagilim) e
                               where s2.secim_id = p_secim and s2.il_id = sd.il_id and s2.sn <= p_gecen group by e.key) z),
             'musahit', oyun.secim_yayini_musahit(p_secim, sd.il_id)) x
    from oyun.secim_gecesi_sandik sd join oyun.iller i on i.id = sd.il_id
    where sd.secim_id = p_secim group by sd.il_id, i.ad, i.mv_secim, i.mv) t;

  select coalesce(jsonb_agg(jsonb_build_object('il_id', sd.il_id, 'il', i.ad, 'no', sd.no, 'sn', sd.sn,
           'an', g.baslangic + make_interval(secs => sd.sn::double precision), 'oy', sd.oy, 'dagilim', sd.dagilim)
           order by sd.sn desc, sd.il_id, sd.no), '[]'::jsonb)
    into son
  from (select * from oyun.secim_gecesi_sandik where secim_id = p_secim and sn <= p_gecen order by sn desc, il_id, no limit 15) sd
  join oyun.iller i on i.id = sd.il_id;

  return jsonb_build_object('toplam_sandik', tsandik, 'acilan_sandik', acilan, 'toplam_oy', toplam_oy,
    'sayilan_oy', sayilan, 'secmen', secmen_top, 'dagilim', dag, 'secenekler', secenek, 'bagimsizlar', bag,
    'ittifaklar', itt, 'iller', iller, 'son', son,
    'baraj', case when s.tur = 'mv' then (select baraj from oyun.ayarlar where id = 1) end,
    'sandalye_toplam', case when s.tur = 'mv' then (select coalesce(sum(coalesce(mv_secim, mv)), 600) from oyun.iller) end)
    || case when s.tur = 'bel' then jsonb_build_object('partiler', par) else '{}'::jsonb end;
end $$;

create or replace function oyun.secim_yayini_kesin(p_secim bigint)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare s oyun.secimler; k jsonb;
begin
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.sonuc is null then return null; end if;
  if s.tur = 'mv' then
    return jsonb_build_object('ulusal', coalesce((select jsonb_agg(jsonb_build_object('parti_id', u->'parti_id', 'kisa', u->'kisa',
               'ad', u->'ad', 'renk', u->'renk', 'oy', u->'oy', 'yuzde', u->'yuzde', 'gecti', u->'gecti', 'sandalye', u->'sandalye'))
             from jsonb_array_elements(coalesce(s.sonuc->'ulusal', '[]'::jsonb)) u), '[]'::jsonb),
      'dolu', s.sonuc->'dolu', 'bos', s.sonuc->'bos', 'baraj', s.sonuc->'baraj',
      'sandalye_toplam', coalesce(s.sonuc->'sandalye_toplam',
        to_jsonb(coalesce((s.sonuc->>'dolu')::int, 0) + coalesce((s.sonuc->>'bos')::int, 0))),
      'bagimsiz_sandalye', coalesce(s.sonuc->'bagimsiz_sandalye', '0'::jsonb), 'toplam', s.sonuc->'toplam',
      /* il_sandalye */
      'iller', coalesce((
        select jsonb_object_agg(il.key,
                 coalesce((select jsonb_object_agg('p' || p.key, (p.value->>'sandalye')::int)
                           from jsonb_each(coalesce(il.value->'partiler', '{}'::jsonb)) p), '{}'::jsonb)
                 || jsonb_build_object(
                      'bag', coalesce((select sum((b->>'sandalye')::int)
                                       from jsonb_array_elements(coalesce(il.value->'bagimsizlar', '[]'::jsonb)) b), 0),
                      'mv', il.value->'mv'))
        from jsonb_each(coalesce(s.sonuc->'iller', '{}'::jsonb)) il), '{}'::jsonb));
  end if;
  if s.tur = 'bel' then
    return jsonb_build_object('toplam', s.sonuc->'katilim',
      'kazananlar', coalesce((select jsonb_agg(jsonb_build_object('k', 'a' || (z->>'aday_id'), 'kad', z->'kad', 'kisa', z->'kisa',
                 'renk', z->'renk', 'parti_id', z->'parti_id', 'il_id', z->'il_id', 'oy', z->'oy') order by (z->>'il_id')::int)
               from jsonb_array_elements(coalesce(s.sonuc->'kazananlar', '[]'::jsonb)) z), '[]'::jsonb));
  end if;
  k := s.sonuc->'kazanan';
  return jsonb_build_object('toplam', s.sonuc->'toplam', 'ikinci_tur', coalesce((s.sonuc->>'ikinci_tur')::boolean, false),
    'kazanan', case when k is null or jsonb_typeof(k) <> 'object' then null
                    else jsonb_build_object('kad', k->'kad', 'kisa', k->'kisa', 'renk', k->'renk', 'parti_id', k->'parti_id',
                                            'k', 'a' || (k->>'aday_id')) end,
    'ikinci_tur_id', (select x.id from oyun.secimler x where x.tur = 'cb2' and x.donem = s.donem and s.tur = 'cb' limit 1));
end $function$;

create or replace function public.secim_yayini(p_secim bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s oyun.secimler; r oyun.secimler; g oyun.secim_gecesi; t timestamptz := oyun.simdi();
        yar jsonb := '[]'::jsonb; govde jsonb; gecen numeric; acilan int; toplam int; kesin boolean; durum text;
        sonraki numeric; x numeric;
begin
  if auth.uid() is null then raise exception 'Oturum gerekli.'; end if;
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.tur not in ('mv','cb','cb2','bel') then raise exception 'Seçim bulunamadı.'; end if;
  for r in select * from oyun.secimler y
           where (s.tur in ('cb2','bel') and y.id = s.id) or (s.tur in ('mv','cb') and y.donem = s.donem and y.tur in ('cb','mv'))
           order by case y.tur when 'mv' then 1 else 0 end, y.id loop
    g := null;
    select * into g from oyun.secim_gecesi where secim_id = r.id;
    if g.secim_id is null and t >= r.oy_bit and t < r.sonuc_at + interval '2 hours' then   -- zamanlayıcı geciktiyse
      perform oyun.secim_gecesi_hazirla(r.id);
      select * into g from oyun.secim_gecesi where secim_id = r.id;
    end if;
    if g.secim_id is not null and not exists (select 1 from oyun.secim_gecesi_sandik where secim_id = r.id) then
      perform oyun.secim_gecesi_sandik_kur(r.id);
    end if;
    gecen := case when g.secim_id is null then null else extract(epoch from t - g.baslangic) end;
    kesin := r.durum <> 'bekliyor' and t >= r.sonuc_at and (g.secim_id is null or gecen >= g.sure_sn);
    durum := case when kesin then 'kesin' when t < r.oy_bas then 'yakinda' when t < r.oy_bit then 'oy'
                  when g.secim_id is null or gecen < 0 then 'once' when gecen < g.sure_sn then 'sayim' else 'tamam' end;
    select count(*) filter (where kesin or sn <= coalesce(gecen, -1)), count(*) into acilan, toplam
      from oyun.secim_gecesi_sandik where secim_id = r.id;
    govde := oyun.onbellek_oku('secim_yayini:' || r.id || ':' || acilan || '/' || toplam || ':' || durum);
    if govde is null then
      govde := oyun.secim_yayini_yaris(r.id, case when kesin then 1e12 else coalesce(gecen, -1) end);
      if kesin then govde := govde || jsonb_build_object('kesin_sonuc', oyun.secim_yayini_kesin(r.id)); end if;
      perform oyun.onbellek_yaz('secim_yayini:' || r.id || ':' || acilan || '/' || toplam || ':' || durum, govde,
                                case when durum in ('oy','yakinda') then interval '20 seconds' else interval '90 seconds' end);
    end if;
    -- bir sonraki olay: sandık açılışı, sayımın sonu, plan, resmî sonuç
    if not kesin then
      if g.secim_id is not null then
        select min(sn) into x from oyun.secim_gecesi_sandik where secim_id = r.id and sn > gecen;
        if x is not null then sonraki := least(coalesce(sonraki, x - gecen), x - gecen); end if;
        if gecen < g.sure_sn then sonraki := least(coalesce(sonraki, g.sure_sn - gecen), g.sure_sn - gecen); end if;
        if gecen < 0 then sonraki := least(coalesce(sonraki, -gecen), -gecen); end if;
      end if;
      x := case when t < r.oy_bas then extract(epoch from r.oy_bas - t)
                when t < r.oy_bit + interval '62 seconds' then extract(epoch from r.oy_bit + interval '62 seconds' - t)
                when t < r.sonuc_at + interval '8 seconds' then extract(epoch from r.sonuc_at + interval '8 seconds' - t)
                else 15 end;
      sonraki := least(coalesce(sonraki, x), x);
    end if;
    yar := yar || jsonb_build_array(govde || jsonb_build_object(
      'secim_id', r.id, 'tur', r.tur, 'ara', r.ara, 'donem', r.donem, 'durum', durum, 'mod', g.mod,
      'oy_bas', r.oy_bas, 'oy_bit', r.oy_bit, 'sonuc_at', r.sonuc_at, 'goreve_bas', r.goreve_bas,
      'baslangic', g.baslangic, 'bitis', case when g.secim_id is null then null else g.baslangic + make_interval(secs => g.sure_sn) end,
      'sure_sn', g.sure_sn, 'gecen_sn', case when gecen is null then null else round(gecen, 1) end));
  end loop;
  return jsonb_build_object('simdi', t, 'secim_id', p_secim, 'yarislar', yar,
    'sonraki_sn', case when sonraki is null then null else greatest(1, ceil(sonraki))::int end);
end $$;

create or replace function public.secim_yayini_tekrar(p_secim bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare s oyun.secimler; r oyun.secimler; g oyun.secim_gecesi; t timestamptz := oyun.simdi(); yar jsonb := '[]'::jsonb; govde jsonb;
begin
  if auth.uid() is null then raise exception 'Oturum gerekli.'; end if;
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.tur not in ('mv','cb','cb2','bel') then raise exception 'Seçim bulunamadı.'; end if;
  for r in select * from oyun.secimler y
           where (s.tur in ('cb2','bel') and y.id = s.id) or (s.tur in ('mv','cb') and y.donem = s.donem and y.tur in ('cb','mv'))
           order by case y.tur when 'mv' then 1 else 0 end, y.id loop
    g := null;
    select * into g from oyun.secim_gecesi where secim_id = r.id;
    if r.durum = 'bekliyor' or t < r.sonuc_at
       or (g.secim_id is not null and t < g.baslangic + make_interval(secs => g.sure_sn)) then
      raise exception 'Seçim gecesi yayını sayım bitince yeniden izlenebilir.';
    end if;
    continue when g.secim_id is null;
    perform oyun.secim_gecesi_sandik_kur(r.id);
    govde := oyun.onbellek_oku('secim_yayini_tekrar:' || r.id);
    if govde is null then
      govde := oyun.secim_yayini_yaris(r.id, -1)
        || jsonb_build_object('kesin_sonuc', oyun.secim_yayini_kesin(r.id),
             'sandiklar', (select coalesce(jsonb_agg(jsonb_build_object('il_id', sd.il_id, 'no', sd.no, 'sn', sd.sn, 'oy', sd.oy, 'dagilim', sd.dagilim)
                             order by sd.sn, sd.il_id, sd.no), '[]'::jsonb) from oyun.secim_gecesi_sandik sd where sd.secim_id = r.id),
             'iller_bilgi', (select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'mv', coalesce(i.mv_secim, i.mv),
                             'secmen', (g.secmen->>i.id::text)::int, 'musahit', oyun.secim_yayini_musahit(r.id, i.id)) order by i.ad), '[]'::jsonb)
                             from oyun.iller i where exists (select 1 from oyun.secim_gecesi_sandik sd where sd.secim_id = r.id and sd.il_id = i.id)));
      perform oyun.onbellek_yaz('secim_yayini_tekrar:' || r.id, govde, interval '10 minutes');
    end if;
    yar := yar || jsonb_build_array(govde || jsonb_build_object('secim_id', r.id, 'tur', r.tur, 'ara', r.ara, 'donem', r.donem,
      'durum', 'kesin', 'mod', g.mod, 'oy_bas', r.oy_bas, 'oy_bit', r.oy_bit, 'sonuc_at', r.sonuc_at, 'goreve_bas', r.goreve_bas,
      'baslangic', g.baslangic, 'bitis', g.baslangic + make_interval(secs => g.sure_sn), 'sure_sn', g.sure_sn));
  end loop;
  return jsonb_build_object('simdi', t, 'secim_id', p_secim, 'yarislar', yar);
end $$;

create or replace function oyun.secim_gecesi_tick() returns int
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); s oyun.secimler; g oyun.secim_gecesi; n int := 0;
        gecen numeric; hedef int; oz jsonb; baslik text; govde text; kisa text; push boolean; yuzde text;
        ana boolean; olay_metin text; onde_m text;
begin
  for s in select * from oyun.secimler
           where tur in ('mv','cb','cb2','bel') and t >= oy_bit and t < sonuc_at + interval '2 hours' loop
    perform oyun.secim_gecesi_hazirla(s.id);
  end loop;
  for g in select * from oyun.secim_gecesi
           where oyun.secim_gecesi_gecen(secim_id) >= 0
             and oyun.secim_gecesi_gecen(secim_id) < greatest(sure_sn + 300, 86400) and asama < 4 loop
    select * into s from oyun.secimler where id = g.secim_id;
    continue when s.durum = 'bekliyor' and g.mod <> 'canli';   -- eski düzen: sonuç yazılmadıysa bekle
    gecen := oyun.secim_gecesi_gecen(g.secim_id);
    hedef := case when gecen >= g.sure_sn then 4 when gecen >= g.sure_sn * .75 then 3
                  when gecen >= g.sure_sn * .5 then 2 when gecen >= g.sure_sn * .25 then 1 else 0 end;
    continue when hedef <= g.asama;
    oz := oyun.secim_gecesi_ozet(g.secim_id);
    kisa := case s.tur when 'mv' then 'Genel seçim' when 'cb2' then 'Cumhurbaşkanlığı 2. tur' when 'bel' then 'Belediye seçimi' else 'Cumhurbaşkanlığı' end;
    if g.mod = 'canli' then
      yuzde := replace(coalesce(oz->>'yuzde', '0'), '.', ',');
      onde_m := case when oz->>'onde' = 'başa baş' then '. Yarış başa baş'
                     when s.tur = 'bel' then coalesce('. ' || (oz->>'onde'), '')   -- "X 23 ilde önde"
                     else coalesce('. Önde: ' || (oz->>'onde'), '') end;
      baslik := case hedef when 0 then case when s.tur = 'bel' then 'Belediye seçimi: sayım başladı' else 'Seçim gecesi: sayım başladı' end
                           when 2 then kisa || ': sandıkların yarısı açıldı'
                           when 4 then kisa || ': sandıkların tamamı açıldı'
                           else kisa || ': açılan sandık %' || yuzde end;
      govde := case hedef when 0 then 'Sandıklar açılıyor. Sonuçları sandık sandık canlı izle.'
                          when 4 then 'Kesin olmayan sonuçlar' || onde_m
                                      || '. Resmî sonuç saat ' || to_char(s.sonuc_at at time zone 'Europe/Istanbul', 'HH24:MI') || '.'
                          else 'Açılan sandık %' || yuzde || ', ' || (oz->>'acilan_oy') || ' oy sayıldı'
                               || onde_m || '.' end;
      -- aynı gecede CB ve MV varsa bildirimi ve Gündem satırını CB yarışı yazar; çeyreklerde bildirim yok
      ana := s.tur in ('cb','cb2','bel') or not exists (select 1 from oyun.secimler c where c.tur = 'cb' and c.donem = s.donem);
      push := ana and hedef in (0, 2, 4);
      olay_metin := case when ana and hedef between 1 and 3 then 'Seçim gecesi · ' || baslik || ' · ' || govde end;
    else
      baslik := case hedef when 0 then kisa || ': sayım başladı'
                           when 4 then kisa || ': sayım tamamlandı'
                           else kisa || ': sayımın %' || (hedef * 25) || '''i tamam' end;
      govde := case hedef when 0 then 'Sandıklar il il açılıyor. Canlı sonuçları izlemek için dokun.'
                          else (oz->>'acilan_il') || '/' || (oz->>'toplam_il') || ' il açıldı'
                               || coalesce('. Önde: ' || (oz->>'onde'), '') || '.' end;
      push := s.tur in ('mv','cb2');
      olay_metin := case when hedef between 1 and 3 and s.tur in ('mv','cb2') then 'Seçim gecesi · ' || baslik || ' · ' || govde end;
    end if;
    if push then
      perform oyun.push_konuya('s_tum', null, baslik, govde, jsonb_build_object('ekran', 'secim', 'id', s.id));
    end if;
    if olay_metin is not null then
      perform oyun.olay('secim', olay_metin);
    end if;
    update oyun.secim_gecesi set asama = hedef where secim_id = g.secim_id;
    n := n + 1;
  end loop;
  return n;
end $$;

revoke all on function public.secim_gecesi_aktif_bel() from public, anon;
grant execute on function public.secim_gecesi_aktif_bel() to authenticated;
