-- 26.12.2026 (Destek #3726): silinen hesapların Kürsü takip kayıtları kalıyordu; sayaç "1 takip edilen" gösteriyor, liste boş geliyordu.
-- Ayrıca yasaklı hesabı takipten çıkarmak mümkün değildi ("Kullanıcı bulunamadı").
do $y$
declare d text;
begin
  d := pg_get_functiondef('public.hesabimi_sil()'::regprocedure);
  if position('kursu_takip' in d) = 0 then
    if (length(d) - length(replace(d, '  delete from oyun.cihazlar where user_id = u;', ''))) / length('  delete from oyun.cihazlar where user_id = u;') <> 1 then raise exception 'hesabimi_sil yama yeri yok'; end if;
    execute replace(d, '  delete from oyun.cihazlar where user_id = u;', '  delete from oyun.cihazlar where user_id = u;
  delete from oyun.kursu_takip where takipci = u or takip_edilen = u; /*SILINEN_TAKIP*/');
  end if;
  d := pg_get_functiondef('public.kursu_takip_et(text,boolean)'::regprocedure);
  if position('(not yasakli or not p_takip)' in d) = 0 then
    if (length(d) - length(replace(d, 'lower(btrim(p_kad)) and not yasakli;', ''))) / length('lower(btrim(p_kad)) and not yasakli;') <> 1 then raise exception 'kursu_takip_et yama yeri yok'; end if;
    execute replace(d, 'lower(btrim(p_kad)) and not yasakli;', 'lower(btrim(p_kad)) and (not yasakli or not p_takip);');
  end if;
end $y$;
delete from oyun.kursu_takip t using oyun.profiller p where p.kad like 'Silinmis\_%' and p.yasakli and p.id in (t.takipci, t.takip_edilen);
