-- 31.12.2026 · GENELKURMAY, RÜTBELER VE ASKERÎ ŞÛRA (oyuncu önerisi 17). KAPALI kurulur: modül 'genelkurmay' açılana kadar yalnız yöneticiler görür.
-- Açma: update oyun.uzaktan_modul_ayar set acik = true where kod = 'genelkurmay'; (Ercan ekranları görüp onaylamadan AÇMA)
-- Sınırlar: savaş, darbe, askerin siyasete müdahalesi, silah ve üniforma satışı YOK; gerçek kurum amblemi kullanılmaz.
-- oyuncu_onerileri_1 ve _2'den SONRA çalışır. Hiçbir oyuncu verisi değişmez.
set local lock_timeout = '4s';
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('genelkurmay', 'Genelkurmay', false, 'Subaylık, rütbeler, görevler ve Askerî Şûra. Kapatılınca görünmez; rütbeler ve puanlar silinmez.') on conflict (kod) do nothing;

create table if not exists oyun.asker_rutbe(no smallint primary key, ad text not null, kadro int not null, puan int not null, odenek int not null);
insert into oyun.asker_rutbe values (1, 'Teğmen', 22, 0, 1500), (2, 'Üsteğmen', 14, 100, 2000), (3, 'Yüzbaşı', 10, 240, 2500), (4, 'Binbaşı', 6, 400, 3500), (5, 'Albay', 4, 600, 4500), (6, 'Tuğgeneral', 2, 850, 6000), (7, 'Korgeneral', 1, 1100, 7500), (8, 'Orgeneral', 1, 0, 0) on conflict (no) do nothing;
create table if not exists oyun.asker_ayar(id boolean primary key default true check (id), kadro int not null default 60, hafta_puan int not null default 100, bekleme_gun int not null default 7, gkb_gun int not null default 60, kurulus_sura int not null default 3, odenek_puan int not null default 20,
  afet_azalt numeric not null default 0.10, afet_kisi int not null default 3, emir text, emir_at timestamptz);
insert into oyun.asker_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.asker(user_id uuid primary key references oyun.profiller(id) on delete cascade, rutbe smallint not null default 1 references oyun.asker_rutbe(no), puan int not null default 0, durum text not null default 'gorevde' check (durum in ('gorevde', 'ayrildi')),
  giris timestamptz not null, rutbe_at timestamptz not null, gorev_bit timestamptz, ayrilma timestamptz, neden text);
create index if not exists asker_gorevde on oyun.asker(rutbe desc, puan desc) where durum = 'gorevde';
create table if not exists oyun.asker_puan(id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null, puan int not null, gorev_id bigint, gun date not null, zaman timestamptz not null);
create index if not exists asker_puan_kisi on oyun.asker_puan(user_id, zaman desc);
create unique index if not exists asker_nobet_tek on oyun.asker_puan(user_id, gun) where tur = 'nobet';
create table if not exists oyun.asker_gorev(id bigint generated always as identity primary key, tur text not null check (tur in ('tatbikat', 'toren', 'afet')), baslik text not null, il_id smallint references oyun.iller(id), acan uuid references oyun.profiller(id) on delete set null, puan int not null, bas timestamptz not null, bit timestamptz not null, afet_id bigint, sonuc text);
create index if not exists asker_gorev_bit on oyun.asker_gorev(bit desc);
create unique index if not exists asker_gorev_afet on oyun.asker_gorev(afet_id) where afet_id is not null;
create table if not exists oyun.asker_gorev_kisi(gorev_id bigint not null references oyun.asker_gorev(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (gorev_id, user_id));
create index if not exists asker_gorev_kisi_u on oyun.asker_gorev_kisi(user_id);
create table if not exists oyun.asker_sura(id bigint generated always as identity primary key, bas timestamptz not null, bit timestamptz not null unique, durum text not null default 'acik' check (durum in ('acik', 'bitti')), uyeler uuid[] not null, kurulus boolean not null, gkb_aday uuid[], gkb_son timestamptz, gkb_atanan uuid);
create table if not exists oyun.asker_sura_madde(id bigint generated always as identity primary key, sura_id bigint not null references oyun.asker_sura(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null check (tur in ('terfi', 'gkb')), rutbe smallint not null, puan int not null, evet int, hayir int, sonuc text, unique (sura_id, tur, user_id));
create table if not exists oyun.asker_sura_oy(madde_id bigint not null references oyun.asker_sura_madde(id) on delete cascade, uye uuid not null references oyun.profiller(id) on delete cascade, oy boolean not null, zaman timestamptz not null, primary key (madde_id, uye));
create table if not exists oyun.asker_odenek(hafta date primary key, zaman timestamptz not null, kisi int not null, tutar numeric not null, odendi boolean not null);
alter table oyun.sigorta_sehir_afetleri add column if not exists asker_azaltma numeric not null default 0 check (asker_azaltma between 0 and 0.2);

/* ---------------- yardımcılar ---------------- */
create or replace function oyun.asker_giris() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin if p.id is null then raise exception 'Giriş yapmalısın.'; end if; if not coalesce(p.yonetici, false) and not oyun.uzaktan_modul_acik('genelkurmay') then raise exception 'Genelkurmay henüz açılmadı.'; end if; return p; end $f$;
-- Kapalıyken yöneticiler yalnız bakar; işlem açılınca başlar.
create or replace function oyun.asker_islem() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
begin if not oyun.uzaktan_modul_acik('genelkurmay') then raise exception 'Genelkurmay henüz açılmadı.'; end if; return oyun.asker_giris(); end $f$;
create or replace function oyun.asker_mi(u uuid) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.asker a where a.user_id = u and a.durum = 'gorevde') $f$;
create or replace function oyun.asker_unvan(u uuid) returns text language sql stable set search_path = '' as $f$ select case when a.rutbe = 8 then 'Genelkurmay Başkanı' else r.ad end from oyun.asker a join oyun.asker_rutbe r on r.no = a.rutbe where a.user_id = u and a.durum = 'gorevde' $f$;
create or replace function oyun.asker_maasi(u uuid) returns numeric language sql stable set search_path = '' as $f$ select coalesce((select oyun.makam_maasi('elci', null) from oyun.asker a where a.user_id = u and a.durum = 'gorevde' and a.rutbe = 8), 0) $f$;
-- Subay ya da ayrılalı 7 gün dolmamış kişi siyasete giremez.
create or replace function oyun.asker_siyaset_engel(u uuid) returns text language sql stable set search_path = '' as $f$
  select case when a.durum = 'gorevde' then 'Görevdeki subay siyasi partiye giremez, aday olamaz, mitinge ve eyleme katılamaz. Önce Genelkurmay ekranından görevden ayrılmalısın.'
    else format('Subaylıktan yeni ayrıldın. Siyasete %s tarihinde girebilirsin.', to_char((a.ayrilma + make_interval(days => y.bekleme_gun)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')) end
  from oyun.asker a, oyun.asker_ayar y where a.user_id = u and (a.durum = 'gorevde' or a.ayrilma + make_interval(days => y.bekleme_gun) > oyun.simdi()) $f$;
create or replace function oyun.tg_asker_siyaset() returns trigger language plpgsql set search_path = '' as $f$
declare e text; begin e := oyun.asker_siyaset_engel((to_jsonb(new) ->> tg_argv[0])::uuid); if e is not null then raise exception '%', e; end if; return new; end $f$;
create or replace function oyun.asker_bitir(u uuid, p_neden text, t timestamptz) returns void language plpgsql set search_path = '' as $f$
begin update oyun.asker set durum = 'ayrildi', ayrilma = t, neden = p_neden, gorev_bit = null where user_id = u and durum = 'gorevde'; end $f$;
-- Oyuncunun kendi işlemiyle makam alması engellenir; seçim gibi sistem atamalarında görev kendiliğinden biter.
create or replace function oyun.tg_asker_makam() returns trigger language plpgsql set search_path = '' as $f$
begin
  if new.user_id is null or new.bit is not null or not oyun.asker_mi(new.user_id) then return new; end if;
  if auth.uid() is not null then raise exception '% görevdeki bir subay. Bu göreve gelmesi için önce subaylıktan ayrılması gerekir.', oyun.gorunen_ad(new.user_id); end if;
  perform oyun.asker_bitir(new.user_id, 'makam', oyun.simdi()); return new;
end $f$;
create or replace function oyun.asker_puan_ekle(u uuid, p_tur text, p_puan int, p_gorev bigint, t timestamptz) returns int language plpgsql set search_path = '' as $f$
declare h int; v int; begin
  select coalesce(sum(x.puan), 0) into h from oyun.asker_puan x where x.user_id = u and x.zaman >= date_trunc('week', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
  v := greatest(0, least(p_puan, (select hafta_puan from oyun.asker_ayar) - h));
  insert into oyun.asker_puan(user_id, tur, puan, gorev_id, gun, zaman) values (u, p_tur, v, p_gorev, (t at time zone 'Europe/Istanbul')::date, t);
  update oyun.asker set puan = puan + v where user_id = u; return v;
end $f$;
create or replace function oyun.asker_gorev_ac(p_tur text, p_baslik text, p_il int, p_acan uuid, p_puan int, p_bit timestamptz, p_afet bigint, t timestamptz) returns bigint language plpgsql set search_path = '' as $f$
declare i bigint; begin
  insert into oyun.asker_gorev(tur, baslik, il_id, acan, puan, bas, bit, afet_id) values (p_tur, p_baslik, p_il, p_acan, p_puan, t, p_bit, p_afet) returning id into i;
  insert into oyun.bildirimler(user_id, zaman, metin) select a.user_id, t, format('Yeni görev: %s. Son katılım %s (Genelkurmay).', p_baslik, to_char(p_bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')) from oyun.asker a where a.durum = 'gorevde';
  return i;
end $f$;
-- Bakanın tatbikatı subaylara 24 saatlik görev açar.
create or replace function oyun.tg_asker_tatbikat() returns trigger language plpgsql set search_path = '' as $f$
begin
  if exists (select 1 from oyun.asker where durum = 'gorevde') then
    perform oyun.asker_gorev_ac('tatbikat', case new.sonuc ->> 'tatbikat' when 'ortak' then 'Ortak tatbikat' when 'sinir' then 'Sınır tatbikatı' else 'Ulusal tatbikat' end, null, new.user_id, 15, new.zaman + interval '24 hours', null, new.zaman);
  end if; return null;
exception when others then raise warning 'tg_asker_tatbikat: %', sqlerrm; return null; end $f$;
-- Şûra: ayın ikinci ve dördüncü pazarı 20.00'de biter, 24 saat önce açılır.
create or replace function oyun.asker_sura_sonraki(t timestamptz) returns timestamptz language sql stable set search_path = '' as $f$
  select min(x) from (select (g::date + time '20:00') at time zone 'Europe/Istanbul' x from generate_series((t at time zone 'Europe/Istanbul')::date, (t at time zone 'Europe/Istanbul')::date + 40, interval '1 day') g
    where extract(isodow from g) = 7 and (extract(day from g)::int between 8 and 14 or extract(day from g)::int between 22 and 28)) q where x > t $f$;
create or replace function oyun.asker_kisi(u uuid) returns jsonb language sql stable set search_path = '' as $f$ select jsonb_build_object('kad', p.kad, 'ad', oyun.gorunen_ad(p.id), 'il', (select ad from oyun.iller where id = p.il_id)) from oyun.profiller p where p.id = u $f$;

create or replace function oyun.asker_sura_ac(p_bit timestamptz, t timestamptz) returns bigint language plpgsql set search_path = '' as $f$
declare s bigint; y oyun.asker_ayar; k boolean; g oyun.asker;
begin
  select * into y from oyun.asker_ayar; if not exists (select 1 from oyun.asker where durum = 'gorevde') then return null; end if;
  k := (select count(*) from oyun.asker_sura) < y.kurulus_sura;
  insert into oyun.asker_sura(bas, bit, uyeler, kurulus) values (t, p_bit, (select coalesce(array_agg(distinct u), '{}') from (
      select oyun.makam_sahibi('cb') u union select oyun.makam_sahibi('bakan', b) from unnest(array['savunma', 'icisleri', 'disisleri', 'adalet', 'maliye']) b
      union (select a.user_id from oyun.asker a where a.durum = 'gorevde' and a.rutbe >= 5 order by a.rutbe desc, a.puan desc limit 5)) q where u is not null), k) on conflict (bit) do nothing returning id into s;
  if s is null then return null; end if;
  insert into oyun.asker_sura_madde(sura_id, user_id, tur, rutbe, puan) select s, a.user_id, 'terfi', a.rutbe + 1, a.puan from oyun.asker a join oyun.asker_rutbe r on r.no = a.rutbe + 1 where a.durum = 'gorevde' and a.rutbe <= 6 and a.puan >= case when k then ceil(r.puan / 4.0) else r.puan end;
  select * into g from oyun.asker where durum = 'gorevde' and rutbe = 8 limit 1;
  if g.user_id is null or g.gorev_bit <= p_bit + interval '3 days' then
    insert into oyun.asker_sura_madde(sura_id, user_id, tur, rutbe, puan) select s, a.user_id, 'gkb', 8, a.puan from oyun.asker a where a.durum = 'gorevde' and a.rutbe < 8 and a.puan > 0 order by a.rutbe desc, a.puan desc limit 6;
  end if;
  insert into oyun.bildirimler(user_id, zaman, metin) select u, t, format('Askerî Şûra başladı. Oylar %s saatine kadar verilir (Genelkurmay).', to_char(p_bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')) from oyun.asker_sura x, unnest(x.uyeler) u where x.id = s;
  return s;
end $f$;
create or replace function oyun.asker_gkb_yap(u uuid, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare e uuid;
begin
  select user_id into e from oyun.asker where durum = 'gorevde' and rutbe = 8 limit 1;
  if e is not null then perform oyun.asker_bitir(e, 'emekli', t); perform oyun.bildir(e, 'Genelkurmay Başkanlığı görevin bitti, emekliye ayrıldın. Hizmetin için teşekkürler.', t); end if;
  update oyun.asker set rutbe = 8, rutbe_at = t, gorev_bit = t + make_interval(days => (select gkb_gun from oyun.asker_ayar)) where user_id = u and durum = 'gorevde'; update oyun.asker_ayar set emir = null, emir_at = null;
  perform oyun.olay('icraat', format('%s, Genelkurmay Başkanı oldu.', oyun.gorunen_ad(u)), null, null, t);
  perform oyun.bildir(u, 'Genelkurmay Başkanı oldun. Rütben Orgeneral, maaşın büyükelçi kadar.', t);
end $f$;
create or replace function oyun.asker_sura_bitir(p_id bigint, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare m record; n int := 0; l uuid[]; c uuid;
begin
  update oyun.asker_sura set durum = 'bitti' where id = p_id and durum = 'acik'; if not found then return; end if;
  update oyun.asker_sura_madde x set evet = (select count(*) from oyun.asker_sura_oy o where o.madde_id = x.id and o.oy), hayir = (select count(*) from oyun.asker_sura_oy o where o.madde_id = x.id and not o.oy) where x.sura_id = p_id;
  for m in select x.*, r.ad, r.kadro from oyun.asker_sura_madde x join oyun.asker_rutbe r on r.no = x.rutbe where x.sura_id = p_id and x.tur = 'terfi' order by x.rutbe desc, x.puan desc, x.id loop
    if m.evet <= m.hayir then update oyun.asker_sura_madde set sonuc = 'kaldi' where id = m.id; continue; end if;
    if (select count(*) from oyun.asker where durum = 'gorevde' and rutbe = m.rutbe) >= m.kadro then update oyun.asker_sura_madde set sonuc = 'kadro' where id = m.id; continue; end if;
    update oyun.asker set rutbe = m.rutbe, rutbe_at = t where user_id = m.user_id and durum = 'gorevde' and rutbe = m.rutbe - 1; if not found then update oyun.asker_sura_madde set sonuc = 'kaldi' where id = m.id; continue; end if;
    update oyun.asker_sura_madde set sonuc = 'terfi' where id = m.id; n := n + 1; perform oyun.bildir(m.user_id, format('Askerî Şûra kararıyla %s oldun.', m.ad), t);
  end loop;
  select array_agg(user_id order by evet desc, puan desc) into l from (select x.user_id, x.evet, x.puan from oyun.asker_sura_madde x join oyun.asker a on a.user_id = x.user_id and a.durum = 'gorevde' where x.sura_id = p_id and x.tur = 'gkb' order by x.evet desc, x.puan desc limit 3) q;
  if l is not null then
    update oyun.asker_sura set gkb_aday = l, gkb_son = t + interval '72 hours' where id = p_id; c := oyun.makam_sahibi('cb');
    if c is not null then perform oyun.bildir(c, 'Askerî Şûra, Genelkurmay Başkanlığı için üç ad önerdi. 72 saat içinde birini ata (Genelkurmay). Atamazsan en çok oy alan göreve gelir.', t); end if;
  end if;
  perform oyun.olay('icraat', format('Askerî Şûra toplandı. %s subay terfi etti.', n), null, null, t);
end $f$;

create or replace function oyun.asker_odenek_ver(p_hafta date, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare x record; k int := 0; top numeric := 0; m uuid; b timestamptz := p_hafta::timestamp at time zone 'Europe/Istanbul';
begin
  create temp table if not exists _asker_od(user_id uuid, tutar numeric) on commit drop; truncate _asker_od;
  insert into _asker_od select a.user_id, r.odenek from oyun.asker a join oyun.asker_rutbe r on r.no = a.rutbe where a.durum = 'gorevde' and r.odenek > 0 and (select coalesce(sum(p.puan), 0) from oyun.asker_puan p where p.user_id = a.user_id and p.zaman >= b and p.zaman < b + interval '7 days') >= (select odenek_puan from oyun.asker_ayar);
  select count(*), coalesce(sum(tutar), 0) into k, top from _asker_od;
  insert into oyun.asker_odenek(hafta, zaman, kisi, tutar, odendi) values (p_hafta, t, k, top, false) on conflict do nothing; if not found or k = 0 then return; end if;
  begin perform oyun.bm_kasa_harca('savunma', round(top / oyun.pazar_tl_milyar(), 6), 'personel', format('Subay görev ödeneği (%s kişi)', k));
  exception when others then m := oyun.bakanlik_yetkilisi('savunma'); if m is not null then perform oyun.bildir(m, format('Subayların haftalık görev ödeneği (%s ₺) Millî Savunma kasasında para olmadığı için ödenemedi.', oyun.tl(top)), t); end if; return; end;
  for x in select * from _asker_od loop perform oyun.para_islem(x.user_id, x.tutar, 'maas', 'Subay görev ödeneği', t); end loop;
  update oyun.asker_odenek set odendi = true where hafta = p_hafta;
end $f$;
create or replace function oyun.asker_tick(t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare s timestamptz; x record; ist timestamp := t at time zone 'Europe/Istanbul'; h date := date_trunc('week', t at time zone 'Europe/Istanbul')::date - 7;
begin
  if not exists (select 1 from oyun.asker where durum = 'gorevde') then return; end if;
  for x in select id from oyun.asker_sura where durum = 'acik' and bit <= t loop perform oyun.asker_sura_bitir(x.id, t); end loop;
  s := oyun.asker_sura_sonraki(t); if s - interval '24 hours' <= t and not exists (select 1 from oyun.asker_sura where bit = s) then perform oyun.asker_sura_ac(s, t); end if;
  for x in select z.id, z.gkb_aday from oyun.asker_sura z where z.gkb_son <= t and z.gkb_atanan is null and z.gkb_aday is not null loop
    s := null; update oyun.asker_sura set gkb_atanan = (select u from unnest(x.gkb_aday) with ordinality q(u, n) where oyun.asker_mi(u) order by n limit 1), gkb_aday = case when exists (select 1 from unnest(x.gkb_aday) u where oyun.asker_mi(u)) then gkb_aday end where id = x.id;
    perform oyun.asker_gkb_yap(gkb_atanan, t) from oyun.asker_sura where id = x.id and gkb_atanan is not null;
  end loop;
  -- afet birliği yeterince kalabalıksa zarar azalır
  update oyun.sigorta_sehir_afetleri f set asker_azaltma = (select afet_azalt from oyun.asker_ayar) from oyun.asker_gorev g where g.afet_id = f.id and f.durum = 'mudahale' and f.asker_azaltma = 0 and (select count(*) from oyun.asker_gorev_kisi k where k.gorev_id = g.id) >= (select afet_kisi from oyun.asker_ayar);
  if extract(minute from ist)::int % 10 = 0 then
    if ist::time >= time '09:00' and not exists (select 1 from oyun.asker_odenek where hafta = h) then perform oyun.asker_odenek_ver(h, t); end if;
    for x in select a.user_id, a.rutbe, case when coalesce(p.yasakli, false) then 'yasak' when p.son_gorulme < t - interval '7 days' then 'pasif' else 'sure' end n from oyun.asker a join oyun.profiller p on p.id = a.user_id where a.durum = 'gorevde' and (coalesce(p.yasakli, false) or p.son_gorulme < t - interval '7 days' or (a.rutbe = 8 and a.gorev_bit + interval '4 days' < t)) loop
      perform oyun.asker_bitir(x.user_id, x.n, t); if x.n = 'pasif' then perform oyun.bildir(x.user_id, '7 gün oyuna girmediğin için subaylık görevin sona erdi.', t); end if;
    end loop;
  end if;
end $f$;
create or replace function oyun.on2_tick() returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); a int := 0;
begin
  if not pg_try_advisory_xact_lock(74231) then return '{"mesgul":true}'::jsonb; end if;
  begin a := oyun.on2_yoklama_hatirlat(t); exception when others then perform oyun.tick_hata_yaz('on2_tick', sqlerrm, 'yoklama'); end;
  begin perform oyun.asker_tick(t); exception when others then perform oyun.tick_hata_yaz('on2_tick', sqlerrm, 'asker'); end;
  return jsonb_build_object('yoklama', a);
end $f$;

/* ---------------- oyuncu işlemleri ---------------- */
create or replace function oyun.asker_ol_engel(p oyun.profiller) returns text language plpgsql stable set search_path = '' as $f$
declare a oyun.asker; t timestamptz := oyun.simdi(); y oyun.asker_ayar;
begin
  select * into y from oyun.asker_ayar; select * into a from oyun.asker where user_id = p.id;
  if a.durum = 'gorevde' then return 'Zaten subaysın.'; end if;
  if p.parti_id is not null then return 'Parti üyesi subay olamaz. Önce partinden ayrılman gerekir.'; end if;
  if exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.bit is null) or exists (select 1 from oyun.icisleri_atama i where i.hedef = p.id and i.durum = 'aktif' and (i.bitis is null or i.bitis > t)) or exists (select 1 from oyun.mahkeme_uye u where u.user_id = p.id) then return 'Makamı olan oyuncu subay olamaz.'; end if;
  if exists (select 1 from oyun.adaylar d join oyun.secimler s on s.id = d.secim_id where d.user_id = p.id and s.durum = 'bekliyor') then return 'Seçim adaylığın sürerken subay olamazsın.'; end if;
  if p.olusturma > t - interval '7 days' then return format('Subaylık için hesabının 7 günü doldurması gerekir (%s).', to_char((p.olusturma + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')); end if;
  if a.ayrilma + make_interval(days => y.bekleme_gun) > t then return format('Ayrıldıktan sonra yeniden başvuru %s tarihinde açılır.', to_char((a.ayrilma + make_interval(days => y.bekleme_gun)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')); end if;
  if (select count(*) from oyun.asker where durum = 'gorevde') >= y.kadro then return format('%s kişilik kadro dolu. Yer açılınca başvurabilirsin.', y.kadro); end if;
  return null;
end $f$;
create or replace function public.asker_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_giris(); t timestamptz := oyun.simdi(); a oyun.asker; y oyun.asker_ayar; s oyun.asker_sura; hb timestamptz := date_trunc('week', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'; vil int; cb boolean; bak boolean; krl boolean;
begin
  select * into y from oyun.asker_ayar; select * into a from oyun.asker where user_id = p.id and durum = 'gorevde'; select * into s from oyun.asker_sura order by bit desc limit 1;
  cb := coalesce(oyun.makam_sahibi('cb') = p.id, false); bak := coalesce(oyun.bakanlik_yetkilisi('savunma') = p.id, false); krl := (select count(*) from oyun.asker_sura where durum = 'bitti') < y.kurulus_sura;
  select i.il_id into vil from oyun.icisleri_atama i where i.hedef = p.id and i.tur = 'vali' and i.durum = 'aktif' and (i.bitis is null or i.bitis > t) limit 1;
  return jsonb_build_object('acik', oyun.uzaktan_modul_acik('genelkurmay'), 'kadro', y.kadro, 'hafta_sinir', y.hafta_puan, 'kurulus', krl, 'sonraki_sura', oyun.asker_sura_sonraki(t), 'odenek_puan', y.odenek_puan,
    'emir', case when y.emir_at > t - interval '7 days' then jsonb_build_object('metin', y.emir, 'zaman', y.emir_at) end,
    'rutbeler', (select jsonb_agg(jsonb_build_object('no', r.no, 'ad', r.ad, 'kadro', r.kadro, 'puan', r.puan, 'odenek', r.odenek, 'kisi', coalesce((select jsonb_agg(oyun.asker_kisi(x.user_id) || jsonb_build_object('puan', x.puan) order by x.puan desc, x.giris) from oyun.asker x where x.durum = 'gorevde' and x.rutbe = r.no), '[]'::jsonb)) order by r.no desc) from oyun.asker_rutbe r),
    'ben', case when a.user_id is not null then jsonb_build_object('rutbe', a.rutbe, 'ad', oyun.gorunen_ad(p.id), 'puan', a.puan, 'giris', a.giris, 'gorev_bit', a.gorev_bit, 'hafta', (select coalesce(sum(x.puan), 0) from oyun.asker_puan x where x.user_id = p.id and x.zaman >= hb),
        'nobet', exists (select 1 from oyun.asker_puan x where x.user_id = p.id and x.tur = 'nobet' and x.gun = (t at time zone 'Europe/Istanbul')::date),
        'gerekli', (select case when krl then ceil(r.puan / 4.0) else r.puan end from oyun.asker_rutbe r where r.no = a.rutbe + 1 and r.no < 8), 'maas', case when a.rutbe = 8 then round(oyun.asker_maasi(p.id) / 30) end) end,
    'engel', case when a.user_id is null then oyun.asker_ol_engel(p) end, 'siyaset_engel', case when a.user_id is null then oyun.asker_siyaset_engel(p.id) end,
    'gorevler', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'tur', g.tur, 'baslik', g.baslik, 'il', (select ad from oyun.iller where id = g.il_id), 'puan', g.puan, 'bit', g.bit, 'kisi', (select count(*) from oyun.asker_gorev_kisi k where k.gorev_id = g.id), 'katildim', exists (select 1 from oyun.asker_gorev_kisi k where k.gorev_id = g.id and k.user_id = p.id)) order by g.bit) from oyun.asker_gorev g where g.bit > t), '[]'::jsonb),
    'yetki', jsonb_build_object('toren', bak or a.rutbe = 8, 'toren_engel', (select to_char((max(g.bas) + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') from oyun.asker_gorev g where g.tur = 'toren' and g.bas > t - interval '7 days'), 'emir', coalesce(a.rutbe = 8, false), 'cb', cb,
      'afet', (select jsonb_agg(jsonb_build_object('id', f.id, 'il', i.ad, 'olay', f.olay, 'bit', f.mudahale_son)) from oyun.sigorta_sehir_afetleri f join oyun.iller i on i.id = f.il_id where f.il_id = vil and f.durum = 'mudahale' and f.mudahale_son > t and not exists (select 1 from oyun.asker_gorev g where g.afet_id = f.id))),
    'gkb_secim', (select jsonb_build_object('son', z.gkb_son, 'adaylar', (select jsonb_agg(oyun.asker_kisi(q.u) || jsonb_build_object('rutbe', (select r.ad from oyun.asker x join oyun.asker_rutbe r on r.no = x.rutbe where x.user_id = q.u)) order by q.n) from unnest(z.gkb_aday) with ordinality q(u, n) where oyun.asker_mi(q.u))) from oyun.asker_sura z where z.gkb_aday is not null and z.gkb_atanan is null and z.gkb_son > t order by z.id desc limit 1),
    'sura', case when s.id is not null then jsonb_build_object('id', s.id, 'bit', s.bit, 'durum', s.durum, 'kurulus', s.kurulus, 'uyeyim', p.id = any(s.uyeler), 'uyeler', (select jsonb_agg(oyun.asker_kisi(u) || jsonb_build_object('unvan', oyun.unvan(u), 'oy', exists (select 1 from oyun.asker_sura_oy o join oyun.asker_sura_madde m on m.id = o.madde_id where m.sura_id = s.id and o.uye = u))) from unnest(s.uyeler) u),
      'maddeler', coalesce((select jsonb_agg(oyun.asker_kisi(m.user_id) || jsonb_build_object('id', m.id, 'tur', m.tur, 'rutbe', r.ad, 'simdi', (select ad from oyun.asker_rutbe where no = case when m.tur = 'terfi' then m.rutbe - 1 else (select x.rutbe from oyun.asker x where x.user_id = m.user_id) end), 'puan', m.puan, 'ben', m.user_id = p.id, 'oyum', (select o.oy from oyun.asker_sura_oy o where o.madde_id = m.id and o.uye = p.id), 'evet', case when s.durum = 'bitti' then m.evet end, 'hayir', case when s.durum = 'bitti' then m.hayir end, 'sonuc', m.sonuc) order by m.tur desc, m.rutbe desc, m.puan desc) from oyun.asker_sura_madde m join oyun.asker_rutbe r on r.no = m.rutbe where m.sura_id = s.id), '[]'::jsonb)) end);
end $f$;
create or replace function public.asker_ol() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); e text; t timestamptz := oyun.simdi();
begin
  perform pg_advisory_xact_lock(hashtext('asker_ol')); e := oyun.asker_ol_engel(p); if e is not null then raise exception '%', e; end if;
  insert into oyun.asker(user_id, giris, rutbe_at) values (p.id, t, t) on conflict (user_id) do update set rutbe = 1, puan = 0, durum = 'gorevde', giris = t, rutbe_at = t, ayrilma = null, neden = null;
  return public.asker_durum();
end $f$;
create or replace function public.asker_ayril() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem();
begin if not oyun.asker_mi(p.id) then raise exception 'Subay değilsin.'; end if; perform oyun.asker_bitir(p.id, 'istifa', oyun.simdi()); return public.asker_durum(); end $f$;
create or replace function public.asker_nobet() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); v int;
begin
  perform 1 from oyun.asker where user_id = p.id and durum = 'gorevde' for update; if not found then raise exception 'Subay değilsin.'; end if;
  if exists (select 1 from oyun.asker_puan where user_id = p.id and tur = 'nobet' and gun = (t at time zone 'Europe/Istanbul')::date) then raise exception 'Bugünkü nöbetini tuttun. Yarın yine gel.'; end if;
  v := oyun.asker_puan_ekle(p.id, 'nobet', 4, null, t); return public.asker_durum() || jsonb_build_object('kazandin', v);
end $f$;
create or replace function public.asker_gorev_katil(p_gorev bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); g oyun.asker_gorev; v int;
begin
  perform 1 from oyun.asker where user_id = p.id and durum = 'gorevde' for update; if not found then raise exception 'Subay değilsin.'; end if;
  select * into g from oyun.asker_gorev where id = p_gorev; if g.id is null or g.bit <= t then raise exception 'Bu görevin süresi doldu.'; end if;
  insert into oyun.asker_gorev_kisi(gorev_id, user_id, zaman) values (g.id, p.id, t) on conflict do nothing; if not found then raise exception 'Bu göreve zaten katıldın.'; end if;
  v := oyun.asker_puan_ekle(p.id, g.tur, g.puan, g.id, t); return public.asker_durum() || jsonb_build_object('kazandin', v);
end $f$;
create or replace function public.asker_toren_ac(p_baslik text, p_il int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); b text := btrim(regexp_replace(coalesce(p_baslik, ''), '\s+', ' ', 'g'));
begin
  if not (coalesce(oyun.bakanlik_yetkilisi('savunma') = p.id, false) or exists (select 1 from oyun.asker where user_id = p.id and durum = 'gorevde' and rutbe = 8)) then raise exception 'Töreni Millî Savunma Bakanı ya da Genelkurmay Başkanı düzenler.'; end if;
  if char_length(b) not between 5 and 60 then raise exception 'Törenin adı 5 ile 60 karakter arasında olmalı.'; end if; if oyun.kufurlu(b) then raise exception 'Bu ad uygun değil.'; end if;
  if not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Törenin yapılacağı ili seç.'; end if; perform pg_advisory_xact_lock(hashtext('asker_toren'));
  if exists (select 1 from oyun.asker_gorev where tur = 'toren' and bas > t - interval '7 days') then raise exception 'Haftada bir tören düzenlenebilir.'; end if;
  perform oyun.asker_gorev_ac('toren', b, p_il, p.id, 10, t + interval '24 hours', null, t); perform oyun.olay('icraat', format('%s ilinde tören: %s.', (select ad from oyun.iller where id = p_il), b), p_il::smallint, null, t);
  return public.asker_durum();
end $f$;
create or replace function public.asker_birlik_iste(p_afet bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); f oyun.sigorta_sehir_afetleri; i text;
begin
  select * into f from oyun.sigorta_sehir_afetleri where id = p_afet for update; if f.id is null or f.durum <> 'mudahale' or f.mudahale_son <= t then raise exception 'Bu afet için birlik isteme süresi doldu.'; end if;
  if (oyun.il_valisi(f.il_id)).hedef is distinct from p.id then raise exception 'Birliği yalnız o ilin valisi ister.'; end if; if exists (select 1 from oyun.asker_gorev where afet_id = f.id) then raise exception 'Bu afet için birlik zaten istendi.'; end if;
  select ad into i from oyun.iller where id = f.il_id; perform oyun.asker_gorev_ac('afet', i || ' afet yardımı', f.il_id, p.id, 20, f.mudahale_son, f.id, t);
  perform oyun.olay('afet', format('%s Valisi, %s için askerî birlik istedi.', i, lower(f.olay)), f.il_id, null, t); return public.asker_durum();
end $f$;
create or replace function public.asker_sura_oyla(p_madde bigint, p_oy boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); m oyun.asker_sura_madde; s oyun.asker_sura;
begin
  select * into m from oyun.asker_sura_madde where id = p_madde; select * into s from oyun.asker_sura where id = m.sura_id;
  if s.id is null or s.durum <> 'acik' or s.bit <= t then raise exception 'Oylama bitti.'; end if; if not (p.id = any(s.uyeler)) then raise exception 'Askerî Şûra üyesi değilsin.'; end if; if m.user_id = p.id then raise exception 'Kendin için oy kullanamazsın.'; end if;
  if m.tur = 'gkb' then
    if not coalesce(p_oy, false) then delete from oyun.asker_sura_oy where madde_id = m.id and uye = p.id; return public.asker_durum(); end if;
    if (select count(*) from oyun.asker_sura_oy o join oyun.asker_sura_madde x on x.id = o.madde_id where x.sura_id = s.id and x.tur = 'gkb' and o.uye = p.id and x.id <> m.id) >= 3 then raise exception 'En çok üç ad önerebilirsin.'; end if;
  end if;
  insert into oyun.asker_sura_oy(madde_id, uye, oy, zaman) values (m.id, p.id, coalesce(p_oy, false), t) on conflict (madde_id, uye) do update set oy = excluded.oy, zaman = excluded.zaman;
  return public.asker_durum();
end $f$;
create or replace function public.asker_gkb_ata(p_kad text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); h oyun.profiller := oyun.profil_bul(p_kad); s oyun.asker_sura;
begin
  if oyun.makam_sahibi('cb') is distinct from p.id then raise exception 'Genelkurmay Başkanı''nı Cumhurbaşkanı atar.'; end if;
  select * into s from oyun.asker_sura where gkb_aday is not null and gkb_atanan is null and gkb_son > t order by id desc limit 1 for update; if s.id is null then raise exception 'Bekleyen bir öneri yok.'; end if;
  if not (h.id = any(s.gkb_aday)) or not oyun.asker_mi(h.id) then raise exception 'Yalnız Şûra''nın önerdiği adlardan birini atayabilirsin.'; end if;
  update oyun.asker_sura set gkb_atanan = h.id where id = s.id; perform oyun.asker_gkb_yap(h.id, t); return public.asker_durum();
end $f$;
create or replace function public.asker_emir(p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.asker_islem(); t timestamptz := oyun.simdi(); m text;
begin
  if not exists (select 1 from oyun.asker where user_id = p.id and durum = 'gorevde' and rutbe = 8) then raise exception 'Günlük emri Genelkurmay Başkanı yayımlar.'; end if;
  if (select emir_at from oyun.asker_ayar) > t - interval '20 hours' then raise exception 'Günde bir emir yayımlanır.'; end if; m := oyun.metin_temizle(p_metin, 240);
  update oyun.asker_ayar set emir = m, emir_at = t; return public.asker_durum();
end $f$;

/* ---------------- bağlantılar ---------------- */
create or replace trigger asker_tatbikat after insert on oyun.dunya_islem for each row when (new.tur = 'tatbikat') execute function oyun.tg_asker_tatbikat();
create or replace trigger asker_makam before insert on oyun.makamlar for each row execute function oyun.tg_asker_makam();
create or replace trigger asker_parti before update of parti_id on oyun.profiller for each row when (new.parti_id is not null and new.parti_id is distinct from old.parti_id) execute function oyun.tg_asker_siyaset('id');
do $g$ declare x text[]; begin
  foreach x slice 1 in array array[['adaylar','user_id'],['aday_teklif','hedef'],['bel_aday_teklif','hedef'],['ara_mv_basvuru','user_id'],['parti_uye_basvuru','user_id'],['kurucu_basvuru','kurucu'],['miting_katilim','user_id'],['sokak_katilim_kayit','user_id'],['sokak_cagri_imza','user_id'],['isen_eylem_katilim','user_id']] loop
    execute format('create or replace trigger asker_siyaset before insert on oyun.%I for each row execute function oyun.tg_asker_siyaset(%L)', x[1], x[2]);
  end loop; end $g$;
create or replace trigger unvan_kuyruk_trg after insert or delete or update on oyun.asker for each row execute function oyun.unvan_kuyruga_yaz('user_id');
select oyun_yonetim.yama('oyun.unvan_hesap(uuid)', $a$coalesce(oyun.unvan_hesap_asil(u), oyun.makam_yrd_unvan(u))$a$, $b$coalesce(oyun.unvan_hesap_asil(u), oyun.makam_yrd_unvan(u), oyun.asker_unvan(u))$b$);
select oyun_yonetim.yama('oyun.makam_maas_toplam(uuid,timestamp with time zone)', $a$ y where y.v > 0),$a$, $b$ y where y.v > 0
    union all select z.v, false from (select oyun.asker_maasi(u) v) z where z.v > 0),$b$);
select oyun_yonetim.yama('oyun.afet_hasar_tick()', $a$* a.siddet * (1 - a.azaltma));$a$, $b$* a.siddet * (1 - least(0.55, a.azaltma + a.asker_azaltma)));$b$);

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['asker_rutbe','asker_ayar','asker','asker_puan','asker_gorev','asker_gorev_kisi','asker_sura','asker_sura_madde','asker_sura_oy','asker_odenek'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'asker\_%' loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'asker\_%' or p.proname like 'tg\_asker\_%' or p.proname = 'on2_tick') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
