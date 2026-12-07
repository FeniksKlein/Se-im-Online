-- 07.12.2026: Yasaklı kelimeli ad (ör. "Apo …") başvuruda durdurulur; Kayıt masasında takılıp kalmaz.
-- Önceden süzgeç yalnız profil açılırken (karar anında) çalışıyordu: başvuru ne kabul ne reddedilebiliyordu.
do $y$
begin
  perform oyun.fn_yama('public.kayit_basvuru_gonder(text,integer,text)'::regprocedure, '/*YASAKLI_AD*/', array[
    'if not exists(select 1 from oyun.iller where id=p_il) then raise exception ''Geçersiz il.''; end if;',
    'if oyun.bolucu(a) or oyun.bolucu(k) then /*YASAKLI_AD*/
    raise exception ''Ad soyadında ya da kullanıcı adında oyunda yasaklı bir kelime var. Kısaltma kullandıysan adının tamamını yaz (ör. Abdullah).'';
  end if;
  if not exists(select 1 from oyun.iller where id=p_il) then raise exception ''Geçersiz il.''; end if;']);
  perform oyun.fn_yama('oyun_yonetim.kayit_ad_red_kabul(oyun.profiller,oyun_yonetim.kayit_basvurulari,text)'::regprocedure, '/*YASAKLI_AD*/', array[
    'if k is null or exists (',
    'if k is null or oyun.bolucu(k) /*YASAKLI_AD*/ or exists (',
    'select b.user_id, k, b.il_id, t, t, false, b.ad_soyad where not exists',
    'select b.user_id, k, b.il_id, t, t, false, case when oyun.bolucu(b.ad_soyad) then null else b.ad_soyad end where not exists']);
end $y$;
