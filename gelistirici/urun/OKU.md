# Ürün görselleri (Çarşı, docs/urun/)
Blender (`pip install bpy`) ile çizilir. Her ürün bir işlev: `@u('kod')`. Hepsi aynı ışık, aynı açık renkli fon (`kit.py` › `cek`).
1. Tek ürün: `CIK=/tmp/urun/ PX=480 SP=20 python3 market.py ekmek` (dosyalar: market, yemek, tekno, yapi, diger).
2. `python3 paket.py` ortalar, 480 piksel webp yapar (yollar dosyanın başında).
3. Yeni ürün: dosya adı katalogdaki kodla aynı olmalı (`docs/urun/<kod>.webp`). Var olan görsel değişirse `www/carsi.js` içindeki `?v=1` artırılır.
Gerçek marka, logo ve ürün tasarımı kullanılmaz. Etiket yazıları Türkçe ve kurgudur.
