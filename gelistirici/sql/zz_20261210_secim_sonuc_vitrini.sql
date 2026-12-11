-- 10.12.2026 · SEÇİM SONUÇLARI VİTRİNİ (Seçim sekmesi, "Bu bölümde ara" kutusunun hemen altı)
--
-- İstek (Ercan): "Seçim sonuçlarını bulmak her zaman çok zor oluyor. Canlı açıklanırken 22–22.30 arası ve
-- sonrasında da sonuçları görmek isteyenler için, ne seçimi olursa olsun 24 saat boyunca seçim sonuçları
-- Seçim menüsünde arama banner'ının altında görünsün. Yerel seçimlerde de canlı açıklama kademe kademe,
-- yüzdesel ve Türkiye geneli, hem açıklanırken hem açıklandıktan sonra görünsün: partilerin oyları,
-- oy oranları, vekil sayıları, belediye sayıları, CB adaylarının aldığı oylar."
--
-- public.secim_sonuc_vitrini(): sandığı kapanmış ve resmî sonucu son 24 saatte açıklanmış (ya da açıklanacak)
-- BÜTÜN seçimleri tek yanıtta verir (genel seçim, CB 1./2. tur, belediye, belediye tekrar, MV ara seçimi,
-- kurultay, ön seçimler). Aşamalar:
--   kapandi      : sandık kapandı, sayım başlamadı (ya da bu seçim türünde canlı sayım yok) → rakam yok
--   sayim        : canlı sayım; rakamlar YALNIZ açılmış sandıklardan (seçim gecesi yayınıyla aynı veri)
--   sayim_bitti  : bütün sandıklar açıldı, resmî sonuç bekleniyor
--   hesaplaniyor : resmî sonuç saati geçti, sonuç yazılıyor
--   kesin        : resmî sonuç (oyun.secimler.sonuc); 24 saat görünür
-- Belediye (81 il): partilerin Türkiye geneli oyu, oy oranı, önde olduğu / kazandığı belediye sayısı.
-- Genel seçim: partilerin oyu, oranı, (resmî sonuçta) sandalye sayısı; CB: adayların oyu ve oranı.
--
-- Yük: 1000 kişi aynı anda Seçim sekmesine girse de hesap tek bir yerde yapılır. Yanıt genel önbellekte
-- (sayım saatlerinde 15 sn, diğer zamanlarda 60 sn) tutulur; süre dolunca yalnız bir istek yeniden hesaplar
-- (pg_try_advisory_xact_lock), diğerleri o sırada eski yanıtı alır.
-- Oyuncu verisine dokunmaz; oy sayımı ve sonuç motoru değişmez. Tekrar çalıştırmak güvenlidir.

create or replace function oyun.ssv_yaris(p_secim bigint, p_t timestamptz) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare s oyun.secimler; g oyun.secim_gecesi; gecen numeric; durum text; dag jsonb := '{}'::jsonb; sat jsonb := '[]'::jsonb;
        tsandik int := 0; acilan int := 0; sayilan bigint := 0; toplam bigint := 0; bag bigint; kz text[];
        ek jsonb; bel_cok boolean; aday_tip boolean; kzl jsonb; esit int := 0; il_aday int := 0;
begin
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.oy_bit is null or p_t < s.oy_bit then return null; end if;
  if coalesce(s.durum, '') = 'iptal' or (jsonb_typeof(s.sonuc) = 'object' and s.sonuc ? 'iptal') then return null; end if;
  bel_cok := s.tur = 'bel' and s.hedef_il_id is null;              -- 81 ilin belediye seçimi
  aday_tip := s.tur in ('cb', 'cb2', 'kurultay') or (s.tur = 'bel' and s.hedef_il_id is not null);   -- adaylar yarışır
  ek := jsonb_build_object('secim_id', s.id, 'tur', s.tur, 'ara', coalesce(s.ara, false), 'ara_neden', s.ara_neden,
          'donem', s.donem, 'oy_bit', s.oy_bit, 'sonuc_at', s.sonuc_at,
          'il_id', s.hedef_il_id, 'il', (select i.ad from oyun.iller i where i.id = s.hedef_il_id),
          'parti', (select jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad, 'renk', coalesce(pa.renk, '#8E97B5'))
                    from oyun.partiler pa where pa.id = s.hedef_parti_id));

  if s.durum <> 'bekliyor' and p_t >= s.sonuc_at and jsonb_typeof(s.sonuc) = 'object' then
    /* ---------------------------------------------------------------- RESMÎ SONUÇ */
    durum := 'kesin';
    if s.tur in ('mv', 'mv_ara') then
      toplam := coalesce((s.sonuc->>'toplam')::numeric, 0)::bigint;
      select coalesce(jsonb_agg(jsonb_build_object('k', 'p' || (u->>'parti_id'), 'ad', coalesce(u->>'kisa', u->>'ad'), 'tam', u->>'ad',
               'renk', coalesce(u->>'renk', '#8E97B5'), 'oy', coalesce((u->>'oy')::numeric, 0),
               'yuzde', coalesce((u->>'yuzde')::numeric, 0), 'sandalye', coalesce((u->>'sandalye')::numeric, 0),
               'gecti', (u->>'gecti')::boolean)
               order by coalesce((u->>'sandalye')::numeric, 0) desc, coalesce((u->>'oy')::numeric, 0) desc, u->>'kisa'), '[]'::jsonb)
        into sat
      from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'ulusal') = 'array' then s.sonuc->'ulusal' else '[]'::jsonb end) u;
      bag := coalesce((s.sonuc->>'bagimsiz_oy')::numeric, 0)::bigint;
      if bag > 0 or coalesce((s.sonuc->>'bagimsiz_sandalye')::numeric, 0) > 0 then
        sat := sat || jsonb_build_array(jsonb_build_object('k', 'bag', 'ad', 'Bağımsızlar', 'renk', '#8E97B5', 'oy', bag,
                 'yuzde', case when toplam > 0 then round(bag * 100.0 / toplam, 2) else 0 end,
                 'sandalye', coalesce((s.sonuc->>'bagimsiz_sandalye')::numeric, 0), 'bagimsiz', true));
      end if;
      ek := ek || jsonb_build_object('dolu', s.sonuc->'dolu', 'bos', s.sonuc->'bos', 'baraj', s.sonuc->'baraj',
                                     'sandalye_toplam', s.sonuc->'sandalye_toplam');
    elsif aday_tip then
      select coalesce(sum(coalesce((a->>'oy')::numeric, 0)), 0)::bigint into toplam
        from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'adaylar') = 'array' then s.sonuc->'adaylar' else '[]'::jsonb end) a;
      kz := array(select v from (
              select s.sonuc->'kazanan'->>'aday_id' v where jsonb_typeof(s.sonuc->'kazanan') = 'object'
              union all
              select z->>'aday_id' from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'kazananlar') = 'array' then s.sonuc->'kazananlar' else '[]'::jsonb end) z
            ) q where v is not null);
      select coalesce(jsonb_agg(jsonb_build_object('k', 'a' || coalesce(a->>'aday_id', a->>'kad'),
               'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), a->>'kad', '(silinmiş)'), 'kad', a->>'kad',
               'kisa', a->>'kisa', 'renk', coalesce(a->>'renk', '#8E97B5'), 'parti_id', (a->>'parti_id')::bigint,
               'oy', coalesce((a->>'oy')::numeric, 0),
               'yuzde', case when toplam > 0 then round(coalesce((a->>'oy')::numeric, 0) * 100.0 / toplam, 2) else 0 end,
               'kazandi', coalesce(a->>'aday_id' = any (kz), false))
               order by coalesce((a->>'oy')::numeric, 0) desc, a->>'kad'), '[]'::jsonb)
        into sat
      from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'adaylar') = 'array' then s.sonuc->'adaylar' else '[]'::jsonb end) a
      left join oyun.profiller pr on pr.id::text = a->>'user_id';
      ek := ek || jsonb_build_object('ikinci_tur', coalesce((s.sonuc->>'ikinci_tur')::boolean, false), 'katilim', s.sonuc->'katilim');
    elsif bel_cok then
      kzl := case when jsonb_typeof(s.sonuc->'kazananlar') = 'array' then s.sonuc->'kazananlar' else '[]'::jsonb end;
      with ad as (
        select coalesce('p' || (a->>'parti_id'), 'bag') k, (a->>'parti_id')::bigint pid, a->>'kisa' kisa, a->>'renk' renk,
               coalesce((a->>'oy')::numeric, 0) oy, (a->>'il_id')::int il_id
        from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'adaylar') = 'array' then s.sonuc->'adaylar' else '[]'::jsonb end) a),
      kaz as (select coalesce('p' || (z->>'parti_id'), 'bag') k, count(*) n from jsonb_array_elements(kzl) z group by 1),
      gr as (select ad.k, max(ad.pid) pid, max(ad.kisa) kisa, max(ad.renk) renk, sum(ad.oy) oy, count(*) aday from ad group by ad.k),
      top as (select coalesce(sum(oy), 0) t from ad)
      select coalesce(jsonb_agg(jsonb_build_object('k', gr.k,
               'ad', case when gr.k = 'bag' then 'Bağımsızlar' else coalesce(pa.kisa, gr.kisa, 'Parti') end,
               'tam', case when gr.k = 'bag' then null else pa.ad end,
               'renk', case when gr.k = 'bag' then '#8E97B5' else coalesce(pa.renk, gr.renk, '#8E97B5') end,
               'oy', gr.oy, 'yuzde', case when top.t > 0 then round(gr.oy * 100.0 / top.t, 2) else 0 end,
               'il', coalesce(kaz.n, 0), 'aday', gr.aday, 'bagimsiz', gr.k = 'bag')
               order by coalesce(kaz.n, 0) desc, gr.oy desc, (gr.k = 'bag'), coalesce(pa.kisa, gr.kisa)), '[]'::jsonb),
             max(top.t)
        into sat, toplam
      from gr cross join top left join kaz on kaz.k = gr.k left join oyun.partiler pa on pa.id = gr.pid;
      select count(distinct (a->>'il_id'))::int into il_aday
        from jsonb_array_elements(case when jsonb_typeof(s.sonuc->'adaylar') = 'array' then s.sonuc->'adaylar' else '[]'::jsonb end) a;
      ek := ek || jsonb_build_object('kazanan_il', jsonb_array_length(kzl), 'il_aday', il_aday, 'katilim', s.sonuc->'katilim',
              'esit_il', case when jsonb_typeof(s.sonuc->'esitlik_iller') = 'array' then jsonb_array_length(s.sonuc->'esitlik_iller') else 0 end);
    else
      -- ön seçimler: parti içi listeler Sandık'ta; burada yalnız sayılar
      ek := ek || jsonb_build_object('ozet', (select coalesce(jsonb_object_agg(e.key, e.value), '{}'::jsonb)
                                              from jsonb_each(s.sonuc) e where jsonb_typeof(e.value) = 'number'));
    end if;
  else
    /* ---------------------------------------------------------------- SAYIM */
    select * into g from oyun.secim_gecesi where secim_id = s.id;
    if p_t >= s.sonuc_at then durum := 'hesaplaniyor';
    elsif g.secim_id is null or g.mod <> 'canli' then durum := 'kapandi';
    else
      gecen := extract(epoch from p_t - g.baslangic);
      select count(*), count(*) filter (where sn <= gecen), coalesce(sum(oy) filter (where sn <= gecen), 0)
        into tsandik, acilan, sayilan from oyun.secim_gecesi_sandik where secim_id = s.id;
      if gecen < 0 or tsandik = 0 then
        durum := 'kapandi';
      else
        durum := case when gecen >= g.sure_sn then 'sayim_bitti' else 'sayim' end;
        select coalesce(jsonb_object_agg(x.k, x.n), '{}'::jsonb) into dag
          from (select e.key k, sum(e.value::int) n from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
                where sd.secim_id = s.id and sd.sn <= gecen group by e.key) x;
        if s.tur = 'mv' then
          with pk as (
            select distinct a.parti_id id from oyun.adaylar a join oyun.secimler o on o.id = a.secim_id
             where o.tur = 'mv_on' and o.donem = s.donem and a.parti_id is not null and a.sira is not null
            union select substr(k, 2)::bigint from jsonb_object_keys(dag) k where k ~ '^p[0-9]+$')
          select coalesce(jsonb_agg(jsonb_build_object('k', 'p' || pa.id, 'ad', pa.kisa, 'tam', pa.ad, 'renk', coalesce(pa.renk, '#8E97B5'),
                   'oy', coalesce((dag->>('p' || pa.id))::bigint, 0),
                   'yuzde', case when sayilan > 0 then round(coalesce((dag->>('p' || pa.id))::bigint, 0) * 100.0 / sayilan, 2) else 0 end)
                   order by coalesce((dag->>('p' || pa.id))::bigint, 0) desc, pa.kisa), '[]'::jsonb)
            into sat from pk join oyun.partiler pa on pa.id = pk.id;
          select coalesce(sum(e.value::bigint), 0) into bag from jsonb_each_text(dag) e where e.key ~ '^a[0-9]+$';
          if bag > 0 or exists (select 1 from oyun.adaylar a where a.secim_id = s.id and a.parti_id is null) then
            sat := sat || jsonb_build_array(jsonb_build_object('k', 'bag', 'ad', 'Bağımsızlar', 'renk', '#8E97B5', 'oy', bag,
                     'yuzde', case when sayilan > 0 then round(bag * 100.0 / sayilan, 2) else 0 end, 'bagimsiz', true));
          end if;
          ek := ek || jsonb_build_object('baraj', (select baraj from oyun.ayarlar where id = 1),
                  'sandalye_toplam', (select coalesce(sum(coalesce(mv_secim, mv)), 600) from oyun.iller));
        elsif aday_tip then
          select coalesce(jsonb_agg(jsonb_build_object('k', 'a' || a.id, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad, '(silinmiş)'),
                   'kad', pr.kad, 'kisa', pa.kisa, 'renk', coalesce(pa.renk, '#8E97B5'), 'parti_id', a.parti_id,
                   'oy', coalesce((dag->>('a' || a.id))::bigint, 0),
                   'yuzde', case when sayilan > 0 then round(coalesce((dag->>('a' || a.id))::bigint, 0) * 100.0 / sayilan, 2) else 0 end)
                   order by coalesce((dag->>('a' || a.id))::bigint, 0) desc, a.basvuru_at, a.id), '[]'::jsonb)
            into sat
          from oyun.adaylar a left join oyun.profiller pr on pr.id = a.user_id left join oyun.partiler pa on pa.id = a.parti_id
          where a.secim_id = s.id;
        elsif bel_cok then
          -- partilerin Türkiye geneli oyu + her ilde önde olan aday (eşitlikte kimse önde sayılmaz)
          with ad as (
            select a.id, a.il_id, a.parti_id pid, coalesce('p' || a.parti_id, 'bag') k, coalesce((dag->>('a' || a.id))::bigint, 0) oy
            from oyun.adaylar a where a.secim_id = s.id),
          ild as (
            select sd.il_id, e.key ak, sum(e.value::int) n from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
            where sd.secim_id = s.id and sd.sn <= gecen group by sd.il_id, e.key),
          lid as (
            select il_id, (array_agg(ak order by n desc, ak))[1] ak, (array_agg(n order by n desc, ak))[1] n1, (array_agg(n order by n desc, ak))[2] n2
            from ild where n > 0 group by il_id),
          lk as (
            select ad.k, count(*) n from lid join ad on 'a' || ad.id = lid.ak where lid.n2 is null or lid.n1 > lid.n2 group by ad.k),
          gr as (select ad.k, max(ad.pid) pid, sum(ad.oy) oy, count(*) aday from ad group by ad.k)
          select coalesce(jsonb_agg(jsonb_build_object('k', gr.k,
                   'ad', case when gr.k = 'bag' then 'Bağımsızlar' else coalesce(pa.kisa, 'Parti') end,
                   'tam', case when gr.k = 'bag' then null else pa.ad end,
                   'renk', case when gr.k = 'bag' then '#8E97B5' else coalesce(pa.renk, '#8E97B5') end,
                   'oy', gr.oy, 'yuzde', case when sayilan > 0 then round(gr.oy * 100.0 / sayilan, 2) else 0 end,
                   'il', coalesce(lk.n, 0), 'aday', gr.aday, 'bagimsiz', gr.k = 'bag')
                   order by coalesce(lk.n, 0) desc, gr.oy desc, (gr.k = 'bag'), pa.kisa), '[]'::jsonb)
            into sat
          from gr left join lk on lk.k = gr.k left join oyun.partiler pa on pa.id = gr.pid;
          select count(*) into esit
            from (select il_id, (array_agg(n order by n desc))[1] n1, (array_agg(n order by n desc))[2] n2
                  from (select sd.il_id, e.key, sum(e.value::int) n from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) e
                        where sd.secim_id = s.id and sd.sn <= gecen group by sd.il_id, e.key) q
                  where n > 0 group by il_id) w
           where w.n2 is not null and w.n1 = w.n2;
          select count(distinct a.il_id)::int into il_aday from oyun.adaylar a where a.secim_id = s.id;
          ek := ek || jsonb_build_object('esit_il', esit, 'il_aday', il_aday,
                  'acilan_il', (select count(*) from (select il_id from oyun.secim_gecesi_sandik where secim_id = s.id
                                                      group by il_id having min(sn) <= gecen) z));
        end if;
      end if;
      ek := ek || jsonb_build_object('acilan_sandik', acilan, 'toplam_sandik', tsandik, 'sayilan_oy', sayilan,
              'toplam_oy', g.toplam_oy, 'sayim_bitis', g.baslangic + make_interval(secs => g.sure_sn));
    end if;
    toplam := sayilan;
  end if;
  return ek || jsonb_build_object('durum', durum, 'toplam', toplam, 'satirlar', sat);
end $$;
revoke all on function oyun.ssv_yaris(bigint, timestamptz) from public, anon, authenticated;

create or replace function oyun.ssv_hesapla() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); s oyun.secimler; x jsonb; liste jsonb := '[]'::jsonb; canli boolean := false; sonraki timestamptz;
begin
  for s in select * from oyun.secimler
           where oy_bit is not null and oy_bit <= t and sonuc_at > t - interval '24 hours'
           order by case when sonuc_at > t then 0 else 1 end, sonuc_at desc,
                    case tur when 'cb' then 0 when 'cb2' then 1 when 'mv' then 2 when 'mv_ara' then 3 when 'bel' then 4 when 'kurultay' then 5 else 6 end, id
           limit 40 loop
    begin
      x := oyun.ssv_yaris(s.id, t);
    exception when others then x := null;   -- tek seçimdeki beklenmedik veri vitrini düşürmesin
    end;
    if x is not null then
      liste := liste || jsonb_build_array(x);
      if x->>'durum' <> 'kesin' then canli := true; end if;
    end if;
  end loop;
  -- 11.12.2026: sıradaki sandık kapanışı; uygulama Seçim sekmesindeki "CANLI" rozetini o anda yoklar
  select min(c.oy_bit) into sonraki from oyun.secimler c
   where c.oy_bit > t and c.oy_bit < t + interval '36 hours' and not coalesce(c.sonuc ? 'iptal', false);
  return jsonb_build_object('simdi', t, 'yenile_sn', case when canli then 15 else 60 end, 'yarislar', liste, 'sonraki_at', sonraki);
end $$;
revoke all on function oyun.ssv_hesapla() from public, anon, authenticated;

create or replace function public.secim_sonuc_vitrini() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; b timestamptz;
begin
  if auth.uid() is null then raise exception 'Oturum gerekli.'; end if;
  select o.veri, o.bitis into v, b from oyun.genel_onbellek o where o.anahtar = 'secim_sonuc_vitrini';
  if v is not null and b > clock_timestamp() then return v; end if;
  -- aynı anda yüzlerce istek gelse de yalnız biri hesaplar; diğerleri o sırada eski yanıtı alır
  if pg_try_advisory_xact_lock(hashtext('secim_sonuc_vitrini')) or v is null then
    v := oyun.ssv_hesapla();
    -- önbellek sıradaki sandık kapanışını aşmaz (11.12.2026): kapanıştan sonraki ilk istek yeni seçimi görür
    perform oyun.onbellek_yaz('secim_sonuc_vitrini', v, greatest(interval '2 seconds', least(
      make_interval(secs => coalesce((v->>'yenile_sn')::int, 30)),
      coalesce((v->>'sonraki_at')::timestamptz - clock_timestamp() + interval '1 second', interval '1 hour'))));
  end if;
  return v;
end $$;
revoke all on function public.secim_sonuc_vitrini() from public, anon;
grant execute on function public.secim_sonuc_vitrini() to authenticated;
