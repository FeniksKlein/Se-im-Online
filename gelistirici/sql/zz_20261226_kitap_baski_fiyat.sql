-- 26.12.2026 (Destek #3754 incelemesi): kitap 100 ₺'den bastırılıp (baskı gideri fiyatın %40'ı) sonra fiyatı 2.000 ₺'ye çıkarılabiliyordu.
-- Kural: baskısı duran kitabın fiyatı, basıldığı fiyatın üstüne çıkamaz. Stok bitince yeni fiyat serbesttir; yeni baskı o fiyattan ödenir.
alter table oyun.uc_kitap add column if not exists baski_fiyat numeric;
-- Eldeki kitaplar bugünkü fiyatlarıyla başlar (geçmişe dönük değişiklik yok).
update oyun.uc_kitap set baski_fiyat = fiyat where durum = 'yayinda' and stok > 0 and baski_fiyat is null;
do $y$
declare d text := pg_get_functiondef('public.uc_kitap_islem(text,bigint,jsonb)'::regprocedure); y jsonb; eski text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array('    if k.durum=''yayinda'' and price=k.fiyat then', '    if k.durum = ''yayinda'' and k.stok > 0 and price > k.fiyat and price > coalesce(k.baski_fiyat, k.fiyat) then /*BASKI_FIYAT*/
      raise exception ''Bu kitabın elde kalan baskısı % ₺ fiyattan basıldı; stok bitmeden bunun üstüne çıkamazsın. Stok bitince yeni fiyatı belirleyebilirsin, yeni baskı o fiyattan yapılır.'', oyun.tl(coalesce(k.baski_fiyat, k.fiyat));
    end if;
    if k.durum=''yayinda'' and price=k.fiyat then'),
    jsonb_build_array('    update oyun.uc_kitap set stok=stok+qty,durum=''yayinda'',', '    update oyun.uc_kitap set baski_fiyat = case when stok > 0 then least(coalesce(baski_fiyat, price), price) else price end, stok=stok+qty,durum=''yayinda'','))) loop
    eski := y->>0;
    if position(y->>1 in d) > 0 then continue; end if;
    if (length(d) - length(replace(d, eski, ''))) / length(eski) <> 1 then raise exception 'yama yeri bulunamadı: %', left(eski, 80); end if;
    d := replace(d, eski, y->>1);
  end loop;
  execute d;
end $y$;
