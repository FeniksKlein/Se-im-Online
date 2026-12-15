-- 15.12.2026 akşam · Yönetime Yaz taraması düzeltmeleri
-- (1)-(3) CANLIDA (Supabase migration olarak uygulandı). (4) CANLIYA ALINMADI: Ercan'ın onayını bekliyor.

-- (1) VAAT_KATILIM_GUNLUK (Destek #2370): "Oylamalara katılım" vaadi her gün o günün (son 24 saat) oylamalarına göre değerlendirilir.
-- Eskiden dönem başından birikimli oran kullanıldığı için ilk günlerdeki eksik, sonraki tam katılımlı günleri de "tutulmadı" yapıyordu.
-- Canlıda uygulanan: oyun.vaat_kosul içinde mv/katilim dalında iki yerde
--   k.oy_bit>=bas   →   k.oy_bit>=greatest(bas, t - interval '24 hours')
do $$
declare d text := pg_get_functiondef('oyun.vaat_kosul'::regproc);
begin
  if position('k.oy_bit>=bas' in d) > 0 then
    d := replace(d, 'k.oy_bit>=bas', 'k.oy_bit>=greatest(bas, t - interval ''24 hours'')');
    execute d;
  end if;
end $$;
-- Veri düzeltmesi (canlıda bir kez yapıldı): dönemi ≥7 gün süren, eski hesapla "bozuldu" sayılıp yeni günlük hesapla tutulmuş
-- çıkan 15 vaat (AslanKaya, trn, REİS, kurtx, zurnacı, halkmka, Alp1123311, Serdengeçti, Kenan_snr01, vefa, bugra46, tunc,
-- AhmetÖztürk, Turhan, ruya): gun_tutuldu güncellendi, itibar bozulan-1/tutulan+1, kıdem +8 (−3 geri, +5 ödül), bildirim.
-- Oyuncunun aleyhine geriye dönük değişiklik yapılmadı.

-- (2) IZ_YAYGIN (Destek #2362/#2369): "iz" (cihaz parmak izi) aynı telefon modelinde yüzlerce hesapta aynı çıkabiliyor
-- (bir iz 261 hesapta). Yaygın iz bağlantı kanıtı sayılmaz; yalnız en çok 3 hesapta görülen iz sayılır.
create or replace function oyun.iz_ayirt_edici(p_iz text) returns boolean language sql stable set search_path to '' as $$
  select p_iz is not null and p_iz <> '' and (select count(distinct o.user_id) from oyun.oturumlar o where o.iz = p_iz) <= 3
$$;
create or replace function oyun.bagli_hesap_mi(a uuid, b uuid) returns boolean language sql stable set search_path to '' as $function$
  select exists(select 1 from oyun.oturumlar x join oyun.oturumlar y on y.user_id=b
                where x.user_id=a and ((x.cihaz is not null and x.cihaz<>'' and x.cihaz=y.cihaz)
                   or (x.iz is not null and x.iz<>'' and x.iz=y.iz and oyun.iz_ayirt_edici(x.iz))))
$function$;
do $$
declare d text := pg_get_functiondef('oyun.yakin_hesap_siniri(uuid,uuid,numeric)'::regprocedure);
begin
  if position('or y.iz = x.iz)' in d) > 0 then
    d := replace(d, 'or y.iz = x.iz)', 'or (y.iz = x.iz and oyun.iz_ayirt_edici(x.iz)))');
    execute d;
  end if;
end $$;
create index if not exists oturumlar_iz_idx on oyun.oturumlar(iz);

-- (3) TIKKO_SINIR (Destek #2412): boşluksuz birleşik metinde "otomaTİK KOyunca" gibi sıradan ifadeler yasaklı kısaltma sanılıyordu.
-- Bu kısaltma artık tek bir kelimenin içinde ya da harfleri tek tek ayrılmış yazımda aranır.
do $$
declare d text := pg_get_functiondef('oyun.bolucu_eslesen2'::regproc);
begin
  if position('''dhkpc'',''mlkp'',''tikko'',' in d) > 0 then
    d := replace(d, '''dhkpc'',''mlkp'',''tikko'',', '''dhkpc'',''mlkp'',');
    d := replace(d, '         or k ~ ''^(ocalan|hitler)'' limit 1))',
      '         or k ~ ''^(ocalan|hitler)'' or translate(k, ''013457'', ''oieast'') like ''%tikko%'' limit 1),' || chr(10) ||
      '    (select ''tikko''::text from h where translate(array_to_string(array(select x from unnest(h.tk) x where char_length(x) = 1), ''''), ''013457'', ''oieast'') like ''%tikko%''))');
    execute d;
  end if;
end $$;

-- (4) BAN_PAY_YUVARLAMA (Destek #2384) — CANLIYA ALINMADI, ONAY BEKLİYOR.
-- Sorun: banli-ortak-pay-devri (saatlik) 11.12.2026 18:23'ten beri her saat hata veriyor (96 kez): payı 4 haneye yuvarlarken bir ortağın payı
-- 100'ü azıcık aşınca (şirket 1044, 100,000014) sirket_ortaklari_pay_check hatası bütün işi durduruyor; silinen/kalıcı engellenen ortakların
-- payları kimseye devredilmiyor (ör. Kazan market, Silinmis_D850CE %37).
-- Düzeltme: pay 100'ü aşamaz; her şirket ayrı ele alınır, bir şirketteki hata diğerlerini durdurmaz.
create or replace function oyun.banli_sirket_devir(p_min_saat integer default 24)
returns integer language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare r record; o record; v_toplam numeric; v_kalan numeric; v_pay numeric; v_son uuid; t timestamptz := oyun.simdi(); n int := 0;
begin
  for r in select s.id, s.yonetici from oyun.sirketler s
           where s.aktif and s.yonetici is not null and oyun.kalici_disarida(s.yonetici, p_min_saat) loop
    update oyun.sirketler set yonetici = null where id = r.id;
    insert into oyun.ban_pay_devir(sirket_id, banli, tur, zaman) values (r.id, r.yonetici, 'yonetici', t);
  end loop;

  for r in select so.sirket_id, so.user_id, so.pay as bpay, s.ad from oyun.sirket_ortaklari so
           join oyun.sirketler s on s.id = so.sirket_id
           where s.aktif and so.pay > 0 and oyun.kalici_disarida(so.user_id, p_min_saat) loop
    begin
      select coalesce(sum(x.pay), 0) into v_toplam from oyun.sirket_ortaklari x
        where x.sirket_id = r.sirket_id and x.user_id <> r.user_id and oyun.aktif_oyuncu_mu(x.user_id);
      continue when v_toplam <= 0;
      v_kalan := r.bpay; v_son := null;
      for o in select x.user_id, x.pay as opay from oyun.sirket_ortaklari x
               where x.sirket_id = r.sirket_id and x.user_id <> r.user_id and oyun.aktif_oyuncu_mu(x.user_id)
               order by x.pay asc, x.user_id loop
        v_pay := least(round(r.bpay * o.opay / v_toplam, 4), 100 - o.opay);
        v_son := o.user_id;
        if v_pay > 0 then
          update oyun.sirket_ortaklari x set pay = least(100, x.pay + v_pay) where x.sirket_id = r.sirket_id and x.user_id = o.user_id;
          insert into oyun.ban_pay_devir(sirket_id, banli, alici, pay, tur, zaman) values (r.sirket_id, r.user_id, o.user_id, v_pay, 'pay', t);
          v_kalan := v_kalan - v_pay;
        end if;
      end loop;
      if v_kalan > 0 and v_son is not null then
        update oyun.sirket_ortaklari x set pay = least(100, x.pay + v_kalan) where x.sirket_id = r.sirket_id and x.user_id = v_son;
        update oyun.ban_pay_devir d set pay = d.pay + v_kalan where d.id = (select max(id) from oyun.ban_pay_devir where sirket_id = r.sirket_id and alici = v_son);
      end if;
      delete from oyun.sirket_ortaklari x where x.sirket_id = r.sirket_id and x.user_id = r.user_id;
      for o in select x.user_id from oyun.sirket_ortaklari x where x.sirket_id = r.sirket_id and oyun.aktif_oyuncu_mu(x.user_id) loop
        perform oyun.bildir(o.user_id, '🏢 ' || r.ad || ': kalıcı olarak uzaklaştırılan ya da hesabını silen bir ortağın %' || trim(to_char(r.bpay, 'FM990.99'))
          || ' payı, ortaklıktan çıkarma kuralı gereği aktif ortaklara payları oranında dağıtıldı. Güncel payını şirket ekranından görebilirsin.', t);
      end loop;
      n := n + 1;
    exception when others then
      raise warning 'banli_sirket_devir şirket %: %', r.sirket_id, sqlerrm;
    end;
  end loop;
  return n;
end $function$;
