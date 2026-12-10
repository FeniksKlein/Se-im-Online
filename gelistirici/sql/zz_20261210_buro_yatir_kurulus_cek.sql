-- 10.12.2026 (Ercan): 1) Büro sahibi kendi cebinden hukuk bürosu kasasına para koyabilir (sermaye; otomatik aktarımla geri dönmez).
-- 2) Ortak arayan kuruluşlara (sinema/müzik) sermaye koyan, kuruluş tamamlanmadan payını geri çekebilir.
-- Canlı migration: buro_kasa_yatir_ve_kurulus_pay_cek + kurulus_payim_muzik_ve_buro_sermaye_gosterim. Tekrar çalıştırılabilir.
alter table oyun.hukuk_burolari add column if not exists sermaye numeric not null default 0;
alter table oyun.hukuk_buro_hareket drop constraint if exists hukuk_buro_hareket_tur_check;
alter table oyun.hukuk_buro_hareket add constraint hukuk_buro_hareket_tur_check
  check (tur = any (array['pay','prim_payi','danismanlik','sahip_cekim','prim_odeme','otomatik_aktarim','kapanis','iade','sahip_yatirim']));

create or replace function oyun.buro_kasa_islem(p_buro bigint, p_tutar numeric, p_tur text, p_aciklama text, p_avukat uuid default null, p_dava bigint default null, p_sozlesme bigint default null)
returns numeric language plpgsql set search_path to '' as $f$
declare t numeric; b numeric;
begin
  if p_tutar is null or p_tutar = 'NaN'::numeric or p_tutar = 'Infinity'::numeric or p_tutar = '-Infinity'::numeric then
    raise exception 'Geçersiz tutar.'; end if;
  t := round(p_tutar);
  if t = 0 then return null; end if;
  update oyun.hukuk_burolari set kasa = kasa + t,
         toplam_gelir = toplam_gelir + case when t > 0 and p_tur in ('pay','prim_payi','danismanlik') then t else 0 end,
         sermaye = case when p_tur = 'sahip_yatirim' and t > 0 then sermaye + t else least(sermaye, kasa + t) end
   where id = p_buro and kasa + t >= 0 returning kasa into b;
  if not found then raise exception 'Büro kasasında yeterli para yok.'; end if;
  insert into oyun.hukuk_buro_hareket(buro_id, zaman, tutar, tur, aciklama, avukat_id, dava_id, sozlesme_id, bakiye)
  values (p_buro, oyun.simdi(), t, p_tur, left(coalesce(p_aciklama,''), 300), p_avukat, p_dava, p_sozlesme, b);
  return b;
end $f$;

create or replace function public.hukuk_buro_kasa_yatir(p_tutar numeric)
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); t timestamptz := oyun.simdi(); kalan numeric;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  if b.id is null then raise exception 'Büro kasasına yalnız büro sahibi para koyabilir.'; end if;
  if p_tutar is null or p_tutar <> trunc(p_tutar) or p_tutar < 1 or p_tutar > 1000000000000 then raise exception 'Tutar geçersiz.'; end if;
  perform oyun.para_islem(p.id, -p_tutar, 'adliye', b.ad || ' büro kasasına para koydu', t);
  kalan := oyun.buro_kasa_islem(b.id, p_tutar, 'sahip_yatirim', 'Büro sahibi kendi cebinden kasaya koydu', p.id);
  return jsonb_build_object('tamam', true, 'konulan', p_tutar, 'kasa', kalan);
end $f$;
revoke all on function public.hukuk_buro_kasa_yatir(numeric) from public, anon;
grant execute on function public.hukuk_buro_kasa_yatir(numeric) to authenticated;

create or replace function oyun.sn_kurulus_cek(u uuid, p_id bigint, p_tutar numeric)
returns jsonb language plpgsql set search_path to '' as $f$
declare t timestamptz := oyun.simdi(); k oyun.sn_kurulus; pay numeric; x numeric;
begin
  select * into k from oyun.sn_kurulus where id = p_id for update;
  if k.id is null or k.durum <> 'acik' then raise exception 'Bu kuruluş artık açık değil; tamamlanan kuruluştan sermaye çekilemez.'; end if;
  select tutar into pay from oyun.sn_kurulus_pay where kurulus_id = k.id and user_id = u for update;
  if coalesce(pay, 0) <= 0 then raise exception 'Bu kuruluşta payın yok.'; end if;
  x := case when p_tutar is null then pay else least(round(p_tutar), pay) end;
  if x is null or x < 1 then raise exception 'Geçerli bir tutar yaz.'; end if;
  if pay - x > 0 and pay - x < 100000 then
    raise exception 'Kuruluşta en az 100.000 ₺ payın kalmalı ya da payının tamamını çekmelisin. Tamamını çekmek için % ₺ yaz.', oyun.tl(pay);
  end if;
  if u = k.kurucu and x = pay then
    perform oyun.sn_kurulus_iade(k.id);
    perform oyun.olay('ekonomi', format('%s kuruluşu, kurucusu sermayesini çektiği için iptal edildi.', k.ad), k.il_id, null, t);
    return jsonb_build_object('tamam', true, 'cekilen', x, 'iptal', true);
  end if;
  if x = pay then delete from oyun.sn_kurulus_pay where kurulus_id = k.id and user_id = u;
  else update oyun.sn_kurulus_pay set tutar = tutar - x where kurulus_id = k.id and user_id = u; end if;
  update oyun.sn_kurulus set toplanan = toplanan - x where id = k.id;
  perform oyun.para_islem(u, x, 'sinema', format('%s kuruluşundan sermaye geri çekildi', k.ad), t);
  if u <> k.kurucu then
    perform oyun.bildir(k.kurucu, format('%s, %s kuruluşundaki %s ₺ sermayesini geri çekti. Toplanan: %s / %s ₺.',
      oyun.kad(u), k.ad, oyun.tl(x), oyun.tl(k.toplanan - x), oyun.tl(k.hedef)), t);
  end if;
  return jsonb_build_object('tamam', true, 'cekilen', x, 'kalan_pay', pay - x);
end $f$;

do $$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.hukuk_itibar_hesapla'::regproc);
  if position('b.kasa > b.sermaye' in d) = 0 then
    y := replace(d, $x$for r in select b.id, b.kurucu, b.kasa, b.ad from oyun.hukuk_burolari b where b.aktif and b.kasa > 0 loop$x$,
      $x$for r in select b.id, b.kurucu, b.kasa - least(b.sermaye, b.kasa) as kasa, b.ad from oyun.hukuk_burolari b where b.aktif and b.kasa > b.sermaye loop$x$);
    if y = d then raise exception 'hukuk_itibar_hesapla: satır bulunamadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.hukuk_buro_prim_ode(text,numeric,text)'::regprocedure);
  if position('masak_aktarim' in d) = 0 then
    y := replace(d, $x$perform oyun.para_islem(u, p_tutar, 'adliye', b.ad || ' büro primi', t);$x$,
      $x$perform oyun.para_islem(u, p_tutar, 'adliye', b.ad || ' büro primi', t);
  perform oyun.masak_aktarim(p.id, u, p_tutar, 'büro primi', t);$x$);
    if y = d then raise exception 'hukuk_buro_prim_ode: satır bulunamadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.sinema_islem(text,jsonb)'::regprocedure);
  if position('kurulus_cek' in d) = 0 then
    y := replace(d, $x$    when p_islem = 'kurulus_iptal' then$x$,
      $x$    when p_islem = 'kurulus_cek' then return oyun.sn_kurulus_cek(u, (v ->> 'kurulus')::bigint, nullif(v ->> 'tutar', '')::numeric);
    when p_islem = 'kurulus_iptal' then$x$);
    if y = d then raise exception 'sinema_islem: satır bulunamadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.muzik_durum()'::regprocedure);
  if position('sn_kurulus_pay pp' in d) = 0 then
    y := replace(d, $x$'bitis', k.bitis, 'kurucu', coalesce(kp.ad_soyad, kp.kad)) order by k.id desc)$x$,
      $x$'bitis', k.bitis, 'kurucu', coalesce(kp.ad_soyad, kp.kad), 'benim', coalesce((select pp.tutar from oyun.sn_kurulus_pay pp where pp.kurulus_id = k.id and pp.user_id = auth.uid()), 0)) order by k.id desc)$x$);
    if y = d then raise exception 'muzik_durum: satır bulunamadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.hukuk_buro_panel()'::regprocedure);
  if position($x$'sermaye', case when sahip$x$ in d) = 0 then
    y := replace(d, $x$'kasa', case when sahip then b.kasa end,$x$, $x$'kasa', case when sahip then b.kasa end, 'sermaye', case when sahip then b.sermaye end,$x$);
    if y = d then raise exception 'hukuk_buro_panel: satır bulunamadı'; end if; execute y;
  end if;
end $$;
