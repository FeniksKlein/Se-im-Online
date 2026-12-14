-- 15.12.2026 · Gece banka işlemi (banka_tick) takılması: "Cüzdanında yeterli para yok (1 ₺ gerekli, cüzdanında 1 ₺ var)".
-- Sebep: cüzdanda küsuratlı bakiye (ör. 0,6 ₺) varken tahsil_et a := least(kalan, para) = 0,6 alıyordu;
-- para_islem tutarı round(-0,6) = -1'e yuvarlayıp bakiyeyi eksiye düşüreceği için hata veriyor ve
-- o geceki BÜTÜN banka işlemleri (taksit, faiz) geri alınıyordu (tick_hata: 01.12 201 deneme, 08.12 343 deneme, 12.12 12 deneme).
-- Düzeltme: cüzdandan alınacak tutar tam liraya aşağı yuvarlanır (floor). Tahsil edilen toplam değişmez; kalan kuruş borçta kalır.

create or replace function oyun.tahsil_et(u uuid, p_tutar numeric, p_takip boolean, p_aciklama text, t timestamp with time zone)
 returns numeric
 language plpgsql
 set search_path to 'oyun', 'public', 'extensions', 'pg_temp'
as $function$
declare kalan numeric := round(p_tutar); a numeric; m oyun.banka_musteri; v oyun.vadeli; g numeric; ode numeric; odenen numeric := 0;
begin
  if kalan <= 0 then return 0; end if;
  /* TAHSIL_KURUS_20261215: küsuratlı cüzdanda yuvarlama taşmasın */
  a := least(kalan, floor(greatest(0, coalesce((select para from oyun.cuzdanim(u)), 0))));
  if a > 0 then perform oyun.para_islem(u, -a, 'kredi', p_aciklama, t); kalan := kalan - a; odenen := a; end if;
  if kalan > 0 then
    m := oyun.vadesiz_isle(u, t);
    a := least(kalan, floor(m.vadesiz));
    if a > 0 then
      update oyun.banka_musteri set vadesiz = vadesiz - a where user_id = u;
      perform oyun.banka_kayit(u, 'vadesiz', -a, 'Kredi borcuna mahsup edildi', t);
      kalan := kalan - a; odenen := odenen + a;
    end if;
  end if;
  if kalan > 0 and p_takip then
    for v in select * from oyun.vadeli where user_id = u and durum = 'acik' order by acilis for update loop
      g := round(v.anapara * (oyun.banka_oranlar() ->> 'vadesiz')::numeric / 100 / 30 * greatest(0, extract(epoch from (t - v.acilis)) / 86400));
      ode := least(kalan, v.anapara + g);
      update oyun.vadeli set durum = 'haciz', getiri = g, kapanis = t where id = v.id;
      perform oyun.banka_kayit(u, 'vadeli', -(v.anapara + g), format('Vadeli hesap (%s ₺) haciz nedeniyle bozuldu', oyun.tl(v.anapara)), t);
      kalan := kalan - ode; odenen := odenen + ode;
      if v.anapara + g - ode > 0 then
        perform oyun.para_islem(u, v.anapara + g - ode, 'banka', 'Bozulan vadeli hesaptan borç sonrası kalan', t);
      end if;
      exit when kalan <= 0;
    end loop;
  end if;
  return odenen;
end $function$;
