-- =====================================================================
--  20.12.2026 · BÜYÜKELÇİ = VALİ MANTIĞI: TEK GÖREV, PARTİSİZ (BAĞIMSIZ), SİYASET YASAĞI
--  İstek (Ercan): "Büyükelçi vali mantığı ile aynı olsun; MV, belediye başkanı falan büyükelçi olamasın,
--   gerçekteki gibi bağımsız ve görevsiz olmalı. Eğer bu görevi alacaksa diğer görevi düşsün, oyuncuya da uyarı gitsin."
--
--  Gerçekte: büyükelçi kamu görevlisidir — partiye üye olamaz (Anayasa m.68, 2820 s. SPK m.11), aday olmak için
--  görevinden ayrılır (2839 s. Kanun m.18), avukatlık yapamaz (Avukatlık Kanunu m.11).
--
--  Kurallar:
--   1) Cumhurbaşkanı herkese teklif gönderebilir (MV, belediye başkanı, bakan, vali, partili…). Teklif bildiriminde ve
--      Dünya Masası'ndaki teklif kartında "kabul edersen düşecek görevlerin" tek tek yazar; kabulde onay penceresi çıkar.
--   2) Kabul edince: bütün makamları (MV → sıradaki yedek gelir, belediye → ara seçim, bakan, GBY…), valiliği,
--      parti üyeliği ve partideki görevleri, oy verme başlamamış seçimlerdeki adaylıkları, oda/baro/sendika/işveren
--      sendikası/dernek başkanlıkları ve hâkimliği düşer; avukatlığı askıya alınır. Oyuncuya ne düştüğü bildirilir.
--   3) Kabul edilemeyenler (önce kendisi ayrılmalı): Cumhurbaşkanı, Yüksek Mahkeme üyesi, Merkez Bankası Başkanı,
--      oy verme süren/sonucu bekleyen bir seçimde adayı olan.
--   4) Görevdeki büyükelçi partiye katılamaz, dernek/sendika kuramaz, dernek başkanı olamaz, avukatlık yapamaz.
--      Aday olursa büyükelçiliği kendiliğinden biter (vali gibi). Başka bir makama gelirse büyükelçiliği biter (mevcut).
--  Eski uygulama uyumu: arama listesinde "gorev" yalnız gerçekten engel varsa dolu (eski ekran o zaman düğmeyi kapatır);
--  düşecek görevler yeni "dusecek" alanında.
-- =====================================================================

create or replace function oyun.elci_aktif(u uuid) returns boolean
language sql stable set search_path = '' as $$
  select u is not null and exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur = 'elci' and m.bit is null)
$$;

-- Büyükelçiliği kabul etmeye engel (önce kişinin kendisinin ayrılması gerekir): metin ya da null
create or replace function oyun.elci_engel(u uuid) returns text
language sql stable set search_path = '' as $$
  select coalesce(
    (select 'Cumhurbaşkanı büyükelçi olamaz' from oyun.makamlar m where m.user_id = u and m.tur = 'cb' and m.bit is null limit 1),
    (select 'Yüksek Mahkeme üyesi büyükelçi olamaz; önce üyelikten ayrılmalı' from oyun.mahkeme_uye mu where mu.user_id = u limit 1),
    (select 'Merkez Bankası Başkanı büyükelçi olamaz; önce görevden ayrılmalı' from oyun.merkez_bankasi mb where mb.baskan = u limit 1),
    (select 'Oy verme süren ya da sonucu beklenen bir seçimde adaylığı var; seçim sonuçlanınca kabul edebilir'
       from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
      where a.user_id = u and s.durum = 'bekliyor' and s.oy_bas <= oyun.simdi() limit 1),
    (select 'Milletvekili ön seçimi sonuçlandı, genel seçimi beklenen adaylığı var; seçim sonuçlanınca kabul edebilir'
       from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
       join oyun.secimler mv on mv.tur = 'mv' and mv.donem = s.donem and mv.durum = 'bekliyor'
      where a.user_id = u and s.tur = 'mv_on' and s.durum <> 'bekliyor' and mv.oy_bas <= oyun.simdi() limit 1))
$$;

-- Kabul ederse düşecek görevler (oyuncuya uyarı için)
create or replace function oyun.elci_dusecek(u uuid) returns text[]
language sql stable set search_path = '' as $$
  select array_remove(array_cat(
    coalesce((select array_agg(oyun.makam_ad(m.tur, m.il_id, m.bakanlik) order by m.bas) from oyun.makamlar m
               where m.user_id = u and m.bit is null and m.tur <> 'elci'), '{}'::text[]),
    array[
      (select (select ad from oyun.iller where id = a.il_id) || ' Valiliği' from oyun.icisleri_atama a
        where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi()) limit 1),
      (select 'Genel Başkanlık (' || coalesce(pa.kisa, pa.ad) || ')' from oyun.partiler pa where pa.gb = u limit 1),
      (select 'Genel Başkan Yardımcılığı' from oyun.parti_gby g where g.user_id = u limit 1),
      (select 'parti il teşkilatı görevi' from oyun.parti_teskilat_gorev g where g.user_id = u and g.aktif limit 1),
      (select coalesce(pa.kisa, pa.ad) || ' üyeliği (bağımsız olursun)' from oyun.profiller p join oyun.partiler pa on pa.id = p.parti_id where p.id = u),
      (select count(*) || ' seçim adaylığı' from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
        where a.user_id = u and s.durum = 'bekliyor' having count(*) > 0),
      (select 'ticaret odası başkanlığı' from oyun.oda o where o.baskan = u limit 1),
      (select 'baro başkanlığı' from oyun.baro b where b.baskan = u limit 1),
      (select 'sendika başkanlığı' from oyun.sendika s where s.baskan = u and not s.kapali limit 1),
      (select 'işveren sendikası başkanlığı' from oyun.isen s where s.baskan = u and not s.kapali limit 1),
      (select 'dernek başkanlığı (' || string_agg(d.ad, ', ') || ')' from oyun.dernekler d where d.baskan = u and not d.kapali having count(*) > 0),
      (select 'hâkimlik' from oyun.adliye_makam am where am.hakim = u limit 1),
      (select 'avukatlık (ruhsatın korunur, görev bitince dönersin)' where oyun.avukat_ruhsatli(u))
    ]), null)
$$;

-- Büyükelçiliğe geçen kişinin bütün diğer görevlerini düşürür; dönüş: düşen görevler
create or replace function oyun.elci_bagimsiz_yap(u uuid) returns text[]
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); liste text[] := oyun.elci_dusecek(u); r record; yeni uuid; pid bigint; pk text;
begin
  perform 1 from oyun.profiller where id = u for update;
  -- Makamlar (MV → yedek gelir, belediye → ara seçim; mevcut makam_bitir akışı)
  for r in select id from oyun.makamlar where user_id = u and bit is null and tur <> 'elci' order by bas loop
    perform oyun.makam_bitir(r.id, t, 'yeni_gorev');
  end loop;
  -- Valilik
  for r in select id from oyun.icisleri_atama where hedef = u and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t) loop
    perform oyun.vali_gorev_bitir(r.id, 'istifa', 'Büyükelçilik görevine geçti (tek görev).', u);
  end loop;
  -- Adaylıklar (oy verme başlamamış), parti üyeliği ve partideki görevler
  delete from oyun.adaylar a using oyun.secimler s where a.secim_id = s.id and a.user_id = u and s.durum = 'bekliyor' and t < s.oy_bas;
  select p.parti_id into pid from oyun.profiller p where p.id = u;
  if pid is not null then
    select coalesce(kisa, ad) into pk from oyun.partiler where id = pid;
    perform oyun._ayril(u, t);
    perform oyun.olay('makam', format('%s büyükelçi olarak kamu görevine geçti; partisinden (%s) ayrıldı, bağımsız.', oyun.kad(u), pk), null, pid, t);
  end if;
  update oyun.parti_teskilat_gorev set aktif = false where user_id = u and aktif;
  -- Sivil başkanlıklar ve hâkimlik
  update oyun.oda set baskan = null, baskan_bas = null, baskan_sendika = null where baskan = u;
  update oyun.baro set baskan = null, baskan_bas = null where baskan = u;
  update oyun.sendika set baskan = null where baskan = u and not kapali;
  update oyun.isen set baskan = null, baskan_bas = null where baskan = u and not kapali;
  update oyun.adliye_makam set hakim = null, degistirme_at = t where hakim = u;
  for r in select * from oyun.dernekler where baskan = u and not kapali for update loop
    select du.user_id into yeni from oyun.dernek_uyeler du
     where du.dernek_id = r.id and du.user_id <> u and not oyun.vali_aktif(du.user_id) and not oyun.elci_aktif(du.user_id)
       and not exists (select 1 from oyun.dernekler z where z.baskan = du.user_id and not z.kapali)
     order by (du.rol = 'yonetim') desc, du.katilim limit 1;
    if yeni is not null then
      update oyun.dernek_uyeler set rol = 'uye' where dernek_id = r.id and user_id = u;
      update oyun.dernek_uyeler set rol = 'baskan' where dernek_id = r.id and user_id = yeni;
      update oyun.dernekler set baskan = yeni where id = r.id;
      perform oyun.bildir(yeni, format('%s başkanlığı sana geçti: önceki başkan büyükelçi olduğu için dernek yöneticiliğini bıraktı.', r.ad), t);
    else
      update oyun.dernekler set kapali = true, baskan = null where id = r.id;
      perform oyun.olay('dernek', format('%s kapandı: başkanı büyükelçi oldu, devredilecek üye yoktu.', r.ad), r.merkez_il, null, t);
    end if;
  end loop;
  -- Avukatlık askıya
  if oyun.avukat_ruhsatli(u) then perform oyun.avukat_gorev_basladi(u, 'Büyükelçi'); end if;
  return coalesce(liste, '{}'::text[]);
end $$;
revoke all on function oyun.elci_bagimsiz_yap(uuid) from public, anon, authenticated;
revoke all on function oyun.elci_dusecek(uuid) from public, anon, authenticated;
revoke all on function oyun.elci_engel(uuid) from public, anon, authenticated;

-- 4a) Büyükelçi partiye katılamaz
create or replace function oyun.tg_elci_parti() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.parti_id is not null and new.parti_id is distinct from old.parti_id and oyun.elci_aktif(new.id) then
    raise exception 'Görevdeki büyükelçi siyasi partiye üye olamaz (Anayasa m.68, Siyasi Partiler Kanunu m.11). Partiye katılmak için önce büyükelçilikten istifa et (Devlet › Dünya Masası).';
  end if;
  return new;
end $$;
create or replace trigger elci_parti before update of parti_id on oyun.profiller for each row execute function oyun.tg_elci_parti();

-- 4b) Büyükelçi dernek/sendika kuramaz, dernek başkanı olamaz
create or replace function oyun.tg_elci_sivil_baskan() returns trigger
language plpgsql set search_path = '' as $$
declare u uuid := (to_jsonb(new) ->> 'baskan')::uuid;
begin
  if tg_op = 'INSERT' and oyun.elci_aktif(coalesce(u, (to_jsonb(new) ->> 'kurucu')::uuid)) then
    raise exception 'Görevdeki büyükelçi dernek ya da sendika kuramaz (tek görev, siyaset yasağı). Önce büyükelçilikten istifa et.';
  end if;
  if tg_op = 'UPDATE' and u is distinct from (to_jsonb(old) ->> 'baskan')::uuid and oyun.elci_aktif(u) then
    raise exception 'Görevdeki büyükelçi dernek başkanı olamaz (tek görev, siyaset yasağı).';
  end if;
  return new;
end $$;
create or replace trigger elci_sivil_baskan before insert or update of baskan on oyun.dernekler
  for each row execute function oyun.tg_elci_sivil_baskan();
create or replace trigger elci_sivil_baskan before insert on oyun.sendika
  for each row execute function oyun.tg_elci_sivil_baskan();
create or replace trigger elci_sivil_baskan before insert on oyun.isen
  for each row execute function oyun.tg_elci_sivil_baskan();

-- Vali dernek devrinde büyükelçiyi atla (yoksa yukarıdaki kural vali atamasını durdururdu)
do $yama$
declare d text;
begin
  d := pg_get_functiondef('oyun.vali_diger_gorevleri_birak(oyun.icisleri_atama)'::regprocedure);
  if position('elci_aktif' in d) > 0 then return; end if;
  if position('and not oyun.vali_aktif(du.user_id)' in d) = 0 then raise exception 'vali_diger_gorevleri_birak: yama noktası yok'; end if;
  d := replace(d, 'and not oyun.vali_aktif(du.user_id)', 'and not oyun.vali_aktif(du.user_id) and not oyun.elci_aktif(du.user_id)');
  execute d;
end $yama$;

-- 4c) Aday olan büyükelçinin görevi biter (2839 m.18; vali ile aynı)
create or replace function oyun.tg_elci_aday() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_tur text; v_durum text; r record;
begin
  select tur, durum into v_tur, v_durum from oyun.secimler where id = new.secim_id;
  if v_durum <> 'bekliyor' or v_tur not in ('mv_on','mv','bel_on','bel','cb','cb_on','cb2','mv_ara') then return null; end if;
  for r in select id, bakanlik from oyun.makamlar where user_id = new.user_id and tur = 'elci' and bit is null loop
    perform oyun.makam_bitir(r.id, oyun.simdi(), 'istifa');
    perform oyun.bildir(new.user_id, format('Seçim adayı olduğun için %s Büyükelçiliği görevin sona erdi (kamu görevlisi aday olmak için görevinden ayrılır).',
      (select ad from oyun.dunya_ulke where kod = r.bakanlik)), oyun.simdi());
    perform oyun.bildir(oyun.yurutme_user(), format('%s seçim adayı olduğu için %s Büyükelçiliğinden ayrıldı.', oyun.kad(new.user_id),
      (select ad from oyun.dunya_ulke where kod = r.bakanlik)), oyun.simdi());
  end loop;
  return null;
end $$;
create or replace trigger elci_aday after insert on oyun.adaylar for each row execute function oyun.tg_elci_aday();

-- 4d) Büyükelçi avukatlık yapamaz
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
  when oyun.elci_aktif(u)
   then 'Büyükelçiler görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık alınan kamu görevi avukatlıkla birleşmez). Ruhsatın ve baro kaydın korunur; büyükelçiliğin bitince mesleğe dönebilirsin.'
 end
$function$;

-- 1–3) Teklif, arama ve kabul akışı (dunya_islem2 yaması)
do $yama$
declare d text; eski text; yeni text;
begin
  d := pg_get_functiondef('oyun.dunya_islem2(uuid,boolean,text,jsonb)'::regprocedure);
  if position('ELCI_TEK_GOREV' in d) > 0 then return; end if;

  -- Arama: "gorev" yalnız engel; düşecekler ayrı
  eski := $q$'gorev', (select string_agg(oyun.makam_ad(mk.tur, mk.il_id, mk.bakanlik), ', ') from oyun.makamlar mk where mk.user_id = q.id and mk.bit is null)) x$q$;
  yeni := $q$'gorev', oyun.elci_engel(q.id), 'dusecek', array_to_string(oyun.elci_dusecek(q.id), ', ')) x /* ELCI_TEK_GOREV */$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: arama yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  -- Teklif: başka görevi olana da gönderilebilir; yalnız engeller durdurur; bildirimde düşecekler yazar
  eski := $q$    if exists (select 1 from oyun.makamlar where user_id = h.id and bit is null) then
      raise exception '% şu an başka bir kamu görevinde (%). Büyükelçi başka görev yapamaz.', coalesce(nullif(h.ad_soyad, ''), h.kad),
        (select string_agg(oyun.makam_ad(mk.tur, mk.il_id, mk.bakanlik), ', ') from oyun.makamlar mk where mk.user_id = h.id and mk.bit is null);
    end if;
    if coalesce(oyun.yargic_maasi(h.id), 0) > 0 then raise exception 'Yüksek Mahkeme üyesi büyükelçi olamaz.'; end if;$q$;
  yeni := $q$    if oyun.elci_aktif(h.id) then raise exception '% zaten büyükelçi.', coalesce(nullif(h.ad_soyad, ''), h.kad); end if;
    if oyun.elci_engel(h.id) is not null then raise exception '%: %.', coalesce(nullif(h.ad_soyad, ''), h.kad), oyun.elci_engel(h.id); end if;
    if coalesce(oyun.yargic_maasi(h.id), 0) > 0 then raise exception 'Yüksek Mahkeme üyesi büyükelçi olamaz.'; end if;$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: teklif yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  eski := $q$Devlet › Dünya Masası''ndan 72 saat içinde kabul et ya da reddet. Büyükelçi başka kamu görevi yapamaz.',
      pr.kad, u.ad, oyun.tl(round(oyun.makam_maasi('elci', null)))), t);$q$;
  yeni := $q$Devlet › Dünya Masası''ndan 72 saat içinde kabul et ya da reddet. Büyükelçi bağımsız ve tek görevlidir (vali gibi): partiye üye olamaz, başka görev alamaz.%s',
      pr.kad, u.ad, oyun.tl(round(oyun.makam_maasi('elci', null))),
      case when cardinality(oyun.elci_dusecek(h.id)) > 0 then format(' ⚠️ Kabul edersen şunlar düşer: %s.', array_to_string(oyun.elci_dusecek(h.id), ', ')) else '' end), t);$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: teklif bildirimi yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  eski := $q$'mesaj', format('%s için %s adlı oyuncuya teklif gönderildi.', u.ad, coalesce(nullif(h.ad_soyad, ''), h.kad)));$q$;
  yeni := $q$'mesaj', format('%s için %s adlı oyuncuya teklif gönderildi.%s', u.ad, coalesce(nullif(h.ad_soyad, ''), h.kad),
      case when cardinality(oyun.elci_dusecek(h.id)) > 0 then format(' Kabul ederse şunlar düşer: %s.', array_to_string(oyun.elci_dusecek(h.id), ', ')) else '' end));$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: teklif mesajı yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  -- Kabul: engel varsa dur; yoksa diğer görevler düşer, bağımsız başlar
  eski := $q$    if exists (select 1 from oyun.makamlar where user_id = p_user and bit is null) then
      raise exception 'Başka bir kamu görevin var; büyükelçi olmak için önce o görevden ayrılmalısın.';
    end if;
    insert into oyun.makamlar(tur, user_id, bakanlik, parti_id, kaynak, bas) values ('elci', p_user, u.kod, pr.parti_id, 'atama', t);$q$;
  yeni := $q$    if oyun.elci_aktif(p_user) then raise exception 'Zaten büyükelçisin; önce mevcut görevinden istifa etmelisin.'; end if;
    if oyun.elci_engel(p_user) is not null then raise exception 'Büyükelçiliği şu an kabul edemezsin: %.', oyun.elci_engel(p_user); end if;
    sonuc := to_jsonb(oyun.elci_bagimsiz_yap(p_user));
    insert into oyun.makamlar(tur, user_id, bakanlik, parti_id, kaynak, bas) values ('elci', p_user, u.kod, null, 'atama', t);
    if jsonb_array_length(sonuc) > 0 then
      perform oyun.bildir(p_user, format('%s Büyükelçisi oldun. Büyükelçi bağımsız ve tek görevlidir; şu görevlerin sona erdi: %s. Görevdeyken partiye üye olamaz, aday olamaz, başka görev alamazsın.',
        u.ad, (select string_agg(x.value, ', ') from jsonb_array_elements_text(sonuc) x)), t);
    end if;$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: kabul yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  eski := $q$'mesaj', format('%s Büyükelçisi olarak göreve başladın.', u.ad));$q$;
  yeni := $q$'mesaj', format('%s Büyükelçisi olarak göreve başladın.%s', u.ad,
      case when jsonb_array_length(sonuc) > 0 then format(' Sona eren görevlerin: %s.', (select string_agg(x.value, ', ') from jsonb_array_elements_text(sonuc) x)) else '' end));$q$;
  if position(eski in d) = 0 then raise exception 'dunya_islem2: kabul mesajı yama noktası yok'; end if;
  d := replace(d, eski, yeni);

  -- Haber/olay satırında partisi gösterilmez (bağımsız)
  d := replace(d, $q$perform oyun.olay('makam', format('%s, %s Büyükelçisi oldu.', pr.kad, u.ad), null, pr.parti_id, t);$q$,
                  $q$perform oyun.olay('makam', format('%s, %s Büyükelçisi oldu.', pr.kad, u.ad), null, null, t);$q$);
  execute d;
end $yama$;

-- Teklif kartında düşecek görevler (dunya_durum yaması)
do $yama$
declare d text; eski text;
begin
  d := pg_get_functiondef('public.dunya_durum()'::regprocedure);
  if position('elci_dusecek' in d) > 0 then return; end if;
  eski := $q$'teklif_eden', oyun.kad(tk.teklif_eden), 'zaman', tk.zaman)$q$;
  if position(eski in d) = 0 then raise exception 'dunya_durum: yama noktası yok'; end if;
  d := replace(d, eski, $q$'teklif_eden', oyun.kad(tk.teklif_eden), 'zaman', tk.zaman, 'dusecek', to_jsonb(oyun.elci_dusecek(p.id)), 'engel', oyun.elci_engel(p.id))$q$);
  execute d;
end $yama$;
