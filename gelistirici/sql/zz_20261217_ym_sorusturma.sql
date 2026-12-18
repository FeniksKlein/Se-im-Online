-- 2026.12.17-5 · YÜKSEK MAHKEME TARAFSIZLIK SORUŞTURMASI (Ercan: "soruşturma açılıp görevden alınabilsin ama kararı mahkeme değil CB versin")
-- Açan: Cumhurbaşkanı, CB Yardımcısı ya da Adalet Bakanı (gerekçe + delil).
-- Üye 24 saat içinde savunma verir. Karar yalnız Cumhurbaşkanında: görevden al / uyarı / kapat.
-- Karar, savunma verildikten ya da süresi dolduktan sonra 72 saat içinde verilmezse soruşturma düşer.
-- Sınırlar: üye başına tek açık soruşturma; sonuçlanan soruşturmadan sonra aynı üyeye 72 saat yenisi yok;
-- Cumhurbaşkanı 7 günde en çok 1 üyeyi görevden alabilir; görevden alınan 14 gün Yüksek Mahkeme'ye dönemez.
-- Oyuncu verisi değişmez; yeni tablo + fonksiyon.

insert into bakim.fonksiyon_yedek(zaman,aciklama,ad,tanim)
select now(),'2026-12-17 ym tarafsızlık soruşturması öncesi',p.oid::regprocedure::text,pg_get_functiondef(p.oid)
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where (n.nspname='public' and p.proname in ('adliye_mahkeme','adliye_hakim_al','adliye_hakim_ata'))
   or (n.nspname='oyun' and p.proname='yargic_uygunluk');

create table if not exists oyun.ym_sorusturma(
  id bigserial primary key,
  sira smallint not null,
  uye uuid not null,
  acan uuid not null,
  acan_unvan text not null,
  gerekce text not null,
  deliller text,
  bas timestamptz not null,
  savunma_son timestamptz not null,
  savunma text,
  savunma_at timestamptz,
  durum text not null default 'acik' check (durum in ('acik','gorevden_alindi','uyari','kapatildi','dustu')),
  karar_veren uuid,
  karar_gerekce text,
  karar_at timestamptz
);
create unique index if not exists ym_sorusturma_tek_acik on oyun.ym_sorusturma(uye) where durum='acik';
create index if not exists ym_sorusturma_durum on oyun.ym_sorusturma(durum, bas desc);
alter table oyun.ym_sorusturma enable row level security;
revoke all on oyun.ym_sorusturma from anon, authenticated;

-- Karar için son an: savunma verildiyse savunma anından, verilmediyse savunma süresinin bitişinden 72 saat.
create or replace function oyun.ym_sorusturma_karar_son(s oyun.ym_sorusturma)
 returns timestamptz language sql immutable set search_path to ''
as $f$ select coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval '72 hours' $f$;

create or replace function oyun.ym_sorusturma_acan_unvan(u uuid)
 returns text language sql stable security definer set search_path to ''
as $f$
 select case
  when exists(select 1 from oyun.makamlar where user_id=u and tur='cb' and bit is null) then 'Cumhurbaşkanı'
  when exists(select 1 from oyun.makamlar where user_id=u and tur='cb_yardimcisi' and bit is null) then 'Cumhurbaşkanı Yardımcısı'
  when exists(select 1 from oyun.makamlar where user_id=u and tur='bakan' and bakanlik='adalet' and bit is null) then 'Adalet Bakanı'
 end
$f$;

-- Görevden alınan 14 gün Yüksek Mahkeme'ye dönemez (hangi yoldan atanırsa atansın).
create or replace function oyun.ym_sorusturma_bekleme_bitis(u uuid)
 returns timestamptz language sql stable security definer set search_path to ''
as $f$ select max(karar_at)+interval '14 days' from oyun.ym_sorusturma where uye=u and durum='gorevden_alindi' $f$;

create or replace function oyun.tg_ym_sorusturma_donus_koru()
 returns trigger language plpgsql set search_path to ''
as $f$
declare v timestamptz;
begin
 if new.user_id is null then return new; end if;
 if tg_op='UPDATE' and new.user_id is not distinct from old.user_id then return new; end if;
 v := oyun.ym_sorusturma_bekleme_bitis(new.user_id);
 if v is not null and v > oyun.simdi() then
  raise exception 'Cumhurbaşkanınca görevden alınan bu kişi 14 gün geçmeden yeniden Yüksek Mahkeme üyesi olamaz. Bekleme % tarihinde dolacak.',
   to_char(v at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 return new;
end $f$;
drop trigger if exists ym_sorusturma_donus_koru on oyun.mahkeme_uye;
create trigger ym_sorusturma_donus_koru before insert or update of user_id on oyun.mahkeme_uye
 for each row execute function oyun.tg_ym_sorusturma_donus_koru();

create or replace function oyun.yargic_uygunluk(u uuid)
 returns text language sql stable set search_path to ''
as $function$
  select case
    when not exists (select 1 from oyun.profiller where id = u and not yasakli) then 'Oyuncu bulunamadı.'
    when exists (select 1 from oyun.profiller where id = u and parti_id is not null) then 'Yargıç adayı bir partiye üye olmamalı; önce partisinden ayrılmalı.'
    when exists (select 1 from oyun.makamlar where user_id = u and bit is null) then 'Yargıç adayı başka bir makamda görevli olmamalı.'
    when exists (select 1 from oyun.mahkeme_uye where user_id = u) then 'Bu oyuncu zaten Yüksek Mahkeme üyesi.'
    when oyun.ym_sorusturma_bekleme_bitis(u) > oyun.simdi() then
      'Cumhurbaşkanınca görevden alınan kişi 14 gün yargıç olamaz (' || to_char(oyun.ym_sorusturma_bekleme_bitis(u) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI') || ' tarihine kadar).'
    else null end
$function$;

-- 1) Soruşturma aç
create or replace function public.ym_sorusturma_ac(p_sira integer, p_gerekce text, p_deliller text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); u uuid; unvan text; yeni bigint; g text; dl text; son_kapanis timestamptz; cb uuid;
begin
 unvan := oyun.ym_sorusturma_acan_unvan(p.id);
 if unvan is null then raise exception 'Tarafsızlık soruşturmasını yalnız Cumhurbaşkanı, Cumhurbaşkanı Yardımcısı ya da Adalet Bakanı açabilir.'; end if;
 select user_id into u from oyun.mahkeme_uye where sira = p_sira;
 if u is null then raise exception 'Bu koltukta üye yok.'; end if;
 if u = p.id then raise exception 'Kendin hakkında soruşturma açamazsın.'; end if;
 if exists (select 1 from oyun.ym_sorusturma where uye = u and durum = 'acik') then raise exception 'Bu üye hakkında zaten açık bir soruşturma var.'; end if;
 select max(karar_at) into son_kapanis from oyun.ym_sorusturma where uye = u and durum <> 'acik';
 if son_kapanis is not null and son_kapanis > t - interval '72 hours' then
  raise exception 'Bu üye hakkındaki son soruşturma % tarihinde sonuçlandı; yenisi 72 saat sonra açılabilir.', to_char(son_kapanis at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 if exists (select 1 from oyun.ym_sorusturma where acan = p.id and bas > t - interval '24 hours') then raise exception 'Günde bir soruşturma açabilirsin.'; end if;
 g := oyun.metin_temizle(p_gerekce, 3000);
 if char_length(coalesce(trim(g),'')) < 30 then raise exception 'Gerekçe en az 30 karakter olmalı: hangi davranışın tarafsızlığı bozduğunu yaz.'; end if;
 -- 18.12.2026: delil isteğe bağlı; boş bırakılınca metin_temizle "Mesaj boş olamaz." diye soruşturmayı engelliyordu.
 if nullif(btrim(coalesce(p_deliller,'')),'') is not null then dl := oyun.metin_temizle(p_deliller, 2000); end if;
 insert into oyun.ym_sorusturma(sira, uye, acan, acan_unvan, gerekce, deliller, bas, savunma_son)
 values (p_sira, u, p.id, unvan, g, dl, t, t + interval '24 hours') returning id into yeni;
 perform oyun.bildir(u, format('%s %s, Yüksek Mahkeme üyeliğinle ilgili tarafsızlık soruşturması açtı (#%s). Savunmanı 24 saat içinde Adliye > Yüksek Mahkeme bölümünden verebilirsin. Kararı Cumhurbaşkanı verecek.', unvan, p.kad, yeni), t);
 select user_id into cb from oyun.makamlar where tur = 'cb' and bit is null limit 1;
 if cb is not null and cb <> p.id then
  perform oyun.bildir(cb, format('%s %s, Yüksek Mahkeme üyesi %s hakkında tarafsızlık soruşturması açtı (#%s). Savunmadan sonra karar senin: Adliye > Yüksek Mahkeme.', unvan, p.kad, oyun.kad(u), yeni), t);
 end if;
 perform oyun.olay('adliye', format('%s %s, Yüksek Mahkeme üyesi %s hakkında tarafsızlık soruşturması açtı. Üyenin savunma süresi 24 saat; kararı Cumhurbaşkanı verecek.', unvan, p.kad, oyun.kad(u)), null, null, t);
 return jsonb_build_object('tamam', true, 'id', yeni);
end $f$;

-- 2) Savunma
create or replace function public.ym_sorusturma_savunma(p_id bigint, p_metin text)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; m text; cb uuid;
begin
 select * into s from oyun.ym_sorusturma where id = p_id for update;
 if s.id is null or s.durum <> 'acik' then raise exception 'Soruşturma açık değil.'; end if;
 if s.uye <> p.id then raise exception 'Savunmayı yalnız hakkında soruşturma açılan üye verebilir.'; end if;
 if s.savunma is not null then raise exception 'Savunmanı zaten verdin.'; end if;
 if t > s.savunma_son then raise exception 'Savunma süresi doldu.'; end if;
 m := oyun.metin_temizle(p_metin, 3000);
 if char_length(coalesce(trim(m),'')) < 20 then raise exception 'Savunma en az 20 karakter olmalı.'; end if;
 update oyun.ym_sorusturma set savunma = m, savunma_at = t where id = p_id;
 select user_id into cb from oyun.makamlar where tur = 'cb' and bit is null limit 1;
 if cb is not null then
  perform oyun.bildir(cb, format('Yüksek Mahkeme üyesi %s, hakkındaki tarafsızlık soruşturmasına (#%s) savunmasını verdi. Kararını 72 saat içinde Adliye > Yüksek Mahkeme bölümünden ver; vermezsen soruşturma düşer.', p.kad, p_id), t);
 end if;
 perform oyun.olay('adliye', format('Yüksek Mahkeme üyesi %s, hakkındaki tarafsızlık soruşturmasına savunmasını verdi.', p.kad), null, null, t);
 return jsonb_build_object('tamam', true);
end $f$;

-- 3) Cumhurbaşkanı kararı
create or replace function public.ym_sorusturma_karar(p_id bigint, p_karar text, p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; g text; son_alma timestamptz; uye_kad text;
begin
 if not exists (select 1 from oyun.makamlar where user_id = p.id and tur = 'cb' and bit is null) then raise exception 'Soruşturma kararını yalnız Cumhurbaşkanı verebilir.'; end if;
 if p_karar not in ('gorevden_al','uyari','kapat') then raise exception 'Karar: görevden al, uyarı ya da kapat.'; end if;
 select * into s from oyun.ym_sorusturma where id = p_id for update;
 if s.id is null or s.durum <> 'acik' then raise exception 'Soruşturma açık değil.'; end if;
 if s.savunma is null and t < s.savunma_son then
  raise exception 'Üyenin savunma hakkı sürüyor. Savunma verilince ya da % tarihinde süre dolunca karar verebilirsin.', to_char(s.savunma_son at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 if t > oyun.ym_sorusturma_karar_son(s) then raise exception 'Karar süresi doldu; soruşturma düştü.'; end if;
 g := oyun.metin_temizle(p_gerekce, 2000);
 if char_length(coalesce(trim(g),'')) < 20 then raise exception 'Karar gerekçesi en az 20 karakter olmalı.'; end if;
 uye_kad := oyun.kad(s.uye);
 if p_karar = 'gorevden_al' then
  select max(karar_at) into son_alma from oyun.ym_sorusturma where karar_veren = p.id and durum = 'gorevden_alindi';
  if son_alma is not null and son_alma > t - interval '7 days' then
   raise exception 'Cumhurbaşkanı 7 günde en çok bir Yüksek Mahkeme üyesini görevden alabilir. Yeni görevden alma % tarihinden sonra mümkün.', to_char((son_alma + interval '7 days') at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
  end if;
  update oyun.ym_sorusturma set durum = 'gorevden_alindi', karar_veren = p.id, karar_gerekce = g, karar_at = t where id = p_id;
  if exists (select 1 from oyun.mahkeme_uye where sira = s.sira and user_id = s.uye) then
   perform oyun.mahkeme_indir(s.sira, p.id, format('Cumhurbaşkanı tarafsızlık soruşturması (#%s) sonucunda görevden aldı. Gerekçe: %s', p_id, g), t);
  end if;
  perform oyun.bildir(s.uye, format('Cumhurbaşkanı, tarafsızlık soruşturması (#%s) sonucunda seni Yüksek Mahkeme üyeliğinden görevden aldı. 14 gün yeniden yargıç olamazsın. Gerekçe: %s', p_id, g), t);
  perform oyun.olay('adliye', format('Cumhurbaşkanı %s, tarafsızlık soruşturması sonucunda %s adlı üyeyi Yüksek Mahkeme''den görevden aldı. Gerekçe: %s', p.kad, uye_kad, g), null, null, t);
 elsif p_karar = 'uyari' then
  update oyun.ym_sorusturma set durum = 'uyari', karar_veren = p.id, karar_gerekce = g, karar_at = t where id = p_id;
  perform oyun.bildir(s.uye, format('Cumhurbaşkanı, tarafsızlık soruşturması (#%s) sonucunda sana uyarı verdi; görevine devam ediyorsun. Gerekçe: %s', p_id, g), t);
  perform oyun.olay('adliye', format('Cumhurbaşkanı %s, tarafsızlık soruşturması sonucunda Yüksek Mahkeme üyesi %s için uyarı kararı verdi. Gerekçe: %s', p.kad, uye_kad, g), null, null, t);
 else
  update oyun.ym_sorusturma set durum = 'kapatildi', karar_veren = p.id, karar_gerekce = g, karar_at = t where id = p_id;
  perform oyun.bildir(s.uye, format('Cumhurbaşkanı, hakkındaki tarafsızlık soruşturmasını (#%s) kapattı; görevine devam ediyorsun.', p_id), t);
  perform oyun.olay('adliye', format('Cumhurbaşkanı %s, Yüksek Mahkeme üyesi %s hakkındaki tarafsızlık soruşturmasını kapattı. Gerekçe: %s', p.kad, uye_kad, g), null, null, t);
 end if;
 if s.acan <> p.id then
  perform oyun.bildir(s.acan, format('Açtığın tarafsızlık soruşturması (#%s) sonuçlandı: %s.', p_id,
   case p_karar when 'gorevden_al' then 'üye görevden alındı' when 'uyari' then 'üyeye uyarı verildi' else 'soruşturma kapatıldı' end), t);
 end if;
 return jsonb_build_object('tamam', true);
end $f$;

-- 4) Zamanlayıcı: süresi geçen ya da üyeliği zaten biten soruşturmalar düşer.
create or replace function oyun.ym_sorusturma_tick()
 returns integer language plpgsql security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); s oyun.ym_sorusturma; n int := 0;
begin
 for s in select * from oyun.ym_sorusturma where durum = 'acik' for update skip locked loop
  if not exists (select 1 from oyun.mahkeme_uye where user_id = s.uye) then
   update oyun.ym_sorusturma set durum = 'dustu', karar_gerekce = 'Üyenin Yüksek Mahkeme görevi başka sebeple sona erdi.', karar_at = t where id = s.id;
   n := n + 1;
  elsif t > oyun.ym_sorusturma_karar_son(s) then
   update oyun.ym_sorusturma set durum = 'dustu', karar_gerekce = 'Cumhurbaşkanı süresinde karar vermedi.', karar_at = t where id = s.id;
   perform oyun.bildir(s.uye, format('Hakkındaki tarafsızlık soruşturması (#%s) Cumhurbaşkanı süresinde karar vermediği için düştü; görevine devam ediyorsun.', s.id), t);
   perform oyun.olay('adliye', format('Yüksek Mahkeme üyesi %s hakkındaki tarafsızlık soruşturması, süresinde karar verilmediği için düştü.', oyun.kad(s.uye)), null, null, t);
   n := n + 1;
  end if;
 end loop;
 return n;
end $f$;

do $$ begin
 if exists (select 1 from cron.job where jobname = 'ym-sorusturma') then perform cron.unschedule('ym-sorusturma'); end if;
 perform cron.schedule('ym-sorusturma', '*/5 * * * *', 'select oyun.ym_sorusturma_tick()');
end $$;

-- 5) Mahkeme paneline soruşturmalar
select oyun.sokak_yama_uygula('public.adliye_mahkeme()'::regprocedure,
 '    ''cb_miyim'', exists (select 1 from oyun.makamlar where user_id = p.id and tur = ''cb'' and bit is null),',
 '    ''sorusturma_acabilir'', oyun.ym_sorusturma_acan_unvan(p.id) is not null, -- ym_sorusturma_20261217
    ''sorusturmalar'', coalesce((select jsonb_agg(jsonb_build_object(''id'', s.id, ''sira'', s.sira, ''uye'', oyun.kad(s.uye), ''benim'', s.uye = p.id,
        ''acan'', oyun.kad(s.acan), ''acan_unvan'', s.acan_unvan, ''gerekce'', s.gerekce, ''deliller'', s.deliller, ''bas'', s.bas,
        ''savunma_son'', s.savunma_son, ''savunma'', s.savunma, ''savunma_at'', s.savunma_at, ''karar_son'', coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval ''72 hours'',
        ''durum'', s.durum, ''karar_veren'', oyun.kad(s.karar_veren), ''karar_gerekce'', s.karar_gerekce, ''karar_at'', s.karar_at,
        ''karar_verilebilir'', s.durum = ''acik'' and (s.savunma is not null or t >= s.savunma_son) and t <= coalesce(least(s.savunma_at, s.savunma_son), s.savunma_son) + interval ''72 hours'') order by (s.durum = ''acik'') desc, s.id desc)
      from (select * from oyun.ym_sorusturma where durum = ''acik'' or karar_at > t - interval ''14 days'' order by id desc limit 15) s), ''[]''::jsonb),
    ''cb_miyim'', exists (select 1 from oyun.makamlar where user_id = p.id and tur = ''cb'' and bit is null),');

-- 6) Eski yönlendirme metinleri
create or replace function public.adliye_hakim_al(p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
begin
 raise exception 'Yüksek Mahkeme üyesi doğrudan görevden alınamaz. Önce tarafsızlık soruşturması açılır, üye savunma verir, sonra Cumhurbaşkanı karar verir (Adliye > Yüksek Mahkeme > Tarafsızlık soruşturması).';
end $function$;

select oyun.sokak_yama_uygula('public.adliye_hakim_ata(text)'::regprocedure,
 'Görevden alma yalnız Meclis''''in 3/5 oyuyla olur.',
 'Görevden alma için tarafsızlık soruşturması açılır, kararı Cumhurbaşkanı verir.');

revoke all on function oyun.ym_sorusturma_tick(), oyun.ym_sorusturma_acan_unvan(uuid) from public, anon, authenticated;
grant execute on function public.ym_sorusturma_ac(integer,text,text), public.ym_sorusturma_savunma(bigint,text), public.ym_sorusturma_karar(bigint,text,text) to authenticated;
