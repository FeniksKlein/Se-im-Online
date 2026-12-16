-- 2026-12-17 (Ercan): Vali, atandığı ile kendiliğinden taşınır.
-- * Atama (vali_ata, teklif kabulü, Valiler Kararnamesi) yürürlüğe girdiği an ikameti o il olur; ücret yok, taşınma beklemesi işlemez.
-- * Görevdeki vali başka ile taşınamaz (atandığı ilde ikamet eder). Görev bitince eski kurallarla dilediği yere taşınır.
-- * Eski ikamet `oyun.vali_ikamet_kayit` tablosunda saklanır (geri dönüş ve kayıt için).
-- * İl kahvesinde vali zaten "<İl> Valisi" unvanıyla görünür (unvan_hesap). Taşınınca o ilin kahvesi kendi il kahvesi olur.

create table if not exists oyun.vali_ikamet_kayit (
  id bigserial primary key,
  user_id uuid not null references oyun.profiller(id),
  eski_il smallint,
  yeni_il smallint not null,
  atama_id bigint,
  zaman timestamptz not null default now()
);
alter table oyun.vali_ikamet_kayit enable row level security;
revoke all on oyun.vali_ikamet_kayit from public, anon, authenticated;
create index if not exists vali_ikamet_kayit_user_idx on oyun.vali_ikamet_kayit(user_id, zaman desc);

create or replace function oyun.vali_ikamet_tasi(u uuid, p_il smallint, p_atama bigint)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare eski smallint; t timestamptz := oyun.simdi();
begin
  select il_id into eski from oyun.profiller where id = u for update;
  if eski is null or eski = p_il then return; end if;
  update oyun.parti_teskilat_gorev set aktif = false where user_id = u and aktif and il_id <> p_il;
  update oyun.profiller set il_id = p_il, il_at = t where id = u;
  insert into oyun.vali_ikamet_kayit(user_id, eski_il, yeni_il, atama_id, zaman) values (u, eski, p_il, p_atama, t);
  perform oyun.bildir(u, format('Valilik görevin gereği ikametin %s iline taşındı (ücretsiz). %s Kahvesi artık senin il sohbetin; orada valilik unvanınla yazarsın.',
    (select ad from oyun.iller where id = p_il), (select ad from oyun.iller where id = p_il)), t);
end $function$;
revoke all on function oyun.vali_ikamet_tasi(uuid, smallint, bigint) from public, anon, authenticated;

create or replace function oyun.vali_ikamet_tg()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
begin
  if new.tur = 'vali' and new.durum = 'aktif' and (new.bitis is null or new.bitis > oyun.simdi())
     and (tg_op = 'INSERT' or old.durum is distinct from new.durum or old.il_id is distinct from new.il_id) then
    begin
      perform oyun.vali_ikamet_tasi(new.hedef, new.il_id::smallint, new.id);
    exception when others then
      raise warning 'vali_ikamet_tg: % (%)', sqlerrm, new.id;  -- taşınma hatası atamayı durdurmaz
    end;
  end if;
  return new;
end $function$;
revoke all on function oyun.vali_ikamet_tg() from public, anon, authenticated;

drop trigger if exists vali_ikamet_tg on oyun.icisleri_atama;
create trigger vali_ikamet_tg after insert or update of durum, il_id on oyun.icisleri_atama
  for each row execute function oyun.vali_ikamet_tg();

-- Görevdeki vali başka ile taşınamaz
do $do$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.il_tasinma_engeli(oyun.profiller,smallint,timestamptz)'::regprocedure);
  if position('vali_il(p.id)' in d) = 0 then
    y := replace(d, E'  if p.il_id = p_il then return ''Zaten bu ildesin.''; end if;\n',
      E'  if p.il_id = p_il then return ''Zaten bu ildesin.''; end if;\n  -- 17.12.2026: vali atandığı ilde ikamet eder\n  if oyun.vali_il(p.id) is not null and oyun.vali_il(p.id) <> p_il then\n    return format(''Görevdeki vali atandığı ilde (%s) ikamet eder; valilik bitince taşınabilirsin.'', (select ad from oyun.iller where id = oyun.vali_il(p.id)));\n  end if;\n');
    if y = d then raise exception 'il_tasinma_engeli: satır bulunamadı'; end if;
    execute y;
  end if;
end $do$;

-- Mevcut valiler: bir kez, atandıkları ile taşınır (canlıda 17.12.2026, 46 vali)
do $do$
declare r record;
begin
  for r in select a.id, a.hedef, a.il_id from oyun.icisleri_atama a join oyun.profiller p on p.id = a.hedef
            where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null and p.il_id <> a.il_id loop
    perform oyun.vali_ikamet_tasi(r.hedef, r.il_id::smallint, r.id);
  end loop;
end $do$;
