-- 17.12.2026 · "YETKİ DAĞITIMI" KARTI: "Bu özellik sunucuda henüz açılmadı" hatası
-- Kök neden: Parti menüsündeki "Yetki dağıtımı" kartı (alt_menu.js → gbyYetkiEkrani) ekranı parti numarası vermeden açıyordu;
--   istemci p_parti göndermeyince PostgREST işlevi bulamıyor (PGRST202) ve oyuncu bu yanıltıcı uyarıyı görüyordu.
-- Çözüm (mağaza güncellemesi gerektirmez): parti_yetki_durum ve parti_detay parti numarası gelmezse çağıranın KENDİ partisini esas alır.
--   Yetki denetimi değişmez (her iki işlev de zaten oturuma göre süzer). İstemci de düzeltildi (teskilat_kongre.js).
-- Tekrar çalıştırmak güvenlidir. 03_api.sql ve zz_20261116_gby_yetki_sistemi.sql imzaları da "default null" yapıldı
--   (yoksa yeniden kurulumda "cannot remove parameter defaults" hatası olur).
do $$
declare d text; e text; r record;
begin
  for r in select * from (values
      ('public.parti_yetki_durum(bigint)', 'coalesce(p_parti,(select x.parti_id from oyun.profiller x where x.id=u))'),
      ('public.parti_detay(bigint)',       'coalesce(p_parti,p.parti_id)')) v(imza, ifade)
  loop
    select pg_get_functiondef(r.imza::regprocedure) into d;
    e := d;
    if position('coalesce(p_parti' in e) = 0 then
      e := regexp_replace(e, 'from oyun\.partiler where id\s*=\s*p_parti;', 'from oyun.partiler where id=' || r.ifade || ';');
    end if;
    if e !~* '\(p_parti bigint DEFAULT' then
      e := regexp_replace(e, '\(p_parti bigint\)', '(p_parti bigint DEFAULT NULL::bigint)');
    end if;
    if position('coalesce(p_parti' in e) = 0 or e !~* '\(p_parti bigint DEFAULT' then
      raise exception '% beklenen biçimde değil', r.imza;
    end if;
    if e <> d then execute e; end if;
  end loop;
end $$;
notify pgrst, 'reload schema';
