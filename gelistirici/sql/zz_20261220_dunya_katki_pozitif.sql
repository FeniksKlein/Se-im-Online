-- =====================================================================
--  20.12.2026 · DÜNYA MASASI: KAZANÇ EĞİLİMLİ HAZİNE KATKISI
--  (Ercan: "Genelde ekonomiye para kazandırma eğiliminde olsun")
--  s = 0,6 × ülke puanı + 0,4 × ticaret
--  s ≥ 45 → kazanç: (s − 45) / 40, en çok 1 (s = 85'te tam kazanç)
--  s < 45 → kayıp:  0,5 × (s − 45) / 30, en çok −0,5 (kayıp, kazancın yarısıyla sınırlı)
--  Toplam: günde en çok +5 milyar ₺ kazanç, en çok −2,5 milyar ₺ kayıp.
--  Ayarlar dunya_ayar.p içinde (katki_denge, katki_ust, katki_alt, katki_kayip).
-- =====================================================================
update oyun.dunya_ayar set p = p || '{"katki_denge": 45, "katki_ust": 40, "katki_alt": 30, "katki_kayip": 0.5}'::jsonb where id;

create or replace function oyun.dunya_ulke_katki(p_kod text)
returns numeric language sql stable set search_path to '' as $$
  select round(coalesce((a.p->>'hazine_tavan_gunluk')::numeric, 5) * u.agirlik / nullif((select sum(agirlik) from oyun.dunya_ulke), 0)
         * case when s.v >= coalesce((a.p->>'katki_denge')::numeric, 45)
                then least(1, (s.v - coalesce((a.p->>'katki_denge')::numeric, 45)) / coalesce((a.p->>'katki_ust')::numeric, 40))
                else coalesce((a.p->>'katki_kayip')::numeric, 0.5) * greatest(-1, (s.v - coalesce((a.p->>'katki_denge')::numeric, 45)) / coalesce((a.p->>'katki_alt')::numeric, 30)) end, 3)
  from oyun.dunya_ulke u
  cross join oyun.dunya_ayar a
  cross join lateral (select 0.6 * oyun.dunya_ulke_puan(u.iliski, u.gerilim) + 0.4 * u.ticaret as v) s
  where u.kod = p_kod and a.id
$$;

select oyun.dunya_onbellek_yap();
