-- 07.12.2026 · 2026.12.07-2 · KURUMLARIN AVUKAT ÜCRETLERİ ŞEFFAF VE DOĞRU
-- Yalnız gösterim: para hareketi, sözleşme ve ücret kuralları değişmez.
-- 1) Süresinde avukat tutmayan kuruma Baro avukat atayınca ücret kurum kasasından kesiliyor, dosyada ise
--    "Ücretsiz / adli yardım" yazıyordu. Kesilen tutar artık talepte saklanır ve dosyada gösterilir.
-- 2) avukat_durum.kurum_ucretleri: bakanlık kadrosu, parti/şirket danışmanlığı ve süren kurum davaları (kurum, avukat, ücret).
-- 3) Mağazadaki uygulama da görsün diye büro satırına danışmanlık bedelleri, kadrolu avukat satırına bakanlık ve maaş yazılır.
-- Yamalar işaretlidir (/* KURUM_UCRET */); tekrar çalıştırmak güvenlidir.

alter table oyun.baro_adli_yardim add column if not exists kurum_ucret numeric not null default 0;
comment on column oyun.baro_adli_yardim.kurum_ucret is 'Zorunlu temsilde kurum kasasından gerçekten kesilen Baro görevlendirme ücreti (₺).';

update oyun.baro_adli_yardim y set kurum_ucret = k.tutar
  from oyun.baro_kasa_hareket k
 where y.zorunlu and y.kurum_ucret = 0 and k.tur = 'zorunlu_temsil' and k.zaman = y.zaman
   and k.aciklama = format('Dava #%s zorunlu temsil ücreti (kurum kasasından)', y.dava_id);

create or replace function oyun.vekalet_ucreti(v oyun.avukat_vekaletleri) returns numeric
language sql stable set search_path to '' as $f$
  select case when v.kaynak = 'baro' and coalesce(v.ucret, 0) = 0 then coalesce(
      (select y.kurum_ucret from oyun.baro_adli_yardim y
        where y.dava_id = v.dava_id and y.taraf = v.taraf and y.avukat_id = v.avukat_id and y.zorunlu and y.durum = 'atandi'
        order by y.id desc limit 1), 0)
    else coalesce(v.ucret, 0) end
$f$;

create or replace function oyun.vekalet_ucret_metin(v oyun.avukat_vekaletleri) returns text
language sql stable set search_path to '' as $f$
  select case v.kaynak
    when 'danismanlik' then (select format('Danışmanlık: %s ₺ / %s gün', oyun.tl(s.ucret), s.gun) from oyun.hukuk_danismanlik s where s.id = v.sozlesme_id)
    when 'bakanlik' then (select format('Kadrolu avukat: %s ₺ / ay', oyun.tl(b.maas_aylik)) from oyun.bakanlik_avukat b
       where b.avukat_id = v.avukat_id and b.durum in ('aktif', 'bitti') order by (b.durum = 'aktif') desc, b.id desc limit 1)
    end
$f$;

create or replace function oyun.kurum_avukat_ucretleri() returns jsonb
language sql stable set search_path to '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('kurum', x.kurum, 'avukat', x.avukat, 'ucret', x.ucret, 'birim', x.birim) order by x.sira, x.ucret desc, x.kurum), '[]'::jsonb)
  from (
    select * from (
      select 1 sira, bk.ad kurum, 'Av. ' || oyun.kad(b.avukat_id) avukat, b.maas_aylik ucret, 'ay' birim
        from oyun.bakanlik_avukat b join oyun.bakanliklar bk on bk.kod = b.bakanlik where b.durum = 'aktif'
      union all
      select 2, s.kurum_ad, hb.ad, s.ucret, s.gun || ' gün'
        from oyun.hukuk_danismanlik s join oyun.hukuk_burolari hb on hb.id = s.buro_id
       where s.durum = 'aktif' and s.bit > oyun.simdi()
      union all
      select 3, case when v.taraf = 'davali' and d.davali_kurum_tur = 'makam' and d.davali_kurum_ad = 'Makam: cb' then 'Cumhurbaşkanlığı' else oyun.dava_taraf_ad(d, v.taraf) end,
             'Av. ' || oyun.kad(v.avukat_id), oyun.vekalet_ucreti(v), 'dava #' || d.id
        from oyun.adliye_davalar d join oyun.avukat_vekaletleri v on v.dava_id = d.id and v.aktif
       where d.durum = 'acik' and coalesce(v.kaynak, '') not in ('bakanlik', 'danismanlik')
         and ((v.taraf = 'davali' and d.davali is null and (d.davali_kurum_tur is not null or d.davali_parti is not null))
           or (v.taraf = 'davaci' and (d.davaci_parti is not null or d.davaci_bakanlik is not null)))
    ) t order by t.sira, t.ucret desc, t.kurum limit 200
  ) x
$f$;
revoke all on function oyun.vekalet_ucreti(oyun.avukat_vekaletleri), oyun.vekalet_ucret_metin(oyun.avukat_vekaletleri), oyun.kurum_avukat_ucretleri() from public, anon, authenticated;

do $y$
begin
  perform oyun.fn_yama('oyun.hukuk_zorunlu_tick()'::regprocedure, '/* KURUM_UCRET */', array[
    'insert into oyun.baro_adli_yardim(dava_id, taraf, talep_eden, gerekce, ucretli, cmk, zorunlu)',
    'insert into oyun.baro_adli_yardim(dava_id, taraf, talep_eden, gerekce, ucretli, cmk, zorunlu, kurum_ucret) /* KURUM_UCRET */',
    'görevlendirme talebi açtı.'', false, false, true);',
    'görevlendirme talebi açtı.'', false, false, true, coalesce(alinan, 0));']);
  perform oyun.fn_yama('public.avukat_dava_durum(bigint)'::regprocedure, '/* KURUM_UCRET */', array[
    '''ucret'',v.ucret,',
    '''ucret'',oyun.vekalet_ucreti(v),''ucret_metin'',oyun.vekalet_ucret_metin(v), /* KURUM_UCRET */']);
  perform oyun.fn_yama('public.avukat_durum()'::regprocedure, '/* KURUM_UCRET */', array[
    '''burolar'',oyun.hukuk_burolar_json(),',
    '''burolar'',oyun.hukuk_burolar_json(),''kurum_ucretleri'',oyun.kurum_avukat_ucretleri(), /* KURUM_UCRET */',
    '''burosu'',(select b.ad from',
    '''burosu'',coalesce((select format(''%s kadrolu avukatı · %s ₺ / ay'',bk.ad,oyun.tl(ba.maas_aylik)) from oyun.bakanlik_avukat ba join oyun.bakanliklar bk on bk.kod=ba.bakanlik where ba.avukat_id=r.user_id and ba.durum=''aktif'' limit 1),(select b.ad from',
    'where y.avukat_id=r.user_id and y.durum=''aktif'' and b.aktif limit 1),',
    'where y.avukat_id=r.user_id and y.durum=''aktif'' and b.aktif limit 1)),']);
  perform oyun.fn_yama('oyun.hukuk_burolar_json()'::regprocedure, '/* KURUM_UCRET */', array[
    'it.kazanilan, it.kaybedilen) else '''' end,',
    'it.kazanilan, it.kaybedilen) else '''' end
        || coalesce((select '' · Danışmanlık: '' || string_agg(format(''%s %s ₺ / %s gün'', s.kurum_ad, oyun.tl(s.ucret), s.gun), '', '' order by s.ucret desc)
             from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.durum = ''aktif'' and s.bit > oyun.simdi()), ''''), /* KURUM_UCRET */
      ''sehir_kisa'', i.ad || case when it.buro_id is not null then format('' · İtibar %s · %s kazanılan / %s kaybedilen'', round(it.puan), it.kazanilan, it.kaybedilen) else '''' end,']);
end $y$;
