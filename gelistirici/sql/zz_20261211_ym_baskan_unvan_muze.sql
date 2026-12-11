-- =====================================================================
--  11.12.2026 · 2026.12.11-3  YÜKSEK MAHKEME BAŞKANI UNVANI + SİYASET MÜZESİ SALONU
--  İstek (Yüksek Mahkeme Başkanı, Ercan iletti): adının yanında "Vatandaş" yazıyor; görevdeki
--  Yüksek Mahkeme Başkanı'nın adının yanında makam unvanı yazsın. Siyaset Müzesi'nde Yüksek Mahkeme
--  başkanlarının listesi de olsun.
--   • Unvan: mahkeme_uye sira = 1 (Cumhurbaşkanının atadığı mahkeme başkanı) → "Yüksek Mahkeme Başkanı";
--     sira 2-3 (Baro / TBMM üyeleri) → "Yüksek Mahkeme Üyesi" (Ercan, 11.12.2026 19.53).
--     Kim görevdeyse ona gelir; görev bitince düşer (unvan parmak izine eklendi → değişince yenilenir).
--   • Kayıt: adliye_atama_kayit'a sira sütunu (hangi üyelik). mahkeme_oturt / mahkeme_indir doldurur;
--     eski satırlar gerekçeden ve önceki atamadan geriye doğru dolduruldu.
--   • Müze: siyaset_muzesi() çıktısına 'yuksek_mahkeme' (oyun.muze_ym) eklendi; ekranda yeni salon.
--  Tekrar çalıştırılabilir. Uygulamanın çağırdığı işlevlerin imzaları DEĞİŞMEDİ.
-- =====================================================================

alter table oyun.adliye_atama_kayit add column if not exists sira smallint;

update oyun.adliye_atama_kayit set sira = case
    when gerekce = 'Cumhurbaşkanı ataması (mahkeme başkanı)' then 1
    when gerekce = 'Baro ataması' then 2
    when gerekce = 'TBMM seçimi' then 3 end
 where sira is null and yeni is not null and eski is null
   and gerekce in ('Cumhurbaşkanı ataması (mahkeme başkanı)', 'Baro ataması', 'TBMM seçimi');
update oyun.adliye_atama_kayit k set sira = (
    select p.sira from oyun.adliye_atama_kayit p
     where p.yeni = k.eski and p.sira is not null and p.id < k.id order by p.id desc limit 1)
 where k.sira is null and k.eski is not null;

create or replace function oyun.mahkeme_oturt(p_sira smallint, u uuid, p_atayan uuid, t timestamp with time zone)
returns void language plpgsql set search_path to '' as $function$
begin
  update oyun.mahkeme_uye set user_id = u, atayan = p_atayan, bas = t,
         gorev_bit = t + make_interval(days => (select gorev_gun from oyun.mahkeme_ayar)), bos_since = null where sira = p_sira;
  if p_sira = 1 then update oyun.adliye_makam set hakim = u, atayan = p_atayan, atama_at = t, degistirme_at = t where id = 1; end if;
  delete from oyun.mahkeme_meclis_oy where sira = p_sira;
  insert into oyun.adliye_atama_kayit(yapan, eski, yeni, gerekce, zaman, sira)
  values (coalesce(p_atayan, u), null, u, case when p_sira = 1 then 'Cumhurbaşkanı ataması (mahkeme başkanı)' when p_sira=2 then 'Baro ataması' else 'TBMM seçimi' end, t, p_sira);
  perform oyun.bildir(u, format('Yüksek Mahkeme %s. üyesi oldun. Görev süren %s gün; bu sürede partiye giremez, aday olamaz, başka makam alamazsın.',
                                 p_sira, (select gorev_gun from oyun.mahkeme_ayar)), t);
  perform oyun.olay('adliye', format('%s Yüksek Mahkeme %s. üyesi oldu (%s).', oyun.kad(u), p_sira,
                                      case when p_sira=1 then 'Cumhurbaşkanı ataması' when p_sira=2 then 'Baro ataması' else 'TBMM seçimi' end), null, null, t);
end $function$;

create or replace function oyun.mahkeme_indir(p_sira smallint, p_yapan uuid, p_gerekce text, t timestamp with time zone)
returns void language plpgsql set search_path to '' as $function$
declare u uuid;
begin
  select user_id into u from oyun.mahkeme_uye where sira = p_sira for update;
  if u is null then return; end if;
  update oyun.mahkeme_uye set user_id = null, atayan = null, bas = null, gorev_bit = null, bos_since = t where sira = p_sira;
  if p_sira = 1 then update oyun.adliye_makam set hakim = null, atama_at = null, degistirme_at = t where id = 1; end if;
  update oyun.mahkeme_azil set durum = 'ret' where uye = u and durum = 'acik' and p_gerekce not like 'Meclis%';
  insert into oyun.adliye_atama_kayit(yapan, eski, yeni, gerekce, zaman, sira) values (coalesce(p_yapan, u), u, null, p_gerekce, t, p_sira);
  perform oyun.bildir(u, 'Yüksek Mahkeme üyeliğin sona erdi: ' || p_gerekce, t);
  perform oyun.olay('adliye', format('%s Yüksek Mahkeme üyeliğinden ayrıldı: %s', oyun.kad(u), p_gerekce), null, null, t);
end $function$;

-- ---------------------------------------------------------------------
-- Unvan: görevdeki Yüksek Mahkeme Başkanı
-- ---------------------------------------------------------------------
create or replace function oyun.unvan_hesap_asil(u uuid)
returns text language sql stable set search_path to '' as $function$
  /* gby_unvan */
  select coalesce(
    (select 'Başbakan' from oyun.hukumetler h where h.basbakan=u and h.durum='gorevde' and h.bit is null limit 1),
    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),
    (select 'TBMM Başkanı' from oyun.makamlar m where m.user_id=u and m.tur='tbmm' and m.bit is null limit 1), /*TBMM_UNVAN*/
    (select case when y.sira = 1 then 'Yüksek Mahkeme Başkanı' else 'Yüksek Mahkeme Üyesi' end from oyun.mahkeme_uye y where y.user_id = u order by y.sira limit 1), /*YM_BASKAN_UNVAN*/
    (select 'Cumhurbaşkanı Yardımcısı' from oyun.makamlar m where m.user_id=u and m.tur='cb_yardimcisi' and m.bit is null limit 1),
    (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.makamlar m join oyun.bakanliklar b on b.kod=m.bakanlik
       where m.user_id=u and m.tur='bakan' and m.bit is null limit 1),
    (select 'Cumhurbaşkanlığı Sözcüsü' from oyun.makamlar m where m.user_id=u and m.tur='cb_sozcu' and m.bit is null limit 1),
    (select 'Hükümet Sözcüsü' from oyun.makamlar m where m.user_id=u and m.tur='hukumet_sozcu' and m.bit is null limit 1),
    (select case when pa.id = oyun.ana_muhalefet() then 'Ana Muhalefet Lideri · ' else '' end || pa.kisa||' Genel Başkanı'
       from oyun.partiler pa where pa.gb=u and not pa.kapali limit 1),
    (select a.ana || coalesce(' · ' || oyun.parti_unvan_kisa(u), '') from (select coalesce(
      (select 'TBMM Başkanvekili' from oyun.makamlar m where m.user_id=u and m.tur='bskv' and m.bit is null limit 1), /*TBMM_BSKV_UNVAN*/
      (select coalesce(pa.kisa || ' ', '') || 'Grup Başkanvekili' from oyun.makamlar m left join oyun.partiler pa on pa.id = m.parti_id
         where m.user_id=u and m.tur='grup_bskv' and m.bit is null limit 1),
      (select i.ad||' Milletvekili' from oyun.makamlar m join oyun.iller i on i.id=m.il_id where m.user_id=u and m.tur='mv' and m.bit is null limit 1),
      (select i.ad||' Belediye Başkanı' from oyun.makamlar m join oyun.iller i on i.id=m.il_id where m.user_id=u and m.tur='bel' and m.bit is null limit 1),
      (select case when od.il_id = 0 then 'Türkiye Odalar Birliği Başkanı' else (select i.ad from oyun.iller i where i.id = od.il_id) || ' Ticaret Odası Başkanı' end
         from oyun.oda od where od.baskan = u order by od.il_id limit 1),
      (select i.ad || ' Valisi' from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
         where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi()) limit 1)) ana) a
      where a.ana is not null),
    oyun.parti_unvan(u),
    (select pa.kisa || ' ' || i.ad || ' İl Başkanı'
       from oyun.il_baskanlik b
       join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali
       join oyun.profiller pr on pr.id = b.user_id and pr.parti_id = b.parti_id
       join oyun.iller i on i.id = b.il_id
      where b.user_id = u and b.aktif and b.bitis is null
      order by b.bas desc limit 1)
  )
$function$;

create or replace function oyun.unvan_yenile()
returns void language plpgsql set search_path to '' as $function$
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.unvan_yenile')) then return; end if;
  with aday as (
    select h.basbakan id from oyun.hukumetler h where h.bit is null
    union select m.user_id from oyun.makamlar m where m.bit is null
    union select pa.gb from oyun.partiler pa where pa.gb is not null
    union select o.baskan from oyun.oda o where o.baskan is not null
    union select a.hedef from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif'
    union select g.user_id from oyun.parti_gby g
    union select s.user_id from oyun.parti_sozcu s
    union select b.user_id from oyun.il_baskanlik b where b.aktif and b.bitis is null
    union select y.user_id from oyun.makam_yardimci y where y.bitis is null
    union select ym.user_id from oyun.mahkeme_uye ym where ym.user_id is not null /*YM_BASKAN_UNVAN*/
  ), yeni as materialized (
    select a.id, oyun.unvan_hesap(a.id) unvan from aday a where a.id is not null
  ), sil as (
    delete from oyun.unvan_onbellek c
     where not exists (select 1 from yeni y where y.id = c.user_id and y.unvan is not null)
  )
  insert into oyun.unvan_onbellek (user_id, unvan)
  select y.id, y.unvan from yeni y where y.unvan is not null
  on conflict (user_id) do update set unvan = excluded.unvan
   where oyun.unvan_onbellek.unvan is distinct from excluded.unvan;

  insert into oyun.unvan_onbellek_durum (id, zaman, hesap_zaman) values (1, now(), now())
  on conflict (id) do update set zaman = excluded.zaman, hesap_zaman = excluded.hesap_zaman;
end $function$;

create or replace function oyun.unvan_parmak_izi()
returns text language sql stable set search_path to '' as $function$
  select md5(concat_ws('|',
    (select coalesce(string_agg((m.id, m.user_id, m.tur, m.il_id, m.bakanlik, m.parti_id)::text, ';' order by m.id), '') from oyun.makamlar m where m.bit is null),
    (select coalesce(string_agg((h.id, h.basbakan, h.durum, h.kuran_parti)::text, ';' order by h.id), '') from oyun.hukumetler h where h.bit is null),
    (select coalesce(string_agg((pa.id, pa.gb, pa.kisa, pa.kapali)::text, ';' order by pa.id), '') from oyun.partiler pa),
    (select coalesce(string_agg((o.il_id, o.baskan)::text, ';' order by o.il_id), '') from oyun.oda o),
    (select coalesce(string_agg((a.id, a.hedef, a.il_id, (a.bitis is null or a.bitis > oyun.simdi()))::text, ';' order by a.id), '') from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif'),
    (select coalesce(string_agg((g.user_id, g.parti_id, g.sira, g.gorev)::text, ';' order by g.parti_id, g.sira), '') from oyun.parti_gby g),
    (select coalesce(string_agg((s.parti_id, s.user_id)::text, ';' order by s.parti_id), '') from oyun.parti_sozcu s),
    (select coalesce(string_agg((b.id, b.user_id, b.parti_id, b.il_id, b.bas)::text, ';' order by b.id), '') from oyun.il_baskanlik b where b.aktif and b.bitis is null),
    (select coalesce(string_agg((y.id, y.user_id, y.tur, y.bakanlik, y.il_id, y.amir)::text, ';' order by y.id), '') from oyun.makam_yardimci y where y.bitis is null),
    (select coalesce(string_agg((pr.id, pr.parti_id)::text, ';' order by pr.id), '') from oyun.profiller pr
      where pr.id in (select g.user_id from oyun.parti_gby g union select s.user_id from oyun.parti_sozcu s
                      union select b.user_id from oyun.il_baskanlik b where b.aktif and b.bitis is null)),
    coalesce(oyun.ana_muhalefet()::text, '-'),
    oyun.hukumet_sistemi()::text,
    (select coalesce(string_agg((ym.sira, ym.user_id)::text, ';' order by ym.sira), '-') from oyun.mahkeme_uye ym) /*YM_BASKAN_UNVAN*/
  ))
$function$;

-- ---------------------------------------------------------------------
-- Siyaset Müzesi: Yüksek Mahkeme Başkanları salonu
-- ---------------------------------------------------------------------
create or replace function oyun.muze_ym()
returns jsonb language sql stable security definer set search_path to '' as $function$
  select coalesce(jsonb_agg(x order by (x->>'sira')::int), '[]'::jsonb) from (
    select oyun.muze_kisi(a.yeni) || jsonb_build_object(
             'sira', row_number() over (order by a.zaman, a.id),
             'bas', a.zaman, 'bit', b.bit,
             'gun', greatest(0, floor(extract(epoch from (coalesce(b.bit, oyun.simdi()) - a.zaman)) / 86400))::int,
             'gorevde', b.bit is null and exists (select 1 from oyun.mahkeme_uye y where y.sira = 1 and y.user_id = a.yeni),
             'atayan', (select coalesce(nullif(btrim(p.ad_soyad), ''), p.kad) from oyun.profiller p where p.id = a.yapan and p.id <> a.yeni)) x
      from oyun.adliye_atama_kayit a
      cross join lateral (select min(k.zaman) bit from oyun.adliye_atama_kayit k where k.sira = 1 and k.id > a.id) b
     where a.sira = 1 and a.yeni is not null) q
$function$;

create or replace function oyun.muze_tam()
returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare v jsonb := oyun.muze_hesapla() || oyun.muze_salonlar(); m jsonb := oyun.muze_merak();
begin
  return v || jsonb_build_object('ilkler', coalesce(v->'ilkler', '[]'::jsonb) || coalesce(m->'ilkler_ek', '[]'::jsonb),
                                 'rekorlar', coalesce(v->'rekorlar', '[]'::jsonb) || coalesce(m->'rekorlar_ek', '[]'::jsonb),
                                 'merak', coalesce(m->'merak', '[]'::jsonb),
                                 'yuksek_mahkeme', oyun.muze_ym());
end $function$;
