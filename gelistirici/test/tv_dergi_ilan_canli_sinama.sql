-- TV/dergi ilan satışı sınaması (canlıda çalışır, bütün verisi geri alınır; tutmazsa hata verir).
-- KENDİNİ SINAMA (veriler geri alınır; bir adım tutmazsa bütün güncelleme iptal olur)
do $t$
declare s uuid; a uuid; b uuid; x text; k bigint; g bigint; r jsonb; il bigint; tk bigint; m text; pa numeric; ps numeric;
begin
  begin
    foreach x in array array['tv','dergi'] loop
      if x = 'tv' then select t.id, t.sahip into k, s from oyun.tv_kanal t join oyun.profiller p on p.id = t.sahip and not p.yasakli and not p.yonetici
          where t.aktif and t.kasa between 10000 and 300000 and not exists (select 1 from oyun.tv_program pr where pr.kanal_id = t.id and pr.durum = 'canli') order by t.id limit 1;
      else select t.id, t.sahip into k, s from oyun.karikatur_dergi t join oyun.profiller p on p.id = t.sahip and not p.yasakli and not p.yonetici where t.aktif order by t.kasa desc limit 1; end if;
      select c.user_id into a from oyun.cuzdan c join oyun.profiller p on p.id = c.user_id where c.para > 2000000 and p.id <> s and not p.yasakli and not p.yonetici and p.son_gorulme > now() - interval '2 days'
         and not exists (select 1 from oyun.tv_kanal z where z.sahip = p.id) and not exists (select 1 from oyun.karikatur_dergi z where z.sahip = p.id) and not oyun.iliskili(s, p.id) order by c.para desc limit 1;
      select c.user_id into b from oyun.cuzdan c join oyun.profiller p on p.id = c.user_id where c.para > 1500000 and p.id not in (a, s) and not p.yasakli and not p.yonetici and p.son_gorulme > now() - interval '2 days'
         and not exists (select 1 from oyun.tv_kanal z where z.sahip = p.id) and not exists (select 1 from oyun.karikatur_dergi z where z.sahip = p.id) and not oyun.iliskili(a, p.id) order by c.para desc limit 1;
      update oyun.cuzdan set para = para + 20000 where user_id = s;
      perform set_config('request.jwt.claims', json_build_object('sub', s, 'role', 'authenticated')::text, true);
      if jsonb_array_length(public.ilan_varliklarim()->(case x when 'tv' then 'tvler' else 'dergiler' end)) <> 1 then raise exception '% varlık listesi', x; end if;
      r := public.ilan_ver(jsonb_build_object('varlik', x, 'id', k, 'baslik', 'Sınama satılık', 'fiyat', 400000)); il := (r->>'id')::bigint;
      if x = 'tv' then
        begin perform public.tv_kasa(k, 'cek', 1000); m := 'GEÇTİ'; exception when others then m := sqlerrm; end;
        if m not like '%satılıkken%' then raise exception 'tv kasa kilidi: %', m; end if;
        if public.tv_kanal_detay(k)->'satilik'->>'id' <> il::text then raise exception 'tv satilik'; end if;
      elsif public.dergi_raf()->'benim'->'satilik'->>'id' <> il::text then raise exception 'dergi satilik'; end if;
      perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
      if public.ilan_meydani(jsonb_build_object('kategori', x))->>'toplam' <> '1' then raise exception '% kategori', x; end if;
      r := public.ilan_detay(il);
      if jsonb_array_length(r->'bilgi') < 8 or (r->>'satici_harc_oran') <> '2' or r::text like '%[null%' then raise exception '% detay %', x, r->'bilgi'; end if;
      raise notice '%: % · %', x, r->>'ozellik', r->'bilgi';
      if x = 'tv' then
        insert into oyun.tv_program(kanal_id, sunucu, tur, baslik, bas, bit, durum, olusturan, olusturma, gercek_bas) values (k, s, 'haber', 'sınama', now(), now() + interval '1 hour', 'canli', s, now(), now()) returning id into g;
        begin perform public.ilan_hemen_al(il, 400000); m := 'GEÇTİ'; exception when others then m := sqlerrm; end;
        if m not like '%canlı yayın%' then raise exception 'canlı yayın kilidi: %', m; end if;
        update oyun.tv_program set durum = 'planli', gercek_bas = null, bas = now() + interval '1 day', bit = now() + interval '25 hours' where id = g;
      end if;
      select para into pa from oyun.cuzdan where user_id = a; select para into ps from oyun.cuzdan where user_id = s;
      perform public.ilan_hemen_al(il, 400000);
      if (select sahip from oyun.medya_kurum(x, k)) <> a or pa - (select para from oyun.cuzdan where user_id = a) <> 400000 or (select para from oyun.cuzdan where user_id = s) - ps <> 392000 then raise exception '% satış tutarları', x; end if;
      if x = 'tv' and (select sunucu from oyun.tv_program where id = g) <> a then raise exception 'planlı program sunucusu'; end if;
      il := (public.ilan_ver(jsonb_build_object('varlik', x, 'id', k, 'baslik', 'Sınama ikinci', 'fiyat', 400000))->>'id')::bigint;
      perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
      tk := (public.ilan_teklif_ver(il, 300000, null)->>'teklif')::bigint;
      perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
      perform public.ilan_teklif_yanit(tk, 'kabul');
      if (select sahip from oyun.medya_kurum(x, k)) <> b then raise exception '% teklif kabul', x; end if;
      begin perform public.ilan_hemen_al(il, 400000); m := 'GEÇTİ'; exception when others then m := sqlerrm; end;
      if m not like '%yayında değil%' then raise exception '% ikinci satış: %', x, m; end if;
      perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
      begin perform oyun.ilan_medya_alici(x, b); m := 'GEÇTİ'; exception when others then m := sqlerrm; end;
      if m not like 'Zaten bir%' then raise exception '% alıcı sınırı: %', x, m; end if;
    end loop;
    raise exception 'SINAMA_TAMAM';
  exception when others then
    if sqlerrm <> 'SINAMA_TAMAM' then raise exception 'Sınama tutmadı: %', sqlerrm; end if;
  end;
end $t$;
