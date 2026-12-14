-- 15.12.2026 · Destek #2211 (HamitYildirim): Valilik "Açık görevler"de "dernek etkinliğini himayene al (Yetkiler sekmesi)"
-- görevi çıkıyor ama ekranda himaye düğmesi yoktu (public.vali_himaye_ver hiçbir ekrandan çağrılmıyordu).
-- Sunucu: vali_masa açık görevlerine 'kaynak' ve 'kaynak_id' eklenir (ek alan; eski uygulama etkilenmez).
-- Ekran: valilik.js görev kartında kod='himaye' için "Himayene al" düğmesi → vali_himaye_ver(kaynak_id).
do $$
declare d text := pg_get_functiondef('public.vali_masa'::regproc); eski text := '''elle'', gt.elle,'; n int;
begin
  if position('VALI_HIMAYE_20261215' in d) > 0 then return; end if;
  n := (length(d) - length(replace(d, eski, ''))) / length(eski);
  if n <> 1 then raise exception 'vali_masa: beklenmeyen eşleşme sayısı %', n; end if;
  d := replace(d, eski, '''kaynak'', g.kaynak, ''kaynak_id'', g.kaynak_id, /*VALI_HIMAYE_20261215*/ ''elle'', gt.elle,');
  execute d;
end $$;
