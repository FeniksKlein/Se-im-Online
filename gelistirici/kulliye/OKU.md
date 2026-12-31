# Cumhurbaşkanlığı makam odaları (31.12.2026)
Blender (python `bpy` 5.x) sahneleri; ortak eşya `../bina/kit.py`'den gelir. Çıktı `docs/kulliye/*.webp` (oyun Pages'ten indirir, telefon paketine girmez).
- `HAM=<klasör> SP=40 OL=1 python3 odalar.py cb basd cby1 cby2` çizer (2 çekirdekte oda başına 6-9 dk; deneme için `SP=16 OL=.4`), sonra `python3 paket.py <klasör> ../../docs/kulliye`.
- Her oda üç dosya: `x.webp` (oda), `x_on.webp` (karakterin önüne gelen masa ve koltuklar), `x_k.webp` (küçük). Karakter telefonda ikisinin arasına çizilir.
- Kamera sayıları (`KY, KZ, GEN_D, KAM`) `www/kulliye.js` içindeki `KY, KZ, GEN, KAM` ile aynı kalmalı. Görsel değişirse `kulliye.js` içindeki `SUR` artırılır.
- Aynı düzlemde iki yüzey üst üste binerse siyah leke çıkar; birini 3 mm kaydır.
- Resmî arma, fors ya da gerçek kişi çizilmez (Atatürk portresi oyundaki `karakter/ata.jpg`).
