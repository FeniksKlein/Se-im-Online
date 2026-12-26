-- 26.12.2026 (Destek #3685): iki ortağın payı eşitken şirketin kontrolü hesap numarasına göre rastgele belirleniyordu.
-- Artık en büyük pay eşitse şirketin yöneticisi (CEO) esas alınır; yönetici eşit ortaklardan biri değilse eski sıra sürer.
-- Şirket hakkı uyarısı da hakkı dolu olan ortağın adını yazar (alıcı kendi hakkı sanıyordu). Pay, para ve kasa değişmez.
create or replace function oyun.sirket_sahibi(p_sirket bigint) returns uuid language sql stable set search_path = '' as $$
  select o.user_id from oyun.sirket_ortaklari o where o.sirket_id = p_sirket
   order by o.pay desc, (o.user_id = (select s.yonetici from oyun.sirketler s where s.id = p_sirket)) desc nulls last, o.user_id limit 1
$$;
do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.tg_sirket_hak_sonra()'::regprocedure);
  if d not like '%ESIT_PAY_20261226%' then
    y := replace(d, $k$else 'bir ortağın' end,$k$, $k$else coalesce(oyun.kad(u), 'bir') || ' adlı ortağın' end, /*ESIT_PAY_20261226*/$k$);
    if y = d then raise exception 'tg_sirket_hak_sonra (ad) yamalanamadı'; end if;
    d := y;
    y := replace(d, $k$      case when b < 5 then format($k$, $k$      case when u is distinct from auth.uid() then 'Sorun senin hakkında değil: bu ortağın şirket hakkı dolu. Payları eşit bırakmayan bir oran seçin, eşit payda alıcıyı önce genel kurulda yönetici yapın ya da bu ortak bir şirketini devretsin.'
           when b < 5 then format($k$);
    if y = d then raise exception 'tg_sirket_hak_sonra (metin) yamalanamadı'; end if;
    execute y;
  end if;
end $yama$;
