-- 10.12.2026 (Ercan): Destek kutusunda çok alışveriş yapan oyuncunun talebinin "öncelikli" işaretlenip üste çıkması kaldırıldı.
-- Bütün oyuncuların talepleri aynı sırayla (atanan, yeni, zaman) işlenir. Canlıda uygulandı. Tekrar çalıştırılabilir.
do $yama$
declare d text;
begin
  d := pg_get_functiondef('oyun.destek_talep_json(oyun.destek_talep,boolean)'::regprocedure);
  if position('oncelikli' in d) > 0 then
    d := replace(d, $a$,
                 'oncelikli', (select count(*) from oyun.satin_almalar sa where sa.user_id = x.user_id and not coalesce(sa.iade, false)) >= 5)$a$, ')');
    execute d;
  end if;
  d := pg_get_functiondef('public.mod_kutu(text)'::regprocedure);
  if position('oncelikli' in d) > 0 then
    d := replace(d, $a$, coalesce((q.j ->> 'oncelikli')::boolean, false) desc$a$, '');
    execute d;
  end if;
end $yama$;
