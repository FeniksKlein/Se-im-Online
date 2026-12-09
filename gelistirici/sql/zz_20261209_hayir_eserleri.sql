-- =====================================================================
--  09.12.2026 · 2026.12.09-16  HAYIR ESERLERİ (çeşme, kütüphane, aşevi, sağlık ocağı, okul, yurt, cami, anıt eser)
--  İstek (Ercan): oyuncuların para harcayabileceği kalıcı eserler; fiyatlar yüksek, iller başlığında kalıcı görünsün,
--  hesaplara rozet gelsin; vergi indirimi + il ekonomisine etki + fahri hemşehrilik; fiyat ve sert azlık kuralları.
--
--  · Para kimseye geçmez (oyundan çıkar). Fiyat = taban × il çarpanı (kişi başı GSYH'ye göre 0,70–1,60), 1.000 ₺'ye yuvarlı.
--  · Kontenjan: ilin nüfus bandına göre; cami ve yurt her ilde 1, okul en çok 2, anıt eser Türkiye genelinde 10.
--    Açık ortak kampanyalar kontenjandan yer tutar (aşırı satış olmaz). Kilit: il başına + anıt için ülke kilidi.
--  · Ortak kampanya: açan hedefin en az %10'unu koyar; 7 gün (okul/yurt/cami/anıt 14 gün). Dolunca eser kendiliğinden açılır;
--    adı ve rozeti en çok katkı verende; toplamın %10'unu veren diğerleri "Katkı" rozeti alır. Süre dolarsa para iade.
--  · Vergi (gerçek mevzuat, KVK 10/1-ç ve 10/1-c): okul, sağlık ocağı, yurt ve anıt eser (fakülte/hastane) bağışının tamamı;
--    cami, kütüphane, çeşme, aşevi bağışı kazancın %5'i sınırıyla şirket kurumlar vergisi matrahından düşülür.
--    Uygulama: eko_vergi_hareket'e düşen her 'kurumlar' satırında, şirketin ana ortağının hakkı varsa vergi farkı şirket
--    kasasına iade edilir, Hazine'den düşülür. Hak devredilemez; iade ödenen vergiyi aşamaz.
--  · İl etkisi: eser ilin talep endeksini artırır (o ildeki bütün işletmelerin sistem müşterisi satışı), il başına tavan +%10.
--  · Kalıcılık: eserler hiç silinmez; ad, oluşturulduğu andaki görünen ad + eser türüdür (serbest metin yok → moderasyon yükü yok).
--  · Rozet: profil (oyun.rozetler) + sohbet (magaza_rozetler 'he:' belirteci). Ayın Hayırseveri: önceki takvim ayının birincisi.
--  · Yük (binlerce oyuncu): eser/kampanya tabloları küçük; okuma dizinli; vergi tetikleyicisi hak yoksa tek dizin okumasıyla çıkar;
--    bakım işi 10 dakikada bir, en çok 100 kampanya.
-- =====================================================================

create table if not exists oyun.hayir_tur (
  kod text primary key,
  ad text not null,
  simge text not null,
  ek text not null,               -- eser adına eklenen sözcük: "Çeşmesi", "Camii"...
  taban numeric not null,
  vergi text not null check (vergi in ('tam', 'yuzde5')),
  etki numeric not null,          -- il talep endeksine katkı (0,01 = %1)
  k1 int not null, k2 int not null, k3 int not null, k4 int not null,   -- nüfus bandına göre il kontenjanı
  ulke_sinir int,                 -- Türkiye geneli sınır (anıt: 10)
  kampanya_gun int not null,
  rozet text not null,
  sira int not null
);
alter table oyun.hayir_tur enable row level security;

insert into oyun.hayir_tur (kod, ad, simge, ek, taban, vergi, etki, k1, k2, k3, k4, ulke_sinir, kampanya_gun, rozet, sira) values
  ('cesme',     'Çeşme',          '⛲', 'Çeşmesi',            150000,   'yuzde5', 0.002, 4, 6, 8, 12, null, 7,  'Çeşme Bağışçısı',   1),
  ('kutuphane', 'Kütüphane',      '📚', 'Kütüphanesi',        600000,   'yuzde5', 0.005, 2, 3, 4, 6,  null, 7,  'Kütüphane Kurucusu', 2),
  ('asevi',     'Aşevi',          '🍲', 'Aşevi',              1000000,  'yuzde5', 0.005, 1, 2, 3, 4,  null, 7,  'Aşevi Bağışçısı',   3),
  ('saglik',    'Sağlık ocağı',   '🏥', 'Sağlık Ocağı',       2000000,  'tam',    0.010, 1, 2, 3, 5,  null, 7,  'Sağlık Hayırseveri', 4),
  ('okul',      'Okul',           '🏫', 'Ortaokulu',          5000000,  'tam',    0.010, 2, 2, 2, 2,  null, 14, 'Okul Yaptıran',     5),
  ('yurt',      'Öğrenci yurdu',  '🛏️', 'Öğrenci Yurdu',      8000000,  'tam',    0.015, 1, 1, 1, 1,  null, 14, 'Yurt Bağışçısı',    6),
  ('cami',      'Cami',           '🕌', 'Camii',              10000000, 'yuzde5', 0.015, 1, 1, 1, 1,  null, 14, 'Cami Yaptıran',     7),
  ('anit',      'Anıt eser',      '🏛️', 'Fakültesi',          30000000, 'tam',    0.030, 1, 1, 1, 1,  10,   14, 'Anıt Eser Sahibi',  8)
on conflict (kod) do update set ad = excluded.ad, simge = excluded.simge, ek = excluded.ek, taban = excluded.taban,
  vergi = excluded.vergi, etki = excluded.etki, k1 = excluded.k1, k2 = excluded.k2, k3 = excluded.k3, k4 = excluded.k4,
  ulke_sinir = excluded.ulke_sinir, kampanya_gun = excluded.kampanya_gun, rozet = excluded.rozet, sira = excluded.sira;

create table if not exists oyun.hayir_eser (
  id bigserial primary key,
  il_id smallint not null,
  tur text not null references oyun.hayir_tur(kod),
  ad text not null,
  user_id uuid not null,          -- rozet ve ad sahibi
  tutar numeric not null,
  zaman timestamptz not null,
  il_sira int not null,           -- ilde bu türün kaçıncısı
  ulke_sira int not null,         -- Türkiye'de bu türün kaçıncısı
  kampanya_id bigint
);
create index if not exists hayir_eser_il_idx on oyun.hayir_eser (il_id, tur);
create index if not exists hayir_eser_kisi_idx on oyun.hayir_eser (user_id);
alter table oyun.hayir_eser enable row level security;

create table if not exists oyun.hayir_kampanya (
  id bigserial primary key,
  il_id smallint not null,
  tur text not null references oyun.hayir_tur(kod),
  acan uuid not null,
  hedef numeric not null,
  toplanan numeric not null default 0,
  bas timestamptz not null,
  bitis timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik', 'tamam', 'iade')),
  eser_id bigint
);
create index if not exists hayir_kampanya_acik_idx on oyun.hayir_kampanya (durum, bitis);
create index if not exists hayir_kampanya_il_idx on oyun.hayir_kampanya (il_id, tur) where durum = 'acik';
alter table oyun.hayir_kampanya enable row level security;

create table if not exists oyun.hayir_katki (
  id bigserial primary key,
  kampanya_id bigint not null references oyun.hayir_kampanya(id),
  user_id uuid not null,
  tutar numeric not null,
  zaman timestamptz not null
);
create index if not exists hayir_katki_kampanya_idx on oyun.hayir_katki (kampanya_id);
create index if not exists hayir_katki_kisi_idx on oyun.hayir_katki (user_id);
alter table oyun.hayir_katki enable row level security;

-- Kesinleşmiş bağış defteri (tek başına eser + tamamlanan kampanya katkıları). Rozet eşikleri ve "Ayın Hayırseveri" buradan.
create table if not exists oyun.hayir_bagis (
  id bigserial primary key,
  user_id uuid not null,
  eser_id bigint not null,
  tutar numeric not null,
  zaman timestamptz not null
);
create index if not exists hayir_bagis_kisi_idx on oyun.hayir_bagis (user_id);
create index if not exists hayir_bagis_zaman_idx on oyun.hayir_bagis (zaman);
alter table oyun.hayir_bagis enable row level security;

create table if not exists oyun.hayir_vergi_hak (
  user_id uuid primary key,
  tam numeric not null default 0,
  yuzde5 numeric not null default 0,
  iade_toplam numeric not null default 0
);
alter table oyun.hayir_vergi_hak enable row level security;

create table if not exists oyun.hayir_vergi_iade (
  id bigserial primary key,
  sirket_id bigint not null,
  user_id uuid not null,
  tutar numeric not null,
  zaman timestamptz not null,
  odendi timestamptz
);
create index if not exists hayir_vergi_iade_bekleyen_idx on oyun.hayir_vergi_iade (id) where odendi is null;
alter table oyun.hayir_vergi_iade enable row level security;

create table if not exists oyun.hayir_il (
  il_id smallint primary key,
  etki numeric not null default 0
);
alter table oyun.hayir_il enable row level security;

create table if not exists oyun.hayir_fahri (
  il_id smallint not null,
  user_id uuid not null,
  veren uuid not null,
  zaman timestamptz not null,
  primary key (il_id, user_id)
);
alter table oyun.hayir_fahri enable row level security;

-- ---------------------------------------------------------------------
-- Yardımcılar
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_band(p_il smallint) returns int
language sql stable security definer set search_path = '' as $$
  select coalesce((select case when e.nufus >= 4000000 then 4 when e.nufus >= 1500000 then 3 when e.nufus >= 300000 then 2 else 1 end
                     from oyun.il_ekonomi e where e.il_id = p_il), 2)
$$;

create or replace function oyun.hayir_carpan(p_il smallint) returns numeric
language sql stable security definer set search_path = '' as $$
  select coalesce((select round(greatest(0.7, least(1.6, power(e.gsyh_kisi_usd / 12000.0, 0.6))), 2)
                     from oyun.il_ekonomi e where e.il_id = p_il and e.gsyh_kisi_usd > 0), 1.0)
$$;

create or replace function oyun.hayir_fiyat(p_il smallint, p_tur text) returns numeric
language sql stable security definer set search_path = '' as $$
  select round(t.taban * oyun.hayir_carpan(p_il), -3) from oyun.hayir_tur t where t.kod = p_tur
$$;

create or replace function oyun.hayir_kontenjan(p_il smallint, p_tur text) returns int
language sql stable security definer set search_path = '' as $$
  select case oyun.hayir_band(p_il) when 1 then t.k1 when 2 then t.k2 when 3 then t.k3 else t.k4 end
  from oyun.hayir_tur t where t.kod = p_tur
$$;

-- ilde bu türden dolu yer (eser + açık kampanya)
create or replace function oyun.hayir_dolu(p_il smallint, p_tur text) returns int
language sql stable security definer set search_path = '' as $$
  select (select count(*) from oyun.hayir_eser e where e.il_id = p_il and e.tur = p_tur)::int
       + (select count(*) from oyun.hayir_kampanya k where k.il_id = p_il and k.tur = p_tur and k.durum = 'acik')::int
$$;

create or replace function oyun.hayir_ulke_dolu(p_tur text) returns int
language sql stable security definer set search_path = '' as $$
  select (select count(*) from oyun.hayir_eser e where e.tur = p_tur)::int
       + (select count(*) from oyun.hayir_kampanya k where k.tur = p_tur and k.durum = 'acik')::int
$$;

create or replace function oyun.hayir_gorunen(u uuid) returns text
language sql stable security definer set search_path = '' as $$
  select coalesce(nullif(btrim(p.ad_soyad), ''), p.kad) from oyun.profiller p where p.id = u
$$;

-- Yer kontrolü (kilit altında çağrılır)
create or replace function oyun.hayir_yer_kontrol(p_il smallint, p_tur text) returns void
language plpgsql security definer set search_path = '' as $$
declare t oyun.hayir_tur; il_ad text;
begin
  select * into t from oyun.hayir_tur where kod = p_tur;
  if t.kod is null then raise exception 'Böyle bir eser türü yok.'; end if;
  select ad into il_ad from oyun.iller where id = p_il;
  if il_ad is null then raise exception 'İl bulunamadı.'; end if;
  if oyun.hayir_dolu(p_il, p_tur) >= oyun.hayir_kontenjan(p_il, p_tur) then
    raise exception '% ilinde % kontenjanı dolu (% / %). Başka bir ilde yaptırabilirsin.', il_ad, lower(t.ad),
      oyun.hayir_dolu(p_il, p_tur), oyun.hayir_kontenjan(p_il, p_tur);
  end if;
  if t.ulke_sinir is not null and oyun.hayir_ulke_dolu(p_tur) >= t.ulke_sinir then
    raise exception 'Türkiye genelindeki % anıt eserin hepsi yapıldı ya da kampanyada. Yeni anıt eser açılamaz.', t.ulke_sinir;
  end if;
end $$;

-- Para yatırma ön şartları
create or replace function oyun.hayir_odeyebilir(p oyun.profiller) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if p.yasakli then raise exception 'Hesabın bu işlem için uygun değil.'; end if;
  perform oyun.takip_engel(p.id, 'hayır bağışı yapamazsın');
end $$;

-- İl etkisi önbelleği
create or replace function oyun.hayir_il_yenile(p_il smallint) returns void
language sql security definer set search_path = '' as $$
  insert into oyun.hayir_il (il_id, etki)
  select p_il, least(0.10, coalesce(sum(t.etki), 0)) from oyun.hayir_eser e join oyun.hayir_tur t on t.kod = e.tur where e.il_id = p_il
  on conflict (il_id) do update set etki = excluded.etki
$$;

-- Eseri aç: kayıt, defter, vergi hakkı, il etkisi, haber, il duyurusu, bildirim
create or replace function oyun.hayir_eser_ac(p_il smallint, p_tur text, p_sahip uuid, p_tutar numeric, p_kampanya bigint, t timestamptz)
returns bigint
language plpgsql security definer set search_path = '' as $$
declare tr oyun.hayir_tur; v_id bigint; v_ad text; il_ad text; isim text; isra int; usra int; r record; katki_say int := 0;
begin
  select * into tr from oyun.hayir_tur where kod = p_tur;
  select ad into il_ad from oyun.iller where id = p_il;
  isim := oyun.hayir_gorunen(p_sahip);
  v_ad := isim || ' ' || tr.ek;
  isra := (select count(*) from oyun.hayir_eser where il_id = p_il and tur = p_tur)::int + 1;
  usra := (select count(*) from oyun.hayir_eser where tur = p_tur)::int + 1;
  insert into oyun.hayir_eser (il_id, tur, ad, user_id, tutar, zaman, il_sira, ulke_sira, kampanya_id)
  values (p_il, p_tur, v_ad, p_sahip, p_tutar, t, isra, usra, p_kampanya) returning id into v_id;

  if p_kampanya is null then
    insert into oyun.hayir_bagis (user_id, eser_id, tutar, zaman) values (p_sahip, v_id, p_tutar, t);
    insert into oyun.hayir_vergi_hak (user_id, tam, yuzde5) values (p_sahip, case when tr.vergi = 'tam' then p_tutar else 0 end, case when tr.vergi = 'yuzde5' then p_tutar else 0 end)
      on conflict (user_id) do update set tam = oyun.hayir_vergi_hak.tam + excluded.tam, yuzde5 = oyun.hayir_vergi_hak.yuzde5 + excluded.yuzde5;
  else
    for r in select k.user_id, sum(k.tutar) tutar from oyun.hayir_katki k where k.kampanya_id = p_kampanya group by k.user_id loop
      katki_say := katki_say + 1;
      insert into oyun.hayir_bagis (user_id, eser_id, tutar, zaman) values (r.user_id, v_id, r.tutar, t);
      insert into oyun.hayir_vergi_hak (user_id, tam, yuzde5) values (r.user_id, case when tr.vergi = 'tam' then r.tutar else 0 end, case when tr.vergi = 'yuzde5' then r.tutar else 0 end)
        on conflict (user_id) do update set tam = oyun.hayir_vergi_hak.tam + excluded.tam, yuzde5 = oyun.hayir_vergi_hak.yuzde5 + excluded.yuzde5;
      if r.user_id <> p_sahip then
        perform oyun.bildir(r.user_id, format('Katkı verdiğin %s %s ilinde açıldı: %s. Katkın: %s ₺.', lower(tr.ad), il_ad, v_ad, oyun.tl(r.tutar)), t);
      end if;
    end loop;
  end if;

  perform oyun.hayir_il_yenile(p_il);
  perform oyun.ajans_yayinla('hayir_eser:' || v_id, 'yerel',
    'Yeni hayır eseri · ' || il_ad || ': ' || v_ad,
    isim || case when p_kampanya is null then '' else ' öncülüğünde ' || katki_say || ' hayırseverin katkısıyla' end
      || ' ' || il_ad || ' ilinde ' || lower(tr.ad) || ' yaptırıldı. Eser ilin kalıcı hayır eserleri arasına girdi.',
    v_ad || ' ' || to_char(t at time zone 'Europe/Istanbul', 'DD.MM.YYYY') || ' tarihinde ' || il_ad || ' ilinde hizmete açıldı. '
      || 'Toplam bedel ' || oyun.tl(p_tutar) || ' ₺. '
      || case when tr.ulke_sinir is not null then 'Bu, Türkiye''nin ' || usra || '. anıt eseri (en çok ' || tr.ulke_sinir || '). '
              else 'Bu, ' || il_ad || ' ilindeki ' || isra || '. ' || lower(tr.ad) || ' eseri. ' end
      || 'Eser, ilin hayır eserleri şeridinde kalıcı olarak yer alıyor.',
    case when p_tur = 'anit' then 88 when tr.sira >= 5 then 70 else 50 end, null, p_il, t);
  perform oyun.bm_il_bildir(p_il, format('%s %s ilinde açıldı: %s.', tr.simge || ' ' || tr.ad, il_ad, v_ad), t, p_sahip);
  perform oyun.bildir(p_sahip, format('Tebrikler! %s açıldı. Hesabına "%s %s" rozeti işlendi; il ekranında adın kalıcı olarak görünüyor.', v_ad, tr.simge, tr.rozet), t);
  return v_id;
end $$;

-- ---------------------------------------------------------------------
-- RPC: il ekranı (başlık şeridi + yaptırma paneli)
-- ---------------------------------------------------------------------
create or replace function public.hayir_il(p_il integer)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); il smallint := p_il::smallint; il_ad text; bel boolean := false;
begin
  select ad into il_ad from oyun.iller where id = il;
  if il_ad is null then raise exception 'İl bulunamadı.'; end if;
  if p.id is not null then
    bel := coalesce(p.yonetici, false) or exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'bel' and m.il_id = il
                                                   and m.bas <= oyun.simdi() and (m.bit is null or m.bit > oyun.simdi()));
  end if;
  return jsonb_build_object(
    'il', il, 'ad', il_ad, 'carpan', oyun.hayir_carpan(il), 'band', oyun.hayir_band(il),
    'etki', coalesce((select h.etki from oyun.hayir_il h where h.il_id = il), 0),
    'eserler', coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'tur', e.tur, 'simge', t.simge, 'tur_ad', t.ad, 'ad', e.ad,
                 'kad', pr.kad, 'zaman', e.zaman, 'tutar', e.tutar, 'il_sira', e.il_sira, 'ulke_sira', e.ulke_sira, 'ulke_sinir', t.ulke_sinir,
                 'ortak', e.kampanya_id is not null) order by t.sira desc, e.id)
               from oyun.hayir_eser e join oyun.hayir_tur t on t.kod = e.tur left join oyun.profiller pr on pr.id = e.user_id
               where e.il_id = il), '[]'::jsonb),
    'kampanyalar', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'tur', k.tur, 'simge', t.simge, 'tur_ad', t.ad,
                 'acan', oyun.hayir_gorunen(k.acan), 'acan_kad', pr.kad, 'hedef', k.hedef, 'toplanan', k.toplanan, 'bitis', k.bitis,
                 'katilimci', (select count(distinct x.user_id) from oyun.hayir_katki x where x.kampanya_id = k.id),
                 'benim', coalesce((select sum(x.tutar) from oyun.hayir_katki x where x.kampanya_id = k.id and x.user_id = p.id), 0)) order by k.bitis)
               from oyun.hayir_kampanya k join oyun.hayir_tur t on t.kod = k.tur left join oyun.profiller pr on pr.id = k.acan
               where k.il_id = il and k.durum = 'acik'), '[]'::jsonb),
    'turler', (select jsonb_agg(jsonb_build_object('kod', t.kod, 'ad', t.ad, 'simge', t.simge, 'rozet', t.rozet, 'fiyat', oyun.hayir_fiyat(il, t.kod),
                 'kontenjan', oyun.hayir_kontenjan(il, t.kod), 'dolu', oyun.hayir_dolu(il, t.kod), 'vergi', t.vergi, 'etki', t.etki,
                 'ulke_sinir', t.ulke_sinir, 'ulke_dolu', case when t.ulke_sinir is not null then oyun.hayir_ulke_dolu(t.kod) end,
                 'kampanya_gun', t.kampanya_gun) order by t.sira) from oyun.hayir_tur t),
    'fahri', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.hayir_gorunen(f.user_id), 'zaman', f.zaman) order by f.zaman)
               from oyun.hayir_fahri f join oyun.profiller pr on pr.id = f.user_id where f.il_id = il), '[]'::jsonb),
    'bel', bel,
    'ben', case when p.id is null then null else jsonb_build_object(
               'para', (select c.para from oyun.cuzdan c where c.user_id = p.id),
               'toplam', coalesce((select sum(b.tutar) from oyun.hayir_bagis b where b.user_id = p.id), 0),
               'vergi_tam', coalesce((select h.tam from oyun.hayir_vergi_hak h where h.user_id = p.id), 0),
               'vergi_yuzde5', coalesce((select h.yuzde5 from oyun.hayir_vergi_hak h where h.user_id = p.id), 0),
               'vergi_iade', coalesce((select h.iade_toplam from oyun.hayir_vergi_hak h where h.user_id = p.id), 0)) end);
end $$;

-- ---------------------------------------------------------------------
-- RPC: tek başına eser yaptır
-- ---------------------------------------------------------------------
create or replace function public.hayir_yaptir(p_il integer, p_tur text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); il smallint := p_il::smallint; f numeric; t timestamptz := oyun.simdi(); v_id bigint; tr oyun.hayir_tur;
begin
  perform oyun.hayir_odeyebilir(p);
  perform pg_advisory_xact_lock(hashtext('hayir_il'), il);
  if p_tur = 'anit' then perform pg_advisory_xact_lock(hashtext('hayir_anit'), 0); end if;
  perform oyun.hayir_yer_kontrol(il, p_tur);
  select * into tr from oyun.hayir_tur where kod = p_tur;
  f := oyun.hayir_fiyat(il, p_tur);
  perform oyun.para_islem(p.id, -f, 'hayir', left(tr.ad || ' bağışı (' || (select ad from oyun.iller where id = il) || ')', 170), t);
  v_id := oyun.hayir_eser_ac(il, p_tur, p.id, f, null, t);
  return jsonb_build_object('tamam', true, 'eser', v_id, 'tutar', f) || public.hayir_il(p_il);
end $$;

-- ---------------------------------------------------------------------
-- Kampanya: katkıyı işle, dolduysa eseri aç
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_katki_isle(p oyun.profiller, k oyun.hayir_kampanya, p_tutar numeric, t timestamptz)
returns numeric
language plpgsql security definer set search_path = '' as $$
declare m numeric; kalan numeric; tr oyun.hayir_tur; sahip uuid; v_id bigint; il_ad text;
begin
  select * into tr from oyun.hayir_tur where kod = k.tur;
  select ad into il_ad from oyun.iller where id = k.il_id;
  kalan := k.hedef - k.toplanan;
  m := least(round(coalesce(p_tutar, 0)), kalan);
  if m < least(10000, kalan) then raise exception 'Katkı en az % ₺ olmalı.', oyun.tl(least(10000, kalan)); end if;
  perform oyun.para_islem(p.id, -m, 'hayir', left(tr.ad || ' kampanyasına katkı (' || il_ad || ')', 170), t);
  insert into oyun.hayir_katki (kampanya_id, user_id, tutar, zaman) values (k.id, p.id, m, t);
  update oyun.hayir_kampanya set toplanan = toplanan + m where id = k.id;
  if k.toplanan + m >= k.hedef then
    select x.user_id into sahip from oyun.hayir_katki x where x.kampanya_id = k.id
     group by x.user_id order by sum(x.tutar) desc, min(x.id) limit 1;
    v_id := oyun.hayir_eser_ac(k.il_id, k.tur, sahip, k.hedef, k.id, t);
    update oyun.hayir_kampanya set durum = 'tamam', eser_id = v_id where id = k.id;
  end if;
  return m;
end $$;

create or replace function public.hayir_kampanya_ac(p_il integer, p_tur text, p_ilk_katki numeric)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); il smallint := p_il::smallint; f numeric; t timestamptz := oyun.simdi(); tr oyun.hayir_tur; k oyun.hayir_kampanya; il_ad text;
begin
  perform oyun.hayir_odeyebilir(p);
  perform pg_advisory_xact_lock(hashtext('hayir_il'), il);
  if p_tur = 'anit' then perform pg_advisory_xact_lock(hashtext('hayir_anit'), 0); end if;
  if (select count(*) from oyun.hayir_kampanya x where x.acan = p.id and x.durum = 'acik') >= 2 then
    raise exception 'Aynı anda en çok 2 açık kampanyan olabilir.';
  end if;
  perform oyun.hayir_yer_kontrol(il, p_tur);
  select * into tr from oyun.hayir_tur where kod = p_tur;
  select ad into il_ad from oyun.iller where id = il;
  f := oyun.hayir_fiyat(il, p_tur);
  if coalesce(p_ilk_katki, 0) < round(f * 0.10) then
    raise exception 'Kampanyayı açan, hedefin en az %%10''unu (% ₺) koymalı.', oyun.tl(round(f * 0.10));
  end if;
  insert into oyun.hayir_kampanya (il_id, tur, acan, hedef, bas, bitis)
  values (il, p_tur, p.id, f, t, t + make_interval(days => tr.kampanya_gun)) returning * into k;
  perform oyun.hayir_katki_isle(p, k, p_ilk_katki, t);
  perform oyun.ajans_yayinla('hayir_kampanya:' || k.id, 'yerel',
    il_ad || ' ilinde ' || lower(tr.ad) || ' için bağış kampanyası başladı',
    oyun.hayir_gorunen(p.id) || ', ' || il_ad || ' ilinde ' || lower(tr.ad) || ' yaptırmak için ' || tr.kampanya_gun || ' günlük kampanya açtı. Hedef ' || oyun.tl(f) || ' ₺.',
    'Kampanyaya en az 10.000 ₺ ile katılabilirsiniz. Eser, en çok katkı verenin adını alır; toplamın en az %10''unu verenler katkı rozeti kazanır. Hedefe ulaşılmazsa bütün katkılar iade edilir.',
    45, null, il, t);
  return jsonb_build_object('tamam', true, 'kampanya', k.id) || public.hayir_il(p_il);
end $$;

create or replace function public.hayir_katki(p_kampanya bigint, p_tutar numeric)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); k oyun.hayir_kampanya; t timestamptz := oyun.simdi(); m numeric;
begin
  perform oyun.hayir_odeyebilir(p);
  select * into k from oyun.hayir_kampanya where id = p_kampanya;
  if k.id is null then raise exception 'Kampanya bulunamadı.'; end if;
  perform pg_advisory_xact_lock(hashtext('hayir_il'), k.il_id);
  select * into k from oyun.hayir_kampanya where id = p_kampanya for update;
  if k.durum <> 'acik' or k.bitis <= t then raise exception 'Bu kampanya kapandı.'; end if;
  m := oyun.hayir_katki_isle(p, k, p_tutar, t);
  return jsonb_build_object('tamam', true, 'katki', m) || public.hayir_il(k.il_id);
end $$;

-- ---------------------------------------------------------------------
-- RPC: eser ayrıntısı (katkı verenler)
-- ---------------------------------------------------------------------
create or replace function public.hayir_eser_detay(p_eser bigint)
returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', e.id, 'ad', e.ad, 'tur', e.tur, 'simge', t.simge, 'tur_ad', t.ad, 'rozet', t.rozet,
    'il', e.il_id, 'il_ad', (select ad from oyun.iller where id = e.il_id), 'kad', pr.kad, 'zaman', e.zaman, 'tutar', e.tutar,
    'il_sira', e.il_sira, 'ulke_sira', e.ulke_sira, 'ulke_sinir', t.ulke_sinir,
    'katkilar', coalesce((select jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', oyun.hayir_gorunen(b.user_id), 'tutar', b.tutar) order by b.tutar desc)
                  from oyun.hayir_bagis b join oyun.profiller z on z.id = b.user_id where b.eser_id = e.id), '[]'::jsonb))
  from oyun.hayir_eser e join oyun.hayir_tur t on t.kod = e.tur left join oyun.profiller pr on pr.id = e.user_id
  where e.id = p_eser
$$;

-- ---------------------------------------------------------------------
-- RPC: Türkiye vitrini (anıt eserler, en büyük hayırseverler, ayın hayırseveri)
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_ay_sinir(p_once int) returns tstzrange
language sql stable security definer set search_path = '' as $$
  select tstzrange(
    (date_trunc('month', (oyun.simdi() at time zone 'Europe/Istanbul')) - make_interval(months => p_once)) at time zone 'Europe/Istanbul',
    (date_trunc('month', (oyun.simdi() at time zone 'Europe/Istanbul')) - make_interval(months => p_once - 1)) at time zone 'Europe/Istanbul')
$$;

create or replace function oyun.hayir_ayin_hayirseveri() returns uuid
language sql stable security definer set search_path = '' as $$
  select b.user_id from oyun.hayir_bagis b join oyun.profiller p on p.id = b.user_id and not p.yasakli
   where b.zaman <@ oyun.hayir_ay_sinir(1)
   group by b.user_id order by sum(b.tutar) desc, min(b.id) limit 1
$$;

create or replace function public.hayir_vitrin()
returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'anitlar', coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'ad', e.ad, 'il', e.il_id, 'il_ad', i.ad, 'kad', pr.kad, 'ulke_sira', e.ulke_sira, 'zaman', e.zaman) order by e.ulke_sira)
                 from oyun.hayir_eser e join oyun.iller i on i.id = e.il_id left join oyun.profiller pr on pr.id = e.user_id where e.tur = 'anit'), '[]'::jsonb),
    'anit_sinir', (select ulke_sinir from oyun.hayir_tur where kod = 'anit'),
    'enler', coalesce((select jsonb_agg(x order by (x->>'toplam')::numeric desc) from (
                 select jsonb_build_object('kad', pr.kad, 'ad', oyun.hayir_gorunen(b.user_id), 'toplam', sum(b.tutar), 'eser', count(distinct b.eser_id)) x
                   from oyun.hayir_bagis b join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli
                  group by b.user_id, pr.kad order by sum(b.tutar) desc limit 10) z), '[]'::jsonb),
    'bu_ay', coalesce((select jsonb_agg(x order by (x->>'toplam')::numeric desc) from (
                 select jsonb_build_object('kad', pr.kad, 'ad', oyun.hayir_gorunen(b.user_id), 'toplam', sum(b.tutar)) x
                   from oyun.hayir_bagis b join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli
                  where b.zaman <@ oyun.hayir_ay_sinir(0)
                  group by b.user_id, pr.kad order by sum(b.tutar) desc limit 5) z), '[]'::jsonb),
    'ayin', (select jsonb_build_object('kad', pr.kad, 'ad', oyun.hayir_gorunen(pr.id)) from oyun.profiller pr where pr.id = oyun.hayir_ayin_hayirseveri()),
    'turler', (select jsonb_agg(jsonb_build_object('kod', t.kod, 'ad', t.ad, 'simge', t.simge, 'taban', t.taban, 'rozet', t.rozet, 'vergi', t.vergi, 'etki', t.etki,
                 'adet', (select count(*) from oyun.hayir_eser e where e.tur = t.kod)) order by t.sira) from oyun.hayir_tur t),
    'toplam', coalesce((select sum(tutar) from oyun.hayir_eser), 0),
    'eser_say', (select count(*) from oyun.hayir_eser))
$$;

-- ---------------------------------------------------------------------
-- RPC: Fahri hemşehrilik (o ilin belediye başkanı ya da oyun kurucusu verir)
-- Şart: alan kişinin o ilde sağlık ocağı ya da daha büyük bir eseri olmalı (rozet sahibi olarak ya da %10 katkıyla).
-- ---------------------------------------------------------------------
create or replace function public.hayir_fahri_ver(p_il integer, p_kad text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); il smallint := p_il::smallint; h oyun.profiller; t timestamptz := oyun.simdi(); il_ad text;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if not (coalesce(p.yonetici, false) or exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'bel' and m.il_id = il
                                                   and m.bas <= t and (m.bit is null or m.bit > t))) then
    raise exception 'Fahri hemşehrilik unvanını yalnız bu ilin belediye başkanı verebilir.';
  end if;
  select * into h from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, ''))) and not yasakli;
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  select ad into il_ad from oyun.iller where id = il;
  if not exists (
      select 1 from oyun.hayir_eser e join oyun.hayir_tur tr on tr.kod = e.tur
       where e.il_id = il and tr.sira >= 4
         and (e.user_id = h.id or exists (select 1 from oyun.hayir_bagis b where b.eser_id = e.id and b.user_id = h.id and b.tutar >= e.tutar * 0.10))) then
    raise exception 'Fahri hemşehrilik, bu ilde sağlık ocağı ya da daha büyük bir esere imza atmış hayırseverlere verilebilir.';
  end if;
  insert into oyun.hayir_fahri (il_id, user_id, veren, zaman) values (il, h.id, p.id, t) on conflict do nothing;
  if not found then raise exception 'Bu oyuncu zaten % fahri hemşehrisi.', il_ad; end if;
  perform oyun.bildir(h.id, format('%s Belediyesi seni fahri hemşehri ilan etti. Unvan profiline işlendi.', il_ad), t);
  perform oyun.ajans_yayinla('hayir_fahri:' || il || ':' || h.id, 'yerel', oyun.hayir_gorunen(h.id) || ' ' || il_ad || ' fahri hemşehrisi oldu',
    il_ad || ' Belediyesi, ilde yaptırdığı hayır eseri nedeniyle fahri hemşehrilik unvanı verdi: ' || oyun.hayir_gorunen(h.id) || '.', null, 40, null, il, t);
  return public.hayir_il(p_il);
end $$;

-- ---------------------------------------------------------------------
-- Rozetler
-- ---------------------------------------------------------------------
-- Profil rozetleri (oyun.rozetler'e eklenir)
create or replace function oyun.hayir_rozet_liste(u uuid) returns setof jsonb
language sql stable security definer set search_path = '' as $$
  -- eser sahibi rozetleri (tür başına; anıtta numara)
  select jsonb_build_object('sira', '3' || lpad(t.sira::text, 2, '0'),
           'ad', t.simge || ' ' || t.rozet || case when t.ulke_sinir is not null then ' #' || min(e.ulke_sira) || ' / ' || t.ulke_sinir
                                                   when count(*) > 1 then ' ×' || count(*) else '' end,
           'aciklama', string_agg(e.ad || ' (' || i.ad || ')', ', ' order by e.id))
    from oyun.hayir_eser e join oyun.hayir_tur t on t.kod = e.tur join oyun.iller i on i.id = e.il_id
   where e.user_id = u group by t.kod, t.sira, t.simge, t.rozet, t.ulke_sinir
  union all
  -- katkı rozetleri (ortak eserde toplamın en az %10'u, rozet sahibi değilse)
  select jsonb_build_object('sira', '4' || lpad(t.sira::text, 2, '0'), 'ad', t.simge || ' ' || t.ad || ' Katkısı',
           'aciklama', string_agg(e.ad, ', ' order by e.id))
    from oyun.hayir_bagis b join oyun.hayir_eser e on e.id = b.eser_id join oyun.hayir_tur t on t.kod = e.tur
   where b.user_id = u and e.user_id <> u and b.tutar >= e.tutar * 0.10
   group by t.kod, t.sira, t.simge, t.ad
  union all
  select jsonb_build_object('sira', '290', 'ad', case when s >= 10000000 then '🌟 Büyük Hayırsever' else '🤲 Hayırsever' end,
           'aciklama', 'Hayır eserlerine toplam ' || oyun.tl(s) || ' ₺ bağışladı')
    from (select sum(tutar) s from oyun.hayir_bagis where user_id = u) z where s >= 1000000
  union all
  select jsonb_build_object('sira', '289', 'ad', '👑 Ayın Hayırseveri', 'aciklama', 'Geçen ayın en çok bağış yapan hayırseveri')
   where oyun.hayir_ayin_hayirseveri() = u
  union all
  select jsonb_build_object('sira', '291', 'ad', '🏅 Fahri Hemşehri · ' || string_agg(i.ad, ', ' order by f.zaman), 'aciklama', 'Belediye tarafından fahri hemşehri ilan edildi')
    from oyun.hayir_fahri f join oyun.iller i on i.id = f.il_id where f.user_id = u having count(*) > 0
$$;

-- Sohbet rozeti: her oyuncunun en büyük eser rozeti (bir belirteç) + Ayın Hayırseveri
create or replace function oyun.hayir_sohbet_rozet() returns table(user_id uuid, rozet text)
language sql stable security definer set search_path = '' as $$
  select z.user_id, z.rozet from (
    select distinct on (e.user_id) e.user_id,
           'he:' || t.simge || ' ' || t.rozet || case when t.ulke_sinir is not null then ' #' || e.ulke_sira else '' end rozet
      from oyun.hayir_eser e join oyun.hayir_tur t on t.kod = e.tur
     order by e.user_id, t.sira desc, e.ulke_sira) z
  union all
  select u, 'ha' from oyun.hayir_ayin_hayirseveri() u where u is not null
$$;

do $yama$
declare d text;
begin
  -- profil rozetleri
  d := pg_get_functiondef('oyun.rozetler(uuid)'::regprocedure);
  if position('hayir_rozet_liste' in d) = 0 then
    if position(E'\n  ) x\n' in d) = 0 then raise exception 'rozetler: yama noktası bulunamadı'; end if;
    d := replace(d, E'\n  ) x\n', E'\n    union all select hr from oyun.hayir_rozet_liste(u) hr\n  ) x\n');
    execute d;
  end if;
  -- sohbet rozetleri
  d := pg_get_functiondef('public.magaza_rozetler()'::regprocedure);
  if position('hayir_sohbet_rozet' in d) = 0 then
    if position(') x group by user_id) r' in d) = 0 then raise exception 'magaza_rozetler: yama noktası bulunamadı'; end if;
    d := replace(d, ') x group by user_id) r',
      E'          union all\n          select hs.user_id, replace(hs.rozet, '','', '' '') from oyun.hayir_sohbet_rozet() hs\n        ) x group by user_id) r');
    execute d;
  end if;
  -- il ekonomisi: talep endeksine hayır eseri katkısı (il başına tavan +%10)
  d := pg_get_functiondef('oyun.il_endeks(smallint)'::regprocedure);
  if position('hayir_il' in d) = 0 then
    if position('te := greatest(0.2, least(6.0, power(en, 0.55) * power(eg, 0.8) * eo));' in d) = 0 then raise exception 'il_endeks: yama noktası bulunamadı'; end if;
    d := replace(d, 'te := greatest(0.2, least(6.0, power(en, 0.55) * power(eg, 0.8) * eo));',
      'te := greatest(0.2, least(6.0, power(en, 0.55) * power(eg, 0.8) * eo)) * (1 + coalesce((select h.etki from oyun.hayir_il h where h.il_id = p_il), 0)); /* hayir_eserleri */');
    execute d;
  end if;
end $yama$;

-- ---------------------------------------------------------------------
-- Vergi indirimi: kurumlar vergisi satırı düştüğünde ana ortağın hakkından iade
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_vergi_trg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare u uuid; h oyun.hayir_vergi_hak; i_tam numeric; i_y5 numeric; iade numeric;
begin
  if new.kod <> 'kurumlar' or coalesce(new.tutar, 0) <= 0 or coalesce(new.matrah, 0) <= 0 or new.sirket_id is null then return null; end if;
  if not exists (select 1 from oyun.hayir_vergi_hak x where x.tam > 0 or x.yuzde5 > 0) then return null; end if;
  u := oyun.sirket_sahibi(new.sirket_id);
  if u is null then return null; end if;
  select * into h from oyun.hayir_vergi_hak where user_id = u for update;
  if h.user_id is null or (h.tam <= 0 and h.yuzde5 <= 0) then return null; end if;
  i_tam := least(greatest(h.tam, 0), new.matrah);
  i_y5 := least(greatest(h.yuzde5, 0), new.matrah * 0.05, greatest(0, new.matrah - i_tam));
  iade := least(new.tutar, round((i_tam + i_y5) * coalesce(new.oran, 0) / 100, 2));
  if iade <= 0 then return null; end if;
  -- Kasaya hemen yazılmaz: vergiyi kesen fonksiyon kasayı sonradan mutlak değerle yazabilir. Bakım 10 dakikada bir öder.
  insert into oyun.hayir_vergi_iade (sirket_id, user_id, tutar, zaman) values (new.sirket_id, u, iade, coalesce(new.zaman, oyun.simdi()));
  update oyun.hayir_vergi_hak set tam = tam - i_tam, yuzde5 = yuzde5 - i_y5, iade_toplam = iade_toplam + iade where user_id = u;
  return null;
end $$;

drop trigger if exists hayir_vergi_iade on oyun.eko_vergi_hareket;
create trigger hayir_vergi_iade after insert on oyun.eko_vergi_hareket
  for each row when (new.kod = 'kurumlar') execute function oyun.hayir_vergi_trg();

-- ---------------------------------------------------------------------
-- Bakım: süresi dolan kampanyalar iade, ay başı "Ayın Hayırseveri" haberi
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_bakim() returns int
language plpgsql security definer set search_path = '' as $$
declare k oyun.hayir_kampanya; r record; n int := 0; v record; tlm numeric; t timestamptz := oyun.simdi(); tr oyun.hayir_tur; il_ad text; ay uuid; ay_ad text; anahtar text;
begin
  for k in select * from oyun.hayir_kampanya where durum = 'acik' and bitis <= t order by bitis limit 100 for update skip locked loop
    select * into tr from oyun.hayir_tur where kod = k.tur;
    select ad into il_ad from oyun.iller where id = k.il_id;
    for r in select x.user_id, sum(x.tutar) tutar from oyun.hayir_katki x where x.kampanya_id = k.id group by x.user_id loop
      perform oyun.para_islem(r.user_id, r.tutar, 'hayir', left(tr.ad || ' kampanyası hedefe ulaşmadı, katkı iadesi (' || il_ad || ')', 170), t);
      perform oyun.bildir(r.user_id, format('%s ilindeki %s kampanyası süresinde hedefe ulaşmadı. Katkın (%s ₺) cüzdanına iade edildi.', il_ad, lower(tr.ad), oyun.tl(r.tutar)), t);
    end loop;
    update oyun.hayir_kampanya set durum = 'iade' where id = k.id;
    n := n + 1;
  end loop;
  -- Bekleyen vergi iadeleri: şirket kasasına (göreli güncelleme), Hazine'den düş
  tlm := oyun.pazar_tl_milyar();
  for v in with b as (select id, sirket_id, tutar from oyun.hayir_vergi_iade where odendi is null order by id limit 2000 for update skip locked),
                u as (update oyun.hayir_vergi_iade x set odendi = t from b where x.id = b.id returning b.sirket_id, b.tutar)
           select sirket_id, sum(tutar) tutar from u group by sirket_id loop
    update oyun.sirketler set kasa = kasa + v.tutar where id = v.sirket_id;
    insert into oyun.sirket_hareket (sirket_id, zaman, tutar, aciklama) values (v.sirket_id, t, v.tutar, 'Hayır bağışı vergi indirimi (kurumlar vergisi iadesi)');
    perform oyun.hazine_kaydet('vergi_iadesi', -v.tutar / tlm, 'Hayır bağışı vergi indirimi');
  end loop;
  -- Ayın Hayırseveri haberi (ayın ilk günü, bir kez)
  ay := oyun.hayir_ayin_hayirseveri();
  if ay is not null then
    anahtar := 'hayir_ayin:' || to_char(lower(oyun.hayir_ay_sinir(1)) at time zone 'Europe/Istanbul', 'YYYY-MM');
    if not exists (select 1 from oyun.ajans_haberleri a where a.kaynak_anahtar = anahtar) then
      ay_ad := oyun.hayir_gorunen(ay);
      perform oyun.ajans_yayinla(anahtar, 'gundem', 'Ayın Hayırseveri: ' || ay_ad,
        ay_ad || ', geçen ay hayır eserlerine en çok bağış yapan isim oldu ve "Ayın Hayırseveri" rozetini kazandı.',
        ay_ad || ' geçen ay hayır eserlerine toplam ' || oyun.tl((select sum(b.tutar) from oyun.hayir_bagis b where b.user_id = ay and b.zaman <@ oyun.hayir_ay_sinir(1))) || ' ₺ bağışladı. Rozet bu ay boyunca adının yanında görünecek.',
        70, null, null, t);
      perform oyun.bildir(ay, 'Geçen ayın en çok bağış yapan hayırseveri sensin! "👑 Ayın Hayırseveri" rozeti bu ay boyunca adının yanında.', t);
    end if;
  end if;
  return n;
end $$;

do $cron$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if not exists (select 1 from cron.job where jobname = 'hayir-bakim') then
      perform cron.schedule('hayir-bakim', '6-59/10 * * * *', 'select oyun.hayir_bakim()');
    end if;
  end if;
end $cron$;

revoke all on function public.hayir_il(integer) from public, anon;
revoke all on function public.hayir_yaptir(integer, text) from public, anon;
revoke all on function public.hayir_kampanya_ac(integer, text, numeric) from public, anon;
revoke all on function public.hayir_katki(bigint, numeric) from public, anon;
revoke all on function public.hayir_eser_detay(bigint) from public, anon;
revoke all on function public.hayir_vitrin() from public, anon;
revoke all on function public.hayir_fahri_ver(integer, text) from public, anon;
grant execute on function public.hayir_il(integer) to authenticated;
grant execute on function public.hayir_yaptir(integer, text) to authenticated;
grant execute on function public.hayir_kampanya_ac(integer, text, numeric) to authenticated;
grant execute on function public.hayir_katki(bigint, numeric) to authenticated;
grant execute on function public.hayir_eser_detay(bigint) to authenticated;
grant execute on function public.hayir_vitrin() to authenticated;
grant execute on function public.hayir_fahri_ver(integer, text) to authenticated;
