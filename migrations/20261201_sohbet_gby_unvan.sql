-- 01.12.2026 — Sohbette genel başkan yardımcılığı görünsün
-- Ercan: "Sohbetlerde genel başkan yardımcılarının yanında GBY oldukları yazsın, anlaşılmıyor."
-- Sorun: oyun.unvan_hesap tek unvan döndürüyordu; GBY'lerin çoğu aynı zamanda milletvekili olduğu için sohbette yalnız
-- "İstanbul Milletvekili" görünüyordu. Artık milletvekili, belediye başkanı, oda başkanı ve validen sonra parti görevi eklenir:
-- "İstanbul Milletvekili · MBP Genel Başkan Yardımcısı" (sözcüyse "… ve Sözcüsü" / "MBP Parti Sözcüsü").
-- Cumhurbaşkanı, CB yardımcısı, bakan, başbakan ve genel başkan unvanları tek başına kalır. GBY'nin görev alanı (ör. "Teşkilattan
-- Sorumlu") yalnız tek başına gösterildiğinde yazılır; birleşik unvan kısa tutulur. Uygulama değişikliği gerekmez (alan aynı: unvan).

create or replace function oyun.parti_unvan_kisa(u uuid)
returns text language sql stable set search_path to '' as $$
  select case when x.g is not null and x.s then x.g || ' Genel Başkan Yardımcısı ve Sözcüsü'
              when x.g is not null then x.g || ' Genel Başkan Yardımcısı'
              when x.sk is not null then x.sk || ' Parti Sözcüsü' end
  from (select (select pa.kisa from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id and not pa.kapali
                  join oyun.profiller p on p.id = g.user_id and p.parti_id = g.parti_id where g.user_id = u limit 1) g,
               exists (select 1 from oyun.parti_sozcu ps join oyun.profiller pr on pr.id = ps.user_id and pr.parti_id = ps.parti_id
                        where ps.user_id = u) s,
               (select pa.kisa from oyun.parti_sozcu ps join oyun.partiler pa on pa.id = ps.parti_id and not pa.kapali
                  join oyun.profiller pr on pr.id = ps.user_id and pr.parti_id = ps.parti_id where ps.user_id = u limit 1) sk) x
$$;

create or replace function oyun.unvan_hesap(u uuid)
returns text language sql stable set search_path to '' as $$
  /* gby_unvan */
  select coalesce(
    (select 'Başbakan' from oyun.hukumetler h where h.basbakan=u and h.durum='gorevde' and h.bit is null limit 1),
    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),
    (select 'Cumhurbaşkanı Yardımcısı' from oyun.makamlar m where m.user_id=u and m.tur='cb_yardimcisi' and m.bit is null limit 1),
    (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.makamlar m join oyun.bakanliklar b on b.kod=m.bakanlik
       where m.user_id=u and m.tur='bakan' and m.bit is null limit 1),
    (select pa.kisa||' Genel Başkanı' from oyun.partiler pa where pa.gb=u and not pa.kapali limit 1),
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
$$;

revoke all on function oyun.parti_unvan_kisa(uuid) from public, anon, authenticated;
select oyun.unvan_yenile();
