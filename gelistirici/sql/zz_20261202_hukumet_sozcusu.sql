-- =====================================================================
--  02.12.2026 · HÜKÜMET SÖZCÜSÜ (Ercan: "Oyuna hükümet sözcüsü makamı ekle")
--
--  • Yeni makam türü 'hukumet_sozcu' (oyun.makamlar). Tek kişilik makam.
--  • Atama: yürütmeyi kullanan (Cumhurbaşkanı; parlamenter sistemde Başbakan)
--    teklif eder, oyuncu kabul ederse göreve başlar. Teklif 48 saat geçerlidir.
--  • Tek görev kuralı: sözcü atanınca milletvekilliği, TBMM görevleri,
--    belediye başkanlığı, bakanlık ve CB yardımcılığı düşer (Cumhurbaşkanlığı
--    teşkilatına atanan gibi). Sözcü bu makamlardan birini alırsa sözcülük düşer.
--  • Yürütme değişince (yeniden seçilme hariç) sözcülük biter.
--  • Yetki: hükümet adına resmî açıklama (Gündem/gazete duyurusu + olay akışı).
--    En az 30 dakika arayla, günde (TSİ) en çok 6 açıklama; susturma, küfür,
--    bölücü içerik ve bağlantı süzgeci.
--  • Maaş: makam_maasi('hukumet_sozcu') = 280.000 ₺ × endeks (bakanın altında).
--  • Unvan: "Hükümet Sözcüsü" (sohbet, profil).
--  Oyuncu verisini değiştirmez; tekrar çalıştırmak güvenlidir.
-- =====================================================================

-- 1) Makam türü (liste yalnız genişler)
alter table oyun.makamlar drop constraint if exists makamlar_tur_check;
alter table oyun.makamlar add constraint makamlar_tur_check
  check (tur in ('mv','bel','cb','bakan','tbmm','bskv','grup_bskv','cb_yardimcisi','hukumet_sozcu'));

-- 2) Teklif ve açıklama kayıtları
create table if not exists oyun.hukumet_sozcu_teklif (
  id bigserial primary key,
  teklif_eden uuid not null references oyun.profiller(id),
  aday uuid not null references oyun.profiller(id),
  zaman timestamptz not null default now(),
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','iptal')),
  yanit_at timestamptz
);
create index if not exists hukumet_sozcu_teklif_aday_idx on oyun.hukumet_sozcu_teklif(aday) where durum = 'bekliyor';

create table if not exists oyun.hukumet_sozcu_aciklama (
  id bigserial primary key,
  user_id uuid not null references oyun.profiller(id),
  baslik text not null,
  metin text not null,
  zaman timestamptz not null default now(),
  silindi boolean not null default false
);
create index if not exists hukumet_sozcu_aciklama_zaman_idx on oyun.hukumet_sozcu_aciklama(zaman desc);
alter table oyun.hukumet_sozcu_teklif enable row level security;
alter table oyun.hukumet_sozcu_aciklama enable row level security;

-- 3) Maaş (bakanın altında; Cumhurbaşkanlığı teşkilatı üst kademe kamu görevlisi ölçeği)
create or replace function oyun.makam_maasi(p_tur text, p_il smallint)
 returns numeric language sql stable set search_path to '' as $function$
 select (case p_tur when 'cb' then 354497 when 'cb_yardimcisi' then 330000
 when 'bakan' then 318009 when 'yargic' then 315000 when 'mv' then 310332
 when 'hukumet_sozcu' then 280000
 when 'tbmm' then 60000 when 'bskv' then 30000 when 'grup_bskv' then 20000
 when 'bel' then (select case when mv>=14 then 317800 when mv>=8 then 267800 when mv>=4 then 198900 else 171400 end from oyun.iller where id=p_il)
 else 0 end)*(select endeks from oyun.ulke where id=1)
 *coalesce((select carpan from oyun.makam_ucret_ayar where tur=p_tur),1)
$function$;

-- 4) Unvan
create or replace function oyun.unvan_hesap(u uuid)
 returns text language sql stable set search_path to '' as $function$
  /* gby_unvan */
  select coalesce(
    (select 'Başbakan' from oyun.hukumetler h where h.basbakan=u and h.durum='gorevde' and h.bit is null limit 1),
    (select 'Cumhurbaşkanı' from oyun.makamlar where user_id=u and tur='cb' and bit is null limit 1),
    (select 'Cumhurbaşkanı Yardımcısı' from oyun.makamlar m where m.user_id=u and m.tur='cb_yardimcisi' and m.bit is null limit 1),
    (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.makamlar m join oyun.bakanliklar b on b.kod=m.bakanlik
       where m.user_id=u and m.tur='bakan' and m.bit is null limit 1),
    (select 'Hükümet Sözcüsü' from oyun.makamlar m where m.user_id=u and m.tur='hukumet_sozcu' and m.bit is null limit 1),
    (select pa.kisa||' Genel Başkanı' from oyun.partiler pa where pa.gb=u and not pa.kapali limit 1),
    (select a.ana || coalesce(' · ' || oyun.parti_unvan_kisa(u), '') from (select coalesce(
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

-- 5) Tek görev kuralı (mevcut bağdaşmazlık tetikleyicisine sözcü eklendi)
create or replace function oyun_yonetim.makam_bagdasmazlik_tg()
 returns trigger language plpgsql security definer set search_path to '' as $function$
DECLARE v_m record; v_t timestamptz:=oyun.simdi();
BEGIN
 IF NEW.bit IS NOT NULL THEN RETURN NEW; END IF;
 IF TG_OP='UPDATE' AND OLD.bit IS NULL AND OLD.tur=NEW.tur AND OLD.user_id=NEW.user_id THEN RETURN NEW; END IF;
 IF NEW.bas > v_t+interval '60 seconds' THEN RETURN NEW; END IF;
 IF NEW.tur IN ('bakan','cb_yardimcisi') THEN
   FOR v_m IN SELECT id FROM oyun.makamlar
    WHERE user_id=NEW.user_id AND id<>NEW.id AND bit IS NULL AND bas<=NEW.bas
     AND tur IN ('mv','tbmm','bskv','grup_bskv','bel','hukumet_sozcu',
       CASE WHEN NEW.tur='bakan' THEN 'cb_yardimcisi' ELSE 'bakan' END)
   LOOP
    PERFORM oyun.makam_bitir(v_m.id,v_t,'gorev_bagdasmazligi');
   END LOOP;
 ELSIF NEW.tur='hukumet_sozcu' THEN
   FOR v_m IN SELECT id FROM oyun.makamlar
    WHERE user_id=NEW.user_id AND id<>NEW.id AND bit IS NULL AND bas<=NEW.bas
     AND tur IN ('mv','tbmm','bskv','grup_bskv','bel','bakan','cb_yardimcisi')
   LOOP
    PERFORM oyun.makam_bitir(v_m.id,v_t,'gorev_bagdasmazligi');
   END LOOP;
 ELSIF NEW.tur='mv' THEN
   FOR v_m IN SELECT id FROM oyun.makamlar
    WHERE user_id=NEW.user_id AND id<>NEW.id AND bit IS NULL AND bas<=NEW.bas
      AND tur IN ('bakan','cb_yardimcisi','bel','cb','hukumet_sozcu')
   LOOP
    PERFORM oyun.makam_bitir(v_m.id,v_t,'gorev_bagdasmazligi');
   END LOOP;
 ELSIF NEW.tur='bel' THEN
   FOR v_m IN SELECT id FROM oyun.makamlar
    WHERE user_id=NEW.user_id AND id<>NEW.id AND bit IS NULL AND bas<=NEW.bas
     AND tur IN ('mv','tbmm','bskv','grup_bskv','bakan','cb_yardimcisi','cb','hukumet_sozcu')
   LOOP
    PERFORM oyun.makam_bitir(v_m.id,v_t,'gorev_bagdasmazligi');
   END LOOP;
 ELSIF NEW.tur='cb' AND NEW.kaynak IS DISTINCT FROM 'vekalet' THEN
   FOR v_m IN SELECT id FROM oyun.makamlar
    WHERE user_id=NEW.user_id AND id<>NEW.id AND bit IS NULL AND bas<=NEW.bas
     AND tur IN ('mv','tbmm','bskv','grup_bskv','bakan','cb_yardimcisi','bel','hukumet_sozcu')
   LOOP
    PERFORM oyun.makam_bitir(v_m.id,v_t,'gorev_bagdasmazligi');
   END LOOP;
 END IF;
 RETURN NEW;
END $function$;

-- Görevdeki Cumhurbaşkanı aynı zamanda sözcü olamaz
create or replace function oyun_yonetim.cb_bakan_ayni_kisi_yasak_tg()
 returns trigger language plpgsql set search_path to '' as $function$
BEGIN
 IF NEW.bit IS NULL AND NEW.tur IN ('bakan','cb_yardimcisi','hukumet_sozcu')
   AND EXISTS(SELECT 1 FROM oyun.makamlar m
     WHERE m.user_id=NEW.user_id AND m.tur='cb' AND m.bit IS NULL AND m.id IS DISTINCT FROM NEW.id)
 THEN
  RAISE EXCEPTION 'Cumhurbaşkanı aynı zamanda bakan, cumhurbaşkanı yardımcısı veya hükümet sözcüsü olamaz.';
 END IF;
 RETURN NEW;
END $function$;

-- 6) Yürütme değişince sözcülük biter (yeniden seçilip kesintisiz devam eden CB hariç)
create or replace function oyun.hukumet_sozcu_yurutme_degisti_tg()
 returns trigger language plpgsql security definer set search_path to '' as $function$
declare m record; t timestamptz := coalesce(new.bit, oyun.simdi());
begin
  begin
    if new.bitis_neden = 'donem_bitti' and exists (
         select 1 from oyun.kazananlar k join oyun.secimler s on s.id=k.secim_id
          where s.tur in ('cb','cb2') and s.durum='sonuclandi' and k.user_id=new.user_id
            and s.goreve_bas is not null and s.goreve_bas <= t) then
      return null;
    end if;
    for m in select id, user_id from oyun.makamlar where tur='hukumet_sozcu' and bit is null loop
      perform oyun.makam_bitir(m.id, t, 'kabine_yenilendi');
      perform oyun.bildir(m.user_id, 'Cumhurbaşkanı değiştiği için Hükümet Sözcülüğü görevin sona erdi.', t);
    end loop;
    update oyun.hukumet_sozcu_teklif set durum='iptal', yanit_at=t where durum='bekliyor';
  exception when others then
    raise warning 'hukumet_sozcu yurutme degisti: %', sqlerrm;
  end;
  return null;
end $function$;

drop trigger if exists hukumet_sozcu_cb_degisti on oyun.makamlar;
create trigger hukumet_sozcu_cb_degisti after update of bit on oyun.makamlar
  for each row when (old.tur = 'cb' and old.bit is null and new.bit is not null)
  execute function oyun.hukumet_sozcu_yurutme_degisti_tg();

-- 7) Yardımcılar
create or replace function oyun.hukumet_sozcu_yetkili(p oyun.profiller)
 returns void language plpgsql stable set search_path to '' as $function$
begin
  if p.id is null or oyun.yurutme_user() is distinct from p.id then
    raise exception 'Hükümet Sözcüsünü yalnız yürütmeyi kullanan % atar.', oyun.yurutme_unvan();
  end if;
end $function$;

create or replace function oyun.hukumet_sozcu_kim()
 returns uuid language sql stable set search_path to '' as $function$
  select user_id from oyun.makamlar where tur='hukumet_sozcu' and bit is null order by bas desc limit 1
$function$;

-- 8) RPC: panel
create or replace function public.hukumet_sozcu_panel()
 returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); s uuid := oyun.hukumet_sozcu_kim(); t timestamptz := oyun.simdi();
        mk oyun.makamlar; son timestamptz; bugun int;
begin
  select * into mk from oyun.makamlar where tur='hukumet_sozcu' and bit is null order by bas desc limit 1;
  select max(zaman) into son from oyun.hukumet_sozcu_aciklama where user_id = p.id and not silindi;
  select count(*) into bugun from oyun.hukumet_sozcu_aciklama
   where user_id = p.id and not silindi
     and (zaman at time zone 'Europe/Istanbul')::date = (t at time zone 'Europe/Istanbul')::date;
  return jsonb_build_object(
    'sozcu', case when mk.id is null then null else jsonb_build_object(
        'kad', oyun.kad(mk.user_id), 'ad', (select coalesce(nullif(ad_soyad,''), kad) from oyun.profiller where id = mk.user_id),
        'parti', oyun.parti_json((select parti_id from oyun.profiller where id = mk.user_id)), 'bas', mk.bas) end,
    'yetkili', oyun.yurutme_user() is not distinct from p.id and p.id is not null,
    'yurutme_unvan', oyun.yurutme_unvan(),
    'benim', s is not null and s = p.id,
    'bekleyen', (select jsonb_build_object('id', x.id, 'aday', oyun.kad(x.aday), 'zaman', x.zaman)
                   from oyun.hukumet_sozcu_teklif x
                  where x.durum='bekliyor' and x.zaman > t - interval '48 hours'
                    and x.teklif_eden = oyun.yurutme_user() order by x.zaman desc limit 1),
    'teklifim', (select jsonb_build_object('id', x.id, 'teklif_eden', oyun.kad(x.teklif_eden), 'zaman', x.zaman,
                        'son', x.zaman + interval '48 hours')
                   from oyun.hukumet_sozcu_teklif x
                  where x.aday = p.id and x.durum='bekliyor' and x.zaman > t - interval '48 hours'
                    and x.teklif_eden = oyun.yurutme_user() order by x.zaman desc limit 1),
    'gorevlerim', (select coalesce(jsonb_agg(m.tur), '[]'::jsonb) from oyun.makamlar m
                    where m.user_id = p.id and m.bit is null and m.tur in ('mv','tbmm','bskv','grup_bskv','bel','bakan','cb_yardimcisi')),
    'sonraki_aciklama', case when son is null then null else greatest(son + interval '30 minutes', t) end,
    'bugun', bugun, 'gunluk_sinir', 6,
    'aciklamalar', coalesce((select jsonb_agg(jsonb_build_object('id', a.id, 'baslik', a.baslik, 'metin', a.metin,
                       'zaman', a.zaman, 'kad', oyun.kad(a.user_id)) order by a.zaman desc)
                     from (select * from oyun.hukumet_sozcu_aciklama where not silindi order by zaman desc limit 5) a), '[]'::jsonb)
  );
end $function$;

-- 9) RPC: aday arama (kullanıcı adı veya Ad Soyad)
create or replace function public.hukumet_sozcu_adaylari(p_ara text default '')
 returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); a text := lower(btrim(coalesce(p_ara,'')));
begin
  perform oyun.hukumet_sozcu_yetkili(p);
  if char_length(a) < 2 then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(x) from (
    select jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(pr.ad_soyad,''), pr.kad),
      'il', (select ad from oyun.iller where id = pr.il_id), 'parti', oyun.parti_json(pr.parti_id),
      'gorev', (select string_agg(case m.tur when 'mv' then 'Milletvekili' when 'bel' then 'Belediye Başkanı'
                  when 'bakan' then 'Bakan' when 'cb_yardimcisi' then 'CB Yardımcısı' when 'tbmm' then 'TBMM Başkanı'
                  when 'bskv' then 'TBMM Başkanvekili' when 'grup_bskv' then 'Grup Başkanvekili' else m.tur end, ', ')
                from oyun.makamlar m where m.user_id = pr.id and m.bit is null)) x
    from oyun.profiller pr
    where not pr.yasakli and pr.id <> p.id
      and (lower(pr.kad) like '%' || a || '%' or lower(coalesce(pr.ad_soyad,'')) like '%' || a || '%')
    order by (lower(pr.kad) like a || '%' or lower(coalesce(pr.ad_soyad,'')) like a || '%') desc, pr.son_gorulme desc nulls last
    limit 20) q), '[]'::jsonb);
end $function$;

-- 10) RPC: teklif et (aynı anda tek bekleyen teklif; yenisi eskisini geri çeker)
create or replace function public.hukumet_sozcu_ata(p_kad text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; t timestamptz := oyun.simdi(); tid bigint; eski record;
begin
  perform oyun.hukumet_sozcu_yetkili(p);
  h := oyun.profil_bul(p_kad);
  if h.yasakli then raise exception 'Yasaklı oyuncuya teklif gönderilemez.'; end if;
  if h.id = p.id then raise exception 'Kendini Hükümet Sözcüsü atayamazsın.'; end if;
  if exists (select 1 from oyun.makamlar where user_id = h.id and tur = 'cb' and bit is null) then
    raise exception 'Cumhurbaşkanı hükümet sözcüsü olamaz.'; end if;
  if oyun.hukumet_sozcu_kim() = h.id then raise exception 'Bu oyuncu zaten Hükümet Sözcüsü.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('hukumet_sozcu'));
  for eski in select id, aday from oyun.hukumet_sozcu_teklif where durum = 'bekliyor' for update loop
    update oyun.hukumet_sozcu_teklif set durum = 'iptal', yanit_at = t where id = eski.id;
    if eski.aday <> h.id then
      perform oyun.bildir(eski.aday, format('%s, Hükümet Sözcülüğü teklifini geri çekti.', p.kad), t);
    end if;
  end loop;
  insert into oyun.hukumet_sozcu_teklif(teklif_eden, aday, zaman) values (p.id, h.id, t) returning id into tid;
  perform oyun.bildir(h.id, format('%s %s sana Hükümet Sözcülüğü teklif etti. Devlet › Hükümet ekranından 48 saat içinde kabul ya da ret verebilirsin. Kabul edersen milletvekilliği, belediye başkanlığı, bakanlık gibi bağdaşmayan görevlerin sona erer.',
    oyun.yurutme_unvan(), p.kad), t);
  return jsonb_build_object('durum', 'bekliyor', 'teklif_id', tid, 'aday', h.kad);
end $function$;

-- 11) RPC: teklif geri çek
create or replace function public.hukumet_sozcu_teklif_geri()
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x record; n int := 0;
begin
  perform oyun.hukumet_sozcu_yetkili(p);
  for x in select id, aday from oyun.hukumet_sozcu_teklif where durum = 'bekliyor' for update loop
    update oyun.hukumet_sozcu_teklif set durum = 'iptal', yanit_at = t where id = x.id;
    perform oyun.bildir(x.aday, format('%s, Hükümet Sözcülüğü teklifini geri çekti.', p.kad), t);
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'Bekleyen sözcülük teklifi yok.'; end if;
  return jsonb_build_object('durum', 'iptal');
end $function$;

-- 12) RPC: teklife yanıt
create or replace function public.hukumet_sozcu_yanit(p_teklif bigint, p_kabul boolean)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); x oyun.hukumet_sozcu_teklif; m record; t timestamptz := oyun.simdi(); mid bigint;
begin
  if p_kabul is null then raise exception 'Kabul veya ret seçmelisin.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('hukumet_sozcu'));
  select * into x from oyun.hukumet_sozcu_teklif where id = p_teklif for update;
  if x.id is null or x.aday <> p.id then raise exception 'Teklif sana ait değil.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Teklif artık geçerli değil.'; end if;
  if x.zaman <= t - interval '48 hours' then
    update oyun.hukumet_sozcu_teklif set durum = 'iptal', yanit_at = t where id = x.id;
    raise exception 'Teklifin 48 saatlik süresi doldu.';
  end if;
  if oyun.yurutme_user() is distinct from x.teklif_eden then
    raise exception 'Yürütme değiştiği için teklif geçersiz.'; end if;
  if not p_kabul then
    update oyun.hukumet_sozcu_teklif set durum = 'ret', yanit_at = t where id = x.id;
    perform oyun.bildir(x.teklif_eden, format('%s, Hükümet Sözcülüğü teklifini reddetti.', p.kad), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  if p.yasakli then raise exception 'Yasaklı hesap görevi kabul edemez.'; end if;
  if exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'cb' and bit is null) then
    raise exception 'Cumhurbaşkanı hükümet sözcüsü olamaz.'; end if;
  for m in select id, user_id from oyun.makamlar where tur = 'hukumet_sozcu' and bit is null loop
    perform oyun.makam_bitir(m.id, t, 'gorevden_alindi');
    perform oyun.bildir(m.user_id, 'Yeni Hükümet Sözcüsü atandığı için sözcülük görevin sona erdi.', t);
  end loop;
  insert into oyun.makamlar(tur, user_id, il_id, parti_id, bakanlik, kaynak, bas)
  values ('hukumet_sozcu', p.id, null, p.parti_id, null, 'atama', t) returning id into mid;
  update oyun.hukumet_sozcu_teklif set durum = 'kabul', yanit_at = t where id = x.id;
  perform oyun.bildir(x.teklif_eden, format('%s, Hükümet Sözcülüğü teklifini kabul etti.', p.kad), t);
  perform oyun.bildir(p.id, 'Hükümet Sözcülüğü görevin başladı. Hükümet adına resmî açıklamaları Devlet › Hükümet ekranından yaparsın. Bağdaşmayan eski görevlerin sona erdi.', t);
  perform oyun.olay('makam', format('%s Hükümet Sözcüsü olarak atandı.', p.kad), null, p.parti_id, t);
  return jsonb_build_object('durum', 'kabul', 'makam_id', mid);
end $function$;

-- 13) RPC: görevden al
create or replace function public.hukumet_sozcu_gorevden_al()
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi(); ad text;
begin
  perform oyun.hukumet_sozcu_yetkili(p);
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('hukumet_sozcu'));
  select * into m from oyun.makamlar where tur = 'hukumet_sozcu' and bit is null order by bas desc limit 1 for update;
  if m.id is null then raise exception 'Hükümet Sözcülüğü zaten boş.'; end if;
  ad := oyun.kad(m.user_id);
  perform oyun.makam_bitir(m.id, t, 'gorevden_alindi');
  perform oyun.bildir(m.user_id, format('%s seni Hükümet Sözcülüğü görevinden aldı.', p.kad), t);
  perform oyun.olay('makam', format('%s, Hükümet Sözcülüğü görevinden alındı.', ad), null, p.parti_id, t);
  return jsonb_build_object('durum', 'gorevden_alindi', 'kad', ad);
end $function$;

-- 14) RPC: istifa
create or replace function public.hukumet_sozcu_istifa()
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi(); y uuid;
begin
  select * into m from oyun.makamlar where tur = 'hukumet_sozcu' and user_id = p.id and bit is null for update;
  if m.id is null then raise exception 'Hükümet Sözcüsü değilsin.'; end if;
  perform oyun.makam_bitir(m.id, t, 'istifa');
  y := oyun.yurutme_user();
  if y is not null then perform oyun.bildir(y, format('%s, Hükümet Sözcülüğünden istifa etti.', p.kad), t); end if;
  perform oyun.olay('makam', format('%s, Hükümet Sözcülüğünden istifa etti.', p.kad), null, p.parti_id, t);
  return jsonb_build_object('durum', 'istifa');
end $function$;

-- 15) RPC: hükümet adına resmî açıklama
create or replace function public.hukumet_sozcu_aciklama(p_baslik text, p_metin text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b text; m text; son timestamptz; bugun int; aid bigint;
begin
  if oyun.hukumet_sozcu_kim() is distinct from p.id then
    raise exception 'Hükümet adına resmî açıklamayı yalnız Hükümet Sözcüsü yapabilir.'; end if;
  if coalesce(p.susturma_bitis, '-infinity'::timestamptz) > t or coalesce(p.adliye_susturma_bitis, '-infinity'::timestamptz) > t then
    raise exception 'Susturma cezan sürerken açıklama yapamazsın.'; end if;
  b := oyun.bm_metin(p_baslik, 'Başlık', 5, 120);
  m := oyun.bm_metin(p_metin, 'Açıklama', 20, 2000);
  if oyun.kufurlu(b) or oyun.kufurlu(m) then raise exception 'Açıklamada uygunsuz ifade var.'; end if;
  if oyun.bolucu(b) or oyun.bolucu(m) then raise exception 'Açıklama oyun kurallarına aykırı (bölücü içerik).'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('hukumet_sozcu_aciklama'));
  select max(zaman) into son from oyun.hukumet_sozcu_aciklama where user_id = p.id and not silindi;
  if son is not null and son + interval '30 minutes' > t then
    raise exception 'Yeni açıklama % sonrasında yapılabilir.', to_char((son + interval '30 minutes') at time zone 'Europe/Istanbul', 'HH24:MI'); end if;
  select count(*) into bugun from oyun.hukumet_sozcu_aciklama
   where user_id = p.id and not silindi
     and (zaman at time zone 'Europe/Istanbul')::date = (t at time zone 'Europe/Istanbul')::date;
  if bugun >= 6 then raise exception 'Bugün için 6 açıklama hakkın doldu; hak Türkiye saatiyle 00.00''da yenilenir.'; end if;
  insert into oyun.hukumet_sozcu_aciklama(user_id, baslik, metin, zaman) values (p.id, b, m, t) returning id into aid;
  perform oyun.gazete_ekle('duyuru', 'Hükümet Sözcüsü: ' || b,
    m || E'\n— Hükümet Sözcüsü ' || coalesce(nullif(p.ad_soyad,''), p.kad), aid, t);
  perform oyun.olay('makam', format('Hükümet Sözcüsü %s açıklama yaptı: %s', p.kad, b), null, p.parti_id, t);
  return jsonb_build_object('tamam', true, 'id', aid);
end $function$;

-- 16) RPC yüzeyi: yalnız oturum açmış oyunculara
do $$
declare f text;
begin
  foreach f in array array['hukumet_sozcu_panel()','hukumet_sozcu_adaylari(text)','hukumet_sozcu_ata(text)',
    'hukumet_sozcu_teklif_geri()','hukumet_sozcu_yanit(bigint,boolean)','hukumet_sozcu_gorevden_al()',
    'hukumet_sozcu_istifa()','hukumet_sozcu_aciklama(text,text)'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
