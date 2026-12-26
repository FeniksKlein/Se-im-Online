-- 26.12.2026 (Destek #3710): siyasi geçmişte 22 Aralık'tan ÖNCE biten genel başkan yardımcılıkları görünmüyordu
-- (parti_gorev_gecmis 22 Aralık'ta kuruldu, yalnız o gün görevde olanlar yazılmıştı). Eksikler atama ve bitiş bildirimlerinden tamamlanır.
-- Bitişi belli olmayan kayıt yazılmaz. Var olan kayıtlarla çakışan dönem eklenmez; tekrar çalışırsa yeni satır eklemez.
with bb as materialized (
  select user_id, zaman, metin from oyun.bildirimler where metin like '%genel başkan yardımcı%'
   and (metin like '% Genel Başkanı seni genel başkan yardımcısı olarak atadı.' or metin like '% genel başkan yardımcılığı görevin sona erdi.' or metin like '%genel başkan yardımcılığından istifa etti.')),
kd as materialized (select id u, kad from oyun.profiller union select user_id, eski from oyun.kad_gecmis),
ist as materialized (select distinct k.u, bb.zaman from bb join kd k on split_part(bb.metin, ' ', 1) = k.kad where bb.metin like '%istifa etti.'),
pad as materialized (select id parti, kisa from oyun.partiler union select parti_id, eski_kisa from oyun.parti_ad_gecmis where eski_kisa is not null),
at as materialized (
  select b.user_id u, b.zaman bas, split_part(b.metin, ' Genel Başkanı seni', 1) k,
         (select p.parti from pad p join oyun.partiler pp on pp.id = p.parti where p.kisa = split_part(b.metin, ' Genel Başkanı seni', 1)
           order by (pp.kurulus <= b.zaman) desc nulls last, pp.id limit 1) parti
    from bb b where b.metin like '%olarak atadı.'),
e as materialized (
  select a.*, least(
    (select min(b.zaman) from bb b where b.user_id = a.u and b.zaman > a.bas and b.metin = a.k || ' genel başkan yardımcılığı görevin sona erdi.'),
    (select min(i.zaman) from ist i where i.u = a.u and i.zaman > a.bas),
    (select min(g.zaman) from oyun.parti_gecis g where g.user_id = a.u and g.eski_parti = a.parti and g.zaman > a.bas),
    (select min(g.bas) from oyun.parti_gorev_gecmis g where g.user_id = a.u and g.parti_id = a.parti and g.tur = 'gb' and g.bas > a.bas)) bit from at a),
s as (select e.u, e.parti, min(e.bas) bas, e.bit from e where e.parti is not null and e.bit is not null group by e.u, e.parti, e.bit),
s1 as (select s.*, case when lag(bit) over w >= bas - interval '10 minutes' then 0 else 1 end yeni from s window w as (partition by u, parti order by bas)),
s2 as (select s1.*, sum(yeni) over (partition by u, parti order by bas) grup from s1),
son as (select u, parti, min(bas) bas, max(bit) bit from s2 group by u, parti, grup)
insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas, bit)
select son.u, son.parti, 'gby', son.bas, son.bit from son
 where son.bit - son.bas >= interval '10 minutes'
   and not exists (select 1 from oyun.parti_gecis_arsiv x where x.user_id = son.u and (x.veri->>'eski_parti')::bigint = son.parti)
   and not exists (select 1 from oyun.parti_gorev_gecmis g where g.user_id = son.u and g.parti_id = son.parti and g.tur = 'gby'
                    and tstzrange(g.bas, g.bit, '[]') && tstzrange(son.bas, son.bit, '[]'));
