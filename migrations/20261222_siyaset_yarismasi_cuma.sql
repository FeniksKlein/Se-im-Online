-- 2026.12.22-11 · SİYASET YARIŞMASI HER CUMA 20.30 (Ercan: "cuma günü saat 20:30'a al, bundan sonra kalıcı olsun, pazar değil cuma")
-- Takvim oyun.sy_ayar.gun (1=pazartesi … 7=pazar) ve .saat'ten okunur. Geçiş yalnız gun = 7 iken bir kez uygulanır; sonraki elle değişiklikleri ezmez.
do $cuma$
declare f text; e text := 'Saat %s''''de başlıyor. 15 soruyu'; y oyun.sy_yarisma; b timestamptz; t timestamptz := oyun.simdi();
begin
  -- Bildirim metni saatten bağımsız olsun (20:30'de gibi yanlış ek çıkmasın).
  f := pg_get_functiondef('oyun.sy_tick()'::regprocedure);
  if position(e in f) > 0 then
    execute replace(f, e, 'Başlama saati %s. 15 soruyu');
  elsif position('Başlama saati %s. 15 soruyu' in f) = 0 then
    raise exception 'sy_tick bildirim metni bulunamadı';
  end if;
  -- Bir kez: pazar düzeninden cuma 20.30'a geçiş; planlı yarışma da taşınır, kayıtlar durur.
  if exists (select 1 from oyun.sy_ayar where gun = 7) then
    update oyun.sy_ayar set gun = 5, saat = '20:30';
    select * into y from oyun.sy_yarisma where durum = 'planli' for update;
    if y.id is not null and not exists (select 1 from oyun.sy_yarisma_soru where yarisma_id = y.id) then
      b := oyun.sy_sonraki(t);
      if b <> y.bas then
        update oyun.sy_yarisma set bas = b, hatirlat = false where id = y.id;
        perform oyun.bildir(k.user_id, format('Siyaset Yarışması artık her cuma saat 20:30''da. Yeni tarih: %s. Kaydın duruyor.', to_char(b at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI')), t)
          from oyun.sy_katilim k where k.yarisma_id = y.id;
      end if;
    end if;
  end if;
end $cuma$;
alter table oyun.sy_ayar alter column gun set default 5, alter column saat set default '20:30';
