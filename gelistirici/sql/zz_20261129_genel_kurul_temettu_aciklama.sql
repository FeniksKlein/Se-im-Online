-- 2026-11-29: Genel kurul temettüsü — dağıtılabilir tutar ve açık sonuç mesajları (canlıya uygulandı:
-- migration genel_kurul_temettu_dagitilabilir_aciklama)
-- Sorun: CK OTO'da "20.000 ₺ temettü" önergesi kabul edildi ama "0 ₺ dağıtıldı" yazdı. Sebep hata değil:
-- kasa (127.335 ₺) = yatırım kredisi borcu (127.335 ₺), dağıtılabilir kâr 0. Mesaj yanıltıcıydı.
-- * public.genel_kurul_ac: temettü tavanı = min(kasa × %90, kasa − yatırım kredisi borcu); <1.000 ₺ ise önerge açılmaz,
--   hata mesajında kasa / borç / dağıtılabilir tutar yazar.
-- * oyun.genel_kurul_kapat: 0 ₺ ise "temettü dağıtılamadı" + sebep; kısmi ise istenen/kalan tutar açıklanır.
-- Parametreler aynı; mağazadaki uygulama değişmeden çalışır. Oyuncu verisine dokunulmaz.

create or replace function public.genel_kurul_ac(p_sirket bigint, p_tur text, p_veri jsonb default '{}'::jsonb)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; benim numeric; v_id bigint; baslik text; hedef uuid; t timestamptz := oyun.simdi(); x record; sonuc text;
  v_borc numeric; v_dagit numeric;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  if s.id is null or not s.aktif then raise exception 'Şirket bulunamadı.'; end if;
  select pay into benim from oyun.sirket_ortaklari where sirket_id = s.id and user_id = p.id;
  if coalesce(benim, 0) < 5 and not oyun.sirket_yonetici_mi(s.id, p.id) then
    raise exception 'Genel kurula önerge vermek için en az %%5 pay sahibi ya da şirketin yöneticisi olmalısın.';
  end if;
  if exists (select 1 from oyun.genel_kurul where sirket_id = s.id and tur = p_tur and durum = 'acik') then
    raise exception 'Bu konuda açık bir önerge zaten var.';
  end if;
  if p_tur = 'temettu' then
    v_borc := coalesce(oyun.yatirim_kredisi_borc(s.id), 0);
    v_dagit := floor(least(s.kasa * 0.9, greatest(0, s.kasa - v_borc)));
    if v_dagit < 1000 then
      raise exception 'Şu an temettü dağıtılamaz. Kasa: % ₺ · Yatırım kredisi borcu: % ₺ · Dağıtılabilir: % ₺. Temettü yalnız kredi borcu düşüldükten sonra kalan paradan dağıtılabilir.',
        oyun.tl(s.kasa), oyun.tl(v_borc), oyun.tl(v_dagit);
    end if;
    if coalesce((p_veri->>'tutar')::numeric, 0) < 1000 or (p_veri->>'tutar')::numeric > v_dagit then
      raise exception 'Temettü en az 1.000 ₺, en fazla % ₺ olabilir. (Kasa: % ₺ · Yatırım kredisi borcu: % ₺ — kasanın en fazla %%90''ı ve borç düşüldükten sonra kalan tutar dağıtılabilir.)',
        oyun.tl(v_dagit), oyun.tl(s.kasa), oyun.tl(v_borc);
    end if;
    baslik := format('%s ₺ temettü dağıtılması', oyun.tl((p_veri->>'tutar')::numeric));
  elsif p_tur = 'yonetici' then
    select id into hedef from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_veri->>'kad', '')));
    if hedef is null then raise exception 'Bu kullanıcı adında oyuncu bulunamadı.'; end if;
    p_veri := jsonb_build_object('user', hedef, 'kad', oyun.kad(hedef));
    baslik := format('%s yönetici (CEO) olarak atansın', oyun.kad(hedef));
  elsif p_tur = 'ad' then
    if char_length(btrim(coalesce(p_veri->>'ad', ''))) not between 3 and 50 then raise exception 'Şirket adı 3-50 karakter olmalı.'; end if;
    if oyun.yasakli_marka(p_veri->>'ad') is not null then raise exception 'Gerçek bir şirketin ya da markanın adı kullanılamaz.'; end if;
    p_veri := jsonb_build_object('ad', btrim(p_veri->>'ad'));
    baslik := format('Şirketin adı "%s" olsun', p_veri->>'ad');
  elsif p_tur = 'tasfiye' then
    p_veri := '{}'::jsonb;
    baslik := 'Şirket tasfiye edilsin, kasa ortaklara dağıtılsın';
  else raise exception 'Geçersiz önerge türü.'; end if;

  insert into oyun.genel_kurul(sirket_id, tur, baslik, veri, acan, bas, bit)
  values (s.id, p_tur, baslik, p_veri, p.id, t, t + interval '24 hours') returning id into v_id;
  if coalesce(benim, 0) > 0 then
    insert into oyun.genel_kurul_oy(kurul_id, user_id, oy, pay) values (v_id, p.id, true, benim);
  end if;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = s.id and user_id <> p.id loop
    perform oyun.bildir(x.user_id, format('%s genel kuruluna önerge geldi: "%s" (%s). 24 saat içinde oy ver.', s.ad, baslik, p.kad), t);
  end loop;
  sonuc := oyun.genel_kurul_kapat(v_id);
  return jsonb_build_object('id', v_id, 'durum', coalesce(sonuc, 'acik'));
end $function$;

create or replace function oyun.genel_kurul_kapat(p_id bigint, p_zorla boolean default false)
 returns text
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare k oyun.genel_kurul; s oyun.sirketler; esik numeric; karar text; t timestamptz := oyun.simdi();
  x record; stopaj numeric; brut numeric; u uuid; v_ad text; v_borc numeric; v_istenen numeric;
begin
  perform oyun.genel_kurul_say(p_id);
  select * into k from oyun.genel_kurul where id = p_id for update;
  if k.id is null or k.durum <> 'acik' then return null; end if;
  esik := case when k.tur = 'tasfiye' then 75 else 50 end;
  if k.evet > esik or (k.tur = 'tasfiye' and k.evet >= esik) then karar := 'kabul';
  elsif k.hayir >= 100 - esik then karar := 'ret';
  elsif p_zorla or k.bit <= t then
    karar := case when k.katilim >= 25 and k.evet > k.hayir and (k.tur <> 'tasfiye' or k.evet >= 75 * k.katilim / 100) then 'kabul' else 'ret' end;
  else return null; end if;

  select * into s from oyun.sirketler where id = k.sirket_id for update;
  if karar = 'kabul' and s.aktif then
    if k.tur = 'temettu' then
      v_borc := coalesce(oyun.yatirim_kredisi_borc(s.id), 0);
      v_istenen := (k.veri->>'tutar')::numeric;
      brut := least(v_istenen, greatest(0, s.kasa - v_borc));
      if brut > 0 then
        update oyun.sirketler set kasa = kasa - brut where id = s.id;
        stopaj := oyun.eko_vergi_tahsil(s.id, 'dagitim', brut, 'genel_kurul_temettu', k.id);
        for x in select * from oyun.sirket_ortaklari where sirket_id = s.id loop
          perform oyun.para_islem(x.user_id, round((brut - stopaj) * x.pay / 100, 2), 'sirket',
            format('%s genel kurul temettüsü (%%%s stopaj kesildi)', s.ad, oyun.eko_vergi_oran('stopaj')), t, round(stopaj * x.pay / 100, 2));
        end loop;
        insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
        values (s.id, t, -brut, format('Genel kurul kararıyla temettü dağıtıldı (#%s)', k.id), 0, 0, brut);
      end if;
      if brut <= 0 then
        k.sonuc := format('Ancak temettü dağıtılamadı: şirketin yatırım kredisi borcu (%s ₺) kasadaki parayı (%s ₺) karşılıyor. Borç kapanmadan dağıtılabilir kâr oluşmaz; ortaklara ödeme yapılmadı.',
          oyun.tl(v_borc), oyun.tl(s.kasa));
      elsif brut < v_istenen then
        k.sonuc := format('%s ₺ istendi; kasa (%s ₺) eksi yatırım kredisi borcu (%s ₺) sonrası kalan %s ₺ temettü olarak dağıtıldı.',
          oyun.tl(v_istenen), oyun.tl(s.kasa), oyun.tl(v_borc), oyun.tl(brut));
      else
        k.sonuc := format('%s ₺ temettü dağıtıldı.', oyun.tl(brut));
      end if;
    elsif k.tur = 'yonetici' then
      u := (k.veri->>'user')::uuid;
      update oyun.sirketler set yonetici = u where id = s.id;
      perform oyun.bildir(u, format('%s genel kurulu seni şirketin yöneticisi (CEO) olarak atadı. Fiyat, kalite, reklam ve yatırım kararlarını artık sen veriyorsun.', s.ad), t);
      k.sonuc := format('%s yönetici (CEO) olarak atandı.', coalesce(oyun.kad(u), 'Yönetici'));
    elsif k.tur = 'ad' then
      v_ad := k.veri->>'ad';
      begin
        update oyun.sirketler set ad = v_ad where id = s.id;
        k.sonuc := format('Şirketin yeni adı: %s.', v_ad);
      exception when others then
        karar := 'ret'; k.sonuc := 'Ad değişikliği tescil edilemedi: ' || sqlerrm;
      end;
    elsif k.tur = 'tasfiye' then
      for x in select * from oyun.sirket_ortaklari where sirket_id = s.id loop
        if greatest(0, s.kasa - oyun.yatirim_kredisi_borc(s.id)) * x.pay / 100 > 0 then
          perform oyun.para_islem(x.user_id, round(greatest(0, s.kasa - oyun.yatirim_kredisi_borc(s.id)) * x.pay / 100, 2), 'sirket', format('%s tasfiye payı', s.ad), t);
        end if;
      end loop;
      update oyun.sirketler set aktif = false, kasa = 0, satilik = null, son_islem = t where id = s.id;
      update oyun.borsa_emir set durum = 'iptal' where sirket_id = s.id and durum = 'acik';
      perform oyun.olay('ekonomi', format('%s genel kurul kararıyla tasfiye edildi; kasası ortaklarına dağıtıldı.', s.ad), null, null, t);
      k.sonuc := 'Şirket tasfiye edildi, kasa ortaklara dağıtıldı.';
    end if;
  end if;
  update oyun.genel_kurul set durum = karar, sonuc = coalesce(k.sonuc, case when karar = 'ret' then 'Önerge reddedildi.' end), sonuc_at = t where id = k.id;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = k.sirket_id loop
    perform oyun.bildir(x.user_id, format('%s genel kurulu: "%s" önergesi %s. %s', s.ad, k.baslik,
      case when karar = 'kabul' then 'kabul edildi' else 'reddedildi' end, coalesce(k.sonuc, '')), t);
  end loop;
  return karar;
end $function$;
