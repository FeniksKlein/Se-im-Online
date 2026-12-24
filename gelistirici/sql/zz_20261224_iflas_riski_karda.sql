-- 24.12.2026 (DenizUlaş): "İflas riski" rozeti kâr eden şirkette de çıkıyordu (yalnız kasa < sermayenin %25'ine bakıyordu).
-- Artık yalnız haftalık tahmin zarardayken çıkar. CANLIDA: iflas_riski_karda_20261224.
select oyun.yama_tek('public.pazar_danisman(bigint)'::regprocedure, 'iflas_riski_karda',
  array[$a$when s.kasa < s.sermaye * 0.25 then 'iflas_riski'$a$],
  array[$b$when s.kasa < s.sermaye * 0.25 and (h->>'net')::numeric < 0 /*iflas_riski_karda*/ then 'iflas_riski'$b$], array[1]);
