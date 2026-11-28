-- 28.11.2026 — YÜK KALKANI + SOHBET / ANA EKRAN HIZLANDIRMA (canlıda 28.11 gecesi uygulandı; depo eşitlemesi)
--
-- Neden: 28.11 akşamı (MV + CB ön seçim sonucu, 22.30) ~145 çevrimiçi oyuncuda sunucu işlemcisi yine doldu;
-- giriş ekranı "Yükleniyor…" / "Bağlantı sorunu"nda kaldı. Ölçülen kök nedenler:
--   1) sohbet_grup_kesfet: sohbet listesi her yenilendiğinde çağrılıyor; grup başına bütün mesaj dizinini tarıyordu
--      (çağrı başına ~200.000 blok, yük anında sunucu zamanının %46'sı).
--   2) canli_sinyal_gorur (Realtime görünürlük kuralı): her sohbet mesajında her abone için 11 kanal türünün hepsi
--      çözülüyordu (kontrol başına 2,8 ms; Türkiye Meydanı'na yazılan tek mesaj ~100 abonede ~0,3 sn işlemci).
--   3) Okunmamış sayımı (durum + rozetler + sohbet_ozet): okuma imleci eski olan kanalda bütün mesaj tablosu taranıyordu.
--   4) denge_paneli: her açılışta bütün oyuncuların serveti; gorevlerim: oyuncunun mesajları için 15 tam tablo taraması.
--   5) durum: seçim takvimi (seçim başına ayrı işlev çağrısı) + gelir hesabı her yenilemede baştan.
--
-- Bu dosya:
--   A) Yukarıdaki okuma yollarını aynı sonucu verecek şekilde ucuzlatır (her biri canlıda yüzlerce oyuncuda
--      eski sonuçla karşılaştırılarak doğrulandı).
--   B) YÜK KALKANI'nı kurar: sunucu 10 sn'de bir kendi yükünü ölçer (oyun.yuk_nabiz -> oyun.yuk_durum).
--      Kademe 0 (sakin): hiçbir şey değişmez. Kademe 1/2 (yoğun / çok yoğun): sohbet listesi, okunmamış rozetleri ve
--      seçim takvimi kısa süre aynı yanıtı döndürür (oyun.kalkan_yanit). Oyuncunun kendi işlemi (okuma, oy, adaylık,
--      özel mesaj, grup üyeliği) "imza"yı değiştirir ve yanıt hemen yeniden hesaplanır.
--      Seçim saatlerinde (sandık kapanmadan 10 dk önce -> sonuçtan 25 dk sonra) kademe kendiliğinden en az 1 olur.
--
-- SIRA: listenin EN SONUNDA kalmalı. sohbet_ozet, sohbet_okunmamis, canli_sinyal_gorur, sohbet_grup_kesfet, ozel_liste,
-- rozetler, durum, denge_paneli, gelir_hesap ve cuzdan_ozet'i yeniden yazan / yamalayan bütün dosyalardan sonra gelir.
--
-- SARMALAYICILAR (önemli): public.sohbet_ozet, public.ozel_liste ve public.sohbet_grup_kesfet artık ince birer
-- sarmalayıcıdır (gövdelerinde "/* yuk_kalkani */" işareti vardır); asıl hesap oyun.<ad>_asil işlevindedir.
--   * oyun._yama bir sarmalayıcıya uygulanırsa kendiliğinden asıl gövdeye yönlenir (aşağıda).
--   * Bu üç işlevden birini canlıda "create or replace" ile yeniden yazarsan hemen ardından
--       select oyun.kalkan_kur();
--     çağır: yeni gövdeyi _asil'e kopyalar, hızlandırma yamalarını ve sarmalayıcıyı yeniden kurar.
--   * Bu dosyada tam gövdesi yazılı işlevlere (sohbet_grup_kesfet, ozel_liste, sohbet_okunmamis, canli_sinyal_gorur,
--     cuzdan_ozet, durum_takvim) yeni alan eklenecekse BURADA ekle; yoksa bu dosya eski gövdeyi geri getirir.
--   * oyun.durum_takvim, oyun.secim_ozet_takvim'in tek sorguya açılmış hâlidir; oraya alan eklenirse buraya da ekle.
--
-- Zamanlama: 'yuk-nabiz' saniyelik pg_cron işidir (10 sn). oyun.zamanlayici_adim dakikalık çalıştığı için bu iş
-- bilerek ayrı tutuldu.
--
-- İzleme:   select * from oyun.yuk_durum;   select * from oyun.yuk_gecmis order by zaman desc limit 50;
-- Elle:     update oyun.yuk_durum set elle = 2;   -- kalkanı zorla aç (0: zorla kapat, null: otomatik)

set local check_function_bodies = off;

-- =====================================================================================================
-- 0) Yama yardımcısı: sarmalayıcıya gelen yama asıl gövdeye yönlenir
-- =====================================================================================================
create or replace function oyun._yama(p_fn text, p_desen text, p_yeni text, p_isaret text, p_duz boolean default false)
returns boolean language plpgsql set search_path to '' as $yama$
declare d text; y text; r regprocedure := to_regprocedure(p_fn); asil regprocedure;
begin
  if r is null then raise warning 'yama atlandı (işlev yok): %', p_fn; return false; end if;
  d := pg_get_functiondef(r);
  -- 28.11.2026 yük kalkanı: işlev bir sarmalayıcıysa yama asıl gövdeye (oyun.<ad>_asil) uygulanır.
  if position('/* yuk_kalkani */' in d) > 0 then
    select to_regprocedure('oyun.' || quote_ident(p.proname || '_asil') || '(' || oidvectortypes(p.proargtypes) || ')')
      into asil from pg_proc p where p.oid = r;
    if asil is not null then r := asil; d := pg_get_functiondef(r); end if;
  end if;
  if position(p_isaret in d) > 0 then return false; end if;
  y := case when p_duz then replace(d, p_desen, p_yeni) else regexp_replace(d, p_desen, p_yeni, 'i') end;
  if y = d then raise warning 'yama atlandı (ifade bulunamadı): % [%]', p_fn, p_isaret; return false; end if;
  execute y;
  return true;
end $yama$;
revoke all on function oyun._yama(text,text,text,text,boolean) from public;

-- =====================================================================================================
-- 1) Dizinler
-- =====================================================================================================
-- Görevler ekranı oyuncunun kendi mesajlarını sayarken bütün mesaj tablosunu 15 kez tarıyordu.
create index if not exists mesajlar_kullanici_zaman on oyun.mesajlar (user_id, zaman);
create index if not exists ib_vadesiz_user_idx on oyun.ib_vadesiz (user_id);

-- =====================================================================================================
-- 2) Denge paneli: oyuncunun kendi serveti için artık bütün oyuncuların serveti hesaplanmaz
--    (oyun.net_servet_tablo ile aynı formül, tek kişi; en zengin 150 oyuncuda birebir aynı sonuç).
-- =====================================================================================================
create or replace function oyun.net_servet_kisi(p_user uuid)
returns table(user_id uuid, nakit numeric, hisse numeric, mulk numeric, toplam numeric)
language sql stable security definer set search_path to '' as $fn$
  with n as (
    select p.id,
        coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0)
      + coalesce((select b.vadesiz from oyun.banka_musteri b where b.user_id = p.id), 0)
      + coalesce((select sum(v.anapara) from oyun.vadeli v where v.user_id = p.id and v.durum = 'acik'), 0)
      + coalesce((select sum(i.bakiye) from oyun.ib_vadesiz i where i.user_id = p.id), 0)
      + coalesce((select sum(m.anapara) from oyun.banka_mevduat m where m.user_id = p.id and not m.kapandi), 0) nakit,
        coalesce((select sum(m.bedel) from oyun.mulkler m where m.user_id = p.id), 0) mulk,
        coalesce((select sum(o.pay / 100.0 * oyun.sirket_deger(s.id))
                    from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id
                   where o.user_id = p.id and s.aktif), 0) hisse
    from oyun.profiller p where p.id = p_user and not p.yasakli)
  select n.id, round(n.nakit), round(n.hisse), round(n.mulk), round(n.nakit + n.hisse + n.mulk) from n
$fn$;
revoke all on function oyun.net_servet_kisi(uuid) from public, anon, authenticated;

select oyun._yama('public.denge_paneli()',
  $d$select * into ben from oyun.net_servet_tablo() z where z.user_id = p.id;$d$,
  $y$select * into ben from oyun.net_servet_kisi(p.id) z;$y$,
  'net_servet_kisi', true);

-- =====================================================================================================
-- 3) Canlı sinyal görünürlük kuralı (Realtime her sinyalde her abone için çalıştırır)
--    Kanal türü anahtarın başından bellidir; yalnız o tür çözülür. 23.280 kontrolde eski sonuçla birebir aynı.
-- =====================================================================================================
create or replace function oyun.canli_sinyal_gorur(p_anahtar text) returns boolean
language plpgsql stable security definer set search_path to '' as $fn$
declare p oyun.profiller; kod text; eid bigint; u uuid := auth.uid(); bas text;
begin
 if u is null or p_anahtar is null then return false; end if;
 if p_anahtar like 'kutu:%' then return p_anahtar = 'kutu:' || u::text; end if;
 if p_anahtar ~ '^(miting|secim|yayin|muzayede|kursu|halk):' then return true; end if;
 if p_anahtar like 'eylem:%' then
  begin eid := substr(p_anahtar, 7)::bigint; exception when others then return false; end;
  return oyun.sokak_sohbet_uye(eid);
 end if;
 if p_anahtar ~ '^sohbet:og:[0-9]{1,18}$' then
  return oyun.sgrup_uye_mi(substr(p_anahtar, 11)::bigint, u);
 end if;
 if p_anahtar like 'sohbet:%' then
  select * into p from oyun.profiller where id = u;
  if p.id is null then return false; end if;
  kod := substr(p_anahtar, 8);
  bas := split_part(kod, ':', 1);
  if bas not in ('genel','il','belediye','parti','duyuru','yonetim','ittifak','meclis','grup','divan','kabine') then return false; end if;
  return coalesce(oyun.kanal_coz(p, bas) = kod, false);
 end if;
 return false;
end $fn$;

-- =====================================================================================================
-- 4) Yük kalkanı altyapısı
-- =====================================================================================================
create table if not exists oyun.yuk_durum (
  id smallint primary key default 1 check (id = 1),
  seviye smallint not null default 0,     -- 0 sakin, 1 yoğun, 2 çok yoğun
  olcum numeric,                          -- ortalama eşzamanlı istek
  yavas integer,                          -- 1 saniyeyi aşan istek sayısı
  sakin smallint not null default 0,      -- art arda sakin ölçüm sayısı
  pencere boolean not null default false, -- seçim saati aralığı
  elle smallint,                          -- yönetici sabitlerse (null: otomatik)
  zaman timestamptz not null default now()
);
create unlogged table if not exists oyun.kalkan_yanit (
  user_id uuid not null,
  anahtar text not null,
  imza text not null default '',
  veri jsonb,
  zaman timestamptz not null default clock_timestamp(),
  primary key (user_id, anahtar)
);
create table if not exists oyun.yuk_gecmis (
  zaman timestamptz not null default now(),
  seviye smallint not null,
  olcum numeric,
  yavas integer,
  pencere boolean
);
create index if not exists yuk_gecmis_zaman on oyun.yuk_gecmis (zaman desc);
alter table oyun.yuk_durum enable row level security;
alter table oyun.kalkan_yanit enable row level security;
alter table oyun.yuk_gecmis enable row level security;
revoke all on oyun.yuk_durum, oyun.kalkan_yanit, oyun.yuk_gecmis from anon, authenticated;
insert into oyun.yuk_durum(id) values (1) on conflict (id) do nothing;

create or replace function oyun.yuk_seviye() returns integer
language plpgsql stable set search_path to '' as $fn$
declare d record;
begin
  select y.elle, y.seviye, y.zaman into d from oyun.yuk_durum y where y.id = 1;
  if not found then return 0; end if;
  if d.elle is not null then return d.elle; end if;
  if d.zaman > now() - interval '60 seconds' then return d.seviye; end if;
  return 1;  -- ölçüm bir dakikadır gelmiyorsa (sunucu ölçemeyecek kadar meşgul olabilir) korumalı tarafta kal
end $fn$;

create or replace function oyun.yuk_nabiz() returns integer
language plpgsql security definer set search_path to '' as $fn$
declare a int; y int; top numeric := 0; ymax int := 0; i int; olc numeric; sev int; d oyun.yuk_durum; pen boolean; yeni int; sak int;
begin
  for i in 1..3 loop
    perform pg_stat_clear_snapshot();
    select count(*) filter (where s.state = 'active'),
           count(*) filter (where s.state = 'active' and clock_timestamp() - s.query_start > interval '1 second')
      into a, y from pg_stat_activity s where s.usename = 'authenticator';
    top := top + a; ymax := greatest(ymax, y);
    if i < 3 then perform pg_sleep(0.7); end if;
  end loop;
  olc := round(top / 3, 1);
  -- Sunucu 2 çekirdekli: ortalama 4 eşzamanlı istek "iki kat dolu" demektir.
  sev := case when ymax >= 6 or olc >= 10 then 2 when ymax >= 2 or olc >= 4 then 1 else 0 end;
  -- Seçim saatleri: sandık kapanmadan 10 dk önce başlar, sonuçtan 25 dk sonra biter; bu aralıkta en az 1. kademe.
  pen := exists (select 1 from oyun.secimler s
                  where s.oy_bit is not null
                    and now() >= s.oy_bit - interval '10 minutes'
                    and now() <= coalesce(s.sonuc_at, s.oy_bit) + interval '25 minutes'
                    and not coalesce(s.sonuc ? 'iptal', false));
  if pen then sev := greatest(sev, 1); end if;
  select * into d from oyun.yuk_durum where id = 1;
  if not found then
    insert into oyun.yuk_durum(id, seviye, olcum, yavas, sakin, pencere, zaman) values (1, sev, olc, ymax, 0, pen, now())
    on conflict (id) do nothing;
    return sev;
  end if;
  if sev >= d.seviye then yeni := sev; sak := 0;
  elsif d.sakin >= 2 then yeni := d.seviye - 1; sak := 0;   -- üç sakin ölçümden sonra bir kademe iner
  else yeni := d.seviye; sak := d.sakin + 1; end if;
  if pen then yeni := greatest(yeni, 1); end if;
  update oyun.yuk_durum set seviye = yeni, olcum = olc, yavas = ymax, sakin = sak, pencere = pen, zaman = now() where id = 1;
  if yeni is distinct from d.seviye then
    insert into oyun.yuk_gecmis(seviye, olcum, yavas, pencere) values (yeni, olc, ymax, pen);
  end if;
  return yeni;
end $fn$;

create or replace function oyun.kalkan_oku(p_user uuid, p_anahtar text, p_imza text, p_sn numeric) returns jsonb
language plpgsql stable set search_path to '' as $fn$
declare r jsonb;
begin
  if p_user is null or p_sn is null or p_sn <= 0 then return null; end if;
  select k.veri into r from oyun.kalkan_yanit k
   where k.user_id = p_user and k.anahtar = p_anahtar and k.imza = coalesce(p_imza, '')
     and k.zaman > clock_timestamp() - make_interval(secs => p_sn::double precision);
  return r;
end $fn$;

create or replace function oyun.kalkan_yaz(p_user uuid, p_anahtar text, p_imza text, p_veri jsonb) returns void
language plpgsql set search_path to '' as $fn$
begin
  if p_user is null or p_veri is null then return; end if;
  insert into oyun.kalkan_yanit(user_id, anahtar, imza, veri, zaman)
  values (p_user, p_anahtar, coalesce(p_imza, ''), p_veri, clock_timestamp())
  on conflict (user_id, anahtar) do update set imza = excluded.imza, veri = excluded.veri, zaman = excluded.zaman;
exception when others then
  null;  -- salt-okunur işlemde ya da kilit çakışmasında önbelleği atla; yanıt yine döner
end $fn$;

revoke all on function oyun.yuk_seviye(), oyun.yuk_nabiz(), oyun.kalkan_oku(uuid, text, text, numeric), oyun.kalkan_yaz(uuid, text, text, jsonb) from public, anon, authenticated;

-- =====================================================================================================
-- 5) Okunmamış sohbet sayacı (durum + rozetler her çağrıda kullanır)
--    Sayım kanal dizininden ve yalnız son 3 günün mesajları içinde; kanal listesi oyuncu başına 60 sn tutulur
--    (il, parti ya da grup üyeliği değişince yenilenir); bütün kanallar tek sorguda. 300 oyuncuda aynı sonuç.
-- =====================================================================================================
create or replace function oyun.sohbet_okunmamis(p oyun.profiller) returns integer
language plpgsql stable set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $fn$
declare t timestamptz := oyun.simdi(); alt bigint; kanallar text[]; toplam int := 0; v_eng uuid[]; imza text; o jsonb;
begin
  -- Son 3 günün ilk mesaj kimliği: sayım bu sınırdan itibaren, kanal dizini üzerinden yapılır.
  select m.id into alt from oyun.mesajlar m where m.zaman > t - interval '3 days' order by m.zaman limit 1;
  if alt is null then return 0; end if;
  imza := coalesce(p.il_id::text, '') || ':' || coalesce(p.parti_id::text, '') || ':'
       || (select count(*) from oyun.sohbet_grup_uye x where x.user_id = p.id and x.aktif)::text;
  o := oyun.kalkan_oku(p.id, 'kanallar', imza, 60);
  if o is not null and jsonb_typeof(o) = 'array' then
    select array_agg(x) into kanallar from jsonb_array_elements_text(o) x;
  else
    select array_agg(distinct z.c) into kanallar
    from (select oyun.kanal_coz(p, x.kod) c
          from unnest(array['genel','il','belediye','parti','duyuru','yonetim','ittifak','meclis','grup','divan','kabine']::text[]) x(kod)
          union all
          select 'og:' || g.id from oyun.sohbet_grup_uye x join oyun.sohbet_grup g on g.id = x.grup_id
           where x.user_id = p.id and x.aktif and not g.kapali) z
    where z.c is not null;
    perform oyun.kalkan_yaz(p.id, 'kanallar', imza, coalesce(to_jsonb(kanallar), '[]'::jsonb));
  end if;
  if kanallar is null then return 0; end if;
  v_eng := array(select e.engellenen from oyun.engellemeler e where e.engelleyen = p.id);
  -- zaman koşulları bilerek "+ interval '0'" ile yazıldı: planlayıcı zaman dizinine sapmasın, (kanal, id) dizininden okusun.
  select coalesce(sum(x.n), 0)::int into toplam
  from unnest(kanallar) k(c)
  left join oyun.kanal_okuma r on r.user_id = p.id and r.kanal = k.c
  cross join lateral (
    select count(*) n from (
      select 1 from oyun.mesajlar m
      where m.kanal = k.c
        and m.id > greatest(coalesce(r.son_id, 0), alt - 1)
        and m.user_id <> p.id and not m.gizli
        and m.zaman + interval '0' <= t and m.zaman + interval '0' > t - interval '3 days'
        and m.user_id <> all (v_eng)
      order by m.id desc limit 100) q) x;
  return toplam;
end $fn$;

-- =====================================================================================================
-- 6) Okunmamış sayıları kalkandan geçer (ana ekran ve rozetler aynı kaydı paylaşır)
-- =====================================================================================================
create or replace function oyun.kalkan_okunmamis(p oyun.profiller) returns jsonb
language plpgsql set search_path to '' as $fn$
declare sev int := oyun.yuk_seviye(); sn numeric := case sev when 0 then 0 when 1 then 30 else 60 end; imza text; r jsonb;
begin
  if sn > 0 then
    imza := coalesce((select s.rev from public.canli_sinyal s where s.anahtar = 'kutu:' || p.id::text), 0)::text
         || ':' || coalesce((select sum(o.son_id) from oyun.kanal_okuma o where o.user_id = p.id), 0)::text
         || ':' || coalesce(extract(epoch from p.bildirim_okundu)::text, '');
    r := oyun.kalkan_oku(p.id, 'okunmamis', imza, sn);
    if r is not null then return r; end if;
  end if;
  r := oyun.okunmamis(p);
  if sn > 0 then perform oyun.kalkan_yaz(p.id, 'okunmamis', imza, r); end if;
  return r;
end $fn$;
revoke all on function oyun.kalkan_okunmamis(oyun.profiller) from public, anon, authenticated;

create or replace function public.rozetler() returns jsonb
language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $fn$
begin
  return oyun.kalkan_okunmamis(oyun.profilim());
end $fn$;

-- =====================================================================================================
-- 7) Ana ekrandaki seçim takvimi
--    oyun.secim_ozet_takvim ile birebir aynı ifadeler, ama seçim başına ayrı işlev çağrısı yerine tek sorguda
--    (500 oyuncuda, 155'i partisiz, eski sonuçla aynı). Yoğunlukta 45/90 sn kalkandan döner.
-- =====================================================================================================
create or replace function oyun.durum_takvim(p oyun.profiller, t timestamptz) returns jsonb
language plpgsql stable set search_path to '' as $fn$
begin
  return coalesce((
    select jsonb_agg(
      jsonb_build_object(
        'id', s.id, 'tur', s.tur, 'donem', s.donem, 'asama', v.a,
        'basvuru_bas', s.basvuru_bas, 'basvuru_bit', s.basvuru_bit,
        'oy_bas', s.oy_bas, 'oy_bit', s.oy_bit, 'sonuc_at', s.sonuc_at, 'goreve_bas', s.goreve_bas,
        'ara', s.ara, 'hedef_il_id', s.hedef_il_id,
        'hedef_il_ad', (select i.ad from oyun.iller i where i.id = s.hedef_il_id),
        'hedef_parti_id', s.hedef_parti_id,
        'hedef_parti', oyun.parti_json(s.hedef_parti_id),
        'ara_neden', s.ara_neden,
        'adayim', exists(select 1 from oyun.adaylar x where x.secim_id = s.id and x.user_id = p.id),
        'bagimsiz_adayim', case when v.bagimsiz then exists(
            select 1 from oyun.adaylar x where x.secim_id = w.hedef and x.user_id = p.id and x.parti_id is null)
          else false end,
        'bagimsiz_hedef_secim_id', case when v.bagimsiz then w.hedef end,
        'bagimsiz_ucret', case when v.bagimsiz then greatest(0, w.ucret - round(w.ucret * oyun.duz('aday_destek') / 100)) end,
        'bagimsiz_acik', case when s.tur='cb_on' and p.parti_id is not null and s.durum='bekliyor'
            and s.basvuru_bas is not null and t>=s.basvuru_bas and t<s.basvuru_bit and oyun.gercekci_siyaset()
          then not oyun.cb_parti_aday_gosterebilir(p.parti_id,s.donem) else false end,
        'cb_bagimsiz', case when s.tur='cb_on' and s.durum='bekliyor' then (
          select jsonb_build_object(
            'adayim', exists(select 1 from oyun.adaylar ba where ba.secim_id=bh.id and ba.user_id=p.id and ba.parti_id is null),
            'kampanyam', exists(select 1 from oyun.cb_bagimsiz_kampanya bk where bk.secim_id=bh.id and bk.aday=p.id and bk.durum='imza' and bk.bit>t))
          from oyun.secimler bh where bh.donem=s.donem and bh.tur='cb' limit 1) end,
        'cb_imza', case when s.tur='cb' and s.durum='bekliyor' and t<s.oy_bas then (
          select jsonb_build_object('on_secim_id', bo.id,
            'acik', (select count(*) from oyun.cb_bagimsiz_kampanya bk where bk.secim_id=s.id and bk.durum='imza' and bk.bit>t),
            'son', (select max(bk.bit) from oyun.cb_bagimsiz_kampanya bk where bk.secim_id=s.id and bk.durum='imza' and bk.bit>t),
            'kampanyam', exists(select 1 from oyun.cb_bagimsiz_kampanya bk where bk.secim_id=s.id and bk.aday=p.id and bk.durum='imza' and bk.bit>t))
          from oyun.secimler bo where bo.donem=s.donem and bo.tur='cb_on' limit 1) end,
        'oy_verdim', oyun.oy_verdim_mi(s, p),
        'oy_engeli', case when v.a = 'oy' then oyun.oy_engeli(p, s) end,
        'katilim', case when s.durum <> 'bekliyor' or t >= s.oy_bas
          then (select count(*) from oyun.oylar o where o.secim_id = s.id) end
      )
      order by coalesce(s.basvuru_bas,s.oy_bas), oyun.oncelik(s.tur)
    )
    from oyun.secimler s
    cross join lateral (select oyun.asama(s, t) as a, (p.parti_id is null and s.tur in ('mv_on','bel_on','cb_on')) as bagimsiz) v
    cross join lateral (select case when v.bagimsiz then oyun.bagimsiz_hedef_secim(s.id) end as hedef,
                               case when v.bagimsiz then oyun.aday_ucreti(null, s.tur, p.il_id) end as ucret) w
    where coalesce(s.goreve_bas,s.sonuc_at) >= t - interval '3 days'
      and coalesce(s.basvuru_bas,s.oy_bas) <= t + interval '40 days'
      and not coalesce(s.sonuc ? 'iptal', false)
      and (
        not s.ara
        or s.tur in ('cb','cb2')
        or (s.ara and s.ara_neden = 'erken_secim' and s.tur in ('mv_on','mv'))
        or s.hedef_il_id = p.il_id
        or s.hedef_parti_id = p.parti_id
      )
  ), '[]'::jsonb);
end $fn$;

create or replace function oyun.kalkan_takvim(p oyun.profiller, t timestamptz) returns jsonb
language plpgsql set search_path to '' as $fn$
declare sev int := oyun.yuk_seviye(); sn numeric := case sev when 0 then 0 when 1 then 45 else 90 end;
        imza text; r jsonb; ids bigint[]; mvon boolean;
begin
  if sn > 0 then
    select md5(coalesce(string_agg(s.id::text || s.durum
               || case when s.basvuru_bas is not null and t >= s.basvuru_bas then 'b' else '' end
               || case when s.basvuru_bit is not null and t >= s.basvuru_bit then 'B' else '' end
               || case when t >= s.oy_bas then 'o' else '' end
               || case when t >= s.oy_bit then 'O' else '' end
               || case when s.sonuc_at is not null and t >= s.sonuc_at then 's' else '' end, ',' order by s.id), '')),
           array_agg(s.id),
           coalesce(bool_or(s.tur = 'mv_on' and s.durum = 'bekliyor' and t >= s.oy_bas and t < s.oy_bit), false)
      into imza, ids, mvon
      from oyun.secimler s
     where coalesce(s.goreve_bas, s.sonuc_at) >= t - interval '3 days'
       and coalesce(s.basvuru_bas, s.oy_bas) <= t + interval '40 days';
    if mvon then
      sn := 0;  -- çoklu tercihli ön seçim oylaması sürerken takvim hep taze hesaplanır
    else
      imza := coalesce(imza, '') || ':' || coalesce(p.il_id::text, '') || ':' || coalesce(p.parti_id::text, '')
           || ':' || (select count(*) from oyun.adaylar a where a.user_id = p.id and a.secim_id = any(coalesce(ids, '{}'::bigint[])))::text
           || ':' || (select count(*) from oyun.oylar o where o.secmen = p.id)::text;
      r := oyun.kalkan_oku(p.id, 'takvim', imza, sn);
      if r is not null then return r; end if;
    end if;
  end if;
  r := oyun.durum_takvim(p, t);
  if sn > 0 then perform oyun.kalkan_yaz(p.id, 'takvim', imza, r); end if;
  return r;
end $fn$;
revoke all on function oyun.durum_takvim(oyun.profiller, timestamptz), oyun.kalkan_takvim(oyun.profiller, timestamptz) from public, anon, authenticated;

select oyun._yama('public.durum()',
  $d$'okunmamis',\s*oyun\.okunmamis\(p\),$d$,
  $y$'okunmamis', oyun.kalkan_okunmamis(p),$y$,
  'kalkan_okunmamis');
-- Desenin ilk niceleyicisi bilerek açgözsüz (\s*?): PostgreSQL'de ifadenin tamamı ilk niceleyicinin tercihine uyar; böylece eşleşme
-- takvim alanının KENDİ kapanışında biter ve ileride araya girecek başka "…), '[]'::jsonb)," alanlarını yutmaz (canlı gövdede sınandı).
-- Not: oyun.secim_ozet_takvim yalnız migrations/20261023_secim_gecesi_yuk_azaltma.sql içinde tanımlı (birleştirme listesinde yok);
-- durum o işlevi çağırmıyorsa bu yama uyarıyla atlanır, durum eskisi gibi çalışır.
select oyun._yama('public.durum()',
  $d$'takvim',\s*?coalesce\(\(\s*select jsonb_agg\(\s*oyun\.secim_ozet_takvim\(s,\s*p,\s*t\).*?\),\s*'\[\]'::jsonb\),$d$,
  $y$'takvim', oyun.kalkan_takvim(p, t),$y$,
  'kalkan_takvim');

-- =====================================================================================================
-- 8) Ana ekranın cüzdan özeti: saatlik net gelir oyuncu başına 60 sn tutulur; birikmiş maaş her çağrıda
--    o andaki süreyle çarpılır (300 oyuncuda eski sonuçla birebir aynı). gelir_hesap çıktısına yuvarlanmamış
--    saatlik net ('net_ham') eklenir; mevcut anahtarlar değişmez.
-- =====================================================================================================
select oyun._yama('oyun.gelir_hesap(uuid,timestamptz)',
  $d$'reklam_odul', round(maas * 2));$d$,
  $y$'reklam_odul', round(maas * 2), 'net_ham', net);$y$,
  'net_ham', true);

create or replace function oyun.cuzdan_ozet(u uuid, t timestamptz) returns jsonb
language plpgsql set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $fn$
declare c oyun.cuzdan; g jsonb; bugun date := (t at time zone 'Europe/Istanbul')::date; imza text; o jsonb; net numeric; kap numeric; saat numeric;
begin
  select * into c from oyun.cuzdan where user_id = u;
  if c.user_id is null or c.gun is distinct from (oyun.simdi() at time zone 'Europe/Istanbul')::date then
    c := oyun.cuzdanim(u);
  end if;
  imza := bugun::text || ':' || coalesce(c.seri::text, '') || ':' || coalesce(c.seri_gun::text, '');
  o := oyun.kalkan_oku(u, 'gelir', imza, 60);
  if o is null or o -> 'net' is null or o -> 'kap' is null or jsonb_typeof(o -> 'net') <> 'number' or jsonb_typeof(o -> 'kap') <> 'number' then
    g := oyun.gelir_hesap(u, t);
    perform oyun.kalkan_yaz(u, 'gelir', imza, jsonb_build_object('net', coalesce(g -> 'net_ham', g -> 'saatlik' -> 'net'), 'kap', g -> 'kapasite'));
    return jsonb_build_object('para', c.para, 'birikmis', g -> 'birikmis', 'dolu', g -> 'dolu',
                              'gunun_ilki', c.seri_gun is distinct from bugun);
  end if;
  net := (o ->> 'net')::numeric; kap := (o ->> 'kap')::numeric;
  saat := least(kap, greatest(0, extract(epoch from (t - c.son_toplama)) / 3600));
  return jsonb_build_object('para', c.para, 'birikmis', round(net * saat), 'dolu', saat >= kap,
                            'gunun_ilki', c.seri_gun is distinct from bugun);
end $fn$;

-- =====================================================================================================
-- 9) Sohbet listesi üçlüsünün hızlı gövdeleri (aşağıda _asil'e kopyalanıp sarmalanır)
-- =====================================================================================================
-- Açık grup keşfi: son etkinlik kanal dizininden tek satır (eskiden grup başına bütün mesaj dizini taranıyordu),
-- üye/çevrimiçi sayıları tek geçişte, ayrıntı yalnız listelenecek gruplar için.
create or replace function public.sohbet_grup_kesfet(p_ara text default null, p_limit integer default 30)
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $fn$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); q text := nullif(btrim(coalesce(p_ara, '')), '');
  lim int := least(greatest(coalesce(p_limit, 30), 1), 60); liste jsonb; bek jsonb; desen text;
begin
  if q is not null then desen := '%' || replace(replace(q, '%', ''), '_', '') || '%'; end if;
  select coalesce(jsonb_agg(z.j order by z.sira desc, z.id desc), '[]'::jsonb) into liste from (
    select y.id, y.sira,
           jsonb_build_object('id', y.id, 'ad', y.ad, 'kurucu', y.kad, 'kurucu_parti', oyun.parti_json(y.parti_id),
             'uye_sayisi', y.n, 'cevrimici', y.cev, 'olusturma', y.olusturma,
             'istek', i.durum, 'istek_zaman', i.zaman,
             'son_etkinlik', (select m.zaman from oyun.mesajlar m where m.kanal = 'og:' || y.id and not m.gizli order by m.id desc limit 1)) j
    from (
      select s.id, s.ad, s.olusturma, pr.kad, pr.parti_id, coalesce(u.n, 0) n, coalesce(u.cev, 0) cev,
             coalesce(u.n, 0) * 10 + coalesce(u.cev, 0) * 25 sira
      from oyun.sohbet_grup s
      join oyun.profiller pr on pr.id = s.kurucu
      left join (select x.grup_id, count(*)::int n, count(*) filter (where p2.son_gorulme > t - interval '5 minutes')::int cev
                 from oyun.sohbet_grup_uye x join oyun.profiller p2 on p2.id = x.user_id
                 where x.aktif group by x.grup_id) u on u.grup_id = s.id
      where not s.kapali and s.herkese_acik
        and not exists (select 1 from oyun.sohbet_grup_uye x where x.grup_id = s.id and x.user_id = p.id and x.aktif)
        and not exists (select 1 from oyun.engellemeler e where e.engelleyen = s.kurucu and e.engellenen = p.id)
        and not exists (select 1 from oyun.engellemeler e where e.engelleyen = p.id and e.engellenen = s.kurucu)
        and (desen is null or s.ad ilike desen or pr.kad ilike desen)
      order by sira desc, s.id desc
      limit lim
    ) y
    left join lateral (select i.durum, i.zaman from oyun.sohbet_grup_istek i
                       where i.user_id = p.id and i.grup_id = y.id order by i.id desc limit 1) i on true
  ) z;
  select coalesce(jsonb_object_agg(s.id::text, x.n), '{}'::jsonb) into bek
  from oyun.sohbet_grup s
  cross join lateral (select count(*)::int n from oyun.sohbet_grup_istek i where i.grup_id = s.id and i.durum = 'bekliyor') x
  where s.kurucu = p.id and not s.kapali and x.n > 0;
  return jsonb_build_object('gruplar', liste, 'bekleyen', bek,
    'istek_toplam', (select coalesce(sum(v::int), 0) from jsonb_each_text(bek) e(k, v)),
    'benim_bekleyen', (select count(*) from oyun.sohbet_grup_istek i join oyun.sohbet_grup s on s.id = i.grup_id where i.user_id = p.id and i.durum = 'bekliyor' and not s.kapali));
end $fn$;

-- Özel mesaj listesi: konuşma başına okunmamış sayısı tek geçişte (eskiden konuşma başına bütün mesajlar yeniden taranıyordu).
create or replace function public.ozel_liste() returns jsonb
language sql security definer set search_path to 'oyun', 'public', 'pg_temp' as $fn$
  with ben as (select oyun.ben() id),
  m as (
    select o.id, o.alici, o.okundu,
           case when o.gonderen = (select id from ben) then o.alici else o.gonderen end diger
    from oyun.ozel o where (o.gonderen = (select id from ben) or o.alici = (select id from ben)) and not o.gizli
  ),
  g as (
    select m.diger, max(m.id) son_id,
           count(*) filter (where m.alici = (select id from ben) and not m.okundu) okunmamis
    from m group by m.diger
  )
  select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'parti', oyun.parti_json(pr.parti_id), 'unvan', oyun.unvan(pr.id),
           'son', s.metin, 'zaman', s.zaman, 'benden', s.gonderen = (select id from ben),
           'okunmamis', g.okunmamis,
           'okundu', s.okundu, 'son_id', s.id, 'aktif', oyun.aktif_yazi(pr.son_gorulme)) order by s.id desc), '[]'::jsonb)
  from g join oyun.ozel s on s.id = g.son_id join oyun.profiller pr on pr.id = g.diger
  where not oyun.engelli((select id from ben), g.diger)
$fn$;

-- =====================================================================================================
-- 10) Sarmalama: asıl gövdeyi oyun.<ad>_asil'e kopyalar, public'teki adı kalkan sarmalayıcısı yapar
-- =====================================================================================================
create or replace function oyun._kalkan_asil(p_fn text, p_yeni_ad text) returns boolean
language plpgsql set search_path to '' as $fn$
declare r regprocedure := to_regprocedure(p_fn); d text; sema text; ad text; eski text; kon int;
begin
  if r is null then raise warning 'kalkan atlandı (işlev yok): %', p_fn; return false; end if;
  d := pg_get_functiondef(r);
  if position('/* yuk_kalkani */' in d) > 0 then return false; end if;  -- zaten sarmalayıcı: asıl gövde yerinde duruyor
  select n.nspname, p.proname into sema, ad from pg_proc p join pg_namespace n on n.oid = p.pronamespace where p.oid = r;
  eski := 'FUNCTION ' || quote_ident(sema) || '.' || quote_ident(ad) || '(';
  kon := position(eski in d);
  if kon = 0 then raise warning 'kalkan atlandı (başlık bulunamadı): %', p_fn; return false; end if;
  execute overlay(d placing 'FUNCTION oyun.' || quote_ident(p_yeni_ad) || '(' from kon for length(eski));
  execute format('revoke all on function oyun.%I(%s) from public, anon, authenticated', p_yeni_ad, pg_get_function_identity_arguments(r));
  return true;
end $fn$;
revoke all on function oyun._kalkan_asil(text, text) from public, anon, authenticated;

-- Tekrar çalıştırılabilir kurulum. public.sohbet_ozet / ozel_liste / sohbet_grup_kesfet canlıda yeniden yazılırsa
-- ardından "select oyun.kalkan_kur();" çağrılır.
create or replace function oyun.kalkan_kur() returns void
language plpgsql set search_path to '' as $kur$
begin
  perform oyun._kalkan_asil('public.sohbet_ozet()', 'sohbet_ozet_asil');
  perform oyun._kalkan_asil('public.ozel_liste()', 'ozel_liste_asil');
  perform oyun._kalkan_asil('public.sohbet_grup_kesfet(text,integer)', 'sohbet_grup_kesfet_asil');

  -- Sohbet listesi asıl gövdesine hızlandırma yamaları (işaretli; ifade bulunamazsa uyarıyla atlanır, liste yine doğru çalışır):
  -- okunmamış sayımı kanal dizininden ve son 3 günün mesajları içinde; engel listesi çağrı başına bir kez. 316 oyuncuda aynı sonuç.
  -- Yamalar birbirine bağlıdır (değişken tanımı -> ilk değer -> kullanım); önceki yerleşmediyse sonraki uygulanmaz.
  if to_regprocedure('oyun.sohbet_ozet_asil()') is not null then
    perform oyun._yama('oyun.sohbet_ozet_asil()', $d$cev int; kilit text; g record;$d$, $y$cev int; kilit text; g record; v_alt bigint; v_eng uuid[];$y$, 'v_alt bigint', true);
    if position('v_alt bigint' in pg_get_functiondef(to_regprocedure('oyun.sohbet_ozet_asil()'))) > 0 then
      perform oyun._yama('oyun.sohbet_ozet_asil()', $d$begin\s+foreach kod in array$d$, $y$begin
  select m.id into v_alt from oyun.mesajlar m where m.zaman > t - interval '3 days' order by m.zaman limit 1;
  v_eng := array(select e.engellenen from oyun.engellemeler e where e.engelleyen = p.id);
  foreach kod in array$y$, 'into v_alt');
    end if;
    if position('into v_alt' in pg_get_functiondef(to_regprocedure('oyun.sohbet_ozet_asil()'))) > 0 then
      perform oyun._yama('oyun.sohbet_ozet_asil()', $d$m.id > coalesce(imlec, 0) and$d$, $y$m.id > greatest(coalesce(imlec, 0), v_alt - 1) and$y$, 'v_alt - 1', true);
      perform oyun._yama('oyun.sohbet_ozet_asil()', $d$and m.zaman <= t and m.zaman > t - interval '3 days' and (m.gorevli or not oyun.engelli(p.id, m.user_id)) limit 100) x;$d$,
        $y$and m.zaman + interval '0' <= t and m.zaman + interval '0' > t - interval '3 days' and (m.gorevli or m.user_id <> all (v_eng)) order by m.id desc limit 100) x;$y$, 'order by m.id desc limit 100', true);
      perform oyun._yama('oyun.sohbet_ozet_asil()', $d$and m.zaman <= t and (m.gorevli or not oyun.engelli(p.id, m.user_id)) order by m.id desc limit 1;$d$,
        $y$and m.zaman <= t and (m.gorevli or coalesce(m.user_id <> all (v_eng), true)) order by m.id desc limit 1;$y$, 'coalesce(m.user_id <> all (v_eng), true)', true);
    end if;
  end if;

  if to_regprocedure('oyun.sohbet_ozet_asil()') is not null then
    execute $w$
create or replace function public.sohbet_ozet() returns jsonb
language plpgsql security definer set search_path to '' as $fn$
/* yuk_kalkani */
-- Sarmalayıcı. Asıl hesap: oyun.sohbet_ozet_asil(). Yoğunlukta (kademe 1/2) 15/30 sn aynı yanıt döner;
-- oyuncu bir kanalı okuyunca ya da grup üyeliği değişince imza değişir, liste hemen yenilenir.
declare u uuid := auth.uid(); sev int := oyun.yuk_seviye(); sn numeric := case sev when 0 then 0 when 1 then 15 else 30 end; imza text; r jsonb;
begin
  if sn > 0 and u is not null then
    imza := coalesce((select sum(o.son_id) from oyun.kanal_okuma o where o.user_id = u), 0)::text
         || ':' || (select count(*) from oyun.sohbet_grup_uye x where x.user_id = u and x.aktif)::text;
    r := oyun.kalkan_oku(u, 'sohbet_ozet', imza, sn);
    if r is not null then return r; end if;
  end if;
  r := oyun.sohbet_ozet_asil();
  if sn > 0 and u is not null then perform oyun.kalkan_yaz(u, 'sohbet_ozet', imza, r); end if;
  return r;
end $fn$;
    $w$;
  end if;

  if to_regprocedure('oyun.ozel_liste_asil()') is not null then
    execute $w$
create or replace function public.ozel_liste() returns jsonb
language plpgsql security definer set search_path to '' as $fn$
/* yuk_kalkani */
-- Sarmalayıcı. Asıl hesap: oyun.ozel_liste_asil(). Özel mesaj kutusu değişmedikçe (kutu sinyalinin sayacı aynıyken)
-- liste yeniden hesaplanmaz; karşı tarafın çevrimiçi/unvan bilgisi en çok 30 sn (yoğunlukta 60/120 sn) eski olabilir.
declare u uuid := auth.uid(); sev int := oyun.yuk_seviye(); sn numeric := case sev when 0 then 30 when 1 then 60 else 120 end; imza text; r jsonb;
begin
  if u is not null then
    imza := coalesce((select s.rev from public.canli_sinyal s where s.anahtar = 'kutu:' || u::text), 0)::text
         || ':' || (select count(*) from oyun.engellemeler e where e.engelleyen = u)::text;
    r := oyun.kalkan_oku(u, 'ozel_liste', imza, sn);
    if r is not null then return r; end if;
  end if;
  r := oyun.ozel_liste_asil();
  if u is not null then perform oyun.kalkan_yaz(u, 'ozel_liste', imza, r); end if;
  return r;
end $fn$;
    $w$;
  end if;

  if to_regprocedure('oyun.sohbet_grup_kesfet_asil(text,integer)') is not null then
    execute $w$
create or replace function public.sohbet_grup_kesfet(p_ara text default null, p_limit integer default 30) returns jsonb
language plpgsql security definer set search_path to '' as $fn$
/* yuk_kalkani */
-- Sarmalayıcı. Asıl hesap: oyun.sohbet_grup_kesfet_asil(). Aramasız liste 20 sn (yoğunlukta 60/180 sn) aynı kalır;
-- oyuncunun kendi üyeliği, isteği ya da kurduğu gruplara gelen istekler değişince imza değişir, liste hemen yenilenir.
declare u uuid := auth.uid(); sev int := oyun.yuk_seviye(); sn numeric := case sev when 0 then 20 when 1 then 60 else 180 end; imza text; r jsonb; anahtar text;
begin
  -- yalnız uygulamanın kullandığı liste boyları (30, 60) önbelleğe girer; anahtar sayısı oyuncu başına sınırlı kalır
  if u is not null and nullif(btrim(coalesce(p_ara, '')), '') is null and coalesce(p_limit, 30) in (30, 60) then
    anahtar := 'kesfet:' || coalesce(p_limit, 30)::text;
    imza := (select count(*) from oyun.sohbet_grup_uye x where x.user_id = u and x.aktif)::text
         || ':' || coalesce((select max(i.id) from oyun.sohbet_grup_istek i where i.user_id = u), 0)::text
         || ':' || (select count(*) from oyun.sohbet_grup_istek i where i.user_id = u and i.durum = 'bekliyor')::text
         || ':' || (select count(*) from oyun.sohbet_grup s join oyun.sohbet_grup_istek i on i.grup_id = s.id and i.durum = 'bekliyor'
                     where s.kurucu = u and not s.kapali)::text;
    r := oyun.kalkan_oku(u, anahtar, imza, sn);
    if r is not null then return r; end if;
  end if;
  r := oyun.sohbet_grup_kesfet_asil(p_ara, p_limit);
  if anahtar is not null then perform oyun.kalkan_yaz(u, anahtar, imza, r); end if;
  return r;
end $fn$;
    $w$;
  end if;
end $kur$;
revoke all on function oyun.kalkan_kur() from public, anon, authenticated;

select oyun.kalkan_kur();

set local check_function_bodies = on;

-- =====================================================================================================
-- 11) Yük ölçümü: 10 saniyede bir (pg_cron saniyelik zamanlama; yalnız Supabase'de pg_cron varsa)
-- =====================================================================================================
do $zaman$
begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    if not exists (select 1 from cron.job where jobname = 'yuk-nabiz') then
      perform cron.schedule('yuk-nabiz', '10 seconds', 'select oyun.yuk_nabiz()');
    end if;
  end if;
exception when others then
  raise notice 'yük nabzı zamanlanamadı: %', sqlerrm;
end
$zaman$;
