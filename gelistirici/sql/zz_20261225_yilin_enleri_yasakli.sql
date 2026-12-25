-- 25.12.2026 · Yılın Enleri: oylama ile tören arasında hesabı kapatılan ya da engellenen kişi ödül almasın.
-- Sorun: adaylar 27 Aralık'ta donuyor, tören 31 Aralık 21.30'da. Bu arada birincinin hesabı kapatılırsa
--        ödül yine ona gidiyor, adı canlı törende ve Siyaset Müzesi'nde okunuyordu.
-- Çözüm: her dal açıklanmadan hemen önce sıralama yeniden yazılır; engelli hesabın adayı sona düşer, ödül sıradakine geçer.
--        Oy sayıları değişmez. Tekrar çalıştırılabilir.
create or replace function oyun.ye_engelli_sona(p_etkinlik bigint, p_dal text)
returns void language sql security definer set search_path to '' as $f$
  update oyun.ye_aday y set sonuc_sira = s.rn
    from (select a.id, row_number() over (order by coalesce(p.yasakli, false), a.sonuc_sira) rn
            from oyun.ye_aday a left join oyun.profiller p on p.id = a.sahip
           where a.etkinlik_id = p_etkinlik and a.dal = p_dal) s
   where y.id = s.id and y.sonuc_sira is distinct from s.rn
$f$;
revoke all on function oyun.ye_engelli_sona(bigint, text) from public, anon, authenticated;

do $y$
declare d text := pg_get_functiondef('oyun.ye_tick()'::regprocedure);
        eski text := 'select * into y from oyun.ye_aday a where a.etkinlik_id = e.id and a.dal = d.kod and a.sonuc_sira = 1;';
begin
  if position('ye_engelli_sona' in d) > 0 then return; end if;
  if position(eski in d) = 0 then raise exception 'ye_tick: yama yeri bulunamadı'; end if;
  execute replace(d, eski, 'perform oyun.ye_engelli_sona(e.id, d.kod);' || chr(10) || '        ' || eski);
end $y$;
