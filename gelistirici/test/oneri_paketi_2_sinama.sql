-- Öneri paketi 2 (ekonomi) sınaması. Canlının yapı kopyasında çalışır; sonunda ROLLBACK. psql -d <kopya> -f bu_dosya
\set ON_ERROR_STOP 1
\set QUIET 1
begin;
create temp table sonuc(sira serial, ad text, ok boolean, ek text);
create or replace function pg_temp.d(p_ad text, p_ok boolean, p_ek text default '') returns void language plpgsql as $$ begin insert into sonuc(ad, ok, ek) values (p_ad, coalesce(p_ok, false), p_ek); end $$;
create or replace function pg_temp.u(n int) returns uuid language sql immutable as $$ select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid $$;
create or replace function pg_temp.ben(n int) returns void language sql as $$ select set_config('t.u', pg_temp.u(n)::text, true) $$;
create or replace function pg_temp.hata(q text) returns text language plpgsql as $$ begin execute q; return 'HATA YOK'; exception when others then return sqlerrm; end $$;
set local session_replication_role = replica;
insert into auth.users(id) select pg_temp.u(n) from generate_series(1, 30) n on conflict do nothing;
insert into oyun.profiller(id, kad, il_id, ad_soyad, son_gorulme) select pg_temp.u(n), 'deneme' || n, case when n <= 20 then 6 else 34 end, 'Deneme ' || chr(64 + n), oyun.simdi() from generate_series(1, 26) n;
insert into oyun.partiler(id, ad, kisa, gb) overriding system value values (901, 'Bir Parti', 'BİR', pg_temp.u(1)), (902, 'İki Parti', 'İKİ', pg_temp.u(9)), (903, 'Üç Parti', 'ÜÇ', pg_temp.u(14));
update oyun.profiller set parti_id = 901 where kad in ('deneme1','deneme2','deneme3','deneme4','deneme5','deneme6','deneme7','deneme8');
update oyun.profiller set parti_id = 902 where kad in ('deneme9','deneme10','deneme11','deneme12','deneme13');
update oyun.profiller set parti_id = 903 where kad in ('deneme14','deneme15','deneme16','deneme17','deneme18');
set local session_replication_role = origin;


create or replace function pg_temp.para(n int) returns numeric language sql as $$ select coalesce((select para from oyun.cuzdan where user_id = pg_temp.u(n)), 0) $$;
create or replace function pg_temp.vad(n int) returns numeric language sql as $$ select coalesce((select vadesiz from oyun.banka_musteri where user_id = pg_temp.u(n)), 0) $$;
set local session_replication_role = replica;
insert into oyun.cuzdan(user_id, para, son_toplama) select pg_temp.u(n), 2000000, oyun.simdi() from generate_series(1, 26) n on conflict (user_id) do update set para = 2000000;
insert into oyun.banka_musteri(user_id, vadesiz, son_faiz) select pg_temp.u(n), 1000000, oyun.simdi() from generate_series(1, 26) n on conflict (user_id) do update set vadesiz = 1000000;
update oyun.profiller set olusturma = oyun.simdi() - interval '40 days';
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, kurulus, aktif) overriding system value values (701, 'Ortak Market', 'market', pg_temp.u(1), 1500000, 900000, oyun.simdi() - interval '60 days', true),
  (702, 'Hızlı Ulaşım', 'ulasim', pg_temp.u(20), 1000000, 100000, oyun.simdi() - interval '60 days', true), (703, 'Partili Ulaşım', 'ulasim', pg_temp.u(1), 1000000, 100000, oyun.simdi() - interval '60 days', true), (704, 'Optik Araştırma', 'ajans', pg_temp.u(21), 500000, 300000, oyun.simdi() - interval '60 days', true),
  (705, 'Yapı AŞ', 'insaat', pg_temp.u(22), 1000000, 100000, oyun.simdi() - interval '60 days', true);
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (701, pg_temp.u(1), 40), (701, pg_temp.u(2), 35), (701, pg_temp.u(3), 25), (702, pg_temp.u(20), 100), (703, pg_temp.u(1), 100), (704, pg_temp.u(21), 100), (705, pg_temp.u(22), 100);
-- seçmen kartı ve bankalar bu sınamanın konusu değil
create or replace function oyun.uyari(p oyun.profiller, ref timestamptz) returns text language sql stable as $f$ select null::text $f$;
create or replace function oyun.banka_acik_mi() returns void language sql as $f$ select $f$;
insert into oyun.ajans(sirket_id) values (704) on conflict do nothing;
set local session_replication_role = origin;

-- 4 · gelen para
select pg_temp.d('4 küçük para hemen geçer', pg_temp.hata($$select set_config('t.u', pg_temp.u(5)::text, true); select public.para_gonder('deneme6', 49999)$$) = 'HATA YOK');
select pg_temp.d('4 küçük para alıcıda', pg_temp.vad(6) = 1049999, pg_temp.vad(6)::text);
create temp table ayr as select oyun.gunluk_aktarim(pg_temp.u(5), oyun.simdi()) once;
select pg_temp.ben(5); create temp table g1 as select public.para_gonder('deneme6', 60000, 'kira') r;
select pg_temp.d('4 büyük para bekler', (select (r ->> 'bekliyor')::boolean from g1) and pg_temp.vad(6) = 1049999 and pg_temp.vad(5) = 1000000 - 49999 - 60000, pg_temp.vad(5)::text);
select pg_temp.d('4 günlük sınırdan düşer', oyun.gunluk_aktarim(pg_temp.u(5), oyun.simdi()) = (select once from ayr) + 60000);
select pg_temp.d('4 servette görünür', (select nakit from oyun.net_servet_kisi(pg_temp.u(5))) = 3000000 - 49999);
select pg_temp.ben(7); select pg_temp.d('4 başkası kabul edemez', pg_temp.hata($$select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true)$$) like '%süresi dolmuş%');
select pg_temp.ben(6); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true) \g /dev/null
select pg_temp.d('4 kabul edilince geçer', pg_temp.vad(6) = 1109999 and (select count(*) from oyun.banka_transfer where tutar = 60000) = 1);
select pg_temp.d('4 kabulden sonra sınır iki kez düşmez', oyun.gunluk_aktarim(pg_temp.u(5), oyun.simdi()) = (select once from ayr) + 60000);
select pg_temp.d('4 ikinci kez kabul olmaz', pg_temp.hata($$select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true)$$) like '%süresi dolmuş%');
select pg_temp.ben(5); select public.serbest_bagis('oyuncu', 'deneme7', 50000, 'hediye') \g /dev/null
select pg_temp.d('4 hediye de bekler', pg_temp.para(7) = 2000000 and pg_temp.para(5) = 1950000);
select pg_temp.ben(7); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), false) \g /dev/null
select pg_temp.d('4 reddedilen geri döner', pg_temp.para(5) = 2000000 and pg_temp.para(7) = 2000000 and not exists (select 1 from oyun.serbest_bagis_kayit where tutar = 50000));
select pg_temp.ben(5); select public.para_gonder('deneme8', 70000) \g /dev/null
update oyun.bekleyen_para set son = oyun.simdi() - interval '1 minute' where durum = 'bekliyor';
select oyun.oneri_tick() \g /dev/null
select pg_temp.d('4 cevap yoksa 24 saatte döner', pg_temp.vad(5) = 1000000 - 49999 - 60000 and pg_temp.vad(8) = 1000000);

-- 4 · oyuncu bankaları (havale, EFT, FAST)
create or replace function oyun.oyb_hesap_acik(p_banka bigint, u uuid) returns boolean language sql stable as $f$ select true $f$;
set local session_replication_role = replica;
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, kurulus, aktif) overriding system value values (710, 'A Bank', 'banka', pg_temp.u(25), 2000000, 1000000, oyun.simdi() - interval '60 days', true), (711, 'B Bank', 'banka', pg_temp.u(26), 2000000, 1000000, oyun.simdi() - interval '60 days', true);
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (710, pg_temp.u(25), 100), (711, pg_temp.u(26), 100);
insert into oyun.ib_vadesiz(banka_id, user_id, bakiye) values (710, pg_temp.u(14), 500000);
set local session_replication_role = origin;
create or replace function pg_temp.ib(b bigint, n int) returns numeric language sql as $$ select coalesce((select bakiye from oyun.ib_vadesiz where banka_id = b and user_id = pg_temp.u(n)), 0) $$;
create or replace function pg_temp.ks(b bigint) returns numeric language sql as $$ select kasa from oyun.sirketler where id = b $$;
select pg_temp.ben(14); select public.ib_havale(710, 'deneme15', 60000) \g /dev/null
select pg_temp.d('4 banka içi havale bekler', pg_temp.ib(710, 14) = 440000 and pg_temp.ib(710, 15) = 0 and pg_temp.ks(710) = 1000000);
select pg_temp.ben(15); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true) \g /dev/null
select pg_temp.d('4 banka içi havale kabul', pg_temp.ib(710, 15) = 60000 and pg_temp.ks(710) = 1000000);
select pg_temp.ben(14); select public.ib_eft(710, 711, 'deneme16', 70000) \g /dev/null
select pg_temp.d('4 EFT bekler, kasa birinden çıkar', pg_temp.ib(710, 14) = 370000 and pg_temp.ks(710) = 930000 and pg_temp.ks(711) = 1000000);
select pg_temp.ben(16); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), false) \g /dev/null
select pg_temp.d('4 EFT reddi eski yerine döner', pg_temp.ib(710, 14) = 440000 and pg_temp.ks(710) = 1000000 and pg_temp.ib(711, 16) = 0);
select pg_temp.ben(14); select public.ib_eft(710, 711, 'deneme16', 70000) \g /dev/null
select pg_temp.ben(16); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true) \g /dev/null
select pg_temp.d('4 EFT kabul', pg_temp.ib(711, 16) = 70000 and pg_temp.ks(710) = 930000 and pg_temp.ks(711) = 1070000);
select pg_temp.ben(14); select public.banka_fast('b:710', 'deneme17', 'devlet', 80000, 'not') \g /dev/null
select pg_temp.d('4 FAST bekler', pg_temp.ib(710, 14) = 290000 and pg_temp.ks(710) = 850000 and pg_temp.vad(17) = 1000000);
select pg_temp.ben(17); select public.gelen_para_yanit((select max(id) from oyun.bekleyen_para), true) \g /dev/null
select pg_temp.d('4 FAST kabul', pg_temp.vad(17) = 1080000 and (select count(*) from oyun.banka_fast where tutar = 80000) = 1);
select pg_temp.ben(17); select public.banka_fast('devlet', 'deneme14', 'b:710', 90000) \g /dev/null
select pg_temp.d('4 Devlet Bankası''ndan FAST bekler', pg_temp.vad(17) = 990000 and pg_temp.ks(710) = 850000);
update oyun.bekleyen_para set son = oyun.simdi() - interval '1 minute' where durum = 'bekliyor'; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('4 cevapsız FAST geri döner', pg_temp.vad(17) = 1080000 and pg_temp.ks(710) = 850000 and pg_temp.ib(710, 14) = 290000);
select pg_temp.ben(17); select public.banka_fast('devlet', 'deneme14', 'b:710', 5000) \g /dev/null
select pg_temp.d('4 küçük FAST hemen geçer', pg_temp.ib(710, 14) = 295000 and pg_temp.ks(710) = 855000);

-- 62 · girmeyen ortak, 5 · sermaye azaltma
update oyun.profiller set son_gorulme = oyun.simdi() - interval '20 days' where id = pg_temp.u(2);
select pg_temp.ben(1); create temp table k1 as select public.genel_kurul_ac(701, 'ad', '{"ad":"Yeni Ortak Market"}') r;
select pg_temp.d('62 aktif payın çoğunluğu yeter', (select r ->> 'durum' from k1) = 'kabul', (select r::text from k1));
create temp table k2 as select public.genel_kurul_ac(701, 'sermaye_azalt', '{"tutar":400000}') r;
select pg_temp.d('62 sermaye azaltmada 72 saat', (select r ->> 'durum' from k2) = 'acik' and (select bit - bas from oyun.genel_kurul where tur = 'sermaye_azalt') = interval '72 hours');
update oyun.genel_kurul set bit = oyun.simdi() - interval '1 minute' where tur = 'sermaye_azalt'; select oyun.genel_kurul_kapat((select max(id) from oyun.genel_kurul), true) \g /dev/null
select pg_temp.d('5 süre sonunda aktif çoğunlukla kabul', (select durum from oyun.genel_kurul where tur = 'sermaye_azalt') = 'kabul' and (select durum from oyun.sermaye_iade) = 'bekliyor', (select sonuc from oyun.genel_kurul where tur = 'sermaye_azalt'));
select oyun.oneri_tick() \g /dev/null
select pg_temp.d('5 48 saat dolmadan ödenmez', pg_temp.para(1) = 2000000);
update oyun.sermaye_iade set odeme_at = oyun.simdi() - interval '1 minute'; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('5 paylarla ödenir', pg_temp.para(1) = 2160000 and pg_temp.para(2) = 2140000 and pg_temp.para(3) = 2100000 and (select sermaye = 1100000 from oyun.sirketler where id = 701), (select sonuc from oyun.sermaye_iade));
select pg_temp.d('5 30 günde bir', oyun.sermaye_azalt_bilgi(701, oyun.simdi()) ->> 'engel' like 'Sermaye 30 günde%');
select pg_temp.d('5 alt sınırın altına inmez', (select (oyun.sermaye_azalt_bilgi(702, oyun.simdi()) ->> 'en_cok')::numeric) <= 100000);

-- 6 · pay artışı
select pg_temp.ben(3); create temp table on6 as select oyun.sirket_deger(701) d, oyun.pay_artis_hesap(701, pg_temp.u(3), 200000) y;
select pg_temp.d('6 pay gerçek değerden hesaplanır', (select y = round((0.25 * d + 200000) / (d + 200000) * 100, 4) from on6), (select d::text || ' ' || y from on6));
select pg_temp.d('6 şirket hakkı doluysa baştan söyler', pg_temp.hata($$select public.pay_artis_ac(701, 200000)$$) like '%şirket hakkın dolu%');
update oyun.cuzdan set kidem = 5000 where user_id = pg_temp.u(3);
select public.pay_artis_ac(701, 200000) \g /dev/null
select pg_temp.d('6 para bekler', pg_temp.para(3) = 1900000 and (select kasa from oyun.sirketler where id = 701) < 900000);
select pg_temp.d('6 kendi teklifine oy veremez', pg_temp.hata($$select public.pay_artis_oyla((select max(id) from oyun.pay_artis), true)$$) like 'Bu teklife öteki%');
select pg_temp.ben(1); select public.pay_artis_oyla((select max(id) from oyun.pay_artis), true) \g /dev/null
select pg_temp.d('6 kabulde pay büyür, toplam 100', (select sum(pay) = 100 from oyun.sirket_ortaklari where sirket_id = 701) and (select abs(pay - (select y from on6)) < 0.001 from oyun.sirket_ortaklari where sirket_id = 701 and user_id = pg_temp.u(3)), (select string_agg(pay::text, ' ') from oyun.sirket_ortaklari where sirket_id = 701) || (select durum || ': ' || coalesce(sonuc, '') from oyun.pay_artis order by id limit 1));
select pg_temp.ben(3); select public.pay_artis_ac(701, 100000) \g /dev/null
select pg_temp.ben(1); select public.pay_artis_oyla((select max(id) from oyun.pay_artis), false) \g /dev/null
select pg_temp.d('6 reddedilince para döner', pg_temp.para(3) = 1900000 and (select durum from oyun.pay_artis order by id desc limit 1) = 'ret', pg_temp.para(3)::text);

-- 26 · dernek yardımı
set local session_replication_role = replica;
insert into oyun.dernekler(id, ad, alan, amac, baskan, kurucu, merkez_il, kasa, kurulus, kapali) overriding system value values (801, 'Deneme Derneği', 'cevre', 'Sınama amacıyla kurulmuş dernek', pg_temp.u(5), pg_temp.u(5), 6, 200000, oyun.simdi() - interval '30 days', false);
insert into oyun.dernek_uyeler(dernek_id, user_id, rol, katilim) select 801, pg_temp.u(n), case n when 5 then 'baskan' when 6 then 'yonetim' when 7 then 'yonetim' else 'uye' end, oyun.simdi() from generate_series(5, 16) n;
set local session_replication_role = origin;
select pg_temp.ben(8); select pg_temp.d('26 üye öneremez', pg_temp.hata($$select public.dernek_yardim_oner(801, 901, 10000)$$) like 'Yardımı yönetim%');
select pg_temp.ben(5); select pg_temp.d('26 kasanın %10''undan çoğu olmaz', pg_temp.hata($$select public.dernek_yardim_oner(801, 901, 20001)$$) like 'Yardım en az%', pg_temp.hata($$select public.dernek_yardim_oner(801, 901, 20001)$$));
select public.dernek_yardim_oner(801, 901, 20000) \g /dev/null
select pg_temp.d('26 başkan tek başına gönderemez', (select kasa from oyun.dernekler where id = 801) = 200000);
create temp table pk as select kasa from oyun.partiler where id = 901;
select pg_temp.ben(6); select public.dernek_yardim_oy((select max(id) from oyun.dernek_parti_yardim), true) \g /dev/null
select pg_temp.d('26 çoğunlukla gider', (select kasa from oyun.dernekler where id = 801) = 180000 and (select kasa from oyun.partiler where id = 901) = (select kasa + 20000 from pk), (select sonuc from oyun.dernek_parti_yardim));
select pg_temp.d('26 hafta içinde hak kalmaz', oyun.dernek_yardim_kalan(801, oyun.simdi()) = 0, oyun.dernek_yardim_kalan(801, oyun.simdi())::text);
select pg_temp.d('26 MASAK kaydı', exists (select 1 from oyun.masak where parti_id = 901 and tutar = 20000));

-- 31 · otobüs ihalesi
set local session_replication_role = replica;
insert into oyun.mitingler(id, user_id, il_id, parti_id, baslik, bas, bit, bedel, tur) overriding system value values (951, pg_temp.u(1), 34, 901, 'Deneme Mitingi', oyun.simdi() + interval '3 hours', oyun.simdi() + interval '4 hours', 0, 'parti'), (952, pg_temp.u(1), 34, 901, 'İptal Mitingi', oyun.simdi() + interval '3 hours', oyun.simdi() + interval '4 hours', 0, 'parti');
update oyun.partiler set kasa = 500000 where id = 901;
insert into oyun.miting_il_konum(il_id, lat, lon) select id, 37 + id * 0.05, 27 + mod(id, 17) from oyun.iller on conflict do nothing;
set local session_replication_role = origin;
select pg_temp.ben(1); select public.miting_otobus_kaldir(951, 6, 5) \g /dev/null
create temp table ot as select tavan from oyun.otobus_ihale;
select pg_temp.d('31 ihale açılır, ücret ödenir', (select kasa from oyun.partiler where id = 901) = 500000 - (select tavan from ot) and (select tavan from ot) > 0);
select pg_temp.d('31 ilişkili şirket teklif veremez', pg_temp.hata($$select public.otobus_teklif_ver((select max(id) from oyun.otobus_ihale), 703, 500)$$) like 'Ortaklarından biri%');
select pg_temp.ben(20); select pg_temp.d('31 tarifeyi aşamaz', pg_temp.hata($$select public.otobus_teklif_ver((select max(id) from oyun.otobus_ihale), 702, 999999)$$) like 'Teklif 100%');
select public.otobus_teklif_ver((select max(id) from oyun.otobus_ihale), 702, 2000) \g /dev/null
update oyun.otobus_ihale set bit = oyun.simdi() - interval '1 minute'; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('31 fark partiye döner', (select kasa from oyun.partiler where id = 901) = 498000 and (select durum from oyun.otobus_ihale) = 'verildi', (select kasa::text from oyun.partiler where id = 901));
select pg_temp.d('31 para miting başlamadan geçmez', (select kasa from oyun.sirketler where id = 702) = 100000);
update oyun.mitingler set bas = oyun.simdi() - interval '1 minute' where id = 951; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('31 miting başlayınca şirkete geçer', (select kasa from oyun.sirketler where id = 702) = 102000);
select pg_temp.ben(1); select public.miting_otobus_kaldir(952, 6, 1) \g /dev/null
update oyun.otobus_ihale set bit = oyun.simdi() - interval '1 minute' where miting_id = 952; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('31 teklif yoksa eskisi gibi', (select durum from oyun.otobus_ihale where miting_id = 952) = 'bos');
delete from oyun.mitingler where id = 952; select pg_temp.d('31 iptalde para döner', (select kasa from oyun.partiler where id = 901) = 498000);

-- 52 · reyting
set local session_replication_role = replica;
insert into oyun.tv_kanal(id, ad, sahip, kasa, izleyici_ucret, kurulus, aktif) overriding system value values (601, 'Deneme TV', pg_temp.u(23), 0, 100, oyun.simdi() - interval '30 days', true);
insert into oyun.tv_program(id, kanal_id, sunucu, tur, baslik, bas, bit, durum, gercek_bas, gercek_bit, olusturma, olusturan) overriding system value values (602, 601, pg_temp.u(24), 'haber', 'Deneme Haberi', '2027-01-01 20:00+03', '2027-01-01 21:00+03', 'bitti', '2027-01-01 20:00+03', '2027-01-01 21:00+03', '2027-01-01 19:00+03', pg_temp.u(24));
insert into oyun.tv_izleyici(program_id, user_id, ilk, son) select 602, pg_temp.u(n), '2027-01-01 20:00+03', timestamptz '2027-01-01 20:00+03' + case when n = 1 then interval '2 minutes' else interval '10 minutes' end from generate_series(1, 26) n;
insert into oyun.oturumlar(user_id, cihaz, ip, ilk, son) values (pg_temp.u(2), 'cihaz-ayni', '1.1.1.1', oyun.simdi(), oyun.simdi()), (pg_temp.u(3), 'cihaz-ayni', '1.1.1.1', oyun.simdi(), oyun.simdi());
set local session_replication_role = origin;
create temp table tv as select * from oyun.tv_reyting_gelir('2026-12-28 00:00+03', '2027-01-04 00:00+03');
select pg_temp.d('52 sahip, sunucu, kısa izleyen, aynı cihaz sayılmaz', (select gecerli from tv) = 22, (select gecerli::text from tv));
select pg_temp.d('52 150 ₺ ve birinci kanal payı', (select tutar from tv) = 22 * 150 + 60000);
select pg_temp.d('52 pazartesi 12.00''den önce ödenmez', oyun.tv_reyting_ode('2027-01-04 11:59+03') = 0);
select pg_temp.d('52 12.00''de ödenir', oyun.tv_reyting_ode('2027-01-04 12:00+03') = 1);
select pg_temp.d('52 iki kez ödenmez', oyun.tv_reyting_ode('2027-01-04 12:01+03') = 0 and (select kasa from oyun.tv_kanal where id = 601) = 63300);

-- 63 · ajans
select pg_temp.ben(21); create temp table aj as select marka, is_sayisi, (select kasa from oyun.sirketler where id = 704) kasa from oyun.ajans where sirket_id = 704;
select pg_temp.d('63 kendi araştırması başlar', (public.ajans_kendi_anket(704, 6) ->> 'kendi')::boolean);
select pg_temp.d('63 bedel kasadan çıkar', (select kasa from oyun.sirketler where id = 704) = (select a.kasa - (i.ucret - round(i.ucret * 0.4)) from aj a, oyun.ajans_is i), (select ucret::text from oyun.ajans_is));
update oyun.ajans_is set bit = oyun.simdi() - interval '1 minute'; select oyun.ajans_tick() \g /dev/null
select pg_temp.d('63 marka puanı kazandırmaz', (select a.marka = b.marka and a.is_sayisi = b.is_sayisi from oyun.ajans a, aj b where a.sirket_id = 704) and (select durum from oyun.ajans_is) = 'bitti');
select public.ajans_kendi_anket(704, 34) \g /dev/null
select pg_temp.d('63 haftada en çok 2', pg_temp.hata($$select public.ajans_kendi_anket(704)$$) like '%haftada en çok 2%');

-- 64 · daire
set local session_replication_role = replica;
insert into oyun.eko_arsalar(id, il_id, kademe, alan_m2, fiyat, durum) overriding system value values (501, 6, 3, 500, 100000, 'satildi') on conflict do nothing;
insert into oyun.eko_yapilar(id, arsa_id, sirket_id, il_id, ad, daire_sayisi, dukkan_sayisi, maliyet, baslangic, bitis) overriding system value values (502, 501, 705, 6, 'Deneme Konutları', 4, 0, 1000000, oyun.simdi() - interval '20 days', oyun.simdi() - interval '10 days');
insert into oyun.eko_bolumler(id, yapi_id, sira, tur, alan_m2, sahibi, satis_fiyati, satildi, kira_gun, kira_sonraki, kira_toplam) overriding system value values (503, 502, 1, 'daire', 100, pg_temp.u(10), 500000, oyun.simdi(), 0, oyun.simdi() - interval '1 minute', 0);
set local session_replication_role = origin;
create or replace function oyun.daire_haftalik_kira(p_il smallint) returns numeric language sql stable as $f$ select 5000::numeric $f$;
create temp table kr as select oyun.daire_haftalik_kira(6::smallint) k;
select pg_temp.ben(10); select pg_temp.d('64 kira sınırı', pg_temp.hata($$select public.daire_ilan_ver(503, (select round(k * 1.4) from kr))$$) like 'Haftalık kira%');
select public.daire_ilan_ver(503, (select round(k) from kr)) \g /dev/null
select pg_temp.d('64 kendi dairesini tutamaz', pg_temp.hata($$select public.daire_kirala(503, (select round(k) from kr))$$) like 'Kendi daireni%');
select pg_temp.ben(11); create temp table ge as select oyun.gelir_hesap(pg_temp.u(11), oyun.simdi()) g;
select public.daire_kirala(503, (select round(k) from kr)) \g /dev/null
select pg_temp.d('64 ilk hafta peşin', pg_temp.para(11) = 2000000 - (select round(k) from kr) and pg_temp.para(10) = 2000000 + (select round(k) - round(round(k) * 0.08) from kr));
select pg_temp.d('64 geçim masrafı %20 düşer', ((oyun.gelir_hesap(pg_temp.u(11), oyun.simdi()) ->> 'gecim_indirim')::numeric) = ((select g ->> 'gecim_indirim' from ge)::numeric) + 20);
select pg_temp.d('64 kartta ev görünür', public.oyuncu_kart('deneme11') ->> 'evi' = 'Ankara');
select oyun.daire_kira_tick() \g /dev/null
select pg_temp.d('64 kiracılı daire ayrıca kira getirmez', pg_temp.para(10) = 2000000 + (select round(k) - round(round(k) * 0.08) from kr));
update oyun.cuzdan set para = 10 where user_id = pg_temp.u(11); update oyun.daire_sozlesme set sonraki = oyun.simdi() - interval '1 minute'; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('64 ilk ödenmeyende 24 saat', (select bitis is null and kacirilan = 1 from oyun.daire_sozlesme));
update oyun.daire_sozlesme set sonraki = oyun.simdi() - interval '1 minute'; select oyun.oneri_tick() \g /dev/null
select pg_temp.d('64 ikincide sözleşme biter', (select neden = 'odenmedi' from oyun.daire_sozlesme));
select pg_temp.ben(12); select pg_temp.hata($$select 1$$) \g /dev/null
select pg_temp.ben(10); select public.daire_ilan_ver(503, (select round(k) from kr)) \g /dev/null
select pg_temp.ben(12); select public.daire_kirala(503, (select round(k) from kr)) \g /dev/null
update oyun.eko_bolumler set sahibi = pg_temp.u(13) where id = 503;
select pg_temp.d('64 satılınca biter', (select neden from oyun.daire_sozlesme order by id desc limit 1) = 'satildi');
select pg_temp.d('tick hatası yok', not exists (select 1 from oyun.tick_hata where adim = 'oneri_tick'), (select string_agg(hata || ' ' || ayrinti, ' | ') from oyun.tick_hata where adim = 'oneri_tick'));

\pset format unaligned
\pset tuples_only on
select case when ok then '  ✓ ' else '  ✗ ' end || ad || case when ok then '' else '  → ' || coalesce(ek, '') end from sonuc order by sira;
select count(*) filter (where ok) || ' geçti, ' || count(*) filter (where not ok) || ' kaldı' from sonuc;
rollback;
