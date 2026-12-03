-- =====================================================================
--  03.12.2026 · ANA MUHALEFET LİDERİ UNVANI (canlı: zz_20261203_ana_muhalefet_lideri, 03.12 ~00.30)
--  (Ercan: "Oyunda ana muhalefet partisi liderine Ana Muhalefet Lideri ibaresi ekle")
--
--  • Ana muhalefet partisinin genel başkanının unvanı (sohbet, profil, Meclis,
--    listeler — oyun.unvan kullanılan her yer):
--      "Ana Muhalefet Lideri · <KISA> Genel Başkanı"
--  • Hangi partinin ana muhalefet olduğu oyun.ana_muhalefet()'ten gelir
--    (güncel tanım: zz_20261203_ana_muhalefet_ittifak.sql — iktidar ve ittifak ortakları dışarıda).
--  • Unvan önbelleği (5 dk) dosyanın sonunda hemen yenilenir.
--  Oyuncu verisini değiştirmez; tekrar çalıştırmak güvenlidir. Mağaza güncellemesi gerekmez.
-- =====================================================================

create or replace function oyun.unvan_hesap(u uuid)
 returns text language sql stable set search_path to '' as $function$
  /* gby_unvan */
  select coalesce(
    (select 'Başbakan' from oyun.hukumetler h where h.basbakan=u and h.durum='gorevde' and h.bit is null limit 1),
    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),
    (select 'Cumhurbaşkanı Yardımcısı' from oyun.makamlar m where m.user_id=u and m.tur='cb_yardimcisi' and m.bit is null limit 1),
    (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.makamlar m join oyun.bakanliklar b on b.kod=m.bakanlik
       where m.user_id=u and m.tur='bakan' and m.bit is null limit 1),
    (select 'Hükümet Sözcüsü' from oyun.makamlar m where m.user_id=u and m.tur='hukumet_sozcu' and m.bit is null limit 1),
    (select case when pa.id = oyun.ana_muhalefet() then 'Ana Muhalefet Lideri · ' else '' end || pa.kisa||' Genel Başkanı'
       from oyun.partiler pa where pa.gb=u and not pa.kapali limit 1),
    (select a.ana || coalesce(' · ' || oyun.parti_unvan_kisa(u), '') from (select coalesce(
      (select i.ad||' Milletvekili' from oyun.makamlar m join oyun.iller i on i.id=m.il_id where m.user_id=u and m.tur='mv' and m.bit is null limit 1),
      (select i.ad||' Belediye Başkanı' from oyun.makamlar m join oyun.iller i on i.id=m.il_id where m.user_id=u and m.tur='bel' and m.bit is null limit 1),
      (select case when od.il_id = 0 then 'Türkiye Odalar Birliği Başkanı' else (select i.ad from oyun.iller i where i.id = od.il_id) || ' Ticaret Odası Başkanı' end
         from oyun.oda od where od.baskan = u order by od.il_id limit 1),
      (select i.ad || ' Valisi' from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
         where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi()) limit 1)) ana) a
      where a.ana is not null),
    oyun.parti_unvan(u),
    (select pa.kisa || ' ' || i.ad || ' İl Başkanı'
       from oyun.il_baskanlik b
       join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali
       join oyun.profiller pr on pr.id = b.user_id and pr.parti_id = b.parti_id
       join oyun.iller i on i.id = b.il_id
      where b.user_id = u and b.aktif and b.bitis is null
      order by b.bas desc limit 1)
  )
$function$;
revoke all on function oyun.unvan_hesap(uuid) from public, anon, authenticated;

-- Önbelleği hemen tazele (5 dk beklemeden görünsün)
do $$ begin perform oyun.unvan_yenile(); exception when others then null; end $$;
