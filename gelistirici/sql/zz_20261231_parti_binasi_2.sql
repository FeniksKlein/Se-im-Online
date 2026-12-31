-- 31.12.2026 · PARTİ BİNASI, 2. ADIM — kalan 8 odanın içi: myk, gby, basin, hukuk, arge, akademi, genclik, muze. zz_20261231_parti_binasi.sql'den SONRA.
-- Yazılı işler tek tabloda (gmo_yazi) ve tek çağrıda (gm_yazi). Kollar 08.2026'dan beri sunucuda hazırdı, ekranı yoktu: gm_kol o işlevleri odanın içinden açar.
-- Basın toplantısı yeni bir sistem değil: Siyaset Merkezi'nin canlı yayını; oda günlük hakkı ve gazeteci başına soru sayısını artırır, saat verdirir.
-- Kararlar, sertifikalar ve projeler para, oy, delege ya da makam vermez. Odalar ekranlar yayınlandıktan sonra gmo_katalog.acik ile açılır.
set local lock_timeout = '4s';

create table if not exists oyun.gmo_yazi(id bigint generated always as identity primary key, parti_id bigint not null references oyun.partiler(id), oda text not null references oyun.gmo_katalog(kod),
  tur text not null check (tur in ('karar', 'kapi', 'gorev', 'soru', 'fikir', 'taslak', 'madde', 'proje', 'eser', 'defter')), ust bigint references oyun.gmo_yazi(id) on delete cascade,
  yazan uuid references oyun.profiller(id) on delete set null, hedef uuid references oyun.profiller(id) on delete set null, baslik text, metin text, durum text not null, no integer, son timestamptz,
  veri jsonb not null default '{}', gizli boolean not null default false, zaman timestamptz not null, sonuc_at timestamptz);
create index if not exists gmo_yazi_parti on oyun.gmo_yazi(parti_id, tur, id desc) where not gizli;
create index if not exists gmo_yazi_ust on oyun.gmo_yazi(ust) where ust is not null;
create index if not exists gmo_yazi_yazan on oyun.gmo_yazi(yazan, tur, zaman desc);
create index if not exists gmo_yazi_son on oyun.gmo_yazi(son) where durum = 'acik' and tur in ('karar', 'proje');
create table if not exists oyun.gmo_yazi_oy(yazi_id bigint not null references oyun.gmo_yazi(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, oy integer not null, gun date, primary key (yazi_id, user_id));
create table if not exists oyun.gmo_avukat(parti_id bigint not null references oyun.partiler(id), user_id uuid not null references oyun.profiller(id) on delete cascade, durum text not null check (durum in ('davet', 'aktif')), zaman timestamptz not null, primary key (parti_id, user_id));
create table if not exists oyun.gmo_ders(kod text primary key, sira smallint not null, sev smallint not null, ad text not null, cevap smallint[] not null);
create table if not exists oyun.gmo_ders_sonuc(user_id uuid not null references oyun.profiller(id) on delete cascade, ders text not null references oyun.gmo_ders(kod), puan smallint not null, deneme integer not null default 1, son timestamptz not null, gecti_at timestamptz, primary key (user_id, ders));
create table if not exists oyun.gmo_gezi(parti_id bigint not null references oyun.partiler(id), user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (parti_id, user_id));
alter table oyun.gmo_bulusma drop constraint if exists gmo_bulusma_oda_check;
alter table oyun.gmo_bulusma add constraint gmo_bulusma_oda_check check (oda in ('konferans', 'teras', 'myk', 'akademi', 'genclik'));

update oyun.gmo_katalog k set seviyeler = v.s::jsonb from (values
  ('myk', '["Haftada 3 toplantı","Haftada 7 toplantı","Haftada 14 toplantı, il başkanları da katılır"]'),
  ('gby', '["5 açık görev","12 açık görev","25 açık görev ve haftalık rapor"]'),
  ('basin', '["Kişi başı günde 1 toplantı, gazeteciye 3 soru","Günde 2 toplantı, 4 soru","Günde 3 toplantı, 5 soru"]'),
  ('arge', '["1 ortak kanun taslağı","3 ortak taslak","6 ortak taslak"]'),
  ('akademi', '["4 hazır ders, haftada 2 canlı ders","7 hazır ders, haftada 4 canlı ders","10 hazır ders, haftada 7 canlı ders"]'),
  ('genclik', '["Haftada 1 proje, 2 toplantı","Haftada 2 proje, 4 toplantı","Haftada 3 proje, 7 toplantı"]')) v(kod, s) where k.kod = v.kod;
insert into oyun.gmo_ders(kod, sira, sev, ad, cevap) values
  ('ilk', 1, 1, 'Oyuna sağlam başla', '{1,0,2,1,0}'), ('parti', 2, 1, 'Parti nasıl çalışır?', '{0,2,1,0,2}'), ('aday', 3, 1, 'Aday olmak', '{2,1,0,2,1}'), ('sandik', 4, 1, 'Sandık günü', '{1,2,0,1,2}'),
  ('meclis', 5, 2, 'Bir kanunun yolculuğu', '{0,1,2,0,1}'), ('dhondt', 6, 2, 'Oy nasıl sandalye olur?', '{2,0,1,2,0}'), ('cb', 7, 2, 'Cumhurbaşkanı ve kabine', '{1,0,2,1,0}'),
  ('belediye', 8, 3, 'Şehri yönetmek', '{0,2,1,0,2}'), ('anayasa', 9, 3, 'Anayasa değişikliği', '{2,1,0,2,1}'), ('soz', 10, 3, 'Meydanda ve kürsüde konuşmak', '{1,2,0,1,0}')
on conflict (kod) do update set sira = excluded.sira, sev = excluded.sev, ad = excluded.ad, cevap = excluded.cevap;

/* ================= buluşma: yeni odalar ================= */
create or replace function oyun.gmo_bulusma_hak(p_oda text, s int) returns int language sql immutable set search_path = '' as $f$
  select case p_oda when 'konferans' then (array[3, 5, 7])[s] when 'myk' then (array[3, 7, 14])[s] else (array[2, 4, 7])[s] end $f$;
create or replace function oyun.gmo_bulusma_kap(p_oda text, s int) returns int language sql immutable set search_path = '' as $f$
  select case p_oda when 'konferans' then (array[150, 400, 1000])[s] when 'teras' then (array[100, 250, 500])[s] when 'myk' then 120 else (array[50, 100, 250])[s] end $f$;
create or replace function oyun.gmo_kol_baskani(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$ select exists (select 1 from oyun.parti_kol k where k.parti_id = p_parti and k.baskan = u) $f$;
create or replace function oyun.gmo_ders_sayi(u uuid) returns int language sql stable set search_path = '' as $f$ select count(*)::int from oyun.gmo_ders_sonuc d where d.user_id = u and d.gecti_at is not null $f$;
create or replace function oyun.gmo_kurar(p oyun.profiller, p_oda text, t timestamptz) returns boolean language sql stable set search_path = '' as $f$
  select oyun.gmo_yonetim(p.id, p.parti_id) or (p_oda = 'genclik' and oyun.gmo_kol_baskani(p.id, p.parti_id)) or (p_oda = 'akademi' and p.parti_at < t - interval '14 days' and oyun.gmo_ders_sayi(p.id) >= 4) $f$;
create or replace function oyun.gmo_bulusma_veri(p oyun.profiller, p_oda text, s int, t timestamptz) returns jsonb language plpgsql stable set search_path = '' as $f$
declare b oyun.gmo_bulusma := oyun.gmo_etkin_bulusma(p.parti_id, p_oda, t);
begin
  if p_oda = 'myk' and b.id is not null and not oyun.gmo_konusur(p.id, b) then b := null; end if;
  return jsonb_build_object('bulusma', oyun.gmo_bulusma_json(b, p.id, t), 'kurar', oyun.gmo_kurar(p, p_oda, t), 'hafta_hak', oyun.gmo_bulusma_hak(p_oda, s),
    'hafta_kul', (select count(*) from oyun.gmo_bulusma x where x.parti_id = p.parti_id and x.oda = p_oda and not x.iptal and x.zaman > t - interval '7 days'), 'kapasite', oyun.gmo_bulusma_kap(p_oda, s), 'gece', false,
    'koltuk', case when b.id is not null then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id)), '[]'::jsonb) from (select y.user_id from oyun.gmo_yer y where y.bulusma_id = b.id order by y.soz desc, y.zaman limit 16) z) end);
end $f$;
/* MYK toplantısında konuşma hakkı davetlilerindir (yönetim; 3. seviyede il başkanları): davetliye yer baştan ayrılır. */
create or replace function oyun.gmo_konusur(u uuid, b oyun.gmo_bulusma) returns boolean language sql stable set search_path = '' as $f$
  select b.duzenleyen is not distinct from u or oyun.gmo_yonetim(u, b.parti_id) or exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = u and y.soz) $f$;
create or replace function oyun.gmo_kanal(p oyun.profiller, k text) returns text language plpgsql stable set search_path = '' as $f$
declare o text := substr(k, 5); s int; t timestamptz := oyun.simdi(); b oyun.gmo_bulusma;
begin
  if p.parti_id is null or o !~ '^(lokal-[1-9][0-9]?|konferans|teras|myk|akademi|genclik)$' then return null; end if;
  s := oyun.gmo_sev(p.parti_id, split_part(o, '-', 1)); if s < 1 then return null; end if;
  if o like 'lokal-%' then if substr(o, 7)::int > oyun.gmo_masa_sayi(s) then return null; end if;
  else
    if o = 'teras' and oyun.gmo_secim_gecesi(t) then return 'oda:' || p.parti_id || ':teras'; end if;
    b := oyun.gmo_etkin_bulusma(p.parti_id, o, t);
    if b.id is null or t < b.bas - interval '5 minutes' or not (oyun.gmo_konusur(p.id, b) or (o <> 'myk' and exists (select 1 from oyun.gmo_yer y where y.bulusma_id = b.id and y.user_id = p.id))) then return null; end if;
  end if;
  return 'oda:' || p.parti_id || ':' || o;
end $f$;
create or replace function oyun.gmo_kanal_yazar(p oyun.profiller, k text) returns boolean language plpgsql stable set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); b oyun.gmo_bulusma;
begin
  if oyun.gmo_kanal(p, k) is null or oyun.pdk_askida(p.id, p.parti_id, t) is not null then return false; end if;
  if k in ('oda:konferans', 'oda:akademi') then b := oyun.gmo_etkin_bulusma(p.parti_id, substr(k, 5), t); return b.id is not null and oyun.gmo_konusur(p.id, b); end if;
  return true;
end $f$;
create or replace function oyun.gmo_kanal_ad(k text) returns text language sql stable set search_path = '' as $f$
  select coalesce((select pa.kisa || ' ' from oyun.partiler pa where pa.id::text = nullif(split_part(k, ':', 2), '') and split_part(k, ':', 3) <> ''), '') || case when x like 'lokal-%' then 'Lokali · ' || oyun.gmo_masa_ad(substr(x, 7)::int) when x = 'konferans' then 'Konferans Salonu' when x = 'teras' then 'Terası'
      when x = 'myk' then 'Yönetim Kurulu' when x = 'akademi' then 'Akademisi · canlı ders' when x = 'genclik' then 'Gençlik ve Kadın Merkezi' else 'binası' end
    from (select case when split_part(k, ':', 3) <> '' then split_part(k, ':', 3) else split_part(k, ':', 2) end x) z $f$;
select oyun_yonetim.yama('oyun.kanal_yaz_hata(text)', $a$when kod = 'oda:konferans' then$a$, $b$when kod in ('oda:konferans', 'oda:akademi') then$b$);
create or replace function public.gm_bulusma_kur(p_oda text, p_konu text, p_bas timestamptz, p_sure int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); s int; m text; b timestamptz; k text; ad text; n int; q bigint; x text;
begin
  if p_oda is null or p_oda not in ('konferans', 'teras', 'myk', 'akademi', 'genclik') then raise exception 'Oda bulunamadı.'; end if;
  s := oyun.gmo_sev(p.parti_id, p_oda); select g.ad into ad from oyun.gmo_katalog g where g.kod = p_oda; if s < 1 then raise exception 'Partinin çalışan bir % odası yok.', ad; end if;
  if not oyun.gmo_kurar(p, p_oda, t) then raise exception '%', case p_oda when 'genclik' then 'Toplantıyı kol başkanları, genel başkan ya da yardımcıları kurar.' when 'akademi' then 'Canlı dersi yönetim ya da akademide en az 4 ders bitirmiş, 14 gündür partide olan üyeler açar.' else 'Buluşmayı genel başkan ya da yardımcıları kurar.' end; end if;
  perform oyun.susturma_engel(p, t, 'buluşma kuramazsın'); if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken buluşma kuramazsın.'; end if;
  m := oyun.dm_metin(p_konu, 5, 80, 'Konu'); if p_sure is null or p_sure not in (30, 60, 90, 120) then raise exception 'Süre 30, 60, 90 ya da 120 dakika olabilir.'; end if;
  b := oyun.gr_saat(p_bas); if b is null or b < t + interval '9 minutes' then raise exception 'Buluşma en erken 10 dakika sonrasına kurulur; partililer haberi görüp gelebilsin.'; end if;
  if b > t + interval '7 days' then raise exception 'Buluşma en geç 7 gün sonrasına kurulabilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('gmo_bulusma'), p.parti_id::int);
  if exists (select 1 from oyun.gmo_bulusma y where y.parti_id = p.parti_id and y.oda = p_oda and not y.iptal and y.bit > t) then raise exception 'Bu salonda planlı ya da süren bir buluşma var.'; end if;
  select count(*) into n from oyun.gmo_bulusma y where y.parti_id = p.parti_id and y.oda = p_oda and not y.iptal and y.zaman > t - interval '7 days';
  if n >= oyun.gmo_bulusma_hak(p_oda, s) then raise exception 'Bu haftaki buluşma hakkı doldu.'; end if;
  if (select count(*) from oyun.gmo_bulusma y where y.parti_id = p.parti_id and y.zaman > t - interval '24 hours') >= 8 then raise exception 'Bir günde en çok 8 buluşma kurulabilir.'; end if;
  insert into oyun.gmo_bulusma(parti_id, oda, konu, duzenleyen, bas, bit, kapasite, zaman) values (p.parti_id, p_oda, m, p.id, b, b + make_interval(mins => p_sure), oyun.gmo_bulusma_kap(p_oda, s), t) returning id into q;
  insert into oyun.gmo_yer(bulusma_id, user_id, zaman) values (q, p.id, t); select kisa into k from oyun.partiler where id = p.parti_id;
  x := format('%s · %s: “%s”. %s. ', k, ad, m, oyun.gr_tr(b));
  if p_oda = 'myk' then
    insert into oyun.gmo_yer(bulusma_id, user_id, zaman, soz) select q, z.u, t, true from (select pa.gb u from oyun.partiler pa where pa.id = p.parti_id union select g.user_id from oyun.parti_gby g where g.parti_id = p.parti_id
      union select i.user_id from oyun.il_baskanlik i where s = 3 and i.parti_id = p.parti_id and i.aktif) z join oyun.profiller pr on pr.id = z.u and pr.parti_id = p.parti_id where z.u <> p.id on conflict do nothing;
    insert into oyun.bildirimler(user_id, zaman, metin) select y.user_id, t, x || 'Toplantıya çağrıldın: Genel Merkez › ' || ad || '.' from oyun.gmo_yer y where y.bulusma_id = q and y.user_id <> p.id;
  else perform oyun.gmo_duyur(p.parti_id, p.id, x || 'Yerini ayırt: Genel Merkez › ' || ad || '.', t); end if;
  return public.gm_oda(p_oda);
end $f$;
select oyun_yonetim.yama('public.gm_bulusma(bigint,text,text)', $a$  if p_islem = 'yer' then$a$, $b$  if b.oda = 'myk' and not oyun.gmo_konusur(p.id, b) then raise exception 'Bu toplantı yalnız davetlilere açık.'; end if;
  if p_islem = 'yer' then$b$);
select oyun_yonetim.yama('public.gm_bina(bigint)', $a$where b.parti_id = pid and not b.iptal and b.bit > t) end, 'secim_gecesi'$a$, $b$where b.parti_id = pid and b.oda <> 'myk' and not b.iptal and b.bit > t) end, 'secim_gecesi'$b$);

/* ================= yazılar ================= */
create or replace function oyun.gmo_yazi_json(y oyun.gmo_yazi, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', y.id, 'tur', y.tur, 'baslik', y.baslik, 'metin', y.metin, 'durum', y.durum, 'no', y.no, 'son', y.son, 'veri', y.veri, 'zaman', y.zaman, 'sonuc_at', y.sonuc_at, 'yazan', oyun.gmo_kisi(y.yazan), 'hedef', oyun.gmo_kisi(y.hedef), 'benim', y.yazan is not distinct from u,
    'arti', coalesce((select sum(o.oy) from oyun.gmo_yazi_oy o where o.yazi_id = y.id and o.oy > 0), 0), 'kisi', (select count(*) from oyun.gmo_yazi_oy o where o.yazi_id = y.id), 'oyum', (select o.oy from oyun.gmo_yazi_oy o where o.yazi_id = y.id and o.user_id = u),
    'gun', (select o.gun from oyun.gmo_yazi_oy o where o.yazi_id = y.id and o.user_id = u)) $f$;
create or replace function oyun.gmo_yazilar(p_parti bigint, p_tur text, p_durum text[], u uuid, p_adet int) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_agg(oyun.gmo_yazi_json(z.*, u) order by z.id desc), '[]'::jsonb) from (select y.* from oyun.gmo_yazi y where y.parti_id = p_parti and y.tur = p_tur and y.durum = any (p_durum) and not y.gizli order by y.id desc limit p_adet) z $f$;
create or replace function oyun.gmo_parti_avukati(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.gmo_avukat a join oyun.profiller x on x.id = a.user_id and x.parti_id = a.parti_id where a.parti_id = p_parti and a.user_id = u and a.durum = 'aktif') $f$;
/* karar: herkes oy verince, kabul salt çoğunluğa ulaşınca ya da 48 saat dolunca kapanır (süre dolunca en az üçte biri oy vermiş ve kabul retten çok olmalı) */
create or replace function oyun.gmo_karar_bak(p_id bigint, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare y oyun.gmo_yazi; n int; e int; h int; d text; nn int;
begin
  select * into y from oyun.gmo_yazi where id = p_id and tur = 'karar' and durum = 'acik' for update; if y.id is null then return; end if;
  select count(*) into n from (select pa.gb u from oyun.partiler pa where pa.id = y.parti_id union select g.user_id from oyun.parti_gby g where g.parti_id = y.parti_id) z join oyun.profiller pr on pr.id = z.u and pr.parti_id = y.parti_id;
  select count(*) filter (where o.oy = 1), count(*) filter (where o.oy = 0) into e, h from oyun.gmo_yazi_oy o where o.yazi_id = y.id and oyun.gmo_yonetim(o.user_id, y.parti_id);
  d := case when e * 2 > n then 'kabul' when h * 2 >= n and h > 0 and h >= e then 'ret' when e + h >= n or y.son <= t then case when e > h and (e + h) * 3 >= n then 'kabul' else 'ret' end end;
  if d is null then return; end if;
  if d = 'kabul' then perform pg_advisory_xact_lock(hashtext('gmo_karar_no'), y.parti_id::int); select coalesce(max(no), 0) + 1 into nn from oyun.gmo_yazi where parti_id = y.parti_id and tur = 'karar'; end if;
  update oyun.gmo_yazi set durum = d, no = nn, sonuc_at = t, veri = veri || jsonb_build_object('evet', e, 'hayir', h, 'uye', n) where id = y.id;
  insert into oyun.bildirimler(user_id, zaman, metin) select z.u, t, format(case d when 'kabul' then 'Yönetim kurulu kararı kabul edildi (No %3$s): “%1$s”. %2$s Genel Merkez › Karar defteri.' else 'Yönetim kurulu teklifi kabul edilmedi: “%1$s”. %2$s Genel Merkez › Yönetim Kurulu Salonu.' end, left(y.metin, 90), e || ' kabul, ' || h || ' ret.', nn)
    from (select pa.gb u from oyun.partiler pa where pa.id = y.parti_id union select g.user_id from oyun.parti_gby g where g.parti_id = y.parti_id) z where z.u is not null;
end $f$;

create or replace function public.gm_yazi(p_islem text, p_id bigint default null, p_baslik text default null, p_metin text default null, p_kad text default null, p_sayi int default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g date := oyun.gmo_gun(t); y oyun.gmo_yazi; u oyun.gmo_yazi; h oyun.profiller; pid bigint := p.parti_id; o text; s int; yon boolean; gb boolean; k text; m text; b text; n int; r bigint; v jsonb; yz boolean; gu uuid;
begin
  if not oyun.uzaktan_modul_acik('parti_binasi') then raise exception 'Parti binası şu an kapalı.'; end if;
  if p_id is not null and p_islem not in ('defter') then
    select * into y from oyun.gmo_yazi where id = p_id and not gizli for update; if y.id is null then raise exception 'Kayıt bulunamadı; kaldırılmış olabilir.'; end if;
    if p_islem = 'sil' and y.parti_id is distinct from pid and oyun.yetkili(p.id, 'sikayet') then update oyun.gmo_yazi set gizli = true where id = y.id; perform oyun.mod_log(p, 'parti_binasi_gizle', oyun.kad(y.yazan), left(coalesce(y.baslik || ' · ', '') || coalesce(y.metin, ''), 400)); return jsonb_build_object('tamam', true); end if;
  end if;
  o := case when p_islem in ('karar', 'oy') then 'myk' when p_islem in ('kapi', 'gorev', 'bitir', 'iptal') then 'gby' when p_islem = 'soru' or p_islem like 'avukat%' then 'hukuk' when p_islem in ('fikir', 'begen', 'programa', 'taslak', 'madde', 'madde_kabul', 'madde_ret', 'duzenle', 'sun') then 'arge'
    when p_islem in ('proje', 'destek') then 'genclik' when p_islem in ('eser', 'eser_kabul', 'eser_ret', 'defter') then 'muze' else y.oda end;
  if o is null or (y.id is not null and y.oda <> o) then raise exception 'Geçersiz işlem.'; end if;
  if p_islem = 'defter' then pid := coalesce(p_id, pid); elsif pid is null or (y.id is not null and y.parti_id <> pid) then raise exception 'Bunun için bu partinin üyesi olmalısın.'; end if;
  s := oyun.gmo_sev(pid, o); if s < 1 then raise exception 'Bu oda şu an çalışmıyor.'; end if;
  select kisa, pa.gb is not distinct from p.id, nullif(pa.gb, p.id) into k, gb, gu from oyun.partiler pa where id = pid; yon := oyun.gmo_yonetim(p.id, pid);
  yz := p_islem in ('karar', 'kapi', 'gorev', 'cevap', 'soru', 'fikir', 'taslak', 'madde', 'duzenle', 'sun', 'proje', 'eser', 'defter');
  if yz then perform oyun.yazabilir_mi(p, t); if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken bunu yapamazsın.'; end if; end if;
  if p_islem in ('karar', 'gorev', 'proje') or (p_islem like 'taslak%') then perform pg_advisory_xact_lock(hashtext('gmo_' || p_islem), pid::int); end if;

  if p_islem = 'karar' then
    if not yon then raise exception 'Karar teklifini genel başkan ve yardımcıları verir.'; end if;
    if (select count(*) from oyun.gmo_yazi where parti_id = pid and tur = 'karar' and durum = 'acik' and not gizli) >= 5 then raise exception 'Oylanan 5 teklif var. Önce onlar sonuçlansın.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, metin, durum, son, zaman) values (pid, o, 'karar', p.id, oyun.dm_metin(p_metin, 10, 400, 'Karar metni'), 'acik', t + interval '48 hours', t) returning * into y;
    insert into oyun.gmo_yazi_oy values (y.id, p.id, 1, g);
    insert into oyun.bildirimler(user_id, zaman, metin) select z.u, t, format('%s Yönetim Kurulu''nda oylama: “%s”. 48 saatin var: Genel Merkez › Yönetim Kurulu Salonu.', k, left(y.metin, 90)) from (select pa.gb u from oyun.partiler pa where pa.id = pid union select x.user_id from oyun.parti_gby x where x.parti_id = pid) z where z.u is not null and z.u <> p.id;
    perform oyun.gmo_karar_bak(y.id, t);
  elsif p_islem = 'oy' then
    if not yon then raise exception 'Kararları genel başkan ve yardımcıları oylar.'; end if; if y.tur <> 'karar' or y.durum <> 'acik' or y.son <= t then raise exception 'Bu oylama bitti.'; end if;
    if p_sayi is null or p_sayi not in (0, 1) then raise exception 'Kabul ya da ret seç.'; end if;
    insert into oyun.gmo_yazi_oy values (y.id, p.id, p_sayi, g) on conflict (yazi_id, user_id) do update set oy = excluded.oy, gun = excluded.gun; perform oyun.gmo_karar_bak(y.id, t);
  elsif p_islem in ('kapi', 'gorev') then
    h := oyun.profil_bul(p_kad); if h.id is null or not exists (select 1 from oyun.parti_gby x where x.parti_id = pid and x.user_id = h.id) then raise exception 'Bu kişi genel başkan yardımcısı değil.'; end if;
    if p_islem = 'kapi' then
      if h.id = p.id then raise exception 'Kendi kapını çalamazsın.'; end if;
      if exists (select 1 from oyun.gmo_yazi where parti_id = pid and tur = 'kapi' and yazan = p.id and hedef = h.id and durum = 'acik' and not gizli) then raise exception 'Bu yardımcıya yazdığın bir konu cevap bekliyor.'; end if;
      if (select count(*) from oyun.gmo_yazi where yazan = p.id and tur = 'kapi' and zaman > t - interval '24 hours') >= 3 then raise exception 'Bir günde en çok 3 kapı çalabilirsin.'; end if;
      insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, hedef, metin, durum, son, zaman) values (pid, o, 'kapi', p.id, h.id, oyun.dm_metin(p_metin, 10, 500, 'Konu'), 'acik', t + interval '48 hours', t);
      perform oyun.bildir(h.id, format('%s kapını çaldı: “%s”. Cevabını Genel Merkez › Yardımcılar Katı''ndan yaz.', oyun.gorunen_ad(p.id), left(btrim(p_metin), 90)), t);
    else
      if not gb then raise exception 'Görevi genel başkan verir.'; end if; if p_sayi is null or p_sayi not between 1 and 14 then raise exception 'Süre 1 ile 14 gün arasında olmalı.'; end if;
      if (select count(*) from oyun.gmo_yazi where parti_id = pid and tur = 'gorev' and durum = 'acik' and not gizli) >= (array[5, 12, 25])[s] then raise exception 'Açık görev sayısı doldu (%). Biten görevler kapanınca yenisini ver.', (array[5, 12, 25])[s]; end if;
      insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, hedef, metin, durum, son, zaman) values (pid, o, 'gorev', p.id, h.id, oyun.dm_metin(p_metin, 5, 300, 'Görev'), 'acik', t + make_interval(days => p_sayi), t);
      perform oyun.bildir(h.id, format('Genel başkan sana görev verdi: “%s”. Süre %s gün. Genel Merkez › Yardımcılar Katı.', left(btrim(p_metin), 90), p_sayi), t);
    end if;
  elsif p_islem = 'cevap' then
    if y.durum <> 'acik' or y.tur not in ('kapi', 'soru') then raise exception 'Bu konu kapanmış.'; end if;
    if (y.tur = 'kapi' and y.hedef is distinct from p.id) or (y.tur = 'soru' and not oyun.gmo_parti_avukati(p.id, pid)) then raise exception '%', case y.tur when 'kapi' then 'Bunu yalnız sorulan yardımcı cevaplar.' else 'Soruları partinin avukatları cevaplar.' end; end if;
    if y.yazan = p.id then raise exception 'Kendi sorunu cevaplayamazsın.'; end if; m := oyun.dm_metin(p_metin, 2, 1000, 'Cevap');
    update oyun.gmo_yazi set durum = 'cevap', sonuc_at = t, veri = veri || jsonb_build_object('cevap', m, 'cevaplayan', oyun.gorunen_ad(p.id)), hedef = p.id where id = y.id;
    if y.yazan is not null then perform oyun.bildir(y.yazan, format('%s cevap verdi: “%s”. Tamamı: Genel Merkez › %s.', oyun.gorunen_ad(p.id), left(m, 90), case y.tur when 'kapi' then 'Yardımcılar Katı' else 'Hukuk Bürosu' end), t); end if;
  elsif p_islem = 'bitir' then
    if y.tur <> 'gorev' or y.durum <> 'acik' or y.hedef is distinct from p.id then raise exception 'Bu görev sende açık değil.'; end if;
    update oyun.gmo_yazi set durum = 'bitti', sonuc_at = t where id = y.id; if y.yazan is not null then perform oyun.bildir(y.yazan, format('%s görevi bitirdi: “%s”. Genel Merkez › Yardımcılar Katı.', oyun.gorunen_ad(p.id), left(y.metin, 90)), t); end if;
  elsif p_islem = 'iptal' then
    if y.tur <> 'gorev' or y.durum <> 'acik' or not gb then raise exception 'Görevi yalnız genel başkan geri alır.'; end if; update oyun.gmo_yazi set durum = 'iptal', sonuc_at = t where id = y.id;
  elsif p_islem = 'soru' then
    if not exists (select 1 from oyun.gmo_avukat a where a.parti_id = pid and a.durum = 'aktif') then raise exception 'Partinin henüz avukatı yok.'; end if;
    if exists (select 1 from oyun.gmo_yazi where parti_id = pid and tur = 'soru' and yazan = p.id and durum = 'acik' and not gizli) then raise exception 'Cevap bekleyen bir sorun var.'; end if;
    if (select count(*) from oyun.gmo_yazi where yazan = p.id and tur = 'soru' and zaman > t - interval '7 days') >= 5 then raise exception 'Haftada en çok 5 soru sorabilirsin.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, metin, durum, zaman) values (pid, o, 'soru', p.id, oyun.dm_metin(p_metin, 10, 800, 'Soru'), 'acik', t);
    insert into oyun.bildirimler(user_id, zaman, metin) select a.user_id, t, format('%s partinin hukuk bürosuna soru sordu: “%s”. Genel Merkez › Hukuk Bürosu.', oyun.gorunen_ad(p.id), left(btrim(p_metin), 90)) from oyun.gmo_avukat a where a.parti_id = pid and a.durum = 'aktif' and a.user_id <> p.id;
  elsif p_islem = 'avukat_davet' then
    if not (gb or oyun.gby_yetkili(p.id, pid, 'hukuk')) then raise exception 'Parti avukatını genel başkan ya da hukuk yetkisi verdiği yardımcısı seçer.'; end if;
    h := oyun.profil_bul(p_kad); if h.id is null or h.parti_id is distinct from pid then raise exception 'Parti avukatı partinin üyesi olmalı.'; end if; if not oyun.avukat_mi(h.id) then raise exception '% şu an avukatlık yapamıyor (ruhsat, baro kaydı ya da görev engeli).', oyun.gorunen_ad(h.id); end if;
    perform pg_advisory_xact_lock(hashtext('gmo_avukat'), pid::int); delete from oyun.gmo_avukat a where a.parti_id = pid and (not exists (select 1 from oyun.profiller x where x.id = a.user_id and x.parti_id = pid) or (a.durum = 'davet' and a.zaman < t - interval '3 days'));
    if exists (select 1 from oyun.gmo_avukat where parti_id = pid and user_id = h.id) then raise exception 'Bu avukat zaten kadroda ya da davetli.'; end if;
    if (select count(*) from oyun.gmo_avukat where parti_id = pid) >= (array[1, 2, 4])[s] then raise exception 'Avukat kadrosu dolu (%).', (array[1, 2, 4])[s]; end if;
    insert into oyun.gmo_avukat values (pid, h.id, case when h.id = p.id then 'aktif' else 'davet' end, t); if h.id <> p.id then perform oyun.bildir(h.id, format('%s seni parti avukatlığına çağırıyor. Kabul için: Genel Merkez › Hukuk Bürosu (3 gün).', k), t); end if;
  elsif p_islem = 'avukat_yanit' then
    if p_sayi = 1 then if not oyun.avukat_mi(p.id) then raise exception 'Şu an avukatlık yapamıyorsun.'; end if; update oyun.gmo_avukat set durum = 'aktif', zaman = t where parti_id = pid and user_id = p.id and durum = 'davet'; else delete from oyun.gmo_avukat where parti_id = pid and user_id = p.id and durum = 'davet'; end if;
    if not found then raise exception 'Bekleyen davetin yok.'; end if; if gu is not null then perform oyun.bildir(gu, format(case p_sayi when 1 then '%s parti avukatı oldu. Genel Merkez › Hukuk Bürosu.' else '%s parti avukatlığını kabul etmedi. Genel Merkez › Hukuk Bürosu.' end, oyun.gorunen_ad(p.id)), t); end if;
  elsif p_islem = 'avukat_cikar' then
    h := oyun.profil_bul(p_kad); if h.id is distinct from p.id and not (gb or oyun.gby_yetkili(p.id, pid, 'hukuk')) then raise exception 'Kadroyu genel başkan ya da hukuk yetkisi verdiği yardımcısı düzenler.'; end if;
    delete from oyun.gmo_avukat where parti_id = pid and user_id = h.id; if not found then raise exception 'Bu kişi kadroda değil.'; end if;
  elsif p_islem = 'fikir' then
    if (select count(*) from oyun.gmo_yazi where yazan = p.id and tur = 'fikir' and zaman > t - interval '24 hours') >= 3 then raise exception 'Bir günde en çok 3 fikir bırakabilirsin.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, metin, durum, zaman) values (pid, o, 'fikir', p.id, oyun.dm_metin(p_metin, 10, 400, 'Fikir'), 'acik', t);
  elsif p_islem = 'begen' then
    if y.tur <> 'fikir' then raise exception 'Geçersiz işlem.'; end if; if y.yazan = p.id then raise exception 'Kendi fikrini destekleyemezsin.'; end if;
    delete from oyun.gmo_yazi_oy where yazi_id = y.id and user_id = p.id; if not found then insert into oyun.gmo_yazi_oy values (y.id, p.id, 1, g); end if;
  elsif p_islem = 'programa' then
    if not yon then raise exception 'Fikri parti programına yönetim alır.'; end if; if y.tur <> 'fikir' or y.durum <> 'acik' then raise exception 'Bu fikir zaten programda.'; end if;
    update oyun.gmo_yazi set durum = 'programda', sonuc_at = t where id = y.id; if y.yazan is not null and y.yazan <> p.id then perform oyun.bildir(y.yazan, format('Fikrin parti programına alındı: “%s”. Genel Merkez › Politika Atölyesi.', left(y.metin, 90)), t); end if;
  elsif p_islem = 'taslak' then
    if not (yon or oyun.aktif_vekil(p.id)) then raise exception 'Taslağı yönetim ya da partinin milletvekilleri açar; herkes madde önerir.'; end if;
    if (select count(*) from oyun.gmo_yazi where parti_id = pid and tur = 'taslak' and durum = 'acik' and not gizli) >= (array[1, 3, 6])[s] then raise exception 'Açık taslak hakkı doldu (%). Önce birini Meclis''e sun ya da kaldır.', (array[1, 3, 6])[s]; end if;
    b := oyun.dm_metin(p_baslik, 5, 120, 'Başlık'); insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, baslik, metin, durum, veri, zaman) values (pid, o, 'taslak', p.id, b, oyun.dm_metin(p_metin, 10, 5000, 'Metin'), 'acik', '{"surum": 1}', t);
  elsif p_islem = 'madde' then
    if y.tur <> 'taslak' or y.durum <> 'acik' then raise exception 'Bu taslak kapanmış.'; end if;
    if (select count(*) from oyun.gmo_yazi where yazan = p.id and tur = 'madde' and zaman > t - interval '24 hours') >= 5 then raise exception 'Bir günde en çok 5 madde önerebilirsin.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, ust, yazan, metin, durum, zaman) values (pid, o, 'madde', y.id, p.id, oyun.dm_metin(p_metin, 10, 1000, 'Madde'), 'acik', t);
    if y.yazan is not null and y.yazan <> p.id then perform oyun.bildir(y.yazan, format('%s “%s” taslağına madde önerdi. Genel Merkez › Politika Atölyesi.', oyun.gorunen_ad(p.id), left(y.baslik, 60)), t); end if;
  elsif p_islem in ('madde_kabul', 'madde_ret') then
    if y.tur <> 'madde' or y.durum <> 'acik' then raise exception 'Bu öneri kapanmış.'; end if; select * into u from oyun.gmo_yazi where id = y.ust and not gizli for update;
    if u.id is null or u.durum <> 'acik' then raise exception 'Bu taslak kapanmış.'; end if; if not (yon or u.yazan = p.id) then raise exception 'Öneriyi taslağın sahibi ya da yönetim değerlendirir.'; end if;
    if p_islem = 'madde_kabul' then if length(u.metin) + length(y.metin) > 7000 then raise exception 'Taslak çok uzadı; önce metni kısalt.'; end if;
      update oyun.gmo_yazi set metin = u.metin || E'\n\n' || y.metin, veri = veri || jsonb_build_object('surum', coalesce((u.veri ->> 'surum')::int, 1) + 1) where id = u.id; end if;
    update oyun.gmo_yazi set durum = case p_islem when 'madde_kabul' then 'kabul' else 'ret' end, sonuc_at = t where id = y.id;
    if y.yazan is not null and y.yazan <> p.id then perform oyun.bildir(y.yazan, format('“%s” taslağına önerdiğin madde %s. Genel Merkez › Politika Atölyesi.', left(u.baslik, 60), case p_islem when 'madde_kabul' then 'metne eklendi' else 'eklenmedi' end), t); end if;
  elsif p_islem = 'duzenle' then
    if y.tur <> 'taslak' or y.durum <> 'acik' then raise exception 'Bu taslak kapanmış.'; end if; if not (yon or y.yazan = p.id) then raise exception 'Metni taslağın sahibi ya da yönetim düzenler.'; end if;
    if p_sayi is distinct from coalesce((y.veri ->> 'surum')::int, 1) then raise exception 'Sen yazarken taslak değişti. Metnini kopyala, sayfayı yenileyip yeniden dene.'; end if;
    update oyun.gmo_yazi set metin = oyun.dm_metin(p_metin, 10, 7000, 'Metin'), veri = veri || jsonb_build_object('surum', p_sayi + 1) where id = y.id;
  elsif p_islem = 'sun' then
    if y.tur <> 'taslak' or y.durum <> 'acik' then raise exception 'Bu taslak kapanmış.'; end if; v := public.kanun_teklif('serbest', y.baslik, y.metin);
    update oyun.gmo_yazi set durum = 'meclis', sonuc_at = t, hedef = p.id, veri = veri || jsonb_build_object('kanun', v -> 'id') where id = y.id;
    insert into oyun.bildirimler(user_id, zaman, metin) select z.u, t, format('Birlikte yazdığınız “%s” taslağı Meclis''e sunuldu (%s). Genel Merkez › Politika Atölyesi.', left(y.baslik, 60), oyun.gorunen_ad(p.id)) from (select y.yazan u union select x.yazan from oyun.gmo_yazi x where x.ust = y.id and x.durum = 'kabul') z where z.u is not null and z.u <> p.id;
  elsif p_islem = 'proje' then
    if not oyun.gmo_kurar(p, 'genclik', t) then raise exception 'Projeyi kol başkanları, genel başkan ya da yardımcıları başlatır.'; end if; if p_kad is null or p_kad not in ('fidan', 'kitap', 'mama', 'sahil') then raise exception 'Projenin türünü seç.'; end if;
    if (select count(*) from oyun.gmo_yazi where parti_id = pid and tur = 'proje' and zaman > t - interval '7 days' and not gizli) >= s then raise exception 'Bu haftaki proje hakkı doldu (%).', s; end if;
    b := oyun.dm_metin(p_baslik, 5, 60, 'Projenin adı'); n := least(400, greatest(5, oyun.gmo_aktif(pid, t)));
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, baslik, durum, son, veri, zaman) values (pid, o, 'proje', p.id, b, 'acik', t + interval '7 days', jsonb_build_object('cesit', p_kad, 'hedef', n), t);
    perform oyun.gmo_duyur(pid, p.id, format('%s yeni bir gönüllü projesi başlattı: “%s”. Günde bir kez destek ver: Genel Merkez › Gençlik ve Kadın Merkezi.', k, b), t);
  elsif p_islem = 'destek' then
    if y.tur <> 'proje' or y.durum <> 'acik' or y.son <= t then raise exception 'Bu proje bitti.'; end if;
    insert into oyun.gmo_yazi_oy as q values (y.id, p.id, 1, g) on conflict (yazi_id, user_id) do update set oy = q.oy + 1, gun = excluded.gun where q.gun < excluded.gun; if not found then raise exception 'Bugün destek verdin. Yarın yine gel.'; end if;
    select sum(oy) into n from oyun.gmo_yazi_oy where yazi_id = y.id;
    if n >= (y.veri ->> 'hedef')::int then update oyun.gmo_yazi set durum = 'tamam', sonuc_at = t where id = y.id;
      insert into oyun.bildirimler(user_id, zaman, metin) select q.user_id, t, format('“%s” projesi tamamlandı! Emeğin için teşekkürler: Genel Merkez › Gençlik ve Kadın Merkezi.', y.baslik) from oyun.gmo_yazi_oy q where q.yazi_id = y.id;
      perform oyun.olay('parti', format('%s gönüllüleri “%s” projesini tamamladı', k, y.baslik), null, pid, t); end if;
  elsif p_islem = 'eser' then
    if (select count(*) from oyun.gmo_yazi where yazan = p.id and tur = 'eser' and durum = 'acik' and not gizli) >= 2 then raise exception 'Karar bekleyen 2 eserin var.'; end if; r := nullif(regexp_replace(coalesce(p_kad, ''), '\D', '', 'g'), '')::bigint;
    if p_kad like 'mazbata:%' then select jsonb_build_object('cesit', 'mazbata', 'ref', x.id, 'makam', oyun.makam_ad(x.tur, x.il_id, x.bakanlik), 'bas', x.bas) into v from oyun.makamlar x where x.id = r and x.user_id = p.id and x.parti_id = pid;
    elsif p_kad like 'afis:%' then select jsonb_build_object('cesit', 'afis', 'ref', x.id) into v from oyun.afis x where x.id = r and x.sahip_tur = 'parti' and x.sahip_id = pid and not x.silindi;
    elsif p_kad = 'hatira' then v := '{"cesit": "hatira"}'; end if;
    if v is null then raise exception 'Bağışlayacağın eseri seç.'; end if;
    if v ? 'ref' and exists (select 1 from oyun.gmo_yazi where parti_id = pid and tur = 'eser' and durum in ('acik', 'vitrin') and not gizli and veri ->> 'cesit' = v ->> 'cesit' and veri -> 'ref' = v -> 'ref') then raise exception 'Bu eser zaten müzede ya da karar bekliyor.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, baslik, metin, durum, veri, zaman) values (pid, o, 'eser', p.id, oyun.dm_metin(p_baslik, 3, 60, 'Eserin adı'), oyun.dm_metin(p_metin, 5, 300, 'Hikâyesi'), 'acik', v, t);
    if gu is not null then perform oyun.bildir(gu, format('%s parti müzesine eser bağışladı: “%s”. Vitrine almak için: Genel Merkez › Parti Müzesi.', oyun.gorunen_ad(p.id), btrim(p_baslik)), t); end if;
  elsif p_islem in ('eser_kabul', 'eser_ret') then
    if not yon then raise exception 'Vitrini yönetim düzenler.'; end if; if y.tur <> 'eser' or y.durum <> 'acik' then raise exception 'Bu eser için karar verilmiş.'; end if;
    if p_islem = 'eser_kabul' then perform pg_advisory_xact_lock(hashtext('gmo_eser'), pid::int); if (select count(*) from oyun.gmo_yazi where parti_id = pid and tur = 'eser' and durum = 'vitrin' and not gizli) >= (array[6, 15, 40])[s] then raise exception 'Vitrin dolu (%). Müzeyi büyüt ya da bir eseri kaldır.', (array[6, 15, 40])[s]; end if; end if;
    update oyun.gmo_yazi set durum = case p_islem when 'eser_kabul' then 'vitrin' else 'ret' end, sonuc_at = t where id = y.id;
    if y.yazan is not null and y.yazan <> p.id then perform oyun.bildir(y.yazan, format(case p_islem when 'eser_kabul' then '“%s” parti müzesinin vitrininde! Genel Merkez › Parti Müzesi.' else '“%s” vitrine alınmadı. Genel Merkez › Parti Müzesi.' end, y.baslik), t); end if;
  elsif p_islem = 'defter' then
    if s < 3 then raise exception 'Bu müzenin ziyaretçi defteri yok.'; end if; if exists (select 1 from oyun.gmo_yazi where parti_id = pid and tur = 'defter' and yazan = p.id and zaman > t - interval '24 hours') then raise exception 'Deftere günde bir kez yazabilirsin.'; end if;
    insert into oyun.gmo_yazi(parti_id, oda, tur, yazan, metin, durum, zaman) values (pid, o, 'defter', p.id, oyun.dm_metin(p_metin, 5, 160, 'Yazı'), 'acik', t);
  elsif p_islem = 'sil' then
    if not (yon or y.yazan = p.id or oyun.yetkili(p.id, 'sikayet')) then raise exception 'Bunu yalnız yazan ya da yönetim kaldırır.'; end if;
    if y.tur = 'gorev' or (y.tur = 'karar' and y.durum <> 'acik') or (y.tur = 'taslak' and y.durum = 'meclis') then raise exception 'Bu kayıt kaldırılamaz.'; end if; if y.tur = 'karar' and y.yazan <> p.id and not gb then raise exception 'Teklifi yalnız veren ya da genel başkan geri çeker.'; end if;
    update oyun.gmo_yazi set gizli = true where id = y.id;
  else raise exception 'Geçersiz işlem.'; end if;
  if yz then update oyun.profiller set son_mesaj = t where id = p.id; end if;
  return public.gm_oda(o, pid);
end $f$;

/* ================= akademi ================= */
create or replace function public.gm_ders_bitir(p_kod text, p_cevap int[]) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye(); t timestamptz := oyun.simdi(); d oyun.gmo_ders; s int := oyun.gmo_sev(p.parti_id, 'akademi'); n int; x oyun.gmo_ders_sonuc;
begin
  select * into d from oyun.gmo_ders where kod = p_kod; if s < 1 or d.kod is null or d.sev > s then raise exception 'Bu ders partinin akademisinde henüz yok.'; end if;
  if coalesce(cardinality(p_cevap), 0) <> cardinality(d.cevap) then raise exception 'Bütün soruları cevapla.'; end if;
  select * into x from oyun.gmo_ders_sonuc where user_id = p.id and ders = d.kod; if x.son > t - interval '5 minutes' and x.gecti_at is null then raise exception 'Derse bir daha göz at; 5 dakika sonra yeniden deneyebilirsin.'; end if;
  select count(*) into n from generate_subscripts(d.cevap, 1) i where d.cevap[i] = p_cevap[i];
  insert into oyun.gmo_ders_sonuc(user_id, ders, puan, son, gecti_at) values (p.id, d.kod, n, t, case when n >= 4 then t end) on conflict (user_id, ders) do update set puan = greatest(oyun.gmo_ders_sonuc.puan, excluded.puan), deneme = oyun.gmo_ders_sonuc.deneme + 1, son = t, gecti_at = coalesce(oyun.gmo_ders_sonuc.gecti_at, excluded.gecti_at);
  return public.gm_oda('akademi') || jsonb_build_object('sonuc', jsonb_build_object('ders', d.kod, 'dogru', n, 'gecti', n >= 4));
end $f$;

/* ================= kollar: var olan işlevler, odanın içinden ================= */
create or replace function public.gm_kol(p_islem text, p_tur text, p_kad text default null, p_tutar numeric default null, p_id bigint default null, p_tip text default null, p_il int default null, p_baslik text default null, p_metin text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.gmo_uye();
begin
  if oyun.gmo_sev(p.parti_id, 'genclik') < 1 then raise exception 'Partinin çalışan bir Gençlik ve Kadın Merkezi yok.'; end if;
  if p_islem = 'katil' then perform public.kol_katil(p.parti_id, p_tur); elsif p_islem = 'ayril' then perform public.kol_ayril(p.parti_id, p_tur); elsif p_islem = 'baskan' then perform public.kol_baskan_ata(p.parti_id, p_tur, p_kad); elsif p_islem = 'gorevden' then perform public.kol_baskan_gorevden_al(p.parti_id, p_tur);
  elsif p_islem = 'butce' then perform public.kol_butce_aktar(p.parti_id, p_tur, p_tutar); elsif p_islem = 'bagis' then perform public.kol_bagis(p.parti_id, p_tur, p_tutar);
  elsif p_islem = 'etkinlik' then perform oyun.yazabilir_mi(p, oyun.simdi()); perform public.kol_etkinlik_duzenle(p.parti_id, p_tur, p_tip, p_il, p_baslik, p_metin); elsif p_islem = 'katilim' then perform public.kol_etkinlik_katil(p_id);
  elsif p_islem = 'duyuru' then perform oyun.yazabilir_mi(p, oyun.simdi()); perform public.kol_duyuru_yap(p.parti_id, p_tur, p_baslik, p_metin); else raise exception 'Geçersiz işlem.'; end if;
  return public.gm_oda('genclik');
end $f$;
select oyun_yonetim.yama('public.kol_etkinlik_duzenle(bigint,text,text,integer,text,text)', $a$düzenliyor (24 saat). Partiler › %s › Kollar.', (select kisa from oyun.partiler where id = p_parti), oyun.kol_ad(p_tur), ilad, b,
                                    (select kisa from oyun.partiler where id = p_parti))$a$, $b$düzenliyor (24 saat). Genel Merkez › Gençlik ve Kadın Merkezi.', (select kisa from oyun.partiler where id = p_parti), oyun.kol_ad(p_tur), ilad, b)$b$);

/* ================= basın toplantısı: odanın etkisi ================= */
create or replace function oyun.gmo_basin_hak(u uuid, p_parti bigint) returns int language sql stable set search_path = '' as $f$ select greatest(1, oyun.gmo_sev(p_parti, 'basin')) $f$;
create or replace function oyun.gmo_soru_hak(c oyun.canli_yayin) returns int language sql stable set search_path = '' as $f$ select 2 + case when c.tur = 'basin' then oyun.gmo_sev(c.parti_id, 'basin') else 0 end $f$;
select oyun_yonetim.yama('public.canli_yayin_ac(text,text,timestamptz,bigint)', $a$    if exists (select 1 from oyun.canli_yayin where sahibi = p.id and tur = 'basin' and not iptal and oyun.sm_gun(bas) = oyun.sm_gun(t)) then$a$, $b$    /*PARTI_BINASI*/ if p_bas is not null and oyun.gmo_sev(p.parti_id, 'basin') > 0 then return oyun.gmo_basin_planla(p, b, p_bas, t); end if;
    if (select count(*) from oyun.canli_yayin where sahibi = p.id and tur = 'basin' and not iptal and oyun.sm_gun(bas) = oyun.sm_gun(t)) >= oyun.gmo_basin_hak(p.id, p.parti_id) or exists (select 1 from oyun.canli_yayin where sahibi = p.id and tur = 'basin' and not iptal and bas <= t and bit > t) then$b$);
select oyun_yonetim.yama('public.canli_yayin_yaz(bigint,text,bigint)', $a$where yayin_id = c.id and user_id = p.id) >= 2 then
      raise exception 'Bir basın toplantısında en fazla 2 soru sorabilirsin.'; end if;$a$, $b$where yayin_id = c.id and user_id = p.id) >= oyun.gmo_soru_hak(c) then
      raise exception 'Bu basın toplantısında en fazla % soru sorabilirsin.', oyun.gmo_soru_hak(c); end if; /*PARTI_BINASI*/$b$);
select oyun_yonetim.yama('public.canli_yayin_detay(bigint,bigint)', $a$ 'simdi', t);$a$, $b$ 'soru_hak', oyun.gmo_soru_hak(c), /*PARTI_BINASI*/ 'simdi', t);$b$);
create or replace function oyun.gmo_basin_planla(p oyun.profiller, b text, p_bas timestamptz, t timestamptz) returns jsonb language plpgsql set search_path = '' as $f$
declare c oyun.canli_yayin; v timestamptz := date_trunc('minute', p_bas);
begin
  if v < t + interval '9 minutes' or v > t + interval '3 days' then raise exception 'Basın toplantısı 10 dakika ile 3 gün sonrası arasına kurulur.'; end if;
  if (select count(*) from oyun.canli_yayin x where x.sahibi = p.id and x.tur = 'basin' and not x.iptal and oyun.sm_gun(x.bas) = oyun.sm_gun(v)) >= oyun.gmo_basin_hak(p.id, p.parti_id) then raise exception 'O gün için basın toplantısı hakkın doldu.'; end if;
  if exists (select 1 from oyun.canli_yayin x where x.parti_id = p.parti_id and x.tur = 'basin' and not x.iptal and x.bas < v + interval '30 minutes' and x.bit > v) then raise exception 'O saatte partinin başka bir basın toplantısı var.'; end if;
  insert into oyun.canli_yayin(tur, sahibi, parti_id, baslik, bas, bit, olusturma, basladi_bildirildi) values ('basin', p.id, p.parti_id, b, v, v + interval '30 minutes', t, false) returning * into c;
  insert into oyun.bildirimler(user_id, zaman, metin) select z.x, t, format('%s basın toplantısı yapacak: “%s”. %s. Gazeteci olarak soru sorabilirsin: Siyaset Merkezi › Canlı yayınlar.', oyun.gorunen_ad(p.id), b, oyun.gr_tr(v)) from (select g.sahip x from oyun.oyuncu_gazeteleri g where g.aktif union select y.user_id from oyun.gazete_yazarlar y join oyun.oyuncu_gazeteleri g on g.id = y.gazete_id and g.aktif where y.aktif) z where z.x <> p.id;
  return oyun.canli_yayin_json(c, p.id, t);
end $f$;

/* ================= odaların verisi ================= */
create or replace function oyun.gmo_oda2(p oyun.profiller, pid bigint, p_oda text, s int, t timestamptz) returns jsonb language plpgsql set search_path = '' as $f$
declare u uuid := p.id; uye boolean := coalesce(p.parti_id = pid, false); yon boolean := uye and oyun.gmo_yonetim(p.id, pid); gb uuid; ay timestamptz := date_trunc('month', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'; hf timestamptz := date_trunc('week', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  select pa.gb into gb from oyun.partiler pa where pa.id = pid;
  if p_oda = 'myk' then return oyun.gmo_bulusma_veri(p, p_oda, s, t) || jsonb_build_object('yonetim', yon, 'uyeler', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.u) || jsonb_build_object('gorev', z.g) order by z.s), '[]'::jsonb) from (select gb u, 'Genel Başkan' g, 0 s where gb is not null union all select x.user_id, coalesce(x.gorev, 'Genel Başkan Yardımcısı'), x.sira from oyun.parti_gby x where x.parti_id = pid) z),
      'acik', case when yon then oyun.gmo_yazilar(pid, 'karar', '{acik}', u, 10) end, 'defter', oyun.gmo_yazilar(pid, 'karar', '{kabul}', u, 30), 'ret', case when yon then oyun.gmo_yazilar(pid, 'karar', '{ret}', u, 5) end);
  elsif p_oda = 'gby' then return jsonb_build_object('gb_mi', gb is not distinct from u, 'gorev_hak', (array[5, 12, 25])[s], 'yardimcilar', (select coalesce(jsonb_agg(oyun.gmo_kisi(x.user_id) || jsonb_build_object('gorev', x.gorev, 'ben', x.user_id = u, 'acik', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'gorev' and y.hedef = x.user_id and y.durum = 'acik' and not y.gizli),
        'bitti', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'gorev' and y.hedef = x.user_id and y.durum = 'bitti' and y.sonuc_at >= ay), 'cevap', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'kapi' and y.hedef = x.user_id and y.durum = 'cevap' and y.sonuc_at >= ay),
        'bekleyen', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'kapi' and y.hedef = x.user_id and y.durum = 'acik' and not y.gizli)) order by x.sira), '[]'::jsonb) from oyun.parti_gby x where x.parti_id = pid),
      'gorevler', oyun.gmo_yazilar(pid, 'gorev', '{acik}', u, 25), 'gelen', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(z.*, u) order by z.id), '[]'::jsonb) from (select y.* from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'kapi' and y.durum = 'acik' and not y.gizli and (y.hedef = u or gb = u) order by y.id limit 25) z),
      'sorularim', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(z.*, u) order by z.id desc), '[]'::jsonb) from (select y.* from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'kapi' and y.yazan = u and not y.gizli order by y.id desc limit 5) z),
      'rapor', case when s = 3 then (select jsonb_build_object('bas', hf - interval '7 days', 'verilen', count(*) filter (where y.tur = 'gorev' and y.zaman >= hf - interval '7 days' and y.zaman < hf), 'biten', count(*) filter (where y.durum = 'bitti' and y.sonuc_at >= hf - interval '7 days' and y.sonuc_at < hf), 'geciken', count(*) filter (where y.tur = 'gorev' and y.durum = 'acik' and y.son < t), 'cevap', count(*) filter (where y.durum = 'cevap' and y.sonuc_at >= hf - interval '7 days' and y.sonuc_at < hf))
        from oyun.gmo_yazi y where y.parti_id = pid and y.tur in ('gorev', 'kapi') and not y.gizli) end);
  elsif p_oda = 'basin' then return jsonb_build_object('konusur', uye and oyun.sm_siyasetci(u), 'gazeteci', oyun.sm_gazeteci(u), 'hak', oyun.gmo_basin_hak(u, pid), 'soru', 2 + s, 'bugun', (select count(*) from oyun.canli_yayin c where c.sahibi = u and c.tur = 'basin' and not c.iptal and oyun.sm_gun(c.bas) = oyun.sm_gun(t)),
      'liste', (select coalesce(jsonb_agg(oyun.canli_yayin_json(z.*, u, t) || jsonb_build_object('kisi', oyun.gmo_kisi(z.sahibi)) order by z.bas desc), '[]'::jsonb) from (select c.* from oyun.canli_yayin c where c.parti_id = pid and c.tur = 'basin' and not c.iptal order by c.bas desc limit 12) z));
  elsif p_oda = 'hukuk' then return jsonb_build_object('secer', uye and (gb is not distinct from u or oyun.gby_yetkili(u, pid, 'hukuk')), 'hak', (array[1, 2, 4])[s], 'avukatim', oyun.gmo_parti_avukati(u, pid), 'davetim', exists (select 1 from oyun.gmo_avukat a where a.parti_id = pid and a.user_id = u and a.durum = 'davet'),
      'avukatlar', (select coalesce(jsonb_agg(oyun.gmo_kisi(a.user_id) || jsonb_build_object('durum', a.durum, 'cevap', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'soru' and y.hedef = a.user_id and y.durum = 'cevap')) order by a.durum, a.zaman), '[]'::jsonb) from oyun.gmo_avukat a join oyun.profiller x on x.id = a.user_id and x.parti_id = pid where a.parti_id = pid),
      'aday', case when gb is not distinct from u or oyun.gby_yetkili(u, pid, 'hukuk') then (select coalesce(jsonb_agg(oyun.gmo_kisi(z.id)), '[]'::jsonb) from (select x.id from oyun.avukat_ruhsat r join oyun.profiller x on x.id = r.user_id where x.parti_id = pid and x.son_gorulme > t - interval '7 days' and oyun.avukat_mi(x.id) and not exists (select 1 from oyun.gmo_avukat a where a.parti_id = pid and a.user_id = x.id) order by x.son_gorulme desc limit 20) z) end,
      'sorular', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(z.*, u) order by z.durum, z.id desc), '[]'::jsonb) from (select y.* from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'soru' and not y.gizli and (y.yazan = u or oyun.gmo_parti_avukati(u, pid)) order by (y.durum = 'acik') desc, y.id desc limit 20) z),
      'davalar', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'tur', d.tur, 'davaci', d.davaci_parti = pid, 'karsi', coalesce(case when d.davaci_parti = pid then coalesce((select kisa from oyun.partiler where id = d.davali_parti), oyun.gorunen_ad(d.davali), d.davali_kurum_ad) else coalesce((select kisa from oyun.partiler where id = d.davaci_parti), oyun.gorunen_ad(d.davaci)) end, '—'), 'durum', d.durum, 'kesin', d.kesin, 'karar', d.karar, 'acilis', d.acilis, 'savunma_son', d.savunma_son) order by d.id desc), '[]'::jsonb)
        from (select * from oyun.adliye_davalar x where x.davaci_parti = pid or x.davali_parti = pid order by x.id desc limit 15) d));
  elsif p_oda = 'arge' then return jsonb_build_object('yonetim', yon, 'vekil', oyun.aktif_vekil(u), 'hak', (array[1, 3, 6])[s], 'fikirler', (select coalesce(jsonb_agg(z.j order by (z.j ->> 'arti')::int desc, z.id desc), '[]'::jsonb) from (select y.id, oyun.gmo_yazi_json(y.*, u) j from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'fikir' and y.durum = 'acik' and not y.gizli and y.zaman > t - interval '30 days' order by y.id desc limit 60) z),
      'program', oyun.gmo_yazilar(pid, 'fikir', '{programda}', u, 20), 'taslaklar', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(y.*, u) || jsonb_build_object('oneriler', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(m.*, u) order by m.id), '[]'::jsonb) from (select * from oyun.gmo_yazi q where q.ust = y.id and q.durum = 'acik' and not q.gizli order by q.id limit 20) m), 'emek', (select count(distinct q.yazan) from oyun.gmo_yazi q where q.ust = y.id and q.durum = 'kabul')) order by y.id desc), '[]'::jsonb) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'taslak' and y.durum = 'acik' and not y.gizli),
      'meclis', oyun.gmo_yazilar(pid, 'taslak', '{meclis}', u, 8));
  elsif p_oda = 'akademi' then return oyun.gmo_bulusma_veri(p, p_oda, s, t) || jsonb_build_object('dersler', (select jsonb_agg(jsonb_build_object('kod', d.kod, 'ad', d.ad, 'sev', d.sev, 'puan', x.puan, 'gecti', x.gecti_at) order by d.sira) from oyun.gmo_ders d left join oyun.gmo_ders_sonuc x on x.ders = d.kod and x.user_id = u), 'gectim', oyun.gmo_ders_sayi(u),
      'basarili', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('n', z.n)), '[]'::jsonb) from (select d.user_id, count(*) n from oyun.gmo_ders_sonuc d join oyun.profiller x on x.id = d.user_id and x.parti_id = pid and not coalesce(x.yasakli, false) where d.gecti_at is not null group by 1 order by 2 desc, max(d.gecti_at) limit 10) z));
  elsif p_oda = 'genclik' then return oyun.gmo_bulusma_veri(p, p_oda, s, t) || jsonb_build_object('kol', public.parti_kollari(pid), 'baslatir', oyun.gmo_kurar(p, 'genclik', t), 'proje_hak', s, 'proje_kul', (select count(*) from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'proje' and y.zaman > t - interval '7 days' and not y.gizli), 'bugun', oyun.gmo_gun(t),
      'projeler', oyun.gmo_yazilar(pid, 'proje', '{acik}', u, 5), 'biten', oyun.gmo_yazilar(pid, 'proje', '{tamam}', u, 8));
  elsif p_oda = 'muze' then
    insert into oyun.gmo_gezi values (pid, u, t) on conflict (parti_id, user_id) do update set zaman = excluded.zaman;
    return jsonb_build_object('yonetim', yon, 'hak', (array[6, 15, 40])[s], 'gezen', (select count(*) from oyun.gmo_gezi where parti_id = pid), 'kurulus', (select pa.kurulus from oyun.partiler pa where pa.id = pid), 'kurucu', (select oyun.gmo_kisi(pa.kurucu) from oyun.partiler pa where pa.id = pid and pa.kurucu is not null),
      'baskanlar', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('bas', z.bas, 'bit', z.bit) order by z.bas desc), '[]'::jsonb) from (select * from oyun.parti_gorev_gecmis x where x.parti_id = pid and x.tur = 'gb' and x.user_id is not null order by x.bas desc limit 15) z),
      'secimler', (select coalesce(jsonb_agg(jsonb_build_object('tur', z.tur, 'zaman', z.oy_bit, 'n', z.n, 'kim', z.kim) order by z.oy_bit desc), '[]'::jsonb) from (select x.tur, x.oy_bit, count(*) n, case when x.tur in ('cb', 'cb2') then max(oyun.gorunen_ad(q.user_id)) end kim from oyun.kazananlar q join oyun.secimler x on x.id = q.secim_id where q.parti_id = pid and x.tur in ('mv', 'bel', 'cb', 'cb2') and not coalesce(x.ara, false) and x.durum = 'tamam' and x.hedef_il_id is null group by x.id, x.tur, x.oy_bit order by x.oy_bit desc limit 12) z),
      'eserler', (select coalesce(jsonb_agg(oyun.gmo_yazi_json(z.*, u) || jsonb_build_object('tasarim', (select a.tasarim from oyun.afis a where z.veri ->> 'cesit' = 'afis' and a.id = (z.veri ->> 'ref')::bigint and not a.silindi)) order by z.sonuc_at desc), '[]'::jsonb) from (select y.* from oyun.gmo_yazi y where y.parti_id = pid and y.tur = 'eser' and y.durum = 'vitrin' and not y.gizli order by y.sonuc_at desc limit 40) z),
      'bekleyen', case when yon then oyun.gmo_yazilar(pid, 'eser', '{acik}', u, 20) end, 'projeler', oyun.gmo_yazilar(pid, 'proje', '{tamam}', u, 10),
      'emek', (select coalesce(jsonb_agg(oyun.gmo_kisi(z.user_id) || jsonb_build_object('tutar', z.x)), '[]'::jsonb) from (select b.user_id, round(sum(b.tutar)) x from oyun.gm_bagis b where b.parti_id = pid group by 1 order by 2 desc limit 10) z),
      'defter', case when s = 3 then oyun.gmo_yazilar(pid, 'defter', '{acik}', u, 20) end,
      'verebilir', case when uye then jsonb_build_object('mazbata', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ad', oyun.makam_ad(x.tur, x.il_id, x.bakanlik), 'bas', x.bas)), '[]'::jsonb) from (select * from oyun.makamlar q where q.user_id = u and q.parti_id = pid order by q.bas desc limit 10) x), 'afis', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'ad', x.ad)), '[]'::jsonb) from (select * from oyun.afis q where q.sahip_tur = 'parti' and q.sahip_id = pid and not q.silindi order by q.id desc limit 10) x)) end);
  end if;
  return '{}'::jsonb;
end $f$;
select oyun_yonetim.yama('public.gm_oda(text,bigint)', $a$  if p.parti_id is distinct from pid then return jsonb_build_object('yabanci', true); end if;$a$, $b$  if p.parti_id is distinct from pid then s := oyun.gmo_sev(pid, p_oda); /* müze ve basın salonu herkese açık */
    return jsonb_build_object('yabanci', true, 'sev', s, 'simdi', t) || case when s > 0 and p_oda in ('muze', 'basin') then jsonb_build_object('veri', oyun.gmo_oda2(p, pid, p_oda, s, t)) else '{}'::jsonb end; end if;$b$);
select oyun_yonetim.yama('public.gm_oda(text,bigint)', $a$when 'teras' then null else '{}'::jsonb end;$a$, $b$when 'teras' then null else oyun.gmo_oda2(p, pid, p_oda, s, t) end;$b$);
select oyun_yonetim.yama('public.gm_oda(text,bigint)', $a$union all select 'bulusma', q.konu, case q.oda when 'teras' then 'Teras' else 'Konferans Salonu' end, q.bas from oyun.gmo_bulusma q where q.parti_id = pid and not q.iptal$a$, $b$union all select 'bulusma', q.konu, (select x.ad from oyun.gmo_katalog x where x.kod = q.oda), q.bas from oyun.gmo_bulusma q where q.parti_id = pid and (q.oda <> 'myk' or oyun.gmo_konusur(p.id, q)) and not q.iptal$b$);

/* özgeçmişte akademi */
select oyun_yonetim.yama('public.gbm_cv(text)', $a$    'aday_sayisi', (select count(*)$a$, $b$    'akademi', (select jsonb_agg(d.ad order by d.sira) from oyun.gmo_ders_sonuc x join oyun.gmo_ders d on d.kod = x.ders where x.user_id = h.id and x.gecti_at is not null), /*PARTI_BINASI*/
    'aday_sayisi', (select count(*)$b$);

/* ================= dakikalık iş ================= */
create or replace function oyun.gmo_tick2(t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare r record;
begin
  for r in select id, tur from oyun.gmo_yazi where durum = 'acik' and tur in ('karar', 'proje') and son <= t and not gizli order by son limit 30 loop
    begin if r.tur = 'karar' then perform oyun.gmo_karar_bak(r.id, t); else update oyun.gmo_yazi set durum = 'sure', sonuc_at = t where id = r.id; end if;
    exception when others then perform oyun.tick_hata_yaz('gmo_tick', sqlerrm, 'yazi ' || r.id); end;
  end loop;
  for r in select * from oyun.canli_yayin c where c.tur = 'basin' and not c.iptal and not c.basladi_bildirildi and c.bas <= t and c.bit > t loop
    update oyun.canli_yayin set basladi_bildirildi = true where id = r.id;
    begin insert into oyun.bildirimler(user_id, zaman, metin) select x.id, t, format('%s basın toplantısında: “%s”. Canlı izle: Genel Merkez › Basın Toplantısı Salonu.', oyun.gorunen_ad(r.sahibi), r.baslik) from oyun.profiller x where x.parti_id = r.parti_id and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '14 days';
      perform oyun.olay('basin', format('%s basın toplantısı düzenliyor: "%s"', oyun.gorunen_ad(r.sahibi), r.baslik), null, r.parti_id, t);
    exception when others then perform oyun.tick_hata_yaz('gmo_tick', sqlerrm, 'basin ' || r.id); end;
  end loop;
end $f$;
select oyun_yonetim.yama('oyun.gmo_tick()', $a$  return n;$a$, $b$  perform oyun.gmo_tick2(t);
  return n;$b$);
/* partiye dava açılınca ya da parti dava açınca partinin avukatlarına haber */
create or replace function oyun.tg_gmo_dava() returns trigger language plpgsql set search_path = '' as $f$
begin
  begin insert into oyun.bildirimler(user_id, zaman, metin) select a.user_id, oyun.simdi(), format('%s partisini ilgilendiren yeni bir dava var (Dosya #%s). Genel Merkez › Hukuk Bürosu.', pa.kisa, new.id) from oyun.gmo_avukat a join oyun.partiler pa on pa.id = a.parti_id join oyun.profiller x on x.id = a.user_id and x.parti_id = a.parti_id where a.durum = 'aktif' and a.parti_id in (new.davaci_parti, new.davali_parti);
  exception when others then null; end; return new;
end $f$;
drop trigger if exists gmo_dava on oyun.adliye_davalar;
create trigger gmo_dava after insert on oyun.adliye_davalar for each row when (new.davaci_parti is not null or new.davali_parti is not null) execute function oyun.tg_gmo_dava();

/* ================= izinler ================= */
do $g$ declare r text; f regprocedure; begin
  for r in select c.relname from pg_class c where c.relnamespace = 'oyun'::regnamespace and c.relkind = 'r' and c.relname like 'gmo\_%' loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('gm_yazi', 'gm_ders_bitir', 'gm_kol', 'gm_bulusma_kur') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'gmo\_%' or p.proname = 'tg_gmo_dava') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
