# Meydan görselleri

Ana ekrandaki başkent ve bina fotoğrafları `sahne.py` ile Blender (bpy 5.3, Cycles) kullanılarak çizilir. Hazır fotoğraf kullanılmadı.

1. `pip install bpy pillow opencv-python-headless numpy`
2. Ana görünüm: `python3 sahne.py aksam 1014 2060 32` ve `python3 sahne.py gun 1014 2060 24`
3. Uzaktaki sis: `python3 sis.py aksam_ana_1014.png son_aksam_ana.png aksam` (gündüz için `gun`)
4. Bina fotoğrafları: `python3 sahne.py aksam 880 600 18 meclis`. Kameralar: meclis, devlet, medya, parti, secim, toplum, ekonomi, sohbet, gundem, ben, anitkabir, atli.
5. Hepsini WebP yap (ana görünüm kalite 84, binalar 80), `docs/meydan/<gun|aksam>_<ad>.webp` olarak koy, `www/meydan.js` içindeki `SUR`'u artır.

## Yaşayan Meydan parçaları (29.12.2026)

`olay.py`, `sahne.py`'nin üstüne olayı ekleyip aynı kamerayla çizer: `ZM=<gun|aksam|kar> python3 olay.py <kar|eylem|miting|kuyruk> 1014 2060 28 [kırpma: sol üst sağ alt, %]`.
Kırpmalar: eylem 36 41 64 60 · miting 30 62 74 100 (karda 30 54 74 100) · kuyruk 28 55 72 86 (karda 28 55 72 76). Karlı şehrin tamamı: `ZM=kar python3 olay.py kar 1014 2060 28`.
Sonra `python3 olay_parca.py` (kenarları yumuşak, saydam WebP yapıp `docs/meydan/<zaman>_<olay>.webp` ve `kar_ana.webp` olarak koyar). `www/meydan_canli.js` içindeki `SUR`'u artır; kırpma değişirse `KIR` tablosunu da güncelle.

Bina yerleri değişirse `yer.json` yeniden çıkar; `www/meydan.js` içindeki `YER` tablosunu buna göre güncelle.

**Anıtkabir ve Atatürk anıtı:** gerçek ölçülere sadık kalınır (ön cephe 8, yan cephe 14 kare ayak). Hiçbir partiye, göreve ya da ödüle bağlanmaz.
