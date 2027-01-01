-- 01.01.2027 · KAYDI YARIDA KALANA HATIRLATMA
-- 21 Aralık'tan beri hesap açanların %14'ü kayıt formunu bitirmedi; hiçbirinin cihazı kayıtlı değildi (cihaz_kaydet başvuru gönderilmeden kabul etmiyordu).
-- 1) Formu henüz göndermemiş hesap da cihazını kaydedebilir. 2) Ertesi gün 12.00-20.59 arasında BİR KEZ telefona hatırlatma gider.
alter table oyun.yeni_oyuncu_ayar add column if not exists yarim_hatirlat boolean not null default true;

create or replace function public.cihaz_kaydet(p_token text, p_platform text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare u uuid := auth.uid(); p oyun.profiller;
begin
  if coalesce(length(p_token), 0) < 20 or length(p_token) > 4096 then raise exception 'Geçersiz cihaz anahtarı.'; end if;
  -- 04.12.2026: onay bekleyen başvuru sahibi · 01.01.2027: formu henüz göndermemiş hesap da (yarım kayıt hatırlatması)
  if u is not null and not exists (select 1 from oyun.profiller x where x.id = u)
     and exists (select 1 from oyun_yonetim.kayit_basvurulari b where b.user_id = u and b.durum = 'beklemede') then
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
end $function$;

create or replace function oyun.kayit_yarim_hatirlat_tick()
returns integer language plpgsql security definer set search_path to '' as $function$
declare t timestamptz := oyun.simdi(); yerel timestamp := oyun.simdi() at time zone 'Europe/Istanbul'; n int := 0; x record;
begin
  if not coalesce((select a.aktif and a.yarim_hatirlat from oyun.yeni_oyuncu_ayar a where a.id), false) or not oyun.push_acik() then return 0; end if;
  if extract(hour from yerel) not between 12 and 20 then return 0; end if;
  for x in select b.user_id from oyun_yonetim.kayit_basvurulari b
     where b.olusturma >= (yerel::date - 1)::timestamp at time zone 'Europe/Istanbul'
       and b.olusturma < yerel::date::timestamp at time zone 'Europe/Istanbul'
       and b.olusturma < t - interval '12 hours'
       and b.durum = 'beklemede' and b.basvuru_at is null
       and exists (select 1 from oyun.cihazlar c where c.user_id = b.user_id)
       -- telefonunda başka bir hesapla zaten oynayan kişiye gitmez: cihaz anahtarı tek hesaba bağlıdır (cihazlar_pkey)
       and not exists (select 1 from oyun.profiller p where p.id = b.user_id)
       and not exists (select 1 from oyun.akilli_bildirim k where k.user_id = b.user_id and k.anahtar = 'yo_yarim')
     order by b.olusturma limit 300 loop
    begin
      insert into oyun.akilli_bildirim (user_id, anahtar, zaman) values (x.user_id, 'yo_yarim', t);
      insert into oyun.push_kuyruk (user_id, tur, anahtar, baslik, govde, veri)
      values (x.user_id, 'yolculuk', 'yo_yarim', 'Kaydın yarım kaldı', 'Adını yaz, ilini seç, oyuna gir. İki bilgi yeter; başlangıç paran hazır.', '{"ekran":"gundem"}'::jsonb);
      n := n + 1;
    exception when others then raise warning 'kayit_yarim: %', sqlerrm; end;
  end loop;
  return n;
end $function$;
revoke all on function oyun.kayit_yarim_hatirlat_tick() from public, anon, authenticated;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('kayit_yarim_hatirlat', 'select oyun.kayit_yarim_hatirlat_tick()', 30, 11, 202, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk;
