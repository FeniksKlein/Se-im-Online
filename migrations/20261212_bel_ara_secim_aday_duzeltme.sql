-- 12.12.2026 — BELEDİYE ARA SEÇİMİ: ADAYI OLAN PARTİ SANDIKTA OLSUN + SÜREÇ UZASIN (sunucu; mağaza güncellemesi gerekmez)
-- Olay (Destek #2000/#2026, Bingöl): başkanlık 11.12 13.57'de boşaldı; ön seçim ertesi sabah 06.00–07.00 (1 saat, 0 oy),
-- seçim 08.00–22.00. DETP ve JÖN adayı genel başkan atamasıyla belirliyor; DETP'nin atadığı aday gece çekildi, JÖN hiç atamadı.
-- Ön seçime başvuran 3 üyeleri (DETP 2, JÖN 1) "atama yok" diye sandığa geçmedi; genel başkanlara uyarı da gitmemişti.
-- Ercan: "Mantıklı olanları yap; adayları belliyse seçime girebilsin veya seçim sürecini uzat."
--  1) _sonuc_tek_kazanan_on (bel): atama yöntemli parti o ilde atama yapmadıysa ön seçime başvuran üyesi
--     (en çok oy, eşitlikte ilk başvuran) aday olur. Atama yaptıysa atanan kişi geçer (değişmedi).
--  2) ara_secim_olustur (bel): ön seçim ertesi gün 08.00–20.00 (eskisi 06.00–07.00), seçim bir sonraki gün 08.00–22.00.
--     Aday başvurusu/atama ön seçim bitene kadar. Atama yöntemli partilerin genel başkanına bildirim gider.
--  3) oyun.ara_bel_atama_hatirlat(): ön seçimin bitmesine 4 saatten az kala atama yapmamış genel başkana tek hatırlatma.
--  4) Bingöl (seçim 272724): DETP adayı dogukkan (ilk başvuran) ve JÖN adayı TURK sandığa eklendi; oy verme
--     13.12 22.00'ye uzatıldı (sonuç 22.15, göreve başlama 23.00). Bingöl'deki oyunculara ve adaylara bildirim.

create table if not exists bakim.fonksiyon_yedek_20261212b (ad text, tanim text, zaman timestamptz default now());

do $$
declare e jsonb; d text; r record; yeni text;
  degisim jsonb := jsonb_build_array(
    -- 1) Atama yapılmadıysa başvuran üye aday olur
    jsonb_build_array('_sonuc_tek_kazanan_on',
      'or atama_sira is not null)',
      'or atama_sira is not null
           or not exists (select 1 from oyun.adaylar x where x.secim_id = s.id and x.parti_id = adaylar.parti_id
                            and coalesce(x.il_id, 0) = coalesce(adaylar.il_id, 0) and x.atama_sira is not null) /*ATAMA_YOKSA_BASVURAN*/)'),
    -- 2) Ara seçim takvimi: ön seçim ertesi gün 08–20, seçim bir sonraki gün 08–22
    jsonb_build_array('ara_secim_olustur',
      'ilk_gun := (t at time zone ''Europe/Istanbul'')::date + 1;',
      'ilk_gun := (t at time zone ''Europe/Istanbul'')::date + 1; ikinci_gun := ilk_gun + 1; /*ARA_BEL_UZUN*/'),
    jsonb_build_array('ara_secim_olustur',
      'oyun.tr_an(ilk_gun,6),
      oyun.tr_an(ilk_gun,6),oyun.tr_an(ilk_gun,7),
      oyun.tr_an(ilk_gun,7,5)',
      'oyun.tr_an(ilk_gun,20),
      oyun.tr_an(ilk_gun,8),oyun.tr_an(ilk_gun,20),
      oyun.tr_an(ilk_gun,20,5)'),
    jsonb_build_array('ara_secim_olustur',
      'values (''bel'',dm,null,null,oyun.tr_an(ilk_gun,8),
      oyun.tr_an(ilk_gun,22),oyun.tr_an(ilk_gun,22,15),oyun.tr_an(ilk_gun,23),',
      'values (''bel'',dm,null,null,oyun.tr_an(ikinci_gun,8),
      oyun.tr_an(ikinci_gun,22),oyun.tr_an(ikinci_gun,22,15),oyun.tr_an(ikinci_gun,23),'),
    jsonb_build_array('ara_secim_olustur',
      'perform oyun.olay(''secim'',format(''%s ilinde belediye baskanligi bosaldi: ertesi gun yalniz bu ilde secim yapilacak.'',(select ad from oyun.iller where id=p_il)),p_il,null,t);',
      'perform oyun.olay(''secim'',format(''%s ilinde belediye başkanlığı boşaldı: %s 08.00–20.00 ön seçim, %s 08.00–22.00 seçim yapılacak.'',
      (select ad from oyun.iller where id=p_il), to_char(ilk_gun,''DD.MM''), to_char(ikinci_gun,''DD.MM'')),p_il,null,t);
    perform oyun.bildir(pa.gb, format(''%s belediye başkanlığı boşaldı. Partin belediye adayını genel başkan atamasıyla belirliyor: %s adayını %s 20.00''''ye kadar Aday Belirleme ekranından ata. Atama yapmazsan ön seçime başvuran üyelerinden en çok oy alan (eşitlikte ilk başvuran) aday olur. Seçim %s 08.00–22.00.'',
      (select ad from oyun.iller where id=p_il), (select ad from oyun.iller where id=p_il), to_char(ilk_gun,''DD.MM''), to_char(ikinci_gun,''DD.MM'')), t)
    from oyun.partiler pa where pa.gb is not null and not coalesce(pa.kapali,false) and oyun.parti_yontem(pa.id,''bel'') = ''atama''; /*ARA_BEL_GB_BILDIR*/'),
    jsonb_build_array('ara_secim_olustur',
      '''oy_bas'',oyun.tr_an(ilk_gun,8),''goreve_bas'',oyun.tr_an(ilk_gun,23));',
      '''oy_bas'',oyun.tr_an(ikinci_gun,8),''goreve_bas'',oyun.tr_an(ikinci_gun,23));')
  );
begin
  for e in select * from jsonb_array_elements(degisim) loop
    select p.oid into r from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = e->>0;
    d := pg_get_functiondef(r.oid);
    if strpos(d, e->>2) > 0 then continue; end if;
    if strpos(d, e->>1) = 0 then raise exception 'Metin bulunamadı (%): %', e->>0, left(e->>1, 80); end if;
    insert into bakim.fonksiyon_yedek_20261212b(ad, tanim) values (e->>0, d);
    execute replace(d, e->>1, e->>2);
  end loop;
end $$;

-- 3) Hatırlatma
create table if not exists oyun.ara_bel_atama_hatirlatma (secim_id bigint, parti_id bigint, zaman timestamptz default now(), primary key (secim_id, parti_id));
alter table oyun.ara_bel_atama_hatirlatma enable row level security;

create or replace function oyun.ara_bel_atama_hatirlat()
returns integer language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); r record; n int := 0;
begin
  for r in
    select s.id sid, s.oy_bit, s.hedef_il_id il, i.ad il_ad, pa.id pid, pa.gb
    from oyun.secimler s join oyun.iller i on i.id = s.hedef_il_id
    join oyun.partiler pa on pa.gb is not null and not coalesce(pa.kapali, false) and oyun.parti_yontem(pa.id, 'bel') = 'atama'
    where s.tur = 'bel_on' and s.ara and s.durum = 'bekliyor' and s.oy_bit > t and s.oy_bit <= t + interval '4 hours'
      and not exists (select 1 from oyun.adaylar a where a.secim_id = s.id and a.parti_id = pa.id and a.atama_sira is not null)
      and not exists (select 1 from oyun.ara_bel_atama_hatirlatma h where h.secim_id = s.id and h.parti_id = pa.id)
  loop
    insert into oyun.ara_bel_atama_hatirlatma(secim_id, parti_id) values (r.sid, r.pid) on conflict do nothing;
    perform oyun.bildir(r.gb, format('Hatırlatma: %s belediye ara seçimi için henüz aday atamadın. Son saat %s. Atama yapmazsan ön seçime başvuran üyelerinden en çok oy alan aday olur; başvuran yoksa partin sandıkta olmaz.',
      r.il_ad, to_char(r.oy_bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function oyun.ara_bel_atama_hatirlat() from public, anon, authenticated;

do $$ begin
  perform cron.unschedule('ara-bel-atama-hatirlat') where exists (select 1 from cron.job where jobname = 'ara-bel-atama-hatirlat');
  perform cron.schedule('ara-bel-atama-hatirlat', '9-59/15 * * * *', 'select oyun.ara_bel_atama_hatirlat()');
end $$;

-- 4) Bingöl düzeltmesi (seçim 272724, ön seçim 272723)
do $$
declare t timestamptz := oyun.simdi(); s oyun.secimler; eklenen text;
begin
  select * into s from oyun.secimler where id = 272724 and tur = 'bel' and hedef_il_id = 12 and durum = 'bekliyor';
  if s.id is null or s.oy_bit < t then return; end if;  -- yalnız seçim hâlâ sürüyorsa

  insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, vaat)
  select 272724, a.user_id, a.parti_id, a.il_id, a.basvuru_at, a.vaat
  from (select distinct on (a.parti_id) a.* from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
        where a.secim_id = 272723 and a.parti_id in (25, 26) and pr.parti_id = a.parti_id and not coalesce(pr.yasakli, false)
        order by a.parti_id, a.oy desc, a.basvuru_at, a.id) a
  on conflict (secim_id, user_id) do nothing;

  update oyun.secimler set oy_bit = timestamptz '2026-12-13 22:00:00+03', sonuc_at = timestamptz '2026-12-13 22:15:00+03',
         goreve_bas = timestamptz '2026-12-13 23:00:00+03'
  where id = 272724;

  select string_agg(pa.kisa || ' adayı ' || pr.kad, ' ve ' order by pa.kisa) into eklenen
  from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id join oyun.partiler pa on pa.id = a.parti_id
  where a.secim_id = 272724 and a.parti_id in (25, 26);

  perform oyun.bildir(pr.id, format('Bingöl belediye seçimi uzatıldı: %s de sandıkta. Oy verme yarın (13 Aralık) 22.00''ye kadar sürüyor; sonuç 22.15''te.', eklenen), t)
  from oyun.profiller pr where pr.il_id = 12 and not coalesce(pr.yasakli, false) and not oyun.pasif_mi(pr.son_gorulme, t);

  perform oyun.bildir(pr.id, 'Bingöl ön seçiminde partinden iki aday adayı vardı ve genel başkan atama yapmamıştı; oy eşit (0) olduğu için kurala göre ilk başvuran (dogukkan) partinin adayı oldu.', t)
  from oyun.profiller pr where pr.kad = 'oyuncu_81563';

  perform oyun.olay('secim', format('Bingöl belediye seçimi 13 Aralık 22.00''ye uzatıldı; %s de sandıkta.', eklenen), 12::smallint, null, t);
end $$;
