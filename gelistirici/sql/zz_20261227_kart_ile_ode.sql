-- HAZIRLIK (Ercan onayı bekliyor) · Kredi kartını işe yarar yapma: kartla ödeme, 3 taksit, %1 puan, düzenli ödeyene limit artışı
-- Kartla ödenebilenler: dava harcı, baro giriş, Mülki İdare Akademisi kaydı, gazete aboneliği, ek propaganda hakkı.
-- Yatırım, sermaye, bağış, havale ve kredi ödemesi BİLEREK dışarıda (kart nakde çevrilemesin).
-- Asıl işlevlere dokunulmaz: tutar önce geri alınan bir denemeyle ölçülür, banka o tutarı cüzdana koyar, asıl işlev çalışır,
-- cüzdan başladığı yere dönmezse işlem bütünüyle iptal olur.
alter table oyun.kredi_kartlari add column if not exists puan numeric not null default 0;
alter table oyun.kredi_kartlari add column if not exists son_limit_artis timestamptz;
create table if not exists oyun.kart_taksit(
  id bigint generated always as identity primary key, kart_id bigint not null references oyun.kredi_kartlari(id) on delete cascade,
  tutar numeric not null check (tutar > 0), adet int not null check (adet between 2 and 12), ilk_kesim timestamptz not null,
  aciklama text, zaman timestamptz not null default now());
create index if not exists kart_taksit_kart on oyun.kart_taksit(kart_id);
alter table oyun.kart_taksit enable row level security;
revoke all on oyun.kart_taksit from public, anon, authenticated;
insert into oyun.uygulama_ayar(anahtar, deger) values ('kart_ile_ode', 'true'::jsonb) on conflict (anahtar) do nothing;

-- p_an tarihli ekstrede henüz sırası gelmemiş taksitlerin toplamı.
create or replace function oyun.kart_taksit_ertelenen(p_kart bigint, p_an timestamptz) returns numeric
 language sql stable set search_path to '' as $f$
  select coalesce(sum(round(x.tutar * (x.adet - least(x.adet, greatest(0, 1 + floor(extract(epoch from p_an - x.ilk_kesim) / 604800))))::numeric / x.adet, 2)), 0)
    from oyun.kart_taksit x where x.kart_id = p_kart
$f$;

create or replace function oyun.kart_islem_calistir(p_islem text, a jsonb) returns jsonb
 language plpgsql set search_path to '' as $f$
begin
  if p_islem = 'vali_basvur' then return to_jsonb(public.vali_basvur());
  elsif p_islem = 'baro_kaydol' then return to_jsonb(public.baro_kaydol());
  elsif p_islem = 'reklam_al' then return to_jsonb(public.reklam_al());
  elsif p_islem = 'gazete_abone_ol' then
    if exists (select 1 from oyun.gazete_abonelik g where g.gazete_id = (a->>'p_gazete')::bigint and g.user_id = auth.uid() and g.bitis > oyun.simdi()) then
      raise exception 'Süren aboneliği kartla uzatamazsın; bitince yeniden abone olabilirsin.';
    end if;
    return to_jsonb(public.gazete_abone_ol((a->>'p_gazete')::bigint));
  elsif p_islem = 'adliye_dava_ac' then
    return to_jsonb(public.adliye_dava_ac(p_hedef_tur => a->>'p_hedef_tur', p_hedef => a->>'p_hedef', p_tur => a->>'p_tur', p_iddia => a->>'p_iddia',
      p_delil => coalesce(a->>'p_delil', ''), p_davaci_parti => (a->>'p_davaci_parti')::bigint));
  elsif p_islem = 'adliye_kurum_dava_ac' then
    return to_jsonb(public.adliye_kurum_dava_ac(p_hedef_tur => a->>'p_hedef_tur', p_hedef => a->>'p_hedef', p_tur => a->>'p_tur', p_iddia => a->>'p_iddia',
      p_delil => coalesce(a->>'p_delil', ''), p_davaci_parti => (a->>'p_davaci_parti')::bigint, p_tazminat_talep => (a->>'p_tazminat_talep')::numeric));
  end if;
  raise exception 'Bu işlem kartla ödenemez.';
end $f$;

-- Tutarı ölçer; hiçbir iz bırakmaz. İşlemin kendi kuralı izin vermiyorsa onun hatası aynen gelir.
create or replace function oyun.kart_islem_tutar(p_islem text, a jsonb) returns numeric
 language plpgsql set search_path to '' as $f$
declare u uuid := auth.uid(); once numeric; sonra numeric; r jsonb;
begin
  begin
    perform oyun.cuzdanim(u);
    update oyun.cuzdan set para = para + 100000000 where user_id = u returning para into once;
    r := oyun.kart_islem_calistir(p_islem, a);
    select para into sonra from oyun.cuzdan where user_id = u;
    raise exception using errcode = 'KRT01', message = (once - sonra)::text;
  exception when sqlstate 'KRT01' then return sqlerrm::numeric;
  end;
end $f$;

create or replace function public.kart_ode_secenek(p_islem text, p_args jsonb default '{}'::jsonb) returns jsonb
 language plpgsql security definer set search_path to '' as $f$
declare u uuid := auth.uid(); tutar numeric; kl jsonb; bos jsonb := jsonb_build_object('tutar', 0, 'kartlar', '[]'::jsonb);
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  if not coalesce((select (deger #>> '{}')::boolean from oyun.uygulama_ayar where anahtar = 'kart_ile_ode'), false) then return bos; end if;
  if not exists (select 1 from oyun.kredi_kartlari where user_id = u and durum = 'aktif' and limit_tl > borc) then return bos; end if;
  tutar := oyun.kart_islem_tutar(p_islem, coalesce(p_args, '{}'::jsonb));
  select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'banka', coalesce(s.ad, 'Devlet Bankası'), 'son_dort', lpad((k.id % 10000)::text, 4, '0'),
      'kullanilabilir', greatest(0, k.limit_tl - k.borc), 'puan', floor(k.puan)) order by k.limit_tl - k.borc desc), '[]'::jsonb) into kl
    from oyun.kredi_kartlari k left join oyun.sirketler s on s.id = k.banka_id where k.user_id = u and k.durum = 'aktif';
  return jsonb_build_object('tutar', tutar, 'cuzdan', (select para from oyun.cuzdan where user_id = u), 'taksit_alt', 5000, 'kartlar', kl);
end $f$;

create or replace function public.kart_ile_ode(p_islem text, p_args jsonb, p_kart bigint, p_taksit integer default 1, p_puan boolean default false) returns jsonb
 language plpgsql security definer set search_path to '' as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); k oyun.kredi_kartlari; tutar numeric; pn numeric := 0; net numeric; once numeric; sonra numeric; r jsonb; ad text; kazanilan numeric;
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  if not coalesce((select (deger #>> '{}')::boolean from oyun.uygulama_ayar where anahtar = 'kart_ile_ode'), false) then raise exception 'Kartla ödeme şu an kapalı.'; end if;
  if p_taksit is null or p_taksit not in (1, 3) then raise exception 'Tek çekim ya da 3 taksit seçebilirsin.'; end if;
  perform pg_advisory_xact_lock(hashtextextended(u::text, 20261025));
  perform oyun.kart_donem_isle(p_kart) where exists (select 1 from oyun.kredi_kartlari where id = p_kart and user_id = u);
  select * into k from oyun.kredi_kartlari where id = p_kart and user_id = u for update;
  if k.id is null then raise exception 'Kart bulunamadı.'; end if;
  if k.durum <> 'aktif' then raise exception 'Bu kart alışverişe kapalı.'; end if;
  tutar := oyun.kart_islem_tutar(p_islem, coalesce(p_args, '{}'::jsonb));
  if tutar <= 0 then raise exception 'Bu işlem için ödeme gerekmiyor.'; end if;
  if p_puan then pn := least(floor(k.puan), tutar); end if;
  net := tutar - pn;
  if k.limit_tl - k.borc < net then
    raise exception 'Kartının kullanılabilir limiti yetmiyor (% ₺ gerekli, % ₺ var).', oyun.tl(net), oyun.tl(greatest(0, k.limit_tl - k.borc));
  end if;
  if p_taksit = 3 and net < 5000 then raise exception 'Taksit 5.000 ₺ ve üstü ödemelerde yapılabilir.'; end if;
  ad := case p_islem when 'vali_basvur' then 'Akademi kayıt harcı' when 'baro_kaydol' then 'Baro giriş keseneği' when 'reklam_al' then 'Ek propaganda hakkı'
          when 'gazete_abone_ol' then 'Gazete aboneliği' else 'Dava harcı' end;
  if net > 0 then
    if k.banka_id is null then
      update oyun.ulke set hazine = hazine - net / oyun.pazar_tl_milyar() where id = 1 and hazine >= net / oyun.pazar_tl_milyar();
    else
      update oyun.sirketler set kasa = kasa - net where id = k.banka_id and sektor = 'banka' and aktif and kasa >= net;
    end if;
    if not found then raise exception 'Kartının bankasında şu an yeterli para yok; cüzdanından ödeyebilirsin.'; end if;
  end if;
  once := (oyun.cuzdanim(u)).para;
  update oyun.cuzdan set para = para + tutar where user_id = u;
  insert into oyun.hesap_hareket(user_id, zaman, tutar, vergi, tur, aciklama)
    values (u, t, tutar, 0, 'banka', format('Kredi kartıyla ödendi · %s%s', ad, case when pn > 0 then format(' (%s ₺ puan)', oyun.tl(pn)) else '' end));
  r := oyun.kart_islem_calistir(p_islem, coalesce(p_args, '{}'::jsonb));
  select para into sonra from oyun.cuzdan where user_id = u;
  if sonra <> once then raise exception 'Tutar değişti; ödeme yapılmadı, yeniden dene.'; end if;

  if k.borc = 0 then delete from oyun.kart_taksit where kart_id = k.id; end if;
  kazanilan := round(net * 0.01, 2);
  update oyun.kredi_kartlari set borc = borc + net, puan = puan - pn + kazanilan where id = k.id;
  if net > 0 then
    insert into oyun.kart_hareketler(kart_id, tur, tutar, aciklama, zaman)
      values (k.id, 'alisveris', net, ad || case when p_taksit = 3 then ' · 3 taksit' else '' end, t);
    if p_taksit = 3 then
      insert into oyun.kart_taksit(kart_id, tutar, adet, ilk_kesim, aciklama, zaman) values (k.id, net, 3, k.kesim_at, ad, t);
    end if;
  end if;
  return jsonb_build_object('sonuc', r, 'odenen', net, 'puan_kullanilan', pn, 'puan_kazanilan', kazanilan, 'taksit', p_taksit);
end $f$;

-- Son 3 ekstresini (kayda değer borçla) tam ödeyen aktif karta 21 günde bir %10 limit; gelir tavanı aşılmaz.
create or replace function oyun.kart_limit_tick() returns integer
 language plpgsql security definer set search_path to '' as $f$
declare r record; kp jsonb; yeni numeric; n int := 0;
begin
  if not pg_try_advisory_xact_lock(882790) then return 0; end if;
  for r in select k.* from oyun.kredi_kartlari k
    where k.durum = 'aktif' and coalesce(k.gecikmis_asgari, 0) = 0 and coalesce(k.son_limit_artis, k.acilis) < now() - interval '21 days'
      and (select count(*) = 3 and bool_and(e.durum = 'odendi' and e.toplam >= greatest(1000, k.limit_tl * 0.10))
             from (select * from oyun.kart_ekstreler x where x.kart_id = k.id order by x.id desc limit 3) e)
    order by k.id limit 300
  loop
    begin
      kp := oyun.kart_kredi_kapasite(r.user_id, r.banka_id);
      yeni := floor(r.limit_tl * 1.10 / 100) * 100;
      if yeni > r.limit_tl and (kp->>'kredi_notu')::numeric >= 1100 and not coalesce((kp->>'gecikme')::boolean, false)
         and (kp->>'toplam_limit_tavan')::numeric - (kp->>'mevcut_kart_limitleri')::numeric >= yeni - r.limit_tl then
        update oyun.kredi_kartlari set limit_tl = yeni, son_limit_artis = now() where id = r.id;
        perform oyun.bildir(r.user_id, format('💳 Kart borcunu düzenli ödediğin için limitin %s ₺''den %s ₺''ye yükseldi.', oyun.tl(r.limit_tl), oyun.tl(yeni)), oyun.simdi());
        n := n + 1;
      end if;
    exception when others then raise warning 'kart_limit_tick %: %', r.id, sqlerrm;
    end;
  end loop;
  return n;
end $f$;

do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    -- Sırası gelmemiş taksit ekstreye girmez (borç ve limit tam tutar üzerinden görünür).
    jsonb_build_array('oyun', 'kart_donem_isle', $a$     select borc into kalan from oyun.kredi_kartlari where id=c.id;
     if kalan>0 then$a$, $a$     select borc into kalan from oyun.kredi_kartlari where id=c.id;
     kalan:=greatest(0,kalan-oyun.kart_taksit_ertelenen(c.id,c.kesim_at)); /* KART_TAKSIT_20261227 */
     if kalan>0 then$a$),
    jsonb_build_array('public', 'banka_sube', $a$'nakit_avans', k.nakit_avans_bakiye,$a$,
      $a$'nakit_avans', k.nakit_avans_bakiye, 'puan', floor(k.puan), 'taksit_kalan', least(k.borc, oyun.kart_taksit_ertelenen(k.id, k.kesim_at - interval '7 days')),$a$)))
  loop
    select pg_get_functiondef(p.oid) into strict f from pg_proc p where p.pronamespace = (y->>0)::regnamespace and p.proname = y->>1;
    if position(y->>3 in f) > 0 then continue;
    elsif position(y->>2 in f) > 0 then execute replace(f, y->>2, y->>3);
    else raise exception 'Yama yeri bulunamadı: %', y->>1; end if;
  end loop;
end $yama$;

revoke all on function oyun.kart_islem_calistir(text, jsonb), oyun.kart_islem_tutar(text, jsonb), oyun.kart_taksit_ertelenen(bigint, timestamptz), oyun.kart_limit_tick(),
  public.kart_ode_secenek(text, jsonb), public.kart_ile_ode(text, jsonb, bigint, integer, boolean) from public, anon, authenticated;
grant execute on function public.kart_ode_secenek(text, jsonb), public.kart_ile_ode(text, jsonb, bigint, integer, boolean) to authenticated, service_role;
select cron.schedule('kart-limit-artis', '37 1 * * *', 'select oyun.kart_limit_tick()');
