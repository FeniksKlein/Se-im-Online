-- 2026.12.22-10 · SİYASİ PUSULA (Ercan: "1 ve 8'i örnekle" › "Yayına al bunları")
-- Yeni oyuncu kayıttan sonra 5 kısa soruya tek dokunuşla cevap verir; "çizgin şu, sana en yakın 3 parti bunlar" kartı çıkar.
--  • Parti ZORUNLU DEĞİL (02.12.2026 kuralı): kart yalnız yol gösterir, oyuncu bağımsız kalabilir.
--  • Yeni oyuncuya bir kez kendiliğinden açılır (hesap ilk 7 gün, çözmemiş ve "sonra" dememiş); herkes Profilim'den istediği zaman çözer / yeniden çözer.
--  • Sorular ve puanlama SUNUCUDA: metin ya da soru değişikliği uygulama güncellemesi gerektirmez.
--  • Parti yakınlığı partinin seçtiği ideolojilerden (oyun.parti_kimlik.ideolojiler) hesaplanır; üye sayısı sırayı etkilemez.
--  • Yeni tablo oyun.pusula; mevcut oyuncu verisine dokunulmaz. Para, kıdem, oy etkisi YOK.

create table if not exists oyun.pusula (
  user_id uuid primary key references oyun.profiller(id) on delete cascade,
  cevaplar smallint[],
  eko smallint,
  toplum smallint,
  cizgi text,
  zaman timestamptz,
  gecti timestamptz,
  olusturma timestamptz not null default now()
);
alter table oyun.pusula enable row level security;

-- İdeolojinin pusuladaki yeri. eko: -2 devletçi … +2 piyasacı · toplum: -2 özgürlükçü … +2 gelenekçi/milliyetçi.
create table if not exists oyun.pusula_ideoloji (
  kod text primary key,
  eko numeric not null,
  toplum numeric not null
);
alter table oyun.pusula_ideoloji enable row level security;
revoke all on oyun.pusula, oyun.pusula_ideoloji from public, anon, authenticated;

insert into oyun.pusula_ideoloji (kod, eko, toplum) values
  ('merkez_sag', 1, 1), ('merkez_sol', -1, -1), ('sosyal_demokrat', -1.5, -1), ('muhafazakar', 1, 2), ('liberal', 2, -2),
  ('milliyetci', 0, 2), ('turk_milliyetcisi', 0, 2), ('sosyalist', -2, -1), ('kemalist', -1, 1), ('islamci', 0.5, 2),
  ('demokratik_sol', -1.5, 0), ('yesil_siyaset', -1, -2), ('populist', -1, 1), ('karma', 0, 0)
on conflict (kod) do update set eko = excluded.eko, toplum = excluded.toplum;

-- Sorular: eksen 'e' (ekonomi) ya da 't' (toplum); şıklar sırayla -1, 0, +1 puan.
create or replace function oyun.pusula_sorular()
 returns jsonb language sql immutable set search_path to ''
as $f$
  select jsonb_build_array(
    jsonb_build_object('eksen', 'e', 'soru', 'Asgari ücreti kim belirlemeli?',
      'siklar', jsonb_build_array('Devlet yüksek tutmalı', 'İşçi ve işveren masada anlaşmalı', 'Piyasa belirlemeli')),
    jsonb_build_object('eksen', 'e', 'soru', 'Zarar eden kamu fabrikası ne olmalı?',
      'siklar', jsonb_build_array('Devlette kalsın, işler korunsun', 'Özel sektörle ortaklık kurulsun', 'Özelleştirilsin')),
    jsonb_build_object('eksen', 't', 'soru', 'Belediyelerin yetkisi nasıl olmalı?',
      'siklar', jsonb_build_array('Daha çok yetki yerele verilsin', 'Şimdiki denge iyi', 'Güçlü merkez şart')),
    jsonb_build_object('eksen', 't', 'soru', 'Senin için hangisi önce gelir?',
      'siklar', jsonb_build_array('Bireysel özgürlükler', 'İkisi dengede olmalı', 'Gelenek ve toplumsal düzen')),
    jsonb_build_object('eksen', 't', 'soru', 'Dış politikada öncelik ne olmalı?',
      'siklar', jsonb_build_array('Uluslararası iş birliği', 'Dengeli siyaset', 'Önce millî çıkar')))
$f$;

create or replace function oyun.pusula_cizgi(p_eko integer, p_toplum integer)
 returns jsonb language sql immutable set search_path to ''
as $f$
  select case sign(p_eko)::int * 10 + sign(p_toplum)::int
    when -11 then jsonb_build_object('kod', 'ozgurlukcu_sol', 'ad', 'Özgürlükçü sol', 'aciklama', 'Emekten ve özgürlüklerden yana bir çizgin var.')
    when -9  then jsonb_build_object('kod', 'ulusalci_sol', 'ad', 'Ulusalcı sol', 'aciklama', 'Güçlü devlet ve millî ekonomi senin önceliğin.')
    when 9   then jsonb_build_object('kod', 'liberal', 'ad', 'Liberal', 'aciklama', 'Serbest piyasa ve bireysel özgürlük diyorsun.')
    when 11  then jsonb_build_object('kod', 'muhafazakar_sag', 'ad', 'Muhafazakâr sağ', 'aciklama', 'Serbest ekonomi ile gelenek ve düzeni birlikte savunuyorsun.')
    when -10 then jsonb_build_object('kod', 'sosyal_demokrat', 'ad', 'Sosyal demokrat', 'aciklama', 'Sosyal devleti savunan dengeli bir çizgidesin.')
    when 10  then jsonb_build_object('kod', 'merkez_sag', 'ad', 'Merkez sağ', 'aciklama', 'Piyasadan yana, ılımlı bir çizgidesin.')
    when -1  then jsonb_build_object('kod', 'ozgurlukcu_merkez', 'ad', 'Özgürlükçü merkez', 'aciklama', 'Ekonomide dengeli, özgürlüklerde netsin.')
    when 1   then jsonb_build_object('kod', 'muhafazakar_merkez', 'ad', 'Muhafazakâr merkez', 'aciklama', 'Ekonomide dengeli, değerlerde gelenekçisin.')
    else jsonb_build_object('kod', 'merkez', 'ad', 'Merkez', 'aciklama', 'Uçlardan uzak, uzlaşmacı bir çizgidesin.') end
$f$;

-- En yakın partiler. Oyuncunun yeri: eko -2…+2, toplum -3…+3 (2/3 ile -2…+2'ye çekilir). Eşitlikte sıra oyuncuya göre karışır (büyük parti öne geçmez).
create or replace function oyun.pusula_partiler(p_eko integer, p_toplum integer, u uuid, p_limit integer default 3)
 returns jsonb language sql stable security definer set search_path to ''
as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ad', x.ad, 'kisa', x.kisa, 'renk', x.renk, 'amblem', x.amblem, 'uyum', x.uyum)
                            order by x.uyum desc, x.karma), '[]'::jsonb)
  from (
    select pt.id, pt.ad, pt.kisa, pt.renk, pt.amblem, md5(u::text || pt.id::text) as karma,
           greatest(0, least(100, round(100 * (1 - sqrt(power(p_eko - k.eko, 2) + power(p_toplum * 2.0 / 3 - k.toplum, 2)) / sqrt(32.0)))))::int as uyum
      from oyun.partiler pt
      join lateral (select avg(i.eko) eko, avg(i.toplum) toplum
                      from oyun.parti_kimlik pk join oyun.pusula_ideoloji i on i.kod = any (pk.ideolojiler)
                     where pk.parti_id = pt.id) k on k.eko is not null
     where not coalesce(pt.kapali, false)
     order by uyum desc, karma
     limit greatest(1, least(coalesce(p_limit, 3), 10))) x
$f$;

create or replace function public.pusula_durum()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); p oyun.profiller; s oyun.pusula; sonuc jsonb;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  select * into p from oyun.profiller where id = u;
  if p.id is null then return jsonb_build_object('var', false); end if;
  select * into s from oyun.pusula where user_id = u;
  if s.zaman is not null then
    sonuc := oyun.pusula_cizgi(s.eko, s.toplum) || jsonb_build_object('eko', s.eko, 'toplum', s.toplum, 'zaman', s.zaman,
               'partiler', oyun.pusula_partiler(s.eko, s.toplum, u, 3));
  end if;
  return jsonb_build_object('var', true, 'cozdu', s.zaman is not null, 'sonuc', sonuc,
    -- Kendiliğinden açılış: yalnız yeni oyuncuya (ilk 7 gün), çözmediyse ve "sonra" demediyse.
    'goster', s.zaman is null and s.gecti is null and p.olusturma > t - interval '7 days',
    'partili', p.parti_id is not null,
    'sorular', oyun.pusula_sorular());
end $f$;

create or replace function public.pusula_kaydet(p_cevaplar integer[])
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s jsonb := oyun.pusula_sorular(); n int := jsonb_array_length(oyun.pusula_sorular());
  i int; v_eko int := 0; v_top int := 0; c jsonb;
begin
  if p_cevaplar is null or array_ndims(p_cevaplar) is distinct from 1 or cardinality(p_cevaplar) <> n then raise exception 'Bütün soruları cevapla.'; end if;
  for i in 1 .. n loop
    if p_cevaplar[i] is null or p_cevaplar[i] < 0 or p_cevaplar[i] > 2 then raise exception 'Geçersiz cevap.'; end if;
    if s -> (i - 1) ->> 'eksen' = 'e' then v_eko := v_eko + p_cevaplar[i] - 1; else v_top := v_top + p_cevaplar[i] - 1; end if;
  end loop;
  c := oyun.pusula_cizgi(v_eko, v_top);
  insert into oyun.pusula (user_id, cevaplar, eko, toplum, cizgi, zaman)
  values (p.id, p_cevaplar::smallint[], v_eko, v_top, c ->> 'kod', t)
  on conflict (user_id) do update set cevaplar = excluded.cevaplar, eko = excluded.eko, toplum = excluded.toplum, cizgi = excluded.cizgi, zaman = excluded.zaman;
  return public.pusula_durum();
end $f$;

-- "Sonra" / kapat: pencere bir daha kendiliğinden açılmaz (Profilim'den her zaman çözülebilir).
create or replace function public.pusula_gec()
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  insert into oyun.pusula (user_id, gecti) values (p.id, t)
  on conflict (user_id) do update set gecti = coalesce(oyun.pusula.gecti, excluded.gecti);
  return jsonb_build_object('tamam', true);
end $f$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('pusula_sorular', 'pusula_cizgi', 'pusula_partiler'))
        or (n.nspname = 'public' and p.proname in ('pusula_durum', 'pusula_kaydet', 'pusula_gec')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('pusula_durum', 'elle') on conflict (ad) do nothing;
  end if;
end $yetki$;
