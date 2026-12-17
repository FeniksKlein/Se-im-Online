-- 2026.12.17-8 · GENEL ANKET (Ercan: "herkesin 1 defa oy kullanabileceği anket, Gündem'de en üstte, açılışta ankete yönlensin")
-- Yönetimin açtığı, bütün oyunculara açık, kişi başı tek oy (değiştirilemez) anket.
--  • oyun.genel_anket / oyun.genel_anket_oy: yeni tablolar; mevcut oyuncu verisine dokunulmaz.
--  • public.genel_anket_durum(): Gündem kartı ve açılış penceresi için tek çağrı. Açılıştan 12 saat önce "yakında",
--    kapanıştan 24 saat sonrasına kadar sonuç gösterilir. Oy dağılımı yalnız oy veren, yönetici ya da anket kapanınca görünür.
--  • public.genel_anket_oyla(anket, şık): oturum + yasak/bakım denetimi oyun.profilim() ile; ikinci oy reddedilir.
--  • oyun.genel_anket_tick(): zamanlayıcı (1 dk) — açılışta aktif oyunculara bildirim + sistem duyurusu,
--    kapanışta sonuç bildirimi + ajans haberi. Her biri bir kez (bayrak).

create table if not exists oyun.genel_anket (
  id bigserial primary key,
  baslik text not null,
  soru text not null,
  aciklama text,
  secenekler jsonb not null,
  acilis timestamptz not null,
  kapanis timestamptz not null,
  olusturan uuid,
  olusturma timestamptz not null default now(),
  acilis_bildirildi boolean not null default false,
  sonuc_bildirildi boolean not null default false,
  iptal boolean not null default false,
  check (kapanis > acilis),
  check (jsonb_typeof(secenekler) = 'array' and jsonb_array_length(secenekler) between 2 and 6)
);
create index if not exists genel_anket_zaman on oyun.genel_anket (kapanis, acilis);

create table if not exists oyun.genel_anket_oy (
  anket_id bigint not null references oyun.genel_anket(id),
  user_id uuid not null,
  secim smallint not null,
  zaman timestamptz not null default now(),
  primary key (anket_id, user_id)
);
create index if not exists genel_anket_oy_secim on oyun.genel_anket_oy (anket_id, secim);
alter table oyun.genel_anket enable row level security;
alter table oyun.genel_anket_oy enable row level security;

-- Gösterilecek anket: açık olan; yoksa 12 saat içinde açılacak olan; yoksa son 24 saatte kapanan.
create or replace function oyun.genel_anket_gecerli()
 returns oyun.genel_anket language sql stable security definer set search_path to ''
as $f$
  select a.* from oyun.genel_anket a
   where not a.iptal
     and a.acilis - interval '12 hours' <= oyun.simdi()
     and a.kapanis + interval '24 hours' > oyun.simdi()
   order by (a.acilis <= oyun.simdi() and a.kapanis > oyun.simdi()) desc,
            (a.acilis > oyun.simdi()) desc, a.kapanis desc
   limit 1
$f$;

create or replace function public.genel_anket_durum()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); a oyun.genel_anket; oyum smallint; yon boolean := false;
  durum text; toplam int; dag jsonb;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  a := oyun.genel_anket_gecerli();
  if a.id is null then return jsonb_build_object('var', false, 'simdi', t); end if;
  select o.secim into oyum from oyun.genel_anket_oy o where o.anket_id = a.id and o.user_id = u;
  select coalesce(p.yonetici, false) into yon from oyun.profiller p where p.id = u;
  durum := case when t < a.acilis then 'yakinda' when t < a.kapanis then 'acik' else 'kapandi' end;
  select count(*) into toplam from oyun.genel_anket_oy o where o.anket_id = a.id;
  if oyum is not null or durum = 'kapandi' or yon then
    select coalesce(jsonb_agg(coalesce(x.n, 0) order by g.i), '[]'::jsonb) into dag
      from generate_series(0, jsonb_array_length(a.secenekler) - 1) g(i)
      left join (select o.secim, count(*) n from oyun.genel_anket_oy o where o.anket_id = a.id group by o.secim) x on x.secim = g.i;
  end if;
  return jsonb_build_object('var', true, 'id', a.id, 'baslik', a.baslik, 'soru', a.soru, 'aciklama', a.aciklama,
    'secenekler', a.secenekler, 'acilis', a.acilis, 'kapanis', a.kapanis, 'simdi', t, 'durum', durum,
    'oyum', oyum, 'toplam', toplam, 'dagilim', dag);
end $f$;

create or replace function public.genel_anket_oyla(p_anket bigint, p_secim integer)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.genel_anket;
begin
  select * into a from oyun.genel_anket where id = p_anket;
  if a.id is null or a.iptal then raise exception 'Anket bulunamadı.'; end if;
  if t < a.acilis then raise exception 'Anket henüz açılmadı. % saatinde açılacak.', to_char(a.acilis at time zone 'Europe/Istanbul', 'HH24:MI'); end if;
  if t >= a.kapanis then raise exception 'Anket kapandı.'; end if;
  if p_secim is null or p_secim < 0 or p_secim >= jsonb_array_length(a.secenekler) then raise exception 'Geçersiz seçenek.'; end if;
  insert into oyun.genel_anket_oy(anket_id, user_id, secim, zaman) values (a.id, p.id, p_secim, t)
    on conflict (anket_id, user_id) do nothing;
  if not found then raise exception 'Bu ankette oyunu zaten kullandın.'; end if;
  return public.genel_anket_durum();
end $f$;

create or replace function oyun.genel_anket_tick()
 returns void language plpgsql security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); a oyun.genel_anket; toplam int; satir text; enn int; i int;
begin
  -- Açılış: aktif (son 7 gün) oyunculara bildirim + sistem duyurusu.
  for a in select * from oyun.genel_anket where not iptal and not acilis_bildirildi and acilis <= t and kapanis > t order by id for update skip locked loop
    insert into oyun.bildirimler(user_id, zaman, metin)
      select p.id, t, format('🗳️ %s — Anket açıldı: "%s" Oyunu Gündem''in en üstünden kullan. Herkesin 1 oy hakkı var, oy değiştirilemez. Anket %s saatinde kapanıyor.',
                             a.baslik, a.soru, to_char(a.kapanis at time zone 'Europe/Istanbul', 'HH24:MI'))
        from oyun.profiller p where not p.yasakli and p.son_gorulme > t - interval '7 days';
    begin
    insert into oyun.yayinlar(tur, gonderen, metin, zaman, unvan)
      values ('sistem', coalesce(a.olusturan, (select p.id from oyun.profiller p where p.yonetici order by p.olusturma limit 1)), format(E'🗳️ %s\n\n%sSoru: %s\n\nOyunu Gündem''in en üstündeki anket kartından kullan. Herkesin 1 oy hakkı var. Anket %s saatinde kapanacak.',
              a.baslik, coalesce(a.aciklama || E'\n\n', ''), a.soru, to_char(a.kapanis at time zone 'Europe/Istanbul', 'HH24:MI')), t, 'Oyun Yönetimi');
    exception when others then null;
    end;
    update oyun.genel_anket set acilis_bildirildi = true where id = a.id;
  end loop;
  -- Kapanış: sonuç bildirimi + ajans haberi.
  for a in select * from oyun.genel_anket where not iptal and not sonuc_bildirildi and kapanis <= t order by id for update skip locked loop
    select count(*) into toplam from oyun.genel_anket_oy where anket_id = a.id;
    satir := '';
    for i in 0 .. jsonb_array_length(a.secenekler) - 1 loop
      select count(*) into enn from oyun.genel_anket_oy where anket_id = a.id and secim = i;
      satir := satir || case when i > 0 then ' · ' else '' end || (a.secenekler ->> i) || ' %' ||
               replace(to_char(case when toplam > 0 then enn * 100.0 / toplam else 0 end, 'FM990.0'), '.', ',') || ' (' || enn || ' oy)';
    end loop;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select o.user_id, t, format('🗳️ Anket sonuçlandı: "%s" — %s. Toplam %s oy. Katıldığın için teşekkürler!', a.soru, satir, toplam)
        from oyun.genel_anket_oy o where o.anket_id = a.id;
    begin
      perform oyun.olay('siyaset', format('ANKET SONUCU · "%s" — %s. Toplam %s oyuncu oy kullandı.', a.soru, satir, toplam), null::smallint, null::bigint, t);
    exception when others then null;
    end;
    update oyun.genel_anket set sonuc_bildirildi = true where id = a.id;
  end loop;
end $f$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('genel_anket', 'select oyun.genel_anket_tick()', 1, 0, 9, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = 1, aktif = true;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('genel_anket_gecerli', 'genel_anket_tick'))
        or (n.nspname = 'public' and p.proname in ('genel_anket_durum', 'genel_anket_oyla')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
end $yetki$;
