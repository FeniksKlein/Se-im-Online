-- 2026-12-18 destek talepleri düzeltmeleri (canlıya uygulandı)
create table if not exists oyun_yonetim.parti_ad_zorunlu (
  parti_id bigint primary key references oyun.partiler(id) on delete cascade,
  eski_ad text not null, eski_kisa text not null, sebep text,
  bas timestamptz not null, son timestamptz not null,
  durum text not null default 'bekliyor', sonuc_ad text, kapandi timestamptz
);
alter table oyun_yonetim.parti_ad_zorunlu enable row level security;

CREATE OR REPLACE FUNCTION oyun_yonetim.parti_ad_zorunlu_tick()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r record; pa oyun.partiler; t timestamptz := oyun.simdi(); y record;
begin
  for r in select * from oyun_yonetim.parti_ad_zorunlu where durum = 'bekliyor' for update skip locked loop
    select * into pa from oyun.partiler where id = r.parti_id for update;
    if pa.id is null or pa.kapali then
      update oyun_yonetim.parti_ad_zorunlu set durum = 'degisti', kapandi = t, sonuc_ad = 'parti kapandı' where parti_id = r.parti_id;
      continue;
    end if;
    if lower(pa.ad) <> lower(r.eski_ad) and not oyun.yasakli_ad(pa.ad) and not oyun.yasakli_kisa(pa.kisa) then
      update oyun_yonetim.parti_ad_zorunlu set durum = 'degisti', kapandi = t, sonuc_ad = pa.ad || ' (' || pa.kisa || ')' where parti_id = r.parti_id;
      continue;
    end if;
    if t >= r.son then
      select * into y from oyun_yonetim.rastgele_parti_ad(pa.id);
      insert into oyun.parti_ad_gecmis(parti_id, eski_ad, eski_kisa, yeni_ad, yeni_kisa, degistiren, zaman)
        values (pa.id, pa.ad, pa.kisa, y.ad, y.kisa, null, t);
      update oyun.partiler set ad = y.ad, kisa = y.kisa, son_ad_degis = t where id = pa.id;
      update oyun.parti_ozel_ad_hakki set kullanildi = t where parti_id = pa.id and kullanildi is null;
      update oyun_yonetim.parti_ad_zorunlu set durum = 'rastgele', kapandi = t, sonuc_ad = y.ad || ' (' || y.kisa || ')' where parti_id = pa.id;
      insert into oyun.bildirimler(user_id, zaman, metin)
        select id, t, format('Oyun Yönetimi: %s (%s) adı gerçek bir siyasi partiye ait olduğu ve 24 saatlik ücretsiz değişiklik süresinde değiştirilmediği için partinizin adı yönetim tarafından %s (%s) olarak değiştirildi. Genel Başkan, parti ekranından kimlik değişikliği teklifiyle yeni bir ad önerebilir.', pa.ad, pa.kisa, y.ad, y.kisa)
        from oyun.profiller where parti_id = pa.id;
      perform oyun.olay('parti', format('%s (%s), Oyun Yönetimi kararıyla adını %s (%s) olarak değiştirdi.', pa.ad, pa.kisa, y.ad, y.kisa), null, pa.id, t);
    end if;
  end loop;
end $function$
;

CREATE OR REPLACE FUNCTION oyun_yonetim.rastgele_parti_ad(p_parti bigint, OUT ad text, OUT kisa text)
 RETURNS record
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  s1 text[] := array['Anadolu','Yeni Ufuk','Şafak','Toprak','Bereket','Yarın','Pusula','Köprü','Çınar','Meşale','Rota','Kıvılcım','Ufuk','Umut','Yön','Başak'];
  s2 text[] := array['Birlik','Hamle','Atılım','Dayanışma','Hareket','Yol','Ses','Güç','Dönüşüm','İnşa','Uyanış','Kalkınma'];
  i int := 0; w text; parts text[];
begin
  loop
    i := i + 1;
    ad := s1[1 + floor(random()*array_length(s1,1))::int] || ' ' || s2[1 + floor(random()*array_length(s2,1))::int] || ' Partisi';
    parts := regexp_split_to_array(ad, '\s+');
    kisa := '';
    foreach w in array parts loop kisa := kisa || upper(translate(left(w,1),'çğıöşüi','ÇĞIÖŞÜİ')); end loop;
    exit when oyun.parti_ad_hata(ad, kisa, p_parti) is null;
    if i > 200 then
      ad := 'Parti ' || p_parti::text; -- olmaz ama güvence
      ad := 'Yeni Ufuk Partisi'; kisa := 'YUP' || chr(65 + (p_parti % 26)::int);
      exit;
    end if;
  end loop;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.nk_tavan_bildir(p_sirket bigint, p_kanal text, p_an timestamp with time zone)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare x record; v_ad text;
begin
  insert into oyun.sirket_denge_durum(sirket_id) values (p_sirket) on conflict (sirket_id) do nothing;
  update oyun.sirket_denge_durum set tavan_bildirim = p_an
   where sirket_id = p_sirket and (tavan_bildirim is null or tavan_bildirim < p_an - interval '3 days');
  if not found then return; end if;
  select ad into v_ad from oyun.sirketler where id = p_sirket;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = p_sirket and pay > 0 loop
    perform oyun.bildir(x.user_id, format(
      case p_kanal when 'insaat' then '%s bu haftaki NPC konut/dükkân satış kâr payını doldurdu. Son 7 günde NPC alıcılara yapılan satışların kârı, şirket sermayesine bağlı haftalık tavana ulaştı; tavan, en eski satışın üzerinden 7 gün geçince yeniden açılır ve satışlar kendiliğinden sürer. Bu arada dairelerini oyunculara satabilirsin. Sermaye arttıkça tavan yükselir.'
        when 'toptanci' then '%s bugünkü toptancı kâr payını doldurdu. Pay, şirket sermayesine bağlıdır; sermaye arttıkça ve kuruluş dönemi ilerledikçe yükselir.'
        when 'kitap' then '%s bugünkü kitap kâr payını doldurdu. Okurlar almaya devam eder: satış adedi, tiraj sıralaması ve yazar telifi aynen işler; payın üstündeki kâr dağıtım ve raf payına gider. Pay, şirket sermayesine bağlıdır; sermaye arttıkça ve kuruluş dönemi ilerledikçe yükselir.'
                   else '%s bu haftaki organizasyon kâr payını doldurdu. Seyirci sayısı şirket sermayesine, şehrin büyüklüğüne, bilet fiyatına ve organizasyon sıklığına bağlıdır. Sermaye arttıkça pay yükselir.' end, v_ad), p_an);
  end loop;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.oda_sirket_il(p_sirket bigint)
 RETURNS smallint
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select coalesce((select m.il_id from oyun.sirket_merkezleri m where m.sirket_id = p_sirket), oyun.sirket_merkez_il(p_sirket))::smallint
$function$
;

CREATE OR REPLACE FUNCTION oyun.oda_uye_esitle()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t timestamptz := oyun.simdi(); bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; n int := 0; r record;
begin
  insert into oyun.oda(il_id) select 0 where not exists (select 1 from oyun.oda where il_id = 0);
  insert into oyun.oda(il_id) select i.id from oyun.iller i where not exists (select 1 from oyun.oda o where o.il_id = i.id);
  insert into oyun.oda_uye(sirket_id, il_id, kayit, aidat_son)
    select s.id, oyun.oda_sirket_il(s.id), t, bugun from oyun.sirketler s
     where s.aktif and not exists (select 1 from oyun.oda_uye u where u.sirket_id = s.id);
  get diagnostics n = row_count;
  if n > 0 then
    for r in select oyun.sirket_sorumlu(u.sirket_id) kisi, count(*) adet from oyun.oda_uye u where u.kayit = t group by 1 loop
      if r.kisi is not null then
        perform oyun.bildir(r.kisi, format('%s şirketin ticaret odasına kaydedildi (üyelik zorunludur). Haftalık aidat şirket kasasından alınır; şirket başına 1 oy hakkınla oda başkanını seçer, aday olabilirsin. Ekonomi › Ticaret Odası.', r.adet), t);
      end if;
    end loop;
  end if;
  update oyun.oda_uye u set aktif = false where u.aktif and not exists (select 1 from oyun.sirketler s where s.id = u.sirket_id and s.aktif);
  update oyun.oda_uye u set aktif = true, aidat_son = bugun where not u.aktif and exists (select 1 from oyun.sirketler s where s.id = u.sirket_id and s.aktif);
  /*oda_merkez_esitle_20261218: resmi merkezi başka ildeki şirketi, iki odada da açık seçim yokken doğru odaya taşı*/
  for r in select u.sirket_id, u.il_id eski, oyun.oda_sirket_il(u.sirket_id) yeni
             from oyun.oda_uye u join oyun.sirketler s on s.id = u.sirket_id and s.aktif
            where u.aktif and exists (select 1 from oyun.sirket_merkezleri m where m.sirket_id = u.sirket_id and m.il_id <> u.il_id) loop
    continue when exists (select 1 from oyun.oda_secim x where x.il_id in (r.eski, r.yeni) and x.durum in ('aday','oy'));
    update oyun.oda_uye set il_id = r.yeni where sirket_id = r.sirket_id;
    delete from oyun.oda_imza where sirket_id = r.sirket_id and il_id = r.eski;
    if oyun.sirket_sorumlu(r.sirket_id) is not null then
      perform oyun.bildir(oyun.sirket_sorumlu(r.sirket_id), format('%s şirketinin ticaret odası kaydı, resmî merkezinin bulunduğu %s odasına taşındı.',
        (select ad from oyun.sirketler where id = r.sirket_id), (select ad from oyun.iller where id = r.yeni)), t);
    end if;
  end loop;
  delete from oyun.sendika_uye su where not exists (select 1 from oyun.sirketler s where s.id = su.sirket_id and s.aktif);
  return n;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.yasakli_ad(t text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
  select exists (select 1 from unnest(array[
    'akparti','adaletvekalkinma','cumhuriyethalk','milliyetciharek','demparti','halklarinesitlik','halklarindemokratik',
    'iyiparti','yenidenrefah','zaferpartisi','saadetpartisi','devapartisi','demokrasiveatilim','gelecekpartisi',
    'turkiyeiscipartisi','memleketpartisi','buyukbirlik','demokratparti','vatanpartisi','anahtarparti','emekpartisi',
    'komunistparti','dogruyol','anavatan','refahpartisi','faziletpartisi','demokratiksol','hurdavapartisi',
    'milliselamet','millinizam','millirefah','milligorus','adaletpartisi','sosyaldemokrathalk','sosyaldemokrasipartisi',
    'ozgurlukvedayanisma','demokratiktoplum','barisvedemokrasi','demokratikbolgeler','halkinemek','halkindemokrasi',
    'milliyetcicalisma','cumhuriyetcikoylu','yeniturkiyepartisi','genclikpartisi','bagimsizturkiye','buyukturkiyepartisi',
    'hakvehurriyetler','yenidogus',
    'orospu','yarrak','pezevenk','kahpe','amcik','surtuk','serefsiz','yavsak','ibne','gavat','siktir','amina'
  ]) y where oyun.sade(t) like '%' || y || '%')
$function$
;

CREATE OR REPLACE FUNCTION oyun.yasakli_kisa(t text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
  select upper(translate(t, 'çğıöşüi', 'ÇĞIÖŞÜİ')) = any (array['AKP','AK','CHP','MHP','DEM','HDP','İYİ','IYI','YRP','ZP','SP','TİP','TIP',
    'BBP','DP','DSP','EMEP','DEVA','HEDEP','TKP','ANAP','DYP','RP','MP','GP','BTP','HÜDA PAR','HÜDAPAR','HYP','SOL','YSK','TBMM',
    'MSP','MNP','AP','SHP','SODEP','ÖDP','ODP','MÇP','MCP','DTP','HADEP','DEHAP','BDP','DBP','CKMP','HEP','YTP','FP'])
$function$
;

CREATE OR REPLACE FUNCTION public.parti_kimlik_durum(p_parti bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; k oyun.parti_kimlik_degisim; v_bek timestamptz;
begin
  perform oyun.parti_kimlik_tick(t);
  select * into pa from oyun.partiler where id = p_parti and not kapali;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  select * into k from oyun.parti_kimlik_degisim where parti_id = pa.id and durum = 'oylama' order by id desc limit 1;
  v_bek := oyun.parti_kimlik_bekleme(pa.id);
  return jsonb_build_object(
    'parti', oyun.parti_json(pa.id), 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
    'gb_mi', pa.gb = p.id, 'uyeyim', p.parti_id = pa.id,
    'aktif', case when k.id is null then null else oyun.parti_kimlik_json(k) || jsonb_build_object(
        'uygun', p.parti_id = k.parti_id and p.parti_at <= k.bas and not p.yasakli,
        'benim_oy', (select oy from oyun.parti_tuzuk_oylari o where o.teklif_id = k.teklif_id and o.user_id = p.id)) end,
    'tuzuk_oylamasi', exists (select 1 from oyun.parti_tuzuk_teklifleri x where x.parti_id = pa.id and x.durum = 'oylama'
                               and not exists (select 1 from oyun.parti_kimlik_degisim d where d.teklif_id = x.id)),
    'bekleme_bit', case when v_bek > t and not exists (select 1 from oyun.parti_ozel_ad_hakki h where h.parti_id = pa.id and h.kullanildi is null) then v_bek end,
    'ozel_ad_hakki', exists (select 1 from oyun.parti_ozel_ad_hakki h where h.parti_id = pa.id and h.kullanildi is null),
    'gecmis', coalesce((select jsonb_agg(oyun.parti_kimlik_json(d) order by d.id desc)
                          from (select * from oyun.parti_kimlik_degisim where parti_id = pa.id and durum <> 'oylama' order by id desc limit 10) d), '[]'::jsonb),
    'diger_renkler', coalesce((select jsonb_agg(jsonb_build_object('kisa', x.kisa, 'renk', x.renk) order by x.id)
                                 from oyun.partiler x where not x.kapali and x.id <> pa.id), '[]'::jsonb),
    'kural', jsonb_build_object('sure_saat', 48, 'yeter_yuzde', 15, 'yeter_en_az', 3, 'kabul_bekleme_gun', 30, 'ret_bekleme_gun', 7, 'renk_uzaklik', 60));
end $function$
;

CREATE OR REPLACE FUNCTION public.parti_kimlik_teklif(p_ad text, p_kisa text, p_renk text DEFAULT NULL::text, p_gerekce text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; hata text; g text;
  v_uye int; v_yeter int; v_bek timestamptz; v_teklif bigint; v_id bigint; v_metin text;
begin
  perform oyun.parti_tuzuk_tick(t);
  select * into pa from oyun.partiler where id = p.parti_id and not kapali for update;
  if pa.id is null or pa.gb is distinct from p.id then
    raise exception 'Ad ve renk değişikliğini yalnızca görevdeki genel başkan üyelerin oyuna sunabilir.';
  end if;
  p_ad := btrim(regexp_replace(coalesce(p_ad, pa.ad), '\s+', ' ', 'g'));
  p_kisa := upper(btrim(coalesce(nullif(btrim(p_kisa), ''), pa.kisa)));
  p_renk := lower(btrim(coalesce(nullif(btrim(p_renk), ''), pa.renk)));
  if p_renk <> lower(pa.renk) then
    perform public.parti_renk_degistir(p_renk);
    select * into pa from oyun.partiler where id = pa.id;
    if p_ad = pa.ad and p_kisa = pa.kisa then return public.parti_kimlik_durum(pa.id); end if;
  end if;
  if p_ad = pa.ad and p_kisa = pa.kisa and p_renk = lower(pa.renk) then
    raise exception 'Önerin partinin bugünkü adı ve rengiyle aynı. En az birini değiştir.';
  end if;
  hata := oyun.parti_ad_hata(p_ad, p_kisa, pa.id);
  if hata is not null then raise exception '%', hata; end if;
  /*ozel_ad_hakki_20261218*/
  if exists (select 1 from oyun.parti_ozel_ad_hakki h where h.parti_id = pa.id and h.kullanildi is null)
     and (lower(p_ad) <> lower(pa.ad) or p_kisa <> pa.kisa) then
    insert into oyun.parti_ad_gecmis(parti_id, eski_ad, eski_kisa, yeni_ad, yeni_kisa, degistiren, zaman)
      values (pa.id, pa.ad, pa.kisa, p_ad, p_kisa, p.id, t);
    update oyun.partiler set ad = p_ad, kisa = p_kisa, son_ad_degis = t where id = pa.id;
    update oyun.parti_ozel_ad_hakki set kullanildi = t where parti_id = pa.id and kullanildi is null;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select id, t, format('%s (%s) partisinin adı, Oyun Yönetimi''nin tanıdığı özel hakla %s (%s) olarak değiştirildi.', pa.ad, pa.kisa, p_ad, p_kisa)
      from oyun.profiller where parti_id = pa.id and id <> p.id;
    perform oyun.bildir(p.id, format('Partinin adı özel hakla oylamasız olarak %s (%s) yapıldı. Özel hak kullanıldı.', p_ad, p_kisa), t);
    perform oyun.olay('parti', format('%s (%s), adını %s (%s) olarak değiştirdi.', pa.ad, pa.kisa, p_ad, p_kisa), null, pa.id, t);
    return public.parti_kimlik_durum(pa.id);
  end if;
  if p_renk <> lower(pa.renk) then
    hata := oyun.parti_renk_hata(p_renk, pa.id);
    if hata is not null then raise exception '%', hata; end if;
  end if;
  if exists (select 1 from oyun.parti_kimlik_degisim d where d.parti_id <> pa.id and d.durum = 'oylama'
              and (lower(d.yeni_ad) = lower(p_ad) or d.yeni_kisa = p_kisa)) then
    raise exception 'Bu ad ya da kısa ad başka bir partinin süren oylamasında öneriliyor.';
  end if;
  if exists (select 1 from oyun.parti_tuzuk_teklifleri where parti_id = pa.id and durum = 'oylama') then
    raise exception 'Partide süren bir üye oylaması (tüzük ya da ad/renk) var. Sonuçlanınca yeniden dene.';
  end if;
  v_bek := oyun.parti_kimlik_bekleme(pa.id);
  if v_bek > t then
    raise exception 'Yeni ad/renk önerisi % tarihinden sonra açılabilir.', to_char(v_bek at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;
  g := nullif(btrim(left(coalesce(p_gerekce, ''), 1000)), '');
  if g is not null and oyun.kufurlu(g) then raise exception 'Gerekçede uygunsuz ifade var.'; end if;

  select count(*) into v_uye from oyun.profiller where parti_id = pa.id and parti_at <= t and not yasakli;
  v_yeter := greatest(least(3, v_uye), ceil(v_uye * 0.15)::int);

  v_metin := format(E'Genel Başkan partinin kimliğinin değiştirilmesini üyelerin oyuna sundu.\n\nBugün: %s (%s) · renk %s\nÖneri: %s (%s) · renk %s%s\n\nKurallar: Oylama 48 saat sürer. En az %s üye (oy hakkı olanların %%15''i) oy kullanmalı; Evet oyları Hayır oylarından fazla olursa değişiklik yürürlüğe girer. Oy hakkı olan %s üyenin yarısından fazlası Evet derse oylama erken kabul edilir. Bu oylama tüzük metnini değiştirmez.',
    pa.ad, pa.kisa, lower(pa.renk), p_ad, p_kisa, p_renk, coalesce(E'\n\nGerekçe: ' || g, ''), v_yeter, v_uye);

  insert into oyun.parti_tuzuk_teklifleri(parti_id, baslik, metin, teklif_eden, bas, bit)
  values (pa.id, left(format('Ad ve renk değişikliği: %s (%s)', p_ad, p_kisa), 100), v_metin, p.id, t, t + interval '48 hours')
  returning id into v_teklif;
  insert into oyun.parti_kimlik_degisim(parti_id, teklif_id, teklif_eden, eski_ad, eski_kisa, eski_renk, yeni_ad, yeni_kisa, yeni_renk,
                                        gerekce, bas, bit, uye_sayisi, yeter)
  values (pa.id, v_teklif, p.id, pa.ad, pa.kisa, lower(pa.renk), p_ad, p_kisa, p_renk, g, t, t + interval '48 hours', v_uye, v_yeter)
  returning id into v_id;

  insert into oyun.bildirimler(user_id, zaman, metin)
  select id, t, format('%s Genel Başkanı partinin adını/rengini değiştirmeyi oylamaya sundu: %s (%s). 48 saat içinde Parti › Ad ve renk oylaması ekranından (ya da Parti tüzüğü ve üye oylamaları) oyunu kullan.', pa.kisa, p_ad, p_kisa)
    from oyun.profiller where parti_id = pa.id and id <> p.id and parti_at <= t and not yasakli;
  perform oyun.bildir(p.id, format('Önerin üyelerin oyuna sunuldu: %s (%s). Oylama 48 saat sürer; en az %s üyenin katılımı gerekiyor.', p_ad, p_kisa, v_yeter), t);
  perform oyun.olay('parti', format('%s, parti adı ve rengini değiştirme önerisini üyelerin oyuna sundu.', pa.kisa), null, pa.id, t);
  return public.parti_kimlik_durum(pa.id);
end $function$
;

CREATE OR REPLACE FUNCTION public.sirket_pay_teklif(p_sirket bigint, p_alici uuid, p_pay numeric, p_bedel numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare u uuid:=auth.uid();ownpay numeric;
begin
 if p_alici=u or p_alici is null or not exists(select 1 from oyun.profiller where id=p_alici) then raise exception 'Gecerli baska oyuncu sec';end if;
 select pay into ownpay from oyun.sirket_ortaklari where sirket_id=p_sirket and user_id=u for update;
 /*pay_ondalik_20261218*/
 if ownpay is null then raise exception 'Bu şirkette payın yok.'; end if;
 if p_pay is not null and p_pay > ownpay and p_pay - ownpay < 1 then p_pay := ownpay; end if;
 if p_pay is not null and ownpay - p_pay > 0 and ownpay - p_pay < 0.01 then p_pay := ownpay; end if;
 if p_pay is null or p_pay <= 0 then raise exception 'Devredilecek payı yüzde olarak yaz (örneğin 10 ya da 33,33).'; end if;
 if p_pay > ownpay then raise exception 'En fazla kendi payın kadar (%%%) devredebilirsin.', trim(to_char(ownpay, 'FM990.9999')); end if;
 if p_bedel is null or p_bedel <= 0 then raise exception 'Bedel en az 1 ₺ olmalı.'; end if;
 insert into oyun.sirket_teklif(sirket_id,satici,alici,pay,bedel) values(p_sirket,u,p_alici,p_pay,p_bedel);
 return jsonb_build_object('tamam',true);
end $function$
;

select cron.schedule('parti-ad-zorunlu', '*/5 * * * *', 'select oyun_yonetim.parti_ad_zorunlu_tick()')
 where not exists (select 1 from cron.job where jobname = 'parti-ad-zorunlu');
