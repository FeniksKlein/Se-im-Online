-- Canlının yapı kopyasında (TAM_DB) geri alınan sınama: psql -h /tmp -U postgres -d tam -v ON_ERROR_STOP=1 -f test/oyuncu_onerileri_1_sinama.sql
begin;
create temp table k(ad text primary key, id uuid); create function pg_temp.ol(a text) returns void language sql as $$ select set_config('t.u', (select id::text from k where ad = a), true) $$;
create function pg_temp.ok(b boolean, m text) returns void language plpgsql as $$ begin if b is not true then raise exception 'KALDI: %', m; end if; raise notice 'tamam: %', m; end $$;
create function pg_temp.hata(s text, p text, m text) returns void language plpgsql as $$ begin execute s; raise exception 'KALDI (hata bekleniyordu): %', m; exception when others then if sqlerrm like 'KALDI%' then raise; end if; if sqlerrm !~* p then raise exception 'KALDI: % · gelen: %', m, sqlerrm; end if; raise notice 'tamam: % (%)', m, sqlerrm; end $$;
insert into k select x, gen_random_uuid() from unnest(array['ali','veli','ayse','can','vali']) x;
insert into auth.users(id, email) select id, ad || '.deneme@gmail.com' from k;
set local session_replication_role = replica;
insert into oyun.profiller(id, kad, il_id, ad_soyad) select id, ad || '_t', 53, initcap(ad) || ' Deneme' from k on conflict (id) do update set kad = excluded.kad, il_id = 53, ad_soyad = excluded.ad_soyad;
insert into oyun.cuzdan(user_id, para, son_toplama) select id, 100000, oyun.simdi() from k on conflict (user_id) do nothing;
set local session_replication_role = origin; update oyun.profiller set son_gorulme = oyun.simdi();
-- 1 hediye
update oyun.hediye set bas = oyun.simdi() + interval '1 hour', bit = oyun.simdi() + interval '2 days'; select pg_temp.ol('ali');
select pg_temp.ok((public.hediye_durum() ->> 'var')::boolean = false and public.hediye_durum() ->> 'sonraki' is not null, '1 süresi gelmeden görünmez'); select pg_temp.hata('select public.hediye_al(''yilbasi2027'')', 'süresi geçti', '1 süresi gelmeden alınmaz');
update oyun.hediye set bas = oyun.simdi() - interval '1 hour';
insert into oyun.krk(user_id, cins, yuz, ten, sac, sac_renk, sakal, olusturma) select (select id from k where ad = 'ali'), y.cins, y.kod, 1, 'x', 1, '', oyun.simdi() from oyun.krk_yuz y limit 1; insert into oyun.krk_oda(user_id, yerlesim, guncelleme) values ((select id from k where ad = 'ali'), '{"duvar":"duvar_krem","masa_sol":"ust_cicek"}', oyun.simdi());
select pg_temp.ok((public.hediye_durum() ->> 'karakter')::boolean, '1 karakteri var'); select public.hediye_al('yilbasi2027', true);
select pg_temp.ok((select yerlesim ->> 'masa_sol' = 'ust_kokina' and yerlesim ->> 'duvar' = 'duvar_krem' from oyun.krk_oda where user_id = (select id from k where ad = 'ali')), '1 masaya kondu, oda bozulmadı');
select pg_temp.ok((select count(*) = 1 from oyun.krk_oda_esya where urun = 'ust_kokina'), '1 eşya bir tane'); select pg_temp.hata('select public.hediye_al(''yilbasi2027'')', 'zaten', '1 ikinci kez alınmaz'); select pg_temp.ok((public.hediye_durum() ->> 'var')::boolean = false, '1 alınca kapanır');
select pg_temp.ol('veli'); select pg_temp.ok((public.hediye_al('yilbasi2027') ->> 'karakter')::boolean = false, '1 karaktersiz de alır');
insert into oyun.krk(user_id, cins, yuz, ten, sac, sac_renk, sakal, olusturma) select (select id from k where ad = 'veli'), y.cins, y.kod, 1, 'x', 1, '', oyun.simdi() from oyun.krk_yuz y limit 1;
select pg_temp.ok((select count(*) = 1 from oyun.krk_oda_esya where urun = 'ust_kokina' and user_id = (select id from k where ad = 'veli')), '1 karakter yapınca gelir');
-- 2 geç gelen vekil
insert into oyun.makamlar(user_id, tur, il_id, bas) select id, 'mv', 53, oyun.simdi() - interval '20 days' from k where ad in ('ali','can','ayse');
insert into oyun.gk_birlesim(no, donem, tur, gun, plan_bas, plan_bit, durum, acilis) values (9999, 1, 'olagan', (oyun.simdi() at time zone 'Europe/Istanbul')::date, oyun.simdi() - interval '45 minutes', oyun.simdi() + interval '15 minutes', 'acik', oyun.simdi() - interval '45 minutes');
select pg_temp.ol('can'); select pg_temp.ok(public.gk_bugun() ->> 'var' is null and (public.gk_bugun() ->> 'acik')::boolean, '2 henüz yok');
insert into oyun.gk_salonda(birlesim_id, user_id, son, vekil) select (select max(id) from oyun.gk_birlesim), id, oyun.simdi(), true from k where ad = 'can';
select pg_temp.ok(public.gk_bugun() ->> 'var' is not null and (public.gk_bugun() ->> 'gec')::boolean, '2 salona girince var, geç işaretli');
insert into oyun.gk_salonda(birlesim_id, user_id, son, vekil) select (select max(id) from oyun.gk_birlesim), id, oyun.simdi(), false from k where ad = 'veli'; select pg_temp.ok((select count(*) = 1 from oyun.meclis_yoklama), '2 izleyici yazılmaz'); select pg_temp.ol('veli'); select pg_temp.ok((public.gk_bugun() ->> 'vekil')::boolean = false, '2 vekil olmayana görünmez');
select pg_temp.ok(oyun.on2_yoklama_hatirlat(oyun.simdi()) = 2, '2 yalnız gelmeyen iki vekile hatırlatma'); select pg_temp.ok(oyun.on2_yoklama_hatirlat(oyun.simdi()) = 0, '2 hatırlatma bir kez');
select pg_temp.ok((select count(*) = 2 from oyun.bildirimler where metin like '%henüz yok görünüyorsun%'), '2 bildirim metni'); select pg_temp.ok(oyun.bildirim_turu((select metin from oyun.bildirimler where metin like '%henüz yok görünüyorsun%' limit 1)) = 'meclis', '2 bildirim türü Meclis');
-- 3 toptancı
update oyun.cuzdan set kidem = 500; set local session_replication_role = replica;
insert into oyun.sirketler(id, ad, sektor, kurucu, sermaye, kasa) overriding system value values (900001, 'Deneme Fabrika', 'sanayi', (select id from k where ad = 'ali'), 300000, 100000); insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (900001, (select id from k where ad = 'ali'), 100) on conflict do nothing; set local session_replication_role = origin;
with i as (insert into oyun.eko_islem_kayit(sirket_id, tur, tutar, aciklama, zaman) values (900001, 'toptanci_hali', 34500, '10 x telefon Toptancı Hali satışı (bekleyen stok, birim 3.450 ₺)', oyun.simdi()), (900001, 'toptanci_hali', 6900, '2 x telefon Toptancı Hali satışı (bekleyen stok, birim 3.450 ₺)', oyun.simdi() - interval '2 days'), (900001, 'toptanci_hali', 270, '10 x su Toptancı Hali satışı (bekleyen stok, birim 27 ₺)', oyun.simdi()) returning id, tutar, aciklama)
  insert into oyun.eko_kar_kayit(sirket_id, tur, kaynak_id, gun, ciro, vergi, net_kar, zaman) select 900001, 'toptan', id, current_date, tutar, case tutar when 34500 then 1125 when 6900 then 225 else 0 end, case tutar when 34500 then 3375 when 6900 then 675 else 0 end, oyun.simdi() from i;
select pg_temp.ol('ali'); create temp table j as select public.toptanci_kar(900001, 7) v, public.toptanci_kar(900001, 1) b;
select pg_temp.ok((select v #>> '{liste,0,maliyet}' = '3000.00' and v #>> '{liste,0,satis}' = '3450.00' and v #>> '{liste,0,adet}' = '12' and v #>> '{liste,0,net}' = '4050' and v #>> '{liste,1,net}' = '0' and v #>> '{liste,1,maliyet}' = '27.00' from j), '3 maliyet, satış, kâr doğru'); select pg_temp.ok((select b #>> '{liste,0,adet}' = '10' from j), '3 bugün süzgeci');
select pg_temp.ol('can'); select pg_temp.hata('select public.toptanci_kar(900001, 7)', 'ortağı değilsin', '3 yabancı göremez');
-- 4 not
select pg_temp.ol('ali'); select pg_temp.ok(public.kisi_notu_yaz('VELI_t', '  Eski   YSP Adana il başkanı ') ->> 'veli_t' = 'Eski YSP Adana il başkanı', '4 not yazıldı'); select pg_temp.hata('select public.kisi_notu_yaz(''veli_t'', repeat(''a'', 41))', '40 karakter', '4 uzun not'); select pg_temp.hata('select public.kisi_notu_yaz(''ali_t'', ''x'')', 'Kendine', '4 kendine not');
select pg_temp.ol('veli'); select pg_temp.ok(public.kisi_notlarim() = '{}'::jsonb, '4 karşı taraf görmez'); select pg_temp.ol('ali'); select pg_temp.ok(public.kisi_notu_yaz('veli_t', '') = '{}'::jsonb, '4 boş yazınca silinir');
-- 5 arama
select pg_temp.ok((public.oyuncu_arama_makam('mv') ->> 'toplam')::int = 3 and (public.oyuncu_arama_makam('mv', 'can') ->> 'toplam')::int = 1 and (public.oyuncu_arama_makam('mv', '', 34) ->> 'toplam')::int = 0, '5 vekil, ad ve il süzgeci');
do $$ declare m text; begin foreach m in array array['mv','bel','bakan','elci','vali','gb','il_bsk','yargic','avukat'] loop perform public.oyuncu_arama_makam(m); end loop; end $$; select pg_temp.hata('select public.oyuncu_arama_makam(''x'')', 'geçersiz', '5 bilinmeyen makam');
-- 6 takdir
set local session_replication_role = replica;
insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, bas, olusturma) select 53, 'vali', (select id from k where ad = 'vali'), (select id from k where ad = 'ali'), 'Rize Valiliğine deneme ataması yapıldı', 'aktif', oyun.simdi(), oyun.simdi();
set local session_replication_role = origin;
select pg_temp.ol('vali'); select pg_temp.ok((public.vali_yetki_masa() #>> '{takdir,kalan}')::int = 2, '6 vali masası'); select public.vali_takdir_ver('oyuncu', 'veli_t', 'Sel sonrası yardım çalışmalarında görev aldığı için.');
select pg_temp.ok((public.oyuncu_kart('veli_t') #>> '{takdir,n}')::int = 1 and public.oyuncu_kart('veli_t') #>> '{takdir,son,0,il}' = 'Rize', '6 belge kartta'); select pg_temp.ok(public.oyuncu_kart('can_t') ->> 'takdir' is null, '6 belgesizde boş');
-- 9 yazar sınırı
set local session_replication_role = replica;
insert into oyun.oyuncu_gazeteleri(id, ad, sahip, kasa, abonelik_ucret, aktif, kurulus) overriding system value values (900001, 'Deneme Postası', (select id from k where ad = 'ali'), 50000, 0, true, oyun.simdi()); insert into oyun.gazete_yazarlar(gazete_id, user_id, ucret_yazi, baslangic, aktif) values (900001, (select id from k where ad = 'veli'), 100, oyun.simdi(), true);
set local session_replication_role = origin;
select pg_temp.ol('can'); select pg_temp.hata('select public.gazete_yazar_sinir(900001, ''veli_t'', 1)', 'sahibi', '9 yabancı sınır koyamaz'); select pg_temp.ol('ali'); select pg_temp.hata('select public.gazete_yazar_sinir(900001, ''veli_t'', 11)', '1 ile 10', '9 sınır aralığı');
select pg_temp.ok(public.gazete_yazar_sinir(900001, 'veli_t', 1) #>> '{yazarlar,0,sinir}' = '1', '9 sınır kondu'); select pg_temp.ol('veli'); select public.gazete_yayinla(900001, 'haber', 'İlk yazım', 'Bu yazı yirmi karakterden uzun bir deneme metnidir.', null);
select pg_temp.hata('select public.gazete_yayinla(900001, ''haber'', ''İkinci yazım'', ''Bu yazı yirmi karakterden uzun bir deneme metnidir.'', null)', 'en çok 1 yazı', '9 ikinci yazı durur'); select pg_temp.ol('ali'); select public.gazete_yayinla(900001, 'haber', 'Sahip yazısı', 'Bu yazı yirmi karakterden uzun bir deneme metnidir.', null); select public.gazete_yayinla(900001, 'haber', 'Sahip yazısı 2', 'Bu yazı yirmi karakterden uzun bir deneme metnidir.', null);
select public.gazete_yazar_sinir(900001, 'veli_t', null); select pg_temp.ol('veli'); select public.gazete_yayinla(900001, 'haber', 'İkinci yazım', 'Bu yazı yirmi karakterden uzun bir deneme metnidir.', null); select pg_temp.ok((public.gazete_detay(900001) #>> '{yazarlar,0,bugun}')::int = 2, '9 sınır kalkınca yazar, sayaç doğru');
-- yetki
select pg_temp.ok(not has_function_privilege('anon', 'public.hediye_al(text,boolean)', 'execute') and not has_function_privilege('authenticated', 'oyun.makam_kisileri(text)', 'execute') and has_function_privilege('authenticated', 'public.kisi_notlarim()', 'execute'), 'yetkiler');
rollback;
