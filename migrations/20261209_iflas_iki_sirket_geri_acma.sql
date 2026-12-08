-- 09.12.2026 TEK SEFERLİK (Ercan onayı; kurulum dosyasına girmez): 07.12'de konkordato süresi verilmeden batan iki şirket,
-- batış anındaki gerçek kasa açığı ve KREDİ BORÇLARIYLA yeniden açılır, konkordatoya girer.
--   MSY İNŞAAT (#365): kasa -5.678 ₺ · Milli İnşaat LTD. ŞTİ. (#215): 24.269 - 7.459 - 9.724 - 7.446 = -360 ₺
do $geri$
declare t timestamptz := oyun.simdi(); r record; x record; en jsonb; n int; borc numeric;
begin
  for r in select * from (values (365::bigint, -5678::numeric), (215, -360)) v(id, acik) loop
    perform 1 from oyun.sirketler where id = r.id and not aktif and kasa = 0 for update;
    if not found then raise exception 'Şirket % beklenen durumda değil', r.id; end if;
    update oyun.sirketler set aktif = true, kasa = r.acik, son_islem = t,
      sonraki_kazanc = sonraki_kazanc + (floor(extract(epoch from (t - sonraki_kazanc)) / 86400) + 1) * interval '1 day' where id = r.id;
    update oyun.yatirim_kredisi set durum = case when gecikmis > 0 then 'gecikmede' else 'aktif' end, kapanis = null,
      son_tahsil = (t at time zone 'Europe/Istanbul')::date
     where sirket_id = r.id and durum = 'kapandi' and kalan > 0 and kapanis = '2026-12-07 21:17:01.062228+00';
    get diagnostics n = row_count;
    select sum(kalan) into borc from oyun.yatirim_kredisi where sirket_id = r.id and durum <> 'kapandi';
    en := oyun.pazar_en_iyi(r.id, t);
    update oyun.pazar_sirket set fiyat = (en->>'fiyat')::int, kalite = (en->>'kalite')::int where sirket_id = r.id and otopilot and en is not null;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
      values (r.id, t, 0, format('Yönetim kararı: iflas kaldırıldı, şirket %s ₺ kredi borcu ve satılmamış konutlarıyla yeniden açıldı.', oyun.tl(borc)), 0, 0, 0);
    for x in select o.user_id, s.ad from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id where o.sirket_id = r.id loop
      perform oyun.bildir(x.user_id, format('%s yeniden açıldı: kasası eksiye düşen şirketin süre verilmeden batması düzeltildi. Payın, şirketin satılmamış konutları ve %s ₺ kredi borcu geri geldi.', x.ad, oyun.tl(borc)), t);
    end loop;
    perform oyun.konkordato_baslat(r.id, null, t);
  end loop;
end $geri$;
