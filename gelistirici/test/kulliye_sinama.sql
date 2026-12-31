-- Cumhurbaşkanlığı makam odaları ve Başdanışman sınaması. Canlının yapı kopyasında (tohum: parti_binasi_tohum.sql) çalışır; sonunda ROLLBACK. psql -h /tmp -U postgres -d tam -v ON_ERROR_STOP=1 -f test/kulliye_sinama.sql
begin;
set client_min_messages = notice;
create temp table s(n serial, ad text, ok boolean); 
create function pg_temp.u(k text) returns uuid language sql as $$ select id from oyun.profiller where kad = k $$;
create function pg_temp.gir(k text) returns void language sql as $$ select set_config('t.u', pg_temp.u(k)::text, true); $$;
create function pg_temp.d(p_ad text, p_ok boolean) returns void language plpgsql as $$ begin insert into s(ad, ok) values (p_ad, coalesce(p_ok, false)); if not coalesce(p_ok, false) then raise warning 'OLMADI: %', p_ad; end if; end $$;
create function pg_temp.hata(p_ad text, p_kad text, p_sql text, p_ara text) returns void language plpgsql as $$ begin perform pg_temp.gir(p_kad); execute p_sql; perform pg_temp.d(p_ad || ' (hata vermedi)', false); exception when others then perform pg_temp.d(p_ad || case when sqlerrm ilike '%' || p_ara || '%' then '' else ' -> ' || sqlerrm end, sqlerrm ilike '%' || p_ara || '%'); end $$;
create function pg_temp.son(k text) returns text language sql as $$ select metin from oyun.bildirimler where user_id = pg_temp.u(k) order by id desc limit 1 $$;
create function pg_temp.gun(n int, sa int) returns timestamptz language sql as $$ select (((oyun.simdi() at time zone 'Europe/Istanbul')::date + n) + make_interval(hours => sa)) at time zone 'Europe/Istanbul' $$;
do $t$
declare r jsonb; tid bigint; g bigint; n int; m int;
begin
  perform pg_temp.gir('deneme10'); perform pg_temp.d('kapalıyken görünmez', (kulliye_odalar() ->> 'acik') = 'false');
  update oyun.uzaktan_modul_ayar set acik = true where kod = 'kulliye';
  insert into oyun.makamlar(tur, user_id, parti_id, kaynak, bas) values ('cb', pg_temp.u('deneme10'), 900, 'secim', oyun.simdi() - interval '1 day');
  perform pg_temp.d('yeni CB bilgilendirilir', exists (select 1 from oyun.bildirimler where user_id = pg_temp.u('deneme10') and metin like '%Başdanışmanı atayabilirsin%'));
  insert into oyun.makamlar(tur, user_id, parti_id, bakanlik, kaynak, bas) values ('cb_yardimcisi', pg_temp.u('deneme11'), 900, '1', 'atama', oyun.simdi());
  r := kulliye_odalar(); perform pg_temp.d('dört oda', jsonb_array_length(r -> 'odalar') = 4); perform pg_temp.d('CB tanıtım görür', (r ->> 'tanit')::boolean and r ->> 'ben' = 'cb'); perform basd_tanitim_gordum(); perform pg_temp.d('tanıtım bir kez', not (kulliye_odalar() ->> 'tanit')::boolean);
  perform pg_temp.gir('deneme12'); r := kulliye_odalar(); perform pg_temp.d('sıradan oyuncu gezer', r ->> 'ben' is null and r -> 'gelen' = 'null'::jsonb and r #>> '{odalar,0,kisi,kad}' = 'deneme10' and r #>> '{odalar,1,kisi,kad}' = 'deneme11' and r #>> '{odalar,2,kisi}' is null);
  perform pg_temp.hata('başkası atayamaz', 'deneme12', $q$select basd_ata('deneme13')$q$, 'yalnız Cumhurbaşkanı');
  perform pg_temp.hata('kendini atayamaz', 'deneme10', $q$select basd_ata('deneme10')$q$, 'Kendini');
  perform pg_temp.hata('genel başkan önce ayrılır', 'deneme10', $q$select basd_ata('deneme1')$q$, 'genel başkanlığı');
  -- görevli aday: milletvekili + GBY + parti sözcüsü
  insert into oyun.makamlar(tur, user_id, il_id, parti_id, kaynak, bas) values ('mv', pg_temp.u('deneme13'), 6, 900, 'secim', oyun.simdi() - interval '2 days');
  insert into oyun.parti_gby(parti_id, sira, user_id, atama) values (900, 1, pg_temp.u('deneme13'), oyun.simdi()); insert into oyun.parti_sozcu(parti_id, user_id, atayan, zaman) values (900, pg_temp.u('deneme13'), pg_temp.u('deneme1'), oyun.simdi());
  perform pg_temp.gir('deneme10'); r := basd_adaylari('deneme13'); perform pg_temp.d('aday arama görevleri gösterir', jsonb_array_length(r) = 1 and jsonb_array_length(r #> '{0,gorevler}') = 3);
  perform basd_ata('deneme14'); perform basd_ata('deneme13'); perform pg_temp.d('eski teklif düşer', pg_temp.son('deneme14') like '%geri çekti%');
  perform pg_temp.hata('aynı kişiye iki kez', 'deneme10', $q$select basd_ata('deneme13')$q$, 'zaten yanıt bekliyor');
  perform pg_temp.d('aday bildirim alır', pg_temp.son('deneme13') like '%Başdanışmanlığı teklif etti%');
  perform pg_temp.gir('deneme13'); r := kulliye_odalar(); tid := (r #>> '{teklifim,id}')::bigint; perform pg_temp.d('aday teklifi ve görev tanımını görür', tid is not null and jsonb_array_length(r #> '{teklifim,gorevler}') = 3 and jsonb_array_length(r #> '{tarif,yapar}') > 2);
  perform pg_temp.hata('başkası yanıtlayamaz', 'deneme14', format('select basd_yanit(%s, true)', tid), 'sana ait değil');
  perform pg_temp.hata('görevliyken onaysız kabul olmaz', 'deneme13', format('select basd_yanit(%s, true)', tid), 'istifa etmeyi onayla');
  perform pg_temp.gir('deneme13'); perform basd_yanit(tid, true, true);
  perform pg_temp.d('görev başladı', oyun.basd_kim() = pg_temp.u('deneme13')); perform pg_temp.d('eski görevler bitti', not exists (select 1 from oyun.basd_gorevler(pg_temp.u('deneme13'))));
  perform pg_temp.d('unvan', oyun.unvan_hesap(pg_temp.u('deneme13')) = 'Cumhurbaşkanı Başdanışmanı'); perform pg_temp.d('maaş', oyun.makam_maasi('cb_basdanisman', null) > 0);
  perform pg_temp.d('görevlerim listesi', profil_gorevlerim()::text like '%Cumhurbaşkanı Başdanışmanı%'); perform pg_temp.d('durum çalışır', durum()::text like '%cb_basdanisman%');
  perform pg_temp.hata('ikinci kez yanıt yok', 'deneme13', format('select basd_yanit(%s, false)', tid), 'geçerli değil');
  -- randevu: vatandaş CB'den ister
  perform pg_temp.gir('deneme15'); r := gorusme_iste('deneme10', 'cb', 'vatandas', 'İlimizdeki okul yolu', 'Servis ücretleri çok arttı', pg_temp.gun(1, 21)); g := (r ->> 'id')::bigint;
  perform pg_temp.d('başdanışmana bildirim', pg_temp.son('deneme13') like '%randevu istendi%okul yolu%');
  perform pg_temp.hata('dışarıdan masa görünmez', 'deneme15', 'select basd_masa()', 'yalnız Cumhurbaşkanı ve Başdanışmanı'); perform pg_temp.hata('dışarıdan yanıt yok', 'deneme15', format($q$select basd_randevu_yanit(%s, 'kabul')$q$, g), 'yalnız Cumhurbaşkanı Başdanışmanı');
  perform pg_temp.gir('deneme13'); r := basd_masa(); perform pg_temp.d('masa: 1 talep', jsonb_array_length(r -> 'gelen') = 1 and r ->> 'ben' = 'basd'); 
  perform pg_temp.hata('gerekçesiz ret olmaz', 'deneme13', format($q$select basd_randevu_yanit(%s, 'red')$q$, g), 'gerekçe');
  -- görüşme saatleri
  perform pg_temp.hata('saatleri başdanışman değiştiremez', 'deneme13', $q$select basd_saat_ayarla('{1}', 600, 1200, null)$q$, 'yalnız Cumhurbaşkanı');
  perform pg_temp.gir('deneme10'); perform basd_saat_ayarla('{1,2,3,4,5,6,7}', 600, 1200, 'Sadece il konuları'); 
  perform pg_temp.gir('deneme13'); perform pg_temp.hata('saat dışı kabul olmaz', 'deneme13', format($q$select basd_randevu_yanit(%s, 'kabul')$q$, g), '10.00 – 20.00');
  perform pg_temp.d('hatadan sonra kimlik geri gelir', auth.uid() = pg_temp.u('deneme13'));
  perform pg_temp.gir('deneme13'); perform basd_randevu_yanit(g, 'karsi', 'O gün 19 uygun', pg_temp.gun(1, 19)); perform pg_temp.d('işlemden sonra kimlik başdanışman', auth.uid() = pg_temp.u('deneme13'));
  perform pg_temp.d('CB haberdar', pg_temp.son('deneme10') like 'Başdanışmanın%yeni saat önerdi%'); perform pg_temp.d('talep eden haberdar', pg_temp.son('deneme15') like 'Cumhurbaşkanı%başka bir saat önerdi%');
  perform pg_temp.gir('deneme15'); perform gorusme_karsi_yanit(g, true); perform pg_temp.d('görüşme CB ile kesinleşir', exists (select 1 from oyun.gorusme where id = g and durum = 'kabul' and muhatap = pg_temp.u('deneme10')));
  perform pg_temp.d('başdanışman odaya giremez', not oyun.gr_oda_okur(g, pg_temp.u('deneme13')));
  perform pg_temp.gir('deneme13'); r := basd_masa(); perform pg_temp.d('programda', jsonb_array_length(r -> 'program') = 1); perform basd_program_ilet(); perform pg_temp.d('program iletildi', pg_temp.son('deneme10') like '%görüşme programını iletti%19.00%'); perform pg_temp.hata('program 3 saatte bir', 'deneme13', 'select basd_program_ilet()', '3 saatte bir');
  -- kişisel görüşme gizli: CB'nin kendi adıyla (sıfatsız) istediği görüşme
  insert into oyun.gorusme(tur, durum, acan, acan_sifat, acan_unvan, muhatap, muhatap_sifat, muhatap_unvan, konu, bas, bit, olusturma) values ('randevu', 'kabul', pg_temp.u('deneme10'), 'vatandas', 'Vatandaş', pg_temp.u('deneme11'), 'cby', 'CBY', 'GİZLİ KONU', pg_temp.gun(2, 12), pg_temp.gun(2, 12) + interval '15 minutes', oyun.simdi()) returning id into g;
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) values (g, pg_temp.u('deneme10'), 'acan', true, oyun.simdi()), (g, pg_temp.u('deneme11'), 'muhatap', true, oyun.simdi());
  perform pg_temp.gir('deneme13'); perform pg_temp.d('kişisel konu sızmaz', basd_masa()::text not like '%GİZLİ KONU%' and basd_masa()::text like '%dolu%'); perform pg_temp.hata('kişisel görüşmeyi iptal edemez', 'deneme13', format($q$select basd_randevu_iptal(%s, 'olmaz böyle')$q$, g), 'ait değil'); perform pg_temp.gir('deneme10'); perform pg_temp.d('CB kendi konusunu görür', basd_masa()::text like '%GİZLİ KONU%');
  -- CB adına isteme
  perform pg_temp.gir('deneme13'); r := basd_randevu_iste('deneme1', 'gb:900', 'Haftalık değerlendirme', null, pg_temp.gun(3, 15)); g := (r ->> 'id')::bigint; perform pg_temp.d('CB adına istendi', exists (select 1 from oyun.gorusme where id = g and acan = pg_temp.u('deneme10') and acan_sifat = 'cb'));
  perform pg_temp.gir('deneme1'); perform gorusme_yanit(g, 'kabul'); perform pg_temp.d('yanıt başdanışmana gelir', pg_temp.son('deneme13') like '%kabul etti%');
  perform pg_temp.hata('gerekçesiz iptal olmaz', 'deneme13', format($q$select basd_randevu_iptal(%s, '')$q$, g), 'gerekçe'); perform pg_temp.gir('deneme13'); perform basd_randevu_iptal(g, 'Program değişti'); perform pg_temp.d('iptal edildi', (select durum from oyun.gorusme where id = g) = 'iptal'); perform pg_temp.d('defter', jsonb_array_length(basd_masa() -> 'defter') = 4);
  -- istifa ve yeniden atama, sonra başka görev
  perform basd_istifa(); perform pg_temp.d('istifa', oyun.basd_kim() is null and pg_temp.son('deneme10') like '%istifa etti%'); perform pg_temp.hata('istifadan sonra yetki yok', 'deneme13', 'select basd_program_ilet()', 'yalnız Cumhurbaşkanı Başdanışmanı');
  perform pg_temp.gir('deneme10'); perform basd_ata('deneme14'); perform pg_temp.gir('deneme14'); perform basd_yanit((kulliye_odalar() #>> '{teklifim,id}')::bigint, false); perform pg_temp.d('ret CB''ye gider', pg_temp.son('deneme10') like '%kabul etmedi%');
  perform pg_temp.gir('deneme10'); perform basd_ata('deneme14'); perform pg_temp.gir('deneme14'); perform basd_yanit((kulliye_odalar() #>> '{teklifim,id}')::bigint, true); perform pg_temp.d('görevsiz aday onaysız başlar', oyun.basd_kim() = pg_temp.u('deneme14'));
  insert into oyun.parti_gby(parti_id, sira, user_id, atama) values (900, 2, pg_temp.u('deneme14'), oyun.simdi()); perform pg_temp.d('GBY olunca düşer', oyun.basd_kim() is null and exists (select 1 from oyun.parti_gby where user_id = pg_temp.u('deneme14')));
  perform pg_temp.gir('deneme10'); perform basd_ata('deneme16'); perform pg_temp.gir('deneme16'); perform basd_yanit((kulliye_odalar() #>> '{teklifim,id}')::bigint, true);
  insert into oyun.makamlar(tur, user_id, il_id, parti_id, kaynak, bas) values ('mv', pg_temp.u('deneme16'), 6, 900, 'secim', oyun.simdi()); perform pg_temp.d('vekil seçilince düşer', oyun.basd_kim() is null);
  perform pg_temp.gir('deneme10'); perform basd_ata('deneme17'); perform pg_temp.gir('deneme17'); perform basd_yanit((kulliye_odalar() #>> '{teklifim,id}')::bigint, true); perform pg_temp.gir('deneme10'); perform basd_gorevden_al(); perform pg_temp.d('görevden alma', oyun.basd_kim() is null and pg_temp.son('deneme17') like '%Cumhurbaşkanı Başdanışmanlığı görevinden aldı%');
  perform basd_ata('deneme18'); perform pg_temp.gir('deneme18'); perform basd_yanit((kulliye_odalar() #>> '{teklifim,id}')::bigint, true); perform oyun.makam_bitir(id, oyun.simdi(), 'istifa') from oyun.makamlar where tur = 'cb' and bit is null; perform pg_temp.d('CB gidince biter', oyun.basd_kim() is null and pg_temp.son('deneme18') like '%değiştiği için%');
end $t$;
select count(*) filter (where ok) || ' / ' || count(*) sonuc from s; select ad from s where not ok;
rollback;
