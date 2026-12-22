-- 22.12.2026: Kitap yarışması hesabı satış tablosunu her yayınevi/yazar için yeniden tarıyordu (1,6-13 sn). Tek geçişte toplanır (~0,25 sn), sonuç aynı.
-- Canlıda: kitap_rekabet_hiz_20261222.
CREATE OR REPLACE FUNCTION oyun.kitap_rekabet_asil()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p oyun.profiller := oyun.profilim();
  u uuid := p.id;
  t timestamptz := oyun.simdi();
  hd date := oyun.hafta_bas(oyun.simdi());
  hb timestamptz := oyun.hafta_an(oyun.hafta_bas(oyun.simdi()));
  gb timestamptz := oyun.hafta_an(oyun.hafta_bas(oyun.simdi())) - interval '7 days';
begin
  /*KITAP_HIZ_20261222: satışlar tek geçişte toplanır*/
  return (with sat as materialized (
      select s.kitap_id, sum(s.adet) filter (where s.zaman >= hb) ha, sum(s.ciro) filter (where s.zaman >= hb) hc,
             sum(s.adet) filter (where s.zaman < hb) ga
        from oyun.uc_kitap_satis s where s.zaman >= gb group by s.kitap_id),
    yev as materialized (
      select k.yayinevi, sum(x.ha) ha, sum(x.hc) hc, sum(x.ga) ga from sat x join oyun.uc_kitap k on k.id = x.kitap_id group by k.yayinevi),
    yzr as materialized (
      select k.yazar, sum(x.ha) ha from sat x join oyun.uc_kitap k on k.id = x.kitap_id group by k.yazar),
    kat as materialized (
      select k.yayinevi, sum(k.satilan) ta, count(*) kc from oyun.uc_kitap k where k.durum = 'yayinda' group by k.yayinevi),
    img as materialized (
      select k.yayinevi, count(*) ic from oyun.kitap_imza_gunu e join oyun.uc_kitap k on k.id = e.kitap_id where e.durum = 'bitti' group by k.yayinevi)
   select jsonb_build_object(
    'simdi', t,
    'il', p.il_id,
    'hafta', jsonb_build_object('bas', hb, 'bit', hb + interval '7 days', 'tarih', hd, 'no', extract(week from hd)::int),
    'haftalik', coalesce((
      select jsonb_agg(jsonb_build_object('kitap_id', x.kitap_id, 'adet', x.adet, 'ciro', round(x.ciro), 'sira', x.sira) order by x.sira)
        from (select s.kitap_id, s.ha adet, s.hc ciro,
                     row_number() over (order by s.ha desc, s.kitap_id desc) sira
                from sat s join oyun.uc_kitap k on k.id = s.kitap_id and k.durum = 'yayinda'
               where s.ha is not null) x where x.sira <= 30), '[]'::jsonb),
    'gecen', coalesce((
      select jsonb_agg(jsonb_build_object('kitap_id', x.kitap_id, 'adet', x.adet, 'sira', x.sira) order by x.sira)
        from (select s.kitap_id, s.ga adet,
                     row_number() over (order by s.ga desc, s.kitap_id desc) sira
                from sat s join oyun.uc_kitap k on k.id = s.kitap_id and k.durum = 'yayinda'
               where s.ga is not null) x where x.sira <= 30), '[]'::jsonb),
    'yayinevleri', coalesce((
      select jsonb_agg(jsonb_build_object('id', y.id, 'ad', y.ad, 'hafta_adet', y.ha, 'hafta_ciro', round(y.hc),
                                          'gecen_adet', y.ga, 'toplam_adet', y.ta, 'kitap', y.kc, 'imza', y.ic,
                                          'benim', y.benim) order by y.ha desc, y.ta desc, y.id)
        from (select s.id, s.ad,
                     coalesce((select v.ha from yev v where v.yayinevi = s.id), 0) ha,
                     coalesce((select v.hc from yev v where v.yayinevi = s.id), 0) hc,
                     coalesce((select v.ga from yev v where v.yayinevi = s.id), 0) ga,
                     coalesce((select v.ta from kat v where v.yayinevi = s.id), 0) ta,
                     coalesce((select v.kc from kat v where v.yayinevi = s.id), 0) kc,
                     coalesce((select v.ic from img v where v.yayinevi = s.id), 0) ic,
                     exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = u and o.pay >= 50) benim
                from oyun.sirketler s where s.aktif and s.sektor = 'medya') y), '[]'::jsonb),
    'yazarlar', coalesce((
      select jsonb_agg(jsonb_build_object('kad', oyun.kad(a.yazar), 'toplam_adet', a.ta, 'hafta_adet', a.ha,
                                          'kitap', a.kc, 'benim', a.yazar = u) order by a.ta desc, a.ha desc)
        from (select k.yazar, sum(k.satilan) ta, count(*) kc,
                     coalesce((select v.ha from yzr v where v.yazar = k.yazar), 0) ha
                from oyun.uc_kitap k where k.durum = 'yayinda' group by k.yazar order by 2 desc limit 20) a), '[]'::jsonb),
    'imza', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', e.id, 'kitap_id', e.kitap_id, 'baslik', k.baslik, 'yazar', oyun.kad(k.yazar),
               'yayinevi_ad', s.ad, 'il_id', e.il_id, 'il_ad', i.ad, 'baslangic', e.baslangic, 'bitis', e.bitis,
               'durum', e.durum, 'satis', e.satis, 'oyuncu_satis', e.oyuncu_satis, 'fiyat', k.fiyat, 'stok', k.stok,
               'duzenleyen', oyun.kad(e.duzenleyen), 'rol', e.rol, 'benim', e.duzenleyen = u, 'yazar_benim', k.yazar = u,
               'katilim', (select count(*) from oyun.kitap_imza_katilim c where c.imza_id = e.id),
               'yerel', (select count(*) from oyun.kitap_imza_katilim c where c.imza_id = e.id and c.yerel),
               'katildim', exists(select 1 from oyun.kitap_imza_katilim c where c.imza_id = e.id and c.user_id = u),
               'aldim', exists(select 1 from oyun.uc_kitap_satis x where x.kitap_id = e.kitap_id and x.alici = u),
               'imzali_aldim', exists(select 1 from oyun.uc_kitap_satis x where x.imza_id = e.id and x.alici = u),
               'hedef', case when e.durum in ('planli', 'canli') then oyun.kitap_imza_hedef(e.id) end,
               'maliyet', case when e.duzenleyen = u then e.maliyet end)
             order by case e.durum when 'canli' then 0 when 'planli' then 1 else 2 end,
                      case when e.durum = 'bitti' then null else e.baslangic end, e.bitis desc)
        from oyun.kitap_imza_gunu e
        join oyun.uc_kitap k on k.id = e.kitap_id
        join oyun.sirketler s on s.id = k.yayinevi
        join oyun.iller i on i.id = e.il_id
       where e.durum in ('planli', 'canli') or (e.durum = 'bitti' and e.bitis > t - interval '14 days')), '[]'::jsonb),
    'imzali', coalesce((select jsonb_agg(distinct x.kitap_id) from oyun.uc_kitap_satis x where x.alici = u and x.imza_id is not null), '[]'::jsonb),
    'duzenlenebilir', coalesce((
      select jsonb_agg(jsonb_build_object(
               'kitap_id', k.id, 'baslik', k.baslik, 'stok', k.stok, 'yazar', k.yazar = u,
               'yayinevi', exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id = k.yayinevi and o.user_id = u and o.pay >= 50),
               'yayinevi_ad', s.ad,
               'engel', case
                 when k.stok < 10 then 'Stokta en az 10 nüsha olmalı; yayınevi yeni baskı yapmalı.'
                 when exists(select 1 from oyun.kitap_imza_gunu e where e.kitap_id = k.id and e.durum in ('planli', 'canli'))
                   then 'Bu kitabın zaten planlanmış bir imza günü var.'
                 when exists(select 1 from oyun.kitap_imza_gunu e where e.kitap_id = k.id and e.durum = 'bitti' and e.bitis > t - interval '48 hours')
                   then 'Yeni imza günü için son imza gününden 48 saat geçmeli.'
               end) order by k.baslik)
        from oyun.uc_kitap k join oyun.sirketler s on s.id = k.yayinevi and s.aktif
       where k.durum = 'yayinda'
         and (k.yazar = u or exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id = k.yayinevi and o.user_id = u and o.pay >= 50))), '[]'::jsonb),
    'aktif_imzam', (select count(*) from oyun.kitap_imza_gunu e where e.duzenleyen = u and e.durum in ('planli', 'canli')),
    'ucretler', coalesce((
      select jsonb_agg(jsonb_build_object('il', i.id, 'ad', i.ad, 'ucret', oyun.imza_gunu_ucret(i.id),
                                          'talep', coalesce(case when oyun.il_ekonomi_acik() then oyun.il_talep_endeksi(i.id) end, 1))
                       order by i.ad)
        from oyun.iller i), '[]'::jsonb),
    'kurallar', jsonb_build_object('sure_saat', 3, 'min_stok', 10, 'bekleme_saat', 48, 'max_aktif', 2,
                                   'iade_yuzde', 50, 'en_erken_dk', 15, 'en_gec_gun', 7, 'tavan', 150)
  ));
end $function$;
