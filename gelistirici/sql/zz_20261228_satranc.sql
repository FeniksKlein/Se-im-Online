-- 28.12.2026 · SATRANÇ (Oyun Salonu'nun 6. oyunu; Ercan: "Şık bir satranç oyunu ekleyebilir misin")
-- Ekran: www/satranc.js (window.STC), kural motoru www/satranc_motor.js, lobi www/oyun_salonu.js. zz_20261228_tek_muhur.sql'den SONRA, salon dosyalarının EN SONUNDA çalışır (salon_ek, salon_sayilar, salon_oyunlar, salon_mesgul, kht_bos, po_girebilir ve kht_davetim'i sarar).
-- KALICI KURALLAR
--  1) Para, kıdem ve bahis yoktur. Yalnız derece (1200'den başlar), haftalık puan ve sıra.
--  2) Her hamleyi sunucu denetler (stc_yasal), saati sunucu tutar. Bağlantısı kopan oyundan DÜŞMEZ; ancak kendi süresi bitince kaybeder.
--  3) İlk hamlesini 45 sn içinde yapmayan olursa maç başlamamış sayılır, kimseye yazılmaz.
--  4) Beraberlik: pat, mat edecek taş kalmaması, aynı konumun 3. kez gelmesi, 50 hamle kuralı, anlaşma. Süresi biten oyuncunun rakibinde yalnız şah varsa da berabere.
--  5) Dereceye yazılmayan maç: 8 yarım hamleden kısa (mat hariç), aynı ikilinin gündeki 4. ve sonraki maçı, iki hesabın aynı cihazdan oynadığı maç.
--  6) Seyirci yazıları maç bitene kadar oyunculara GÖNDERİLMEZ (dışarıdan hamle söylenmesin): stc_json.
--  7) Yalnız ekranı tanıyan (stc_ayar.min_surum ve üstü) telefona görünür. Kapalıyken yalnız kht_deneme listesi görür.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{satranc}' where not 'satranc' = any(oyunlar);   Kapatma: update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'satranc');
-- Sinyal anahtarları: 'yayin:stc:<masa>' ve 'yayin:kht:salon' (lobi ortak).
create table if not exists oyun.stc_ayar (id boolean primary key default true check (id), min_surum text not null default '2026.12.28-19', ilk_sn int not null default 45, pay_ms int not null default 250, ikili_gunluk int not null default 3, en_az_hamle int not null default 8, hafta_en_az int not null default 3, genel_en_az int not null default 5);
insert into oyun.stc_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.stc_masa (
  id bigint generated always as identity primary key, tempo smallint not null check (tempo in (3,5,10)), ad text, davetli boolean not null default false, izlenir boolean not null default true,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','oyunda','bitti','iptal')),
  a uuid not null references oyun.profiller(id) on delete cascade, b uuid references oyun.profiller(id) on delete cascade, beyaz smallint, onceki bigint,
  k text not null default 'rnbqkbnrpppppppp................................PPPPPPPPRNBQKBNR' check (char_length(k) = 64), s smallint not null default 0, r text not null default 'KQkq', g smallint not null default -1,
  yari smallint not null default 0, imza bigint[] not null default '{}', hamle int[] not null default '{}', sure int[] not null default '{0,0}', tur_at timestamptz, son_at timestamptz,
  teklif smallint, teklif_n int[] not null default '{-99,-99}', n int not null default 0, soz jsonb not null default '[]', tepki int[] not null default '{0,0,0,0}',
  kazanan smallint, neden text, sayilir boolean not null default false, fark int[], olusturma timestamptz not null, gorulme timestamptz not null, baslama timestamptz, bitis timestamptz, check (a <> b)
);
create unique index if not exists stc_masa_tek_a on oyun.stc_masa(a) where durum in ('bekliyor','oyunda');
create unique index if not exists stc_masa_tek_b on oyun.stc_masa(b) where durum in ('bekliyor','oyunda');
create index if not exists stc_masa_acik on oyun.stc_masa(durum, son_at) where durum in ('bekliyor','oyunda');
create index if not exists stc_masa_ikili on oyun.stc_masa(least(a,b), greatest(a,b), bitis) where sayilir;
create index if not exists stc_masa_bitis on oyun.stc_masa(bitis) where durum in ('bitti','iptal');
create index if not exists stc_masa_a on oyun.stc_masa(a);
create index if not exists stc_masa_b on oyun.stc_masa(b);
create table if not exists oyun.stc_davet (masa_id bigint not null references oyun.stc_masa(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, davet_eden uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, red boolean not null default false, primary key (masa_id, user_id));
create index if not exists stc_davet_kisi on oyun.stc_davet(user_id, zaman desc);
create index if not exists stc_davet_eden on oyun.stc_davet(davet_eden, zaman desc);
create table if not exists oyun.stc_seyirci (id bigint generated always as identity primary key, masa_id bigint not null references oyun.stc_masa(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, metin text not null check (char_length(metin) <= 140), gizli boolean not null default false, zaman timestamptz not null default clock_timestamp());
create index if not exists stc_seyirci_masa on oyun.stc_seyirci(masa_id, id desc);
create index if not exists stc_seyirci_kisi on oyun.stc_seyirci(user_id, zaman desc);
create unlogged table if not exists oyun.stc_izle (masa_id bigint not null, user_id uuid not null, son timestamptz not null, tepki timestamptz, primary key (masa_id, user_id));
-- donem 2000-01-01 = tüm zamanlar (puan = derece), ötekiler haftanın pazartesisi (galibiyet 2, beraberlik 1)
create table if not exists oyun.stc_puan (user_id uuid not null references oyun.profiller(id) on delete cascade, donem date not null, puan int not null, g int not null default 0, b int not null default 0, k int not null default 0, son timestamptz not null, primary key (user_id, donem));
create index if not exists stc_puan_sira on oyun.stc_puan(donem, puan desc, son);
do $g$ declare r text; begin
  foreach r in array array['stc_ayar','stc_masa','stc_davet','stc_seyirci','stc_izle','stc_puan'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
  if to_regprocedure('oyun.baglanti_engel_trg()') is not null then
    execute $t$create or replace trigger baglanti_engel before insert on oyun.stc_seyirci for each row execute function oyun.baglanti_engel_trg('user_id')$t$;
    execute $t$create or replace trigger baglanti_engel before insert or update of ad on oyun.stc_masa for each row when (new.ad is not null) execute function oyun.baglanti_engel_trg('a','ad')$t$;
  end if;
  if to_regprocedure('oyun.gozalti_yazi_engel_trg()') is not null then execute $t$create or replace trigger gozalti_yazi_engel before insert on oyun.stc_seyirci for each row execute function oyun.gozalti_yazi_engel_trg('user_id')$t$; end if;
  if to_regprocedure('oyun.tg_mod_ifsa()') is not null then execute $t$create or replace trigger mod_ifsa before insert on oyun.stc_seyirci for each row execute function oyun.tg_mod_ifsa()$t$; end if;
end $g$;

-- ---------------------------------------------------------------- SATRANÇ KURALI (satranc_motor.js ile birebir aynı sonuç vermeli)
-- k: 64 harf, a8 = 0 … h1 = 63; büyük harf beyaz. s: 0 beyaz, 1 siyah.
create or replace function oyun.stc_tehdit(k text, q int, s int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare y int := q / 8; x int := q % 8; dy int; dx int; a int; b int; c text; t text := case when s = 0 then 'PNBRQK' else 'pnbrqk' end; n int; yon int := case when s = 0 then 1 else -1 end;
begin
  -- piyon
  a := y + yon;
  if a between 0 and 7 then
    if x > 0 and substr(k, a*8 + x, 1) = substr(t,1,1) then return true; end if;
    if x < 7 and substr(k, a*8 + x + 2, 1) = substr(t,1,1) then return true; end if;
  end if;
  -- at
  c := substr(t,2,1);
  if position(c in k) > 0 then
    for i in 0..63 loop
      if substr(k, i+1, 1) = c and abs(i/8 - y) * abs(i%8 - x) = 2 then return true; end if;
    end loop;
  end if;
  -- şah
  n := position(substr(t,6,1) in k) - 1; if n >= 0 and greatest(abs(n/8 - y), abs(n%8 - x)) = 1 then return true; end if;
  -- çizgiler
  for dy in -1..1 loop for dx in -1..1 loop
    continue when dy = 0 and dx = 0; a := y + dy; b := x + dx;
    while a between 0 and 7 and b between 0 and 7 loop
      c := substr(k, a*8 + b + 1, 1);
      if c <> '.' then if c = substr(t,5,1) or c = substr(t, case when dy <> 0 and dx <> 0 then 3 else 4 end, 1) then return true; end if; exit; end if;
      a := a + dy; b := b + dx;
    end loop;
  end loop; end loop;
  return false;
end $f$;
-- Taşın gidişine uyuyor mu (kendi şahını açıkta bırakması ayrıca denetlenir)
create or replace function oyun.stc_sahte(k text, s int, r text, g int, a int, b int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare c text := substr(k, a+1, 1); h text := substr(k, b+1, 1); u text := lower(substr(k, a+1, 1)); dy int := b/8 - a/8; dx int := b%8 - a%8; yon int; i int; m int; e int;
begin
  if a = b or c = '.' or (c = upper(c)) <> (s = 0) or (h <> '.' and (h = upper(h)) = (s = 0)) then return false; end if;
  if u = 'n' then return abs(dy) * abs(dx) = 2; end if;
  if u = 'p' then
    yon := case when s = 0 then -1 else 1 end;
    if dx = 0 then return h = '.' and (dy = yon or (dy = 2*yon and a/8 = case when s = 0 then 6 else 1 end and substr(k, a + 8*yon + 1, 1) = '.')); end if;
    return abs(dx) = 1 and dy = yon and (h <> '.' or b = g);
  end if;
  if u = 'k' then
    if greatest(abs(dy), abs(dx)) = 1 then return true; end if;
    e := case when s = 0 then 60 else 4 end;
    if a <> e or dy <> 0 or abs(dx) <> 2 then return false; end if;
    if position(case when dx > 0 then case when s = 0 then 'K' else 'k' end else case when s = 0 then 'Q' else 'q' end end in r) = 0 then return false; end if;
    if dx > 0 then if substr(k, e+2, 2) <> '..' then return false; end if; else if substr(k, e-2, 3) <> '...' then return false; end if; end if;
    return not oyun.stc_tehdit(k, e, 1-s) and not oyun.stc_tehdit(k, e + dx/2, 1-s);
  end if;
  if dy <> 0 and dx <> 0 then if abs(dy) <> abs(dx) or u = 'r' then return false; end if; elsif u = 'b' then return false; end if;
  m := sign(dy)::int * 8 + sign(dx)::int; i := a + m;
  while i <> b loop if substr(k, i+1, 1) <> '.' then return false; end if; i := i + m; end loop;
  return true;
end $f$;
create or replace function oyun.stc_yap(k text, s int, g int, a int, b int, z text) returns text language plpgsql immutable set search_path = '' as $f$
declare c text := substr(k, a+1, 1); u text := lower(substr(k, a+1, 1));
begin
  if u = 'p' and b = g then k := overlay(k placing '.' from (b + case when s = 0 then 8 else -8 end) + 1 for 1); end if;
  if u = 'p' and b/8 in (0,7) then c := case when s = 0 then upper(coalesce(z,'q')) else coalesce(z,'q') end; end if;
  k := overlay(overlay(k placing '.' from a+1 for 1) placing c from b+1 for 1);
  if u = 'k' and abs(b - a) = 2 then
    if b > a then k := overlay(k placing '.' || '' from b+2 for 1); k := overlay(k placing case when s = 0 then 'R' else 'r' end from b for 1);
    else k := overlay(k placing '.' from b-1 for 1); k := overlay(k placing case when s = 0 then 'R' else 'r' end from b+2 for 1); end if;
  end if;
  return k;
end $f$;
create or replace function oyun.stc_yasal(k text, s int, r text, g int, a int, b int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare y text;
begin
  if a is null or b is null or a not between 0 and 63 or b not between 0 and 63 or not oyun.stc_sahte(k, s, r, g, a, b) then return false; end if;
  y := oyun.stc_yap(k, s, g, a, b, 'q');
  return not oyun.stc_tehdit(y, position(case when s = 0 then 'K' else 'k' end in y) - 1, 1-s);
end $f$;
-- Sıradakinin oynayabileceği hamle var mı (ilk bulduğunda durur; piyon ve atlar önce, aday kareler taşın gidebileceği yerlerdir)
create or replace function oyun.stc_var(k text, s int, r text, g int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare a int; b int; c text; u text; d int; yon int := case when s = 0 then -8 else 8 end; l int[]; y int; x int; i int; m int; q int;
begin
  for a in 0..63 loop
    c := substr(k, a+1, 1); continue when c = '.' or (c = upper(c)) <> (s = 0); u := lower(c); y := a/8; x := a%8;
    if u = 'p' then l := array[yon, 2*yon, yon-1, yon+1]; elsif u = 'n' then l := array[-17,-15,-10,-6,6,10,15,17]; elsif u = 'k' then l := array[-9,-8,-7,-1,1,7,8,9]; else l := null; end if;
    if l is not null then
      foreach d in array l loop b := a + d; if b between 0 and 63 and oyun.stc_yasal(k, s, r, g, a, b) then return true; end if; end loop;
    else
      foreach d in array (case u when 'b' then '{-9,-7,7,9}' when 'r' then '{-8,-1,1,8}' else '{-9,-8,-7,-1,1,7,8,9}' end)::int[] loop
        b := a;
        loop q := b % 8; b := b + d; exit when b not between 0 and 63 or abs(b%8 - q) > 1; if oyun.stc_yasal(k, s, r, g, a, b) then return true; end if; exit when substr(k, b+1, 1) <> '.'; end loop;
      end loop;
    end if;
  end loop;
  return false;
end $f$;
create or replace function oyun.stc_yetersiz(k text) returns boolean language plpgsql immutable set search_path = '' as $f$
declare l text := translate(k, '.kK', ''); i int; q int; v int := -1;
begin
  if l = '' then return true; elsif length(l) = 1 then return l ~ '[nNbB]'; elsif l !~ '^[bB]+$' then return false; end if;
  for i in 0..63 loop if substr(k, i+1, 1) in ('b','B') then q := (i + i/8) % 2; if v < 0 then v := q; elsif v <> q then return false; end if; end if; end loop;
  return true;
end $f$;

-- ---------------------------------------------------------------- MASA
create or replace function oyun.stc_gorur(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select (coalesce((select 'satranc' = any(oyunlar) from oyun.kht_ayar where id), false) or exists (select 1 from oyun.kht_deneme where user_id = u)) and oyun.istemci_en_az(u, (select min_surum from oyun.stc_ayar where id)) $f$;
create or replace function oyun.stc_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin if not oyun.stc_gorur(p.id) then raise exception 'Satranç henüz açılmadı ya da oyunun eski sürümündesin. Oyunu kapatıp yeniden aç.'; end if; return p; end $f$;
create or replace function oyun.stc_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select oyun.kht_kisi(u) || jsonb_build_object('derece', coalesce((select puan from oyun.stc_puan where user_id = u and donem = date '2000-01-01'), 1200)) $f$;
create or replace function oyun.stc_sinyal(p_masa bigint, p_salon boolean) returns void language plpgsql set search_path = '' as $f$
begin perform oyun.canli_sinyal('yayin:stc:' || p_masa); if p_salon then perform oyun.canli_sinyal('yayin:kht:salon'); end if; end $f$;
create or replace function oyun.stc_renk(m oyun.stc_masa, u uuid) returns int language sql immutable set search_path = '' as $f$
  select case when m.beyaz is null then null when u = m.a then case when m.beyaz = 0 then 0 else 1 end when u = m.b then case when m.beyaz = 1 then 0 else 1 end end $f$;
create or replace function oyun.stc_kim(m oyun.stc_masa, p_renk int) returns uuid language sql immutable set search_path = '' as $f$
  select case when (m.beyaz = 0) = (p_renk = 0) then m.a else m.b end $f$;
create or replace function oyun.stc_bakar(m oyun.stc_masa, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select m.izlenir or u = m.a or u is not distinct from m.b or exists (select 1 from oyun.stc_davet where masa_id = m.id and user_id = u) $f$;
create or replace function oyun.stc_kaydet(m oyun.stc_masa) returns void language sql volatile set search_path = '' as $f$
  update oyun.stc_masa set b = m.b, durum = m.durum, beyaz = m.beyaz, k = m.k, s = m.s, r = m.r, g = m.g, yari = m.yari, imza = m.imza, hamle = m.hamle, sure = m.sure, tur_at = m.tur_at, son_at = m.son_at,
    teklif = m.teklif, teklif_n = m.teklif_n, n = m.n, soz = m.soz, kazanan = m.kazanan, neden = m.neden, sayilir = m.sayilir, fark = m.fark, baslama = m.baslama, bitis = m.bitis, gorulme = m.gorulme where id = m.id $f$;
-- hamle: her hamle tek sayı: a + b*64 + terfi*4096 (2 at, 3 fil, 4 kale, 5 vezir)
create or replace function oyun.stc_json(m oyun.stc_masa, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', m.id, 'oyun', 'satranc', 'tempo', m.tempo, 'ad', m.ad, 'davetli', m.davetli, 'izlenir', m.izlenir, 'durum', m.durum, 'a', oyun.stc_kisi(m.a), 'b', case when m.b is not null then oyun.stc_kisi(m.b) end,
    'ben', oyun.stc_renk(m, u), 'kisiler', case when m.beyaz is not null then jsonb_build_array(oyun.stc_kisi(oyun.stc_kim(m, 0)), oyun.stc_kisi(oyun.stc_kim(m, 1))) end,
    'k', m.k, 's', m.s, 'r', m.r, 'g', m.g, 'hamle', to_jsonb(m.hamle), 'n', m.n, 'sure', to_jsonb(m.sure), 'teklif', m.teklif, 'soz', m.soz, 'tepki', to_jsonb(m.tepki),
    'gecen', case when m.durum = 'oyunda' then greatest(0, round(extract(epoch from clock_timestamp() - m.tur_at) * 1000)) end, 'ilk', case when m.durum = 'oyunda' and cardinality(m.hamle) < 2 then greatest(0, round(extract(epoch from m.son_at - clock_timestamp()) * 1000)) end,
    'izleyen', (select count(*) from oyun.stc_izle z where z.masa_id = m.id and z.son > clock_timestamp() - interval '100 seconds'), 'kazanan', m.kazanan, 'neden', m.neden, 'sayilir', m.sayilir, 'fark', to_jsonb(m.fark))
  || jsonb_build_object('cagrilan', case when u = m.a and m.durum = 'bekliyor' then coalesce((select jsonb_agg(oyun.kht_kisi(d.user_id) || jsonb_build_object('red', d.red) order by d.zaman) from oyun.stc_davet d where d.masa_id = m.id), '[]'::jsonb) end,
    'seyirci', case when m.durum = 'bitti' or (u <> m.a and u is distinct from m.b) then
        (select case when s.seyirci then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id)
           from (select * from oyun.stc_seyirci y where y.masa_id = m.id and not y.gizli and (u is null or not oyun.engelli(u, y.user_id)) order by y.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end from oyun.kht_ayar s where s.id) end) $f$;
-- p_kazanan: 0 beyaz, 1 siyah, 2 berabere
create or replace function oyun.stc_bitir(m oyun.stc_masa, p_kazanan int, p_neden text) returns oyun.stc_masa language plpgsql volatile set search_path = '' as $f$
declare s oyun.stc_ayar; t timestamptz := oyun.simdi(); gun date := (t at time zone 'Europe/Istanbul')::date; c1 text; c2 text; w uuid := oyun.stc_kim(m, 0); l uuid := oyun.stc_kim(m, 1); dw int; dl int; nw int; nl int; e numeric; sk numeric; fw int; fl int; hafta date;
begin
  select * into s from oyun.stc_ayar where id; m.durum := 'bitti'; m.kazanan := p_kazanan; m.neden := p_neden; m.bitis := t; m.son_at := null; m.teklif := null; m.n := m.n + 1; m.fark := null;
  c1 := oyun.son_cihaz(m.a); c2 := oyun.son_cihaz(m.b);
  perform pg_advisory_xact_lock(hashtextextended('stc2:' || least(m.a, m.b) || greatest(m.a, m.b), 0));
  m.sayilir := (cardinality(m.hamle) >= s.en_az_hamle or p_neden = 'mat') and (c1 is null or c2 is null or c1 <> c2)
    and (select count(*) from oyun.stc_masa q where q.sayilir and least(q.a, q.b) = least(m.a, m.b) and greatest(q.a, q.b) = greatest(m.a, m.b) and q.bitis >= (gun::timestamp at time zone 'Europe/Istanbul')) < s.ikili_gunluk;
  if m.sayilir then
    insert into oyun.stc_puan(user_id, donem, puan, son) select v, date '2000-01-01', 1200, t from unnest(array[w, l]) v order by v on conflict do nothing;
    perform 1 from oyun.stc_puan where user_id in (w, l) and donem = date '2000-01-01' order by user_id for update;
    select puan, g + b + k into dw, nw from oyun.stc_puan where user_id = w and donem = date '2000-01-01';
    select puan, g + b + k into dl, nl from oyun.stc_puan where user_id = l and donem = date '2000-01-01';
    e := 1 / (1 + power(10::numeric, (dl - dw) / 400.0)); sk := case p_kazanan when 0 then 1 when 1 then 0 else 0.5 end;
    fw := round((case when nw < 15 then 40 else 20 end) * (sk - e)); fl := round((case when nl < 15 then 40 else 20 end) * (e - sk));
    fw := greatest(fw, 100 - dw); fl := greatest(fl, 100 - dl); m.fark := array[fw, fl]; hafta := date_trunc('week', gun::timestamp)::date;
    insert into oyun.stc_puan as x (user_id, donem, puan, g, b, k, son)
      select v.u, v.d, v.p, v.g, v.b, v.k, t from (values
        (w, date '2000-01-01', fw, (p_kazanan = 0)::int, (p_kazanan = 2)::int, (p_kazanan = 1)::int), (l, date '2000-01-01', fl, (p_kazanan = 1)::int, (p_kazanan = 2)::int, (p_kazanan = 0)::int),
        (w, hafta, case p_kazanan when 0 then 2 when 2 then 1 else 0 end, (p_kazanan = 0)::int, (p_kazanan = 2)::int, (p_kazanan = 1)::int), (l, hafta, case p_kazanan when 1 then 2 when 2 then 1 else 0 end, (p_kazanan = 1)::int, (p_kazanan = 2)::int, (p_kazanan = 0)::int)) v(u, d, p, g, b, k) order by v.u, v.d
      on conflict (user_id, donem) do update set puan = x.puan + excluded.puan, g = x.g + excluded.g, b = x.b + excluded.b, k = x.k + excluded.k, son = excluded.son;
  end if;
  return m;
end $f$;
create or replace function oyun.stc_iptal(m oyun.stc_masa, p_neden text) returns oyun.stc_masa language plpgsql volatile set search_path = '' as $f$
begin m.durum := 'iptal'; m.neden := p_neden; m.bitis := clock_timestamp(); m.son_at := null; m.n := m.n + 1; return m; end $f$;
-- Süresi dolan maçı bitirir. Kilit alınamazsa beklemez; başkası zaten ilerletiyordur.
create or replace function oyun.stc_sure(p_masa bigint) returns void language plpgsql volatile set search_path = '' as $f$
declare m oyun.stc_masa;
begin
  select * into m from oyun.stc_masa where id = p_masa and durum = 'oyunda' and son_at < clock_timestamp() for update skip locked;
  if m.id is null then return; end if;
  if cardinality(m.hamle) < 2 then m := oyun.stc_iptal(m, 'baslamadi');
  else
    m.sure[m.s + 1] := 0;
    if translate(m.k, case when m.s = 0 then '.kPNBRQK' else '.Kpnbrqk' end, '') = '' then m := oyun.stc_bitir(m, 2, 'sure_berabere'); else m := oyun.stc_bitir(m, 1 - m.s, 'sure'); end if;
  end if;
  perform oyun.stc_kaydet(m); perform oyun.stc_sinyal(m.id, true);
end $f$;
create or replace function oyun.stc_kilit(u uuid) returns void language sql volatile set search_path = '' as $f$ select pg_advisory_xact_lock(hashtextextended('stc:' || u, 0)) $f$;

-- Lobinin var olan işlevlerini satrançla genişletir. Önceki gövde "<ad>_oz" adıyla saklanır; bu dosya yeniden çalışınca en güncel gövde yeniden sarılır.
do $sar$ declare r record; g text; begin
  for r in select p.oid, n.nspname, p.proname, pg_get_function_identity_arguments(p.oid) arg, pg_get_function_result(p.oid) don, p.prosrc, l.lanname, p.provolatile
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace join pg_language l on l.oid = p.prolang
     where (n.nspname, p.proname) in (('oyun','salon_ek'),('oyun','salon_sayilar'),('oyun','salon_oyunlar'),('oyun','salon_mesgul'),('oyun','kht_bos'),('oyun','po_girebilir'),('public','kht_davetim')) and p.prosrc !~ 'stc_' loop
    execute format('create or replace function oyun.%I(%s) returns %s language %s %s set search_path = '''' as %L', r.proname || '_oz', r.arg, r.don, r.lanname, case r.provolatile when 'v' then 'volatile' else 'stable' end, r.prosrc);
    execute format('revoke all on function oyun.%I(%s) from public, anon, authenticated', r.proname || '_oz', r.arg);
  end loop;
end $sar$;
create or replace function oyun.stc_salon(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select case when not oyun.stc_gorur(u) then '{}'::jsonb else jsonb_build_object('satranc', jsonb_build_object(
    'masam', (select jsonb_build_object('id', id, 'durum', durum) from oyun.stc_masa where durum in ('bekliyor','oyunda') and u in (a, b) limit 1),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('stc', q.id, 'kim', oyun.stc_kisi(q.a), 'tempo', q.tempo, 'ad', q.ad, 's', round(extract(epoch from clock_timestamp() - d.zaman))) order by d.zaman desc) from oyun.stc_davet d join oyun.stc_masa q on q.id = d.masa_id and q.durum = 'bekliyor' and q.gorulme > clock_timestamp() - interval '3 minutes' where d.user_id = u and not d.red), '[]'::jsonb),
    'masalar', coalesce((select jsonb_agg(x.j order by x.s, x.id desc) from (
        select q.id, (q.durum <> 'bekliyor')::int s, jsonb_build_object('id', q.id, 'oyun', 'satranc', 'durum', q.durum, 'tempo', q.tempo, 'ad', q.ad, 'a', oyun.stc_kisi(coalesce(oyun.stc_kim(q, 0), q.a)), 'b', case when q.b is not null then oyun.stc_kisi(oyun.stc_kim(q, 1)) end, 'hamle', cardinality(q.hamle),
            'izleyen', (select count(*) from oyun.stc_izle z where z.masa_id = q.id and z.son > clock_timestamp() - interval '100 seconds')) j
          from oyun.stc_masa q where q.durum in ('bekliyor','oyunda') and q.a <> u and q.b is distinct from u
           and case when q.durum = 'oyunda' then q.izlenir else not q.davetli and q.gorulme > clock_timestamp() - interval '3 minutes' end order by (q.durum <> 'bekliyor'), q.id desc limit 40) x), '[]'::jsonb),
    'benim', (select jsonb_build_object('puan', puan, 'g', g, 'b', b, 'k', k) from oyun.stc_puan where user_id = u and donem = date '2000-01-01'))) end $f$;
create or replace function oyun.salon_ek(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_ek_oz(u) || oyun.stc_salon(u) $f$;
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_sayilar_oz() || jsonb_build_object('satranc', (select count(*) + count(q.b) from oyun.stc_masa q where q.durum in ('bekliyor','oyunda'))) $f$;
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$ select array_remove(oyun.salon_oyunlar_oz(u), 'satranc') || case when oyun.stc_gorur(u) then '{satranc}'::text[] else '{}'::text[] end $f$;
create or replace function oyun.salon_mesgul(u uuid) returns boolean language sql stable set search_path = '' as $f$ select oyun.salon_mesgul_oz(u) or exists (select 1 from oyun.stc_masa q where q.durum = 'oyunda' and u in (q.a, q.b)) $f$;
-- Başka oyuna otururken: süren satranç maçı engeller, bekleyen satranç odası kapanır
create or replace function oyun.stc_birak(u uuid) returns void language plpgsql volatile set search_path = '' as $f$
declare r record;
begin
  if exists (select 1 from oyun.stc_masa where durum = 'oyunda' and u in (a, b)) then raise exception 'Süren bir satranç maçın var. Önce onu bitir.'; end if;
  for r in update oyun.stc_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = u returning id loop perform oyun.stc_sinyal(r.id, true); end loop;
end $f$;
create or replace function oyun.kht_bos(u uuid) returns void language plpgsql volatile set search_path = '' as $f$ begin perform oyun.stc_birak(u); perform oyun.kht_bos_oz(u); end $f$;
create or replace function oyun.po_girebilir(p oyun.profiller) returns void language plpgsql volatile set search_path = '' as $f$ begin perform oyun.stc_birak(p.id); perform oyun.po_girebilir_oz(p); end $f$;
create or replace function public.kht_davetim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare u uuid := (oyun.profilim()).id; m oyun.stc_masa; v jsonb;
begin
  if oyun.stc_gorur(u) then
    select * into m from oyun.stc_masa where durum = 'oyunda' and u in (a, b) limit 1;
    if m.id is not null then return jsonb_build_object('stc', m.id, 'basladi', true, 'kim', oyun.kht_kisi(case when m.a = u then m.b else m.a end), 'tempo', m.tempo); end if;
  end if;
  v := oyun.kht_davetim_oz(); if v is not null then return v; end if;
  return (select q from jsonb_array_elements(oyun.stc_salon(u) -> 'satranc' -> 'davet') q where (q ->> 's')::int < 600 limit 1);
end $f$;

create or replace function oyun.stc_bos(p oyun.profiller) returns void language plpgsql volatile set search_path = '' as $f$
declare o record;
begin
  if exists (select 1 from oyun.stc_masa where durum in ('bekliyor','oyunda') and p.id in (a, b)) then raise exception 'Zaten bir satranç masandasın. Önce o masayı bitir ya da kalk.'; end if;
  if oyun.salon_mesgul(p.id) then raise exception 'Süren bir oyunun var. Önce onu bitir.'; end if;
  if not (select yeni_masa from oyun.kht_ayar where id) or oyun.yuk_seviye() >= 2 then raise exception 'Seçim yoğunluğu nedeniyle kısa süre yeni masa açılmıyor. Birazdan yeniden dene.'; end if;
  -- öteki oyunlarda bekleyen odası varsa kapanır
  if to_regprocedure('oyun.ikm_birak(uuid)') is not null then execute 'select oyun.ikm_birak($1)' using p.id; end if;   -- dama, amiral battı, adam asmaca (zz_20261228_ikili_oyunlar.sql)
  for o in update oyun.kht_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = p.id returning id loop perform oyun.kht_sinyal(o.id, true); end loop;
  for o in select y.oda_id id from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik and q.durum = 'bekliyor' loop perform oyun.po_ayril(o.id, p.id); end loop;
end $f$;
create or replace function oyun.stc_basla(m oyun.stc_masa, u uuid) returns oyun.stc_masa language plpgsql volatile set search_path = '' as $f$
declare q oyun.stc_masa; t timestamptz := clock_timestamp();
begin
  m.b := u; m.durum := 'oyunda'; m.baslama := oyun.simdi(); m.beyaz := get_byte(uuid_send(gen_random_uuid()), 0) % 2;
  -- rövanşta renkler değişir
  if m.onceki is not null then select * into q from oyun.stc_masa where id = m.onceki; if q.id is not null and u in (q.a, q.b) and m.a in (q.a, q.b) then m.beyaz := case when oyun.stc_kim(q, 0) = m.a then 1 else 0 end; end if; end if;
  m.sure := array[m.tempo * 60000, m.tempo * 60000]; m.tur_at := t; m.son_at := t + make_interval(secs => (select ilk_sn from oyun.stc_ayar where id));
  m.imza := array[hashtextextended(m.k || m.s || m.r || m.g, 0)]; m.n := m.n + 1;
  perform oyun.stc_kaydet(m); perform oyun.stc_sinyal(m.id, true); perform oyun.canli_sinyal('kutu:' || m.a); return m;
end $f$;
create or replace function oyun.stc_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare r record; t timestamptz := clock_timestamp();
begin
  for r in select id from oyun.stc_masa where durum = 'oyunda' and son_at < t - interval '2 seconds' order by son_at limit 200 loop
    begin perform oyun.stc_sure(r.id); exception when others then raise warning 'stc_sure %: %', r.id, sqlerrm; end;
  end loop;
  update oyun.stc_masa set durum = 'iptal', bitis = t, n = n + 1 where durum = 'bekliyor' and gorulme < t - interval '3 minutes';
  if found then perform oyun.canli_sinyal('yayin:kht:salon'); end if;
  if extract(minute from t)::int = 13 then
    delete from oyun.stc_izle where son < t - interval '1 hour';
    delete from public.canli_sinyal s where s.anahtar ~ '^yayin:stc:[0-9]+$' and s.zaman < t - interval '1 day';
    delete from oyun.stc_masa where id in (select id from oyun.stc_masa where durum in ('bitti','iptal') and bitis < t - interval '30 days' limit 1000);
  end if;
end $f$;

-- ---------------------------------------------------------------- EKRANIN ÇAĞIRDIKLARI
create or replace function public.stc_oda_ac(p_tempo int, p_davetli boolean default false, p_izlenir boolean default true, p_ad text default null, p_onceki bigint default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; t timestamptz := clock_timestamp(); v_ad text := nullif(btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')), '');
begin
  if p_tempo is null or p_tempo not in (3,5,10) then raise exception 'Süre 3, 5 ya da 10 dakika olabilir.'; end if;
  if v_ad is not null then
    if char_length(v_ad) > 28 then raise exception 'Oda adı en fazla 28 karakter olabilir.'; end if;
    if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then v_ad := null; else v_ad := oyun.po_yazi(v_ad, 28, false); end if;
  end if;
  perform oyun.stc_kilit(p.id); perform oyun.stc_bos(p);
  insert into oyun.stc_masa(tempo, davetli, izlenir, ad, a, onceki, olusturma, gorulme) values (p_tempo, coalesce(p_davetli, false), coalesce(p_izlenir, true), v_ad, p.id, p_onceki, t, t) returning * into m;
  perform oyun.canli_sinyal('yayin:kht:salon'); return oyun.stc_json(m, p.id);
end $f$;
create or replace function public.stc_katil(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa;
begin
  perform oyun.stc_kilit(p.id); select * into m from oyun.stc_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'bekliyor' then raise exception 'Bu masa artık boş değil.'; end if;
  if m.a = p.id then return oyun.stc_json(m, p.id); end if;
  if m.davetli and not exists (select 1 from oyun.stc_davet where masa_id = m.id and user_id = p.id) then raise exception 'Bu masa yalnız davetlilere açık.'; end if;
  if oyun.engelli(m.a, p.id) or oyun.engelli(p.id, m.a) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  perform oyun.stc_bos(p); return oyun.stc_json(oyun.stc_basla(m, p.id), p.id);
end $f$;
create or replace function public.stc_hemen(p_tempo int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa;
begin
  if p_tempo is null or p_tempo not in (3,5,10) then raise exception 'Süre 3, 5 ya da 10 dakika olabilir.'; end if;
  perform oyun.stc_kilit(p.id); perform oyun.stc_bos(p); perform pg_advisory_xact_lock(hashtextextended('stch:' || p_tempo, 0));   -- aynı anda basan iki kişi iki ayrı oda açmasın
  select q.* into m from oyun.stc_masa q where q.durum = 'bekliyor' and not q.davetli and q.tempo = p_tempo and q.a <> p.id and q.gorulme > clock_timestamp() - interval '45 seconds'
     and not oyun.engelli(q.a, p.id) and not oyun.engelli(p.id, q.a) order by q.id limit 1 for update of q skip locked;
  if m.id is null then return public.stc_oda_ac(p_tempo); end if;
  return oyun.stc_json(oyun.stc_basla(m, p.id), p.id);
end $f$;
create or replace function public.stc_masa(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; t timestamptz := clock_timestamp();
begin
  select * into m from oyun.stc_masa where id = p_masa;
  if m.id is null then raise exception 'Masa bulunamadı.'; end if;
  if not oyun.stc_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if m.durum = 'oyunda' and m.son_at < t then perform oyun.stc_sure(m.id); select * into m from oyun.stc_masa where id = p_masa; end if;
  if m.durum = 'bekliyor' and m.a = p.id and m.gorulme < t - interval '15 seconds' then update oyun.stc_masa set gorulme = t where id = m.id and durum = 'bekliyor'; end if;
  if m.durum = 'oyunda' and p.id <> m.a and p.id <> m.b then
    insert into oyun.stc_izle as z (masa_id, user_id, son) values (m.id, p.id, t) on conflict (masa_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '40 seconds';
  end if;
  return oyun.stc_json(m, p.id);
end $f$;
-- p_h: hamlenin sıra numarası (0 = ilk hamle). Geç gelen ya da çift gönderilen hamle işlenmez, güncel konum döner.
create or replace function public.stc_oyna(p_masa bigint, p_h int, p_a int, p_b int, p_z text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; s oyun.stc_ayar; o int; t timestamptz := clock_timestamp(); u text; al boolean; ge int; im bigint; y text; i int;
begin
  select * into m from oyun.stc_masa where id = p_masa for update;
  if m.id is null or p.id not in (m.a, coalesce(m.b, m.a)) then raise exception 'Bu masada oynayamazsın.'; end if;
  o := oyun.stc_renk(m, p.id);
  if m.durum <> 'oyunda' or m.s <> o or cardinality(m.hamle) is distinct from p_h then return oyun.stc_json(m, p.id) || jsonb_build_object('gec', true); end if;
  if m.son_at < t then perform oyun.stc_sure(m.id); select * into m from oyun.stc_masa where id = p_masa; return oyun.stc_json(m, p.id) || jsonb_build_object('gec', true); end if;
  if not oyun.stc_yasal(m.k, m.s, m.r, m.g, p_a, p_b) then raise exception 'Bu hamle kurala uymuyor.'; end if;
  u := lower(substr(m.k, p_a+1, 1)); al := substr(m.k, p_b+1, 1) <> '.' or (u = 'p' and p_b = m.g);
  if u = 'p' and p_b/8 in (0,7) then p_z := coalesce(lower(p_z), 'q'); if p_z not in ('q','r','b','n') then raise exception 'Terfi taşı seçilemedi.'; end if; else p_z := null; end if;
  select * into s from oyun.stc_ayar where id;
  -- saat: ilk iki hamlede işlemez; sonra geçen süre düşer, her hamlede eklenti gelir (3+2, 5+3, 10+5)
  if cardinality(m.hamle) >= 2 then
    ge := greatest(0, extract(epoch from t - m.tur_at) * 1000 - s.pay_ms)::int;
    m.sure[o+1] := greatest(1, m.sure[o+1] - ge) + case m.tempo when 3 then 2000 when 5 then 3000 else 5000 end;
  end if;
  m.k := oyun.stc_yap(m.k, m.s, m.g, p_a, p_b, p_z);
  -- rok hakları
  if p_a in (60,63) or p_b = 63 then m.r := replace(m.r, 'K', ''); end if; if p_a in (60,56) or p_b = 56 then m.r := replace(m.r, 'Q', ''); end if;
  if p_a in (4,7) or p_b = 7 then m.r := replace(m.r, 'k', ''); end if; if p_a in (4,0) or p_b = 0 then m.r := replace(m.r, 'q', ''); end if;
  -- geçerken alma karesi: yalnız yanında rakip piyon varsa
  m.g := -1; if u = 'p' and abs(p_b - p_a) = 16 then y := case when o = 0 then 'p' else 'P' end; if (p_b%8 > 0 and substr(m.k, p_b, 1) = y) or (p_b%8 < 7 and substr(m.k, p_b+2, 1) = y) then m.g := (p_a + p_b) / 2; end if; end if;
  m.s := 1 - m.s; m.hamle := m.hamle || (p_a + p_b * 64 + case p_z when 'n' then 2 when 'b' then 3 when 'r' then 4 when 'q' then 5 else 0 end * 4096);
  im := hashtextextended(m.k || m.s || m.r || m.g, 0);
  if al or u = 'p' then m.yari := 0; m.imza := array[im]; else m.yari := m.yari + 1; m.imza := m.imza || im; end if;
  if m.teklif is not null and m.teklif <> o then m.teklif := null; end if;   -- oynamak, rakibin beraberlik teklifini geri çevirir
  m.n := m.n + 1; m.tur_at := t; m.son_at := t + case when cardinality(m.hamle) < 2 then make_interval(secs => s.ilk_sn) else make_interval(secs => (m.sure[m.s+1] + s.pay_ms) / 1000.0) end;
  if not oyun.stc_var(m.k, m.s, m.r, m.g) then
    if oyun.stc_tehdit(m.k, position(case when m.s = 0 then 'K' else 'k' end in m.k) - 1, 1 - m.s) then m := oyun.stc_bitir(m, o, 'mat'); else m := oyun.stc_bitir(m, 2, 'pat'); end if;
  elsif oyun.stc_yetersiz(m.k) then m := oyun.stc_bitir(m, 2, 'yetersiz');
  elsif (select count(*) from unnest(m.imza) x where x = im) >= 3 then m := oyun.stc_bitir(m, 2, 'tekrar');
  elsif m.yari >= 100 then m := oyun.stc_bitir(m, 2, 'elli'); end if;
  perform oyun.stc_kaydet(m); perform oyun.stc_sinyal(m.id, m.durum = 'bitti'); return oyun.stc_json(m, p.id);
end $f$;
-- p_ne: teklif | kabul | red. Aynı oyuncu 20 yarım hamlede bir teklif edebilir.
create or replace function public.stc_berabere(p_masa bigint, p_ne text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; o int; h int;
begin
  select * into m from oyun.stc_masa where id = p_masa for update; o := oyun.stc_renk(m, p.id);
  if m.id is null or o is null then raise exception 'Bu masada değilsin.'; end if;
  if m.durum <> 'oyunda' then return oyun.stc_json(m, p.id); end if; h := cardinality(m.hamle);
  if p_ne = 'teklif' and m.teklif is distinct from 1 - o then
    if h < 2 then raise exception 'Oyun yeni başladı, önce biraz oynayın.'; end if;
    if m.teklif = o then raise exception 'Teklifin rakibinin önünde.'; end if;
    if h - m.teklif_n[o+1] < 20 then raise exception 'Az önce teklif ettin. Birkaç hamle sonra yeniden sorabilirsin.'; end if;
    m.teklif := o; m.teklif_n[o+1] := h; m.n := m.n + 1;
  elsif p_ne in ('kabul','teklif') and m.teklif = 1 - o then m := oyun.stc_bitir(m, 2, 'anlasma');
  elsif p_ne = 'red' and m.teklif = 1 - o then m.teklif := null; m.n := m.n + 1;
  else return oyun.stc_json(m, p.id); end if;
  perform oyun.stc_kaydet(m); perform oyun.stc_sinyal(m.id, m.durum = 'bitti'); return oyun.stc_json(m, p.id);
end $f$;
-- Bekleyen masayı kapatır; oyundaysa terk sayılır (iki taraf da oynamadıysa maç başlamamış sayılır).
create or replace function public.stc_kalk(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.stc_masa;
begin
  select * into m from oyun.stc_masa where id = p_masa for update;
  if m.id is null or (p.id <> m.a and p.id is distinct from m.b) then raise exception 'Bu masada değilsin.'; end if;
  if m.durum = 'bekliyor' then m := oyun.stc_iptal(m, 'kapandi'); elsif m.durum = 'oyunda' then if cardinality(m.hamle) < 2 then m := oyun.stc_iptal(m, 'baslamadi'); else m := oyun.stc_bitir(m, 1 - oyun.stc_renk(m, p.id), 'terk'); end if; else return oyun.stc_json(m, p.id); end if;
  perform oyun.stc_kaydet(m); perform oyun.stc_sinyal(m.id, true); return oyun.stc_json(m, p.id);
end $f$;
create or replace function public.stc_davet_et(p_masa bigint, p_kad text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); h oyun.profiller; m oyun.stc_masa; t timestamptz := oyun.simdi();
begin
  select * into m from oyun.stc_masa where id = p_masa; if m.id is null or m.a <> p.id or m.durum <> 'bekliyor' then raise exception 'Davet için bekleyen bir odan olmalı.'; end if;
  h := oyun.profil_bul(p_kad); if h.id = p.id then raise exception 'Kendini davet edemezsin.'; end if;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if not oyun.kht_gorur(h.id) then raise exception 'Oyun Salonu bu oyuncuya henüz açık değil.'; end if;
  if not oyun.stc_gorur(h.id) then raise exception 'Bu oyuncunun oyunu henüz yenilenmemiş. Oyunu kapatıp açınca davet edebilirsin.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.kht_tercih where user_id = h.id and davet_yok > t) then raise exception 'Bu oyuncu bugün davet almıyor.'; end if;
  if oyun.salon_mesgul(h.id) then raise exception 'Bu oyuncu şu an başka bir masada oynuyor.'; end if;
  if exists (select 1 from oyun.stc_davet where masa_id = m.id and user_id = h.id) then raise exception 'Bu oyuncuyu bu masaya zaten davet ettin.'; end if;
  if (select count(*) from oyun.stc_davet where davet_eden = p.id and zaman > t - interval '24 hours') >= (select davet_gunluk from oyun.kht_ayar where id) then raise exception 'Bugünlük davet hakkın doldu.'; end if;
  if (select count(*) from oyun.stc_davet where davet_eden = p.id and user_id = h.id and zaman > t - interval '1 hour') >= 2 then raise exception 'Bu oyuncuyu son bir saatte iki kez davet ettin. Biraz bekle.'; end if;
  insert into oyun.stc_davet(masa_id, user_id, davet_eden, zaman) values (m.id, h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s seni satranca çağırıyor. Sohbet › Oyun Salonu''ndan masaya oturabilirsin.', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad)));
  perform oyun.canli_sinyal('kutu:' || h.id); perform oyun.stc_sinyal(m.id, false);
end $f$;
create or replace function public.stc_davet_red(p_masa bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); begin update oyun.stc_davet set red = true where masa_id = p_masa and user_id = p.id and not red; if found then perform oyun.stc_sinyal(p_masa, false); end if; end $f$;
create or replace function public.stc_soz(p_masa bigint, p_kod int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; t timestamptz := clock_timestamp(); v jsonb;
begin
  if p_kod is null or p_kod not between 0 and 11 then raise exception 'Söz bulunamadı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an söz söyleyemezsin.'; end if;
  select * into m from oyun.stc_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id not in (m.a, m.b) then raise exception 'Bu sözleri yalnız oynayanlar söyler.'; end if;
  if exists (select 1 from jsonb_array_elements(m.soz) q where q ->> 'kad' = p.kad and (q ->> 'z')::numeric > extract(epoch from t) - 4) then raise exception 'Biraz bekle, sonra yeniden söyle.'; end if;
  v := m.soz || jsonb_build_array(jsonb_build_object('kad', p.kad, 'o', oyun.stc_renk(m, p.id), 'k', p_kod, 'z', round(extract(epoch from t)::numeric, 1)));
  while jsonb_array_length(v) > 6 loop v := v - 0; end loop;
  update oyun.stc_masa set soz = v where id = m.id; perform oyun.stc_sinyal(m.id, false);
end $f$;
create or replace function public.stc_tepki(p_masa bigint, p_kod int) returns int[] language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; v int[]; t timestamptz := clock_timestamp();
begin
  if p_kod is null or p_kod not between 0 and 3 then raise exception 'Tepki bulunamadı.'; end if;
  select * into m from oyun.stc_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) or not oyun.stc_bakar(m, p.id) then raise exception 'Tepkiyi yalnız izleyenler verir.'; end if;
  update oyun.stc_izle set tepki = t where masa_id = m.id and user_id = p.id and (tepki is null or tepki < t - interval '3 seconds');
  if not found then return m.tepki; end if;
  update oyun.stc_masa set tepki[p_kod + 1] = tepki[p_kod + 1] + 1 where id = m.id returning tepki into v; perform oyun.stc_sinyal(m.id, false); return v;
end $f$;
create or replace function public.stc_seyirci_yaz(p_masa bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); m oyun.stc_masa; t timestamptz := clock_timestamp(); v text;
begin
  if not (select seyirci from oyun.kht_ayar where id) then raise exception 'Seyirci sohbeti şu an kapalı.'; end if;
  select * into m from oyun.stc_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) then raise exception 'Oynarken seyirci sohbetine yazamazsın.'; end if;
  if not oyun.stc_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') then raise exception 'Şu an mesaj gönderemezsin.'; end if;
  perform oyun.yazabilir_mi(p, oyun.simdi()); perform pg_advisory_xact_lock(hashtextextended('stcs:' || p.id, 0));
  if exists (select 1 from oyun.stc_seyirci where user_id = p.id and zaman > t - interval '3 seconds') or (select count(*) from oyun.stc_seyirci where user_id = p.id and zaman > t - interval '1 minute') >= 10 then raise exception 'Çok hızlı yazıyorsun, birkaç saniye bekle.'; end if;
  v := oyun.po_yazi(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), 140, false);
  insert into oyun.stc_seyirci(masa_id, user_id, metin, zaman) values (m.id, p.id, v, t); perform oyun.stc_sinyal(m.id, false);
end $f$;
-- p_tur: hafta | tum | il (her ilin en yüksek derecelisi)
create or replace function public.stc_siralama(p_tur text default 'hafta') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); d date; mn int; s oyun.stc_ayar;
begin
  select * into s from oyun.stc_ayar where id;
  d := case when p_tur = 'hafta' then date_trunc('week', (oyun.simdi() at time zone 'Europe/Istanbul'))::date else date '2000-01-01' end; mn := case when p_tur = 'hafta' then s.hafta_en_az else s.genel_en_az end;
  return jsonb_build_object('en_az', mn, 'liste', coalesce((select jsonb_agg(oyun.kht_kisi(x.user_id) || jsonb_build_object('il', x.il, 'puan', x.puan, 'g', x.g, 'b', x.b, 'k', x.k, 'ben', x.user_id = p.id) order by x.puan desc, x.g desc, x.son)
    from (select * from (select q.*, i.ad il, row_number() over (partition by case when p_tur = 'il' then h.il_id::text else q.user_id::text end order by q.puan desc, q.g desc, q.son) sn from oyun.stc_puan q join oyun.profiller h on h.id = q.user_id and not coalesce(h.yasakli, false) left join oyun.iller i on i.id = h.il_id
        where q.donem = d and q.g + q.b + q.k >= mn and (p_tur <> 'il' or h.il_id is not null)) z where z.sn = 1 order by z.puan desc, z.g desc, z.son limit 81) x), '[]'::jsonb));
end $f$;
-- Davet ekranındaki "Rakiplerim": son satranç rakipleri
create or replace function public.stc_rakipler() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.stc_oyuncu(); t timestamptz := oyun.simdi();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad), 'il', i.ad, 'acik', h.son_gorulme > t - interval '15 minutes', 'oyunda', oyun.salon_mesgul(h.id), 'kapali', exists (select 1 from oyun.kht_tercih c where c.user_id = h.id and c.davet_yok > t)) order by (h.son_gorulme > t - interval '15 minutes') desc, x.z desc)
    from (select case when q.a = p.id then q.b else q.a end u, max(q.bitis) z from oyun.stc_masa q where q.durum = 'bitti' and (q.a = p.id or q.b = p.id) group by 1 order by 2 desc limit 60) x join oyun.profiller h on h.id = x.u and not coalesce(h.yasakli, false) and not oyun.engelli(h.id, p.id) and not oyun.engelli(p.id, h.id) left join oyun.iller i on i.id = h.il_id), '[]'::jsonb);
end $f$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('satranc', 'select oyun.stc_tick()', 1, 0, 148, true) on conflict (adim) do nothing; end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'stc\_%' or p.proname = 'kht_davetim') loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'stc\_%' or p.proname like 'salon\_%' or p.proname in ('kht_bos','po_girebilir')) loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
