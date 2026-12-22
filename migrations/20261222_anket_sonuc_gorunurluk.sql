-- 22.12.2026 (Ercan): parti, baro ve dernek anketlerinde sonucu kimin göreceğini anketi açan seçer.
--   Herkese açık  : ankete dahil herkes görür (oyunu kullanınca; oy hakkı yoksa hemen; anket bitince herkes).
--   Yalnız yönetim: üyeler anket bittikten sonra da göremez; sonucu yalnız kurumun yönetimi görür.
-- Yönetim = parti: Genel Başkan, vekili, genel başkan yardımcıları (il anketinde o ilin başkanı da);
--           baro: baro başkanı; dernek: başkan ve yönetim kurulu.
-- Yüksek Mahkeme aday anketi (tur = 'ym_uye') bu seçime girmez: sonucu bitince herkese açıklanır (sonuc_gizli).

alter table oyun.kurum_anket add column if not exists sonuc_yonetim boolean not null default false;
alter table oyun.dernek_oylama add column if not exists sonuc_yonetim boolean not null default false;

create or replace function oyun.ka_yonetim(a oyun.kurum_anket, u uuid)
returns boolean language sql stable security definer set search_path to '' as $f$
  select coalesce(case a.kurum
    when 'parti' then oyun.gbm_yonetici(u, a.kurum_id)
      or (a.kapsam = 'il' and exists (select 1 from oyun.il_baskanlik i where i.parti_id = a.kurum_id and i.il_id = a.il_id and i.user_id = u and i.aktif))
    when 'baro' then oyun.baro_baskan() = u
    else false end, false)
$f$;

-- Sonucu bu kişi şu an görebilir mi? (p_oy: oyunu kullandı mı)
create or replace function oyun.ka_sonuc_gorur(a oyun.kurum_anket, u uuid, p_oy boolean, t timestamptz)
returns boolean language sql stable security definer set search_path to '' as $f$
  select coalesce(case when a.sonuc_yonetim then oyun.ka_yonetim(a, u)
    else a.bit <= t or (not a.sonuc_gizli and (p_oy or a.acan = u or oyun.ka_secmen_engel(a, u) is not null)) end, false)
$f$;

create or replace function oyun.dernek_oylama_gorur(p_yonetim boolean, p_kapsam text, p_zaman timestamptz, p_bit timestamptz, p_rol text, p_oy boolean, p_katilim timestamptz, t timestamptz)
returns boolean language sql immutable set search_path to '' as $f$
  select coalesce(case when p_yonetim then p_rol in ('baskan', 'yonetim')
    else p_oy or p_bit <= t or (p_kapsam = 'uye' and p_katilim > p_zaman) end, false)
$f$;

do $yama$
declare d text; r record; i int;
begin
  -- Yeni parametreli sürüm kurulur; eski 5 parametreli kalırsa çağrı belirsizleşir.
  if to_regprocedure('public.dernek_oylama_ac(bigint,text,text,text[],integer)') is not null then
    d := pg_get_functiondef('public.dernek_oylama_ac(bigint,text,text,text[],integer)'::regprocedure);
    foreach i in array array[1,2,3,4] loop
      if strpos(d, (array['p_saat integer DEFAULT 24)', 'secenekler, bit, acan, zaman) values', 'p_saat), p.id, t);', $a$oyunu kullan.', d.ad, v_soru, d.ad)$a$])[i]) = 0 then
        raise exception 'anket_sonuc_gorunurluk: dernek_oylama_ac içinde % numaralı parça bulunamadı', i; end if;
    end loop;
    d := replace(d, 'p_saat integer DEFAULT 24)', 'p_saat integer DEFAULT 24, p_gizli boolean DEFAULT false)');
    d := replace(d, 'secenekler, bit, acan, zaman) values', 'secenekler, bit, acan, zaman, sonuc_yonetim) values');
    d := replace(d, 'p_saat), p.id, t);', 'p_saat), p.id, t, coalesce(p_gizli, false));');
    d := replace(d, $a$oyunu kullan.', d.ad, v_soru, d.ad)$a$, $a$oyunu kullan.', d.ad, v_soru, d.ad) || case when p_gizli then ' Sonucu yalnız dernek yönetimi görür.' else '' end$a$);
    drop function public.dernek_oylama_ac(bigint, text, text, text[], integer);
    execute d;
  end if;

  for r in select * from (values
    ('oyun.ka_json(oyun.kurum_anket,uuid,timestamptz)', array[
      $a$'gizli', a.sonuc_gizli,$a$, $a$'gizli', a.sonuc_gizli, 'sonuc_kapali', a.sonuc_yonetim,$a$,
      $a$'sayim', case when a.bit <= t or (not a.sonuc_gizli and (o.secenek is not null or a.acan = u)) then$a$,
      $a$'sayim', case when oyun.ka_sonuc_gorur(a, u, o.secenek is not null, t) then$a$,
      $a$'sonuc', a.sonuc)$a$, $a$'sonuc', case when not a.sonuc_yonetim or oyun.ka_yonetim(a, u) then a.sonuc end)$a$]),
    ('public.kurum_anket_ac(text,text,text,text[],integer,text,boolean,integer)', array[
      'secenekler, sonuc_gizli, bit,', 'secenekler, sonuc_yonetim, bit,',
      $a$coalesce(oyun.gorunen_ad(p.id), ''), v_soru, p_saat);$a$,
      $a$coalesce(oyun.gorunen_ad(p.id), ''), v_soru, p_saat)
             || case when p_gizli then ' Sonucu yalnız yönetim görür.' else '' end;$a$]),
    ('public.kurum_anket_merkez()', array[
      $a$'sayim', case when o.secenek is not null or x.bit <= t then$a$,
      $a$'sonuc_kapali', x.sonuc_yonetim, 'sayim', case when oyun.dernek_oylama_gorur(x.sonuc_yonetim, x.kapsam, x.zaman, x.bit, m.rol, o.secenek is not null, m.katilim, t) then$a$]),
    ('public.dernek_merkez(bigint)', array[
      $a$'sonuc', case when o.secenek is not null or t >= x.bit then$a$,
      $a$'sonuc_kapali', x.sonuc_yonetim, 'sonuc', case when oyun.dernek_oylama_gorur(x.sonuc_yonetim, x.kapsam, x.zaman, x.bit, v_rol, o.secenek is not null,
              (select mk.katilim from oyun.dernek_uyeler mk where mk.dernek_id = d.id and mk.user_id = u), t) then$a$]),
    ('oyun.kurum_anket_tick()', array[
      $a$perform oyun.bildir(a.acan, v_metin || ' Ayrıntı: Menü › Anketler › Sonuçlananlar.', t);$a$,
      $a$if not a.sonuc_yonetim or oyun.ka_yonetim(a, a.acan) then
        perform oyun.bildir(a.acan, v_metin || ' Ayrıntı: Menü › Anketler › Sonuçlananlar.', t);
      end if;$a$])
  ) v(fn, c) loop
    d := pg_get_functiondef(r.fn::regprocedure);
    if d ~ '(sonuc_yonetim|dernek_oylama_gorur)' then continue; end if;
    for i in 1..array_length(r.c, 1) / 2 loop
      if strpos(d, r.c[2*i-1]) = 0 then raise exception 'anket_sonuc_gorunurluk: % içinde % bulunamadı', r.fn, r.c[2*i-1]; end if;
      d := replace(d, r.c[2*i-1], r.c[2*i]);
    end loop;
    execute d;
  end loop;
end $yama$;

do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('ka_yonetim', 'ka_sonuc_gorur', 'dernek_oylama_gorur'))
               or (n.nspname = 'public' and p.proname = 'dernek_oylama_ac') loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;

notify pgrst, 'reload schema';
