-- 02.12.2026 · Milletvekili ara seçimi: "bu seçimde ilin yok" bilgisi listeler kesinleşmeden de görünsün.
-- Ercan: "50 vekilin boş olduğu illerdeki kişiler sadece oy kullansın, tüm Türkiye değil." Oy kuralı zaten böyleydi
-- (kesinleşmeden sonra ara_mv_il'e göre). Ama kesinleşmeden önce engel boş döndüğü için Sandık "Türkiye geneli · X seçmeni
-- olarak oy kullanırsın" yazıyordu. Artık kesinleşme öncesinde boş sandalye anlık (ara_mv_bos) hesaplanır.
create or replace function oyun.ara_mv_oy_engeli(p oyun.profiller, s oyun.secimler) returns text
language sql stable set search_path = '' as $$
  select case
    when a.secim_id is null then null
    when a.kesin_at is null and coalesce(oyun.ara_mv_bos(p.il_id::smallint), 0) = 0
      then format('Bu ara seçim yalnız boş milletvekilliği olan illerde yapılıyor; %s bu seçimde yok.',
                  coalesce((select ad from oyun.iller where id = p.il_id), 'ilin'))
    when a.kesin_at is not null and not exists (select 1 from oyun.ara_mv_il x where x.secim_id = s.id and x.il_id = p.il_id)
      then format('Bu ara seçim yalnız boş milletvekilliği olan illerde yapılıyor; %s bu seçimde yok.',
                  coalesce((select ad from oyun.iller where id = p.il_id), 'ilin'))
    when p.il_at is not null and p.il_at > a.kutuk_at
      then format('Seçmen kütüğü: %s iline ara seçim ilan edildikten sonra taşındın; bu ara seçimde oy kullanamazsın.',
                  (select ad from oyun.iller where id = p.il_id))
  end
  from (select 1) q left join oyun.ara_mv_secim a on a.secim_id = s.id
$$;
