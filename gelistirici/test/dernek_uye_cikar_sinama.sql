-- Dernekten üye çıkarma sınaması. zz_20261228_dernek_uye_cikar.sql'in hemen ardından, AYNI işlemde çalışır; yaptığı her şeyi geri alır.
-- Beklenmeyen sonuçta hata verir (kurulum da geri alınır).
do $sinama$
declare d oyun.dernekler; t timestamptz := oyun.simdi(); yk uuid; u1 uuid; u2 uuid; r jsonb; n0 int; sinir int; cid bigint; x record; s text;
begin
  select q.* into d from oyun.dernekler q join oyun.profiller b on b.id = q.baskan and not b.yasakli
   where not q.kapali and (select count(*) from oyun.dernek_uyeler m where m.dernek_id = q.id) between 12 and 40
     and exists (select 1 from oyun.dernek_uyeler m join oyun.profiller p on p.id = m.user_id and not p.yasakli where m.dernek_id = q.id and m.rol = 'yonetim')
     and not exists (select 1 from oyun.sos_dernek_secim z where z.dernek_id = q.id and z.durum = 'acik') order by q.id limit 1;
  select m.user_id into yk from oyun.dernek_uyeler m join oyun.profiller p on p.id = m.user_id and not p.yasakli where m.dernek_id = d.id and m.rol = 'yonetim' limit 1;
  select m.user_id into u1 from oyun.dernek_uyeler m join oyun.profiller p on p.id = m.user_id and not p.yasakli where m.dernek_id = d.id and m.rol = 'uye' order by m.katilim limit 1;
  select m.user_id into u2 from oyun.dernek_uyeler m join oyun.profiller p on p.id = m.user_id and not p.yasakli where m.dernek_id = d.id and m.rol = 'uye' order by m.katilim desc limit 1;
  if d.id is null or yk is null or u1 is null or u2 is null or u1 = u2 then raise exception 'SINAMA: örnek dernek bulunamadı'; end if;
  select count(*) into n0 from oyun.dernek_uyeler where dernek_id = d.id;
  begin
    -- 1) Üye ve kurul üyesi çıkaramaz, listeyi göremez
    for x in select unnest(array[u2, yk]) as id loop
      perform set_config('request.jwt.claims', json_build_object('sub', x.id, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', x.id::text, true);
      begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'duzen'); raise exception 'SINAMA 1'; exception when others then if sqlerrm not like '%yalnız derneğin başkanı%' then raise; end if; end;
      begin perform public.dernek_cikarilanlar(d.id); raise exception 'SINAMA 1b'; exception when others then if sqlerrm not like '%yalnız derneğin başkanı%' then raise; end if; end;
    end loop;
    -- 2) Başkan: kendisi, geçersiz neden, açıklamasız "diğer", uygunsuz açıklama
    perform set_config('request.jwt.claims', json_build_object('sub', d.baskan, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', d.baskan::text, true);
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(d.baskan), 'duzen'); raise exception 'SINAMA 2'; exception when others then if sqlerrm not like 'Kendini çıkaramazsın%' then raise; end if; end;
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'yok'); raise exception 'SINAMA 2b'; exception when others then if sqlerrm not like 'Çıkarma nedenini%' then raise; end if; end;
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'diger', ' '); raise exception 'SINAMA 2c'; exception when others then if sqlerrm not like '%kısaca yazmalısın%' then raise; end if; end;
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'diger', 'sen bir şerefsizsin'); raise exception 'SINAMA 2d'; exception when others then if sqlerrm not like '%uygunsuz%' then raise; end if; end;
    -- 3) Genel kurul sürerken çıkarılamaz
    begin
      insert into oyun.sos_dernek_secim(dernek_id, bas, aday_bit, oy_bit) values (d.id, t, t + interval '1 hour', t + interval '2 hours');
      begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'duzen'); raise exception 'SINAMA 3'; exception when others then if sqlerrm not like 'Genel kurul sürerken%' then raise; end if; end;
      raise exception 'GERI';
    exception when others then if sqlerrm <> 'GERI' then raise; end if; end;
    -- 4) Üyeyi çıkarır; destek başvurusu kapanır, bildirim gider, geri dönemez
    delete from oyun.dernek_uye_destek where basvuran = u1 and durum = 'bekliyor';
    insert into oyun.dernek_uye_destek(dernek_id, basvuran, tur, tutar, aciklama, durum, basvuru) values (d.id, u1, 'ihtiyac', 500, 'Sınama başvurusu, geri alınacak.', 'bekliyor', t);
    r := public.dernek_uye_cikar(d.id, oyun.kad(u1), 'diger', 'Toplantı   kararı.');
    if exists (select 1 from oyun.dernek_uyeler where dernek_id = d.id and user_id = u1) or jsonb_array_length(r -> 'uyeler') <> n0 - 1 then raise exception 'SINAMA 4'; end if;
    if exists (select 1 from oyun.dernek_uye_destek where basvuran = u1 and durum = 'bekliyor') then raise exception 'SINAMA 4b'; end if;
    select metin into s from oyun.bildirimler where user_id = u1 order by id desc limit 1;
    if s not like '%Neden: Toplantı kararı. 30 gün%' then raise exception 'SINAMA 4c %', s; end if;
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(u1), 'duzen'); raise exception 'SINAMA 4d'; exception when others then if sqlerrm not like '%üyesi değil%' then raise; end if; end;
    begin insert into oyun.dernek_davet(dernek_id, davetli, davet_eden, zaman, son) values (d.id, u1, d.baskan, t, t + interval '1 day'); raise exception 'SINAMA 4e'; exception when others then if sqlerrm not like '%davet edilemez%' then raise; end if; end;
    begin insert into oyun.dernek_yk_teklif(dernek_id, hedef, gorev, teklif_eden, zaman, son, durum) values (d.id, u1, 'uye', d.baskan, t, t + interval '1 day', 'bekliyor'); raise exception 'SINAMA 4f'; exception when others then if sqlerrm not like '%davet edilemez%' then raise; end if; end;
    perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u1::text, true);
    begin perform public.dernek_katil(d.id); raise exception 'SINAMA 4g'; exception when others then if sqlerrm not like 'Bu dernekten çıkarıldın%' then raise; end if; end;
    -- 5) Kurul üyesi çıkınca görevi ve il başkanlığı düşer
    perform set_config('request.jwt.claims', json_build_object('sub', d.baskan, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', d.baskan::text, true);
    perform public.dernek_uye_cikar(d.id, oyun.kad(yk), 'pasif');
    if exists (select 1 from oyun.dernek_yk_gorev where dernek_id = d.id and user_id = yk) or exists (select 1 from oyun.dernek_sube where dernek_id = d.id and il_baskani = yk) then raise exception 'SINAMA 5'; end if;
    -- 6) Liste, izin, yeniden üyelik
    r := public.dernek_cikarilanlar(d.id); sinir := (r ->> 'sinir')::int;
    if jsonb_array_length(r -> 'liste') <> 2 or (r ->> 'kalan')::int <> sinir - 2 or sinir <> 5 then raise exception 'SINAMA 6 %', r; end if;
    select id into cid from oyun.dernek_cikarma where dernek_id = d.id and user_id = u1;
    r := public.dernek_cikarma_kaldir(cid);
    if jsonb_array_length(r -> 'liste') <> 1 then raise exception 'SINAMA 6b %', r; end if;
    insert into oyun.dernek_uyeler(dernek_id, user_id, rol, katilim) values (d.id, u1, 'uye', t);
    -- 7) Süre dolunca engel kendiliğinden kalkar
    update oyun.dernek_cikarma set engel_bitis = t - interval '1 minute' where dernek_id = d.id and user_id = yk;
    insert into oyun.dernek_uyeler(dernek_id, user_id, rol, katilim) values (d.id, yk, 'uye', t);
    -- 8) Günlük sınır
    insert into oyun.dernek_cikarma(dernek_id, user_id, neden, zaman, engel_bitis) select d.id, yk, 'istek', t, t from generate_series(1, 3);
    begin perform public.dernek_uye_cikar(d.id, oyun.kad(u2), 'duzen'); raise exception 'SINAMA 8'; exception when others then if sqlerrm not like '%en çok 5 üye%' then raise; end if; end;
    raise exception 'SINAMA_TAMAM';
  exception when others then if sqlerrm <> 'SINAMA_TAMAM' then raise; end if;
  end;
  perform set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  if exists (select 1 from oyun.dernek_cikarma) or (select count(*) from oyun.dernek_uyeler where dernek_id = d.id) <> n0 then raise exception 'SINAMA geri alınamadı'; end if;
end $sinama$;
