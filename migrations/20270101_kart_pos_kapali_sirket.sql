-- 01.01.2027 (Ercan: "Tamam"): kapanan şirketin kartla ödeme isteği ödenemez, reddedilebilir.
select oyun.yama_tek('public.kart_pos_yanit(bigint,bigint)'::regprocedure, 'pos_kapali_sirket_20270101',
  array[' select * into pos from oyun.sirket_pos where id=t.pos_id and sirket_id=t.sirket_id and durum=''aktif'';'],
  array[' if not exists(select 1 from oyun.sirketler s where s.id=t.sirket_id and s.aktif) then raise exception ''Bu şirket kapandı, ödeme yapılamaz. İsteği reddedebilirsin.''; end if; /*pos_kapali_sirket_20270101*/
 select * into pos from oyun.sirket_pos where id=t.pos_id and sirket_id=t.sirket_id and durum=''aktif'';'], array[1]);
