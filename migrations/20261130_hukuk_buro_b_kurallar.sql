-- Hukuk büroları · B: kural kapıları (hepsi anahtara bağlı; anahtarlar kapalıyken davranış aynıdır)
update oyun.hukuk_ayar set adli_yardim_haftalik = 50 where id = 1;   -- yayına kadar etkisiz; açılışta 3 yapılır

create or replace function oyun.avukat_buro_uyari(u uuid) returns text
language sql stable set search_path to '' as $$
  select case when not a.buro_zorunlu or a.buro_zorunlu_bas is null or oyun.avukat_aktif_buro(u) is not null then null
    when oyun.simdi() >= a.buro_zorunlu_bas then oyun.avukat_buro_engel(u)
    else format('Dikkat: %s tarihinden sonra yeni dava alabilmek için bir hukuk bürosuna bağlı olmalısın. Aşağıdaki "Hukuk bürosu işlemleri"nden kendi büronu aç (%s ₺) ya da bir büronun davetini kabul et. Süren davaların ve ruhsatın etkilenmez.',
      to_char(a.buro_zorunlu_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'), oyun.tl(a.buro_kurulus_ucret)) end
  from oyun.hukuk_ayar a where a.id = 1
$$;

create or replace function oyun.hukuk_buro_kural_json(u uuid) returns jsonb
language sql stable set search_path to '' as $$
  select jsonb_build_object('buro_zorunlu', a.buro_zorunlu, 'buro_zorunlu_bas', a.buro_zorunlu_bas, 'burom', oyun.avukat_aktif_buro(u),
    'yeni_dava_alabilir', oyun.avukat_buro_engel(u) is null, 'pay_acik', a.pay_acik, 'buro_pay_yuzde', a.buro_pay_yuzde,
    'kurulus_ucret', a.buro_kurulus_ucret, 'kurum_avukat_zorunlu', a.kurum_avukat_zorunlu, 'istinaf_avukat_zorunlu', a.istinaf_avukat_zorunlu,
    'avukat_bulma_saat', a.avukat_bulma_saat, 'danismanlik_acik', a.danismanlik_acik, 'kasa_otomatik_aktar', a.kasa_otomatik_aktar)
  from oyun.hukuk_ayar a where a.id = 1
$$;

-- Büro listesi: önbellekten, itibara göre sıralı. "sehir" metni eski uygulamada da itibarı gösterir; yeni ekran sehir_ad kullanır.
create or replace function oyun.hukuk_burolar_json() returns jsonb
language sql stable set search_path to '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'ad', b.ad, 'kurucu', oyun.kad(b.kurucu),
      'sehir', i.ad || case when it.buro_id is not null then format(' · İtibar %s · %s kazanılan / %s kaybedilen', round(it.puan), it.kazanilan, it.kaybedilen) else '' end,
      'sehir_ad', i.ad, 'uye_sayi', (select count(*) from oyun.hukuk_buro_uyeleri u where u.buro_id = b.id and u.durum = 'aktif'),
      'kurulus', b.acilis, 'itibar', coalesce(it.puan, 0), 'kazanilan', coalesce(it.kazanilan, 0), 'kaybedilen', coalesce(it.kaybedilen, 0),
      'tamamlanan', coalesce(it.tamamlanan, 0), 'danismanlik_aktif', coalesce(it.danismanlik_aktif, 0))
    order by coalesce(it.puan, 0) desc, b.id), '[]'::jsonb)
  from oyun.hukuk_burolari b join oyun.iller i on i.id = b.sehir left join oyun.hukuk_buro_itibar it on it.buro_id = b.id
  where b.aktif
$$;

create or replace function oyun.adli_yardim_varlik(u uuid) returns numeric
language sql stable set search_path to '' as $$
  select case when coalesce((select a.adli_yardim_banka_dahil from oyun.hukuk_ayar a where a.id = 1), false)
    then greatest(coalesce((select n.nakit from oyun.net_servet_kisi(u) n), 0), coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0))
    else coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0) end
$$;

create or replace function oyun.hukuk_zorunlu_temsilci(d oyun.adliye_davalar, p_taraf text) returns uuid
language sql stable set search_path to '' as $$
  select case when p_taraf = 'davaci' then d.davaci
    when d.davali_parti is not null then (select coalesce(pa.gb, pa.gb_vekil) from oyun.partiler pa where pa.id = d.davali_parti)
    when d.davali_kurum_tur = 'sirket' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select coalesce(s.yonetici, s.kurucu) from oyun.sirketler s where s.id = d.davali_kurum_id::bigint)
    when d.davali_kurum_tur = 'dernek' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select coalesce(x.baskan, x.kurucu) from oyun.dernekler x where x.id = d.davali_kurum_id::bigint)
    when d.davali_kurum_tur = 'gazete' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then (select g.sahip from oyun.oyuncu_gazeteleri g where g.id = d.davali_kurum_id::bigint)
  end
$$;

create or replace function oyun.hukuk_zorunlu_mesaj(d oyun.adliye_davalar, p_taraf text) returns text
language sql stable set search_path to '' as $$
  select format('Bu dosyada %s avukatla temsil edilmek zorunda; kurum adına doğrudan beyan verilemez. Dosyadaki avukat tekliflerinden birini kabul et ya da aynı dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini iste. %s tarihine kadar avukat tutulmazsa Baro kendiliğinden avukat görevlendirir; savunma süren buna göre uzatıldı, hak kaybın olmaz.',
    case when p_taraf = 'davaci' or d.davali_parti is not null then 'siyasi parti' else coalesce(d.davali_kurum_ad, 'kurum') end,
    to_char((d.acilis + make_interval(hours => a.avukat_bulma_saat)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
  from oyun.hukuk_ayar a where a.id = 1
$$;

-- Avukatlık ücretinin tahsili: varsayılan müvekkilin cüzdanı; "kurum" kaynağı seçilirse parti / şirket kasası (yetki sunucuda denetlenir)
create or replace function oyun.hukuk_ucret_tahsil(p_user uuid, d oyun.adliye_davalar, p_taraf text, p_tutar numeric, p_aciklama text, t timestamptz) returns void
language plpgsql set search_path to '' as $$
declare kaynak text := nullif(current_setting('oyun.ucret_kaynak', true), ''); v_parti bigint; k bigint; tutar numeric := round(p_tutar);
begin
  if tutar is null or tutar <= 0 then return; end if;
  if kaynak = 'kurum' then
    v_parti := case when p_taraf = 'davali' then d.davali_parti else d.davaci_parti end;
    if v_parti is not null then
      if not exists (select 1 from oyun.partiler pa where pa.id = v_parti and not pa.kapali and pa.gb = p_user) then
        raise exception 'Parti kasasından avukatlık ücretini yalnız genel başkan ödeyebilir.'; end if;
      update oyun.partiler set kasa = kasa - tutar where id = v_parti and kasa >= tutar;
      if not found then raise exception 'Parti kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (v_parti, t, -tutar, p_aciklama, 'hukuk');
      return;
    elsif p_taraf = 'davali' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then
      k := d.davali_kurum_id::bigint;
      if not oyun.sirket_yonetici_mi(k, p_user) then raise exception 'Şirket kasasından avukatlık ücretini yalnız şirket yöneticisi ödeyebilir.'; end if;
      update oyun.sirketler set kasa = kasa - tutar where id = k and kasa >= tutar;
      if not found then raise exception 'Şirket kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (k, t, -tutar, p_aciklama);
      return;
    else
      raise exception 'Bu dosyada ücret kurum kasasından ödenemez; cüzdanından ödeyebilirsin.';
    end if;
  end if;
  perform oyun.para_islem(p_user, -tutar, 'adliye', p_aciklama, t);
end $$;

-- Yeni dava: kurum tarafı avukat zorunluysa savunma süresine avukat bulma süresi eklenir, yetkiliye bildirilir
create or replace function oyun.tg_hukuk_zorunlu_once() returns trigger
language plpgsql set search_path to '' as $$
declare s integer;
begin
  begin
    if oyun.dava_taraf_zorunlu(new, 'davali') then
      select a.avukat_bulma_saat into s from oyun.hukuk_ayar a where a.id = 1;
      new.savunma_son := new.savunma_son + make_interval(hours => s);
      if new.karar_son is not null then new.karar_son := new.karar_son + make_interval(hours => s); end if;
    end if;
  exception when others then raise warning 'tg_hukuk_zorunlu_once: %', sqlerrm;
  end;
  return new;
end $$;
drop trigger if exists hukuk_zorunlu_once on oyun.adliye_davalar;
create trigger hukuk_zorunlu_once before insert on oyun.adliye_davalar for each row execute function oyun.tg_hukuk_zorunlu_once();

create or replace function oyun.tg_hukuk_zorunlu_sonra() returns trigger
language plpgsql set search_path to '' as $$
declare tr text; u uuid; t timestamptz := oyun.simdi();
begin
  begin
    foreach tr in array array['davali','davaci'] loop
      if oyun.dava_taraf_zorunlu(new, tr) then
        insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at) values (new.id, tr, 'ilk', t) on conflict do nothing;
        u := oyun.hukuk_zorunlu_temsilci(new, tr);
        if u is not null then perform oyun.bildir(u, 'Adliye #' || new.id || ': ' || oyun.hukuk_zorunlu_mesaj(new, tr), t); end if;
      end if;
    end loop;
  exception when others then raise warning 'tg_hukuk_zorunlu_sonra: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists hukuk_zorunlu_sonra on oyun.adliye_davalar;
create trigger hukuk_zorunlu_sonra after insert on oyun.adliye_davalar for each row execute function oyun.tg_hukuk_zorunlu_sonra();

-- Zamanlayıcı: zorunlu temsil (ilk derece otomatik baro talebi, istinafta süre uzatma), sözleşme bitişleri, kasa aktarımı
create or replace function oyun.hukuk_zorunlu_tick() returns void
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; d oyun.adliye_davalar; tr text; u uuid; t timestamptz := oyun.simdi(); b oyun.baro; alinan numeric; kayb text; r record; bas uuid;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  -- 1) İlk derece: süresinde avukat tutmayan kurum tarafı için Baro talebi (savunma hakkı düşmez)
  if a.kurum_avukat_zorunlu and a.kurum_zorunlu_bas is not null then
    for d in select x.* from oyun.adliye_davalar x where x.durum = 'acik' and x.acilis >= a.kurum_zorunlu_bas
               and x.acilis <= t - make_interval(hours => a.avukat_bulma_saat) order by x.id limit 50 loop
      foreach tr in array array['davali','davaci'] loop
        begin
          if oyun.dava_taraf_zorunlu(d, tr)
             and not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr and v.aktif)
             and not exists (select 1 from oyun.baro_adli_yardim y where y.dava_id = d.id and y.taraf = tr and (y.durum = 'bekliyor' or y.zorunlu))
             and not exists (select 1 from oyun.hukuk_zorunlu_izle z where z.dava_id = d.id and z.taraf = tr and z.asama = 'ilk' and z.talep_at is not null) then
            u := oyun.hukuk_zorunlu_temsilci(d, tr);
            if u is null or exists (select 1 from oyun.profiller q where q.id = u and q.yasakli) then continue; end if;
            select * into b from oyun.baro where id = 1;
            alinan := 0;
            if tr = 'davali' and d.davali_kurum_tur is not null then
              alinan := oyun.adliye_kurum_kes(d.davali_kurum_tur, d.davali_kurum_id, b.adli_yardim_ucret);
            elsif coalesce(case when tr = 'davali' then d.davali_parti else d.davaci_parti end, 0) > 0 then
              update oyun.partiler pa set kasa = pa.kasa - least(pa.kasa, b.adli_yardim_ucret)
               where pa.id = case when tr = 'davali' then d.davali_parti else d.davaci_parti end and pa.kasa > 0
               returning least(pa.kasa + least(pa.kasa, b.adli_yardim_ucret), b.adli_yardim_ucret) into alinan;
              alinan := coalesce(alinan, 0);
              if alinan > 0 then
                insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
                values (case when tr = 'davali' then d.davali_parti else d.davaci_parti end, t, -alinan, 'Adliye #' || d.id || ' zorunlu avukat: Baro görevlendirme ücreti', 'hukuk');
              end if;
            end if;
            if alinan > 0 then perform oyun.baro_kasa(alinan, 'zorunlu_temsil', format('Dava #%s zorunlu temsil ücreti (kurum kasasından)', d.id), u); end if;
            insert into oyun.baro_adli_yardim(dava_id, taraf, talep_eden, gerekce, ucretli, cmk, zorunlu)
            values (d.id, tr, u, 'Kurum davasında avukat zorunlu; süresinde avukat tutulmadığı için sistem görevlendirme talebi açtı.', false, false, true);
            insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at, talep_at) values (d.id, tr, 'ilk', t, t)
              on conflict (dava_id, taraf, asama) do update set talep_at = excluded.talep_at;
            perform oyun.bildir(u, format('Adliye #%s: avukat tutma süresi doldu. Savunma hakkı düşmesin diye Türkiye Barosu''ndan avukat görevlendirilmesi istendi%s. Görevlendirme yapılınca haber verilecek.', d.id,
              case when alinan > 0 then format('; %s ₺ Baro tarifesi kurum kasasından tahsil edildi', oyun.tl(alinan)) else '' end), t);
            bas := oyun.baro_baskan();
            if bas is not null then perform oyun.bildir(bas, format('Dava #%s için zorunlu temsil görevlendirme talebi geldi (kurum davası). 3 saat içinde Türkiye Barosu > Davalar bölümünden görevlendir; karar verilmezse sistem uygun avukatı atar.', d.id), t); end if;
          end if;
        exception when others then raise warning 'hukuk_zorunlu_tick ilk #%/%: %', d.id, tr, sqlerrm;
        end;
      end loop;
    end loop;
  end if;
  -- 2) İstinaf: avukatı olmayan kaybeden tarafa bir kez avukat bulma süresi eklenir ve yol gösterilir
  if a.istinaf_avukat_zorunlu and a.istinaf_zorunlu_bas is not null then
    for d in select x.* from oyun.adliye_davalar x where x.durum = 'karar' and not x.kesin and x.karar <> 'dusme' and x.acilis >= a.istinaf_zorunlu_bas
               and x.istinaf_son > t and not exists (select 1 from oyun.adliye_istinaf i where i.dava_id = x.id)
               and not exists (select 1 from oyun.hukuk_zorunlu_izle z where z.dava_id = x.id and z.asama = 'istinaf') order by x.id limit 50 loop
      begin
        kayb := case when d.karar = 'beraat' then 'davaci' else 'davali' end;
        insert into oyun.hukuk_zorunlu_izle(dava_id, taraf, asama, bildirim_at) values (d.id, kayb, 'istinaf', t) on conflict do nothing;
        if not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = kayb and v.aktif) then
          update oyun.adliye_davalar set istinaf_son = istinaf_son + make_interval(hours => a.avukat_bulma_saat) where id = d.id;
          u := oyun.hukuk_zorunlu_temsilci(d, kayb);
          if kayb = 'davali' and d.davali is not null then u := d.davali; end if;
          if u is not null then
            perform oyun.bildir(u, format('Adliye #%s: karara istinaf başvurusu yalnız avukatla yapılabilir. Avukat bulabilmen için istinaf süren %s tarihine kadar uzatıldı. Dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini isteyebilirsin (ödeme gücün yoksa ücretsizdir); görevlendirilen avukat başvuruyu senin adına yapar.', d.id,
              to_char((d.istinaf_son + make_interval(hours => a.avukat_bulma_saat)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), t);
          end if;
        end if;
      exception when others then raise warning 'hukuk_zorunlu_tick istinaf #%: %', d.id, sqlerrm;
      end;
    end loop;
  end if;
  -- 3) Danışmanlık: süresi dolan sözleşmeler ve 72 saat yanıtsız teklifler
  begin
    for r in update oyun.hukuk_danismanlik s set durum = 'bitti' where s.durum = 'aktif' and s.bit <= t returning s.id, s.buro_id, s.kurum_ad, s.karar_veren loop
      perform oyun.bildir((select kurucu from oyun.hukuk_burolari where id = r.buro_id), format('%s ile hukuk danışmanlığı sözleşmesi (#%s) süresini doldurdu ve tamamlandı.', r.kurum_ad, r.id), t);
      if r.karar_veren is not null then perform oyun.bildir(r.karar_veren, format('%s: hukuk danışmanlığı sözleşmesi (#%s) süresini doldurdu. Süren davalarda görevli avukatlar görevine devam eder.', r.kurum_ad, r.id), t); end if;
    end loop;
    update oyun.hukuk_danismanlik set durum = 'iptal' where durum = 'teklif' and olusturma < t - interval '72 hours';
    update oyun.hukuk_gorevlendirme set durum = 'iptal', karar_at = t where durum in ('avukat_bekliyor','muvekkil_bekliyor') and olusturma < t - interval '48 hours';
  exception when others then raise warning 'hukuk_zorunlu_tick danismanlik: %', sqlerrm;
  end;
end $$;

create or replace function oyun.hukuk_itibar_hesapla() returns integer
language plpgsql set search_path to '' as $$
declare a oyun.hukuk_ayar; n integer; t timestamptz := oyun.simdi(); r record;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  -- Büro kasasının sahibine kendiliğinden aktarımı (ayar açıksa)
  if a.kasa_otomatik_aktar then
    for r in select b.id, b.kurucu, b.kasa, b.ad from oyun.hukuk_burolari b where b.aktif and b.kasa > 0 loop
      begin
        perform oyun.buro_kasa_islem(r.id, -r.kasa, 'otomatik_aktarim', 'Büro kasası sahibine aktarıldı', r.kurucu);
        perform oyun.para_islem(r.kurucu, r.kasa, 'adliye', r.ad || ' büro kasası aktarımı', t);
      exception when others then raise warning 'hukuk kasa aktarim #%: %', r.id, sqlerrm;
      end;
    end loop;
  end if;
  with uygun as (
    select distinct on (v.buro_id, d.id) v.buro_id, d.id as dava_id,
      ((v.taraf = 'davaci' and d.karar not in ('beraat','dusme')) or (v.taraf = 'davali' and d.karar = 'beraat')) as kazandi,
      d.davaci, coalesce(d.davali::text, 'p' || d.davali_parti, 'k' || d.davali_kurum_tur || d.davali_kurum_id) as hedef
    from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
    where v.buro_id is not null and d.kesin and d.durum = 'karar' and d.karar <> 'dusme' and d.af_at is null
      and v.tarih <= d.karar_at and (v.iptal_at is null or v.iptal_at >= d.karar_at)
      and not (d.davali is not null and oyun.bagli_hesap_mi(d.davaci, d.davali))            -- danışıklı dava: iki taraf aynı cihaz
      and not oyun.bagli_hesap_mi(v.avukat_id, v.muvekkil)                                    -- yan hesap müvekkil
      and not exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = v.buro_id and y.avukat_id = v.muvekkil and y.durum = 'aktif')
      and not exists (select 1 from oyun.avukat_vekaletleri k where k.dava_id = d.id and k.taraf <> v.taraf and k.buro_id = v.buro_id)
    order by v.buro_id, d.id, v.id desc),
  sirali as (select u.*, row_number() over (partition by u.buro_id, u.davaci, u.hedef order by u.dava_id) as rn from uygun u),
  dava as (select s.buro_id, count(*) as tamam, count(*) filter (where s.kazandi) as kazan, count(*) filter (where not s.kazandi) as kayip
             from sirali s where s.rn <= 2 group by s.buro_id),
  ist as (select v.buro_id, count(distinct i.dava_id) as n from oyun.adliye_istinaf i
            join oyun.avukat_vekaletleri v on v.dava_id = i.dava_id and v.muvekkil = i.basvuran and v.buro_id is not null
                 and v.tarih <= i.bas and (v.iptal_at is null or v.iptal_at >= i.bas)
           where i.durum = 'bozuldu' group by v.buro_id),
  dan as (select s.buro_id, count(*) filter (where s.durum = 'bitti') as tamam, count(*) filter (where s.durum = 'aktif') as aktif
            from oyun.hukuk_danismanlik s group by s.buro_id),
  uye as (select y.buro_id, count(*) filter (where oyun.avukat_mi(y.avukat_id)) as aktif,
            (select count(*) from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y2 on y2.avukat_id = dd.avukat_id and y2.buro_id = y.buro_id and y2.durum = 'aktif'
              where dd.durum = 'karar' and dd.ceza in ('uyari','kinama') or (dd.durum = 'karar' and dd.ceza like 'isten_yasak%' and y2.buro_id = y.buro_id)) as disiplin_ham
            from oyun.hukuk_buro_uyeleri y where y.durum = 'aktif' group by y.buro_id),
  dis as (select y.buro_id, count(*) as n from oyun.baro_disiplin dd join oyun.hukuk_buro_uyeleri y on y.avukat_id = dd.avukat_id and y.durum = 'aktif'
           where dd.durum = 'karar' and (dd.ceza in ('uyari','kinama') or dd.ceza like 'isten_yasak%') and dd.karar_at >= y.tarih group by y.buro_id)
  insert into oyun.hukuk_buro_itibar as h (buro_id, puan, kazanilan, kaybedilen, tamamlanan, istinaf_basari, danismanlik_tamam, danismanlik_aktif, aktif_avukat, disiplin, hesap_at)
  select b.id,
    greatest(0, round(a.itibar_taban + a.itibar_kazanma * coalesce(dava.kazan, 0) - a.itibar_kaybetme * coalesce(dava.kayip, 0)
      + a.itibar_tamamlama * coalesce(dava.tamam, 0) + a.itibar_istinaf * coalesce(ist.n, 0) + a.itibar_danismanlik * coalesce(dan.tamam, 0)
      + a.itibar_avukat * least(coalesce(uye.aktif, 0), 10) - a.itibar_disiplin * coalesce(dis.n, 0), 1)),
    coalesce(dava.kazan, 0), coalesce(dava.kayip, 0), coalesce(dava.tamam, 0), coalesce(ist.n, 0), coalesce(dan.tamam, 0), coalesce(dan.aktif, 0),
    coalesce(uye.aktif, 0), coalesce(dis.n, 0), t
  from oyun.hukuk_burolari b left join dava on dava.buro_id = b.id left join ist on ist.buro_id = b.id left join dan on dan.buro_id = b.id
    left join uye on uye.buro_id = b.id left join dis on dis.buro_id = b.id
  where b.aktif
  on conflict (buro_id) do update set puan = excluded.puan, kazanilan = excluded.kazanilan, kaybedilen = excluded.kaybedilen, tamamlanan = excluded.tamamlanan,
    istinaf_basari = excluded.istinaf_basari, danismanlik_tamam = excluded.danismanlik_tamam, danismanlik_aktif = excluded.danismanlik_aktif,
    aktif_avukat = excluded.aktif_avukat, disiplin = excluded.disiplin, hesap_at = excluded.hesap_at;
  get diagnostics n = row_count;
  -- Bireysel avukat karnesi (aynı hile süzgeçleriyle)
  with uygun as (
    select distinct on (v.avukat_id, d.id) v.avukat_id, d.id as dava_id,
      ((v.taraf = 'davaci' and d.karar not in ('beraat','dusme')) or (v.taraf = 'davali' and d.karar = 'beraat')) as kazandi,
      d.davaci, coalesce(d.davali::text, 'p' || d.davali_parti, 'k' || d.davali_kurum_tur || d.davali_kurum_id) as hedef
    from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
    where d.kesin and d.durum = 'karar' and d.karar <> 'dusme' and d.af_at is null
      and v.tarih <= d.karar_at and (v.iptal_at is null or v.iptal_at >= d.karar_at)
      and not (d.davali is not null and oyun.bagli_hesap_mi(d.davaci, d.davali)) and not oyun.bagli_hesap_mi(v.avukat_id, v.muvekkil)
    order by v.avukat_id, d.id, v.id desc),
  sirali as (select u.*, row_number() over (partition by u.avukat_id, u.davaci, u.hedef order by u.dava_id) as rn from uygun u)
  insert into oyun.hukuk_avukat_karne as k (avukat_id, tamamlanan, kazanilan, puan, hesap_at)
  select s.avukat_id, count(*), count(*) filter (where s.kazandi),
    round(a.itibar_kazanma * count(*) filter (where s.kazandi) - a.itibar_kaybetme * count(*) filter (where not s.kazandi) + a.itibar_tamamlama * count(*), 1), t
  from sirali s where s.rn <= 2 group by s.avukat_id
  on conflict (avukat_id) do update set tamamlanan = excluded.tamamlanan, kazanilan = excluded.kazanilan, puan = excluded.puan, hesap_at = excluded.hesap_at;
  return n;
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values
  ('hukuk_zorunlu', 'select oyun.hukuk_zorunlu_tick()', 10, 6, 54, true),
  ('hukuk_itibar', 'select oyun.hukuk_itibar_hesapla()', 30, 17, 55, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, ofset_dk = excluded.ofset_dk, sira = excluded.sira;

insert into oyun.sirket_kasa_kaynak(fn, loglar, arti, eksi) values ('oyun.hukuk_ucret_tahsil', true, null, null), ('oyun.hukuk_kurum_ode', true, null, null)
on conflict (fn) do nothing;

-- ---------- mevcut işlevlere işaretli, tekrar çalıştırılabilir yamalar ----------
do $do$
begin
  perform oyun.fn_yama('public.avukat_teklif_ver(bigint,text,numeric,numeric,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;$q$,
    $q$if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;
 /* hukuk_buro */ engel:=oyun.avukat_buro_engel(p.id); if engel is not null then raise exception '%',engel; end if;$q$]);
  perform oyun.fn_yama('public.hukuk_is_teklif_ver(bigint,numeric,numeric,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if engel is not null then raise exception '%',engel; end if;$q$,
    $q$ if engel is not null then raise exception '%',engel; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(p.id) is not null then raise exception '%',oyun.avukat_buro_engel(p.id); end if;$q$]);
  perform oyun.fn_yama('public.avukat_teklif_karar(bigint,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;$q$,
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(t.avukat_id) is not null then raise exception 'Bu avukat şu anda bir hukuk bürosuna bağlı değil ve yeni dava alamıyor. Başka bir teklifi değerlendirebilir ya da Baro''dan avukat isteyebilirsin.'; end if;$q$,
    $q$perform oyun.para_islem(p.id,-t.tutar,'adliye','Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.hukuk_ucret_tahsil(p.id,d,t.taraf,t.tutar,'Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.para_islem(t.avukat_id,t.tutar,'adliye','Dava #'||d.id||' avukatlık ücreti',oyun.simdi());$q$,
    $q$perform oyun.avukat_ucret_dagit(t.avukat_id,t.tutar,d.id,'Dava #'||d.id||' avukatlık ücreti',oyun.simdi(),t.olusturma);$q$]);
  perform oyun.fn_yama('public.hukuk_is_teklif_karar(bigint,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;$q$,
    $q$if not oyun.avukat_mi(t.avukat_id) then raise exception 'Avukat şu anda mesleği icra edemiyor.'; end if;
 /* hukuk_buro */ if oyun.avukat_buro_engel(t.avukat_id) is not null then raise exception 'Bu avukat şu anda bir hukuk bürosuna bağlı değil ve yeni iş alamıyor. Başka bir teklifi değerlendirebilirsin.'; end if;$q$]);
  perform oyun.fn_yama('public.hukuk_is_sun(bigint,text,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$if h.emanet>0 then perform oyun.para_islem(p.id,h.emanet,'adliye','Hukuki iş #'||h.id||' avukatlık ücreti',oyun.simdi()); end if;$q$,
    $q$if h.emanet>0 then /* hukuk_buro */ perform oyun.avukat_ucret_dagit(p.id,h.emanet,yeni,'Hukuki iş #'||h.id||' avukatlık ücreti',oyun.simdi(),h.atama_at); end if;$q$]);
  perform oyun.fn_yama('oyun.tg_avukat_tazminat_prim()'::regprocedure, '/* hukuk_buro */', array[
    $q$al:=oyun.avukat_prim_aktar(v.muvekkil,v.avukat_id,tutar,new.id,oyun.simdi());$q$,
    $q$al:=oyun.avukat_prim_aktar2(v.muvekkil,v.avukat_id,tutar,new.id,oyun.simdi(),v.id); /* hukuk_buro */$q$]);
  perform oyun.fn_yama('public.avukat_prim_tahsil(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$al:=oyun.avukat_prim_aktar(k.muvekkil,k.avukat_id,k.prim-k.odenen,k.dava_id,oyun.simdi());$q$,
    $q$al:=oyun.avukat_prim_aktar2(k.muvekkil,k.avukat_id,k.prim-k.odenen,k.dava_id,oyun.simdi(),k.vekalet_id); /* hukuk_buro */$q$]);
  perform oyun.fn_yama('public.avukat_buro_ac(text,smallint)'::regprocedure, '/* hukuk_buro */', array[
    $q$perform oyun.para_islem(p.id,-250000,'adliye','Hukuk burosu kurulus gideri',oyun.simdi());$q$,
    $q$perform oyun.para_islem(p.id,-(select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),'adliye','Hukuk burosu kurulus gideri',oyun.simdi()); /* hukuk_buro */$q$]);
  perform oyun.fn_yama('public.kurulus_canli_kurallar()'::regprocedure, '/* hukuk_buro */', array[
    $q$'hukuk_buro_ucret', 250000,$q$,
    $q$'hukuk_buro_ucret', /* hukuk_buro */ (select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),$q$]);
  perform oyun.fn_yama('oyun.baro_gorevlendir(bigint,uuid,uuid,text,boolean)'::regprocedure, '/* hukuk_buro */', array[
    $q$ insert into oyun.avukat_vekaletleri(teklif_id,dava_id,avukat_id,muvekkil,taraf,ucret,prim_orani)$q$,
    $q$ perform set_config('oyun.vekalet_kaynak','baro',true); /* hukuk_buro */
 insert into oyun.avukat_vekaletleri(teklif_id,dava_id,avukat_id,muvekkil,taraf,ucret,prim_orani)$q$,
    $q$ update oyun.avukat_teklifleri set durum='iptal' where dava_id=d.id and taraf=y.taraf and id<>tid and durum='bekliyor';$q$,
    $q$ perform set_config('oyun.vekalet_kaynak','',true);
 update oyun.avukat_teklifleri set durum='iptal' where dava_id=d.id and taraf=y.taraf and id<>tid and durum='bekliyor';$q$]);
  perform oyun.fn_yama('public.adliye_beyan_ver(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if char_length(trim(coalesce(p_metin,''))) not between 10 and 6000 then raise exception 'Beyan 10-6000 karakter olmalı.'; end if;$q$,
    $q$ /* hukuk_buro */ if v_rol in ('davali','davaci') and oyun.dava_taraf_zorunlu(d,v_rol) then raise exception '%',oyun.hukuk_zorunlu_mesaj(d,v_rol); end if;
 if char_length(trim(coalesce(p_metin,''))) not between 10 and 6000 then raise exception 'Beyan 10-6000 karakter olmalı.'; end if;$q$]);
  perform oyun.fn_yama('public.adliye_istinaf(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ if d.id is null or d.durum<>'karar' or d.kesin or d.karar='dusme' then raise exception 'Bu karar istinafa açık değil.'; end if;$q$,
    $q$ if d.id is null or d.durum<>'karar' or d.kesin or d.karar='dusme' then raise exception 'Bu karar istinafa açık değil.'; end if;
 /* hukuk_buro */ if not vekil and not oyun.dava_muvekkil_mi(d,case when d.karar='beraat' then 'davaci' else 'davali' end,p.id)
   and exists(select 1 from oyun.avukat_vekaletleri vv where vv.dava_id=d.id and vv.avukat_id=p.id and vv.aktif and vv.taraf=case when d.karar='beraat' then 'davaci' else 'davali' end)
 then return public.avukat_istinaf(p_dava,p_gerekce); end if;$q$,
    $q$ if not oyun.dava_muvekkil_mi(d,kayb,p.id) then raise exception 'İstinafa yalnız kararı kaybeden taraf ya da avukatı başvurabilir.'; end if;$q$,
    $q$ if not oyun.dava_muvekkil_mi(d,kayb,p.id) then raise exception 'İstinafa yalnız kararı kaybeden taraf ya da avukatı başvurabilir.'; end if;
 if not vekil and oyun.dava_istinaf_zorunlu(d) then raise exception 'İstinaf başvurusunu avukat yapar: bu kararda istinafa yalnız kaybeden tarafın avukatı başvurabilir. Avukatın varsa dosyadan o başvurur; yoksa dosyadaki Türkiye Barosu kartından avukat görevlendirilmesini iste (ödeme gücün yoksa ücretsizdir). Avukat bulabilmen için istinaf süren uzatılır; son gün dosyada yazar.'; end if;$q$]);
  perform oyun.fn_yama('public.adliye_dava_ek(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$'istinaf_hakkim', d.durum = 'karar' and not d.kesin and i.dava_id is null and oyun.simdi() < d.istinaf_son and ($q$,
    $q$'istinaf_zorunlu', oyun.dava_istinaf_zorunlu(d), /* hukuk_buro */
    'istinaf_hakkim', d.durum = 'karar' and not d.kesin and i.dava_id is null and oyun.simdi() < d.istinaf_son
      and (not oyun.dava_istinaf_zorunlu(d) or exists (select 1 from oyun.avukat_vekaletleri vv where vv.dava_id = d.id and vv.avukat_id = p.id and vv.aktif and vv.taraf = case when d.karar = 'beraat' then 'davaci' else 'davali' end))
      and (exists (select 1 from oyun.avukat_vekaletleri vv where vv.dava_id = d.id and vv.avukat_id = p.id and vv.aktif and vv.taraf = case when d.karar = 'beraat' then 'davaci' else 'davali' end and d.karar <> 'dusme') or $q$]);
  perform oyun.fn_yama('public.baro_dava_bilgi(bigint)'::regprocedure, '/* hukuk_buro */', array[
    $q$'istinaf_acik',ist,'kaybeden',kayb,'istinaf_son',d.istinaf_son,$q$,
    $q$'istinaf_acik',ist and not (oyun.dava_istinaf_zorunlu(d) and mtr is not null and mtr is not distinct from kayb), /* hukuk_buro */
  'istinaf_zorunlu',oyun.dava_istinaf_zorunlu(d),'taraf_zorunlu',case when mtr is not null then oyun.dava_taraf_zorunlu(d,mtr) else false end,
  'kaybeden',kayb,'istinaf_son',d.istinaf_son,$q$,
    $q$coalesce(para,0)>=b.adli_yardim_sinir$q$,
    $q$oyun.adli_yardim_varlik(p.id)>=b.adli_yardim_sinir$q$]);
  perform oyun.fn_yama('public.baro_adli_yardim_iste(bigint,text)'::regprocedure, '/* hukuk_buro */', array[
    $q$ v_ucretli:=not v_cmk and (not kisi or coalesce(para,0)>=b.adli_yardim_sinir);$q$,
    $q$ v_ucretli:=not v_cmk and (not kisi or oyun.adli_yardim_varlik(p.id)>=b.adli_yardim_sinir);
 /* hukuk_buro */ if not v_ucretli and not v_cmk and (select count(*) from oyun.baro_adli_yardim yy where yy.talep_eden=p.id and not yy.ucretli and not yy.cmk and not yy.zorunlu and yy.zaman>t-interval '7 days')
      >=(select ha.adli_yardim_haftalik from oyun.hukuk_ayar ha where ha.id=1) then
  raise exception 'Ücretsiz adli yardım hakkını bu hafta doldurdun (7 günde en çok % talep). Dosyadaki avukat tekliflerini değerlendirebilirsin.',(select ha.adli_yardim_haftalik from oyun.hukuk_ayar ha where ha.id=1);
 end if;$q$]);
  perform oyun.fn_yama('public.avukat_durum()'::regprocedure, '/* hukuk_buro */', array[
    $q$'engel',case when oyun.avukat_ruhsatli(p.id) then oyun.avukat_engel(p.id) end,$q$,
    $q$'engel',case when oyun.avukat_ruhsatli(p.id) then coalesce(oyun.avukat_engel(p.id),oyun.avukat_buro_uyari(p.id)) end, /* hukuk_buro */
  'buro_kural',oyun.hukuk_buro_kural_json(p.id),$q$,
    $q$'burolar',(select coalesce(jsonb_agg(jsonb_build_object('id',b.id,'ad',b.ad,'kurucu',oyun.kad(b.kurucu),'sehir',i.ad,'uye_sayi',(select count(*) from oyun.hukuk_buro_uyeleri u where u.buro_id=b.id and u.durum='aktif')) order by b.id desc),'[]'::jsonb) from oyun.hukuk_burolari b join oyun.iller i on i.id=b.sehir where b.aktif),$q$,
    $q$'burolar',oyun.hukuk_burolar_json(),$q$,
    $q$'benim_burom',(select jsonb_build_object('id',b.id,'ad',b.ad) from oyun.hukuk_burolari b where b.kurucu=p.id and b.aktif limit 1),$q$,
    $q$'benim_burom',(select jsonb_build_object('id',b.id,'ad',b.ad||case when b.kasa>0 then ' · Kasa: '||oyun.tl(b.kasa)||' ₺' else '' end,'ad_sade',b.ad,'kasa',b.kasa) from oyun.hukuk_burolari b where b.kurucu=p.id and b.aktif limit 1),
  'bagli_burom',(select jsonb_build_object('id',b.id,'ad',b.ad,'sahibi',b.kurucu=p.id) from oyun.hukuk_burolari b where b.id=oyun.avukat_aktif_buro(p.id)),$q$]);
end $do$;

select oyun.hukuk_itibar_hesapla();
