-- CB yardımcısı vekâlet ekranında "No Options" hatası (2026-12-06).
-- Sebep: oyun.cb_yrd_alan tablosu sıfırlamada boşaldı; cb_yrd_panel yardımcıları bu tablodan listelediği için liste boş geliyordu.
-- Çözüm: 1 ve 2. sıra her zaman listelenir, alan kaydı yoksa 'genel' sayılır. Canlıda apply_migration ile uygulandı.
insert into oyun.cb_yrd_alan(sira,alan) values (1,'genel'),(2,'genel') on conflict (sira) do nothing;
-- cb_yrd_panel(): 'alanlar' ve 'performans' artık generate_series(1,2) üzerinden kuruluyor (tam tanım canlı veritabanında).
