-- 22.12.2026 · ÇOKLU HESAP MENÜSÜ TEMİZLİĞİ (Ercan: "Çok eski hesaplar da var, sürekli 10 bildirim olarak duruyor")
--  Bildirim sayısı ile ekrandaki "AYNI CİHAZ" listesi artık aynı kaynaktan gelir: oyun.coklu_acik_cihaz().
--  Bir ortak cihaz ancak şu iki durumdan birinde listede kalır:
--   1) son 7 günde o cihazı kullanan en az 2 açık (engelsiz, onaysız) hesap varsa, ya da
--   2) son 7 günde o cihazı kullanan bir hesap çoklu hesap kısıtına takılı, inceleme bekliyorsa.
--  Hiçbir hesap, oturum ya da onay kaydı silinmez/değişmez; eski hesap aynı cihazdan yine girerse küme kendiliğinden geri gelir.
--  Zayıf işaret (benzer cihaz izi) yalnız son 7 gün, en yeni 20 küme; güçlü işaretlerin altında.
create or replace function oyun.coklu_acik_cihaz()
returns setof text language sql stable set search_path to 'oyun', 'public', 'pg_temp' as $f$
  with ortak as materialized (
    select o.cihaz from oyun.oturumlar o where o.cihaz is not null group by o.cihaz having count(distinct o.user_id) > 1),
  taze as materialized (
    select distinct o.cihaz, o.user_id from ortak k join oyun.oturumlar o on o.cihaz = k.cihaz
      join oyun.profiller pr on pr.id = o.user_id
     where o.son > oyun.simdi() - interval '7 days' and not coalesce(pr.yasakli, false)
       and not exists (select 1 from oyun.hesap_onay h where h.user_id = o.user_id))
  select z.cihaz from taze z group by z.cihaz
  having count(*) > 1 or bool_or(oyun.suphe(z.user_id) is not null)
$f$;
revoke all on function oyun.coklu_acik_cihaz() from public, anon, authenticated;

do $yama$
declare y record; d text; n int;
begin
  for y in select * from (values
    ('public.mod_merkez()', $a$(select count(*) from (
                   select o.cihaz from oyun.oturumlar o join oyun.profiller pr on pr.id = o.user_id
                    where o.cihaz is not null and not pr.yasakli and not exists (select 1 from oyun.hesap_onay h where h.user_id = o.user_id)
                    group by o.cihaz having count(distinct o.user_id) > 1) z)$a$, $b$(select count(*) from oyun.coklu_acik_cihaz())$b$)
  ) v(f, eski, yeni) loop
    d := pg_get_functiondef(y.f::regprocedure);
    continue when position(y.yeni in d) > 0;
    n := (length(d) - length(replace(d, y.eski, ''))) / length(y.eski);
    if n <> 1 then raise exception '%: yama noktası % kez bulundu: %', y.f, n, y.eski; end if;
    if to_regclass('bakim.fonksiyon_yedek') is not null
       and not exists (select 1 from bakim.fonksiyon_yedek b where b.ad = y.f and b.aciklama = '2026-12-22 coklu hesap temiz') then
      insert into bakim.fonksiyon_yedek(zaman, aciklama, ad, tanim) values (now(), '2026-12-22 coklu hesap temiz', y.f, d);
    end if;
    execute replace(d, y.eski, y.yeni);
  end loop;
end $yama$;

-- Liste hızlandırma: hesap bilgisi (oy sayısı, kısıt) her oturum satırı için değil, hesap başına bir kez hesaplanır.
create or replace function public.admin_supheler()
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('coklu_hesap'); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    -- Güçlü: aynı cihaz kimliği (bildirim sayısıyla aynı kaynak) · Zayıf: aynı cihaz izi (aynı model telefonlarda çakışabilir)
    'cihaz', coalesce((
      with iz_kume as materialized (
        select oi.iz from oyun.oturumlar oi join oyun.profiller pi on pi.id = oi.user_id
         where oi.iz is not null and oi.son > t - interval '7 days' and not coalesce(pi.yasakli, false)
           and not exists (select 1 from oyun.hesap_onay hi where hi.user_id = oi.user_id)
         group by oi.iz having count(distinct oi.user_id) > 1 order by max(oi.son) desc limit 20),
      uye as materialized (
        select 'cihaz' tur, o.cihaz anahtar, o.user_id, max(o.son) son from oyun.coklu_acik_cihaz() c join oyun.oturumlar o on o.cihaz = c group by o.cihaz, o.user_id
        union all
        select 'iz', o.iz, o.user_id, max(o.son) from iz_kume i join oyun.oturumlar o on o.iz = i.iz
         where o.son > t - interval '7 days' group by o.iz, o.user_id),
      hesap as materialized (
        select pr.id, jsonb_build_object('kad', pr.kad, 'olusturma', pr.olusturma, 'yasakli', pr.yasakli,
                 'onayli', exists (select 1 from oyun.hesap_onay h where h.user_id = pr.id),
                 'oy', (select count(*) from oyun.oylar where secmen = pr.id),
                 'engel', oyun.suphe(pr.id) is not null) j
          from (select distinct user_id from uye) u join oyun.profiller pr on pr.id = u.user_id)
      select jsonb_agg(z.k order by z.tur, z.son desc) from (
        select u.tur, max(u.son) son, jsonb_build_object('tur', u.tur, 'son', max(u.son), 'hesaplar', jsonb_agg(h.j order by u.son desc)) k
          from uye u join hesap h on h.id = u.user_id group by u.tur, u.anahtar having count(*) > 1) z), '[]'::jsonb),
    -- Zayıf: son 7 günde aynı bağlantı adresinden 3+ hesap (aile/okul/operatör olabilir; tek başına delil değildir)
    'ip', coalesce((select jsonb_agg(jsonb_build_object('sayi', n, 'hesaplar', h) order by n desc) from (
        select count(distinct pr.id) n, jsonb_agg(distinct pr.kad) h from oyun.oturumlar o join oyun.profiller pr on pr.id = o.user_id
        where o.ip is not null and o.son > t - interval '7 days' group by o.ip having count(distinct pr.id) >= 3 limit 30) z), '[]'::jsonb));
end $function$;
