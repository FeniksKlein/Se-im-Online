-- =====================================================================
--  09.12.2026  MASAK: YALNIZ RİSKLİ İŞLEM DOSYA OLUR (Ercan: "aşırı kapsamlı oldu, altından kalkılamıyor; gerçek MASAK gibi yalnız riskliler gelsin")
--  Ölçüm: 535 dosyanın 433'ü temiz. El koymaların neredeyse hepsi besleme/yedek hesap aktarımı. 08.12'de günde 57 dosya.
--  - Her işaret oyun.masak_onem ile 0-100 puanlanır. masak_puan_esik (40) ve üstü: görevli dosyası ('yeni'). Altı: 'izleme' kaydı
--    (karar beklemez, silinmez, sonraki işaretlerde puana katkı verir, süzgeçten görülür).
--  - Kişi başına tek açık dosya: yeni riskli işaret açık dosyaya eklenir (ana_id), ayrı dosya açılmaz.
--  - Ani servet artık kredi, kendi banka parası, mevduat, ihale blokesi iadesi, sermaye iadesi ve mağazadan alınan parayı gelir saymaz.
--  - Besleme hesap kuralı "aynı telefon modeli" (iz) ve kalabalık ortak IP'yi bağ saymaz: aynı cihaz, 4 kişiyi geçmeyen IP ya da davet bağı gerekir.
--  - Liste en riskliden başlar; kartta dosyanın kendi puanı ve nedenleri görünür (mağazadaki uygulama da gösterir).
-- =====================================================================
alter table oyun.guvenlik_ayar add column if not exists masak_puan_esik int not null default 40;
alter table oyun.masak add column if not exists puan int;
alter table oyun.masak add column if not exists puan_neden jsonb;
alter table oyun.masak add column if not exists ana_id bigint;
do $c$
declare k text;
begin
  select conname into k from pg_constraint where conrelid = 'oyun.masak'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%el_koyuldu%';
  if k is not null and not exists (select 1 from pg_constraint where conname = k and conrelid = 'oyun.masak'::regclass and pg_get_constraintdef(oid) like '%izleme%') then
    execute format('alter table oyun.masak drop constraint %I', k);
    alter table oyun.masak add constraint masak_durum_check check (durum in ('yeni','temiz','ihtar','el_koyuldu','izleme'));
  end if;
end $c$;

-- İki oyuncu arasında gerçek bir bağlantı var mı: 'cihaz', 'ip' (en çok 4 kişinin kullandığı bağlantı) ya da null
create or replace function oyun.masak_bag(a uuid, b uuid)
 returns text language sql stable security definer set search_path to ''
as $f$
  select case
    when a is null or b is null or a = b then null
    when exists (select 1 from oyun.oturumlar x join oyun.oturumlar y on y.cihaz = x.cihaz and y.user_id = b where x.user_id = a and coalesce(x.cihaz, '') <> '') then 'cihaz'
    when exists (select 1 from oyun.oturumlar x join oyun.oturumlar y on y.ip = x.ip and y.user_id = b where x.user_id = a and coalesce(x.ip, '') <> ''
                   and (select count(*) from (select distinct c.user_id from oyun.oturumlar c where c.ip = x.ip limit 5) z) <= 4) then 'ip' end
$f$;

create or replace function oyun.masak_onem(p_tur text, p_user uuid, p_karsi uuid, p_tutar numeric, t timestamptz, p_haric bigint default null)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare puan int; nd text[] := '{}'; e numeric; esik numeric; kat numeric; n int; bag text; a oyun.guvenlik_ayar;
begin
  if p_tur = 'elle' then return jsonb_build_object('puan', 100, 'nedenler', jsonb_build_array('görevli açtı')); end if;
  select * into a from oyun.guvenlik_ayar where id = 1;
  e := coalesce((select endeks from oyun.ulke where id = 1), 1);
  -- Türün tek başına ağırlığı: büyük ama olağan işlemler düşük, hileye özgü kalıplar yüksek
  puan := case p_tur when 'takipte_aktarim' then 50 when 'sirket_bosaltma' then 45 when 'muzayede_asiri' then 45 when 'davet_suistimal' then 40
    when 'devir_oncesi_bosaltma' then 35 when 'besleme_hesap' then 25 when 'para_toplama' then 25 when 'yeni_hesap_aktarim' then 25 when 'hesap_bosaltma' then 25
    when 'hizli_zenginlesme' then 25 when 'sik_aktarim' then 20 when 'cari_borc' then 20 when 'yuksek_maas' then 20 when 'buyuk_sponsorluk' then 20 when 'ihale_kayirma' then 20
    when 'buyuk_havale' then 15 when 'buyuk_devir' then 15 when 'tekrarlayan_ticaret' then 10 when 'buyuk_kar_payi' then 10 when 'parti_harcama' then 10
    when 'ani_servet' then 5 when 'kredi_sermaye' then 0 else 40 end;
  bag := oyun.masak_bag(p_user, p_karsi);
  if bag = 'cihaz' then puan := puan + 40; nd := array_append(nd, 'iki taraf aynı cihazı kullanmış'::text);
  elsif bag = 'ip' then puan := puan + 25; nd := array_append(nd, 'iki taraf aynı internet bağlantısını kullanmış'::text); end if;
  if p_karsi is not null then
    if exists (select 1 from oyun.davet d where (d.davet_eden = p_user and d.davet_edilen = p_karsi) or (d.davet_eden = p_karsi and d.davet_edilen = p_user)) then
      puan := puan + 10; nd := array_append(nd, 'aralarında davet bağı var'::text);
    end if;
    if exists (select 1 from oyun.profiller where id = p_karsi and yasakli) then puan := puan + 15; nd := array_append(nd, 'karşı hesap kapatılmış'::text); end if;
  end if;
  esik := e * case p_tur when 'ani_servet' then coalesce(a.masak_servet_esik, 1000000) when 'buyuk_devir' then coalesce(a.masak_devir_esik, 300000)
    when 'buyuk_kar_payi' then 500000 when 'cari_borc' then 250000 when 'yuksek_maas' then 50000 when 'parti_harcama' then coalesce(a.parti_masak_esik, 250000)
    when 'buyuk_sponsorluk' then 150000 else coalesce(a.masak_havale_esik, 150000) end;
  kat := coalesce(p_tutar, 0) / greatest(1, esik);
  if p_tur <> 'kredi_sermaye' then
    if kat >= 5 then puan := puan + 25; nd := array_append(nd, 'tutar sınırın 5 katından fazla'::text);
    elsif kat >= 2.5 then puan := puan + 10; nd := array_append(nd, 'tutar sınırın 2,5 katından fazla'::text); end if;
  end if;
  if exists (select 1 from oyun.profiller where id in (p_user, p_karsi) and olusturma > t - interval '7 days') then
    puan := puan + 5; nd := array_append(nd, 'taraflardan birinin hesabı 7 günden yeni'::text);
  end if;
  if exists (select 1 from oyun.masak m where m.user_id in (p_user, p_karsi) and m.durum = 'el_koyuldu' and m.karar_zaman between t - interval '30 days' and t and m.id is distinct from p_haric) then
    puan := puan + 20; nd := array_append(nd, 'taraflardan birinde son 30 günde el koyma kararı var'::text);
  elsif exists (select 1 from oyun.masak m where m.user_id = p_user and m.durum = 'ihtar' and m.tur <> 'kredi_sermaye' and m.karar_zaman between t - interval '30 days' and t and m.id is distinct from p_haric) then
    puan := puan + 10; nd := array_append(nd, 'son 30 günde ihtar almış'::text);
  end if;
  select count(distinct m.tur) into n from oyun.masak m
   where m.user_id = p_user and m.zaman between t - interval '7 days' and t and m.tur not in ('ani_servet', 'kredi_sermaye', 'elle', p_tur) and m.id is distinct from p_haric;
  if n > 0 then puan := puan + least(20, n * 10); nd := array_append(nd, format('7 günde %s farklı şüpheli işaret daha', n)); end if;
  if p_tur in ('besleme_hesap', 'sik_aktarim', 'para_toplama') then
    select count(distinct m.karsi_id) into n from oyun.masak m
     where m.user_id = p_user and m.tur = 'besleme_hesap' and m.zaman between t - interval '30 days' and t and m.karsi_id is distinct from p_karsi and m.id is distinct from p_haric;
    if n >= 2 then puan := puan + 25; nd := array_append(nd, format('%s ayrı hesaptan daha besleniyor olabilir', n)); end if;
  end if;
  return jsonb_build_object('puan', least(100, puan), 'nedenler', to_jsonb(nd));
end $f$;

create or replace function oyun.masak_ekle(p_tur text, p_user uuid, p_karsi uuid, p_parti bigint, p_tutar numeric, p_aciklama text)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi(); a oyun.guvenlik_ayar; j jsonb; v_puan int; v_ana bigint;
begin
  select * into a from oyun.guvenlik_ayar where id = 1;
  if not coalesce(a.masak, true) then return; end if;
  -- Puanlama hatası işareti kaybettirmez: puan bulunamazsa görevliye gider.
  begin j := oyun.masak_onem(p_tur, p_user, p_karsi, p_tutar, t);
  exception when others then raise warning 'masak_onem: %', sqlerrm; j := null; end;
  v_puan := coalesce((j->>'puan')::int, 100);
  if v_puan < coalesce(a.masak_puan_esik, 40) then
    insert into oyun.masak(tur, user_id, karsi_id, parti_id, tutar, aciklama, zaman, durum, puan, puan_neden)
      values (p_tur, p_user, p_karsi, p_parti, p_tutar, p_aciklama, t, 'izleme', v_puan, j->'nedenler');
    return;
  end if;
  if p_user is not null then
    select id into v_ana from oyun.masak where user_id = p_user and durum = 'yeni' order by coalesce(puan, 100) desc, id limit 1 for update;
  end if;
  if v_ana is not null then
    insert into oyun.masak(tur, user_id, karsi_id, parti_id, tutar, aciklama, zaman, durum, puan, puan_neden, ana_id, karar_not)
      values (p_tur, p_user, p_karsi, p_parti, p_tutar, p_aciklama, t, 'izleme', v_puan, j->'nedenler', v_ana, format('Açık dosya #%s içine eklendi.', v_ana));
    update oyun.masak set aciklama = left(aciklama || E'\n• ' || oyun.masak_tur_ad(p_tur) || ' (' || to_char(t at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || '): ' || p_aciklama, 4000),
      puan_neden = case when v_puan > coalesce(puan, 100) then j->'nedenler' else puan_neden end,
      puan = greatest(puan, v_puan) where id = v_ana;
    return;
  end if;
  insert into oyun.masak(tur, user_id, karsi_id, parti_id, tutar, aciklama, zaman, puan, puan_neden)
    values (p_tur, p_user, p_karsi, p_parti, p_tutar, p_aciklama, t, case when j is null then null else v_puan end, j->'nedenler');
end $function$;
revoke all on function oyun.masak_bag(uuid, uuid), oyun.masak_onem(text, uuid, uuid, numeric, timestamptz, bigint), oyun.masak_ekle(text, uuid, uuid, bigint, numeric, text) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  -- Ani servet: gerçek gelir olmayan girişler sayılmaz
  d := pg_get_functiondef('oyun.tg_masak_gelir()'::regprocedure);
  if position('/*MASAK_RISK*/' in d) = 0 then
    y := replace(d, $a$if new.tutar <= 0 or new.tur in ('yonetici','iade') then return new; end if;$a$,
      $b$/*MASAK_RISK*/ if new.tutar <= 0 or new.tur in ('yonetici','iade','kredi','oyb_kredi','banka','mevduat','satin_alma')
     or coalesce(new.aciklama, '') like '%bloke%' or coalesce(new.aciklama, '') like '%sermaye iadesi%' then return new; end if;$b$);
    if y = d then raise exception 'gelir yaması 1'; end if; d := y;
    y := replace(d, $a$and tur not in ('yonetici','iade') and zaman$a$,
      $b$and tur not in ('yonetici','iade','kredi','oyb_kredi','banka','mevduat','satin_alma')
      and coalesce(aciklama, '') not like '%bloke%' and coalesce(aciklama, '') not like '%sermaye iadesi%' and zaman$b$);
    if y = d then raise exception 'gelir yaması 2'; end if;
    execute y;
  end if;

  -- Besleme hesap: telefon modeli ve kalabalık IP bağ sayılmaz
  d := pg_get_functiondef('oyun.masak_tarama_tick()'::regprocedure);
  if position('masak_bag' in d) = 0 then
    y := replace(d, $a$or exists (select 1 from oyun.oturumlar x join oyun.oturumlar y on y.user_id = r.a and (y.ip = x.ip or y.cihaz = x.cihaz or y.iz = x.iz) where x.user_id = r.g))$a$,
      $b$or oyun.masak_bag(r.g, r.a) is not null)$b$);
    if y = d then raise exception 'besleme yaması'; end if;
    execute y;
  end if;

  -- Liste: en riskli üstte, bütün türler süzgeçte
  d := pg_get_functiondef('public.masak_liste(text,text,text,integer)'::regprocedure);
  if position('/*MASAK_RISK*/' in d) = 0 then
    y := replace(d, $a$oyun.masak_json(m, p, false) order by m.zaman desc, m.id desc)$a$,
      $b$oyun.masak_json(m, p, false) order by /*MASAK_RISK*/ case when m.durum = 'yeni' then coalesce(m.puan, 100) else 0 end desc, m.zaman desc, m.id desc)$b$);
    if y = d then raise exception 'liste yaması 1'; end if; d := y;
    y := replace(d, $a$order by k.zaman desc, k.id desc limit lim offset off$a$,
      $b$order by case when k.durum = 'yeni' then coalesce(k.puan, 100) else 0 end desc, k.zaman desc, k.id desc limit lim offset off$b$);
    if y = d then raise exception 'liste yaması 2'; end if; d := y;
    y := replace(d, $a$'ihale_kayirma','davet_suistimal','elle']$a$,
      $b$'ihale_kayirma','davet_suistimal','sirket_bosaltma','buyuk_kar_payi','cari_borc','devir_oncesi_bosaltma','besleme_hesap','hizli_zenginlesme','buyuk_sponsorluk','yuksek_maas','elle']$b$);
    if y = d then raise exception 'liste yaması 3'; end if;
    execute y;
  end if;

  -- Kart: dosyanın kendi puanı ve nedenleri
  d := pg_get_functiondef('oyun.masak_json(oyun.masak,oyun.profiller,boolean)'::regprocedure);
  if position('m.puan_neden' in d) = 0 then
    y := replace(d, $a$'risk', case when not p_eski and m.durum = 'yeni' then oyun.masak_risk(m.user_id) end,$a$,
      $b$'risk', case when not p_eski and m.puan is not null and m.durum in ('yeni', 'izleme') then jsonb_build_object('puan', m.puan,
                   'seviye', case when m.puan >= 60 then 'yuksek' when m.puan >= 40 then 'orta' else 'dusuk' end, 'nedenler', coalesce(m.puan_neden, '[]'::jsonb))
                 when not p_eski and m.durum = 'yeni' then oyun.masak_risk(m.user_id) end,
    'ana_id', m.ana_id,$b$);
    if y = d then raise exception 'kart yaması'; end if;
    execute y;
  end if;
end $yama$;
