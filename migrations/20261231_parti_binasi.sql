-- 31.12.2026 · PARTİ BİNASI (Ercan ön izlemeyi görüp "Yayına al" dedi) — Genel Merkez'in odaları, ek kat, inşaat, partili buluşmaları.
-- 1. adım: bina + 10 çalışan oda. Öteki 8 oda katalogda acik=false ("yakında"): yapılamaz, para alınmaz, yalnız önerilir.
-- Kurallar: gm_kademe ve inşaat fonu (genel_merkez) aynen sürer; para oy, delege, makam ya da aday sırası vermez; yalnız gerçek parayla açılan oda yoktur.
-- Bağımlı: genel_merkez, sohbet (kanal_coz), pano, miting otobüsü, oneri_paketi_1 (oyun_yonetim.yama). oyuncu_onerileri_2'den SONRA, listenin sonunda.
set local lock_timeout = '4s';

create table if not exists oyun.gmo_katalog(kod text primary key, ad text not null, grup text not null check (grup in ('Makam', 'Ortak alan', 'Çalışma')), hak smallint not null default 1, bedel numeric not null default 0,
  sira smallint not null, azami smallint not null default 3, acik boolean not null default false, seviyeler jsonb not null default '[]');
create table if not exists oyun.gmo_oda(parti_id bigint not null references oyun.partiler(id), oda text not null references oyun.gmo_katalog(kod), seviye smallint not null default 0 check (seviye between 0 and 3), hedef smallint check (hedef between 1 and 3),
  bas timestamptz, bit timestamptz, el integer not null default 0, acilis timestamptz, kapali boolean not null default false, harcama numeric not null default 0, primary key (parti_id, oda));
create index if not exists gmo_oda_bit on oyun.gmo_oda(bit) where hedef is not null;
create table if not exists oyun.gmo_ek(parti_id bigint primary key references oyun.partiler(id), kat smallint not null default 0 check (kat between 0 and 2));
create table if not exists oyun.gmo_el(user_id uuid not null references oyun.profiller(id) on delete cascade, gun date not null, parti_id bigint not null, oda text not null, zaman timestamptz not null, primary key (user_id, gun));
create table if not exists oyun.gmo_oneri(user_id uuid primary key references oyun.profiller(id) on delete cascade, parti_id bigint not null, oda text not null references oyun.gmo_katalog(kod), zaman timestamptz not null);
create index if not exists gmo_oneri_parti on oyun.gmo_oneri(parti_id);
create table if not exists oyun.gmo_ziyaret(user_id uuid primary key references oyun.profiller(id) on delete cascade, parti_id bigint not null, oda text not null, zaman timestamptz not null);
create index if not exists gmo_ziyaret_parti on oyun.gmo_ziyaret(parti_id, zaman desc);
create table if not exists oyun.gmo_defter(parti_id bigint not null references oyun.partiler(id), user_id uuid not null references oyun.profiller(id) on delete cascade, gun date not null, zaman timestamptz not null, primary key (user_id, gun));
create index if not exists gmo_defter_parti on oyun.gmo_defter(parti_id, gun);
create table if not exists oyun.gmo_hedef(id bigint generated always as identity primary key, parti_id bigint not null references oyun.partiler(id), ad text not null, tutar numeric not null, toplanan numeric not null default 0, acan uuid references oyun.profiller(id) on delete set null,
  zaman timestamptz not null, durum text not null default 'acik' check (durum in ('acik', 'tamam', 'kapali')), bitis timestamptz);
create index if not exists gmo_hedef_parti on oyun.gmo_hedef(parti_id, id desc);
create table if not exists oyun.gmo_cagri(id bigint generated always as identity primary key, parti_id bigint not null, hedef uuid not null references oyun.profiller(id) on delete cascade, arayan uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null);
create index if not exists gmo_cagri_parti on oyun.gmo_cagri(parti_id, zaman desc);
create index if not exists gmo_cagri_hedef on oyun.gmo_cagri(hedef, zaman desc);
create table if not exists oyun.gmo_hatirlat(id bigint generated always as identity primary key, parti_id bigint not null, gun date not null, yapan uuid references oyun.profiller(id) on delete set null, kisi integer not null, zaman timestamptz not null);
create index if not exists gmo_hatirlat_parti on oyun.gmo_hatirlat(parti_id, gun);
create table if not exists oyun.gmo_bulusma(id bigint generated always as identity primary key, parti_id bigint not null references oyun.partiler(id), oda text not null check (oda in ('konferans', 'teras')), konu text not null, duzenleyen uuid references oyun.profiller(id) on delete set null,
  bas timestamptz not null, bit timestamptz not null, kapasite integer not null, iptal boolean not null default false, hatirlatildi boolean not null default false, zaman timestamptz not null);
create index if not exists gmo_bulusma_parti on oyun.gmo_bulusma(parti_id, oda, bas desc);
create index if not exists gmo_bulusma_yakin on oyun.gmo_bulusma(bas) where not iptal and not hatirlatildi;
create table if not exists oyun.gmo_yer(bulusma_id bigint not null references oyun.gmo_bulusma(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, ister boolean not null default false, soz boolean not null default false, primary key (bulusma_id, user_id));
create table if not exists oyun.gmo_gider(parti_id bigint not null references oyun.partiler(id), hafta date not null, tutar numeric not null, kapanan text[] not null default '{}', zaman timestamptz not null, primary key (parti_id, hafta));

insert into oyun.gmo_katalog(kod, ad, grup, hak, bedel, sira, azami, acik, seviyeler) values
  ('teras', 'Teras', 'Ortak alan', 2, 1200000, 99, 3, true, '["Haftada 2 kutlama, 100 kişilik","Haftada 4 kutlama, 250 kişilik","Haftada 7 kutlama, 500 kişilik"]'),
  ('gb', 'Genel Başkan Makamı', 'Makam', 0, 0, 90, 1, true, '["Her partide hazır gelir"]'),
  ('myk', 'Yönetim Kurulu Salonu', 'Makam', 1, 400000, 88, 3, false, '["Haftada 3 toplantı","Haftada 7 toplantı","Sınırsız toplantı, il başkanları da katılabilir"]'),
  ('gby', 'Yardımcılar Katı', 'Makam', 1, 400000, 86, 3, false, '["5 açık görev","12 açık görev","25 açık görev ve haftalık rapor"]'),
  ('secim', 'Seçim Koordinasyon Merkezi', 'Çalışma', 1, 750000, 80, 3, true, '["Eksik iller ve oy günü 1 çağrı","Oy günü 2 çağrı, il il katılım yüzdesi","Oy günü 3 çağrı, geçen seçimle karşılaştırma"]'),
  ('basin', 'Basın Toplantısı Salonu', 'Çalışma', 1, 450000, 78, 3, false, '["Günde 1 toplantı","Günde 2 toplantı, 10 soru","Günde 3 toplantı, 20 soru"]'),
  ('medya', 'Dijital Medya Stüdyosu', 'Çalışma', 1, 600000, 74, 3, true, '["Parti afişlerinin pano kirasında %3 indirim","%5 indirim","%8 indirim"]'),
  ('hukuk', 'Hukuk Bürosu', 'Çalışma', 1, 450000, 72, 3, false, '["1 parti avukatı","2 parti avukatı","4 parti avukatı"]'),
  ('mali', 'Mali İşler', 'Çalışma', 1, 350000, 70, 3, true, '["1 bağış hedefi, 30 günlük rapor","2 bağış hedefi, 3 aylık karşılaştırma","4 bağış hedefi, ayın bağışçıları"]'),
  ('arge', 'Politika Atölyesi', 'Çalışma', 1, 450000, 66, 3, false, '["Haftada 2 anket, 1 taslak","3 anket, 3 taslak","5 anket, 6 taslak"]'),
  ('cagri', 'Çağrı Merkezi', 'Çalışma', 1, 500000, 64, 3, true, '["Günde 30 çağrı","Günde 75 çağrı","Günde 150 çağrı"]'),
  ('akademi', 'Siyaset Akademisi', 'Ortak alan', 1, 500000, 50, 3, false, '["Haftada 2 ders","Haftada 4 ders","Haftada 7 ders"]'),
  ('genclik', 'Gençlik ve Kadın Merkezi', 'Ortak alan', 1, 350000, 48, 3, false, '["Haftada 1 proje","Haftada 2 proje","Haftada 3 proje"]'),
  ('konferans', 'Konferans Salonu', 'Ortak alan', 2, 900000, 40, 3, true, '["Haftada 3 buluşma, 150 kişilik","Haftada 5 buluşma, 400 kişilik","Haftada 7 buluşma, 1.000 kişilik"]'),
  ('lokal', 'Partili Lokali', 'Ortak alan', 1, 250000, 30, 3, true, '["6 sohbet masası","12 sohbet masası","24 masa; 7''si bölge masası"]'),
  ('muze', 'Parti Müzesi', 'Ortak alan', 1, 300000, 28, 3, false, '["6 eser","15 eser","40 eser, ziyaretçi defteri"]'),
  ('karsilama', 'Karşılama Salonu', 'Ortak alan', 0, 0, 10, 1, true, '["Her partide hazır gelir"]'),
  ('garaj', 'Miting Garajı', 'Çalışma', 1, 250000, 5, 3, true, '["Parti kasasından kalkan otobüste %20 indirim","%35 indirim","%50 indirim"]')
on conflict (kod) do nothing;
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('parti_binasi', 'Parti Binası (Genel Merkez odaları)', false, 'Genel Merkez''in yeni binası, odalar, inşaat ve partili buluşmaları. Kapatılınca eski Genel Merkez ekranı açılır; odalar, fon ve kayıtlar silinmez.') on conflict (kod) do nothing;

/* ================= yardımcılar ================= */
create or replace function oyun.gmo_gun(t timestamptz) returns date language sql immutable set search_path = '' as $f$ select (t at time zone 'Europe/Istanbul')::date $f$;
create or replace function oyun.gmo_bedel(p_oda text, p_sev int) returns numeric language sql stable set search_path = '' as $f$ select round(k.bedel * (array[1, 1.6, 3])[p_sev] / 10000) * 10000 from oyun.gmo_katalog k where k.kod = p_oda and p_sev between 1 and 3 $f$;
create or replace function oyun.gmo_hak(p_parti bigint) returns int language sql stable set search_path = '' as $f$ select (array[4, 8, 12, 16])[least(4, greatest(1, oyun.gm_kademe_no(p_parti)))] + 2 * coalesce((select e.kat from oyun.gmo_ek e where e.parti_id = p_parti), 0) $f$;
create or replace function oyun.gmo_dolu(p_parti bigint) returns int language sql stable set search_path = '' as $f$ select coalesce(sum(k.hak), 0)::int from oyun.gmo_oda o join oyun.gmo_katalog k on k.kod = o.oda where o.parti_id = p_parti and (o.seviye > 0 or o.hedef is not null) $f$;
/* odanın çalışan seviyesi: modül kapalıysa, gider ödenmediyse ya da oda yoksa 0 */
create or replace function oyun.gmo_sev(p_parti bigint, p_oda text) returns int language sql stable set search_path = '' as $f$
  select case when p_parti is null or not oyun.uzaktan_modul_acik('parti_binasi') then 0 when p_oda in ('karsilama', 'gb') then 1
    else coalesce((select o.seviye from oyun.gmo_oda o join oyun.gmo_katalog k on k.kod = o.oda and k.acik where o.parti_id = p_parti and o.oda = p_oda and not o.kapali), 0) end $f$;
create or replace function oyun.gmo_yetkili(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.partiler pa where pa.id = p_parti and pa.gb = u and not pa.kapali) or oyun.gby_yetkili(u, p_parti, 'mali') $f$;
create or replace function oyun.gmo_yonetim(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.partiler pa where pa.id = p_parti and pa.gb = u and not pa.kapali) or exists (select 1 from oyun.parti_gby g join oyun.profiller p on p.id = g.user_id and p.parti_id = g.parti_id where g.parti_id = p_parti and g.user_id = u) $f$;
create or replace function oyun.gmo_uye() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.uzaktan_modul_acik('parti_binasi') then raise exception 'Parti binası şu an kapalı.'; end if;
  if p.parti_id is null or not exists (select 1 from oyun.partiler where id = p.parti_id and not kapali) then raise exception 'Bunun için bir partinin üyesi olmalısın.'; end if;
  return p;
end $f$;
create or replace function oyun.gmo_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'kod', (select g.kod from oyun.krk_giyim g where g.user_id = p.id and (select a.acik from oyun.krk_ayar a where a.id))) from oyun.profiller p where p.id = u $f$;
create or replace function oyun.gmo_aktif(p_parti bigint, t timestamptz) returns int language sql stable set search_path = '' as $f$ select greatest(1, count(*))::int from oyun.profiller x where x.parti_id = p_parti and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '14 days' $f$;
/* ödeme: önce inşaat fonu, eksiği parti kasası. Çağıran parti satırını kilitlemiş olmalı. */
create or replace function oyun.gmo_ode(pa oyun.partiler, p_tutar numeric, p_aciklama text, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare fon numeric := 0; a numeric; b numeric;
begin
  if p_tutar <= 0 then return; end if;
  select f.bakiye into fon from oyun.gm_fon f where f.parti_id = pa.id for update;
  a := least(coalesce(fon, 0), p_tutar); b := p_tutar - a;
  if pa.kasa < b then raise exception 'Para yetmiyor: bedel % ₺; inşaat fonunda % ₺, parti kasasında % ₺ var.', oyun.tl(p_tutar), oyun.tl(coalesce(fon, 0)), oyun.tl(pa.kasa); end if;
  if a > 0 then update oyun.gm_fon set bakiye = bakiye - a where parti_id = pa.id; end if;
  if b > 0 then
    update oyun.partiler set kasa = kasa - b where id = pa.id;
    insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (pa.id, t, -b, p_aciklama, 'genel_merkez');
  end if;
end $f$;
create or replace function oyun.gmo_duyur(p_parti bigint, p_haric uuid, p_metin text, t timestamptz) returns void language sql set search_path = '' as $f$
  insert into oyun.bildirimler(user_id, zaman, metin) select x.id, t, p_metin from oyun.profiller x where x.parti_id = p_parti and x.id is distinct from p_haric and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '14 days' order by x.son_gorulme desc limit 3000 $f$;

/* ================= buluşma ================= */
create or replace function oyun.gmo_etkin_bulusma(p_parti bigint, p_oda text, t timestamptz) returns oyun.gmo_bulusma language sql stable set search_path = '' as $f$
  select b.* from oyun.gmo_bulusma b where b.parti_id = p_parti and b.oda = p_oda and not b.iptal and b.bit > t order by b.bas limit 1 $f$;
/* seçim gecesi (sandık günü 21.30 – 01.00) Teras bütün partililere açıktır */
create or replace function oyun.gmo_secim_gecesi(t timestamptz) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.secimler s where s.tur in ('mv', 'cb', 'cb2', 'bel') and s.hedef_il_id is null and coalesce(s.durum, '') <> 'iptal' and s.oy_bit between t - interval '1 day' and t + interval '1 day'
    and t >= (oyun.gmo_gun(s.oy_bit) + time '21:30') at time zone 'Europe/Istanbul' and t < (oyun.gmo_gun(s.oy_bit) + 1 + time '01:00') at time zone 'Europe/Istanbul') $f$;
create or replace function oyun.gmo_konusur(u uuid, b oyun.gmo_bulusma) returns boolean language sql stable set search_path = '' as $f$
  select b.duzenleyen is not distinct from u or oyun.gmo_yonetim(u, b.parti_id) or exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = u and y.soz) $f$;
create or replace function oyun.gmo_bulusma_json(b oyun.gmo_bulusma, u uuid, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select case when b.id is null then null else jsonb_build_object('id', b.id, 'oda', b.oda, 'konu', b.konu, 'bas', b.bas, 'bit', b.bit, 'canli', t >= b.bas - interval '5 minutes' and t < b.bit, 'kapasite', b.kapasite,
    'duzenleyen', oyun.gmo_kisi(b.duzenleyen), 'yer', (select count(*) from oyun.gmo_yer y where y.bulusma_id = b.id), 'yerim', exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = u),
    'istedim', exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = u and y.ister), 'konusur', oyun.gmo_konusur(u, b), 'yonetir', b.duzenleyen is not distinct from u or oyun.gmo_yonetim(u, b.parti_id),
    'isteyen', case when b.duzenleyen is not distinct from u or oyun.gmo_yonetim(u, b.parti_id) then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('soz', z.soz) order by z.soz, z.zaman), '[]'::jsonb) from (select * from oyun.gmo_yer y where y.bulusma_id = b.id and (y.ister or y.soz) order by y.zaman limit 40) z) end) end $f$;

/* ================= oda sohbetleri: istemci 'oda:lokal-3', 'oda:konferans', 'oda:teras' der; kayıtta 'oda:<parti>:lokal-3' ================= */
create or replace function oyun.gmo_masa_sayi(s int) returns int language sql immutable set search_path = '' as $f$ select coalesce((array[6, 12, 24])[s], 0) $f$;
create or replace function oyun.gmo_masa_ad(i int) returns text language sql immutable set search_path = '' as $f$ select case when i between 18 and 24 then (array['Marmara', 'Ege', 'Akdeniz', 'İç Anadolu', 'Karadeniz', 'Doğu Anadolu', 'Güneydoğu'])[i - 17] || ' masası' else 'Masa ' || i end $f$;
create or replace function oyun.gmo_kanal(p oyun.profiller, k text) returns text language plpgsql stable set search_path = '' as $f$
declare o text := substr(k, 5); s int; t timestamptz := oyun.simdi(); b oyun.gmo_bulusma;
begin
  if p.parti_id is null or o !~ '^(lokal-[1-9][0-9]?|konferans|teras)$' then return null; end if;
  s := oyun.gmo_sev(p.parti_id, split_part(o, '-', 1)); if s < 1 then return null; end if;
  if o like 'lokal-%' then if substr(o, 7)::int > oyun.gmo_masa_sayi(s) then return null; end if;
  else
    if o = 'teras' and oyun.gmo_secim_gecesi(t) then return 'oda:' || p.parti_id || ':teras'; end if;
    b := oyun.gmo_etkin_bulusma(p.parti_id, o, t);
    if b.id is null or t < b.bas - interval '5 minutes' or not (exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = p.id) or oyun.gmo_konusur(p.id, b)) then return null; end if;
  end if;
  return 'oda:' || p.parti_id || ':' || o;
end $f$;
create or replace function oyun.gmo_kanal_yazar(p oyun.profiller, k text) returns boolean language plpgsql stable set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); b oyun.gmo_bulusma;
begin
  if oyun.gmo_kanal(p, k) is null or oyun.pdk_askida(p.id, p.parti_id, t) is not null then return false; end if;
  if k = 'oda:konferans' then b := oyun.gmo_etkin_bulusma(p.parti_id, 'konferans', t); return b.id is not null and oyun.gmo_konusur(p.id, b); end if;
  return true;
end $f$;
create or replace function oyun.gmo_kanal_ad(k text) returns text language sql stable set search_path = '' as $f$
  select coalesce((select pa.kisa || ' ' from oyun.partiler pa where pa.id::text = nullif(split_part(k, ':', 2), '') and split_part(k, ':', 3) <> ''), '') || case when x like 'lokal-%' then 'Lokali · ' || oyun.gmo_masa_ad(substr(x, 7)::int) when x = 'konferans' then 'Konferans Salonu' when x = 'teras' then 'Terası' else 'binası' end
    from (select case when split_part(k, ':', 3) <> '' then split_part(k, ':', 3) else split_part(k, ':', 2) end x) z $f$;

/* ================= ana ekran ================= */
create or replace function public.gm_bina(p_parti bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pid bigint := coalesce(p_parti, p.parti_id); pa oyun.partiler; uye boolean; yet boolean; ek int; akt int;
begin
  if not oyun.uzaktan_modul_acik('parti_binasi') then return jsonb_build_object('acik', false); end if;
  if pid is null then raise exception 'Bir partiye üye değilsin. Görmek istediğin genel merkezi Partiler ekranından seç.'; end if;
  select * into pa from oyun.partiler where id = pid and not kapali;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  uye := coalesce(p.parti_id = pid, false); yet := uye and oyun.gmo_yetkili(p.id, pid); ek := coalesce((select kat from oyun.gmo_ek where parti_id = pid), 0); akt := oyun.gmo_aktif(pid, t);
  return jsonb_build_object('acik', true, 'simdi', t, 'parti', jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk, 'amblem', pa.amblem), 'uyeyim', uye, 'yetkili', yet, 'gb_mi', uye and pa.gb is not distinct from p.id,
    'kademe', oyun.gm_kademe_no(pid), 'hak', oyun.gmo_hak(pid), 'dolu', oyun.gmo_dolu(pid), 'ek', ek, 'ek_bedel', case ek when 0 then 1500000 when 1 then 3000000 end, 'aktif', akt,
    'fon', coalesce((select round(bakiye) from oyun.gm_fon where parti_id = pid), 0), 'kasa', case when yet then round(pa.kasa) end, 'magaza', exists (select 1 from oyun.paketler k where k.urun_id = 'secimonline.hq_campaign' and k.aktif), 'prestij', coalesce((select seviye from oyun.m2_gm_seviye where parti_id = pid), 0),
    'katalog', (select jsonb_agg(jsonb_build_object('kod', k.kod, 'ad', k.ad, 'grup', k.grup, 'hak', k.hak, 'azami', k.azami, 'acik', k.acik, 'sira', k.sira, 'sev', k.seviyeler, 'bedel', case when k.bedel > 0 then jsonb_build_array(oyun.gmo_bedel(k.kod, 1), oyun.gmo_bedel(k.kod, 2), oyun.gmo_bedel(k.kod, 3)) end,
        'oneri', (select count(*) from oyun.gmo_oneri o join oyun.profiller x on x.id = o.user_id and x.parti_id = o.parti_id where o.parti_id = pid and o.oda = k.kod)) order by k.sira desc) from oyun.gmo_katalog k),
    'odalar', (select coalesce(jsonb_agg(jsonb_build_object('kod', o.oda, 'sev', o.seviye, 'hedef', o.hedef, 'bas', o.bas, 'bit', o.bit, 'el', o.el, 'kapali', o.kapali)), '[]'::jsonb) from oyun.gmo_oda o where o.parti_id = pid and (o.seviye > 0 or o.hedef is not null)),
    'el_verdim', exists (select 1 from oyun.gmo_el e where e.user_id = p.id and e.gun = oyun.gmo_gun(t)), 'onerim', case when uye then (select o.oda from oyun.gmo_oneri o where o.user_id = p.id and o.parti_id = pid) end,
    'kisiler', case when uye then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('oda', z.oda)), '[]'::jsonb) from (select q.* from (select v.*, row_number() over (partition by v.oda order by v.zaman desc) n from oyun.gmo_ziyaret v join oyun.profiller x on x.id = v.user_id and x.parti_id = v.parti_id and not coalesce(x.yasakli, false)
        where v.parti_id = pid and v.zaman > t - interval '20 minutes') q where q.n <= 8) z) end,
    'icerde', (select count(*) from oyun.gmo_ziyaret v join oyun.profiller x on x.id = v.user_id and x.parti_id = v.parti_id where v.parti_id = pid and v.zaman > t - interval '20 minutes'),
    'bulusma', case when uye then (select coalesce(jsonb_agg(oyun.gmo_bulusma_json(b, p.id, t) - 'isteyen' order by b.bas), '[]'::jsonb) from oyun.gmo_bulusma b where b.parti_id = pid and not b.iptal and b.bit > t) end, 'secim_gecesi', oyun.gmo_secim_gecesi(t));
end $f$;

/* ================= seçim masası ================= oy veren kişi hiçbir yerde görünmez; oran yalnız 5 ve üstü üyesi olan illerde. */
create or replace function oyun.gmo_katilim(p_parti bigint, p_geri int, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  with s as (select id, tur, oy_bit from oyun.secimler where tur in ('mv', 'bel') and hedef_il_id is null and not coalesce(ara, false) and oy_bit < t and durum = 'tamam' order by oy_bit desc offset p_geri limit 1),
  z as (select x.il_id, count(*) n, count(o.secmen) v from oyun.profiller x cross join s left join oyun.oylar o on o.secim_id = s.id and o.secmen = x.id where x.parti_id = p_parti and not coalesce(x.yasakli, false) and x.olusturma < s.oy_bit group by x.il_id)
  select jsonb_build_object('tur', s.tur, 'zaman', s.oy_bit, 'oran', (select round(100.0 * sum(v) / nullif(sum(n), 0)) from z), 'iller', (select coalesce(jsonb_object_agg(z.il_id, round(100.0 * z.v / z.n)), '{}'::jsonb) from z where z.n >= 5)) from s $f$;
create or replace function oyun.gmo_sandiklar(t timestamptz) returns setof oyun.secimler language sql stable set search_path = '' as $f$ select s.* from oyun.secimler s where s.tur in ('mv', 'cb', 'cb2', 'bel') and s.hedef_parti_id is null and t >= s.oy_bas and t < s.oy_bit and coalesce(s.durum, '') <> 'iptal' $f$;
create or replace function oyun.gmo_oysuz(p_parti bigint, t timestamptz) returns setof uuid language sql stable set search_path = '' as $f$
  select x.id from oyun.profiller x where x.parti_id = p_parti and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '7 days'
    and exists (select 1 from oyun.gmo_sandiklar(t) s where (s.hedef_il_id is null or s.hedef_il_id = x.il_id) and not exists (select 1 from oyun.oylar o where o.secim_id = s.id and o.secmen = x.id)) $f$;
create or replace function oyun.gmo_secim_masasi(p oyun.profiller, s int, t timestamptz) returns jsonb language plpgsql stable set search_path = '' as $f$
declare mv oyun.secimler; g date := oyun.gmo_gun(t); sandik boolean; yap boolean; kul int;
begin
  select * into mv from oyun.secimler x where x.tur = 'mv' and x.hedef_il_id is null and not coalesce(x.ara, false) and x.oy_bit > t and coalesce(x.durum, '') <> 'iptal' order by x.oy_bas limit 1;
  sandik := exists (select 1 from oyun.gmo_sandiklar(t)); yap := oyun.gmo_yonetim(p.id, p.parti_id) or exists (select 1 from oyun.il_baskanlik b where b.parti_id = p.parti_id and b.user_id = p.id and b.aktif); select count(*) into kul from oyun.gmo_hatirlat where parti_id = p.parti_id and gun = g;
  return jsonb_build_object('gorur', yap, 'mv_bas', mv.oy_bas, 'iller', case when yap then (select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'uye', (select count(*) from oyun.profiller x where x.parti_id = p.parti_id and x.il_id = i.id and not coalesce(x.yasakli, false)),
      'baskan', exists (select 1 from oyun.il_baskanlik b where b.parti_id = p.parti_id and b.il_id = i.id and b.aktif), 'sandalye', i.mv, 'aday', case when mv.id is not null then (select count(*) from oyun.adaylar a where a.secim_id = mv.id and a.parti_id = p.parti_id and a.il_id = i.id) end) order by i.ad) from oyun.iller i) end,
    'katilim', case when yap and s >= 2 then oyun.gmo_katilim(p.parti_id, 0, t) end, 'onceki', case when yap and s >= 3 then oyun.gmo_katilim(p.parti_id, 1, t) end,
    'sandik', sandik, 'cagri_hak', s, 'cagri_kul', kul, 'cagiran', oyun.gmo_yonetim(p.id, p.parti_id), 'oysuz', case when sandik and yap then (select count(*) from oyun.gmo_oysuz(p.parti_id, t)) end);
end $f$;
create or replace function public.gm_sandiga_cagir() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); s int := oyun.gmo_sev(p.parti_id, 'secim'); g date := oyun.gmo_gun(t); n int; son timestamptz; k text;
begin
  if s < 1 then raise exception 'Partinin çalışan bir Seçim Koordinasyon Merkezi yok.'; end if;
  if not oyun.gmo_yonetim(p.id, p.parti_id) then raise exception 'Sandığa çağrıyı genel başkan ya da yardımcıları yapar.'; end if;
  if not exists (select 1 from oyun.gmo_sandiklar(t)) then raise exception 'Şu an açık sandık yok.'; end if;
  perform pg_advisory_xact_lock(hashtext('gmo_hatirlat'), p.parti_id::int);
  select count(*), max(zaman) into n, son from oyun.gmo_hatirlat where parti_id = p.parti_id and gun = g;
  if n >= s then raise exception 'Bugünkü çağrı hakkın doldu (% çağrı).', s; end if;
  if son > t - interval '3 hours' then raise exception 'İki çağrı arasında 3 saat olmalı.'; end if;
  select kisa into k from oyun.partiler where id = p.parti_id;
  insert into oyun.bildirimler(user_id, zaman, metin) select q.u, t, format('%s Seçim Merkezi: Sandık açık ve oyunu henüz kullanmadın. Oy vermek bir dakika sürer (Gündem › Seçim).', k) from oyun.gmo_oysuz(p.parti_id, t) q(u) limit 3000;
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Çağrılacak kimse yok; aktif partililerin hepsi oyunu kullanmış.'; end if;
  insert into oyun.gmo_hatirlat(parti_id, gun, yapan, kisi, zaman) values (p.parti_id, g, p.id, n, t);
  return jsonb_build_object('kisi', n);
end $f$;

/* ================= çağrı merkezi ================= en az 3 gündür girmeyene hazır metin; kişiye haftada bir. */
create or replace function oyun.gmo_aranacak(p_parti bigint, t timestamptz) returns setof uuid language sql stable set search_path = '' as $f$
  select x.id from oyun.profiller x where x.parti_id = p_parti and not coalesce(x.yasakli, false) and x.son_gorulme < t - interval '3 days' and not exists (select 1 from oyun.gmo_cagri c where c.hedef = x.id and c.zaman > t - interval '7 days') order by x.son_gorulme desc $f$;
create or replace function public.gm_cagri(p_metin int, p_adet int default 10) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); s int := oyun.gmo_sev(p.parti_id, 'cagri'); lim int; n int; k text; ben int; m text; adet int := greatest(1, least(coalesce(p_adet, 10), 150));
begin
  if s < 1 then raise exception 'Partinin çalışan bir Çağrı Merkezi yok.'; end if;
  perform oyun.susturma_engel(p, t, 'çağrı yapamazsın'); if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken çağrı yapamazsın.'; end if;
  perform pg_advisory_xact_lock(hashtext('gmo_cagri'), p.parti_id::int); lim := (array[30, 75, 150])[s];
  select count(*), count(*) filter (where arayan = p.id) into n, ben from oyun.gmo_cagri where parti_id = p.parti_id and zaman >= oyun.gmo_gun(t)::timestamp at time zone 'Europe/Istanbul';
  if n >= lim then raise exception 'Merkezin bugünkü % çağrısı doldu. Yarın devam edilir.', lim; end if;
  if not oyun.teskilat_yonetici(p.id, p.parti_id) then
    if p.parti_at > t - interval '3 days' then raise exception 'Gönüllü olmak için en az 3 gündür partide olmalısın.'; end if;
    if ben >= 10 then raise exception 'Gönüllüler günde en çok 10 partiliyi arar. Teşekkürler!'; end if; adet := least(adet, 10 - ben);
  end if;
  select kisa into k from oyun.partiler where id = p.parti_id;
  m := case p_metin when 1 then format('%s seni özledi. Partide neler olduğunu görmek için genel merkeze uğra; çayımız hazır.', k) when 2 then format('%s''nin sana ihtiyacı var: seçim çalışmaları sürüyor, ilinde senin gibi partililer aranıyor.', k) when 3 then format('%s''den selam: teşkilatına kısa bir uğrar mısın? Maaşın ve bekleyen işlerin de seni bekliyor.', k) end;
  if m is null then raise exception 'Mesaj seç.'; end if;
  with h as (select q.u from oyun.gmo_aranacak(p.parti_id, t) q(u) limit least(adet, lim - n)), y as (insert into oyun.gmo_cagri(parti_id, hedef, arayan, zaman) select p.parti_id, h.u, p.id, t from h returning hedef)
  insert into oyun.bildirimler(user_id, zaman, metin) select y.hedef, t, m || format(' (Arayan: %s)', oyun.gorunen_ad(p.id)) from y;
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Aranacak partili kalmadı: 3 gündür girmeyen herkes bu hafta arandı.'; end if;
  return jsonb_build_object('kisi', n);
end $f$;

/* ================= odaya gir ================= */
create or replace function public.gm_oda(p_oda text, p_parti bigint default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pid bigint := coalesce(p_parti, p.parti_id); s int; v jsonb; g date := oyun.gmo_gun(oyun.simdi()); b oyun.gmo_bulusma; ay timestamptz := date_trunc('month', oyun.simdi() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  if not oyun.uzaktan_modul_acik('parti_binasi') then raise exception 'Parti binası şu an kapalı.'; end if;
  if pid is null then raise exception 'Bir partiye üye değilsin.'; end if;
  if p.parti_id is distinct from pid then return jsonb_build_object('yabanci', true); end if;
  s := oyun.gmo_sev(pid, p_oda); if s < 1 then return jsonb_build_object('sev', 0); end if;
  insert into oyun.gmo_ziyaret(user_id, parti_id, oda, zaman) values (p.id, pid, p_oda, t) on conflict (user_id) do update set parti_id = excluded.parti_id, oda = excluded.oda, zaman = excluded.zaman;
  v := case p_oda
    when 'karsilama' then jsonb_build_object('yazdim', exists (select 1 from oyun.gmo_defter d where d.user_id = p.id and d.gun = g), 'bugun', (select count(*) from oyun.gmo_defter d where d.parti_id = pid and d.gun = g),
      'liste', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('zaman', z.zaman)), '[]'::jsonb) from (select * from oyun.gmo_defter d where d.parti_id = pid and d.gun = g order by d.zaman desc limit 12) z),
      'ay', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('n', z.n)), '[]'::jsonb) from (select d.user_id, count(*) n from oyun.gmo_defter d join oyun.profiller x on x.id = d.user_id and x.parti_id = pid where d.parti_id = pid and d.gun >= oyun.gmo_gun(ay) group by 1 order by 2 desc, min(d.zaman) limit 5) z),
      'program', (select coalesce(jsonb_agg(jsonb_build_object('tur', z.tur, 'ad', z.ad, 'yer', z.yer, 'bas', z.bas) order by z.bas), '[]'::jsonb) from (
        select 'miting' tur, m.baslik ad, (select i.ad from oyun.iller i where i.id = m.il_id) yer, m.bas from oyun.mitingler m where m.parti_id = pid and m.tur = 'parti' and m.bit > t
        union all select 'bulusma', q.konu, case q.oda when 'teras' then 'Teras' else 'Konferans Salonu' end, q.bas from oyun.gmo_bulusma q where q.parti_id = pid and not q.iptal and q.bit > t order by 4 limit 6) z))
    when 'gb' then jsonb_build_object('gb', (select oyun.gmo_kisi(pa.gb) from oyun.partiler pa where pa.id = pid and pa.gb is not null))
    when 'lokal' then (select jsonb_build_object('masalar', jsonb_agg(jsonb_build_object('no', i, 'ad', oyun.gmo_masa_ad(i), 'kisi', coalesce(m.k, 0), 'son', m.son) order by i)) from generate_series(1, oyun.gmo_masa_sayi(s)) i
        left join (select x.kanal, count(distinct x.user_id) k, max(x.zaman) son from oyun.mesajlar x where x.kanal = any (array(select 'oda:' || pid || ':lokal-' || j from generate_series(1, oyun.gmo_masa_sayi(s)) j)) and not x.gizli and x.zaman > t - interval '30 minutes' group by 1) m on m.kanal = 'oda:' || pid || ':lokal-' || i)
    when 'medya' then jsonb_build_object('indirim', (array[3, 5, 8])[s])
    when 'garaj' then jsonb_build_object('indirim', (array[20, 35, 50])[s], 'mitingler', (select coalesce(jsonb_agg(jsonb_build_object('id', z.id, 'ad', z.baslik, 'il', z.ad, 'bas', z.bas, 'otobus', z.o) order by z.bas), '[]'::jsonb) from (select m.id, m.baslik, i.ad, m.bas, (select coalesce(sum(o.adet), 0) from oyun.miting_otobus o where o.miting_id = m.id) o from oyun.mitingler m join oyun.iller i on i.id = m.il_id where m.parti_id = pid and m.tur = 'parti' and m.bas > t order by m.bas limit 5) z))
    when 'mali' then jsonb_build_object('hak', (array[1, 2, 4])[s], 'acar', oyun.gmo_yetkili(p.id, pid), 'hedefler', (select coalesce(jsonb_agg(jsonb_build_object('id', h.id, 'ad', h.ad, 'tutar', h.tutar, 'toplanan', h.toplanan, 'durum', h.durum) order by (h.durum = 'acik') desc, h.id desc), '[]'::jsonb) from (select * from oyun.gmo_hedef where parti_id = pid and (durum = 'acik' or bitis > t - interval '14 days') order by id desc limit 8) h),
      'turler', (select coalesce(jsonb_agg(jsonb_build_object('tur', z.tur, 'gelir', z.a, 'gider', z.b) order by z.a + z.b desc), '[]'::jsonb) from (select tur, round(sum(greatest(tutar, 0))) a, round(-sum(least(tutar, 0))) b from oyun.parti_hareket where parti_id = pid and zaman > t - interval '30 days' group by tur) z),
      'aylar', case when s >= 2 then (select coalesce(jsonb_agg(jsonb_build_object('ay', z.a, 'gelir', z.x, 'gider', z.y) order by z.a), '[]'::jsonb) from (select to_char(zaman at time zone 'Europe/Istanbul', 'YYYY-MM') a, round(sum(greatest(tutar, 0))) x, round(-sum(least(tutar, 0))) y from oyun.parti_hareket where parti_id = pid and zaman >= ay - interval '2 months' group by 1) z) end,
      'bagiscilar', case when s >= 3 then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('tutar', z.x)), '[]'::jsonb) from (select user_id, round(sum(tutar)) x from oyun.gm_bagis where parti_id = pid and zaman >= ay group by 1 order by 2 desc limit 10) z) end)
    when 'cagri' then jsonb_build_object('hak', (array[30, 75, 150])[s], 'bugun', (select count(*) from oyun.gmo_cagri where parti_id = pid and zaman >= g::timestamp at time zone 'Europe/Istanbul'), 'bekleyen', (select count(*) from oyun.gmo_aranacak(pid, t)), 'yetkili', oyun.teskilat_yonetici(p.id, pid),
      'arandi', (select count(*) from oyun.gmo_cagri where parti_id = pid and zaman > t - interval '7 days'), 'dondu', (select count(*) from oyun.gmo_cagri c join oyun.profiller x on x.id = c.hedef where c.parti_id = pid and c.zaman > t - interval '7 days' and x.son_gorulme > c.zaman),
      'gonullu', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.arayan) || jsonb_build_object('n', z.n)), '[]'::jsonb) from (select arayan, count(*) n from oyun.gmo_cagri where parti_id = pid and zaman > t - interval '7 days' and arayan is not null group by 1 order by 2 desc limit 3) z))
    when 'secim' then oyun.gmo_secim_masasi(p, s, t)
    when 'konferans' then null when 'teras' then null else '{}'::jsonb end;
  if p_oda in ('konferans', 'teras') then
    b := oyun.gmo_etkin_bulusma(pid, p_oda, t);
    v := jsonb_build_object('bulusma', oyun.gmo_bulusma_json(b, p.id, t), 'kurar', oyun.gmo_yonetim(p.id, pid), 'hafta_hak', case p_oda when 'konferans' then (array[3, 5, 7])[s] else (array[2, 4, 7])[s] end, 'hafta_kul', (select count(*) from oyun.gmo_bulusma x where x.parti_id = pid and x.oda = p_oda and not x.iptal and x.zaman > t - interval '7 days'),
      'kapasite', case p_oda when 'konferans' then (array[150, 400, 1000])[s] else (array[100, 250, 500])[s] end, 'gece', p_oda = 'teras' and oyun.gmo_secim_gecesi(t), 'koltuk', case when b.id is not null then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id)), '[]'::jsonb) from (select y.user_id from oyun.gmo_yer y where y.bulusma_id = b.id order by y.soz desc, y.zaman limit 16) z) end);
  end if;
  return jsonb_build_object('sev', s, 'simdi', t, 'veri', v, 'kisiler', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id)), '[]'::jsonb) from (select w.user_id from oyun.gmo_ziyaret w join oyun.profiller x on x.id = w.user_id and x.parti_id = pid and not coalesce(x.yasakli, false) where w.parti_id = pid and w.oda = p_oda and w.zaman > t - interval '20 minutes' order by w.zaman desc limit 12) z));
end $f$;
create or replace function public.gm_defter() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi();
begin insert into oyun.gmo_defter(parti_id, user_id, gun, zaman) values (p.parti_id, p.id, oyun.gmo_gun(t), t) on conflict do nothing; return public.gm_oda('karsilama'); end $f$;

/* ================= oda yap / büyüt, ek kat, el ver, öner ================= */
create or replace function public.gm_oda_yap(p_oda text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); pa oyun.partiler; k oyun.gmo_katalog; o oyun.gmo_oda; h int; b numeric; bit_ timestamptz;
begin
  if not oyun.gmo_yetkili(p.id, p.parti_id) then raise exception 'Odaları genel başkan ya da mali işler yetkisi verdiği yardımcısı yaptırır.'; end if;
  select * into k from oyun.gmo_katalog where kod = p_oda;
  if k.kod is null or k.bedel <= 0 then raise exception 'Bu oda yapılamaz.'; end if;
  if not k.acik then raise exception '% henüz açılmadı; yakında yapılabilecek.', k.ad; end if;
  select * into pa from oyun.partiler where id = p.parti_id and not kapali for update;
  select * into o from oyun.gmo_oda where parti_id = pa.id and oda = k.kod for update;
  if o.hedef is not null then raise exception '% inşaatı zaten sürüyor.', k.ad; end if;
  if o.kapali then raise exception 'Önce odanın birikmiş gideri ödenmeli.'; end if;
  h := coalesce(o.seviye, 0) + 1; if h > k.azami then raise exception '% en büyük hâlinde.', k.ad; end if;
  if (select count(*) from oyun.gmo_oda where parti_id = pa.id and hedef is not null) >= 3 then raise exception 'Aynı anda en çok 3 inşaat sürebilir.'; end if;
  if h = 1 and oyun.gmo_dolu(pa.id) + k.hak > oyun.gmo_hak(pa.id) then raise exception 'Oda hakkı yetmiyor (% / %). Binayı büyüt ya da ek kat çık.', oyun.gmo_dolu(pa.id), oyun.gmo_hak(pa.id); end if;
  b := oyun.gmo_bedel(k.kod, h); perform oyun.gmo_ode(pa, b, format('Genel merkez: %s%s', k.ad, case when h > 1 then ', ' || h || '. seviye' else '' end), t);
  bit_ := t + make_interval(hours => (array[24, 48, 72])[h]);
  insert into oyun.gmo_oda(parti_id, oda, seviye, hedef, bas, bit, el, harcama) values (pa.id, k.kod, 0, h, t, bit_, 0, b) on conflict (parti_id, oda) do update set hedef = excluded.hedef, bas = excluded.bas, bit = excluded.bit, el = 0, harcama = oyun.gmo_oda.harcama + excluded.harcama;
  delete from oyun.gmo_oneri where parti_id = pa.id and oda = k.kod;
  perform oyun.gmo_duyur(pa.id, p.id, format('%s genel merkezinde %s inşaatı başladı. Genel Merkez''e girip el verirsen daha çabuk biter.', pa.kisa, k.ad), t);
  return public.gm_bina(pa.id);
end $f$;
create or replace function public.gm_ek_kat() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); pa oyun.partiler; k int;
begin
  if not oyun.gmo_yetkili(p.id, p.parti_id) then raise exception 'Ek katı genel başkan ya da mali işler yetkisi verdiği yardımcısı çıkar.'; end if;
  select * into pa from oyun.partiler where id = p.parti_id and not kapali for update;
  k := coalesce((select kat from oyun.gmo_ek where parti_id = pa.id), 0) + 1;
  if k > 2 then raise exception 'Binaya en çok 2 ek kat çıkılır.'; end if;
  perform oyun.gmo_ode(pa, case k when 1 then 1500000 else 3000000 end, format('Genel merkez: %s. ek kat', k), t);
  insert into oyun.gmo_ek(parti_id, kat) values (pa.id, k) on conflict (parti_id) do update set kat = excluded.kat;
  insert into oyun.olaylar(zaman, tur, il_id, parti_id, metin) values (t, 'parti', null, pa.id, format('%s genel merkezine %s. ek kat çıktı', pa.ad, k));
  return public.gm_bina(pa.id);
end $f$;
/* Aktif üyelerin yarısı el verirse süre yarıya iner; daha aşağı inmez. Kişi başına günde bir. */
create or replace function public.gm_el_ver(p_oda text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); o oyun.gmo_oda; sure interval;
begin
  select * into o from oyun.gmo_oda where parti_id = p.parti_id and oda = p_oda and hedef is not null for update;
  if o.oda is null or o.bit <= t then raise exception 'Bu inşaat bitti.'; end if;
  insert into oyun.gmo_el(user_id, gun, parti_id, oda, zaman) values (p.id, oyun.gmo_gun(t), p.parti_id, p_oda, t) on conflict do nothing;
  if not found then raise exception 'Bugün el verdin. Yarın yine gel.'; end if;
  sure := make_interval(hours => (array[24, 48, 72])[o.hedef]);
  update oyun.gmo_oda set el = el + 1, bit = greatest(t, least(bit, greatest(bas + sure / 2, bit - sure / oyun.gmo_aktif(p.parti_id, t)))) where parti_id = p.parti_id and oda = p_oda;
  return public.gm_bina(p.parti_id);
end $f$;
create or replace function public.gm_oda_oner(p_oda text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye();
begin
  if not exists (select 1 from oyun.gmo_katalog where kod = p_oda and bedel > 0) then raise exception 'Oda bulunamadı.'; end if;
  insert into oyun.gmo_oneri(user_id, parti_id, oda, zaman) values (p.id, p.parti_id, p_oda, oyun.simdi()) on conflict (user_id) do update set parti_id = excluded.parti_id, oda = excluded.oda, zaman = excluded.zaman;
  return public.gm_bina(p.parti_id);
end $f$;

/* ================= bağış hedefi ================= para inşaat fonuna girer; hedef yalnız sayaçtır. */
create or replace function public.gm_hedef(p_islem text, p_id bigint default null, p_ad text default null, p_tutar numeric default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); s int := oyun.gmo_sev(p.parti_id, 'mali'); h oyun.gmo_hedef; m text; k text;
begin
  if s < 1 then raise exception 'Partinin çalışan bir Mali İşler odası yok.'; end if; select kisa into k from oyun.partiler where id = p.parti_id;
  if p_islem = 'ac' then
    if not oyun.gmo_yetkili(p.id, p.parti_id) then raise exception 'Bağış hedefini genel başkan ya da mali işler yardımcısı açar.'; end if;
    perform oyun.susturma_engel(p, t, 'hedef açamazsın'); perform pg_advisory_xact_lock(hashtext('gmo_hedef'), p.parti_id::int);
    if (select count(*) from oyun.gmo_hedef where parti_id = p.parti_id and durum = 'acik') >= (array[1, 2, 4])[s] then raise exception 'Açık hedef sayısı doldu. Önce birini tamamla ya da kapat.'; end if;
    if (select count(*) from oyun.gmo_hedef where parti_id = p.parti_id and zaman > t - interval '24 hours') >= 4 then raise exception 'Bir günde en çok 4 hedef açılabilir.'; end if;
    m := oyun.dm_metin(p_ad, 5, 60, 'Hedefin adı');
    if p_tutar is null or p_tutar < 10000 or p_tutar > 50000000 then raise exception 'Hedef 10.000 ₺ ile 50.000.000 ₺ arasında olmalı.'; end if;
    insert into oyun.gmo_hedef(parti_id, ad, tutar, acan, zaman) values (p.parti_id, m, round(p_tutar), p.id, t);
    perform oyun.gmo_duyur(p.parti_id, p.id, format('%s yeni bir bağış hedefi açtı: %s, %s ₺. Genel Merkez › Mali İşler odasından katılabilirsin.', k, m, oyun.tl(p_tutar)), t);
  else
    select * into h from oyun.gmo_hedef where id = p_id and parti_id = p.parti_id for update;
    if h.id is null or h.durum <> 'acik' then raise exception 'Bu hedef kapanmış.'; end if;
    if p_islem = 'kapat' then
      if not oyun.gmo_yetkili(p.id, p.parti_id) then raise exception 'Hedefi genel başkan ya da mali işler yardımcısı kapatır.'; end if;
      update oyun.gmo_hedef set durum = 'kapali', bitis = t where id = h.id;
    elsif p_islem = 'bagis' then
      perform public.genel_merkez_bagis(p.parti_id, p_tutar);
      update oyun.gmo_hedef set toplanan = toplanan + round(p_tutar), durum = case when toplanan + round(p_tutar) >= tutar then 'tamam' else 'acik' end, bitis = case when toplanan + round(p_tutar) >= tutar then t end where id = h.id returning * into h;
      if h.durum = 'tamam' then perform oyun.gmo_duyur(p.parti_id, null, format('%s bağış hedefini tamamladı: %s. Katkı veren herkese teşekkürler!', k, h.ad), t); end if;
    else raise exception 'Geçersiz işlem.'; end if;
  end if;
  return public.gm_oda('mali');
end $f$;

/* ================= buluşma işlemleri ================= */
create or replace function public.gm_bulusma_kur(p_oda text, p_konu text, p_bas timestamptz, p_sure int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); s int; m text; b timestamptz; k text; ad text; n int; q bigint;
begin
  if p_oda is null or p_oda not in ('konferans', 'teras') then raise exception 'Oda bulunamadı.'; end if;
  s := oyun.gmo_sev(p.parti_id, p_oda); select x.ad into ad from oyun.gmo_katalog x where x.kod = p_oda; if s < 1 then raise exception 'Partinin çalışan bir % odası yok.', ad; end if;
  if not oyun.gmo_yonetim(p.id, p.parti_id) then raise exception 'Buluşmayı genel başkan ya da yardımcıları kurar.'; end if;
  perform oyun.susturma_engel(p, t, 'buluşma kuramazsın'); if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken buluşma kuramazsın.'; end if;
  m := oyun.dm_metin(p_konu, 5, 80, 'Konu'); if p_sure is null or p_sure not in (30, 60, 90, 120) then raise exception 'Süre 30, 60, 90 ya da 120 dakika olabilir.'; end if;
  b := oyun.gr_saat(p_bas); if b is null or b < t + interval '9 minutes' then raise exception 'Buluşma en erken 10 dakika sonrasına kurulur; partililer haberi görüp gelebilsin.'; end if;
  if b > t + interval '7 days' then raise exception 'Buluşma en geç 7 gün sonrasına kurulabilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('gmo_bulusma'), p.parti_id::int);
  if exists (select 1 from oyun.gmo_bulusma x where x.parti_id = p.parti_id and x.oda = p_oda and not x.iptal and x.bit > t) then raise exception 'Bu salonda planlı ya da süren bir buluşma var.'; end if;
  select count(*) into n from oyun.gmo_bulusma x where x.parti_id = p.parti_id and x.oda = p_oda and not x.iptal and x.zaman > t - interval '7 days';
  if n >= (case p_oda when 'konferans' then (array[3, 5, 7])[s] else (array[2, 4, 7])[s] end) then raise exception 'Bu haftaki buluşma hakkı doldu.'; end if;
  if (select count(*) from oyun.gmo_bulusma x where x.parti_id = p.parti_id and x.zaman > t - interval '24 hours') >= 5 then raise exception 'Bir günde en çok 5 buluşma kurulabilir.'; end if;
  insert into oyun.gmo_bulusma(parti_id, oda, konu, duzenleyen, bas, bit, kapasite, zaman) values (p.parti_id, p_oda, m, p.id, b, b + make_interval(mins => p_sure), case p_oda when 'konferans' then (array[150, 400, 1000])[s] else (array[100, 250, 500])[s] end, t) returning id into q;
  insert into oyun.gmo_yer(bulusma_id, user_id, zaman) values (q, p.id, t); select kisa into k from oyun.partiler where id = p.parti_id;
  perform oyun.gmo_duyur(p.parti_id, p.id, format('%s buluşması: “%s”. %s, %s. Yerini ayırt: Genel Merkez › %s.', k, m, ad, oyun.gr_tr(b), ad), t);
  return public.gm_oda(p_oda);
end $f$;
create or replace function public.gm_bulusma(p_id bigint, p_islem text, p_kad text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); b oyun.gmo_bulusma; yon boolean; h uuid;
begin
  select * into b from oyun.gmo_bulusma where id = p_id and parti_id = p.parti_id for update;
  if b.id is null or b.iptal or b.bit <= t then raise exception 'Bu buluşma bitti ya da iptal edildi.'; end if;
  yon := b.duzenleyen is not distinct from p.id or oyun.gmo_yonetim(p.id, p.parti_id);
  if p_islem = 'yer' then
    if not exists (select 1 from oyun.gmo_yer where bulusma_id = b.id and user_id = p.id) and (select count(*) from oyun.gmo_yer where bulusma_id = b.id) >= b.kapasite then raise exception 'Salon doldu (% kişi).', b.kapasite; end if;
    insert into oyun.gmo_yer(bulusma_id, user_id, zaman) values (b.id, p.id, t) on conflict do nothing;
  elsif p_islem = 'birak' then delete from oyun.gmo_yer where bulusma_id = b.id and user_id = p.id;
  elsif p_islem = 'iste' then
    if t < b.bas - interval '5 minutes' then raise exception 'Buluşma başlayınca söz isteyebilirsin.'; end if;
    update oyun.gmo_yer set ister = true, zaman = t where bulusma_id = b.id and user_id = p.id; if not found then raise exception 'Önce yerini ayırt.'; end if;
  elsif p_islem in ('soz', 'sus') then
    if not yon then raise exception 'Sözü düzenleyen, genel başkan ya da yardımcıları verir.'; end if;
    select id into h from oyun.profiller where kad = p_kad; update oyun.gmo_yer set soz = p_islem = 'soz', ister = false where bulusma_id = b.id and user_id = h; if not found then raise exception 'Bu partili salonda değil.'; end if;
    if p_islem = 'soz' then perform oyun.bildir(h, format('“%s” buluşmasında söz sende. Genel Merkez › Salona gir.', b.konu), t); end if;
  elsif p_islem = 'iptal' then
    if not yon then raise exception 'Buluşmayı düzenleyen, genel başkan ya da yardımcıları iptal eder.'; end if;
    update oyun.gmo_bulusma set iptal = true where id = b.id;
    if t < b.bas then insert into oyun.bildirimler(user_id, zaman, metin) select y.user_id, t, format('“%s” buluşması iptal edildi.', b.konu) from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id <> p.id; end if;
  else raise exception 'Geçersiz işlem.'; end if;
  return public.gm_oda(b.oda);
end $f$;

/* ================= haftalık gider + dakikalık iş ================= */
create or replace function oyun.gmo_gider_kes(p_parti bigint, p_hafta date, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare pa oyun.partiler; r record; kl numeric; tp numeric := 0; kap text[] := '{}';
begin
  select * into pa from oyun.partiler where id = p_parti and not kapali for update; if pa.id is null then return; end if;
  if exists (select 1 from oyun.gmo_gider where parti_id = p_parti and hafta = p_hafta) then return; end if;
  kl := pa.kasa;
  for r in select o.oda, k.ad, o.kapali, round(oyun.gmo_bedel(o.oda, o.seviye) * 0.02) g from oyun.gmo_oda o join oyun.gmo_katalog k on k.kod = o.oda where o.parti_id = p_parti and o.seviye > 0 and o.acilis < t - interval '7 days' order by 4, 1 loop
    if kl >= r.g then kl := kl - r.g; tp := tp + r.g; if r.kapali then update oyun.gmo_oda set kapali = false where parti_id = p_parti and oda = r.oda; end if;
    else kap := kap || r.ad; update oyun.gmo_oda set kapali = true where parti_id = p_parti and oda = r.oda; end if;
  end loop;
  insert into oyun.gmo_gider(parti_id, hafta, tutar, kapanan, zaman) values (p_parti, p_hafta, tp, kap, t);
  if tp > 0 then update oyun.partiler set kasa = kasa - tp where id = p_parti; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (p_parti, t, -tp, 'Genel merkez haftalık gideri', 'genel_merkez'); end if;
  if cardinality(kap) > 0 and pa.gb is not null then perform oyun.bildir(pa.gb, format('Parti kasası yetmedi; şu odaların haftalık gideri ödenemedi ve ışıkları kısıldı: %s. Odalar silinmedi; Genel Merkez''den gideri ödeyince açılır.', array_to_string(kap, ', ')), t); end if;
end $f$;
create or replace function public.gm_gider_ode(p_oda text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); pa oyun.partiler; o oyun.gmo_oda;
begin
  if not oyun.gmo_yetkili(p.id, p.parti_id) then raise exception 'Gideri genel başkan ya da mali işler yardımcısı öder.'; end if;
  select * into pa from oyun.partiler where id = p.parti_id for update; select * into o from oyun.gmo_oda where parti_id = pa.id and oda = p_oda and kapali for update;
  if o.oda is null then raise exception 'Bu odanın ödenmemiş gideri yok.'; end if;
  perform oyun.gmo_ode(pa, round(oyun.gmo_bedel(o.oda, o.seviye) * 0.02), 'Genel merkez: gecikmiş oda gideri', t); update oyun.gmo_oda set kapali = false where parti_id = pa.id and oda = p_oda;
  return public.gm_bina(pa.id);
end $f$;
create or replace function oyun.gmo_tick() returns int language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; y timestamp := oyun.simdi() at time zone 'Europe/Istanbul';
begin
  if not pg_try_advisory_xact_lock(74260) then return -1; end if;
  for r in select o.parti_id, o.oda, o.hedef, o.seviye, k.ad, pa.kisa, pa.ad pad, pa.kapali from oyun.gmo_oda o join oyun.gmo_katalog k on k.kod = o.oda join oyun.partiler pa on pa.id = o.parti_id where o.hedef is not null and o.bit <= t order by o.bit limit 20 loop
    begin
      update oyun.gmo_oda set seviye = hedef, hedef = null, acilis = case when seviye = 0 then t else acilis end where parti_id = r.parti_id and oda = r.oda;
      if not r.kapali then perform oyun.gmo_duyur(r.parti_id, null, format(case when r.hedef = 1 then '%s genel merkezinde %s açıldı. İçeri girip görebilirsin: Genel Merkez.' else '%s genel merkezinde %s büyüdü. Yenilikleri Genel Merkez''de görebilirsin.' end, r.kisa, r.ad), t);
        insert into oyun.olaylar(zaman, tur, il_id, parti_id, metin) values (t, 'parti', null, r.parti_id, format(case when r.hedef = 1 then '%s genel merkezinde %s açtı' else '%s genel merkezinde %s büyüttü' end, r.pad, r.ad)); end if; n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('gmo_tick', sqlerrm, 'insaat ' || r.parti_id || ' ' || r.oda); end;
  end loop;
  for r in select * from oyun.gmo_bulusma b where not b.iptal and not b.hatirlatildi and b.bas <= t + interval '10 minutes' and b.bit > t limit 20 loop
    begin update oyun.gmo_bulusma set hatirlatildi = true where id = r.id;
      if r.zaman < t - interval '15 minutes' then insert into oyun.bildirimler(user_id, zaman, metin) select z.user_id, t, format('“%s” buluşması birazdan başlıyor. Yerin hazır: Genel Merkez › Salona gir.', r.konu) from oyun.gmo_yer z where z.bulusma_id = r.id; end if;
    exception when others then perform oyun.tick_hata_yaz('gmo_tick', sqlerrm, 'bulusma ' || r.id); end;
  end loop;
  if extract(isodow from y) = 1 and y::time >= time '12:00' then
    for r in select distinct o.parti_id from oyun.gmo_oda o where o.seviye > 0 and o.acilis < t - interval '7 days' and not exists (select 1 from oyun.gmo_gider g where g.parti_id = o.parti_id and g.hafta = y::date) limit 20 loop
      begin perform oyun.gmo_gider_kes(r.parti_id, y::date, t); exception when others then perform oyun.tick_hata_yaz('gmo_tick', sqlerrm, 'gider ' || r.parti_id); end;
    end loop;
  end if;
  return n;
end $f$;

/* ================= var olan işlevlere bağlantı ================= */
select oyun_yonetim.yama('oyun.kanal_coz(oyun.profiller,text)', $a$  /*DM_KANAL*/ if p_kanal ~ '^(dernek|dyk):'$a$, $b$  /*PARTI_BINASI*/ if p_kanal like 'oda:%' then return oyun.gmo_kanal(p, p_kanal); end if;
  /*DM_KANAL*/ if p_kanal ~ '^(dernek|dyk):'$b$);
select oyun_yonetim.yama('oyun.kanal_yazabilir(oyun.profiller,text)', $a$  select case when kod ~ '^gr:$a$, $b$  select case /*PARTI_BINASI*/ when kod like 'oda:%' then oyun.gmo_kanal_yazar(p, kod) when kod ~ '^gr:$b$);
select oyun_yonetim.yama('oyun.kanal_yaz_hata(text)', $a$  select case when kod like 'gr:%'$a$, $b$  select case /*PARTI_BINASI*/ when kod = 'oda:konferans' then 'Kürsüde yalnız konuşmacılar yazar. Söz istersen düzenleyen sana söz verebilir.' when kod like 'oda:%' then 'Bu odada şu an yazamazsın.' when kod like 'gr:%'$b$);
select oyun_yonetim.yama('oyun.kanal_baslik(oyun.profiller,text)', $a$  select case /*DM_KANAL*/$a$, $b$  select case /*PARTI_BINASI*/ when kod like 'oda:%' then oyun.gmo_kanal_ad('oda:' || p.parti_id || ':' || substr(kod, 5)) /*DM_KANAL*/$b$);
select oyun_yonetim.yama('oyun.kanal_hata(text)', $a$  select case /*DM_KANAL*/$a$, $b$  select case /*PARTI_BINASI*/ when kod like 'oda:%' then 'Bu oda şu an kapalı ya da bu buluşmada yerin yok.' /*DM_KANAL*/$b$);
select oyun_yonetim.yama('oyun.canli_sinyal_gorur(text)', $a$ if p_anahtar ~ '^sohbet:og:[0-9]{1,18}$' then$a$, $b$ /*PARTI_BINASI*/ if p_anahtar like 'sohbet:oda:%' then select * into p from oyun.profiller where id = u; return coalesce(oyun.gmo_kanal(p, 'oda:' || split_part(p_anahtar, ':', 4)) = substr(p_anahtar, 8), false); end if;
 if p_anahtar ~ '^sohbet:og:[0-9]{1,18}$' then$b$);
select oyun_yonetim.yama('oyun.mod_kanal_grup(text)', $a$'gr','dernek','dyk')$a$, $b$'gr','dernek','dyk','oda')$b$);
select oyun_yonetim.yama('oyun.mod_kanal_ad(text)', $a$    /*DM_KANAL*/ when 'dernek'$a$, $b$    /*PARTI_BINASI*/ when 'oda' then oyun.gmo_kanal_ad(k)
    /*DM_KANAL*/ when 'dernek'$b$);
select oyun_yonetim.yama('public.mod_sohbet_dizin()', $a$                    /*DM_KANAL*/ union all$a$, $b$                    /*PARTI_BINASI*/ union all select jsonb_build_object('kanal', z.key, 'ad', oyun.mod_kanal_ad(z.key)) || z.value, 6, z.key from jsonb_each(s) z where z.key like 'oda:%'
                    /*DM_KANAL*/ union all$b$);
-- pano: parti afişinde indirim. Devlet panosunda idare payından, işletmeci panosunda yalnız reklam vergisinden düşer; işletmecinin geliri değişmez.
select oyun_yonetim.yama('public.pano_kirala_v2(bigint,text,integer,integer,text,numeric,integer)', $a$    v_vergi := case when v_aday then 0 else round(toplam * a.reklam_vergisi) end;$a$, $b$    v_vergi := case when v_aday then 0 else round(toplam * a.reklam_vergisi) end;
    /*PARTI_BINASI*/ if f.sahip_tur = 'parti' and not v_aday then ind := least(v_vergi, round(toplam * oyun.gmo_pano_indirim(f.sahip_id::bigint))); toplam := toplam - ind; v_vergi := v_vergi - ind; end if;$b$);
select oyun_yonetim.yama('public.pano_kirala_v2(bigint,text,integer,integer,text,numeric,integer)', $a$    toplam := round(gunluk * p_gun * (1 - ind));$a$, $b$    toplam := round(gunluk * p_gun * (1 - ind) * (1 - case when f.sahip_tur = 'parti' then oyun.gmo_pano_indirim(f.sahip_id::bigint) else 0 end)); /*PARTI_BINASI*/$b$);
create or replace function oyun.gmo_pano_indirim(p_parti bigint) returns numeric language sql stable set search_path = '' as $f$ select coalesce((array[0.03, 0.05, 0.08])[oyun.gmo_sev(p_parti, 'medya')], 0) $f$;
create or replace function oyun.gmo_otobus_ucret(p_ucret numeric, p_parti bigint) returns numeric language sql stable set search_path = '' as $f$ select round(p_ucret * (1 - coalesce((array[0.20, 0.35, 0.50])[oyun.gmo_sev(p_parti, 'garaj')], 0))) $f$;
select oyun_yonetim.yama('public.miting_otobus_kaldir(bigint,integer,integer)', $a$  tut := birim * p_adet;$a$, $b$  /*PARTI_BINASI*/ if yetki = 'parti' then birim := oyun.gmo_otobus_ucret(birim, m.parti_id); end if;
  tut := birim * p_adet;$b$);
select oyun_yonetim.yama('public.miting_otobus_bilgi(bigint)', $a$'ucret', oyun.miting_otobus_ucret(i.id, m.il_id))$a$, $b$'ucret', case when yetki = 'parti' then oyun.gmo_otobus_ucret(oyun.miting_otobus_ucret(i.id, m.il_id), m.parti_id) else oyun.miting_otobus_ucret(i.id, m.il_id) end)$b$);
-- inşaat fonu artık hep açık: oda ve ek kat da bu fondan yapılır (bina en büyük kademedeyken fon kapanıyordu)
select oyun_yonetim.yama('public.genel_merkez_bagis(bigint,numeric)', $a$  if not exists (select 1 from oyun.gm_kademe k where k.kademe = oyun.gm_kademe_no(pa.id) + 1) then$a$, $b$  if not oyun.uzaktan_modul_acik('parti_binasi') and not exists (select 1 from oyun.gm_kademe k where k.kademe = oyun.gm_kademe_no(pa.id) + 1) then$b$);
select oyun_yonetim.yama('oyun.m2_gm_uygula(uuid,timestamptz)', $a$  if exists (select 1 from oyun.gm_kademe gk$a$, $b$  if oyun.uzaktan_modul_acik('parti_binasi') or exists (select 1 from oyun.gm_kademe gk$b$);
-- haftalık gider olağan bir ödemedir, MASAK'a şüpheli harcama diye düşmez
select oyun_yonetim.yama('oyun.tg_parti_harcama()', $a$  if new.tutar >= 0 then return new; end if;$a$, $b$  if new.tutar >= 0 or new.aciklama = 'Genel merkez haftalık gideri' then return new; end if;$b$);

/* ================= izinler ================= */
do $g$ declare r text; f regprocedure; begin
  for r in select c.relname from pg_class c where c.relnamespace = 'oyun'::regnamespace and c.relkind = 'r' and c.relname like 'gmo\_%' loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('gm_bina', 'gm_oda', 'gm_defter', 'gm_oda_yap', 'gm_ek_kat', 'gm_el_ver', 'gm_oda_oner', 'gm_hedef', 'gm_cagri', 'gm_sandiga_cagir', 'gm_bulusma_kur', 'gm_bulusma', 'gm_gider_ode') loop
    execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'gmo\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
do $g$ begin if exists (select 1 from pg_namespace where nspname = 'cron') then perform cron.schedule('parti-binasi', '* * * * *', 'select oyun.gmo_tick()'); end if; end $g$;
