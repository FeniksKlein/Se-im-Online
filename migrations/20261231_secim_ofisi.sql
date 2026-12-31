-- 31.12.2026 · SEÇİM OFİSİ (Ercan: "Milletvekili ve belediye başkanı adayları seçim sürecinde seçim ofisi açabilsin parayla. Misafir kabul edebilsin halk buluşması yapabilsin
-- vaatlerini açıklayabilsin basınla buluşma ayarlayabilsin … eklenti alabilsin insanları seçim ofisine davet edebilsin"; ön izlemeyi gördü, fiyatları ve bağımsız aday ofisiyle birleşmeyi onayladı: "Evet")
-- Ekran: www/secim_ofisi.js (window.OFS). Görseller docs/ofis/, kaynağı gelistirici/ofis/. zz_20261231_oneri_paketi_4 (bag_ofis_*), bulusma_foto (ani_*) ve randevu_push_tick'ten SONRA çalışır. Yinelenebilir.
-- KALICI KURALLAR
--  1) Ofisin ve etkinliklerin oya, kıdeme, paraya ETKİSİ YOKTUR; hiçbir yerde para kazandırmaz. Oyu gerçek oyuncular verir (Ercan, 11.12.2026).
--  2) Ofis tek seçimliktir, sandık kapanınca kapanır; eşya oyuncuda kalır, sonraki ofisine kendiliğinden yerleşir. Türk bayrağı, Atatürk portresi ve parti bayrağı ücretsizdir.
--  3) Eşitlik yüzünden yinelenen seçimde ya da 3 gün içinde aynı ilde aynı seçim için ofis ücretsiz yeniden açılır.
--  4) Bağımsız MV ve belediye adayının bağış kasası ve gönüllüleri (bag_ofis_*) bu ofisin içindedir; para adaya geçmez, yalnız afiş, miting ve otobüste kullanılır. Bağımsız CB adayının ofisi eskisi gibi ayrıdır (14.01.2027).
--  5) Bir oyuncuya günde en çok 5 ofis daveti ve 3 halk buluşması duyurusu gider; aynı ofis aynı kişiyi günde bir kez çağırır.
-- Açma: update oyun.uzaktan_modul_ayar set acik = true where kod = 'secim_ofisi';   (kapalıyken yalnız yöneticiler görür; kapatınca hiçbir şey silinmez)
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('secim_ofisi', 'Seçim Ofisi', false, 'Milletvekili ve belediye başkanı adaylarının seçim ofisi: davet, halk buluşması, basın, vaat, ofis eşyaları. Kapatılınca ekran görünmez; ofisler, eşyalar ve bağışlar silinmez.') on conflict (kod) do nothing;

/* ================= tablolar ================= */
create table if not exists oyun.ofs_ayar(id boolean primary key default true check (id), halk_ucret numeric not null default 2500, basin_ucret numeric not null default 2500, etk_dk int not null default 30, davet_kat int not null default 4, kisi_davet int not null default 5, kisi_duyuru int not null default 3, basin_kurum int not null default 5);
insert into oyun.ofs_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.ofs_duzey(kod smallint primary key, ad text not null, fiyat numeric not null check (fiyat >= 0), misafir int not null, halk int not null, aciklama text not null);
insert into oyun.ofs_duzey values (1, 'Mahalle ofisi', 12000, 6, 30, 'Dükkândan çevrilmiş sade bir ofis.'), (2, 'Cadde ofisi', 30000, 10, 60, 'Ahşap kaplamalı, aydınlık bir ofis.'), (3, 'Büyük seçim merkezi', 75000, 16, 120, 'Ceviz duvar, mermer zemin.') on conflict (kod) do nothing;
create table if not exists oyun.ofs_urun(kod text primary key, ad text not null, fiyat numeric not null check (fiyat >= 0), aciklama text not null, sira int not null, aktif boolean not null default true);
insert into oyun.ofs_urun(kod, ad, fiyat, aciklama, sira) values ('bayrak_tr', 'Türk bayrağı', 0, 'Paha biçilemez.', 1), ('ata', 'Atatürk portresi', 0, 'Paha biçilemez.', 2), ('bayrak_p', 'Parti bayrağı', 0, 'Partinin renginde. Bağımsız adayda durmaz.', 3),
  ('pano', 'Aday panosu', 12000, 'Adın ve sloganın arkanda durur, her fotoğrafta görünür.', 4), ('ekran', 'Vaat ekranı', 18000, 'Verdiğin vaatler duvarda döner.', 5), ('kursu', 'Kürsü ve mikrofonlar', 16000, 'Basın buluşmasına 5 kuruluş daha çağırırsın.', 6),
  ('koltuk', 'Deri oturma grubu', 14000, 'Aynı anda 4 misafir daha ağırlarsın.', 7), ('cay', 'Çay ocağı ve semaver', 7500, 'Gelen misafire çay ikram edersin.', 8), ('masa', 'Karşılama masası', 5500, 'Broşür ve rozet. Yalnız görünüş.', 9),
  ('hali', 'Ofis halısı', 6000, 'Yalnız görünüş.', 10), ('bitki', 'İki salon bitkisi', 4500, 'Yalnız görünüş.', 11), ('flama', 'Parti flamaları', 3000, 'Partinin renginde, tavanda.', 12), ('isik', 'Halka avizeler', 9500, 'Ofise sıcak ışık verir.', 13) on conflict (kod) do nothing;
create table if not exists oyun.ofs_esya(user_id uuid not null references oyun.profiller(id) on delete cascade, urun text not null references oyun.ofs_urun(kod), fiyat numeric not null, alinma timestamptz not null, primary key (user_id, urun));
create table if not exists oyun.ofs(id bigint generated always as identity primary key, aday uuid not null references oyun.profiller(id) on delete cascade, donem text not null, grup text not null check (grup in ('bel','mv')), il_id smallint references oyun.iller(id), duzey smallint not null references oyun.ofs_duzey(kod), odenen numeric not null default 0,
  acilis timestamptz not null, durum text not null default 'acik' check (durum in ('acik','kapandi')), kapanis timestamptz, kapi boolean not null default false, slogan text check (char_length(slogan) <= 32), adaysiz timestamptz, bag_id bigint references oyun.bag_ofis(id) on delete set null, vaat_at timestamptz, ikram_at timestamptz, unique (aday, donem, grup));
create unique index if not exists ofs_tek_acik on oyun.ofs(aday) where durum = 'acik'; create index if not exists ofs_il_acik on oyun.ofs(il_id) where durum = 'acik';
-- ziyaret: son = son görülme (2 dakikadan yeniyse içeride), ses = son sözü
create table if not exists oyun.ofs_ziyaret(ofis_id bigint not null references oyun.ofs(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, ilk timestamptz not null, son timestamptz not null, ses timestamptz, defter text check (char_length(defter) <= 160), defter_at timestamptz, yasak boolean not null default false, primary key (ofis_id, user_id));
create index if not exists ofs_ziyaret_son on oyun.ofs_ziyaret(ofis_id, son desc); create index if not exists ofs_ziyaret_u on oyun.ofs_ziyaret(user_id);
create table if not exists oyun.ofs_davet(id bigint generated always as identity primary key, ofis_id bigint not null references oyun.ofs(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, gun date not null, zaman timestamptz not null, saat timestamptz, durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','red')), hatirlat boolean not null default false, unique (ofis_id, user_id, gun));
create index if not exists ofs_davet_u on oyun.ofs_davet(user_id, zaman desc); create index if not exists ofs_davet_saat on oyun.ofs_davet(saat) where durum = 'kabul' and not hatirlat;
create table if not exists oyun.ofs_etkinlik(id bigint generated always as identity primary key, ofis_id bigint not null references oyun.ofs(id) on delete cascade, tur text not null check (tur in ('halk','basin')), konu text not null check (char_length(konu) <= 60), bas timestamptz not null, bit timestamptz not null, bedel numeric not null, durum text not null default 'planli' check (durum in ('planli','bitti','iptal')), hatirlat boolean not null default false, en_cok int not null default 0, zaman timestamptz not null);
create index if not exists ofs_etk_o on oyun.ofs_etkinlik(ofis_id, id desc); create index if not exists ofs_etk_bas on oyun.ofs_etkinlik(bas) where durum = 'planli';
create table if not exists oyun.ofs_etk_kisi(etk_id bigint not null references oyun.ofs_etkinlik(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, basin boolean not null default false, kurum text, gelecek boolean not null default false, primary key (etk_id, user_id)); create index if not exists ofs_etk_kisi_u on oyun.ofs_etk_kisi(user_id);
create table if not exists oyun.ofs_mesaj(id bigint generated always as identity primary key, ofis_id bigint not null references oyun.ofs(id) on delete cascade, etk_id bigint references oyun.ofs_etkinlik(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null check (tur in ('soz','soru','cevap','ikram')), metin text not null check (char_length(metin) <= 500), kurum text, soru_id bigint references oyun.ofs_mesaj(id) on delete cascade, zaman timestamptz not null, gizli boolean not null default false);
create index if not exists ofs_mesaj_o on oyun.ofs_mesaj(ofis_id, id desc); create index if not exists ofs_mesaj_u on oyun.ofs_mesaj(user_id); create unique index if not exists ofs_mesaj_cevap on oyun.ofs_mesaj(soru_id) where soru_id is not null;
create table if not exists oyun.ofs_duyuru_gun(user_id uuid not null references oyun.profiller(id) on delete cascade, gun date not null, say int not null default 1, primary key (user_id, gun));
create table if not exists oyun.ofs_cekim(id bigint generated always as identity primary key, ofis_id bigint not null references oyun.ofs(id) on delete cascade, zaman timestamptz not null); create index if not exists ofs_cekim_o on oyun.ofs_cekim(ofis_id, zaman desc);
do $r$ declare x text; begin
  foreach x in array array['ofs_ayar','ofs_duzey','ofs_urun','ofs_esya','ofs','ofs_ziyaret','ofs_davet','ofs_etkinlik','ofs_etk_kisi','ofs_mesaj','ofs_duyuru_gun','ofs_cekim'] loop execute format('alter table oyun.%I enable row level security', x); execute format('revoke all on oyun.%I from public, anon, authenticated', x); end loop; end $r$;
create or replace trigger bolucu_metin before insert or update on oyun.ofs_mesaj for each row execute function oyun.bolucu_metin_trg('metin');
create or replace trigger baglanti_engel before insert or update of metin on oyun.ofs_mesaj for each row execute function oyun.baglanti_engel_trg('user_id');
create or replace trigger gozalti_yazi_engel before insert on oyun.ofs_mesaj for each row execute function oyun.gozalti_yazi_engel_trg('user_id');
create or replace trigger bolucu_metin before insert or update of defter on oyun.ofs_ziyaret for each row execute function oyun.bolucu_metin_trg('defter');
create or replace trigger baglanti_engel before insert or update of defter on oyun.ofs_ziyaret for each row execute function oyun.baglanti_engel_trg('user_id', 'defter');
create or replace trigger gozalti_yazi_engel before update of defter on oyun.ofs_ziyaret for each row when (new.defter is not null) execute function oyun.gozalti_yazi_engel_trg('user_id');
create or replace trigger bolucu_metin before insert or update of slogan on oyun.ofs for each row execute function oyun.bolucu_metin_trg('slogan');
create or replace trigger baglanti_engel before update of slogan on oyun.ofs for each row execute function oyun.baglanti_engel_trg('aday', 'slogan');
create or replace trigger bolucu_metin before insert on oyun.ofs_etkinlik for each row execute function oyun.bolucu_metin_trg('konu');

/* ================= yardımcılar ================= */
create or replace function oyun.ofs_ben() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin if not coalesce(p.yonetici, false) and not oyun.uzaktan_modul_acik('secim_ofisi') then raise exception 'Seçim Ofisi henüz açılmadı.'; end if; return p; end $f$;
-- Oyuncunun süren adaylıkları (ön seçim ya da asıl seçim), en yakın sandık önce
create or replace function oyun.ofs_adaylik(u uuid, t timestamptz) returns table(donem text, grup text, il_id smallint, parti_id bigint, secim_id bigint, tur text, oy_bas timestamptz, oy_bit timestamptz, ana_bas timestamptz, ana_bit timestamptz) language sql stable set search_path = '' as $f$
  select s.donem, oyun.vaat_grubu(s.tur), a.il_id, a.parti_id, s.id, s.tur, s.oy_bas, s.oy_bit, coalesce(m.oy_bas, s.oy_bas), coalesce(m.oy_bit, s.oy_bit)
    from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
    left join lateral (select x.oy_bas, x.oy_bit from oyun.secimler x where x.donem = s.donem and x.tur in ('bel','mv','mv_ara') and oyun.vaat_grubu(x.tur) = oyun.vaat_grubu(s.tur) order by x.oy_bit desc limit 1) m on true
   where a.user_id = u and s.tur in ('bel_on','bel','mv_on','mv','mv_ara') and s.durum = 'bekliyor' and s.oy_bit > t order by s.oy_bas, s.id $f$;
create or replace function oyun.ofs_unvan(o oyun.ofs) returns text language sql stable set search_path = '' as $f$ select coalesce((select ad from oyun.iller where id = o.il_id) || ' ', '') || case o.grup when 'bel' then 'Belediye Başkan Adayı' else 'Milletvekili Adayı' end $f$;
create or replace function oyun.ofs_var(u uuid, p_kod text) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.ofs_esya where user_id = u and urun = p_kod) $f$;
create or replace function oyun.ofs_canli(p_ofis bigint, t timestamptz) returns oyun.ofs_etkinlik language sql stable set search_path = '' as $f$ select e from oyun.ofs_etkinlik e where e.ofis_id = p_ofis and e.durum = 'planli' and e.bas <= t and e.bit > t order by e.bas limit 1 $f$;
create or replace function oyun.ofs_say(o oyun.ofs, t timestamptz) returns int language sql stable set search_path = '' as $f$ select count(*)::int from oyun.ofs_ziyaret where ofis_id = o.id and user_id <> o.aday and son > t - interval '2 minutes' $f$;
create or replace function oyun.ofs_kapasite(o oyun.ofs, e oyun.ofs_etkinlik) returns int language sql stable set search_path = '' as $f$
  select case when e.tur = 'halk' then d.halk else d.misafir + case when oyun.ofs_var(o.aday, 'koltuk') then 4 else 0 end + case when e.tur = 'basin' then 15 else 0 end end from oyun.ofs_duzey d where d.kod = o.duzey $f$;
create or replace function oyun.ofs_mod(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$ select coalesce(p.yonetici, false) or exists (select 1 from oyun.moderatorler where user_id = p.id) $f$;
create or replace function oyun.ofs_benim(p oyun.profiller) returns oyun.ofs language plpgsql set search_path = '' as $f$
declare o oyun.ofs; begin select * into o from oyun.ofs where aday = p.id and durum = 'acik' for update; if o.id is null then raise exception 'Açık bir seçim ofisin yok.'; end if; return o; end $f$;
create or replace function oyun.ofs_aday_sart(o oyun.ofs, t timestamptz) returns record language plpgsql stable set search_path = '' as $f$
declare a record; begin select * into a from oyun.ofs_adaylik(o.aday, t) x where x.donem = o.donem and x.grup = o.grup limit 1; if a.donem is null then raise exception 'Adaylığın şu an kesin değil. Aday listesine girince ofisin yeniden çalışır.'; end if; return a; end $f$;
create or replace function oyun.ofs_sinyal(p_id bigint) returns void language sql set search_path = '' as $f$ select oyun.canli_sinyal('yayin:ofis-' || p_id) $f$;
-- İçeri girebilir mi? Boş dönerse girer.
create or replace function oyun.ofs_engel(o oyun.ofs, p oyun.profiller, t timestamptz) returns text language plpgsql stable set search_path = '' as $f$
declare z oyun.ofs_ziyaret; e oyun.ofs_etkinlik := oyun.ofs_canli(o.id, t); ici boolean; begin
  if o.id is null then return 'Seçim ofisi bulunamadı.'; end if; if o.durum <> 'acik' then return 'Bu seçim ofisi kapandı.'; end if; if o.aday = p.id or oyun.ofs_mod(p) then return null; end if;
  select * into z from oyun.ofs_ziyaret where ofis_id = o.id and user_id = p.id; if coalesce(z.yasak, false) then return 'Aday seni bu ofisten çıkardı.'; end if; if oyun.engelli(o.aday, p.id) or oyun.engelli(p.id, o.aday) then return 'Bu ofise giremiyorsun.'; end if;
  ici := coalesce(z.son > t - interval '2 minutes', false);
  if not ici and not o.kapi and coalesce(e.tur, '') <> 'halk' and not exists (select 1 from oyun.ofs_davet d where d.ofis_id = o.id and d.user_id = p.id and d.durum <> 'red' and d.zaman > t - interval '48 hours') and not exists (select 1 from oyun.ofs_etk_kisi k where k.etk_id = e.id and k.user_id = p.id and k.basin) then return 'Bu ofisin kapısı şu an yalnız davetlilere açık.'; end if;
  if not ici and oyun.ofs_say(o, t) >= oyun.ofs_kapasite(o, e) then return 'Ofis şu an dolu. Biraz sonra yeniden dene.'; end if; return null; end $f$;
create or replace function oyun.ofs_kod(u uuid) returns text language sql stable set search_path = '' as $f$ select g.kod from oyun.krk_giyim g where g.user_id = u $f$;
create or replace function oyun.ofs_mesaj_json(m oyun.ofs_mesaj) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', m.id, 't', m.tur, 'kad', oyun.kad(m.user_id), 'ad', oyun.gorunen_ad(m.user_id), 'm', m.metin, 'z', m.zaman, 'e', m.etk_id) || case when m.kurum is not null then jsonb_build_object('k', m.kurum) else '{}'::jsonb end || case when m.soru_id is not null then jsonb_build_object('s', m.soru_id) else '{}'::jsonb end $f$;
create or replace function oyun.ofs_etk_json(e oyun.ofs_etkinlik, u uuid, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select case when e.id is null then null else jsonb_build_object('id', e.id, 'tur', e.tur, 'konu', e.konu, 'bas', e.bas, 'bit', e.bit, 'canli', e.bas <= t and e.bit > t, 'gelecek', (select count(*) from oyun.ofs_etk_kisi where etk_id = e.id and gelecek),
    'ben', (select jsonb_build_object('gelecek', k.gelecek, 'basin', k.basin, 'kurum', k.kurum) from oyun.ofs_etk_kisi k where k.etk_id = e.id and k.user_id = u), 'kurum', case when e.tur = 'basin' then (select jsonb_agg(distinct k.kurum) from oyun.ofs_etk_kisi k where k.etk_id = e.id and k.basin) end) end $f$;

/* ================= ofisin tamamı ================= */
create or replace function oyun.ofs_json(o oyun.ofs, p oyun.profiller, t timestamptz) returns jsonb language plpgsql stable set search_path = '' as $f$
declare e oyun.ofs_etkinlik := oyun.ofs_canli(o.id, t); a record; b boolean := o.aday = p.id; j jsonb; d oyun.ofs_duzey; g date := (t at time zone 'Europe/Istanbul')::date; begin
  select * into d from oyun.ofs_duzey where kod = o.duzey; select * into a from oyun.ofs_adaylik(o.aday, t) x where x.donem = o.donem and x.grup = o.grup limit 1;
  j := jsonb_build_object('id', o.id, 'simdi', t, 'durum', o.durum, 'benim', b, 'mod', oyun.ofs_mod(p), 'duzey', o.duzey, 'duzey_ad', d.ad, 'grup', o.grup, 'il', (select ad from oyun.iller where id = o.il_id), 'unvan', oyun.ofs_unvan(o), 'aday', oyun.gr_kisi(o.aday), 'kod', oyun.ofs_kod(o.aday), 'slogan', o.slogan, 'kapi', o.kapi,
    'secim', a.secim_id, 'on', a.tur in ('bel_on','mv_on'), 'oy_bas', a.oy_bas, 'ana_bas', a.ana_bas, 'ana_bit', a.ana_bit, 'esya', coalesce((select jsonb_agg(x.urun) from oyun.ofs_esya x where x.user_id = o.aday), '[]'::jsonb), 'say', oyun.ofs_say(o, t), 'ust', oyun.ofs_kapasite(o, e), 'halk_ust', d.halk, 'ziyaretci', (select count(*) from oyun.ofs_ziyaret where ofis_id = o.id and user_id <> o.aday),
    'iceri', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.user_id), 'ad', oyun.gorunen_ad(x.user_id), 'kod', oyun.ofs_kod(x.user_id), 'unvan', oyun.unvan(x.user_id)) order by x.ses desc nulls last, x.ilk) from (select * from oyun.ofs_ziyaret where ofis_id = o.id and user_id <> o.aday and son > t - interval '2 minutes' order by ses desc nulls last, ilk limit 40) x), '[]'::jsonb),
    'vaatler', coalesce((select jsonb_agg(oyun.vaat_json(v) order by v.id) from oyun.vaatler v where v.user_id = o.aday and v.donem = o.donem and v.kapsam = o.grup), '[]'::jsonb), 'etk', oyun.ofs_etk_json(e, p.id, t),
    'plan', coalesce((select jsonb_agg(oyun.ofs_etk_json(x, p.id, t) order by x.bas) from oyun.ofs_etkinlik x where x.ofis_id = o.id and x.durum = 'planli' and x.bas > t), '[]'::jsonb),
    'defter', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.user_id), 'ad', oyun.gorunen_ad(x.user_id), 'm', x.defter, 'z', x.defter_at) order by x.defter_at desc) from (select * from oyun.ofs_ziyaret where ofis_id = o.id and defter is not null order by defter_at desc limit 30) x), '[]'::jsonb),
    'mesaj', coalesce((select jsonb_agg(oyun.ofs_mesaj_json(x) order by x.id) from (select * from oyun.ofs_mesaj where ofis_id = o.id and not gizli and (e.id is null and etk_id is null and zaman > t - interval '12 hours' or etk_id = e.id) order by id desc limit 60) x), '[]'::jsonb));
  if o.bag_id is not null then j := j || jsonb_build_object('bag', (select oyun.bag_ofis_oku(q, p.id) from oyun.bag_ofis q where q.id = o.bag_id)); end if;
  if b then j := j || jsonb_build_object('para', (select para from oyun.cuzdan where user_id = p.id), 'davet_kalan', greatest(0, (select davet_kat from oyun.ofs_ayar) * d.misafir - (select count(*) from oyun.ofs_davet where ofis_id = o.id and gun = g)), 'davetler', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.user_id), 'ad', oyun.gorunen_ad(x.user_id), 'durum', x.durum, 'saat', x.saat) order by x.id desc) from (select * from oyun.ofs_davet where ofis_id = o.id and zaman > t - interval '24 hours' order by id desc limit 80) x), '[]'::jsonb),
      'etk_bugun', coalesce((select jsonb_agg(x.tur) from oyun.ofs_etkinlik x where x.ofis_id = o.id and x.durum <> 'iptal' and x.zaman > t - interval '24 hours'), '[]'::jsonb), 'vaat_at', o.vaat_at, 'ikram_at', o.ikram_at, 'adaysiz', a.donem is null);
  else j := j || jsonb_build_object('defterim', (select defter from oyun.ofs_ziyaret where ofis_id = o.id and user_id = p.id)); end if; return j; end $f$;
create or replace function oyun.ofs_katalog() returns jsonb language sql stable set search_path = '' as $f$ select jsonb_build_object('duzey', (select jsonb_agg(to_jsonb(d) order by d.kod) from oyun.ofs_duzey d), 'urun', (select jsonb_agg(jsonb_build_object('kod', u.kod, 'ad', u.ad, 'f', u.fiyat, 'ac', u.aciklama) order by u.sira) from oyun.ofs_urun u where u.aktif), 'ucret', (select jsonb_build_object('halk', halk_ucret, 'basin', basin_ucret, 'dk', etk_dk, 'kurum', basin_kurum) from oyun.ofs_ayar)) $f$;

/* ================= okuma ================= */
-- Menü ve kartlar için kısa özet
create or replace function public.ofs_ozet() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); a record; o oyun.ofs; begin
  select * into o from oyun.ofs where aday = p.id and durum = 'acik'; select * into a from oyun.ofs_adaylik(p.id, t) limit 1;
  return jsonb_build_object('acik', true, 'simdi', t, 'aday', a.donem is not null, 'unvan', case when a.donem is not null then coalesce((select ad from oyun.iller where id = a.il_id) || ' ', '') || case a.grup when 'bel' then 'Belediye Başkan Adayı' else 'Milletvekili Adayı' end end, 'ofis', o.id, 'say', (select count(*) from oyun.ofs where durum = 'acik'),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ofis', d.ofis_id, 'ad', oyun.gorunen_ad(x.aday), 'kad', oyun.kad(x.aday), 'unvan', oyun.ofs_unvan(x), 'saat', d.saat, 'durum', d.durum) order by d.saat nulls first, d.id desc) from oyun.ofs_davet d join oyun.ofs x on x.id = d.ofis_id and x.durum = 'acik' where d.user_id = p.id and d.durum <> 'red' and d.zaman > t - interval '24 hours' and coalesce(d.saat, d.zaman + interval '12 hours') > t - interval '2 hours'), '[]'::jsonb),
    'etk', coalesce((select jsonb_agg(oyun.ofs_etk_json(e, p.id, t) || jsonb_build_object('ofis', e.ofis_id, 'ad', oyun.gorunen_ad(x.aday), 'kad', oyun.kad(x.aday), 'unvan', oyun.ofs_unvan(x)) order by e.bas) from oyun.ofs_etkinlik e join oyun.ofs x on x.id = e.ofis_id and x.durum = 'acik' where e.durum = 'planli' and e.bit > t and (e.tur = 'halk' and x.il_id = p.il_id or exists (select 1 from oyun.ofs_etk_kisi k where k.etk_id = e.id and k.user_id = p.id))), '[]'::jsonb)); end $f$;
create or replace function public.ofs_liste(p_il int default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); il smallint := coalesce(p_il, p.il_id)::smallint; begin
  return public.ofs_ozet() || jsonb_build_object('il', il, 'katalog', oyun.ofs_katalog(), 'para', (select para from oyun.cuzdan where user_id = p.id), 'kod', oyun.ofs_kod(p.id), 'ben', oyun.gr_kisi(p.id), 'esyam', coalesce((select jsonb_agg(urun) from oyun.ofs_esya where user_id = p.id), '[]'::jsonb),
    'bedava', (select max(x.duzey) from oyun.ofs x join lateral (select * from oyun.ofs_adaylik(p.id, t) limit 1) a on a.grup = x.grup and a.il_id is not distinct from x.il_id and a.donem <> x.donem where x.aday = p.id and x.durum = 'kapandi' and x.kapanis > t - interval '3 days'),
    'ofisler', coalesce((select jsonb_agg(jsonb_build_object('id', (q.x).id, 'kad', oyun.kad((q.x).aday), 'ad', oyun.gorunen_ad((q.x).aday), 'unvan', oyun.ofs_unvan(q.x), 'parti', oyun.parti_json(z.parti_id), 'duzey', (q.x).duzey, 'kapi', (q.x).kapi, 'say', oyun.ofs_say(q.x, t), 'benim', (q.x).aday = p.id, 'yakin', (q.x).il_id is not distinct from il, 'etk', oyun.ofs_etk_json((select e from oyun.ofs_etkinlik e where e.ofis_id = (q.x).id and e.durum = 'planli' and e.bit > t order by e.bas limit 1), p.id, t))
        order by (q.x).aday = p.id desc, (q.x).il_id is not distinct from il desc, (q.x).id desc)
      from (select o x from oyun.ofs o where o.durum = 'acik' order by o.aday = p.id desc, o.il_id is not distinct from il desc, o.id desc limit 80) q join oyun.profiller z on z.id = (q.x).aday), '[]'::jsonb)); end $f$;
-- Giriş ve 45 saniyelik yoklama: içeride görünme burada işlenir
create or replace function public.ofs_gir(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; h text; yeni boolean; begin
  select * into o from oyun.ofs where id = p_id; h := oyun.ofs_engel(o, p, t); if h is not null then raise exception '%', h; end if;
  if o.aday = p.id or not oyun.ofs_mod(p) or exists (select 1 from oyun.ofs_davet where ofis_id = o.id and user_id = p.id and durum <> 'red') then
    select coalesce(z.son <= t - interval '2 minutes', true) into yeni from (select 1) q left join oyun.ofs_ziyaret z on z.ofis_id = o.id and z.user_id = p.id;
    insert into oyun.ofs_ziyaret as z (ofis_id, user_id, ilk, son) values (o.id, p.id, t, t) on conflict (ofis_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '20 seconds';
    if yeni then update oyun.ofs_davet set durum = 'kabul', hatirlat = true where ofis_id = o.id and user_id = p.id and durum = 'bekliyor'; perform oyun.ofs_sinyal(o.id); end if;
    update oyun.ofs_etkinlik e set en_cok = greatest(e.en_cok, oyun.ofs_say(o, t)) where e.id = (oyun.ofs_canli(o.id, t)).id and e.en_cok < oyun.ofs_say(o, t);
  end if; return oyun.ofs_json(o, p, t); end $f$;
-- Hafif akış: yalnız yeni sözler ve sayılar
create or replace function public.ofs_akis(p_id bigint, p_son bigint default 0) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; h text; e oyun.ofs_etkinlik; begin
  select * into o from oyun.ofs where id = p_id; h := oyun.ofs_engel(o, p, t); if h is not null then raise exception '%', h; end if; e := oyun.ofs_canli(o.id, t);
  return jsonb_build_object('simdi', t, 'etk', e.id, 'say', oyun.ofs_say(o, t), 'mesaj', coalesce((select jsonb_agg(oyun.ofs_mesaj_json(x) order by x.id) from (select * from oyun.ofs_mesaj where ofis_id = o.id and id > coalesce(p_son, 0) and not gizli and etk_id is not distinct from e.id order by id desc limit 60) x), '[]'::jsonb),
    'sil', coalesce((select jsonb_agg(x.id) from oyun.ofs_mesaj x where x.ofis_id = o.id and x.gizli and x.zaman > t - interval '1 hour'), '[]'::jsonb)); end $f$;
create or replace function public.ofs_cik(p_id bigint) returns void language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); begin update oyun.ofs_ziyaret set son = least(son, oyun.simdi() - interval '3 minutes') where ofis_id = p_id and user_id = p.id; if found then perform oyun.ofs_sinyal(p_id); end if; end $f$;

/* ================= açma, eşya, görünüş ================= */
create or replace function public.ofs_ac(p_duzey int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); a record; d oyun.ofs_duzey; o oyun.ofs; e oyun.ofs_duzey; m numeric; b bigint; eski smallint; begin
  perform pg_advisory_xact_lock(hashtext('ofs_ac'), hashtext(p.id::text)); select * into d from oyun.ofs_duzey where kod = p_duzey; if d.kod is null then raise exception 'Ofis bulunamadı.'; end if;
  select * into a from oyun.ofs_adaylik(p.id, t) limit 1; if a.donem is null then raise exception 'Seçim ofisini milletvekili ve belediye başkanı adayları açar.'; end if;
  select * into o from oyun.ofs where aday = p.id and durum = 'acik' for update;
  if o.id is not null then   -- daha büyük ofise taşınma: yalnız fark ödenir
    if d.kod <= o.duzey then raise exception 'Bu ofis zaten açık.'; end if; select * into e from oyun.ofs_duzey where kod = o.duzey; m := greatest(0, d.fiyat - e.fiyat);
    if m > 0 then perform oyun.para_islem(p.id, -m, 'secim_ofisi', format('Seçim ofisi: %s, fark', d.ad), t); end if; update oyun.ofs set duzey = d.kod, odenen = odenen + m where id = o.id returning * into o; return oyun.ofs_json(o, p, t); end if;
  if exists (select 1 from oyun.ofs where aday = p.id and donem = a.donem and grup = a.grup) then raise exception 'Bu seçim için açtığın ofis kapandı.'; end if;
  select max(x.duzey) into eski from oyun.ofs x where x.aday = p.id and x.durum = 'kapandi' and x.kapanis > t - interval '3 days' and x.grup = a.grup and x.il_id is not distinct from a.il_id;
  m := greatest(0, d.fiyat - coalesce((select fiyat from oyun.ofs_duzey where kod = eski), 0)); if m > 0 then perform oyun.para_islem(p.id, -m, 'secim_ofisi', format('Seçim ofisi açılışı: %s', d.ad), t); end if;
  if a.parti_id is null and p.parti_id is null and a.tur in ('mv','bel','mv_ara') then insert into oyun.bag_ofis(secim_id, aday, il_id, acilis) values (a.secim_id, p.id, a.il_id, t) on conflict (secim_id, aday) do update set il_id = excluded.il_id returning id into b; end if;
  insert into oyun.ofs(aday, donem, grup, il_id, duzey, odenen, acilis, bag_id, slogan) values (p.id, a.donem, a.grup, a.il_id, d.kod, m, t, b, (select x.slogan from oyun.ofs x where x.aday = p.id order by x.id desc limit 1)) returning * into o;
  insert into oyun.ofs_esya(user_id, urun, fiyat, alinma) select p.id, u.kod, 0, t from oyun.ofs_urun u where u.fiyat = 0 and u.aktif on conflict do nothing;
  perform oyun.olay('secim', format('%s %s seçim ofisini açtı.', oyun.ofs_unvan(o), oyun.gorunen_ad(p.id)), o.il_id, null, t); return oyun.ofs_json(o, p, t); end $f$;
create or replace function public.ofs_esya_al(p_kod text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); u oyun.ofs_urun; begin
  select * into u from oyun.ofs_urun where kod = p_kod and aktif; if u.kod is null then raise exception 'Eşya bulunamadı.'; end if;
  insert into oyun.ofs_esya(user_id, urun, fiyat, alinma) values (p.id, u.kod, u.fiyat, t) on conflict do nothing; if not found then raise exception 'Bu eşya zaten ofisinde.'; end if;
  if u.fiyat > 0 then perform oyun.para_islem(p.id, -u.fiyat, 'secim_ofisi', format('Seçim ofisi eşyası: %s', u.ad), t); end if; perform oyun.ofs_sinyal(o.id); return oyun.ofs_json(o, p, t); end $f$;
create or replace function public.ofs_slogan(p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); m text := btrim(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g')); begin
  if not oyun.ofs_var(p.id, 'pano') then raise exception 'Slogan için önce aday panosunu al.'; end if; if m <> '' then perform oyun.yazabilir_mi(p, t); m := oyun.metin_temizle(m, 32); end if;
  update oyun.ofs set slogan = nullif(m, '') where id = o.id returning * into o; perform oyun.ofs_sinyal(o.id); return oyun.ofs_json(o, p, t); end $f$;
create or replace function public.ofs_kapi(p_acik boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); o oyun.ofs := oyun.ofs_benim(p); begin update oyun.ofs set kapi = coalesce(p_acik, false) where id = o.id returning * into o; return oyun.ofs_json(o, p, oyun.simdi()); end $f$;

/* ================= davet ================= */
-- Çağrılabilecek oyuncular: ilimdekiler, partim, takipçilerim ya da arama. Son 5 günde girenler, çevrimiçi olan önde.
create or replace function public.ofs_kisiler(p_grup text, p_ara text default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; s text := nullif(btrim(coalesce(p_ara, '')), ''); begin
  select * into o from oyun.ofs where aday = p.id and durum = 'acik'; if o.id is null then raise exception 'Açık bir seçim ofisin yok.'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('kad', x.kad, 'ad', x.ad, 'unvan', oyun.unvan(x.id), 'parti', x.kisa, 'cevrim', x.son_gorulme > t - interval '10 minutes') order by x.son_gorulme desc)
    from (select z.id, z.kad, coalesce(nullif(btrim(z.ad_soyad), ''), z.kad) ad, z.son_gorulme, r.kisa from oyun.profiller z left join oyun.partiler r on r.id = z.parti_id
      where z.id <> p.id and not coalesce(z.yasakli, false) and z.son_gorulme > t - interval '5 days'
        and case when s is not null then z.kad ilike '%' || replace(replace(s, '%', ''), '_', '\_') || '%' or z.ad_soyad ilike '%' || replace(replace(s, '%', ''), '_', '\_') || '%' when p_grup = 'parti' then z.parti_id = p.parti_id when p_grup = 'takip' then exists (select 1 from oyun.kursu_takip k where k.takipci = z.id and k.takip_edilen = p.id) else z.il_id = o.il_id end
        and not exists (select 1 from oyun.ofs_davet d where d.ofis_id = o.id and d.user_id = z.id and d.gun = (t at time zone 'Europe/Istanbul')::date) and not exists (select 1 from oyun.ofs_ziyaret v where v.ofis_id = o.id and v.user_id = z.id and (v.yasak or v.son > t - interval '2 minutes'))
        and not oyun.engelli(z.id, p.id) and not oyun.engelli(p.id, z.id) order by z.son_gorulme desc limit 60) x), '[]'::jsonb); end $f$;
create or replace function public.ofs_davet_et(p_kadlar text[], p_saat timestamptz default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); a record; g date := (t at time zone 'Europe/Istanbul')::date; k int; ist int := cardinality(array(select distinct lower(x) from unnest(coalesce(p_kadlar, '{}')) x)); n int; x oyun.ofs_ayar; begin
  a := oyun.ofs_aday_sart(o, t); select * into x from oyun.ofs_ayar where id; if ist = 0 then raise exception 'Çağıracağın oyuncuları seç.'; end if;
  if p_saat is not null and (p_saat < t + interval '5 minutes' or p_saat > least(t + interval '3 days', a.ana_bit)) then raise exception 'Davet saati en erken 5 dakika sonrası, en geç 3 gün içinde ve sandık kapanmadan olmalı.'; end if;
  select x.davet_kat * d.misafir - (select count(*) from oyun.ofs_davet where ofis_id = o.id and gun = g) into k from oyun.ofs_duzey d where d.kod = o.duzey; if ist > k then raise exception 'Bugün % davet hakkın kaldı.', greatest(k, 0); end if;
  with h as (select z.id from oyun.profiller z where lower(z.kad) = any (select lower(q) from unnest(p_kadlar) q) and z.id <> p.id and not coalesce(z.yasakli, false) and not oyun.engelli(z.id, p.id) and not oyun.engelli(p.id, z.id) and not exists (select 1 from oyun.ofs_ziyaret v where v.ofis_id = o.id and v.user_id = z.id and v.yasak) and (select count(*) from oyun.ofs_davet d where d.user_id = z.id and d.gun = g) < x.kisi_davet),
    y as (insert into oyun.ofs_davet(ofis_id, user_id, gun, zaman, saat) select o.id, h.id, g, t, p_saat from h on conflict do nothing returning user_id)
  insert into oyun.bildirimler(user_id, zaman, metin) select y.user_id, t, format('Aday %s seni seçim ofisine çağırıyor%s. Seçim › Seçim Ofisi ekranından yanıtla.', oyun.gorunen_ad(p.id), case when p_saat is null then '' else ' (' || to_char(p_saat at time zone 'Europe/Istanbul', 'DD.MM HH24.MI') || ')' end) from y;
  get diagnostics n = row_count; if n = 0 then raise exception 'Seçtiğin oyuncular bugün davet edilemiyor. Başkalarını seç.'; end if; return oyun.ofs_json(o, p, t) || jsonb_build_object('giden', n, 'gitmeyen', ist - n); end $f$;
create or replace function public.ofs_davet_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); d oyun.ofs_davet; o oyun.ofs; begin
  select * into d from oyun.ofs_davet where id = p_id and user_id = p.id for update; select * into o from oyun.ofs where id = d.ofis_id; if o.id is null or o.durum <> 'acik' then raise exception 'Bu davet artık geçerli değil.'; end if;
  if d.durum = (case when p_kabul then 'kabul' else 'red' end) then return public.ofs_ozet(); end if; update oyun.ofs_davet set durum = case when p_kabul then 'kabul' else 'red' end, hatirlat = d.saat is null where id = d.id;
  if p_kabul then perform oyun.bildir(o.aday, format('%s seçim ofisi davetini kabul etti%s.', oyun.gorunen_ad(p.id), case when d.saat is null then '' else ', ' || to_char(d.saat at time zone 'Europe/Istanbul', 'DD.MM HH24.MI') || ' için gelecek' end), t); end if; return public.ofs_ozet(); end $f$;

/* ================= etkinlikler ================= */
create or replace function oyun.ofs_kurumlar(u uuid, t timestamptz) returns table(tur text, id bigint, ad text, kisi uuid[]) language sql stable set search_path = '' as $f$
  select q.tur, q.id, q.ad, array(select z.id from oyun.profiller z where z.id = any (q.k) and z.id <> u and not coalesce(z.yasakli, false) and z.son_gorulme > t - interval '5 days' and not oyun.engelli(z.id, u) and not oyun.engelli(u, z.id) order by z.id = q.s desc, z.son_gorulme desc limit 3)
    from (select 'gazete' tur, g.id, g.ad, g.sahip s, g.sahip || array(select y.user_id from oyun.gazete_yazarlar y where y.gazete_id = g.id and y.aktif) k from oyun.oyuncu_gazeteleri g where g.aktif union all select 'tv', v.id, v.ad, v.sahip, v.sahip || array(select y.user_id from oyun.tv_sunucu y where y.kanal_id = v.id and y.durum = 'aktif') from oyun.tv_kanal v where v.aktif) q $f$;
create or replace function public.ofs_basin_liste() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); begin
  return coalesce((select jsonb_agg(jsonb_build_object('tur', q.tur, 'id', q.id, 'ad', q.ad, 'kad', z.kad, 'kisi', coalesce(nullif(btrim(z.ad_soyad), ''), z.kad)) order by z.son_gorulme desc) from oyun.ofs_kurumlar(p.id, t) q join oyun.profiller z on z.id = q.kisi[1]), '[]'::jsonb); end $f$;
create or replace function public.ofs_etkinlik_ac(p_tur text, p_konu text, p_bas timestamptz, p_kurumlar jsonb default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); a record; x oyun.ofs_ayar; k text; u numeric; e oyun.ofs_etkinlik; n int; ust int; g date := (t at time zone 'Europe/Istanbul')::date; s text; begin
  a := oyun.ofs_aday_sart(o, t); select * into x from oyun.ofs_ayar where id; if p_tur not in ('halk','basin') then raise exception 'Etkinlik türü geçersiz.'; end if; perform oyun.yazabilir_mi(p, t);
  k := oyun.metin_temizle(regexp_replace(coalesce(p_konu, ''), '\s+', ' ', 'g'), 60); if char_length(k) < 4 then raise exception 'Konu en az 4 karakter olmalı.'; end if;
  if p_bas is null or p_bas < t + interval '10 minutes' then raise exception 'Buluşma en erken 10 dakika sonrasına konabilir.'; end if; if p_bas > least(t + interval '3 days', a.ana_bit - make_interval(mins => x.etk_dk)) then raise exception 'Buluşma en geç 3 gün içinde ve sandık kapanmadan bitecek şekilde olmalı.'; end if;
  if exists (select 1 from oyun.ofs_etkinlik where ofis_id = o.id and tur = p_tur and durum <> 'iptal' and zaman > t - interval '24 hours') then raise exception '%', case p_tur when 'halk' then '24 saatte bir halk buluşması duyurabilirsin.' else '24 saatte bir basın buluşması düzenleyebilirsin.' end; end if;
  if exists (select 1 from oyun.ofs_etkinlik where ofis_id = o.id and durum = 'planli' and bas < p_bas + make_interval(mins => x.etk_dk) and bit > p_bas) then raise exception 'O saatte ofisinde başka bir buluşma var.'; end if;
  if p_tur = 'basin' then ust := x.basin_kurum + case when oyun.ofs_var(p.id, 'kursu') then 5 else 0 end; n := jsonb_array_length(coalesce(p_kurumlar, '[]')); if n = 0 then raise exception 'En az bir gazete ya da kanal seç.'; end if; if n > ust then raise exception 'En çok % kuruluş çağırabilirsin.', ust; end if; end if;
  u := case p_tur when 'halk' then x.halk_ucret else x.basin_ucret end; s := to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24.MI');
  insert into oyun.ofs_etkinlik(ofis_id, tur, konu, bas, bit, bedel, zaman) values (o.id, p_tur, k, p_bas, p_bas + make_interval(mins => x.etk_dk), u, t) returning * into e;
  if u > 0 then perform oyun.para_islem(p.id, -u, 'secim_ofisi', case p_tur when 'halk' then 'Seçim ofisinde halk buluşması' else 'Seçim ofisinde basın buluşması' end, t); end if;
  if p_tur = 'basin' then
    insert into oyun.ofs_etk_kisi(etk_id, user_id, basin, kurum) select distinct on (v.kisi) e.id, v.kisi, true, q.ad from oyun.ofs_kurumlar(p.id, t) q join (select distinct y ->> 'tur' tur, (y ->> 'id')::bigint id from jsonb_array_elements(p_kurumlar) y) z on z.tur = q.tur and z.id = q.id cross join lateral unnest(q.kisi) v(kisi) order by v.kisi, q.id;
    if not found then raise exception 'Seçtiğin kuruluşlarda şu an ulaşılabilen kimse yok.'; end if;
    insert into oyun.bildirimler(user_id, zaman, metin) select f.user_id, t, format('Aday %s, %s adına seni seçim ofisindeki basın buluşmasına çağırıyor (%s). Seçim › Seçim Ofisi ekranından yanıtla.', oyun.gorunen_ad(p.id), f.kurum, s) from oyun.ofs_etk_kisi f where f.etk_id = e.id;
  else
    with h as (select z.id from oyun.profiller z where z.il_id = o.il_id and z.id <> p.id and not coalesce(z.yasakli, false) and z.son_gorulme > t - interval '3 days' and not oyun.engelli(z.id, p.id) and coalesce((select say from oyun.ofs_duyuru_gun where user_id = z.id and gun = g), 0) < x.kisi_duyuru order by z.son_gorulme desc limit 1500),
      y as (insert into oyun.ofs_duyuru_gun as f (user_id, gun) select h.id, g from h on conflict (user_id, gun) do update set say = f.say + 1 returning f.user_id)
    insert into oyun.bildirimler(user_id, zaman, metin) select y.user_id, t, format('Aday %s seçim ofisinde halkla buluşuyor: “%s” (%s). Yerin için Seçim › Seçim Ofisi.', oyun.gorunen_ad(p.id), k, s) from y;
    perform oyun.olay('secim', format('%s %s, seçim ofisinde halk buluşması yapacak: “%s” (%s).', oyun.ofs_unvan(o), oyun.gorunen_ad(p.id), k, s), o.il_id, null, t);
  end if; update oyun.profiller set son_mesaj = t where id = p.id; return oyun.ofs_json(o, p, t); end $f$;
create or replace function public.ofs_gelecegim(p_etk bigint, p_gel boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); e oyun.ofs_etkinlik; o oyun.ofs; begin
  select * into e from oyun.ofs_etkinlik where id = p_etk; select * into o from oyun.ofs where id = e.ofis_id; if e.id is null or e.durum <> 'planli' or e.bit <= t or o.durum <> 'acik' then raise exception 'Bu buluşma sona erdi.'; end if; if o.aday = p.id then raise exception 'Buluşmayı sen yapıyorsun.'; end if;
  if e.tur = 'basin' then update oyun.ofs_etk_kisi set gelecek = coalesce(p_gel, false) where etk_id = e.id and user_id = p.id; if not found then raise exception 'Bu basın buluşmasına çağrılmadın.'; end if;
  else insert into oyun.ofs_etk_kisi(etk_id, user_id, gelecek) values (e.id, p.id, coalesce(p_gel, false)) on conflict (etk_id, user_id) do update set gelecek = excluded.gelecek; end if; return public.ofs_ozet(); end $f$;
-- Başlamadan iptal eder (bedel dönmez), sürerken bitirir
create or replace function public.ofs_etkinlik_bitir(p_etk bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); e oyun.ofs_etkinlik; begin
  select * into e from oyun.ofs_etkinlik where id = p_etk and ofis_id = o.id and durum = 'planli' for update; if e.id is null then raise exception 'Buluşma bulunamadı.'; end if;
  if e.bas <= t then perform oyun.ofs_etk_kapat(e, t); else update oyun.ofs_etkinlik set durum = 'iptal' where id = e.id; insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, format('Aday %s seçim ofisindeki buluşmayı iptal etti: “%s”.', oyun.gorunen_ad(p.id), e.konu) from oyun.ofs_etk_kisi k where k.etk_id = e.id and (k.gelecek or k.basin); end if;
  perform oyun.ofs_sinyal(o.id); return oyun.ofs_json(o, p, t); end $f$;
create or replace function oyun.ofs_etk_kapat(e oyun.ofs_etkinlik, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare o oyun.ofs; c int; s int; begin
  update oyun.ofs_etkinlik set durum = 'bitti', bit = least(bit, t) where id = e.id and durum = 'planli'; if not found then return; end if; select * into o from oyun.ofs where id = e.ofis_id;
  select count(*) filter (where tur = 'soru'), count(*) filter (where tur = 'cevap') into s, c from oyun.ofs_mesaj where etk_id = e.id and not gizli;
  if e.en_cok > 0 and c > 0 then perform oyun.olay('secim', case e.tur when 'halk' then format('%s %s, seçim ofisinde halkla buluştu: %s kişi geldi, %s soru cevaplandı.', oyun.ofs_unvan(o), oyun.gorunen_ad(o.aday), e.en_cok, c) else format('%s %s, seçim ofisinde basının %s sorusunu cevapladı.', oyun.ofs_unvan(o), oyun.gorunen_ad(o.aday), c) end, o.il_id, null, t); end if;
  perform oyun.ofs_sinyal(e.ofis_id); end $f$;

/* ================= içeride: söz, soru, cevap, çay, defter ================= */
create or replace function public.ofs_yaz(p_id bigint, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; h text; e oyun.ofs_etkinlik; m text; tr text := 'soz'; kr text; v oyun.ofs_mesaj; begin
  select * into o from oyun.ofs where id = p_id; h := oyun.ofs_engel(o, p, t); if h is not null then raise exception '%', h; end if; e := oyun.ofs_canli(o.id, t); perform oyun.yazabilir_mi(p, t);
  if o.aday <> p.id and not exists (select 1 from oyun.ofs_ziyaret where ofis_id = o.id and user_id = p.id and son > t - interval '3 minutes') then raise exception 'Yazmak için önce ofise gir.'; end if;
  if e.id is not null and o.aday <> p.id then tr := 'soru'; if e.tur = 'basin' then select kurum into kr from oyun.ofs_etk_kisi where etk_id = e.id and user_id = p.id and basin; if kr is null then raise exception 'Basın buluşmasında soruları gazeteciler sorar.'; end if; end if;
    if exists (select 1 from oyun.ofs_mesaj q where q.etk_id = e.id and q.user_id = p.id and q.tur = 'soru' and not q.gizli and not exists (select 1 from oyun.ofs_mesaj c where c.soru_id = q.id)) then raise exception 'Önceki sorun sırada. Cevaplanınca yenisini sorabilirsin.'; end if;
    if (select count(*) from oyun.ofs_mesaj where etk_id = e.id and user_id = p.id and tur = 'soru') >= 3 then raise exception 'Bir buluşmada en çok 3 soru sorabilirsin.'; end if; end if;
  m := oyun.metin_temizle(p_metin, case when o.aday = p.id then 500 else 280 end); insert into oyun.ofs_mesaj(ofis_id, etk_id, user_id, tur, metin, kurum, zaman) values (o.id, e.id, p.id, tr, m, kr, t) returning * into v;
  update oyun.ofs_ziyaret set ses = t, son = t where ofis_id = o.id and user_id = p.id; update oyun.profiller set son_mesaj = t where id = p.id; perform oyun.ofs_sinyal(o.id); return oyun.ofs_mesaj_json(v); end $f$;
create or replace function public.ofs_cevap(p_soru bigint, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); q oyun.ofs_mesaj; v oyun.ofs_mesaj; begin
  select * into q from oyun.ofs_mesaj where id = p_soru and ofis_id = o.id and tur = 'soru' and not gizli; if q.id is null then raise exception 'Soru bulunamadı.'; end if; if q.etk_id is distinct from (oyun.ofs_canli(o.id, t)).id then raise exception 'Bu buluşma sona erdi.'; end if; perform oyun.yazabilir_mi(p, t);
  insert into oyun.ofs_mesaj(ofis_id, etk_id, user_id, tur, metin, soru_id, zaman) values (o.id, q.etk_id, p.id, 'cevap', oyun.metin_temizle(p_metin, 500), q.id, t) on conflict (soru_id) where soru_id is not null do nothing returning * into v; if v.id is null then raise exception 'Bu soruyu zaten cevapladın.'; end if;
  update oyun.profiller set son_mesaj = t where id = p.id; perform oyun.ofs_sinyal(o.id); return oyun.ofs_mesaj_json(v); end $f$;
create or replace function public.ofs_ikram() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); v oyun.ofs_mesaj; begin
  if not oyun.ofs_var(p.id, 'cay') then raise exception 'Çay ikram etmek için önce çay ocağını al.'; end if; if oyun.ofs_say(o, t) = 0 then raise exception 'İçeride misafir yok.'; end if; if o.ikram_at > t - interval '10 minutes' then raise exception 'Çaylar daha bitmedi. 10 dakikada bir ikram edebilirsin.'; end if;
  update oyun.ofs set ikram_at = t where id = o.id; insert into oyun.ofs_mesaj(ofis_id, etk_id, user_id, tur, metin, zaman) values (o.id, (oyun.ofs_canli(o.id, t)).id, p.id, 'ikram', 'Misafirlere çay ikram etti.', t) returning * into v; perform oyun.ofs_sinyal(o.id); return oyun.ofs_mesaj_json(v); end $f$;
create or replace function public.ofs_defter(p_id bigint, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; z oyun.ofs_ziyaret; begin
  select * into o from oyun.ofs where id = p_id and durum = 'acik'; select * into z from oyun.ofs_ziyaret where ofis_id = o.id and user_id = p.id for update; if z.ofis_id is null or o.aday = p.id then raise exception 'Deftere ofisi ziyaret edenler yazar.'; end if; if z.yasak then raise exception 'Aday seni bu ofisten çıkardı.'; end if; perform oyun.yazabilir_mi(p, t);
  update oyun.ofs_ziyaret set defter = oyun.metin_temizle(p_metin, 160), defter_at = t where ofis_id = o.id and user_id = p.id; update oyun.profiller set son_mesaj = t where id = p.id; if z.defter is null then perform oyun.bildir(o.aday, format('%s seçim ofisinin ziyaretçi defterine yazdı.', oyun.gorunen_ad(p.id)), t); end if; return oyun.ofs_json(o, p, t); end $f$;
-- Aday kendi ofisinden misafiri çıkarır; kişi bu ofise yeniden giremez
create or replace function public.ofs_cikar(p_kad text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); h oyun.profiller := oyun.profil_bul(p_kad); begin
  if h.id = p.id then raise exception 'Kendini çıkaramazsın.'; end if; update oyun.ofs_ziyaret set yasak = true, son = t - interval '3 minutes', defter = null, defter_at = null where ofis_id = o.id and user_id = h.id; if not found then raise exception 'Bu oyuncu ofisinde değil.'; end if; update oyun.ofs_davet set durum = 'red' where ofis_id = o.id and user_id = h.id; perform oyun.ofs_sinyal(o.id); return oyun.ofs_json(o, p, t); end $f$;
-- Yazı kaldırma: aday kendi ofisinde söz ve defter yazısı siler; görevli her ofiste söz, defter ve slogan kaldırır (kayda geçer, yazana bildirilir)
create or replace function public.ofs_kaldir(p_tur text, p_id bigint, p_kad text default null) returns void language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs; u uuid; m text; q oyun.ofs_mesaj; begin
  if p_tur = 'mesaj' then select * into q from oyun.ofs_mesaj where id = p_id and not gizli for update; select * into o from oyun.ofs where id = q.ofis_id; u := q.user_id; m := q.metin; else select * into o from oyun.ofs where id = p_id for update; if p_tur = 'defter' then u := (oyun.profil_bul(p_kad)).id; select defter into m from oyun.ofs_ziyaret where ofis_id = o.id and user_id = u; elsif p_tur = 'slogan' then u := o.aday; m := o.slogan; end if; end if;
  if m is null then raise exception 'Yazı bulunamadı.'; end if;
  if o.aday <> p.id or p_tur = 'slogan' then p := oyun.osk_gorevli(); if not oyun.osk_gorunur(p, u) then raise exception 'Bu kararı kurucu verir.'; end if; perform oyun.bildir(u, format('Oyun Yöneticisi %s: seçim ofisindeki bir yazın kurallara aykırı bulundu ve kaldırıldı.', oyun.mod_kod(p.id)), t); perform oyun.mod_log(p, 'ofis_kaldir', oyun.kad(u), format('%s #%s: %s', p_tur, p_id, m)); end if;
  if p_tur = 'mesaj' then update oyun.ofs_mesaj set gizli = true where id = q.id; elsif p_tur = 'defter' then update oyun.ofs_ziyaret set defter = null, defter_at = null where ofis_id = o.id and user_id = u; else update oyun.ofs set slogan = null where id = o.id; end if; perform oyun.ofs_sinyal(o.id); end $f$;

/* ================= vaat açıklama ve hatıra fotoğrafı ================= */
create or replace function public.ofs_vaat_acikla() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); a record; v text; n int; begin
  a := oyun.ofs_aday_sart(o, t); if o.vaat_at > t - interval '12 hours' then raise exception 'Vaatlerini 12 saatte bir açıklayabilirsin.'; end if;
  select string_agg('• ' || x.ad || case when x.y is not null then ' (' || x.y || ')' else '' end, E'\n' order by x.id), count(*) into v, n from (select q.id, tr.ad, case when tr.birim <> 'yok' then oyun.birim_yaz(q.hedef, tr.birim) end y from oyun.vaatler q join oyun.vaat_turleri tr on tr.kapsam = q.kapsam and tr.kod = q.kod where q.user_id = p.id and q.donem = o.donem and q.kapsam = o.grup) x;
  if coalesce(n, 0) = 0 then raise exception 'Önce vaatlerini seç.'; end if; perform public.akis_yaz(format('📣 Vaatlerimi seçim ofisimden açıklıyorum (%s, %s):%s%s', oyun.ofs_unvan(o), to_char(t at time zone 'Europe/Istanbul', 'DD.MM.YYYY'), E'\n', v));
  update oyun.ofs set vaat_at = t where id = o.id returning * into o; perform oyun.olay('secim', format('%s %s, seçim ofisinde %s vaadini açıkladı.', oyun.ofs_unvan(o), oyun.gorunen_ad(p.id), n), o.il_id, null, t); return oyun.ofs_json(o, p, t); end $f$;
alter table oyun.ani_foto drop constraint if exists ani_foto_tur_check; alter table oyun.ani_foto add constraint ani_foto_tur_check check (tur in ('anit','grup','tek','makam','gorusme','ziyaret','devir','ofis'));
select oyun_yonetim.yama('public.ani_paylas(bigint,text)', $a$when 'ziyaret' then f.ek ->> 'b' when 'devir'$a$, $b$when 'ziyaret' then f.ek ->> 'b' when 'ofis' then f.ek ->> 'b' when 'devir'$b$);
-- Aday çeker; yalnız içeride söz almış ya da deftere yazmış misafirler görünür (en çok 9), isteyen kendini çıkarır
create or replace function public.ofs_foto() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ofs_ben(); t timestamptz := oyun.simdi(); o oyun.ofs := oyun.ofs_benim(p); c bigint; v bigint; n int; e oyun.ofs_etkinlik := oyun.ofs_canli(o.id, t); begin
  if not oyun.ani_bulusma(p) then raise exception 'Fotoğraf çekimi şu an kapalı.'; end if; perform oyun.krk_zorunlu(p.id); if exists (select 1 from oyun.ofs_cekim where ofis_id = o.id and zaman > t - interval '10 minutes') then raise exception '10 dakikada bir fotoğraf çekebilirsin.'; end if; if (select count(*) from oyun.ofs_cekim where ofis_id = o.id and zaman > t - interval '24 hours') >= 6 then raise exception 'Bugünkü 6 fotoğraf hakkını kullandın.'; end if;
  insert into oyun.ofs_cekim(ofis_id, zaman) values (o.id, t) returning id into c;
  v := oyun.ani_yeni('ofis', c, p.id, t, jsonb_build_object('b', case e.tur when 'halk' then 'Halk buluşması, ' when 'basin' then 'Basın buluşması, ' else 'Seçim ofisi, ' end || oyun.gorunen_ad(p.id), 'ofis', jsonb_build_object('duzey', o.duzey, 'esya', (select jsonb_agg(urun) from oyun.ofs_esya where user_id = p.id), 'slogan', o.slogan, 'ad', oyun.gorunen_ad(p.id), 'unvan', oyun.ofs_unvan(o), 'renk', (select renk from oyun.partiler where id = p.parti_id), 'grup', o.grup, 'bag', p.parti_id is null, 'basin', coalesce(e.tur = 'basin', false),
    'vaat', (select jsonb_agg(tr.ad order by q.id) from oyun.vaatler q join oyun.vaat_turleri tr on tr.kapsam = q.kapsam and tr.kod = q.kod where q.user_id = p.id and q.donem = o.donem and q.kapsam = o.grup))));
  insert into oyun.ani_kisi(foto_id, user_id, durum, geldi_at, sira, kod, ad, unvan) select v, q.id, 'geldi', t, row_number() over (order by q.o, q.s desc nulls last), q.kod, oyun.gorunen_ad(q.id), oyun.unvan(q.id)
    from (select p.id, 0 o, null::timestamptz s, oyun.ofs_kod(p.id) kod union all (select z.user_id, 1, coalesce(z.ses, z.defter_at), g.kod from oyun.ofs_ziyaret z join oyun.krk_giyim g on g.user_id = z.user_id join oyun.profiller y on y.id = z.user_id and not coalesce(y.yasakli, false) where z.ofis_id = o.id and z.user_id <> p.id and z.son > t - interval '2 minutes' and (z.ses is not null or z.defter is not null) order by 3 desc nulls last limit 9)) q;
  get diagnostics n = row_count; if n < 2 then raise exception 'Fotoğraf için içeride söz almış ya da deftere yazmış, karakteri olan bir misafir gerekir.'; end if;
  insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, format('%s ile seçim ofisinde fotoğrafın çekildi. Albümünden açıp paylaşabilir ya da kendini çıkarabilirsin.', oyun.gorunen_ad(p.id)) from oyun.ani_kisi k where k.foto_id = v and k.user_id <> p.id; return jsonb_build_object('foto', v); end $f$;

/* ================= zamanlayıcı ================= */
create or replace function oyun.ofs_tick() returns int language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); e oyun.ofs_etkinlik; o oyun.ofs; n int := 0; begin
  if not pg_try_advisory_xact_lock(74271) then return -1; end if;
  for e in select * from oyun.ofs_etkinlik where durum = 'planli' and not hatirlat and bas > t and bas <= t + interval '10 minutes' order by bas limit 60 loop
    begin update oyun.ofs_etkinlik set hatirlat = true where id = e.id; insert into oyun.bildirimler(user_id, zaman, metin) select q.u, t, format('Seçim ofisindeki buluşma saat %s''de başlıyor: “%s”. Seçim › Seçim Ofisi ekranından gir.', to_char(e.bas at time zone 'Europe/Istanbul', 'HH24.MI'), e.konu) from (select k.user_id u from oyun.ofs_etk_kisi k where k.etk_id = e.id and k.gelecek union select x.aday from oyun.ofs x where x.id = e.ofis_id) q; n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('ofs_tick', sqlerrm, 'hatirlat ' || e.id); end; end loop;
  for e in select * from oyun.ofs_etkinlik where durum = 'planli' and bit <= t order by bit limit 60 loop begin perform oyun.ofs_etk_kapat(e, t); n := n + 1; exception when others then perform oyun.tick_hata_yaz('ofs_tick', sqlerrm, 'etkinlik ' || e.id); end; end loop;
  if extract(minute from t)::int % 5 = 0 then
    for o in select * from oyun.ofs where durum = 'acik' loop begin
      if exists (select 1 from oyun.ofs_adaylik(o.aday, t) x where x.donem = o.donem and x.grup = o.grup) then if o.adaysiz is not null then update oyun.ofs set adaysiz = null where id = o.id; end if;
      elsif o.adaysiz <= t - interval '24 hours' or not exists (select 1 from oyun.secimler s where s.donem = o.donem and s.tur in ('bel','mv','mv_ara') and oyun.vaat_grubu(s.tur) = o.grup and s.durum = 'bekliyor' and s.oy_bit > t) then perform oyun.ofs_kapat(o, t); n := n + 1;
      elsif o.adaysiz is null then update oyun.ofs set adaysiz = t where id = o.id; end if;
    exception when others then perform oyun.tick_hata_yaz('ofs_tick', sqlerrm, 'ofis ' || o.id); end; end loop;
    delete from oyun.ofs_duyuru_gun where gun < (t at time zone 'Europe/Istanbul')::date - 2; end if; return n; end $f$;
create or replace function oyun.ofs_kapat(o oyun.ofs, t timestamptz) returns void language plpgsql set search_path = '' as $f$
begin update oyun.ofs set durum = 'kapandi', kapanis = t where id = o.id and durum = 'acik'; if not found then return; end if; update oyun.ofs_etkinlik set durum = 'iptal' where ofis_id = o.id and durum = 'planli';
  perform oyun.bildir(o.aday, 'Seçim ofisindeki eşyalar deponda kaldı. Yeniden aday olunca yeni ofisine kendiliğinden yerleşir.', t); perform oyun.ofs_sinyal(o.id); end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('secim_ofisi', 'select oyun.ofs_tick()', 1, 0, 157, true) on conflict (adim) do nothing;
-- 5 dakika kala telefona hatırlatma (Ercan, 22.12.2026: gece de gider)
select oyun_yonetim.yama('oyun.randevu_push_tick(timestamptz)', $a$     where z.durum = 'kabul' and z.tarih > t and z.tarih <= t + interval '5 minutes'
  )$a$, $b$     where z.durum = 'kabul' and z.tarih > t and z.tarih <= t + interval '5 minutes'
    union all /*OFS_PUSH*/
    select k.user_id, 'rv5:of:' || e.id || ':' || extract(epoch from e.bas)::bigint, e.bas, 'Seçim ofisinde buluşma', e.konu, 'Seçim Ofisi ekranından gir.'
      from oyun.ofs_etkinlik e join oyun.ofs_etk_kisi k on k.etk_id = e.id and k.gelecek where e.durum = 'planli' and e.bas > t and e.bas <= t + interval '5 minutes'
    union all
    select o.aday, 'rv5:of:' || e.id || ':' || extract(epoch from e.bas)::bigint, e.bas, 'Ofisindeki buluşma', e.konu, 'Seçim Ofisi ekranından gir.'
      from oyun.ofs_etkinlik e join oyun.ofs o on o.id = e.ofis_id where e.durum = 'planli' and e.bas > t and e.bas <= t + interval '5 minutes'
    union all
    select d.user_id, 'rv5:od:' || d.id, d.saat, 'Seçim ofisi davetin', oyun.gorunen_ad(o.aday), 'Seçim Ofisi ekranından gir.'
      from oyun.ofs_davet d join oyun.ofs o on o.id = d.ofis_id and o.durum = 'acik' where d.durum = 'kabul' and not d.hatirlat and d.saat > t and d.saat <= t + interval '5 minutes'
  )$b$);

/* ================= bağımsız aday ofisi: MV ve belediye Seçim Ofisi'nin içinde, CB ayrı ================= */
create or replace function public.bag_ofis_panel(p_id bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.bag_ofis; s bigint; begin
  if p_id is null and t < oyun.bag_ofis_bas() then return jsonb_build_object('acilis', oyun.bag_ofis_bas(), 'liste', '[]'::jsonb); end if;
  select x into s from oyun.bag_ofis_secimleri(p.id, t) x join oyun.secimler y on y.id = x and y.tur in ('cb','cb2') where not exists (select 1 from oyun.bag_ofis z where z.secim_id = x and z.aday = p.id) limit 1;
  if p_id is not null then select * into o from oyun.bag_ofis where id = p_id; else select b.* into o from oyun.bag_ofis b join oyun.secimler y on y.id = b.secim_id and y.tur in ('cb','cb2') where b.aday = p.id and b.durum = 'acik' order by b.id desc limit 1; end if;
  return jsonb_build_object('acabilir', s is not null, 'ofis', case when o.id is not null then oyun.bag_ofis_oku(o, p.id) end,
    'liste', case when p_id is null then coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'aday', oyun.gr_kisi(x.aday), 'secim', se.tur, 'il', (select ad from oyun.iller where id = x.il_id), 'kasa', x.kasa, 'gonullu', (select count(*) from oyun.bag_ofis_gonullu where ofis_id = x.id), 'benim', x.aday = p.id) order by x.kasa desc) from (select * from oyun.bag_ofis where durum = 'acik' order by id desc limit 200) x join oyun.secimler se on se.id = x.secim_id and se.tur in ('cb','cb2')), '[]'::jsonb) end); end $f$;
create or replace function public.bag_ofis_ac() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s bigint; begin
  select x into s from oyun.bag_ofis_secimleri(p.id, t) x join oyun.secimler y on y.id = x and y.tur in ('cb','cb2') limit 1;
  if s is null and exists (select 1 from oyun.bag_ofis_secimleri(p.id, t)) then raise exception 'Milletvekili ve belediye adaylarının ofisi artık Seçim Ofisi ekranında. Uygulamayı kapatıp yeniden aç, Seçim › Seçim Ofisi''ne gir.'; end if;
  if t < oyun.bag_ofis_bas() then raise exception 'Bağımsız Cumhurbaşkanı adayı ofisleri % günü açılıyor.', to_char(oyun.bag_ofis_bas() at time zone 'Europe/Istanbul', 'DD.MM.YYYY'); end if; if s is null then raise exception 'Bu ofisi, partisi olmayan bağımsız Cumhurbaşkanı adayları açar.'; end if;
  insert into oyun.bag_ofis(secim_id, aday, il_id, acilis) select s, p.id, a.il_id, t from oyun.adaylar a where a.secim_id = s and a.user_id = p.id on conflict do nothing; if not found then raise exception 'Bu seçim için ofisini daha önce açtın.'; end if;
  perform oyun.olay('secim', format('Bağımsız aday %s seçim ofisini açtı.', oyun.gorunen_ad(p.id)), (select il_id from oyun.adaylar where secim_id = s and user_id = p.id), null, t); return public.bag_ofis_panel(); end $f$;

do $r$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname ~ '^ofs_' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^(ofs_|bag_ofis_)' loop execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated', r); end loop; end $r$;
