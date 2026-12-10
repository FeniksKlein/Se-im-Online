-- 10.12.2026 · ONAY BEKLİYOR (canlıya UYGULANMADI) · Belediye tekrar seçimlerinde tek bildirim
-- Sorun: eşitlik çıkan illerde tekrar seçimi aynı saatte (11.12.2026 22.00, 11 il) yapılır. Her il ayrı bir
-- 'bel' seçimi olduğu için oyun.secim_gecesi_tick her il için ayrı bildirim gönderir: 11 il × 3 aşama = 33 bildirim.
-- Düzeltme: o saatteki tekrar seçimleri için yalnız ilk seçim bildirim/Gündem satırı yazar; metin il sayısını söyler
-- ("Belediye tekrar seçimi: sayım başladı · 11 ilde sandıklar açılıyor"). Diğer seçimlerde davranış aynı.
-- Uygulamak için: Ercan onay verince bu dosyanın tamamı Supabase'de çalıştırılır ve sql_birlestir.js listesine eklenir.

create or replace function oyun.secim_gecesi_tick() returns int
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); s oyun.secimler; g oyun.secim_gecesi; n int := 0;
        gecen numeric; hedef int; oz jsonb; baslik text; govde text; kisa text; push boolean; yuzde text;
        ana boolean; olay_metin text; onde_m text; tekrar boolean; grup_n int; grup_ilk bigint;
begin
  for s in select * from oyun.secimler
           where tur in ('mv','cb','cb2','bel') and t >= oy_bit and t < sonuc_at + interval '2 hours' loop
    perform oyun.secim_gecesi_hazirla(s.id);
  end loop;
  for g in select * from oyun.secim_gecesi
           where oyun.secim_gecesi_gecen(secim_id) >= 0
             and oyun.secim_gecesi_gecen(secim_id) < greatest(sure_sn + 300, 86400) and asama < 4 loop
    select * into s from oyun.secimler where id = g.secim_id;
    continue when s.durum = 'bekliyor' and g.mod <> 'canli';   -- eski düzen: sonuç yazılmadıysa bekle
    gecen := oyun.secim_gecesi_gecen(g.secim_id);
    hedef := case when gecen >= g.sure_sn then 4 when gecen >= g.sure_sn * .75 then 3
                  when gecen >= g.sure_sn * .5 then 2 when gecen >= g.sure_sn * .25 then 1 else 0 end;
    continue when hedef <= g.asama;
    oz := oyun.secim_gecesi_ozet(g.secim_id);
    -- 10.12.2026: aynı saatte birden çok ilde yapılan belediye tekrar seçimleri tek bildirimle duyurulur
    tekrar := s.tur = 'bel' and s.hedef_il_id is not null;
    grup_n := 1; grup_ilk := s.id;
    if tekrar then
      select count(*), min(c.id) into grup_n, grup_ilk from oyun.secimler c
       where c.tur = 'bel' and c.hedef_il_id is not null and c.oy_bit = s.oy_bit;
    end if;
    kisa := case when tekrar then 'Belediye tekrar seçimi'
                 else case s.tur when 'mv' then 'Genel seçim' when 'cb2' then 'Cumhurbaşkanlığı 2. tur' when 'bel' then 'Belediye seçimi' else 'Cumhurbaşkanlığı' end end;
    if g.mod = 'canli' then
      yuzde := replace(coalesce(oz->>'yuzde', '0'), '.', ',');
      onde_m := case when tekrar then ''
                     when oz->>'onde' = 'başa baş' then '. Yarış başa baş'
                     when s.tur = 'bel' then coalesce('. ' || (oz->>'onde'), '')   -- "X 23 ilde önde"
                     else coalesce('. Önde: ' || (oz->>'onde'), '') end;
      baslik := case hedef when 0 then case when tekrar then kisa || ': sayım başladı'
                                            when s.tur = 'bel' then 'Belediye seçimi: sayım başladı' else 'Seçim gecesi: sayım başladı' end
                           when 2 then kisa || ': sandıkların yarısı açıldı'
                           when 4 then kisa || ': sandıkların tamamı açıldı'
                           else kisa || ': açılan sandık %' || yuzde end;
      govde := case when tekrar and grup_n > 1 then
                      case hedef when 0 then grup_n || ' ilde sandıklar açılıyor. Sonuçları Seçim sekmesinde canlı izle.'
                                 when 4 then 'Kesin olmayan sonuçlar Seçim sekmesinde. Resmî sonuç saat '
                                             || to_char(s.sonuc_at at time zone 'Europe/Istanbul', 'HH24:MI') || '.'
                                 else grup_n || ' ilde sayım sürüyor. Sonuçlar Seçim sekmesinde.' end
                    else
                      case hedef when 0 then 'Sandıklar açılıyor. Sonuçları sandık sandık canlı izle.'
                                 when 4 then 'Kesin olmayan sonuçlar' || onde_m
                                             || '. Resmî sonuç saat ' || to_char(s.sonuc_at at time zone 'Europe/Istanbul', 'HH24:MI') || '.'
                                 else 'Açılan sandık %' || yuzde || ', ' || (oz->>'acilan_oy') || ' oy sayıldı' || onde_m || '.' end
               end;
      if tekrar and grup_n > 1 and hedef in (2, 4) then baslik := replace(baslik, kisa, 'Belediye tekrar seçimleri'); end if;
      -- aynı gecede CB ve MV varsa bildirimi ve Gündem satırını CB yarışı yazar; çeyreklerde bildirim yok
      ana := case when tekrar then s.id = grup_ilk
                  else s.tur in ('cb','cb2','bel') or not exists (select 1 from oyun.secimler c where c.tur = 'cb' and c.donem = s.donem) end;
      push := ana and hedef in (0, 2, 4);
      olay_metin := case when ana and hedef between 1 and 3 then 'Seçim gecesi · ' || baslik || ' · ' || govde end;
    else
      baslik := case hedef when 0 then kisa || ': sayım başladı'
                           when 4 then kisa || ': sayım tamamlandı'
                           else kisa || ': sayımın %' || (hedef * 25) || '''i tamam' end;
      govde := case hedef when 0 then 'Sandıklar il il açılıyor. Canlı sonuçları izlemek için dokun.'
                          else (oz->>'acilan_il') || '/' || (oz->>'toplam_il') || ' il açıldı'
                               || coalesce('. Önde: ' || (oz->>'onde'), '') || '.' end;
      push := s.tur in ('mv','cb2');
      olay_metin := case when hedef between 1 and 3 and s.tur in ('mv','cb2') then 'Seçim gecesi · ' || baslik || ' · ' || govde end;
    end if;
    if push then
      perform oyun.push_konuya('s_tum', null, baslik, govde, jsonb_build_object('ekran', 'secim', 'id', s.id));
    end if;
    if olay_metin is not null then
      perform oyun.olay('secim', olay_metin);
    end if;
    update oyun.secim_gecesi set asama = hedef where secim_id = g.secim_id;
    n := n + 1;
  end loop;
  return n;
end $$;
