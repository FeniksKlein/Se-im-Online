-- Müzik sektörü: canlıda GERİ ALINAN uçtan uca deneme (modül aynı işlemde kurulduktan sonra). Sonunda bilerek hata fırlatır.
do $t$
declare u uuid[]; res jsonb := '{}'; k bigint; i1 bigint; i2 bigint; i3 bigint; eid bigint; lid bigint; j jsonb; b numeric[];
begin
  update oyun.sn_ayar set aktif = true;
  select array_agg(z.id) into u from (select p.id from oyun.profiller p where not p.yasakli and not p.yonetici and p.olusturma < now() - interval '15 days' order by oyun.kidem_puani(p.id) desc limit 4) z;
  update oyun.cuzdan set para = para + 200000000 where user_id = any(u);
  k := oyun.sn_kurulus_ac(u[1], 'menajer', 'Deneme Menajer Zx', 35::smallint, 1e9); select isletme_id into i1 from oyun.sn_kurulus where id = k;
  k := oyun.sn_kurulus_ac(u[2], 'muzik_yapim', 'Deneme Plak Zx', 35::smallint, 1e9); select isletme_id into i2 from oyun.sn_kurulus where id = k;
  k := oyun.sn_kurulus_ac(u[3], 'muzik_platform', 'Deneme Dinle Zx', 35::smallint, 1e9); select isletme_id into i3 from oyun.sn_kurulus where id = k;
  res := res || jsonb_build_object('isletme', (select jsonb_agg(jsonb_build_object('tur', tur, 'bedel', bedel, 'kasa', kasa, 'gider', oyun.sn_gunluk_gider(x), 'sunucu', sunucu) order by id) from oyun.sn_isletme x));
  perform oyun.sn_para_islem(u[1], 'sermaye', jsonb_build_object('isletme', i1, 'tutar', 5000000));
  perform oyun.sn_para_islem(u[2], 'sermaye', jsonb_build_object('isletme', i2, 'tutar', 8000000));
  res := res || jsonb_build_object('yatirim', jsonb_build_array(oyun.mzk_yatirim_islem(u[2], 'studyo_ac', jsonb_build_object('isletme', i2)), oyun.mzk_yatirim_islem(u[2], 'ekipman_al', jsonb_build_object('isletme', i2, 'ekipman', 'ses')),
    oyun.mzk_yatirim_islem(u[2], 'ekipman_al', jsonb_build_object('isletme', i2, 'ekipman', 'kamera')), oyun.mzk_yatirim_islem(u[3], 'm_sunucu_al', jsonb_build_object('isletme', i3))));
  perform oyun.mzk_sarkici_islem(u[4], 'basvur', jsonb_build_object('menajer', i1, 'tur', 'pop'));
  perform oyun.mzk_sarkici_islem(u[1], 'menajer_karar', jsonb_build_object('sarkici', u[4], 'kabul', true));
  perform oyun.mzk_sarkici_islem(u[4], 'egitim', '{}'::jsonb);
  update oyun.mzk_sarkici set durum = 'aktif', yildiz = 40 where user_id = u[4];
  j := oyun.mzk_eser_islem(u[4], 'eser_ac', jsonb_build_object('ad', 'Deneme Şarkısı Zx', 'tip', 'single', 'sozler', 'Bu bir deneme şarkısının sözleridir, yalnız sınama için yazıldı ve geri alınacak.'));
  eid := (j ->> 'eser')::bigint;
  b := (select oyun.mzk_anlasma_bant(x, 3, true) from oyun.sn_isletme x where id = i2);
  perform oyun.mzk_eser_islem(u[1], 'teklif', jsonb_build_object('eser', eid, 'yapim', i2, 'gun', 3, 'klip', true, 'ucret', b[2]));
  perform oyun.mzk_eser_islem(u[2], 'teklif_cevap', jsonb_build_object('eser', eid, 'kabul', true));
  res := res || jsonb_build_object('anlasma_bant', to_jsonb(b), 'eser1', (select jsonb_build_object('ucret', ucret, 'maliyet', maliyet, 'durum', durum) from oyun.mzk_eser where id = eid));
  update oyun.mzk_eser set kayit_bit = now() - interval '1 minute' where id = eid;
  perform oyun.mzk_kayit_bitir(eid);
  b := (select oyun.mzk_lisans_bant(kalite, tip) from oyun.mzk_eser where id = eid);
  perform oyun.mzk_eser_islem(u[3], 'lisans_teklif', jsonb_build_object('eser', eid, 'isletme', i3, 'bedel', b[1]));
  select id into lid from oyun.mzk_lisans where eser_id = eid;
  perform oyun.mzk_eser_islem(u[2], 'lisans_cevap', jsonb_build_object('lisans', lid, 'kabul', true));
  res := res || jsonb_build_object('kalite', (select kalite from oyun.mzk_eser where id = eid), 'lisans_bant', to_jsonb(b));
  j := oyun.mzk_gun_kapat(current_date);
  res := res || jsonb_build_object('gun', j, 'tahmin_200', oyun.mzk_konser_islem(u[1], 'konser_tahmin', jsonb_build_object('isletme', i1, 'sarkici', u[4], 'il', 35, 'bilet', 200)) -> 'tahmin',
    'tahmin_600', oyun.mzk_konser_islem(u[1], 'konser_tahmin', jsonb_build_object('isletme', i1, 'sarkici', u[4], 'il', 35, 'bilet', 600)) -> 'tahmin');
  perform oyun.mzk_konser_islem(u[1], 'konser_kur', jsonb_build_object('isletme', i1, 'sarkici', u[4], 'il', 35, 'bilet', 300, 'zaman', now() + interval '13 hours'));
  update oyun.mzk_konser set zaman = now() - interval '1 minute';
  perform oyun.mzk_konser_bitir((select id from oyun.mzk_konser limit 1));
  begin perform oyun.mzk_konser_islem(u[1], 'vali_bedel', jsonb_build_object('il', 35, 'bedel', 300000)); res := res || '{"vali":"VALI OLMAYAN AYARLADI"}'::jsonb; exception when others then res := res || jsonb_build_object('vali', sqlerrm); end;
  perform oyun.mzk_hafta_kapat(current_date + 1);
  res := res || jsonb_build_object('tick', oyun.mzk_tick(), 'sn_tick', oyun.sn_tick());
  res := res || jsonb_build_object('konser', (select jsonb_build_object('seyirci', seyirci, 'ciro', ciro, 'mekan', mekan_bedel) from oyun.mzk_konser limit 1), 'kasa', (select jsonb_object_agg(tur, kasa) from oyun.sn_isletme),
    'sarkici', (select jsonb_build_object('yildiz', yildiz, 'eser', eser, 'dinlenme', dinlenme, 'liste', liste_hafta) from oyun.mzk_sarkici), 'sarkici_gelir', (select jsonb_agg(jsonb_build_object('t', tutar, 'a', aciklama)) from oyun.hesap_hareket where user_id = u[4] and tur = 'muzik'),
    'liste', (select veri from oyun.mzk_hafta limit 1));
  perform set_config('request.jwt.claims', json_build_object('sub', u[4], 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', u[4]::text, true);
  j := public.muzik_durum(); res := res || jsonb_build_object('durum_anahtar', (select jsonb_agg(x) from jsonb_object_keys(j) x), 'eserlerim', j -> 'eserlerim', 'vali_kutu', j -> 'vali', 'sozler', public.muzik_islem('sozler', jsonb_build_object('eser', eid)) ->> 'ad');
  perform set_config('request.jwt.claims', json_build_object('sub', u[1], 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', u[1]::text, true);
  res := res || jsonb_build_object('menajer_panel', (select jsonb_agg(x) from jsonb_object_keys(public.muzik_isletme(i1)) x));
  perform set_config('request.jwt.claims', json_build_object('sub', u[2], 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', u[2]::text, true);
  res := res || jsonb_build_object('yapim_panel', public.muzik_isletme(i2) - 'hareket' - 'ortaklar' - 'eserler');
  perform set_config('request.jwt.claims', json_build_object('sub', u[3], 'role', 'authenticated')::text, true); perform set_config('request.jwt.claim.sub', u[3]::text, true);
  res := res || jsonb_build_object('platform_panel', public.muzik_isletme(i3) - 'hareket' - 'ortaklar');
  raise exception 'SONUC %', res;
end $t$;
