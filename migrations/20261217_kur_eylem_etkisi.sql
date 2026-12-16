-- 2026-12-17 (Ercan: "Eylemler pariteyi etkilemiyor, etkilemeli"):
-- Teşhis: eylemler zaten kur motorundaydı (16.12 akşamı +%3,1 baskı) ama (1) etkisi ilin büyüklüğüne ve süresine bakmıyordu,
-- (2) kur yeni baskıya çok yavaş yaklaşıyordu (yarılanma ~5,5 saat), (3) oyuncu nedenini hiçbir ekranda görmüyordu.
-- Yeni: eylem etkisi = seviye × il ağırlığı (MV sayısı) × kırmızı alarm × süre; ülke geneli tavan %12.
-- Kur yükselen baskıya ~2,7 saatte yarı yarıya yetişir (düşüşte eskisi gibi yavaş). Eylem baskısı %2'yi geçince günde bir ajans haberi.
do $do$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.kur_motor_etkenler()'::regprocedure);
  if position('kırmızı alarmda' in d) = 0 then
    y := replace(d, E'  ay jsonb;\nbegin', E'  ay jsonb; kr int := 0;\nbegin');
    y := replace(y,
E'  select count(*), coalesce(sum(least(100,greatest(0,seviye))),0) + 25*count(*) filter (where seviye>=75)\n    into n, s from oyun.sokak_eylem where durum=''aktif'';\n  if n>0 then v := round(least(0.06, s/100*0.015),4); h:=h+v;\n    l := l || jsonb_build_object(''ad'',''Halk eylemleri (''||n||'' aktif)'',''etki'',v); end if;',
E'  -- 17.12.2026: büyük ilde, kırmızı alarmda ve uzun süren eylem kuru daha çok iter (il ağırlığı 0,6–1; kırmızı ×1,6; 3 günde ×2)\n  select count(*), count(*) filter (where e.seviye>=75),\n         coalesce(sum(least(100,greatest(0,e.seviye))/100.0 * (0.6+0.4*least(1,coalesce(i.mv,1)/30.0))\n                      * (case when e.seviye>=75 then 1.6 else 1 end)\n                      * (1+least(1, extract(epoch from (now()-coalesce(e.baslangic,now())))/259200.0))),0)\n    into n, kr, s from oyun.sokak_eylem e left join oyun.iller i on i.id=e.il_id where e.durum=''aktif'';\n  if n>0 and s>0 then v := round(least(0.12, s*0.03),4); h:=h+v;\n    l := l || jsonb_build_object(''ad'',''Halk eylemleri (''||n||'' aktif''||case when kr>0 then '', ''||kr||'' tanesi kırmızı alarmda'' else '''' end||'')'',''etki'',v); end if;');
    if position('kırmızı alarmda' in y) = 0 then raise exception 'kur_motor_etkenler: eylem bölümü bulunamadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.kur_motor_guncelle()'::regprocedure);
  if position('kur_eylem:' in d) = 0 then
    y := replace(d, 'k := case when m.hedef > m.stres then 1.0/48 else 1.0/144 end;', 'k := case when m.hedef > m.stres then 1.0/24 else 1.0/144 end;');
    y := replace(y, E'  m.etkenler := e->''liste'';\n',
E'  m.etkenler := e->''liste'';\n  -- 17.12.2026: eylem baskısı %2''yi geçince günde bir ajans haberi\n  select (x->>''etki'')::numeric, x->>''ad'' into cv, metin from jsonb_array_elements(m.etkenler) x where x->>''ad'' like ''Halk eylemleri%'' limit 1;\n  if coalesce(cv,0) >= 0.02 then\n    insert into oyun.ajans_haberleri(kaynak_anahtar,kategori,baslik,ozet,metin,oncelik)\n    values(''kur_eylem:''||to_char(now() at time zone ''Europe/Istanbul'',''YYYYMMDD''),''ekonomi'',''Sokak eylemleri piyasayı tedirgin ediyor'',\n      ''Süren halk eylemleri TL üzerinde yaklaşık %''||replace(to_char(round((exp(cv)-1)*100,1),''FM990D0''),''.'','','')||'' değer kaybı baskısı oluşturuyor.'',\n      metin||'' döviz kurlarını yukarı itiyor. Eylemler büyüdükçe, kırmızı alarma geçtikçe ve uzadıkça baskı artar; hükümet eylemi ne kadar hızlı çözerse kur o kadar çabuk sakinleşir.'', 50)\n    on conflict (kaynak_anahtar) do nothing;\n  end if;\n  metin := null;\n');
    if y = d or position('kur_eylem:' in y) = 0 or position('1.0/24' in y) = 0 then raise exception 'kur_motor_guncelle: yama uygulanamadı'; end if;
    execute y;
  end if;
end $do$;
