-- 03.12.2026 · TBMM UNVANLARI (sürüm 2026.12.03-11)
-- İstek (Ercan): "TBMM Başkanı, başkanvekili falan bunların unvanları oyunda yazsın."
-- oyun.unvan_hesap (sohbet, profil, Meclis, Kürsü… her yerde görünen unvan):
--   • tbmm      → "TBMM Başkanı" (protokolde Cumhurbaşkanından sonra; tarafsızlık gereği parti eki yok)
--   • bskv      → "TBMM Başkanvekili" (+ parti görevi varsa " · CYP Genel Başkan Yardımcısı")
--   • grup_bskv → "<PARTİ> Grup Başkanvekili" (+ parti görevi eki)
-- Bu görevlerden biri olmayan milletvekilinin unvanı değişmez ("İl Milletvekili"). Sonra unvan_yenile().
-- Ana Muhalefet Lideri (zz_20261203_ana_muhalefet_lideri.sql) ve diğer satırlar korunur. Tekrar çalıştırmak güvenlidir.

select oyun._yama('oyun.unvan_hesap(uuid)',
  $a$    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),$a$,
  $b$    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),
    (select 'TBMM Başkanı' from oyun.makamlar m where m.user_id=u and m.tur='tbmm' and m.bit is null limit 1), /*TBMM_UNVAN*/$b$,
  $c$TBMM_UNVAN$c$, true);

select oyun._yama('oyun.unvan_hesap(uuid)',
  $a$    (select a.ana || coalesce(' · ' || oyun.parti_unvan_kisa(u), '') from (select coalesce($a$,
  $b$    (select a.ana || coalesce(' · ' || oyun.parti_unvan_kisa(u), '') from (select coalesce(
      (select 'TBMM Başkanvekili' from oyun.makamlar m where m.user_id=u and m.tur='bskv' and m.bit is null limit 1), /*TBMM_BSKV_UNVAN*/
      (select coalesce(pa.kisa || ' ', '') || 'Grup Başkanvekili' from oyun.makamlar m left join oyun.partiler pa on pa.id = m.parti_id
         where m.user_id=u and m.tur='grup_bskv' and m.bit is null limit 1),$b$,
  $c$TBMM_BSKV_UNVAN$c$, true);

select oyun.unvan_yenile();
