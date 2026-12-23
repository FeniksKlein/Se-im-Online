-- 23.12.2026 · SİYASİ PUSULA: milliyetçilik ile muhafazakârlık ayrı ölçülür (partilerin şikâyeti: Jön Parti "Muhafazakâr merkez" çizgisinde çıkıyordu).
--  • Eskiden 3 toplum sorusu tek eksendeydi; "Önce millî çıkar" diyen oyuncu gelenekçi sayılıyor, milliyetçi partiler muhafazakâr çizgide çıkıyordu.
--  • Artık üç ölçü var: ekonomi, gelenek (özgürlükçü … gelenekçi), millet (yerel/iş birliği … millî/merkezî). Sorular aynı.
--  • Parti yeri HER açılışta partinin o anki ideolojisinden (oyun.parti_kimlik.ideolojiler) hesaplanır; hiçbir yerde kopyası tutulmaz.
--  • Sonuç, kayıtlı cevaplardan yeniden hesaplanır: eski çözenler de yeniden çözmeden doğru sonucu görür. Oyuncu verisi değişmez.

alter table oyun.pusula_ideoloji add column if not exists gelenek numeric not null default 0;
alter table oyun.pusula_ideoloji add column if not exists millet numeric not null default 0;

insert into oyun.pusula_ideoloji (kod, eko, toplum, gelenek, millet) values
  ('sosyalist', -2, -1, -1, -1), ('sosyal_demokrat', -1.5, -1, -1, 0), ('demokratik_sol', -1.5, 0, -0.5, 0.5),
  ('yesil_siyaset', -1, -2, -1.5, -2), ('merkez_sol', -1, -1, -0.75, 0), ('populist', -1, 1, 0.5, 1),
  ('kemalist', -1, 1, -0.75, 1.5), ('karma', 0, 0, 0, 0), ('turk_milliyetcisi', 0, 2, 0.25, 2), ('milliyetci', 0, 2, 0.5, 2),
  ('islamci', 0, 2, 1.5, 0.5), ('merkez_sag', 1, 1, 0.5, 0.5), ('muhafazakar', 1, 2, 1.5, 0.5), ('liberal', 2, -2, -1.5, -1)
on conflict (kod) do update set eko = excluded.eko, toplum = excluded.toplum, gelenek = excluded.gelenek, millet = excluded.millet;

-- Cevaplardan (0/1/2) oyuncunun yeri ve çizgisi. Soru sırası: 1-2 ekonomi, 3 yerel/merkez, 4 özgürlük/gelenek, 5 dış politika.
create or replace function oyun.pusula_konum(c smallint[])
 returns jsonb language sql immutable set search_path to ''
as $f$
  with q as (select c[1] + c[2] - 2 e, c[3] - 1 y, c[4] - 1 g, c[5] - 1 d),
  z as (select q.*, sign(e)::int + 2 i, case
      when d = 1 and y >= 0 and g = 1 then 'mm'
      when d = 1 and y >= 0 then 'milli'
      when g = 1 then 'muh'
      when g = -1 or y + d < 0 then 'ozg'
      else 'orta' end tur from q)
  select jsonb_build_object('eko', e, 'toplum', 2 * g + y, 'gelenek', g * 1.5,
           'millet', case when d = 1 and y >= 0 then 2 when d = 1 then 1 else y * 0.5 + d * 1.5 end)
    || case tur
      when 'mm' then jsonb_build_object('kod', 'milliyetci_muhafazakar', 'ad', 'Milliyetçi muhafazakâr', 'aciklama', 'Millî çıkarı ve gelenekleri birlikte savunuyorsun.')
      when 'milli' then case i
        when 1 then jsonb_build_object('kod', 'ulusalci_sol', 'ad', 'Ulusalcı sol', 'aciklama', 'Güçlü devlet ve millî ekonomi senin önceliğin.')
        when 2 then jsonb_build_object('kod', 'milliyetci_merkez', 'ad', 'Milliyetçi merkez', 'aciklama', 'Ekonomide dengeli, millî çıkarda netsin.')
        else jsonb_build_object('kod', 'milliyetci_sag', 'ad', 'Milliyetçi sağ', 'aciklama', 'Serbest ekonomi ile millî çıkarı birlikte savunuyorsun.') end
      when 'muh' then case i
        when 1 then jsonb_build_object('kod', 'muhafazakar_halkci', 'ad', 'Muhafazakâr halkçı', 'aciklama', 'Geleneklerine bağlı, sosyal devletten yanasın.')
        when 2 then jsonb_build_object('kod', 'muhafazakar_merkez', 'ad', 'Muhafazakâr merkez', 'aciklama', 'Ekonomide dengeli, değerlerde gelenekçisin.')
        else jsonb_build_object('kod', 'muhafazakar_sag', 'ad', 'Muhafazakâr sağ', 'aciklama', 'Serbest ekonomi ile gelenek ve düzeni birlikte savunuyorsun.') end
      when 'ozg' then case i
        when 1 then jsonb_build_object('kod', 'ozgurlukcu_sol', 'ad', 'Özgürlükçü sol', 'aciklama', 'Emekten ve özgürlüklerden yana bir çizgin var.')
        when 2 then jsonb_build_object('kod', 'ozgurlukcu_merkez', 'ad', 'Özgürlükçü merkez', 'aciklama', 'Ekonomide dengeli, özgürlüklerde netsin.')
        else jsonb_build_object('kod', 'liberal', 'ad', 'Liberal', 'aciklama', 'Serbest piyasa ve bireysel özgürlük diyorsun.') end
      else case i
        when 1 then jsonb_build_object('kod', 'sosyal_demokrat', 'ad', 'Sosyal demokrat', 'aciklama', 'Sosyal devleti savunan dengeli bir çizgidesin.')
        when 2 then jsonb_build_object('kod', 'merkez', 'ad', 'Merkez', 'aciklama', 'Uçlardan uzak, uzlaşmacı bir çizgidesin.')
        else jsonb_build_object('kod', 'merkez_sag', 'ad', 'Merkez sağ', 'aciklama', 'Piyasadan yana, ılımlı bir çizgidesin.') end
      end
    from z
$f$;

-- En yakın partiler: partinin O ANKİ ideolojilerinin ortalama yeri. Üye sayısı etkilemez; eşitlikte sıra oyuncuya göre karışır.
create or replace function oyun.pusula_yakin(k jsonb, u uuid, p_limit integer default 3)
 returns jsonb language sql stable security definer set search_path to ''
as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ad', x.ad, 'kisa', x.kisa, 'renk', x.renk, 'amblem', x.amblem, 'uyum', x.uyum)
                            order by x.uzak, x.karma), '[]'::jsonb)
  from (
    select pt.id, pt.ad, pt.kisa, pt.renk, pt.amblem, md5(u::text || pt.id::text) karma, o.uzak,
           greatest(0, least(100, round(100 * (1 - o.uzak / 6.0))))::int uyum
      from oyun.partiler pt
      join lateral (select avg(i.eko) e, avg(i.gelenek) g, avg(i.millet) m
                      from oyun.parti_kimlik pk join oyun.pusula_ideoloji i on i.kod = any (pk.ideolojiler)
                     where pk.parti_id = pt.id) n on n.e is not null
      cross join lateral (select round(sqrt(0.6 * power((k ->> 'eko')::numeric - n.e, 2) + power((k ->> 'gelenek')::numeric - n.g, 2)
                                 + power((k ->> 'millet')::numeric - n.m, 2)), 6) uzak) o
     where not coalesce(pt.kapali, false)
     order by o.uzak, karma
     limit greatest(1, least(coalesce(p_limit, 3), 10))) x
$f$;

create or replace function public.pusula_durum()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); p oyun.profiller; s oyun.pusula; k jsonb; sonuc jsonb;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  select * into p from oyun.profiller where id = u;
  if p.id is null then return jsonb_build_object('var', false); end if;
  select * into s from oyun.pusula where user_id = u;
  if s.zaman is not null then
    k := oyun.pusula_konum(s.cevaplar);
    sonuc := k || jsonb_build_object('zaman', s.zaman, 'partiler', oyun.pusula_yakin(k, u, 3));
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
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); n int := jsonb_array_length(oyun.pusula_sorular()); i int; k jsonb;
begin
  if p_cevaplar is null or array_ndims(p_cevaplar) is distinct from 1 or cardinality(p_cevaplar) <> n then raise exception 'Bütün soruları cevapla.'; end if;
  for i in 1 .. n loop
    if p_cevaplar[i] is null or p_cevaplar[i] < 0 or p_cevaplar[i] > 2 then raise exception 'Geçersiz cevap.'; end if;
  end loop;
  k := oyun.pusula_konum(p_cevaplar::smallint[]);
  insert into oyun.pusula (user_id, cevaplar, eko, toplum, cizgi, zaman)
  values (p.id, p_cevaplar::smallint[], (k ->> 'eko')::smallint, (k ->> 'toplum')::smallint, k ->> 'kod', t)
  on conflict (user_id) do update set cevaplar = excluded.cevaplar, eko = excluded.eko, toplum = excluded.toplum, cizgi = excluded.cizgi, zaman = excluded.zaman;
  return public.pusula_durum();
end $f$;

revoke all on function oyun.pusula_konum(smallint[]), oyun.pusula_yakin(jsonb, uuid, integer) from public, anon, authenticated;

