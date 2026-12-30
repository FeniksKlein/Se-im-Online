-- 30.12.2026 · HATIRA FOTOĞRAFI: Anıtkabir ziyareti ve Meclis merdiveni (Ercan: "seçim sonrası veya herhangi bir anda meclis önündeki merdivenlerde partili milletvekilleri topluca fotoğraf verebilsin veya vekiller tek tek" · "Olur")
-- Ekran: www/hatira.js (window.ANI). Küçük karakter çizimi: www/karakter.js KRK.az, görseller docs/karakter/az, mekânlar docs/hatira.
-- zz_20261227_karakter_magaza.sql'den SONRA çalışır. Yalnız yeni tablo ve işlevler; var olan hiçbir işlevi değiştirmez.
-- KALICI KURALLAR
--  1) Fotoğrafta yalnız çekim saatinde GELENLER görünür; "geleceğim" demek yetmez. Karakteri olmayan önce oluşturur.
--  2) Anıtkabir ziyaretinin puanı, parası, kıdemi, sıralaması YOKTUR ve olmayacak. Hiçbir göreve ya da ödüle bağlanmaz, satılmaz.
--  3) Özel Defter'e yazılan, moderatör onaylamadan kimseye görünmez.
--  4) Kıyafet, ad ve unvan çekim anında satıra işlenir; sonra değişse de fotoğraf aynı kalır. Hesabı silinen fotoğraftan kendiliğinden çıkar; isteyen kendini çıkarabilir.
-- Açma: update oyun.uzaktan_modul_ayar set acik = true where kod = 'hatira_foto';   (kapalıyken yalnız yöneticiler görür)
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('hatira_foto', 'Anıtkabir ziyareti ve Meclis merdiveni', false, 'Anıtkabir ziyareti, Özel Defter ve Meclis merdiveninde fotoğraf. Kapatılınca düğmeler görünmez, çekilmiş fotoğraflar silinmez.') on conflict (kod) do nothing;
create table if not exists oyun.ani_ayar (id boolean primary key default true check (id), heyet_en_cok int not null default 8, grup_on_dk int not null default 30, anit_on_dk int not null default 5, saygi_sn int not null default 60, tek_gunluk int not null default 3, anit_gunluk int not null default 2, en_gec_gun int not null default 7);
insert into oyun.ani_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.ani_foto (
  id bigint generated always as identity primary key, tur text not null check (tur in ('anit','grup','tek')), durum text not null default 'toplanma' check (durum in ('toplanma','cekildi','iptal')),
  acan uuid references oyun.profiller(id) on delete set null, kurum_tur text check (kurum_tur in ('parti','dernek')), kurum_id bigint, kurum_ad text, kurum_renk text,
  bas timestamptz not null, cek_at timestamptz not null, olusturma timestamptz not null, hatirlat boolean not null default false, gizli boolean not null default false, gizli_neden text);
create unique index if not exists ani_foto_grup_tek on oyun.ani_foto(kurum_id) where tur = 'grup' and durum = 'toplanma';
create index if not exists ani_foto_bekleyen on oyun.ani_foto(cek_at) where durum = 'toplanma';
create index if not exists ani_foto_liste on oyun.ani_foto(tur, id desc) where durum = 'cekildi' and not gizli;
create index if not exists ani_foto_acan on oyun.ani_foto(acan, olusturma desc);
create table if not exists oyun.ani_kisi (
  foto_id bigint not null references oyun.ani_foto(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, durum text not null check (durum in ('davet','geliyor','geldi','red')),
  geldi_at timestamptz, sira int, kod text, ad text, unvan text, primary key (foto_id, user_id));
create index if not exists ani_kisi_kim on oyun.ani_kisi(user_id, foto_id desc);
create table if not exists oyun.ani_defter (
  id bigint generated always as identity primary key, foto_id bigint not null unique references oyun.ani_foto(id) on delete cascade, yazan uuid not null references oyun.profiller(id) on delete cascade, metin text not null, ad text not null, unvan text, kurum_ad text,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','yayinda','red')), zaman timestamptz not null, bakan uuid, karar_at timestamptz, red_neden text);
create index if not exists ani_defter_durum on oyun.ani_defter(durum, id desc);
create index if not exists ani_defter_yazan on oyun.ani_defter(yazan);
create table if not exists oyun.ani_akis (akis_id bigint primary key references oyun.akis(id) on delete cascade, foto_id bigint not null references oyun.ani_foto(id) on delete cascade);
create index if not exists ani_akis_foto on oyun.ani_akis(foto_id);
do $r$ declare r text; begin foreach r in array array['ani_ayar','ani_foto','ani_kisi','ani_defter','ani_akis'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop; end $r$;

-- ---------------------------------------------------------------- yardımcılar
create or replace function oyun.ani_ben() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin if not coalesce(p.yonetici, false) and not oyun.uzaktan_modul_acik('hatira_foto') then raise exception 'Bu bölüm henüz açılmadı.'; end if; perform oyun.krk_acik(); return p; end $f$;
create or replace function oyun.ani_saat(t timestamptz) returns text language sql immutable set search_path = '' as $f$ select to_char(t at time zone 'Europe/Istanbul', 'DD.MM.YYYY') || ' saat ' || to_char(t at time zone 'Europe/Istanbul', 'HH24.MI') $f$;
create or replace function oyun.ani_mod(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$ select coalesce(p.yonetici, false) or exists (select 1 from oyun.moderatorler m where m.user_id = p.id and 'sikayet' = any (m.yetkiler)) $f$;
-- Grup fotoğrafına kim çağırır: genel başkan (vekili), grup başkanı, grup başkanvekili
create or replace function oyun.ani_grup_yetki(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$
  select p_parti is not null and (exists (select 1 from oyun.partiler a where a.id = p_parti and not a.kapali and u in (a.gb, a.gb_vekil)) or oyun.grup_baskani(p_parti) = u
    or exists (select 1 from oyun.makamlar m join oyun.profiller x on x.id = m.user_id where m.user_id = u and m.tur = 'grup_bskv' and m.bit is null and x.parti_id = p_parti)) $f$;
-- Heyet kurabildiğim kurumlar: partim (GB, GBY, grup yönetimi) ve yönettiğim dernekler
create or replace function oyun.ani_kurumlar(p oyun.profiller) returns table (tur text, id bigint, ad text, renk text) language sql stable set search_path = '' as $f$
  select 'parti', a.id, a.ad, a.renk from oyun.partiler a where a.id = p.parti_id and not a.kapali and (oyun.ani_grup_yetki(p.id, a.id) or exists (select 1 from oyun.parti_gby g where g.parti_id = a.id and g.user_id = p.id))
  union all select 'dernek', d.id, d.ad, null from oyun.dernekler d where not d.kapali and (d.baskan = p.id or exists (select 1 from oyun.dernek_uyeler y where y.dernek_id = d.id and y.user_id = p.id and y.rol in ('baskan','yonetim'))) $f$;
create or replace function oyun.ani_sinyal(p_foto bigint) returns void language sql set search_path = '' as $f$ select oyun.canli_sinyal('yayin:ani:' || p_foto) $f$;
-- Fotoğrafın ekrana giden hâli. p_tam: adlar ve unvanlar da (büyük görünüm); değilse yalnız çizim kodları
create or replace function oyun.ani_json(f oyun.ani_foto, p_tam boolean, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', f.id, 'tur', f.tur, 'zaman', f.cek_at, 'kurum', case when f.kurum_ad is not null then jsonb_build_object('tur', f.kurum_tur, 'ad', f.kurum_ad, 'renk', f.kurum_renk) end, 'say', count(k.user_id),
    'kisi', coalesce(jsonb_agg(case when p_tam then jsonb_build_array(k.kod, k.ad, k.unvan, x.kad) else jsonb_build_array(k.kod) end order by k.sira), '[]'::jsonb), 'ad', (array_agg(k.ad order by k.sira))[1], 'unvan', (array_agg(k.unvan order by k.sira))[1])
    || case when p_tam then jsonb_build_object('benim', coalesce(bool_or(k.user_id = u), false), 'acan', f.acan = u, 'gizli', f.gizli) else '{}'::jsonb end
  from oyun.ani_kisi k join oyun.profiller x on x.id = k.user_id where k.foto_id = f.id and k.durum = 'geldi' and k.kod is not null $f$;

-- ---------------------------------------------------------------- çekim: tek yer burası; satır kilidiyle bir kez olur
create or replace function oyun.ani_cek(p_foto bigint) returns void language plpgsql set search_path = '' as $f$
declare f oyun.ani_foto; t timestamptz := oyun.simdi(); n int; az int;
begin
  select * into f from oyun.ani_foto where id = p_foto for update; if f.id is null or f.durum <> 'toplanma' or f.cek_at > t then return; end if;
  -- Arada partiden ayrılan ya da vekilliği biten grup fotoğrafına girmez
  if f.tur = 'grup' then update oyun.ani_kisi k set durum = 'red' where k.foto_id = f.id and k.durum = 'geldi' and not exists (select 1 from oyun.profiller x where x.id = k.user_id and x.parti_id = f.kurum_id and not coalesce(x.yasakli, false) and oyun.mv_gorevde(x.id)); end if;
  update oyun.ani_kisi k set kod = q.kod, ad = q.ad, unvan = q.unvan, sira = q.sira from (
    select z.user_id, g.kod, oyun.gorunen_ad(z.user_id) ad, oyun.unvan(z.user_id) unvan, row_number() over (order by case when f.tur = 'grup' then case when exists (select 1 from oyun.partiler a where a.id = f.kurum_id and a.gb = z.user_id) then 0 when oyun.ani_grup_yetki(z.user_id, f.kurum_id) then 1 when exists (select 1 from oyun.parti_gby b where b.parti_id = f.kurum_id and b.user_id = z.user_id) then 2 else 3 end else case when z.user_id = f.acan then 0 else 1 end end, z.geldi_at, z.user_id) sira
      from oyun.ani_kisi z join oyun.krk_giyim g on g.user_id = z.user_id where z.foto_id = f.id and z.durum = 'geldi') q where k.foto_id = f.id and k.user_id = q.user_id;
  get diagnostics n = row_count; az := case when f.tur = 'grup' then 2 else 1 end;
  if n < az then
    update oyun.ani_foto set durum = 'iptal' where id = f.id;
    if f.acan is not null and f.kurum_ad is not null then perform oyun.bildir(f.acan, case when f.tur = 'grup' then 'Meclis merdiveninde fotoğraf çekilemedi: saatinde yeterli milletvekili gelmedi. İstediğin zaman yeniden çağırabilirsin.' else 'Anıtkabir ziyareti yapılamadı: saatinde heyetten kimse gelmedi. İstediğin zaman yeniden kurabilirsin.' end, t); end if;
  else
    update oyun.ani_foto set durum = 'cekildi' where id = f.id;
    if n > 1 then insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, case when f.tur = 'grup' then format('Meclis merdiveninde %s milletvekilinin fotoğrafı çekildi. Meclis › Meclis merdiveni bölümünden bak.', n) else 'Anıtkabir ziyaretinin hatıra fotoğrafı hazır. Meydan › Anıtkabir bölümünden bak.' end from oyun.ani_kisi k where k.foto_id = f.id and k.durum = 'geldi'; end if;
  end if;
  perform oyun.ani_sinyal(f.id);
end $f$;
create or replace function oyun.ani_tick() returns void language plpgsql set search_path = '' as $f$
declare r record; t timestamptz := oyun.simdi(); a oyun.ani_ayar;
begin
  select * into a from oyun.ani_ayar where id;
  -- Merdiven ve Anıtkabir açılınca bir kez hatırlatma
  for r in select * from oyun.ani_foto f where f.durum = 'toplanma' and not f.hatirlat and f.bas <= t + make_interval(mins => case when f.tur = 'grup' then a.grup_on_dk else a.anit_on_dk end) order by f.bas limit 20 loop
    begin
      update oyun.ani_foto set hatirlat = true where id = r.id;
      if r.tur = 'grup' then insert into oyun.bildirimler(user_id, zaman, metin) select x.id, t, format('Merdiven açıldı. Grup fotoğrafı saat %s''de çekilecek, yalnız gelenler görünür. Meclis › Meclis merdiveni bölümünden yerini al.', to_char(r.bas at time zone 'Europe/Istanbul', 'HH24.MI'))
        from oyun.makamlar m join oyun.profiller x on x.id = m.user_id where m.tur = 'mv' and m.bit is null and x.parti_id = r.kurum_id and not coalesce(x.yasakli, false) and not exists (select 1 from oyun.ani_kisi k where k.foto_id = r.id and k.user_id = x.id and k.durum in ('geldi','red'));
      else insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, format('Anıtkabir ziyareti saat %s''de başlıyor. Meydan › Anıtkabir bölümünden heyete katıl.', to_char(r.bas at time zone 'Europe/Istanbul', 'HH24.MI')) from oyun.ani_kisi k where k.foto_id = r.id and k.durum = 'geliyor'; end if;
    exception when others then raise warning 'ani hatırlatma %: %', r.id, sqlerrm; end;
  end loop;
  for r in select id from oyun.ani_foto f where f.durum = 'toplanma' and f.cek_at <= t - interval '3 seconds' order by f.cek_at limit 40 loop begin perform oyun.ani_cek(r.id); exception when others then raise warning 'ani çekim %: %', r.id, sqlerrm; end; end loop;
end $f$;

-- ---------------------------------------------------------------- bekleyen toplanma: iki mekânda ortak
create or replace function oyun.ani_bekleyen_json(f oyun.ani_foto, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', f.id, 'tur', f.tur, 'durum', f.durum, 'bas', f.bas, 'kalan', round(extract(epoch from f.bas - oyun.simdi())), 'cek', round(extract(epoch from f.cek_at - oyun.simdi())), 'acilis', round(extract(epoch from f.bas - oyun.simdi())) - 60 * case when f.tur = 'grup' then a.grup_on_dk else a.anit_on_dk end,
    'kurum', case when f.kurum_ad is not null then jsonb_build_object('tur', f.kurum_tur, 'ad', f.kurum_ad, 'renk', f.kurum_renk) end, 'acan', f.acan = u, 'kim', oyun.gorunen_ad(f.acan), 'ben', (select k.durum from oyun.ani_kisi k where k.foto_id = f.id and k.user_id = u),
    'geldi', (select count(*) from oyun.ani_kisi k where k.foto_id = f.id and k.durum = 'geldi'), 'geliyor', (select count(*) from oyun.ani_kisi k where k.foto_id = f.id and k.durum in ('geliyor','geldi')),
    'toplam', case when f.tur = 'grup' then (select count(*) from oyun.makamlar m join oyun.profiller x on x.id = m.user_id where m.tur = 'mv' and m.bit is null and x.parti_id = f.kurum_id) else (select count(*) from oyun.ani_kisi k where k.foto_id = f.id and k.durum <> 'red') end,
    'kisi', coalesce((select jsonb_agg(jsonb_build_object('kad', x.kad, 'ad', oyun.gorunen_ad(x.id), 'd', q.durum) order by q.o, q.geldi_at) from (select k.*, case k.durum when 'geldi' then 0 when 'geliyor' then 1 when 'davet' then 2 else 3 end o from oyun.ani_kisi k where k.foto_id = f.id and (f.tur = 'anit' or k.durum in ('geldi','geliyor')) order by 9, k.geldi_at limit 8) q join oyun.profiller x on x.id = q.user_id), '[]'::jsonb))
  from oyun.ani_ayar a where a.id $f$;
create or replace function public.ani_oda(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto;
begin
  select * into f from oyun.ani_foto where id = p_foto; if f.id is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  if f.durum = 'toplanma' and f.cek_at <= oyun.simdi() then perform oyun.ani_cek(f.id); select * into f from oyun.ani_foto where id = p_foto; end if;
  if f.durum = 'cekildi' then
    if f.gizli and not oyun.ani_mod(p) then raise exception 'Bu fotoğraf yayından kaldırıldı.'; end if;
    return oyun.ani_json(f, true, p.id) || jsonb_build_object('durum', 'cekildi', 'mod', oyun.ani_mod(p), 'defter', (select case when f.tur <> 'anit' or f.acan is distinct from p.id then null when d.id is null then case when f.cek_at > oyun.simdi() - interval '24 hours' then 'yaz' end else d.durum end from (select 1) z left join oyun.ani_defter d on d.foto_id = f.id));
  end if;
  if f.tur = 'grup' and p.parti_id is distinct from f.kurum_id and not coalesce(p.yonetici, false) or f.tur <> 'grup' and not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id) then raise exception 'Bu davet sana gelmedi.'; end if;
  return oyun.ani_bekleyen_json(f, p.id);
end $f$;
create or replace function public.ani_gel(p_foto bigint, p_katil boolean default true) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto; t timestamptz := oyun.simdi(); a oyun.ani_ayar; d text; k oyun.krk;
begin
  select * into a from oyun.ani_ayar where id; select * into f from oyun.ani_foto where id = p_foto for share;
  if f.id is null or f.durum <> 'toplanma' or f.cek_at <= t then raise exception 'Bu fotoğraf çekildi ya da iptal edildi.'; end if;
  if f.tur = 'grup' then if p.parti_id is distinct from f.kurum_id or not oyun.mv_gorevde(p.id) then raise exception 'Bu fotoğrafa yalnız partinin milletvekilleri katılır.'; end if;
  elsif not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id) then raise exception 'Bu davet sana gelmedi.'; end if;
  if not coalesce(p_katil, true) then
    if f.acan = p.id and f.tur = 'anit' then raise exception 'Heyeti sen kurdun. Gelemeyeceksen ziyareti iptal et.'; end if; d := 'red';
  else k := oyun.krk_zorunlu(p.id); d := case when f.bas - make_interval(mins => case when f.tur = 'grup' then a.grup_on_dk else a.anit_on_dk end) <= t then 'geldi' else 'geliyor' end; end if;
  insert into oyun.ani_kisi as z (foto_id, user_id, durum, geldi_at) values (f.id, p.id, d, case when d = 'geldi' then t end) on conflict (foto_id, user_id) do update set durum = excluded.durum, geldi_at = case when excluded.durum = 'geldi' then coalesce(z.geldi_at, excluded.geldi_at) end where z.durum is distinct from excluded.durum;
  perform oyun.ani_sinyal(f.id); return oyun.ani_bekleyen_json(f, p.id);
end $f$;
create or replace function public.ani_iptal(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto; t timestamptz := oyun.simdi();
begin
  update oyun.ani_foto set durum = 'iptal' where id = p_foto and acan = p.id and durum = 'toplanma' and cek_at > t returning * into f; if f.id is null then raise exception 'Bu fotoğraf artık iptal edilemez.'; end if;
  insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, case when f.tur = 'grup' then format('%s tarihindeki grup fotoğrafı iptal edildi. Meclis › Meclis merdiveni', oyun.ani_saat(f.bas)) else format('%s tarihindeki Anıtkabir ziyareti iptal edildi. Meydan › Anıtkabir', oyun.ani_saat(f.bas)) end from oyun.ani_kisi k where k.foto_id = f.id and k.durum in ('geliyor','geldi','davet') and k.user_id <> p.id;
  perform oyun.ani_sinyal(f.id); return jsonb_build_object('tamam', true);
end $f$;

-- ---------------------------------------------------------------- ANITKABİR
create or replace function public.ani_anit() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); t timestamptz := oyun.simdi(); a oyun.ani_ayar;
begin
  select * into a from oyun.ani_ayar where id;
  return jsonb_build_object('karakter', exists (select 1 from oyun.krk where user_id = p.id), 'en_cok', a.heyet_en_cok, 'saygi', a.saygi_sn, 'mod', oyun.ani_mod(p),
    'kurum', coalesce((select jsonb_agg(jsonb_build_object('tur', q.tur, 'id', q.id, 'ad', q.ad, 'renk', q.renk)) from oyun.ani_kurumlar(p) q), '[]'::jsonb),
    'hak', greatest(0, a.anit_gunluk - (select count(*) from oyun.ani_foto f where f.tur = 'anit' and f.acan = p.id and f.durum <> 'iptal' and f.olusturma > t - interval '24 hours')),
    'bekleyen', coalesce((select jsonb_agg(oyun.ani_bekleyen_json(f, p.id) order by f.bas) from oyun.ani_foto f join oyun.ani_kisi k on k.foto_id = f.id and k.user_id = p.id and k.durum <> 'red' where f.tur = 'anit' and f.durum = 'toplanma' and f.cek_at > t), '[]'::jsonb),
    'yazilacak', (select f.id from oyun.ani_foto f where f.tur = 'anit' and f.acan = p.id and f.durum = 'cekildi' and not f.gizli and f.cek_at > t - interval '24 hours' and not exists (select 1 from oyun.ani_defter d where d.foto_id = f.id) order by f.id desc limit 1),
    'defter', (select count(*) from oyun.ani_defter where durum = 'yayinda'), 'onay', case when oyun.ani_mod(p) then (select count(*) from oyun.ani_defter where durum = 'bekliyor') end,
    'son', coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select * from oyun.ani_foto f where f.tur = 'anit' and f.durum = 'cekildi' and not f.gizli order by f.id desc limit 6) q), '[]'::jsonb));
end $f$;
-- Heyete çağrılabilecekler: parti yönetimi ya da dernek yönetimi (arama ayrıca oyuncu_arama ile yapılır)
create or replace function public.ani_heyet_oneri(p_tur text, p_id bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben();
begin
  if not exists (select 1 from oyun.ani_kurumlar(p) q where q.tur = p_tur and q.id = p_id) then raise exception 'Bu kurum adına heyet kuramazsın.'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('kad', x.kad, 'ad', oyun.gorunen_ad(x.id), 'unvan', oyun.unvan(x.id)) order by q.o, x.son_gorulme desc) from (
    select u, min(o) o from (select a.gb u, 0 o from oyun.partiler a where p_tur = 'parti' and a.id = p_id union all select g.user_id, 1 from oyun.parti_gby g where p_tur = 'parti' and g.parti_id = p_id union all select m.user_id, 2 from oyun.makamlar m join oyun.profiller z on z.id = m.user_id and z.parti_id = p_id where p_tur = 'parti' and m.tur in ('grup_bskv','bakan') and m.bit is null
      union all select d.baskan, 0 from oyun.dernekler d where p_tur = 'dernek' and d.id = p_id union all select y.user_id, 1 from oyun.dernek_uyeler y where p_tur = 'dernek' and y.dernek_id = p_id and y.rol = 'yonetim') s where u is not null and u <> p.id group by u limit 30) q join oyun.profiller x on x.id = q.u and not coalesce(x.yasakli, false)), '[]'::jsonb);
end $f$;
create or replace function public.ani_anit_basla(p_bas timestamptz default null, p_tur text default null, p_id bigint default null, p_kadlar text[] default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); t timestamptz := oyun.simdi(); a oyun.ani_ayar; k oyun.krk := oyun.krk_zorunlu(p.id); r record; v_id bigint; b timestamptz; l uuid[];
begin
  select * into a from oyun.ani_ayar where id; perform pg_advisory_xact_lock(hashtextextended('ani:' || p.id, 0));
  if exists (select 1 from oyun.ani_foto f where f.tur = 'anit' and f.acan = p.id and f.durum = 'toplanma' and f.cek_at > t) then raise exception 'Bekleyen bir ziyaretin var. Önce onu tamamla ya da iptal et.'; end if;
  if (select count(*) from oyun.ani_foto f where f.tur = 'anit' and f.acan = p.id and f.durum <> 'iptal' and f.olusturma > t - interval '24 hours') >= a.anit_gunluk then raise exception 'Bugünkü ziyaret hakkın doldu. Yarın yeniden gelebilirsin.'; end if;
  if p_tur is null then
    insert into oyun.ani_foto(tur, acan, bas, cek_at, olusturma, hatirlat) values ('anit', p.id, t, t + make_interval(secs => a.saygi_sn), t, true) returning id into v_id;
    insert into oyun.ani_kisi(foto_id, user_id, durum, geldi_at) values (v_id, p.id, 'geldi', t);
  else
    select * into r from oyun.ani_kurumlar(p) q where q.tur = p_tur and q.id = p_id; if r.id is null then raise exception 'Bu kurum adına heyet kuramazsın.'; end if;
    b := date_trunc('minute', p_bas); if b is null or b < t + interval '3 minutes' then raise exception 'Ziyaret en erken 5 dakika sonraya konabilir.'; end if; if b > t + make_interval(days => a.en_gec_gun) then raise exception 'Ziyaret en geç % gün sonraya konabilir.', a.en_gec_gun; end if;
    select array_agg(distinct x.id) into l from oyun.profiller x where lower(x.kad) = any (select lower(z) from unnest(coalesce(p_kadlar, '{}')) z) and x.id <> p.id and not coalesce(x.yasakli, false) and not oyun.engelli(x.id, p.id) and not oyun.engelli(p.id, x.id);
    if coalesce(cardinality(l), 0) = 0 then raise exception 'Heyete en az bir kişi çağır.'; end if; if cardinality(l) > a.heyet_en_cok - 1 then raise exception 'Heyet en çok % kişi olabilir.', a.heyet_en_cok; end if;
    insert into oyun.ani_foto(tur, acan, kurum_tur, kurum_id, kurum_ad, kurum_renk, bas, cek_at, olusturma, hatirlat) values ('anit', p.id, r.tur, r.id, r.ad, r.renk, b, b + make_interval(secs => a.saygi_sn), t, b <= t + make_interval(mins => a.anit_on_dk + 1)) returning id into v_id;
    insert into oyun.ani_kisi(foto_id, user_id, durum) select v_id, u, case when u = p.id then 'geliyor' else 'davet' end from unnest(l || p.id) u;
    insert into oyun.bildirimler(user_id, zaman, metin) select u, t, format('%s seni %s heyetiyle Anıtkabir ziyaretine davet etti: %s. Meydan › Anıtkabir bölümünden yanıtla.', oyun.gorunen_ad(p.id), r.ad, oyun.ani_saat(b)) from unnest(l) u;
  end if;
  return oyun.ani_bekleyen_json((select f from oyun.ani_foto f where f.id = v_id), p.id);
end $f$;
-- ÖZEL DEFTER
create or replace function public.ani_defter_yaz(p_foto bigint, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto; t timestamptz := oyun.simdi(); m text; n int;
begin
  select * into f from oyun.ani_foto where id = p_foto and tur = 'anit' and acan = p.id and durum = 'cekildi' and not gizli; if f.id is null then raise exception 'Deftere ziyaretten sonra, heyetin başkanı yazar.'; end if;
  if f.cek_at < t - interval '24 hours' then raise exception 'Deftere ziyaretten sonraki 24 saat içinde yazılır.'; end if;
  if p.susturma_bitis > t or p.adliye_susturma_bitis > t then raise exception 'Susturman bitene kadar deftere yazamazsın.'; end if;
  m := btrim(regexp_replace(regexp_replace(coalesce(p_metin, ''), '[ \t\r\f\v]+', ' ', 'g'), '\s*\n\s*', E'\n', 'g'), E' \n'); if m ~ '(\n.*){7}' then m := regexp_replace(m, '\s+', ' ', 'g'); end if; if char_length(m) < 20 then raise exception 'En az bir cümle yaz.'; end if; if char_length(m) > 400 then raise exception 'Deftere en çok 400 karakter yazılır.'; end if;
  m := oyun.po_yazi(m, 400, false); if oyun.baglanti_var(m) then raise exception 'Deftere bağlantı yazılmaz.'; end if;
  insert into oyun.ani_defter(foto_id, yazan, metin, ad, unvan, kurum_ad, zaman) values (f.id, p.id, m, oyun.gorunen_ad(p.id), oyun.unvan(p.id), f.kurum_ad, t) on conflict (foto_id) do nothing; get diagnostics n = row_count;
  if n = 0 then raise exception 'Bu ziyaret için deftere zaten yazdın.'; end if; return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.ani_defter(p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben();
begin return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'metin', q.metin, 'ad', q.ad, 'unvan', q.unvan, 'kurum', q.kurum_ad, 'zaman', q.zaman, 'foto', q.foto_id) order by q.id desc) from (select * from oyun.ani_defter d where d.durum = 'yayinda' and (p_once is null or d.id < p_once) order by d.id desc limit 20) q), '[]'::jsonb); end $f$;
create or replace function public.ani_defter_bekleyen() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet');
begin return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'metin', q.metin, 'ad', q.ad, 'unvan', q.unvan, 'kurum', q.kurum_ad, 'zaman', q.zaman) order by q.id) from (select * from oyun.ani_defter d where d.durum = 'bekliyor' and (d.yazan <> p.id or p.yonetici) order by d.id limit 40) q), '[]'::jsonb); end $f$;
create or replace function public.ani_defter_karar(p_id bigint, p_onay boolean, p_neden text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); d oyun.ani_defter; t timestamptz := oyun.simdi(); g text := btrim(coalesce(p_neden, ''));
begin
  if p_onay is null then raise exception 'Kararını seç.'; end if; if not p_onay and char_length(g) not between 5 and 200 then raise exception 'Nedenini yaz (5-200 karakter, yazan kişi görür).'; end if;
  select * into d from oyun.ani_defter where id = p_id for update; if d.id is null then raise exception 'Yazı bulunamadı.'; end if; if d.yazan = p.id and not coalesce(p.yonetici, false) then raise exception 'Kendi yazına karar veremezsin.'; end if;
  if d.durum = 'red' or (d.durum = 'yayinda' and p_onay) then raise exception 'Bu yazıya zaten karar verilmiş.'; end if;
  update oyun.ani_defter set durum = case when p_onay then 'yayinda' else 'red' end, bakan = p.id, karar_at = t, red_neden = case when p_onay then null else g end where id = d.id;
  perform oyun.bildir(d.yazan, case when p_onay then 'Yazın Anıtkabir Özel Defteri''ne işlendi. Meydan › Anıtkabir bölümünden okuyabilirsin.' else format('Anıtkabir Özel Defteri''ne yazdığın yazı işlenmedi. Sebep: %s Meydan › Anıtkabir', g) end, t);
  perform oyun.mod_log(p, case when p_onay then 'defter_onay' else 'defter_red' end, oyun.kad(d.yazan), left(d.metin, 200)); return jsonb_build_object('tamam', true);
end $f$;

-- ---------------------------------------------------------------- MECLİS MERDİVENİ
create or replace function public.ani_merdiven() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); t timestamptz := oyun.simdi(); a oyun.ani_ayar; f oyun.ani_foto; mv boolean := oyun.mv_gorevde(p.id);
begin
  select * into a from oyun.ani_ayar where id; if p.parti_id is not null then select * into f from oyun.ani_foto z where z.tur = 'grup' and z.kurum_id = p.parti_id and z.durum = 'toplanma' and z.cek_at > t; end if;
  return jsonb_build_object('karakter', exists (select 1 from oyun.krk where user_id = p.id), 'mv', mv, 'parti', oyun.parti_json(p.parti_id), 'on_dk', a.grup_on_dk,
    'cagirir', oyun.ani_grup_yetki(p.id, p.parti_id), 'bugun', p.parti_id is not null and exists (select 1 from oyun.ani_foto z where z.tur = 'grup' and z.kurum_id = p.parti_id and z.durum = 'cekildi' and z.cek_at > t - interval '20 hours'),
    'cagri', case when f.id is not null then oyun.ani_bekleyen_json(f, p.id) end, 'tek', case when mv then greatest(0, a.tek_gunluk - (select count(*) from oyun.ani_foto z where z.tur = 'tek' and z.acan = p.id and z.olusturma > t - interval '24 hours')) else 0 end,
    'grup', coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select * from oyun.ani_foto z where z.tur = 'grup' and z.durum = 'cekildi' and not z.gizli order by z.id desc limit 8) q), '[]'::jsonb),
    'tekler', coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select * from oyun.ani_foto z where z.tur = 'tek' and z.durum = 'cekildi' and not z.gizli order by z.id desc limit 12) q), '[]'::jsonb));
end $f$;
create or replace function public.ani_grup_cagir(p_bas timestamptz) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); t timestamptz := oyun.simdi(); a oyun.ani_ayar; b timestamptz := date_trunc('minute', p_bas); v_id bigint; pa oyun.partiler;
begin
  select * into a from oyun.ani_ayar where id; if not oyun.ani_grup_yetki(p.id, p.parti_id) then raise exception 'Milletvekillerini genel başkan, grup başkanı ya da grup başkanvekili çağırır.'; end if;
  if b is null or b < t + interval '9 minutes' then raise exception 'Çekim en erken 10 dakika sonraya konabilir.'; end if; if b > t + make_interval(days => a.en_gec_gun) then raise exception 'Çekim en geç % gün sonraya konabilir.', a.en_gec_gun; end if;
  select * into pa from oyun.partiler where id = p.parti_id for update;
  if exists (select 1 from oyun.ani_foto z where z.tur = 'grup' and z.kurum_id = pa.id and z.durum = 'toplanma') then raise exception 'Partinin bekleyen bir çekimi var.'; end if;
  if exists (select 1 from oyun.ani_foto z where z.tur = 'grup' and z.kurum_id = pa.id and z.durum = 'cekildi' and z.cek_at > t - interval '20 hours') then raise exception 'Bugünkü grup fotoğrafı çekildi. Yarın yeniden çağırabilirsin.'; end if;
  if (select count(*) from oyun.ani_foto z where z.tur = 'grup' and z.kurum_id = pa.id and z.olusturma > t - interval '24 hours') >= 3 then raise exception 'Bir günde en çok 3 çağrı yapılır.'; end if;
  if (select count(*) from oyun.makamlar m join oyun.profiller x on x.id = m.user_id where m.tur = 'mv' and m.bit is null and x.parti_id = pa.id) < 2 then raise exception 'Grup fotoğrafı için partinin en az iki milletvekili olmalı.'; end if;
  insert into oyun.ani_foto(tur, acan, kurum_tur, kurum_id, kurum_ad, kurum_renk, bas, cek_at, olusturma, hatirlat) values ('grup', p.id, 'parti', pa.id, pa.ad, pa.renk, b, b, t, b <= t + make_interval(mins => a.grup_on_dk + 5)) returning id into v_id;
  insert into oyun.bildirimler(user_id, zaman, metin) select x.id, t, format('%s bütün milletvekillerini Meclis merdiveninde grup fotoğrafına çağırıyor: %s. Meclis › Meclis merdiveni bölümünden yerini al.', oyun.gorunen_ad(p.id), oyun.ani_saat(b)) from oyun.makamlar m join oyun.profiller x on x.id = m.user_id where m.tur = 'mv' and m.bit is null and x.parti_id = pa.id and not coalesce(x.yasakli, false) and x.id <> p.id;
  return oyun.ani_bekleyen_json((select f from oyun.ani_foto f where f.id = v_id), p.id);
end $f$;
create or replace function public.ani_tek() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); t timestamptz := oyun.simdi(); a oyun.ani_ayar; k oyun.krk := oyun.krk_zorunlu(p.id); v_id bigint; pa oyun.partiler;
begin
  select * into a from oyun.ani_ayar where id; if not oyun.mv_gorevde(p.id) then raise exception 'Meclis merdiveninde milletvekilleri fotoğraf verir.'; end if; perform pg_advisory_xact_lock(hashtextextended('ani:' || p.id, 0));
  if (select count(*) from oyun.ani_foto z where z.tur = 'tek' and z.acan = p.id and z.olusturma > t - interval '24 hours') >= a.tek_gunluk then raise exception 'Bir günde en çok % fotoğraf çektirebilirsin.', a.tek_gunluk; end if;
  select * into pa from oyun.partiler where id = p.parti_id;
  insert into oyun.ani_foto(tur, durum, acan, kurum_tur, kurum_id, kurum_ad, kurum_renk, bas, cek_at, olusturma, hatirlat) values ('tek', 'cekildi', p.id, case when pa.id is not null then 'parti' end, pa.id, pa.ad, pa.renk, t, t, t, true) returning id into v_id;
  insert into oyun.ani_kisi(foto_id, user_id, durum, geldi_at, sira, kod, ad, unvan) select v_id, p.id, 'geldi', t, 1, g.kod, oyun.gorunen_ad(p.id), oyun.unvan(p.id) from oyun.krk_giyim g where g.user_id = p.id;
  return public.ani_oda(v_id);
end $f$;

-- ---------------------------------------------------------------- liste, albüm, paylaşma, kaldırma
create or replace function public.ani_liste(p_tur text, p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); begin return coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select * from oyun.ani_foto f where f.tur = p_tur and f.durum = 'cekildi' and not f.gizli and (p_once is null or f.id < p_once) order by f.id desc limit 12) q), '[]'::jsonb); end $f$;
create or replace function public.ani_album(p_kad text, p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); h oyun.profiller := oyun.profil_bul(p_kad);
begin return coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select f.* from oyun.ani_kisi k join oyun.ani_foto f on f.id = k.foto_id and f.durum = 'cekildi' and not f.gizli where k.user_id = h.id and k.durum = 'geldi' and not coalesce(h.yasakli, false) and (p_once is null or f.id < p_once) order by k.foto_id desc limit 12) q), '[]'::jsonb); end $f$;
create or replace function public.ani_cik(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto;
begin
  select * into f from oyun.ani_foto where id = p_foto and durum = 'cekildi' for update; if f.id is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  delete from oyun.ani_kisi where foto_id = f.id and user_id = p.id; if not found then raise exception 'Bu fotoğrafta yoksun.'; end if;
  if not exists (select 1 from oyun.ani_kisi where foto_id = f.id and durum = 'geldi') then update oyun.ani_foto set gizli = true, gizli_neden = 'Fotoğrafta kimse kalmadı' where id = f.id; end if; return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.ani_paylas(p_foto bigint, p_metin text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto; b text; m text := btrim(coalesce(p_metin, '')); r jsonb;
begin
  select * into f from oyun.ani_foto where id = p_foto and durum = 'cekildi' and not gizli; if f.id is null or not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id and durum = 'geldi') then raise exception 'Yalnız içinde olduğun fotoğrafı paylaşabilirsin.'; end if;
  if char_length(m) > 400 then raise exception 'Yazın en çok 400 karakter olabilir.'; end if;
  b := case f.tur when 'grup' then f.kurum_ad || ' Meclis Grubu, Meclis merdiveninde' when 'tek' then 'Meclis merdiveninde' else coalesce(f.kurum_ad || ' heyeti', 'Ziyaretim,') || ' Anıtkabir''de' end || ' (' || to_char(f.cek_at at time zone 'Europe/Istanbul', 'DD.MM.YYYY') || ')';
  r := public.akis_yaz('📷 ' || b || case when m <> '' then E'\n' || m else '' end); insert into oyun.ani_akis(akis_id, foto_id) values ((r ->> 'id')::bigint, f.id); return r;
end $f$;
-- Kürsü'de ekrandaki 📷 işaretli paylaşımların fotoğrafı (toplu sorulur; işaretsiz paylaşımlar için hiç sorulmaz)
create or replace function public.ani_ekler(p_ids bigint[]) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); begin return coalesce((select jsonb_object_agg(a.akis_id, oyun.ani_json(f, false, p.id)) from oyun.ani_akis a join oyun.ani_foto f on f.id = a.foto_id and not f.gizli where a.akis_id = any (p_ids[1:40])), '{}'::jsonb); end $f$;
create or replace function public.ani_mod_kaldir(p_foto bigint, p_gerekce text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); f oyun.ani_foto; g text := btrim(coalesce(p_gerekce, '')); t timestamptz := oyun.simdi();
begin
  if char_length(g) not between 10 and 300 then raise exception 'Gerekçe 10-300 karakter olmalı (fotoğrafı açan görür).'; end if;
  update oyun.ani_foto set gizli = true, gizli_neden = g where id = p_foto and durum = 'cekildi' and not gizli returning * into f; if f.id is null then raise exception 'Fotoğraf bulunamadı ya da zaten kaldırılmış.'; end if;
  if f.acan is not null then perform oyun.bildir(f.acan, format('Bir hatıra fotoğrafın yayından kaldırıldı. Sebep: %s İtiraz için Yönetime Yaz''ı kullan.', g), t); end if;
  perform oyun.mod_log(p, 'hatira_foto_kaldir', oyun.kad(f.acan), format('#%s · %s', f.id, left(g, 200))); return jsonb_build_object('tamam', true);
end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('hatira_foto', 'select oyun.ani_tick()', 1, 0, 155, true) on conflict (adim) do update set komut = excluded.komut;
do $r$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname ~ '^ani_' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^ani_' loop execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated', r); end loop; end $r$;
