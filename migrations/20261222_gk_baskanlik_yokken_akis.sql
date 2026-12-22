-- 22.12.2026 (Destek #3324 halkmka; Ercan: "Düzeltiyoruz"): Başkanlık salonda yokken Genel Kurul yürümüyordu (21.10–21.24 arası kimseye söz verilmedi).
-- Sebep: otomatik söz, "Başkanlıktan biri son 10 dakikada OYUNDA görüldü mü" diye bakıyordu; salonda olmasa da çevrimiçi sayılıyor, akış duruyordu.
-- Ayrıca söz sırası doluyken gündem maddesi hiç ilerlemiyordu.
-- Şimdi: salonda Başkanlık yoksa 90 sn, varsa ama işlem yapmıyorsa 3 dk sonra sıradaki konuşmacıya söz verilir.
-- Salonda Başkanlık yokken süresi dolan madde kapanır (andiçme 3 dk / ilk birleşim 15 dk; kanun, elektronik oylama, genel görüşme 8 dk;
-- gündem dışı konuşmacı kalmayınca). Canlıda: gk_baskanlik_yokken_otomatik_akis. gk_gundem_disi_devamsizlik'ten SONRA.
do $d$
declare d text := pg_get_functiondef('oyun.gk_ilerlet(timestamptz)'::regprocedure); y text;
begin
  if position('GK_OTO_MADDE' in d) = 0 then
    y := replace(d, $x$if /*GK_SOZ_BASKAN*/ not oyun.meclis_baskanlik_cevrimici(t) and t >= bos + interval '120 seconds' then$x$,
$x$if /*GK_OTO_MADDE*/ yon is null and g.id is not null and (
                   (g.tur = 'gundem_disi' and q.tur <> 'gundem_disi' and t >= bos + interval '20 seconds')
                or (g.tur = 'yemin' and g.baslik like 'Andiçmeyen%' and t >= g.bas + interval '3 minutes')
                or (g.tur = 'yemin' and g.baslik not like 'Andiçmeyen%' and t >= g.bas + interval '15 minutes')
                or (g.tur in ('kanun', 'kanun_oylama', 'genel_gorusme') and t >= g.bas + interval '8 minutes')) then
                -- Salonda Başkanlık yokken gündem söz sırasına takılmaz: süresi dolan madde kapanır, sıradaki başlar.
                perform oyun.gk_madde_bitir(b.id, g.id, t); isler := isler + 1;
              elsif /*GK_SOZ_BASKAN*/ t >= bos + (case when yon is null then interval '90 seconds' else interval '3 minutes' end) then$x$);
    if y = d then raise exception 'gk_ilerlet çapası yok'; end if;
    execute y;
  end if;
end $d$;
