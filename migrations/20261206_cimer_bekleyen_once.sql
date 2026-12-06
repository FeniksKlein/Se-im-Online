-- 2026-12-06: CİMER gelen kutusu — bekleyen başvurular (eskiler dahil) her zaman listede.
-- Sorun: liste en yeni 100 kaydı alıyordu; son 7 günde yanıtlanan çok sayıda başvuru olan
-- makamlarda (ör. Adalet: 118 yanıtlı) en eski bekleyenler listeden düşüyor, yanıtlanamıyordu.
-- Canlıya 2026-12-06 22:28'de uygulandı. Oyuncu verisine dokunmaz.
CREATE OR REPLACE FUNCTION oyun._cimer_gelen_ids(u uuid, t timestamp with time zone)
 RETURNS SETOF bigint
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  with cb as (select user_id from oyun.makamlar where tur='cb' and bit is null order by bas desc limit 1),
  kim as (select u as id union select cb.user_id from cb where exists (select 1 from oyun.makamlar where tur='cb_yardimcisi' and user_id=u and bit is null)),
  bk as (select distinct on (bakanlik) bakanlik, user_id from oyun.makamlar where tur='bakan' and bit is null order by bakanlik, bas desc),
  bl as (select distinct on (il_id) il_id, user_id from oyun.makamlar where tur='bel' and bit is null order by il_id, bas desc),
  vl as (select distinct on (il_id) il_id, hedef from oyun.icisleri_atama where tur='vali' and durum='aktif' and (bitis is null or bitis > oyun.simdi()) order by il_id, id desc),
  hepsi as (
    select b.id, (b.durum = 'sonuclandi') as bitti from oyun.cimer_basvuru b
      left join bk on bk.bakanlik=b.bakanlik left join bl on bl.il_id=b.il_id left join vl on vl.il_id=b.il_id
    where u is not null and (b.durum <> 'sonuclandi' or b.cevap_at > t - interval '7 days')
      and (case b.hedef when 'cb' then (select user_id from cb)
        when 'bakanlik' then coalesce(bk.user_id,(select user_id from cb))
        when 'belediye' then bl.user_id when 'valilik' then vl.hedef
        else (select b.mv_user where exists (select 1 from oyun.makamlar where tur='mv' and user_id=b.mv_user and bit is null)) end) in (select id from kim))
  /*CIMER_ACIK_ONCE: bekleyenler her zaman listede (eskiler dahil), yanıtlananlardan son 60*/
  (select id from hepsi where not bitti order by id asc limit 400)
  union all
  (select id from hepsi where bitti order by id desc limit 60)
$function$;
