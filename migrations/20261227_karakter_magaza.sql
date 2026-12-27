set local lock_timeout = '5s'; set local statement_timeout = '40s';
-- 27.12.2026 · KARAKTER, KIYAFET MAĞAZASI, MAKAM ODASI, ZİYARET FOTOĞRAFI VE ALBÜM (Ercan: "Bunları da yap yayına al onaylıyorum")
-- Ekran: www/karakter.js (çizim) + www/karakter_ekran.js. Ürün listesi elle düzenlenmez; fiyat canlıda krk_urun / krk_oda_urun tablosundan değişir.
-- KALICI KURALLAR
--  1) Cinsiyet ve görünüş (yüz, ten, saç, saç rengi, sakal) bir kez seçilir, sonra değişmez: krk_kilit tetikleyicisi. Yalnız yönetim düzeltebilir.
--  2) Başörtüsü takılıyken yalnız kap=true ürünler giyilir (izin listesi). Yeni ürün işaretlenmedikçe başörtüsüyle giyilemez.
--  3) Bikini, mayo, iç çamaşırı ve benzeri çok açık kıyafet ürün listesine eklenmez (kat ve yuva listesi bunları kabul etmez).
--  4) Fotoğraf iki tarafın onayıyla çekilir. Albümde yayınlayan, yalnız kendi albümünü yönetir.
create table if not exists oyun.krk_ayar (
  id boolean primary key default true check (id), acik boolean not null default false,
  kombin_sinir int not null default 12, foto_gunluk int not null default 10, foto_bekleyen int not null default 40,
  foto_istek_saat int not null default 72, album_sinir int not null default 60
);
insert into oyun.krk_ayar(id) values (true) on conflict (id) do nothing;
create table if not exists oyun.krk_yuz (kod text primary key check (kod ~ '^[ek][0-9]{2}$'), cins text not null check (cins in ('e','k')), yas text not null, saclar text[] not null, sira int not null default 0, aktif boolean not null default true);
create table if not exists oyun.krk_urun (
  kod text primary key check (kod ~ '^[a-z0-9]{1,10}$'), ad text not null, marka text not null,
  kat text not null check (kat in ('takim','ust','dis','elbise','alt','ayak','gozluk','aks')),
  cins text not null check (cins in ('e','k')), yuva text not null check (yuva in ('ust','alt','ayak','gozluk','kravat','ortu','kolye','canta')),
  fiyat numeric not null check (fiyat >= 0 and fiyat < 100000000), aciklama text not null default '', renkler jsonb not null,
  kap boolean not null default false, kisa boolean not null default false, uzun boolean not null default false, yalniz boolean not null default false,
  etek boolean not null default false, yeni boolean not null default false, sira int not null default 0, aktif boolean not null default true
);
create table if not exists oyun.krk_oda_urun (
  kod text primary key check (kod ~ '^[a-z_]{1,24}$'), ad text not null,
  yer text not null check (yer in ('duvar','perde','sol','koltuk','masa','bayrak','yer','masa_sol','masa_orta','masa_sag','masa_on','isimlik')),
  fiyat numeric not null check (fiyat >= 0 and fiyat < 100000000), aciklama text not null default '', ucretsiz boolean not null default false,
  yeni boolean not null default false, sira int not null default 0, aktif boolean not null default true
);
create table if not exists oyun.krk (
  user_id uuid primary key references oyun.profiller(id) on delete cascade,
  cins text not null check (cins in ('e','k')), yuz text not null references oyun.krk_yuz(kod), ten smallint not null check (ten between 0 and 5),
  sac text not null, sac_renk smallint not null check (sac_renk between 0 and 9), sakal text not null default '' check (sakal in ('','kirli','kisa','gur','biyik','pos','keci')),
  olusturma timestamptz not null, check (left(yuz, 1) = cins), check (cins = 'e' or sakal = '')
);
create table if not exists oyun.krk_giyim (user_id uuid primary key references oyun.krk(user_id) on delete cascade, giy jsonb not null, kod text not null, guncelleme timestamptz not null);
create table if not exists oyun.krk_dolap (user_id uuid not null references oyun.krk(user_id) on delete cascade, urun text not null references oyun.krk_urun(kod), renk smallint not null default 0, fiyat numeric not null default 0, alinma timestamptz not null, primary key (user_id, urun, renk));
create table if not exists oyun.krk_kombin (id bigint generated always as identity primary key, user_id uuid not null references oyun.krk(user_id) on delete cascade, giy jsonb not null, olusturma timestamptz not null);
create table if not exists oyun.krk_oda (user_id uuid primary key references oyun.krk(user_id) on delete cascade, yerlesim jsonb not null, foto_kapali boolean not null default false, guncelleme timestamptz not null);
create table if not exists oyun.krk_oda_esya (user_id uuid not null references oyun.krk(user_id) on delete cascade, urun text not null references oyun.krk_oda_urun(kod), fiyat numeric not null default 0, alinma timestamptz not null, primary key (user_id, urun));
create table if not exists oyun.krk_ziyaret (sahip uuid not null references oyun.krk(user_id) on delete cascade, konuk uuid not null references oyun.krk(user_id) on delete cascade, zaman timestamptz not null, sayi int not null default 1, primary key (sahip, konuk));
create table if not exists oyun.krk_foto (
  id bigint generated always as identity primary key,
  sahip uuid not null references oyun.krk(user_id) on delete cascade, konuk uuid not null references oyun.krk(user_id) on delete cascade,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','red')), istek timestamptz not null, yanit timestamptz,
  kare jsonb, gizli boolean not null default false, gizli_neden text, check (sahip <> konuk)
);
create table if not exists oyun.krk_album (foto_id bigint not null references oyun.krk_foto(id) on delete cascade, user_id uuid not null references oyun.krk(user_id) on delete cascade, yazi text, eklenme timestamptz not null, primary key (foto_id, user_id));
create index if not exists krk_kombin_kisi on oyun.krk_kombin(user_id, id desc);
create index if not exists krk_ziyaret_son on oyun.krk_ziyaret(sahip, zaman desc);
create index if not exists krk_ziyaret_konuk on oyun.krk_ziyaret(konuk);
create index if not exists krk_foto_sahip on oyun.krk_foto(sahip, istek desc);
create index if not exists krk_foto_konuk on oyun.krk_foto(konuk, istek desc);
create unique index if not exists krk_foto_tek_bekleyen on oyun.krk_foto(sahip, konuk) where durum = 'bekliyor';
create index if not exists krk_album_kisi on oyun.krk_album(user_id, eklenme desc);
do $g$ declare r text; begin
  foreach r in array array['krk_ayar','krk_yuz','krk_urun','krk_oda_urun','krk','krk_giyim','krk_dolap','krk_kombin','krk_oda','krk_oda_esya','krk_ziyaret','krk_foto','krk_album'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;

insert into oyun.krk_yuz(kod,cins,yas,saclar,sira) values
  ('e01','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],1),
  ('k01','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],1),
  ('e02','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],2),
  ('k02','k','ileri',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],2),
  ('e03','e','ileri',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],3),
  ('k03','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],3),
  ('e04','e','ileri',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],4),
  ('k04','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],4),
  ('e05','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],5),
  ('k05','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],5),
  ('e06','e','ileri',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],6),
  ('k06','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],6),
  ('e07','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],7),
  ('k07','k','ileri',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],7),
  ('e08','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],8),
  ('k08','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz','kivircik']::text[],8),
  ('e09','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],9),
  ('k09','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],9),
  ('e10','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],10),
  ('k10','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],10),
  ('e11','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],11),
  ('k11','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz','atkuyrugu']::text[],11),
  ('e12','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],12),
  ('k12','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],12),
  ('e13','e','ileri',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],13),
  ('k13','k','ileri',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],13),
  ('e14','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],14),
  ('k14','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],14),
  ('e15','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],15),
  ('k15','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],15),
  ('e16','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],16),
  ('k16','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],16),
  ('e17','e','ileri',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],17),
  ('k17','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],17),
  ('e18','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],18),
  ('k18','k','ileri',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],18),
  ('e19','e','genc',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],19),
  ('k19','k','genc',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],19),
  ('e20','e','orta',array['','kisa','yan','geri','modern','kivircik','seyrek']::text[],20),
  ('k20','k','orta',array['uzundalga','kut','altopuz','kisakadin','omuz','topuz']::text[],20)
on conflict (kod) do update set cins=excluded.cins, yas=excluded.yas, saclar=excluded.saclar, sira=excluded.sira;
insert into oyun.krk_urun(kod,ad,marka,kat,cins,yuva,fiyat,aciklama,renkler,kap,kisa,uzun,yalniz,etek,yeni,sira) values
  ('e1','Klasik takım ceketi','Başkent Terzihanesi','takim','e','ust',32000,'Gömleği ve kravatı üzerinde. Meclis’te de mitingde de yakışır.','[{"ad": "Lacivert", "t": "#1b2540", "k": "t_e1a"}, {"ad": "Siyah", "t": "#1c1c1f", "k": "t_e1b"}, {"ad": "Gri", "t": "#4a4c52", "k": "t_e1c"}]'::jsonb,false,false,false,false,false,true,1),
  ('e2','İnce çizgili takım ceketi','Başkent Terzihanesi','takim','e','ust',36000,'Beyaz gömlek ve çizgili kravatla gelir. Heyet görüşmesi için.','[{"ad": "Füme", "t": "#38373b", "k": "t_e2a"}, {"ad": "Saks mavisi", "t": "#1f3a75", "k": "t_e2b"}]'::jsonb,false,false,false,false,false,false,2),
  ('e3','Ekose takım ceketi','Başkent Terzihanesi','takim','e','ust',38000,'Mor gömlek, ince siyah kravat. Salona girince fark edilir.','[{"ad": "Siyah ekose", "t": "#2b2926", "k": "t_e3"}]'::jsonb,false,false,false,false,false,true,3),
  ('e4','Kazayağı yün ceket','Başkent Terzihanesi','takim','e','ust',28500,'Bordo gömlekle. Kampüs buluşması ve esnaf ziyareti için rahat kesim.','[{"ad": "Kahve", "t": "#6b6152", "k": "t_e4"}]'::jsonb,false,false,false,false,false,false,4),
  ('e5','Flanel blazer','Başkent Terzihanesi','takim','e','ust',26500,'Kiremit gömleğiyle takım. Kravatsız şıklık.','[{"ad": "Antrasit", "t": "#474947", "k": "t_e5"}]'::jsonb,false,false,false,false,false,false,5),
  ('e6','Yelekli gömlek','Başkent Terzihanesi','ust','e','ust',14500,'Kolları kıvır, işe başla.','[{"ad": "Haki", "t": "#4a483d", "k": "t_e6"}]'::jsonb,false,false,false,false,false,false,6),
  ('e7','Poplin gömlek','Körfez Gömlek','ust','e','ust',6500,'Ütü istemeyen beyaz gömlek.','[{"ad": "Beyaz", "t": "#eceef2", "k": "t_e7"}]'::jsonb,false,false,false,false,false,false,7),
  ('e8','Kravatlı gömlek','Körfez Gömlek','ust','e','ust',8900,'Ceketi çıkardığında da resmî.','[{"ad": "Beyaz", "t": "#e6e7ee", "k": "t_e8"}]'::jsonb,false,false,false,false,false,false,8),
  ('e9','Oxford gömlek','Körfez Gömlek','ust','e','ust',6900,'İçinde beyaz tişörtüyle.','[{"ad": "Buz mavisi", "t": "#a9c6e0", "k": "t_e9"}]'::jsonb,false,false,false,false,false,false,9),
  ('e10','Keten gömlek','Körfez Gömlek','ust','e','ust',7400,'Yaz mitinglerinin serin gömleği.','[{"ad": "Zeytin grisi", "t": "#84877b", "k": "t_e10"}]'::jsonb,false,false,false,false,false,false,10),
  ('e11','Oduncu gömleği','Körfez Gömlek','ust','e','ust',7000,'Saha çalışmasının yorulmaz gömleği.','[{"ad": "Mavi", "t": "#7fb0cc", "k": "t_e11a"}, {"ad": "Kırmızı", "t": "#c42f33", "k": "t_e11b"}]'::jsonb,false,false,false,false,false,false,11),
  ('e12','Kot gömlek','Körfez Gömlek','ust','e','ust',8200,'Yıkanmış açık kot kumaş.','[{"ad": "Açık mavi", "t": "#aac4ce", "k": "t_e12"}]'::jsonb,false,false,false,false,false,false,12),
  ('e13','Kısa kollu gömlek','Körfez Gömlek','ust','e','ust',5400,'Sıcak günlerin sade seçimi.','[{"ad": "Koyu haki", "t": "#3c3a30", "k": "t_e13"}]'::jsonb,false,false,false,false,false,false,13),
  ('e14','V yaka triko','Triko Evi','ust','e','ust',8900,'Fitilli örgü, yumuşak dokuma.','[{"ad": "Krem", "t": "#cdbda3", "k": "t_e14"}]'::jsonb,false,false,false,false,false,false,14),
  ('e15','Baklava desenli hırka','Triko Evi','ust','e','ust',12800,'Kahvehane sohbetinin vazgeçilmezi.','[{"ad": "Gri siyah", "t": "#6a6b6e", "k": "t_e15"}]'::jsonb,false,false,false,false,false,false,15),
  ('e20','Düğmeli sweatshirt','Körfez Gömlek','ust','e','ust',4200,'Rahat, düz renk.','[{"ad": "Kırmızı", "t": "#cf3630", "k": "t_e20a"}, {"ad": "Yeşil", "t": "#1f6b4b", "k": "t_e20b"}]'::jsonb,false,false,false,false,false,false,16),
  ('e21','Çizgili polo','Körfez Gömlek','ust','e','ust',5200,'Pazar turu ve hafta sonu buluşmaları için.','[{"ad": "Krem kahve", "t": "#d9d2c8", "k": "t_e21"}]'::jsonb,false,false,false,false,false,false,17),
  ('e19','Kapüşonlu','Körfez Gömlek','ust','e','ust',9400,'Kalın dokuma, geniş cep.','[{"ad": "Kahve", "t": "#3f2c22", "k": "t_e19"}]'::jsonb,false,false,false,false,false,false,18),
  ('e17','Kot ceket','Kaşif Deri','dis','e','ust',16900,'Taşlanmış koyu kot, altında beyaz tişört.','[{"ad": "Koyu kot", "t": "#3b5675", "k": "t_e17"}]'::jsonb,false,false,false,false,false,true,19),
  ('e16','Saha yeleği','Kaşif Deri','dis','e','ust',15500,'Bol cepli. Afet bölgesinde de köy gezisinde de.','[{"ad": "Bej", "t": "#cdb489", "k": "t_e16"}]'::jsonb,false,false,false,false,false,false,20),
  ('e18','Fermuarlı spor ceket','Kaşif Deri','dis','e','ust',11500,'Beyaz şeritli, dik yakalı.','[{"ad": "Kırmızı", "t": "#a3201f", "k": "t_e18"}]'::jsonb,false,false,false,false,false,false,21),
  ('ea1','Kumaş pantolon','Başkent Terzihanesi','alt','e','alt',8800,'Ütü izi keskin. Takım ceketleriyle aynı kumaş.','[{"ad": "Siyah", "t": "#26262a", "k": "a_e1a"}, {"ad": "Lacivert", "t": "#1b2540", "k": "a_e1b"}, {"ad": "Gri", "t": "#4a4c52", "k": "a_e1c"}]'::jsonb,false,false,false,false,false,false,22),
  ('ea2','Kemerli chino','Başkent Terzihanesi','alt','e','alt',8200,'Deri kemeriyle birlikte.','[{"ad": "Bej", "t": "#c4a878", "k": "a_e2"}]'::jsonb,false,false,false,false,false,false,23),
  ('ea3','Açık kot pantolon','Körfez Gömlek','alt','e','alt',6900,'Mahalle turunun demirbaşı.','[{"ad": "Açık mavi", "t": "#7ea3c6", "k": "a_e3"}]'::jsonb,false,false,false,false,false,false,24),
  ('ea4','Koyu kot pantolon','Körfez Gömlek','alt','e','alt',7200,'Düz paça, yıpratılmış doku.','[{"ad": "Koyu mavi", "t": "#4a6075", "k": "a_e4"}]'::jsonb,false,false,false,false,false,false,25),
  ('ea5','İndigo pantolon','Körfez Gömlek','alt','e','alt',7600,'Kot görünümlü, kumaş rahatlığında.','[{"ad": "İndigo", "t": "#2b3142", "k": "a_e5"}]'::jsonb,false,false,false,false,false,false,26),
  ('es1','Klasik deri ayakkabı','Usta Kundura','ayak','e','ayak',12500,'Takım elbisenin altına.','[{"ad": "Siyah", "t": "#333336", "k": "s_e1"}]'::jsonb,false,false,false,false,false,false,27),
  ('es2','Deri derby','Usta Kundura','ayak','e','ayak',13800,'El dikişi, kösele taban.','[{"ad": "Kahve", "t": "#4f2f22", "k": "s_e2"}]'::jsonb,false,false,false,false,false,false,28),
  ('es3','Taba deri ayakkabı','Usta Kundura','ayak','e','ayak',14600,'Lacivert takımın en iyi arkadaşı.','[{"ad": "Taba", "t": "#8a4634", "k": "s_e3"}]'::jsonb,false,false,false,false,false,false,29),
  ('es4','Beyaz spor ayakkabı','Usta Kundura','ayak','e','ayak',8600,'Günde on mahalle gezene göre.','[{"ad": "Beyaz", "t": "#e9e9ea", "k": "s_e4"}]'::jsonb,false,false,false,false,false,false,30),
  ('es5','Nubuk bot','Usta Kundura','ayak','e','ayak',15800,'Çamurda da karda da yolda bırakmaz.','[{"ad": "Bej", "t": "#a88256", "k": "s_e5"}]'::jsonb,false,false,false,false,false,false,31),
  ('ekr','İpek kravat','Kordon Aksesuar','aks','e','kravat',4800,'Klasik takım ceketiyle takılır. Saf ipek.','[{"ad": "Kırmızı", "t": "#c02a2b", "k": "kr0"}, {"ad": "Bordo", "t": "#5e1526", "k": "kr1"}, {"ad": "Lacivert", "t": "#22345e", "k": "kr2"}, {"ad": "Zümrüt", "t": "#1b5a46", "k": "kr3"}, {"ad": "Hardal", "t": "#a8823c", "k": "kr4"}]'::jsonb,false,false,false,false,false,false,32),
  ('k1','Tek düğmeli blazer','Nar Moda','takim','k','ust',33000,'Açık mavi gömleğiyle gelir. Kürsüye çıkarken.','[{"ad": "Siyah", "t": "#232326", "k": "t_k1a"}, {"ad": "Bordo", "t": "#4c1822", "k": "t_k1b"}, {"ad": "Lacivert", "t": "#1b2540", "k": "t_k1c"}]'::jsonb,true,false,false,false,false,true,33),
  ('k2','Kırçıllı yün ceket','Nar Moda','takim','k','ust',28000,'İçinde çizgili boğazlı bluz. Kış mitingi için sıcak.','[{"ad": "Kiremit", "t": "#6b2a24", "k": "t_k2a"}, {"ad": "Kobalt", "t": "#24459a", "k": "t_k2b"}]'::jsonb,true,false,false,false,false,false,34),
  ('k3','Vizon ceket','Nar Moda','takim','k','ust',31000,'Kahve gömlek ve yelekle üç parça.','[{"ad": "Vizon", "t": "#8d7362", "k": "t_k3"}]'::jsonb,true,true,false,false,false,false,35),
  ('k4','Çizgili ceket','Nar Moda','takim','k','ust',34000,'İnce çizgili, dar kesim.','[{"ad": "Siyah", "t": "#2f2f29", "k": "t_k4a"}, {"ad": "Gri", "t": "#6b717e", "k": "t_k4b"}]'::jsonb,false,false,false,false,false,false,36),
  ('k5','Tüvit blazer','Nar Moda','takim','k','ust',23500,'Mavi gömlekle pembe tüvit.','[{"ad": "Pudra", "t": "#e3b3b2", "k": "t_k5"}]'::jsonb,true,true,false,false,false,true,37),
  ('k6','Kemerli kısa ceket','Nar Moda','takim','k','ust',22000,'Saha çalışmasına şık çözüm.','[{"ad": "Koyu kahve", "t": "#3c2820", "k": "t_k6"}]'::jsonb,false,false,false,false,false,false,38),
  ('k7','Kuşaklı triko','Triko Evi','ust','k','ust',13500,'Şal yakalı, belden bağlamalı.','[{"ad": "Bej", "t": "#a49a88", "k": "t_k7"}]'::jsonb,false,false,false,false,false,false,39),
  ('k8','Uzun hırka','Triko Evi','ust','k','ust',12900,'Kolyesi üstünde, gömleğiyle.','[{"ad": "Yosun", "t": "#6f6248", "k": "t_k8"}]'::jsonb,true,false,false,false,false,false,40),
  ('k9','Gömlekli triko','Triko Evi','ust','k','ust',11800,'Tek parça, iki kat görünüm.','[{"ad": "Açık gri", "t": "#cfd4d0", "k": "t_k9"}]'::jsonb,true,true,false,false,false,false,41),
  ('k10','Saten gömlek','Körfez Gömlek','ust','k','ust',8600,'Dökümlü, büzgülü ön.','[{"ad": "Lavanta", "t": "#5b68a5", "k": "t_k10a"}, {"ad": "Zümrüt", "t": "#1c7a5c", "k": "t_k10b"}]'::jsonb,false,false,false,false,false,false,42),
  ('k11','Kıvrık kollu gömlek','Körfez Gömlek','ust','k','ust',6500,'Cepli, belden oturan kesim.','[{"ad": "Beyaz", "t": "#ececef", "k": "t_k12"}, {"ad": "Gül pembesi", "t": "#d0708a", "k": "t_k11"}, {"ad": "Buz mavisi", "t": "#9db9d6", "k": "t_k11b"}]'::jsonb,false,false,false,false,false,false,43),
  ('k13','Şal yaka yelek','Nar Moda','ust','k','ust',9800,'Kısa kollu bluzuyla birlikte.','[{"ad": "Gri", "t": "#6a6a66", "k": "t_k13"}]'::jsonb,false,false,false,false,false,false,44),
  ('k14','Kemerli triko elbise','Triko Evi','elbise','k','ust',24500,'Pilili etek, geniş kemer ve uzun çizmesiyle hazır takım.','[{"ad": "Kahve", "t": "#3d2a20", "k": "t_k14"}]'::jsonb,false,false,false,false,false,true,45),
  ('k15','Basic tişört','Körfez Gömlek','ust','k','ust',3400,'Yumuşak pamuk.','[{"ad": "Nane yeşili", "t": "#8fce9c", "k": "t_k15"}]'::jsonb,false,false,false,false,false,false,46),
  ('k16','Kapüşonlu deri mont','Kaşif Deri','dis','k','ust',29500,'Yumuşak deri, beli lastikli.','[{"ad": "Kahve", "t": "#6b3b26", "k": "t_k16"}]'::jsonb,false,false,false,false,false,false,47),
  ('ka1','Kumaş pantolon','Nar Moda','alt','k','alt',8800,'Düz paça, ince kemerli.','[{"ad": "Siyah", "t": "#2a2a2c", "k": "a_k1a"}, {"ad": "Lacivert", "t": "#1b2540", "k": "a_k1b"}]'::jsonb,true,false,false,false,false,false,48),
  ('ka2','Kemerli kot','Körfez Gömlek','alt','k','alt',7900,'Geniş deri kemeriyle.','[{"ad": "Petrol mavisi", "t": "#3f7390", "k": "a_k2"}]'::jsonb,false,false,false,false,false,false,49),
  ('ka3','Açık kot pantolon','Körfez Gömlek','alt','k','alt',6900,'Düz kesim, rahat bel.','[{"ad": "Açık mavi", "t": "#6f97b8", "k": "a_k3"}]'::jsonb,false,false,false,false,false,false,50),
  ('ka4','Kalem etek','Nar Moda','alt','k','alt',8200,'Diz altı. Vizon ceketle takım olur.','[{"ad": "Vizon", "t": "#75604f", "k": "a_k4"}]'::jsonb,false,false,false,false,true,false,51),
  ('ka5','Siyah etek ve çizme','Nar Moda','alt','k','alt',14900,'Dar etek, diz altı çizmesiyle birlikte.','[{"ad": "Siyah", "t": "#232325", "k": "a_k5"}]'::jsonb,false,false,false,false,true,false,52),
  ('ka6','Kot etek','Körfez Gömlek','alt','k','alt',6800,'Diz üstü, koyu kot.','[{"ad": "Koyu kot", "t": "#3c5468", "k": "a_k6"}]'::jsonb,false,false,false,false,true,false,53),
  ('ks1','Burnu açık topuklu','Usta Kundura','ayak','k','ayak',14500,'Vizon deri, orta topuk.','[{"ad": "Vizon", "t": "#8a7868", "k": "s_k1"}]'::jsonb,false,false,false,false,false,false,54),
  ('ks2','Siyah stiletto','Usta Kundura','ayak','k','ayak',16500,'İnce topuk, sivri burun.','[{"ad": "Siyah", "t": "#26262a", "k": "s_k2"}]'::jsonb,false,false,false,false,false,false,55),
  ('ks3','Bilekte bot','Usta Kundura','ayak','k','ayak',12900,'Uzun Genel Kurul günlerine dayanır.','[{"ad": "Siyah", "t": "#2d2c2c", "k": "s_k3"}]'::jsonb,true,false,false,false,false,false,56),
  ('ks4','Deri babet','Usta Kundura','ayak','k','ayak',9200,'Topuksuz, gün boyu rahat.','[{"ad": "Koyu gri", "t": "#3a3a3d", "k": "s_k4"}]'::jsonb,false,false,false,false,false,false,57),
  ('kes','Saten başörtüsü','İpek Yolu','aks','k','ortu',5900,'Omuzdan dökümlü bağlama. Krem renk her oyuncuya ücretsiz.','[{"ad": "Krem", "t": "#e6d9c0", "k": "h_k1o1"}, {"ad": "Lacivert", "t": "#4b5b86", "k": "h_k1o2"}, {"ad": "Gül kurusu", "t": "#c18f8f", "k": "h_k1o3"}, {"ad": "Siyah", "t": "#1f1f22", "k": "h_k1o4"}, {"ad": "Zümrüt", "t": "#2f7d5f", "k": "h_k1o5"}, {"ad": "Vizon", "t": "#9a7d66", "k": "h_k1o6"}]'::jsonb,true,false,false,false,false,false,58),
  ('kin','İnci kolye','Nar Mücevher','aks','k','kolye',34000,'Tek sıra, eşit boy. Açık yakada görünür.','[{"ad": "Beyaz inci", "t": "#ede2d4", "k": "n_inci"}]'::jsonb,false,false,false,false,false,false,59),
  ('k20','Uzun tunik','Nar Moda','ust','k','ust',14500,'Diz altı boy, uzun kol, yandan yırtmaçlı. Başörtüsüyle birlikte giyilir.','[{"ad": "Füme", "t": "#2b2d36", "k": "t_k20e"}, {"ad": "Lacivert", "t": "#2c468c", "k": "t_k20b"}, {"ad": "Vişne", "t": "#8f2740", "k": "t_k20c"}, {"ad": "Pudra", "t": "#cf8f98", "k": "t_k20d"}, {"ad": "Haki", "t": "#83702b", "k": "t_k20a"}]'::jsonb,true,false,false,true,false,true,60),
  ('ka7','Uzun etek','Nar Moda','alt','k','alt',9800,'Ayak bileğine kadar, dökümlü. Blazer, triko ve hırkayla takım olur.','[{"ad": "Siyah", "t": "#1c1c1f", "k": "a_k21a"}, {"ad": "Lacivert", "t": "#1a2444", "k": "a_k21b"}, {"ad": "Bordo", "t": "#4a1a26", "k": "a_k21c"}, {"ad": "Koyu vizon", "t": "#5a4838", "k": "a_k21d"}, {"ad": "Vizon", "t": "#7a6a55", "k": "a_k21e"}]'::jsonb,true,false,true,false,false,true,61),
  ('ks5','Kapalı deri ayakkabı','Usta Kundura','ayak','k','ayak',8900,'Bağcıklı, düz taban. Ayağı tam kapatır.','[{"ad": "Siyah", "t": "#2c2d30", "k": "s_k7"}]'::jsonb,true,false,false,false,false,false,62),
  ('g1e','Metal çerçeve','Berrak Optik','gozluk','e','gozluk',6200,'İnce altın tel, hafif cam.','[{"ad": "Altın", "t": "#c9a765", "k": "g_e_metal"}]'::jsonb,true,false,false,false,false,false,63),
  ('g2e','Kemik çerçeve','Berrak Optik','gozluk','e','gozluk',6800,'Kalın siyah çerçeve.','[{"ad": "Siyah", "t": "#1c1b1a", "k": "g_e_kemik"}]'::jsonb,true,false,false,false,false,false,64),
  ('g3e','Güneş gözlüğü','Berrak Optik','gozluk','e','gozluk',11200,'Açık hava mitinglerinde göz kırpmadan.','[{"ad": "Siyah", "t": "#111114", "k": "g_e_gunes"}]'::jsonb,true,false,false,false,false,true,65),
  ('g1k','Metal çerçeve','Berrak Optik','gozluk','k','gozluk',6200,'İnce altın tel, hafif cam.','[{"ad": "Altın", "t": "#c9a765", "k": "g_k_metal"}]'::jsonb,true,false,false,false,false,false,68),
  ('g2k','Kemik çerçeve','Berrak Optik','gozluk','k','gozluk',6800,'Kalın siyah çerçeve.','[{"ad": "Siyah", "t": "#1c1b1a", "k": "g_k_kemik"}]'::jsonb,true,false,false,false,false,false,69),
  ('g3k','Güneş gözlüğü','Berrak Optik','gozluk','k','gozluk',11200,'Açık hava mitinglerinde göz kırpmadan.','[{"ad": "Siyah", "t": "#111114", "k": "g_k_gunes"}]'::jsonb,true,false,false,false,false,true,70)
on conflict (kod) do update set ad=excluded.ad, marka=excluded.marka, kat=excluded.kat, cins=excluded.cins, yuva=excluded.yuva, aciklama=excluded.aciklama, renkler=excluded.renkler,
  kap=excluded.kap, kisa=excluded.kisa, uzun=excluded.uzun, yalniz=excluded.yalniz, etek=excluded.etek, sira=excluded.sira;   -- fiyat ve satışta olma bilgisi yöneticinin değiştirdiği gibi kalır
insert into oyun.krk_oda_urun(kod,ad,yer,fiyat,aciklama,ucretsiz,yeni,sira) values
  ('duvar_krem','Krem duvar, ceviz lambri','duvar',0,'Her odaya yakışan sade başlangıç.',true,false,1),
  ('duvar_lacivert','Lacivert duvar, beyaz lambri','duvar',18500,'Serin ve ciddi. Beyaz ahşapla aydınlık kalır.',false,true,2),
  ('duvar_zumrut','Zümrüt duvar, koyu ahşap','duvar',19500,'Eski konakların yeşili.',false,false,3),
  ('duvar_ceviz','Baştan başa ceviz kaplama','duvar',46000,'Tavana kadar ahşap. Odanın havasını tek başına değiştirir.',false,true,4),
  ('perde_bordo','Bordo perde','perde',0,'Ağır dokuma, tok renk.',true,false,5),
  ('perde_lacivert','Lacivert perde','perde',8500,'Işığı yumuşatır.',false,false,6),
  ('perde_krem','Krem perde','perde',8500,'Odayı ferahlatır.',false,false,7),
  ('sol_kitaplik','Ceviz kitaplık','sol',29500,'Kanun külliyatı ve ciltli takımlarla dolu gelir.',false,true,8),
  ('sol_vitrin','Işıklı vitrin','sol',42000,'Kupalar, plaketler ve porselenler için. Kendi ışığı var.',false,true,9),
  ('sol_harita','Türkiye haritası','sol',16500,'81 il, tek bakışta. Ahşap çerçeveli.',false,false,10),
  ('sol_deniz','Tablo: Akşam denizi','sol',13500,'Yağlı boya. Altın çerçeveli.',false,false,11),
  ('sol_bozkir','Tablo: Bozkır yazı','sol',12500,'Başak tarlaları ve selviler. Koyu ahşap çerçeveli.',false,false,12),
  ('koltuk_siyah','Siyah deri koltuk','koltuk',0,'Çalışma odasının demirbaşı.',true,false,13),
  ('koltuk_taba','Taba deri koltuk','koltuk',24500,'Zamanla güzelleşen deri.',false,false,14),
  ('koltuk_bordo','Kapitone makam koltuğu','koltuk',38500,'Bordo deri, pirinç çiviler, ceviz tepelik.',false,true,15),
  ('masa_mese','Meşe çalışma masası','masa',0,'Sağlam ve sade.',true,false,16),
  ('masa_ceviz','Ceviz makam masası','masa',34500,'Pirinç bantlı, geniş tablalı.',false,false,17),
  ('masa_siyah','Siyah lake masa','masa',44000,'Ayna gibi parlak, altın çizgili.',false,false,18),
  ('masa_mermer','Mermer tablalı masa','masa',68000,'Beyaz mermer, ceviz gövde. Koleksiyonun en ağır parçası.',false,true,19),
  ('bayrak_tek','Tek direk','bayrak',0,'Pirinç alemli kırmızı flama.',true,false,20),
  ('bayrak_cift','Çift direk','bayrak',9800,'Kırmızı ve beyaz flama yan yana.',false,false,21),
  ('yer_bitki','Salon bitkisi','yer',7200,'Beyaz saksıda, geniş yapraklı.',false,false,22),
  ('yer_kure','Ayaklı antika küre','yer',26500,'Pirinç halkalı, ahşap ayaklı.',false,true,23),
  ('ust_kalem','Kalem takımı','masa_sag',0,'Üç dolma kalem, siyah kalemlik.',true,false,24),
  ('ust_abajur','Pirinç abajur','masa_sag',8900,'Akşam çalışmalarının sıcak ışığı.',false,false,25),
  ('ust_kure','Masa küresi','masa_sag',7800,'Lacivert ve altın, pirinç meridyenli.',false,false,26),
  ('ust_cicek','Vazoda çiçek','masa_sol',3600,'Kırmızı ve beyaz, cam vazoda.',false,false,27),
  ('ust_telefon','Nostaljik telefon','masa_sol',9500,'Çevirmeli, siyah bakalit.',false,false,28),
  ('ust_cerceve','Gümüş çerçeveli fotoğraf','masa_sol',4200,'Aile fotoğrafın hep yanında.',false,false,29),
  ('ust_saat','Ahşap masa saati','masa_orta',8200,'Randevuya geç kalınmaz.',false,false,30),
  ('ust_satranc','Satranç takımı','masa_orta',14500,'Yarım kalmış bir oyunla gelir.',false,true,31),
  ('ust_dosya','İmza dosyası','masa_on',0,'Deri dosya, üstünde kalemi.',true,false,32),
  ('ust_cay','İnce belli çay','masa_on',1800,'Misafire ilk ikram.',false,false,33),
  ('ust_pirinc','Pirinç isimlik','isimlik',5400,'Adın üstüne işlenir.',false,false,34),
  ('ust_kristal','Kristal isimlik','isimlik',11500,'Pirinç tabanlı kristal. Adın üstüne işlenir.',false,true,35)
on conflict (kod) do update set ad=excluded.ad, yer=excluded.yer, aciklama=excluded.aciklama, ucretsiz=excluded.ucretsiz, sira=excluded.sira;

--#ISLEVLER
-- Görünüş kilidi: oyuncu hiçbir yoldan değiştiremez. Yönetim: select set_config('oyun.krk_duzelt','evet',true); update oyun.krk …
create or replace function oyun.krk_kilit() returns trigger language plpgsql set search_path = '' as $f$
begin
  if coalesce(current_setting('oyun.krk_duzelt', true), '') <> 'evet' then
    raise exception 'Cinsiyet ve görünüş bir kez seçilir, sonra değiştirilemez.';
  end if;
  return new;
end $f$;
drop trigger if exists krk_kilit on oyun.krk;
create trigger krk_kilit before update on oyun.krk for each row execute function oyun.krk_kilit();

create or replace function oyun.krk_kod(k oyun.krk, g jsonb) returns text language sql immutable set search_path = '' as $f$
  select 'K1~' || k.yuz || '~' || k.ten || '~' || k.sac || '~' || k.sac_renk || '~' || k.sakal || '~' ||
    (select string_agg(coalesce((g -> y ->> 0) || '.' || (g -> y ->> 1), ''), '~' order by n)
       from unnest(array['ust','alt','ayak','gozluk','kravat','ortu','kolye','canta']) with ordinality z(y, n))
$f$;
-- Kombin denetimi: null = giyilebilir, metin = neden giyilemez.
create or replace function oyun.krk_denetle(u uuid, p_cins text, g jsonb) returns text language plpgsql stable set search_path = '' as $f$
declare y text; v jsonb; x oyun.krk_urun; ust oyun.krk_urun; alt oyun.krk_urun; ayak oyun.krk_urun; ortulu boolean;
begin
  if g is null or jsonb_typeof(g) <> 'object' then return 'Kombin okunamadı.'; end if;
  ortulu := g ? 'ortu';
  for y, v in select key, value from jsonb_each(g) loop
    if jsonb_typeof(v) <> 'array' or jsonb_array_length(v) <> 2 or (v ->> 1) !~ '^[0-9]$' then return 'Kombin okunamadı.'; end if;
    select * into x from oyun.krk_urun where kod = v ->> 0;
    if x.kod is null or x.yuva <> y or x.cins <> p_cins or (v ->> 1)::int >= jsonb_array_length(x.renkler) then return 'Kombinde bu karaktere uymayan bir parça var.'; end if;
    if not exists (select 1 from oyun.krk_dolap d where d.user_id = u and d.urun = x.kod and d.renk = (v ->> 1)::int) then return format('%s dolabında yok.', x.ad); end if;
    if ortulu and not x.kap then return format('%s başörtüsüyle giyilmez.', x.ad); end if;
    if y = 'ust' then ust := x; elsif y = 'alt' then alt := x; elsif y = 'ayak' then ayak := x; end if;
  end loop;
  if ust.kod is null or alt.kod is null or ayak.kod is null then return 'Üst, alt ve ayakkabı seçili olmalı.'; end if;
  if ust.yalniz and not ortulu then return format('%s başörtüsüyle birlikte giyilir.', ust.ad); end if;
  if ortulu and ust.kisa and not alt.uzun then return format('%s başörtüsüyle uzun etek üstüne giyilir.', ust.ad); end if;
  if g ? 'kravat' and ust.kod <> 'e1' then return 'Kravat klasik takım ceketiyle takılır.'; end if;
  return null;
end $f$;
create or replace function oyun.krk_acik() returns void language plpgsql stable set search_path = '' as $f$
begin if not (select acik from oyun.krk_ayar where id) then raise exception 'Karakter bölümü şu an bakımda. Birazdan yeniden dene.'; end if; end $f$;
create or replace function oyun.krk_zorunlu(u uuid) returns oyun.krk language plpgsql stable set search_path = '' as $f$
declare k oyun.krk; begin
  perform oyun.krk_acik(); select * into k from oyun.krk where user_id = u;
  if k.user_id is null then raise exception 'Önce karakterini oluştur.'; end if; return k; end $f$;
create or replace function oyun.krk_ozet(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('acik', a.acik, 'karakter', case when k.user_id is not null then jsonb_build_object('cins', k.cins, 'yuz', k.yuz, 'ten', k.ten, 'sac', k.sac, 'sac_renk', k.sac_renk, 'sakal', k.sakal) end,
    'giy', g.giy, 'kod', g.kod, 'para', coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0),
    'dolap', coalesce((select jsonb_agg(jsonb_build_array(d.urun, d.renk) order by d.alinma desc, d.urun) from oyun.krk_dolap d where d.user_id = u), '[]'::jsonb),
    'kombin', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'giy', x.giy) order by x.id desc) from oyun.krk_kombin x where x.user_id = u), '[]'::jsonb),
    'oda', o.yerlesim, 'foto_kapali', coalesce(o.foto_kapali, false),
    'esya', coalesce((select jsonb_agg(e.urun order by e.alinma desc, e.urun) from oyun.krk_oda_esya e where e.user_id = u), '[]'::jsonb),
    'istek', (select count(*) from oyun.krk_foto f where f.sahip = u and f.durum = 'bekliyor' and f.istek > oyun.simdi() - make_interval(hours => a.foto_istek_saat)),
    'katalog', (select md5(string_agg(z, '' order by z)) from (select kod || fiyat || aktif || renkler::text || ad z from oyun.krk_urun union all select kod || fiyat || aktif || ad from oyun.krk_oda_urun) q))
  from oyun.krk_ayar a left join oyun.krk k on k.user_id = u left join oyun.krk_giyim g on g.user_id = u left join oyun.krk_oda o on o.user_id = u where a.id
$f$;
create or replace function public.krk_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin return oyun.krk_ozet(p.id); end $f$;
create or replace function public.krk_katalog() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin
  return jsonb_build_object('surum', oyun.krk_ozet(p.id) ->> 'katalog',
    'yuz', (select jsonb_agg(jsonb_build_object('kod', kod, 'cins', cins, 'yas', yas, 'sac', saclar) order by sira, kod) from oyun.krk_yuz where aktif),
    'urun', (select jsonb_agg(jsonb_build_object('id', kod, 'ad', ad, 'm', marka, 'kat', kat, 'c', cins, 'yuva', yuva, 'f', fiyat, 'ac', aciklama, 'r', renkler, 'aktif', aktif) ||
        jsonb_strip_nulls(jsonb_build_object('kap', nullif(kap, false), 'kisa', nullif(kisa, false), 'uzun', nullif(uzun, false), 'yalniz', nullif(yalniz, false), 'etek', nullif(etek, false), 'yeni', nullif(yeni, false))) order by sira) from oyun.krk_urun),
    'oda', (select jsonb_agg(jsonb_build_object('id', kod, 'ad', ad, 'yer', yer, 'f', fiyat, 'ac', aciklama, 'ucretsiz', ucretsiz, 'yeni', yeni, 'aktif', aktif) order by sira) from oyun.krk_oda_urun));
end $f$;
-- Bir kez çağrılır: cinsiyet + görünüş kalıcı olarak yazılır, başlangıç dolabı ve odası verilir.
create or replace function public.krk_olustur(p_yuz text, p_ten int, p_sac text, p_sac_renk int, p_sakal text default '') returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y oyun.krk_yuz; k oyun.krk; g jsonb;
begin
  perform oyun.krk_acik();
  if exists (select 1 from oyun.krk where user_id = p.id) then raise exception 'Karakterini daha önce oluşturdun. Cinsiyet ve görünüş değiştirilemez.'; end if;
  select * into y from oyun.krk_yuz where kod = p_yuz and aktif;
  if y.kod is null then raise exception 'Bir yüz seç.'; end if;
  if p_ten is null or p_ten not between 0 and 5 then raise exception 'Ten rengini seç.'; end if;
  if p_sac is null or not (p_sac = any (y.saclar)) then raise exception 'Saç modelini seç.'; end if;
  if p_sac_renk is null or p_sac_renk not between 0 and 9 then raise exception 'Saç rengini seç.'; end if;
  if y.cins = 'k' and coalesce(p_sakal, '') <> '' or coalesce(p_sakal, '') not in ('','kirli','kisa','gur','biyik','pos','keci') then raise exception 'Sakal seçimi geçersiz.'; end if;
  insert into oyun.krk(user_id, cins, yuz, ten, sac, sac_renk, sakal, olusturma) values (p.id, y.cins, y.kod, p_ten, p_sac, p_sac_renk, coalesce(p_sakal, ''), t)
    on conflict (user_id) do nothing returning * into k;
  if k.user_id is null then raise exception 'Karakterini daha önce oluşturdun. Cinsiyet ve görünüş değiştirilemez.'; end if;
  insert into oyun.krk_dolap(user_id, urun, renk, alinma)
    select p.id, x, 0, t from unnest(case when k.cins = 'e' then array['e7','ea1','es1'] else array['k11','ka1','ks4','kes','k20','ks5'] end) x;
  g := case when k.cins = 'e' then '{"ust":["e7",0],"alt":["ea1",0],"ayak":["es1",0]}'::jsonb else '{"ust":["k11",0],"alt":["ka1",0],"ayak":["ks4",0]}'::jsonb end;
  insert into oyun.krk_giyim(user_id, giy, kod, guncelleme) values (p.id, g, oyun.krk_kod(k, g), t);
  insert into oyun.krk_oda_esya(user_id, urun, alinma) select p.id, kod, t from oyun.krk_oda_urun where ucretsiz;
  insert into oyun.krk_oda(user_id, yerlesim, guncelleme) values (p.id, (select jsonb_object_agg(yer, kod) from oyun.krk_oda_urun where ucretsiz), t);
  -- "Portreni seç" rehber adımı ve eski uygulama sürümleri için
  insert into oyun.oyuncu_kimlik(user_id, avatar, guncelleme) values (p.id, '1-1-0-0-0-0', t)
    on conflict (user_id) do update set avatar = coalesce(oyun.oyuncu_kimlik.avatar, excluded.avatar);
  return oyun.krk_ozet(p.id);
end $f$;
-- Alışveriş (kıyafet ve oda). p_toplam: oyuncunun ekranda gördüğü tutar; fiyat bu arada değiştiyse satın alma yapılmaz.
create or replace function public.krk_satin_al(p_kiyafet jsonb, p_oda text[], p_toplam numeric) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.krk := oyun.krk_zorunlu(p.id); v_kt numeric := 0; v_ot numeric := 0; v_ks int := 0; v_os int := 0; ist int; bulunan int; m text;
begin
  perform 1 from oyun.krk where user_id = p.id for update;
  if p_kiyafet is not null and jsonb_typeof(p_kiyafet) = 'array' and jsonb_array_length(p_kiyafet) > 0 then
    ist := jsonb_array_length(p_kiyafet); if ist > 30 then raise exception 'Bir seferde en çok 30 parça alabilirsin.'; end if;
    select count(*), coalesce(sum(u.fiyat), 0) into bulunan, v_kt from (select distinct x ->> 0 kod, x ->> 1 renk from jsonb_array_elements(p_kiyafet) x) s
      join oyun.krk_urun u on u.kod = s.kod and u.aktif and u.cins = k.cins and s.renk ~ '^[0-9]$' and s.renk::int < jsonb_array_length(u.renkler);
    if bulunan <> ist then raise exception 'Sepetinde artık satılmayan bir parça var. Sepetini yenile.'; end if;
    if exists (select 1 from jsonb_array_elements(p_kiyafet) x join oyun.krk_dolap d on d.user_id = p.id and d.urun = x ->> 0 and d.renk = (x ->> 1)::int) then raise exception 'Sepetinde zaten dolabında olan bir parça var.'; end if;
    insert into oyun.krk_dolap(user_id, urun, renk, fiyat, alinma) select p.id, u.kod, (x ->> 1)::int, u.fiyat, t from jsonb_array_elements(p_kiyafet) x join oyun.krk_urun u on u.kod = x ->> 0;
    v_ks := ist;
  end if;
  if coalesce(array_length(p_oda, 1), 0) > 0 then
    ist := array_length(p_oda, 1); if ist > 30 then raise exception 'Bir seferde en çok 30 parça alabilirsin.'; end if;
    select count(*), coalesce(sum(o.fiyat), 0) into bulunan, v_ot from (select distinct unnest(p_oda) kod) s join oyun.krk_oda_urun o on o.kod = s.kod and o.aktif;
    if bulunan <> ist then raise exception 'Sepetinde artık satılmayan bir eşya var. Sepetini yenile.'; end if;
    if exists (select 1 from oyun.krk_oda_esya e where e.user_id = p.id and e.urun = any (p_oda)) then raise exception 'Sepetinde zaten senin olan bir eşya var.'; end if;
    insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) select p.id, o.kod, o.fiyat, t from oyun.krk_oda_urun o where o.kod = any (p_oda);
    v_os := ist;
  end if;
  if v_ks + v_os = 0 then raise exception 'Sepetin boş.'; end if;
  if p_toplam is distinct from v_kt + v_ot then raise exception 'Fiyatlar güncellendi. Sepetini yeniden aç; yeni toplam % ₺.', oyun.tl(v_kt + v_ot); end if;
  m := concat_ws(' ve ', case when v_ks > 0 then v_ks || ' kıyafet' end, case when v_os > 0 then v_os || ' oda eşyası' end);
  if v_kt + v_ot > 0 then perform oyun.para_islem(p.id, -(v_kt + v_ot), 'alisveris', 'Giyin Kuşan alışverişi: ' || m, t); end if;
  return oyun.krk_ozet(p.id);
end $f$;
create or replace function public.krk_giy(p_giy jsonb) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); h text; v text;
begin
  h := oyun.krk_denetle(p.id, k.cins, p_giy); if h is not null then raise exception '%', h; end if;
  v := oyun.krk_kod(k, p_giy);
  update oyun.krk_giyim set giy = p_giy, kod = v, guncelleme = oyun.simdi() where user_id = p.id;
  return jsonb_build_object('giy', p_giy, 'kod', v);
end $f$;
create or replace function public.krk_kombin(p_giy jsonb default null, p_sil bigint default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); h text;
begin
  if p_sil is not null then delete from oyun.krk_kombin where id = p_sil and user_id = p.id; end if;
  if p_giy is not null then
    h := oyun.krk_denetle(p.id, k.cins, p_giy); if h is not null then raise exception '%', h; end if;
    if exists (select 1 from oyun.krk_kombin where user_id = p.id and giy = p_giy) then raise exception 'Bu kombin zaten kayıtlı.'; end if;
    insert into oyun.krk_kombin(user_id, giy, olusturma) values (p.id, p_giy, oyun.simdi());
    delete from oyun.krk_kombin where user_id = p.id and id not in (select id from oyun.krk_kombin where user_id = p.id order by id desc limit (select kombin_sinir from oyun.krk_ayar where id));
  end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'giy', x.giy) order by x.id desc), '[]'::jsonb) from oyun.krk_kombin x where x.user_id = p.id);
end $f$;
create or replace function public.krk_oda(p_yerlesim jsonb) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); y text; v text;
begin
  if p_yerlesim is null or jsonb_typeof(p_yerlesim) <> 'object' or (select count(*) from jsonb_object_keys(p_yerlesim)) > 12 then raise exception 'Oda düzeni okunamadı.'; end if;
  for y, v in select key, value from jsonb_each_text(p_yerlesim) loop
    if not exists (select 1 from oyun.krk_oda_urun o join oyun.krk_oda_esya e on e.urun = o.kod and e.user_id = p.id where o.kod = v and o.yer = y) then raise exception 'Bu eşya sende yok ya da buraya konmaz.'; end if;
  end loop;
  if not (p_yerlesim ?& array['duvar','perde','koltuk','masa']) then raise exception 'Duvar, perde, koltuk ve masa boş kalamaz.'; end if;
  update oyun.krk_oda set yerlesim = p_yerlesim, guncelleme = oyun.simdi() where user_id = p.id;
  return p_yerlesim;
end $f$;
-- ------------------------------------------------------------------ makam ziyareti
create or replace function oyun.krk_foto_json(f oyun.krk_foto) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', f.id, 'zaman', coalesce(f.yanit, f.istek), 'kare', f.kare, 'sahip', oyun.gr_kisi(f.sahip), 'konuk', oyun.gr_kisi(f.konuk))
$f$;
create or replace function public.krk_makam(p_kad text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi(); a oyun.krk_ayar; k oyun.krk; benim boolean; o oyun.krk_oda; d text; v_id bigint;
begin
  perform oyun.krk_acik(); select * into a from oyun.krk_ayar where id;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  select * into k from oyun.krk where user_id = h.id; benim := exists (select 1 from oyun.krk where user_id = p.id);
  if k.user_id is null then return jsonb_build_object('kisi', oyun.gr_kisi(h.id), 'kod', null, 'foto', 'karakteri_yok', 'ben', h.id = p.id); end if;
  select * into o from oyun.krk_oda where user_id = h.id;
  if h.id <> p.id and benim and not oyun.engelli(h.id, p.id) and not oyun.engelli(p.id, h.id) then
    insert into oyun.krk_ziyaret(sahip, konuk, zaman) values (h.id, p.id, t)
      on conflict (sahip, konuk) do update set zaman = excluded.zaman, sayi = oyun.krk_ziyaret.sayi + 1 where oyun.krk_ziyaret.zaman < excluded.zaman - interval '1 hour';
  end if;
  select f.id into v_id from oyun.krk_foto f where f.sahip = h.id and f.konuk = p.id and f.durum = 'bekliyor' and f.istek > t - make_interval(hours => a.foto_istek_saat);
  d := case when h.id = p.id then 'ben' when not benim then 'karakterim_yok' when oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then 'engel' when v_id is not null then 'bekliyor' when o.foto_kapali then 'kapali'
    when exists (select 1 from oyun.krk_foto f where f.sahip = h.id and f.konuk = p.id and f.istek > t - interval '24 hours') then 'bugun' else 'olur' end;
  return jsonb_build_object('kisi', oyun.gr_kisi(h.id), 'kod', (select g.kod from oyun.krk_giyim g where g.user_id = h.id), 'oda', o.yerlesim, 'ben', h.id = p.id, 'foto', d,
    'album', (select count(*) from oyun.krk_album b join oyun.krk_foto f on f.id = b.foto_id where b.user_id = h.id and not f.gizli),
    'ziyaretci', (select count(*) from oyun.krk_ziyaret z where z.sahip = h.id),
    'son', coalesce((select jsonb_agg(jsonb_build_object('kisi', oyun.gr_kisi(q.konuk), 'zaman', q.zaman) order by q.zaman desc) from (select z.konuk, z.zaman from oyun.krk_ziyaret z join oyun.profiller x on x.id = z.konuk and not coalesce(x.yasakli, false) where z.sahip = h.id order by z.zaman desc limit 12) q), '[]'::jsonb));
end $f$;
create or replace function public.krk_foto_iste(p_kad text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi(); a oyun.krk_ayar; k oyun.krk := oyun.krk_zorunlu(p.id);
begin
  select * into a from oyun.krk_ayar where id;
  if h.id = p.id then raise exception 'Kendi makamında fotoğraf için bir ziyaretçi gerekir.'; end if;
  if coalesce(h.yasakli, false) or not exists (select 1 from oyun.krk where user_id = h.id) then raise exception 'Bu oyuncu henüz karakterini oluşturmadı.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.krk_oda where user_id = h.id and foto_kapali) then raise exception 'Bu oyuncu şu an fotoğraf isteği almıyor.'; end if;
  perform 1 from oyun.krk where user_id = p.id for update;
  if exists (select 1 from oyun.krk_foto f where f.sahip = h.id and f.konuk = p.id and f.istek > t - interval '24 hours') then raise exception 'Bu oyuncudan son 24 saatte fotoğraf istedin. Yarın yeniden isteyebilirsin.'; end if;
  if (select count(*) from oyun.krk_foto f where f.konuk = p.id and f.istek > t - interval '24 hours') >= a.foto_gunluk then raise exception 'Bir günde en çok % fotoğraf isteği gönderebilirsin.', a.foto_gunluk; end if;
  if (select count(*) from oyun.krk_foto f where f.sahip = h.id and f.durum = 'bekliyor' and f.istek > t - make_interval(hours => a.foto_istek_saat)) >= a.foto_bekleyen then raise exception 'Bu oyuncunun bekleyen isteği çok. Daha sonra dene.'; end if;
  delete from oyun.krk_foto where sahip = h.id and konuk = p.id and durum = 'bekliyor';   -- süresi dolmuş eski istek
  insert into oyun.krk_foto(sahip, konuk, istek) values (h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s makamını ziyaret etti ve seninle fotoğraf çektirmek istiyor. Hesabım › Makam odam bölümünden yanıtla.', oyun.gorunen_ad(p.id)), t);
  return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.krk_foto_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); f oyun.krk_foto; a oyun.krk_ayar;
begin
  perform oyun.krk_acik(); select * into a from oyun.krk_ayar where id;
  select * into f from oyun.krk_foto where id = p_id and sahip = p.id for update;
  if f.id is null or f.durum <> 'bekliyor' or f.istek <= t - make_interval(hours => a.foto_istek_saat) then raise exception 'Bu istek artık geçerli değil.'; end if;
  if p_kabul then
    if oyun.engelli(f.sahip, f.konuk) or oyun.engelli(f.konuk, f.sahip) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
    -- O anki kıyafetler, oda ve unvanlar fotoğrafa işlenir; sonra değişse de fotoğraf aynı kalır.
    update oyun.krk_foto set durum = 'kabul', yanit = t, kare = jsonb_build_object('s', (select kod from oyun.krk_giyim where user_id = f.sahip), 'k', (select kod from oyun.krk_giyim where user_id = f.konuk),
      'oda', (select yerlesim from oyun.krk_oda where user_id = f.sahip), 'su', oyun.unvan(f.sahip), 'ku', oyun.unvan(f.konuk)) where id = f.id returning * into f;
    perform oyun.bildir(f.konuk, format('%s ile fotoğrafın çekildi. Hesabım › Makam odam › Albüm bölümünden yayınlayabilirsin.', oyun.gorunen_ad(p.id)), t);
    return jsonb_build_object('tamam', true, 'foto', oyun.krk_foto_json(f));
  end if;
  update oyun.krk_foto set durum = 'red', yanit = t where id = f.id;
  return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.krk_foto_ayar(p_kapali boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id);
begin update oyun.krk_oda set foto_kapali = coalesce(p_kapali, false) where user_id = p.id; return jsonb_build_object('foto_kapali', coalesce(p_kapali, false)); end $f$;
-- Kendi kutusu: bekleyen istekler + çekilmiş fotoğraflar (albümde olan ve olmayan)
create or replace function public.krk_kutu(p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); t timestamptz := oyun.simdi(); a oyun.krk_ayar;
begin
  select * into a from oyun.krk_ayar where id;
  return jsonb_build_object('foto_kapali', (select foto_kapali from oyun.krk_oda where user_id = p.id), 'album_sinir', a.album_sinir,
    'istek', case when p_once is null then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'zaman', q.istek, 'kisi', oyun.gr_kisi(q.konuk), 'kod', (select kod from oyun.krk_giyim where user_id = q.konuk)) order by q.istek desc)
        from (select f.* from oyun.krk_foto f join oyun.profiller x on x.id = f.konuk and not coalesce(x.yasakli, false) where f.sahip = p.id and f.durum = 'bekliyor' and f.istek > t - make_interval(hours => a.foto_istek_saat) order by f.istek desc limit 40) q), '[]'::jsonb) end,
    'foto', coalesce((select jsonb_agg(oyun.krk_foto_json(q) || jsonb_build_object('albumde', b.foto_id is not null, 'yazi', b.yazi, 'gizli', q.gizli) order by q.id desc)
        from (select f.* from oyun.krk_foto f where (f.sahip = p.id or f.konuk = p.id) and f.durum = 'kabul' and (p_once is null or f.id < p_once) order by f.id desc limit 24) q left join oyun.krk_album b on b.foto_id = q.id and b.user_id = p.id), '[]'::jsonb));
end $f$;
create or replace function public.krk_album(p_kad text, p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad);
begin
  perform oyun.krk_acik(); if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  return jsonb_build_object('kisi', oyun.gr_kisi(h.id), 'ben', h.id = p.id, 'mod', p.yonetici or exists (select 1 from oyun.moderatorler m where m.user_id = p.id and 'sikayet' = any (m.yetkiler)),
    'foto', coalesce((select jsonb_agg(oyun.krk_foto_json(f) || jsonb_build_object('yazi', q.yazi) order by q.foto_id desc)
      from (select b.* from oyun.krk_album b join oyun.krk_foto z on z.id = b.foto_id and not z.gizli where b.user_id = h.id and (p_once is null or b.foto_id < p_once) order by b.foto_id desc limit 24) q join oyun.krk_foto f on f.id = q.foto_id), '[]'::jsonb));
end $f$;
create or replace function public.krk_album_ekle(p_foto bigint, p_yazi text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); f oyun.krk_foto; m text; a oyun.krk_ayar;
begin
  perform oyun.krk_acik(); select * into a from oyun.krk_ayar where id;
  select * into f from oyun.krk_foto where id = p_foto and (sahip = p.id or konuk = p.id) and durum = 'kabul';
  if f.id is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  if f.gizli then raise exception 'Bu fotoğraf oyun yönetimince kaldırıldı.'; end if;
  if p.susturma_bitis > t or p.adliye_susturma_bitis > t then raise exception 'Susturman bitene kadar albümde paylaşım yapamazsın.'; end if;
  m := oyun.gr_metin(p_yazi, 140, 'Fotoğraf yazısı');
  if m is not null and oyun.kufurlu(m) then raise exception 'Yazında uygunsuz bir ifade var. Hakaret ve küfür yasaktır.'; end if;
  perform 1 from oyun.krk where user_id = p.id for update;
  if not exists (select 1 from oyun.krk_album where foto_id = f.id and user_id = p.id) and (select count(*) from oyun.krk_album where user_id = p.id) >= a.album_sinir then
    raise exception 'Albümünde en çok % fotoğraf olabilir. Birini kaldırıp yeniden dene.', a.album_sinir; end if;
  insert into oyun.krk_album(foto_id, user_id, yazi, eklenme) values (f.id, p.id, m, t) on conflict (foto_id, user_id) do update set yazi = excluded.yazi;
  return jsonb_build_object('tamam', true, 'yazi', m);
end $f$;
create or replace function public.krk_album_kaldir(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin delete from oyun.krk_album where foto_id = p_foto and user_id = p.id; return jsonb_build_object('tamam', true); end $f$;
create or replace function public.krk_foto_mod_kaldir(p_foto bigint, p_gerekce text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); f oyun.krk_foto; g text := btrim(coalesce(p_gerekce, '')); u uuid;
begin
  if char_length(g) not between 10 and 300 then raise exception 'Gerekçe 10-300 karakter olmalı (fotoğraftakiler görür).'; end if;
  update oyun.krk_foto set gizli = true, gizli_neden = g where id = p_foto and not gizli returning * into f;
  if f.id is null then raise exception 'Fotoğraf bulunamadı ya da zaten kaldırılmış.'; end if;
  foreach u in array array[f.sahip, f.konuk] loop perform oyun.bildir(u, format('Albümündeki bir fotoğraf yayından kaldırıldı. Sebep: %s İtiraz için Yönetime Yaz''ı kullan.', g), t); end loop;
  perform oyun.mod_log(p, 'album_foto_kaldir', oyun.kad(f.konuk), format('#%s · %s', f.id, left(g, 200)));
  return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.krk_biyografi(p_biyografi text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); b text := nullif(btrim(coalesce(p_biyografi, '')), '');
begin
  if char_length(b) > 5000 then raise exception 'Biyografi en fazla 5000 karakter olabilir.'; end if;
  if b is not null and oyun.kufurlu(b) then raise exception 'Biyografinde uygunsuz bir ifade var. Hakaret ve küfür yasaktır.'; end if;
  insert into oyun.oyuncu_kimlik(user_id, biyografi, guncelleme) values (p.id, b, oyun.simdi()) on conflict (user_id) do update set biyografi = excluded.biyografi, guncelleme = excluded.guncelleme;
  return jsonb_build_object('biyografi', b);
end $f$;
-- ------------------------------------------------------------------ var olan işlevlere bağlantı (yerinde yama; ikinci kez çalıştırmak zararsız)
do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    -- Portre kodu: karakteri olan oyuncuda yeni karakterin kodu döner (sohbet, liste, Kürsü … hepsi buradan okur)
    jsonb_build_array('public', 'kimlikler', $a$jsonb_build_object('avatar', k.avatar,$a$, $a$jsonb_build_object('avatar', coalesce((select /*KRK*/ g.kod from oyun.krk_giyim g where g.user_id = p.id and (select a.acik from oyun.krk_ayar a where a.id)), k.avatar),$a$),
    -- Afişte yeni karakter kullanılabilsin
    jsonb_build_array('oyun', 'afis_dogrula', $a$(v #>> '{}') !~ '^[0-9]{1,2}(-[0-9]{1,2}){5,6}$'$a$, $a$(v #>> '{}') !~ '^([0-9]{1,2}(-[0-9]{1,2}){5,6}|K1~[ek][0-9]{2}~[0-5]~[a-z]{0,12}~[0-9]~[a-z]{0,8}(~([a-z0-9]{1,10}[.][0-9])?){8})$'$a$),
    -- Hesabını silen oyuncunun karakteri, dolabı, odası ve fotoğrafları da silinir
    jsonb_build_array('public', 'hesabimi_sil', $a$if to_regclass('oyun.oyuncu_kimlik') is not null then$a$, $a$if to_regclass('oyun.krk') is not null then execute 'delete from oyun.krk where user_id = $1' using u; end if; /*KRK*/
  if to_regclass('oyun.oyuncu_kimlik') is not null then$a$)))
  loop
    select pg_get_functiondef(p.oid) into strict f from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = y ->> 0 and p.proname = y ->> 1;
    if position(y ->> 3 in f) > 0 then continue;
    elsif position(y ->> 2 in f) > 0 then execute replace(f, y ->> 2, y ->> 3);
    else raise exception 'Yama yeri bulunamadı: %', y ->> 1; end if;
  end loop;
end $yama$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'krk\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'krk%' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
