-- 28.12.2026 (Ercan: "Dernek başkanlarına dernekten üye çıkartma seçeneği getir"): dernek başkanı üyeyi gerekçeyle dernekten çıkarır.
-- Kurallar: yalnız başkan; başkan kendini çıkaramaz; genel kurul (seçim) sürerken çıkarma yok (rakibi ya da seçmeni ayıklamasın);
-- 24 saatte en çok üye sayısının %10'u (en az 5 kişi); çıkarılan 30 gün geri dönemez, başkan izin verirse daha önce dönebilir.
-- Üyelik, davet ve kurul teklifi engeli tetikleyicidedir: dernek_katil, dernek_davet_gonder, dernek_yk_teklif_* işlevleri DEĞİŞMEDİ.
create table if not exists oyun.dernek_cikarma(id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade,
  cikaran uuid references oyun.profiller(id) on delete set null, neden text not null check (neden in ('pasif', 'duzen', 'katki', 'istek', 'diger')),
  aciklama text check (aciklama is null or char_length(aciklama) <= 200), eski_rol text, zaman timestamptz not null, engel_bitis timestamptz not null,
  kaldirildi_at timestamptz, kaldiran uuid references oyun.profiller(id) on delete set null);
create index if not exists dernek_cikarma_dernek_ix on oyun.dernek_cikarma(dernek_id, zaman desc);
create index if not exists dernek_cikarma_kisi_ix on oyun.dernek_cikarma(user_id, dernek_id);
create index if not exists dernek_cikarma_cikaran_ix on oyun.dernek_cikarma(cikaran);
create index if not exists dernek_cikarma_kaldiran_ix on oyun.dernek_cikarma(kaldiran);
alter table oyun.dernek_cikarma enable row level security;
revoke all on oyun.dernek_cikarma from public, anon, authenticated;

create or replace function oyun.dernek_cikarma_neden_ad(p_neden text) returns text language sql immutable set search_path = '' as $f$
  select case p_neden when 'pasif' then 'Uzun süredir aktif değil' when 'duzen' then 'Dernek düzenine uymuyor'
    when 'katki' then 'Dernek çalışmalarına katılmıyor' when 'istek' then 'Kendi isteği' else 'Diğer' end
$f$;

create or replace function oyun.dernek_cikarma_siniri(p_dernek bigint) returns integer language sql stable set search_path = '' as $f$
  select greatest(5, ceil(count(*) * 0.10)::int) from oyun.dernek_uyeler where dernek_id = p_dernek
$f$;

-- Çıkarılan kişi süre dolmadan yeniden üye olamaz, davet edilemez, kurula çağrılamaz.
create or replace function oyun.dernek_cikarma_engel_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare kisi uuid := (to_jsonb(new) ->> tg_argv[0])::uuid; b timestamptz; ne text;
begin
  select max(c.engel_bitis) into b from oyun.dernek_cikarma c
   where c.user_id = kisi and c.dernek_id = new.dernek_id and c.kaldirildi_at is null and c.engel_bitis > oyun.simdi();
  if b is null then return new; end if;
  ne := to_char(b at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  if tg_argv[0] = 'user_id' then
    raise exception 'Bu dernekten çıkarıldın. % tarihinden sonra ya da dernek başkanı izin verirse yeniden üye olabilirsin.', ne;
  end if;
  raise exception '% bu dernekten çıkarıldı; % tarihine kadar davet edilemez. Başkan, Üyeler bölümündeki “Çıkarılan üyeler” listesinden dönüşüne izin verebilir.', oyun.gorunen_ad(kisi), ne;
end $f$;
drop trigger if exists dernek_cikarma_engel on oyun.dernek_uyeler;
create trigger dernek_cikarma_engel before insert on oyun.dernek_uyeler for each row execute function oyun.dernek_cikarma_engel_tg('user_id');
drop trigger if exists dernek_cikarma_engel on oyun.dernek_davet;
create trigger dernek_cikarma_engel before insert on oyun.dernek_davet for each row execute function oyun.dernek_cikarma_engel_tg('davetli');
drop trigger if exists dernek_cikarma_engel on oyun.dernek_yk_teklif;
create trigger dernek_cikarma_engel before insert on oyun.dernek_yk_teklif for each row execute function oyun.dernek_cikarma_engel_tg('hedef');

create or replace function public.dernek_uye_cikar(p_dernek bigint, p_kad text, p_neden text, p_aciklama text default null) returns jsonb
language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; h oyun.profiller; r text; acik text; n int; sinir int; neden_yazi text;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali for update;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if p.id is null or d.baskan is distinct from p.id then raise exception 'Üyeyi dernekten yalnız derneğin başkanı çıkarabilir.'; end if;
  h := oyun.profil_bul(p_kad);
  if h.id = p.id then raise exception 'Kendini çıkaramazsın. Ayrılmak için önce başkanlığı bir üyeye devret.'; end if;
  select rol into r from oyun.dernek_uyeler where dernek_id = d.id and user_id = h.id for update;
  if r is null then raise exception 'Bu oyuncu derneğin üyesi değil.'; end if;
  if p_neden is null or p_neden not in ('pasif', 'duzen', 'katki', 'istek', 'diger') then raise exception 'Çıkarma nedenini seç.'; end if;
  acik := nullif(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), '');
  if p_neden = 'diger' and acik is null then raise exception '“Diğer” seçince nedenini kısaca yazmalısın.'; end if;
  if acik is not null then
    if char_length(acik) > 200 then raise exception 'Açıklama en çok 200 karakter olabilir.'; end if;
    if p.susturma_bitis > t or p.adliye_susturma_bitis > t then raise exception 'Hesabın şu anda yazı gönderemez; hazır nedenlerden birini seçip açıklamayı boş bırak.'; end if;
    acik := oyun.metin_temizle(acik, 200);
  end if;
  -- oy_bit + 15 dk: sandık kapandıktan sonra sonuç işlenene kadar da aday/seçmen ayıklanmasın.
  if exists (select 1 from oyun.sos_dernek_secim s where s.dernek_id = d.id and s.durum = 'acik' and s.oy_bit > t - interval '15 minutes') then
    raise exception 'Genel kurul sürerken üye çıkarılamaz. Seçim sonuçlandıktan sonra yeniden dene.';
  end if;
  sinir := oyun.dernek_cikarma_siniri(d.id);
  select count(*) into n from oyun.dernek_cikarma c where c.dernek_id = d.id and c.zaman > t - interval '24 hours';
  if n >= sinir then raise exception '24 saatte en çok % üye çıkarabilirsin. Daha sonra yeniden dene.', sinir; end if;
  insert into oyun.dernek_cikarma(dernek_id, user_id, cikaran, neden, aciklama, eski_rol, zaman, engel_bitis)
    values (d.id, h.id, p.id, p_neden, acik, r, t, t + interval '30 days');
  -- Kurul görevi, il başkanlığı ve gönderdiği kurul teklifleri mevcut silme tetikleyicileriyle düşer.
  delete from oyun.dernek_uyeler where dernek_id = d.id and user_id = h.id;
  update oyun.dernek_yk_teklif set durum = 'geri', yanit_at = t where dernek_id = d.id and hedef = h.id and durum = 'bekliyor';
  -- Bekleyen destek başvurusu kapanır; açık kalırsa kişi başka dernekten de destek isteyemez.
  update oyun.dernek_uye_destek set durum = 'red', karari_veren = p.id, karartarihi = t, ret_gerekcesi = 'Dernek üyeliği sona erdi.'
   where dernek_id = d.id and basvuran = h.id and durum = 'bekliyor';
  neden_yazi := case when p_neden = 'diger' then acik else oyun.dernek_cikarma_neden_ad(p_neden) || coalesce(' (' || acik || ')', '') end;
  perform oyun.bildir(h.id, format('%s başkanı seni dernekten çıkardı. Neden: %s. 30 gün sonra ya da başkan izin verirse yeniden üye olabilirsin.', d.ad, rtrim(neden_yazi, '. ')), t);
  begin
    perform oyun.push_kisiye(h.id, 'kisisel', 'Dernek üyeliğin sona erdi', format('%s başkanı seni dernekten çıkardı.', d.ad), jsonb_build_object('ekran', 'bildirim'));
  exception when others then null;
  end;
  return public.dernek_detay(d.id);
end $f$;

create or replace function public.dernek_cikarilanlar(p_dernek bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); d oyun.dernekler; sinir int;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if u is null or d.baskan is distinct from u then raise exception 'Bu listeyi yalnız derneğin başkanı görebilir.'; end if;
  sinir := oyun.dernek_cikarma_siniri(d.id);
  return jsonb_build_object('sinir', sinir,
    'kalan', greatest(0, sinir - (select count(*) from oyun.dernek_cikarma c where c.dernek_id = d.id and c.zaman > t - interval '24 hours')),
    'secim', exists (select 1 from oyun.sos_dernek_secim s where s.dernek_id = d.id and s.durum = 'acik' and s.oy_bit > t - interval '15 minutes'),
    'liste', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'kad', oyun.kad(c.user_id), 'ad', oyun.gorunen_ad(c.user_id), 'neden', oyun.dernek_cikarma_neden_ad(c.neden),
        'aciklama', c.aciklama, 'zaman', c.zaman, 'engel_bitis', c.engel_bitis) order by c.zaman desc)
      from (select * from oyun.dernek_cikarma x where x.dernek_id = d.id and x.kaldirildi_at is null and x.engel_bitis > t order by x.zaman desc limit 200) c), '[]'::jsonb));
end $f$;

create or replace function public.dernek_cikarma_kaldir(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c oyun.dernek_cikarma; d oyun.dernekler;
begin
  select * into c from oyun.dernek_cikarma where id = p_id for update;
  if c.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  select * into d from oyun.dernekler where id = c.dernek_id and not kapali;
  if d.id is null or p.id is null or d.baskan is distinct from p.id then raise exception 'Dönüş iznini yalnız derneğin başkanı verebilir.'; end if;
  if c.kaldirildi_at is null and c.engel_bitis > t then
    update oyun.dernek_cikarma set kaldirildi_at = t, kaldiran = p.id where dernek_id = d.id and user_id = c.user_id and kaldirildi_at is null;
    perform oyun.bildir(c.user_id, format('%s başkanı derneğe dönmene izin verdi. İstersen Dernekler ekranından yeniden üye olabilirsin.', d.ad), t);
  end if;
  return public.dernek_cikarilanlar(d.id);
end $f$;
revoke all on function oyun.dernek_cikarma_neden_ad(text), oyun.dernek_cikarma_siniri(bigint), oyun.dernek_cikarma_engel_tg() from public, anon, authenticated;
revoke all on function public.dernek_uye_cikar(bigint, text, text, text), public.dernek_cikarilanlar(bigint), public.dernek_cikarma_kaldir(bigint) from public, anon;
grant execute on function public.dernek_uye_cikar(bigint, text, text, text), public.dernek_cikarilanlar(bigint), public.dernek_cikarma_kaldir(bigint) to authenticated, service_role;
