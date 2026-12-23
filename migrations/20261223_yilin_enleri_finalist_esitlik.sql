-- 23.12.2026 · YILIN ENLERİ: FİNALİST SIRASINDA EŞİTLİK (Ercan: "Uygula").
--  • Son finalist sırasında (3.) eşit sayıda gösterilenlerin hepsi finale kalır; dal başına en çok 6 aday.
--  • Eşitler 6'yı aşarsa kalan yerler ilk kez daha erken gösterilene verilir. Kürsü dalı (en çok beğenilen 5) değişmez.
do $yama$
declare f text; y text;
begin
  f := pg_get_functiondef('oyun.ye_finalist(bigint)'::regprocedure);
  if position('son_n' in f) > 0 then return; end if;
  y := replace(f, 'sayac int; yil_bas timestamptz;', 'sayac int; yil_bas timestamptz; son_n bigint;');
  if y = f then raise exception 'ye_finalist: yama yeri 1 bulunamadı'; end if; f := y;
  y := replace(f, '        exit when sayac >= d.finalist;', '        exit when sayac >= 6 or (sayac >= d.finalist and r.n < son_n); -- eşit kalanlar da girer');
  if y = f then raise exception 'ye_finalist: yama yeri 2 bulunamadı'; end if; f := y;
  y := replace(f, E'        continue when h.ad is null;\n        sayac := sayac + 1;', E'        continue when h.ad is null;\n        sayac := sayac + 1; son_n := r.n;');
  if y = f then raise exception 'ye_finalist: yama yeri 3 bulunamadı'; end if;
  execute y;
end $yama$;
