-- 20.12.2026 · Beta oyuncu Celal Kara bildirimleri
-- 1) Pano kira fiyatı sınırsızdı → para aktarma açığı. Fiyat en fazla devlet tarifesinin 3 katı;
--    işletmeci kendi (ya da ortağı olduğu şirketin) panosunu kiralayamaz.
-- 2) Genel kurul önergesiyle şirket adı değişikliği harçsız ve 7 gün kuralsız geçiyordu → aynı kurallar.
-- 3) Müzayede eseri bağış bekleme süresi 24 → 12 saat; sergi geliri günlük tavanı 2.000 → 5.000 ₺.
-- 4) NPC mağaza sektörlerinde (akaryakıt, giyim, elektronik, mobilya, yapı market, oto galeri) açılan şubeler
--    hiç gelir getirmiyordu (pazar hesabı bu sektörleri atlıyor). Şubeler artık her gün 20:00 kâr kesiminde
--    il talebine ve şirket büyüklüğüne göre net kâr getirir; şube planı ekranı da aynı rakamı gösterir.

-- 1) PANO ------------------------------------------------------------------
create or replace function oyun.pano_fiyat_tavan(p_kapsam text, p_il smallint)
returns numeric language sql stable set search_path to '' as $$
  select greatest(1000, round(3 * coalesce((oyun.pano_fiyat(p_kapsam, p_il)->>'devlet_gunluk')::numeric, 0) / 50) * 50)
$$;

create or replace function oyun.pano_ilgili_taraf(p_isl oyun.pano_isletme, p_user uuid, p_odeme text, p_sahip_tur text, p_sahip_id bigint)
returns boolean language sql stable set search_path to '' as $$
  select p_isl.isletmeci_user = p_user
      or (p_isl.isletmeci_tur = 'sirket' and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_isl.isletmeci_id and o.user_id = p_user and o.pay > 0))
      or (p_odeme = 'kasa' and p_sahip_tur = 'sirket' and p_isl.isletmeci_tur = 'sirket' and p_sahip_id = p_isl.isletmeci_id)
      or (p_odeme = 'kasa' and p_sahip_tur = 'sirket' and p_isl.isletmeci_user is not null
          and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sahip_id and o.user_id = p_isl.isletmeci_user and o.pay > 0))
$$;

do $$
declare d text;
begin
  d := pg_get_functiondef('public.pano_isletme_fiyat(bigint,jsonb)'::regprocedure);
  if position('/*PANO_TAVAN*/' in d) = 0 then
    d := replace(d, 'yeni jsonb; x jsonb; v numeric;', 'yeni jsonb; x jsonb; v numeric; v_tavan numeric; /*PANO_TAVAN*/');
    d := replace(d, $q$  yeni := '[]'::jsonb;$q$, $q$  v_tavan := oyun.pano_fiyat_tavan(z.kapsam, z.il_id::smallint);
  yeni := '[]'::jsonb;$q$);
    d := replace(d, $q$    yeni := yeni || to_jsonb(v);$q$, $q$    if v > v_tavan then raise exception 'Günlük pano fiyatı en fazla % ₺ olabilir (devlet tarifesinin 3 katı). Bu sınır, pano kirasıyla oyuncular arasında para aktarılmasını önler.', oyun.pano_tl(v_tavan); end if;
    yeni := yeni || to_jsonb(v);$q$);
    execute d;
  end if;

  d := pg_get_functiondef('public.pano_kirala_v2(bigint,text,integer,integer,text,numeric,integer)'::regprocedure);
  if position('/*PANO_ILGILI*/' in d) = 0 then
    d := replace(d, $q$  if isl.id is not null then
    gunluk := (isl.fiyatlar ->> (s - 1))::numeric;$q$, $q$  if isl.id is not null then /*PANO_ILGILI*/
    if oyun.pano_ilgili_taraf(isl, p.id, odeme, f.sahip_tur, f.sahip_id) then
      raise exception 'Kendi işlettiğin ya da ortağı olduğun şirketin işlettiği panoyu kiralayamazsın. (Pano kirası, kendi paranı bir hesaptan diğerine taşımak için kullanılamaz.)';
    end if;
    gunluk := least((isl.fiyatlar ->> (s - 1))::numeric, oyun.pano_fiyat_tavan(p_kapsam, il));$q$);
    if position('/*PANO_ILGILI*/' in d) = 0 then raise exception 'pano_kirala_v2 yamasi uygulanamadi'; end if;
    execute d;
  end if;
end $$;

-- Mevcut fiyatları sınıra çek
update oyun.pano_isletme z
   set fiyatlar = (select jsonb_agg(to_jsonb(least((x #>> '{}')::numeric, oyun.pano_fiyat_tavan(z.kapsam, z.il_id::smallint))) order by o)
                     from jsonb_array_elements(z.fiyatlar) with ordinality as e(x, o))
 where z.durum = 'aktif' and z.bit > now()
   and exists (select 1 from jsonb_array_elements(z.fiyatlar) x where (x #>> '{}')::numeric > oyun.pano_fiyat_tavan(z.kapsam, z.il_id::smallint));

-- 2) GENEL KURUL AD DEĞİŞİKLİĞİ ------------------------------------------------
do $$
declare d text;
begin
  d := pg_get_functiondef('public.genel_kurul_ac(bigint,text,jsonb)'::regprocedure);
  if position('/*GK_AD_KURAL*/' in d) = 0 then
    d := replace(d, '  v_borc numeric; v_dagit numeric;', '  v_borc numeric; v_dagit numeric; v_adh text; v_adson timestamptz; /*GK_AD_KURAL*/');
    d := replace(d, $q$    p_veri := jsonb_build_object('ad', btrim(p_veri->>'ad'));$q$, $q$    v_adh := oyun.sirket_ad_hata(btrim(regexp_replace(p_veri->>'ad', '\s+', ' ', 'g')), s.id);
    if v_adh is not null then raise exception '%', v_adh; end if;
    if btrim(p_veri->>'ad') = s.ad then raise exception 'Yeni ad şimdikiyle aynı.'; end if;
    select max(zaman) into v_adson from oyun.sirket_ad_gecmis where sirket_id = s.id;
    if v_adson is not null and v_adson > t - interval '7 days' then
      raise exception 'Şirketin adı en son % tarihinde değişti; 7 gün dolmadan yeniden değiştirilemez.', to_char(v_adson at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
    end if;
    if not (v_adson is null and s.kurulus > t - interval '24 hours') and s.kasa < oyun.sirket_ad_harc() then
      raise exception 'Genel kurul kararıyla ad değişikliğinde % ₺ ticaret sicil harcı şirket kasasından ödenir. Şirket kasasında yeterli para yok.', oyun.tl(oyun.sirket_ad_harc());
    end if;
    p_veri := jsonb_build_object('ad', btrim(regexp_replace(p_veri->>'ad', '\s+', ' ', 'g')));$q$);
    if position('sirket_ad_hata' in d) = 0 then raise exception 'genel_kurul_ac yamasi uygulanamadi'; end if;
    execute d;
  end if;

  d := pg_get_functiondef('oyun.genel_kurul_kapat(bigint,boolean)'::regprocedure);
  if position('/*GK_AD_HARC*/' in d) = 0 then
    d := replace(d, $q$      begin
        update oyun.sirketler set ad = v_ad where id = s.id;
        k.sonuc := format('Şirketin yeni adı: %s.', v_ad);$q$, $q$      begin /*GK_AD_HARC*/
        if exists (select 1 from oyun.sirket_ad_gecmis g where g.sirket_id = s.id and g.zaman > t - interval '7 days') then
          raise exception 'şirketin adı son 7 gün içinde değişti; 7 gün dolmadan yeniden değiştirilemez';
        end if;
        v_tek := case when not exists (select 1 from oyun.sirket_ad_gecmis g where g.sirket_id = s.id) and s.kurulus > t - interval '24 hours'
                      then 0 else oyun.sirket_ad_harc() end;
        if v_tek > 0 then
          update oyun.sirketler set kasa = kasa - v_tek where id = s.id and kasa >= v_tek;
          if not found then raise exception 'şirket kasasında % ₺ ticaret sicil harcı yok', oyun.tl(v_tek); end if;
          perform oyun.hazine_kaydet('diger_gelir', round(v_tek / greatest(oyun.pazar_tl_milyar(), 1), 6), 'Ticaret sicil harcı (şirket adı değişikliği, genel kurul)');
          insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
          values (s.id, t, -v_tek, 'Şirket adı değişikliği ticaret sicil harcı (genel kurul kararı)', 0, v_tek, 0);
        end if;
        insert into oyun.sirket_ad_gecmis(sirket_id, eski, yeni, degistiren, odeme, tutar, zaman)
        values (s.id, s.ad, v_ad, k.acan, case when v_tek > 0 then 'sirket_kasa' else 'ucretsiz' end, v_tek, t);
        update oyun.sirketler set ad = v_ad where id = s.id;
        update oyun.bel_yatirim_ruhsat set sirket_adi = v_ad where sirket_id = s.id;
        update oyun.pano_yayin set sahip_ad = v_ad where sahip_tur = 'sirket' and sahip_id = s.id and (bit is null or bit > t);
        perform oyun.olay('ekonomi', format('%s şirketi genel kurul kararıyla adını %s olarak değiştirdi.', s.ad, v_ad), null, null, t);
        k.sonuc := format('Şirketin yeni adı: %s.', v_ad) || case when v_tek > 0 then format(' Ticaret sicil harcı (%s ₺) şirket kasasından ödendi.', oyun.tl(v_tek)) else '' end;$q$);
    if position('/*GK_AD_HARC*/' in d) = 0 then raise exception 'genel_kurul_kapat yamasi uygulanamadi'; end if;
    execute d;
  end if;
end $$;

-- 3) MÜZAYEDE -----------------------------------------------------------------
do $$
declare d text;
begin
  d := pg_get_functiondef('public.muzayede_bagis(bigint)'::regprocedure);
  if position($q$interval '24 hours'$q$ in d) > 0 then
    d := replace(d, $q$e.alis_zaman > v_t - interval '24 hours' then raise exception 'Yeni aldığın eseri en erken 24 saat sonra bağışlayabilirsin.'$q$,
                    $q$e.alis_zaman > v_t - interval '12 hours' then raise exception 'Yeni aldığın eseri en erken 12 saat sonra bağışlayabilirsin.'$q$);
    execute d;
  end if;
end $$;
update oyun.muzayede_ayar set sergi_tavan = 5000 where id = 1 and sergi_tavan < 5000;

-- 4) NPC SEKTÖRLERİNDE ŞUBE GELİRİ -----------------------------------------------
-- Şubenin günlük net kârı: şirketin NPC kâr tavanının %18'i × il talep katsayısı (0,7–1,3) × şube olgunluğu
create or replace function oyun.npc_sube_gunluk_net(p_sirket bigint, p_il smallint, p_an timestamptz default null)
returns numeric language plpgsql stable set search_path to '' as $$
declare s oyun.sirketler; an timestamptz := coalesce(p_an, oyun.simdi()); baz numeric; talep numeric; acl timestamptz; da oyun.sirket_denge_ayar; olg numeric := 1;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  if s.id is null or not exists (select 1 from oyun.npc_urun_katalog n where n.sektor = s.sektor) then return 0; end if;
  baz := least(greatest(0, coalesce(s.sermaye, 0)) * coalesce(oyun.tf('npc_marj_tavan'), 6) / 100,
               coalesce(oyun.sd_npc_marj_tavan(p_sirket, an), 'Infinity'::numeric));
  talep := least(1.3, greatest(0.7, 0.7 + 0.3 * sqrt(least(4, greatest(0, coalesce(oyun.il_talep_endeksi(p_il), 1))))));
  select min(acilis) into acl from oyun.sirket_il_subeleri where sirket_id = p_sirket and il_id = p_il;
  da := oyun.sd_ayar();
  if acl is not null and coalesce(da.aktif, false) then
    olg := oyun.sd_olgunluk_h(acl, an, da.olgun_bas, da.olgun_gun);
  elsif acl is null and coalesce(da.aktif, false) then
    olg := coalesce(da.olgun_bas, 1);
  end if;
  return round(baz * 0.18 * talep * olg);
end $$;

-- Şube planı / finans ekranları: NPC sektöründe gerçek şube kazancını göster
do $$
declare d text;
begin
  d := pg_get_functiondef('oyun.sube_bolge_analiz(bigint,smallint,smallint,smallint,timestamptz)'::regprocedure);
  if position('/*NPC_SUBE*/' in d) = 0 then
    d := replace(d, $q$ years_weeks:=case when net>0$q$, $q$ /*NPC_SUBE*/
 if exists(select 1 from oyun.npc_urun_katalog nk where nk.sektor=s.sektor) then
   -- tam verimdeki haftalık net (ham), sonra şubenin şu anki verimi
   r_net:=round(7*oyun.npc_sube_gunluk_net(p_sirket,p_il,zt)/
     (case when not da.aktif then 1 when v_acilis is not null then greatest(olgun,0.01) else greatest(coalesce(da.olgun_bas,1),0.01) end));
   r_pre:=round(r_net/(1-tax_rate/100.0)); r_rev:=round(r_pre/0.22); r_stock:=round(r_rev*0.63); r_wage:=round(r_rev*0.10);
   r_fix:=r_rev-r_stock-r_wage-r_pre;
   carpan:=case when da.aktif and v_acilis is not null then olgun else 1 end;
   net:=round(r_net*carpan); pre_tax:=round(r_pre*carpan); tax:=pre_tax-net;
   revenue:=round(r_rev*carpan); stock:=round(r_stock*carpan); wage:=round(r_wage*carpan);
   fixed_cost:=revenue-stock-wage-pre_tax; cost:=wage+fixed_cost+stock; advertising:=0; lic_fees:=0; zk:=false;
   tavan:=r_net;
 end if;
 years_weeks:=case when net>0$q$);
    if position('/*NPC_SUBE*/' in d) = 0 then raise exception 'sube_bolge_analiz yamasi uygulanamadi'; end if;
    execute d;
  end if;

  d := pg_get_functiondef('oyun.npc_kar_dagitim_tick()'::regprocedure);
  if position('/*NPC_SUBE_GELIR*/' in d) = 0 then
    d := replace(d, '  v_pay_limit numeric; v_odenen numeric; v_odeme numeric; v_n integer:=0;',
                    '  v_pay_limit numeric; v_odenen numeric; v_odeme numeric; v_n integer:=0; v_sube numeric; v_sube_vergi numeric; v_sb record; v_kv numeric := coalesce(nullif(oyun.eko_vergi_oran(''kurumlar''),0),20); /*NPC_SUBE_GELIR*/');
    d := replace(d, '    v_bakiye:=d.biriken_net+v_satis+v_bakim;', $q$    -- Şube kârı: her şube, son kesimden (ya da açılıştan) bu kesime kadar geçen gün kadar net kâr getirir (en çok 3 gün)
    v_sube:=0;
    FOR v_sb IN SELECT b.il_id,b.acilis FROM oyun.sirket_il_subeleri b WHERE b.sirket_id=s.id AND b.acilis<v_kesim LOOP
      v_sube:=v_sube+round(oyun.npc_sube_gunluk_net(s.id,v_sb.il_id::smallint,v_kesim)*
        least(3,greatest(0,extract(epoch FROM (v_kesim-greatest(d.son_kesim,v_sb.acilis)))/86400.0)));
    END LOOP;
    IF v_sube>0 THEN
      v_sube_vergi:=round(v_sube*v_kv/(100-v_kv));
      UPDATE oyun.sirketler SET kasa=kasa+v_sube WHERE id=s.id;
      UPDATE oyun.ulke SET hazine=hazine+v_sube_vergi/oyun.pazar_tl_milyar() WHERE id=1;
      INSERT INTO oyun.sirket_hareket(sirket_id,zaman,tutar,aciklama,faaliyet_gelir,faaliyet_gider,dagitilan_kar)
      VALUES(s.id,now(),v_sube,format('Şubelerin günlük net kârı (%s · kurumlar vergisi %s ₺ ödendi)',to_char(v_kesim AT TIME ZONE 'Europe/Istanbul','DD.MM.YYYY'),oyun.tl(v_sube_vergi)),v_sube+v_sube_vergi,v_sube_vergi,0);
    END IF;
    v_bakiye:=d.biriken_net+v_satis+v_bakim+v_sube;$q$);
    if position('/*NPC_SUBE_GELIR*/' in d) = 0 or position('v_bakim+v_sube' in d) = 0 then raise exception 'npc_kar_dagitim_tick yamasi uygulanamadi'; end if;
    execute d;
  end if;
end $$;

-- Eski genel kurul ad değişiklikleri sicil geçmişine yazılmamıştı: 7 gün kuralında onları da say
do $$
declare d text;
begin
  d := pg_get_functiondef('public.genel_kurul_ac(bigint,text,jsonb)'::regprocedure);
  if position('/*GK_AD_GECMIS*/' in d) = 0 then
    d := replace(d, 'select max(zaman) into v_adson from oyun.sirket_ad_gecmis where sirket_id = s.id;',
      'select max(z) into v_adson from (select zaman z from oyun.sirket_ad_gecmis where sirket_id = s.id union all select sonuc_at from oyun.genel_kurul where sirket_id = s.id and tur = ''ad'' and durum = ''kabul'') q; /*GK_AD_GECMIS*/');
    execute d;
  end if;
  d := pg_get_functiondef('public.sirket_ad_degistir(bigint,text,text)'::regprocedure);
  if position('/*GK_AD_GECMIS*/' in d) = 0 then
    d := replace(d, 'select max(zaman) into son from oyun.sirket_ad_gecmis where sirket_id = s.id;',
      'select max(z) into son from (select zaman z from oyun.sirket_ad_gecmis where sirket_id = s.id union all select sonuc_at from oyun.genel_kurul where sirket_id = s.id and tur = ''ad'' and durum = ''kabul'') q; /*GK_AD_GECMIS*/');
    execute d;
  end if;
  d := pg_get_functiondef('oyun.genel_kurul_kapat(bigint,boolean)'::regprocedure);
  if position('/*GK_AD_GECMIS*/' in d) = 0 then
    d := replace(d, 'if exists (select 1 from oyun.sirket_ad_gecmis g where g.sirket_id = s.id and g.zaman > t - interval ''7 days'') then',
      'if exists (select 1 from oyun.sirket_ad_gecmis g where g.sirket_id = s.id and g.zaman > t - interval ''7 days'') or exists (select 1 from oyun.genel_kurul g2 where g2.sirket_id = s.id and g2.tur = ''ad'' and g2.durum = ''kabul'' and g2.id <> k.id and g2.sonuc_at > t - interval ''7 days'') then /*GK_AD_GECMIS*/');
    execute d;
  end if;
end $$;
