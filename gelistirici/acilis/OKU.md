# Açılış ekranı sahneleri

Dört görsel Blender (Python `bpy`, Cycles) ile modellenmiştir; hazır fotoğraf ya da başkasının görseli yoktur. Pusuladaki amblemler uydurmadır.

1. `pip install bpy uharfbuzz fonttools pillow numpy`
2. Bu klasörde `mkdir cikti`, sonra her sahne: `python3 meclis.py 936 2028 80` (telefon) ve `python3 meclis_genis.py 1640 1230 56` (tablet/bilgisayar). Sahneler: meclis, kursu, muhur, sandik. Biri yaklaşık 4–9 dakika.
3. `python3 acilis_uret.py cikti ../..` → `docs/acilis/*.webp` ve `yazi.json`. `yazi.json` içeriği `gelistirici/www/acilis_ekrani.js` içindeki `YAZI` değişkenine konur. (`lib.py` yazı tipi yollarını ister: Kurul Display = `gelistirici/www/yazi`, Inter, Cardo.)
4. Görsel değiştiyse `acilis_ekrani.js` içindeki `?v=` artırılır, sonra `gelistirici/SURUM` yükseltilir.
