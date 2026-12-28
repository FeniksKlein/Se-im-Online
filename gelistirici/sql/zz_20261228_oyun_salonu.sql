-- 28.12.2026 · OYUN SALONU: oyunların ortak lobisi (Ercan: "Şık, gören herkesin vay be diyeceği oyun lobisi … izleyebilsin, odalar kurulabilsin, davet edilebilsin" › "Aç")
-- Ekran: www/oyun_salonu.js. Tavla masasının kendisi kiraathane.js ve zz_20261228_kiraathane.sql'dedir; bu dosya onun üstüne kurulur (ondan SONRA çalışır).
-- KALICI KURALLAR
--  1) Seyirci yazıları maç bitene kadar oyunculara GÖNDERİLMEZ (dışarıdan hamle söylenmesin). Süzme sunucudadır: kht_json.
--  2) Oturma ve izleme ayrı ayarlardır: davetli = yalnız davetli oturur; izlenir = salondaki herkes izler. Eski ekran davetli masayı izlenmez açar.
--  3) Seyirci yazısı sohbetle aynı süzgeçlerden geçer (küfür, bölücü içerik, bağlantı, gözaltı, susturma, görevli taklidi).
--  4) Kapatma: update oyun.kht_ayar set salon=false;  (eski Kıraathane ekranı geri gelir, masalar etkilenmez). Yalnız seyirci sohbeti: seyirci=false.
alter table oyun.kht_ayar add column if not exists salon boolean not null default false;
alter table oyun.kht_ayar add column if not exists seyirci boolean not null default true;
alter table oyun.kht_ayar add column if not exists oyunlar text[] not null default '{tavla}';
alter table oyun.kht_masa add column if not exists ad text;
alter table oyun.kht_masa add column if not exists izlenir boolean not null default true;
alter table oyun.kht_masa add column if not exists tepki int[] not null default '{0,0,0,0}';
update oyun.kht_masa set izlenir = false where davetli and izlenir and durum in ('bekliyor','oyunda');
create table if not exists oyun.kht_seyirci (
  id bigint generated always as identity primary key, masa_id bigint not null references oyun.kht_masa(id) on delete cascade,
  user_id uuid not null references oyun.profiller(id) on delete cascade, metin text not null check (char_length(metin) <= 140), gizli boolean not null default false, zaman timestamptz not null default clock_timestamp()
);
create index if not exists kht_seyirci_masa on oyun.kht_seyirci(masa_id, id desc);
create index if not exists kht_seyirci_kisi on oyun.kht_seyirci(user_id, zaman desc);
create table if not exists oyun.kht_tercih (user_id uuid primary key references oyun.profiller(id) on delete cascade, davet_yok timestamptz);
do $g$ declare r text; f text; begin
  foreach r in array array['kht_seyirci','kht_tercih'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
  -- Sohbetin süzgeçleri (yerel sınama veritabanında olmayanlar atlanır)
  if to_regprocedure('oyun.baglanti_engel_trg()') is not null then
    execute $t$create or replace trigger baglanti_engel before insert on oyun.kht_seyirci for each row execute function oyun.baglanti_engel_trg('user_id')$t$;
    execute $t$create or replace trigger baglanti_engel before insert or update of ad on oyun.kht_masa for each row when (new.ad is not null) execute function oyun.baglanti_engel_trg('a','ad')$t$;
  end if;
  if to_regprocedure('oyun.gozalti_yazi_engel_trg()') is not null then execute $t$create or replace trigger gozalti_yazi_engel before insert on oyun.kht_seyirci for each row execute function oyun.gozalti_yazi_engel_trg('user_id')$t$; end if;
  if to_regprocedure('oyun.tg_mod_ifsa()') is not null then execute $t$create or replace trigger mod_ifsa before insert on oyun.kht_seyirci for each row execute function oyun.tg_mod_ifsa()$t$; end if;
end $g$;

-- Masayı kim görür: oyuncular ve davetliler her zaman; ötekiler yalnız izlenir masayı.
create or replace function oyun.kht_bakar(m oyun.kht_masa, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select coalesce(m.izlenir, true) or u = m.a or u is not distinct from m.b or exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = u) $f$;
create or replace function oyun.kht_json(m oyun.kht_masa, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', m.id, 'hedef', m.hedef, 'davetli', m.davetli, 'durum', m.durum, 'a', oyun.kht_kisi(m.a), 'b', oyun.kht_kisi(m.b),
    'ben', case u when m.a then 0 when m.b then 1 end, 'skor', jsonb_build_array(m.skor_a, m.skor_b), 'konum', to_jsonb(m.konum), 'sira', m.sira, 'zar', to_jsonb(m.zar), 'el', m.el, 'n', m.n, 'gunluk', m.gunluk, 'soz', m.soz,
    'kalan', case when m.durum = 'oyunda' then round(greatest(0, extract(epoch from m.son_at - clock_timestamp()))::numeric, 1) end, 'sn', (select hamle_sn from oyun.kht_ayar where id),
    'izleyen', (select count(*) from oyun.kht_izle z where z.masa_id = m.id and z.son > clock_timestamp() - interval '100 seconds'), 'kazanan', m.kazanan, 'neden', m.neden, 'sayilir', m.sayilir)
  || jsonb_build_object('ad', m.ad, 'izlenir', m.izlenir, 'tepki', to_jsonb(m.tepki),
    'cagrilan', case when u = m.a and m.durum = 'bekliyor' then coalesce((select jsonb_agg(oyun.kht_kisi(d.user_id) || jsonb_build_object('red', d.red) order by d.zaman) from oyun.kht_davet d where d.masa_id = m.id), '[]'::jsonb) end,
    'seyirci', case when m.durum = 'bitti' or (u <> m.a and u is distinct from m.b) then
        (select case when s.seyirci then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id)
           from (select * from oyun.kht_seyirci k where k.masa_id = m.id and not k.gizli and (u is null or not oyun.engelli(u, k.user_id)) order by k.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end from oyun.kht_ayar s where s.id) end) $f$;
create or replace function oyun.kht_cagir(m oyun.kht_masa, p oyun.profiller, p_kad text) returns void language plpgsql volatile set search_path = '' as $f$
declare h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi();
begin
  if h.id = p.id then raise exception 'Kendini davet edemezsin.'; end if;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if not oyun.kht_gorur(h.id) then raise exception 'Oyun Salonu bu oyuncuya henüz açık değil.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.kht_tercih where user_id = h.id and davet_yok > t) then raise exception 'Bu oyuncu bugün davet almıyor.'; end if;
  if exists (select 1 from oyun.kht_masa where durum = 'oyunda' and h.id in (a, b)) then raise exception 'Bu oyuncu şu an başka bir masada oynuyor.'; end if;
  if exists (select 1 from oyun.kht_davet where masa_id = m.id and user_id = h.id) then raise exception 'Bu oyuncuyu bu masaya zaten davet ettin.'; end if;
  if (select count(*) from oyun.kht_davet where davet_eden = p.id and zaman > t - interval '24 hours') >= (select davet_gunluk from oyun.kht_ayar where id) then raise exception 'Bugünlük davet hakkın doldu.'; end if;
  if (select count(*) from oyun.kht_davet where davet_eden = p.id and user_id = h.id and zaman > t - interval '1 hour') >= 2 then raise exception 'Bu oyuncuyu son bir saatte iki kez davet ettin. Biraz bekle.'; end if;
  insert into oyun.kht_davet(masa_id, user_id, davet_eden, zaman) values (m.id, h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s seni tavlaya çağırıyor. Sohbet › Oyun Salonu''ndan masaya oturabilirsin.', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)));
  perform oyun.canli_sinyal('kutu:' || h.id);   -- açık telefonda çağrı kartı hemen çıksın
end $f$;

-- Lobideki kartlarda "N kişi" yazısı. Sonraki oyunların dosyaları bu işlevi genişletir.
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$ select '{}'::jsonb $f$;
revoke all on function oyun.salon_sayilar() from public, anon, authenticated;
-- Oyuncunun lobide göreceği oyunlar (sonraki oyunların dosyaları genişletir)
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$ select oyunlar from oyun.kht_ayar where id $f$;
revoke all on function oyun.salon_oyunlar(uuid) from public, anon, authenticated;
create or replace function oyun.salon_ek(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select '{}'::jsonb $f$;   -- parti oyunlarının odaları, davetleri (zz_20261228_parti_oyunlari.sql)
create or replace function oyun.salon_mesgul(u uuid) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.kht_masa q where q.durum = 'oyunda' and u in (q.a, q.b)) $f$;
revoke all on function oyun.salon_sayilar(), oyun.salon_ek(uuid), oyun.salon_mesgul(uuid) from public, anon, authenticated;
create or replace function public.kht_salon() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.kht_ayar; v_deneme boolean;
begin
  if not oyun.kht_gorur(p.id) then return jsonb_build_object('gorunur', false); end if;
  select * into s from oyun.kht_ayar where id; v_deneme := exists (select 1 from oyun.kht_deneme where user_id = p.id);
  return jsonb_build_object('gorunur', true, 'acik', s.acik, 'salon', s.salon or v_deneme, 'oyunlar', to_jsonb(oyun.salon_oyunlar(p.id)), 'sayilar', oyun.salon_sayilar(), 'sahip', exists (select 1 from oyun.kht_deneme where user_id = p.id and sahip),
    'deneme', case when exists (select 1 from oyun.kht_deneme where user_id = p.id and sahip) then (select jsonb_agg(oyun.kht_kisi(user_id) order by eklenme) from oyun.kht_deneme) end,
    'davetYok', exists (select 1 from oyun.kht_tercih where user_id = p.id and davet_yok > t),
    'masam', (select jsonb_build_object('id', id, 'durum', durum) from oyun.kht_masa where durum in ('bekliyor','oyunda') and p.id in (a, b) limit 1),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('masa', q.id, 'kim', oyun.kht_kisi(q.a), 'hedef', q.hedef, 'ad', q.ad) order by d.zaman desc) from oyun.kht_davet d join oyun.kht_masa q on q.id = d.masa_id and q.durum = 'bekliyor' where d.user_id = p.id and not d.red and d.zaman > t - interval '1 day'), '[]'::jsonb),
    'sayi', (select jsonb_build_object('masa', count(*) filter (where q.durum = 'oyunda'), 'kisi', count(*) + count(q.b), 'izleyen', (select count(distinct z.user_id) from oyun.kht_izle z join oyun.kht_masa y on y.id = z.masa_id and y.durum = 'oyunda' where z.son > clock_timestamp() - interval '100 seconds')) from oyun.kht_masa q where q.durum in ('bekliyor','oyunda')),
    'masalar', coalesce((select jsonb_agg(x.j order by x.s, x.id desc) from (
        select q.id, (q.durum <> 'bekliyor')::int s, jsonb_build_object('id', q.id, 'durum', q.durum, 'hedef', q.hedef, 'ad', q.ad, 'a', oyun.kht_kisi(q.a), 'b', oyun.kht_kisi(q.b), 'skor', jsonb_build_array(q.skor_a, q.skor_b),
            'izleyen', (select count(*) from oyun.kht_izle z where z.masa_id = q.id and z.son > clock_timestamp() - interval '100 seconds')) j
          from oyun.kht_masa q where q.durum in ('bekliyor','oyunda') and q.a <> p.id and q.b is distinct from p.id
           and case when q.durum = 'oyunda' then q.izlenir else not q.davetli and q.gorulme > clock_timestamp() - interval '3 minutes' end order by (q.durum <> 'bekliyor'), q.id desc limit 40) x), '[]'::jsonb),
    'benim', (select jsonb_build_object('puan', puan, 'g', g, 'k', k, 'mars', mars) from oyun.kht_puan where user_id = p.id and donem = date '2000-01-01')) || oyun.salon_ek(p.id);
end $f$;
-- Eski ekranın çağrısı: davetli masa izlenmez açılır (önceki davranış).
create or replace function public.kht_ac(p_hedef int, p_davetli boolean default false, p_kad text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp();
begin
  if p_hedef is null or p_hedef not in (1,3,5) then raise exception 'Maç uzunluğu 1, 3 ya da 5 olabilir.'; end if;
  perform oyun.kht_kilit(p.id); perform oyun.kht_bos(p.id);
  insert into oyun.kht_masa(hedef, davetli, izlenir, a, olusturma, gorulme) values (p_hedef, coalesce(p_davetli, false), not coalesce(p_davetli, false), p.id, t, t) returning * into m;
  if nullif(btrim(p_kad), '') is not null then perform oyun.kht_cagir(m, p, p_kad); end if;
  perform oyun.canli_sinyal('yayin:kht:salon');
  return oyun.kht_json(m, p.id);
end $f$;
create or replace function public.kht_oda_ac(p_hedef int, p_davetli boolean default false, p_izlenir boolean default true, p_ad text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp(); v_ad text := nullif(btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')), '');
begin
  if p_hedef is null or p_hedef not in (1,3,5) then raise exception 'Maç uzunluğu 1, 3 ya da 5 olabilir.'; end if;
  if v_ad is not null then
    if char_length(v_ad) > 28 then raise exception 'Oda adı en fazla 28 karakter olabilir.'; end if;
    if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then v_ad := null; else v_ad := oyun.metin_temizle(v_ad, 28); end if;
  end if;
  perform oyun.kht_kilit(p.id); perform oyun.kht_bos(p.id);
  insert into oyun.kht_masa(hedef, davetli, izlenir, ad, a, olusturma, gorulme) values (p_hedef, coalesce(p_davetli, false), coalesce(p_izlenir, true), v_ad, p.id, t, t) returning * into m;
  perform oyun.canli_sinyal('yayin:kht:salon');
  return oyun.kht_json(m, p.id);
end $f$;
create or replace function public.kht_masa(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp();
begin
  select * into m from oyun.kht_masa where id = p_masa;
  if m.id is null then raise exception 'Masa bulunamadı.'; end if;
  if not oyun.kht_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if m.durum = 'oyunda' and m.son_at < t then perform oyun.kht_sure(m.id); select * into m from oyun.kht_masa where id = p_masa; end if;
  if m.durum = 'bekliyor' and m.a = p.id and m.gorulme < t - interval '15 seconds' then update oyun.kht_masa set gorulme = t where id = m.id and durum = 'bekliyor'; end if;
  if m.durum = 'oyunda' and p.id <> m.a and p.id <> m.b then
    insert into oyun.kht_izle as z (masa_id, user_id, son) values (m.id, p.id, t) on conflict (masa_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '40 seconds';
  end if;
  return oyun.kht_json(m, p.id);
end $f$;
create or replace function public.kht_soz(p_masa bigint, p_kod int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp(); s jsonb;
begin
  if p_kod is null or p_kod not between 0 and 11 then raise exception 'Söz bulunamadı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an söz söyleyemezsin.'; end if;
  select * into m from oyun.kht_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if not oyun.kht_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if exists (select 1 from jsonb_array_elements(m.soz) q where q ->> 'kad' = p.kad and (q ->> 'z')::numeric > extract(epoch from t) - case when p.id in (m.a, m.b) then 4 else 20 end) then raise exception 'Biraz bekle, sonra yeniden söyle.'; end if;
  s := m.soz || jsonb_build_array(jsonb_build_object('kad', p.kad, 'ad', oyun.kht_kisi(p.id) ->> 'ad', 'o', case p.id when m.a then 0 when m.b then 1 end, 'k', p_kod, 'z', round(extract(epoch from t)::numeric, 1)));
  while jsonb_array_length(s) > 8 loop s := s - 0; end loop;
  update oyun.kht_masa set soz = s where id = m.id; perform oyun.kht_sinyal(m.id, false);
end $f$;
-- Tepki sayaçları: 0 alkış, 1 vay be, 2 güldüm, 3 çay ver. Yalnız izleyen basar; oyuncular sayıyı görür.
create or replace function public.kht_tepki(p_masa bigint, p_kod int) returns int[] language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; v int[]; t timestamptz := clock_timestamp();
begin
  if p_kod is null or p_kod not between 0 and 3 then raise exception 'Tepki bulunamadı.'; end if;
  select * into m from oyun.kht_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) or not oyun.kht_bakar(m, p.id) then raise exception 'Tepkiyi yalnız izleyenler verir.'; end if;
  update oyun.kht_izle set tepki = t where masa_id = m.id and user_id = p.id and (tepki is null or tepki < t - interval '3 seconds');
  if not found then return m.tepki; end if;
  update oyun.kht_masa set tepki[p_kod + 1] = tepki[p_kod + 1] + 1 where id = m.id returning tepki into v;
  perform oyun.kht_sinyal(m.id, false); return v;
end $f$;
alter table oyun.kht_izle add column if not exists tepki timestamptz;
create or replace function public.kht_seyirci_yaz(p_masa bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; t timestamptz := clock_timestamp(); v text;
begin
  if not (select seyirci from oyun.kht_ayar where id) then raise exception 'Seyirci sohbeti şu an kapalı.'; end if;
  select * into m from oyun.kht_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) then raise exception 'Oynarken seyirci sohbetine yazamazsın.'; end if;
  if not oyun.kht_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') then raise exception 'Şu an mesaj gönderemezsin.'; end if;
  perform oyun.yazabilir_mi(p, oyun.simdi());
  perform pg_advisory_xact_lock(hashtextextended('khts:' || p.id, 0));
  if exists (select 1 from oyun.kht_seyirci where user_id = p.id and zaman > t - interval '3 seconds') or (select count(*) from oyun.kht_seyirci where user_id = p.id and zaman > t - interval '1 minute') >= 10 then raise exception 'Çok hızlı yazıyorsun, birkaç saniye bekle.'; end if;
  v := oyun.metin_temizle(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), 140);
  insert into oyun.kht_seyirci(masa_id, user_id, metin, zaman) values (m.id, p.id, v, t);
  perform oyun.kht_sinyal(m.id, false);
end $f$;
-- Davet listesi: çevrimiçi oyuncular. tur: hepsi | parti (kendi partim) | rakip (son 30 günde oynadıklarım)
create or replace function public.kht_cevrimici(p_tur text default 'hepsi') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); t timestamptz := oyun.simdi(); r uuid[];
begin
  if p_tur = 'rakip' then
    select array_agg(x.u) into r from (select case when q.a = p.id then q.b else q.a end u, max(q.bitis) z from oyun.kht_masa q where q.durum = 'bitti' and (q.a = p.id or q.b = p.id) group by 1 order by 2 desc limit 60) x;
  end if;
  return coalesce((select jsonb_agg(x.j order by x.s, x.son desc) from (
    select h.son_gorulme son, case when h.son_gorulme > t - interval '15 minutes' then 0 else 1 end s,
      jsonb_build_object('kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad), 'il', i.ad, 'acik', h.son_gorulme > t - interval '15 minutes',
        'oyunda', oyun.salon_mesgul(h.id), 'kapali', exists (select 1 from oyun.kht_tercih c where c.user_id = h.id and c.davet_yok > t)) j
      from oyun.profiller h left join oyun.iller i on i.id = h.il_id
     where not coalesce(h.yasakli, false) and h.id <> p.id and not oyun.engelli(h.id, p.id) and not oyun.engelli(p.id, h.id)
       and case p_tur when 'rakip' then h.id = any(r) when 'parti' then p.parti_id is not null and h.parti_id = p.parti_id and h.son_gorulme > t - interval '15 minutes' else h.son_gorulme > t - interval '15 minutes' end
     order by h.son_gorulme desc limit 120) x), '[]'::jsonb);
end $f$;
-- Açık telefona düşen kart (kutu sinyaliyle sorulur): başlayan masam ya da bekleyen son davet
create or replace function public.kht_davetim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.kht_masa; e jsonb; v jsonb;
begin
  if not oyun.kht_gorur(p.id) then return null; end if;
  e := oyun.salon_ek(p.id) -> 'parti'; if e -> 'masam' ->> 'durum' = 'oyunda' then return jsonb_build_object('oda', e -> 'masam' -> 'id', 'oyun', e -> 'masam' -> 'oyun', 'basladi', true); end if;
  select * into m from oyun.kht_masa where durum = 'oyunda' and p.id in (a, b) limit 1;
  if m.id is not null then return jsonb_build_object('masam', m.id, 'kim', oyun.kht_kisi(case when m.a = p.id then m.b else m.a end), 'hedef', m.hedef); end if;
  v := (select jsonb_build_object('masa', q.id, 'kim', oyun.kht_kisi(q.a), 'hedef', q.hedef, 'ad', q.ad) from oyun.kht_davet d join oyun.kht_masa q on q.id = d.masa_id and q.durum = 'bekliyor' and q.gorulme > clock_timestamp() - interval '90 seconds'
    where d.user_id = p.id and not d.red and d.zaman > oyun.simdi() - interval '10 minutes' order by d.zaman desc limit 1);
  return coalesce(v, (select q from jsonb_array_elements(e -> 'davet') q where (q ->> 's')::int < 600 limit 1));
end $f$;
-- Masa açan başka ekrandaysa rakibinin oturduğunu hemen görsün
create or replace function oyun.kht_basla(m oyun.kht_masa, u uuid) returns oyun.kht_masa language plpgsql volatile set search_path = '' as $f$
begin m.b := u; m.durum := 'oyunda'; m.baslama := oyun.simdi(); m := oyun.kht_el(m); perform oyun.kht_kaydet(m); perform oyun.kht_sinyal(m.id, true); perform oyun.canli_sinyal('kutu:' || m.a); return m; end $f$;
create or replace function public.kht_davet_kapat(p_kapat boolean default true) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); g timestamptz := ((oyun.simdi() at time zone 'Europe/Istanbul')::date + 1)::timestamp at time zone 'Europe/Istanbul';
begin
  insert into oyun.kht_tercih(user_id, davet_yok) values (p.id, case when p_kapat then g end) on conflict (user_id) do update set davet_yok = excluded.davet_yok;
  if p_kapat then update oyun.kht_davet set red = true where user_id = p.id and not red; end if;
end $f$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'kht\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'kht\_%' or p.proname like 'tvl\_%') loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
