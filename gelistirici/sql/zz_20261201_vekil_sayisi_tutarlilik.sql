-- =====================================================================
--  01.12.2026 · MİLLETVEKİLİ SAYILARI HER EKRANDA AYNI
--  Şikâyet: MBP için Meclis ekranı 117, Partim ekranı 132 gösteriyordu; doğrusu 125.
--  Sebep: üç ayrı sayım vardı —
--    • meclis(): seçildiği parti (makamlar.parti_id) + son 7 günde girmeyen vekili saymıyordu → 117
--    • parti_detay()/partiler(): seçildiği parti, partisinden ayrılanlar da sayılıyordu → 132
--    • meclis_sandalye()/meclis_vekiller()/gruplar_canli(): şimdiki parti ama 7 gün filtresi
--  Tek kural (TBMM'deki gibi; dolu_sandalye() ile aynı): görevdeki (bit is null), hesabı kapatılmamış
--  her milletvekili, ŞU ANKİ partisinde sayılır; partisi yoksa bağımsızdır. Oyuna girmemek vekilliği
--  düşürmez (2026-10-31 kuralı: ihmal yüzünden görevden alma yok).
--  Oturum yoklaması/nisap gibi "kim orada" hesaplarına dokunulmaz. Oyuncu verisi değişmez.
-- =====================================================================

create or replace function oyun.vekil_parti_sayim() returns table(parti_id bigint, n integer)
language sql stable set search_path = '' as $$
  select p.parti_id, count(distinct m.user_id)::int
  from oyun.makamlar m join oyun.profiller p on p.id = m.user_id
  where m.tur = 'mv' and m.bit is null and not coalesce(p.yasakli, false)
  group by p.parti_id
$$;

create or replace function oyun.parti_vekil_sayi(p_parti bigint) returns integer
language sql stable set search_path = '' as $$
  select coalesce((select n from oyun.vekil_parti_sayim() where parti_id = p_parti), 0)
$$;

create or replace function public.meclis() returns jsonb
language sql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
WITH v AS (
 SELECT DISTINCT ON (m.user_id) m.user_id, p.parti_id, m.il_id, p.kad
 FROM oyun.makamlar m
 JOIN oyun.profiller p ON p.id = m.user_id
 WHERE m.tur = 'mv' AND m.bit IS NULL
   AND NOT COALESCE(p.yasakli, false)
 ORDER BY m.user_id, m.bas DESC
)
SELECT jsonb_build_object(
 'toplam', coalesce((SELECT sum(coalesce(mv_secim, mv))::int FROM oyun.iller), 600),
 'anayasal', coalesce((SELECT deger::int FROM oyun.anayasa WHERE kod = 'milletvekili_sayisi'), 600),
 'dolu', (SELECT count(*) FROM v),
 'bagimsiz', (SELECT count(*) FROM v WHERE parti_id IS NULL),
 'partiler', coalesce((SELECT jsonb_agg(oyun.parti_json(x.parti_id) || jsonb_build_object('n', x.n) ORDER BY x.n DESC)
   FROM (SELECT parti_id, count(*) n FROM v WHERE parti_id IS NOT NULL GROUP BY parti_id) x), '[]'::jsonb),
 'vekiller', coalesce((SELECT jsonb_agg(jsonb_build_object('kad', v.kad, 'il', i.ad, 'parti_id', v.parti_id,
                  'bagimsiz', v.parti_id IS NULL) ORDER BY i.ad, v.parti_id NULLS LAST)
   FROM v JOIN oyun.iller i ON i.id = v.il_id), '[]'::jsonb)
)
$function$;

create or replace function oyun.gruplar_canli() returns table(parti_id bigint, vekil integer, sira integer)
language sql stable set search_path to '' as $function$
 WITH g AS (
   SELECT s.parti_id, s.n AS vekil FROM oyun.vekil_parti_sayim() s WHERE s.parti_id IS NOT NULL
 )
 SELECT g.parti_id, g.vekil, (row_number() OVER (ORDER BY g.vekil DESC, g.parti_id))::integer
 FROM g WHERE g.vekil >= oyun.grup_esigi(oyun.dolu_sandalye())
$function$;

-- Tanımı büyük ve sık değişen fonksiyonlarda yalnız sayım parçası değiştirilir (işaret: vekil_tutarli)
do $m$
declare d text; f text; eski text; yeni text;
begin
  -- parti_detay ve partiler: seçildiği parti → şimdiki parti
  foreach f in array array['public.parti_detay(bigint)', 'public.partiler()'] loop
    d := pg_get_functiondef(f::regprocedure);
    eski := $$'vekil',(select count(*) from oyun.makamlar m where m.tur='mv' and m.bit is null and m.parti_id=pa.id)$$;
    yeni := $$'vekil',oyun.parti_vekil_sayi(pa.id) /* vekil_tutarli */$$;
    if position('vekil_tutarli' in d) = 0 then
      if position(eski in d) = 0 then raise exception '% tanımı değişmiş, elle kontrol gerekiyor', f; end if;
      execute replace(d, eski, yeni);
    end if;
  end loop;
  -- meclis_sandalye ve meclis_vekiller (güncel dönem): 7 gün filtresi kalkar
  foreach f in array array['public.meclis_sandalye(integer)', 'public.meclis_vekiller(integer,bigint,boolean)'] loop
    d := pg_get_functiondef(f::regprocedure);
    if position('vekil_tutarli' in d) = 0 then
      eski := 'and not pr.yasakli and pr.son_gorulme >= oyun.simdi() - interval ''7 days''';
      if position(eski in d) = 0 then raise exception '% tanımı değişmiş, elle kontrol gerekiyor', f; end if;
      execute replace(d, eski, 'and not coalesce(pr.yasakli, false) /* vekil_tutarli */');
    end if;
  end loop;
end $m$;

revoke all on function oyun.vekil_parti_sayim(), oyun.parti_vekil_sayi(bigint) from public, anon, authenticated;

-- Ek: Partiler/kimlik listesi, Türkiye haritası (il il vekil) ve Süper Yönetici Portalı da aynı kurala bağlanır
do $m$
declare d text; r text[]; i int; f text;
  degis jsonb := jsonb_build_array(
    jsonb_build_array('public.parti_kimlikleri()',
      $$'vekil',(select count(*) from oyun.makamlar m where m.tur='mv' and m.bit is null and m.parti_id=pa.id)$$,
      $$'vekil',oyun.parti_vekil_sayi(pa.id) /* vekil_tutarli */$$),
    jsonb_build_array('public.harita()',
      $$select parti_id,count(*) n
        from oyun.makamlar m
        where m.tur='mv' and m.il_id=i.id and m.bit is null
        group by parti_id$$,
      $$select pr.parti_id,count(distinct m.user_id) n /* vekil_tutarli */
        from oyun.makamlar m join oyun.profiller pr on pr.id=m.user_id
        where m.tur='mv' and m.il_id=i.id and m.bit is null and not coalesce(pr.yasakli,false)
        group by pr.parti_id$$),
    jsonb_build_array('public.yp_siyaset()',
      $$'mv', (select count(*) from oyun.makamlar m where m.parti_id = pa.id and m.tur = 'mv' and m.bit is null),$$,
      $$'mv', oyun.parti_vekil_sayi(pa.id) /* vekil_tutarli */,$$),
    jsonb_build_array('public.yp_siyaset()',
      $$'dolu', (select count(*) from oyun.makamlar where tur = 'mv' and bit is null),$$,
      $$'dolu', oyun.dolu_sandalye(),$$),
    jsonb_build_array('public.yp_siyaset()',
      $$from (select parti_id, count(*) n from oyun.makamlar where tur = 'mv' and bit is null group by parti_id) z$$,
      $$from (select s.parti_id, s.n from oyun.vekil_parti_sayim() s) z$$));
begin
  for i in 0 .. jsonb_array_length(degis) - 1 loop
    f := degis->i->>0;
    d := pg_get_functiondef(f::regprocedure);
    if position(degis->i->>2 in d) > 0 then continue; end if;
    if position(degis->i->>1 in d) = 0 then raise exception '% tanımı değişmiş, elle kontrol gerekiyor (%)', f, i; end if;
    execute replace(d, degis->i->>1, degis->i->>2);
  end loop;
end $m$;

-- Ek 2: Meclis › Sandalyeler kartı (meclis_rehber → meclis_rehber_canli, 15 sn önbellek) da 7 gün filtresini bırakır
do $m$
declare d text; eski text := $$where m.tur = 'mv' and m.bit is null and not pr.yasakli and pr.son_gorulme >= oyun.simdi() - interval '7 days'$$;
begin
  d := pg_get_functiondef('oyun.meclis_rehber_canli()'::regprocedure);
  if position('vekil_tutarli' in d) = 0 then
    if position(eski in d) = 0 then raise exception 'meclis_rehber_canli tanımı değişmiş'; end if;
    execute replace(d, eski, $$where m.tur = 'mv' and m.bit is null and not coalesce(pr.yasakli, false) /* vekil_tutarli */$$);
  end if;
end $m$;
