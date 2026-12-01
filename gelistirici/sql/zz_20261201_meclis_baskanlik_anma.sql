-- 01.12.2026 · TBMM Genel Kurulu ve moderasyon düzeltmeleri (canlıda 01.12 akşamı uygulandı)
-- zz_20261127_tbmm_genel_kurul.sql, zz_20261201_gk_yoklama_kopru.sql ve moderasyon dosyalarından SONRA çalışır.
-- Tüm yamalar tekrar çalıştırmaya dayanıklıdır (işaret varsa atlanır).
--  1) Toplantı yeter sayısı: son 24 saatte oyuna girmiş vekillerin 1/3'ü (yeter_taban = 'aktif').
--  2) Yasama döneminin ilk (andiçme) birleşimi yoklamaya takılmaz.
--  3) Söz yalnız Meclis Başkanlığından (Başkan, başkanvekilleri; Başkan seçilene kadar Geçici Başkan). Başkanlık 10 dk
--     çevrimdışıysa sistem 2 dk sonra sırayla Başkanlık adına söz verir. Eski sohbetteki söz istemi Genel Kurul sırasına düşer.
--  4) Oyun yöneticisinin Meclis Başkanlığı ayrıcalığı kaldırıldı (söz ver/reddet/sıra/ek süre/sözü kes vb. yalnız Başkanlık).
--  5) Anma ve kutlama günleri (gk_anma), kürsüden ilk konuşma, galeri selamı, haftalık Meclis bülteni.
--  6) Moderasyon: şikâyet listesinde ve geçmişte içeriğin kanalı; geçmişte Türkçe işlem adları;
--     otomatik koruma (3 şikâyette gizleme, 8 şikâyette 24 saat susturma) KALDIRILDI.

-- 1) Yeter sayı tabanı
alter table oyun.gk_ayar drop constraint if exists gk_ayar_yeter_taban_check;
alter table oyun.gk_ayar add constraint gk_ayar_yeter_taban_check check (yeter_taban in ('dolu','tamsayi','aktif')) not valid;
create or replace function oyun.gk_aktif_vekil_sayisi() returns integer language sql stable security definer set search_path to '' as $$
  select count(distinct m.user_id)::int from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id
  where m.tur = 'mv' and m.bit is null and not coalesce(pr.yasakli, false) and pr.son_gorulme > oyun.simdi() - interval '24 hours'
$$;
create or replace function oyun.gk_taban() returns integer language sql stable set search_path to '' as $$
  select greatest(1, case (select yeter_taban from oyun.gk_ayar where id = 1)
    when 'tamsayi' then oyun.tbmm_tamsayi()
    when 'aktif' then least(oyun.dolu_sandalye(), oyun.gk_aktif_vekil_sayisi())
    else oyun.dolu_sandalye() end)
$$;
update oyun.gk_ayar set yeter_taban = 'aktif' where id = 1 and yeter_taban = 'dolu';

-- 2) Andiçme birleşimi
create or replace function oyun.gk_andicme_birlesimi(p_b bigint) returns boolean language sql stable set search_path to '' as $$
  select exists (select 1 from oyun.gk_birlesim b where b.id = p_b and not exists (
    select 1 from oyun.gk_birlesim x where x.donem is not distinct from b.donem and x.id <> b.id and x.acilis is not null and x.acilis < b.acilis))
$$;
create or replace function oyun.gk_yoklama_sonuc(p_y bigint, t timestamp with time zone)
 returns void language plpgsql security definer set search_path to '' as $function$
declare y oyun.gk_yoklama; b oyun.gk_birlesim; n int; ytr int; a oyun.gk_ayar; v_ilk boolean;
begin
  select * into a from oyun.gk_ayar where id = 1;
  select * into y from oyun.gk_yoklama where id = p_y for update;
  if y.id is null or y.sonuc <> 'acik' then return; end if;
  select * into b from oyun.gk_birlesim where id = y.birlesim_id for update;
  v_ilk := oyun.gk_andicme_birlesimi(b.id);
  insert into oyun.gk_yoklama_kayit(yoklama_id, user_id, zaman, pusula)
  select y.id, s.user_id, t, true from oyun.gk_salonda s
  where s.birlesim_id = b.id and s.vekil and s.son >= y.bas - interval '30 seconds' and oyun.gk_vekil(s.user_id)
    and not oyun.gk_cikarilmis(s.user_id, b)
  on conflict do nothing;
  insert into oyun.gk_yoklama_kayit(yoklama_id, user_id, zaman, pusula)
  select y.id, my.user_id, t, true from oyun.meclis_yoklama my
  where my.gun = b.gun and my.zaman >= coalesce(b.acilis, y.bas) and oyun.gk_vekil(my.user_id) and not oyun.gk_cikarilmis(my.user_id, b)
  on conflict do nothing;
  insert into oyun.meclis_yoklama(gun, user_id, zaman)
  select b.gun, k.user_id, t from oyun.gk_yoklama_kayit k where k.yoklama_id = y.id on conflict do nothing;
  select count(*) into n from oyun.gk_yoklama_kayit k where k.yoklama_id = y.id;
  ytr := oyun.gk_toplanti_yeter();
  update oyun.gk_yoklama set sayi = n, yeter = ytr, sonuc = case when n >= ytr or v_ilk then 'var' else 'yok' end where id = y.id;
  perform oyun.gk_yaz(b.id, 'yoklama', null, format('Yoklama sonucu: %s milletvekili hazır. Toplantı yeter sayısı %s.', n, ytr),
    jsonb_build_object('yoklama', y.id, 'sayi', n, 'yeter', ytr), null, null, t);
  if n >= ytr or v_ilk then
    update oyun.gk_birlesim set durum = 'acik', yeter = true, yoklama_hata = 0, ara_bit = null, kursu_bos = t where id = b.id;
    if v_ilk and n < ytr then
      perform oyun.gk_baskan(b.id, 'Yeni yasama döneminin ilk birleşimidir; andiçme töreni toplantı yeter sayısı aranmaksızın yapılacaktır.', null, t);
    end if;
    if b.aktif_gundem is null and not exists (select 1 from oyun.gk_gundem g where g.birlesim_id = b.id and g.durum <> 'bekliyor') then
      perform oyun.gk_baskan(b.id, 'Görüşmelere başlıyoruz.', null, t);
      perform oyun.gk_madde_baslat(b.id, (select g.id from oyun.gk_gundem g where g.birlesim_id = b.id and g.durum = 'bekliyor' order by g.sira limit 1), t);
    else
      perform oyun.gk_baskan(b.id, 'Toplantı yeter sayısı vardır, görüşmelere kaldığımız yerden devam ediyoruz.', null, t);
    end if;
  elsif b.yoklama_hata = 0 then
    update oyun.gk_birlesim set durum = 'arada', ara_bit = t + make_interval(mins => a.ara_dk), ara_neden = 'yoklama', yoklama_hata = 1, yeter = false where id = b.id;
    perform oyun.gk_baskan(b.id, format('Toplantı yeter sayısı bulunamamıştır. Birleşime %s dakika ara veriyorum.', a.ara_dk), null, t);
    perform oyun.gk_vekillere_bildir(format('TBMM Genel Kurulunda toplantı yeter sayısı bulunamadı (%s/%s). %s dakika sonra yoklama yenilenecek; salona gel.', n, ytr, a.ara_dk), t);
  else
    perform oyun.gk_kapat(b.id, t, 'toplanamadi');
  end if;
  perform oyun.gk_degisti();
end $function$;

-- 3) Başkanlık: Geçici Başkan da Başkanlıktır; çevrimiçi penceresi 10 dk
create or replace function oyun.meclis_baskanlik_cevrimici(t timestamp with time zone) returns boolean language sql stable set search_path to '' as $$
  select exists (select 1 from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id
                  where m.bit is null and m.tur in ('tbmm', 'bskv') and not pr.yasakli and pr.son_gorulme > t - interval '10 minutes')
      or (oyun.tbmm_baskani() is null and exists (select 1 from oyun.profiller pr where pr.id = oyun.gecici_baskan() and not pr.yasakli and pr.son_gorulme > t - interval '10 minutes'))
$$;
create or replace function oyun.meclis_baskanlik_mi(u uuid) returns boolean language sql stable set search_path to '' as $$
  select u is not null and (exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur in ('tbmm', 'bskv'))
      or (oyun.tbmm_baskani() is null and oyun.gecici_baskan() is not distinct from u))
$$;

create or replace function public.meclis_soz_iste(p_tur text)
 returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); son timestamptz; oto timestamptz; b oyun.gk_birlesim := oyun.gk_su_an();
begin
  if not oyun.meclis_yazabilir(p.id) then raise exception '%', oyun.kanal_yaz_hata('meclis'); end if;
  if oyun.meclis_baskanlik_mi(p.id) then raise exception 'Oturumu yönetiyorsun; söz istemeden yazabilirsin.'; end if;
  /*GK_SOZ_BASKAN*/
  if b.id is not null then
    perform public.gk_soz_iste(case when p_tur = 'gundem_disi' then 'kisisel' else p_tur end, null);
    return public.meclis_soz_durum();
  end if;
  if oyun.ihtarli(p.id, t) is not null then
    raise exception 'Meclis Başkanlığından ihtar aldın; % saatine kadar Genel Kurul''da söz alamazsın.', to_char(oyun.ihtarli(p.id, t) at time zone 'Europe/Istanbul', 'HH24:MI');
  end if;
  perform oyun.yazabilir_mi(p, t);
  if p_tur is null or not (p_tur = any(oyun.meclis_soz_turlerim(p.id))) then raise exception 'Bu söz türünü isteyemezsin.'; end if;
  perform pg_advisory_xact_lock(hashtext('meclis_soz'), hashtext(p.id::text));
  if (oyun.meclis_soz_gecerli(p.id, t)).id is not null then raise exception 'Zaten söz hakkın var; konuşmanı yaz.'; end if;
  if exists (select 1 from oyun.meclis_soz where user_id = p.id and durum = 'bekliyor' and otomatik > t) then raise exception 'Zaten söz sırasındasın.'; end if;
  select max(kullanildi) into son from oyun.meclis_soz where user_id = p.id and kullanildi > t - interval '2 minutes';
  if son is not null then
    raise exception 'Az önce konuştun; % saatinden sonra yeniden söz isteyebilirsin.', to_char((son + interval '2 minutes') at time zone 'Europe/Istanbul', 'HH24:MI');
  end if;
  oto := case when oyun.meclis_baskanlik_cevrimici(t) then t + interval '1 hour' else t end;
  insert into oyun.meclis_soz(user_id, tur, istek, otomatik) values (p.id, p_tur, t, oto);
  return public.meclis_soz_durum();
end $function$;

create or replace function public.meclis_soz_karar(p_id bigint, p_ver boolean, p_gerekce text default null)
 returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.meclis_soz; g text := btrim(coalesce(p_gerekce, ''));
begin
  if not oyun.meclis_baskanlik_mi(p.id) then raise exception 'Söz hakkını yalnız Meclis Başkanı ve başkanvekilleri verir.'; end if;
  select * into s from oyun.meclis_soz where id = p_id for update;
  if s.id is null or s.durum <> 'bekliyor' or s.otomatik <= t then raise exception 'Bu istem artık sırada değil.'; end if;
  if s.gk then
    /*GK_SOZ_BASKAN*/ if p_ver then perform public.gk_soz_ver(s.id); else perform public.gk_soz_reddet(s.id, g); end if;
    return public.meclis_soz_durum();
  end if;
  if p_ver then
    update oyun.meclis_soz set durum = 'verildi', veren = p.id, verildi = t where id = s.id;
    perform oyun.bildir(s.user_id, format('Meclis Başkanlığı sana söz verdi (%s, en çok %s karakter). 15 dakika içinde Genel Kurul''da konuşmanı yaz.',
      (select ad from oyun.meclis_soz_tur() where kod = s.tur), (select sinir from oyun.meclis_soz_tur() where kod = s.tur)), t);
  else
    if char_length(g) < 5 or char_length(g) > 200 then raise exception 'Ret gerekçesi 5-200 karakter olmalı (vekil görür).'; end if;
    update oyun.meclis_soz set durum = 'ret', veren = p.id, verildi = t where id = s.id;
    perform oyun.bildir(s.user_id, format('Meclis Başkanlığı söz istemini karşılamadı. Gerekçe: %s Yeniden söz isteyebilirsin.', g), t);
  end if;
  return public.meclis_soz_durum();
end $function$;

-- 3b-4) gk_ilerlet otomatik söz + galeri; yönetici ayrıcalığının kaldırılması (metin yamaları)
alter table oyun.gk_birlesim add column if not exists galeri_selam int not null default 0, add column if not exists galeri_selam_at timestamptz;
create or replace function oyun.gk_galeri_selam(p_b bigint, t timestamp with time zone) returns void language plpgsql security definer set search_path to '' as $$
declare b oyun.gk_birlesim; n int; esik int;
begin
  if p_b is null then return; end if;
  select * into b from oyun.gk_birlesim where id = p_b;
  if b.durum <> 'acik' or b.kapali or (b.galeri_selam_at is not null and b.galeri_selam_at > t - interval '15 minutes') then return; end if;
  if exists (select 1 from oyun.meclis_soz x where x.birlesim_id = p_b and x.gk and x.durum = 'verildi') then return; end if;
  if exists (select 1 from oyun.gk_oylama o where o.birlesim_id = p_b and o.durum = 'acik') then return; end if;
  select count(*) into n from oyun.gk_salonda s where s.birlesim_id = p_b and not s.vekil and s.son > t - interval '2 minutes';
  select max(e) into esik from unnest(array[10, 25, 50, 100, 200, 500]) e where e <= n;
  if esik is null or esik <= b.galeri_selam then return; end if;
  update oyun.gk_birlesim set galeri_selam = esik, galeri_selam_at = t where id = p_b;
  perform oyun.gk_baskan(p_b, format('Genel Kurulumuzu galeriden izleyen %s misafirimize Başkanlık olarak hoş geldiniz diyor, Meclisimize gösterdikleri ilgi için teşekkür ediyorum.', n), null, t);
end $$;

do $$
declare r record; d text;
begin
  for r in select * from (values
    ('oyun.gk_ilerlet(timestamptz)', 'GK_SOZ_BASKAN', $x$if yon is null or t >= bos + interval '90 seconds' or (q.tur = 'gundem_disi' and t >= bos + interval '20 seconds') then$x$, $y$if /*GK_SOZ_BASKAN*/ not oyun.meclis_baskanlik_cevrimici(t) and t >= bos + interval '120 seconds' then$y$),
    ('oyun.gk_ilerlet(timestamptz)', 'GK_GALERI', '  -- 4) Genel görüşme önergelerinin imza süresi ve kadük olanlar', '  /*GK_GALERI*/ begin perform oyun.gk_galeri_selam((oyun.gk_su_an()).id, t); exception when others then null; end;' || chr(10) || '  -- 4) Genel görüşme önergelerinin imza süresi ve kadük olanlar'),
    ('oyun.gk_yonetici_zorunlu(oyun.profiller)', 'yalnız oturumu yöneten', 'oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', 'oyun.gk_yonetebilir(p.id)'),
    ('oyun.gk_yonetici_zorunlu(oyun.profiller)', 'yalnız oturumu yöneten', 'Bu işlemi Meclis Başkanı ve başkanvekilleri yapar.', 'Bu işlemi yalnız oturumu yöneten Meclis Başkanı, başkanvekilleri ya da (Başkan seçilene kadar) Geçici Başkan yapar.'),
    ('oyun.gk_ben_json(oyun.profiller,timestamptz)', '#', '''yonetebilir'', oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', '''yonetebilir'', oyun.gk_yonetebilir(p.id)'),
    ('public.meclis_soz_durum()', '#', '''serbest'', coalesce(p.yonetici, false) and not bsk', '''serbest'', false'),
    ('public.meclis_soz_durum()', '#', 'when bsk or coalesce(p.yonetici, false) then', 'when bsk then'),
    ('public.gk_konus(text)', '#', 'oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', 'oyun.gk_yonetebilir(p.id)'),
    ('public.gk_birlesim_ac()', '#', 'oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', 'oyun.gk_yonetebilir(p.id)'),
    ('public.gk_gundem_disi_sec(bigint,boolean)', '#', 'oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', 'oyun.gk_yonetebilir(p.id)'),
    ('public.gk_yoklama_iste()', '#', 'oyun.gk_yonetebilir(p.id) or coalesce(p.yonetici, false)', 'oyun.gk_yonetebilir(p.id)'),
    ('public.sohbet_yaz(text,text)', '#', 'p_kanal = ''meclis'' and not coalesce(p.yonetici, false)', 'p_kanal = ''meclis''')
  ) v(f, isaret, eski, yeni) loop
    begin d := pg_get_functiondef(r.f::regprocedure); exception when others then raise notice 'yok: %', r.f; continue; end;
    if r.isaret <> '#' and position(r.isaret in d) > 0 and position(r.eski in d) = 0 then continue; end if;
    if position(r.eski in d) = 0 then continue; end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $$;

-- 5a) Anma ve kutlama günleri
create table if not exists oyun.gk_anma (
  id bigserial primary key, ay smallint not null check (ay between 1 and 12), gun smallint not null check (gun between 1 and 31),
  yil smallint, baslik text not null, metin text not null, saygi_durusu boolean not null default false, aktif boolean not null default true);
alter table oyun.gk_anma enable row level security;
insert into oyun.gk_anma(ay, gun, yil, baslik, metin, saygi_durusu)
select * from (values
 (1, 10, 1961, 'Çalışan Gazeteciler Günü', 'Bugün Çalışan Gazeteciler Günü. Halkın haber alma hakkı için emek veren tüm basın mensuplarının gününü kutluyorum.', false),
 (3, 8, null, 'Dünya Kadınlar Günü', 'Bugün 8 Mart Dünya Kadınlar Günü. Toplumun her alanında emeği ve iradesiyle var olan bütün kadınlarımızın gününü kutluyorum.', false),
 (3, 12, 1921, 'İstiklal Marşı''nın kabulü', 'İstiklal Marşımızın Birinci Büyük Millet Meclisi tarafından kabul edilişinin %s. yıl dönümündeyiz. Millî Şairimiz Mehmet Âkif Ersoy''u rahmet ve minnetle anıyorum.', false),
 (3, 14, null, 'Tıp Bayramı', 'Bugün 14 Mart Tıp Bayramı. Sağlığımız için gece gündüz çalışan bütün sağlık emekçilerimize şükranlarımızı sunuyorum.', false),
 (3, 18, 1915, 'Çanakkale Zaferi ve Şehitleri Anma Günü', 'Çanakkale Deniz Zaferinin %s. yıl dönümündeyiz. Bu topraklar için canını veren aziz şehitlerimizi rahmetle anıyorum.', true),
 (4, 23, 1920, 'TBMM''nin açılışı', 'Türkiye Büyük Millet Meclisinin açılışının %s. yıl dönümündeyiz. Millî egemenliğin evi olan Meclisimizin kurucusu Gazi Mustafa Kemal Atatürk''ü ve Birinci Meclisin kahraman üyelerini saygıyla anıyor, Ulusal Egemenlik ve Çocuk Bayramını kutluyorum.', false),
 (5, 1, null, 'Emek ve Dayanışma Günü', 'Bugün 1 Mayıs Emek ve Dayanışma Günü. Alın teriyle ülkemizi büyüten bütün çalışanlarımızın gününü kutluyorum.', false),
 (5, 19, 1919, 'Atatürk''ü Anma, Gençlik ve Spor Bayramı', 'Gazi Mustafa Kemal Atatürk''ün Samsun''a çıkışının %s. yıl dönümündeyiz. Gençlerimizin 19 Mayıs Atatürk''ü Anma, Gençlik ve Spor Bayramını kutluyorum.', false),
 (7, 15, 2016, 'Demokrasi ve Millî Birlik Günü', '15 Temmuz darbe girişiminin %s. yıl dönümündeyiz. Milletin iradesine ve Meclisine sahip çıkarken hayatını kaybeden şehitlerimizi rahmetle anıyorum.', true),
 (7, 24, 1908, 'Basın Bayramı', 'Bugün 24 Temmuz Basın Bayramı. Özgür ve sorumlu basının demokrasimizin teminatı olduğunu bir kez daha hatırlatıyorum.', false),
 (8, 30, 1922, 'Zafer Bayramı', 'Büyük Taarruzun zaferle sonuçlanmasının %s. yıl dönümündeyiz. Başkomutan Gazi Mustafa Kemal Atatürk''ü ve aziz şehitlerimizi saygıyla anıyor, Zafer Bayramımızı kutluyorum.', false),
 (10, 29, 1923, 'Cumhuriyet Bayramı', 'Cumhuriyetimizin ilanının %s. yıl dönümündeyiz. Cumhuriyetimizin kurucusu Gazi Mustafa Kemal Atatürk''ü saygıyla anıyor, Cumhuriyet Bayramımızı kutluyorum.', false),
 (11, 10, 1938, 'Atatürk''ü Anma Günü', 'Cumhuriyetimizin kurucusu ve Meclisimizin ilk Başkanı Gazi Mustafa Kemal Atatürk''ün aramızdan ayrılışının %s. yıl dönümündeyiz. Kendisini ve silah arkadaşlarını rahmet, minnet ve saygıyla anıyorum.', true),
 (11, 24, null, 'Öğretmenler Günü', 'Bugün 24 Kasım Öğretmenler Günü. Başöğretmen Gazi Mustafa Kemal Atatürk''ü saygıyla anıyor, bütün öğretmenlerimizin gününü kutluyorum.', false),
 (12, 3, null, 'Dünya Engelliler Günü', 'Bugün 3 Aralık Dünya Engelliler Günü. Engelli yurttaşlarımızın hayatın her alanına eşit katılımı hepimizin ortak sorumluluğudur.', false),
 (12, 5, 1934, 'Kadınlara seçme ve seçilme hakkı', 'Türk kadınına milletvekili seçme ve seçilme hakkının tanınmasının %s. yıl dönümündeyiz. Bu hakkı 5 Aralık 1934''te bu çatı altında kabul eden Meclisimizi ve 1935''te Meclise giren ilk kadın milletvekillerimizi saygıyla anıyorum.', false),
 (12, 10, 1948, 'İnsan Hakları Günü', 'İnsan Hakları Evrensel Beyannamesinin kabulünün %s. yıl dönümündeyiz. Temel hak ve özgürlüklerin korunması Meclisimizin en asli görevidir.', false),
 (12, 27, 1919, 'Atatürk''ün Ankara''ya gelişi', 'Gazi Mustafa Kemal Atatürk''ün Heyet-i Temsiliye ile Ankara''ya gelişinin %s. yıl dönümündeyiz. Bu tarih, Meclisimizin de kurulacağı millî mücadelenin merkezinin Ankara olmasının başlangıcıdır.', false)
) v(ay, gun, yil, baslik, metin, saygi_durusu)
where not exists (select 1 from oyun.gk_anma a where a.ay = v.ay and a.gun = v.gun);

create or replace function oyun.gk_anma_oku(b oyun.gk_birlesim, t timestamp with time zone) returns void language plpgsql security definer set search_path to '' as $$
declare r record; g date := (t at time zone 'Europe/Istanbul')::date; m text;
begin
  for r in select * from oyun.gk_anma a where a.aktif and a.ay = extract(month from g) and a.gun = extract(day from g) order by a.id loop
    m := case when r.yil is not null and position('%s' in r.metin) > 0 then format(r.metin, extract(year from g)::int - r.yil) else replace(r.metin, '%s', '') end;
    perform oyun.gk_baskan(b.id, 'Sayın milletvekilleri, ' || m, null, t);
    if r.saygi_durusu then
      perform oyun.gk_baskan(b.id, 'Genel Kurulu bir dakikalık saygı duruşuna davet ediyorum.', null, t);
      perform oyun.gk_yaz(b.id, 'sistem', null, '(Saygı duruşunda bulunuldu.)', jsonb_build_object('anma', r.id), null, null, t);
    end if;
  end loop;
exception when others then raise warning 'gk_anma_oku: %', sqlerrm;
end $$;

-- 5b) Sunuşlarda anma; kürsüden ilk konuşma
do $$ declare d text; begin
  d := pg_get_functiondef('oyun.gk_madde_baslat(bigint,bigint,timestamptz)'::regprocedure);
  if position('gk_anma_oku' in d) = 0 then
    execute replace(d, '    perform oyun.gk_sunus(b, t);', '    perform oyun.gk_anma_oku(b, t); /*GK_ANMA*/' || chr(10) || '    perform oyun.gk_sunus(b, t);');
  end if;
  d := pg_get_functiondef('oyun.gk_soz_baslat(bigint,bigint,uuid,timestamptz)'::regprocedure);
  if position('GK_ILK_KONUSMA' in d) = 0 then
    execute replace(d, '  perform oyun.gk_baskan(p_b, m, p_veren, t);', $y$  /*GK_ILK_KONUSMA*/
  if s.tur in ('kisisel', 'grup', 'gundem_disi') and oyun.gk_vekil(s.user_id) and not exists (
       select 1 from oyun.gk_tutanak x join oyun.gk_birlesim bb on bb.id = x.birlesim_id
       where x.user_id = s.user_id and x.tur = 'konusma' and bb.donem is not distinct from (select donem from oyun.gk_birlesim where id = p_b)) then
    m := format('Sayın %s bu yasama döneminde Genel Kurul kürsüsünden ilk konuşmasını yapacak; kendisine başarılar diliyorum. ', v_ad) || m;
  end if;
  perform oyun.gk_baskan(p_b, m, p_veren, t);$y$);
  end if;
end $$;

-- 5c) Haftalık Meclis bülteni (pazar 23.40 TSİ)
create or replace function oyun.tbmm_haftalik_bulten(p_t timestamptz default null) returns jsonb language plpgsql security definer set search_path to '' as $$
declare t timestamptz := coalesce(p_t, oyun.simdi()); v_bas timestamptz := t - interval '7 days'; nb int; nk int; nv int; h record; c record; kanunlar text; v_baslik text; v_ozet text; v_metin text; anahtar text;
begin
  select count(*) into nb from oyun.gk_birlesim b where b.acilis between v_bas and t and b.durum in ('kapandi', 'acik', 'arada', 'yoklama');
  if nb = 0 then return jsonb_build_object('atlandi', 'Bu hafta birleşim yok'); end if;
  select count(distinct coalesce(x.soz_id, x.id)), count(distinct x.user_id) into nk, nv
    from oyun.gk_tutanak x join oyun.gk_birlesim b on b.id = x.birlesim_id where b.acilis between v_bas and t and x.tur = 'konusma' and not x.gizli;
  select x.user_id, min(x.ad) ad, min(x.parti_kisa) kisa, min(x.il) il, count(tp.*) alkis into h
    from oyun.gk_tutanak x join oyun.gk_birlesim b on b.id = x.birlesim_id join oyun.gk_tepki tp on tp.tutanak_id = x.id and tp.tur = 'alkis' and tp.vekil
   where b.acilis between v_bas and t and x.tur = 'konusma' and not x.gizli and x.user_id is not null
   group by x.user_id order by count(tp.*) desc, min(x.id) limit 1;
  select x.user_id, min(x.ad) ad, min(x.parti_kisa) kisa, count(distinct coalesce(x.soz_id, x.id)) n into c
    from oyun.gk_tutanak x join oyun.gk_birlesim b on b.id = x.birlesim_id
   where b.acilis between v_bas and t and x.tur = 'konusma' and not x.gizli and x.user_id is not null
   group by x.user_id order by 4 desc, min(x.id) limit 1;
  select string_agg(format('%s (%s kabul, %s ret)', o.baslik, o.kabul, o.ret), '; ' order by o.id) into kanunlar
    from oyun.gk_oylama o join oyun.gk_birlesim b on b.id = o.birlesim_id where b.acilis between v_bas and t and o.durum = 'kabul';
  anahtar := 'tbmm-hafta-' || to_char(t at time zone 'Europe/Istanbul', 'IYYY-IW');
  v_baslik := format('TBMM''de haftanın özeti: %s birleşim, %s konuşma', nb, coalesce(nk, 0));
  v_ozet := coalesce(format('Haftanın hatibi %s%s — %s alkış', h.ad, coalesce(' (' || h.kisa || ')', ''), h.alkis), format('%s milletvekili kürsüye çıktı.', coalesce(nv, 0)));
  v_metin := format('Türkiye Büyük Millet Meclisi Genel Kurulu bu hafta %s birleşim yaptı; %s milletvekili kürsüye çıkarak %s konuşma yaptı.', nb, coalesce(nv, 0), coalesce(nk, 0))
    || coalesce(format(' Haftanın en çok alkışlanan hatibi %s%s milletvekili %s oldu (%s alkış).', coalesce(h.il || ' ', ''), coalesce(h.kisa || ' ', ''), h.ad, h.alkis), '')
    || coalesce(case when c.user_id is distinct from h.user_id then format(' Kürsüye en sık çıkan milletvekili %s%s oldu (%s konuşma).', c.ad, coalesce(' (' || c.kisa || ')', ''), c.n) end, '')
    || coalesce(' Genel Kurulda kabul edilenler: ' || kanunlar || '.', ' Bu hafta Genel Kurulda kabul edilen bir öneri ya da teklif olmadı.');
  perform oyun.ajans_yayinla(anahtar, 'meclis', v_baslik, v_ozet, v_metin, 75, null, null, t);
  if h.user_id is not null then
    perform oyun.bildir(h.user_id, format('Tebrikler! Bu hafta TBMM Genel Kurulunda en çok alkış alan milletvekili sen oldun (%s alkış). Haftalık Meclis bülteninde "Haftanın hatibi" olarak yer aldın.', h.alkis), t);
  end if;
  return jsonb_build_object('birlesim', nb, 'konusma', nk, 'hatip', h.ad, 'anahtar', anahtar);
end $$;
do $$ begin
  if not exists (select 1 from cron.job where jobname = 'tbmm-haftalik-bulten') then
    perform cron.schedule('tbmm-haftalik-bulten', '40 20 * * 0', 'select oyun.tbmm_haftalik_bulten()');
  end if;
exception when others then raise notice 'cron yok: %', sqlerrm;
end $$;

-- 6) Moderasyon: kanal etiketi, Türkçe işlem adları, otomatik korumanın kaldırılması
create or replace function oyun.kanal_etiket(k text) returns text language plpgsql stable security definer set search_path to '' as $$
declare on_ text := split_part(coalesce(k,''), ':', 1); n bigint; ad text;
begin
  begin n := nullif(split_part(k, ':', 2), '')::bigint; exception when others then n := null; end;
  begin
    case on_
      when 'genel' then return 'Türkiye sohbeti';
      when 'meclis' then return 'TBMM Genel Kurulu';
      when 'parti' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' parti sohbeti';
      when 'yonetim' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' yönetim sohbeti';
      when 'duyuru' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' duyuru kanalı';
      when 'grup' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' Meclis grubu sohbeti';
      when 'il' then select i.ad into ad from oyun.iller i where i.id = n; return coalesce(ad, 'İl') || ' il sohbeti';
      when 'belediye' then select i.ad into ad from oyun.iller i where i.id = n; return coalesce(ad, 'İl') || ' belediye sohbeti';
      when 'ittifak' then select to_jsonb(x)->>'ad' into ad from oyun.ittifaklar x where x.id = n; return coalesce(ad, 'İttifak') || ' ittifak sohbeti';
      when 'og' then select to_jsonb(x)->>'ad' into ad from oyun.sohbet_grup x where x.id = n; return 'Özel grup: ' || coalesce(ad, '#' || n);
      else return coalesce(nullif(k, ''), 'bilinmeyen kanal');
    end case;
  exception when others then return k;
  end;
end $$;
create or replace function oyun.sikayet_kaynak(p_tur text, p_kayit bigint) returns text language sql stable security definer set search_path to '' as $$
  select case p_tur
    when 'mesaj' then coalesce(oyun.kanal_etiket((select m.kanal from oyun.mesajlar m where m.id = p_kayit)), 'Sohbet')
    when 'yayin' then 'Yayın' || coalesce(' (' || (select y.tur from oyun.yayinlar y where y.id = p_kayit) || ')', '')
    when 'ozel' then 'Özel mesaj'
    when 'oyuncu' then 'Oyuncu şikâyeti'
    else p_tur end
$$;
create or replace function oyun.mod_islem_ad(i text) returns text language sql immutable set search_path to '' as $$
  select case i
    when 'oto_sustur' then 'şikâyet eşiği: otomatik 24 saat susturma'
    when 'yk_sustur' then 'sohbette susturdu'
    when 'sustur1' then '1 gün susturdu' when 'sustur7' then '7 gün susturdu'
    when 'susturma_kaldir' then 'susturmayı kaldırdı'
    when 'sikayet_yok_say' then 'şikâyet: sorun yok dedi' when 'sikayet_gizle' then 'şikâyet: içeriği gizledi'
    when 'sikayet_gizle_sustur1' then 'şikâyet: gizledi + 1 gün susturdu' when 'sikayet_gizle_sustur7' then 'şikâyet: gizledi + 7 gün susturdu'
    when 'sikayet_kapat' then 'şikâyet: hesabı kapattı / engel talebi açtı'
    when 'akis_gizle' then 'Kürsü paylaşımını gizledi' when 'akis_yok_say' then 'Kürsü şikâyeti: sorun yok dedi' when 'akis_gizle_sustur1' then 'Kürsü: gizledi + 1 gün susturdu'
    when 'acil_gizle' then 'içeriği acil gizledi' when 'toplu_gizle' then 'son içeriklerini gizledi'
    when 'mod_uyari' then 'resmî uyarı verdi' when 'mod_yazili_uyari' then 'yazılı uyarı verdi' when 'uyari' then 'uyarı verdi'
    when 'mod_para_cezasi' then 'para cezası kesti' when 'mod_mesaj' then 'özel mesaj gönderdi'
    when 'yk_engel_kalici' then 'kalıcı engelledi' when 'yk_engel_sureli' then 'süreli engelledi' when 'yk_engel_kaldir' then 'engeli kaldırdı'
    when 'kapat' then 'hesabı kapattı' when 'ac' then 'hesabı yeniden açtı'
    when 'talep_ac' then 'yaptırım talebi açtı' when 'talep_onay' then 'yaptırım talebini onayladı' when 'talep_red' then 'yaptırım talebini reddetti'
    when 'kayit_onay' then 'kaydını onayladı' when 'kayit_ret' then 'kaydını reddetti'
    when 'destek_yanit' then 'destek talebini yanıtladı' when 'destek_kapat' then 'destek talebini kapattı' when 'destek_devir' then 'destek talebini devretti' when 'destek_ustlen' then 'destek talebini üstlendi'
    when 'masak_temiz' then 'MASAK: temiz dedi' when 'masak_el_koy' then 'MASAK: paraya el koydu' when 'masak_ihtar' then 'MASAK: ihtar verdi'
    when 'not_ekle' then 'not ekledi' when 'ad_soyad' then 'ad soyadını değiştirdi'
    else i end
$$;
do $$ declare d text; a2 int; begin
  d := pg_get_functiondef('public.admin_sikayetler(text)'::regprocedure);
  if position('sikayet_kaynak' in d) = 0 then
    execute replace(d, $a$'icerik', case s.tur when 'mesaj'$a$, $a$'kanal', oyun.sikayet_kaynak(s.tur, s.kayit_id), 'icerik', '[' || oyun.sikayet_kaynak(s.tur, s.kayit_id) || '] ' || case s.tur when 'mesaj'$a$);
  end if;
  d := pg_get_functiondef('public.admin_sikayet_karar(text,bigint,text,text)'::regprocedure);
  if position('sikayet_kaynak' in d) = 0 then
    execute replace(d, $b$perform oyun.mod_log(p, 'sikayet_' || p_islem, h.kad, (case p_tur$b$, $b$perform oyun.mod_log(p, 'sikayet_' || p_islem, h.kad, '[' || oyun.sikayet_kaynak(p_tur, p_kayit) || '] ' || (case p_tur$b$);
  end if;
  d := pg_get_functiondef('public.mod_dosya(text)'::regprocedure);
  if position('mod_islem_ad' in d) = 0 then
    execute replace(d, $x$jsonb_build_object('islem', k.islem, 'kad', k.kad,$x$, $x$jsonb_build_object('islem', oyun.mod_islem_ad(k.islem), 'kod', k.islem, 'kad', k.kad,$x$);
  end if;
  -- Otomatik koruma kaldırıldı: sohbet/yayın
  d := pg_get_functiondef('public.sikayet_et(text,bigint,text,text)'::regprocedure);
  if position('OTO_KORUMA_KALDIRILDI' in d) = 0 then
    d := replace(d, $a$    if n >= 3 or p_tur = 'ozel' then$a$, $b$    if p_tur = 'ozel' then /* OTO_KORUMA_KALDIRILDI 01.12.2026: 3 şikâyetle otomatik gizleme yok */$b$);
    a2 := position('  -- hesap bazında otomatik susturma' in d);
    if a2 > 0 then
      d := substr(d, 1, a2 - 1) || '  /* OTO_KORUMA_KALDIRILDI 01.12.2026: şikâyet sayısıyla otomatik susturma yok; kararı moderatör verir */' || chr(10)
           || substr(d, position('  return jsonb_build_object(''tamam'', true);' in d));
    end if;
    execute d;
  end if;
  -- Otomatik koruma kaldırıldı: Kürsü
  d := pg_get_functiondef('public.akis_sikayet_et(bigint,text)'::regprocedure);
  if position('OTO_KORUMA_KALDIRILDI' in d) = 0 then
    d := replace(d, $a$  if n >= 3 then update oyun.akis set gizli = true where id = p_id; end if;
$a$, $a$  /* OTO_KORUMA_KALDIRILDI 01.12.2026 */
$a$);
    d := replace(d, $b$  select count(distinct s.sikayetci) into n from oyun.akis_sikayet s join oyun.akis a on a.id = s.akis_id
   where a.user_id = hedef and s.zaman > t - interval '24 hours';
  if n >= 8 then
    update oyun.profiller set susturma_bitis = greatest(coalesce(susturma_bitis, t), t + interval '24 hours') where id = hedef;
  end if;
$b$, '');
    execute d;
  end if;
end $$;
