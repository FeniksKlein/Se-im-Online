-- 31.12.2026 · VALİLİK ÖNCE TEKLİF OLARAK GİDER (Ercan: "Orhan'a soru gitmedi mi" → "Bunları uygula")
-- Olay: TÜİP Genel Başkanı Orhan, 28.12'de kendiliğinden döndüğü vali havuzundan 31.12 09.19'da sorulmadan Bartın valisi atandı;
--       üyeliği, genel başkanlığı ve ikameti düştü, 14 sn sonra yerine başkası atandı.
-- · vali_ata: kişi vali değilse atama yapılmaz, 24 saat geçerli teklif gider. Zaten vali olan başka ile eskisi gibi hemen atanır (o göreve bir kez "evet" demiştir).
-- · Teklifte ve bildirimde neleri kaybedeceği yazar (oyun.vali_teklif_kayip). Kabul edilene kadar ilin mevcut valisi görevde kalır.
-- · Bir ilde ve bir kişide aynı anda tek teklif. icisleri_atama'nın 'teklif' durumu kullanılmaz: orada il başına tek satır (teklif ya da aktif) kuralı var.
-- · Genel başkanlar vali havuzuna kendiliğinden dönmez; genel başkanlığı bitince döner. İsteyen genel başkan elle girebilir.
-- · Değişmeyen: Valiler Kararnamesi, yönetim panelinden atama (yk_kurum_gorev_ver), İçişleri Komuta teklifi.
create table if not exists oyun.vali_teklif(
  id bigint generated always as identity primary key, il_id smallint not null references oyun.iller(id), aday uuid not null references oyun.profiller(id) on delete cascade,
  teklif_eden uuid not null references oyun.profiller(id) on delete cascade, kaynak text not null check (kaynak in ('cb', 'icisleri')),
  zaman timestamptz not null, son timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'ret', 'geri', 'dustu', 'doldu')), yanit_at timestamptz);
create unique index if not exists vali_teklif_il on oyun.vali_teklif(il_id) where durum = 'bekliyor';
create unique index if not exists vali_teklif_aday on oyun.vali_teklif(aday) where durum = 'bekliyor';
create index if not exists vali_teklif_eden on oyun.vali_teklif(teklif_eden, id desc);
alter table oyun.vali_teklif enable row level security; revoke all on oyun.vali_teklif from public, anon, authenticated;

create or replace function oyun.vali_teklif_makam(p_kaynak text) returns text language sql immutable set search_path = '' as $f$ select case p_kaynak when 'icisleri' then 'İçişleri Bakanı' else 'Cumhurbaşkanı' end $f$;

-- Kabul ederse düşecekler (vali_bagimsiz_yap, vali_diger_gorevleri_birak ve vali_ikamet_tasi'nın yaptıkları)
create or replace function oyun.vali_teklif_kayip(u uuid, p_il smallint) returns text[] language sql stable set search_path = '' as $f$
  select array_remove(array[
    (select 'genel başkanlığın (' || pa.kisa || ')' from oyun.partiler pa where pa.gb = u and not pa.kapali limit 1),
    (select 'parti üyeliğin (' || pa.kisa || ')' from oyun.partiler pa where pa.id = p.parti_id),
    case when exists (select 1 from oyun.parti_gby g where g.user_id = u) or exists (select 1 from oyun.parti_teskilat_gorev g where g.user_id = u and g.aktif) or exists (select 1 from oyun.parti_sozcu g where g.user_id = u) then 'partideki görevlerin' end,
    (select 'ticaret odası başkanlığın' from oyun.oda o where o.baskan = u limit 1),
    (select 'sendika başkanlığın (' || s.ad || ')' from oyun.sendika s where s.baskan = u and not s.kapali limit 1),
    (select 'işveren sendikası başkanlığın' from oyun.isen s where s.baskan = u and not s.kapali limit 1),
    (select 'dernek başkanlığın (' || string_agg(d.ad, ', ') || ')' from oyun.dernekler d where d.baskan = u and not d.kapali)], null)
  from oyun.profiller p where p.id = u $f$;

-- Teklif verilebilir mi / kabul edilebilir mi: engel varsa cümlesi, yoksa null
create or replace function oyun.vali_teklif_engel(u uuid) returns text language sql stable set search_path = '' as $f$
  select case
    when not exists (select 1 from oyun.vali_havuz h where h.user_id = u and h.durum = 'aday') then 'Bu oyuncu vali havuzunda değil. Vali olabilmek için valilik sınavını geçip havuza girmek gerekir.'
    when exists (select 1 from oyun.profiller p where p.id = u and p.yasakli) then 'Bu oyuncu atanamaz.'
    when oyun.vali_devlet_gorevi(u) is not null then format('Vali tek görevlidir: önce şu görevden ayrılması gerekir (%s).', oyun.vali_devlet_gorevi(u))
    when oyun.vali_bekleyen_adaylik(u) is not null then 'Seçim adaylığı sürüyor; seçim adayları valiliğe atanamaz.' end $f$;

create or replace function oyun.vali_teklif_kapat(p_id bigint, p_durum text) returns void language plpgsql security definer set search_path = '' as $f$
declare x oyun.vali_teklif; t timestamptz := oyun.simdi(); ilad text;
begin
  update oyun.vali_teklif set durum = p_durum, yanit_at = t where id = p_id and durum = 'bekliyor' returning * into x; if x.id is null then return; end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  if p_durum = 'doldu' then
    perform oyun.bildir(x.teklif_eden, format('%s, %s Valiliği teklifine 24 saat içinde cevap vermedi. Teklif düştü, Devlet › Valilik ekranından başka birine teklif gönderebilirsin.', oyun.gorunen_ad(x.aday), ilad), t);
    perform oyun.bildir(x.aday, format('%s Valiliği teklifinin süresi doldu. Bir şey kaybetmedin, vali havuzundasın.', ilad), t);
  elsif p_durum = 'geri' then perform oyun.bildir(x.aday, format('%s, %s Valiliği teklifini geri çekti.', oyun.vali_teklif_makam(x.kaynak), ilad), t);
  elsif p_durum = 'dustu' then perform oyun.bildir(x.teklif_eden, format('%s artık vali havuzunda olmadığı için %s Valiliği teklifin düştü.', oyun.gorunen_ad(x.aday), ilad), t); end if;
end $f$;

create or replace function public.vali_ata(p_kad text, p_il integer) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; y text := oyun.vali_atama_yetkili(p.id); t timestamptz := oyun.simdi(); ilad text; v text; x record; k text[];
begin
  if y is null then raise exception 'Valileri Cumhurbaşkanı veya İçişleri Bakanı atar.'; end if;
  h := oyun.profil_bul(p_kad);
  if h.id = p.id then raise exception 'Kendini vali atayamazsın.'; end if;
  if oyun.vali_aktif(h.id) then perform oyun.vali_gorevlendir(h.id, p_il::smallint, p.id, y); return public.vali_durum(); end if;
  select ad into ilad from oyun.iller where id = p_il; if ilad is null then raise exception 'İl bulunamadı.'; end if;
  v := oyun.vali_teklif_engel(h.id); if v is not null then raise exception '%', v; end if;
  perform pg_catalog.pg_advisory_xact_lock(77118, 1);
  for x in select z.id, z.il_id, z.aday, z.son from oyun.vali_teklif z where z.durum = 'bekliyor' and (z.aday = h.id or z.il_id = p_il) for update loop
    if x.son <= t then perform oyun.vali_teklif_kapat(x.id, 'doldu');
    elsif x.aday = h.id and x.il_id = p_il then raise exception 'Bu oyuncuya gönderilen % Valiliği teklifi zaten cevap bekliyor.', ilad;
    elsif x.aday = h.id then raise exception 'Bu oyuncunun cevap bekleyen başka bir valilik teklifi var (%).', (select ad from oyun.iller where id = x.il_id);
    else perform oyun.vali_teklif_kapat(x.id, 'geri'); end if;
  end loop;
  insert into oyun.vali_teklif(il_id, aday, teklif_eden, kaynak, zaman, son) values (p_il, h.id, p.id, y, t, t + interval '24 hours');
  k := oyun.vali_teklif_kayip(h.id, p_il::smallint);
  perform oyun.bildir(h.id, format('%s sana %s Valiliğini teklif etti. 24 saat içinde Devlet › Valilik ekranından kabul et ya da geri çevir. %s Cevap vermezsen teklif kendiliğinden düşer, hiçbir şey değişmez.', oyun.vali_teklif_makam(y), ilad,
    case when cardinality(k) > 0 then format('Kabul edersen şunlar sona erer: %s.', array_to_string(k, ', ')) else 'Vali olduğun sürece partiye giremez, aday olamazsın.' end), t);
  return public.vali_durum();
end $f$;

create or replace function public.vali_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.vali_teklif; t timestamptz := oyun.simdi(); v text; ilad text;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if; if p_kabul is null then raise exception 'Kabul ya da ret seçmelisin.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(77118, 1);
  select * into x from oyun.vali_teklif where id = p_id for update;
  if x.id is null or x.aday <> p.id then raise exception 'Teklif sana ait değil.'; end if;
  if x.durum <> 'bekliyor' or x.son <= t then raise exception 'Bu teklif artık geçerli değil.'; end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  if not p_kabul then
    update oyun.vali_teklif set durum = 'ret', yanit_at = t where id = x.id;
    perform oyun.bildir(x.teklif_eden, format('%s, %s Valiliği teklifini kabul etmedi. Devlet › Valilik ekranından başka birine teklif gönderebilirsin.', oyun.gorunen_ad(p.id), ilad), t);
    return public.vali_durum();
  end if;
  if oyun.vali_atama_yetkili(x.teklif_eden) is null then raise exception 'Teklifi yapan artık görevde değil; teklif geçersiz.'; end if;
  v := oyun.vali_teklif_engel(p.id); if v is not null then raise exception '%', v; end if;
  update oyun.vali_teklif set durum = 'kabul', yanit_at = t where id = x.id;
  perform oyun.vali_gorevlendir(p.id, x.il_id, x.teklif_eden, x.kaynak);
  perform oyun.bildir(x.teklif_eden, format('%s, %s Valiliği teklifini kabul etti ve göreve başladı.', oyun.gorunen_ad(p.id), ilad), t);
  return public.vali_durum();
end $f$;

create or replace function public.vali_teklif_geri(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin
  if oyun.vali_atama_yetkili(p.id) is null then raise exception 'Valilik teklifini Cumhurbaşkanı veya İçişleri Bakanı geri çeker.'; end if;
  if not exists (select 1 from oyun.vali_teklif where id = p_id and durum = 'bekliyor') then raise exception 'Bu teklif artık beklemiyor.'; end if;
  perform oyun.vali_teklif_kapat(p_id, 'geri');
  return public.vali_durum();
end $f$;

-- Ekran verisi: adaya kendi teklifi, atama yetkilisine bekleyen teklifler
create or replace function oyun.vali_teklif_veri(u uuid, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object(
    'teklifim', (select jsonb_build_object('id', x.id, 'il_id', x.il_id, 'il', i.ad, 'makam', oyun.vali_teklif_makam(x.kaynak), 'eden', oyun.gorunen_ad(x.teklif_eden), 'son', x.son, 'kayip', to_jsonb(oyun.vali_teklif_kayip(u, x.il_id)),
        'ikamet', (select z.ad from oyun.profiller p join oyun.iller z on z.id = p.il_id where p.id = u and p.il_id <> x.il_id), 'avukat', coalesce(oyun.avukat_ruhsatli(u), false))
      from oyun.vali_teklif x join oyun.iller i on i.id = x.il_id where x.aday = u and x.durum = 'bekliyor' and x.son > t and oyun.vali_atama_yetkili(x.teklif_eden) is not null),
    'teklifler', case when oyun.vali_atama_yetkili(u) is null then '[]'::jsonb else (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'il_id', x.il_id, 'il', i.ad, 'kad', oyun.kad(x.aday), 'makam', oyun.vali_teklif_makam(x.kaynak), 'son', x.son) order by x.son), '[]'::jsonb)
      from oyun.vali_teklif x join oyun.iller i on i.id = x.il_id where x.durum = 'bekliyor' and x.son > t) end) $f$;

-- Havuzdan çıkan (kendi isteği, adaylık, makam) kişinin bekleyen teklifi düşer
create or replace function oyun.tg_vali_teklif_havuz() returns trigger language plpgsql security definer set search_path = '' as $f$
declare r record;
begin
  for r in select id from oyun.vali_teklif where aday = new.user_id and durum = 'bekliyor' loop perform oyun.vali_teklif_kapat(r.id, 'dustu'); end loop;
  return null;
end $f$;
create or replace trigger vali_teklif_havuz after update of durum on oyun.vali_havuz for each row when (old.durum = 'aday' and new.durum is distinct from 'aday') execute function oyun.tg_vali_teklif_havuz();

-- Başka yoldan vali olanın (yönetim paneli) ya da başka yoldan dolan ilin bekleyen teklifi kapanır
select oyun_yonetim.yama('oyun.vali_gorevlendir(uuid,smallint,uuid,text)', $x$  insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, olusturma, cevap_at, bas, bitis)$x$,
  $x$  perform oyun.vali_teklif_kapat(z.id, 'geri') from oyun.vali_teklif z where z.durum = 'bekliyor' and (z.il_id = p_il or z.aday = u); /*VALI_TEKLIF*/
  insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, olusturma, cevap_at, bas, bitis)$x$);
select oyun_yonetim.yama('public.vali_durum()', $x$  return jsonb_build_object('simdi', t, 'harc', 25000,$x$, $x$  return oyun.vali_teklif_veri(p.id, t) /*VALI_TEKLIF*/ || jsonb_build_object('simdi', t, 'harc', 25000,$x$);

-- 10 dakikalık iş (cron vali-havuz-oto-donus): süresi dolan teklif + genel başkan havuza kendiliğinden dönmez
select oyun_yonetim.yama('oyun.vali_havuz_oto_donus_tick()', $x$  -- 1) Makamda olup havuzda duranlar düşer$x$, $x$  perform oyun.vali_teklif_kapat(z.id, 'doldu') from (select id from oyun.vali_teklif where durum = 'bekliyor' and son <= t order by son limit 200) z; /*VALI_TEKLIF*/
  -- 1) Makamda olup havuzda duranlar düşer$x$);
select oyun_yonetim.yama('oyun.vali_havuz_oto_donus_tick()', $x$       and oyun.vali_siyasi_engel(h.user_id) is null
       and not exists ($x$, $x$       and oyun.vali_siyasi_engel(h.user_id) is null
       and not exists (select 1 from oyun.partiler pa where pa.gb = h.user_id and not pa.kapali) /*VALI_TEKLIF_GB*/
       and not exists ($x$);

-- Gündem › "Seni bekleyenler"
select oyun_yonetim.yama('oyun.bekleyen_islerim_asil()', $x$ l := l || oyun.bekleyen_paket4(p.id, t); /*PAKET4*/$x$, $x$ l := l || coalesce((select jsonb_agg(jsonb_build_object('tur', 'vali_teklif', 'oncelik', 1, 'baslik', (select ad from oyun.iller where id = x.il_id) || ' Valiliği teklifi',
    'alt', 'Kabul et ya da geri çevir', 'bit', x.son, 'id', x.id, 'git', 'vali_teklif')) from oyun.vali_teklif x where x.aday = p.id and x.durum = 'bekliyor' and x.son > t), '[]'::jsonb); /*VALI_TEKLIF*/
 l := l || oyun.bekleyen_paket4(p.id, t); /*PAKET4*/$x$);

do $do$ declare f regprocedure; begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('vali_ata', 'vali_teklif_yanit', 'vali_teklif_geri') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'vali\_teklif\_%' or p.proname = 'tg_vali_teklif_havuz') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $do$;
