-- 28.12.2026 · İKİLİ OYUNLAR: DAMA, AMİRAL BATTI, ADAM ASMACA (Ercan: "Adam asmaca dama ve amiral battı şık bir şekilde hazırla" · "Yayına al")
-- Ekran: www/ikili.js (window.IKM), kurallar www/dama_kural.js ve www/amiral_kural.js, kelimeler www/adam_kelimeler.js, lobi www/oyun_salonu.js.
-- zz_20261228_satranc.sql'den SONRA, salon dosyalarının EN SONUNDA çalışır: salon_ek, salon_sayilar, salon_oyunlar, salon_mesgul, kht_bos, po_girebilir ve kht_davetim'in SON hâli buradadır
-- (önceki oyunlar "<ad>_oz", satranç "stc_*", bu oyunlar "ikm_*"). SATRANÇ SQL'İ YENİDEN ÇALIŞIRSA BU DOSYA DA ARDINDAN YENİDEN ÇALIŞTIRILMALI.
-- KALICI KURALLAR
--  1) Para, kıdem ve bahis yoktur. Yalnız galibiyet/yenilgi defteri ve haftalık puan (galibiyet 2, beraberlik 1).
--  2) Her hamleyi sunucu denetler, süreyi sunucu tutar. Bağlantısı kopan DÜŞMEZ; ancak süresi bitince kaybeder.
--  3) Gizli bilgi (rakip gemilerin yeri, gizli kelime, rakibin açtığı harfler) maç/tur bitmeden hiçbir oyuncuya ve izleyiciye GÖNDERİLMEZ: ikm_json.
--  4) Dama (Türk daması): taş ileri ve yana gider; almak zorunlu, en çok taş alan yol oynanır; alınan taş hemen kalkar; aynı hamlede geri dönülmez; son sıraya alarak varan taş almaya devam eder, hamle bitince dama olur.
--     Berabere: birer dama kalması, aynı konumun 3. kez gelmesi, 60 yarım hamle boyunca alma ve taş oynatma olmaması, anlaşma.
--  5) Amiral battı: 8x8, gemiler 4-3-3-2-2, birbirine köşeden bile değmez; vuran bir daha atar. Dizmek için 60 sn; dizmeyen olursa maç yok sayılır.
--  6) Adam asmaca: aynı kelime ikisine birden gelir, önce bulan turu alır, 3 tur alan kazanır (en çok 7 tur, tur 90 sn, oyuncu başına 7 balon).
--  7) Deftere yazılmayan maç: 8 hamleden kısa, aynı ikilinin aynı oyunda gündeki 4. ve sonraki maçı, iki hesabın aynı cihazdan oynadığı maç.
--  8) Yalnız ekranı tanıyan (ikm_ayar.min_surum ve üstü) telefona görünür. Kapalıyken yalnız kht_deneme listesi görür.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{dama,amiral,adam}' where not 'dama' = any(oyunlar);   Kapatma: update oyun.kht_ayar set oyunlar = array_remove(oyunlar,'dama');
-- Sinyal anahtarları: 'yayin:ikm:<masa>' ve 'yayin:kht:salon' (lobi ortak).
create table if not exists oyun.ikm_ayar (oyun text primary key check (oyun in ('dama','amiral','adam')), min_surum text not null default '2026.12.28-21', ad_hal text not null, tempo int[] not null, bas_sn int not null);
insert into oyun.ikm_ayar(oyun, ad_hal, tempo, bas_sn) values ('dama','damaya','{3,5,10}',45),('amiral','amiral battıya','{3}',60),('adam','adam asmacaya','{0}',90) on conflict do nothing;
create table if not exists oyun.ikm_kelime (kelime text primary key check (kelime ~ '^[ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ ]{3,40}$'), bolum text not null, ipucu text not null, acik boolean not null default true);
create table if not exists oyun.ikm_masa (
  id bigint generated always as identity primary key, oyun text not null check (oyun in ('dama','amiral','adam')), tempo smallint not null, ad text, davetli boolean not null default false, izlenir boolean not null default true,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','oyunda','bitti','iptal')),
  a uuid not null references oyun.profiller(id) on delete cascade, b uuid references oyun.profiller(id) on delete cascade, ilk smallint, onceki bigint,
  s smallint not null default 0, d jsonb not null default '{}', g jsonb not null default '{}', yari smallint not null default 0, imza bigint[] not null default '{}', hamle int not null default 0, sure int[] not null default '{0,0}', tur_at timestamptz, son_at timestamptz,
  teklif smallint, teklif_n int[] not null default '{-99,-99}', n int not null default 0, soz jsonb not null default '[]', tepki int[] not null default '{0,0,0,0}',
  kazanan smallint, neden text, sayilir boolean not null default false, olusturma timestamptz not null, gorulme timestamptz not null, baslama timestamptz, bitis timestamptz, check (a <> b)
);
create unique index if not exists ikm_masa_tek_a on oyun.ikm_masa(a) where durum in ('bekliyor','oyunda');
create unique index if not exists ikm_masa_tek_b on oyun.ikm_masa(b) where durum in ('bekliyor','oyunda');
create index if not exists ikm_masa_acik on oyun.ikm_masa(durum, son_at) where durum in ('bekliyor','oyunda');
create index if not exists ikm_masa_ikili on oyun.ikm_masa(least(a,b), greatest(a,b), bitis) where sayilir;
create index if not exists ikm_masa_bitis on oyun.ikm_masa(bitis) where durum in ('bitti','iptal');
create index if not exists ikm_masa_a on oyun.ikm_masa(a);
create index if not exists ikm_masa_b on oyun.ikm_masa(b);
create table if not exists oyun.ikm_davet (masa_id bigint not null references oyun.ikm_masa(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, davet_eden uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, red boolean not null default false, primary key (masa_id, user_id));
create index if not exists ikm_davet_kisi on oyun.ikm_davet(user_id, zaman desc);
create index if not exists ikm_davet_eden on oyun.ikm_davet(davet_eden, zaman desc);
create table if not exists oyun.ikm_seyirci (id bigint generated always as identity primary key, masa_id bigint not null references oyun.ikm_masa(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, metin text not null check (char_length(metin) <= 140), gizli boolean not null default false, zaman timestamptz not null default clock_timestamp());
create index if not exists ikm_seyirci_masa on oyun.ikm_seyirci(masa_id, id desc);
create index if not exists ikm_seyirci_kisi on oyun.ikm_seyirci(user_id, zaman desc);
create unlogged table if not exists oyun.ikm_izle (masa_id bigint not null, user_id uuid not null, son timestamptz not null, tepki timestamptz, primary key (masa_id, user_id));
-- donem 2000-01-01 = tüm zamanlar, ötekiler haftanın pazartesisi; puan = 2 x galibiyet + beraberlik
create table if not exists oyun.ikm_puan (oyun text not null, user_id uuid not null references oyun.profiller(id) on delete cascade, donem date not null, puan int not null, g int not null default 0, b int not null default 0, k int not null default 0, son timestamptz not null, primary key (user_id, oyun, donem));
create index if not exists ikm_puan_sira on oyun.ikm_puan(oyun, donem, puan desc, son);
do $g$ declare r text; begin
  foreach r in array array['ikm_ayar','ikm_kelime','ikm_masa','ikm_davet','ikm_seyirci','ikm_izle','ikm_puan'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
  if to_regprocedure('oyun.baglanti_engel_trg()') is not null then
    execute $t$create or replace trigger baglanti_engel before insert on oyun.ikm_seyirci for each row execute function oyun.baglanti_engel_trg('user_id')$t$;
    execute $t$create or replace trigger baglanti_engel before insert or update of ad on oyun.ikm_masa for each row when (new.ad is not null) execute function oyun.baglanti_engel_trg('a','ad')$t$;
  end if;
  if to_regprocedure('oyun.gozalti_yazi_engel_trg()') is not null then execute $t$create or replace trigger gozalti_yazi_engel before insert on oyun.ikm_seyirci for each row execute function oyun.gozalti_yazi_engel_trg('user_id')$t$; end if;
  if to_regprocedure('oyun.tg_mod_ifsa()') is not null then execute $t$create or replace trigger mod_ifsa before insert on oyun.ikm_seyirci for each row execute function oyun.tg_mod_ifsa()$t$; end if;
end $g$;

-- ---------------------------------------------------------------- TÜRK DAMASI KURALI (dama_kural.js ile birebir aynı sonuç vermeli)
-- k: 64 harf, sol üst = 0; w/W beyaz taş/dama (yukarı gider), b/B kırmızı taş/dama. s: 0 beyaz, 1 kırmızı. Yönler: 0 yukarı, 1 sağ, 2 aşağı, 3 sol.
create or replace function oyun.dam_adim(q int, y int) returns int language sql immutable set search_path = '' as $f$
  select case y when 0 then case when q > 7 then q - 8 end when 1 then case when q % 8 < 7 then q + 1 end when 2 then case when q < 56 then q + 8 end else case when q % 8 > 0 then q - 1 end end $f$;
-- q'daki taş (tahtadan kaldırılmış olarak verilir) art arda en çok kaç taş alabilir
create or replace function oyun.dam_al(k text, q int, r int, dm boolean, geldi int) returns int language plpgsql immutable set search_path = '' as $f$
declare en int := 0; y int; v int; e int; t text; i int; ra text := case when r = 0 then 'bB' else 'wW' end;
begin
  for y in 0..3 loop
    continue when geldi >= 0 and y = (geldi + 2) % 4; continue when not dm and y = case when r = 0 then 2 else 0 end;
    v := oyun.dam_adim(q, y); if dm then while v is not null and substr(k, v+1, 1) = '.' loop v := oyun.dam_adim(v, y); end loop; end if;
    continue when v is null or position(substr(k, v+1, 1) in ra) = 0;
    e := oyun.dam_adim(v, y); continue when e is null or substr(k, e+1, 1) <> '.'; t := overlay(k placing '.' from v+1 for 1);
    loop i := 1 + oyun.dam_al(t, e, r, dm, y); if i > en then en := i; end if; exit when not dm; e := oyun.dam_adim(e, y); exit when e is null or substr(k, e+1, 1) <> '.'; end loop;
  end loop;
  return en;
end $f$;
create or replace function oyun.dam_en(k text, s int) returns int language plpgsql immutable set search_path = '' as $f$
declare en int := 0; c text; i int;
begin
  for q in 0..63 loop c := substr(k, q+1, 1); continue when c = '.' or (lower(c) = 'w') <> (s = 0); i := oyun.dam_al(overlay(k placing '.' from q+1 for 1), q, s, c = upper(c), -1); if i > en then en := i; end if; end loop;
  return en;
end $f$;
-- yol: [çıkış, konduğu kareler…]. Kurala uymuyorsa null; uyuyorsa {k: yeni tahta, al: alınan kareler}
create or replace function oyun.dam_yap(k text, s int, yol int[]) returns jsonb language plpgsql immutable set search_path = '' as $f$
declare q int := yol[1]; c text; dm boolean; en int; al int[] := '{}'; g int := -1; y int; h int; v int; a int; ra text := case when s = 0 then 'bB' else 'wW' end; x text; boy int := cardinality(yol);
begin
  if boy is null or boy < 2 or boy > 20 or array_position(yol, null) is not null or exists (select 1 from unnest(yol) z where z not between 0 and 63) then return null; end if;
  c := substr(k, q+1, 1); if c = '.' or (lower(c) = 'w') <> (s = 0) then return null; end if; dm := c = upper(c);
  en := oyun.dam_en(k, s); if (en = 0 and boy <> 2) or (en > 0 and boy <> en + 1) then return null; end if;
  k := overlay(k placing '.' from q+1 for 1);
  for i in 2..boy loop
    h := yol[i]; if h = q then return null; elsif h % 8 = q % 8 then y := case when h < q then 0 else 2 end; elsif h / 8 = q / 8 then y := case when h > q then 1 else 3 end; else return null; end if;
    if (g >= 0 and y = (g + 2) % 4) or (not dm and y = case when s = 0 then 2 else 0 end) then return null; end if;
    v := q; a := null;
    loop v := oyun.dam_adim(v, y); x := substr(k, v+1, 1); if v = h then if x <> '.' then return null; end if; exit; end if;
      if x <> '.' then if a is not null or en = 0 or position(x in ra) = 0 then return null; end if; a := v; elsif not dm and a is null then return null; end if; end loop;
    if en > 0 then if a is null or (not dm and v <> oyun.dam_adim(a, y)) then return null; end if; k := overlay(k placing '.' from a+1 for 1); al := al || a; end if;
    q := h; g := y;
  end loop;
  if c = 'w' and q < 8 then c := 'W'; elsif c = 'b' and q > 55 then c := 'B'; end if;
  return jsonb_build_object('k', overlay(k placing c from q+1 for 1), 'al', to_jsonb(al));
end $f$;
create or replace function oyun.dam_var(k text, s int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare c text; v int;
begin
  for q in 0..63 loop c := substr(k, q+1, 1); continue when c = '.' or (lower(c) = 'w') <> (s = 0);
    for y in 0..3 loop continue when c <> upper(c) and y = case when s = 0 then 2 else 0 end; v := oyun.dam_adim(q, y); if v is not null and substr(k, v+1, 1) = '.' then return true; end if; end loop; end loop;
  return oyun.dam_en(k, s) > 0;
end $f$;

-- ---------------------------------------------------------------- AMİRAL BATTI KURALI (amiral_kural.js ile aynı)
create or replace function oyun.amr_kare(i int, q int, dik boolean) returns int[] language sql immutable set search_path = '' as $f$
  select case when q between 0 and 63 and i between 1 and 5 and dik is not null and (case when dik then q/8 else q%8 end) + (array[4,3,3,2,2])[i] <= 8
    then (select array_agg(q + z * case when dik then 8 else 1 end order by z) from generate_series(0, (array[4,3,3,2,2])[i] - 1) z) end $f$;
create or replace function oyun.amr_cevre(l int[]) returns int[] language sql immutable set search_path = '' as $f$
  select array_agg(distinct (z/8 + a) * 8 + z%8 + b) from unnest(l) z, generate_series(-1,1) a, generate_series(-1,1) b where z/8 + a between 0 and 7 and z%8 + b between 0 and 7 $f$;
-- f: [[kare, dik 0/1], …] beş gemi, sırası sabit (4, 3, 3, 2, 2)
create or replace function oyun.amr_gecerli(f jsonb) returns boolean language plpgsql immutable set search_path = '' as $f$
declare dolu int[] := '{}'; l int[];
begin
  if f is null or jsonb_typeof(f) <> 'array' or jsonb_array_length(f) <> 5 then return false; end if;
  for i in 1..5 loop
    if jsonb_typeof(f -> (i-1)) <> 'array' or (f -> (i-1))::text !~ '^\[\d{1,2}, ?[01]\]$' then return false; end if;
    l := oyun.amr_kare(i, (f -> (i-1) ->> 0)::int, (f -> (i-1) ->> 1) = '1'); if l is null or oyun.amr_cevre(l) && dolu then return false; end if; dolu := dolu || l;
  end loop;
  return true;
end $f$;

-- ---------------------------------------------------------------- MASA
create or replace function oyun.ikm_gorur(u uuid, p_oyun text) returns boolean language sql stable set search_path = '' as $f$
  select coalesce((select (coalesce((select p_oyun = any(h.oyunlar) from oyun.kht_ayar h where h.id), false) or exists (select 1 from oyun.kht_deneme where user_id = u)) and oyun.istemci_en_az(u, q.min_surum) from oyun.ikm_ayar q where q.oyun = p_oyun), false) $f$;
-- p_oyun null: herhangi biri açıksa yeter (var olan masada iş yapanlar)
create or replace function oyun.ikm_oyuncu(p_oyun text) returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu();
begin
  if p_oyun is null then if not exists (select 1 from oyun.ikm_ayar q where oyun.ikm_gorur(p.id, q.oyun)) then raise exception 'Bu oyun şu an kapalı ya da oyunun eski sürümündesin. Oyunu kapatıp yeniden aç.'; end if;
  elsif not oyun.ikm_gorur(p.id, p_oyun) then raise exception 'Bu oyun şu an kapalı ya da oyunun eski sürümündesin. Oyunu kapatıp yeniden aç.'; end if;
  return p;
end $f$;
create or replace function oyun.ikm_renk(m oyun.ikm_masa, u uuid) returns int language sql immutable set search_path = '' as $f$
  select case when m.ilk is null then null when u = m.a then case when m.ilk = 0 then 0 else 1 end when u = m.b then case when m.ilk = 1 then 0 else 1 end end $f$;
create or replace function oyun.ikm_kim(m oyun.ikm_masa, p_renk int) returns uuid language sql immutable set search_path = '' as $f$
  select case when (m.ilk = 0) = (p_renk = 0) then m.a else m.b end $f$;
create or replace function oyun.ikm_bakar(m oyun.ikm_masa, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select m.izlenir or u = m.a or u is not distinct from m.b or exists (select 1 from oyun.ikm_davet where masa_id = m.id and user_id = u) $f$;
create or replace function oyun.ikm_sinyal(p_masa bigint, p_salon boolean) returns void language plpgsql set search_path = '' as $f$
begin perform oyun.canli_sinyal('yayin:ikm:' || p_masa); if p_salon then perform oyun.canli_sinyal('yayin:kht:salon'); end if; end $f$;
create or replace function oyun.ikm_iptal(m oyun.ikm_masa, p_neden text) returns oyun.ikm_masa language plpgsql volatile set search_path = '' as $f$
begin m.durum := 'iptal'; m.neden := p_neden; m.bitis := clock_timestamp(); m.son_at := null; m.n := m.n + 1; return m; end $f$;
create or replace function oyun.ikm_kilit(u uuid) returns void language sql volatile set search_path = '' as $f$ select pg_advisory_xact_lock(hashtextextended('ikm:' || u, 0)) $f$;
create or replace function oyun.ikm_kaydet(m oyun.ikm_masa) returns void language sql volatile set search_path = '' as $f$
  update oyun.ikm_masa set b = m.b, durum = m.durum, ilk = m.ilk, s = m.s, d = m.d, g = m.g, yari = m.yari, imza = m.imza, hamle = m.hamle, sure = m.sure, tur_at = m.tur_at, son_at = m.son_at,
    teklif = m.teklif, teklif_n = m.teklif_n, n = m.n, soz = m.soz, kazanan = m.kazanan, neden = m.neden, sayilir = m.sayilir, baslama = m.baslama, bitis = m.bitis, gorulme = m.gorulme where id = m.id $f$;
-- Oyunun görünen hâli. o: bakanın yeri (0, 1; izleyicide null). Gizli bilgi yalnız sahibine, maç ya da tur bitince herkese gider.
create or replace function oyun.ikm_durum(m oyun.ikm_masa, o int) returns jsonb language plpgsql stable set search_path = '' as $f$
declare v jsonb; k oyun.ikm_kelime; t timestamptz := clock_timestamp(); w text; h text; gm jsonb := '[]'; y jsonb; f jsonb;
begin
  if m.durum = 'bekliyor' then return null; end if;
  if m.oyun = 'dama' then return m.d; end if;
  if m.oyun = 'amiral' then
    for z in 0..1 loop
      f := m.g -> 'f' -> z; y := '[]';
      if jsonb_typeof(f) = 'array' then select coalesce(jsonb_agg(jsonb_build_array(i-1, (f -> (i-1) ->> 0)::int, (f -> (i-1) ->> 1)::int) order by i), '[]') into y from generate_series(1,5) i
         where o is not distinct from z or m.durum = 'bitti' or substr(m.d -> 'iz' ->> z, (f -> (i-1) ->> 0)::int + 1, 1) = '3'; end if;
      gm := gm || jsonb_build_array(y);
    end loop;
    return m.d || jsonb_build_object('gemi', gm);
  end if;
  -- adam asmaca
  v := m.d; if m.durum <> 'oyunda' then return v; end if;
  select * into k from oyun.ikm_kelime where kelime = m.g ->> 'w';
  v := v || jsonb_build_object('bolum', k.bolum, 'ipucu', k.ipucu, 'basla', greatest(0, round(extract(epoch from m.tur_at - t) * 1000)), 'kalan', greatest(0, round(extract(epoch from m.son_at - t) * 1000)));
  w := regexp_replace(m.g ->> 'w', '[^ ]', '_', 'g');
  if o is not null then h := m.g -> 'h' ->> o; v := v || jsonb_build_object('harf', h); if h <> '' then w := regexp_replace(m.g ->> 'w', '[^ ' || h || ']', '_', 'g'); end if; end if;
  return v || jsonb_build_object('desen', w);
end $f$;
create or replace function oyun.ikm_json(m oyun.ikm_masa, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', m.id, 'oyun', m.oyun, 'tempo', m.tempo, 'ad', m.ad, 'davetli', m.davetli, 'izlenir', m.izlenir, 'durum', m.durum, 'a', oyun.kht_kisi(m.a), 'b', case when m.b is not null then oyun.kht_kisi(m.b) end,
    'ben', oyun.ikm_renk(m, u), 'kisiler', case when m.ilk is not null then jsonb_build_array(oyun.kht_kisi(oyun.ikm_kim(m, 0)), oyun.kht_kisi(oyun.ikm_kim(m, 1))) end,
    's', m.s, 'd', oyun.ikm_durum(m, oyun.ikm_renk(m, u)), 'hamle', m.hamle, 'n', m.n, 'sure', to_jsonb(m.sure), 'teklif', m.teklif, 'soz', m.soz, 'tepki', to_jsonb(m.tepki),
    'gecen', case when m.durum = 'oyunda' and m.oyun <> 'adam' then greatest(0, round(extract(epoch from clock_timestamp() - m.tur_at) * 1000)) end,
    'ilk', case when m.durum = 'oyunda' and ((m.oyun = 'dama' and m.hamle < 2) or (m.oyun = 'amiral' and m.d ->> 'ev' = 'diz')) then greatest(0, round(extract(epoch from m.son_at - clock_timestamp()) * 1000)) end,
    'izleyen', (select count(*) from oyun.ikm_izle z where z.masa_id = m.id and z.son > clock_timestamp() - interval '100 seconds'), 'kazanan', m.kazanan, 'neden', m.neden, 'sayilir', m.sayilir)
  || jsonb_build_object('cagrilan', case when u = m.a and m.durum = 'bekliyor' then coalesce((select jsonb_agg(oyun.kht_kisi(d.user_id) || jsonb_build_object('red', d.red) order by d.zaman) from oyun.ikm_davet d where d.masa_id = m.id), '[]'::jsonb) end,
    'seyirci', case when m.durum = 'bitti' or (u <> m.a and u is distinct from m.b) then
        (select case when s.seyirci then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id)
           from (select * from oyun.ikm_seyirci y where y.masa_id = m.id and not y.gizli and (u is null or not oyun.engelli(u, y.user_id)) order by y.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end from oyun.kht_ayar s where s.id) end) $f$;
-- p_kazanan: 0, 1 ya da 2 (berabere)
create or replace function oyun.ikm_bitir(m oyun.ikm_masa, p_kazanan int, p_neden text) returns oyun.ikm_masa language plpgsql volatile set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); gun date := (t at time zone 'Europe/Istanbul')::date; c1 text; c2 text; hafta date := date_trunc('week', gun::timestamp)::date;
begin
  m.durum := 'bitti'; m.kazanan := p_kazanan; m.neden := p_neden; m.bitis := t; m.son_at := null; m.teklif := null; m.n := m.n + 1;
  c1 := oyun.son_cihaz(m.a); c2 := oyun.son_cihaz(m.b);
  perform pg_advisory_xact_lock(hashtextextended('ikm2:' || least(m.a, m.b) || greatest(m.a, m.b), 0));
  m.sayilir := m.hamle >= 8 and (c1 is null or c2 is null or c1 <> c2)
    and (select count(*) from oyun.ikm_masa q where q.sayilir and q.oyun = m.oyun and least(q.a, q.b) = least(m.a, m.b) and greatest(q.a, q.b) = greatest(m.a, m.b) and q.bitis >= (gun::timestamp at time zone 'Europe/Istanbul')) < 3;
  if m.sayilir then
    insert into oyun.ikm_puan as x (oyun, user_id, donem, puan, g, b, k, son)
      select m.oyun, v.u, v.d, case when p_kazanan = 2 then 1 when p_kazanan = v.o then 2 else 0 end, (p_kazanan = v.o)::int, (p_kazanan = 2)::int, (p_kazanan = 1 - v.o)::int, t
        from (select oyun.ikm_kim(m, o) u, o, d from generate_series(0,1) o, unnest(array[date '2000-01-01', hafta]) d) v order by v.u, v.d
      on conflict (user_id, oyun, donem) do update set puan = x.puan + excluded.puan, g = x.g + excluded.g, b = x.b + excluded.b, k = x.k + excluded.k, son = excluded.son;
  end if;
  return m;
end $f$;
-- Adam asmaca: yeni kelime. p_ara: ekranda önceki turun sonucu dururken beklenen süre
create or replace function oyun.ikm_kelime_ver(m oyun.ikm_masa, p_ara int) returns oyun.ikm_masa language plpgsql volatile set search_path = '' as $f$
declare w text;
begin
  -- iki oyuncunun son maçlarında çıkan kelimeler yeniden gelmesin (hepsi çıktıysa rastgele)
  select k.kelime into w from oyun.ikm_kelime k where k.acik order by (coalesce(m.g -> 'kul', '[]') ? k.kelime), exists (select 1 from (select q.g from oyun.ikm_masa q where q.oyun = 'adam' and q.id <> m.id and (q.a in (m.a, m.b) or q.b in (m.a, m.b)) order by q.id desc limit 40) z where z.g -> 'kul' ? k.kelime), random() limit 1;
  if w is null then raise exception 'Kelime listesi boş.'; end if;
  m.g := jsonb_build_object('w', w, 'h', '["",""]'::jsonb, 'kul', coalesce(m.g -> 'kul', '[]') || to_jsonb(w));
  m.d := m.d || jsonb_build_object('tur', coalesce((m.d ->> 'tur')::int, 0) + 1, 'yn', '[0,0]'::jsonb, 'ac', '[0,0]'::jsonb);
  m.tur_at := clock_timestamp() + make_interval(secs => p_ara); m.son_at := m.tur_at + make_interval(secs => (select bas_sn from oyun.ikm_ayar where oyun = 'adam')); m.n := m.n + 1; return m;
end $f$;
-- Turu kapatır: p_kaz 0/1 bulan, null kimse bulamadı
create or replace function oyun.ikm_tur_bitir(m oyun.ikm_masa, p_kaz int) returns oyun.ikm_masa language plpgsql volatile set search_path = '' as $f$
declare k oyun.ikm_kelime; x int; y int; bos boolean := m.g -> 'h' ->> 0 = '' and m.g -> 'h' ->> 1 = '';
begin
  select * into k from oyun.ikm_kelime where kelime = m.g ->> 'w';
  m.d := m.d || jsonb_build_object('son', jsonb_build_object('tur', m.d -> 'tur', 'kelime', m.g ->> 'w', 'kaz', p_kaz, 'bolum', k.bolum));
  if p_kaz is not null then m.d := jsonb_set(m.d, array['skor', p_kaz::text], to_jsonb((m.d -> 'skor' ->> p_kaz)::int + 1)); end if;
  x := (m.d -> 'skor' ->> 0)::int; y := (m.d -> 'skor' ->> 1)::int;
  if bos and m.hamle = 0 then return oyun.ikm_iptal(m, 'baslamadi'); end if;
  if greatest(x, y) >= 3 or (m.d ->> 'tur')::int >= 7 or bos then return oyun.ikm_bitir(m, case when x > y then 0 when y > x then 1 else 2 end, case when greatest(x, y) >= 3 then 'skor' when bos then 'hareketsiz' else 'tur' end); end if;
  return oyun.ikm_kelime_ver(m, 5);
end $f$;
-- Süresi dolanı ilerletir. Kilit alınamazsa beklemez; başkası zaten ilerletiyordur.
create or replace function oyun.ikm_sure(p_masa bigint) returns void language plpgsql volatile set search_path = '' as $f$
declare m oyun.ikm_masa;
begin
  select * into m from oyun.ikm_masa where id = p_masa and durum = 'oyunda' and son_at < clock_timestamp() for update skip locked;
  if m.id is null then return; end if;
  if m.oyun = 'adam' then m := oyun.ikm_tur_bitir(m, null);
  elsif (m.oyun = 'dama' and m.hamle < 2) or (m.oyun = 'amiral' and m.d ->> 'ev' = 'diz') then m := oyun.ikm_iptal(m, 'baslamadi');
  else m.sure[m.s + 1] := 0; m := oyun.ikm_bitir(m, 1 - m.s, 'sure'); end if;
  perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, m.durum <> 'oyunda');
end $f$;
create or replace function oyun.ikm_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare r record; t timestamptz := clock_timestamp();
begin
  for r in select id from oyun.ikm_masa where durum = 'oyunda' and son_at < t - interval '2 seconds' order by son_at limit 200 loop
    begin perform oyun.ikm_sure(r.id); exception when others then raise warning 'ikm_sure %: %', r.id, sqlerrm; end;
  end loop;
  update oyun.ikm_masa set durum = 'iptal', bitis = t, n = n + 1 where durum = 'bekliyor' and gorulme < t - interval '3 minutes';
  if found then perform oyun.canli_sinyal('yayin:kht:salon'); end if;
  if extract(minute from t)::int = 17 then
    delete from oyun.ikm_izle where son < t - interval '1 hour';
    delete from public.canli_sinyal s where s.anahtar ~ '^yayin:ikm:[0-9]+$' and s.zaman < t - interval '1 day';
    delete from oyun.ikm_masa where id in (select id from oyun.ikm_masa where durum in ('bitti','iptal') and bitis < t - interval '30 days' limit 1000);
  end if;
end $f$;
-- Başka oyuna otururken: süren maç engeller, bekleyen oda kapanır
create or replace function oyun.ikm_birak(u uuid) returns void language plpgsql volatile set search_path = '' as $f$
declare r record;
begin
  select q.oyun into r from oyun.ikm_masa q where q.durum = 'oyunda' and u in (q.a, q.b) limit 1;
  if found then raise exception 'Süren bir % maçın var. Önce onu bitir.', case r.oyun when 'dama' then 'dama' when 'amiral' then 'amiral battı' else 'adam asmaca' end; end if;
  for r in update oyun.ikm_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = u returning id loop perform oyun.ikm_sinyal(r.id, true); end loop;
end $f$;
create or replace function oyun.ikm_bos(p oyun.profiller) returns void language plpgsql volatile set search_path = '' as $f$
declare o record;
begin
  if exists (select 1 from oyun.ikm_masa where durum in ('bekliyor','oyunda') and p.id in (a, b)) then raise exception 'Zaten bir masadasın. Önce o oyunu bitir ya da odanı kapat.'; end if;
  if oyun.salon_mesgul(p.id) then raise exception 'Süren bir oyunun var. Önce onu bitir.'; end if;
  if not (select yeni_masa from oyun.kht_ayar where id) or oyun.yuk_seviye() >= 2 then raise exception 'Seçim yoğunluğu nedeniyle kısa süre yeni masa açılmıyor. Birazdan yeniden dene.'; end if;
  perform oyun.stc_birak(p.id);
  for o in update oyun.kht_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = p.id returning id loop perform oyun.kht_sinyal(o.id, true); end loop;
  for o in select y.oda_id id from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik and q.durum = 'bekliyor' loop perform oyun.po_ayril(o.id, p.id); end loop;
end $f$;
create or replace function oyun.ikm_basla(m oyun.ikm_masa, u uuid) returns oyun.ikm_masa language plpgsql volatile set search_path = '' as $f$
declare q oyun.ikm_masa; t timestamptz := clock_timestamp(); sn int := (select bas_sn from oyun.ikm_ayar where oyun = m.oyun);
begin
  m.b := u; m.durum := 'oyunda'; m.baslama := oyun.simdi(); m.ilk := get_byte(uuid_send(gen_random_uuid()), 0) % 2; m.s := 0; m.hamle := 0;
  -- rövanşta ilk başlayan değişir
  if m.onceki is not null then select * into q from oyun.ikm_masa where id = m.onceki; if q.ilk is not null and u in (q.a, q.b) and m.a in (q.a, q.b) then m.ilk := case when oyun.ikm_kim(q, 0) = m.a then 1 else 0 end; end if; end if;
  m.sure := array[m.tempo * 60000, m.tempo * 60000]; m.tur_at := t; m.son_at := t + make_interval(secs => sn); m.n := m.n + 1;
  if m.oyun = 'dama' then m.d := jsonb_build_object('k', repeat('.',8) || repeat('b',16) || repeat('.',16) || repeat('w',16) || repeat('.',8)); m.imza := array[hashtextextended((m.d ->> 'k') || 0, 0)];
  elsif m.oyun = 'amiral' then m.d := jsonb_build_object('ev', 'diz', 'hazir', '[false,false]'::jsonb, 'iz', jsonb_build_array(repeat('0',64), repeat('0',64))); m.g := '{"f":[null,null]}';
  else m.d := '{"tur":0,"skor":[0,0]}'; m.g := '{}'; m := oyun.ikm_kelime_ver(m, 5); end if;
  perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, true); perform oyun.canli_sinyal('kutu:' || m.a); return m;
end $f$;

-- ---------------------------------------------------------------- EKRANIN ÇAĞIRDIKLARI
create or replace function oyun.ikm_tempo(p_oyun text, p_tempo int) returns int language plpgsql stable set search_path = '' as $f$
declare v int[] := (select tempo from oyun.ikm_ayar where oyun = p_oyun);
begin if v is null then raise exception 'Oyun bulunamadı.'; end if; if cardinality(v) = 1 then return v[1]; end if; if p_tempo is null or p_tempo <> all(v) then raise exception 'Süre 3, 5 ya da 10 dakika olabilir.'; end if; return p_tempo; end $f$;
create or replace function public.ikm_oda_ac(p_oyun text, p_tempo int default null, p_davetli boolean default false, p_izlenir boolean default true, p_ad text default null, p_onceki bigint default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(p_oyun); m oyun.ikm_masa; t timestamptz := clock_timestamp(); v_ad text := nullif(btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')), ''); tm int := oyun.ikm_tempo(p_oyun, p_tempo);
begin
  if v_ad is not null then
    if char_length(v_ad) > 28 then raise exception 'Oda adı en fazla 28 karakter olabilir.'; end if;
    if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then v_ad := null; else v_ad := oyun.po_yazi(v_ad, 28, false); end if;
  end if;
  perform oyun.ikm_kilit(p.id); perform oyun.ikm_bos(p);
  insert into oyun.ikm_masa(oyun, tempo, davetli, izlenir, ad, a, onceki, olusturma, gorulme) values (p_oyun, tm, coalesce(p_davetli, false), coalesce(p_izlenir, true), v_ad, p.id, p_onceki, t, t) returning * into m;
  perform oyun.canli_sinyal('yayin:kht:salon'); return oyun.ikm_json(m, p.id);
end $f$;
create or replace function public.ikm_katil(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller; m oyun.ikm_masa;
begin
  p := oyun.ikm_oyuncu(coalesce((select oyun from oyun.ikm_masa where id = p_masa), 'dama'));
  perform oyun.ikm_kilit(p.id); select * into m from oyun.ikm_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'bekliyor' then raise exception 'Bu masa artık boş değil.'; end if;
  if m.a = p.id then return oyun.ikm_json(m, p.id); end if;
  if m.davetli and not exists (select 1 from oyun.ikm_davet where masa_id = m.id and user_id = p.id) then raise exception 'Bu masa yalnız davetlilere açık.'; end if;
  if oyun.engelli(m.a, p.id) or oyun.engelli(p.id, m.a) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  perform oyun.ikm_bos(p); return oyun.ikm_json(oyun.ikm_basla(m, p.id), p.id);
end $f$;
create or replace function public.ikm_hemen(p_oyun text, p_tempo int default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(p_oyun); m oyun.ikm_masa; tm int := oyun.ikm_tempo(p_oyun, p_tempo);
begin
  perform oyun.ikm_kilit(p.id); perform oyun.ikm_bos(p); perform pg_advisory_xact_lock(hashtextextended('ikmh:' || p_oyun || tm, 0));   -- aynı anda basan iki kişi iki ayrı oda açmasın
  select q.* into m from oyun.ikm_masa q where q.durum = 'bekliyor' and not q.davetli and q.oyun = p_oyun and q.tempo = tm and q.a <> p.id and q.gorulme > clock_timestamp() - interval '45 seconds'
     and not oyun.engelli(q.a, p.id) and not oyun.engelli(p.id, q.a) order by q.id limit 1 for update of q skip locked;
  if m.id is null then return public.ikm_oda_ac(p_oyun, tm); end if;
  return oyun.ikm_json(oyun.ikm_basla(m, p.id), p.id);
end $f$;
create or replace function public.ikm_masa(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; t timestamptz := clock_timestamp();
begin
  select * into m from oyun.ikm_masa where id = p_masa;
  if m.id is null then raise exception 'Masa bulunamadı.'; end if;
  if not oyun.ikm_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if m.durum = 'oyunda' and m.son_at < t then perform oyun.ikm_sure(m.id); select * into m from oyun.ikm_masa where id = p_masa; end if;
  if m.durum = 'bekliyor' and m.a = p.id and m.gorulme < t - interval '15 seconds' then update oyun.ikm_masa set gorulme = t where id = m.id and durum = 'bekliyor'; end if;
  if m.durum = 'oyunda' and p.id <> m.a and p.id <> m.b then
    insert into oyun.ikm_izle as z (masa_id, user_id, son) values (m.id, p.id, t) on conflict (masa_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '40 seconds';
  end if;
  return oyun.ikm_json(m, p.id);
end $f$;
-- p_h: hamlenin sıra numarası (0 = ilk). Geç gelen ya da çift gönderilen hamle işlenmez, güncel durum döner. Adam asmacada p_h = tur.
-- p_v: dama {"yol":[çıkış, kareler…]} · amiral {"gemi":[[kare,dik],…]} dizerken, {"q":kare} atışta · adam {"h":"A"}
create or replace function public.ikm_oyna(p_masa bigint, p_h int, p_v jsonb) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; o int; t timestamptz := clock_timestamp(); v jsonb; al boolean; im bigint; q int; h text; w text; iz text; f jsonb; l int[]; c int[]; yk text; r text; tamam boolean;
begin
  select * into m from oyun.ikm_masa where id = p_masa for update;
  if m.id is null or p.id not in (m.a, coalesce(m.b, m.a)) then raise exception 'Bu masada oynayamazsın.'; end if;
  o := oyun.ikm_renk(m, p.id);
  if m.durum <> 'oyunda' then return oyun.ikm_json(m, p.id) || jsonb_build_object('gec', true); end if;
  if m.son_at < t then perform oyun.ikm_sure(m.id); select * into m from oyun.ikm_masa where id = p_masa; return oyun.ikm_json(m, p.id) || jsonb_build_object('gec', true); end if;

  if m.oyun = 'adam' then
    h := p_v ->> 'h'; if h is null or h !~ '^[ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ]$' then raise exception 'Harf seçilemedi.'; end if;
    if (m.d ->> 'tur')::int is distinct from p_h or m.tur_at > t or position(h in m.g -> 'h' ->> o) > 0 or (m.d -> 'yn' ->> o)::int >= 7 then return oyun.ikm_json(m, p.id) || jsonb_build_object('gec', true); end if;
    w := m.g ->> 'w'; yk := (m.g -> 'h' ->> o) || h; m.g := jsonb_set(m.g, array['h', o::text], to_jsonb(yk)); m.hamle := m.hamle + 1; m.n := m.n + 1;
    if position(h in w) > 0 then
      m.d := jsonb_set(m.d, array['ac', o::text], to_jsonb(length(regexp_replace(w, '[^' || yk || ']', '', 'g'))));
      if regexp_replace(w, '[ ' || yk || ']', '', 'g') = '' then m := oyun.ikm_tur_bitir(m, o); end if;
    else
      m.d := jsonb_set(m.d, array['yn', o::text], to_jsonb((m.d -> 'yn' ->> o)::int + 1));
      if (m.d -> 'yn' ->> 0)::int >= 7 and (m.d -> 'yn' ->> 1)::int >= 7 then m := oyun.ikm_tur_bitir(m, null); end if;
    end if;
    perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, m.durum <> 'oyunda'); return oyun.ikm_json(m, p.id);
  end if;

  if m.oyun = 'amiral' and m.d ->> 'ev' = 'diz' then
    if (m.d -> 'hazir' ->> o)::boolean then return oyun.ikm_json(m, p.id); end if;
    if not p_v ? 'gemi' then return oyun.ikm_json(m, p.id) || jsonb_build_object('gec', true); end if;
    if not oyun.amr_gecerli(p_v -> 'gemi') then raise exception 'Gemiler kurala uygun yerleşmemiş. Birbirine değmemeli, denizin dışına taşmamalı.'; end if;
    m.g := jsonb_set(m.g, array['f', o::text], p_v -> 'gemi'); m.d := jsonb_set(m.d, array['hazir', o::text], 'true'); m.n := m.n + 1;
    if (m.d -> 'hazir' ->> 0)::boolean and (m.d -> 'hazir' ->> 1)::boolean then m.d := m.d || '{"ev":"sav"}'; m.s := 0; m.tur_at := t; m.son_at := t + make_interval(secs => m.sure[1] / 1000.0); end if;
    perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, false); return oyun.ikm_json(m, p.id);
  end if;

  if m.s <> o or m.hamle is distinct from p_h then return oyun.ikm_json(m, p.id) || jsonb_build_object('gec', true); end if;
  if m.oyun = 'dama' then
    if jsonb_typeof(p_v -> 'yol') is distinct from 'array' or (p_v ->> 'yol') !~ '^\[[0-9, ]+\]$' then raise exception 'Bu hamle kurala uymuyor.'; end if;
    l := array(select z::int from jsonb_array_elements_text(p_v -> 'yol') with ordinality e(z, i) order by i); v := oyun.dam_yap(m.d ->> 'k', m.s, l);
    if v is null then raise exception 'Bu hamle kurala uymuyor.'; end if;
    al := jsonb_array_length(v -> 'al') > 0; yk := substr(m.d ->> 'k', l[1] + 1, 1); m.d := jsonb_build_object('k', v ->> 'k', 'son', jsonb_build_object('yol', to_jsonb(l), 'al', v -> 'al'));
  else
    if coalesce(p_v ->> 'q', '') !~ '^\d{1,2}$' or (p_v ->> 'q')::int > 63 then raise exception 'Kare seçilemedi.'; end if; q := (p_v ->> 'q')::int;
    iz := m.d -> 'iz' ->> (1-o); if substr(iz, q+1, 1) <> '0' then raise exception 'Bu kareye zaten atış yapıldı.'; end if;
    f := m.g -> 'f' -> (1-o); r := 'bos'; tamam := false;
    for i in 1..5 loop
      l := oyun.amr_kare(i, (f -> (i-1) ->> 0)::int, (f -> (i-1) ->> 1) = '1');
      if q = any(l) then
        r := 'isabet'; iz := overlay(iz placing '2' from q+1 for 1);
        if not exists (select 1 from unnest(l) z where substr(iz, z+1, 1) <> '2') then
          r := 'batti'; foreach im in array oyun.amr_cevre(l) loop if substr(iz, im::int+1, 1) = '0' then iz := overlay(iz placing '4' from im::int+1 for 1); end if; end loop;
          foreach im in array l loop iz := overlay(iz placing '3' from im::int+1 for 1); end loop;
          tamam := length(replace(iz, '3', '')) = 50; m.d := m.d || jsonb_build_object('bat', i-1);
        end if; exit;
      end if;
    end loop;
    if r = 'bos' then iz := overlay(iz placing '1' from q+1 for 1); end if;
    m.d := jsonb_set(m.d, array['iz', (1-o)::text], to_jsonb(iz)) || jsonb_build_object('son', jsonb_build_object('q', q, 'o', o, 'r', r));
  end if;
  -- süre: damada ilk iki hamlede işlemez; geçen süre düşer, her hamlede eklenti gelir (3+2, 5+3, 10+5; amiral 3+3), başlangıç süresini geçmez
  if m.oyun = 'amiral' or m.hamle >= 2 then
    m.sure[o+1] := least(greatest(1, m.sure[o+1] - greatest(0, extract(epoch from t - m.tur_at) * 1000 - 250)::int) + case when m.oyun = 'amiral' then 3000 when m.tempo = 3 then 2000 when m.tempo = 5 then 3000 else 5000 end, greatest(m.sure[o+1], m.tempo * 60000));
  end if;
  m.hamle := m.hamle + 1; m.n := m.n + 1; m.tur_at := t; if m.teklif is not null and m.teklif <> o then m.teklif := null; end if;
  if m.oyun = 'dama' or r = 'bos' then m.s := 1 - m.s; end if;
  m.son_at := t + case when m.oyun = 'dama' and m.hamle < 2 then make_interval(secs => (select bas_sn from oyun.ikm_ayar where oyun = 'dama')) else make_interval(secs => (m.sure[m.s+1] + 250) / 1000.0) end;
  if m.oyun = 'amiral' then if tamam then m := oyun.ikm_bitir(m, o, 'batti'); end if;
  else
    w := m.d ->> 'k'; im := hashtextextended(w || m.s, 0);
    if al then m.imza := array[im]; else m.imza := m.imza || im; end if; if al or yk in ('w','b') then m.yari := 0; else m.yari := m.yari + 1; end if;
    if not oyun.dam_var(w, m.s) then m := oyun.ikm_bitir(m, o, case when position(case when m.s = 0 then 'w' else 'b' end in lower(w)) = 0 then 'bitti' else 'kilit' end);
    elsif length(replace(w, '.', '')) = 2 and position('W' in w) > 0 and position('B' in w) > 0 then m := oyun.ikm_bitir(m, 2, 'dama');
    elsif (select count(*) from unnest(m.imza) x where x = im) >= 3 then m := oyun.ikm_bitir(m, 2, 'tekrar');
    elsif m.yari >= 60 then m := oyun.ikm_bitir(m, 2, 'sessiz'); end if;
  end if;
  perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, m.durum = 'bitti'); return oyun.ikm_json(m, p.id);
end $f$;
-- Bekleyen masayı kapatır; oyundaysa terk sayılır (oyun fiilen başlamadıysa maç yok sayılır).
create or replace function public.ikm_kalk(p_masa bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.ikm_masa;
begin
  select * into m from oyun.ikm_masa where id = p_masa for update;
  if m.id is null or (p.id <> m.a and p.id is distinct from m.b) then raise exception 'Bu masada değilsin.'; end if;
  if m.durum = 'bekliyor' then m := oyun.ikm_iptal(m, 'kapandi');
  elsif m.durum = 'oyunda' then if (m.hamle < (case when m.oyun = 'dama' then 2 else 1 end)) then m := oyun.ikm_iptal(m, 'baslamadi'); else m := oyun.ikm_bitir(m, 1 - oyun.ikm_renk(m, p.id), 'terk'); end if;
  else return oyun.ikm_json(m, p.id); end if;
  perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, true); return oyun.ikm_json(m, p.id);
end $f$;
create or replace function public.ikm_davet_et(p_masa bigint, p_kad text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); h oyun.profiller; m oyun.ikm_masa; t timestamptz := oyun.simdi();
begin
  select * into m from oyun.ikm_masa where id = p_masa; if m.id is null or m.a <> p.id or m.durum <> 'bekliyor' then raise exception 'Davet için bekleyen bir odan olmalı.'; end if;
  h := oyun.profil_bul(p_kad); if h.id = p.id then raise exception 'Kendini davet edemezsin.'; end if;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if not oyun.kht_gorur(h.id) then raise exception 'Oyun Salonu bu oyuncuya henüz açık değil.'; end if;
  if not oyun.ikm_gorur(h.id, m.oyun) then raise exception 'Bu oyuncunun oyunu henüz yenilenmemiş. Oyunu kapatıp açınca davet edebilirsin.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.kht_tercih where user_id = h.id and davet_yok > t) then raise exception 'Bu oyuncu bugün davet almıyor.'; end if;
  if oyun.salon_mesgul(h.id) then raise exception 'Bu oyuncu şu an başka bir masada oynuyor.'; end if;
  if exists (select 1 from oyun.ikm_davet where masa_id = m.id and user_id = h.id) then raise exception 'Bu oyuncuyu bu masaya zaten davet ettin.'; end if;
  if (select count(*) from oyun.ikm_davet where davet_eden = p.id and zaman > t - interval '24 hours') >= (select davet_gunluk from oyun.kht_ayar where id) then raise exception 'Bugünlük davet hakkın doldu.'; end if;
  if (select count(*) from oyun.ikm_davet where davet_eden = p.id and user_id = h.id and zaman > t - interval '1 hour') >= 2 then raise exception 'Bu oyuncuyu son bir saatte iki kez davet ettin. Biraz bekle.'; end if;
  insert into oyun.ikm_davet(masa_id, user_id, davet_eden, zaman) values (m.id, h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s seni %s çağırıyor. Sohbet › Oyun Salonu''ndan masaya oturabilirsin.', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), (select ad_hal from oyun.ikm_ayar where oyun = m.oyun)));
  perform oyun.canli_sinyal('kutu:' || h.id); perform oyun.ikm_sinyal(m.id, false);
end $f$;
create or replace function public.ikm_davet_red(p_masa bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); begin update oyun.ikm_davet set red = true where masa_id = p_masa and user_id = p.id and not red; if found then perform oyun.ikm_sinyal(p_masa, false); end if; end $f$;
create or replace function public.ikm_soz(p_masa bigint, p_kod int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; t timestamptz := clock_timestamp(); v jsonb;
begin
  if p_kod is null or p_kod not between 0 and 11 then raise exception 'Söz bulunamadı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an söz söyleyemezsin.'; end if;
  select * into m from oyun.ikm_masa where id = p_masa for update;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id not in (m.a, m.b) then raise exception 'Bu sözleri yalnız oynayanlar söyler.'; end if;
  if exists (select 1 from jsonb_array_elements(m.soz) q where q ->> 'kad' = p.kad and (q ->> 'z')::numeric > extract(epoch from t) - 4) then raise exception 'Biraz bekle, sonra yeniden söyle.'; end if;
  v := m.soz || jsonb_build_array(jsonb_build_object('kad', p.kad, 'o', oyun.ikm_renk(m, p.id), 'k', p_kod, 'z', round(extract(epoch from t)::numeric, 1)));
  while jsonb_array_length(v) > 6 loop v := v - 0; end loop;
  update oyun.ikm_masa set soz = v where id = m.id; perform oyun.ikm_sinyal(m.id, false);
end $f$;
create or replace function public.ikm_tepki(p_masa bigint, p_kod int) returns int[] language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; v int[]; t timestamptz := clock_timestamp();
begin
  if p_kod is null or p_kod not between 0 and 3 then raise exception 'Tepki bulunamadı.'; end if;
  select * into m from oyun.ikm_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) or not oyun.ikm_bakar(m, p.id) then raise exception 'Tepkiyi yalnız izleyenler verir.'; end if;
  update oyun.ikm_izle set tepki = t where masa_id = m.id and user_id = p.id and (tepki is null or tepki < t - interval '3 seconds');
  if not found then return m.tepki; end if;
  update oyun.ikm_masa set tepki[p_kod + 1] = tepki[p_kod + 1] + 1 where id = m.id returning tepki into v; perform oyun.ikm_sinyal(m.id, false); return v;
end $f$;
create or replace function public.ikm_seyirci_yaz(p_masa bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; t timestamptz := clock_timestamp(); v text;
begin
  if not (select seyirci from oyun.kht_ayar where id) then raise exception 'Seyirci sohbeti şu an kapalı.'; end if;
  select * into m from oyun.ikm_masa where id = p_masa;
  if m.id is null or m.durum <> 'oyunda' then raise exception 'Bu masada oyun sürmüyor.'; end if;
  if p.id in (m.a, m.b) then raise exception 'Oynarken seyirci sohbetine yazamazsın.'; end if;
  if not oyun.ikm_bakar(m, p.id) then raise exception 'Bu masa izleyiciye kapalı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') then raise exception 'Şu an mesaj gönderemezsin.'; end if;
  perform oyun.yazabilir_mi(p, oyun.simdi()); perform pg_advisory_xact_lock(hashtextextended('ikms:' || p.id, 0));
  if exists (select 1 from oyun.ikm_seyirci where user_id = p.id and zaman > t - interval '3 seconds') or (select count(*) from oyun.ikm_seyirci where user_id = p.id and zaman > t - interval '1 minute') >= 10 then raise exception 'Çok hızlı yazıyorsun, birkaç saniye bekle.'; end if;
  v := oyun.po_yazi(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), 140, false);
  insert into oyun.ikm_seyirci(masa_id, user_id, metin, zaman) values (m.id, p.id, v, t); perform oyun.ikm_sinyal(m.id, false);
end $f$;
create or replace function public.ikm_berabere(p_masa bigint, p_ne text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); m oyun.ikm_masa; o int; h int;
begin
  select * into m from oyun.ikm_masa where id = p_masa for update; o := oyun.ikm_renk(m, p.id);
  if m.id is null or o is null then raise exception 'Bu masada değilsin.'; end if;
  if m.oyun <> 'dama' then raise exception 'Bu oyunda beraberlik teklifi yok.'; end if;
  if m.durum <> 'oyunda' then return oyun.ikm_json(m, p.id); end if; h := m.hamle;
  if p_ne = 'teklif' and m.teklif is distinct from 1 - o then
    if h < 2 then raise exception 'Oyun yeni başladı, önce biraz oynayın.'; end if;
    if m.teklif = o then raise exception 'Teklifin rakibinin önünde.'; end if;
    if h - m.teklif_n[o+1] < 20 then raise exception 'Az önce teklif ettin. Birkaç hamle sonra yeniden sorabilirsin.'; end if;
    m.teklif := o; m.teklif_n[o+1] := h; m.n := m.n + 1;
  elsif p_ne in ('kabul','teklif') and m.teklif = 1 - o then m := oyun.ikm_bitir(m, 2, 'anlasma');
  elsif p_ne = 'red' and m.teklif = 1 - o then m.teklif := null; m.n := m.n + 1;
  else return oyun.ikm_json(m, p.id); end if;
  perform oyun.ikm_kaydet(m); perform oyun.ikm_sinyal(m.id, m.durum = 'bitti'); return oyun.ikm_json(m, p.id);
end $f$;
create or replace function public.ikm_rakipler(p_oyun text) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); t timestamptz := oyun.simdi();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad), 'il', i.ad, 'acik', h.son_gorulme > t - interval '15 minutes', 'oyunda', oyun.salon_mesgul(h.id), 'kapali', exists (select 1 from oyun.kht_tercih c where c.user_id = h.id and c.davet_yok > t)) order by (h.son_gorulme > t - interval '15 minutes') desc, x.z desc)
    from (select case when q.a = p.id then q.b else q.a end u, max(q.bitis) z from oyun.ikm_masa q where q.durum = 'bitti' and q.oyun = p_oyun and (q.a = p.id or q.b = p.id) group by 1 order by 2 desc limit 60) x join oyun.profiller h on h.id = x.u and not coalesce(h.yasakli, false) and not oyun.engelli(h.id, p.id) and not oyun.engelli(p.id, h.id) left join oyun.iller i on i.id = h.il_id), '[]'::jsonb);
end $f$;
create or replace function public.ikm_siralama(p_oyun text, p_tur text default 'hafta') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ikm_oyuncu(null); d date; mn int;
begin
    d := case when p_tur = 'hafta' then date_trunc('week', (oyun.simdi() at time zone 'Europe/Istanbul'))::date else date '2000-01-01' end; mn := case when p_tur = 'hafta' then 3 else 5 end;
  return jsonb_build_object('en_az', mn, 'liste', coalesce((select jsonb_agg(oyun.kht_kisi(x.user_id) || jsonb_build_object('il', x.il, 'puan', x.puan, 'g', x.g, 'b', x.b, 'k', x.k, 'ben', x.user_id = p.id) order by x.puan desc, x.g desc, x.son)
    from (select * from (select q.*, i.ad il, row_number() over (partition by case when p_tur = 'il' then h.il_id::text else q.user_id::text end order by q.puan desc, q.g desc, q.son) sn from oyun.ikm_puan q join oyun.profiller h on h.id = q.user_id and not coalesce(h.yasakli, false) left join oyun.iller i on i.id = h.il_id
        where q.oyun = p_oyun and q.donem = d and q.g + q.b + q.k >= mn and (p_tur <> 'il' or h.il_id is not null)) z where z.sn = 1 order by z.puan desc, z.g desc, z.son limit 81) x), '[]'::jsonb));
end $f$;
-- ---------------------------------------------------------------- LOBİ
create or replace function oyun.ikm_salon(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  with g as materialized (select q.oyun from oyun.ikm_ayar q where oyun.ikm_gorur(u, q.oyun))
  select case when not exists (select 1 from g) then '{}'::jsonb else jsonb_build_object('ikili', jsonb_build_object(
    'masam', (select jsonb_build_object('id', id, 'oyun', oyun, 'durum', durum) from oyun.ikm_masa where durum in ('bekliyor','oyunda') and u in (a, b) limit 1),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('ikm', q.id, 'oyun', q.oyun, 'kim', oyun.kht_kisi(q.a), 'tempo', q.tempo, 'ad', q.ad, 's', round(extract(epoch from clock_timestamp() - d.zaman))) order by d.zaman desc) from oyun.ikm_davet d join oyun.ikm_masa q on q.id = d.masa_id and q.durum = 'bekliyor' and q.gorulme > clock_timestamp() - interval '3 minutes' and q.oyun in (select oyun from g) where d.user_id = u and not d.red), '[]'::jsonb),
    'masalar', coalesce((select jsonb_agg(x.j order by x.s, x.id desc) from (
        select q.id, (q.durum <> 'bekliyor')::int s, jsonb_build_object('id', q.id, 'oyun', q.oyun, 'durum', q.durum, 'tempo', q.tempo, 'ad', q.ad, 'a', oyun.kht_kisi(coalesce(oyun.ikm_kim(q, 0), q.a)), 'b', case when q.b is not null then oyun.kht_kisi(oyun.ikm_kim(q, 1)) end, 'skor', q.d -> 'skor',
            'izleyen', (select count(*) from oyun.ikm_izle z where z.masa_id = q.id and z.son > clock_timestamp() - interval '100 seconds')) j
          from oyun.ikm_masa q where q.durum in ('bekliyor','oyunda') and q.a <> u and q.b is distinct from u and q.oyun in (select oyun from g)
           and case when q.durum = 'oyunda' then q.izlenir else not q.davetli and q.gorulme > clock_timestamp() - interval '3 minutes' end order by (q.durum <> 'bekliyor'), q.id desc limit 60) x), '[]'::jsonb),
    'benim', coalesce((select jsonb_object_agg(q.oyun, jsonb_build_object('puan', q.puan, 'g', q.g, 'b', q.b, 'k', q.k)) from oyun.ikm_puan q where q.user_id = u and q.donem = date '2000-01-01'), '{}'::jsonb))) end $f$;
create or replace function oyun.salon_ek(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_ek_oz(u) || oyun.stc_salon(u) || oyun.ikm_salon(u) $f$;
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$ select oyun.salon_sayilar_oz() || jsonb_build_object('satranc', (select count(*) + count(q.b) from oyun.stc_masa q where q.durum in ('bekliyor','oyunda')))
  || (select jsonb_object_agg(y.oyun, (select count(*) + count(q.b) from oyun.ikm_masa q where q.oyun = y.oyun and q.durum in ('bekliyor','oyunda'))) from oyun.ikm_ayar y) $f$;
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$
  select array(select x from unnest(oyun.salon_oyunlar_oz(u)) x where x not in ('satranc','dama','amiral','adam')) || case when oyun.stc_gorur(u) then '{satranc}'::text[] else '{}'::text[] end || array(select q.oyun from oyun.ikm_ayar q where oyun.ikm_gorur(u, q.oyun) order by q.oyun desc) $f$;
create or replace function oyun.salon_mesgul(u uuid) returns boolean language sql stable set search_path = '' as $f$ select oyun.salon_mesgul_oz(u) or exists (select 1 from oyun.stc_masa q where q.durum = 'oyunda' and u in (q.a, q.b)) or exists (select 1 from oyun.ikm_masa q where q.durum = 'oyunda' and u in (q.a, q.b)) $f$;
create or replace function oyun.kht_bos(u uuid) returns void language plpgsql volatile set search_path = '' as $f$ begin perform oyun.stc_birak(u); perform oyun.ikm_birak(u); perform oyun.kht_bos_oz(u); end $f$;
create or replace function oyun.po_girebilir(p oyun.profiller) returns void language plpgsql volatile set search_path = '' as $f$ begin perform oyun.stc_birak(p.id); perform oyun.ikm_birak(p.id); perform oyun.po_girebilir_oz(p); end $f$;
create or replace function public.kht_davetim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare u uuid := (oyun.profilim()).id; m oyun.stc_masa; i oyun.ikm_masa; v jsonb;
begin
  if oyun.stc_gorur(u) then
    select * into m from oyun.stc_masa where durum = 'oyunda' and u in (a, b) limit 1;
    if m.id is not null then return jsonb_build_object('stc', m.id, 'basladi', true, 'kim', oyun.kht_kisi(case when m.a = u then m.b else m.a end), 'tempo', m.tempo); end if;
  end if;
  select * into i from oyun.ikm_masa where durum = 'oyunda' and u in (a, b) limit 1;
  if i.id is not null and oyun.ikm_gorur(u, i.oyun) then return jsonb_build_object('ikm', i.id, 'oyun', i.oyun, 'basladi', true, 'kim', oyun.kht_kisi(case when i.a = u then i.b else i.a end), 'tempo', i.tempo); end if;
  v := oyun.kht_davetim_oz(); if v is not null then return v; end if;
  select q into v from jsonb_array_elements(oyun.stc_salon(u) -> 'satranc' -> 'davet') q where (q ->> 's')::int < 600 limit 1; if v is not null then return v; end if;
  return (select q from jsonb_array_elements(oyun.ikm_salon(u) -> 'ikili' -> 'davet') q where (q ->> 's')::int < 600 limit 1);
end $f$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('ikili_oyunlar', 'select oyun.ikm_tick()', 1, 0, 149, true) on conflict (adim) do nothing; end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'ikm\_%' or p.proname = 'kht_davetim') loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'ikm\_%' or p.proname like 'dam\_%' or p.proname like 'amr\_%' or p.proname like 'salon\_%' or p.proname in ('kht_bos','po_girebilir')) loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;

-- ---------------------------------------------------------------- KELİMELER (www/adam_kelimeler.js'ten üretildi)
insert into oyun.ikm_kelime(kelime, bolum, ipucu) values
('SEÇİM SANDIĞI','Siyaset','Oy pusulası içine atılır'),
('MİLLETVEKİLİ','Siyaset','Ankara’da halkı temsil eder'),
('KOALİSYON','Siyaset','Tek parti yetmeyince kurulur'),
('MUHTAR','Siyaset','Mahallenin seçilmişi'),
('MİTİNG','Siyaset','Meydanda yapılır, bayraklar sallanır'),
('ANAYASA','Siyaset','Bütün kanunların üstündedir'),
('BALKON KONUŞMASI','Siyaset','Seçimi kazanan gece yapar'),
('OY PUSULASI','Siyaset','Mühür bunun üstüne basılır'),
('KURULTAY','Siyaset','Genel başkan burada seçilir'),
('DOKUNULMAZLIK','Siyaset','Vekili mahkemeden korur'),
('GÜVENOYU','Siyaset','Hükümet Meclis’ten ister'),
('BÜYÜKELÇİ','Siyaset','Ülkesini yurt dışında temsil eder'),
('ESKİŞEHİR','Şehir','Porsuk Çayı ortasından geçer'),
('ŞANLIURFA','Şehir','Balıklıgöl buradadır'),
('ÇANAKKALE','Şehir','Truva Atı ve şehitlik'),
('TRABZON','Şehir','Uzungöl ve hamsi'),
('NEVŞEHİR','Şehir','Balonlar burada havalanır'),
('KASTAMONU','Şehir','Etli ekmeği ve sarımsağıyla bilinir'),
('MUĞLA','Şehir','Bodrum ve Marmaris’in ili'),
('KARS','Şehir','Kaşarı, kazı ve Ani’si meşhur'),
('HÜNKARBEĞENDİ','Yemek','Közlenmiş patlıcan üstünde et'),
('KARNIYARIK','Yemek','Patlıcanın içi kıymayla dolar'),
('ÇİĞ KÖFTE','Yemek','Yoğrula yoğrula olur, marula sarılır'),
('MERCİMEK ÇORBASI','Yemek','Üstüne limon sıkılır'),
('KÜNEFE','Yemek','Peynirli, sıcak ve şerbetli'),
('İSKENDER','Yemek','Yoğurt, tereyağı ve döner'),
('AŞURE','Yemek','İçine ne koysan olur, komşuya dağıtılır'),
('SİMİT','Yemek','Çayın en yakın arkadaşı'),
('KAPLUMBAĞA','Hayvan','Evini sırtında taşır'),
('DEVEKUŞU','Hayvan','Kuştur ama uçamaz'),
('KELEBEK','Hayvan','Tırtıldan çıkar'),
('BUKALEMUN','Hayvan','Renk değiştirir'),
('YUNUS','Hayvan','Denizde yaşar ama balık değildir'),
('LEYLEK','Hayvan','Baharda bacaya yuva yapar'),
('ŞEMSİYE','Eşya','Güneşli günde evde unutulur'),
('ÇAYDANLIK','Eşya','İki katlıdır, sabah ilk o çalışır'),
('BUZDOLABI','Eşya','Canı sıkılan kapağını açar'),
('UZAKTAN KUMANDA','Eşya','Hep koltuğun arasına kaçar'),
('SÜPÜRGE','Eşya','Kapı arkasında bekler'),
('ÇALAR SAAT','Eşya','Sabahları kimse sevmez'),
('İTFAİYECİ','Meslek','Kırmızı araçla gelir'),
('ARKEOLOG','Meslek','Toprağın altında geçmişi arar'),
('ECZACI','Meslek','Reçeteyi okuyabilen kişi'),
('KAPTAN','Meslek','Gemide son söz onundur'),
('DAMLAYA DAMLAYA GÖL OLUR','Atasözü','Biriktirmenin önemi'),
('SAKLA SAMANI GELİR ZAMANI','Atasözü','Atma, lazım olur'),
('AĞAÇ YAŞKEN EĞİLİR','Atasözü','Eğitim küçükken başlar'),
('GÜLME KOMŞUNA GELİR BAŞINA','Atasözü','Alay etme'),
('BİR ELİN NESİ VAR','Atasözü','İki elin sesi var'),
('CUMHURBAŞKANI','Siyaset','Devletin başıdır'),
('MECLİS BAŞKANI','Siyaset','Oturumu o yönetir, tokmak ondadır'),
('BELEDİYE BAŞKANI','Siyaset','Yol, su ve çöpten o sorumludur'),
('İL BAŞKANI','Siyaset','Partinin şehirdeki bir numarası'),
('SEÇİM BARAJI','Siyaset','Aşamayan parti Meclis’e giremez'),
('SEÇİM ŞARKISI','Siyaset','Minibüsten bütün gün çalar'),
('PROPAGANDA','Siyaset','Seçimden önceki gün biter'),
('KAMUOYU ANKETİ','Siyaset','Kim önde diye halka sorulur'),
('REFERANDUM','Siyaset','Evet mi, hayır mı'),
('MUHALEFET','Siyaset','İktidarı eleştirir'),
('İKTİDAR','Siyaset','Seçimi kazananın geldiği yer'),
('DELEGE','Siyaset','Kurultayda oy kullanır'),
('TÜZÜK','Siyaset','Partinin kendi kuralları'),
('İTTİFAK','Siyaset','Partiler seçime el ele girer'),
('BAKANLAR KURULU','Siyaset','Hükümetin üyeleri birlikte toplanır'),
('BÜTÇE','Siyaset','Devletin gelir gider hesabı'),
('ERKEN SEÇİM','Siyaset','Vaktinden önce sandığa gidilir'),
('SANDIK GÖREVLİSİ','Siyaset','Oyları tek tek sayar'),
('MAZBATA','Siyaset','Seçilenin eline verilen belge'),
('YEMİN TÖRENİ','Siyaset','Göreve başlamadan önce kürsüde yapılır'),
('KANUN TEKLİFİ','Siyaset','Vekil verir, Meclis oylar'),
('GENSORU','Siyaset','Meclis’in hükümetten hesap sorması'),
('DEMOKRASİ','Siyaset','Halkın kendini yönetmesi'),
('CUMHURİYET','Siyaset','29 Ekim’de kutlanır'),
('BASIN TOPLANTISI','Siyaset','Gazeteciler sorar, siyasetçi cevaplar'),
('SEÇMEN','Siyaset','Oy kullanan vatandaş'),
('ADAY LİSTESİ','Siyaset','Sıralaması gece yarısı tartışılır'),
('DİPLOMASİ','Siyaset','Ülkeler arasında kavgasız konuşma sanatı'),
('İSTANBUL','Şehir','İki kıtaya kurulu'),
('ANKARA','Şehir','Başkent'),
('ANTALYA','Şehir','Turizmin başkenti'),
('BURSA','Şehir','Uludağ’ın eteğinde'),
('GAZİANTEP','Şehir','Baklavası ve fıstığı meşhur'),
('DİYARBAKIR','Şehir','Surları ve karpuzuyla bilinir'),
('ERZURUM','Şehir','Kışı sert, cağ kebabı yatık'),
('KAYSERİ','Şehir','Erciyes, pastırma ve mantı'),
('MARDİN','Şehir','Taş evleri ovaya bakar'),
('SAMSUN','Şehir','19 Mayıs 1919’da çıkılan şehir'),
('DENİZLİ','Şehir','Pamukkale ve horozu'),
('MALATYA','Şehir','Kayısı denince akla gelir'),
('KONYA','Şehir','Etli ekmek ve Mevlana Müzesi'),
('HATAY','Şehir','Künefenin memleketi'),
('EDİRNE','Şehir','Selimiye Camii ve Kırkpınar'),
('AYDIN','Şehir','İnciri ve zeytiniyle bilinir'),
('BALIKESİR','Şehir','Ayvalık ve Edremit bu ilde'),
('ZONGULDAK','Şehir','Kara elmas diyarı'),
('TEKİRDAĞ','Şehir','Köftesi meşhur Trakya şehri'),
('KAHRAMANMARAŞ','Şehir','Dondurması bıçakla kesilir'),
('AMASYA','Şehir','Elması ve Yeşilırmak kıyısı evleri'),
('SİNOP','Şehir','Türkiye’nin en kuzey ucu'),
('ISPARTA','Şehir','Gülleriyle ünlü'),
('GİRESUN','Şehir','Fındık ve yayla'),
('ARTVİN','Şehir','Yemyeşil dağları ve Karagöl'),
('ÇORUM','Şehir','Leblebi denince akla gelir'),
('MERSİN','Şehir','Tantuni ve cezerye'),
('SİVAS','Şehir','Kangal köpeğinin memleketi'),
('MANİSA','Şehir','Mesir macunu burada saçılır'),
('ERZİNCAN','Şehir','Tulum peyniri meşhur'),
('İMAM BAYILDI','Yemek','Zeytinyağlı patlıcan, adı bir hikâye'),
('LAHMACUN','Yemek','İnce hamur, kıyma, limon ve maydanoz'),
('YAPRAK SARMA','Yemek','Sabırla sarılır, bir lokmada biter'),
('KURU FASULYE','Yemek','Pilavın ayrılmaz eşi'),
('ETLİ EKMEK','Yemek','Uzun mu uzun, Konya usulü'),
('SU BÖREĞİ','Yemek','Yufkası önce haşlanır'),
('İÇLİ KÖFTE','Yemek','Dışı bulgur, içi cevizli kıyma'),
('MANTI','Yemek','Üstüne yoğurt ve salçalı yağ gezdirilir'),
('BAKLAVA','Yemek','Kırk kat yufka, bol fıstık'),
('SÜTLAÇ','Yemek','Pirinçli, üstü yanık tatlı'),
('KAZANDİBİ','Yemek','Altı bilerek yakılan tatlı'),
('TARHANA','Yemek','Yazın kurutulur, kışın çorba olur'),
('EZOGELİN','Yemek','Adı bir gelinden gelen çorba'),
('KOKOREÇ','Yemek','Gece yarısı ekmek arası'),
('MİDYE DOLMA','Yemek','Limonu sık, saymadan ye'),
('TURŞU SUYU','Yemek','Acılı mı olsun, acısız mı'),
('PASTIRMA','Yemek','Çemeniyle odayı doldurur'),
('GÖZLEME','Yemek','Saçta pişer, içi peynirli ya da ıspanaklı'),
('HAMSİ TAVA','Yemek','Karadeniz’in mısır unlu klasiği'),
('KISIR','Yemek','Altın gününün baş tacı'),
('CACIK','Yemek','Yoğurt, salatalık ve sarımsak'),
('LOKUM','Yemek','Kahvenin yanında ikram edilir'),
('MUHALLEBİ','Yemek','Süt, nişasta ve şeker'),
('TÜRK KAHVESİ','Yemek','Fincanı ters çevrilir, falı bakılır'),
('DONDURMA','Yemek','Yazın hızlı yenmezse akar'),
('PATLICAN MUSAKKA','Yemek','Kat kat sebze, kıyma ve domates sosu'),
('YUMURTALI EKMEK','Yemek','Bayatı değerlendirmenin en lezzetli yolu'),
('GÜLLAÇ','Yemek','Ramazanın sütlü tatlısı'),
('ÇİLBİR','Yemek','Yoğurdun üstünde yumurta'),
('PİŞMANİYE','Yemek','İplik iplik, İzmit’in tatlısı'),
('TAVUK SUYU ÇORBA','Yemek','Hasta olana ilk bu yapılır'),
('ZÜRAFA','Hayvan','Boynu uzun, yaprağa uzanır'),
('KANGURU','Hayvan','Yavrusunu kesesinde taşır'),
('PENGUEN','Hayvan','Smokin giymiş gibi durur'),
('SİNCAP','Hayvan','Fındığı saklar, yerini unutur'),
('KİRPİ','Hayvan','Korkunca top olur'),
('AHTAPOT','Hayvan','Sekiz kollu'),
('KÖPEKBALIĞI','Hayvan','Yüzgeci görünce sudan çıkılır'),
('TAVUSKUŞU','Hayvan','Kuyruğunu yelpaze gibi açar'),
('BAYKUŞ','Hayvan','Gece uyanık, gündüz uykuda'),
('UĞUR BÖCEĞİ','Hayvan','Parmağa konarsa dilek tutulur'),
('ATEŞ BÖCEĞİ','Hayvan','Yaz gecesi yanıp söner'),
('KARINCA','Hayvan','Küçücük ama çok çalışkan'),
('BAL ARISI','Hayvan','Çiçekten çiçeğe gezer'),
('TİMSAH','Hayvan','Gözyaşlarına inanılmaz'),
('SU AYGIRI','Hayvan','Bütün gün suda oturur'),
('GERGEDAN','Hayvan','Burnunun üstünde boynuz var'),
('DENİZATI','Hayvan','Yavruyu babası taşır'),
('SALYANGOZ','Hayvan','Evi sırtında, acelesi yok'),
('AĞUSTOS BÖCEĞİ','Hayvan','Yaz boyu öter, kışı düşünmez'),
('KIRLANGIÇ','Hayvan','Saçak altına çamurdan yuva yapar'),
('FLAMİNGO','Hayvan','Pembe, tek ayak üstünde durur'),
('PAPAĞAN','Hayvan','Duyduğunu tekrar eder'),
('ZEBRA','Hayvan','Çizgili pijamalı at'),
('KARTAL','Hayvan','Zirvede yaşar, keskin görür'),
('TOSBAĞA','Hayvan','Yavaş ama yarışı kazanır'),
('YARASA','Hayvan','Baş aşağı uyur'),
('DENİZANASI','Hayvan','Yazın yüzenin korkusu'),
('VAN KEDİSİ','Hayvan','Bir gözü mavi, bir gözü sarı olabilir'),
('ÖRDEK','Hayvan','Yavruları arkasında sıra sıra yürür'),
('ÇEKİRGE','Hayvan','Bir sıçrar, iki sıçrar'),
('DÜDÜKLÜ TENCERE','Eşya','Hazır olunca ötüyor'),
('ÇAMAŞIR MAKİNESİ','Eşya','Tek çorabı o yutar'),
('TELEFON KABLOSU','Eşya','Şarj biterken bulunmaz'),
('ANAHTARLIK','Eşya','Çantanın dibinde kaybolur'),
('AYAKKABI ÇEKECEĞİ','Eşya','Kapı girişinde asılı durur'),
('MERDİVEN','Eşya','Ampul değiştirirken gerekir'),
('TORNAVİDA','Eşya','Vidayı sıkar, gevşetir'),
('MANDAL','Eşya','Çamaşırı ipte tutar'),
('DİKİŞ KUTUSU','Eşya','İçinden bisküvi çıkmaz, iğne iplik çıkar'),
('SAÇ KURUTMA MAKİNESİ','Eşya','Sıcak üfler, çok ses yapar'),
('FOTOĞRAF MAKİNESİ','Eşya','Gülümse deyince basılır'),
('YASTIK','Eşya','Soğuk tarafı daha güzeldir'),
('BATTANİYE','Eşya','Film izlerken paylaşılmaz'),
('CÜZDAN','Eşya','Ay sonunda incelir'),
('SEMAVER','Eşya','Bahçede çay bununla demlenir'),
('FİNCAN TAKIMI','Eşya','Vitrinde durur, misafire çıkar'),
('SALINCAK','Eşya','Parkta sıra beklenir'),
('BİSİKLET','Eşya','Bir kez öğrenen unutmaz'),
('MAKAS','Eşya','Kâğıdı yener, taşa yenilir'),
('PUSULA','Eşya','Kuzeyi gösterir'),
('TERAZİ','Eşya','Pazarda doğru tartsın istenir'),
('TAKVİM','Eşya','Her gün bir yaprağı kopar'),
('GÖZLÜK','Eşya','Alnındayken evde aranır'),
('KLİMA','Eşya','Derecesi ofiste kavga sebebi'),
('KULAKLIK','Eşya','Cepte kendi kendine düğüm olur'),
('FERMUAR','Eşya','Aceleyken takılır'),
('DÜRBÜN','Eşya','Uzağı yakın eder'),
('KUMBARA','Eşya','Dolunca kırılır'),
('VANTİLATÖR','Eşya','Yazın önünde sesin titrer'),
('ÜTÜ MASASI','Eşya','Gömlek üstünde düzelir'),
('MARANGOZ','Meslek','Tahtaya şekil verir'),
('ÖĞRETMEN','Meslek','24 Kasım onun günü'),
('VETERİNER','Meslek','Hastaları konuşamaz'),
('PİLOT','Meslek','Ofisi bulutların üstünde'),
('BALIKÇI','Meslek','Rastgele denir'),
('TERZİ','Meslek','Kendi söküğünü dikemez'),
('BAHÇIVAN','Meslek','Gülün dikeninden o anlar'),
('KUYUMCU','Meslek','Altını tartar, bilezik satar'),
('AVUKAT','Meslek','Mahkemede seni savunur'),
('MİMAR','Meslek','Binayı önce kâğıtta kurar'),
('GAZETECİ','Meslek','Haberin peşinden koşar'),
('FIRINCI','Meslek','Herkes uyurken ekmek yapar'),
('POSTACI','Meslek','Kapıyı iki kere çalar'),
('DALGIÇ','Meslek','İşyeri suyun altında'),
('ORKESTRA ŞEFİ','Meslek','Elinde değnek, çalmadan yönetir'),
('TESİSATÇI','Meslek','Musluk damlayınca aranır'),
('ÇİFTÇİ','Meslek','Gözü hep gökyüzünde, yağmur bekler'),
('HAKEM','Meslek','Düdüğü çalar, iki tarafa da yaranamaz'),
('SAAT TAMİRCİSİ','Meslek','Zamanı yeniden çalıştırır'),
('MUHASEBECİ','Meslek','Rakamlar tutmazsa eve gidemez'),
('ÇİLİNGİR','Meslek','Kapıda kalınca aranır'),
('HEMŞİRE','Meslek','Serumu takar, hâlini sorar'),
('TURİST REHBERİ','Meslek','Elinde bayrak, arkasında kafile'),
('KÜTÜPHANECİ','Meslek','Sessiz olalım lütfen'),
('TAKSİ ŞOFÖRÜ','Meslek','Abi köprüden mi gidelim'),
('AŞÇI','Meslek','Tuzu göz kararı atar'),
('KASAP','Meslek','Yarım kilo kuşbaşı ondan alınır'),
('MANAV','Meslek','Karpuzu tıklatıp seçer'),
('ASTRONOT','Meslek','Yerçekimsiz çalışır'),
('DEDEKTİF','Meslek','İpucunu büyüteçle arar'),
('GÖKKUŞAĞI','Doğa','Yağmurdan sonra yedi renk'),
('ŞELALE','Doğa','Su yüksekten dökülür'),
('YANARDAĞ','Doğa','Uyanırsa lav püskürtür'),
('KUTUP YILDIZI','Doğa','Hep kuzeyi gösterir'),
('AY TUTULMASI','Doğa','Dünya araya girer'),
('DOLUNAY','Doğa','Ayın en yuvarlak gecesi'),
('KARDELEN','Doğa','Karın altından çıkan çiçek'),
('PAPATYA','Doğa','Seviyor, sevmiyor diye yolunur'),
('AYÇİÇEĞİ','Doğa','Yüzünü güneşe döner'),
('ÇINAR AĞACI','Doğa','Meydanların asırlık gölgesi'),
('ZEYTİN DALI','Doğa','Barışın simgesi'),
('PERİBACALARI','Doğa','Kapadokya’nın şapkalı taşları'),
('SARKIT VE DİKİT','Doğa','Mağarada damla damla büyür'),
('FIRTINA','Doğa','Denize çıkılmaz, çatılar uçar'),
('ÇİĞ TANESİ','Doğa','Sabah yaprağın üstünde parlar'),
('LODOS','Doğa','Baş ağrıtan güney rüzgârı'),
('POYRAZ','Doğa','Kuzeydoğudan soğuk eser'),
('SAMANYOLU','Doğa','İçinde yaşadığımız galaksi'),
('BUZUL','Doğa','Çoğu suyun altında kalır'),
('KAKTÜS','Doğa','Az su ister, çok batar'),
('MANTAR','Doğa','Yağmurdan sonra biter, bilmeden yenmez'),
('ORMAN','Doğa','Oksijenin fabrikası'),
('PENALTI','Spor','On bir metreden vurulur'),
('OFSAYT','Spor','Yan hakem bayrağı kaldırır'),
('YAĞLI GÜREŞ','Spor','Kırkpınar’da kispet giyilir'),
('BASKETBOL','Spor','Çember üç metre beş santim yukarıda'),
('VOLEYBOL','Spor','File üstünden, topu yere düşürmeden'),
('MARATON','Spor','42 kilometreden uzun koşu'),
('HALTER','Spor','Kilolar baş üstüne kaldırılır'),
('KALECİ','Spor','Topa elle dokunabilen oyuncu'),
('KIRMIZI KART','Spor','Gören soyunma odasına gider'),
('ŞAMPİYONLUK','Spor','Sezon sonunda kupayı getirir'),
('OKÇULUK','Spor','Yayı ger, on ikiden vur'),
('YÜZME HAVUZU','Spor','Koşmak yasak, bone zorunlu'),
('MASA TENİSİ','Spor','Küçük top, küçük raket'),
('SATRANÇ TAHTASI','Spor','Altmış dört kare'),
('TRİBÜN','Spor','Taraftarın yeri'),
('KORNER','Spor','Köşeden kullanılır'),
('ALTIN MADALYA','Spor','Birincinin boynuna asılır'),
('CİRİT','Spor','At üstünde oynanan ata sporu'),
('YELKEN','Spor','Rüzgârı arkasına alan kazanır'),
('TEZAHÜRAT','Spor','Taraftar hep bir ağızdan yapar'),
('ARJANTİN','Ülke','Tango ve biftek'),
('JAPONYA','Ülke','Güneşin doğduğu ülke'),
('AZERBAYCAN','Ülke','İki devlet, bir millet'),
('BREZİLYA','Ülke','Karnaval, kahve ve futbol'),
('İTALYA','Ülke','Haritada çizmeye benzer'),
('MISIR','Ülke','Piramitlerin ülkesi'),
('HOLLANDA','Ülke','Lale, bisiklet ve yel değirmeni'),
('İSVİÇRE','Ülke','Saat, çikolata ve Alpler'),
('NORVEÇ','Ülke','Fiyortlar ve somon'),
('KANADA','Ülke','Bayrağında akçaağaç yaprağı var'),
('AVUSTRALYA','Ülke','Hem ülke hem kıta'),
('PORTEKİZ','Ülke','Avrupa’nın batı ucu'),
('YUNANİSTAN','Ülke','Ege’nin karşı kıyısı'),
('BULGARİSTAN','Ülke','Kapıkule’den çıkınca ilk ülke'),
('İZLANDA','Ülke','Buzul ve yanardağ yan yana'),
('MEKSİKA','Ülke','Kaktüs, taco ve geniş şapka'),
('KAZAKİSTAN','Ülke','Denize kıyısı olmayan en büyük ülke'),
('HİNDİSTAN','Ülke','Tac Mahal ve baharat'),
('FİNLANDİYA','Ülke','Bin göller ülkesi, sauna'),
('MADAGASKAR','Ülke','Afrika’nın yanındaki büyük ada'),
('KARAGÖZ OYUNU','Kültür','Perdenin arkasında gölgeler konuşur'),
('HALAY','Kültür','Mendili baştaki sallar'),
('DAVUL ZURNA','Kültür','Düğünün habercisi'),
('NAZAR BONCUĞU','Kültür','Mavi göz, kötü bakıştan korur'),
('KINA GECESİ','Kültür','Avuçlara yakılır, türküler söylenir'),
('HAMAM TASI','Kültür','Göbektaşında lazım olur'),
('EBRU SANATI','Kültür','Suyun üstüne resim yapılır'),
('ÇEYİZ SANDIĞI','Kültür','Dantelleri yıllarca saklar'),
('BAĞLAMA','Kültür','Türkünün en yakın arkadaşı'),
('ZEYBEK','Kültür','Ege’de kollar açılır, ağır ağır oynanır'),
('HORON','Kültür','Karadeniz’de kemençeyle oynanır'),
('BAYRAM HARÇLIĞI','Kültür','El öpünce verilir'),
('KOLONYA','Kültür','Misafirin avucuna dökülür'),
('TAVLA PULU','Kültür','Kapı yaparken iki tanesi gerekir'),
('HALI DOKUMA','Kültür','Düğüm düğüm, tezgâhta'),
('MEDDAH','Kültür','Tek başına bütün kişileri canlandırır'),
('HIDRELLEZ','Kültür','Gül ağacına dilek asılır'),
('ASKER UĞURLAMASI','Kültür','Otogarda davullu veda'),
('KAPALIÇARŞI','Kültür','Kaybolmadan gezilmez'),
('GALATA KULESİ','Kültür','İstanbul’a tepeden bakar'),
('KIZ KULESİ','Kültür','Boğaz’ın ortasında tek başına'),
('TOPKAPI SARAYI','Kültür','Padişahların evi'),
('NEMRUT DAĞI','Kültür','Tepesinde dev taş başlar var'),
('SÜMELA MANASTIRI','Kültür','Trabzon’da kayaya yaslanmış'),
('TRAFİK SIKIŞIKLIĞI','Günlük hayat','İşe geç kalmanın en bilinen sebebi'),
('OTOBÜS DURAĞI','Günlük hayat','Kaçırınca bir sonraki burada beklenir'),
('PAZAR KAHVALTISI','Günlük hayat','Haftanın en uzun sofrası'),
('ELEKTRİK FATURASI','Günlük hayat','Yazın klimayla birlikte kabarır'),
('APARTMAN TOPLANTISI','Günlük hayat','Aidat konuşulur, kimse gelmez'),
('KOMŞULUK','Günlük hayat','Bir tabak aşureyle başlar'),
('EMEKLİLİK','Günlük hayat','Çalışanın hayalini kurduğu gün'),
('MESAİ','Günlük hayat','Saat altıda biter, bazen bitmez'),
('YAZ TATİLİ','Günlük hayat','Okulun en güzel günleri'),
('KARNE GÜNÜ','Günlük hayat','Kimi koşar, kimi yavaş yürür'),
('DOĞUM GÜNÜ PASTASI','Günlük hayat','Üflemeden önce dilek tutulur'),
('SEMT PAZARI','Günlük hayat','Akşama doğru ucuzlar'),
('ÇAY MOLASI','Günlük hayat','Kimse kaçırmaz'),
('VAPUR SEFASI','Günlük hayat','Simit atılır, martı kapar'),
('PİKNİK SEPETİ','Günlük hayat','İçinde köfte, termos ve örtü'),
('DÜĞÜN DAVETİYESİ','Günlük hayat','Buzdolabına mıknatısla asılır'),
('HAVA DURUMU','Günlük hayat','Şemsiye alayım mı diye bakılır'),
('KİRA KONTRATI','Günlük hayat','Ev sahibiyle imzalanır'),
('ALTIN GÜNÜ','Günlük hayat','Kısır, poğaça ve çeyrek'),
('MAHALLE BAKKALI','Günlük hayat','Veresiye defteri olan'),
('ETEKLERİ ZİL ÇALMAK','Deyim','Çok sevinmek'),
('KULAK MİSAFİRİ OLMAK','Deyim','İstemeden duymak'),
('GÖZDEN DÜŞMEK','Deyim','Eski değerini kaybetmek'),
('DİLLERE DESTAN OLMAK','Deyim','Herkesçe anlatılmak'),
('PİRE İÇİN YORGAN YAKMAK','Deyim','Küçük şeye büyük zarar'),
('AĞZI KULAKLARINA VARMAK','Deyim','Mutluluktan sırıtmak'),
('ARMUT PİŞ AĞZIMA DÜŞ','Deyim','Emek vermeden beklemek'),
('BURNUNDAN KIL ALDIRMAMAK','Deyim','Kibirli olmak'),
('TERECİYE TERE SATMAK','Deyim','Bilene akıl vermek'),
('İPE UN SERMEK','Deyim','Bahane bulup işten kaçmak'),
('KÖPRÜYÜ GEÇENE KADAR','Deyim','Ayıya dayı deme süresi'),
('DEVEDE KULAK','Deyim','Çok az kalan şey'),
('SAMAN ALTINDAN SU YÜRÜTMEK','Deyim','Gizlice iş çevirmek'),
('KAFA KAFAYA VERMEK','Deyim','Birlikte düşünmek'),
('TOPU TAÇA ATMAK','Deyim','Soruya cevap vermeden kaçmak'),
('KIRK YILDA BİR','Deyim','Çok seyrek olan'),
('GÖZÜ YÜKSEKLERDE','Deyim','Azla yetinmeyen'),
('AYAKLARI YERE BASMAK','Deyim','Gerçekçi olmak'),
('YOLA GELMEK','Deyim','Sonunda razı olmak'),
('HAVADAN SUDAN','Deyim','Önemsiz konulardan konuşmak'),
('SÜTTEN AĞZI YANAN','Atasözü','Yoğurdu üfleyerek yer'),
('AYAĞINI YORGANINA GÖRE UZAT','Atasözü','Gelirine göre harca'),
('BAL TUTAN PARMAĞINI YALAR','Atasözü','İşin başındaki payını alır'),
('TATLI DİL YILANI ÇIKARIR','Atasözü','Kibar konuşmanın gücü'),
('MİNAREYİ ÇALAN KILIFINI HAZIRLAR','Atasözü','Suçlu bahanesini baştan bulur'),
('ÜZÜM ÜZÜME BAKA BAKA KARARIR','Atasözü','Arkadaşlar birbirine benzer'),
('KOMŞU KOMŞUNUN KÜLÜNE MUHTAÇ','Atasözü','Yan kapının önemi'),
('ACELE İŞE ŞEYTAN KARIŞIR','Atasözü','Yavaş yap, düzgün olsun'),
('SON GÜLEN İYİ GÜLER','Atasözü','Erken sevinme'),
('TAŞ YERİNDE AĞIRDIR','Atasözü','İnsan kendi çevresinde değerlidir'),
('NE EKERSEN ONU BİÇERSİN','Atasözü','Yaptığının karşılığını görürsün'),
('BUGÜNÜN İŞİNİ YARINA BIRAKMA','Atasözü','Erteleme'),
('İŞLEYEN DEMİR IŞILDAR','Atasözü','Çalışan paslanmaz'),
('MART KAPIDAN BAKTIRIR','Atasözü','Kazma kürek yaktırır'),
('HER YİĞİDİN BİR YOĞURT YİYİŞİ VARDIR','Atasözü','Herkesin yöntemi başka'),
('SU UYUR DÜŞMAN UYUMAZ','Atasözü','Tedbiri elden bırakma'),
('DOST KARA GÜNDE BELLİ OLUR','Atasözü','Zor zamanda yanında olan'),
('GÖZ GÖRMEYİNCE GÖNÜL KATLANIR','Atasözü','Uzakta olan daha az üzer'),
('ÇOK YAŞAYAN DEĞİL ÇOK GEZEN BİLİR','Atasözü','Yola çıkmanın faydası'),
('HAYDAN GELEN HUYA GİDER','Atasözü','Kolay kazanılan kolay harcanır'),
('İYİLİK YAP DENİZE AT','Atasözü','Karşılık bekleme'),
('TERZİ KENDİ SÖKÜĞÜNÜ DİKEMEZ','Atasözü','Usta, sıra kendisine gelince vakit bulamaz'),
('AKILLI DÜŞÜNENE KADAR','Atasözü','Deli köprüyü geçer'),
('BİR KAHVENİN KIRK YIL HATIRI VAR','Atasözü','Küçük iyilik unutulmaz')
on conflict (kelime) do update set bolum = excluded.bolum, ipucu = excluded.ipucu;
