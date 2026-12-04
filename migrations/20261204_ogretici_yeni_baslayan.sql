-- =====================================================================
--  04.12.2026 · 2026.12.04-7  "OYUNU ÖĞREN" YALNIZ YENİ BAŞLAYANLARA
--  İstek (Ercan): "Burası çok karışık olmuş ve bu herkese değil yeni başlayanlara gelsin."
--  · Önceki kapsam "hesabın ilk 30 günü"ydü; oyun 22.11'de açıldığı için bu, bütün oyunculara kart gösteriyordu.
--  · Yeni kapsam (ikisi birden): hesap en çok `gun` günlük (7) VE kıdemi, öğretici ödül kıdemi düşüldükten sonra,
--    `kidem_sinir`ın (10 = Vatandaş eşiği) altında. Vatandaş olan oyuncu artık "yeni başlayan" sayılmaz.
--  · Ayar tek seferlik 30 → 7 gün çekilir (işaret: yeni_baslayan_v1); yönetimin sonradan seçtiği değer bir daha ezilmez.
--  · Yük: tek satırlık cüzdan + en çok 4 satırlık ödül okuması; kapsam dışındaki oyuncuda görev tabloları hiç taranmaz.
-- =====================================================================

alter table oyun.ogretici_ayar add column if not exists kidem_sinir numeric not null default 10;
alter table oyun.ogretici_ayar add column if not exists yeni_baslayan_v1 boolean not null default false;
update oyun.ogretici_ayar set gun = 7, yeni_baslayan_v1 = true where id and not yeni_baslayan_v1;

create or replace function oyun.ogretici_kapsamda(p oyun.profiller, a oyun.ogretici_ayar, t timestamptz)
returns boolean
language sql stable security definer
set search_path to ''
as $function$
  select p.id is not null and coalesce(a.aktif, false)
    and p.olusturma > t - make_interval(days => a.gun)
    and coalesce((select c.kidem from oyun.cuzdan c where c.user_id = p.id), 0)
        - coalesce((select sum(o.kidem) from oyun.ogretici_odul o where o.user_id = p.id), 0)
        < coalesce(a.kidem_sinir, 10)
$function$;
revoke all on function oyun.ogretici_kapsamda(oyun.profiller, oyun.ogretici_ayar, timestamptz) from public, anon, authenticated;

create or replace function public.ogretici_durum()
returns jsonb
language plpgsql security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.ogretici_ayar; d jsonb; alinan smallint[]; bolumler jsonb;
begin
  select * into a from oyun.ogretici_ayar where id;
  if not oyun.ogretici_kapsamda(p, a, t) then
    return jsonb_build_object('aktif', false);
  end if;
  select coalesce(array_agg(o.bolum), '{}') into alinan from oyun.ogretici_odul o where o.user_id = p.id;
  if (select count(distinct k.bolum) from oyun.ogretici_katalog() k) <= coalesce(array_length(alinan, 1), 0) then
    return jsonb_build_object('aktif', false, 'bitti', true);
  end if;
  d := oyun.ogretici_tamam(p);
  select jsonb_agg(jsonb_build_object('no', b.bolum, 'ad', oyun.ogretici_bolum_adi(b.bolum),
      'odul_alindi', b.bolum = any(alinan),
      'hazir', not (b.bolum = any(alinan)) and not exists (select 1 from oyun.ogretici_katalog() k where k.bolum = b.bolum and k.zorunlu and not (d->>k.kod)::boolean),
      'gorevler', (select jsonb_agg(jsonb_build_object('kod', k.kod, 'ad', k.ad, 'nerede', k.nerede, 'tur', k.tur, 'zorunlu', k.zorunlu, 'tamam', (d->>k.kod)::boolean) order by k.sira)
                   from oyun.ogretici_katalog() k where k.bolum = b.bolum)) order by b.bolum)
    into bolumler
    from (select distinct k.bolum from oyun.ogretici_katalog() k) b;
  return jsonb_build_object('aktif', true, 'bolumler', bolumler, 'odul_tl', a.odul_tl, 'odul_kidem', a.odul_kidem,
    'bitis', p.olusturma + make_interval(days => a.gun), 'gizli', coalesce(p.rehber, '{}'::jsonb) ? 'gorev_gizle');
end $function$;

create or replace function public.ogretici_odul_al(p_bolum integer)
returns jsonb
language plpgsql security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.ogretici_ayar; d jsonb; k numeric := 0;
begin
  select * into a from oyun.ogretici_ayar where id;
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if not coalesce(a.aktif, false) then raise exception 'Öğretici görevler şu an kapalı.'; end if;
  if not oyun.ogretici_kapsamda(p, a, t) then raise exception 'Öğretici görevler yalnız yeni başlayan oyunculara açık (ilk % gün, Vatandaş olmadan önce).', a.gun; end if;
  if p.yasakli then raise exception 'Hesabın kısıtlı.'; end if;
  if not exists (select 1 from oyun.ogretici_katalog() c where c.bolum = p_bolum) then raise exception 'Böyle bir bölüm yok.'; end if;
  d := oyun.ogretici_tamam(p);
  if exists (select 1 from oyun.ogretici_katalog() c where c.bolum = p_bolum and c.zorunlu and not (d->>c.kod)::boolean) then
    raise exception 'Önce bu bölümün görevlerini tamamla (isteğe bağlı olanlar hariç).'; end if;
  insert into oyun.ogretici_odul (user_id, bolum, zaman, tutar, kidem) values (p.id, p_bolum, t, a.odul_tl, a.odul_kidem) on conflict do nothing;
  if not found then raise exception 'Bu bölümün ödülünü zaten aldın.'; end if;
  if a.odul_tl > 0 then
    perform oyun.para_islem(p.id, a.odul_tl, 'ogretici_odul', format('Öğretici görevler · %s. bölüm: %s', p_bolum, oyun.ogretici_bolum_adi(p_bolum::smallint)), t);
  end if;
  if a.odul_kidem > 0 then
    perform oyun.cuzdanim(p.id);
    update oyun.cuzdan set kidem = kidem + a.odul_kidem where user_id = p.id;
    k := a.odul_kidem;
  end if;
  return jsonb_build_object('tamam', true, 'odul_tl', a.odul_tl, 'kidem', k, 'para', (select c.para from oyun.cuzdan c where c.user_id = p.id));
end $function$;

revoke all on function public.ogretici_durum() from public, anon;
revoke all on function public.ogretici_odul_al(integer) from public, anon;
grant execute on function public.ogretici_durum() to authenticated;
grant execute on function public.ogretici_odul_al(integer) to authenticated;
