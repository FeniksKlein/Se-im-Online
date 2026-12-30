-- 30.12.2026 · ÇİÇEKÇİ: çiçek ve çelenk gönderme, makam kapısı, oyuncu çiçekçileri (Ercan: "birine gönderdiğinde gönderdiğinin ve diğer oyuncuların görebileceği bir dinamik" · "Yayına al")
-- Ekran: www/cicekci.js (window.CCK). Görseller docs/cicek/ (Pages'ten; çizim kaynağı gelistirici/cicek/). Var olan hiçbir işlevi değiştirmez; hayir_katki ve hazine_kaydet'i yalnız çağırır.
-- alti_oyun (yo_suz, osk_*), devir_teslim (dt_gorev) ve hayir_eserleri'nden SONRA çalışır.
-- KALICI KURALLAR
--  1) Çiçek oy, kıdem, puan, makam ya da başka bir güç KAZANDIRMAZ; yalnız görünür.
--  2) Çelenk makam kapısında, küçük çiçek makam odasındaki masada durur; süresi dolunca kendiliğinden kalkar. Kapıyı bütün oyuncular görür.
--  3) Siyah çelenk yalnız görevdeki bir makam sahibine, kişi başı 24 saatte 1. Alıcı istemediği çiçeği geri çevirebilir ya da çiçek almayı kapatabilir.
--  4) Dükkân hemen kâra geçemesin (Ercan): kuruluş bedeli geri gelmez, ilk ck_ayar.cek_gun gün kasadan para çekilemez, dükkân devredilemez, kişi başı tek dükkân, sayısı oyuncu sayısına bağlı.
--  5) Kendi dükkânından ve sahibiyle aynı cihazdan sipariş verilemez.
--  6) Oyuncu dükkânında ürün yoksa Belediye Çiçekliği (%10 pahalı) her zaman satar: özellik dükkân olmadan da çalışır, oyuncu fiyatına tavan olur.
--  7) Halkın (NPC) alımı günde bir kezdir ve yalnız dükkânın giderini karşılayacak kadardır; asıl gelir oyunculardandır.
-- Açma/kapama: Canlı Oyun Yönetimi › "Çiçekçi" ya da update oyun.uzaktan_modul_ayar set acik = true|false where kod = 'cicekci';   (kapalıyken yalnız yöneticiler görür; zamanlayıcı çalışır, veri silinmez)
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('cicekci', 'Çiçekçi', false, 'Çiçek ve çelenk gönderme, makam kapısı ve oyuncu çiçekçileri. Kapatılınca düğmeler görünmez; dükkânlar, kasalar ve çiçekler silinmez.') on conflict (kod) do nothing;
insert into oyun.tarife(kod, deger, birim, kategori, ad, aciklama, sira) values ('cicekci_statu', 2, 'statu', 'kilit', 'Çiçekçi açmak', null, 12) on conflict (kod) do nothing;
create table if not exists oyun.ck_ayar (id boolean primary key default true check (id), kurulus numeric not null default 600000 check (kurulus >= 0), sermaye numeric not null default 150000 check (sermaye >= 0), en_az_dukkan int not null default 15, kisi_basi int not null default 65 check (kisi_basi > 0),
  il_en_cok int not null default 3, cek_gun int not null default 14, gider numeric not null default 2500, belediye int not null default 110, alis numeric not null default .65 check (alis between .3 and .95), ekle_ucret numeric not null default 1000, ekle_pay numeric not null default 350, hazine_gun date not null default '2026-12-30');
insert into oyun.ck_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.ck_urun (kod text primary key, ad text not null, fiyat numeric not null check (fiyat > 0), yer text not null check (yer in ('masa','kapi')), gun int not null default 3 check (gun > 0), stok_en_cok int not null default 100, sira int not null, aktif boolean not null default true);
insert into oyun.ck_urun(kod, ad, fiyat, yer, gun, stok_en_cok, sira) values ('gul','Tek gül',500,'masa',3,300,1), ('buket','Buket',2500,'masa',3,100,2), ('orkide','Orkide',4000,'masa',7,60,3), ('celenk','Çelenk',7500,'kapi',3,60,4), ('dev','Dev çelenk',20000,'kapi',3,20,5), ('siyah','Siyah çelenk',7500,'kapi',3,20,6) on conflict (kod) do nothing;
create table if not exists oyun.ck_dukkan (id bigint generated always as identity primary key, sahip uuid not null references oyun.profiller(id) on delete cascade, ad text not null, il_id smallint not null, kasa numeric not null default 0 check (kasa >= 0), carpan int not null default 100 check (carpan between 90 and 110),
  kurulus timestamptz not null, aktif boolean not null default true, kapanis timestamptz, gun date not null, ciro numeric not null default 0, satis int not null default 0);
create unique index if not exists ck_dukkan_sahip on oyun.ck_dukkan(sahip) where aktif;
create index if not exists ck_dukkan_sahip_hepsi on oyun.ck_dukkan(sahip);
create table if not exists oyun.ck_stok (id bigint generated always as identity primary key, dukkan_id bigint not null references oyun.ck_dukkan(id) on delete cascade, tur text not null references oyun.ck_urun(kod), adet int not null check (adet > 0), bitis timestamptz not null);
create index if not exists ck_stok_dukkan on oyun.ck_stok(dukkan_id, tur, bitis);
create index if not exists ck_stok_bitis on oyun.ck_stok(bitis);
create table if not exists oyun.ck_hareket (id bigint generated always as identity primary key, dukkan_id bigint not null references oyun.ck_dukkan(id) on delete cascade, zaman timestamptz not null, tutar numeric not null, tur text not null check (tur in ('kurulus','satis','ekle','halk','stok','gider','koy','cek','soldu','kapanis')), aciklama text not null);
create index if not exists ck_hareket_dukkan on oyun.ck_hareket(dukkan_id, id desc);
create table if not exists oyun.ck_cicek (id bigint generated always as identity primary key, gonderen uuid not null references oyun.profiller(id) on delete cascade, alici uuid not null references oyun.profiller(id) on delete cascade, tur text not null references oyun.ck_urun(kod), renk smallint not null default 0 check (renk between 0 and 2),
  kusak text, notu text, dukkan_id bigint references oyun.ck_dukkan(id) on delete set null, tutar numeric not null, zaman timestamptz not null, bitis timestamptz not null, durum text not null default 'duruyor' check (durum in ('duruyor','geri','kaldirildi')),
  tesekkur text, tesekkur_at timestamptz, kisi int not null default 1, alkis int not null default 0, buyudu boolean not null default false);
create index if not exists ck_cicek_alici on oyun.ck_cicek(alici, bitis desc) where durum = 'duruyor';
create index if not exists ck_cicek_alici_hepsi on oyun.ck_cicek(alici, id desc);
create index if not exists ck_cicek_gonderen on oyun.ck_cicek(gonderen, id desc);
create index if not exists ck_cicek_dukkan on oyun.ck_cicek(dukkan_id) where dukkan_id is not null;
create index if not exists ck_cicek_zaman on oyun.ck_cicek(zaman desc);
create table if not exists oyun.ck_kat (cicek_id bigint not null references oyun.ck_cicek(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (cicek_id, user_id));
create index if not exists ck_kat_kisi on oyun.ck_kat(user_id);
create table if not exists oyun.ck_alkis (cicek_id bigint not null references oyun.ck_cicek(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, primary key (cicek_id, user_id));
create index if not exists ck_alkis_kisi on oyun.ck_alkis(user_id);
create table if not exists oyun.ck_kisi (user_id uuid primary key references oyun.profiller(id) on delete cascade, kapali boolean not null default false, goruldu timestamptz not null default 'epoch');

-- ------------------------------------------------------------------ yardımcılar
create or replace function oyun.ck_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin if not coalesce(p.yonetici, false) and not oyun.uzaktan_modul_acik('cicekci') then raise exception 'Çiçekçi şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.ck_kisi_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce((select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)) from oyun.profiller p where p.id = u), '{"kad":null,"ad":"Ayrılan oyuncu"}') $f$;
create or replace function oyun.ck_ad(u uuid) returns text language sql stable set search_path = '' as $f$ select oyun.ck_kisi_json(u) ->> 'ad' $f$;
create or replace function oyun.ck_makamli(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null) or exists (select 1 from oyun.dt_gorev g where g.user_id = u and g.bit is null) $f$;
create or replace function oyun.ck_ayni_cihaz(a uuid, b uuid) returns boolean language sql stable set search_path = '' as $f$ select coalesce(oyun.son_cihaz(a) = oyun.son_cihaz(b), false) $f$;
create or replace function oyun.ck_fiyat(p_tur text, p_carpan int) returns numeric language sql stable set search_path = '' as $f$ select round(fiyat * p_carpan / 100) from oyun.ck_urun where kod = p_tur $f$;
create or replace function oyun.ck_yazi(p text, p_en int, p_ad text) returns text language plpgsql stable set search_path = '' as $f$
declare m text := btrim(regexp_replace(coalesce(p, ''), '\s+', ' ', 'g')); s text;
begin
  if m = '' then return null; end if; if char_length(m) > p_en then raise exception '% en çok % karakter olabilir.', p_ad, p_en; end if; s := oyun.yo_suz(m, false);
  if s = 'baglanti' then raise exception 'Bağlantı ya da telefon numarası yazılamaz.'; elsif s is not null then raise exception 'Yazıda küfür, hakaret, tehdit ya da nefret içeren bir ifade var.'; end if; return m;
end $f$;
create or replace function oyun.ck_json(c oyun.ck_cicek, u uuid, m boolean, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', c.id, 'tur', c.tur, 'renk', c.renk, 'kim', oyun.ck_kisi_json(c.gonderen), 'kisi', c.kisi, 'kusak', c.kusak, 'not', c.notu, 'zaman', c.zaman, 'soluk', c.bitis < t + interval '24 hours' and c.zaman < t - interval '24 hours', 'bitti', c.bitis <= t, 'durum', c.durum,
    'alkis', c.alkis, 'alkisladim', exists (select 1 from oyun.ck_alkis a where a.cicek_id = c.id and a.user_id = u), 'ekli', c.gonderen = u or exists (select 1 from oyun.ck_kat k where k.cicek_id = c.id and k.user_id = u), 'benim', c.gonderen = u, 'tesekkur', c.tesekkur,
    'kat', case when c.kisi > 1 then coalesce((select jsonb_agg(oyun.ck_kisi_json(q.user_id) order by q.zaman) from (select k.user_id, k.zaman from oyun.ck_kat k where k.cicek_id = c.id order by k.zaman limit 9) q), '[]') end) $f$;
-- Dükkân sayısı oyuncu sayısıyla büyür
create or replace function oyun.ck_kontenjan(a oyun.ck_ayar) returns int language sql stable set search_path = '' as $f$
  select greatest(a.en_az_dukkan, (select count(*) / a.kisi_basi from oyun.oyuncu_aktif_gun g where g.gun = (oyun.simdi() at time zone 'Europe/Istanbul')::date - 1))::int $f$;
create or replace function oyun.ck_stok_json(d bigint, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_object_agg(q.tur, q.n), '{}') from (select s.tur, sum(s.adet) n from oyun.ck_stok s where s.dukkan_id = d and s.bitis > t group by s.tur) q $f$;
-- Stoktan ilk solacak olandan başlayarak düşer; yetmezse false
create or replace function oyun.ck_dus(d bigint, p_tur text, p_adet int, t timestamptz) returns boolean language plpgsql volatile set search_path = '' as $f$
declare s oyun.ck_stok; k int := p_adet;
begin
  if p_adet <= 0 then return true; end if; if coalesce((select sum(adet) from oyun.ck_stok where dukkan_id = d and tur = p_tur and bitis > t), 0) < p_adet then return false; end if;
  for s in select * from oyun.ck_stok where dukkan_id = d and tur = p_tur and bitis > t order by bitis, id for update loop
    exit when k = 0; if s.adet <= k then delete from oyun.ck_stok where id = s.id; k := k - s.adet; else update oyun.ck_stok set adet = adet - k where id = s.id; k := 0; end if; end loop; return k = 0;
end $f$;

-- ------------------------------------------------------------------ çiçekçi vitrini ve sipariş
create or replace function public.cicek_vitrin(p_kad text default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); a oyun.ck_ayar; h oyun.profiller;
begin
  select * into a from oyun.ck_ayar where id; if p_kad is not null then h := oyun.profil_bul(p_kad); end if;
  return jsonb_build_object('para', coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0), 'belediye', a.belediye,
    'urun', (select jsonb_agg(jsonb_build_object('kod', u.kod, 'ad', u.ad, 'fiyat', u.fiyat, 'yer', u.yer, 'gun', u.gun) order by u.sira) from oyun.ck_urun u where u.aktif),
    'dukkan', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad, 'il', i.ad, 'sahip', oyun.ck_ad(d.sahip), 'carpan', d.carpan, 'stok', oyun.ck_stok_json(d.id, t), 'olmaz', d.sahip = p.id or oyun.ck_ayni_cihaz(d.sahip, p.id)) order by d.carpan, (d.il_id = p.il_id) desc, d.satis, d.id) from oyun.ck_dukkan d join oyun.iller i on i.id = d.il_id where d.aktif), '[]'),
    'kisi', case when h.id is not null then oyun.gr_kisi(h.id) || jsonb_build_object('makamli', oyun.ck_makamli(h.id)) end, 'siyah_hak', not exists (select 1 from oyun.ck_cicek c where c.gonderen = p.id and c.tur = 'siyah' and c.zaman > t - interval '24 hours'),
    'dukkanim', exists (select 1 from oyun.ck_dukkan d where d.sahip = p.id and d.aktif));
end $f$;
create or replace function public.cicek_gonder(p_kad text, p_tur text, p_renk int, p_kusak text, p_not text, p_dukkan bigint, p_fiyat numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi(); a oyun.ck_ayar; r oyun.ck_urun; d oyun.ck_dukkan; f numeric; k text; n text; v_id bigint; nr int;
begin
  perform oyun.yazabilir_mi(p, t); if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken çiçek gönderemezsin.'; end if;
  if h.id = p.id then raise exception 'Kendine çiçek gönderemezsin.'; end if; if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.ck_kisi where user_id = h.id and kapali) then raise exception 'Bu oyuncu şu an çiçek almıyor.'; end if;
  select * into a from oyun.ck_ayar where id; select * into r from oyun.ck_urun where kod = p_tur and aktif; if r.kod is null then raise exception 'Bu çiçek şu an satılmıyor.'; end if;
  n := oyun.ck_yazi(p_not, 140, 'Kart notu'); if r.yer = 'kapi' then k := oyun.ck_yazi(p_kusak, 28, 'Kuşak yazısı'); if k is null then raise exception 'Kuşağa bir yazı yaz.'; end if; end if;
  perform pg_advisory_xact_lock(hashtext('ck_gonder'), hashtext(p.id::text));
  if r.kod = 'siyah' then
    if not oyun.ck_makamli(h.id) then raise exception 'Siyah çelenk yalnız görevdeki bir makam sahibine bırakılır.'; end if;
    if exists (select 1 from oyun.ck_cicek c where c.gonderen = p.id and c.tur = 'siyah' and c.zaman > t - interval '24 hours') then raise exception 'Günde bir siyah çelenk bırakabilirsin.'; end if;
  end if;
  select count(*) into nr from oyun.ck_cicek c where c.gonderen = p.id and c.zaman > t - interval '24 hours'; if nr >= 40 then raise exception 'Bir günde en çok 40 çiçek gönderebilirsin.'; end if;
  if (select count(*) from oyun.ck_cicek c where c.gonderen = p.id and c.alici = h.id and c.zaman > t - interval '24 hours') >= 5 then raise exception 'Aynı kişiye bir günde en çok 5 çiçek gönderebilirsin.'; end if;
  if p_dukkan is not null then
    select * into d from oyun.ck_dukkan where id = p_dukkan and aktif for update; if d.id is null then raise exception 'Bu çiçekçi kapanmış. Başka bir çiçekçi seç.'; end if;
    if d.sahip = p.id then raise exception 'Kendi dükkânından sipariş veremezsin. Başka bir çiçekçi seç.'; end if; if oyun.ck_ayni_cihaz(d.sahip, p.id) then raise exception 'Bu çiçekçiden sipariş veremezsin. Başka bir çiçekçi seç.'; end if;
    f := oyun.ck_fiyat(r.kod, d.carpan);
  else f := oyun.ck_fiyat(r.kod, a.belediye); end if;
  if p_fiyat is distinct from f then raise exception 'Fiyat değişti: % ₺. Yeniden dene.', oyun.tl(f); end if;
  if d.id is not null and not oyun.ck_dus(d.id, r.kod, 1, t) then raise exception 'Bu çiçekçide % kalmadı. Başka bir çiçekçi seç.', lower(r.ad); end if;
  perform oyun.para_islem(p.id, -f, 'cicek', format('%s: %s adlı oyuncuya, %s', r.ad, oyun.ck_ad(h.id), coalesce(d.ad, 'Belediye Çiçekliği')), t);
  if d.id is not null then update oyun.ck_dukkan set kasa = kasa + f, ciro = ciro + f, satis = satis + 1 where id = d.id; insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, f, 'satis', format('%s, alan: %s', r.ad, oyun.ck_ad(p.id))); end if;
  insert into oyun.ck_cicek(gonderen, alici, tur, renk, kusak, notu, dukkan_id, tutar, zaman, bitis) values (p.id, h.id, r.kod, case when r.kod = 'celenk' then greatest(0, least(2, coalesce(p_renk, 0))) else 0 end, k, n, d.id, f, t, t + make_interval(days => r.gun)) returning id into v_id;
  perform oyun.bildir(h.id, case when r.kod = 'siyah' then format('%s makamının kapısına siyah çelenk bıraktı: "%s". Toplum › Çiçekçi bölümünden cevap verebilirsin.', oyun.ck_ad(p.id), k)
    else format('%s sana %s gönderdi%s. Toplum › Çiçekçi bölümünden gör ve teşekkür et.', oyun.ck_ad(p.id), lower(r.ad), coalesce(': "' || coalesce(k, left(n, 60)) || '"', '')) end, t);
  if r.kod = 'siyah' then perform oyun.olay('makam', format('%s, %s makamının kapısına siyah çelenk bıraktı: "%s".', oyun.ck_ad(p.id), oyun.ck_ad(h.id), k), null, null, t); end if;
  return jsonb_build_object('id', v_id, 'para', (select c.para from oyun.cuzdan c where c.user_id = p.id), 'yer', r.yer);
end $f$;

-- ------------------------------------------------------------------ makam kapısı
create or replace function public.cicek_kapi(p_kad text) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi(); m boolean := coalesce(oyun.osk_yetkili(p), false);
begin
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  return jsonb_build_object('kisi', oyun.gr_kisi(h.id), 'ben', h.id = p.id, 'mod', m, 'ekle', (select ekle_ucret from oyun.ck_ayar where id), 'kapali', exists (select 1 from oyun.ck_kisi where user_id = h.id and kapali), 'engel', oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id),
    'toplam', (select count(*) from oyun.ck_cicek c join oyun.ck_urun u on u.kod = c.tur where c.alici = h.id and c.durum = 'duruyor' and c.bitis > t and u.yer = 'kapi'),
    'kapi', coalesce((select jsonb_agg(oyun.ck_json(q, p.id, m, t) order by q.id desc) from (select c.* from oyun.ck_cicek c join oyun.ck_urun u on u.kod = c.tur where c.alici = h.id and c.durum = 'duruyor' and c.bitis > t and u.yer = 'kapi' order by c.id desc limit 30) q), '[]'),
    'masa', coalesce((select jsonb_agg(oyun.ck_json(q, p.id, m, t) order by q.id desc) from (select c.* from oyun.ck_cicek c join oyun.ck_urun u on u.kod = c.tur where c.alici = h.id and c.durum = 'duruyor' and c.bitis > t and u.yer = 'masa' order by c.id desc limit 30) q), '[]'),
    'kod', (select g.kod from oyun.krk_giyim g where g.user_id = h.id and g.kod like 'K1~%'), 'oda', (select o.yerlesim from oyun.krk_oda o where o.user_id = h.id));
end $f$;
create or replace function public.cicek_ekle(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); a oyun.ck_ayar; c oyun.ck_cicek; yeni boolean;
begin
  select * into a from oyun.ck_ayar where id; select * into c from oyun.ck_cicek where id = p_id for update;
  if c.id is null or c.durum <> 'duruyor' or c.bitis <= t then raise exception 'Bu çelenk artık kapıda değil.'; end if; if c.tur <> 'celenk' then raise exception 'Bu çiçeğe ad eklenemez.'; end if;
  if c.gonderen = p.id then raise exception 'Bu çelengi sen gönderdin, adın zaten üstünde.'; end if; if c.alici = p.id then raise exception 'Sana gelen çelenge adını ekleyemezsin.'; end if;
  if oyun.engelli(c.alici, p.id) or oyun.engelli(p.id, c.alici) or oyun.engelli(c.gonderen, p.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  insert into oyun.ck_kat(cicek_id, user_id, zaman) values (c.id, p.id, t) on conflict do nothing; if not found then raise exception 'Adın bu çelenkte zaten yazılı.'; end if;
  if c.dukkan_id is not null then perform 1 from oyun.ck_dukkan where id = c.dukkan_id for update; end if;
  perform oyun.para_islem(p.id, -a.ekle_ucret, 'cicek', format('Çelenge ad ekleme: %s adlı oyuncunun kapısı', oyun.ck_ad(c.alici)), t);
  if c.dukkan_id is not null then update oyun.ck_dukkan set kasa = kasa + a.ekle_pay, ciro = ciro + a.ekle_pay where id = c.dukkan_id and aktif and sahip <> p.id and not oyun.ck_ayni_cihaz(sahip, p.id); if found then insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (c.dukkan_id, t, a.ekle_pay, 'ekle', 'Çelenge ad ekleme payı'); end if; end if;
  yeni := c.kisi + 1 >= 10;
  update oyun.ck_cicek set kisi = kisi + 1, tur = case when yeni then 'dev' else tur end, buyudu = yeni, bitis = case when yeni then greatest(bitis, t + interval '2 days') else bitis end where id = c.id returning * into c;
  if yeni then perform oyun.bildir(c.gonderen, format('Gönderdiğin çelenge 9 kişi adını ekledi, çelenk dev çelenge dönüştü. Toplum › Çiçekçi bölümünden gör.'), t); perform oyun.bildir(c.alici, format('Kapındaki çelenk 10 kişi oldu ve dev çelenge dönüştü: %s ve 9 kişi. Toplum › Çiçekçi bölümünden gör.', oyun.ck_ad(c.gonderen)), t); end if;
  return oyun.ck_json(c, p.id, coalesce(oyun.osk_yetkili(p), false), t) || jsonb_build_object('buyudu', yeni);
end $f$;
create or replace function public.cicek_alkisla(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); n int;
begin
  if not exists (select 1 from oyun.ck_cicek where id = p_id and durum = 'duruyor') then raise exception 'Bu çiçek artık yerinde değil.'; end if;
  insert into oyun.ck_alkis(cicek_id, user_id) values (p_id, p.id) on conflict do nothing; if found then update oyun.ck_cicek set alkis = alkis + 1 where id = p_id returning alkis into n; else select alkis into n from oyun.ck_cicek where id = p_id; end if;
  return jsonb_build_object('alkis', n, 'alkisladim', true);
end $f$;

-- ------------------------------------------------------------------ alıcı
create or replace function oyun.ck_benim(p_id bigint, u uuid) returns oyun.ck_cicek language plpgsql volatile set search_path = '' as $f$
declare c oyun.ck_cicek; begin select * into c from oyun.ck_cicek where id = p_id and alici = u for update; if c.id is null or c.durum <> 'duruyor' then raise exception 'Bu çiçek artık yerinde değil.'; end if; return c; end $f$;
create or replace function public.cicek_gelen(p_once bigint default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi();
begin
  if p_once is null then insert into oyun.ck_kisi(user_id, goruldu) values (p.id, t) on conflict (user_id) do update set goruldu = excluded.goruldu; end if;
  return jsonb_build_object('kapali', coalesce((select kapali from oyun.ck_kisi where user_id = p.id), false), 'liste', coalesce((select jsonb_agg(oyun.ck_json(q, p.id, false, t) || jsonb_build_object('tutar', q.tutar) order by q.id desc) from (select * from oyun.ck_cicek where alici = p.id and durum = 'duruyor' and (p_once is null or id < p_once) order by id desc limit 20) q), '[]'));
end $f$;
create or replace function public.cicek_giden(p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi();
begin return coalesce((select jsonb_agg(oyun.ck_json(q, p.id, false, t) || jsonb_build_object('kime', oyun.ck_kisi_json(q.alici)) order by q.id desc) from (select * from oyun.ck_cicek where gonderen = p.id and (p_once is null or id < p_once) order by id desc limit 20) q), '[]'); end $f$;
create or replace function public.cicek_tesekkur(p_id bigint, p_metin text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); c oyun.ck_cicek := oyun.ck_benim(p_id, p.id); m text;
begin
  perform oyun.yazabilir_mi(p, t); if c.tesekkur is not null then raise exception 'Bu çiçeğe zaten cevap verdin.'; end if; m := oyun.ck_yazi(p_metin, 140, 'Cevap'); if m is null then raise exception 'Bir cümle yaz.'; end if;
  update oyun.ck_cicek set tesekkur = m, tesekkur_at = t where id = c.id returning * into c;
  perform oyun.bildir(c.gonderen, format('%s %s: "%s". Toplum › Çiçekçi bölümünden gör.', oyun.ck_ad(p.id), case when c.tur = 'siyah' then 'siyah çelengine cevap verdi' else 'çiçeğin için teşekkür etti' end, m), t); return oyun.ck_json(c, p.id, false, t);
end $f$;
create or replace function public.cicek_geri(p_id bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); c oyun.ck_cicek := oyun.ck_benim(p_id, p.id); g boolean := c.tur in ('celenk','dev','siyah') and c.bitis > t;
begin
  update oyun.ck_cicek set durum = 'geri' where id = c.id; perform oyun.bildir(c.gonderen, format('%s gönderdiğin %s geri çevirdi. Toplum › Çiçekçi', oyun.ck_ad(p.id), case c.tur when 'gul' then 'gülü' when 'buket' then 'buketi' when 'orkide' then 'orkideyi' when 'siyah' then 'siyah çelengi' else 'çelengi' end), t);
  if g then perform oyun.olay('makam', format('%s, %s adlı oyuncunun %s geri çevirdi.', oyun.ck_ad(p.id), oyun.ck_ad(c.gonderen), case when c.tur = 'siyah' then 'siyah çelengini' else 'çelengini' end), null, null, t); end if;
end $f$;
create or replace function public.cicek_ayar(p_kapali boolean) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); begin insert into oyun.ck_kisi(user_id, kapali) values (p.id, coalesce(p_kapali, false)) on conflict (user_id) do update set kapali = excluded.kapali; return jsonb_build_object('kapali', coalesce(p_kapali, false)); end $f$;
-- Çiçeğe karşılık hayır eserine bağış: parayı alıcı kendi cüzdanından verir (hayir_katki kuralları aynen geçerli)
create or replace function public.cicek_kampanyalar() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi();
begin return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'ad', q.tad, 'il', q.iad, 'hedef', q.hedef, 'toplanan', q.toplanan) order by q.y, q.bitis) from (select k.id, k.hedef, k.toplanan, k.bitis, r.ad tad, i.ad iad, (k.il_id <> p.il_id)::int y from oyun.hayir_kampanya k join oyun.hayir_tur r on r.kod = k.tur join oyun.iller i on i.id = k.il_id where k.durum = 'acik' and k.bitis > t order by (k.il_id <> p.il_id), k.bitis limit 12) q), '[]'); end $f$;
create or replace function public.cicek_bagis(p_id bigint, p_kampanya bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); c oyun.ck_cicek := oyun.ck_benim(p_id, p.id); ad text;
begin
  if c.tesekkur is not null then raise exception 'Bu çiçeğe zaten cevap verdin.'; end if; if c.tur = 'siyah' then raise exception 'Siyah çelenge bağışla cevap verilmez.'; end if;
  select i.ad || ' ' || lower(r.ad) into ad from oyun.hayir_kampanya k join oyun.hayir_tur r on r.kod = k.tur join oyun.iller i on i.id = k.il_id where k.id = p_kampanya; perform public.hayir_katki(p_kampanya, greatest(10000, c.tutar));
  update oyun.ck_cicek set tesekkur = format('Çiçeğin karşılığında %s kampanyasına bağış yaptım. Teşekkür ederim.', ad), tesekkur_at = t where id = c.id returning * into c;
  perform oyun.bildir(c.gonderen, format('%s, çiçeğinin karşılığında %s kampanyasına bağış yaptı. Toplum › Çiçekçi bölümünden gör.', oyun.ck_ad(p.id), ad), t); return oyun.ck_json(c, p.id, false, t);
end $f$;

-- ------------------------------------------------------------------ dükkân sahibi
create or replace function public.cicek_dukkanim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); a oyun.ck_ayar; d oyun.ck_dukkan; g timestamptz := date_trunc('day', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  select * into a from oyun.ck_ayar where id; select * into d from oyun.ck_dukkan where sahip = p.id and aktif;
  return jsonb_build_object('kurulus', a.kurulus, 'sermaye', a.sermaye, 'cek_gun', a.cek_gun, 'gider', a.gider, 'para', coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0), 'il', (select i.ad from oyun.iller i where i.id = p.il_id),
    'acik', (select count(*) from oyun.ck_dukkan where aktif), 'kontenjan', oyun.ck_kontenjan(a), 'il_dolu', (select count(*) >= a.il_en_cok from oyun.ck_dukkan where aktif and il_id = p.il_id), 'statu', jsonb_build_object('tamam', oyun.statum(p.id) >= oyun.tf('cicekci_statu'), 'ad', oyun.statu_ad(oyun.tf('cicekci_statu')::int), 'esik', oyun.statu_esik(oyun.tf('cicekci_statu')::int)),
    'urun', (select jsonb_agg(jsonb_build_object('kod', u.kod, 'ad', u.ad, 'fiyat', u.fiyat, 'alis', round(u.fiyat * a.alis), 'gun', u.gun, 'en_cok', u.stok_en_cok) order by u.sira) from oyun.ck_urun u where u.aktif),
    'dukkan', case when d.id is not null then jsonb_build_object('id', d.id, 'ad', d.ad, 'il', (select i.ad from oyun.iller i where i.id = d.il_id), 'kasa', d.kasa, 'carpan', d.carpan, 'kurulus', d.kurulus, 'cek_at', d.kurulus + make_interval(days => a.cek_gun), 'cekilir', t >= d.kurulus + make_interval(days => a.cek_gun), 'ciro', d.ciro, 'satis', d.satis,
      'stok', oyun.ck_stok_json(d.id, t), 'solacak', coalesce((select jsonb_object_agg(q.tur, q.n) from (select s.tur, sum(s.adet) n from oyun.ck_stok s where s.dukkan_id = d.id and s.bitis > t and s.bitis <= t + interval '24 hours' group by s.tur) q), '{}'),
      'bugun', (select jsonb_build_object('satis', count(*) filter (where h.tur = 'satis'), 'gelir', coalesce(sum(h.tutar) filter (where h.tur in ('satis','ekle','halk')), 0), 'gider', coalesce(-sum(h.tutar) filter (where h.tur in ('stok','gider')), 0)) from oyun.ck_hareket h where h.dukkan_id = d.id and h.zaman >= g),
      'hareket', coalesce((select jsonb_agg(jsonb_build_object('t', q.tutar, 'tur', q.tur, 'a', q.aciklama, 'z', q.zaman) order by q.id desc) from (select * from oyun.ck_hareket h where h.dukkan_id = d.id order by h.id desc limit 25) q), '[]')) end);
end $f$;
create or replace function public.cicek_dukkan_ac(p_ad text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); a oyun.ck_ayar; v_id bigint; m text;
begin
  perform oyun.statu_kontrol(p.id, 'cicekci_statu', 'Çiçekçi açmak'); m := oyun.ck_yazi(p_ad, 24, 'Dükkân adı'); if m is null or char_length(m) < 3 then raise exception 'Dükkân adı en az 3 karakter olmalı.'; end if;
  perform pg_advisory_xact_lock(hashtext('ck_dukkan_ac')); select * into a from oyun.ck_ayar where id;
  if exists (select 1 from oyun.ck_dukkan where sahip = p.id and aktif) then raise exception 'Zaten bir çiçekçin var.'; end if;
  if (select count(*) from oyun.ck_dukkan where aktif) >= oyun.ck_kontenjan(a) then raise exception 'Şu an bütün çiçekçi yerleri dolu. Bir dükkân kapanınca ya da oyuncu sayısı artınca yer açılır.'; end if;
  if (select count(*) from oyun.ck_dukkan where aktif and il_id = p.il_id) >= a.il_en_cok then raise exception 'İlinde en çok % çiçekçi olabilir, yerler dolu.', a.il_en_cok; end if;
  if exists (select 1 from oyun.ck_dukkan where aktif and lower(ad) = lower(m)) then raise exception 'Bu adda bir çiçekçi var. Başka bir ad seç.'; end if;
  if exists (select 1 from oyun.ck_dukkan where aktif and oyun.ck_ayni_cihaz(sahip, p.id)) then raise exception 'Bu cihazdan açılmış bir çiçekçi zaten var.'; end if;
  perform oyun.para_islem(p.id, -(a.kurulus + a.sermaye), 'cicek', 'Çiçekçi açılışı: ' || m, t);
  insert into oyun.ck_dukkan(sahip, ad, il_id, kasa, kurulus, gun) values (p.id, m, p.il_id, a.sermaye, t, (t at time zone 'Europe/Istanbul')::date) returning id into v_id;
  insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (v_id, t, a.sermaye, 'kurulus', 'Açılış sermayesi'); perform oyun.hazine_kaydet('harc_ucret', a.kurulus / oyun.pazar_tl_milyar(), 'Çiçekçi kuruluş bedeli');
  perform oyun.olay('ekonomi', format('%s, %s ilinde "%s" adlı çiçekçiyi açtı.', oyun.ck_ad(p.id), (select ad from oyun.iller where id = p.il_id), m), p.il_id, null, t); return public.cicek_dukkanim();
end $f$;
create or replace function oyun.ck_dukkani(u uuid) returns oyun.ck_dukkan language plpgsql volatile set search_path = '' as $f$ declare d oyun.ck_dukkan; begin select * into d from oyun.ck_dukkan where sahip = u and aktif for update; if d.id is null then raise exception 'Açık bir çiçekçin yok.'; end if; return d; end $f$;
create or replace function public.cicek_stok_al(p_stok jsonb) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); d oyun.ck_dukkan := oyun.ck_dukkani(p.id); a oyun.ck_ayar; r record; top numeric := 0; ne text := '';
begin
  select * into a from oyun.ck_ayar where id; if p_stok is null or jsonb_typeof(p_stok) <> 'object' then raise exception 'Alacağın çiçekleri seç.'; end if;
  for r in select u.*, x.value v from jsonb_each_text(p_stok) x left join oyun.ck_urun u on u.kod = x.key and u.aktif loop
    if r.kod is null or r.v !~ '^[0-9]{1,4}$' then raise exception 'Alacağın çiçekleri yeniden seç.'; end if; continue when r.v::int = 0;
    if coalesce((select sum(adet) from oyun.ck_stok where dukkan_id = d.id and tur = r.kod and bitis > t), 0) + r.v::int > r.stok_en_cok then raise exception 'Dükkânında en çok % % durabilir.', r.stok_en_cok, lower(r.ad); end if;
    insert into oyun.ck_stok(dukkan_id, tur, adet, bitis) values (d.id, r.kod, r.v::int, t + make_interval(days => r.gun)); top := top + round(r.fiyat * a.alis) * r.v::int; ne := ne || case when ne = '' then '' else ', ' end || r.v || ' ' || lower(r.ad);
  end loop;
  if top = 0 then raise exception 'Alacağın çiçekleri seç.'; end if; if d.kasa < top then raise exception 'Dükkân kasasında yeterli para yok (% ₺ gerekli, kasada % ₺ var).', oyun.tl(top), oyun.tl(d.kasa); end if;
  update oyun.ck_dukkan set kasa = kasa - top where id = d.id; insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, -top, 'stok', 'Çiçek alımı: ' || ne); return public.cicek_dukkanim();
end $f$;
create or replace function public.cicek_fiyat(p_carpan int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); d oyun.ck_dukkan := oyun.ck_dukkani(p.id); begin if p_carpan is null or p_carpan not between 90 and 110 then raise exception 'Fiyat önerilenin en çok %%10 altında ya da üstünde olabilir.'; end if; update oyun.ck_dukkan set carpan = p_carpan where id = d.id; return public.cicek_dukkanim(); end $f$;
create or replace function public.cicek_kasa(p_tutar numeric) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); d oyun.ck_dukkan := oyun.ck_dukkani(p.id); a oyun.ck_ayar; m numeric := round(p_tutar);
begin
  select * into a from oyun.ck_ayar where id; if m is null or m = 'NaN'::numeric or abs(m) < 1 or abs(m) > 1000000000 then raise exception 'Geçerli bir tutar yaz.'; end if;
  if m < 0 then if t < d.kurulus + make_interval(days => a.cek_gun) then raise exception 'İlk % gün dükkân kasasından para çekilemez.', a.cek_gun; end if; if d.kasa < -m then raise exception 'Kasada % ₺ var.', oyun.tl(d.kasa); end if; end if;
  perform oyun.para_islem(p.id, -m, 'cicek', (case when m > 0 then 'Çiçekçi kasasına para koyma: ' else 'Çiçekçi kasasından çekilen: ' end) || d.ad, t);
  update oyun.ck_dukkan set kasa = kasa + m where id = d.id; insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, m, case when m > 0 then 'koy' else 'cek' end, case when m > 0 then 'Sahibi para koydu' else 'Sahibi para çekti' end); return public.cicek_dukkanim();
end $f$;
create or replace function oyun.ck_kapat(d oyun.ck_dukkan, t timestamptz) returns void language plpgsql volatile set search_path = '' as $f$
begin
  update oyun.ck_dukkan set aktif = false, kapanis = t, kasa = 0 where id = d.id; delete from oyun.ck_stok where dukkan_id = d.id;
  if d.kasa >= 1 then insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, -d.kasa, 'kapanis', 'Kasa sahibine ödendi'); perform oyun.para_islem(d.sahip, floor(d.kasa), 'iade', 'Kapanan çiçekçinin kasası: ' || d.ad, t); end if;
end $f$;
create or replace function public.cicek_dukkan_kapat() returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); d oyun.ck_dukkan := oyun.ck_dukkani(p.id); begin perform oyun.ck_kapat(d, oyun.simdi()); return public.cicek_dukkanim(); end $f$;

-- ------------------------------------------------------------------ Gündem özeti, moderasyon, zamanlayıcı
create or replace function public.cicek_ozet() returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ck_oyuncu(); t timestamptz := oyun.simdi(); v jsonb;
begin
  select veri into v from oyun.genel_onbellek where anahtar = 'ck_vitrin' and bitis > clock_timestamp();
  if v is null then
    with s as (select c.alici, count(*) n, max(c.id) son from oyun.ck_cicek c join oyun.profiller a on a.id = c.alici and not coalesce(a.yasakli, false) where c.durum = 'duruyor' and c.zaman > t - interval '24 hours' and c.tur <> 'siyah' group by c.alici),
      k as (select c.alici, count(*) n, max(c.id) son from oyun.ck_cicek c join oyun.profiller a on a.id = c.alici and not coalesce(a.yasakli, false) where c.durum = 'duruyor' and c.zaman > t - interval '24 hours' and c.tur in ('celenk','dev','siyah') group by c.alici order by 2 desc, 3 desc limit 1)
    select jsonb_build_object('kapi', (select jsonb_build_object('kisi', oyun.ck_kisi_json(k.alici), 'n', k.n, 'son', (select jsonb_agg(oyun.ck_json(q, null, false, t) order by q.id desc) from (select * from oyun.ck_cicek c where c.alici = k.alici and c.durum = 'duruyor' and c.bitis > t and c.tur in ('celenk','dev','siyah') order by c.id desc limit 3) q)) from k where k.n >= 2),
      'cok', coalesce((select jsonb_agg(jsonb_build_object('kisi', oyun.ck_kisi_json(q.alici), 'n', q.n) order by q.n desc, q.son desc) from (select * from s order by n desc, son desc limit 5) q), '[]'),
      'son', coalesce((select jsonb_agg(jsonb_build_object('kim', oyun.ck_kisi_json(q.gonderen), 'kime', oyun.ck_kisi_json(q.alici), 'tur', q.tur, 'zaman', q.zaman) order by q.id desc) from (select * from oyun.ck_cicek c where c.durum = 'duruyor' order by c.id desc limit 6) q), '[]')) into v;
    perform oyun.onbellek_yaz('ck_vitrin', v, interval '60 seconds');
  end if;
  return v || jsonb_build_object('bana', (select count(*) from oyun.ck_cicek c where c.alici = p.id and c.durum = 'duruyor' and c.zaman > greatest(t - interval '7 days', coalesce((select goruldu from oyun.ck_kisi where user_id = p.id), 'epoch'))), 'simdi', t);
end $f$;
create or replace function public.cicek_kaldir(p_id bigint, p_gerekce text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); c oyun.ck_cicek; g text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(g) not between 5 and 200 then raise exception 'Gerekçe 5-200 karakter olmalı.'; end if; select * into c from oyun.ck_cicek where id = p_id and durum = 'duruyor' for update; if c.id is null then raise exception 'Çiçek bulunamadı.'; end if;
  if not oyun.osk_gorunur(p, c.gonderen) then raise exception 'Bu kararı kurucu verir.'; end if; update oyun.ck_cicek set durum = 'kaldirildi' where id = c.id;
  perform oyun.bildir(c.gonderen, format('Oyun Yöneticisi %s: gönderdiğin çiçekteki yazı kurallara aykırı bulundu ve kaldırıldı. Sebep: %s', oyun.mod_kod(p.id), g), oyun.simdi());
  perform oyun.mod_log(p, 'cicek_kaldir', (select kad from oyun.profiller where id = c.gonderen), concat_ws(' · ', '#' || c.id, c.kusak, c.notu, g));
end $f$;
-- 5 dakikada bir: solan stok, 19.00'da halkın alışverişi ve günlük gider, sahibi 14 gündür girmeyen dükkânın kapanışı, belediye satışının Hazine payı
create or replace function oyun.ck_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); y timestamp := t at time zone 'Europe/Istanbul'; a oyun.ck_ayar; r record; d oyun.ck_dukkan; k numeric; g numeric; n int; u record; ne text; hz numeric;
begin
  if not pg_try_advisory_xact_lock(hashtext('ck_tick')) then return; end if; select * into a from oyun.ck_ayar where id;
  for r in with s as (delete from oyun.ck_stok where bitis <= t returning dukkan_id, tur, adet) select s.dukkan_id, string_agg(s.n || ' ' || lower(q.ad), ', ' order by q.sira) ne from (select dukkan_id, tur, sum(adet) n from s group by 1, 2) s join oyun.ck_urun q on q.kod = s.tur group by 1 loop
    insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (r.dukkan_id, t, 0, 'soldu', 'Solan çiçekler: ' || r.ne); end loop;
  if y::time < '19:00' then return; end if;
  for r in select id from oyun.ck_dukkan where aktif and gun < y::date order by id limit 100 loop
    begin
      select * into d from oyun.ck_dukkan where id = r.id and aktif and gun < y::date for update skip locked; continue when d.id is null;
      if not exists (select 1 from oyun.profiller q where q.id = d.sahip and not (coalesce(q.yasakli, false) and q.engel_bitis is null) and q.son_gorulme > t - interval '14 days') then perform oyun.ck_kapat(d, t); perform oyun.bildir(d.sahip, format('14 gündür uğramadığın için "%s" adlı çiçekçin kapandı, kasasındaki para cüzdanına yattı.', d.ad), t); continue; end if;
      k := 1 + (100 - d.carpan) / 25.0; g := 0; ne := '';
      for u in select q.kod, q.ad, w.b from (values ('gul', 6), ('buket', 2), ('orkide', 1)) w(kod, b) join oyun.ck_urun q on q.kod = w.kod and q.aktif order by q.sira loop
        n := least(floor(u.b * k)::int, coalesce((select sum(adet) from oyun.ck_stok where dukkan_id = d.id and tur = u.kod and bitis > t), 0)::int); if n > 0 and oyun.ck_dus(d.id, u.kod, n, t) then g := g + n * oyun.ck_fiyat(u.kod, d.carpan); ne := ne || case when ne = '' then '' else ', ' end || n || ' ' || lower(u.ad); end if; end loop;
      if g > 0 then insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, g, 'halk', 'Mahalleli aldı: ' || ne); end if;
      k := least(d.kasa + g, a.gider); if k > 0 then insert into oyun.ck_hareket(dukkan_id, zaman, tutar, tur, aciklama) values (d.id, t, -k, 'gider', 'Kira, elektrik ve vergi'); end if;
      update oyun.ck_dukkan set kasa = kasa + g - k, ciro = ciro + g, gun = y::date where id = d.id;
    exception when others then raise warning 'ck_tick dükkân %: %', r.id, sqlerrm; update oyun.ck_dukkan set gun = y::date where id = r.id; end;
  end loop;
  if a.hazine_gun < y::date then
    select coalesce(sum(c.tutar), 0) * (1 - a.alis) into hz from oyun.ck_cicek c where c.dukkan_id is null and c.zaman > t - interval '24 hours'; update oyun.ck_ayar set hazine_gun = y::date where id;
    if hz > 0 then perform oyun.hazine_kaydet('dolayli_vergi', hz / oyun.pazar_tl_milyar(), 'Belediye Çiçekliği satışları'); end if;
  end if;
end $f$;

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['ck_ayar','ck_urun','ck_dukkan','ck_stok','ck_hareket','ck_cicek','ck_kat','ck_alkis','ck_kisi'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'cicek\_%' loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'ck\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('cicekci', 'select oyun.ck_tick()', 5, 2, 156, true) on conflict (adim) do nothing; end if;
end $g$;
