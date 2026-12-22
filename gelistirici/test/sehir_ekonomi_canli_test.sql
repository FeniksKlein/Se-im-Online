-- Şehir Ekonomi Masası + Milletvekili Makam Odası — canlı veride GERİ ALINAN işlemle uçtan uca deneme.
-- Kullanım: begin; <zz_20261222_sehir_ekonomi.sql>; <zz_20261222_mv_makam.sql>; <bu dosya>; rollback;
-- (Sunucu kuruluysa yalnız begin; <bu dosya>; rollback; yeter.) Sonuç: adım adım tablo. Hiçbir şey kalıcı olmaz.
create temp table zz_sonuc(sn serial, adim text, sonuc jsonb) on commit drop;
create temp table zz_kisi on commit drop as
  select (select m.user_id from oyun.makamlar m where m.tur = 'bel' and m.bit is null and m.il_id = 34 limit 1) baskan,
         (select array_agg(u order by u) from (select m.user_id u from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id
            where m.tur = 'mv' and m.bit is null and m.il_id = 34 and not coalesce(pr.yasakli, false)
              and m.user_id not in (select mm.user_id from oyun.makamlar mm where mm.tur = 'bel' and mm.bit is null) limit 2) q) vekil;
grant select on zz_kisi to authenticated; grant select, insert on zz_sonuc to authenticated; grant usage on sequence zz_sonuc_sn_seq to authenticated;

create or replace function pg_temp.zz_ol(u uuid) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true),
         set_config('request.jwt.claim.sub', u::text, true)
$$;
create or replace function pg_temp.zz_dene(p_ad text, p_sql text) returns void language plpgsql as $$
declare r jsonb;
begin
  begin execute p_sql into r; exception when others then r := jsonb_build_object('HATA', sqlerrm); end;
  insert into zz_sonuc(adim, sonuc) values (p_ad, r);
end $$;

insert into zz_sonuc(adim, sonuc) select 'kisiler', to_jsonb(k) from zz_kisi k;
insert into zz_sonuc(adim, sonuc) select 'endeks_once', oyun.il_endeks(34::smallint) - 'nufus' - 'gsyh_kisi_usd';
insert into zz_sonuc(adim, sonuc) select 'kasa_once', to_jsonb(round(kasa, 4)) from oyun.il_durum where il_id = 34;

-- Belediye başkanı
select pg_temp.zz_ol((select baskan from zz_kisi));
select pg_temp.zz_dene('masa_ozet', $q$ select jsonb_build_object('baskan', j -> 'baskan', 'acik', j -> 'acik', 'il', j -> 'il', 'gunluk_gelir', j -> 'gunluk_gelir', 'isyeri', j -> 'isyeri',
   'katalog_sayi', jsonb_array_length(j -> 'katalog'), 'ornek', (j -> 'katalog' -> 0) - 'aciklama' - 'olumlu' - 'olumsuz', 'slot', j -> 'slot', 'endeks', j -> 'endeks') from (select public.sehir_eko_masa() j) q $q$);
select pg_temp.zz_dene('baslat_yaya_carsi', $q$ select public.sehir_eko_baslat('yaya_carsi') $q$);
select pg_temp.zz_dene('baslat_ayni_tekrar', $q$ select public.sehir_eko_baslat('yaya_carsi') $q$);
select pg_temp.zz_dene('baslat_isgaliye', $q$ select public.sehir_eko_baslat('isgaliye_zammi') $q$);
select pg_temp.zz_dene('baslat_celisen_otopark', $q$ select public.sehir_eko_baslat('ucretsiz_otopark') $q$);
select pg_temp.zz_dene('baslat_yatirim_ofisi', $q$ select public.sehir_eko_baslat('yatirim_ofisi') $q$);
select pg_temp.zz_dene('baslat_4_politika_sinir', $q$ select public.sehir_eko_baslat('turizm_ofisi') $q$);
select pg_temp.zz_dene('baslat_festival', $q$ select public.sehir_eko_baslat('alisveris_festivali') $q$);
select pg_temp.zz_dene('baslat_zirve', $q$ select public.sehir_eko_baslat('yatirimci_zirvesi') $q$);
select pg_temp.zz_dene('baslat_3_faaliyet_sinir', $q$ select public.sehir_eko_baslat('yoresel_fuar') $q$);
reset role;
insert into zz_sonuc(adim, sonuc) select 'ozet_satiri', to_jsonb(o) from oyun.sehir_eko_ozet o where il_id = 34;
insert into zz_sonuc(adim, sonuc) select 'ham', oyun.sehir_eko_ham(34::smallint);
insert into zz_sonuc(adim, sonuc) select 'endeks_sonra', oyun.il_endeks(34::smallint) - 'nufus' - 'gsyh_kisi_usd';
insert into zz_sonuc(adim, sonuc) select 'kasa_sonra', to_jsonb(round(kasa, 4)) from oyun.il_durum where il_id = 34;
insert into zz_sonuc(adim, sonuc) select 'karne_etki', jsonb_agg(jsonb_build_object('alan', alan, 'puan', puan, 'kaynak', kaynak)) from oyun.belediye_karne_etki where il_id = 34 and kaynak like 'Ekonomi masası:%';

-- Gece: bir gün geçmiş gibi
update oyun.sehir_eko_karar set son_gun = son_gun - 1 where il_id = 34 and durum = 'aktif';
insert into zz_sonuc(adim, sonuc) select 'mem_once', to_jsonb(memnuniyet) from oyun.il_durum where il_id = 34;
insert into zz_sonuc(adim, sonuc) select 'tick_gece', oyun.sehir_eko_tick();
insert into zz_sonuc(adim, sonuc) select 'gece_sonrasi', jsonb_build_object('kasa', round(kasa, 4), 'mem', memnuniyet) from oyun.il_durum where il_id = 34;
insert into zz_sonuc(adim, sonuc) select 'hareketler', jsonb_agg(jsonb_build_object('t', tutar, 'a', aciklama) order by id) from oyun.belediye_sehir_hareket where il_id = 34 and tur = 'ekonomi_masasi';
-- Süre dolumu: festivali bitmiş say
update oyun.sehir_eko_karar set bit = oyun.simdi() - interval '1 minute' where il_id = 34 and kod = 'alisveris_festivali' and durum = 'aktif';
insert into zz_sonuc(adim, sonuc) select 'tick_bitis', oyun.sehir_eko_tick();
insert into zz_sonuc(adim, sonuc) select 'kararlar', jsonb_agg(jsonb_build_object('kod', kod, 'durum', durum, 'toplam', toplam) order by id) from oyun.sehir_eko_karar where il_id = 34;

-- Milletvekili talebi
select pg_temp.zz_ol((select vekil[1] from zz_kisi));
select pg_temp.zz_dene('mv_talep_kisa_gerekce', $q$ select public.mv_sehir_talep_ac('semt_pazari', 'kısa') $q$);
select pg_temp.zz_dene('mv_talep_ac', $q$ select public.mv_sehir_talep_ac('semt_pazari', 'İlimizde pazar fiyatları çok yükseldi; üretici tezgâhı istiyoruz.') $q$);
select pg_temp.zz_dene('mv_talep_ikinci', $q$ select public.mv_sehir_talep_ac('istihdam_fuari', 'Gençler iş bulamıyor, fuar düzenlensin istiyoruz efendim.') $q$);
select pg_temp.zz_dene('mv_makam_1', $q$ select jsonb_build_object('vekil', j -> 'vekil', 'il', j -> 'il', 'isler', j -> 'isler', 'donem', j -> 'donem', 'ajanda_sayi', jsonb_array_length(j -> 'ajanda'),
   'ajanda_ilk', j -> 'ajanda' -> 0, 'il_vekil_sayi', jsonb_array_length(j -> 'il_vekilleri'), 'bolge', j -> 'bolge', 'takip_sehir', jsonb_array_length(j -> 'takip' -> 'sehir_talep')) from (select public.mv_makam() j) q $q$);
select pg_temp.zz_dene('mv_not_ekle', $q$ select public.mv_not_ekle('Esnaf odası başkanını ara') $q$);
select pg_temp.zz_ol((select vekil[2] from zz_kisi));
select pg_temp.zz_dene('mv2_isler', $q$ select public.mv_makam() -> 'isler' $q$);
select pg_temp.zz_dene('mv2_imza', $q$ select public.mv_sehir_talep_imza((select max(id) from oyun.sehir_eko_talep), true) $q$);
select pg_temp.zz_dene('mv2_baslat_yetkisiz', $q$ select public.sehir_eko_baslat('semt_pazari') $q$);
select pg_temp.zz_dene('vitrin', $q$ select jsonb_build_object('il', j -> 'il', 'etki', j -> 'etki', 'karar_sayi', jsonb_array_length(j -> 'kararlar'), 'talepler', j -> 'talepler', 'firsat', j -> 'firsat', 'vekilim', j -> 'vekilim') from (select public.sehir_eko_vitrin(34) j) q $q$);
-- Başkan talebi önce reddetmeyi (gerekçesiz) dener, sonra bir politikayı durdurup kabul eder
select pg_temp.zz_ol((select baskan from zz_kisi));
select pg_temp.zz_dene('yanit_ret_gerekcesiz', $q$ select public.sehir_eko_talep_yanit((select max(id) from oyun.sehir_eko_talep), false, null) $q$);
select pg_temp.zz_dene('yanit_kabul_slot_dolu', $q$ select public.sehir_eko_talep_yanit((select max(id) from oyun.sehir_eko_talep), true, null) $q$);
select pg_temp.zz_dene('durdur_isgaliye', $q$ select public.sehir_eko_durdur((select id from oyun.sehir_eko_karar where il_id = 34 and kod = 'isgaliye_zammi' and durum = 'aktif')) $q$);
select pg_temp.zz_dene('durdurulan_yeniden', $q$ select public.sehir_eko_baslat('isgaliye_zammi') $q$);
select pg_temp.zz_dene('yanit_kabul', $q$ select public.sehir_eko_talep_yanit((select max(id) from oyun.sehir_eko_talep), true, 'Haklısınız, pazarlar bu hafta kuruluyor.') $q$);
select pg_temp.zz_dene('masa_son', $q$ select jsonb_build_object('etki', j -> 'etki', 'ham', j -> 'ham', 'gecelik', j -> 'gecelik', 'gecelik_mem', j -> 'gecelik_mem', 'aktif', jsonb_array_length(j -> 'kararlar'),
   'gecmis', jsonb_array_length(j -> 'gecmis'), 'talep_durum', j -> 'talepler' -> 0 -> 'durum', 'talep_imza', j -> 'talepler' -> 0 -> 'imza') from (select public.sehir_eko_masa() j) q $q$);
reset role;
-- Kapatma anahtarı
update oyun.sehir_eko_ayar set aktif = false;
insert into zz_sonuc(adim, sonuc) select 'endeks_kapali', oyun.il_endeks(34::smallint) - 'nufus' - 'gsyh_kisi_usd';
update oyun.sehir_eko_ayar set aktif = true;
insert into zz_sonuc(adim, sonuc) select 'bildirimler', jsonb_agg(metin) from (select metin from oyun.bildirimler where metin like '%Şehir Ekonomi%' or metin like '%talebinizi%' or metin like '%talep etti%' order by id desc limit 6) b;
insert into zz_sonuc(adim, sonuc) select 'olaylar', jsonb_agg(metin) from (select metin from oyun.olaylar where il_id = 34 and tur = 'belediye' order by id desc limit 5) b;
insert into zz_sonuc(adim, sonuc) select 'izinler', jsonb_agg(p.proname || ':' || has_function_privilege('authenticated', p.oid, 'execute') || '/' || has_function_privilege('anon', p.oid, 'execute'))
  from pg_proc p where p.proname ~ '^(sehir_eko|mv_sehir|mv_makam|mv_not)' ;
select sn, adim, sonuc from zz_sonuc order by sn;
