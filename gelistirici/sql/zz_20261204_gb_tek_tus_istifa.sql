-- 2026-12-04 Ercan kararı: Parti genel başkanı istediği zaman tek tuşla istifa edebilsin.
-- Eski kural (20261010): istifadan önce parti ekranından vekil seçmek zorunluydu; bu engel kalkar.
-- İstifa anında partiler.gb boşalır; mevcut gb_bosalma_vekil tetikleyicisi
--   1) sıradaki genel başkan yardımcısını (yoksa uygun üyeyi) VEKÂLETEN genel başkan yapar,
--   2) olağanüstü kurultay takvimini açar (zaten açıksa yenisini açmaz).
-- Oyuncu verisi değişmez; yalnız public.istifa içindeki 'gb' dalı yerinde yamalanır.
do $yama$
declare
  d text := pg_get_functiondef('public.istifa(text)'::regprocedure);
  eski text := $e$  elsif p_gorev = 'gb' then
    raise exception 'Genel başkanlığı bırakmadan önce parti ekranından vekil genel başkanı seçmelisin.';
$e$;
  yeni text := $y$  elsif p_gorev = 'gb' then
    /* GB_TEK_TUS_ISTIFA */
    select * into pa from oyun.partiler where gb = p.id and not kapali for update;
    if pa.id is null then raise exception 'Genel başkan değilsin.'; end if;
    -- Tetikleyici vekil genel başkanı atar ve olağanüstü kurultayı açar.
    update oyun.partiler set gb = null where id = pa.id;
    perform oyun.olay('parti',
      format('%s, %s Genel Başkanlığından istifa etti. Olağanüstü kurultaya kadar parti vekâleten yönetilecek.', p.kad, pa.ad),
      null, pa.id, t);
    insert into oyun.bildirimler(user_id,zaman,metin)
    select id, t, format('%s Genel Başkanı istifa etti. Olağanüstü kurultay için adaylık süreci başladı.', pa.ad)
    from oyun.profiller where parti_id = pa.id and id <> p.id;
$y$;
begin
  if position('GB_TEK_TUS_ISTIFA' in d) > 0 then return; end if;
  if position(eski in d) = 0 then
    -- Kaynaktan kurulumda (18_ara_secim_istifa) gb dalı zaten doğrudan istifaya izin verir.
    raise notice 'GB_TEK_TUS_ISTIFA: vekil zorunluluğu yok, yama gerekmedi.';
    return;
  end if;
  execute replace(d, eski, yeni);
end $yama$;
revoke all on function public.istifa(text) from public, anon;
grant execute on function public.istifa(text) to authenticated;
