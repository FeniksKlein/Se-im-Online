-- =====================================================================
--  09.12.2026 · YATIRIM TESİSLERİ (Ercan: "Bir kere kurup sabit gelir sağlayabilmek için yatırım amaçlı şeyler…
--  rüzgar türbini, güneş enerjisi tarlası… gerçekteki kira geliri gibi bir kere parayı kuruluma bağlayacak sonra her gün tahsil edecek." → "İşle")
--  Getiri sırası (kalıcı ilke): bankada mevduat < tesis (zahmetsiz) < aktif şirket (emek ister, Kademeli Getiri).
--  1) Katalog (yts_tip): 10 tesis; oranlar EN İYİ İLDEKİ günlük NET getiri. İl potansiyeli (yts_potansiyel) 0–1; 0 = bu ilde kurulamaz.
--  2) Kişi kademesi: oyuncunun bütün tesislerinin kurulum bedeli toplamına göre ilk 500 bin ×1 · 2 milyona kadar ×0,6 ·
--     5 milyona kadar ×0,35 · üstü ×0,2 (şirketlerdeki Kademeli Getiri'nin altında kalsın diye).
--  3) Gelir her gün 21.00'de (10.12.2026 Ercan: 00.30 yerine 21.00) tesis kasasında birikir; kasa en çok 7 günlük üretimi tutar, fazlası yanar. Oyuncu "Tahsil et" der.
--  4) Kaynak: enerji tesisleri (güneş, rüzgâr, jeotermal, HES, biyogaz) devlet alım garantisiyle HAZİNE'den ödenir — para yaratılmaz.
--     Tarife (%60–%130) Enerji Bakanı (yoksa Sanayi Bakanı) ya da Cumhurbaşkanı belirler; 7 günde bir, en çok 20 puan.
--     Günlük alım bütçesi tavanı var; aşılırsa bütün ödemeler aynı oranda küçülür. Hazine tabanın altına inerse alım garantisi
--     askıya alınır, elektrik piyasa fiyatından (%60) satılır. Maden, depo, soğuk hava ve zeytinlik gelirini piyasadan alır.
--  5) %15 stopaj (gelir vergisi) Hazine'ye. Kurulum bedelinin %30'u Hazine'ye (harç, lisans), kalanı oyundan silinir (ekipman).
--  6) İl kapasitesi: her ilde her türden sınırlı sayıda tesis. Doluluk arttıkça "kapasite primi" (en çok +%60) eklenir, prim Hazine'ye;
--     prim gelir getirmez → geç gelen için amorti uzar (ihale mantığı).
--  7) Hava ve mevsim: güneş/rüzgâr/HES günlük oynar (±%15–30) ve mevsimle değişir; maden %5 olasılıkla o gün durur, ilde
--     halk eylemi %100'e ulaşırsa ildeki madenler durur. Ömür 180 üretim günü; sonra verim yarıya iner, yenileme %30.
--  8) Tesis hakkı rütbeye göre (0/2/3/5/7/10); hesap en az 7 günlük olmalı. Devlete söküp satılabilir (kalan ömür × %50).
--  Ölçek: tick günde bir kez, tek UPDATE; dizinli; advisory lock; tekrar çalıştırılabilir.
--  Açılış: sinema/müzik gibi KAPALI başlar; son 3 günde girenlerin %60'ı bu sürüme (min_surum) geçince kendiliğinden açılır.
-- =====================================================================
create table if not exists oyun.yts_ayar (
  tek boolean primary key default true check (tek),
  aktif boolean not null default false, oto_ac boolean not null default true, oto_oran numeric not null default 0.6,
  min_surum text not null default '2026.12.09-12',
  tarife numeric not null default 1.0, tarife_at timestamptz, tarife_kim uuid, tarife_gerekce text,
  son_gun date, p jsonb not null default '{}'::jsonb);
insert into oyun.yts_ayar(tek) values (true) on conflict do nothing;
update oyun.yts_ayar set p = '{"stopaj":0.15,"harc":0.30,"kasa_gun":7,"omur":180,"yasli_verim":0.5,"yenile":0.30,"sokum":0.5,
  "prim_ust":0.6,"tarife_min":0.6,"tarife_max":1.3,"tarife_adim":0.2,"tarife_ara_gun":7,"piyasa_orani":0.6,
  "hazine_taban":100,"butce_milyar":25,"hesap_gun":7,"maden_durus":0.05,
  "d1":500000,"d2":2000000,"d3":5000000,"k1":1,"k2":0.6,"k3":0.35,"k4":0.2}'::jsonb || p;
-- 09.12.2026 akşam (Ercan: "150 binden başlamasın, daha yüksek rakamlardan başlasın; oyuncular para satın alıp kurabilsin"):
-- giriş 1 milyon ₺; kademe eşikleri fiyatlarla birlikte büyütüldü (aktif şirketin Kademeli Getiri'sinin altında kalır). Bir kez uygulanır.
do $fiyat2$ begin
  if exists (select 1 from oyun.yts_ayar where not (p ? 'fiyat_v2')) then
    update oyun.yts_ayar set p = p || '{"d1":1000000,"d2":5000000,"d3":15000000,"k1":1,"k2":0.45,"k3":0.2,"k4":0.1,"fiyat_v2":true}'::jsonb;
  end if;
end $fiyat2$;
create or replace function oyun.yts_p(k text) returns numeric language sql stable set search_path='' as $f$ select (p ->> k)::numeric from oyun.yts_ayar $f$;

create table if not exists oyun.yts_tip (
  kod text primary key, ad text not null, sinif text not null, kaynak text not null check (kaynak in ('hazine','piyasa')),
  bedel numeric not null check (bedel > 0), oran numeric not null check (oran > 0 and oran < 0.05), statu int not null default 1,
  degisken numeric not null default 0.05, mevsim text not null default 'yok', kapasite int not null, sira int not null default 0,
  aciklama text not null default '', aktif boolean not null default true);
insert into oyun.yts_tip(kod, ad, sinif, kaynak, bedel, oran, statu, degisken, mevsim, kapasite, sira, aciklama) values
  ('gunes_cati','Çatı güneş paneli (GES)','enerji','hazine',1000000,0.017,1,0.15,'gunes',20,1,'Küçük ama hızlı kendini öder. Kışın üretim düşer, yazın artar.'),
  ('biyogaz','Biyogaz tesisi','enerji','hazine',2500000,0.015,1,0.05,'yok',6,2,'Hayvan ve tarım atığından elektrik. Hava durumundan etkilenmez.'),
  ('gunes_arazi','Arazi güneş santrali (GES)','enerji','hazine',5000000,0.017,2,0.20,'gunes',6,3,'Güneşli illerde en iyi getiri. Mevsim ve bulut etkiler.'),
  ('ruzgar','Rüzgâr santrali (RES)','enerji','hazine',7500000,0.0135,2,0.30,'ruzgar',4,4,'Ege ve Trakya''da güçlü. Günlük oynaması en yüksek tesis.'),
  ('hes','Küçük hidroelektrik (HES)','enerji','hazine',10000000,0.014,3,0.10,'su',3,5,'Akarsuyu bol illerde. Baharda coşar, yaz sonunda düşer.'),
  ('jeotermal','Jeotermal santral (JES)','enerji','hazine',12000000,0.012,3,0.03,'yok',3,6,'Yalnız jeotermal kaynağı olan illerde. En istikrarlı tesis.'),
  ('zeytinlik','Zeytinlik','tarim','piyasa',1500000,0.011,1,0.08,'hasat',8,7,'Yalnız zeytin yetişen illerde. Hasat aylarında (Ekim–Ocak) gelir artar.'),
  ('soguk_depo','Soğuk hava deposu','ticari','piyasa',2000000,0.010,1,0.05,'yok',6,8,'Meyve ve sebze depolama kirası. Tarım illerinde daha dolu.'),
  ('depo','Lojistik deposu','ticari','piyasa',3000000,0.0085,1,0.03,'yok',6,9,'Kira gibi en güvenli gelir. Büyük ticaret şehirlerinde dolu.'),
  ('maden','Maden ruhsatı ve ocağı','maden','piyasa',20000000,0.022,3,0.10,'yok',2,10,'En yüksek getiri, en yüksek risk: denetimde durabilir, ilde halk eylemi %100''e ulaşırsa ocak kapanır.')
on conflict (kod) do update set ad = excluded.ad, sinif = excluded.sinif, kaynak = excluded.kaynak, statu = excluded.statu, degisken = excluded.degisken,
  mevsim = excluded.mevsim, sira = excluded.sira, aciklama = excluded.aciklama;
do $fiyat2t$ begin
  if not exists (select 1 from oyun.yts_tip where kod = 'gunes_cati' and bedel >= 1000000) and exists (select 1 from oyun.yts_ayar where (p ->> 'fiyat_v2') = 'true' and not (p ? 'fiyat_v2_tip')) then
    update oyun.yts_tip t set bedel = v.b from (values ('gunes_cati',1000000),('biyogaz',2500000),('gunes_arazi',5000000),('ruzgar',7500000),('hes',10000000),
      ('jeotermal',12000000),('zeytinlik',1500000),('soguk_depo',2000000),('depo',3000000),('maden',20000000)) v(k, b) where t.kod = v.k;
    update oyun.yts_ayar set p = p || '{"fiyat_v2_tip":true}'::jsonb;
  end if;
end $fiyat2t$;

-- Tür başına ömür (üretim günü). Büyük tesis kendini geç öder; ömrü uzun tutulur ki ömür boyu ~2 katını getirsin
-- (Ercan 09.12 akşam: "uygula" — aktif şirket hep önde kalsın, büyük tesis de kâr bıraksın). Boşsa ayardaki 'omur'.
alter table oyun.yts_tip add column if not exists omur int check (omur is null or omur between 30 and 1000);
update oyun.yts_tip t set omur = v.o from (values ('gunes_cati',180),('zeytinlik',240),('soguk_depo',300),('biyogaz',210),('depo',365),
  ('gunes_arazi',240),('ruzgar',365),('hes',400),('jeotermal',480),('maden',365)) v(k, o) where t.kod = v.k and t.omur is null;
create or replace function oyun.yts_omur(p_tip text) returns numeric language sql stable set search_path='' as $f$
  select coalesce((select omur from oyun.yts_tip where kod = p_tip), oyun.yts_p('omur')) $f$;

-- İl potansiyeli: 1 = en iyi; listede olmayan il için türün varsayılanı (yts_pot_varsayilan). 0 = kurulamaz.
create table if not exists oyun.yts_potansiyel (tip text not null references oyun.yts_tip(kod), il_id smallint not null references oyun.iller(id), pot numeric not null check (pot between 0 and 1), primary key (tip, il_id));
create or replace function oyun.yts_pot_varsayilan(p_tip text) returns numeric language sql immutable set search_path='' as $f$
  select case p_tip when 'gunes_cati' then 0.8 when 'gunes_arazi' then 0.8 when 'ruzgar' then 0.6 when 'hes' then 0.7 when 'jeotermal' then 0
    when 'zeytinlik' then 0 when 'maden' then 0.75 when 'depo' then 0.85 when 'soguk_depo' then 0.85 when 'biyogaz' then 0.85 else 0.8 end $f$;
insert into oyun.yts_potansiyel(tip, il_id, pot)
select x.tip, x.il::smallint, x.pot from (
  select 'gunes_cati' tip, unnest(array[42,7,70,33,15,32,48,63,47,27,1,68,51,65,31,20,9]) il, 1.0 pot union all
  select 'gunes_cati', unnest(array[53,61,8,28,52,67,74,57,37,55,81,78,29,14]), 0.65 union all
  select 'gunes_arazi', unnest(array[42,7,70,33,15,32,48,63,47,27,1,68,51,65,31,20,9]), 1.0 union all
  select 'gunes_arazi', unnest(array[53,61,8,28,52,67,74,57,37,55,81,78,29,14]), 0.65 union all
  select 'ruzgar', unnest(array[35,17,10,45,9,59,39,22,31]), 1.0 union all
  select 'ruzgar', unnest(array[48,34,42,58,80,46,5,16,64,3]), 0.8 union all
  select 'jeotermal', unnest(array[20,9,45]), 1.0 union all
  select 'jeotermal', unnest(array[35,43,3,17,50]), 0.8 union all
  select 'hes', unnest(array[8,53,61,28,52,25,23,62,12,29,46,1,21,63,24,75]), 1.0 union all
  select 'hes', unnest(array[42,70,68,51,40,18,79,6,26,71,66]), 0.4 union all
  select 'zeytinlik', unnest(array[9,35,45,48,10,17,31,27,79]), 1.0 union all
  select 'zeytinlik', unnest(array[16,33,7,20,46,63,47,2,80,1,77,54,59,72,56]), 0.8 union all
  select 'maden', unnest(array[67,45,43,23,58,26,10,8,37,48,3,20,17,64,29]), 1.0 union all
  select 'depo', unnest(array[34,41,6,35,16,33,27,42,38,59,54,45,1]), 1.0 union all
  select 'soguk_depo', unnest(array[7,33,1,31,35,45,16,32,51,42,60,9,48,3]), 1.0 union all
  select 'biyogaz', unnest(array[42,3,63,25,36,10,35,75,45,16]), 1.0
) x on conflict (tip, il_id) do nothing;
create or replace function oyun.yts_pot(p_tip text, p_il smallint) returns numeric language sql stable set search_path='' as $f$
  select coalesce((select pot from oyun.yts_potansiyel where tip = p_tip and il_id = p_il),
    case when p_tip in ('depo','soguk_depo') and (select mv from oyun.iller where id = p_il) <= 3 then 0.7 else oyun.yts_pot_varsayilan(p_tip) end) $f$;
-- İl kapasitesi: türün temel kapasitesi × potansiyel × il büyüklüğü (vekil sayısı)
create or replace function oyun.yts_kapasite(p_tip text, p_il smallint) returns int language sql stable set search_path='' as $f$
  select case when oyun.yts_pot(p_tip, p_il) <= 0 then 0 else
    greatest(1, ceil((select kapasite from oyun.yts_tip where kod = p_tip) * oyun.yts_pot(p_tip, p_il) * (1 + least((select mv from oyun.iller where id = p_il), 40) / 20.0)))::int end $f$;

create table if not exists oyun.yts_tesis (
  id bigint generated by default as identity primary key,
  sahip uuid not null references oyun.profiller(id), tip text not null references oyun.yts_tip(kod), il_id smallint not null references oyun.iller(id),
  bedel numeric not null, prim numeric not null default 0, kuruldu timestamptz not null,
  durum text not null default 'aktif' check (durum in ('aktif','sokuldu')),
  kasa numeric not null default 0, toplam_tahsil numeric not null default 0, uretim_gun int not null default 0,
  son_gun date, son_net numeric not null default 0, son_hava numeric, son_not text, son_tahsil timestamptz, yenileme int not null default 0, sokuldu timestamptz);
create index if not exists yts_tesis_sahip on oyun.yts_tesis(sahip) where durum = 'aktif';
create index if not exists yts_tesis_il on oyun.yts_tesis(il_id, tip) where durum = 'aktif';
create table if not exists oyun.yts_gun (gun date primary key, tesis int not null, hazine_tl numeric not null, piyasa_tl numeric not null,
  olcek numeric not null, tarife numeric not null, garanti boolean not null, yanan_tl numeric not null default 0);
create table if not exists oyun.yts_tarife_kayit (id bigint generated by default as identity primary key, zaman timestamptz not null, kim uuid not null, eski numeric not null, yeni numeric not null, gerekce text not null);
do $t$ declare r record; begin
  for r in select c.oid::regclass t from pg_class c join pg_namespace n on n.oid = c.relnamespace where n.nspname = 'oyun' and c.relkind = 'r' and c.relname like 'yts\_%' loop
    execute format('alter table %s enable row level security', r.t); execute format('revoke all on %s from public, anon, authenticated', r.t);
  end loop; end $t$;

-- ---------------------------------------------------------------- yardımcılar
-- Mevsim katsayısı (Türkiye saatine göre ay)
create or replace function oyun.yts_mevsim(p_mevsim text, p_gun date) returns numeric language sql immutable set search_path='' as $f$
  select case p_mevsim
    when 'gunes' then (array[0.8,0.88,0.96,1.05,1.12,1.15,1.15,1.12,1.05,0.96,0.88,0.8])[extract(month from p_gun)::int]
    when 'ruzgar' then (array[1.1,1.08,1.04,0.96,0.9,0.92,1.05,1.05,0.95,0.96,1.02,1.08])[extract(month from p_gun)::int]
    when 'su' then (array[0.95,1.05,1.2,1.3,1.2,1.0,0.8,0.7,0.75,0.85,0.95,1.0])[extract(month from p_gun)::int]
    when 'hasat' then (array[1.25,0.85,0.8,0.8,0.8,0.85,0.9,0.9,1.0,1.3,1.4,1.4])[extract(month from p_gun)::int]
    else 1 end $f$;
-- Günün havası: il ve tür için herkese aynı, gün içinde sabit (-1..1)
create or replace function oyun.yts_hava(p_tip text, p_il smallint, p_gun date) returns numeric language sql immutable set search_path='' as $f$
  select ((abs(hashtext(p_tip || ':' || p_il || ':' || p_gun)) % 2001) - 1000) / 1000.0 $f$;
-- Kişi kademesi: toplam kurulum bedeline göre ortalama çarpan
create or replace function oyun.yts_kademe(p_toplam numeric) returns numeric language sql stable set search_path='' as $f$
  select case when coalesce(p_toplam, 0) <= 0 then 1 else (
      least(p_toplam, oyun.yts_p('d1')) * oyun.yts_p('k1')
    + greatest(0, least(p_toplam, oyun.yts_p('d2')) - oyun.yts_p('d1')) * oyun.yts_p('k2')
    + greatest(0, least(p_toplam, oyun.yts_p('d3')) - oyun.yts_p('d2')) * oyun.yts_p('k3')
    + greatest(0, p_toplam - oyun.yts_p('d3')) * oyun.yts_p('k4')) / p_toplam end $f$;
create or replace function oyun.yts_toplam(u uuid) returns numeric language sql stable set search_path='' as $f$
  select coalesce(sum(bedel), 0) from oyun.yts_tesis where sahip = u and durum = 'aktif' $f$;
create or replace function oyun.yts_hak(u uuid) returns int language sql stable set search_path='' as $f$
  select (array[0,2,3,5,7,10])[least(greatest(oyun.statum(u), 0), 5) + 1] $f$;
-- Tarife yetkilisi: aktif Enerji bakanlığı (alan 'enerji') bakanı, yoksa Sanayi ve Teknoloji Bakanı; Cumhurbaşkanı her zaman
create or replace function oyun.yts_tarife_yetkili(u uuid) returns boolean language sql stable set search_path='' as $f$
  select u is not null and (u = oyun.makam_sahibi('cb', null, null)
    or u = coalesce((select oyun.makam_sahibi('bakan', b.kod, null) from oyun.bakanliklar b where b.aktif and b.alan = 'enerji' and oyun.makam_sahibi('bakan', b.kod, null) is not null order by b.sira limit 1),
                    oyun.makam_sahibi('bakan', 'sanayi', null))) $f$;
create or replace function oyun.yts_tarife_makam() returns text language sql stable set search_path='' as $f$
  select coalesce((select b.ad from oyun.bakanliklar b where b.aktif and b.alan = 'enerji' order by b.sira limit 1), 'Sanayi ve Teknoloji Bakanlığı') $f$;
create or replace function oyun.yts_garanti() returns boolean language sql stable set search_path='' as $f$
  select (select hazine from oyun.ulke where id = 1) >= oyun.yts_p('hazine_taban') $f$;
-- Bir tesisin bugünkü NOMİNAL günlük net getirisi (hava hariç, kişi kademesi dahil)
create or replace function oyun.yts_nominal(x oyun.yts_tesis, p_kademe numeric, p_gun date) returns numeric language sql stable set search_path='' as $f$
  select x.bedel * ty.oran * oyun.yts_pot(x.tip, x.il_id) * p_kademe * oyun.yts_mevsim(ty.mevsim, p_gun)
    * case when x.uretim_gun >= oyun.yts_omur(x.tip) then oyun.yts_p('yasli_verim') else 1 end
    * case when ty.kaynak = 'hazine' then (select case when oyun.yts_garanti() then tarife else oyun.yts_p('piyasa_orani') end from oyun.yts_ayar) else 1 end
  from oyun.yts_tip ty where ty.kod = x.tip $f$;
create or replace function oyun.yts_bugun() returns date language sql stable set search_path='' as $f$ select (oyun.simdi() at time zone 'Europe/Istanbul')::date $f$;

-- ---------------------------------------------------------------- günlük üretim (21.00, günde bir kez)
create or replace function oyun.yts_tick() returns jsonb language plpgsql set search_path='' as $f$
declare t timestamptz := oyun.simdi(); a oyun.yts_ayar; bugun date := (t at time zone 'Europe/Istanbul')::date; oran numeric;
  birim numeric := oyun.bakanlik_tl_birim(); grt boolean := oyun.yts_garanti(); hz numeric; pz numeric; yanan numeric; olcek numeric := 1; n int;
  stopaj numeric := oyun.yts_p('stopaj'); r record;
begin
  if not pg_try_advisory_xact_lock(927641) then return jsonb_build_object('kilitli', true); end if;
  select * into a from oyun.yts_ayar for update;
  -- kendiliğinden açılış (sinema/müzik ile aynı ölçü)
  if not a.aktif and a.oto_ac then
    select count(*) filter (where oyun.surum_sayi(i.surum) >= oyun.surum_sayi(a.min_surum))::numeric / nullif(count(*), 0) into oran
      from oyun.istemci_surum i where i.zaman > t - interval '3 days';
    if coalesce(oran, 0) >= a.oto_oran then
      update oyun.yts_ayar set aktif = true, oto_ac = false returning * into a;
      perform oyun.ajans_yayinla('yts:acilis', 'ekonomi', 'Yatırım tesisleri açıldı: güneş, rüzgâr, jeotermal, maden',
        'Oyuncular artık bir kez kurup her gün gelir toplayan tesislere yatırım yapabiliyor. Enerji tesisleri devlet alım garantisiyle Hazine''den ödenir.', '', 70, null, null, t);
      perform oyun.bildir(id, 'Yatırım Tesisleri açıldı (oyuncuların çoğu yeni sürüme geçti).', t) from oyun.profiller where yonetici;
    end if;
  end if;
  if a.son_gun is not distinct from bugun or (t at time zone 'Europe/Istanbul')::time < time '21:00' then return jsonb_build_object('bekle', true); end if;

  create temp table if not exists yts_tmp (id bigint primary key, kaynak text, ekle numeric, hava numeric, notu text) on commit drop;
  truncate yts_tmp;
  insert into yts_tmp(id, kaynak, ekle, hava, notu)
  select x.id, ty.kaynak,
    greatest(0, least(nom * hv * dur, oyun.yts_p('kasa_gun') * nom - x.kasa)),
    hv * dur,
    case when dur = 0 and ty.kod = 'maden' and eylem then 'İlde halk eylemi %100''e ulaştı; ocak bugün kapalı.'
         when dur = 0 then 'Denetim nedeniyle ocak bugün çalışmadı.'
         when nom * hv > oyun.yts_p('kasa_gun') * nom - x.kasa then 'Kasa doldu; tahsil etmediğin için üretimin bir kısmı yandı.' end
  from oyun.yts_tesis x join oyun.yts_tip ty on ty.kod = x.tip
  join lateral (select oyun.yts_kademe(oyun.yts_toplam(x.sahip)) k) kd on true
  join lateral (select oyun.yts_nominal(x, kd.k, bugun) nom) nm on true
  join lateral (select greatest(0.2, 1 + ty.degisken * oyun.yts_hava(ty.kod, x.il_id, bugun)) hv,
                       exists (select 1 from oyun.sokak_eylem e where e.il_id = x.il_id and e.durum = 'aktif' and coalesce(e.seviye, 0) >= 100) eylem) hvx on true
  join lateral (select case when ty.kod = 'maden' and (hvx.eylem or (abs(hashtext('maden:' || x.id || ':' || bugun)) % 1000) < oyun.yts_p('maden_durus') * 1000) then 0 else 1 end dur) dr on true
  where x.durum = 'aktif' and x.son_gun is distinct from bugun and x.kuruldu < t - interval '6 hours';
  get diagnostics n = row_count;

  select coalesce(sum(ekle) filter (where kaynak = 'hazine'), 0), coalesce(sum(ekle) filter (where kaynak = 'piyasa'), 0) into hz, pz from yts_tmp;
  -- günlük alım bütçesi tavanı (net Hazine maliyeti)
  if hz > oyun.yts_p('butce_milyar') * birim then olcek := oyun.yts_p('butce_milyar') * birim / hz; end if;
  update yts_tmp set ekle = round(ekle * olcek), notu = coalesce(notu, format('Alım garantisi bütçesi yetmedi; bugün ödemeler %%%s.', round(olcek * 100))) where kaynak = 'hazine' and olcek < 1;
  update yts_tmp set ekle = round(ekle) where kaynak = 'piyasa' or olcek >= 1;
  select coalesce(sum(ekle) filter (where kaynak = 'hazine'), 0), coalesce(sum(ekle) filter (where kaynak = 'piyasa'), 0) into hz, pz from yts_tmp;

  update oyun.yts_tesis x set kasa = x.kasa + m.ekle, son_gun = bugun, son_net = m.ekle, son_hava = round(m.hava, 3), son_not = m.notu, uretim_gun = x.uretim_gun + 1
    from yts_tmp m where m.id = x.id;
  -- Hazine: enerji alımının net maliyeti (stopaj zaten Hazine'de kalır) eksi; piyasa tesislerinin stopajı artı
  if hz > 0 then perform oyun.hazine_kaydet('yatirim_tesis', -hz / birim, format('Yenilenebilir enerji alım garantisi (%s tesis)', n)); end if;
  if pz > 0 then perform oyun.hazine_kaydet('yatirim_tesis', pz * stopaj / (1 - stopaj) / birim, 'Yatırım tesisleri gelir stopajı (maden, depo, tarım)'); end if;
  insert into oyun.yts_gun(gun, tesis, hazine_tl, piyasa_tl, olcek, tarife, garanti) values (bugun, n, hz, pz, olcek, a.tarife, grt)
    on conflict (gun) do update set tesis = excluded.tesis, hazine_tl = excluded.hazine_tl, piyasa_tl = excluded.piyasa_tl, olcek = excluded.olcek;
  update oyun.yts_ayar set son_gun = bugun;
  -- Kasası dolan tesislerin sahiplerine 3 günde bir hatırlatma
  for r in select x.sahip, count(*) c from oyun.yts_tesis x join yts_tmp m on m.id = x.id where m.notu like 'Kasa doldu%'
      group by x.sahip limit 500 loop
    begin
      if not exists (select 1 from oyun.bildirimler b where b.user_id = r.sahip and b.metin like '⚡ Tesis kasan doldu%' and b.zaman > t - interval '3 days') then
        perform oyun.bildir(r.sahip, format('⚡ Tesis kasan doldu: %s tesisinin üretimi yanıyor. Ekonomi › Yatırım tesisleri ekranından tahsil et.', r.c), t);
      end if;
    exception when others then null; end;
  end loop;
  return jsonb_build_object('gun', bugun, 'tesis', n, 'hazine_tl', hz, 'piyasa_tl', pz, 'olcek', olcek);
end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('yatirim_tesis', 'select oyun.yts_tick()', 10, 4, 139, true)
  on conflict (adim) do update set komut = excluded.komut, aktif = true;

-- ---------------------------------------------------------------- işlemler
create or replace function oyun.yts_kur_bedel(p_tip text, p_il smallint, out bedel numeric, out prim numeric, out dolu int, out kap int) language sql stable set search_path='' as $f$
  select ty.bedel, round(ty.bedel * oyun.yts_p('prim_ust') * least(1, d.dolu::numeric / greatest(k.kap, 1))), d.dolu, k.kap
  from oyun.yts_tip ty, lateral (select count(*)::int dolu from oyun.yts_tesis where il_id = p_il and tip = p_tip and durum = 'aktif') d,
       lateral (select oyun.yts_kapasite(p_tip, p_il) kap) k where ty.kod = p_tip $f$;

create or replace function oyun.yts_islem(u uuid, p_islem text, v jsonb) returns jsonb language plpgsql set search_path='' as $f$
declare t timestamptz := oyun.simdi(); a oyun.yts_ayar; ty oyun.yts_tip; x oyun.yts_tesis; il smallint; kb record; birim numeric := oyun.bakanlik_tl_birim();
  n numeric; g text; top numeric := 0; c int := 0; ilad text; stopaj numeric := oyun.yts_p('stopaj');
begin
  select * into a from oyun.yts_ayar;
  if p_islem = 'yonet_ac' then
    if not coalesce((select yonetici from oyun.profiller where id = u), false) then raise exception 'Yalnız yönetici açabilir.'; end if;
    update oyun.yts_ayar set aktif = true, oto_ac = false; return jsonb_build_object('tamam', true);
  end if;
  if not a.aktif and not coalesce((select yonetici from oyun.profiller where id = u), false) then raise exception 'Yatırım tesisleri henüz açılmadı.'; end if;

  if p_islem = 'kur' then
    select * into ty from oyun.yts_tip where kod = v ->> 'tip' and aktif;
    il := (v ->> 'il')::smallint; select ad into ilad from oyun.iller where id = il;
    if ty.kod is null or ilad is null then raise exception 'Geçersiz tesis ya da il.'; end if;
    if (select olusturma from oyun.profiller where id = u) > t - make_interval(days => oyun.yts_p('hesap_gun')::int) then
      raise exception 'Tesis kurmak için hesabının en az % günlük olması gerekir.', oyun.yts_p('hesap_gun'); end if;
    if oyun.statum(u) < ty.statu then raise exception 'Bu tesis için en az "%" rütbesi gerekir.', oyun.statu_ad(ty.statu); end if;
    if (select count(*) from oyun.yts_tesis where sahip = u and durum = 'aktif') >= oyun.yts_hak(u) then
      raise exception 'Rütbenle en çok % tesisin olabilir. Kıdemin arttıkça hakkın artar.', oyun.yts_hak(u); end if;
    perform pg_advisory_xact_lock(927642, il);
    select * into kb from oyun.yts_kur_bedel(ty.kod, il);
    if kb.kap <= 0 then raise exception '% bu tesis için uygun değil. Başka bir il seç.', ilad; end if;
    if kb.dolu >= kb.kap then raise exception '% ilinde bu türün kapasitesi doldu (% / %). Başka bir il seç.', ilad, kb.dolu, kb.kap; end if;
    perform oyun.para_islem(u, -(kb.bedel + kb.prim), 'tesis', format('%s kurulumu · %s', ty.ad, ilad), t, 0);
    perform oyun.hazine_kaydet('yatirim_tesis', (kb.bedel * oyun.yts_p('harc') + kb.prim) / birim, format('%s lisans, harç ve kapasite primi · %s', ty.ad, ilad));
    insert into oyun.yts_tesis(sahip, tip, il_id, bedel, prim, kuruldu) values (u, ty.kod, il, kb.bedel, kb.prim, t) returning * into x;
    if kb.bedel >= 5000000 then
      perform oyun.ajans_yayinla('yts:kur:' || x.id, 'ekonomi', format('Yeni yatırım: %s (%s)', ty.ad, ilad),
        format('%s %s ilinde %s kurdu.', oyun.vyt_ad(u), ilad, lower(ty.ad)), '', 30, null, il, t);
    end if;
    return jsonb_build_object('tamam', true, 'id', x.id, 'odenen', kb.bedel + kb.prim);

  elsif p_islem = 'tahsil' then
    for x in select * from oyun.yts_tesis where sahip = u and durum = 'aktif' and kasa >= 1 and (v ->> 'tesis' is null or id = (v ->> 'tesis')::bigint) for update loop
      top := top + x.kasa; c := c + 1;
      update oyun.yts_tesis set kasa = 0, toplam_tahsil = toplam_tahsil + x.kasa, son_tahsil = t where id = x.id;
    end loop;
    if c = 0 then raise exception 'Tahsil edilecek birikmiş gelir yok.'; end if;
    perform oyun.para_islem(u, round(top), 'tesis', format('Yatırım tesisi geliri (%s tesis)', c), t, round(top * stopaj / (1 - stopaj)));
    return jsonb_build_object('tamam', true, 'tutar', round(top), 'tesis', c);

  elsif p_islem in ('yenile','sok') then
    select * into x from oyun.yts_tesis where id = (v ->> 'tesis')::bigint and sahip = u and durum = 'aktif' for update;
    if x.id is null then raise exception 'Böyle bir tesisin yok.'; end if;
    select * into ty from oyun.yts_tip where kod = x.tip;
    if p_islem = 'yenile' then
      if x.uretim_gun < oyun.yts_omur(x.tip) * 0.5 then raise exception 'Tesis ömrünün yarısını doldurmadan yenilenemez.'; end if;
      n := round(x.bedel * oyun.yts_p('yenile'));
      perform oyun.para_islem(u, -n, 'tesis', format('%s yenileme', ty.ad), t, 0);
      perform oyun.hazine_kaydet('yatirim_tesis', n * oyun.yts_p('harc') / birim, format('%s yenileme harcı', ty.ad));
      update oyun.yts_tesis set uretim_gun = 0, yenileme = yenileme + 1 where id = x.id;
      return jsonb_build_object('tamam', true, 'odenen', n);
    end if;
    n := round(x.bedel * oyun.yts_p('sokum') * greatest(0, 1 - x.uretim_gun / oyun.yts_omur(x.tip)));
    top := x.kasa;
    update oyun.yts_tesis set durum = 'sokuldu', sokuldu = t, kasa = 0, toplam_tahsil = toplam_tahsil + top where id = x.id;
    if top + n >= 1 then perform oyun.para_islem(u, round(top + n), 'tesis', format('%s söküm bedeli ve kalan gelir', ty.ad), t, round(top * stopaj / (1 - stopaj))); end if;
    if n > 0 then perform oyun.hazine_kaydet('yatirim_tesis', -n / birim, format('%s söküm bedeli (devlet satın aldı)', ty.ad)); end if;
    return jsonb_build_object('tamam', true, 'sokum', n, 'kasa', top);

  elsif p_islem = 'tarife' then
    if not oyun.yts_tarife_yetkili(u) then raise exception 'Alım tarifesini yalnız ilgili bakan (%) ya da Cumhurbaşkanı belirler.', oyun.yts_tarife_makam(); end if;
    n := round((v ->> 'oran')::numeric, 2); g := btrim(coalesce(v ->> 'gerekce', ''));
    if n is null or n < oyun.yts_p('tarife_min') or n > oyun.yts_p('tarife_max') then raise exception 'Tarife %%% ile %%% arasında olabilir.', oyun.yts_p('tarife_min') * 100, oyun.yts_p('tarife_max') * 100; end if;
    if abs(n - a.tarife) > oyun.yts_p('tarife_adim') + 0.0001 then raise exception 'Tarife bir seferde en çok % puan değişebilir.', oyun.yts_p('tarife_adim') * 100; end if;
    if n = a.tarife then raise exception 'Tarife zaten bu düzeyde.'; end if;
    if a.tarife_at is not null and a.tarife_at > t - make_interval(days => oyun.yts_p('tarife_ara_gun')::int) then
      raise exception 'Tarife % günde bir değiştirilebilir. Sonraki: %', oyun.yts_p('tarife_ara_gun'), to_char((a.tarife_at + make_interval(days => oyun.yts_p('tarife_ara_gun')::int)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
    if char_length(g) not between 30 and 600 or oyun.kufurlu(g) then raise exception 'Gerekçe 30 ile 600 karakter arasında ve uygun olmalı.'; end if;
    insert into oyun.yts_tarife_kayit(zaman, kim, eski, yeni, gerekce) values (t, u, a.tarife, n, g);
    update oyun.yts_ayar set tarife = n, tarife_at = t, tarife_kim = u, tarife_gerekce = g;
    perform oyun.ajans_yayinla('yts:tarife:' || to_char(t, 'YYYYMMDDHH24MI'), 'ekonomi',
      format('Yenilenebilir enerji alım tarifesi %s: %%%s → %%%s', case when n > a.tarife then 'yükseldi' else 'düştü' end, round(a.tarife * 100), round(n * 100)),
      format('%s elektrik alım garantisi tarifesini %%%s → %%%s olarak belirledi. Gerekçe: %s', oyun.vyt_ad(u), round(a.tarife * 100), round(n * 100), left(g, 240)), '', 65, null, null, t);
    perform oyun.bildir(s.sahip, format('⚡ Enerji alım tarifesi %%%s → %%%s oldu. Güneş, rüzgâr, HES, jeotermal ve biyogaz gelirin yarından itibaren buna göre hesaplanır.', round(a.tarife * 100), round(n * 100)), t)
      from (select distinct x2.sahip from oyun.yts_tesis x2 join oyun.yts_tip t2 on t2.kod = x2.tip where x2.durum = 'aktif' and t2.kaynak = 'hazine' and x2.sahip <> u) s;
    return jsonb_build_object('tamam', true, 'tarife', n);
  end if;
  raise exception 'Geçersiz işlem.';
end $f$;

-- ---------------------------------------------------------------- oyuncu RPC'leri
create or replace function public.tesis_durum(p_il smallint default null) returns jsonb language plpgsql stable security definer set search_path='' as $f$
declare p oyun.profiller := oyun.profilim(); u uuid := p.id; t timestamptz := oyun.simdi(); a oyun.yts_ayar; il smallint := coalesce(p_il, p.il_id);
  gun date := (t at time zone 'Europe/Istanbul')::date; top numeric := oyun.yts_toplam(u); kd numeric;
begin
  select * into a from oyun.yts_ayar; kd := oyun.yts_kademe(top);
  return jsonb_build_object('simdi', t, 'aktif', a.aktif, 'yonetici', coalesce(p.yonetici, false), 'il', il, 'il_ad', (select ad from oyun.iller where id = il),
    'p', a.p, 'tarife', a.tarife, 'tarife_at', a.tarife_at, 'tarife_gerekce', a.tarife_gerekce, 'tarife_kim', oyun.vyt_ad(a.tarife_kim),
    'tarife_makam', oyun.yts_tarife_makam(), 'tarife_yetkili', oyun.yts_tarife_yetkili(u), 'garanti', oyun.yts_garanti(),
    'statu', oyun.statum(u), 'statu_ad', oyun.statu_ad(oyun.statum(u)), 'hak', oyun.yts_hak(u),
    'hesap_gun_ok', p.olusturma <= t - make_interval(days => oyun.yts_p('hesap_gun')::int),
    'toplam_bedel', top, 'kademe', round(kd, 4), 'para', (select para from oyun.cuzdan where user_id = u),
    'iller', (select jsonb_agg(jsonb_build_object('id', id, 'ad', ad) order by ad) from oyun.iller),
    'katalog', (select jsonb_agg(jsonb_build_object('kod', ty.kod, 'ad', ty.ad, 'sinif', ty.sinif, 'kaynak', ty.kaynak, 'oran', ty.oran, 'statu', ty.statu,
        'statu_ad', oyun.statu_ad(ty.statu), 'aciklama', ty.aciklama, 'degisken', ty.degisken, 'mevsim', oyun.yts_mevsim(ty.mevsim, gun),
        'pot', oyun.yts_pot(ty.kod, il), 'omur', oyun.yts_omur(ty.kod), 'bedel', kb.bedel, 'prim', kb.prim, 'dolu', kb.dolu, 'kap', kb.kap,
        -- kurarsa: yeni kademeyle bu tesisin günlük net tahmini ve amorti
        'tahmin', round(ty.bedel * ty.oran * oyun.yts_pot(ty.kod, il) * oyun.yts_mevsim(ty.mevsim, gun)
            * ((top + ty.bedel) * oyun.yts_kademe(top + ty.bedel) - top * kd) / ty.bedel
            * case when ty.kaynak = 'hazine' then case when oyun.yts_garanti() then a.tarife else oyun.yts_p('piyasa_orani') end else 1 end))
        order by ty.sira) from oyun.yts_tip ty, lateral oyun.yts_kur_bedel(ty.kod, il) kb where ty.aktif),
    'tesislerim', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'tip', x.tip, 'ad', ty.ad, 'il', i.ad, 'bedel', x.bedel, 'prim', x.prim, 'kasa', x.kasa,
        'tavan', round(oyun.yts_p('kasa_gun') * oyun.yts_nominal(x, kd, gun)), 'gunluk', round(oyun.yts_nominal(x, kd, gun)),
        'son_net', x.son_net, 'son_hava', x.son_hava, 'son_not', x.son_not, 'toplam', x.toplam_tahsil, 'uretim_gun', x.uretim_gun,
        'kuruldu', x.kuruldu, 'yenileme', x.yenileme, 'kaynak', ty.kaynak,
        'omur', oyun.yts_omur(x.tip), 'sokum', round(x.bedel * oyun.yts_p('sokum') * greatest(0, 1 - x.uretim_gun / oyun.yts_omur(x.tip))), 'yenile_bedel', round(x.bedel * oyun.yts_p('yenile')))
        order by x.id), '[]'::jsonb)
      from oyun.yts_tesis x join oyun.yts_tip ty on ty.kod = x.tip join oyun.iller i on i.id = x.il_id where x.sahip = u and x.durum = 'aktif'),
    'dun', (select jsonb_build_object('gun', g.gun, 'tesis', g.tesis, 'hazine_tl', g.hazine_tl, 'piyasa_tl', g.piyasa_tl, 'olcek', g.olcek) from oyun.yts_gun g order by g.gun desc limit 1),
    'tarife_gecmis', (select coalesce(jsonb_agg(jsonb_build_object('zaman', k.zaman, 'kim', oyun.vyt_ad(k.kim), 'eski', k.eski, 'yeni', k.yeni, 'gerekce', k.gerekce) order by k.id desc), '[]'::jsonb)
      from (select * from oyun.yts_tarife_kayit order by id desc limit 5) k));
end $f$;
create or replace function public.tesis_islem(p_islem text, p_veri jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer set search_path='' as $f$
declare p oyun.profiller := oyun.profilim(); v jsonb := coalesce(p_veri, '{}'::jsonb);
begin
  if jsonb_typeof(v) <> 'object' then raise exception 'Veri hatalı.'; end if;
  return oyun.yts_islem(p.id, p_islem, v);
end $f$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname like 'yts\_%') or (n.nspname = 'public' and p.proname in ('tesis_durum','tesis_islem')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
end $yetki$;
