-- 04.12.2026 · YENİ OYUNCU YOLCULUĞU
-- Ölçüm (26.11–03.12 kayıtları): onaylanan her 100 hesabın 13–20'si oyuna hiç girmiyor (onay ekranında bırakıyor),
-- girenlerin ~%12'si ilk 15 dakikada çıkıyor, ertesi gün dönen %40. Dönenler ile bırakanlar arasındaki fark:
-- ek işi bitirme %71/%14, portre+biyografi %63/%20, sohbet %75/%34, parti %69/%33.
--   1) İlk adımlar: kolay kazanımlar öne (maaş → ek iş → anket → partiler → sohbet → portre → oy); ek iş adımı
--      BAŞLATINCA tamam; "İlk oyunu kullan" notu gerçek kurala (oyun.oy_engeli) göre ve sıradaki sandığın tarihiyle.
--      (Eski not oyun.uyari'den geliyordu: "Hesabın en az 3 günlük olmalı." Oy için gerçek kural sandık açılışından 24 saat önce.)
--   2) Karşılama kartları: amaç / ilk 5 dakika / yarın / takıldığında.
--   3) Yaşam döngüsü bildirimleri: ilk saat, 2. gün, 3. gün, oy hakkı, 3 gündür yok (uygulama içi + telefon).
--   4) Sohbette soru soran yeni oyuncuya rehber cevabı (özel bildirim + kanalda kısa yanıt).
--   5) Onay bekleyen başvuru sahibinin cihazı kaydedilebilir; onay anında "Başvurun onaylandı" telefon bildirimi.
--      (Ekranı mağaza sürümüyle; eski uygulamada hiçbir şey değişmez.)
-- Kapatmak: update oyun.yeni_oyuncu_ayar set yolculuk_aktif = false, soru_aktif = false, onay_push = false where id;
-- zz_20261202_yeni_oyuncu_tutma, zz_20261202_push_acilis ve zz_20261204_ogretici_gorevler'den SONRA.

alter table oyun.yeni_oyuncu_ayar
  add column if not exists yolculuk_aktif boolean not null default true,
  add column if not exists yolculuk_bas timestamptz,
  add column if not exists soru_aktif boolean not null default true,
  add column if not exists soru_gun integer not null default 7,
  add column if not exists soru_gunluk integer not null default 3,
  add column if not exists soru_kanal_dk integer not null default 2,
  add column if not exists onay_push boolean not null default true;
update oyun.yeni_oyuncu_ayar set yolculuk_bas = now() where id and yolculuk_bas is null;

-- 🧭 ile başlayan rehber bildirimleri telefona ayrı (başlıklı) gider; genel "kişisel" bildirim olarak ikinci kez gitmesin.
update oyun.push_ayar
   set dusuk_oncelik = regexp_replace(dusuk_oncelik, '\)$', '|🧭)')
 where id = 1 and dusuk_oncelik like '^(%)' and dusuk_oncelik not like '%🧭%';

/* ---------- 0) Yardımcılar ---------- */
create or replace function oyun.yo_secim_ad(s oyun.secimler)
returns text language sql stable set search_path to '' as $$
  select case s.tur when 'bel' then 'Belediye başkanlığı seçimi' when 'mv' then 'Genel seçim (milletvekili)'
                    when 'cb' then 'Cumhurbaşkanlığı seçimi' when 'cb2' then 'Cumhurbaşkanlığı seçimi 2. tur' else 'Seçim' end
         || ' · ' || oyun.tr_tarih_saat(s.oy_bas)
$$;

-- Telefon bildirimi: günlük kişisel kotadan bağımsız, anahtar başına bir kez; gece sessiz saatine uyar.
create or replace function oyun.yo_push(u uuid, p_anahtar text, p_baslik text, p_govde text, p_veri jsonb default null, p_sessiz boolean default true)
returns boolean language plpgsql security definer set search_path to '' as $$
declare ertele timestamptz;
begin
  if u is null or not oyun.push_acik() then return false; end if;
  if not exists (select 1 from oyun.cihazlar c where c.user_id = u) then return false; end if;
  if not coalesce((select (p.bildirim_ayar ->> 'kisisel')::boolean from oyun.profiller p where p.id = u and not p.yasakli), false) then return false; end if;
  if exists (select 1 from oyun.push_kuyruk k where k.user_id = u and k.anahtar = p_anahtar) then return false; end if;
  if p_sessiz then ertele := oyun.push_sessiz_bitis(); end if;
  insert into oyun.push_kuyruk (user_id, tur, anahtar, gonder_at, baslik, govde, veri)
  values (u, 'yolculuk', p_anahtar, ertele, left(p_baslik, 80), left(p_govde, 180), coalesce(p_veri, '{"ekran":"gundem"}'::jsonb));
  return true;
end $$;

-- Uygulama içi bildirim (🧭) + telefon bildirimi; anahtar başına oyuncuya yalnız bir kez.
create or replace function oyun.yo_bildir(u uuid, p_anahtar text, p_metin text, p_baslik text, p_govde text, p_veri jsonb default null, p_sessiz boolean default true)
returns boolean language plpgsql security definer set search_path to '' as $$
begin
  if u is null then return false; end if;
  insert into oyun.akilli_bildirim (user_id, anahtar, zaman) values (u, p_anahtar, oyun.simdi()) on conflict do nothing;
  if not found then return false; end if;
  perform oyun.bildir(u, '🧭 ' || p_metin, oyun.simdi());
  perform oyun.yo_push(u, p_anahtar, p_baslik, p_govde, p_veri, p_sessiz);
  return true;
end $$;

/* ---------- 1) İlk adımlar: sıra, metin, gerçek oy kuralı ---------- */
create or replace function oyun.rehber_durum(p oyun.profiller, t timestamptz)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare d jsonb := oyun.ilk_uc_gorev(p); u text; ek boolean; anket boolean; oy boolean; adimlar jsonb;
  s oyun.secimler; sayac int := 0; e text; oy_not text; oy_neden text;
begin
  u := coalesce(oyun.uyari(p, t), oyun.ilk_uc_gorev_engel(p));
  -- 04.12.2026: adım, iş BAŞLATILINCA tamamdır (ilk iş 10 dk sürer, ücreti kendiliğinden yatar); oyuncu beklemeden sıradaki adıma geçer.
  ek := exists (select 1 from oyun.ek_is_kayit k where k.user_id = p.id);
  anket := exists (select 1 from oyun.haftalik_anket_oy a where a.user_id = p.id);
  oy := exists (select 1 from oyun.oylar o where o.secmen = p.id);
  -- 04.12.2026: oy notu gerçek kuraldan (oyun.oy_engeli): hesabın sandık açılışından önce yeterince eski olması yeter.
  if not oy then
    for s in select * from oyun.secimler x
              where x.durum = 'bekliyor' and x.oy_bit > t and x.tur in ('bel', 'mv', 'cb', 'cb2')
                and (x.hedef_il_id is null or x.hedef_il_id = p.il_id)
              order by x.oy_bas limit 3 loop
      sayac := sayac + 1;
      e := oyun.oy_engeli(p, s);
      if e is null then
        oy_neden := case when sayac = 1 then 'Sıradaki sandık: ' else 'İlk oy kullanabileceğin sandık: ' end || oyun.yo_secim_ad(s) || '. '
                 || case when s.oy_bas <= t then 'Sandık şu an açık. ' when sayac = 1 then 'Oy hakkın hazır. ' else '' end;
        exit;
      elsif sayac = 1 then
        oy_not := e;
      end if;
    end loop;
  end if;
  adimlar := jsonb_build_array(
    jsonb_build_object('kod','maas','ad','Maaşını topla','tamam',(d->>'maas')::boolean,'cekirdek',true,
      'neden','Nerede: Gündem''in en üstündeki Maaş kumbarası kartında Topla''ya bas. Tek dokunuş: para ve +1 kıdem. Her gün topla; 10 kıdemde Vatandaş olur, şirket kurma hakkını açarsın.'),
    jsonb_build_object('kod','ek_is','ad','Bir ek iş başlat (10 dakikada biter)','tamam',ek,'cekirdek',true,
      'neden','Nerede: Gündem''de kumbaranın altındaki Ek İşler. Bir iş seç ve başlat; beklemene gerek yok. İlk işin 10 dakika sürer, ilk 3 gününde ücretler süre dolunca kendiliğinden yatar. O sürerken sıradaki adıma geç. Günde 5 hak, 00.00''da yenilenir.' /*yo_ekis*/),
    jsonb_build_object('kod','anket','ad','Ankette tarafını söyle','tamam',anket,'cekirdek',true,
      'neden','Nerede: Git düğmesi doğrudan açar. Tek dokunuş: bu hafta hangi partiyi destekliyorsun? Sonuçlar herkese açık yayınlanır; partiler bu ankete bakar.'),
    -- 02.12.2026 (Ercan): partiye katılmak ZORUNLU değil, oyuncu bağımsız kalabilir. Adım "partileri incele"dir;
    -- Partiler ekranını açmak (ipucu kaydı) ya da bir partiye katılmak tamamlar. Başlangıç ödülü için şart değildir.
    jsonb_build_object('kod','parti','ad','Partileri incele (istersen katıl)',
      'tamam', p.parti_id is not null or coalesce(p.rehber->'ipucu', '[]'::jsonb) ?| array['parti','parti_bakti'],'cekirdek',false,
      'neden','Zorunlu değil; bağımsız da kalabilirsin. Nerede: alt menüde ortadaki Menü › Partiler. Partilerin ideolojisine bak; katılmak istersen partinin sayfasındaki "Partiye katıl" düğmesine bas. Ücretsiz, sonra değiştirebilirsin. Partide sohbet, ön seçim ve kurultay açılır.'),
    jsonb_build_object('kod','sohbet','ad','Sohbette bir selam yaz' /*yo_sohbet*/,'tamam',(d->>'kahve')::boolean,'cekirdek',true,
      'neden','Nerede: alt menüde Sohbet › Türkiye (genel sohbet). "Selam, yeni geldim" yazman yeter; oyuncular seni karşılar. İl kahvesi ya da parti sohbeti de sayılır. Parti içi seçimlerde (ön seçim, kurultay) oy için de gerekir.' /*yo_sohbet2*/),
    jsonb_build_object('kod','kimlik','ad','Portreni seç, kendini iki cümleyle tanıt','tamam',(d->>'kimlik')::boolean,'cekirdek',true,
      'neden','Nerede: alt menüde ortadaki Menü › Profilim › Portre ve biyografi. Bir portre seç; biyografiye "Ankaralı öğretmenim, eğitim için siyasetteyim" gibi iki cümle yaz. Oyuncular seni böyle tanır; parti içi seçimlerde oy için de gerekir.'),
    jsonb_build_object('kod','oy','ad','İlk oyunu kullan','tamam',oy,'cekirdek',false,'not',oy_not,
      'neden', coalesce(oy_neden, '') || 'Nerede: Gündem''in en üstündeki Sandık; seçim takvimi ve sonuçlar da orada. Her oy +3 kıdem kazandırır. Ödül için şart değil; ilk seçimini kaçırma.'));
  return jsonb_build_object('adimlar', adimlar, 'engel', u, 'oy_gorevleri', d,
    'cekirdek_bitti', not exists (select 1 from jsonb_array_elements(adimlar) x where (x->>'cekirdek')::boolean and not (x->>'tamam')::boolean),
    'bitti', not exists (select 1 from jsonb_array_elements(adimlar) x where not (x->>'tamam')::boolean));
end $$;

/* ---------- 2) Karşılama kartları ("Başlık | açıklama") ---------- */
insert into oyun.uygulama_ayar (anahtar, deger, aciklama, herkese_acik, guncelleme) values
  ('rehber_kart_1', to_jsonb('Türkiye''yi oyuncular yönetiyor | Burada bot yok. Cumhurbaşkanından belediye başkanına her makamda gerçek bir oyuncu oturuyor ve her ay seçim var. Hedefin söz sahibi olmak: oy ver, partinde yüksel, aday ol. Siyaset istemezsen şirket kur, avukat ya da gazeteci ol.'::text),
     'Yeni oyuncu karşılaması · 1. kart (Başlık | açıklama)', false, now()),
  ('rehber_kart_2', to_jsonb('İlk 5 dakikan: 5 kısa adım | Maaşını topla, bir ek iş başlat, ankette tarafını söyle, sohbete selam yaz, portreni seç. Ana sayfadaki "İlk adımların" kartı sırayla gösterir ve seni oraya götürür; bitirince başlangıç ödülünü alırsın.'::text),
     'Yeni oyuncu karşılaması · 2. kart (Başlık | açıklama)', false, now()),
  ('rehber_kart_3', to_jsonb('Yarın yine gel | Her gün topladığın maaş +1 kıdem getirir. 2. ve 3. gün dönüş ödülü cüzdanına kendiliğinden yatar. İlk oy kullanacağın sandığın tarihi "İlk adımların" kartında yazar; 10 kıdemde Vatandaş olup şirket kurabilirsin.'::text),
     'Yeni oyuncu karşılaması · 3. kart (Başlık | açıklama)', false, now()),
  ('rehber_kart_4', to_jsonb('Takıldığında | Ortadaki Menü bütün bölümleri açar; arama kutusuna "parti" ya da "şirket" yaz, seni oraya götürür. Sohbete sorunu yaz: sık sorulanların cevabı sana bildirim olarak gelir. Adım adım anlatım için Instagram hesabımızdaki “Yeni Başlayanlar Rehberi” videosuna bak.'::text),
     'Yeni oyuncu karşılaması · 4. kart (Başlık | açıklama)', false, now())
on conflict (anahtar) do update set deger = excluded.deger, guncelleme = excluded.guncelleme;

/* ---------- 3) Yaşam döngüsü bildirimleri ---------- */
create or replace function oyun.yeni_oyuncu_yolculuk_tick()
returns integer language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; t timestamptz := oyun.simdi();
  bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
  h int := extract(hour from (oyun.simdi() at time zone 'Europe/Istanbul'))::int;
  pr oyun.profiller; s oyun.secimler; n int := 0; d jsonb; kalan int; odul numeric; m text; bulundu boolean;
  oy_saat int := coalesce((select x.oy_min_hesap_saat from oyun.ayarlar x where x.id = 1), 24);
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.yolculuk_aktif, false) or a.yolculuk_bas is null then return 0; end if;
  odul := greatest(coalesce((select x.rehber_odul from oyun.ayarlar x where x.id = 1), 0), 0);

  -- (a) İlk saat: oyuna girdi, ilk adımları yarım bıraktı, 15+ dakikadır yok
  for pr in select x.* from oyun.profiller x
     where x.olusturma >= greatest(a.yolculuk_bas, t - interval '90 minutes') and x.olusturma <= t - interval '30 minutes'
       and x.son_gorulme > x.olusturma + interval '30 seconds' and x.son_gorulme < t - interval '15 minutes'
       and not x.yasakli and not coalesce(x.yonetici, false)
       and not exists (select 1 from oyun.akilli_bildirim b where b.user_id = x.id and b.anahtar = 'yo_h1')
     limit 200 loop
    begin
      d := oyun.rehber_durum(pr, t);
      select count(*) into kalan from jsonb_array_elements(d->'adimlar') x where (x->>'cekirdek')::boolean and not (x->>'tamam')::boolean;
      if kalan > 0 and odul > 0 and not (coalesce(pr.rehber, '{}'::jsonb) ? 'odul') then
        if oyun.yo_bildir(pr.id, 'yo_h1',
             format('Başlangıç ödülüne %s kısa adım kaldı: hepsi birkaç dakika. Gündem''deki "İlk adımların" kartı sırayla gösterir; bitirince %s ₺ cüzdanına yatar.', kalan, oyun.tl(odul)),
             format('%s ₺ başlangıç ödülün bekliyor', oyun.tl(odul)),
             format('İlk adımlardan %s tanesi kaldı; hepsi birkaç dakika. Bitir, ödülünü al.', kalan)) then n := n + 1; end if;
      else
        insert into oyun.akilli_bildirim (user_id, anahtar, zaman) values (pr.id, 'yo_h1', t) on conflict do nothing;
      end if;
    exception when others then raise warning 'yolculuk h1: %', sqlerrm; end;
  end loop;

  if h between 12 and 21 then
    -- (b) 2. gün: dün kaydoldu, bugün henüz girmedi
    if a.donus2 > 0 then
      for pr in select x.* from oyun.profiller x
         where x.olusturma >= a.bas and (x.olusturma at time zone 'Europe/Istanbul')::date = bugun - 1
           and x.son_gorulme > x.olusturma + interval '30 seconds'
           and not x.yasakli and not coalesce(x.yonetici, false)
           and (select count(*) from oyun.oyuncu_aktif_gun g where g.user_id = x.id) = 1
           and not exists (select 1 from oyun.oyuncu_aktif_gun g where g.user_id = x.id and g.gun = bugun)
           and not exists (select 1 from oyun.akilli_bildirim b where b.user_id = x.id and b.anahtar = 'yo_d1')
         limit 500 loop
        begin
          if oyun.yo_bildir(pr.id, 'yo_d1',
               format('2. gün ödülün hazır: bugün oyuna girince %s ₺ + 1 kıdem cüzdanına kendiliğinden yatar. Maaşın da kumbarada birikti.', oyun.tl(a.donus2)),
               '2. gün ödülün hazır 🎁',
               format('Bugün girince %s ₺ + 1 kıdem cüzdanına yatar. Maaşın da birikti.', oyun.tl(a.donus2)), '{"ekran":"gundem"}'::jsonb) then n := n + 1; end if;
        exception when others then raise warning 'yolculuk d1: %', sqlerrm; end;
      end loop;
    end if;
    -- (c) 3. gün: iki gün girdi (sonuncusu dün), bugün henüz girmedi
    if a.donus3 > 0 then
      for pr in select x.* from oyun.profiller x
         where x.olusturma >= a.bas and x.olusturma > t - interval '6 days'
           and not x.yasakli and not coalesce(x.yonetici, false)
           and (select count(*) from oyun.oyuncu_aktif_gun g where g.user_id = x.id) = 2
           and exists (select 1 from oyun.oyuncu_aktif_gun g where g.user_id = x.id and g.gun = bugun - 1)
           and not exists (select 1 from oyun.oyuncu_aktif_gun g where g.user_id = x.id and g.gun = bugun)
           and not exists (select 1 from oyun.akilli_bildirim b where b.user_id = x.id and b.anahtar = 'yo_d2')
         limit 500 loop
        begin
          if oyun.yo_bildir(pr.id, 'yo_d2',
               format('3. gün ödülün hazır: bugün oyuna girince %s ₺ + 1 kıdem cüzdanına kendiliğinden yatar.', oyun.tl(a.donus3)),
               '3. gün ödülün hazır 🎁',
               format('Bugün girince %s ₺ + 1 kıdem cüzdanına yatar. Maaşını toplamayı unutma.', oyun.tl(a.donus3)), '{"ekran":"gundem"}'::jsonb) then n := n + 1; end if;
        exception when others then raise warning 'yolculuk d2: %', sqlerrm; end;
      end loop;
    end if;
  end if;

  -- (d) Oy hakkı: hesabın yetiştiği ilk sandık (açılışına 30 saatten az kalan ya da açık olan)
  for s in select * from oyun.secimler x
            where x.durum = 'bekliyor' and x.tur in ('bel', 'mv', 'cb', 'cb2') and x.oy_bit > t + interval '2 hours'
              and x.oy_bas <= t + interval '30 hours' order by x.oy_bas limit 2 loop
    if (s.oy_bas <= t and h between 8 and 21) or (s.oy_bas > t and h between 12 and 21) then
      for pr in select x.* from oyun.profiller x
         where x.olusturma > t - interval '10 days' and x.olusturma >= a.yolculuk_bas - interval '3 days'
           and x.son_gorulme > x.olusturma + interval '30 seconds'
           and not x.yasakli and not coalesce(x.yonetici, false)
           and (s.hedef_il_id is null or s.hedef_il_id = x.il_id)
           and x.olusturma <= s.oy_bas - make_interval(hours => oy_saat)
           and not exists (select 1 from oyun.oylar o where o.secmen = x.id)
           and not exists (select 1 from oyun.akilli_bildirim b where b.user_id = x.id and b.anahtar = 'yo_oy')
         limit 800 loop
        begin
          if oyun.oy_engeli(pr, s) is null then
            if s.oy_bas <= t then
              if oyun.yo_bildir(pr.id, 'yo_oy',
                   format('İlk oyunu kullanma zamanı: %s sandığı açık, %s''e kadar. Gündem''in en üstündeki Sandık''a dokun, pusulayı aç, oyunu ver. Her oy +3 kıdem.', oyun.yo_secim_ad(s), to_char(s.oy_bit at time zone 'Europe/Istanbul', 'HH24.MI')),
                   'Sandık açık: ilk oyunu kullan 🗳️',
                   format('%s. Sandık %s''e kadar açık; oyun +3 kıdem.', oyun.yo_secim_ad(s), to_char(s.oy_bit at time zone 'Europe/Istanbul', 'HH24.MI')),
                   jsonb_build_object('ekran', 'secim', 'id', s.id)) then n := n + 1; end if;
            else
              if oyun.yo_bildir(pr.id, 'yo_oy',
                   format('Yarın ilk oyunu kullanabilirsin: %s. Oy hakkın hazır; adayları Gündem''in en üstündeki Sandık''tan inceleyebilirsin. Her oy +3 kıdem.', oyun.yo_secim_ad(s)),
                   'Yarın ilk oyunu kullanıyorsun 🗳️',
                   format('%s. Oy hakkın hazır; adaylara Sandık''tan bak.', oyun.yo_secim_ad(s)),
                   '{"ekran":"gundem"}'::jsonb) then n := n + 1; end if;
            end if;
          end if;
        exception when others then raise warning 'yolculuk oy: %', sqlerrm; end;
      end loop;
    end if;
  end loop;

  -- (e) 3 gündür yok: bir kez, akşam saatinde, sıradaki sandıkla
  if h between 18 and 21 then
    select * into s from oyun.secimler x where x.durum = 'bekliyor' and x.tur in ('bel', 'mv', 'cb', 'cb2') and x.oy_bit > t order by x.oy_bas limit 1;
    bulundu := found;
    for pr in select x.* from oyun.profiller x
       where x.olusturma > t - interval '14 days' and x.olusturma >= a.yolculuk_bas - interval '4 days'
         and x.son_gorulme > x.olusturma + interval '10 minutes'
         and x.son_gorulme < t - interval '72 hours' and x.son_gorulme > t - interval '120 hours'
         and not x.yasakli and not coalesce(x.yonetici, false)
         and not exists (select 1 from oyun.akilli_bildirim b where b.user_id = x.id and b.anahtar = 'yo_d3')
       limit 500 loop
      begin
        m := case when bulundu and (s.hedef_il_id is null or s.hedef_il_id = pr.il_id) then 'Sıradaki sandık: ' || oyun.yo_secim_ad(s) || '. ' else '' end;
        if oyun.yo_bildir(pr.id, 'yo_d3',
             m || 'Maaşın kumbarada birikti; toplaman bir dokunuş. Türkiye''de olup biteni Gündem''in en üstünde görürsün.',
             'Türkiye''de sıra sende',
             left(m || 'Maaşın kumbarada birikti; toplaman bir dokunuş.', 180), '{"ekran":"gundem"}'::jsonb) then n := n + 1; end if;
      exception when others then raise warning 'yolculuk d3: %', sqlerrm; end;
    end loop;
  end if;

  -- Onayı beklerken kaydedilip başvurusu sonuçlanmayan cihaz kayıtları 7 gün sonra silinir.
  delete from oyun.cihazlar c where c.guncelleme < now() - interval '7 days'
     and not exists (select 1 from oyun.profiller p where p.id = c.user_id);
  return n;
end $$;
revoke all on function oyun.yeni_oyuncu_yolculuk_tick() from public, anon, authenticated;
revoke all on function oyun.yo_push(uuid, text, text, text, jsonb, boolean) from public, anon, authenticated;
revoke all on function oyun.yo_bildir(uuid, text, text, text, text, jsonb, boolean) from public, anon, authenticated;

insert into oyun.zamanlayici_adim (adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('yeni_oyuncu_yolculuk', 'select oyun.yeni_oyuncu_yolculuk_tick()', 5, 3, 201, true)
on conflict (adim) do update set komut = excluded.komut, aktif = true;

/* ---------- 4) Sohbette soru soran yeni oyuncuya rehber cevabı ---------- */
create or replace function oyun.yo_soru_konu(p_metin text)
returns text language sql immutable set search_path to '' as $$
  select case
    when m ~ 'partiye nasil|parti[a-z]* (nasil|nerden|nereden) (katil|gir|uye|kaydol|gec)|(nasil|nerden|nereden) (bir |bi )?parti[a-z]* ?(katil|gir|uye ol|kaydol)|kac parti .*(nerden|nereden|nerede)' then 'parti'
    when m ~ ' oy (nasil|nerden|nereden|nerede|ne zaman)|(nasil|nerden|nereden|nerede|neden) oy (kullan|ver)|oy (kullanam|veremi)' then 'oy'
    when m ~ '(aday|milletvekili|millet vekili| mv |vekil|belediye baskan|cumhurbaskan)[a-z]* .*(nasil ol(unur|urum|abilirim|unuyor|unuyo|ucam|acagim)|olabilir miyim)|nasil .*(aday|vekil|baskan)[a-z]* ol(unur|urum|abilirim|unuyor|unuyo|ucam|acagim)' then 'aday'
    when m ~ '(sirket|dukkan|fabrika)[a-z]* .*(nasil|nerden|nereden) (kur|ac)|(nasil|nerden|nereden) .*(sirket|dukkan|fabrika)[a-z]* (kur|ac)|sirket[a-z]* (kur|ac)(amiyorum|ilmiyor|ulmuyor)|sirket acilmiyor|yatirim[a-z]* .*(nasil|nerden|nereden)|(nasil|nerden|nereden) .*yatirim|vatandas .*(nasil|olu)|hangi sirket|sirket tur' then 'sirket'
    when m ~ 'kidem[a-z]* .*(nasil|nedir|ne ise|kazan|hizli|art)|(nasil|hizli) .*kidem' then 'kidem'
    when m ~ '(nasil|nasi|nerden|nereden|hizli) .* ?para[a-z]* |para[a-z]* .*(nasil|kasil|kazanil|kazanir|kazanic|kasabil|kasac)|param yok|nasil zengin|nasil kazan(irim|icam|acagim|abilirim)' then 'para'
    when m ~ 'miting[a-z]* .*(nasil|nerden|nereden|nerede)|(nasil|nerden|nereden) .*miting' then 'miting'
    when m ~ 'secim[a-z]* .*ne zaman|ne zaman .*secim|hangi secim|sonuc[a-z]* .*nerede' then 'secim'
    when m ~ '(oyun|uygulama|platform)[a-z]* .*(mantig|amac|nasil isl|nasil oyn|karisik|anlamad)|(amac|mantig)[a-z]* .*(oyun|uygulama|platform)|nasil (bir )?oyun|yeni (geldim|basladim|indirdim)|ne yapacagimi (bil|anl|anlat)|cok karisik|neye odaklan|odaklanmam gereken|alismaya calis' then 'genel'
    -- genel yardım çağrıları yalnız kısa mesajlarda ("ne yapıcam", "yardımcı olabilecek var mı")
    when length(p_metin) <= 60 and m ~ 'ne yap(icam|acam|acagim|icaz) |yardim(ci)? (eder|olabilecek|edebilecek|olur mu)' then 'genel'
  end
  from (select ' ' || oyun_yonetim.isim_norm(p_metin) || ' ' as m) n
$$;

create or replace function oyun.yo_soru_cevap(p_konu text, out baslik text, out metin text, out kisa text, out veri jsonb)
language plpgsql stable security definer set search_path to '' as $$
declare saat int := coalesce((select a.oy_min_hesap_saat from oyun.ayarlar a where a.id = 1), 24);
begin
  veri := '{"ekran":"bildirim"}'::jsonb;   -- cevabın tamamı bildirim ekranında /*yo_veri2*/
  case p_konu
    when 'genel' then baslik := 'Nereden başlamalı?';
      kisa := 'Maaşını topla, bir ek iş başlat, partileri incele. Sırası Gündem''deki "İlk adımların" kartında; her ekranda ? düğmesi o ekranı anlatır.';
      metin := 'Başlamak için üç şey yeter: 1) Gündem''in en üstündeki Maaş kumbarasından maaşını topla. 2) Hemen altındaki Ek İşler''den bir iş başlat. 3) Menü › Partiler''den partileri incele. Amaç para ve kıdem biriktirip seçimlerde oy vermek, aday olmak ya da şirket kurmak. Adım adım liste Gündem''deki "İlk adımların" kartında; her ekranda başlığın yanındaki ? düğmesi o ekranı anlatır.';
    when 'para' then baslik := 'Para nasıl kazanılır?';
      kisa := 'Her gün Gündem''deki Maaş kumbarasından maaşını topla, altındaki Ek İşler''den günde 5 iş yap. İlk günlerde dönüş ve başlangıç ödülleri de var.';
      metin := 'Para kazanmanın yolu: 1) Maaş: Gündem''in en üstündeki Maaş kumbarası › Topla (her gün). 2) Ek iş: kumbaranın altındaki Ek İşler, günde 5 hak. 3) İlk günlerde başlangıç ödülü ile 2. ve 3. gün dönüş ödülleri. Para biriktikçe bir şirkette işe girebilir, 10 kıdemde (Vatandaş) kendi şirketini kurabilirsin.';
    when 'parti' then baslik := 'Partiye nasıl katılırım?';
      kisa := 'Alt menüde ortadaki Menü › Partiler. Bir partiye dokun, sayfasındaki "Partiye katıl"a bas. Ücretsiz; zorunlu da değil.';
      metin := 'Partiler: alt menüde ortadaki Menü › Partiler. Bir partiye dokun; ideolojisini, genel başkanını ve üye sayısını gör. Katılmak için partinin sayfasındaki "Partiye katıl" düğmesine bas. Ücretsizdir, sonra değiştirebilirsin. Zorunlu değil; bağımsız kalıp oy verebilir, bağımsız aday olabilirsin.';
    when 'oy' then baslik := 'Nasıl oy kullanırım?';
      kisa := format('Sandık açıkken Gündem''in en üstündeki Sandık › "Oy pusulasını aç". Hesabın sandık açılmadan en az %s saat önce açılmış olmalı.', saat);
      metin := format('Oy kullanmak: sandık açıkken Gündem''in en üstündeki Sandık''a dokun, "Oy pusulasını aç"a bas, adayını seç ve onayla. Hesabın, sandık açılmadan en az %s saat önce açılmış olmalı. Oy veremiyorsan nedenini Menü › Profilim › Seçmen kartım gösterir. Sıradaki seçimler ve sonuçlar da Sandık''ta yazar; her oy +3 kıdem kazandırır.', saat); /*yo_oy2*/
    when 'aday' then baslik := 'Nasıl aday olurum?';
      kisa := 'Başvuru günlerinde Gündem › Sandık''ta seçimin kartında başvuru düğmesi çıkar. Şartların: Menü › Profilim › Seçmen kartım.';
      metin := 'Aday olmak: adaylık başvuru günlerinde Gündem''in en üstündeki Sandık''ta ilgili seçimin kartında başvuru düğmesi çıkar. Partiliysen partinden aday adayı olursun (sıranı ön seçim ya da genel başkan belirler); partisizsen bağımsız aday olursun. Şartlarını Menü › Profilim › Seçmen kartım gösterir.';
    when 'sirket' then baslik := 'Şirket nasıl kurulur?';
      kisa := 'Vatandaş statüsü (10 kıdem) ve sermaye gerekir. Türler ve şartlar: Ekonomi › Fiyat Tarifesi. O zamana kadar maaş ve ek işle biriktir.';
      metin := 'Şirket kurmak için Vatandaş statüsü (10 kıdem) ve sermaye gerekir. Kıdem: her gün maaş +1; oy kullanmak ve mitinge katılmak da kazandırır. Hangi tür ne kadar sermaye ister ve nasıl kazanır: alt menüde Ekonomi › Fiyat Tarifesi. O zamana kadar maaş ve ek işlerle para biriktir.';
    when 'kidem' then baslik := 'Kıdem nasıl artar?';
      kisa := 'Her gün ilk maaş +1, seçimde oy +3, mitinge katılmak +0,5. 10 kıdemde Vatandaş olur, şirket kurabilirsin.';
      metin := 'Kıdem tecrübe puanındır; statünü belirler. Her gün ilk maaş toplaması +1, seçimde oy +3, mitinge katılmak +0,5 kazandırır; ilk günlerde dönüş ödülleri de +1 verir. 10 kıdemde Vatandaş olur; şirket, dernek ve gazete kurabilirsin. Bütün basamaklar: Ekonomi › Fiyat Tarifesi.';
    when 'miting' then baslik := 'Mitingler';
      kisa := 'Miting düzenlemek için bir seçimde aday olmalısın; aday olunca Gündem''de "Miting düzenle" çıkar. Süren mitinglere herkes katılır: +0,5 kıdem.'; /*yo_miting2*/
      metin := 'Miting düzenlemek: bir seçimde aday olunca (oylama bitmeden) Gündem''de "Miting düzenle" çıkar; ilinde bir saatlik miting yaparsın, bedeli ilin büyüklüğüne göredir. Parti genel başkanı ve miting yetkisi verdiği yardımcıları her ilde parti adına düzenleyebilir. Süren mitinglere herkes katılabilir: Gündem''de görünür, katılmak +0,5 kıdem kazandırır.';
    when 'secim' then baslik := 'Seçimler ne zaman?';
      kisa := 'Takvim ve sonuçlar Gündem''in en üstündeki Sandık''ta. Her ay belediye seçimi, kurultay ve genel seçim yapılır.';
      metin := 'Seçim takvimi ve sonuçlar: Gündem''in en üstündeki Sandık. Her ay belediye seçimi, parti kurultayı ve genel seçim (milletvekili + Cumhurbaşkanı) yapılır; sıra hep aynıdır: adaylık başvurusu → ön seçim → sandık → sonuç.';
    else null;
  end case;
end $$;

create or replace function oyun.yo_soru_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; p oyun.profiller; k text; c record; u uuid; ad text;
begin
  if coalesce(new.gorevli, false) or coalesce(new.gizli, false) or new.user_id is null or new.metin is null then return null; end if;
  if not (new.kanal = 'genel' or new.kanal like 'il:%' or new.kanal like 'parti:%') then return null; end if;
  if length(new.metin) > 240
     or new.metin !~* '(nas[ıi]|nere|ne yap|ama[cç]|mant[ıi]|anlamad|kar[ıi][sş][ıi]k|yard[ıi]m|ne zaman|yeni |kullanam|odaklan|hangi|a[cç][ıi]lm[ıi]yor|al[ıi][sş]maya|veremi|param yok|ka[cç] parti)' then return null; end if;
  begin
    select * into a from oyun.yeni_oyuncu_ayar where id;
    if not coalesce(a.aktif and a.soru_aktif, false) then return null; end if;
    select * into p from oyun.profiller where id = new.user_id;
    if p.id is null or p.yasakli or coalesce(p.yonetici, false) or p.olusturma < new.zaman - make_interval(days => a.soru_gun) then return null; end if;
    k := oyun.yo_soru_konu(new.metin);
    if k is null then return null; end if;
    if (select count(*) from oyun.akilli_bildirim b where b.user_id = p.id and b.anahtar like 'yo\_soru\_%' and b.zaman > new.zaman - interval '24 hours') >= a.soru_gunluk then return null; end if;
    select * into c from oyun.yo_soru_cevap(k);
    if c.metin is null then return null; end if;
    if not oyun.yo_bildir(p.id, 'yo_soru_' || k, 'Sohbetteki sorun için kısa rehber. ' || c.metin, 'Rehber: ' || c.baslik, c.kisa, c.veri, false) then return null; end if;
  exception when others then
    raise warning 'yo_soru: %', sqlerrm;
    return null;
  end;
  -- Kanalda kısa yanıt: soruyu alıntılar, herkes görür. Yalnız kısa mesajlara; kanal başına birkaç dakikada en çok bir kez.
  -- Ayrı blok: buradaki bir hata yukarıdaki özel bildirimi geri almaz.
  begin
    if a.soru_kanal_dk > 0 and length(new.metin) <= 120
       and not exists (select 1 from oyun.akilli_bildirim b where b.anahtar = 'yo_kanal_' || new.kanal
                         and b.zaman > new.zaman - make_interval(mins => a.soru_kanal_dk)) then
      select x.id into u from oyun.profiller x where x.yonetici and not x.yasakli order by x.olusturma limit 1;
      if u is not null then
        ad := coalesce(nullif(btrim(p.ad_soyad), ''), p.kad);
        insert into oyun.mesajlar (kanal, user_id, metin, zaman, gorevli, yanit_id)
        values (new.kanal, u, oyun.metin_temizle('🧭 Rehber · ' || ad || ': ' || c.kisa, 1000), oyun.simdi(), true, new.id);
        insert into oyun.akilli_bildirim (user_id, anahtar, zaman) values (u, 'yo_kanal_' || new.kanal, new.zaman)
        on conflict (user_id, anahtar) do update set zaman = excluded.zaman;
      end if;
    end if;
  exception when others then
    raise warning 'yo_soru kanal: %', sqlerrm;
  end;
  return null;
end $$;
revoke all on function oyun.yo_soru_tg() from public, anon, authenticated;
revoke all on function oyun.yo_soru_cevap(text) from public, anon, authenticated;
drop trigger if exists zz_yo_soru on oyun.mesajlar;
create trigger zz_yo_soru after insert on oyun.mesajlar for each row execute function oyun.yo_soru_tg();

/* ---------- 5) Onay beklerken cihaz kaydı + onay anında telefon bildirimi ---------- */
create or replace function public.cihaz_kaydet(p_token text, p_platform text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare u uuid := auth.uid(); p oyun.profiller;
begin
  if coalesce(length(p_token), 0) < 20 or length(p_token) > 4096 then raise exception 'Geçersiz cihaz anahtarı.'; end if;
  -- 04.12.2026: karakteri henüz açılmamış, onay bekleyen başvuru sahibi de cihazını kaydedebilir (onay anında bildirim için).
  if u is not null and not exists (select 1 from oyun.profiller x where x.id = u)
     and exists (select 1 from oyun_yonetim.kayit_basvurulari b where b.user_id = u and b.durum = 'beklemede' and b.basvuru_at is not null) then
    insert into oyun.cihazlar (token, user_id, platform, guncelleme) values (p_token, u, left(p_platform, 20), now())
    on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, guncelleme = now();
    delete from oyun.cihazlar where user_id = u and token not in
      (select token from oyun.cihazlar where user_id = u order by guncelleme desc limit 2);
    return jsonb_build_object('tamam', true, 'bekleyen', true);
  end if;
  p := oyun.profilim();
  insert into oyun.cihazlar(token, user_id, platform, guncelleme) values (p_token, p.id, left(p_platform, 20), now())
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, guncelleme = now();
  -- bir kişinin en fazla 5 cihazı tutulur
  delete from oyun.cihazlar where user_id = p.id and token not in
    (select token from oyun.cihazlar where user_id = p.id order by guncelleme desc limit 5);
  return jsonb_build_object('tamam', true);
end $$;

create or replace function oyun.yo_onay_push_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar;
begin
  begin
    select * into a from oyun.yeni_oyuncu_ayar where id;
    if coalesce(a.aktif and a.onay_push, false) and oyun.push_acik()
       and exists (select 1 from oyun.cihazlar c where c.user_id = new.id) then
      insert into oyun.push_kuyruk (user_id, tur, anahtar, baslik, govde, veri)
      values (new.id, 'yolculuk', 'yo_onay', 'Başvurun onaylandı ✅',
              'Türkiye seni bekliyor. Gir, ilk maaşını topla; başlangıç paran cüzdanında hazır.', '{"ekran":"gundem"}'::jsonb);
    end if;
  exception when others then
    raise warning 'yo_onay_push: %', sqlerrm;
  end;
  return null;
end $$;
revoke all on function oyun.yo_onay_push_tg() from public, anon, authenticated;
drop trigger if exists zz_yo_onay_push on oyun.profiller;
create trigger zz_yo_onay_push after insert on oyun.profiller for each row execute function oyun.yo_onay_push_tg();
