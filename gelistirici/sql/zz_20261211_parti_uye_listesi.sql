-- 11.12.2026 · Destek #1935 (MKerem): parti üye listesi yalnız en eski 300 üyeyi gösteriyordu.
-- CYP (640) ve MBP (444) gibi büyük partilerde yeni katılan üyeler Genel Başkan Yardımcısı seçme
-- listesinde (ve parti_detay'ı kullanan diğer seçicilerde) hiç görünmüyordu.
-- Düzeltme: liste önce genel başkan ve yardımcıları, sonra son görülme sırasıyla aktif üyeleri alır;
-- tavan 300 → 500. Sunucu tarafı; mağazadaki uygulama değişmeden düzelir.
do $$
declare d text := pg_get_functiondef('public.parti_detay(bigint)'::regprocedure);
begin
  if strpos(d, '/*UYE_LISTE_AKTIF*/') > 0 then return; end if;
  if strpos(d, 'select * from oyun.profiller where parti_id=pa.id order by parti_at limit 300') = 0 then
    raise exception 'parti_detay: beklenen üye listesi satırı bulunamadı';
  end if;
  d := replace(d, 'select * from oyun.profiller where parti_id=pa.id order by parti_at limit 300',
    'select * from oyun.profiller x where x.parti_id=pa.id /*UYE_LISTE_AKTIF*/
         order by (x.id=pa.gb) desc, exists(select 1 from oyun.parti_gby g where g.parti_id=pa.id and g.user_id=x.id) desc,
                  (x.son_gorulme is not null and x.son_gorulme >= (select oyun.pasif_esik())) desc,
                  x.son_gorulme desc nulls last, x.parti_at
         limit 500');
  execute d;
end $$;
