-- 27.12.2026 · İKİNCİ VİTRİN (Ercan: "kıyafet modellerini ve makama koyulabilecek şeyleri arttıralım … çok ucuz olmasınlar")
-- KALICI KURALLAR
--  1) Atatürk portresi ve Türk bayrakları ücretsizdir; ekranda fiyat yerinde "Paha biçilemez" yazar (fiyat = 0). Bunlara fiyat konmaz (krk_paha_bicilemez).
--     "ucretsiz" işareti BİLEREK false: o işaret yeni karaktere kendiliğinden verilen başlangıç eşyası içindir, oda düzenini de o kurar.
--  2) Arap kıyafeti, bikini ve meslek kıyafeti satılmaz; yalnız günlük giyim ve takım elbise.
--  3) Yeni duvar yeri: orta (koltuğun arkası). Oda düzeninde en çok 13 yer olur.
alter table oyun.krk_oda_urun drop constraint if exists krk_oda_urun_yer_check;
alter table oyun.krk_oda_urun add constraint krk_oda_urun_yer_check check (yer in ('duvar','perde','sol','orta','koltuk','masa','bayrak','yer','masa_sol','masa_orta','masa_sag','masa_on','isimlik'));
insert into oyun.krk_urun(kod,ad,marka,kat,cins,yuva,fiyat,aciklama,renkler,kap,kisa,uzun,yalniz,etek,yeni,sira) values
  ('e22','Üç düğmeli takım ceketi','Başkent Terzihanesi','takim','e','ust',46000,'Yün karışımı, dar yakalı. Beyaz gömleği ve kravatı üzerinde.','[{"ad": "Gece mavisi", "t": "#2c2f3d", "k": "t_e22a"}, {"ad": "Kahverengi", "t": "#4a3326", "k": "t_e22b"}, {"ad": "Koyu yeşil", "t": "#27362a", "k": "t_e22c"}]'::jsonb,false,false,false,false,false,true,-37),
  ('e23','Prens Galler takım ceketi','Başkent Terzihanesi','takim','e','ust',58000,'İnce kareli İngiliz kumaşı. Aynı kumaştan pantolonu da var.','[{"ad": "Gri kareli", "t": "#6d6a70", "k": "t_e23a"}, {"ad": "Lacivert kareli", "t": "#27365e", "k": "t_e23b"}]'::jsonb,false,false,false,false,false,true,-36),
  ('e24','Yazlık keten takım ceketi','Başkent Terzihanesi','takim','e','ust',52000,'Hafif, terletmez. Yaz mitinglerinin en şık hâli.','[{"ad": "Krem", "t": "#cdbf9f", "k": "t_e24a"}, {"ad": "Açık gri", "t": "#a4a9b2", "k": "t_e24b"}, {"ad": "Bulut mavisi", "t": "#58779b", "k": "t_e24c"}]'::jsonb,false,false,false,false,false,true,-35),
  ('e31','Kadife blazer','Başkent Terzihanesi','takim','e','ust',64000,'Özel geceler için. Kiremit gömleğiyle.','[{"ad": "Bordo", "t": "#6d1a30", "k": "t_e31a"}, {"ad": "Zümrüt", "t": "#15523f", "k": "t_e31b"}]'::jsonb,false,false,false,false,false,true,-34),
  ('e25','Kaşe palto','Başkent Terzihanesi','dis','e','ust',89000,'Diz üstü boy, kravatlı gömleğiyle. Kış mitinglerinin vazgeçilmezi.','[{"ad": "Deve tüyü", "t": "#b98d55", "k": "t_e25a"}, {"ad": "Siyah", "t": "#2a2a2d", "k": "t_e25b"}, {"ad": "Lacivert", "t": "#1e2b4d", "k": "t_e25c"}]'::jsonb,false,false,false,false,false,true,-33),
  ('e27','Kapüşonlu deri mont','Kaşif Deri','dis','e','ust',54000,'Yumuşak deri, içi astarlı.','[{"ad": "Siyah", "t": "#2f302c", "k": "t_e27a"}, {"ad": "Taba", "t": "#8a4a24", "k": "t_e27b"}]'::jsonb,false,false,false,false,false,true,-32),
  ('e28','Gömlek yaka mont','Kaşif Deri','dis','e','ust',34500,'Çift cepli, dört mevsim giyilir.','[{"ad": "Lacivert", "t": "#2c3f74", "k": "t_e28a"}, {"ad": "Haki", "t": "#6e6843", "k": "t_e28b"}, {"ad": "Bordo", "t": "#642027", "k": "t_e28c"}]'::jsonb,false,false,false,false,false,true,-31),
  ('e30','Kapüşonlu spor ceket','Kaşif Deri','dis','e','ust',24500,'Fermuarlı, iki renkli. Pazar koşusu ve saha turu için.','[{"ad": "Lacivert", "t": "#25365f", "k": "t_e30a"}, {"ad": "Kırmızı", "t": "#a3262b", "k": "t_e30b"}, {"ad": "Yeşil", "t": "#1a6a47", "k": "t_e30c"}]'::jsonb,false,false,false,false,false,true,-30),
  ('e32','Merinos kazak','Triko Evi','ust','e','ust',23500,'V yakalı, fitilli örgü.','[{"ad": "Lacivert", "t": "#324a85", "k": "t_e32a"}, {"ad": "Bordo", "t": "#8b2c39", "k": "t_e32b"}, {"ad": "Antrasit", "t": "#505359", "k": "t_e32c"}]'::jsonb,false,false,false,false,false,true,-29),
  ('e33','Slim gömlek','Körfez Gömlek','ust','e','ust',16500,'Gizli düğmeli, dar kesim.','[{"ad": "Gök mavisi", "t": "#a4c4e6", "k": "t_e33a"}, {"ad": "Siyah", "t": "#2e2e33", "k": "t_e33b"}, {"ad": "Pudra", "t": "#dcc3c8", "k": "t_e33c"}]'::jsonb,false,false,false,false,false,true,-28),
  ('e29','Pamuklu tişört','Körfez Gömlek','ust','e','ust',9800,'Düz renk, tok dokuma.','[{"ad": "Beyaz", "t": "#e6e6e6", "k": "t_e29a"}, {"ad": "Siyah", "t": "#2b2b2f", "k": "t_e29b"}, {"ad": "Yeşil", "t": "#2e7a63", "k": "t_e29c"}]'::jsonb,false,false,false,false,false,true,-27),
  ('ea6','Prens Galler pantolon','Başkent Terzihanesi','alt','e','alt',24500,'Kareli takım ceketinin eşi.','[{"ad": "Gri kareli", "t": "#6d6a70", "k": "a_e6a"}, {"ad": "Lacivert kareli", "t": "#27365e", "k": "a_e6b"}]'::jsonb,false,false,false,false,false,true,-26),
  ('ea7','Yazlık keten pantolon','Başkent Terzihanesi','alt','e','alt',21500,'Keten ceketle takım olur, tek başına da giyilir.','[{"ad": "Krem", "t": "#cdbf9f", "k": "a_e7a"}, {"ad": "Kahverengi", "t": "#4a3326", "k": "a_e7b"}, {"ad": "Açık gri", "t": "#a4a9b2", "k": "a_e7c"}, {"ad": "Bulut mavisi", "t": "#58779b", "k": "a_e7d"}]'::jsonb,false,false,false,false,false,true,-25),
  ('es6','Renkli deri ayakkabı','Usta Kundura','ayak','e','ayak',29500,'El boyaması deri, kösele taban.','[{"ad": "Bordo", "t": "#5c1a22", "k": "s_e6a"}, {"ad": "Lacivert", "t": "#22305a", "k": "s_e6b"}]'::jsonb,false,false,false,false,false,true,-24),
  ('es7','Günlük spor ayakkabı','Usta Kundura','ayak','e','ayak',19800,'Hafif taban, uzun yürüyüşlere göre.','[{"ad": "Beyaz bej", "t": "#dcd6cb", "k": "s_e7"}, {"ad": "Siyah", "t": "#2b2b2b", "k": "s_e7b"}]'::jsonb,false,false,false,false,false,true,-23),
  ('ekr2','Desenli ipek kravat','Kordon Aksesuar','aks','e','kravat',13500,'Klasik takım ceketiyle takılır. Dokuma ipek.','[{"ad": "Lacivert çizgili", "t": "#22305e", "k": "kr5"}, {"ad": "Bordo puantiyeli", "t": "#6a1630", "k": "kr6"}, {"ad": "Siyah kareli", "t": "#26262c", "k": "kr7"}, {"ad": "Yeşil çizgili", "t": "#17604f", "k": "kr8"}]'::jsonb,false,false,false,false,false,true,-22),
  ('k22','Ekose blazer','Nar Moda','takim','k','ust',56000,'Kareli yün, tek düğmeli. Gömleğiyle gelir.','[{"ad": "Gri kareli", "t": "#77757a", "k": "t_k22a"}, {"ad": "Kahve kareli", "t": "#7a5c40", "k": "t_k22b"}]'::jsonb,true,false,false,false,false,true,-21),
  ('k23','Tek düğmeli renkli blazer','Nar Moda','takim','k','ust',49000,'Canlı tonlar, oturan bel.','[{"ad": "Krem", "t": "#dcd0ba", "k": "t_k23a"}, {"ad": "Gül kurusu", "t": "#cf999d", "k": "t_k23b"}, {"ad": "Zümrüt", "t": "#176048", "k": "t_k23c"}]'::jsonb,true,false,false,false,false,true,-20),
  ('k21','Uzun kaşe palto','Nar Moda','dis','k','ust',92000,'Kalçayı örten boy, mavi gömleğiyle.','[{"ad": "Deve tüyü", "t": "#b98a50", "k": "t_k21a"}, {"ad": "Siyah", "t": "#2a2a2d", "k": "t_k21b"}, {"ad": "Kırmızı", "t": "#8d1c2a", "k": "t_k21c"}]'::jsonb,true,false,false,false,false,true,-19),
  ('k28','Kemerli deri ceket','Kaşif Deri','dis','k','ust',47500,'Beli kemerli, kısa kesim.','[{"ad": "Siyah", "t": "#29282b", "k": "t_k28a"}, {"ad": "Bordo", "t": "#701e2b", "k": "t_k28b"}]'::jsonb,false,false,false,false,false,true,-18),
  ('k26','Kemerli kışlık elbise','Triko Evi','elbise','k','ust',44500,'Pilili etek, geniş kemer ve uzun çizmesiyle hazır takım.','[{"ad": "Kırmızı", "t": "#8e2436", "k": "t_k26a"}, {"ad": "Saks mavisi", "t": "#2b478c", "k": "t_k26b"}, {"ad": "Zümrüt", "t": "#1c6d53", "k": "t_k26c"}]'::jsonb,false,false,false,false,false,true,-17),
  ('k30','İpek gömlek','Körfez Gömlek','ust','k','ust',21500,'Saf ipek, dökümlü.','[{"ad": "Krem", "t": "#dcd0bb", "k": "t_k30a"}, {"ad": "Bordo", "t": "#86213a", "k": "t_k30b"}, {"ad": "Siyah", "t": "#2f2f35", "k": "t_k30c"}]'::jsonb,false,false,false,false,false,true,-16),
  ('k24','Geometrik desenli bluz','Körfez Gömlek','ust','k','ust',18500,'Belden büzgülü, kısa kollu.','[{"ad": "Kahve desenli", "t": "#4d3733", "k": "t_k24a"}]'::jsonb,false,false,false,false,false,true,-15),
  ('k25','Çiçekli tunik','Nar Moda','ust','k','ust',32500,'Diz altı boy, uzun kol. Başörtüsüyle birlikte giyilir.','[{"ad": "Lacivert", "t": "#2a3862", "k": "t_k25a"}, {"ad": "Krem", "t": "#ddd2c0", "k": "t_k25b"}, {"ad": "Yeşil", "t": "#265445", "k": "t_k25c"}]'::jsonb,true,false,false,true,false,true,-14),
  ('ka8','Yüksek bel pantolon','Nar Moda','alt','k','alt',23500,'Ütü izli, ayak bileğinde.','[{"ad": "Krem", "t": "#d6caaf", "k": "a_k8a"}, {"ad": "Bordo", "t": "#841f35", "k": "a_k8b"}, {"ad": "Vizon", "t": "#8a6a4c", "k": "a_k8c"}, {"ad": "Gri kareli", "t": "#77757a", "k": "a_k8d"}]'::jsonb,true,false,false,false,false,true,-13),
  ('ka11','Klasik kalem etek','Nar Moda','alt','k','alt',19800,'Diz altı, gizli fermuarlı.','[{"ad": "Siyah", "t": "#28282b", "k": "a_k11a"}, {"ad": "Lacivert", "t": "#222c50", "k": "a_k11b"}, {"ad": "Bordo", "t": "#782434", "k": "a_k11c"}, {"ad": "Gri kareli", "t": "#6f6c6e", "k": "a_k11d"}]'::jsonb,false,false,false,false,true,true,-12),
  ('ka9','Çiçekli uzun etek','Nar Moda','alt','k','alt',26500,'Ayak bileğine kadar, dökümlü.','[{"ad": "Lacivert", "t": "#2a3862", "k": "a_k9a"}, {"ad": "Bordo", "t": "#5e2432", "k": "a_k9b"}, {"ad": "Krem", "t": "#ddd2c0", "k": "a_k9c"}]'::jsonb,true,false,true,false,false,true,-11),
  ('ka10','Ekose uzun etek','Nar Moda','alt','k','alt',28500,'Kışlık kareli kumaş, ayak bileğine kadar.','[{"ad": "Gri kareli", "t": "#6f6c6e", "k": "a_k10a"}, {"ad": "Lacivert kareli", "t": "#374468", "k": "a_k10b"}]'::jsonb,true,false,true,false,false,true,-10),
  ('ks6','Süet topuklu','Usta Kundura','ayak','k','ayak',31500,'Renkli süet, orta topuk.','[{"ad": "Kırmızı", "t": "#a91f2b", "k": "s_k11a"}, {"ad": "Lacivert", "t": "#26345f", "k": "s_k11b"}, {"ad": "Altın krem", "t": "#cdb491", "k": "s_k11c"}]'::jsonb,false,false,false,false,false,true,-9),
  ('ks7','Kısa deri bot','Usta Kundura','ayak','k','ayak',27500,'Taba deri, alçak topuk.','[{"ad": "Taba", "t": "#6b3a22", "k": "s_k9"}]'::jsonb,false,false,false,false,false,true,-8),
  ('ks8','Kapalı renkli ayakkabı','Usta Kundura','ayak','k','ayak',22500,'Bağcıklı, düz taban. Ayağı tam kapatır.','[{"ad": "Bordo", "t": "#601c27", "k": "s_k10a"}, {"ad": "Taba", "t": "#7a5030", "k": "s_k10b"}]'::jsonb,true,false,false,false,false,true,-7),
  ('kes2','İpek başörtüsü','İpek Yolu','aks','k','ortu',17500,'Saf ipek, mücevher tonları.','[{"ad": "Bordo", "t": "#6e2436", "k": "h_k1o7"}, {"ad": "Petrol", "t": "#1f5a66", "k": "h_k1o8"}, {"ad": "Hardal", "t": "#b98a3c", "k": "h_k1o9"}, {"ad": "Leylak", "t": "#9a86b4", "k": "h_k1o10"}, {"ad": "İnci grisi", "t": "#b9bcc2", "k": "h_k1o11"}]'::jsonb,true,false,false,false,false,true,-6),
  ('kin2','Renkli inci kolye','Nar Mücevher','aks','k','kolye',72000,'Doğal renkli inciler, tek sıra.','[{"ad": "Siyah inci", "t": "#4b4e59", "k": "n_siyah"}, {"ad": "Pembe inci", "t": "#dcaeaa", "k": "n_pembe"}]'::jsonb,false,false,false,false,false,true,-5),
  ('g4e','Bağa çerçeve','Berrak Optik','gozluk','e','gozluk',16500,'Kaplumbağa desenli, el işçiliği.','[{"ad": "Kahve bağa", "t": "#6a3f20", "k": "g_e_baga"}]'::jsonb,true,false,false,false,false,true,-4),
  ('g5e','Kahve camlı güneş gözlüğü','Berrak Optik','gozluk','e','gozluk',28500,'Yukarıdan aşağıya açılan camlar.','[{"ad": "Kahve", "t": "#6e4a30", "k": "g_e_kahveg"}]'::jsonb,true,false,false,false,false,true,-3),
  ('g4k','Bağa çerçeve','Berrak Optik','gozluk','k','gozluk',16500,'Kaplumbağa desenli, el işçiliği.','[{"ad": "Kahve bağa", "t": "#6a3f20", "k": "g_k_baga"}]'::jsonb,true,false,false,false,false,true,-2),
  ('g5k','Kahve camlı güneş gözlüğü','Berrak Optik','gozluk','k','gozluk',28500,'Yukarıdan aşağıya açılan camlar.','[{"ad": "Kahve", "t": "#6e4a30", "k": "g_k_kahveg"}]'::jsonb,true,false,false,false,false,true,-1)
on conflict (kod) do update set ad=excluded.ad, marka=excluded.marka, kat=excluded.kat, cins=excluded.cins, yuva=excluded.yuva, aciklama=excluded.aciklama, renkler=excluded.renkler,
  kap=excluded.kap, kisa=excluded.kisa, uzun=excluded.uzun, yalniz=excluded.yalniz, etek=excluded.etek, sira=excluded.sira;   -- fiyat ve satışta olma bilgisi yöneticinin değiştirdiği gibi kalır
insert into oyun.krk_oda_urun(kod,ad,yer,fiyat,aciklama,ucretsiz,yeni,sira) values
  ('orta_ata','Atatürk portresi','orta',0,'Mustafa Kemal Atatürk. Ceviz ve altın çerçeveli, koltuğun arkasındaki duvara asılır.',false,true,-31),
  ('sol_bayrak','Türk bayrağı (çerçeveli)','sol',0,'Ay yıldızlı al bayrak. Altın çerçeveli.',false,true,-30),
  ('bayrak_turk','Türk bayrağı (direkli)','bayrak',0,'Pirinç direkte, makamın yanında.',false,true,-29),
  ('orta_saat','Romen rakamlı duvar saati','orta',31500,'Ceviz kasa, pirinç kasnak.',false,true,-28),
  ('orta_cini','Çini pano','orta',58000,'El boyaması on iki karo, ceviz çerçeve.',false,true,-27),
  ('sol_somine','Mermer şömine','sol',135000,'Yanan ateşi, altın aynası ve şamdanlarıyla.',false,true,-26),
  ('sol_ekran','Gündem ekranı','sol',76000,'Sandalye dağılımı hep gözünün önünde. Ceviz dolabıyla.',false,true,-25),
  ('sol_bogaz','Tablo: Boğaz’da akşam','sol',27500,'Yağlı boya. Köprü ve şehir hatları vapuru.',false,true,-24),
  ('sol_kapadokya','Tablo: Kapadokya balonları','sol',25500,'Yağlı boya. Koyu ahşap çerçeveli.',false,true,-23),
  ('duvar_bordo','Bordo duvar, koyu ahşap','duvar',34500,'Ağırbaşlı ve sıcak.',false,true,-22),
  ('duvar_antrasit','Antrasit duvar, ceviz lambri','duvar',38500,'Modern makamların rengi.',false,true,-21),
  ('duvar_mermer','Mermer kaplama duvar','duvar',98000,'Tavana kadar beyaz mermer, ceviz çıtalı.',false,true,-20),
  ('perde_altin','Altın sarısı perde','perde',21500,'Ağır kumaş, tören salonu havası.',false,true,-19),
  ('perde_zumrut','Zümrüt perde','perde',19500,'Koyu yeşil, tok dokuma.',false,true,-18),
  ('koltuk_krem','Krem kapitone koltuk','koltuk',56000,'Krem deri, pirinç çiviler, ceviz tepelik.',false,true,-17),
  ('koltuk_lacivert','Lacivert kapitone koltuk','koltuk',59500,'Lacivert deri, pirinç çiviler, ceviz tepelik.',false,true,-16),
  ('masa_maun','Maun makam masası','masa',112000,'Kızıl maun, cilalı yüzey, altın çıtalı.',false,true,-15),
  ('masa_oniks','Yeşil oniks masa','masa',165000,'Damarlı oniks tabla, siyah lake gövde, altın çıtalar.',false,true,-14),
  ('yer_saat','Sarkaçlı ayaklı saat','yer',84000,'Ceviz gövde, pirinç sarkaç.',false,true,-13),
  ('yer_vazo','Büyük çini vazo','yer',67000,'Kobalt ve mercan desenli, ceviz kaideli.',false,true,-12),
  ('yer_lambader','Pirinç lambader','yer',32500,'Köşeyi ısıtan yumuşak ışık.',false,true,-11),
  ('yer_zeytin','Saksıda zeytin ağacı','yer',26500,'Kil saksıda, meyvesi üstünde.',false,true,-10),
  ('ust_radyo','Lambalı radyo','masa_sag',29500,'Ceviz kasa, ışıklı kadran.',false,true,-9),
  ('ust_semaver','Pirinç semaver','masa_sol',38500,'Porselen demliğiyle birlikte.',false,true,-8),
  ('ust_orkide','Beyaz orkide','masa_sol',14500,'Çift dallı, porselen saksıda.',false,true,-7),
  ('ust_terazi','Adalet terazisi','masa_orta',36500,'Pirinç, ceviz tabanlı.',false,true,-6),
  ('ust_gemi','Yelkenli gemi maketi','masa_orta',47500,'Üç direkli, elde yapıldı.',false,true,-5),
  ('ust_kahve','Türk kahvesi','masa_on',7500,'Köpüğü bol, lokumu yanında.',false,true,-4),
  ('ust_tespih','Kehribar tespih','masa_on',24500,'Otuz üçlük, gümüş püsküllü.',false,true,-3),
  ('ust_muhur','Mühür takımı','masa_on',22500,'Ceviz saplı mühür ve ıstampası.',false,true,-2),
  ('ust_mermer','Mermer isimlik','isimlik',34500,'Beyaz mermer, pirinç kenarlı. Adın üstüne işlenir.',false,true,-1)
on conflict (kod) do update set ad=excluded.ad, yer=excluded.yer, aciklama=excluded.aciklama, sira=excluded.sira;
-- Atatürk portresi ve Türk bayrağı parayla satılamaz
do $g$ begin
  if not exists (select 1 from pg_constraint where conname = 'krk_paha_bicilemez') then
    alter table oyun.krk_oda_urun add constraint krk_paha_bicilemez check (kod not in ('orta_ata','sol_bayrak','bayrak_turk') or fiyat = 0);
  end if;
end $g$;
-- "Yeni" etiketi yalnız bu vitrinde kalsın
update oyun.krk_urun set yeni = false where yeni and kod not in ('e22','e23','e24','e31','e25','e27','e28','e30','e32','e33','e29','ea6','ea7','es6','es7','ekr2','k22','k23','k21','k28','k26','k30','k24','k25','ka8','ka11','ka9','ka10','ks6','ks7','ks8','kes2','kin2','g4e','g5e','g4k','g5k');
update oyun.krk_oda_urun set yeni = false where yeni and kod not in ('orta_ata','sol_bayrak','bayrak_turk','orta_saat','orta_cini','sol_somine','sol_ekran','sol_bogaz','sol_kapadokya','duvar_bordo','duvar_antrasit','duvar_mermer','perde_altin','perde_zumrut','koltuk_krem','koltuk_lacivert','masa_maun','masa_oniks','yer_saat','yer_vazo','yer_lambader','yer_zeytin','ust_radyo','ust_semaver','ust_orkide','ust_terazi','ust_gemi','ust_kahve','ust_tespih','ust_muhur','ust_mermer');
update oyun.krk_oda_urun set ad = case kod when 'bayrak_tek' then 'Tek flama' else 'Çift flama' end where kod in ('bayrak_tek','bayrak_cift');
create or replace function public.krk_oda(p_yerlesim jsonb) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); y text; v text;
begin
  if p_yerlesim is null or jsonb_typeof(p_yerlesim) <> 'object' or (select count(*) from jsonb_object_keys(p_yerlesim)) > 13 then raise exception 'Oda düzeni okunamadı.'; end if;
  for y, v in select key, value from jsonb_each_text(p_yerlesim) loop
    if not exists (select 1 from oyun.krk_oda_urun o join oyun.krk_oda_esya e on e.urun = o.kod and e.user_id = p.id where o.kod = v and o.yer = y) then raise exception 'Bu eşya sende yok ya da buraya konmaz.'; end if;
  end loop;
  if not (p_yerlesim ?& array['duvar','perde','koltuk','masa']) then raise exception 'Duvar, perde, koltuk ve masa boş kalamaz.'; end if;
  update oyun.krk_oda set yerlesim = p_yerlesim, guncelleme = oyun.simdi() where user_id = p.id;
  return p_yerlesim;
end $f$;
revoke all on function public.krk_oda(jsonb) from public, anon;
grant execute on function public.krk_oda(jsonb) to authenticated, service_role;
