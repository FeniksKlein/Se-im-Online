-- 01.01.2027 · Destek #4444: şube önizlemesi, şirketin merkezi aynı ildeyse merkezle müşteri paylaşımını hesaba katmıyordu.
-- Açılış öncesi sayım yalnız merkezi (1) görüyordu; şube açılınca sayı 2 oluyor ve tahmin bir anda düşüyordu.
-- Çözüm: o ilde henüz şube yoksa açılacak şube de sayılır. Açık şubelerin kazancı DEĞİŞMEZ.
-- 'merkezle_bolusur': ekranın uyarı göstermesi için. Canlı migration: sube_onizleme_merkez_20270101. Tekrar çalıştırılabilir.
do $$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.sube_bolge_analiz(bigint,smallint,smallint,smallint,timestamptz)'::regprocedure);
  if position('SUBE_ONIZLEME_MERKEZ_20270101' in d) = 0 then
    y := replace(d, $x$ where sb.sirket_id=p_sirket and sb.il_id=p_il and sb.acilis<=zt;
 share_ratio:=$x$, $x$ where sb.sirket_id=p_sirket and sb.il_id=p_il and sb.acilis<=zt;
 /*SUBE_ONIZLEME_MERKEZ_20270101: önizlemede açılacak şube de sayılır*/
 if not exists(select 1 from oyun.sirket_il_subeleri sb
    where sb.sirket_id=p_sirket and sb.il_id=p_il and sb.acilis<=zt) then
   self_count:=self_count+1;
 end if;
 share_ratio:=$x$);
    if y = d then raise exception 'sube_bolge_analiz: sayım satırı bulunamadı'; end if;
    d := y;
    y := replace(d, $x$'tavan',round(coalesce(tavan,0)),'zarar_korumasi',zk,$x$,
      $x$'tavan',round(coalesce(tavan,0)),'zarar_korumasi',zk,
  'merkezle_bolusur',(self_count>1 and not exists(select 1 from oyun.npc_urun_katalog nk2 where nk2.sektor=s.sektor)),$x$);
    if y = d then raise exception 'sube_bolge_analiz: sonuç satırı bulunamadı'; end if;
    execute y;
  end if;
end $$;
