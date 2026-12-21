-- =====================================================================
--  21.12.2026 · KURUM SOSYAL MEDYA HESAPLARI (X, Instagram) — moderatör onaylı
--  Ercan: "Bunu tüm kurumlar için ekleme imkânı getir: bakanlık, valilik, belediye, dernek, baro vs."
--
--  Kurumlar ve hesabı ekleyen yetkili:
--    cb        Cumhurbaşkanlığı            → Cumhurbaşkanı
--    tbmm      TBMM                        → TBMM Başkanı
--    ym        Yüksek Mahkeme              → Mahkeme Başkanı (1. sıra)
--    bakanlik  <ad> Bakanlığı (ref = kod)   → o bakanlığın bakanı
--    valilik   <il> Valiliği (ref = il)     → o ilin valisi
--    belediye  <il> Belediyesi (ref = il)   → o ilin belediye başkanı
--    oda       <il> Ticaret Odası (ref = il)→ oda başkanı
--    baro      Baro (ref = id)              → baro başkanı
--    dernek    (ref = id)                   → dernek başkanı
--    sendika   (ref = id)                   → sendika başkanı
--    gazete    (ref = id)                   → gazete sahibi
--    tv        TV kanalı (ref = id)         → kanal sahibi
--  Hesap kuruma aittir: makam el değiştirse de kalır; yeni yetkili değiştirebilir/kaldırabilir.
--  Kurallar parti hesaplarıyla aynı (sql/zz_20261221_parti_sosyal.sql): adres saklanmaz, yalnız kullanıcı adı;
--  bağlantıyı sunucu kurar; platform başına tek bekleyen; kurum başına 24 saatte 6, kişi başına 24 saatte 12 başvuru;
--  aynı hesap iki kurumda (ya da bir partide) onaylı olamaz; ret/kaldırma gerekçesi zorunlu.
--  Moderatör için tek kuyruk: mod_sosyal_* (parti + kurum birlikte).
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.kurum_sosyal (
  id bigserial primary key,
  kurum_tur text not null check (kurum_tur in ('cb', 'tbmm', 'ym', 'bakanlik', 'valilik', 'belediye', 'oda', 'baro', 'dernek', 'sendika', 'gazete', 'tv')),
  kurum_ref text not null,
  platform text not null check (platform in ('x', 'instagram')),
  hesap text not null,
  gonderen uuid not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'ret', 'iptal', 'kaldirildi', 'degisti')),
  zaman timestamptz not null default now(),
  karar_veren uuid,
  karar_at timestamptz,
  neden text
);
create index if not exists kurum_sosyal_kurum_ix on oyun.kurum_sosyal(kurum_tur, kurum_ref, id desc);
create index if not exists kurum_sosyal_bekleyen_ix on oyun.kurum_sosyal(zaman) where durum = 'bekliyor';
create index if not exists kurum_sosyal_gonderen_ix on oyun.kurum_sosyal(gonderen, zaman);
create unique index if not exists kurum_sosyal_tek_bekleyen on oyun.kurum_sosyal(kurum_tur, kurum_ref, platform) where durum = 'bekliyor';
create unique index if not exists kurum_sosyal_tek_aktif on oyun.kurum_sosyal(kurum_tur, kurum_ref, platform) where durum = 'kabul';
create unique index if not exists kurum_sosyal_hesap_tek on oyun.kurum_sosyal(platform, lower(hesap)) where durum = 'kabul';
alter table oyun.kurum_sosyal enable row level security;

-- Kurumun adı ve şu anki yetkilisi (kurum yoksa/kapalıysa ad null).
create or replace function oyun.kurum_bilgi(p_tur text, p_ref text, out ad text, out yetkili uuid)
language plpgsql stable set search_path = '' as $$
declare n bigint; il_ad text;
begin
  if p_ref is null then return; end if;
  if p_tur in ('cb', 'tbmm', 'ym') then
    if p_ref <> '0' then return; end if;
  elsif p_tur <> 'bakanlik' then
    if p_ref !~ '^[0-9]{1,12}$' then return; end if;
    n := p_ref::bigint;
  end if;
  if p_tur in ('valilik', 'belediye', 'oda') then
    select i.ad into il_ad from oyun.iller i where i.id = n;
    if il_ad is null then return; end if;
  end if;
  case p_tur
    when 'cb' then ad := 'Cumhurbaşkanlığı'; yetkili := oyun.cb_kim();
    when 'tbmm' then ad := 'Türkiye Büyük Millet Meclisi'; yetkili := oyun.makam_sahibi('tbmm');
    when 'ym' then ad := 'Yüksek Mahkeme';
      select mu.user_id into yetkili from oyun.mahkeme_uye mu where mu.sira = 1 and (mu.gorev_bit is null or mu.gorev_bit > oyun.simdi());
    when 'bakanlik' then
      select b.ad into ad from oyun.bakanliklar b where b.kod = p_ref and b.aktif;
      if ad is not null then yetkili := oyun.makam_sahibi('bakan', p_ref); end if;
    when 'valilik' then ad := il_ad || ' Valiliği';
      select a.hedef into yetkili from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.il_id = n
         and (a.bitis is null or a.bitis > oyun.simdi()) order by a.bas desc nulls last limit 1;
    when 'belediye' then ad := il_ad || ' Belediyesi'; yetkili := oyun.makam_sahibi('bel', null, n::smallint);
    when 'oda' then ad := il_ad || ' Ticaret Odası'; select o.baskan into yetkili from oyun.oda o where o.il_id = n;
    when 'baro' then select b.ad, b.baskan into ad, yetkili from oyun.baro b where b.id = n;
    when 'dernek' then select d.ad, d.baskan into ad, yetkili from oyun.dernekler d where d.id = n and not d.kapali;
    when 'sendika' then select s.ad, s.baskan into ad, yetkili from oyun.sendika s where s.id = n and not s.kapali;
    when 'gazete' then select g.ad, g.sahip into ad, yetkili from oyun.oyuncu_gazeteleri g where g.id = n and g.aktif;
    when 'tv' then select k.ad, k.sahip into ad, yetkili from oyun.tv_kanal k where k.id = n and k.aktif;
    else return;
  end case;
exception when others then ad := null; yetkili := null;
end $$;

create or replace function oyun.kurum_tur_ad(p_tur text)
returns text language sql immutable set search_path = '' as $$
  select case p_tur when 'cb' then 'Cumhurbaşkanı' when 'tbmm' then 'TBMM Başkanı' when 'ym' then 'Mahkeme Başkanı'
    when 'bakanlik' then 'Bakan' when 'valilik' then 'Vali' when 'belediye' then 'Belediye Başkanı' when 'oda' then 'Oda Başkanı'
    when 'baro' then 'Baro Başkanı' when 'dernek' then 'Dernek Başkanı' when 'sendika' then 'Sendika Başkanı'
    when 'gazete' then 'Gazete sahibi' when 'tv' then 'Kanal sahibi' end
$$;

-- Bu kullanıcının yönettiği kurumlar.
create or replace function oyun.kurumlarim(u uuid)
returns table(tur text, ref text) language sql stable set search_path = '' as $$
  select 'cb', '0' where oyun.cb_kim() = u
  union all select 'tbmm', '0' where oyun.makam_sahibi('tbmm') = u
  union all select 'ym', '0' where exists (select 1 from oyun.mahkeme_uye mu where mu.sira = 1 and mu.user_id = u and (mu.gorev_bit is null or mu.gorev_bit > oyun.simdi()))
  union all select 'bakanlik', m.bakanlik from oyun.makamlar m where m.tur = 'bakan' and m.bit is null and m.user_id = u and m.bakanlik is not null
  union all select 'belediye', m.il_id::text from oyun.makamlar m where m.tur = 'bel' and m.bit is null and m.user_id = u and m.il_id is not null
  union all select 'valilik', a.il_id::text from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.hedef = u and a.il_id is not null and (a.bitis is null or a.bitis > oyun.simdi())
  union all select 'oda', o.il_id::text from oyun.oda o where o.baskan = u
  union all select 'baro', b.id::text from oyun.baro b where b.baskan = u
  union all select 'dernek', d.id::text from oyun.dernekler d where d.baskan = u and not d.kapali
  union all select 'sendika', s.id::text from oyun.sendika s where s.baskan = u and not s.kapali
  union all select 'gazete', g.id::text from oyun.oyuncu_gazeteleri g where g.sahip = u and g.aktif
  union all select 'tv', k.id::text from oyun.tv_kanal k where k.sahip = u and k.aktif
$$;

create or replace function oyun.kurum_sosyal_json(x oyun.kurum_sosyal)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('id', x.id, 'tur', x.kurum_tur, 'ref', x.kurum_ref, 'platform', x.platform, 'hesap', x.hesap,
    'url', oyun.sosyal_url(x.platform, x.hesap), 'durum', x.durum, 'zaman', x.zaman, 'karar_at', x.karar_at, 'neden', x.neden)
$$;

-- ---------------------------------------------------------------- herkes: bütün onaylı kurum hesapları (ekran önbelleğe alır)
create or replace function public.kurum_sosyal_hepsi()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  return jsonb_build_object(
    'hesaplar', coalesce((select jsonb_agg(jsonb_build_object('tur', x.kurum_tur, 'ref', x.kurum_ref, 'ad', b.ad, 'platform', x.platform,
         'hesap', x.hesap, 'url', oyun.sosyal_url(x.platform, x.hesap)) order by x.kurum_tur, x.kurum_ref, x.platform desc)
       from oyun.kurum_sosyal x cross join lateral oyun.kurum_bilgi(x.kurum_tur, x.kurum_ref) b
      where x.durum = 'kabul' and b.ad is not null), '[]'::jsonb),
    'benim', coalesce((select jsonb_agg(jsonb_build_object('tur', k.tur, 'ref', k.ref, 'ad', b.ad))
       from oyun.kurumlarim(p.id) k cross join lateral oyun.kurum_bilgi(k.tur, k.ref) b where b.ad is not null), '[]'::jsonb));
end $$;

-- ---------------------------------------------------------------- yetkili
create or replace function public.kurum_sosyal_durum(p_tur text, p_ref text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); b record; v_yet boolean;
begin
  select * into b from oyun.kurum_bilgi(p_tur, p_ref);
  if b.ad is null then raise exception 'Kurum bulunamadı.'; end if;
  v_yet := b.yetkili is not distinct from p.id;
  return jsonb_build_object('ad', b.ad, 'tur', p_tur, 'ref', p_ref, 'yetkili_miyim', v_yet, 'yetkili_ad', oyun.kurum_tur_ad(p_tur),
    'hesaplar', coalesce((select jsonb_agg(oyun.kurum_sosyal_json(x) order by x.platform desc) from oyun.kurum_sosyal x
       where x.kurum_tur = p_tur and x.kurum_ref = p_ref and x.durum = 'kabul'), '[]'::jsonb),
    'bekleyen', case when v_yet then coalesce((select jsonb_agg(oyun.kurum_sosyal_json(x) order by x.id) from oyun.kurum_sosyal x
       where x.kurum_tur = p_tur and x.kurum_ref = p_ref and x.durum = 'bekliyor'), '[]'::jsonb) end,
    'son_ret', case when v_yet then (select jsonb_agg(oyun.kurum_sosyal_json(y)) from (
       select * from oyun.kurum_sosyal y where y.kurum_tur = p_tur and y.kurum_ref = p_ref and y.durum = 'ret' and y.karar_at > now() - interval '7 days'
          and not exists (select 1 from oyun.kurum_sosyal z where z.kurum_tur = y.kurum_tur and z.kurum_ref = y.kurum_ref and z.platform = y.platform and z.id > y.id)
        order by y.id desc limit 2) y) end);
end $$;

create or replace function public.kurum_sosyal_gonder(p_tur text, p_ref text, p_platform text, p_hesap text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); b record; v_hesap text; v_id bigint; r record; t timestamptz := oyun.simdi();
        v_ad text := case p_platform when 'x' then 'X' else 'Instagram' end;
begin
  select * into b from oyun.kurum_bilgi(p_tur, p_ref);
  if b.ad is null then raise exception 'Kurum bulunamadı.'; end if;
  if b.yetkili is distinct from p.id then raise exception 'Bu kurumun hesabını yalnız yetkilisi (%) ekleyebilir.', oyun.kurum_tur_ad(p_tur); end if;
  perform pg_advisory_xact_lock(hashtext('kurum_sosyal:' || p_tur || ':' || p_ref));
  v_hesap := oyun.sosyal_hesap_coz(p_platform, p_hesap);
  if exists (select 1 from oyun.kurum_sosyal x where x.kurum_tur = p_tur and x.kurum_ref = p_ref and x.platform = p_platform and x.durum = 'bekliyor') then
    raise exception 'Bu platform için incelemede bekleyen başvuru var; önce sonucu bekle ya da geri çek.';
  end if;
  if exists (select 1 from oyun.kurum_sosyal x where x.kurum_tur = p_tur and x.kurum_ref = p_ref and x.platform = p_platform and x.durum = 'kabul' and lower(x.hesap) = lower(v_hesap)) then
    raise exception 'Bu hesap zaten kurumun sayfasında görünüyor.';
  end if;
  if exists (select 1 from oyun.kurum_sosyal x where (x.kurum_tur, x.kurum_ref) <> (p_tur, p_ref) and x.platform = p_platform and x.durum = 'kabul' and lower(x.hesap) = lower(v_hesap))
     or exists (select 1 from oyun.parti_sosyal x where x.platform = p_platform and x.durum = 'kabul' and lower(x.hesap) = lower(v_hesap)) then
    raise exception 'Bu hesap başka bir kurumda ya da partide onaylı; aynı hesap iki yerde kullanılamaz.';
  end if;
  if (select count(*) from oyun.kurum_sosyal x where x.kurum_tur = p_tur and x.kurum_ref = p_ref and x.zaman > now() - interval '24 hours') >= 6 then
    raise exception 'Bu kurum için 24 saatte en çok 6 başvuru yapılabilir; biraz sonra yeniden dene.';
  end if;
  if (select count(*) from oyun.kurum_sosyal x where x.gonderen = p.id and x.zaman > now() - interval '24 hours') >= 12 then
    raise exception '24 saatte en çok 12 hesap başvurusu yapabilirsin; biraz sonra yeniden dene.';
  end if;
  insert into oyun.kurum_sosyal(kurum_tur, kurum_ref, platform, hesap, gonderen) values (p_tur, p_ref, p_platform, v_hesap, p.id) returning id into v_id;
  begin
    for r in select m.user_id u from oyun.moderatorler m union select pr.id from oyun.profiller pr where pr.yonetici loop
      perform oyun.bildir(r.u, format('Kurum sosyal medya hesabı onay bekliyor: %s · %s @%s. Moderasyon Merkezi › Sosyal medya hesapları.', b.ad, v_ad, v_hesap), t);
    end loop;
  exception when others then null;
  end;
  return jsonb_build_object('tamam', true, 'id', v_id, 'hesap', v_hesap);
end $$;

create or replace function public.kurum_sosyal_geri_cek(p_id bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.kurum_sosyal; b record;
begin
  select * into x from oyun.kurum_sosyal where id = p_id for update;
  if x.id is null or x.durum <> 'bekliyor' then raise exception 'İncelemede bekleyen böyle bir başvuru yok.'; end if;
  select * into b from oyun.kurum_bilgi(x.kurum_tur, x.kurum_ref);
  if b.yetkili is distinct from p.id and x.gonderen <> p.id then raise exception 'Başvuruyu yalnız kurumun yetkilisi geri çekebilir.'; end if;
  update oyun.kurum_sosyal set durum = 'iptal', karar_at = now(), neden = 'Yetkili geri çekti' where id = x.id;
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.kurum_sosyal_kaldir(p_tur text, p_ref text, p_platform text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); b record; n int;
begin
  select * into b from oyun.kurum_bilgi(p_tur, p_ref);
  if b.ad is null or b.yetkili is distinct from p.id then raise exception 'Hesabı yalnız kurumun yetkilisi kaldırabilir.'; end if;
  update oyun.kurum_sosyal set durum = 'kaldirildi', karar_veren = p.id, karar_at = now(), neden = 'Yetkili kaldırdı'
   where kurum_tur = p_tur and kurum_ref = p_ref and platform = p_platform and durum = 'kabul';
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Bu platformda kurumun onaylı hesabı yok.'; end if;
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- moderatör: parti + kurum tek kuyruk
create or replace function public.mod_sosyal_sayi()
returns integer language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then return 0; end if;
  return (select count(*) from oyun.parti_sosyal where durum = 'bekliyor') + (select count(*) from oyun.kurum_sosyal where durum = 'bekliyor');
end $$;

create or replace function public.mod_sosyal_liste(p_tur text default 'bekleyen')
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu ekran yalnız oyun yönetimine açıktır.'; end if;
  return jsonb_build_object(
    'bekleyen_sayi', (select count(*) from oyun.parti_sosyal where durum = 'bekliyor') + (select count(*) from oyun.kurum_sosyal where durum = 'bekliyor'),
    'liste', coalesce((select jsonb_agg(z order by s) from (
      select * from (
        select oyun.sosyal_json(x) || jsonb_build_object('kaynak', 'parti', 'baslik', pa.ad || ' (' || pa.kisa || ')', 'tur_ad', 'Parti · genel başkan',
                 'renk', pa.renk, 'amblem', pa.amblem, 'gonderen', oyun.kad(x.gonderen),
                 'karar_veren', case when x.karar_veren is null then null else (select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = x.karar_veren) end,
                 'mevcut', (select y.hesap from oyun.parti_sosyal y where y.parti_id = x.parti_id and y.platform = x.platform and y.durum = 'kabul' and y.id <> x.id limit 1)) z,
               case when p_tur = 'bekleyen' then extract(epoch from x.zaman) else -extract(epoch from coalesce(x.karar_at, x.zaman)) end s
          from oyun.parti_sosyal x join oyun.partiler pa on pa.id = x.parti_id
         where case when p_tur = 'bekleyen' then x.durum = 'bekliyor' when p_tur = 'aktif' then x.durum = 'kabul'
                    else x.durum in ('kabul', 'ret', 'kaldirildi', 'degisti') end
        union all
        select oyun.kurum_sosyal_json(x) || jsonb_build_object('kaynak', 'kurum', 'baslik', coalesce(b.ad, '(kapanmış kurum)'),
                 'tur_ad', 'Kurum · ' || oyun.kurum_tur_ad(x.kurum_tur), 'gonderen', oyun.kad(x.gonderen),
                 'karar_veren', case when x.karar_veren is null then null else (select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = x.karar_veren) end,
                 'mevcut', (select y.hesap from oyun.kurum_sosyal y where y.kurum_tur = x.kurum_tur and y.kurum_ref = x.kurum_ref and y.platform = x.platform and y.durum = 'kabul' and y.id <> x.id limit 1)) z,
               case when p_tur = 'bekleyen' then extract(epoch from x.zaman) else -extract(epoch from coalesce(x.karar_at, x.zaman)) end s
          from oyun.kurum_sosyal x cross join lateral oyun.kurum_bilgi(x.kurum_tur, x.kurum_ref) b
         where case when p_tur = 'bekleyen' then x.durum = 'bekliyor' when p_tur = 'aktif' then x.durum = 'kabul'
                    else x.durum in ('kabul', 'ret', 'kaldirildi', 'degisti') end
      ) u order by s limit 150) q), '[]'::jsonb));
end $$;

create or replace function public.mod_sosyal_karar(p_kaynak text, p_id bigint, p_kabul boolean, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.kurum_sosyal; b record; v_neden text; t timestamptz := oyun.simdi(); v_ad text;
begin
  if p_kaynak = 'parti' then return public.mod_parti_sosyal_karar(p_id, p_kabul, p_neden); end if;
  if p_kaynak <> 'kurum' then raise exception 'Geçersiz kayıt türü.'; end if;
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu kararı yalnız oyun yönetimi verir.'; end if;
  select * into x from oyun.kurum_sosyal where id = p_id for update;
  if x.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Bu başvuru artık beklemede değil (başka bir görevli karar vermiş ya da geri çekilmiş).'; end if;
  select * into b from oyun.kurum_bilgi(x.kurum_tur, x.kurum_ref);
  v_ad := case x.platform when 'x' then 'X' else 'Instagram' end;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) > 300 then raise exception 'Gerekçe en çok 300 karakter olmalı.'; end if;
  if b.ad is null then
    update oyun.kurum_sosyal set durum = 'iptal', karar_veren = p.id, karar_at = now(), neden = 'Kurum kapandı' where id = x.id;
    raise exception 'Kurum kapanmış; başvuru düşürüldü.';
  end if;
  if p_kabul then
    if exists (select 1 from oyun.kurum_sosyal y where (y.kurum_tur, y.kurum_ref) <> (x.kurum_tur, x.kurum_ref) and y.platform = x.platform and y.durum = 'kabul' and lower(y.hesap) = lower(x.hesap))
       or exists (select 1 from oyun.parti_sosyal y where y.platform = x.platform and y.durum = 'kabul' and lower(y.hesap) = lower(x.hesap)) then
      raise exception 'Bu hesap başka bir kurumda ya da partide onaylı; reddet ve gerekçe yaz.';
    end if;
    update oyun.kurum_sosyal set durum = 'degisti', karar_at = now() where kurum_tur = x.kurum_tur and kurum_ref = x.kurum_ref and platform = x.platform and durum = 'kabul';
    update oyun.kurum_sosyal set durum = 'kabul', karar_veren = p.id, karar_at = now(), neden = v_neden where id = x.id;
    perform oyun.bildir(x.gonderen, format('%s %s hesabı (@%s) onaylandı; artık kurumun sayfasında görünüyor.', b.ad, v_ad, x.hesap), t);
    perform oyun.mod_log(p, 'kurum_sosyal_kabul', left(b.ad, 60), format('%s @%s onaylandı', v_ad, x.hesap));
  else
    if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Ret gerekçesi yaz (en az 5 harf); yetkiliye iletilir.'; end if;
    update oyun.kurum_sosyal set durum = 'ret', karar_veren = p.id, karar_at = now(), neden = v_neden where id = x.id;
    perform oyun.bildir(x.gonderen, format('%s %s hesabı (@%s) reddedildi. Gerekçe: %s (%s)', b.ad, v_ad, x.hesap, v_neden, oyun.mod_imza(p)), t);
    perform oyun.mod_log(p, 'kurum_sosyal_ret', left(b.ad, 60), format('%s @%s reddedildi: %s', v_ad, x.hesap, v_neden));
  end if;
  return jsonb_build_object('tamam', true);
end $$;

create or replace function public.mod_sosyal_kaldir(p_kaynak text, p_id bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); x oyun.kurum_sosyal; b record; v_neden text; t timestamptz := oyun.simdi(); v_ad text;
begin
  if p_kaynak = 'parti' then return public.mod_parti_sosyal_kaldir(p_id, p_neden); end if;
  if p_kaynak <> 'kurum' then raise exception 'Geçersiz kayıt türü.'; end if;
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Hesabı yalnız oyun yönetimi kaldırabilir.'; end if;
  select * into x from oyun.kurum_sosyal where id = p_id for update;
  if x.id is null or x.durum <> 'kabul' then raise exception 'Kaldırılacak onaylı hesap bulunamadı.'; end if;
  v_neden := nullif(btrim(regexp_replace(coalesce(p_neden, ''), '\s+', ' ', 'g')), '');
  if char_length(coalesce(v_neden, '')) < 5 then raise exception 'Kaldırma gerekçesi yaz (en az 5 harf).'; end if;
  select * into b from oyun.kurum_bilgi(x.kurum_tur, x.kurum_ref);
  v_ad := case x.platform when 'x' then 'X' else 'Instagram' end;
  update oyun.kurum_sosyal set durum = 'kaldirildi', karar_veren = p.id, karar_at = now(), neden = 'Oyun yönetimi kaldırdı: ' || left(v_neden, 270) where id = x.id;
  if b.yetkili is not null then
    perform oyun.bildir(b.yetkili, format('%s %s hesabı (@%s) oyun yönetimince kaldırıldı. Gerekçe: %s (%s)', coalesce(b.ad, 'Kurumun'), v_ad, x.hesap, v_neden, oyun.mod_imza(p)), t);
  end if;
  perform oyun.mod_log(p, 'kurum_sosyal_kaldir', left(coalesce(b.ad, x.kurum_tur), 60), left(format('%s @%s: %s', v_ad, x.hesap, v_neden), 250));
  return jsonb_build_object('tamam', true);
end $$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('kurum_bilgi', 'kurum_tur_ad', 'kurumlarim', 'kurum_sosyal_json'))
        or (n.nspname = 'public' and p.proname in ('kurum_sosyal_hepsi', 'kurum_sosyal_durum', 'kurum_sosyal_gonder', 'kurum_sosyal_geri_cek',
              'kurum_sosyal_kaldir', 'mod_sosyal_sayi', 'mod_sosyal_liste', 'mod_sosyal_karar', 'mod_sosyal_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.fn); end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
