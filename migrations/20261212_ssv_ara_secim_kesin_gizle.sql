-- 12.12.2026 (Ercan): "Ara seçim sonuçları seçimden sonra Seçim sekmesinden kalksın; altta Türkiye haritasında zaten görünüyor."
-- Belediye tekrar/ara seçimi ve milletvekili ara seçimi: canlı sayımda görünür, resmî sonuçtan sonra vitrinden düşer.
-- Genel seçimler (cb, cb2, mv, 81 il belediye) ve kurultay (haritada yok) 24 saat kalmaya devam eder. (canlıya uygulandı)
create table if not exists bakim.fonksiyon_yedek_20261212c (ad text, tanim text, zaman timestamptz default now());
do $$
declare d text := pg_get_functiondef('oyun.ssv_hesapla()'::regprocedure);
  a text := '    if x is not null then
      liste := liste || jsonb_build_array(x);';
  b text := '    if x is not null and x->>''durum'' = ''kesin'' and s.tur <> ''kurultay'' and (coalesce(s.ara, false) or s.hedef_il_id is not null) then
      x := null;   /*ARA_KESIN_GIZLE*/
    end if;
    if x is not null then
      liste := liste || jsonb_build_array(x);';
begin
  if strpos(d, 'ARA_KESIN_GIZLE') > 0 then return; end if;
  if strpos(d, a) = 0 then raise exception 'ssv_hesapla: metin bulunamadı'; end if;
  insert into bakim.fonksiyon_yedek_20261212c(ad, tanim) values ('ssv_hesapla', d);
  execute replace(d, a, b);
end $$;
delete from oyun.genel_onbellek where anahtar = 'secim_sonuc_vitrini';
