-- 2026-12-06: Etkinlik (konser/konferans/forum/fuar) NPC katılımına başa baş tabanı.
-- Sorun: 06.12 sabahı NPC kanal ayarında 'etkinlik' açıldı; yeni talep modelinde konser referans
-- fiyatı ~1.000 ₺, oyuncuların çoğu 3.000 ₺ bilet koyduğu için talep %2 tabanına düştü (500 kişilik
-- salonda 10 bilet) ve her etkinlik ~21-22 bin ₺ zarar etti.
-- Kural (Ercan): NPC makul alım yapsın; ne aşırı alım, ne zarar — duruma göre.
-- Çözüm: talep modeli aynen kalır (fiyat, il ekonomisi, marka, rekabet, sıklık, haftalık tavan);
-- faal şirketin etkinliği en kötü başa baş kapanır, kâr yalnız makul fiyat/talep ile oluşur.
-- Kapalı (faal olmayan) şirketin etkinliğine NPC gelmez. Canlıya 2026-12-06 22:47'de uygulandı.
do $$
declare src text := pg_get_functiondef('oyun.uc_etkinlik_tick'::regproc); yeni text;
begin
  if position('ETK_BASABAS_TABAN' in src) > 0 then return; end if;
  yeni := replace(src,
'       if guest < ham then perform oyun.nk_tavan_bildir(v.sirket_id, ''etkinlik'', t); end if;
     end if;',
'       if guest < ham then perform oyun.nk_tavan_bildir(v.sirket_id, ''etkinlik'', t); end if;
     end if;
     /*ETK_BASABAS_TABAN 2026-12-06: faal şirketin etkinliği zararda kalmaz; talep zayıfsa (fahiş fiyat, rekabet,
       sık etkinlik) sanal katılım en az başa baş noktasına gelir, kâr ise yalnız makul fiyat/talep ile oluşur.*/
     if v.aktif and birim > 0 and acik > 0 then
       guest := greatest(guest, least(greatest(0, v.kapasite - v.satilan), ceil((acik + 1) / birim)::integer));
     end if;');
  if yeni = src then raise exception 'Yama noktası bulunamadı'; end if;
  execute yeni;
end $$;
