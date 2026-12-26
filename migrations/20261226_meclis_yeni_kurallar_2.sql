-- 26.12.2026 (2. bölüm, Ercan onayı): Meclis'in kanunla belirleyebileceği beş konu daha.
--   Kural kanunu: kira geliri düzeyi, günlük gözaltı sınırı, ikinci makam maaşı, seçim öncesi anket yasağı. Özel kanun: il yatırım teşviki (30 gün).
-- Başlangıç değerleri bugünkü kurallarla aynıdır. Ayrıca düzeltme: anket yasağı parti içi seçimlerde ve başka ilin belediye ara seçiminde uygulanmaz.
insert into oyun.duzenleme_tanim(kod, kapsam, ad, birim, varsayilan, min, max, adim, tur, aciklama, oyuncu, devlet, sira) values
 ('kira_duzey', 'ulke', 'Kira geliri düzeyi', 'yuzde', 100, 50, 150, 5, 'gelir',
  'Daire ve yatırım mülklerinin haftalık kirasını belirler. %100 bugünkü kiradır; %50 yarısı, %150 bir buçuk katıdır. Yalnız TBMM kanunla değiştirir.',
  'Mülkü olanların haftalık kirası bu orana göre artar ya da azalır; önceden alınmış mülkler de değişir. Oyuncuların kendi aralarında anlaştığı dükkân kirası değişmez.',
  'Hazine kiradan %8 vergi aldığı için vergi geliri de aynı yönde değişir.', 35),
 ('gozalti_gunluk', 'ulke', 'Günlük gözaltı sınırı', 'kisi', 3, 0, 3, 1, 'yaptirim',
  'Cumhurbaşkanı ve İçişleri Bakanı''nın ülke genelinde bir günde birlikte verebileceği gözaltı kararı sayısı. 0, bu yetkiyi durdurur. Yalnız TBMM kanunla değiştirir; 3''ün üstüne çıkarılamaz.',
  'Sınır düşerse yöneticilerin gözaltı kararı vermesi zorlaşır. Mahkeme kararları ve ifadeye çağrı bundan etkilenmez.',
  'Hazineye etkisi yok.', 36),
 ('makam_ek', 'ulke', 'İkinci makam maaşı', 'yuzde', 25, 0, 50, 5, 'yaptirim',
  'Birden çok makamı olan oyuncu en yüksek makam maaşını tam alır; öteki makamların maaşının bu kadarını alır. Yalnız TBMM kanunla değiştirir.',
  'Yalnız birden çok makamı olanları etkiler. %0 olursa yalnız en yüksek maaş ödenir.',
  'Hazineye doğrudan etkisi yok.', 37),
 ('anket_yasak', 'ulke', 'Seçim öncesi anket yasağı', 'saat', 24, 0, 72, 6, 'yaptirim',
  'Sandık açılmadan bu kadar saat önce ajans anketlerinin sonucu yayımlanamaz. Oy verme sürerken yayın her durumda yasaktır. Yalnız TBMM kanunla değiştirir.',
  'Anket yaptıranlar sonucu yasak başlamadan yayımlamalıdır. Parti içi seçimlerde yasak uygulanmaz.',
  'Hazineye etkisi yok.', 38)
on conflict (kod) do nothing;

create table if not exists oyun.meclis_il_tesvik(
  kanun_id bigint primary key references oyun.kanunlar(id), il_id smallint not null references oyun.iller(id), oran numeric not null check (oran between 10 and 50),
  zaman timestamptz not null, bas timestamptz, bit timestamptz);
create index if not exists meclis_il_tesvik_il on oyun.meclis_il_tesvik(il_id, bit);
alter table oyun.meclis_il_tesvik enable row level security;
revoke all on oyun.meclis_il_tesvik from public, anon, authenticated;

-- ===== Kira =====
create or replace function oyun.kira_duzey_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare e numeric; y numeric;
begin
  if tg_table_name = 'yatirim_pazar_tapu' then
    new.haftalik_kira := round(new.haftalik_kira * oyun.duz('kira_duzey') / 100); return new;
  end if;
  if coalesce(case when tg_op <> 'INSERT' then old.kod end, case when tg_op <> 'DELETE' then new.kod end) <> 'kira_duzey' then return null; end if;
  e := case when tg_op = 'INSERT' then (select varsayilan from oyun.duzenleme_tanim where kod = 'kira_duzey') else old.deger end;
  y := case when tg_op = 'DELETE' then (select varsayilan from oyun.duzenleme_tanim where kod = 'kira_duzey') else new.deger end;
  if e is distinct from y and e > 0 then update oyun.yatirim_pazar_tapu set haftalik_kira = round(haftalik_kira * y / e) where haftalik_kira > 0; end if;
  return null;
end $f$;
drop trigger if exists kira_duzey_uygula on oyun.duzenlemeler;
create trigger kira_duzey_uygula after insert or update or delete on oyun.duzenlemeler for each row execute function oyun.kira_duzey_tg();
drop trigger if exists kira_duzey_yeni on oyun.yatirim_pazar_tapu;
create trigger kira_duzey_yeni before insert on oyun.yatirim_pazar_tapu for each row execute function oyun.kira_duzey_tg();

-- ===== Anket yasağı =====
drop function if exists oyun.anket_yasagi(timestamptz);
create function oyun.anket_yasagi(t timestamp with time zone, p_il smallint default null) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.secimler s where s.durum = 'bekliyor' and s.oy_bas is not null
                 and (s.tur in ('mv', 'mv_ara', 'cb', 'cb2') or (s.tur = 'bel' and (not s.ara or s.hedef_il_id = p_il)))
                 and s.oy_bas - make_interval(hours => oyun.duz('anket_yasak')::int) <= t and coalesce(s.oy_bit, s.oy_bas + interval '1 day') > t)
$f$;
revoke all on function oyun.anket_yasagi(timestamptz, smallint) from public, anon, authenticated;

-- ===== İl yatırım teşviki =====
create or replace function oyun.il_tesvik_oran(p_il smallint) returns numeric language sql stable set search_path = '' as $f$
  select coalesce((select max(x.oran) from oyun.meclis_il_tesvik x where x.il_id = p_il and x.bas <= oyun.simdi() and x.bit > oyun.simdi()), 0)
$f$;
create or replace function oyun.il_tesvik_engel(p_il smallint) returns text language plpgsql stable set search_path = '' as $f$
declare b timestamptz; n int;
begin
  if exists (select 1 from oyun.meclis_il_tesvik where il_id = p_il and bas is null) then return 'Bu il için kabul edilmiş bir teşvik sırada bekliyor.'; end if;
  select max(bit) into b from oyun.meclis_il_tesvik where il_id = p_il and bit > oyun.simdi();
  if b is not null then return format('Bu ilde teşvik sürüyor. %s tarihinde bitince yeniden teklif verilebilir.', to_char(b at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')); end if;
  select count(*) into n from oyun.meclis_il_tesvik where bas is null or bit > oyun.simdi();
  if n >= 5 then return 'Aynı anda en çok 5 ilde teşvik olabilir ve şu an 5 il dolu. Biri bitince yeni teklif verilebilir.'; end if;
  return null;
end $f$;
create or replace function oyun.il_tesvik_baslat(p_kanun bigint, t timestamp with time zone) returns text language plpgsql set search_path = '' as $f$
declare x oyun.meclis_il_tesvik; ilad text;
begin
  select * into x from oyun.meclis_il_tesvik where kanun_id = p_kanun for update;
  if x.kanun_id is null or x.bas is not null then return null; end if;
  if (select count(*) from oyun.meclis_il_tesvik where bit > t) >= 5 or exists (select 1 from oyun.meclis_il_tesvik where il_id = x.il_id and bit > t) then
    return 'Aynı anda en çok 5 ilde teşvik olabildiği için sırada bekliyor.';
  end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  update oyun.meclis_il_tesvik set bas = t, bit = t + interval '30 days' where kanun_id = p_kanun;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select id, t, format('Meclis %s için yatırım teşviki çıkardı: 30 gün boyunca bu ilde işyeri ve şube kurmak %%%s daha ucuz.', ilad, x.oran::int)
      from oyun.profiller where il_id = x.il_id and not yasakli and son_gorulme > t - interval '7 days';
  perform oyun.olay('meclis', format('%s ilinde yatırım teşviki başladı: 30 gün boyunca işyeri ve şube kuruluş giderinde %%%s indirim.', ilad, x.oran::int), x.il_id, null, t);
  return format('%s ilinde %%%s teşvik başladı; %s tarihinde biter.', ilad, x.oran::int, to_char((t + interval '30 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY'));
end $f$;
create or replace function public.il_tesvik_onizle(p_il integer) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); il smallint := p_il::smallint;
begin
  if p.id is null then raise exception 'Oturum açmalısın.'; end if;
  return jsonb_build_object('engel', oyun.il_tesvik_engel(il), 'acik', (select count(*) from oyun.meclis_il_tesvik where bas is null or bit > oyun.simdi()), 'en_cok', 5,
    'fabrika', oyun.il_kurulus_tutar('fabrika', il, null), 'magaza', oyun.il_kurulus_tutar('magaza', il, null));
end $f$;
create or replace function public.il_tesvik_teklif(p_il integer, p_oran numeric, p_baslik text, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Bir il seçmelisin.'; end if;
  return jsonb_build_object('id', oyun.ozel_kanun_teklif(p, 'il_tesvik:' || p_il, p_oran, p_baslik, p_metin, oyun.simdi()));
end $f$;
revoke all on function public.il_tesvik_onizle(integer), public.il_tesvik_teklif(integer, numeric, text, text) from public, anon;
grant execute on function public.il_tesvik_onizle(integer), public.il_tesvik_teklif(integer, numeric, text, text) to authenticated, service_role;

do $y$
declare
  dort text := '''mv_gecis_gun'', ''ilk_is'', ''mv_devamsiz_esik'', ''il_bekleme''';
  -- [işlev, eski, yeni, kaç yerde]
  yama jsonb := jsonb_build_array(
    jsonb_build_array('oyun.birim_yaz(numeric,text)', 'when ''gun'' then round(x)::text || '' gün''', 'when ''gun'' then round(x)::text || '' gün'' when ''kisi'' then round(x)::text || '' kişi''', 1),
    jsonb_build_array('oyun.duzenleme_engel(text,text)', '(' || dort || ')', '(' || dort || ', ''kira_duzey'', ''gozalti_gunluk'', ''makam_ek'', ''anket_yasak'')', 2),
    jsonb_build_array('oyun.duzenleme_engel(text,text)', '(''mv_gecis_gun'', ''il_bekleme'')', '(''mv_gecis_gun'', ''il_bekleme'', ''anket_yasak'')', 1),
    jsonb_build_array('oyun.duzenleme_uygula(text,numeric,text,bigint,timestamptz)', '(''mv_gecis_gun'', ''il_bekleme'')', '(''mv_gecis_gun'', ''il_bekleme'', ''anket_yasak'')', 1),
    jsonb_build_array('oyun.kanun_konu_uyusmaz(text,jsonb,text)', 'when ''il_bekleme'' then ''tasin|il deg|ikamet''', 'when ''il_bekleme'' then ''tasin|il deg|ikamet'' when ''kira_duzey'' then ''kira|konut|mulk'' when ''gozalti_gunluk'' then ''gozalti|tutuk'' when ''makam_ek'' then ''makam|maas'' when ''anket_yasak'' then ''anket''', 1),
    jsonb_build_array('oyun.kanun_onlem_tg()', '''il_kalkinma'')', '''il_kalkinma'', ''il_tesvik'')', 1),
    jsonb_build_array('oyun.kanun_konu(text,text,jsonb)', 'when v->>''eylem''=''il_kalkinma'' then', 'when v->>''eylem''=''il_tesvik'' then ''il_tesvik:''||coalesce(v->>''il_id'','''')
    when v->>''eylem''=''il_kalkinma'' then', 1),
    jsonb_build_array('oyun.kanun_resmi_baslik(text,jsonb)', 'elsif v->>''eylem'' = ''il_kalkinma'' then', 'elsif v->>''eylem'' = ''il_tesvik'' then
    r := format(''Yatırım teşviki: %s, 30 gün %%%s indirim'', (select i.ad from oyun.iller i where i.id = (v->>''il_id'')::int), o);
  elsif v->>''eylem'' = ''il_kalkinma'' then', 1),
    jsonb_build_array('oyun.kanun_etkili_liste()', '), il kalkınma desteği', '), kira geliri düzeyi, günlük gözaltı sınırı, ikinci makam maaşı, anket yasağı, il kalkınma desteği, il yatırım teşviki', 1),
    jsonb_build_array('oyun.ozel_kanun_teklif(oyun.profiller,text,numeric,text,text,timestamptz)', '  elsif p_eylem ~ ''^il_kalkinma:[0-9]+$'' then', '  elsif p_eylem ~ ''^il_tesvik:[0-9]+$'' then
    if oyun.il_tesvik_engel(split_part(p_eylem, '':'', 2)::smallint) is not null then raise exception ''%'', oyun.il_tesvik_engel(split_part(p_eylem, '':'', 2)::smallint); end if;
    p_deger := round(p_deger / 5) * 5;
    if p_deger is null or p_deger < 10 or p_deger > 50 then raise exception ''Teşvik oranı %%10 ile %%50 arasında olmalı.''; end if;
    veri := jsonb_build_object(''eylem'', ''il_tesvik'', ''il_id'', split_part(p_eylem, '':'', 2)::int, ''deger'', p_deger);
  elsif p_eylem ~ ''^il_kalkinma:[0-9]+$'' then', 1),
    jsonb_build_array('oyun.kanun_yururluk(bigint,timestamptz,text)', '  elsif k.tur=''serbest'' and k.veri->>''eylem''=''il_kalkinma'' then /*IL_KALKINMA*/', '  elsif k.tur=''serbest'' and k.veri->>''eylem''=''il_tesvik'' then /*IL_TESVIK*/
    insert into oyun.meclis_il_tesvik(kanun_id,il_id,oran,zaman) values (k.id,(k.veri->>''il_id'')::smallint,(k.veri->>''deger'')::numeric,t) on conflict do nothing;
    p_not:=coalesce(p_not,'''')||coalesce('' ''||oyun.il_tesvik_baslat(k.id,t),'''');
    update oyun.kanunlar set sonuc_metin=p_not where id=k.id;

  elsif k.tur=''serbest'' and k.veri->>''eylem''=''il_kalkinma'' then /*IL_KALKINMA*/', 1),
    jsonb_build_array('oyun.kanun_iptal_et(bigint,timestamptz)', '  elsif k.veri->>''eylem'' = ''il_kalkinma'' then', '  elsif k.veri->>''eylem'' = ''il_tesvik'' then
    update oyun.meclis_il_tesvik set bas = coalesce(bas, t), bit = least(coalesce(bit, t), t) where kanun_id = k.id;
    geri := ''İldeki yatırım teşviki sona erdi.'';
  elsif k.veri->>''eylem'' = ''il_kalkinma'' then', 1),
    jsonb_build_array('oyun.meclis_bekleyen_tick(timestamptz)', 'exception when others then perform oyun.tick_hata_yaz(''meclis_bekleyen_tick''', '  for x in select kanun_id from oyun.meclis_il_tesvik where bas is null order by zaman, kanun_id loop
    perform oyun.il_tesvik_baslat(x.kanun_id, t);
  end loop;
exception when others then perform oyun.tick_hata_yaz(''meclis_bekleyen_tick''', 1),
    jsonb_build_array('oyun.il_kurulus_tutar(text,smallint,text)', 'return round(coalesce(taban, 0) * km / 100) * 100;', 'return round(coalesce(taban, 0) * km * (1 - oyun.il_tesvik_oran(p_il) / 100) / 100) * 100; /*IL_TESVIK*/', 1),
    jsonb_build_array('public.il_ekonomi_bilgi(integer)', '''il'', v_ad,', '''il'', v_ad, ''tesvik'', oyun.il_tesvik_oran(v_il), ''tesvik_bit'', (select max(x.bit) from oyun.meclis_il_tesvik x where x.il_id = v_il and x.bas is not null and x.bit > oyun.simdi()),', 1),
    jsonb_build_array('public.il_ekonomi_bilgi(integer)', 'round(oyun.tf(''il_kurulus_pazar_oran'') * km, 2)', 'round(oyun.tf(''il_kurulus_pazar_oran'') * km * (1 - oyun.il_tesvik_oran(v_il) / 100), 2)', 1),
    jsonb_build_array('public.il_ekonomi_liste()', 'jsonb_build_object(''il'', i.ad,', 'jsonb_build_object(''il'', i.ad, ''tesvik'', oyun.il_tesvik_oran(i.id),', 1),
    jsonb_build_array('public.sirket_sube_teklif(bigint,integer)', ' return d||jsonb_build_object(''sirket_id'',s.id', ' /*IL_TESVIK*/
 if oyun.il_tesvik_oran(p_il::smallint)>0 then
   d:=d||jsonb_build_object(''tesvik'',oyun.il_tesvik_oran(p_il::smallint),''tesvik_indirim'',
     round(((d->>''dekorasyon_donanim'')::numeric+(d->>''depozito'')::numeric)*oyun.il_tesvik_oran(p_il::smallint)/100));
   d:=d||jsonb_build_object(''dekorasyon_donanim'',round((d->>''dekorasyon_donanim'')::numeric*(1-(d->>''tesvik'')::numeric/100)),
     ''depozito'',round((d->>''depozito'')::numeric*(1-(d->>''tesvik'')::numeric/100)),
     ''acilis_maliyeti'',(d->>''acilis_maliyeti'')::numeric-(d->>''tesvik_indirim'')::numeric,
     ''gerekli_kasa'',(d->>''gerekli_kasa'')::numeric-(d->>''tesvik_indirim'')::numeric);
 end if;
 return d||jsonb_build_object(''sirket_id'',s.id', 1),
    jsonb_build_array('oyun.daire_haftalik_kira(smallint)', '* .012)', '* .012 * oyun.duz(''kira_duzey'') / 100)', 1),
    jsonb_build_array('oyun.mulk_il_kira(smallint,text)', 'oyun.tf(''kira_verim'') / 100', 'oyun.tf(''kira_verim'') / 100 * oyun.duz(''kira_duzey'') / 100', 1),
    jsonb_build_array('public.yatirim_pazar_panel(smallint)', 'round(oyun.yatirim_pazar_fiyat(il,tip)*.012)', 'round(oyun.yatirim_pazar_fiyat(il,tip)*.012*oyun.duz(''kira_duzey'')/100)', 1),
    jsonb_build_array('public.yatirim_pazar_panel(smallint)', 'round(oyun.yatirim_pazar_fiyat(il,tip)*.016)', 'round(oyun.yatirim_pazar_fiyat(il,tip)*.016*oyun.duz(''kira_duzey'')/100)', 1),
    jsonb_build_array('public.yonetim_tutuklama_yap(text,text)', 'oyun.gozalti_ayar(''yonetim_gozalti_ulke_gunluk'',3)::int', 'least(oyun.gozalti_ayar(''yonetim_gozalti_ulke_gunluk'',3),oyun.duz(''gozalti_gunluk''))::int', 2),
    jsonb_build_array('oyun.yonetim_gozalti_kota_bilgi(uuid)', 'oyun.gozalti_ayar(''yonetim_gozalti_ulke_gunluk'',3)::int', 'least(oyun.gozalti_ayar(''yonetim_gozalti_ulke_gunluk'',3),oyun.duz(''gozalti_gunluk''))::int', 1),
    jsonb_build_array('oyun.makam_maas_toplam(uuid,timestamptz)', 'oyun.tf(''makam_ek_oran'')', 'oyun.duz(''makam_ek'')', 1),
    jsonb_build_array('oyun.gelir_hesap(uuid,timestamptz)', 'oyun.tf(''makam_ek_oran'')', 'oyun.duz(''makam_ek'')', 1),
    jsonb_build_array('oyun.fiyat_tarifesi_asil()', 'oyun.tf(''makam_ek_oran'')', 'oyun.duz(''makam_ek'')', 1),
    jsonb_build_array('oyun.fiyat_tarifesi_asil()', '''oran'', oyun.tf(''kira_verim'')', '''oran'', oyun.tf(''kira_verim'') * oyun.duz(''kira_duzey'') / 100', 1),
    jsonb_build_array('public.ajans_anket_yayimla(bigint)', 'if oyun.anket_yasagi(t) then raise exception ''Seçim yasağı: oy günü ve öncesindeki 24 saatte anket sonucu yayımlanamaz.''; end if;', 'if oyun.anket_yasagi(t, k.il_id) then
    raise exception ''Seçim yasağı: sandık açılmadan % saat önce başlar ve oy verme bitene kadar sürer. Sonucu seçimden sonra yayımlayabilirsin.'', oyun.duz(''anket_yasak'')::int;
  end if;', 1),
    jsonb_build_array('public.ajans_liste(integer)', '''yasak'', oyun.anket_yasagi(t),', '''yasak'', oyun.anket_yasagi(t, v_il), ''yasak_saat'', oyun.duz(''anket_yasak''),', 1));
  y jsonb; d text;
begin
  for y in select * from jsonb_array_elements(yama) loop
    d := pg_get_functiondef((y->>0)::regprocedure);
    if position(y->>2 in d) > 0 then continue; end if;
    if (length(d) - length(replace(d, y->>1, ''))) / length(y->>1) <> (y->>3)::int then raise exception 'yama yeri bulunamadı: % · %', y->>0, left(y->>1, 80); end if;
    execute replace(d, y->>1, y->>2);
  end loop;
end $y$;
update oyun.tarife set aciklama = 'Bu değeri artık Meclis kanunla belirler (Devlet › Mevzuat: İkinci makam maaşı); buradaki sayı kullanılmaz.' where kod = 'makam_ek_oran';
