-- 2026-11-30: Seçim gecesi il kartında resmî sandalye bilgisi.
-- Sorun: il kartında "%60,0 (9)" yazıyordu; parantezdeki sayı OY sayısıydı ama
-- oyuncular sandalye sandı (DETP baraj altında kaldığı halde Kayseri'de "9 vekil" gibi göründü).
-- Çözüm: resmî sonuç (kesin_sonuc) yanıtına il il sandalye dağılımı eklenir:
--   iller: { "<il_id>": { "p<parti_id>": sandalye, ..., "bag": bağımsız sandalye, "mv": il sandalye sayısı } }
-- Sandalye hesabı (oyun._sonuc_mv) DEĞİŞMEDİ; bu fonksiyon yalnız kayıtlı sonucu okur.
-- Eski uygulama ek alanı görmezden gelir.
create or replace function oyun.secim_yayini_kesin(p_secim bigint)
 returns jsonb
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
declare s oyun.secimler; k jsonb;
begin
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null or s.sonuc is null then return null; end if;
  if s.tur = 'mv' then
    return jsonb_build_object('ulusal', coalesce((select jsonb_agg(jsonb_build_object('parti_id', u->'parti_id', 'kisa', u->'kisa',
               'ad', u->'ad', 'renk', u->'renk', 'oy', u->'oy', 'yuzde', u->'yuzde', 'gecti', u->'gecti', 'sandalye', u->'sandalye'))
             from jsonb_array_elements(coalesce(s.sonuc->'ulusal', '[]'::jsonb)) u), '[]'::jsonb),
      'dolu', s.sonuc->'dolu', 'bos', s.sonuc->'bos', 'baraj', s.sonuc->'baraj',
      'sandalye_toplam', coalesce(s.sonuc->'sandalye_toplam',
        to_jsonb(coalesce((s.sonuc->>'dolu')::int, 0) + coalesce((s.sonuc->>'bos')::int, 0))),
      'bagimsiz_sandalye', coalesce(s.sonuc->'bagimsiz_sandalye', '0'::jsonb), 'toplam', s.sonuc->'toplam',
      /* il_sandalye */
      'iller', coalesce((
        select jsonb_object_agg(il.key,
                 coalesce((select jsonb_object_agg('p' || p.key, (p.value->>'sandalye')::int)
                           from jsonb_each(coalesce(il.value->'partiler', '{}'::jsonb)) p), '{}'::jsonb)
                 || jsonb_build_object(
                      'bag', coalesce((select sum((b->>'sandalye')::int)
                                       from jsonb_array_elements(coalesce(il.value->'bagimsizlar', '[]'::jsonb)) b), 0),
                      'mv', il.value->'mv'))
        from jsonb_each(coalesce(s.sonuc->'iller', '{}'::jsonb)) il), '{}'::jsonb));
  end if;
  k := s.sonuc->'kazanan';
  return jsonb_build_object('toplam', s.sonuc->'toplam', 'ikinci_tur', coalesce((s.sonuc->>'ikinci_tur')::boolean, false),
    'kazanan', case when k is null or jsonb_typeof(k) <> 'object' then null
                    else jsonb_build_object('kad', k->'kad', 'kisa', k->'kisa', 'renk', k->'renk', 'parti_id', k->'parti_id',
                                            'k', 'a' || (k->>'aday_id')) end,
    'ikinci_tur_id', (select x.id from oyun.secimler x where x.tur = 'cb2' and x.donem = s.donem and s.tur = 'cb' limit 1));
end $function$;

-- Önbellekteki eski "kesin" yayın gövdeleri yeni alanla yeniden üretilsin.
delete from oyun.genel_onbellek where anahtar like 'secim_yayini:%:kesin';
