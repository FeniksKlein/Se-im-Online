# 1.0.25 (32)
Oyun sürümü 2026.12.12-6. 1.0.24'ün her şeyini içerir (1.0.24 mağazaya gönderilmediyse onun yerine bu gönderilir).
- **Mağazasız ekran güncellemesi:** uygulama açılışta ve öne her gelişte (en çok 10 dakikada bir) yeni ekran paketine bakar (`docs/canli/surum.json`); yeniyse arka planda indirir, oyuncu uygulamadan çıkıp yeniden girince devreye girer. Eklenti: `@capgo/capacitor-updater` 8.54.3, bulut yok (autoUpdate kapalı, istatistik kapalı). Paket açılınca ana parçalar hazır değilse 20 sn içinde telefondaki son çalışan pakete kendiliğinden döner. Yeni telefon özelliği gerektiren paketler `mobil/canli.json` `min_native` ile eski uygulamalara gönderilmez.
- Yayın: `gelistirici/SURUM` yükseltilip GitHub'a gönderilince `canli-paket.yml` paketi derler ve `docs/canli/` altında yayınlar.

Mağaza "Yenilikler" metni: 1.0.24 ile aynı (+ "Daha hızlı güncellemeler").
