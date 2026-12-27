# -*- coding: utf-8 -*-
"""27.12.2026 ikinci vitrin (Ercan: "kiyafet modellerini ve makama koyulabilecek seyleri arttiralim ... cok ucuz olmasinlar")"""
T,G,K,D,A,O,E,C,J,S='Başkent Terzihanesi','Körfez Gömlek','Triko Evi','Nar Moda','Usta Kundura','Berrak Optik','İpek Yolu','Kaşif Deri','Nar Mücevher','Kordon Aksesuar'
U=[]
def u(id,ad,m,kat,c,f,ac,renk,**ek): U.append(dict(id=id,ad=ad,m=m,kat=kat,c=c,f=f,ac=ac,r=[dict(ad=a,t=t,k=k) for a,t,k in renk],yuva=ek.pop('yuva',{'takim':'ust','dis':'ust','elbise':'ust'}.get(kat,kat)),**ek))
KE=[('Gri kareli','#77757a','%sa'),('Lacivert kareli','#2b3c66','%sb')]
r=lambda k,*l:[(a,t,k+h) for (a,t),h in zip(l,'abcdef')]
KRM,ACG,BUL=('Krem','#cdbf9f'),('Açık gri','#a4a9b2'),('Bulut mavisi','#58779b')
u('e22','Üç düğmeli takım ceketi',T,'takim','e',46000,'Yün karışımı, dar yakalı. Beyaz gömleği ve kravatı üzerinde.',r('t_e22',('Gece mavisi','#2c2f3d'),('Kahverengi','#4a3326'),('Koyu yeşil','#27362a')))
u('e23','Prens Galler takım ceketi',T,'takim','e',58000,'İnce kareli İngiliz kumaşı. Aynı kumaştan pantolonu da var.',r('t_e23',('Gri kareli','#6d6a70'),('Lacivert kareli','#27365e')))
u('e24','Yazlık keten takım ceketi',T,'takim','e',52000,'Hafif, terletmez. Yaz mitinglerinin en şık hâli.',r('t_e24',KRM,ACG,BUL))
u('e31','Kadife blazer',T,'takim','e',64000,'Özel geceler için. Kiremit gömleğiyle.',r('t_e31',('Bordo','#6d1a30'),('Zümrüt','#15523f')))
u('e25','Kaşe palto',T,'dis','e',89000,'Diz üstü boy, kravatlı gömleğiyle. Kış mitinglerinin vazgeçilmezi.',r('t_e25',('Deve tüyü','#b98d55'),('Siyah','#2a2a2d'),('Lacivert','#1e2b4d')))
u('e27','Kapüşonlu deri mont',C,'dis','e',54000,'Yumuşak deri, içi astarlı.',r('t_e27',('Siyah','#2f302c'),('Taba','#8a4a24')))
u('e28','Gömlek yaka mont',C,'dis','e',34500,'Çift cepli, dört mevsim giyilir.',r('t_e28',('Lacivert','#2c3f74'),('Haki','#6e6843'),('Bordo','#642027')))
u('e30','Kapüşonlu spor ceket',C,'dis','e',24500,'Fermuarlı, iki renkli. Pazar koşusu ve saha turu için.',r('t_e30',('Lacivert','#25365f'),('Kırmızı','#a3262b'),('Yeşil','#1a6a47')))
u('e32','Merinos kazak',K,'ust','e',23500,'V yakalı, fitilli örgü.',r('t_e32',('Lacivert','#324a85'),('Bordo','#8b2c39'),('Antrasit','#505359')))
u('e33','Slim gömlek',G,'ust','e',16500,'Gizli düğmeli, dar kesim.',r('t_e33',('Gök mavisi','#a4c4e6'),('Siyah','#2e2e33'),('Pudra','#dcc3c8')))
u('e29','Pamuklu tişört',G,'ust','e',9800,'Düz renk, tok dokuma.',r('t_e29',('Beyaz','#e6e6e6'),('Siyah','#2b2b2f'),('Yeşil','#2e7a63')))
u('ea6','Prens Galler pantolon',T,'alt','e',24500,'Kareli takım ceketinin eşi.',r('a_e6',('Gri kareli','#6d6a70'),('Lacivert kareli','#27365e')))
u('ea7','Yazlık keten pantolon',T,'alt','e',21500,'Keten ceketle takım olur, tek başına da giyilir.',r('a_e7',KRM,('Kahverengi','#4a3326'),ACG,BUL))
u('es6','Renkli deri ayakkabı',A,'ayak','e',29500,'El boyaması deri, kösele taban.',r('s_e6',('Bordo','#5c1a22'),('Lacivert','#22305a')))
u('es7','Günlük spor ayakkabı',A,'ayak','e',19800,'Hafif taban, uzun yürüyüşlere göre.',[('Beyaz bej','#dcd6cb','s_e7'),('Siyah','#2b2b2b','s_e7b')])
u('ekr2','Desenli ipek kravat',S,'aks','e',13500,'Klasik takım ceketiyle takılır. Dokuma ipek.',[('Lacivert çizgili','#22305e','kr5'),('Bordo puantiyeli','#6a1630','kr6'),('Siyah kareli','#26262c','kr7'),('Yeşil çizgili','#17604f','kr8')],yuva='kravat')
u('k22','Ekose blazer',D,'takim','k',56000,'Kareli yün, tek düğmeli. Gömleğiyle gelir.',r('t_k22',('Gri kareli','#77757a'),('Kahve kareli','#7a5c40')),kap=1)
u('k23','Tek düğmeli renkli blazer',D,'takim','k',49000,'Canlı tonlar, oturan bel.',r('t_k23',('Krem','#dcd0ba'),('Gül kurusu','#cf999d'),('Zümrüt','#176048')),kap=1)
u('k21','Uzun kaşe palto',D,'dis','k',92000,'Kalçayı örten boy, mavi gömleğiyle.',r('t_k21',('Deve tüyü','#b98a50'),('Siyah','#2a2a2d'),('Kırmızı','#8d1c2a')),kap=1)
u('k28','Kemerli deri ceket',C,'dis','k',47500,'Beli kemerli, kısa kesim.',r('t_k28',('Siyah','#29282b'),('Bordo','#701e2b')))
u('k26','Kemerli kışlık elbise',K,'elbise','k',44500,'Pilili etek, geniş kemer ve uzun çizmesiyle hazır takım.',r('t_k26',('Kırmızı','#8e2436'),('Saks mavisi','#2b478c'),('Zümrüt','#1c6d53')))
u('k30','İpek gömlek',G,'ust','k',21500,'Saf ipek, dökümlü.',r('t_k30',('Krem','#dcd0bb'),('Bordo','#86213a'),('Siyah','#2f2f35')))
u('k24','Geometrik desenli bluz',G,'ust','k',18500,'Belden büzgülü, kısa kollu.',[('Kahve desenli','#4d3733','t_k24a')])
u('k25','Çiçekli tunik',D,'ust','k',32500,'Diz altı boy, uzun kol. Başörtüsüyle birlikte giyilir.',r('t_k25',('Lacivert','#2a3862'),('Krem','#ddd2c0'),('Yeşil','#265445')),kap=1,yalniz=1)
u('ka8','Yüksek bel pantolon',D,'alt','k',23500,'Ütü izli, ayak bileğinde.',r('a_k8',('Krem','#d6caaf'),('Bordo','#841f35'),('Vizon','#8a6a4c'),('Gri kareli','#77757a')),kap=1)
u('ka11','Klasik kalem etek',D,'alt','k',19800,'Diz altı, gizli fermuarlı.',r('a_k11',('Siyah','#28282b'),('Lacivert','#222c50'),('Bordo','#782434'),('Gri kareli','#6f6c6e')),etek=1)
u('ka9','Çiçekli uzun etek',D,'alt','k',26500,'Ayak bileğine kadar, dökümlü.',r('a_k9',('Lacivert','#2a3862'),('Bordo','#5e2432'),('Krem','#ddd2c0')),kap=1,uzun=1)
u('ka10','Ekose uzun etek',D,'alt','k',28500,'Kışlık kareli kumaş, ayak bileğine kadar.',r('a_k10',('Gri kareli','#6f6c6e'),('Lacivert kareli','#374468')),kap=1,uzun=1)
u('ks6','Süet topuklu',A,'ayak','k',31500,'Renkli süet, orta topuk.',r('s_k11',('Kırmızı','#a91f2b'),('Lacivert','#26345f'),('Altın krem','#cdb491')))
u('ks7','Kısa deri bot',A,'ayak','k',27500,'Taba deri, alçak topuk.',[('Taba','#6b3a22','s_k9')])
u('ks8','Kapalı renkli ayakkabı',A,'ayak','k',22500,'Bağcıklı, düz taban. Ayağı tam kapatır.',r('s_k10',('Bordo','#601c27'),('Taba','#7a5030')),kap=1)
u('kes2','İpek başörtüsü',E,'aks','k',17500,'Saf ipek, mücevher tonları.',[('Bordo','#6e2436','h_k1o7'),('Petrol','#1f5a66','h_k1o8'),('Hardal','#b98a3c','h_k1o9'),('Leylak','#9a86b4','h_k1o10'),('İnci grisi','#b9bcc2','h_k1o11')],yuva='ortu',kap=1)
u('kin2','Renkli inci kolye',J,'aks','k',72000,'Doğal renkli inciler, tek sıra.',[('Siyah inci','#4b4e59','n_siyah'),('Pembe inci','#dcaeaa','n_pembe')],yuva='kolye')
for c in 'ek':
    u('g4'+c,'Bağa çerçeve',O,'gozluk',c,16500,'Kaplumbağa desenli, el işçiliği.',[('Kahve bağa','#6a3f20',f'g_{c}_baga')],kap=1)
    u('g5'+c,'Kahve camlı güneş gözlüğü',O,'gozluk',c,28500,'Yukarıdan aşağıya açılan camlar.',[('Kahve','#6e4a30',f'g_{c}_kahveg')],kap=1)
ORT={'h_k1o7':(.43,.15,.21),'h_k1o8':(.13,.36,.41),'h_k1o9':(.74,.55,.24),'h_k1o10':(.62,.53,.73),'h_k1o11':(.74,.75,.78)}
ELB={k:['a_k14','s_k5'] for k in('t_k26a','t_k26b','t_k26c')}
# kod, ad, yer, fiyat, aciklama
ODA=[('orta_ata','Atatürk portresi','orta',0,'Mustafa Kemal Atatürk. Ceviz ve altın çerçeveli, koltuğun arkasındaki duvara asılır.'),
('sol_bayrak','Türk bayrağı (çerçeveli)','sol',0,'Ay yıldızlı al bayrak. Altın çerçeveli.'),
('bayrak_turk','Türk bayrağı (direkli)','bayrak',0,'Pirinç direkte, makamın yanında.'),
('orta_saat','Romen rakamlı duvar saati','orta',31500,'Ceviz kasa, pirinç kasnak.'),
('orta_cini','Çini pano','orta',58000,'El boyaması on iki karo, ceviz çerçeve.'),
('sol_somine','Mermer şömine','sol',135000,'Yanan ateşi, altın aynası ve şamdanlarıyla.'),
('sol_ekran','Gündem ekranı','sol',76000,'Sandalye dağılımı hep gözünün önünde. Ceviz dolabıyla.'),
('sol_bogaz','Tablo: Boğaz’da akşam','sol',27500,'Yağlı boya. Köprü ve şehir hatları vapuru.'),
('sol_kapadokya','Tablo: Kapadokya balonları','sol',25500,'Yağlı boya. Koyu ahşap çerçeveli.'),
('duvar_bordo','Bordo duvar, koyu ahşap','duvar',34500,'Ağırbaşlı ve sıcak.'),
('duvar_antrasit','Antrasit duvar, ceviz lambri','duvar',38500,'Modern makamların rengi.'),
('duvar_mermer','Mermer kaplama duvar','duvar',98000,'Tavana kadar beyaz mermer, ceviz çıtalı.'),
('perde_altin','Altın sarısı perde','perde',21500,'Ağır kumaş, tören salonu havası.'),
('perde_zumrut','Zümrüt perde','perde',19500,'Koyu yeşil, tok dokuma.'),
('koltuk_krem','Krem kapitone koltuk','koltuk',56000,'Krem deri, pirinç çiviler, ceviz tepelik.'),
('koltuk_lacivert','Lacivert kapitone koltuk','koltuk',59500,'Lacivert deri, pirinç çiviler, ceviz tepelik.'),
('masa_maun','Maun makam masası','masa',112000,'Kızıl maun, cilalı yüzey, altın çıtalı.'),
('masa_oniks','Yeşil oniks masa','masa',165000,'Damarlı oniks tabla, siyah lake gövde, altın çıtalar.'),
('yer_saat','Sarkaçlı ayaklı saat','yer',84000,'Ceviz gövde, pirinç sarkaç.'),
('yer_vazo','Büyük çini vazo','yer',67000,'Kobalt ve mercan desenli, ceviz kaideli.'),
('yer_lambader','Pirinç lambader','yer',32500,'Köşeyi ısıtan yumuşak ışık.'),
('yer_zeytin','Saksıda zeytin ağacı','yer',26500,'Kil saksıda, meyvesi üstünde.'),
('ust_radyo','Lambalı radyo','masa_sag',29500,'Ceviz kasa, ışıklı kadran.'),
('ust_semaver','Pirinç semaver','masa_sol',38500,'Porselen demliğiyle birlikte.'),
('ust_orkide','Beyaz orkide','masa_sol',14500,'Çift dallı, porselen saksıda.'),
('ust_terazi','Adalet terazisi','masa_orta',36500,'Pirinç, ceviz tabanlı.'),
('ust_gemi','Yelkenli gemi maketi','masa_orta',47500,'Üç direkli, elde yapıldı.'),
('ust_kahve','Türk kahvesi','masa_on',7500,'Köpüğü bol, lokumu yanında.'),
('ust_tespih','Kehribar tespih','masa_on',24500,'Otuz üçlük, gümüş püsküllü.'),
('ust_muhur','Mühür takımı','masa_on',22500,'Ceviz saplı mühür ve ıstampası.'),
('ust_mermer','Mermer isimlik','isimlik',34500,'Beyaz mermer, pirinç kenarlı. Adın üstüne işlenir.')]
