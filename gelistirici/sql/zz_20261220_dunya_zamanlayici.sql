-- =====================================================================
--  20.12.2026 · DÜNYA MASASI ZAMANLAYICISI
--  oyun.dunya_tick() günde iki kez (Türkiye saatiyle 03.05 ve 15.05) çalışır.
--  Sistem kapalıyken (oyun.dunya_ayar.aktif = false) hiçbir şey yapmaz ("kapali" döner).
--  Oyunculara açma/kapama: Dünya Masası ekranındaki yönetici düğmesi (dunya_islem 'yon_ac' / 'yon_kapat').
-- =====================================================================
do $do$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron')
     and not exists (select 1 from cron.job where jobname = 'dunya-gunluk') then
    perform cron.schedule('dunya-gunluk', '5 0,12 * * *', 'select oyun.dunya_tick()');
  end if;
end $do$;
