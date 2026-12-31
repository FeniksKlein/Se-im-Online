-- 31.12.2026 · YILIN MODERATÖRÜ OYLAMASI (Ercan: "İçinde tüm modların da olduğu (G-1, G-2…) Yılın Moderatörü oylaması")
-- Oyuncular 13 moderatöre yalnız GÖREV KODUYLA oy verir. Ad, kullanıcı adı, rütbe hiçbir yanıtta dönmez; kazanana profil rozeti VERİLMEZ
-- (rozet kimin moderatör olduğunu açık ederdi), yalnız kendisine özel bildirim gider. Baş moderatörlük de yazılmaz.
-- Kurallar: hesap başına 1 oy, değiştirilemez; hesap en az 24 saatlik; aynı cihazdan bir kişi (ye_cihazlar, Yılın Enleri ile aynı ölçü);
-- moderatör kendine oy veremez; oy sayıları anket gibi HERKESE CANLI görünür (Ercan, 31.12 22.24); birincilik eşitse ödül paylaşılır.
-- İstemci: www/yilin_moderatoru.js (window.YMD). Oylama satırı bu dosyada AÇILMAZ; select oyun.yms_baslat(bitis) ile açılır.
create table if not exists oyun.yms_oylama(id bigint generated always as identity primary key, yil int not null unique, ad text not null, bas timestamptz not null, bit timestamptz not null,
  min_hesap_saat int not null default 24, acilis_bildirildi boolean not null default false, sonuc boolean not null default false, iptal boolean not null default false, check (bit > bas));
create table if not exists oyun.yms_aday(oylama_id bigint not null references oyun.yms_oylama(id), kod_no int not null, user_id uuid not null, oy int, kazandi boolean not null default false, primary key (oylama_id, kod_no));
create table if not exists oyun.yms_oy(oylama_id bigint not null references oyun.yms_oylama(id), user_id uuid not null, kod_no int not null, zaman timestamptz not null, primary key (oylama_id, user_id), foreign key (oylama_id, kod_no) references oyun.yms_aday(oylama_id, kod_no));

-- Açılıştan sonuçtan 48 saat sonrasına kadar görünür.
create or replace function oyun.yms_gecerli() returns oyun.yms_oylama language sql stable security definer set search_path = '' as $f$
  select o.* from oyun.yms_oylama o where not o.iptal and o.bas <= oyun.simdi() and o.bit + interval '48 hours' > oyun.simdi() order by o.bas desc limit 1
$f$;

create or replace function oyun.yms_kod(n int) returns text language sql immutable set search_path = '' as $f$ select 'G-' || lpad(n::text, 2, '0') $f$;

-- Aday listesi açılış anındaki moderatör ekibidir (kod numarası olan herkes).
create or replace function oyun.yms_baslat(p_bit timestamptz) returns bigint language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); v bigint; y int := extract(year from (t - interval '7 days') at time zone 'Europe/Istanbul');
begin
  insert into oyun.yms_oylama(yil, ad, bas, bit) values (y, 'Yılın Moderatörü ' || y, t, p_bit) returning id into v;
  insert into oyun.yms_aday(oylama_id, kod_no, user_id) select v, m.kod_no, m.user_id from oyun.moderatorler m where m.kod_no is not null;
  return v;
end $f$;

create or replace function oyun.yms_engel(p oyun.profiller, o oyun.yms_oylama) returns text language plpgsql stable security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); benim text[]; hazir timestamptz := p.olusturma + make_interval(hours => o.min_hesap_saat);
begin
  if hazir > t then return format('Oy vermek için hesabın en az %s saatlik olmalı. Hesabın %s itibarıyla hazır.', o.min_hesap_saat, to_char(hazir at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')); end if;
  if exists (select 1 from oyun.hesap_onay h where h.user_id = p.id) then return null; end if;
  select array_agg(c) into benim from oyun.ye_cihazlar(p.id, t) c;
  if benim is not null and exists (
    select 1 from (select distinct x.user_id from oyun.oturumlar x where x.cihaz = any (benim) and x.user_id <> p.id) d
      join oyun.yms_oy v on v.oylama_id = o.id and v.user_id = d.user_id
     where exists (select 1 from oyun.ye_cihazlar(d.user_id, t) c where c = any (benim))) then
    return 'Bu cihazdan başka bir hesap oy kullandı. Her cihazdan bir kişi oy verebilir.';
  end if;
  return null;
end $f$;

-- Yanıtta moderatör için YALNIZ görev kodu ve oy sayısı döner (Ercan, 31.12 22.28: masa adı, takma ad vb. yazmasın).
create or replace function public.yilin_moderatoru_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); o oyun.yms_oylama; p oyun.profiller; v_oy int;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  o := oyun.yms_gecerli();
  if o.id is null then return jsonb_build_object('var', false, 'simdi', t); end if;
  select * into p from oyun.profiller where id = u;
  select v.kod_no into v_oy from oyun.yms_oy v where v.oylama_id = o.id and v.user_id = u;
  return jsonb_build_object('var', true, 'id', o.id, 'ad', o.ad, 'bas', o.bas, 'bit', o.bit, 'simdi', t, 'sonuc', o.sonuc, 'oyum', oyun.yms_kod(v_oy),
    'toplam', (select count(*) from oyun.yms_oy v where v.oylama_id = o.id),
    'engel', case when p.id is null then 'Önce profilini oluştur.' when v_oy is null and not o.sonuc and t < o.bit then oyun.yms_engel(p, o) end,
    'adaylar', (select jsonb_agg(jsonb_build_object('kod', oyun.yms_kod(a.kod_no), 'oy', case when o.sonuc then coalesce(a.oy, 0) else coalesce(c.n, 0) end, 'kazandi', a.kazandi)
                  order by case when o.sonuc then a.oy end desc nulls last, a.kod_no)
                 from oyun.yms_aday a
                 left join (select v.kod_no, count(*) n from oyun.yms_oy v join oyun.profiller s on s.id = v.user_id where v.oylama_id = o.id and not s.yasakli group by v.kod_no) c on c.kod_no = a.kod_no
                where a.oylama_id = o.id));
end $f$;

create or replace function public.yilin_moderatoru_oyla(p_kod text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.yms_oylama := oyun.yms_gecerli(); a oyun.yms_aday; engel text;
begin
  if o.id is null then raise exception 'Oylama bulunamadı.'; end if;
  perform 1 from oyun.yms_oylama x where x.id = o.id for share; -- sayım başladıysa bekler, sonra kapalı görür
  select * into o from oyun.yms_oylama x where x.id = o.id;
  if o.sonuc or t >= o.bit then raise exception 'Oylama kapandı.'; end if;
  select * into a from oyun.yms_aday x where x.oylama_id = o.id and oyun.yms_kod(x.kod_no) = p_kod;
  if a.kod_no is null then raise exception 'Aday bulunamadı.'; end if;
  if a.user_id = p.id then raise exception 'Kendine oy veremezsin.'; end if;
  engel := oyun.yms_engel(p, o);
  if engel is not null then raise exception '%', engel; end if;
  insert into oyun.yms_oy(oylama_id, user_id, kod_no, zaman) values (o.id, p.id, a.kod_no, t) on conflict do nothing;
  if not found then raise exception 'Oyunu zaten kullandın.'; end if;
  return public.yilin_moderatoru_durum();
end $f$;

create or replace function oyun.yms_tick() returns void language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); o oyun.yms_oylama; n int; toplam int; kodlar text; r record;
begin
  for o in select * from oyun.yms_oylama x where not x.iptal and not x.sonuc and x.bas <= t order by x.id for update skip locked loop
    if not o.acilis_bildirildi then
      if t < o.bit then
        perform oyun.ye_aktife_bildir(format('🛡️ %s oylaması başladı! Sana en çok yardımcı olan moderatöre görev koduyla oy ver. 1 oy hakkın var. Gündem''in üstündeki karta dokun; kartı görmüyorsan oyunu tamamen kapatıp yeniden aç. Oylama %s''de bitiyor.', o.ad, to_char(o.bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
      end if;
      update oyun.yms_oylama set acilis_bildirildi = true where id = o.id;
    end if;
    if t < o.bit then continue; end if;
    -- Sayım: hesabı kapatılanların oyu sayılmaz.
    update oyun.yms_aday a set oy = (select count(*) from oyun.yms_oy v join oyun.profiller p on p.id = v.user_id where v.oylama_id = o.id and v.kod_no = a.kod_no and not p.yasakli) where a.oylama_id = o.id;
    update oyun.yms_aday a set kazandi = a.oy > 0 and a.oy = (select max(b.oy) from oyun.yms_aday b where b.oylama_id = o.id) where a.oylama_id = o.id;
    update oyun.yms_oylama set sonuc = true where id = o.id;
    select string_agg(oyun.yms_kod(a.kod_no), ' ve ' order by a.kod_no), coalesce(max(a.oy), 0) into kodlar, n from oyun.yms_aday a where a.oylama_id = o.id and a.kazandi;
    select coalesce(sum(a.oy), 0) into toplam from oyun.yms_aday a where a.oylama_id = o.id;
    if kodlar is null then continue; end if;
    perform oyun.olay('siyaset', format('🛡️ YILIN MODERATÖRÜ %s: Oyun Yöneticisi %s (toplam %s oy, kazanan %s oy)', o.yil, kodlar, toplam, n), null::smallint, null::bigint, t);
    for r in select a.user_id from oyun.yms_aday a where a.oylama_id = o.id and a.kazandi loop
      perform oyun.bildir(r.user_id, format('🛡️ Tebrikler! Oyuncular seni %s seçti. Bu bildirimi yalnız sen görüyorsun; oyunda yalnız görev kodun açıklandı.', o.ad), t);
    end loop;
  end loop;
end $f$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('yilin_moderatoru', 'select oyun.yms_tick()', 1, 0, 143, true) on conflict (adim) do update set komut = excluded.komut, periyot_dk = 1, aktif = true;

do $g$ declare r text; f record; begin
  foreach r in array array['yms_oylama','yms_aday','yms_oy'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('yms_gecerli','yms_kod','yms_baslat','yms_engel','yms_tick')) or (n.nspname = 'public' and p.proname in ('yilin_moderatoru_durum','yilin_moderatoru_oyla')) loop
    execute format('revoke all on function %s from public, anon, authenticated', f.fn);
    if f.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', f.fn); end if;
  end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then insert into oyun.kalkan2_okuma(ad, kaynak) values ('yilin_moderatoru_durum', 'elle') on conflict (ad) do nothing; end if;
end $g$;
