-- 24.12.2026 · Ercan ("Yayına al"): milletvekili ara seçiminde ittifaklar genel seçimdeki gibi işlesin.
-- Baraj hesabı (_sonuc_mv_ara) ittifakı zaten tanıyordu; eksik olan iki şey tamamlanır:
-- 1) Sayım başlarken ittifak tablosu ara seçim için de saklanır: canlı yayında "İttifaklar" kartı çıkar ve
--    ittifakıyla barajı geçen parti "baraj altı" görünmez.
-- 2) Ara seçimde de oy verme başlayınca sonuç açıklanana kadar ittifak kurulamaz, katılınamaz, ayrılınamaz.
create or replace function oyun.secim_ittifak_anlik_yaz(p_secim bigint) returns void
language sql security definer set search_path to '' as $function$
 insert into oyun.secim_ittifak_anlik(secim_id,ittifak_id,ittifak_ad,parti_id,parti_kisa)
 select p_secim,i.id,i.ad,u.parti_id,p.kisa
 from oyun.ittifaklar i join oyun.ittifak_uyeler u on u.ittifak_id=i.id
 join oyun.partiler p on p.id=u.parti_id
 where exists(select 1 from oyun.secimler s where s.id=p_secim and s.tur in ('mv','mv_ara'))
 on conflict do nothing;
$function$;

create or replace function oyun.ittifak_kilit(t timestamp with time zone) returns text
language sql stable set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $function$
  select case when g.tur = 'mv_ara' then 'Milletvekili ara seçiminde' else 'Genel seçimde' end
         || ' oy verme başladı; sonuçlar açıklanana kadar ittifaklarda değişiklik yapılamaz.'
  from oyun.secimler g
  where g.tur in ('mv','mv_ara')
    and g.durum = 'bekliyor'
    and g.oy_bas is not null
    and t >= g.oy_bas
  order by (g.tur = 'mv') desc, g.oy_bas
  limit 1
$function$;
