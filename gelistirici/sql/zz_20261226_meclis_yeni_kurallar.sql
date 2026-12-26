-- 26.12.2026 (Destek #3714, Ercan onayı): Meclis'in kanunla belirleyebileceği beş yeni konu.
--   Kural kanunu: vekilin parti değiştirme yasağı, ilk iş desteği, vekil devamsızlık sınırı, taşınma bekleme süresi.
--   Özel kanun: il kalkınma desteği (hazineden belediye kasasına, bir kez).
-- Başlangıç değerleri bugünkü kurallarla aynıdır; Meclis kanun geçirmeden hiçbir şey değişmez.
insert into oyun.duzenleme_tanim(kod, kapsam, ad, birim, varsayilan, min, max, adim, tur, aciklama, oyuncu, devlet, sira) values
 ('mv_gecis_gun', 'ulke', 'Vekilin parti değiştirme yasağı', 'gun', 0, 0, 30, 1, 'yaptirim',
  'Milletvekiliyken bir partiye katılan vekil, bu kadar gün geçmeden başka partiye katılamaz. 0 gün yasak yok demektir. Yalnız TBMM kanunla değiştirir.',
  'Yalnız milletvekillerini etkiler. Partisinden ayrılıp bağımsız kalmak her zaman serbesttir. Partisi kapanan, birleşen ya da ihraç edilen vekil beklemez.',
  'Hazineye etkisi yok.', 31),
 ('ilk_is', 'ulke', 'İlk iş desteği', 'tl', 0, 0, 25000, 1000, 'kolaylik',
  'Hayatında ilk kez bir şirkette işe giren oyuncuya devletin bir kez verdiği destek. 0 ₺ destek yok demektir. Yalnız TBMM kanunla değiştirir.',
  'İlk işindeki üçüncü mesaini tamamlayınca cüzdanına bir kez yatar. Kanundan önce çalışmış olanlara ve aynı cihazdaki ikinci hesaba ödenmez.',
  'Ülkede günde 5.000 kişinin ilk işine ödenir: her 10.000 ₺ hazineye günde 0,05 milyar ₺; memnuniyeti biraz artırır.', 32),
 ('mv_devamsiz_esik', 'ulke', 'Vekil devamsızlık sınırı', 'gun', 5, 3, 10, 1, 'yaptirim',
  'Son bir ay içinde bu kadar birleşim gününe katılmayan milletvekili hakkında devamsızlık dosyası açılır. Yalnız TBMM kanunla değiştirir.',
  'Yalnız milletvekillerini etkiler. Sınır düşerse önceki günlerdeki devamsızlıklar da sayılır. Dosya açılınca 48 saat içinde Meclis çalışmalarına dönen vekilin dosyası kapanır.',
  'Hazineye etkisi yok.', 33),
 ('il_bekleme', 'ulke', 'Taşınma bekleme süresi', 'gun', 30, 15, 45, 1, 'yaptirim',
  'Başka ile taşınan oyuncunun yeniden taşınabilmesi için geçmesi gereken gün. Yalnız TBMM kanunla değiştirir.',
  'Son taşındığın günden sayılır; kanundan önce taşınmış olanlar için de yeni süre geçerlidir.',
  'Hazineye etkisi yok.', 34)
on conflict (kod) do nothing;

-- Seçim süreci sürerken kabul edilen, seçimi etkileyen kurallar burada bekler.
create table if not exists oyun.duzenleme_bekleyen(
  kod text primary key references oyun.duzenleme_tanim(kod), deger numeric not null, kaynak text not null, ref_id bigint, zaman timestamptz not null);
-- (oyun.il_kalkinma başka bir tablodur: illerin gelişmişlik puanı.)
create table if not exists oyun.meclis_il_destek(
  kanun_id bigint primary key references oyun.kanunlar(id), il_id smallint not null references oyun.iller(id), istenen numeric not null, odenen numeric,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'odendi', 'odenemedi', 'iptal')), zaman timestamptz not null, odeme_at timestamptz);
create index if not exists meclis_il_destek_il on oyun.meclis_il_destek(il_id, odeme_at desc);
create table if not exists oyun.ilk_is_destek(
  user_id uuid primary key references oyun.profiller(id) on delete cascade, tutar numeric not null, hak_at timestamptz not null, odendi_at timestamptz);
alter table oyun.duzenleme_bekleyen enable row level security;
alter table oyun.meclis_il_destek enable row level security;
alter table oyun.ilk_is_destek enable row level security;
revoke all on oyun.duzenleme_bekleyen, oyun.meclis_il_destek, oyun.ilk_is_destek from public, anon, authenticated;

create or replace function oyun.duzenleme_uygula(p_kod text, p_deger numeric, p_kaynak text, p_ref bigint, t timestamp with time zone) returns boolean language plpgsql set search_path = '' as $f$
declare mevcut oyun.duzenlemeler;
begin
  select * into mevcut from oyun.duzenlemeler where kod = p_kod for update;
  if mevcut.kod is not null then
    if mevcut.kaynak = 'anayasa' and p_kaynak <> 'anayasa' then return false; end if;
    if mevcut.kaynak = 'kanun' and p_kaynak = 'kararname' then return false; end if;
  end if;
  /*SECIM_BEKLETME*/ -- Seçimi etkileyen kural seçim süreci sürerken değişmez; seçim bitince uygulanır.
  if p_kod in ('mv_gecis_gun', 'il_bekleme') then
    if p_kaynak <> 'anayasa' and exists (select 1 from oyun.duzenleme_bekleyen b where b.kod = p_kod and b.kaynak = 'anayasa' and b.ref_id is distinct from p_ref) then return false; end if;
    if oyun.baraj_kilit(t) then
      insert into oyun.duzenleme_bekleyen(kod, deger, kaynak, ref_id, zaman) values (p_kod, p_deger, p_kaynak, p_ref, t)
      on conflict (kod) do update set deger = excluded.deger, kaynak = excluded.kaynak, ref_id = excluded.ref_id, zaman = excluded.zaman;
      return true;
    end if;
    delete from oyun.duzenleme_bekleyen where kod = p_kod;
  end if;
  insert into oyun.duzenlemeler(kod, deger, kaynak, ref_id, zaman) values (p_kod, p_deger, p_kaynak, p_ref, t)
  on conflict (kod) do update set deger = excluded.deger, kaynak = excluded.kaynak, ref_id = excluded.ref_id, zaman = excluded.zaman;
  return true;
end $f$;

create or replace function oyun.duzenleme_engel(p_kod text, p_kaynak text) returns text language sql stable set search_path = '' as $f$
  select case when d.kaynak = 'anayasa' and p_kaynak <> 'anayasa'
                then 'Bu kural anayasada düzenlenmiş; ancak halk oylamasıyla yapılacak bir anayasa değişikliğiyle değiştirilebilir.'
              when p_kod = 'mulk_vergi_ulusal' and p_kaynak = 'kararname'
                then 'Haftalık mülk vergisi oranını yalnız TBMM kanunla değiştirebilir; kararnameyle değiştirilemez.'
              when p_kod = 'servet_vergisi' and p_kaynak = 'kararname'
                then 'Vergi yalnız kanunla konur ve değiştirilir (Anayasa m. 73). Servet vergisini yalnız TBMM kanunla değiştirebilir.'
              when p_kod in ('mv_gecis_gun', 'ilk_is', 'mv_devamsiz_esik', 'il_bekleme') and p_kaynak = 'kararname'
                then 'Bu kuralı yalnız TBMM kanunla değiştirebilir; kararnameyle değiştirilemez.'
              when p_kod in ('mv_gecis_gun', 'il_bekleme') and p_kaynak = 'kanun' and exists (select 1 from oyun.duzenleme_bekleyen b where b.kod = p_kod)
                then 'Bu kuralda kabul edilmiş bir değişiklik seçimin bitmesini bekliyor; o uygulanmadan yeni teklif verilemez.'
              when p_kod in ('mv_gecis_gun', 'ilk_is', 'mv_devamsiz_esik', 'il_bekleme') and p_kaynak = 'kanun' and d.zaman > oyun.simdi() - interval '7 days'
                then format('Bu kural 7 günde bir değişebilir. Yeni teklif %s tarihinden sonra verilebilir.', to_char((d.zaman + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
              when d.kaynak = 'kanun' and p_kaynak = 'kararname'
                then 'Bu konu Meclis tarafından kanunla düzenlenmiş; kanunla düzenlenen konuda cumhurbaşkanlığı kararnamesi çıkarılamaz.' end
  from (select 1) x left join oyun.duzenlemeler d on d.kod = p_kod
$f$;

-- ===== Taşınma bekleme süresi =====
create or replace function oyun.il_bekleme_gun(t timestamp with time zone) returns integer language sql stable set search_path = '' as $f$
  select least(oyun.duz('il_bekleme')::int,
               coalesce((select min(deger)::int from oyun.etkiler where tur = 'il_bekleme' and il_id is null and bas <= t and bit > t), oyun.duz('il_bekleme')::int))
$f$;

-- ===== Vekilin parti değiştirme yasağı =====
create or replace function oyun.mv_gecis_engeli(u uuid, t timestamp with time zone) returns text language plpgsql stable set search_path = '' as $f$
declare gun int := oyun.duz('mv_gecis_gun')::int; v_bas timestamptz; g record;
begin
  if gun <= 0 then return null; end if;
  select m.bas into v_bas from oyun.makamlar m where m.user_id = u and m.tur = 'mv' and m.bit is null limit 1;
  if v_bas is null then return null; end if;
  select x.zaman, x.yeni_parti into g from oyun.parti_gecis x
   where x.user_id = u and x.yeni_parti is not null and x.zaman >= v_bas and x.zaman > t - make_interval(days => gun) order by x.zaman desc, x.id desc limit 1;
  if g.zaman is null then return null; end if;
  -- Kapanan ya da birleşen partiden gelen ve son partisinden ihraç edilen vekil beklemez.
  if exists (select 1 from oyun.partiler pa where pa.id = g.yeni_parti and coalesce(pa.kapali, false)) then return null; end if;
  if exists (select 1 from oyun.parti_gecis e join oyun.partiler pa on pa.id = e.eski_parti where e.user_id = u and e.zaman = g.zaman and coalesce(pa.kapali, false)) then return null; end if;
  if exists (select 1 from oyun.pdk_yasak y where y.user_id = u and y.parti_id = g.yeni_parti and y.bit > t) then return null; end if;
  return format('Kanun gereği parti değiştiren milletvekili %s gün geçmeden başka partiye katılamaz. %s tarihinden sonra katılabilirsin. O zamana kadar partinde ya da bağımsız kalabilirsin.',
    gun, to_char((g.zaman + make_interval(days => gun)) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'));
end $f$;

-- ===== İlk iş desteği =====
create or replace function oyun.ilk_is_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); v numeric; h oyun.ilk_is_destek;
begin
  if tg_op = 'INSERT' then
    v := round(oyun.duz('ilk_is'));
    if v > 0 and not exists (select 1 from oyun.istihdam i where i.user_id = new.user_id and i.id <> new.id)
       and not exists (select 1 from oyun.ilk_is_destek d where d.user_id = new.user_id or d.user_id in (select oyun.bagli_hesaplar(new.user_id))) then
      insert into oyun.ilk_is_destek(user_id, tutar, hak_at) values (new.user_id, v, t);
      perform oyun.bildir(new.user_id, format('İlk işin hayırlı olsun! Üç mesaini tamamlayınca devletten %s ₺ ilk iş desteği alacaksın.', oyun.tl(v)), t);
    end if;
  elsif new.mesai_sayi > old.mesai_sayi then
    select * into h from oyun.ilk_is_destek where user_id = new.user_id and odendi_at is null for update;
    if h.user_id is not null and (select sum(i.mesai_sayi) from oyun.istihdam i where i.user_id = new.user_id) >= 3 then
      update oyun.ilk_is_destek set odendi_at = t where user_id = new.user_id;
      perform oyun.para_islem(new.user_id, h.tutar, 'hibe', 'Devletin ilk iş desteği (kanun)', t);
      perform oyun.bildir(new.user_id, format('Üçüncü mesaini tamamladın. Devlet cüzdanına %s ₺ ilk iş desteği yatırdı.', oyun.tl(h.tutar)), t);
    end if;
  end if;
  return null;
exception when others then
  perform oyun.tick_hata_yaz('ilk_is_tg', sqlerrm, new.user_id::text); return null;
end $f$;
drop trigger if exists ilk_is_destek on oyun.istihdam;
create trigger ilk_is_destek after insert or update of mesai_sayi on oyun.istihdam for each row execute function oyun.ilk_is_tg();

-- ===== İl kalkınma desteği =====
create or replace function oyun.il_kalkinma_sinir(p_il smallint) returns jsonb language plpgsql stable set search_path = '' as $f$
declare g numeric := oyun.il_gelir(p_il); k numeric; hz numeric; son timestamptz; en numeric; e text; t timestamptz := oyun.simdi();
begin
  select coalesce(kasa, 0) into k from oyun.il_durum where il_id = p_il;
  select hazine into hz from oyun.ulke where id = 1;
  if g is null or k is null then return jsonb_build_object('en_cok', 0, 'engel', 'İl bulunamadı.'); end if;
  -- İlin 30 günlük geliri (0,25–10 milyar arası), hazinenin %1'i ve kasanın 60 günlük gelir tavanı: hangisi küçükse.
  en := greatest(0, floor(least(greatest(0.25, least(10, 30 * g)), hz * 0.01, 60 * g - k) * 100) / 100);
  select max(coalesce(odeme_at, zaman)) into son from oyun.meclis_il_destek where il_id = p_il and durum in ('bekliyor', 'odendi');
  if son > t - interval '30 days' then
    e := format('Bu ile son 30 günde kalkınma desteği verildi. Yeni teklif %s tarihinden sonra verilebilir.', to_char((son + interval '30 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY'));
  elsif 60 * g - k < 0.05 then e := 'Bu belediyenin kasasında zaten 60 günlük gelirinden fazla para var; destek daha çok ihtiyacı olan illere verilir.';
  elsif en < 0.05 then e := 'Hazinede kalkınma desteği verecek kadar para yok.'; end if;
  return jsonb_build_object('en_cok', case when e is null then en else 0 end, 'tavan', en, 'engel', e, 'kasa', round(k, 2), 'gunluk_gelir', round(g, 3), 'hazine', round(hz, 1));
end $f$;

create or replace function public.il_kalkinma_onizle(p_il integer) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if p.id is null then raise exception 'Oturum açmalısın.'; end if;
  return oyun.il_kalkinma_sinir(p_il::smallint);
end $f$;

create or replace function public.il_kalkinma_teklif(p_il integer, p_tutar numeric, p_baslik text, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Bir il seçmelisin.'; end if;
  return jsonb_build_object('id', oyun.ozel_kanun_teklif(p, 'il_kalkinma:' || p_il, p_tutar, p_baslik, p_metin, oyun.simdi()));
end $f$;
revoke all on function public.il_kalkinma_onizle(integer), public.il_kalkinma_teklif(integer, numeric, text, text) from public, anon;
grant execute on function public.il_kalkinma_onizle(integer), public.il_kalkinma_teklif(integer, numeric, text, text) to authenticated, service_role;

create or replace function oyun.il_kalkinma_ode(p_kanun bigint, t timestamp with time zone) returns text language plpgsql set search_path = '' as $f$
declare x oyun.meclis_il_destek; s jsonb; v numeric; once numeric; sonra numeric; net numeric; ilad text; b uuid;
begin
  select * into x from oyun.meclis_il_destek where kanun_id = p_kanun for update;
  if x.kanun_id is null or x.durum <> 'bekliyor' then return null; end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  -- Belediye seçimi sürecinde belediyelere para aktarılmaz (bakanlık yardımıyla aynı kural).
  if oyun.bel_secim_kilidi(false) is not null then return 'Belediye seçimi süreci bitince ödenecek.'; end if;
  s := oyun.il_kalkinma_sinir(x.il_id);
  v := least(x.istenen, (s->>'tavan')::numeric);
  if v < 0.01 then
    update oyun.meclis_il_destek set durum = 'odenemedi', odeme_at = t where kanun_id = p_kanun;
    return 'Ödeme yapılamadı: belediyenin kasası ya da hazinenin durumu şartları karşılamıyor.';
  end if;
  perform oyun.hazine_kaydet('kalkinma', -v, format('%s Belediyesi kalkınma desteği (kanun)', ilad));
  select coalesce(kasa, 0) into once from oyun.il_durum where il_id = x.il_id for update;
  update oyun.il_durum set kasa = once + v where il_id = x.il_id returning kasa into sonra;
  net := sonra - once; -- eylem sürerken gelir kırpılır; destek eksilmesin
  if net > 0 and net < v - 0.0000001 then update oyun.il_durum set kasa = kasa + (v - net) * v / net where il_id = x.il_id; end if;
  insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman) values (x.il_id, 'bakanlik_yardim', v, 'Kalkınma desteği (Meclis kanunu)', t);
  update oyun.meclis_il_destek set durum = 'odendi', odenen = v, odeme_at = t where kanun_id = p_kanun;
  b := oyun.makam_sahibi('bel', null, x.il_id);
  if b is not null then perform oyun.bildir(b, format('Meclis''in kalkınma desteği kanunuyla belediyenin kasasına %s milyon ₺ yattı.', oyun.bm_sayi(v * 1000, 0)), t); end if;
  perform oyun.olay('belediye', format('Meclis kararıyla %s Belediyesine %s milyon ₺ kalkınma desteği ödendi.', ilad, oyun.bm_sayi(v * 1000, 0)), x.il_id, null, t);
  return format('Hazineden %s Belediyesine %s milyon ₺ ödendi.', ilad, oyun.bm_sayi(v * 1000, 0));
end $f$;

-- Seçim bitince bekleyen kuralları uygular, bekleyen il desteklerini öder.
create or replace function oyun.meclis_bekleyen_tick(t timestamp with time zone) returns void language plpgsql set search_path = '' as $f$
declare b oyun.duzenleme_bekleyen; x record; n text;
begin
  if exists (select 1 from oyun.duzenleme_bekleyen) and not oyun.baraj_kilit(t) then
    for b in select * from oyun.duzenleme_bekleyen loop
      delete from oyun.duzenleme_bekleyen where kod = b.kod;
      if oyun.duzenleme_uygula(b.kod, b.deger, b.kaynak, b.ref_id, t) then
        perform oyun.olay('meclis', format('Seçim bitti: %s artık %s.', (select ad from oyun.duzenleme_tanim where kod = b.kod), oyun.duz_yaz(b.kod, b.deger)), null, null, t);
      end if;
    end loop;
  end if;
  for x in select kanun_id from oyun.meclis_il_destek where durum = 'bekliyor' order by kanun_id limit 20 loop
    n := oyun.il_kalkinma_ode(x.kanun_id, t);
    if n is not null and exists (select 1 from oyun.meclis_il_destek where kanun_id = x.kanun_id and durum <> 'bekliyor') then
      update oyun.kanunlar set sonuc_metin = coalesce(sonuc_metin, '') || ' · ' || n where id = x.kanun_id;
    end if;
  end loop;
exception when others then perform oyun.tick_hata_yaz('meclis_bekleyen_tick', sqlerrm, null);
end $f$;

-- ===== Var olan işlevlerde yerinde yama =====
do $y$
declare
  yama jsonb := jsonb_build_array(
    jsonb_build_array('oyun.birim_yaz(numeric,text)', 'when ''saat'' then round(x)::text || '' saat''', 'when ''saat'' then round(x)::text || '' saat'' when ''gun'' then round(x)::text || '' gün'''),
    jsonb_build_array('oyun.kanun_konu_uyusmaz(text,jsonb,text)', 'when ''kumbara_saat'' then ''kumbara|maas''',
      'when ''kumbara_saat'' then ''kumbara|maas'' when ''mv_gecis_gun'' then ''parti|transfer|gecis'' when ''ilk_is'' then ''(^|[^a-z])is|istihdam|calis'' when ''mv_devamsiz_esik'' then ''devamsiz|katilma|yoklama|birlesim'' when ''il_bekleme'' then ''tasin|il deg|ikamet'''),
    jsonb_build_array('oyun.kanun_onlem_tg()', 'v->>''eylem'' in (''vergi'', ''borc_affi'')', 'v->>''eylem'' in (''vergi'', ''borc_affi'', ''il_kalkinma'')'),
    jsonb_build_array('oyun.kanun_konu(text,text,jsonb)', 'else ''baslik:''||', 'when v->>''eylem''=''il_kalkinma'' then ''il_kalkinma:''||coalesce(v->>''il_id'','''')
    else ''baslik:''||'),
    jsonb_build_array('oyun.kanun_resmi_baslik(text,jsonb)', 'elsif coalesce(v->>''ozel_tur'', v->>''eylem'') = ''borc_affi'' then', 'elsif v->>''eylem'' = ''il_kalkinma'' then
    r := format(''Kalkınma desteği: %s Belediyesine %s milyon ₺'', (select i.ad from oyun.iller i where i.id = (v->>''il_id'')::int), oyun.bm_sayi((v->>''deger'')::numeric * 1000, 0));
  elsif coalesce(v->>''ozel_tur'', v->>''eylem'') = ''borc_affi'' then'),
    jsonb_build_array('oyun.kanun_etkili_liste()', 'yeni vatandaş hibesi vb.)', 'yeni vatandaş hibesi, ilk iş desteği, vekilin parti değiştirme yasağı, vekil devamsızlık sınırı, taşınma süresi vb.), il kalkınma desteği'),
    jsonb_build_array('oyun.duzenleme_etki(text,numeric)', 'when ''yeni_hibe'' then (v - m) * 5000 / 1e9', 'when ''yeni_hibe'' then (v - m) * 5000 / 1e9 when ''ilk_is'' then (v - m) * 5000 / 1e9'),
    jsonb_build_array('oyun.duzenleme_etki(text,numeric)', 'when ''yeni_hibe'' then 0.04 * (v - m) / 1000', 'when ''yeni_hibe'' then 0.04 * (v - m) / 1000 when ''ilk_is'' then 0.04 * (v - m) / 1000'),
    jsonb_build_array('oyun.mevzuat_makro()', '+ 0.04 * oyun.duz(''yeni_hibe'') / 1000', '+ 0.04 * oyun.duz(''yeni_hibe'') / 1000 + 0.04 * oyun.duz(''ilk_is'') / 1000'),
    jsonb_build_array('oyun.ulke_hesap(oyun.ulke)', 'oyun.duz(''yeni_hibe'') * 5000 / 1e9', '(oyun.duz(''yeni_hibe'') + oyun.duz(''ilk_is'')) * 5000 / 1e9'),
    jsonb_build_array('oyun.mv_devamsizlik_tick()', 'select * into a from oyun.ayarlar where id = 1;', 'select * into a from oyun.ayarlar where id = 1;
  a.devamsizlik_esik := oyun.duz(''mv_devamsiz_esik'')::int; /*KANUN_ESIK*/'),
    jsonb_build_array('oyun.mv_devamsizlik_madde(oyun.gk_birlesim,oyun.gk_gundem,timestamptz)', '(select devamsizlik_esik from oyun.ayarlar where id = 1)', 'oyun.duz(''mv_devamsiz_esik'')::int'),
    jsonb_build_array('public.partiye_katil(bigint)', '  if mv then
    if exists (select 1 from oyun.pdk_yasak y', '  if oyun.mv_gecis_engeli(p.id, t) is not null then raise exception ''%'', oyun.mv_gecis_engeli(p.id, t); end if; /*MV_GECIS_YASAGI*/
  if mv then
    if exists (select 1 from oyun.pdk_yasak y'),
    jsonb_build_array('oyun.parti_kurucu_engel(oyun.profiller,timestamptz)', 'if oyun.uyari(p, t) is not null then return oyun.uyari(p, t); end if;', 'if oyun.uyari(p, t) is not null then return oyun.uyari(p, t); end if;
  if oyun.mv_gecis_engeli(p.id, t) is not null then return oyun.mv_gecis_engeli(p.id, t); end if; /*MV_GECIS_YASAGI*/'),
    jsonb_build_array('oyun.parti_ortak_engel(oyun.profiller,oyun.kurucu_basvuru,timestamptz)', 'if oyun.uyari(h, t) is not null then return oyun.uyari(h, t); end if;', 'if oyun.uyari(h, t) is not null then return oyun.uyari(h, t); end if;
  if oyun.mv_gecis_engeli(h.id, t) is not null then return oyun.mv_gecis_engeli(h.id, t); end if; /*MV_GECIS_YASAGI*/'),
    jsonb_build_array('oyun.ozel_kanun_teklif(oyun.profiller,text,numeric,text,text,timestamptz)', '  else
    raise exception ''Geçersiz özel kanun.'';', '  elsif p_eylem ~ ''^il_kalkinma:[0-9]+$'' then
    veri := oyun.il_kalkinma_sinir(split_part(p_eylem, '':'', 2)::smallint);
    if veri->>''engel'' is not null then raise exception ''%'', veri->>''engel''; end if;
    p_deger := round(p_deger, 2);
    if p_deger is null or p_deger < 0.05 or p_deger > (veri->>''en_cok'')::numeric then
      raise exception ''Destek tutarı bu il için 50 milyon ₺ ile % milyon ₺ arasında olmalı.'', oyun.bm_sayi((veri->>''en_cok'')::numeric * 1000, 0);
    end if;
    veri := jsonb_build_object(''eylem'', ''il_kalkinma'', ''il_id'', split_part(p_eylem, '':'', 2)::int, ''deger'', p_deger);
  else
    raise exception ''Geçersiz özel kanun.'';'),
    jsonb_build_array('oyun.kanun_yururluk(bigint,timestamptz,text)', '  elsif k.tur=''serbest'' and k.veri->>''eylem''=''vergi'' then', '  elsif k.tur=''serbest'' and k.veri->>''eylem''=''il_kalkinma'' then /*IL_KALKINMA*/
    insert into oyun.meclis_il_destek(kanun_id,il_id,istenen,zaman) values (k.id,(k.veri->>''il_id'')::smallint,(k.veri->>''deger'')::numeric,t) on conflict do nothing;
    p_not:=coalesce(p_not,'''')||coalesce('' ''||oyun.il_kalkinma_ode(k.id,t),'''');
    update oyun.kanunlar set sonuc_metin=p_not where id=k.id;

  elsif k.tur=''serbest'' and k.veri->>''eylem''=''vergi'' then'),
    jsonb_build_array('oyun.kanun_yururluk(bigint,timestamptz,text)', 'Ancak kural bu arada anayasaya bağlandığı için uygulanamadı.'' where id=k.id;
    end if;', 'Ancak kural bu arada anayasaya bağlandığı için uygulanamadı.'' where id=k.id;
    elsif exists(select 1 from oyun.duzenleme_bekleyen b where b.ref_id=k.id and b.kod=k.veri->>''kod'') then
      p_not:=coalesce(p_not,'''')||'' Seçim süreci sürdüğü için bu kural seçim bitince uygulanacak.'';
      update oyun.kanunlar set sonuc_metin=p_not where id=k.id;
    end if;'),
    jsonb_build_array('oyun.kanun_iptal_et(bigint,timestamptz)', '  elsif k.tur = ''duzenleme'' then', '  elsif k.veri->>''eylem'' = ''il_kalkinma'' then
    update oyun.meclis_il_destek set durum = ''iptal'' where kanun_id = k.id and durum = ''bekliyor'';
    geri := case when found then ''Destek ödenmeden iptal edildi.'' else ''Ödenmiş destek geri alınmaz.'' end;
  elsif k.tur = ''duzenleme'' then
    delete from oyun.duzenleme_bekleyen where ref_id = k.id;'),
    jsonb_build_array('oyun.kanun_tick(timestamptz)', '  -- seçim döneminde kabul edilen baraj, seçim bitince uygulanır', '  perform oyun.meclis_bekleyen_tick(t); /*MECLIS_BEKLEYEN*/
  -- seçim döneminde kabul edilen baraj, seçim bitince uygulanır'));
  y jsonb; d text;
begin
  for y in select * from jsonb_array_elements(yama) loop
    d := pg_get_functiondef((y->>0)::regprocedure);
    if position(y->>2 in d) > 0 then continue; end if; -- daha önce uygulanmış
    if (length(d) - length(replace(d, y->>1, ''))) / length(y->>1) <> 1 then raise exception 'yama yeri bulunamadı: % · %', y->>0, left(y->>1, 80); end if;
    execute replace(d, y->>1, y->>2);
  end loop;
end $y$;
