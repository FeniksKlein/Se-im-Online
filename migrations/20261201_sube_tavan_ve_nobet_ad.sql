-- 01.12.2026 · Şube açınca şirket kazancının düşmesi + Sohbet nöbetinde Ad Soyad
-- Şikâyet (oyuncu Celal Kara, CK OTO): Mersin şubesi açılınca haftalık tahmin 211 bin → 210 bin düştü.
-- Sebep: Kazanç Dengesi'nde şubelere bağlanan sermayenin %40'ı merkez tavanından düşülüyordu
--   (0,4 × açılış bedeli × kademe% × merkez verimi); yeni şubenin kendi tavanı ise
--   (açılış bedeli × %3–10 × yeni şube verimi %60) çoğu zaman bundan küçük kalıyordu.
--   Ayrıca merkez tavan yüzdesi düşen sermayeyle hesaplandığından diğer şubelerin payı da küçülüyordu.
-- Kalıcı kural: yeni şube şirketin kazanç tavanını ASLA düşürmez.
--   Yeni tavan = tam sermaye merkez tavanı + her şubenin kendi tavanının %60'ı (sube_pay = %40 kesinti
--   şubenin KENDİ tavanından), oran sabit (tam sermayeyle) → şubeler birbirini etkilemez.
--   Eski formül de korunur; ikisinden büyüğü geçerli olur (hiçbir şirketin kazancı düşmez).
-- Ayrıca ilk 7 günlük kuruluş korumasında da aynı ters etki vardı (aşağıda).
-- İşaret: /* sube_mono */
select oyun.fn_yama('oyun.pazar_tahmin_ic(bigint,smallint,smallint,text,timestamp with time zone,numeric)'::regprocedure, '/* sube_mono */', array[
  'gecis numeric := 0;',
  'gecis numeric := 0; /* sube_mono */ ty_f numeric; kg_f numeric;',
  'tavan_yuzde := kg_y;',
  'ty_f := oyun.sd_tavan_yuzde(s.sermaye, da);
    kg_f := oyun.kg_tavan_yuzde(s.id, ty_f, greatest(0, coalesce(p_ek_sermaye, 0)));
    tavan := greatest(tavan, s.sermaye * kg_f / 100 * olgun
      + coalesce((v_sube->>''tavan'')::numeric, 0) * kg_f / greatest(ty_f, 0.01) * (1 - least(1::numeric, greatest(0::numeric, coalesce(da.sube_pay, 0)))));
    tavan_yuzde := kg_y;',
  -- Kuruluş koruması (ilk 7 gün) yalnız zararda değil, kâr %12 güvenlik payının altındayken de çalışsın;
  -- yoksa zararlı merkez + kârlı şube, korumalı zarardan daha az kazandırıyordu (şube açınca kâr düşüyordu).
  'if da.aktif and brut < 0 and v_f >= 2',
  'if da.aktif and v_f >= 2'
]);

-- Sohbet nöbeti: oyuncunun sohbette görünen adı (Ad Soyad) da dönsün; kullanıcı adı (kad) aynen kalır.
select oyun.fn_yama('public.mod_sohbet_nobeti(text,boolean,bigint,integer)'::regprocedure, '/* nobet_ad */', array[
  '''gorevli'', x.gorevli,',
  '''ad'', case when x.gorevli then null else nullif(btrim(pr.ad_soyad), '''') end /* nobet_ad */, ''gorevli'', x.gorevli,'
]);
