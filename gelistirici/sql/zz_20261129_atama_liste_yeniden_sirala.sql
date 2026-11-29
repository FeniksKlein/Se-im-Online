-- 29.11.2026 — Liste tamamlama döneminde GB atamalı partilerde tüm listenin yeniden sıralanması
-- Hata (EÖP İstanbul): Genel Başkan liste tamamlamayla eklediği üyeyi 3. sıraya çekip kaydediyor, tekrar bakınca yine 11. sırada.
-- Kök neden: atama döneminde GB'nin dizdiği sıralar (sira, tamamlama=false) ön seçim sonucu gibi kilitleniyordu;
--   _liste_tamamla_ata bu kişileri atlayıp eklenenleri her zaman kilitli sıraların arkasına (max(sira)+n) koyuyordu.
-- Kural: Adaylarını GB ataması ile belirleyen partide (yöntem 'atama') listenin tamamı zaten GB'nin kararıdır;
--   liste tamamlama döneminde (genel seçim oylaması başlayana kadar) GB / GB vekili / seçim-teşkilat yetkili GBY
--   listedeki herkesin sırasını değiştirebilir ve boş sıralara üye ekleyebilir.
--   Atamayla kesinleşmiş adaylar listeden çıkarılamaz (yalnız kendisi adaylıktan çekilebilir); sırası değişene bildirim gider.
--   Ön seçimli partilerde (yöntem 'onsecim') ön seçimle kesinleşen sıralar eskisi gibi kilitli kalır.
-- Mağaza güncellemesi gerekmez: eski ve yeni istemci aynı RPC'yi (parti_aday_ata / parti_aday_il) kullanıyor.

create or replace function oyun._liste_tamamla_il(p_il integer)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; s oyun.secimler; il oyun.iller;
  son timestamptz; lim int; dolu int; kilitli int; serbest boolean;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  select * into pa from oyun.partiler where id = p.parti_id;
  if not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Liste tamamlamayı yalnız Genel Başkan ya da seçim veya teşkilat yetkili Genel Başkan Yardımcısı yapabilir.'; end if;
  select * into il from oyun.iller where id = p_il;
  if il.id is null then raise exception 'İl bulunamadı.'; end if;
  s := oyun.mv_tamamlama_secim(il.id, t);
  if s.id is null then raise exception 'Şu anda liste tamamlama dönemi değil.'; end if;
  son := oyun.mv_tamamlama_son(s);
  lim := coalesce(il.mv_secim, il.mv);
  serbest := oyun.parti_yontem(pa.id, 'mv') = 'atama';
  select count(*) filter (where sira is not null), count(*) filter (where sira is not null and not tamamlama)
    into dolu, kilitli from oyun.adaylar where secim_id = s.id and parti_id = pa.id and il_id = il.id;
  if serbest then kilitli := 0; end if;
  return jsonb_build_object(
    'il_id', il.id, 'il_ad', il.ad, 'kontenjan', lim, 'tur', 'mv',
    'yontem', 'atama', 'gercek_yontem', oyun.parti_yontem(pa.id, 'mv'),
    'tamamlama', true, 'sirala_serbest', serbest, 'kilitli_sayi', kilitli, 'dolu', dolu, 'bos', greatest(lim - dolu, 0),
    'dis_il_serbest', true,
    'aciklama', case when serbest then
        format('Liste tamamlama: %s listesinde %s sıra dolu, %s boş. Partin adaylarını Genel Başkan atamasıyla belirlediği için listedeki herkesin sırasını ↑ ↓ ile değiştirebilir, boş sıralara üye ekleyebilirsin. Atamayla kesinleşen adaylar listeden çıkarılamaz. Son: %s.',
               il.ad, dolu, greatest(lim - dolu, 0), oyun.tr_tarih_saat(son))
      else
        format('Ön seçim/aday belirleme sonrası liste tamamlama: %s listesinde %s sıra dolu, %s boş. Ön seçimle kesinleşen sıralar değiştirilemez; boş sıralara parti üyeleri eklenir. Son: %s.',
               il.ad, dolu, greatest(lim - dolu, 0), oyun.tr_tarih_saat(son)) end,
    'secim', jsonb_build_object('id', s.id, 'basvuru_bit', son, 'oy_bas', son, 'oy_bit', son, 'son', son, 'tamamlama', true),
    'uyeler', coalesce((
      select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'gb', pr.id = pa.gb,
        'basvurdu', a.id is not null and a.sira is not null and not a.tamamlama,
        'kilitli', not serbest and a.id is not null and a.sira is not null and not a.tamamlama,
        'kesin', a.id is not null and a.sira is not null and not a.tamamlama,
        'tamamlama', coalesce(a.tamamlama, false) or (serbest and a.sira is not null),
        'atama_sira', a.sira, 'oy', a.oy,
        'dis_il', pr.il_id is distinct from il.id, 'yasadigi_il', (select ad from oyun.iller where id = pr.il_id),
        'engel', case when a.sira is not null then null
                      else coalesce(oyun.tamamlama_engeli(pr.id), oyun.uyari(pr, t),
                        (select 'zaten ' || i2.ad || ' listesinde' from oyun.adaylar b join oyun.iller i2 on i2.id = b.il_id
                          where b.secim_id = s.id and b.user_id = pr.id and b.il_id <> il.id and b.sira is not null limit 1)) end)
        order by a.sira nulls last, pr.kad)
      from oyun.profiller pr
      left join oyun.adaylar a on a.secim_id = s.id and a.user_id = pr.id and a.il_id = il.id and a.parti_id = pa.id
      where pr.parti_id = pa.id and not pr.yasakli
        and (pr.il_id = il.id or a.id is not null)), '[]'::jsonb));
end $$;

create or replace function oyun._liste_tamamla_ata(p_il integer, p_kadlar text[])
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; s oyun.secimler; il oyun.iller;
  son timestamptz; lim int; kilitli int; maxs int; nick text; h oyun.profiller; mevcut oyun.adaylar; secilen uuid[] := '{}';
  e text; diger text; i int; eski oyun.adaylar; unvan text; yeni int := 0;
  serbest boolean; sirali uuid[] := '{}'; k oyun.adaylar; pos int; tasinan int := 0;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  select * into pa from oyun.partiler where id = p.parti_id for update;
  if pa.id is null or pa.kapali then raise exception 'Bir partiye üye değilsin.'; end if;
  if not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Liste tamamlamayı yalnız Genel Başkan ya da seçim veya teşkilat yetkili Genel Başkan Yardımcısı yapabilir.'; end if;
  if pa.kurulus_bit is not null then raise exception 'Partin henüz kuruluş aşamasında.'; end if;
  select * into il from oyun.iller where id = p_il;
  if il.id is null then raise exception 'İl bulunamadı.'; end if;
  s := oyun.mv_tamamlama_secim(il.id, t);
  if s.id is null then raise exception 'Şu anda liste tamamlama dönemi değil.'; end if;
  son := oyun.mv_tamamlama_son(s);
  lim := coalesce(il.mv_secim, il.mv);
  serbest := oyun.parti_yontem(pa.id, 'mv') = 'atama';
  unvan := case when pa.gb = p.id then 'Genel Başkan' when pa.gb_vekil = p.id then 'Genel Başkan Vekili' else 'Genel Başkan Yardımcısı' end;
  select count(*), coalesce(max(sira), 0) into kilitli, maxs
    from oyun.adaylar where secim_id = s.id and parti_id = pa.id and il_id = il.id and sira is not null and not tamamlama;

  foreach nick in array coalesce(p_kadlar, '{}') loop
    nick := btrim(nick);
    continue when nick = '';
    select * into h from oyun.profiller where lower(kad) = lower(nick);
    if h.id is null or h.yasakli then raise exception 'Oyuncu bulunamadı: %', nick; end if;
    if h.parti_id is distinct from pa.id then raise exception '% partinin üyesi değil.', h.kad; end if;
    if h.id = any(sirali) then raise exception '% listede iki kez yazılmış.', h.kad; end if;
    select * into mevcut from oyun.adaylar where secim_id = s.id and user_id = h.id;
    if mevcut.id is not null and mevcut.parti_id is distinct from pa.id then
      raise exception '% bu seçimde başka bir listede.', h.kad; end if;
    if mevcut.id is not null and mevcut.il_id = il.id and mevcut.sira is not null and not mevcut.tamamlama then
      -- kesinleşmiş sıra: atamalı partide yeri değiştirilebilir, ön seçimli partide dokunulmaz
      if serbest then sirali := sirali || h.id; end if;
      continue;
    end if;
    if mevcut.id is not null and mevcut.il_id <> il.id and mevcut.sira is not null then
      select ad into diger from oyun.iller where id = mevcut.il_id;
      raise exception '% zaten % listesinde (%. sıra). Bir kişi yalnız bir ilden aday olabilir.', h.kad, diger, mevcut.sira; end if;
    if exists (select 1 from oyun.adaylar b join oyun.secimler m on m.id = b.secim_id
               where b.user_id = h.id and m.donem = s.donem and m.tur in ('mv','cb','cb_on','cb2')) then
      raise exception '% bu dönemde bağımsız ya da Cumhurbaşkanlığı adayı/aday adayı; milletvekili listesine eklenemez.', h.kad; end if;
    if h.id = any(secilen) then raise exception '% listede iki kez yazılmış.', h.kad; end if;
    if not (mevcut.id is not null and mevcut.tamamlama and mevcut.il_id = il.id) then
      e := oyun.tamamlama_engeli(h.id);
      if e is not null then
        raise exception '% şu an % olarak görev yapıyor; adaylık bu görevi sona erdireceği için liste tamamlamayla eklenemez.', h.kad, e; end if;
      e := oyun.uyari(h, t);
      if e is not null then raise exception '%: %', h.kad, e; end if;
    end if;
    secilen := secilen || h.id;
    sirali := sirali || h.id;
  end loop;

  if serbest then
    -- gönderilmeyen kesinleşmiş adaylar: partide olan çıkarılamaz; partiden ayrılmış/yasaklı olan eski yerinde korunur
    for k in select * from oyun.adaylar
              where secim_id = s.id and parti_id = pa.id and il_id = il.id and sira is not null and not tamamlama
                and not (user_id = any(sirali)) order by sira loop
      select * into h from oyun.profiller where id = k.user_id;
      if h.parti_id = pa.id and not h.yasakli then
        raise exception '% atamayla kesinleşmiş aday; listeden çıkarılamaz, yalnız sırası değiştirilebilir (isterse kendisi adaylıktan çekilebilir).', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad); end if;
      pos := least(k.sira, cardinality(sirali) + 1);
      sirali := sirali[1:pos-1] || k.user_id || sirali[pos:];
    end loop;
    if cardinality(sirali) > lim then
      raise exception '% kontenjanı %; listede % kişi var. En çok % kişi olabilir.', il.ad, lim, cardinality(sirali), lim; end if;
  elsif kilitli + cardinality(secilen) > lim then
    raise exception '% listesinde % sıra kesinleşmiş; kontenjan %. En çok % kişi ekleyebilirsin.', il.ad, kilitli, lim, greatest(lim - kilitli, 0);
  end if;

  for eski in delete from oyun.adaylar
     where secim_id = s.id and parti_id = pa.id and il_id = il.id and tamamlama and not (user_id = any(secilen)) returning * loop
    perform oyun.bildir(eski.user_id, format('%s milletvekili aday listesinden (liste tamamlaması) çıkarıldın.', il.ad), t);
  end loop;

  if serbest then
    for i in 1 .. coalesce(cardinality(sirali), 0) loop
      select * into mevcut from oyun.adaylar where secim_id = s.id and user_id = sirali[i];
      if mevcut.id is not null and mevcut.il_id = il.id and mevcut.sira is not null and not mevcut.tamamlama then
        if mevcut.sira is distinct from i then
          update oyun.adaylar set sira = i, atama_sira = case when atama_sira is not null then i end where id = mevcut.id;
          tasinan := tasinan + 1;
          perform oyun.bildir(sirali[i], format('%s %s milletvekili aday listesindeki sıranı %s. sıradan %s. sıraya aldı.', unvan, il.ad, mevcut.sira, i), t);
        end if;
      elsif mevcut.id is not null then
        update oyun.adaylar set il_id = il.id, sira = i, tamamlama = true, atama_ekleme = true where id = mevcut.id;
        if not (mevcut.tamamlama and mevcut.il_id = il.id) then yeni := yeni + 1;
          perform oyun.bildir(sirali[i], format('%s seni liste tamamlamasıyla %s milletvekili aday listesine %s. sıradan ekledi. İstemiyorsan genel seçim oylaması başlayana kadar (%s) adaylıktan çekilebilirsin.',
            unvan, il.ad, i, oyun.tr_tarih_saat(son)), t);
        elsif mevcut.sira is distinct from i then
          tasinan := tasinan + 1;
          perform oyun.bildir(sirali[i], format('%s %s milletvekili aday listesindeki sıranı %s. sıradan %s. sıraya aldı.', unvan, il.ad, mevcut.sira, i), t);
        end if;
      else
        insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, sira, atama_ekleme, tamamlama)
        values (s.id, sirali[i], pa.id, il.id, t, i, true, true);
        yeni := yeni + 1;
        perform oyun.bildir(sirali[i], format('%s seni liste tamamlamasıyla %s milletvekili aday listesine %s. sıradan ekledi. İstemiyorsan genel seçim oylaması başlayana kadar (%s) adaylıktan çekilebilirsin.',
          unvan, il.ad, i, oyun.tr_tarih_saat(son)), t);
      end if;
    end loop;
  else
    for i in 1 .. coalesce(cardinality(secilen), 0) loop
      select * into mevcut from oyun.adaylar where secim_id = s.id and user_id = secilen[i];
      if mevcut.id is not null then
        update oyun.adaylar set il_id = il.id, sira = maxs + i, tamamlama = true, atama_ekleme = true where id = mevcut.id;
        if not (mevcut.tamamlama and mevcut.il_id = il.id) then yeni := yeni + 1;
          perform oyun.bildir(secilen[i], format('%s seni liste tamamlamasıyla %s milletvekili aday listesine %s. sıradan ekledi. İstemiyorsan genel seçim oylaması başlayana kadar (%s) adaylıktan çekilebilirsin.',
            unvan, il.ad, maxs + i, oyun.tr_tarih_saat(son)), t);
        end if;
      else
        insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, sira, atama_ekleme, tamamlama)
        values (s.id, secilen[i], pa.id, il.id, t, maxs + i, true, true);
        yeni := yeni + 1;
        perform oyun.bildir(secilen[i], format('%s seni liste tamamlamasıyla %s milletvekili aday listesine %s. sıradan ekledi. İstemiyorsan genel seçim oylaması başlayana kadar (%s) adaylıktan çekilebilirsin.',
          unvan, il.ad, maxs + i, oyun.tr_tarih_saat(son)), t);
      end if;
    end loop;
  end if;

  if yeni > 0 then
    perform oyun.olay('secim', format('%s, %s milletvekili listesindeki boş sıraları tamamladı (%s yeni aday).', pa.kisa, il.ad, yeni), il.id, pa.id, t);
  end if;
  if pa.gb is distinct from p.id and pa.gb_vekil is distinct from p.id and (yeni > 0 or tasinan > 0 or cardinality(secilen) > 0) then
    perform oyun.parti_yetki_log(pa.id, p.id, 'secim', 'liste_tamamlama', null,
      format('%s listesi düzenlendi: %s yeni, %s sıra değişikliği', il.ad, yeni, tasinan));
    if pa.gb is not null then
      perform oyun.bildir(pa.gb, format('%s %s milletvekili listesini düzenledi (%s yeni aday, %s sıra değişikliği).', p.kad, il.ad, yeni, tasinan), t);
    end if;
  end if;
  return oyun._liste_tamamla_il(p_il);
end $$;
