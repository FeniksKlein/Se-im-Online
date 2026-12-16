-- 17.12.2026 · 7 gün oyuna girmeyen belediye başkanı artık görevden düşüyor ve ilde ara seçim açılıyor
-- (oyun.pasif_bel_baskani_tick, canlıda "pasif_belediye_baskani_dusur"). Bu yüzden ihmal_tick'in belediye başkanı için
-- Cumhurbaşkanı ve İçişleri Bakanına gönderdiği "Görevden alınmadı" bildirimi çelişkiliydi; yalnız Cumhurbaşkanı için kalır.
-- Tekrar çalıştırmak güvenlidir.
do $$
declare d text; e text;
begin
  select pg_get_functiondef('oyun.ihmal_tick(timestamptz)'::regprocedure) into d;
  if position('BEL_PASIF_DUSER_20261217' in d) > 0 then return; end if;
  e := regexp_replace(d, 'where m\.tur in \(''cb'',\s*''bel''\) and m\.bit is null', 'where m.tur in (''cb'') /*BEL_PASIF_DUSER_20261217*/ and m.bit is null');
  if e = d then raise exception 'ihmal_tick beklenen biçimde değil'; end if;
  execute e;
end $$;
