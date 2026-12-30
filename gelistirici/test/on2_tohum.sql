-- Oyuncu önerileri arayüz sınamalarının oyuncuları (canlının yapı kopyasında; gerçek oyuncu verisi yok)
set session_replication_role = replica;
insert into auth.users(id, email) select gen_random_uuid(), 'd' || g || '@gmail.com' from generate_series(1, 14) g;
insert into oyun.profiller(id, kad, il_id, ad_soyad, son_gorulme, olusturma) select id, 'deneme' || n, 53, (array['Kerem Aydın','Selin Acar','Hakan Usta','Elif Demir','Mert Kaya','Derya Şen','Abdurrahman Büyükkaramanoğlu'])[1 + n % 7], now(), now() - interval '40 days' from (select id, substring(email from 'd(\d+)@')::int n from auth.users) q;
insert into oyun.cuzdan(user_id, para, son_toplama, kidem) select id, 2400000, now(), 600 from oyun.profiller;
insert into oyun.krk(user_id, cins, yuz, ten, sac, sac_renk, sakal, olusturma) select p.id, y.cins, y.kod, 1, (y.saclar)[1], 1, '', now() from oyun.profiller p, lateral (select * from oyun.krk_yuz where aktif order by sira limit 1) y where p.kad <> 'deneme9';
insert into oyun.krk_oda(user_id, yerlesim, guncelleme) select user_id, (select jsonb_object_agg(yer, kod) from (select distinct on (yer) yer, kod from oyun.krk_oda_urun where ucretsiz order by yer, sira) q), now() from oyun.krk;
insert into oyun.krk_oda_esya(user_id, urun, alinma) select k.user_id, o.kod, now() from oyun.krk k, oyun.krk_oda_urun o where o.ucretsiz;
insert into oyun.partiler(id, ad, kisa, renk, gb, kurucu, kapali) overriding system value select 901, 'Deneme Partisi', 'DNP', '#2a6fb0', id, id, false from oyun.profiller where kad = 'deneme1';
update oyun.profiller set parti_id = 901, parti_at = now() - interval '20 days' where kad in ('deneme1','deneme2','deneme3','deneme5');
insert into oyun.makamlar(user_id, tur, il_id, bas, parti_id) select id, case kad when 'deneme3' then 'bel' else 'mv' end, case kad when 'deneme3' then 53 else 35 end, now() - interval '20 days', 901 from oyun.profiller where kad in ('deneme1','deneme2','deneme3');
insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, bas, olusturma) select 53, 'vali', (select id from oyun.profiller where kad = 'deneme4'), (select id from oyun.profiller where kad = 'deneme1'), 'Rize Valiliğine deneme ataması', 'aktif', now(), now();
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, aktif, halka_acik) overriding system value select 9001, 'Anadolu Üretim Sanayi', 'sanayi', id, 300000, 160000, true, true from oyun.profiller where kad = 'deneme1';
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) select 9001, id, case kad when 'deneme1' then 62.523177 else 37.476823 end from oyun.profiller where kad in ('deneme1','deneme2');
insert into oyun.eko_isletmeler(sirket_id, tur, il_id, urun) values (9001, 'fabrika', 53, 'teknoloji');
with i as (insert into oyun.eko_islem_kayit(sirket_id, tur, tutar, aciklama, zaman) values (9001, 'toptanci_hali', 82800, '24 x klavye Toptancı Hali satışı (bekleyen stok, birim 3.450 ₺)', now()), (9001, 'toptanci_hali', 26307, '3 x telefon Toptancı Hali satışı (bekleyen stok, birim 8.769 ₺)', now() - interval '2 days'), (9001, 'toptanci_hali', 17280, '640 x su Toptancı Hali satışı (bekleyen stok, birim 27 ₺)', now() - interval '3 days') returning id, tutar)
  insert into oyun.eko_kar_kayit(sirket_id, tur, kaynak_id, gun, ciro, vergi, net_kar, zaman) select 9001, 'toptan', id, current_date, tutar, case tutar when 82800 then 2700 when 26307 then 858 else 0 end, case tutar when 82800 then 8100 when 26307 then 2574 else 0 end, now() from i;
insert into oyun.oyuncu_gazeteleri(id, ad, sahip, kasa, abonelik_ucret, aktif, kurulus) overriding system value select 9001, 'Deneme Postası', id, 50000, 0, true, now() from oyun.profiller where kad = 'deneme1';
insert into oyun.gazete_yazarlar(gazete_id, user_id, ucret_yazi, baslangic, aktif) select 9001, id, 1500, now(), true from oyun.profiller where kad = 'deneme2';
insert into oyun.ozel(gonderen, alici, metin, zaman) select (select id from oyun.profiller where kad = x.a), (select id from oyun.profiller where kad = x.b), x.m, now() - x.z from (values ('deneme5','deneme1','Yarınki toplantı kaçta?', interval '5 minutes'), ('deneme6','deneme1','Teşekkür ederim başkanım', interval '1 hour')) x(a, b, m, z);
insert into oyun.gk_birlesim(no, donem, tur, gun, plan_bas, plan_bit, durum, acilis) values (9999, 1, 'olagan', (now() at time zone 'Europe/Istanbul')::date, now() - interval '45 minutes', now() + interval '15 minutes', 'acik', now() - interval '45 minutes');
insert into oyun.gk_salon(id) values (1) on conflict do nothing; insert into oyun.gk_onbellek(anahtar, surum) values ('genel', 0) on conflict do nothing;
update oyun.hediye set bas = now() - interval '1 hour', bit = now() + interval '9 days';
set session_replication_role = origin;
