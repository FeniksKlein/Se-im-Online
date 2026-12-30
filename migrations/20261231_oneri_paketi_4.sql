-- 31.12.2026 · ÖNERİ PAKETİ 4: 33 devamsız vekil listesi ve mazeret, 44 kardeş şehir, 58 kitapta hak itirazı, 25 bağımsız aday ofisi (14 Ocak 2027'de kendiliğinden açılır). Yinelenebilir.
set local lock_timeout = '4s';

/* ================= 33 · mazeret ve devamsız listesi ================= */
create table if not exists oyun.mv_mazeret(id bigint generated always as identity primary key, user_id uuid not null references oyun.profiller(id) on delete cascade, bas date not null, bit date not null check (bit >= bas and bit < bas + 3), sebep text not null,
  zaman timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','geri')), karar_veren uuid references oyun.profiller(id) on delete set null, karar_at timestamptz, kendiliginden boolean not null default false);
create index if not exists mv_mazeret_kisi on oyun.mv_mazeret(user_id, bas); create index if not exists mv_mazeret_bek on oyun.mv_mazeret(zaman) where durum = 'bekliyor'; create index if not exists mv_mazeret_veren on oyun.mv_mazeret(karar_veren);
create table if not exists oyun.devam_hatirlatma(kapsam text primary key, zaman timestamptz not null);
alter table oyun.mv_mazeret enable row level security; alter table oyun.devam_hatirlatma enable row level security; revoke all on oyun.mv_mazeret, oyun.devam_hatirlatma from public, anon, authenticated;
create or replace function oyun.mv_izinli(u uuid, g date) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.mv_mazeret z where z.user_id = u and z.durum = 'kabul' and g between z.bas and z.bit) $f$;
select oyun_yonetim.yama('oyun.mv_devamsiz_gunler(uuid,bigint,timestamptz)', $a$coalesce(array_agg(gun order by gun) filter (where not katildi), '{}'::date[]) from gunler$a$, $b$coalesce(array_agg(gun order by gun) filter (where not katildi and not oyun.mv_izinli(u, gun)), '{}'::date[]) from gunler /*MAZERET*/$b$);
select oyun_yonetim.yama('oyun.vekil_devamsizlik(uuid,timestamptz)', $a$and not oyun.oy_yasakli_baskan(u, k.oy_bas, k.oy_bit)),$a$, $b$and not oyun.oy_yasakli_baskan(u, k.oy_bas, k.oy_bit) and not oyun.mv_izinli(u, (k.oy_bit at time zone 'Europe/Istanbul')::date)), /*MAZERET*/$b$);
select oyun_yonetim.yama('oyun.vekil_devamsizlik(uuid,timestamptz)', $a$and (b.acilis + interval '1 hour') <= t$a$, $b$and (b.acilis + interval '1 hour') <= t and not oyun.mv_izinli(u, b.gun)$b$);
select oyun_yonetim.yama('public.gk_devam_durumum()', $a$and (b.acilis + interval '1 hour') <= t$a$, $b$and (b.acilis + interval '1 hour') <= t and not oyun.mv_izinli(p.id, b.gun) /*MAZERET*/$b$);
select oyun_yonetim.yama('public.gk_devam_durumum()', $a$and not oyun.oy_yasakli_baskan(p.id, k.oy_bas, k.oy_bit)),$a$, $b$and not oyun.oy_yasakli_baskan(p.id, k.oy_bas, k.oy_bit) and not oyun.mv_izinli(p.id, (k.oy_bit at time zone 'Europe/Istanbul')::date)),$b$);
create or replace function oyun.devam_tablo() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare j jsonb := oyun.onbellek_oku('devam_tablo'); t timestamptz := oyun.simdi(); g date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
begin
  if j is null then
    select coalesce(jsonb_agg(jsonb_build_object('u', q.user_id, 'ad', q.ad, 'il', q.il, 'pid', q.pid, 'kisa', q.kisa, 'gun', q.gun, 'son', q.son, 'izin', q.izin) order by (q.izin is not null), q.gun desc, q.son nulls first, q.ad), '[]'::jsonb) into j from (
      select m.user_id, oyun.gorunen_ad(m.user_id) ad, (select i.ad from oyun.iller i where i.id = m.il_id) il, pr.parti_id pid, pa.kisa, cardinality(oyun.mv_devamsiz_gunler(m.user_id, m.id, t)) gun,
        greatest((select max(y.zaman) from oyun.meclis_yoklama y where y.user_id = m.user_id), (select max(s.son) from oyun.gk_salonda s where s.user_id = m.user_id and s.vekil), (select max(o.zaman) from oyun.kanun_oylari o where o.vekil = m.user_id)) son,
        (select max(z.bit) from oyun.mv_mazeret z where z.user_id = m.user_id and z.durum = 'kabul' and g between z.bas and z.bit) izin
      from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id left join oyun.partiler pa on pa.id = pr.parti_id where m.tur = 'mv' and m.bit is null) q;
    perform oyun.onbellek_yaz('devam_tablo', j, interval '5 minutes');
  end if; return j;
end $f$;
create or replace function oyun.mazeret_kalan(u uuid, t timestamptz) returns int language sql stable set search_path = '' as $f$
  select greatest(0, 2 - (select count(*)::int from oyun.mv_mazeret z where z.user_id = u and z.durum in ('bekliyor','kabul') and date_trunc('month', z.bas) = date_trunc('month', (t at time zone 'Europe/Istanbul')::date))) $f$;
create or replace function public.devam_paneli() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); bsk boolean := oyun.meclis_baskanlik_mi(p.id); gp bigint := oyun.gk_grup_parti(p.id); v boolean := oyun.gk_vekil(p.id); j jsonb; e int := oyun.duz('mv_devamsiz_esik')::int; mk bigint; k text;
begin
  k := case when bsk then 'meclis' when gp is not null then 'parti:' || gp end;
  if k is not null then select coalesce(jsonb_agg((x - 'u' - 'pid') || jsonb_build_object('ben', x ->> 'u' = p.id::text) order by o), '[]'::jsonb) into j from jsonb_array_elements(oyun.devam_tablo()) with ordinality z(x, o) where (bsk or (x ->> 'pid')::bigint = gp) and ((x ->> 'gun')::int > 0 or x ->> 'izin' is not null); end if;
  select id into mk from oyun.makamlar where user_id = p.id and tur = 'mv' and bit is null limit 1;
  return jsonb_build_object('vekil', v, 'baskan', bsk, 'esik', e, 'liste', j, 'gunum', case when v then cardinality(oyun.mv_devamsiz_gunler(p.id, mk, t)) end, 'kalan', oyun.mazeret_kalan(p.id, t), 'bugun', (t at time zone 'Europe/Istanbul')::date,
    'hatirlatma', case when k is not null then (select zaman + interval '24 hours' from oyun.devam_hatirlatma where kapsam = k and zaman > t - interval '24 hours') end,
    'mazeretim', case when v then coalesce((select jsonb_agg(jsonb_build_object('id', z.id, 'bas', z.bas, 'bit', z.bit, 'sebep', z.sebep, 'durum', z.durum, 'kendiliginden', z.kendiliginden) order by z.id desc) from (select * from oyun.mv_mazeret where user_id = p.id order by id desc limit 6) z), '[]'::jsonb) end,
    'bekleyen', case when bsk then coalesce((select jsonb_agg(jsonb_build_object('id', z.id, 'ad', oyun.gorunen_ad(z.user_id), 'kisa', (select pa.kisa from oyun.profiller q join oyun.partiler pa on pa.id = q.parti_id where q.id = z.user_id), 'bas', z.bas, 'bit', z.bit, 'sebep', z.sebep, 'son', z.zaman + interval '24 hours', 'ben', z.user_id = p.id) order by z.id) from oyun.mv_mazeret z where z.durum = 'bekliyor'), '[]'::jsonb) end);
end $f$;
create or replace function public.mazeret_bildir(p_sebep text, p_bas date, p_gun int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b date := (t at time zone 'Europe/Istanbul')::date; s text; x record;
begin
  perform pg_advisory_xact_lock(74151, hashtext(p.id::text));
  if not oyun.gk_vekil(p.id) then raise exception 'Mazereti görevdeki milletvekilleri bildirir.'; end if;
  s := oyun.bm_metin(oyun.metin_temizle(p_sebep, 300), 'Sebep', 10, 300);
  if p_gun is null or p_gun not between 1 and 3 then raise exception 'Bir mazeret en çok 3 gün olabilir.'; end if;
  if p_bas is null or p_bas < b or p_bas > b + 7 then raise exception 'Mazeret bugünden başlayıp en çok 7 gün sonrası için bildirilir.'; end if;
  if (select count(*) from oyun.mv_mazeret z where z.user_id = p.id and z.durum in ('bekliyor','kabul') and date_trunc('month', z.bas) = date_trunc('month', p_bas)) >= 2 then raise exception 'Bir ayda en çok 2 mazeret bildirebilirsin.'; end if;
  if exists (select 1 from oyun.mv_mazeret z where z.user_id = p.id and z.durum in ('bekliyor','kabul') and z.bas <= p_bas + p_gun - 1 and z.bit >= p_bas) then raise exception 'Bu günler için zaten mazeretin var.'; end if;
  insert into oyun.mv_mazeret(user_id, bas, bit, sebep, zaman) values (p.id, p_bas, p_bas + p_gun - 1, s, t);
  for x in select distinct user_id from oyun.makamlar where bit is null and tur in ('tbmm','bskv') and user_id <> p.id loop
    perform oyun.bildir(x.user_id, format('%s mazeret bildirdi (%s, %s gün). 24 saat içinde karar ver, bakılmazsa kabul sayılır: Meclis › Devam durumu.', oyun.gorunen_ad(p.id), to_char(p_bas, 'DD.MM'), p_gun), t); end loop;
  return public.devam_paneli();
end $f$;
create or replace function oyun.mazeret_sonuc(p_id bigint, p_kabul boolean, p_veren uuid, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare z oyun.mv_mazeret;
begin
  update oyun.mv_mazeret set durum = case when p_kabul then 'kabul' else 'ret' end, karar_veren = p_veren, karar_at = t, kendiliginden = p_veren is null where id = p_id and durum = 'bekliyor' returning * into z; if z.id is null then return; end if;
  perform oyun.bildir(z.user_id, case when p_kabul then format('Mazeretin kabul edildi%s: %s ile %s arası devamsızlık sayılmaz, maaşından kesilmez.', case when p_veren is null then ' (24 saatte bakılmadığı için)' else '' end, to_char(z.bas, 'DD.MM'), to_char(z.bit, 'DD.MM')) else format('Mazeretin kabul edilmedi (%s). O günler devamsızlık sayılır.', oyun.gorunen_ad(p_veren)) end, t);
  delete from oyun.genel_onbellek where anahtar = 'devam_tablo';
end $f$;
create or replace function public.mazeret_karar(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); z oyun.mv_mazeret;
begin
  select * into z from oyun.mv_mazeret where id = p_id for update;
  if z.user_id = p.id and not coalesce(p_kabul, false) and z.durum = 'bekliyor' then update oyun.mv_mazeret set durum = 'geri', karar_at = oyun.simdi() where id = z.id; return public.devam_paneli(); end if;
  if not oyun.meclis_baskanlik_mi(p.id) then raise exception 'Mazerete Meclis Başkanı ya da başkanvekilleri karar verir.'; end if;
  if z.id is null or z.durum <> 'bekliyor' then raise exception 'Bu mazeret sonuçlanmış.'; end if; if z.user_id = p.id then raise exception 'Kendi mazeretini onaylayamazsın.'; end if;
  perform oyun.mazeret_sonuc(z.id, coalesce(p_kabul, false), p.id, oyun.simdi()); return public.devam_paneli();
end $f$;
create or replace function public.devam_hatirlat() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); bsk boolean := oyun.meclis_baskanlik_mi(p.id); gp bigint := oyun.gk_grup_parti(p.id); k text; e int := oyun.duz('mv_devamsiz_esik')::int; x record; n int := 0;
begin
  k := case when bsk then 'meclis' when gp is not null then 'parti:' || gp end; if k is null then raise exception 'Hatırlatmayı Meclis Başkanlığı ve grup yöneticileri gönderir.'; end if;
  insert into oyun.devam_hatirlatma(kapsam, zaman) values (k, t) on conflict (kapsam) do update set zaman = excluded.zaman where oyun.devam_hatirlatma.zaman <= t - interval '24 hours'; if not found then raise exception 'Son 24 saatte hatırlatma gönderildi.'; end if;
  for x in select (z ->> 'u')::uuid u, (z ->> 'gun')::int gun from jsonb_array_elements(oyun.devam_tablo()) z where (bsk or (z ->> 'pid')::bigint = gp) and (z ->> 'gun')::int >= greatest(1, e - 2) and z ->> 'izin' is null and z ->> 'u' <> p.id::text loop
    perform oyun.bildir(x.u, format('%s hatırlatıyor: Son bir ayda %s birleşime katılmadın, %s olunca devamsızlık dosyan açılır. Genel Kurul her akşam 21.00’de. Gelemeyeceksen mazeret bildir: Meclis › Devam durumu.', case when bsk then 'Meclis Başkanlığı' else 'Grup yönetimin' end, x.gun, e), t); n := n + 1; end loop;
  return public.devam_paneli() || jsonb_build_object('gonderilen', n);
end $f$;

/* ================= 44 · kardeş şehir ================= */
create table if not exists oyun.kardes_sehir(id bigint generated always as identity primary key, il_a smallint not null references oyun.iller(id), il_b smallint not null references oyun.iller(id), baskan_a uuid references oyun.profiller(id) on delete set null, baskan_b uuid references oyun.profiller(id) on delete set null,
  durum text not null default 'teklif' check (durum in ('teklif','aktif','ret','bitti')), zaman timestamptz not null, bas timestamptz, bit timestamptz, degisim_a timestamptz, degisim_b timestamptz, neden text, bitis_at timestamptz, check (il_a <> il_b));
create unique index if not exists kardes_sehir_a on oyun.kardes_sehir(il_a) where durum = 'aktif'; create unique index if not exists kardes_sehir_b on oyun.kardes_sehir(il_b) where durum = 'aktif'; create index if not exists kardes_sehir_d on oyun.kardes_sehir(durum) where durum in ('teklif','aktif');
create index if not exists kardes_sehir_ba on oyun.kardes_sehir(baskan_a); create index if not exists kardes_sehir_bb on oyun.kardes_sehir(baskan_b);
create table if not exists oyun.kardes_proje(id bigint generated always as identity primary key, kardes_id bigint not null references oyun.kardes_sehir(id) on delete cascade, ad text not null, hedef numeric not null check (hedef > 0), durum text not null default 'acik' check (durum in ('acik','bitti','iptal')), zaman timestamptz not null, bitis timestamptz);
create unique index if not exists kardes_proje_tek on oyun.kardes_proje(kardes_id) where durum = 'acik'; create index if not exists kardes_proje_k on oyun.kardes_proje(kardes_id, id desc);
create table if not exists oyun.kardes_katki(id bigint generated always as identity primary key, proje_id bigint not null references oyun.kardes_proje(id) on delete cascade, il_id smallint not null references oyun.iller(id), user_id uuid references oyun.profiller(id) on delete set null, tutar numeric not null check (tutar > 0), milyar numeric not null, zaman timestamptz not null, iade boolean not null default false);
create index if not exists kardes_katki_p on oyun.kardes_katki(proje_id); create index if not exists kardes_katki_il on oyun.kardes_katki(il_id, zaman); create index if not exists kardes_katki_u on oyun.kardes_katki(user_id);
create table if not exists oyun.kardes_bulusma(id bigint generated always as identity primary key, kardes_id bigint not null references oyun.kardes_sehir(id) on delete cascade, il_id smallint not null references oyun.iller(id), baslik text not null, bas timestamptz not null, acan uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null);
create index if not exists kardes_bulusma_k on oyun.kardes_bulusma(kardes_id, id desc); create index if not exists kardes_bulusma_a on oyun.kardes_bulusma(acan);
create table if not exists oyun.kardes_katilim(bulusma_id bigint not null references oyun.kardes_bulusma(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (bulusma_id, user_id)); create index if not exists kardes_katilim_u on oyun.kardes_katilim(user_id);
alter table oyun.kardes_sehir enable row level security; alter table oyun.kardes_proje enable row level security; alter table oyun.kardes_katki enable row level security; alter table oyun.kardes_bulusma enable row level security; alter table oyun.kardes_katilim enable row level security;
revoke all on oyun.kardes_sehir, oyun.kardes_proje, oyun.kardes_katki, oyun.kardes_bulusma, oyun.kardes_katilim from public, anon, authenticated;
create or replace function oyun.kardes_ilim(u uuid) returns smallint language sql stable set search_path = '' as $f$ select il_id from oyun.makamlar where user_id = u and tur = 'bel' and bit is null order by id desc limit 1 $f$;
/* Bir il, son 30 günde kasasının (verdiği katkılar dâhil) en çok %5'ini ortak projeye verir. */
create or replace function oyun.kardes_kalan(p_il smallint, t timestamptz) returns numeric language sql stable set search_path = '' as $f$
  select greatest(0, floor(((greatest(0, coalesce(d.kasa, 0)) * oyun.pazar_tl_milyar() + k.v) * 0.05 - k.v) / 100) * 100) from oyun.il_durum d, lateral (select coalesce(sum(x.tutar), 0) v from oyun.kardes_katki x where x.il_id = p_il and not x.iade and x.zaman > t - interval '30 days') k where d.il_id = p_il $f$;
create or replace function oyun.kardes_iade(p_proje bigint, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare x record; once numeric; sonra numeric; net numeric; eski text := coalesce(current_setting('oyun.bel_kasa_serbest', true), '');
begin
  perform set_config('oyun.bel_kasa_serbest', 'evet', true);
  for x in select il_id, sum(milyar) m, sum(tutar) t from oyun.kardes_katki where proje_id = p_proje and not iade group by il_id loop
    select coalesce(kasa, 0) into once from oyun.il_durum where il_id = x.il_id for update; update oyun.il_durum set kasa = once + x.m where il_id = x.il_id returning kasa into sonra;
    net := sonra - once; if net > 0 and net < x.m - 0.0000001 then update oyun.il_durum set kasa = kasa + (x.m - net) * x.m / net where il_id = x.il_id; end if; -- eylem sürerken giriş kırpılır, kalan tamamlanır
    insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman) values (x.il_id, 'kardes_sehir', x.m, 'Biten kardeş şehir projesinin kullanılmayan parası', t);
  end loop;
  update oyun.kardes_katki set iade = true where proje_id = p_proje; update oyun.kardes_proje set durum = 'iptal', bitis = t where id = p_proje; perform set_config('oyun.bel_kasa_serbest', eski, true);
end $f$;
create or replace function oyun.kardes_bitir_ic(p_id bigint, p_neden text, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare k oyun.kardes_sehir; pr bigint; x uuid;
begin
  update oyun.kardes_sehir set durum = 'bitti', neden = p_neden, bitis_at = t where id = p_id and durum = 'aktif' returning * into k; if k.id is null then return; end if;
  select id into pr from oyun.kardes_proje where kardes_id = k.id and durum = 'acik'; if pr is not null then perform oyun.kardes_iade(pr, t); end if;
  for x in select distinct u from unnest(array[oyun.makam_sahibi('bel', null, k.il_a), oyun.makam_sahibi('bel', null, k.il_b)]) u where u is not null loop
    perform oyun.bildir(x, format('%s ile %s kardeşliği bitti: %s.%s', (select ad from oyun.iller where id = k.il_a), (select ad from oyun.iller where id = k.il_b), p_neden, case when pr is not null then ' Yarım kalan projenin parası kasalara döndü.' else '' end), t); end loop;
end $f$;
create or replace function public.kardes_panel(p_il integer default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); benim smallint := oyun.kardes_ilim(p.id); il smallint := coalesce(p_il, oyun.kardes_ilim(p.id), p.il_id); k oyun.kardes_sehir; o smallint; b boolean;
begin
  select * into k from oyun.kardes_sehir where durum = 'aktif' and il in (il_a, il_b); o := case when k.il_a = il then k.il_b else k.il_a end; b := k.id is not null and benim in (k.il_a, k.il_b);
  return jsonb_build_object('il', il, 'il_ad', (select ad from oyun.iller where id = il), 'baskan', benim is not distinct from il, 'yonet', coalesce(b, false), 'kilit', oyun.bel_secim_kilidi(false),
    'kardes', case when k.id is not null then jsonb_build_object('id', k.id, 'il', o, 'il_ad', (select ad from oyun.iller where id = o), 'bas', k.bas, 'bit', k.bit, 'baskan', oyun.gorunen_ad(oyun.makam_sahibi('bel', null, il)), 'obaskan', oyun.gorunen_ad(oyun.makam_sahibi('bel', null, o)),
      'surdur', case when benim = k.il_a then k.degisim_a when benim = k.il_b then k.degisim_b end, 'kalan', case when b then oyun.kardes_kalan(benim, t) end,
      'proje', (select jsonb_build_object('id', x.id, 'ad', x.ad, 'hedef', x.hedef, 'ben', coalesce((select sum(tutar) from oyun.kardes_katki where proje_id = x.id and il_id = il), 0), 'o', coalesce((select sum(tutar) from oyun.kardes_katki where proje_id = x.id and il_id = o), 0)) from oyun.kardes_proje x where x.kardes_id = k.id and x.durum = 'acik'),
      'biten', coalesce((select jsonb_agg(jsonb_build_object('ad', x.ad, 'hedef', x.hedef, 'bitis', x.bitis) order by x.id desc) from (select * from oyun.kardes_proje where kardes_id = k.id and durum = 'bitti' order by id desc limit 6) x), '[]'::jsonb),
      'yeni_proje', (select max(x.zaman) + interval '7 days' from oyun.kardes_proje x where x.kardes_id = k.id and x.zaman > t - interval '7 days'),
      'bulusma', (select jsonb_build_object('id', x.id, 'baslik', x.baslik, 'il', (select ad from oyun.iller where id = x.il_id), 'bas', x.bas, 'n', (select count(*) from oyun.kardes_katilim where bulusma_id = x.id), 'ben', exists (select 1 from oyun.kardes_katilim where bulusma_id = x.id and user_id = p.id)) from oyun.kardes_bulusma x where x.kardes_id = k.id and x.bas > t - interval '3 hours' order by x.id desc limit 1),
      'bulusma_yeni', (select max(x.zaman) + interval '7 days' from oyun.kardes_bulusma x where x.kardes_id = k.id and x.zaman > t - interval '7 days'), 'hemsehri', p.il_id in (k.il_a, k.il_b)) end,
    'gelen', case when benim = il then coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'il_ad', (select ad from oyun.iller where id = x.il_a), 'baskan', oyun.gorunen_ad(x.baskan_a), 'son', x.zaman + interval '72 hours') order by x.id) from oyun.kardes_sehir x where x.durum = 'teklif' and x.il_b = benim), '[]'::jsonb) end,
    'giden', case when benim = il then (select jsonb_build_object('id', x.id, 'il_ad', (select ad from oyun.iller where id = x.il_b), 'son', x.zaman + interval '72 hours') from oyun.kardes_sehir x where x.durum = 'teklif' and x.il_a = benim limit 1) end,
    'iller', case when benim = il and k.id is null then (select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'gelisim', round(d.gelisim)) order by i.ad) from oyun.iller i join oyun.il_durum d on d.il_id = i.id where i.id <> benim and exists (select 1 from oyun.makamlar m where m.tur = 'bel' and m.bit is null and m.il_id = i.id) and not exists (select 1 from oyun.kardes_sehir x where x.durum = 'aktif' and i.id in (x.il_a, x.il_b))) end);
end $f$;
create or replace function public.kardes_teklif(p_il integer) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a smallint := oyun.kardes_ilim(p.id); b uuid := oyun.makam_sahibi('bel', null, p_il::smallint);
begin
  perform pg_advisory_xact_lock(74152); if a is null then raise exception 'Kardeş şehir teklifini belediye başkanı yapar.'; end if;
  if oyun.bel_secim_kilidi(false) is not null then raise exception '%', oyun.bel_secim_kilidi(false); end if;
  if b is null or a = p_il then raise exception 'Bu ilde görevde belediye başkanı yok.'; end if;
  if exists (select 1 from oyun.kardes_sehir where durum = 'aktif' and (a in (il_a, il_b) or p_il in (il_a, il_b))) then raise exception 'Bir belediyenin aynı anda bir kardeş şehri olur.'; end if;
  if exists (select 1 from oyun.kardes_sehir where durum = 'teklif' and il_a = a) then raise exception 'Cevap bekleyen bir teklifin var.'; end if;
  if exists (select 1 from oyun.kardes_sehir where durum in ('ret','teklif') and il_a = a and il_b = p_il and zaman > t - interval '7 days') then raise exception 'Aynı belediyeye haftada bir teklif yapılır.'; end if;
  if oyun.bagli_hesap_mi(p.id, b) then raise exception 'İki başkan daha önce aynı cihazdan girdiği için bu anlaşma yapılamaz.'; end if;
  insert into oyun.kardes_sehir(il_a, il_b, baskan_a, baskan_b, zaman) values (a, p_il, p.id, b, t);
  perform oyun.bildir(b, format('%s Belediye Başkanı %s, şehirleriniz kardeş olsun istiyor. 72 saat içinde cevap ver: Devlet › Kardeş şehir.', (select ad from oyun.iller where id = a), oyun.gorunen_ad(p.id)), t);
  return public.kardes_panel();
end $f$;
create or replace function public.kardes_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a smallint := oyun.kardes_ilim(p.id); k oyun.kardes_sehir; an text; bn text; ba uuid;
begin
  perform pg_advisory_xact_lock(74152); select * into k from oyun.kardes_sehir where id = p_id and durum = 'teklif' for update; if k.id is null or a is null or a not in (k.il_a, k.il_b) then raise exception 'Bu teklif artık geçerli değil.'; end if;
  select ad into an from oyun.iller where id = k.il_a; select ad into bn from oyun.iller where id = k.il_b; ba := oyun.makam_sahibi('bel', null, k.il_a);
  if not coalesce(p_kabul, false) then update oyun.kardes_sehir set durum = 'ret', bitis_at = t where id = k.id; if a = k.il_b and ba is not null then perform oyun.bildir(ba, format('%s Belediyesi kardeş şehir teklifini kabul etmedi.', bn), t); end if; return public.kardes_panel(); end if;
  if a <> k.il_b then raise exception 'Teklife öteki başkan cevap verir.'; end if; if oyun.bel_secim_kilidi(false) is not null then raise exception '%', oyun.bel_secim_kilidi(false); end if;
  if ba is distinct from k.baskan_a then update oyun.kardes_sehir set durum = 'ret', bitis_at = t where id = k.id; raise exception 'Teklifi yapan başkan artık görevde değil.'; end if;
  if oyun.bagli_hesap_mi(p.id, ba) then raise exception 'İki başkan daha önce aynı cihazdan girdiği için bu anlaşma yapılamaz.'; end if;
  if exists (select 1 from oyun.kardes_sehir where durum = 'aktif' and (k.il_a in (il_a, il_b) or k.il_b in (il_a, il_b))) then raise exception 'Bir belediyenin aynı anda bir kardeş şehri olur.'; end if;
  update oyun.kardes_sehir set durum = 'aktif', bas = t, bit = t + interval '30 days', baskan_b = p.id where id = k.id; update oyun.kardes_sehir set durum = 'ret', bitis_at = t where durum = 'teklif' and (il_a in (k.il_a, k.il_b) or il_b in (k.il_a, k.il_b));
  perform oyun.bildir(ba, format('%s Belediyesi teklifini kabul etti. Artık kardeş şehirsiniz, ortak projeni aç: Devlet › Kardeş şehir.', bn), t); perform oyun.olay('belediye', format('%s ile %s kardeş şehir oldu.', an, bn), k.il_a, null, t);
  return public.kardes_panel();
end $f$;
create or replace function oyun.kardes_yetki(p_id bigint, u uuid) returns oyun.kardes_sehir language plpgsql security definer set search_path = '' as $f$
declare k oyun.kardes_sehir; a smallint := oyun.kardes_ilim(u);
begin select * into k from oyun.kardes_sehir where id = p_id and durum = 'aktif' for update; if k.id is null or a is null or a not in (k.il_a, k.il_b) then raise exception 'Bunu iki şehrin belediye başkanları yapabilir.'; end if;
  if (a = k.il_a and k.baskan_a is distinct from u) or (a = k.il_b and k.baskan_b is distinct from u) then raise exception 'Göreve yeni geldin. Önce kardeşliği sürdürmek istediğini onayla.'; end if; return k; end $f$;
create or replace function public.kardes_surdur(p_id bigint, p_surdur boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a smallint := oyun.kardes_ilim(p.id); k oyun.kardes_sehir; t timestamptz := oyun.simdi(); ob uuid;
begin
  perform pg_advisory_xact_lock(74152); select * into k from oyun.kardes_sehir where id = p_id and durum = 'aktif' for update; if k.id is null or a is null or a not in (k.il_a, k.il_b) then raise exception 'Bunu iki şehrin belediye başkanları yapabilir.'; end if;
  if not coalesce(p_surdur, false) then perform oyun.kardes_bitir_ic(k.id, format('%s Belediye Başkanı bitirdi', (select ad from oyun.iller where id = a)), t); return public.kardes_panel(); end if;
  ob := oyun.makam_sahibi('bel', null, case when a = k.il_a then k.il_b else k.il_a end); if ob is not null and oyun.bagli_hesap_mi(p.id, ob) then raise exception 'İki başkan daha önce aynı cihazdan girdiği için bu anlaşma sürdürülemez.'; end if;
  if a = k.il_a then update oyun.kardes_sehir set baskan_a = p.id, degisim_a = null where id = k.id; else update oyun.kardes_sehir set baskan_b = p.id, degisim_b = null where id = k.id; end if; return public.kardes_panel();
end $f$;
create or replace function public.kardes_proje_ac(p_id bigint, p_ad text, p_hedef numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.kardes_sehir := oyun.kardes_yetki(p_id, p.id); s text; ob uuid;
begin
  s := oyun.bm_metin(oyun.metin_temizle(p_ad, 60), 'Proje adı', 5, 60); if p_hedef is null or p_hedef <> round(p_hedef) or p_hedef < 10000 or p_hedef > 1000000 then raise exception 'Proje bedeli 10.000 ile 1.000.000 ₺ arasında olmalı.'; end if;
  if exists (select 1 from oyun.kardes_proje where kardes_id = k.id and durum = 'acik') then raise exception 'Önce süren projeyi tamamlayın.'; end if; if exists (select 1 from oyun.kardes_proje where kardes_id = k.id and zaman > t - interval '7 days') then raise exception 'Haftada bir ortak proje açılabilir.'; end if;
  insert into oyun.kardes_proje(kardes_id, ad, hedef, zaman) values (k.id, s, p_hedef, t); ob := case when k.baskan_a = p.id then k.baskan_b else k.baskan_a end;
  if ob is not null then perform oyun.bildir(ob, format('Kardeş şehrinizle ortak proje açıldı: %s (%s ₺). Katkı ver: Devlet › Kardeş şehir.', s, oyun.tl(p_hedef)), t); end if; return public.kardes_panel();
end $f$;
create or replace function public.kardes_katki_ver(p_proje bigint, p_tutar numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a smallint := oyun.kardes_ilim(p.id); pr oyun.kardes_proje; k oyun.kardes_sehir; topl numeric; m numeric; kl numeric; an text; bn text; x uuid;
begin
  select * into pr from oyun.kardes_proje where id = p_proje and durum = 'acik' for update; if pr.id is null then raise exception 'Bu proje tamamlandı.'; end if; k := oyun.kardes_yetki(pr.kardes_id, p.id);
  if oyun.bel_secim_kilidi(false) is not null then raise exception '%', oyun.bel_secim_kilidi(false); end if;
  select coalesce(sum(tutar), 0) into topl from oyun.kardes_katki where proje_id = pr.id; perform 1 from oyun.il_durum where il_id = a for update; kl := least(oyun.kardes_kalan(a, t), pr.hedef - topl);
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 100 or p_tutar > kl then raise exception 'Şu an en çok % ₺ katkı verebilirsin (ayda kasanın yüzde 5’i ve projenin kalanı).', oyun.tl(kl); end if;
  m := p_tutar / oyun.pazar_tl_milyar(); update oyun.il_durum set kasa = kasa - m where il_id = a and kasa >= m; if not found then raise exception 'Belediye kasası yetersiz.'; end if;
  insert into oyun.kardes_katki(proje_id, il_id, user_id, tutar, milyar, zaman) values (pr.id, a, p.id, p_tutar, m, t); insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman) values (a, 'kardes_sehir', -m, format('Kardeş şehir projesi: %s', pr.ad), t);
  if topl + p_tutar >= pr.hedef then
    update oyun.kardes_proje set durum = 'bitti', bitis = t where id = pr.id; perform oyun.vali_etki(k.il_a, 1, 0); perform oyun.vali_etki(k.il_b, 1, 0); select ad into an from oyun.iller where id = k.il_a; select ad into bn from oyun.iller where id = k.il_b;
    perform oyun.olay('belediye', format('Kardeş şehirler %s ile %s ortak projesini tamamladı: %s.', an, bn, pr.ad), k.il_a, null, t);
    for x in select distinct u from unnest(array[k.baskan_a, k.baskan_b]) u where u is not null loop perform oyun.bildir(x, format('Ortak projeniz tamamlandı: %s. İki ilde de memnuniyet 1 puan arttı.', pr.ad), t); end loop;
  end if; return public.kardes_panel();
end $f$;
create or replace function public.kardes_bulusma_ac(p_id bigint, p_burada boolean, p_baslik text, p_bas timestamptz) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.kardes_sehir := oyun.kardes_yetki(p_id, p.id); s text; i smallint;
begin
  s := oyun.bm_metin(oyun.metin_temizle(p_baslik, 80), 'Başlık', 5, 80); if p_bas is null or p_bas < t + interval '2 hours' or p_bas > t + interval '7 days' then raise exception 'Buluşma en erken 2 saat, en geç 7 gün sonra olabilir.'; end if;
  if exists (select 1 from oyun.kardes_bulusma where kardes_id = k.id and zaman > t - interval '7 days') then raise exception 'Haftada bir halk buluşması düzenlenir.'; end if;
  i := oyun.kardes_ilim(p.id); if not coalesce(p_burada, true) then i := case when i = k.il_a then k.il_b else k.il_a end; end if;
  insert into oyun.kardes_bulusma(kardes_id, il_id, baslik, bas, acan, zaman) values (k.id, i, s, p_bas, p.id, t);
  insert into oyun.bildirimler(user_id, zaman, metin) select x.id, t, format('Kardeş şehir buluşması: %s. %s ilinde, %s. Katılacağını Devlet › Kardeş şehir sayfasından bildirebilirsin.', s, (select ad from oyun.iller where id = i), to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')) from oyun.profiller x where x.il_id in (k.il_a, k.il_b) and x.id <> p.id and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '14 days' limit 3000;
  return public.kardes_panel();
end $f$;
create or replace function public.kardes_katil(p_bulusma bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.kardes_bulusma; k oyun.kardes_sehir;
begin
  select * into b from oyun.kardes_bulusma where id = p_bulusma; select * into k from oyun.kardes_sehir where id = b.kardes_id; if b.id is null or b.bas <= oyun.simdi() - interval '3 hours' then raise exception 'Bu buluşma bitti.'; end if; if p.il_id not in (k.il_a, k.il_b) then raise exception 'Buluşmaya iki kardeş şehrin oyuncuları katılır.'; end if;
  delete from oyun.kardes_katilim where bulusma_id = b.id and user_id = p.id; if not found then insert into oyun.kardes_katilim values (b.id, p.id, oyun.simdi()); end if; return public.kardes_panel(p.il_id);
end $f$;

/* ================= 58 · kitapta hak itirazı ================= */
create table if not exists oyun.kitap_itiraz(id bigint generated always as identity primary key, kitap_id bigint not null references oyun.uc_kitap(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null check (tur in ('izinsiz','hakaret')), alinti text not null, metin text not null, zaman timestamptz not null, son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','cevap','mahkeme','duzeltildi','anlasma','hakli','haksiz','geri')), cevap text, cevap_at timestamptz, dava_id bigint references oyun.adliye_davalar(id) on delete set null, sonuc_at timestamptz);
create unique index if not exists kitap_itiraz_tek on oyun.kitap_itiraz(kitap_id, user_id) where durum in ('bekliyor','cevap','mahkeme'); create index if not exists kitap_itiraz_u on oyun.kitap_itiraz(user_id, zaman desc); create unique index if not exists kitap_itiraz_dava on oyun.kitap_itiraz(dava_id) where dava_id is not null; create index if not exists kitap_itiraz_acik on oyun.kitap_itiraz(son) where durum in ('bekliyor','cevap');
alter table oyun.kitap_itiraz enable row level security; revoke all on oyun.kitap_itiraz from public, anon, authenticated;
/* Mahkemede iki kez haksız çıkan, son haksız karardan sonra 30 gün itiraz edemez. */
create or replace function oyun.kitap_itiraz_ceza(u uuid, t timestamptz) returns timestamptz language sql stable set search_path = '' as $f$
  select case when count(*) >= 2 and max(sonuc_at) > t - interval '30 days' then max(sonuc_at) + interval '30 days' end from oyun.kitap_itiraz where user_id = u and durum = 'haksiz' and sonuc_at > t - interval '90 days' $f$;
create or replace function oyun.kitap_itiraz_json(x oyun.kitap_itiraz, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', x.id, 'kitap_id', x.kitap_id, 'kitap', k.baslik, 'tur', x.tur, 'alinti', x.alinti, 'metin', x.metin, 'zaman', x.zaman, 'son', x.son, 'durum', x.durum, 'cevap', x.cevap, 'dava', x.dava_id, 'benim', x.user_id = u, 'yazarim', k.yazar = u, 'eden', oyun.gorunen_ad(x.user_id), 'yazar', oyun.gorunen_ad(k.yazar)) from oyun.uc_kitap k where k.id = x.kitap_id $f$;
create or replace function public.kitap_itirazlarim(p_kitap bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('ceza', oyun.kitap_itiraz_ceza(p.id, t), 'liste', coalesce((select jsonb_agg(oyun.kitap_itiraz_json(x, p.id) order by x.id desc) from (select i.* from oyun.kitap_itiraz i join oyun.uc_kitap k on k.id = i.kitap_id where (i.user_id = p.id or k.yazar = p.id) and (p_kitap is null or i.kitap_id = p_kitap) order by i.id desc limit 30) x), '[]'::jsonb));
end $f$;
create or replace function public.kitap_itiraz_ac(p_kitap bigint, p_tur text, p_alinti text, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.uc_kitap; a text := btrim(coalesce(p_alinti, '')); kalip text; b text; m text;
begin
  perform pg_advisory_xact_lock(74153, hashtext(p.id::text)); select * into k from oyun.uc_kitap where id = p_kitap; if k.id is null or k.durum <> 'yayinda' then raise exception 'Bu kitap satışta değil.'; end if; if k.yazar = p.id then raise exception 'Kendi kitabına itiraz edemezsin.'; end if;
  if p_tur not in ('izinsiz','hakaret') then raise exception 'İtiraz sebebini seç.'; end if;
  if oyun.kitap_itiraz_ceza(p.id, t) is not null then raise exception 'İki itirazın haksız bulunduğu için % tarihine kadar yeni itiraz açamazsın.', to_char(oyun.kitap_itiraz_ceza(p.id, t) at time zone 'Europe/Istanbul', 'DD.MM.YYYY'); end if;
  if (select count(*) from oyun.kitap_itiraz where user_id = p.id and zaman > t - interval '7 days') >= 3 then raise exception 'Haftada en çok 3 itiraz açabilirsin.'; end if;
  if exists (select 1 from oyun.kitap_itiraz where kitap_id = k.id and user_id = p.id and durum in ('bekliyor','cevap','mahkeme')) then raise exception 'Bu kitaba açık bir itirazın var.'; end if;
  if char_length(a) not between 20 and 600 then raise exception 'Kitaptaki cümleyi aynen yaz (20 ile 600 harf arası). Yalnız adının geçmesi itiraz için yetmez.'; end if;
  kalip := regexp_replace(regexp_replace(a, '([\\.^$*+?()\[\]{}|\-])', '\\\1', 'g'), '\s+', '\\s+', 'g'); b := (regexp_match(k.icerik, kalip, 'i'))[1]; if b is null then b := substring(k.icerik from '(?i)(' || kalip || ')'); end if;
  if b is null then raise exception 'Bu cümle kitapta bulunamadı. Kitaptan aynen kopyala.'; end if;
  m := oyun.metin_temizle(p_metin, 1000); if char_length(m) < 20 then raise exception 'İtirazını en az 20 harfle anlat.'; end if;
  insert into oyun.kitap_itiraz(kitap_id, user_id, tur, alinti, metin, zaman, son) values (k.id, p.id, p_tur, b, m, t, t + interval '24 hours');
  perform oyun.bildir(k.yazar, format('“%s” kitabına hak itirazı var (%s). 24 saat içinde cevap ver ya da o bölümü düzelt: Kitaplar › Hak itirazları.', k.baslik, oyun.gorunen_ad(p.id)), t);
  return public.kitap_itirazlarim(k.id);
end $f$;
/* Yazar: cevap | duzelt (cümlenin yerine yenisi; boşsa cümle çıkar) | kaldir · İtiraz eden: kabul | geri | mahkeme */
create or replace function public.kitap_itiraz_islem(p_id bigint, p_islem text, p_metin text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.kitap_itiraz; k oyun.uc_kitap; m text; talep numeric; r jsonb; yeni text;
begin
  select * into x from oyun.kitap_itiraz where id = p_id for update; select * into k from oyun.uc_kitap where id = x.kitap_id for update; if x.id is null or p.id not in (x.user_id, k.yazar) then raise exception 'İtiraz bulunamadı.'; end if;
  if x.durum not in ('bekliyor','cevap') then raise exception 'Bu itiraz sonuçlanmış ya da mahkemede.'; end if;
  if p_islem in ('cevap','duzelt','kaldir') then
    if p.id <> k.yazar then raise exception 'Bunu kitabın yazarı yapar.'; end if;
    if p_islem = 'cevap' then
      if x.durum = 'cevap' then raise exception 'Cevabını zaten verdin.'; end if; m := oyun.metin_temizle(p_metin, 1000); if char_length(m) < 10 then raise exception 'Cevabını en az 10 harfle yaz.'; end if;
      update oyun.kitap_itiraz set durum = 'cevap', cevap = m, cevap_at = t, son = t + interval '72 hours' where id = x.id; perform oyun.bildir(x.user_id, format('“%s” kitabının yazarı itirazına cevap verdi. 72 saat içinde kabul et ya da mahkemeye götür: Kitaplar › Hak itirazları.', k.baslik), t);
    elsif p_islem = 'duzelt' then
      m := btrim(coalesce(p_metin, '')); if m <> '' then m := oyun.metin_temizle(m, 1000); end if; if position(x.alinti in m) > 0 then raise exception 'Yeni metinde itiraz edilen cümle hâlâ duruyor.'; end if;
      yeni := replace(k.icerik, x.alinti, m); if char_length(btrim(yeni)) < 100 then raise exception 'Bu cümle çıkınca kitap çok kısa kalıyor. Yerine bir metin yaz.'; end if;
      update oyun.uc_kitap set icerik = yeni where id = k.id; update oyun.kitap_itiraz set durum = 'duzeltildi', cevap = 'Bölüm düzeltildi.', cevap_at = t, sonuc_at = t where id = x.id; perform oyun.bildir(x.user_id, format('“%s” kitabının yazarı itiraz ettiğin cümleyi düzeltti. İtirazın kapandı.', k.baslik), t);
    else
      update oyun.uc_kitap set durum = 'reddedildi', karar = t, ret_kod = 'hak_itirazi', ret_gerekce = 'Yazar, hak itirazı üzerine kitabı satıştan kaldırdı.', stok = 0 where id = k.id; update oyun.kitap_itiraz set durum = 'duzeltildi', cevap = 'Kitap satıştan kalktı.', cevap_at = t, sonuc_at = t where kitap_id = k.id and durum in ('bekliyor','cevap');
      perform oyun.bildir(x.user_id, format('“%s” kitabının yazarı kitabı satıştan kaldırdı. İtirazın kapandı.', k.baslik), t); perform oyun.kitap_yayinevi_bildir(k.yayinevi, format('“%s” kitabını yazarı hak itirazı üzerine satıştan kaldırdı.', k.baslik));
    end if;
  elsif p_islem in ('kabul','geri','mahkeme') then
    if p.id <> x.user_id then raise exception 'Bunu itiraz eden oyuncu yapar.'; end if;
    if p_islem = 'mahkeme' then
      if x.durum = 'bekliyor' and x.son > t then raise exception 'Yazarın cevap için % saatine kadar süresi var.', to_char(x.son at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
      select greatest(1000, least(1000000, round(coalesce(sum(s.telif), 0)))) into talep from oyun.uc_kitap_satis s where s.kitap_id = k.id;
      r := public.adliye_tazminat_davasi_ac((select kad from oyun.profiller where id = k.yazar), talep, format('Kitapta hak itirazı (#%s). “%s” adlı kitapta %s. %s', x.id, k.baslik, case x.tur when 'izinsiz' then 'yazım izinsiz kullanıldı' else 'hakkımda yalan ya da hakaret var' end, x.metin), left(format('Kitaptaki cümle: “%s”%s', x.alinti, coalesce(E'\nYazarın cevabı: ' || x.cevap, '')), 4900));
      update oyun.kitap_itiraz set durum = 'mahkeme', dava_id = (r ->> 'id')::bigint where id = x.id;
    else update oyun.kitap_itiraz set durum = case p_islem when 'kabul' then 'anlasma' else 'geri' end, sonuc_at = t where id = x.id; perform oyun.bildir(k.yazar, format('“%s” kitabına yapılan hak itirazı kapandı: %s.', k.baslik, case p_islem when 'kabul' then 'cevabın kabul edildi' else 'geri çekildi' end), t); end if;
  else raise exception 'Bilinmeyen işlem.'; end if;
  return public.kitap_itirazlarim(null);
end $f$;
/* Dava kesinleşince: haklıysa hakaretli kitap satıştan kalkar (izinsiz kullanımda mahkemenin belirlediği pay ödenir), haksızsa kayda geçer. */
create or replace function oyun.tg_kitap_itiraz_dava() returns trigger language plpgsql security definer set search_path = '' as $f$
declare x oyun.kitap_itiraz; k oyun.uc_kitap; t timestamptz := oyun.simdi();
begin
  if new.kesin and not coalesce(old.kesin, false) and new.karar is not null then
    select * into x from oyun.kitap_itiraz where dava_id = new.id and durum = 'mahkeme' for update; if x.id is null then return null; end if; select * into k from oyun.uc_kitap where id = x.kitap_id;
    update oyun.kitap_itiraz set durum = case new.karar when 'beraat' then 'haksiz' when 'dusme' then 'geri' else 'hakli' end, sonuc_at = t where id = x.id;
    if new.karar not in ('beraat','dusme') and x.tur = 'hakaret' and k.durum = 'yayinda' then
      update oyun.uc_kitap set durum = 'reddedildi', karar = t, ret_kod = 'hak_itirazi', ret_gerekce = format('Mahkeme kararı (Adliye #%s) ile satıştan kalktı.', new.id), stok = 0 where id = k.id;
      perform oyun.bildir(k.yazar, format('“%s” kitabın mahkeme kararıyla satıştan kalktı (Adliye #%s).', k.baslik, new.id), t); perform oyun.kitap_yayinevi_bildir(k.yayinevi, format('“%s” kitabı mahkeme kararıyla satıştan kalktı.', k.baslik)); end if;
  end if; return null;
end $f$;
drop trigger if exists kitap_itiraz_dava on oyun.adliye_davalar; create trigger kitap_itiraz_dava after update of kesin on oyun.adliye_davalar for each row execute function oyun.tg_kitap_itiraz_dava();
select oyun_yonetim.yama('public.uc_kitap_islem(text,bigint,jsonb)', $a$ if k.yazar <> u then raise exception 'Bu işlemi yalnızca kitabın yazarı yapabilir'; end if;$a$, $b$ if k.yazar <> u then raise exception 'Bu işlemi yalnızca kitabın yazarı yapabilir'; end if;
  if k.ret_kod = 'hak_itirazi' then raise exception 'Bu kitap hak itirazı yüzünden satıştan kalktı, başka yayınevine gönderilemez.'; end if; /*HAK_ITIRAZI*/$b$);

/* ================= 25 · bağımsız aday seçim ofisi ================= */
create table if not exists oyun.bag_ofis(id bigint generated always as identity primary key, secim_id bigint not null references oyun.secimler(id) on delete cascade, aday uuid not null references oyun.profiller(id) on delete cascade, il_id smallint references oyun.iller(id), kasa numeric not null default 0 check (kasa >= 0 and kasa <= 500000), acilis timestamptz not null, durum text not null default 'acik' check (durum in ('acik','kapandi')), kapanis timestamptz, unique (secim_id, aday));
create index if not exists bag_ofis_aday on oyun.bag_ofis(aday, id desc); create index if not exists bag_ofis_acik on oyun.bag_ofis(id) where durum = 'acik';
create table if not exists oyun.bag_ofis_bagis(ofis_id bigint not null references oyun.bag_ofis(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, tutar numeric not null check (tutar > 0 and tutar <= 25000), iade numeric not null default 0, zaman timestamptz not null, primary key (ofis_id, user_id)); create index if not exists bag_ofis_bagis_u on oyun.bag_ofis_bagis(user_id);
create table if not exists oyun.bag_ofis_gonullu(ofis_id bigint not null references oyun.bag_ofis(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (ofis_id, user_id)); create index if not exists bag_ofis_gonullu_u on oyun.bag_ofis_gonullu(user_id);
create table if not exists oyun.bag_ofis_gider(id bigint generated always as identity primary key, ofis_id bigint not null references oyun.bag_ofis(id) on delete cascade, tutar numeric not null, aciklama text not null, zaman timestamptz not null); create index if not exists bag_ofis_gider_o on oyun.bag_ofis_gider(ofis_id, id desc);
alter table oyun.bag_ofis enable row level security; alter table oyun.bag_ofis_bagis enable row level security; alter table oyun.bag_ofis_gonullu enable row level security; alter table oyun.bag_ofis_gider enable row level security; revoke all on oyun.bag_ofis, oyun.bag_ofis_bagis, oyun.bag_ofis_gonullu, oyun.bag_ofis_gider from public, anon, authenticated;
create or replace function oyun.bag_ofis_bas() returns timestamptz language sql immutable set search_path = '' as $f$ select timestamptz '2027-01-14 00:00+03' $f$;
create or replace function oyun.bag_ofis_secimleri(u uuid, t timestamptz) returns setof bigint language sql stable set search_path = '' as $f$
  select s.id from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id join oyun.profiller p on p.id = a.user_id where a.user_id = u and a.parti_id is null and p.parti_id is null and s.tur in ('mv','bel','cb','cb2','mv_ara') and s.durum = 'bekliyor' and s.oy_bit > t order by s.oy_bas $f$;
create or replace function oyun.bag_ofis_secim(u uuid, t timestamptz) returns bigint language sql stable set search_path = '' as $f$ select x from oyun.bag_ofis_secimleri(u, t) x where not exists (select 1 from oyun.bag_ofis o where o.secim_id = x and o.aday = u and o.durum = 'kapandi') limit 1 $f$;
create or replace function oyun.bag_ofis_dagit(p_id bigint, p_tutar numeric, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare x record; topl numeric; k numeric := floor(p_tutar); v numeric; ad text;
begin
  select sum(tutar) into topl from oyun.bag_ofis_bagis where ofis_id = p_id; if coalesce(topl, 0) <= 0 or k <= 0 then return; end if; select oyun.gorunen_ad(aday) into ad from oyun.bag_ofis where id = p_id;
  for x in select b.user_id, floor(k * b.tutar / topl) v from oyun.bag_ofis_bagis b where b.ofis_id = p_id order by b.tutar desc, b.user_id loop v := x.v; if v <= 0 then continue; end if;
    perform oyun.para_islem(x.user_id, v, 'bagis', format('%s seçim ofisinden dönen bağış', ad), t); update oyun.bag_ofis_bagis set iade = iade + v where ofis_id = p_id and user_id = x.user_id; perform oyun.bildir(x.user_id, format('%s seçim ofisi kapandı. Harcanmayan paradan payına düşen %s ₺ cüzdanına döndü.', ad, oyun.tl(v)), t); end loop;
end $f$;
create or replace function oyun.bag_ofis_kapat(p_id bigint, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare o oyun.bag_ofis; begin select * into o from oyun.bag_ofis where id = p_id for update; if o.durum <> 'acik' then return; end if; update oyun.bag_ofis set durum = 'kapandi', kapanis = t, kasa = 0 where id = o.id; perform oyun.bag_ofis_dagit(o.id, o.kasa, t);
  perform oyun.bildir(o.aday, format('Seçim ofisin kapandı.%s', case when o.kasa > 0 then format(' Kalan %s ₺ bağışçılara oranınca döndü.', oyun.tl(o.kasa)) else '' end), t); end $f$;
/* Afiş, miting ve otobüs bedelinde önce ofis kasası kullanılır; karşılanan tutar döner, kalanı adayın cüzdanından çıkar. */
create or replace function oyun.bag_ofis_ode(u uuid, p_tutar numeric, p_ne text, t timestamptz) returns numeric language plpgsql security definer set search_path = '' as $f$
declare o oyun.bag_ofis; v numeric;
begin
  select * into o from oyun.bag_ofis where aday = u and durum = 'acik' order by id desc limit 1 for update; if o.id is null or o.kasa <= 0 or p_tutar <= 0 then return 0; end if; v := least(floor(o.kasa), round(p_tutar)); if v <= 0 then return 0; end if;
  update oyun.bag_ofis set kasa = kasa - v where id = o.id; insert into oyun.bag_ofis_gider(ofis_id, tutar, aciklama, zaman) values (o.id, v, left(p_ne, 200), t);
  if p_ne ilike '%miting%' and p_ne not ilike '%otobüs%' then insert into oyun.bildirimler(user_id, zaman, metin) select g.user_id, t, format('Gönüllüsü olduğun %s yeni bir miting düzenliyor. Mitingler sayfasından katılabilirsin.', oyun.gorunen_ad(u)) from oyun.bag_ofis_gonullu g where g.ofis_id = o.id; end if;
  return v;
end $f$;
/* Ofis parasıyla ödenen bedelin iadesi cüzdana değil ofise (kapandıysa bağışçılara) döner. */
create or replace function oyun.bag_ofis_iade(u uuid, p_tutar numeric, p_ne text, t timestamptz) returns numeric language plpgsql security definer set search_path = '' as $f$
declare o oyun.bag_ofis; v numeric; n numeric;
begin
  select * into o from oyun.bag_ofis where aday = u and (durum = 'acik' or kapanis > t - interval '10 days') order by id desc limit 1 for update; if o.id is null or p_tutar <= 0 then return 0; end if; select coalesce(sum(tutar), 0) into n from oyun.bag_ofis_gider where ofis_id = o.id; v := least(round(p_tutar), n); if v <= 0 then return 0; end if;
  insert into oyun.bag_ofis_gider(ofis_id, tutar, aciklama, zaman) values (o.id, -v, left(p_ne, 200), t);
  if o.durum = 'acik' then n := least(v, 500000 - o.kasa); update oyun.bag_ofis set kasa = kasa + n where id = o.id; if v > n then perform oyun.bag_ofis_dagit(o.id, v - n, t); end if; else perform oyun.bag_ofis_dagit(o.id, v, t); end if; return v;
end $f$;
create or replace function oyun.bag_ofis_oku(o oyun.bag_ofis, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('id', o.id, 'aday', oyun.gr_kisi(o.aday), 'benim', o.aday = u, 'secim', s.tur, 'oy_bas', s.oy_bas, 'il', (select ad from oyun.iller where id = o.il_id), 'kasa', o.kasa, 'durum', o.durum, 'bagisim', (select tutar from oyun.bag_ofis_bagis where ofis_id = o.id and user_id = u), 'gonullu', (select count(*) from oyun.bag_ofis_gonullu where ofis_id = o.id), 'gonulluyum', exists (select 1 from oyun.bag_ofis_gonullu where ofis_id = o.id and user_id = u),
    'miting', (select jsonb_build_object('il', (select ad from oyun.iller where id = m.il_id), 'bas', m.bas) from oyun.mitingler m where m.user_id = o.aday and m.bit > oyun.simdi() order by m.bas limit 1), 'bagis_n', (select count(*) from oyun.bag_ofis_bagis where ofis_id = o.id), 'toplam', (select coalesce(sum(tutar), 0) from oyun.bag_ofis_bagis where ofis_id = o.id),
    'bagislar', coalesce((select jsonb_agg(jsonb_build_object('ad', oyun.gorunen_ad(b.user_id), 'kad', oyun.kad(b.user_id), 'tutar', b.tutar) order by b.zaman desc) from (select * from oyun.bag_ofis_bagis where ofis_id = o.id order by zaman desc limit 60) b), '[]'::jsonb), 'giderler', coalesce((select jsonb_agg(jsonb_build_object('ne', g.aciklama, 'tutar', g.tutar, 'zaman', g.zaman) order by g.id desc) from (select * from oyun.bag_ofis_gider where ofis_id = o.id order by id desc limit 30) g), '[]'::jsonb)) from oyun.secimler s where s.id = o.secim_id $f$;
create or replace function public.bag_ofis_panel(p_id bigint default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.bag_ofis; s bigint := oyun.bag_ofis_secim(p.id, t);
begin
  if t < oyun.bag_ofis_bas() then return jsonb_build_object('acilis', oyun.bag_ofis_bas(), 'liste', '[]'::jsonb); end if;
  if p_id is not null then select * into o from oyun.bag_ofis where id = p_id; else select * into o from oyun.bag_ofis where aday = p.id and durum = 'acik' order by id desc limit 1; end if;
  return jsonb_build_object('acabilir', s is not null and not exists (select 1 from oyun.bag_ofis x where x.secim_id = s and x.aday = p.id), 'ofis', case when o.id is not null then oyun.bag_ofis_oku(o, p.id) end,
    'liste', case when p_id is null then coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'aday', oyun.gr_kisi(x.aday), 'secim', se.tur, 'il', (select ad from oyun.iller where id = x.il_id), 'kasa', x.kasa, 'gonullu', (select count(*) from oyun.bag_ofis_gonullu where ofis_id = x.id), 'benim', x.aday = p.id) order by (x.il_id = p.il_id) desc nulls last, x.kasa desc) from (select * from oyun.bag_ofis where durum = 'acik' order by id desc limit 200) x join oyun.secimler se on se.id = x.secim_id), '[]'::jsonb) end);
end $f$;
create or replace function public.bag_ofis_ac() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s bigint := oyun.bag_ofis_secim(p.id, t);
begin
  if t < oyun.bag_ofis_bas() then raise exception 'Seçim ofisleri % günü açılıyor.', to_char(oyun.bag_ofis_bas() at time zone 'Europe/Istanbul', 'DD.MM.YYYY'); end if; if s is null then raise exception 'Seçim ofisini, partisi olmayan bağımsız adaylar açar.'; end if;
  insert into oyun.bag_ofis(secim_id, aday, il_id, acilis) select s, p.id, a.il_id, t from oyun.adaylar a where a.secim_id = s and a.user_id = p.id on conflict do nothing; if not found then raise exception 'Bu seçim için ofisini daha önce açtın.'; end if;
  perform oyun.olay('secim', format('Bağımsız aday %s seçim ofisini açtı.', oyun.gorunen_ad(p.id)), (select il_id from oyun.adaylar where secim_id = s and user_id = p.id), null, t); return public.bag_ofis_panel();
end $f$;
create or replace function public.bag_ofis_bagisla(p_id bigint, p_tutar numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.bag_ofis; e numeric;
begin
  select * into o from oyun.bag_ofis where id = p_id for update; if o.id is null or o.durum <> 'acik' or not exists (select 1 from oyun.bag_ofis_secimleri(o.aday, t) q where q = o.secim_id) then raise exception 'Bu ofis kapandı.'; end if; if o.aday = p.id then raise exception 'Kendi ofisine bağış yapamazsın. Kendi harcamanı cüzdanından yaparsın.'; end if;
  if oyun.bagli_hesap_mi(p.id, o.aday) or exists (select 1 from oyun.bag_ofis_bagis b where b.ofis_id = o.id and b.user_id <> p.id and oyun.bagli_hesap_mi(p.id, b.user_id)) then raise exception 'Aynı cihazdan giren hesaplar bağış yapamaz.'; end if;
  select coalesce(sum(tutar), 0) into e from oyun.bag_ofis_bagis where ofis_id = o.id and user_id = p.id;
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 100 or e + p_tutar > 25000 then raise exception 'Bir kişi en az 100 ₺, toplam en çok 25.000 ₺ bağışlar. Kalan hakkın % ₺.', oyun.tl(25000 - e); end if; if o.kasa + p_tutar > 500000 then raise exception 'Ofis kasası en çok 500.000 ₺ olur. Şu an en çok % ₺ alabilir.', oyun.tl(500000 - o.kasa); end if;
  perform oyun.para_islem(p.id, -p_tutar, 'bagis', format('%s seçim ofisine bağış', oyun.gorunen_ad(o.aday)), t); update oyun.bag_ofis set kasa = kasa + p_tutar where id = o.id;
  insert into oyun.bag_ofis_bagis(ofis_id, user_id, tutar, zaman) values (o.id, p.id, p_tutar, t) on conflict (ofis_id, user_id) do update set tutar = oyun.bag_ofis_bagis.tutar + excluded.tutar, zaman = excluded.zaman; perform oyun.bildir(o.aday, format('%s seçim ofisine %s ₺ bağışladı.', oyun.gorunen_ad(p.id), oyun.tl(p_tutar)), t);
  return public.bag_ofis_panel(o.id);
end $f$;
create or replace function public.bag_ofis_gonullu_ol(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); o oyun.bag_ofis;
begin select * into o from oyun.bag_ofis where id = p_id and durum = 'acik'; if o.id is null then raise exception 'Bu ofis kapandı.'; end if; if o.aday = p.id then raise exception 'Kendi ofisine gönüllü olamazsın.'; end if;
  delete from oyun.bag_ofis_gonullu where ofis_id = o.id and user_id = p.id; if not found then insert into oyun.bag_ofis_gonullu values (o.id, p.id, oyun.simdi()); perform oyun.bildir(o.aday, format('%s seçim ofisine gönüllü oldu.', oyun.gorunen_ad(p.id)), oyun.simdi()); end if; return public.bag_ofis_panel(o.id); end $f$;
select oyun_yonetim.yama('public.miting_duzenle(bigint,timestamptz,text)', $a$ perform oyun.para_islem(p.id, -bedel, 'miting', format('%s mitingi (ses sistemi, sahne, ulaşım)', (select ad from oyun.iller where id = il)), t);$a$,
$b$ /*OFIS*/ perform oyun.para_islem(p.id, -z.k, 'miting', format('%s mitingi (ses sistemi, sahne, ulaşım)', (select ad from oyun.iller where id = il)), t) from (select bedel - oyun.bag_ofis_ode(p.id, bedel, format('%s mitingi', (select ad from oyun.iller where id = il)), t) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('public.cb_miting_duzenle(integer,timestamptz,text,boolean)', $a$ perform oyun.para_islem(p.id, -bedel, 'miting', format('Cumhurbaşkanlığı kampanyası · %s mitingi (büyük sahne, ses, güvenlik)', ilad), t);$a$,
$b$ /*OFIS*/ perform oyun.para_islem(p.id, -z.k, 'miting', format('Cumhurbaşkanlığı kampanyası · %s mitingi (büyük sahne, ses, güvenlik)', ilad), t) from (select bedel - oyun.bag_ofis_ode(p.id, bedel, format('%s mitingi', ilad), t) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('oyun.cb_miting_iptal_ic(bigint,text,timestamptz)', $a$ perform oyun.para_islem(m.user_id, m.bedel, 'miting', format('%s CB mitingi iptal edildi, bedel iade', ilad), t);$a$,
$b$ /*OFIS*/ perform oyun.para_islem(m.user_id, z.k, 'miting', format('%s CB mitingi iptal edildi, bedel iade', ilad), t) from (select m.bedel - oyun.bag_ofis_iade(m.user_id, m.bedel, format('%s mitingi iptal, iade', ilad), t) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('oyun.tg_miting_otobus_iade()', $a$ perform oyun.para_islem(r.odeyen_kisi, r.ucret, 'miting', format('%s mitingi iptal: otobüs ücreti iadesi', n), oyun.simdi());$a$,
$b$ /*OFIS*/ perform oyun.para_islem(r.odeyen_kisi, z.k, 'miting', format('%s mitingi iptal: otobüs ücreti iadesi', n), oyun.simdi()) from (select r.ucret - oyun.bag_ofis_iade(r.odeyen_kisi, r.ucret, format('%s mitingi iptal, otobüs iadesi', n), oyun.simdi()) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('public.miting_otobus_kaldir(bigint,integer,integer)', $a$ perform oyun.para_islem(p.id, -tut, 'miting', format('%s → %s miting otobüsü: %s otobüs (40 koltuk/otobüs)', kay_ad, hedef_ad, p_adet), t);$a$,
$b$ /*OFIS*/ perform oyun.para_islem(p.id, -z.k, 'miting', format('%s → %s miting otobüsü: %s otobüs (40 koltuk/otobüs)', kay_ad, hedef_ad, p_adet), t) from (select tut - oyun.bag_ofis_ode(p.id, tut, format('%s → %s miting otobüsü, %s otobüs', kay_ad, hedef_ad, p_adet), t) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('oyun.otobus_ihale_kapat(bigint,timestamptz)', $a$if o.odeyen_kisi is not null then perform oyun.para_islem(o.odeyen_kisi, fark, 'miting', format('Otobüs ihalesi: %s daha ucuza taşıyor, fark iadesi', n), t);$a$,
$b$if o.odeyen_kisi is not null then /*OFIS*/ perform oyun.para_islem(o.odeyen_kisi, z.k, 'miting', format('Otobüs ihalesi: %s daha ucuza taşıyor, fark iadesi', n), t) from (select fark - oyun.bag_ofis_iade(o.odeyen_kisi, fark, 'Otobüs ihalesi, fark iadesi', t) k) z where z.k > 0;$b$);
select oyun_yonetim.yama('oyun.pano_odeme(text,text,bigint,uuid,numeric,text)', $a$ if p_odeme = 'oyuncu' then$a$, $b$ if p_odeme = 'oyuncu' and p_tur = 'oyuncu' and p_aciklama like 'Reklam panosu #%' then /*OFIS*/
 if p_tutar < 0 then p_tutar := p_tutar + oyun.bag_ofis_ode(u, -p_tutar, 'Afiş · ' || p_aciklama, t); else p_tutar := p_tutar - oyun.bag_ofis_iade(u, p_tutar, 'Afiş iadesi · ' || p_aciklama, t); end if; if p_tutar = 0 then return; end if;
 end if;
 if p_odeme = 'oyuncu' then$b$);

/* ================= Bekleyen işler ve dakikalık iş ================= */
create or replace function oyun.bekleyen_paket4(u uuid, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce((select jsonb_agg(jsonb_build_object('tur', 'kitap_itiraz', 'oncelik', 1, 'baslik', '“' || k.baslik || '” kitabına hak itirazı', 'alt', 'Cevap ver ya da o cümleyi düzelt', 'bit', x.son, 'id', x.id, 'git', 'kitap_itiraz')) from oyun.kitap_itiraz x join oyun.uc_kitap k on k.id = x.kitap_id where k.yazar = u and x.durum = 'bekliyor' and x.son > t), '[]'::jsonb)
    || coalesce((select jsonb_agg(jsonb_build_object('tur', 'kitap_itiraz', 'oncelik', 2, 'baslik', 'Hak itirazına cevap geldi', 'alt', 'Kabul et ya da mahkemeye götür', 'bit', x.son, 'id', x.id, 'git', 'kitap_itiraz')) from oyun.kitap_itiraz x where x.user_id = u and x.durum = 'cevap' and x.son > t), '[]'::jsonb)
    || coalesce((select jsonb_agg(jsonb_build_object('tur', 'kitap_itiraz', 'oncelik', 2, 'baslik', 'Yazar itirazına cevap vermedi', 'alt', 'Mahkemeye götürebilirsin', 'bit', x.son + interval '72 hours', 'id', x.id, 'git', 'kitap_itiraz')) from oyun.kitap_itiraz x where x.user_id = u and x.durum = 'bekliyor' and x.son <= t), '[]'::jsonb)
    || case when exists (select 1 from oyun.mv_mazeret where durum = 'bekliyor') and oyun.meclis_baskanlik_mi(u) then coalesce((select jsonb_agg(jsonb_build_object('tur', 'mazeret', 'oncelik', 2, 'baslik', 'Mazeret: ' || oyun.gorunen_ad(z.user_id), 'alt', 'Bakılmazsa kabul sayılır', 'bit', z.zaman + interval '24 hours', 'id', z.id, 'git', 'devam')) from oyun.mv_mazeret z where z.durum = 'bekliyor' and z.user_id <> u), '[]'::jsonb) else '[]'::jsonb end
    || coalesce((select jsonb_agg(jsonb_build_object('tur', 'kardes', 'oncelik', 2, 'baslik', case when x.durum = 'teklif' then (select ad from oyun.iller where id = x.il_a) || ' kardeş şehir olmak istiyor' else 'Kardeş şehir sürsün mü?' end, 'alt', case when x.durum = 'teklif' then 'Kabul et ya da geri çevir' else 'Göreve yeni geldin, karar ver' end, 'bit', case when x.durum = 'teklif' then x.zaman + interval '72 hours' when x.il_a = m.il_id then x.degisim_a else x.degisim_b end, 'id', x.id, 'git', 'kardes'))
      from oyun.makamlar m join oyun.kardes_sehir x on (x.durum = 'teklif' and x.il_b = m.il_id) or (x.durum = 'aktif' and ((x.il_a = m.il_id and x.degisim_a is not null) or (x.il_b = m.il_id and x.degisim_b is not null))) where m.user_id = u and m.tur = 'bel' and m.bit is null), '[]'::jsonb) $f$;
select oyun_yonetim.yama('oyun.bekleyen_islerim_asil()', $a$ /*GELEN_PARA_IS*/ l := l ||$a$, $b$ l := l || oyun.bekleyen_paket4(p.id, t); /*PAKET4*/
 /*GELEN_PARA_IS*/ l := l ||$b$);
create or replace function oyun.oneri_tick4() returns integer language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; k oyun.kardes_sehir; a uuid; b uuid;
begin
  if not pg_try_advisory_xact_lock(74154) then return -1; end if;
  for r in select 'mazeret' k, id from oyun.mv_mazeret where durum = 'bekliyor' and zaman <= t - interval '24 hours' union all select 'kteklif', id from oyun.kardes_sehir where durum = 'teklif' and zaman <= t - interval '72 hours' union all select 'kardes', id from oyun.kardes_sehir where durum = 'aktif'
    union all select 'itiraz', id from oyun.kitap_itiraz where (durum = 'cevap' and son <= t) or (durum = 'bekliyor' and son <= t - interval '72 hours') union all select 'ofis', o.id from oyun.bag_ofis o where o.durum = 'acik' and not exists (select 1 from oyun.bag_ofis_secimleri(o.aday, t) q where q = o.secim_id) loop
    begin
      case r.k when 'mazeret' then perform oyun.mazeret_sonuc(r.id, true, null, t); when 'kteklif' then update oyun.kardes_sehir set durum = 'ret', bitis_at = t, neden = 'Süre doldu' where id = r.id; when 'itiraz' then update oyun.kitap_itiraz set durum = 'geri', sonuc_at = t where id = r.id; when 'ofis' then perform oyun.bag_ofis_kapat(r.id, t);
        when 'kardes' then select * into k from oyun.kardes_sehir where id = r.id for update; a := oyun.makam_sahibi('bel', null, k.il_a); b := oyun.makam_sahibi('bel', null, k.il_b);
          if k.bit <= t then perform oyun.kardes_bitir_ic(k.id, '30 günlük süresi doldu', t); elsif k.degisim_a <= t or k.degisim_b <= t then perform oyun.kardes_bitir_ic(k.id, 'yeni başkan 7 gün içinde sürdürmedi', t);
          else if a is distinct from k.baskan_a and k.degisim_a is null then update oyun.kardes_sehir set degisim_a = t + interval '7 days' where id = k.id; if a is not null then perform oyun.bildir(a, format('%s ile kardeş şehirsiniz. 7 gün içinde sürdür ya da bitir: Devlet › Kardeş şehir.', (select ad from oyun.iller where id = k.il_b)), t); end if; end if;
            if b is distinct from k.baskan_b and k.degisim_b is null then update oyun.kardes_sehir set degisim_b = t + interval '7 days' where id = k.id; if b is not null then perform oyun.bildir(b, format('%s ile kardeş şehirsiniz. 7 gün içinde sürdür ya da bitir: Devlet › Kardeş şehir.', (select ad from oyun.iller where id = k.il_a)), t); end if; end if; end if;
      end case; n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('oneri_tick4', sqlerrm, r.k || ' ' || r.id); end;
  end loop; return n;
end $f$;
do $y$ declare r record; begin
  for r in select p.oid::regprocedure f, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace where (n.nspname = 'public' and p.proname in ('devam_paneli','mazeret_bildir','mazeret_karar','devam_hatirlat','kardes_panel','kardes_teklif','kardes_yanit','kardes_surdur','kardes_proje_ac','kardes_katki_ver','kardes_bulusma_ac','kardes_katil','kitap_itirazlarim','kitap_itiraz_ac','kitap_itiraz_islem','bag_ofis_panel','bag_ofis_ac','bag_ofis_bagisla','bag_ofis_gonullu_ol'))
     or (n.nspname = 'oyun' and p.proname in ('mv_izinli','devam_tablo','mazeret_kalan','mazeret_sonuc','kardes_ilim','kardes_kalan','kardes_iade','kardes_bitir_ic','kardes_yetki','kitap_itiraz_ceza','kitap_itiraz_json','tg_kitap_itiraz_dava','bag_ofis_bas','bag_ofis_secim','bag_ofis_secimleri','bag_ofis_dagit','bag_ofis_kapat','bag_ofis_ode','bag_ofis_iade','bag_ofis_oku','bekleyen_paket4','oneri_tick4')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f); if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.f); end if;
  end loop;
  if exists (select 1 from pg_extension where extname = 'pg_cron') then execute $c$select cron.schedule('oneri-paketi-4', '* * * * *', 'select oyun.oneri_tick4()')$c$; end if;
end $y$;
