-- 03.12.2026 · TALEP KUTUSU: "YÖNETİME DEVRET" BAŞ MODERATÖRLERE DE GELİR (sürüm 2026.12.03-12)
-- İstek (Ercan): "Mod ekibinde yönetime devret deyince baş moderatörlere de gelsin."
-- • destek_talep.devir_eden: talebi Kurucu (oyun yönetimi) masasına devreden görevli. mod_kutu_devret('kurucu') yazar.
-- • oyun.mod_kutu_gorur: Kurucu masasındaki DEVREDİLMİŞ talepleri baş moderatörler de görür, yanıtlar, kapatır, başka masaya devreder.
--   Oyuncunun doğrudan Kurucu masasına düşen talepleri (görevli/kurucu hakkındaki şikâyetler, öneriler) yalnız kurucuda kalır.
--   Kimse kendi açtığı ya da kendisi hakkındaki talebi görmez (eski kural aynen).
-- • Devredilince kurucuya ek olarak devredeni hariç bütün baş moderatörlere bildirim gider.
-- • Açık olup daha önce devredilmiş talepler mod_kayit'tan (destek_devir "#id → kurucu") işaretlenir.
-- Mağaza güncellemesi gerekmez (Talep kutusu listesi sunucudan gelir). Tekrar çalıştırmak güvenlidir.

alter table oyun.destek_talep add column if not exists devir_eden uuid references oyun.profiller(id);

create or replace function oyun.mod_kutu_gorur(p oyun.profiller, x oyun.destek_talep)
 returns boolean language sql stable set search_path to '' as $f$
  select coalesce(p.yonetici, false)
      or (x.user_id <> p.id and x.hedef is distinct from p.id
          and exists (select 1 from oyun.moderatorler m where m.user_id = p.id)
          and (coalesce(x.masa, 'oyuncu') <> 'kurucu'
               or (x.devir_eden is not null and oyun.bas_mod(p.id))))   /* devret_basmod */
$f$;

select oyun._yama('public.mod_kutu_devret(bigint,text,text)',
  $a$  update oyun.destek_talep set masa = p_masa, son_hareket = t, durum = 'yeni' where id = d.id;$a$,
  $b$  update oyun.destek_talep set masa = p_masa, son_hareket = t, durum = 'yeni',
         devir_eden = case when p_masa = 'kurucu' then p.id else null end where id = d.id; /*DEVRET_BASMOD*/
  if p_masa = 'kurucu' then
    perform oyun.bildir(b.user_id, format('Talep kutusu: #%s yönetime devredildi (%s).%s Baş moderatör olarak sen de yanıtlayabilirsin: Moderasyon Merkezi › Talep kutusu.',
      d.id, oyun.mod_kod(p.id), coalesce(' Not: ' || nullif(btrim(p_not), ''), '')), t)
      from oyun.moderatorler b where b.rutbe = 'bas' and b.user_id <> p.id and oyun.bas_mod(b.user_id)
        and b.user_id <> d.user_id and b.user_id is distinct from d.hedef;
  end if;$b$,
  $c$DEVRET_BASMOD$c$, true);

-- Geçmiş: açık talepler içinde Kurucu masasına devredilmiş olanları işaretle
update oyun.destek_talep d set devir_eden = l.user_id
  from (select distinct on ((substring(k.ayrinti from '#(\d+)'))::bigint) (substring(k.ayrinti from '#(\d+)'))::bigint tid, k.user_id
          from oyun.mod_kayit k where k.islem = 'destek_devir' and k.ayrinti ~ '^#\d+ → kurucu'
         order by (substring(k.ayrinti from '#(\d+)'))::bigint, k.zaman desc) l
 where d.id = l.tid and d.masa = 'kurucu' and d.durum <> 'kapali' and d.devir_eden is null;
