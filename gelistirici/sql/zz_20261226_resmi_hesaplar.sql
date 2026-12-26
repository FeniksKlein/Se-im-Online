-- 26.12.2026 (Ercan): oyunun resmî X, TikTok ve Instagram hesapları. Ekran: www/resmi_hesaplar.js.
-- Var olan değer ezilmez; Yönetici Paneli › Uygulama ayarları'ndan değiştirilir.
insert into oyun.uygulama_ayar (anahtar, deger, aciklama, herkese_acik) values
  ('hesap_x', '"secimonlinetr"'::jsonb, 'Yalnız hesap adı (bağlantı değil). Boş bırakılırsa düğme gizlenir.', true),
  ('hesap_tiktok', '"secimsimulasyonuonline"'::jsonb, 'Yalnız hesap adı (bağlantı değil). Boş bırakılırsa düğme gizlenir.', true),
  ('hesap_instagram', '"secimsimulasyonu"'::jsonb, 'Yalnız hesap adı (bağlantı değil). Boş bırakılırsa düğme gizlenir.', true)
on conflict (anahtar) do nothing;
