# Meydan 3B

Oyundaki ana ekranın üç boyutlu hâli. Şehir, bugünkü resimleri üreten `../sahne.py` ile aynı sahnedir.

**Üretim (şehir değişirse):** bu klasörde, `pip install bpy embreex trimesh pillow opencv-python-headless numpy`
1. `python3 topla.py` → `sahne.pkl` (geometri; kutular kopyalanacak parça, gerisi örgü)
2. `python3 pisir.py` → `pisen.pkl`, `isikA/B.png` (ışın izlemeyle ışık; kameraların hiç görmediği parçalar atılır)
3. `python3 paket.py` → `docs/meydan/3b/veri.js`
4. `www/meydan_3b.js` içindeki `SUR`'u artır (telefonlar yenisini indirsin, eski telefon kararları sıfırlansın).
`.pkl` ve `.png` dosyaları depoya konmaz.

**Dosyalar:** `docs/meydan/3b/motor.js` (motor, gölgelendiriciler, canlı olaylar, kademeler; elle yazılır), `veri.js` (üretilir), `three.min.js` (r160, MIT).
Oyuna bağlantı: `www/meydan_3b.js`. Motoru değiştirince de `SUR` artar.

**Kademe:** 0 tam · 1 daha az nokta · 2 ışın izleme kapalı · 3 yansıma ve sis kapalı · sonra bugünkü resim.
**Bina yerleri değişirse** `motor.js` içindeki `YAPI` (ışın izleme kutuları) ve `YAK` (uçuş kameraları) da güncellenir.
**Deneme:** `window.SO_M3_DENEME=1` yazılım ekran kartında da açar ve kademeyi sabitler (test bunu kullanır).
