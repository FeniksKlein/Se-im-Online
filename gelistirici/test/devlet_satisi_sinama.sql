-- Devlet Satışı sınaması. Canlının yapı kopyasında çalışır (oyuncu verisi yok), kendini geri alır: psql -d yk -v ON_ERROR_STOP=1 -f test/devlet_satisi_sinama.sql
begin;
create temp table son(n int generated always as identity, ad text);
create function pg_temp.ok(b boolean, ad text) returns void language plpgsql as $$ begin if b is not true then raise exception 'KALDI: %', ad; end if; insert into son(ad) values (ad); end $$;
create function pg_temp.u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create function pg_temp.gir(n int) returns void language sql as $$ select set_config('request.jwt.claims', json_build_object('sub', pg_temp.u(n), 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', pg_temp.u(n)::text, true); $$;
create function pg_temp.cik() returns void language sql as $$ select set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true); $$;
create function pg_temp.hata(q text) returns text language plpgsql as $$ begin execute q; return null; exception when others then return sqlerrm; end $$;
create function pg_temp.saat(z timestamptz) returns void language sql as $$ update oyun.ayarlar set test_simdi = z where id = 1 $$;
create function pg_temp.para(n int) returns numeric language sql as $$ select para from oyun.cuzdan where user_id = pg_temp.u(n) $$;

select pg_temp.saat('2026-12-31 15:00+03');
set local session_replication_role = replica; -- tohum: kayıt tetikleri çalışmasın
insert into auth.users(id) select pg_temp.u(g) from generate_series(1, 30) g;
insert into oyun.profiller(id, kad, il_id, olusturma, yasakli, yonetici, ad_soyad) select pg_temp.u(g), 'oyuncu' || g, 34, '2026-11-22', g in (1, 2, 3, 4, 5, 6, 7), false, 'Oyuncu ' || g from generate_series(1, 30) g;
insert into oyun.cuzdan(user_id, para, kidem) select pg_temp.u(g), 5000000, 500 from generate_series(1, 30) g on conflict (user_id) do update set para = 5000000, kidem = 500;
insert into oyun.mod_kisit(hedef, kod, baslangic, bitis, gerekce) select pg_temp.u(g), 'engel', '2026-12-10', null, 'x' from generate_series(1, 6) g;
insert into oyun.mod_kisit(hedef, kod, baslangic, bitis, gerekce) values (pg_temp.u(7), 'engel', '2026-12-28', null, 'yeni engel');
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, aktif, kurulus, sonraki_kazanc, tur_hukuki, halka_acik) overriding system value values
  (901, 'Dolu Kasa Sanayi', 'sanayi', pg_temp.u(1), 500000, 900000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (902, 'Borçlu Market', 'ticaret', pg_temp.u(2), 300000, 400000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (903, 'Alıcısız Tarım', 'tarim', pg_temp.u(3), 200000, 120000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (904, 'Eksi Sanayi', 'sanayi', pg_temp.u(4), 200000, -1812, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (905, 'Dönen Medya', 'medya', pg_temp.u(5), 200000, 500000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (906, 'Bekleyen Sanayi', 'sanayi', pg_temp.u(6), 200000, 300000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (907, 'Yeni Engelli', 'sanayi', pg_temp.u(7), 200000, 300000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (908, 'Aktif Ortaklı', 'sanayi', pg_temp.u(1), 200000, 300000, true, '2026-12-01', '2027-02-01', 'ltd', false),
  (691, 'Deneme Bankası', 'banka', pg_temp.u(20), 1000000, 1000000, true, '2026-12-01', '2027-02-01', 'as', false);
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (901, pg_temp.u(1), 100), (902, pg_temp.u(2), 100), (903, pg_temp.u(3), 100), (904, pg_temp.u(4), 100), (905, pg_temp.u(5), 100), (906, pg_temp.u(6), 100), (907, pg_temp.u(7), 100),
  (908, pg_temp.u(1), 60), (908, pg_temp.u(21), 40), (691, pg_temp.u(20), 100);
insert into oyun.oyb_kredi(banka_id, borclu, anapara, saat, oran, toplam, kalan, anapara_odendi, durum, acilis, vade, taksit_sayisi) values (691, pg_temp.u(2), 100000, 720, 8, 108000, 108000, 0, 'aktif', '2026-12-10', '2027-01-10', 30);
insert into oyun.eko_ortak_gunluk_hak(sirket_id, user_id, gun, hak, cekilen) values (902, pg_temp.u(2), '2026-12-20', 5000, 1000);
insert into oyun.istihdam(sirket_id, user_id, maas, baslama, durum) values (903, pg_temp.u(25), 1000, '2026-12-02', 'aktif');
insert into oyun.oturumlar(user_id, cihaz, iz, ip, ilk, son) values (pg_temp.u(1), 'c1', 'i1', '1.1.1.1', '2026-12-05', '2026-12-09'), (pg_temp.u(11), 'c1', 'i11', '2.2.2.2', '2026-12-05', '2026-12-30'), (pg_temp.u(12), 'c12', 'i12', '3.3.3.3', '2026-12-05', '2026-12-30'), (pg_temp.u(13), 'c12', 'i13', '4.4.4.4', '2026-12-05', '2026-12-30');
insert into oyun.uzaktan_modul_ayar(kod, ad, acik) values ('devlet_satisi', 'x', false) on conflict (kod) do update set acik = false;

set local session_replication_role = origin;

-- Takip
select pg_temp.saat('2026-12-31 15:10+03'); select oyun.dvs_tick();
select pg_temp.ok((select array_agg(sirket_id order by sirket_id) from oyun.dvs_takip where sirket_id < 1000) = array[901,902,903,904,905,906,907]::bigint[], 'yalnız bütün ortakları dışarıda olan şirketler; banka ve aktif ortaklı yok');
select pg_temp.ok((select ilk from oyun.dvs_takip where sirket_id = 901) = '2026-12-10'::timestamptz, 'bekleme engel tarihinden başlar');
update oyun.dvs_takip set bekle = true where sirket_id = 906;
select pg_temp.saat('2026-12-31 20:00+03'); select oyun.dvs_tick();
select pg_temp.ok(not exists (select 1 from oyun.dvs_lot), 'modül kapalıyken satış açılmaz');
update oyun.uzaktan_modul_ayar set acik = true where kod = 'devlet_satisi';
select pg_temp.saat('2026-12-31 19:50+03'); select oyun.dvs_tick();
select pg_temp.ok(not exists (select 1 from oyun.dvs_lot), '20.00 öncesi açılmaz');
create temp table h0 as select hazine from oyun.ulke where id = 1;
select pg_temp.saat('2026-12-31 20:00+03'); select oyun.dvs_tick();
select pg_temp.ok((select array_agg(sirket_id order by sirket_id) from oyun.dvs_lot) = array[901,902,903,905]::bigint[], 'dört satış açıldı: bekletilen ve 7 günü dolmayan yok');
select pg_temp.ok(not (select aktif from oyun.sirketler where id = 904) and (select kasa from oyun.sirketler where id = 904) = 0, 'eksideki şirket doğrudan kapandı');
select pg_temp.ok((select kasa from oyun.sirketler where id = 901) = 50000 and (select alinan from oyun.dvs_takip where sirket_id = 901) = 850000, 'kasa fazlası alındı, 50.000 bırakıldı');
select pg_temp.ok(abs((select u.hazine - h.hazine from oyun.ulke u, h0 h where u.id = 1) * oyun.pazar_tl_milyar() - (850000 + 350000 + 70000 + 450000)) < 5, 'fazla Hazine''ye girdi');
select pg_temp.ok((select bool_and(taban >= (bilgi->>'tasfiye')::numeric and taban >= deger * 0.7) from oyun.dvs_lot), 'taban: %70 ve tasfiye değerinden az değil');
select pg_temp.ok(exists (select 1 from oyun.olaylar where metin like 'Devlet, sahipsiz kalan 4 şirketi%'), 'gündem haberi tek');
select oyun.dvs_tick(); select pg_temp.ok((select count(*) from oyun.dvs_lot) = 4, 'aynı gün ikinci kez açılmaz');

-- Teklif
create temp table l as select sirket_id s, id from oyun.dvs_lot;
select pg_temp.gir(11); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 100000)', (select id from l where s = 901))) like '%eski sahibiyle%', 'eski sahiple aynı telefon alamaz');
select pg_temp.gir(10); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 1000)', (select id from l where s = 901))) like 'Teklif en az%', 'taban altı ret');
select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, null)', (select id from l where s = 901))) like 'Teklif en az%', 'boş ret');
select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, ''NaN'')', (select id from l where s = 901))) is not null, 'NaN ret');
select public.devlet_satis_teklif((select id from l where s = 901), 60000);
select pg_temp.ok(pg_temp.para(10) = 4940000, 'teklif bloke');
select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 300000)', (select id from l where s = 902))) like '%aynı anda yalnız bir%' or pg_temp.hata(format('select public.devlet_satis_teklif(%s, 300000)', (select id from l where s = 902))) like '%Aynı anda yalnız bir%', 'aynı anda tek şirket');
select public.devlet_satis_teklif((select id from l where s = 901), 70000);
select pg_temp.ok(pg_temp.para(10) = 4930000, 'yükseltmede yalnız fark');
select pg_temp.gir(12); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 70500)', (select id from l where s = 901))) like 'Teklif en az 73%', 'en az artış');
select public.devlet_satis_teklif((select id from l where s = 901), 200000);
select pg_temp.ok(pg_temp.para(10) = 5000000 and pg_temp.para(12) = 4800000, 'geçilenin parası tam döndü');
select pg_temp.ok(exists (select 1 from oyun.bildirimler where user_id = pg_temp.u(10) and metin like 'Devlet satışı: Dolu Kasa Sanayi için teklifin geçildi%'), 'geçilme bildirimi');
select pg_temp.gir(13); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 300000)', (select id from l where s = 902))) like 'Aynı telefonu%', 'aynı telefondan ikinci hesap');
select pg_temp.gir(1); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 300000)', (select id from l where s = 902))) is not null, 'engelli hesap');
select pg_temp.gir(14);
select pg_temp.ok((public.devlet_satis_ekrani()->>'sirada')::int = 1 and jsonb_array_length(public.devlet_satis_ekrani()->'lotlar') = 4, 'ekran');
select pg_temp.ok((public.devlet_satis_lot((select id from l where s = 901))->>'lider') is not null and public.devlet_satis_lot((select id from l where s = 901)) ? 'engel', 'ayrıntı');
select public.devlet_satis_teklif((select id from l where s = 902), 400000);
select pg_temp.gir(15); select public.devlet_satis_teklif((select id from l where s = 905), 300000);
-- Son 5 dakika uzatır
select pg_temp.saat('2027-01-01 19:58+03'); select pg_temp.gir(16); create temp table b0 as select bit from oyun.dvs_lot where sirket_id = 901;
select public.devlet_satis_teklif((select id from l where s = 901), 250000);
select pg_temp.ok((select bit from oyun.dvs_lot where sirket_id = 901) = '2027-01-01 20:03+03'::timestamptz, 'son dakikada süre uzar');

-- Sahip geri döner
select pg_temp.cik(); update oyun.profiller set yasakli = false where id = pg_temp.u(5); update oyun.mod_kisit set kalkis = '2027-01-01 19:59+03' where hedef = pg_temp.u(5);
select pg_temp.saat('2027-01-01 20:01+03'); select oyun.dvs_tick();
select pg_temp.ok((select durum from oyun.dvs_lot where sirket_id = 905) = 'iptal' and pg_temp.para(15) = 5000000 and (select kasa from oyun.sirketler where id = 905) = 500000 and (select user_id from oyun.sirket_ortaklari where sirket_id = 905) = pg_temp.u(5), 'sahip dönünce teklif ve kasa iade');

-- Sonuç: 902 (bankaya borçlu sahip) satıldı
select pg_temp.ok((select durum from oyun.dvs_lot where sirket_id = 902) = 'satildi' and (select user_id from oyun.sirket_ortaklari where sirket_id = 902) = pg_temp.u(14) and (select pay from oyun.sirket_ortaklari where sirket_id = 902) = 100 and (select yonetici from oyun.sirketler where id = 902) = pg_temp.u(14), '902 alıcıya geçti');
select pg_temp.ok((select kalan from oyun.oyb_kredi) = 0 and (select durum from oyun.oyb_kredi) = 'odendi' and (select kasa from oyun.sirketler where id = 691) = 1108000, 'eski sahibin bankaya borcu ödendi');
select pg_temp.ok((select (sonuc->>'hazine')::numeric from oyun.dvs_lot where sirket_id = 902) = 292000, 'kalan Hazine''ye');
select pg_temp.ok((select sum(hak - cekilen) from oyun.eko_ortak_gunluk_hak where sirket_id = 902) = 0, 'eski kâr payı hakkı kapandı');
select pg_temp.ok((select durum from oyun.dvs_lot where sirket_id = 903) = 'satilmadi' and (select tur from oyun.dvs_takip where sirket_id = 903) = 2, '903 ikinci tura kaldı');
select pg_temp.ok((select durum from oyun.dvs_lot where sirket_id = 901) = 'acik', '901 uzadığı için sürüyor');
select pg_temp.saat('2027-01-01 20:03+03'); select oyun.dvs_tick();
select pg_temp.ok((select user_id from oyun.sirket_ortaklari where sirket_id = 901) = pg_temp.u(16) and pg_temp.para(16) = 4750000, '901 satıldı');
select pg_temp.saat('2027-01-01 20:10+03'); select oyun.dvs_tick();
select pg_temp.ok((select count(*) from oyun.dvs_lot where durum = 'acik') = 1 and (select tur from oyun.dvs_lot where durum = 'acik') = 2, 'ikinci tur açıldı');
select pg_temp.gir(16); select pg_temp.ok(pg_temp.hata(format('select public.devlet_satis_teklif(%s, 900000)', (select id from oyun.dvs_lot where durum = 'acik'))) like '%Kişi başı bir%', 'alan 30 gün alamaz');
select pg_temp.cik(); create temp table h1 as select hazine from oyun.ulke where id = 1;
select pg_temp.saat('2027-01-02 20:10+03'); select oyun.dvs_tick();
select pg_temp.ok(not (select aktif from oyun.sirketler where id = 903) and (select durum from oyun.istihdam where sirket_id = 903) = 'sona_erdi', 'iki turda satılmayan kapandı, çalışan sözleşmesi bitti');
select pg_temp.ok(abs((select u.hazine - h.hazine from oyun.ulke u, h1 h where u.id = 1) * oyun.pazar_tl_milyar() - 50000) < 5, 'kapanan şirketin parası Hazine''ye');
select pg_temp.saat('2027-01-04 20:10+03'); select oyun.dvs_tick();
select pg_temp.ok(exists (select 1 from oyun.dvs_lot where sirket_id = 907 and durum = 'acik'), '7 gün dolunca yeni engelli de sıraya girer');
select pg_temp.ok(not exists (select 1 from oyun.dvs_lot where sirket_id = 906) and (select kasa from oyun.sirketler where id = 906) = 300000, 'bekletilen şirkete dokunulmaz');
select pg_temp.ok(not exists (select 1 from oyun.dvs_lot where sirket_id = 908), 'aktif ortaklı şirkete dokunulmaz');
-- Para korunumu: cüzdanlardan çıkan = satılan iki şirketin bedeli
select pg_temp.ok((select sum(5000000 - para) from oyun.cuzdan where user_id in (select pg_temp.u(g) from generate_series(8, 30) g where g not in (20))) = 650000, 'cüzdanlardan yalnız kazanan teklifler çıktı');
select count(*) || ' denetim TAMAM' from son;
rollback;
