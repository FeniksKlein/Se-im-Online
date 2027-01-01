-- 01.01.2027 (Ercan: "Düzelt"): "durum" hem değişken hem sütun adıydı (42702), istek ne onaylanıyor ne reddediliyordu. Ödeme kuralı değişmedi.
select oyun.yama_tek('public.kart_pos_yanit(bigint,bigint)'::regprocedure, 'pos_durum_20270101',
  array['net numeric(18,2); durum text;'], array['net numeric(18,2); /*pos_durum_20270101*/'], array[1]);
