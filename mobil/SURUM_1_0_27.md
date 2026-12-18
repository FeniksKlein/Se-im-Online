# 1.0.27 (35)
Oyun sürümü 2026.12.18-1. 1.0.26'nın her şeyini ve 15–18 Aralık'ta yapılan bütün ekran değişikliklerini içerir. Yeni telefon izni ya da eklentisi yok.

- **ÖNEMLİ — mağazasız güncelleme (canlı paket) hiç çalışmamıştı, bu sürümle çalışır.** Telefon eklentisi (`@capgo/capacitor-updater` 8.54.3) sağlama toplamı (checksum) verilmeyen indirmeyi "Checksum required" diye reddediyor; `canli_guncelleme.js` ise `download`'a yalnız adres ve sürüm veriyordu. Bu yüzden 1.0.25 ve 1.0.26 kullanan hiçbir telefon canlı paket indiremedi (sunucu kaydı: 18.12'de bütün telefonlar mağaza sürümünün ekranında, 2026.12.15+ yalnız web'de). Düzeltme: `surum.json`'daki `sha256` artık `checksum` olarak gönderiliyor. Bu düzeltme telefonun içindeki kodda olduğu için **ancak bu mağaza sürümüyle** ulaşır; 1.0.27'den sonraki ekran değişiklikleri mağaza beklemeden gider.
- **Yüksek Mahkeme tarafsızlık soruşturması** (17.12; telefonlara ilk kez bu sürümle geliyor): Cumhurbaşkanı, CB Yardımcısı ya da Adalet Bakanı açar; üye 24 saatte savunma verir; kararı Cumhurbaşkanı verir. Düğme artık üyenin (Mahkeme başkanı dahil) adının hemen altında ve Devlet › Makamım'ın üstünde kısayol kartı olarak da var. Delil yazmadan açılamama hatası sunucuda düzeltildi.
- 15–17 Aralık ekranları (telefonlara ilk kez): Meclis pusulasında ad soyad; tazminatta "kısmen kabul"; istinaftan iade dosyalar; "Kıdem neyle düşer?"; görev kabulünde vekillik uyarısı; Moderasyon Merkezi yenilemesi; sohbet yana kaymıyor; valinin ajandası Valilik'te; "Kuru ne etkiliyor?"; sokak dinlenme kuralları; Çevik Kuvvet Müdahalesi; yargı tarafsızlık kilidi açıklaması; Genel Anket kartı.

Mağaza "Yenilikler" metni (App Store ve Google Play, 500 karakteri aşmaz):
• Yüksek Mahkeme üyeleri için tarafsızlık soruşturması: Cumhurbaşkanı, yardımcısı ya da Adalet Bakanı açar, kararı Cumhurbaşkanı verir
• Soruşturma düğmesi Adliye'de üyenin adının altında ve Devlet › Makamım'da
• Sokak eylemlerinde Çevik Kuvvet müdahalesi ve dinlenme kuralları
• Valinin makam programı Valilik'te
• Gündem'de genel anket
• Sohbet ekranı artık yana kaymıyor
• Daha hızlı güncellemeler ve küçük düzeltmeler
