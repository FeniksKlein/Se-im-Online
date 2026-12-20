-- 20.12.2026 · YÜKSEK MAHKEME ÜYELİĞİ: KARARI MAHKEME VERİR, CUMHURBAŞKANI DEĞİL
-- Ercan: "Canlıya al; bununla ilgili soru gelirse gerçek hayattan cevapla, doğrusu bu."
-- Gerçek dayanak: Anayasa m.147 — üyelik, mahkûmiyetle kendiliğinden ya da Mahkeme'nin
-- üye tamsayısının salt çoğunluğu kararıyla sona erer. Yürütmenin görevden alma yetkisi yoktur.
-- Yeni usul:
--  * Her oyuncu (7 günlük hesap) ihbar edebilir; CB'nin ek yetkisi yok. Günde 1 ihbar.
--  * Mahkemede kesinleşmemiş davası olan kişi ihbar edemez.
--  * Üye 24 saat savunma verir; sonra öteki üyeler 48 saat gizli oy kullanır (görevden al / uyarı / kapat).
--  * Görevden alma = üye tamsayısının salt çoğunluğu (3 koltukta 2 oy). Uyarı da aynı eşikle.
--  * Sonuçlanan ve görevden almayla bitmeyen ihbardan sonra aynı üyeye 7 gün yeni ihbar yok.
--  * Boşalan koltuğu, koltuğun asıl kaynağı (CB / Meclis / Baro) kendi usulüyle doldurur (mahkeme_indir aynen).
-- Uygulamanın çağırdığı RPC adları ve parametreleri DEĞİŞMEDİ (eski telefonlar çalışmaya devam eder).

create table if not exists oyun.ym_sorusturma_oy (
  sorusturma_id bigint not null references oyun.ym_sorusturma(id),
  uye uuid not null,
  karar text not null check (karar in ('gorevden_al','uyari','kapat')),
  gerekce text,
  zaman timestamptz not null,
  primary key (sorusturma_id, uye)
);
alter table oyun.ym_sorusturma_oy enable row level security;
alter table oyun.ym_sorusturma add column if not exists oylama_bildirildi boolean not null default false;

-- Oylama süresi: savunma verilince ya da savunma süresi dolunca başlar, 48 saat sürer.
create or replace function oyun.ym_sorusturma_karar_son(s oyun.ym_sorusturma)
 returns timestamptz language sql immutable set search_path to ''
as $f$ select coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '48 hours' $f$;

create or replace function oyun.ym_uye_tamsayi() returns int language sql stable set search_path to ''
as $f$ select count(*)::int from oyun.mahkeme_uye $f$;

create or replace function oyun.ym_salt_cogunluk() returns int language sql stable set search_path to ''
as $f$ select (oyun.ym_uye_tamsayi() / 2) + 1 $f$;

-- İhbarı kim yapabilir? null = yapabilir, değilse sebep.
create or replace function oyun.ym_ihbar_engel(u uuid) returns text language sql stable security definer set search_path to ''
as $f$
 select case
  when not exists (select 1 from oyun.profiller where id = u and not yasakli) then 'Oyuncu bulunamadı.'
  when exists (select 1 from oyun.profiller where id = u and olusturma > oyun.simdi() - interval '7 days') then 'İhbar için hesabın en az 7 günlük olmalı.'
  when exists (select 1 from oyun.adliye_davalar d where not coalesce(d.kesin, false) and (d.davaci = u or d.davali = u)) then
   'Mahkemede kesinleşmemiş davanda taraf olduğun için o dava bitene kadar üyeler hakkında ihbarda bulunamazsın.'
  else null end
$f$;

-- Eski isim korunur (uygulama "sorusturma_acabilir" için buna bakıyordu): artık açanın sıfatı.
create or replace function oyun.ym_sorusturma_acan_unvan(u uuid) returns text language sql stable security definer set search_path to ''
as $f$
 select case when oyun.ym_ihbar_engel(u) is not null then null
  when exists(select 1 from oyun.makamlar where user_id=u and tur='cb' and bit is null) then 'Cumhurbaşkanı'
  when exists(select 1 from oyun.makamlar where user_id=u and tur='cb_yardimcisi' and bit is null) then 'Cumhurbaşkanı Yardımcısı'
  when exists(select 1 from oyun.makamlar where user_id=u and tur='bakan' and bakanlik='adalet' and bit is null) then 'Adalet Bakanı'
  when exists(select 1 from oyun.mahkeme_uye where user_id=u) then 'Yüksek Mahkeme üyesi'
  else 'Vatandaş' end
$f$;

create or replace function public.ym_sorusturma_ac(p_sira integer, p_gerekce text, p_deliller text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); u uuid; unvan text; yeni bigint; g text; dl text; son_kapanis timestamptz; engel text; r record;
begin
 engel := oyun.ym_ihbar_engel(p.id);
 if engel is not null then raise exception '%', engel; end if;
 unvan := oyun.ym_sorusturma_acan_unvan(p.id);
 select user_id into u from oyun.mahkeme_uye where sira = p_sira;
 if u is null then raise exception 'Bu koltukta üye yok.'; end if;
 if u = p.id then raise exception 'Kendin hakkında ihbarda bulunamazsın.'; end if;
 if exists (select 1 from oyun.ym_sorusturma where uye = u and durum = 'acik') then raise exception 'Bu üye hakkında zaten süren bir inceleme var.'; end if;
 select max(karar_at) into son_kapanis from oyun.ym_sorusturma where uye = u and durum <> 'acik';
 if son_kapanis is not null and son_kapanis > t - interval '7 days' then
  raise exception 'Bu üye hakkındaki son inceleme % tarihinde sonuçlandı; aynı üye hakkında 7 gün yeni ihbar yapılamaz.', to_char(son_kapanis at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 if exists (select 1 from oyun.ym_sorusturma where acan = p.id and bas > t - interval '24 hours') then raise exception 'Günde bir ihbarda bulunabilirsin.'; end if;
 g := oyun.metin_temizle(p_gerekce, 3000);
 if char_length(coalesce(trim(g),'')) < 30 then raise exception 'Gerekçe en az 30 karakter olmalı: hangi davranışın tarafsızlığı bozduğunu yaz. Verilen bir mahkeme kararı gerekçe olamaz.'; end if;
 if nullif(btrim(coalesce(p_deliller,'')),'') is not null then dl := oyun.metin_temizle(p_deliller, 2000); end if;
 insert into oyun.ym_sorusturma(sira, uye, acan, acan_unvan, gerekce, deliller, bas, savunma_son)
 values (p_sira, u, p.id, unvan, g, dl, t, t + interval '24 hours') returning id into yeni;
 perform oyun.bildir(u, format('%s hakkında Yüksek Mahkeme''ye tarafsızlık ihbarında bulundu (#%s). Savunmanı 24 saat içinde Adliye > Yüksek Mahkeme bölümünden verebilirsin. Kararı Mahkeme''nin öteki üyeleri gizli oyla verecek.', p.kad, yeni), t);
 for r in select user_id from oyun.mahkeme_uye where user_id is not null and user_id <> u and user_id <> p.id loop
  perform oyun.bildir(r.user_id, format('Yüksek Mahkeme üyesi %s hakkında tarafsızlık ihbarı yapıldı (#%s). Savunmadan sonra 48 saat içinde oyunu Adliye > Yüksek Mahkeme bölümünden kullanacaksın.', oyun.kad(u), yeni), t);
 end loop;
 perform oyun.olay('adliye', format('Yüksek Mahkeme üyesi %s hakkında tarafsızlık ihbarı yapıldı. Üyenin savunma süresi 24 saat; kararı Mahkeme''nin öteki üyeleri gizli oyla verecek.', oyun.kad(u)), null, null, t);
 return jsonb_build_object('tamam', true, 'id', yeni);
end $function$;

-- Sonuç hesaplama. p_son = süre doldu mu.
create or replace function oyun.ym_sorusturma_sonuclandir(p_id bigint, t timestamptz, p_son boolean)
 returns text language plpgsql security definer set search_path to ''
as $function$
declare s oyun.ym_sorusturma; gerekli int := oyun.ym_salt_cogunluk(); n_al int; n_uy int; n_oy int; n_secmen int; sonuc text; g text; uye_kad text; r record;
begin
 select * into s from oyun.ym_sorusturma where id = p_id for update;
 if s.id is null or s.durum <> 'acik' then return null; end if;
 select count(*) filter (where o.karar='gorevden_al'), count(*) filter (where o.karar='uyari'), count(*)
   into n_al, n_uy, n_oy
   from oyun.ym_sorusturma_oy o where o.sorusturma_id = p_id and exists (select 1 from oyun.mahkeme_uye m where m.user_id = o.uye);
 select count(*) into n_secmen from oyun.mahkeme_uye where user_id is not null and user_id <> s.uye and user_id is distinct from s.acan;
 if n_al >= gerekli then sonuc := 'gorevden_alindi';
 elsif not p_son and n_oy < n_secmen then return null;   -- oylama sürüyor
 elsif n_oy = 0 then sonuc := 'dustu';
 elsif n_al + n_uy >= gerekli then sonuc := 'uyari';
 else sonuc := 'kapatildi'; end if;
 uye_kad := oyun.kad(s.uye);
 g := format('Yüksek Mahkeme kararı (gizli oy): görevden alma %s, uyarı %s, kapatma %s. Gerekli çoğunluk: üye tamsayısı %s''ün salt çoğunluğu = %s.',
            n_al, n_uy, n_oy - n_al - n_uy, oyun.ym_uye_tamsayi(), gerekli);
 if sonuc = 'dustu' then g := 'Süresinde hiçbir üye oy kullanmadı; ihbar düştü.'; end if;
 update oyun.ym_sorusturma set durum = sonuc, karar_veren = null, karar_gerekce = g, karar_at = t where id = p_id;
 if sonuc = 'gorevden_alindi' then
  if exists (select 1 from oyun.mahkeme_uye where sira = s.sira and user_id = s.uye) then
   perform oyun.mahkeme_indir(s.sira, null, format('Yüksek Mahkeme, tarafsızlık incelemesi (#%s) sonucunda üye tamsayısının salt çoğunluğuyla üyeliğini sona erdirdi.', p_id), t);
  end if;
  perform oyun.bildir(s.uye, format('Yüksek Mahkeme, tarafsızlık incelemesi (#%s) sonucunda üyeliğini sona erdirdi. 14 gün yeniden yargıç olamazsın. %s', p_id, g), t);
  perform oyun.olay('adliye', format('Yüksek Mahkeme, tarafsızlık incelemesi sonucunda %s adlı üyenin üyeliğini sona erdirdi. Boşalan koltuğu kendi kaynağı yeniden dolduracak.', uye_kad), null, null, t);
 elsif sonuc = 'uyari' then
  perform oyun.bildir(s.uye, format('Yüksek Mahkeme, tarafsızlık incelemesi (#%s) sonucunda sana uyarı verdi; görevine devam ediyorsun.', p_id), t);
  perform oyun.olay('adliye', format('Yüksek Mahkeme, üye %s hakkındaki tarafsızlık incelemesinde uyarı kararı verdi.', uye_kad), null, null, t);
 elsif sonuc = 'kapatildi' then
  perform oyun.bildir(s.uye, format('Yüksek Mahkeme, hakkındaki tarafsızlık ihbarını (#%s) reddetti; görevine devam ediyorsun.', p_id), t);
  perform oyun.olay('adliye', format('Yüksek Mahkeme, üye %s hakkındaki tarafsızlık ihbarını reddetti.', uye_kad), null, null, t);
 else
  perform oyun.bildir(s.uye, format('Hakkındaki tarafsızlık ihbarı (#%s) süresinde oy kullanılmadığı için düştü; görevine devam ediyorsun.', p_id), t);
  perform oyun.olay('adliye', format('Yüksek Mahkeme üyesi %s hakkındaki tarafsızlık ihbarı, süresinde karar verilmediği için düştü.', uye_kad), null, null, t);
 end if;
 if s.acan is not null and s.acan <> s.uye then
  perform oyun.bildir(s.acan, format('Yaptığın tarafsızlık ihbarı (#%s) sonuçlandı: %s.', p_id,
   case sonuc when 'gorevden_alindi' then 'üyenin üyeliği sona erdi' when 'uyari' then 'üyeye uyarı verildi' when 'kapatildi' then 'ihbar reddedildi' else 'ihbar düştü' end), t);
 end if;
 return sonuc;
end $function$;

-- Aynı RPC: artık üyelerin oyu. (Eski uygulamada yalnız CB'ye görünen düğme; CB'ye açık mesaj döner.)
create or replace function public.ym_sorusturma_karar(p_id bigint, p_karar text, p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; g text; sonuc text;
begin
 if not oyun.mahkeme_uyesi_mi(p.id) then
  raise exception 'Yüksek Mahkeme üyeliğiyle ilgili kararı Cumhurbaşkanı değil, Mahkeme''nin öteki üyeleri gizli oyla verir (Anayasa m.147 gibi). Cumhurbaşkanı yalnız ihbarda bulunabilir.';
 end if;
 if p_karar not in ('gorevden_al','uyari','kapat') then raise exception 'Oy: görevden al, uyarı ya da kapat.'; end if;
 select * into s from oyun.ym_sorusturma where id = p_id for update;
 if s.id is null or s.durum <> 'acik' then raise exception 'İnceleme açık değil.'; end if;
 if s.uye = p.id then raise exception 'Kendi hakkındaki incelemede oy kullanamazsın.'; end if;
 if s.acan = p.id then raise exception 'İhbarı yapan üye olarak bu incelemede oy kullanamazsın.'; end if;
 if s.savunma is null and t < s.savunma_son then
  raise exception 'Üyenin savunma hakkı sürüyor. Oylama savunma verilince ya da % tarihinde başlar.', to_char(s.savunma_son at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 if t > oyun.ym_sorusturma_karar_son(s) then raise exception 'Oylama süresi doldu.'; end if;
 if exists (select 1 from oyun.ym_sorusturma_oy where sorusturma_id = p_id and uye = p.id) then raise exception 'Bu incelemede oyunu zaten kullandın.'; end if;
 if nullif(btrim(coalesce(p_gerekce,'')),'') is not null then g := oyun.metin_temizle(p_gerekce, 2000); end if;
 insert into oyun.ym_sorusturma_oy(sorusturma_id, uye, karar, gerekce, zaman) values (p_id, p.id, p_karar, g, t);
 sonuc := oyun.ym_sorusturma_sonuclandir(p_id, t, false);
 return jsonb_build_object('tamam', true, 'sonuc', sonuc);
end $function$;

create or replace function oyun.ym_sorusturma_tick() returns integer language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; n int := 0; r record;
begin
 for s in select * from oyun.ym_sorusturma where durum = 'acik' for update skip locked loop
  if not exists (select 1 from oyun.mahkeme_uye where user_id = s.uye) then
   update oyun.ym_sorusturma set durum = 'dustu', karar_gerekce = 'Üyenin Yüksek Mahkeme görevi başka sebeple sona erdi.', karar_at = t where id = s.id;
   n := n + 1;
  elsif t > oyun.ym_sorusturma_karar_son(s) then
   perform oyun.ym_sorusturma_sonuclandir(s.id, t, true); n := n + 1;
  elsif not s.oylama_bildirildi and (s.savunma is not null or t >= s.savunma_son) then
   update oyun.ym_sorusturma set oylama_bildirildi = true where id = s.id;
   for r in select user_id from oyun.mahkeme_uye where user_id is not null and user_id <> s.uye and user_id is distinct from s.acan loop
    perform oyun.bildir(r.user_id, format('Üye %s hakkındaki tarafsızlık incelemesinde (#%s) oylama başladı. Oyunu %s tarihine kadar Adliye > Yüksek Mahkeme bölümünden kullan.',
      oyun.kad(s.uye), s.id, to_char(oyun.ym_sorusturma_karar_son(s) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI')), t);
   end loop;
  end if;
 end loop;
 return n;
end $function$;

create or replace function public.ym_sorusturma_savunma(p_id bigint, p_metin text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; m text;
begin
 select * into s from oyun.ym_sorusturma where id = p_id for update;
 if s.id is null or s.durum <> 'acik' then raise exception 'İnceleme açık değil.'; end if;
 if s.uye <> p.id then raise exception 'Savunmayı yalnız hakkında ihbar yapılan üye verebilir.'; end if;
 if s.savunma is not null then raise exception 'Savunmanı zaten verdin.'; end if;
 if t > s.savunma_son then raise exception 'Savunma süresi doldu.'; end if;
 m := oyun.metin_temizle(p_metin, 3000);
 if char_length(coalesce(trim(m),'')) < 20 then raise exception 'Savunma en az 20 karakter olmalı.'; end if;
 update oyun.ym_sorusturma set savunma = m, savunma_at = t where id = p_id;
 perform oyun.olay('adliye', format('Yüksek Mahkeme üyesi %s, hakkındaki tarafsızlık ihbarına savunmasını verdi; öteki üyelerin oylaması başlıyor.', p.kad), null, null, t);
 return jsonb_build_object('tamam', true);
end $function$;

-- Bekleme metinleri: artık görevden almayı Mahkeme yapıyor.
create or replace function oyun.tg_ym_sorusturma_donus_koru() returns trigger language plpgsql set search_path to ''
as $function$
declare v timestamptz;
begin
 if new.user_id is null then return new; end if;
 if tg_op='UPDATE' and new.user_id is not distinct from old.user_id then return new; end if;
 v := oyun.ym_sorusturma_bekleme_bitis(new.user_id);
 if v is not null and v > oyun.simdi() then
  raise exception 'Yüksek Mahkeme kararıyla üyeliği sona eren bu kişi 14 gün geçmeden yeniden üye olamaz. Bekleme % tarihinde dolacak.',
   to_char(v at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 return new;
end $function$;

create or replace function oyun.yargic_uygunluk(u uuid) returns text language sql stable set search_path to ''
as $function$
  select case
    when not exists (select 1 from oyun.profiller where id = u and not yasakli) then 'Oyuncu bulunamadı.'
    when exists (select 1 from oyun.profiller where id = u and parti_id is not null) then 'Yargıç adayı bir partiye üye olmamalı; önce partisinden ayrılmalı.'
    when exists (select 1 from oyun.makamlar where user_id = u and bit is null) then 'Yargıç adayı başka bir makamda görevli olmamalı.'
    when exists (select 1 from oyun.mahkeme_uye where user_id = u) then 'Bu oyuncu zaten Yüksek Mahkeme üyesi.'
    when oyun.ym_sorusturma_bekleme_bitis(u) > oyun.simdi() then
      'Yüksek Mahkeme kararıyla üyeliği sona eren kişi 14 gün yargıç olamaz (' || to_char(oyun.ym_sorusturma_bekleme_bitis(u) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI') || ' tarihine kadar).'
    else null end
$function$;

-- Mahkeme paneli: oylama alanları (yeni ekran) + karar süresi 48 saat.
create or replace function public.adliye_mahkeme()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); vekil boolean;
begin
  vekil := exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null);
  return jsonb_build_object(
    'ayar', (select to_jsonb(a) - 'id' from oyun.mahkeme_ayar a),
    'uyeler', (select jsonb_agg(jsonb_build_object('sira', u.sira, 'kaynak', u.kaynak, 'kad', oyun.kad(u.user_id), 'bas', u.bas, 'gorev_bit', u.gorev_bit,
         'bos_since', u.bos_since, 'benim', u.user_id = p.id,
         'adaylar', case when u.user_id is null and u.kaynak = 'meclis' then coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.aday), 'oy', x.n) order by x.n desc)
              from (select o.aday, count(*) n from oyun.mahkeme_meclis_oy o join oyun.makamlar m on m.user_id = o.vekil and m.tur = 'mv' and m.bit is null
                    where o.sira = u.sira group by o.aday) x), '[]'::jsonb) end,
         'oyum', (select oyun.kad(o.aday) from oyun.mahkeme_meclis_oy o where o.sira = u.sira and o.vekil = p.id),
         'azil', (select jsonb_build_object('id', z.id, 'teklif_eden', oyun.kad(z.teklif_eden), 'gerekce', z.gerekce, 'bit', z.bit,
                    'kabul', (select count(*) from oyun.mahkeme_azil_oy o where o.azil_id = z.id and o.oy = 'kabul'),
                    'ret', (select count(*) from oyun.mahkeme_azil_oy o where o.azil_id = z.id and o.oy = 'ret'),
                    'oyum', (select o.oy from oyun.mahkeme_azil_oy o where o.azil_id = z.id and o.vekil = p.id))
                  from oyun.mahkeme_azil z where z.uye = u.user_id and z.durum = 'acik' limit 1)) order by u.sira) from oyun.mahkeme_uye u),
    'salt_cogunluk', oyun.salt_cogunluk(), 'azil_gerekli', oyun.mahkeme_azil_gerekli(),
    'vekil_miyim', vekil, 'uye_miyim', oyun.mahkeme_uyesi_mi(p.id),
    'sorusturma_acabilir', oyun.ym_sorusturma_acan_unvan(p.id) is not null, -- ym_sorusturma_20261217
    'ihbar_engel', oyun.ym_ihbar_engel(p.id), 'ym_gerekli', oyun.ym_salt_cogunluk(), 'ym_tamsayi', oyun.ym_uye_tamsayi(), -- ym_bagimsiz_20261220
    'sorusturmalar', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'sira', s.sira, 'uye', oyun.kad(s.uye), 'benim', s.uye = p.id,
        'acan', oyun.kad(s.acan), 'acan_unvan', s.acan_unvan, 'gerekce', s.gerekce, 'deliller', s.deliller, 'bas', s.bas,
        'savunma_son', s.savunma_son, 'savunma', s.savunma, 'savunma_at', s.savunma_at, 'karar_son', (coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '48 hours'),
        'durum', s.durum, 'karar_veren', oyun.kad(s.karar_veren), 'karar_gerekce', s.karar_gerekce, 'karar_at', s.karar_at,
        -- eski ekran "Karar ver"i yalnız CB'ye gösteriyordu; artık CB karar vermediği için yalnız oy verebilen üyede true.
        'karar_verilebilir', s.durum = 'acik' and oyun.mahkeme_uyesi_mi(p.id) and s.uye <> p.id and s.acan is distinct from p.id
             and (s.savunma is not null or t >= s.savunma_son) and t <= (coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '48 hours')
             and not exists (select 1 from oyun.ym_sorusturma_oy o where o.sorusturma_id = s.id and o.uye = p.id),
        'oylama_acik', s.durum = 'acik' and (s.savunma is not null or t >= s.savunma_son) and t <= (coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '48 hours'),
        'oy_verebilir', s.durum = 'acik' and oyun.mahkeme_uyesi_mi(p.id) and s.uye <> p.id and s.acan is distinct from p.id
             and (s.savunma is not null or t >= s.savunma_son) and t <= (coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '48 hours')
             and not exists (select 1 from oyun.ym_sorusturma_oy o where o.sorusturma_id = s.id and o.uye = p.id),
        'oyum', (select o.karar from oyun.ym_sorusturma_oy o where o.sorusturma_id = s.id and o.uye = p.id),
        'oy_sayisi', (select count(*) from oyun.ym_sorusturma_oy o where o.sorusturma_id = s.id),
        'secmen', (select count(*) from oyun.mahkeme_uye m where m.user_id is not null and m.user_id <> s.uye and m.user_id is distinct from s.acan)) order by (s.durum = 'acik') desc, s.id desc)
      from (select * from oyun.ym_sorusturma where durum = 'acik' or karar_at > t - interval '14 days' order by id desc limit 15) s), '[]'::jsonb),
    'cb_miyim', exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'cb' and bit is null),
    'yargic_olabilir', oyun.yargic_uygunluk(p.id) is null,
    'juri_gorevlerim', coalesce((select jsonb_agg(jsonb_build_object('dava_id', j.dava_id, 'bit', i.bit, 'oyum', j.oy)) from oyun.adliye_juri j
        join oyun.adliye_istinaf i on i.dava_id = j.dava_id where j.user_id = p.id and i.durum = 'acik'), '[]'::jsonb),
    'aym', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'kanun_id', b.kanun_id, 'kanun', k.baslik, 'kanun_no', k.no, 'kanun_tur', k.tur,
        'parti', (select kisa from oyun.partiler where id = b.parti_id), 'basvuran', oyun.kad(b.basvuran), 'gerekce', b.gerekce,
        'gorus', b.gorus, 'gorus_veren', oyun.kad(b.gorus_veren), 'bas', b.bas, 'karar_son', b.karar_son, 'durum', b.durum,
        'karar_gerekce', b.karar_gerekce, 'karar_at', b.karar_at, 'hakim', oyun.kad(b.hakim),
        'oy_sayi', (select count(*) from oyun.aym_oy o where o.basvuru_id = b.id),
        'oyum', (select o.karar from oyun.aym_oy o where o.basvuru_id = b.id and o.uye = p.id),
        'gorus_verebilirim', b.durum = 'acik' and (k.teklif_eden = p.id or exists (select 1 from oyun.partiler where id = k.teklif_parti and gb = p.id)),
        'oylar', case when b.durum <> 'acik' then (select jsonb_agg(jsonb_build_object('uye', oyun.kad(o.uye), 'karar', o.karar, 'gerekce', o.gerekce) order by o.zaman)
                  from oyun.aym_oy o where o.basvuru_id = b.id) end) order by b.id desc)
        from (select * from oyun.aym_basvuru order by id desc limit 30) b join oyun.kanunlar k on k.id = b.kanun_id), '[]'::jsonb),
    'aym_kanunlar', case when exists (select 1 from oyun.partiler pa where pa.gb = p.id and not pa.kapali
                                        and exists (select 1 from oyun.makamlar m where m.tur = 'mv' and m.bit is null and (select z.parti_id from oyun.profiller z where z.id = m.user_id /* mv_guncel_parti */) = pa.id))
      then coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'no', k.no, 'baslik', k.baslik, 'tur', k.tur, 'sonuc_at', k.sonuc_at) order by k.sonuc_at desc)
        from oyun.kanunlar k where k.durum = 'yururlukte' and k.tur not in ('anayasa','iptal')
          and k.sonuc_at >= t - make_interval(days => (select aym_gun from oyun.mahkeme_ayar))
          and k.teklif_parti is distinct from (select id from oyun.partiler where gb = p.id and not kapali limit 1)
          and not exists (select 1 from oyun.aym_basvuru b where b.kanun_id = k.id and b.durum = 'acik')), '[]'::jsonb) end
  );
end $function$;
