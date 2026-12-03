-- 03.12.2026 · 2026.12.03-6 TOPTANCI HALİ: KİLİTLİ STOK + GÖRÜNÜRLÜK
-- Şikâyetler: Destek #864 (İzmirli: "fabrikamın ürünleri satılmıyor, toptan kısmında seçenek yok") ve #1015 (trksskl, ERDEM A.Ş.:
-- "1 hafta önce ürettiğim eşyalar hâlâ satılmadı").
-- ÖLÇÜM (03.12): Toptancı Hali çalışıyor (#459: 7 alım 64.556 ₺; #328: 5 alım 51.225 ₺) AMA:
--   (1) KİLİT: alım miktarı fabrikanın haftalık toptancı KÂR hakkına (nk_kalan) bölünüyordu: q = floor(kalan / birim kâr).
--       Hak azaldığında birim kârı büyük ürün HİÇ alınmıyordu (ERDEM: kalan 1.073 ₺, premium telefonun birim kârı ~8.000 ₺ →
--       3 premium telefon + 2 bilgisayar + 2 telefon ≈ 270 bin ₺ maliyetli stok süresiz kilitli). Hak sıfırsa fabrika tamamen atlanıyordu.
--   (2) GÖRÜNMEZLİK: oyuncu Toptancı Hali satışını hiçbir yerde görmüyordu; fabrika ekranı "oyun müşterisine doğrudan satılmaz" diyordu.
-- ÇÖZÜM:
--   (1) Kâr hakkı yetiyorsa eskisi gibi maliyet +%marj. Yetmiyorsa ya da bittiyse Toptancı Hali yine alır ama yalnız kalan
--       hak kadar kâr bırakır (hak bittiyse MALİYET bedeline, kârsız). Böylece sermaye kilitlenmez, haftalık kâr tavanı aşılmaz.
--       Güvenlik: birim maliyet en çok katalog maliyetinin 1,6 katı sayılır (fabrika stoğu yalnız üretimle dolar; mağazalar fabrikaya
--       satamaz — eko_urun_toptan alıcıyı 'magaza' ile sınırlar). Partide en çok parti kapasitesinin %25'i, aynı ürüne 3 saatte bir.
--   (2) Fabrika yöneticilerine özet bildirim (fabrika başına 12 saatte en çok 1): oyun.toptanci_bildirim tablosu.
--   (3) public.eko_toptanci_ozet(p_sirket): son 7 gün Toptancı Hali satışları + kurallar (yalnız şirket ortağı/yönetici).
-- Oyuncu verisi değişmez: yeni tablo ve fonksiyonlar. Tekrar çalıştırmak güvenlidir.

create table if not exists oyun.toptanci_bildirim (
  sirket_id bigint primary key,
  son timestamptz not null
);
alter table oyun.toptanci_bildirim enable row level security;

create or replace function oyun.eko_toptanci_tick()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t timestamptz := oyun.simdi(); n oyun.npc_kanal_ayar := oyun.nk_a(); f record; st record;
  kalan numeric; p numeric; q int; tutar numeric; brut numeric; kv numeric; hareket bigint; adet int := 0; ciro numeric := 0; bekle timestamptz;
  mal numeric; marj numeric; parca int; f_adet int; f_ciro numeric; f_ad text; /*toptanci_kilit_20261203*/
begin
  if n.id is null or not (n.aktif or 'toptanci' = any(n.kanal_acik)) or not n.toptanci_acik then return jsonb_build_object('kapali', true); end if;
  if not pg_try_advisory_xact_lock(424262) then return jsonb_build_object('kilitli', true); end if;
  bekle := t - make_interval(hours => greatest(1, n.toptanci_bekleme_saat));
  for f in select s.id from oyun.sirketler s join oyun.eko_isletmeler e on e.sirket_id = s.id and e.tur = 'fabrika'
           where s.aktif and exists (select 1 from oyun.eko_urun_stok x where x.sirket_id = s.id and x.adet > 0 and x.satis_fiyati > 0
                                       and x.maliyet_birim > 0 and x.guncelleme <= bekle)
           order by s.id limit 400
  loop
    begin
      perform 1 from oyun.sirketler where id = f.id for update;
      kalan := oyun.nk_kalan(f.id, 'toptanci', t);
      if kalan is null then continue; end if;          -- kanal kapalı
      kalan := greatest(kalan, 0);                      -- hak bittiyse kârsız (maliyetine) alım sürer
      f_adet := 0; f_ciro := 0;
      for st in select x.urun, x.adet, x.maliyet_birim, x.satis_fiyati, k.parti_ust, k.maliyet as kat_maliyet
                  from oyun.eko_urun_stok x join oyun.eko_urun_katalog k on k.kod = x.urun and k.aktif
                 where x.sirket_id = f.id and x.adet > 0 and x.satis_fiyati > 0 and x.maliyet_birim > 0 and x.guncelleme <= bekle
                 order by x.guncelleme, x.urun for update of x skip locked
      loop
        mal := least(st.maliyet_birim, round(coalesce(nullif(st.kat_maliyet, 0), st.maliyet_birim) * 1.6, 2));
        parca := least(st.adet, greatest(1, ceil(st.parti_ust * 0.25)::int));
        p := least(st.satis_fiyati, round(mal * (1 + n.toptanci_marj / 100), 2));
        marj := p - mal;
        if marj > 0 and kalan >= marj then
          q := least(parca, floor(kalan / marj)::int);
        else
          -- Kâr hakkı bir birime yetmiyor: kalan hak birimlere bölünür (bittiyse maliyet bedeli; oyuncu fiyatı daha düşükse onun fiyatı)
          q := parca;
          p := round(least(st.satis_fiyati, mal + floor(kalan * 100 / q) / 100), 2);
        end if;
        if q <= 0 or p < mal then continue; end if;   -- oyuncu fiyatı maliyetin altındaysa Toptancı Hali zararına almaz
        tutar := round(p * q);
        brut := greatest(0, least(tutar - round(st.maliyet_birim * q), kalan));
        kv := oyun.eko_vergi_hesap('kar', brut);
        update oyun.eko_urun_stok xs set adet = xs.adet - q, guncelleme = t where xs.sirket_id = f.id and xs.urun = st.urun;
        update oyun.sirketler set kasa = kasa + tutar - kv, son_islem = t where id = f.id;
        insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama)
        values (f.id, null, null, 'toptanci_hali', tutar,
                format('%s x %s Toptancı Hali satışı (bekleyen stok, birim %s ₺)', q, st.urun, oyun.tl(p)))
        returning id into hareket;
        if oyun.eko_vergi_tahsil(f.id, 'kar', brut, 'toptanci_kar', hareket) <> kv then raise exception 'Toptancı kurumlar vergisi uyuşmuyor.'; end if;
        perform oyun.eko_kar_yaz(f.id, 'toptan', hareket, tutar, kv, tutar - round(st.maliyet_birim * q) - kv, t);
        if brut > 0 then perform oyun.nk_yaz(f.id, 'toptanci', brut, tutar, 0, t); end if;
        kalan := greatest(0, kalan - brut); adet := adet + q; ciro := ciro + tutar;
        f_adet := f_adet + q; f_ciro := f_ciro + tutar;
      end loop;
      -- Yöneticiye özet bildirim: fabrika başına 12 saatte en çok bir kez
      if f_adet > 0 then
        insert into oyun.toptanci_bildirim(sirket_id, son) values (f.id, t)
        on conflict (sirket_id) do update set son = excluded.son
          where oyun.toptanci_bildirim.son <= t - interval '12 hours';
        if found then
          select s.ad into f_ad from oyun.sirketler s where s.id = f.id;
          select count(*)::int, coalesce(sum(k.tutar), 0) into f_adet, f_ciro from oyun.eko_islem_kayit k
           where k.sirket_id = f.id and k.tur = 'toptanci_hali' and k.zaman > t - interval '12 hours';
          perform oyun.bildir(so.user_id, '🏭 '||coalesce(f_ad, 'Fabrikan')||': Toptancı Hali '||n.toptanci_bekleme_saat||
            ' saattir satılmayan stoğundan alım yaptı · son 12 saatte '||f_adet||' satış, '||oyun.tl(f_ciro)||' ₺'||
            '. Mağazalara satarsan daha çok kazanırsın: toptan fiyatını marketlerin alabileceği düzeyde tut. Ayrıntı: fabrikanın Üretim ekranı.', t)
          from oyun.sirket_ortaklari so where so.sirket_id = f.id and so.pay >= 50;
        end if;
      end if;
    exception when others then
      perform oyun.tick_hata_yaz('eko_toptanci', sqlerrm, f.id::text);
    end;
  end loop;
  return jsonb_build_object('adet', adet, 'ciro', ciro);
end $function$;

create or replace function public.eko_toptanci_ozet(p_sirket bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare u uuid := auth.uid(); n oyun.npc_kanal_ayar := oyun.nk_a();
begin
  if u is null then raise exception 'Giriş gerekli'; end if;
  if not exists (select 1 from oyun.sirket_ortaklari where sirket_id = p_sirket and user_id = u)
     and not coalesce((select yonetici from oyun.profiller where id = u), false)
  then raise exception 'Bu şirketin ortağı değilsin'; end if;
  return jsonb_build_object(
    'acik', n.id is not null and (n.aktif or 'toptanci' = any(n.kanal_acik)) and n.toptanci_acik,
    'bekleme_saat', coalesce(n.toptanci_bekleme_saat, 3), 'marj', coalesce(n.toptanci_marj, 15),
    'kar_hakki', oyun.nk_kalan(p_sirket, 'toptanci', oyun.simdi()),
    'gun7', (select jsonb_build_object('adet', count(*), 'ciro', coalesce(sum(tutar), 0)) from oyun.eko_islem_kayit
             where sirket_id = p_sirket and tur = 'toptanci_hali' and zaman > now() - interval '7 days'),
    'son', coalesce((select jsonb_agg(jsonb_build_object('tutar', k.tutar, 'aciklama', k.aciklama, 'zaman', k.zaman) order by k.zaman desc)
             from (select * from oyun.eko_islem_kayit where sirket_id = p_sirket and tur = 'toptanci_hali' order by zaman desc limit 10) k), '[]'::jsonb));
end $$;
revoke all on function public.eko_toptanci_ozet(bigint) from public, anon;
grant execute on function public.eko_toptanci_ozet(bigint) to authenticated;
