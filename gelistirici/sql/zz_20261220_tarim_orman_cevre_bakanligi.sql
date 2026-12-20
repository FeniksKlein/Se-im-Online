-- 20.12.2026 · TARIM, ORMAN, ÇEVRE VE ŞEHİRCİLİK BAKANLIĞI (ek_cf7e880bcda046) — kapsamlı faaliyet kataloğu
-- Kaynak: Bakan Mehmet Ergül'ün yönetime mesajı (Tarım ve Orman faaliyetleri sistemde yok). Ercan: "Diğer bakanlıkları
-- emsal alarak buna da konusuyla alakalı etkinlik, faaliyet, yaptırım, çalışma ekle; kapsamlı olsun; güncelleme gerektirmesin."
-- Bakanlık CB tarafından 'cevre' şablonuyla kurulmuştu (4 icraat + 2 etkinlik). Katalog verisi: insert … on conflict do update.
-- Gerçek dayanaklar: 5996 s. Veteriner Hizmetleri, Bitki Sağlığı, Gıda ve Yem K. (gıda denetimi/ifşa), 6831 s. Orman K.,
-- 2872 s. Çevre K. m.20 (idari para cezası), 3194 s. İmar K. m.32 (kaçak yapı), 6306 s. Afet Riski Altındaki Alanların
-- Dönüştürülmesi K., Sıfır Atık Yönetmeliği, TARSİM (5363 s. Tarım Sigortaları K.), ORKÖY, TMO, Tapu ve Kadastro GM.
-- Birimler: maliyet milyar ₺ (bakanlık kasası); oyuncu etkileri yüzde; bekleme: ulusal 168 sa, il bazlı 72 sa (öteki bakanlıklarla aynı).

-- Kur şablonundaki iki etkinlik 0,002 milyar (2 milyon ₺) ile neredeyse bedavaydı; öteki bakanlıklarla eşitlendi.
update oyun.bakanlik_etkinlik_tur set maliyet = 1.5 where kod in ('kur_ek_cf7e880bcda046_e1','kur_ek_cf7e880bcda046_e2') and maliyet < 0.1;
-- Kur şablonu icraatları 24 saatte bir yapılabiliyordu; öteki bakanlıklar gibi il bazlı 72, ulusal 168 saat.
update oyun.icraatlar set bekleme_saat = case when il_gerekli then 72 else 168 end
 where bakanlik = 'ek_cf7e880bcda046' and kod like 'kur_ek_cf7e880bcda046_i%' and bekleme_saat = 24;

insert into oyun.icraatlar(kod, bakanlik, ad, aciklama, maliyet, bekleme_saat, il_gerekli, etki, oyuncu, sure_gun, ozel) values
-- ===== TARIM =====
('toc_tar_girdi','ek_cf7e880bcda046','Program: Mazot ve gübre desteği',
 'Çiftçiye dekar başına mazot ve gübre desteği ödenir. Üretim maliyeti düşer, gıda fiyatları gerilemeye başlar.',
 6,168,false,'{"enflasyon":-0.1,"memnuniyet":0.3}','[]',null,null),
('toc_tar_hayvan','ek_cf7e880bcda046','Program: Hayvancılık ve süt üreticisi desteği',
 'Buzağı, süt ve damızlık destekleri verilir; et ve süt arzı güçlenir.',
 6,168,false,'{"buyume":0.15,"memnuniyet":0.3}','[]',null,null),
('toc_tar_tmo','ek_cf7e880bcda046','Görev: TMO hububat alımı ve arz güvenliği',
 'Toprak Mahsulleri Ofisi hasat döneminde üreticiden alım yapar, stokla fiyatları dengeler. 7 gün boyunca herkesin geçim masrafı %8 düşer.',
 7,168,false,'{"enflasyon":-0.2}','[{"tur":"gecim","deger":8}]',7,null),
('toc_tar_genc','ek_cf7e880bcda046','Program: Genç çiftçi hibe programı',
 'Kırsalda iş kuran gençlere hibe verilir. Yeni Gelen ve Vatandaş statüsündekilerin maaşı 7 gün %10 artar.',
 5,168,false,'{"issizlik":-0.05,"memnuniyet":0.2}','[{"tur":"ucret_yeni","deger":10}]',7,null),
('toc_tar_sulama','ek_cf7e880bcda046','Proje: Sulama göleti ve kapalı sulama',
 'Seçilen ilde gölet ve basınçlı sulama sistemi kurulur; tarım verimi kalıcı artar. O ilde 7 gün geçim masrafı %5 düşer.',
 8,72,true,'{"gelisim":3,"buyume":0.05}','[{"tur":"gecim","deger":5}]',7,null),
('toc_tar_kooperatif','ek_cf7e880bcda046','Proje: Kooperatif ve lisanslı depo',
 'Seçilen ilde üretici kooperatifi ve lisanslı depo açılır; ürün çürümez, aracı payı düşer.',
 7,72,true,'{"gelisim":2,"enflasyon":-0.03}','[]',null,null),
('toc_tar_tarsim','ek_cf7e880bcda046','Görev: TARSİM ürün sigortası seferberliği',
 'Seçilen ilde dolu, don ve sel riskine karşı ürün sigortası primlerinin yarısı devletçe karşılanır.',
 5,72,true,'{"gelisim":1.5,"memnuniyet":0.1}','[]',null,null),
('toc_tar_gida_denetim','ek_cf7e880bcda046','Yaptırım: Gıda denetimi seferberliği',
 'Ülke genelinde taklit ve tağşiş denetimi yapılır (5996 sayılı Kanun). Kurallara uymayan işletmelere idari para cezası kesilir ve adları kamuoyuna duyurulur; cezalar Hazine''ye gelir yazılır.',
 2,168,false,'{"hazine":4,"memnuniyet":0.4}','[]',null,null),
('toc_tar_tohum_denetim','ek_cf7e880bcda046','Yaptırım: Tohum ve zirai ilaç denetimi',
 'Seçilen ilde sahte tohum ve ruhsatsız zirai ilaç satışına baskın yapılır; ürünlere el konur, satıcılara ceza kesilir.',
 1,72,true,'{"gelisim":0.5,"hazine":1.5}','[]',null,null),
-- ===== ORMAN =====
('toc_orm_agaclandirma','ek_cf7e880bcda046','Proje: Ağaçlandırma ve erozyonla mücadele',
 'Seçilen ilde ağaçlandırma, teraslama ve erozyon önleme çalışması yapılır; il kalıcı olarak gelişir.',
 5,72,true,'{"gelisim":2,"memnuniyet":0.1}','[]',null,null),
('toc_orm_yangin','ek_cf7e880bcda046','Görev: Orman yangınlarıyla mücadele filosu',
 'Yangın sezonu öncesi söndürme uçağı, helikopter, arazöz ve gözetleme kulesi kapasitesi artırılır.',
 8,168,false,'{"memnuniyet":0.4,"buyume":0.03}','[]',null,null),
('toc_orm_orkoy','ek_cf7e880bcda046','Program: Orman köylüsü kalkınma desteği (ORKÖY)',
 'Seçilen ildeki orman köylülerine hayvancılık, arıcılık ve küçük işletme kredisi verilir. O ilde 7 gün geçim masrafı %4 düşer.',
 4,72,true,'{"gelisim":1.5}','[{"tur":"gecim","deger":4}]',7,null),
('toc_orm_kacak','ek_cf7e880bcda046','Yaptırım: Kaçak kesim ve orman suçları operasyonu',
 'Orman muhafaza memurları kaçak kesim, işgal ve izinsiz yapılaşmaya karşı ülke çapında operasyon yapar (6831 sayılı Kanun). El konulan emval satılır, cezalar Hazine''ye gelir yazılır.',
 2,168,false,'{"hazine":3,"memnuniyet":0.3}','[]',null,null),
('toc_orm_milli_park','ek_cf7e880bcda046','Proje: Milli park ve tabiat parkı ilanı',
 'Seçilen ildeki doğal alan koruma altına alınır; doğa turizmi canlanır.',
 3,72,true,'{"gelisim":1,"buyume":0.02}','[]',null,null),
-- ===== ÇEVRE VE ŞEHİRCİLİK =====
('toc_cev_kirlilik','ek_cf7e880bcda046','Yaptırım: Çevre kirliliği denetimi ve idari para cezası',
 'Atık suyunu arıtmadan veren, bacasından kirli gaz çıkaran tesisler denetlenir (2872 sayılı Çevre Kanunu m.20). Ceza kesilir, faaliyet durdurulabilir; cezalar Hazine''ye gelir yazılır.',
 2,168,false,'{"hazine":5,"memnuniyet":0.3}','[]',null,null),
('toc_cev_kacak_yapi','ek_cf7e880bcda046','Yaptırım: Kaçak yapı tespiti ve yıkım',
 'Seçilen ilde ruhsatsız ve kaçak yapılar tespit edilir, mühürlenir ve yıkılır (3194 sayılı İmar Kanunu m.32). Şehir düzene girer ama kısa vadede tepki çeker.',
 3,72,true,'{"gelisim":1,"hazine":1,"memnuniyet":-0.1}','[]',null,null),
('toc_cev_sifir_atik','ek_cf7e880bcda046','Program: Sıfır Atık seferberliği',
 'Ülke genelinde atık ayrıştırma, geri dönüşüm ve depozito sistemi yaygınlaştırılır. 7 gün herkesin geçim masrafı %3 düşer.',
 3,168,false,'{"memnuniyet":0.4}','[{"tur":"gecim","deger":3}]',7,null),
('toc_cev_toki','ek_cf7e880bcda046','Proje: TOKİ sosyal konut',
 'Seçilen ilde dar gelirliler için uygun taksitli sosyal konut yapılır. O ilde 14 gün geçim masrafı %6 düşer.',
 9,72,true,'{"gelisim":3,"memnuniyet":0.2}','[{"tur":"gecim","deger":6}]',14,null),
('toc_cev_deprem','ek_cf7e880bcda046','Görev: Riskli yapı ve deprem dayanıklılık taraması',
 'Seçilen ilde binalar 6306 sayılı Kanuna göre taranır, riskli yapılar dönüşüme alınır.',
 5,72,true,'{"gelisim":2,"memnuniyet":0.1}','[]',null,null),
('toc_cev_tapu','ek_cf7e880bcda046','Yetki: Tapu ve kadastro işlemlerinde kolaylık',
 'Tapu ve Kadastro Genel Müdürlüğü işlemleri hızlanır, harçlar indirilir: taşınma masrafı 7 gün boyunca %30 düşer.',
 2,168,false,'{"memnuniyet":0.2}','[{"tur":"tasinma","deger":30}]',7,null),
('toc_cev_hava','ek_cf7e880bcda046','Proje: Hava kalitesi ve doğal gaza geçiş',
 'Seçilen ilde kömürlü ısınmadan doğal gaza geçiş desteklenir, hava kalitesi ölçüm istasyonları kurulur.',
 4,72,true,'{"gelisim":1.5,"memnuniyet":0.1}','[]',null,null)
on conflict (kod) do update set bakanlik = excluded.bakanlik, ad = excluded.ad, aciklama = excluded.aciklama, maliyet = excluded.maliyet,
  bekleme_saat = excluded.bekleme_saat, il_gerekli = excluded.il_gerekli, etki = excluded.etki, oyuncu = excluded.oyuncu,
  sure_gun = excluded.sure_gun, ozel = excluded.ozel;

insert into oyun.bakanlik_etkinlik_tur(kod, bakanlik, ad, aciklama, maliyet, sure_saat, il_gerekli, etki, kidem, bekleme_saat, sira) values
('toc_e_fuar','ek_cf7e880bcda046','Tarım ve hayvancılık fuarı',
 'Üreticiler, makine firmaları ve tüketiciler bir araya gelir; yeni ürünler ve teknikler tanıtılır.',
 3,24,true,'{"gelisim":1.5,"enflasyon":-0.03}',0.5,72,3),
('toc_e_fidan','ek_cf7e880bcda046','Milli ağaçlandırma ve fidan dikim şenliği',
 'Vatandaşlarla birlikte fidan dikilir; her katılımcı adına bir fidan toprakla buluşur.',
 2,24,true,'{"gelisim":1,"il_memnuniyet":1}',0.5,72,4),
('toc_e_hasat','ek_cf7e880bcda046','Üretici pazarı ve hasat şenliği',
 'Aracısız üretici pazarı kurulur; çiftçi ürününü doğrudan halka satar.',
 2,24,true,'{"il_memnuniyet":0.8,"enflasyon":-0.02}',0.5,72,5),
('toc_e_sifir_atik','ek_cf7e880bcda046','Sıfır Atık buluşması',
 'Ülke çapında geri dönüşüm ve atık ayrıştırma buluşması; katılanlar uygulamalı eğitim alır.',
 1.5,24,false,'{"memnuniyet":0.25}',0.5,72,6),
('toc_e_donusum','ek_cf7e880bcda046','Kentsel dönüşüm hak sahipleri toplantısı',
 'Seçilen ilde riskli bina sahipleriyle dönüşüm süreci, kira yardımı ve yeni konutlar konuşulur.',
 1.5,24,true,'{"gelisim":0.5,"il_memnuniyet":0.6}',0.5,72,7)
on conflict (kod) do update set bakanlik = excluded.bakanlik, ad = excluded.ad, aciklama = excluded.aciklama, maliyet = excluded.maliyet,
  sure_saat = excluded.sure_saat, il_gerekli = excluded.il_gerekli, etki = excluded.etki, kidem = excluded.kidem,
  bekleme_saat = excluded.bekleme_saat, sira = excluded.sira;
