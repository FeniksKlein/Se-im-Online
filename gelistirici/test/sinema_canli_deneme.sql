-- Sinema ve Dizi sektörü: canlıda GERİ ALINAN uçtan uca deneme. Modül dosyası aynı işlemde çalıştırıldıktan sonra yürütülür;
-- sonunda bilerek hata fırlatır (SONUC ...), böylece bütün işlem geri alınır ve hiçbir oyuncu verisi değişmez.
do $t$
declare u uuid[]; res jsonb := '{}'; k bigint; i1 bigint; i2 bigint; i3 bigint; i4 bigint; fid bigint; lid bigint; j jsonb; n int; b numeric[];
begin
  update oyun.sn_ayar set aktif = true;
  select array_agg(z.id) into u from (select p.id from oyun.profiller p where not p.yasakli and not p.yonetici and p.olusturma < now() - interval '15 days'
     and not exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.bit is null and m.tur in ('cb','bakan','cb_yardimcisi')) order by oyun.kidem_puani(p.id) desc limit 7) z;
  update oyun.cuzdan set para = para + 200000000 where user_id = any(u);
  res := res || jsonb_build_object('kidem', (select jsonb_agg(oyun.kidem_puani(x2)) from unnest(u) x2),
    'bedel', jsonb_build_object('yapim', oyun.sn_bedel('yapim'), 'ajans', oyun.sn_bedel('ajans'), 'platform', oyun.sn_bedel('platform'), 'sinema35', oyun.sn_bedel('sinema', 35::smallint), 'sinema34', oyun.sn_bedel('sinema', 34::smallint), 'sinema62', oyun.sn_bedel('sinema', 62::smallint),
      'il35', round(oyun.sn_il_seyirci(35::smallint)), 'il34', round(oyun.sn_il_seyirci(34::smallint)), 'il62', round(oyun.sn_il_seyirci(62::smallint))));
  k := oyun.sn_kurulus_ac(u[1], 'yapim', 'Deneme Yapim Zx', 35::smallint, 1e9); select isletme_id into i1 from oyun.sn_kurulus where id = k;
  k := oyun.sn_kurulus_ac(u[2], 'ajans', 'Deneme Ajans Zx', 35::smallint, 1e9); select isletme_id into i2 from oyun.sn_kurulus where id = k;
  k := oyun.sn_kurulus_ac(u[3], 'sinema', 'Deneme Sinema Zx', 35::smallint, 1e9); select isletme_id into i3 from oyun.sn_kurulus where id = k;
  k := oyun.sn_kurulus_ac(u[4], 'platform', 'Deneme Platform Zx', 35::smallint, 1e9); select isletme_id into i4 from oyun.sn_kurulus where id = k;
  res := res || jsonb_build_object('isletme', (select jsonb_agg(jsonb_build_object('tur', tur, 'bedel', bedel, 'kasa', kasa, 'gider', oyun.sn_gunluk_gider(x)) order by id) from oyun.sn_isletme x));
  perform oyun.sn_para_islem(u[1], 'sermaye', jsonb_build_object('isletme', i1, 'tutar', 10000000));
  for n in 5..7 loop
    perform oyun.sn_aktor_islem(u[n], 'basvur', jsonb_build_object('ajans', i2));
    perform oyun.sn_aktor_islem(u[2], 'ajans_karar', jsonb_build_object('aktor', u[n], 'kabul', true));
    perform oyun.sn_aktor_islem(u[n], 'egitim', '{}'::jsonb);
  end loop;
  update oyun.sn_aktor set durum = 'aktif', yapim = 4, yildiz = 60, puan_top = 28 where user_id = any(u[5:7]);
  j := oyun.sn_yapim_islem(u[1], 'film_ac', jsonb_build_object('isletme', i1, 'ad', 'Deneme Filmi Zx', 'tur', 'siyasi_gerilim', 'sure', '5', 'ekipman', '1', 'mekan', 'doga', 'kadro', 500000));
  fid := (j ->> 'film')::bigint;
  for n in 1..3 loop perform oyun.sn_yapim_islem(u[1], 'rol_teklif', jsonb_build_object('film', fid, 'no', n, 'aktor', u[4 + n])); perform oyun.sn_rol_cevap(u[4 + n], fid, n, true); end loop;
  perform oyun.sn_yapim_islem(u[1], 'figuran', jsonb_build_object('film', fid, 'no', 4)); perform oyun.sn_yapim_islem(u[1], 'figuran', jsonb_build_object('film', fid, 'no', 5));
  res := res || jsonb_build_object('puan_tahmin', (select oyun.sn_puan_tahmin(f) from oyun.sn_film f where f.id = fid));
  j := oyun.sn_yapim_islem(u[1], 'cekim_baslat', jsonb_build_object('film', fid));
  res := res || jsonb_build_object('cekim', j, 'kadro_butce', (select kadro_butce from oyun.sn_film where id = fid));
  update oyun.sn_film set cekim_bit = now() - interval '1 minute' where id = fid;
  perform oyun.sn_cekim_bitir(fid);
  res := res || jsonb_build_object('puan', (select puan from oyun.sn_film where id = fid), 'aktor_odeme', (select jsonb_agg(tutar) from oyun.hesap_hareket where user_id = any(u[5:7]) and tur = 'sinema' and tutar > 0),
    'ajans_kasa', (select kasa from oyun.sn_isletme where id = i2));
  perform oyun.sn_yapim_islem(u[1], 'vizyon', jsonb_build_object('film', fid));
  res := res || jsonb_build_object('salon1_150', oyun.sn_sinema_islem(u[3], 'vizyon', jsonb_build_object('isletme', i3, 'no', 1, 'film', fid, 'bilet', 150)) -> 'tahmin',
    'salon_sayi', (select count(*) from oyun.sn_salon where isletme_id = i3));
  begin perform oyun.sn_sinema_islem(u[3], 'vizyon', jsonb_build_object('isletme', i3, 'no', 2, 'ithal', true, 'bilet', 110)); res := res || '{"ithal":"ACIK KALMIS"}'::jsonb; exception when others then res := res || jsonb_build_object('ithal', sqlerrm); end;
  -- Büyüme yatırımları
  perform oyun.sn_para_islem(u[3], 'sermaye', jsonb_build_object('isletme', i3, 'tutar', 10000000));
  perform oyun.sn_para_islem(u[4], 'sermaye', jsonb_build_object('isletme', i4, 'tutar', 10000000));
  res := res || jsonb_build_object('yatirim', jsonb_build_array(oyun.sn_yatirim_islem(u[3], 'salon_ac', jsonb_build_object('isletme', i3)), oyun.sn_yatirim_islem(u[3], 'koltuk_artir', jsonb_build_object('isletme', i3)),
    oyun.sn_yatirim_islem(u[1], 'ekip_kur', jsonb_build_object('isletme', i1)), oyun.sn_yatirim_islem(u[4], 'sunucu_al', jsonb_build_object('isletme', i4))));
  res := res || jsonb_build_object('yatirim_sonra', (select jsonb_agg(jsonb_build_object('tur', tur, 'bedel', bedel, 'gider', oyun.sn_gunluk_gider(x), 'koltuk', koltuk, 'hat', yapim_hat, 'sunucu', sunucu) order by id) from oyun.sn_isletme x),
    'salon_sayi2', (select count(*) from oyun.sn_salon where isletme_id = i3));
  res := res || jsonb_build_object('s1_fiyat_90', oyun.sn_sinema_islem(u[3], 'tahmin', jsonb_build_object('isletme', i3, 'no', 1, 'film', fid, 'bilet', 90)) -> 'tahmin',
    's1_fiyat_300', oyun.sn_sinema_islem(u[3], 'tahmin', jsonb_build_object('isletme', i3, 'no', 1, 'film', fid, 'bilet', 300)) -> 'tahmin');
  res := res || jsonb_build_object('gun1', oyun.sn_gun_kapat(current_date), 'kasa1', (select jsonb_object_agg(tur, kasa) from oyun.sn_isletme), 'film1', (select jsonb_build_object('gise', gise, 'seyirci', seyirci) from oyun.sn_film where id = fid));
  update oyun.sn_film set vizyon_bas = vizyon_bas - interval '8 days' where id = fid;
  b := (select oyun.sn_lisans_bant(puan, endeks) from oyun.sn_film where id = fid);
  perform oyun.sn_lisans_islem(u[4], 'teklif', jsonb_build_object('isletme', i4, 'film', fid, 'bedel', b[1]));
  select id into lid from oyun.sn_lisans where film_id = fid;
  perform oyun.sn_lisans_islem(u[1], 'cevap', jsonb_build_object('lisans', lid, 'kabul', true));
  res := res || jsonb_build_object('lisans_bant', to_jsonb(b), 'hedef_abone', (select oyun.sn_platform_hedef(x, now()) from oyun.sn_isletme x where id = i4),
    'gun2', oyun.sn_gun_kapat(current_date + 1), 'kasa2', (select jsonb_object_agg(tur, kasa) from oyun.sn_isletme), 'abone', (select abone from oyun.sn_isletme where id = i4));
  perform oyun.sn_hafta_kapat(current_date + 2);
  res := res || jsonb_build_object('endeks', oyun.sn_e(), 'liste', (select veri -> 'gise' from oyun.sn_hafta limit 1), 'yildiz', (select jsonb_agg(yildiz) from oyun.sn_aktor));
  begin perform oyun.sn_para_islem(u[1], 'kar', jsonb_build_object('isletme', i1, 'tutar', 1000)); res := res || '{"kar":"dagitildi"}'::jsonb; exception when others then res := res || jsonb_build_object('kar_hata', sqlerrm); end;
  res := res || jsonb_build_object('tick', oyun.sn_tick());
  perform set_config('request.jwt.claims', json_build_object('sub', u[1], 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', u[1]::text, true);
  j := public.sinema_durum();
  res := res || jsonb_build_object('durum_anahtar', (select jsonb_agg(x) from jsonb_object_keys(j) x), 'vizyon', j -> 'vizyon', 'bedel_rpc', j -> 'bedel');
  j := public.sinema_isletme(i1);
  res := res || jsonb_build_object('yapim_panel', j - 'aktorler' - 'hareket' - 'filmler', 'film_panel', j -> 'filmler' -> 0);
  perform set_config('request.jwt.claims', json_build_object('sub', u[3], 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', u[3]::text, true);
  res := res || jsonb_build_object('sinema_panel', public.sinema_isletme(i3) - 'hareket', 'rpc_tahmin', public.sinema_islem('salon_tahmin', jsonb_build_object('isletme', i3, 'no', 1, 'film', fid, 'bilet', 120)));
  perform set_config('request.jwt.claims', json_build_object('sub', u[4], 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', u[4]::text, true);
  res := res || jsonb_build_object('platform_panel', public.sinema_isletme(i4) - 'hareket');
  raise exception 'SONUC %', res;
end $t$;
