-- 26.12.2026 · Yardım yazılarında Ek İşler'in yeri (Ercan: "Düzelt")
-- Ek İşler 10.12.2026'da Gündem'den Hesabım sekmesine taşındı; sunucudaki rehber yazıları eski yeri söylüyordu.
-- Yalnız yazı değişir. Yerinde yama; yeniden çalıştırılabilir (yeni yazı varsa dokunmaz, ikisi de yoksa durur).
do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array('rehber_durum', $a$Nerede: Gündem''de kumbaranın altındaki Ek İşler.$a$, $a$Nerede: alt menüde en sondaki Hesabım › Ek İşler.$a$),
    jsonb_build_array('ogretici_katalog', $a$'Gündem''deki Ek İşler. Günde 5$a$, $a$'Alt menüde en sondaki Hesabım › Ek İşler. Günde 5$a$),
    jsonb_build_array('yo_soru_cevap', $a$2) Hemen altındaki Ek İşler''den bir iş başlat.$a$, $a$2) Alt menüde en sondaki Hesabım › Ek İşler''den bir iş başlat.$a$),
    jsonb_build_array('yo_soru_cevap', $a$maaşını topla, altındaki Ek İşler''den günde 5 iş yap.$a$, $a$maaşını topla, Hesabım › Ek İşler''den günde 5 iş yap.$a$),
    jsonb_build_array('yo_soru_cevap', $a$2) Ek iş: kumbaranın altındaki Ek İşler, günde 5 hak.$a$, $a$2) Ek iş: Hesabım › Ek İşler, günde 5 hak.$a$)))
  loop
    select pg_get_functiondef(p.oid) into strict f from pg_proc p
      where p.pronamespace = 'oyun'::regnamespace and p.proname = y->>0;
    if position(y->>1 in f) > 0 then
      execute replace(f, y->>1, y->>2);
    elsif position(y->>2 in f) = 0 then
      raise exception 'Yama yeri bulunamadı: % / %', y->>0, y->>1;
    end if;
  end loop;
end $yama$;
