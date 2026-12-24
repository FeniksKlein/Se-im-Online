-- 24.12.2026 · Ercan'ın onayladığı üç öneri ("Üçünü de yap yayına al")
-- =====================================================================
-- 1) KREDİ ARA ÖDEMESİNDE FAİZ İNDİRİMİ (şirket yatırım / işletme kredisi)
--    Eskiden faiz yalnız kredi tamamen kapatılınca siliniyordu; ara ödeme toplam faizi değiştirmiyordu.
--    Artık ara ödeme, kredinin o oranda "erken kapatılması" sayılır: ödenen kısmın işlememiş faizi silinir
--    (%1 erken ödeme ücreti dahil, tam kapatmadaki formülle aynı) ve kredi aynı oranda küçülür
--    (anapara, toplam, günlük taksit, kalan). Vade değişmez. Böylece sonradan tam kapatma formülü tutarlı kalır.
--    Gecikmiş taksit indirimsiz ödenir. 1.000 ₺ altındaki ara ödeme eskisi gibi indirimsizdir.
create or replace function public.yatirim_kredisi_ode(p_kredi bigint, p_tutar numeric default null::numeric)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); k oyun.yatirim_kredisi; s oyun.sirketler; tutar numeric; kalan_yeni numeric; gec_yeni numeric;
  ek jsonb; kapat boolean := false; indirim numeric := 0;
  gec_od numeric := 0; ara numeric := 0; n_borc numeric; gun numeric; isl numeric; kapama numeric; q numeric := 0; dusen numeric := 0;
  anapara_yeni numeric; toplam_yeni numeric; taksit_yeni numeric;
begin
  select * into k from oyun.yatirim_kredisi where id = p_kredi for update;
  if k.id is null or k.durum = 'kapandi' then raise exception 'Açık yatırım kredisi bulunamadı.'; end if;
  if not oyun.sirket_yonetici_mi(k.sirket_id, u) then raise exception 'Krediyi yalnız şirket yöneticisi ödeyebilir.'; end if;
  perform pg_advisory_xact_lock(98763, pg_catalog.hashtext(k.sirket_id::text));
  select * into s from oyun.sirketler where id = k.sirket_id for update;
  ek := oyun.yatirim_erken_kapama(k, t); /*YK_ERKEN_20261215*/
  if p_tutar is null or round(p_tutar) >= (ek->>'tutar')::numeric then
    kapat := true; tutar := (ek->>'tutar')::numeric; indirim := (ek->>'indirim')::numeric;
  else
    tutar := round(least(p_tutar, k.kalan));
  end if;
  if tutar < 1 then raise exception 'Geçerli bir tutar gir.'; end if;
  if s.kasa < tutar then raise exception 'Şirket kasasında yeterli para yok (% ₺ gerekli, kasada % ₺).', oyun.tl(tutar), oyun.tl(s.kasa); end if;
  anapara_yeni := k.anapara; toplam_yeni := k.toplam; taksit_yeni := k.taksit;
  if kapat then kalan_yeni := 0; gec_yeni := 0;
  else
    /* ARA_ODEME_20261224 */
    gec_od := least(tutar, k.gecikmis); ara := tutar - gec_od; n_borc := k.kalan - k.gecikmis; dusen := ara;
    gun := least(k.vade_gun, greatest(0, extract(epoch from (t - k.acilis)) / 86400.0));
    if ara >= 1000 and n_borc > ara and gun < k.vade_gun and k.toplam > k.anapara then
      isl := least(round((k.toplam - k.anapara) * (1 - gun / k.vade_gun)), round(n_borc * 0.9));
      kapama := least(n_borc, round((n_borc - isl) * 1.01));
      q := least(0.99, ara / greatest(1, kapama));
      dusen := least(n_borc - 1, greatest(ara, round(q * n_borc)));
      indirim := dusen - ara;
      if indirim > 0 then
        anapara_yeni := round(k.anapara * (1 - q));
        toplam_yeni := anapara_yeni + round((k.toplam - k.anapara) * (1 - q));
        taksit_yeni := greatest(1, ceil(k.taksit * (1 - q)));
      end if;
    end if;
    kalan_yeni := k.kalan - gec_od - dusen; gec_yeni := k.gecikmis - gec_od;
  end if;
  update oyun.sirketler set kasa = kasa - tutar, son_islem = t where id = k.sirket_id;
  update oyun.yatirim_kredisi set kalan = kalan_yeni, gecikmis = gec_yeni,
    anapara = anapara_yeni, toplam = toplam_yeni, taksit = taksit_yeni,
    durum = case when kalan_yeni <= 0 then 'kapandi' when gec_yeni > 0 then 'gecikmede' else 'aktif' end,
    kapanis = case when kalan_yeni <= 0 then t end where id = k.id;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
  values (k.sirket_id, t, -tutar,
    case when kapat and indirim > 0 then format('Yatırım kredisi #%s erken kapatıldı (%s): %s ₺ faiz indirimi, %s ₺ erken ödeme ücreti dahil', k.id, k.amac, oyun.tl(indirim), oyun.tl((ek->>'ucret')::numeric))
         when not kapat and indirim > 0 then format('Yatırım kredisi #%s ara ödemesi (%s): borçtan %s ₺ düştü (%s ₺ faiz indirimi), günlük taksit %s ₺ → %s ₺', k.id, k.amac, oyun.tl(gec_od + dusen), oyun.tl(indirim), oyun.tl(k.taksit), oyun.tl(taksit_yeni))
         else format('Yatırım kredisi #%s ödemesi (%s)', k.id, k.amac) end, 0, 0, 0);
  return jsonb_build_object('tamam', true, 'kalan', kalan_yeni, 'kapandi', kalan_yeni <= 0, 'odenen', tutar, 'indirim', indirim, 'taksit', taksit_yeni, 'dusen', gec_od + dusen);
end $function$;

-- =====================================================================
-- 2) YÜKSEK MAHKEME DOSYA ÖDENEĞİ (Destek #3448)
--    Üye bir dosyada ilk kez oy verdiğinde dosya ödeneği alır (dosya başına bir kez). Günlük tavan vardır.
--    Para Hazine'den çıkar (kalem: kanuni ödemeler). Tutar ve tavan oyun.mahkeme_ayar'dan değiştirilir.
alter table oyun.mahkeme_ayar add column if not exists dosya_odenek numeric not null default 2000;
alter table oyun.mahkeme_ayar add column if not exists dosya_odenek_gunluk integer not null default 10;
create table if not exists oyun.yargic_odenek (
  dava_id bigint not null, uye uuid not null, tutar numeric not null default 0, zaman timestamptz not null default now(),
  primary key (dava_id, uye));
create index if not exists yargic_odenek_uye_zaman on oyun.yargic_odenek (uye, zaman);
alter table oyun.yargic_odenek enable row level security;
revoke all on oyun.yargic_odenek from public, anon, authenticated;

create or replace function oyun.tg_yargic_dosya_odenek() returns trigger
 language plpgsql security definer set search_path to '' as $function$
declare a oyun.mahkeme_ayar; t timestamptz := coalesce(new.zaman, oyun.simdi()); v numeric; n integer; ilk boolean;
  bugun timestamptz := (coalesce(new.zaman, oyun.simdi()) at time zone 'Europe/Istanbul')::date at time zone 'Europe/Istanbul';
begin
  select * into a from oyun.mahkeme_ayar limit 1;
  v := coalesce(a.dosya_odenek, 0);
  if v <= 0 or not oyun.mahkeme_uyesi_mi(new.uye) then return null; end if;
  if exists (select 1 from oyun.yargic_odenek y where y.dava_id = new.dava_id and y.uye = new.uye) then return null; end if;
  perform pg_advisory_xact_lock(98771, pg_catalog.hashtext(new.uye::text));
  select count(*) into n from oyun.yargic_odenek y where y.uye = new.uye and y.zaman >= bugun and y.tutar > 0;
  if n >= coalesce(a.dosya_odenek_gunluk, 10) then v := 0; end if;                              -- günlük tavan doldu: kayıt düşülür, ödeme yok
  if v > 0 and coalesce((select hazine from oyun.ulke where id = 1), 0) * 1000000 < v then return null; end if;   -- Hazine boşsa ödenmez
  ilk := not exists (select 1 from oyun.yargic_odenek y where y.uye = new.uye and y.tutar > 0);
  insert into oyun.yargic_odenek (dava_id, uye, tutar, zaman) values (new.dava_id, new.uye, v, t) on conflict do nothing;
  if not found or v <= 0 then return null; end if;
  perform oyun.hazine_kaydet('mevzuat', -v / 1000000.0, 'Yüksek Mahkeme dosya ödeneği');
  perform oyun.para_islem(new.uye, v, 'gelir', format('Yüksek Mahkeme dosya ödeneği · Dosya #%s', new.dava_id), t, 0);
  if ilk then
    perform oyun.bildir(new.uye, format('Yüksek Mahkeme dosya ödeneği: oy verdiğin her dosya için %s ₺ cüzdanına yatar (dosya başına bir kez, günde en çok %s dosya). Ödemeler hesap hareketlerinde görünür.',
      oyun.tl(v), coalesce(a.dosya_odenek_gunluk, 10)), t);
  end if;
  return null;
exception when others then
  raise warning 'yargic_dosya_odenek: %', sqlerrm;   -- ödenek hatası oyu engellemez
  return null;
end $function$;
drop trigger if exists yargic_dosya_odenek on oyun.adliye_karar_oy;
create trigger yargic_dosya_odenek after insert on oyun.adliye_karar_oy for each row execute function oyun.tg_yargic_dosya_odenek();
