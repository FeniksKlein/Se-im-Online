-- 10.12.2026 (Ercan): Cumhurbaşkanlığı makam plakası. Yalnız görevdeki Cumhurbaşkanı (oyun.cb_kim()) kullanır;
-- yenisi seçilince plaka kendiliğinden ona geçer. Gerçekteki gibi numarasız: koyu kırmızı zeminde altın Cumhurbaşkanlığı forsu
-- (Karayolları Trafik Yönetmeliği: "Cumhurbaşkanına tahsis edilen araçların plakalarında sadece Cumhurbaşkanı forsu bulunur").
-- Sunucu yalnız `cbp` rozetini verir; çizim istemcide (magaza_paket2.js cbPlakaHtml). Satın alınmaz, devredilmez. Canlıda uygulandı.
do $yama$
declare d text;
begin
  d := pg_get_functiondef('public.magaza_rozetler()'::regprocedure);
  if position('''cbp''' in d) = 0 then
    if position($a$          union all
          select d.user_id, 'dw:'$a$ in d) = 0 then raise exception 'magaza_rozetler: beklenen satır yok'; end if;
    d := replace(d, $a$          union all
          select d.user_id, 'dw:'$a$, $a$          union all
          select c.u, 'cbp' from (select oyun.cb_kim() u) c where c.u is not null -- /*CBP*/ görevdeki Cumhurbaşkanının makam plakası
          union all
          select d.user_id, 'dw:'$a$);
    execute d;
  end if;
end $yama$;
