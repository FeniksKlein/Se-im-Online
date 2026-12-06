-- 06.12.2026 · Yüksek Mahkeme Meclis seçimi: genel başkanın kolay aday ekranı için uygun aday ayrıntısı
-- (ad soyad, il, başka partinin gösterip göstermediği). Canlıda 06.12 ~12.10 uygulandı; tekrar çalıştırmak güvenli.
do $mig$ declare d text; begin
 select pg_get_functiondef('public.mahkeme_meclis_secim_durum'::regproc) into d;
 if strpos(d,'uygun_detay')=0 then
  d := replace(d, E'                  where r.aktif and not pr.yasakli and oyun.yargic_uygunluk(pr.id) is null), ''[]''::jsonb) else ''[]''::jsonb end);',
   E'                  where r.aktif and not pr.yasakli and oyun.yargic_uygunluk(pr.id) is null), ''[]''::jsonb) else ''[]''::jsonb end)\n    || jsonb_build_object(''uygun_detay'', case when exists (select 1 from oyun.partiler pa where pa.gb = p.id and not pa.kapali) then\n        coalesce((select jsonb_agg(jsonb_build_object(''kad'', pr.kad, ''ad'', pr.ad_soyad, ''il'', (select i.ad from oyun.iller i where i.id = pr.il_id),\n                   ''diger_parti'', (select pa2.kisa from oyun.mahkeme_meclis_aday a2 join oyun.partiler pa2 on pa2.id = a2.parti_id where a2.secim_id = s.id and a2.aday = pr.id))\n                   order by coalesce(pr.ad_soyad, pr.kad))\n                  from oyun.mahkeme_aday_riza r join oyun.profiller pr on pr.id = r.aday\n                  where r.aktif and not pr.yasakli and oyun.yargic_uygunluk(pr.id) is null), ''[]''::jsonb) else ''[]''::jsonb end);');
  if strpos(d,'uygun_detay')=0 then raise exception 'mahkeme_meclis_secim_durum çapası yok'; end if;
  execute d;
 end if;
end $mig$;
