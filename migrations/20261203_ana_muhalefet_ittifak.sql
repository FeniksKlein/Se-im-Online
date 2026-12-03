-- 03.12.2026 — Ana muhalefet: iktidar partisinin İTTİFAK ORTAKLARI da iktidar sayılır.
-- Ayrıca Cumhurbaşkanı partisinden ayrılmış (partisiz) olsa bile onu aday gösteren parti iktidardır.
-- Bildirim (Ercan): "Ana muhalefet lideri Kamar görünüyor ama Kamar iktidar ittifak ortağı; ana muhalefet lideri Adil Karahanlı."
create or replace function oyun.ana_muhalefet() returns bigint
language sql stable set search_path = '' as $$
  with cb as (
    select coalesce(pc.parti_id,
             (select a.parti_id from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id
                join oyun.adaylar a on a.secim_id = k.secim_id and a.user_id = k.user_id
               where k.user_id = mc.user_id and s.tur in ('cb','cb2') and a.parti_id is not null
               order by s.oy_bas desc limit 1)) as parti_id
    from oyun.makamlar mc join oyun.profiller pc on pc.id = mc.user_id
    where mc.tur = 'cb' and mc.bit is null
  ), iktidar0 as (
    select hp.parti_id from oyun.hukumetler h join oyun.hukumet_partileri hp on hp.hukumet_id = h.id
     where oyun.hukumet_sistemi() = 1 and h.durum = 'gorevde' and h.bit is null and hp.rol = 'ortak' and hp.aktif
    union
    select h.kuran_parti from oyun.hukumetler h
     where oyun.hukumet_sistemi() = 1 and h.durum = 'gorevde' and h.bit is null
    union
    select cb.parti_id from cb
     where cb.parti_id is not null
       and not (oyun.hukumet_sistemi() = 1 and exists(select 1 from oyun.hukumetler h where h.durum = 'gorevde' and h.bit is null))
  ), iktidar as (   /* ittifak ortakları da iktidar bloğundadır */
    select parti_id from iktidar0 where parti_id is not null
    union
    select u2.parti_id from oyun.ittifak_uyeler u1 join oyun.ittifak_uyeler u2 on u2.ittifak_id = u1.ittifak_id
     where u1.parti_id in (select parti_id from iktidar0 where parti_id is not null)
  )
  select p.parti_id from oyun.makamlar m join oyun.profiller p on p.id = m.user_id
  where m.tur = 'mv' and m.bit is null and p.parti_id is not null
    and p.parti_id not in (select parti_id from iktidar)
    and exists(select 1 from oyun.partiler pa where pa.id = p.parti_id and not pa.kapali)
  group by p.parti_id order by count(distinct m.user_id) desc, min(p.parti_id) limit 1
$$;
do $$ begin perform oyun.unvan_yenile(); exception when others then null; end $$;
