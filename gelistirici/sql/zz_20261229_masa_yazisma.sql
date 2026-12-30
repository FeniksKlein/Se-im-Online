-- 29-30.12.2026 · MASADA YAZIŞMA (101, düz okey, tavla): aynı masada oynayanlar birbirine yazar. Ercan, 30.12: "101 oyununa sohbet özelliği gelsin"
-- Canlı migration: masa_yazisma_kapali_20261229 (bu dosyanın aynısı; kapalı kurulmuştu), açılışı 30.12.2026.
-- zz_20261229_okey.sql'den SONRA çalışır: yo_json, po_json, kht_json ve salon_sikayet_et'i yerinde yamalar. O dosyalar yeniden çalışırsa bu da ardından çalıştırılmalı.
-- KALICI KURALLAR
--  1) Masadakilerin yazısını yalnız masadakiler, seyircinin yazısını yalnız seyirciler görür (oyun bitene kadar). oyuncu=true: masadakinin yazısı.
--  2) Bilgisayara karşı masada (tek) yazışma yok. Susturulan yazamaz; küfür, hakaret, tehdit, nefret süzgeci po_yazi'dedir. Engellenen oyuncunun yazısı gelmez.
--  3) Şikâyet salon_sikayet_et ile gider, moderatör ekranında "masadaki yazışma" diye görünür.
-- Açma: update oyun.kht_ayar set masa_yazi = true;   Kapatma: update oyun.kht_ayar set masa_yazi = false; (düğme telefonlardan kendiliğinden kalkar)
alter table oyun.kht_ayar add column if not exists masa_yazi boolean not null default false;
alter table oyun.po_seyirci add column if not exists oyuncu boolean not null default false;
alter table oyun.kht_seyirci add column if not exists oyuncu boolean not null default false;

create or replace function oyun.masa_yaz_denet(p oyun.profiller, p_metin text) returns text language plpgsql volatile set search_path = '' as $f$
declare t timestamptz := clock_timestamp();
begin
  if not (select masa_yazi from oyun.kht_ayar where id) then raise exception 'Masada yazışma şu an kapalı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') then raise exception 'Şu an mesaj gönderemezsin.'; end if; perform oyun.yazabilir_mi(p, oyun.simdi());
  perform pg_advisory_xact_lock(hashtextextended('khts:' || p.id, 0));
  if exists (select 1 from oyun.po_seyirci where user_id = p.id and zaman > t - interval '3 seconds') or exists (select 1 from oyun.kht_seyirci where user_id = p.id and zaman > t - interval '3 seconds')
    or (select count(*) from oyun.po_seyirci where user_id = p.id and zaman > t - interval '1 minute') + (select count(*) from oyun.kht_seyirci where user_id = p.id and zaman > t - interval '1 minute') >= 10 then raise exception 'Çok hızlı yazıyorsun, birkaç saniye bekle.'; end if;
  return oyun.po_yazi(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), 140, false);
end $f$;
-- Okey ve 101
create or replace function public.po_masa_yaz(p_oda bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; m text;
begin
  select * into o from oyun.po_oda where id = p_oda; if o.id is null or o.durum <> 'oyunda' then raise exception 'Bu oyun bitti.'; end if;
  if not oyun.ok_mu(o.oyun) or coalesce((o.veri ->> 'tek')::boolean, false) then raise exception 'Bu masada yazışma yok.'; end if;
  if not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id and acik) then raise exception 'Masaya yalnız oynayanlar yazabilir.'; end if;
  m := oyun.masa_yaz_denet(p, p_metin); insert into oyun.po_seyirci(oda_id, user_id, metin, zaman, oyuncu) values (o.id, p.id, m, clock_timestamp(), true); perform oyun.po_sinyal(o.id, false);
end $f$;
-- Tavla
create or replace function public.kht_masa_yaz(p_masa bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); m oyun.kht_masa; v text;
begin
  select * into m from oyun.kht_masa where id = p_masa; if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id is distinct from m.a and p.id is distinct from m.b then raise exception 'Masaya yalnız oynayanlar yazabilir.'; end if;
  v := oyun.masa_yaz_denet(p, p_metin); insert into oyun.kht_seyirci(masa_id, user_id, metin, zaman, oyuncu) values (m.id, p.id, v, clock_timestamp(), true); perform oyun.kht_sinyal(m.id, false);
end $f$;
-- Oynayanın gördüğü son 30 yazı; k: koltuk (tavlada 0 kuran, 1 rakip). Yazışma kapalıysa null (ekran düğmeyi göstermez).
create or replace function oyun.po_masa_yazilari(p_oda bigint, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select case when a.masa_yazi then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'k', (select min(y.koltuk) from oyun.po_uye y where y.oda_id = p_oda and y.user_id = q.user_id), 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id)
    from (select * from oyun.po_seyirci z where z.oda_id = p_oda and z.oyuncu and not z.gizli and not oyun.engelli(u, z.user_id) order by z.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end from oyun.kht_ayar a where a.id $f$;
create or replace function oyun.kht_masa_yazilari(m oyun.kht_masa, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select case when a.masa_yazi then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'k', case when q.user_id = m.a then 0 else 1 end, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id)
    from (select * from oyun.kht_seyirci z where z.masa_id = m.id and z.oyuncu and not z.gizli and not oyun.engelli(u, z.user_id) order by z.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end from oyun.kht_ayar a where a.id $f$;

-- Yürürlükteki işlevlerde yerinde yama; yeniden çalışınca bir şey değişmez, aranan yer yoksa durur
do $y$
declare r record; d text; n int;
begin
  for r in select * from (values
    ('oyun.yo_json(oyun.po_oda,uuid)', 'where z.oda_id = o.id and not z.gizli', 'where z.oda_id = o.id and not z.oyuncu and not z.gizli'),
    ('oyun.po_json(oyun.po_oda,uuid)', 'where k.oda_id = o.id and not k.gizli', 'where k.oda_id = o.id and not k.oyuncu and not k.gizli'),
    ('oyun.kht_json(oyun.kht_masa,uuid)', 'where k.masa_id = m.id and not k.gizli', 'where k.masa_id = m.id and not k.oyuncu and not k.gizli'),
    ('oyun.kht_json(oyun.kht_masa,uuid)', '''tepki'', to_jsonb(m.tepki),', '''tepki'', to_jsonb(m.tepki), ''yazi'', case when m.durum = ''oyunda'' and (u = m.a or u = m.b) then oyun.kht_masa_yazilari(m, u) end,'),
    ('oyun.yo_json(oyun.po_oda,uuid)', 'if oyun.ok_mu(o.oyun) then return oyun.ok_json(o, k, j); end if;', 'if oyun.ok_mu(o.oyun) then return oyun.ok_json(o, k, j) || case when k is not null and o.durum in (''oyunda'',''bitti'') and not coalesce((v ->> ''tek'')::boolean, false) then jsonb_build_object(''yazi'', oyun.po_masa_yazilari(o.id, u)) else ''{}''::jsonb end; end if;'),
    ('public.salon_sikayet_et(bigint,integer,integer,integer,text,text,bigint)', '''Oda '' || o.id || '', seyirci sohbeti''', '''Oda '' || o.id || case when z.oyuncu then '', masadaki yazışma'' else '', seyirci sohbeti'' end'),
    ('public.salon_sikayet_et(bigint,integer,integer,integer,text,text,bigint)', 'from oyun.po_seyirci where oda_id = o.id and id <= z.id + 3', 'from oyun.po_seyirci where oda_id = o.id and oyuncu = z.oyuncu and id <= z.id + 3')
  ) t(ad, eski, yeni) loop
    d := pg_get_functiondef(r.ad::regprocedure); continue when position(r.yeni in d) > 0;
    n := (length(d) - length(replace(d, r.eski, ''))) / length(r.eski);
    if n <> 1 then raise exception '% içinde aranan yer % kez bulundu: %', r.ad, n, left(r.eski, 60); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $y$;
revoke all on function oyun.masa_yaz_denet(oyun.profiller, text), oyun.po_masa_yazilari(bigint, uuid), oyun.kht_masa_yazilari(oyun.kht_masa, uuid) from public, anon, authenticated;
revoke all on function public.po_masa_yaz(bigint, text), public.kht_masa_yaz(bigint, text) from public, anon; grant execute on function public.po_masa_yaz(bigint, text), public.kht_masa_yaz(bigint, text) to authenticated;
