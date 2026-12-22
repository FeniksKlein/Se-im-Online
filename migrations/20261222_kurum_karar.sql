-- 22.12.2026 · KURUM KARARI: anket sonucu "Uygula / Uygulama" + avukatlık taban ücreti
-- Ercan: "tüm kurumlarda anket sonuçlanınca o kurumun başkanına anket sonucunu uygula / uygulama seçeneği gelsin; uygula derse yayına girsin.
--         Ama bir alt limit olsun böyle şeylerde, çok da düşük ücretler olmasın."
-- zz_20261222_makam_gorev_anket.sql ve zz_20261222_kriz_masasi.sql'den SONRA gelmeli. Tekrar çalıştırılabilir.

create table if not exists oyun.kurum_karar_ayar (
  id boolean primary key default true check (id),
  taban_en_az numeric not null default 10000,   -- avukatlık taban ücreti bunun altına inemez
  taban_en_cok numeric not null default 50000,  -- dava açmayı imkânsız kılan bir taban konamasın
  karar_gun integer not null default 7
);
insert into oyun.kurum_karar_ayar(id) values (true) on conflict do nothing;

create table if not exists oyun.kurum_karar (
  id bigint generated always as identity primary key,
  kaynak text not null check (kaynak in ('kurum', 'dernek')),  -- kurum: kurum_anket, dernek: dernek_oylama
  anket_id bigint not null,
  kurum text not null check (kurum in ('parti', 'baro', 'dernek')),
  kurum_id bigint not null,
  kapsam text not null,
  il_id smallint,
  soru text not null,
  uygula boolean not null,
  secenek smallint,
  secenek_metin text,
  etki text,
  deger numeric,
  veren uuid,
  veren_unvan text,
  zaman timestamptz not null,
  iptal boolean not null default false,          -- anketi moderatör kaldırırsa karar da düşer
  unique (kaynak, anket_id)
);
create index if not exists kurum_karar_kurum_ix on oyun.kurum_karar(kurum, kurum_id, zaman desc);
create index if not exists kurum_karar_etki_ix on oyun.kurum_karar(etki, zaman desc) where etki is not null and uygula and not iptal;
alter table oyun.kurum_karar enable row level security;
alter table oyun.kurum_karar_ayar enable row level security;
revoke all on oyun.kurum_karar, oyun.kurum_karar_ayar from public, anon, authenticated;

alter table oyun.kurum_anket add column if not exists etki text;
alter table oyun.kurum_anket add column if not exists karar_haber boolean not null default false;
alter table oyun.dernek_oylama add column if not exists karar_haber boolean not null default false;

-- Yürürlükteki avukatlık taban ücreti (yoksa 0). En son uygulanan karar geçerlidir.
create or replace function oyun.avukat_taban() returns numeric language sql stable security definer set search_path to '' as $$
  select coalesce((select least(greatest(k.deger, a.taban_en_az), a.taban_en_cok)
                     from oyun.kurum_karar k cross join oyun.kurum_karar_ayar a
                    where k.etki = 'avukat_taban' and k.uygula and not k.iptal order by k.zaman desc, k.id desc limit 1), 0)
$$;

create or replace function oyun.avukat_taban_tg() returns trigger language plpgsql security definer set search_path to '' as $$
declare v numeric;
begin
  -- Baro görevlendirmesi, bakanlık avukatı ve danışmanlık sözleşmesi doğrudan 'kabul' yazar: taban onlara uygulanmaz.
  if tg_op = 'INSERT' and new.durum is distinct from 'bekliyor' then return new; end if;
  if tg_op = 'UPDATE' and tg_table_name <> 'avukat_pazarlik' and new.tutar is not distinct from old.tutar then return new; end if;
  v := oyun.avukat_taban();
  if v > 0 and coalesce(new.tutar, 0) < v then
    raise exception 'Baro kararıyla avukatlık ücreti en az % ₺ olabilir. Ödeme gücü olmayanlar Baro''dan adli yardım isteyebilir.', oyun.tl(v);
  end if;
  return new;
end $$;
drop trigger if exists avukat_taban_kontrol on oyun.avukat_teklifleri;
create trigger avukat_taban_kontrol before insert or update of tutar on oyun.avukat_teklifleri for each row execute function oyun.avukat_taban_tg();
drop trigger if exists avukat_taban_kontrol on oyun.avukat_pazarlik;
create trigger avukat_taban_kontrol before insert or update of tutar on oyun.avukat_pazarlik for each row execute function oyun.avukat_taban_tg();
drop trigger if exists avukat_taban_kontrol on oyun.hukuk_is_teklifleri;
create trigger avukat_taban_kontrol before insert or update of tutar on oyun.hukuk_is_teklifleri for each row execute function oyun.avukat_taban_tg();

create or replace function oyun.kurum_karar_iptal_tg() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  update oyun.kurum_karar set iptal = true where kaynak = tg_argv[0] and anket_id = new.id;
  return new;
end $$;
drop trigger if exists kurum_karar_iptal on oyun.kurum_anket;
create trigger kurum_karar_iptal after update of kaldirildi on oyun.kurum_anket for each row when (new.kaldirildi and not old.kaldirildi) execute function oyun.kurum_karar_iptal_tg('kurum');
drop trigger if exists kurum_karar_iptal on oyun.dernek_oylama;
create trigger kurum_karar_iptal after update of kaldirildi on oyun.dernek_oylama for each row when (new.kaldirildi and not old.kaldirildi) execute function oyun.kurum_karar_iptal_tg('dernek');

-- Kararı kim verir: parti → genel başkan (ya da vekili), il anketinde o ilin başkanı da; baro → baro başkanı; dernek → dernek başkanı.
create or replace function oyun.kk_baskan_mi(p_kurum text, p_kurum_id bigint, p_kapsam text, p_il smallint, u uuid) returns boolean
language sql stable security definer set search_path to '' as $$
  select coalesce(case p_kurum
    when 'parti' then exists (select 1 from oyun.partiler pa where pa.id = p_kurum_id and not pa.kapali and (pa.gb = u or pa.gb_vekil = u))
      or (p_kapsam = 'il' and exists (select 1 from oyun.il_baskanlik i where i.parti_id = p_kurum_id and i.il_id = p_il and i.user_id = u and i.aktif))
    when 'baro' then oyun.baro_baskan() = u
    when 'dernek' then exists (select 1 from oyun.dernekler d where d.id = p_kurum_id and not d.kapali and d.baskan = u)
    end, false)
$$;

-- Kararın / anketin ilgilileri: bildirim bunlara gider, karar listesini bunlar görür.
create or replace function oyun.kk_ilgili(p_kurum text, p_kurum_id bigint, p_kapsam text, p_il smallint, u uuid default null) returns setof uuid
language sql stable security definer set search_path to '' as $$
  select pr.id from oyun.profiller pr where p_kurum = 'parti' and pr.parti_id = p_kurum_id and not pr.yasakli and (u is null or pr.id = u)
     and (p_kapsam = 'uye' or oyun.gbm_yonetici(pr.id, p_kurum_id) or (p_kapsam = 'il' and pr.il_id = p_il)
          or (p_kapsam = 'yonetim' and exists (select 1 from oyun.il_baskanlik i where i.parti_id = p_kurum_id and i.user_id = pr.id and i.aktif)))
  union all
  select b.user_id from oyun.baro_uyeleri b join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli
   where p_kurum = 'baro' and b.durum = 'aktif' and (u is null or b.user_id = u)
  union all
  select m.user_id from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli
   where p_kurum = 'dernek' and m.dernek_id = p_kurum_id and (u is null or m.user_id = u) and (p_kapsam = 'uye' or m.rol in ('baskan', 'yonetim'))
$$;

create or replace function oyun.kk_ad(p_kurum text, p_kurum_id bigint) returns text language sql stable security definer set search_path to '' as $$
  select case p_kurum when 'parti' then (select kisa from oyun.partiler where id = p_kurum_id)
    when 'baro' then (select ad from oyun.baro where id = 1) else (select ad from oyun.dernekler where id = p_kurum_id) end
$$;

-- Bitmiş, karar bekleyen anketler (son karar_gun gün; en az bir oy; aday anketi hariç). u verilirse yalnız onun karar verebilecekleri.
create or replace function oyun.kk_bekleyen(t timestamptz, u uuid default null)
returns table(kaynak text, anket_id bigint, kurum text, kurum_id bigint, kapsam text, il_id smallint, soru text, secenekler text[], bitis timestamptz, son timestamptz, etki text, sayim int[], toplam int, haber boolean)
language sql stable security definer set search_path to '' as $$
  with a as (
    select 'kurum'::text kaynak, x.id, x.kurum, x.kurum_id, x.kapsam, x.il_id, x.soru, x.secenekler, x.bit bitis, x.etki, x.karar_haber
      from oyun.kurum_anket x where x.tur = 'gorus' and not x.kaldirildi and x.bit <= t and x.bit > t - make_interval(days => (select karar_gun from oyun.kurum_karar_ayar))
    union all
    select 'dernek', x.id, 'dernek', x.dernek_id, x.kapsam, null, x.soru, x.secenekler, x.bit, null, x.karar_haber
      from oyun.dernek_oylama x where not x.kaldirildi and x.bit <= t and x.bit > t - make_interval(days => (select karar_gun from oyun.kurum_karar_ayar)))
  select a.kaynak, a.id, a.kurum, a.kurum_id, a.kapsam, a.il_id::smallint, a.soru, a.secenekler, a.bitis,
         a.bitis + make_interval(days => (select karar_gun from oyun.kurum_karar_ayar)), a.etki, s.sayim, s.toplam, a.karar_haber
    from a cross join lateral (
      select array_agg(c.n order by c.i) sayim, sum(c.n)::int toplam from (
        select g.i, (case when a.kaynak = 'kurum' then (select count(*) from oyun.kurum_anket_oy v where v.anket_id = a.id and v.secenek = g.i)
                     else (select count(*) from oyun.dernek_oylama_oy v where v.oylama_id = a.id and v.secenek = g.i) end)::int n
          from generate_series(1, cardinality(a.secenekler)) g(i)) c) s
   where s.toplam > 0 and not exists (select 1 from oyun.kurum_karar k where k.kaynak = a.kaynak and k.anket_id = a.id)
     and (u is null or oyun.kk_baskan_mi(a.kurum, a.kurum_id, a.kapsam, a.il_id::smallint, u))
$$;

create or replace function public.kurum_karar_merkez() returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); ay oyun.kurum_karar_ayar;
begin
  select * into ay from oyun.kurum_karar_ayar where id;
  return jsonb_build_object('simdi', t,
    'taban', jsonb_build_object('tutar', oyun.avukat_taban(), 'en_az', ay.taban_en_az, 'en_cok', ay.taban_en_cok,
      'baskan', oyun.baro_uyesi(p.id) and oyun.baro_baskan() is not distinct from p.id),
    'bekleyen', coalesce((select jsonb_agg(jsonb_build_object('kaynak', b.kaynak, 'id', b.anket_id, 'kurum', b.kurum, 'kurum_ad', oyun.kk_ad(b.kurum, b.kurum_id),
        'soru', b.soru, 'secenekler', to_jsonb(b.secenekler), 'sayim', to_jsonb(b.sayim), 'toplam', b.toplam, 'son', b.son, 'etki', b.etki) order by b.bitis)
      from oyun.kk_bekleyen(t, p.id) b), '[]'::jsonb),
    'kararlar', coalesce((select jsonb_agg(z.j order by z.zaman desc) from (
      select k.zaman, jsonb_build_object('id', k.id, 'kurum', k.kurum, 'kurum_ad', oyun.kk_ad(k.kurum, k.kurum_id), 'soru', k.soru, 'uygula', k.uygula,
          'secenek', k.secenek_metin, 'etki', k.etki, 'veren', oyun.gorunen_ad(k.veren), 'unvan', k.veren_unvan, 'zaman', k.zaman) j
        from oyun.kurum_karar k
       where not k.iptal and k.zaman > t - interval '60 days'
         and ((k.kurum = 'parti' and k.kurum_id = p.parti_id) or k.kurum = 'baro'
              or (k.kurum = 'dernek' and k.kurum_id in (select m.dernek_id from oyun.dernek_uyeler m where m.user_id = p.id)))
         and exists (select 1 from oyun.kk_ilgili(k.kurum, k.kurum_id, k.kapsam, k.il_id, p.id))
       order by k.zaman desc limit 20) z), '[]'::jsonb));
end $$;

create or replace function public.avukat_taban_ucret() returns jsonb language sql stable security definer set search_path to '' as $$
  select jsonb_build_object('tutar', oyun.avukat_taban())
$$;

create or replace function public.kurum_karar_ver(p_kaynak text, p_id bigint, p_uygula boolean, p_secenek integer default null) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b record; ay oyun.kurum_karar_ayar; v_enc int; v_kaz int[]; v_sec int; v_deger numeric;
        v_unvan text; v_ad text; v_metin text; v_bas text;
begin
  if p_uygula is null then raise exception 'Uygula ya da uygulama seçeneğini belirt.'; end if;
  perform pg_advisory_xact_lock(hashtext('kurum_karar:' || coalesce(p_kaynak, '')), hashtext(p_id::text));
  select * into b from oyun.kk_bekleyen(t) x where x.kaynak = p_kaynak and x.anket_id = p_id;
  if b.anket_id is null then raise exception 'Karar bekleyen böyle bir anket yok (karar verilmiş, süresi geçmiş ya da kaldırılmış olabilir).'; end if;
  if not oyun.kk_baskan_mi(b.kurum, b.kurum_id, b.kapsam, b.il_id, p.id) then raise exception 'Anket sonucuna yalnız kurumun başkanı karar verebilir.'; end if;
  select * into ay from oyun.kurum_karar_ayar where id;
  if p_uygula then
    v_enc := (select max(x) from unnest(b.sayim) x);
    select array_agg(g.i order by g.i) into v_kaz from generate_series(1, cardinality(b.sayim)) g(i) where b.sayim[g.i] = v_enc;
    if cardinality(v_kaz) = 1 then
      v_sec := v_kaz[1];
      if p_secenek is not null and p_secenek <> v_sec then raise exception 'Yalnız en çok oyu alan seçenek uygulanabilir.'; end if;
    else
      if p_secenek is null or not (p_secenek = any(v_kaz)) then raise exception 'Sonuç eşit çıktı. Eşit oy alan seçeneklerden birini seç.'; end if;
      v_sec := p_secenek;
    end if;
    if b.etki = 'avukat_taban' then
      v_deger := nullif(regexp_replace(b.secenekler[v_sec], '[^0-9]', '', 'g'), '')::numeric;
      if v_deger is null or v_deger < ay.taban_en_az or v_deger > ay.taban_en_cok then
        raise exception 'Avukatlık taban ücreti % ₺ ile % ₺ arasında olabilir.', oyun.tl(ay.taban_en_az), oyun.tl(ay.taban_en_cok); end if;
    end if;
  end if;
  v_ad := oyun.kk_ad(b.kurum, b.kurum_id);
  v_unvan := case b.kurum when 'baro' then v_ad || ' Başkanı' when 'dernek' then 'Dernek Başkanı'
    else case when exists (select 1 from oyun.partiler pa where pa.id = b.kurum_id and pa.gb = p.id) then v_ad || ' Genel Başkanı'
              when exists (select 1 from oyun.partiler pa where pa.id = b.kurum_id and pa.gb_vekil = p.id) then v_ad || ' Genel Başkan Vekili'
              else v_ad || ' ' || (select i.ad from oyun.iller i where i.id = b.il_id) || ' İl Başkanı' end end;
  insert into oyun.kurum_karar(kaynak, anket_id, kurum, kurum_id, kapsam, il_id, soru, uygula, secenek, secenek_metin, etki, deger, veren, veren_unvan, zaman)
  values (b.kaynak, b.anket_id, b.kurum, b.kurum_id, b.kapsam, b.il_id, b.soru, p_uygula, v_sec, b.secenekler[v_sec], b.etki, v_deger, p.id, v_unvan, t);

  v_bas := format('%s %s', v_unvan, coalesce(oyun.gorunen_ad(p.id), ''));
  v_metin := case when not p_uygula then format('%s, anket sonucunu uygulamama kararı aldı: “%s”.', v_bas, b.soru)
    when b.etki = 'avukat_taban' then format('%s anket sonucunu uygulamaya koydu: avukatlık teklifleri artık en az %s ₺ olacak. Baro görevlendirmeleri ve daha önce verilmiş teklifler etkilenmez.', v_bas, oyun.tl(v_deger))
    else format('%s anket sonucunu uygulamaya koydu. “%s” Karar: %s.', v_bas, b.soru, b.secenekler[v_sec]) end || ' Menü › Anketler › Kurum kararları.';
  insert into oyun.bildirimler(user_id, zaman, metin)
    select distinct x, t, v_metin from oyun.kk_ilgili(b.kurum, b.kurum_id, b.kapsam, b.il_id) x where x <> p.id;
  if p_uygula and b.etki = 'avukat_taban' then
    perform oyun.olay('adliye', format('Türkiye Barosu avukatlık taban ücretini belirledi: yeni avukatlık teklifleri en az %s ₺ olacak.', oyun.tl(v_deger)), null, null, t);
  end if;
  return public.kurum_karar_merkez();
end $$;

-- Baro başkanı: taban ücret anketi. Seçenekler tutardır ve alt/üst sınırın dışına çıkamaz; sonuç uygulanırsa kural kendiliğinden işler.
create or replace function public.baro_taban_anket_ac(p_tutarlar numeric[], p_saat integer default 48, p_aciklama text default null) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); ay oyun.kurum_karar_ayar; v numeric[]; v_id bigint;
begin
  if not oyun.baro_uyesi(p.id) or oyun.baro_baskan() is distinct from p.id then raise exception 'Taban ücret anketini yalnız baro başkanı açabilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('baro_taban_anket'));
  select * into ay from oyun.kurum_karar_ayar where id;
  select array_agg(distinct x order by x) into v from unnest(p_tutarlar) x where x is not null;
  if coalesce(cardinality(v), 0) < 2 or cardinality(v) > 6 then raise exception '2 ile 6 arasında farklı tutar yaz.'; end if;
  if exists (select 1 from unnest(v) x where x < ay.taban_en_az or x > ay.taban_en_cok or x <> trunc(x)) then
    raise exception 'Tutarlar % ₺ ile % ₺ arasında, kuruşsuz olmalı.', oyun.tl(ay.taban_en_az), oyun.tl(ay.taban_en_cok); end if;
  if exists (select 1 from oyun.kurum_anket a where a.etki = 'avukat_taban' and not a.kaldirildi and a.bit > t) then raise exception 'Zaten süren bir taban ücret anketi var.'; end if;
  perform public.kurum_anket_ac('baro', 'uye', 'Avukatlık teklifinde taban ücret ne olmalı?', (select array_agg(oyun.tl(x) || ' ₺' order by x) from unnest(v) x), p_saat, p_aciklama, false, null);
  select max(a.id) into v_id from oyun.kurum_anket a where a.kurum = 'baro' and a.acan = p.id and a.zaman = t;
  update oyun.kurum_anket set etki = 'avukat_taban' where id = v_id;
  return public.kurum_anket_merkez();
end $$;

-- Biten anketi başkana haber verir (bir kez).
create or replace function oyun.kurum_karar_tick() returns integer language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); b record; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.kurum_karar_tick')) then return 0; end if;
  for b in select * from oyun.kk_bekleyen(t) x where not x.haber order by x.bitis limit 25 loop
    if b.kaynak = 'kurum' then update oyun.kurum_anket set karar_haber = true where id = b.anket_id;
    else update oyun.dernek_oylama set karar_haber = true where id = b.anket_id; end if;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select z.u, t, format('%s anketi sonuçlandı, kararın bekleniyor: “%s”. Menü › Anketler''den sonucun uygulanıp uygulanmayacağını seç. Son gün: %s.',
               oyun.kk_ad(b.kurum, b.kurum_id), b.soru, to_char(b.son at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
        from (select pa.gb u from oyun.partiler pa where b.kurum = 'parti' and pa.id = b.kurum_id
              union select i.user_id from oyun.il_baskanlik i where b.kurum = 'parti' and b.kapsam = 'il' and i.parti_id = b.kurum_id and i.il_id = b.il_id and i.aktif
              union select oyun.baro_baskan() where b.kurum = 'baro'
              union select d.baskan from oyun.dernekler d where b.kurum = 'dernek' and d.id = b.kurum_id) z where z.u is not null;
    n := n + 1;
  end loop;
  return n;
end $$;
insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select 'kurum_karar', 142, true, 'select oyun.kurum_karar_tick()', 3, 5
where not exists (select 1 from oyun.zamanlayici_adim where adim = 'kurum_karar');

do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('avukat_taban', 'avukat_taban_tg', 'kurum_karar_iptal_tg', 'kk_baskan_mi', 'kk_ilgili', 'kk_ad', 'kk_bekleyen', 'kurum_karar_tick'))
               or (n.nspname = 'public' and p.proname in ('kurum_karar_merkez', 'kurum_karar_ver', 'baro_taban_anket_ac', 'avukat_taban_ucret')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;
