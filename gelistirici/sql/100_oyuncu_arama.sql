-- 16 Ekim 2026: Tum oyuncular icin il, parti ve kullanici adi ile arama.
-- Oyuncu verilerini degistirmez; yalnizca herkese acik profil alanlarini dondurur.

-- 6 Aralik 2026: Oyunda gorunen ad Ad Soyad oldugu icin arama hem kullanici adinda
-- hem Ad Soyad'da yapilir; Turkce harf ve buyuk/kucuk harf farki gozetilmez
-- ("selahattin ozturk" -> "Selahattin Öztürk"). Sonuca gorunen ad 'ad' alaniyla eklenir.
CREATE OR REPLACE FUNCTION oyun.arama_katla(p text)
RETURNS text
LANGUAGE sql IMMUTABLE PARALLEL SAFE
AS $f$
  SELECT translate(lower(translate(coalesce(p, ''), 'İIÇŞĞÖÜÂÎÛ', 'iıçşğöüâîû')), 'çşğöüıâîû', 'csgouiaiu')
$f$;

CREATE OR REPLACE FUNCTION public.oyuncu_arama(
  p_aranan text DEFAULT '',
  p_il integer DEFAULT NULL,
  p_parti bigint DEFAULT NULL,
  p_limit integer DEFAULT 30,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER
SET search_path TO 'oyun', 'public', 'pg_temp'
AS $$
DECLARE
  v_kullanici uuid := auth.uid();
  v_aranan text := left(btrim(regexp_replace(coalesce(p_aranan, ''), '^@+|\s+', ' ', 'g')), 40);
  v_q text;
  v_limit integer := least(greatest(coalesce(p_limit, 30), 1), 50);
  v_offset integer := least(greatest(coalesce(p_offset, 0), 0), 10000);
  v_toplam integer;
  v_oyuncular jsonb;
BEGIN
  IF v_kullanici IS NULL OR NOT EXISTS (
    SELECT 1 FROM oyun.profiller WHERE id = v_kullanici AND NOT yasakli
  ) THEN
    RAISE EXCEPTION 'Oyuncu oturumu gerekli.';
  END IF;
  v_q := oyun.arama_katla(btrim(v_aranan));

  SELECT count(*) INTO v_toplam
  FROM oyun.profiller pr
  WHERE NOT pr.yasakli
    AND (v_q = '' OR position(v_q IN oyun.arama_katla(pr.kad)) > 0
                  OR position(v_q IN oyun.arama_katla(pr.ad_soyad)) > 0)
    AND (p_il IS NULL OR pr.il_id = p_il)
    AND (p_parti IS NULL OR (p_parti = 0 AND pr.parti_id IS NULL) OR pr.parti_id = p_parti);

  SELECT coalesce(jsonb_agg(to_jsonb(x) - 'sira' ORDER BY x.sira, lower(coalesce(x.ad, x.kad)), x.kad), '[]'::jsonb)
    INTO v_oyuncular
  FROM (
    SELECT pr.kad, nullif(btrim(pr.ad_soyad), '') AS ad, pr.il_id, i.ad AS il_ad,
           oyun.parti_json(pr.parti_id) AS parti, oyun.unvan(pr.id) AS unvan,
           CASE WHEN v_q = '' THEN 3
                WHEN oyun.arama_katla(pr.kad) = v_q OR oyun.arama_katla(pr.ad_soyad) = v_q THEN 0
                WHEN oyun.arama_katla(pr.kad) LIKE v_q || '%' OR oyun.arama_katla(pr.ad_soyad) LIKE v_q || '%' THEN 1
                ELSE 2 END AS sira
    FROM oyun.profiller pr
    JOIN oyun.iller i ON i.id = pr.il_id
    WHERE NOT pr.yasakli
      AND (v_q = '' OR position(v_q IN oyun.arama_katla(pr.kad)) > 0
                    OR position(v_q IN oyun.arama_katla(pr.ad_soyad)) > 0)
      AND (p_il IS NULL OR pr.il_id = p_il)
      AND (p_parti IS NULL OR (p_parti = 0 AND pr.parti_id IS NULL) OR pr.parti_id = p_parti)
    ORDER BY sira, lower(coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)), pr.kad
    LIMIT v_limit OFFSET v_offset
  ) x;

  RETURN jsonb_build_object('toplam', v_toplam, 'oyuncular', v_oyuncular);
END;
$$;

REVOKE ALL ON FUNCTION public.oyuncu_arama(text, integer, bigint, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.oyuncu_arama(text, integer, bigint, integer, integer) TO authenticated;
