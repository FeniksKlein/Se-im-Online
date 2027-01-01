-- 01.01.2027 · ARABA VE PLAKA FOTOĞRAFLARI (Ercan 21.39/21.46/22.12: "makam arabasının önünde, plakası gözükecek şekilde fotoğrafını kürsüde paylaşabilsin veya hesabındaki fotoğraflarda" · "araba alan garajında veya bayide, plaka alan da, 2. el alıcı satıcı yan yana" · "Yayına al")
-- Ekran: www/hatira.js (arabaCiz), www/araba.js (Garajım, makama geliş). Görseller docs/araba/kapi_*.webp, bayi_*.webp (gelistirici/araba/kapida.py, bayi.py).
-- zz_20270101_parti_araba.sql ve zz_20261231_secim_ofisi.sql'den SONRA çalışır (ani_foto tür listesi ve ani_paylas burada genişler).
-- KALICI KURALLAR
--  1) Fotoğraftaki araba, renk, plaka ve bayi adı sunucudan yazılır; oyuncu uydurma plaka ya da araba gösteremez.
--  2) 2. elde yan yana fotoğraf iki taraf da isterse çekilir. İstemeyen olursa öteki tek başına çekilir.
--  3) Bir kişi günde en çok 3 araba fotoğrafını Kürsü'de paylaşır. Albüme kaydetmek günde 30 ile sınırlıdır (yığılma önlemi).
--  4) Fotoğrafın parası, kıdemi, oyu, puanı YOKTUR.
set local lock_timeout = '4s';
alter table oyun.ani_foto drop constraint if exists ani_foto_tur_check;
alter table oyun.ani_foto add constraint ani_foto_tur_check check (tur in ('anit','grup','tek','makam','gorusme','ziyaret','devir','ofis','araba'));
create table if not exists oyun.ani_oto (ilan_id bigint primary key references oyun.ilanlar(id) on delete cascade, isteyen uuid not null references oyun.profiller(id) on delete cascade, durum text not null default 'bekliyor' check (durum in ('bekliyor','red','cekildi')), foto_id bigint references oyun.ani_foto(id) on delete set null, zaman timestamptz not null);
create index if not exists ani_oto_isteyen on oyun.ani_oto(isteyen);
create index if not exists ani_oto_foto on oyun.ani_oto(foto_id);
alter table oyun.ani_oto enable row level security; revoke all on oyun.ani_oto from public, anon, authenticated;

create or replace function oyun.ani_oto_ben() returns oyun.profiller language plpgsql stable set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_bul_ben(); begin if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba bölümü şu an kapalı.'; end if; return p; end $f$;
-- Fotoğrafı açar. p_ek: yer (kapi | salon | plaka), model, renk, plaka, ptur, tabela, alt, bas (başlık), b (hazır yazı)
create or replace function oyun.ani_oto_yaz(p oyun.profiller, p_ek jsonb, p_kisi uuid[]) returns bigint language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); v bigint; u uuid; n int := 0; gb timestamptz := date_trunc('day', oyun.simdi() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  perform pg_advisory_xact_lock(hashtext('ani_oto'), hashtext(p.id::text));
  if (select count(*) from oyun.ani_foto where acan = p.id and olusturma >= gb and tur = 'araba') >= 30 then raise exception 'Bugün çok fotoğraf çektin. Yarın yeniden çekebilirsin.'; end if;
  insert into oyun.ani_foto(tur, durum, acan, bas, cek_at, olusturma, hatirlat, ek) values ('araba', 'cekildi', p.id, t, t, t, true, jsonb_strip_nulls(p_ek)) returning id into v;
  update oyun.ani_foto set kaynak_id = v where id = v;
  foreach u in array p_kisi loop n := n + 1; perform oyun.krk_zorunlu(u);
    insert into oyun.ani_kisi(foto_id, user_id, durum, geldi_at, sira, kod, ad, unvan) select v, u, 'geldi', t, n, g.kod, oyun.gorunen_ad(u), oyun.unvan(u) from oyun.krk_giyim g where g.user_id = u and g.kod is not null;
    if not found then raise exception 'Fotoğraf için karakterini bir kez kaydetmen gerekir.'; end if; end loop;
  return v; end $f$;

-- 2. el satışı: 7 gün içinde, iki taraf da oyuncu
create or replace function oyun.ani_oto_satis(u uuid) returns table(ilan_id bigint, arac_id bigint, diger uuid, satici boolean, zaman timestamptz) language sql stable set search_path = '' as $f$
  select i.id, i.varlik_id, case when i.satici = u then i.alici else i.satici end, i.satici = u, i.kapanis from oyun.ilanlar i
   where i.varlik = 'arac' and i.durum = 'satildi' and i.kapanis > oyun.simdi() - interval '7 days' and (i.satici = u or i.alici = u) and i.alici is not null and i.satici <> i.alici $f$;
create or replace function oyun.ani_oto_satis_ek(p_arac bigint, p_b text, p_tek_satici boolean) returns jsonb language plpgsql stable set search_path = '' as $f$
declare x oyun.crs_arac; q oyun.plk_plaka; begin
  select * into x from oyun.crs_arac where id = p_arac and model is not null; if x.id is null then raise exception 'Bu araba artık oyunda değil, fotoğrafı çekilemez.'; end if;
  if not p_tek_satici then select * into q from oyun.plk_plaka where arac_id = x.id and user_id = x.user_id; end if;
  return jsonb_build_object('yer', 'salon', 'model', x.model, 'renk', x.renk, 'plaka', q.metin, 'ptur', q.tur, 'tabela', '2. EL PAZARI', 'alt', 'HAYIRLI OLSUN', 'bas', '2. el satış', 'b', p_b); end $f$;

-- Garajım'da görünecek fotoğraf fırsatları
create or replace function public.ani_arabalarim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_oto_ben(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('karakter', exists (select 1 from oyun.krk_giyim where user_id = p.id),
    'ziyaret', coalesce((select jsonb_agg(jsonb_build_object('kad', h.kad, 'ad', oyun.gorunen_ad(h.id), 'model', g.model, 'renk', g.renk, 'plaka', g.plaka, 'tur', g.tur, 'zaman', g.zaman) order by g.zaman desc)
      from (select * from oyun.plk_gelis where konuk = p.id and gun >= (t at time zone 'Europe/Istanbul')::date - 1 and zaman > t - interval '24 hours' order by zaman desc limit 6) g join oyun.profiller h on h.id = g.ev where not oyun.engelli(h.id, p.id) and not oyun.engelli(p.id, h.id)), '[]'),
    'satis', coalesce((select jsonb_agg(jsonb_build_object('ilan', s.ilan_id, 'satici', s.satici, 'ad', oyun.gorunen_ad(s.diger), 'model', x.model, 'renk', x.renk, 'arac', m.ad, 'zaman', s.zaman,
        'd', case when o.ilan_id is null then 'iste' when o.durum = 'bekliyor' then case when o.isteyen = p.id then 'bekliyor' else 'bana' end else o.durum end, 'foto', case when o.durum = 'cekildi' and exists (select 1 from oyun.ani_foto f join oyun.ani_kisi k on k.foto_id = f.id and k.user_id = p.id where f.id = o.foto_id and not f.gizli) then o.foto_id end) order by s.zaman desc)
      from (select * from oyun.ani_oto_satis(p.id) order by zaman desc limit 6) s join oyun.crs_arac x on x.id = s.arac_id and x.model is not null join oyun.plk_model m on m.kod = x.model left join oyun.ani_oto o on o.ilan_id = s.ilan_id), '[]'));
end $f$;
-- p_yer: kapi (p_kad: kime gidildi) | araba (p_ref: garajdaki araba ya da 'makam') | plaka (p_id) | satis (p_id: ilan, tek başına)
create or replace function public.ani_araba_cek(p_yer text, p_kad text default null, p_ref text default null, p_id bigint default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_oto_ben(); t timestamptz := oyun.simdi(); h oyun.profiller; g oyun.plk_gelis; a record; q oyun.plk_plaka; x oyun.crs_arac; s record; e jsonb; mad text; bayi text; mk boolean; v bigint; r boolean;
begin
  perform oyun.krk_zorunlu(p.id);
  if p_yer = 'kapi' then
    h := oyun.profil_bul(p_kad); select * into g from oyun.plk_gelis where ev = h.id and konuk = p.id and zaman > t - interval '24 hours' order by zaman desc limit 1;
    if g.ev is null then raise exception 'Önce bu oyuncunun makamına arabanla git.'; end if; if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
    e := jsonb_build_object('yer', 'kapi', 'model', g.model, 'renk', g.renk, 'plaka', g.plaka, 'ptur', g.tur, 'bas', 'Makam ziyareti', 'b', oyun.gorunen_ad(h.id) || ' ile makam ziyaretimden');
  elsif p_yer = 'araba' and p_ref = 'makam' then
    if not (oyun.oto_makamli(p.id) or coalesce(oyun.cb_kim() = p.id, false)) then raise exception 'Makam aracın yok.'; end if; select * into q from oyun.plk_plaka where user_id = p.id and ana; mk := coalesce(oyun.cb_kim() = p.id, false);
    e := jsonb_build_object('yer', 'salon', 'model', 'makam', 'renk', 0, 'plaka', case when not mk then q.metin end, 'ptur', case when mk then 'cb' when q.tur = 'seckin' then 'makam_seckin' else 'makam' end, 'tabela', 'GARAJIM', 'alt', 'MAKAM ARACI', 'bas', 'Makam aracım', 'b', 'Makam aracımla');
  elsif p_yer = 'araba' then
    select * into a from oyun.plk_araclar(p.id) z where z.ref = p_ref; if a.ref is null then raise exception 'Bu araba garajında değil.'; end if;
    select * into q from oyun.plk_plaka z where z.user_id = p.id and (z.arac_id = a.arac_id or z.eser_id = a.eser_id) limit 1; select ad into mad from oyun.plk_model where kod = a.model; mad := coalesce(mad, 'Boğaz 62');
    select * into x from oyun.crs_arac where id = a.arac_id; mk := oyun.oto_makamli(p.id);
    if x.id is not null and x.sahip_sayisi = 1 and x.kira_bitis is null and x.sahip_sirket is null and x.sahip_parti is null and x.zaman > t - interval '7 days' then select z.ad into bayi from oyun.sirketler z where z.id = x.sirket_id; end if;
    e := jsonb_build_object('yer', 'salon', 'model', a.model, 'renk', a.renk, 'plaka', q.metin, 'ptur', case when q.id is null then null when mk then case q.tur when 'seckin' then 'makam_seckin' else 'makam' end else q.tur end,
      'tabela', coalesce(bayi, 'GARAJIM'), 'alt', case when bayi is not null then 'YENİ ARABAM: ' else '' end || upper(replace(replace(mad, 'i', 'İ'), 'ı', 'I')), 'bas', case when bayi is not null then 'Yeni arabam' else 'Arabam' end,
      'b', case when bayi is not null then format('Yeni arabam %s, %s bayisinden', mad, bayi) when x.sahip_parti is not null then format('Partimin arabası %s ile', mad) when x.kira_bitis is not null then format('Kiraladığım %s ile', mad) else format('Garajımda, %s ile', mad) end);
  elsif p_yer = 'plaka' then
    select * into q from oyun.plk_plaka where id = p_id and user_id = p.id; if q.id is null then raise exception 'Bu plaka sende değil.'; end if;
    e := jsonb_build_object('yer', 'plaka', 'plaka', q.metin, 'ptur', q.tur, 'tabela', 'PLAKA MERKEZİ', 'alt', 'YENİ PLAKAM', 'bas', 'Yeni plakam', 'b', 'Yeni plakam ' || q.metin);
  elsif p_yer = 'satis' then
    select * into s from oyun.ani_oto_satis(p.id) z where z.ilan_id = p_id; if s.ilan_id is null then raise exception 'Bu satışın fotoğraf süresi doldu.'; end if; select ad into mad from oyun.plk_model m join oyun.crs_arac c on c.model = m.kod where c.id = s.arac_id;
    e := oyun.ani_oto_satis_ek(s.arac_id, format(case when s.satici then '2. el pazarında %s sattım' else '2. el pazarından %s aldım' end, coalesce(mad, 'araba')), s.satici);
  else raise exception 'Fotoğraf yeri bulunamadı.'; end if;
  v := oyun.ani_oto_yaz(p, e, array[p.id]); return jsonb_build_object('foto', v);
end $f$;
-- 2. elde birlikte: biri ister, öteki kabul eder
create or replace function public.ani_satis_iste(p_ilan bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_oto_ben(); s record; o oyun.ani_oto; t timestamptz := oyun.simdi();
begin
  perform oyun.krk_zorunlu(p.id); perform 1 from oyun.ilanlar where id = p_ilan for update; select * into s from oyun.ani_oto_satis(p.id) z where z.ilan_id = p_ilan; if s.ilan_id is null then raise exception 'Bu satışın fotoğraf süresi doldu.'; end if;
  if oyun.engelli(s.diger, p.id) or oyun.engelli(p.id, s.diger) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  select * into o from oyun.ani_oto where ilan_id = p_ilan; if o.ilan_id is not null then raise exception '%', case o.durum when 'red' then 'Karşı taraf birlikte fotoğraf istemedi. Tek başına çekilebilirsin.' when 'cekildi' then 'Birlikte fotoğrafınız zaten çekildi.' else 'Fotoğraf isteği zaten gönderildi.' end; end if;
  insert into oyun.ani_oto(ilan_id, isteyen, zaman) values (p_ilan, p.id, t);
  perform oyun.bildir(s.diger, format('%s, 2. el araba satışınız için birlikte fotoğraf çekilmek istiyor. Ekonomi › Otomotiv › Garajım ekranından yanıtla.', oyun.gorunen_ad(p.id)), t);
  return jsonb_build_object('d', 'bekliyor'); end $f$;
create or replace function public.ani_satis_yanit(p_ilan bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.ani_oto_ben(); s record; o oyun.ani_oto; t timestamptz := oyun.simdi(); v bigint; mad text; st uuid; al uuid;
begin
  select * into o from oyun.ani_oto where ilan_id = p_ilan for update; select * into s from oyun.ani_oto_satis(p.id) z where z.ilan_id = p_ilan;
  if s.ilan_id is null or o.durum is distinct from 'bekliyor' or o.isteyen = p.id then raise exception 'Bekleyen bir fotoğraf isteği yok.'; end if;
  if not coalesce(p_kabul, false) then update oyun.ani_oto set durum = 'red', zaman = t where ilan_id = p_ilan; perform oyun.bildir(o.isteyen, format('%s birlikte fotoğraf çekilmek istemedi. Garajım ekranından tek başına çekilebilirsin.', oyun.gorunen_ad(p.id)), t); return jsonb_build_object('d', 'red'); end if;
  if oyun.engelli(s.diger, p.id) or oyun.engelli(p.id, s.diger) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  st := case when s.satici then p.id else s.diger end; al := case when s.satici then s.diger else p.id end; select m.ad into mad from oyun.plk_model m join oyun.crs_arac c on c.model = m.kod where c.id = s.arac_id;
  v := oyun.ani_oto_yaz(p, oyun.ani_oto_satis_ek(s.arac_id, format('2. el satış: %s, %s aldı. Hayırlı olsun!', coalesce(mad, 'araba'), oyun.gorunen_ad(al)), false), array[st, al]);
  update oyun.ani_oto set durum = 'cekildi', foto_id = v, zaman = t where ilan_id = p_ilan;
  perform oyun.bildir(o.isteyen, format('%s ile fotoğrafınız çekildi. Ekonomi › Otomotiv › Garajım ekranından aç, istersen Kürsü''de paylaş.', oyun.gorunen_ad(p.id)), t);
  return jsonb_build_object('d', 'cekildi', 'foto', v); end $f$;

-- Paylaşma: hazır yazı değiştirilebilir; günde en çok 3 araba fotoğrafı
select oyun_yonetim.yama('public.ani_paylas(bigint,text)', $a$when 'ziyaret' then f.ek ->> 'b'$a$, $b$when 'araba' then f.ek ->> 'b' when 'ziyaret' then f.ek ->> 'b'$b$);
select oyun_yonetim.yama('public.ani_paylas(bigint,text)', $a$  b := case f.tur$a$, $b$  if f.tur = 'araba' then
    perform pg_advisory_xact_lock(hashtext('ani_oto'), hashtext(p.id::text));
    if (select count(*) from oyun.ani_akis z join oyun.akis a on a.id = z.akis_id join oyun.ani_foto y on y.id = z.foto_id and y.tur = 'araba' where a.user_id = p.id and a.zaman >= date_trunc('day', oyun.simdi() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul') >= 3 then raise exception 'Günde en çok 3 araba fotoğrafı paylaşabilirsin. Bu fotoğraf albümünde duruyor, yarın paylaşabilirsin.'; end if;
    r := public.akis_yaz('📷 ' || coalesce(nullif(regexp_replace(m, '^(📷\s*)+', ''), ''), f.ek ->> 'b')); insert into oyun.ani_akis(akis_id, foto_id) values ((r ->> 'id')::bigint, f.id); return r; end if;
  b := case f.tur$b$);
-- Tek kişilik fotoğrafta silme düğmesi fotoğrafı tamamen kaldırır (ani_cik'in "2'den az kişi" kuralı aynen işler)
do $r$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname ~ '^ani_oto' loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('ani_arabalarim','ani_araba_cek','ani_satis_iste','ani_satis_yanit') loop execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r); end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then insert into oyun.kalkan2_okuma(ad, kaynak) values ('ani_arabalarim', 'elle') on conflict (ad) do nothing; end if; end $r$;
notify pgrst, 'reload schema';
