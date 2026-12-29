# Meclis Salonu görselleri
- `salon.py` (Blender bpy): `python3 salon.py 2000 2571 80 salon` boş salonu, `… koltuk` yalnız koltukları (beyaz deri, saydam zemin) çizer; `salon_geo.json` koltuk yerlerinin izdüşüm sayılarıdır.
- `salon_paket.py 2000` → `docs/meclis/{salon,koltuk,tokmak}.webp`. `kapi.webp`: oy renkleriyle dolu salonun ekrandan alınmış kırpımı.
- `temel.py` ortak yardımcıdır (`gelistirici/meydan/sahne.py` ile aynı kitaplık). Kamera ya da koltuk düzeni değişirse `salon_geo.json` içeriği `www/meclis_salonu.js`'teki `SG`'ye yazılmalı, `SUR` artırılmalı.
