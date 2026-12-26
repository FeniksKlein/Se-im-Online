-- 26.12.2026 (Destek #3691 devamı): reklam ve anket ajansına siparişi "Mali işler" yetkisi olan genel başkan yardımcısı
-- (ve genel başkan vekili) parti kasasından ödeyebilir. Yetki tek yerden okunur: oyun.pano_odeme_yetki.
-- Günlük harcama sınırı ve harcama kaydı oyun.parti_harcama_yetki_tg içinde (parti_hareket) zaten işler.
do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('public.ajans_siparis(bigint,text,integer,text,text)'::regprocedure);
  if d not like '%pano_odeme_yetki%' then
    y := replace(d, $k$select * into pa from oyun.partiler where gb = p.id and not kapali limit 1;$k$,
      $k$select * into pa from oyun.partiler x where not x.kapali and (x.gb = p.id or (x.id = p.parti_id and oyun.pano_odeme_yetki(p.id, 'parti', x.id))) order by (x.gb = p.id) desc limit 1;$k$);
    if y = d then raise exception 'ajans_siparis yamalanamadı'; end if;
    d := y;
    -- Parti parası, yardımcı eliyle genel başkanın (ya da yardımcının) ortak olduğu ajansa aktarılamaz.
    y := replace(d, $k$    update oyun.partiler set kasa = kasa - ucret where id = pa.id and kasa >= ucret;$k$,
      $k$    if pa.gb is distinct from p.id and (oyun.sirket_yonetici_mi(s.id, pa.gb) or exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.pay > 0 and o.user_id in (p.id, pa.gb, pa.gb_vekil))) then
      raise exception 'Parti kasasından, genel başkanın ya da senin ortağı olduğunuz ajansa sipariş verilemez. Başka bir ajans seç.';
    end if;
    update oyun.partiler set kasa = kasa - ucret where id = pa.id and kasa >= ucret;$k$);
    if y = d then raise exception 'ajans_siparis çıkar kuralı yamalanamadı'; end if;
    d := y;
    y := replace(d, 'Parti adına siparişi genel başkan verir.', 'Parti kasasından siparişi genel başkan ya da Mali İşler yetkisi olan yardımcısı verir.');
    if y = d then raise exception 'ajans_siparis uyarısı yamalanamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.ajans_liste(integer)'::regprocedure);
  if d not like '%pano_odeme_yetki%' then
    y := replace(d, $k$select * into gbParti from oyun.partiler where gb = p.id and not kapali limit 1;$k$,
      $k$select * into gbParti from oyun.partiler x where not x.kapali and (x.gb = p.id or (x.id = p.parti_id and oyun.pano_odeme_yetki(p.id, 'parti', x.id))) order by (x.gb = p.id) desc limit 1;$k$);
    if y = d then raise exception 'ajans_liste yamalanamadı'; end if;
    execute y;
  end if;
  -- Aynı kural panolarda: yardımcı, parti kasasıyla genel başkanın (ya da vekilinin) işlettiği panoyu kiralayamaz.
  d := pg_get_functiondef('oyun.pano_ilgili_taraf(oyun.pano_isletme,uuid,text,text,bigint)'::regprocedure);
  if d not like '%PARTI_KASA%' then
    y := replace(d, $k$  select p_isl.isletmeci_user = p_user$k$,
      $k$  select p_isl.isletmeci_user = p_user
      or (/*PARTI_KASA*/ p_odeme = 'kasa' and p_sahip_tur = 'parti' and exists (select 1 from oyun.partiler pa where pa.id = p_sahip_id
            and (p_isl.isletmeci_user in (pa.gb, pa.gb_vekil)
                 or (p_isl.isletmeci_tur = 'sirket' and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_isl.isletmeci_id and o.user_id in (pa.gb, pa.gb_vekil) and o.pay > 0)))))$k$);
    if y = d then raise exception 'pano_ilgili_taraf yamalanamadı'; end if;
    execute y;
  end if;
end $yama$;
