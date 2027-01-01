-- 01.01.2027 · EK PLAKA MAĞAZA ÜRÜNLERİ (Ercan: "Gerçek parayla alınsın")
-- vanity_plate / vanity_plate_elite mağazada KALICI türdür, aynı hesaba ikinci kez satılamaz. Bu yüzden tüketilebilir iki ürün:
--   secimonline.extra_plate        ₺49,99   Ek Özel Plaka
--   secimonline.extra_plate_elite  ₺149,99  Ek Seçkin Plaka
-- İkisi de aktif=false; App Store Connect + Play Console + RevenueCat'te açılıp onaylanınca:
--   update oyun.paketler set aktif = true where urun_id in ('secimonline.extra_plate', 'secimonline.extra_plate_elite');
-- hak boş bırakılır: dolu olursa magaza_uygula kalıcı hak yazar ve ürün ikinci kez alınamaz. araba_plaka'dan SONRA çalışır, iki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
insert into oyun.paketler(urun_id, ad, miktar, sira, tur, gun, hak, aciklama, fiyat, etiket, aktif) values
 ('secimonline.extra_plate', 'Ek Özel Plaka', 0, 29, 'hizmet', 0, null, 'Öbür araban için bir Özel Plaka daha. İstediğin kadar alabilir, plakaları arabaların arasında değiştirebilirsin.', '₺49,99', null, false),
 ('secimonline.extra_plate_elite', 'Ek Seçkin Plaka', 0, 29, 'hizmet', 0, null, 'Altın harfli bir Seçkin Plaka daha. İstediğin kadar alabilir, plakaları arabaların arasında değiştirebilirsin.', '₺149,99', null, false) on conflict (urun_id) do nothing;

create or replace function oyun.plk_ek_tur(p_urun text) returns text language sql immutable set search_path = '' as $f$ select case p_urun when 'secimonline.extra_plate' then 'ozel' when 'secimonline.extra_plate_elite' then 'seckin' end $f$;
create or replace function oyun.plk_ek_ver(u uuid, p_tur text, t timestamptz) returns void language plpgsql set search_path = '' as $f$
begin
  insert into oyun.oyuncu_hak(user_id, hak, kaynak, aktif, zaman) values (u, case p_tur when 'seckin' then 'plaka_seckin' else 'plaka' end, 'ek_plaka', true, t) on conflict (user_id, hak) do update set aktif = true, zaman = excluded.zaman where not oyun.oyuncu_hak.aktif;
  perform oyun.plk_ver(u, p_tur, 'ek', t);
end $f$;
-- Kişide o türden plaka duruyorsa hakkı açık tutar
create or replace function oyun.plk_hak_ac(u uuid, p_tur text) returns void language sql set search_path = '' as $f$
  update oyun.oyuncu_hak h set aktif = true where h.user_id = u and h.hak = case p_tur when 'seckin' then 'plaka_seckin' else 'plaka' end and not h.aktif and exists (select 1 from oyun.plk_plaka q where q.user_id = u and q.tur = p_tur) $f$;
-- Ek plaka iadesi: boştaki ve en son alınan önce geri alınır
create or replace function oyun.plk_ek_iade(u uuid, p_tur text) returns void language plpgsql set search_path = '' as $f$
begin
  delete from oyun.plk_plaka where id = (select id from oyun.plk_plaka where user_id = u and tur = p_tur and kaynak = 'ek' order by (arac_id is null and eser_id is null) desc, id desc limit 1);
  perform oyun.plk_esitle(u);
  update oyun.oyuncu_hak h set aktif = false, zaman = oyun.simdi() where h.user_id = u and h.hak = case p_tur when 'seckin' then 'plaka_seckin' else 'plaka' end and h.aktif and h.kaynak <> 'yonetici' and not exists (select 1 from oyun.plk_plaka q where q.user_id = u and q.tur = p_tur);
end $f$;
-- Kalıcı plakanın iadesi, oyuncunun ayrıca aldığı ek plakaları geçersiz kılmaz
create or replace function oyun.plk_iade(u uuid, p_hak text) returns void language plpgsql set search_path = '' as $f$
declare v text := case p_hak when 'plaka_seckin' then 'seckin' else 'ozel' end;
begin
  delete from oyun.plk_plaka where user_id = u and kaynak = 'magaza' and tur = v;
  perform oyun.plk_esitle(u); perform oyun.plk_hak_ac(u, v);
end $f$;
-- Satın almalar başka hesaba geri yüklenince (RevenueCat TRANSFER) kalıcı plaka da yeni hesaba geçer; ek plakalar alan hesapta kalır
create or replace function oyun.plk_tasi(p_eski uuid, p_yeni uuid, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare r record;
begin
  perform pg_advisory_xact_lock(hashtext('m2_plaka'));
  update oyun.plk_plaka q set user_id = p_yeni, ana = false, arac_id = null, eser_id = null where q.user_id = p_eski and q.kaynak = 'magaza' and oyun.hak_var(p_yeni, case q.tur when 'seckin' then 'plaka_seckin' else 'plaka' end) and not exists (select 1 from oyun.plk_plaka w where w.user_id = p_yeni and w.kaynak = 'magaza' and w.tur = q.tur);
  perform oyun.plk_esitle(p_eski); perform oyun.plk_esitle(p_yeni); perform oyun.plk_hak_ac(p_eski, 'ozel'); perform oyun.plk_hak_ac(p_eski, 'seckin');
  for r in select id from oyun.plk_plaka where user_id = p_yeni and arac_id is null and eser_id is null loop perform oyun.plk_oto(p_yeni, r.id, null); end loop;
exception when others then raise warning 'plk_tasi: %', sqlerrm;
end $f$;
select oyun_yonetim.yama('oyun.m2_uygula(uuid,oyun.paketler,integer,timestamptz)', $a$    elsif pk.hak in ('plaka', 'plaka_seckin') then$a$, $b$    elsif oyun.plk_ek_tur(pk.urun_id) is not null then
      perform oyun.plk_ek_ver(u, oyun.plk_ek_tur(pk.urun_id), t); /*PLK_EK_20270101*/
    elsif pk.hak in ('plaka', 'plaka_seckin') then$b$);
select oyun_yonetim.yama('oyun.m2_uygula(uuid,oyun.paketler,integer,timestamptz)', $a$    update oyun.magaza_hesap set yillik_bitis = yillik_bitis - interval '365 days' where user_id = u and yillik_bitis is not null;$a$, $b$    update oyun.magaza_hesap set yillik_bitis = yillik_bitis - interval '365 days' where user_id = u and yillik_bitis is not null;
  elsif oyun.plk_ek_tur(pk.urun_id) is not null then
    perform oyun.plk_ek_iade(u, oyun.plk_ek_tur(pk.urun_id)); /*PLK_EK_IADE_20270101*/$b$);
select oyun_yonetim.yama('public.odeme_isle(jsonb)', $a$            update oyun.oyuncu_hak set aktif = false, zaman = t where user_id = f::uuid and aktif and kaynak <> 'yonetici';$a$, $b$            update oyun.oyuncu_hak set aktif = false, zaman = t where user_id = f::uuid and aktif and kaynak <> 'yonetici';
            perform oyun.plk_tasi(f::uuid, h::uuid, t); /*PLK_TASI_20270101*/$b$);
select oyun_yonetim.yama('oyun.m2_magaza_ek(uuid)', $a$'secildi', pl.secildi, 'seckin',$a$, $b$'secildi', pl.secildi, 'adet', (select count(*) from oyun.plk_plaka q where q.user_id = u), 'seckin',$b$);
select oyun_yonetim.yama('oyun.m2_magaza_ek(uuid)', $a$'seckin_hak', oyun.hak_var(u, 'plaka_seckin'),$a$, $b$'seckin_hak', oyun.hak_var(u, 'plaka_seckin'), 'ozel_hak', oyun.hak_var(u, 'plaka'),$b$);
select oyun_yonetim.yama('public.carsi_garajim()', $a$'modeller', ($a$, $b$'ek_urun', (select coalesce(jsonb_object_agg(oyun.plk_ek_tur(k.urun_id), k.fiyat), '{}') from oyun.paketler k where k.aktif and oyun.plk_ek_tur(k.urun_id) is not null), 'modeller', ($b$);
do $g$ declare f regprocedure; begin for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'plk\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop; end $g$;
