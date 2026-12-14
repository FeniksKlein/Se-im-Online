-- 15.12.2026 · Destek #2357 (ziyagökalp): TBMM Başkanlığı ve grup (başkanvekili) seçimlerinde pusula
-- kullanıcı adını gösteriyordu; 24.11 kuralı gereği oyunun her yerinde Ad Soyad görünür.
-- Yalnız yanıta EK alan eklenir ('ad', 'baskan_ad', 'bskv_ad', 'gecici_ad'); 'kad' alanları aynen kalır
-- (oy verme kullanıcı adıyla eşleşir, eski uygulamalar bozulmaz). Oyuncu verisi değişmez.

create or replace function oyun.meclis_secim_json(s oyun.meclis_secim, p oyun.profiller, t timestamp with time zone)
 returns jsonb
 language sql
 stable
 set search_path to 'oyun', 'public', 'extensions', 'pg_temp'
as $function$
  select jsonb_build_object('id', s.id, 'tur', s.tur, 'parti', oyun.parti_json(s.parti_id), 'durum', s.durum, 'aday_bit', s.aday_bit,
    'oy_bit', coalesce(s.oy_bit, s.tur_bit), 'tur_no', s.tur_no, 'tur_bas', s.tur_bas, 'tur_bit', s.tur_bit, 'bskv_hakki', s.bskv_hakki, 'grup_bskv_sayi', s.grup_bskv_sayi,
    'sonuc', s.sonuc,
    /* PUSULA_AD_20261215: tur sonuçlarında da ad soyad */
    'turlar', coalesce((select jsonb_agg(case when jsonb_typeof(tr.x->'sonuc') = 'array' then
                          tr.x || jsonb_build_object('sonuc', (select coalesce(jsonb_agg(y.v || jsonb_build_object('ad',
                                     coalesce((select oyun.gorunen_ad(pp.id) from oyun.profiller pp where pp.kad = y.v->>'kad' limit 1), y.v->>'kad')) order by y.n), '[]'::jsonb)
                                   from jsonb_array_elements(tr.x->'sonuc') with ordinality y(v, n)))
                          else tr.x end order by tr.n)
                        from jsonb_array_elements(coalesce(s.turlar, '[]'::jsonb)) with ordinality tr(x, n)), '[]'::jsonb),
    'gerek', case when s.tur = 'baskan' and s.durum = 'oylama' then
               case when s.tur_no <= 2 then ceil(oyun.dolu_sandalye() * 2 / 3.0)::int when s.tur_no = 3 then floor(oyun.dolu_sandalye() / 2.0)::int + 1 else 0 end end,
    'adaylar', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad),
                   'gorev', a.gorev, 'elendi', a.elendi, 'parti', oyun.parti_json(pr.parti_id),
                   'il', (select i.ad from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.user_id = pr.id and m.tur = 'mv' and m.bit is null limit 1),
                   'benim', pr.id = p.id) order by a.gorev, a.zaman)
                 from oyun.meclis_aday a join oyun.profiller pr on pr.id = a.user_id where a.secim_id = s.id), '[]'::jsonb),
    'oylarim', coalesce((select jsonb_agg(o.gorev) from oyun.meclis_oy o where o.secim_id = s.id and o.secmen = p.id
                          and o.tur_no = case when s.tur = 'baskan' then s.tur_no else 0 end), '[]'::jsonb),
    'katilabilir', oyun.aktif_vekil(p.id) and (s.tur = 'baskan' or oyun.aktif_mv_parti(p.id) = s.parti_id))
$function$;

create or replace function oyun.meclis_baskanlik_ortak()
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare dolu int := oyun.dolu_sandalye();
begin
  /* PUSULA_AD_20261215: Divan ve gruplarda ad soyad (kad alanları korunur) */
  return jsonb_build_object(
    'baskan', (select jsonb_build_object('kad', oyun.kad(m.user_id), 'ad', oyun.gorunen_ad(m.user_id), 'parti', oyun.parti_json(m.parti_id), 'bas', m.bas)
                 from oyun.makamlar m where m.tur = 'tbmm' and m.bit is null limit 1),
    'gecici', case when oyun.tbmm_baskani() is null then oyun.kad(oyun.gecici_baskan()) end,
    'gecici_ad', case when oyun.tbmm_baskani() is null then oyun.gorunen_ad(oyun.gecici_baskan()) end,
    'baskanvekilleri', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(m.user_id), 'ad', oyun.gorunen_ad(m.user_id), 'parti', oyun.parti_json(m.parti_id)) order by m.bas)
                                 from oyun.makamlar m where m.tur = 'bskv' and m.bit is null), '[]'::jsonb),
    'grup_esigi', oyun.grup_esigi(dolu), 'dolu', dolu,
    'gruplar', coalesce((select jsonb_agg(jsonb_build_object('parti', oyun.parti_json(g.parti_id), 'vekil', g.vekil, 'sira', g.sira,
                   'baskan', oyun.kad(oyun.grup_baskani(g.parti_id)),
                   'baskan_ad', oyun.gorunen_ad(oyun.grup_baskani(g.parti_id)),
                   'bskv', coalesce((select jsonb_agg(oyun.kad(m.user_id) order by m.bas) from oyun.makamlar m where m.tur = 'grup_bskv' and m.bit is null and m.parti_id = g.parti_id), '[]'::jsonb),
                   'bskv_ad', coalesce((select jsonb_agg(oyun.gorunen_ad(m.user_id) order by m.bas) from oyun.makamlar m where m.tur = 'grup_bskv' and m.bit is null and m.parti_id = g.parti_id), '[]'::jsonb))
                 order by g.sira) from oyun.gruplar() g), '[]'::jsonb));
end $function$;

-- Önbellekteki eski yanıt hemen yenilensin
delete from oyun.genel_onbellek where anahtar = 'meclis_baskanlik_ortak_v1';
