-- 12.12.2026 14.30 — BİNGÖL BELEDİYE ARA SEÇİMİ: DETP/JÖN ADAYINI GENEL BAŞKAN 19.00'A KADAR ATASIN, OY VERME YARIN 12.00'DE BİTSİN
-- Ercan: "Aday belirlemeyi parti içinde yapsınlar, genel başkanları atasın; atarsa o kişi, atamazsa başvuranlardan biri rastgele
--         aday olsun, pusulaya otomatik yansısın. Oy verme yarın öğlen 12'ye uzatılsın. Genel başkanlara, ildeki partililere ve
--         tüm Bingöllülere bildirim." Son saat: 19.00 (Ercan seçti).
--  • Ön seçim 272723 yalnız atama için yeniden açılır: durum 'bekliyor', oy_bas = oy_bit = 19.00 (oylama açılmaz, başvuru kapalı),
--    sonuc_at 19.10 (otomatik sonuçlandırma beklemesin diye; 19.00'da oyun.bingol_atama_kesinlestir() kapatır).
--    Genel başkan mevcut "Aday Belirleme" ekranından (parti_aday_ata) atar.
--  • DETP adayı dogukkan pusuladan geçici olarak çıkar (oyu yoktu); JÖN'ün tek başvuranı TURK pusulada kalır.
--  • 19.00: DETP ve JÖN için atanan kişi, yoksa ön seçime başvuranlardan rastgele biri pusulaya (272724) yazılır.
--  • 272724: oy verme 13.12 12.00'de biter, sonuç 12.15, göreve başlama 13.00.

do $$
declare t timestamptz := oyun.simdi();
begin
  if not exists (select 1 from oyun.secimler where id = 272724 and durum = 'bekliyor') then return; end if;

  update oyun.secimler set durum = 'bekliyor',
         oy_bas = timestamptz '2026-12-12 19:00:00+03', oy_bit = timestamptz '2026-12-12 19:00:00+03',
         sonuc_at = timestamptz '2026-12-12 19:10:00+03'
   where id = 272723;

  update oyun.secimler set oy_bit = timestamptz '2026-12-13 12:00:00+03', sonuc_at = timestamptz '2026-12-13 12:15:00+03',
         goreve_bas = timestamptz '2026-12-13 13:00:00+03'
   where id = 272724;

  delete from oyun.adaylar a where a.secim_id = 272724 and a.parti_id = 25
    and not exists (select 1 from oyun.oylar o where o.secim_id = 272724 and o.aday_id = a.id);

  -- Diğer atama yöntemli partilere genel hatırlatma gitmesin (bu yeniden açma yalnız DETP ve JÖN için)
  insert into oyun.ara_bel_atama_hatirlatma(secim_id, parti_id)
  select 272723, pa.id from oyun.partiler pa on conflict do nothing;

  -- Genel başkanlar
  perform oyun.bildir(pa.gb, format('Bingöl belediye ara seçimi: %s adayını bugün 19.00''a kadar Aday Belirleme ekranından, ön seçime başvuran üyeler arasından ata (%s). Atama yapmazsan başvuranlardan biri rastgele aday olur ve pusulaya otomatik eklenir. Oy verme yarın (13 Aralık) öğlen 12.00''de biter.',
      pa.kisa, (select string_agg(pr.kad, ', ' order by a.basvuru_at) from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id where a.secim_id = 272723 and a.parti_id = pa.id)), t)
  from oyun.partiler pa where pa.id in (25, 26) and pa.gb is not null;

  -- Bingöl'deki DETP ve JÖN üyeleri
  perform oyun.bildir(pr.id, format('Bingöl belediye adayımızı genel başkanımız bugün 19.00''a kadar atayacak; atama yapılmazsa başvuranlardan biri rastgele aday olacak. Bingöl belediye seçimi yarın (13 Aralık) öğlen 12.00''ye kadar uzatıldı.'), t)
  from oyun.profiller pr join oyun.partiler pa on pa.id = pr.parti_id
  where pr.il_id = 12 and pr.parti_id in (25, 26) and pr.id is distinct from pa.gb and not coalesce(pr.yasakli, false);

  -- Bütün Bingöllüler (önceki "22.00" bildiriminin düzeltmesi)
  perform oyun.bildir(pr.id, 'Bingöl belediye seçimi yarın (13 Aralık) öğlen 12.00''ye kadar uzatıldı; sonuç 12.15''te açıklanacak. DETP ve JÖN adayları bugün 19.00''da kesinleşip pusulaya eklenecek.', t)
  from oyun.profiller pr where pr.il_id = 12 and not coalesce(pr.yasakli, false) and not oyun.pasif_mi(pr.son_gorulme, t);

  perform oyun.olay('secim', 'Bingöl belediye seçimi 13 Aralık 12.00''ye uzatıldı. DETP ve JÖN adaylarını genel başkanları bugün 19.00''a kadar belirleyecek.', 12::smallint, null, t);
end $$;

-- 19.00: atananı ya da rastgele bir başvuranı pusulaya yaz
create or replace function oyun.bingol_atama_kesinlestir()
returns text language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); pa record; sec record; ozet text := ''; yol text;
begin
  if not exists (select 1 from oyun.secimler where id = 272723 and durum = 'bekliyor') then return 'zaten kapalı'; end if;
  if not exists (select 1 from oyun.secimler where id = 272724 and durum = 'bekliyor' and oy_bit > t) then return 'seçim bitmiş'; end if;

  for pa in select id, kisa, gb from oyun.partiler where id in (25, 26) loop
    sec := null; yol := 'atama';
    select a.user_id, a.vaat, a.basvuru_at into sec from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
     where a.secim_id = 272723 and a.parti_id = pa.id and a.atama_sira is not null and pr.parti_id = pa.id and not coalesce(pr.yasakli, false)
     order by a.atama_sira limit 1;
    if sec.user_id is null then
      yol := 'rastgele';
      select a.user_id, a.vaat, a.basvuru_at into sec from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
       where a.secim_id = 272723 and a.parti_id = pa.id and not coalesce(a.atama_ekleme, false) and pr.parti_id = pa.id and not coalesce(pr.yasakli, false)
       order by random() limit 1;
    end if;
    if sec.user_id is null then ozet := ozet || pa.kisa || ': aday yok; '; continue; end if;

    delete from oyun.adaylar a where a.secim_id = 272724 and a.parti_id = pa.id and a.user_id <> sec.user_id
      and not exists (select 1 from oyun.oylar o where o.secim_id = 272724 and o.aday_id = a.id);
    insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, vaat)
    values (272724, sec.user_id, pa.id, 12, coalesce(sec.basvuru_at, t), sec.vaat) on conflict (secim_id, user_id) do nothing;

    perform oyun.bildir(sec.user_id, format('%s seni Bingöl belediye başkanı adayı olarak belirledi (%s); adın pusulada. Oy verme yarın 12.00''de biter.',
      pa.kisa, case when yol = 'atama' then 'genel başkan ataması' else 'atama yapılmadığı için başvuranlar arasından rastgele' end), t);
    if pa.gb is not null then
      perform oyun.bildir(pa.gb, format('Bingöl belediye adayınız kesinleşti: %s (%s).', oyun.kad(sec.user_id),
        case when yol = 'atama' then 'senin atamanla' else 'atama yapılmadığı için rastgele' end), t);
    end if;
    ozet := ozet || pa.kisa || ' adayı ' || oyun.kad(sec.user_id) || ' (' || yol || '); ';
  end loop;

  update oyun.secimler set durum = 'tamam' where id = 272723;

  perform oyun.bildir(pr.id, format('Bingöl belediye seçiminde adaylar kesinleşti: %s. Oy verme yarın öğlen 12.00''de biter.',
      (select string_agg(coalesce(p.kisa, 'Bağımsız') || ' ' || oyun.kad(a.user_id), ', ' order by p.kisa) from oyun.adaylar a left join oyun.partiler p on p.id = a.parti_id where a.secim_id = 272724)), t)
  from oyun.profiller pr where pr.il_id = 12 and not coalesce(pr.yasakli, false) and not oyun.pasif_mi(pr.son_gorulme, t);

  perform cron.unschedule('bingol-atama-1900') where exists (select 1 from cron.job where jobname = 'bingol-atama-1900');
  return ozet;
end $$;
revoke all on function oyun.bingol_atama_kesinlestir() from public, anon, authenticated;

do $$ begin
  perform cron.unschedule('bingol-atama-1900') where exists (select 1 from cron.job where jobname = 'bingol-atama-1900');
  perform cron.schedule('bingol-atama-1900', '0 16 12 12 *', 'select oyun.bingol_atama_kesinlestir()');  -- 16.00 UTC = 19.00 TR
end $$;
