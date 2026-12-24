-- 24.12.2026 · Destek masası düzeltmeleri (#3472 mağaza satışı durdu, #3459 avukat teklifi sayısı, #3465 kasa uyarısı)
-- 1) Haftalık satış tavanı bildirimi hiç gitmiyordu: sd_perakende_adet satışı tavanın hemen altında kestiği için
--    "sd_hafta >= sd_w" koşulu pratikte oluşmuyordu. Artık tavanın %95'i dolunca gider.
select oyun.yama_tek('oyun.eko_ticaret_tick()'::regprocedure, 'hafta_esik_20261224',
  array[
    $a$    if sd_hafta>=sd_w or sd_gun>=sd_w/7 then
      if sd_hafta>=sd_w then perform oyun.sd_hafta_tavan_bildir(mag.sirket_id,t); else perform oyun.sd_tavan_bildir(mag.sirket_id,t); end if;
      continue;
    end if;$a$
  ],
  array[
    $b$    /* hafta_esik_20261224 */ if sd_hafta>=sd_w*0.95 then perform oyun.sd_hafta_tavan_bildir(mag.sirket_id,t); end if;
    if sd_hafta>=sd_w or sd_gun>=sd_w/7 then
      if sd_hafta<sd_w*0.95 then perform oyun.sd_tavan_bildir(mag.sirket_id,t); end if;
      continue;
    end if;$b$
  ],
  array[1]);

create or replace function oyun.sd_hafta_tavan_bildir(p_sirket bigint, p_an timestamp with time zone)
 returns void language plpgsql security definer set search_path to '' as $function$
declare x record; v_ad text;
begin
  insert into oyun.sirket_denge_durum(sirket_id) values (p_sirket) on conflict (sirket_id) do nothing;
  update oyun.sirket_denge_durum set hafta_bildirim = p_an
   where sirket_id = p_sirket and (hafta_bildirim is null or hafta_bildirim < p_an - interval '3 days');
  if not found then return; end if;
  select ad into v_ad from oyun.sirketler where id = p_sirket;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = p_sirket and pay > 0 loop
    perform oyun.bildir(x.user_id, format(
      '%s son 7 günlük satış tavanına dayandı; halka satış durdu ya da çok yavaşladı. Hata yok, stoğun yerinde duruyor. 7 günü dolan eski satışlar hesaptan düştükçe satış kendiliğinden açılır. Tavanın ne kadar dolduğunu Şirketlerim › mağazan › Mal, stok ve işletme faaliyetleri ekranında görebilirsin. Sermayeyi artırırsan tavan yükselir.',
      v_ad), p_an);
  end loop;
end $function$;

-- 2) Mağaza yöneticisi satış tavanının ne kadar dolduğunu görür (yalnız okur).
create or replace function public.magaza_satis_tavani(p_sirket bigint) returns jsonb
 language plpgsql stable security definer set search_path to '' as $function$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); w numeric; hf numeric := 0; gn numeric := 0; ilk timestamptz;
  bugun timestamptz := (oyun.simdi() at time zone 'Europe/Istanbul')::date at time zone 'Europe/Istanbul';
begin
  if u is null or not (oyun.sirket_yonetici_mi(p_sirket, u)
      or exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and o.user_id = u and o.pay > 0)) then
    raise exception 'Satış tavanını yalnız şirketin yöneticisi ve ortakları görebilir.';
  end if;
  if not exists (select 1 from oyun.eko_isletmeler e where e.sirket_id = p_sirket and e.tur = 'magaza') then
    return jsonb_build_object('var', false);
  end if;
  w := oyun.sd_perakende_tavan(p_sirket, t);
  if w is null or w <= 0 then return jsonb_build_object('var', false); end if;
  select coalesce(sum(q.esd), 0), coalesce(sum(q.esd) filter (where q.donem >= bugun), 0), min(q.donem)
    into hf, gn, ilk
    from (select oyun.nk_perakende_esd(ns.ciro, ns.net_kar, coalesce(ns.isim_hakki, 0) + coalesce(ns.kar_paylasim, 0)) esd, ns.donem
            from oyun.eko_npc_satis ns
           where ns.sirket_id = p_sirket and ns.donem >= greatest(t - interval '7 days', oyun.sd_baslangic())) q;
  return jsonb_build_object('var', true, 'haftalik', w, 'hafta_dolan', round(hf), 'gunluk', round(w / 7), 'bugun_dolan', round(gn),
    'ilk_acilma', case when ilk is not null then ilk + interval '7 days' end);
end $function$;
revoke all on function public.magaza_satis_tavani(bigint) from public, anon, authenticated;
grant execute on function public.magaza_satis_tavani(bigint) to authenticated, service_role;

do $k$ begin
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('magaza_satis_tavani', 'elle') on conflict (ad) do nothing;
  end if;
end $k$;

-- 3) Ajans şirketi kâr ederken "zarar ediyor" bildirimi almasın (pazar_hesapla'da bu koşul zaten var).
select oyun.yama_tek('oyun.ajans_hesapla(bigint)'::regprocedure, 'ajans_zarar_20261224',
  array[$a$if kasa_son >= 0 and kasa_son < s.sermaye * 0.25 and (a.son_uyari$a$],
  array[$b$if kasa_son >= 0 and kasa_son < s.sermaye * 0.25 and coalesce(net, 0) < 0 /* ajans_zarar_20261224 */ and (a.son_uyari$b$],
  array[1]);

-- 4) Baro › Avukat bekleyen davalar: "N bekleyen teklif" iki tarafın toplamıydı; davalı, karşı tarafa verilen
--    teklifleri kendine gelmiş sanıyordu. Taraf taraf sayılır. Kurum davalı (şirket, bakanlık…) vekilsizse
--    "Davalı vekili aranıyor" da görünür (eskiden yalnız kişi ve parti davalıda görünüyordu).
select oyun.yama_tek('oyun.baro_durum_asil()'::regprocedure, 'baro_taraf_20261224',
  array[
    $a$      'teklif',(select count(*) from oyun.avukat_teklifleri t where t.dava_id=d.id and t.durum='bekliyor'),$a$,
    $a$(d.davali is not null or d.davali_parti is not null)$a$
  ],
  array[
    $b$      'teklif',(select count(*) from oyun.avukat_teklifleri t where t.dava_id=d.id and t.durum='bekliyor'),
      'teklif_davaci',(select count(*) from oyun.avukat_teklifleri t where t.dava_id=d.id and t.durum='bekliyor' and t.taraf='davaci'), /* baro_taraf_20261224 */
      'teklif_davali',(select count(*) from oyun.avukat_teklifleri t where t.dava_id=d.id and t.durum='bekliyor' and t.taraf='davali'),$b$,
    $b$(d.davali is not null or d.davali_parti is not null or d.davali_kurum_tur is not null)$b$
  ],
  array[1, 2]);
