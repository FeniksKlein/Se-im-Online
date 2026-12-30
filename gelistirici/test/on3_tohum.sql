-- Oyuncu önerileri 2 arayüz sınamasının oyuncuları (canlının yapı kopyasında; gerçek oyuncu verisi yok)
\ir on2_tohum.sql
set session_replication_role = replica;
insert into oyun.avukat_ruhsat(user_id, durum, ruhsat_at) select id, 'aktif', now() from oyun.profiller where kad in ('deneme6','deneme7','deneme8','deneme10','deneme11','deneme12','deneme13','deneme14');
insert into oyun.baro_uyeleri(user_id) select user_id from oyun.avukat_ruhsat on conflict do nothing;
insert into oyun.hukuk_burolari(id, ad, kurucu, sehir) overriding system value select 9001, 'Adalet Hukuk Bürosu', id, 53 from oyun.profiller where kad = 'deneme6';
insert into oyun.hukuk_buro_uyeleri(buro_id, avukat_id, durum) select 9001, user_id, 'aktif' from oyun.avukat_ruhsat;
delete from oyun.makamlar where tur = 'bakan' and bit is null; insert into oyun.makamlar(user_id, tur, bakanlik, bas) select id, 'bakan', 'ek_ad7aae55ee324d', now() - interval '5 days' from oyun.profiller where kad = 'deneme9';
insert into oyun.bakanlik_kasa(kod, kasa) select kod, 60 from oyun.bakanliklar on conflict (kod) do update set kasa = 60;
insert into oyun.il_durum(il_id, gelisim, memnuniyet, kasa) values (53, 40, 40, 9) on conflict (il_id) do update set gelisim = 40, memnuniyet = 40, kasa = 9;
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, aktif) overriding system value select 9002, 'Karadeniz Yapı', 'insaat', id, 300000, 9000000, true from oyun.profiller where kad = 'deneme2'; insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) select 9002, id, 100 from oyun.profiller where kad = 'deneme2';
delete from oyun.secimler where tur in ('bel', 'bel_on') and oy_bas > now() - interval '3 days';
insert into oyun.moderatorler(user_id, yetkiler, zaman) select id, array['sikayet'], now() from oyun.profiller where kad = 'deneme5' on conflict do nothing;
set session_replication_role = origin;
