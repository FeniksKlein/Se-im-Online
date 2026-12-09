-- Vali yetkileri: canlıda GERİ ALINAN uçtan uca deneme. Modül dosyasından sonra aynı işlemde çalıştırılır; 'SONUC' istisnasıyla biter.
do $dene$
declare vu uuid; vil smallint; gb uuid; r jsonb; s jsonb := '{}'::jsonb; e text; mid bigint := 987654321; yid bigint; bid bigint; pid bigint; z timestamptz; d0 oyun.il_durum; d1 oyun.il_durum; dv bigint;
begin
  select a.hedef, a.il_id into vu, vil from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi()) order by a.id limit 1;
  select pa.gb into gb from oyun.partiler pa where not pa.kapali and pa.gb is not null and pa.gb <> vu order by pa.id limit 1;
  -- 1) seçim kısıtı (10 Aralık yerel seçimi)
  begin perform oyun.vyt_islem(vu, 'yasak_koy', jsonb_build_object('saat', 24, 'gerekce', repeat('gerekçe ', 8))); e := 'KISIT YOK'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('1_secim_kisiti', e);
  update oyun.secimler set durum = 'tamam' where durum <> 'tamam' and oy_bas < oyun.simdi() + interval '12 days';
  -- 2) yasak
  r := oyun.vyt_islem(vu, 'yasak_koy', jsonb_build_object('saat', 48, 'gerekce', repeat('gerekçe ', 8))); yid := (r ->> 'id')::bigint;
  begin
    insert into oyun.mitingler overriding system value select (jsonb_populate_record(null::oyun.mitingler, to_jsonb(m) || jsonb_build_object('id', mid, 'secim_id', null, 'kampanya_secim', null, 'il_id', vil, 'bas', oyun.simdi() + interval '2 hours', 'bit', oyun.simdi() + interval '3 hours'))).* from oyun.mitingler m order by id desc limit 1;
    e := 'ENGEL YOK'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('2_yasakta_miting', e);
  begin perform oyun.vyt_islem(vu, 'yasak_koy', jsonb_build_object('saat', 24, 'gerekce', repeat('gerekçe ', 8))); e := 'CIFT YASAK'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('2b_cift', e);
  -- 3) yasak sonrası miting → bildirim → kaydırma
  insert into oyun.mitingler overriding system value select (jsonb_populate_record(null::oyun.mitingler, to_jsonb(m) || jsonb_build_object('id', mid, 'secim_id', null, 'kampanya_secim', null, 'il_id', vil, 'bas', oyun.simdi() + interval '60 hours', 'bit', oyun.simdi() + interval '61 hours'))).* from oyun.mitingler m order by id desc limit 1;
  select id into bid from oyun.vyt_bildirim where tur = 'miting' and kaynak_id = mid;
  r := oyun.vyt_islem(vu, 'etkinlik_kaydir', jsonb_build_object('bildirim', bid, 'dakika', 90, 'neden', 'Aynı saatte meydanda resmî tören var.'));
  select bas into z from oyun.mitingler where id = mid;
  s := s || jsonb_build_object('3_bildirim', bid is not null, '3_kaydi_saat', round(extract(epoch from z - oyun.simdi()) / 3600, 1));
  begin perform oyun.vyt_islem(vu, 'etkinlik_kaydir', jsonb_build_object('bildirim', bid, 'dakika', 60, 'neden', 'İkinci kez kaydırma denemesi yapılıyor.')); e := 'IKI KEZ'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('3b_ikinci', e);
  -- 4) itiraz + mahkeme
  perform set_config('request.jwt.claims', jsonb_build_object('sub', gb, 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', gb::text, true);
  begin r := public.vali_yetki('yasak_itiraz', jsonb_build_object('yasak', yid, 'iddia', repeat('itiraz ', 8))); dv := (r ->> 'dava')::bigint; e := 'dava ' || dv;
  exception when others then e := 'HATA ' || sqlerrm; end;
  s := s || jsonb_build_object('4_itiraz', e);
  if dv is not null then
    update oyun.adliye_davalar set durum = 'karar', karar = 'uyari' where id = dv;
    s := s || jsonb_build_object('4_yasak_durum', (select durum || '/' || hukuka_aykiri from oyun.vyt_yasak where id = yid), '4_karne', oyun.vali_karne((select atama_id from oyun.vyt_yasak where id = yid)));
  else
    perform oyun.vyt_islem(vu, 'yasak_kaldir', jsonb_build_object('yasak', yid)); s := s || jsonb_build_object('4_kaldir', (select durum from oyun.vyt_yasak where id = yid));
  end if;
  s := s || jsonb_build_object('4b_durum_gb', (select jsonb_build_object('vali', x -> 'vali', 'bakan', x -> 'bakan') from public.vali_yetki_durum() x));
  -- 5) yatırım programı
  begin perform oyun.vyt_islem(vu, 'proje_baslat', '{"tur":"yol"}'); e := 'ODENEKSIZ BASLADI'; exception when others then e := left(sqlerrm, 90); end;
  s := s || jsonb_build_object('5_odeneksiz', e);
  insert into oyun.valilik_butce(il_id, kasa) values (vil, 2) on conflict (il_id) do update set kasa = 2;
  select * into d0 from oyun.il_durum where il_id = vil;
  r := oyun.vyt_islem(vu, 'proje_baslat', '{"tur":"yol"}'); pid := (r ->> 'id')::bigint;
  begin perform oyun.vyt_islem(vu, 'proje_ode', jsonb_build_object('proje', pid)); e := 'ERKEN ODENDI'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('5_erken', e);
  update oyun.vyt_proje set son_odeme = oyun.simdi() - interval '11 days' where id = pid;
  s := s || jsonb_build_object('5_tick', oyun.vyt_tick(), '5_durum', (select durum from oyun.vyt_proje where id = pid));
  perform oyun.vyt_islem(vu, 'proje_ode', jsonb_build_object('proje', pid));
  update oyun.vyt_proje set son_odeme = oyun.simdi() - interval '4 days' where id = pid;
  r := oyun.vyt_islem(vu, 'proje_ode', jsonb_build_object('proje', pid));
  select * into d1 from oyun.il_durum where il_id = vil;
  s := s || jsonb_build_object('5_bitti', r, '5_gelisim', round(d1.gelisim - d0.gelisim, 2), '5_kasa', (select kasa from oyun.valilik_butce where il_id = vil));
  -- 6) festival, teşvik
  r := oyun.vyt_islem(vu, 'festival', '{"ad":"Deneme Şenliği"}');
  s := s || jsonb_build_object('6_festival_kat', oyun.vyt_festival_kat(vil, oyun.simdi() + interval '30 hours'), '6_simdi', oyun.vyt_festival_kat(vil, oyun.simdi()));
  r := oyun.vyt_islem(vu, 'tesvik', '{"tur":"menajer"}');
  update oyun.vyt_tesvik set bas = oyun.simdi() - interval '1 hour' where il_id = vil;
  s := s || jsonb_build_object('6_tesvik', oyun.vyt_tesvik_oran(vil, 'menajer', oyun.simdi()), '6_baska_tur', oyun.vyt_tesvik_oran(vil, 'sinema', oyun.simdi()));
  begin perform oyun.vyt_islem(gb, 'festival', '{"ad":"Yetkisiz"}'); e := 'YETKISIZ YAPTI'; exception when others then e := sqlerrm; end;
  s := s || jsonb_build_object('7_vali_degil', e);
  -- 8) vali gözüyle durum
  perform set_config('request.jwt.claims', jsonb_build_object('sub', vu, 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', vu::text, true);
  s := s || jsonb_build_object('8_durum', (select jsonb_build_object('vali', x -> 'vali', 'kasa', x -> 'kasa', 'hak', x -> 'yasak_hak', 'etkinlik', jsonb_array_length(x -> 'etkinlikler'), 'festival', x -> 'festival' -> 'ad', 'tesvik', x -> 'tesvik' -> 'ad', 'biten', x -> 'biten', 'projeler', jsonb_array_length(x -> 'projeler')) from public.vali_yetki_durum() x));
  raise exception 'SONUC %', s;
end $dene$;
