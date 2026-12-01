-- 1) Mevcut hata düzeltmesi: davalı parti/kurum olduğunda (d.davali boş) işlev yabancı oyuncu için NULL dönüyordu.
--    "if not ... then raise" denetimleri NULL'da sessizce geçiyor (yabancı biri parti adına istinafa gidip teminatı parti kasasından düşürebiliyor,
--    parti adına avukat teklifi kabul edebiliyordu); baro otomatik görevlendirmesi de bu davalarda hiçbir avukatı uygun bulmuyordu.
create or replace function oyun.dava_muvekkil_mi(d oyun.adliye_davalar, p_taraf text, u uuid) returns boolean
language sql stable set search_path to '' as $$
 select coalesce(case when u is null then false
  when p_taraf='davaci' then (d.davaci=u or exists(select 1 from oyun.partiler pa where pa.id=d.davaci_parti and pa.gb=u))
  when p_taraf='davali' then (coalesce(d.davali=u,false) or exists(select 1 from oyun.partiler pa where pa.id=d.davali_parti and pa.gb=u)
     or (d.davali_kurum_tur is not null and coalesce(oyun.adliye_kurum_yetkili(d.davali_kurum_tur,d.davali_kurum_id,u),false)))
  else false end, false)
$$;

-- 2) Avukat zorunlu kurum davasında "isteğe bağlı avukat" yazan eski bildirim gönderilmez (yerine zorunluluk bildirimi gider)
do $do$
begin
  perform oyun.fn_yama('public.adliye_dava_ac(text,text,text,text,text,bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$   from oyun.partiler pa where pa.id=hedef_parti and pa.gb is not null;$q$,
    $q$   from oyun.partiler pa where pa.id=hedef_parti and pa.gb is not null /* hukuk_buro */
     and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');$q$]);
  perform oyun.fn_yama('public.adliye_kurum_dava_ac(text,text,text,text,text,bigint,numeric)'::regprocedure, '/* hukuk_buro */', array[
    $q$  from oyun.profiller q where oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.id) and q.id<>p.id;$q$,
    $q$  from oyun.profiller q where oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.id) and q.id<>p.id /* hukuk_buro */
    and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');$q$]);
end $do$;
