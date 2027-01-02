-- 02.01.2027 · Müzayede: özel müzenin günlük sergi geliri sınırı 5.000 ₺ -> 50.000 ₺ (öneri: Celal Kara ve Halil; karar: Ercan "Mantıklı olanları düzenle")
-- Neden: gelir zaten eserin değerine bağlı (günde %0,15-0,25). 5.000 ₺ sınırı yaklaşık 2 milyon ₺'den sonra alınan eseri gelirsiz bırakıyordu.
-- Neden tamamen kalkmadı: eser değeri kategori endeksiyle (en çok 4 kat) büyür; 50.000 ₺ (yaklaşık 20 milyon ₺'lik koleksiyon) Hazine'yi uç durumda korur.
-- Ekran sınırı sunucudan okur; uygulama güncellemesi gerekmez. Tekrar çalıştırılabilir.
update oyun.muzayede_ayar set sergi_tavan = 50000 where id = 1 and sergi_tavan < 50000;
