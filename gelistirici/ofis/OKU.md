# Seçim Ofisi görselleri (docs/ofis/)
Blender (`pip install bpy`), Cycles. Telefon 3B hesap yapmaz: boş oda (`taban1..3`) ve her eşya aynı kamera ve ışıkla ayrı saydam katman olarak çizilir, `www/secim_ofisi.js` üst üste koyar.
1. Boş oda: `python3 ic.py taban2 1080 40 ham/taban2.png` · eşya: `python3 ic.py koltuk 1080 32 ham/koltuk.png` (adlar `P` sözlüğünde, çizim alanı `BR`) · ışık: `ic.py isik` (ekranda "screen" ile bindirilir) · cephe: `python3 cephe.py 1 960 32 ham/dis1.png` (tabelanın yeri çıktıda yazar → `TAB`).
2. `paket.py` gölgeyi temizler, kırpar, webp yapar ve katman yerlerini (`kutu.json` → secim_ofisi.js `KUTU`) yazar. Yolları kendi klasörüne göre değiştir.
3. Pano, flama, parti bayrağı ve kürsünün önü BEYAZ çizilir; telefonda partinin rengiyle çarpılır.
4. Kamera (0, -6.6, 1.5) ve odak secim_ofisi.js `iz()` ile AYNI olmalı; biri değişirse öteki de değişir. Var olan görsel değişirse `SUR` artırılır.
Yeni eşya: `ic.py`ye işlev + `BR` alanı, `paket.py`, `HEP` listesi (çizim adı) ve sunucuda `oyun.ofs_urun` satırı.
