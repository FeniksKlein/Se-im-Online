-- 10.12.2026: Şube önizlemesi açılış anındaki gerçek katkıyı gösterir (kuruluş verimi %60); tam verim ayrı alanlarda.
-- Canlı migration: sube_onizleme_acilis_verimi. Tekrar çalıştırılabilir.
do $$
declare d text; y text;
begin
  d := pg_get_functiondef('public.sirket_sube_teklif(bigint,integer)'::regprocedure);
  if position('tam_verim_net' in d) = 0 then
    y := replace(d, $x$   d:=oyun.sube_bolge_analiz(p_sirket,p_il::smallint);$x$,
      $x$   d:=oyun.sube_bolge_analiz(p_sirket,p_il::smallint);
   if (d->>'ilk_hafta_net') is not null then
     d:=d||jsonb_build_object(
       'tam_verim_ciro',(d->>'haftalik_ciro')::numeric,
       'tam_verim_net',(d->>'haftalik_net')::numeric,
       'acilis_verim',round(coalesce((oyun.sd_ayar()).olgun_bas,1)*100),
       'haftalik_ciro',round((d->>'haftalik_ciro')::numeric*coalesce((oyun.sd_ayar()).olgun_bas,1)),
       'haftalik_net',(d->>'ilk_hafta_net')::numeric);
   end if;$x$);
    if y = d then raise exception 'sirket_sube_teklif: satır bulunamadı'; end if;
    execute y;
  end if;
end $$;
