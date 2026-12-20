-- =====================================================================
--  20.12.2026 · İcra bildirimi dosyanın yerini söylesin (Destek #2895: "dosya 118 bulunmuyor")
--  oyb_icra_baslat ve banka_oto_icra_tick bildirim metni:
--  "Hakkında kredi icra dosyası #N açıldı. Savunma için 24 saatin var:
--   Adliye ekranındaki "🏦 Kredi icra mahkemesi" kartını aç."
--  Yalnız metin; oyuncu verisine dokunmaz. Tekrar çalıştırmak güvenlidir (metin zaten yeniyse atlanır).
-- =====================================================================
do $$
declare r record; d text; y text;
begin
  for r in select p.oid from pg_proc p join pg_namespace n on n.oid=p.pronamespace
            where (n.nspname='public' and p.proname='oyb_icra_baslat') or (n.nspname='oyun' and p.proname='banka_oto_icra_tick') loop
    d := pg_get_functiondef(r.oid);
    y := replace(d, $q$' acildi. Savunma icin 24 saatin var.'$q$,
                    $q$' açıldı. Savunma için 24 saatin var: Adliye ekranındaki "🏦 Kredi icra mahkemesi" kartını aç.'$q$);
    y := replace(y, $q$'Adliyede kredi icra dosyasi #'$q$, $q$'Hakkında kredi icra dosyası #'$q$);
    if y <> d then execute y; end if;
  end loop;
end $$;
