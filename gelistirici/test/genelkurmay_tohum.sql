-- Genelkurmay arayüz sınamasının oyuncuları (canlının yapı kopyasında; gerçek oyuncu verisi yok). Modül AÇIK kopyada denenir, canlıda kapalıdır.
\ir on2_tohum.sql
set session_replication_role = replica;
update oyun.uzaktan_modul_ayar set acik = true where kod = 'genelkurmay';
insert into auth.users(id, email) select gen_random_uuid(), 'g' || g || '@gmail.com' from generate_series(1, 30) g;
insert into oyun.profiller(id, kad, il_id, ad_soyad, son_gorulme, olusturma) select id, 'subay' || n, 1 + (n * 7) % 81, (array['Mert Kaya','Derya Şen','Tolga Er','Aslı Kurt','Cem Yurt','Zeynep Ak','Burak Demirci','Ece Yalın','Onur Taş','Selim Gür'])[1 + n % 10] || case when n > 10 then ' ' || chr(64 + n - 10) || '.' else '' end, now(), now() - interval '60 days' from (select id, substring(email from 2 for position('@' in email) - 2)::int n from auth.users where email like 'g%@gmail.com') q on conflict (id) do update set kad = excluded.kad, ad_soyad = excluded.ad_soyad, il_id = excluded.il_id, son_gorulme = now(), olusturma = excluded.olusturma;
insert into oyun.cuzdan(user_id, para, son_toplama, kidem) select id, 50000, now(), 100 from oyun.profiller where kad like 'subay%' on conflict do nothing;
insert into oyun.asker(user_id, rutbe, puan, giris, rutbe_at, gorev_bit) select id, case when n = 1 then 8 when n = 2 then 6 when n in (3,4) then 5 when n in (5,6,7) then 4 when n < 12 then 3 when n < 19 then 2 else 1 end, case when n = 1 then 1240 when n = 2 then 910 when n in (3,4) then 700 + n * 9 when n in (5,6,7) then 400 + n * 31 when n < 12 then 230 + n * 15 when n < 19 then 90 + n * 9 else n * 4 end, now() - interval '50 days', now() - interval '10 days', case when n = 1 then now() + interval '41 days' end from (select id, substring(kad from 6)::int n from oyun.profiller where kad like 'subay%') q where n <= 28;
insert into oyun.makamlar(user_id, tur, bas) select id, 'cb', now() - interval '20 days' from oyun.profiller where kad = 'deneme5';
insert into oyun.makamlar(user_id, tur, bakanlik, bas) select id, 'bakan', case kad when 'deneme6' then 'savunma' when 'deneme7' then 'icisleri' else 'adalet' end, now() - interval '20 days' from oyun.profiller where kad in ('deneme6', 'deneme7', 'deneme8');
insert into oyun.asker_puan(user_id, tur, puan, gun, zaman) select id, 'tatbikat', 15, current_date - 1, date_trunc('week', now()) + interval '1 hour' from oyun.profiller where kad like 'subay%';
delete from oyun.sigorta_sehir_afetleri; insert into oyun.sigorta_sehir_afetleri(gun, il_id, olay, siddet, durum, mudahale_son, hasar_zamani) values (current_date + 900, 53, 'Sel', 1, 'mudahale', now() + interval '5 hours', now() + interval '5 hours');
insert into oyun.bakanlik_kasa(kod, kasa) values ('savunma', 6) on conflict (kod) do update set kasa = 6;
insert into oyun.unvan_onbellek(user_id, unvan) select id, oyun.unvan_hesap(id) from oyun.profiller where oyun.unvan_hesap(id) is not null on conflict (user_id) do update set unvan = excluded.unvan;
insert into oyun.asker_sura(bas, bit, uyeler, kurulus) select now(), x, '{}', false from generate_series(now() - interval '60 days', now() - interval '20 days', interval '18 days') x; update oyun.asker_sura set durum = 'bitti';
update oyun.asker_ayar set emir = 'Bütün birliklere: Rize''deki sel için gönüllü subaylar afet görevine katılsın. Nöbetler aksatılmasın.', emir_at = now() - interval '3 hours';
set session_replication_role = origin;
select oyun.asker_gorev_ac('tatbikat', 'Ulusal tatbikat', null, null, 15, now() + interval '20 hours', null, now());
