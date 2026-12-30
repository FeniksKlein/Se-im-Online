-- Öneri paketi 1 sınaması. Canlının yapı kopyasında çalışır; sonunda ROLLBACK. psql -d <kopya> -f bu_dosya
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

-- 2 · bildirim türleri
select pg_temp.d('2 tür: ' || t, oyun.bildirim_turu(m) = t, oyun.bildirim_turu(m) || ' ← ' || m) from (values
 ('aday','🗳️ İzmir milletvekili adayı oldun.'),('meclis','📜 Yeni kanun teklifi Genel Kurul''da oylanıyor.'),('parti','Partin yeni bir duyuru yayınladı.'),('miting','Ankara''da miting başladı.'),
 ('il','İstanbul Milletvekili yafes ilimizde: Seçim bölgesinde'),('il','Ankara Belediyesi: Emlak vergisi artık 5 ₺'),('il','Sponsorlu · lawyer: Millî ve manevi'),('meclis','CYP grup kararı: "Kitap Fuarı Kanunu" için KABUL oyu.'),('parti','CYP parti duyurusu (MKerem): Mitingimiz başladı'),
 ('meclis','Zil çaldı: TBMM Genel Kurulunda yoklama var'),('hesap','Meclis devamsızlık uyarısı: Son bir ay içinde'),('hesap','AYP Genel Başkanı sana "Teşkilat" yetkisi verdi.'),('hesap','kurtx seni "Oda" sohbet grubuna ekledi.'),('dernek','Cumhuriyetçiler Derneği şu an İstanbul''da program yapıyor'),('kitap','İmza günü: «Miting» yazarı Fc'),('tv','Takip ettiğin HKN TV canlı yayında: "Haber"'),
 ('tv','Kanalında canlı yayın başladı.'),('sirket','Şirketinin deposunda stok bitti.'),('dernek','Derneğinde yeni etkinlik var.'),('kitap','Kitabının ikinci baskısı bitti.'),('kursu','Kürsü''de gönderini beğendi.'),
 ('hesap','Hesabına uyarı verildi.'),('hesap','🏛️ BİR sana Ankara İl Başkanlığını teklif etti.'),('hesap','Ali vadesiz hesabına 5.000 ₺ gönderdi, sana ulaştı: 5.000 ₺')) v(t, m);
select pg_temp.ben(1);
select public.bildirim_ayar_kaydet('{"t":{"tv":false}}') \g /dev/null
select pg_temp.d('2 tür kapatılır, eski anahtarlar durur', (select bildirim_ayar -> 't' ->> 'tv' = 'false' and (bildirim_ayar ->> 'secim') = 'true' from oyun.profiller where id = pg_temp.u(1)));
select public.bildirim_ayar_kaydet('{"secim":true,"ozel":false,"propaganda":true,"kisisel":true}') \g /dev/null
select pg_temp.d('2 eski uygulama kaydedince türler korunur', (select bildirim_ayar -> 't' ->> 'tv' = 'false' and bildirim_ayar ->> 'ozel' = 'false' from oyun.profiller where id = pg_temp.u(1)));
select public.bildirim_ayar_kaydet('{"t":{"hesap":false}}') \g /dev/null
select pg_temp.d('2 kapatılamayan tür kaydedilmez', (select not (bildirim_ayar -> 't' ? 'hesap') from oyun.profiller where id = pg_temp.u(1)));

-- 10 · sabitleme
select pg_temp.d('10 beş sohbet', (select jsonb_array_length(public.sohbet_ust_ayarla('ozel:deneme' || n, true)) from generate_series(2, 2) n) = 1);
select public.sohbet_ust_ayarla('ozel:deneme' || n, true) from generate_series(3, 6) n \g /dev/null
select pg_temp.d('10 altıncı reddedilir', pg_temp.hata($$select public.sohbet_ust_ayarla('ozel:deneme7', true)$$) like 'En çok 5%');
select pg_temp.d('10 kaldırılır', jsonb_array_length(public.sohbet_ust_ayarla('ozel:deneme2', false)) = 4);
select pg_temp.d('10 üyesi olmadığı grup olmaz', pg_temp.hata($$select public.sohbet_ust_ayarla('og:55', true)$$) like 'Bu grubun%');

-- 12 · grup daveti
insert into oyun.sohbet_grup(id, ad, kurucu, olusturma) overriding system value values (55, 'Deneme Grubu', pg_temp.u(1), oyun.simdi());
insert into oyun.sohbet_grup_uye(grup_id, user_id, ekleyen, katilma, aktif) values (55, pg_temp.u(1), pg_temp.u(1), oyun.simdi(), true);
select public.sohbet_grup_uye_ekle(55, 'deneme2') \g /dev/null
select pg_temp.d('12 doğrudan eklenmez, davet gider', not oyun.sgrup_uye_mi(55, pg_temp.u(2)) and exists (select 1 from oyun.sohbet_grup_davet where grup_id = 55 and davetli = pg_temp.u(2) and durum = 'bekliyor'));
select pg_temp.d('12 ikinci davet durur', pg_temp.hata($$select public.sohbet_grup_uye_ekle(55, 'deneme2')$$) like '%zaten gönderildi%');
select pg_temp.ben(2);
select pg_temp.d('12 davetli görür', public.sohbet_davetlerim() #>> '{liste,0,grup}' = 'Deneme Grubu');
select pg_temp.ben(3); select pg_temp.d('12 başkası cevaplayamaz', pg_temp.hata($$select public.sohbet_davet_yanit((select id from oyun.sohbet_grup_davet limit 1), 'kabul')$$) like '%süresi dolmuş%');
select pg_temp.ben(2); select public.sohbet_davet_yanit((select id from oyun.sohbet_grup_davet limit 1), 'kabul') \g /dev/null
select pg_temp.d('12 kabul edince üye olur', oyun.sgrup_uye_mi(55, pg_temp.u(2)));
select pg_temp.ben(3); select public.sohbet_davet_tercih(true) \g /dev/null
select pg_temp.ben(1); select public.sohbet_grup_uye_ekle(55, 'deneme3') \g /dev/null
select pg_temp.d('12 "herkes ekleyebilsin" diyen doğrudan girer', oyun.sgrup_uye_mi(55, pg_temp.u(3)));
select public.sohbet_grup_uye_ekle(55, 'deneme4') \g /dev/null
select pg_temp.ben(4); select public.sohbet_davet_yanit((select id from oyun.sohbet_grup_davet where davetli = pg_temp.u(4)), 'ret') \g /dev/null
select pg_temp.ben(1); select pg_temp.d('12 ret sonrası 7 gün', pg_temp.hata($$select public.sohbet_grup_uye_ekle(55, 'deneme4')$$) like '%7 gün%');

-- 13 · gece kilidi
select pg_temp.d('13 on saatten uzunu olmaz', pg_temp.hata($$select public.parti_gece_ayar(true, 20, 8)$$) like '%en çok 10 saat%');
select public.parti_gece_ayar(true, extract(hour from oyun.simdi() at time zone 'Europe/Istanbul')::int, ((extract(hour from oyun.simdi() at time zone 'Europe/Istanbul')::int + 2) % 24)) \g /dev/null
select pg_temp.ben(5);
select pg_temp.d('13 üye yazamaz', pg_temp.hata($$select public.sohbet_yaz('parti', 'merhaba')$$) like 'Parti sohbeti gece kilidinde%');
select pg_temp.d('13 üye ayarlayamaz', pg_temp.hata($$select public.parti_gece_ayar(false, 0, 8)$$) like 'Gece kilidini%');
select pg_temp.ben(1); select pg_temp.d('13 genel başkan yazar', pg_temp.hata($$select public.sohbet_yaz('parti', 'merhaba')$$) = 'HATA YOK', pg_temp.hata($$select public.sohbet_yaz('parti', 'merhaba')$$));
select pg_temp.ben(9); select pg_temp.d('13 başka parti etkilenmez', pg_temp.hata($$select public.sohbet_yaz('parti', 'merhaba')$$) = 'HATA YOK');

-- 16 · takipçi
insert into oyun.kursu_takip(takipci, takip_edilen, zaman) values (pg_temp.u(5), pg_temp.u(1), oyun.simdi());
select pg_temp.ben(1); select public.kursu_takipci_cikar('deneme5', true) \g /dev/null
select pg_temp.ben(5); select pg_temp.d('16 çıkarılan takip edemez', pg_temp.hata($$select public.kursu_takip_et('deneme1', true)$$) like 'Bu oyuncu takip%' and not exists (select 1 from oyun.kursu_takip where takipci = pg_temp.u(5)));

-- 21, 22 · il başkanı
select pg_temp.ben(1);
select pg_temp.d('22 atama teklife döner', public.il_baskan_ata(6, 'deneme6') ->> 'teklif_gitti' is not null and oyun.il_baskani(901, 6::smallint) is null);
select pg_temp.d('22 aynı kişiye ikinci teklif olmaz', pg_temp.hata($$select public.il_baskan_ata(6, 'deneme6')$$) like '%zaten gönderildi%', pg_temp.hata($$select public.il_baskan_ata(6, 'deneme6')$$));
select public.il_baskan_ata(6, 'deneme7'), public.il_baskan_ata(6, 'deneme8') \g /dev/null
select pg_temp.d('22 dördüncü teklif olmaz', pg_temp.hata($$select public.il_baskan_ata(6, 'deneme5')$$) like '%3 teklif%', pg_temp.hata($$select public.il_baskan_ata(6, 'deneme5')$$));
select pg_temp.ben(6);
select pg_temp.d('22 teklif listede', public.il_baskan_tekliflerim() #>> '{0,kisa}' = 'BİR');
select pg_temp.d('22 bekleyen işlerde görünür', exists (select 1 from jsonb_array_elements(oyun.bekleyen_islerim_asil()) x where x ->> 'tur' = 'il_teklif'));
select public.il_baskan_teklif_yanit((public.il_baskan_tekliflerim() #>> '{0,id}')::bigint, true) \g /dev/null
select pg_temp.d('22 kabul edince başkan', oyun.il_baskani(901, 6::smallint) = pg_temp.u(6));
select pg_temp.d('22 öteki teklifler düşer', not exists (select 1 from oyun.il_baskan_teklif where durum = 'bekliyor'));
select public.il_baskan_istifa('Yoğunum') \g /dev/null
select pg_temp.d('21 istifa', oyun.il_baskani(901, 6::smallint) is null);
select pg_temp.d('21 başkan olmayan istifa edemez', pg_temp.hata($$select public.il_baskan_istifa()$$) = 'İl başkanı değilsin.');

-- 35 · reddedilen teklif
insert into oyun.secimler(id, tur, donem, basvuru_bas, basvuru_bit, oy_bas, oy_bit, sonuc_at, goreve_bas, durum) overriding system value values (9001, 'mv', 'deneme-eski', oyun.simdi() - interval '92 days', oyun.simdi() - interval '91 days', oyun.simdi() - interval '90 days', oyun.simdi() - interval '89 days', oyun.simdi() - interval '89 days', oyun.simdi() - interval '89 days', 'tamam');
set local session_replication_role = replica;
insert into oyun.kanunlar(id, tur, baslik, metin, veri, teklif_eden, teklif_at, oy_bas, oy_bit, sonuc_at, durum) overriding system value
 select 9100 + n, 'duzenleme', 'KDV indirimi', 'metin', '{"kod": "kdv", "oran": 15}', pg_temp.u(2), oyun.simdi() - g, oyun.simdi() - g, oyun.simdi() - g, oyun.simdi() - g, 'ret' from (values (1, interval '10 days')) v(n, g);
set local session_replication_role = origin;
select pg_temp.d('35 ilk ret 14 gün', (select kacinci = 1 and bitis between oyun.simdi() + interval '3 days 23 hours' and oyun.simdi() + interval '4 days 1 hour' from oyun.kanun_ret_bekleme(oyun.kanun_konu('duzenleme', 'KDV indirimi', '{"kod": "kdv", "oran": 15}'), oyun.kanun_deger('{"kod": "kdv", "oran": 15}')::text, oyun.simdi())));
set local session_replication_role = replica;
insert into oyun.kanunlar(id, tur, baslik, metin, veri, teklif_eden, teklif_at, oy_bas, oy_bit, sonuc_at, durum) overriding system value
 values (9102, 'duzenleme', 'KDV indirimi', 'metin', '{"kod": "kdv", "oran": 15}', pg_temp.u(2), oyun.simdi() - interval '40 days', oyun.simdi(), oyun.simdi(), oyun.simdi() - interval '40 days', 'ret');
set local session_replication_role = origin;
select pg_temp.d('35 ikinci ret 30 gün', (select kacinci = 2 and bitis > oyun.simdi() + interval '19 days' from oyun.kanun_ret_bekleme(oyun.kanun_konu('duzenleme', 'KDV indirimi', '{"kod": "kdv", "oran": 15}'), oyun.kanun_deger('{"kod": "kdv", "oran": 15}')::text, oyun.simdi())));
select pg_temp.d('35 başka içerik serbest', (select no is null from oyun.kanun_ret_bekleme(oyun.kanun_konu('duzenleme', 'KDV indirimi', '{"kod": "kdv", "oran": 15}'), oyun.kanun_deger('{"kod": "kdv", "oran": 12}')::text, oyun.simdi())));
update oyun.secimler set oy_bas = oyun.simdi() - interval '5 days' where id = 9001;
select pg_temp.d('35 yeni Meclis''te sıfırlanır', (select no is null from oyun.kanun_ret_bekleme(oyun.kanun_konu('duzenleme', 'KDV indirimi', '{"kod": "kdv", "oran": 15}'), oyun.kanun_deger('{"kod": "kdv", "oran": 15}')::text, oyun.simdi())));

-- 36 · fezleke kurası
set local session_replication_role = replica;
insert into oyun.makamlar(user_id, tur, il_id, bas) select pg_temp.u(n), 'mv', 6, oyun.simdi() - interval '10 days' from generate_series(2, 18) n;
set local session_replication_role = origin;
-- komisyon üyeliği taklidi: 17 vekil (1. parti 7, 2. parti 5, 3. parti 5)
create or replace function oyun.mvf_karma(p_hedef uuid) returns table(user_id uuid) language sql volatile set search_path = '' as $f$ select m.user_id from oyun.makamlar m where m.tur = 'mv' and m.user_id <> p_hedef $f$;
create temp table kura as select k.* , g from generate_series(1, 40) g, lateral oyun.mvf_kura(pg_temp.u(9), pg_temp.u(20), oyun.simdi() + g * interval '0') k;
select pg_temp.d('36 beş üye', (select bool_and(n = 5) from (select g, count(*) n from kura group by g) x), (select string_agg(distinct n::text, ',') from (select g, count(*) n from kura group by g) x));
create temp table kura2 as select k.*, g from generate_series(1, 40) g, lateral oyun.mvf_kura(pg_temp.u(20), pg_temp.u(21), oyun.simdi() + g * interval '0') k;
select pg_temp.d('36 taraf partisi yalnız mecbur kalınca', (select max(n) <= 1 from (select g, count(*) filter (where parti_id = 902) n from kura group by g) x), 'öteki partilerden en çok 2+2');
select pg_temp.d('36 partiden en çok 2', (select max(n) <= 2 from (select g, parti_id, count(*) n from kura2 group by 1, 2) x));

-- 39 · dava arama
set local session_replication_role = replica;
insert into oyun.adliye_davalar(id, davaci, davali, tur, iddia, acilis, savunma_son, durum, kesin, karar) overriding system value select 100 + n, pg_temp.u(21), pg_temp.u(22), 'hakaret', 'Deneme iddiası: sınama için yazılmış yeterince uzun bir iddia metni ' || n, oyun.simdi() - interval '40 days', oyun.simdi() - interval '39 days', 'karar', true, 'beraat' from generate_series(1, 130) n;
set local session_replication_role = origin;
select pg_temp.ben(5);
select pg_temp.d('39 eski dava listede yok', not exists (select 1 from jsonb_array_elements(oyun.adliye_durum_asil() -> 'davalar') x where x ->> 'id' = '101'));
select pg_temp.d('39 numarayla bulunur', jsonb_array_length(public.adliye_dava_ara('#101')) = 1);
select pg_temp.d('39 adla en çok 12', jsonb_array_length(public.adliye_dava_ara('deneme21')) = 12);
select pg_temp.d('39 aramadan sonra liste bozulmaz', jsonb_array_length(oyun.adliye_durum_asil() -> 'davalar') = 100, jsonb_array_length(oyun.adliye_durum_asil() -> 'davalar')::text);

-- 7 · iller karşılaştırması, 57 · kitap dökümü
set local session_replication_role = replica;
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa, kurulus, aktif) overriding system value select 700 + n, 'Deneme Şirketi ' || n, 'market', pg_temp.u(n), 400000, 100000, oyun.simdi() - interval '60 days', true from generate_series(1, 4) n;
insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) select 700 + n, pg_temp.u(n), 100 from generate_series(1, 4) n;
insert into oyun.pazar_sirket(sirket_id, il_id, fiyat, kalite, marka) select 700 + n, case when n < 4 then 6 else 34 end, 2, 1, 20 from generate_series(1, 4) n;
set local session_replication_role = origin;
select pg_temp.ben(1); create temp table tasi as select public.pazar_tasi_iller(701) j;
select pg_temp.d('7 81 il gelir', (select jsonb_array_length(j -> 'liste') = 81 from tasi));
select pg_temp.d('7 rakip sayıları doğru', (select (select x ->> 'rakip' from jsonb_array_elements(j -> 'liste') x where x ->> 'il' = '6') = '2' and (select x ->> 'rakip' from jsonb_array_elements(j -> 'liste') x where x ->> 'il' = '34') = '1' from tasi));
select pg_temp.d('7 kendi ili gerçek tahminle aynı', (select (select (x ->> 'net')::numeric from jsonb_array_elements(j -> 'liste') x where x ->> 'il' = '6') = (oyun.pazar_tahmin(701) ->> 'net')::numeric from tasi));
select pg_temp.ben(5); select pg_temp.d('7 ortak olmayan göremez', pg_temp.hata($$select public.pazar_tasi_iller(701)$$) like 'Bu listeyi%');

\pset format unaligned
\pset tuples_only on
select case when ok then '  ✓ ' else '  ✗ ' end || ad || case when ok then '' else '  → ' || coalesce(ek, '') end from sonuc order by sira;
select count(*) filter (where ok) || ' geçti, ' || count(*) filter (where not ok) || ' kaldı' from sonuc;
rollback;
