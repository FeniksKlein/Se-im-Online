-- 09.12.2026 · Sinema ve Dizi: maliyetler SABİT (Ercan: "50 oyuncu ortalamasını kaldır, neyse o").
-- Endeks 4.190.000'de kalır; pazartesi yeniden ölçüm yok. Değiştirmek gerekirse elle: update oyun.sn_ayar set endeks = ...;
select oyun.fn_yama('oyun.sn_hafta_kapat(date)'::regprocedure, '/*SABIT1*/', array[
  $a$select avg(x.toplam) into e from (select toplam from oyun.net_servet_tablo() order by toplam desc limit 50) x;$a$, $b$/*SABIT1*/$b$,
  $a$endeks = greatest(endeks, least(coalesce(round(e, -4), endeks), endeks * 1.5)), endeks_at = t,$a$, $b$$b$]);
