-- 30.12.2026 · BULUŞMA FOTOĞRAFLARI KÜRSÜ'DE (Ercan: "Oyun içinde makam ziyareti vs gibi durumlar, görseller, buluşmalar, ziyaretler foto olarak kürsüde paylaşılabilsin")
-- Makam ziyareti (krk_foto), randevu ve heyet görüşmesi, planlı ziyaret (gorusme), devir teslim töreni (dt_toren) → hatıra fotoğrafı (ani_foto) → Kürsü.
-- Ekran: www/hatira.js (çizim, paylaşma), www/randevu.js (görüşme odası), www/karakter_ekran.js (makam), www/devir_teslim.js. Mekânlar docs/hatira/carsi, salon.
-- zz_20261230_hatira_foto.sql, karakter_magaza, gorusme ve devir_teslim'den SONRA çalışır; hatira_foto yeniden çalışırsa bu dosya da ardından çalıştırılmalı (ani_json, ani_oda, ani_album, ani_cik, ani_paylas, ani_ekler burada genişler).
-- KALICI KURALLAR
--  1) Bir buluşmanın fotoğrafı iki taraf da isterse çekilir: makam ziyaretinde istek + kabul, görüşmede istek + kabul. Açık ziyarette ev sahibi çeker, yalnız söz alan konuklar görünür.
--  2) Görüşme fotoğrafı Kürsü'de paylaşılana kadar yalnız içindekiler görür. Konuşulanlar ve konu paylaşıma yazılmaz.
--  3) Fotoğraftaki kişi kendini çıkarırsa iki kişilik fotoğraf Kürsü'den tamamen kalkar ve yeniden paylaşılamaz.
--  4) Fotoğrafın parası, kıdemi, oyu, puanı YOKTUR. Bir kişi aynı fotoğrafı bir kez paylaşır.
-- Açma: update oyun.uzaktan_modul_ayar set acik = true where kod = 'bulusma_foto';   (kapalıyken yalnız yöneticiler görür; kapatınca Kürsü'deki bu fotoğraflar da görünmez, silinmez)
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('bulusma_foto', 'Buluşma fotoğrafları Kürsü''de', false, 'Makam ziyareti, görüşme, planlı ziyaret ve devir teslim fotoğrafları Kürsü''de paylaşılır. Kapatılınca düğmeler ve bu fotoğraflar görünmez, hiçbir şey silinmez.') on conflict (kod) do nothing;
alter table oyun.ani_foto add column if not exists kaynak_id bigint, add column if not exists ek jsonb;
alter table oyun.ani_foto drop constraint if exists ani_foto_tur_check;
alter table oyun.ani_foto add constraint ani_foto_tur_check check (tur in ('anit','grup','tek','makam','gorusme','ziyaret','devir'));
create unique index if not exists ani_foto_kaynak on oyun.ani_foto(tur, kaynak_id) where kaynak_id is not null;
create table if not exists oyun.ani_cekim (gorusme_id bigint primary key references oyun.gorusme(id) on delete cascade, isteyen uuid not null references oyun.profiller(id) on delete cascade, durum text not null default 'bekliyor' check (durum in ('bekliyor','red')), red_say int not null default 0, zaman timestamptz not null);
create index if not exists ani_cekim_isteyen on oyun.ani_cekim(isteyen);
alter table oyun.ani_cekim enable row level security; revoke all on oyun.ani_cekim from public, anon, authenticated;

-- ---------------------------------------------------------------- yardımcılar
create or replace function oyun.ani_bulusma(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$ select coalesce(p.yonetici, false) or oyun.uzaktan_modul_acik('bulusma_foto') $f$;
create or replace function oyun.ani_bul_ben() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); begin if not oyun.ani_bulusma(p) then raise exception 'Bu bölüm henüz açılmadı.'; end if; return p; end $f$;
-- 'ek': çizim için mekân bilgisi (oda, başlık). Devir teslimde karakteri olmayan siluetle durur (kod boş), harfi için ad da gider.
create or replace function oyun.ani_json(f oyun.ani_foto, p_tam boolean, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', f.id, 'tur', f.tur, 'zaman', f.cek_at, 'kurum', case when f.kurum_ad is not null then jsonb_build_object('tur', f.kurum_tur, 'ad', f.kurum_ad, 'renk', f.kurum_renk) end, 'say', count(k.user_id),
    'kisi', coalesce(jsonb_agg(case when p_tam then jsonb_build_array(k.kod, k.ad, k.unvan, x.kad) when f.tur = 'devir' then jsonb_build_array(k.kod, k.ad) else jsonb_build_array(k.kod) end order by k.sira), '[]'::jsonb), 'ad', (array_agg(k.ad order by k.sira))[1], 'unvan', (array_agg(k.unvan order by k.sira))[1])
    || case when f.ek is not null then jsonb_build_object('ek', f.ek) else '{}'::jsonb end
    || case when p_tam then jsonb_build_object('benim', coalesce(bool_or(k.user_id = u), false), 'acan', f.acan = u, 'gizli', f.gizli,
         'paylastim', f.kaynak_id is not null and exists (select 1 from oyun.ani_akis z join oyun.akis a on a.id = z.akis_id where z.foto_id = f.id and a.user_id = u and not a.gizli)) else '{}'::jsonb end
  from oyun.ani_kisi k join oyun.profiller x on x.id = k.user_id where k.foto_id = f.id and k.durum = 'geldi' and k.kod is not null $f$;
create or replace function oyun.ani_yeni(p_tur text, p_kaynak bigint, p_acan uuid, p_zaman timestamptz, p_ek jsonb) returns bigint language plpgsql set search_path = '' as $f$
declare v bigint; begin
  insert into oyun.ani_foto(tur, durum, acan, bas, cek_at, olusturma, hatirlat, kaynak_id, ek) values (p_tur, 'cekildi', p_acan, p_zaman, p_zaman, oyun.simdi(), true, p_kaynak, p_ek) on conflict (tur, kaynak_id) where kaynak_id is not null do nothing returning id into v; return v; end $f$;
-- Kaynağın fotoğrafı daha önce açıldıysa numarası; kaldırıldıysa hata
create or replace function oyun.ani_kaynak(p_tur text, p_kaynak bigint) returns bigint language plpgsql stable set search_path = '' as $f$
declare f oyun.ani_foto; begin
  select * into f from oyun.ani_foto where tur = p_tur and kaynak_id = p_kaynak; if f.gizli then raise exception 'Bu fotoğraf yayından kaldırıldı; yeniden paylaşılamaz.'; end if; return f.id; end $f$;

-- ---------------------------------------------------------------- MAKAM ZİYARETİ ve DEVİR TESLİM: ilk paylaşımda hatıra fotoğrafına işlenir
create or replace function oyun.ani_makam_ac(p oyun.profiller, p_id bigint) returns bigint language plpgsql set search_path = '' as $f$
declare k oyun.krk_foto; v bigint; begin
  select * into k from oyun.krk_foto where id = p_id and durum = 'kabul' and p.id in (sahip, konuk); if k.id is null then raise exception 'Yalnız içinde olduğun fotoğrafı paylaşabilirsin.'; end if;
  if k.gizli then raise exception 'Bu fotoğraf oyun yönetimince kaldırıldı.'; end if;
  if oyun.engelli(k.sahip, k.konuk) or oyun.engelli(k.konuk, k.sahip) then raise exception 'Fotoğraftaki kişiyle aranızda engelleme var.'; end if;
  v := oyun.ani_kaynak('makam', k.id); if v is not null then return v; end if;
  v := oyun.ani_yeni('makam', k.id, p.id, coalesce(k.yanit, k.istek), jsonb_build_object('oda', k.kare -> 'oda', 'b', oyun.gorunen_ad(k.konuk) || ' ve ' || oyun.gorunen_ad(k.sahip))); if v is null then return oyun.ani_kaynak('makam', k.id); end if;
  insert into oyun.ani_kisi(foto_id, user_id, durum, sira, kod, ad, unvan) values (v, k.konuk, 'geldi', 1, k.kare ->> 'k', oyun.gorunen_ad(k.konuk), k.kare ->> 'ku'), (v, k.sahip, 'geldi', 2, k.kare ->> 's', oyun.gorunen_ad(k.sahip), k.kare ->> 'su'); return v; end $f$;
create or replace function oyun.ani_devir_ac(p oyun.profiller, p_id bigint) returns bigint language plpgsql set search_path = '' as $f$
declare o oyun.dt_toren; n oyun.dt_not; v bigint; begin
  select * into o from oyun.dt_toren where id = p_id and durum = 'acik'; select * into n from oyun.dt_not where toren_id = o.id order by bit desc limit 1;
  if o.id is null or p.id not in (o.yeni, coalesce(n.user_id, o.yeni)) then raise exception 'Tören fotoğrafını görevi bırakan ya da devralan paylaşır.'; end if;
  if (select count(*) from oyun.profiller x where x.id in (o.yeni, n.user_id)) < 2 then raise exception 'Törendeki oyunculardan biri oyundan ayrılmış.'; end if;
  v := oyun.ani_kaynak('devir', o.id); if v is not null then return v; end if;
  v := oyun.ani_yeni('devir', o.id, p.id, o.tarih, jsonb_build_object('koltuk', o.koltuk, 'b', oyun.dt_ad(o.koltuk))); if v is null then return oyun.ani_kaynak('devir', o.id); end if;
  insert into oyun.ani_kisi(foto_id, user_id, durum, sira, kod, ad, unvan) values (v, n.user_id, 'geldi', 1, coalesce(o.eski_kod, ''), oyun.gorunen_ad(n.user_id), 'Görevi bıraktı'), (v, o.yeni, 'geldi', 2, coalesce(o.yeni_kod, ''), oyun.gorunen_ad(o.yeni), 'Görevi devraldı'); return v; end $f$;

-- ---------------------------------------------------------------- GÖRÜŞME VE ZİYARET FOTOĞRAFI
-- d: yok | cekildi | iste | cek (açık ziyaret) | bekliyor | bana | karsi_yok | konuk_yok | red
create or replace function oyun.ani_gor_durum(g oyun.gorusme, p oyun.profiller) returns jsonb language plpgsql stable set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); f oyun.ani_foto; k oyun.gorusme_katilimci; c oyun.ani_cekim; a jsonb; begin
  if g.id is null or g.gizli or g.tur not in ('randevu','heyet','ziyaret') then return '{"d":"yok"}'; end if;
  select * into f from oyun.ani_foto where tur = case when g.tur = 'ziyaret' then 'ziyaret' else 'gorusme' end and kaynak_id = g.id;
  if f.id is not null then
    if f.gizli or not (g.tur = 'ziyaret' or exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id) or exists (select 1 from oyun.ani_akis where foto_id = f.id)) then return '{"d":"yok"}'; end if;
    return jsonb_build_object('d', 'cekildi', 'foto', f.id); end if;
  select * into k from oyun.gorusme_katilimci where gorusme_id = g.id and user_id = p.id; if not coalesce(k.bas, false) and not (g.tur = 'ziyaret' and g.acan = p.id) then return '{"d":"yok"}'; end if;
  if not (g.durum = 'kabul' and t >= g.bas and t < g.bit or g.durum = 'bitti' and g.sonuc = 'gerceklesti' and t < g.bit + interval '24 hours') then return '{"d":"yok"}'; end if;
  a := jsonb_build_object('karakter', exists (select 1 from oyun.krk where user_id = p.id));
  if g.tur = 'ziyaret' then return a || jsonb_build_object('d', case when exists (select 1 from oyun.gorusme_katilimci z join oyun.krk_giyim y on y.user_id = z.user_id where z.gorusme_id = g.id and z.taraf = 'konuk' and z.mesaj > 0) then 'cek' else 'konuk_yok' end); end if;
  if exists (select 1 from oyun.gorusme_katilimci z where z.gorusme_id = g.id and z.bas and z.girdi is null) then return a || '{"d":"karsi_yok"}'; end if;
  select * into c from oyun.ani_cekim where gorusme_id = g.id;
  return a || jsonb_build_object('d', case when c.gorusme_id is null then 'iste' when c.durum = 'bekliyor' then case when c.isteyen = p.id then 'bekliyor' else 'bana' end when c.red_say >= 2 then 'red' else 'iste' end, 'kim', case when c.durum = 'bekliyor' then oyun.gorunen_ad(c.isteyen) end); end $f$;
create or replace function oyun.ani_gor_cek(g oyun.gorusme, p oyun.profiller) returns bigint language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); v bigint; n int; z boolean := g.tur = 'ziyaret'; ev uuid := case when z then g.acan else g.muhatap end; begin
  v := oyun.ani_yeni(case when z then 'ziyaret' else 'gorusme' end, g.id, p.id, t, jsonb_build_object('oda', case when not z then (select o.yerlesim from oyun.krk_oda o where o.user_id = g.muhatap) end,
    'b', case when z then oyun.gr_ziyaret_ad(g.ziyaret_tur) || coalesce(', ' || (select i.ad from oyun.iller i where i.id = g.il_id), '') when g.tur = 'heyet' then coalesce(g.acan_kurum || ' heyeti', oyun.gorunen_ad(g.acan)) || ' ve ' || oyun.gorunen_ad(g.muhatap) else oyun.gorunen_ad(g.acan) || ' ve ' || oyun.gorunen_ad(g.muhatap) end));
  if v is null then raise exception 'Bu buluşmanın fotoğrafı zaten çekildi.'; end if;
  -- Ortada ev sahibi, yanında karşı taraf; heyetler sonra. En çok 24 kişi.
  insert into oyun.ani_kisi(foto_id, user_id, durum, geldi_at, sira, kod, ad, unvan)
  select v, q.user_id, 'geldi', q.girdi, row_number() over (order by q.o, q.ilk nulls last, q.user_id), q.kod, oyun.gorunen_ad(q.user_id), coalesce(nullif(case when q.user_id = g.acan then g.acan_unvan when q.user_id = g.muhatap then g.muhatap_unvan end, 'Vatandaş'), oyun.unvan(q.user_id))
    from (select k.user_id, k.girdi, k.ilk_mesaj ilk, y.kod, case when k.user_id = ev then 1 when k.bas then case when z then 1 else 2 end else 3 end o from oyun.gorusme_katilimci k join oyun.krk_giyim y on y.user_id = k.user_id join oyun.profiller x on x.id = k.user_id and not coalesce(x.yasakli, false)
           where k.gorusme_id = g.id and (k.user_id = g.acan or case when z then k.taraf = 'konuk' and k.mesaj > 0 else k.girdi is not null end) order by 5, 3 nulls last limit 24) q;
  get diagnostics n = row_count; if n < 2 then raise exception '%', case when z then 'Fotoğraf için söz alan ve karakteri olan en az bir konuk gerekir.' else 'Fotoğraf için iki tarafın da karakteri olmalı.' end; end if;
  if g.tur = 'randevu' then update oyun.ani_kisi set sira = 3 - sira where foto_id = v; end if;   -- iki kişilikte konuk solda, ev sahibi sağda
  delete from oyun.ani_cekim where gorusme_id = g.id;
  insert into oyun.bildirimler(user_id, zaman, metin) select k.user_id, t, format('%s fotoğrafı çekildi, sen de içindesin. Randevu ve Ziyaret ekranından aç, istersen Kürsü''de paylaş.', case when z then 'Ziyaret' else 'Görüşme' end) from oyun.ani_kisi k where k.foto_id = v and k.user_id <> p.id;
  return v; end $f$;
create or replace function public.ani_gorusme(p_id bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_bul_ben(); begin return oyun.ani_gor_durum((select g from oyun.gorusme g where g.id = p_id), p); end $f$;
create or replace function public.ani_gorusme_iste(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_bul_ben(); g oyun.gorusme; d text; k oyun.krk; t timestamptz := oyun.simdi(); diger uuid; begin
  select * into g from oyun.gorusme where id = p_id for update; d := oyun.ani_gor_durum(g, p) ->> 'd';
  if d = 'karsi_yok' then raise exception 'Karşı taraf odaya girince fotoğraf isteyebilirsin.'; elsif d = 'konuk_yok' then raise exception 'Fotoğraf için söz alan ve karakteri olan en az bir konuk gerekir.'; elsif d = 'red' then raise exception 'Karşı taraf fotoğraf istemedi.'; elsif d in ('cekildi','bekliyor','bana') then return oyun.ani_gor_durum(g, p); elsif d not in ('iste','cek') then raise exception 'Bu görüşme için fotoğraf çekilemez.'; end if;
  k := oyun.krk_zorunlu(p.id);
  if d = 'cek' then perform oyun.ani_gor_cek(g, p); else
    diger := case when g.acan = p.id then g.muhatap else g.acan end; if oyun.engelli(diger, p.id) or oyun.engelli(p.id, diger) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
    insert into oyun.ani_cekim as z (gorusme_id, isteyen, zaman) values (g.id, p.id, t) on conflict (gorusme_id) do update set isteyen = excluded.isteyen, durum = 'bekliyor', zaman = excluded.zaman where z.durum = 'red';
    perform oyun.bildir(diger, format('%s görüşmenizden bir hatıra fotoğrafı istiyor. Randevu ve Ziyaret ekranından yanıtla.', oyun.gorunen_ad(p.id)), t); end if;
  return oyun.ani_gor_durum(g, p); end $f$;
create or replace function public.ani_gorusme_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_bul_ben(); g oyun.gorusme; k oyun.krk; begin
  select * into g from oyun.gorusme where id = p_id for update; if oyun.ani_gor_durum(g, p) ->> 'd' <> 'bana' then raise exception 'Bekleyen bir fotoğraf isteği yok.'; end if;
  if coalesce(p_kabul, false) then k := oyun.krk_zorunlu(p.id); perform oyun.ani_gor_cek(g, p); else update oyun.ani_cekim set durum = 'red', red_say = red_say + 1 where gorusme_id = g.id; end if;
  return oyun.ani_gor_durum(g, p); end $f$;

-- ---------------------------------------------------------------- paylaşma ve görme
create or replace function public.ani_paylas(p_foto bigint, p_metin text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto; b text; m text := btrim(coalesce(p_metin, '')); r jsonb;
begin
  select * into f from oyun.ani_foto where id = p_foto and durum = 'cekildi' and not gizli for update; if f.id is null or not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id and durum = 'geldi') then raise exception 'Yalnız içinde olduğun fotoğrafı paylaşabilirsin.'; end if;
  if char_length(m) > 400 then raise exception 'Yazın en çok 400 karakter olabilir.'; end if;
  if f.kaynak_id is not null then if not oyun.ani_bulusma(p) then raise exception 'Bu bölüm henüz açılmadı.'; end if;
    if exists (select 1 from oyun.ani_akis z join oyun.akis a on a.id = z.akis_id where z.foto_id = f.id and a.user_id = p.id and not a.gizli) then raise exception 'Bu fotoğrafı Kürsü''de zaten paylaştın.'; end if; end if;
  b := case f.tur when 'grup' then f.kurum_ad || ' Meclis Grubu, Meclis merdiveninde' when 'tek' then 'Meclis merdiveninde' when 'makam' then 'Makam ziyareti: ' || (f.ek ->> 'b') when 'gorusme' then 'Görüşme: ' || (f.ek ->> 'b') when 'ziyaret' then f.ek ->> 'b' when 'devir' then 'Devir teslim: ' || (f.ek ->> 'b')
    else coalesce(f.kurum_ad || ' heyeti', 'Ziyaretim,') || ' Anıtkabir''de' end || ' (' || to_char(f.cek_at at time zone 'Europe/Istanbul', 'DD.MM.YYYY') || ')';
  r := public.akis_yaz('📷 ' || b || case when m <> '' then E'\n' || m else '' end); insert into oyun.ani_akis(akis_id, foto_id) values ((r ->> 'id')::bigint, f.id); return r;
end $f$;
-- Makam ziyareti ve devir teslim: fotoğraf ilk paylaşımda işlenir (paylaşım olmazsa hiçbir satır kalmaz)
create or replace function public.ani_kaynak_paylas(p_tur text, p_id bigint, p_metin text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_bul_ben(); v bigint; begin
  v := case p_tur when 'makam' then oyun.ani_makam_ac(p, p_id) when 'devir' then oyun.ani_devir_ac(p, p_id) end; if v is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  return public.ani_paylas(v, p_metin) || jsonb_build_object('foto', v); end $f$;
create or replace function public.ani_ekler(p_ids bigint[]) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); y boolean := oyun.ani_bulusma(p); begin return coalesce((select jsonb_object_agg(a.akis_id, oyun.ani_json(f, false, p.id)) from oyun.ani_akis a join oyun.ani_foto f on f.id = a.foto_id and not f.gizli and (y or f.kaynak_id is null) where a.akis_id = any (p_ids[1:40])), '{}'::jsonb); end $f$;
create or replace function public.ani_oda(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto;
begin
  select * into f from oyun.ani_foto where id = p_foto; if f.id is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  if f.durum = 'toplanma' and f.cek_at <= oyun.simdi() then perform oyun.ani_cek(f.id); select * into f from oyun.ani_foto where id = p_foto; end if;
  if f.durum = 'cekildi' then
    if f.gizli and not oyun.ani_mod(p) then raise exception 'Bu fotoğraf yayından kaldırıldı.'; end if;
    if f.kaynak_id is not null and not oyun.ani_bulusma(p) then raise exception 'Bu bölüm henüz açılmadı.'; end if;
    if f.tur = 'gorusme' and not oyun.ani_mod(p) and not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id) and not exists (select 1 from oyun.ani_akis where foto_id = f.id) then raise exception 'Bu fotoğraf henüz paylaşılmadı.'; end if;
    return oyun.ani_json(f, true, p.id) || jsonb_build_object('durum', 'cekildi', 'mod', oyun.ani_mod(p), 'defter', (select case when f.tur <> 'anit' or f.acan is distinct from p.id then null when d.id is null then case when f.cek_at > oyun.simdi() - interval '24 hours' then 'yaz' end else d.durum end from (select 1) z left join oyun.ani_defter d on d.foto_id = f.id));
  end if;
  if f.tur = 'grup' and p.parti_id is distinct from f.kurum_id and not coalesce(p.yonetici, false) or f.tur <> 'grup' and not exists (select 1 from oyun.ani_kisi where foto_id = f.id and user_id = p.id) then raise exception 'Bu davet sana gelmedi.'; end if;
  return oyun.ani_bekleyen_json(f, p.id);
end $f$;
-- Albüm: makam ziyaretleri zaten Albümüm'de; paylaşılmamış görüşme yalnız içindekine görünür
create or replace function public.ani_album(p_kad text, p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); h oyun.profiller := oyun.profil_bul(p_kad); y boolean := oyun.ani_bulusma(p);
begin return coalesce((select jsonb_agg(oyun.ani_json(q, false, p.id) order by q.id desc) from (select f.* from oyun.ani_kisi k join oyun.ani_foto f on f.id = k.foto_id and f.durum = 'cekildi' and not f.gizli where k.user_id = h.id and k.durum = 'geldi' and not coalesce(h.yasakli, false) and (p_once is null or f.id < p_once)
    and (f.kaynak_id is null or y and f.tur <> 'makam' and (f.tur <> 'gorusme' or exists (select 1 from oyun.ani_akis z where z.foto_id = f.id) or exists (select 1 from oyun.ani_kisi z where z.foto_id = f.id and z.user_id = p.id))) order by k.foto_id desc limit 12) q), '[]'::jsonb); end $f$;
create or replace function public.ani_cik(p_foto bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_ben(); f oyun.ani_foto;
begin
  select * into f from oyun.ani_foto where id = p_foto and durum = 'cekildi' for update; if f.id is null then raise exception 'Fotoğraf bulunamadı.'; end if;
  delete from oyun.ani_kisi where foto_id = f.id and user_id = p.id; if not found then raise exception 'Bu fotoğrafta yoksun.'; end if;
  if ((select count(*) from oyun.ani_kisi where foto_id = f.id and durum = 'geldi') < (case when f.kaynak_id is null then 1 else 2 end) or (f.tur = 'ziyaret' and f.acan = p.id)) then update oyun.ani_foto set gizli = true, gizli_neden = 'Fotoğraftaki kişi çıktı' where id = f.id; end if; return jsonb_build_object('tamam', true);
end $f$;
-- Yönetim makam fotoğrafını bir yerden kaldırınca öbüründen de kalkar (albüm ↔ Kürsü). Kişinin kendini çıkarması albüme dokunmaz.
create or replace function oyun.ani_makam_gizle() returns trigger language plpgsql security definer set search_path = '' as $f$ begin
  if tg_table_name = 'krk_foto' then update oyun.ani_foto set gizli = true, gizli_neden = new.gizli_neden where tur = 'makam' and kaynak_id = new.id and not gizli;
  elsif new.tur = 'makam' and new.gizli_neden is distinct from 'Fotoğraftaki kişi çıktı' then update oyun.krk_foto set gizli = true, gizli_neden = new.gizli_neden where id = new.kaynak_id and not gizli; end if; return null; end $f$;
drop trigger if exists ani_makam_gizle on oyun.krk_foto; create trigger ani_makam_gizle after update of gizli on oyun.krk_foto for each row when (new.gizli and not old.gizli) execute function oyun.ani_makam_gizle();
drop trigger if exists ani_makam_gizle on oyun.ani_foto; create trigger ani_makam_gizle after update of gizli on oyun.ani_foto for each row when (new.gizli and not old.gizli and new.tur = 'makam') execute function oyun.ani_makam_gizle();
do $r$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname ~ '^ani_' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
  for r in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname ~ '^ani_' loop execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated', r); end loop; end $r$;
