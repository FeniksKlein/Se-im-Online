-- 25.12.2026 (Ercan, kalıcı kural): Milletvekili genel seçimi, erken seçim, belediye başkanlığı seçimi ve belediye ara seçiminde
-- parti, başvurmamış üyesini ancak TEKLİFLE aday yapar; üye kabul ederse aday olur, etmezse olmaz.
-- (Milletvekili ara seçiminin aynı kuralı: zz_20261225_ara_mv_teklif.sql.)
-- Süre: adaylık başvurusu açılınca başlar, oy günü 06.00'da biter (mv_tamamlama_kapanis).
-- Ön seçimli partide sandık açılmadan kabul eden ön seçime girer; oylama sürerken kabul eden bekletilir (durum kabul, yerlesti=false),
-- ön seçim sonuçlanınca boş sıraya eklenir. Sonuçtan sonra boş kalan yerlere teklif sürer.
create table if not exists oyun.aday_teklif (
  id bigint generated always as identity primary key,
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  on_id bigint not null references oyun.secimler(id) on delete cascade,
  tur text not null check (tur in ('mv','bel')),
  parti_id bigint not null references oyun.partiler(id),
  il_id smallint not null references oyun.iller(id),
  hedef uuid not null references oyun.profiller(id) on delete cascade,
  teklif_eden uuid not null references oyun.profiller(id) on delete cascade,
  sira int,
  zaman timestamptz not null default now(),
  son_tarih timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','geri','gecersiz')),
  yerlesti boolean not null default false,
  yanit_at timestamptz
);
create unique index if not exists aday_teklif_bekleyen on oyun.aday_teklif(secim_id, hedef) where durum = 'bekliyor';
create index if not exists aday_teklif_parti on oyun.aday_teklif(secim_id, parti_id, il_id);
create index if not exists aday_teklif_on on oyun.aday_teklif(on_id, parti_id, il_id);
create index if not exists aday_teklif_hedef on oyun.aday_teklif(hedef);
create index if not exists aday_teklif_eden on oyun.aday_teklif(teklif_eden);
alter table oyun.aday_teklif enable row level security;
revoke all on oyun.aday_teklif from public, anon, authenticated;

create or replace function oyun.aday_teklif_yetkili(u uuid, pa oyun.partiler, p_tur text) returns boolean
language sql stable set search_path to '' as $f$
  select oyun.aday_atama_yetkili(u, pa, p_tur) or oyun.liste_tamamlama_yetkili(u, pa)
$f$;

-- Dönem: 'bas' (sandık öncesi), 'oylama' (ön seçim sürüyor), 'tamamlama' (ön seçim bitti); null = kapalı
create or replace function oyun.aday_teklif_asama(m oyun.secimler, o oyun.secimler, t timestamptz) returns text
language sql stable set search_path to '' as $f$
  select case
    when m.id is null or o.id is null or m.durum <> 'bekliyor' or coalesce(m.sonuc ? 'iptal', false) then null
    when o.basvuru_bas is null or t < o.basvuru_bas or t >= oyun.mv_tamamlama_kapanis(m.oy_bas) then null
    when o.durum <> 'bekliyor' then 'tamamlama'
    when t < o.oy_bas then 'bas' else 'oylama' end
$f$;

create or replace function oyun.aday_teklif_on(m oyun.secimler) returns oyun.secimler
language sql stable set search_path to '' as $f$
  select o.* from oyun.secimler o where o.donem = m.donem and o.tur = m.tur || '_on' and m.tur in ('mv','bel') order by o.id desc limit 1
$f$;

-- Kabul anında aday kaydı ön seçim sonucunu beklemeli mi
create or replace function oyun.aday_teklif_beklet(o oyun.secimler, p_tur text, p_parti bigint, p_asama text, t timestamptz) returns boolean
language sql stable set search_path to '' as $f$
  select p_asama = 'oylama' and (oyun.parti_yontem(p_parti, p_tur) = 'onsecim' or t >= o.oy_bit)
$f$;

-- Partinin bu ilde teklif edebileceği boş yer (bekleyen ve yerleşmeyi bekleyen teklifler düşülür; eksi olabilir)
create or replace function oyun.aday_teklif_bos(m oyun.secimler, o oyun.secimler, p_asama text, p_parti bigint, p_il smallint) returns int
language sql stable set search_path to '' as $f$
  select case when m.tur = 'mv' then (select coalesce(i.mv_secim, i.mv) from oyun.iller i where i.id = p_il) else 1 end
    - (select count(*) from oyun.aday_teklif q join oyun.profiller h on h.id = q.hedef and h.parti_id = q.parti_id
        where q.secim_id = m.id and q.parti_id = p_parti and q.il_id = p_il and (q.durum = 'bekliyor' or (q.durum = 'kabul' and not q.yerlesti)))
    - case
        when p_asama = 'tamamlama' and m.tur = 'mv' then
          (select count(*) from oyun.adaylar a where a.secim_id = o.id and a.parti_id = p_parti and a.il_id = p_il and a.sira is not null)
        when p_asama = 'tamamlama' then
          (select count(*) from oyun.adaylar a where a.secim_id = m.id and a.parti_id = p_parti and a.il_id = p_il)
          + (select count(*) from oyun.bel_aday_destek d where d.secim_id = m.id and d.parti_id = p_parti and d.il_id = p_il)
        when oyun.parti_yontem(p_parti, m.tur) = 'atama' then
          (select count(*) from oyun.adaylar a where a.secim_id = o.id and a.parti_id = p_parti and a.il_id = p_il and a.atama_sira is not null)
        when p_asama = 'oylama' then
          (select count(*) from oyun.adaylar a where a.secim_id = o.id and a.parti_id = p_parti and a.il_id = p_il)
        else 0 end::int
$f$;

-- Üye bu seçimde aday olabilir mi (null = evet)
create or replace function oyun.aday_teklif_uye_engel(h oyun.profiller, m oyun.secimler, o oyun.secimler, p_il smallint, p_gec boolean, t timestamptz) returns text
language plpgsql stable set search_path to '' as $f$
declare e text;
begin
  if h.id is null or coalesce(h.yasakli, false) then return 'Hesap engelli.'; end if;
  if oyun.pasif_mi(h.son_gorulme, t) and not coalesce(h.yonetici, false) then
    return 'Uzun süredir oyuna girmedi; oyuna girmeyen oyuncu aday gösterilemez.'; end if;
  if h.adaylik_yasagi_bitis is not null and h.adaylik_yasagi_bitis > t then return 'Mahkeme kararıyla adaylık yasağı var.'; end if;
  if exists (select 1 from oyun.mahkeme_uye where sira in (1, 2) and user_id = h.id) then return 'Yüksek Mahkemenin 1. ve 2. üyeleri aday olamaz.'; end if;
  if exists (select 1 from oyun.mod_kisit k where k.hedef = h.id and k.kod = 'secim' and k.kalkis is null and (k.bitis is null or k.bitis > t)) then
    return 'Hesabı seçim incelemesinde; aday olamaz.'; end if;
  if m.tur = 'mv' then
    if exists (select 1 from oyun.adaylar b join oyun.secimler x on x.id = b.secim_id
                where b.user_id = h.id and x.donem = m.donem and x.tur in ('mv','mv_on')) then return 'Bu seçimde zaten başvurusu ya da adaylığı var.'; end if;
    if exists (select 1 from oyun.adaylar b join oyun.secimler x on x.id = b.secim_id
                where b.user_id = h.id and x.donem = m.donem and x.tur in ('cb','cb_on','cb2')) then return 'Cumhurbaşkanı adayı ya da aday adayı; milletvekili adayı olamaz.'; end if;
    e := oyun.tamamlama_engeli(h.id);
    if e = 'belediye başkanı' then return 'Görevdeki belediye başkanı; milletvekili adayı olmak için önce görevinden ayrılmalı.'; end if;
    if e is not null and p_gec then return format('Şu an %s; aday olmak için önce bu görevden ayrılmalı.', e); end if;
    e := oyun.teskilat_engeli(h, 'mv_on');
    if e is not null then return e; end if;
  else
    if exists (select 1 from oyun.partiler where gb = h.id) then return 'Genel başkan belediye başkanı adayı olamaz.'; end if;
    if exists (select 1 from oyun.adaylar b where b.user_id = h.id and (b.secim_id = m.id or (not p_gec and b.secim_id = o.id))) then
      return 'Bu seçimde zaten başvurusu ya da adaylığı var.'; end if;
  end if;
  return oyun.uyari_aday_tur(h, t, m.tur);
end $f$;

create or replace function oyun.aday_teklif_unvan(u uuid, pa oyun.partiler) returns text
language sql immutable set search_path to '' as $f$
  select case when u = pa.gb then 'Genel Başkanı' when u is not distinct from pa.gb_vekil then 'Genel Başkan Vekili' else 'Genel Başkan Yardımcısı' end
$f$;
create or replace function oyun.aday_teklif_ad(p_tur text) returns text
language sql immutable set search_path to '' as $f$ select case when p_tur = 'mv' then 'milletvekili adaylığı' else 'belediye başkanı adaylığı' end $f$;

-- Teklifi açar (yetki çağıranda denetlenir)
create or replace function oyun._aday_teklif_ac(p oyun.profiller, pa oyun.partiler, m oyun.secimler, o oyun.secimler, il oyun.iller, h oyun.profiller, p_sira int, t timestamptz) returns void
language plpgsql set search_path to '' as $f$
declare a text := oyun.aday_teklif_asama(m, o, t); gec boolean; e text; son timestamptz := oyun.mv_tamamlama_kapanis(m.oy_bas); ad text := oyun.aday_teklif_ad(m.tur); unvan text := oyun.aday_teklif_unvan(p.id, pa);
begin
  if a is null then raise exception 'Bu seçimde adaylık teklifi süresi açık değil.'; end if;
  if m.hedef_il_id is not null and m.hedef_il_id is distinct from il.id then raise exception 'Bu seçim % ilinde yapılmıyor.', il.ad; end if;
  if h.parti_id is distinct from pa.id then raise exception '% partinin üyesi değil.', oyun.gorunen_ad(h.id); end if;
  gec := a = 'tamamlama' or oyun.aday_teklif_beklet(o, m.tur, pa.id, a, t);
  e := oyun.aday_teklif_uye_engel(h, m, o, il.id, gec, t);
  if e is not null then raise exception '%: %', oyun.gorunen_ad(h.id), e; end if;
  if exists (select 1 from oyun.aday_teklif q where q.secim_id = m.id and q.hedef = h.id and q.parti_id = pa.id and (q.durum = 'bekliyor' or (q.durum = 'kabul' and not q.yerlesti))) then
    raise exception '% için bu seçimde zaten süren bir teklifin var.', oyun.gorunen_ad(h.id); end if;
  if exists (select 1 from oyun.aday_teklif q where q.secim_id = m.id and q.hedef = h.id and q.parti_id = pa.id and q.il_id = il.id and q.durum = 'ret') then
    raise exception '% bu il için teklifini reddetti; aynı ilden yeniden teklif gönderilemez.', oyun.gorunen_ad(h.id); end if;
  if (select count(*) from oyun.aday_teklif q where q.secim_id = m.id and q.hedef = h.id and q.parti_id = pa.id) >= 3 then
    raise exception '%: bir üyeye aynı seçimde en çok 3 teklif gönderebilirsin.', oyun.gorunen_ad(h.id); end if;
  if oyun.aday_teklif_bos(m, o, a, pa.id, il.id) <= 0 then
    raise exception '%', case when m.tur = 'mv' then format('%s listesinde boş yer kalmadı (bekleyen teklifler dahil).', il.ad)
      else format('%s için adayın ya da yanıt bekleyen teklifin var.', il.ad) end; end if;
  update oyun.aday_teklif set durum = 'gecersiz', yanit_at = t where secim_id = m.id and hedef = h.id and durum = 'bekliyor';
  insert into oyun.aday_teklif(secim_id, on_id, tur, parti_id, il_id, hedef, teklif_eden, sira, zaman, son_tarih)
  values (m.id, o.id, m.tur, pa.id, il.id, h.id, p.id, p_sira, t, son);
  perform oyun.bildir(h.id, format('%s %s (%s) sana %s %s teklif etti. Kabul edersen aday olursun; o ilde yaşaman gerekmez, ücret ödemezsin. Bildirimler ekranının en üstündeki karttan kabul et ya da reddet. Son yanıt: %s.',
    pa.kisa, unvan, oyun.gorunen_ad(p.id), il.ad, ad, oyun.tr_tarih_saat(son)), t);
  if pa.gb is not null and pa.gb <> p.id then
    perform oyun.bildir(pa.gb, format('%s (%s), %s %s için %s adlı üyeye teklif gönderdi.', oyun.gorunen_ad(p.id), unvan, il.ad, ad, oyun.gorunen_ad(h.id)), t);
    perform oyun.parti_yetki_log(pa.id, p.id, 'secim', 'aday_teklif', null, format('%s %s → %s', il.ad, m.tur, h.kad));
  end if;
  perform oyun.ara_mv_teklif_tazele(h.id);
end $f$;

create or replace function oyun._aday_teklif_geri_al(q oyun.aday_teklif, t timestamptz) returns void
language plpgsql set search_path to '' as $f$
begin
  update oyun.aday_teklif set durum = 'geri', yanit_at = t where id = q.id and durum = 'bekliyor';
  if not found then return; end if;
  perform oyun.bildir(q.hedef, format('%s %s teklifi geri alındı.', (select ad from oyun.iller where id = q.il_id), oyun.aday_teklif_ad(q.tur)), t);
  perform oyun.ara_mv_teklif_tazele(q.hedef);
end $f$;

-- Genel Başkanın kaydettiği liste: başvurmamış üyeler teklif olur, listeden çıkarılan bekleyen teklif geri alınır
create or replace function oyun._aday_teklif_esitle(p oyun.profiller, pa oyun.partiler, o oyun.secimler, p_il smallint, p_kim uuid[], p_sira int[], t timestamptz) returns void
language plpgsql set search_path to '' as $f$
declare m oyun.secimler; q oyun.aday_teklif; h oyun.profiller; il oyun.iller; i int;
begin
  select * into m from oyun.secimler where donem = o.donem and tur = replace(o.tur, '_on', '') order by id desc limit 1;
  select * into il from oyun.iller where id = p_il;
  for q in select * from oyun.aday_teklif x where x.on_id = o.id and x.parti_id = pa.id and x.il_id = p_il and x.durum = 'bekliyor' for update loop
    i := array_position(p_kim, q.hedef);
    if i is null then perform oyun._aday_teklif_geri_al(q, t);
    else update oyun.aday_teklif set sira = p_sira[i] where id = q.id; end if;
  end loop;
  for i in 1 .. coalesce(cardinality(p_kim), 0) loop
    continue when exists (select 1 from oyun.aday_teklif x where x.on_id = o.id and x.parti_id = pa.id and x.il_id = p_il and x.hedef = p_kim[i] and x.durum = 'bekliyor');
    select * into h from oyun.profiller where id = p_kim[i];
    perform oyun._aday_teklif_ac(p, pa, m, o, il, h, p_sira[i], t);
  end loop;
end $f$;

-- Kabul edilmiş teklifi aday kaydına çevirir
create or replace function oyun._aday_teklif_yerlestir(q oyun.aday_teklif, m oyun.secimler, o oyun.secimler, p_asama text, t timestamptz) returns int
language plpgsql set search_path to '' as $f$
declare v int; atama boolean := oyun.parti_yontem(q.parti_id, q.tur) = 'atama';
begin
  if p_asama <> 'tamamlama' then
    if atama then
      if q.tur = 'mv' then
        select coalesce(q.sira, coalesce(max(a.atama_sira), 0) + 1) into v from oyun.adaylar a where a.secim_id = o.id and a.parti_id = q.parti_id and a.il_id = q.il_id;
      else v := 1; end if;
    end if;
    insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, atama_sira, atama_ekleme) values (o.id, q.hedef, q.parti_id, q.il_id, t, v, atama);
  elsif q.tur = 'mv' then
    perform 1 from oyun.adaylar a where a.secim_id = o.id and a.parti_id = q.parti_id and a.il_id = q.il_id for update;
    select least(coalesce(q.sira, 100000), coalesce(max(a.sira), 0) + 1) into v from oyun.adaylar a where a.secim_id = o.id and a.parti_id = q.parti_id and a.il_id = q.il_id;
    update oyun.adaylar a set sira = a.sira + 1, atama_sira = case when a.atama_sira is not null then a.sira + 1 end
     where a.secim_id = o.id and a.parti_id = q.parti_id and a.il_id = q.il_id and a.sira >= v;
    insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, sira, atama_ekleme, tamamlama) values (o.id, q.hedef, q.parti_id, q.il_id, t, v, true, true);
  else
    insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, atama_ekleme, tamamlama) values (m.id, q.hedef, q.parti_id, q.il_id, t, true, true);
  end if;
  update oyun.aday_teklif set yerlesti = true where id = q.id;
  return v;
end $f$;

-- Ön seçim sonuçlanınca, oylama sürerken kabul edenleri listeye ekler (sonuclandir çağırır; hata seçim motorunu durdurmaz)
create or replace function oyun.aday_teklif_bekleyenleri_yerlestir(p_on bigint) returns int
language plpgsql security definer set search_path to '' as $f$
declare q oyun.aday_teklif; m oyun.secimler; o oyun.secimler; h oyun.profiller; e text; n int := 0; t timestamptz := oyun.simdi();
begin
  for q in select * from oyun.aday_teklif x where x.on_id = p_on and x.durum = 'kabul' and not x.yerlesti order by x.sira nulls last, x.yanit_at, x.id loop
    begin
      select * into m from oyun.secimler where id = q.secim_id; select * into o from oyun.secimler where id = q.on_id;
      select * into h from oyun.profiller where id = q.hedef;
      e := case when h.parti_id is distinct from q.parti_id then 'parti durumun değişti'
                when oyun.aday_teklif_bos(m, o, 'tamamlama', q.parti_id, q.il_id) < 0 then 'partinin bu ilde boş yeri kalmadı'
                else oyun.aday_teklif_uye_engel(h, m, o, q.il_id, true, t) end;
      if e is null then
        perform oyun._aday_teklif_yerlestir(q, m, o, 'tamamlama', t); n := n + 1;
        perform oyun.bildir(q.hedef, format('Ön seçim sonuçlandı; %s %s için partinin adayı olarak eklendin.', (select ad from oyun.iller where id = q.il_id), oyun.aday_teklif_ad(q.tur)), t);
      end if;
    exception when others then get stacked diagnostics e = message_text; end;
    if e is not null then
      update oyun.aday_teklif set durum = 'gecersiz', yanit_at = t where id = q.id;
      perform oyun.bildir(q.hedef, format('Kabul ettiğin %s %s gerçekleşmedi: %s.', (select ad from oyun.iller where id = q.il_id), oyun.aday_teklif_ad(q.tur), rtrim(e, '.')), t);
    end if;
  end loop;
  return n;
exception when others then
  raise warning 'aday_teklif_bekleyenleri_yerlestir: %', sqlerrm; return n;
end $f$;

create or replace function oyun.aday_teklif_gelen(u uuid, t timestamptz) returns jsonb
language sql stable set search_path to '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'tur', q.tur, 'il_id', q.il_id, 'il_ad', i.ad, 'parti', oyun.parti_json(q.parti_id),
      'gonderen', oyun.gorunen_ad(q.teklif_eden), 'unvan', oyun.aday_teklif_unvan(q.teklif_eden, pa), 'oy_bas', m.oy_bas,
      'durum', q.durum, 'zaman', q.zaman, 'son_tarih', q.son_tarih) order by q.zaman desc), '[]'::jsonb)
  from oyun.aday_teklif q join oyun.partiler pa on pa.id = q.parti_id join oyun.iller i on i.id = q.il_id
  join oyun.secimler m on m.id = q.secim_id join oyun.profiller h on h.id = q.hedef
  where q.hedef = u and q.son_tarih > t and m.durum = 'bekliyor' and h.parti_id = q.parti_id
    and ((q.durum = 'bekliyor' and oyun.aday_teklif_yetkili(q.teklif_eden, pa, q.tur)
          and not exists (select 1 from oyun.adaylar a where a.user_id = u and (a.secim_id = q.secim_id or (a.secim_id = q.on_id and q.tur = 'mv'))))
         or (q.durum = 'kabul' and not q.yerlesti))
$f$;

create or replace function oyun._aday_tekliflerim(u uuid, t timestamptz) returns jsonb
language sql stable set search_path to '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', 960000000000 + (x->>'id')::bigint, 'kod', 'aday_teklif', 'makam', 'parti',
      'unvan', format('%s %s teklifi · %s %s', x->>'il_ad', oyun.aday_teklif_ad(x->>'tur'), x->'parti'->>'kisa', x->>'unvan'),
      'gonderen', x->>'gonderen',
      'metin', format('Kabul edersen %s ilinde partinin %s adayı olursun; o ilde yaşaman gerekmez, ücret ödemezsin. Kabul etmezsen aday olmazsın. Varsa il teşkilatı, oda, baro, sendika, vali ve hâkim görevlerin adaylıkla sona erer. Son yanıt: %s',
        x->>'il_ad', case when x->>'tur' = 'mv' then 'milletvekili' else 'belediye başkanı' end, oyun.tr_tarih_saat((x->>'son_tarih')::timestamptz)),
      'zaman', x->'zaman', 'son_tarih', x->'son_tarih')), '[]'::jsonb)
  from jsonb_array_elements(oyun.aday_teklif_gelen(u, t)) x where x->>'durum' = 'bekliyor'
$f$;

create or replace function oyun.aday_teklif_acik(u uuid, pa oyun.partiler, t timestamptz) returns boolean
language sql stable set search_path to '' as $f$
  select pa.kurulus_bit is null and exists (select 1 from oyun.secimler m where m.tur in ('mv','bel') and m.durum = 'bekliyor' and m.oy_bas > t
    and oyun.aday_teklif_yetkili(u, pa, m.tur) and oyun.aday_teklif_asama(m, oyun.aday_teklif_on(m), t) is not null)
$f$;

create or replace function public.aday_teklif_durum() returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; s jsonb; l jsonb; yet boolean := false;
begin
  select * into pa from oyun.partiler where id = p.parti_id;
  yet := pa.id is not null and (oyun.aday_teklif_yetkili(p.id, pa, 'mv') or oyun.aday_teklif_yetkili(p.id, pa, 'bel'));
  if yet and pa.kurulus_bit is null then
    select coalesce(jsonb_agg(jsonb_build_object('id', z.id, 'tur', z.tur, 'ara', z.ara, 'oy_bas', z.oy_bas, 'son', oyun.mv_tamamlama_kapanis(z.oy_bas), 'asama', z.a,
             'yontem', oyun.parti_yontem(pa.id, z.tur), 'on_bas', z.on_bas, 'on_sonuc', z.on_sonuc, 'iller', z.iller) order by z.oy_bas, z.id), '[]'::jsonb) into s
    from (select m.id, m.tur, m.ara, m.oy_bas, o.oy_bas on_bas, o.sonuc_at on_sonuc, y.a,
            (select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'ad', i.ad, 'bos', b.n) order by i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
               from oyun.iller i cross join lateral (select oyun.aday_teklif_bos(m, o, y.a, pa.id, i.id) n) b
              where b.n > 0 and (m.hedef_il_id is null or m.hedef_il_id = i.id)) iller
          from oyun.secimler m cross join lateral oyun.aday_teklif_on(m) o cross join lateral (select oyun.aday_teklif_asama(m, o, t) a) y
          where m.tur in ('mv','bel') and m.durum = 'bekliyor' and m.oy_bas > t and y.a is not null and oyun.aday_teklif_yetkili(p.id, pa, m.tur)) z;
    select coalesce(jsonb_agg(x.j order by x.b desc, x.zaman desc), '[]'::jsonb) into l from (
      select q.zaman, q.durum = 'bekliyor' b, jsonb_build_object('id', q.id, 'tur', q.tur, 'il_ad', i.ad, 'ad', oyun.gorunen_ad(q.hedef), 'zaman', q.zaman,
          'durum', case when q.durum = 'bekliyor' and h.parti_id is distinct from q.parti_id then 'gecersiz' when q.durum = 'kabul' and not q.yerlesti then 'kabul_bekliyor' else q.durum end) j
      from oyun.aday_teklif q join oyun.secimler m on m.id = q.secim_id join oyun.iller i on i.id = q.il_id join oyun.profiller h on h.id = q.hedef
      where q.parti_id = pa.id and q.durum <> 'geri' and m.durum = 'bekliyor' and q.son_tarih > t
      order by (q.durum = 'bekliyor') desc, q.zaman desc limit 150) x;
  end if;
  return jsonb_build_object('parti', oyun.parti_json(p.parti_id), 'gelen', oyun.aday_teklif_gelen(p.id, t),
    'masa', case when yet then jsonb_build_object('secimler', coalesce(s, '[]'::jsonb), 'liste', coalesce(l, '[]'::jsonb)) end);
end $f$;

create or replace function public.aday_teklif_uyeler(p_secim bigint, p_il integer, p_ara text default null) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; m oyun.secimler; o oyun.secimler; a text; gec boolean;
  q text := lower(btrim(coalesce(p_ara, ''))); r jsonb;
begin
  select * into pa from oyun.partiler where id = p.parti_id;
  select * into m from oyun.secimler where id = p_secim and tur in ('mv','bel');
  if pa.id is null or m.id is null or not oyun.aday_teklif_yetkili(p.id, pa, m.tur) then
    raise exception 'Adaylık teklifini yalnız Genel Başkan ya da yetkili Genel Başkan Yardımcısı gönderebilir.'; end if;
  o := oyun.aday_teklif_on(m); a := oyun.aday_teklif_asama(m, o, t);
  if a is null then raise exception 'Bu seçimde adaylık teklifi süresi açık değil.'; end if;
  gec := a = 'tamamlama' or oyun.aday_teklif_beklet(o, m.tur, pa.id, a, t);
  select coalesce(jsonb_agg(jsonb_build_object('kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad),
           'il_ad', (select i.ad from oyun.iller i where i.id = h.il_id), 'engel', oyun.aday_teklif_uye_engel(h, m, o, p_il::smallint, gec, t))
           order by (h.il_id = p_il) desc nulls last, h.son_gorulme desc nulls last), '[]'::jsonb) into r
    from (select z.* from oyun.profiller z
           where z.parti_id = pa.id and z.id <> p.id and not coalesce(z.yasakli, false) and not oyun.pasif_mi(z.son_gorulme, t)
             and not exists (select 1 from oyun.adaylar b where b.user_id = z.id and (b.secim_id = m.id or (b.secim_id = o.id and (m.tur = 'mv' or not gec))))
             and not exists (select 1 from oyun.aday_teklif k where k.secim_id = m.id and k.hedef = z.id and k.parti_id = pa.id and (k.durum = 'bekliyor' or (k.durum = 'kabul' and not k.yerlesti)))
             and (q = '' or position(q in lower(coalesce(z.ad_soyad, ''))) > 0 or position(q in lower(z.kad)) > 0)
           order by (z.il_id = p_il) desc nulls last, z.son_gorulme desc nulls last limit 40) h;
  return r;
end $f$;

create or replace function public.aday_teklif_et(p_secim bigint, p_il integer, p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; m oyun.secimler; h oyun.profiller; il oyun.iller;
begin
  select * into pa from oyun.partiler where id = p.parti_id for update;
  select * into m from oyun.secimler where id = p_secim and tur in ('mv','bel');
  if pa.id is null or m.id is null or not oyun.aday_teklif_yetkili(p.id, pa, m.tur) then
    raise exception 'Adaylık teklifini yalnız Genel Başkan ya da yetkili Genel Başkan Yardımcısı gönderebilir.'; end if;
  if pa.kurulus_bit is not null then raise exception 'Partin henüz kuruluş aşamasında; aday gösteremez.'; end if;
  select * into il from oyun.iller where id = p_il;
  if il.id is null then raise exception 'İl seçmelisin.'; end if;
  select * into h from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, '')));
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if h.id = p.id then raise exception 'Kendine teklif gönderemezsin; adaylık başvurusu yap ya da kendini Aday belirleme listesine ekle.'; end if;
  perform oyun._aday_teklif_ac(p, pa, m, oyun.aday_teklif_on(m), il, h, null, oyun.simdi());
  return public.aday_teklif_durum();
end $f$;

create or replace function public.aday_teklif_geri(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); q oyun.aday_teklif; pa oyun.partiler;
begin
  select * into q from oyun.aday_teklif where id = p_id for update;
  select * into pa from oyun.partiler where id = q.parti_id;
  if q.id is null or p.parti_id is distinct from q.parti_id or not oyun.aday_teklif_yetkili(p.id, pa, q.tur) then raise exception 'Bu teklifi geri alma yetkin yok.'; end if;
  if q.durum <> 'bekliyor' then raise exception 'Bu teklif zaten yanıtlanmış ya da geri alınmış.'; end if;
  perform oyun._aday_teklif_geri_al(q, oyun.simdi());
  return public.aday_teklif_durum();
end $f$;

create or replace function oyun._aday_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); q oyun.aday_teklif; m oyun.secimler; o oyun.secimler; pa oyun.partiler;
  a text; e text; il text; ad text; beklet boolean; u uuid; ilk text;
begin
  select * into q from oyun.aday_teklif where id = p_id;
  if p.id is null or q.id is null or q.hedef is distinct from p.id then raise exception 'Bu teklifi yanıtlama yetkin yok.'; end if;
  -- Kilit sırası sonuclandir ile aynı (önce seçim); parti kilidi aynı ildeki eşzamanlı kabulleri sıraya sokar
  select * into o from oyun.secimler where id = q.on_id for share;
  select * into m from oyun.secimler where id = q.secim_id for share;
  select * into pa from oyun.partiler where id = q.parti_id for update;
  select * into p from oyun.profiller where id = p.id for update;
  select * into q from oyun.aday_teklif where id = p_id for update;
  ilk := q.durum;
  if not (q.durum = 'bekliyor' or (q.durum = 'kabul' and not q.yerlesti and p_kabul is not true)) then raise exception 'Bu teklif geri alınmış ya da zaten yanıtlanmış.'; end if;
  select i.ad into il from oyun.iller i where i.id = q.il_id;
  ad := oyun.aday_teklif_ad(q.tur);
  if p_kabul is not true then
    update oyun.aday_teklif set durum = 'ret', yanit_at = t where id = q.id;
  else
    a := oyun.aday_teklif_asama(m, o, t);
    if a is null or t >= q.son_tarih then raise exception 'Teklifin süresi doldu.'; end if;
    if p.parti_id is distinct from q.parti_id or not oyun.aday_teklif_yetkili(q.teklif_eden, pa, q.tur) then raise exception 'Adaylık teklifi artık geçerli değil.'; end if;
    beklet := oyun.aday_teklif_beklet(o, q.tur, q.parti_id, a, t);
    e := oyun.aday_teklif_uye_engel(p, m, o, q.il_id, a = 'tamamlama' or beklet, t);
    if e is not null then raise exception '%', e; end if;
    if oyun.aday_teklif_bos(m, o, a, q.parti_id, q.il_id) < 0 then raise exception 'Partinin % ilinde boş yeri kalmadı; teklif artık geçerli değil.', il; end if;
    update oyun.aday_teklif set durum = 'kabul', yanit_at = t where id = q.id;
    if not beklet then perform oyun._aday_teklif_yerlestir(q, m, o, a, t); end if;
    perform oyun.bildir(p.id, format('Teklifi kabul ettin: %s %s. %s Vazgeçersen oylama bitmeden adaylıktan çekilebilirsin.', il, ad,
      case when beklet then 'Partinin ön seçimi sürüyor; sonuç çıkınca aday olarak ekleneceksin.'
           when a = 'bas' and oyun.parti_yontem(q.parti_id, q.tur) = 'onsecim' then 'Ön seçime girdin; sonucu parti üyeleri belirleyecek.'
           else 'Partinin aday listesine eklendin.' end), t);
    perform oyun.olay('secim', format('%s, %s için %s partisinin adaylık teklifini kabul etti.', p.kad, il || ' ' || ad, pa.kisa), q.il_id, q.parti_id, t);
  end if;
  for u in select distinct x from unnest(array[pa.gb, q.teklif_eden]) x where x is not null and x <> p.id loop
    perform oyun.bildir(u, format(case when p_kabul is true then '%s, %s teklifini kabul etti.' when ilk = 'kabul' then '%s, kabul ettiği %s teklifinden vazgeçti.' else '%s, %s teklifini reddetti.' end,
      oyun.gorunen_ad(p.id), il || ' ' || ad), t);
  end loop;
  perform oyun.ara_mv_teklif_tazele(p.id);
  return jsonb_build_object('durum', case when p_kabul is true then 'kabul' else 'ret' end, 'id', p_id);
end $f$;

create or replace function public.aday_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $f$
begin
  perform oyun._aday_teklif_yanit(p_id, p_kabul);
  return public.aday_teklif_durum();
end $f$;

do $izin$ declare r record; begin
  for r in select p.oid::regprocedure f, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname in ('oyun','public') and (p.proname like 'aday\_teklif%' or p.proname like '\_aday\_teklif%') loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.f); end if;
  end loop;
end $izin$;

-- Var olan işlevlere yerinde yama (ayrı adımda çağrılır, sonra silinir)
create or replace function oyun._aday_teklif_yama(p_yedek boolean) returns int
language plpgsql set search_path to '' as $yama$
declare r record; d text; y text; n int := 0;
begin
  for r in select * from (values
    (1, 'public.sonuclandir', $a$  where id = p_sid;
end$a$, $a$  where id = p_sid;
  /*ADAY_TEKLIF*/ if s.tur in ('mv_on', 'bel_on') then perform oyun.aday_teklif_bekleyenleri_yerlestir(p_sid); end if;
end$a$),
    (2, 'oyun.resmi_kabul_davetlerim_asil', $a$'gelen', oyun._ara_mv_tekliflerim(p.id, t) ||$a$, $a$'gelen', oyun._aday_tekliflerim(p.id, t) || oyun._ara_mv_tekliflerim(p.id, t) ||$a$),
    (3, 'public.resmi_kabul_yanit', $a$  IF p_id > 950000000000 THEN$a$, $a$  IF p_id > 960000000000 THEN RETURN oyun._aday_teklif_yanit(p_id - 960000000000, p_kabul); END IF;
  IF p_id > 950000000000 THEN$a$),
    (4, 'public.parti_aday_panel', $a$    'belirlendi', exists($a$, $a$    'teklif_acik', oyun.aday_teklif_acik(p.id, pa, t),
    'belirlendi', exists($a$),
    (5, 'public.parti_aday_panel', $a$and q.durum = 'bekliyor' limit 1)))$a$, $a$and q.durum = 'bekliyor' limit 1),
          (select oyun.gorunen_ad(z.hedef) || ' (teklif, yanıt bekleniyor)' from oyun.aday_teklif z where z.on_id = sbel.id and z.parti_id = pa.id and z.il_id = i.id and z.durum = 'bekliyor' limit 1)))$a$),
    (6, 'public.parti_aday_il', $a$'basvurdu', a.id is not null and not a.atama_ekleme, 'atama_sira', a.atama_sira,$a$,
        $a$'basvurdu', a.id is not null and not a.atama_ekleme, 'teklif', q.id is not null, 'atama_sira', coalesce(a.atama_sira, case when q.id is not null then coalesce(q.sira, 900) end),$a$),
    (7, 'public.parti_aday_il', $a$and a.user_id = pr.id and a.il_id = il.id
$a$, $a$and a.user_id = pr.id and a.il_id = il.id
      left join oyun.aday_teklif q on q.on_id = s.id and q.hedef = pr.id and q.parti_id = pa.id and q.il_id = il.id and q.durum = 'bekliyor'
$a$),
    (8, 'public.parti_aday_il', $a$(pr.il_id = il.id or (a.id is not null and a.parti_id = pa.id))$a$, $a$(pr.il_id = il.id or q.id is not null or (a.id is not null and a.parti_id = pa.id))$a$),
    (9, 'oyun._liste_tamamla_il', $a$'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'gb'$a$, $a$'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) || case when q.id is not null then ' (teklif gönderildi, yanıt bekleniyor)' else '' end, 'teklif', q.id is not null, 'gb'$a$),
    (10, 'oyun._liste_tamamla_il', $a$or (serbest and a.sira is not null),$a$, $a$or (serbest and a.sira is not null) or q.id is not null,$a$),
    (11, 'oyun._liste_tamamla_il', $a$'atama_sira', a.sira,$a$, $a$'atama_sira', coalesce(a.sira::numeric, case when q.id is not null then coalesce(q.sira, 900) - 0.5 end),$a$),
    (12, 'oyun._liste_tamamla_il', $a$'engel', case when a.sira is not null then null$a$, $a$'engel', case when a.sira is not null or q.id is not null then null$a$),
    (13, 'oyun._liste_tamamla_il', $a$and a.il_id = il.id and a.parti_id = pa.id
$a$, $a$and a.il_id = il.id and a.parti_id = pa.id
      left join oyun.aday_teklif q on q.on_id = s.id and q.hedef = pr.id and q.parti_id = pa.id and q.il_id = il.id and q.durum = 'bekliyor'
$a$),
    (14, 'oyun._liste_tamamla_il', $a$(pr.il_id = il.id or a.id is not null)$a$, $a$(pr.il_id = il.id or q.id is not null or a.id is not null)$a$),
    (15, 'oyun._liste_tamamla_ata', $a$pos int; tasinan int := 0;$a$, $a$pos int; tasinan int := 0; tk uuid[] := '{}'; tks int[] := '{}'; /*ADAY_TEKLIF*/$a$),
    (16, 'oyun._liste_tamamla_ata', $a$    if h.id = any(sirali) then$a$, $a$    if h.id = any(sirali) or h.id = any(tk) then$a$),
    (17, 'oyun._liste_tamamla_ata', $a$    secilen := secilen || h.id;
    sirali := sirali || h.id;$a$, $a$    if mevcut.id is null and h.id <> p.id then -- başvurmamış üye: listeye değil, teklife
      tks := tks || (cardinality(sirali) + cardinality(tk) + 1); tk := tk || h.id; continue; end if;
    secilen := secilen || h.id;
    sirali := sirali || h.id;$a$),
    (18, 'oyun._liste_tamamla_ata', $a$    if cardinality(sirali) > lim then$a$, $a$    if cardinality(sirali) + cardinality(tk) > lim then$a$),
    (19, 'oyun._liste_tamamla_ata', $a$il.ad, lim, cardinality(sirali), lim;$a$, $a$il.ad, lim, cardinality(sirali) + cardinality(tk), lim;$a$),
    (20, 'oyun._liste_tamamla_ata', $a$  return oyun._liste_tamamla_il(p_il);$a$, $a$  perform oyun._aday_teklif_esitle(p, pa, s, il.id, tk, tks, t);
  return oyun._liste_tamamla_il(p_il);$a$),
    (21, 'public.parti_aday_ata', $a$mevcut oyun.adaylar; diger text;$a$, $a$mevcut oyun.adaylar; diger text; tk uuid[] := '{}'; tks int[] := '{}'; /*ADAY_TEKLIF*/$a$),
    (22, 'public.parti_aday_ata', $a$    if p_tur = 'bel' and h.il_id is distinct from il.id then
      raise exception '% bu ilde kayıtlı değil; belediye başkanı adayı yalnız kayıtlı olduğu ilden gösterilir.', h.kad; end if;$a$,
        $a$    if p_tur = 'bel' and exists (select 1 from oyun.adaylar b where b.secim_id = s.id and b.user_id = h.id and b.il_id is distinct from il.id) then
      raise exception '% bu seçimde başka bir ilde aday adayı.', h.kad; end if;$a$),
    (23, 'public.parti_aday_ata', $a$  delete from oyun.adaylar a
   where a.secim_id = s.id and a.parti_id = pa.id and a.il_id = il.id
     and a.atama_ekleme and not$a$, $a$  perform oyun.bildir(a.user_id, format('Partin seni %s %s listesinden çıkardı.', il.ad, case when p_tur = 'mv' then 'milletvekili adayı' else 'belediye başkanı adayı' end), t)
    from oyun.adaylar a where a.secim_id = s.id and a.parti_id = pa.id and a.il_id = il.id and a.atama_ekleme and not (a.user_id = any(secilen));
  delete from oyun.adaylar a
   where a.secim_id = s.id and a.parti_id = pa.id and a.il_id = il.id
     and a.atama_ekleme and not$a$),
    (24, 'public.parti_aday_ata', $a$    else
      insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, atama_sira, atama_ekleme)$a$, $a$    elsif secilen[i] <> p.id then -- başvurmamış üye: listeye değil, teklife
      tk := tk || secilen[i]; tks := tks || i;
    else
      insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, atama_sira, atama_ekleme)$a$),
    (25, 'public.parti_aday_ata', $a$  return public.parti_aday_il(p_tur, il.id);$a$, $a$  perform oyun._aday_teklif_esitle(p, pa, s, il.id, tk, tks, t);
  return public.parti_aday_il(p_tur, il.id);$a$)
  ) v(no, f, eski, yeni) order by no loop
    r.f := case when r.f = 'public.sonuclandir' and to_regproc(r.f) is null then 'oyun.sonuclandir' else r.f end;
    d := pg_get_functiondef(to_regproc(r.f)::oid);
    continue when position(r.yeni in d) > 0;
    if (length(d) - length(replace(d, r.eski, ''))) / length(r.eski) <> 1 then raise exception 'yama % (%): eşleşme bir tane değil', r.no, r.f; end if;
    y := replace(d, r.eski, r.yeni);
    if p_yedek and not exists (select 1 from bakim.fonksiyon_yedek b where b.ad = r.f and b.aciklama = 'aday_teklif_kalici oncesi 25.12.2026') then
      insert into bakim.fonksiyon_yedek(ad, tanim, zaman, aciklama) values (r.f, d, now(), 'aday_teklif_kalici oncesi 25.12.2026'); end if;
    execute y; n := n + 1;
  end loop;
  return n;
end $yama$;
revoke all on function oyun._aday_teklif_yama(boolean) from public, anon, authenticated;

-- Kendisine gelen teklifi olan üye de "Adaylık teklifleri" düğmesini görür
create or replace function oyun.aday_teklif_acik(u uuid, pa oyun.partiler, t timestamptz) returns boolean
language sql stable set search_path to '' as $f$
  select (pa.kurulus_bit is null and exists (select 1 from oyun.secimler m where m.tur in ('mv','bel') and m.durum = 'bekliyor' and m.oy_bas > t
      and oyun.aday_teklif_yetkili(u, pa, m.tur) and oyun.aday_teklif_asama(m, oyun.aday_teklif_on(m), t) is not null))
    or exists (select 1 from oyun.aday_teklif q where q.hedef = u and q.son_tarih > t and (q.durum = 'bekliyor' or (q.durum = 'kabul' and not q.yerlesti)))
$f$;
revoke all on function oyun.aday_teklif_acik(uuid, oyun.partiler, timestamptz) from public, anon, authenticated;

select oyun._aday_teklif_yama(exists (select 1 from pg_tables where schemaname = 'bakim' and tablename = 'fonksiyon_yedek'));
drop function oyun._aday_teklif_yama(boolean);
