# 1.0.15 (17)
Oyun sürümü 2026.12.02-10. 1.0.14'ün her şeyini içerir (1.0.14 mağazaya yüklenmediyse doğrudan bu yüklenir) + **telefon bildirimleri**.
- **Telefon bildirimleri (Firebase Cloud Messaging):** `@capacitor-firebase/messaging` 8.x. Uygulama açılınca bildirim izni ister, cihazı `cihaz_kaydet` ile sunucuya yazar, konulara (seçim, il, parti, duyuru) abone olur. Kod zaten oyundaydı (`PUSH` modülü), eksik olan eklentiydi.
- Firebase projesi `secim-online-bdb87`. Ayar dosyaları `mobil/firebase/` → `hazirla.mjs` derlemede yerleştirir:
  - Android: `google-services.json`, beyaz oy sandığı bildirim simgesi + altın rengi.
  - iOS: `GoogleService-Info.plist` (Xcode projesine kaynak olarak eklenir), `App.entitlements` (Push Notifications), Info.plist `UIBackgroundModes = remote-notification`, AppDelegate'e APNs köprüsü.
- Sunucu tarafı (süzgeç, gönderici) 02.12.2026'da canlıda; telefona ne zaman ne gideceği `oyun.push_ayar` ile ayarlanır.

## MacinCloud'da (iOS) ilk kez dikkat
Xcode → App hedefi → **Signing & Capabilities**: "Push Notifications" ve "Background Modes → Remote notifications" listede görünmeli (proje dosyasından gelir). Otomatik imzalama App ID'de Push yetkisini kendisi açar; hata verirse developer.apple.com → Identifiers → com.feniksklein.secimonline → Push Notifications kutusunu işaretle → Save, sonra Xcode'da tekrar Archive.

Mağaza "Yenilikler" metni:
• Telefon bildirimleri: seçim başladı, sandık açıldı, sonuçlar, sana gelen mesajlar ve atamalar artık telefonuna gelir
• Bildirimleri Ben › Bildirimler'den tür tür açıp kapatabilirsin; gece 00.00–08.00 arası rahatsız etmez
• Nasıl yapılır? rehberi: sorunu yaz, adım adım göstersin, seni oraya götürsün
• Yeni başlayanlar için sade ana sayfa ve "Türkiye'de şu an" kartı
• Partini iki dokunuşla seç; Sandık: bütün seçimler tek panelde
• Hata düzeltmeleri ve iyileştirmeler
