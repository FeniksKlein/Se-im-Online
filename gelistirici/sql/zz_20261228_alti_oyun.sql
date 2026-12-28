-- 28.12.2026 · ALTI YENİ OYUN: Yalancı Ansiklopedi, Halk Ne Der?, Aynı Kafadan, Köstebek, İsim Şehir, Blöf (Oyun Salonu'nun 10-15. oyunları; Ercan: "Hepsini yayına al ama nasıl oynanırlarını da anlatıcı basit bir dille yaz")
-- Ekran: www/yeni_oyun.js (window.YOY: odalı beş oyun, window.HLK: Halk Ne Der?), lobi www/oyun_salonu.js. Moderatör ekranı www/mod_merkezi.js (mmSalon).
-- zz_20261228_ikili_oyunlar.sql'den SONRA çalışır (salon_oyunlar, salon_sayilar, salon_ek'in SON hâli burada). parti_oyunlari, satranc ya da ikili SQL'i yeniden çalışırsa bu dosya da ardından çalıştırılmalı: po_* işlevlerini yerinde yamalar.
-- İÇERİK (83 bilgi ve cevabı, 85 kelime çifti, 100 halk sorusu, 1.495 İsim Şehir kelimesi) depoya YAZILMAZ: depo herkese açık. Canlıdaki yo_madde, yo_cift, hlk_soru, yo_liste tablolarındadır.
-- KALICI KURALLAR
--  1) Odalar parti oyunlarının odalarıdır (po_oda, po_uye, po_davet, po_seyirci, po_izle, po_is). Bu oyunların kuralları yo_* işlevlerindedir; gizli bilgi po_oda.veri'de durur, dışarı yalnız yo_json'un seçtiği kadar çıkar.
--  2) Para, kıdem, bahis yok. Haftalık/genel puan tablosu var (yo_puan).
--  3) Yazılan her şey süzgeçten geçer (yo_suz): küfür/hakaret, tehdit, nefret/bölücülük, bağlantı/telefon, kişi adı. Durdurulan yazı kimseye gitmez, yo_suzgec'e yazılır; aynı odada 3 kez durdurulan moderatör ekranına düşer.
--  4) İsim Şehir'in "İsim" hanesinde yalnız listedeki ön adlar sayılır, oylama yoktur (kimse bu haneyle birine laf atamasın).
--  5) Köstebek ve Blöf'te seyirci gizli kelimeyi ve kapalı zarları GÖRMEZ (oyuncuya fısıldamasın).
--  6) Şikâyet kendiliğinden ceza ya da gizleme doğurmaz; kararı moderatör verir (osk_*). Ekranı İçerik Masası (yoksa yedeği), baş moderatörler ve kurucu görür.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{ansik,halk,kafa,kostebek,isim,blof}';   Kapatma (tek oyun): update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'kostebek');
create table if not exists oyun.yo_ayar (oyun text primary key, sira int not null, ad text not null, en_az smallint not null, en_cok smallint not null, min_surum text not null default '2026.12.28-22', sure jsonb not null default '{}');
insert into oyun.yo_ayar(oyun, sira, ad, en_az, en_cok, sure) values
 ('ansik', 1, 'Yalancı Ansiklopedi', 3, 8, '{"yaz":35,"sec":20,"sonuc":14}'), ('halk', 2, 'Halk Ne Der?', 1, 1, '{}'), ('kafa', 3, 'Aynı Kafadan', 2, 2, '{"kelime":25,"goster":5}'),
 ('kostebek', 4, 'Köstebek', 4, 8, '{"ipucu":25,"oy":30,"oylar":6,"hak":25}'), ('isim', 5, 'İsim Şehir', 2, 8, '{"harf":4,"yaz":60,"oyla":18,"tablo":25}'), ('blof', 6, 'Blöf', 2, 6, '{"sira":30,"acik":14}')
on conflict (oyun) do nothing;
create table if not exists oyun.yo_madde (id int generated always as identity primary key, soru text not null unique, cevap text not null, yalan text[] not null, acik boolean not null default true);
create table if not exists oyun.yo_cift (a text not null, b text not null, primary key (a, b));
create table if not exists oyun.yo_liste (kat smallint not null, duz text not null, kelime text not null, primary key (kat, duz));
create table if not exists oyun.yo_gordu (user_id uuid not null references oyun.profiller(id) on delete cascade, madde int not null references oyun.yo_madde(id) on delete cascade, zaman timestamptz not null, primary key (user_id, madde));
create table if not exists oyun.yo_puan (user_id uuid not null references oyun.profiller(id) on delete cascade, oyun text not null, donem date not null, puan int not null default 0, g int not null default 0, m int not null default 0, son timestamptz not null, primary key (user_id, oyun, donem));   -- donem: haftanın pazartesisi | 2000-01-01 genel
create index if not exists yo_puan_sira on oyun.yo_puan(oyun, donem, puan desc);
create table if not exists oyun.yo_gun (user_id uuid not null references oyun.profiller(id) on delete cascade, oyun text not null, gun date not null, n int not null, primary key (user_id, oyun, gun));
create table if not exists oyun.yo_suzgec (id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, oyun text not null, oda_id bigint, yazi text not null, tur text not null, zaman timestamptz not null);
create index if not exists yo_suzgec_zaman on oyun.yo_suzgec(zaman desc);
create index if not exists yo_suzgec_oda on oyun.yo_suzgec(oda_id, user_id);
create table if not exists oyun.hlk_soru (id int generated always as identity primary key, soru text not null unique, sik text[] not null check (cardinality(sik) = 4), son_gun date, acik boolean not null default true);
create table if not exists oyun.hlk_tur (id int generated always as identity primary key, gun date not null unique, sorular int[] not null, bitis timestamptz not null, durum text not null default 'acik' check (durum in ('acik','bitti')), sonuc jsonb, kisi int);
create unique index if not exists hlk_tur_tek on oyun.hlk_tur(durum) where durum = 'acik';
create table if not exists oyun.hlk_cevap (tur_id int not null references oyun.hlk_tur(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, kendi int[] not null, tahmin int[] not null, dogru smallint, zaman timestamptz not null, primary key (tur_id, user_id));
create index if not exists hlk_cevap_kisi on oyun.hlk_cevap(user_id);
-- Oyun Salonu şikâyetleri
create table if not exists oyun.osk (
  id bigint generated always as identity primary key, anahtar text not null, kaynak text not null default 'sikayet' check (kaynak in ('sikayet','suzgec')), oda_id bigint, tur int, adim int, koltuk int, seyirci_id bigint, oyun text not null,
  hedef uuid not null references oyun.profiller(id) on delete cascade, yazi text, cizim text, yer text not null, baglam jsonb not null default '[]', ilk timestamptz not null, durum text not null default 'acik' check (durum in ('acik','karar')),
  karar text, karar_ad text, saat numeric, veren uuid references oyun.profiller(id) on delete set null, karar_at timestamptz
);
create unique index if not exists osk_anahtar on oyun.osk(anahtar) where durum = 'acik';
create index if not exists osk_durum on oyun.osk(durum, ilk); create index if not exists osk_hedef on oyun.osk(hedef, ilk desc); create index if not exists osk_karar on oyun.osk(karar_at desc) where durum = 'karar';
create table if not exists oyun.osk_kisi (osk_id bigint not null references oyun.osk(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, neden text not null, aciklama text, zaman timestamptz not null, haber boolean not null default false, primary key (osk_id, user_id));
create index if not exists osk_kisi_kisi on oyun.osk_kisi(user_id, zaman desc);
create table if not exists oyun.osk_uzak (user_id uuid primary key references oyun.profiller(id) on delete cascade, bitis timestamptz not null, osk_id bigint);
do $g$ declare r text; begin
  foreach r in array array['yo_ayar','yo_madde','yo_cift','yo_liste','yo_gordu','yo_puan','yo_gun','yo_suzgec','hlk_soru','hlk_tur','hlk_cevap','osk','osk_kisi','osk_uzak'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
end $g$;
alter table oyun.po_oda drop constraint if exists po_oda_oyun_check;
alter table oyun.po_oda add constraint po_oda_oyun_check check (oyun in ('manset','tercuman','ansik','kafa','kostebek','isim','blof'));

-- ---------------------------------------------------------------- SÜZGEÇ
create or replace function oyun.yo_kuc(p text) returns text language sql immutable set search_path = '' as $f$ select lower(translate(coalesce(p, ''), 'Iİ', 'ıi')) $f$;
create or replace function oyun.yo_duz(p text) returns text language sql immutable set search_path = '' as $f$ select regexp_replace(translate(oyun.yo_kuc(p), 'çğıöşüâîû', 'cgiosuaiu'), '[^a-z0-9]+', '', 'g') $f$;
create or replace function oyun.yo_kok(p text) returns text language sql immutable set search_path = '' as $f$ select regexp_replace(oyun.yo_duz(p), '(.{3,})(lar|ler)$', '\1') $f$;
-- "s a l a k" birleşir, "saaalak" kısalır
create or replace function oyun.yo_topla(p text) returns text language sql immutable set search_path = '' as $f$
  select regexp_replace(oyun.yo_kuc(p), '\m([a-zçğıöşü])[ .,_*-]+(?=[a-zçğıöşü]\M)', '\1', 'g') $f$;
create or replace function oyun.yo_tehdit(p text) returns boolean language sql immutable set search_path = '' as $f$
  select oyun.yo_topla(p) ~ '\m(?:geber[a-zçğıöşü]*|öldürürüm|öldürücem|öldüreceğim|öldürcem|kafana sık[a-zçğıöşü]*|kafanı kır[a-zçğıöşü]*|canını al[a-zçğıöşü]*|canını yak[a-zçğıöşü]*|evini (?:bas|bil|bul|yak)[a-zçğıöşü]*|adresini (?:bil|bul)[a-zçğıöşü]*|peşindeyim|belanı bul[a-zçğıöşü]*|(?:seni|sizi|hepinizi|onu) (?:[a-zçğıöşü]+ ){0,3}(?:öldür|gebert|döv|vur|bıçakla|keser|bitir|yakar|mahved|süründür|bulur|bulaca|bulucam)[a-zçğıöşü]*)\M' $f$;
create or replace function oyun.yo_hakaret(p text) returns boolean language sql immutable set search_path = '' as $f$
  select t ~ '\m(?:serefsiz|namussuz|haysiyetsiz|yavsak|surtuk|pust|gerzek|mal herif|gerizekali|geri zekali|pislik herif|soysuz|kansiz|kansız|adi herif|hain köpek|köpek soyu)[a-zçğıöşü]*\M' or oyun.po_kufur(p) or oyun.po_kufur(t) or oyun.po_kufur(regexp_replace(t, '(.)\1{2,}', '\1', 'g')) from (select oyun.yo_topla(p) t) q $f$;
create or replace function oyun.yo_nefret(p text) returns boolean language plpgsql stable set search_path = '' as $f$
declare b boolean := false; t text := oyun.yo_topla(p);
begin
  if t ~ '\m(?:kürdistan[a-zçğıöşü]*|kurdistan[a-zçğıöşü]*|ırkına|soykırım[a-zçğıöşü]*|gavur[a-zçğıöşü]*|nazi|naziler|hitler[a-zçğıöşü]*)\M' then return true; end if;
  if to_regprocedure('oyun.bolucu(text)') is not null then execute 'select oyun.bolucu($1)' into b using p; end if; return coalesce(b, false);
end $f$;
-- null: temiz | kufur | tehdit | nefret | baglanti | isim
create or replace function oyun.yo_suz(p text, p_isim boolean default true) returns text language plpgsql stable set search_path = '' as $f$
declare b boolean := false;
begin
  if oyun.yo_tehdit(p) then return 'tehdit'; end if; if oyun.yo_nefret(p) then return 'nefret'; end if; if oyun.yo_hakaret(p) then return 'kufur'; end if;
  if to_regprocedure('oyun.kufurlu(text)') is not null then execute 'select oyun.kufurlu($1)' into b using p; if b then return 'kufur'; end if; end if;
  if oyun.yo_kuc(p) ~ 'https?:|www\.|\.(?:com|net|org|io|me|app|tr)\M|[0-9][0-9 ]{8,}[0-9]' then return 'baglanti'; end if;
  if p_isim and oyun.po_isimli(p) then return 'isim'; end if;
  return null;
end $f$;
create or replace function oyun.yo_suz_mesaj(p_tur text) returns text language sql immutable set search_path = '' as $f$
  select case p_tur when 'tehdit' then 'Tehdit yasak. Bu yazı gönderilmedi.' when 'nefret' then 'Nefret ve bölücülük içeren yazı yasak.' when 'kufur' then 'Küfür ve hakaret yasak. Başka türlü yaz.' when 'baglanti' then 'Bağlantı ve telefon numarası yazılamaz.' when 'isim' then 'Kişi adı yasak. “Komşu teyze” ya da “bir başkan” gibi yaz.' end $f$;
-- Bütün salon oyunlarının yazısı (oda adı, manşet, çeviri, seyirci yazısı) artık tehdit ve nefret için de süzülür
create or replace function oyun.po_yazi(p text, p_sinir int, p_isim boolean) returns text language plpgsql set search_path = '' as $f$
declare m text := oyun.metin_temizle(p, p_sinir);
begin
  if oyun.po_kufur(m) or oyun.yo_hakaret(m) then raise exception 'Küfür ve hakaret yasak. Başka türlü yaz.'; end if;
  if oyun.yo_tehdit(m) then raise exception 'Tehdit yasak. Bu yazı gönderilmedi.'; end if;
  if oyun.yo_nefret(m) then raise exception 'Nefret ve bölücülük içeren yazı yasak.'; end if;
  if p_isim and oyun.po_isimli(m) then raise exception 'Kişi adı yasak. “Bir belediye başkanı” ya da “komşu teyze” gibi yaz.'; end if;
  return m;
end $f$;

-- ---------------------------------------------------------------- ORTAK
create or replace function oyun.yo_mu(p_oyun text) returns boolean language sql immutable set search_path = '' as $f$ select p_oyun in ('ansik','kafa','kostebek','isim','blof') $f$;
create or replace function oyun.po_cok(p_oyun text) returns int language sql stable set search_path = '' as $f$ select coalesce((select en_cok from oyun.yo_ayar where oyun = p_oyun and oyun.yo_mu(p_oyun)), (select en_cok from oyun.po_ayar where id))::int $f$;
create or replace function oyun.po_az(p_oyun text) returns int language sql stable set search_path = '' as $f$ select coalesce((select en_az from oyun.yo_ayar where oyun = p_oyun and oyun.yo_mu(p_oyun)), (select en_az from oyun.po_ayar where id))::int $f$;
create or replace function oyun.po_ad(p_oyun text) returns text language sql stable set search_path = '' as $f$ select coalesce((select ad from oyun.yo_ayar where oyun = p_oyun), case p_oyun when 'manset' then 'Kulaktan Kulağa Manşet' else 'Tercüman' end) $f$;
-- Oyuncudan iş beklenen aşama
create or replace function oyun.po_beklenir(o oyun.po_oda) returns boolean language sql immutable set search_path = '' as $f$
  select case when oyun.yo_mu(o.oyun) then o.asama in ('yaz','sec','kelime','ipucu','oy','hak','oyla','sira') else o.asama in ('adim','lider','cevir','oyla') end $f$;
-- Herkes hazır olunca süre beklenmeden geçilen aşama (sonuç ekranında herkes "Devam" derse de geçer)
create or replace function oyun.po_yoklanir(o oyun.po_oda) returns boolean language sql immutable set search_path = '' as $f$ select oyun.po_beklenir(o) or (oyun.yo_mu(o.oyun) and o.asama in ('sonuc','goster','tablo','acik')) $f$;
create or replace function oyun.yo_asama(o oyun.po_oda, p_asama text) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare s jsonb; begin select sure into s from oyun.yo_ayar where oyun = o.oyun; o.asama := p_asama; o.sn := (s ->> p_asama)::int; o.son_at := clock_timestamp() + make_interval(secs => o.sn + case when oyun.po_beklenir(o) then (select pay_sn from oyun.po_ayar where id) else 0 end); o.rev := o.rev + 1; return o; end $f$;
create or replace function oyun.yo_isaret(o oyun.po_oda, p_koltuk int, p_tur int, p_adim int, p_metin text, p_hedef int, p_oto boolean) returns void language sql volatile set search_path = '' as $f$
  insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, hedef, oto) select o.id, p_tur, p_adim, p_koltuk, (select user_id from oyun.po_uye where oda_id = o.id and koltuk = p_koltuk), p_metin, p_hedef, p_oto on conflict do nothing $f$;

-- Bu aşamada kim ne yapacak: (tur, adim); null = beklenmiyor. adim 7 = sonuç ekranında "Devam"
create or replace function oyun.yo_isi(o oyun.po_oda, p_koltuk int) returns int[] language plpgsql stable set search_path = '' as $f$
begin
  if o.durum <> 'oyunda' then return null; end if;
  case o.asama
    when 'yaz' then return array[o.tur, case when o.oyun = 'isim' then 9 else 0 end];
    when 'sec' then return array[o.tur, 1];
    when 'kelime' then return array[o.tur, 0];
    when 'sonuc', 'goster', 'tablo' then return array[o.tur, 7];
    when 'ipucu' then if (o.veri -> 'sira' ->> (o.veri ->> 'x')::int)::int = p_koltuk then return array[o.tur, 0]; end if;
    when 'oy' then return array[9, 1];
    when 'hak' then if (o.veri ->> 'm')::int = p_koltuk then return array[9, 2]; end if;
    when 'oyla' then if exists (select 1 from jsonb_array_elements(o.veri -> 'oyl') e where not e -> 'k' @> to_jsonb(p_koltuk)) then return array[o.tur, 8]; end if;
    when 'sira' then if (o.veri ->> 's')::int = p_koltuk then return array[(o.veri ->> 'h')::int, 0]; end if;
    when 'acik' then return array[(o.veri ->> 'el')::int, 7];
    else null;
  end case;
  return null;
end $f$;

-- Puan tablosu: birinci 3, ikinci 1 (4 ve üstü kişide); köstebek 3, yakalayanlar 1; aynı kafadan 3/2/1. Aynı cihazdan iki hesap varsa ya da günde 10 oyunu geçince yazılmaz.
create or replace function oyun.yo_puan_ekle(u uuid, p_oyun text, p_puan int, p_g boolean) returns void language plpgsql volatile set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); d date;
begin
  foreach d in array array[date '2000-01-01', date_trunc('week', t at time zone 'Europe/Istanbul')::date] loop
    insert into oyun.yo_puan as q (user_id, oyun, donem, puan, g, m, son) values (u, p_oyun, d, p_puan, p_g::int, 1, t) on conflict (user_id, oyun, donem) do update set puan = q.puan + excluded.puan, g = q.g + excluded.g, m = q.m + 1, son = case when excluded.puan > 0 then excluded.son else q.son end;
  end loop;
end $f$;
create or replace function oyun.yo_puan_yaz(o oyun.po_oda) returns void language plpgsql volatile set search_path = '' as $f$
declare r record; n int; v_gun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; p int; tn int;
begin
  select count(*) into n from oyun.po_uye where oda_id = o.id and user_id is not null; if n < 2 then return; end if;
  if exists (select 1 from (select c, count(distinct y.user_id) k from oyun.po_uye y cross join lateral oyun.ye_cihazlar(y.user_id, clock_timestamp()) c where y.oda_id = o.id and y.user_id is not null group by c) z where z.k > 1) then return; end if;
  for r in select y.*, rank() over (order by y.puan desc) s from oyun.po_uye y where y.oda_id = o.id loop
    continue when r.user_id is null or r.uyur;
    p := case o.oyun when 'kafa' then case when o.veri ? 'bul' then case when o.tur < 3 then 3 when o.tur < 6 then 2 else 1 end else 0 end
      when 'kostebek' then case when r.puan >= 3 then 3 when r.puan > 0 then 1 else 0 end else case when r.s = 1 and r.puan > 0 then 3 when r.s = 2 and n >= 4 and r.puan > 0 then 1 else 0 end end;
    insert into oyun.yo_gun as g (user_id, oyun, gun, n) values (r.user_id, o.oyun, v_gun, 1) on conflict (user_id, oyun, gun) do update set n = g.n + 1 returning g.n into tn;
    if tn <= 10 then perform oyun.yo_puan_ekle(r.user_id, o.oyun, p, p > 0); end if;
  end loop;
end $f$;
create or replace function oyun.yo_bitir(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
begin begin perform oyun.yo_puan_yaz(o); exception when others then raise warning 'yo_puan %: %', o.id, sqlerrm; end; return oyun.po_bitir(o); end $f$;

-- ---------------------------------------------------------------- YALANCI ANSİKLOPEDİ
create or replace function oyun.yo_madde_ac(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare m int; e int[] := array(select jsonb_array_elements_text(coalesce(o.veri -> 'eski', '[]'))::int);
begin
  -- odadakilerin en az gördüğü madde; hepsi görülmüşse en eskiden görülen
  select q.id into m from oyun.yo_madde q left join lateral (select count(*) n, max(g.zaman) z from oyun.yo_gordu g join oyun.po_uye y on y.user_id = g.user_id and y.oda_id = o.id where g.madde = q.id) s on true where q.acik and not q.id = any(e) order by s.n, s.z nulls first, random() limit 1;
  insert into oyun.yo_gordu(user_id, madde, zaman) select user_id, m, clock_timestamp() from oyun.po_uye where oda_id = o.id and user_id is not null on conflict (user_id, madde) do update set zaman = excluded.zaman;
  o.veri := jsonb_build_object('m', m, 'eski', to_jsonb(e || m)); return oyun.yo_asama(o, 'yaz');
end $f$;
create or replace function oyun.yo_ansik_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare q oyun.yo_madde; r record; d int; h int;
begin
  select * into q from oyun.yo_madde where id = (o.veri ->> 'm')::int;
  if o.asama = 'yaz' then
    for r in select y.koltuk, row_number() over (order by random()) i from oyun.po_uye y where y.oda_id = o.id and not exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 0 and x.koltuk = y.koltuk) loop
      perform oyun.yo_isaret(o, r.koltuk, o.tur, 0, coalesce((select l from unnest(q.yalan) l where not exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 0 and oyun.yo_duz(x.metin) = oyun.yo_duz(l)) order by random() limit 1), q.yalan[1]), null, true);
    end loop;
    o.veri := o.veri || jsonb_build_object('sec', (select jsonb_agg(z.j order by random()) from (select jsonb_build_object('m', min(x.metin), 'k', jsonb_agg(x.koltuk order by x.koltuk)) j from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 0 group by oyun.yo_duz(x.metin) union all select jsonb_build_object('m', q.cevap, 'k', '[]'::jsonb, 'd', true)) z));
    for r in select koltuk from oyun.po_uye where oda_id = o.id and bot is not null loop
      select i::int - 1 into h from jsonb_array_elements(o.veri -> 'sec') with ordinality t(e, i) where not e -> 'k' @> to_jsonb(r.koltuk) order by (e ? 'd') and random() < .35 desc, random() limit 1;
      perform oyun.yo_isaret(o, r.koltuk, o.tur, 1, null, h, true);
    end loop;
    return oyun.yo_asama(o, 'sec');
  elsif o.asama = 'sec' then
    for r in select x.koltuk, o.veri -> 'sec' -> x.hedef e from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 1 and x.hedef is not null loop
      if r.e ? 'd' then update oyun.po_uye set puan = puan + 1 where oda_id = o.id and koltuk = r.koltuk;
      else update oyun.po_uye set puan = puan + 2 where oda_id = o.id and koltuk in (select jsonb_array_elements_text(r.e -> 'k')::int); end if;
    end loop;
    return oyun.yo_asama(o, 'sonuc');
  end if;
  if o.tur + 1 < o.tur_s then o.tur := o.tur + 1; return oyun.yo_madde_ac(o); end if; return oyun.yo_bitir(o);
end $f$;

-- ---------------------------------------------------------------- AYNI KAFADAN
create or replace function oyun.yo_kafa_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare a text; b text;
begin
  if o.asama = 'kelime' then
    perform oyun.yo_isaret(o, k, o.tur, 0, null, null, true) from generate_series(0, 1) k;
    select metin into a from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 0 and koltuk = 0; select metin into b from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 0 and koltuk = 1;
    if a is not null and b is not null then o.veri := o.veri || jsonb_build_object('cift', o.tur); if oyun.yo_kok(a) = oyun.yo_kok(b) then o.veri := o.veri || '{"bul":true}'; update oyun.po_uye set puan = 1 where oda_id = o.id; end if; end if;
    return oyun.yo_asama(o, 'goster');
  end if;
  if o.veri ? 'bul' or o.tur + 1 >= o.tur_s or (select count(*) from oyun.po_uye where oda_id = o.id and acik) < 2 then return oyun.yo_bitir(o); end if;
  o.tur := o.tur + 1; return oyun.yo_asama(o, 'kelime');
end $f$;

-- ---------------------------------------------------------------- KÖSTEBEK
create or replace function oyun.yo_kostebek_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare n int := oyun.po_n(o.id); x int := (o.veri ->> 'x')::int; m int := (o.veri ->> 'm')::int; k int; en int; b boolean;
begin
  if o.asama = 'ipucu' then
    perform oyun.yo_isaret(o, (o.veri -> 'sira' ->> x)::int, o.tur, 0, null, null, true); x := x + 1;
    if x >= n then x := 0; o.tur := o.tur + 1; end if; o.veri := o.veri || jsonb_build_object('x', x);
    return oyun.yo_asama(o, case when o.tur >= 2 then 'oy' else 'ipucu' end);
  elsif o.asama = 'oy' then
    select max(c) into en from (select count(*) c from oyun.po_is where oda_id = o.id and tur = 9 and adim = 1 and hedef is not null group by hedef) z;
    select case when count(*) = 1 then min(h) end into k from (select hedef h from oyun.po_is where oda_id = o.id and tur = 9 and adim = 1 and hedef is not null group by hedef having count(*) = en) z;
    o.veri := o.veri || jsonb_build_object('sec', k); return oyun.yo_asama(o, 'oylar');
  elsif o.asama = 'oylar' and (o.veri ->> 'sec')::int = m and exists (select 1 from oyun.po_uye where oda_id = o.id and koltuk = m and acik) then return oyun.yo_asama(o, 'hak');
  end if;
  b := coalesce((select oyun.yo_kok(metin) = oyun.yo_kok(o.veri ->> 'ana') from oyun.po_is where oda_id = o.id and tur = 9 and adim = 2 and koltuk = m), false);
  o.veri := o.veri || jsonb_build_object('bildi', b); b := b or (o.veri ->> 'sec')::int is distinct from m; o.veri := o.veri || jsonb_build_object('kz', b);
  update oyun.po_uye set puan = case when koltuk = m then case when b then 3 else 0 end else case when b then 0 else 2 end end where oda_id = o.id;
  return oyun.yo_bitir(o);
end $f$;

-- ---------------------------------------------------------------- İSİM ŞEHİR
create or replace function oyun.yo_isim_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare h text := o.veri -> 'harf' ->> o.tur; r record; d jsonb := '{}'; l jsonb := '[]'; e jsonb; i int := 0; ev int; ha int; tb jsonb := '{}'; tp jsonb := '{}'; v int;
begin
  if o.asama = 'harf' then o.veri := o.veri - 'ilk'; return oyun.yo_asama(o, 'yaz'); end if;
  if o.asama = 'yaz' then
    -- ok: listede | harf: başka harf | liste: ön ad listesinde yok | oy: oyuncular oylayacak
    for r in select x.koltuk, x.adim, x.metin, exists (select 1 from oyun.yo_liste y where y.kat = x.adim and y.duz = oyun.yo_duz(x.metin)) var from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim < 6 and x.metin is not null loop
      d := d || jsonb_build_object(r.koltuk || '.' || r.adim, case when left(oyun.yo_kuc(r.metin), 1) <> oyun.yo_kuc(h) then 'harf' when r.var then 'ok' when r.adim = 0 then 'liste' else 'oy' end);
    end loop;
    select coalesce(jsonb_agg(z.j order by z.a, z.w), '[]') into l from (select x.adim a, oyun.yo_duz(x.metin) w, jsonb_build_object('q', x.adim, 'w', min(x.metin), 'k', jsonb_agg(x.koltuk order by x.koltuk)) j from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim < 6 and d ->> (x.koltuk || '.' || x.adim) = 'oy' group by 1, 2 order by 1, 2 limit 16) z;
    o.veri := (o.veri || jsonb_build_object('d', d, 'oyl', l)) - 'ilk'; if l <> '[]' then return oyun.yo_asama(o, 'oyla'); end if;
  end if;
  if o.asama in ('yaz','oyla') then
    d := o.veri -> 'd';
    for e in select * from jsonb_array_elements(o.veri -> 'oyl') loop
      select count(*) filter (where substr(ek, i + 1, 1) = '1'), count(*) filter (where substr(ek, i + 1, 1) = '0') into ev, ha from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 8;
      for r in select jsonb_array_elements_text(e -> 'k') k loop d := d || jsonb_build_object(r.k || '.' || (e ->> 'q'), case when ev > 0 and ev >= ha then 'kabul' else 'red' end); end loop; i := i + 1;
    end loop;
    for r in select x.koltuk, x.adim, d ->> (x.koltuk || '.' || x.adim) s, count(*) filter (where d ->> (x.koltuk || '.' || x.adim) in ('ok','kabul')) over (partition by x.adim, oyun.yo_duz(x.metin)) c from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim < 6 and x.metin is not null loop
      v := case when r.s = 'oy' or r.s not in ('ok','kabul') then 0 when r.c > 1 then 5 else 10 end; if r.s = 'oy' then d := d || jsonb_build_object(r.koltuk || '.' || r.adim, 'red'); end if;
      tb := tb || jsonb_build_object(r.koltuk || '.' || r.adim, v); tp := tp || jsonb_build_object(r.koltuk::text, coalesce((tp ->> r.koltuk::text)::int, 0) + v);
    end loop;
    update oyun.po_uye set puan = puan + coalesce((tp ->> koltuk::text)::int, 0) where oda_id = o.id;
    o.veri := o.veri || jsonb_build_object('d', d, 'tb', tb, 'tp', tp); return oyun.yo_asama(o, 'tablo');
  end if;
  if o.tur + 1 < o.tur_s then o.tur := o.tur + 1; return oyun.yo_asama(o, 'harf'); end if; return oyun.yo_bitir(o);
end $f$;

-- ---------------------------------------------------------------- BLÖF
-- n kapalı zarda en az k tane istenen sayı çıkma olasılığı
create or replace function oyun.yo_olas(k int, n int) returns numeric language sql immutable set search_path = '' as $f$
  select case when k <= 0 then 1 when k > n then 0 else (select sum((select coalesce(exp(sum(ln((n - i)::numeric / (i + 1)))), 1) from generate_series(0, j - 1) i) * power(1/6.0, j) * power(5/6.0, n - j)) from generate_series(k, n) j) end $f$;
create or replace function oyun.yo_blof_el(o oyun.po_oda, s int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare z jsonb;
begin
  select jsonb_object_agg(k, (select jsonb_agg(d order by d) from (select 1 + floor(random() * 6)::int d from generate_series(1, v::int) where k is not null) q)) into z from jsonb_each_text(o.veri -> 'n') t(k, v) where v::int > 0;
  o.veri := (o.veri - 'id' - 'say' - 'kay' - 'yal') || jsonb_build_object('z', z, 's', s, 'el', (o.veri ->> 'el')::int + 1, 'h', (o.veri ->> 'h')::int + 1); o.tur := least(o.tur + 1, 9999); return oyun.yo_asama(o, 'sira');
end $f$;
create or replace function oyun.yo_blof_sonraki(o oyun.po_oda, s int) returns int language sql stable set search_path = '' as $f$
  select k::int from jsonb_each_text(o.veri -> 'n') t(k, v) where v::int > 0 order by (k::int <= s), k::int limit 1 $f$;
create or replace function oyun.yo_blof_hamle(o oyun.po_oda, p_k int, p_q int, p_f int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare i jsonb := o.veri -> 'id'; t int; c int;
begin
  if p_q is null then   -- "Yalan!"
    if i is null then raise exception 'Önce biri iddia etmeli.'; end if;
    select count(*) into c from jsonb_each(o.veri -> 'z') z, jsonb_array_elements_text(z.value) d where d::int = (i ->> 'f')::int;
    o.veri := o.veri || jsonb_build_object('say', c, 'yal', p_k, 'kay', case when c >= (i ->> 'q')::int then p_k else (i ->> 'k')::int end); return oyun.yo_asama(o, 'acik');
  end if;
  select sum(v::int) into t from jsonb_each_text(o.veri -> 'n') x(k, v);
  if p_f not between 1 and 6 or p_q < 1 or p_q > t then raise exception 'Masada % zar var, bundan fazlasını söyleyemezsin.', t; end if;
  if i is not null and not (p_q > (i ->> 'q')::int or (p_q = (i ->> 'q')::int and p_f > (i ->> 'f')::int)) then raise exception 'Daha yüksek bir iddia söyle ya da “Yalan!” de.'; end if;
  o.veri := o.veri || jsonb_build_object('id', jsonb_build_object('q', p_q, 'f', p_f, 'k', p_k), 's', oyun.yo_blof_sonraki(o, p_k), 'h', (o.veri ->> 'h')::int + 1); return oyun.yo_asama(o, 'sira');
end $f$;
create or replace function oyun.yo_blof_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare s int := (o.veri ->> 's')::int; i jsonb := o.veri -> 'id'; b int[]; t int; r record; k int; v jsonb; el jsonb;
begin
  if o.asama = 'sira' then   -- süresi dolan ya da uykudaki oyuncunun yerine makul hamle
    b := array(select jsonb_array_elements_text(o.veri -> 'z' -> s::text)::int); select sum(x::int) into t from jsonb_each_text(o.veri -> 'n') q(a, x);
    if i is not null and oyun.yo_olas((i ->> 'q')::int - (select count(*)::int from unnest(b) d where d = (i ->> 'f')::int), t - cardinality(b)) < .35 then return oyun.yo_blof_hamle(o, s, null, null); end if;
    select q, f, oyun.yo_olas(q - (select count(*)::int from unnest(b) d where d = f), t - cardinality(b)) p into r from generate_series(coalesce((i ->> 'q')::int, 1), coalesce((i ->> 'q')::int + 1, 1)) q, generate_series(1, 6) f
      where q <= t and (i is null or q > (i ->> 'q')::int or f > (i ->> 'f')::int) order by p desc, random() limit 1;
    if r.q is null then return oyun.yo_blof_hamle(o, s, null, null); end if; return oyun.yo_blof_hamle(o, s, r.q, r.f);
  end if;
  -- el bitti: kaybeden bir zar verir, masadan kalkan elenir
  k := (o.veri ->> 'kay')::int; v := o.veri -> 'n'; el := coalesce(o.veri -> 'elenen', '[]'); v := v || jsonb_build_object(k::text, (v ->> k::text)::int - 1);
  for r in select koltuk from oyun.po_uye where oda_id = o.id and user_id is not null and not acik loop v := v || jsonb_build_object(r.koltuk::text, 0); end loop;
  for r in select a from jsonb_each_text(v) q(a, x) where x::int = 0 and not el @> to_jsonb(a::int) order by a::int loop el := el || to_jsonb(r.a::int); end loop;
  o.veri := o.veri || jsonb_build_object('n', v, 'elenen', el);
  if (select count(*) from jsonb_each_text(v) q(a, x) where x::int > 0) <= 1 or (o.veri ->> 'h')::int > 900 then
    update oyun.po_uye y set puan = coalesce((select q.i::int - 1 from jsonb_array_elements_text(el) with ordinality q(e, i) where q.e::int = y.koltuk), jsonb_array_length(el)) where y.oda_id = o.id; return oyun.yo_bitir(o);
  end if;
  return oyun.yo_blof_el(o, case when (v ->> k::text)::int > 0 then k else oyun.yo_blof_sonraki(o, k) end);
end $f$;

-- ---------------------------------------------------------------- BAŞLAT, GEÇ
create or replace function oyun.yo_basla(o oyun.po_oda, n int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare c record; m int; b boolean := random() < .5;
begin
  o.veri := o.veri - 'sonraki';
  if o.oyun = 'ansik' then o.tur_s := 6; o.veri := '{}'; return oyun.yo_madde_ac(o);
  elsif o.oyun = 'kafa' then o.tur_s := 10; o.veri := '{}'; return oyun.yo_asama(o, 'kelime');
  elsif o.oyun = 'kostebek' then
    select * into c from oyun.yo_cift order by random() limit 1; m := floor(random() * n)::int; o.tur_s := 2;
    o.veri := jsonb_build_object('ana', case when b then c.a else c.b end, 'kos', case when b then c.b else c.a end, 'm', m, 'x', 0, 'sira', (select jsonb_agg(g order by random()) from generate_series(0, n - 1) g)); return oyun.yo_asama(o, 'ipucu');
  elsif o.oyun = 'isim' then o.tur_s := 5; o.veri := jsonb_build_object('harf', (select jsonb_agg(h) from (select h from unnest(string_to_array('A,B,D,E,F,H,K,M,N,P,S,T,Y,Z', ',')) h order by random() limit 5) q)); return oyun.yo_asama(o, 'harf');
  end if;
  o.veri := jsonb_build_object('n', (select jsonb_object_agg(g::text, 5) from generate_series(0, n - 1) g), 'el', 0, 'h', 0); return oyun.yo_blof_el(o, floor(random() * n)::int);
end $f$;
create or replace function oyun.yo_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare q record; v_sur boolean := o.son_at <= clock_timestamp(); v_iptal boolean := not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id is not null and acik);
begin
  if v_sur and oyun.po_beklenir(o) then
    for q in select * from oyun.po_uye where oda_id = o.id and user_id is not null and acik and not uyur loop
      if oyun.yo_isi(o, q.koltuk) is not null and not oyun.po_hazir(o, q.koltuk) then update oyun.po_uye set ih = ih + 1, uyur = (ih + 1 >= 2) where oda_id = o.id and koltuk = q.koltuk; end if;
    end loop;
  end if;
  -- herkes uykudaysa oyun boşuna sürmez
  if not v_iptal and v_sur then
    if oyun.po_uyanik(o.id) = 0 then o.veri := o.veri || jsonb_build_object('bos', coalesce((o.veri ->> 'bos')::int, 0) + 1); v_iptal := (o.veri ->> 'bos')::int >= 5; else o.veri := o.veri - 'bos'; end if;
  end if;
  if v_iptal then o.durum := 'iptal'; o.asama := 'son'; o.son_at := null; o.bitis := clock_timestamp(); o.rev := o.rev + 1; update oyun.po_uye set acik = false where oda_id = o.id; return o; end if;
  return case o.oyun when 'ansik' then oyun.yo_ansik_gec(o) when 'kafa' then oyun.yo_kafa_gec(o) when 'kostebek' then oyun.yo_kostebek_gec(o) when 'isim' then oyun.yo_isim_gec(o) else oyun.yo_blof_gec(o) end;
end $f$;

-- ---------------------------------------------------------------- EKRANA GİDEN
create or replace function oyun.yo_m(q oyun.po_is) returns text language sql immutable set search_path = '' as $f$ select case when q.gizli then 'Bu yazı gizlendi' else q.metin end $f$;
create or replace function oyun.yo_json(o oyun.po_oda, u uuid) returns jsonb language plpgsql stable set search_path = '' as $f$
declare b oyun.po_uye; j jsonb; v jsonb := o.veri; k int; i int[]; v_son boolean := o.durum = 'bitti';
begin
  select * into b from oyun.po_uye where oda_id = o.id and user_id = u and (acik or o.durum <> 'oyunda'); k := b.koltuk;
  j := jsonb_build_object('id', o.id, 'oyun', o.oyun, 'ad', o.ad, 'davetli', o.davetli, 'izlenir', o.izlenir, 'durum', o.durum, 'asama', o.asama, 'tur', o.tur, 'turS', o.tur_s, 'rev', o.rev, 'sn', o.sn, 'tepki', to_jsonb(o.tepki),
    'kalan', case when o.son_at is not null then round((extract(epoch from o.son_at - clock_timestamp()) - case when oyun.po_beklenir(o) then (select pay_sn from oyun.po_ayar where id) else 0 end)::numeric, 1) end, 'enAz', oyun.po_az(o.oyun), 'enCok', oyun.po_cok(o.oyun), 'ben', k, 'sahibim', o.sahip is not distinct from u,
    'gorevli', case when k is null or v_son then (select oyun.dvr_gorevli(p) from oyun.profiller p where p.id = u) end,
    'baslatir', o.durum = 'bekliyor' and k is not null and (o.sahip = u or not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = o.sahip and y.son > clock_timestamp() - interval '60 seconds')),
    'sonraki', case when v_son then (select jsonb_build_object('id', q.id, 'n', (select count(*) from oyun.po_uye y where y.oda_id = q.id), 'kim', oyun.kht_kisi(q.sahip)) from oyun.po_oda q where q.id = (v ->> 'sonraki')::bigint and q.durum = 'bekliyor') end,
    'uyeler', (select jsonb_agg(oyun.po_kisi(y) || jsonb_build_object('k', y.koltuk, 'puan', y.puan, 'sahip', y.user_id is not null and y.user_id = o.sahip, 'yok', y.user_id is not null and o.durum = 'oyunda' and (y.uyur or not y.acik), 'is', oyun.yo_isi(o, y.koltuk) is not null, 'hazir', y.bot is not null or oyun.po_hazir(o, y.koltuk)) || case when v ? 'n' then jsonb_build_object('zar', (v -> 'n' ->> y.koltuk::text)::int) else '{}'::jsonb end order by y.koltuk) from oyun.po_uye y where y.oda_id = o.id),
    'izleyen', (select count(*) from oyun.po_izle z where z.oda_id = o.id and z.son > clock_timestamp() - interval '100 seconds'),
    'cagrilan', case when o.sahip = u and o.durum = 'bekliyor' then coalesce((select jsonb_agg(oyun.kht_kisi(d.user_id) || jsonb_build_object('red', d.red) order by d.zaman) from oyun.po_davet d where d.oda_id = o.id and not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = d.user_id)), '[]'::jsonb) end,
    'seyirci', case when v_son or k is null then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id) from (select * from oyun.po_seyirci z where z.oda_id = o.id and not z.gizli and not oyun.engelli(u, z.user_id) order by z.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end);
  if o.durum not in ('oyunda','bitti') then return j; end if;
  i := case when k is not null then oyun.yo_isi(o, k) end;
  j := j || jsonb_build_object('is', to_jsonb(i), 'bitti', i is not null and oyun.po_hazir(o, k));
  if o.oyun = 'ansik' then
    if v_son then return j; end if;
    j := j || jsonb_build_object('soru', (select soru from oyun.yo_madde where id = (v ->> 'm')::int), 'benim', (select metin from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 0 and koltuk = k));
    if o.asama in ('sec','sonuc') then
      j := j || jsonb_build_object('oyum', (select hedef from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 1 and koltuk = k), 'sec', (select jsonb_agg(jsonb_build_object('i', t.n - 1, 'm', case when exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 0 and x.gizli and t.e -> 'k' @> to_jsonb(x.koltuk)) then 'Bu yazı gizlendi' else t.e ->> 'm' end, 'ben', k is not null and t.e -> 'k' @> to_jsonb(k))
        || case when o.asama = 'sonuc' then jsonb_build_object('d', t.e ? 'd', 'k', t.e -> 'k', 'o', (select coalesce(jsonb_agg(x.koltuk order by x.koltuk), '[]') from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 1 and x.hedef = t.n - 1)) else '{}'::jsonb end order by t.n) from jsonb_array_elements(v -> 'sec') with ordinality t(e, n)));
    end if;
  elsif o.oyun = 'kafa' then
    j := j || jsonb_build_object('g', coalesce((select jsonb_agg(z.j order by z.tur) from (select x.tur, jsonb_build_array(max(oyun.yo_m(x)) filter (where x.koltuk = 0), max(oyun.yo_m(x)) filter (where x.koltuk = 1)) j from oyun.po_is x where x.oda_id = o.id and x.adim = 0 and (x.tur < o.tur or o.asama <> 'kelime') group by x.tur) z), '[]'), 'cift', v -> 'cift', 'bul', v ? 'bul', 'benim', (select metin from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 0 and koltuk = k));
  elsif o.oyun = 'kostebek' then
    j := j || jsonb_build_object('kelime', case when k is not null then case when k = (v ->> 'm')::int then v ->> 'kos' else v ->> 'ana' end end, 's', case when o.asama = 'ipucu' then (v -> 'sira' ->> (v ->> 'x')::int)::int end, 'sira', v -> 'sira',
      'ip', coalesce((select jsonb_object_agg(z.koltuk::text, z.l) from (select x.koltuk, jsonb_agg(jsonb_build_object('t', x.tur, 'm', oyun.yo_m(x)) order by x.tur) l from oyun.po_is x where x.oda_id = o.id and x.adim = 0 and x.tur < 2 group by x.koltuk) z), '{}'), 'oyum', (select hedef from oyun.po_is where oda_id = o.id and tur = 9 and adim = 1 and koltuk = k));
    if o.asama in ('oylar','hak','son') then j := j || jsonb_build_object('oy', coalesce((select jsonb_object_agg(hedef::text, c) from (select hedef, count(*) c from oyun.po_is where oda_id = o.id and tur = 9 and adim = 1 and hedef is not null group by hedef) z), '{}'), 'sec', v -> 'sec'); end if;
    if o.asama in ('hak','son') then j := j || jsonb_build_object('m', v -> 'm'); end if;
    if v_son then j := j || jsonb_build_object('ana', v -> 'ana', 'kos', v -> 'kos', 'bildi', v -> 'bildi', 'kz', v -> 'kz', 'tahmin', (select oyun.yo_m(q) from oyun.po_is q where q.oda_id = o.id and q.tur = 9 and q.adim = 2 limit 1)); end if;
  elsif o.oyun = 'isim' then
    if v_son then return j; end if;
    j := j || jsonb_build_object('harf', v -> 'harf' -> o.tur, 'ilk', case when o.asama = 'yaz' then v -> 'ilk' end);
    if o.asama = 'oyla' then j := j || jsonb_build_object('oyl', (select jsonb_agg((e - 'k') || jsonb_build_object('i', n - 1, 'kim', e -> 'k', 'ben', k is not null and e -> 'k' @> to_jsonb(k)) order by n) from jsonb_array_elements(v -> 'oyl') with ordinality t(e, n))); end if;
    if o.asama = 'tablo' then j := j || jsonb_build_object('c', coalesce((select jsonb_object_agg(x.koltuk || '.' || x.adim, jsonb_build_object('m', oyun.yo_m(x), 'd', v -> 'd' ->> (x.koltuk || '.' || x.adim), 'p', v -> 'tb' -> (x.koltuk || '.' || x.adim))) from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim < 6 and x.metin is not null), '{}'), 'tp', v -> 'tp'); end if;
  else
    j := j || jsonb_build_object('s', v -> 's', 'iddia', v -> 'id', 'el', v -> 'el', 'top', (select sum(n::int) from jsonb_each_text(v -> 'n') t(a, n)), 'benim', case when k is not null and not v_son then v -> 'z' -> k::text end);
    if o.asama = 'acik' then j := j || jsonb_build_object('z', v -> 'z', 'say', v -> 'say', 'kay', v -> 'kay', 'yal', v -> 'yal'); end if;
  end if;
  return j;
end $f$;

-- ---------------------------------------------------------------- ORTAK İŞLEVLERİ YENİ OYUNLARA AÇ (yerinde yama; yeniden çalışınca bir şey değişmez)
do $y$
declare r record; d text;
begin
  for r in select * from (values
    ('oyun.po_isi(oyun.po_oda,integer)', E'begin\n  if o.durum <> ''oyunda'' then return null; end if;', E'begin\n  if oyun.yo_mu(o.oyun) then return oyun.yo_isi(o, p_koltuk); end if;\n  if o.durum <> ''oyunda'' then return null; end if;'),
    ('oyun.po_gec(oyun.po_oda)', 'if o.durum <> ''oyunda'' then return o; end if;', 'if o.durum <> ''oyunda'' then return o; end if; if oyun.yo_mu(o.oyun) then return oyun.yo_gec(o); end if;'),
    ('oyun.po_ilerle(oyun.po_oda)', 'for k in 1..6 loop o := oyun.po_gec(o); exit when o.asama not in (''adim'',''lider'',''cevir'',''oyla'')', 'for k in 1..60 loop o := oyun.po_gec(o); exit when o.durum <> ''oyunda'' or not oyun.po_beklenir(o)'),
    ('oyun.po_yokla(oyun.po_oda)', 'if o.asama in (''adim'',''lider'',''cevir'',''oyla'') and', 'if oyun.po_yoklanir(o) and'),
    ('oyun.po_json(oyun.po_oda,uuid)', E'begin\n  select * into s from oyun.po_ayar', E'begin\n  if oyun.yo_mu(o.oyun) then return oyun.yo_json(o, u); end if;\n  select * into s from oyun.po_ayar'),
    ('oyun.po_otur(oyun.po_oda,uuid)', '(select en_cok from oyun.po_ayar where id)', 'oyun.po_cok(o.oyun)'),
    ('oyun.po_acik(text)', 'p_oyun not in (''manset'',''tercuman'')', 'not (p_oyun in (''manset'',''tercuman'') or oyun.yo_mu(p_oyun))'),
    ('public.po_oda_ac(text,boolean,boolean,text)', 'oyun.po_yazi(v, 28, p_oyun = ''manset'')', 'oyun.po_yazi(v, 28, p_oyun <> ''tercuman'')'),
    ('public.po_hemen(text)', '(select en_cok from oyun.po_ayar where id)', 'oyun.po_cok(p_oyun)'),
    ('public.po_bot(bigint,boolean)', 'if o.oyun <> ''tercuman'' then', 'if o.oyun not in (''tercuman'',''ansik'') then'),
    ('public.po_basla(bigint)', 'if n < s.en_az then raise exception ''Başlamak için en az % oyuncu gerekir.'', s.en_az; end if;', 'if n < oyun.po_az(o.oyun) then raise exception ''Başlamak için en az % oyuncu gerekir.'', oyun.po_az(o.oyun); end if;'),
    ('public.po_basla(bigint)', 'if o.oyun = ''manset'' then o.adim_s', 'if oyun.yo_mu(o.oyun) then o := oyun.yo_basla(o, n); elsif o.oyun = ''manset'' then o.adim_s'),
    ('public.po_davet_et(bigint,text)', 'case o.oyun when ''manset'' then ''Kulaktan Kulağa Manşet'' else ''Tercüman'' end', 'oyun.po_ad(o.oyun)'),
    ('oyun.salon_ek_oz(uuid)', '(select en_cok from oyun.po_ayar where id), ''kisiler''', 'oyun.po_cok(o.oyun), ''kisiler'''),
    ('oyun.salon_ek_oz(uuid)', 'from oyun.po_oda o where o.durum in (''bekliyor'',''oyunda'') and not exists', 'from oyun.po_oda o where o.durum in (''bekliyor'',''oyunda'') and o.oyun = any((select oyun.salon_oyunlar(u))::text[]) and not exists'),
    ('oyun.salon_ek_oz(uuid)', 'when not oyun.salon_oyunlar(u) && ''{manset,tercuman}''::text[] then', 'when not oyun.salon_oyunlar(u) && ''{manset,tercuman,ansik,kafa,kostebek,isim,blof}''::text[] then'),
    ('oyun.kht_oyuncu()', 'then raise exception ''Kıraathane henüz açılmadı.''; end if; return p;', 'then raise exception ''Kıraathane henüz açılmadı.''; end if; perform oyun.osk_uzak_mi(p.id); return p;')
  ) t(f, eski, yeni) loop
    d := pg_get_functiondef(r.f::regprocedure); continue when position(r.yeni in d) > 0;
    if position(r.eski in d) = 0 then raise exception 'YAMA TUTMADI: % › %', r.f, left(r.eski, 60); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $y$;
create or replace function oyun.osk_uzak_mi(u uuid) returns void language plpgsql stable set search_path = '' as $f$
declare b timestamptz; begin select bitis into b from oyun.osk_uzak where user_id = u and bitis > clock_timestamp(); if b is not null then raise exception 'Moderatör kararıyla % tarihine kadar Oyun Salonu''na giremezsin.', to_char(b at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if; end $f$;

-- ---------------------------------------------------------------- OYUNCUNUN HAMLESİ
-- Yazı uygun değilse {hata} döner (raise etmez: durdurulan yazının kaydı kalsın)
create or replace function oyun.yo_hata(p oyun.profiller, o oyun.po_oda, m text, p_sinir int, p_isim boolean) returns text language plpgsql volatile set search_path = '' as $f$
declare t text; n int; v_id bigint;
begin
  if m = '' then return 'Önce bir şey yaz.'; end if; if char_length(m) > p_sinir then return format('En fazla %s harf yazabilirsin.', p_sinir); end if;
  t := oyun.yo_suz(m, p_isim); if t is null then return null; end if;
  insert into oyun.yo_suzgec(user_id, oyun, oda_id, yazi, tur, zaman) values (p.id, o.oyun, o.id, m, t, clock_timestamp());
  select count(*) into n from oyun.yo_suzgec where oda_id = o.id and user_id = p.id;
  if n % 3 = 0 then
    insert into oyun.osk(anahtar, kaynak, oda_id, oyun, hedef, yazi, yer, baglam, ilk) values ('sz:' || o.id || ':' || p.id, 'suzgec', o.id, o.oyun, p.id, m, 'Oda ' || o.id || ', süzgeç ' || n || ' kez durdurdu',
      (select jsonb_agg(jsonb_build_object('ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.yazi, 'v', true) order by q.id) from (select * from oyun.yo_suzgec where oda_id = o.id and user_id = p.id order by id desc limit 6) q), clock_timestamp())
    on conflict (anahtar) where durum = 'acik' do update set yazi = excluded.yazi, yer = excluded.yer, baglam = excluded.baglam;
  end if;
  return oyun.yo_suz_mesaj(t);
end $f$;
create or replace function public.yo_gonder(p_oda bigint, p_tur int, p_adim int, p_metin text default null, p_hedef int default null, p_dizi text[] default null, p_oto boolean default false) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; y oyun.po_uye; i int[]; m text := btrim(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g')); h text; a text; c text; e jsonb; g int; w text; v_kat text[] := array['İsim','Şehir','Hayvan','Bitki','Eşya','Meslek']; dl text[] := '{}';
begin
  select * into o from oyun.po_oda where id = p_oda for update; select * into y from oyun.po_uye where oda_id = p_oda and user_id = p.id and acik;
  if o.durum in ('bitti','iptal') and oyun.yo_mu(o.oyun) and exists (select 1 from oyun.po_uye where oda_id = p_oda and user_id = p.id) then return oyun.po_json(o, p.id); end if;   -- tam gönderirken oyun bitmiş
  if y.oda_id is null or o.durum <> 'oyunda' or not oyun.yo_mu(o.oyun) then raise exception 'Bu oyunda koltuğun yok.'; end if;
  i := oyun.yo_isi(o, y.koltuk);
  if i is null or i[1] is distinct from p_tur or i[2] is distinct from p_adim or oyun.po_hazir(o, y.koltuk) then return oyun.po_json(o, p.id); end if;   -- süre dolmuş ya da zaten gönderilmiş
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) then raise exception 'Şu an yazı yazamadığın için hamle yapamazsın.'; end if;
  if i[2] = 7 then perform oyun.yo_isaret(o, y.koltuk, i[1], 7, null, null, false);
  elsif o.asama = 'yaz' and o.oyun = 'ansik' then
    select cevap into c from oyun.yo_madde where id = (o.veri ->> 'm')::int; h := oyun.yo_hata(p, o, m, 40, true); a := oyun.yo_duz(m); c := oyun.yo_duz(c);
    if h is null and a = '' then h := 'Harf ya da sayı içeren bir şey yaz.'; end if;
    if h is null and (a = c or (char_length(a) > 2 and char_length(c) > 2 and (position(a in c) > 0 or position(c in a) > 0))) then h := 'Bu gerçeğe çok yakın! Başka bir yalan uydur.'; end if;
    if h is not null then return case when p_oto then oyun.po_json(o, p.id) else jsonb_build_object('hata', h) end; end if;
    perform oyun.yo_isaret(o, y.koltuk, o.tur, 0, m, null, false);
  elsif o.asama = 'sec' then
    e := o.veri -> 'sec' -> p_hedef; if e is null or p_hedef < 0 then raise exception 'Seçenek bulunamadı.'; end if; if e -> 'k' @> to_jsonb(y.koltuk) then raise exception 'Kendi yalanını seçemezsin.'; end if;
    perform oyun.yo_isaret(o, y.koltuk, o.tur, 1, null, p_hedef, false);
  elsif o.asama = 'kelime' then
    m := oyun.yo_kuc(m); h := oyun.yo_hata(p, o, m, 20, true); if h is null and m !~ '^[a-zçğıöşüâîû]{2,20}$' then h := 'Tek kelime yaz, yalnız harf kullan.'; end if;
    if h is null and exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.adim = 0 and x.tur < o.tur and oyun.yo_kok(x.metin) = oyun.yo_kok(m)) then h := 'Bu kelime kullanıldı. Yenisini bul.'; end if;
    if h is not null then return case when p_oto then oyun.po_json(o, p.id) else jsonb_build_object('hata', h) end; end if;
    perform oyun.yo_isaret(o, y.koltuk, o.tur, 0, m, null, false);
  elsif o.asama = 'ipucu' then
    m := oyun.yo_kuc(m); w := oyun.yo_duz(case when y.koltuk = (o.veri ->> 'm')::int then o.veri ->> 'kos' else o.veri ->> 'ana' end); a := oyun.yo_duz(m); h := oyun.yo_hata(p, o, m, 18, true);
    if h is null and m !~ '^[a-zçğıöşüâîû]{2,18}$' then h := 'Tek kelime yaz, yalnız harf kullan.'; end if;
    if h is null and (position(w in a) > 0 or (char_length(a) > 2 and position(a in w) > 0)) then h := 'Gizli kelimeyi yazamazsın.'; end if;
    if h is null and exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.adim = 0 and x.tur < 2 and oyun.yo_kok(x.metin) = oyun.yo_kok(m)) then h := 'Bu ipucu verildi. Başkasını bul.'; end if;
    if h is not null then return case when p_oto then oyun.po_json(o, p.id) else jsonb_build_object('hata', h) end; end if;
    perform oyun.yo_isaret(o, y.koltuk, o.tur, 0, m, null, false);
  elsif o.asama = 'oy' then
    if p_hedef = y.koltuk then raise exception 'Kendine oy veremezsin.'; end if; if not exists (select 1 from oyun.po_uye where oda_id = o.id and koltuk = p_hedef) then raise exception 'Oyuncu bulunamadı.'; end if;
    perform oyun.yo_isaret(o, y.koltuk, 9, 1, null, p_hedef, false);
  elsif o.asama = 'hak' then
    m := oyun.yo_kuc(m); h := oyun.yo_hata(p, o, m, 24, true); if h is not null then return case when p_oto then oyun.po_json(o, p.id) else jsonb_build_object('hata', h) end; end if;
    perform oyun.yo_isaret(o, y.koltuk, 9, 2, m, null, false);
  elsif o.asama = 'yaz' then
    if p_oto and o.son_at - make_interval(secs => (select pay_sn from oyun.po_ayar where id)) > clock_timestamp() + interval '1500 milliseconds' then return oyun.po_json(o, p.id); end if;
    for g in 1..6 loop
      m := btrim(regexp_replace(coalesce(p_dizi[g], ''), '\s+', ' ', 'g')); h := null;
      if m <> '' then
        if char_length(m) > 24 then h := 'en fazla 24 harf yaz.'; elsif g > 1 and exists (select 1 from oyun.yo_liste l where l.kat = g - 1 and l.duz = oyun.yo_duz(m)) then h := null;   -- listedeki kelime (Yunus gibi) isim süzgecine takılmaz
        else h := case when g = 1 then case when oyun.yo_kuc(m) !~ '^[a-zçğıöşüâîû ]+$' then 'yalnız ön ad yaz.' end else oyun.yo_hata(p, o, m, 24, true) end; end if;
        if h is null and g = 1 and oyun.yo_suz(m, false) is not null then h := oyun.yo_hata(p, o, m, 24, false); end if;
      elsif not p_oto then h := 'boş kaldı. Hepsi dolunca bitirebilirsin.'; end if;
      if h is not null then if not p_oto then return jsonb_build_object('hata', v_kat[g] || ': ' || h, 'q', g - 1); end if; m := ''; end if;
      dl := dl || (upper(replace(left(m, 1), 'i', 'İ')) || substr(m, 2));
    end loop;
    for g in 1..6 loop if dl[g] <> '' then perform oyun.yo_isaret(o, y.koltuk, o.tur, g - 1, dl[g], null, false); end if; end loop;
    perform oyun.yo_isaret(o, y.koltuk, o.tur, 9, null, null, false);
    -- ilk bitiren ötekilere 10 saniye bırakır
    if not p_oto and not o.veri ? 'ilk' then o.veri := o.veri || jsonb_build_object('ilk', y.koltuk); if o.son_at > clock_timestamp() + interval '14 seconds' then o.son_at := clock_timestamp() + interval '14 seconds'; o.sn := 10; end if; o.rev := o.rev + 1; perform oyun.po_kaydet(o); end if;
  elsif o.asama = 'oyla' then
    if p_metin is null or p_metin !~ '^[01-]{1,16}$' then raise exception 'Oy okunamadı.'; end if;
    select string_agg(case when t.e -> 'k' @> to_jsonb(y.koltuk) then '-' else coalesce(nullif(substr(p_metin, t.n::int, 1), ''), '-') end, '' order by t.n) into m from jsonb_array_elements(o.veri -> 'oyl') with ordinality t(e, n);
    insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, ek) values (o.id, o.tur, 8, y.koltuk, p.id, m) on conflict do nothing;
  elsif o.asama = 'sira' then
    if p_metin = 'yalan' then o := oyun.yo_blof_hamle(o, y.koltuk, null, null);
    elsif p_metin ~ '^[0-9]{1,2}:[1-6]$' then o := oyun.yo_blof_hamle(o, y.koltuk, split_part(p_metin, ':', 1)::int, split_part(p_metin, ':', 2)::int); else raise exception 'Hamle okunamadı.'; end if;
    perform oyun.po_kaydet(o);
  end if;
  update oyun.po_uye set ih = 0, uyur = false, son = clock_timestamp() where oda_id = o.id and koltuk = y.koltuk;
  o := oyun.po_yokla(o); return oyun.po_json(o, p.id);
end $f$;
create or replace function public.yo_siralama(p_oyun text, p_tur text default 'hafta') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); d date := case when p_tur = 'hafta' then date_trunc('week', (oyun.simdi() at time zone 'Europe/Istanbul'))::date else date '2000-01-01' end; mn int := case when p_oyun = 'halk' then 1 when p_tur = 'hafta' then 2 else 5 end;
begin
  return jsonb_build_object('en_az', mn, 'liste', coalesce((select jsonb_agg(oyun.kht_kisi(x.user_id) || jsonb_build_object('il', x.il, 'puan', x.puan, 'g', x.g, 'm', x.m, 'ben', x.user_id = p.id) order by x.puan desc, x.m, x.son)
    from (select * from (select q.*, i.ad il, row_number() over (partition by case when p_tur = 'il' then h.il_id::text else q.user_id::text end order by q.puan desc, q.m, q.son) sn from oyun.yo_puan q join oyun.profiller h on h.id = q.user_id and not coalesce(h.yasakli, false) left join oyun.iller i on i.id = h.il_id
        where q.oyun = p_oyun and q.donem = d and q.m >= mn and q.puan > 0 and (p_tur <> 'il' or h.il_id is not null)) z where z.sn = 1 order by z.puan desc, z.m, z.son limit 81) x), '[]'::jsonb));
end $f$;

-- ---------------------------------------------------------------- HALK NE DER?
create or replace function oyun.hlk_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare d oyun.hlk_tur; t timestamptz := clock_timestamp(); s jsonb; n int; v_gun date; v_soru int[]; r record; v_ad text; v_pn int;
begin
  select * into d from oyun.hlk_tur order by gun desc limit 1; if d.id is not null and d.durum = 'acik' and d.bitis > t then return; end if;
  if (select count(*) from oyun.hlk_soru where acik) < 5 then return; end if;
  perform pg_advisory_xact_lock(hashtextextended('hlk', 0)); select * into d from oyun.hlk_tur order by gun desc limit 1;
  if d.durum = 'acik' and d.bitis <= t then
    select count(*) into n from oyun.hlk_cevap c join oyun.profiller p on p.id = c.user_id and not coalesce(p.yasakli, false) where c.tur_id = d.id;
    -- her sorunun oyları ve en çok seçilen şıkları (eşitlikte hepsi doğru sayılır)
    select jsonb_agg(jsonb_build_object('n', to_jsonb(z.a), 'en', (select jsonb_agg(k - 1 order by k) from generate_series(1, 4) k where z.a[k] = (select max(v) from unnest(z.a) v) and z.a[k] > 0)) order by z.g) into s from (
      select g, array(select (select count(*)::int from oyun.hlk_cevap c join oyun.profiller p on p.id = c.user_id and not coalesce(p.yasakli, false) where c.tur_id = d.id and c.kendi[g] = k) from generate_series(0, 3) k order by k) a from generate_series(1, 5) g) z;
    update oyun.hlk_tur set durum = 'bitti', sonuc = s, kisi = n where id = d.id;
    if n > 0 then
      update oyun.hlk_cevap c set dogru = (select count(*) from generate_series(1, 5) g where s -> (g - 1) -> 'en' @> to_jsonb(c.tahmin[g])) where c.tur_id = d.id;
      insert into oyun.yo_puan as q (user_id, oyun, donem, puan, g, m, son) select c.user_id, 'halk', x.dn, c.dogru, (c.dogru = 5)::int, 1, c.zaman from oyun.hlk_cevap c, (values (date '2000-01-01'), (date_trunc('week', d.gun)::date)) x(dn) where c.tur_id = d.id
        on conflict (user_id, oyun, donem) do update set puan = q.puan + excluded.puan, g = q.g + excluded.g, m = q.m + 1, son = excluded.son;
      if extract(isodow from d.gun) = 7 then   -- pazar akşamı haftanın birincisi
        select max(q.puan) into v_pn from oyun.yo_puan q join oyun.profiller p on p.id = q.user_id and not coalesce(p.yasakli, false) where q.oyun = 'halk' and q.donem = date_trunc('week', d.gun)::date;
        select string_agg(coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), ', ') into v_ad from (select q.user_id from oyun.yo_puan q join oyun.profiller p on p.id = q.user_id and not coalesce(p.yasakli, false) where q.oyun = 'halk' and q.donem = date_trunc('week', d.gun)::date and q.puan = v_pn order by q.son limit 3) w join oyun.profiller p on p.id = w.user_id;
        if v_pn > 0 then perform oyun.olay('duyuru', format('Halkın Nabzını Tutan: %s. Halk Ne Der? oyununda bu hafta %s doğru tahminle birinci oldu.', v_ad, v_pn), null, null, t); end if;
      end if;
    end if;
    delete from oyun.hlk_cevap where tur_id < d.id - 60; perform oyun.canli_sinyal('yayin:hlk');
  end if;
  v_gun := (t at time zone 'Europe/Istanbul')::date; if t >= (v_gun + time '20:00') at time zone 'Europe/Istanbul' then v_gun := v_gun + 1; end if;
  if d.id is not null and d.gun >= v_gun then return; end if;
  v_soru := array(select id from oyun.hlk_soru where acik order by son_gun nulls first, random() limit 5); update oyun.hlk_soru set son_gun = v_gun where id = any(v_soru);
  insert into oyun.hlk_tur(gun, sorular, bitis) values (v_gun, v_soru, (v_gun + time '20:00') at time zone 'Europe/Istanbul') on conflict do nothing;
end $f$;
create or replace function oyun.hlk_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('tur', d.id, 'sn', greatest(0, ceil(extract(epoch from d.bitis - clock_timestamp())))::int, 'kisi', (select count(*) from oyun.hlk_cevap where tur_id = d.id),
    'sorular', (select jsonb_agg(jsonb_build_object('s', q.soru, 'c', to_jsonb(q.sik)) order by x.n) from unnest(d.sorular) with ordinality x(id, n) join oyun.hlk_soru q on q.id = x.id),
    'benim', (select jsonb_build_object('kendi', to_jsonb(c.kendi), 'tahmin', to_jsonb(c.tahmin)) from oyun.hlk_cevap c where c.tur_id = d.id and c.user_id = u),
    'son', (select jsonb_build_object('tur', s.id, 'kisi', s.kisi, 'gun', to_char(s.gun, 'DD.MM'), 'sorular', (select jsonb_agg(jsonb_build_object('s', q.soru, 'c', to_jsonb(q.sik), 'n', s.sonuc -> (x.n::int - 1) -> 'n', 'en', s.sonuc -> (x.n::int - 1) -> 'en') order by x.n) from unnest(s.sorular) with ordinality x(id, n) join oyun.hlk_soru q on q.id = x.id),
        'benim', (select jsonb_build_object('kendi', to_jsonb(c.kendi), 'tahmin', to_jsonb(c.tahmin), 'dogru', c.dogru) from oyun.hlk_cevap c where c.tur_id = s.id and c.user_id = u)) from oyun.hlk_tur s where s.durum = 'bitti' and s.kisi > 0 order by s.gun desc limit 1),
    'hafta', (select jsonb_build_object('puan', q.puan, 'm', q.m) from oyun.yo_puan q where q.user_id = u and q.oyun = 'halk' and q.donem = date_trunc('week', (oyun.simdi() at time zone 'Europe/Istanbul'))::date))
  from (select 1) z left join lateral (select * from oyun.hlk_tur where durum = 'acik' order by gun desc limit 1) d on true $f$;
create or replace function oyun.yo_gorur(u uuid, p_oyun text) returns boolean language sql stable set search_path = '' as $f$
  select oyun.istemci_en_az(u, a.min_surum) and (p_oyun = any(s.oyunlar) or exists (select 1 from oyun.kht_deneme where user_id = u)) from oyun.yo_ayar a, oyun.kht_ayar s where a.oyun = p_oyun and s.id $f$;
create or replace function public.hlk_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin if not coalesce(oyun.yo_gorur(p.id, 'halk'), false) then raise exception 'Halk Ne Der? şu an kapalı.'; end if; return oyun.hlk_json(p.id); end $f$;
create or replace function public.hlk_cevapla(p_tur int, p_kendi int[], p_tahmin int[]) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); d oyun.hlk_tur;
begin
  if not coalesce(oyun.yo_gorur(p.id, 'halk'), false) then raise exception 'Halk Ne Der? şu an kapalı.'; end if;
  if cardinality(p_kendi) is distinct from 5 or cardinality(p_tahmin) is distinct from 5 or exists (select 1 from unnest(p_kendi || p_tahmin) v where v is null or v not between 0 and 3) then raise exception 'Beş soruyu da cevapla.'; end if;
  select * into d from oyun.hlk_tur where id = p_tur for share; if d.id is null or d.durum <> 'acik' or d.bitis <= clock_timestamp() then raise exception 'Bu soruların süresi doldu. Yeni sorular açılıyor.'; end if;
  insert into oyun.hlk_cevap(tur_id, user_id, kendi, tahmin, zaman) values (d.id, p.id, p_kendi, p_tahmin, clock_timestamp()) on conflict do nothing; if not found then raise exception 'Bugünün sorularını zaten cevapladın.'; end if;
  return oyun.hlk_json(p.id);
end $f$;

-- ---------------------------------------------------------------- LOBİ (SON hâlleri)
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$
  select array(select x from unnest(oyun.salon_oyunlar_oz(u)) x where x not in ('satranc','dama','amiral','adam','ansik','halk','kafa','kostebek','isim','blof')) || case when oyun.stc_gorur(u) then '{satranc}'::text[] else '{}'::text[] end || array(select q.oyun from oyun.ikm_ayar q where oyun.ikm_gorur(u, q.oyun) order by q.oyun desc) || array(select a.oyun from oyun.yo_ayar a where oyun.yo_gorur(u, a.oyun) order by a.sira) $f$;
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_sayilar_oz() || jsonb_build_object('satranc', (select count(*) + count(q.b) from oyun.stc_masa q where q.durum in ('bekliyor','oyunda')), 'halk', (select count(*) from oyun.hlk_cevap c join oyun.hlk_tur t on t.id = c.tur_id and t.durum = 'acik'))
  || (select jsonb_object_agg(y.oyun, (select count(*) + count(q.b) from oyun.ikm_masa q where q.oyun = y.oyun and q.durum in ('bekliyor','oyunda'))) from oyun.ikm_ayar y) $f$;
create or replace function oyun.salon_ek(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_ek_oz(u) || oyun.stc_salon(u) || oyun.ikm_salon(u)
  || jsonb_build_object('yeni', jsonb_build_object('sinir', (select jsonb_object_agg(oyun, jsonb_build_array(en_az, en_cok)) from oyun.yo_ayar), 'benim', coalesce((select jsonb_object_agg(q.oyun, jsonb_build_object('puan', q.puan, 'g', q.g, 'm', q.m)) from oyun.yo_puan q where q.user_id = u and q.donem = date '2000-01-01'), '{}'::jsonb))) $f$;

-- ---------------------------------------------------------------- ŞİKÂYET
create or replace function public.salon_sikayet_et(p_oda bigint, p_tur int, p_adim int, p_koltuk int, p_neden text, p_aciklama text default null, p_seyirci bigint default null) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; r oyun.po_is; z oyun.po_seyirci; h uuid; a text; v_id bigint; b jsonb; yr text; m text; c text; t timestamptz := clock_timestamp(); k text := nullif(left(btrim(coalesce(p_aciklama, '')), 200), '');
begin
  if p_neden is null or p_neden not in ('kufur','tehdit','isim','nefret','cinsel','bozma') then raise exception 'Şikâyet nedenini seç.'; end if;
  select * into o from oyun.po_oda where id = p_oda; if o.id is null or not oyun.po_bakar(o, p.id) then raise exception 'Oda bulunamadı.'; end if;
  if p_seyirci is not null then
    select * into z from oyun.po_seyirci where id = p_seyirci and oda_id = o.id; if z.id is null then raise exception 'Yazı bulunamadı.'; end if; h := z.user_id; m := z.metin; a := 'sy:' || z.id; yr := 'Oda ' || o.id || ', seyirci sohbeti';
    select jsonb_agg(jsonb_build_object('ad', coalesce(nullif(btrim(q.ad_soyad), ''), q.kad), 'm', s.metin, 'v', s.id = z.id) order by s.id) into b from (select * from oyun.po_seyirci where oda_id = o.id and id <= z.id + 3 order by id desc limit 8) s join oyun.profiller q on q.id = s.user_id;
  else
    select * into r from oyun.po_is where oda_id = o.id and tur = p_tur and adim = p_adim and (p_koltuk is null or koltuk = p_koltuk) and not oto and (metin is not null or coalesce(cizim, '') <> '') limit 1; if r.user_id is null then raise exception 'Yazı bulunamadı.'; end if;
    h := r.user_id; m := r.metin; c := r.cizim; a := 'is:' || o.id || ':' || r.tur || ':' || r.adim || ':' || r.koltuk;
    yr := 'Oda ' || o.id || ', ' || case o.oyun when 'manset' then (r.tur + 1) || '. gazete, ' || (r.adim + 1) || '. sayfa' when 'ansik' then (r.tur + 1) || '. madde' when 'isim' then 'harf ' || coalesce(o.veri -> 'harf' ->> r.tur::int, '?') || ', ' || (array['isim','şehir','hayvan','bitki','eşya','meslek'])[least(r.adim, 5) + 1] when 'kostebek' then case when r.tur = 9 then 'son tahmin' else (r.tur + 1) || '. ipucu turu' end else (r.tur + 1) || '. tur' end;
    select jsonb_agg(jsonb_build_object('ad', s.ad, 'm', coalesce(s.metin, 'çizim'), 'v', s.v) order by s.tur, s.adim, s.koltuk) into b from (select x.*, coalesce(q.bot, nullif(btrim(u.ad_soyad), ''), u.kad) ad, (x.tur = r.tur and x.adim = r.adim and x.koltuk = r.koltuk) v from oyun.po_is x join oyun.po_uye q on q.oda_id = x.oda_id and q.koltuk = x.koltuk left join oyun.profiller u on u.id = q.user_id
      where x.oda_id = o.id and (x.metin is not null or x.cizim is not null) and case o.oyun when 'manset' then x.tur = r.tur when 'tercuman' then x.tur = r.tur and x.adim < 2 when 'kostebek' then x.adim in (0, 2) else x.tur = r.tur and x.adim = r.adim end order by x.tur, x.adim, x.koltuk limit 18) s;
  end if;
  if h = p.id then raise exception 'Kendini şikâyet edemezsin.'; end if;
  if (select count(*) from oyun.osk_kisi where user_id = p.id and zaman > t - interval '24 hours') >= 20 then raise exception 'Bir günde en çok 20 şikâyet gönderebilirsin.'; end if;
  if exists (select 1 from oyun.osk where anahtar = a and durum = 'karar') then raise exception 'Bu yazıyı moderatörler zaten inceledi.'; end if;
  insert into oyun.osk(anahtar, oda_id, tur, adim, koltuk, seyirci_id, oyun, hedef, yazi, cizim, yer, baglam, ilk) values (a, o.id, r.tur, r.adim, r.koltuk, z.id, o.oyun, h, m, c, yr, coalesce(b, '[]'), t) on conflict (anahtar) where durum = 'acik' do update set yer = oyun.osk.yer returning id into v_id;
  insert into oyun.osk_kisi(osk_id, user_id, neden, aciklama, zaman) values (v_id, p.id, p_neden, k, t) on conflict do nothing; if not found then raise exception 'Bunu zaten şikâyet ettin. Moderatörler inceliyor.'; end if;
end $f$;
create or replace function oyun.osk_yetkili(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$
  select coalesce(p.yonetici, false) or oyun.bas_mod(p.id) or exists (select 1 from oyun.moderatorler m where m.user_id = p.id and (m.ana_gorev = 'icerik' or (oyun.mod_yedek_birim(p.id) = 'icerik' and oyun.mod_yedek_acik('icerik')))) $f$;
create or replace function oyun.osk_gorevli() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin if p.id is null or not oyun.osk_yetkili(p) then raise exception 'Bu ekranı yalnız İçerik Masası ve baş moderatörler görür.'; end if; return p; end $f$;
create or replace function oyun.osk_gorunur(p oyun.profiller, h uuid) returns boolean language sql stable set search_path = '' as $f$ select coalesce(p.yonetici, false) or (h <> p.id and not exists (select 1 from oyun.moderatorler where user_id = h)) $f$;
create or replace function public.mod_salon_sayi() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin if p.id is null or not oyun.osk_yetkili(p) then return null; end if; return (select jsonb_build_object('sayi', count(*), 'en_eski', min(ilk)) from oyun.osk q where q.durum = 'acik' and oyun.osk_gorunur(p, q.hedef)); end $f$;
create or replace function public.mod_salon_liste(p_sekme text default 'acik') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); t timestamptz := clock_timestamp();
begin
  if p_sekme = 'suzgec' then return coalesce((select jsonb_agg(jsonb_build_object('kim', oyun.kht_kisi(q.user_id), 'oyun', oyun.po_ad(q.oyun), 'yazi', q.yazi, 'tur', q.tur, 'zaman', q.zaman) order by q.id desc) from (select * from oyun.yo_suzgec s where s.zaman > t - interval '7 days' and oyun.osk_gorunur(p, s.user_id) order by s.id desc limit 80) q), '[]'); end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kaynak', q.kaynak, 'oda', q.oda_id, 'oyun', oyun.po_ad(q.oyun), 'kim', oyun.kht_kisi(q.hedef), 'yazi', q.yazi, 'cizim', q.cizim, 'yer', q.yer, 'baglam', q.baglam, 'ilk', q.ilk, 'say', q.say, 'nedenler', q.nd, 'notlar', q.nt, 'karar', q.karar, 'karar_ad', q.karar_ad, 'karar_at', q.karar_at, 'veren', case when q.veren is not null then oyun.mod_kod(q.veren) end, 'geri', q.durum = 'karar' and (coalesce(p.yonetici, false) or oyun.bas_mod(p.id) or q.veren = p.id),
      'gecmis', jsonb_build_object('sikayet', (select count(*) from oyun.osk g where g.hedef = q.hedef and g.id <> q.id and g.ilk > t - interval '30 days'), 'ceza', (select count(*) from oyun.osk g where g.hedef = q.hedef and g.id <> q.id and g.karar_at > t - interval '30 days' and g.karar <> 'sorunyok')), 'susturma', (select susturma_bitis from oyun.profiller where id = q.hedef and susturma_bitis > oyun.simdi()))
      order by case when p_sekme = 'karar' then -extract(epoch from q.karar_at) else case when 'tehdit' = any(q.nd) then 0 else 1 end end, q.say desc, q.ilk)
    from (select s.*, k.say, k.nd, k.nt from oyun.osk s left join lateral (select count(*) say, coalesce(array_agg(distinct x.neden), '{}') nd, coalesce(jsonb_agg(x.aciklama order by x.zaman) filter (where x.aciklama is not null), '[]') nt from oyun.osk_kisi x where x.osk_id = s.id) k on true
           where s.durum = case when p_sekme = 'karar' then 'karar' else 'acik' end and oyun.osk_gorunur(p, s.hedef) order by case when p_sekme = 'karar' then s.karar_at end desc, s.ilk limit 60) q), '[]');
end $f$;
create or replace function oyun.osk_gizle(q oyun.osk, p_gizli boolean) returns void language plpgsql volatile set search_path = '' as $f$
begin
  if q.seyirci_id is not null then update oyun.po_seyirci set gizli = p_gizli where id = q.seyirci_id;
  elsif q.koltuk is not null then update oyun.po_is set gizli = p_gizli, cizim = case when cizim is null then null when p_gizli then '' else coalesce(q.cizim, cizim) end where oda_id = q.oda_id and tur = q.tur and adim = q.adim and koltuk = q.koltuk; end if;
  if q.oda_id is not null and exists (select 1 from oyun.po_oda where id = q.oda_id) then update oyun.po_oda set rev = rev + 1 where id = q.oda_id; perform oyun.po_sinyal(q.oda_id, false); end if;
end $f$;
-- p_karar: sorunyok | gizle | uyar | sustur (saat) | uzaklastir (saat) | talep (yaptırım talebi ayrı ekranda açılır, yazı gizlenir)
create or replace function public.mod_salon_karar(p_id bigint, p_karar text, p_saat numeric default null) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); q oyun.osk; h oyun.profiller; t timestamptz := clock_timestamp(); v_ad text; v_sure text := case when p_saat < 1 then round(p_saat * 60) || ' dakika' when p_saat < 24 then round(p_saat) || ' saat' else round(p_saat / 24) || ' gün' end; v_kod text := oyun.mod_kod(p.id); v_yazi text; r record;
begin
  if p_karar is null or p_karar not in ('sorunyok','gizle','uyar','sustur','uzaklastir','talep') then raise exception 'Karar bulunamadı.'; end if;
  select * into q from oyun.osk where id = p_id for update; if q.id is null then raise exception 'Şikâyet bulunamadı.'; end if; if q.durum <> 'acik' then raise exception 'Bu şikâyete başka bir moderatör karar verdi.'; end if;
  if not oyun.osk_gorunur(p, q.hedef) then raise exception 'Bu kararı kurucu verir.'; end if;
  select * into h from oyun.profiller where id = q.hedef; v_yazi := coalesce('“' || left(q.yazi, 80) || '”', 'çizimin');
  if p_karar <> 'sorunyok' then perform oyun.korunan_hedef_ceza(p, h.id); perform oyun.osk_gizle(q, true); end if;
  if p_karar = 'sustur' then
    if p_saat is null or p_saat < .25 or p_saat > 720 then raise exception 'Süreyi seç.'; end if;
    perform public.yk_sustur(h.kad, p_saat, 'Oyun Salonu, ' || oyun.po_ad(q.oyun) || ': kurallara aykırı yazı');
  elsif p_karar = 'uzaklastir' then
    if p_saat is null or p_saat < 1 or p_saat > 720 then raise exception 'Süreyi seç.'; end if;
    insert into oyun.osk_uzak(user_id, bitis, osk_id) values (h.id, t + make_interval(secs => (p_saat * 3600)::double precision), q.id) on conflict (user_id) do update set bitis = greatest(oyun.osk_uzak.bitis, excluded.bitis), osk_id = excluded.osk_id;
    perform oyun.bildir(h.id, format('Oyun Yöneticisi %s: Oyun Salonu''nda (%s) yazdığın %s kurallara aykırı bulundu. %s boyunca Oyun Salonu''na giremezsin; oyunun geri kalanını oynayabilirsin.', v_kod, oyun.po_ad(q.oyun), v_yazi, v_sure));
  elsif p_karar = 'uyar' then
    perform oyun.bildir(h.id, format('Oyun Yöneticisi %s: Oyun Salonu''nda (%s) yazdığın %s kurallara aykırı bulundu ve gizlendi. Tekrarında susturulabilir ya da salondan uzaklaştırılabilirsin.', v_kod, oyun.po_ad(q.oyun), v_yazi));
  end if;
  v_ad := case p_karar when 'sorunyok' then 'Sorun yok' when 'gizle' then 'Yazı gizlendi' when 'uyar' then 'Gizlendi, uyarı gönderildi' when 'sustur' then v_sure || ' susturuldu, yazı gizlendi' when 'uzaklastir' then 'Salondan ' || v_sure || ' uzaklaştırıldı, yazı gizlendi' else 'Yaptırım talebi açıldı, yazı gizlendi' end;
  update oyun.osk set durum = 'karar', karar = p_karar, karar_ad = v_ad, saat = p_saat, veren = p.id, karar_at = t where id = q.id;
  for r in update oyun.osk_kisi set haber = true where osk_id = q.id and not haber returning user_id loop perform oyun.bildir(r.user_id, format('Oyun Salonu''ndaki (%s) şikâyetin incelendi. Bildirdiğin için teşekkürler.', oyun.po_ad(q.oyun))); end loop;
  perform oyun.mod_log(p, 'salon_' || p_karar, h.kad, oyun.po_ad(q.oyun) || ', ' || q.yer || ': ' || coalesce(q.yazi, 'çizim') || case when p_saat is not null then ' · ' || v_sure else '' end);
end $f$;
create or replace function public.mod_salon_geri(p_id bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); q oyun.osk; v_kad text;
begin
  select * into q from oyun.osk where id = p_id for update; if q.id is null or q.durum <> 'karar' then raise exception 'Karar bulunamadı.'; end if;
  if not (coalesce(p.yonetici, false) or oyun.bas_mod(p.id) or q.veren = p.id) then raise exception 'Kararı veren moderatör ya da baş moderatör geri alabilir.'; end if; if not oyun.osk_gorunur(p, q.hedef) then raise exception 'Bu kararı kurucu verir.'; end if;
  if exists (select 1 from oyun.osk where anahtar = q.anahtar and durum = 'acik') then raise exception 'Aynı yazı için yeni bir şikâyet bekliyor.'; end if; select kad into v_kad from oyun.profiller where id = q.hedef;
  if q.karar <> 'sorunyok' then perform oyun.osk_gizle(q, false); end if;
  if q.karar = 'sustur' then perform public.yk_sustur(v_kad, 0, 'Oyun Salonu kararı geri alındı'); end if;
  if q.karar = 'uzaklastir' then delete from oyun.osk_uzak where user_id = q.hedef and osk_id = q.id; end if;
  if q.karar in ('uyar','uzaklastir') then perform oyun.bildir(q.hedef, 'Oyun Salonu''yla ilgili hakkındaki karar geri alındı.'); end if;
  update oyun.osk set durum = 'acik', karar = null, karar_ad = null, saat = null, veren = null, karar_at = null where id = q.id; perform oyun.mod_log(p, 'salon_geri', v_kad, q.yer || ': ' || coalesce(q.karar_ad, ''));
end $f$;
create or replace function public.mod_salon_dene(p_metin text) returns text language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); begin return oyun.yo_suz(left(coalesce(p_metin, ''), 200), true); end $f$;

-- ---------------------------------------------------------------- DÜZENLİ İŞ, YETKİ
create or replace function oyun.yo_tick() returns void language plpgsql volatile set search_path = '' as $f$
begin
  perform oyun.hlk_tick();
  if extract(minute from clock_timestamp())::int = 17 then
    delete from oyun.yo_suzgec where zaman < clock_timestamp() - interval '30 days'; delete from oyun.yo_gun where gun < current_date - 7; delete from oyun.osk_uzak where bitis < clock_timestamp() - interval '1 day';
    delete from oyun.osk where durum = 'karar' and karar_at < clock_timestamp() - interval '120 days';
  end if;
end $f$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('alti_oyun', 'select oyun.yo_tick()', 1, 0, 151, true) on conflict (adim) do nothing; end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname in ('yo_gonder','yo_siralama','salon_sikayet_et') or p.proname like 'hlk\_%' or p.proname like 'mod\_salon\_%') loop   -- yo_ öneki Yayın Onayı'nda da var (yo_push, yo_bildir, yo_soru_*): onlara dokunma
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'yo\_%' and p.proname not in ('yo_bildir','yo_onay_push_tg','yo_push','yo_secim_ad','yo_soru_cevap','yo_soru_konu','yo_soru_tg') or p.proname like 'hlk\_%' or p.proname like 'osk\_%' or p.proname like 'po\_%' or p.proname like 'salon\_%') loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
