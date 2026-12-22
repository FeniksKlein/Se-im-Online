-- 22.12.2026 · SİYASET YARIŞMASI HEP CUMA (Ercan: "Seçim olsa da hep cuma kalsın")
-- sy_sonraki: seçim gününden kaçma kaydırması kalktı. sy_tick: başlangıç kaçarsa ertesi güne değil bir hafta sonraya (yine cuma).
do $x$
declare f text; a int; b int;
begin
  f := pg_get_functiondef('oyun.sy_sonraki(timestamptz)'::regprocedure);
  a := position('  while i < 3 and exists' in f); b := position('  return (d + a.saat)' in f);
  if a > 0 and b > a then
    execute replace(substr(f,1,a-1), ' i int := 0;', '') || '  -- 22.12.2026 (Ercan): seçim olsa da yarışma hep aynı gün (cuma); kaydırma yok.' || E'\n' || substr(f,b);
  end if;
  f := pg_get_functiondef('oyun.sy_tick()'::regprocedure);
  if position('s := y.bas + interval ''1 day''' in f) > 0 then
    execute replace(replace(f, 's := y.bas + interval ''1 day''', 's := y.bas + interval ''7 days'''), 'kaçtıysa ertesi güne; soru yoksa bir hafta sonraya', 'kaçtıysa ya da soru yoksa bir hafta sonraya (yarışma hep cuma)');
  end if;
end $x$;
