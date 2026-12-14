# 1.0.26 (Android sürüm kodu 34 — 33 Play'de daha önce kullanılmış; iOS derleme 33)
Oyun sürümü 2026.12.14-1. 1.0.25'in her şeyini içerir (1.0.25 mağazada onay bekliyorsa onun yerine bu gönderilir). Yeni telefon izni ya da eklentisi yok; `mobil/canli.json` min_native 1.0.25 kalır (1.0.25 kullanan telefonlar bu ekranları mağaza beklemeden canlı paketle alır).

- **Olağanüstü kurultay imzası (sunucu canlıda):** imza vermek için en az 3 gündür o partinin üyesi olmak gerekir (eskiden hesap yaşı 3 gündü); kampanyayı en az 7 gündür partide olan üye başlatır. %40 eşiğinin paydası da yalnız imza verebilecek, son 3 günde aktif üyeler. İmza paneli kuralı sunucudan gösterir; hakkı olmayana düğme yerine hakkının başlayacağı tarih yazar.
- **Milletvekili parti geçişi — Genel Başkan onayı (sunucu canlıda):** görevdeki vekil başka partiye katılmak isteyince başvuru, o partinin Genel Başkanına gider; reddederse geçiş olmaz, 48 saatte karar vermezse kabul sayılır. Onay şartı, hedef partinin Genel Başkanının uygulamasında onay ekranı varsa (2026.12.13-3 ve sonrası: bu sürüm, 1.0.25 + canlı paket ya da web) kendiliğinden devreye girer; eski uygulamadaki Genel Başkana başvuru açılmaz (karar veremeyeceği için).
- **Teknoloji fabrikalarının mal satışı (sunucu canlıda):** fabrika ekranında "Ürünlerini nereye satarsın?" rehberi (alıcı olabilecek mağazalar, Toptancı Hali kuralı, Elektronik Mağazasının ödeyebileceği en yüksek fiyat) ve 24 saatte bir "Mağazalara duyur". Elektronik Mağazaları artık "Yerli üreticiden al" ile oyuncu teknoloji fabrikalarından stok alabilir (ürün perakende değerine göre Elektronik ürün stoğuna çevrilir; sistem toptancısının en fazla %10 üstü ödenir).
- **Kuyumcu ve döviz bürosu (sunucu canlıda, `sql/zz_20261214_kuyumcu_doviz_carsi.sql`): borsada altın/döviz fiyatı çarşı kuruyla aynı, borsa komisyonu altın %1,5 / döviz %1, kuyumcu ve döviz bürolarına saatlik halk müşterisi;** çarşıda il adı, banka komisyonuyla karşılaştırma, halk müşterisi özeti; borsada banka makası ve "Çarşıda en uygun" satırı.

Mağaza "Yenilikler" metni (App Store ve Google Play, 500 karakteri aşmaz):
• Olağanüstü kurultay: imza için en az 3 gün, kampanya başlatmak için en az 7 gün parti üyeliği
• Milletvekili başka partiye geçmek isterse o partinin Genel Başkanı kabul etmeli; reddederse geçiş olmaz
• Teknoloji fabrikaları için "Ürünlerini nereye satarsın?" rehberi ve mağazalara duyuru
• Elektronik mağazaları artık oyuncu fabrikalarından yerli ürün alabilir
• Kuyumcu ve döviz çarşısında fiyat karşılaştırması
• Küçük düzeltmeler
