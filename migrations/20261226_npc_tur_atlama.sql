-- 26.12.2026 · Stoklu mağazalarda atlanan satış turları (Ercan: "tamam")
-- İş 15 dakikada bir çalışır, içeride de "tam 15 dakika geçti mi" diye bakılırdı; tur saniyenin altında erken başlayınca atlanıyordu
-- (günde 96 yerine ~54 tur). Eşik 10 dakika oldu. Tur başına gider 54/96 = 0,5625 ile çarpılır ki günlük gider artmasın.
do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array($a$son_saat<=t-interval '15 minutes'$a$, $a$son_saat<=t-interval '10 minutes'$a$),
    jsonb_build_array($a$round((10+s.sermaye*0.00008)/4,2)$a$, $a$round((10+s.sermaye*0.00008)/4*0.5625,2)$a$)))
  loop
    select pg_get_functiondef('oyun.npc_isletme_tick()'::regprocedure) into strict f;
    if position(y->>1 in f) > 0 then continue;
    elsif position(y->>0 in f) > 0 then execute replace(f, y->>0, y->>1);
    else raise exception 'Yama yeri bulunamadı: %', y->>0; end if;
  end loop;
end $yama$;
