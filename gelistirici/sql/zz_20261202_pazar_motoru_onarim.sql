-- =====================================================================
-- 2026.12.02-3 · PAZAR MOTORU ONARIMI (Ercan: "Sanayi şirketlerinin geliri çok kötüymüş, düzenleme yap")
-- KÖK NEDEN: oyun.ana_faaliyet_ac() yeni şirketi pazara yerleştirirken en kârlı ili ararken il değiştiriyor;
-- sahibinin o ilde aynı sektörde başka şirketi varsa tg_paravan ("Rekabet kuralı ... paravan") hata fırlatıyor.
-- Hata yakalanmadığı için bütün pazar_tick turu (yeni şirket yerleştirme + ihale + rekabet + ajans +
-- 18.00 sonrası günlük kazanç + piyasa endeksi) 28.11.2026 18:00'den beri her 10 dakikada bir geri alınıyordu
-- (zamanlayıcıda 846 hata). Sonuç: 28.11'den sonra kurulan 61 şirket (17 sanayi) hiç pazara bağlanmadı ve
-- hiç günlük gelir almadı; eski şirketlerin günlük kazancı yalnız sahipleri ekranı açınca işleniyordu.
-- ONARIM:
--   * ana_faaliyet_ac: her şirket ayrı alt işlemde; il araması paravan kuralına uyan illerle yapılır
--     (kural gevşetilmez); hiçbir uygun il yoksa şirket atlanır ve hata kaydı düşer, tur durmaz.
--   * pazar_tick: her alt adım ve her şirketin günlük hesabı ayrı alt işlemde; biri hata verse diğerleri işler.
--   * Kaçırılan günler pazar_hesapla'nın mevcut telafi döngüsüyle (en çok 30 gün) ödenir; yeni yerleşen
--     şirketlerin ilk kazanç günü kuruluş + 1 gün (mevcut kural).
-- =====================================================================

create or replace function oyun.ana_faaliyet_ac() returns integer
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; v_il smallint; c smallint; en_il smallint; en_net numeric; h numeric; ok boolean; hata text;
  adaylar smallint[];
begin
  perform set_config('oyun.ekonomi3_oto', '1', true);
  for r in select s.* from oyun.sirketler s
           where s.aktif and s.sektor in (select kod from oyun.pazar_sektor)
             and not exists (select 1 from oyun.pazar_sirket p where p.sirket_id = s.id)
             and s.kurulus < now() - interval '2 minutes'
           order by s.id limit 100
  loop
    begin
      v_il := coalesce((select il_id from oyun.eko_isletmeler where sirket_id = r.id),
                       (select il_id from oyun.profiller where id = oyun.sirket_sahibi(r.id)),
                       (select il_id from oyun.profiller where id = r.kurucu), 34);
      ok := false;
      -- Önce tercih edilen il, sonra büyük iller, en son bütün iller: paravan kuralına uyan ilk il
      adaylar := array[v_il, 34, 6, 35, 16, 7, 41, 1, 42, 27, 33]::smallint[]
                 || (select array_agg(id order by id) from oyun.iller);
      foreach c in array adaylar loop
        begin
          insert into oyun.pazar_sirket(sirket_id, il_id, fiyat, kalite, kaynak)
          values (r.id, c, 2, 1, case when r.sektor = 'enerji' then 'dogalgaz' end);
          ok := true; v_il := c; exit;
        exception when unique_violation then ok := true; exit;
                  when others then null;   -- paravan vb.: sıradaki il
        end;
      end loop;
      if not ok then
        perform oyun.tick_hata_yaz('ana_faaliyet_ac #' || r.id, 'Paravan kuralına uyan il bulunamadı; şirket pazara yerleştirilemedi.', null);
        continue;
      end if;
      if not exists (select 1 from oyun.eko_isletmeler where sirket_id = r.id) then
        en_il := v_il;
        en_net := (oyun.pazar_tahmin(r.id)->>'net')::numeric;
        foreach c in array array[34, 6, 35, 16, 7, 41, 1, 42, 27, 33]::smallint[] loop
          continue when c = v_il;
          begin
            update oyun.pazar_sirket set il_id = c where sirket_id = r.id;
            h := (oyun.pazar_tahmin(r.id)->>'net')::numeric;
            if h > en_net then en_net := h; en_il := c; end if;
          exception when others then null;   -- paravan kuralına takılan il denenmez
          end;
        end loop;
        update oyun.pazar_sirket set il_id = en_il where sirket_id = r.id and il_id is distinct from en_il;
      end if;
      update oyun.sirketler set sonraki_kazanc = least(coalesce(sonraki_kazanc, now()), greatest(kurulus + interval '1 day', now() - interval '29 days'))
        where id = r.id;
      n := n + 1;
    exception when others then
      get stacked diagnostics hata = message_text;
      perform oyun.tick_hata_yaz('ana_faaliyet_ac #' || r.id, hata, null);
    end;
  end loop;
  perform set_config('oyun.ekonomi3_oto', '', true);
  update oyun.sirketler s set sonraki_kazanc = s.kurulus + interval '1 day'
    where s.aktif and s.sonraki_kazanc > now() + interval '1 day'
      and exists (select 1 from oyun.pazar_sirket p where p.sirket_id = s.id)
      and not exists (select 1 from oyun.eko_gunluk g where g.sirket_id = s.id);
  return n;
end $$;

create or replace function oyun.pazar_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; adim text; hata text; ayr text;
begin
  foreach adim in array array['ana_faaliyet_ac', 'ihale_tick', 'rekabet_tick', 'ajans_tick'] loop
    begin
      execute format('select oyun.%I()', adim);
    exception when others then
      get stacked diagnostics hata = message_text, ayr = pg_exception_context;
      perform oyun.tick_hata_yaz('pazar_tick › ' || adim, hata, ayr);
    end;
  end loop;
  if extract(hour from (oyun.simdi() at time zone 'Europe/Istanbul')) >= 18 then
    for r in select s.id from oyun.sirketler s
      where s.aktif and s.sonraki_kazanc <= oyun.simdi()
        and not exists(select 1 from oyun.npc_urun_katalog np where np.sektor=s.sektor)
        and (exists (select 1 from oyun.pazar_sirket ps where ps.sirket_id=s.id) or s.sektor='ajans')
      order by s.sonraki_kazanc limit 200 loop
      begin
        perform oyun.sirket_hesapla(r.id); n := n + 1;
      exception when others then
        get stacked diagnostics hata = message_text, ayr = pg_exception_context;
        perform oyun.tick_hata_yaz('pazar_tick › sirket_hesapla #' || r.id, hata, ayr);
      end;
    end loop;
  end if;
  begin
    perform oyun.piyasa_endeks_tick();
  exception when others then
    get stacked diagnostics hata = message_text, ayr = pg_exception_context;
    perform oyun.tick_hata_yaz('pazar_tick › piyasa_endeks_tick', hata, ayr);
  end;
  return n;
end $$;

revoke all on function oyun.ana_faaliyet_ac(), oyun.pazar_tick() from public, anon, authenticated;

-- Sanayi dengesi (02.12.2026): olgunluktaki günlük net getiri medyanı %1,29 ile en düşük sektördü
-- (ticaret %1,56, bilişim %1,64, medya %1,79). Personel katsayısı 1,4 → 1,15, sabit gider 0,055 → 0,05:
-- medyan %1,57 (küçük şirket %1,09 → %1,47, 1 milyon üstü %0,58 → %0,82). Kademeli getiri tavanı aynen geçerli.
update oyun.pazar_sektor set personel = 1.15, sabit = 0.05 where kod = 'sanayi' and (personel <> 1.15 or sabit <> 0.05);
