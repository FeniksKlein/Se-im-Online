-- 31.12.2026 · ÖNERİ PAKETİ 3 (görünüm): 28 dernek logosu (şirketler 7 Ocak), 66 parti eşyaları ve tuğra, 67 duruş, 68 haki palto ve kasket. Yinelenebilir.
set local lock_timeout = '4s';

/* ---------- 68 haki palto ve kasket ---------- */
alter table oyun.krk_urun drop constraint if exists krk_urun_yuva_check;
alter table oyun.krk_urun add constraint krk_urun_yuva_check check (yuva in ('ust','alt','ayak','gozluk','kravat','ortu','kolye','canta','sapka'));
update oyun.krk_urun set renkler = renkler || '[{"k":"t_e25d","t":"#625c3c","ad":"Haki"}]'::jsonb where kod = 'e25' and position('t_e25d' in renkler::text) = 0;
insert into oyun.krk_urun(kod, ad, marka, kat, cins, yuva, fiyat, aciklama, renkler, sira, kap, yeni, aktif)
  select x.k, 'Kasket', 'Kordon Aksesuar', 'aks', x.c, 'sapka', 24500, 'Balıksırtı yün, kısa siperlik. Kabarık saç şapkanın altında kısa görünür.',
    '[{"k":"kasket_haki","t":"#96905f","ad":"Haki"},{"k":"kasket_gri","t":"#8c8c92","ad":"Gri"},{"k":"kasket_kahve","t":"#8e6848","ad":"Kahve"}]'::jsonb, -40, false, true, true
  from (values ('esk','e'), ('ksk','k')) x(k, c) on conflict (kod) do nothing;
create or replace function oyun.krk_kod(k oyun.krk, g jsonb) returns text language sql stable set search_path = '' as $f$
  select 'K1~' || k.yuz || '~' || k.ten || '~' || k.sac || '~' || k.sac_renk || '~' || k.sakal || '~' ||
    (select string_agg(coalesce((g -> y ->> 0) || '.' || (g -> y ->> 1), ''), '~' order by n)
     from unnest(array['ust','alt','ayak','gozluk','kravat','ortu','kolye','canta']) with ordinality z(y, n)) ||
    case when g ? 'sapka' then '~' || coalesce(k.goz::text, '') || '~' || (g -> 'sapka' ->> 0) || '.' || (g -> 'sapka' ->> 1) else coalesce('~' || k.goz, '') end $f$;
select oyun_yonetim.yama('oyun.afis_dogrula(jsonb)', $a$(~([a-z0-9]{1,10}[.][0-9])?){8}(~[0-7])?)$'$a$, $b$(~([a-z0-9]{1,10}[.][0-9])?){8}(~[0-7]?(~[a-z0-9]{1,10}[.][0-9])?)?)$'$b$);

/* ---------- 66 parti bayrağı, parti logosu, tuğra · 67 duruş ---------- */
alter table oyun.krk_oda_urun drop constraint if exists krk_oda_urun_yer_check;
alter table oyun.krk_oda_urun add constraint krk_oda_urun_yer_check check (yer in ('duvar','perde','sol','orta','koltuk','masa','bayrak','yer','masa_sol','masa_orta','masa_sag','masa_on','isimlik','parti'));
insert into oyun.krk_oda_urun(kod, ad, yer, fiyat, aciklama, ucretsiz, yeni, sira, aktif) values
  ('bayrak_parti', 'Parti bayrağı (direkli)', 'parti', 0, 'Türk bayrağının karşısında durur. Partinin rengini ve logosunu taşır, parti değişince kendiliğinden değişir. Partin yoksa odada görünmez.', false, true, -42, true),
  ('sol_logo', 'Parti logosu (çerçeveli)', 'sol', 0, 'Altın çerçeveli. Parti değişince kendiliğinden değişir. Partin yoksa odada görünmez.', false, true, -41, true),
  ('sol_tugra', 'Tablo: Tuğra', 'sol', 48000, 'Zümrüt zemine altın yaldız. Oyuna özel çizim, belli bir padişahın tuğrası değildir.', false, true, -40, true)
  on conflict (kod) do nothing;
create or replace function oyun.krk_parti(u uuid) returns jsonb language sql stable security definer set search_path = '' as $f$
  select jsonb_build_object('renk', pa.renk, 'amblem', pa.amblem, 'kisa', pa.kisa) from oyun.profiller p join oyun.partiler pa on pa.id = p.parti_id and not pa.kapali where p.id = u $f$;
/* Oda düzenine sahibinin partisi eklenir (yalnız odada parti eşyası varsa); çizen: karakter.js partiCiz */
create or replace function oyun.krk_yer(u uuid, y jsonb) returns jsonb language sql stable security definer set search_path = '' as $f$
  select case when y ? 'parti' or y ->> 'sol' = 'sol_logo' then y || coalesce(jsonb_build_object('_parti', oyun.krk_parti(u)), '{}'::jsonb) else y end $f$;
create or replace function public.krk_oda(p_yerlesim jsonb) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); y text; v text;
begin
  if p_yerlesim is null or jsonb_typeof(p_yerlesim) <> 'object' then raise exception 'Oda düzeni okunamadı.'; end if;
  p_yerlesim := p_yerlesim - '_parti';
  if (select count(*) from jsonb_object_keys(p_yerlesim)) > 15 then raise exception 'Oda düzeni okunamadı.'; end if;
  if p_yerlesim ? 'poz' and coalesce(p_yerlesim ->> 'poz', '') not in ('p2','p3','p4') then p_yerlesim := p_yerlesim - 'poz'; end if;
  for y, v in select key, value from jsonb_each_text(p_yerlesim) where key <> 'poz' loop
    if not exists (select 1 from oyun.krk_oda_urun o join oyun.krk_oda_esya e on e.urun = o.kod and e.user_id = p.id where o.kod = v and o.yer = y) then raise exception 'Bu eşya sende yok ya da buraya konmaz.'; end if;
  end loop;
  if not (p_yerlesim ?& array['duvar','perde','koltuk','masa']) then raise exception 'Duvar, perde, koltuk ve masa boş kalamaz.'; end if;
  update oyun.krk_oda set yerlesim = p_yerlesim, guncelleme = oyun.simdi() where user_id = p.id;
  return p_yerlesim;
end $f$;
select oyun_yonetim.yama('oyun.krk_ozet(uuid)', $a$'oda', o.yerlesim,$a$, $b$'oda', o.yerlesim || coalesce(jsonb_build_object('_parti', oyun.krk_parti(u)), '{}'::jsonb),$b$);
select oyun_yonetim.yama('public.krk_makam(text)', $a$'oda', o.yerlesim,$a$, $b$'oda', oyun.krk_yer(h.id, o.yerlesim),$b$);
select oyun_yonetim.yama('public.krk_foto_yanit(bigint,boolean)', $a$'oda', (select yerlesim from oyun.krk_oda where user_id = f.sahip)$a$, $b$'oda', (select oyun.krk_yer(f.sahip, yerlesim) from oyun.krk_oda where user_id = f.sahip)$b$);
select oyun_yonetim.yama('public.cicek_kapi(text)', $a$'oda', (select o.yerlesim from oyun.krk_oda o where o.user_id = h.id)$a$, $b$'oda', (select oyun.krk_yer(h.id, o.yerlesim) from oyun.krk_oda o where o.user_id = h.id)$b$) where to_regprocedure('public.cicek_kapi(text)') is not null;

/* ---------- 28 dernek ve şirket logosu (moderatör onaylı; dosyalar parti-logo kovasında k/<id>/…) ---------- */
create table if not exists oyun.kurum_logo(id bigint generated always as identity primary key, tur text not null check (tur in ('dernek','sirket')), kurum_id bigint not null, gonderen uuid not null references oyun.profiller(id) on delete cascade, yol text not null unique,
  durum text not null default 'yukleniyor' check (durum in ('yukleniyor','bekliyor','kabul','ret','iptal','kaldirildi','degisti')), zaman timestamptz not null default now(), gonderim_at timestamptz, karar_veren uuid references oyun.profiller(id) on delete set null, karar_at timestamptz, neden text, boyut bigint);
create unique index if not exists kurum_logo_tek_bekleyen on oyun.kurum_logo(tur, kurum_id) where durum in ('yukleniyor','bekliyor');
create unique index if not exists kurum_logo_tek_kabul on oyun.kurum_logo(tur, kurum_id) where durum = 'kabul';
create index if not exists kurum_logo_kurum on oyun.kurum_logo(tur, kurum_id, id desc); create index if not exists kurum_logo_durum_ix on oyun.kurum_logo(durum, id desc); create index if not exists kurum_logo_gonderen on oyun.kurum_logo(gonderen); create index if not exists kurum_logo_veren on oyun.kurum_logo(karar_veren);
alter table oyun.kurum_logo enable row level security; revoke all on oyun.kurum_logo from public, anon, authenticated;
create or replace function oyun.kurum_logo_acilis(p_tur text) returns timestamptz language sql immutable set search_path = '' as $f$ select case p_tur when 'sirket' then timestamptz '2027-01-07 12:00+03' else timestamptz '2026-12-31 00:00+03' end $f$;
create or replace function oyun.kurum_logo_yetki(p_tur text, p_id bigint, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select case p_tur when 'dernek' then exists (select 1 from oyun.dernekler d where d.id = p_id and not d.kapali and d.baskan = u) when 'sirket' then exists (select 1 from oyun.sirketler s where s.id = p_id and s.aktif) and coalesce(oyun.sirket_yonetici_mi(p_id, u), false) else false end $f$;
create or replace function oyun.kurum_logo_ad(p_tur text, p_id bigint) returns text language sql stable set search_path = '' as $f$
  select case p_tur when 'dernek' then (select ad from oyun.dernekler where id = p_id) else (select ad from oyun.sirketler where id = p_id) end $f$;
create or replace function public.kurum_logo_durum(p_tur text, p_id bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); y boolean := oyun.kurum_logo_yetki(p_tur, p_id, p.id); k oyun.kurum_logo; b oyun.kurum_logo; s oyun.kurum_logo; e text; ad text := oyun.kurum_logo_ad(p_tur, p_id);
begin
  if ad is null then raise exception 'Kurum bulunamadı.'; end if;
  select * into k from oyun.kurum_logo where tur = p_tur and kurum_id = p_id and durum = 'kabul';
  select * into b from oyun.kurum_logo where tur = p_tur and kurum_id = p_id and durum = 'bekliyor';
  select * into s from oyun.kurum_logo where tur = p_tur and kurum_id = p_id and durum in ('kabul','ret','kaldirildi') order by id desc limit 1;
  e := case when not y then case p_tur when 'dernek' then 'Logoyu dernek başkanı yükler.' else 'Logoyu şirketin yöneticisi yükler.' end
    when oyun.simdi() < oyun.kurum_logo_acilis(p_tur) then format('Şirket logosu %s günü açılıyor.', to_char(oyun.kurum_logo_acilis(p_tur) at time zone 'Europe/Istanbul', 'DD.MM.YYYY'))
    when b.id is not null then 'Gönderdiğin logo moderatör incelemesinde.'
    when (select count(*) from oyun.kurum_logo where tur = p_tur and kurum_id = p_id and gonderim_at > now() - interval '24 hours') >= 3 then '24 saatte en çok 3 logo gönderilebilir. Biraz sonra yeniden dene.'
    when k.karar_at > now() - interval '30 days' then format('Logo ayda bir değiştirilir. Sonraki tarih: %s.', to_char((k.karar_at + interval '30 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY')) end;
  return jsonb_build_object('tur', p_tur, 'id', p_id, 'ad', ad, 'yetki', y, 'engel', e, 'gonderebilir', e is null, 'bayt', 1048576, 'yol', k.yol,
    'bekleyen', case when y and b.id is not null then jsonb_build_object('yol', b.yol, 'zaman', b.gonderim_at) end, 'son', case when y and s.id is not null then jsonb_build_object('durum', s.durum, 'neden', s.neden) end);
end $f$;
create or replace function public.kurum_logo_hazirla(p_tur text, p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); d jsonb; y text; v bigint;
begin
  perform pg_advisory_xact_lock(74141, hashtext(p_tur || p_id));
  if not oyun.kurum_logo_yetki(p_tur, p_id, p.id) then raise exception '%', public.kurum_logo_durum(p_tur, p_id) ->> 'engel'; end if;
  update oyun.kurum_logo set durum = 'iptal', karar_at = now(), neden = 'Yükleme tamamlanmadı' where tur = p_tur and kurum_id = p_id and durum = 'yukleniyor';
  d := public.kurum_logo_durum(p_tur, p_id); if d ->> 'engel' is not null then raise exception '%', d ->> 'engel'; end if;
  y := 'k/' || p_id || '/' || replace(gen_random_uuid()::text, '-', '') || '.png';
  insert into oyun.kurum_logo(tur, kurum_id, gonderen, yol) values (p_tur, p_id, p.id, y) returning id into v;
  return jsonb_build_object('id', v, 'yol', y, 'kova', 'parti-logo', 'bayt', 1048576);
end $f$;
create or replace function public.parti_logo_dosya_yuklenebilir(p_yol text) returns boolean language sql stable security definer set search_path = '' as $f$
  select exists (select 1 from oyun.parti_logo x where x.yol = p_yol and x.durum = 'yukleniyor' and x.gonderen = auth.uid() and x.zaman > now() - interval '30 minutes')
    or exists (select 1 from oyun.kurum_logo x where x.yol = p_yol and x.durum = 'yukleniyor' and x.gonderen = auth.uid() and x.zaman > now() - interval '30 minutes') $f$;
create or replace function public.kurum_logo_gonder(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.kurum_logo; o record; r record;
begin
  select * into x from oyun.kurum_logo where id = p_id and gonderen = p.id for update;
  if x.id is null or x.durum <> 'yukleniyor' or not oyun.kurum_logo_yetki(x.tur, x.kurum_id, p.id) then raise exception 'Logo yükleme kaydı bulunamadı. Yeniden dene.'; end if;
  select ob.metadata into o from storage.objects ob where ob.bucket_id = 'parti-logo' and ob.name = x.yol;
  if o.metadata is null then raise exception 'Logo sunucuya ulaşmadı. İnternetini kontrol edip yeniden dene.'; end if;
  if coalesce((o.metadata ->> 'size')::bigint, 0) > 1048576 then raise exception 'Logo dosyası çok büyük (en çok 1 MB).'; end if;
  update oyun.kurum_logo set durum = 'bekliyor', gonderim_at = now(), boyut = (o.metadata ->> 'size')::bigint where id = x.id;
  for r in select m.user_id u from oyun.moderatorler m union select pr.id from oyun.profiller pr where pr.yonetici loop
    perform oyun.bildir(r.u, format('%s logosu onay bekliyor: %s. Moderasyon Merkezi › Parti logoları › Dernek ve şirket.', case x.tur when 'dernek' then 'Dernek' else 'Şirket' end, oyun.kurum_logo_ad(x.tur, x.kurum_id)), oyun.simdi()); end loop;
  return jsonb_build_object('tamam', true, 'id', x.id);
end $f$;
create or replace function public.kurum_logo_geri(p_tur text, p_id bigint, p_kaldir boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); n int;
begin
  if not oyun.kurum_logo_yetki(p_tur, p_id, p.id) then raise exception 'Bunu yalnız kurumun yöneticisi yapabilir.'; end if;
  if p_kaldir then update oyun.kurum_logo set durum = 'kaldirildi', karar_at = now(), neden = 'Yöneticisi kaldırdı' where tur = p_tur and kurum_id = p_id and durum = 'kabul';
  else update oyun.kurum_logo set durum = 'iptal', karar_at = now(), neden = 'Geri çekildi' where tur = p_tur and kurum_id = p_id and durum in ('yukleniyor','bekliyor'); end if;
  get diagnostics n = row_count; if n = 0 then raise exception '%', case when p_kaldir then 'Kaldırılacak logo yok.' else 'İncelemede bekleyen logo yok.' end; end if;
  delete from oyun.genel_onbellek where anahtar = 'kurum_logolari'; return public.kurum_logo_durum(p_tur, p_id);
end $f$;
create or replace function public.kurum_logolari() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare j jsonb := oyun.onbellek_oku('kurum_logolari');
begin
  if auth.uid() is null then return '{}'::jsonb; end if;
  if j is null then
    select jsonb_build_object('dernek', coalesce(jsonb_object_agg(kurum_id, yol) filter (where tur = 'dernek'), '{}'::jsonb), 'sirket', coalesce(jsonb_object_agg(kurum_id, yol) filter (where tur = 'sirket'), '{}'::jsonb)) into j from oyun.kurum_logo where durum = 'kabul';
    perform oyun.onbellek_yaz('kurum_logolari', j, interval '10 minutes');
  end if; return j;
end $f$;
create or replace function public.mod_kurum_logo_liste(p_tur text default 'bekleyen') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu ekran yalnız oyun yönetimine açıktır.'; end if;
  return jsonb_build_object('bekleyen_sayi', (select count(*) from oyun.kurum_logo where durum = 'bekliyor'), 'liste', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'tur', l.tur, 'kurum_id', l.kurum_id, 'ad', oyun.kurum_logo_ad(l.tur, l.kurum_id), 'yol', l.yol, 'durum', l.durum, 'gonderen', oyun.kad(l.gonderen),
      'zaman', coalesce(l.karar_at, l.gonderim_at, l.zaman), 'neden', l.neden, 'karar_veren', (select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = l.karar_veren)) order by case when p_tur = 'bekleyen' then l.id else -l.id end)
    from (select * from oyun.kurum_logo where case p_tur when 'bekleyen' then durum = 'bekliyor' when 'aktif' then durum = 'kabul' else durum in ('kabul','ret','kaldirildi','degisti') end order by case when p_tur = 'bekleyen' then id else -id end limit 100) l), '[]'::jsonb));
end $f$;
create or replace function public.mod_kurum_logo_karar(p_id bigint, p_karar text, p_neden text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.kurum_logo; t timestamptz := oyun.simdi(); n text := nullif(left(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), 300), ''); ad text;
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Logo kararını yalnız oyun yönetimi verir.'; end if;
  select * into x from oyun.kurum_logo where id = p_id for update; ad := oyun.kurum_logo_ad(x.tur, x.kurum_id);
  if x.id is null or p_karar not in ('kabul','ret','kaldir') or x.durum <> (case p_karar when 'kaldir' then 'kabul' else 'bekliyor' end) then raise exception 'Bu başvuru artık beklemede değil. Listeyi yenile.'; end if;
  if p_karar <> 'kabul' and char_length(coalesce(n, '')) < 5 then raise exception 'Gerekçe yaz (en az 5 harf), gönderene iletilir.'; end if;
  if p_karar = 'kabul' then update oyun.kurum_logo set durum = 'degisti' where tur = x.tur and kurum_id = x.kurum_id and durum = 'kabul'; end if;
  update oyun.kurum_logo set durum = case p_karar when 'kaldir' then 'kaldirildi' else p_karar end, karar_veren = p.id, karar_at = now(), neden = n where id = x.id;
  perform oyun.bildir(x.gonderen, case p_karar when 'kabul' then format('%s logosu onaylandı. Artık listelerde ve sayfasında görünüyor.', ad) when 'ret' then format('%s logosu kabul edilmedi. Gerekçe: %s Yeni bir logo gönderebilirsin (%s).', ad, rtrim(n, '.') || '.', oyun.mod_imza(p))
    else format('%s logosu kaldırıldı. Gerekçe: %s (%s)', ad, n, oyun.mod_imza(p)) end, t);
  perform oyun.mod_log(p, 'kurum_logo_' || p_karar, ad, format('Logo #%s %s', x.id, coalesce(n, 'onaylandı')));
  delete from oyun.genel_onbellek where anahtar = 'kurum_logolari'; return jsonb_build_object('tamam', true);
end $f$;
select oyun_yonetim.yama('public.mod_parti_logo_sayi()', $a$return (select count(*) from oyun.parti_logo where durum = 'bekliyor');$a$, $b$return (select count(*) from oyun.parti_logo where durum = 'bekliyor') + (select count(*) from oyun.kurum_logo where durum = 'bekliyor');$b$);

do $y$ declare r record; begin
  for r in select p.oid::regprocedure f, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace where (n.nspname = 'public' and p.proname in ('kurum_logo_durum','kurum_logo_hazirla','kurum_logo_gonder','kurum_logo_geri','kurum_logolari','mod_kurum_logo_liste','mod_kurum_logo_karar'))
     or (n.nspname = 'oyun' and p.proname in ('krk_parti','krk_yer','kurum_logo_acilis','kurum_logo_yetki','kurum_logo_ad')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f); if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.f); end if;
  end loop; end $y$;
