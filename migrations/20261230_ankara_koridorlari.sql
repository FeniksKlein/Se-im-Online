-- 30.12.2026 · ANKARA KORİDORLARI: devamını oyuncuların oyladığı haftalık dizi (Ercan: "Ankara koridorları da öyle", "İkisini de yap")
-- Ekran: www/ankara_koridorlari.js (window.DIZI). Görseller docs/dizi/ (çizim: gelistirici/dizi/). BÖLÜM METİNLERİ BURADA DEĞİL: depo herkese açık, izleyen önceden okumasın. Bölümler yalnız canlıda oyun.dz_bolum'dadır.
-- KALICI KURALLAR
--  1) Pazar 21.00'de yeni bölüm, çarşamba 22.00'ye kadar oylama. Kazanan seçenek bir sonraki bölümün yönü olur. Oyuncu başına bir oy, değiştirilemez. ÖDÜL VE PARA YOK.
--  2) Yayın saatinden önce bölümün metni hiçbir çağrıyla verilmez (kurucu hariç). Yüzdeler oy verince ya da oylama bitince görünür.
--  3) Dizide gerçek kişi, parti ve oyuncu adı geçmez. Yeni karakter adı, yayından önce oyuncu listesinde aranır. Her bölümü yayından önce Ercan onaylar.
--  4) Yeni bölüm: dz_bolum'a satır eklenir (onay=false); Ercan onaylayınca onay=true. Onaysız bölüm hiçbir yerde görünmez. Sıradaki bölüm yoksa ekranda "hazırlanıyor" yazar.
--  Sahne biçimi: [{"a":arka plan,"k":kişi,"s":konuşan,"m":metin,"kart":{"b":başlık,"s":[[sol,sağ]…],"i":alt satır},"t":true (titreme)}]  · a ve k: docs/dizi/<ad>.webp
-- Açma/kapama: update oyun.dz_ayar set acik = true|false;
create table if not exists oyun.dz_ayar (id boolean primary key default true check (id), acik boolean not null default false, toplam int not null default 8);
insert into oyun.dz_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.dz_bolum (
  no int primary key check (no > 0), ad text not null, ozet text not null default '', yayin timestamptz not null, oy_bit timestamptz, sahne jsonb not null check (jsonb_typeof(sahne) = 'array'), soru text, secenek jsonb check (secenek is null or jsonb_typeof(secenek) = 'array'),
  onay boolean not null default false, duyuru boolean not null default false, kazanan int, sayim int[], check (oy_bit is null or oy_bit > yayin)
);
create table if not exists oyun.dz_oy (bolum int not null references oyun.dz_bolum(no) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, secim smallint not null check (secim >= 0), zaman timestamptz not null default now(), primary key (bolum, user_id));
create index if not exists dz_oy_say on oyun.dz_oy(bolum, secim);
create index if not exists dz_oy_kisi on oyun.dz_oy(user_id);
create table if not exists oyun.dz_izle (bolum int not null references oyun.dz_bolum(no) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, bitirdi boolean not null default false, zaman timestamptz not null default now(), primary key (bolum, user_id));
create index if not exists dz_izle_kisi on oyun.dz_izle(user_id);

create or replace function oyun.dz_oyuncu() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin
  if not coalesce((select acik from oyun.dz_ayar where id), false) and not exists (select 1 from oyun.kht_deneme where user_id = p.id) then raise exception 'Ankara Koridorları şu an kapalı.'; end if; return p; end $f$;
create or replace function oyun.dz_say(b oyun.dz_bolum) returns int[] language sql stable set search_path = '' as $f$
  select coalesce(b.sayim, array(select count(o.secim)::int from generate_series(0, coalesce(jsonb_array_length(b.secenek), 0) - 1) g(i) left join oyun.dz_oy o on o.bolum = b.no and o.secim = g.i group by g.i order by g.i)) $f$;
create or replace function oyun.dz_json(b oyun.dz_bolum, u uuid) returns jsonb language plpgsql stable set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); v_oy int := (select secim from oyun.dz_oy where bolum = b.no and user_id = u); g boolean; k int; ad jsonb;
begin
  g := v_oy is not null or (b.oy_bit is not null and b.oy_bit <= t); k := case when b.oy_bit <= t then b.kazanan end;
  select jsonb_agg(jsonb_build_object('ad', x ->> 'ad', 'alt', x ->> 'alt', 'son', case when (o - 1) = coalesce(k, v_oy) then x ->> 'son' end) order by o) into ad from jsonb_array_elements(b.secenek) with ordinality z(x, o);
  return jsonb_build_object('no', b.no, 'ad', b.ad, 'ozet', b.ozet, 'yayin', b.yayin, 'acik', b.yayin <= t, 'izledim', exists (select 1 from oyun.dz_izle where bolum = b.no and user_id = u and bitirdi))
    || case when b.yayin <= t then jsonb_build_object('soru', b.soru, 'oy_bit', b.oy_bit, 'secenek', ad, 'oyum', v_oy, 'sayim', case when g then to_jsonb(oyun.dz_say(b)) end, 'kazanan', k) else '{}' end;
end $f$;
create or replace function public.dizi_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dz_oyuncu(); begin
  return jsonb_build_object('simdi', oyun.simdi(), 'toplam', (select toplam from oyun.dz_ayar where id), 'kurucu', coalesce(p.yonetici, false), 'bolumler', coalesce((select jsonb_agg(oyun.dz_json(b, p.id) order by b.no) from oyun.dz_bolum b where b.onay), '[]')); end $f$;
create or replace function public.dizi_bolum(p_no int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dz_oyuncu(); b oyun.dz_bolum; begin
  select * into b from oyun.dz_bolum where no = p_no and (onay or p.yonetici); if b.no is null then raise exception 'Bölüm bulunamadı.'; end if;
  if b.yayin > oyun.simdi() and not coalesce(p.yonetici, false) then raise exception 'Bu bölüm henüz yayınlanmadı.'; end if;
  if b.yayin <= oyun.simdi() then insert into oyun.dz_izle(bolum, user_id) values (b.no, p.id) on conflict do nothing; end if;
  return oyun.dz_json(b, p.id) || jsonb_build_object('sahne', b.sahne); end $f$;
create or replace function public.dizi_bitti(p_no int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dz_oyuncu(); begin update oyun.dz_izle set bitirdi = true where bolum = p_no and user_id = p.id and not bitirdi; end $f$;
create or replace function public.dizi_oy(p_no int, p_secim int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dz_oyuncu(); b oyun.dz_bolum; t timestamptz := oyun.simdi(); begin
  select * into b from oyun.dz_bolum where no = p_no and onay and yayin <= t for share; if b.no is null then raise exception 'Bölüm bulunamadı.'; end if;
  if b.secenek is null or b.oy_bit is null then raise exception 'Bu bölümde oylama yok.'; end if; if b.oy_bit <= t or b.sayim is not null then raise exception 'Bu bölümün oylaması bitti.'; end if;
  if p_secim is null or p_secim < 0 or p_secim >= jsonb_array_length(b.secenek) then raise exception 'Seçenek bulunamadı.'; end if;
  insert into oyun.dz_oy(bolum, user_id, secim) values (p_no, p.id, p_secim) on conflict do nothing; if not found then raise exception 'Bu bölümde oyunu kullandın.'; end if;
  insert into oyun.dz_izle(bolum, user_id, bitirdi) values (p_no, p.id, true) on conflict (bolum, user_id) do update set bitirdi = true;
  return oyun.dz_json(b, p.id); end $f$;
-- Yayın saati gelince herkese tek telefon bildirimi; oylama bitince sayım ve ilan
create or replace function oyun.dz_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare b oyun.dz_bolum; t timestamptz := oyun.simdi(); s int[]; k int; n int;
begin
  if not coalesce((select acik from oyun.dz_ayar where id), false) or not pg_try_advisory_xact_lock(hashtext('dz_tick')) then return; end if;
  for b in select * from oyun.dz_bolum where onay and not duyuru and yayin <= t order by no for update loop
    update oyun.dz_bolum set duyuru = true where no = b.no; if b.yayin < t - interval '2 hours' then continue; end if;
    perform oyun.olay('duyuru', format('Ankara Koridorları''nın %s. bölümü yayında: %s. Medya ve Kültür bölümünden izle, devamını oyla.', b.no, b.ad), null, null, t);
    if oyun.push_acik() then insert into oyun.push_kuyruk(konu, tur, baslik, govde, veri) values ('duyuru', 'oyun', 'Ankara Koridorları: ' || b.no || '. bölüm yayında', b.ad || '. İzle, devamına sen karar ver.', '{"ekran":"dizi"}'); end if;
  end loop;
  for b in select * from oyun.dz_bolum where onay and sayim is null and secenek is not null and oy_bit <= t order by no for update loop
    s := oyun.dz_say(b); n := (select coalesce(sum(x), 0) from unnest(s) x); k := case when n > 0 then array_position(s, (select max(x) from unnest(s) x)) - 1 end;   -- eşitlikte önce yazılan seçenek
    update oyun.dz_bolum set sayim = s, kazanan = k where no = b.no;
    if n > 0 then perform oyun.olay('duyuru', format('Ankara Koridorları''nda %s oyuncu oy verdi, kararı "%s" oldu.', n, b.secenek -> k ->> 'ad'), null, null, t); end if;
    perform oyun.sy_yonetici_bildir(format('Ankara Koridorları %s. bölüm oylaması bitti (%s oy). Yeni bölüm pazar 21.00''e kadar yazılıp onaylanmalı.', b.no, n));
  end loop;
end $f$;
do $g$ declare r text; f regprocedure; begin
  foreach r in array array['dz_ayar','dz_bolum','dz_oy','dz_izle'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'dizi\_%' loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'dz\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('ankara_koridorlari', 'select oyun.dz_tick()', 1, 0, 154, true) on conflict (adim) do nothing; end if;
end $g$;
