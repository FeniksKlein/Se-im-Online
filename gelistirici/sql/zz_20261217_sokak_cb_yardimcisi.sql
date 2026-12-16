-- 2026-12-17 (Destek #2497, hmzknjk): Cumhurbaşkanı Yardımcısı eylem alanına çıkıp eylemcilerin taleplerini dinleyemiyordu.
-- Hükümetin üyesi olduğu için eyleme katılımcı olamaz (doğru kural, değişmez); ama:
--  1) Bakanlar gibi her ildeki eylem alanına "Cumhurbaşkanı Yardımcısı" sıfatıyla görevli olarak çıkabilir.
--  2) Cumhurbaşkanı, İçişleri Bakanı ve il valisi gibi müzakere (görüşme masası) başlatabilir.
-- Yalnız fonksiyonlar değişir; oyuncu verisi değişmez. Tekrar çalıştırmak güvenlidir.

create or replace function oyun.sokak_saha_unvan(u uuid, il integer)
returns text language plpgsql stable set search_path to '' as $$
begin
 return coalesce(
  (select case when m.tur='cb' then 'Cumhurbaşkanı' when m.tur='cb_yardimcisi' then 'Cumhurbaşkanı Yardımcısı'
            when m.bakanlik='icisleri' then 'İçişleri Bakanı'
            else coalesce(replace((select b.ad from oyun.bakanliklar b where b.kod=m.bakanlik),'Bakanlığı','Bakanı'),'Bakan') end
     from oyun.makamlar m where m.user_id=u and m.bit is null and m.tur in ('cb','bakan','cb_yardimcisi')
    order by (m.tur='cb') desc, (m.tur='bakan' and m.bakanlik='icisleri') desc, (m.tur='bakan') desc limit 1),
  (select (select ad from oyun.iller where id=a.il_id)||' Valisi' from oyun.icisleri_atama a
    where a.hedef=u and a.tur='vali' and a.il_id=il and a.durum='aktif' and (a.bitis is null or a.bitis>oyun.simdi()) limit 1));
end $$;

create or replace function oyun.sokak_gorusme_baslatabilir(u uuid, il integer)
returns boolean language plpgsql stable set search_path to '' as $$
begin
 return oyun.sokak_yonetebilir(u)
     or exists(select 1 from oyun.makamlar m where m.user_id=u and m.bit is null and m.tur='cb_yardimcisi')
     or exists(select 1 from oyun.icisleri_atama a where a.hedef=u and a.tur='vali' and a.il_id=il
        and a.durum='aktif' and (a.bitis is null or a.bitis>oyun.simdi()));
end $$;

revoke all on function oyun.sokak_saha_unvan(uuid,integer), oyun.sokak_gorusme_baslatabilir(uuid,integer) from public, anon, authenticated;

-- Sahaya çıkamayana gösterilen hata metni güncellenir
do $do$
declare d text; y text;
begin
  d := pg_get_functiondef('public.sokak_goreve_cik(bigint)'::regprocedure);
  if position('Cumhurbaşkanı Yardımcısı ve Cumhurbaşkanı' in d) = 0 then
    y := replace(d, 'Valisi, bakanlar ve Cumhurbaşkanı görevli olarak çıkabilir.', 'Valisi, bakanlar, Cumhurbaşkanı Yardımcısı ve Cumhurbaşkanı görevli olarak çıkabilir.');
    if y <> d then execute y; end if;
  end if;
end $do$;
