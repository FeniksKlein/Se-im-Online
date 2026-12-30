# 1.0.29 (37)
Oyun sürümü 2026.12.30-8. 1.0.28'den sonra canlı paketle giden bütün ekranları uygulamanın içine koyar; yeni indiren oyuncu ilk açılışta güncel oyunu görür.

- **Telefona yeni gelen:** açılışta eski mor sandık resmi yerine düz lacivert zemin (`mobil/assets/splash*.png`). Yeni izin ya da eklenti yok; `min_native` 1.0.25 kalır.
- **Bu sürümle birlikte mağazalarda açılacak ürünler (sunucuda hazır, `aktif=false`):** `secimonline.appearance_change` ₺79,99 ve `secimonline.party_history_reset` ₺149,99 (ikisi de tüketilebilir). İsteğe bağlı: `secimonline.cash_2500000` ₺1.299,99, `secimonline.cash_5000000` ₺2.499,99.
- Mağaza onayından sonra: `update oyun.paketler set aktif = true where urun_id in (…)`.

Mağaza "Yenilikler" metni (App Store ve Google Play, 500 karakteri aşmaz):
• Yeni ana ekran: Meydan, üç boyutlu şehir
• Gerçekçi karakterini oluştur, giyin, makam odanı döşe
• Oyun Salonu: okey, 101, tavla, satranç ve daha fazlası
• Üç boyutlu Meclis salonu, devir teslim törenleri
• Anıtkabir ziyareti, buluşma fotoğraflarını Kürsü’de paylaşma
• Çiçekçi: oyunculara çiçek ve çelenk gönder
• Randevu ve ziyaretler, Kriz Masası, anketler
• Hata düzeltmeleri ve hızlanma
