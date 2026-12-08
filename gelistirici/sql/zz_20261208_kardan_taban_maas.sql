-- =====================================================================
--  08.12.2026  İŞ İLANINDA KÂRA GÖRE TABAN MAAŞ (destek #1629, KnnCml önerisi)
--  Taban = genel taban (1.500 ₺) + son 7 tam günün günlük ortalama kârının %25'i / şirketin kontenjanı.
--  Üst sınır 3.000 ₺: çalışanın şirkete getirdiği katma değer (2.500 × 1,35 = 3.375 ₺) altında kalır; işçi almak zarar ettirmez.
--  - Kâr: sirket_hareket faaliyet geliri - gideri. Personel mesaisi ve ihale blokesi/iadesi sayılmaz.
--  - 7 günden yeni şirket ve zarar eden şirket: yalnız genel taban.
--  - Süren sözleşmelere dokunulmaz; maaş tabanın altına DÜŞÜRÜLEMEZ, artırmak her zaman serbest.
--  - Kuraldan önce verilmiş, tabanın altındaki ilanda yeni işçi alınırken ilanın güncellenmesi istenir.
--    Kuraldan sonra verilen ilanda, ilanın verildiği günkü taban geçerlidir.
--  Ayarlar: oyun.kg_ayar taban_kar_oran, taban_ust, taban_basla. Yeni para üretilmez.
-- =====================================================================
alter table oyun.kg_ayar add column if not exists taban_kar_oran numeric not null default 25;
alter table oyun.kg_ayar add column if not exists taban_ust numeric not null default 3000;
alter table oyun.kg_ayar add column if not exists taban_basla timestamptz not null default now();

create or replace function oyun.ist_taban_detay(p_sirket bigint)
 returns jsonb language plpgsql stable set search_path to ''
as $function$
declare a oyun.kg_ayar := oyun.kg_a(); s oyun.sirketler; kar numeric := 0; pay numeric := 0; k int; ust numeric; yeni boolean;
  g1 timestamptz := ((oyun.simdi() at time zone 'Europe/Istanbul')::date)::timestamp at time zone 'Europe/Istanbul';
  g0 timestamptz := g1 - interval '7 days';
begin
  select * into s from oyun.sirketler where id = p_sirket;
  k := greatest(1, coalesce(oyun.ist_kontenjan(p_sirket), 1));
  yeni := s.id is null or s.kurulus > g0;
  if not yeni then
    select coalesce(sum(coalesce(h.faaliyet_gelir, 0) - coalesce(h.faaliyet_gider, 0)), 0) / 7 into kar
      from oyun.sirket_hareket h
     where h.sirket_id = p_sirket and h.zaman >= g0 and h.zaman < g1
       and coalesce(h.aciklama, '') not like 'Personel mesaisi:%' and coalesce(h.aciklama, '') not like '%bloke%';
  end if;
  ust := greatest(a.maas_taban, least(a.taban_ust, a.maas_tavan, floor(a.piyasa_ucret * a.katma_kat)));
  pay := floor(greatest(0, kar) * a.taban_kar_oran / 100 / k / 50) * 50;
  pay := least(pay, ust - a.maas_taban);
  return jsonb_build_object('taban', a.maas_taban + pay, 'genel', a.maas_taban, 'pay', pay, 'gunluk_kar', round(kar),
    'oran', a.taban_kar_oran, 'kontenjan', k, 'ust', ust, 'yeni', yeni);
end $function$;

create or replace function oyun.ist_taban(p_sirket bigint)
 returns numeric language sql stable set search_path to ''
as $function$ select (oyun.ist_taban_detay(p_sirket)->>'taban')::numeric $function$;

revoke all on function oyun.ist_taban_detay(bigint), oyun.ist_taban(bigint) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  -- 1) İlan verme / güncelleme
  d := pg_get_functiondef('public.istihdam_ilan_ver(bigint,numeric,integer,text)'::regprocedure);
  if position('/*KAR_TABAN*/' in d) = 0 then
    y := replace(d, $a$  k := oyun.ist_kontenjan(s.id);$a$, $b$  /*KAR_TABAN*/
  if m < oyun.ist_taban(s.id) then
    raise exception 'Bu şirkette günlük maaş en az % ₺ olmalı: % ₺ genel taban + şirketin son 7 günlük kârından çalışan payı.', oyun.tl(oyun.ist_taban(s.id)), oyun.tl(a.maas_taban);
  end if;
  k := oyun.ist_kontenjan(s.id);$b$);
    if y = d then raise exception 'istihdam_ilan_ver yaması tutmadı'; end if;
    execute y;
  end if;

  -- 2) Çalışanın maaşı tabanın altına düşürülemez (artırmak serbest)
  d := pg_get_functiondef('public.istihdam_maas(bigint,numeric)'::regprocedure);
  if position('/*KAR_TABAN*/' in d) = 0 then
    y := replace(d, $a$  update oyun.istihdam set maas = m where id = i.id;$a$, $b$  /*KAR_TABAN*/
  if m < i.maas and m < oyun.ist_taban(i.sirket_id) then
    raise exception 'Maaş bu şirketin taban maaşının (% ₺) altına düşürülemez. Taban, şirketin son 7 günlük kârına göre belirlenir.', oyun.tl(oyun.ist_taban(i.sirket_id));
  end if;
  update oyun.istihdam set maas = m where id = i.id;$b$);
    if y = d then raise exception 'istihdam_maas yaması tutmadı'; end if;
    execute y;
  end if;

  -- 3) Kuraldan önceki ilanla yeni işçi alınırken ilan güncellenir
  d := pg_get_functiondef('public.istihdam_basvuru_karar(bigint,boolean)'::regprocedure);
  if position('/*KAR_TABAN*/' in d) = 0 then
    y := replace(d, $a$  update oyun.istihdam_basvuru set durum = 'kabul', karar_zaman = t where id = b.id;$a$, $b$  /*KAR_TABAN*/
  if il.id is not null and il.guncelleme < (select taban_basla from oyun.kg_ayar where id = 1) and il.maas < oyun.ist_taban(b.sirket_id) then
    raise exception 'İlanındaki maaş (% ₺) bu şirketin taban maaşının (% ₺) altında. Önce "İş ilanı" bölümünden maaşı güncelle, sonra başvuruyu kabul et.', oyun.tl(il.maas), oyun.tl(oyun.ist_taban(b.sirket_id));
  end if;
  update oyun.istihdam_basvuru set durum = 'kabul', karar_zaman = t where id = b.id;$b$);
    if y = d then raise exception 'istihdam_basvuru_karar yaması tutmadı'; end if;
    execute y;
  end if;

  -- 4) Personel ekranı: mağazadaki uygulama maas_taban alanını zaten gösterir
  d := pg_get_functiondef('public.istihdam_sirket(bigint)'::regprocedure);
  if position('ist_taban' in d) = 0 then
    y := replace(d, $a$'maas_taban', a.maas_taban,$a$, $b$'maas_taban', oyun.ist_taban(s.id), 'taban_detay', oyun.ist_taban_detay(s.id),$b$);
    if y = d then raise exception 'istihdam_sirket yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;
