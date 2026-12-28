-- 29.12.2026 · DÜZ OKEY ve 101 OKEY (Oyun Salonu'nun 16. ve 17. oyunları; Ercan: "101 ve düz okey ekle … Çok test yap minimum hatayla hemen yayına al")
-- Ekran: www/okey.js (window.OKE), taş hesabı www/okey_kural.js (window.OKK; buradaki ok_per, ok_cift, ok_yer ile AYNI kural), lobi www/oyun_salonu.js.
-- zz_20261228_alti_oyun.sql'den SONRA çalışır; parti_oyunlari, satranc, ikili ya da alti_oyun SQL'i yeniden çalışırsa bu dosya da ardından çalıştırılmalı.
-- KALICI KURALLAR
--  1) Odalar po_* odalarıdır. Bütün taşlar po_oda.veri'de durur; oyuncuya yalnız KENDİ eli, seyirciye hiç kimsenin eli gönderilmez (ok_json). Destedeki taşlar ve çekilen taş kimseye gitmez.
--  2) Para, kıdem, bahis yok. Haftalık/genel puan tablosu (yo_puan): birinci 3, ikinci 1 (dört gerçek oyuncuda). Bilgisayarla oynanan yazılmaz.
--  3) Süresi dolan düşmez: ilk seferde desteden çekip o taşı atar; üst üste ikincide uykuda sayılır, yerine bilgisayar oynar; dokununca kaldığı yerden sürer.
--  4) Kendiliğinden yapılan hamleye 101'de ceza yazılmaz.
-- Taş: 0-103 = kopya*52 + renk*13 + (sayı-1); 104, 105 sahte okey. Yüz: 0-51, okey (joker) -1. Renk: 0 kırmızı, 1 sarı, 2 mavi, 3 siyah.
-- Açma: update oyun.kht_ayar set oyunlar = oyunlar || '{okey,okey101}' where not 'okey' = any(oyunlar);   Kapatma: update oyun.kht_ayar set oyunlar = array_remove(array_remove(oyunlar,'okey'),'okey101');
insert into oyun.yo_ayar(oyun, sira, ad, en_az, en_cok, min_surum, sure) values
 ('okey', 7, 'Okey', 2, 4, '2026.12.29-2', '{"sira":30,"sonuc":15}'), ('okey101', 8, '101 Okey', 2, 4, '2026.12.29-2', '{"sira":45,"sonuc":18}') on conflict (oyun) do nothing;
create table if not exists oyun.ok_ayar (id boolean primary key default true check (id), tek_masa int not null default 150);   -- aynı anda en çok kaç "bilgisayarla oyna" masası
insert into oyun.ok_ayar(id) values (true) on conflict do nothing;
alter table oyun.ok_ayar enable row level security; revoke all on oyun.ok_ayar from public, anon, authenticated;
alter table oyun.po_oda drop constraint if exists po_oda_oyun_check;
alter table oyun.po_oda add constraint po_oda_oyun_check check (oyun in ('manset','tercuman','ansik','kafa','kostebek','isim','blof','okey','okey101'));
create or replace function oyun.ok_mu(p_oyun text) returns boolean language sql immutable set search_path = '' as $f$ select p_oyun in ('okey','okey101') $f$;
create or replace function oyun.yo_mu(p_oyun text) returns boolean language sql immutable set search_path = '' as $f$ select p_oyun in ('ansik','kafa','kostebek','isim','blof','okey','okey101') $f$;

-- ---------------------------------------------------------------- TAŞ HESABI (saf işlevler; www/okey_kural.js ile birebir)
create or replace function oyun.ok_yuz(t int, f int) returns int language sql immutable set search_path = '' as $f$ select case when t >= 104 then f when t % 52 = f then -1 else t % 52 end $f$;
create or replace function oyun.ok_dizi(j jsonb) returns int[] language sql immutable set search_path = '' as $f$ select coalesce(array_agg(v::int order by n), '{}') from jsonb_array_elements_text(j) with ordinality q(v, n) $f$;
create or replace function oyun.ok_deger(y int[]) returns int language sql immutable set search_path = '' as $f$ select coalesce(sum(v % 13 + 1), 0)::int from unnest(y) v $f$;
-- Sıralı taşlar geçerli seri mi: yüzleri döner, değilse null. 12-13-1 olur, 13-1-2 olmaz.
create or replace function oyun.ok_seri(x int[], f int) returns int[] language plpgsql immutable set search_path = '' as $f$
declare n int := cardinality(x); y int[]; i int; k int; c int; s int; b int; v int; r int[]; ok boolean;
begin
  if n < 3 or n > 13 then return null; end if;
  for k in 1..n loop v := oyun.ok_yuz(x[k], f); y[k] := v; if v >= 0 and i is null then i := k; end if; end loop;
  if i is null then return null; end if; c := y[i] / 13; s := y[i] % 13 + 1;
  foreach b in array case when s = 1 then array[1 - i + 1, 14 - i + 1] else array[s - i + 1] end loop
    continue when b < 1 or b + n - 1 > 14; ok := true; r := '{}';
    for k in 1..n loop v := c * 13 + (b + k - 2) % 13; if y[k] <> -1 and y[k] <> v then ok := false; exit; end if; r[k] := v; end loop;
    if ok then return r; end if;
  end loop;
  return null;
end $f$;
-- Aynı sayı, ayrı renk (3 ya da 4 taş). Okey eksik renklerin küçüğünden başlar.
create or replace function oyun.ok_grup(x int[], f int) returns int[] language plpgsql immutable set search_path = '' as $f$
declare n int := cardinality(x); y int[]; s int; k int; v int; r int[] := '{}'; d int[] := '{}'; c int;
begin
  if n < 3 or n > 4 then return null; end if;
  for k in 1..n loop v := oyun.ok_yuz(x[k], f); y[k] := v; if v >= 0 then if s is null then s := v % 13; elsif s <> v % 13 then return null; end if; if v / 13 = any(d) then return null; end if; d := d || v / 13; end if; end loop;
  if s is null then return null; end if;
  for k in 1..n loop if y[k] >= 0 then r[k] := y[k]; else select min(g) into c from generate_series(0, 3) g where g <> all(d); d := d || c; r[k] := c * 13 + s; end if; end loop;
  return r;
end $f$;
-- Per: {t: s|g, y: yüzler}; iki türlü okunabiliyorsa (okeyli) değeri büyük olan, eşitse seri
create or replace function oyun.ok_per(x int[], f int) returns jsonb language plpgsql immutable set search_path = '' as $f$
declare a int[] := oyun.ok_seri(x, f); b int[] := oyun.ok_grup(x, f);
begin
  if a is null and b is null then return null; end if;
  if b is null or (a is not null and oyun.ok_deger(a) >= oyun.ok_deger(b)) then return jsonb_build_object('t', 's', 'x', to_jsonb(x), 'y', to_jsonb(a)); end if;
  return jsonb_build_object('t', 'g', 'x', to_jsonb(x), 'y', to_jsonb(b));
end $f$;
create or replace function oyun.ok_cift(x int[], f int) returns jsonb language plpgsql immutable set search_path = '' as $f$
declare a int; b int; v int;
begin
  if cardinality(x) is distinct from 2 then return null; end if; a := oyun.ok_yuz(x[1], f); b := oyun.ok_yuz(x[2], f);
  if a >= 0 and b >= 0 and a <> b then return null; end if; v := case when a >= 0 then a when b >= 0 then b else f end;
  return jsonb_build_object('t', 'c', 'x', to_jsonb(x), 'y', jsonb_build_array(v, v));
end $f$;
-- Taş masadaki pere nereden girer: 0 başa, 1 sona, 2 okeyin yerine
create or replace function oyun.ok_yer(m jsonb, p_t int, f int) returns int[] language plpgsql immutable set search_path = '' as $f$
declare x int[]; y int[]; n int; v int := oyun.ok_yuz(p_t, f); r int[] := '{}'; k int; d int[] := '{}'; b int; e int; c int;
begin
  if m ->> 't' = 'c' then return r; end if; x := oyun.ok_dizi(m -> 'x'); y := oyun.ok_dizi(m -> 'y'); n := cardinality(x);
  if m ->> 't' = 's' then
    c := y[1] / 13; b := y[1] % 13 + 1; e := b + n - 1;
    if n < 13 then
      if b > 1 and (v = -1 or v = y[1] - 1) then r := r || 0; end if;
      if e < 14 and (v = -1 or v = c * 13 + e % 13) then r := r || 1; end if;
    end if;
    if v >= 0 then for k in 1..n loop if oyun.ok_yuz(x[k], f) = -1 and y[k] = v then r := r || 2; exit; end if; end loop; end if;
    return r;
  end if;
  for k in 1..n loop if oyun.ok_yuz(x[k], f) >= 0 then d := d || y[k] / 13; end if; end loop;
  if v = -1 then if n < 4 then r := r || 1; end if; return r; end if;
  if v % 13 <> y[1] % 13 or v / 13 = any(d) then return r; end if;
  if n < 4 then r := r || 1; end if; if cardinality(d) < n then r := r || 2; end if;
  return r;
end $f$;
create or replace function oyun.ok_islek(p_masa jsonb, p_t int, f int) returns boolean language sql immutable set search_path = '' as $f$
  select oyun.ok_yuz(p_t, f) >= 0 and exists (select 1 from jsonb_array_elements(p_masa) m where oyun.ok_yer(m, p_t, f) && '{0,1}'::int[]) $f$;

-- En iyi per dizilişi (bilgisayar oyuncu için). mod 'n': en çok taş, 'v': en büyük sayı. Aday setler bit maskesiyle paketlenir; arama 1.500 adımda kesilir.
create or replace function oyun.ok_coz(el int[], f int, p_mod text) returns jsonb language plpgsql immutable set search_path = '' as $f$
declare b1 int[] := array_fill(0, array[52]); b2 int[] := array_fill(0, array[52]); jk int[] := '{}'; i int; v int; c int; n int; k int; q int; u int; jn int; len int; tp int; adt int;
  am bigint[] := '{}'; av int[] := '{}'; at_ text[] := '{}'; an int[] := '{}'; m bigint; s text; w int; d boolean; cn int; P int[]; NN int := cardinality(el); fc int; tid int;
  sm bigint[]; sv int[]; sn int[]; yg int[]; dr int; cur int; best int := 0; bset int[] := '{}'; adim int := 0; use_ bigint; tk int;
begin
  for i in 1..NN loop v := oyun.ok_yuz(el[i], f); if v < 0 then jk := jk || i; elsif b1[v + 1] = 0 then b1[v + 1] := i; elsif b2[v + 1] = 0 then b2[v + 1] := i; end if; end loop;
  jn := cardinality(jk);
  for u in 1..2 loop   -- u=1 ilk kopyalar, u=2 varsa ikinci kopyalar
    for c in 0..3 loop
      for n in 1..12 loop
        if b1[c * 13 + n] = 0 and not (n = 11 and jn > 0 and b1[c * 13 + 12] > 0 and b1[c * 13 + 13] > 0) then continue; end if;
        m := 0; s := ''; w := 0; tk := 0; d := u = 1;
        for k in n..least(n + 4, 14) loop
          exit when k = 14 and n = 1; fc := c * 13 + (k - 1) % 13 + 1; i := b1[fc]; if i > 0 and u = 2 and b2[fc] > 0 then i := b2[fc]; d := true; end if;
          if i = 0 then exit when tk >= jn; tk := tk + 1; i := jk[case when u = 2 and jn = 2 and tk = 1 then 2 when u = 2 and jn = 2 then 1 else tk end]; if u = 2 and jn = 2 then d := true; end if; end if;
          m := m | (1::bigint << i); s := s || ',' || el[i]; w := w + (k - 1) % 13 + 1; len := k - n + 1;
          if len >= 3 and d then am := am || m; at_ := at_ || substr(s, 2); an := an || len; av := av || case when p_mod = 'n' then len * 100 - tk * 40 else w * 100 - tk end; end if;
        end loop;
      end loop;
    end loop;
    for n in 1..13 loop
      P := '{}'; d := u = 1; for c in 0..3 loop i := b1[c * 13 + n]; if i > 0 then if u = 2 and b2[c * 13 + n] > 0 then i := b2[c * 13 + n]; d := true; end if; P := P || i; end if; end loop; cn := cardinality(P);
      continue when cn = 0 or cn + jn < 3;
      for q in 1..(1 << cn) - 1 loop
        m := 0; s := ''; k := 0; for i in 1..cn loop if q & (1 << (i - 1)) > 0 then m := m | (1::bigint << P[i]); s := s || ',' || el[P[i]]; k := k + 1; end if; end loop;
        for tk in 0..jn loop
          continue when k + tk < 3 or k + tk > 4;
          if tk = 0 then if d then am := am || m; at_ := at_ || substr(s, 2); an := an || k; av := av || case when p_mod = 'n' then k * 100 else k * n * 100 end; end if;
          elsif tk = 1 then if d or jn = 2 then i := jk[case when u = 2 and jn = 2 then 2 else 1 end]; am := am || (m | (1::bigint << i)); at_ := at_ || (substr(s, 2) || ',' || el[i]); an := an || k + 1; av := av || case when p_mod = 'n' then (k + 1) * 100 - 40 else (k + 1) * n * 100 - 1 end; end if;
          elsif d then am := am || (m | (1::bigint << jk[1]) | (1::bigint << jk[2])); at_ := at_ || (substr(s, 2) || ',' || el[jk[1]] || ',' || el[jk[2]]); an := an || k + 2; av := av || case when p_mod = 'n' then (k + 2) * 100 - 80 else (k + 2) * n * 100 - 2 end; end if;
        end loop;
      end loop;
    end loop;
  end loop;
  adt := cardinality(am); if adt = 0 then return jsonb_build_object('g', '[]'::jsonb, 'n', 0, 'v', 0); end if;
  select array_agg(z.a order by z.o), array_agg(z.b order by z.o), array_agg(z.c order by z.o), array_agg(z.e order by z.o) into am, av, an, at_ from (select w1 a, w2 b, w3 c, w4 e, row_number() over (order by w2 desc, w3, w1) o from unnest(am, av, an, at_) t(w1, w2, w3, w4)) z;
  -- derinlik öncelikli paketleme
  dr := 0; sm := array[0::bigint]; sv := array[0]; sn := array[0]; yg := '{}'; k := 1;
  loop
    adim := adim + 1; exit when adim > 1500;
    use_ := sm[dr + 1]; while k <= adt and am[k] & use_ <> 0 loop k := k + 1; end loop;
    if k <= adt and sv[dr + 1] + ((NN - sn[dr + 1]) / 3) * av[k] > best then
      dr := dr + 1; yg[dr] := k; sm[dr + 1] := use_ | am[k]; sv[dr + 1] := sv[dr] + av[k]; sn[dr + 1] := sn[dr] + an[k];
      if sv[dr + 1] > best then best := sv[dr + 1]; bset := yg[1:dr]; end if; k := k + 1;
    else
      exit when dr = 0; k := yg[dr] + 1; dr := dr - 1;
    end if;
  end loop;
  return jsonb_build_object('g', (select jsonb_agg(to_jsonb(string_to_array(at_[z], ',')::int[])) from unnest(bset) z), 'n', (select sum(an[z]) from unnest(bset) z), 'v', (select sum(case when p_mod = 'v' then (av[z] + 99) / 100 else 0 end) from unnest(bset) z));
end $f$;
-- Eldeki çiftler (okey eksik eşi tamamlar)
create or replace function oyun.ok_ciftler(el int[], f int) returns jsonb language plpgsql immutable set search_path = '' as $f$
declare g jsonb; j int[]; t int[]; i int;
begin
  select coalesce(jsonb_agg(z.g), '[]') into g from (select jsonb_build_array(min(x), max(x)) g from unnest(el) x where oyun.ok_yuz(x, f) >= 0 group by oyun.ok_yuz(x, f) having count(*) >= 2) z;
  j := array(select x from unnest(el) x where oyun.ok_yuz(x, f) < 0);
  t := array(select min(x) from unnest(el) x where oyun.ok_yuz(x, f) >= 0 group by oyun.ok_yuz(x, f) having count(*) = 1 order by min(x % 13) desc);
  for i in 1..least(cardinality(j), cardinality(t)) loop g := g || jsonb_build_array(jsonb_build_array(t[i], j[i])); end loop;
  return g;
end $f$;

-- ---------------------------------------------------------------- MASA HAREKETLERİ
-- veri: ayar{puan|el,kat} el(no) bas(ilk oynayan) g(gösterge) f(okeyin yüzü) d(deste) e{k:el} a{k:atılanlar} s(sıra) fz(cek|at) h(hamle no) tn(sıra no) ck(son çekilen) yan(yandan alınıp kullanılmayan) m(masadaki perler) ac{k:{t,p,n}} yg(yandan alıp geri verdiği sıra) esik cesik cz{k:ceza} gst[gösteren] ilk[ilk sırasını oynayan] bt(art arda kendiliğinden hamle) ol(olaylar) oi son tb
create or replace function oyun.ok_el(o oyun.po_oda, k int) returns int[] language sql stable set search_path = '' as $f$ select oyun.ok_dizi(o.veri -> 'e' -> k::text) $f$;
create or replace function oyun.ok_koy(o oyun.po_oda, p_yol text, k int, x int[]) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
begin o.veri := jsonb_set(o.veri, array[p_yol, k::text], to_jsonb(x)); return o; end $f$;
create or replace function oyun.ok_olay(o oyun.po_oda, k int, p_a text, p_ek jsonb default '{}') returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare i int := coalesce((o.veri ->> 'oi')::int, 0) + 1; l jsonb := coalesce(o.veri -> 'ol', '[]') || jsonb_build_array(jsonb_build_object('i', i, 'k', k, 'a', p_a) || p_ek);
begin while jsonb_array_length(l) > 30 loop l := l - 0; end loop; o.veri := o.veri || jsonb_build_object('oi', i, 'ol', l); return o; end $f$;
-- Bu koltukta bilgisayar mı oynuyor (bilgisayar, masadan kalkan, uykudaki)
create or replace function oyun.ok_oto(p_oda bigint, k int) returns boolean language sql stable set search_path = '' as $f$ select bot is not null or not acik or uyur from oyun.po_uye where oda_id = p_oda and koltuk = k $f$;
create or replace function oyun.ok_sira(o oyun.po_oda, p_s int, p_fz text) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare b int := coalesce((o.veri ->> 'bt')::int, 0); v_ek int := case when (o.veri ->> 'tn')::int = 0 then 15 else 0 end;
begin
  o.veri := o.veri || jsonb_build_object('s', p_s, 'fz', p_fz, 'h', (o.veri ->> 'h')::int + 1, 'tn', (o.veri ->> 'tn')::int + 1, 'yan', null, 'ck', null);
  o := oyun.yo_asama(o, 'sira'); o.sn := o.sn + v_ek; o.son_at := o.son_at + make_interval(secs => v_ek + b * 1.1);   -- bilgisayarların hamlesi ekranda sırayla gösterilir, süre ondan sonra işler
  return o;
end $f$;
create or replace function oyun.ok_dagit(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare d int[]; g int; f int; n int := case when o.oyun = 'okey' then 14 else 21 end; b int; k int; e jsonb := '{}'; i int := 1; no_ int := coalesce((o.veri ->> 'el')::int, -1) + 1;
begin
  d := array(select t from generate_series(0, 105) t order by random()); select t into g from unnest(d) with ordinality q(t, s) where t < 104 order by s limit 1; d := array_remove(d, g);
  f := g % 52; f := (f / 13) * 13 + (f % 13 + 1) % 13; b := case when no_ = 0 then floor(random() * 4)::int else ((o.veri ->> 'bas')::int + 1) % 4 end;
  for k in 0..3 loop e := e || jsonb_build_object(k::text, to_jsonb(d[i:i + n - 1 + (k = b)::int])); i := i + n + (k = b)::int; end loop;
  o.tur := no_; o.veri := jsonb_strip_nulls(jsonb_build_object('ayar', o.veri -> 'ayar', 'tek', o.veri -> 'tek', 'ol', o.veri -> 'ol', 'oi', o.veri -> 'oi', 'bt', o.veri -> 'bt')) || jsonb_build_object('tb', coalesce(o.veri -> 'tb', '[]'), 'h', coalesce((o.veri ->> 'h')::int, 0), 'el', no_, 'bas', b, 'g', g, 'f', f, 'd', to_jsonb(d[i:]), 'e', e, 'a', '{"0":[],"1":[],"2":[],"3":[]}'::jsonb, 'tn', 0, 'm', '[]'::jsonb, 'ac', '{}'::jsonb, 'esik', 101, 'cesik', 5, 'cz', '{}'::jsonb, 'gst', '[]'::jsonb, 'ilk', '[]'::jsonb, 'yg', 0);
  o := oyun.ok_olay(o, b, 'dagit', jsonb_build_object('el', no_)); return oyun.ok_sira(o, b, 'at');
end $f$;
-- Elin sonu: k = bitiren (null: deste bitti)
create or replace function oyun.ok_el_bitti(o oyun.po_oda, k int, p_okey boolean, p_cift boolean, p_elden boolean) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare c int := (1 + p_okey::int) * (1 + p_cift::int) * (1 + p_elden::int); q int; p int; pu jsonb := '[]'; f int := (o.veri ->> 'f')::int; a jsonb; x int[];
begin
  for q in 0..3 loop
    x := oyun.ok_el(o, q);
    if o.oyun = 'okey' then p := case when k is null or q = k then 0 else -2 * c end;
    else
      a := o.veri -> 'ac' -> q::text;
      p := case when q = k then -101 * c when a is null then 202 * c else (select coalesce(sum(case when oyun.ok_yuz(t, f) < 0 then 101 else oyun.ok_yuz(t, f) % 13 + 1 end), 0)::int from unnest(x) t) * case when a ->> 't' = 'c' then 2 else 1 end * c end + coalesce((o.veri -> 'cz' ->> q::text)::int, 0);
    end if;
    pu := pu || to_jsonb(p); update oyun.po_uye set puan = puan + p where oda_id = o.id and koltuk = q;
  end loop;
  o.veri := o.veri || jsonb_build_object('tb', (o.veri -> 'tb') || jsonb_build_array(pu), 'h', (o.veri ->> 'h')::int + 1, 'yan', null, 'son', jsonb_build_object('k', k, 'okey', p_okey, 'cift', p_cift, 'elden', p_elden, 'pu', pu));
  o := oyun.ok_olay(o, k, 'el', jsonb_build_object('okey', p_okey)); return oyun.yo_asama(o, 'sonuc');
end $f$;
create or replace function oyun.ok_cek(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare t int := (o.veri -> 'd' ->> 0)::int;
begin
  if t is null then return oyun.ok_el_bitti(o, null, false, false, false); end if;
  o := oyun.ok_koy(o, 'e', k, oyun.ok_el(o, k) || t); o.veri := o.veri || jsonb_build_object('d', (o.veri -> 'd') - 0, 'fz', 'at', 'ck', t, 'h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1;
  return oyun.ok_olay(o, k, 'cek');
end $f$;
create or replace function oyun.ok_yan(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare q int := (k + 3) % 4; x int[] := oyun.ok_dizi(o.veri -> 'a' -> q::text); t int := x[cardinality(x)];
begin
  if t is null then raise exception 'Solunda alınacak taş yok.'; end if; if (o.veri ->> 'yg')::int = (o.veri ->> 'tn')::int then raise exception 'Bu taşı az önce geri verdin, şimdi desteden çek.'; end if;
  o := oyun.ok_koy(o, 'a', q, x[1:cardinality(x) - 1]); o := oyun.ok_koy(o, 'e', k, oyun.ok_el(o, k) || t);
  o.veri := o.veri || jsonb_build_object('fz', 'at', 'ck', t, 'yan', case when o.oyun = 'okey101' then t end, 'h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1;
  return oyun.ok_olay(o, k, 'yan', jsonb_build_object('t', t));
end $f$;
create or replace function oyun.ok_geri(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare q int := (k + 3) % 4; t int := (o.veri ->> 'yan')::int;
begin
  if t is null then raise exception 'Geri verecek taşın yok.'; end if;
  o := oyun.ok_koy(o, 'e', k, array_remove(oyun.ok_el(o, k), t)); o := oyun.ok_koy(o, 'a', q, oyun.ok_dizi(o.veri -> 'a' -> q::text) || t);
  o.veri := o.veri || jsonb_build_object('fz', 'cek', 'ck', null, 'yan', null, 'yg', (o.veri ->> 'tn')::int, 'h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1; return oyun.ok_olay(o, k, 'geri', jsonb_build_object('t', t));
end $f$;
create or replace function oyun.ok_at(o oyun.po_oda, k int, t int, p_oto boolean) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare x int[] := oyun.ok_el(o, k); f int := (o.veri ->> 'f')::int; j boolean := oyun.ok_yuz(t, f) < 0; c int := 0; a jsonb := o.veri -> 'ac' -> k::text;
begin
  if t is null or not t = any(x) then raise exception 'Bu taş elinde yok.'; end if;
  if o.veri ->> 'yan' is not null then raise exception 'Yandan aldığın taşı bu sırada kullanmalısın. Kullanamıyorsan geri ver, desteden çek.'; end if;
  x := array_remove(x, t); o := oyun.ok_koy(o, 'e', k, x); o := oyun.ok_koy(o, 'a', k, oyun.ok_dizi(o.veri -> 'a' -> k::text) || t);
  if not (o.veri -> 'ilk') @> to_jsonb(k) then o.veri := jsonb_set(o.veri, '{ilk}', (o.veri -> 'ilk') || to_jsonb(k)); end if;
  if o.oyun = 'okey101' and cardinality(x) = 0 then
    o := oyun.ok_olay(o, k, 'at', jsonb_build_object('t', t)); return oyun.ok_el_bitti(o, k, j, a ->> 't' = 'c', (a ->> 'n')::int = (o.veri ->> 'tn')::int);
  end if;
  if o.oyun = 'okey101' and not p_oto and (j or oyun.ok_islek(o.veri -> 'm', t, f)) then c := 101; o.veri := jsonb_set(o.veri, array['cz', k::text], to_jsonb(coalesce((o.veri -> 'cz' ->> k::text)::int, 0) + 101)); end if;
  o := oyun.ok_olay(o, k, 'at', jsonb_build_object('t', t) || case when c > 0 then jsonb_build_object('c', c, 'j', j) else '{}'::jsonb end);
  if jsonb_array_length(o.veri -> 'd') = 0 then return oyun.ok_el_bitti(o, null, false, false, false); end if;
  return oyun.ok_sira(o, (k + 1) % 4, 'cek');
end $f$;
-- 101: el açma ve yeni per indirme. g: [[taş,…],…]
create or replace function oyun.ok_ac(o oyun.po_oda, k int, g jsonb, p_cift boolean) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare x int[] := oyun.ok_el(o, k); f int := (o.veri ->> 'f')::int; a jsonb := o.veri -> 'ac' -> k::text; q jsonb; z int[]; h int[] := '{}'; m jsonb := '[]'; tp int := 0; n int := 0; p jsonb; v_yan int := (o.veri ->> 'yan')::int;
begin
  if g is null or jsonb_typeof(g) <> 'array' or jsonb_array_length(g) = 0 or jsonb_array_length(g) > 11 then raise exception 'Önce taşlarını per hâlinde diz.'; end if;
  for q in select * from jsonb_array_elements(g) loop
    if jsonb_typeof(q) <> 'array' or jsonb_array_length(q) not between 2 and 13 then raise exception 'Bu taşlar per olmuyor.'; end if;
    z := oyun.ok_dizi(q); p := case when p_cift then oyun.ok_cift(z, f) else oyun.ok_per(z, f) end; if p is null then raise exception '%', case when p_cift then 'Çiftler birbirinin aynısı olmalı.' else 'Perlerden biri kurala uymuyor.' end; end if;
    h := h || z; m := m || jsonb_build_array(p || jsonb_build_object('k', k)); tp := tp + oyun.ok_deger(oyun.ok_dizi(p -> 'y')); n := n + 1;
  end loop;
  if (select count(distinct t) from unnest(h) t) <> cardinality(h) or not h <@ x then raise exception 'Bu taşlar elinde yok.'; end if;
  if cardinality(x) - cardinality(h) < 1 then raise exception 'Elinde atacak bir taş kalmalı.'; end if;
  if v_yan is not null and not v_yan = any(h) then raise exception 'Yandan aldığın taş açtığın perlerin içinde olmalı.'; end if;
  if a is null then
    if p_cift and n < (o.veri ->> 'cesik')::int then raise exception 'Çift açmak için en az % çift gerekir, sende % var.', o.veri ->> 'cesik', n; end if;
    if not p_cift and tp < (o.veri ->> 'esik')::int then raise exception 'Açmak için en az % gerekir, perlerin % ediyor.', o.veri ->> 'esik', tp; end if;
    o.veri := jsonb_set(o.veri, array['ac', k::text], jsonb_build_object('t', case when p_cift then 'c' else 's' end, 'p', case when p_cift then n else tp end, 'n', (o.veri ->> 'tn')::int));
    if (o.veri -> 'ayar' ->> 'kat')::boolean then o.veri := o.veri || case when p_cift then jsonb_build_object('cesik', n + 1) else jsonb_build_object('esik', tp + 1) end; end if;
  elsif (a ->> 't' = 'c') <> p_cift then raise exception '%', case when p_cift then 'Seriyle açtın, yere çift koyamazsın.' else 'Çiftle açtın, yere seri koyamazsın. Masadaki perlere taş işleyebilirsin.' end; end if;
  o := oyun.ok_koy(o, 'e', k, array(select t from unnest(x) with ordinality u(t, s) where not t = any(h) order by s));
  o.veri := o.veri || jsonb_build_object('m', (o.veri -> 'm') || m, 'yan', null, 'h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1; o.son_at := greatest(o.son_at, clock_timestamp() + interval '24 seconds');
  return oyun.ok_olay(o, k, 'ac', jsonb_build_object('c', p_cift, 'p', case when p_cift then n else tp end, 'ilk', a is null, 'n', n, 'nt', cardinality(h)));
end $f$;
-- 101: masadaki pere taş işleme. p_y: 0 başa, 1 sona, 2 okeyi al
create or replace function oyun.ok_isle(o oyun.po_oda, k int, t int, p_m int, p_y int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare x int[] := oyun.ok_el(o, k); f int := (o.veri ->> 'f')::int; m jsonb := o.veri -> 'm' -> p_m; z int[]; y int[]; i int; j int; v_yan int := (o.veri ->> 'yan')::int; r jsonb;
begin
  if o.veri -> 'ac' -> k::text is null then raise exception 'Taş işlemek için önce elini açmalısın.'; end if;
  if t is null or not t = any(x) then raise exception 'Bu taş elinde yok.'; end if; if m is null or p_m < 0 then raise exception 'Per bulunamadı.'; end if;
  if p_y is null or not p_y = any(oyun.ok_yer(m, t, f)) then raise exception 'Bu taş o pere uymuyor.'; end if;
  if v_yan is not null and v_yan <> t then raise exception 'Önce yandan aldığın taşı kullan.'; end if;
  if p_y < 2 and cardinality(x) < 2 then raise exception 'Elinde atacak bir taş kalmalı.'; end if;
  z := oyun.ok_dizi(m -> 'x'); y := oyun.ok_dizi(m -> 'y'); x := array_remove(x, t);
  if p_y = 2 then
    select min(s) into i from unnest(z) with ordinality u(v, s) where oyun.ok_yuz(v, f) < 0 and (m ->> 't' = 'g' or y[s] = oyun.ok_yuz(t, f)); j := z[i]; z[i] := t; x := x || j;
  else z := case when p_y = 0 then t || z else z || t end; end if;
  if m ->> 't' = 's' then
    if p_y = 0 then y := (y[1] - 1) || y; elsif p_y = 1 then y := y || (y[1] / 13) * 13 + (y[1] % 13 + cardinality(y)) % 13; end if;
  else y := oyun.ok_grup(z, f); end if;
  r := m || jsonb_build_object('x', to_jsonb(z), 'y', to_jsonb(y)); o := oyun.ok_koy(o, 'e', k, x);
  o.veri := jsonb_set(o.veri, array['m', p_m::text], r) || jsonb_build_object('yan', null, 'h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1; o.son_at := greatest(o.son_at, clock_timestamp() + interval '16 seconds');
  return oyun.ok_olay(o, k, case when p_y = 2 then 'okal' else 'isle' end, jsonb_build_object('t', t, 'm', p_m));
end $f$;
-- Düz okey: 14 taş per ya da 7 çift, t atılır
create or replace function oyun.ok_bit(o oyun.po_oda, k int, t int, g jsonb) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare x int[] := oyun.ok_el(o, k); f int := (o.veri ->> 'f')::int; q jsonb; z int[]; h int[] := '{}'; c int := 0; n int := 0;
begin
  if t is null or not t = any(x) then raise exception 'Bitirmek için atacağın taşı seç.'; end if; if g is null or jsonb_typeof(g) <> 'array' or jsonb_array_length(g) > 7 then raise exception 'Elin henüz bitmiyor.'; end if;
  for q in select * from jsonb_array_elements(g) loop
    if jsonb_typeof(q) <> 'array' or jsonb_array_length(q) not between 2 and 13 then raise exception 'Elin henüz bitmiyor.'; end if; z := oyun.ok_dizi(q); n := n + 1;
    if cardinality(z) = 2 then if oyun.ok_cift(z, f) is null then raise exception 'Elin henüz bitmiyor.'; end if; c := c + 1; elsif oyun.ok_per(z, f) is null then raise exception 'Elin henüz bitmiyor.'; end if; h := h || z;
  end loop;
  if cardinality(h) <> 14 or (c > 0 and c <> n) or (select count(distinct v) from unnest(h || t) v) <> 15 or not (h || t) <@ x then raise exception 'Elin henüz bitmiyor.'; end if;
  o := oyun.ok_koy(o, 'e', k, h); o.veri := o.veri || jsonb_build_object('bg', g, 'bt_', t); o := oyun.ok_olay(o, k, 'bit', jsonb_build_object('t', t));
  return oyun.ok_el_bitti(o, k, oyun.ok_yuz(t, f) < 0, c = 7, false);
end $f$;
create or replace function oyun.ok_gosterge(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
begin
  if o.oyun <> 'okey' or (o.veri -> 'ilk') @> to_jsonb(k) or (o.veri -> 'gst') @> to_jsonb(k) then raise exception 'Gösterge yalnız ilk taşını atmadan gösterilir.'; end if;
  if not exists (select 1 from unnest(oyun.ok_el(o, k)) t where t < 104 and t % 52 = (o.veri ->> 'g')::int % 52) then raise exception 'Göstergenin eşi elinde yok.'; end if;
  update oyun.po_uye set puan = puan - 1 where oda_id = o.id and koltuk <> k; o.veri := jsonb_set(o.veri, '{gst}', (o.veri -> 'gst') || to_jsonb(k)) || jsonb_build_object('h', (o.veri ->> 'h')::int + 1); o.rev := o.rev + 1;
  return oyun.ok_olay(o, k, 'gost');
end $f$;

-- ---------------------------------------------------------------- BİLGİSAYAR OYUNCU VE KENDİLİĞİNDEN HAMLE
-- Elde işe en az yarayan taş: per dışında kalanlar arasından komşusu az olan
create or replace function oyun.ok_cop(el int[], kalan int[], f int, p_masa jsonb, p_buyuk boolean) returns int language plpgsql volatile set search_path = '' as $f$
declare t int; b int; bs int := 2147483647; s int; v int; z int; w int; is_ boolean := jsonb_array_length(coalesce(p_masa, '[]')) > 0;
begin
  foreach t in array kalan loop
    v := oyun.ok_yuz(t, f); if v < 0 then s := 100000; else
      s := 0; foreach z in array el loop w := oyun.ok_yuz(z, f); continue when z = t or w < 0;
        if w = v then s := s - 2; elsif w % 13 = v % 13 then s := s + 20; elsif w / 13 = v / 13 then if abs(w - v) = 1 then s := s + 30; elsif abs(w - v) = 2 then s := s + 18; elsif abs(w - v) = 12 then s := s + 12; end if; end if; end loop;
      s := s * 10 + case when p_buyuk then 13 - v % 13 else v % 13 end; if is_ and oyun.ok_islek(p_masa, t, f) then s := s + 20000; end if;
    end if;
    if s < bs then bs := s; b := t; end if;
  end loop;
  return b;
end $f$;
create or replace function oyun.ok_yakin(el int[], t int, f int) returns boolean language plpgsql immutable set search_path = '' as $f$
declare v int := oyun.ok_yuz(t, f); w int; z int; a int := 0; b int := 0;
begin
  if v < 0 then return true; end if;
  foreach z in array el loop w := oyun.ok_yuz(z, f); if w < 0 then a := a + 1; b := b + 1; elsif w % 13 = v % 13 and w <> v then a := a + 1; elsif w / 13 = v / 13 and w <> v and (abs(w - v) <= 2 or abs(w - v) >= 11) then b := b + 1; end if; end loop;
  return a >= 2 or b >= 2;
end $f$;
create or replace function oyun.ok_bot(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare f int := (o.veri ->> 'f')::int; x int[]; y int[]; t int; c jsonb; c2 jsonb; g jsonb; h int[]; i int; r record; a jsonb; u int; q int[]; kal int[]; n int;
begin
  x := oyun.ok_el(o, k); a := o.veri -> 'ac' -> k::text;
  if o.oyun = 'okey' and not (o.veri -> 'ilk') @> to_jsonb(k) and not (o.veri -> 'gst') @> to_jsonb(k) and exists (select 1 from unnest(x) z where z < 104 and z % 52 = (o.veri ->> 'g')::int % 52) then o := oyun.ok_gosterge(o, k); end if;
  if o.veri ->> 'yan' is not null and a is null then o := oyun.ok_geri(o, k); x := oyun.ok_el(o, k); end if;   -- oyuncu yandan alıp uyumuş
  if o.veri ->> 'fz' = 'cek' then
    y := oyun.ok_dizi(o.veri -> 'a' -> ((k + 3) % 4)::text); t := y[cardinality(y)];
    if t is not null and o.oyun = 'okey' then
      if oyun.ok_yuz(t, f) < 0 then u := 1;
      elsif jsonb_array_length(oyun.ok_ciftler(x, f)) >= 5 then u := (jsonb_array_length(oyun.ok_ciftler(x || t, f)) > jsonb_array_length(oyun.ok_ciftler(x, f)))::int;
      elsif oyun.ok_yakin(x, t, f) then c := oyun.ok_coz(x || t, f, 'n'); if (c ->> 'n')::int > (oyun.ok_coz(x, f, 'n') ->> 'n')::int then u := 1; end if; end if;
    elsif t is not null and a is null then
      if oyun.ok_yakin(x, t, f) then c := oyun.ok_coz(x || t, f, 'v'); if (c ->> 'v')::int >= (o.veri ->> 'esik')::int and (c ->> 'n')::int < cardinality(x) + 1 and exists (select 1 from jsonb_array_elements(c -> 'g') z where z @> to_jsonb(t)) then u := 1; end if; end if;
    elsif t is not null and cardinality(x) > 1 then
      if oyun.ok_yuz(t, f) >= 0 and oyun.ok_islek(o.veri -> 'm', t, f) then u := 1; end if;
    end if;
    if u = 1 then o := oyun.ok_yan(o, k); else o := oyun.ok_cek(o, k); if o.asama <> 'sira' then return o; end if; end if;
    x := oyun.ok_el(o, k);
  end if;
  if o.oyun = 'okey' then
    g := oyun.ok_ciftler(x, f);
    if jsonb_array_length(g) >= 7 then g := (select jsonb_agg(z) from (select z from jsonb_array_elements(g) z limit 7) w); h := array(select v::int from jsonb_array_elements(g) z, jsonb_array_elements_text(z) v); return oyun.ok_bit(o, k, (select z from unnest(x) z where not z = any(h) limit 1), g); end if;
    c := oyun.ok_coz(x, f, 'n'); n := (c ->> 'n')::int; h := array(select v::int from jsonb_array_elements(c -> 'g') z, jsonb_array_elements_text(z) v); kal := array(select z from unnest(x) z where not z = any(h));
    if n = 14 then return oyun.ok_bit(o, k, kal[1], c -> 'g'); end if;
    if n = 15 then for i in 0..jsonb_array_length(c -> 'g') - 1 loop q := oyun.ok_dizi(c -> 'g' -> i); if cardinality(q) > 3 then return oyun.ok_bit(o, k, q[cardinality(q)], jsonb_set(c -> 'g', array[i::text], to_jsonb(q[1:cardinality(q) - 1]))); end if; end loop; kal := x; end if;
    if jsonb_array_length(g) >= 5 and n < 9 then h := array(select v::int from jsonb_array_elements(g) z, jsonb_array_elements_text(z) v); kal := array(select z from unnest(x) z where not z = any(h) order by random()); return oyun.ok_at(o, k, coalesce(kal[1], x[1]), true); end if;
    return oyun.ok_at(o, k, oyun.ok_cop(x, kal, f, null, n >= 9), true);
  end if;
  -- 101
  if a is null then
    c := oyun.ok_coz(x, f, 'v'); g := oyun.ok_ciftler(x, f);
    if (c ->> 'v')::int >= (o.veri ->> 'esik')::int then
      g := c -> 'g'; if (c ->> 'n')::int = cardinality(x) then   -- atacak taş kalsın: uzun perin sonu, yoksa son per elde
        i := (select z.s - 1 from jsonb_array_elements(g) with ordinality z(v, s) where jsonb_array_length(z.v) > 3 limit 1); if i is not null then q := oyun.ok_dizi(g -> i); g := jsonb_set(g, array[i::text], to_jsonb(q[1:cardinality(q) - 1])); end if; end if;
      begin o := oyun.ok_ac(o, k, g, false); exception when raise_exception then null; end;
    elsif jsonb_array_length(g) >= (o.veri ->> 'cesik')::int then
      begin o := oyun.ok_ac(o, k, (select jsonb_agg(z) from (select z from jsonb_array_elements(g) z limit 10) w), true); exception when raise_exception then null; end;
    end if;
    a := o.veri -> 'ac' -> k::text; x := oyun.ok_el(o, k);
  elsif a ->> 't' = 's' and o.veri ->> 'yan' is null then
    c := oyun.ok_coz(x, f, 'n'); if (c ->> 'n')::int > 0 and (c ->> 'n')::int < cardinality(x) then o := oyun.ok_ac(o, k, c -> 'g', false); x := oyun.ok_el(o, k); end if;
  elsif o.veri ->> 'yan' is null then
    g := oyun.ok_ciftler(x, f); if jsonb_array_length(g) > 0 and jsonb_array_length(g) * 2 < cardinality(x) then o := oyun.ok_ac(o, k, g, true); x := oyun.ok_el(o, k); end if;
  end if;
  if a is not null then   -- işlenebilen her taşı işle (yandan alınan önce)
    for n in 1..22 loop
      exit when cardinality(x) < 2; t := null;
      select z.t, m.s - 1 m, (oyun.ok_yer(m.v, z.t, f))[1] y into r from unnest(x) z(t), jsonb_array_elements(o.veri -> 'm') with ordinality m(v, s)
        where (o.veri ->> 'yan' is null or z.t = (o.veri ->> 'yan')::int) and (oyun.ok_yuz(z.t, f) >= 0 or cardinality(x) = 2) and cardinality(oyun.ok_yer(m.v, z.t, f)) > 0 order by (oyun.ok_yuz(z.t, f) < 0), (oyun.ok_yer(m.v, z.t, f))[1] desc, z.t limit 1;
      exit when r.t is null; o := oyun.ok_isle(o, k, r.t, r.m::int, r.y); x := oyun.ok_el(o, k);
    end loop;
    if o.veri ->> 'yan' is not null then o := oyun.ok_geri(o, k); o := oyun.ok_cek(o, k); if o.asama <> 'sira' then return o; end if; x := oyun.ok_el(o, k); end if;
    return oyun.ok_at(o, k, case when cardinality(x) = 1 then x[1] else oyun.ok_cop(x, x, f, o.veri -> 'm', true) end, true);
  end if;
  if (c ->> 'v')::int < 40 and jsonb_array_length(g) >= 4 then h := array(select v::int from jsonb_array_elements(g) z, jsonb_array_elements_text(z) v); else h := array(select v::int from jsonb_array_elements(c -> 'g') z, jsonb_array_elements_text(z) v); end if;
  kal := array(select z from unnest(x) z where not z = any(h)); if cardinality(kal) = 0 then kal := x; end if;
  return oyun.ok_at(o, k, oyun.ok_cop(x, kal, f, o.veri -> 'm', false), true);
end $f$;
-- Süresi ilk kez dolan: çekmediyse çeker, çektiğini (yoksa en az işine yarayanı) atar
create or replace function oyun.ok_dolan(o oyun.po_oda, k int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare x int[]; t int; f int := (o.veri ->> 'f')::int;
begin
  if o.veri ->> 'yan' is not null then o := oyun.ok_geri(o, k); end if;
  if o.veri ->> 'fz' = 'cek' then o := oyun.ok_cek(o, k); if o.asama <> 'sira' then return o; end if; end if;
  x := oyun.ok_el(o, k); t := (o.veri ->> 'ck')::int; if t is null or not t = any(x) or oyun.ok_yuz(t, f) < 0 then t := oyun.ok_cop(x, x, f, o.veri -> 'm', false); end if;
  return oyun.ok_at(o, k, t, true);
end $f$;
create or replace function oyun.ok_puan_yaz(o oyun.po_oda) returns void language plpgsql volatile set search_path = '' as $f$
declare r record; n int; v_gun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; p int; tn int;
begin
  select count(*) into n from oyun.po_uye where oda_id = o.id and user_id is not null and acik; if n < 2 then return; end if;
  if exists (select 1 from (select c, count(distinct y.user_id) k from oyun.po_uye y cross join lateral oyun.ye_cihazlar(y.user_id, clock_timestamp()) c where y.oda_id = o.id and y.user_id is not null group by c) z where z.k > 1) then return; end if;
  for r in select y.*, rank() over (order by case when o.oyun = 'okey' then -y.puan else y.puan end) s from oyun.po_uye y where y.oda_id = o.id loop
    continue when r.user_id is null or r.uyur or not r.acik; p := case when r.s = 1 then 3 when r.s = 2 and n = 4 then 1 else 0 end;
    insert into oyun.yo_gun as g (user_id, oyun, gun, n) values (r.user_id, o.oyun, v_gun, 1) on conflict (user_id, oyun, gun) do update set n = g.n + 1 returning g.n into tn;
    if tn <= 10 then perform oyun.yo_puan_ekle(r.user_id, o.oyun, p, r.s = 1); end if;
  end loop;
end $f$;
create or replace function oyun.ok_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare k int := (o.veri ->> 's')::int; b boolean;
begin
  if o.asama = 'sira' then
    o.veri := o.veri || jsonb_build_object('bt', coalesce((o.veri ->> 'bt')::int, 0) + 1); b := oyun.ok_oto(o.id, k); if b then return oyun.ok_bot(o, k); end if; return oyun.ok_dolan(o, k);
  end if;
  o.veri := o.veri || '{"bt":0}';
  if (case when o.oyun = 'okey' then o.tur >= 39 or exists (select 1 from oyun.po_uye where oda_id = o.id and puan <= 0) else o.tur + 1 >= o.tur_s end) then
    begin if not coalesce((o.veri ->> 'tek')::boolean, false) then perform oyun.ok_puan_yaz(o); end if; exception when others then raise warning 'ok_puan %: %', o.id, sqlerrm; end; return oyun.po_bitir(o);
  end if;
  return oyun.ok_dagit(o);
end $f$;
create or replace function oyun.ok_ayarla(p_oyun text, a jsonb) returns jsonb language sql immutable set search_path = '' as $f$
  select case when p_oyun = 'okey' then jsonb_build_object('puan', case when a ->> 'puan' in ('2','10','20') then (a ->> 'puan')::int else 20 end)
    else jsonb_build_object('el', case when a ->> 'el' in ('1','3','5','7','11') then (a ->> 'el')::int else 3 end, 'kat', coalesce(a ->> 'kat', 'false') = 'true') end $f$;
create or replace function oyun.ok_basla(o oyun.po_oda, n int) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare k int; ad text[] := array(select b from unnest(array['Robot Rıfkı','Robot Nazlı','Robot Şakir','Robot Pervin','Robot Cemil','Robot Hayri','Robot Suna']) b order by random()); i int := 1; a jsonb := oyun.ok_ayarla(o.oyun, coalesce(o.veri -> 'ayar', '{}'));
begin
  if n = 2 then update oyun.po_uye set koltuk = 2 where oda_id = o.id and koltuk = 1; end if;   -- iki kişi karşılıklı oturur
  if n < 4 then delete from oyun.po_uye where oda_id = o.id and bot is not null; end if;
  for k in 0..3 loop if not exists (select 1 from oyun.po_uye where oda_id = o.id and koltuk = k) then insert into oyun.po_uye(oda_id, koltuk, bot, son) values (o.id, k, ad[i], clock_timestamp()); i := i + 1; end if; end loop;
  update oyun.po_uye set puan = case when o.oyun = 'okey' then (a ->> 'puan')::int else 0 end where oda_id = o.id;
  o.tur_s := case when o.oyun = 'okey' then 40 else (a ->> 'el')::int end; o.veri := jsonb_strip_nulls(jsonb_build_object('ayar', a, 'tek', o.veri -> 'tek')); o := oyun.ok_dagit(o);
  for k in 1..3 loop exit when o.asama <> 'sira' or not oyun.ok_oto(o.id, (o.veri ->> 's')::int); o := oyun.ok_gec(o); end loop;   -- ilk sıra bilgisayardaysa beklemeden oynar
  return o;
end $f$;

-- ---------------------------------------------------------------- EKRANA GİDEN (k: bakan oyuncunun koltuğu, seyircide null)
create or replace function oyun.ok_json(o oyun.po_oda, k int, j jsonb) returns jsonb language plpgsql stable set search_path = '' as $f$
declare v jsonb := o.veri; i int[]; a boolean := o.asama in ('sonuc','son');
begin
  j := j || jsonb_build_object('ayar', oyun.ok_ayarla(o.oyun, coalesce(v -> 'ayar', '{}')), 'tek', coalesce((v ->> 'tek')::boolean, false)); if o.durum not in ('oyunda','bitti') then return j; end if;
  i := case when k is not null then oyun.yo_isi(o, k) end;
  return j || jsonb_build_object('is', to_jsonb(i), 'bitti', i is not null and oyun.po_hazir(o, k), 'g', v -> 'g', 'f', v -> 'f', 'dn', jsonb_array_length(coalesce(v -> 'd', '[]')), 's', case when o.asama = 'sira' then v -> 's' end, 'fz', v -> 'fz', 'h', v -> 'h', 'bas', v -> 'bas',
    'elim', case when k is not null then v -> 'e' -> k::text end, 'yan', case when k = (v ->> 's')::int then v -> 'yan' end, 'ck', case when k = (v ->> 's')::int and o.asama = 'sira' then v -> 'ck' end,
    'say', (select jsonb_agg(jsonb_array_length(v -> 'e' -> g::text) order by g) from generate_series(0, 3) g), 'ust', (select jsonb_agg(v -> 'a' -> g::text -> -1 order by g) from generate_series(0, 3) g),
    'ilk', v -> 'ilk', 'gst', v -> 'gst', 'yg', coalesce((v ->> 'yg')::int = (v ->> 'tn')::int, false), 'ol', v -> 'ol', 'tb', v -> 'tb')
    || case when o.oyun = 'okey101' then jsonb_build_object('m', v -> 'm', 'ac', v -> 'ac', 'esik', v -> 'esik', 'cesik', v -> 'cesik', 'cz', v -> 'cz') else '{}'::jsonb end
    || case when a then jsonb_build_object('son', v -> 'son', 'eller', v -> 'e', 'bg', v -> 'bg', 'bt', v -> 'bt_') else '{}'::jsonb end;
end $f$;

-- ---------------------------------------------------------------- ORTAK İŞLEVLERİ OKEYE AÇ (yerinde yama; yeniden çalışınca bir şey değişmez)
do $y$
declare r record; d text;
begin
  for r in select * from (values
    ('oyun.yo_gec(oyun.po_oda)', 'return case o.oyun when ''ansik''', 'if oyun.ok_mu(o.oyun) then return oyun.ok_gec(o); end if; return case o.oyun when ''ansik'''),
    ('oyun.yo_basla(oyun.po_oda,integer)', 'o.veri := o.veri - ''sonraki'';', 'if oyun.ok_mu(o.oyun) then return oyun.ok_basla(o, n); end if; o.veri := o.veri - ''sonraki'';'),
    ('oyun.yo_json(oyun.po_oda,uuid)', 'if o.durum not in (''oyunda'',''bitti'') then return j; end if;', 'if oyun.ok_mu(o.oyun) then return oyun.ok_json(o, k, j); end if; if o.durum not in (''oyunda'',''bitti'') then return j; end if;'),
    ('public.yo_gonder(bigint,integer,integer,text,integer,text[],boolean)', 'elsif o.asama = ''sira'' then', 'elsif oyun.ok_mu(o.oyun) then raise exception ''Hamle okunamadı.''; elsif o.asama = ''sira'' then'),
    ('public.po_tekrar(bigint)', 'j := public.po_oda_ac(o.oyun, o.davetli, o.izlenir, o.ad);', 'j := public.po_oda_ac(o.oyun, o.davetli, o.izlenir, o.ad); if oyun.ok_mu(o.oyun) then update oyun.po_oda set veri = jsonb_build_object(''ayar'', o.veri -> ''ayar'') where id = (j ->> ''id'')::bigint; j := j || jsonb_build_object(''ayar'', o.veri -> ''ayar''); end if;'),
    ('oyun.salon_ek_oz(uuid)', 'kostebek,isim,blof}''::text[] then', 'kostebek,isim,blof,okey,okey101}''::text[] then'),
    ('oyun.salon_oyunlar(uuid)', '''isim'',''blof'')', '''isim'',''blof'',''okey'',''okey101'')')
  ) t(f, eski, yeni) loop
    d := pg_get_functiondef(r.f::regprocedure); continue when position(r.yeni in d) > 0;
    if position(r.eski in d) = 0 then raise exception 'YAMA TUTMADI: % › %', r.f, left(r.eski, 60); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $y$;

-- ---------------------------------------------------------------- EKRANIN ÇAĞIRDIKLARI
create or replace function public.ok_oda_ac(p_oyun text, p_davetli boolean default false, p_izlenir boolean default true, p_ad text default null, p_ayar jsonb default '{}') returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare j jsonb; a jsonb;
begin
  if not coalesce(oyun.ok_mu(p_oyun), false) then raise exception 'Oyun bulunamadı.'; end if; a := oyun.ok_ayarla(p_oyun, coalesce(p_ayar, '{}'));
  j := public.po_oda_ac(p_oyun, p_davetli, p_izlenir, p_ad); update oyun.po_oda set veri = jsonb_build_object('ayar', a) where id = (j ->> 'id')::bigint; return j || jsonb_build_object('ayar', a);
end $f$;
-- Bilgisayarla oyna: izleyiciye ve lobiye kapalı masa, üç bilgisayarla hemen başlar
create or replace function public.ok_tek(p_oyun text, p_ayar jsonb default '{}') returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); j jsonb; v_id bigint;
begin
  if (select count(*) from oyun.po_oda where durum = 'oyunda' and oyun.ok_mu(oyun) and veri ? 'tek') >= (select tek_masa from oyun.ok_ayar where id) then raise exception 'Bilgisayarlı masaların hepsi dolu. Birazdan yeniden dene ya da oyuncularla oyna.'; end if;
  j := public.ok_oda_ac(p_oyun, true, false, null, p_ayar); v_id := (j ->> 'id')::bigint; update oyun.po_oda set veri = veri || '{"tek":true}' where id = v_id;
  insert into oyun.po_uye(oda_id, koltuk, bot, son) values (v_id, 1, 'Robot', clock_timestamp()); return public.po_basla(v_id);
end $f$;
-- Oyuncunun hamlesi. p_h: ekrandaki hamle numarası (eskiyse yalnız güncel masa döner, hamle iki kez işlenmez)
create or replace function public.ok_oyna(p_oda bigint, p_h int, p_is text, p_v jsonb default '{}') returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; y oyun.po_uye; k int; t int; v jsonb := coalesce(p_v, '{}');
begin
  select * into o from oyun.po_oda where id = p_oda for update; select * into y from oyun.po_uye where oda_id = p_oda and user_id = p.id;
  if y.oda_id is null or not oyun.ok_mu(o.oyun) then raise exception 'Bu oyunda koltuğun yok.'; end if; k := y.koltuk;
  if not y.acik or o.durum <> 'oyunda' or o.asama <> 'sira' or (o.veri ->> 'h')::int is distinct from p_h or (o.veri ->> 's')::int <> k then return oyun.po_json(o, p.id); end if;
  if o.son_at <= clock_timestamp() then perform oyun.po_ilerle(o); select * into o from oyun.po_oda where id = p_oda; return oyun.po_json(o, p.id); end if;   -- süre tam dolmuş
  if jsonb_typeof(v) <> 'object' then raise exception 'Hamle okunamadı.'; end if; t := case when v ->> 't' ~ '^[0-9]{1,3}$' then (v ->> 't')::int end; o.veri := o.veri || '{"bt":0}';
  if v ? 'g' and v::text !~ '^[]["{}:, 0-9a-z]*$' then raise exception 'Hamle okunamadı.'; end if;
  if p_is in ('cek','yan') then
    if o.veri ->> 'fz' <> 'cek' then raise exception 'Taşını zaten çektin, şimdi bir taş at.'; end if; o := case when p_is = 'cek' then oyun.ok_cek(o, k) else oyun.ok_yan(o, k) end;
  elsif p_is = 'gost' then o := oyun.ok_gosterge(o, k);
  elsif p_is in ('at','bit','ac','isle','geri') then
    if o.veri ->> 'fz' <> 'at' then raise exception 'Önce bir taş çek.'; end if;
    if p_is = 'at' then o := oyun.ok_at(o, k, t, false);
    elsif p_is = 'bit' and o.oyun = 'okey' then o := oyun.ok_bit(o, k, t, v -> 'g');
    elsif p_is = 'ac' and o.oyun = 'okey101' then o := oyun.ok_ac(o, k, v -> 'g', coalesce(v ->> 'c', 'false') = 'true');
    elsif p_is = 'isle' and o.oyun = 'okey101' then o := oyun.ok_isle(o, k, t, case when v ->> 'm' ~ '^[0-9]{1,2}$' then (v ->> 'm')::int end, case when v ->> 'y' ~ '^[0-2]$' then (v ->> 'y')::int end);
    elsif p_is = 'geri' and o.oyun = 'okey101' then o := oyun.ok_geri(o, k); else raise exception 'Bu hamle bu oyunda yok.'; end if;
  else raise exception 'Hamle okunamadı.'; end if;
  update oyun.po_uye set ih = 0, uyur = false, son = clock_timestamp() where oda_id = o.id and koltuk = k;
  perform oyun.po_kaydet(o); o := oyun.po_yokla(o); return oyun.po_json(o, p.id);
end $f$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'ok\_%' loop execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r); end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'ok\_%' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
