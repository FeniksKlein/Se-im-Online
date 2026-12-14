-- 15.12.2026 · Ercan onayı (Destek #2358, #2327 ve kâr payı karışıklığı)
-- 1) Şube kapatma: public.sirket_sube_kapat(p_sirket, p_sube, p_onay)
--    p_onay=false → yalnız hesap (önizleme); true → kapatır.
--    İade (TTK m.541 tasfiye mantığıyla, oyun.sube_tasfiye_degeri ile aynı): kira depozitosu tam, dekorasyon/donanım %50.
--    Gider: şubenin 1 haftalık personel gideri (işçi çıkış/ihbar tazminatı) — aç-kapa döngüsünü kârsız kılar.
--    Şubeye bağlı yatırım kredisi kapanmaz; şirketin borcu olarak sürer.
--    06.12 öncesi açılmış şubede sube_hak (kazanılmış hak farkı) orantılı azalır.
-- 2) Yatırım/işletme kredisi erken kapama: kalan vadenin işlememiş faizi düşülür, %1 erken ödeme ücreti alınır
--    (bankadaki oyuncu bankası kredisiyle aynı kural). Kısmi ödeme eskisi gibi.
-- 3) sirket_finans_ozeti → 'kar_bilgi': kâr payının cüzdana mı kasaya mı gittiği, son ödeme ve son 7 gün toplamı.

-- ---------- 1) ŞUBE KAPATMA ----------
create or replace function public.sirket_sube_kapat(p_sirket bigint, p_sube bigint, p_onay boolean default false)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare uid uuid := auth.uid(); t timestamptz := oyun.simdi(); s oyun.sirketler; b oyun.sirket_il_subeleri;
  ilad text; acik text; dekor numeric := 0; depo numeric := 0; iade numeric; tazminat numeric := 0; net numeric;
  det jsonb; kredi numeric; h oyun.sube_hak;
begin
  if uid is null then raise exception 'Oturum açmalısın.'; end if;
  perform pg_advisory_xact_lock(98763, pg_catalog.hashtext(p_sirket::text));
  if p_onay then perform oyun.sirket_hesapla(p_sirket); end if;
  select * into s from oyun.sirketler where id = p_sirket and aktif for update;
  if s.id is null or not oyun.sirket_yonetici_mi(p_sirket, uid) then
    raise exception 'Şubeyi yalnızca faaliyetteki şirketin yöneticisi kapatabilir.'; end if;
  select * into b from oyun.sirket_il_subeleri where id = p_sube and sirket_id = p_sirket for update;
  if b.id is null then raise exception 'Şube bulunamadı.'; end if;
  select ad into ilad from oyun.iller where id = b.il_id;

  select h2.aciklama into acik from oyun.sirket_hareket h2
   where h2.sirket_id = b.sirket_id and h2.aciklama like (ilad || ' şubesi açılış yatırımı:%')
     and abs(extract(epoch from (b.acilis - h2.zaman))) <= 120
   order by abs(extract(epoch from (b.acilis - h2.zaman))) limit 1;
  dekor := coalesce((substring(acik from 'dekorasyon ([0-9]+)'))::numeric, 0);
  depo := coalesce((substring(acik from 'depozito ([0-9]+)'))::numeric, 0);
  iade := depo + floor(0.5 * dekor);

  begin
    select x into det from jsonb_array_elements(coalesce(oyun.pazar_tahmin(p_sirket)->'sube_detaylar', '[]'::jsonb)) x
     where (x->>'id')::bigint = b.id limit 1;
  exception when others then det := null;
  end;
  tazminat := round(greatest(0, coalesce((det->>'personel')::numeric, 0)));
  net := iade - tazminat;

  select coalesce(sum(k.kalan), 0) into kredi from oyun.yatirim_kredisi k
   where k.sirket_id = p_sirket and k.ref_id = b.id and k.durum <> 'kapandi';

  if not coalesce(p_onay, false) then
    return jsonb_build_object('onizleme', true, 'id', b.id, 'il', ilad, 'acilis', b.acilis,
      'depozito_iade', depo, 'donanim_satis', floor(0.5 * dekor), 'personel_tazminati', tazminat,
      'net', net, 'kasa', s.kasa, 'kredi_kalan', kredi,
      'haftalik_katki', coalesce((det->>'tahmini_net')::numeric, null));
  end if;

  if net < 0 and s.kasa < -net then
    raise exception 'Şubeyi kapatmak için % ₺ personel tazminatı ödenmeli; iadeler düşüldükten sonra % ₺ gerekiyor, kasada % ₺ var.',
      oyun.tl(tazminat), oyun.tl(-net), oyun.tl(s.kasa);
  end if;

  if b.acilis < '2026-12-06'::timestamptz then
    select * into h from oyun.sube_hak where sirket_id = p_sirket for update;
    if h.sirket_id is not null then
      if coalesce(h.sube_sayisi, 0) <= 1 then delete from oyun.sube_hak where sirket_id = p_sirket;
      else update oyun.sube_hak set fark = round(fark * (sube_sayisi - 1)::numeric / sube_sayisi), sube_sayisi = sube_sayisi - 1
            where sirket_id = p_sirket; end if;
    end if;
  end if;

  delete from oyun.sirket_il_subeleri where id = b.id;
  update oyun.sirketler set kasa = kasa + net, son_islem = t where id = p_sirket;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
  values (p_sirket, t, net, pg_catalog.format('%s şubesi kapatıldı: depozito iadesi %s, donanım satışı %s (%%50), personel tazminatı -%s.',
            ilad, oyun.tl(depo), oyun.tl(floor(0.5 * dekor)), oyun.tl(tazminat)), 0, tazminat, 0);
  return jsonb_build_object('tamam', true, 'il', ilad, 'net', net, 'kasa', s.kasa + net, 'kredi_kalan', kredi);
end $function$;
grant execute on function public.sirket_sube_kapat(bigint, bigint, boolean) to authenticated;

-- ---------- 2) YATIRIM KREDİSİ ERKEN KAPAMA ----------
create or replace function oyun.yatirim_erken_kapama(k oyun.yatirim_kredisi, t timestamptz)
 returns jsonb
 language plpgsql
 stable
 set search_path to ''
as $function$
declare gun numeric; islemeyen numeric; borc numeric; ucret numeric;
begin
  if k.durum = 'kapandi' or k.kalan <= 0 then return null; end if;
  gun := least(k.vade_gun, greatest(0, extract(epoch from (t - k.acilis)) / 86400.0));
  if gun >= k.vade_gun then
    return jsonb_build_object('tutar', k.kalan, 'indirim', 0, 'ucret', 0);
  end if;
  -- Faiz günlere eşit yayılır; henüz işlememiş (gelecek günlerin) faizi düşülür.
  islemeyen := round(greatest(0, k.toplam - k.anapara) * (1 - gun / k.vade_gun));
  borc := greatest(k.gecikmis, k.kalan - islemeyen);
  ucret := round(borc * 0.01);
  borc := least(k.kalan, borc + ucret);
  return jsonb_build_object('tutar', borc, 'indirim', k.kalan - borc, 'ucret', ucret);
end $function$;

create or replace function public.yatirim_kredisi_ode(p_kredi bigint, p_tutar numeric default null::numeric)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); k oyun.yatirim_kredisi; s oyun.sirketler; tutar numeric; kalan_yeni numeric; gec_yeni numeric;
  ek jsonb; kapat boolean := false; indirim numeric := 0;
begin
  select * into k from oyun.yatirim_kredisi where id = p_kredi for update;
  if k.id is null or k.durum = 'kapandi' then raise exception 'Açık yatırım kredisi bulunamadı.'; end if;
  if not oyun.sirket_yonetici_mi(k.sirket_id, u) then raise exception 'Krediyi yalnız şirket yöneticisi ödeyebilir.'; end if;
  perform pg_advisory_xact_lock(98763, pg_catalog.hashtext(k.sirket_id::text));
  select * into s from oyun.sirketler where id = k.sirket_id for update;
  ek := oyun.yatirim_erken_kapama(k, t); /*YK_ERKEN_20261215*/
  if p_tutar is null or round(p_tutar) >= (ek->>'tutar')::numeric then
    kapat := true; tutar := (ek->>'tutar')::numeric; indirim := (ek->>'indirim')::numeric;
  else
    tutar := round(least(p_tutar, k.kalan));
  end if;
  if tutar < 1 then raise exception 'Geçerli bir tutar gir.'; end if;
  if s.kasa < tutar then raise exception 'Şirket kasasında yeterli para yok (% ₺ gerekli, kasada % ₺).', oyun.tl(tutar), oyun.tl(s.kasa); end if;
  if kapat then kalan_yeni := 0; gec_yeni := 0;
  else kalan_yeni := k.kalan - tutar; gec_yeni := greatest(0, k.gecikmis - tutar); end if;
  update oyun.sirketler set kasa = kasa - tutar, son_islem = t where id = k.sirket_id;
  update oyun.yatirim_kredisi set kalan = kalan_yeni, gecikmis = gec_yeni,
    durum = case when kalan_yeni <= 0 then 'kapandi' when gec_yeni > 0 then 'gecikmede' else 'aktif' end,
    kapanis = case when kalan_yeni <= 0 then t end where id = k.id;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
  values (k.sirket_id, t, -tutar,
    case when kapat and indirim > 0 then format('Yatırım kredisi #%s erken kapatıldı (%s): %s ₺ faiz indirimi, %s ₺ erken ödeme ücreti dahil', k.id, k.amac, oyun.tl(indirim), oyun.tl((ek->>'ucret')::numeric))
         else format('Yatırım kredisi #%s ödemesi (%s)', k.id, k.amac) end, 0, 0, 0);
  return jsonb_build_object('tamam', true, 'kalan', kalan_yeni, 'kapandi', kalan_yeni <= 0, 'odenen', tutar, 'indirim', indirim);
end $function$;

do $$
declare d text := pg_get_functiondef('public.yatirim_kredisi_panel'::regproc);
  eski text := '''odenen_gun'', least(k.vade_gun, k.odenen_taksit))';
begin
  if position('YK_ERKEN_20261215' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, eski, ''))) / length(eski) <> 1 then raise exception 'yatirim_kredisi_panel: eşleşme yok'; end if;
  d := replace(d, eski, '''odenen_gun'', least(k.vade_gun, k.odenen_taksit), /*YK_ERKEN_20261215*/ ''erken_kapama'', oyun.yatirim_erken_kapama(k, oyun.simdi()))');
  execute d;
end $$;

-- ---------- 3) KÂR PAYI BİLGİSİ ----------
do $$
declare d text := pg_get_functiondef('public.sirket_finans_ozeti'::regproc);
  eski text := '''islemler'',coalesce((';
begin
  if position('KAR_BILGI_20261215' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, eski, ''))) / length(eski) <> 1 then raise exception 'sirket_finans_ozeti: eşleşme yok'; end if;
  d := replace(d, eski, $r$'kar_bilgi', /*KAR_BILGI_20261215*/ jsonb_build_object(
      'kar_kasada', coalesce((SELECT o.kar_kasada FROM oyun.sirket_ortaklari o WHERE o.sirket_id=s.id AND o.user_id=uid), false),
      'son', (SELECT jsonb_build_object('tutar', hh.tutar, 'zaman', hh.zaman) FROM oyun.hesap_hareket hh
               WHERE hh.user_id=uid AND hh.zaman > oyun.simdi() - interval '30 days' AND hh.tur='sirket'
                 AND left(hh.aciklama, length(s.ad) + 20) = s.ad || ' günlük net kâr payı'
               ORDER BY hh.zaman DESC LIMIT 1),
      'son7', (SELECT coalesce(sum(hh.tutar), 0) FROM oyun.hesap_hareket hh
               WHERE hh.user_id=uid AND hh.zaman > oyun.simdi() - interval '7 days' AND hh.tur='sirket'
                 AND left(hh.aciklama, length(s.ad) + 20) = s.ad || ' günlük net kâr payı')),
    'islemler',coalesce(($r$);
  execute d;
end $$;
