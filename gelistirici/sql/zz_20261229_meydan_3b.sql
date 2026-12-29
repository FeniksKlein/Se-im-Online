-- 29.12.2026 · MEYDAN 3B: gerçek zamanlı üç boyutlu ana ekran için kapatma anahtarı (Ercan: "Yayına al telefon eskiyse kaldırmıyorsa otomatik düşür")
-- Ekran: www/meydan_3b.js. Oyuncu verisine dokunmaz. Kapatma: Canlı Oyun Yönetimi › "Meydan 3B"
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama)
values ('meydan_3b', 'Meydan 3B (üç boyutlu şehir)', true, 'Ana ekrandaki şehir üç boyutlu çizilir. Kapatılınca herkes bugünkü resimli Meydan''ı görür.')
on conflict (kod) do nothing;
