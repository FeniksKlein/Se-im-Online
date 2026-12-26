-- 26.12.2026 (Destek #3691): "Mali işler" yetkisi olan genel başkan yardımcısı reklam panosunu parti kasasından ödeyebilir.
-- Günlük harcama sınırı ve harcama kaydı oyun.parti_harcama_yetki_tg içinde (parti_hareket) zaten işler.
do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.pano_odeme_yetki(uuid,text,bigint)'::regprocedure);
  if d not like '%gby_yetkili%' then
    y := replace(d, $k$and (pa.gb = u or pa.gb_vekil = u))$k$, $k$and (pa.gb = u or pa.gb_vekil = u or oyun.gby_yetkili(u, pa.id, 'mali')))$k$);
    if y = d then raise exception 'pano_odeme_yetki yamalanamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('oyun.pano_kaynaklar(uuid)'::regprocedure);
  if position($k$pano_odeme_yetki(u, 'parti', pa.id)$k$ in d) = 0 then
    y := replace(d, $k$coalesce(pa.gb = u or pa.gb_vekil = u, false)$k$, $k$oyun.pano_odeme_yetki(u, 'parti', pa.id)$k$);
    if y = d then raise exception 'pano_kaynaklar yamalanamadı'; end if;
    execute y;
  end if;
end $yama$;
