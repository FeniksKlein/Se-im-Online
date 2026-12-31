-- 30.12.2026 · DEVİR TESLİM TÖRENİ VE MAKAM DEFTERİ (Ercan: "İkisini de yap belediye başkanı ve valide de devir teslim olsun")
-- Ekran: www/devir_teslim.js (window.DVT). Makam kayıtlarını (makamlar, icisleri_atama, parti_gorev_gecmis) yalnız OKUR; hiçbir makamı değiştirmez.
-- KALICI KURALLAR
--  1) Defteri olan makamlar: Cumhurbaşkanı, CB yardımcıları, bakanlar, TBMM Başkanı, büyükelçiler, belediye başkanları, valiler, parti genel başkanları. Milletvekili YOK (haftada yüzlerce değişir).
--  2) En az dt_ayar.en_az_saat (24) görevde kalan tören hakkı kazanır. Daha kısa görevler yalnız deftere yazılır; bir saatten kısa olanlar (yanlış atama) deftere de girmez.
--  3) Tören her akşam 21.00'de: görev bittikten en az 20 saat, yenisi başladıktan en az 1 saat sonraki ilk 21.00. Not ve konuşma o saate kadar yazılır, sonra değişmez. Koltuk boşsa yenisi gelene kadar beklenir.
--  4) Oyuncunun ağzından söz UYDURULMAZ: yazmadıysa "not bırakmadı" denir.
--  5) Notlar törenden önce kimseye verilmez (yazanı hariç). Mühürlü notu yalnız o koltuğa oturmuş olanlar ve İçerik Masası okur.
--  6) Belediye ve valilik törenleri yalnız o ilin oyuncularına bildirilir; ilde akşam başına tek bildirim. Ülke makamlarında toplu bildirim yok, Gündem'de kart var.
--  7) Hatıra ücretsizdir, makamın masasında durur; oyuncunun kendi odasına ya da mağazaya geçmez.
-- Açma/kapama: update oyun.dt_ayar set acik = true|false;   (kapalıyken yalnız kht_deneme listesi görür, zamanlayıcı çalışmaz)
create table if not exists oyun.dt_ayar (id boolean primary key default true check (id), acik boolean not null default false, basla timestamptz not null default '2026-12-30 00:00+03', saat time not null default '21:00', en_az_saat int not null default 24 check (en_az_saat >= 1), not_saat int not null default 20 check (not_saat between 1 and 72));
insert into oyun.dt_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.dt_toren (
  id bigint generated always as identity primary key, koltuk text not null, il_id smallint, tarih timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor','acik','iptal')),
  yeni uuid not null, yeni_kaynak text not null, yeni_gid bigint not null, soz text, soz_kalkti boolean not null default false, eski_kod text, yeni_kod text, alkis int not null default 0, olusturma timestamptz not null default now()
);
create unique index if not exists dt_toren_yeni on oyun.dt_toren(yeni_kaynak, yeni_gid) where durum <> 'iptal';
create index if not exists dt_toren_tarih on oyun.dt_toren(tarih desc) where durum <> 'iptal';
create index if not exists dt_toren_kisi on oyun.dt_toren(yeni) where durum = 'bekliyor';
create table if not exists oyun.dt_not (
  id bigint generated always as identity primary key, kaynak text not null, gid bigint not null, koltuk text not null, user_id uuid not null, bas timestamptz not null, bit timestamptz not null,
  metin text check (char_length(metin) between 10 and 280), hatira text check (hatira in ('kure','saat','gemi','radyo','kahve','satranc','orkide','terazi')), gizli boolean not null default false, yazildi timestamptz, kalkti boolean not null default false,
  toren_id bigint references oyun.dt_toren(id) on delete set null, kapandi boolean not null default false, haber smallint not null default 0, unique (kaynak, gid)
);
create index if not exists dt_not_kisi on oyun.dt_not(user_id) where yazildi is null;
create index if not exists dt_not_koltuk on oyun.dt_not(koltuk);
create index if not exists dt_not_toren on oyun.dt_not(toren_id);
create table if not exists oyun.dt_alkis (toren_id bigint not null references oyun.dt_toren(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, primary key (toren_id, user_id));
create index if not exists dt_alkis_kisi on oyun.dt_alkis(user_id);

-- Bütün makam dönemleri tek görünümde. koltuk: cb | cb_yardimcisi:1 | bakan:saglik | tbmm | elci:abd | bel:35 | vali:35 | gb:12
create or replace view oyun.dt_gorev as
  select 'm'::text kaynak, m.id gid, m.tur || case when m.tur = 'bel' then ':' || m.il_id when m.tur in ('bakan','elci','cb_yardimcisi') then ':' || coalesce(m.bakanlik, '?') else '' end koltuk, m.user_id, m.bas, m.bit,
      case when m.bit is null then null when m.kaynak = 'vekalet' then 'vekâlet dönemi bitti' when m.bitis_neden = 'istifa' then 'istifa etti' when m.bitis_neden = 'gorevden_alindi' then 'görevden alındı' when m.bitis_neden = 'donem_bitti' then 'dönemi bitti'
        when m.bitis_neden in ('gorev_bagdasmazligi','yeni_gorev') then 'yeni göreve geçti' when m.bitis_neden in ('mv_adayligi','cb_adayligi') then 'aday olmak için ayrıldı' when m.bitis_neden = 'kabine_yenilendi' then 'kabine yenilendi' else 'görevi sona erdi' end neden,
      case when m.tur = 'bel' then m.il_id end il_id
    from oyun.makamlar m where m.tur in ('cb','cb_yardimcisi','bakan','tbmm','elci','bel')
  union all
  select 'v', a.id, 'vali:' || a.il_id, a.hedef, a.bas, a.bitis,
      case when a.bitis is null then null when a.kapatma_gerekce ~* 'aday' then 'aday olmak için ayrıldı' when a.kapatma_gerekce ~* 'başka il|Valiliğine atandı' then 'başka ile atandı' when a.kapatma_gerekce ~* 'yeni kamu görev' then 'yeni göreve geçti'
        when a.durum = 'istifa' then 'görevinden ayrıldı' when a.kapatma_gerekce ~* 'görevden alındı|Yerine yeni vali' then 'görevden alındı' else 'görevi sona erdi' end, a.il_id
    from oyun.icisleri_atama a where a.tur = 'vali' and a.bas is not null
  union all
  select 'p', g.id, 'gb:' || g.parti_id, g.user_id, g.bas, g.bit, case when g.bit is null then null else 'görevi bıraktı' end, null
    from oyun.parti_gorev_gecmis g where g.tur = 'gb';

create or replace function oyun.dt_ad(k text) returns text language sql stable set search_path = '' as $f$
  select case split_part(k, ':', 1) when 'cb' then 'Cumhurbaşkanlığı' when 'cb_yardimcisi' then split_part(k, ':', 2) || '. Cumhurbaşkanı Yardımcılığı' when 'tbmm' then 'TBMM Başkanlığı'
    when 'bakan' then coalesce((select ad from oyun.bakanliklar where kod = split_part(k, ':', 2)), 'Bakanlık') when 'elci' then coalesce((select ad from oyun.dunya_ulke where kod = split_part(k, ':', 2)), '') || ' Büyükelçiliği'
    when 'bel' then coalesce((select ad from oyun.iller where id = split_part(k, ':', 2)::int), '') || ' Belediye Başkanlığı' when 'vali' then coalesce((select ad from oyun.iller where id = split_part(k, ':', 2)::int), '') || ' Valiliği'
    when 'gb' then coalesce((select ad from oyun.partiler where id = split_part(k, ':', 2)::bigint), 'Parti') || ' Genel Başkanlığı' end $f$;
create or replace function oyun.dt_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin
  if not coalesce((select acik from oyun.dt_ayar where id), false) and not exists (select 1 from oyun.kht_deneme where user_id = p.id) then raise exception 'Devir Teslim şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.dt_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce((select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)) from oyun.profiller p where p.id = u), '{"kad":null,"ad":"Ayrılan oyuncu"}') $f$;
create or replace function oyun.dt_kod(u uuid) returns text language sql stable set search_path = '' as $f$ select g.kod from oyun.krk_giyim g where g.user_id = u and g.kod like 'K1~%' $f$;
create or replace function oyun.dt_mod(p oyun.profiller) returns boolean language sql stable set search_path = '' as $f$ select coalesce(oyun.osk_yetkili(p), false) $f$;
-- Notu şimdi okuyabilir mi: 0 hayır (törende okunacak), 1 evet, 2 mühürlü, 3 yönetim kaldırdı, 4 yazılmadı
create or replace function oyun.dt_not_hal(n oyun.dt_not, u uuid, m boolean) returns int language sql stable set search_path = '' as $f$
  select case when n.metin is null then case when n.kapandi or exists (select 1 from oyun.dt_toren t where t.id = n.toren_id and t.durum = 'acik') or n.bit < oyun.simdi() - interval '7 days' then 4 else 0 end
    when n.user_id = u then 1 when not (n.kapandi or exists (select 1 from oyun.dt_toren t where t.id = n.toren_id and t.durum = 'acik') or n.bit < oyun.simdi() - interval '7 days') then 0
    when n.kalkti and not m then 3 when n.gizli and not m and not exists (select 1 from oyun.dt_gorev g where g.koltuk = n.koltuk and g.user_id = u) then 2 else 1 end $f$;

create or replace function oyun.dt_toren_json(t oyun.dt_toren, u uuid, m boolean, p_tam boolean) returns jsonb language plpgsql stable set search_path = '' as $f$
declare n oyun.dt_not; h int; a boolean := t.durum = 'acik'; j jsonb;
begin
  select * into n from oyun.dt_not where toren_id = t.id order by bit desc limit 1; h := oyun.dt_not_hal(n, u, m);
  j := jsonb_build_object('id', t.id, 'koltuk', t.koltuk, 'ad', oyun.dt_ad(t.koltuk), 'il', t.il_id, 'tarih', t.tarih, 'acik', a, 'eski', oyun.dt_kisi(n.user_id), 'yeni', oyun.dt_kisi(t.yeni), 'ben', case when n.user_id = u then 'eski' when t.yeni = u then 'yeni' end);
  if not p_tam then return j; end if;
  return j || jsonb_build_object('mod', m, 'not_id', n.id, 'bas', n.bas, 'bit', n.bit, 'hal', h, 'metin', case when h = 1 then n.metin end, 'kalkti', n.kalkti, 'gizli', n.gizli, 'hatira', case when a or n.user_id = u then n.hatira end,
    'neden', (select g.neden from oyun.dt_gorev g where g.kaynak = n.kaynak and g.gid = n.gid), 'soz', case when (a or t.yeni = u) and (m or not t.soz_kalkti or t.yeni = u) then t.soz end, 'soz_kalkti', t.soz_kalkti,
    'eski_kod', case when a then t.eski_kod else oyun.dt_kod(n.user_id) end, 'yeni_kod', case when a then t.yeni_kod else oyun.dt_kod(t.yeni) end, 'alkis', t.alkis, 'alkisladim', exists (select 1 from oyun.dt_alkis x where x.toren_id = t.id and x.user_id = u));
end $f$;

-- Zamanlayıcı (5 dakikada bir): biten görevleri bulur, töreni kurar, saati gelen töreni açar
create or replace function oyun.dt_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare a oyun.dt_ayar; t timestamptz := oyun.simdi(); r record; n oyun.dt_not; h record; v_t timestamptz; v_id bigint; v_ad text; il record;
begin
  select * into a from oyun.dt_ayar where id; if not a.acik or not pg_try_advisory_xact_lock(hashtext('dt_tick')) then return; end if;
  -- 1) yeni biten görevler (aynı kişi aynı koltukta sürüyorsa bitmiş sayılmaz)
  insert into oyun.dt_not(kaynak, gid, koltuk, user_id, bas, bit)
    select g.kaynak, g.gid, g.koltuk, g.user_id, g.bas, g.bit from oyun.dt_gorev g join oyun.profiller p on p.id = g.user_id and not coalesce(p.yasakli, false)
     where g.bit >= a.basla and g.bit <= t and g.bit - g.bas >= make_interval(hours => a.en_az_saat)
       and not exists (select 1 from oyun.dt_not x where x.kaynak = g.kaynak and x.gid = g.gid)
       and not exists (select 1 from oyun.dt_gorev y where y.koltuk = g.koltuk and y.user_id = g.user_id and (y.kaynak, y.gid) <> (g.kaynak, g.gid) and y.bas between g.bit - interval '10 minutes' and g.bit + interval '30 minutes')
    on conflict do nothing;
  -- 2) koltuğun şimdiki sahibiyle eşleştir; aynı koltukta bekleyenlerden yalnız sonuncusu törene çıkar, öncekilerin notu doğrudan deftere geçer
  for r in select distinct koltuk from oyun.dt_not where toren_id is null and not kapandi loop
    select * into n from oyun.dt_not where koltuk = r.koltuk and toren_id is null and not kapandi order by bit desc limit 1;
    select g.* into h from oyun.dt_gorev g where g.koltuk = r.koltuk and g.bit is null and g.bas >= n.bit - interval '10 minutes' order by g.bas desc limit 1;
    if h.gid is null then update oyun.dt_not set kapandi = true where koltuk = r.koltuk and toren_id is null and not kapandi and bit < t - interval '30 days'; continue; end if;
    if h.user_id = n.user_id or exists (select 1 from oyun.profiller where id = h.user_id and yasakli) then if h.user_id = n.user_id then update oyun.dt_not set kapandi = true where id = n.id; end if; continue; end if;
    v_t := greatest(n.bit + make_interval(hours => a.not_saat), h.bas + interval '1 hour', t);
    v_t := (((v_t at time zone 'Europe/Istanbul')::date + a.saat) at time zone 'Europe/Istanbul') + case when (v_t at time zone 'Europe/Istanbul')::time > a.saat then interval '1 day' else interval '0' end; v_id := null;
    insert into oyun.dt_toren(koltuk, il_id, tarih, yeni, yeni_kaynak, yeni_gid) values (r.koltuk, h.il_id, v_t, h.user_id, h.kaynak, h.gid) on conflict do nothing returning id into v_id;
    if v_id is null then update oyun.dt_not set kapandi = true where id = n.id; continue; end if;
    update oyun.dt_not set toren_id = v_id where id = n.id; update oyun.dt_not set kapandi = true where koltuk = r.koltuk and toren_id is null and not kapandi and id <> n.id;
    perform oyun.bildir(h.user_id, format('%s devir teslim törenin %s günü saat %s''de. Kısa bir konuşma yazabilirsin: Devlet › Devir Teslim.', oyun.dt_ad(r.koltuk), to_char(v_t at time zone 'Europe/Istanbul', 'DD.MM'), to_char(a.saat, 'HH24.MI')), t);
  end loop;
  -- 3) görevi bırakana davet: bir kez görev bitince, bir kez de tarih belli olunca (notunu yazmadıysa)
  for r in select x.id, x.user_id, x.koltuk, x.haber, o.tarih from oyun.dt_not x left join oyun.dt_toren o on o.id = x.toren_id where x.yazildi is null and not x.kapandi and (x.haber = 0 or (x.haber = 1 and o.durum = 'bekliyor')) and coalesce(o.durum, 'bekliyor') = 'bekliyor' loop
    perform oyun.bildir(r.user_id, case when r.haber = 0 then format('%s görevin sona erdi. ', oyun.dt_ad(r.koltuk)) else format('%s devir teslim töreninin tarihi belli oldu. ', oyun.dt_ad(r.koltuk)) end || 'Yerine gelene bir veda notu ve masada bir hatıra bırakabilirsin'
      || case when r.tarih is not null then format(', tören %s günü saat %s''de', to_char(r.tarih at time zone 'Europe/Istanbul', 'DD.MM'), to_char(a.saat, 'HH24.MI')) else '' end || ': Devlet › Devir Teslim.', t);
    update oyun.dt_not set haber = case when r.tarih is not null then 2 else 1 end where id = r.id;
  end loop;
  -- 4) saati gelen törenler
  for r in select o.* from oyun.dt_toren o where o.durum = 'bekliyor' and o.tarih <= t order by o.id for update loop
    if not exists (select 1 from oyun.dt_gorev g where g.kaynak = r.yeni_kaynak and g.gid = r.yeni_gid and g.bit is null) then   -- yenisi törenden önce ayrılmış: sıradakini bekle
      update oyun.dt_toren set durum = 'iptal' where id = r.id; update oyun.dt_not set toren_id = null, haber = least(haber, 1) where toren_id = r.id; continue;
    end if;
    select * into n from oyun.dt_not where toren_id = r.id order by bit desc limit 1;
    update oyun.dt_toren set durum = 'acik', eski_kod = oyun.dt_kod(n.user_id), yeni_kod = oyun.dt_kod(r.yeni) where id = r.id;
    perform oyun.olay('makam', format('%s devir teslim töreni yapıldı. %s görevi bıraktı, %s devraldı.', oyun.dt_ad(r.koltuk), oyun.dt_kisi(n.user_id) ->> 'ad', oyun.dt_kisi(r.yeni) ->> 'ad'), r.il_id, null, t);
  end loop;
  for il in select o.il_id, count(*) n, min(o.koltuk) k from oyun.dt_toren o where o.durum = 'acik' and o.il_id is not null and o.tarih > t - interval '2 hours' and not exists (select 1 from oyun.dt_il_haber b where b.il_id = o.il_id and b.gun = (t at time zone 'Europe/Istanbul')::date) group by 1 loop
    insert into oyun.dt_il_haber(il_id, gun) values (il.il_id, (t at time zone 'Europe/Istanbul')::date) on conflict do nothing;
    v_ad := (select ad from oyun.iller where id = il.il_id);
    perform oyun.bm_il_bildir(il.il_id::smallint, case when il.n > 1 then format('%s Belediye Başkanlığı ve Valiliğinde devir teslim törenleri başladı.', v_ad) else format('%s devir teslim töreni başladı.', oyun.dt_ad(il.k)) end || ' Gündem''den ya da Devlet › Devir Teslim''den izleyebilirsin.', t, null);
  end loop;
end $f$;
create table if not exists oyun.dt_il_haber (il_id smallint not null, gun date not null, primary key (il_id, gun));

-- ---------------------------------------------------------------- telefonun çağırdıkları
create or replace function public.devir_ozet() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); m boolean := oyun.dt_mod(p); t timestamptz := oyun.simdi(); a oyun.dt_ayar;
begin
  select * into a from oyun.dt_ayar where id;
  return jsonb_build_object('simdi', t, 'saat', to_char(a.saat, 'HH24.MI'),
    'notlarim', coalesce((select jsonb_agg(jsonb_build_object('id', n.id, 'ad', oyun.dt_ad(n.koltuk), 'koltuk', n.koltuk, 'son', coalesce(o.tarih, n.bit + interval '7 days'), 'tarih', o.tarih) order by n.bit desc)
      from oyun.dt_not n left join oyun.dt_toren o on o.id = n.toren_id where n.user_id = p.id and n.yazildi is null and case when o.id is not null then o.durum = 'bekliyor' and o.tarih > t else n.bit > t - interval '7 days' end), '[]'),
    'sozlerim', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'ad', oyun.dt_ad(o.koltuk), 'tarih', o.tarih) order by o.tarih) from oyun.dt_toren o where o.yeni = p.id and o.durum = 'bekliyor' and o.tarih > t and o.soz is null), '[]'),
    -- 31.12.2026: kaydedilmiş konuşma tören saatine kadar düzeltilebilir
    'konusmam', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'ad', oyun.dt_ad(o.koltuk), 'tarih', o.tarih, 'soz', o.soz) order by o.tarih) from oyun.dt_toren o where o.yeni = p.id and o.durum = 'bekliyor' and o.tarih > t and o.soz is not null and not o.soz_kalkti), '[]'),
    'torenler', coalesce((select jsonb_agg(oyun.dt_toren_json(o, p.id, m, false) order by o.durum = 'acik' desc, (o.il_id is null) desc, o.tarih desc, o.id desc) from (select * from oyun.dt_toren q where q.durum <> 'iptal' and q.tarih > t - interval '26 hours' and (q.il_id is null or q.il_id = p.il_id or q.yeni = p.id or exists (select 1 from oyun.dt_not z where z.toren_id = q.id and z.user_id = p.id)) order by q.durum = 'acik' desc, (q.il_id is null) desc, q.tarih desc limit 12) o), '[]'));
end $f$;
create or replace function public.devir_torenler(p_once bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); m boolean := oyun.dt_mod(p); begin
  return coalesce((select jsonb_agg(oyun.dt_toren_json(o, p.id, m, false) order by o.tarih desc, o.id desc) from (select * from oyun.dt_toren q where q.durum = 'acik' and (p_once is null or (q.tarih, q.id) < (select z.tarih, z.id from oyun.dt_toren z where z.id = p_once)) order by q.tarih desc, q.id desc limit 20) o), '[]'); end $f$;
create or replace function public.devir_toren(p_id bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); o oyun.dt_toren; begin
  select * into o from oyun.dt_toren where id = p_id and durum <> 'iptal'; if o.id is null then raise exception 'Tören bulunamadı.'; end if; return oyun.dt_toren_json(o, p.id, oyun.dt_mod(p), true); end $f$;

create or replace function oyun.dt_yazi(p oyun.profiller, p_metin text, p_en int, p_az int) returns text language plpgsql stable set search_path = '' as $f$
declare x text := btrim(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g')); s text;
begin
  if p.susturma_bitis > oyun.simdi() then raise exception 'Susturulduğun sürece not ya da konuşma yazamazsın.'; end if;
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken not ya da konuşma yazamazsın.'; end if;
  if char_length(x) < p_az then raise exception 'En az % harf yaz.', p_az; end if; if char_length(x) > p_en then raise exception 'En çok % harf yazabilirsin.', p_en; end if;
  s := oyun.yo_suz(x, false); if s = 'baglanti' then raise exception 'Bağlantı ya da telefon numarası yazılamaz.'; elsif s is not null then raise exception 'Yazında küfür, hakaret ya da tehdit var. Düzeltip yeniden dene.'; end if;
  return x;
end $f$;
create or replace function public.devir_not_yaz(p_id bigint, p_metin text, p_hatira text default null, p_gizli boolean default false) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); n oyun.dt_not; o oyun.dt_toren; x text; t timestamptz := oyun.simdi();
begin
  select * into n from oyun.dt_not where id = p_id and user_id = p.id for update; if n.id is null then raise exception 'Bu görev için not yazamazsın.'; end if;
  if n.yazildi is not null then raise exception 'Notunu mühürledin, artık değiştirilemez.'; end if;
  select * into o from oyun.dt_toren where id = n.toren_id;
  if (case when o.id is not null then o.durum <> 'bekliyor' or o.tarih <= t else n.bit <= t - interval '7 days' end) then raise exception 'Not yazma süresi doldu.'; end if;
  if p_hatira is not null and p_hatira not in ('kure','saat','gemi','radyo','kahve','satranc','orkide','terazi') then raise exception 'Hatıra bulunamadı.'; end if;
  x := oyun.dt_yazi(p, p_metin, 280, 10);
  update oyun.dt_not set metin = x, hatira = p_hatira, gizli = coalesce(p_gizli, false), yazildi = t where id = n.id;
  return public.devir_ozet();
end $f$;
create or replace function public.devir_soz_yaz(p_id bigint, p_metin text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); o oyun.dt_toren; x text;
begin
  select * into o from oyun.dt_toren where id = p_id and yeni = p.id and durum <> 'iptal' for update; if o.id is null then raise exception 'Bu törende konuşma yazamazsın.'; end if;
  if o.durum <> 'bekliyor' or o.tarih <= oyun.simdi() then raise exception 'Tören başladı, konuşma artık yazılamaz.'; end if;
  x := oyun.dt_yazi(p, p_metin, 280, 5); update oyun.dt_toren set soz = x where id = o.id; return public.devir_ozet();
end $f$;
create or replace function public.devir_alkis(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); v boolean := true; n int;
begin
  perform 1 from oyun.dt_toren where id = p_id and durum = 'acik'; if not found then raise exception 'Tören henüz başlamadı.'; end if;
  insert into oyun.dt_alkis(toren_id, user_id) values (p_id, p.id) on conflict do nothing; if not found then delete from oyun.dt_alkis where toren_id = p_id and user_id = p.id; v := false; end if;
  update oyun.dt_toren set alkis = greatest(0, alkis + case when v then 1 else -1 end) where id = p_id returning alkis into n; return jsonb_build_object('alkis', n, 'ben', v);
end $f$;
-- Defter listesi: ülke makamları, partiler ve iller
create or replace function public.devir_defterler() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu();
begin
  return (with g as (select koltuk, split_part(koltuk, ':', 1) tur, count(*)::int n, (array_agg(user_id order by bas desc) filter (where bit is null))[1] simdi from oyun.dt_gorev where bit is null or bit - bas >= interval '1 hour' group by 1, 2)
    select jsonb_build_object('il', p.il_id,
      'ulke', coalesce((select jsonb_agg(jsonb_build_object('koltuk', koltuk, 'ad', oyun.dt_ad(koltuk), 'n', n, 'simdi', case when simdi is not null then oyun.dt_kisi(simdi) end) order by array_position(array['cb','cb_yardimcisi','tbmm','bakan','elci'], tur), oyun.dt_ad(koltuk)) from g where tur in ('cb','cb_yardimcisi','tbmm','bakan','elci')), '[]'),
      'parti', coalesce((select jsonb_agg(jsonb_build_object('koltuk', g.koltuk, 'ad', q.ad, 'n', g.n, 'simdi', case when g.simdi is not null then oyun.dt_kisi(g.simdi) end) order by q.ad) from g join oyun.partiler q on 'gb:' || q.id = g.koltuk and not q.kapali), '[]'),
      'iller', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'bel', coalesce(b.n, 0), 'vali', coalesce(v.n, 0)) order by i.ad collate "tr-x-icu") from oyun.iller i left join g b on b.koltuk = 'bel:' || i.id left join g v on v.koltuk = 'vali:' || i.id), '[]')));
end $f$;
create or replace function public.devir_defter(p_koltuk text, p_once timestamptz default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); m boolean := oyun.dt_mod(p);
begin
  if p_koltuk is null or p_koltuk !~ '^(cb|tbmm|(cb_yardimcisi|bakan|elci):[a-z0-9_]{1,40}|(bel|vali):[0-9]{1,2}|gb:[0-9]{1,12})$' then raise exception 'Defter bulunamadı.'; end if;
  return jsonb_build_object('koltuk', p_koltuk, 'ad', oyun.dt_ad(p_koltuk), 'mod', m,
    'masa', coalesce((select jsonb_agg(jsonb_build_object('h', q.hatira, 'ad', oyun.dt_kisi(q.user_id) ->> 'ad') order by q.bit) from (select distinct on (n.hatira) n.* from oyun.dt_not n where n.koltuk = p_koltuk and n.hatira is not null and not n.kalkti and oyun.dt_not_hal(n, null, true) = 1 order by n.hatira, n.bit desc) q), '[]'),
    'kayit', coalesce((select jsonb_agg(jsonb_build_object('kisi', oyun.dt_kisi(g.user_id), 'bas', g.bas, 'bit', g.bit, 'neden', g.neden, 'not_id', n.id, 'ben', g.user_id = p.id, 'hal', case when n.id is not null then oyun.dt_not_hal(n, p.id, m) end,
          'metin', case when n.id is not null and oyun.dt_not_hal(n, p.id, m) = 1 then n.metin end, 'gizli', n.gizli, 'kalkti', n.kalkti, 'hatira', case when oyun.dt_not_hal(n, p.id, m) in (1, 2) then n.hatira end, 'toren', case when o.durum = 'acik' then o.id end) order by g.bas desc)
        from (select * from oyun.dt_gorev w where w.koltuk = p_koltuk and (w.bit is null or w.bit - w.bas >= interval '1 hour') and (p_once is null or w.bas < p_once) order by w.bas desc limit 20) g
        left join oyun.dt_not n on n.kaynak = g.kaynak and n.gid = g.gid left join oyun.dt_toren o on o.id = n.toren_id), '[]'));
end $f$;
-- İçerik Masası: uygunsuz notu ya da konuşmayı kaldırır, geri koyar
create or replace function public.devir_kaldir(p_tur text, p_id bigint, p_geri boolean default false) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); u uuid; k text; x text; g boolean := coalesce(p_geri, false);
begin
  if p_tur = 'not' then select user_id, koltuk, metin into u, k, x from oyun.dt_not where id = p_id for update; elsif p_tur = 'soz' then select yeni, koltuk, soz into u, k, x from oyun.dt_toren where id = p_id for update; end if;
  if u is null or x is null then raise exception 'Yazı bulunamadı.'; end if; if not oyun.osk_gorunur(p, u) then raise exception 'Bu kararı kurucu verir.'; end if;
  if p_tur = 'not' then update oyun.dt_not set kalkti = not g where id = p_id and kalkti = g; else update oyun.dt_toren set soz_kalkti = not g where id = p_id and soz_kalkti = g; end if; if not found then return; end if;
  if not g then perform oyun.bildir(u, format('Oyun Yöneticisi %s: %s devir teslimindeki %s kurallara aykırı bulundu ve kaldırıldı.', oyun.mod_kod(p.id), oyun.dt_ad(k), case p_tur when 'not' then 'notun' else 'konuşman' end), oyun.simdi()); end if;
  perform oyun.mod_log(p, case when g then 'devir_geri' else 'devir_kaldir' end, (select kad from oyun.profiller where id = u), oyun.dt_ad(k) || ': ' || x);
end $f$;

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['dt_ayar','dt_toren','dt_not','dt_alkis','dt_il_haber'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  revoke all on oyun.dt_gorev from public, anon, authenticated;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'devir\_%' loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'dt\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('devir_teslim', 'select oyun.dt_tick()', 5, 0, 153, true) on conflict (adim) do nothing; end if;
end $g$;
