-- 2026-12-18 Yüksek Mahkeme aktiflik kuralı + tam yetkili baş moderatör imzası (canlıya uygulandı)
-- Üye 48 saat oyuna girmezse kendisi ve atayan makam uyarılır; 72 saat girmezse üyelik düşer, koltuk yeniden doldurulur.
create table if not exists oyun.mahkeme_aktiflik_uyari (sira smallint primary key, user_id uuid not null, uyari_at timestamptz not null);
alter table oyun.mahkeme_aktiflik_uyari enable row level security;

CREATE OR REPLACE FUNCTION oyun.mahkeme_koltuk_sorumlusu(p_sira smallint)
 RETURNS uuid
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select case p_sira
    when 1 then (select m.user_id from oyun.makamlar m where m.tur = 'cb' and m.bit is null limit 1)
    when 2 then oyun.baro_baskan()
    when 3 then (select m.user_id from oyun.makamlar m where m.tur = 'tbmm' and m.bit is null limit 1)
  end
$function$
;

CREATE OR REPLACE FUNCTION oyun.mahkeme_aktiflik_tick()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t timestamptz := oyun.simdi(); r record; s uuid; n int := 0; kaynak text;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.mahkeme_aktiflik')) then return 0; end if;
  delete from oyun.mahkeme_aktiflik_uyari w
   where not exists (select 1 from oyun.mahkeme_uye u join oyun.profiller p on p.id = u.user_id
                      where u.sira = w.sira and u.user_id = w.user_id and p.son_gorulme < t - interval '48 hours');
  for r in select u.sira, u.user_id, p.son_gorulme from oyun.mahkeme_uye u join oyun.profiller p on p.id = u.user_id
            where u.user_id is not null and p.son_gorulme < t - interval '48 hours' loop
    s := oyun.mahkeme_koltuk_sorumlusu(r.sira);
    kaynak := case r.sira when 1 then 'Cumhurbaşkanı' when 2 then 'Baro başkanı' else 'TBMM Başkanı' end;
    if r.son_gorulme < t - interval '72 hours' then
      perform oyun.mahkeme_indir(r.sira, null, '72 saattir oyuna girmediği için (Yüksek Mahkeme aktiflik kuralı).', t);
      delete from oyun.mahkeme_aktiflik_uyari where sira = r.sira;
      if s is not null then
        perform oyun.bildir(s, format('%s 72 saattir oyuna girmediği için Yüksek Mahkeme %s. üyeliği düştü. Koltuğa %s olarak yeni ve aktif bir üye belirlemen gerekiyor.',
          oyun.kad(r.user_id), r.sira, kaynak), t);
      end if;
      n := n + 1;
    elsif not exists (select 1 from oyun.mahkeme_aktiflik_uyari w where w.sira = r.sira and w.user_id = r.user_id) then
      insert into oyun.mahkeme_aktiflik_uyari(sira, user_id, uyari_at) values (r.sira, r.user_id, t)
        on conflict (sira) do update set user_id = excluded.user_id, uyari_at = excluded.uyari_at;
      perform oyun.bildir(r.user_id, format('Yüksek Mahkeme aktiflik uyarısı: 48 saattir oyuna girmedin. %s saatine kadar oyuna girmezsen Yüksek Mahkeme üyeliğin düşecek.',
        to_char((r.son_gorulme + interval '72 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
      if s is not null then
        perform oyun.bildir(s, format('Bilgi: Yüksek Mahkeme %s. üyesi %s 48 saattir oyuna girmiyor. %s saatine kadar girmezse üyeliği düşecek ve koltuk için yeni atama gerekecek.',
          r.sira, oyun.kad(r.user_id), to_char((r.son_gorulme + interval '72 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
      end if;
    end if;
  end loop;
  return n;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.baro_mahkeme_sure_tick()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t timestamptz := oyun.simdi(); r oyun.baro_mahkeme_sure; bb uuid; v uuid;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.baro_mahkeme_sure')) then return 0; end if;
  -- Koltuk doluysa süre kaydını temizle
  if exists (select 1 from oyun.mahkeme_uye where sira = 2 and user_id is not null) then
    delete from oyun.baro_mahkeme_sure where sira = 2;
    return 0;
  end if;
  bb := oyun.baro_baskan();
  select * into r from oyun.baro_mahkeme_sure where sira = 2;
  -- Kalıcı kural: koltuk boşsa baro başkanına 24 saat süre
  if r.sira is null then
    insert into oyun.baro_mahkeme_sure(sira, son) values (2, t + interval '24 hours') returning * into r;
  end if;
  -- İlk uyarı (ya da başkan değiştiyse yeni başkana uyarı)
  if bb is not null and (r.uyari_at is null or r.bildirilen is distinct from bb) and t < r.son then
    perform oyun.bildir(bb, format('Yüksek Mahkeme''de Baro''ya ait 2. üye koltuğu boş. Baro başkanı olarak atamayı %s saatine kadar yapmalısın (Adliye › Baro › Yüksek Mahkeme ataması). Süre içinde atama yapılmazsa son 24 saatte oyunda aktif olan, şartları taşıyan bir avukat kurayla atanacak.',
      to_char(r.son at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), t);
    update oyun.baro_mahkeme_sure set uyari_at = t, bildirilen = bb where sira = 2;
  end if;
  -- Son 2 saat hatırlatması
  if bb is not null and r.hatirlatma_at is null and t >= r.son - interval '2 hours' and t < r.son then
    perform oyun.bildir(bb, format('Hatırlatma: Yüksek Mahkeme Baro üyesi ataması için süre %s saatinde doluyor. Atama yapılmazsa kurayla bir avukat atanacak.',
      to_char(r.son at time zone 'Europe/Istanbul', 'HH24:MI')), t);
    update oyun.baro_mahkeme_sure set hatirlatma_at = t where sira = 2;
  end if;
  if t < r.son then return 0; end if;
  -- Süre doldu: son 24 saatte aktif, şartları taşıyan avukatlardan kura (adaylık onayı verenler öncelikli)
  select u.user_id into v
    from oyun.baro_uyeleri u join oyun.profiller pr on pr.id = u.user_id
   where u.durum = 'aktif' and not pr.yasakli and oyun.avukat_ruhsatli(u.user_id)
     and pr.son_gorulme >= t - interval '24 hours'
     and u.user_id is distinct from bb
     and oyun.yargic_uygunluk(u.user_id) is null
   order by exists (select 1 from oyun.mahkeme_aday_riza z where z.aday = u.user_id and z.aktif) desc, (pr.son_gorulme >= t - interval '6 hours') desc, random()
   limit 1;
  if v is null then
    update oyun.baro_mahkeme_sure set son = t + interval '12 hours', uyari_at = null, hatirlatma_at = null where sira = 2;
    perform oyun.olay('adliye', 'Yüksek Mahkeme Baro üyesi için şartları taşıyan aktif avukat bulunamadı; atama süresi 12 saat uzatıldı.', null, null, t);
    return 1;
  end if;
  perform oyun.mahkeme_oturt(2::smallint, v, null, t);
  perform oyun.gazete_ekle('duyuru', 'Yüksek Mahkeme 2. üye ataması',
    format('Baro başkanlığı süresi içinde atama yapmadığı için %s, son 24 saatte aktif avukatlar arasından kurayla Yüksek Mahkeme 2. üyesi olarak atanmıştır.', oyun.kad(v)), null, t);
  if bb is not null then
    perform oyun.bildir(bb, format('Süre içinde atama yapılmadığı için %s kurayla Yüksek Mahkeme 2. üyesi olarak atandı.', oyun.kad(v)), t);
  end if;
  delete from oyun.baro_mahkeme_sure where sira = 2;
  return 1;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.mod_imza(p oyun.profiller)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select case when exists (select 1 from oyun.moderatorler m where m.user_id = p.id) then 'Oyun Yöneticisi ' || oyun.mod_kod(p.id)
              when p.yonetici then 'Oyun Kurucusu'
              else 'Oyun Yönetimi' end
$function$
;

CREATE OR REPLACE FUNCTION oyun.mod_kod(u uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select coalesce((select 'G-' || lpad(kod_no::text, 2, '0') from oyun.moderatorler where user_id = u and kod_no is not null),
                  case when coalesce((select yonetici from oyun.profiller where id = u), false) then 'Yönetici' else 'Görevli' end)
$function$
;

select cron.schedule('mahkeme-aktiflik', '2-59/10 * * * *', 'select oyun.mahkeme_aktiflik_tick()')
 where not exists (select 1 from cron.job where jobname = 'mahkeme-aktiflik');
