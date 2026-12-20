-- 20.12.2026 · Siyasi geçmişte valilik görünmüyordu (Destek #2939, efqar).
-- Valilik makamlar tablosunda değil, oyun.vali_gecmis olay kaydında tutuluyor; oyuncu_kart yalnız makamlar'ı listeliyordu.
-- Değişiklik: 'gecmis' listesine valilik dönemleri de eklenir ("<İl> Valisi"; atama → sonraki nakil/istifa/görevden alma/atama).
-- Dönüş biçimi aynı ({makam, bas, bit}); eski uygulamalar da görür. Başka alan değişmedi.
CREATE OR REPLACE FUNCTION public.oyuncu_kart(p_kad text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller;
begin
  h := oyun.profil_bul(p_kad);
  return jsonb_build_object('kad', h.kad, 'il_ad', (select ad from oyun.iller where id = h.il_id), 'il_id', h.il_id,
    'parti', oyun.parti_json(h.parti_id), 'unvan', oyun.unvan(h.id), 'katilim', h.olusturma,
    'ben', h.id = p.id, 'engelledim', oyun.engelli(p.id, h.id), 'rozetler', oyun.rozetler(h.id),
    'borclu', oyun.takipte(h.id), 'pasif', oyun.pasif_mi(h.son_gorulme), /*PASIF_KART*/
    'karneler', oyun.karneler(h.id), 'statu', oyun.statu_json(h.id), 'itibar', oyun.itibar_json(h.id),
    'takip_ediyorum', exists (select 1 from oyun.kursu_takip t where t.takipci = p.id and t.takip_edilen = h.id),
    'takipci', (select count(*) from oyun.kursu_takip t where t.takip_edilen = h.id),
    'gecmis', coalesce((select jsonb_agg(jsonb_build_object('makam', g.makam, 'bas', g.bas, 'bit', g.bit) order by g.bas desc)
                        from (
                          select x.makam, x.bas, x.bit from (
                            select oyun.makam_ad(m.tur, m.il_id, m.bakanlik) makam, m.bas, m.bit
                              from oyun.makamlar m where m.user_id = h.id
                            union all
                            /*SIYASI_GECMIS_VALILIK*/
                            select (select il.ad from oyun.iller il where il.id = a.il_id) || ' Valisi', a.zaman,
                                   (select min(s.zaman) from oyun.vali_gecmis s
                                     where s.user_id = a.user_id and (s.zaman > a.zaman or (s.zaman = a.zaman and s.id > a.id))
                                       and s.olay in ('nakil', 'istifa', 'alindi', 'atama'))
                              from oyun.vali_gecmis a where a.user_id = h.id and a.olay = 'atama' and a.il_id is not null
                          ) x order by x.bas desc limit 20) g), '[]'::jsonb));
end $function$;
