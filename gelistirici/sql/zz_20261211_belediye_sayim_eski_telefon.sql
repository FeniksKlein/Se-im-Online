-- 11.12.2026 · BELEDİYE SAYIMI: MAĞAZADAKİ ESKİ TELEFON SÜRÜMLERİNDE DE CANLI KART
-- İstek (Ercan): yerel seçimde de genel seçim / CB seçimi gibi sonuçların açıklanışı canlı izlensin; mümkün olan kısım
-- mağaza güncellemesi beklemeden canlıda çalışsın.
--
-- Durum: belediye canlı yayın ekranı 2026.12.10-19 ile geldi; telefonların tamamı hâlâ 2026.12.10-10 / 2026.12.02-10
-- sürümünde. Bu sürümlerin klasik seçim ekranı (secimEkrani), sunucu `gece` alanını yollarsa hangi seçim olursa olsun
-- "Canlı sayım" kartını çizer (açılan il, sayılan sandık yüzdesi, önde olan, kalan süre, son açılan iller) ve kendini
-- 15 sn'de bir yeniler. Sunucu bu alanı yalnız mv/cb/cb2 için yolluyordu.
--
-- Yapılan: public.secim_detay belediye seçiminde de (genel ve il il tekrar seçimleri) `gece` alanını verir. Sandık
-- kapandıktan sonra sayım başlayana kadar "Sayım birazdan başlıyor" kartı çıkar. Oy sayımı, sonuç motoru ve
-- mv/cb yanıtları DEĞİŞMEZ. Belediyede resmî sonuç (sonuc) sayım boyunca zaten boştur; ayrıca süzülmez.
-- Adlar profildeki Ad Soyad (boşsa kullanıcı adı).
-- Yeni sürümlerde (2026.12.10-19 ve üstü) ekran doğrudan canlı yayını açtığı için davranış aynı kalır.
-- Tekrar çalıştırılabilir. Yük: seçim başına 5 sn ortak önbellek (mv/cb ile aynı anahtar düzeni).

create or replace function public.secim_detay(p_secim bigint) returns jsonb
language plpgsql security definer set search_path = 'oyun', 'public', 'pg_temp' as $$
declare r jsonb; s oyun.secimler; g jsonb; gc jsonb; gecen numeric; sure int; k1 text; c1 bigint; c2 bigint; top bigint;
begin
  r := oyun._secim_detay_ham(p_secim);
  select * into s from oyun.secimler where id = p_secim;
  if s.id is not null and s.tur in ('mv','cb','cb2') and oyun.secim_gecesi_aktif_mi(p_secim) then
    g := oyun.onbellek_oku('secim_gecesi_detay:' || p_secim);
    if g is null then
      g := jsonb_build_object(
        'sonuc', coalesce(oyun.secim_gecesi_filtre(s, r->'sonuc'), 'null'::jsonb),
        'gece', public.secim_gecesi(p_secim));
      perform oyun.onbellek_yaz('secim_gecesi_detay:' || p_secim, g, interval '5 seconds');
    end if;
    r := jsonb_set(r, '{sonuc}', g->'sonuc') || jsonb_build_object('gece', g->'gece');
  elsif s.id is not null and s.tur = 'bel' then
    -- 11.12.2026: belediye sayımı (sayım başlamadan önceki bekleme dahil)
    select oyun.secim_gecesi_gecen(sg.secim_id), sg.sure_sn into gecen, sure
      from oyun.secim_gecesi sg where sg.secim_id = p_secim and sg.mod = 'canli';
    if gecen is not null and gecen < sure and s.durum = 'bekliyor' then
      g := oyun.onbellek_oku('secim_gecesi_detay:' || p_secim);
      if g is null then
        gc := public.secim_gecesi(p_secim);
        if gecen >= 0 then
          -- son açılan illerde önde olan adayın görünen adı (açılmış sandıklardan)
          gc := jsonb_set(gc, '{son_acilan}', coalesce((
            select jsonb_agg(e || jsonb_build_object('onde', (
                     select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)
                     from (select d.key k, sum(d.value::int) c
                           from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) d
                           where sd.secim_id = p_secim and sd.il_id = (e->>'il_id')::int and sd.sn <= gecen
                           group by d.key order by sum(d.value::int) desc, d.key limit 1) q
                     join oyun.adaylar a on a.id = case when q.k ~ '^a[0-9]+$' then substr(q.k, 2)::bigint end
                     join oyun.profiller pr on pr.id = a.user_id)) order by (e->>'sn')::int desc)
            from jsonb_array_elements(coalesce(gc->'son_acilan', '[]'::jsonb)) e), '[]'::jsonb));
          if s.hedef_il_id is not null then
            -- tek ilde tekrar seçimi: "X 1 ilde önde" yerine öndeki adayın adı ve yüzdesi
            select (array_agg(k order by c desc, k))[1], (array_agg(c order by c desc, k))[1],
                   (array_agg(c order by c desc, k))[2], coalesce(sum(c), 0)
              into k1, c1, c2, top
            from (select d.key k, sum(d.value::int) c
                  from oyun.secim_gecesi_sandik sd, jsonb_each_text(sd.dagilim) d
                  where sd.secim_id = p_secim and sd.sn <= gecen group by d.key) x;
            gc := gc || jsonb_build_object('onde', case
              when top = 0 then null
              when c2 is not null and c2 = c1 then 'başa baş'
              else (select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad)
                    from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
                    where a.id = case when k1 ~ '^a[0-9]+$' then substr(k1, 2)::bigint end)
                   || ' %' || replace(round(c1 * 100.0 / top, 1)::text, '.', ',') end);
          end if;
        end if;
        g := jsonb_build_object('gece', gc);
        perform oyun.onbellek_yaz('secim_gecesi_detay:' || p_secim, g, interval '5 seconds');
      end if;
      r := r || jsonb_build_object('gece', g->'gece');
    end if;
  end if;
  return r;
end $$;
