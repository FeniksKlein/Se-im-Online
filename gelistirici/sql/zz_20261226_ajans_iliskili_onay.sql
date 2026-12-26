-- 26.12.2026 (Ercan: "Ekle"): parti, genel başkanının ya da siparişi verenin ortak olduğu ajanstan PARTİ ONAYIYLA hizmet alabilir.
-- Kural: parti yönetiminden (genel başkan, vekili, yardımcıları) ajansta payı olmayan 2 kişi 24 saat içinde onaylar;
-- ücret öteki ajansların ortalamasını geçemez; ilişkili ajanslara 7 günde kasanın en çok %10'u gider;
-- para ancak onay tamamlanınca çıkar ve kasa defterinde "İlişkili ajans" diye görünür.
create table if not exists oyun.ajans_onay (
  id bigint generated always as identity primary key,
  sirket_id bigint not null references oyun.sirketler(id) on delete cascade,
  parti_id bigint not null references oyun.partiler(id) on delete cascade,
  veren uuid not null references oyun.profiller(id) on delete cascade,
  tur text not null check (tur in ('reklam','anket')),
  il_id smallint references oyun.iller(id),
  metin text,
  aday uuid references oyun.profiller(id) on delete set null,
  ucret numeric not null check (ucret >= 0 and ucret < 'Infinity'::numeric),
  durum text not null default 'bekliyor' check (durum in ('bekliyor','onaylandi','ret','sure','iptal')),
  bas timestamptz not null,
  bit timestamptz not null,
  sonuc_at timestamptz,
  is_id bigint,
  neden text
);
create table if not exists oyun.ajans_onay_oy (
  onay_id bigint not null references oyun.ajans_onay(id) on delete cascade,
  user_id uuid not null references oyun.profiller(id) on delete cascade,
  oy text not null check (oy in ('evet','hayir')),
  zaman timestamptz not null,
  primary key (onay_id, user_id)
);
create unique index if not exists ajans_onay_tek_bekleyen on oyun.ajans_onay(parti_id, veren) where durum = 'bekliyor';
create index if not exists ajans_onay_bekleyen on oyun.ajans_onay(bit) where durum = 'bekliyor';
create index if not exists ajans_onay_parti on oyun.ajans_onay(parti_id, sonuc_at);
create index if not exists ajans_onay_oy_kisi on oyun.ajans_onay_oy(user_id);
alter table oyun.ajans_onay enable row level security;
alter table oyun.ajans_onay_oy enable row level security;
revoke all on oyun.ajans_onay, oyun.ajans_onay_oy from public, anon, authenticated;
--#ISLEVLER
-- Sipariş "ilişkili" mi: siparişi verenin, genel başkanın ya da vekilinin ajansta payı veya yöneticiliği var mı?
create or replace function oyun.ajans_iliskili(p_sirket bigint, p_parti bigint, p_veren uuid) returns boolean
language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.partiler pa cross join lateral unnest(array[p_veren, pa.gb, pa.gb_vekil]) x(u)
    where pa.id = p_parti and x.u is not null
      and (oyun.sirket_yonetici_mi(p_sirket, x.u) or exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and o.user_id = x.u and o.pay > 0)))
$f$;
-- İlişkili siparişin ücreti: ajansın kendi fiyatı, ama öteki açık ajansların ortalamasını geçemez (öteki yoksa orta fiyat).
create or replace function oyun.ajans_iliskili_ucret(p_sirket bigint, p_tur text, p_il smallint) returns numeric
language sql stable set search_path = '' as $f$
  select least(oyun.ajans_ucret(p_sirket, p_tur, p_il), coalesce(
    (select round(avg(oyun.ajans_ucret(s.id, p_tur, p_il)), -2) from oyun.ajans a join oyun.sirketler s on s.id = a.sirket_id where s.aktif and s.id <> p_sirket),
    (select round(oyun.ajans_ucret(p_sirket, p_tur, p_il) / oyun.pazar_fiyat_katsayi(a.fiyat), -2) from oyun.ajans a where a.sirket_id = p_sirket)))
$f$;
-- Onay verebilecekler: parti yönetimi; siparişi veren, ajansın ortağı/yöneticisi ve onlarla aynı cihazı kullanan hesap hariç.
create or replace function oyun.ajans_onay_yetkililer(p_parti bigint, p_sirket bigint, p_veren uuid) returns uuid[]
language sql stable set search_path = '' as $f$
  select coalesce(array_agg(distinct p.id), '{}'::uuid[])
  from (select unnest(oyun.pdk_myk(p_parti)) u union select gb_vekil from oyun.partiler where id = p_parti) x
  join oyun.profiller p on p.id = x.u and p.parti_id = p_parti and not coalesce(p.yasakli, false)
  where p.id <> p_veren and not oyun.sirket_yonetici_mi(p_sirket, p.id) and not oyun.iliskili(p.id, p_veren)
    and not exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and o.pay > 0 and (o.user_id = p.id or oyun.iliskili(p.id, o.user_id)))
$f$;
-- 7 günde ilişkili ajanslara kalan pay (kasa + son 7 günde bu yolla çıkan) x %10 - çıkan.
create or replace function oyun.ajans_iliskili_kalan(p_parti bigint) returns numeric
language sql stable set search_path = '' as $f$
  select greatest(0, floor((pa.kasa + z.cikan) * 0.10 - z.cikan)) from oyun.partiler pa,
    lateral (select coalesce(sum(o.ucret), 0) cikan from oyun.ajans_onay o where o.parti_id = pa.id and o.durum = 'onaylandi' and o.sonuc_at > oyun.simdi() - interval '7 days') z
  where pa.id = p_parti
$f$;
create or replace function oyun.ajans_onay_json(o oyun.ajans_onay, u uuid) returns jsonb
language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', o.id, 'tur', o.tur, 'ajans', (select ad from oyun.sirketler where id = o.sirket_id), 'sirket_id', o.sirket_id,
    'il', coalesce((select ad from oyun.iller where id = o.il_id), 'Tüm Türkiye'), 'parti', (select kisa from oyun.partiler where id = o.parti_id),
    'veren', oyun.gorunen_ad(o.veren), 'metin', o.metin, 'aday', case when o.aday is not null then oyun.gorunen_ad(o.aday) end,
    'ucret', o.ucret, 'bas', o.bas, 'bit', o.bit, 'durum', o.durum, 'neden', o.neden, 'gerek', 2,
    'evet', (select count(*) from oyun.ajans_onay_oy y where y.onay_id = o.id and y.oy = 'evet' and y.user_id = any(z.yetkili)),
    'oyum', (select oy from oyun.ajans_onay_oy y where y.onay_id = o.id and y.user_id = u),
    'onaylayabilir', o.durum = 'bekliyor' and u = any(z.yetkili), 'benim', o.veren = u)
  from (select oyun.ajans_onay_yetkililer(o.parti_id, o.sirket_id, o.veren) yetkili) z
$f$;
create or replace function oyun.ajans_onay_kapat(p_id bigint, p_durum text, p_neden text, t timestamptz) returns void
language plpgsql set search_path = '' as $f$
declare o oyun.ajans_onay;
begin
  update oyun.ajans_onay set durum = p_durum, neden = p_neden, sonuc_at = t where id = p_id and durum = 'bekliyor' returning * into o;
  if o.id is null then return; end if;
  perform oyun.bildir(o.veren, format('%s ajansına verdiğin %s siparişi yapılmadı: %s Parti kasasından para çıkmadı.',
    (select ad from oyun.sirketler where id = o.sirket_id), o.tur, p_neden), t);
end $f$;
-- Kasa çıkışı + işin başlaması. Hem doğrudan siparişte hem onaylanan siparişte aynı yol kullanılır.
create or replace function oyun.ajans_is_baslat(p_sirket bigint, p_tur text, p_il smallint, p_kaynak text, p_parti bigint, p_veren uuid, p_metin text, p_aday uuid, p_ucret numeric, p_iliskili boolean, t timestamptz)
returns bigint language plpgsql security definer set search_path = '' as $f$
declare s oyun.sirketler; a oyun.ajans; pa oyun.partiler; v_id bigint; saat int; v_odul numeric; hedef text; v_kad text := oyun.kad(p_veren); u uuid;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  select * into a from oyun.ajans where sirket_id = p_sirket;
  if p_kaynak = 'parti' then
    update oyun.partiler set kasa = kasa - p_ucret where id = p_parti and kasa >= p_ucret returning * into pa;
    if pa.id is null then raise exception 'Parti kasasında % ₺ gerekli.', oyun.tl(p_ucret); end if;
    -- Harcama, onaylayanın değil siparişi verenin mali yetkisine ve günlük sınırına yazılır.
    perform set_config('oyun.harcayan', p_veren::text, true);
    insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
      values (pa.id, t, -p_ucret, case when p_iliskili then 'İlişkili ajans · ' else '' end || format('%s: %s siparişi', s.ad, p_tur), 'kampanya');
    perform set_config('oyun.harcayan', '', true);
  else
    perform oyun.para_islem(p_veren, -p_ucret, 'kampanya', format('%s: %s siparişi', s.ad, p_tur), t);
  end if;
  saat := case when p_tur = 'reklam' then 12 + 8 * a.kalite else 24 end;
  v_odul := case when p_tur = 'anket' then round((300 + 250 * a.kalite) * coalesce((select endeks from oyun.ulke where id = 1), 1)) else 0 end;
  insert into oyun.ajans_is(sirket_id, tur, il_id, kaynak, parti_id, veren, metin, ucret, kalite, odul, havuz, bas, bit, aday)
    values (s.id, p_tur, p_il, p_kaynak, pa.id, p_veren, p_metin, p_ucret, a.kalite, v_odul, case when p_tur = 'anket' then round(p_ucret * 0.4) else 0 end,
            t, t + saat * interval '1 hour', p_aday) returning id into v_id;
  update oyun.sirketler set kasa = kasa + p_ucret where id = s.id;
  update oyun.ajans set hafta_gelir = hafta_gelir + p_ucret where sirket_id = s.id;
  hedef := coalesce((select ad from oyun.iller where id = p_il), 'tüm Türkiye');
  perform oyun.bildir(oyun.sirket_sahibi(s.id), format('Yeni sipariş: %s, %s için %s (%s ₺).', coalesce(pa.kisa, v_kad), hedef, p_tur, oyun.tl(p_ucret)), t);
  -- kaliteli reklam başlarken hedefteki oyunculara bildirim gönderir
  if p_tur = 'reklam' and a.kalite >= 2 then
    insert into oyun.bildirimler(user_id, zaman, metin)
      select id, t, format('Sponsorlu · %s: %s', coalesce(pa.kisa, v_kad), left(p_metin, 120)) from oyun.profiller
      where (p_il is null or il_id = p_il) and id <> p_veren and not coalesce(yasakli, false);
  end if;
  if p_tur = 'anket' then
    insert into oyun.bildirimler(user_id, zaman, metin)
      select id, t, format('%s kamuoyu araştırması yapıyor: tek soruyu cevapla, %s ₺ katılım ödülü kazan (Gündem).', s.ad, oyun.tl(v_odul)) from oyun.profiller
      where (p_il is null or il_id = p_il) and id <> p_veren and not coalesce(yasakli, false);
  end if;
  return v_id;
end $f$;
-- Hedefte yer var mı? (yoksa hata)
create or replace function oyun.ajans_yer_kontrol(p_sirket bigint, p_tur text, p_il smallint) returns void
language plpgsql stable set search_path = '' as $f$
begin
  if oyun.ajans_dolu(p_sirket) >= oyun.ajans_kapasite(p_sirket) then raise exception 'Bu ajansın kapasitesi dolu; başka ajans seç ya da işlerin bitmesini bekle.'; end if;
  if p_tur = 'reklam' then
    if (select count(*) from oyun.ajans_is where tur = 'reklam' and durum = 'yayinda' and il_id is not distinct from p_il) >= (case when p_il is null then 1 else 2 end) then
      raise exception 'Bu hedefte reklam alanı dolu; mevcut reklamlar bitince tekrar dene.';
    end if;
  elsif exists (select 1 from oyun.ajans_is where tur = 'anket' and durum = 'yayinda' and il_id is not distinct from p_il) then
    raise exception 'Bu hedefte zaten sürmekte olan bir anket var; katılımcılar bölünmesin diye 24 saat bekle.';
  end if;
end $f$;
-- Onay dosyasını ilerletir: süre, ret, 2 onay → ödeme ve yayın. Yer/kasa o an uygun değilse dosya süresi bitene kadar bekler, sonra yeniden denenir.
create or replace function oyun.ajans_onay_ilerlet(p_id bigint, t timestamptz) returns void
language plpgsql security definer set search_path = '' as $f$
declare o oyun.ajans_onay; pa oyun.partiler; y uuid[]; v_evet int; v_hayir int; v_is bigint; v_kalan numeric; u uuid;
begin
  select * into o from oyun.ajans_onay where id = p_id for update;
  if o.id is null or o.durum <> 'bekliyor' then return; end if;
  if t >= o.bit then
    perform oyun.ajans_onay_kapat(o.id, 'sure', case when o.neden is null then '24 saat içinde 2 onay tamamlanmadı.' else '24 saat içinde yayına giremedi (' || o.neden || ')' end, t); return;
  end if;
  select * into pa from oyun.partiler where id = o.parti_id for update;
  if pa.kapali or not (pa.gb is not distinct from o.veren or oyun.pano_odeme_yetki(o.veren, 'parti', pa.id)) then
    perform oyun.ajans_onay_kapat(o.id, 'iptal', 'siparişi verenin parti kasası yetkisi sona erdi.', t); return;
  end if;
  if not exists (select 1 from oyun.sirketler where id = o.sirket_id and aktif) then
    perform oyun.ajans_onay_kapat(o.id, 'iptal', 'ajans kapandı.', t); return;
  end if;
  y := oyun.ajans_onay_yetkililer(o.parti_id, o.sirket_id, o.veren);
  select count(*) filter (where oy = 'evet'), count(*) filter (where oy = 'hayir') into v_evet, v_hayir from oyun.ajans_onay_oy where onay_id = o.id and user_id = any(y);
  if v_evet < 2 then
    if cardinality(y) - v_hayir < 2 then perform oyun.ajans_onay_kapat(o.id, 'ret', 'parti yönetiminden 2 onay çıkması artık mümkün değil.', t); end if;
    return;
  end if;
  begin
    perform oyun.ajans_yer_kontrol(o.sirket_id, o.tur, o.il_id);
    v_kalan := oyun.ajans_iliskili_kalan(pa.id);
    if o.ucret > v_kalan then raise exception 'İlişkili ajanslara haftalık sınır yetmiyor: kalan % ₺.', oyun.tl(v_kalan); end if;
    v_is := oyun.ajans_is_baslat(o.sirket_id, o.tur, o.il_id, 'parti', o.parti_id, o.veren, o.metin, o.aday, o.ucret, true, t);
    update oyun.ajans_onay set durum = 'onaylandi', is_id = v_is, neden = null, sonuc_at = t where id = o.id;
  exception when others then
    if o.neden is distinct from sqlerrm then update oyun.ajans_onay set neden = sqlerrm where id = o.id; end if;
    return;
  end;
  perform oyun.bildir(o.veren, format('Parti yönetimi onayladı: %s siparişin başladı (%s ₺, parti kasasından).', o.tur, oyun.tl(o.ucret)), t);
end $f$;
create or replace function oyun.ajans_onay_tick(t timestamptz) returns void
language plpgsql security definer set search_path = '' as $f$
declare r record;
begin
  for r in select o.id from oyun.ajans_onay o where o.durum = 'bekliyor' and (o.bit <= t or (select count(*) from oyun.ajans_onay_oy y where y.onay_id = o.id and y.oy = 'evet') >= 2)
    order by o.bit limit 20 for update skip locked loop
    perform oyun.ajans_onay_ilerlet(r.id, t);
  end loop;
end $f$;
-- Oyuncu işlemi: evet / hayir (yönetim üyesi) ya da vazgec (siparişi veren).
create or replace function public.ajans_onay_islem(p_onay bigint, p_islem text) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.ajans_onay;
begin
  if p_islem is null or p_islem not in ('evet','hayir','vazgec') then raise exception 'Geçersiz işlem.'; end if;
  select * into o from oyun.ajans_onay where id = p_onay for update;
  if o.id is null then raise exception 'Sipariş bulunamadı.'; end if;
  if o.durum <> 'bekliyor' or o.bit <= t then raise exception 'Bu siparişin onay süreci kapandı.'; end if;
  if p_islem = 'vazgec' then
    if o.veren <> p.id then raise exception 'Siparişten yalnız siparişi veren vazgeçebilir.'; end if;
    update oyun.ajans_onay set durum = 'iptal', neden = 'siparişi veren vazgeçti.', sonuc_at = t where id = o.id;
  else
    if not (p.id = any(oyun.ajans_onay_yetkililer(o.parti_id, o.sirket_id, o.veren))) then
      raise exception 'Bu siparişi yalnız parti yönetiminden, ajansta ortaklığı olmayan kişiler onaylayabilir.'; end if;
    insert into oyun.ajans_onay_oy(onay_id, user_id, oy, zaman) values (o.id, p.id, p_islem, t)
      on conflict (onay_id, user_id) do update set oy = excluded.oy, zaman = excluded.zaman;
    perform oyun.ajans_onay_ilerlet(o.id, t);
  end if;
  return oyun.ajans_onay_json((select x from oyun.ajans_onay x where x.id = o.id), p.id);
end $f$;

create or replace function public.ajans_siparis(p_sirket bigint, p_tur text, p_il integer, p_kaynak text, p_metin text default null) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; a oyun.ajans; pa oyun.partiler; t timestamptz := oyun.simdi();
  v_il smallint := p_il; v_ucret numeric; v_id bigint; v_iliskili boolean := false; v_kalan numeric; y uuid[]; metin text := btrim(coalesce(p_metin, ''));
begin
  perform oyun.ajans_tick();
  select * into s from oyun.sirketler where id = p_sirket;
  select * into a from oyun.ajans where sirket_id = p_sirket;
  if s.id is null or a.sirket_id is null or not s.aktif then raise exception 'Ajans bulunamadı.'; end if;
  if p_tur is null or p_tur not in ('reklam','anket') then raise exception 'Hizmet reklam ya da anket olmalı.'; end if;
  if v_il is not null and not exists (select 1 from oyun.iller where id = v_il) then raise exception 'Geçersiz il.'; end if;
  if p_kaynak is null or p_kaynak not in ('parti','kisi') then raise exception 'Ödeme kaynağı parti ya da kişi olmalı.'; end if;
  if p_kaynak = 'kisi' and oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Kendi ajansından sipariş veremezsin.'; end if;
  if p_tur = 'reklam' then
    if char_length(metin) not between 10 and 200 then raise exception 'Reklam metni 10-200 karakter olmalı.'; end if;
  else metin := null; end if;
  if p_kaynak = 'parti' then
    select * into pa from oyun.partiler x where not x.kapali and (x.gb = p.id or (x.id = p.parti_id and oyun.pano_odeme_yetki(p.id, 'parti', x.id))) order by (x.gb = p.id) desc limit 1;
    if pa.id is null then raise exception 'Parti kasasından siparişi genel başkan ya da Mali İşler yetkisi olan yardımcısı verir.'; end if;
    v_iliskili := oyun.ajans_iliskili(s.id, pa.id, p.id);
  end if;
  perform oyun.ajans_yer_kontrol(s.id, p_tur, v_il);
  if exists (select 1 from oyun.ajans_is where veren = p.id and bas > t - interval '1 hour') then raise exception 'Saatte en fazla bir sipariş verebilirsin.'; end if;
  if v_iliskili then /*PARTI_ONAYI*/
    if exists (select 1 from oyun.ajans_onay where parti_id = pa.id and veren = p.id and durum = 'bekliyor') then
      raise exception 'Parti onayı bekleyen bir siparişin zaten var. Önce o sonuçlansın ya da ondan vazgeç.'; end if;
    if (select count(*) from oyun.ajans_onay where veren = p.id and bas > t - interval '24 hours') >= 5 then
      raise exception 'Günde en fazla 5 siparişi parti onayına gönderebilirsin.'; end if;
    y := oyun.ajans_onay_yetkililer(pa.id, s.id, p.id);
    if cardinality(y) < 2 then raise exception 'Bu ajans parti yönetimiyle ilişkili; sipariş için parti yönetiminden, ajansta ortaklığı olmayan 2 kişinin onayı gerekir. Partinde bunu yapabilecek % kişi var.', cardinality(y); end if;
    v_ucret := oyun.ajans_iliskili_ucret(s.id, p_tur, v_il);
    if pa.kasa < v_ucret then raise exception 'Parti kasasında % ₺ gerekli.', oyun.tl(v_ucret); end if;
    v_kalan := oyun.ajans_iliskili_kalan(pa.id);
    if v_ucret > v_kalan then raise exception 'Parti yönetimiyle ilişkili ajanslara haftada kasanın en çok yüzde 10''u ödenebilir. Kalan sınır % ₺, sipariş % ₺.', oyun.tl(v_kalan), oyun.tl(v_ucret); end if;
    insert into oyun.ajans_onay(sirket_id, parti_id, veren, tur, il_id, metin, ucret, bas, bit)
      values (s.id, pa.id, p.id, p_tur, v_il, metin, v_ucret, t, t + interval '24 hours') returning id into v_id;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select x, t, format('%s: %s, parti yönetimiyle ilişkili %s ajansından %s istiyor (%s ₺, parti kasasından). Onayın gerekiyor: Gündem › Reklam ve anket ajansları. Süre 24 saat.',
        pa.kisa, oyun.gorunen_ad(p.id), s.ad, p_tur, oyun.tl(v_ucret)) from unnest(y) x;
    -- eski uygulama "yayında" yazabilir; doğru bilgi bildirimle gider
    perform oyun.bildir(p.id, format('%s siparişin henüz yayında değil: parti yönetiminden 2 onay bekliyor (24 saat). Onay çıkana kadar kasadan para çıkmaz.', case p_tur when 'reklam' then 'Reklam' else 'Anket' end), t);
    return oyun.ajans_onay_json((select o from oyun.ajans_onay o where o.id = v_id), p.id) || jsonb_build_object('onay_bekliyor', true, 'onay_id', v_id, 'id', null);
  end if;
  v_id := oyun.ajans_is_baslat(s.id, p_tur, v_il, p_kaynak, pa.id, p.id, metin, null, oyun.ajans_ucret(s.id, p_tur, v_il), false, t);
  return oyun.ajans_is_json((select j from oyun.ajans_is j where id = v_id), p.id);
end $f$;

do $yama$
declare d text; y text; r record;
begin
  -- aday anketi: onaya düşerse aday bilgisi onay dosyasına yazılır
  d := pg_get_functiondef('public.ajans_aday_anketi(bigint,integer,text,text)'::regprocedure);
  if d not like '%onay_bekliyor%' then
    y := replace(d, $k$  update oyun.ajans_is set aday = h.id$k$, $k$  if coalesce((j->>'onay_bekliyor')::boolean, false) then
    update oyun.ajans_onay set aday = h.id where id = (j->>'onay_id')::bigint;
    return j || jsonb_build_object('aday', oyun.gorunen_ad(h.id));
  end if;
  update oyun.ajans_is set aday = h.id$k$);
    if y = d then raise exception 'ajans_aday_anketi yamalanamadı'; end if;
    execute y;
  end if;
  -- süre dolumu ve bekleyen yayınlar
  d := pg_get_functiondef('oyun.ajans_tick()'::regprocedure);
  if d not like '%ajans_onay_tick%' then
    y := replace(d, $k$  return n;$k$, $k$  perform oyun.ajans_onay_tick(t);
  return n;$k$);
    if y = d then raise exception 'ajans_tick yamalanamadı'; end if;
    execute y;
  end if;
  -- harcama kaydı siparişi verene yazılır
  d := pg_get_functiondef('oyun.parti_harcama_yetki_tg()'::regprocedure);
  if d not like '%oyun.harcayan%' then
    y := replace(d, 'declare u uuid := auth.uid();', $k$declare u uuid := coalesce(nullif(current_setting('oyun.harcayan', true), '')::uuid, auth.uid());$k$);
    if y = d then raise exception 'parti_harcama_yetki_tg yamalanamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.ajans_liste(integer)'::regprocedure);
  if d not like '%onaylar%' then
    y := replace(d, $k$'benim', oyun.sirket_yonetici_mi(s.id, p.id))$k$, $k$'benim', oyun.sirket_yonetici_mi(s.id, p.id))
        || case when gbParti.id is not null and oyun.ajans_iliskili(s.id, gbParti.id, p.id) then jsonb_build_object('iliskili', true,
             'iliskili_reklam', oyun.ajans_iliskili_ucret(s.id, 'reklam', v_il), 'iliskili_anket', oyun.ajans_iliskili_ucret(s.id, 'anket', v_il)) else '{}'::jsonb end$k$);
    if y = d then raise exception 'ajans_liste (ilişkili) yamalanamadı'; end if;
    d := y;
    y := replace(d, $k$    'cuzdan', (select para$k$, $k$    'iliskili_kalan', case when gbParti.id is not null then oyun.ajans_iliskili_kalan(gbParti.id) end,
    'onaylar', coalesce((select jsonb_agg(z.j order by z.id desc) from (select o.id, oyun.ajans_onay_json(o, p.id) j from oyun.ajans_onay o
        where o.durum = 'bekliyor' and o.bit > t and (o.parti_id = p.parti_id or o.veren = p.id)) z
        where (z.j->>'benim')::boolean or (z.j->>'onaylayabilir')::boolean or gbParti.id is not null), '[]'::jsonb),
    'cuzdan', (select para$k$);
    if y = d then raise exception 'ajans_liste (onaylar) yamalanamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.ajans_gundem()'::regprocedure);
  if d not like '%onaylar%' then
    y := replace(d, $k$  return jsonb_build_object($k$, $k$  return jsonb_build_object(
    'onaylar', case when p.parti_id is null then '[]'::jsonb else coalesce((select jsonb_agg(z.j) from (select oyun.ajans_onay_json(o, p.id) j from oyun.ajans_onay o
        where o.durum = 'bekliyor' and o.bit > t and o.parti_id = p.parti_id) z where (z.j->>'onaylayabilir')::boolean and z.j->>'oyum' is null), '[]'::jsonb) end,$k$);
    if y = d then raise exception 'ajans_gundem yamalanamadı'; end if;
    execute y;
  end if;
  for r in select p.oid::regprocedure::text imza from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun'
    and p.proname in ('ajans_iliskili','ajans_iliskili_ucret','ajans_onay_yetkililer','ajans_iliskili_kalan','ajans_onay_json','ajans_onay_kapat','ajans_is_baslat','ajans_yer_kontrol','ajans_onay_ilerlet','ajans_onay_tick') loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
  end loop;
end $yama$;
revoke all on function public.ajans_onay_islem(bigint, text), public.ajans_siparis(bigint, text, integer, text, text) from public, anon;
grant execute on function public.ajans_onay_islem(bigint, text), public.ajans_siparis(bigint, text, integer, text, text) to authenticated, service_role;
