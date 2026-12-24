-- 24.12.2026 · Yönetim panelindeki oyuncu araması Ad Soyad ile de bulur (Ercan: "ad soyad ile oyuncu bulamıyorum")
-- Türkçe harf ve büyük/küçük harf farkı gözetilmez; tam ve baştan eşleşen önce gelir; sonuca 'ad_soyad' eklenir.
select oyun.yama_tek('public.yk_oyuncular(text,text,text,integer,integer)'::regprocedure, 'ara_ad_soyad_20261224',
  array[
    $a$ara text := nullif(btrim(coalesce(p_ara, '')), '');$a$,
    $a$or pr.id::text = ara)$a$,
    $a$'id', y.id, 'kad', y.kad,$a$,
    $a$case when p_sirala = 'ad' then lower(x.kad) end asc,$a$
  ],
  array[
    $b$ara text := nullif(btrim(coalesce(p_ara, '')), '');
        q text := nullif(oyun.arama_katla(btrim(regexp_replace(coalesce(p_ara, ''), '\s+', ' ', 'g'))), ''); /* ara_ad_soyad_20261224 */$b$,
    $b$or pr.id::text = ara
             or position(q in oyun.arama_katla(pr.kad)) > 0
             or position(q in oyun.arama_katla(regexp_replace(pr.ad_soyad, '\s+', ' ', 'g'))) > 0)$b$,
    $b$'id', y.id, 'kad', y.kad, 'ad_soyad', nullif(btrim(y.ad_soyad), ''),$b$,
    $b$case when p_sirala = 'ad' and q is not null then
                  case when q in (oyun.arama_katla(x.kad), oyun.arama_katla(btrim(x.ad_soyad))) then 0
                       when starts_with(oyun.arama_katla(x.kad), q) or starts_with(oyun.arama_katla(btrim(x.ad_soyad)), q) then 1
                       else 2 end end asc,
                case when p_sirala = 'ad' then lower(x.kad) end asc,$b$
  ],
  array[1, 1, 1, 1]);
