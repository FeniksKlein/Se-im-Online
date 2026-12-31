# Parti Binası çizimleri (31.12.2026)
Blender (python `bpy` 5.x) sahneleri. Çıktı: `docs/bina/*.webp` (oyun Pages'ten indirir, telefon paketine girmez).
- `kit.py` ortak eşya, ışık, malzeme · `odalar.py` 18 oda + boş oda · `cephe.py` 4 bina kademesi (tabelanın 4 köşesini de yazar) · `paket.py` webp'ye çevirir · `il.js`, `iller.json` duvardaki Türkiye haritası.
- Her görsel: temel (`x.webp`), parti rengine boyanacak yüzey (`x_m`), parti renginde ışık (`x_g`), küçük boy (`x_k`, `x_k_m`, `x_k_g`). Boyama tarayıcıda yapılır (`www/parti_binasi.js` › `ciz`).
- Dosya adı `dis.py` olmasın (Python'un kendi modülünü gölgeler). Görsel değişirse `parti_binasi.js` içindeki `SUR` artırılır; cephe değişirse `PANO` köşeleri yenilenir.
- Gerçek marka, gerçek parti ya da gerçek kişi çizilmez.
