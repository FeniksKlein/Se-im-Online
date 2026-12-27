# Karakter, mağaza ve makam odası görselleri

Telefon 3B hesap yapmaz: her yüz × saç, sakal, başörtüsü, kıyafet, gözlük ve oda eşyası Blender'da (Python `bpy`, Cycles) aynı kamera ve ışıkla ayrı saydam katman olarak çizilir; `www/karakter.js` telefonda üst üste koyar, saç ve ten rengini orada verir.

- **Görseller:** `docs/karakter/` → `giy` (kıyafet), `kafa` (yüz × saç/sakal/başörtüsü), `mini` (listelerdeki küçük portre parçaları), `sahne` (Meclis, miting, stüdyo), `oda` (makam odası), `foto` (mağaza fotoğrafları), `katman.json` (ürün → katman eşlemesi, göz konumları, ten değerleri).
- **Kaynak model:** Microsoft Rocketbox (MIT, `docs/karakter/lisans.txt`). Depoda yoktur; GitHub'dan `microsoft/Microsoft-Rocketbox` indirilir. Saç, sakal, başörtüsü, aksesuar, oda ve sahneler `cizim/` içindeki betiklerle modellenir.

## Yeni kıyafet ya da oda eşyası eklemek
1. Çizim: kıyafet için `cizim/dolap.py` listesine, oda eşyası için `cizim/odaparca.py` içindeki `PARCA`ya ekle ve çalıştır. Kıyafette el/boyun varsa `cizim/tenmaske.py` maskesini çıkar.
2. `katalog.py` / `odakatalog.py`: ad, fiyat, açıklama. Başörtüsüyle giyilebiliyorsa `kap`, kısa üstse `kisa`, uzun etekse `uzun` işareti konur (kural hem telefonda hem `oyun.krk_denetle`'de aynı işaretleri okur).
3. `python3 oyunpaket.py giy foto oda odafoto katman` → `docs/karakter/`. Betiklerdeki `/home/claude/...` yolları kendi klasörüne göre değiştirilir.
4. Sunucuya `oyun.krk_urun` / `oyun.krk_oda_urun` satırı eklenir (yeni SQL dosyası, `on conflict do nothing`). Yalnız fiyat değişecekse tabloda `fiyat` değiştirmek yeter; satıştan kaldırmak için `aktif=false`.
5. Var olan bir görsel değiştiyse `www/karakter.js` içindeki `SUR` ve `KUTU` artırılır, sonra `SURUM` yükseltilir.
6. `node gelistirici/test/karakter_arayuz.js` eksik görseli yakalar.

## Kurallar (Ercan, 27.12.2026)
- Cinsiyet ve görünüş (yüz, ten, saç, saç rengi, sakal) bir kez seçilir; `oyun.krk` satırı değiştirilemez (`krk_kilit`). Yönetim gerçekten gerekirse aynı işlemde `select set_config('oyun.krk_duzelt','evet',true);` ile düzeltir.
- Açık kıyafet, bikini, iç çamaşırı satılmaz. Başörtüsüyle yalnız kapalı parçalar giyilir.
- Kapatma anahtarı: `update oyun.krk_ayar set acik=false;` → ekranlar gizlenir, eski portre düzenleyici döner; veri silinmez.
