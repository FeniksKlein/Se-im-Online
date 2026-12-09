-- 09.12.2026 · Müzik: konser mekân bedelinin STANDARDI ilin büyüklüğüne göre (Ercan: "Ayarla ama isterse vali değiştirebilsin").
-- Eskiden her ilde aynıydı (≈40 bin ₺); en küçük ilde konser zarar ediyordu. Artık en büyük ilde ≈60 bin, en küçükte 5 bin ₺.
-- Vali yine standardın 0,5–4 katı arasında kendi bedelini koyar (mzk_vali_bedel); koymadıysa standart geçerlidir.
update oyun.sn_ayar set p = '{"m_mekan_ust":0.01432,"m_mekan_taban":5000}'::jsonb || p;
create or replace function oyun.mzk_mekan_standart(p_il smallint) returns numeric language sql stable set search_path='' as $f$
  select greatest(oyun.sn_p('m_mekan_taban'), oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('m_mekan_ust')
    * power(i.mv, oyun.sn_p('il_us')) / (select max(power(mv, oyun.sn_p('il_us'))) from oyun.iller))) from oyun.iller i where i.id = p_il $f$;
create or replace function oyun.mzk_mekan_bedel(p_il smallint) returns numeric language sql stable set search_path='' as $f$
  select coalesce((select bedel from oyun.mzk_vali_bedel where il_id = p_il), oyun.mzk_mekan_standart(p_il)) $f$;
select oyun.fn_yama('oyun.mzk_konser_islem(uuid,text,jsonb)'::regprocedure, '/*MKN1*/', array[
  $a$std numeric := oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('m_mekan'));$a$, $b$std numeric := oyun.mzk_mekan_standart(il); /*MKN1*/$b$]);
select oyun.fn_yama('public.muzik_durum()'::regprocedure, '/*MKN1*/', array[
  $a$'standart', oyun.sn_yuvarla(e * oyun.sn_p('m_mekan')),$a$, $b$'standart', oyun.mzk_mekan_standart(p.il_id) /*MKN1*/,$b$]);
