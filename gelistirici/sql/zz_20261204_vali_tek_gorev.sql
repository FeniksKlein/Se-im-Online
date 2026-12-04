-- =====================================================================
--  04.12.2026 · 2026.12.04-10  VALİYE TEK GÖREV + SİYASET YASAĞI · MV BELEDİYE BAŞKANI SEÇİLİNCE VEKİLLİK DÜŞER
--  İstek (Ercan): "Valiler bağımsız olmalı, tek görevleri olmalı; vali oldukları süre boyunca partiye giremez, başka görev
--   alamazlar. Siyaset yasağı var. Milletvekilleri de belediye başkanı seçilirse milletvekillikleri düşsün."
--  Karar (Ercan, 04.12): gerçekteki 15 günlük tercih (2972 m.17) yerine belediye başkanı seçilen vekilin vekilliği otomatik düşsün.
--
--  Vali (zz_20261204_vali_bagimsiz.sql'in devamı):
--   1) Görevdeki vali avukatlık yapamaz (Avukatlık Kanunu m.11): ruhsat ve baro kaydı korunur, aktif vekâletler kapanır
--      (müvekkillere süre uzatımı — Cumhurbaşkanı/Yüksek Mahkeme ile aynı kural). Görev bitince mesleğe döner.
--   2) Ticaret odası, sendika, işveren sendikası ve dernek başkanlığı bırakılır: oda/sendika başkanlığı boşalır (aday olan
--      kamu görevlisi kuralıyla aynı), dernek başkanlığı yönetimdeki/en eski üyeye devredilir; tek üyeli dernek kapanır.
--      Vali dernek/sendika kuramaz, kendisine dernek başkanlığı devredilemez. Üyelikler (dernek, baro) korunur.
--   3) Devlet görevi alan vali (bakan, CB yardımcısı, sözcü, MV, Yüksek Mahkeme, hâkim, Merkez Bankası…) valilikten ayrılır.
--      Bu görevlerden birindeki kişi ise önce o görevden ayrılmadan vali atanamaz.
--   4) Mevcut valiler için temizlik zamanlayıcıyla (04.12 22.15 sonrası, parti düşürmeyle aynı anda); yeni atamada hemen.
--  Milletvekili → belediye başkanı:
--   5) Seçilen vekil hemen belediye başkanı olarak göreve başlar; makam bağdaşmazlığı tetikleyicisi vekilliğini düşürür,
--      sıradaki yedek gelir (mevcut makam_bagdasmazlik_tg + makam_bitir → yedek_getir). 15 günlük tercih kaydı açılmaz.
-- =====================================================================

create or replace function oyun.vali_aktif(u uuid) returns boolean
language sql stable set search_path = '' as $$
  select u is not null and exists (select 1 from oyun.icisleri_atama a where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif'
                                     and (a.bitis is null or a.bitis > oyun.simdi()))
$$;

-- 1) Avukatlık engeli listesine vali
create or replace function oyun.avukat_gorev_engeli(u uuid)
 returns text language sql stable set search_path to '' as $function$
 select case
  when u is null then null
  when exists(select 1 from oyun.mahkeme_uye m where m.user_id=u)
   then 'Yüksek Mahkeme üyeleri görev süresince avukatlık yapamaz (Anayasa m.140: hâkimler kanunda belirtilenler dışında resmî ve özel hiçbir görev alamaz). Üyeliğin bitince mesleğe dönebilirsin.'
  when exists(select 1 from oyun.makamlar m where m.user_id=u and m.tur='cb' and m.bit is null)
   then 'Cumhurbaşkanı görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık veya ödenek alınan kamu görevi avukatlıkla birleşmez). Görevin bitince mesleğe dönebilirsin.'
  when oyun.vali_aktif(u)
   then 'Valiler görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık alınan kamu görevi avukatlıkla birleşmez). Ruhsatın ve baro kaydın korunur; valiliğin bitince mesleğe dönebilirsin.'
 end
$function$;

create table if not exists oyun.vali_tek_gorev_isaret (atama_id bigint primary key, zaman timestamptz not null default now());
alter table oyun.vali_tek_gorev_isaret enable row level security;
revoke all on oyun.vali_tek_gorev_isaret from public, anon, authenticated;

-- 2) Valinin bağdaşmayan sivil görevlerini bırakır. Dönüş: bırakılan görev sayısı
create or replace function oyun.vali_diger_gorevleri_birak(x oyun.icisleri_atama) returns integer
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); u uuid := x.hedef; n int := 0; c int; d record; yeni uuid; liste text[] := '{}';
begin
  -- Avukatlık: atama başına bir kez (bildirim tekrarlanmasın)
  if not exists (select 1 from oyun.vali_tek_gorev_isaret where atama_id = x.id) then
    insert into oyun.vali_tek_gorev_isaret(atama_id) values (x.id) on conflict do nothing;
    if oyun.avukat_ruhsatli(u) then
      perform oyun.avukat_gorev_basladi(u, 'Vali');
      n := n + 1;
    end if;
  end if;
  update oyun.oda set baskan = null, baskan_bas = null, baskan_sendika = null where baskan = u;
  get diagnostics c = row_count; if c > 0 then n := n + c; liste := array_append(liste, 'ticaret odası başkanlığı'::text); end if;
  update oyun.sendika set baskan = null where baskan = u and not kapali;
  get diagnostics c = row_count; if c > 0 then n := n + c; liste := array_append(liste, 'sendika başkanlığı'::text); end if;
  update oyun.isen set baskan = null, baskan_bas = null where baskan = u and not kapali;
  get diagnostics c = row_count; if c > 0 then n := n + c; liste := array_append(liste, 'işveren sendikası başkanlığı'::text); end if;
  for d in select * from oyun.dernekler where baskan = u and not kapali for update loop
    select du.user_id into yeni from oyun.dernek_uyeler du
     where du.dernek_id = d.id and du.user_id <> u and not oyun.vali_aktif(du.user_id)
       and not exists (select 1 from oyun.dernekler z where z.baskan = du.user_id and not z.kapali)
     order by (du.rol = 'yonetim') desc, du.katilim limit 1;
    if yeni is not null then
      update oyun.dernek_uyeler set rol = 'uye' where dernek_id = d.id and user_id = u;
      update oyun.dernek_uyeler set rol = 'baskan' where dernek_id = d.id and user_id = yeni;
      update oyun.dernekler set baskan = yeni where id = d.id;
      perform oyun.bildir(yeni, format('%s başkanlığı sana geçti: önceki başkan vali olduğu için dernek yöneticiliğini bıraktı.', d.ad), t);
      perform oyun.olay('dernek', format('%s başkanlığını %s devraldı (önceki başkan vali atandı).', d.ad, oyun.kad(yeni)), d.merkez_il, null, t);
    else
      update oyun.dernekler set kapali = true, baskan = null where id = d.id;
      perform oyun.olay('dernek', format('%s kapandı: başkanı vali atandı, devredilecek üye yoktu.', d.ad), d.merkez_il, null, t);
    end if;
    n := n + 1; liste := array_append(liste, ('dernek başkanlığı (' || d.ad || ')')::text);
  end loop;
  if cardinality(liste) > 0 then
    perform oyun.bildir(u, format('Valiler görev süresince başka görev alamaz (tek görev, siyaset yasağı). Şu görevlerin sona erdi: %s. Üyeliklerin korunuyor.', array_to_string(liste, ', ')), t);
  end if;
  return n;
end $$;
revoke all on function oyun.vali_diger_gorevleri_birak(oyun.icisleri_atama) from public, anon, authenticated;

-- vali_bagimsiz_yap: devlet görevi alan valinin valiliği biter (tüm makam türleri + Yüksek Mahkeme, hâkim, Merkez Bankası);
-- sivil görevler bırakılır; sonra parti ve adaylık (önceki dosyadaki gibi)
create or replace function oyun.vali_bagimsiz_yap(p_atama bigint) returns text
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); x oyun.icisleri_atama; pid bigint; pk text; ilad text; n int := 0; m text;
begin
  select * into x from oyun.icisleri_atama where id = p_atama and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t);
  if x.id is null then return 'yok'; end if;
  perform 1 from oyun.profiller where id = x.hedef for update;
  select ad into ilad from oyun.iller where id = x.il_id;
  m := oyun.vali_devlet_gorevi(x.hedef);
  if m is not null then
    perform oyun.vali_gorev_bitir(x.id, 'istifa', format('Yeni kamu görevine geçti (%s).', m), x.hedef);
    perform oyun.bildir(x.hedef, format('%s görevine geçtiğin için %s Valiliği görevin sona erdi (tek görev kuralı).', m, ilad), t);
    return 'secildi';
  end if;
  perform oyun.vali_diger_gorevleri_birak(x);
  if exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
              where a.user_id = x.hedef and s.durum = 'bekliyor' and s.oy_bas <= t)
     or exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
                  join oyun.secimler mv on mv.tur = 'mv' and mv.donem = s.donem and mv.durum = 'bekliyor'
                 where a.user_id = x.hedef and s.tur = 'mv_on' and mv.oy_bas <= t) then
    return 'bekle';
  end if;
  with d as (delete from oyun.adaylar a using oyun.secimler s
              where a.secim_id = s.id and a.user_id = x.hedef and s.durum = 'bekliyor' and t < s.oy_bas returning 1)
  select count(*) into n from d;
  select p.parti_id into pid from oyun.profiller p where p.id = x.hedef;
  if pid is not null then
    select coalesce(kisa, ad) into pk from oyun.partiler where id = pid;
    perform oyun._ayril(x.hedef, t);
    perform oyun.olay('makam', format('%s Valisi %s, kamu görevlisi olarak partisinden (%s) ayrıldı; bağımsız.', ilad, oyun.kad(x.hedef), pk), x.il_id, pid, t);
  end if;
  if pid is not null or n > 0 then
    perform oyun.bildir(x.hedef, format('Valiler partiye üye olamaz ve görevdeyken aday olamaz (Anayasa m.68, 2820 ve 2839 s. Kanunlar). %s%s Valilik görevin sürüyor.',
      case when pid is not null then format('%s üyeliğin ve partideki görevlerin düştü, artık bağımsızsın. ', pk) else '' end,
      case when n > 0 then format('%s seçim adaylığın düştü (başvuru harcı iade edilmez). ', n) else '' end), t);
    return 'tamam';
  end if;
  return 'yok';
end $$;
revoke all on function oyun.vali_bagimsiz_yap(bigint) from public, anon, authenticated;

-- Devlet görevi (valilikle bağdaşmaz, alınca valilik biter): ad ya da null
create or replace function oyun.vali_devlet_gorevi(u uuid) returns text
language sql stable set search_path = '' as $$
  select coalesce(
    (select oyun.makam_ad(m.tur, m.il_id, m.bakanlik) from oyun.makamlar m where m.user_id = u and m.bit is null order by m.bas desc limit 1),
    (select 'Yüksek Mahkeme üyeliği' from oyun.mahkeme_uye mu where mu.user_id = u limit 1),
    (select 'hâkimlik' from oyun.adliye_makam am where am.hakim = u limit 1),
    (select 'Merkez Bankası Başkanlığı' from oyun.merkez_bankasi mb where mb.baskan = u limit 1))
$$;

-- Zamanlayıcı: partili, adaylığı, devlet görevi ya da sivil başkanlığı olan görevdeki valiler
create or replace function oyun.vali_bagimsiz_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; s text;
begin
  -- Ercan kararı (04.12): mevcut valiler oy verme süren ara seçim kapanıp sonuç açıklandıktan sonra
  if oyun.simdi() < timestamptz '2026-12-04 22:15:00+03' then return 0; end if;
  for r in select a.id from oyun.icisleri_atama a join oyun.profiller p on p.id = a.hedef
            where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
              and (p.parti_id is not null
                   or exists (select 1 from oyun.adaylar ad join oyun.secimler se on se.id = ad.secim_id where ad.user_id = a.hedef and se.durum = 'bekliyor')
                   or oyun.vali_devlet_gorevi(a.hedef) is not null
                   or not exists (select 1 from oyun.vali_tek_gorev_isaret i where i.atama_id = a.id)
                   or exists (select 1 from oyun.oda o where o.baskan = a.hedef)
                   or exists (select 1 from oyun.sendika s where s.baskan = a.hedef and not s.kapali)
                   or exists (select 1 from oyun.isen s where s.baskan = a.hedef and not s.kapali)
                   or exists (select 1 from oyun.dernekler d where d.baskan = a.hedef and not d.kapali))
            order by a.id loop
    begin
      s := oyun.vali_bagimsiz_yap(r.id);
      if s in ('tamam','secildi') then n := n + 1; end if;
    exception when others then
      raise warning 'vali_bagimsiz_tick atama %: %', r.id, sqlerrm;
    end;
  end loop;
  return n;
end $$;
revoke all on function oyun.vali_bagimsiz_tick() from public, anon, authenticated;

-- 3) Devlet görevi alan valinin valiliği hemen biter (hata görevi engellemez; zamanlayıcı yedek)
create or replace function oyun.tg_vali_devlet_gorevi() returns trigger
language plpgsql security definer set search_path = '' as $$
declare u uuid := (to_jsonb(new) ->> tg_argv[0])::uuid; a bigint;
begin
  if u is null or (tg_op = 'UPDATE' and u is not distinct from (to_jsonb(old) ->> tg_argv[0])::uuid
                   and not (tg_table_name = 'makamlar' and (to_jsonb(old) ->> 'bit') is not null and (to_jsonb(new) ->> 'bit') is null)) then return null; end if;
  if tg_table_name = 'makamlar' and (to_jsonb(new) ->> 'bit') is not null then return null; end if;
  select id into a from oyun.icisleri_atama where hedef = u and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > oyun.simdi()) limit 1;
  if a is null then return null; end if;
  begin
    perform oyun.vali_bagimsiz_yap(a);
  exception when others then
    raise warning 'tg_vali_devlet_gorevi %: %', a, sqlerrm;
  end;
  return null;
end $$;
create or replace trigger vali_devlet_gorevi after insert or update of user_id, bit on oyun.makamlar
  for each row execute function oyun.tg_vali_devlet_gorevi('user_id');
create or replace trigger vali_devlet_gorevi after insert or update of user_id on oyun.mahkeme_uye
  for each row execute function oyun.tg_vali_devlet_gorevi('user_id');
create or replace trigger vali_devlet_gorevi after update of hakim on oyun.adliye_makam
  for each row execute function oyun.tg_vali_devlet_gorevi('hakim');
create or replace trigger vali_devlet_gorevi after update of baskan on oyun.merkez_bankasi
  for each row execute function oyun.tg_vali_devlet_gorevi('baskan');

-- Devlet görevindeki kişi önce o görevden ayrılmadan vali atanamaz (teklif ve göreve başlama)
create or replace function oyun.tg_vali_tek_gorev_kapi() returns trigger
language plpgsql set search_path = '' as $$
declare m text;
begin
  if new.tur = 'vali' and new.durum in ('teklif','aktif') and (tg_op = 'INSERT' or old.durum is distinct from new.durum) then
    m := oyun.vali_devlet_gorevi(new.hedef);
    if m is not null then
      raise exception 'Vali tek görevlidir: % kişiyi vali yapamazsın; önce bu görevinden ayrılması gerekir (%).', oyun.kad(new.hedef), m;
    end if;
  end if;
  return new;
end $$;
create or replace trigger vali_tek_gorev_kapi before insert or update of durum on oyun.icisleri_atama
  for each row execute function oyun.tg_vali_tek_gorev_kapi();

-- Vali dernek/sendika kuramaz, dernek başkanlığı devralamaz (doğrudan oyuncu işlemleri)
create or replace function oyun.tg_vali_sivil_baskan() returns trigger
language plpgsql set search_path = '' as $$
declare u uuid := (to_jsonb(new) ->> 'baskan')::uuid;
begin
  if tg_op = 'INSERT' and oyun.vali_aktif(coalesce(u, (to_jsonb(new) ->> 'kurucu')::uuid)) then
    raise exception 'Görevdeki vali dernek ya da sendika kuramaz (tek görev, siyaset yasağı). Önce valilikten istifa et.';
  end if;
  if tg_op = 'UPDATE' and u is distinct from (to_jsonb(old) ->> 'baskan')::uuid and oyun.vali_aktif(u) then
    raise exception 'Görevdeki vali dernek başkanı olamaz (tek görev, siyaset yasağı).';
  end if;
  return new;
end $$;
create or replace trigger vali_sivil_baskan before insert or update of baskan on oyun.dernekler
  for each row execute function oyun.tg_vali_sivil_baskan();
create or replace trigger vali_sivil_baskan before insert on oyun.sendika
  for each row execute function oyun.tg_vali_sivil_baskan();
create or replace trigger vali_sivil_baskan before insert on oyun.isen
  for each row execute function oyun.tg_vali_sivil_baskan();

-- 5) Milletvekili belediye başkanı seçilince: 15 günlük tercih yerine hemen göreve başlar, vekilliği düşer
do $yama$
declare d text;
begin
  d := pg_get_functiondef('oyun.goreve_baslat(bigint)'::regprocedure);
  if position('MV_BEL_OTOMATIK' in d) > 0 then return; end if;
  if position('IF s.tur=''bel'' AND EXISTS(SELECT 1 FROM oyun.makamlar' in d) = 0 then raise exception 'goreve_baslat: yama noktası yok'; end if;
  d := replace(d, 'IF s.tur=''bel'' AND EXISTS(SELECT 1 FROM oyun.makamlar',
                  'IF false /* MV_BEL_OTOMATIK 04.12.2026: tercih yok, vekillik makam_bagdasmazlik_tg ile düşer */ AND s.tur=''bel'' AND EXISTS(SELECT 1 FROM oyun.makamlar');
  execute d;
end $yama$;
