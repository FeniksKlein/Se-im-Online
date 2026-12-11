-- =====================================================================
--  11.12.2026 · UNVANLAR ARTIK GÖREV DEĞİŞİNCE ~1 DAKİKADA GÜNCELLENİR
--  Destek #1949 (MKerem): parti sözcüsü olunca adının yanında "Parti Sözcüsü" yazmıyor;
--  milletvekilliğinden belediye başkanlığına geçenlerde "Milletvekili" yazısı kalıyor.
--  Sebep: unvan önbelleği yalnız her gece 00.00'da (TR) toptan yenileniyordu. Gün içinde
--  atanan/görevi değişen kişinin unvanı ertesi geceye kadar eski kalıyordu. Ayrıca belediye
--  başkanları da tam 00.00'da göreve başladığı için gece yenilemesiyle aynı dakikaya denk
--  gelip bir gün boyunca eski unvanda kalabiliyordu.
--  Çözüm (yük getirmeden): görev tablolarında bir değişiklik olunca yalnız ETKİLENEN kişi
--  küçük bir kuyruğa yazılır; her dakika çalışan hafif iş yalnız kuyruktaki kişilerin
--  unvanını yeniden hesaplar. Kuyruk boşsa hiçbir şey yapmaz. Gece 00.00 toptan yenileme
--  aynen sürer (güvenlik ağı).
--  Tekrar çalıştırılabilir. Uygulamanın çağırdığı işlevlerin imzaları DEĞİŞMEDİ.
-- =====================================================================

create table if not exists oyun.unvan_kuyruk (
  user_id uuid primary key,
  zaman timestamptz not null default now()
);
alter table oyun.unvan_kuyruk enable row level security;
revoke all on oyun.unvan_kuyruk from anon, authenticated;

-- Görev tablosundaki satır değişince eski ve yeni kişiyi kuyruğa yaz.
-- TG_ARGV[0] = kişi sütununun adı (user_id, gb, baskan, hedef, basbakan, id ...)
create or replace function oyun.unvan_kuyruga_yaz()
returns trigger language plpgsql security definer set search_path to '' as $function$
declare
  k text := tg_argv[0];
  e uuid; y uuid;
begin
  if tg_op <> 'INSERT' then e := nullif(to_jsonb(old) ->> k, '')::uuid; end if;
  if tg_op <> 'DELETE' then y := nullif(to_jsonb(new) ->> k, '')::uuid; end if;
  if e is not null then
    insert into oyun.unvan_kuyruk (user_id) values (e) on conflict (user_id) do nothing;
  end if;
  if y is not null and y is distinct from e then
    insert into oyun.unvan_kuyruk (user_id) values (y) on conflict (user_id) do nothing;
  end if;
  return null;
end $function$;

do $$
declare r record;
begin
  for r in select * from (values
      ('makamlar','user_id'), ('parti_sozcu','user_id'), ('parti_gby','user_id'),
      ('il_baskanlik','user_id'), ('makam_yardimci','user_id'), ('mahkeme_uye','user_id'),
      ('icisleri_atama','hedef'), ('oda','baskan'), ('partiler','gb'), ('hukumetler','basbakan')
    ) t(tablo, sutun)
  loop
    if to_regclass('oyun.' || r.tablo) is not null then
      execute format('drop trigger if exists unvan_kuyruk_trg on oyun.%I', r.tablo);
      execute format('create trigger unvan_kuyruk_trg after insert or update or delete on oyun.%I
                      for each row execute function oyun.unvan_kuyruga_yaz(%L)', r.tablo, r.sutun);
    end if;
  end loop;
end $$;

-- Partiden ayrılan/partisi değişenin GBY, sözcü, il başkanı unvanı düşer → yalnız parti değişince.
drop trigger if exists unvan_kuyruk_parti_trg on oyun.profiller;
create trigger unvan_kuyruk_parti_trg after update of parti_id on oyun.profiller
  for each row when (old.parti_id is distinct from new.parti_id)
  execute function oyun.unvan_kuyruga_yaz('id');

-- Kuyruğu işle: yalnız kuyruktaki kişiler (en çok 2000/dk). Kuyruk boşsa anında çıkar.
create or replace function oyun.unvan_kuyruk_isle()
returns integer language plpgsql set search_path to '' as $function$
declare n integer := 0;
begin
  if not exists (select 1 from oyun.unvan_kuyruk) then return 0; end if;
  if not pg_try_advisory_xact_lock(hashtext('oyun.unvan_kuyruk_isle')) then return 0; end if;
  with al as (
    delete from oyun.unvan_kuyruk q
     where q.user_id in (select user_id from oyun.unvan_kuyruk order by zaman limit 2000)
    returning q.user_id
  ), yeni as materialized (
    select a.user_id id, oyun.unvan_hesap(a.user_id) unvan from al a
  ), sil as (
    delete from oyun.unvan_onbellek c using yeni y
     where c.user_id = y.id and y.unvan is null
  ), ekle as (
    insert into oyun.unvan_onbellek (user_id, unvan)
    select y.id, y.unvan from yeni y where y.unvan is not null
    on conflict (user_id) do update set unvan = excluded.unvan
     where oyun.unvan_onbellek.unvan is distinct from excluded.unvan
  )
  select count(*) into n from yeni;
  return n;
end $function$;

select cron.unschedule('unvan-kuyruk') where exists (select 1 from cron.job where jobname = 'unvan-kuyruk');
select cron.schedule('unvan-kuyruk', '* * * * *', 'select oyun.unvan_kuyruk_isle()');
