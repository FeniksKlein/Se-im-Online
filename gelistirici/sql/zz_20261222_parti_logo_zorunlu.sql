-- 22.12.2026: Parti logosunda zorunlu değişim süresi (canlıda: parti_logo_zorunlu_degisim_20261222).
-- Süre açmak: insert into oyun_yonetim.parti_logo_zorunlu(parti_id, eski_amblem, sebep, son) … ; süre dolunca logo değişmemişse kaldırılır.
-- 23.12.2026 15.00 süreli CYP/DETP/TBP kayıtları yalnız canlıya elle eklendi; bu dosyada yoktur.
create table if not exists oyun_yonetim.parti_logo_zorunlu (
  id bigint generated always as identity primary key,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  eski_amblem text not null,
  sebep text not null,
  son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','degisti','kaldirildi','iptal')),
  acildi timestamptz not null default now(),
  kapandi timestamptz
);
create unique index if not exists parti_logo_zorunlu_tek on oyun_yonetim.parti_logo_zorunlu(parti_id) where durum = 'bekliyor';
alter table oyun_yonetim.parti_logo_zorunlu enable row level security;
revoke all on oyun_yonetim.parti_logo_zorunlu from public, anon, authenticated;

create or replace function oyun_yonetim.parti_logo_zorunlu_tick()
returns void language plpgsql security definer set search_path to '' as $f$
declare r record; pa oyun.partiler; t timestamptz := oyun.simdi(); v_bek boolean;
begin
  for r in select * from oyun_yonetim.parti_logo_zorunlu where durum = 'bekliyor' for update skip locked loop
    select * into pa from oyun.partiler where id = r.parti_id for update;
    if pa.id is null or pa.kapali then
      update oyun_yonetim.parti_logo_zorunlu set durum = 'iptal', kapandi = t where id = r.id;
    elsif pa.amblem is distinct from r.eski_amblem then
      update oyun_yonetim.parti_logo_zorunlu set durum = 'degisti', kapandi = t where id = r.id;
    elsif t >= r.son then
      v_bek := exists(select 1 from oyun.parti_logo l where l.parti_id = pa.id and l.durum = 'bekliyor');
      perform oyun.logo_geri_al(pa.id, 'kaldirildi', null, 'Verilen sürede değiştirilmedi: ' || r.sebep);
      update oyun_yonetim.parti_logo_zorunlu set durum = 'kaldirildi', kapandi = t where id = r.id;
      if pa.gb is not null then
        perform oyun.bildir(pa.gb, format('Oyun Yönetimi: %s logosu, verilen sürede değiştirilmediği için kaldırıldı ve partiniz oyunun tanımladığı ambleme döndü. Sebep: %s. %s', pa.ad, r.sebep,
          case when v_bek then 'Gönderdiğiniz yeni logo incelemede; onaylanırsa yayına girer.'
               else 'Kurallara uygun yeni bir logoyu dilediğiniz zaman gönderebilirsiniz.' end), t);
      end if;
      perform oyun.olay('parti', pa.kisa || ' parti logosu oyun yönetimince kaldırıldı', null, pa.id, t);
    end if;
  end loop;
end $f$;
revoke all on function oyun_yonetim.parti_logo_zorunlu_tick() from public, anon, authenticated;

-- Zorunlu değişim süresindeki parti 3 günlük beklemeye takılmasın
do $p$
declare d text := pg_get_functiondef('public.parti_logo_durum(bigint)'::regprocedure);
  a text := $a$and durum = 'kabul' and karar_at >= coalesce(a.standart_at, '-infinity'::timestamptz);$a$;
  b text := $b$and durum = 'kabul' and karar_at >= coalesce(a.standart_at, '-infinity'::timestamptz)
     and not exists (select 1 from oyun_yonetim.parti_logo_zorunlu z where z.parti_id = pa.id and z.durum = 'bekliyor' and z.eski_amblem = pa.amblem);$b$;
begin
  if position('parti_logo_zorunlu' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, a, ''))) <> length(a) then raise exception 'parti_logo_durum: yama yeri bulunamadı'; end if;
  execute replace(d, a, b);
end $p$;

do $c$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('parti-logo-zorunlu', '*/5 * * * *', 'select oyun_yonetim.parti_logo_zorunlu_tick()');
  end if;
end $c$;
