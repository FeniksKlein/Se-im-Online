-- Hukuk büroları · C: yeni RPC'ler (büro yönetimi, kasa, danışmanlık, sıralama) + iki iç düzeltme
do $do$
begin
  perform oyun.fn_yama('oyun.hukuk_zorunlu_tick()'::regprocedure, '/* kasa_duzeltme */', array[
    $q$update oyun.partiler pa set kasa = pa.kasa - least(pa.kasa, b.adli_yardim_ucret)$q$,
    $q$select least(greatest(px.kasa, 0), b.adli_yardim_ucret) into alinan from oyun.partiler px
               where px.id = case when tr = 'davali' then d.davali_parti else d.davaci_parti end for update; /* kasa_duzeltme */
              update oyun.partiler pa set kasa = pa.kasa - coalesce(alinan, 0)$q$,
    $q$returning least(pa.kasa + least(pa.kasa, b.adli_yardim_ucret), b.adli_yardim_ucret) into alinan;$q$,
    $q$;$q$]);
  perform oyun.fn_yama('oyun.hukuk_itibar_hesapla()'::regprocedure, '/* sade */', array[
    $q$count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif,$q$,
    $q$count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif /* sade */$q$,
    $q$(select count(*) from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y2 on y2.avukat_id = dd.avukat_id and y2.buro_id = y.buro_id and y2.durum = 'aktif'$q$, $q$$q$,
    $q$where dd.durum = 'karar' and dd.ceza in ('uyari','kinama') or (dd.durum = 'karar' and dd.ceza like 'isten_yasak%' and y2.buro_id = y.buro_id)) as disiplin_ham$q$, $q$$q$]);
end $do$;

create or replace function oyun.hukuk_buro_sahibi(u uuid) returns oyun.hukuk_burolari
language sql stable set search_path to '' as $$
  select b from oyun.hukuk_burolari b where b.kurucu = u and b.aktif limit 1
$$;

-- Kurum (parti / şirket) adına hukuk harcaması yapma yetkisi
create or replace function oyun.hukuk_kurum_yetkili(p_tur text, p_id bigint, u uuid) returns boolean
language sql stable set search_path to '' as $$
  select case p_tur
    when 'parti' then exists (select 1 from oyun.partiler pa where pa.id = p_id and not pa.kapali and (pa.gb = u
           or exists (select 1 from oyun.parti_gby_yetki y where y.parti_id = pa.id and y.user_id = u and y.aktif and y.yetki in ('hukuk','mali'))))
    when 'sirket' then exists (select 1 from oyun.sirketler s where s.id = p_id and s.aktif) and oyun.sirket_yonetici_mi(p_id, u)
    else false end
$$;

create or replace function oyun.hukuk_kurum_ode(p_tur text, p_id bigint, p_tutar numeric, p_aciklama text, t timestamptz) returns void
language plpgsql set search_path to '' as $$
declare tutar numeric := round(p_tutar);
begin
  if tutar is null or tutar <= 0 then return; end if;
  if p_tur = 'parti' then
    update oyun.partiler set kasa = kasa - tutar where id = p_id and kasa >= tutar;
    if not found then raise exception 'Parti kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
    insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (p_id, t, -tutar, p_aciklama, 'hukuk');
  elsif p_tur = 'sirket' then
    update oyun.sirketler set kasa = kasa - tutar where id = p_id and kasa >= tutar;
    if not found then raise exception 'Şirket kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (p_id, t, -tutar, p_aciklama);
  else raise exception 'Kurum türü geçersiz.';
  end if;
end $$;

create or replace function public.hukuk_buro_panel() returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); bid bigint := oyun.avukat_aktif_buro(p.id); b oyun.hukuk_burolari; sahip boolean;
begin
  if bid is null then
    return jsonb_build_object('burom', null, 'kural', oyun.hukuk_buro_kural_json(p.id), 'avukat_miyim', oyun.avukat_mi(p.id),
      'gorevlendirmeler', '[]'::jsonb);
  end if;
  select * into b from oyun.hukuk_burolari where id = bid;
  sahip := b.kurucu = p.id;
  return jsonb_build_object(
    'burom', jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu), 'sehir', (select i.ad from oyun.iller i where i.id = b.sehir), 'kurulus', b.acilis, 'sahibi', sahip),
    'kural', oyun.hukuk_buro_kural_json(p.id),
    'itibar', (select to_jsonb(it) - 'buro_id' from oyun.hukuk_buro_itibar it where it.buro_id = b.id),
    'uyeler', (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(y.avukat_id), 'katilim', y.tarih, 'sahibi', y.avukat_id = b.kurucu,
        'calisabilir', oyun.avukat_mi(y.avukat_id),
        'acik_dava', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id where v.avukat_id = y.avukat_id and v.aktif and d.durum = 'acik'),
        'tamamlanan', coalesce(k.tamamlanan, 0), 'kazanilan', coalesce(k.kazanilan, 0),
        'katki', case when sahip or y.avukat_id = p.id then (select coalesce(sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.avukat_id = y.avukat_id and h.tur in ('pay','prim_payi')) end,
        'aldigi_prim', case when sahip or y.avukat_id = p.id then (select coalesce(-sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.avukat_id = y.avukat_id and h.tur = 'prim_odeme') end)
        order by (y.avukat_id = b.kurucu) desc, y.tarih), '[]'::jsonb)
      from oyun.hukuk_buro_uyeleri y left join oyun.hukuk_avukat_karne k on k.avukat_id = y.avukat_id where y.buro_id = b.id and y.durum = 'aktif'),
    'davetler', case when sahip then (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(y.avukat_id), 'zaman', y.tarih) order by y.tarih desc), '[]'::jsonb)
      from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'davet') end,
    'kasa', case when sahip then b.kasa end,
    'toplam_gelir', case when sahip then b.toplam_gelir end,
    'gelir_30g', case when sahip then (select coalesce(sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.tutar > 0 and h.tur in ('pay','prim_payi','danismanlik') and h.zaman > oyun.simdi() - interval '30 days') end,
    'gider_30g', case when sahip then (select coalesce(-sum(h.tutar), 0) from oyun.hukuk_buro_hareket h where h.buro_id = b.id and h.tutar < 0 and h.zaman > oyun.simdi() - interval '30 days') end,
    'hareketler', case when sahip then (select coalesce(jsonb_agg(to_jsonb(x) order by x.id desc), '[]'::jsonb) from
      (select h.id, h.zaman, h.tutar, h.tur, h.aciklama, oyun.kad(h.avukat_id) as avukat, h.dava_id, h.bakiye from oyun.hukuk_buro_hareket h where h.buro_id = b.id order by h.id desc limit 60) x) end,
    'sozlesmeler', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'kurum_tur', s.kurum_tur, 'kurum_id', s.kurum_id, 'kurum', s.kurum_ad, 'gun', s.gun,
        'ucret', case when sahip then s.ucret end, 'durum', s.durum, 'bas', s.bas, 'bit', s.bit, 'olusturma', s.olusturma) order by s.id desc), '[]'::jsonb)
      from (select * from oyun.hukuk_danismanlik x where x.buro_id = b.id and (x.durum in ('teklif','aktif') or x.olusturma > oyun.simdi() - interval '30 days') order by x.id desc limit 40) s),
    'gorevlendirmeler', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'sozlesme', g.sozlesme_id, 'kurum', s.kurum_ad, 'dava', g.dava_id, 'taraf', g.taraf,
        'avukat', oyun.kad(g.avukat_id), 'durum', g.durum, 'benim', g.avukat_id = p.id, 'zaman', g.olusturma) order by g.id desc), '[]'::jsonb)
      from oyun.hukuk_gorevlendirme g join oyun.hukuk_danismanlik s on s.id = g.sozlesme_id
      where s.buro_id = b.id and (sahip or g.avukat_id = p.id) and (g.durum in ('avukat_bekliyor','muvekkil_bekliyor') or g.olusturma > oyun.simdi() - interval '14 days'))
  );
end $$;

create or replace function public.hukuk_buro_kasa_cek(p_tutar numeric) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); t timestamptz := oyun.simdi(); kalan numeric;
begin
  if b.id is null then raise exception 'Büro kasasından yalnız büro sahibi para çekebilir.'; end if;
  if p_tutar is null or p_tutar <> trunc(p_tutar) or p_tutar < 1 or p_tutar > 1000000000000 then raise exception 'Tutar geçersiz.'; end if;
  kalan := oyun.buro_kasa_islem(b.id, -p_tutar, 'sahip_cekim', 'Büro sahibi kasadan çekti', p.id);
  perform oyun.para_islem(p.id, p_tutar, 'adliye', b.ad || ' büro kasasından çekim', t);
  return jsonb_build_object('tamam', true, 'cekilen', p_tutar, 'kasa', kalan);
end $$;

create or replace function public.hukuk_buro_prim_ode(p_kad text, p_tutar numeric, p_aciklama text default '') returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); u uuid; t timestamptz := oyun.simdi(); kalan numeric;
begin
  if b.id is null then raise exception 'Prim ödemesini yalnız büro sahibi yapar.'; end if;
  if p_tutar is null or p_tutar <> trunc(p_tutar) or p_tutar < 1 or p_tutar > 1000000000000 then raise exception 'Tutar geçersiz.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, ''))) and not q.yasakli;
  if u is null or u = p.id or not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.avukat_id = u and y.durum = 'aktif') then
    raise exception 'Prim yalnız büronda çalışan bir avukata ödenebilir.'; end if;
  kalan := oyun.buro_kasa_islem(b.id, -p_tutar, 'prim_odeme', coalesce(nullif(left(trim(coalesce(p_aciklama, '')), 200), ''), 'Çalışan primi'), u);
  perform oyun.para_islem(u, p_tutar, 'adliye', b.ad || ' büro primi', t);
  perform oyun.bildir(u, format('%s sana %s ₺ prim ödedi%s.', b.ad, oyun.tl(p_tutar), case when nullif(trim(coalesce(p_aciklama, '')), '') is not null then ': ' || left(trim(p_aciklama), 200) else '' end), t);
  return jsonb_build_object('tamam', true, 'kasa', kalan);
end $$;

create or replace function public.hukuk_buro_uye_cikar(p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); u uuid; t timestamptz := oyun.simdi();
begin
  if b.id is null then raise exception 'Avukatı bürodan yalnız büro sahibi çıkarabilir.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, '')));
  if u is null or u = p.id then raise exception 'Çıkarılacak avukat bulunamadı (kendini çıkaramazsın; büroyu kapatabilirsin).'; end if;
  update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = b.id and avukat_id = u and durum in ('aktif','davet');
  if not found then raise exception 'Bu avukat büronda değil.'; end if;
  update oyun.hukuk_gorevlendirme g set durum = 'iptal', karar_at = t from oyun.hukuk_danismanlik s
   where s.id = g.sozlesme_id and s.buro_id = b.id and g.avukat_id = u and g.durum in ('avukat_bekliyor','muvekkil_bekliyor');
  perform oyun.bildir(u, format('%s ile çalışma ilişkin sona erdi. Ruhsatın ve süren davaların etkilenmez; yeni dava almak için bir büroya bağlı olman gerekebilir.', b.ad), t);
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.hukuk_buro_kapat() returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari; t timestamptz := oyun.simdi(); kalan numeric;
begin
  select * into b from oyun.hukuk_burolari where kurucu = p.id and aktif for update;
  if b.id is null then raise exception 'Kapatılacak aktif büron yok.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.durum = 'aktif') then
    raise exception 'Süren danışmanlık sözleşmesi varken büro kapatılamaz; sözleşmelerin bitmesini bekle.'; end if;
  kalan := b.kasa;
  if kalan > 0 then
    perform oyun.buro_kasa_islem(b.id, -kalan, 'kapanis', 'Büro kapanışı: kasa sahibine devredildi', p.id);
    perform oyun.para_islem(p.id, kalan, 'adliye', b.ad || ' büro kapanışı kasa devri', t);
  end if;
  perform oyun.bildir(y.avukat_id, format('%s kapandı. Ruhsatın ve süren davaların etkilenmez; yeni dava almak için başka bir büroya katılabilir ya da kendi büronu açabilirsin.', b.ad), t)
    from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif' and y.avukat_id <> p.id;
  update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = b.id and durum in ('aktif','davet');
  update oyun.hukuk_danismanlik set durum = 'iptal' where buro_id = b.id and durum = 'teklif';
  update oyun.hukuk_burolari set aktif = false, kapanis = now() where id = b.id;
  return jsonb_build_object('tamam', true, 'devredilen', kalan);
end $$;

-- ---------- Kurumsal hukuk danışmanlığı ----------
create or replace function public.hukuk_danismanlik_teklif(p_kurum_tur text, p_kurum_id bigint, p_gun integer, p_ucret numeric, p_aciklama text default '') returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id); a oyun.hukuk_ayar; ad text; yid bigint; t timestamptz := oyun.simdi(); u uuid;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  if not a.danismanlik_acik then raise exception 'Kurumsal hukuk danışmanlığı henüz açılmadı.'; end if;
  if b.id is null then raise exception 'Danışmanlık teklifini yalnız hukuk bürosu sahibi gönderebilir.'; end if;
  if not oyun.avukat_mi(p.id) then raise exception '%', coalesce(oyun.avukat_engel(p.id), 'Avukatlık ruhsatın aktif değil.'); end if;
  if p_gun not in (7, 15, 30) then raise exception 'Sözleşme süresi 7, 15 ya da 30 gün olabilir.'; end if;
  if p_ucret is null or p_ucret <> trunc(p_ucret) or p_ucret < 0 then raise exception 'Sözleşme bedeli geçersiz.'; end if;
  if a.danismanlik_gunluk_tavan > 0 and p_ucret > a.danismanlik_gunluk_tavan * p_gun then
    raise exception '% günlük sözleşmenin bedeli en çok % ₺ olabilir.', p_gun, oyun.tl(a.danismanlik_gunluk_tavan * p_gun); end if;
  if p_kurum_tur = 'parti' then select pa.ad, pa.gb into ad, u from oyun.partiler pa where pa.id = p_kurum_id and not pa.kapali;
  elsif p_kurum_tur = 'sirket' then select s.ad, coalesce(s.yonetici, s.kurucu) into ad, u from oyun.sirketler s where s.id = p_kurum_id and s.aktif;
  else raise exception 'Danışmanlık yalnız şirketlere ve siyasi partilere verilebilir.'; end if;
  if ad is null then raise exception 'Kurum bulunamadı.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'aktif') then
    raise exception 'Bu kurumun süren bir danışmanlık sözleşmesi var.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'teklif') then
    raise exception 'Bu kuruma bekleyen bir teklifin zaten var.'; end if;
  if (select count(*) from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.olusturma > t - interval '24 hours') >= 10 then
    raise exception 'Bir günde en çok 10 danışmanlık teklifi gönderilebilir.'; end if;
  insert into oyun.hukuk_danismanlik(buro_id, kurum_tur, kurum_id, kurum_ad, gun, ucret, aciklama, teklif_eden)
  values (b.id, p_kurum_tur, p_kurum_id, ad, p_gun, p_ucret, left(trim(coalesce(p_aciklama, '')), 500), p.id) returning id into yid;
  if u is not null then
    perform oyun.bildir(u, format('%s, %s için %s günlük hukuk danışmanlığı teklif etti: %s ₺ (kurum kasasından). Teklif 72 saat geçerli.', b.ad, ad, p_gun, oyun.tl(p_ucret)), t);
  end if;
  return jsonb_build_object('tamam', true, 'id', yid);
end $$;

create or replace function public.hukuk_danismanlik_karar(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik; b oyun.hukuk_burolari; a oyun.hukuk_ayar; t timestamptz := oyun.simdi();
begin
  select * into s from oyun.hukuk_danismanlik where id = p_id for update;
  if s.id is null or s.durum <> 'teklif' then raise exception 'Bekleyen teklif bulunamadı.'; end if;
  if not oyun.hukuk_kurum_yetkili(s.kurum_tur, s.kurum_id, p.id) then raise exception 'Bu kurum adına hukuk sözleşmesi imzalama yetkin yok.'; end if;
  select * into b from oyun.hukuk_burolari where id = s.buro_id;
  if not p_kabul then
    update oyun.hukuk_danismanlik set durum = 'ret', karar_veren = p.id where id = s.id;
    perform oyun.bildir(b.kurucu, format('%s danışmanlık teklifini (#%s) reddetti.', s.kurum_ad, s.id), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  select * into a from oyun.hukuk_ayar where id = 1;
  if not a.danismanlik_acik then raise exception 'Kurumsal hukuk danışmanlığı şu anda kapalı.'; end if;
  if not b.aktif then raise exception 'Hukuk bürosu artık faal değil.'; end if;
  -- Çıkar çatışması: kurum parasını kendi bürosuna (ya da yan hesabının bürosuna) aktaramaz
  if exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.avukat_id = p.id and y.durum in ('aktif','davet'))
     or oyun.bagli_hesap_mi(p.id, b.kurucu) then
    raise exception 'Çıkar çatışması: bağlı olduğun hukuk bürosuyla kurum adına sözleşme imzalayamazsın. Sözleşmeyi kurumun başka bir yetkilisi onaylamalı.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik x where x.kurum_tur = s.kurum_tur and x.kurum_id = s.kurum_id and x.durum = 'aktif') then
    raise exception 'Bu kurumun süren bir danışmanlık sözleşmesi var.'; end if;
  if a.danismanlik_gunluk_tavan > 0 and s.ucret > a.danismanlik_gunluk_tavan * s.gun then raise exception 'Sözleşme bedeli güncel tavanı aşıyor; büro yeni teklif göndermeli.'; end if;
  perform oyun.hukuk_kurum_ode(s.kurum_tur, s.kurum_id, s.ucret, format('%s hukuk danışmanlığı (%s gün, sözleşme #%s)', b.ad, s.gun, s.id), t);
  if s.ucret > 0 then perform oyun.buro_kasa_islem(b.id, s.ucret, 'danismanlik', format('%s danışmanlık sözleşmesi (%s gün)', s.kurum_ad, s.gun), null, null, s.id); end if;
  update oyun.hukuk_danismanlik set durum = 'aktif', karar_veren = p.id, bas = t, bit = t + make_interval(days => s.gun) where id = s.id;
  update oyun.hukuk_danismanlik set durum = 'iptal' where kurum_tur = s.kurum_tur and kurum_id = s.kurum_id and durum = 'teklif' and id <> s.id;
  perform oyun.bildir(b.kurucu, format('%s danışmanlık teklifini kabul etti: %s ₺ büro kasasına yattı. Sözleşme %s gün sürecek; kurumun davalarına büro avukatlarını görevlendirebilirsin.', s.kurum_ad, oyun.tl(s.ucret), s.gun), t);
  return jsonb_build_object('durum', 'aktif', 'bit', t + make_interval(days => s.gun));
end $$;

create or replace function public.hukuk_danismanlik_iptal(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik;
begin
  select * into s from oyun.hukuk_danismanlik where id = p_id for update;
  if s.id is null or s.durum <> 'teklif' or not exists (select 1 from oyun.hukuk_burolari b where b.id = s.buro_id and b.kurucu = p.id) then
    raise exception 'Geri çekilebilecek bir teklifin yok.'; end if;
  update oyun.hukuk_danismanlik set durum = 'iptal' where id = s.id;
  return jsonb_build_object('tamam', true);
end $$;

-- Kurum yetkilisinin gördüğü teklifler ve sözleşmeler
create or replace function public.hukuk_danismanlik_kurumum() returns jsonb
language plpgsql stable security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'buro', b.ad, 'buro_id', b.id, 'itibar', coalesce(it.puan, 0), 'kurum_tur', s.kurum_tur, 'kurum_id', s.kurum_id,
      'kurum', s.kurum_ad, 'gun', s.gun, 'ucret', s.ucret, 'aciklama', s.aciklama, 'durum', s.durum, 'olusturma', s.olusturma, 'bas', s.bas, 'bit', s.bit) order by s.id desc)
    from oyun.hukuk_danismanlik s join oyun.hukuk_burolari b on b.id = s.buro_id left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
    where (s.durum in ('teklif','aktif') or s.olusturma > oyun.simdi() - interval '30 days')
      and ((s.kurum_tur = 'parti' and s.kurum_id in (select pa.id from oyun.partiler pa where pa.gb = p.id
              union select y.parti_id from oyun.parti_gby_yetki y where y.user_id = p.id and y.aktif and y.yetki in ('hukuk','mali')))
        or (s.kurum_tur = 'sirket' and s.kurum_id in (select x.id from oyun.sirketler x where x.aktif and (x.yonetici = p.id or x.kurucu = p.id)
              union select o.sirket_id from oyun.sirket_ortaklari o where o.user_id = p.id and o.pay >= 50)
            and oyun.sirket_yonetici_mi(s.kurum_id, p.id)))), '[]'::jsonb);
end $$;

-- Sözleşme kapsamında dava görevlendirmesi: büro sahibi önerir, avukat kabul eder (kurum sözleşmeyle önceden onay vermiştir; ek ücret yoktur)
create or replace function public.hukuk_gorev_teklif(p_sozlesme bigint, p_dava bigint, p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hukuk_danismanlik; d oyun.adliye_davalar; u uuid; tr text; gid bigint; t timestamptz := oyun.simdi();
begin
  select * into s from oyun.hukuk_danismanlik where id = p_sozlesme;
  if s.id is null or s.durum <> 'aktif' or s.bit <= t or not exists (select 1 from oyun.hukuk_burolari b where b.id = s.buro_id and b.kurucu = p.id and b.aktif) then
    raise exception 'Görevlendirmeyi yalnız süren sözleşmenin büro sahibi yapabilir.'; end if;
  select * into d from oyun.adliye_davalar where id = p_dava;
  if d.id is null or not (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin and d.karar <> 'dusme' and t <= coalesce(d.istinaf_son, t))) then
    raise exception 'Dava görevlendirmeye açık değil.'; end if;
  tr := case when s.kurum_tur = 'parti' and d.davali_parti = s.kurum_id then 'davali'
             when s.kurum_tur = 'parti' and d.davaci_parti = s.kurum_id then 'davaci'
             when s.kurum_tur = 'sirket' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id = s.kurum_id::text then 'davali' end;
  if tr is null then raise exception 'Bu dava sözleşmeli kurumun davası değil.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr and v.aktif) then raise exception 'Kurumun bu davada zaten avukatı var.'; end if;
  select q.id into u from oyun.profiller q where lower(q.kad) = lower(trim(coalesce(p_kad, ''))) and not q.yasakli;
  if u is null or not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = s.buro_id and y.avukat_id = u and y.durum = 'aktif') then
    raise exception 'Görevlendirilecek avukat büronda çalışmıyor.'; end if;
  if not oyun.avukat_mi(u) then raise exception 'Bu avukat şu anda mesleği icra edemiyor.'; end if;
  if oyun.dava_muvekkil_mi(d, 'davaci', u) or oyun.dava_muvekkil_mi(d, 'davali', u)
     or exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.avukat_id = u and v.aktif) then
    raise exception 'Bu avukat davanın tarafı ya da karşı tarafın vekili.'; end if;
  if exists (select 1 from oyun.hukuk_gorevlendirme g where g.dava_id = d.id and g.taraf = tr and g.durum in ('avukat_bekliyor','muvekkil_bekliyor')) then
    raise exception 'Bu dava için yanıt bekleyen bir görevlendirme var.'; end if;
  insert into oyun.hukuk_gorevlendirme(sozlesme_id, dava_id, taraf, avukat_id) values (s.id, d.id, tr, u) returning id into gid;
  if u = p.id then return public.hukuk_gorev_yanit(gid, true); end if;
  perform oyun.bildir(u, format('Büron seni %s danışmanlık sözleşmesi kapsamında Dava #%s için görevlendirmek istiyor. Kabul edersen kurumun vekili olursun.', s.kurum_ad, d.id), t);
  return jsonb_build_object('tamam', true, 'id', gid, 'durum', 'avukat_bekliyor');
end $$;

create or replace function public.hukuk_gorev_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); g oyun.hukuk_gorevlendirme; s oyun.hukuk_danismanlik; d oyun.adliye_davalar; m uuid; tid bigint; t timestamptz := oyun.simdi();
begin
  select * into g from oyun.hukuk_gorevlendirme where id = p_id for update;
  if g.id is null or g.durum <> 'avukat_bekliyor' or g.avukat_id <> p.id then raise exception 'Yanıtlayabileceğin bir görevlendirme yok.'; end if;
  select * into s from oyun.hukuk_danismanlik where id = g.sozlesme_id;
  if not p_kabul then
    update oyun.hukuk_gorevlendirme set durum = 'ret', karar_at = t where id = g.id;
    perform oyun.bildir((select kurucu from oyun.hukuk_burolari where id = s.buro_id), format('Av. %s, Dava #%s görevlendirmesini kabul etmedi.', p.kad, g.dava_id), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  if s.durum <> 'aktif' or s.bit <= t then raise exception 'Danışmanlık sözleşmesi sona ermiş.'; end if;
  if not oyun.avukat_mi(p.id) then raise exception '%', coalesce(oyun.avukat_engel(p.id), 'Avukatlık ruhsatın aktif değil.'); end if;
  if oyun.avukat_aktif_buro(p.id) is distinct from s.buro_id then raise exception 'Artık bu büroda çalışmıyorsun.'; end if;
  select * into d from oyun.adliye_davalar where id = g.dava_id for update;
  if not (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin and d.karar <> 'dusme' and t <= coalesce(d.istinaf_son, t))) then raise exception 'Dava kapandı.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = g.taraf and v.aktif) then raise exception 'Kurum bu arada başka bir avukat tuttu.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.avukat_id = p.id and v.aktif) then raise exception 'Aynı avukat karşı tarafı temsil edemez.'; end if;
  m := oyun.hukuk_zorunlu_temsilci(d, g.taraf);
  if m is null then raise exception 'Kurumun yetkilisi bulunamadı.'; end if;
  insert into oyun.avukat_teklifleri(dava_id, avukat_id, taraf, tutar, prim_orani, aciklama, durum, kabul_at)
  values (d.id, p.id, g.taraf, 0, 0, format('Hukuk danışmanlığı sözleşmesi #%s kapsamında görevlendirme', s.id), 'kabul', now()) returning id into tid;
  perform set_config('oyun.vekalet_kaynak', 'danismanlik', true);
  insert into oyun.avukat_vekaletleri(teklif_id, dava_id, avukat_id, muvekkil, taraf, ucret, prim_orani, sozlesme_id) values (tid, d.id, p.id, m, g.taraf, 0, 0, s.id);
  perform set_config('oyun.vekalet_kaynak', '', true);
  update oyun.avukat_teklifleri set durum = 'iptal' where dava_id = d.id and taraf = g.taraf and id <> tid and durum = 'bekliyor';
  update oyun.hukuk_gorevlendirme set durum = 'atandi', karar_at = t where id = g.id;
  perform oyun.avukat_sure_koru(d.id, g.taraf, t, 12);
  perform oyun.bildir(m, format('Dava #%s: %s danışmanlık sözleşmesi kapsamında Av. %s vekiliniz olarak görevlendirildi (ek ücret yok).', d.id, s.kurum_ad, p.kad), t);
  return jsonb_build_object('durum', 'atandi', 'dava', d.id);
end $$;

-- Ücreti kurum kasasından ödeyerek teklif kabulü (yeni ekran); eski RPC cüzdandan ödemeye devam eder
create or replace function public.avukat_teklif_karar_kurum(p_teklif bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare r jsonb;
begin
  perform set_config('oyun.ucret_kaynak', 'kurum', true);
  r := public.avukat_teklif_karar(p_teklif, p_kabul);
  perform set_config('oyun.ucret_kaynak', '', true);
  return r || jsonb_build_object('kaynak', 'kurum');
end $$;

-- Sıralamalar ve büro profili: yalnız önbellek tablolarından okunur
create or replace function public.hukuk_siralama() returns jsonb
language sql stable security definer set search_path to '' as $$
  with x as (select b.id, b.ad, oyun.kad(b.kurucu) as kurucu, i.ad as sehir, b.acilis as kurulus, b.toplam_gelir,
      coalesce(it.puan, 0) as puan, coalesce(it.kazanilan, 0) as kazanilan, coalesce(it.kaybedilen, 0) as kaybedilen,
      coalesce(it.aktif_avukat, 0) as aktif_avukat, coalesce(it.danismanlik_aktif, 0) as danismanlik_aktif, it.hesap_at
    from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
    where b.aktif and oyun.ben() is not null)
  select jsonb_build_object(
    'hesap_at', (select max(hesap_at) from x),
    'itibar', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.puan desc, q.id), '[]'::jsonb) from (select * from x order by puan desc, id limit 20) q),
    'kazanan', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.kazanilan desc, q.id), '[]'::jsonb) from (select * from x order by kazanilan desc, id limit 20) q),
    'gelir', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.toplam_gelir desc, q.id), '[]'::jsonb) from (select * from x order by toplam_gelir desc, id limit 20) q),
    'avukat_sayisi', (select coalesce(jsonb_agg(to_jsonb(q) - 'toplam_gelir' order by q.aktif_avukat desc, q.id), '[]'::jsonb) from (select * from x order by aktif_avukat desc, id limit 20) q),
    'avukatlar', (select coalesce(jsonb_agg(to_jsonb(q) order by q.puan desc, q.kad), '[]'::jsonb) from
      (select oyun.kad(k.avukat_id) as kad, (select b.ad from oyun.hukuk_burolari b where b.id = oyun.avukat_aktif_buro(k.avukat_id)) as buro,
              k.tamamlanan, k.kazanilan, case when k.tamamlanan > 0 then round(k.kazanilan * 100.0 / k.tamamlanan, 1) end as oran, k.puan
         from oyun.hukuk_avukat_karne k join oyun.avukat_ruhsat r on r.user_id = k.avukat_id and r.durum = 'aktif'
        order by k.puan desc limit 20) q))
$$;

create or replace function public.hukuk_buro_profil(p_buro bigint) returns jsonb
language sql stable security definer set search_path to '' as $$
  select jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu), 'sehir', i.ad, 'kurulus', b.acilis,
    'aktif_avukat', (select count(*) from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif'),
    'kazanilan', coalesce(it.kazanilan, 0), 'kaybedilen', coalesce(it.kaybedilen, 0), 'tamamlanan', coalesce(it.tamamlanan, 0),
    'itibar', coalesce(it.puan, 0), 'istinaf_basari', coalesce(it.istinaf_basari, 0), 'danismanlik_aktif', coalesce(it.danismanlik_aktif, 0),
    'avukatlar', (select coalesce(jsonb_agg(oyun.kad(y.avukat_id) order by (y.avukat_id = b.kurucu) desc, y.tarih), '[]'::jsonb) from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.durum = 'aktif'))
  from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
  where b.id = p_buro and b.aktif and oyun.ben() is not null
$$;

do $do$
declare f text;
begin
  foreach f in array array['hukuk_buro_panel()','hukuk_buro_kasa_cek(numeric)','hukuk_buro_prim_ode(text,numeric,text)','hukuk_buro_uye_cikar(text)','hukuk_buro_kapat()',
    'hukuk_danismanlik_teklif(text,bigint,integer,numeric,text)','hukuk_danismanlik_karar(bigint,boolean)','hukuk_danismanlik_iptal(bigint)','hukuk_danismanlik_kurumum()',
    'hukuk_gorev_teklif(bigint,bigint,text)','hukuk_gorev_yanit(bigint,boolean)','avukat_teklif_karar_kurum(bigint,boolean)','hukuk_siralama()','hukuk_buro_profil(bigint)'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated, service_role', f);
  end loop;
end $do$;
