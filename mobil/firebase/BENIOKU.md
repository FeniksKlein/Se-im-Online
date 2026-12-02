# Firebase (telefon bildirimleri)
Firebase projesi: `secim-online-bdb87` (Ercan'ın Google hesabı, 02.12.2026).
- `google-services.json` → Android (paket `com.feniksklein.secimonline`). `hazirla.mjs` derlemede `android/app/` içine kopyalar.
- `GoogleService-Info.plist` → iOS (bundle `com.feniksklein.secimonline`). `hazirla.mjs` `ios/App/App/` içine kopyalar ve Xcode projesine kaynak olarak ekler.
- `App.entitlements` → iOS Push Notifications yetkisi (Xcode arşivlerken mağaza için `production`'a çevirir).
- `android-res/` → Android bildirim simgesi (beyaz oy sandığı) ve rengi.
Bu dosyalarda gizli bilgi yok (uygulamanın içinde zaten bulunan istemci ayarları). GİZLİ olanlar depoda DEĞİL:
Apple APNs anahtarı (.p8, Key ID 523JGV4R9M, Team ID D9C3V3RY88) Firebase'e yüklü; Firebase servis hesabı JSON'u Supabase → Edge Functions → Secrets → `FCM_SERVICE_ACCOUNT`.
