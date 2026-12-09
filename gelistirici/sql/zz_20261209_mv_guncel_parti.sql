-- =====================================================================
--  09.12.2026 · 2026.12.09-18  PARTİ DEĞİŞTİREN MİLLETVEKİLİ: GÜNCEL PARTİ ESAS
--  Destek #1642 (Cimri_Arsaa): ara seçimde CYP'den seçilip DETP'ye geçen vekile hâlâ CYP grup kararı bildirimi geliyordu.
--  Sebep: bazı fonksiyonlar vekilin partisini makamlar.parti_id'den (SEÇİLDİĞİ parti) okuyordu. Gerçekte parti değiştiren
--  milletvekili yeni partisinin grubuna geçer; oyunun Meclis sandalye sayımı (vekil_parti_sayim, aktif_mv_parti) zaten
--  profiller.parti_id'yi esas alıyor. Canlıda 92 vekilde iki değer farklıydı.
--  Düzeltilen (yerinde yama, yalnız GÖREVDEKİ vekil sorguları): grup_karar bildirimi, siyasi_sistem, genel_merkez_panel,
--  il_masa, ay_raporu, aym_basvur, adliye_mahkeme. Geçmiş dönem listeleri (meclis_vekiller dönem kipi) seçildiği partiyi
--  göstermeye devam eder. Veri değişmez; makamlar.parti_id seçim kaydı olarak kalır.
-- =====================================================================
do $yama$
declare f text; d text; y text; n int := 0;
begin
  foreach f in array array['public.grup_karar(bigint,text)', 'public.siyasi_sistem()', 'public.genel_merkez_panel(bigint)',
                           'public.il_masa(bigint,integer)', 'public.ay_raporu(date)', 'public.adliye_mahkeme()'] loop
    if to_regprocedure(f) is null then raise notice '% yok, atlandı', f; continue; end if;
    d := pg_get_functiondef(f::regprocedure);
    if position('mv_guncel_parti' in d) > 0 then continue; end if;
    y := regexp_replace(d, '(tur\s*=\s*''mv''[^;]{0,80}?)m\.parti_id(\s*=)',
                        '\1(select z.parti_id from oyun.profiller z where z.id = m.user_id /* mv_guncel_parti */)\2', 'g');
    if y = d then raise exception '%: yama noktası bulunamadı', f; end if;
    execute y; n := n + 1;
  end loop;
  -- aym_basvur: takma adsız sorgu
  d := pg_get_functiondef('public.aym_basvur(bigint,text)'::regprocedure);
  if position('mv_guncel_parti' in d) = 0 then
    y := replace(d, 'where tur = ''mv'' and bit is null and parti_id = pid',
                    'where tur = ''mv'' and bit is null and (select z.parti_id from oyun.profiller z where z.id = user_id /* mv_guncel_parti */) = pid');
    if y = d then raise exception 'aym_basvur: yama noktası bulunamadı'; end if;
    execute y; n := n + 1;
  end if;
  raise notice 'mv_guncel_parti: % fonksiyon yamalandı', n;
end $yama$;
