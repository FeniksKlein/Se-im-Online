# 15.12.2026 — Sokak hareketleri dengesi (canlı veritabanına uygulandı)

Bu değişiklikler Supabase'e doğrudan migration olarak uygulandı (canlı veritabanı kaynaktır):
- `genel_secim_bir_ay_sonra_kalici_kural`: genel + CB seçimi bir önceki genel seçimden 1 ay sonra (genel_secim_capa, genel_secim_gunu, genel_takvim_hizala, donem_olustur).
- `sokak_hareket_paketi_20261215`: halk alışır / kriz yükü (il_beklenti_yuku, belediye_gunluk), sessiz kriz eylem kapısı, nabız formülü, muhalefet duyurma (sokak_duyurma_tick, cron sokak-duyurma), katılım kıdemi, Sokağın Sesi ve Kriz Yöneticisi rozetleri.
- `sokak_denge_paketi_2_20261215`: gece sükûneti (sokak_gece_tick, cron sokak-gece), eylem en çok 96 saat, sayaç kısa kesintide durur, uzlaşma fonu 4 kat + Hazine payı, gözaltı kapasitesi/bedeli (sokak_gozalti_kalan, sokak_gozalti_bedel), 6 müdahale/24 saat, 3 saat bekleme.
- `vali_giris_yasagi_erken_secim_7gun`: valilik giriş-çıkış yasağı 12 saat + 24 saat bekleme (il_giris_yasak), katılım kısıtı 6 saat + 18 saat; erken seçim şartı son 7 gün aktiflerin %25'i.
- `gozalti_vali_yardimci_icisleri`: polis sevki ve gözaltı yalnız İçişleri Bakanı, ilin valisi ve vali yardımcısı (sokak_gozalti_yetkili).
- Ayarlar: sokak_denge_ayar memnuniyet_esik=65, memnuniyetsizlik_esik=32, buyuk_nabiz=38; sokak_eylem_ayar max_sure_saat=96, sakinlestirme_carpani=4.

Uyarı: `supabase-kurulum.sql` yeniden çalıştırılırsa bu fonksiyonların eski hâlleri geri gelebilir; önce canlıdaki tanımlar alınmalıdır.
- `erken_secim_sokak_ustunlugu_sarti`: sokaktan erken seçim için eylemci sayısı, hükümetin yanında duranlardan (karşı taraf + sahadaki görevliler) fazla olmalı (sokak_hukumet_yani_sayi).
