-- 24.12.2026 · Destek #3511 ve #3517.
-- #3511: milletvekili ara seçimi adayı olan 30 ilin ayrıntı penceresi "Yükleniyor"da kalıyordu: uygulama 'mv_ara' türünü tanımıyordu.
--        'tur' eski uygulamalar için 'mv' döner; yeni uygulama 'ara_tur' ile "Milletvekili Ara Seçimi" başlığını yazar.
select oyun.yama_tek('public.il_detay(integer)'::regprocedure, 'il_ara_tur_20261224',
  array[$a$jsonb_build_object('tur', s.tur) order by$a$],
  array[$b$jsonb_build_object('tur', case when s.tur = 'mv_ara' then 'mv' else s.tur end, 'ara_tur', case when s.tur = 'mv_ara' then s.tur end /* il_ara_tur_20261224 */) order by$b$],
  array[1]);
-- #3517: İş Hayatı listesi en yüksek maaşlı 80 ilanla sınırlıydı; 257 açık ilanın 177'si hiç görünmüyordu.
select oyun.yama_tek('public.istihdam_panel()'::regprocedure, 'ilan_sinir_20261224',
  array[$a$order by il.maas desc, il.guncelleme desc limit 80) il)$a$],
  array[$b$order by il.maas desc, il.guncelleme desc limit 500 /* ilan_sinir_20261224 */) il)$b$],
  array[1]);
