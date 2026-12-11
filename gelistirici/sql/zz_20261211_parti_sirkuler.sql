-- 11.12.2026 · Parti sirküler sistemi (Ercan onayladı: "Oyuna ekle")
-- Destek talebi: parti yöneticileri astlarına (il başkanları, milletvekilleri, belediye başkanları,
-- milletvekili aday adayları, parti yönetimi) tek tek yazmak yerine toplu, hedefli mesaj gönderebilsin.
-- Kurallar:
--  * Gönderebilen: genel başkan, genel başkan yardımcıları, parti sözcüsü (parti duyuru kanalıyla aynı yetki).
--  * Alıcılar: seçilen gruplardaki parti üyeleri (istenirse tek il). Gönderen kendisine gitmez.
--  * Her alıcıya bildirim gider; sirküler Parti › Sirkülerler kutusunda okundu bilgisiyle durur.
--  * Spam önlemi: parti başına 24 saatte en çok 10 sirküler. Bağlantı (link) yasak.
-- Tekrar çalıştırmak güvenlidir; oyuncu verisine dokunmaz.

create table if not exists oyun.parti_sirkuler (
  id bigserial primary key,
  parti_id bigint not null,
  gonderen uuid not null,
  hedefler text[] not null,
  il_id smallint,
  baslik text not null,
  metin text not null,
  alici_sayisi int not null default 0,
  zaman timestamptz not null default now()
);
create index if not exists parti_sirkuler_parti_zaman on oyun.parti_sirkuler (parti_id, zaman desc);

create table if not exists oyun.parti_sirkuler_alici (
  sirkuler_id bigint not null references oyun.parti_sirkuler(id) on delete cascade,
  user_id uuid not null,
  okundu timestamptz,
  primary key (sirkuler_id, user_id)
);
create index if not exists parti_sirkuler_alici_user on oyun.parti_sirkuler_alici (user_id, sirkuler_id desc);

alter table oyun.parti_sirkuler enable row level security;
alter table oyun.parti_sirkuler_alici enable row level security;

-- Grup adları (ekranda ve bildirimde kullanılır)
create or replace function oyun.sirkuler_grup_ad(p_kod text) returns text
language sql immutable set search_path = '' as $$
  select case p_kod
    when 'il_baskani' then 'İl başkanları'
    when 'mv' then 'Milletvekilleri'
    when 'bel' then 'Belediye başkanları'
    when 'mv_aday' then 'Milletvekili aday adayları'
    when 'yonetim' then 'Parti yönetimi'
    else p_kod end
$$;

-- Alıcı listesi: yalnız partinin aktif (yasaklı olmayan) üyeleri
create or replace function oyun.sirkuler_alicilar(p_parti bigint, p_hedefler text[], p_il smallint)
returns table(user_id uuid)
language sql stable security definer set search_path = '' as $$
  with ham as (
    select g.user_id, g.il_id from oyun.parti_teskilat_gorev g
     where 'il_baskani' = any(p_hedefler) and g.parti_id = p_parti and g.aktif
    union
    select m.user_id, m.il_id from oyun.makamlar m
     where 'mv' = any(p_hedefler) and m.tur = 'mv' and m.bit is null
    union
    select m.user_id, m.il_id from oyun.makamlar m
     where 'bel' = any(p_hedefler) and m.tur = 'bel' and m.bit is null
    union
    select a.user_id, a.il_id from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
     where 'mv_aday' = any(p_hedefler) and s.tur in ('mv_on', 'mv', 'mv_ara') and s.durum = 'bekliyor'
    union
    select pa.gb, pr.il_id from oyun.partiler pa join oyun.profiller pr on pr.id = pa.gb
     where 'yonetim' = any(p_hedefler) and pa.id = p_parti and pa.gb is not null
    union
    select g.user_id, pr.il_id from oyun.parti_gby g join oyun.profiller pr on pr.id = g.user_id
     where 'yonetim' = any(p_hedefler) and g.parti_id = p_parti
    union
    select s.user_id, pr.il_id from oyun.parti_sozcu s join oyun.profiller pr on pr.id = s.user_id
     where 'yonetim' = any(p_hedefler) and s.parti_id = p_parti
  )
  select distinct h.user_id from ham h join oyun.profiller p on p.id = h.user_id
   where p.parti_id = p_parti and not coalesce(p.yasakli, false)
     and (p_il is null or h.il_id = p_il)
$$;
revoke all on function oyun.sirkuler_alicilar(bigint, text[], smallint) from public, anon, authenticated;

create or replace function oyun.sirkuler_hedef_dogrula(p_hedefler text[]) returns text[]
language plpgsql immutable set search_path = '' as $$
declare h text; temiz text[] := '{}';
begin
  if p_hedefler is null or cardinality(p_hedefler) = 0 then raise exception 'En az bir alıcı grubu seç.'; end if;
  foreach h in array p_hedefler loop
    if h not in ('il_baskani', 'mv', 'bel', 'mv_aday', 'yonetim') then raise exception 'Geçersiz alıcı grubu.'; end if;
    if not h = any(temiz) then temiz := temiz || h; end if;
  end loop;
  return temiz;
end $$;

-- Gönderim öncesi alıcı sayısı
create or replace function public.parti_sirkuler_onizle(p_hedefler text[], p_il int default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); hed text[]; n int;
begin
  if p.parti_id is null or not oyun.parti_duyuru_yetkili(p.id, p.parti_id) then
    raise exception 'Sirküleri yalnız genel başkan, genel başkan yardımcıları ve parti sözcüsü gönderebilir.'; end if;
  hed := oyun.sirkuler_hedef_dogrula(p_hedefler);
  select count(*) into n from oyun.sirkuler_alicilar(p.parti_id, hed, p_il::smallint) a where a.user_id <> p.id;
  return jsonb_build_object('alici', n);
end $$;

create or replace function public.parti_sirkuler_gonder(p_hedefler text[], p_il int, p_baslik text, p_metin text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); hed text[];
        b text := btrim(coalesce(p_baslik, '')); m text := btrim(coalesce(p_metin, ''));
        son24 int; sid bigint; n int; kisa text; gad text; gruplar text; ilad text;
begin
  if p.parti_id is null or not oyun.parti_duyuru_yetkili(p.id, p.parti_id) then
    raise exception 'Sirküleri yalnız genel başkan, genel başkan yardımcıları ve parti sözcüsü gönderebilir.'; end if;
  if p.susturma_bitis is not null and p.susturma_bitis > t then raise exception 'Susturulmuşken sirküler gönderemezsin.'; end if;
  hed := oyun.sirkuler_hedef_dogrula(p_hedefler);
  if length(b) < 3 or length(b) > 80 then raise exception 'Başlık 3–80 karakter olmalı.'; end if;
  if length(m) < 5 or length(m) > 2000 then raise exception 'Sirküler metni 5–2000 karakter olmalı.'; end if;
  if (b || ' ' || m) ~* '(https?://|www\.|\m[a-z0-9-]+\.(com|net|org|io|app|me|tr|gg|ly)\M)' then
    raise exception 'Sirkülerde bağlantı (link) paylaşılamaz.'; end if;
  if p_il is not null and not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Geçersiz il.'; end if;

  perform pg_advisory_xact_lock(hashtext('parti_sirkuler'), p.parti_id::int);
  select count(*) into son24 from oyun.parti_sirkuler where parti_id = p.parti_id and zaman > t - interval '24 hours';
  if son24 >= 10 then raise exception 'Partin son 24 saatte 10 sirküler gönderdi. Biraz sonra tekrar dene.'; end if;

  insert into oyun.parti_sirkuler (parti_id, gonderen, hedefler, il_id, baslik, metin, zaman)
  values (p.parti_id, p.id, hed, p_il::smallint, b, m, t) returning id into sid;

  insert into oyun.parti_sirkuler_alici (sirkuler_id, user_id)
  select sid, a.user_id from oyun.sirkuler_alicilar(p.parti_id, hed, p_il::smallint) a where a.user_id <> p.id;
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Seçtiğin gruplarda partinden alıcı yok.'; end if;
  update oyun.parti_sirkuler set alici_sayisi = n where id = sid;

  select coalesce(nullif(pa.kisa, ''), pa.ad) into kisa from oyun.partiler pa where pa.id = p.parti_id;
  gad := coalesce(nullif(btrim(p.ad_soyad), ''), p.kad);
  select string_agg(oyun.sirkuler_grup_ad(x), ', ') into gruplar from unnest(hed) x;
  if p_il is not null then select ad into ilad from oyun.iller where id = p_il; end if;

  insert into oyun.bildirimler (user_id, zaman, metin)
  select a.user_id, t, format('📨 %s sirküleri (%s): "%s". Okumak için Parti › Sirkülerler.', kisa, gad, b)
    from oyun.parti_sirkuler_alici a where a.sirkuler_id = sid;

  return jsonb_build_object('tamam', true, 'id', sid, 'alici', n, 'gruplar', gruplar, 'il', ilad, 'kalan_hak', 10 - son24 - 1);
end $$;

create or replace function public.parti_sirkulerim(p_limit int default 30) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); yetkili boolean; lim int := least(greatest(coalesce(p_limit, 30), 1), 100);
        son24 int := 0;
begin
  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;
  yetkili := p.parti_id is not null and oyun.parti_duyuru_yetkili(p.id, p.parti_id);
  if yetkili then
    select count(*) into son24 from oyun.parti_sirkuler where parti_id = p.parti_id and zaman > oyun.simdi() - interval '24 hours';
  end if;
  return jsonb_build_object(
    'yetkili', yetkili,
    'kalan_hak', case when yetkili then greatest(10 - son24, 0) end,
    'gelen', coalesce((select jsonb_agg(x order by x->>'zaman' desc) from (
        select jsonb_build_object('id', s.id, 'baslik', s.baslik, 'metin', s.metin, 'zaman', s.zaman,
          'okundu', a.okundu, 'gonderen', coalesce(nullif(btrim(g.ad_soyad), ''), g.kad),
          'gruplar', (select string_agg(oyun.sirkuler_grup_ad(h), ', ') from unnest(s.hedefler) h),
          'il', (select ad from oyun.iller i where i.id = s.il_id)) x
          from oyun.parti_sirkuler_alici a join oyun.parti_sirkuler s on s.id = a.sirkuler_id
          join oyun.profiller g on g.id = s.gonderen
         where a.user_id = p.id order by s.id desc limit lim) q), '[]'::jsonb),
    'giden', case when yetkili then coalesce((select jsonb_agg(x order by x->>'zaman' desc) from (
        select jsonb_build_object('id', s.id, 'baslik', s.baslik, 'metin', s.metin, 'zaman', s.zaman,
          'gonderen', coalesce(nullif(btrim(g.ad_soyad), ''), g.kad), 'alici', s.alici_sayisi,
          'okuyan', (select count(*) from oyun.parti_sirkuler_alici a where a.sirkuler_id = s.id and a.okundu is not null),
          'gruplar', (select string_agg(oyun.sirkuler_grup_ad(h), ', ') from unnest(s.hedefler) h),
          'il', (select ad from oyun.iller i where i.id = s.il_id)) x
          from oyun.parti_sirkuler s join oyun.profiller g on g.id = s.gonderen
         where s.parti_id = p.parti_id order by s.id desc limit lim) q), '[]'::jsonb) else '[]'::jsonb end,
    'okunmamis', (select count(*) from oyun.parti_sirkuler_alici a where a.user_id = p.id and a.okundu is null));
end $$;

create or replace function public.parti_sirkuler_okundu(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;
  update oyun.parti_sirkuler_alici set okundu = coalesce(okundu, oyun.simdi())
   where sirkuler_id = p_id and user_id = p.id;
  return jsonb_build_object('tamam', true);
end $$;

revoke all on function public.parti_sirkuler_onizle(text[], int) from public, anon;
revoke all on function public.parti_sirkuler_gonder(text[], int, text, text) from public, anon;
revoke all on function public.parti_sirkulerim(int) from public, anon;
revoke all on function public.parti_sirkuler_okundu(bigint) from public, anon;
grant execute on function public.parti_sirkuler_onizle(text[], int) to authenticated;
grant execute on function public.parti_sirkuler_gonder(text[], int, text, text) to authenticated;
grant execute on function public.parti_sirkulerim(int) to authenticated;
grant execute on function public.parti_sirkuler_okundu(bigint) to authenticated;
