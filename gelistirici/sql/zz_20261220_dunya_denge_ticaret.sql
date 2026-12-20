-- =====================================================================
--  20.12.2026 · DÜNYA MASASI: ÜLKE ÜLKE PARA + DÜNYA DENGELERİ
--  (Ercan: "Dünya ülkeleri ile iyi olmak ülkeye para kazandırsın kötü olmak para kaybettirsin;
--   gerçek dünya dengeleri olsun, Amerika ile aramız iyiyse Rusya biraz düşsün")
--  1) Her ülke Hazine'ye kendi payını getirir ya da götürür:
--       katkı = tavan × (ülke ağırlığı / toplam ağırlık) × f,
--       f = ((0,6 × ülke puanı + 0,4 × ticaret) − 60) / 30, −1…+1 arasında.
--     Toplam tavan günde ±5 milyar ₺ (önce endeks üzerinden ±1). Dünya günde iki kez
--     güncellendiği için her güncellemede yarısı işlenir. Büyüme ve kur etkisi eskisi gibi endeksten.
--  2) Dünya dengeleri (oyun.dunya_denge): bir ülkeyle ilişki bir bakan işlemiyle değişince
--     rakipleri ters yönde, müttefikleri aynı yönde oransal etkilenir (ör. ABD +6 → Rusya −2,1).
--     Yalnız oyuncu işlemlerinde çalışır (zincirleme yok). Haber metnine eklenir.
-- =====================================================================

create table if not exists oyun.dunya_denge(
  ulke text not null references oyun.dunya_ulke(kod),
  diger text not null references oyun.dunya_ulke(kod),
  oran numeric not null check (oran between -1 and 1 and oran <> 0),
  aciklama text,
  primary key (ulke, diger),
  check (ulke <> diger)
);
alter table oyun.dunya_denge enable row level security;

-- Çiftler iki yönlü yazılır.
insert into oyun.dunya_denge(ulke, diger, oran, aciklama)
select x.a2, x.b2, v.o, v.c from (values
  ('abd','rusya',-0.35,'Küresel rekabet, NATO–Rusya gerginliği'),
  ('abd','cin',-0.30,'Ticaret ve teknoloji rekabeti'),
  ('abd','iran',-0.40,'Yaptırımlar ve bölgesel rekabet'),
  ('rusya','ingiltere',-0.25,'Ukrayna savaşı sonrası gerginlik'),
  ('rusya','almanya',-0.20,'Enerji ve yaptırım gerginliği'),
  ('rusya','fransa',-0.20,'Avrupa güvenliği gerginliği'),
  ('cin','ingiltere',-0.10,'Teknoloji ve güvenlik rekabeti'),
  ('iran','azerbaycan',-0.15,'Güney Kafkasya gerginliği'),
  ('abd','ingiltere',0.20,'Yakın müttefikler'),
  ('almanya','fransa',0.20,'AB''nin iki büyüğü'),
  ('fransa','yunanistan',0.15,'Savunma iş birliği'),
  ('rusya','iran',0.15,'Stratejik yakınlık'),
  ('rusya','cin',0.15,'Stratejik ortaklık')
) v(a, b, o, c)
cross join lateral (values (v.a, v.b), (v.b, v.a)) x(a2, b2)
on conflict do nothing;

create or replace function oyun.dunya_denge_uygula(p_kod text, p_delta numeric)
returns jsonb language plpgsql set search_path to '' as $$
declare r record; d numeric; sonuc jsonb := '[]'::jsonb;
begin
  if p_kod is null or coalesce(p_delta, 0) = 0 then return sonuc; end if;
  for r in select dd.diger, dd.oran, u.ad, u.bayrak from oyun.dunya_denge dd join oyun.dunya_ulke u on u.kod = dd.diger
           where dd.ulke = p_kod order by abs(dd.oran) desc loop
    d := round(p_delta * r.oran, 1);
    if d = 0 then continue; end if;
    update oyun.dunya_ulke set iliski = oyun.sinir(iliski + d, -100, 100) where kod = r.diger;
    sonuc := sonuc || jsonb_build_object('kod', r.diger, 'ad', r.ad, 'bayrak', r.bayrak, 'iliski', d);
  end loop;
  return sonuc;
end $$;

create or replace function oyun.dunya_denge_metin(p jsonb)
returns text language sql immutable set search_path to '' as $$
  select case when p is null or jsonb_array_length(p) = 0 then '' else
    'Dünya dengeleri: ' || string_agg((x->>'ad') || ' ' || case when (x->>'iliski')::numeric > 0 then '+' else '' end || replace(trim(to_char((x->>'iliski')::numeric, 'FM9990.0')), '.', ','), ', ') || '.'
  end from jsonb_array_elements(coalesce(p, '[]'::jsonb)) x
$$;

-- Ülkenin Hazine'ye günlük katkısı (milyar ₺)
create or replace function oyun.dunya_ulke_katki(p_kod text)
returns numeric language sql stable set search_path to '' as $$
  select round(coalesce((a.p->>'hazine_tavan_gunluk')::numeric, 5) * u.agirlik / nullif((select sum(agirlik) from oyun.dunya_ulke), 0)
         * greatest(-1, least(1, ((0.6 * oyun.dunya_ulke_puan(u.iliski, u.gerilim) + 0.4 * u.ticaret) - 60) / 30)), 3)
  from oyun.dunya_ulke u, oyun.dunya_ayar a where u.kod = p_kod and a.id
$$;

create or replace function oyun.dunya_hazine_gunluk()
returns numeric language sql stable set search_path to '' as $$
  select coalesce(round(sum(oyun.dunya_ulke_katki(kod)), 3), 0) from oyun.dunya_ulke
$$;

update oyun.dunya_ayar set p = p || '{"hazine_tavan_gunluk": 5}'::jsonb where id;

-- Günlük güncelleme: Hazine etkisi ülke ülke toplamdan
do $do$
declare d text;
  eski text := $q$'hazine', round(sap * coalesce((a.p->>'hazine_tavan_gunluk')::numeric, 1) / 2, 4),$q$;
  yeni text := $q$'hazine', round(oyun.dunya_hazine_gunluk() / 2, 4), /*DUNYA_ULKE_KATKI*/$q$;
begin
  d := pg_get_functiondef('oyun.dunya_tick(boolean)'::regprocedure);
  if strpos(d, 'DUNYA_ULKE_KATKI') = 0 then
    if strpos(d, eski) = 0 then raise exception 'dunya_tick: hazine satırı bulunamadı'; end if;
    execute replace(d, eski, yeni);
  end if;
end $do$;

-- Önbellek: ülke katkısı + dengeler, toplam günlük Hazine etkisi
do $do$
declare d text;
begin
  d := pg_get_functiondef('oyun.dunya_onbellek_yap()'::regprocedure);
  if strpos(d, 'DUNYA_ULKE_KATKI') = 0 then
    d := replace(d, $q$'hazine_gunluk', round(oyun.dunya_sapma() * coalesce((a.p->>'hazine_tavan_gunluk')::numeric, 1), 2),$q$,
                    $q$'hazine_gunluk', round(oyun.dunya_hazine_gunluk(), 2), /*DUNYA_ULKE_KATKI*/$q$);
    d := replace(d, $q$'son_ziyaret', u.son_ziyaret,$q$,
                    $q$'katki', round(oyun.dunya_ulke_katki(u.kod), 2),
        'denge', (select coalesce(jsonb_agg(jsonb_build_object('kod', dd.diger, 'ad', x.ad, 'bayrak', x.bayrak, 'oran', dd.oran) order by dd.oran), '[]'::jsonb)
                  from oyun.dunya_denge dd join oyun.dunya_ulke x on x.kod = dd.diger where dd.ulke = u.kod),
        'son_ziyaret', u.son_ziyaret,$q$);
    if strpos(d, 'DUNYA_ULKE_KATKI') = 0 or strpos(d, '''katki''') = 0 then raise exception 'dunya_onbellek_yap: değişiklik uygulanamadı'; end if;
    execute d;
  end if;
end $do$;

-- Bakan işlemleri: dengeleri uygula, metne ve sonuca ekle
do $do$
declare d text; n int;
begin
  d := pg_get_functiondef('oyun.dunya_islem_yap(uuid, boolean, text, jsonb)'::regprocedure);
  if strpos(d, 'DUNYA_DENGE') = 0 then
    d := replace(d, 'mem numeric := 0;', 'mem numeric := 0; yan jsonb; /*DUNYA_DENGE*/');
    d := replace(d, $q$    insert into oyun.dunya_islem(user_id, bakanlik, tur, ulke_kod, il_id, maliyet, sonuc)$q$,
      $q$    yan := oyun.dunya_denge_uygula(u.kod, (sonuc->>'iliski')::numeric);
    if jsonb_array_length(yan) > 0 then sonuc := sonuc || jsonb_build_object('denge', yan); metin := metin || ' ' || oyun.dunya_denge_metin(yan); end if;
    insert into oyun.dunya_islem(user_id, bakanlik, tur, ulke_kod, il_id, maliyet, sonuc)$q$);
    d := replace(d, $q$    insert into oyun.dunya_islem(user_id, bakanlik, tur, ulke_kod, maliyet, sonuc) values (p_user, bk, 'tatbikat'$q$,
      $q$    if u.kod is not null then
      yan := oyun.dunya_denge_uygula(u.kod, (sonuc->>'iliski')::numeric);
      if jsonb_array_length(yan) > 0 then sonuc := sonuc || jsonb_build_object('denge', yan); metin := metin || ' ' || oyun.dunya_denge_metin(yan); end if;
    end if;
    insert into oyun.dunya_islem(user_id, bakanlik, tur, ulke_kod, maliyet, sonuc) values (p_user, bk, 'tatbikat'$q$);
    select count(*) into n from regexp_matches(d, 'dunya_denge_uygula', 'g');
    if n <> 2 then raise exception 'dunya_islem_yap: denge eklenemedi (%).', n; end if;
    execute d;
  end if;
end $do$;

select oyun.dunya_onbellek_yap();
