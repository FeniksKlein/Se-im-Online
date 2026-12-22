-- 2026.12.22-10 · YILIN ENLERİ ÖDÜL GECESİ (Ercan: "Yayına al bunları… kategorileri ben seçeceğim… Kürsü paylaşımı otomatik en çok beğeni alan 5 seçenek arasından seçilsin")
-- Yılda bir kez: oyuncular dal dal aday gösterir › en çok gösterilen 3 isim finale kalır › herkes dal başına 1 oy verir ›
-- 31 Aralık akşamı dallar 2 dakikada bir sırayla açıklanır. Ödül PARA DEĞİL: kalıcı rozet (oyun.arena_odul) + Siyaset Müzesi kaydı.
--  • Yeni tablolar oyun.ye_*; mevcut oyuncu verisine dokunulmaz (rozet yalnız tören sonunda kazananlara eklenir).
--  • Kürsü dalında aday gösterme yok: yılın en çok beğenilen 5 paylaşımı finalist olur.
--  • Katılım şartı: hesap en az 24 saatlik + aynı cihazdan aynı dalda tek kişi (Siyaset Yarışması'ndaki "gerçekten kullanılan cihaz" kuralı).
--  • Sonuçlar törene kadar GİZLİ; dal, açıklanma saatinden önce hiçbir çağrıda oy sayısı döndürmez.
--  • Yük: Gündem kartı tek hafif çağrı (yilin_enleri_durum); ayrıntının herkese ortak kısmı oyun.genel_onbellek'te (törende 4 sn, diğer zaman 20 sn).
--  • Zamanlayıcı adımı ye (1 dk): bildirimler, finalist belirleme, sayım, açıklanan dalın haberi + rozeti.

create table if not exists oyun.ye_etkinlik (
  id bigserial primary key,
  yil integer not null unique,
  ad text not null,
  aday_bas timestamptz not null,
  aday_bit timestamptz not null,
  oy_bas timestamptz not null,
  oy_bit timestamptz not null,
  toren timestamptz not null,
  dal_ara_sn integer not null default 120 check (dal_ara_sn between 30 and 900),
  kapanis timestamptz not null,
  min_hesap_saat integer not null default 24,
  cikis_gun integer not null default 30,
  aday_bildirildi boolean not null default false,
  finalist_tamam boolean not null default false,
  oy_bildirildi boolean not null default false,
  sonuc_hesap boolean not null default false,
  toren_hatir boolean not null default false,
  odul_tamam boolean not null default false,
  iptal boolean not null default false,
  olusturma timestamptz not null default now(),
  check (aday_bas < aday_bit and aday_bit <= oy_bas and oy_bas < oy_bit and oy_bit <= toren and toren < kapanis)
);

create table if not exists oyun.ye_dal (
  etkinlik_id bigint not null references oyun.ye_etkinlik(id),
  kod text not null,
  sira smallint not null,               -- törende açıklanma sırası (1 = ilk açıklanan)
  ad text not null,
  aciklama text not null,
  tur text not null check (tur in ('oyuncu','gazete','tv','kitap','dernek','kursu')),
  kural text not null default 'herkes',  -- oyuncu dallarında kim aday gösterilebilir (oyun.ye_oyuncu_uygun)
  finalist smallint not null default 3 check (finalist between 2 and 6),
  aciklandi boolean not null default false,
  primary key (etkinlik_id, kod),
  unique (etkinlik_id, sira)
);

create table if not exists oyun.ye_oneri (
  etkinlik_id bigint not null,
  dal text not null,
  user_id uuid not null,
  hedef text not null,
  ad text,
  zaman timestamptz not null default now(),
  primary key (etkinlik_id, dal, user_id),
  foreign key (etkinlik_id, dal) references oyun.ye_dal(etkinlik_id, kod)
);
create index if not exists ye_oneri_user on oyun.ye_oneri (user_id, etkinlik_id);
create index if not exists ye_oneri_hedef on oyun.ye_oneri (etkinlik_id, dal, hedef);

create table if not exists oyun.ye_aday (
  id bigserial primary key,
  etkinlik_id bigint not null,
  dal text not null,
  hedef text not null,
  ad text not null,
  alt text,
  metin text,
  sahip uuid,
  oneri integer not null default 0,
  sira smallint not null,
  oy integer,
  sonuc_sira smallint,
  unique (etkinlik_id, dal, hedef),
  foreign key (etkinlik_id, dal) references oyun.ye_dal(etkinlik_id, kod)
);

create table if not exists oyun.ye_oy (
  etkinlik_id bigint not null,
  dal text not null,
  user_id uuid not null,
  aday_id bigint not null references oyun.ye_aday(id),
  zaman timestamptz not null default now(),
  primary key (etkinlik_id, dal, user_id)
);
create index if not exists ye_oy_user on oyun.ye_oy (user_id, etkinlik_id);
create index if not exists ye_oy_aday on oyun.ye_oy (aday_id);

create table if not exists oyun.ye_alkis (
  etkinlik_id bigint not null,
  dal text not null,
  user_id uuid not null,
  zaman timestamptz not null default now(),
  primary key (etkinlik_id, dal, user_id)
);

alter table oyun.ye_etkinlik enable row level security;
alter table oyun.ye_dal enable row level security;
alter table oyun.ye_oneri enable row level security;
alter table oyun.ye_aday enable row level security;
alter table oyun.ye_oy enable row level security;
alter table oyun.ye_alkis enable row level security;
revoke all on oyun.ye_etkinlik, oyun.ye_dal, oyun.ye_oneri, oyun.ye_aday, oyun.ye_oy, oyun.ye_alkis from public, anon, authenticated;

-- Gösterilecek etkinlik: aday göstermeye 3 gün kala "yakında", kapanışa kadar.
create or replace function oyun.ye_gecerli()
 returns oyun.ye_etkinlik language sql stable security definer set search_path to ''
as $f$
  select e.* from oyun.ye_etkinlik e
   where not e.iptal and e.aday_bas - interval '3 days' <= oyun.simdi() and e.kapanis > oyun.simdi()
   order by e.toren limit 1
$f$;

create or replace function oyun.ye_evre(e oyun.ye_etkinlik, t timestamptz)
 returns text language sql stable security definer set search_path to ''
as $f$
  select case
    when t < e.aday_bas then 'yakinda'
    when t < e.aday_bit then 'aday'
    when t < e.oy_bas or not e.finalist_tamam then 'ara'
    when t < e.oy_bit then 'oy'
    when t < e.toren or not e.sonuc_hesap then 'bekle'
    when t < e.toren + make_interval(secs => ((select count(*) from oyun.ye_dal d where d.etkinlik_id = e.id) + 1) * e.dal_ara_sn) then 'toren'
    else 'bitti' end
$f$;

-- Oyuncu dallarında kim aday gösterilebilir.
create or replace function oyun.ye_oyuncu_uygun(p_kural text, u uuid, e oyun.ye_etkinlik)
 returns boolean language sql stable security definer set search_path to ''
as $f$
  select case p_kural
    when 'herkes' then true
    when 'gb' then exists (select 1 from oyun.partiler pt where pt.gb = u and not coalesce(pt.kapali, false))
                or exists (select 1 from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id where k.user_id = u and s.tur = 'kurultay')
    when 'mv' then exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur = 'mv')
    when 'bel' then exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur = 'bel')
    when 'bakan' then exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur = 'bakan')
    when 'muhalefet' then u is distinct from oyun.cb_kim()
                and not exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur in ('cb', 'bakan', 'cb_yardimcisi'))
                and coalesce((select pr.parti_id from oyun.profiller pr where pr.id = u), -1)
                    is distinct from coalesce((select pr.parti_id from oyun.profiller pr where pr.id = oyun.cb_kim()), -2)
    when 'is_insani' then exists (select 1 from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id where o.user_id = u and s.aktif and o.pay >= 25)
    when 'avukat' then exists (select 1 from oyun.avukat_ruhsat a where a.user_id = u and a.durum = 'aktif')
    when 'cikis' then exists (select 1 from oyun.profiller pr where pr.id = u and pr.olusturma >= e.toren - make_interval(days => e.cikis_gun))
    else false end
$f$;

-- Bir hedefi (oyuncu, gazete, kanal, kitap, dernek) çözer; geçersizse satır dönmez.
create or replace function oyun.ye_hedef(p_tur text, p_kural text, p_hedef text, e oyun.ye_etkinlik)
 returns table(ad text, alt text, sahip uuid) language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid; n bigint;
begin
  if p_tur = 'oyuncu' then
    begin u := p_hedef::uuid; exception when others then return; end;
    return query
      select oyun.gorunen_ad(pr.id),
             concat_ws(' · ', coalesce((select pt.kisa from oyun.partiler pt where pt.id = pr.parti_id), 'Bağımsız'), (select i.ad from oyun.iller i where i.id = pr.il_id)),
             pr.id
        from oyun.profiller pr
       where pr.id = u and not pr.yasakli and oyun.ye_oyuncu_uygun(p_kural, pr.id, e);
    return;
  end if;
  begin n := p_hedef::bigint; exception when others then return; end;
  if p_tur = 'gazete' then
    return query select g.ad, 'Gazete · sahibi ' || oyun.gorunen_ad(g.sahip), g.sahip from oyun.oyuncu_gazeteleri g where g.id = n and g.aktif;
  elsif p_tur = 'tv' then
    return query select k.ad, 'TV kanalı · sahibi ' || oyun.gorunen_ad(k.sahip), k.sahip from oyun.tv_kanal k where k.id = n and k.aktif;
  elsif p_tur = 'kitap' then
    return query select b.baslik, 'Yazarı ' || oyun.gorunen_ad(b.yazar), b.yazar from oyun.uc_kitap b where b.id = n and b.durum = 'yayinda';
  elsif p_tur = 'dernek' then
    return query select d.ad, concat_ws(' · ', 'Dernek', nullif(btrim(d.alan), '')), d.baskan from oyun.dernekler d where d.id = n and not coalesce(d.kapali, false);
  end if;
end $f$;

-- Hesabın gerçekten kullandığı cihazlar (Siyaset Yarışması kuralıyla aynı: son 14 günde en az 2 giriş ya da en son kullanılan cihaz).
create or replace function oyun.ye_cihazlar(u uuid, t timestamptz)
 returns setof text language sql stable security definer set search_path to ''
as $f$
  select x.cihaz
    from oyun.oturumlar x
   where x.user_id = u and coalesce(x.cihaz, '') <> '' and x.cihaz is distinct from x.iz
   group by x.cihaz
  having sum(case when x.son >= t - interval '14 days' then x.sayi else 0 end) >= 2
      or x.cihaz = (select o.cihaz from oyun.oturumlar o
                     where o.user_id = u and coalesce(o.cihaz, '') <> '' and o.cihaz is distinct from o.iz
                     order by o.son desc limit 1)
$f$;

-- Katılım engeli: hesap yaşı + aynı cihazdan aynı dalda başka hesap. p_tablo: 'oneri' | 'oy'.
create or replace function oyun.ye_engel(p oyun.profiller, e oyun.ye_etkinlik, p_tablo text, p_dal text)
 returns text language plpgsql stable security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); benim text[]; r record; var boolean;
begin
  if p.olusturma > t - make_interval(hours => e.min_hesap_saat) then
    return format('Yılın Enleri''ne katılmak için hesabın en az %s saatlik olmalı. Hesabın %s itibarıyla hazır.',
                  e.min_hesap_saat, to_char((p.olusturma + make_interval(hours => e.min_hesap_saat)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'));
  end if;
  if exists (select 1 from oyun.hesap_onay h where h.user_id = p.id) then return null; end if;
  select array_agg(c) into benim from oyun.ye_cihazlar(p.id, t) c;
  if benim is null then return null; end if;
  for r in select distinct y.user_id from oyun.oturumlar y where y.cihaz = any (benim) and y.user_id <> p.id loop
    if p_tablo = 'oy' then
      var := exists (select 1 from oyun.ye_oy o where o.etkinlik_id = e.id and o.dal = p_dal and o.user_id = r.user_id);
    else
      var := exists (select 1 from oyun.ye_oneri o where o.etkinlik_id = e.id and o.dal = p_dal and o.user_id = r.user_id);
    end if;
    if var and exists (select 1 from oyun.ye_cihazlar(r.user_id, t) c where c = any (benim)) then
      return case when p_tablo = 'oy' then 'Bu cihazdan başka bir hesap bu dalda oy kullandı. Her cihazdan bir kişi oy verebilir.'
                  else 'Bu cihazdan başka bir hesap bu dalda aday gösterdi. Her cihazdan bir kişi aday gösterebilir.' end;
    end if;
  end loop;
  return null;
end $f$;

-- Herkese ortak ayrıntı (önbellekli). Açıklanmamış dalda oy sayısı ASLA dönmez.
create or replace function oyun.ye_ortak(e oyun.ye_etkinlik)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); a text := 'ye:ortak:' || e.id; r jsonb; n int;
begin
  r := oyun.onbellek_oku(a);
  if r is not null then return r; end if;
  select count(*) into n from oyun.ye_dal where etkinlik_id = e.id;
  select jsonb_build_object(
    'oy_veren', (select count(distinct o.user_id) from oyun.ye_oy o where o.etkinlik_id = e.id),
    'oneren', (select count(distinct o.user_id) from oyun.ye_oneri o where o.etkinlik_id = e.id),
    'dallar', coalesce(jsonb_agg(x.j order by x.sira), '[]'::jsonb)) into r
  from (
    select d.sira, jsonb_build_object(
        'kod', d.kod, 'sira', d.sira, 'ad', d.ad, 'aciklama', d.aciklama, 'tur', d.tur, 'kural', d.kural, 'finalist', d.finalist,
        'acik_at', z.at, 'acik', z.acik,
        'alkis', (select count(*) from oyun.ye_alkis k where k.etkinlik_id = e.id and k.dal = d.kod),
        'toplam', case when z.acik then (select coalesce(sum(y.oy), 0) from oyun.ye_aday y where y.etkinlik_id = e.id and y.dal = d.kod) end,
        'adaylar', case when e.finalist_tamam then (
            select coalesce(jsonb_agg(
                     jsonb_build_object('id', y.id, 'ad', y.ad, 'alt', y.alt, 'metin', y.metin)
                     || case when z.acik then jsonb_build_object('oy', coalesce(y.oy, 0), 'sonuc', y.sonuc_sira) else '{}'::jsonb end
                     order by case when z.acik then y.sonuc_sira::int when d.tur = 'kursu' then y.sira::int else 0 end, md5(y.id::text)), '[]'::jsonb)
              from oyun.ye_aday y where y.etkinlik_id = e.id and y.dal = d.kod) end) j
      from oyun.ye_dal d
      cross join lateral (select e.toren + make_interval(secs => d.sira * e.dal_ara_sn) as at,
                                 e.sonuc_hesap and t >= e.toren + make_interval(secs => d.sira * e.dal_ara_sn) as acik) z
     where d.etkinlik_id = e.id) x;
  perform oyun.onbellek_yaz(a, r, case when t >= e.toren - interval '2 minutes' and t < e.toren + make_interval(secs => (n + 2) * e.dal_ara_sn)
                                       then interval '4 seconds' else interval '20 seconds' end);
  return r;
end $f$;

-- Gündem kartı: hafif tek çağrı.
create or replace function public.yilin_enleri_durum()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik; n int;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  e := oyun.ye_gecerli();
  if e.id is null then return jsonb_build_object('var', false, 'simdi', t); end if;
  select count(*) into n from oyun.ye_dal d where d.etkinlik_id = e.id;
  return jsonb_build_object('var', true, 'id', e.id, 'yil', e.yil, 'ad', e.ad, 'simdi', t, 'evre', oyun.ye_evre(e, t),
    'aday_bas', e.aday_bas, 'aday_bit', e.aday_bit, 'oy_bas', e.oy_bas, 'oy_bit', e.oy_bit, 'toren', e.toren,
    'toren_bit', e.toren + make_interval(secs => (n + 1) * e.dal_ara_sn), 'kapanis', e.kapanis, 'dal_ara_sn', e.dal_ara_sn,
    'dal_sayi', n,
    'oneri_dal', (select count(*) from oyun.ye_dal d where d.etkinlik_id = e.id and d.tur <> 'kursu'),
    'oneri', (select count(*) from oyun.ye_oneri o where o.user_id = u and o.etkinlik_id = e.id),
    'oy', (select count(*) from oyun.ye_oy o where o.user_id = u and o.etkinlik_id = e.id),
    'oy_dal', (select count(distinct y.dal) from oyun.ye_aday y where y.etkinlik_id = e.id));
end $f$;

-- Etkinlik ekranı: ortak kısım + oyuncunun kendi önerileri, oyları, alkışları.
create or replace function public.yilin_enleri_detay()
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik; p oyun.profiller; ozet jsonb;
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  ozet := public.yilin_enleri_durum();
  if not (ozet ->> 'var')::boolean then return ozet; end if;
  e := oyun.ye_gecerli();
  select * into p from oyun.profiller where id = u;
  return ozet || oyun.ye_ortak(e) || jsonb_build_object('benim', jsonb_build_object(
    'oneri', (select coalesce(jsonb_object_agg(o.dal, jsonb_build_object('hedef', o.hedef, 'ad', o.ad)), '{}'::jsonb)
                from oyun.ye_oneri o where o.user_id = u and o.etkinlik_id = e.id),
    'oy', (select coalesce(jsonb_object_agg(o.dal, o.aday_id), '{}'::jsonb) from oyun.ye_oy o where o.user_id = u and o.etkinlik_id = e.id),
    'alkis', (select coalesce(jsonb_agg(k.dal), '[]'::jsonb) from oyun.ye_alkis k where k.user_id = u and k.etkinlik_id = e.id),
    'engel', case when p.id is null then 'Önce profilini oluştur.'
                  when p.olusturma > t - make_interval(hours => e.min_hesap_saat)
                  then format('Katılmak için hesabın en az %s saatlik olmalı. Hesabın %s itibarıyla hazır.', e.min_hesap_saat,
                              to_char((p.olusturma + make_interval(hours => e.min_hesap_saat)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')) end));
end $f$;

-- Aday gösterme penceresindeki arama.
create or replace function public.yilin_enleri_ara(p_dal text, p_q text default '')
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); e oyun.ye_etkinlik := oyun.ye_gecerli(); d oyun.ye_dal;
  q text := oyun.arama_katla(left(btrim(regexp_replace(coalesce(p_q, ''), '^@+|\s+', ' ', 'g')), 40)); r jsonb;
begin
  if u is null or not exists (select 1 from oyun.profiller pr where pr.id = u and not pr.yasakli) then raise exception 'Oyuncu oturumu gerekli.'; end if;
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  select * into d from oyun.ye_dal where etkinlik_id = e.id and kod = p_dal;
  if d.kod is null or d.tur = 'kursu' then raise exception 'Bu dalda aday gösterilmez.'; end if;
  if d.tur = 'oyuncu' then
    if length(q) < 2 and d.kural not in ('gb', 'bel', 'bakan') then return jsonb_build_object('liste', '[]'::jsonb, 'yaz', true); end if;
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.sira, lower(x.ad)), '[]'::jsonb) into r from (
      select pr.id, oyun.gorunen_ad(pr.id) as ad,
             concat_ws(' · ', coalesce((select pt.kisa from oyun.partiler pt where pt.id = pr.parti_id), 'Bağımsız'), (select i.ad from oyun.iller i where i.id = pr.il_id)) as alt,
             case when q = '' then 3
                  when oyun.arama_katla(pr.kad) = q or oyun.arama_katla(pr.ad_soyad) = q then 0
                  when oyun.arama_katla(pr.kad) like q || '%' or oyun.arama_katla(pr.ad_soyad) like q || '%' then 1 else 2 end as sira
        from oyun.profiller pr
       where not pr.yasakli
         and (q = '' or position(q in oyun.arama_katla(pr.kad)) > 0 or position(q in oyun.arama_katla(pr.ad_soyad)) > 0)
         and oyun.ye_oyuncu_uygun(d.kural, pr.id, e)
       order by 4, lower(coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad))
       limit 25) x;
  elsif d.tur = 'gazete' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.ad), '[]'::jsonb) into r from (
      select g.id, g.ad, 'Sahibi ' || oyun.gorunen_ad(g.sahip) as alt from oyun.oyuncu_gazeteleri g
       where g.aktif and (q = '' or position(q in oyun.arama_katla(g.ad)) > 0) order by g.ad limit 40) x;
  elsif d.tur = 'tv' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.ad), '[]'::jsonb) into r from (
      select k.id, k.ad, 'Sahibi ' || oyun.gorunen_ad(k.sahip) as alt from oyun.tv_kanal k
       where k.aktif and (q = '' or position(q in oyun.arama_katla(k.ad)) > 0) order by k.ad limit 40) x;
  elsif d.tur = 'kitap' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.satilan desc, x.ad), '[]'::jsonb) into r from (
      select b.id, b.baslik as ad, 'Yazarı ' || oyun.gorunen_ad(b.yazar) as alt, coalesce(b.satilan, 0) as satilan from oyun.uc_kitap b
       where b.durum = 'yayinda' and (q = '' or position(q in oyun.arama_katla(b.baslik)) > 0)
       order by coalesce(b.satilan, 0) desc, b.baslik limit 25) x;
  elsif d.tur = 'dernek' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.ad), '[]'::jsonb) into r from (
      select k.id, k.ad, nullif(btrim(k.alan), '') as alt from oyun.dernekler k
       where not coalesce(k.kapali, false) and (q = '' or position(q in oyun.arama_katla(k.ad)) > 0) order by k.ad limit 40) x;
  end if;
  return jsonb_build_object('liste', coalesce(r, '[]'::jsonb), 'yaz', false);
end $f$;

-- Aday göster (aday gösterme süresince değiştirilebilir).
create or replace function public.yilin_enleri_oner(p_dal text, p_hedef text)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik := oyun.ye_gecerli(); d oyun.ye_dal; h record; engel text;
begin
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  if t < e.aday_bas then raise exception 'Aday gösterme % tarihinde başlıyor.', to_char(e.aday_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  if t >= e.aday_bit then raise exception 'Aday gösterme süresi doldu.'; end if;
  select * into d from oyun.ye_dal where etkinlik_id = e.id and kod = p_dal;
  if d.kod is null then raise exception 'Dal bulunamadı.'; end if;
  if d.tur = 'kursu' then raise exception 'Bu dalda adaylar kendiliğinden belirlenir: yılın en çok beğenilen paylaşımları.'; end if;
  engel := oyun.ye_engel(p, e, 'oneri', d.kod);
  if engel is not null then raise exception '%', engel; end if;
  select * into h from oyun.ye_hedef(d.tur, d.kural, p_hedef, e);
  if h.ad is null then raise exception 'Bu aday bu dalda gösterilemez.'; end if;
  insert into oyun.ye_oneri (etkinlik_id, dal, user_id, hedef, ad, zaman) values (e.id, d.kod, p.id, btrim(p_hedef), h.ad, t)
    on conflict (etkinlik_id, dal, user_id) do update set hedef = excluded.hedef, ad = excluded.ad, zaman = excluded.zaman;
  return jsonb_build_object('tamam', true, 'dal', d.kod, 'hedef', btrim(p_hedef), 'ad', h.ad, 'alt', h.alt);
end $f$;

-- Oy ver (dal başına 1 oy, değiştirilemez).
create or replace function public.yilin_enleri_oyla(p_dal text, p_aday bigint)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik := oyun.ye_gecerli(); y oyun.ye_aday; engel text;
begin
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  if t < e.oy_bas or not e.finalist_tamam then raise exception 'Oylama % tarihinde başlıyor.', to_char(e.oy_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  if t >= e.oy_bit then raise exception 'Oylama kapandı.'; end if;
  select * into y from oyun.ye_aday where id = p_aday and etkinlik_id = e.id and dal = p_dal;
  if y.id is null then raise exception 'Aday bulunamadı.'; end if;
  engel := oyun.ye_engel(p, e, 'oy', p_dal);
  if engel is not null then raise exception '%', engel; end if;
  insert into oyun.ye_oy (etkinlik_id, dal, user_id, aday_id, zaman) values (e.id, p_dal, p.id, y.id, t)
    on conflict (etkinlik_id, dal, user_id) do nothing;
  if not found then raise exception 'Bu dalda oyunu zaten kullandın.'; end if;
  return jsonb_build_object('tamam', true, 'dal', p_dal, 'aday', y.id);
end $f$;

-- Alkış: yalnız açıklanmış dalda, kişi başı dal başına bir kez.
create or replace function public.yilin_enleri_alkisla(p_dal text)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); e oyun.ye_etkinlik := oyun.ye_gecerli(); d oyun.ye_dal;
begin
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  select * into d from oyun.ye_dal where etkinlik_id = e.id and kod = p_dal;
  if d.kod is null then raise exception 'Dal bulunamadı.'; end if;
  if not e.sonuc_hesap or t < e.toren + make_interval(secs => d.sira * e.dal_ara_sn) then raise exception 'Bu ödül henüz açıklanmadı.'; end if;
  insert into oyun.ye_alkis (etkinlik_id, dal, user_id, zaman) values (e.id, d.kod, p.id, t) on conflict do nothing;
  return jsonb_build_object('tamam', true, 'dal', d.kod,
    'alkis', (select count(*) from oyun.ye_alkis k where k.etkinlik_id = e.id and k.dal = d.kod));
end $f$;

-- Siyaset Müzesi için arşiv: açıklanmış bütün ödüller, yıl yıl.
create or replace function public.yilin_enleri_arsiv()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'Oturum gerekli'; end if;
  return jsonb_build_object('yillar', (
    select coalesce(jsonb_agg(jsonb_build_object('yil', e.yil, 'ad', e.ad, 'toren', e.toren, 'oduller', (
        select coalesce(jsonb_agg(jsonb_build_object('dal', d.ad, 'kod', d.kod, 'tur', d.tur, 'kazanan', y.ad, 'alt', y.alt, 'metin', y.metin, 'oy', y.oy,
                 'toplam', (select coalesce(sum(z.oy), 0) from oyun.ye_aday z where z.etkinlik_id = e.id and z.dal = d.kod)) order by d.sira desc), '[]'::jsonb)
          from oyun.ye_dal d join oyun.ye_aday y on y.etkinlik_id = d.etkinlik_id and y.dal = d.kod and y.sonuc_sira = 1
         where d.etkinlik_id = e.id and d.aciklandi)) order by e.yil desc), '[]'::jsonb)
      from oyun.ye_etkinlik e
     where not e.iptal and e.sonuc_hesap and exists (select 1 from oyun.ye_dal d where d.etkinlik_id = e.id and d.aciklandi)));
end $f$;

-- Finalistleri belirle: dal başına en çok gösterilen N hedef (eşitlikte ilk gösterilen); Kürsü'de yılın en çok beğenilen N paylaşımı.
create or replace function oyun.ye_finalist(p_etkinlik bigint)
 returns void language plpgsql security definer set search_path to ''
as $f$
declare e oyun.ye_etkinlik; d oyun.ye_dal; r record; h record; sayac int; yil_bas timestamptz;
begin
  select * into e from oyun.ye_etkinlik where id = p_etkinlik for update;
  if e.id is null or e.finalist_tamam then return; end if;
  yil_bas := make_timestamptz(e.yil, 1, 1, 0, 0, 0, 'Europe/Istanbul');
  for d in select * from oyun.ye_dal where etkinlik_id = e.id order by sira loop
    sayac := 0;
    if d.tur = 'kursu' then
      for r in select a.id, a.user_id, a.metin, a.kurum_ad, s.n
                 from (select b.akis_id, count(*) n from oyun.akis_begeni b where b.zaman < e.aday_bit group by b.akis_id) s
                 join oyun.akis a on a.id = s.akis_id
                 join oyun.profiller pr on pr.id = a.user_id
                where not coalesce(a.gizli, false) and a.yanit_id is null and not pr.yasakli
                  and a.zaman >= yil_bas and a.zaman < e.aday_bit
                order by s.n desc, a.zaman limit d.finalist loop
        sayac := sayac + 1;
        insert into oyun.ye_aday (etkinlik_id, dal, hedef, ad, alt, metin, sahip, oneri, sira)
        values (e.id, d.kod, r.id::text, coalesce(nullif(btrim(r.kurum_ad), ''), oyun.gorunen_ad(r.user_id)), r.n || ' beğeni', left(r.metin, 400), r.user_id, r.n, sayac)
        on conflict (etkinlik_id, dal, hedef) do nothing;
      end loop;
    else
      for r in select o.hedef, count(*) n, min(o.zaman) ilk
                 from oyun.ye_oneri o join oyun.profiller pr on pr.id = o.user_id
                where o.etkinlik_id = e.id and o.dal = d.kod and not pr.yasakli
                group by o.hedef order by count(*) desc, min(o.zaman) loop
        exit when sayac >= d.finalist;
        select * into h from oyun.ye_hedef(d.tur, d.kural, r.hedef, e);
        continue when h.ad is null;
        sayac := sayac + 1;
        insert into oyun.ye_aday (etkinlik_id, dal, hedef, ad, alt, sahip, oneri, sira)
        values (e.id, d.kod, r.hedef, h.ad, h.alt, h.sahip, r.n, sayac)
        on conflict (etkinlik_id, dal, hedef) do nothing;
      end loop;
    end if;
  end loop;
  update oyun.ye_etkinlik set finalist_tamam = true where id = e.id;
end $f$;

-- Sayım: oy › (eşitlikte) aday gösterilme sayısı › finalist sırası.
create or replace function oyun.ye_sayim(p_etkinlik bigint)
 returns void language plpgsql security definer set search_path to ''
as $f$
declare e oyun.ye_etkinlik;
begin
  select * into e from oyun.ye_etkinlik where id = p_etkinlik for update;
  if e.id is null or e.sonuc_hesap or not e.finalist_tamam then return; end if;
  update oyun.ye_aday y set oy = s.n, sonuc_sira = s.rn
    from (select a.id, coalesce(c.n, 0) n,
                 row_number() over (partition by a.dal order by coalesce(c.n, 0) desc, a.oneri desc, a.sira) rn
            from oyun.ye_aday a
            left join (select o.aday_id, count(*) n from oyun.ye_oy o join oyun.profiller pr on pr.id = o.user_id
                        where o.etkinlik_id = e.id and not pr.yasakli group by o.aday_id) c on c.aday_id = a.id
           where a.etkinlik_id = e.id) s
   where y.id = s.id;
  update oyun.ye_etkinlik set sonuc_hesap = true where id = e.id;
end $f$;

create or replace function oyun.ye_aktife_bildir(p_metin text, t timestamptz)
 returns void language sql security definer set search_path to ''
as $f$
  insert into oyun.bildirimler (user_id, zaman, metin)
  select p.id, t, p_metin from oyun.profiller p where not p.yasakli and p.son_gorulme > t - interval '7 days'
$f$;

-- Zamanlayıcı (1 dk). Her adım bir kez (bayrak); etkinlik satırı kilitlenir, başka işçi atlar.
create or replace function oyun.ye_tick()
 returns void language plpgsql security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); e oyun.ye_etkinlik; d oyun.ye_dal; y oyun.ye_aday; toplam bigint; n int; kalan int; yuzde text;
begin
  for e in select * from oyun.ye_etkinlik where not iptal and not odul_tamam and aday_bas <= t order by id for update skip locked loop
    if not e.aday_bildirildi then
      if t < e.aday_bit then
        perform oyun.ye_aktife_bildir(format('🏆 %s başladı! Yılın siyasetçisi, gazetesi, belediye başkanı… %s dalda adayını göster: Gündem''in üstündeki Yılın Enleri kartına dokun. Aday gösterme %s akşamına kadar; ödüller 31 Aralık gecesi canlı törenle açıklanacak.',
                                             e.ad, (select count(*) from oyun.ye_dal x where x.etkinlik_id = e.id and x.tur <> 'kursu'),
                                             to_char((e.aday_bit - interval '1 minute') at time zone 'Europe/Istanbul', 'DD.MM')), t);
        begin
          insert into oyun.yayinlar (tur, gonderen, metin, zaman, unvan)
          values ('sistem', (select p.id from oyun.profiller p where p.yonetici order by p.olusturma limit 1),
                  format(E'🏆 %s\n\nYılın en iyilerini oyuncular seçiyor. Önce aday göster, sonra oy ver; kazananlar 31 Aralık gecesi canlı törenle açıklanacak, adları Siyaset Müzesi''ne yazılacak.\n\nGündem''in üstündeki Yılın Enleri kartına dokun.', e.ad),
                  t, 'Oyun Yönetimi');
        exception when others then null;
        end;
      end if;
      update oyun.ye_etkinlik set aday_bildirildi = true where id = e.id;
    end if;

    if not e.finalist_tamam and t >= e.aday_bit then
      perform oyun.ye_finalist(e.id);
      e.finalist_tamam := true;
    end if;

    if e.finalist_tamam and not e.oy_bildirildi and t >= e.oy_bas then
      if t < e.oy_bit then
        perform oyun.ye_aktife_bildir(format('🗳️ %s: adaylar belli oldu, oylama başladı! Her dalda 1 oy hakkın var. Gündem''in üstündeki Yılın Enleri kartından oyunu kullan. Oylama %s gece yarısı kapanıyor.',
                                             e.ad, to_char((e.oy_bit - interval '1 minute') at time zone 'Europe/Istanbul', 'DD.MM')), t);
      end if;
      update oyun.ye_etkinlik set oy_bildirildi = true where id = e.id;
    end if;

    if e.finalist_tamam and not e.sonuc_hesap and t >= e.oy_bit then
      perform oyun.ye_sayim(e.id);
      e.sonuc_hesap := true;
    end if;

    if not e.toren_hatir and t >= e.toren - interval '30 minutes' then
      if t < e.toren + interval '10 minutes' then
        perform oyun.ye_aktife_bildir(format('🏆 %s ödül töreni %s''da başlıyor! Ödüller birer birer canlı açıklanacak. Gündem''in üstündeki Yılın Enleri kartına dokun, töreni kaçırma.',
                                             e.ad, to_char(e.toren at time zone 'Europe/Istanbul', 'HH24:MI')), t);
      end if;
      update oyun.ye_etkinlik set toren_hatir = true where id = e.id;
    end if;

    if e.sonuc_hesap then
      for d in select * from oyun.ye_dal x where x.etkinlik_id = e.id and not x.aciklandi
                  and t >= e.toren + make_interval(secs => x.sira * e.dal_ara_sn) order by x.sira loop
        select * into y from oyun.ye_aday a where a.etkinlik_id = e.id and a.dal = d.kod and a.sonuc_sira = 1;
        if y.id is not null then
          select coalesce(sum(a.oy), 0) into toplam from oyun.ye_aday a where a.etkinlik_id = e.id and a.dal = d.kod;
          yuzde := replace(to_char(case when toplam > 0 then y.oy * 100.0 / toplam else 0 end, 'FM990.0'), '.', ',');
          begin
            perform oyun.olay('siyaset', format('🏆 YILIN ENLERİ %s · %s: %s (%%%s, %s oy)', e.yil, d.ad, y.ad, yuzde, y.oy), null::smallint, null::bigint, t);
          exception when others then null;
          end;
          if y.sahip is not null then
            insert into oyun.arena_odul (user_id, kod, ad, aciklama, donem, zaman)
            values (y.sahip, 'ye' || e.yil || '_' || d.kod, '🏆 ' || d.ad || ' ' || e.yil,
                    case when d.tur = 'oyuncu' then 'Yılın Enleri ' || e.yil || ' · oyuncuların oyuyla seçildi'
                         else y.ad || ' · Yılın Enleri ' || e.yil || ', oyuncuların oyuyla seçildi' end,
                    e.yil::text, t)
            on conflict (user_id, kod, donem) do nothing;
            perform oyun.bildir(y.sahip, format('🏆 Tebrikler! %s ödülü %s. Rozetin profiline eklendi, adın Siyaset Müzesi''ne yazıldı.',
                                               d.ad || ' ' || e.yil, case when d.tur = 'oyuncu' then 'senin' else '"' || y.ad || '" ile senin' end), t);
          end if;
        end if;
        update oyun.ye_dal set aciklandi = true where etkinlik_id = e.id and kod = d.kod;
      end loop;
      select count(*) into kalan from oyun.ye_dal x where x.etkinlik_id = e.id and not x.aciklandi;
      if kalan = 0 then update oyun.ye_etkinlik set odul_tamam = true where id = e.id; end if;
    end if;
  end loop;
end $f$;

-- 2026 etkinliği ve 14 dal (Ercan'ın seçtiği dallar). sira = törende açıklanma sırası; ekranda aday gösterme/oylamada ters sırayla (en büyük ödül üstte) gösterilir.
insert into oyun.ye_etkinlik (yil, ad, aday_bas, aday_bit, oy_bas, oy_bit, toren, dal_ara_sn, kapanis)
values (2026, 'Yılın Enleri 2026',
        '2026-12-23 10:00:00+03', '2026-12-27 00:00:00+03', '2026-12-27 10:00:00+03', '2026-12-31 00:00:00+03',
        '2026-12-31 21:30:00+03', 120, '2027-01-02 00:00:00+03')
on conflict (yil) do nothing;

insert into oyun.ye_dal (etkinlik_id, kod, sira, ad, aciklama, tur, kural, finalist)
select e.id, v.kod, v.sira, v.ad, v.aciklama, v.tur, v.kural, v.finalist
  from oyun.ye_etkinlik e,
  (values
    ('cikis',       1, 'Yılın Çıkışı',            'Son 30 günde oyuna katılıp en hızlı parlayan yeni oyuncu',        'oyuncu', 'cikis',     3),
    ('kursu',       2, 'Yılın Kürsü Paylaşımı',   'Yılın en çok beğenilen 5 Kürsü paylaşımı arasından',              'kursu',  'herkes',    5),
    ('kitap',       3, 'Yılın Kitabı',            'Yılın en iyi kitabı',                                             'kitap',  'herkes',    3),
    ('gazete',      4, 'Yılın Gazetesi',          'Yılın en iyi gazetesi',                                           'gazete', 'herkes',    3),
    ('tv',          5, 'Yılın TV Kanalı',         'Yılın en iyi TV kanalı',                                          'tv',     'herkes',    3),
    ('dernek',      6, 'Yılın Derneği',           'Yılın en etkili derneği',                                         'dernek', 'herkes',    3),
    ('avukat',      7, 'Yılın Avukatı',           'Ruhsatlı avukatlar arasından',                                    'oyuncu', 'avukat',    3),
    ('is_insani',   8, 'Yılın İş İnsanı',         'Şirket sahipleri arasından',                                      'oyuncu', 'is_insani', 3),
    ('belediye',    9, 'Yılın Belediye Başkanı',  'Bu yıl belediye başkanlığı yapanlar arasından',                   'oyuncu', 'bel',       3),
    ('milletvekili',10, 'Yılın Milletvekili',     'Bu yıl milletvekilliği yapanlar arasından',                       'oyuncu', 'mv',        3),
    ('bakan',      11, 'Yılın Bakanı',            'Bu yıl bakanlık yapanlar arasından',                              'oyuncu', 'bakan',     3),
    ('muhalefet',  12, 'Yılın Muhalefet Sesi',    'İktidar partisi ve kabine dışındaki oyuncular arasından',         'oyuncu', 'muhalefet', 3),
    ('genel_baskan',13, 'Yılın Genel Başkanı',    'Bu yıl bir partinin genel başkanlığını yapanlar arasından',       'oyuncu', 'gb',        3),
    ('siyasetci',  14, 'Yılın Siyasetçisi',       'Gecenin büyük ödülü: bütün oyuncular arasından',                  'oyuncu', 'herkes',    3)
  ) as v(kod, sira, ad, aciklama, tur, kural, finalist)
 where e.yil = 2026
on conflict (etkinlik_id, kod) do nothing;

insert into oyun.zamanlayici_adim (adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('yilin_enleri', 'select oyun.ye_tick()', 1, 0, 142, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = 1, aktif = true;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('ye_gecerli', 'ye_evre', 'ye_oyuncu_uygun', 'ye_hedef', 'ye_cihazlar', 'ye_engel', 'ye_ortak', 'ye_finalist', 'ye_sayim', 'ye_aktife_bildir', 'ye_tick'))
        or (n.nspname = 'public' and p.proname in ('yilin_enleri_durum', 'yilin_enleri_detay', 'yilin_enleri_ara', 'yilin_enleri_oner', 'yilin_enleri_oyla', 'yilin_enleri_alkisla', 'yilin_enleri_arsiv')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
  -- Yük kalkanı: yalnız okuyan çağrılar (oyuncuyu "az önce yazdı" saymasın).
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('yilin_enleri_durum', 'elle'), ('yilin_enleri_detay', 'elle'), ('yilin_enleri_ara', 'elle'), ('yilin_enleri_arsiv', 'elle')
    on conflict (ad) do nothing;
  end if;
end $yetki$;
